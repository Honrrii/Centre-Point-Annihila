"""Tileable water ripples for ENV-004: rg slope, b height, a foam cells.

    python3 pipeline/textures/paint_ripples.py

Writes game/assets/bellhaven/env004/ripples.png (512 x 512). Original, made here.
"""
import os

import numpy as np
from PIL import Image
from scipy.spatial import cKDTree

N = 512
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
rng = np.random.default_rng(77)

# Waves: random phases under a wind-swept spectrum, periodic by construction.
k = np.fft.fftfreq(N, 1 / N)
kx, ky = np.meshgrid(k, k)
r = np.hypot(kx, ky)
r[0, 0] = 1
swept = .35 + .65 * np.abs((kx * .5 + ky * .86) / r) ** 2
power = swept * r ** -1.55 * np.exp(-(r / 70) ** 2) * (r > 3)
height = np.fft.ifft2(power * np.exp(2j * np.pi * rng.random((N, N)))).real
height /= height.std()
sx = (np.roll(height, -1, 1) - np.roll(height, 1, 1))
sy = (np.roll(height, -1, 0) - np.roll(height, 1, 0))
s = 3.2 * max(sx.std(), sy.std())

# Foam: the walls between drifting bubbles.
pts = rng.random((150, 2)) * N
tiled = np.concatenate([pts + (a * N, b * N) for a in (-1, 0, 1) for b in (-1, 0, 1)])
yy, xx = np.mgrid[0:N, 0:N]
warp = 7 * height
d, _ = cKDTree(tiled).query(np.stack([(xx + warp).ravel(), (yy - warp).ravel()], 1), k=2)
foam = np.clip(1 - (d[:, 1] - d[:, 0]).reshape(N, N) / 11, 0, 1)

img = np.stack([sx / s * .5 + .5, sy / s * .5 + .5, height * .16 + .5, foam], -1)
out = os.path.join(ROOT, "game", "assets", "bellhaven", "env004", "ripples.png")
Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8), "RGBA").save(out)
print("wrote", out)
