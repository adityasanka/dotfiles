#!/bin/sh
# Visual check helper: opens an isolated Ghostty window that uses this
# checkout's Ghostty config (never ~/.config), runs a command in it, saves a
# picture of that one window, then closes it.
# Usage: paper/shot.sh out.png [seconds to wait, default 5] [command ...]
#   paper/shot.sh /tmp/colortest.png
#   paper/shot.sh /tmp/tmux.png 6 tmux -L paper-shot -f tmux/.config/tmux/tmux.conf new
# Needs macOS, Ghostty in /Applications, swift, and Screen Recording permission
# for the app that runs this script.
dir=$(cd "$(dirname "$0")" && pwd)
repo=$(dirname "$dir")
out=${1:?usage: shot.sh out.png [seconds] [command ...]}
wait=${2:-5}
[ "$#" -ge 2 ] && shift 2 || shift 1
[ "$#" -eq 0 ] && set -- "$dir/colortest.sh"
bin=${GHOSTTY_BIN:-/Applications/Ghostty.app/Contents/MacOS/ghostty}
XDG_CONFIG_HOME="$repo/ghostty/.config" "$bin" -e "$@" >/dev/null 2>&1 &
pid=$!
sleep "$wait"
win=$(swift "$dir/winid.swift" "$pid" | head -1 | cut -d' ' -f1)
status=0
if [ -n "$win" ]; then
  screencapture -x -o -l "$win" "$out" || status=1
else
  echo "FAIL ghostty window: expected one for pid $pid, actual none" >&2
  status=1
fi
kill "$pid" 2>/dev/null
exit $status
