#!/usr/bin/env bash
# Claude Code Notification hook: flags the pane as blocked when Claude waits
# for permission or user input. Finds the pane by TTY since claude() unsets $TMUX.

enclosing_claude_tty() {
  ps -axo pid=,ppid=,tty=,comm= 2>/dev/null | awk -v self="$$" '
    {
      parent[$1] = $2; tty[$1] = $3
      cmd = $4
      for (i = 5; i <= NF; i++) cmd = cmd " " $i
      n = split(cmd, parts, "/")
      base[$1] = parts[n]
    }
    END {
      for (q = self; q > 1 && (q in parent); q = parent[q]) {
        if (base[q] == "claude" && tty[q] != "??" && tty[q] != "?") {
          print "/dev/" tty[q]
          exit
        }
        if (parent[q] == q) break
      }
    }'
}

pane_for_tty() {
  local target_tty=$1 pane tty
  tmux list-panes -a -F '#{pane_id} #{pane_tty}' 2>/dev/null |
    while read -r pane tty; do
      if [ "$tty" = "$target_tty" ]; then
        printf '%s' "$pane"
        break
      fi
    done
}

claude_tty=$(enclosing_claude_tty)
[ -n "$claude_tty" ] || exit 0

pane=$(pane_for_tty "$claude_tty")
[ -n "$pane" ] && tmux set -p -t "$pane" @claude_blocked 1 2>/dev/null || true
