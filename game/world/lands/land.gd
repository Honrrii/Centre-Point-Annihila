## One land of Annihila, whichever it is: the ground under everything that lives
## in it. Foes, animals, camps and constructs ask only what is written here, so
## they work in any land. Bellhaven (GreaterBellhaven) and every land across the
## sea (FarLand) are Lands. A land has its own origin; where it lies in the world
## is in world/lands/lands.json. Ids are kept in saves: never rename one.
class_name Land
extends Node3D

## Deepest water anyone wades into before turning back: in a lake or the sea, and in a river.
const WADE := 0.6
const FORD := 0.8

var id := &"bellhaven"
var bank: RegionBank
var land: RegionLand
var places: RegionPlaces
var growth: RegionGrowth
var rocks: RegionRocks
var mist: RegionMist
var weather: RegionWeather
var memory: RegionMemory
var wildlife: Wildlife
var _dry := Vector3.INF
@onready var level: Level = get_parent()


## The land the player is in, or null (in the opening, in a test room).
static func here(tree: SceneTree) -> Land:
	return tree.current_scene.get_node_or_null("Region") as Land if tree.current_scene else null


## Ready everything around a point at once: after a jump, for tests and captures.
func settle(_at: Vector3, _eye := Vector3.INF) -> void:
	pass


## Where a traveler who fell here wakes: rows as in Waking.RESTS.
func rests() -> Array:
	return Waking.RESTS


## What lies here to be found: rows as in Spoils.FINDS.
func treasures() -> Array:
	return Spoils.FINDS


## Where ships put in: [x, z, turn in degrees; 0 looks north, 90 west], and the
## height if it is a pier's and not the ground's.
func landing() -> Array:
	return [13.0, 98.0, 90.0, 0.95]


## Where the post stands that calls a ship.
func harbor_at() -> Vector3:
	return Vector3(1.6, 0.0, 102.4)


## Puts the traveler where the ship put in.
func step_ashore() -> void:
	var l := landing()
	var at := Vector3(l[0], (float(l[3]) if l.size() > 3 else height(l[0], l[1])) + 0.1, l[1])
	settle(at)
	var p := level.player
	p.global_position = at
	p.velocity = Vector3.ZERO
	p.avatar.rotation.y = deg_to_rad(l[2])
	if level.camera_rig:
		level.camera_rig.snap_behind()
		level.camera_rig.yaw = deg_to_rad(l[2])


func height(x: float, z: float) -> float:
	return land.height(x, z)


## Ground lower than this is too deep to walk on here; far below everything where
## there is no water.
func wade_line(at: Vector3) -> float:
	return water_over(Vector3(at.x, 0.0, at.z)) - 0.5


## What a place offers the things that live there. Distances are metres: `fresh`
## to the edge of a stream, river or pool and `shore` to the lake's or the sea's
## (negative in the water), `road` and `building` to the nearest one (99 is far).
## `slope` is metres risen per metre, `forest` 0 to 1, `depth` how deep the water stands.
func habitat(x: float, z: float) -> Dictionary:
	var y := height(x, z)
	var fresh := _living("fresh", x, z)
	var shore := _living("shore", x, z)
	var over := water_over(Vector3(x, y, z))
	return {
		height = y,
		slope = Vector2(height(x + 1.0, z) - height(x - 1.0, z), height(x, z + 1.0) - height(x, z - 1.0)).length() * 0.5,
		fresh = fresh, shore = shore, forest = _living("forest", x, z),
		road = _living("road", x, z), building = _living("building", x, z),
		water = over > 0.0, depth = maxf(over, 0.0),
	}


## Metres of water over a point, 0 or less when it is dry.
func water_over(at: Vector3) -> float:
	var over := -INF
	if at.z < float(bank.plan.get("lake_end", INF)) and _living("shore", at.x, at.z) < 4.0:
		over = float(bank.plan.water) - at.y
	if _living("fresh", at.x, at.z) < 1.0:
		over = maxf(over, _living("level", at.x, at.z, false) - at.y)
	return over


## The nearest dry, gentle ground to a place, for whatever drinks or comes ashore there.
func bank_near(x: float, z: float, reach := 40.0) -> Vector2:
	var r := 0.0
	while r <= reach:
		var n := maxi(1, int(r * 3.0))
		for i in n:
			var at := Vector2(x, z) + Vector2.from_angle(i * TAU / n) * r
			var spot := habitat(at.x, at.y)
			if not spot.water and spot.slope < 0.7:
				return at
		r += 1.0
	return Vector2.INF


func _living(key: String, x: float, z: float, smooth := true) -> float:
	var map: Image = bank.habitat[key]
	var u := clampf((x - bank.area.position.x) / 4.0, 0.0, map.get_width() - 1.001)
	var v := clampf((z - bank.area.position.y) / 4.0, 0.0, map.get_height() - 1.001)
	if not smooth:
		return map.get_pixel(roundi(u), roundi(v)).r
	var i := int(u)
	var j := int(v)
	return lerpf(lerpf(map.get_pixel(i, j).r, map.get_pixel(i + 1, j).r, u - i), lerpf(map.get_pixel(i, j + 1).r, map.get_pixel(i + 1, j + 1).r, u - i), v - j)


## Water has no wall: wade too deep and you are back where you stood dry.
func _keep_from_drowning(player: PlayerController) -> void:
	var at := player.global_position
	var over := water_over(at)
	if player.is_on_floor() and at.y > height(at.x, at.z) + 0.6:
		over = -INF  # on a bridge or a pier, whatever the river does beside it
	if over < 0.25:
		if player.is_on_floor():
			_dry = at
	elif over > (WADE if _living("fresh", at.x, at.z) > 1.0 else FORD) and _dry != Vector3.INF and not Rect2(bank.core).has_point(Vector2(at.x, at.z)):
		player.global_position = _dry
		player.velocity = Vector3.ZERO
		Game.say("The water is too deep here. You step back to the bank.", 3.0)


static func _warmth() -> float:
	var hour := fmod(Game.minutes / 60.0, 24.0)
	return 1.0 - smoothstep(-0.1, 0.32, sin((hour - 6.0) * PI / 12.0))
