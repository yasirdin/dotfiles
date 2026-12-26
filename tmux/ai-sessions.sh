#!/usr/bin/env bash
# Interactive popout listing all Claude Code and Antigravity (agy) panes across
# tmux sessions with live-flickering status and pane preview.
set -o pipefail
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
export SHELL="/bin/sh"

RED=$'\033[38;2;220;50;47m'
YEL=$'\033[38;2;181;137;0m'
GRN=$'\033[38;2;133;153;0m'
CYAN=$'\033[38;2;42;161;152m'
MUTED=$'\033[38;2;88;110;117m'
RESET=$'\033[0m'

list_ai_panes() {
  local pane_fmt='#{pane_id}	#{session_name}	#{session_attached}	#{window_index}	#{window_name}	#{@claude_pane}	#{@agy_pane}	#{E:@agent_blocked}	#{E:@agent_working}	#{E:@agent_done}	#{E:@agent_flipping_circle}	#{pane_title}'

  tmux list-panes -a -F "$pane_fmt" 2>/dev/null | LC_ALL=C awk -F '\t' \
    -v red="$RED" -v yel="$YEL" -v grn="$GRN" -v cyan="$CYAN" -v muted="$MUTED" -v reset="$RESET" '
    {
      tool = ($6 == "1") ? "claude" : (($7 == "1") ? "agy" : "")
      if (tool == "") next

      pane_id = $1; sess = $2; attached = ($3 == "1"); widx = $4; wname = $5
      blocked = ($8 == "1"); working = ($9 == "1"); done = ($10 == "1")
      circle = $11; title = $12
      sub(/^(◐|◓|◑|◒|✳) +/, "", title)

      if (blocked)   { rank = 1; badge = red "! blocked" reset }
      else if (working) { rank = 2; badge = yel circle " working" reset }
      else if (done) { rank = 3; badge = grn "✓ done   " reset }
      else           { rank = 4; badge = muted "· idle   " reset }

      loc = attached ? (widx ":" wname) : ("[" sess "] " widx ":" wname)
      line = sprintf("%s\t%s   %s%-6s%s   %-22s   %s%s%s",
        pane_id, badge, cyan, tool, reset, loc, muted, title, reset)
      bucket[rank] = bucket[rank] line "\n"
    }
    END {
      for (r = 1; r <= 4; r++) printf "%s", bucket[r]
    }'
}

start_reload_ticker() {
  local sock=$1 script=$2
  (
    sleep_pid=""
    trap '[ -n "$sleep_pid" ] && kill "$sleep_pid" 2>/dev/null; exit 0' TERM INT
    waited=0
    while [ ! -S "$sock" ] && [ "$waited" -lt 20 ]; do
      sleep 0.05 & sleep_pid=$!; wait "$sleep_pid"
      waited=$((waited + 1))
    done
    while [ -S "$sock" ]; do
      sleep 1 & sleep_pid=$!; wait "$sleep_pid"
      [ -S "$sock" ] || break
      curl -s --unix-socket "$sock" -X POST http://localhost/ \
        -d "reload-sync($script --list)" >/dev/null 2>&1 || break
    done
  ) </dev/null >/dev/null 2>&1 &
  TICKER_PID=$!
}

pick_ai_pane() {
  local sock=$1
  list_ai_panes | fzf \
    --ansi \
    --reverse \
    --no-sort \
    --disabled \
    --no-input \
    --no-info \
    --delimiter=$'\t' \
    --with-nth=2.. \
    --id-nth=1 \
    --track \
    --listen-unsafe="$sock" \
    --pointer='▸' \
    --header='AI sessions   j/k:move  J/K,C-d/C-u:scroll preview  l/Enter:jump  q/Esc:close' \
    --bind='j:down,k:up,g:first,G:last,l:accept,h:ignore,q:abort,J:preview-down,K:preview-up,ctrl-d:preview-half-page-down,ctrl-u:preview-half-page-up' \
    --color='bg:#002b36,bg+:#073642,fg:#839496,fg+:#eee8d5,pointer:#b58900,header:#586e75,border:#586e75' \
    --preview='tmux capture-pane -ep -S -200 -t {1}' \
    --preview-window='down:65%:border-top:follow'
}

jump_to_pane() {
  local pane_id=$1
  tmux switch-client -t "$pane_id"
  tmux select-pane -t "$pane_id"
}

if [ "${1:-}" = "--list" ]; then
  list_ai_panes
  exit 0
fi

umask 077
sock="${TMPDIR:-/tmp}/tmux-ai-sessions-$$.sock"
rm -f "$sock"
start_reload_ticker "$sock" "$0"
trap 'kill "$TICKER_PID" 2>/dev/null; rm -f "$sock"' EXIT

selected=$(pick_ai_pane "$sock") || exit 0
pane_id=${selected%%$'\t'*}
[ -n "$pane_id" ] && jump_to_pane "$pane_id"
