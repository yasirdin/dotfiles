#!/usr/bin/env bash
# tmux-resurrect post-save hook: makes each Claude pane reopen its own conversation.
# Relies on ~/.claude/sessions/<pid>.json, which Claude Code does not document.

saved_layout=$1
[ -r "$saved_layout" ] || exit 0
CLAUDE_DIR="$HOME/.claude"

tty_of_running_claude() {
  [ -n "$1" ] || return 0
  ps -o tty=,comm= -p "$1" 2>/dev/null | awk '
    $1 != "??" && $1 != "?" {
      cmd = $2
      for (i = 3; i <= NF; i++) cmd = cmd " " $i
      n = split(cmd, parts, "/")
      if (parts[n] == "claude") print "/dev/" $1
    }'
}

has_transcript() { compgen -G "$CLAUDE_DIR/projects/*/$1.jsonl" >/dev/null; }

# A session with no messages yet has no transcript, and resuming it would fail.
reopen_command() {
  if has_transcript "$1"; then printf 'claude --resume %s' "$1"; else printf 'claude'; fi
}

# Uses ASCII Unit Separator (\x1f) so empty fields never collapse under read
# and backslashes in paths are never doubled by @tsv.
claude_command_by_tty() {
  local pid session_id cwd tty
  jq -r 'select(.kind == "interactive" and .pid != null and .sessionId != null)
         | [(.pid | tostring), .sessionId, (.cwd // "")] | join("\u001f")' \
    "$CLAUDE_DIR"/sessions/*.json 2>/dev/null |
    while IFS=$'\x1f' read -r pid session_id cwd; do
      tty=$(tty_of_running_claude "$pid")
      [ -n "$tty" ] && printf '%s\t%s\t%s\n' "$tty" "$cwd" "$(reopen_command "$session_id")"
    done
}

tty_by_pane() {
  tmux list-panes -a -F "#{session_name}	#{window_index}	#{pane_index}	#{pane_tty}"
}

# Conversations can only be resumed from the directory they were started in.
with_claude_commands() {
  LC_ALL=C awk 'BEGIN { FS = OFS = "\t"; DIR = 8; COMMAND = 11 }
    input == "claude" { cwd[$1] = $2; command[$1] = $3; next }
    input == "panes"  { tty[$1, $2, $3] = $4; next }
    $1 == "pane" {
      session = $2; window = $3; pane = $6
      pane_tty = tty[session, window, pane]
      if (pane_tty in command) {
        if (cwd[pane_tty] != "") $DIR = ":" cwd[pane_tty]
        $COMMAND = ":" command[pane_tty]
      }
    }
    { print }
  ' input=claude <(claude_command_by_tty) input=panes <(tty_by_pane) input=layout "$saved_layout"
}

tmp="$saved_layout.tmp.$$"
trap 'rm -f "$tmp"' EXIT
with_claude_commands > "$tmp" && mv -f "$tmp" "$saved_layout"
