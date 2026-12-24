#!/bin/sh
# Checks the Neovim part of Paper: the colourscheme, syntax on sample files and
# the statusline, read back from a headless Neovim running this checkout's
# config. Prints one line per failed expectation and exits 1 on any failure.
#
# Nothing under ~/.config, ~/.local/share/nvim or ~/.local/state/nvim is
# written. Plugins and Treesitter parsers are copied once from the installed
# Neovim into a cache directory, and copied again when the set installed
# changes. Nothing is downloaded. Without installed plugins the colourscheme is
# still checked, and SKIP lines say what was not.
#
#   PAPER_NVIM_SOURCE  installed data to copy  (default ~/.local/share/nvim)
#   PAPER_NVIM_CACHE   where the copy is kept  (default $TMPDIR/paper-nvim)
here=$(cd "$(dirname "$0")" && pwd)
config_home=$(dirname "$here")/nvim/.config
source_data=${PAPER_NVIM_SOURCE:-${XDG_DATA_HOME:-$HOME/.local/share}/nvim}
tmp=${TMPDIR:-/tmp}
cache=${PAPER_NVIM_CACHE:-${tmp%/}/paper-nvim}
lock=$config_home/nvim/lazy-lock.json
failures=0

fail() {
  echo "FAIL $1"
  failures=$((failures + 1))
}
finish() {
  if [ "$failures" -gt 0 ]; then
    echo "nvim: $failures failure(s)"
    exit 1
  fi
  echo "nvim: ok"
  exit 0
}

if ! command -v nvim >/dev/null 2>&1; then
  fail "nvim: expected it on PATH, actual not found"
  finish
fi

run=$(mktemp -d "${tmp%/}/paper-nvim-run.XXXXXX") || exit 1
trap 'rm -rf "$run"' EXIT
trap 'exit 1' HUP INT TERM

# What is installed: plugin and parser names, and the commit of each plugin.
listing() {
  (cd "$1" 2>/dev/null && ls lazy site/parser 2>/dev/null &&
    cat lazy/*/.git/HEAD 2>/dev/null)
}
plugins=
if [ -d "$source_data/lazy/lazy.nvim" ]; then
  plugins=1
  mkdir -p "$cache/data/nvim"
  if [ "$(listing "$source_data")" != "$(listing "$cache/data/nvim")" ]; then
    echo "INFO copying plugins and parsers from $source_data to $cache"
    for part in lazy site; do
      rm -rf "$cache/data/nvim/$part"
      [ -d "$source_data/$part" ] || continue
      # -c clones on APFS; other systems do not have it
      cp -Rc "$source_data/$part" "$cache/data/nvim/$part" 2>/dev/null || {
        rm -rf "$cache/data/nvim/$part"
        cp -R "$source_data/$part" "$cache/data/nvim/$part"
      }
    done
  fi
  # a session saved by an earlier run would be restored by this one
  rm -rf "$cache/data/nvim/sessions"
fi

mkdir -p "$run/home" "$run/work"
cp "$here"/samples/sample.* "$run/work/"

# check <name> <nvim arguments...>: runs nvim/check.lua and collects its lines.
check() {
  name=$1
  shift
  (
    cd "$run/work" || exit 1
    # TMUX is unset so that no plugin talks to the tmux server this runs in
    env -u TMUX -u NVIM -u VIMINIT -u NVIM_APPNAME HOME="$run/home" \
      XDG_CONFIG_HOME="$config_home" XDG_DATA_HOME="$data_home" \
      XDG_STATE_HOME="$run/state" XDG_CACHE_HOME="$run/cache" \
      PAPER_DIR="$here" PAPER_CONFIG="$config_home/nvim" \
      PAPER_CHECK="$name" PAPER_PLUGINS="$plugins" PAPER_OUT="$run/$name.out" \
      nvim --headless "$@" -c "luafile $here/nvim/check.lua" \
      >"$run/$name.log" 2>&1 </dev/null
  )
  if [ "$(tail -n 1 "$run/$name.out" 2>/dev/null)" != "DONE" ]; then
    fail "$name run: expected the checks to finish, actual Neovim stopped early"
  fi
  if [ -f "$run/$name.out" ]; then
    sed '/^DONE$/d' "$run/$name.out"
    failures=$((failures + $(grep -c '^FAIL ' "$run/$name.out")))
  fi
  # headless Neovim prints its messages, so any output is an error or a warning
  if [ -s "$run/$name.log" ]; then
    tr -d '\r' <"$run/$name.log" | sed '/^[[:space:]]*$/d' >"$run/$name.lines"
    while IFS= read -r line; do
      fail "$name run output: expected none, actual $line"
    done <"$run/$name.lines"
  fi
}

lock_before=$(cksum <"$lock")
data_home=$run/data
check colourscheme --clean --cmd "set runtimepath^=$config_home/nvim"
if [ -n "$plugins" ]; then
  data_home=$cache/data
  check config --cmd "luafile $here/nvim/isolate.lua"
else
  echo "SKIP full config, startup messages, lualine: no plugins in $source_data"
fi
if [ "$(cksum <"$lock")" != "$lock_before" ]; then
  fail "lazy-lock.json: expected unchanged by this run, actual modified"
fi
finish
