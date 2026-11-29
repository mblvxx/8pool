class_name PoolNetwork
extends Node

## LAN Multiplayer Manager for American 8-Ball Pool
## Uses Godot 4 ENetMultiplayerPeer (host-authoritative physics & WPA rules)
## plus UDP broadcast auto-discovery so players on the same Wi-Fi/LAN find each other automatically.

const DISCOVERY_MAGIC: String = "8POOL_LAN_V1"
const BROADCAST_INTERVAL: float = 0.85
const SERVER_TTL_SEC: float = 3.5
const CONNECT_TIMEOUT_SEC: float = 8.0

signal lan_host_started(port: int, local_ips: Array[String])
signal lan_servers_updated(servers: Array[Dictionary])
signal lan_connected(is_host_flag: bool, host_name: String, client_name: String, felt_theme: int, lan_submode: int)
signal lan_disconnected(reason: String)
signal lan_error(message: String)

# Gameplay sync signals
signal rack_synced(snapshot: Dictionary)
signal balls_snapshot_received(balls_data: Dictionary, audio_events: Array)
signal cue_preview_received(pos: Vector2)
signal place_cue_requested(pos: Vector2)
signal pocket_called_received(pocket_idx: int, manual: bool)
signal shot_requested(dir: Vector2, power_01: float, english: Vector2, chalk_01: float)
signal shot_started_received(shooter_idx: int, dir: Vector2, power_01: float, english: Vector2)
signal turn_outcome_received(snapshot: Dictionary, toast_title: String, toast_sub: String, is_foul: bool, outcome_status: String, winner: int)
signal decision_requested(choice: String)
signal new_rack_requested_net()
signal felt_theme_synced(felt_theme: int)
signal remote_avatar_received(pos: Vector2, yaw: float, walking: bool, in_stance: bool, aim_dir: Vector2, power: float, english: Vector2, jump_y: float, sprinting: bool, blocking: bool)
signal brawl_action_received(kind: String, origin: Vector3, dir: Vector3, extra_id: int)
signal tiger_sync_received(tiger_state: Dictionary, orbs: Array, player_upgrades: Array, chaos_state: Dictionary)
signal pet_tiger_requested()
signal chalk_effect_received()
signal vape_effect_received(flavor_idx: int)
signal vomit_effect_received(payload: Dictionary)
signal smoke_effect_received(smoke_type: int, flavor_idx: int)

var is_active: bool = false
var is_host: bool = false
var is_in_match: bool = false
var local_player_idx: int = 0
var remote_peer_id: int = 0

var local_name: String = "Игрок"
var host_name: String = "Хост"
var client_name: String = "Гость"
var hosted_port: int = PoolConstants.LAN_DEFAULT_PORT
var hosted_felt_theme: int = PoolConstants.FeltTheme.CLASSIC_GREEN
var hosted_lan_submode: int = PoolConstants.LanSubMode.CLASSIC

var _peer: ENetMultiplayerPeer = null
var _broadcaster: PacketPeerUDP = null
var _broadcast_timer: float = 0.0
var _listener: PacketPeerUDP = null
var _discovering: bool = false
var _discovered_servers: Dictionary = {} # key "ip:port" -> Dictionary
var _connect_timer: float = 0.0
var _connecting: bool = false
var _intentional_disconnect: bool = false
var _host_server_id: int = 0

func _ready() -> void:
	name = "PoolNetwork"
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

func _exit_tree() -> void:
	disconnect_lan()
	stop_discovery()

func _process(delta: float) -> void:
	# 1. Host LAN beacon broadcasting while waiting for a guest
	if _broadcaster != null and is_host and not is_in_match:
		_broadcast_timer -= delta
		if _broadcast_timer <= 0.0:
			_broadcast_timer = BROADCAST_INTERVAL
			_send_discovery_beacon()

	# 2. Client/lobby LAN discovery listening
	if _discovering and _listener != null:
		var changed: bool = false
		var now_sec: float = Time.get_ticks_msec() * 0.001
		while _listener.get_available_packet_count() > 0:
			var pkt: PackedByteArray = _listener.get_packet()
			var sender_ip: String = _listener.get_packet_ip()
			var txt: String = pkt.get_string_from_utf8()
			var parsed: Variant = JSON.parse_string(txt)
			if parsed is Dictionary:
				var d: Dictionary = parsed
				if str(d.get("magic", "")) == DISCOVERY_MAGIC:
					var srv_port: int = int(d.get("port", PoolConstants.LAN_DEFAULT_PORT))
					var srv_id: String = str(d.get("id", "%s:%d" % [sender_ip, srv_port]))
					var chosen_ip: String = sender_ip
					if _discovered_servers.has(srv_id):
						var prev_ip: String = str(_discovered_servers[srv_id].get("ip", ""))
						if sender_ip == "127.0.0.1" and prev_ip != "" and prev_ip != "127.0.0.1":
							chosen_ip = prev_ip
					var entry := {
						"ip": chosen_ip,
						"port": srv_port,
						"host_name": str(d.get("host", "Хост")),
						"felt_theme": int(d.get("felt", 0)),
						"lan_submode": int(d.get("mode", 0)),
						"last_seen": now_sec,
					}
					if not _discovered_servers.has(srv_id) or _discovered_servers[srv_id]["host_name"] != entry["host_name"] or _discovered_servers[srv_id]["ip"] != entry["ip"] or _discovered_servers[srv_id].get("lan_submode", 0) != entry["lan_submode"]:
						changed = true
					_discovered_servers[srv_id] = entry

		var to_remove: Array[String] = []
		for k in _discovered_servers.keys():
			if now_sec - float(_discovered_servers[k]["last_seen"]) > SERVER_TTL_SEC:
				to_remove.append(str(k))
		if not to_remove.is_empty():
			for k in to_remove:
				_discovered_servers.erase(k)
			changed = true

		if changed:
			_emit_servers_list()

	# 3. Client connection timeout guard
	if _connecting:
		_connect_timer -= delta
		if _connect_timer <= 0.0:
			_connecting = false
			disconnect_lan()
			lan_error.emit("Превышено время ожидания подключения. Проверьте IP, порт и брандмауэр.")

# ==============================================================================
# DISCOVERY & HOST / JOIN LIFECYCLE
# ==============================================================================

func get_local_ipv4_list() -> Array[String]:
	var preferred: Array[String] = []
	var others: Array[String] = []
	for addr in IP.get_local_addresses():
		var s: String = str(addr)
		if ":" in s or s == "127.0.0.1" or s.begins_with("169.254."):
			continue
		if s.begins_with("192.168.") or s.begins_with("10.") or s.begins_with("172."):
			preferred.append(s)
		else:
			others.append(s)
	var out: Array[String] = []
	out.append_array(preferred)
	out.append_array(others)
	if out.is_empty():
		out.append("127.0.0.1")
	return out

func start_discovery() -> void:
	stop_discovery()
	_discovered_servers.clear()
	_listener = PacketPeerUDP.new()
	var err: Error = _listener.bind(PoolConstants.LAN_DISCOVERY_PORT)
	if err == OK:
		_discovering = true
	else:
		# Port may already be bound by a second instance on the same PC — manual IP still works.
		_listener.close()
		_listener = null
		_discovering = false
	_emit_servers_list()

func stop_discovery() -> void:
	_discovering = false
	if _listener != null:
		_listener.close()
		_listener = null
	_discovered_servers.clear()

func start_host(player_name: String, felt_theme: int, port: int = PoolConstants.LAN_DEFAULT_PORT, lan_submode: int = PoolConstants.LanSubMode.CLASSIC) -> Error:
	disconnect_lan()
	stop_discovery()

	var clean_name: String = player_name.strip_edges()
	if clean_name.is_empty():
		clean_name = "Игрок 1 (Хост)"
	local_name = clean_name
	host_name = clean_name
	client_name = "Игрок 2"
	hosted_port = clampi(port, 1024, 65535)
	hosted_felt_theme = felt_theme
	hosted_lan_submode = lan_submode

	_peer = ENetMultiplayerPeer.new()
	var err: Error = _peer.create_server(hosted_port, 1)
	if err != OK:
		_peer = null
		lan_error.emit("Не удалось открыть порт %d (код %d). Возможно, он занят." % [hosted_port, err])
		return err

	multiplayer.multiplayer_peer = _peer
	is_active = true
	is_host = true
	is_in_match = false
	local_player_idx = 0
	remote_peer_id = 0
	_intentional_disconnect = false

	_broadcaster = PacketPeerUDP.new()
	_broadcaster.set_broadcast_enabled(true)
	_host_server_id = randi()
	_broadcast_timer = 0.05

	lan_host_started.emit(hosted_port, get_local_ipv4_list())
	return OK

func join_server(ip: String, port: int, player_name: String) -> Error:
	disconnect_lan()
	stop_discovery()

	var clean_ip: String = ip.strip_edges()
	if clean_ip.is_empty():
		clean_ip = "127.0.0.1"
	var clean_port: int = clampi(port, 1024, 65535)
	var clean_name: String = player_name.strip_edges()
	if clean_name.is_empty():
		clean_name = "Игрок 2"
	local_name = clean_name
	client_name = clean_name

	_peer = ENetMultiplayerPeer.new()
	var err: Error = _peer.create_client(clean_ip, clean_port)
	if err != OK:
		_peer = null
		lan_error.emit("Не удалось подключиться к %s:%d (код %d)." % [clean_ip, clean_port, err])
		return err

	multiplayer.multiplayer_peer = _peer
	is_active = true
	is_host = false
	is_in_match = false
	local_player_idx = 1
	remote_peer_id = 1
	_connecting = true
	_connect_timer = CONNECT_TIMEOUT_SEC
	_intentional_disconnect = false
	return OK

func disconnect_lan() -> void:
	_intentional_disconnect = true
	_connecting = false
	_stop_broadcast()
	if _peer != null:
		_peer.close()
		_peer = null
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer = null
	is_active = false
	is_host = false
	is_in_match = false
	remote_peer_id = 0

func _stop_broadcast() -> void:
	if _broadcaster != null:
		_broadcaster.close()
		_broadcaster = null

func _send_discovery_beacon() -> void:
	if _broadcaster == null:
		return
	var payload: PackedByteArray = JSON.stringify({
		"magic": DISCOVERY_MAGIC,
		"id": _host_server_id,
		"host": host_name,
		"port": hosted_port,
		"felt": hosted_felt_theme,
		"mode": hosted_lan_submode,
	}).to_utf8_buffer()

	var targets: Array[String] = ["255.255.255.255", "127.0.0.1"]
	for ip in get_local_ipv4_list():
		var parts := ip.split(".")
		if parts.size() == 4:
			var bcast := "%s.%s.%s.255" % [parts[0], parts[1], parts[2]]
			if not targets.has(bcast):
				targets.append(bcast)

	for t in targets:
		_broadcaster.set_dest_address(t, PoolConstants.LAN_DISCOVERY_PORT)
		_broadcaster.put_packet(payload)

func _emit_servers_list() -> void:
	var list: Array[Dictionary] = []
	for entry in _discovered_servers.values():
		list.append(entry)
	lan_servers_updated.emit(list)

# ==============================================================================
# MULTIPLAYER CALLBACKS
# ==============================================================================

func _on_peer_connected(id: int) -> void:
	if is_host:
		remote_peer_id = id

func _on_peer_disconnected(id: int) -> void:
	if not is_active:
		return
	if is_host and id == remote_peer_id:
		var was_in_match: bool = is_in_match
		disconnect_lan()
		if was_in_match:
			lan_disconnected.emit("Соперник отключился от игры.")

func _on_connected_to_server() -> void:
	if not is_active or is_host:
		return
	_connecting = false
	remote_peer_id = 1
	_rpc_client_hello.rpc_id(1, local_name)

func _on_connection_failed() -> void:
	if _intentional_disconnect:
		return
	_connecting = false
	disconnect_lan()
	lan_error.emit("Не удалось подключиться к серверу. Убедитесь, что хост запущен.")

func _on_server_disconnected() -> void:
	if _intentional_disconnect:
		return
	_connecting = false
	var was_in_match: bool = is_in_match
	disconnect_lan()
	if was_in_match:
		lan_disconnected.emit("Хост закрыл игру или разорвал соединение.")
	else:
		lan_error.emit("Соединение с хостом потеряно.")

# ==============================================================================
# HANDSHAKE RPCs
# ==============================================================================

@rpc("any_peer", "call_remote", "reliable")
func _rpc_client_hello(guest_name: String) -> void:
	if not is_host or not is_active:
		return
	var sender: int = multiplayer.get_remote_sender_id()
	remote_peer_id = sender
	var clean_guest: String = guest_name.strip_edges()
	if clean_guest.is_empty():
		clean_guest = "Игрок 2"
	client_name = clean_guest
	is_in_match = true
	_stop_broadcast()
	_rpc_host_welcome.rpc_id(sender, host_name, client_name, hosted_felt_theme, hosted_lan_submode)
	lan_connected.emit(true, host_name, client_name, hosted_felt_theme, hosted_lan_submode)

@rpc("any_peer", "call_remote", "reliable")
func _rpc_host_welcome(h_name: String, c_name: String, felt_theme: int, lan_submode: int) -> void:
	if is_host or not is_active:
		return
	if multiplayer.get_remote_sender_id() != 1:
		return
	host_name = h_name
	client_name = c_name
	hosted_felt_theme = felt_theme
	hosted_lan_submode = lan_submode
	is_in_match = true
	lan_connected.emit(false, host_name, client_name, felt_theme, lan_submode)

# ==============================================================================
# PUBLIC SEND HELPERS (Called by Main.gd)
# ==============================================================================

func send_rack_sync(snapshot: Dictionary) -> void:
	if is_active and is_host and remote_peer_id > 0:
		_rpc_rack_sync.rpc_id(remote_peer_id, snapshot)

func send_balls_snapshot(balls_data: Dictionary, audio_events: Array) -> void:
	if is_active and is_host and remote_peer_id > 0:
		_rpc_balls_snapshot.rpc_id(remote_peer_id, balls_data, audio_events)

func send_cue_preview(pos: Vector2) -> void:
	if is_active and is_in_match and remote_peer_id > 0:
		_rpc_cue_preview.rpc_id(remote_peer_id, pos)

func send_place_cue(pos: Vector2) -> void:
	if is_active and is_in_match and remote_peer_id > 0:
		_rpc_place_cue.rpc_id(remote_peer_id, pos)

func send_call_pocket(pocket_idx: int, manual: bool) -> void:
	if is_active and is_in_match and remote_peer_id > 0:
		_rpc_call_pocket.rpc_id(remote_peer_id, pocket_idx, manual)

func send_shot_request(dir: Vector2, power_01: float, english: Vector2, chalk_01: float = 1.0) -> void:
	if is_active and not is_host and is_in_match:
		_rpc_request_shot.rpc_id(1, dir, power_01, english, chalk_01)

func send_shot_started(shooter_idx: int, dir: Vector2, power_01: float, english: Vector2) -> void:
	if is_active and is_host and remote_peer_id > 0:
		_rpc_shot_started.rpc_id(remote_peer_id, shooter_idx, dir, power_01, english)

func send_turn_outcome(snapshot: Dictionary, toast_title: String, toast_sub: String, is_foul: bool, outcome_status: String, winner: int) -> void:
	if is_active and is_host and remote_peer_id > 0:
		_rpc_turn_outcome.rpc_id(remote_peer_id, snapshot, toast_title, toast_sub, is_foul, outcome_status, winner)

func send_decision_request(choice: String) -> void:
	if is_active and not is_host and is_in_match:
		_rpc_request_decision.rpc_id(1, choice)

func send_new_rack_request() -> void:
	if is_active and not is_host and is_in_match:
		_rpc_request_new_rack.rpc_id(1)

func send_felt_theme(felt_theme: int) -> void:
	if is_active and is_in_match and remote_peer_id > 0:
		_rpc_felt_theme.rpc_id(remote_peer_id, felt_theme)

func send_avatar_pose(pos: Vector2, yaw: float, walking: bool, in_stance: bool, aim_dir: Vector2, power: float, english: Vector2, jump_y: float = 0.0, sprinting: bool = false, blocking: bool = false) -> void:
	if is_active and is_in_match and remote_peer_id > 0:
		_rpc_avatar_pose.rpc_id(remote_peer_id, pos, yaw, walking, in_stance, aim_dir, power, english, jump_y, sprinting, blocking)

func send_brawl_action(kind: String, origin: Vector3, dir: Vector3, extra_id: int = -1) -> void:
	if is_active and is_in_match and remote_peer_id > 0:
		_rpc_brawl_action.rpc_id(remote_peer_id, kind, origin, dir, extra_id)

func send_tiger_sync(tiger_state: Dictionary, orbs: Array, player_upgrades: Array, chaos_state: Dictionary) -> void:
	if is_active and is_host and is_in_match and remote_peer_id > 0:
		_rpc_tiger_sync.rpc_id(remote_peer_id, tiger_state, orbs, player_upgrades, chaos_state)

func send_pet_tiger_request() -> void:
	if is_active and not is_host and is_in_match:
		_rpc_pet_tiger.rpc_id(1)

func send_chalk_effect() -> void:
	if is_active and is_in_match and remote_peer_id > 0:
		_rpc_chalk_effect.rpc_id(remote_peer_id)

func send_vape_effect(flavor_idx: int) -> void:
	if is_active and is_in_match and remote_peer_id > 0:
		_rpc_vape_effect.rpc_id(remote_peer_id, flavor_idx)

func send_vomit_effect(payload: Dictionary) -> void:
	if is_active and is_in_match and remote_peer_id > 0:
		_rpc_vomit_effect.rpc_id(remote_peer_id, payload)

func send_smoke_puff(smoke_type: int, flavor_idx: int) -> void:
	if is_active and is_in_match and remote_peer_id > 0:
		_rpc_smoke_puff.rpc_id(remote_peer_id, smoke_type, flavor_idx)

# ==============================================================================
# GAMEPLAY RPC RECEIVERS
# ==============================================================================

@rpc("any_peer", "call_remote", "reliable")
func _rpc_rack_sync(snapshot: Dictionary) -> void:
	if not is_active or is_host or multiplayer.get_remote_sender_id() != 1:
		return
	rack_synced.emit(snapshot)

@rpc("any_peer", "call_remote", "unreliable_ordered")
func _rpc_balls_snapshot(balls_data: Dictionary, audio_events: Array) -> void:
	if not is_active or is_host or multiplayer.get_remote_sender_id() != 1:
		return
	balls_snapshot_received.emit(balls_data, audio_events)

@rpc("any_peer", "call_remote", "unreliable_ordered")
func _rpc_cue_preview(pos: Vector2) -> void:
	if not is_active or not is_in_match:
		return
	cue_preview_received.emit(pos)

@rpc("any_peer", "call_remote", "reliable")
func _rpc_place_cue(pos: Vector2) -> void:
	if not is_active or not is_in_match:
		return
	place_cue_requested.emit(pos)

@rpc("any_peer", "call_remote", "reliable")
func _rpc_call_pocket(pocket_idx: int, manual: bool) -> void:
	if not is_active or not is_in_match:
		return
	pocket_called_received.emit(pocket_idx, manual)

@rpc("any_peer", "call_remote", "reliable")
func _rpc_request_shot(dir: Vector2, power_01: float, english: Vector2, chalk_01: float) -> void:
	if not is_active or not is_host:
		return
	shot_requested.emit(dir, power_01, english, chalk_01)

@rpc("any_peer", "call_remote", "reliable")
func _rpc_shot_started(shooter_idx: int, dir: Vector2, power_01: float, english: Vector2) -> void:
	if not is_active or is_host or multiplayer.get_remote_sender_id() != 1:
		return
	shot_started_received.emit(shooter_idx, dir, power_01, english)

@rpc("any_peer", "call_remote", "reliable")
func _rpc_turn_outcome(snapshot: Dictionary, toast_title: String, toast_sub: String, is_foul: bool, outcome_status: String, winner: int) -> void:
	if not is_active or is_host or multiplayer.get_remote_sender_id() != 1:
		return
	turn_outcome_received.emit(snapshot, toast_title, toast_sub, is_foul, outcome_status, winner)

@rpc("any_peer", "call_remote", "reliable")
func _rpc_request_decision(choice: String) -> void:
	if not is_active or not is_host:
		return
	decision_requested.emit(choice)

@rpc("any_peer", "call_remote", "reliable")
func _rpc_request_new_rack() -> void:
	if not is_active or not is_host:
		return
	new_rack_requested_net.emit()

@rpc("any_peer", "call_remote", "reliable")
func _rpc_felt_theme(felt_theme: int) -> void:
	if not is_active or not is_in_match:
		return
	felt_theme_synced.emit(felt_theme)

@rpc("any_peer", "call_remote", "unreliable_ordered")
func _rpc_avatar_pose(pos: Vector2, yaw: float, walking: bool, in_stance: bool, aim_dir: Vector2, power: float, english: Vector2, jump_y: float, sprinting: bool, blocking: bool) -> void:
	if not is_active or not is_in_match:
		return
	remote_avatar_received.emit(pos, yaw, walking, in_stance, aim_dir, power, english, jump_y, sprinting, blocking)

@rpc("any_peer", "call_remote", "reliable")
func _rpc_brawl_action(kind: String, origin: Vector3, dir: Vector3, extra_id: int) -> void:
	if not is_active or not is_in_match:
		return
	brawl_action_received.emit(kind, origin, dir, extra_id)

@rpc("any_peer", "call_remote", "unreliable_ordered")
func _rpc_tiger_sync(tiger_state: Dictionary, orbs: Array, player_upgrades: Array, chaos_state: Dictionary) -> void:
	if not is_active or is_host or multiplayer.get_remote_sender_id() != 1:
		return
	tiger_sync_received.emit(tiger_state, orbs, player_upgrades, chaos_state)

@rpc("any_peer", "call_remote", "reliable")
func _rpc_pet_tiger() -> void:
	if not is_active or not is_host or not is_in_match:
		return
	pet_tiger_requested.emit()

@rpc("any_peer", "call_remote", "reliable")
func _rpc_chalk_effect() -> void:
	if not is_active or not is_in_match:
		return
	chalk_effect_received.emit()

@rpc("any_peer", "call_remote", "reliable")
func _rpc_vape_effect(flavor_idx: int) -> void:
	if not is_active or not is_in_match:
		return
	vape_effect_received.emit(flavor_idx)

@rpc("any_peer", "call_remote", "reliable")
func _rpc_vomit_effect(payload: Dictionary) -> void:
	if not is_active or not is_in_match:
		return
	vomit_effect_received.emit(payload)

@rpc("any_peer", "call_remote", "reliable")
func _rpc_smoke_puff(smoke_type: int, flavor_idx: int) -> void:
	if not is_active or not is_in_match:
		return
	smoke_effect_received.emit(smoke_type, flavor_idx)
