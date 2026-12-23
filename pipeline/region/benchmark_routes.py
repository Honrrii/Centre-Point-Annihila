"""Walks for the repeatable benchmark, laid over the same map residents walk.

    python3 pipeline/region/benchmark_routes.py /tmp/region
"""
import json
import os

import people_plan as P

ROUTES = {
    "waterfront": [(-19, 66), (-19, 96), (3, 98), (26, 97.8), (2, 97.6), (-4.6, 108), (-4.6, 128), (-19, 150), (-30, 184)],
    "commercial": [(-104, 73), (-124, 72), (-136, 57), (-168, 57), (-181, 72), (-168, 88), (-148, 90), (-148.5, 98.5), (-140, 88), (-150, 80)],
    "interiors": [(-22, 104), (-32, 107), (-22, 112), (-22, 127), (-29, 129.5), (-22, 136), (-22, 144)],
    "elevated": [(-40, -284), (-40, -330), (-42, -392), (-62, -420), (-62, -452), (-52, -480), (-62, -502), (-62, -536), (-54, -566), (-62, -622), (-62, -632)],
    "nature": [(-214, -160), (-262, -158), (-282, -84), (-316, -26), (-352, 10), (-396, 44), (-436, 62)],
    "farmland": [(-104, 222), (-140, 262), (-160, 306), (-200, 300), (-250, 312), (-262, 270)],
}

if __name__ == "__main__":
    ways = P.Ways()
    places = P.Places(ways)
    out = {}
    for name, stops in ROUTES.items():
        spots = []
        for x, z in stops:
            c = ways.cell(x, z)
            fx, fz = P.X0 + (c % P.W + .5) * P.CELL, P.Z0 + (c // P.W + .5) * P.CELL
            spots.append(places.put(f"{name}{x},{z}", fx, 0, fz, 0, "idle"))
        line = []
        for a, b in zip(spots, spots[1:]):
            k = ways.between(a, b)
            line += ways.paths[k if k >= 0 else ~k][0 if not line else 1:]
        out[name] = [[round(v, 2) for v in q] for q in line]
        print(f"{name:11s} {P.length(line):4.0f} m, {len(line)} points")
    assert not ways.failed, ways.failed
    json.dump(out, open(os.path.join(os.path.dirname(P.OUT), "benchmark_routes.json"), "w"), separators=(",", ":"))
