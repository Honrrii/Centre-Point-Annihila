## Sound of a land across the sea: the same lent voices as Bellhaven, for the
## places in its plan; the wind and the sea beneath them; footsteps. M silences it.
class_name LandSound
extends RegionSound

var mute := false
var wind := AudioStreamPlayer.new()
var surf := AudioStreamPlayer.new()
var foot := AudioStreamPlayer.new()
var _stride := 0.0


func rows() -> Array:
	return region.bank.plan.get("sounds", []).map(func(r: Array) -> Array: return [r[0], Vector3(r[1], r[2], r[3]), r[4], r[5], r[6], r[7]])


func setup(of: Land) -> void:
	super(of)
	bell.stream = null  # the great bell is Bellhaven's
	for bed: Array in [[wind, "wind", "WindBed"], [surf, "lapping", "SurfBed"]]:
		bed[0].name = bed[2]
		bed[0].stream = load(Ambience.FOLDER % bed[1])
		bed[0].volume_db = -60.0
		add_child(bed[0])
		if DisplayServer.get_name() != "headless":
			bed[0].play()
	foot.stream = Synth._render(0.117, func(t: float) -> float: return 0.24 * exp(-36 * t) * (sin(376 * t) + 0.61 * sin(845 * t) + 0.34 * sin(1937 * t)))
	foot.volume_db = -14.0
	add_child(foot)


func quiet() -> bool:
	return mute


func _waters() -> void:
	var moving: RegionWater = region.land.get_node_or_null("RunningWater")
	if moving == null:
		return
	for f: Array in moving.falls:
		places.append(["falls", f[0], -11.0 + minf(f[1], 40.0) * 0.25, 45.0 + f[1] * 3.0, 0.0, 24.0])
	for id: String in region.bank.plan.rivers:
		var run := _points(region.bank.plan.rivers[id].points)
		for i in range(10, run.size(), 20):
			places.append(["brook", run[i], -9.0, 32.0, 0.0, 24.0])


func _strike(delta: float) -> void:
	var p := region.level.player
	_stride -= delta
	var pace := Vector2(p.velocity.x, p.velocity.z).length()
	if DisplayServer.get_name() != "headless" and not mute and p.is_on_floor() and pace > 1.0 and _stride <= 0.0:
		foot.pitch_scale = randf_range(0.9, 1.02)
		foot.play()
		_stride = 0.29 if pace > 5.0 else 0.42


func _share(ear: Vector3, elapsed: float) -> void:
	super(ear, elapsed)
	var shore := absf(region._living("shore", ear.x, ear.z))
	var high := clampf((ear.y - 4.0) / 60.0, 0.0, 1.0)
	_ease(wind, -80.0 if mute else lerpf(-21.0, -12.0, high) + float(region.bank.look.get("wind", 0.0)), elapsed)
	_ease(surf, -80.0 if mute else lerpf(-11.0, -46.0, clampf(shore / 90.0, 0.0, 1.0)), elapsed)


func _ease(p: AudioStreamPlayer, to: float, elapsed: float) -> void:
	p.volume_db = move_toward(p.volume_db, to, 40.0 * elapsed)


func _crowd(_at: Vector3) -> float:
	return 1.0


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_M:
			mute = not mute
			Game.say("Sounds off" if mute else "Sounds on")
		elif event.keycode == KEY_F12 and not region.level.hud.is_paused() and not Perf.benchmark_running():
			Game.minutes += 60.0
			hours_on()


func hours_on() -> void:
	(region as FarLand).hours.apply_time()
	Game.say(Game.clock_text())
