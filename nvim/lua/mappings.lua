-- Mappings
--
vim.keymap.set("v", "p", '"_dP', { desc = "Better Paste" })
vim.keymap.set("v", "<", "<gv")
vim.keymap.set("v", ">", ">gv")
vim.keymap.set("n", "<Esc>", "<cmd>nohlsearch<CR>", { desc = "Clear Hightlight on ESC" })
vim.keymap.set("i", "jk", "<ESC>", { desc = "Escape" })

-- Navigation
--
vim.keymap.set({ "n", "v" }, "<leader>y", '"+y', { desc = "Copy", silent = true })
vim.keymap.set({ "n", "x" }, "j", "v:count == 0 ? 'gj' : 'j'", { desc = "Down", expr = true, silent = true })
vim.keymap.set({ "n", "x" }, "k", "v:count == 0 ? 'gk' : 'k'", { desc = "Up", expr = true, silent = true })


-- windows
--
vim.keymap.set("n", "<C-h>", "<C-w><C-h>", { desc = "Move focus to the left window" })
vim.keymap.set("n", "<C-l>", "<C-w><C-l>", { desc = "Move focus to the right window" })
vim.keymap.set("n", "<C-j>", "<C-w><C-j>", { desc = "Move focus to the lower window" })
vim.keymap.set("n", "<C-k>", "<C-w><C-k>", { desc = "Move focus to the upper window" })
vim.keymap.set("n", "<leader>qq", "<cmd>qa<CR>", { desc = "Quit All" })

-- buffers
--
vim.keymap.set("n", "<S-h>", "<cmd>bprevious<cr>", { desc = "Prev Buffer" })
vim.keymap.set("n", "<S-l>", "<cmd>bnext<cr>", { desc = "Next Buffer" })
vim.keymap.set("n", "<leader>bb", "<cmd>e #<cr>", { desc = "Switch to Other Buffer" })
vim.keymap.set("n", "<leader>bd", "<cmd>:bd<cr>", { desc = "Delete Buffer and Window" })

-- source
--
vim.keymap.set("n", "<leader>rr", function()
  vim.cmd("source $MYVIMRC")
  print("Neovim config reloaded")
end, { desc = "Reload Neovim config" })

-- Vimwiki diary
--
vim.keymap.set("n", "<leader>nt", "<cmd>VimwikiMakeDiaryNote<CR>", { desc = "Today's diary note" })
vim.keymap.set("n", "<leader>ni", "<cmd>VimwikiDiaryIndex<CR>", { desc = "Diary index" })


-- quickfix
--
vim.keymap.set('n', '<leader>cc', function()
  local qf_winid = vim.fn.getqflist({ winid = 0 }).winid
  if qf_winid > 0 then
    vim.cmd('cclose')
  else
    vim.cmd('copen')
  end
end, { desc = 'Toggle Quickfix' })

-- Glow, like the `gloww` alias (bash/rc.bash): full window width so wide tables fit.
-- Aliases don't exist inside :terminal, so the width is passed here.
vim.keymap.set("n", "<leader>mg", function()
  local file = vim.fn.shellescape(vim.fn.expand("%:p"))
  vim.cmd("tabnew") -- own tab: q closes it and you're back on the file
  -- textoff = number + sign columns, which the terminal can't draw in
  local w = vim.api.nvim_win_get_width(0) - vim.fn.getwininfo(vim.api.nvim_get_current_win())[1].textoff
  vim.cmd("terminal glow -w " .. w .. " " .. file)
  vim.keymap.set("n", "q", "<cmd>bd!<cr>", { buffer = true, desc = "Close Glow preview" })
end, { desc = "Preview Markdown with Glow" })
vim.keymap.set("t", "<esc><esc>", "<C-\\><C-n>")
