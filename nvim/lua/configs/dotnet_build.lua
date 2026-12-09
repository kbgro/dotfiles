local M = {}
local running = {}
local completed
local log_window
local log_height = 4
local log_highlights = vim.api.nvim_create_namespace("dotnet_build_log")
local use_process_group = vim.fn.has("win32") == 0
local errorformat = table.concat({
  "%E%f(%l\\,%c): error %m",
  "%W%f(%l\\,%c): warning %m",
  "%E%f : error %m",
  "%W%f : warning %m",
  "%-G%.%#",
}, ",")

local function output_highlight(line)
  local message = line:lower()
  if message:find("^%s*error[%s:]") or message:find(":%s*error[%s:]") then
    return "DiagnosticError"
  end
  if message:find("^%s*warning[%s:]") or message:find(":%s*warning[%s:]") then
    return "DiagnosticWarn"
  end
  return "DiagnosticInfo"
end

local function update_log()
  local latest
  for _, job in pairs(running) do
    if not latest or job.started_at > latest.started_at then
      latest = job
    end
  end

  local api = vim.api
  local open = log_window and api.nvim_win_is_valid(log_window)
  local displayed = latest or completed
  local success = displayed and not latest
  local visible = displayed and vim.o.lines >= 8 and vim.o.columns >= 16
  if open and (not visible or api.nvim_win_get_tabpage(log_window) ~= api.nvim_get_current_tabpage()) then
    api.nvim_win_close(log_window, true)
    log_window = nil
    open = false
  end
  if not visible then
    return
  end

  local config = {
    relative = "editor",
    anchor = "SE",
    row = vim.o.lines - vim.o.cmdheight - 1,
    col = vim.o.columns - 1,
    width = math.min(success and 36 or 72, vim.o.columns - 4),
    height = success and 1 or log_height,
    focusable = false,
    style = "minimal",
    border = "rounded",
    title = " Build · " .. displayed.target .. " ",
    zindex = 40,
  }
  local buffer
  if open then
    buffer = api.nvim_win_get_buf(log_window)
    api.nvim_win_set_config(log_window, config)
  else
    buffer = api.nvim_create_buf(false, true)
    vim.bo[buffer].bufhidden = "wipe"
    config.noautocmd = true
    log_window = api.nvim_open_win(buffer, false, config)
    vim.wo[log_window].wrap = false
  end
  vim.wo[log_window].winhl = success and "FloatBorder:DiagnosticOk,FloatTitle:DiagnosticOk" or ""
  local output = success and { "● 100%  Build successful" } or latest.output
  local lines = #output == 0 and { "Waiting for build output…" }
    or vim.list_slice(output, math.max(1, #output - log_height + 1))
  api.nvim_buf_set_lines(buffer, 0, -1, false, lines)
  api.nvim_buf_clear_namespace(buffer, log_highlights, 0, -1)
  for index, line in ipairs(lines) do
    api.nvim_buf_set_extmark(buffer, log_highlights, index - 1, 0, {
      end_col = #line,
      hl_group = success and "DiagnosticOk" or (#output == 0 and "Comment" or output_highlight(line)),
    })
  end
end

local function show_success(target)
  local card = { target = target }
  completed = card
  vim.defer_fn(function()
    if completed == card then
      completed = nil
      update_log()
    end
  end, 3000)
end

vim.api.nvim_create_autocmd({ "TabEnter", "VimResized" }, { callback = update_log })

local function output_handler(job)
  local pending = ""
  return function(err, data)
    if err then
      data = (data or "") .. "\n" .. err .. "\n"
    end
    if not data and pending == "" then
      return
    end

    local lines = vim.split(pending .. (data or "\n"), "\n", { plain = true })
    pending = table.remove(lines)
    for _, line in ipairs(lines) do
      line = line:gsub("\r", ""):gsub("\27%[[%d;]*m", "")
      if line:find("%S") then
        table.insert(job.output, line)
      end
    end
    if #lines > 0 and not job.redraw_pending then
      job.redraw_pending = true
      vim.schedule(function()
        job.redraw_pending = false
        update_log()
      end)
    end
  end
end

if use_process_group then
  vim.api.nvim_create_autocmd("VimLeavePre", {
    callback = function()
      for _, job in pairs(running) do
        vim.uv.kill(-job.process.pid, "sigterm")
      end
    end,
  })
end

local function is_solution(name)
  return vim.endswith(name, ".slnx") or vim.endswith(name, ".sln")
end

local function is_project(name)
  return vim.endswith(name, ".csproj")
end

function M.root(bufnr)
  return vim.fs.root(bufnr, function(name)
    return is_solution(name) or is_project(name)
  end)
end

function M.status()
  local oldest
  local count = 0
  for _, job in pairs(running) do
    count = count + 1
    if not oldest or job.started_at < oldest.started_at then
      oldest = job
    end
  end
  if not oldest then
    return ""
  end

  local action = oldest.canceled and "Stopping" or "Building"
  local target = oldest.target:gsub("%%", "%%%%")
  local extra = count > 1 and (" +" .. (count - 1)) or ""
  local elapsed = math.floor((vim.uv.hrtime() - oldest.started_at) / 1e9)
  return ("%s %s%s · %ds"):format(action, target, extra, elapsed)
end

local function cancel(job)
  if job.canceled then
    vim.notify("Waiting for the .NET build to stop")
    return
  end
  local process = job.process
  if use_process_group then
    -- Stop MSBuild children that may still hold the output pipes open.
    local signaled, err = vim.uv.kill(-process.pid, "sigterm")
    if not signaled and not process:is_closing() then
      vim.notify("Could not cancel the .NET build: " .. err, vim.log.levels.ERROR)
      return
    end
  elseif not process:is_closing() then
    process:kill("sigterm")
  end
  job.canceled = true
  vim.notify("Stopping the .NET build")
end

local function start(directory, target, done)
  if running[directory] then
    vim.notify("A .NET build is already running in " .. directory, vim.log.levels.WARN)
    done(false)
    return
  end

  local title = "Build " .. target
  local command = {
    "dotnet", "build", target, "--configuration", "Debug", "--nologo",
    "-consoleloggerparameters:NoSummary", "-p:GenerateFullPaths=true",
  }
  local job = { target = target, started_at = vim.uv.hrtime(), output = {} }
  local options = {
    cwd = directory,
    detach = use_process_group,
    stdout = output_handler(job),
    stderr = output_handler(job),
  }
  local started, process = pcall(vim.system, command, options, vim.schedule_wrap(function(result)
    running[directory] = nil
    if result.code == 0 and not job.canceled and not next(running) then
      show_success(target)
    end
    update_log()
    if job.canceled then
      vim.notify(title .. " canceled")
      done(false)
      return
    end
    local lines = job.output
    local items = vim.fn.getqflist({ lines = lines, efm = errorformat }).items
    if result.code ~= 0 and #items == 0 then
      items = vim.tbl_map(function(line)
        return { text = line }
      end, lines)
    end
    vim.fn.setqflist({}, " ", { title = title, items = items })
    if result.code == 0 then
      vim.notify(title .. " succeeded")
    else
      vim.cmd.copen()
      vim.notify(title .. " failed", vim.log.levels.ERROR)
    end
    done(result.code == 0)
  end))
  if started then
    job.process = process
    running[directory] = job
    completed = nil
    update_log()
    vim.notify(title .. " started")
  else
    vim.notify("Could not start dotnet: " .. tostring(process), vim.log.levels.ERROR)
    done(false)
  end
end

function M.run(bufnr, opts)
  opts = opts or {}
  local done = opts.on_done or function() end
  local solution = vim.fs.root(bufnr, is_solution)
  local directory = solution or vim.fs.root(bufnr, is_project)
  if not directory then
    vim.notify("No .NET solution or C# project found.", vim.log.levels.WARN)
    done(false)
    return
  end

  if opts.cancel_running and running[directory] then
    cancel(running[directory])
    return
  end

  local matches = solution and is_solution or is_project
  local targets = {}
  for name, kind in vim.fs.dir(directory) do
    if (kind == "file" or kind == "link") and matches(name) then
      table.insert(targets, name)
    end
  end
  if #targets == 1 then
    start(directory, targets[1], done)
  else
    table.sort(targets)
    vim.ui.select(targets, { prompt = ".NET build target" }, function(target)
      if target then
        start(directory, target, done)
      else
        done(false)
      end
    end)
  end
end

return M
