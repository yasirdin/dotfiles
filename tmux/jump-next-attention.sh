#!/usr/bin/env bash
# Jumps straight to the next blocked (!) AI pane, or else the next done (✓) pane.

find_next_attention_pane() {
  local current_pane
  current_pane=$(tmux display-message -p '#{pane_id}' 2>/dev/null)

  tmux list-panes -a -F '#{pane_id}	#{E:@agent_blocked}	#{E:@agent_done}' 2>/dev/null |
    awk -F '\t' -v cur="$current_pane" '
      $1 == cur { next }
      $2 == "1" && blocked == "" { blocked = $1 }
      $3 == "1" && done == ""    { done = $1 }
      END {
        if (blocked != "") print blocked
        else if (done != "") print done
      }'
}

nothing_waiting_notice() {
  local working
  working=$(tmux list-panes -a -F '#{E:@agent_working}' 2>/dev/null | grep -cx 1)
  if [ "$working" -gt 0 ]; then printf 'Nothing waiting on you, %s still working' "$working"
  else printf 'No AI panes waiting on you'; fi
}

target=$(find_next_attention_pane)
if [ -n "$target" ]; then
  tmux switch-client -t "$target" 2>/dev/null || true
  tmux select-window -t "$target"
  tmux select-pane -t "$target"
else
  "$(dirname "$(readlink -f "$0")")/toast.sh" "$(nothing_waiting_notice)"
fi
