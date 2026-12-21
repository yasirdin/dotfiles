-- Renders entries as aligned "path  lnum:col  type  text" columns; syntax/qf.vim and ftplugin/qf.lua depend on this layout
local type_names = { E = 'error', W = 'warning', I = 'info', N = 'note', H = 'hint' }

local function short_path(bufnr)
  if not vim.api.nvim_buf_is_valid(bufnr) then
    return ''
  end
  local name = vim.api.nvim_buf_get_name(bufnr)
  if name == '' then
    return '[No Name]'
  end
  local diffview_path = name:match('^diffview://.-/:[^/]*:/(.*)$') -- diffview:///<repo>/.git/.../:<rev>:/<path>
  return diffview_path or vim.fn.fnamemodify(name, ':~:.')
end

local function all_same_buffer(items)
  local first_bufnr = nil
  for _, item in ipairs(items) do
    if item.bufnr ~= 0 then
      if first_bufnr == nil then
        first_bufnr = item.bufnr
      elseif item.bufnr ~= first_bufnr then
        return false
      end
    end
  end
  return true
end

local function join_lines(text)
  return ((text or ''):gsub('%s*\n%s*', ' '))
end

local function join_padded_columns(columns, widths)
  local padded = {}
  for i, value in ipairs(columns) do
    if widths[i] > 0 then
      local pad = math.max(0, widths[i] - vim.fn.strdisplaywidth(value))
      table.insert(padded, value .. string.rep(' ', pad))
    end
  end
  return table.concat(padded, '  ')
end

local function list_items(info)
  local query = { id = info.id, items = 0 }
  local list = info.quickfix == 1 and vim.fn.getqflist(query) or vim.fn.getloclist(info.winid, query)
  return (list and list.items) or {}
end

function _G.quickfix_text(info)
  local items = list_items(info)
  local show_path = not all_same_buffer(items)

  local path_cache = {}
  local columns, widths = {}, { 0, 0, 0 }
  for i, item in ipairs(items) do
    local has_location = item.bufnr ~= 0
    if has_location then
      local path = ''
      if show_path then
        path = path_cache[item.bufnr]
        if path == nil then
          path = short_path(item.bufnr)
          path_cache[item.bufnr] = path
        end
      end
      local location = item.lnum .. ':' .. (item.col > 0 and item.col or '')
      local kind = type_names[(item.type or ''):upper()] or ''
      columns[i] = { path, location, kind }
      for c, value in ipairs(columns[i]) do
        widths[c] = math.max(widths[c], vim.fn.strdisplaywidth(value))
      end
    end
  end

  local lines = {}
  for i = info.start_idx, info.end_idx do
    local item = items[i]
    if item then
      local line = join_lines(item.text)
      if columns[i] then
        line = join_padded_columns(columns[i], widths) .. '  ' .. line
      end
      table.insert(lines, line)
    end
  end
  return lines
end

vim.o.quickfixtextfunc = '{info -> v:lua.quickfix_text(info)}'
