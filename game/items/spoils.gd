## Shows in the world what Belongings says is lying in it: the bundle of a fallen
## foe, and the finds set out below. Near things only; the rest is numbers.
class_name Spoils
extends Node3D

const NEAR := 60.0
const LETS_GO := 75.0
## Finds in Greater Bellhaven, away from any building: [id, table, look, x, z, turn in degrees].
## The great pieces lie at the places the region already hides. PROPOSED, like
## the pieces themselves.
const FINDS := [
	[&"old_tower", &"old_tower", "chest", -338.0, -53.0, -60.0],
	[&"hollow_tree", &"hidden", "satchel", -396.0, -117.6, 40.0],
	[&"cave", &"cave", "chest", -475.6, -155.7, -30.0],
	[&"cairn_ring", &"cairn_gift", "stone", -210.0, -41.2, 210.0],
	[&"stone_sleeper", &"sleeper_gift", "stone", -452.0, 90.0, 20.0],
	[&"still_pond", &"ferry_find", "satchel", -330.0, -110.0, 200.0],
	[&"south_trail", &"wild_cache", "satchel", -260.0, 34.0, 120.0],
	[&"far_mill", &"wild_cache", "chest", -404.0, 252.0, 300.0],
	[&"orchard_wall", &"wild_cache", "satchel", -222.6, 383.0, 180.0],
	[&"rangers_woods", &"wild_cache", "stone", -296.0, -196.0, 0.0],
	[&"west_ruin", &"hidden", "chest", -451.0, -20.0, 30.0],
	[&"lake_shore", &"wild_cache", "satchel", -70.0, 176.0, 150.0],
]

var level: Level
var region: Land
var here := {}  # key -> Node3D
var _clock := 0.0


func _ready() -> void:
	name = "Spoils"
	add_to_group(&"spoils")
	level = get_parent()
	Belongings.changed.connect(tend)


func _process(delta: float) -> void:
	_clock -= delta
	if _clock <= 0.0:
		_clock = 0.5
		tend()


## Brings near things out and takes far ones in.
func tend() -> void:
	if level == null or level.player == null or not is_inside_tree():
		return
	if region == null:
		region = level.get_node_or_null("Region")
	var eye := level.player.global_position
	for key: String in here.keys():
		var it: Node3D = here[key]
		if it.position.distance_to(eye) > LETS_GO or (it is LootPile and not Belongings.piles.has(key)):
			it.queue_free()
			here.erase(key)
	for key: String in Belongings.piles:
		var pile: Dictionary = Belongings.piles[key]
		if not pile.has("at") or here.has(key) or pile.scene != level.scene_file_path:
			continue
		var at := Vector3(pile.at[0], pile.at[1], pile.at[2])
		if at.distance_to(eye) < NEAR:
			_put(key, LootPile.new(key), at, hash(key) * 0.01)
	if region == null or region.land == null:
		return
	for f: Array in region.treasures():
		var key := "find:" + String(f[0])
		if here.has(key) or Vector2(f[3] - eye.x, f[4] - eye.z).length() > NEAR or eye.y < -10.0:
			continue
		_put(key, LootChest.new(StringName("wild_" + String(f[0])), f[1], f[2]), Vector3(f[3], region.height(f[3], f[4]), f[4]), deg_to_rad(f[5]))


func _put(key: String, it: Node3D, at: Vector3, turn: float) -> void:
	it.position = at
	it.rotation.y = turn
	if region and region.land:
		# Lies as the ground does.
		var e := 0.3
		var up := Vector3(region.height(at.x - e, at.z) - region.height(at.x + e, at.z), 2.0 * e, region.height(at.x, at.z - e) - region.height(at.x, at.z + e)).normalized()
		if up.y > 0.75 and absf(region.height(at.x, at.z) - at.y) < 0.4:
			it.basis = Basis(Quaternion(Vector3.UP, up)) * it.basis
	add_child(it)
	here[key] = it
