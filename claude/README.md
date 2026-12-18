# Claude Code config

## statusline.sh

Custom Claude Code status line. Reads the session JSON on stdin and prints:

```
Opus high · main* · +156/-23 · ctx 42% · $0.34
```

- **model + effort** — model name and reasoning effort (effort hidden if unsupported)
- **git branch + dirty** — branch name, yellow with `*` when there are uncommitted changes
- **diff stat** — lines added/removed vs the default branch (committed branch
  changes + uncommitted edits), like an MR diff. Falls back to uncommitted-only
  when the default branch can't be resolved.
- **context window %** — green <70, yellow 70–89, red 90+
- **cost** — session cost estimate

Usage limits apply to the whole account, so they appear once, on a second tmux
status row, instead of in every pane (Pro/Max only, after the first response):

```
claude   5h ━━━━━━──────────────────⊣ 27% (19:10)   7d ━━━━━━━━━━──────────────⊣ 45% (Tue)
```

`⊣` marks the limit, followed by the percentage used and when the window resets.
`statusline.sh` records the numbers and `tmux/claude-limits.sh` draws them. The
row is hidden when Claude isn't open in any tmux pane.

Requires `jq`. Colors target a Solarized theme; truecolor (`COLORTERM=truecolor`).

## Restoring Claude sessions with tmux

tmux-continuum saves the tmux layout every 5 minutes and restores it when the
server starts. `tmux/save-claude-sessions.sh` adds each pane's conversation ID to
the save, so Claude panes reopen where they were. Running work, unsent prompts and
the permission mode are not restored. `prefix + Ctrl-s` saves immediately.

## themes/solarized-blend.json

Custom Claude Code theme that blends message/prompt backgrounds into the
Solarized base (`userMessageBackground` etc.). Symlinked to
`~/.claude/themes/solarized-blend.json`.

## Install

`~/.claude/settings.json` is **not** tracked here (it holds account-specific
hooks, plugins, and tokens), so `make` reproduces the Claude setup in two steps:

- `make symlink` links `statusline.sh` and `themes/solarized-blend.json` into
  `~/.claude/`.
- `make configure-claude` merges the tracked prefs from
  `claude/settings.partial.json` into `~/.claude/settings.json` with jq
  (`.[0] * .[1]`), non-destructively (all other keys kept).

Both run as part of `make all`. To track another preference, add its key to
`claude/settings.partial.json`.
