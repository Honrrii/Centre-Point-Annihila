"""Lays out one room for every address in pipeline/region/households.py.

Each room starts from the shell its building notes in SHELLS (inner size, doors,
windows, chimney) and is filled by a small, seeded composer: things stand along
the walls or, for tables, in the open; nothing covers a door, tall things stay
off the windows, and after every piece a flood fill from the door checks that a
broad body still reaches everything placed so far. What does not fit is left out
and printed, never squeezed in.

region_kit.py calls furnish_homes(); the notes go to interiors.json.
"""
import heapq
import math
import multiprocessing
import os
import random
import sys
import zlib

import numpy as np
from scipy.ndimage import binary_dilation, distance_transform_edt, label

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "region"))
import plan  # noqa: E402
from household import *  # noqa: E402,F403
from households import FURNISHED, HOUSES  # noqa: E402
from kit_town import SHELLS  # noqa: E402
import old_village  # noqa: E402

LISTS = {"wf": plan.WATERFRONT_BUILDINGS, "aq": plan.QUARTER_BUILDINGS, "up": plan.UPPER_BUILDINGS, "fm": plan.FARM_BUILDINGS, "wd": plan.WILDS_BUILDINGS}
CELL, BODY = .1, .36  # the walking test: grid step, half the width of a broad body
SMALL = {"dwarf", "otter", "goblin", "mushroom"}
BROAD = {"bear", "cattle", "deer", "dragonborn", "orc", "ram", "construct"}
QUILTS = [TEAL, (.62, .3, .24), (.34, .42, .56), (.52, .5, .28), (.5, .34, .48), (.72, .56, .3), (.3, .46, .38)]
RUGS = [(RED, OCHRE), (TEAL, OCHRE), ((.36, .3, .46), CREAM), ((.3, .42, .34), CREAM), ((.62, .42, .24), (.3, .24, .2)), ((.26, .36, .5), OCHRE)]


# What fills a room once everything asked for stands in it. OPEN: free of the walls.
OPEN = {"nook": (3.0, 1.5), "display": (1.7, .85), "supper": (1.9, 2.6)}
FILL = {
    "home": ["nook", "plant", "low_books", "bench", "shelf_pots", "nook", "plant", "crates", "shelf_books", "sacks", "low_jars"],
    "lodging": ["nook", "plant", "bench", "nook", "low_books", "drawers", "plant", "shelf_loaves"],
    "shop": ["display", "display", "display", "crates", "barrels", "shelf_pots", "display", "bench"],
    "work": ["display", "crates", "display", "barrels", "shelf_tools"],
    "tavern": ["supper", "nook", "supper", "barrels", "supper", "plant", "crates", "supper"],
    "guard": ["supper", "crates", "bench", "barrels", "nook", "shelf_boots", "bench"],
    "civic": ["display", "nook", "display", "bench", "plant", "display", "shelf_books", "bench", "nook", "plant"],
    "store": ["sacks", "crates", "barrels"],
}
WARES = {"wf18": ["cloths", "ropes"], "wf19": ["loaves", "pots", "cloths", "boots"], "wf20": ["oddments", "gems", "helmets", "books"],
         "up12": ["clocks", "oddments"], "up24": ["maps", "gems", "oddments"], "up26": ["maps", "books"], "up27": ["pots", "cloths", "bottles"]}
CHAMBER = ("bed", "wardrobe", "washstand", "drawers", "trunk", "bunk")
LIVING = ("kitchen", "dresser", "stove", "bench")


def nook(p, i):
    """Two chairs turned to each other over a small table, on a rug of their own."""
    a, b = RUGS[(i + 2) % len(RUGS)]
    rug(p, 0, .75, 3.0, 2.1, 0, a, b)
    for s in (-1, 1):
        with p.at(s * 1.45, 0, .75, -s * 90):
            armchair(p, (RED, (.26, .4, .5), (.36, .42, .3), (.5, .36, .22))[i % 4])
    table(p, 0, .75, .6, .6, FLOOR, 0, .55)
    p.solid((0, .4, .75), (.6, .6, .6))
    mug(p, -.14, FLOOR + .58, .7)
    candle(p, .12, FLOOR + .58, .85)
    p.light((0, 1.2, .75), .4, 4)


def display(p, goods):
    """A table of wares to walk round."""
    table(p, 0, .42, 1.7, .8, FLOOR, 0, .8)
    p.box((0, FLOOR + .815, .42), (.6, .012, .84), CLOTH, p.quilt)
    for i in range(3):
        goods(p, -.55 + i * .55, FLOOR + .83, .42, i)
    p.solid((0, .5, .42), (1.7, .9, .8))


def residents():
    """home -> [(name, species, age, ties)]"""
    out = {}
    with open(os.path.join(os.path.dirname(plan.__file__), "residents.txt")) as f:
        for line in f:
            if line.strip() and not line.startswith("#"):
                c = line.rstrip("\n").split("|")
                out.setdefault(c[4], []).append((c[0], c[1], int(c[3]), c[11]))
    return out


def keepers():
    """address -> who works there, first post first"""
    out = {}
    with open(os.path.join(os.path.dirname(plan.__file__), "residents.txt")) as f:
        for line in f:
            if line.strip() and not line.startswith("#"):
                c = line.split("|")
                if ":" in c[7] and not c[7].startswith("p:"):
                    out.setdefault(c[7].split(":")[0], []).append(c[0])
    return out


def size_of(species, age):
    if age < 14:
        return "small"
    return "broad" if species in BROAD else "small" if species in SMALL else "mid"


class Layout:
    """The floor of one room: what stands where and whether it can be walked."""

    def __init__(self, shell, seed):
        self.s, self.R = shell, random.Random(seed)
        self.X, self.Z = shell["X"], shell["Z"]
        self.nx, self.nz = int(round(self.X * 2 / CELL)), int(round(self.Z * 2 / CELL))
        self.gx = -self.X + (np.arange(self.nx) + .5) * CELL
        self.gz = -self.Z + (np.arange(self.nz) + .5) * CELL
        self.full = np.zeros((self.nz, self.nx), bool)   # stands on the floor
        self.kept = np.zeros((self.nz, self.nx), bool)   # must stay free
        self.goals, self.walls, self.hung, self.split = [], [], {}, None
        for k, (x, z, yaw, W) in sides(self.X * 2, self.Z * 2).items():
            holes = shell["holes"].get(k, [])
            # seen from inside, along the wall runs the other way
            self.walls.append((x, z, yaw + 180, W, [(-h[0], h[1], h[2], h[3], len(h) > 4) for h in holes]))
            for h in holes:
                if len(h) > 4:
                    cx, cz = self.on(x, z, yaw, h[0], -.75)
                    self.keep(cx, cz, h[1] + .3, 1.5, yaw)
                    self.door = self.on(x, z, yaw, h[0], -.45)

    @staticmethod
    def on(x, z, yaw, a, b):
        t = math.radians(yaw)
        return x + a * math.cos(t) + b * math.sin(t), z - a * math.sin(t) + b * math.cos(t)

    def cells(self, cx, cz, w, d, yaw):
        t = math.radians(yaw)
        dx, dz = self.gx[None, :] - cx, self.gz[:, None] - cz
        lx, lz = dx * math.cos(t) - dz * math.sin(t), dx * math.sin(t) + dz * math.cos(t)
        return (np.abs(lx) <= w / 2 + 1e-6) & (np.abs(lz) <= d / 2 + 1e-6)

    def keep(self, *a):
        self.kept |= self.cells(*a)

    def inside(self, cx, cz, w, d, yaw):
        t = math.radians(yaw)
        ex, ez = abs(w * math.cos(t)) + abs(d * math.sin(t)), abs(w * math.sin(t)) + abs(d * math.cos(t))
        return abs(cx) + ex / 2 <= self.X + .02 and abs(cz) + ez / 2 <= self.Z + .02

    def reach(self, full):
        r = int(round(BODY / CELL))
        yy, xx = np.mgrid[-r:r + 1, -r:r + 1]
        edge = np.pad(full, r, constant_values=True)
        free = ~binary_dilation(edge, xx * xx + yy * yy <= r * r + 1)[r:-r, r:-r]
        ids, _ = label(free, np.ones((3, 3)))
        i, j = int((self.door[1] + self.Z) / CELL), int((self.door[0] + self.X) / CELL)
        i, j = min(max(i, r), self.nz - r - 1), min(max(j, r), self.nx - r - 1)
        # the doorway itself is walked through: start from the first free cell inside it
        near = np.argwhere(ids > 0)
        if not len(near):
            return None
        k = near[np.argmin(((near - (i, j)) ** 2).sum(1))]
        return ids == ids[tuple(k)]

    def reachable(self, full, goals):
        got = self.reach(full)
        if got is None:
            return False
        for x, z in goals:
            near = (self.gx[None, :] - x) ** 2 + (self.gz[:, None] - z) ** 2 < .3 ** 2
            if not (got & near).any():
                return False
        return True

    def try_at(self, x, z, yaw, w, d, front, goal=None):
        """Back edge middle at x, z, facing yaw."""
        cx, cz = self.on(x, z, yaw, 0, d / 2)
        if not self.inside(cx, cz, w, d, yaw):
            return None
        me = self.cells(cx, cz, w, d, yaw)
        if (me & (self.full | self.kept)).any():
            return None
        if front:
            fx, fz = self.on(x, z, yaw, 0, d + front / 2)
            if not self.inside(fx, fz, w * .6, front, yaw) or (self.cells(fx, fz, w * .6, front, yaw) & self.full).any():
                return None
        g = goal or self.on(x, z, yaw, 0, d + max(front * .6, .42))
        goals = self.goals + [g]
        full = self.full | me
        if not self.reachable(full, goals if front else self.goals):
            return None
        self.full, self.goals = full, goals if front else self.goals
        if front:
            self.kept |= self.cells(*self.on(x, z, yaw, 0, d + front * .5), w * .6, front, yaw)
        return x, z, yaw

    def divide(self):
        """Splits a long room in two with a timbered wall and a wide opening in it:
        the bed chamber lies on the side away from the door."""
        blocked = [(h[0] if k == "f" else -h[0], h[1]) for k in "fb" for h in self.s["holes"].get(k, [])]
        c = [x for x in np.arange(-self.X + 3.4, self.X - 3.3, .1)
             if all(abs(x - a) > w / 2 + .45 for a, w in blocked) and abs(x - self.door[0]) > 1.5]
        if not c:
            return
        x = min(c, key=lambda v: abs(abs(v) - self.X * .3) + self.R.random() * .3)
        gap = self.R.choice((-.8, 0, .8))
        self.split = (float(x), gap, 1 if self.door[0] > x else -1)
        self.keep(x, gap, 2.4, 1.6, 0)
        for a, b in ((-self.Z, gap - .9), (gap + .9, self.Z)):
            self.full |= self.cells(x, (a + b) / 2, .2, b - a, 0)
            for s in (-1, 1):
                self.walls.append((x + s * .1, (a + b) / 2, s * 90, b - a, []))

    def side(self, x):
        """0 where the door is, 1 in the chamber beyond the dividing wall."""
        return 0 if not self.split or (x - self.split[0]) * self.split[2] > 0 else 1

    def wall_places(self, w, h, low=0.0):
        """(wall, along) free of doors, and of windows if tall."""
        out = []
        for i, (x, z, yaw, W, holes) in enumerate(self.walls):
            a = -W / 2 + w / 2 + .06
            while a <= W / 2 - w / 2 - .06:
                if all(abs(a - q[0]) > (w + q[1]) / 2 + .12 for q in holes if q[4] or (h > q[2] + .05 and low < q[3])):
                    out.append((i, a))
                a += .15
        return out

    def by_wall(self, w, d, h, front, prefer=None, side=None):
        spots = self.wall_places(w, h)
        def cost(c):
            i, a = c
            x, z, yaw, W, _ = self.walls[i]
            corner = min(W / 2 - abs(a) - w / 2, 1.2)
            snug = corner
            px, pz = self.on(x, z, yaw, a, d / 2)
            m = self.cells(px, pz, w + .3, d, yaw)
            if (m & self.full).any():
                snug = 0
            wrong = 4 if side is not None and self.side(px) != side else 0
            return wrong + snug * .8 + self.R.random() * .9 + (0 if prefer is None else abs(prefer[1] - a) + (0 if prefer[0] == i else 9))
        for i, a in sorted(spots, key=cost)[:90]:
            x, z, yaw, _, _ = self.walls[i]
            q = self.try_at(*self.on(x, z, yaw, a, 0), yaw, w, d, front)
            if q:
                for k in range(int(w / .1)):   # nothing hangs behind tall things
                    if h > 1.3:
                        self.hung.setdefault(i, []).append((a, w))
                        break
                return q
        return None

    def in_open(self, w, d, room=False):
        """A table with a way round it, as near the middle as it will go, or with
        `room` wherever the floor is emptiest."""
        c = [(x, z, yaw) for yaw in (0, 90) for x in np.arange(-self.X + .8, self.X - .7, .2) for z in np.arange(-self.Z + .8, self.Z - .7, .2)]
        if room:
            clear = distance_transform_edt(np.pad(~self.full, 1))[1:-1, 1:-1] * CELL
            c = [q for q in c if clear[int((q[1] + self.Z) / CELL), int((q[0] + self.X) / CELL)] > min(w, d) / 2 + .5]
            c.sort(key=lambda q: -clear[int((q[1] + self.Z) / CELL), int((q[0] + self.X) / CELL)] + self.R.random() * .5)
        else:
            c.sort(key=lambda q: abs(q[0]) + abs(q[1]) + self.R.random() * 1.6 + 5 * self.side(q[0]))
        for x, z, yaw in c[:220]:
            bx, bz = self.on(x, z, yaw, 0, -d / 2)
            t = self.on(x, z, yaw, w / 2 + .5, 0)
            q = self.try_at(bx, bz, yaw, w, d, 0)
            if q:
                if self.reachable(self.full, self.goals + [t]):
                    self.goals.append(t)
                    return q
                self.full &= ~self.cells(x, z, w, d, yaw)
        return None

    def hang(self, w):
        for i, a in sorted(self.wall_places(w, 2.4, 1.2), key=lambda c: self.R.random()):
            if all(abs(a - b) > (w + v) / 2 for b, v in self.hung.get(i, [])):
                self.hung.setdefault(i, []).append((a, w))
                x, z, yaw, _, _ = self.walls[i]
                return (*self.on(x, z, yaw, a, 0), yaw)
        return None

def ways_in(lay, spots, cx, cz):
    """For each spot the corners of the walk there from inside the door, on the
    .1 m floor plan: residents follow these, so furniture is never walked through."""
    free = lay.reach(lay.full)
    cost, came = np.full(free.shape, np.inf), {}
    near = np.argwhere(free)
    cell = lambda x, z: tuple(near[np.argmin((near[:, 0] - (z + lay.Z) / CELL + .5) ** 2 + (near[:, 1] - (x + lay.X) / CELL + .5) ** 2)])
    start = cell(*lay.door)
    cost[start] = 0
    heap = [(0.0, start)]
    while heap:
        c, q = heapq.heappop(heap)
        if c > cost[q]:
            continue
        for di in (-1, 0, 1):
            for dj in (-1, 0, 1):
                n = (q[0] + di, q[1] + dj)
                if 0 <= n[0] < free.shape[0] and 0 <= n[1] < free.shape[1] and free[n]:
                    e = c + math.hypot(di, dj)
                    if e < cost[n] - 1e-9:
                        cost[n], came[n] = e, q
                        heapq.heappush(heap, (e, n))

    def clear(a, b):
        n = int(max(abs(a[0] - b[0]), abs(a[1] - b[1])) * 2) + 1
        return all(free[round(a[0] + (b[0] - a[0]) * i / n), round(a[1] + (b[1] - a[1]) * i / n)] for i in range(n + 1))

    out = []
    for s in spots:
        q = cell(s[1] - cx, s[3] - cz)
        walk = [q]
        while walk[-1] in came:
            walk.append(came[walk[-1]])
        walk.reverse()
        line, i = [walk[0]], 0
        while i < len(walk) - 1:
            j = next(k for k in range(len(walk) - 1, i, -1) if k == i + 1 or clear(walk[i], walk[k]))
            line.append(walk[j])
            i = j
        out.append([[round(float(lay.gx[b]) + cx, 2), round(float(lay.gz[a]) + cz, 2)] for a, b in line])
    return out


def plan_items(entry, people, X, Z, hearth):
    """What stands in this room, most needed first."""
    want = list(entry["has"])
    if entry.get("kind", "home") != "home":
        return want
    out, beds, left = ["hearth" if hearth else "stove", entry["note"][0]], [], list(people)
    while left:
        name, species, age, ties = left.pop(0)
        mate = next((q for q in left if f"spouse:{q[0]}" in ties or f"spouse:{name}" in q[3]), None)
        if mate:
            left.remove(mate)
            beds.append("bed_two")
        elif species == "dragonborn" and age >= 14:
            beds.append("bed_round")
        else:
            beds.append("bed_" + size_of(species, age))
    if len(people) > 2:  # a full house: the others sleep under the roof
        out.append("loft")
        if X * Z < 18:
            beds = beds[:1]
    if X * Z < 4.5:  # a cottage of one small room: the bed first, and no more than fits
        return beds + [entry["note"][0], "stove", "supper"] + [w for w in want if w != entry["note"][0]] + ["trunk", "plant", "kitchen"]
    want.remove(entry["note"][0]) if entry["note"][0] in want else None
    out += beds + ["supper", "kitchen"] + want[:2] + ["trunk"] + want[2:4] + ["wardrobe", "washstand"] + want[4:] + ["dresser", "drawers", "plant", "bench"]
    return [w for i, w in enumerate(out) if w not in ("stove", "kitchen") or w not in out[:i]]


def arrange(addr, entry, shell, people, turn_):
    """One attempt at the room: what goes where, and how much was lost."""
    lay = Layout(shell, zlib.crc32(addr.encode()) + turn_ * 7919)
    if lay.X > 5.5 and entry.get("kind", "home") in ("home", "lodging", "guard", "vacant"):
        lay.divide()
    sizes = [size_of(q[1], q[2]) for q in people][:4] or ["mid", "broad", "small", "mid"]
    sizes += ["mid"] * (2 - len(sizes))
    put, missing, cost = [], [], 0.0
    if entry.get("counter"):  # across the back, the keeper behind it
        w = min(3.0, lay.X)
        for x in (0, .8, -.8, 1.6, -1.6):
            z = -lay.Z + 1.95
            if lay.try_at(x, z - .35, 0, w, .7, 1.1):
                back_ = (x - w * .1, z - .72)
                if lay.reachable(lay.full, lay.goals + [back_]):
                    lay.goals.append(back_)
                    lay.keep(x, z - .85, w, .9, 0)
                    put.append(("counter", x, z, 0, w))
                    break
                lay.full &= ~lay.cells(x, z, w, .7, 0)
        else:
            missing.append("counter")
            cost += 50
    items = plan_items(entry, people, lay.X, lay.Z, shell["hearth"])
    for n, item in enumerate(items):
        q, prefer = None, None
        if item == "hearth" and shell["hearth"]:
            side, a = shell["hearth"]
            prefer = (list(sides(1, 1)).index(side), -a if side in "fl" else a)
        if item == "supper":
            for some in (sizes, sizes[:2]):
                q = q or lay.in_open(1.9 if len(some) > 2 else 1.4, 2.6)
                if q:
                    put.append(("supper", *q, some))
                    break
            if not q and (q := lay.by_wall(*ITEMS["supper_wall"][1:])):
                put.append(("supper_wall", *q, None))
        elif item == "supper2":
            q = lay.in_open(1.4, 2.6)
            if q:
                put.append(("supper", *q, ("mid", "broad")))
        else:
            _, w, d, h, front = ITEMS[item]
            q = lay.by_wall(w, d, h, front, prefer, 1 if item.startswith(CHAMBER) else 0 if item in LIVING else None)
            if q:
                put.append((item, *q, None))
        if not q:
            missing.append(item)
            cost += 40 if n < 4 or item == entry["note"][0] else 6 if n < 9 else 1
    hung = [(item, *q) for item in entry["wall"] if (q := lay.hang(WALL[item][1]))]
    return cost, put, missing, hung, lay


def fill(lay, entry, put):
    """Lived-in rooms are not empty in the middle: adds to the best plan until a
    good third of the floor is taken."""
    more = FILL.get(entry.get("kind", "home"), [])
    for item in [] if entry.get("bare") or entry.get("small") else more:
        if lay.full.mean() > (.34 if lay.X * lay.Z < 16 else .3):
            break
        if item in OPEN:
            w, d = OPEN[item]
            q = lay.in_open(w, d, True)
        else:
            _, w, d, h, front = ITEMS[item]
            q = lay.by_wall(w, d, h, front)
        if q:
            put.append((item, *q, ("mid", "broad", "small", "mid")))


def best(job):
    addr, entry, shell, people = job
    got = None
    for t in range(14):
        a = arrange(addr, entry, shell, people, t)
        if got is None or a[0] < got[0]:
            got = a
    fill(got[4], entry, got[1])
    return got


def partition(p, lay):
    x, gap, _ = lay.split
    h, top_ = lay.s["h"], min(2.7, lay.s["h"] - .3)
    for a, b in ((-lay.Z, gap - .9), (gap + .9, lay.Z)):
        p.box((x, (h + FLOOR) / 2, (a + b) / 2), (.14, h - FLOOR, b - a), PLASTER, (.84, .8, .74), grime=.1)
        p.box((x, FLOOR + .5, (a + b) / 2), (.18, 1.0, b - a), BOARDS, (.34, .42, .44), along=1, vary=.03)
        p.box((x, FLOOR + 1.03, (a + b) / 2), (.24, .08, b - a), TIMBER, OLD_OAK, along=2)
        p.solid((x, h / 2, (a + b) / 2), (.2, h, b - a))
    p.box((x, (h + top_) / 2, gap), (.14, h - top_, 1.8), PLASTER, (.84, .8, .74), grime=.1)
    for s in (-1, 1):
        p.box((x, (top_ + FLOOR) / 2, gap + s * .9), (.24, top_ - FLOOR, .18), TIMBER, OLD_OAK, along=1)
        p.beam((x, top_ - .5, gap + s * .85), (x, top_ - .05, gap + s * .4), .12, .14)
    p.box((x, top_, gap), (.26, .22, 2.3), TIMBER, OLD_OAK, along=2)


def draw(addr, entry, shell, people, plan_):
    seed = zlib.crc32(addr.encode())
    _, put, missing, hung, lay = plan_
    p = Piece(f"room_{addr}", seed % 9973)
    p.ceiling, p.quilt = shell["h"], QUILTS[seed % len(QUILTS)]
    cx, y, cz = shell.get("at", (0, 0, 0))
    note = None
    goods = on_top(SHELF[{"wf19": "loaves", "wf20": "gems", "up12": "clocks"}.get(addr, "pots")]) if entry.get("kind") == "shop" else (lambda p, x, y, z, i: mug(p, x, y, z))
    for item, x, z, yaw, more in put:
        with p.at(cx + x, y, cz + z, yaw):
            if item == "counter":
                counter(p, 0, 0, more, 0, goods=goods)
            elif item == "supper":
                supper(p, more)
            elif item == "nook":
                nook(p, seed + int(x * 10))
            elif item == "display":
                display(p, on_top(SHELF[WARES[addr][int(abs(x) * 7 + abs(z) * 5) % len(WARES[addr])]]) if addr in WARES else goods)
            else:
                ITEMS[item][0](p)
            if entry["note"][0] == item and note is None:
                note = p._world((.3, 1.0, ITEMS[item][2]))
    for item, x, z, yaw in hung:
        with p.at(cx + x, y, cz + z, yaw):
            WALL[item][0](p)
    with p.at(cx, y, cz):
        if lay.split:
            partition(p, lay)
        laid = lay.full.copy()
        for x, z, yaw in [q[1:4] for q in put if q[0] == "nook"]:
            laid |= lay.cells(*lay.on(x, z, yaw, 0, .75), 3.0, 2.1, yaw)
        for n in range(0 if entry.get("bare") or entry.get("kind") == "store" or addr in ("ov2", "ov9", "ov10", "wf24") else 1 if lay.X * lay.Z < 16 else 2):  # rugs where there is floor to show them
            edge = RUGS[(seed // 7 + n) % len(RUGS)]
            for w, d in ((4.4, 2.8), (3.2, 2.2), (2.4, 1.6), (1.6, 1.1)):
                spot = next(((x, z) for x in sorted(np.arange(-lay.X + 1, lay.X - .9, .3), key=abs) for z in sorted(np.arange(-lay.Z + 1, lay.Z - .9, .3), key=abs)
                             if lay.inside(x, z, w, d, 0) and (lay.cells(x, z, w, d, 0) & laid).sum() < .22 * (w * d / CELL ** 2)), None)
                if spot:
                    rug(p, *spot, w, d, 0, *edge)
                    laid |= lay.cells(*spot, w + .3, d + .3, 0)
                    break
        n = 2 if lay.X > 4.4 else 1
        for i in range(n):
            lamp_hang(p, (i - (n - 1) / 2) * lay.X, 0, shell["h"], .75)
    info = {k: v for k, v in p.info.items() if v}
    info["door"] = [round(cx + lay.door[0], 2), y, round(cz + lay.door[1], 2)]
    info["bounds"] = [cx, y, cz, shell["X"], shell["Z"], shell["h"]]
    info["ways"] = ways_in(lay, p.info["spots"], cx, cz)
    if note:
        info["note"] = [*note, entry["note"][1]]
    else:
        missing.append("NOTE beside " + entry["note"][0])
    if missing:
        print(f"  room {addr} ({entry['title']}): left out {', '.join(missing)}")
    return p, info


def shell_of(addr):
    if addr[:2] == "ov":
        piece, *_, part = old_village.PLACES[addr]
        return old_village.SHELLS[piece + ("+" + part if part else "")]
    return SHELLS[LISTS[addr[:2]][int(addr[2:])][0]]


def furnish_homes():
    """Draws every room_<address>; returns what interiors.json says of each address."""
    folk, posts, out = residents(), keepers(), {}
    who = lambda a, e: folk.get(a, []) or [(n, "human", 30, "") for n in e.get("folk", [])]
    jobs = [(a, e, shell_of(a), who(a, e)) for a, e in HOUSES.items()]
    with multiprocessing.get_context("fork").Pool() as pool:
        plans = pool.map(best, jobs, 2)
    for (addr, entry, shell, people), plan_ in zip(jobs, plans):
        p, info = draw(addr, entry, shell, people, plan_)
        out[addr] = dict(title=entry["title"], kind=entry.get("kind", "home"), hours=list(entry.get("hours", (0, 24))), mesh=p.name,
                         owners=[q[0] for q in people], keepers=posts.get(addr, []), **info)
    for addr, (title, kind, hours) in FURNISHED.items():
        out[addr] = dict(title=title, kind=kind, hours=list(hours), owners=[q[0] for q in folk.get(addr, [])], keepers=posts.get(addr, []))
    for addr, h in out.items():
        if addr[:2] == "ov":  # stands where surroundings.gd puts it, not in the region's lists
            piece, x, y, z, yaw, part = old_village.PLACES[addr]
            key = piece + ("+" + part if part else "")
            h.update(piece=piece, place=[x, y, z, yaw], shell=old_village.SHELLS[key]["mesh"], doors=old_village.doors(key))
        else:
            h.update(piece=LISTS[addr[:2]][int(addr[2:])][0], at=list(LISTS[addr[:2]][int(addr[2:])][1:3]))
    return out
