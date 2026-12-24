"""Turns the atlas (lore.js, assets/chart.js) into what the game's world map reads.

    python3 pipeline/lands/chart.py

Writes game/assets/world/chart.webp (the painting, untouched but for its format)
and game/world/lands/lands.json: every land of the sailing chart in the atlas's
own order, with its place on the 1200 by 800 chart. Only what a traveler could
read off a chart goes in. The atlas's adventure hooks and its six hidden isles
are for game masters and are left out on purpose, so they never ship to players.

OPEN is the one thing decided here: which lands can be walked in, and how ships
run between them. To open another land add it there; see docs/lands.md.
"""
import base64
import io
import json
import os
import re

from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
# id -> chart name, scene, what it is called on arrival. An id never changes: saves hold it.
OPEN = {
    "bellhaven": {"chart": "Eldervale", "scene": "res://world/bellhaven/market.tscn", "part": "Bellhaven", "mark": [430, 398]},
    "aster_quay": {"chart": "Aster Quay", "scene": "res://world/lands/aster_quay/aster_quay.tscn", "part": "The free port", "mark": [694, 467]},
    "sylvaris": {"chart": "Sylvaris", "scene": "res://world/lands/sylvaris/sylvaris.tscn", "part": "The south-east shore", "mark": [196, 100]},
    "varkhul": {"chart": "Varkhûl", "scene": "res://world/lands/varkhul/varkhul.tscn", "part": "The western shore", "mark": [702, 346]},
}
# Ships, both ways: from, to, hours under way, course over the chart.
ROUTES = [
    ["bellhaven", "aster_quay", 9, [[430, 398], [446, 424], [452, 470], [520, 484], [610, 478], [676, 478]]],
    ["aster_quay", "sylvaris", 26, [[676, 478], [600, 470], [540, 400], [548, 280], [500, 200], [400, 170], [300, 128], [256, 106], [200, 101]]],
    ["aster_quay", "varkhul", 14, [[710, 480], [748, 500], [790, 474], [780, 430], [720, 420], [684, 380], [694, 350]]],
]


def main():
    lore = open(os.path.join(ROOT, "lore.js"), encoding="utf-8").read()
    rows = re.search(r"const lands = records\(\s*'Lands',\s*\[(.*?)\],\s*`\n(.*?)`", lore, re.S)
    keys = re.findall(r"'(\w+)'", rows[1])
    lands = []
    for line in rows[2].strip().split("\n"):
        r = dict(zip(keys, line.split("|")))
        land = {"name": r["name"], "at": [int(r["x"]), int(r["y"])], "type": r["type"], "great": len(lands) < 8}
        lands.append(land)
    names = [land["name"] for land in lands]
    for v in OPEN.values():
        assert v["chart"] in names, v
    out = {"about": "Made by pipeline/lands/chart.py from the atlas. Don't edit.", "size": [1200, 800], "lands": lands, "open": OPEN, "routes": ROUTES}
    with open(os.path.join(ROOT, "game", "world", "lands", "lands.json"), "w", encoding="utf-8") as f:
        json.dump(out, f, ensure_ascii=False, indent=1)
    data = re.search(r"base64,([A-Za-z0-9+/=]+)", open(os.path.join(ROOT, "assets", "chart.js")).read())[1]
    os.makedirs(os.path.join(ROOT, "game", "assets", "world"), exist_ok=True)
    raw = base64.b64decode(data)
    assert Image.open(io.BytesIO(raw)).format == "WEBP"
    with open(os.path.join(ROOT, "game", "assets", "world", "chart.webp"), "wb") as f:
        f.write(raw)
    print(len(lands), "lands,", len(OPEN), "open")


if __name__ == "__main__":
    main()
