## The first scene of the game: the cliff, a traveler on it, and either the title
## or the character creator in front. It ends by keeping the finished record and
## entering the scene named in entry/entry.json; nothing here knows Bellhaven.
class_name Opening
extends Node3D

const HORIZON := "res://world/first_horizon/first_horizon.tscn"
const PLAN := "res://entry/entry.json"
## Launch arguments that go past the opening, for measuring and for work on the town.
const STRAIGHT := ["--benchmark", "--route-benchmark", "--bellhaven"]

var stage: Node3D
var room := FittingRoom.new()
var eye := InspectionCamera.new()
var title: TitleScreen
var creator: CreatorScreen
var plan := {}
## Making a new body for a journey whose character could not be read.
var mending := false
var _screen := CanvasLayer.new()
# The F9 measurement: seconds shown so far, who was there before, when it began.
var _shown := -1
var _before: CharacterLook
var _began := 0


func _ready() -> void:
	plan = JSON.parse_string(FileAccess.get_file_as_string(PLAN))
	for word: String in STRAIGHT:
		if word in OS.get_cmdline_user_args():
			get_tree().change_scene_to_file.call_deferred(plan.next)
			return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Comfort.restore()
	stage = (load(HORIZON) as PackedScene).instantiate() if ResourceLoader.exists(HORIZON) else PlainStage.new()
	add_child(stage)
	stage.stand.add_child(room)
	room.global_basis = Basis.IDENTITY  # the camera's turn is counted from the world's axes
	add_child(eye)
	eye.stage = stage
	eye.current = true
	if "view_camera" in stage:
		stage.view_camera = eye
	add_child(_screen)
	room.arrived.connect(eye.look_at_person)
	stage.landscape_changed.connect(_on_landscape)
	stage.landscape_chosen.connect(func(id: String) -> void:
		if creator:
			creator.show_landscape(_landscape_title(id)))
	title = TitleScreen.new()
	_screen.add_child(title)
	title.new_game.connect(make_someone)
	title.go_on.connect(go_on)
	title.mend.connect(func() -> void:
		mending = true
		make_someone())
	title.comfort_changed.connect(use_comfort)
	title.journey_taken.connect(_stand_traveler)
	use_comfort()
	if Comfort.landscape in _landscape_ids():
		stage.show_landscape(Comfort.landscape, 0.0)
	_stand_traveler()
	_to_title()


## F9 measures 30 seconds anywhere. In the creator those seconds are spent the way
## a player spends them: other peoples, a slider, other views, two new lands.
func _process(_delta: float) -> void:
	if creator == null or not creator.visible or not Perf.benchmark_running():
		if _shown >= 0:
			_shown = -1
			if creator:
				creator.wear(_before)
		return
	if _shown < 0:
		_before = creator.look.copy()
		_began = Time.get_ticks_msec()
		_shown = 0
	var second := int((Time.get_ticks_msec() - _began) / 1000.0)
	creator.look.set_value("fat", sin(Time.get_ticks_msec() * 0.002) * 0.8)
	room.show_look(creator.look)
	if second <= _shown:
		return
	_shown = second
	if second % 3 == 0:
		var all := SpeciesLibrary.playable()
		creator.choose_species(all[(all.find(creator.look.species) + 1) % all.size()])
	if second % 3 == 1:
		creator.take_view(["full", "portrait", "upper", "lower"][second / 3 % 4])
	if second in [8, 20]:
		stage.next()


func _exit_tree() -> void:
	if get_window():
		get_window().content_scale_factor = 1.0


func use_comfort() -> void:
	get_window().content_scale_factor = Comfort.ui_scale
	stage.reduced_motion = Comfort.reduced_motion
	stage.auto_cycle = Comfort.cycle
	stage.ambience_volume = Comfort.volume
	eye.still = Comfort.reduced_motion or not Comfort.camera_moves
	if creator:
		creator.refresh_comfort()


func _landscape_ids() -> Array:
	return stage.landscapes().map(func(l: Object) -> String: return l.id)


func _on_landscape(id: String) -> void:
	Comfort.landscape = id
	Comfort.keep()
	if creator:
		creator.show_landscape(_landscape_title())


func _landscape_title(id := "") -> String:
	for l: Object in stage.landscapes():
		if l.id == (id if id else stage.current_id):
			return l.title
	return ""


## Whoever's journey it is looks out from the cliff behind the title.
func _stand_traveler() -> void:
	if Traveler.look:
		room.show_look(Traveler.look)
	else:
		room.show_look(_first_traveler())


## The body every journey had before there was a creator.
static func _first_traveler() -> CharacterLook:
	var l := CharacterLook.of("human")
	l.set_value("model", "liora")
	return l


func _to_title() -> void:
	title.open()
	room.move_as("stand")
	stage.neutral_light = 0.0
	eye.beside = 0.30
	eye.show_view("back")
	eye.turn = 2.8
	eye.nearness = 1.35


func make_someone() -> void:
	title.visible = false
	if creator == null:
		creator = CreatorScreen.new(room, eye)
		creator.ending = plan.button
		_screen.add_child(creator)
		creator.finished.connect(confirm)
		creator.left.connect(_leave_creator)
		creator.comfort_changed.connect(use_comfort)
		creator.landscape_asked.connect(func(step: int) -> void:
			if step > 0:
				stage.next()
			else:
				stage.previous())
	creator.visible = true
	creator.show_landscape(_landscape_title())
	creator.refresh_comfort()
	eye.beside = -0.16
	creator.open(CharacterLook.of("human"), true)


func _leave_creator() -> void:
	creator.queue_free()
	creator = null
	mending = false
	_stand_traveler()
	_to_title()


## The person is finished: keep them, then enter the world as them.
func confirm(look: CharacterLook) -> void:
	var trouble := Traveler.mend(look) if mending else Traveler.begin(look)
	if trouble != OK:
		creator.say("This journey could not be saved (%s), so it has not begun. Nothing was lost." % error_string(trouble), 9.0)
		return
	var ok := await Realms.enter(_way_back() if mending else plan.next, _settle if mending else Callable(), plan.words)
	if not ok:
		creator.say("The way ahead could not be opened. Your traveler is saved: choose Continue from the title.", 9.0)


func go_on() -> void:
	title.busy = true
	var to := _way_back()
	var ok := await Realms.enter(to, _settle, plan.continue_words if to == plan["continue"] else "Back to your journey…")
	if not ok:
		title.busy = false
		title.say("The way back could not be opened. Your journey is safe.")


static func _moment_path() -> String:
	return Traveler.folder + RegionMemory.PATH.get_file()


## The scene the saved moment was kept in; entry.json's when there is none.
func _way_back() -> String:
	if Traveler.folder and FileAccess.file_exists(_moment_path()):
		var reader := JSON.new()
		if reader.parse(FileAccess.get_file_as_string(_moment_path())) == OK and reader.data is Dictionary:
			var land := World.land_of(reader.data)
			if land != World.HOME:
				return World.scene_of(land)
	return plan["continue"]


## Takes up the saved moment, if this journey has one.
static func _settle(scene: Node) -> void:
	if Traveler.folder and FileAccess.file_exists(_moment_path()):
		for r in scene.find_children("*", "Node3D", true, false):
			if r is Land:
				(r as Land).memory.restore(_moment_path())
