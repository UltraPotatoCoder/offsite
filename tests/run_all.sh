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

# Runs faster than real time.
"$godot" --headless --fixed-fps 60 res://tests/bike_check.tscn >"$logs/bike.log" 2>&1

players=4
for ((i = 1; i <= players; i++)); do
	"$godot" --headless res://tests/coop_check.tscn -- --players=$players >"$logs/coop_$i.log" 2>&1 &
done
wait

riders=3
for ((i = 1; i <= riders; i++)); do
	late=""
	if ((i == riders)); then late="--late"; fi
	"$godot" --headless res://tests/ride_coop_check.tscn -- --players=$riders $late >"$logs/ride_$i.log" 2>&1 &
done
wait

failed=0
# Jolt can print this harmless warning when physics runs faster than real time.
if grep -HE "ERROR|WARNING|FAILED" "$logs"/*.log | grep -v "bike.log:WARNING: Jolt Physics job system"; then failed=1; fi
for log in "$logs"/core.log "$logs"/bike.log "$logs"/coop_*.log "$logs"/ride_*.log; do
	grep -h "check:" "$log" || { echo "$(basename "$log") did not finish"; failed=1; }
done
exit $failed
