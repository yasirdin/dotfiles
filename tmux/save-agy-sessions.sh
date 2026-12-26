#!/usr/bin/env bash
# tmux-resurrect post-save hook: makes each agy pane reopen its conversation.

saved_layout=$1
[ -r "$saved_layout" ] || exit 0

agy_panes() {
  tmux list-panes -a -F "#{session_name}	#{window_index}	#{pane_index}	#{@agy_pane}	#{@agy_conversation}	#{@agy_cwd}" 2>/dev/null |
    awk -F '\t' 'BEGIN { OFS = "\t" }
      $4 == "1" {
        cmd = ($5 != "") ? ("agy --resume " $5) : "agy"
        print $1, $2, $3, $6, cmd
      }'
}

with_agy_commands() {
  LC_ALL=C awk 'BEGIN { FS = OFS = "\t"; DIR = 8; COMMAND = 11 }
    input == "agy" { cwd[$1, $2, $3] = $4; command[$1, $2, $3] = $5; next }
    $1 == "pane" {
      key = $2 SUBSEP $3 SUBSEP $6
      if (key in command) {
        if (cwd[key] != "") $DIR = ":" cwd[key]
        $COMMAND = ":" command[key]
      }
    }
    { print }
  ' input=agy <(agy_panes) input=layout "$saved_layout"
}

tmp="$saved_layout.tmp.$$"
trap 'rm -f "$tmp"' EXIT
with_agy_commands > "$tmp" && mv -f "$tmp" "$saved_layout"
