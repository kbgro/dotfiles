-- Git commands
--

vim.keymap.set("n", "<leader>gs", "<cmd>Git<CR>", { desc = "Git status" })
vim.keymap.set("n", "<leader>gd", "<cmd>Git diff<CR>", { desc = "Git diff unstaged" })
vim.keymap.set("n", "<leader>gD", "<cmd>Git diff --staged<CR>", { desc = "Git diff staged" })
local function toggle_fugitive_diff(revision)
  if vim.wo.diff then
    local current_window = vim.api.nvim_get_current_win()
    for _, window in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
      if window ~= current_window then
        local buffer = vim.api.nvim_win_get_buf(window)
        local name = vim.api.nvim_buf_get_name(buffer)
        if name:match("^fugitive://") then
          vim.api.nvim_win_close(window, true)
        end
      end
    end
    for _, window in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
      vim.api.nvim_set_option_value("diff", false, { win = window })
    end
    return
  end

  local command = "Gvdiffsplit!"
  if revision then
    command = command .. " " .. revision
  end
  vim.cmd(command)
end

vim.keymap.set("n", "<leader>gV", function()
  toggle_fugitive_diff()
end, { desc = "Toggle vertical diff against index" })
vim.keymap.set("n", "<leader>gv", function()
  toggle_fugitive_diff("HEAD")
end, { desc = "Toggle vertical diff against HEAD" })
vim.keymap.set("n", "<leader>gc", "<cmd>Git commit<CR>", { desc = "Git commit" })
vim.keymap.set("n", "<leader>gp", "<cmd>Git push<CR>", { desc = "Git push" })
