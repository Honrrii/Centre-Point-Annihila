"""Turns one approved panorama into the files the First Horizon scene animates.

    python3 pipeline/horizon/build.py PICTURES_DIR [id ...] [--models DIR] [--cache DIR]

Reads landscapes.json (where the waterfalls, water, leaves, smoke and sun are, in
the picture's own pixels) and writes game/world/first_horizon/landscapes/<id>/:

    picture.webp  the painting itself, enlarged, otherwise untouched
    sky.webp      its sky carried on behind the land; alpha = how far clouds may drift
    motion.png    RG which way painted pixels flow, B open water, A leaves
    maps.png      R nearness, G sky, B lights and fires, A falling water
    landscape.tres  light, air and sound; written once from the picture's own
                    colours, then yours: never overwritten

--models holds two free networks, used only here and never shipped:
    realesr-general-x4v3.onnx  (Real-ESRGAN, BSD-3; onnx_from_pth.py converts it)
    depth_anything_vitl14.onnx (Depth Anything, Apache-2.0)
Without them the picture is enlarged plainly and depth is guessed from height:
it still works, with less sharpness and parallax.
"""
import argparse
import json
import os

import cv2
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.abspath(os.path.join(HERE, "..", "..", "game", "world", "first_horizon", "landscapes"))
WIDE = 3640  # 110 degrees at the density of a 1080p view through a 35 degree lens


def network(path, x):
    import onnxruntime
    s = onnxruntime.InferenceSession(path, providers=["CPUExecutionProvider"])
    return s.run(None, {s.get_inputs()[0].name: x.astype(np.float32).transpose(2, 0, 1)[None]})[0].squeeze()


def cached(folder, name, make):
    path = os.path.join(folder, name + ".npy") if folder else None
    if path and os.path.exists(path):
        return np.load(path)
    value = make()
    if path:
        np.save(path, value)
    return value


def enlarge(rgb, models):
    path = os.path.join(models or "", "realesr-general-x4v3.onnx")
    size = (WIDE, round(WIDE * rgb.shape[0] / rgb.shape[1]))
    if not os.path.exists(path):
        print("  no enlarging network: plain resize")
        return cv2.resize(rgb, size, interpolation=cv2.INTER_CUBIC)
    big = np.clip(network(path, rgb / 255.).transpose(1, 2, 0) * 255 + .5, 0, 255).astype(np.uint8)
    big = cv2.resize(big, size, interpolation=cv2.INTER_AREA).astype(np.float32)
    # Colour comes from the original: only the fine edges are the network's.
    soft = cv2.GaussianBlur(big, (0, 0), 6)
    true = cv2.GaussianBlur(cv2.resize(rgb, size, interpolation=cv2.INTER_CUBIC).astype(np.float32), (0, 0), 6)
    return np.clip(big + true - soft + .5, 0, 255).astype(np.uint8)


def nearness(rgb, models):
    path = os.path.join(models or "", "depth_anything_vitl14.onnx")
    h, w = rgb.shape[:2]
    if not os.path.exists(path):
        print("  no depth network: guessing depth from height")
        return np.repeat(np.clip((np.arange(h) / h - .3) / .7, 0, 1)[:, None], w, 1).astype(np.float32)
    x = cv2.resize(rgb, (14 * round(518 * w / h / 14), 518), interpolation=cv2.INTER_CUBIC) / 255.
    d = network(path, (x - [.485, .456, .406]) / [.229, .224, .225])
    d = cv2.resize(d, (w, h), interpolation=cv2.INTER_LINEAR)
    return np.sqrt(np.clip(d, 0, None) / d.max())


def polygons(shape, polys):
    m = np.zeros(shape, np.uint8)
    for p in polys:
        cv2.fillPoly(m, [np.array(p, np.int32)], 255)
    return cv2.GaussianBlur(m, (0, 0), 4).astype(np.float32) / 255


def stroke(shape, x0, y0, x1, y1, width):
    """Soft band from one point to another, and its direction."""
    yy, xx = np.mgrid[:shape[0], :shape[1]].astype(np.float32)
    d = np.array([x1 - x0, y1 - y0], np.float32)
    length = max(np.hypot(*d), 1)
    d /= length
    along = (xx - x0) * d[0] + (yy - y0) * d[1]
    side = np.abs((xx - x0) * d[1] - (yy - y0) * d[0])
    end = np.clip((along + 6) / 10, 0, 1) * np.clip((length + 10 - along) / 14, 0, 1)
    return end * np.clip((width * .72 - side) / (width * .25 + 2), 0, 1), d


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def hues(hsv, ranges):
    """Mask of the hue ranges [from, to, least saturation, least value]."""
    m = np.zeros(hsv.shape[:2], np.float32)
    for lo, hi, s, v in ranges:
        h = hsv[..., 0]
        m = np.maximum(m, step(lo - 6, lo + 2, h) * step(hi + 6, hi - 2, h) * step(s - .06, s + .08, hsv[..., 1]) * step(v - .06, v + .08, hsv[..., 2]))
    return m


def behind(rgb, known):
    """Carries the sky on behind the land: averages known pixels ever more widely."""
    levels, c, k = [], rgb.astype(np.float32) * known[..., None], known.astype(np.float32)
    while min(k.shape) > 2:
        levels.append((c, k))
        size = (max(1, k.shape[1] // 2), max(1, k.shape[0] // 2))
        c, k = cv2.resize(c, size, interpolation=cv2.INTER_AREA), cv2.resize(k, size, interpolation=cv2.INTER_AREA)
    fill = c / np.maximum(k, 1e-4)[..., None]
    for c, k in reversed(levels):
        fill = cv2.resize(fill, (k.shape[1], k.shape[0]), interpolation=cv2.INTER_LINEAR)
        a = np.clip(k * 1.5, 0, 1)[..., None]
        fill = c / np.maximum(k, 1e-4)[..., None] * a + fill * (1 - a)
    return fill


def build(name, d, pictures, models, cache):
    rgb = np.asarray(Image.open(os.path.join(pictures, d["source"])).convert("RGB"))
    shape = rgb.shape[:2]
    h, w = shape
    folder = os.path.join(OUT, name)
    os.makedirs(folder, exist_ok=True)
    big = cached(cache, name + "_big", lambda: enlarge(rgb, models))
    near = cached(cache, name + "_near", lambda: nearness(rgb, models)).astype(np.float32)
    Image.fromarray(big).save(os.path.join(folder, "picture.webp"), quality=88, method=4)

    f = rgb.astype(np.float32) / 255
    hsv = cv2.cvtColor(f, cv2.COLOR_RGB2HSV)
    luma = f @ np.array([.3, .59, .11], np.float32)
    enclosed = d.get("enclosed", False)
    sky = np.zeros(shape, np.float32) if enclosed else step(.075, .03, near)
    sky = cv2.GaussianBlur(sky, (0, 0), .7)

    # Painted edges: movement stops short of them so nothing solid smears.
    edge = (cv2.morphologyEx(near, cv2.MORPH_GRADIENT, np.ones((3, 3), np.uint8)) > .05).astype(np.uint8)
    room = step(1, 14, cv2.distanceTransform(1 - edge, cv2.DIST_L2, 5))

    flow = np.zeros((h, w, 2), np.float32)
    fall = np.zeros(shape, np.float32)
    for x0, y0, x1, y1, width in d.get("falls", []):
        m, way = stroke(shape, x0, y0, x1, y1, width)
        # Foam is brighter than the rock around it.
        local = cv2.GaussianBlur(luma, (0, 0), max(width * .9, 8))
        m *= .25 + .75 * step(-.06, .07, luma - local)
        # Whatever stands in front of the fall, a bridge or a roof, stays put.
        core = m > .7
        if core.sum() > 40:
            yy = np.mgrid[:h, :w][0]
            rows = np.unique(yy[core])
            middle = [np.median(near[y][core[y]]) for y in rows]
            run = cv2.blur(cv2.medianBlur(np.float32(middle)[:, None], 5), (1, 41))[:, 0]
            level = np.interp(np.arange(h), rows, run)[:, None]
            solid = (np.abs(near - level) > .07).astype(np.uint8)
            solid = cv2.dilate(cv2.morphologyEx(solid, cv2.MORPH_OPEN, np.ones((2, 2), np.uint8)), np.ones((3, 3), np.uint8))
            m *= 1 - cv2.GaussianBlur(solid.astype(np.float32), (0, 0), 1)
        fall = np.maximum(fall, m)
        flow += way * m[..., None] * (.55 + .45 * min(abs(y1 - y0) / 120., 1))
    for x0, y0, x1, y1, width in d.get("smoke", []):
        m, way = stroke(shape, x0, y0, x1, y1, width)
        m = cv2.GaussianBlur(m, (0, 0), 6) * (1 - fall)
        flow += way * m[..., None] * .3
    clouds = polygons(shape, d.get("clouds", [])) * room * (1 - sky) * step(.95, .7, near)
    clouds *= 1 - np.clip(fall * 2, 0, 1)
    flow[..., 0] += clouds * .22

    water = polygons(shape, d.get("water", []))
    if d.get("water"):
        lo, hi = d.get("water_hue", [150, 230])
        water *= step(lo - 12, lo + 4, hsv[..., 0]) * step(hi + 12, hi - 4, hsv[..., 0]) if hi - lo < 350 else 1
        water = cv2.GaussianBlur(cv2.morphologyEx(water, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8)), (0, 0), 1.2) * (1 - fall)
    leaves = np.zeros(shape, np.float32)
    if d.get("leaves"):
        leaves = hues(hsv, d["leaf_hues"]) * (1 if d["leaves"] == "all" else polygons(shape, d["leaves"]))
        leaves = cv2.GaussianBlur(leaves, (0, 0), 3) * (1 - water) * (1 - fall) * (1 - sky)
    lights = np.zeros(shape, np.float32)
    if d.get("glow_hues"):
        lights = hues(hsv, d["glow_hues"]) * step(.08, .25, luma - cv2.GaussianBlur(luma, (0, 0), 26)) * (1 - sky)
        lights = np.clip(cv2.GaussianBlur(lights, (0, 0), 1) + .6 * cv2.GaussianBlur(lights, (0, 0), 7), 0, 1)
    if d.get("crystal"):
        c = step(.2, .4, luma - cv2.GaussianBlur(luma, (0, 0), 40) + .1) * step(.05, .2, near) * (1 - fall) * (1 - water)
        lights = np.maximum(lights, cv2.GaussianBlur(c, (0, 0), 3) * .6 * d["crystal"])

    # Clouds drift; stars, a moon and anything named "still" keep their place.
    drift = np.ones(shape, np.float32)
    if d.get("stars"):
        drift = np.repeat(step(.25, .95, np.arange(h) / d["horizon"])[:, None], w, 1).astype(np.float32) * .9
    for x, y, r in d.get("still", []):
        yy, xx = np.mgrid[:h, :w]
        drift *= step(r, r * 2, np.hypot(xx - x, yy - y))
    clear = cv2.erode((sky > .97).astype(np.uint8), np.ones((5, 5), np.uint8))
    if clear.sum() < 200:
        clear = (near < np.percentile(near, 6)).astype(np.uint8)
    plate = behind(f, clear)
    a = np.clip(drift * 247 + 8, 8, 255)
    Image.fromarray(np.dstack([np.clip(plate * 255 + .5, 0, 255), a]).astype(np.uint8)).save(
        os.path.join(folder, "sky.webp"), quality=93, method=4, exact=True)

    enc = lambda v: np.clip(np.rint(v * 127 + 128), 0, 255)
    Image.fromarray(np.dstack([enc(flow[..., 0]), enc(flow[..., 1]), water * 255, leaves * 255]).astype(np.uint8)).save(os.path.join(folder, "motion.png"))
    Image.fromarray(np.dstack([near * 255, sky * 255, lights * 255, fall * 255]).clip(0, 255).astype(np.uint8)).save(os.path.join(folder, "maps.png"))
    path = os.path.join(folder, "landscape.tres")
    if not os.path.exists(path):
        open(path, "w").write(first_look(name, d, f, near, sky, w, h))
        print("  wrote a first landscape.tres to adjust by hand")


def first_look(name, d, f, near, sky, w, h):
    """Light and air read off the picture itself."""
    col = lambda c: "Color(%.3f, %.3f, %.3f, 1)" % tuple(np.clip(c, 0, 1))
    sx, sy, strength = d["sun"]
    x, y = int(np.clip(sx, 30, w - 30)), int(np.clip(sy, 30, h - 30))
    sun = f[y - 30:y + 30, x - 30:x + 30].reshape(-1, 3).mean(0)
    sun = sun / sun.max()
    sun = sun * .75 + .25 * sun.mean() + .25 * (1 - sun.mean()) * np.array([1, .9, .8])
    sun = sun / sun.max()
    far = f[(near > .1) & (near < .35)]
    mist = np.median(far, 0) if len(far) > 500 else f.reshape(-1, 3).mean(0)
    whole = f[:int(h * .8)].reshape(-1, 3).mean(0)
    shade = whole / whole.max()
    shade = shade * .65 + .35 * shade.mean()
    rows = f[:max(8, h // 40)].reshape(-1, 3).mean(0)
    order = list(json.load(open(os.path.join(HERE, "landscapes.json")))).index(name)
    return f"""[gd_resource type="Resource" script_class="HorizonLandscape" load_steps=2 format=3]

[ext_resource type="Script" path="res://world/first_horizon/horizon_landscape.gd" id="1"]

[resource]
script = ExtResource("1")
title = "{d['title']}"
description = "{d['description']}"
order = {order}
horizon = {d['horizon'] / h:.4f}
sun_at = Vector2({sx / w:.4f}, {sy / h:.4f})
sun_color = {col(sun)}
sun_energy = {1.2 + 2. * strength:.2f}
key_color = {col(sun * .5 + .5 * np.array([1, .97, .93]))}
key_energy = {.55 + .55 * whole.mean():.2f}
ambient_color = {col(shade)}
ambient_energy = {.22 + .36 * whole.mean():.2f}
mist_color = {col(mist)}
zenith_color = {col(rows)}
stars = {d.get('stars', 0)}
aurora = {d.get('aurora', 0)}
crystal = {d.get('crystal', 0)}
surf = {d.get('surf', 0)}
underwater = {d.get('underwater', 0)}
"""


if __name__ == "__main__":
    a = argparse.ArgumentParser()
    a.add_argument("pictures")
    a.add_argument("ids", nargs="*")
    a.add_argument("--models")
    a.add_argument("--cache")
    a = a.parse_args()
    lands = json.load(open(os.path.join(HERE, "landscapes.json")))
    for key in a.ids or lands:
        print(key, flush=True)
        build(key, lands[key], a.pictures, a.models, a.cache)
