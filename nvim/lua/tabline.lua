local function buffer_label(bufname)
  if bufname:match('^diffview://') then
    return 'Diffview'
  end
  if bufname == '' then
    return '[No Name]'
  end
  local trimmed = bufname:gsub('/+$', '')
  return vim.fn.fnamemodify(trimmed, ':t')
end

local function normal_windows(tabpage)
  local wins = {}
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(tabpage)) do
    if vim.api.nvim_win_get_config(win).relative == '' then
      table.insert(wins, win)
    end
  end
  return wins
end

local function tab_label(tabnr)
  local tabpage = vim.api.nvim_list_tabpages()[tabnr]
  local wins = normal_windows(tabpage)
  local active_win = vim.api.nvim_tabpage_get_win(tabpage)
  if vim.api.nvim_win_get_config(active_win).relative ~= '' and wins[1] then
    active_win = wins[1]
  end

  local bufnr = vim.api.nvim_win_get_buf(active_win)
  local label = buffer_label(vim.api.nvim_buf_get_name(bufnr)):gsub('%%', '%%%%')

  if #wins > 1 then
    label = label .. ' (' .. #wins .. ')'
  end
  for _, win in ipairs(wins) do
    if vim.bo[vim.api.nvim_win_get_buf(win)].modified then
      label = label .. ' +'
      break
    end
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
  return '%<' .. table.concat(tabs) .. '%#TabLineFill#%T'
end

vim.o.tabline = '%!v:lua.custom_tabline()'
