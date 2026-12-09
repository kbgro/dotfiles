local dap = require("dap")
local ui = require("dapui")

vim.api.nvim_set_hl(0, "DapCurrentLine", { default = true, link = "CursorLine" })
vim.fn.sign_define({
  { name = "DapBreakpoint", text = "●", texthl = "DiagnosticError" },
  { name = "DapBreakpointCondition", text = "◆", texthl = "DiagnosticError" },
  { name = "DapBreakpointRejected", text = "○", texthl = "DiagnosticWarn" },
  { name = "DapLogPoint", text = "◆", texthl = "DiagnosticInfo" },
  { name = "DapStopped", text = "▶", texthl = "DiagnosticWarn", linehl = "DapCurrentLine" },
})

ui.setup({
  icons = { expanded = "▾", collapsed = "▸", current_frame = "▶" },
  layouts = {
    {
      position = "right",
      size = 0.34,
      elements = {
        { id = "scopes", size = 0.50 },
        { id = "stacks", size = 0.28 },
        { id = "breakpoints", size = 0.22 },
      },
    },
    {
      position = "bottom",
      size = 0.28,
      elements = {
        { id = "watches", size = 0.34 },
        { id = "repl", size = 0.66 },
      },
    },
  },
  controls = { element = "repl" },
})

local titles = {
  dapui_scopes = "Locals",
  dapui_stacks = "Call Stack",
  dapui_breakpoints = "Breakpoints",
  dapui_watches = "Watches",
}

vim.api.nvim_create_autocmd("BufWinEnter", {
  group = vim.api.nvim_create_augroup("DebugPaneTitles", { clear = true }),
  callback = function(event)
    local title = titles[vim.bo[event.buf].filetype]
    if title then
      vim.wo.winbar = "%#Title# " .. title .. " %*"
    end
  end,
})

dap.listeners.after.event_stopped.debug_layout = function(session)
  if session.on_close.debug_layout then
    return
  end
  ui.open()
  session.on_close.debug_layout = vim.schedule_wrap(function()
    if not dap.session() then
      ui.close()
    end
  end)
end

vim.keymap.set("n", "<leader>du", ui.toggle, { desc = "Toggle debugger panels" })
