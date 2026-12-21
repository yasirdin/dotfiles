-- Wrapped text lines up under the message: breakindent indents by the length of the formatlistpat match
local optional_path = [[\(.\{-}\s\{2,}\)\=]]
local location = [[\d\+:\d*\s\+]]
local optional_type = [[\(\(error\|warning\|info\|note\|hint\)\s\+\)\=]]

vim.opt_local.wrap = true
vim.opt_local.breakindent = true
vim.opt_local.breakindentopt = 'list:-1'
vim.opt_local.formatlistpat = '^' .. optional_path .. location .. optional_type
