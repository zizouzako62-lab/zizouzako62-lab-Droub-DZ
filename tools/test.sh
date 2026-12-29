#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
export XDG_DATA_HOME="$(mktemp -d "$PWD/.godot/tests.XXXXXX")"
trap 'rm -rf "$XDG_DATA_HOME"' EXIT
for test in tests/*.gd; do
  mkdir -p "$XDG_DATA_HOME/$(basename "$test")"
  XDG_DATA_HOME="$XDG_DATA_HOME/$(basename "$test")" timeout 60 godot --headless --script "$test" > "$XDG_DATA_HOME/result" 2>&1 || { cat "$XDG_DATA_HOME/result"; exit 1; }
  cat "$XDG_DATA_HOME/result"
  grep -q '^PASS' "$XDG_DATA_HOME/result"
  if grep -q ERROR "$XDG_DATA_HOME/result"; then exit 1; fi
done
