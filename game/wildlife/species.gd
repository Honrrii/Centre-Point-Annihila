## The peaceful animals: what each notices, fears and does with its day. Bodies
## come from pipeline/creatures/; where they live is in homes.json. Those that
## attack are in foes/creature_foes.gd. Invented names are working titles.
##
##   health; radius, height (metres, for blows); spook: metres at which somebody
##   walking makes it leave (half when they stand still, half again at a run);
##   beasts: the same for hunters; startle: flees, flies, curls (stays and
##   closes up) or walks (moves off without hurry); far: metres it goes;
##   call: a sound when alarmed; seen: metres it is drawn to; doing: clips for
##   quiet hours with weights; size: least and most
class_name Species
extends RefCounted

const KINDS := {
	"deer_hind": {title = "Hind", health = 34.0, radius = 0.35, height = 1.5, spook = 15.0, beasts = 26.0, startle = "flees", far = 46.0, call = "bark", seen = 150.0, size = Vector2(0.94, 1.05),
		doing = {graze = 5.0, idle = 2.0, look = 1.0}},
	"deer_stag": {title = "Stag", health = 60.0, radius = 0.42, height = 1.9, spook = 12.0, beasts = 24.0, startle = "flees", far = 42.0, call = "bark", seen = 160.0, size = Vector2(0.96, 1.06),
		doing = {graze = 3.0, idle = 2.0, look = 3.0}},
	"deer_fawn": {title = "Fawn", health = 14.0, radius = 0.22, height = 0.9, spook = 17.0, beasts = 28.0, startle = "flees", far = 46.0, seen = 110.0, size = Vector2(0.9, 1.05),
		doing = {graze = 3.0, idle = 2.0, look = 1.0, lie = 2.0}},
	"hare": {title = "Hare", health = 6.0, radius = 0.12, height = 0.35, spook = 8.5, beasts = 14.0, startle = "flees", far = 30.0, seen = 60.0, size = Vector2(0.9, 1.1),
		doing = {graze = 4.0, idle = 3.0, look = 2.0, lie = 2.0}},
	"lampback": {title = "Lampback", health = 120.0, radius = 0.55, height = 2.4, spook = 4.5, beasts = 20.0, startle = "walks", far = 24.0, seen = 200.0, size = Vector2(0.9, 1.08),
		doing = {graze = 5.0, idle = 3.0, look = 1.0}},
	"fernback": {title = "Fernback", health = 80.0, radius = 0.38, height = 0.6, spook = 3.2, beasts = 9.0, startle = "curls", far = 0.0, seen = 80.0, size = Vector2(0.75, 1.2),
		doing = {graze = 4.0, idle = 3.0, lie = 2.0}},
	"hedgehog": {title = "Hedgehog", health = 5.0, radius = 0.10, height = 0.15, spook = 2.4, beasts = 6.0, startle = "curls", far = 0.0, seen = 36.0, size = Vector2(0.9, 1.1),
		doing = {graze = 4.0, idle = 2.0}},
	"heron": {title = "Heron", health = 10.0, radius = 0.18, height = 0.9, spook = 11.0, beasts = 18.0, startle = "flies", far = 60.0, call = "wings", seen = 130.0, size = Vector2(0.94, 1.06), cruise = 11.0,
		doing = {graze = 4.0, idle = 4.0, lie = 2.0}},
	"mossgrouse": {title = "Mossgrouse", health = 6.0, radius = 0.12, height = 0.35, spook = 5.0, beasts = 9.0, startle = "flies", far = 34.0, call = "wings", seen = 60.0, size = Vector2(0.92, 1.08), cruise = 3.0,
		doing = {graze = 5.0, idle = 2.0, lie = 2.0}},
	"rook": {title = "Rook", health = 5.0, radius = 0.12, height = 0.35, spook = 10.0, beasts = 14.0, startle = "flies", far = 52.0, call = "wings", seen = 100.0, size = Vector2(0.94, 1.06), cruise = 9.0, restless = 0.012,
		doing = {graze = 5.0, idle = 3.0, look = 1.0}},
	"duskowl": {title = "Duskowl", health = 8.0, radius = 0.15, height = 0.45, spook = 9.0, beasts = 12.0, startle = "flies", far = 46.0, seen = 90.0, size = Vector2(0.95, 1.1), cruise = 7.0, restless = 0.06,
		doing = {idle = 5.0, look = 3.0}},
	"emberskink": {title = "Emberskink", health = 3.0, radius = 0.08, height = 0.1, spook = 3.6, beasts = 5.0, startle = "flees", far = 6.0, seen = 24.0, size = Vector2(1.0, 1.5),
		doing = {idle = 3.0, look = 3.0, lie = 4.0}},
	"bellfrog": {title = "Bellfrog", health = 3.0, radius = 0.08, height = 0.1, spook = 2.6, beasts = 5.0, startle = "flees", far = 4.0, seen = 24.0, size = Vector2(1.0, 1.5),
		doing = {idle = 5.0, look = 2.0, lie = 1.0}},
}

## Those that come in numbers, drawn together and never touched: see swarm.gd.
const SWARMS := {
	"trout": {swims = true, pace = 0.55, spell = 7.0, seen = 34.0, beat = 2.2, reach = 0.10, deep = 0.24, shy = 3.4, size = Vector2(0.8, 1.25)},
	"moss_carp": {swims = true, pace = 0.22, spell = 15.0, seen = 36.0, beat = 0.8, reach = 0.10, deep = 0.42, shy = 2.4, size = Vector2(0.85, 1.35)},
	"dragonfly": {pace = 2.6, spell = 2.4, seen = 30.0, beat = 26.0, reach = 34.0, low = 0.35, high = 1.5, size = Vector2(0.9, 1.15), hours = [8.0, 19.0], dry = true},
	"firefly": {pace = 0.5, spell = 6.0, seen = 70.0, beat = 22.0, reach = 40.0, low = 0.4, high = 2.4, size = Vector2(1.3, 1.9), hours = [19.2, 1.5], dry = true, blinks = true},
	"glow_moth": {pace = 0.7, spell = 4.0, seen = 60.0, beat = 4.0, reach = 52.0, low = 0.6, high = 2.8, size = Vector2(0.9, 1.4), hours = [20.0, 5.0], dry = true},
	"skyveil": {pace = 5.5, seen = 620.0, beat = 0.22, reach = 15.0, size = Vector2(1.7, 2.6), string = true},
}
