#!/usr/bin/env bash
# Keeps the pane options behind the Claude markers in the window list (.tmux.conf) current.
# Run from status-right and on each window switch.

CLAUDE_DIR="$HOME/.claude"

# The working circle flips with the clock's seconds, so it needs a redraw every second.
REDRAW_SECONDS_WHILE_CLAUDE_WORKS=1
REDRAW_SECONDS_OTHERWISE=5
BACKGROUND_CHECK_EVERY_SECONDS=5
# Agents cut off with their session are never marked finished.
AGENT_GONE_AFTER_SILENT_MINUTES=10

# "|" because read merges consecutive tabs, losing empty fields.
PANE_STATE='#{pane_id}|#{E:@claude_working}|#{@claude_was_working}|#{&&:#{window_active},#{session_attached}}'

# Setting an option redraws the status bar, which would rerun this script.
set_option_if_changed() {
  local scope=$1 option=$2 value=$3
  [ "$(tmux show $scope -qv "$option")" = "$value" ] && return
  if [ -n "$value" ]; then tmux set $scope "$option" "$value"
  else tmux set $scope -u "$option"; fi
}

set_pane_flag() { set_option_if_changed "-p -t $1" "$2" "${3:+1}"; }

due_for_background_check() {
  local now last_check
  now=$(date +%s)
  last_check=$(tmux show -gqv @claude_background_checked_at)
  [ $((now - ${last_check:-0})) -ge "$BACKGROUND_CHECK_EVERY_SECONDS" ] || return 1
  tmux set -g @claude_background_checked_at "$now"
}

# Agents from before this Claude process started belong to an earlier run of the session.
has_running_agent() {
  local session_id=$1 process_started=$2 transcript
  for transcript in $(find "$CLAUDE_DIR"/projects/*/"$session_id"/subagents -name 'agent-*.jsonl' \
                        -mmin -"$AGENT_GONE_AFTER_SILENT_MINUTES" 2>/dev/null); do
    [ "$(stat -f %m "$transcript")" -ge "$process_started" ] || continue
    grep -q '"finished":true' "${transcript%.jsonl}.meta.json" 2>/dev/null || return 0
  done
  return 1
}

# ~/.claude/sessions/<pid>.json is undocumented; its status is "shell" while a background command runs.
works_in_background() {
  local claude_pid=$1 status session_id process_started
  IFS=$'\t' read -r status session_id process_started < <(jq -r \
    '[.status, .sessionId, (.startedAt / 1000 | floor)] | @tsv' "$CLAUDE_DIR/sessions/$claude_pid.json" 2>/dev/null)
  [ "$status" = shell ] || has_running_agent "$session_id" "$process_started"
}

mark_background_work() {
  local claude_by_tty pane tty claude_pid background
  claude_by_tty=$(ps -axo tty=,pid=,comm= | awk '$3 ~ /(^|\/)claude$/ { print "/dev/" $1, $2 }')
  tmux list-panes -a -F '#{pane_id} #{pane_tty}' |
    while read -r pane tty; do
      claude_pid=$(awk -v tty="$tty" '$1 == tty { print $2; exit }' <<< "$claude_by_tty")
      background=""
      [ -n "$claude_pid" ] && works_in_background "$claude_pid" && background=1
      set_pane_flag "$pane" @claude_background "$background"
    done
}

# A tick marks a pane that finished out of view; seeing the pane clears it.
tick_finished_panes() {
  local pane working was_working in_view
  tmux list-panes -a -F "$PANE_STATE" |
    while IFS='|' read -r pane working was_working in_view; do
      [ "$in_view" = 1 ] || in_view=""
      [ "$working" = 1 ] || working=""
      [ -n "$was_working" ] && [ -z "$working" ] && [ -z "$in_view" ] && set_pane_flag "$pane" @claude_done 1
      [ -n "$in_view" ] && set_pane_flag "$pane" @claude_done ""
      set_pane_flag "$pane" @claude_was_working "$working"
    done
}

claude_working_anywhere() {
  tmux list-panes -a -F '#{E:@claude_working}' | grep -qx 1
}

set_redraw_rate() {
  if claude_working_anywhere; then
    set_option_if_changed -g status-interval "$REDRAW_SECONDS_WHILE_CLAUDE_WORKS"
  else
    set_option_if_changed -g status-interval "$REDRAW_SECONDS_OTHERWISE"
  fi
}

due_for_background_check && mark_background_work
tick_finished_panes
set_redraw_rate
