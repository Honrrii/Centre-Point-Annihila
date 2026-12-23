"""Paints North Road's last stretch, from where it used to end to the opened gate.

    python3 pipeline/region/join_paths.py

Writes ground_map_joined.png beside the region; the village's own ground_map.png
stays as it is and is still used with `-- --no-region`.
"""
import os

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

GAME = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "game", "world", "bellhaven")
X0, Z0, PX = -72, -134, 4
PATHS = [([(-15.5, -95), (-15.8, -106), (-13.5, -117), (-12, -126), (-12, -135)], 1.7)]

img = np.asarray(Image.open(os.path.join(GAME, "env004/baked/ground_map.png")).convert("RGBA")).astype(float) / 255
H, W = img.shape[:2]
x, z = np.meshgrid(X0 + (np.arange(W) + .5) / PX, Z0 + (np.arange(H) + .5) / PX)
wobble = gaussian_filter(np.random.default_rng(5).normal(size=(H, W)), 6)
wobble *= .35 / abs(wobble).max()
for pts, half in PATHS:
    d = np.full((H, W), 1e3)
    for (ax, az), (bx, bz) in zip(pts, pts[1:]):
        t = np.clip(((x - ax) * (bx - ax) + (z - az) * (bz - az)) / ((bx - ax) ** 2 + (bz - az) ** 2), 0, 1)
        d = np.minimum(d, np.hypot(x - ax - t * (bx - ax), z - az - t * (bz - az)))
    m = np.clip(.5 - (d + wobble - half) / 1.2, 0, 1)
    img[..., 1] = np.maximum(img[..., 1], m)
    img[..., 2] *= 1 - m * .8
    img[..., 3] = np.maximum(img[..., 3], m * .35)
Image.fromarray((img * 255 + .5).astype(np.uint8), "RGBA").save(os.path.join(GAME, "region/baked/ground_map_joined.png"))
print("ground_map_joined.png", W, H)
