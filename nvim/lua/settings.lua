local set = vim.opt

set.updatetime = 100
set.autoread = true

set.number = true

set.expandtab = true
set.shiftwidth = 4
set.tabstop = 4

set.splitbelow = true
set.splitright = true

set.hlsearch = true
set.incsearch = true
set.ignorecase = true
set.smartcase = true

set.swapfile = false

set.mouse = 'a'
set.termguicolors = true

set.wrap = true
set.linebreak = true
set.breakindent = true

local function equalize_splits_in_every_tab()
  if vim.fn.getcmdwintype() ~= '' then
    return
  end
  local current = vim.api.nvim_get_current_tabpage()
  pcall(vim.cmd, 'silent! tabdo wincmd =')
  if vim.api.nvim_tabpage_is_valid(current) then
    pcall(vim.api.nvim_set_current_tabpage, current)
  end
end

-- Fires when the surrounding tmux pane is resized
local resize_group = vim.api.nvim_create_augroup('UserEqualizeSplits', { clear = true })
vim.api.nvim_create_autocmd('VimResized', {
  group = resize_group,
  callback = equalize_splits_in_every_tab,
})
