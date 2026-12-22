import geo, bpy, cv2, os, pickle, time
from geo import *
from numba import njit, prange

parts = geo.parts
PACK = os.environ.get("LIORA_PART") == "pack"  # pack.py runs this file on the pack alone
S = 1024 if PACK else 2048


def long_legs(P):
    """The outfit is built on MakeHuman's leg; hers is a little longer."""
    P = np.array(P, float)
    P[..., 1] = np.where(P[..., 1] < -0.35, -0.35 + (P[..., 1] + 0.35) * 1.065, P[..., 1])
    return P


if not PACK:
    for p in parts:
        p["P"] = long_legs(p["P"])
# ---- ambient occlusion per vertex over the whole figure
VV = []
FF = []
o = 0
for p in parts:
    VV.append(p["P"])
    FF += [[i + o for i in q] for q in p["F"]]
    p["o"] = o
    o += len(p["P"])
VV = np.concatenate(VV)
B = BVHTree.FromPolygons([Vector(p) for p in VV], FF)
t0 = time.time()
k = np.arange(26) + 0.5
ph = np.pi * (1 + 5**0.5) * k
c_ = 1 - k / 26
DIR = np.stack([np.cos(ph) * np.sqrt(1 - c_**2), np.sin(ph) * np.sqrt(1 - c_**2), c_], 1)
for p in parts:
    n = vnormals(p["P"], tris(p["F"]))
    p["n"] = n
    ao = np.zeros(len(n))
    for i, (q, m) in enumerate(zip(p["P"], n)):
        a = np.array([1.0, 0, 0]) if abs(m[0]) < 0.8 else np.array([0, 1.0, 0])
        x = np.cross(m, a)
        x /= np.linalg.norm(x) + 1e-9
        y = np.cross(m, x)
        h = 0
        og = Vector(q + m * 0.03)
        for d in DIR:
            r = B.ray_cast(og, Vector(x * d[0] + y * d[1] + m * d[2]), 1.6)
            if r[0] is not None:
                h += 1 - (r[3] / 1.6) ** 0.7
        ao[i] = 1 - h / 26 * 1.15
    p["ao"] = np.clip(ao, 0, 1)
print("ao", time.time() - t0)
# ---- UV atlas for the outfit
O = [p for p in parts if p["mat"] == "outfit"]
me = bpy.data.meshes.new("o")
P = np.concatenate([p["P"] for p in O])
off = np.cumsum([0] + [len(p["P"]) for p in O])
F = [[i + a for i in q] for p, a in zip(O, off) for q in p["F"]]
me.from_pydata([tuple(q) for q in P], [], F)
me.validate(clean_customdata=False)
assert len(me.polygons) == len(F), (len(me.polygons), len(F))
uvl = me.uv_layers.new(name="UVMap")
ob = bpy.data.objects.new("o", me)
bpy.context.scene.collection.objects.link(ob)
bpy.context.view_layer.objects.active = ob
ob.select_set(True)
smart = []
li = 0
uvs = np.zeros((len(me.loops), 2))
fi = 0
ox = 0
for p in O:
    if p["uv"]:
        # physical size of the strip, long thin trims shortened so they pack
        q = p["F"][0]
        U = np.array(p["uv"][0])
        X = p["P"][q]
        lu = np.linalg.norm(X[1] - X[0]) / max(abs(U[1] - U[0]).max(), 1e-6)
        e2 = np.linalg.norm(X[2] - X[1]) / max(abs(U[2] - U[1]).max(), 1e-6)
        swap = abs(U[1] - U[0])[0] < abs(U[1] - U[0])[1]
        du, dv_ = (e2, lu) if swap else (lu, e2)
        cap = 5 if p["name"] not in ("shawl", "skirt", "tail") else 16
        sc = np.array([du, dv_])
        sc = np.minimum(sc, cap) * (1.25 if p["name"] in ("shawl", "tail") else 1)
    for q, u in zip(p["F"], p["uv"] or [None] * len(p["F"])):
        smart.append(u is None)
        for u1 in (u if u is not None else [[0, 0]] * len(q)):
            uvs[li] = np.array(u1) * (sc if u is not None else 1) + [ox if u is not None else 0, 0]
            li += 1
    ox += 40
uvl.data.foreach_set("uv", uvs.ravel())
for pl, s in zip(me.polygons, smart):
    pl.select = s
bpy.context.scene.tool_settings.use_uv_select_sync = False
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_mode(type="FACE")
bpy.ops.uv.smart_project(angle_limit=np.radians(62), island_margin=0.002, area_weight=0.3, scale_to_bounds=False)
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.uv.select_all(action="SELECT")
bpy.ops.uv.average_islands_scale()
bpy.ops.uv.pack_islands(margin=0.0025, rotate=True)
bpy.ops.object.mode_set(mode="OBJECT")
uvs = np.zeros(len(me.loops) * 2, "f4")
me.uv_layers[0].data.foreach_get("uv", uvs)
uvs = uvs.reshape(-1, 2)
print("uv range", uvs.min(0), uvs.max(0))
li = 0
for p in O:
    p["uvc"] = []
    for q in p["F"]:
        p["uvc"].append(uvs[li : li + len(q)].tolist())
        li += len(q)
for p in parts:
    if p["mat"] != "outfit":
        p["uvc"] = p["uv"]
# ---- texel attributes
At = []
Fc = []
pos_ = []
b_ = 0
for p in O:
    A = np.c_[p["P"], p["n"], np.full(len(p["P"]), p["pid"]), p["aux"], p["ao"]]
    for q, u in zip(p["F"], p["uvc"]):
        for k_ in range(1, len(q) - 1):
            for j in (0, k_, k_ + 1):
                pos_.append([u[j][0] * S, (1 - u[j][1]) * S, 0])
                At.append(A[q[j]])
pos_ = np.array(pos_)
At = np.array(At).reshape(-1, 3, 10)
ix = np.arange(len(pos_)).reshape(-1, 3)
Z, o_, ID = raster(pos_, ix, At, S, S)
m = ID >= 0
print("fill", m.mean())
np.savez("atlas_pack.npz" if PACK else "atlas.npz", o=o_.astype("f4"), m=m)
if not PACK:
    pickle.dump(
        dict(
            parts=parts,
            BN=BN,
            joints={n: long_legs(joint(n)) for n in [g[6:] for g in G if g.startswith("joint-")]},
            TAIL=TAIL,
            FR=FR,
        ),
        open("parts.pkl", "wb"),
    )
