# Shared helpers for claude/statusline.sh and agy/statusline.sh.

GRN=$'\033[38;2;133;153;0m'
YEL=$'\033[38;2;181;137;0m'
RED=$'\033[38;2;220;50;47m'
CYAN=$'\033[38;2;42;161;152m'
BLUE=$'\033[38;2;38;139;210m'
VIOLET=$'\033[38;2;108;113;196m'
MUTED=$'\033[38;2;88;110;117m'
RESET=$'\033[0m'
SEP=" ${MUTED}·${RESET} "

CACHE_DIR="${TMPDIR:-/tmp}/statusline-cache-${UID:-$(id -u)}"
STATS_TTL_SECONDS=5
NOW=$(date +%s)

cached() {
  local key=$1 ttl=$2; shift 2
  local file="$CACHE_DIR/$key" saved_at=0 value=""

  if [ -r "$file" ]; then
    { IFS= read -r saved_at; IFS= read -r value; } < "$file"
  fi
  if [ $((NOW - ${saved_at:-0})) -lt "$ttl" ]; then
    printf '%s' "$value"
    return 0
  fi

  value=$("$@")
  [ -d "$CACHE_DIR" ] || mkdir -p "$CACHE_DIR" 2>/dev/null
  printf '%s\n%s\n' "$NOW" "$value" > "$file.$$" 2>/dev/null && mv -f "$file.$$" "$file" 2>/dev/null
  printf '%s' "$value"
}

severity_color() {
  local pct=${1%%.*}; [ -z "$pct" ] && pct=0
  if   [ "$pct" -ge 90 ]; then printf '%s' "$RED"
  elif [ "$pct" -ge 70 ]; then printf '%s' "$YEL"
  else printf '%s' "$GRN"; fi
}

total_ram_bytes() {
  local mem_file="$CACHE_DIR/hw-memsize" bytes=""
  [ -r "$mem_file" ] && IFS= read -r bytes < "$mem_file"
  if [ -z "$bytes" ]; then
    bytes=$(sysctl -n hw.memsize 2>/dev/null)
    [ -d "$CACHE_DIR" ] || mkdir -p "$CACHE_DIR" 2>/dev/null
    [ -n "$bytes" ] && printf '%s\n' "$bytes" > "$mem_file" 2>/dev/null
  fi
  printf '%s' "${bytes:-0}"
}

build_process_segment() {
  local tool=$1 mem_bytes
  mem_bytes=$(total_ram_bytes)

  ps -axo pid=,ppid=,rss=,%cpu=,comm= 2>/dev/null | awk -v self="$$" -v tool="$tool" -v mem="$mem_bytes" '
    function fmt_kb(kb) {
      if (kb >= 1048576) return sprintf("%.1fG", kb / 1048576)
      return sprintf("%dM", int(kb / 1024))
    }
    function pct_ram(kb) {
      return (mem > 0) ? sprintf(" (%.0f%%)", 100 * kb * 1024 / mem) : ""
    }
    {
      pid = $1; parent[pid] = $2; rss[pid] = $3; cpu[pid] = $4
      cmd = $5
      for (i = 6; i <= NF; i++) cmd = cmd " " $i
      comm[pid] = cmd
      n = split(cmd, parts, "/")
      is_tool[pid] = (parts[n] == tool)
    }
    END {
      root = -1
      for (q = self; q > 1 && (q in parent); q = parent[q]) {
        if (is_tool[q]) { root = q; break }
        if (root == -1 && comm[q] ~ /(^|\/)node$/) root = q
        if (parent[q] == q) break
      }
      for (p in parent) {
        in_session = in_fleet = 0
        for (q = p; (q in parent); q = parent[q]) {
          if (q == root)  in_session = 1
          if (is_tool[q]) in_fleet = 1
          if (parent[q] == q) break
        }
        if (in_session) { session_kb += rss[p]; session_cpu += cpu[p] }
        if (in_fleet)   { fleet_kb   += rss[p]; fleet_cpu   += cpu[p] }
      }
      out = ""
      if (session_kb > 0)
        out = sprintf("cpu %.0f%% mem %s%s", session_cpu, fmt_kb(session_kb), pct_ram(session_kb))
      if (fleet_kb > 0) {
        fleet = sprintf("all cpu %.0f%% mem %s%s", fleet_cpu, fmt_kb(fleet_kb), pct_ram(fleet_kb))
        out = (out != "" ? out "\t" fleet : fleet)
      }
      if (out != "") print out
    }'
}

default_git_base() {
  local dir=$1 base candidate
  base=$(git -C "$dir" symbolic-ref --quiet refs/remotes/origin/HEAD 2>/dev/null)
  base=${base#refs/remotes/}
  if [ -n "$base" ]; then
    printf '%s' "$base"
    return 0
  fi
  for candidate in origin/main origin/master main master; do
    if git -C "$dir" rev-parse --verify --quiet "$candidate" >/dev/null 2>&1; then
      printf '%s' "$candidate"
      return 0
    fi
  done
}

build_git_segment() {
  local dir=$1 branch dirty="" base merge_base stat added=0 removed=0
  local GIT_OPTIONAL_LOCKS=0
  export GIT_OPTIONAL_LOCKS

  branch=$(git -C "$dir" symbolic-ref --quiet --short HEAD 2>/dev/null)
  if [ -z "$branch" ]; then
    branch=$(git -C "$dir" rev-parse --short HEAD 2>/dev/null) || return 0
    [ -n "$branch" ] && branch="@$branch" || return 0
  fi

  [ -n "$(git -C "$dir" status --porcelain 2>/dev/null)" ] && dirty='*'
  if [ -n "$dirty" ]; then
    branch="${YEL}${branch}${dirty}${RESET}"
  else
    branch="${GRN}${branch}${RESET}"
  fi

  base=$(default_git_base "$dir")
  merge_base=""
  [ -n "$base" ] && merge_base=$(git -C "$dir" merge-base HEAD "$base" 2>/dev/null)
  [ -z "$merge_base" ] && merge_base=HEAD

  stat=$(LC_ALL=C git -C "$dir" diff --shortstat "$merge_base" 2>/dev/null)
  [[ $stat =~ ([0-9]+)\ insertion ]] && added=${BASH_REMATCH[1]}
  [[ $stat =~ ([0-9]+)\ deletion ]]  && removed=${BASH_REMATCH[1]}

  printf '%s%s%s+%s%s%s/%s%s-%s%s' \
    "$branch" "$SEP" "$GRN" "$added" "$RESET" "$MUTED" "$RESET" "$RED" "$removed" "$RESET"
}

format_model() {
  local name=$1 eff=$2 out="${CYAN}${1}${RESET}"
  [ -n "$eff" ] && out="$out ${MUTED}${eff}${RESET}"
  printf '%s' "$out"
}

format_context() {
  local pct color
  printf -v pct '%.0f' "$1" 2>/dev/null || pct=0
  color=$(severity_color "$pct")
  printf '%sctx %s%s%s%%%s' "$MUTED" "$RESET" "$color" "$pct" "$RESET"
}

cached_git_segment() {
  local dir=$1 key
  [ -n "$dir" ] || return 0
  key=${dir//[^a-zA-Z0-9._-]/_}
  cached "git-${key:0:180}" "$STATS_TTL_SECONDS" build_git_segment "$dir"
}

cached_process_segment() {
  local tool=$1 raw session_proc fleet_proc
  raw=$(cached "proc-${tool}-${PPID}" "$STATS_TTL_SECONDS" build_process_segment "$tool")
  [ -n "$raw" ] || return 0
  IFS=$'\t' read -r session_proc fleet_proc <<< "$raw"
  join_segments \
    "${session_proc:+${MUTED}${session_proc}${RESET}}" \
    "${fleet_proc:+${MUTED}${fleet_proc}${RESET}}"
}

join_segments() {
  local out="" seg
  for seg in "$@"; do
    [ -n "$seg" ] || continue
    out="${out:+${out}${SEP}}${seg}"
  done
  printf '%s' "$out"
}
