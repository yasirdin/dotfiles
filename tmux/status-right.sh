#!/usr/bin/env bash
# tmux status-right segment: CPU, memory and swap, cached for 5s.

GRN='#859900'; YEL='#b58900'; RED='#dc322f'; MUTED='#586e75'
CACHE_TTL_SECONDS=5
CACHE_DIR="${TMPDIR:-/tmp}/tmux-status-${UID:-$(id -u)}"
CACHE_FILE="$CACHE_DIR/status-right"
NOW=$(date +%s)

pct_color() {
  local pct=${1%%.*}
  if   [ "${pct:-0}" -ge 90 ]; then printf '%s' "$RED"
  elif [ "${pct:-0}" -ge 70 ]; then printf '%s' "$YEL"
  else printf '%s' "$GRN"; fi
}

cpu_saturation_pct() {
  sysctl -n vm.loadavg | LC_ALL=C awk -v cores="$(sysctl -n hw.ncpu)" \
    '{ if (cores > 0) printf "%.0f", 100 * $2 / cores }'
}

memory_pressure_pct() {
  memory_pressure 2>/dev/null | LC_ALL=C awk -F': *' \
    '/free percentage/ { gsub("%", "", $2); printf "%.0f", 100 - $2; exit }'
}

swap_used() {
  sysctl -n vm.swapusage | LC_ALL=C awk '{
    used_mb = $6 + 0
    if (used_mb >= 1024) printf "%.1fG", used_mb / 1024
    else                 printf "%.0fM", used_mb
  }'
}

read_fresh_cache() {
  local saved_at=0 cached_out=""
  [ -r "$CACHE_FILE" ] || return 1
  { IFS= read -r saved_at; IFS= read -r cached_out; } < "$CACHE_FILE"
  [ $((NOW - ${saved_at:-0})) -lt "$CACHE_TTL_SECONDS" ] && [ -n "$cached_out" ] || return 1
  printf '%s' "$cached_out"
}

write_cache() {
  [ -d "$CACHE_DIR" ] || mkdir -p "$CACHE_DIR" 2>/dev/null
  printf '%s\n%s\n' "$NOW" "$1" > "$CACHE_FILE.$$" 2>/dev/null && mv -f "$CACHE_FILE.$$" "$CACHE_FILE" 2>/dev/null
}

render_metrics() {
  local cpu mem swap parts=() part out=""
  cpu=$(cpu_saturation_pct)
  mem=$(memory_pressure_pct)
  swap=$(swap_used)

  [ -n "$cpu" ]  && parts+=("#[fg=$MUTED]cpu #[fg=$(pct_color "$cpu")]${cpu}%")
  [ -n "$mem" ]  && parts+=("#[fg=$MUTED]mem #[fg=$(pct_color "$mem")]${mem}%")
  [ -n "$swap" ] && parts+=("#[fg=$MUTED]swap ${swap}")

  for part in "${parts[@]}"; do
    out="${out:+$out }$part"
  done
  printf '%s' "$out"
}

read_fresh_cache && exit 0
metrics=$(render_metrics)
write_cache "$metrics"
printf '%s' "$metrics"
