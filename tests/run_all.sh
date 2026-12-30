#!/usr/bin/env bash
# Runs every automatic check without opening a window. Fails on any error or warning.
set -u
cd "$(dirname "$0")/.."
godot="${GODOT:-godot}"
logs="$(mktemp -d)"
trap 'rm -rf "$logs"' EXIT

# The first import of a fresh clone reloads the add-ons and warns about it, so only
# the second one is checked.
"$godot" --headless --import >/dev/null 2>&1
"$godot" --headless --import >"$logs/import.log" 2>&1
"$godot" --headless res://tests/core_check.tscn >"$logs/core.log" 2>&1

players=4
for ((i = 1; i <= players; i++)); do
	"$godot" --headless res://tests/coop_check.tscn -- --players=$players >"$logs/coop_$i.log" 2>&1 &
done
wait

failed=0
if grep -HE "ERROR|WARNING|FAILED" "$logs"/*.log; then failed=1; fi
for log in "$logs"/core.log "$logs"/coop_*.log; do
	grep -h "check:" "$log" || { echo "$(basename "$log") did not finish"; failed=1; }
done
exit $failed
