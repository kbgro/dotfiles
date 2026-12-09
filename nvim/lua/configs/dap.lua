local dap = require("dap")
local dap_utils = require("dap.utils")
local build = require("configs.dotnet_build")

dap.adapters.coreclr = {
  type = "executable",
  command = "netcoredbg",
  args = { "--interpreter=vscode" },
}

local function project_dir()
  return vim.fs.root(0, function(name)
    return vim.endswith(name, ".csproj")
  end) or build.root(0) or vim.fn.getcwd()
end

local function select_program(directory)
  local debug_dir = vim.fs.joinpath(directory, "bin", "Debug")
  local ok, program = pcall(vim.fn.input, {
    prompt = "Built .NET app DLL: ",
    default = (vim.fn.isdirectory(debug_dir) == 1 and debug_dir or directory) .. "/",
    completion = "file",
  })
  if not ok or program == "" then
    return dap.ABORT
  end
  program = vim.fn.fnamemodify(program, ":p")
  if not vim.endswith(program, ".dll") or vim.fn.filereadable(program) ~= 1 then
    vim.notify("Select a built .NET app DLL.", vim.log.levels.WARN)
    return dap.ABORT
  end
  return program
end

local function pick_process()
  local config_dir = vim.fn.stdpath("config")
  local dotfiles = vim.fs.dirname(vim.uv.fs_realpath(config_dir) or config_dir)
  local tmgoal = vim.fs.joinpath(dotfiles, "tmux", "extensions", "bin", "tmgoal")
  if vim.fn.executable(tmgoal) ~= 1 then
    return dap_utils.pick_process()
  end
  local result = vim.system({ tmgoal, "debug-processes" }, {
    cwd = build.root(0) or vim.fn.getcwd(),
    text = true,
  }):wait(3000)
  if result.code == 3 then
    return dap_utils.pick_process()
  end
  if result.code ~= 0 then
    local message = vim.trim(result.stderr or "")
    vim.notify(message ~= "" and message or "Could not list project debugger targets.", vim.log.levels.ERROR)
    return dap.ABORT
  end

  local processes = {}
  for line in result.stdout:gmatch("[^\n]+") do
    local name, pid = line:match("^([^\t]+)\t([1-9]%d*)$")
    if not name then
      vim.notify("Expected a process name and PID from the project debug command.", vim.log.levels.ERROR)
      return dap.ABORT
    end
    table.insert(processes, { name = name, pid = tonumber(pid) })
  end
  if #processes == 0 then
    vim.notify("No running debugger targets for this project.", vim.log.levels.INFO)
    return dap.ABORT
  end

  local ui = require("dap.ui")
  local co, is_main = coroutine.running()
  local pick = (co and not is_main) and ui.pick_one or ui.pick_one_sync
  local selected = pick(processes, "Select a project process: ", function(process)
    return ("%s (%d)"):format(process.name, process.pid)
  end)
  return selected and selected.pid or dap.ABORT
end

dap.configurations.cs = {
  setmetatable({
    type = "coreclr",
    request = "launch",
    name = ".NET: Build and launch a DLL",
  }, {
    __call = function(config)
      local bufnr = vim.api.nvim_get_current_buf()
      local directory = project_dir()
      return vim.tbl_extend("force", config, {
        cwd = directory,
        program = function()
          if not build.root(bufnr) then
            return select_program(directory)
          end
          return coroutine.create(function(dap_run)
            build.run(bufnr, {
              on_done = function(success)
                assert(coroutine.resume(dap_run, success and select_program(directory) or dap.ABORT))
              end,
            })
          end)
        end,
      })
    end,
  }),
  {
    type = "coreclr",
    request = "attach",
    name = ".NET: Attach to a running process",
    processId = pick_process,
  },
}

dap.providers.configs["dotnet.project"] = function(bufnr)
  local filetype = vim.b[bufnr]["dap-srcft"] or vim.bo[bufnr].filetype
  if not dap.configurations[filetype] and build.root(bufnr) then
    return dap.configurations.cs
  end
  return {}
end

local map = vim.keymap.set
map("n", "<F5>", function()
  if vim.fn.executable("netcoredbg") ~= 1 and not dap.session() then
    vim.notify("Install the .NET debugger with :MasonInstall netcoredbg.", vim.log.levels.WARN)
    return
  end
  dap.continue()
end, { desc = "Debug continue or start" })
map("n", "<F6>", function()
  build.run(0, { cancel_running = true })
end, { desc = "Build or cancel .NET solution or project" })
map("n", "<F10>", dap.step_over, { desc = "Debug step over" })
map("n", "<F11>", dap.step_into, { desc = "Debug step into" })
map("n", "<F12>", dap.step_out, { desc = "Debug step out" })
map("n", "<leader>db", dap.toggle_breakpoint, { desc = "Debug toggle breakpoint" })
map("n", "<leader>dr", dap.repl.toggle, { desc = "Debug toggle REPL" })
map("n", "<leader>dt", function()
  local session = dap.session()
  if session and session.config.request == "attach" then
    dap.disconnect({ terminateDebuggee = false })
  else
    dap.terminate()
  end
end, { desc = "Debug end session" })
map("n", "<leader>de", function()
  require("dap.ui.widgets").hover()
end, { desc = "Debug inspect value under cursor" })
