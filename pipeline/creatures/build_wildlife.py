"""Builds the animals: python build_wildlife.py [name ...]
Needs bpy, numpy, numba, scikit-image and scipy."""
import importlib
import json
import os
import sys
import time

import bpy  # noqa: F401

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import glb  # noqa: E402

KINDS = {"deer_hind": "deer.Hind", "deer_stag": "deer.Stag", "deer_fawn": "deer.Fawn", "hollow_stag": "deer.HollowStag",
         "boar": "beasts.Boar", "hare": "beasts.Hare", "lampback": "beasts.Lampback", "fernback": "beasts.Fernback", "rake": "beasts.Rake", "thornback": "beasts.Thornback"}
OUT = os.path.join(HERE, "..", "..", "game", "assets", "wildlife")

if __name__ == "__main__":
    for name in sys.argv[1:] or KINDS:
        t0 = time.time()
        module, cls = KINDS[name].split(".")
        g = getattr(importlib.import_module(module), cls)()
        m, clips = g.body(), g.clips()
        os.makedirs(os.path.join(OUT, "facts"), exist_ok=True)
        glb.save(os.path.join(OUT, name + ".glb"), name, {name: m}, g.rig, clips)
        facts = dict(g.facts(), triangles=len(m["f"]), height=float(m["v"][:, 1].max()), clips={k: round(float(v[0]), 3) for k, v in clips.items()})
        json.dump(facts, open(os.path.join(OUT, "facts", name + ".json"), "w"), indent="\t", sort_keys=True, default=float)
        print("%s: %d triangles, %.2f m, %d bones, %d clips, %.0f s" % (name, len(m["f"]), m["v"][:, 1].max(), len(g.rig.names), len(clips), time.time() - t0))
