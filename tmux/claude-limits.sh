#!/usr/bin/env bash
# Claude usage limit bars on a second tmux status row, recorded by claude/statusline.sh.
# Run from status-right because a hidden row cannot run the script that shows it.

GRN='#859900'; YEL='#b58900'; RED='#dc322f'; MUTED='#586e75'; BRIGHT='#93a1a1'
LIMITS_DIR="$HOME/.claude/cache/usage-limits"
BAR_WIDTH=24
SECONDS_PER_DAY=86400

# The status bar redraws every second while Claude works; the limits change far less often.
CHECK_EVERY_SECONDS=5

due_for_check() {
  local now last_check
  now=$(date +%s)
  last_check=$(tmux show -gqv @claude_limits_checked_at)
  [ $((now - ${last_check:-0})) -ge "$CHECK_EVERY_SECONDS" ] || return 1
  tmux set -g @claude_limits_checked_at "$now"
}

claude_ttys() { ps -axo tty=,comm= | awk '$2 ~ /(^|\/)claude$/ { print "/dev/" $1 }'; }
pane_ttys() { tmux list-panes -a -F '#{pane_tty}'; }

# Not pane_current_command: it names the command Claude is running, not Claude.
claude_open_in_any_pane() {
  local ttys; ttys=$(claude_ttys)
  [ -n "$ttys" ] && pane_ttys | grep -qxF "$ttys"
}

pct_color() {
  if   [ "$1" -ge 90 ]; then printf '%s' "$RED"
  elif [ "$1" -ge 70 ]; then printf '%s' "$YEL"
  else printf '%s' "$GRN"; fi
}

repeat() {
  local out="" i
  for ((i = 0; i < $2; i++)); do out="$out$1"; done
  printf '%s' "$out"
}

# Rounds down so the bar never looks full before the limit is reached.
filled_cells() {
  local pct=$1 filled
  filled=$((pct * BAR_WIDTH / 100))
  if   [ "$filled" -gt "$BAR_WIDTH" ]; then filled=$BAR_WIDTH
  elif [ "$filled" -eq 0 ] && [ "$pct" -gt 0 ]; then filled=1; fi
  printf '%s' "$filled"
}

usage_bar() {
  local pct=$1 filled; filled=$(filled_cells "$pct")
  printf '#[fg=%s]%s#[fg=%s]%s#[fg=%s]⊣' \
    "$(pct_color "$pct")" "$(repeat '━' "$filled")" \
    "$MUTED" "$(repeat '─' $((BAR_WIDTH - filled)))" "$BRIGHT"
}

clock_time_or_weekday() {
  local epoch=$1 format=%a
  [ $((epoch - $(date +%s))) -lt "$SECONDS_PER_DAY" ] && format=%H:%M
  date -r "$epoch" "+$format"
}

is_future() { [ "${1:-0}" -gt "$(date +%s)" ] 2>/dev/null; }

limit_gauge() {
  local name=$1 pct resets_at
  [ -r "$LIMITS_DIR/$name" ] && read -r pct resets_at < "$LIMITS_DIR/$name"
  is_future "$resets_at" || return 0
  printf '   #[fg=%s]%s %s #[fg=%s]%s%% #[fg=%s](%s)' "$MUTED" "$name" "$(usage_bar "$pct")" \
    "$(pct_color "$pct")" "$pct" "$MUTED" "$(clock_time_or_weekday "$resets_at")"
}

# Setting an option redraws the status bar, which would rerun this script.
set_option_if_changed() {
  local option=$1 value=$2
  [ "$(tmux show -gqv "$option")" = "$value" ] || tmux set -g "$option" "$value"
}

show_limits_row() {
  set_option_if_changed @claude_limits "$1"
  set_option_if_changed status 2
}
hide_limits_row() { set_option_if_changed status on; }

due_for_check || exit 0

gauges=""
claude_open_in_any_pane && gauges="$(limit_gauge 5h)$(limit_gauge 7d)$(limit_gauge fable)"

if [ -n "$gauges" ]; then
  show_limits_row " #[fg=$MUTED]claude$gauges"
else
  hide_limits_row
fi
