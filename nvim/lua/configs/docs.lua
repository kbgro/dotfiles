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

    vim.api.nvim_buf_set_lines(0, 0, -1, false, {
      '# ' .. date,
      '',
      '## Work notes',
      '',
      '### Priorities by project',
      '- [[Project name]]',
      '  - [ ] Priority / task',
      '  - [ ] Priority / task',
      '',
      '### Work log',
      '- HH:MM —',
      '- HH:MM —',
      '',
      '### Notes and learnings',
      '-',
      '',
      '### Decisions',
      '-',
      '',
      '### Blockers or problems',
      '-',
      '',
      report_heading .. ' — ' .. os.date('%m/%d/%Y — %A', report_date),
      '',
      'Completed Today',
      '',
      '[Project name] · [time spent]',
      '',
      '- [What you completed and the result]',
      '',
      '[Project name] · [time spent]',
      '',
      '- [What you completed and the result]',
      '',
      'Huddle · [time spent]',
      '',
      'In Progress / Carrying Forward',
      '',
      '- [Project name] — [Where things stand and the next step]',
      '',
      'Blockers & Risks',
      '',
      '- [Project name] — [What’s blocked and what you need]',
    })
  end,
})
