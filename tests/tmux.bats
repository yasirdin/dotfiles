load test_helper

setup() {
  setup_mock_home
  make -C "$REPO_DIR" symlink >/dev/null
  start_isolated_tmux
}

teardown() {
  stop_isolated_tmux
  teardown_mock_home
}

@test ".tmux.conf loads cleanly in an isolated server without TPM" {
  run tmux -L "$TMUX_SOCKET" list-sessions -F '#{session_name}'
  [ "$status" -eq 0 ]
  [ "$output" = "main" ]

  run tmux -L "$TMUX_SOCKET" list-keys -T prefix Tab
  [ "$status" -eq 0 ]
  [[ "$output" == *"jump-next-attention.sh"* ]]

  run tmux -L "$TMUX_SOCKET" list-keys -T prefix A
  [ "$status" -eq 0 ]
  [[ "$output" == *"ai-sessions.sh"* ]]
}

@test "claude statusline renders cleanly on sample JSON" {
  run bash -c "printf '%s' '{\"model\":{\"display_name\":\"Opus\"},\"workspace\":{\"current_dir\":\"$REPO_DIR\"},\"context_window\":{\"used_percentage\":42}}' | '$MOCK_HOME/.claude/statusline.sh'"
  [ "$status" -eq 0 ]
  [[ "$output" == *"Opus"* ]]
  [[ "$output" == *"42%"* ]]
}

@test "agy statusline sets blocked, conversation, and cwd pane options" {
  local pane_id
  pane_id="$(tmux -L "$TMUX_SOCKET" list-panes -t main -F '#{pane_id}' | head -n 1)"

  local tmux_socket_path
  tmux_socket_path="$(tmux -L "$TMUX_SOCKET" display-message -p '#{socket_path}')"

  local payload="{\"model\":{\"display_name\":\"Gemini\"},\"workspace\":{\"current_dir\":\"$REPO_DIR\"},\"context_window\":{\"used_percentage\":15},\"conversation_id\":\"conv-abc-123\",\"tool_confirmation_pending\":true}"
  run env TMUX="${tmux_socket_path},1,0" TMUX_PANE="$pane_id" bash -c "printf '%s' '$payload' | '$REPO_DIR/agy/statusline.sh'"
  [ "$status" -eq 0 ]

  [ "$(tmux -L "$TMUX_SOCKET" show-option -p -t "$pane_id" -qv @agy_blocked)" = "1" ]
  [ "$(tmux -L "$TMUX_SOCKET" show-option -p -t "$pane_id" -qv @agy_conversation)" = "conv-abc-123" ]
  [ "$(tmux -L "$TMUX_SOCKET" show-option -p -t "$pane_id" -qv @agy_cwd)" = "$REPO_DIR" ]
}

@test "agy statusline ignores background tasks when idle but marks running subagents" {
  local pane_id tmux_socket_path
  pane_id="$(tmux -L "$TMUX_SOCKET" list-panes -t main -F '#{pane_id}' | head -n 1)"
  tmux_socket_path="$(tmux -L "$TMUX_SOCKET" display-message -p '#{socket_path}')"

  local idle_with_server="{\"model\":{\"display_name\":\"Gemini\"},\"workspace\":{\"current_dir\":\"$REPO_DIR\"},\"agent_state\":\"idle\",\"task_count\":2}"
  run env TMUX="${tmux_socket_path},1,0" TMUX_PANE="$pane_id" bash -c "printf '%s' '$idle_with_server' | '$REPO_DIR/agy/statusline.sh'"
  [ "$status" -eq 0 ]
  [ -z "$(tmux -L "$TMUX_SOCKET" show-option -p -t "$pane_id" -qv @agy_working)" ]

  local idle_with_subagent="{\"model\":{\"display_name\":\"Gemini\"},\"workspace\":{\"current_dir\":\"$REPO_DIR\"},\"agent_state\":\"idle\",\"subagents\":[{\"status\":\"running\"}]}"
  run env TMUX="${tmux_socket_path},1,0" TMUX_PANE="$pane_id" bash -c "printf '%s' '$idle_with_subagent' | '$REPO_DIR/agy/statusline.sh'"
  [ "$status" -eq 0 ]
  [ "$(tmux -L "$TMUX_SOCKET" show-option -p -t "$pane_id" -qv @agy_working)" = "1" ]
}

@test "save-agy-sessions.sh rewrites agy panes in tmux-resurrect layout" {
  local pane_id
  pane_id="$(tmux -L "$TMUX_SOCKET" list-panes -t main -F '#{pane_id}' | head -n 1)"
  tmux -L "$TMUX_SOCKET" set-option -p -t "$pane_id" @agy_pane 1
  tmux -L "$TMUX_SOCKET" set-option -p -t "$pane_id" @agy_conversation "conv-resume-99"
  tmux -L "$TMUX_SOCKET" set-option -p -t "$pane_id" @agy_cwd "/tmp/my-project"

  local layout="$MOCK_HOME/resurrect.txt"
  printf 'pane\tmain\t0\t1\t*\t0\t\t:/old/dir\t1\tzsh\t:old-cmd\n' > "$layout"

  local tmux_socket_path
  tmux_socket_path="$(tmux -L "$TMUX_SOCKET" display-message -p '#{socket_path}')"
  run env TMUX="${tmux_socket_path},1,0" "$MOCK_HOME/.tmux/save-agy-sessions.sh" "$layout"
  [ "$status" -eq 0 ]

  grep -q ':/tmp/my-project' "$layout"
  grep -q ':agy --resume conv-resume-99' "$layout"
}

@test "jump-next-attention.sh prioritizes blocked panes over done panes" {
  local pane_main pane_done pane_blocked
  pane_main="$(tmux -L "$TMUX_SOCKET" list-panes -t main -F '#{pane_id}' | head -n 1)"
  pane_done="$(tmux -L "$TMUX_SOCKET" new-window -t main -P -F '#{pane_id}' -n done-win)"
  pane_blocked="$(tmux -L "$TMUX_SOCKET" new-window -t main -P -F '#{pane_id}' -n blocked-win)"

  tmux -L "$TMUX_SOCKET" select-window -t main:0
  tmux -L "$TMUX_SOCKET" set-option -p -t "$pane_done" @claude_done 1
  tmux -L "$TMUX_SOCKET" set-option -p -t "$pane_blocked" @agy_blocked 1

  local tmux_socket_path
  tmux_socket_path="$(tmux -L "$TMUX_SOCKET" display-message -p '#{socket_path}')"
  run env TMUX="${tmux_socket_path},1,0" TMUX_PANE="$pane_main" "$MOCK_HOME/.tmux/jump-next-attention.sh"
  [ "$status" -eq 0 ]

  local active_window
  active_window="$(tmux -L "$TMUX_SOCKET" display-message -p -t main '#{window_name}')"
  [ "$active_window" = "blocked-win" ]
}

@test "ai-sessions.sh --list ranks blocked panes above done and idle panes" {
  local pane_idle pane_done pane_blocked
  pane_idle="$(tmux -L "$TMUX_SOCKET" list-panes -t main -F '#{pane_id}' | head -n 1)"
  pane_done="$(tmux -L "$TMUX_SOCKET" new-window -t main -P -F '#{pane_id}' -n done-win)"
  pane_blocked="$(tmux -L "$TMUX_SOCKET" new-window -t main -P -F '#{pane_id}' -n blocked-win)"

  tmux -L "$TMUX_SOCKET" set-option -p -t "$pane_idle" @agy_pane 1
  tmux -L "$TMUX_SOCKET" set-option -p -t "$pane_done" @claude_pane 1
  tmux -L "$TMUX_SOCKET" set-option -p -t "$pane_done" @claude_done 1
  tmux -L "$TMUX_SOCKET" set-option -p -t "$pane_blocked" @agy_pane 1
  tmux -L "$TMUX_SOCKET" set-option -p -t "$pane_blocked" @agy_blocked 1

  local tmux_socket_path
  tmux_socket_path="$(tmux -L "$TMUX_SOCKET" display-message -p '#{socket_path}')"
  run env TMUX="${tmux_socket_path},1,0" "$MOCK_HOME/.tmux/ai-sessions.sh" --list
  [ "$status" -eq 0 ]

  local first_line
  first_line="$(printf '%s\n' "$output" | head -n 1)"
  [[ "$first_line" == *"blocked-win"* ]]
}
