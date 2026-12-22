import os

os.environ["LIORA_PART"] = "pack"
import geo
from geo import *
import bpy

geo.parts.clear()
w1 = np.zeros(len(BN), "f4")
w1[0] = 1


def rbox(c, s, pid, nu=20, nv=9, p=4.0, taper=0.0, droop=0.0):
    def fn(u, t):
        a = u * 2 * np.pi
        e = np.pi * (t - 0.5)
        sg = lambda v, q: np.sign(v) * abs(v) ** (2 / q)
        r = sg(np.cos(e), p)
        q = np.array([sg(np.cos(a), p) * r, sg(np.sin(e), p), sg(np.sin(a), p) * r]) * s
        q[0] *= 1 - taper * (q[1] / s[1])
        q[2] += droop * max(0, -q[1] / s[1]) * (q[2] > 0)
        return q + c

    P, F, uv, ax = grid(nu, nv, fn, True)
    F = orient(P, F, np.array(c))
    add("b", "outfit", P, F, np.tile(w1, (len(P), 1)), pid, smart=True)


def strip(pts, a, b, up, pid, n=4):
    P, F, uv = tube(pts, a, b, n, np.array(up))
    q = tris(F[:-2])
    nr = np.cross(P[q[:, 1]] - P[q[:, 0]], P[q[:, 2]] - P[q[:, 0]])
    C = np.array(pts)[np.repeat(np.arange(len(pts) - 1), 2 * n)]
    if (nr * (P[q].mean(1) - C)).sum() < 0:
        F = [k[::-1] for k in F]
    add("s", "outfit", P, F, np.tile(w1, (len(P), 1)), pid, smart=True)


# decimetres; z+ points away from the wearer's back; origin on the back socket
rbox([0, -0.10, 0.85], [1.75, 2.0, 0.88], 2, 24, 11, 4.5, taper=0.10, droop=0.12)
rbox([0, 1.35, 0.95], [1.82, 0.72, 1.0], 2, 22, 7, 4.0)  # flap crown
flap = np.array([[x, y, z] for x, y, z in [(0, 1.6, 1.95), (0, 0.9, 2.0), (0, 0.1, 1.99), (0, -0.35, 1.93)]])
strip(flap, [1.55, 1.55, 1.40, 1.05], [0.07] * 4, [[0, 0, 1.0]] * 4, 2, 6)
for s in (1, -1):
    strip(
        [
            [s * 0.75, 1.95, 1.55],
            [s * 0.75, 1.3, 2.10],
            [s * 0.75, 0.2, 2.12],
            [s * 0.75, -0.75, 2.0],
            [s * 0.75, -1.55, 1.85],
        ],
        0.13,
        0.05,
        [[0, 1, 0.3], [0, 0.2, 1], [0, 0, 1], [0, 0, 1], [0, 0, 1]],
        8,
    )
    add("s", "outfit", *[None] * 0) if 0 else None
    rbox([s * 0.75, -0.42, 2.10], [0.21, 0.17, 0.07], 4, 8, 5, 5)
    rbox([s * 2.02, -0.75, 0.85], [0.48, 0.95, 0.62], 2, 14, 7, 3.5, taper=0.08)
    rbox([s * 2.05, 0.12, 0.85], [0.52, 0.24, 0.68], 2, 14, 5, 3.5)
# bedroll in scarf red, bound with cord, and a coil of line
n = 22
P = []
ca = []
for X in np.linspace(-1.75, 1.75, 9):
    ca.append([X, 2.38 + 0.03 * np.sin(X * 2), 0.95])
P_, F_, _ = tube(
    ca,
    [0.40, 0.50, 0.52, 0.47, 0.52, 0.47, 0.52, 0.50, 0.40],
    [0.40, 0.50, 0.52, 0.47, 0.52, 0.47, 0.52, 0.50, 0.40],
    14,
    np.tile([0, 1.0, 0], (9, 1)),
)
add("r", "outfit", P_, orient(P_, F_, np.array([0, 2.38, 0.95])), np.tile(w1, (len(P_), 1)), 7, smart=True)
for X in (-0.66, 0.66):
    pts = [[X, 2.38 + 0.53 * np.cos(a), 0.95 + 0.53 * np.sin(a)] for a in np.linspace(0, 2 * np.pi, 15)]
    strip(pts, 0.09, 0.05, [[0, np.cos(a), np.sin(a)] for a in np.linspace(0, 2 * np.pi, 15)], 8)
pts = [
    [1.98 + 0.10 * np.cos(a * 0.5), -1.55 + 0.62 * np.cos(a), 1.35 + 0.42 * np.sin(a) + 0.02 * a]
    for a in np.linspace(0, 6 * np.pi, 34)
]
strip(pts, 0.075, 0.075, [[1.0, 0, 0]] * 34, 4)
import paint, texture  # LIORA_PART=pack makes both work on the pack

K = 0.0962
P = np.concatenate([p["P"] for p in parts])
off = np.cumsum([0] + [len(p["P"]) for p in parts])
F = [[i + o_ for i in q] for p, o_ in zip(parts, off) for q in p["F"]]
bpy.ops.wm.read_factory_settings(use_empty=True)
me = bpy.data.meshes.new("TravelPack")
me.from_pydata([(q[0] * K, -q[2] * K, q[1] * K) for q in P], [], F)
uv = me.uv_layers.new(name="UVMap")
uv.data.foreach_set("uv", np.array([c for p in parts for q in p["uvc"] for c in q], "f4").ravel())
ca = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
ca.data.foreach_set(
    "color",
    np.concatenate(
        [
            np.c_[
                np.zeros(len(p["P"])),
                np.full(len(p["P"]), {4: 1.0, 2: 0.25}.get(p["pid"], 0.0)),
                p["ao"],
                np.ones(len(p["P"])),
            ]
            for p in parts
        ]
    )
    .astype("f4")
    .ravel(),
)
me.color_attributes.active_color = ca
for q in me.polygons:
    q.use_smooth = True
me.set_sharp_from_angle(angle=np.radians(50))
me.materials.append(bpy.data.materials.new("travel_pack"))
ob = bpy.data.objects.new("TravelPack", me)
bpy.context.scene.collection.objects.link(ob)
bpy.ops.export_scene.gltf(
    filepath="travel_pack.glb", export_format="GLB", export_vertex_color="ACTIVE", export_all_vertex_colors=False
)
print("pack tris", sum(len(q) - 2 for q in F))
