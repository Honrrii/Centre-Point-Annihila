"""Paints the ENV-004 foliage sheet: eight leaf, frond and blade cards.

Original work, drawn in code. Each cell is mostly value and light, with pale
hues, so the plant kits can tint one card into oak gold, maple red or summer
green. Cell order is CELLS; pipeline/blender/bellhaven/plant_kit.py uses it.

    python3 pipeline/textures/paint_foliage.py [--preview DIR]
"""
import math
import os
import random
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter

S = 512
SS = 2
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "game", "assets", "bellhaven", "env004", "foliage.png")
CELLS = ["oak", "maple", "birch", "pine", "willow", "fern", "grass", "herb"]


class Card:
    def __init__(self, seed):
        self.im = Image.new("RGBA", (S * SS, S * SS), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.im)
        self.R = random.Random(seed)

    def poly(self, pts, c):
        self.d.polygon([(x * S * SS, y * S * SS) for x, y in pts], fill=(*[max(0, min(255, int(v * 255))) for v in c], 255))

    def line(self, a, b, w, c):
        self.d.line([(a[0] * S * SS, a[1] * S * SS), (b[0] * S * SS, b[1] * S * SS)], fill=(*[int(v * 255) for v in c], 255), width=max(1, int(w * S * SS)))

    def leaf(self, x, y, ang, L, W, col, lobes=0, points=0):
        """A leaf from its stem at (x, y), lit half and shaded half."""
        ca, sa = math.cos(ang), math.sin(ang)
        n = 14
        for side in (1, -1):
            edge = []
            for i in range(n + 1):
                t = i / n
                w = W * math.sin(math.pi * t ** .8) ** .85
                if lobes:
                    w *= .74 + .32 * abs(math.sin(t * math.pi * lobes))
                edge.append((t * L, side * w))
            if points:
                edge = [(0, 0), (.12 * L, side * .5 * W), (.02 * L, side * 1.05 * W), (.32 * L, side * .62 * W), (.5 * L, side * 1.25 * W),
                        (.55 * L, side * .5 * W), (.74 * L, side * .55 * W), (.7 * L, side * .22 * W), (L, 0)]
            pts = [(x + a * ca - b * sa, y + a * sa + b * ca) for a, b in edge + [(L * .5, 0)]]
            lit = 1.1 if (side * ca - sa * .3) < 0 else .82
            self.poly(pts, [c * lit for c in col])
        self.line((x, y), (x + ca * L * .85, y + sa * L * .85), .0022, [c * .62 for c in col])

    def done(self):
        return self.im.resize((S, S), Image.LANCZOS)


def cluster(seed, L, W, n, lobes=0, points=0, droop=0.0, round_=.36):
    c = Card(seed)
    R = c.R
    c_twig = (.32, .25, .18)
    for i in range(9):
        a = i * math.tau / 9 + R.uniform(-.2, .2)
        c.line((.5, .52), (.5 + math.cos(a) * .3, .52 + math.sin(a) * .3), .006, c_twig)
    for i in range(n):
        t = i / n  # back to front: dark and wide, then bright and high
        a = R.random() * math.tau
        r = round_ * math.sqrt(R.random()) * (1.08 - .28 * t)
        x, y = .5 + math.cos(a) * r, .5 + math.sin(a) * r * .92 - .03 * t
        light = .42 + .5 * t + .16 * (.5 - y) + R.uniform(-.07, .07)
        warm = R.uniform(-.05, .05)
        out = math.atan2(y - .5, x - .5) + R.uniform(-.9, .9)
        c.leaf(x, y, out + droop, L * R.uniform(.75, 1.15), W * R.uniform(.8, 1.15), (light + warm, light, light * .82 - warm), lobes, points)
    return c.done()


def pine():
    c = Card(4)
    R = c.R
    def spray(x0, y0, ang, L, depth, base):
        n = int(46 * L / .5)
        for i in range(n):
            t = i / n
            x, y = x0 + math.cos(ang) * L * t, y0 + math.sin(ang) * L * t + .06 * t * t * L
            for s in (-1, 1):
                a = ang + s * R.uniform(.5, .95)
                nl = .085 * (1 - .55 * t) * R.uniform(.7, 1.15)
                v = base + .3 * t + R.uniform(-.09, .09)
                w = .007
                c.poly([(x - math.sin(a) * w, y + math.cos(a) * w), (x + math.sin(a) * w, y - math.cos(a) * w), (x + math.cos(a) * nl, y + math.sin(a) * nl)], (v * .92, v, v * .84))
        c.line((x0, y0), (x0 + math.cos(ang) * L * .9, y0 + math.sin(ang) * L * .9), .006, (.3, .24, .18))
    # A bough pointing down the card: root at the top centre.
    for k in range(9):
        y = .1 + k * .085
        for s in (-1, 1):
            spray(.5, y, math.pi / 2 + s * (1.05 - k * .05), .43 - k * .032, 1, .36 + .02 * k)
    spray(.5, .04, math.pi / 2, .9, 1, .55)
    return c.done()


def willow():
    c = Card(5)
    R = c.R
    for k in range(15):
        x = .08 + .84 * k / 14 + R.uniform(-.02, .02)
        L = R.uniform(.66, .97)
        base = R.uniform(.45, .8)
        ph = R.random() * 6
        px, py = x, .0
        for i in range(34):
            t = i / 34
            y = t * L
            xx = x + .022 * math.sin(t * 5 + ph)
            c.line((px, py), (xx, y), .0035, (.42, .4, .22))
            px, py = xx, y
            for s in (-1, 1):
                v = base + .18 * t + R.uniform(-.08, .08)
                c.leaf(xx, y, math.pi / 2 - s * R.uniform(.35, .75), .058 * (1 - .4 * t), .0085, (v, v, v * .74))
    return c.done()


def fern():
    c = Card(6)
    R = c.R
    # One frond, root at the bottom centre.
    for i in range(18, -1, -1):
        t = i / 19
        y = .97 - .93 * t
        L = .43 * math.sin(math.pi * (t * .86 + .12)) ** .8
        for s in (-1, 1):
            a = -math.pi / 2 + s * (1.28 - .4 * t)
            for j in range(13):
                u = j / 13
                x1, y1 = .5 + math.cos(a) * L * u, y + math.sin(a) * L * u + .03 * u * u
                v = .5 + .22 * u + .2 * t + R.uniform(-.04, .04)
                for q in (-1, 1):
                    c.leaf(x1, y1, a + q * 1.1, .026 * (1 - .8 * u) + .006, .0085, (v * .94, v, v * .7))
    c.line((.5, 1), (.5, .06), .007, (.5, .52, .28))
    return c.done()


def grass():
    c = Card(7)
    R = c.R
    for k in range(58):
        t = k / 58
        x = R.gauss(.5, .15)
        h = R.uniform(.5, .97) * (1 - abs(x - .5) * .9)
        lean = (x - .5) * .8 + R.uniform(-.16, .16)
        w = R.uniform(.009, .017)
        v = .38 + .4 * t + R.uniform(-.07, .07)
        n = 9
        left, right = [], []
        for i in range(n + 1):
            u = i / n
            cx, cy = x + lean * u ** 1.8 * h, 1 - h * u + .05 * u ** 3
            ww = w * (1 - u) ** .7
            left.append((cx - ww, cy))
            right.append((cx + ww, cy))
        for i in range(n):
            u = i / n
            s = v * (.55 + .62 * u)
            c.poly([left[i], ((left[i][0] + right[i][0]) / 2, left[i][1]), ((left[i + 1][0] + right[i + 1][0]) / 2, left[i + 1][1]), left[i + 1]], (s * 1.04, s * 1.04, s * .72))
            s *= .8
            c.poly([right[i], ((left[i][0] + right[i][0]) / 2, right[i][1]), ((left[i + 1][0] + right[i + 1][0]) / 2, right[i + 1][1]), right[i + 1]], (s, s, s * .72))
    return c.done()


def herb():
    c = Card(8)
    R = c.R
    # Three stems with paired leaves and white flower heads (tinted by the kit).
    for x, h, lean in ((.3, .74, -.1), (.52, .93, .03), (.73, .68, .12)):
        px, py = .5 + (x - .5) * .3, 1.0
        for i in range(22):
            t = (i + 1) / 22
            q = (.5 + (x - .5) * (.3 + .7 * t) + lean * t * t, 1 - h * t)
            c.line((px, py), q, .007, (.42, .48, .24))
            px, py = q
            if i % 3 == 1 and t < .72:
                for s in (-1, 1):
                    v = .5 + .25 * t + R.uniform(-.05, .05)
                    c.leaf(q[0], q[1], -math.pi / 2 + s * 1.05, .15 * (1 - .5 * t), .034, (v * .85, v, v * .55))
        for k in range(15):
            a = R.random() * math.tau
            r = .062 * math.sqrt(R.random())
            fx, fy = px + math.cos(a) * r, py + math.sin(a) * r * .8 + .01
            for m in range(5):
                b = m * math.tau / 5 + a
                v = R.uniform(.88, 1)
                c.leaf(fx, fy, b, .026, .010, (v, v, v))
            c.d.ellipse([(fx - .006) * S * SS, (fy - .006) * S * SS, (fx + .006) * S * SS, (fy + .006) * S * SS], fill=(240, 196, 80, 255))
    return c.done()


def bleed(im):
    """Fill transparent texels with nearby leaf colour, so mips stay clean."""
    a = np.asarray(im).astype(np.float32) / 255
    rgb, al = a[..., :3] * a[..., 3:], a[..., 3:]
    out, cov = rgb.copy(), al.copy()
    for r in (2, 6, 18, 60):
        f = lambda v: gaussian_filter(v, (r, r, 0))
        b, c = f(rgb), f(al)
        need = np.clip(1 - cov * 8, 0, 1)
        out += need * b / np.maximum(c, 1e-4) * (c > 1e-3)
        cov = np.clip(cov + (c > 1e-3), 0, 1)
    colour = np.where(al > .02, a[..., :3], np.clip(out, 0, 1))
    return Image.fromarray((np.concatenate([colour, al], -1) * 255).astype(np.uint8), "RGBA")


def main():
    cells = [cluster(1, .17, .046, 300, lobes=4), cluster(2, .15, .072, 210, points=5), cluster(3, .085, .032, 460),
             pine(), willow(), fern(), grass(), herb()]
    sheet = Image.new("RGBA", (S * 4, S * 2))
    for i, im in enumerate(cells):
        sheet.paste(bleed(im), (i % 4 * S, i // 4 * S))
    sheet.save(OUT)
    print("wrote", OUT, sheet.size, os.path.getsize(OUT) // 1024, "KB")
    if "--preview" in sys.argv:
        bg = Image.new("RGBA", sheet.size, (70, 90, 60, 255))
        bg.alpha_composite(sheet)
        bg.convert("RGB").save(os.path.join(sys.argv[sys.argv.index("--preview") + 1], "foliage.jpg"), quality=88)


main()
