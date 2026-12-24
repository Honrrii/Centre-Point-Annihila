## The list that opens at a yard's weapon rack: one practice weapon for every
## discipline, for anybody, to use inside the yard.
class_name PracticeRack
extends PanelContainer

## discipline -> the plain thing on the rack. Left out, WeaponArt's plain one.
const LENDS := {
	&"dagger": &"dagger", &"longsword": &"longsword", &"spear": &"spear", &"staff": &"staff", &"curved": &"caravan_scimitar", &"greatsword": &"ploughshare", &"axe": &"shore_axe",
	&"hammer": &"gate_mace", &"polearm": &"watch_halberd", &"bow": &"ash_shortbow", &"focus": &"willow_crook", &"shield": &"board_shield",
}

var player: PlayerController
var _rows := {}


func _init(of: PlayerController) -> void:
	player = of
	name = "PracticeRack"


func _ready() -> void:
	visible = false
	theme = HouseStyle.theme()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	add_child(column)
	column.add_child(HouseStyle.title("Practice weapons", 28, HouseStyle.GOLD))
	column.add_child(HouseStyle.text("Take one, then ask at the board for a drill. They stay in the yard.", 17, HouseStyle.QUIET))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	column.add_child(grid)
	for d: StringName in Progress.DISCIPLINES:
		var b := Button.new()
		b.custom_minimum_size = Vector2(250, 54)
		b.pressed.connect(take.bind(d))
		grid.add_child(b)
		_rows[d] = b
	column.add_child(HouseStyle.text("Esc closes.", 16, HouseStyle.QUIET))


func open() -> void:
	if player.combat.opponent or not player.input_enabled:
		return
	for d: StringName in _rows:
		_rows[d].text = "%s\nmastery %d" % [Progress.DISCIPLINES[d], Progress.mastery_level(d)]
	visible = true
	player.input_enabled = false
	player.combat.set_slow(false)
	(_rows[&"fists"] as Button).grab_focus()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	visible = false
	player.input_enabled = true
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func take(discipline: StringName) -> void:
	close()
	if discipline == &"fists":
		player.combat.wield("")
	else:
		player.combat.borrow(LENDS[discipline])


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause"):
		close()
	if not event is InputEventMouseMotion:
		get_viewport().set_input_as_handled()
