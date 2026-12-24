"""Body builds: the figures that clothes are cut for.

A build is a set of MakeHuman (CC0) target weights plus a few shape rules, and
belongs to a skeleton family that decides which set of clips it moves with.
Heads are separate (see faces.py), so a build only answers for the neck down.
"""
import json

import numpy as np

import form

from heads import G, blend, joint, macro, ss, v
from mh import D

K = 0.0962  # decimetres of the base mesh -> metres


def body(sex="female", age="young", weight=0.0, muscle=0.0, **extra):
    """weight and muscle run from -1 to 1 around MakeHuman's average."""
    M = f"macrodetails/universal-{sex}-{age}-"
    d = macro(sex, age, ideal=0.8 if age == "young" else 0)
    w = ("max" if weight > 0 else "min", abs(weight))
    m = ("max" if muscle > 0 else "min", abs(muscle))
    d[M + "averagemuscle-averageweight"] = 1 - w[1] - m[1] + w[1] * m[1]
    d[M + f"averagemuscle-{w[0]}weight"] = w[1] * (1 - m[1])
    d[M + f"{m[0]}muscle-averageweight"] = m[1] * (1 - w[1])
    d[M + f"{m[0]}muscle-{w[0]}weight"] = w[1] * m[1]
    for k, a in extra.items():
        a, k = (a, k) if a >= 0 else (-a, k.replace("incr", "decr"))
        d[k.replace("__", "/").replace("_", "-")] = a
    return {k: a for k, a in d.items() if a}


SHORT = {"thigh": (0.76, 1.12), "calf": (0.68, 1.14), "upperarm": (0.86, 1.12), "lowerarm": (0.80, 1.16), "hand": (1.12, 1.16), "foot": (1.1, 1.2)}
PAW = {"thigh": (0.92, 1.12), "calf": (0.86, 0.95), "hand": (1.02, 1.12), "digitigrade": 1.0}
HOOF = {"thigh": (0.92, 1.12), "calf": (0.88, 0.92), "digitigrade": 0.75}
FROG = {"thigh": (0.96, 1.10), "calf": (0.90, 0.95), "hand": (1.24, 1.02), "digitigrade": 1.0, **{f"pinky_0{i}_{s}": (0.06, 0.25) for i in (1, 2, 3) for s in "lr"}}
# name: (weights, family, standing height in metres, head scale, bone rules)
# A bone rule is (length, girth); "belly" pushes the middle forward, in decimetres.
BUILDS = {
    # people of human proportion
    "woman": (body("female", weight=-0.1, muscle=0.15), "humanoid", 1.70, 1.10, {}),
    "woman_full": (body("female", weight=0.7, muscle=0.05), "humanoid", 1.67, 1.10, {"spine": (1, 1.10), "thigh": (1, 1.08), "upperarm": (1, 1.12), "belly": 0.30}),
    "man": (body("male", weight=-0.05, muscle=0.15, torso__torso_vshape_incr=0.3), "humanoid", 1.80, 1.06, {}),
    "man_broad": (body("male", weight=0.35, muscle=0.65), "humanoid", 1.86, 1.04, {"spine": (1, 1.08), "upperarm": (1, 1.12), "lowerarm": (1, 1.1)}),
    "man_stout": (body("male", weight=0.8, muscle=0.0), "humanoid", 1.76, 1.08, {"spine": (1, 1.14), "thigh": (0.96, 1.1), "upperarm": (1, 1.15), "belly": 0.75}),
    "elder": (body("male", "old", weight=-0.15, muscle=-0.1), "humanoid", 1.72, 1.08, {}),
    "elder_woman": (body("female", "old", weight=0.2), "humanoid", 1.58, 1.10, {"spine": (0.97, 1.08), "belly": 0.2}),
    "youth": (body("female", "child", weight=-0.1), "humanoid", 1.38, 1.06, {}),
    "slender": (body("female", weight=-0.45, muscle=0.1), "humanoid", 1.84, 1.05, {"thigh": (1.06, 0.97), "calf": (1.08, 0.97), "neck_01": (1.15, 0.95)}),
    "slender_man": (body("male", weight=-0.35, muscle=0.2), "humanoid", 1.90, 1.04, {"thigh": (1.05, 0.97), "calf": (1.07, 0.97), "neck_01": (1.1, 0.95)}),
    # short limbs on a big ribcage
    "dwarf": (body("male", weight=0.55, muscle=0.6), "compact", 1.36, 1.22, {**SHORT, "spine": (0.95, 1.22), "clavicle": (1.05, 1.1), "belly": 0.45}),
    "dwarf_woman": (body("female", weight=0.5, muscle=0.35), "compact", 1.28, 1.24, {**SHORT, "spine": (0.95, 1.16), "belly": 0.2}),
    "goblin": (body("male", "child", weight=-0.2, muscle=0.3), "compact", 1.14, 1.35, {"hand": (1.3, 1.25), "lowerarm": (1.05, 1.1), "foot": (1.2, 1.2), "thigh": (0.88, 1.05), "calf": (0.85, 1.05)}),
    # human to the hips, a serpent below them: the legs are only there to hang a skirt on
    "lamia": (body("female", weight=-0.12, muscle=0.40), "serpent", 1.80, 1.08, {"spine_01": (1.05, 0.97), "clavicle": (1.02, 1.0)}),
    "lamia_man": (body("male", weight=0.12, muscle=0.65, torso__torso_vshape_incr=0.4), "serpent", 1.92, 1.04, {"spine_01": (1.04, 0.98), "clavicle": (1.03, 1.05), "upperarm": (1, 1.06)}),
    # beastfolk
    "lithe": (body("female", weight=-0.2, muscle=0.25), "paw", 1.72, 1.0, {**PAW, "clavicle": (0.90, 1.0), "spine_01": (1.02, 0.92), "spine_03": (1, 1.10)}),
    "lean": (body("male", weight=-0.05, muscle=0.3), "paw", 1.84, 1.0, {**PAW, "clavicle": (0.92, 1.05), "spine_01": (1.02, 0.86), "spine_03": (1, 1.20), "neck_01": (1, 1.25)}),
    "sleek": (body("male", weight=0.45, muscle=0.1), "compact", 1.52, 1.0, {**SHORT, "clavicle": (0.92, 1.0), "spine": (1.10, 1.12), "neck_01": (1.1, 1.5), "belly": 0.35}),
    "graceful": (body("female", weight=-0.3, muscle=0.15), "hoof", 1.76, 1.0, {**HOOF, "neck_01": (1.25, 1.05), "spine_01": (1.05, 0.90), "spine_03": (1, 1.10), "thigh": (0.92, 1.18)}),
    "ox": (body("male", weight=0.6, muscle=0.85), "hoof", 2.02, 1.0, {**HOOF, "spine": (1, 1.18), "spine_03": (1, 1.34), "clavicle": (0.98, 1.10), "upperarm": (1, 1.16), "lowerarm": (1, 1.25), "hand": (1.1, 1.25), "neck_01": (1.1, 1.6), "belly": 0.5}),
    "bear": (body("male", weight=0.95, muscle=0.6), "large", 2.10, 1.0, {"spine": (1.04, 1.36), "spine_03": (1.04, 1.36), "clavicle": (1.0, 1.18), "upperarm": (1, 1.30), "lowerarm": (0.98, 1.42), "hand": (1.15, 1.4), "thigh": (0.82, 1.35), "calf": (0.80, 1.4), "foot": (1.1, 1.45), "neck_01": (1.25, 1.8), "belly": 0.95}),
    "plumed": (body("female", weight=0.25), "humanoid", 1.60, 1.0, {"spine": (1, 1.12), "neck_01": (0.85, 1.5), "belly": 0.25}),
    "scaled": (body("male", weight=0.1, muscle=0.5), "paw", 1.96, 1.0, {**PAW, "clavicle": (0.98, 1.1), "spine": (1, 1.02), "spine_01": (1, 0.94), "spine_03": (1, 1.18), "neck_01": (1.05, 1.35)}),
    "finned": (body("male", weight=0.5), "compact", 1.62, 1.0, {**SHORT, "thigh": (0.85, 1.1), "calf": (0.8, 1.1), "hand": (1.25, 1.1), "neck_01": (0.8, 1.6), "belly": 0.6}),
    # bodies of the wider world: soles flat and a tail to lean on; long thighs folded like a frog's, and four fingers
    "shingled": (body("female", weight=-0.05, muscle=0.40), "humanoid", 1.74, 1.0, {"neck_01": (1.10, 1.25), "lowerarm": (1.02, 1.18), "hand": (1.10, 1.18), "thigh": (0.96, 1.08), "calf": (0.94, 1.18), "foot": (1.0, 1.1)}),
    "shingled_man": (body("male", weight=0.35, muscle=0.75), "humanoid", 1.92, 1.0, {"spine": (1, 1.10), "spine_03": (1, 1.16), "clavicle": (1.03, 1.10), "upperarm": (1, 1.15), "lowerarm": (1.03, 1.30), "hand": (1.15, 1.28), "thigh": (0.92, 1.12), "calf": (0.90, 1.24), "neck_01": (1.08, 1.45)}),
    "leaper": (body("female", weight=-0.35, muscle=0.30), "paw", 1.66, 1.0, {**FROG, "neck_01": (0.95, 1.45), "spine_01": (1.0, 0.92)}),
    "leaper_man": (body("male", weight=0.45, muscle=0.65), "paw", 1.64, 1.0, {**FROG, "spine": (0.98, 1.16), "upperarm": (0.98, 1.18), "lowerarm": (1.05, 1.20), "calf": (0.88, 1.10), "neck_01": (0.80, 1.85), "belly": 0.40}),
    "capped": (body("female", "child", weight=0.5), "compact", 1.02, 1.0, {**SHORT, "spine": (0.9, 1.25), "neck_01": (0.7, 1.6), "belly": 0.35}),
    "built": (body("male", weight=0.6, muscle=1.0), "large", 2.55, 1.0, {"spine": (1, 1.4), "clavicle": (1.05, 1.15), "upperarm": (1.02, 1.36), "lowerarm": (1.1, 1.65), "hand": (1.35, 1.6), "thigh": (0.85, 1.4), "calf": (0.85, 1.6), "foot": (1.1, 1.5), "neck_01": (0.6, 1.4)}),
}

# How far muscle and bone show: 0 is smooth, 1 a working body.
MUSCLE = {
    "woman": 0.8, "woman_full": 0.4, "man": 1.1, "man_broad": 1.5, "man_stout": 0.6, "elder": 0.75, "elder_woman": 0.35, "youth": 0.25, "lamia": 0.9, "lamia_man": 1.4, "slender": 0.65, "slender_man": 0.9,
    "dwarf": 1.5, "dwarf_woman": 0.9, "goblin": 1.2, "lithe": 0.9, "lean": 1.3, "sleek": 0.6, "graceful": 0.8, "ox": 1.6, "bear": 1.2, "plumed": 0.3, "scaled": 1.6, "finned": 0.8, "capped": 0.0, "built": 0.3, "shingled": 0.9, "shingled_man": 1.5, "leaper": 0.9, "leaper_man": 1.3,
}

RIG = json.load(open(D + "rigs/standard/rig.game_engine.json"))
RIG = RIG.get("bones", RIG)
WEIGHTS = json.load(open(D + "rigs/standard/weights.game_engine.json"))["weights"]


CHAIN = [b for b in RIG if b != "Root"]
CHAIN.sort(key=lambda b: 0 if b == "pelvis" else 1)
_done = ["Root"]
ORDER = []
while len(ORDER) < len(CHAIN):
    ORDER += [b for b in CHAIN if b not in ORDER and RIG[b]["parent"] in _done]
    _done = ["Root"] + ORDER


def skin_table():
    """Weight of every base-mesh vertex on every bone; helpers borrow from the body."""
    from scipy.spatial import cKDTree

    W = np.zeros((len(v), len(ORDER)), "f4")
    for i, b in enumerate(ORDER):
        if WEIGHTS.get(b):
            a = np.array(WEIGHTS[b])
            W[a[:, 0].astype(int), i] = a[:, 1]
    skin = np.unique(np.concatenate([np.array(q) for q in G["body"]]))
    rest = np.setdiff1d(np.arange(len(v)), skin)
    d, i = cKDTree(v[skin]).query(v[rest], k=6)
    k = 1 / (d + 0.02) ** 2
    W[rest] = np.einsum("ij,ijk->ik", k / k.sum(1, keepdims=True), W[skin][i])
    return W / np.maximum(W.sum(1, keepdims=True), 1e-6)


SKIN = skin_table()


def rot_x(a):
    c, s = np.cos(a), np.sin(a)
    return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])


def reshape(U, J, rules):
    """Change bone lengths, girths and the stance of the legs through the skin
    weights, so flesh, clothes and joints all follow."""
    raised = rules.get("digitigrade", 0.0)
    at, turn, out = {}, {}, np.zeros_like(U)
    new = {}
    for i, b in enumerate(ORDER):
        p = RIG[b]["parent"]
        h, t = J[b]
        base = b[:-2] if b[-2:] in ("_l", "_r") else b
        base = "spine" if base.startswith("spine") else "hand" if base.split("_")[0] in ("thumb", "index", "middle", "ring", "pinky") else "foot" if base == "ball" else base
        length, girth = rules.get(b, rules.get(base, (1, 1)))
        at[b] = h.copy() if p == "Root" else at[p][0] + at[p][1] @ (h - J[p][0])
        ax = (t - h) / np.linalg.norm(t - h)
        S = np.eye(3) * girth + np.outer(ax, ax) * (length - girth)
        R = turn.get(p, np.eye(3))
        if raised:  # up on the toes: knee forward, heel high, toes flat
            a = {"thigh": -0.42, "calf": 0.98, "foot": -0.56 + 0.80, "ball": -0.80}.get(b[:-2], 0.0)
            R = R @ rot_x(a * raised)
            if b[:-2] == "foot":
                S = S @ (np.eye(3) + np.outer(ax, ax) * 0.55 * raised)
        turn[b] = R
        at[b] = (at[b], R @ S)
        out += SKIN[:, i : i + 1] * ((U - h) @ (R @ S).T + at[b][0])
        new[b] = (at[b][0], at[b][0] + R @ S @ (t - h))
    belly = rules.get("belly", 0)
    if belly:
        c = (new["spine_01"][0] + new["spine_02"][0]) / 2
        q = (out - c) / [1.35, 1.25, 1.0]
        w = np.exp(-(q[:, 0] ** 2) - (q[:, 1] + 0.1) ** 2) * ss(-0.1, 0.9, q[:, 2])
        out[:, 2] += belly * w * (SKIN[:, [ORDER.index(b) for b in ("pelvis", "spine_01", "spine_02", "spine_03")]].sum(1))
    return out, new


def shape(name):
    """Vertices of a build in metres, feet on the ground, and its joint heads/tails."""
    w, family, height, head, rules = BUILDS[name]
    U = v + blend(w)
    J = {b: (joint(U, RIG[b]["head"]["cube_name"][6:]), joint(U, RIG[b]["tail"]["cube_name"][6:])) for b in ORDER}
    U, J = reshape(U, J, rules)
    skin = np.unique(np.concatenate([np.array(q) for q in G["body"]]))
    lo = U[skin][:, 1].min()
    k = height / (U[skin][:, 1].max() - lo)
    move = lambda P: (P - [0, lo, 0]) * k
    U, J = move(U), {b: (move(a), move(t)) for b, (a, t) in J.items()}
    cut = MUSCLE.get(name, 0.8)
    return form.sharpen(form.flex(U, J, SKIN, ORDER, cut), 0.25 + 0.45 * cut), J
