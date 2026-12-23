import pickle, bpy, sys, os
import numpy as np
from mathutils import Matrix, Vector, Quaternion
from mh import *

d = pickle.load(open("parts.pkl", "rb"))
parts, BN, J = d["parts"], d["BN"], d["joints"]
K = 0.0962
GY = min(p["P"][:, 1].min() for p in parts)


def T(P):
    P = np.asarray(P, float)
    return np.stack([P[..., 0] * K, -P[..., 2] * K, (P[..., 1] - GY) * K], -1)


bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.render.fps = 30
# ---------- armature
RIG = json.load(open(D + "rigs/standard/rig.game_engine.json"))
RIG = RIG.get("bones", RIG)
ad = bpy.data.armatures.new("Liora")
arm = bpy.data.objects.new("Liora", ad)
sc.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode="EDIT")
eb = ad.edit_bones


def nb(n, h, t, par, roll=0.0):
    b = eb.new(n)
    b.head = Vector(h)
    b.tail = Vector(t)
    b.roll = roll
    if par:
        b.parent = eb[par]


order = []
todo = list(RIG)
while todo:
    for k in list(todo):
        if RIG[k]["parent"] in ("",) + tuple(order):
            order.append(k)
            todo.remove(k)
for k in order:
    r = RIG[k]
    if k == "Root":
        nb(k, (0, 0, 0), (0, 0, 0.12), None)
        continue
    nb(k, T(J[r["head"]["cube_name"][6:]]), T(J[r["tail"]["cube_name"][6:]]), r["parent"], r["roll"])
FR, TL = [T(p) for p in d["FR"]], [T(p) for p in d["TAIL"]]
for nm, pts, par in (("fringe", FR, "head"), ("tail", TL, "spine_03")):
    for i in range(3):
        nb(f"{nm}_0{i+1}", pts[i], pts[i + 1], par if i == 0 else f"{nm}_0{i}")
# where the shared travel pack rides
back = T(np.array([0, 3.0, -0.95]))
nb("socket_back", back, back + np.array([0, 0, 0.1]), "spine_03")
bpy.ops.object.mode_set(mode="OBJECT")
for b in ad.bones:
    b.use_deform = True
# ---------- meshes


def shape_delta(kind):
    if kind == "blink":
        return 1.12 * (fu("eyeBlinkLeft") + fu("eyeBlinkRight"))
    if kind == "smile":
        return 0.75 * (fu("mouthSmileLeft") + fu("mouthSmileRight")) + 0.3 * (
            fu("cheekSquintLeft") + fu("cheekSquintRight")
        )
    if kind == "brow_up":
        return 0.9 * fu("browInnerUp") + 0.6 * (fu("browOuterUpLeft") + fu("browOuterUpRight"))
    if kind == "gaunt":
        o = 0.9 * target("head/head-fat-decr")
        for s in "lr":
            o = o + 1.0 * target(f"cheek/{s}-cheek-volume-decr") + 0.5 * target(f"cheek/{s}-cheek-inner-decr")
        return o


def face_shapes():
    """The creator's face sliders on her own head: the same names and the same
    targets as everybody's, see kit/shapes.py. {id: part -> offsets of its points}"""
    from scipy.spatial import cKDTree

    import shapes
    from heads import liora

    z = np.load("shape.npz")
    V, size = z["V"], float(z["scale"]) * 1.085
    _, moved = shapes.faces_offsets(lambda extra: liora(extra) * size, V)
    head = next(p for p in parts if "src" in p)["src"]
    tree = cKDTree(V[head])
    out = {}
    for id_, (D, eye) in moved.items():

        def of(p, D=D, eye=eye, id_=id_):
            if "src" in p:
                return D[p["src"]]
            if p["name"].startswith("eye_"):
                e = eye[p["name"][-1]]
                c = (p["P"].min(0) + p["P"].max(0)) / 2
                r = np.ptp(p["P"][:, 0]) / 2
                return np.array(e[:3]) + (p["P"] - c) * e[3] / r
            if p["w"][:, BN.index("head")].max() < 0.5 or p["mat"] == "outfit":
                return np.zeros_like(p["P"])
            fine = p["name"] in ("lash", "mouth")
            if not fine and id_.startswith(("eye", "nose", "mouth", "lip", "ear")):
                return np.zeros_like(p["P"])  # hair minds the skull, not the features
            return shapes.carried(p["P"], D[head], tree, 4 if fine else 10)

        out[id_] = of
    return out


SHAPES = face_shapes()


def build(name, mat, ps, keys=False, sharp=None):
    P = np.concatenate([p["P"] for p in ps])
    off = np.cumsum([0] + [len(p["P"]) for p in ps])
    F = [[i + o for i in q] for p, o in zip(ps, off) for q in p["F"]]
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(q) for q in T(P)], [], F)
    assert len(me.polygons) == len(F)
    uv = me.uv_layers.new(name="UVMap")
    U = np.array([c for p in ps for q in p["uvc"] for c in q], "f4")
    assert len(U) == len(me.loops)
    uv.data.foreach_set("uv", U.ravel())
    ca = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    C = []
    for p in ps:
        n = len(p["P"])
        g = {4: 1.0, 10: 0.5, 5: 0.8, 2: 0.25, 8: 0.1}.get(p["pid"], 0.0)
        if mat == "hair":
            g = 0.0
        C.append(np.c_[np.full(n, p["organic"]), np.full(n, g), p["ao"], np.ones(n)])
    ca.data.foreach_set("color", np.concatenate(C).astype("f4").ravel())
    me.color_attributes.active_color = ca
    me.color_attributes.render_color_index = 0
    for q in me.polygons:
        q.use_smooth = True
    if sharp:
        me.set_sharp_from_angle(angle=np.radians(sharp))
    m = bpy.data.materials.new("liora_" + mat)
    me.materials.append(m)
    ob = bpy.data.objects.new(name, me)
    sc.collection.objects.link(ob)
    ob.parent = arm
    W = np.concatenate([p["w"] for p in ps])
    top = np.sort(W, 1)[:, -4][:, None]
    W = np.where(W >= np.maximum(top, 0.004), W, 0)
    W /= W.sum(1, keepdims=True)
    for b in range(len(BN)):
        ix = np.nonzero(W[:, b])[0]
        if len(ix):
            vg = ob.vertex_groups.new(name=BN[b])
            for i in ix:
                vg.add([int(i)], float(W[i, b]), "REPLACE")
    md = ob.modifiers.new("Armature", "ARMATURE")
    md.object = arm
    moves = {} if mat == "outfit" else {k: np.concatenate([of(p) for p in ps]) for k, of in SHAPES.items()}
    moves = {k: m for k, m in moves.items() if np.abs(m).max() > 0.005}
    if keys or moves:
        ob.shape_key_add(name="Basis")
    if keys:
        src = ps[0]["src"]
        for k in ("blink", "smile", "brow_up", "gaunt"):
            dl = shape_delta(k)[src]
            dl = np.r_[dl, np.zeros((len(P) - len(dl), 3))]
            kb = ob.shape_key_add(name=k)
            Q = T(P + dl)
            kb.data.foreach_set("co", Q.astype("f4").ravel())
    for k, m in moves.items():
        ob.shape_key_add(name=k).data.foreach_set("co", T(P + m).astype("f4").ravel())
    print(name, len(P), "points,", len(moves), "face sliders,", sum(len(q) - 2 for q in F), "tris")
    return ob


by = lambda m: [p for p in parts if p["mat"] == m]
build("Head", "head", by("head"), True)
build("Outfit", "outfit", by("outfit"), sharp=58)
build("Hair", "hair", by("hair"))
build("Eyes", "eyes", by("eyes"))
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "anim.py")).read())  # shares this file's armature
out = sys.argv[1] if len(sys.argv) > 1 else "liora.glb"
bpy.ops.export_scene.gltf(
    filepath=out,
    export_format="GLB",
    export_yup=True,
    export_apply=False,
    export_animations=True,
    export_animation_mode="ACTIONS",
    export_force_sampling=True,
    export_optimize_animation_size=True,
    export_vertex_color="ACTIVE",
    export_all_vertex_colors=False,
    export_morph=True,
    export_morph_normal=False,
    export_skins=True,
    export_all_influences=False,
    export_materials="EXPORT",
    export_def_bones=False,
)
print(os.path.getsize(out))
