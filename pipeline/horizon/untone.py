"""Turns the game's tone curve backwards, so a painting survives it unchanged.

    godot --script tools/measure_tone.gd -- /tmp/tone.png    # from game/, needs a renderer
    python3 pipeline/horizon/untone.py /tmp/tone.png [PICTURES_DIR]

Writes game/world/first_horizon/untone.png: 33 slices, one for each step of blue.
With PICTURES_DIR it also reports how far each picture lands from itself, in
steps of 255.
"""
import glob
import os
import sys

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates

N, M = 40, 33  # steps measured, steps written
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "game", "world", "first_horizon", "untone.png")
shot = np.asarray(Image.open(sys.argv[1]).convert("RGB"), np.float64) / 255
curve = np.zeros((N, N, N, 3))
for b in range(N):
    y, x = (b // 8) * N, (b % 8) * N
    curve[:, :, b] = shot[y:y + N, x:x + N].transpose(1, 0, 2)
curve = gaussian_filter(curve, (.5, .5, .5, 0))


def forward(t):
    return np.stack([map_coordinates(curve[..., k], (t * (N - 1)).T, order=1, mode="nearest") for k in range(3)], -1)


def solve(want, rounds=60):
    t = np.clip(.25 + .5 * want, 0, 1)
    best, error = t.copy(), np.full(len(want), 9.)
    for _ in range(rounds):
        off = forward(t) - want
        e = (off ** 2).sum(1)
        better = e < error
        best[better], error[better] = t[better], e[better]
        h = .02 * np.eye(3)
        slope = np.stack([(forward(np.clip(t + h[k], 0, 1)) - forward(np.clip(t - h[k], 0, 1))) / .04 for k in range(3)], -1)
        turn = slope.transpose(0, 2, 1)
        t = np.clip(t - .7 * np.linalg.solve(turn @ slope + 1e-3 * np.eye(3), turn @ off[..., None])[..., 0], 0, 1)
    return best


grid = np.linspace(0, 1, M)
table = solve(np.stack(np.meshgrid(grid, grid, grid, indexing="ij"), -1).reshape(-1, 3)).reshape(M, M, M, 3)
strip = np.zeros((M, M * M, 3))
for b in range(M):
    strip[:, b * M:(b + 1) * M] = table[:, :, b].transpose(1, 0, 2)
Image.fromarray((strip * 255 + .5).astype(np.uint8)).save(OUT)
for path in sorted(glob.glob(os.path.join(sys.argv[2], "*.*"))) if len(sys.argv) > 2 else []:
    px = np.asarray(Image.open(path).convert("RGB").resize((186, 80), 0), np.float64).reshape(-1, 3) / 255
    back = np.stack([map_coordinates(table[..., k], (px * (M - 1)).T, order=1) for k in range(3)], -1)
    off = np.abs(forward(back) - px) * 255
    print(os.path.basename(path), "mean %.1f  95%% %.1f  worst %.0f" % (off.mean(), np.percentile(off, 95), off.max()))
