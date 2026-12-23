## Every fighting pose, written as places in the figure's own space.
##
## A key holds only what changes from the key before. Lengths are metres on a
## figure of Liora's size and grow with the body. Triples are (right, up, forward).
##   t      seconds             ease   how the body gets here: s smooth, a gathers
##                              speed (a blow), o runs out of speed (its follow-through)
##   hip    hips moved          turn   hips turned left, degrees
##   lean   spine: bend forward, lean right, twist left
##   look   neck and head, same order
##   fl fr  feet; yl yr their turn to the left; pl pr heel lifted, degrees
##   r l    palms, measured from between the shoulders
##   ra la  where the thumb side (the blade) points; rp lp where the palm faces
##   on     metres along the weapon from right hand to left; none lets go of it
##   tip    the whole body from the hips: bend forward, lean right (for falling)
##   knee   how far the knees point up rather than ahead
##   re le  elbows: outward, up, back.  rc lc fingers curled.  straight: fists
extends RefCounted

const NO := INF

const BASE := {
	hip = Vector3(0, -0.075, 0), turn = -30.0, lean = Vector3(9, 0, -6), look = Vector3(-5, 0, 34),
	fl = Vector3(-0.12, 0, 0.20), fr = Vector3(0.15, 0, -0.24), yl = -6.0, yr = -48.0, pl = 0.0, pr = 14.0,
	r = Vector3(0.12, 0.0, 0.24), l = Vector3(-0.10, -0.02, 0.36),
	ra = Vector3(0, 1, 0), la = Vector3(0, 1, 0), rp = Vector3(-1, -0.2, 0), lp = Vector3(1, -0.2, 0), tip = Vector3.ZERO, knee = 0.0,
	re = Vector3(0.45, -1, 0.1), le = Vector3(0.45, -1, 0.1), rc = 82.0, lc = 82.0, on = NO, right_straight = 0.0, left_straight = 0.0,
}

const STANCE := {
	"fists": {right_straight = 1.0, left_straight = 1.0},
	"dagger": {r = Vector3(0.17, -0.20, 0.32), ra = Vector3(-0.25, 0.42, 0.87), rp = Vector3(-0.95, 0.25, -0.2), rc = 74.0,
		l = Vector3(-0.08, -0.06, 0.30), lc = 34.0, left_straight = 1.0, lp = Vector3(0.7, 0.1, 0.7)},
	"longsword": {r = Vector3(0.10, -0.30, 0.30), ra = Vector3(-0.16, 0.72, 0.62), rp = Vector3(-0.95, -0.1, 0.1), on = -0.15, rc = 74.0, lc = 74.0,
		re = Vector3(0.7, -1, 0.3), le = Vector3(0.6, -1, 0.2)},
	"spear": {r = Vector3(0.20, -0.36, 0.02), ra = Vector3(-0.22, 0.16, 0.96), rp = Vector3(-0.9, 0.0, -0.2), on = 0.46, lp = Vector3(0.45, 0.85, -0.1), rc = 74.0, lc = 74.0,
		re = Vector3(0.9, -0.4, 0.8), le = Vector3(0.6, -1, 0)},
	"staff": {r = Vector3(0.17, -0.36, 0.16), ra = Vector3(-0.45, 0.68, 0.58), rp = Vector3(-0.8, -0.3, 0.3), on = 0.44, lp = Vector3(0.8, 0.3, -0.4), rc = 74.0, lc = 74.0,
		re = Vector3(0.8, -0.8, 0.5), le = Vector3(0.8, -0.8, 0)},
}

const GUARD := {
	"fists": {hip = Vector3(0, -0.10, -0.03), lean = Vector3(15, 0, -4), look = Vector3(4, 0, 32), r = Vector3(0.075, 0.07, 0.19), l = Vector3(-0.075, 0.08, 0.23),
		re = Vector3(0.15, -1, -0.2), le = Vector3(0.15, -1, -0.2)},
	"dagger": {hip = Vector3(0, -0.10, -0.03), lean = Vector3(13, 0, -4), r = Vector3(0.10, 0.00, 0.33), ra = Vector3(-0.75, 0.62, 0.15), rp = Vector3(-0.3, -0.5, -0.8),
		l = Vector3(-0.10, 0.03, 0.27), lc = 30.0, lp = Vector3(0.2, 0.1, 1.0)},
	"longsword": {hip = Vector3(0, -0.09, -0.03), lean = Vector3(10, 0, -4), r = Vector3(0.20, -0.02, 0.33), ra = Vector3(-0.72, 0.66, 0.20), rp = Vector3(-0.4, -0.6, 0.6), on = -0.15,
		re = Vector3(1, -0.6, 0.1), le = Vector3(0.5, -1, 0)},
	"spear": {hip = Vector3(0, -0.10, -0.03), lean = Vector3(11, 0, -4), r = Vector3(0.24, -0.26, 0.26), ra = Vector3(-0.72, 0.68, 0.10), rp = Vector3(-0.3, -0.3, -0.9), on = 0.52, lp = Vector3(0.2, 0.2, 0.9)},
	"staff": {hip = Vector3(0, -0.10, -0.03), lean = Vector3(11, 0, -4), r = Vector3(0.26, -0.20, 0.32), ra = Vector3(-0.80, 0.60, 0.05), rp = Vector3(-0.3, -0.3, -0.9), on = 0.54, lp = Vector3(0.2, 0.2, 0.9)},
}

## Blows. The last key always returns to the stance.
const BLOWS := {
	"fists": {
		"light1": [  # jab
			{t = 0.06, hip = Vector3(0.01, -0.09, -0.02), l = Vector3(-0.11, -0.04, 0.29), lean = Vector3(8, 0, -2)},
			{t = 0.15, ease = "a", hip = Vector3(-0.02, -0.09, 0.09), turn = -44.0, lean = Vector3(10, 0, -20), look = Vector3(-5, 0, 58), l = Vector3(0.0, 0.05, 0.66), lp = Vector3(0, -1, 0), le = Vector3(0.9, -0.5, 0),
				fl = Vector3(-0.10, 0, 0.30), r = Vector3(0.09, 0.03, 0.17)},
			{t = 0.21, ease = "o", l = Vector3(0.0, 0.05, 0.67)}],
		"light2": [  # cross
			{t = 0.06, r = Vector3(0.14, 0.02, 0.17), turn = -36.0},
			{t = 0.17, ease = "a", hip = Vector3(-0.02, -0.10, 0.13), turn = 20.0, lean = Vector3(12, 0, 24), look = Vector3(-6, 0, -34), r = Vector3(-0.01, 0.05, 0.70), rp = Vector3(0, -1, 0), re = Vector3(0.9, -0.4, 0),
				l = Vector3(-0.08, 0.02, 0.18), pr = 46.0, yr = -12.0, fr = Vector3(0.13, 0, -0.18), fl = Vector3(-0.12, 0, 0.26)},
			{t = 0.24, ease = "o", r = Vector3(-0.02, 0.05, 0.71)}],
		"light3": [  # lead hook
			{t = 0.12, hip = Vector3(-0.03, -0.12, 0.04), turn = 6.0, lean = Vector3(12, -8, 20), look = Vector3(-4, 4, -18), l = Vector3(-0.32, -0.06, 0.16), le = Vector3(1, -0.1, 0.2), lp = Vector3(1, -0.3, 0.1)},
			{t = 0.25, ease = "a", hip = Vector3(0.03, -0.07, 0.10), turn = -52.0, lean = Vector3(8, 4, -28), look = Vector3(-5, 0, 72), l = Vector3(0.06, 0.07, 0.46), left_straight = 0.0, la = Vector3(-0.1, 1, 0.1), lp = Vector3(0.45, 0, -0.9),
				yl = -46.0, pl = 34.0, fl = Vector3(-0.12, 0, 0.24)},
			{t = 0.36, ease = "o", l = Vector3(0.20, 0.03, 0.34), turn = -58.0}],
		"heavy": [  # roundhouse kick
			{t = 0.20, hip = Vector3(0.02, -0.12, 0.02), turn = -20.0, lean = Vector3(12, 0, 4), yl = 20.0, r = Vector3(0.12, 0.02, 0.2)},
			{t = 0.33, ease = "a", hip = Vector3(-0.06, -0.03, 0.12), turn = 34.0, lean = Vector3(0, -12, 6), look = Vector3(0, 8, -28), fr = Vector3(0.36, 0.62, 0.06), yr = -10.0, pr = 60.0, yl = 58.0, fl = Vector3(-0.10, 0, 0.18)},
			{t = 0.44, ease = "a", hip = Vector3(-0.09, 0.0, 0.16), turn = 76.0, lean = Vector3(-8, -24, 0), look = Vector3(4, 16, -62), fr = Vector3(0.04, 1.00, 0.80), yr = 62.0, pr = 72.0, yl = 100.0, pl = 12.0,
				r = Vector3(0.32, -0.22, -0.04), l = Vector3(-0.10, 0.02, 0.24)},
			{t = 0.52, ease = "o", fr = Vector3(-0.16, 0.92, 0.76), turn = 86.0},
			{t = 0.70, fr = Vector3(0.20, 0.32, 0.22), turn = 20.0, lean = Vector3(8, -4, 0), look = Vector3(-3, 2, -10), yl = 30.0, yr = -10.0, pr = 30.0, hip = Vector3(-0.03, -0.08, 0.06), r = Vector3(0.14, -0.02, 0.20)}],
	},
	"dagger": {
		"light1": [  # forehand slash
			{t = 0.08, turn = -46.0, lean = Vector3(8, 0, -16), look = Vector3(-4, 0, 54), r = Vector3(0.40, 0.02, 0.16), ra = Vector3(0.75, 0.45, 0.45), rp = Vector3(-0.6, 0.2, 0.8), re = Vector3(1, -0.3, 0.3)},
			{t = 0.18, ease = "a", hip = Vector3(0, -0.11, 0.10), turn = 6.0, lean = Vector3(13, 0, 14), look = Vector3(-5, 0, -14), r = Vector3(0.02, -0.06, 0.60), ra = Vector3(-0.15, 0.10, 1), rp = Vector3(-0.7, 0.75, 0), fl = Vector3(-0.12, 0, 0.32), pr = 34.0},
			{t = 0.27, ease = "o", turn = 14.0, r = Vector3(-0.26, -0.18, 0.40), ra = Vector3(-0.95, -0.1, 0.35), rp = Vector3(-0.2, 0.9, -0.3), re = Vector3(0.4, -0.8, -0.2)}],
		"light2": [  # backhand slash
			{t = 0.08, turn = 14.0, lean = Vector3(9, 0, 18), look = Vector3(-4, 0, -24), r = Vector3(-0.22, 0.02, 0.28), ra = Vector3(-0.85, 0.35, 0.3), rp = Vector3(-0.1, -0.9, -0.4), re = Vector3(0.5, -0.5, -0.3)},
			{t = 0.18, ease = "a", hip = Vector3(0, -0.11, 0.10), turn = -24.0, lean = Vector3(12, 0, -10), look = Vector3(-5, 0, 28), r = Vector3(0.10, -0.03, 0.60), ra = Vector3(0.05, 0.12, 1), rp = Vector3(0.1, -1, 0.1), fl = Vector3(-0.12, 0, 0.32)},
			{t = 0.27, ease = "o", turn = -42.0, r = Vector3(0.42, -0.02, 0.34), ra = Vector3(0.85, 0.2, 0.5), rp = Vector3(0.1, -1, 0.2), re = Vector3(1, -0.4, 0.2)}],
		"light3": [  # thrust
			{t = 0.13, hip = Vector3(0, -0.12, -0.04), turn = -48.0, lean = Vector3(10, 0, -12), look = Vector3(-5, 0, 54), r = Vector3(0.24, -0.26, 0.02), ra = Vector3(-0.1, 0.1, 1), rp = Vector3(-1, 0, 0), re = Vector3(0.4, -0.3, 1)},
			{t = 0.25, ease = "a", hip = Vector3(-0.02, -0.16, 0.20), turn = 18.0, lean = Vector3(16, 0, 20), look = Vector3(-10, 0, -32), r = Vector3(0.0, -0.03, 0.72), ra = Vector3(0, 0.04, 1), rp = Vector3(-0.5, -0.85, 0), re = Vector3(0.8, -0.6, 0),
				fl = Vector3(-0.13, 0, 0.44), pr = 44.0, yr = -24.0, l = Vector3(-0.18, -0.12, 0.08)},
			{t = 0.36, ease = "o", r = Vector3(0.0, -0.03, 0.72)}],
		"heavy": [  # crossing step and a long low thrust
			{t = 0.24, hip = Vector3(0.02, -0.18, -0.08), turn = -56.0, lean = Vector3(16, 0, -14), look = Vector3(-12, 0, 62), r = Vector3(0.28, -0.24, -0.06), ra = Vector3(0.0, 0.0, 1), rp = Vector3(-1, 0, 0), re = Vector3(0.5, -0.2, 1),
				l = Vector3(-0.10, -0.02, 0.42), lc = 16.0, lp = Vector3(0.2, -0.2, 1)},
			{t = 0.34, ease = "a", hip = Vector3(0, -0.14, 0.10), fl = Vector3(-0.12, 0.12, 0.38), pl = -12.0},
			{t = 0.45, ease = "a", hip = Vector3(-0.02, -0.27, 0.32), turn = 24.0, lean = Vector3(22, 0, 22), look = Vector3(-18, 0, -38), r = Vector3(0.0, 0.0, 0.74), ra = Vector3(0, 0.12, 1), rp = Vector3(-0.3, -0.95, 0), re = Vector3(0.8, -0.6, 0),
				fl = Vector3(-0.13, 0, 0.66), pl = 0.0, fr = Vector3(0.15, 0, -0.34), pr = 52.0, yr = -26.0, l = Vector3(-0.26, -0.16, -0.10)},
			{t = 0.62, ease = "o", r = Vector3(0.0, 0.0, 0.74)}],
	},
	"longsword": {
		"light1": [  # from the right shoulder down to the left hip
			{t = 0.17, hip = Vector3(0.02, -0.06, -0.04), turn = -48.0, lean = Vector3(4, 0, -16), look = Vector3(-4, 0, 60), r = Vector3(0.24, 0.06, 0.10), ra = Vector3(0.30, 0.90, -0.40), rp = Vector3(-0.6, 0, 0.8), re = Vector3(1, -0.3, 0.3), le = Vector3(0.3, -1, -0.2)},
			{t = 0.31, ease = "a", hip = Vector3(0, -0.12, 0.12), turn = 2.0, lean = Vector3(15, 0, 10), look = Vector3(-7, 0, -8), r = Vector3(0.02, -0.12, 0.50), ra = Vector3(-0.12, 0.28, 0.95), rp = Vector3(-0.9, 0.35, 0), fl = Vector3(-0.12, 0, 0.36), pr = 34.0},
			{t = 0.42, ease = "o", hip = Vector3(0, -0.13, 0.12), turn = 20.0, lean = Vector3(18, -4, 20), look = Vector3(-9, 0, -30), r = Vector3(-0.18, -0.40, 0.30), ra = Vector3(-0.72, -0.42, 0.55), rp = Vector3(-0.5, 0.8, 0), re = Vector3(0.4, -0.8, -0.4)}],
		"light2": [  # back across, level, from left to right
			{t = 0.16, hip = Vector3(-0.02, -0.10, 0.02), turn = 20.0, lean = Vector3(8, 0, 22), look = Vector3(-4, 0, -32), r = Vector3(-0.20, -0.10, 0.24), ra = Vector3(-0.90, 0.35, -0.25), rp = Vector3(0.0, -0.8, -0.6), re = Vector3(0.6, -0.3, -0.4), le = Vector3(0.9, -0.5, 0.3)},
			{t = 0.30, ease = "a", hip = Vector3(0, -0.12, 0.12), turn = -20.0, lean = Vector3(12, 0, -8), look = Vector3(-6, 0, 24), r = Vector3(0.08, -0.08, 0.50), ra = Vector3(0.0, 0.12, 1), rp = Vector3(0.1, -1, 0), fl = Vector3(-0.12, 0, 0.34)},
			{t = 0.41, ease = "o", turn = -44.0, lean = Vector3(10, 2, -22), look = Vector3(-5, 0, 60), r = Vector3(0.30, -0.12, 0.30), ra = Vector3(0.92, 0.10, 0.35), rp = Vector3(0.1, -1, 0), re = Vector3(1, -0.4, 0.5), le = Vector3(0.1, -1, -0.5)}],
		"light3": [  # thrust from the hip
			{t = 0.22, hip = Vector3(0.02, -0.12, -0.08), turn = -52.0, lean = Vector3(9, 0, -12), look = Vector3(-6, 0, 60), r = Vector3(0.26, -0.24, 0.02), ra = Vector3(-0.22, 0.12, 0.97), rp = Vector3(-0.9, -0.3, 0), re = Vector3(0.9, -0.3, 0.9)},
			{t = 0.38, ease = "a", hip = Vector3(-0.02, -0.17, 0.24), turn = -6.0, lean = Vector3(18, 0, 10), look = Vector3(-12, 0, 0), r = Vector3(0.03, -0.06, 0.60), ra = Vector3(-0.02, 0.06, 1), rp = Vector3(-0.6, -0.8, 0), fl = Vector3(-0.12, 0, 0.50), pr = 44.0, yr = -28.0},
			{t = 0.52, ease = "o", r = Vector3(0.03, -0.06, 0.60)}],
		"heavy": [  # overhead
			{t = 0.32, hip = Vector3(0.0, -0.03, -0.08), turn = -30.0, lean = Vector3(-10, 0, -6), look = Vector3(6, 0, 34), r = Vector3(0.08, 0.36, 0.06), ra = Vector3(0.05, 0.45, -0.90), rp = Vector3(-1, 0, 0), re = Vector3(0.7, 0.4, -0.7), le = Vector3(0.7, 0.4, -0.7), fl = Vector3(-0.12, 0.03, 0.14), pl = 16.0},
			{t = 0.44, r = Vector3(0.08, 0.38, 0.05), ra = Vector3(0.05, 0.35, -0.94), fl = Vector3(-0.12, 0.10, 0.26), pl = -8.0},
			{t = 0.62, ease = "a", hip = Vector3(0, -0.20, 0.20), turn = -4.0, lean = Vector3(26, 0, 2), look = Vector3(-14, 0, 4), r = Vector3(0.04, -0.14, 0.52), ra = Vector3(0, 0.10, 1), rp = Vector3(-1, 0, 0), re = Vector3(0.8, -0.8, 0), le = Vector3(0.8, -0.8, 0), fl = Vector3(-0.13, 0, 0.48), pl = 0.0, pr = 42.0},
			{t = 0.72, ease = "o", hip = Vector3(0, -0.24, 0.20), lean = Vector3(32, 0, 4), look = Vector3(-16, 0, 2), r = Vector3(0.02, -0.40, 0.38), ra = Vector3(-0.05, -0.50, 0.86)},
			{t = 0.86, r = Vector3(0.02, -0.40, 0.38)}],
	},
	"spear": {
		"light1": [  # thrust to the chest
			{t = 0.12, hip = Vector3(0.0, -0.10, -0.05), turn = -42.0, r = Vector3(0.24, -0.30, -0.12), on = 0.50},
			{t = 0.25, ease = "a", hip = Vector3(0, -0.13, 0.15), turn = -14.0, lean = Vector3(14, 0, 4), look = Vector3(-7, 0, 12), r = Vector3(0.12, -0.20, 0.34), ra = Vector3(-0.16, 0.12, 0.98), on = 0.20, fl = Vector3(-0.12, 0, 0.36), pr = 34.0},
			{t = 0.33, ease = "o", r = Vector3(0.12, -0.20, 0.34)}],
		"light2": [  # thrust high
			{t = 0.12, hip = Vector3(0.0, -0.09, -0.05), turn = -44.0, r = Vector3(0.24, -0.16, -0.08), ra = Vector3(-0.22, 0.04, 0.97), on = 0.48},
			{t = 0.25, ease = "a", hip = Vector3(0, -0.12, 0.17), turn = -8.0, lean = Vector3(13, 0, 8), look = Vector3(-7, 0, 4), r = Vector3(0.10, -0.06, 0.38), ra = Vector3(-0.14, 0.12, 0.98), on = 0.18, fl = Vector3(-0.12, 0, 0.38), pr = 38.0},
			{t = 0.33, ease = "o", r = Vector3(0.10, -0.06, 0.38)}],
		"light3": [  # wide sweep, right to left
			{t = 0.20, hip = Vector3(0.03, -0.10, -0.03), turn = -62.0, lean = Vector3(8, 0, -24), look = Vector3(-4, 0, 80), r = Vector3(0.24, -0.26, 0.08), ra = Vector3(0.75, 0.10, 0.62), rp = Vector3(-0.5, 0, 0.8), on = 0.34, lp = Vector3(0.0, 0.9, 0.3), re = Vector3(0.7, -0.6, 0.8), le = Vector3(0.1, -0.7, -0.8)},
			{t = 0.40, ease = "a", hip = Vector3(0, -0.14, 0.10), turn = 0.0, lean = Vector3(14, 0, 8), look = Vector3(-6, 0, -4), r = Vector3(0.12, -0.24, 0.32), ra = Vector3(0.0, 0.05, 1), rp = Vector3(-0.9, 0.3, 0), fl = Vector3(-0.13, 0, 0.30), pr = 36.0},
			{t = 0.54, ease = "o", turn = 26.0, lean = Vector3(12, 0, 24), look = Vector3(-5, 0, -42), r = Vector3(-0.02, -0.26, 0.34), ra = Vector3(-0.82, 0.02, 0.56), le = Vector3(0.9, -0.6, 0.6)}],
		"heavy": [  # full lunge
			{t = 0.32, hip = Vector3(0.03, -0.20, -0.14), turn = -58.0, lean = Vector3(10, 0, -14), look = Vector3(-6, 0, 68), r = Vector3(0.26, -0.22, -0.26), ra = Vector3(-0.24, 0.06, 0.97), on = 0.52, re = Vector3(0.7, -0.1, 1)},
			{t = 0.44, ease = "a", hip = Vector3(0, -0.15, 0.06), fl = Vector3(-0.12, 0.13, 0.36), pl = -12.0},
			{t = 0.57, ease = "a", hip = Vector3(-0.02, -0.29, 0.32), turn = 4.0, lean = Vector3(22, 0, 12), look = Vector3(-16, 0, -10), r = Vector3(0.06, -0.06, 0.52), ra = Vector3(-0.08, 0.10, 1), on = 0.12, fl = Vector3(-0.13, 0, 0.68), pl = 0.0, fr = Vector3(0.15, 0, -0.34), pr = 52.0, yr = -28.0, re = Vector3(0.8, -0.8, 0)},
			{t = 0.74, ease = "o", r = Vector3(0.06, -0.06, 0.52)}],
	},
	"staff": {
		"light1": [  # upper end, down from the right
			{t = 0.12, turn = -42.0, lean = Vector3(6, 0, -12), look = Vector3(-4, 0, 50), r = Vector3(0.22, -0.28, 0.10), ra = Vector3(0.15, 0.98, 0.0), on = 0.46},
			{t = 0.25, ease = "a", hip = Vector3(0, -0.12, 0.10), turn = -2.0, lean = Vector3(14, 0, 8), look = Vector3(-6, 0, -4), r = Vector3(0.14, -0.34, 0.22), ra = Vector3(-0.20, 0.38, 0.90), on = 0.36, fl = Vector3(-0.12, 0, 0.32), pr = 32.0},
			{t = 0.33, ease = "o", r = Vector3(0.10, -0.38, 0.22), ra = Vector3(-0.42, 0.16, 0.88)}],
		"light2": [  # lower end, up from the left hip
			{t = 0.10, turn = -20.0, r = Vector3(0.18, -0.36, 0.12), ra = Vector3(-0.42, 0.60, 0.68), on = 0.42},
			{t = 0.24, ease = "a", hip = Vector3(-0.01, -0.12, 0.10), turn = 26.0, lean = Vector3(12, 0, 24), look = Vector3(-6, 0, -44), r = Vector3(0.10, -0.16, 0.48), ra = Vector3(-0.20, 0.62, -0.76), rp = Vector3(-0.6, -0.7, -0.3), on = 0.44, lp = Vector3(0.8, 0.2, 0.5), le = Vector3(0.8, 0.0, 0.8), re = Vector3(0.8, -0.8, 0), pr = 40.0, yr = -24.0},
			{t = 0.32, ease = "o", r = Vector3(0.06, -0.06, 0.48), ra = Vector3(-0.20, 0.46, -0.86)}],
		"light3": [  # wide sweep
			{t = 0.18, hip = Vector3(0.03, -0.10, -0.03), turn = -60.0, lean = Vector3(8, 0, -24), look = Vector3(-4, 0, 78), r = Vector3(0.24, -0.26, 0.10), ra = Vector3(0.78, 0.18, 0.56), rp = Vector3(-0.5, 0, 0.8), on = 0.34, lp = Vector3(0.0, 0.9, 0.3), le = Vector3(0.1, -0.7, -0.8)},
			{t = 0.35, ease = "a", hip = Vector3(0, -0.14, 0.10), turn = 2.0, lean = Vector3(14, 0, 8), look = Vector3(-6, 0, -6), r = Vector3(0.12, -0.22, 0.34), ra = Vector3(0.0, 0.06, 1), rp = Vector3(-0.9, 0.3, 0), fl = Vector3(-0.13, 0, 0.30), pr = 36.0},
			{t = 0.48, ease = "o", turn = 28.0, lean = Vector3(12, 0, 24), look = Vector3(-5, 0, -44), r = Vector3(-0.02, -0.24, 0.34), ra = Vector3(-0.86, 0.05, 0.50), le = Vector3(0.9, -0.6, 0.6)}],
		"heavy": [  # overhead
			{t = 0.32, hip = Vector3(0.0, -0.03, -0.08), turn = -30.0, lean = Vector3(-10, 0, -8), look = Vector3(6, 0, 36), r = Vector3(0.12, 0.20, 0.26), ra = Vector3(-0.12, 0.55, -0.83), rp = Vector3(-0.8, -0.6, 0), on = 0.30, lp = Vector3(0.8, 0.5, 0.3), re = Vector3(0.9, -0.2, -0.4), le = Vector3(0.9, 0.5, -0.5), fl = Vector3(-0.12, 0.03, 0.14), pl = 16.0},
			{t = 0.44, r = Vector3(0.12, 0.23, 0.25), ra = Vector3(-0.12, 0.45, -0.88), fl = Vector3(-0.12, 0.10, 0.24), pl = -8.0},
			{t = 0.62, ease = "a", hip = Vector3(0, -0.20, 0.18), turn = -6.0, lean = Vector3(26, 0, 0), look = Vector3(-14, 0, 6), r = Vector3(0.09, -0.34, 0.26), ra = Vector3(-0.08, 0.10, 1), rp = Vector3(-1, 0, 0), on = 0.34, lp = Vector3(0.7, 0.7, 0), re = Vector3(0.8, -0.8, 0.4), le = Vector3(0.8, -0.8, 0), fl = Vector3(-0.13, 0, 0.42), pl = 0.0, pr = 42.0},
			{t = 0.72, ease = "o", hip = Vector3(0, -0.23, 0.18), lean = Vector3(31, 0, 2), r = Vector3(0.08, -0.42, 0.24), ra = Vector3(-0.08, -0.12, 0.99)},
			{t = 0.84, r = Vector3(0.08, -0.42, 0.24)}],
	},
}


## The whole pose at a moment: a stance or guard that breathes, a step, or keys.
static func pose(weapon: String, clip: String, t: float, length: float) -> Dictionary:
	var stance := stance_of(weapon)
	match clip:
		"stance", "guard":
			var p := stance if clip == "stance" else merged(stance, GUARD[weapon])
			return breathe(p, t / length)
		"step_f", "step_b", "step_l", "step_r":
			return step(stance, clip.right(1), t / length)
		"dodge_f", "dodge_b", "dodge_l", "dodge_r":
			return along(dodge(stance, clip.right(1)), stance, t, length)
	return along(shared(weapon, clip, stance, length), stance, t, length)


static func stance_of(weapon: String) -> Dictionary:
	return merged(BASE, STANCE[weapon])


static func merged(a: Dictionary, b: Dictionary) -> Dictionary:
	var out := a.duplicate()
	out.merge(b, true)
	return out


static func breathe(p: Dictionary, u: float) -> Dictionary:
	var out := p.duplicate()
	var a := sin(TAU * u)
	var b := sin(TAU * u * 2.0)
	out.hip += Vector3(0.010 * a, 0.006 * b, 0)
	out.lean += Vector3(1.1 * b, 0, 1.4 * a)
	out.look += Vector3(-0.8 * b, 0, -1.4 * a)
	out.r += Vector3(0.004 * a, 0.008 * b, 0.004 * b)
	out.l += Vector3(0.004 * a, 0.008 * b, -0.004 * b)
	return out


## Shuffling: the near foot opens the stance, the far one closes it. Drawn for
## 1.9 m/s at one stride a second, so each foot carries the body 0.95 m a stride.
static func step(p: Dictionary, way: String, u: float) -> Dictionary:
	var out := p.duplicate()
	var dir: Vector3 = {"f": Vector3(0, 0, 1), "b": Vector3(0, 0, -1), "l": Vector3(-1, 0, 0), "r": Vector3(1, 0, 0)}[way]
	var first := "fl" if way in ["f", "l"] else "fr"
	for foot in ["fl", "fr"]:
		# Two shuffles a stride; each foot is in the air for a little under half of one.
		var v := fposmod(u * 2.0 + (0.0 if foot == first else 0.5), 1.0)
		var travel := 0.95 * 0.5
		var off: float
		var up := 0.0
		if v < 0.42:
			var k := v / 0.42
			off = lerpf(-0.5, 0.5, k * k * (3.0 - 2.0 * k))
			up = sin(PI * k)
		else:
			off = lerpf(0.5, -0.5, (v - 0.42) / 0.58)
		out[foot] = p[foot] + dir * off * travel * 0.72 + Vector3(0, 0.055 * up, 0)
		out["p" + foot.right(1)] = p["p" + foot.right(1)] + up * 10.0
	out.hip = p.hip + Vector3(0, 0.014 * sin(TAU * u * 2.0), 0) + dir * 0.02 * sin(TAU * u * 2.0 + 1.0)
	out.lean = p.lean + Vector3(dir.z * 3.0, dir.x * 4.0, 0)
	return out


static func dodge(p: Dictionary, way: String) -> Array:
	var d: Vector3 = {"f": Vector3(0, 0, 1), "b": Vector3(0, 0, -1), "l": Vector3(-1, 0, 0), "r": Vector3(1, 0, 0)}[way]
	var lead := "fl" if way in ["f", "l"] else "fr"
	var rear := "fr" if lead == "fl" else "fl"
	var tuck := {r = p.r + Vector3(-0.02, -0.06, -0.04), l = p.l + Vector3(0.02, -0.06, -0.04)}
	var fly := {lead: p[lead] + d * 0.24 + Vector3(0, 0.15, 0), rear: p[rear] - d * 0.10 + Vector3(0, 0.13, 0)}
	var settle := {lead: p[lead] + d * 0.14, rear: p[rear] + d * 0.02}
	return [
		merged({t = 0.07, hip = p.hip + Vector3(0, -0.13, 0) + d * 0.05, lean = p.lean + Vector3(8.0 + d.z * 8.0, d.x * 10.0, 0)}, tuck),
		merged(fly, {t = 0.20, ease = "o", hip = p.hip + Vector3(0, 0.03, 0) + d * 0.08, lean = p.lean + Vector3(10.0 + d.z * 12.0, d.x * 16.0, 0), look = p.look + Vector3(-8.0 - d.z * 8.0, -d.x * 12.0, 0), pl = 24.0, pr = 34.0}),
		merged(settle, {t = 0.33, hip = p.hip + Vector3(0, -0.16, 0) - d * 0.02, pl = 0.0, pr = 24.0, lean = p.lean + Vector3(12, d.x * 4.0, 0)}),
	]


## Moves with one shape for every weapon, and the weapon's own blows.
static func shared(weapon: String, clip: String, p: Dictionary, length: float) -> Array:
	var guard := merged(p, GUARD[weapon])
	var away := Vector3(0.02, -0.05, -0.08)
	match clip:
		"block":
			return [merged(guard, {t = 0.0}),
				merged(guard, {t = 0.07, ease = "o", hip = guard.hip + Vector3(0, -0.03, -0.07), lean = guard.lean + Vector3(-5, 0, 0), r = guard.r + Vector3(0, -0.01, -0.09), l = guard.l + Vector3(0, -0.01, -0.09)}),
				merged(guard, {t = length})]
		"parry":
			return [merged(guard, {t = 0.0}),
				merged(guard, {t = 0.09, ease = "a", hip = guard.hip + Vector3(0, 0.01, 0.06), turn = -12.0, lean = guard.lean + Vector3(0, 0, 14), look = guard.look + Vector3(0, 0, -28), r = guard.r + Vector3(-0.12, 0.05, 0.13), l = guard.l + Vector3(-0.12, 0.05, 0.12)}),
				merged(guard, {t = 0.20, ease = "o", turn = -8.0, lean = guard.lean + Vector3(0, 0, 18), look = guard.look + Vector3(0, 0, -34), r = guard.r + Vector3(-0.18, 0.06, 0.10), l = guard.l + Vector3(-0.18, 0.04, 0.08)}),
				merged(p, {t = length})]
		"flinch":
			return [{t = 0.07, ease = "o", hip = p.hip + Vector3(0.02, -0.03, -0.09), lean = Vector3(-7, 6, 8), look = Vector3(10, 8, 10), r = p.r + away, l = p.l + away},
				{t = 0.17, lean = Vector3(10, 3, 2), hip = p.hip + Vector3(0.01, -0.05, -0.05)}]
		"flinch_l", "flinch_r":  # knocked away from the side the blow came from
			var s := 1.0 if clip == "flinch_l" else -1.0
			return [{t = 0.07, ease = "o", hip = p.hip + Vector3(0.09 * s, -0.04, -0.02), lean = Vector3(6, 15.0 * s, -12.0 * s), look = Vector3(4, 14.0 * s, 16.0 * s), r = p.r + Vector3(0.05 * s, -0.06, -0.05), l = p.l + Vector3(0.05 * s, -0.06, -0.05)},
				{t = 0.18, hip = p.hip + Vector3(0.05 * s, -0.07, 0), lean = Vector3(13, 5.0 * s, -5.0 * s)}]
		"flinch_b":  # struck from behind: pitched forward, head thrown back
			return [{t = 0.07, ease = "o", hip = p.hip + Vector3(0, -0.03, 0.12), lean = Vector3(-10, 0, 6), look = Vector3(24, 4, 14), r = p.r + Vector3(0.06, -0.08, -0.12), l = p.l + Vector3(-0.06, -0.08, -0.12)},
				{t = 0.19, hip = p.hip + Vector3(0, -0.10, 0.08), lean = Vector3(26, 0, 0), look = Vector3(6, 0, 20)}]
		"fall_b":  # struck from the front: the knees go, then flat on the back
			var flat := {hip = Vector3(0.02, -0.845, -0.34), turn = -16.0, tip = Vector3(-88, 0, 0), lean = Vector3(-2, 5, 0), look = Vector3(6, 6, 10), knee = 1.0,
				fl = Vector3(-0.17, 0.0, 0.42), fr = Vector3(0.20, -0.01, 0.50), yl = 22.0, yr = -34.0, pl = -52.0, pr = -66.0,
				r = Vector3(0.40, -0.03, -0.14), l = Vector3(-0.44, -0.05, 0.10), on = NO, ra = Vector3(0.75, -0.02, 0.66), rp = Vector3(-0.1, -1, 0), la = Vector3(0.35, 0, 0.9), lp = Vector3(0, 1, 0.1),
				re = Vector3(0.8, -0.1, 0.6), le = Vector3(0.8, -0.1, 0.6), rc = 62.0, lc = 34.0, left_straight = 0.0, right_straight = 0.0}
			return [{t = 0.11, ease = "o", hip = p.hip + Vector3(0.02, -0.03, -0.15), lean = Vector3(-16, 6, 8), look = Vector3(18, 8, 14), r = p.r + Vector3(0.18, -0.06, -0.10), l = p.l + Vector3(-0.20, -0.02, -0.10), on = NO},
				{t = 0.34, hip = Vector3(0.03, -0.40, -0.26), tip = Vector3(-26, 4, 0), lean = Vector3(-6, 6, 4), look = Vector3(-10, 6, 8), knee = 0.3, fl = Vector3(-0.15, 0, 0.26), fr = Vector3(0.18, 0, 0.06), pr = 0.0, pl = -10.0,
					r = Vector3(0.40, 0.02, 0.10), l = Vector3(-0.42, 0.06, 0.16), ra = Vector3(0.6, 0.5, 0.6), left_straight = 0.0, right_straight = 0.0},
				merged(flat, {t = 0.60, ease = "a"}), merged(flat, {t = 0.69, ease = "o", hip = flat.hip + Vector3(0, 0.035, 0), lean = Vector3(5, 5, 0), look = Vector3(16, 6, 10)}),
				merged(flat, {t = 0.80}), merged(flat, {t = length})]
		"fall_f":  # struck from behind: to the knees, then on the face
			var prone := {hip = Vector3(0.0, -0.835, 0.16), turn = -10.0, tip = Vector3(86, 0, 0), lean = Vector3(-3, 4, 0), look = Vector3(-6, 0, 58), knee = -0.6,
				fl = Vector3(-0.14, 0.03, -0.70), fr = Vector3(0.17, 0.02, -0.66), yl = 8.0, yr = -16.0, pl = 128.0, pr = 122.0,
				r = Vector3(0.38, -0.05, 0.26), l = Vector3(-0.36, -0.06, -0.16), on = NO, ra = Vector3(0.2, -0.02, 0.98), rp = Vector3(0, -1, 0), la = Vector3(0.9, 0, -0.3), lp = Vector3(0, 1, 0.1),
				re = Vector3(1, 0.1, 0.2), le = Vector3(1, 0.1, 0.4), rc = 62.0, lc = 30.0, left_straight = 0.0, right_straight = 0.0}
			var knees := {hip = Vector3(0.01, -0.50, 0.06), turn = -14.0, tip = Vector3(12, 0, 0), lean = Vector3(12, 0, -4), look = Vector3(20, 0, 12), knee = -0.4, fl = Vector3(-0.13, 0.02, -0.34), fr = Vector3(0.15, 0.02, -0.38), pl = 80.0, pr = 82.0, yl = 0.0, yr = -10.0,
				r = Vector3(0.32, -0.36, 0.16), l = Vector3(-0.30, -0.34, 0.16), on = NO, left_straight = 0.0, right_straight = 0.0, ra = Vector3(0.1, 0.1, 1), rp = Vector3(-0.6, -0.8, 0)}
			return [{t = 0.10, ease = "o", hip = p.hip + Vector3(0, -0.05, 0.14), lean = Vector3(-14, 0, 6), look = Vector3(26, 4, 14), r = p.r + Vector3(0.14, -0.08, -0.08), l = p.l + Vector3(-0.16, -0.06, -0.12), on = NO},
				merged(knees, {t = 0.38, ease = "a"}), merged(knees, {t = 0.52, look = Vector3(4, 0, 14)}),
				merged(prone, {t = 0.82, ease = "a"}), merged(prone, {t = 0.89, ease = "o", hip = prone.hip + Vector3(0, 0.02, 0)}), merged(prone, {t = 0.97}), merged(prone, {t = length})]
		"stagger":
			return [{t = 0.12, ease = "o", hip = p.hip + Vector3(0.03, -0.02, -0.16), lean = Vector3(-14, 8, 10), look = Vector3(16, 10, 14), r = p.r + Vector3(0.16, -0.10, -0.10), l = p.l + Vector3(-0.18, -0.06, -0.12), fr = p.fr + Vector3(0.02, 0.08, -0.08)},
				{t = 0.30, hip = p.hip + Vector3(0.04, -0.16, -0.18), lean = Vector3(24, 8, 4), look = Vector3(14, 6, 18), fr = p.fr + Vector3(0.05, 0, -0.18), r = p.r + Vector3(0.06, -0.20, -0.04), l = p.l + Vector3(-0.08, -0.22, -0.06)},
				{t = 0.72, hip = p.hip + Vector3(0.02, -0.14, -0.12), lean = Vector3(22, -4, 0), look = Vector3(6, -4, 26)}]
		"yield":  # down on one knee, weapon lowered, breathing hard
			var knee := _kneeling(p)
			return [{t = 0.16, ease = "o", hip = p.hip + Vector3(0.02, -0.04, -0.12), lean = Vector3(-10, 6, 6), look = Vector3(14, 6, 16)},
				merged(knee, {t = 0.62, hip = knee.hip + Vector3(0, -0.02, 0)}), merged(knee, {t = 0.80}), merged(knee, {t = length})]
		"rise":
			return [merged(_kneeling(p), {t = 0.0}), {t = 0.30, hip = Vector3(0, -0.36, 0.08), lean = Vector3(34, 0, 0), look = Vector3(-10, 0, 20)}]
		"draw":
			return [{t = 0.0, r = Vector3(0.20, -0.50, -0.02), l = Vector3(-0.18, -0.48, 0.04), on = NO, hip = Vector3(0, -0.02, 0), turn = -8.0, look = Vector3(-2, 0, 10), lean = Vector3(4, 0, 0)},
				{t = 0.20, r = p.r + Vector3(0.10, 0.06, -0.06), hip = Vector3(0, -0.05, 0)}]
	return BLOWS[weapon][clip]


static func _kneeling(p: Dictionary) -> Dictionary:
	return merged(p, {hip = Vector3(0, -0.44, -0.02), turn = -14.0, lean = Vector3(24, 0, -4), look = Vector3(10, 0, 16), fl = Vector3(-0.13, 0, 0.26), fr = Vector3(0.13, 0.03, -0.42), pr = 74.0, yr = -10.0,
		r = Vector3(0.22, -0.44, 0.20), l = Vector3(-0.16, -0.40, 0.26), on = NO, ra = Vector3(-0.10, 0.10, 1), rp = Vector3(-0.9, -0.4, 0), lp = Vector3(0.2, -1, 0), la = Vector3(0.9, 0.2, 0.3), lc = 30.0, left_straight = 0.0})


## Reads a list of keys at one moment.
static func along(keys: Array, stance: Dictionary, t: float, length: float) -> Dictionary:
	var full: Array[Dictionary] = []
	if keys[0].t > 0.0:
		full.append(merged(stance, {t = 0.0}))
	for k: Dictionary in keys:
		var from := full[-1] if not full.is_empty() else stance
		var next := merged(from, k)
		next.ease = k.get("ease", "s")
		full.append(next)
	if full[-1].t < length - 0.001:
		full.append(merged(stance, {t = length, ease = "s"}))
	if t <= full[0].t:
		return full[0]
	for i in range(1, full.size()):
		var a := full[i - 1]
		var b := full[i]
		if t <= b.t + 0.0001:
			var u := clampf((t - a.t) / maxf(b.t - a.t, 0.0001), 0.0, 1.0)
			match b.ease:
				"a": u = pow(u, 1.9)
				"o": u = 1.0 - pow(1.0 - u, 2.0)
				_: u = u * u * (3.0 - 2.0 * u)
			return between(a, b, u)
	return full[-1]


static func between(a: Dictionary, b: Dictionary, u: float) -> Dictionary:
	var out := {}
	for key: String in a:
		if key in ["t", "ease"]:
			continue
		var x: Variant = a[key]
		var y: Variant = b[key]
		if key == "on":
			continue
		if key in ["ra", "la", "rp", "lp"]:
			var q: Vector3 = (x as Vector3).normalized()
			var w: Vector3 = (y as Vector3).normalized()
			out[key] = q.slerp(w, u) if q.dot(w) > -0.999 else q.lerp(w, u)
		else:
			out[key] = lerp(x, y, u)
	# A hand that joins or leaves the weapon travels between the two places.
	out.on = a.on if is_finite(a.on) else b.on
	out.held = lerpf(1.0 if is_finite(a.on) else 0.0, 1.0 if is_finite(b.on) else 0.0, u)
	if is_finite(a.on) and is_finite(b.on):
		out.on = lerpf(a.on, b.on, u)
	return out
