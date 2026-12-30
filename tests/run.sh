#!/bin/bash
# Runs the automated suites in parallel. Usage: tests/run.sh [suite...]   e.g. tests/run.sh core mp
cd "$(dirname "$0")/.."
T=$(mktemp -d); G="godot --headless --path ."
suites=("$@"); [ $# -eq 0 ] && suites=($(ls tests/test_*.gd | sed 's/.*test_//;s/\.gd//' | grep -vE '^(host|join|host2|join2|host3|join3|host4|join4|host5|join5|shows|games|perf|shots)$') shows:cat shows:flood shows:toys shows:suitcase shows:storm shows:hand shows:moon shows:gnomes shows:founder shows:dominoes games:hide games:race games:joust games:bowl games:golf games:ball games:moves mp mp2 mp3 mp4 mp5 relay)
filter() { grep -vE '^(Godot Engine|$)|^OpenGL|^   at: |leaked|still in use|ObjectDB|Leaked instance|^     at: (cleanup|clear)' ; }
pair() { # name, extra args, test suffix
  $G -- --test=host$3 --codefile=$T/$1.code $2 > $T/$1.host 2>&1 & local h=$!
  $G -- --test=join$3 --codefile=$T/$1.code --token=tester $2 > $T/$1.join 2>&1; local a=$?
  wait $h; local b=$?
  { echo "== $1 host"; filter < $T/$1.host; echo "== $1 join"; filter < $T/$1.join; } > $T/$1.out
  [ $a -eq 0 ] && [ $b -eq 0 ] && ! grep -q 'SCRIPT ERROR' $T/$1.out
}
one() {
  case $1 in
    mp) pair mp "" ;;
    mp2) pair mp2 "" 2 ;;
    mp3) pair mp3 "" 3 ;;
    mp4) pair mp4 "" 4 ;;
    mp5) pair mp5 "" 5 ;;
    relay) godot --headless --path . --script tools/relay/relay_server.gd -- --port=24711 > $T/relay.srv 2>&1 & local s=$!
      sleep 1; pair relay "--relay=ws://127.0.0.1:24711"; local x=$?; kill $s; return $x ;;
    *) x=""; [ $1 = story ] && x="--opening --allow_save"; [[ $1 = *:* ]] && x="--part=${1#*:}"; $G --fixed-fps 60 -- --test=${1%%:*} $x 2>&1 | filter > $T/$1.out; local x=${PIPESTATUS[0]}; [ $x -eq 0 ] && ! grep -q 'SCRIPT ERROR' $T/$1.out ;;
  esac
}
bad=0; pids=()
i=0
while [ $i -lt ${#suites[@]} ]; do   # three at a time keeps the four cores honest
  pids=(); batch=("${suites[@]:$i:3}")
  for s in "${batch[@]}"; do one $s & pids+=($!); done
  for k in "${!batch[@]}"; do
    if wait ${pids[$k]}; then echo "PASS ${batch[$k]}  $(grep -hE '[0-9]+ passed' $T/${batch[$k]}.out | tr '\n' ' ')"
    else echo "FAIL ${batch[$k]}"; grep -v "backtrace\|\[[0-9]\] \|Lambda capture\|anonymous lambda" $T/${batch[$k]}.out | head -40; bad=1; fi
  done
  i=$((i+3))
done
rm -rf "$T"; exit $bad
