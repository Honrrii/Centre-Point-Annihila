"""Writes one skinned creature as a .glb, straight from numpy arrays.

Godot's axes throughout: metres, Y up, the creature faces +Z. What a corner carries:

    POSITION, NORMAL, JOINTS_0, WEIGHTS_0
    COLOR_0      rgb paint, a = moss (constructs) or how soft the coat is (animals)
    TEXCOORD_0   x and y of the resting body
    TEXCOORD_1   z of the resting body, and a code: surface number + glow * 0.9

The resting place goes along because paint must stay on a body that bends.
"""
import json
import struct

import numpy as np

FLOAT, UBYTE, USHORT, UINT = 5126, 5121, 5123, 5125


class Writer:
    def __init__(o):
        o.blob, o.views, o.acc = bytearray(), [], []

    def add(o, a, kind, target=None, norm=False, bounds=False):
        a = np.ascontiguousarray(a)
        ctype = {np.dtype("f4"): FLOAT, np.dtype("u1"): UBYTE, np.dtype("u2"): USHORT, np.dtype("u4"): UINT}[a.dtype]
        while len(o.blob) % 4:
            o.blob.append(0)
        view = {"buffer": 0, "byteOffset": len(o.blob), "byteLength": a.nbytes}
        if target:
            view["target"] = target
        o.blob += a.tobytes()
        o.views.append(view)
        row = {"bufferView": len(o.views) - 1, "componentType": ctype, "count": len(a), "type": kind}
        if norm:
            row["normalized"] = True
        if bounds:
            b = a.reshape(len(a), -1)
            row["min"], row["max"] = b.min(0).tolist(), b.max(0).tolist()
        o.acc.append(row)
        return len(o.acc) - 1


def attributes(w, m):
    at = {"POSITION": w.add(m["v"].astype("f4"), "VEC3", 34962, bounds=True),
          "NORMAL": w.add(m["n"].astype("f4"), "VEC3", 34962),
          "COLOR_0": w.add(np.clip(m["c"] * 255 + .5, 0, 255).astype("u1"), "VEC4", 34962, norm=True),
          "TEXCOORD_0": w.add(m["rest"][:, :2].astype("f4"), "VEC2", 34962),
          "TEXCOORD_1": w.add(np.c_[m["rest"][:, 2], m["code"]].astype("f4"), "VEC2", 34962)}
    if "j" in m:
        at["JOINTS_0"] = w.add(m["j"].astype("u2"), "VEC4", 34962)
        at["WEIGHTS_0"] = w.add(m["w"].astype("f4"), "VEC4", 34962)
    return at


def save(path, name, meshes, rig=None, clips=None):
    """meshes: {node name: arrays}. clips: {name: (seconds, times, rot[f,b,4], pos[f,b,3])}."""
    w = Writer()
    doc = {"asset": {"version": "2.0", "generator": "Annihila creature kit"}, "scene": 0, "meshes": [], "nodes": [], "materials": [{"name": name}]}
    top = []
    if rig is not None:
        for i, b in enumerate(rig.names):
            p = rig.parent[i]
            at = rig.head[i] - (rig.head[p] if p >= 0 else 0)
            doc["nodes"].append({"name": b, "translation": [float(x) for x in at]})
        for i in range(len(rig.names)):
            kids = [k for k in range(len(rig.names)) if rig.parent[k] == i]
            if kids:
                doc["nodes"][i]["children"] = kids
        top.append(0)
        inv = np.tile(np.eye(4), (len(rig.names), 1, 1))
        inv[:, 3, :3] = -rig.head  # column-major
        doc["skins"] = [{"joints": list(range(len(rig.names))), "skeleton": 0, "inverseBindMatrices": w.add(inv.astype("f4").reshape(-1, 16), "MAT4")}]
    for label, m in meshes.items():
        at = attributes(w, m)
        doc["meshes"].append({"name": label, "primitives": [{"attributes": at, "indices": w.add(m["f"].astype("u4").ravel(), "SCALAR", 34963), "material": 0}]})
        node = {"name": label, "mesh": len(doc["meshes"]) - 1}
        if "j" in m:
            node["skin"] = 0
        doc["nodes"].append(node)
        top.append(len(doc["nodes"]) - 1)
    if clips:
        doc["animations"] = []
        for label, (seconds, times, rot, pos) in clips.items():
            t = w.add(times.astype("f4"), "SCALAR", bounds=True)
            an = {"name": label, "samplers": [], "channels": []}
            rest = np.array([rig.head[i] - (rig.head[rig.parent[i]] if rig.parent[i] >= 0 else 0) for i in range(len(rig.names))])
            for b in range(len(rig.names)):
                for what, val, still in (("rotation", rot[:, b], np.array([0, 0, 0, 1.])), ("translation", pos[:, b] + rest[b], rest[b])):
                    if np.abs(val - still).max() < 1e-5:
                        continue
                    an["samplers"].append({"input": t, "output": w.add(val.astype("f4"), "VEC4" if what == "rotation" else "VEC3"), "interpolation": "LINEAR"})
                    an["channels"].append({"sampler": len(an["samplers"]) - 1, "target": {"node": b, "path": what}})
            if an["channels"]:
                doc["animations"].append(an)
    doc["scenes"] = [{"nodes": top}]
    doc["accessors"], doc["bufferViews"] = w.acc, w.views
    while len(w.blob) % 4:
        w.blob.append(0)
    doc["buffers"] = [{"byteLength": len(w.blob)}]
    head = json.dumps(doc, separators=(",", ":")).encode()
    head += b" " * (-len(head) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(head) + len(w.blob)))
        f.write(struct.pack("<I4s", len(head), b"JSON") + head)
        f.write(struct.pack("<I4s", len(w.blob), b"BIN\0") + bytes(w.blob))
