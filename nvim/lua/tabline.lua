local function buffer_label(bufname)
  if bufname:match('^diffview://') then
    return 'Diffview'
  end
  if bufname == '' then
    return '[No Name]'
  end
  return vim.fn.fnamemodify(bufname, ':t')
end

local function tab_label(tabnr)
  local bufnr = vim.fn.tabpagebuflist(tabnr)[vim.fn.tabpagewinnr(tabnr)]
  local label = buffer_label(vim.api.nvim_buf_get_name(bufnr))
  local window_count = vim.fn.tabpagewinnr(tabnr, '$')
  if window_count > 1 then
    label = label .. ' (' .. window_count .. ')'
  end
  if vim.bo[bufnr].modified then
    label = label .. ' +'
  end
  return label
end

function _G.custom_tabline()
  local tabs = {}
  for tabnr = 1, vim.fn.tabpagenr('$') do
    local highlight = tabnr == vim.fn.tabpagenr() and '%#TabLineSel#' or '%#TabLine#'
    local click_selects_tab = '%' .. tabnr .. 'T'
    table.insert(tabs, highlight .. click_selects_tab .. ' ' .. tab_label(tabnr) .. ' ')
  end
  local end_click_targets = '%T'
  return table.concat(tabs) .. '%#TabLineFill#' .. end_click_targets
end

vim.o.tabline = '%!v:lua.custom_tabline()'
