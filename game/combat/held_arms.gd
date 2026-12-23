## What a body has in its hands: a weapon in one, perhaps a shield on the other
## arm, and for a bow its string and the arrow on it. Works on any skeleton with
## the usual bone names. Whoever owns the body calls `show_on` and, while a bow
## or crossbow is used, `draw_string`.
class_name HeldArms
extends RefCounted

const STRING_COLOUR := Color("d9cfb4")

var family := ""
var _right: MeshInstance3D
var _left: MeshInstance3D
var _string: MeshInstance3D
var _arrow: MeshInstance3D
var _drawn := ImmediateMesh.new()
var _hand_r: BoneAttachment3D
static var _string_look: StandardMaterial3D


## `item` "" shows the plain weapon of its family; family "" empties the hands.
func show_on(skeleton: Skeleton3D, to_figure: Basis, family_: String, item := &"", shield := &"") -> void:
	family = family_
	if _right == null:
		if family == "":
			return
		_right = _place(skeleton, to_figure, "r")
		_left = _place(skeleton, to_figure, "l")
		_hand_r = _right.get_parent()
	var what: ArrayMesh = null if family in ["", "fists"] else WeaponArt.mesh(String(item) if item else family)
	var other_hand := family in Moves.LEFT_HELD
	_right.mesh = null if other_hand else what
	_left.mesh = what if other_hand else (WeaponArt.mesh(String(shield)) if shield and family in Moves.ONE_HANDED else null)
	# Knuckles and claws come in pairs.
	if family == "knuckles":
		_left.mesh = what
	if other_hand and _string == null:
		_string = MeshInstance3D.new()
		_string.mesh = _drawn
		_string.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if _string_look == null:
			_string_look = StandardMaterial3D.new()
			_string_look.albedo_color = STRING_COLOUR
			_string_look.cull_mode = BaseMaterial3D.CULL_DISABLED
		_string.material_override = _string_look
		_left.add_child(_string)
		_arrow = MeshInstance3D.new()
		_arrow.mesh = WeaponArt.mesh("arrow")
		_arrow.hide()
		_left.add_child(_arrow)
	if _string:
		_string.visible = other_hand
		_arrow.visible = false
		if other_hand:
			draw_string(0.0)


func _place(skeleton: Skeleton3D, to_figure: Basis, side: String) -> MeshInstance3D:
	var hand := BoneAttachment3D.new()
	hand.name = "Held" + side.to_upper()
	hand.bone_name = "hand_" + side
	skeleton.add_child(hand)
	var it := MeshInstance3D.new()
	hand.add_child(it)
	it.transform = WeaponArt.grip(skeleton, side, to_figure)
	return it


## The weapon itself, for trails; null with bare hands.
func weapon() -> MeshInstance3D:
	if _right == null:
		return null
	var it := _left if family in Moves.LEFT_HELD else _right
	return it if it.mesh else null


func shield() -> MeshInstance3D:
	return _left if _left and _left.mesh and family in Moves.ONE_HANDED else null


## The string follows the drawing hand until the arrow goes. Call each frame.
func bend(fighter: Fighter) -> void:
	var m := fighter.move
	if fighter.state != Fighter.STRIKE or not m.has("shot") or fighter.since > m.from:
		draw_string(0.0)
		return
	var u: float = fighter.since / m.from
	draw_string(smoothstep(0.35, 0.72, u), u > 0.22)


## `pull` 0 at rest, 1 with the string in the other hand. `nocked` shows an arrow.
func draw_string(pull: float, nocked := false) -> void:
	if _string == null or not _string.visible or _left.mesh == null:
		return
	var tips: PackedVector3Array = _left.mesh.get_meta("tips", PackedVector3Array())
	if tips.size() < 2:
		return
	var rest := (tips[0] + tips[1]) * 0.5
	var hand := _left.global_transform.affine_inverse() * (_hand_r.global_transform * _right.transform.origin)
	var nock := rest.lerp(hand, pull)
	_drawn.clear_surfaces()
	_drawn.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for part: Array in [[tips[0], nock], [nock, tips[1]]]:
		for side: Vector3 in [Vector3(0.0022, 0, 0), Vector3(0, 0, 0.0022)]:
			var a: Vector3 = part[0]
			var b: Vector3 = part[1]
			for v: Vector3 in [a - side, a + side, b + side, a - side, b + side, b - side]:
				_drawn.surface_set_normal(Vector3.RIGHT)
				_drawn.surface_add_vertex(v)
	_drawn.surface_end()
	_arrow.visible = nocked
	if nocked:
		# The arrow lies from the string over the hand, head forward.
		var way := (Vector3(0.0, 0.035, 0.0) - nock).normalized()
		_arrow.transform = Transform3D(Basis(Quaternion(Vector3.UP, way)), nock)
