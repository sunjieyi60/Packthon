#!/bin/sh
set -eu
tmp=$(mktemp -d)
echo "Logs: $tmp"
godot --headless --log-file "$tmp/host.log" -s tests/lan.gd -- host > "$tmp/host" 2>&1 &
pid=$!
sleep 0.6
result=0
godot --headless --log-file "$tmp/join.log" -s tests/lan.gd -- join > "$tmp/join" 2>&1 || result=1
wait "$pid" || result=1
for side in host join; do
  head -25 "$tmp/$side"
  tail -3 "$tmp/$side"
done
exit "$result"
