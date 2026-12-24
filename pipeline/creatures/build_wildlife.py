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
         "boar": "beasts.Boar", "hare": "beasts.Hare", "lampback": "beasts.Lampback", "fernback": "beasts.Fernback", "rake": "beasts.Rake", "thornback": "beasts.Thornback", "hedgehog": "beasts.Hedgehog",
         "cliff_goat": "far_beasts.CliffGoat", "crown_elk": "far_beasts.CrownElk", "rhoswen": "far_beasts.Rhoswen", "campanella": "far_beasts.Campanella", "campanella_calf": "far_beasts.CampanellaCalf",
         "korrum": "far_beasts.Korrum", "cinder_pip": "far_beasts.CinderPip", "slagjaw": "far_beasts.Slagjaw",
         "quay_gull": "shore_and_grove.Gull", "skimmer": "shore_and_grove.Skimmer", "cove_seal": "shore_and_grove.Seal", "hullback": "shore_and_grove.HullbackCrab", "honeymantle": "shore_and_grove.Honeymantle", "briar_lurker": "shore_and_grove.BriarLurker",
         "heron": "birds.Heron", "mossgrouse": "birds.Grouse", "rook": "birds.Rook", "duskowl": "birds.Duskowl",
         "emberskink": "small.Lizard", "bellfrog": "small.Frog", "gloomcrawler": "small.Crawler",
         "trout": "swarm.Trout", "moss_carp": "swarm.Carp", "dragonfly": "swarm.Dragonfly", "firefly": "swarm.Firefly", "glow_moth": "swarm.Moth", "skyveil": "swarm.Skyveil"}
OUT = os.path.join(HERE, "..", "..", "game", "assets", "wildlife")

if __name__ == "__main__":
    os.makedirs(os.path.join(OUT, "facts"), exist_ok=True)
    for name in sys.argv[1:] or KINDS:
        t0 = time.time()
        module, cls = KINDS[name].split(".")
        g = getattr(importlib.import_module(module), cls)()
        m = (getattr(g, "body_mesh", None) or g.body)()
        if hasattr(g, "bends"):  # moved by swarm.gdshader, many at a time: no skeleton
            del m["j"], m["w"]
            m["c"][:, 3] = g.bends(m["v"])
            glb.save(os.path.join(OUT, name + ".glb"), name, {name: m})
            json.dump(dict(g.facts(), triangles=len(m["f"])), open(os.path.join(OUT, "facts", name + ".json"), "w"), indent="\t", sort_keys=True, default=float)
            print("%s: %d triangles" % (name, len(m["f"])))
            continue
        clips = g.clips()
        glb.save(os.path.join(OUT, name + ".glb"), name, {name: m}, g.rig, clips)
        facts = dict(g.facts(), triangles=len(m["f"]), height=float(m["v"][:, 1].max()), clips={k: round(float(v[0]), 3) for k, v in clips.items()})
        json.dump(facts, open(os.path.join(OUT, "facts", name + ".json"), "w"), indent="\t", sort_keys=True, default=float)
        print("%s: %d triangles, %.2f m, %d bones, %d clips, %.0f s" % (name, len(m["f"]), m["v"][:, 1].max(), len(g.rig.names), len(clips), time.time() - t0))
