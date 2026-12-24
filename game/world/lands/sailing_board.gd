## Where the next ships are bound, over the game. Opened by ringing at a harbor.
class_name SailingBoard
extends Control

var land: Land
var first: Button


func _init(of: Land) -> void:
	land = of


func _ready() -> void:
	name = "SailingBoard"
	theme = HouseStyle.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(middle)
	var frame := HouseStyle.Frame.new()
	middle.add_child(frame)
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 620
	column.add_theme_constant_override("separation", 12)
	frame.add_child(column)
	column.add_child(HouseStyle.title("Ships from " + World.title(land.id), 30))
	column.add_child(HouseStyle.rule())
	for s: Array in World.ships_from(land.id):
		var place: Dictionary = World.open[String(s[0])]
		var been := World.known.has(String(s[0]))
		var hour := fmod(Game.minutes / 60.0 + float(s[1]), 24.0)
		var b := HouseStyle.button("%s, %s" % [World.title(s[0]), String(place.part).to_lower()], sail.bind(s[0]))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 23)
		column.add_child(b)
		column.add_child(HouseStyle.text("%d hours under sail, in by %02d:%02d.%s" % [roundi(s[1]), int(hour), int(fmod(hour, 1.0) * 60.0), "" if been else "  You have not been there."], 17))
		if first == null:
			first = b
	column.add_child(HouseStyle.rule())
	column.add_child(HouseStyle.button("Stay ashore", close))
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if first:
		first.grab_focus.call_deferred()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		close()
		get_viewport().set_input_as_handled()


func close() -> void:
	get_tree().paused = false
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	queue_free()


func sail(to: StringName) -> void:
	close()
	World.sail(to)
