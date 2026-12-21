-- Runs in after/ftplugin/ so $VIMRUNTIME/ftplugin/markdown.vim doesn't overwrite formatlistpat.
-- Emoji shortcuts: the ; prefix keeps them from firing while typing normal words.
local emojis = {
  [';done'] = '✅',
}

for trigger, emoji in pairs(emojis) do
  vim.keymap.set('i', trigger, emoji, { buffer = true })
end

local bullet_marker = [[^\s*[-*+]\s\+]]
local numbered_marker = [[^\s*\d\+[.)]\s\+]]

vim.opt_local.formatlistpat = bullet_marker .. [[\|]] .. numbered_marker
vim.opt_local.breakindentopt = 'list:-1'
