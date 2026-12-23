"""Bones, poses and clips. Every bone rests unturned, so a pose is read directly
in the creature's own axes: x to its left, y up, z ahead."""
import numpy as np


def unit(v):
    v = np.asarray(v, float)
    return v / (np.linalg.norm(v) + 1e-12)


def turn(x=0., y=0., z=0.):
    """Degrees; about x first (nose down is positive), then z, then y."""
    a, b, c = np.radians([x, y, z])
    X = np.array([[1, 0, 0], [0, np.cos(a), -np.sin(a)], [0, np.sin(a), np.cos(a)]])
    Y = np.array([[np.cos(b), 0, np.sin(b)], [0, 1, 0], [-np.sin(b), 0, np.cos(b)]])
    Z = np.array([[np.cos(c), -np.sin(c), 0], [np.sin(c), np.cos(c), 0], [0, 0, 1]])
    return Y @ Z @ X


def quat(m):
    t = np.trace(m)
    if t > 0:
        s = np.sqrt(t + 1) * 2
        q = [(m[2, 1] - m[1, 2]) / s, (m[0, 2] - m[2, 0]) / s, (m[1, 0] - m[0, 1]) / s, s / 4]
    else:
        i = int(np.argmax(np.diag(m)))
        j, k = (i + 1) % 3, (i + 2) % 3
        s = np.sqrt(max(m[i, i] - m[j, j] - m[k, k] + 1, 1e-12)) * 2
        q = [0, 0, 0, (m[k, j] - m[j, k]) / s]
        q[i], q[j], q[k] = s / 4, (m[j, i] + m[i, j]) / s, (m[k, i] + m[i, k]) / s
    q = np.array(q)
    return q / np.linalg.norm(q)


def _frame(d, side):
    d = unit(d)
    n = unit(np.asarray(side, float) - d * np.dot(side, d))
    return np.stack([d, n, np.cross(d, n)], 1)


class Rig:
    def __init__(o, rows):
        """rows: (name, parent or None, head)."""
        o.names = [r[0] for r in rows]
        o.at = {n: i for i, n in enumerate(o.names)}
        o.parent = [o.at[r[1]] if r[1] else -1 for r in rows]
        o.head = np.array([r[2] for r in rows], float)


class Pose:
    def __init__(o, rig):
        o.rig = rig
        o.rot = np.tile(np.eye(3), (len(rig.names), 1, 1))
        o.pos = np.zeros((len(rig.names), 3))

    def r(o, name, x=0., y=0., z=0.):
        i = o.rig.at[name]
        o.rot[i] = o.rot[i] @ turn(x, y, z)
        return o

    def m(o, name, x=0., y=0., z=0.):
        o.pos[o.rig.at[name]] += (x, y, z)
        return o

    def world(o, name):
        i = o.rig.at[name] if isinstance(name, str) else name
        chain = []
        while i >= 0:
            chain.append(i)
            i = o.rig.parent[i]
        R, p = np.eye(3), np.zeros(3)
        for i in reversed(chain):
            k = o.rig.parent[i]
            p = p + R @ (o.rig.head[i] - (o.rig.head[k] if k >= 0 else 0) + o.pos[i])
            R = R @ o.rot[i]
        return R, p

    def face(o, name, R):
        """Turn a bone to a world rotation."""
        i = o.rig.at[name]
        k = o.rig.parent[i]
        o.rot[i] = (o.world(k)[0].T if k >= 0 else np.eye(3)) @ R
        return o

    def put(o, name, at):
        """Move a bone to a world place."""
        i = o.rig.at[name]
        k = o.rig.parent[i]
        R, p = o.world(k)
        o.pos[i] = R.T @ (np.asarray(at, float) - p) - (o.rig.head[i] - o.rig.head[k])
        return o

    def ik(o, upper, lower, end, target, bend, end_rot=None):
        """Two bones reach a world point; the joint between them goes toward `bend`."""
        h = o.rig.head
        a, b, c = (o.rig.at[n] for n in (upper, lower, end))
        d1, d2 = h[b] - h[a], h[c] - h[b]
        l1, l2 = np.linalg.norm(d1), np.linalg.norm(d2)
        P = o.world(upper)[1]
        line = np.asarray(target, float) - P
        far = np.clip(np.linalg.norm(line), abs(l1 - l2) + 1e-3, (l1 + l2) * .9995)
        along = unit(line)
        out = np.asarray(bend, float) - along * np.dot(bend, along)
        out = unit(out)
        x = (l1 * l1 + far * far - l2 * l2) / (2 * far)
        K = P + along * x + out * np.sqrt(max(l1 * l1 - x * x, 0))
        T = P + along * far
        hinge = np.cross(along, out)
        d = h[c] - h[a]
        rest_out = d1 - unit(d) * np.dot(d1, unit(d))
        rest_hinge = np.cross(unit(d), unit(rest_out) if np.linalg.norm(rest_out) > 1e-3 * l1 else unit(np.asarray(bend) - unit(d) * np.dot(bend, unit(d))))
        o.face(upper, _frame(K - P, hinge) @ _frame(d1, rest_hinge).T)
        o.face(lower, _frame(T - K, hinge) @ _frame(d2, rest_hinge).T)
        o.face(end, np.eye(3) if end_rot is None else end_rot)
        return o


def ease(t):
    t = np.clip(t, 0, 1)
    return t * t * (3 - 2 * t)


def ramp(t, *keys):
    """Smooth value through (time, value) keys. Values may be vectors."""
    if t <= keys[0][0]:
        return np.asarray(keys[0][1], float)
    for (a, x), (b, y) in zip(keys, keys[1:]):
        if t <= b:
            return np.asarray(x, float) + (np.asarray(y, float) - np.asarray(x, float)) * ease((t - a) / max(b - a, 1e-6))
    return np.asarray(keys[-1][1], float)


def hit(t, *keys):
    """Like ramp, but each key may name its own curve: "in" gathers speed (a
    falling weight), "out" spends it, "s" does both."""
    if t <= keys[0][0]:
        return np.asarray(keys[0][1], float)
    for k0, k1 in zip(keys, keys[1:]):
        if t <= k1[0]:
            u = (t - k0[0]) / max(k1[0] - k0[0], 1e-6)
            c = k1[2] if len(k1) > 2 else "s"
            u = u ** 2.4 if c == "in" else 1 - (1 - u) ** 2.4 if c == "out" else ease(u)
            return np.asarray(k0[1], float) + (np.asarray(k1[1], float) - np.asarray(k0[1], float)) * u
    return np.asarray(keys[-1][1], float)


def step(phase, duty, stride, lift):
    """Where a foot is in its step: (forward of rest, height, 0..1 through the
    swing or -1 while it stands)."""
    p = phase % 1.
    if p < duty:
        return stride * (.5 - p / duty), 0., -1.
    u = (p - duty) / (1 - duty)
    # The foot leaves slowly, passes quickly and is set down with care.
    return stride * (ease(u) - .5), lift * np.sin(np.pi * u ** .85) ** 1.2, u


def bake(rig, draw, seconds, fps=30, loop=False):
    """draw(pose, t, u): t in seconds, u from 0 to 1."""
    n = max(2, int(round(seconds * fps)) + 1)
    times = np.linspace(0, seconds, n)
    rot, pos = np.zeros((n, len(rig.names), 4)), np.zeros((n, len(rig.names), 3))
    for i, t in enumerate(times):
        p = Pose(rig)
        draw(p, t if not (loop and i == n - 1) else 0., (t / seconds) if not (loop and i == n - 1) else 0.)
        for b in range(len(rig.names)):
            q = quat(p.rot[b])
            if i and np.dot(q, rot[i - 1, b]) < 0:
                q = -q
            rot[i, b] = q
        pos[i] = p.pos
    return seconds, times, rot, pos
