"""How far any piece goes into the ground in every clip, and how high the body
lies at the end of a fall. python check_poses.py NAME ..."""
import importlib
import os
import sys

import bpy  # noqa: F401
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build_constructs import KINDS  # noqa: E402
from rig import Pose  # noqa: E402

def quat_m(q):
    x, y, z, w = q
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


def look(name):
    g = getattr(importlib.import_module(name), KINDS[name])()
    b = g.body()
    of = b["j"][:, 0]
    print(name)
    for clip, (sec, times, rot, pos) in g.clips().items():
        low, who, when, top = 9, "", 0, 0
        for f in range(0, len(times), max(1, len(times) // 14)):
            p = Pose(g.rig)
            p.rot = np.array([quat_m(q) for q in rot[f]])
            p.pos = pos[f]
            top = 0
            for i, n in enumerate(g.rig.names):
                v = b["v"][of == i]
                if len(v):
                    R, at = p.world(n)
                    y = (v - g.rig.head[i]) @ R[1] + at[1]
                    top = max(top, y.max())
                    if y.min() < low:
                        low, who, when = y.min(), n, times[f]
            last = top
        print("  %-8s lowest %6.2f (%s at %.1f s), ends %.1f m high" % (clip, low, who, when, last))


if __name__ == "__main__":
    for n in sys.argv[1:]:
        look(n)
