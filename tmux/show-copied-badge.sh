#!/usr/bin/env bash
# Shows the "✓ copied to clipboard" badge in the tmux status bar, then hides it.

BADGE_SECONDS=1.5
this_copy=$$

tmux set -g @copied_to_clipboard "$this_copy"
sleep "$BADGE_SECONDS"

# Copying again restarts the badge, so only the latest copy may hide it.
if [ "$(tmux show -gqv @copied_to_clipboard)" = "$this_copy" ]; then
  tmux set -gu @copied_to_clipboard
fi
