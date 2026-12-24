#!/bin/sh
# Opens Neovim on this checkout's config without touching the live one: the
# config comes from the checkout, plugins and parsers from the copy that
# paper/verify_nvim.sh keeps, and state and cache go to a throwaway directory.
# Tool installers and linters are switched off (nvim/isolate.lua), as in the
# verify run, so nothing is downloaded.
# Usage: paper/nvim.sh [nvim arguments...]   (run paper/verify_nvim.sh once first)
here=$(cd "$(dirname "$0")" && pwd)
repo=$(dirname "$here")
tmp=${TMPDIR:-/tmp}
cache=${PAPER_NVIM_CACHE:-${tmp%/}/paper-nvim}
run=$(mktemp -d "${tmp%/}/paper-nvim-open.XXXXXX") || exit 1
trap 'rm -rf "$run"' EXIT
mkdir -p "$run/home"
env -u NVIM -u VIMINIT -u NVIM_APPNAME HOME="$run/home" \
  XDG_CONFIG_HOME="$repo/nvim/.config" XDG_DATA_HOME="$cache/data" \
  XDG_STATE_HOME="$run/state" XDG_CACHE_HOME="$run/cache" \
  nvim --cmd "luafile $here/nvim/isolate.lua" "$@"
