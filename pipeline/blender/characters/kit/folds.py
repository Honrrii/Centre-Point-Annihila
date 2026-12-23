"""Where cloth creases and why: bunched in the crook of an arm and behind a knee,
pulled from the armpit and the crotch, gathered into a belt, twisted down a sleeve.

One height, in metres, moves the points of a garment and tells the painter where
light and shade belong, so the two agree on every body.
"""
import numpy as np

from cloth import noise
from form import around
from texture_noise import ss

# how strongly each garment creases, in the arms, the trunk and the legs
CLOTH = {
    "shirt": (1.0, 1.0, 0), "shirt_rolled": (1.0, 1.0, 0), "robe_top": (1.2, 0.9, 0), "coat": (1.0, 0.7, 0), "vest": (0, 0.55, 0), "jerkin": (0, 0.35, 0),
    "trousers": (0, 0, 1.0), "breeches": (0, 0, 1.15), "boots": (0, 0, 0.45),
}

wave = lambda x: 1.6 * np.abs(np.sin(x * np.pi)) ** 0.85 - 1.0  # round crests, narrow valleys, one to each whole number


def height(P, fig, name):
    """For points (n, 3) on one body."""
    arms, trunk, legs = CLOTH[name]
    J, z = fig.J, fig.size
    seed = sum(map(ord, name)) % 97
    wob = lambda f, k: noise((P[None] / z).astype("f4"), f, seed + k)[0]
    out = np.zeros(len(P))
    w1, w2 = wob(9, 1), wob(5, 2)
    here = 0.35 + 0.65 * ss(-0.22, 0.18, wob(6, 3))  # no two sides crease alike
    if arms:
        for s in "lr":
            own = P[:, 0] * (1 if s == "l" else -1) > 0
            tu, au, _, du = around(P, J, "upperarm", s)
            tl, al, _, dl = around(P, J, "lowerarm", s)
            lu, ll = (np.linalg.norm(J[f"{b}_{s}"][0] - J[f"{a}_{s}"][0]) for a, b in (("upperarm", "lowerarm"), ("lowerarm", "hand")))
            low = tl > 0
            m, a = np.where(low, tl * ll, (tu - 1) * lu) / z, np.radians(np.where(low, al, au))
            on = own * (np.where(low, dl, du) < 0.13 * z) * ss(0.10, 0.34, tu)
            crook = 0.5 + 0.5 * np.cos(a - np.radians(100))  # the hollow side
            out += arms * on * 0.0062 * np.exp(-((m / 0.085) ** 2)) * (0.25 + 0.75 * crook) * wave(m / 0.050 + 0.45 * np.cos(a - 1.7) + 0.9 * w1)
            out += arms * on * 0.0042 * ss(0.03, 0.10, m) * ss(1.0, 0.75, tl) * wave(m / 0.080 + a / np.pi * 0.9 + 1.2 * w1)
            out += arms * on * 0.0040 * ss(-0.05, -0.12, m) * wave(a / np.pi * 2.0 + m / 0.13 + 1.1 * w2)
    if trunk:
        for s in "lr":
            k = 1 if s == "l" else -1
            c = J[f"upperarm_{s}"][0] - np.array([0.012 * k, 0.055, 0]) * z
            q = (P - c) / z * [k, 1, 1]
            r = np.hypot(q[:, 0], q[:, 1])
            a = np.arctan2(q[:, 1], -q[:, 0])
            fan = here * ss(0.02, 0.05, r) * ss(0.15, 0.05, r) * ss(0.03, -0.01, q[:, 0]) * ss(1.5, 1.0, a)
            out += trunk * 0.0050 * fan * wave(a * 1.6 + 1.8 * w2 + 2 * r)
        y = (P[:, 1] - (fig.waist[1] - 0.01 * z)) / z
        a = np.arctan2(P[:, 2] - fig.waist[2], P[:, 0])
        body = np.abs(P[:, 0]) < 0.17 * z
        out += trunk * body * here * 0.0046 * np.exp(-(((y - 0.035) / 0.055) ** 2)) * wave(a / np.pi * 7 + 3.2 * w2 + 5 * y)
        sag = P[:, 0] / z  # long folds that hang from one side to the other
        out += trunk * body * (1.25 - here) * 0.0040 * ss(0.03, 0.10, y) * ss(0.30, 0.18, y) * wave(y / 0.105 - 2.6 * sag * np.cos(a - 1.1) + 9 * sag**2 + 2.4 * w2)
    if legs:
        for s in "lr":
            own = P[:, 0] * (1 if s == "l" else -1) > 0
            tt, at, _, dt = around(P, J, "thigh", s)
            tc, ac, _, dc = around(P, J, "calf", s)
            lt, lc = (np.linalg.norm(J[f"{b}_{s}"][0] - J[f"{a}_{s}"][0]) for a, b in (("thigh", "calf"), ("calf", "foot")))
            low = tc > 0
            m, a = np.where(low, tc * lc, (tt - 1) * lt) / z, np.radians(np.where(low, ac, at))
            if name == "boots":
                q = (tc - 1) * lc / z
                out += legs * own * 0.0065 * np.exp(-(((q + 0.045) / 0.050) ** 2)) * wave(q / 0.034 + 0.35 * np.cos(a - 1.57) + 0.5 * w1)
                continue
            back = 0.5 - 0.5 * np.sin(a)
            some = 0.10 + 0.90 * ss(-0.12, 0.20, wob(7, 4))  # no crease goes all the way round
            out += legs * own * some * 0.0062 * np.exp(-((m / 0.095) ** 2)) * (0.30 + 0.70 * back) * wave(m / 0.070 + 0.7 * np.sin(a) + 0.5 * np.cos(a) + 1.1 * w1)
            out += legs * own * 0.0045 * ss(-0.06, -0.15, m) * ss(0.02, 0.10, tt) * wave(a / np.pi * 2.2 + m / 0.20 + 1.0 * w2)
            out += legs * own * some * 0.0036 * ss(0.05, 0.12, m) * wave(m / 0.115 + a / np.pi * 2.0 + 1.6 * w1)
        c = np.array([0, fig.crotch + 0.02 * z, 0.08 * z])
        q = (P - c) / z
        r, a = np.hypot(q[:, 0], q[:, 1]), np.arctan2(np.abs(q[:, 0]), -q[:, 1])
        out += legs * (name != "boots") * 0.0050 * ss(0.01, 0.05, r) * ss(0.17, 0.08, r) * ss(-0.02, 0.03, P[:, 2] / z) * wave(a * 2.2 + 0.7 * w2)
    return out * z


def light(b, fig, name):
    """What the painter needs per texel: how far a fold turns to the sky, -1 to 1,
    and whether the texel lies on a crest or in a valley."""
    on = b["cell"]
    P, n = b["pos"][on].astype("f8"), b["nr"][on].astype("f8")
    up = np.array([0.25, 1.0, 0.1]) - n * (n @ [0.25, 1.0, 0.1])[:, None]
    up /= np.linalg.norm(up, axis=1, keepdims=True) + 1e-6
    e = 0.004
    slope = (height(P - up * e, fig, name) - height(P + up * e, fig, name)) / (2 * e)
    out = np.zeros((*on.shape, 3), "f4")
    out[on] = np.stack([np.tanh(slope * 3.0), np.tanh(height(P, fig, name) * 260), seams(P, fig, name)], 1)
    return out


def seams(P, fig, name):
    """Metres to the nearest seam: round the shoulder, along the underarm and the side,
    down the outside and the inside of a leg."""
    arms, trunk, legs = CLOTH[name]
    J, z = fig.J, fig.size
    d = np.full(len(P), 9.0)
    for s in "lr":
        k = 1 if s == "l" else -1
        own = P[:, 0] * k > 0
        for bone in ("upperarm", "lowerarm") if arms else ("thigh", "calf") if legs and name != "boots" else ():
            t, a, _, r = around(P, J, bone, s)
            for at in (-150,) if arms else (0, 180):
                da = np.abs((a - at + 180) % 360 - 180)
                on = own & (r < 0.14 * z) & (t > (0.10 if bone == "upperarm" else 0)) & (t < 1.02) & (da < 60)
                d = np.where(on, np.minimum(d, np.radians(da) * r), d)
        if arms:
            t, _, _, r = around(P, J, "upperarm", s)
            d = np.where(own & (r < 0.14 * z), np.minimum(d, np.abs(t - 0.06) * np.linalg.norm(J[f"lowerarm_{s}"][0] - J[f"upperarm_{s}"][0])), d)
        if trunk:
            under = J[f"upperarm_{s}"][0]
            on = own & (P[:, 1] < under[1] - 0.08 * z) & (np.abs(P[:, 0]) > 0.08 * z) & (np.abs(P[:, 0]) < 0.2 * z)
            d = np.where(on, np.minimum(d, np.abs(P[:, 2] - fig.waist[2] + 0.01 * z)), d)
    return d
