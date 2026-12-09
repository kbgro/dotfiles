-- File Explorer
--

vim.keymap.set("n", "<leader>e", "<Cmd>NvimTreeFindFileToggle<CR>", { desc = "Toggle file tree at current file" })

require("nvim-tree").setup({
  view = {
    width = 50,
    side = "right",
  },
  update_focused_file = {
    enable = true,
  },
  renderer = {
    group_empty = true,
  },
  filters = {
    dotfiles = false,
  },
  renderer = {
    root_folder_label = false,
    highlight_git = true,
    indent_markers = { enable = true },
    icons = {
      glyphs = {
        default = '󰈚',
        folder = {
          default = '',
          empty = '',
          empty_open = '',
          open = '',
          symlink = '',
        },
        git = { unmerged = '' },
      },
    },
  },
})

