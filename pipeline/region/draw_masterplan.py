"""Draws the labelled masterplan from the shaped land.

    python3 pipeline/region/draw_masterplan.py /tmp/region docs/images/golden-horizon/masterplan.jpg
"""
import json
import math
import os
import sys

from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from plan import DISTRICTS, X0, X1, Z0, Z1  # noqa: E402

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../..")
WORK, OUT = sys.argv[1], sys.argv[2]
S = 1.5
NOTES = [("The great bell", -62, -662), ("Sky ring (far landmark)", -300, -800), ("Ruins", -300, -50), ("Stone sleeper", -440, 88), ("Mill pond", -346, -96),
         ("Cave", -478, -170), ("Windmills", -330, 196), ("Orchard", -236, 412), ("Lake", 190, -120), ("Gorge", -240, -318), ("South road", -60, 470),
         ("North Road", -128, -206)]


def font(size):
    try:
        return ImageFont.truetype(os.path.join(ROOT, "assets/cinzel.woff2"), size)
    except OSError:
        return ImageFont.load_default(size)


im = Image.open(os.path.join(WORK, "plan.png")).convert("RGB")
im = im.resize((int(im.width * S), int(im.height * S)), Image.LANCZOS)
d = ImageDraw.Draw(im, "RGBA")
at = lambda x, z: ((x - X0) * S, (z - Z0) * S)  # noqa: E731
layout = json.load(open(os.path.join(WORK, "layout.json")))
size = json.load(open(os.path.join(ROOT, "game/assets/bellhaven/region/region_kit.json")))
for b in layout["buildings"]:
    x, _, z = b["at"]
    w, dd = 9, 7
    a = math.radians(b["yaw"])
    q = [at(x + u * math.cos(a) + v * math.sin(a), z - u * math.sin(a) + v * math.cos(a)) for u, v in ((-w / 2, -dd / 2), (w / 2, -dd / 2), (w / 2, dd / 2), (-w / 2, dd / 2))]
    d.polygon(q, fill=(196, 92, 52, 255) if b["piece"].endswith("_o") else (96, 66, 58, 255), outline=(30, 20, 20, 255))


def label(text, x, z, size, ink=(255, 246, 224, 255)):
    f = font(size)
    px, pz = at(x, z)
    half = d.textlength(text, font=f) / 2
    px = min(max(px, half + 12), im.width - half - 12)
    d.text((px, pz), text, font=f, fill=ink, anchor="mm", stroke_width=max(2, size // 9), stroke_fill=(28, 24, 34, 235))


for text, x, z in NOTES:
    label(text, x, z, 21, (226, 236, 240, 255))
OFF = {"Old Bellhaven": (70, -22), "Golden Waterfront": (170, 60), "Artisan Quarter": (-190, 150), "Upper Bellhaven": (-62, -716), "Grand Crossing": (84, -330), "Farmlands": (-270, 268), "Bellhaven Wilds": (-420, -20)}
for name, (x, z), _, line in DISTRICTS:
    x, z = OFF.get(name, (x, z))
    label(name, x, z, 38)
    label(line, x, z + 24, 17)
x, y = 30, im.height - 40
d.rectangle((x - 12, y - 74, x + 470, y + 24), fill=(20, 18, 26, 190))
d.line((x, y, x + 200 * S, y), fill=(255, 246, 224, 255), width=5)
d.text((x + 200 * S + 12, y - 12), "200 metres", font=font(20), fill=(255, 246, 224, 255))
d.rectangle((x, y - 56, x + 20, y - 38), fill=(196, 92, 52, 255))
d.text((x + 28, y - 60), "can be entered", font=font(18), fill=(255, 246, 224, 255))
d.rectangle((x + 230, y - 56, x + 250, y - 38), fill=(96, 66, 58, 255))
d.text((x + 258, y - 60), "outside only", font=font(18), fill=(255, 246, 224, 255))
im.save(OUT, quality=90)
