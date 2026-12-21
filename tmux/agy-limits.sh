#!/usr/bin/env bash
# Antigravity (agy) usage limit bars on a tmux status row, recorded by agy/statusline.sh.
# Run from status-right because a hidden row cannot run the script that shows it.
source "$(dirname "$(readlink -f "$0")")/usage-bars.sh" || exit 1

# Up to four gauges share this row, so they are shorter than Claude's.
BAR_WIDTH=16
LIMITS_FILE="${XDG_CACHE_HOME:-$HOME/.cache}/agy-usage-limits"
CHECK_EVERY_SECONDS=5

gauges_by_model_group() {
  local group window pct resets_at gauge labelled_group="" out=""
  [ -r "$LIMITS_FILE" ] || return 0
  while IFS=$'\t' read -r group window pct resets_at; do
    [ -n "$group" ] && [ -n "$window" ] || continue
    gauge=$(gauge_even_if_unused "$window" "$pct" "$resets_at")
    if [ "$group" != "$labelled_group" ]; then
      out="$out   #[fg=$MUTED]$group"
      labelled_group=$group
    fi
    out="$out$gauge"
  done < "$LIMITS_FILE"
  printf '%s' "$out"
}

due_for_check @agy_limits_checked_at "$CHECK_EVERY_SECONDS" || exit 0

row=""
if open_in_any_pane agy; then
  gauges=$(gauges_by_model_group)
  [ -n "$gauges" ] && row=" #[fg=$MUTED]agy$gauges"
fi
set_limit_row @agy_limits "$row"
