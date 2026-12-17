-- Plugins
--

-- File Explorer
--
vim.pack.add({
  { src = 'https://github.com/nvim-tree/nvim-web-devicons' },
  { src = 'https://github.com/nvim-tree/nvim-tree.lua' },
  { src = 'https://github.com/nvim-lualine/lualine.nvim' },
})

require("configs.nvim-tree")
require("configs.statusline")

-- Theming
--
vim.pack.add({
  "https://github.com/folke/tokyonight.nvim",
})

require("configs.theme")


-- Git Integration
--
vim.pack.add({
  "https://github.com/lewis6991/gitsigns.nvim",
  "https://github.com/tpope/vim-fugitive",
})

require("configs.gitsigns")
require("configs.fugitive")

-- Tree Sitter
--

vim.pack.add({
  "https://github.com/nvim-treesitter/nvim-treesitter",
})

require("configs.tree-sitter")

-- FZF
--

vim.pack.add({
  "https://github.com/ibhagwan/fzf-lua",
})

require("configs.fzf")

-- LSP
--

vim.pack.add({
  "https://github.com/mason-org/mason.nvim",
  "https://github.com/neovim/nvim-lspconfig",
  "https://github.com/mason-org/mason-lspconfig.nvim",

  -- C# / Roslyn
  "https://github.com/seblyng/roslyn.nvim",
})

require("configs.lsp")

-- Debugging
vim.pack.add({
  "https://github.com/mfussenegger/nvim-dap",
  "https://github.com/nvim-neotest/nvim-nio",
  "https://github.com/rcarriga/nvim-dap-ui",
})

require("configs.dap")
require("configs.dap_ui")

-- Completion
--

vim.pack.add({
  "https://github.com/hrsh7th/nvim-cmp",
  "https://github.com/hrsh7th/cmp-nvim-lsp",
  "https://github.com/hrsh7th/cmp-buffer",
  "https://github.com/hrsh7th/cmp-path",
  "https://github.com/L3MON4D3/LuaSnip",
  "https://github.com/saadparwaiz1/cmp_luasnip",
  "https://github.com/rafamadriz/friendly-snippets",
})

require("configs.cmp")

-- Comments
--

vim.pack.add({
  "https://github.com/numToStr/Comment.nvim",
})

require("configs.comment")

-- Brackets & Surround
--
vim.pack.add({
  "https://github.com/windwp/nvim-autopairs",
  {
    src = "https://github.com/kylechui/nvim-surround",
    version = vim.version.range("4.x"),
  }
})

require("configs.pairs")

-- Docs
--
vim.pack.add({
  "https://github.com/vimwiki/vimwiki",
})

-- Markdown
--
vim.pack.add({
  "https://github.com/kevalin/mermaid.nvim",
})

require("configs.docs")
