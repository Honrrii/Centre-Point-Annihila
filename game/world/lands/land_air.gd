## The air of a land across the sea: smoke, motes, fireflies and whatever drifts
## on its wind. Stands where the village's Surroundings stands in Bellhaven, so
## that the light, the graphics settings and the smoke of chimneys work the same.
class_name LandAir
extends Surroundings

var land: Land
var _look := {}


func _ready() -> void:
	_build_air()


func lamp_posts() -> Array:
	return []


func hearths() -> Array:
	return []


func ground(x: float, z: float) -> float:
	return land.height(x, z) if land else 0.0


## The land is ready: take on what its wind carries. look.air: `drift` (two
## colours), `amount`, `rise` (embers go up), `fireflies`.
func breathe(of: Land) -> void:
	land = of
	_look = of.bank.look.get("air", {})
	var rule: ParticleProcessMaterial = leaves.process_material
	if _look.has("drift"):
		var hues := Gradient.new()
		hues.set_color(0, _look.drift[0])
		hues.set_color(1, _look.drift[1])
		var map := GradientTexture1D.new()
		map.gradient = hues
		rule.color_initial_ramp = map
	leaves.amount = int(_look.get("amount", 70))
	if _look.get("ash", false):  # flakes, not leaves, and some still glow
		leaves.draw_pass_1 = _billboard(0.06, Color(1, 1, 1, 0.85), float(_look.get("glow", 0.0)))
		rule.gravity = Vector3(0.12, float(_look.get("rise", -0.1)), 0.05)
	fireflies.visible = _look.get("fireflies", true)


func _process(delta: float) -> void:
	_follow -= delta
	if _follow > 0.0 or land == null:
		return
	_follow = 0.3
	var eye := get_viewport().get_camera_3d()
	if eye == null:
		return
	var p := eye.global_position
	leaves.global_position = p + Vector3.UP * 2.0
	motes.global_position = p
	fireflies.global_position = Vector3(p.x, ground(p.x, p.z) + 1.0, p.z)
	leaves.emitting = land.height(p.x, p.z) > float(land.bank.plan.water)
	motes.emitting = night < 0.4
	fireflies.emitting = night > 0.55 and fireflies.visible and leaves.emitting
