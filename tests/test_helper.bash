REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CLEAN_PATH="/usr/bin:/bin:/usr/sbin:/sbin"

setup_mock_home() {
  MOCK_HOME="$(mktemp -d /tmp/dt.XXXXXX)"
  mkdir -p "$MOCK_HOME/tmp"
  export HOME="$MOCK_HOME"
  export TMPDIR="$MOCK_HOME/tmp"
}

teardown_mock_home() {
  if [ -n "${MOCK_HOME:-}" ] && [ -d "$MOCK_HOME" ]; then
    rm -rf "$MOCK_HOME"
  fi
}

start_isolated_tmux() {
  export TMUX_TMPDIR="$MOCK_HOME"
  TMUX_SOCKET="t-$$"
  tmux -L "$TMUX_SOCKET" -f "$HOME/.tmux.conf" new-session -d -s main -c "$REPO_DIR"
}

stop_isolated_tmux() {
  if [ -n "${TMUX_SOCKET:-}" ]; then
    tmux -L "$TMUX_SOCKET" kill-server 2>/dev/null || true
  fi
}
