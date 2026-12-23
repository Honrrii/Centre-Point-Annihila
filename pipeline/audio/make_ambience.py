"""Bellhaven's ambient loops for ENV-004, synthesised from scratch.

    python3 pipeline/audio/make_ambience.py

Writes game/assets/bellhaven/env004/audio/*.ogg (mono, 32 kHz). No recordings or
sample libraries: everything is noise, sines and envelopes with fixed seeds, so
the sounds are original to this project. Needs numpy, scipy and ffmpeg.
"""
import os
import subprocess

import numpy as np
from scipy.signal import butter, sosfilt

RATE = 32000
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
OUT = os.path.join(ROOT, "game", "assets", "bellhaven", "env004", "audio")


def band(x, lo, hi, order=2):
    """Band-pass run twice round the loop, so the ends meet."""
    y = np.concatenate([x, x])
    if hi:
        y = sosfilt(butter(order, hi, "low", fs=RATE, output="sos"), y)
    if lo:
        y = sosfilt(butter(order, lo, "high", fs=RATE, output="sos"), y)
    return y[len(x):]


def wander(n, rng, speed, lo=0.0, hi=1.0):
    """A smooth, looping random envelope."""
    t = np.arange(n) / n * 2 * np.pi
    k = np.arange(1, max(2, int(n / RATE * speed)) + 1)
    e = sum(rng.normal() / np.sqrt(i) * np.sin(i * t + rng.random() * 6.28) for i in k)
    e = (e - e.min()) / (e.max() - e.min())
    return lo + (hi - lo) * e


def put(buf, at, sound):
    i = (int(at * RATE) + np.arange(len(sound))) % len(buf)
    np.add.at(buf, i, sound)


def tone(freqs, amp):
    return np.sin(2 * np.pi * np.cumsum(freqs) / RATE) * amp


def bell(f, sec, rng):
    t = np.arange(int(sec * RATE)) / RATE
    return sum(a * np.sin(2 * np.pi * f * m * t + rng.random()) * np.exp(-t * d) for m, a, d in
               ((.5, .35, .8), (1, 1, 1.1), (1.19, .5, 1.5), (1.5, .3, 2), (2, .5, 2.4), (2.74, .25, 3.6), (4.07, .12, 6))) * np.minimum(1, t * 300)


def wind(rng):
    n = 14 * RATE
    low = band(rng.normal(size=n), 90, 520) * wander(n, rng, .5, .25, 1)
    leaves = band(rng.normal(size=n), 2200, 7600) * wander(n, rng, .7, .05, 1) ** 1.8
    return low * 1.0 + leaves * .55


def birds(rng):
    n = 26 * RATE
    out = np.zeros(n)
    for _ in range(17):
        at, f0, far = rng.random() * 26, rng.uniform(2300, 4600), rng.uniform(.15, 1)
        kind = rng.integers(3)
        for k in range(rng.integers(2, 8)):
            L = int(rng.uniform(.05, .16) * RATE)
            u = np.linspace(0, 1, L)
            if kind == 0:
                f = f0 * (1 + .25 * np.sin(np.pi * u))
            elif kind == 1:
                f = f0 * (1.25 - .4 * u)
            else:
                f = f0 * (1 + .07 * np.sin(u * 2 * np.pi * rng.uniform(3, 7)))
            put(out, at + k * rng.uniform(.13, .24), tone(f, np.sin(np.pi * u) ** 1.5 * far))
    return out + .35 * np.roll(out, 3100) + .2 * np.roll(out, 7900)


def crickets(rng):
    n = 12 * RATE
    t = np.arange(n) / RATE
    out = np.zeros(n)
    for f, rate, a in ((4300, 2.5, 1), (4720, 2.0, .6), (3950, 3.0, .4)):
        pulse = np.maximum(0, np.sin(2 * np.pi * rate * t)) ** 3 * (np.sin(2 * np.pi * rate * 14 * t) > 0)
        out += a * np.sin(2 * np.pi * f * t) * band(pulse, 0, 180)
    return out * wander(n, rng, .4, .55, 1) + band(rng.normal(size=n), 5200, 9000) * .035


def owl(rng):
    out = np.zeros(30 * RATE)
    for at in (3, 17.5):
        for d, L in ((0, .22), (.42, .16), (.72, .16), (1.05, .6)):
            u = np.linspace(0, 1, int(L * RATE))
            put(out, at + d, tone(395 * (1 - .06 * u), np.sin(np.pi * u) ** .8))
    return out + .3 * np.roll(out, 6400) + band(rng.normal(size=len(out)), 200, 500) * .004


def frogs(rng):
    n = 14 * RATE
    out = np.zeros(n)
    for _ in range(20):
        f, L = rng.uniform(420, 880), rng.uniform(.18, .34)
        t = np.arange(int(L * RATE)) / RATE
        put(out, rng.random() * 14, np.sin(2 * np.pi * f * t) * (.5 + .5 * np.sign(np.sin(2 * np.pi * 34 * t))) * np.sin(np.pi * t / L) * rng.uniform(.2, 1))
    return band(out, 250, 2600)


def brook(rng):
    n = 12 * RATE
    out = band(rng.normal(size=n), 350, 2600) * wander(n, rng, 2.5, .5, 1) * .5
    for _ in range(620):  # bubbles
        f, L = rng.uniform(420, 1700), rng.uniform(.02, .07)
        u = np.linspace(0, 1, int(L * RATE))
        put(out, rng.random() * 12, tone(f * (1 + .5 * u), np.sin(np.pi * u) * rng.uniform(.1, .8)))
    return out


def mill(rng):
    n = 10 * RATE
    out = band(rng.normal(size=n), 160, 1900) * wander(n, rng, 2, .6, 1) * .7
    for k in range(10):  # paddles slapping, and the axle's groan
        L = int(.35 * RATE)
        put(out, k + rng.uniform(0, .05), band(rng.normal(size=L), 200, 900) * np.exp(-np.arange(L) / RATE * 14) * 1.4)
        if k % 2 == 0:
            u = np.linspace(0, 1, int(.7 * RATE))
            put(out, k + .4, tone(118 * (1 + .12 * np.sin(u * 5)), np.sin(np.pi * u) ** 2) * (.5 + .5 * rng.random(len(u))) * .5)
    return out


def forge(rng):
    n = 16 * RATE
    out = band(rng.normal(size=n), 60, 380) * wander(n, rng, 1.2, .1, .6) * .5
    t = np.arange(int(1.1 * RATE)) / RATE
    for start in (1.0, 9.2):
        for k in range(6):
            hit = sum(a * np.sin(2 * np.pi * f * t) * np.exp(-t * d) for f, a, d in ((1180, 1, 9), (2630, .7, 12), (3870, .5, 15), (5210, .3, 20)))
            hit[:200] += rng.normal(size=200) * np.linspace(1, 0, 200)
            put(out, start + k * .78 + rng.uniform(-.02, .02), hit * (.9 if k % 2 == 0 else .45))
            put(out, start + k * .78 + .2, hit * .18)
    return out


def fire(rng):
    n = 9 * RATE
    out = band(rng.normal(size=n), 70, 480) * wander(n, rng, 3, .25, .6)
    for _ in range(170):
        L = int(rng.uniform(.002, .012) * RATE)
        put(out, rng.random() * 9, rng.normal(size=L) * np.linspace(1, 0, L) * rng.uniform(.2, 1.6))
    return out


def gulls(rng):
    out = np.zeros(28 * RATE)
    for at in (1.5, 8, 9.1, 17, 23.5):
        far = rng.uniform(.3, 1)
        for k in range(rng.integers(2, 6)):
            u = np.linspace(0, 1, int(rng.uniform(.25, .42) * RATE))
            f = (980 + 620 * np.sin(np.pi * np.minimum(1, u * 1.5)) - 260 * u) * rng.uniform(.95, 1.05)
            a = np.sin(np.pi * u) ** .7 * far
            put(out, at + k * .47, tone(f, a) + .5 * tone(f * 2, a) + .25 * tone(f * 3, a))
    return out + .3 * np.roll(out, 5200)


def bells(rng):
    out = np.zeros(32 * RATE)
    for at, f, a in ((0.5, 392, .8), (3.1, 523, .5), (9, 330, .7), (14.2, 587, .4), (15, 440, .6), (22, 294, .8), (27.3, 494, .4)):
        put(out, at, bell(f, 4.5, rng) * a)
    return out


def lapping(rng):
    n = 12 * RATE
    out = band(rng.normal(size=n), 120, 700) * wander(n, rng, 1, .15, .5)
    for k in range(6):
        L = int(2.0 * RATE)
        u = np.linspace(0, 1, L)
        put(out, k * 2 + rng.uniform(-.25, .25), band(rng.normal(size=L), 500, 4200) * np.sin(np.pi * u ** .5) ** 2 * rng.uniform(.4, 1) * .8)
    return out


def main():
    os.makedirs(OUT, exist_ok=True)
    for i, make in enumerate((wind, birds, crickets, owl, frogs, brook, mill, forge, fire, gulls, bells, lapping)):
        x = make(np.random.default_rng(400 + i))
        x = band(x, 40, 0)
        x = np.tanh(x / np.abs(x).max() * 1.15) * .8
        path = os.path.join(OUT, make.__name__ + ".ogg")
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "3",
                        "-fflags", "+bitexact", "-flags:a", "+bitexact", "-map_metadata", "-1", path], input=x.astype(np.float32).tobytes(), check=True)
        print(f"{make.__name__}.ogg  {len(x) / RATE:.0f} s  {os.path.getsize(path) / 1024:.0f} KB  rms {np.sqrt((x ** 2).mean()):.3f}")


if __name__ == "__main__":
    main()
