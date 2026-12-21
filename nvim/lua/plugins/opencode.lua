return {
  'NickvanDyke/opencode.nvim',
  dependencies = {
    {
      'folke/snacks.nvim',
      opts = {
        input = {},
        picker = {},
        terminal = { auto_close = false },
      },
    },
  },
  init = function()
    vim.g.opencode_opts = {}
  end,
  keys = {
    { '<leader>oa', function() require('opencode').ask() end, mode = { 'n', 'x' }, desc = 'Ask opencode' },
    { '<leader>os', function() require('opencode').select() end, desc = 'Select opencode action' },
    { '<leader>ot', function() require('opencode').toggle() end, desc = 'Toggle opencode' },
  },
}
