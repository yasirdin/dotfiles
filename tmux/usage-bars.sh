# Shared by tmux/claude-limits.sh and tmux/agy-limits.sh.

GRN='#859900'; YEL='#b58900'; RED='#dc322f'; MUTED='#586e75'; BRIGHT='#93a1a1'
BAR_WIDTH=24
SECONDS_PER_DAY=86400
STAMP_DIR="${TMPDIR:-/tmp}/tmux-status-${UID:-$(id -u)}"
NOW=$(date +%s)

sanitize_pct() {
  local pct=${1%%.*}
  [[ "$pct" =~ ^-?[0-9]+$ ]] || pct=0
  [ "$pct" -lt 0 ] && pct=0
  printf '%s' "$pct"
}

pct_color() {
  local pct; pct=$(sanitize_pct "$1")
  if   [ "$pct" -ge 90 ]; then printf '%s' "$RED"
  elif [ "$pct" -ge 70 ]; then printf '%s' "$YEL"
  else printf '%s' "$GRN"; fi
}

repeat() {
  local out="" i count=${2:-0}
  for ((i = 0; i < count; i++)); do out="$out$1"; done
  printf '%s' "$out"
}

filled_cells() {
  local pct filled
  pct=$(sanitize_pct "$1")
  filled=$((pct * BAR_WIDTH / 100))
  if   [ "$filled" -gt "$BAR_WIDTH" ]; then filled=$BAR_WIDTH
  elif [ "$filled" -eq 0 ] && [ "$pct" -gt 0 ]; then filled=1; fi
  printf '%s' "$filled"
}

usage_bar() {
  local pct filled
  pct=$(sanitize_pct "$1")
  filled=$(filled_cells "$pct")
  printf '#[fg=%s]%s#[fg=%s]%s#[fg=%s]⊣' \
    "$(pct_color "$pct")" "$(repeat '━' "$filled")" \
    "$MUTED" "$(repeat '─' $((BAR_WIDTH - filled)))" "$BRIGHT"
}

clock_time_or_weekday() {
  local epoch=$1 format=%a
  [ $((epoch - NOW)) -lt "$SECONDS_PER_DAY" ] && format=%H:%M
  date -r "$epoch" "+$format"
}

is_future() { [ "${1:-0}" -gt "$NOW" ] 2>/dev/null; }

draw_gauge() {
  local label=$1 pct reset_time=$3
  pct=$(sanitize_pct "$2")
  printf '   #[fg=%s]%s %s #[fg=%s]%s%%' "$MUTED" "$label" "$(usage_bar "$pct")" "$(pct_color "$pct")" "$pct"
  [ -z "$reset_time" ] || printf ' #[fg=%s](%s)' "$MUTED" "$reset_time"
}

limit_gauge() {
  local label=$1 pct=$2 resets_at=$3
  is_future "$resets_at" || return 0
  draw_gauge "$label" "$pct" "$(clock_time_or_weekday "$resets_at")"
}

gauge_even_if_unused() {
  local label=$1 pct=$2 resets_at=$3
  if is_future "$resets_at"; then limit_gauge "$label" "$pct" "$resets_at"
  else draw_gauge "$label" 0 ""; fi
}

open_in_any_pane() {
  local tool=$1 ttys
  ttys=$(ps -axo tty=,comm= 2>/dev/null | awk -v tool="$tool" '
    {
      cmd = $2
      for (i = 3; i <= NF; i++) cmd = cmd " " $i
      n = split(cmd, parts, "/")
      if (parts[n] == tool) print "/dev/" $1
    }')
  [ -n "$ttys" ] && tmux list-panes -a -F '#{pane_tty}' | grep -qxF "$ttys"
}

set_option_if_changed() {
  local option=$1 value=$2
  [ "$(tmux show -gqv "$option")" = "$value" ] || tmux set -g "$option" "$value"
}

due_for_check() {
  local key=$1 every_seconds=$2 last_check=0 stamp="$STAMP_DIR/${1#@}"
  [ -r "$stamp" ] && IFS= read -r last_check < "$stamp"
  [ $((NOW - ${last_check:-0})) -ge "$every_seconds" ] || return 1
  [ -d "$STAMP_DIR" ] || mkdir -p "$STAMP_DIR" 2>/dev/null
  printf '%s\n' "$NOW" > "$stamp" 2>/dev/null
}

set_limit_row() {
  local row_option=$1 row=$2 rows=1
  set_option_if_changed "$row_option" "$row"
  [ -n "$(tmux show -gqv @claude_limits)" ] && rows=$((rows + 1))
  [ -n "$(tmux show -gqv @agy_limits)" ] && rows=$((rows + 1))
  [ "$rows" -gt 1 ] || rows=on
  set_option_if_changed status "$rows"
}
