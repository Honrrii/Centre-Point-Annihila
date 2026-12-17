extends CanvasLayer

# Trusted LAN presence only. The sender controls its own silhouette, never another
# player's progress, health or world. ENet's server relay forwards client updates.
const PORT := 24681
const TRAVELER := preload("res://legacy/first_steps/traveler.gd")
var peer: ENetMultiplayerPeer
var ghosts := {}
var info := Label.new()
var address := LineEdit.new()
var cooldown := 0.0
var host = null

func _ready():
	host = get_parent()
	host.caption(self,info,Vector2(32,130),15)
	info.text = "LAN    F2  Host    ·    F3  Join"
	add_child(address)
	address.placeholder_text = "Host IPv4 address + Enter"
	address.position = Vector2(32,159)
	address.size = Vector2(300,36)
	address.hide()
	address.text_submitted.connect(join)
	multiplayer.peer_disconnected.connect(remove_ghost)
	multiplayer.connected_to_server.connect(update_count)
	multiplayer.server_disconnected.connect(disconnect_party)
	multiplayer.connection_failed.connect(disconnect_party)

func _input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_F2:
				if not peer:
					start_host()
			KEY_F3:
				if not peer:
					address.show()
					address.grab_focus()
					Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			KEY_F4:
				disconnect_party()
			KEY_ESCAPE:
				address.hide()

func start_host():
	address.hide()
	peer = ENetMultiplayerPeer.new()
	var result := peer.create_server(PORT,3)
	if result != OK:
		disconnect_party()
		info.text = "Cannot host on UDP 24681. F2 to retry."
	else:
		multiplayer.multiplayer_peer = peer
		update_count()

func join(ip: String):
	if not ip.strip_edges().is_valid_ip_address():
		info.text = "Enter the host’s local IP address"
		return
	address.hide()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	peer = ENetMultiplayerPeer.new()
	if peer.create_client(ip.strip_edges(),PORT) != OK:
		disconnect_party()
		return
	multiplayer.multiplayer_peer = peer
	info.text = "Connecting…    F4  Cancel"

func disconnect_party():
	address.hide()
	if peer:
		peer.close()
		peer = null
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	for id in ghosts.keys():
		remove_ghost(id)
	info.text = "Offline    F2  Host    ·    F3  Join"

func update_count():
	if peer:
		var role := "Host" if multiplayer.is_server() else "Guest"
		info.text = "LAN  %s   ·   %d/4 travelers   ·   F4  Leave" % [role,1+ghosts.size()]

func remove_ghost(id: int):
	if ghosts.has(id):
		ghosts[id].model.queue_free()
		ghosts.erase(id)
		update_count()

@rpc("any_peer","call_remote","unreliable_ordered")
func pose(pos: Vector3, heading: float, speed: float, jumping: bool, rolling: bool):
	var id := multiplayer.get_remote_sender_id()
	if id<=0 or not pos.is_finite() or pos.length()>50 or not is_finite(heading) or not is_finite(speed):
		return
	if not ghosts.has(id):
		var model := TRAVELER.new()
		host.add_child(model)
		model.position = pos
		model.cape.mesh = model.geometry("trunk","22719b")
		ghosts[id] = {"model":model}
		update_count()
	var ghost = ghosts[id]
	ghost.pos = pos
	ghost.yaw = heading
	ghost.speed = clampf(speed,0,13)
	ghost.jump = jumping
	ghost.roll = rolling

func _physics_process(delta):
	if not peer or peer.get_connection_status()!=MultiplayerPeer.CONNECTION_CONNECTED:
		return
	cooldown -= delta
	if cooldown<=0:
		cooldown = 0.05
		var p: CharacterBody3D = host.player
		pose.rpc(p.position,host.avatar.rotation.y,p.velocity.length(),not p.is_on_floor(),host.dodge>0)
	for ghost in ghosts.values():
		var weight := minf(1,delta*18)
		ghost.model.position = ghost.model.position.lerp(ghost.pos,weight)
		ghost.model.rotation.y = lerp_angle(ghost.model.rotation.y,ghost.yaw,weight)
		ghost.model.pose(delta,ghost.speed,ghost.jump,ghost.roll)
