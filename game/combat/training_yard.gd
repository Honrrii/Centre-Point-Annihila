## The training yard in the Artisan Quarter: a rope ring, posts to hit, and
## three partners of rising skill. Teaches the moves, runs the bouts and pays
## experience for each the first time (Progress).
##
## The place and the partners' looks are proposals; nobody here has a name until
## Henry gives them one.
class_name TrainingYard
extends Node3D

const PLACE := Vector2(-102.8, 49)
const RING := 6.0
const GAP := 2.6
const LEFT_RING := 7.6
const KEEPS := 22.0  # metres from the middle that practice weapons may go
## label, weapon, grade, species, trade, look, side of the ring, experience
const PARTNERS := [
	["Boxer", "fists", 1, "human", "porter", 5, Vector3(-1, 0, 0), &"yard_bout_1"],
	["Staff fighter", "staff", 2, "dwarf", "smith", 3, Vector3(0, 0, -1), &"yard_bout_2"],
	["Sword fighter", "longsword", 3, "lynx", "traveller", 9, Vector3(1, 0, 0), &"yard_bout_3"],
]
const POSTS := [Vector3(-6.2, 0, 8.0), Vector3(-8.6, 0, 6.2), Vector3(-10.4, 0, 3.8)]
const BOARD := Vector3(-3.9, 0, 9.6)
const LESSON := {
	"combo": "land three light blows in a row on a post (left mouse)",
	"heavy": "land a heavy blow on a post (Q)",
	"dodge": "dodge (Ctrl, with a direction)",
}

signal bout_over(partner: SparringPartner, won: bool)

var partners: Array[SparringPartner] = []
var posts: Array[TrainingPost] = []
var learned := {}
var bout: SparringPartner
var drill: TrainingDrill
var rack: PracticeRack
var board := Interactable.new()
var level: Level
var combat: PlayerCombat
var _count := -1.0  # seconds until the bout begins
var _patience := 0.0
var _after := -1.0
var _won := false
var _row := 0
var _last := -99.0
var _clock := 0.0
var _greeted := false


func _ready() -> void:
	name = "TrainingYard"
	add_to_group("training_yard")
	level = get_parent()
	combat = level.player.combat
	var region := level.get_node("Region") as GreaterBellhaven
	position = Vector3(PLACE.x, region.height(PLACE.x, PLACE.y), PLACE.y)
	region.land.tread([[PLACE, PLACE, RING + 0.3], [PLACE + Vector2(0, RING), PLACE + Vector2(0, 19.5), 1.1], [PLACE + Vector2(-6.2, 8.0), PLACE + Vector2(-10.4, 3.8), 1.7], [PLACE + Vector2(0, 7.4), PLACE + Vector2(-6, 8.4), 1.0], [PLACE + Vector2(3.2, 8.2), PLACE + Vector2(5.2, 8.2), 1.5]])
	_build()
	drill = TrainingDrill.new(self)
	add_child(drill)
	rack = PracticeRack.new(level.player)
	level.hud.add_child(rack)
	combat.changed.connect(_label)
	for row: Array in PARTNERS:
		var p := SparringPartner.new()
		p.name = (row[0] as String).to_pascal_case()
		p.label = row[0]
		p.weapon = row[1]
		p.grade = row[2]
		p.recipe = VillagerCasting.varied(row[5], row[4], row[3])
		p.source = row[7]
		p.centre = global_position
		p.position = (row[6] as Vector3) * (RING + 1.3)
		add_child(p)
		p.asked.connect(start)
		p.fighter.beaten.connect(func(_by: Node3D) -> void: _finish(true))
		partners.append(p)
	combat.yielded.connect(func() -> void: if bout: _finish(false))
	combat.struck.connect(_on_struck)
	combat.dodged.connect(func() -> void: if near(): _learn("dodge"))
	Game.reset_requested.connect(_reset)
	Progress.changed.connect(_label)
	level.hud.add_pause_button("Go to the training yard", visit)
	_label()


## Stands the player at the way in, so the yard need not be walked to.
func visit() -> void:
	level.hud.resume()
	if level.player.global_position.y < -10.0:
		Game.say("Step outside first.")
		return
	if bout:
		return
	var at := to_global(Vector3(0, 0.05, 11.0))
	(level.get_node("Region") as GreaterBellhaven).settle(at)
	level.player.global_position = at
	level.player.velocity = Vector3.ZERO
	level.player.face_towards(global_position)
	level.camera_rig.snap_behind()


func near() -> bool:
	return level.player.global_position.distance_to(global_position) < 16.0


func _label() -> void:
	for p in partners:
		var worth := "  ·  weapon practice" if Progress.done.has(p.source) else "  ·  %d XP and weapon practice" % Progress.worth(p.source)
		p.talk.prompt = "Spar with the %s%s" % [p.label.to_lower(), worth]


	board.prompt = "Drill at the posts  ·  %s" % Progress.title_of(Progress.discipline_of(combat.weapon)).to_lower()


# --- Lesson ------------------------------------------------------------------------------------

## What is left of the first lesson, for the display; empty when there is none.
func lesson() -> String:
	if drill.on:
		return drill.words()
	if bout or Progress.done.has(&"yard_lesson") or not near():
		return ""
	if not combat.raised():
		return "First lesson: raise your hands (F)"
	for id: String in LESSON:
		if not learned.has(id):
			return "First lesson: " + LESSON[id]
	return ""


func _learn(id: String) -> void:
	if learned.has(id) or Progress.done.has(&"yard_lesson"):
		return
	learned[id] = true
	if learned.size() == LESSON.size():
		Game.say("That is the first lesson. Now ask one of the three at the ring for a bout.", 6.0)
		Progress.award(&"yard_lesson")


func _on_struck(target: Node3D, _result: String, move: Dictionary) -> void:
	if not target is TrainingPost:
		return
	if move.clip == "heavy":
		_learn("heavy")
		_row = 0
		return
	_row = _row + 1 if _clock - _last < 1.6 else 1
	_last = _clock
	if _row >= 3:
		_learn("combo")


# --- Bouts -----------------------------------------------------------------------------------------

func start(with: SparringPartner) -> void:
	if bout or combat.fighter.is_down() or with.mode != SparringPartner.WAITING:
		return
	drill.stop()
	bout = with
	combat._held_off.clear()
	_count = -1.0
	_after = -1.0
	_patience = 14.0
	for p in partners:
		p.talk.enabled = false
	with.come()
	combat.raise()
	combat.fighter.fill()
	Game.say("Step into the ring.", 3.0)


func in_ring() -> bool:
	return _from_centre() < RING - 0.4


func _from_centre() -> float:
	var off := level.player.global_position - global_position
	return Vector2(off.x, off.z).length()


func _physics_process(delta: float) -> void:
	_clock += delta
	if combat.lent and _from_centre() > KEEPS and combat.give_back():
		Game.say("You leave the practice weapon with the yard.")
	if not _greeted and _from_centre() < 12.0:
		_greeted = true
		if not Progress.done.has(&"yard_lesson"):
			Game.say("The training yard. Posts to the left, three partners at the ring.", 5.0)
	if bout == null:
		return
	if _after >= 0.0:
		_after -= delta
		if _after < 0.0:
			_close()
		return
	match bout.mode:
		SparringPartner.COMING, SparringPartner.READY:
			_patience -= delta
			if _patience <= 0.0:
				Game.say("Another time, then.")
				_close()
				return
			if bout.mode == SparringPartner.READY and in_ring() and combat.raised():
				if _count < 0.0:
					_count = 1.6
					combat.opponent = bout
					bout.foe = combat
					Game.say("Ready...", 1.5)
				_count -= delta
				_patience = 14.0
				if _count <= 0.0:
					Game.say("Begin!", 1.2)
					bout.begin(combat)
		SparringPartner.SPARRING:
			if _from_centre() > LEFT_RING:
				Game.say("You left the ring. No harm done.")
				_close()


func _finish(won: bool) -> void:
	if bout == null or _after >= 0.0:
		return
	_won = won
	_after = 2.4
	combat.set_slow(false)
	if won:
		Game.say("The %s yields. Well fought." % bout.label.to_lower(), 4.0)
		Progress.award(bout.source)
		var harm := bout.fighter.harm_done()
		if harm:
			Progress.train(Progress.credit(harm), float(Progress.rules().training.bout[bout.grade - 1]))
	else:
		Game.say("You yield. Nothing is lost; ask again when you like.", 4.0)
	var stopped := int(combat._held_off.get(bout.get_instance_id(), 0))
	if stopped > 0:  # a shield learns from what it stops, won or lost
		Progress.train(&"shield", float(mini(stopped * int(Progress.rules().training.shield_block), int(Progress.rules().training.shield_most))))
	bout_over.emit(bout, won)


func _close() -> void:
	bout.leave()
	bout = null
	_after = -1.0
	combat.opponent = null
	combat.fighter.get_up()
	combat.fighter.fill()
	for p in partners:
		p.talk.enabled = p.mode == SparringPartner.WAITING


func _reset() -> void:
	drill.stop()
	bout = null
	_after = -1.0
	for p in partners:
		p.go_home_now()


# --- The place ----------------------------------------------------------------------------------------

func _build() -> void:
	var ring := MeshInstance3D.new()
	ring.name = "Ring"
	ring.mesh = YardArt.ring(RING, GAP)
	ring.visibility_range_end = 160.0
	add_child(ring)
	var ropes := StaticBody3D.new()
	ropes.name = "Ropes"
	add_child(ropes)
	for row: PackedVector3Array in YardArt.ring_posts(RING, GAP):
		for i in range(1, row.size()):
			_box(ropes, (row[i - 1] + row[i]) * 0.5 + Vector3.UP * 0.55, Vector3(0.12, 1.1, row[i - 1].distance_to(row[i]) + 0.12), atan2(row[i].x - row[i - 1].x, row[i].z - row[i - 1].z))
	for at: Vector3 in POSTS:
		var post := TrainingPost.new()
		post.position = at
		post.rotation.y = atan2(-at.x, -at.z)
		add_child(post)
		posts.append(post)
	_rack(Vector3(4.2, 0, 8.2), PI)
	_use(Interactable.new(), Vector3(4.2, 0, 7.4), "Take a practice weapon", func(_by: Node3D) -> void: rack.open())
	_use(board, BOARD, "", func(_by: Node3D) -> void: drill.start())
	var kit := StaticBody3D.new()
	kit.name = "Furniture"
	add_child(kit)
	for row: Array in [["bench_broad", Vector3(6.4, 0, 6.4), -2.36], ["bench_broad", Vector3(-6.0, 0, -6.2), 0.77], ["banner_pole", Vector3(-1.9, 0, 6.9), 0.0], ["banner_pole", Vector3(1.9, 0, 6.9), 0.0], ["lamp_quarter", Vector3(2.4, 0, 12.5), 0.0], ["notice_board", BOARD + BOARD.normalized() * 0.5, atan2(-BOARD.x, -BOARD.z)]]:
		var it := MeshInstance3D.new()
		it.mesh = load(RegionPlaces.KIT % row[0])
		it.material_override = Looks.painted()
		it.visibility_range_end = 160.0
		it.position = row[1]
		it.rotation.y = row[2]
		add_child(it)
		var broad: bool = row[0] == "bench_broad"
		_box(kit, row[1] + Vector3.UP * (0.3 if broad else 1.2), Vector3(2.2, 0.6, 0.6) if broad else Vector3(0.2, 2.4, 0.2), row[2])


func _use(it: Interactable, at: Vector3, prompt: String, does: Callable) -> void:
	var reach := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 1.4
	reach.shape = ball
	reach.position.y = 1.0
	it.add_child(reach)
	it.position = at
	it.prompt = prompt
	it.interacted.connect(does)
	add_child(it)


func _rack(at: Vector3, turn: float) -> void:
	var rack := StaticBody3D.new()
	rack.name = "WeaponRack"
	rack.position = at
	rack.rotation.y = turn
	add_child(rack)
	var frame := MeshInstance3D.new()
	frame.mesh = YardArt.piece("rack")
	frame.visibility_range_end = 90.0
	rack.add_child(frame)
	_box(rack, Vector3(0, 0.6, 0), Vector3(1.9, 1.2, 0.4), 0.0)
	# Each stands on the ground (or hangs by its guard) and leans in its pegs.
	for row: Array in [["spear", -0.60, 0.86, 0.0], ["staff", -0.20, 0.70, 0.0], ["longsword", 0.20, 1.12, PI], ["dagger", 0.60, 1.12, PI]]:
		var it := MeshInstance3D.new()
		it.mesh = WeaponArt.mesh(row[0])
		it.visibility_range_end = 60.0
		var hung: bool = row[3] != 0.0
		it.basis = Basis(Vector3.RIGHT, 0.0 if hung else -0.10) * Basis(Vector3.BACK, row[3]) * Basis(Vector3.UP, PI / 2)
		it.position = Vector3(row[1], row[2] + (0.13 if hung else 0.0), 0.095 if hung else 0.13)
		rack.add_child(it)


func _box(body: StaticBody3D, at: Vector3, size: Vector3, turn: float) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = at
	shape.rotation.y = turn
	body.add_child(shape)
