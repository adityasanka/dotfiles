#!/bin/sh
# Runs every Paper verify command. Exits non-zero if any of them fails.
# Usage: paper/verify.sh [name ...]   e.g. paper/verify.sh palette ghostty
dir=$(cd "$(dirname "$0")" && pwd)
status=0
run() {
  echo "== $1"
  shift
  "$@" || status=1
}
want() {
  [ "$#" -eq 1 ] && return 0
  name=$1; shift
  for a in "$@"; do [ "$a" = "$name" ] && return 0; done
  return 1
}
want palette "$@" && run palette python3 "$dir/check_palette.py"
for f in "$dir"/verify_*; do
  [ -x "$f" ] || continue
  name=$(basename "$f"); name=${name#verify_}; name=${name%.*}
  want "$name" "$@" && run "$name" "$f"
done
exit $status
