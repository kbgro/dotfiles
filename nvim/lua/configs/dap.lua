local dap = require("dap")

dap.adapters.coreclr = {
  type = "executable",
  command = "netcoredbg",
  args = { "--interpreter=vscode" },
}

local function project_dir()
  return vim.fs.root(0, function(name)
    return vim.endswith(name, ".csproj")
  end) or vim.fn.getcwd()
end

local function select_program()
  local debug_dir = vim.fs.joinpath(project_dir(), "bin", "Debug")
  local directory = vim.fn.isdirectory(debug_dir) == 1 and debug_dir or project_dir()
  local program = vim.fn.input({
    prompt = "Built .NET app DLL: ",
    default = directory .. "/",
    completion = "file",
  })
  if program == "" then
    return dap.ABORT
  end
  program = vim.fn.fnamemodify(program, ":p")
  if not vim.endswith(program, ".dll") or vim.fn.filereadable(program) ~= 1 then
    vim.notify("Select a built .NET app DLL.", vim.log.levels.WARN)
    return dap.ABORT
  end
  return program
end

dap.configurations.cs = {
  {
    type = "coreclr",
    request = "launch",
    name = ".NET: Launch a built DLL",
    program = select_program,
    cwd = project_dir,
  },
  {
    type = "coreclr",
    request = "attach",
    name = ".NET: Attach to a running process",
    processId = require("dap.utils").pick_process,
  },
}

local map = vim.keymap.set
map("n", "<F5>", function()
  if vim.fn.executable("netcoredbg") ~= 1 and not dap.session() then
    vim.notify("Install the .NET debugger with :MasonInstall netcoredbg.", vim.log.levels.WARN)
    return
  end
  dap.continue()
end, { desc = "Debug continue or start" })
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
