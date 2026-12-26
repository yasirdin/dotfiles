#!/usr/bin/env bash
# tmux-resurrect post-save hook: saves resume commands for Claude and agy panes.

dir=$(dirname "$(readlink -f "$0")")
"$dir/save-claude-sessions.sh" "$1"
"$dir/save-agy-sessions.sh" "$1"
