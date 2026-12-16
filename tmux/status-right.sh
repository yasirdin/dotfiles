#!/usr/bin/env bash
# tmux status-right segment: CPU, memory and swap, Solarized severity colors.
# CPU and memory are scaled so 100% marks where performance starts to degrade.

GRN='#859900'; YEL='#b58900'; RED='#dc322f'; MUTED='#586e75'

pct_color() {
  local p=${1%%.*}
  if   [ "${p:-0}" -ge 90 ]; then printf '%s' "$RED"
  elif [ "${p:-0}" -ge 70 ]; then printf '%s' "$YEL"
  else printf '%s' "$GRN"; fi
}

# 1-minute load average over core count; past 100% threads are queuing.
cpu_saturation_pct() {
  sysctl -n vm.loadavg | awk -v cores="$(sysctl -n hw.ncpu)" \
    '{ if (cores > 0) printf "%.0f", 100 * $2 / cores }'
}

# Pressure, not occupancy: at 100% the reclaimable pool is gone, swap begins.
memory_pressure_pct() {
  memory_pressure 2>/dev/null | awk -F': *' \
    '/free percentage/ { gsub("%", "", $2); printf "%.0f", 100 - $2 }'
}

# An amount, not a percentage: macOS grows the swap total on demand.
swap_used() {
  sysctl -n vm.swapusage | awk '{
    used_mb = $6 + 0
    if (used_mb >= 1024) printf "%.1fG", used_mb / 1024
    else                 printf "%.0fM", used_mb
  }'
}

cpu=$(cpu_saturation_pct)
mem=$(memory_pressure_pct)
swap=$(swap_used)

out=""
[ -n "$cpu" ] && out="#[fg=$MUTED]cpu #[fg=$(pct_color "$cpu")]${cpu}%"
[ -n "$mem" ] && out="$out #[fg=$MUTED]mem #[fg=$(pct_color "$mem")]${mem}%"
[ -n "$swap" ] && out="$out #[fg=$MUTED]swap ${swap}"
printf '%s' "$out"
