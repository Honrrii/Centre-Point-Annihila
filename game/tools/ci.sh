#!/usr/bin/env bash
# Runs every headless check the way CI does. From the repository root:
#   GODOT=/path/to/godot game/tools/ci.sh [report_dir]
# On Windows, run it from Git Bash with the console build:
#   GODOT=".../Godot_v4.8-stable_win64_console.exe" game/tools/ci.sh
# Exits non-zero if any test fails, any log shows a script error, or any run
# leaks ObjectDB instances at exit. On Linux half the processor's cores run checks
# side by side, each with a user folder of its own; JOBS=1 runs them in turn. Logs and the asset report go to report_dir.
set -uo pipefail

GODOT="${GODOT:-godot}"
OUT="${1:-ci-report}"
mkdir -p "$OUT"
OUT="$(cd "$OUT" && pwd)"
cd "$(dirname "$0")/.."   # game/
RESULTS="$(mktemp -d)"
trap 'rm -rf "$RESULTS"' EXIT
if [ "$(uname -s)" = Linux ]; then
	JOBS="${JOBS:-$(( ($(nproc) + 1) / 2 ))}"
else
	JOBS=1  # there every run would share one user folder
fi

fail() {  # fail <what>: one line for the list at the end
	echo "$1" >>"$RESULTS/failed"
}

# Starts a check as soon as one of the places is free.
run() {
	if [ "$JOBS" -le 1 ]; then
		check "$@"
		return
	fi
	while [ "$(jobs -rp | wc -l)" -ge "$JOBS" ]; do
		wait -n
	done
	XDG_DATA_HOME="$RESULTS/user_$1" check "$@" &
}

check() {  # check <name> <timeout seconds> <godot args...>
	local name="$1" limit="$2"
	shift 2
	local log="$OUT/$name.log"
	local start=$SECONDS
	timeout "$limit" "$GODOT" "$@" >"$log" 2>&1
	local code=$?
	local problems=""
	[ $code -ne 0 ] && problems="exit $code"
	[ $code -eq 124 ] && problems="timed out after ${limit}s"
	grep -q "SCRIPT ERROR" "$log" && problems="${problems:+$problems, }script error"
	grep -q "ObjectDB instances* w[ae][rs]e* leaked" "$log" && problems="${problems:+$problems, }ObjectDB leak at exit"
	if [ -n "$problems" ]; then
		fail "$name ($problems)"
		# In one piece, so that checks side by side don't mix their lines.
		printf '%s\n' "FAIL  $name: $problems  [$((SECONDS - start)) s]
$(grep -E "FAIL|ERROR|leaked" "$log" | head -20 | sed 's/^/      /')"
	else
		echo "ok    $name  [$((SECONDS - start)) s]"
	fi
}

echo "Godot: $("$GODOT" --version)"
# Import first: every later step needs .godot/imported. Import errors fail CI.
check import 900 --headless --editor --import
if grep -E "^ERROR:" "$OUT/import.log" | grep -v "Condition \"status < 0\"" >/dev/null; then
	fail "import (errors in log)"
	echo "FAIL  import: errors in the import log"
	grep -E "^ERROR:" "$OUT/import.log" | head -20 | sed 's/^/      /'
fi

run scenes 600 --headless --script tests/run.gd -- scenes
run import_check 300 --headless --script tests/import_check.gd
for t in market interaction song neighbors characters villagers regions outskirts hours env004 route_plan placement leaks; do
	run "$t" 600 --headless --script tests/run.gd -- "$t"
done
# The same gameplay at a fixed 60 ticks per second: catches anything timed
# by the wall clock instead of game time (the old interaction cooldown).
run market_fixed_fps 600 --headless --fixed-fps 60 --script tests/run.gd -- market
run interaction_fixed_fps 300 --headless --fixed-fps 60 --script tests/run.gd -- interaction
# Feet stay where they are put down; heads lead a turn.
run steps 300 --headless --fixed-fps 60 --script tests/run.gd -- steps
# A people without legs, on the flat, on stairs, beside a wall, and in every garment.
run serpent 300 --headless --fixed-fps 60 --script tests/run.gd -- serpent
# Wings on a back: folded, open, clear of the ground and of walls, and only looks.
run wings 300 --headless --fixed-fps 60 --script tests/run.gd -- wings
# Greater Bellhaven in parts, because all of it walks a long way.
for part in residents talk shops weather saving doors south north city water rivers land giant grounded steady; do
	run "greater_$part" 600 --headless --fixed-fps 60 --script tests/run.gd -- greater "$part"
done
# The Living Landscape: solid ground as drawn, rock and wood in their places, the wild
# paths under feet of every size, and settings that each work alone.
for part in ground rocks woods air settings; do
	run "landscape_$part" 400 --headless --fixed-fps 60 --script tests/run.gd -- landscape "$part"
done
for body in dwarf strixis lamia pangolin frog fox ember bear; do
	TRAVELER=$body run "landscape_paths_$body" 400 --headless --fixed-fps 60 --script tests/run.gd -- landscape paths
done
# Every door and room: the rules, what is remembered, and a walk through each.
for part in census rules keep handle folk walks_wf walks_aq walks_up walks_fm walks_ov; do
	run "interiors_$part" 600 --headless --fixed-fps 60 --script tests/run.gd -- interiors "$part"
done
# The character creator, and the town again as somebody made in it.
for part in record controls screen haste bodies journey; do
	run "creator_$part" 300 --headless --fixed-fps 60 --script tests/run.gd -- creator "$part"
done
run creator_speed 120 --headless --script tests/run.gd -- creator_speed 4
for who in dwarf strixis lamia pangolin frog fox ember; do
	export TRAVELER=$who
	run "market_as_$who" 600 --headless --fixed-fps 60 --script tests/run.gd -- market
	run "outskirts_as_$who" 600 --headless --fixed-fps 60 --script tests/run.gd -- outskirts
	run "combat_as_$who" 300 --headless --fixed-fps 60 --script tests/run.gd -- combat bouts
	unset TRAVELER
done
run progress 120 --headless --script tests/run.gd -- progress
for part in rules kill yard; do
	run "mastery_$part" 300 --headless --fixed-fps 60 --script tests/run.gd -- mastery "$part"
done
# By itself: beside other checks, about one run in twenty ends with one empty
# RefCounted left over. It belongs to the engine's threaded loading, which this
# check drives faster than any player can; no cause was found in our own code.
wait
check horizon 300 --headless --fixed-fps 60 --script tests/run.gd -- horizon
for part in rules keys bouts; do
	run "combat_$part" 300 --headless --fixed-fps 60 --script tests/run.gd -- combat "$part"
done
for part in rows senses fight_people fight_dead fight_rest boss neutral record world defeat; do
	run "foes_$part" 300 --headless --fixed-fps 60 --script tests/run.gd -- foes "$part"
done
for part in ground life; do
	run "camps_$part" 300 --headless --fixed-fps 60 --script tests/run.gd -- camps "$part"
done
for part in records pack loot trade wield shots panels finds loop; do
	run "armory_$part" 300 --headless --fixed-fps 60 --script tests/run.gd -- armory "$part"
done
for part in homes herds alarm swarms giants talk ways count hunt cost; do
	run "wild_$part" 300 --headless --fixed-fps 60 --script tests/run.gd -- wild "$part"
done
# What lives in the lands across the sea has ground that suits it.
for land in aster_quay sylvaris varkhul; do
	run "land_life_$land" 300 --headless --fixed-fps 60 --script tests/run.gd -- land_life "$land"
done
# The lands themselves: the chart, sailing, what is kept, the map, and the player
# on foot from each landing to every place in it.
for part in atlas voyage moment map edge stands folk walk_aster walk_sylvaris walk_varkhul; do
	run "lands_$part" 300 --headless --fixed-fps 60 --script tests/run.gd -- lands "$part"
done
run assets 600 --headless --script tests/run.gd -- assets
run legacy_first_steps 300 --headless --script legacy/first_steps/check.gd

# Triangle, material, texture and LOD report. Over-budget unapproved art fails.
run asset_report 600 --headless --script tools/asset_report.gd -- "$OUT/asset_report.md" "$OUT/asset_report.json"

wait
echo
if [ ! -s "$RESULTS/failed" ]; then
	echo "All checks passed."
	exit 0
fi
echo "$(wc -l <"$RESULTS/failed") check(s) failed:"
sed 's/^/  /' "$RESULTS/failed"
exit 1
