## A land across the sea: one walkable stretch of its shore. Everything it needs
## is in its bank (pipeline/lands/), read when the ship arrives and let go when it
## leaves. The land itself, its buildings, growth, water, weather and creatures run
## on the same parts as Greater Bellhaven; what is only here is the sea, the light,
## the lava, and the edge where the known ground ends.
class_name FarLand
extends Land

const EDGE := 12.0  # metres short of the last ground where the traveler turns back

@export var land_id := &"aster_quay"

var sound: LandSound
var colossus: RegionColossus
var folk: LandFolk
var sea: LandSea
var harbor: Harbor
var build_ms := 0.0
var _clock := 0.0
var _said := 0.0
var _moss: Variant
@onready var air: LandAir = $"../Surroundings"
@onready var hours: Node3D = $"../GoldenHours"


func _ready() -> void:
	var t0 := Time.get_ticks_usec()
	id = land_id
	bank = load("res://world/lands/%s/land.res" % id)
	var look := bank.look
	land = RegionLand.new()
	land.name = "Land"
	add_child(land)
	land.setup(bank)
	places = RegionPlaces.new()
	places.name = "Places"
	add_child(places)
	places.setup(bank)
	growth = RegionGrowth.new()
	growth.name = "Growth"
	add_child(growth)
	growth.setup(bank, land)
	rocks = RegionRocks.new()
	rocks.name = "Rocks"
	add_child(rocks)
	rocks.setup(bank, land)
	sea = LandSea.new()
	sea.name = "Sea"
	add_child(sea)
	sea.setup(bank)
	_boats()
	if bank.plan.has("lava"):
		var lava := LandLava.new()
		lava.name = "Lava"
		add_child(lava)
		lava.setup(bank)
	weather = RegionWeather.new()
	weather.name = "Weather"
	add_child(weather)
	weather.law = look.get("weather", {})
	weather.setup(hours)
	mist = RegionMist.new()
	mist.name = "Air"
	add_child(mist)
	mist.setup(self)
	weather.call_up("", true)  # the sky is as it should be from the first frame
	memory = LandMemory.new()
	memory.name = "Memory"
	add_child(memory)
	memory.sky = weather.word
	memory.setup(self)
	folk = LandFolk.new()
	folk.name = "Folk"
	add_child(folk)
	folk.setup(self)
	wildlife = Wildlife.new()
	wildlife.name = "Wildlife"
	add_child(wildlife)
	wildlife.setup(self)
	colossus = RegionColossus.new()
	colossus.name = "Colossus"
	add_child(colossus)
	colossus.setup(self)
	sound = LandSound.new()
	sound.name = "Sound"
	add_child(sound)
	sound.setup(self)
	_moss = Looks.painted().get_shader_parameter("moss")
	Looks.painted().set_shader_parameter("moss", look.get("moss", _moss))
	hours.haze = look.get("haze", 0.0008)
	hours.mood = look.get("mood", {})
	air.breathe(self)
	World.arrive(id)
	harbor = Harbor.new(self, _v3(bank.plan.harbor))
	add_child(harbor)
	level.hud.add_child(WorldMap.new(self))
	for n: Array in bank.plan.get("notes", []):
		add_child(LandNote.new(self, n))
	settle(level.player.global_position)
	build_ms = (Time.get_ticks_usec() - t0) / 1000.0
	Perf.record_load(World.title(id) + " built", build_ms)


static func _v3(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


func rests() -> Array:
	return bank.plan.rests


func treasures() -> Array:
	return bank.plan.get("treasures", [])


func landing() -> Array:
	return bank.plan.landing


func harbor_at() -> Vector3:
	return Vector3(bank.plan.harbor[0], 0.0, bank.plan.harbor[1])


func settle(at: Vector3, eye := Vector3.INF) -> void:
	if eye == Vector3.INF:
		eye = at
	land.look_from(eye, true)
	land.firm(at, 9)
	places.tend(eye, at, true)
	growth.tend(eye, true)
	growth.firm(at)
	rocks.tend(at, true)
	mist.follow(eye)
	_light(eye)


func settled() -> bool:
	return places.settled()


## Ships at anchor and alongside, riding the swell.
func _boats() -> void:
	var afloat := Afloat.new()
	afloat.name = "Boats"
	add_child(afloat)
	var kit: Node = null
	for b: Array in bank.plan.get("boats", []):
		var mesh: Mesh
		if bank.kit.has(b[0]):
			mesh = places.mesh_now(b[0])
		else:
			if kit == null:
				kit = preload("res://assets/bellhaven/env004/harbor_kit.glb").instantiate()
			mesh = (kit.get_node(NodePath(b[0])) as MeshInstance3D).mesh
		var it := MeshInstance3D.new()
		it.name = String(b[0]).to_pascal_case()
		it.mesh = mesh
		if mesh.get_surface_count() == 1:
			it.material_override = Looks.painted()
		it.visibility_range_end = 900.0 if mesh.get_aabb().size.y > 8.0 else 320.0
		it.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(b[3])), Vector3(b[1], float(bank.plan.water), b[2]))
		afloat.ride(it, 1.6)
	if kit:
		kit.free()


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var eye := camera.global_position
	land.look_from(eye)
	places.tend(eye, level.player.global_position)
	growth.tend(eye)
	sea.follow(eye)
	_said -= delta
	_clock -= delta
	if _clock <= 0.0:
		_clock = 0.25
		_light(eye)
		places.share_smoke(eye, air)
		for it in get_tree().get_nodes_in_group(&"region_running_water"):
			for key: String in ["daylight", "sky_rim", "detail"]:
				it.material_override.set_shader_parameter(key, Looks.brook().get_shader_parameter(key))


func _light(eye: Vector3) -> void:
	places.lit = smoothstep(0.02, 0.6, _warmth())
	places.share_light(eye)
	places.set_outside(hours.outside)


func _physics_process(_delta: float) -> void:
	var player := level.player
	var at := player.global_position
	land.firm(at)
	growth.firm(at)
	rocks.tend(at)
	_keep_from_drowning(player)
	_keep_to_the_chart(player)


## The land goes on past what has been charted. Whoever walks to the edge is told
## so and kept on this side of it.
func _keep_to_the_chart(player: PlayerController) -> void:
	var inside := Rect2(bank.area).grow(-EDGE)
	var at := Vector2(player.global_position.x, player.global_position.z)
	if inside.has_point(at):
		return
	at = at.clamp(inside.position, inside.end - Vector2.ONE * 0.01)
	player.global_position = Vector3(at.x, maxf(player.global_position.y, height(at.x, at.y)), at.y)
	player.velocity = Vector3.ZERO
	if _said <= 0.0:
		_said = 6.0
		Game.say(bank.plan.get("edge", "Nobody has charted the way beyond here yet."), 4.0)


func _exit_tree() -> void:
	Looks.painted().set_shader_parameter("moss", _moss)
	RenderingServer.global_shader_parameter_set("wet", 0.0)
