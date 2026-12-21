# Claude Code config

## statusline.sh

Custom Claude Code status line (using shared helpers in `lib/statusline.sh`). Reads session JSON on stdin and prints:

```
Opus high · main* · +156/-23 · ctx 42% · $0.34 · cpu 6% mem 199M (1%) · all cpu 12% mem 650M (4%)
```

- **model + effort** — model name and reasoning effort (effort hidden if unsupported)
- **git branch + dirty** — branch name (or `@sha` when detached), yellow with `*` when there are uncommitted changes
- **diff stat** — lines added/removed vs the default branch (falls back to uncommitted-only)
- **context window %** — green <70, yellow 70–89, red 90+
- **cost** — session cost estimate
- **process footprint** — session and fleet CPU/RAM, cached for 5s alongside git stats

Usage limits appear once on a second tmux status row (Pro/Max only, after the first response):

```
claude   5h ━━━━━━──────────────────⊣ 27% (19:10)   7d ━━━━━━━━━━──────────────⊣ 45% (Tue)
```

`statusline.sh` records 5h/7d from stdin (plus an optional async 5-minute OAuth poll via macOS Keychain for the `fable` weekly gauge) and `tmux/claude-limits.sh` draws them. The row hides when Claude isn't open in any tmux pane.

## Activity markers in tmux

`tmux/claude-window-status.sh` tracks replying panes (spinner in pane title) and background shell/subagent work (from `~/.claude/sessions/<pid>.json`) to show flickering `●`/`○` and `✓` markers in the status bar and `choose-tree` (`prefix + w` / `prefix + s`).

## Restoring Claude sessions with tmux

`tmux/save-claude-sessions.sh` (hooked into `tmux-resurrect` / `tmux-continuum`) adds each Claude pane's conversation ID to the saved layout so panes reopen where they were.

## Install

- `make symlink` links `claude/statusline.sh`, `claude/themes/solarized-blend.json`, and `tmux/claude-*.sh`.
- `make configure-claude` merges `claude/settings.partial.json` into `~/.claude/settings.json` via `lib/merge-settings.jq`.
