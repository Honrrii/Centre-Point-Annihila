"""Plans the days of Greater Bellhaven's residents.

Reads residents.txt (who they are), the masterplan and the building kit (where
things stand), then works out where everyone is at every minute and the walk
between each pair of places, over a walkable map with walls, furniture, stairs,
piers and bridges in it. The game only has to look a person up by the clock, so
someone two districts away costs nothing and still arrives on time.

    python3 pipeline/region/people_plan.py /tmp/region
"""
import json, math, os, random, sys
from collections import Counter, defaultdict

import numpy as np
from numba import njit

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import plan

WORK = sys.argv[1] if len(sys.argv) > 1 else "/tmp/region"
ROOT = os.path.join(HERE, "..", "..", "game")
OUT = os.path.join(ROOT, "world/bellhaven/region/baked/residents.json")
KIT = json.load(open(os.path.join(ROOT, "assets/bellhaven/region/region_kit.json")))
CELL, REACH = .5, .3          # grid step; half a body's width kept from walls
SECONDS_PER_MINUTE = 2.0      # Game.seconds_per_minute
X0, Z0 = plan.X0, plan.Z0
W, D = int((plan.X1 - X0) / CELL), int((plan.Z1 - Z0) / CELL)

# Codex numbers Honri approved on 22 Dec 2026 as a direction, not a quota.
TARGET = {"human": 24, "elf": 14, "dwarf": 12, "lynx": 10, "otter": 9, "strixis": 8, "wolf": 8, "deer": 7, "cattle": 6, "bear": 5,
          "dragonborn": 5, "estuary": 6, "less common": 6}
VILLAGE = 5                   # Mina, Jo, Nell, Iva and Orren, all human, keep their own code
ROOMS = json.load(open(os.path.join(ROOT, "assets/bellhaven/region/interiors.json")))  # one furnished room per address
PLATFORMS = ("grand_bridge", "pier", "footbridge", "stair_", "stilt_home", "quay")


def turn(x, z, yaw):
    a = math.radians(yaw)
    return x * math.cos(a) + z * math.sin(a), -x * math.sin(a) + z * math.cos(a)


# --- The walkable map -----------------------------------------------------------------------

def solids():
    places = json.load(open(os.path.join(WORK, "places.json")))
    rows = [(b["piece"], *b["at"], b["yaw"], 1.0) for b in places["buildings"]]
    rows += [(p[0], p[1], p[2], p[3], p[4], p[5]) for p in places["props"]]
    for piece, x, y, z, yaw, scale in rows:
        for s in KIT[piece].get("solids", []) + KIT[piece].get("in_solids", []):
            dx, dz = turn(s[0] * scale, s[2] * scale, yaw)
            yield piece, x + dx, y + s[1] * scale, z + dz, s[3] * scale, s[4] * scale, s[5] * scale, yaw + s[6], s[7]


def patch(x, z, w, d, yaw, grow):
    """Grid cells under a turned rectangle, with their local coordinates."""
    r = math.hypot(w, d) / 2 + grow + CELL
    i0, i1 = max(0, int((x - r - X0) / CELL)), min(W, int((x + r - X0) / CELL) + 1)
    j0, j1 = max(0, int((z - r - Z0) / CELL)), min(D, int((z + r - Z0) / CELL) + 1)
    if i0 >= i1 or j0 >= j1:
        return None
    gx, gz = np.meshgrid(X0 + (np.arange(i0, i1) + .5) * CELL - x, Z0 + (np.arange(j0, j1) + .5) * CELL - z)
    a = math.radians(yaw)
    lx, lz = gx * math.cos(a) - gz * math.sin(a), gx * math.sin(a) + gz * math.cos(a)
    return (slice(j0, j1), slice(i0, i1)), lx, lz


def walkable():
    f = np.load(os.path.join(WORK, "fields.npz"))
    at = lambda name: _bilinear(f[name])
    floor, slope, road = at("h"), at("slope"), at("road")
    land = floor.copy()
    built = np.zeros((D, W), bool)
    boxes = sorted(solids(), key=lambda s: s[2])
    for piece, x, y, z, w, h, d, yaw, tilt in boxes:       # floors first
        deck = piece.startswith(PLATFORMS)
        if h > 1.05 or min(w, d) < 1.1:
            continue
        got = patch(x, z, w, d, yaw, .1)
        if got is None:
            continue
        s, lx, lz = got
        t = math.radians(tilt)
        top = y + h / 2 / math.cos(t) - lz * math.tan(t)
        under = (abs(lx) < w / 2 + .1) & (abs(lz) < d / 2 * math.cos(t) + .1)
        step = top - floor[s]
        ok = under & (step > -.02) & ((step < .62) | (deck & (step < 60)))
        if not deck and not (abs(h - .52) < .03 or h < .3):
            ok &= False
        floor[s] = np.where(ok, np.maximum(floor[s], top), floor[s])
        built[s] |= ok
    shut = np.zeros((D, W), bool)
    for piece, x, y, z, w, h, d, yaw, tilt in boxes:       # then whatever stands on them
        got = patch(x, z, w, d, yaw, REACH)
        if got is None:
            continue
        s, lx, lz = got
        t = math.radians(tilt)
        mid = y - lz * math.tan(t)
        near = (abs(lx) < w / 2 + REACH) & (abs(lz) < d / 2 * math.cos(t) + REACH)
        shut[s] |= near & (mid + h / 2 > floor[s] + .5) & (mid - h / 2 < floor[s] + 1.9)
    for x, z, hw, hd, a in json.load(open(os.path.join(WORK, "places.json"))).get("rock_boxes", []):
        got = patch(x, z, hw * 2, hd * 2, math.degrees(a), REACH)
        if got:
            shut[got[0]] |= (abs(got[1]) < hw + REACH) & (abs(got[2]) < hd + REACH) & ~built[got[0]]
    shut |= ~built & ((slope > .75) | (land < plan.WATER - .02))
    c = plan.CORE                                          # the village keeps to itself
    xs, zs = X0 + (np.arange(W) + .5) * CELL, Z0 + (np.arange(D) + .5) * CELL
    core = (xs[None] > c[0]) & (xs[None] < c[1]) & (zs[:, None] > c[2]) & (zs[:, None] < c[3])
    shut |= core
    cost = np.where(built, 1.0, 1.0 + 1.6 * np.clip(road / 2.0, 0, 1))
    cost = np.where(~built & (at("field_m") > .4), 3.6, cost)
    close = _spread(shut)
    cost += np.where(close & ~shut, 1.0, 0)
    return floor.astype(np.float32), shut, cost.astype(np.float32)


def _spread(m):
    n = m.copy()
    n[1:] |= m[:-1]; n[:-1] |= m[1:]; n[:, 1:] |= m[:, :-1]; n[:, :-1] |= m[:, 1:]
    return n


def _bilinear(a):
    a = np.asarray(a, np.float64)
    gx, gz = (np.arange(W) + .5) * CELL, (np.arange(D) + .5) * CELL
    i, j = gx.astype(int), gz.astype(int)
    fx, fz = (gx - i)[None], (gz - j)[:, None]
    q = lambda dj, di: a[np.ix_(j + dj, i + di)]
    return (q(0, 0) * (1 - fx) + q(0, 1) * fx) * (1 - fz) + (q(1, 0) * (1 - fx) + q(1, 1) * fx) * fz


@njit(cache=True)
def astar(shut, cost, floor, a, b, g, came, mark, stamp):
    """Cheapest walk from cell a to cell b; came holds the way back."""
    H, Wd = shut.shape
    bx, bz = b % Wd, b // Wd
    size = 1 << 16
    keys = np.empty(size, np.float64); cells = np.empty(size, np.int64)
    n = 1
    keys[0] = 0; cells[0] = a
    g[a] = 0; mark[a] = stamp; came[a] = a
    closed = 0
    while n:
        cur = cells[0]; n -= 1
        k = keys[n]; c = cells[n]; i = 0
        while True:
            l = 2 * i + 1
            if l >= n: break
            if l + 1 < n and keys[l + 1] < keys[l]: l += 1
            if keys[l] >= k: break
            keys[i] = keys[l]; cells[i] = cells[l]; i = l
        keys[i] = k; cells[i] = c
        if cur == b: return True
        x, z = cur % Wd, cur // Wd
        closed += 1
        if closed > 6000000: return False
        for dz in range(-1, 2):
            for dx in range(-1, 2):
                if dx == 0 and dz == 0: continue
                nx, nz = x + dx, z + dz
                if nx < 0 or nz < 0 or nx >= Wd or nz >= H: continue
                if shut[nz, nx]: continue
                if dx and dz and (shut[z, nx] or shut[nz, x]): continue
                span = .7071 if dx and dz else .5
                rise = abs(floor[nz, nx] - floor[z, x])
                if rise > (.62 if dx and dz else .5): continue
                m = nz * Wd + nx
                ng = g[cur] + span * cost[nz, nx] + rise * .6
                if mark[m] == stamp and g[m] <= ng: continue
                g[m] = ng; mark[m] = stamp; came[m] = cur
                key = ng + .5 * max(abs(nx - bx), abs(nz - bz))
                if n == size:
                    size *= 2
                    k2 = np.empty(size, np.float64); k2[:n] = keys; keys = k2
                    c2 = np.empty(size, np.int64); c2[:n] = cells; cells = c2
                i = n; n += 1
                while i:
                    p = (i - 1) >> 1
                    if keys[p] <= key: break
                    keys[i] = keys[p]; cells[i] = cells[p]; i = p
                keys[i] = key; cells[i] = m
    return False


@njit(cache=True)
def clear(shut, cost, x0, z0, x1, z1, worst):
    n = int(max(abs(x1 - x0), abs(z1 - z0)) * 2) + 1
    for k in range(n + 1):
        t = k / n
        i, j = int(x0 + (x1 - x0) * t), int(z0 + (z1 - z0) * t)
        if shut[j, i] or cost[j, i] > worst: return False
    return True


class Ways:
    def __init__(self):
        self.floor, self.shut, self.cost = walkable()
        n = W * D
        self.g = np.empty(n, np.float64); self.came = np.empty(n, np.int64); self.mark = np.zeros(n, np.int32)
        self.stamp = 0
        self.paths, self.index, self.failed = [], {}, []

    def cell(self, x, z, y=None):
        """The free cell nearest a point, on the same floor if a height is given."""
        i, j = int((x - X0) / CELL), int((z - Z0) / CELL)
        best, found = 1e9, None
        for dj in range(-5, 6):
            for di in range(-5, 6):
                a, b = j + dj, i + di
                if 0 <= a < D and 0 <= b < W and not self.shut[a, b] and (y is None or abs(self.floor[a, b] - y) < .75):
                    d = di * di + dj * dj
                    if d < best:
                        best, found = d, a * W + b
        return found

    def height(self, x, z):
        return float(self.floor[min(D - 1, int((z - Z0) / CELL)), min(W - 1, int((x - X0) / CELL))])

    def between(self, a, b):
        """Index of the walk from place a to place b; ~index when walked backwards."""
        if a["key"] == b["key"]:
            return None
        if (b["key"], a["key"]) in self.index:
            return ~self.index[b["key"], a["key"]]
        if (a["key"], b["key"]) not in self.index:
            line = self._find(a, b)
            if line is None:
                self.failed.append((a["key"], b["key"]))
                line = [a["at"], b["at"]]
            self.index[a["key"], b["key"]] = len(self.paths)
            self.paths.append(line)
        return self.index[a["key"], b["key"]]

    def _find(self, a, b):
        """Rooms have their own fine paths from the front door (rooms.py); the
        coarse map takes over at the step outside."""
        A, B = a.get("lead"), b.get("lead")
        if A and B and a["inside"] == b["inside"]:
            k = 0
            while k < min(len(A), len(B)) and A[k] == B[k]:
                k += 1
            return thin(A[:k - 1:-1] + A[k - 1:k] + B[k:])
        if A or B:
            a2 = {"at": A[0], "foot": A[0][1]} if A else a
            b2 = {"at": B[0], "foot": B[0][1]} if B else b
            line = self._find(a2, b2)
            return line and (A[:0:-1] if A else []) + line + (B[1:] if B else [])
        s, t = (self.cell(p["at"][0], p["at"][2], p["foot"]) for p in (a, b))
        if s is None or t is None:
            return None
        self.stamp += 1
        if not astar(self.shut, self.cost, self.floor, s, t, self.g, self.came, self.mark, self.stamp):
            return None
        cells = [t]
        while cells[-1] != s:
            cells.append(int(self.came[cells[-1]]))
        pts = [((c % W) + .5, (c // W) + .5) for c in reversed(cells)]
        cost = [float(self.cost[int(z), int(x)]) for x, z in pts]
        keep, i = [0], 0
        while i < len(pts) - 1:                             # pull the string tight
            j, best = i + 1, i + 1
            while j < len(pts) and j - i < 60:
                if clear(self.shut, self.cost, *pts[i], *pts[j], max(cost[i:j + 1]) + .05):
                    best = j
                j += 3 if j - i > 6 else 1
            keep.append(best); i = best
        flat = [(X0 + pts[k][0] * CELL, Z0 + pts[k][1] * CELL) for k in keep]
        flat = [(a["at"][0], a["at"][2])] + flat + [(b["at"][0], b["at"][2])]
        line = []
        for (x0, z0), (x1, z1) in zip(flat, flat[1:]):
            n = max(1, int(math.hypot(x1 - x0, z1 - z0) / .8))
            line += [[x0 + (x1 - x0) * k / n, 0, z0 + (z1 - z0) * k / n] for k in range(n)]
        for p in line:
            p[1] = self.height(p[0], p[2])
        line[0][1] = a["foot"]
        line.append([b["at"][0], b["foot"], b["at"][2]])
        return thin(line)


def thin(line, slack=.07):
    """Drops points a straight line already passes through."""
    a, b = np.array(line[0]), np.array(line[-1])
    if len(line) < 3:
        return [list(map(float, p)) for p in line]
    mid = np.array(line[1:-1]); ab = b - a
    t = np.clip(((mid - a) @ ab) / max(ab @ ab, 1e-9), 0, 1)
    off = np.linalg.norm(mid - a - t[:, None] * ab, axis=1)
    k = int(off.argmax())
    if off[k] < slack:
        return [list(map(float, line[0])), list(map(float, line[-1]))]
    return thin(line[:k + 2], slack)[:-1] + thin(line[k + 1:], slack)


# --- Places -----------------------------------------------------------------------------------

LISTS = {"wf": plan.WATERFRONT_BUILDINGS, "aq": plan.QUARTER_BUILDINGS, "up": plan.UPPER_BUILDINGS, "fm": plan.FARM_BUILDINGS, "wd": plan.WILDS_BUILDINGS}
SIZES = {**dict.fromkeys(("dwarf", "otter", "goblin", "mushroom"), "small"), **dict.fromkeys(("bear", "cattle", "deer", "dragonborn", "orc", "ram", "construct"), "broad")}
WORK_SPOTS = ("work_counter", "work_hammer", "work_forge", "work_oven", "cook")
ACTS = {"work_forge": "work_hammer", "work_oven": "work_counter", "desk": "read", "ring": "idle", "look": "idle", "customer": "talk", "warm": "idle", "cook": "work_counter", "loft": "home",
        "play": "work_counter", "perform": "talk", "sit_mid": "sit", "sit_broad": "sit", "sit_small": "sit", "customer_": "talk"}
HEIGHTS = {(b["piece"], b["at"][0], b["at"][2]): b["at"][1] for b in json.load(open(os.path.join(WORK, "places.json")))["buildings"]}


def building(ref):
    piece, x, z, yaw = LISTS[ref[:2]][int(ref[2:])]
    return piece, x, HEIGHTS[piece, x, z], z, yaw


class Places:
    def __init__(self, ways):
        self.ways, self.known, self.beds = ways, {}, set()

    def put(self, key, x, y, z, yaw, act, inside="", foot=None):
        if key not in self.known:
            foot = self.ways.height(x, z) if foot is None else foot
            self.known[key] = {"key": key, "at": [x, y if act == "sit" else foot, z], "foot": foot, "yaw": yaw % 360, "act": act, "inside": inside}
        return self.known[key]

    def rows(self, ref):
        """Every spot of an address: its own room's first, then the building's."""
        info = KIT[building(ref)[0]]
        return ROOMS.get(ref, {}).get("spots", []) + info.get("in_spots", []) + info.get("spots", [])

    def spot(self, ref, kinds, n=0):
        i, s = [(i, s) for i, s in enumerate(self.rows(ref)) if s[0] in kinds][n]
        return self.nth(ref, i, s)

    def nth(self, ref, i, s):
        piece, x, y, z, yaw = building(ref)
        dx, dz = turn(s[1], s[3], yaw)
        room = ROOMS.get(ref, {})
        own = len(room.get("spots", []))
        act = ACTS.get(s[0], "sleep" if s[0].startswith("sleep") else s[0])
        if i < own:
            floor = y + room["bounds"][1] + .12
            place = self.put(f"{ref}#{i}", x + dx, y + s[2], z + dz, yaw + s[4], act, ref, floor)
            place["lead"] = self.lead(ref, room["ways"][i])
            if act == "sleep":  # beds keep their height: people lie on them
                place["at"][1] = y + s[2]
            return place
        inside = ref if i < own + len(KIT[piece].get("in_spots", [])) else ""
        floor = y + (.12 if inside else s[2] if s[2] > 1 else 0)
        c = self.ways.cell(x + dx, z + dz, floor)
        foot = float(self.ways.floor.flat[c]) if c is not None else floor
        place = self.put(f"{ref}#{i}", x + dx, y + s[2], z + dz, yaw + s[4], act, inside, foot)
        if act == "sleep":
            place["at"][1] = y + s[2]
        return place

    def lead(self, ref, way):
        """World points from the step outside the front door to a spot."""
        piece, x, y, z, yaw = building(ref)
        d = KIT[piece]["doors"][0]
        out = math.radians(d[3])
        floor = y + ROOMS[ref]["bounds"][1] + .12
        pts = [[d[0] + math.sin(out) * k, d[2] + math.cos(out) * k] for k in (1.15, .3, -.5)] + way
        line = []
        for k, (lx, lz) in enumerate(pts):
            dx, dz = turn(lx, lz, yaw)
            line.append([x + dx, floor, z + dz])
        c = self.ways.cell(line[0][0], line[0][2], floor)
        if c is not None:
            line[0][1] = float(self.ways.floor.flat[c])
        return line

    def count(self, ref, kinds):
        return sum(s[0] in kinds for s in self.rows(ref))

    def bed(self, p):
        """Where someone sleeps: a bed of their size, else up the ladder and out of
        sight, else (nowhere to lie at all) just inside the door."""
        ref = p["home"]
        size = SIZES.get(p["species"], "mid") if p["age"] >= 14 else "small"
        order = {"small": ("small", "mid", "broad", "round"), "mid": ("mid", "broad", "round"), "broad": ("broad", "round")}[size]
        if p["species"] == "dragonborn":
            order = ("round", "broad")
        if any(k in ("spouse",) for k in p["ties"].values()):
            order = ("broad",) + order
        for s in order:
            for k, row in enumerate(self.rows(ref)):
                if row[0] == "sleep_" + s and f"{ref}#{k}" not in self.beds:
                    self.beds.add(f"{ref}#{k}")
                    return self.nth(ref, k, row)
        if self.count(ref, ("loft",)):
            return self.spot(ref, ("loft",))
        if ref in ROOMS and "ways" in ROOMS[ref]:
            q = building(ref)
            room = ROOMS[ref]
            dx, dz = turn(room["door"][0], room["door"][2], q[4])
            place = self.put(ref + "#door", q[1] + dx, 0, q[3] + dz, q[4], "home", ref, q[2] + room["bounds"][1] + .12)
            place["lead"] = self.lead(ref, [[room["door"][0], room["door"][2]]])
            return place
        by = self.spot(ref, ("warm", "sit_broad", "sit_mid", "work_counter"))
        return self.put(ref + "#bed", *by["at"], by["yaw"], "home", ref, by["foot"])  # upstairs, by way of the hearth

    def parse(self, ref):
        if ref.startswith("p:"):
            x, z, yaw, act = ref[2:].split(",")
            y = self.ways.height(float(x), float(z))
            return self.put(ref, float(x), y + (.46 if act.startswith("sit") else 0), float(z), float(yaw), {"look": "idle", "sit_mid": "sit"}.get(act, act))
        if ref.startswith("st"):
            piece, x, z, yaw = plan.STALLS[int(ref[2:])]
            s = next(q for q in KIT[piece]["spots"] if q[0] == "work_counter")
            dx, dz = turn(s[1], s[3], yaw)
            return self.put(ref, x + dx, 0, z + dz, yaw + s[4], "work_counter")
        ref, what = ref.split(":")
        if what.isdigit():
            return self.spot(ref, WORK_SPOTS, int(what))
        if what.startswith("desk"):
            return self.spot(ref, ("desk",), int(what[4:]))
        return self.spot(ref, (what,))

    def customers(self, near, reach):
        """Places to stop on an errand: in front of stalls and shop counters."""
        out = []
        for i, (piece, x, z, yaw) in enumerate(plan.STALLS):
            for k, s in enumerate(q for q in KIT[piece]["spots"] if q[0] == "customer"):
                dx, dz = turn(s[1], s[3], yaw)
                if math.dist((x, z), near) < reach:
                    out.append(self.put(f"st{i}c{k}", x + dx, 0, z + dz, yaw + s[4], "talk"))
        for kind, rows in LISTS.items():
            for i, (piece, x, z, yaw) in enumerate(rows):
                if math.dist((x, z), near) < reach:
                    for k in range(self.count(f"{kind}{i}", ("customer",))):
                        out.append(self.spot(f"{kind}{i}", ("customer",), k))
        return out

    def benches(self, near, reach):
        out = []
        for i, (piece, x, z, yaw) in enumerate(plan.PIECES):
            if piece in ("bench_broad", "gazebo") and math.dist((x, z), near) < reach:
                for k, s in enumerate(q for q in KIT[piece]["spots"] if q[0].startswith("sit")):
                    dx, dz = turn(s[1], s[3], yaw)
                    y = self.ways.height(x, z) if piece == "gazebo" else None
                    foot = self.ways.height(x + dx * 1.0, z + dz)
                    c = self.ways.cell(x + dx, z + dz)
                    foot = float(self.ways.floor.flat[c]) if c is not None else foot
                    out.append(self.put(f"b{i}s{k}", x + dx, foot + .46, z + dz, yaw + s[4], "sit", "", foot))
        return out

    def pastimes(self, near, reach):
        """What there is to do at the built things out of doors: see PASTIMES."""
        out = []
        rows = plan.PIECES + [b for rows in LISTS.values() for b in rows]
        for i, (piece, x, z, yaw) in enumerate(rows):
            if math.dist((x, z), near) >= reach:
                continue
            for k, (lx, lz, turned, act, seat) in enumerate(PASTIMES.get(piece, ())):
                dx, dz = turn(lx, lz, yaw)
                c = self.ways.cell(x + dx, z + dz)
                if c is None:
                    continue
                cx, cz = X0 + (c % W + .5) * CELL, Z0 + (c // W + .5) * CELL
                if math.dist((cx, cz), (x + dx, z + dz)) > (1.3 if seat else .6):
                    continue  # something else stands there
                foot = float(self.ways.floor.flat[c])
                out.append(self.put(f"d{i}s{k}", x + dx, foot + seat, z + dz, yaw + turned, act, "", foot))
        return out

    def seats(self, ref, body):
        want = {"bear": ("sit_broad",), "cattle": ("sit_broad",), "dwarf": ("sit_small", "sit_mid"), "goblin": ("sit_small", "sit_mid"),
                "mushroom": ("sit_small", "sit_mid")}.get(body, ("sit_mid", "sit_broad"))
        return [self.spot(ref, (w,), k) for w in want for k in range(self.count(ref, (w,)))]


# At a built thing: (x, z and yaw from its middle, activity from docs/people-of-bellhaven.md, seat height).
PASTIMES = {
    "wash_house": [(-1.75, 1.35, 180, "wash", 0), (1.75, -1.35, 0, "wash", 0), (-2.2, 3.6, 0, "wash", 0)],
    "dye_yard": [(-1.3, .9, 0, "work_counter", 0), (-3.0, 3.8, 180, "stir", 0)],
    "cider_press": [(-3.0, 1.2, -90, "stir", 0), (0, 3.2, 180, "drink", 0)],
    "lookout": [(0, 3.4, 0, "look_out", 0), (3.2, 0, 90, "look_out", 0)],
    "kitchen_garden": [(0, 0, 90, "water_plants", 0), (-2.4, 3.1, 180, "pick", 0)],
    "wayside_rest": [(-.8, -.75, 0, "sit", .47), (2.0, 3.2, 20, "sit_ground", 0)],
    "round_stage": [(1.6, 4.4, 10, "play_music", 0), (-2.2, 6.6, 160, "dance", 0), (2.2, 6.6, 200, "dance", 0), (4.4, 6.0, 215, "clap", 0)],
    "ranger_camp": [(-2.3, 1.8, 90, "sit", .46), (2.3, 1.8, -90, "sit", .46), (3.9, .2, 60, "chop", 0)],
    "glasshouse": [(-3.0, 4.2, 180, "water_plants", 0), (2.4, 4.2, 180, "pick", 0)],
    "mirror_pool": [(-3, 3.4, 180, "look_out", 0), (4, 3.6, 0, "sit_ground", 0)],
    "hen_house": [(0, 3.0, 180, "feed", 0)],
    "sundial": [(0, 1.9, 180, "inspect", 0)],
    "armillary": [(0, 3.4, 180, "inspect", 0), (-3.4, 0, 90, "point", 0)],
    "notice_board": [(0, 1.3, 180, "read", 0), (1.0, 2.0, 200, "write", 0)],
    "timber_store": [(0, 3.7, 180, "stack", 0), (-3.6, 3.7, 0, "chop", 0)],
    "dovecote": [(0, 2.6, 180, "feed", 0)],
    "bottle_kiln": [(-1.4, 2.7, 160, "inspect", 0)],
}


# --- Days ---------------------------------------------------------------------------------------

MORNING = ("warm", "cook", "sit_mid", "sit_broad", "sit_small", "desk", "play")
EVENING = {"wf": ("wf2",), "aq": ("aq2", "aq1"), "up": ("up3", "up3", "up11", "up22"), "fm": ("fm1", "fm3", "fm4", "fm8"), "wd": ("wd0",)}


class Diary:
    """Who has which place, minute by minute, so two people never share a chair."""
    def __init__(self):
        self.taken = defaultdict(list)

    def free(self, key, a, b):
        return all(b <= s or a >= e for s, e in self.taken[key])

    def hold(self, key, a, b):
        self.taken[key].append((a, b))


def read_people():
    out = []
    for line in open(os.path.join(HERE, "residents.txt")):
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        f = line.split("|")
        assert len(f) == 14, (len(f), line[:60])
        a, b = f[8].split("-")
        out.append({"name": f[0], "species": f[1], "gender": f[2], "age": int(f[3]), "home": f[4], "job": f[5], "trade": f[6], "work": f[7],
                    "from": int(a) * 60, "to": int(b) * 60, "traits": f[9].split(", "), "likes": f[10].split(", "),
                    "ties": [t.split(":") for t in f[11].split(";") if t], "lines": [f[12], f[13]]})
    return out


BACK = {"parent": "child", "child": "parent", "spouse": "spouse", "friend": "friend", "rival": "rival", "kin": "kin", "mentor": "apprentice", "apprentice": "mentor"}


def tie_up(people):
    by = {p["name"]: p for p in people}
    outside = {"Nell", "Iva", "Mina", "Jo", "Orren", "Miso"}
    ties = {n: {} for n in by}
    for p in people:
        for kind, other in p["ties"]:
            assert other in by or other in outside, (p["name"], other)
            # "parent:Pim" on Harl reads "Harl is Pim's parent".
            ties[p["name"]].setdefault(other, BACK[kind] if kind in ("parent", "mentor") else kind)
            if other in by:
                ties[other].setdefault(p["name"], kind)
    for p in people:
        for other, q in by.items():
            if other != p["name"] and q["home"] == p["home"]:
                ties[p["name"]].setdefault(other, "housemate")
        p["ties"] = ties[p["name"]]


def length(line):
    return sum(math.dist(a, b) for a, b in zip(line, line[1:]))


def plan_days(people, ways, places):
    diary = Diary()
    late = []
    # Work first: it is what everyone else plans around.
    for p in sorted(people, key=lambda p: "spouse" not in p["ties"].values()):  # couples choose first
        p["home_at"] = places.bed(p)
    for p in people:
        rng = random.Random(p["name"])
        p["pace"] = round(rng.uniform(1.15, 1.45) * (.82 if p["age"] > 62 and p["species"] in ("human", "wolf", "otter", "estuary", "strixis") else 1), 2)
        p["work_at"] = places.parse(p["work"])
        diary.hold(p["work_at"]["key"], p["from"], p["to"])
    for p in people:
        rng = random.Random(p["name"] + "day")
        kind = p["home"][:2]
        minutes = lambda a, b: (length(ways.paths[k if k >= 0 else ~k]) / p["pace"] / SECONDS_PER_MINUTE) if (k := ways.between(a, b)) is not None else 0
        home, work = p["home_at"], p["work_at"]
        away = minutes(home, work)
        stays = [(0, home)]
        if away > 200:
            late.append((p["name"], round(away)))
        # One stay per row: (minute they set off for it, place).
        leave = max(200, p["from"] - away - rng.uniform(4, 20))
        stays.append((leave, work))
        near = (work["at"][0], work["at"][2])
        noon = min(p["to"] - 70, 12 * 60 + rng.uniform(-50, 40))
        # Up before leaving: something hot, a seat, the first look at the day's work.
        if places.count(p["home"], MORNING) and "ways" in ROOMS.get(p["home"], {}):
            rows = [(k, s) for k, s in enumerate(places.rows(p["home"])) if s[0] in MORNING]
            rng.shuffle(rows)
            up = max(150, leave - rng.uniform(35, 70))
            for k, s in rows:
                c = places.nth(p["home"], k, s)
                if diary.free(c["key"], up, leave) and c["key"] != work["key"]:
                    diary.hold(c["key"], up, leave)
                    stays.insert(1, (up, c))
                    break
        # Midday: an errand, a bench, or a friend's counter.
        shops = places.customers(near, 62) + places.benches(near, 55)
        rng.shuffle(shops)
        fun = [s for s in places.pastimes(near, 75) if s["act"] != "chop" or p["age"] >= 16]  # no axes for children
        rng.shuffle(fun)
        if rng.random() < .55:
            shops = fun + shops
        else:
            shops += fun
        fun = {s["key"] for s in fun}
        if p["to"] - p["from"] > 200:
            for s in shops:
                t = minutes(work, s)
                if t > 45:
                    continue
                stay = rng.uniform(22, 48)
                if diary.free(s["key"], noon, noon + 2 * t + stay + 6) and s["inside"] != work["inside"] or ((s["act"] == "sit" or s["key"] in fun) and diary.free(s["key"], noon, noon + t + stay)):
                    diary.hold(s["key"], noon, noon + t + stay)
                    stays += [(noon, s), (noon + t + stay, work)]
                    break
        # A second errand for people with short days, and children, who roam.
        now = p["to"]
        here = work
        rounds = 3 if p["age"] < 18 else 1 + (rng.random() < .5)
        for _ in range(rounds):
            rng.shuffle(shops)
            if rng.random() < .55:
                shops.sort(key=lambda s: s["key"] not in fun)
            for s in shops:
                t = minutes(here, s)
                stay = rng.uniform(18, 55)
                if s["key"] == here["key"] or t > 45 or now + t + stay > 19 * 60 or not diary.free(s["key"], now, now + t + stay):
                    continue
                diary.hold(s["key"], now, now + t + stay)
                stays.append((now, s))
                now += t + stay
                here = s
                break
        # Evening: company, or home early.
        young = p["age"] < 18
        if not young and rng.random() < .72 and now < 21 * 60:
            for ref in rng.sample(EVENING[kind], len(EVENING[kind])):
                chairs = [c for c in places.seats(ref, p["species"]) if c["key"] != here["key"]]
                rng.shuffle(chairs)
                got = next(((c, minutes(here, c)) for c in chairs if minutes(here, c) < 110 and diary.free(c["key"], now, 23 * 60)), None)
                if got:
                    c, t = got
                    end = min(23 * 60, max(now + t + 40, 20 * 60 + rng.uniform(0, 150)))
                    diary.hold(c["key"], now, end)
                    stays.append((now, c))
                    now, here = end, c
                    break
        stays.append((now, home))
        # The household gathers at its own hearth where the house is open.
        if places.count(p["home"], ("sit_mid", "sit_broad", "sit_small")) and "#door" not in home["key"]:
            t = now + minutes(here, home)
            for c in places.seats(p["home"], p["species"]):
                if t < 20.5 * 60 and diary.free(c["key"], t, 21.5 * 60):
                    diary.hold(c["key"], t, 21.5 * 60)
                    stays[-1] = (now, c)
                    stays.append((21.5 * 60 + rng.uniform(-20, 30), home))
                    break
        day = []
        for k, (t, s) in enumerate(stays):
            walk = ways.between(stays[k - 1][1], s) if k else None
            if k and walk is None:
                continue
            day.append([round(t, 1), s["key"], walk if walk is not None else 0, 0 if k else -1])
        # Never set off before arriving.
        clock = 0
        for k, row in enumerate(day):
            row[0] = round(max(row[0], clock), 1)
            if k:
                i = row[2]
                clock = row[0] + length(ways.paths[i if i >= 0 else ~i]) / p["pace"] / SECONDS_PER_MINUTE + 2
        assert clock < 24 * 60 + 60, (p["name"], clock)
        p["day"] = [[r[0], r[1], r[2]] for r in day]
        p["late"] = clock
    return late


def main():
    people = read_people()
    tie_up(people)
    ways = Ways()
    places = Places(ways)
    late = plan_days(people, ways, places)
    count = Counter(p["species"] for p in people)
    count["human"] += VILLAGE
    rare = sum(count[k] for k in ("orc", "goblin", "mushroom", "ram", "lamia", "construct"))
    print(len(people) + VILLAGE, "residents:", dict(count), "less common", rare, "| nonhuman %.0f%%" % (100 - 100 * count["human"] / (len(people) + VILLAGE)))
    used = sorted({r[1] for p in people for r in p["day"]})
    number = {k: i for i, k in enumerate(used)}
    known = dict(places.known)
    for p in people:                                       # homes in open houses share a spot but mean "in bed"
        for r in p["day"]:
            r[1] = number[r[1]]
    out = {"about": "Written by pipeline/region/people_plan.py from residents.txt. Names, ages and lines are provisional.",
           "seconds_per_minute": SECONDS_PER_MINUTE,
           "places": [[*(round(v, 2) for v in known[k]["at"]), round(known[k]["yaw"]), known[k]["act"], known[k]["inside"]] for k in used],
           "walks": [[round(v, 2) for q in line for v in q] for line in ways.paths],
           "people": [{"name": p["name"], "species": p["species"], "gender": p["gender"], "age": p["age"], "home": p["home"], "bed": number[p["home_at"]["key"]],
                       "job": p["job"], "trade": p["trade"], "work": number[p["work_at"]["key"]], "hours": [p["from"], p["to"]], "pace": p["pace"],
                       "traits": p["traits"], "likes": p["likes"], "ties": p["ties"], "lines": p["lines"], "day": p["day"]} for p in people]}
    json.dump(out, open(OUT, "w"), separators=(",", ":"), ensure_ascii=False)
    print(len(used), "places,", len(ways.paths), "walks,", sum(len(w) // 3 for w in out["walks"]), "points,", os.path.getsize(OUT) // 1024, "KB")
    print("no way found:", ways.failed)
    print("long commutes (game minutes):", late)
    if "--picture" in sys.argv:
        from PIL import Image, ImageDraw
        img = np.where(ways.shut, 40, np.clip(230 - ways.cost * 30, 60, 220)).astype(np.uint8)
        im = Image.fromarray(img).convert("RGB")
        d = ImageDraw.Draw(im)
        for w in ways.paths:
            d.line([((q[0] - X0) / CELL, (q[2] - Z0) / CELL) for q in w], fill=(255, 120, 30), width=2)
        for k in used:
            x, _, z = known[k]["at"]
            x, z = (x - X0) / CELL, (z - Z0) / CELL
            d.ellipse((x - 2, z - 2, x + 2, z + 2), fill=(40, 200, 255))
        im.save(os.path.join(WORK, "ways.png"))


if __name__ == "__main__":
    main()
