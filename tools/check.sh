#!/bin/sh
# Lists script and shader errors, if any. Exit code 1 when something is broken.
cd "$(dirname "$0")/.."
out=$(timeout 100 godot --headless --import 2>&1 | grep -E 'SCRIPT ERROR|SHADER ERROR|at: .*res://|Parse Error|^ERROR' | grep -v 'depended scripts' | grep -vE 'reload \(.*:0\)')
[ -z "$out" ] && echo "check: clean" && exit 0
echo "$out" | head -${1:-40}; exit 1
