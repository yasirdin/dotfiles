local set = vim.opt

set.updatetime = 100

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

set.fileencoding = 'utf-8'
set.swapfile = false

set.mouse = 'a'
set.termguicolors = true

set.wrap = true
set.linebreak = true
set.breakindent = true

local function equalize_splits_in_every_tab()
  local current = vim.api.nvim_get_current_tabpage()
  vim.cmd('tabdo wincmd =')
  vim.api.nvim_set_current_tabpage(current)
end

-- Fires when the surrounding tmux pane is resized
vim.api.nvim_create_autocmd('VimResized', { callback = equalize_splits_in_every_tab })
