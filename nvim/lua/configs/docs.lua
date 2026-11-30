-- Docs
--

vim.g.vimwiki_global_ext = 0 -- only treat .md under wiki paths as vimwiki
vim.g.vimwiki_list = {
  {
    path = vim.env.VIMWIKI_PATH or vim.fn.expand('~/docs/'), -- per user; set VIMWIKI_PATH to override
    syntax = 'markdown',
    ext = '.md',
  }
}
