#!/usr/bin/env bash
# Run one of Petra's Golden Hours v0.7 rebuild scripts without editing it.
# Her scripts expect to start in a folder that holds Source/, Textures/ and
# game/. This makes that folder from links into the repository.
#
#   pipeline/blender/rebuild_golden_hours.sh plant            # python script
#   pipeline/blender/rebuild_golden_hours.sh grove            # Blender script
#   pipeline/blender/rebuild_golden_hours.sh grove --in-place # overwrite game/ files
#
# Without --in-place the outputs go to a scratch copy of game/assets/bellhaven
# and game/world/bellhaven, so approved files never change by accident; the
# scratch folder is printed at the end for comparison. Source/ and Textures/
# are always the repository's (build.py and grain.py write into them, as
# Petra's own runs do). BLENDER overrides the Blender binary (default
# blender; Petra builds with 4.3.2).
set -euo pipefail
repo="$(cd "$(dirname "$0")/../.." && pwd)"
src="$repo/art/source/bellhaven/golden_hours"
name="${1:?usage: rebuild_golden_hours.sh SCRIPT [--in-place]}"
script="$src/Source/$name.py"
[ -f "$script" ] || { echo "no such script: $script" >&2; exit 2; }
work="$(mktemp -d)"
ln -s "$src/Source" "$work/Source"
ln -s "$src/Textures" "$work/Textures"
if [ "${2:-}" = "--in-place" ]; then
	ln -s "$repo/game" "$work/game"
else
	mkdir -p "$work/game/assets" "$work/game/world"
	cp -r "$repo/game/assets/bellhaven" "$work/game/assets/bellhaven"
	cp -r "$repo/game/world/bellhaven" "$work/game/world/bellhaven"
fi
cd "$work"
case "$name" in
	plant|grain) python3 "Source/$name.py" ;;
	*) "${BLENDER:-blender}" -b -P "Source/$name.py" ;;
esac
echo "Done. Working folder: $work"
