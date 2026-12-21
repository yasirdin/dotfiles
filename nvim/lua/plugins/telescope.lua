return {
  {
    'nvim-telescope/telescope.nvim',
    dependencies = {
      'nvim-lua/plenary.nvim',
      {
        'nvim-telescope/telescope-fzf-native.nvim',
        build = 'make',
      },
    },
    config = function()
      local map = vim.keymap.set
      local theme = 'ivy'

      map('n', '<leader>f', string.format('<cmd>Telescope find_files theme=%s<CR>', theme), { silent = true, desc = 'Find files' })
      map('n', '<leader>b', string.format('<cmd>Telescope buffers theme=%s<CR>', theme), { silent = true, desc = 'Find buffers' })
      map('n', '<leader>g', string.format('<cmd>Telescope live_grep theme=%s<CR>', theme), { silent = true, desc = 'Live grep' })

      require('telescope').setup {
        pickers = {
          find_files = { disable_devicons = true },
          buffers = { disable_devicons = true },
          live_grep = { disable_devicons = true },
          lsp_references = { disable_devicons = true },
          lsp_definitions = { disable_devicons = true },
          lsp_implementations = { disable_devicons = true },
        },
        extensions = {
          fzf = {
            fuzzy = true,
            override_generic_sorter = true,
            override_file_sorter = true,
            case_mode = 'smart_case',
          },
        },
      }

      pcall(require('telescope').load_extension, 'fzf')
    end,
  },
}
