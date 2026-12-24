#!/bin/sh
# The full-stack scene: tmux on this checkout's config, Neovim (two splits)
# in the left pane, the colour test in the right pane, two more windows.
# Run it inside an isolated Ghostty window:
#   paper/shot.sh /tmp/full.png 10 "$PWD/paper/scene.sh"
# With PAPER_SCENE_LOG=<file> it also walks right and back with Ctrl-l / Ctrl-h
# (vim-tmux-navigator) and logs where the focus is after each key:
#   "<step> pane=<tmux pane index> nvim-window=<winnr>"
# The tmux server is private (socket paper-scene); kill it when done:
#   tmux -L paper-scene kill-server
here=$(cd "$(dirname "$0")" && pwd)
repo=$(dirname "$here")
sock=${TMPDIR:-/tmp}/paper-scene-nvim.$$
T="tmux -L paper-scene -f $repo/tmux/.config/tmux/tmux.conf"
$T kill-server 2>/dev/null
cd "$here/samples" || exit 1
$T new-session -d -s wiki -n nvim -x 160 -y 40 \
  "$here/nvim.sh --listen $sock -O sample.go sample.ts"
$T split-window -h -l 36% -t wiki:1 "$here/colortest.sh 3600"
$T new-window -d -t wiki -n server
$T new-window -d -t wiki -n logs
$T select-pane -t wiki:1.1
if [ -n "$PAPER_SCENE_LOG" ]; then
  (
    : >"$PAPER_SCENE_LOG"
    where() {
      sleep 0.7
      echo "$1 pane=$($T display-message -p -t wiki:1 '#{pane_index}')" \
        "nvim-window=$(nvim --server "$sock" --remote-expr 'winnr()' 2>/dev/null)" >>"$PAPER_SCENE_LOG"
    }
    sleep 5
    client=$($T list-clients -F '#{client_name}' | head -1)
    nvim --server "$sock" --remote-expr 'execute("1wincmd w")' >/dev/null 2>&1
    where start
    for key in C-l C-l C-h C-h; do
      $T send-keys -K -c "$client" "$key"
      where "$key"
    done
    nvim --server "$sock" --remote-expr 'execute("1wincmd w")' >/dev/null 2>&1
  ) &
fi
exec $T attach -t wiki
