#!/usr/bin/env bash
# Claude usage limit bars on a tmux status row, recorded by claude/statusline.sh.
# Run from status-right because a hidden row cannot run the script that shows it.
source "$(dirname "$(readlink -f "$0")")/usage-bars.sh" || exit 1

LIMITS_DIR="$HOME/.claude/cache/usage-limits"
CHECK_EVERY_SECONDS=5

recorded_gauge() {
  local name=$1 pct resets_at
  [ -r "$LIMITS_DIR/$name" ] && read -r pct resets_at < "$LIMITS_DIR/$name"
  limit_gauge "$name" "$pct" "$resets_at"
}

due_for_check @claude_limits_checked_at "$CHECK_EVERY_SECONDS" || exit 0

gauges=""
open_in_any_pane claude && gauges="$(recorded_gauge 5h)$(recorded_gauge 7d)$(recorded_gauge fable)"

row=""
[ -n "$gauges" ] && row=" #[fg=$MUTED]claude$gauges"
set_limit_row @claude_limits "$row"
