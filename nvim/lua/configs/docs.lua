-- Docs
--

vim.g.vimwiki_global_ext = 0 -- only treat .md under wiki paths as vimwiki
vim.g.vimwiki_list = {
  {
    path = vim.env.VIMWIKI_PATH or vim.fn.expand('~/docs/'), -- per user; set VIMWIKI_PATH to override
    syntax = 'markdown',
    ext = '.md',
    diary_rel_path = 'diary/',
    diary_index = 'diary',
    diary_header = 'Daily Notes',
    auto_diary_index = 1,
  }
}

-- Fill new dated diary notes with a daily work and EOD report template.
local wiki_path = vim.fs.normalize(vim.fn.expand(vim.g.vimwiki_list[1].path))
local diary_path = vim.fs.joinpath(wiki_path, 'diary')
local config_path = vim.fn.stdpath('config')

vim.api.nvim_create_augroup('vimwiki_diary_template', { clear = true })
vim.api.nvim_create_autocmd('BufNewFile', {
  group = 'vimwiki_diary_template',
  callback = function(event)
    local file_path = vim.fs.normalize(vim.fn.fnamemodify(event.file, ':p'))
    local date = file_path:match('^' .. vim.pesc(diary_path .. '/') .. '(%d%d%d%d%-%d%d%-%d%d)%.md$')
    if not date then
      return
    end
    local year, month, day = date:match('(%d+)-(%d+)-(%d+)')
    local report_date = os.time({
      year = tonumber(year),
      month = tonumber(month),
      day = tonumber(day),
    })
    local report_name = vim.trim(vim.env.VIMWIKI_REPORT_NAME or '')
    local report_heading = 'EOD Report'
    if report_name ~= '' then
      report_heading = report_heading .. ' — ' .. report_name
    end

    local template_path = vim.env.NVIM_REPORT_TEMPLATE
    if not template_path or template_path == '' then
      template_path = vim.fs.joinpath(config_path, 'report-template.md')
      if vim.fn.filereadable(template_path) == 0 then
        template_path = vim.fs.joinpath(config_path, 'report-template.example.md')
      end
    end
    template_path = vim.fs.normalize(template_path)
    local ok, lines = pcall(vim.fn.readfile, template_path)
    if not ok then
      vim.notify('Could not read diary template: ' .. template_path, vim.log.levels.WARN)
      return
    end

    local fields = {
      date = date,
      report_heading = report_heading,
      report_date = os.date('%m/%d/%Y — %A', report_date),
    }
    for index, line in ipairs(lines) do
      lines[index] = line:gsub('{{([%a_]+)}}', fields)
    end
    vim.api.nvim_buf_set_lines(event.buf, 0, -1, false, lines)
  end,
})

require("mermaid").setup()
