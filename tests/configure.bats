load test_helper

setup() {
  setup_mock_home
}

teardown() {
  teardown_mock_home
}

@test "make configure-claude creates settings.json on a fresh HOME" {
  run make -C "$REPO_DIR" configure-claude
  [ "$status" -eq 0 ]

  local settings="$MOCK_HOME/.claude/settings.json"
  [ -f "$settings" ]
  jq -e '.statusLine.command == "~/.claude/statusline.sh"' "$settings" >/dev/null
  jq -e '.hooks.Notification[0].hooks[0].command == "~/.claude/mark-blocked.sh"' "$settings" >/dev/null
}

@test "make configure-claude preserves custom keys and hooks idempotently" {
  mkdir -p "$MOCK_HOME/.claude"
  cat > "$MOCK_HOME/.claude/settings.json" <<'JSON'
{
  "customKey": "keep-me",
  "hooks": {
    "Notification": [
      {
        "matcher": "custom_event",
        "hooks": [{"type": "command", "command": "echo custom"}]
      }
    ]
  }
}
JSON

  run make -C "$REPO_DIR" configure-claude
  [ "$status" -eq 0 ]
  run make -C "$REPO_DIR" configure-claude
  [ "$status" -eq 0 ]

  local settings="$MOCK_HOME/.claude/settings.json"
  jq -e '.customKey == "keep-me"' "$settings" >/dev/null
  [ "$(jq '.hooks.Notification | length' "$settings")" -eq 2 ]
}

@test "make configure-agy skips cleanly when agy is not on PATH" {
  local jq_dir
  jq_dir="$(dirname "$(command -v jq)")"
  run env HOME="$MOCK_HOME" PATH="$CLEAN_PATH:$jq_dir" make -C "$REPO_DIR" configure-agy
  [ "$status" -eq 0 ]
  [[ "$output" == *"not installed, skipping"* ]]
}

@test "make configure-agy symlinks assets and merges settings when agy is present" {
  mkdir -p "$MOCK_HOME/bin"
  printf '#!/bin/sh\nexit 0\n' > "$MOCK_HOME/bin/agy"
  chmod +x "$MOCK_HOME/bin/agy"

  run env HOME="$MOCK_HOME" PATH="$MOCK_HOME/bin:$PATH" make -C "$REPO_DIR" configure-agy
  [ "$status" -eq 0 ]

  local agy_dir="$MOCK_HOME/.gemini/antigravity-cli"
  [ -L "$agy_dir/statusline.sh" ]
  [ -L "$agy_dir/themes/solarized-blend.json" ]
  [ -f "$agy_dir/settings.json" ]
  jq -e '.statusLine.command != null' "$agy_dir/settings.json" >/dev/null
}
