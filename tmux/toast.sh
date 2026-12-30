#!/usr/bin/env bash
# Shows a short notice in the top-right corner; any key dismisses it early.

TOAST_SECONDS=2

# Popups take the keyboard, so the wait doubles as the dismiss key.
if [ "$1" = --render ]; then
  printf '\033[?25l %s' "$TOAST_MESSAGE"
  read -rsn1 -t "$TOAST_SECONDS"
  exit 0
fi

message=$*
tmux display-popup -E -x R -y 0 -w $((${#message} + 4)) -h 3 \
  -b rounded -S 'fg=#586e75' -s 'fg=#93a1a1' \
  -e "TOAST_MESSAGE=$message" \
  /bin/bash "$(readlink -f "$0")" --render 2>/dev/null ||
  tmux display-message "$message"
