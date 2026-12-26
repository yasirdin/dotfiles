#!/usr/bin/env bash
# Updates pane options behind Antigravity (agy) markers in .tmux.conf.
source "$(dirname "$(readlink -f "$0")")/window-status.sh" || exit 1

PROCESS_CHECK_EVERY_SECONDS=5

clear_exited_panes() {
  local ttys pane tty
  ttys=$(tool_processes agy | awk '{ print $1 }')

  while read -r pane tty; do
    if grep -qxF "$tty" <<< "$ttys"; then
      set_pane_flag "$pane" @agy_pane 1
    else
      set_pane_flag "$pane" @agy_pane ""
      set_pane_flag "$pane" @agy_working ""
      set_pane_flag "$pane" @agy_blocked ""
      set_pane_flag "$pane" @agy_conversation ""
      set_pane_flag "$pane" @agy_cwd ""
    fi
  done < <(tmux list-panes -a -F '#{pane_id} #{pane_tty}')
}

due_for_check agy_process "$PROCESS_CHECK_EVERY_SECONDS" && clear_exited_panes
tick_finished_panes '#{@agy_working}' @agy_was_working @agy_done @agy_blocked
set_redraw_rate
