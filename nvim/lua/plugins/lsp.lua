return {
  {
    'neovim/nvim-lspconfig',
    dependencies = {
      'mason-org/mason.nvim',
      'mason-org/mason-lspconfig.nvim',
      'hrsh7th/cmp-nvim-lsp',
    },
    config = function()
      -- Configure diagnostics display
      vim.diagnostic.config({
        virtual_text = {
          prefix = '●',
          spacing = 4,
        },
        signs = {
          text = {
            [vim.diagnostic.severity.ERROR] = '✘',
            [vim.diagnostic.severity.WARN] = '▲',
            [vim.diagnostic.severity.HINT] = '⚑',
            [vim.diagnostic.severity.INFO] = '»',
          },
        },
        status = {
          -- Only ✘ is coloured: per-severity colours turn into solid blocks on the reversed statusline
          format = function(counts)
            local severity = vim.diagnostic.severity
            local signs = vim.diagnostic.config().signs.text
            local red_error_sign = '%#StatusLineDiagnosticError#' .. signs[severity.ERROR] .. '%*'
            local parts = {}
            for level = severity.ERROR, severity.HINT do
              if counts[level] then
                local sign = level == severity.ERROR and red_error_sign or signs[level]
                table.insert(parts, sign .. ' ' .. counts[level])
              end
            end
            return table.concat(parts, ' ')
          end,
        },
        underline = true,
        update_in_insert = false,
        severity_sort = true,
        float = {
          border = 'rounded',
          source = true,
          header = '',
          prefix = '',
        },
      })

      local ok_cmp, cmp_lsp = pcall(require, 'cmp_nvim_lsp')
      if ok_cmp then
        vim.lsp.config('*', {
          capabilities = cmp_lsp.default_capabilities(),
        })
      end

      local lsp_group = vim.api.nvim_create_augroup('UserLspConfig', { clear = true })
      vim.api.nvim_create_autocmd('LspAttach', {
        group = lsp_group,
        callback = function(args)
          local client = vim.lsp.get_client_by_id(args.data.client_id)
          if client and client.name == 'ruff' then
            client.server_capabilities.hoverProvider = false
          end
        end,
      })

      vim.lsp.config('lua_ls', {
        settings = {
          Lua = {
            diagnostics = {
              globals = { 'vim', 'MiniFiles' },
            },
          },
        },
      })

      require('mason').setup()
      require('mason-lspconfig').setup({
        ensure_installed = {
          'pyright',
          'ruff',
          'lua_ls',
          'bashls',
        },
        automatic_enable = false,
      })

      vim.lsp.enable({ 'pyright', 'ruff', 'lua_ls', 'bashls' })
    end,
  },
}
