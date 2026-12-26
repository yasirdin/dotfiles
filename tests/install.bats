load test_helper

setup() {
  setup_mock_home
}

teardown() {
  teardown_mock_home
}

@test "make symlink succeeds on a fresh HOME with stripped PATH" {
  run env HOME="$MOCK_HOME" PATH="$CLEAN_PATH" make -C "$REPO_DIR" symlink
  [ "$status" -eq 0 ]

  local expected_links=(
    "$MOCK_HOME/.zshrc"
    "$MOCK_HOME/.tmux.conf"
    "$MOCK_HOME/.amethyst.yml"
    "$MOCK_HOME/.config/alacritty"
    "$MOCK_HOME/.config/nvim"
    "$MOCK_HOME/.claude/statusline.sh"
    "$MOCK_HOME/.claude/mark-blocked.sh"
    "$MOCK_HOME/.claude/themes/solarized-blend.json"
    "$MOCK_HOME/.tmux/status-right.sh"
    "$MOCK_HOME/.tmux/claude-limits.sh"
    "$MOCK_HOME/.tmux/agy-limits.sh"
    "$MOCK_HOME/.tmux/show-copied-badge.sh"
    "$MOCK_HOME/.tmux/claude-window-status.sh"
    "$MOCK_HOME/.tmux/agy-window-status.sh"
    "$MOCK_HOME/.tmux/ai-sessions.sh"
    "$MOCK_HOME/.tmux/jump-next-attention.sh"
    "$MOCK_HOME/.tmux/save-ai-sessions.sh"
    "$MOCK_HOME/.tmux/save-claude-sessions.sh"
    "$MOCK_HOME/.tmux/save-agy-sessions.sh"
  )

  local link
  for link in "${expected_links[@]}"; do
    [ -L "$link" ]
    [ -e "$link" ]
  done

  [ -f "$MOCK_HOME/.zshrc.local" ]
  [ "$(stat -f %Mp%Lp "$MOCK_HOME/.zshrc.local")" = "0600" ]
  [ ! -d "$MOCK_HOME/.dotfiles_backup" ]
}

@test "make symlink backs up pre-existing files and directories without nesting" {
  mkdir -p "$MOCK_HOME/.config/nvim" "$MOCK_HOME/.config/alacritty"
  echo "old zshrc" > "$MOCK_HOME/.zshrc"
  echo "old init" > "$MOCK_HOME/.config/nvim/init.lua"
  echo "old alacritty" > "$MOCK_HOME/.config/alacritty/alacritty.toml"

  run env HOME="$MOCK_HOME" PATH="$CLEAN_PATH" make -C "$REPO_DIR" symlink
  [ "$status" -eq 0 ]

  [ -L "$MOCK_HOME/.config/nvim" ]
  [ ! -L "$MOCK_HOME/.config/nvim/nvim" ]
  [ -L "$MOCK_HOME/.config/alacritty" ]
  [ ! -L "$MOCK_HOME/.config/alacritty/alacritty" ]

  local backup_dir
  backup_dir="$(ls -d "$MOCK_HOME/.dotfiles_backup"/* | head -n 1)"
  [ -f "$backup_dir/.zshrc" ]
  [ -f "$backup_dir/.config/nvim/init.lua" ]
  [ -f "$backup_dir/.config/alacritty/alacritty.toml" ]
}

@test "make symlink is idempotent and skips backup when symlinks already exist" {
  env HOME="$MOCK_HOME" PATH="$CLEAN_PATH" make -C "$REPO_DIR" symlink >/dev/null
  run env HOME="$MOCK_HOME" PATH="$CLEAN_PATH" make -C "$REPO_DIR" symlink
  [ "$status" -eq 0 ]
  [ ! -d "$MOCK_HOME/.dotfiles_backup" ]
}

@test "make check-homebrew finds brew even when invoked with stripped PATH" {
  if [ ! -x /opt/homebrew/bin/brew ] && [ ! -x /usr/local/bin/brew ]; then
    skip "Homebrew not installed on this machine"
  fi

  run env HOME="$MOCK_HOME" PATH="$CLEAN_PATH" make -C "$REPO_DIR" check-homebrew
  [ "$status" -eq 0 ]
}
