-- Theming
--

require("tokyonight").setup ({
  transparent = true,
  styles = {
    floats = 'transparent',
    sidebars = 'transparent',
  },
  on_colors = function(colors)
    -- Override Git colors
    local git_color = {
      add = '#28a745',
      change = '#007bff',
      delete = '#dc3545',
    }
    colors.git = git_color
    colors.gitSigns = git_color
  end,
  on_highlights = function(hl, c)
    -- Normal & floating windows
    hl.Normal = { bg = 'none' }
    hl.NormalFloat = { bg = 'none' }

    -- Cursor line
    hl.CursorLine = { bg = '#010b17' }
    hl.DapCurrentLine = { bg = '#30291e' }

    -- Keep diff changes distinct against the transparent editor background.
    hl.DiffAdd = { fg = '#d5f5df', bg = '#244b35' }
    hl.DiffChange = { fg = '#e5e8f2', bg = '#353d59' }
    hl.DiffDelete = { fg = '#ffd9dc', bg = '#5a2c36' }
    hl.DiffText = { fg = '#ffffff', bg = '#73522b', bold = true }

    -- Status line
    hl.StatusLine = { bg = 'none' }

    -- Diagnostic virtual text
    hl.DiagnosticVirtualTextError.bg = 'none'
    hl.DiagnosticVirtualTextWarn.bg = 'none'
    hl.DiagnosticVirtualTextInfo.bg = 'none'
    hl.DiagnosticVirtualTextHint.bg = 'none'

    -- highlight c# record as a type
    hl["@lsp.type.recordClass.cs"] = {
      link = "@type",
      -- link = "Type",
    }
  end,
})

vim.cmd.colorscheme 'tokyonight-night'
