# ---------- clips, authored as world-space poses and solved to bones (30 fps, in place)
R3 = lambda ax, a: np.array(Matrix.Rotation(a, 3, ax))
rad = np.radians
sin, cos, pi = np.sin, np.cos, np.pi
bones = ad.bones
H = {b.name: np.array(b.head_local) for b in bones}
Tl = {b.name: np.array(b.tail_local) for b in bones}
B = {b.name: np.array(b.matrix_local.to_3x3()) for b in bones}
par = {b.name: (b.parent.name if b.parent else None) for b in bones}


def minrot(a, b):
    return np.array(Vector(a).rotation_difference(Vector(b)).to_matrix())


def axrot(ax, a):
    return np.array(Matrix.Rotation(a, 3, Vector(ax / np.linalg.norm(ax))))


unit = lambda v: v / np.linalg.norm(v)
FING = [f"{f}_0{i}" for f in ("index", "middle", "ring", "pinky") for i in (1, 2, 3)]


def curl_axis(s):
    n = np.cross(H["index_01_" + s] - H["hand_" + s], H["pinky_01_" + s] - H["hand_" + s])
    n = unit(n)
    if n[2] > 0:
        n = -n  # palm normal, facing down in the rest pose
    return n


class Pose:
    def __init__(o):
        o.loc = np.zeros(3)
        o.L = {}
        o.W = {}  # L: parent-relative rotation in rest axes, W: absolute

    def rot(o, b, *rs):
        m = o.L.get(b, np.eye(3))
        for r in rs:
            m = r @ m
        o.L[b] = m
        return o

    def world(o, b):
        if b is None:
            return np.eye(3)
        if b in o.W:
            return o.W[b]
        return o.world(par[b]) @ o.L.get(b, np.eye(3))

    def head(o, b):
        p = par[b]
        if p is None:
            return H[b] + 0
        q = o.head(p) + o.world(p) @ (H[b] - H[p])
        return q + o.loc if b == "pelvis" else q

    def leg(o, s, ankle, pitch=0.0, toe=0.0, yaw=0.0, knee_out=0.0):
        sg = 1 if s == "l" else -1
        h = o.head("thigh_" + s)
        a = np.array(ankle, float)
        l1 = np.linalg.norm(H["calf_" + s] - H["thigh_" + s])
        l2 = np.linalg.norm(H["foot_" + s] - H["calf_" + s])
        v = a - h
        L = np.linalg.norm(v)
        mx = (l1 + l2) * 0.997
        if L > mx:
            v = v / L * mx
            a = h + v
            L = mx
        c = (l1 * l1 + L * L - l2 * l2) / (2 * l1 * L)
        t = v / L
        f = np.array([sg * knee_out, -1.0, 0.0])
        f = unit(f - t * (f @ t))
        k = h + t * l1 * c + f * l1 * np.sqrt(max(0, 1 - c * c))
        d1 = H["calf_" + s] - H["thigh_" + s]
        d2 = H["foot_" + s] - H["calf_" + s]
        R1 = minrot(d1, k - h)
        R2 = minrot(R1 @ d2, a - k) @ R1
        o.W["thigh_" + s] = R1
        o.W["calf_" + s] = R2
        o.W["foot_" + s] = R3("Z", yaw) @ R3("X", pitch)
        o.W["ball_" + s] = o.W["foot_" + s] @ R3("X", toe)

    def arm(o, s, down=33, swing=0.0, flex=15, out=0.0, twist=0.0, curl=22, wrist=0.0, pron=26, tuck=0.0):
        sg = 1 if s == "l" else -1
        du = H["lowerarm_" + s] - H["upperarm_" + s]
        df = H["hand_" + s] - H["lowerarm_" + s]
        hinge = unit(np.cross(du, df))
        o.L["upperarm_" + s] = R3("X", -rad(swing)) @ R3("Z", sg * rad(twist)) @ R3("Y", sg * rad(down - out))
        o.L["lowerarm_" + s] = R3("Y", sg * rad(tuck)) @ axrot(hinge, rad(flex))
        pn = curl_axis(s)
        turn = axrot(df, sg * rad(pron) * 0.5)  # forearm and wrist share the turn of the palm
        o.L["lowerarm_" + s] = o.L["lowerarm_" + s] @ turn
        o.L["hand_" + s] = axrot(np.cross(df, pn), rad(wrist + 6)) @ turn
        for f in FING:
            dv = Tl[f + "_" + s] - H[f + "_" + s]
            k = {"1": 0.8, "2": 1.15, "3": 0.8}[f[-1]] * (1 + 0.12 * ["index", "middle", "ring", "pinky"].index(f[:-3]))
            m = axrot(np.cross(dv, pn), rad(curl * k))
            if f.endswith("1"):  # fingers lie together instead of fanned as in the rest pose
                mid = Tl["middle_01_" + s] - H["middle_01_" + s]
                fan = np.arctan2(np.cross(dv, mid) @ pn, dv @ mid)
                m = m @ axrot(pn, fan * 0.8)
            o.L[f + "_" + s] = m
        for i in (1, 2, 3):
            o.L[f"thumb_0{i}_" + s] = axrot(
                np.cross(Tl[f"thumb_0{i}_" + s] - H[f"thumb_0{i}_" + s], pn), rad(curl * 0.35)
            )


def key(act, fr, o):
    for b in arm.pose.bones:
        n = b.name
        Rl = o.world(par[n]).T @ o.world(n)
        q = Matrix((B[n].T @ Rl @ B[n]).tolist()).to_quaternion()
        b.rotation_mode = "QUATERNION"
        if n in LAST and LAST[n].dot(q) < 0:
            q.negate()
        LAST[n] = q
        b.rotation_quaternion = q
        b.keyframe_insert("rotation_quaternion", frame=fr, group=n)
        if n == "pelvis":
            b.location = Vector(B[n].T @ o.loc)
            b.keyframe_insert("location", frame=fr, group=n)


def clip(name, frames, fn):
    global LAST
    LAST = {}
    a = bpy.data.actions.new(name)
    a.use_fake_user = True
    arm.animation_data_create()
    arm.animation_data.action = a
    for f in range(frames + 1):
        key(a, f, fn(f / frames))
    a.frame_range  # evaluated
    CL.append((name, frames))


CL = []
AN = {s: H["foot_" + s] for s in "lr"}
ah = AN["l"][2]
hipz = H["pelvis"][2]
sg_ = {"l": 1, "r": -1}
leglen = np.linalg.norm(H["calf_l"] - H["thigh_l"]) + np.linalg.norm(H["foot_l"] - H["calf_l"])
smooth = lambda t: t * t * (3 - 2 * t)


def stand(o, drop=0.0, wide=0.115, sway=0.0, lead=0.03):
    o.loc = o.loc + np.array([sway, 0, -drop])
    for s in "lr":
        o.leg(s, [sg_[s] * wide, AN[s][1] + (-lead if s == "l" else lead), ah], yaw=sg_[s] * rad(9), knee_out=0.16)


def idle(t):
    o = Pose()
    br = sin(2 * pi * t * 2)
    sl = sin(2 * pi * t)
    o.loc = np.array([0, 0, 0.003 * br])
    o.rot("pelvis", R3("Y", rad(1.6 + 0.7 * sl)), R3("Z", rad(3)))
    o.rot("spine_01", R3("Y", -rad(1.2 + 0.5 * sl)))
    o.rot("spine_02", R3("X", rad(-0.6 - 0.8 * br)), R3("Z", rad(-1.5)))
    o.rot("spine_03", R3("X", rad(-1.2 * br)))
    o.rot("clavicle_l", R3("Y", -rad(1.0 * br)))
    o.rot("clavicle_r", R3("Y", rad(1.0 * br)))
    o.rot("neck_01", R3("X", rad(1 + 0.8 * br)), R3("Z", rad(3 * sl)))
    o.rot(
        "head",
        R3("X", rad(-1 + 0.5 * br)),
        R3("Z", rad(3 * sin(2 * pi * t - 0.5))),
        R3("Y", rad(1.5 * sin(2 * pi * t + 1))),
    )
    stand(o, 0.012, sway=0.018 + 0.006 * sl)
    o.arm("l", 28 + 0.6 * br, swing=-7 + 1.5 * sl, flex=-9, curl=24)
    o.arm("r", 26 + 0.6 * br, swing=-5 - 1.5 * sl, flex=-6, curl=28)
    return o


def gait(t, v, f, st, lift, bob, lean, arm_sw, elbow, twist, width, drop, heel=0.0, tuck=0.0,
         clear=0.0, behind=0.0, forward=0.0):
    o = Pose()
    trav = v * st / f
    ph = 2 * pi * t
    o.loc = np.array([0.016 * sin(ph) * (1.2 if v < 2 else 0.5), 0, -drop + bob * cos(2 * ph - (pi if v < 2 else 0.9))])
    o.rot(
        "pelvis",
        R3("X", rad(lean * 0.35)),
        R3("Z", rad(-twist * 0.55 * cos(ph))),
        R3("Y", rad((2.5 if v < 2 else 3.5) * sin(ph))),
    )
    o.rot("spine_01", R3("X", rad(lean * 0.25)), R3("Z", rad(twist * 0.5 * cos(ph))))
    o.rot("spine_02", R3("X", rad(lean * 0.25)), R3("Z", rad(twist * 0.5 * cos(ph))), R3("Y", -rad(2 * sin(ph))))
    o.rot("spine_03", R3("X", rad(lean * 0.2)), R3("Z", rad(twist * 0.45 * cos(ph))))
    o.rot("neck_01", R3("X", -rad(lean * 0.45)), R3("Z", -rad(twist * 0.35 * cos(ph))))
    o.rot("head", R3("X", -rad(lean * 0.5 + 0.8 * cos(2 * ph))), R3("Z", -rad(twist * 0.35 * cos(ph))))
    for s in "lr":
        p = (t + (0 if s == "l" else 0.5)) % 1
        if p < st:  # planted: slides back at ground speed
            q = p / st
            y = -trav * (0.5 - q) - 0.02
            z = 0.0
            pit = -heel * (1 - smooth(min(q / 0.18, 1)))
            push = smooth(max(0, (q - 0.62) / 0.38))
            pit += 0.62 * push * (1 if v > 2 else 0.75)
            z += 0.105 * push * (1 if v > 2 else 0.7)
            toe = -pit * 0.85 * (push > 0)
        else:  # swinging through
            q = (p - st) / (1 - st)
            e = smooth(q)
            y = -0.02 + trav * 0.5 - trav * e + (0.10 + tuck) * sin(pi * q) ** 1.0 * (1 - q)
            z = lift * sin(pi * q**0.72) ** 1.15 + 0.105 * (1 if v > 2 else 0.7) * (1 - smooth(min(q / 0.35, 1)))
            pit = (0.62 * (1 if v > 2 else 0.75) + tuck * 2.6) * (1 - smooth(min(q / 0.62, 1))) - heel * smooth(
                max(0, (q - 0.55) / 0.45)
            )
            toe = 0
        o.leg(s, [sg_[s] * width, AN["l"][1] + y, ah + z], pit, toe, yaw=sg_[s] * rad(4), knee_out=0.05)
    for s in "lr":
        w = cos(ph + (pi if s == "l" else 0))
        o.arm(
            s,
            30,
            swing=arm_sw * w + forward,
            flex=elbow + (14 if v > 2 else 7) * w,
            out=clear + behind * (1 - w) / 2,  # elbows pass outside the coat and the pack
            tuck=10,  # and the hands come back in below them
            curl=30 if v > 2 else 20,
            twist=(8 if v > 2 else 0),
        )
        o.rot("clavicle_" + s, R3("Z", rad(-sg_[s] * 4 * w * (1 if v > 2 else 0.5))))
    return o


walk = lambda t: gait(t, 1.5, 0.95, 0.60, 0.085, 0.014, 3, 19, 12, 9, 0.075, 0.030, heel=0.30, clear=4, behind=9, forward=6)
run = lambda t: gait(t, 4.2, 1.45, 0.33, 0.20, 0.028, 9, 34, 52, 15, 0.055, 0.062, heel=0.10, tuck=0.15, clear=9, behind=8, forward=10)
sprint = lambda t: gait(t, 7.2, 1.85, 0.26, 0.30, 0.034, 17, 50, 66, 20, 0.045, 0.085, heel=0.0, tuck=0.27, clear=10, behind=8, forward=14)


def mix(a, b, k):
    o = Pose()
    o.loc = a.loc * (1 - k) + b.loc * k
    for n in B:
        if n == "Root":
            continue
        qa = Matrix((a.world(par[n]).T @ a.world(n)).tolist()).to_quaternion()
        qb = Matrix((b.world(par[n]).T @ b.world(n)).tolist()).to_quaternion()
        o.L[n] = np.array(qa.slerp(qb, k).to_matrix())
    return o


def crouch(t=0, k=1.0):
    o = Pose()
    o.rot("spine_01", R3("X", rad(13 * k)))
    o.rot("spine_02", R3("X", rad(9 * k)))
    o.rot("neck_01", R3("X", rad(-9 * k)))
    o.rot("head", R3("X", rad(-8 * k)))
    o.loc = np.array([0, 0.05 * k, 0])
    stand(o, 0.03 + 0.17 * k)
    o.arm("l", 18, swing=-34 * k, flex=22)
    o.arm("r", 19, swing=-34 * k, flex=22)
    return o


def rise(t=0):
    o = Pose()
    o.rot("spine_01", R3("X", rad(-3)))
    o.rot("spine_03", R3("X", rad(-4)))
    o.rot("head", R3("X", rad(-4)))
    h = H["pelvis"]
    o.leg("l", [0.10, -0.20, ah + 0.30], 0.35, 0, rad(5), 0.1)
    o.leg("r", [-0.10, 0.20, ah + 0.10], 0.75, 0, -rad(5), 0.1)
    o.arm("l", 14, swing=-26, flex=30, curl=14)
    o.arm("r", 10, swing=42, flex=34, curl=14)
    return o


def falling(t):
    w = sin(2 * pi * t)
    o = Pose()
    o.rot("spine_01", R3("X", rad(6 + w)))
    o.rot("spine_02", R3("X", rad(4)))
    o.rot("neck_01", R3("X", rad(4)))
    o.rot("head", R3("X", rad(4 - w)))
    o.leg("l", [0.12, -0.14, ah + 0.17 + 0.015 * w], 0.42, 0, rad(6), 0.15)
    o.leg("r", [-0.12, 0.12, ah + 0.09 - 0.015 * w], 0.60, 0, -rad(6), 0.15)
    o.arm("l", -8 + 4 * w, swing=8 + 3 * w, flex=26, curl=10)
    o.arm("r", -4 - 4 * w, swing=-6 - 3 * w, flex=28, curl=10)
    return o


I0 = idle(0)


def jump_start(t):
    return mix(crouch(), rise(), smooth(min(t / 0.55, 1))) if t > 0.0 else crouch()


def land(t):
    k = 1 - smooth(t)
    return mix(
        mix(crouch(k=0.9), falling(0), max(0, 1 - t / 0.18)) if t < 0.18 else crouch(k=0.9),
        I0,
        smooth(max(0, (t - 0.18) / 0.82)),
    )


def reach(t=0):
    o = Pose()
    o.rot("pelvis", R3("X", rad(10)))
    o.rot("spine_01", R3("X", rad(9)), R3("Z", rad(5)))
    o.rot("spine_02", R3("X", rad(8)), R3("Z", rad(7)))
    o.rot("spine_03", R3("X", rad(6)), R3("Z", rad(8)))
    o.rot("neck_01", R3("X", rad(-2)), R3("Z", rad(-8)))
    o.rot("head", R3("X", rad(2)), R3("Z", rad(-8)))
    o.loc = np.array([0, 0.03, 0])
    stand(o, 0.055, lead=0.07)
    o.arm("r", 22, swing=58, flex=6, curl=8, twist=6)
    o.arm("l", 22, swing=-14, flex=24)
    return o


def interact(t):
    k = smooth(min(t / 0.34, 1)) * (1 - smooth(max(0, (t - 0.56) / 0.44)))
    return mix(I0, reach(), k)


clip("idle", 120, idle)
clip("walk", 30, walk)
clip("run", 30, run)
clip("sprint", 30, sprint)
clip("jump_start", 10, jump_start)
clip("fall", 30, falling)
clip("land", 12, land)
clip("interact", 42, interact)
arm.animation_data.action = None
for b in arm.pose.bones:
    b.rotation_quaternion = (1, 0, 0, 0)
    b.location = (0, 0, 0)
