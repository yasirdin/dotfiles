-- Load settings first
require('settings')
require('tabline')
require('quickfix')

-- Set leader keys before lazy.nvim
vim.g.mapleader = ' '
vim.g.maplocalleader = '\\'

-- Bootstrap lazy.nvim
local lazypath = vim.fn.stdpath('data') .. '/lazy/lazy.nvim'
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  local lazyrepo = 'https://github.com/folke/lazy.nvim.git'
  local out = vim.fn.system({
    'git', 'clone', '--filter=blob:none', '--branch=stable', lazyrepo, lazypath
  })
  if vim.v.shell_error ~= 0 then
    vim.api.nvim_echo({
      { 'Failed to clone lazy.nvim:\n', 'ErrorMsg' },
      { out, 'WarningMsg' },
      { '\nPress any key to exit...' },
    }, true, {})
    vim.fn.getchar()
    os.exit(1)
  end
end
vim.opt.rtp:prepend(lazypath)

-- Setup lazy.nvim
require('lazy').setup({
  spec = {
    { import = 'plugins' },
  },
  install = { colorscheme = { 'solarized' } },
  checker = { enabled = false },
})

-- Load configs after plugins are available
require('keymaps')

-- Set colorscheme
vim.opt.background = "dark"
vim.cmd([[colorscheme solarized]])

local function apply_highlight_overrides()
  -- Fix default intro screen highlight (the <Enter> keys)
  vim.api.nvim_set_hl(0, 'SpecialKey', { fg = '#268bd2', bg = 'NONE' })
  -- Telescope selection: yellow text on darker background
  vim.api.nvim_set_hl(0, 'TelescopeSelection', { fg = '#b58900', bg = '#073642', bold = true })
  -- Red error sign in the statusline; bg becomes the text colour because the statusline is reversed
  vim.api.nvim_set_hl(0, 'StatusLineDiagnosticError', { bg = '#dc322f', bold = true })
end

local hl_group = vim.api.nvim_create_augroup('UserHighlightOverrides', { clear = true })
vim.api.nvim_create_autocmd('ColorScheme', { group = hl_group, callback = apply_highlight_overrides })
apply_highlight_overrides()
