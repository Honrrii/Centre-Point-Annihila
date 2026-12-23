"""What townspeople do with their day besides standing: work, rest and company.

Same rules and axes as clips.py. Everything here loops, so a routine can keep
a person at it for as long as it likes. Points come from `near`, which follows
the chest, in arm lengths: (to the figure's left, forward, up).
"""
import numpy as np

from clips import R3, SIDE, Pose, axrot, cos, minrot, pi, rad, sin, smooth, unit

V = lambda *a: np.array(a, float)


def track(t, *keys):
    """Ease between (time, value) keys round the loop."""
    ts = [k[0] for k in keys]
    i = max((i for i, a in enumerate(ts) if a <= t), default=len(ts) - 1)
    a, b = keys[i], keys[(i + 1) % len(keys)]
    span = (b[0] - a[0]) % 1.0 or 1.0
    k = smooth(min(((t - a[0]) % 1.0) / span, 1.0))
    return np.asarray(a[1], float) * (1 - k) + np.asarray(b[1], float) * k


def clips(g, breathe, seated):
    P = lambda: Pose(g)
    ah, r = g.ankle[2], g.r
    calf = g.leg - g.thigh
    wave = lambda t, n=1, ph=0.0: sin(2 * pi * n * t + ph)

    def near(o, side, forward, up):
        return o.at(side, forward, up) + o.head("spine_03") - g.H["spine_03"]

    def limb(o, s, ankle, hint, pitch=0.0, toe=0.0, yaw=0.0):
        """A leg whose knee goes where `hint` says; for the ground and the air."""
        a, b, c = "thigh_" + s, "calf_" + s, "foot_" + s
        o.W[a], o.W[b] = o._two_bones(a, b, c, V(*ankle), V(*hint))
        o.W[c] = R3("Z", yaw) @ R3("X", pitch)
        o.W["ball_" + s] = o.W[c] @ R3("X", toe)
        return o

    def rest(o, s, t=0.0, **k):
        k = dict(dict(swing=-5, flex=4, curl=26), **k)
        return o.arm(s, 29, **k)

    def kneel(o, lean=10, down="r"):
        """One knee on the ground, the other foot flat."""
        o.loc = V(0, 0, 0.055 * r + g.thigh * 0.97 - g.H["thigh_l"][2])
        o.turn("pelvis", 4).spine(lean)
        up = "l" if down == "r" else "r"
        o.leg(up, [SIDE[up] * g.hip * 1.35, g.ankle[1] - g.thigh * 0.90, ah], yaw=SIDE[up] * rad(8), knee_out=0.25)
        return limb(o, down, [SIDE[down] * g.hip * 1.2, g.H["thigh_l"][1] + calf * 0.93, 0.095 * r], [SIDE[down] * 0.1, -1, -0.3], 1.15, -0.75)

    def squat(o, lean=34):
        o.loc = V(0, 0.10 * r, 0.30 * g.leg + ah - g.H["thigh_l"][2])
        o.turn("pelvis", 14).spine(lean)
        for s in "lr":
            o.leg(s, [SIDE[s] * g.hip * 1.6, g.ankle[1], ah], yaw=SIDE[s] * rad(20), knee_out=0.55)
        return o

    def ground(o, lean=6):
        """Cross-legged on the ground."""
        o.loc = V(0, 0, 0.115 * r - g.H["pelvis"][2])
        o.turn("pelvis", -8 + lean * 0.3).spine(8 + lean)
        for s in "lr":
            y = g.H["thigh_l"][1] - (0.40 if s == "l" else 0.30) * r
            limb(o, s, [-SIDE[s] * 0.13 * r, y, 0.075 * r], [SIDE[s], -0.25, 0.30], 0.9, yaw=SIDE[s] * rad(50))
        return o

    # ------------------------------------------------------------------ rest

    def lean(t):
        """Arms folded, one hip out, watching the street go by."""
        o = P()
        o.turn("pelvis", -2, 3.0 + 0.5 * wave(t), 5).turn("spine_01", -2, -2.5).turn("spine_02", -2)
        breathe(o, t, 2, 10).stand(0.018, sway=0.030)
        o.hand("r", near(o, 0.16, 0.44, -0.40), (0.95, 0.05, 0.22), (-0.1, 0.9, 0.1), (0.9, 0.1, -0.7), curl=30)
        return o.hand("l", near(o, -0.13, 0.36, -0.46), (-0.95, 0.10, 0.12), (0.1, 0.9, 0.1), (0.9, 0.1, -0.7), curl=36)

    def look_out(t):
        """A hand against the light, searching the distance from side to side."""
        o = P()
        a = float(track(t, (0.0, -1), (0.30, -1), (0.50, 1), (0.85, 1)))
        o.turn("pelvis", 2, 0, 5 * a).spine(5, 0, 9 * a).look(-3, 0, 15 * a).stand(0.014, 1.1, lead=0.06).sway_tail(t)
        o.loc = o.loc + V(0.012 * a * r, 0, 0.003 * wave(t, 3))
        brow = o.head("head") + o.world("head") @ V(-0.105, -0.175, 0.125) * r
        o.hand("r", brow, (0.92, -0.35, 0.10), (0.1, -0.25, -0.95), (0.95, -0.25, -0.2), curl=6)
        return o.hand("l", near(o, 0.34, 0.02, -0.72), (-0.45, -0.7, -0.5), (-0.7, 0.4, 0.2), (0.9, 0.7, 0), curl=30)

    def stretch(t):
        """Reach for the sky, lean back, shake it loose."""
        o = P()
        k = float(track(t, (0.0, 0), (0.12, 0), (0.38, 1), (0.60, 1), (0.82, 0)))
        side = 7 * k * wave(t, 1, -1.2)
        o.turn("pelvis", 3 * k, 1.5).spine(-15 * k, side, 0).look(-14 * k, side * 0.4, 6 * (1 - k) * wave(t))
        breathe(o, t, 2, 1).stand(0.012 - 0.008 * k, sway=0.012)
        for s in "lr":
            sg = SIDE[s]
            low = V(sg * 0.40, 0.16, -0.86)
            mid = V(sg * (0.62 + 0.25 * sin(pi * k)), 0.35, -0.1)
            high = V(sg * 0.13, 0.02, 0.98)
            p = low * (1 - k) ** 2 + mid * 2 * k * (1 - k) + high * k * k
            o.hand(s, o.at(*p), V(-sg * 0.5 * k, -0.35 * (1 - k), -1 + 2 * k + 0.02), (-sg * (1 - k), 0.0, k + 0.05), (0.9, 0.2, 0.1), curl=24 - 8 * k)
        return o

    def drink(t):
        """A mug, a sip, a think about it."""
        o = P()
        k = float(track(t, (0.0, 0), (0.30, 0), (0.42, 1), (0.58, 1), (0.70, 0)))
        o.turn("pelvis", y=-1.5, z=-4).turn("spine_01", y=1.2)
        breathe(o, t, 2, 9 * (1 - k)).look(-10 * k, 0, 0).stand(0.013, sway=-0.018)
        mouth = o.head("head") + o.world("head") @ V(-0.115, -0.235, -0.035) * r
        low = near(o, -0.22, 0.50, -0.50)
        o.hand("r", low * (1 - k) + mouth * k, (0.72, -0.68, 0.05 + 0.25 * k), (0.68, 0.70, 0.02), (0.9, 0.1, -0.7 + 0.3 * k), curl=58, thumb=0.7)
        return rest(o, "l", flex=6)

    def laugh(t):
        o = P()
        k = float(track(t, (0.0, 0.25), (0.15, 1), (0.6, 1), (0.85, 0.25)))
        q = wave(t, 12) * k
        o.turn("pelvis", 5 * k).spine(-9 * k + 1.6 * q + 5 * (1 - k), 0, 5 * wave(t)).look(-13 * k + 1.5 * q, 0, 5 * wave(t))
        o.loc = V(0, 0.01, 0.004 * q) * r
        o.stand(0.016, 1.1).sway_tail(t, 1.6)
        o.hand("r", near(o, 0.02, 0.40, -0.60 + 0.01 * q), (0.95, 0, 0.1), (0, 1, 0), (0.9, 0.1, -0.5), curl=22)
        p = near(o, 0.36, 0.30 + 0.15 * k, -0.62 + 0.05 * q)
        return o.hand("l", p, (0.1, -0.9, 0.1 + 0.3 * k), (-0.6, 0, 0.7), curl=20)

    def argue(t):
        """A finger counting off the reasons on the other palm."""
        o = P()
        beat = abs(wave(t, 4)) ** 0.7
        a = wave(t)
        o.turn("pelvis", 2, 0, 3 * a).spine(6 + 2 * beat, 0, 6 * a).look(2 - 3 * beat, 3 * a, -4 * a).stand(0.018, 1.15, lead=0.07).sway_tail(t, 1.8)
        o.hand("l", near(o, 0.10, 0.55, -0.50), (-0.55, -0.8, 0.1), (-0.1, 0, 1), curl=12)
        up = float(track(t, (0.0, 0), (0.55, 0), (0.68, 1), (0.88, 1)))
        p = V(-0.05, 0.62, -0.42 + 0.13 * beat) * (1 - up) + V(-0.34, 0.60, -0.16 + 0.05 * beat) * up
        o.hand("r", near(o, *p), (0.45 - 0.5 * up, -0.75, -0.35 + 0.8 * up), (0.5, 0.2, -0.6), curl=62, thumb=0.6)
        for i, c in (("1", 6), ("2", 8), ("3", 6)):
            b = f"index_0{i}_r"
            o.L[b] = axrot(np.cross(g.T[b] - g.H[b], g.palm["r"]), rad(c))
        return o

    def point(t):
        """Showing the way: out goes the arm, and again, a little further."""
        o = P()
        k = float(track(t, (0.0, 0), (0.18, 1), (0.42, 1), (0.52, 0.72), (0.62, 1.06), (0.82, 1), (0.96, 0)))
        o.turn("pelvis", 1, 0, -5 * k).spine(3, 0, -9 * k).look(0, 0, -14 * k + 26 * max(0, wave(t, 1, -pi * 0.55)) ** 6).stand(0.014, 1.1, lead=0.05).sway_tail(t)
        low, out = V(-0.34, 0.30, -0.70), V(-0.86, 0.72, 0.02)
        o.hand("r", o.at(*(low * (1 - k) + out * k)), V(-0.62, -0.75, 0.05), (0.5, -0.2, -0.8), (0.8, 0.3, -0.7), curl=22 + 40 * min(k, 1), thumb=0.6)
        for i in "123":
            b = f"index_0{i}_r"
            o.L[b] = axrot(np.cross(g.T[b] - g.H[b], g.palm["r"]), rad(16 - 12 * min(k, 1)))
        return rest(o, "l", flex=5)

    def clap(t):
        o = P()
        n = 8
        k = abs(cos(pi * n * t))
        o.turn("pelvis", y=2 * wave(t)).spine(3, 0, 3 * wave(t)).look(-3 + 2 * k, 2 * wave(t, 2), 0)
        o.stand(0.018 + 0.006 * wave(t, n / 2), sway=0.012 * wave(t)).sway_tail(t, 2)
        for s in "lr":
            sg = SIDE[s]
            o.hand(s, near(o, sg * (0.045 + 0.20 * (1 - k)), 0.54, -0.33 + 0.03 * sg), (-sg * 0.18, -0.75, 0.65), (-sg, 0.0, -0.1 * sg), curl=10)
        return o

    def dance(t):
        """Step, hop and turn of the shoulders, arms high then wide."""
        o = P()
        a, hop = wave(t, 2), abs(wave(t, 4))
        up = 0.5 + 0.5 * wave(t, 1, -0.6)
        o.turn("pelvis", 0, 5 * a, 11 * a).spine(-3, -7 * a, -13 * a).look(-4, 3 * a, 8 * a)
        o.loc = V(0.055 * a, 0, -0.045 + 0.050 * hop) * r
        for s in "lr":
            sg = SIDE[s]
            lift = max(0, -sg * a) ** 0.8
            o.leg(s, [sg * g.hip * (1.35 + 0.35 * lift), g.ankle[1] - 0.16 * lift * r, ah + 0.16 * lift * r + 0.012 * hop * r], 0.35 * lift, yaw=sg * rad(16), knee_out=0.4)
            p = V(sg * (0.62 + 0.10 * a * sg), 0.30, 0.42 + 0.12 * sg * a) * up + V(sg * 0.66, 0.34, -0.34 + 0.12 * sg * a) * (1 - up)
            o.hand(s, near(o, *p), (sg * 0.35, -0.35, 0.8 * up + 0.2), (-sg * 0.6, -0.6, 0.3 - 0.5 * up), (0.9, 0.3, -0.5), curl=16)
        return o.sway_tail(t * 2 % 1.0, 2.4)

    def play_music(t):
        """A lute held across the body: strum, and the left hand wanders the neck."""
        o = P()
        st = wave(t, 8)
        slide = float(track(t, (0.0, 0), (0.25, 1), (0.5, 0.3), (0.75, 0.8)))
        o.turn("pelvis", 0, 2 * wave(t, 2), 4).spine(4, 1.5 * wave(t, 2), 3 * wave(t)).look(7, 3 * wave(t, 2), 9 + 5 * wave(t))
        o.stand(0.018 + 0.006 * wave(t, 4), 1.1, sway=0.014 * wave(t, 2)).sway_tail(t, 1.6)
        o.hand("l", near(o, 0.60 - 0.09 * slide, 0.52, -0.16 - 0.03 * slide), (-0.35, -0.30, 0.85), (-0.55, 0.75, 0.1), (0.7, 0.1, -1), curl=46 + 8 * wave(t, 4), thumb=0.5)
        return o.hand("r", near(o, -0.13, 0.52 + 0.01 * st, -0.50 + 0.035 * st), (0.75, -0.35, -0.55 + 0.25 * st), (0, 0.95, 0.1), (1, 0.1, -0.2), curl=34)

    def sit_ground(t):
        o = ground(P())
        breathe(o, t, 2, 12).look(2, 0, 0)
        for s in "lr":
            k = o.head("calf_" + s)
            o.hand(s, k + V(-SIDE[s] * 0.03, 0.03, 0.075) * r, (SIDE[s] * 0.15, -0.95, -0.2), (0, 0, -1), curl=24)
        return o

    def doze(t):
        """Nodding off on a seat: down, further down, caught, and down again."""
        o = seated(P(), t, 4)
        d = float(track(t, (0.0, 0.55), (0.62, 1), (0.68, 0.15), (0.80, 0.3)))
        breathe(o, t, 2, 0).turn("spine_03", 7 * d).look(30 * d, 7 * d, 0)
        top = o.head("calf_l")[2] + 0.10 * g.r
        o.hand("l", V(0.06 * r, o.head("calf_l")[1] + 0.30 * r, top), (-0.8, -0.5, 0), (0, 0, -1), curl=30)
        return o.hand("r", V(-0.06 * r, o.head("calf_l")[1] + 0.27 * r, top + 0.035 * r), (0.8, -0.5, 0), (0, 0, -1), curl=30)

    # ------------------------------------------------------------------ work

    def chop(t):
        """An axe: up over the shoulder, down hard, work it free."""
        o = P()
        up = float(track(t, (0.0, 0), (0.12, 0.08), (0.48, 1), (0.56, 1))) if t < 0.56 else max(0.0, 1 - ((t - 0.56) / 0.12) ** 2)
        hit = max(0, 1 - abs(t - 0.70) / 0.06)
        o.turn("pelvis", 13 - 11 * up).spine(33 - 44 * up, 0, -5 * up).look(4 + 8 * up, 0, 0)
        o.loc = V(0, 0.05 - 0.03 * up, -0.012 * hit) * r
        o.stand(0.11 - 0.075 * up, 1.5, lead=0.10).sway_tail(t, 0.6)
        far = track(up, (0.0, (-0.02, 0.80, -1.02)), (0.5, (-0.12, 0.92, 0.10)), (1.0, (-0.10, 0.22, 0.56)), (1.0001, (0, 0, 0))) if up < 1 else V(-0.10, 0.22, 0.56)
        butt = V(0.06, 0.52, -0.92) * (1 - up) + V(0.10, 0.42, 0.24) * up + V(0, 0.16, 0) * sin(pi * up)
        d = unit(V(0, -1 + 1.3 * up, -0.2 + 1.0 * up))
        o.hand("l", o.at(*butt), V(-0.75, -0.5, 0.2), V(-0.2, 0.4, -0.8), (0.8, 0.2, -0.6), curl=72, thumb=0.6)
        return o.hand("r", o.at(*far), V(0.75, d[1] * 0.5, 0.2), V(0.2, 0.4, -0.8 + 0.6 * up), (0.9, 0.3, -0.5), curl=72, thumb=0.6)

    def stack(t):
        """Lift from low on the right, set down on the left at chest height."""
        o = P()
        b = track(t, (0.0, (-0.42, 0.62, -1.22, 1)), (0.10, (-0.42, 0.62, -1.24, 1)), (0.34, (-0.10, 0.55, -0.56, 0)), (0.56, (0.42, 0.66, -0.52, 0)), (0.66, (0.42, 0.66, -0.56, 0)), (0.84, (0.0, 0.52, -0.80, 0.35)))
        low = b[3]
        o.turn("pelvis", 5 + 24 * low, 0, 34 * b[0]).spine(6 + 34 * low, 0, 36 * b[0]).look(4 - 8 * low, 0, 12 * b[0])
        o.loc = V(0.05 * b[0], 0.10 * low, 0) * r
        o.stand(0.03 + 0.13 * low, 1.5, lead=0.05).sway_tail(t, 0.8)
        for s in "lr":
            sg = SIDE[s]
            o.hand(s, o.at(b[0] + sg * 0.24, b[1], b[2]), (-sg * 0.45, -0.85, 0.0), (-sg * 0.75, 0, 0.6), curl=28)
        return o

    def knead(t):
        """Lean in with straight arms, fold, turn."""
        o = P()
        k = 0.5 + 0.5 * wave(t, 2)
        a = wave(t)
        o.turn("pelvis", 7 + 4 * k).spine(16 + 9 * k, 0, 4 * a).look(12, 0, 0).stand(0.025 + 0.012 * k, 1.1, lead=0.09).sway_tail(t, 0.8)
        for s in "lr":
            sg = SIDE[s]
            q = 0.5 + 0.5 * wave(t, 2, 0.5 * sg)
            o.hand(s, o.at(sg * 0.11 + 0.03 * a, 0.52 + 0.20 * q, -0.70 - 0.05 * q + 0.05 * (1 - q)), (-sg * 0.35, -0.85, -0.25 + 0.5 * q), (-sg * 0.1, -0.2, -1), curl=36 - 22 * q)
        return o

    def stir(t):
        o = P()
        w = 2 * pi * 3 * t
        taste = float(track(t, (0.0, 0), (0.70, 0), (0.78, 1), (0.88, 1), (0.97, 0)))
        o.turn("pelvis", 5).spine(13 - 8 * taste, 0, 4 * sin(w) * (1 - taste)).look(14 - 10 * taste, 0, 0).stand(0.02, 1.1, lead=0.06).sway_tail(t, 0.8)
        pot = near(o, -0.06 + 0.10 * cos(w), 0.66 + 0.09 * sin(w), -0.50)
        mouth = o.head("head") + o.world("head") @ V(-0.10, -0.33, -0.05) * r
        o.hand("r", pot * (1 - taste) + mouth * taste, (0.75, -0.6, 0.0), (0.55, 0.65, -0.2 - 0.3 * taste), (0.9, 0.2, -0.3), curl=66, thumb=0.6)
        return o.hand("l", near(o, 0.24, 0.52, -0.66), (-0.5, -0.85, 0), (-0.6, 0, 0.6), curl=34)

    def wash(t):
        """Scrubbing cloth against a board, low in front."""
        o = P()
        k = wave(t, 4)
        o.turn("pelvis", 13).spine(27 + 3 * k).look(5, 0, 7 * wave(t))
        o.loc = V(0, 0.06, 0) * r
        o.stand(0.075, 1.35, lead=0.07).sway_tail(t, 0.8)
        for s in "lr":
            sg = SIDE[s]
            q = k * sg
            o.hand(s, o.at(sg * 0.09, 0.62 + 0.09 * q, -0.98 - 0.07 * q), (-sg * 0.30, -0.80, -0.50), (0, -0.4, -0.9), curl=48)
        return o

    def water_plants(t):
        o = P()
        a = wave(t)
        tip = float(track(t, (0.0, 1), (0.70, 1), (0.80, 0), (0.92, 0)))
        o.turn("pelvis", 5, 0, 6 * a).spine(12, 0, 13 * a).look(13, 0, 7 * a).stand(0.025, 1.15, lead=0.06, sway=0.02 * a).sway_tail(t)
        o.hand("r", near(o, -0.20 + 0.24 * a, 0.66, -0.62 + 0.10 * tip), V(0, -0.15 - 0.45 * tip * 0, -1) + V(0, 0.55 * tip, 0), (1, 0, 0), (0.9, 0.3, 0.1), curl=72, thumb=0.6)
        return o.hand("l", near(o, 0.30, 0.10, -0.70), (-0.4, -0.7, -0.5), (-0.7, 0.4, 0.2), (0.9, 0.6, 0), curl=30)

    def pick(t):
        """Picking from a bush or a stall into the crook of the other arm."""
        o = P()
        i = int(t * 4) % 4
        u = t * 4 - int(t * 4)
        spot = [(-0.30, 0.80, -0.26), (0.02, 0.86, -0.50), (-0.18, 0.86, -0.04), (-0.38, 0.72, -0.62)]
        p = V(*spot[i])
        k = smooth(min(u / 0.35, 1)) if u < 0.5 else 1 - smooth((u - 0.5) / 0.5)
        home = V(0.10, 0.44, -0.46)
        o.turn("pelvis", 3).spine(8 + 5 * k, 0, 10 * k * (p[0] + 0.1)).look(6 + 14 * (1 - k), 0, -8 * k).stand(0.02 + 0.02 * k, 1.1, lead=0.06).sway_tail(t)
        o.hand("l", near(o, 0.12, 0.40, -0.56), (-0.85, -0.45, 0.1), (0, 0.3, 0.95), curl=26)
        grab = 14 + 44 * (1 if u > 0.42 and u < 0.92 else 0)
        return o.hand("r", near(o, *(home * (1 - k) + p * k)), V(0.6 * (1 - k) + 0.1, -0.9, 0.15 - 0.4 * (1 - k)), (0.6, 0.1, -0.7), curl=grab)

    def sew(t):
        """Seated, cloth in the lap: in with the needle, and a long pull."""
        o = seated(P(), t, 10)
        k = float(track(t, (0.0, 0), (0.14, 0), (0.42, 1), (0.52, 1), (0.80, 0)))
        breathe(o, t, 2, 0).look(20 - 4 * k, 0, -7 * k)
        c = near(o, 0.08, 0.50, -0.50)
        o.hand("l", c, (-0.75, -0.55, 0.15), (-0.1, 0.55, 0.8), curl=42)
        q = near(o, -0.06, 0.50, -0.46) * (1 - k) + near(o, -0.42, 0.52, -0.16) * k
        return o.hand("r", q, (0.65, -0.65, 0.2), (0.3, 0.5, -0.6), (0.9, 0.2, -0.4), curl=50, thumb=0.8)

    def write(t):
        """Notes in a book held in the crook of the arm; a look up between lines."""
        o = P()
        line = (t * 4) % 1.0
        up = max(0, sin(2 * pi * t - 2.2)) ** 10
        breathe(o.turn("pelvis", y=-1.5, z=3), t, 2, 2).look(17 - 20 * up, 0, 10 * up).stand(0.013, sway=-0.016)
        o.hand("l", near(o, 0.10, 0.50, -0.44), (-0.70, -0.65, 0.15), (-0.05, 0.4, 0.9), curl=22)
        x = -0.13 + 0.13 * line if line < 0.85 else -0.02 - 0.11 * smooth((line - 0.85) / 0.15)
        return o.hand("r", near(o, x - 0.04, 0.50 + 0.010 * wave(t, 24), -0.34 + 0.012 * wave(t, 30) * (up < 0.2)), (0.62, -0.72, -0.15), (0.35, 0.35, -0.85), (0.9, 0.2, -0.6), curl=54, thumb=0.9)

    def count(t):
        """Coins from one palm to the other, lips moving."""
        o = P()
        i = t * 6
        k = 0.5 - 0.5 * cos(2 * pi * i)
        o.turn("pelvis", y=1.5, z=-2).spine(6)
        breathe(o, t, 2, 0).look(17 + 2 * k, 0, 0).stand(0.013, sway=0.016)
        o.hand("l", near(o, 0.09, 0.50, -0.42), (-0.55, -0.82, 0.1), (0, 0.1, 1), curl=24)
        return o.hand("r", near(o, -0.05 - 0.12 * k, 0.52, -0.33 + 0.06 * sin(pi * k)), (0.55, -0.75, -0.2), (0.3, 0.2, -0.9), curl=48, thumb=0.9)

    def inspect(t):
        """Bent close, a turn of the head, a tap with the knuckle, a chin rubbed."""
        o = P()
        a = float(track(t, (0.0, -1), (0.35, 1), (0.70, 0.2)))
        chin = float(track(t, (0.0, 0), (0.58, 0), (0.68, 1), (0.92, 1)))
        tap = max(0, wave(t, 10)) * (0.18 < t < 0.42)
        o.turn("pelvis", 9 * (1 - chin), 0, 4 * a).spine(24 * (1 - chin) + 3, 0, 8 * a).look(6 + 4 * chin, 9 * a * (1 - chin), 6 * a)
        o.loc = V(0.02 * a, 0.05 * (1 - chin), 0) * r
        o.stand(0.045 * (1 - chin) + 0.012, 1.15, lead=0.08).sway_tail(t)
        face = o.head("head") + o.world("head") @ V(-0.03, -0.185, -0.115) * r
        out = near(o, -0.10 + 0.10 * a, 0.68 - 0.05 * tap, -0.34)
        o.hand("r", out * (1 - chin) + face * chin, V(0.2 + 0.25 * chin, -0.8 + 0.5 * chin, 0.1 + 0.8 * chin), (0.4, 0.3 + 0.5 * chin, -0.6), (0.8, 0.1, -0.9), curl=44)
        return o.hand("l", near(o, 0.22, 0.24 + 0.1 * (1 - chin), -0.64), (-0.7, -0.6, 0), (-0.3, 0.7, -0.3), curl=30)

    def wipe(t):
        """A cloth in circles over a table, the other hand to lean on."""
        o = P()
        w = 2 * pi * 3 * t
        a = wave(t)
        o.turn("pelvis", 8, 0, 4 * a).spine(20, 0, 9 * a).look(9, 0, 6 * a).stand(0.03, 1.2, lead=0.07).sway_tail(t)
        o.hand("r", o.at(-0.10 + 0.16 * a + 0.11 * cos(w), 0.70 + 0.09 * sin(w), -0.74), (0.25, -0.95, -0.05), (0, 0, -1), curl=12)
        return o.hand("l", o.at(0.30, 0.58, -0.75), (-0.25, -0.95, 0), (0, 0, -1), curl=10)

    def pet(t):
        """Down on one knee with a hand out to something small."""
        o = kneel(P(), 16)
        k = wave(t, 3)
        o.look(10, 6 * wave(t), 0).sway_tail(t, 1.6)
        o.hand("r", V(-0.10 * r, g.H["thigh_l"][1] - (0.56 + 0.10 * k) * r, (0.33 - 0.03 * k) * r), (0.1, -0.95, -0.25), (0, 0, -1), curl=16)
        p = o.head("calf_l")
        return o.hand("l", [p[0] * 0.9, p[1] + 0.10 * r, p[2] + 0.075 * r], (-0.5, -0.8, -0.2), (0, 0, -1), curl=26)

    def feed(t):
        """Grain from the hip, thrown low in a fan."""
        o = P()
        k = float(track((t * 2) % 1.0, (0.0, 0), (0.30, 0), (0.55, 1), (0.70, 1)))
        sg = 1 if t < 0.5 else -0.3
        o.turn("pelvis", 3, 0, -6 * k * sg).spine(8 + 5 * k, 0, 10 - 22 * k * sg).look(13, 0, -8 * k * sg).stand(0.02, 1.1, lead=0.07).sway_tail(t)
        o.hand("l", near(o, 0.16, 0.42, -0.62), (-0.85, -0.45, 0.1), (0, 0.4, 0.9), curl=28)
        p = near(o, 0.04, 0.46, -0.52) * (1 - k) + near(o, -0.55 * sg - 0.1, 0.72, -0.52) * k
        return o.hand("r", p, V(0.6 - 1.0 * k, -0.7, -0.15), (0.2, 0.3 - 0.6 * k, 0.6 - 0.2 * k), curl=48 - 40 * k)

    # -------------------------------------------------------------- children

    def play_ground(t):
        """Squatting, drawing in the dust with a finger."""
        o = squat(P())
        w = 2 * pi * 2 * t
        o.look(2, 5 * wave(t), 6 * sin(w)).sway_tail(t, 1.8)
        y = g.ankle[1] - 0.42 * r
        o.hand("r", V((-0.08 + 0.13 * sin(w)) * r, y - 0.06 * cos(w) * r, 0.11 * r), (0.15, -0.6, -0.8), (0.3, 0.5, -0.5), curl=52, thumb=0.6)
        b = "index_01_r"
        o.L[b] = axrot(np.cross(g.T[b] - g.H[b], g.palm["r"]), rad(8))
        p = o.head("calf_l")
        return o.hand("l", [p[0] * 0.9, p[1] + 0.06 * r, p[2] + 0.075 * r], (-0.6, -0.7, -0.2), (0, 0, -1), curl=26)

    def skip(t):
        """Hopping from foot to foot with swinging arms."""
        o = P()
        a, hop = wave(t), abs(wave(t, 2))
        o.turn("pelvis", 0, 3 * a, 5 * a).spine(-2, -4 * a, -9 * a).look(-4, 3 * a, 0)
        o.loc = V(0.03 * a, 0, -0.05 + 0.13 * hop) * r
        for s in "lr":
            sg = SIDE[s]
            k = 0.5 - 0.5 * sg * a
            o.leg(s, [sg * g.hip * 1.1, g.ankle[1] - 0.10 * k * r, ah + (0.10 * hop + 0.15 * k) * r], 0.4 * k + 0.3 * hop, yaw=sg * rad(6), knee_out=0.1)
            o.arm(s, 24, swing=42 * a * sg, flex=30, curl=18, out=6)
        return o.sway_tail(t, 2.4)

    return {
        "lean": (150, True, lean),
        "look_out": (150, True, look_out),
        "stretch": (120, True, stretch),
        "drink": (150, True, drink),
        "laugh": (90, True, laugh),
        "argue": (108, True, argue),
        "point": (96, True, point),
        "clap": (60, True, clap),
        "dance": (64, True, dance),
        "play_music": (112, True, play_music),
        "sit_ground": (120, True, sit_ground),
        "doze": (180, True, doze),
        "chop": (60, True, chop),
        "stack": (108, True, stack),
        "knead": (60, True, knead),
        "stir": (120, True, stir),
        "wash": (64, True, wash),
        "water_plants": (120, True, water_plants),
        "pick": (132, True, pick),
        "sew": (84, True, sew),
        "write": (180, True, write),
        "count": (108, True, count),
        "inspect": (150, True, inspect),
        "wipe": (96, True, wipe),
        "pet": (84, True, pet),
        "feed": (96, True, feed),
        "play_ground": (96, True, play_ground),
        "skip": (32, True, skip),
    }
