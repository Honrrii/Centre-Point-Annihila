"""Rooms for the houses of the old village (bellhaven/village_kit.py).

village_kit.py draws the houses and notes where it cut their doorways; this file
says how much space there is behind each wall, what is solid, and which house at
which place (surroundings.gd, BUILDINGS) has which room. The furniture comes from
the "ov" entries of pipeline/region/households.py like everybody else's.
"""
import math

import village_kit
from modules import *  # noqa: F403

# address -> (kit piece, its place in surroundings.gd: x, height, z, yaw, room there)
PLACES = {
    "ov0": ("cottage_netmaker", -10.5, 0, 6, 90, ""), "ov1": ("cottage_teal", -11, 0, -4, 90, ""), "ov2": ("smithy", -10, 0, -14, 90, ""),
    "ov3": ("tavern", -9, .05, -49, 0, ""), "ov4": ("cottage_ochre", -1, .05, -49.5, 0, ""), "ov5": ("boathouse", 3, .05, -45, 0, ""),
    "ov6": ("cottage_hill", -20, None, -6, 90, ""), "ov7": ("cottage_thatch", -26, None, -22, 75, ""), "ov8": ("cottage_ochre", -20.5, None, -34, 98, ""),
    "ov9": ("watermill", -38, None, 8, 0, ""), "ov10": ("windmill", -50, None, -27, 62, ""), "ov11": ("farmhouse", -9, None, 27, 160, ""),
    "ov12": ("farmhouse", -9, None, 27, 160, "barn"), "ov13": ("monastery", -40, 6.4, -58, 0, ""), "ov14": ("warehouse", 14.2, 0, -50.6, 0, ""),
}
SHELLS = {}  # piece + room -> as kit_town.SHELLS, plus "ways": its doors in the piece's own space
_drawn = {}


def _ways(piece):
    """The doorways village_kit.py cut into a piece."""
    if not _drawn:
        for make in (village_kit.cottages, village_kit.tavern, village_kit.smithy, village_kit.boathouse, village_kit.warehouse, village_kit.watermill,
                     village_kit.windmill, village_kit.farmhouse, village_kit.monastery):
            make()
        _drawn.update({p.name: getattr(p, "ways", []) for p in village_kit.parts})
    return _drawn[piece]


def _shell(key, w, d, h, windows, at=(0, 0, 0), t=.3, way=0, extra=None, top=1.2, wall_=(PLASTER, CREAM), floor=(BOARDS, PLANK), solid=True, **look):
    """w by d outside, about `at`; windows: {side: [(x, y, w, h)]}, x along the wall seen from outside."""
    piece = key.split("+")[0]
    mine = _ways(piece)[way]
    X, Z = w / 2 - t, d / 2 - t
    dx, dy, dz, yaw, dw, dh = mine[0] - at[0], mine[1] - at[1], mine[2] - at[2], *mine[3:6]
    side = {0: "f", 90: "r", -90: "l"}[round(yaw)]
    along = {"f": dx, "r": -dz, "l": dz}[side]
    holes = {k: [(x, ww, y, y + hh) for x, y, ww, hh in v] for k, v in windows.items()}
    holes.setdefault(side, []).append((along, dw, FLOOR, FLOOR + dh, "door"))
    p = Piece("shell_" + key.replace("+", "_"), 700 + len(SHELLS))
    with p.at(*at):
        room(p, X * 2, Z * 2, h, holes, *floor, *wall_, **look)
        if solid:
            shell_solids(p, w, d, h, {side: [(along, dw, FLOOR + dh)]}, t)
            p.solid((0, h + .1 + top / 2, 0), (w, top, d))
    if extra:
        extra(p)
    p.info["float"] = True
    SHELLS[key] = dict(X=X, Z=Z, h=h, at=at, holes=holes, hearth=None, fine=False, ways=[mine], mesh=p.name)


def shells():
    def cottage(name, w=4.4, d=5.0, wall_h=2.75):
        _shell(name, w, d, wall_h - .12, {"f": [(w * .24, 1.2, .85, .95)], "r": [(-d * .24, 1.25, .72, .85), (d * .22, 1.25, .72, .85)],
                                          "l": [(-d * .2, 1.25, .72, .85), (d * .24, 1.25, .72, .85)], "b": [(0, 1.25, .75, .85)]}, top=1.6)
    cottage("cottage_netmaker")
    cottage("cottage_teal")
    cottage("cottage_ochre")
    cottage("cottage_hill", 4.0, 4.4, 2.6)
    cottage("cottage_thatch", 4.0, 4.0, 2.5)
    sides_ = [(-1.6, 1.0, .85, .95), (1.3, 1.0, .85, .95)]
    _shell("tavern", 4.5, 6.0, 2.4, {"f": [(-1.45, .95, .95, 1.1), (1.45, .95, .95, 1.1)], "r": sides_, "l": sides_}, top=1.4)
    _shell("smithy", 4.4, 5.0, 3.1, {"l": [(0, 1.0, .8, .8)], "r": [(0, 2.15, .7, .7)]}, floor=(FLAG, (.6, .56, .52)), wall_=(PLASTER, (.78, .72, .62)))
    _shell("boathouse", 4.0, 3.5, 2.55, {"r": [(0, 1.3, .8, .8)]}, wall_=(BOARDS, PLANK))
    _shell("watermill", 5.6, 5.8, 2.85, {"f": [(1.5, 1.2, .7, .8)]}, top=3.6, wall_=(STONE, (.86, .82, .76)), floor=(FLAG, (.7, .66, .6)))

    def tower(p):
        p.solid((0, 5, 0), (3.6, 4, 3.6))
        for k in range(12):  # the round wall, open at the door
            if k not in (0, 1, 11):
                with p.at(0, 0, 0, k * 30):
                    p.solid((0, 3.2, 2.2), (1.35, 6.4, .85))
        for s in (-1, 1):
            p.solid((s * 1.2, 1.6, 2.15), (1.1, 3.2, 1.2))
        p.solid((0, FLOOR / 2 - .2, 2.2), (1.3, FLOOR + .4, 1.3))
        p.solid((0, FLOOR / 2 - .1, 3.18), (1.25, .2, .74), math.degrees(math.atan2(FLOOR, .7)))
        p.solid((0, FLOOR / 2 - .2, 0), (3.6, FLOOR + .4, 3.6))
        p.solid((0, 2.9, 2.2), (1.4, 1.1, 1.1))
    _shell("windmill", 3.9, 3.9, 3.0, {}, solid=False, extra=tower, wall_=(PLASTER, WHITEWASH))
    house = [(x + .55, 1.0, .75, .85) for x in (-3, -1.6, 1.7)]
    _shell("farmhouse", 7.9, 4.8, 2.4, {"f": house}, at=(-.55, 0, 0), top=1.8, wall_=(PLASTER, (.82, .76, .64)))
    _shell("farmhouse+barn", 3.08, 6.4, 3.0, {}, at=(6.26, 0, .6), way=1, top=2.0, wall_=(BOARDS, PLANK), floor=(FLAG, (.62, .56, .48)))

    def rotunda(p):
        p.solid((.9, 5.5, -1.7), (2.7, 11, 2.7))
        with p.at(4.3, 0, .6):
            p.solid((0, 0, 0), (4.6, .36, 4.6))
            for i in range(8):
                a = (i + .5) * math.tau / 8
                p.solid((math.cos(a) * 2.3, 1.5, math.sin(a) * 2.3), (.45, 3.0, .45))
                with p.at(0, 0, 0, i * 45):
                    p.solid((0, 0, 2.85), (2.2, .2, 1.1), 14)
    glass = [(x, 1.9, .6, 1.5) for x in (-2, 0, 2)]
    _shell("monastery", 5.2, 6.6, 4.2, {"r": glass, "l": glass}, at=(-3.2, 0, 0), top=1.6, extra=rotunda, wall_=(PLASTER, (.9, .85, .76)), floor=(FLAG, PALE))

    def landing(p):
        p.solid((0, .22, 0), (8.4, .34, 13.6))
        with p.at(-5.9, 0, 2.2, -90):
            p.solid((0, .1, 0), (1.5, .2, 3.8), 5.4)
    glass = [(x, 1.15, .62, .85) for x in (-3, -1, 1, 3)]
    _shell("warehouse", 5.6, 9.5, 2.8, {"r": glass, "l": glass}, at=(0, .39, -.6), top=1.6, extra=landing, wall_=(BOARDS, PLANK))


def doors(key):
    """Rows as Piece.way() writes them, for interiors.json."""
    out = []
    for x, y, z, yaw, w, h, tint, double in SHELLS[key]["ways"]:
        k = (round(w / 2 if double else w, 2), round(h, 2), tint)
        out.append([x, y, z, yaw, w, h, leaves.setdefault(k, f"leaf_{len(leaves)}"), 2 if double else 1])
    return out
