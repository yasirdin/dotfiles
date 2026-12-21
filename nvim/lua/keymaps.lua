local map = vim.keymap.set

map('n', '<Esc>', '<cmd>nohlsearch<CR>', { silent = true, desc = 'Clear search highlight' })

map('n', '<leader>e', function()
  if MiniFiles.close() then
    return
  end
  local name = vim.bo.buftype == '' and vim.api.nvim_buf_get_name(0) or ''
  if name ~= '' and vim.uv.fs_stat(name) then
    MiniFiles.open(name)
  else
    MiniFiles.open(vim.uv.cwd())
  end
end, { silent = true, desc = 'Toggle file explorer' })

map('n', '<leader>d', vim.diagnostic.open_float, { silent = true, desc = 'Show diagnostic' })
map('n', '<leader>q', vim.diagnostic.setloclist, { silent = true, desc = 'Diagnostics to loclist' })

map('n', 'grr', '<cmd>Telescope lsp_references<CR>', { silent = true, desc = 'LSP references (Telescope)' })
map('n', 'gd', '<cmd>Telescope lsp_definitions<CR>', { silent = true, desc = 'LSP definitions (Telescope)' })
map('n', 'gri', '<cmd>Telescope lsp_implementations<CR>', { silent = true, desc = 'LSP implementations (Telescope)' })
