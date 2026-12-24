"""The people's faces: humans, elves, dwarves, orcs and goblins.

Each is a set of MakeHuman (CC0) targets on the shared head, so any of the
painted face layers and any hairstyle fits it. None is drawn from a real person.
"""
import numpy as np

from heads import bigger_eyes, blend, canonical, macro, register, ss, v

SOFT = {  # the hand all these faces share: clear planes, full lips, open eyes
    "nose/nose-scale-horiz-decr": 0.40,
    "nose/nose-point-width-decr": 0.35,
    "nose/nose-hump-decr": 0.15,
    "mouth/mouth-upperlip-volume-incr": 0.40,
    "mouth/mouth-lowerlip-volume-incr": 0.12,
    "mouth/mouth-cupidsbow-incr": 0.35,
    "mouth/mouth-scale-horiz-incr": 0.22,
    "cheek/l-cheek-bones-incr": 0.22,
    "cheek/l-cheek-volume-decr": 0.15,
    "chin/chin-width-decr": 0.40,
    "chin/chin-prominent-incr": 0.25,
    "head/head-fat-decr": 0.30,
    "eyes/l-eye-scale-incr": 0.90,
    "eyes/l-eye-corner2-up": 0.20,
    "neck/neck-scale-vert-incr": 0.35,
    "neck/neck-scale-horiz-decr": 0.25,
    "fu:eyeBlinkLeft": 0.13,
    "fu:eyeBlinkRight": 0.13,
    "fu:mouthSmileLeft": 0.12,
    "fu:mouthSmileRight": 0.12,
    "fu:browDownLeft": 0.08,
    "fu:browDownRight": 0.08,
}
STRONG = {
    "nose/nose-scale-vert-incr": 0.15,
    "nose/nose-scale-horiz-decr": 0.15,
    "mouth/mouth-lowerlip-volume-incr": 0.05,
    "mouth/mouth-scale-horiz-incr": 0.20,
    "cheek/l-cheek-bones-incr": 0.35,
    "cheek/l-cheek-volume-decr": 0.25,
    "head/head-fat-decr": 0.20,
    "eyebrows/eyebrows-trans-forward": 0.20,
    "fu:eyeBlinkLeft": 0.12,
    "fu:eyeBlinkRight": 0.12,
    "eyes/l-eye-scale-incr": 0.65,
    "chin/chin-width-incr": 0.25,
    "chin/chin-prominent-incr": 0.35,
    "chin/chin-bones-incr": 0.3,
    "neck/neck-scale-horiz-incr": 0.35,
    "neck/neck-scale-vert-incr": 0.25,
    "fu:browDownLeft": 0.15,
    "fu:browDownRight": 0.15,
    "fu:mouthSmileLeft": 0.08,
    "fu:mouthSmileRight": 0.08,
}
E, A, K = (0.75, 0.15, 0.10), (0.15, 0.80, 0.05), (0.10, 0.05, 0.85)
MIX, S = (0.4, 0.3, 0.3), (0.45, 0.05, 0.5)
F = lambda anc, age="young", **t: ("female", age, anc, SOFT, t)
M = lambda anc, age="young", **t: ("male", age, anc, STRONG, t)
# keys: short names below; positive only
T = dict(
    hook="nose/nose-hump-incr", snub="nose/nose-point-up", drop="nose/nose-point-down", bigger_nose="nose/nose-scale-horiz-incr",
    long_nose="nose/nose-scale-vert-incr", broad_nose="nose/nose-flaring-incr", greek="nose/nose-greek-incr", deep_nose="nose/nose-scale-depth-incr", ball="nose/nose-volume-incr",
    wide_mouth="mouth/mouth-scale-horiz-incr", small_mouth="mouth/mouth-scale-horiz-decr", smile="mouth/mouth-angles-up", grim="mouth/mouth-angles-down", thin="mouth/mouth-upperlip-volume-decr",
    round="head/head-round", square="head/head-square", oval="head/head-oval", triangle="head/head-invertedtriangular", diamond="head/head-diamond", long="head/head-rectangular", fat="head/head-fat-incr", gaunt="head/head-fat-decr", old="head/head-age-incr",
    jaw="chin/chin-width-incr", slim_jaw="chin/chin-width-decr", chin="chin/chin-height-incr", weak="chin/chin-prominent-decr", out_chin="chin/chin-prominent-incr", under="chin/chin-prognathism-incr", cleft="chin/chin-cleft-incr",
    cheeks="cheek/l-cheek-volume-incr", hollow="cheek/l-cheek-volume-decr", bones="cheek/l-cheek-bones-incr",
    up_eyes="eyes/l-eye-corner2-up", down_eyes="eyes/l-eye-corner2-down", bags="eyes/l-eye-bag-incr", wide_eyes="eyes/l-eye-trans-out", close_eyes="eyes/l-eye-trans-in", hood="eyes/l-eye-eyefold-down",
    brow_up="eyebrows/eyebrows-angle-up", brow_down="eyebrows/eyebrows-trans-down", heavy="eyebrows/eyebrows-trans-forward", low_brow="forehead/forehead-trans-backward", temple="forehead/forehead-temple-incr",
    pointed="ears/l-ear-shape-pointed", big_ears="ears/l-ear-scale-incr", wing="ears/l-ear-wing-incr", double="neck/neck-double-incr", thick="neck/neck-scale-horiz-incr",
)
PEOPLE = {
    # humans: women
    "f_soft": F(E, round=0.3, snub=0.5, smile=0.4, cheeks=0.35),
    "f_keen": F(MIX, hook=0.45, slim_jaw=0.5, up_eyes=0.5, gaunt=0.3, long_nose=0.2),
    "f_calm": F(A, oval=0.5, cheeks=0.25, small_mouth=0.2, slim_jaw=0.3),
    "f_warm": F(K, wide_mouth=0.35, smile=0.4, round=0.3, broad_nose=0.2),
    "f_strong": F(S, jaw=0.4, square=0.35, bones=0.5, heavy=0.3, wide_mouth=0.2),
    "f_young": F(E, "child", snub=0.4, cheeks=0.4, smile=0.4),
    "f_old": F(E, "old", hook=0.35, cheeks=0.3, smile=0.5, bags=0.3),
    "f_old2": F(K, "old", bones=0.5, gaunt=0.3, wide_mouth=0.2),
    # humans: men
    "m_open": M(E, smile=0.3, oval=0.3, snub=0.2),
    "m_keen": M(MIX, hook=0.6, long=0.4, hollow=0.4, long_nose=0.3),
    "m_broad": M(K, square=0.4, jaw=0.35, broad_nose=0.3, wide_mouth=0.3),
    "m_calm": M(A, oval=0.3, bones=0.4, small_mouth=0.1),
    "m_round": M(S, round=0.7, fat=0.5, ball=0.5, double=0.4, smile=0.4),
    "m_young": M(MIX, "child", snub=0.3, wing=0.4, smile=0.3),
    "m_old": M(E, "old", hook=0.5, hollow=0.4, long_nose=0.3, bags=0.4, big_ears=0.3),
    "m_old2": M(A, "old", round=0.4, smile=0.6, cheeks=0.3),
    # elves: long planes, any age
    "elf_f": F(E, triangle=0.4, bones=0.3, up_eyes=0.8, slim_jaw=0.6, long=0.2, brow_up=0.5),
    "elf_f2": F(K, oval=0.5, bones=0.35, up_eyes=0.7, slim_jaw=0.5, brow_up=0.4),
    "elf_m": M(A, triangle=0.4, bones=0.35, up_eyes=0.8, slim_jaw=0.7, long=0.35, brow_up=0.6),
    "elf_m2": M(MIX, "old", long=0.5, hollow=0.5, up_eyes=0.6, slim_jaw=0.7, greek=0.4, brow_up=0.5),
    # dwarves: broad bones under a big skull
    "dwarf_m": M(E, square=0.7, jaw=0.8, bigger_nose=1.0, ball=0.9, deep_nose=0.4, heavy=0.6, cheeks=0.4, thick=0.6),
    "dwarf_m2": M(S, "old", round=0.5, jaw=0.6, bigger_nose=0.8, hook=0.7, heavy=0.5, bags=0.4, thick=0.6),
    "dwarf_f": F(E, round=0.6, jaw=0.6, bigger_nose=0.7, ball=0.5, cheeks=0.6, smile=0.4, wide_mouth=0.2),
    "dwarf_f2": F(K, square=0.5, jaw=0.7, bigger_nose=0.6, broad_nose=0.4, bones=0.5, heavy=0.4),
    # orcs: heavy brow and lower jaw, short nose
    "orc_f": F(K, square=0.5, jaw=0.7, under=0.55, heavy=0.5, broad_nose=0.6, snub=0.5, bones=0.7, wide_mouth=0.5, brow_down=0.4),
    "orc_m": M(S, square=0.8, jaw=1.0, under=0.8, heavy=0.65, broad_nose=0.7, snub=0.5, bones=0.6, wide_mouth=0.6, brow_down=0.5, low_brow=0.4, thick=0.8),
    # goblins: wide cheeks, long nose, tapering chin
    "goblin_m": M(E, triangle=1.0, slim_jaw=0.9, hook=0.7, long_nose=0.9, deep_nose=0.9, drop=0.5, wide_mouth=0.9, bones=0.9, wide_eyes=0.4, chin=0.3, gaunt=0.5),
    "goblin_f": F(MIX, triangle=1.0, slim_jaw=0.8, long_nose=0.6, deep_nose=0.6, wide_mouth=0.6, bones=0.8, up_eyes=0.8, wide_eyes=0.4, snub=0.4),
    # lamia: high bones, long eyes, a narrow chin
    "lamia_f": F(MIX, bones=0.6, up_eyes=0.7, slim_jaw=0.45, triangle=0.25, gaunt=0.3, brow_up=0.35, wide_mouth=0.2),
    "lamia_f2": F(K, oval=0.4, bones=0.7, up_eyes=0.55, jaw=0.2, broad_nose=0.3, heavy=0.2, wide_mouth=0.35),
    "lamia_f3": F(A, diamond=0.4, bones=0.5, up_eyes=0.8, small_mouth=0.1, greek=0.3, long=0.2, brow_up=0.3),
    "lamia_m": M(MIX, square=0.35, jaw=0.35, bones=0.6, up_eyes=0.5, heavy=0.35, hollow=0.3),
    "lamia_m2": M(S, long=0.35, bones=0.7, up_eyes=0.6, slim_jaw=0.3, hook=0.35, hollow=0.4, brow_up=0.3),
    # fire-winged: strong bones, a level brow, a full mouth
    "ember_f": F(A, square=0.35, jaw=0.35, bones=0.7, up_eyes=0.45, broad_nose=0.25, wide_mouth=0.3, brow_up=0.2, thick=0.2),
    "ember_f2": F(MIX, diamond=0.35, jaw=0.25, bones=0.8, up_eyes=0.5, greek=0.35, long=0.2, wide_mouth=0.2),
    "ember_m": M(S, square=0.55, jaw=0.7, bones=0.55, heavy=0.5, greek=0.35, wide_mouth=0.2, brow_down=0.3, chin=0.3),
    "ember_m2": M(MIX, long=0.3, jaw=0.45, bones=0.75, hollow=0.45, hook=0.35, heavy=0.35, up_eyes=0.3),
}
EYES = dict(ember=1.16, lamia=1.10, elf=1.30, dwarf=1.12, orc=1.05, goblin=1.42)
EARS = dict(elf=(1.10, 0.62, -0.42), goblin=(1.45, 0.60, -0.50), orc=(0.20, 0.32, -0.26))


def ears(U, out, up, back):
    """Draw the upper ear out into a point."""
    N = canonical()
    x, y = np.abs(N[:, 0]), N[:, 1]
    w = ss(0.80, 0.93, x) * (y > 6.75) * (y < 7.75) * (N[:, 2] > -0.55) * (N[:, 2] < 0.55)
    t = ss(6.92, 7.50, y) ** 1.6 * w
    d = np.stack([np.sign(N[:, 0]) * out, np.full(len(N), up), np.full(len(N), back)], 1)
    U = U + d * t[:, None]
    # narrow toward the tip so it ends in a point, not a paddle
    for s in (1, -1):
        k = (t > 0.05) & (N[:, 0] * s > 0)
        c = np.array([s * 0.88, 7.15, -0.02])
        ax = np.array([s * out, up, back]) / np.linalg.norm([out, up, back])
        r = U[k] - c
        along = r @ ax
        perp = r - along[:, None] * ax
        U[k] = c + along[:, None] * ax + perp * (1 - 0.45 * t[k])[:, None]
    return U


def uneven(name):
    """No face has two equal halves: a little of MakeHuman's asymmetry, its own for each."""
    rng = np.random.default_rng(list(name.encode()))
    parts = ["brown-1", "brown-2", "cheek-1", "cheek-2", "eye-3", "jaw-1", "jaw-3", "mouth-1", "mouth-2", "nose-1", "nose-4", "ear-1", "temple-1"]
    return {f"asym/asym-{p}-{rng.choice(['l', 'r'])}": float(rng.uniform(0.10, 0.45)) for p in rng.choice(parts, 7, replace=False)}


def person(name):
    return moved(name, {})


def moved(name, extra):
    """The face `name` with more targets added, still standing where it stood."""
    sex, age, anc, base, t = PEOPLE[name]
    w = {**macro(sex, age, anc, 0.6 if age == "young" else 0), **base}
    for k, a in t.items():
        w[T[k]] = w.get(T[k], 0) + 1.25 * a  # what is their own counts for more than what is shared
    for n, a in uneven(name).items():
        w[n] = w.get(n, 0) + a
    kin = name.split("_")[0]
    big = EYES.get(kin, 1.25 if sex == "female" else 1.16)
    U0 = bigger_eyes(v + blend(w), big)
    U = register(U0, 1.0)
    # same distance from eyes to chin and crown as the painted head
    c = canonical()
    head = c[:, 1] > 6.2
    k = np.ptp(c[head][:, 1]) / np.ptp(U[head][:, 1])
    U = register(U, k)
    if extra:
        U = (bigger_eyes(v + blend(w) + blend(extra), big) - U0[0]) * k + U[0]
    if kin in EARS:
        U = ears(U, *EARS[kin])
    return U
