"""Writes the tables of docs/buildings.md from the game's own files, so the report
can't say more than the build does. From the root, after region_kit.py:

    python3 pipeline/region/building_report.py
"""
import collections
import json
import os
import re

import plan

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
DOC = os.path.join(ROOT, "docs", "buildings.md")
AREAS = [("wf", "Golden Waterfront", plan.WATERFRONT_BUILDINGS), ("aq", "Artisan Quarter", plan.QUARTER_BUILDINGS), ("up", "Upper Bellhaven", plan.UPPER_BUILDINGS),
         ("fm", "Farmlands", plan.FARM_BUILDINGS), ("wd", "Bellhaven Wilds", plan.WILDS_BUILDINGS), ("ov", "Old village", [])]
NATURE = {"wd6", "wd7"}  # hollow tree and cave: can be entered, but nobody built them
SHUT = {"ov": 1}  # the watchtower on its islet
MORE = {"ov": 1}  # Orren's cottage, a scene of its own (song.gd)
RULE = {"home": "private: locked by night; by day knock, or walk in once you know them", "lodging": "open to callers in its hours", "shop": "public in its hours",
        "tavern": "public in its hours", "work": "public in its hours", "store": "public in its hours", "civic": "public in its hours", "guard": "public in its hours",
        "open": "no door", "vacant": "locked; the key is kept at the council house"}


def clock(h):
    return "always" if h["hours"] == [0, 24] and h["kind"] not in ("home", "vacant") else "7:00 to 21:30" if h["kind"] == "home" else "with the key" if h["kind"] == "vacant" else f"{h['hours'][0]}:00 to {h['hours'][1]}:00"


def main():
    homes = json.load(open(os.path.join(ROOT, "game/assets/bellhaven/region/interiors.json")))
    out = ["| Area | Buildings | Can be entered | Structures without an inside |", "| --- | --- | --- | --- |"]
    sums = [0, 0]
    for key, name, rows in AREAS:
        mine = [a for a in homes if a.startswith(key) and a not in NATURE]
        n = len(mine) + SHUT.get(key, 0) + MORE.get(key, 0) - (1 if key == "ov" else 0)  # the farmhouse and its barn share a roof
        inside = n - SHUT.get(key, 0)
        bare = collections.Counter(r[0].removesuffix("_o").replace("_", " ") for i, r in enumerate(rows) if f"{key}{i}" not in homes)
        sums = [sums[0] + n, sums[1] + inside]
        out.append(f"| {name} | {n} | {inside} | {', '.join(f'{k} ({v})' if v > 1 else k for k, v in bare.items()) or 'none'} |")
    out.append(f"| **All** | **{sums[0]}** | **{sums[1]} ({100 * sums[1] / sums[0]:.0f}%)** | |")
    kinds = collections.Counter(h["kind"] for h in homes.values())
    out += ["", "| Access | Addresses | Rule |", "| --- | --- | --- |"] + [f"| {k} | {n} | {RULE[k]} |" for k, n in kinds.most_common()]
    full = ["| Address | What | Access | Hours | Lives or works there |", "| --- | --- | --- | --- | --- |"]
    for a, h in homes.items():
        full.append(f"| {a} | {h['title']} | {h['kind']} | {clock(h)} | {', '.join(h['owners'] or h['keepers']) or ''} |")
    text = open(DOC).read()
    for tag, rows in (("counts", out), ("addresses", full)):
        text = re.sub(rf"(<!-- {tag} -->\n).*?(<!-- /{tag} -->)", lambda m: m[1] + "\n".join(rows) + "\n" + m[2], text, flags=re.S)
    open(DOC, "w").write(text)
    print("\n".join(out))


if __name__ == "__main__":
    main()
