#!/usr/bin/env bash
# Rebuilds Liora and the travel pack from scratch into game/assets/characters/liora.
#   pipeline/blender/characters/liora/build.sh [work_dir]
# Needs Python 3.11+ with: bpy==5.3.1 numpy scipy numba pillow opencv-python-headless
# (set PYTHON to that interpreter). Then import the project in Godot.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
OUT="$HERE/../../../../game/assets/characters/liora"
WORK="${1:-$(mktemp -d)}"
PY="${PYTHON:-python3}"
mkdir -p "$WORK"
cd "$WORK"
export PYTHONPATH="$HERE/../kit"

# The CC0 MakeHuman base mesh, shape targets and rig, as packaged in the anny wheel.
if [ -z "${LIORA_ANNY:-}" ]; then
	export LIORA_ANNY="$WORK/anny"
	if [ ! -d "$LIORA_ANNY" ]; then
		curl -fsSLo anny.whl "$("$PY" -c 'import json,urllib.request as u; print(next(f["url"] for f in json.load(u.urlopen("https://pypi.org/pypi/anny/0.6.2/json"))["urls"] if f["filename"].endswith(".whl")))')"
		echo "bad70bdc2be0dfa9880d60129c3a1339678f08f493184f637dc2825c3e27b8d2  anny.whl" | sha256sum -c
		"$PY" -m zipfile -e anny.whl "$LIORA_ANNY"
	fi
fi

"$PY" "$HERE/shape.py"            # her figure and face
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
