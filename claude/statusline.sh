#!/usr/bin/env bash
# Claude Code status line. Reads session JSON from stdin and records
# account-wide usage limits for tmux/claude-limits.sh.
set -o pipefail

source "$(dirname "$(readlink -f "$0")")/../lib/statusline.sh" || exit 1

LIMITS_DIR="$HOME/.claude/cache/usage-limits"
FABLE_POLL_SECONDS=300
RESET_JITTER_SECONDS=60

parse_claude_json() {
  local input line
  input=$(cat)

  local fields=()
  while IFS= read -r line; do fields+=("$line"); done < <(
    printf '%s' "$input" | jq -r '
      (.model.display_name // "?"),
      (.effort.level // ""),
      (.context_window.used_percentage // ""),
      (.rate_limits.five_hour.used_percentage // ""),
      (.rate_limits.five_hour.resets_at // ""),
      (.rate_limits.seven_day.used_percentage // ""),
      (.rate_limits.seven_day.resets_at // ""),
      (.cost.total_cost_usd // ""),
      (.workspace.current_dir // .cwd // "")' 2>/dev/null
  )

  model=${fields[0]}
  effort=${fields[1]}
  ctx=${fields[2]}
  five=${fields[3]}
  five_reset=${fields[4]}
  seven=${fields[5]}
  seven_reset=${fields[6]}
  cost=${fields[7]}
  cwd=${fields[8]}
}

write_limit_atomically() {
  local file="$LIMITS_DIR/$1" pct=$2 resets_at=$3
  printf '%s %s\n' "$pct" "$resets_at" > "$file.$$" && mv -f "$file.$$" "$file"
}

supersedes_recorded() {
  local pct=${1:-0} resets_at=${2:-0} recorded_pct=${3:-0} recorded_resets_at=${4:-0}
  [[ "$recorded_pct" =~ ^[0-9]+$ ]] || recorded_pct=0
  [[ "$recorded_resets_at" =~ ^[0-9]+$ ]] || recorded_resets_at=0

  local shift=$((resets_at - recorded_resets_at))
  [ "$shift" -gt "$RESET_JITTER_SECONDS" ] && return 0
  [ "$shift" -ge "-$RESET_JITTER_SECONDS" ] && [ "$pct" -gt "$recorded_pct" ]
}

record_session_limit() {
  local name=$1 pct=$2 resets_at=${3%%.*} recorded_pct=0 recorded_resets_at=0
  [ -n "$pct" ] && [[ "$resets_at" =~ ^[0-9]+$ ]] || return 0
  printf -v pct '%.0f' "$pct" 2>/dev/null || pct=0

  [ -r "$LIMITS_DIR/$name" ] && read -r recorded_pct recorded_resets_at < "$LIMITS_DIR/$name"
  supersedes_recorded "$pct" "$resets_at" "$recorded_pct" "$recorded_resets_at" &&
    write_limit_atomically "$name" "$pct" "$resets_at"
}

fetch_fable_weekly_limit() {
  local token
  token=$(security find-generic-password -s "Claude Code-credentials" -w 2>/dev/null |
    jq -r '.claudeAiOauth.accessToken // empty' 2>/dev/null)
  [ -n "$token" ] || return 0

  printf 'header = "Authorization: Bearer %s"\n' "$token" |
    curl -s --max-time 2 -K - -H 'anthropic-beta: oauth-2025-04-20' \
      https://api.anthropic.com/api/oauth/usage 2>/dev/null |
    jq -r '.limits[]?
      | select(.scope.model.display_name == "Fable" and .percent != null)
      | "\(.percent) \(.resets_at // "" | sub("\\.[0-9]+"; "")
                       | sub("\\+00:00$"; "Z") | try fromdateiso8601 catch "")"' \
      2>/dev/null | head -n1
}

claim_fable_poll_slot() {
  local slot=$((NOW / FABLE_POLL_SECONDS)) claim old_claim old_slot
  claim="$LIMITS_DIR/.fable-poll-$slot"
  mkdir "$claim" 2>/dev/null || return 1
  for old_claim in "$LIMITS_DIR"/.fable-poll-*; do
    old_slot=${old_claim##*.fable-poll-}
    [[ "$old_slot" =~ ^[0-9]+$ ]] && [ "$old_slot" -lt "$slot" ] && rmdir "$old_claim" 2>/dev/null
  done
  return 0
}

poll_fable_limit_async() {
  claim_fable_poll_slot || return 0
  (
    local pct="" resets_at=""
    read -r pct resets_at <<< "$(fetch_fable_weekly_limit)"
    if [ -n "$pct" ] && [ -n "$resets_at" ]; then
      printf -v pct '%.0f' "$pct" 2>/dev/null || pct=0
      write_limit_atomically fable "$pct" "$resets_at"
    fi
  ) </dev/null >/dev/null 2>&1 &
}

record_claude_limits() {
  [ -d "$LIMITS_DIR" ] || mkdir -p "$LIMITS_DIR" 2>/dev/null
  record_session_limit 5h "$five" "$five_reset"
  record_session_limit 7d "$seven" "$seven_reset"
  poll_fable_limit_async
}

format_cost() {
  local formatted
  printf -v formatted '%.2f' "$1" 2>/dev/null || formatted="$1"
  printf '%s$%s%s' "$MUTED" "$formatted" "$RESET"
}

print_status_line() {
  join_segments \
    "$(format_model "$model" "$effort")" \
    "$(cached_git_segment "$cwd")" \
    "$([ -n "$ctx" ] && format_context "$ctx")" \
    "$([ -n "$cost" ] && format_cost "$cost")" \
    "$(cached_process_segment claude)"
}

parse_claude_json
record_claude_limits
print_status_line
