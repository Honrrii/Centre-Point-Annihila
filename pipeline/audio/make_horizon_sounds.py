"""Sounds of the First Horizon, synthesised from scratch like make_ambience.py.

    python3 pipeline/audio/make_horizon_sounds.py

Writes game/assets/first_horizon/audio/*.ogg. No recordings or sample libraries:
noise, sines and envelopes with fixed seeds, original to this project.
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_ambience as A
from make_ambience import RATE, band, put, tone, wander

A.OUT = os.path.join(A.ROOT, "game", "assets", "first_horizon", "audio")


def high_wind(rng):
    """Wind over an open edge: a body, and a thin whistle that comes and goes."""
    n = 20 * RATE
    out = band(rng.normal(size=n), 60, 380) * wander(n, rng, .4, .3, 1)
    out += band(rng.normal(size=n), 420, 760) * wander(n, rng, .6, 0, 1) ** 2 * .5
    return out + band(rng.normal(size=n), 900, 1150, 3) * wander(n, rng, .5, 0, 1) ** 4 * .5


def sea(rng):
    """Slow swells breaking on rock below."""
    n = 24 * RATE
    out = band(rng.normal(size=n), 40, 260) * wander(n, rng, .3, .4, 1) * .8
    for at in (1.0, 6.4, 11.3, 17.6):
        L = int(rng.uniform(5.0, 6.6) * RATE)
        u = np.linspace(0, 1, L)
        wash = band(rng.normal(size=L), 300, 5200) * (np.clip(u / .22, 0, 1) ** 2 * np.exp(-np.clip(u - .22, 0, 1) * 4.6)) * np.clip((1 - u) * 6, 0, 1)
        put(out, at, wash * rng.uniform(.5, .9))
    return out


def undersea(rng):
    n = 20 * RATE
    out = band(rng.normal(size=n), 30, 210) * wander(n, rng, .3, .5, 1)
    for _ in range(46):  # bubbles
        start = rng.random() * 20
        for k in range(rng.integers(2, 9)):
            L = int(rng.uniform(.03, .08) * RATE)
            u = np.linspace(0, 1, L)
            put(out, (start + k * rng.uniform(.04, .1)) % 20, tone(rng.uniform(260, 780) * (1 + .7 * u), np.sin(np.pi * u) * rng.uniform(.03, .16)))
    return band(out, 0, 1500)


def cavern(rng):
    n = 22 * RATE
    out = band(rng.normal(size=n), 50, 180) * wander(n, rng, .3, .4, 1) * .35
    for _ in range(26):  # drips, each with its echoes
        at, f = rng.random() * 22, rng.uniform(700, 1900)
        L = int(.12 * RATE)
        u = np.linspace(0, 1, L)
        drip = tone(f * (1 + .5 * u), np.exp(-u * 7) * np.minimum(1, u * 60)) * rng.uniform(.15, .5)
        for k, late in enumerate((0, .23, .41, .68, .97)):
            put(out, (at + late) % 22, drip * .45 ** k)
    return out


def rumble(rng):
    n = 20 * RATE
    out = band(rng.normal(size=n), 22, 90) * wander(n, rng, .4, .2, 1) * 1.4
    return out + band(rng.normal(size=n), 500, 2600) * wander(n, rng, .8, 0, 1) ** 3 * .10


def shimmer(rng):
    """Faint high tones, like wind across glass."""
    n = 24 * RATE
    t = np.arange(n) / n
    out = band(rng.normal(size=n), 80, 300) * .12
    for f in (392, 523.25, 587.33, 784, 1046.5, 1174.7):
        turns = round(f * 24)  # whole turns, so the loop closes
        out += np.sin(2 * np.pi * turns * t + rng.random() * 6) * wander(n, rng, .35, 0, 1) ** 3 * (300 / f) * .4
    return out


def main():
    import subprocess
    os.makedirs(A.OUT, exist_ok=True)
    for i, make in enumerate((high_wind, sea, undersea, cavern, rumble, shimmer)):
        x = make(np.random.default_rng(1200 + i))
        x = band(x, 25, 0)
        x = np.tanh(x / np.abs(x).max() * 1.15) * .8
        path = os.path.join(A.OUT, make.__name__ + ".ogg")
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "3",
                        "-fflags", "+bitexact", "-flags:a", "+bitexact", "-map_metadata", "-1", path], input=x.astype(np.float32).tobytes(), check=True)
        print(f"{make.__name__}.ogg  {len(x) / RATE:.0f} s  {os.path.getsize(path) / 1024:.0f} KB  rms {np.sqrt((x ** 2).mean()):.3f}")


if __name__ == "__main__":
    main()
