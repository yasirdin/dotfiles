load test_helper

setup() {
  setup_mock_home
  make -C "$REPO_DIR" symlink >/dev/null
}

teardown() {
  teardown_mock_home
}

@test "interactive zsh loads .zshrc cleanly without Oh My Zsh" {
  run zsh -i -c 'exit 0'
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "cd.. moves up N directories and rejects invalid arguments" {
  mkdir -p "$MOCK_HOME/a/b/c"

  run zsh -i -c "cd '$MOCK_HOME/a/b/c' && cd.. 2 && pwd -P"
  [ "$status" -eq 0 ]
  [ "$output" = "$(cd "$MOCK_HOME/a" && pwd -P)" ]

  run zsh -i -c 'cd.. 0'
  [ "$status" -ne 0 ]
}
