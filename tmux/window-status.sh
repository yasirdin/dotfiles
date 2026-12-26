# Shared helpers for tmux/claude-window-status.sh and tmux/agy-window-status.sh.

STAMP_DIR="${TMPDIR:-/tmp}/tmux-status-${UID:-$(id -u)}"
REDRAW_SECONDS_WHILE_WORKING=1
REDRAW_SECONDS_OTHERWISE=5

set_global_if_changed() {
  local option=$1 value=$2
  [ "$(tmux show -gqv "$option")" = "$value" ] && return
  if [ -n "$value" ]; then tmux set -g "$option" "$value"
  else tmux set -gu "$option"; fi
}

set_pane_flag() {
  local pane=$1 option=$2 value=${3:+1}
  [ "$(tmux show -pqv -t "$pane" "$option")" = "$value" ] && return
  if [ -n "$value" ]; then tmux set -p -t "$pane" "$option" "$value"
  else tmux set -p -t "$pane" -u "$option"; fi
}

due_for_check() {
  local key=$1 every_seconds=$2 now last_check=0 stamp="$STAMP_DIR/$1"
  now=$(date +%s)
  [ -r "$stamp" ] && IFS= read -r last_check < "$stamp"
  [ $((now - ${last_check:-0})) -ge "$every_seconds" ] || return 1
  [ -d "$STAMP_DIR" ] || mkdir -p "$STAMP_DIR" 2>/dev/null
  printf '%s\n' "$now" > "$stamp" 2>/dev/null
}

# Prints "<tty> <pid>" for every running process whose basename matches $1.
tool_processes() {
  local tool=$1
  ps -axo tty=,pid=,comm= 2>/dev/null | awk -v tool="$tool" '
    {
      cmd = $3
      for (i = 4; i <= NF; i++) cmd = cmd " " $i
      n = split(cmd, parts, "/")
      if (parts[n] == tool) print "/dev/" $1, $2
    }'
}

tick_finished_panes() {
  local working_expr=$1 was_opt=$2 done_opt=$3 blocked_opt=${4:-} clear_blocked=${5:-}
  local window_visible='#{&&:#{window_active},#{session_attached}}'
  local not_hidden_by_zoom='#{||:#{!:#{window_zoomed_flag}},#{pane_active}}'
  local pane_visible="#{&&:${window_visible},${not_hidden_by_zoom}}"
  local blocked_expr=""
  [ -n "$blocked_opt" ] && blocked_expr="#{${blocked_opt}}"
  local state_fmt="#{pane_id}|${working_expr}|#{${was_opt}}|#{${done_opt}}|${blocked_expr}|${pane_visible}"
  local pane working was_working done_flag blocked_flag in_view

  while IFS='|' read -r pane working was_working done_flag blocked_flag in_view; do
    [ "$in_view" = 1 ] || in_view=""
    [ "$working" = 1 ] || working=""

    if [ -n "$in_view" ]; then
      [ -n "$done_flag" ] && tmux set -p -t "$pane" -u "$done_opt"
      [ -n "$clear_blocked" ] && [ -n "$blocked_flag" ] && tmux set -p -t "$pane" -u "$blocked_opt"
    elif [ -n "$was_working" ] && [ -z "$working" ] && [ -z "$done_flag" ] && [ -z "$blocked_flag" ]; then
      tmux set -p -t "$pane" "$done_opt" 1
    fi

    if [ -n "$working" ] && [ -n "$clear_blocked" ] && [ -n "$blocked_flag" ]; then
      tmux set -p -t "$pane" -u "$blocked_opt"
    fi

    if [ "$was_working" != "$working" ]; then
      if [ -n "$working" ]; then tmux set -p -t "$pane" "$was_opt" 1
      else tmux set -p -t "$pane" -u "$was_opt"; fi
    fi
  done < <(tmux list-panes -a -F "$state_fmt")
}

any_agent_working() {
  tmux list-panes -a -F '#{E:@agent_working}' | grep -qx 1
}

set_redraw_rate() {
  if any_agent_working; then
    set_global_if_changed status-interval "$REDRAW_SECONDS_WHILE_WORKING"
  else
    set_global_if_changed status-interval "$REDRAW_SECONDS_OTHERWISE"
  fi
}
