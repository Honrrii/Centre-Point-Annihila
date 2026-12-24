"""Builds the constructs: python build_constructs.py [name ...]
Needs numpy and Blender's bpy module (for its ray casting only)."""
import json
import os
import sys
import time

import bpy  # noqa: F401  brings mathutils

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import importlib  # noqa: E402

import glb  # noqa: E402

KINDS = {"tor_warden": "TorWarden", "hollow_grove": "HollowGrove", "shard_sentinel": "ShardSentinel", "bell_keeper": "BellKeeper", "ruin_walker": "RuinWalker", "cairnling": "Cairnling", "castellan": "Castellan", "hedge_shepherd": "HedgeShepherd", "dolmen": "Dolmen", "glass_lancer": "GlassLancer", "quay_porter": "QuayPorter"}
OUT = os.path.join(HERE, "..", "..", "game", "assets", "constructs")

if __name__ != "__main__":
    KIND_LIST = []
else:
    KIND_LIST = sys.argv[1:] or KINDS
os.makedirs(OUT, exist_ok=True)
facts_path = os.path.join(OUT, "facts.json")
for name in KIND_LIST:
    t0 = time.time()
    g = getattr(importlib.import_module(name), KINDS[name])()
    m, clips = g.body(), g.clips()
    glb.save(os.path.join(OUT, name + ".glb"), name, {name: m}, g.rig, clips)
    facts = json.load(open(facts_path)) if os.path.exists(facts_path) else {}
    facts[name] = dict(g.facts(), height=round(float(m["v"][:, 1].max()), 2), triangles=len(m["f"]), clips={k: round(float(v[0]), 3) for k, v in clips.items()})
    json.dump(facts, open(facts_path, "w"), indent="\t", sort_keys=True, default=float)
    print("%s: %d triangles, %.1f m, %d bones, %d clips, %.0f s" % (name, len(m["f"]), m["v"][:, 1].max(), len(g.rig.names), len(clips), time.time() - t0))
