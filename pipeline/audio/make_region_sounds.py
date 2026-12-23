"""Sounds of Greater Bellhaven, synthesised from scratch like make_ambience.py.

    python3 pipeline/audio/make_region_sounds.py

Writes game/assets/bellhaven/region/audio/*.ogg. No recordings or sample
libraries: noise, sines and envelopes with fixed seeds, original to this project.
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_ambience as A
from make_ambience import RATE, band, bell, put, tone, wander

A.OUT = os.path.join(A.ROOT, "game", "assets", "bellhaven", "region", "audio")


def rain(rng):
    n = 12 * RATE
    out = band(rng.normal(size=n), 900, 9000) * wander(n, rng, .6, .7, 1) * .5 + band(rng.normal(size=n), 200, 900) * .2
    for _ in range(900):  # near drops
        L = int(rng.uniform(.004, .014) * RATE)
        u = np.linspace(0, 1, L)
        put(out, rng.random() * 12, tone(rng.uniform(1400, 4200) * (1 - .4 * u), (1 - u) ** 2 * rng.uniform(.2, 1.2)))
    return out


def fountain(rng):
    n = 11 * RATE
    out = band(rng.normal(size=n), 700, 5200) * wander(n, rng, 2, .6, 1) * .6
    for _ in range(500):
        f, L = rng.uniform(700, 2600), rng.uniform(.012, .04)
        u = np.linspace(0, 1, int(L * RATE))
        put(out, rng.random() * 11, tone(f * (1 + .35 * u), np.sin(np.pi * u) * rng.uniform(.1, .7)))
    return out


def falls(rng):
    n = 12 * RATE
    return band(rng.normal(size=n), 60, 700) * wander(n, rng, 1, .7, 1) + band(rng.normal(size=n), 900, 6000) * wander(n, rng, 1.5, .5, 1) * .5


def murmur(rng):
    """A crowd too far off to make out: many voices, no words."""
    n = 18 * RATE
    out = np.zeros(n)
    for _ in range(150):
        L = int(rng.uniform(.5, 1.9) * RATE)
        u = np.linspace(0, 1, L)
        pitch = rng.choice([105, 122, 140, 178, 205, 232]) * rng.uniform(.93, 1.07)
        f = pitch * (1 + .07 * np.sin(u * rng.uniform(6, 16) + rng.random() * 6) - .1 * u)
        ph = 2 * np.pi * np.cumsum(f) / RATE
        voice = sum(np.sin(ph * k) / k for k in range(1, 14))
        syll = np.clip(np.sin(2 * np.pi * u * L / RATE * rng.uniform(3.2, 5.0) + rng.random() * 6) * .7 + .4, 0, 1)
        lo = rng.uniform(320, 620)
        put(out, rng.random() * 18, band(voice, lo, lo * rng.uniform(2.6, 4.2)) * syll * np.sin(np.pi * u) ** .4 * rng.uniform(.2, 1))
    return band(out, 180, 2600) + .02 * rng.normal(size=n)


def workshop(rng):
    """Carpenter's day: sawing, then a mallet."""
    n = 20 * RATE
    out = np.zeros(n)
    for k in range(9):
        L = int(.42 * RATE)
        u = np.linspace(0, 1, L)
        rasp = band(rng.normal(size=L), 900, 5200) * (.6 + .4 * np.sign(np.sin(2 * np.pi * 95 * np.arange(L) / RATE)))
        put(out, 1 + k * .62, rasp * np.sin(np.pi * u) * (1 if k % 2 else .6) * .8)
    t = np.arange(int(.25 * RATE)) / RATE
    for start, m in ((9.5, 5), (14.5, 4)):
        for k in range(m):
            put(out, start + k * .55, (np.sin(2 * np.pi * 410 * t) + .6 * np.sin(2 * np.pi * 980 * t)) * np.exp(-t * 34) * 1.5)
    return out


def sheep(rng):
    out = np.zeros(26 * RATE)
    for at in (1, 4.2, 9.5, 12, 18, 23):
        L = int(rng.uniform(.6, 1.0) * RATE)
        u = np.linspace(0, 1, L)
        f = rng.uniform(290, 430) * (1 + .05 * np.sin(2 * np.pi * 8.5 * u * L / RATE)) * (1.06 - .14 * u)
        ph = 2 * np.pi * np.cumsum(f) / RATE
        v = sum(np.sin(ph * k) / k ** .7 for k in range(1, 9)) * (.65 + .35 * np.sin(2 * np.pi * 8.5 * u * L / RATE))
        put(out, at, band(v, 500, 2400) * np.sin(np.pi * u) ** .5 * rng.uniform(.3, 1))
    return out


def cattle(rng):
    out = np.zeros(30 * RATE)
    for at in (2, 11, 21.5):
        L = int(rng.uniform(1.5, 2.2) * RATE)
        u = np.linspace(0, 1, L)
        f = rng.uniform(95, 125) * (1 + .5 * np.sin(np.pi * np.minimum(1, u * 1.3)) ** 2)
        ph = 2 * np.pi * np.cumsum(f) / RATE
        put(out, at, band(sum(np.sin(ph * k) / k for k in range(1, 12)), 120, 900) * np.sin(np.pi * u) ** .6 * rng.uniform(.5, 1))
    return out


def hens(rng):
    out = np.zeros(20 * RATE)
    at = .5
    while at < 19:
        L = int(rng.uniform(.06, .16) * RATE)
        u = np.linspace(0, 1, L)
        f = rng.uniform(420, 760) * (1 + .35 * np.sin(np.pi * u))
        ph = 2 * np.pi * np.cumsum(f) / RATE
        put(out, at, sum(np.sin(ph * k) / k for k in range(1, 6)) * np.sin(np.pi * u) * rng.uniform(.2, .9))
        at += rng.choice([.22, .3, .42, 1.6], p=[.35, .3, .2, .15])
    return out


def great_bell(rng):
    """One stroke. The game counts the hours; it never strikes more than twelve."""
    out = np.concatenate([np.zeros(200), bell(98, 7.5, rng) + .5 * bell(196.6, 7.5, rng)])
    t = np.arange(len(out)) / RATE
    return out * np.minimum(1, (t[-1] - t) * 1.2)


def main():
    import subprocess
    os.makedirs(A.OUT, exist_ok=True)
    for i, make in enumerate((rain, fountain, falls, murmur, workshop, sheep, cattle, hens, great_bell)):
        x = make(np.random.default_rng(900 + i))
        x = band(x, 40, 0) if make is not great_bell else x
        x = np.tanh(x / np.abs(x).max() * 1.15) * .8
        path = os.path.join(A.OUT, make.__name__ + ".ogg")
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "3",
                        "-fflags", "+bitexact", "-flags:a", "+bitexact", "-map_metadata", "-1", path], input=x.astype(np.float32).tobytes(), check=True)
        print(f"{make.__name__}.ogg  {len(x) / RATE:.0f} s  {os.path.getsize(path) / 1024:.0f} KB  rms {np.sqrt((x ** 2).mean()):.3f}")


if __name__ == "__main__":
    main()
