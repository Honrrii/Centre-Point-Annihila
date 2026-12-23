"""Clips for every two-legged body, posed by rules and solved for its own skeleton.

Nothing is retargeted: each skeleton family gets its clips worked out from its
own joints, so feet reach the ground and hands reach the table whatever the
length of the limbs. Axes are Blender's: x to the figure's left, -y forward,
z up, metres. Angles are in degrees unless a name says otherwise.
"""
import numpy as np

sin, cos, pi, rad = np.sin, np.cos, np.pi, np.radians
smooth = lambda t: t * t * (3 - 2 * t)
unit = lambda v: v / (np.linalg.norm(v) + 1e-12)
SIDE = {"l": 1, "r": -1}
FINGERS = [f"{f}_0{i}" for f in ("index", "middle", "ring", "pinky") for i in (1, 2, 3)]


def axrot(ax, a):
    """Rotation by `a` radians about an axis."""
    x, y, z = unit(np.asarray(ax, float))
    c, s = cos(a), sin(a)
    n = np.array([x, y, z])
    return np.eye(3) * c + s * np.array([[0, -z, y], [z, 0, -x], [-y, x, 0]]) + (1 - c) * np.outer(n, n)


R3 = lambda ax, a: axrot(dict(X=(1, 0, 0), Y=(0, 1, 0), Z=(0, 0, 1))[ax], a)


def minrot(a, b):
    a, b = unit(a), unit(b)
    n = np.cross(a, b)
    s = np.linalg.norm(n)
    return np.eye(3) if s < 1e-9 else axrot(n / s, np.arctan2(s, a @ b))


def quat(m):
    """Rotation matrix -> (w, x, y, z)."""
    t = np.trace(m)
    if t > 0:
        s = np.sqrt(t + 1) * 2
        return np.array([s / 4, (m[2, 1] - m[1, 2]) / s, (m[0, 2] - m[2, 0]) / s, (m[1, 0] - m[0, 1]) / s])
    i = int(np.argmax(np.diag(m)))
    j, k = (i + 1) % 3, (i + 2) % 3
    s = np.sqrt(max(1 + m[i, i] - m[j, j] - m[k, k], 1e-12)) * 2
    q = np.zeros(4)
    q[0] = (m[k, j] - m[j, k]) / s
    q[1 + i] = s / 4
    q[1 + j] = (m[j, i] + m[i, j]) / s
    q[1 + k] = (m[k, i] + m[i, k]) / s
    return q


def unquat(q):
    w, x, y, z = q / np.linalg.norm(q)
    return np.array(
        [
            [1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
            [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
            [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)],
        ]
    )


def slerp(a, b, k):
    d = a @ b
    if d < 0:
        b, d = -b, -d
    if d > 0.9995:
        return unit(a + (b - a) * k)
    w = np.arccos(d)
    return (a * sin((1 - k) * w) + b * sin(k * w)) / sin(w)


class Rig:
    """Rest joints of one skeleton: head and tail of each bone, and its parent."""

    def __init__(o, heads, tails, parents):
        o.H, o.T, o.par = heads, tails, parents
        n = np.linalg.norm
        o.leg = n(heads["calf_l"] - heads["thigh_l"]) + n(heads["foot_l"] - heads["calf_l"])
        o.thigh = n(heads["calf_l"] - heads["thigh_l"])
        o.arm = n(heads["lowerarm_l"] - heads["upperarm_l"]) + n(heads["hand_l"] - heads["lowerarm_l"])
        o.r = o.leg / 0.86  # size against the figure the gaits were drawn for
        o.hip = heads["thigh_l"][0]
        o.shoulder = (heads["upperarm_l"] + heads["upperarm_r"]) / 2
        o.ankle = heads["foot_l"]
        o.palm = {s: o._palm(s) for s in "lr"}
        o.tail = sorted(b for b in heads if b.startswith("tail_"))

    def _palm(o, s):
        n = unit(np.cross(o.H["index_01_" + s] - o.H["hand_" + s], o.H["pinky_01_" + s] - o.H["hand_" + s]))
        return -n if n[2] > 0 else n


class Pose:
    """L holds rotations relative to the parent (in rest axes), W absolute ones."""

    def __init__(o, rig):
        o.rig = rig
        o.loc = np.zeros(3)
        o.L, o.W = {}, {}

    def rot(o, b, *rs):
        m = o.L.get(b, np.eye(3))
        for r in rs:
            m = r @ m
        o.L[b] = m
        return o

    def turn(o, b, x=0.0, y=0.0, z=0.0):
        """Lean forward (+x), to the right (+y) and twist to the left (+z)."""
        return o.rot(b, R3("X", rad(x)), R3("Y", rad(y)), R3("Z", rad(z)))

    def spine(o, x=0.0, y=0.0, z=0.0):
        for b, k in (("spine_01", 0.4), ("spine_02", 0.35), ("spine_03", 0.25)):
            o.turn(b, x * k, y * k, z * k)
        return o

    def look(o, x=0.0, y=0.0, z=0.0):
        o.turn("neck_01", x * 0.4, y * 0.4, z * 0.4)
        return o.turn("head", x * 0.6, y * 0.6, z * 0.6)

    def world(o, b):
        if b is None:
            return np.eye(3)
        if b in o.W:
            return o.W[b]
        return o.world(o.rig.par[b]) @ o.L.get(b, np.eye(3))

    def head(o, b):
        p = o.rig.par[b]
        if p is None:
            return o.rig.H[b] + 0
        q = o.head(p) + o.world(p) @ (o.rig.H[b] - o.rig.H[p])
        return q + o.loc if b == "pelvis" else q

    def local(o, b):
        return o.world(o.rig.par[b]).T @ o.world(b)

    def _two_bones(o, a, b, c, goal, hint):
        """Rotations that bring joint c to the goal, bending b toward the hint."""
        H = o.rig.H
        d1, d2 = H[b] - H[a], H[c] - H[b]
        l1, l2 = np.linalg.norm(d1), np.linalg.norm(d2)
        h = o.head(a)
        v = np.asarray(goal, float) - h
        L = np.clip(np.linalg.norm(v), abs(l1 - l2) * 1.05, (l1 + l2) * 0.997)
        t = unit(v)
        k = (l1 * l1 + L * L - l2 * l2) / (2 * l1 * L)
        f = unit(hint - t * (hint @ t))
        elbow = h + t * l1 * k + f * l1 * np.sqrt(max(0, 1 - k * k))
        R1 = minrot(d1, elbow - h)
        return R1, minrot(R1 @ d2, h + t * L - elbow) @ R1

    def leg(o, s, ankle, pitch=0.0, toe=0.0, yaw=0.0, knee_out=0.0):
        """pitch, toe and yaw in radians."""
        R1, R2 = o._two_bones(
            "thigh_" + s, "calf_" + s, "foot_" + s, ankle, np.array([SIDE[s] * knee_out, -1.0, 0.0])
        )
        o.W["thigh_" + s], o.W["calf_" + s] = R1, R2
        o.W["foot_" + s] = R3("Z", yaw) @ R3("X", pitch)
        o.W["ball_" + s] = o.W["foot_" + s] @ R3("X", toe)
        return o

    def fingers(o, s, curl=22, thumb=0.35, spread=0.8):
        H, T, pn = o.rig.H, o.rig.T, o.rig.palm[s]
        mid = T["middle_01_" + s] - H["middle_01_" + s]
        for f in FINGERS:
            dv = T[f + "_" + s] - H[f + "_" + s]
            k = {"1": 0.8, "2": 1.15, "3": 0.8}[f[-1]] * (1 + 0.12 * ["index", "middle", "ring", "pinky"].index(f[:-3]))
            m = axrot(np.cross(dv, pn), rad(curl * k))
            if f[-1] == "1":  # fingers lie together instead of fanned as in the rest pose
                m = m @ axrot(pn, np.arctan2(np.cross(dv, mid) @ pn, dv @ mid) * spread)
            o.L[f + "_" + s] = m
        for i in (1, 2, 3):
            b = f"thumb_0{i}_" + s
            o.L[b] = axrot(np.cross(T[b] - H[b], pn), rad(curl * thumb))
        return o

    def arm(o, s, down=33, swing=0.0, flex=15, out=0.0, twist=0.0, curl=22, wrist=0.0, pron=26, tuck=0.0):
        """An arm by joint angles, as in walking and resting. `out` opens it at the
        shoulder, `tuck` brings the hand back in below the elbow."""
        H, sg = o.rig.H, SIDE[s]
        du, df = H["lowerarm_" + s] - H["upperarm_" + s], H["hand_" + s] - H["lowerarm_" + s]
        o.W.pop("hand_" + s, None)
        o.L["upperarm_" + s] = R3("X", -rad(swing)) @ R3("Z", sg * rad(twist)) @ R3("Y", sg * rad(down - out))
        turn = axrot(df, sg * rad(pron) * 0.5)  # forearm and wrist share the turn of the palm
        o.L["lowerarm_" + s] = R3("Y", sg * rad(tuck)) @ axrot(np.cross(du, df), rad(flex)) @ turn
        o.L["hand_" + s] = axrot(np.cross(df, o.rig.palm[s]), rad(wrist + 6)) @ turn
        return o.fingers(s, curl)

    def at(o, side, forward, up):
        """A point in arm lengths from the middle of the rest shoulders."""
        return o.rig.shoulder + np.array([side, -forward, up]) * o.rig.arm

    def hand(o, s, goal, fingers=None, palm=None, elbow=(0.6, 0.35, -1.0), curl=30, thumb=0.35):
        """Bring the wrist to a point. `fingers` is where they point, `palm` where
        the palm faces, `elbow` where the elbow goes (outward, backward, up)."""
        goal = o.clear(goal)
        H, sg = o.rig.H, SIDE[s]
        a, b, c = "upperarm_" + s, "lowerarm_" + s, "hand_" + s
        for n in (a, b, c):
            o.W.pop(n, None)
        R1, R2 = o._two_bones(a, b, c, goal, np.array([sg * elbow[0], elbow[1], elbow[2]]))
        df, pn = unit(H["middle_01_" + s] - H[c]), o.rig.palm[s]
        o.W[a], o.W[b] = R1, R2
        if fingers is None:
            o.W[c] = R2
        else:
            x = unit(np.asarray(fingers, float))
            z = np.asarray(palm if palm is not None else (0, 0, -1), float)
            z = unit(z - x * (x @ z))
            z0 = unit(pn - df * (pn @ df))
            A = np.stack([df, np.cross(z0, df), z0], 1)
            o.W[c] = np.stack([x, np.cross(z, x), z], 1) @ A.T
            # the forearm rolls part of the way with the hand
            d = R2 @ (H[c] - H[b])
            q = unquat(slerp(np.array([1.0, 0, 0, 0]), quat(o.W[c] @ R2.T), 1.0))
            w = np.array([q[2, 1] - q[1, 2], q[0, 2] - q[2, 0], q[1, 0] - q[0, 1]])
            ang = np.arccos(np.clip((np.trace(q) - 1) / 2, -1, 1))
            o.W[b] = axrot(d, np.clip(ang * (unit(w) @ unit(d)) * 0.5, -1.0, 1.0)) @ R2
        return o.fingers(s, curl, thumb)

    def clear(o, goal):
        """Keep a hand in front of the belly, however round: the wrist stays outside
        an oval drawn about the waist."""
        goal = np.array(goal, float)
        r = getattr(o.rig, "belly", 0.0)
        low, top = o.head("pelvis"), o.head("spine_03")
        if not r or not low[2] - 0.25 * o.rig.r < goal[2] < top[2]:
            return goal
        c = low * 0.5 + o.head("spine_02") * 0.5
        d = (goal - c)[:2] / [r * 1.15, r + 0.02]
        k = np.linalg.norm(d)
        if k < 1 and goal[1] < c[1]:
            goal[1] = c[1] - (r + 0.02) * np.sqrt(max(0, 1 - d[0] ** 2))
        return goal

    def stand(o, drop=0.0, wide=1.0, sway=0.0, lead=0.03):
        g = o.rig
        o.loc = o.loc + np.array([sway, 0, -drop]) * g.r
        for s in "lr":
            y = g.ankle[1] + (-lead if s == "l" else lead) * g.r
            o.leg(s, [SIDE[s] * g.hip * 1.22 * wide, y, g.ankle[2]], yaw=SIDE[s] * rad(9), knee_out=0.16)
        return o

    def sway_tail(o, t, amount=1.0, lift=0.0):
        for i, b in enumerate(o.rig.tail):
            a = sin(2 * pi * t - i * 0.7) * (4 + 3 * i) * amount
            o.rot(b, R3("Z", rad(a)), R3("X", rad(lift * (1 - 0.3 * i))))
        return o


def mix(a, b, k):
    o = Pose(a.rig)
    o.loc = a.loc * (1 - k) + b.loc * k
    for n in a.rig.H:
        if a.rig.par[n] is not None or n != "Root":
            o.L[n] = unquat(slerp(quat(a.local(n)), quat(b.local(n)), k)) if n != "Root" else np.eye(3)
    return o


def clips(rig):
    """name -> (frames at 30 per second, loops, pose at time 0..1)."""
    g = rig
    P = lambda: Pose(g)
    ah = g.ankle[2]

    def breathe(o, t, cycles=2, look=3.0):
        br, sl = sin(2 * pi * t * cycles), sin(2 * pi * t)
        o.loc = o.loc + np.array([0, 0, 0.003 * br])
        o.turn("spine_02", -0.6 - 0.8 * br).turn("spine_03", -1.2 * br)
        for s in "lr":
            o.rot("clavicle_" + s, R3("Y", -SIDE[s] * rad(1.0 * br)))
        o.look(0.6 * br, 1.2 * sin(2 * pi * t + 1), look * sin(2 * pi * t - 0.5))
        return o.sway_tail(t)

    def idle(t):
        o = P()
        sl, br = sin(2 * pi * t), sin(4 * pi * t)
        o.turn("pelvis", y=1.6 + 0.7 * sl, z=3).turn("spine_01", y=-1.2 - 0.5 * sl).turn("spine_02", z=-1.5)
        breathe(o, t).stand(0.012, sway=0.018 + 0.006 * sl)
        o.arm("l", 29 + 0.6 * br, swing=-7 + 1.5 * sl, flex=-9, curl=24)
        return o.arm("r", 29 + 0.6 * br, swing=-5 - 1.5 * sl, flex=-6, curl=28)

    def idle_hands(t):
        """Weight on the other leg, hands folded in front."""
        o = P()
        sl = sin(2 * pi * t)
        o.turn("pelvis", y=-2.2 - 0.6 * sl, z=-4).turn("spine_01", y=1.8, z=2)
        breathe(o, t, look=6).stand(0.014, sway=-0.022 - 0.006 * sl)
        o.hand("l", o.at(0.10, 0.36, -0.86), (-0.72, 0.05, -0.80), (0, 0.9, -0.1), curl=26)
        return o.hand("r", o.at(-0.13, 0.40, -0.83), (0.72, 0.05, -0.80), (0, 0.9, -0.1), curl=26)

    def gait(t, v, f, st, lift, bob, lean, arm_sw, elbow, twist, width, drop, heel=0.0, tuck=0.0, carry=None):
        o = P()
        k = g.r
        trav = v * st / f * k
        ph = 2 * pi * t
        o.loc = k * np.array(
            [0.016 * sin(ph) * (1.2 if v < 2 else 0.5), 0, -drop + bob * cos(2 * ph - (pi if v < 2 else 0.9))]
        )
        o.turn("pelvis", lean * 0.35).rot(
            "pelvis", R3("Z", rad(-twist * 0.55 * cos(ph))), R3("Y", rad((2.5 if v < 2 else 3.5) * sin(ph)))
        )
        o.turn("spine_01", lean * 0.25, 0, twist * 0.5 * cos(ph))
        o.rot("spine_02", R3("X", rad(lean * 0.25)), R3("Z", rad(twist * 0.5 * cos(ph))), R3("Y", -rad(2 * sin(ph))))
        o.turn("spine_03", lean * 0.2, 0, twist * 0.45 * cos(ph))
        o.turn("neck_01", -lean * 0.45, 0, -twist * 0.35 * cos(ph))
        o.turn("head", -(lean * 0.5 + 0.8 * cos(2 * ph)), 0, -twist * 0.35 * cos(ph))
        fast = v > 2
        for s in "lr":
            p = (t + (0 if s == "l" else 0.5)) % 1
            if p < st:  # planted: slides back at ground speed
                q = p / st
                y = -trav * (0.5 - q) - 0.02 * k
                pit = -heel * (1 - smooth(min(q / 0.18, 1)))
                push = smooth(max(0, (q - 0.62) / 0.38))
                pit += 0.62 * push * (1 if fast else 0.75)
                z = 0.105 * push * (1 if fast else 0.7)
                toe = -pit * 0.85 * (push > 0)
            else:  # swinging through
                q = (p - st) / (1 - st)
                y = -0.02 * k + trav * 0.5 - trav * smooth(q) + k * (0.10 + tuck) * sin(pi * q) * (1 - q)
                z = lift * sin(pi * q**0.72) ** 1.15 + 0.105 * (1 if fast else 0.7) * (1 - smooth(min(q / 0.35, 1)))
                pit = (0.62 * (1 if fast else 0.75) + tuck * 2.6) * (1 - smooth(min(q / 0.62, 1)))
                pit -= heel * smooth(max(0, (q - 0.55) / 0.45))
                toe = 0
            o.leg(
                s,
                [SIDE[s] * g.hip * width, g.ankle[1] + y, ah + z * k],
                pit,
                toe,
                yaw=SIDE[s] * rad(4),
                knee_out=0.05,
            )
        for s in "lr":
            w = cos(ph + (pi if s == "l" else 0))
            o.arm(
                s,
                30,
                swing=arm_sw * w + (10 if fast else 5),
                out=(9 if fast else 4) + 8 * (1 - w) / 2,  # elbows pass outside the clothes
                tuck=10,
                flex=elbow + (14 if fast else 7) * w,
                curl=30 if fast else 20,
                twist=8 if fast else 0,
            )
            o.rot("clavicle_" + s, R3("Z", rad(-SIDE[s] * 4 * w * (1 if fast else 0.5))))
        if carry:
            carry(o, t)
        return o.sway_tail(t, 1.6, lift=-6 if fast else 0)

    walk = lambda t, **k: gait(t, 1.5, 0.95, 0.60, 0.085, 0.014, 3, 19, 12, 9, 0.80, 0.030, heel=0.30, **k)
    run = lambda t: gait(t, 4.2, 1.45, 0.33, 0.20, 0.028, 9, 34, 52, 15, 0.58, 0.062, heel=0.10, tuck=0.15)
    sprint = lambda t: gait(t, 7.2, 1.85, 0.26, 0.30, 0.034, 17, 50, 66, 20, 0.48, 0.085, tuck=0.27)

    def crouch(k=1.0):
        o = P()
        o.turn("spine_01", 13 * k).turn("spine_02", 9 * k).look(-20 * k)
        o.loc = np.array([0, 0.05 * k, 0]) * g.r
        o.stand(0.03 + 0.17 * k)
        for s in "lr":
            o.arm(s, 19, swing=-34 * k, flex=22)
        return o

    def rise():
        o = P()
        o.turn("spine_01", -3).turn("spine_03", -4).turn("head", -4)
        h, r = g.hip, g.r
        o.leg("l", [h, -0.20 * r, ah + 0.30 * r], 0.35, 0, rad(5), 0.1)
        o.leg("r", [-h, 0.20 * r, ah + 0.10 * r], 0.75, 0, -rad(5), 0.1)
        o.arm("l", 14, swing=-26, flex=30, curl=14)
        return o.arm("r", 10, swing=42, flex=34, curl=14)

    def fall(t):
        w = sin(2 * pi * t)
        o = P()
        o.turn("spine_01", 6 + w).turn("spine_02", 4).turn("neck_01", 4).turn("head", 4 - w)
        h, r = g.hip * 1.2, g.r
        o.leg("l", [h, -0.14 * r, ah + (0.17 + 0.015 * w) * r], 0.42, 0, rad(6), 0.15)
        o.leg("r", [-h, 0.12 * r, ah + (0.09 - 0.015 * w) * r], 0.60, 0, -rad(6), 0.15)
        o.arm("l", -8 + 4 * w, swing=8 + 3 * w, flex=26, curl=10)
        return o.arm("r", -4 - 4 * w, swing=-6 - 3 * w, flex=28, curl=10).sway_tail(t, 1, lift=-20)

    I0 = idle(0)
    CR, RI, CR9 = crouch(), rise(), crouch(0.9)

    def land(t):
        a = mix(CR9, fall(0), 1 - t / 0.18) if t < 0.18 else CR9
        return mix(a, I0, smooth(max(0, (t - 0.18) / 0.82)))

    def reached():
        o = P()
        o.turn("pelvis", 8).spine(20, 0, 16).look(2, 0, -14)
        o.loc = np.array([0, 0.03, 0]) * g.r
        o.stand(0.055, lead=0.07)
        o.hand("r", o.at(-0.12, 0.98, -0.22), (0.05, -1, 0.05), (0.75, 0, -0.66), curl=14)
        return o.arm("l", 26, swing=-14, flex=18)

    RE = reached()

    def interact(t):
        k = smooth(min(t / 0.34, 1)) * (1 - smooth(max(0, (t - 0.56) / 0.44)))
        return mix(I0, RE, k)

    def turning(sg):
        def fn(t):
            """Shuffle on the spot: the game turns the body, the feet follow in two steps."""
            o = P()
            o.turn("pelvis", z=sg * 6 * sin(2 * pi * t)).turn("spine_02", z=sg * 8).look(0, 0, sg * 14)
            o.loc = np.array([sg * 0.02 * sin(2 * pi * t), 0, -0.016]) * g.r
            for s in "lr":
                q = (t * 1.0 + (0.0 if (s == "l") == (sg > 0) else 0.5)) % 1.0
                up = sin(pi * min(q / 0.5, 1.0)) if q < 0.5 else 0.0
                yaw = sg * rad(-16 + 32 * (smooth(min(q / 0.5, 1)) if q < 0.5 else 1 - (q - 0.5) * 2))
                o.leg(
                    s,
                    [SIDE[s] * g.hip * 1.15, g.ankle[1], ah + 0.05 * g.r * up],
                    0.25 * up,
                    yaw=SIDE[s] * rad(7) + yaw,
                    knee_out=0.1,
                )
                o.arm(s, 28, swing=SIDE[s] * sg * 6, flex=2, curl=24)
            return o.sway_tail(t)

        return fn

    def talk(t):
        """Open right hand, small nods; reads as explaining."""
        o = P()
        a, b = sin(2 * pi * t), sin(6 * pi * t)
        o.turn("pelvis", y=1.5, z=3).turn("spine_02", 1 + b * 0.8, 0, 3 * a)
        breathe(o, t, 2, 4).look(2.5 * max(b, 0), 2 * a, 0).stand(0.012, sway=0.018)
        lift = 0.5 + 0.5 * sin(4 * pi * t - 0.6)
        o.hand(
            "r",
            o.at(-0.36 - 0.10 * lift, 0.44 + 0.08 * a, -0.62 + 0.20 * lift),
            (0.15 - 0.3 * lift, -0.9, 0.30),
            (0.45, 0.10, 0.85),
            curl=16,
        )
        return o.arm("l", 29, swing=-4 + 2 * a, flex=2, curl=26)

    def talk_both(t):
        """Both hands, wider and livelier."""
        o = P()
        a, b = sin(2 * pi * t), sin(4 * pi * t + 0.4)
        o.turn("pelvis", y=-1.5, z=-3).turn("spine_02", 2 - b, 0, 4 * a)
        breathe(o, t, 3, 5).look(2 * b, -2 * a, 0).stand(0.014, sway=-0.015)
        for s in "lr":
            k = 0.5 + 0.5 * sin(4 * pi * t + (0 if s == "l" else 0.9))
            o.hand(
                s,
                o.at(SIDE[s] * (0.30 + 0.16 * k), 0.50, -0.58 + 0.16 * k),
                (-SIDE[s] * (0.35 - 0.5 * k), -0.9, 0.25),
                (-SIDE[s] * 0.7, 0, 0.7),
                curl=18,
            )
        return o

    def seated(o, t, lean=0.0):
        """Pelvis on a seat as high as the knee."""
        knee = g.H["calf_l"][2]
        seat = min(knee * 1.02, g.leg * 0.62 + ah)
        o.loc = np.array([0, 0, seat + 0.09 * g.r - g.H["pelvis"][2]])
        o.turn("pelvis", -6 + lean * 0.3)
        o.spine(4 + lean)
        for s in "lr":
            o.leg(
                s,
                [SIDE[s] * g.hip * 1.5, g.ankle[1] - g.thigh * 0.93, ah],
                yaw=SIDE[s] * rad(12),
                knee_out=0.35,
            )
        return o

    def sit(t):
        o = seated(P(), t)
        breathe(o, t, 2, 7)
        top = o.head("calf_l")[2] + 0.075 * g.r
        for s in "lr":
            p = o.head("calf_" + s)
            o.hand(s, [p[0] * 0.9, p[1] + 0.13 * g.r, top], (-SIDE[s] * 0.25, -1, -0.25), (0, 0, -1), curl=26)
        return o

    def sit_talk(t):
        o = seated(P(), t, 5)
        a, b = sin(2 * pi * t), sin(4 * pi * t)
        breathe(o, t, 2, 9).look(3 * max(b, 0), 0, 0)
        p, top = o.head("calf_l"), o.head("calf_l")[2] + 0.075 * g.r
        o.hand("l", [p[0] * 0.9, p[1] + 0.13 * g.r, top], (-0.25, -1, -0.25), (0, 0, -1), curl=26)
        q = o.head("upperarm_r")
        o.hand(
            "r", q + np.array([-0.08 + 0.1 * a, -0.55, -0.45 + 0.14 * b]) * g.arm, (0.2, -0.9, 0.35), (0.4, 0, 0.9), curl=18
        )
        return o

    def eat(t):
        o = seated(P(), t, 12)
        # down to the bowl, up to the mouth, a pause to chew
        k = smooth(np.clip(sin(2 * pi * t) * 1.6, 0, 1))
        breathe(o, t, 1, 2).look(12 - 6 * k, 0, 0)
        c = o.head("spine_03")
        mouth = o.head("head") + o.world("head") @ np.array([-0.03, -0.20, -0.05]) * g.r
        bowl = c + np.array([-0.12, -0.62, -0.42]) * g.arm
        o.hand("r", bowl * (1 - k) + mouth * k, (0.7, -0.5 + 0.9 * k, 0.1), (0.2, 0.6 * k, -0.7 + 1.2 * k), (0.8, 0.1, -0.7), curl=48)
        return o.hand("l", c + np.array([0.18, -0.58, -0.42]) * g.arm, (-0.7, -0.7, 0), (-0.3, 0, 1), curl=34)

    def hammer(t):
        """Lift slowly, strike fast, let it rest a moment."""
        o = P()
        up = smooth(min(t / 0.5, 1)) if t < 0.5 else 1 - min((t - 0.5) / 0.11, 1) ** 2
        hit = max(0, 1 - abs(t - 0.64) / 0.08)
        o.turn("pelvis", 6).spine(17 - 9 * up, 0, 10 - 16 * up).look(8 + 4 * up, 0, 4)
        o.loc = np.array([0, 0.02, -0.01 * hit]) * g.r
        o.stand(0.045, 1.15, lead=0.08).sway_tail(t, 0.6)
        low, high = o.at(-0.10, 0.70, -0.66), o.at(-0.46, 0.30, 0.22)
        o.hand(
            "r",
            low * (1 - up) + high * up,
            (0.35, -0.9 + 0.5 * up, -0.1 + 0.9 * up),
            (0.8, 0.3, 0.0),
            (0.9, 0.4, -0.5),
            curl=72,
            thumb=0.6,
        )
        return o.hand("l", o.at(0.22, 0.66, -0.74), (-0.35, -0.95, 0), (-0.2, 0, -1), curl=44)

    def counter(t):
        """Sorting and handing over goods at waist height."""
        o = P()
        a, b = sin(2 * pi * t), sin(4 * pi * t)
        o.turn("pelvis", 5, 1.5 * a).spine(13, 0, 9 * a).look(11, 0, 7 * a).stand(0.02, lead=0.05).sway_tail(t)
        for s, ph in (("l", 0), ("r", pi)):
            w = 2 * pi * t + ph
            o.hand(
                s,
                o.at(SIDE[s] * 0.22 + 0.22 * sin(w), 0.62 + 0.12 * cos(w), -0.74 + 0.09 * max(0, cos(w))),
                (-SIDE[s] * 0.45, -0.9, -0.15),
                (-SIDE[s] * 0.35, 0, -1),
                curl=30 + 18 * cos(w),
            )
        return o

    def sweep(t):
        o = P()
        a = sin(2 * pi * t)
        o.turn("pelvis", 6, 0, 8 * a).spine(16, 0, 16 * a).look(12, 0, -8 * a)
        o.loc = np.array([0.03 * a, 0, 0]) * g.r
        o.stand(0.05, 1.2, lead=0.07).sway_tail(t)
        o.hand("l", o.at(0.05 + 0.20 * a, 0.42, -0.34), (-0.8, -0.4, -0.3), (0, 0.6, -0.6), curl=70, thumb=0.6)
        return o.hand("r", o.at(-0.08 + 0.34 * a, 0.62, -0.78), (0.8, -0.5, -0.3), (0, 0.4, -0.8), curl=70, thumb=0.6)

    def fish(t):
        """Rod in both hands, a small lift now and then."""
        o = P()
        tug = max(0, sin(2 * pi * t)) ** 6
        o.turn("pelvis", y=1.5, z=6).turn("spine_02", 2 - 6 * tug, 0, 6)
        breathe(o, t, 2, 5).look(6, 0, 0).stand(0.02, 1.1, lead=0.05)
        o.hand("r", o.at(-0.12, 0.42, -0.72 + 0.12 * tug), (0.25, -0.9, 0.2 + 0.3 * tug), (0.9, 0.2, 0), curl=70, thumb=0.6)
        return o.hand("l", o.at(-0.04, 0.72, -0.60 + 0.20 * tug), (-0.5, -0.8, 0.1), (-0.5, 0.2, 0.8), curl=64, thumb=0.6)

    def hold(o, t):
        """Both arms around something carried against the front."""
        bob = 0.012 * cos(4 * pi * t)
        o.turn("spine_02", -4)
        for s in "lr":
            o.hand(
                s,
                o.head("spine_03") + np.array([SIDE[s] * 0.26, -0.60, -0.52 + bob]) * g.arm,
                (-SIDE[s] * 0.75, -0.65, 0.05),
                (-SIDE[s] * 0.35, 0.15, 0.9),
                curl=30,
            )
        return o

    def carry(t):
        o = P().turn("pelvis", -2)
        breathe(o, t).stand(0.015)
        return hold(o, 0)

    carry_walk = lambda t: walk(t, carry=hold)

    def farm(t):
        """Hoeing: a long pull toward the feet."""
        o = P()
        up = smooth(min(t / 0.45, 1)) if t < 0.45 else 1 - smooth(min((t - 0.45) / 0.22, 1))
        o.turn("pelvis", 10).spine(26 - 14 * up, 0, -8).look(6, 0, 6)
        o.loc = np.array([0, 0.05, 0]) * g.r
        o.stand(0.07, 1.3, lead=0.12).sway_tail(t, 0.6)
        o.hand("r", o.at(-0.14, 0.50 + 0.12 * up, -0.62 + 0.26 * up), (0.7, -0.6, 0), (0, 0.5, -0.7), curl=70, thumb=0.6)
        return o.hand("l", o.at(0.02, 0.80 + 0.12 * up, -0.86 + 0.52 * up), (-0.8, -0.5, 0), (0, 0.3, -0.8), curl=70, thumb=0.6)

    def read(t):
        o = P()
        breathe(o.turn("pelvis", y=1.5), t, 2, 3).look(16, 0, 0).stand(0.012, sway=0.015)
        k = max(0, sin(2 * pi * t)) ** 8  # turn a page
        o.hand("l", o.at(0.06, 0.55, -0.42), (-0.55, -0.7, 0.25), (-0.1, 0.5, 0.85), curl=26)
        return o.hand("r", o.at(-0.20 + 0.20 * k, 0.55, -0.40 + 0.06 * k), (0.45, -0.8, 0.25), (0.1, 0.5, 0.85 - 1.4 * k), curl=26)

    def wave_(t):
        o = P()
        k = smooth(min(t / 0.2, 1)) * (1 - smooth(max(0, (t - 0.78) / 0.22)))
        w = sin(2 * pi * t * 4)
        o.turn("pelvis", y=1.5).look(0, 3, 0).stand(0.012, sway=0.018)
        o.arm("l", 29, swing=-7, flex=-9, curl=24)
        o.hand("r", o.at(-0.62 - 0.08 * w, 0.28, 0.28), (-0.15 * w - 0.1, -0.15, 1), (0.1, -1, 0), (0.9, 0.2, -0.6), curl=8)
        return mix(I0, o, k)

    return {
        "idle": (120, True, idle),
        "idle_hands": (120, True, idle_hands),
        "walk": (30, True, walk),
        "run": (30, True, run),
        "sprint": (30, True, sprint),
        "jump_start": (10, False, lambda t: mix(CR, RI, smooth(min(t / 0.55, 1)))),
        "fall": (30, True, fall),
        "land": (12, False, land),
        "interact": (42, False, interact),
        "turn_left": (24, True, turning(1)),
        "turn_right": (24, True, turning(-1)),
        "talk": (120, True, talk),
        "talk_both": (105, True, talk_both),
        "wave": (66, False, wave_),
        "sit": (120, True, sit),
        "sit_talk": (120, True, sit_talk),
        "eat": (90, True, eat),
        "work_hammer": (42, True, hammer),
        "work_counter": (90, True, counter),
        "sweep": (48, True, sweep),
        "fish": (150, True, fish),
        "carry": (90, True, carry),
        "carry_walk": (30, True, carry_walk),
        "farm": (54, True, farm),
        "read": (150, True, read),
        **clips_life.clips(g, breathe, seated),
    }


import clips_life  # noqa: E402  (it builds on everything above)
