-- Renders entries as aligned "path  lnum:col  type  text" columns; syntax/qf.vim and ftplugin/qf.lua depend on this layout
local type_names = { E = 'error', W = 'warning', I = 'info', N = 'note', H = 'hint' }

local function short_path(bufnr)
  local name = vim.api.nvim_buf_get_name(bufnr)
  local diffview_path = name:match('^diffview://.-/:[^/]*:/(.*)$') -- diffview:///<repo>/.git/.../:<rev>:/<path>
  return diffview_path or vim.fn.fnamemodify(name, ':~:.')
end

local function all_same_buffer(items)
  for _, item in ipairs(items) do
    if item.bufnr ~= items[1].bufnr then
      return false
    end
  end
  return true
end

local function join_lines(text)
  return (text:gsub('%s*\n%s*', ' '))
end

local function join_padded_columns(columns, widths)
  local padded = {}
  for i, value in ipairs(columns) do
    if widths[i] > 0 then
      table.insert(padded, value .. string.rep(' ', widths[i] - #value))
    end
  end
  return table.concat(padded, '  ')
end

local function list_items(info)
  local query = { id = info.id, items = 0 }
  local list = info.quickfix == 1 and vim.fn.getqflist(query) or vim.fn.getloclist(info.winid, query)
  return list.items
end

function _G.quickfix_text(info)
  local items = list_items(info)
  local show_path = not all_same_buffer(items)

  local columns, widths = {}, { 0, 0, 0 }
  for i, item in ipairs(items) do
    local has_location = item.bufnr ~= 0
    if has_location then
      local path = show_path and short_path(item.bufnr) or ''
      local location = item.lnum .. ':' .. (item.col > 0 and item.col or '')
      columns[i] = { path, location, type_names[item.type] or '' }
      for c, value in ipairs(columns[i]) do
        widths[c] = math.max(widths[c], #value)
      end
    end
  end

  local lines = {}
  for i = info.start_idx, info.end_idx do
    local line = join_lines(items[i].text)
    if columns[i] then
      line = join_padded_columns(columns[i], widths) .. '  ' .. line
    end
    table.insert(lines, line)
  end
  return lines
end

vim.o.quickfixtextfunc = '{info -> v:lua.quickfix_text(info)}'
