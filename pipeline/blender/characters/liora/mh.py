import numpy as np, gzip, json, os

A = os.environ["LIORA_ANNY"] + "/anny/data/"
D = A + "mpfb2/"
FU = A + "faceunits01/targets/faceunits/"


def load_obj(p=D + "3dobjs/base.obj"):
    v = []
    vt = []
    groups = {}
    g = None
    faces = []
    ft = []
    fg = []
    for l in open(p):
        s = l.split()
        if not s:
            continue
        if s[0] == "v":
            v.append([float(a) for a in s[1:4]])
        elif s[0] == "vt":
            vt.append([float(a) for a in s[1:3]])
        elif s[0] == "g":
            g = s[1]
        elif s[0] == "f":
            q = [a.split("/") for a in s[1:]]
            faces.append([int(a[0]) - 1 for a in q])
            ft.append([int(a[1]) - 1 for a in q])
            fg.append(g)
    return np.array(v), np.array(vt), faces, ft, np.array(fg)


def target(name, n=19158):
    p = name if name.startswith("/") else D + "targets/" + name + ".target.gz"
    op = gzip.open if p.endswith("gz") else open
    d = np.zeros((n, 3))
    for l in op(p, "rt"):
        if l[0] == "#" or not l.strip():
            continue
        s = l.split()
        d[int(s[0])] = [float(a) for a in s[1:4]]
    return d


def fu(n):
    return target(FU + n + ".target")
