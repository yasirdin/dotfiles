#!/usr/bin/env bash
# Antigravity (agy) status line. Reads session JSON from stdin, records quota
# limits for tmux/agy-limits.sh, and updates tmux pane state.
set -o pipefail

source "$(dirname "$(readlink -f "$0")")/../lib/statusline.sh" || exit 1

AGY_LIMITS_FILE="${XDG_CACHE_HOME:-$HOME/.cache}/agy-usage-limits"

parse_agy_json() {
  local input line
  input=$(cat)

  local fields=()
  while IFS= read -r line; do fields+=("$line"); done < <(
    printf '%s' "$input" | jq -r '
      def strip_effort($e):
        (" (" + ($e | ascii_downcase) + ")") as $suffix
        | if $e != "" and ((ascii_downcase) | endswith($suffix))
          then .[0:(length - ($suffix | length))]
          else . end;

      def iso_to_epoch:
        sub("\\.[0-9]+"; "") | sub("\\+00:00$"; "Z") | try fromdateiso8601 catch "";

      def clamp_pct:
        if . < 0 then 0 elif . > 100 then 100 else . end;

      def quota_rows:
        .quota // {} | to_entries
        | map(select(.value.remaining_fraction != null and (.key | test("-"))))
        | map((.key | capture("^(?<group>.+)-(?<window>[^-]+)$")) as $k
            | [($k.group  | if . == "3p"     then "claude/gpt" else . end),
               ($k.window | if . == "weekly" then "7d"         else . end),
               ((1 - .value.remaining_fraction) * 100 | round | clamp_pct),
               (.value.reset_time // "" | iso_to_epoch)])
        | sort_by(.[0] != "gemini", .[0], .[1] != "5h", .[1])[]
        | @tsv;

      def has_background_work:
        ((.subagents // []) | any(.status == "running")) or ((.task_count // 0) > 0);

      ((.effort.level // .model.effort // "") | tostring) as $effort
      | ((.model.display_name // "?") | tostring | strip_effort($effort)),
        $effort,
        (.context_window.used_percentage // ""),
        (.workspace.current_dir // .cwd // ""),
        (.vim.mode // ""),
        (.agent_state // ""),
        (.cycle_mode // ""),
        has_background_work,
        (.tool_confirmation_pending // false),
        (.conversation_id // ""),
        quota_rows' 2>/dev/null
  )

  model=${fields[0]}
  effort=${fields[1]}
  ctx=${fields[2]}
  cwd=${fields[3]}
  vim_mode=${fields[4]}
  agent_state=${fields[5]}
  cycle_mode=${fields[6]}
  has_background_work=${fields[7]}
  confirmation_pending=${fields[8]}
  conversation_id=${fields[9]}
  quota_rows=("${fields[@]:10}")
}

record_agy_limits() {
  [ "${#quota_rows[@]}" -gt 0 ] || return 0

  local row limits="" existing=""
  for row in "${quota_rows[@]}"; do
    limits="${limits}${row}"$'\n'
  done

  if [ -r "$AGY_LIMITS_FILE" ]; then
    existing=$(cat "$AGY_LIMITS_FILE")
    [ "${existing}"$'\n' = "$limits" ] && return 0
  fi

  [ -d "${AGY_LIMITS_FILE%/*}" ] || mkdir -p "${AGY_LIMITS_FILE%/*}"
  printf '%s' "$limits" > "$AGY_LIMITS_FILE.$$" && mv -f "$AGY_LIMITS_FILE.$$" "$AGY_LIMITS_FILE"
}

set_cached_pane_option() {
  [ -n "$TMUX_PANE" ] || return 0

  local name=$1 option=$2 value=$3 prev=""
  local tmux_pid=${TMUX#*,}; tmux_pid=${tmux_pid%%,*}
  local state_file="$CACHE_DIR/agy-${name}-${tmux_pid:-0}-${TMUX_PANE#%}"

  [ -r "$state_file" ] && IFS= read -r prev < "$state_file"
  [ "$prev" = "$value" ] && return 0

  [ -d "$CACHE_DIR" ] || mkdir -p "$CACHE_DIR" 2>/dev/null
  printf '%s\n' "$value" > "$state_file" 2>/dev/null
  if [ -n "$value" ]; then
    tmux set -p -t "$TMUX_PANE" "$option" "$value" 2>/dev/null
  else
    tmux set -p -t "$TMUX_PANE" -u "$option" 2>/dev/null
  fi
}

sync_tmux_pane_state() {
  local working="" blocked=""
  case $agent_state in
    working|tool_use|reviewing) working=1 ;;
  esac
  [ "$has_background_work" = true ] && working=1
  [ "$confirmation_pending" = true ] && blocked=1

  set_cached_pane_option working @agy_working "$working"
  set_cached_pane_option blocked @agy_blocked "$blocked"
  [ -n "$conversation_id" ] && set_cached_pane_option conv @agy_conversation "$conversation_id"
  [ -n "$cwd" ]             && set_cached_pane_option cwd  @agy_cwd "$cwd"
}

format_footer() {
  local vim_part="" mode_part=""
  if [ -n "$vim_mode" ]; then
    if [ "$vim_mode" = NORMAL ]; then
      vim_part="${MUTED}-- NORMAL --${RESET}"
    else
      vim_part="${BLUE}-- ${vim_mode} --${RESET}"
    fi
  fi

  case ${cycle_mode:-default} in
    default)      mode_part="${MUTED}default${RESET}" ;;
    auto)         mode_part="${GRN}auto${RESET}" ;;
    accept-edits) mode_part="${YEL}accept-edits${RESET}" ;;
    plan)         mode_part="${VIOLET}plan${RESET}" ;;
    *)            mode_part="${YEL}${cycle_mode}${RESET}" ;;
  esac

  join_segments "$vim_part" "$mode_part"
}

print_status_line() {
  local top
  top=$(join_segments \
    "$(format_model "$model" "$effort")" \
    "$(cached_git_segment "$cwd")" \
    "$([ -n "$ctx" ] && format_context "$ctx")" \
    "$(cached_process_segment agy)")
  printf '%s\n%s' "$top" "$(format_footer)"
}

parse_agy_json
record_agy_limits
sync_tmux_pane_state
print_status_line
