#!/usr/bin/env bash
# Rebuilds Liora and the travel pack from scratch into game/assets/characters/liora.
#   pipeline/blender/characters/liora/build.sh <refs_dir> [work_dir]
# refs_dir holds four of Honri's Tripo3D screenshots (kept out of the repository):
#   ref1.png  front headshot      ref2.png  her left profile
#   ref5.png  close-up of the eyes  ref6.png  close-up of the mouth
# Needs Python 3.11+ with: bpy==5.3.1 numpy scipy numba pillow opencv-python-headless
# (set PYTHON to that interpreter). Then import the project in Godot.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
OUT="$HERE/../../../../game/assets/characters/liora"
REFS="$(cd "$1" && pwd)"
WORK="${2:-$(mktemp -d)}"
PY="${PYTHON:-python3}"
mkdir -p "$WORK"
cd "$WORK"
cp "$REFS"/ref{1,2,5,6}.png .

# The CC0 MakeHuman base mesh, shape targets and rig, as packaged in the anny wheel.
if [ -z "${LIORA_ANNY:-}" ]; then
	export LIORA_ANNY="$WORK/anny"
	if [ ! -d "$LIORA_ANNY" ]; then
		curl -fsSLo anny.whl "$("$PY" -c 'import json,urllib.request as u; print(next(f["url"] for f in json.load(u.urlopen("https://pypi.org/pypi/anny/0.6.2/json"))["urls"] if f["filename"].endswith(".whl")))')"
		echo "bad70bdc2be0dfa9880d60129c3a1339678f08f493184f637dc2825c3e27b8d2  anny.whl" | sha256sum -c
		"$PY" -m zipfile -e anny.whl "$LIORA_ANNY"
	fi
fi

# The face fit takes several minutes, so its result is kept in head_fit.npz.
# REFIT=1 solves it again from the headshots.
"$PY" "$HERE/unpack_fit.py"
if [ "${REFIT:-0}" = 1 ]; then
	YAW=1.4 "$PY" "$HERE/fit.py"
	"$PY" "$HERE/fit2.py"
	"$PY" "$HERE/head.py"
fi
"$PY" "$HERE/facetex.py"          # headshots projected into the head's UVs
"$PY" "$HERE/facecomp.py"         # evened out and blended into one painted face
"$PY" "$HERE/shape.py"            # body proportions, jaw line
"$PY" "$HERE/paint.py"            # geometry (geo.py, hair.py), occlusion, UV atlas
"$PY" "$HERE/texture.py"
"$PY" "$HERE/texture_hair_eyes.py"
"$PY" "$HERE/skin.py"             # final head paint, decay order, skull
"$PY" "$HERE/export.py" liora.glb # rig, face shapes, clips (anim.py)
"$PY" "$HERE/pack.py"
cp liora.glb travel_pack.glb "$OUT/"
"$PY" - "$OUT" <<'P'
import sys
import cv2
for name in ("liora_head", "liora_outfit", "liora_hair", "liora_eyes", "liora_skull", "travel_pack"):
    cv2.imwrite(f"{sys.argv[1]}/{name}.webp", cv2.imread(name + ".png", -1), [cv2.IMWRITE_WEBP_QUALITY, 94])
P
echo "Done. Work files are in $WORK"
