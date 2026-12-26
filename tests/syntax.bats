load test_helper

@test "all shell scripts pass bash -n syntax check" {
  local script
  for script in \
    "$REPO_DIR"/lib/*.sh \
    "$REPO_DIR"/claude/*.sh \
    "$REPO_DIR"/agy/*.sh \
    "$REPO_DIR"/tmux/*.sh; do
    run bash -n "$script"
    [ "$status" -eq 0 ]
  done
}

@test "all JSON config and theme files are valid JSON" {
  local json_file
  for json_file in \
    "$REPO_DIR"/claude/*.json \
    "$REPO_DIR"/claude/themes/*.json \
    "$REPO_DIR"/agy/*.json \
    "$REPO_DIR"/agy/themes/*.json; do
    run jq empty "$json_file"
    [ "$status" -eq 0 ]
  done
}
