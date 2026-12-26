# Antigravity (`agy`) config

## statusline.sh

Custom Antigravity status line (using shared helpers in `lib/statusline.sh`). Reads session JSON on stdin and prints two lines:

```
Gemini Neon high · main* · +156/-23 · ctx 42% · cpu 6% mem 199M (1%) · all cpu 12% mem 650M (4%)
-- INSERT -- · auto
```

- **Line 1:** model + effort, git branch + diff stat, context %, and process footprint (cached for 5s).
- **Line 2:** Vim mode (`-- INSERT --` / `-- NORMAL --`) and execution mode (`default`, `accept-edits`, `auto`, `plan`).

Account quota limits appear on their own tmux status row via `tmux/agy-limits.sh` while `agy` is open:

```
agy   gemini   5h ───────⊣ 0% (01:52)   7d ━──────⊣ 7% (Mon)   claude/gpt   5h ───────⊣ 0%   7d ───────⊣ 0%
```

## Activity markers & session restore in tmux

`agy/statusline.sh` sets `@agy_working` while `agent_state` is `working`, `tool_use`, or `reviewing` (or while subagents/tasks are running), `@agy_blocked` (`!`) while `tool_confirmation_pending` is true, and `@agy_conversation` / `@agy_cwd` for session restore.

- `tmux/agy-window-status.sh` clears exited panes and tracks `@agy_done` (`✓`) in the status bar, `choose-tree` (`prefix + w` / `prefix + s`), the AI sessions popout (`prefix + A`), and `prefix + Tab` (jump to next blocked or done pane).
- `tmux/save-agy-sessions.sh` (dispatched by `tmux/save-ai-sessions.sh` via `tmux-resurrect` / `tmux-continuum`) rewrites saved `agy` panes to `agy --resume <conversation_id>` in their saved working directory.

## Theme & Settings

- `agy/themes/solarized-blend.json` — Solarized Dark base with `#b1b9f9` lavender accent (paired with indexed color `236` in `alacritty/alacritty.toml`).
- `agy/settings.partial.json` — tracks `altScreenMode`, `colorScheme`, `editorMode`, `vimInsertFirst`, and `statusLine`.

## Install

`make configure-agy` links `agy/statusline.sh` and `agy/themes/solarized-blend.json` into `~/.gemini/antigravity-cli/` and merges `agy/settings.partial.json` into `~/.gemini/antigravity-cli/settings.json` via `lib/merge-settings.jq`.
