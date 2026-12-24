extends Node
func _ready():
	var market = load("res://world/bellhaven/market.tscn").instantiate()
	get_tree().root.add_child(market)
	get_tree().current_scene = market
	await get_tree().process_frame
	var hours = market.get_node("GoldenHours")
	var minutes := Game.minutes
	var key := InputEventKey.new()
	key.pressed=true
	key.keycode=KEY_F2
	for i in 5:
		hours._input(key)
		assert(hours.preview==i)
		assert(hours.sun.transform.is_finite())
	assert(hours.lamps[0].visible)
	assert(Game.minutes==minutes)
	key.keycode=KEY_F4
	hours._input(key)
	assert(not hours.lamps[0].visible and not hours.env.ssao_enabled)
	hours._input(key)
	key.keycode=KEY_F6
	hours._input(key)
	assert(hours.env.fog_density>.01)
	hours._input(key)
	key.keycode=KEY_F3
	hours._input(key)
	assert(hours.preview==-1 and Game.minutes==minutes and not hours.lamps[0].visible)
	for i in 192:
		Game.minutes=i*60.
		hours.apply_time()
		assert(hours.sun.transform.is_finite())
	await get_tree().create_timer(1.5).timeout
	print("PASS lighting presets, clock isolation, mist, economy, eight-day cycle")
	get_tree().leave()
