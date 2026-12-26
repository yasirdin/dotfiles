#!/usr/bin/env bash
# Updates pane options behind Claude Code markers in .tmux.conf.
source "$(dirname "$(readlink -f "$0")")/window-status.sh" || exit 1

CLAUDE_DIR="$HOME/.claude"
BACKGROUND_CHECK_EVERY_SECONDS=5
AGENT_GONE_AFTER_SILENT_MINUTES=10

has_running_agent() {
  local session_id=$1 process_started=$2 transcript
  [ -n "$session_id" ] && [ "${process_started:-0}" -gt 0 ] 2>/dev/null || return 1

  while IFS= read -r -d '' transcript; do
    [ "$(stat -f %m "$transcript" 2>/dev/null || printf 0)" -ge "$process_started" ] || continue
    grep -qE '"finished"[[:space:]]*:[[:space:]]*true' "${transcript%.jsonl}.meta.json" 2>/dev/null || return 0
  done < <(find "$CLAUDE_DIR"/projects/*/"$session_id"/subagents -name 'agent-*.jsonl' \
                -mmin -"$AGENT_GONE_AFTER_SILENT_MINUTES" -print0 2>/dev/null)
  return 1
}

works_in_background() {
  local claude_pid=$1 status="" session_id="" process_started=0
  local session_file="$CLAUDE_DIR/sessions/$claude_pid.json"
  [ -r "$session_file" ] || return 1

  IFS='|' read -r status session_id process_started < <(jq -r \
    '[(.status // ""), (.sessionId // ""), ((.startedAt // 0) / 1000 | floor | tostring)] | join("|")' \
    "$session_file" 2>/dev/null)
  [ "$status" = shell ] || has_running_agent "$session_id" "$process_started"
}

mark_background_work() {
  local procs pane tty claude_pids pid background
  procs=$(tool_processes claude)

  while read -r pane tty; do
    claude_pids=$(awk -v tty="$tty" '$1 == tty { print $2 }' <<< "$procs")
    set_pane_flag "$pane" @claude_pane "$claude_pids"
    background=""
    for pid in $claude_pids; do
      if works_in_background "$pid"; then
        background=1
        break
      fi
    done
    set_pane_flag "$pane" @claude_background "$background"
    [ -z "$claude_pids" ] && set_pane_flag "$pane" @claude_blocked ""
  done < <(tmux list-panes -a -F '#{pane_id} #{pane_tty}')
}

due_for_check claude_background "$BACKGROUND_CHECK_EVERY_SECONDS" && mark_background_work
tick_finished_panes '#{E:@claude_working}' @claude_was_working @claude_done @claude_blocked clear_blocked
set_redraw_rate
