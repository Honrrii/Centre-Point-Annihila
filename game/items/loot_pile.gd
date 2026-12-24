## What somebody left where they fell: a bundle, and beside it any weapon they
## had worth taking. Belongings keeps what is in it; this only shows it.
class_name LootPile
extends Node3D

var key: String
var use := Interactable.new()


func _init(of: String) -> void:
	key = of


func _ready() -> void:
	var bundle := MeshInstance3D.new()
	bundle.mesh = LootChest._mesh("bundle")
	add_child(bundle)
	var pile: Dictionary = Belongings.piles.get(key, {})
	for id: String in pile.get("items", {}):
		if Arsenal.is_gear(id):
			var it := MeshInstance3D.new()
			it.mesh = WeaponArt.mesh(id)
			add_child(it)
			# On its side, along the bundle.
			var box := it.mesh.get_aabb()
			it.basis = Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, PI / 2) * Basis(Vector3.UP, PI / 2)
			it.position = Vector3(0.28, maxf(0.03, minf(box.size.x, 0.14) * 0.5), 0) - it.basis * Vector3(0, box.get_center().y, 0)
			break
	var glint := MeshInstance3D.new()
	glint.mesh = _glint()
	glint.position.y = 0.55
	glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glint)
	var reach := CollisionShape3D.new()
	reach.shape = SphereShape3D.new()
	(reach.shape as SphereShape3D).radius = 0.95
	reach.position.y = 0.4
	use.add_child(reach)
	use.prompt = _words()
	use.interacted.connect(func(_by: Node3D) -> void: Belongings.gather(key))
	add_child(use)
	Belongings.changed.connect(func() -> void: use.prompt = _words())


## Names what is worth stopping for.
func _words() -> String:
	var pile: Dictionary = Belongings.piles.get(key, {})
	var parts: PackedStringArray = []
	if int(pile.get("coins", 0)) > 0:
		parts.append("%d coins" % int(pile.coins))
	for id: String in pile.get("items", {}):
		if parts.size() < 3:
			parts.append(Arsenal.title(id))
	return "Take  •  " + ", ".join(parts)


static var _spark: QuadMesh

## A small star that turns to the eye, so a bundle can be found in tall grass.
static func _glint() -> QuadMesh:
	if _spark == null:
		_spark = QuadMesh.new()
		_spark.size = Vector2(0.24, 0.24)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.albedo_color = Color(1.0, 0.86, 0.55, 0.8)
		m.albedo_texture = HouseStyle.picture("<svg xmlns='http://www.w3.org/2000/svg' width='64' height='64'><path d='M32 2 L35.500 28.500 L62 32 L35.500 35.500 L32 62 L28.500 35.500 L2 32 L28.500 28.500Z' fill='#fff'/></svg>", 1.0)
		m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		m.distance_fade_min_distance = 45.0
		m.distance_fade_max_distance = 25.0
		_spark.material = m
	return _spark
