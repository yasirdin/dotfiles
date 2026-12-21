return {
  {
    'numToStr/Navigator.nvim',
    config = function()
      local nav = require('Navigator')
      nav.setup()

      local map = vim.keymap.set
      map({ 'n', 't' }, '<C-h>', nav.left, { silent = true, desc = 'Navigate pane left' })
      map({ 'n', 't' }, '<C-j>', nav.down, { silent = true, desc = 'Navigate pane down' })
      map({ 'n', 't' }, '<C-k>', nav.up, { silent = true, desc = 'Navigate pane up' })
      map({ 'n', 't' }, '<C-l>', nav.right, { silent = true, desc = 'Navigate pane right' })
      map({ 'n', 't' }, '<C-p>', nav.previous, { silent = true, desc = 'Navigate previous pane' })
    end,
  },
}
