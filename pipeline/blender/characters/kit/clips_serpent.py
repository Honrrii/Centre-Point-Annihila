"""What a lamia does instead of stepping, sitting and kneeling.

Everything above the hips is shared with the other peoples, and the serpent's
body itself is laid out by the game (character/serpent.gd). So a clip here only
says how high the hips are carried and what the trunk and arms do.
"""
import numpy as np

import clips as C
from clips import SIDE, Pose, R3, cos, pi, rad, sin, smooth

# Clips that go down to a seat or the ground: how far the hips sink instead, against
# the length of a leg. She rests on her own coils and needs no chair.
SINK = {"sit": 0.40, "sit_talk": 0.40, "eat": 0.38, "doze": 0.42, "sew": 0.40, "sit_ground": 0.52, "pet": 0.50, "play_ground": 0.52, "wash": 0.36}


def clips(rig, all_):
    g = rig
    P = lambda: Pose(g)

    def glide(lean, drop, out, back, flex, swing, sway):
        """Carried level: the arms trail and balance, the chest answers the hips."""

        def fn(t):
            o = P()
            a, b = sin(2 * pi * t), cos(2 * pi * t)
            o.loc = np.array([0, 0, -drop + 0.006 * sin(4 * pi * t)]) * g.r
            o.turn("pelvis", lean * 0.45, sway * a, sway * 0.8 * b)
            o.turn("spine_01", lean * 0.25, -sway * 0.5 * a, -sway * 0.5 * b)
            o.turn("spine_02", lean * 0.20, -sway * 0.6 * a, -sway * 0.5 * b)
            o.turn("spine_03", lean * 0.10, -sway * 0.3 * a, -sway * 0.4 * b)
            o.turn("neck_01", -lean * 0.45, 0, 0).turn("head", -lean * 0.50, sway * 0.4 * a, sway * 0.2 * b)
            for s in "lr":
                w = sin(2 * pi * t + (0 if s == "l" else pi) + 0.6)
                o.arm(s, 30, swing=-back + swing * w, out=out + 2.5 * w, flex=flex + 0.5 * swing * w, tuck=5, curl=20 + 0.3 * lean, twist=0.2 * back)
                o.rot("clavicle_" + s, R3("Z", rad(SIDE[s] * 0.12 * back - SIDE[s] * 1.5 * w)))
            return o

        return fn

    def rest(t, low, look=6.0, bow=0.0):
        """Settled on the coils, hands folded where the lap would be."""
        o = P()
        sl, br = sin(2 * pi * t), sin(4 * pi * t)
        o.loc = np.array([0, 0.02, -low]) * g.r
        o.turn("pelvis", -3, 1.2 * sl, 2).spine(6 + bow, -1.0 * sl, -2)
        o.turn("spine_02", -0.8 * br).turn("spine_03", -1.0 * br)
        o.look(-2 + 0.6 * br, 1.2 * sl, look * sin(2 * pi * t - 0.5))
        o.hand("l", o.at(0.08, 0.40, -0.80) + o.loc, (-0.80, -0.30, -0.45), (0, 0.6, -0.75), curl=28)
        return o.hand("r", o.at(-0.10, 0.44, -0.76) + o.loc, (0.80, -0.30, -0.45), (0, 0.6, -0.75), curl=30)

    def sit_talk(t):
        o = rest(t, SINK["sit_talk"], 9)
        a, b = sin(2 * pi * t), sin(4 * pi * t)
        return o.hand("r", o.head("upperarm_r") + np.array([-0.08 + 0.1 * a, -0.55, -0.45 + 0.14 * b]) * g.arm, (0.2, -0.9, 0.35), (0.4, 0, 0.9), curl=18)

    def doze(t):
        k = smooth(min(t / 0.8, 1)) * (1 - smooth(max(0, (t - 0.84) / 0.16)))
        return rest(t, SINK["doze"], 1, 10 * k).look(26 * k, 5 * k, 0)

    def lowered(fn, low):
        def f(t):
            o = fn(t)
            down = -o.loc[2]
            if down > low * g.r:
                o.loc = o.loc * [1, 1, low * g.r / down]
            return o

        return f

    out = dict(all_)
    for n, low in SINK.items():
        f, loops, fn = out[n]
        out[n] = (f, loops, lowered(fn, low))
    walk = glide(4, 0.015, 7, 5, 16, 7, 2.2)
    out.update(
        walk=(48, True, walk),
        run=(40, True, glide(13, 0.055, 15, 24, 28, 9, 3.4)),
        sprint=(36, True, glide(24, 0.13, 22, 46, 34, 9, 4.0)),
        sit=(120, True, lambda t: rest(t, SINK["sit"])),
        sit_ground=(120, True, lambda t: rest(t, SINK["sit_ground"], 9)),
        sit_talk=(120, True, sit_talk),
        doze=(180, True, doze),
    )
    out["carry_walk"] = (48, True, all_["carry"][2])
    return out
