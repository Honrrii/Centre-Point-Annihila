## One land seen from the First Horizon: a painting and how it lives.
##
## Each lives in its own folder under landscapes/ with a landscape.tres of this
## kind; the folder's name is its id. The scene finds them by itself, so adding a
## land needs no code: see docs/first-horizon.md. Beside the .tres may stand
##   picture.webp  the panorama (the only file that must exist)
##   sky.webp, motion.png, maps.png  made by pipeline/horizon/build.py; without
##     them the picture shows whole and still, under the same light and air.
class_name HorizonLandscape
extends Resource

@export var title := ""
@export_multiline var description := ""
## Titles are plain descriptions until Honri names the place.
@export var name_is_canon := false
@export var order := 100

@export_group("Picture")
## The painted horizon's height, from the top (0) to the bottom (1).
@export_range(0.0, 1.0) var horizon := 0.25
## How many degrees of the view round you the picture fills.
@export_range(80.0, 180.0) var arc_degrees := 110.0
## Lifts the painted horizon above eye level, in degrees, to show more of the land.
@export_range(-10.0, 15.0) var lift_degrees := 5.0
## Turns the picture so its best part stands clear of the character, in degrees.
## Positive brings its right side nearer the middle.
@export_range(-20.0, 20.0) var facing_degrees := 0.0
@export_range(0.0, 0.02) var parallax := 0.006
## What the sky becomes above the top of the picture.
@export var zenith_color := Color.GRAY

@export_group("Light")
## Where the picture's light comes from, in the picture (0 to 1 both ways).
@export var sun_at := Vector2(0.5, 0.1)
@export var sun_color := Color.WHITE
@export_range(0.0, 4.0) var sun_energy := 1.2
## Soft light from in front, so faces read against a bright sky.
@export var key_color := Color.WHITE
@export_range(0.0, 3.0) var key_energy := 0.8
@export var ambient_color := Color.WHITE
@export_range(0.0, 2.0) var ambient_energy := 0.6

@export_group("Air")
@export var mist_color := Color(0.8, 0.8, 0.8)
@export_range(0.0, 1.0) var mist := 0.35
@export_range(0.0, 1.0) var rays := 0.0
## What floats past, kind -> how much (1 is usual). Kinds are in horizon_air.gd:
## motes, leaves, petals, snow, embers, ash, fireflies, spores, bubbles, dust, spray.
@export var air: Dictionary[String, float] = {}
@export var air_color := Color.WHITE
## Birds (or fish, under water) far off.
@export_range(0, 40) var flock := 0
@export var flock_color := Color(0.15, 0.15, 0.2)

@export_group("Movement")
@export_range(0.0, 3.0) var cloud_drift := 1.0
@export_range(0.0, 2.0) var falls := 1.0
@export_range(0.0, 2.0) var sway := 1.0
@export_range(0.0, 2.0) var ripple := 1.0
@export_range(0.0, 2.0) var glints := 0.5
## Fires, lamps and lit windows.
@export_range(0.0, 1.0) var flicker := 0.35
@export_range(0.0, 1.0) var stars := 0.0
@export_range(0.0, 1.0) var aurora := 0.0
## Lights pulse slowly like crystal instead of flickering like fire.
@export_range(0.0, 1.0) var crystal := 0.0
@export_range(0.0, 1.0) var surf := 0.0
@export_range(0.0, 1.0) var underwater := 0.0
@export_range(0.0, 3.0) var wind := 1.0

@export_group("Cliff")
## The rock's own colour, multiplied.
@export var rock_color := Color.WHITE
@export var moss_color := Color(0.30, 0.36, 0.10)
@export_range(0.0, 1.0) var moss := 0.6
@export_range(0.0, 1.0) var snow := 0.0
@export_range(0.0, 1.0) var wet := 0.0
## Share of the cliff's grass and flowers that grows here.
@export_range(0.0, 1.0) var growth := 1.0
@export_range(0.0, 1.0) var flowers := 1.0
@export_range(0.0, 1.0) var fallen_leaves := 0.3
## What stands among the stones here, from the plant kit: crystals, coral,
## mushrooms, bell_lily, horn_fern ... Each kind takes the next free places.
@export var specials: Array[String] = []
@export var plant_wash := Color.WHITE
@export_range(0.0, 1.0) var plant_bleach := 0.0

@export_group("Sound")
## Loops from horizon_sound.gd, name -> loudness (0 to 1).
@export var ambience: Dictionary[String, float] = {"wind": 0.5}

@export_group("Later")
## Separate painted layers with their own transparency, drawn over the picture.
@export var layers: Array[HorizonLayer] = []
## A real place to show instead of the picture. Its origin is the standing place.
@export_file("*.tscn") var region := ""

## The folder's name; set by the scene when it finds the file.
var id := ""


func folder() -> String:
	return resource_path.get_base_dir()


func file(which: String) -> String:
	for ending in [".webp", ".png", ".jpg", ".jpeg"]:
		var path := folder().path_join(which + ending)
		if ResourceLoader.exists(path):
			return path
	return ""
