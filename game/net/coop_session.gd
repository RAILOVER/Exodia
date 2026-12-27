class_name CoopSession
extends Node

signal lobby_updated(players: Array[Dictionary])
signal connected
signal connection_failed(error: Error)
signal session_ended
signal game_started
signal state_updated(state: Dictionary)
signal event_received(event: Dictionary)
signal steam_invite_received(lobby_id: String, friend_id: int)

const HELLO_TIMEOUT_MS: int = 8000
const HEARTBEAT_INTERVAL_MS: int = 1000
const HOST_TIMEOUT_MS: int = 9000
const GameplaySession = preload("res://systems/session.gd")
const GameplayGateway = preload("res://systems/gameplay_gateway.gd")
const Cutscene = preload("res://systems/cutscene.gd")

var transport: NetTransport
var local_slot: int = -1
var player_token: String = ""
var started: bool = false
var state: Dictionary = {}
var players: Array[Dictionary] = []
var connection_error_message: String = ""

var _gameplay: GameplaySession
var _gateway: GameplayGateway
var _gameplay_events: Array[Dictionary] = []
var _active_cutscene: Dictionary = {}
var _cutscene_started_ms: int = 0
var _cutscene_duration_ms: int = 0
var _seats: Array[Dictionary] = []
var _pending_handshakes: Dictionary = {}
var _welcome_deadline: int = 0
var _heartbeat_due: int = 0
var _host_deadline: int = 0
var _host_timeout: int = HOST_TIMEOUT_MS
var _rejoining: bool = false
var _joined_handler: Callable
var _steam_transport: SteamTransport
var _listen_for_steam: bool = false


func create_lobby(mode: String, player_name: String, options: Dictionary = {}) -> Error:
	var backend: NetTransport = _make_transport(mode)
	if backend == null:
		return ERR_INVALID_PARAMETER
	_open(backend)
	player_token = _new_token()
	local_slot = 0
	_gameplay = GameplaySession.new(true, int(options.get("seed", -1)))
	_gateway = GameplayGateway.new(_gameplay)
	_gameplay.event_emitted.connect(_collect_gameplay_event)
	for slot: int in range(NetProtocol.MAX_PLAYERS):
		_seats.append(_empty_seat(slot))
	_assign_seat(0, NetProtocol.HOST_PEER_ID, player_name, player_token)
	var error: Error = transport.create_lobby(options)
	if error != OK:
		_fail(error)
	return error


func join_lobby(mode: String, address: String, player_name: String, token: String = "", options: Dictionary = {}) -> Error:
	var backend: NetTransport = _make_transport(mode)
	if backend == null or mode == NetTransport.MODE_SOLO or (not token.is_empty() and not _valid_token(token)):
		return ERR_INVALID_PARAMETER
	_open(backend)
	_gameplay = GameplaySession.new(false)
	_host_timeout = maxi(HEARTBEAT_INTERVAL_MS + 1, int(options.get("host_timeout_ms", HOST_TIMEOUT_MS)))
	player_token = _new_token() if token.is_empty() else token
	_rejoining = not token.is_empty()
	_joined_handler = _on_transport_joined.bind(player_name)
	transport.lobby_joined.connect(_joined_handler)
	var error: Error = transport.join_lobby(address, options)
	if error != OK:
		_fail(error)
	return error


func leave_lobby() -> void:
	var was_active: bool = transport != null
	_close()
	if was_active:
		session_ended.emit()


func set_ready(value: bool) -> Error:
	if transport == null or local_slot < 0 or started:
		return ERR_UNAVAILABLE
	if transport.is_host():
		_set_ready(local_slot, value)
		return OK
	return transport.send_to_host({"type": NetProtocol.PLAYER_READY, "ready": value})


func start_game() -> Error:
	return _start_game(false)


func load_last_campfire() -> Error:
	return _start_game(true)


func has_camp_save() -> bool:
	return is_game_host() and FileAccess.file_exists(_gameplay._save_path)


func _start_game(load_campfire: bool) -> Error:
	if transport == null or not transport.is_host() or started:
		return ERR_UNAVAILABLE
	for seat: Dictionary in _seats:
		if int(seat["peer"]) != 0 and not seat["ready"]:
			return ERR_UNAUTHORIZED
	if load_campfire:
		_gameplay_events.clear()
		if not _gameplay.dispatch({"type": "load", "actor": 0, "revision": _gameplay.snapshot().revision}):
			return ERR_INVALID_DATA
	started = true
	_send_active({"type": NetProtocol.START_GAME})
	_finish_gameplay_command()
	game_started.emit()
	return OK


func can_control_slot(slot: int) -> bool:
	if transport == null or not started or slot < 0 or slot >= NetProtocol.MAX_PLAYERS:
		return false
	if transport.is_host():
		return transport.mode == NetTransport.MODE_SOLO or slot == local_slot or int(_seats[slot]["peer"]) == 0 or _seats[slot]["pending"]
	return slot == local_slot and slot < players.size() and not players[slot]["pending"]


func is_game_host() -> bool:
	return transport != null and transport.is_host()


func gameplay_catalog() -> Dictionary:
	return _gameplay.catalog() if _gameplay != null else {}


func hosted_gameplay_view(slot: int) -> Dictionary:
	if is_game_host() and can_control_slot(slot):
		return _gateway.snapshot(slot)
	return {}


func submit_gameplay(command: Dictionary) -> Error:
	if transport == null or not started:
		return ERR_UNAVAILABLE
	var actor: Variant = command.get("actor", local_slot)
	if typeof(actor) not in [TYPE_INT, TYPE_FLOAT] or actor < 0 or actor >= NetProtocol.MAX_PLAYERS or int(actor) != actor:
		return ERR_UNAUTHORIZED
	if command.get("type") == "start":
		if not transport.is_host():
			return ERR_UNAUTHORIZED
		return OK if _dispatch_trusted(command) else ERR_INVALID_DATA
	if not can_control_slot(int(actor)):
		return ERR_UNAUTHORIZED
	if transport.is_host():
		return OK if _apply_gameplay(int(actor), command) else ERR_INVALID_DATA
	return transport.send_to_host({"type": NetProtocol.GAMEPLAY_COMMAND, "command": command})


func listen_for_steam_invites(app_id: int = 0) -> Error:
	if transport != null and transport.mode == NetTransport.MODE_SOLO:
		return ERR_UNAVAILABLE
	var error: Error = _get_steam_transport().initialize(app_id)
	_listen_for_steam = error == OK
	return error


func _process(_delta: float) -> void:
	if _listen_for_steam and (transport == null or transport.mode == NetTransport.MODE_ENET):
		_steam_transport.poll()
	if transport == null:
		return
	transport.poll()
	if transport == null:
		return
	var now: int = Time.get_ticks_msec()
	if _welcome_deadline != 0 and now >= _welcome_deadline:
		_fail(ERR_TIMEOUT, "L’hôte n’a pas répondu à la demande de connexion.")
		return
	if transport.is_host():
		if transport.mode != NetTransport.MODE_SOLO and now >= _heartbeat_due:
			_heartbeat_due = now + HEARTBEAT_INTERVAL_MS
			_send_active({"type": NetProtocol.HEARTBEAT})
		for peer_id: int in _pending_handshakes.keys():
			if now >= int(_pending_handshakes[peer_id]):
				_pending_handshakes.erase(peer_id)
				transport.disconnect_peer(peer_id)
	elif _host_deadline != 0 and now >= _host_deadline:
		_fail(ERR_TIMEOUT, "L’hôte ne répond plus. Rejoignez le salon pour tenter de retrouver votre héros.")


func _exit_tree() -> void:
	_close()


func _make_transport(mode: String) -> NetTransport:
	match mode:
		NetTransport.MODE_SOLO:
			return SoloTransport.new()
		NetTransport.MODE_ENET:
			return ENetTransport.new()
		NetTransport.MODE_STEAM:
			return _get_steam_transport()
	return null


func _get_steam_transport() -> SteamTransport:
	if _steam_transport == null:
		_steam_transport = SteamTransport.new()
		_steam_transport.invite_received.connect(steam_invite_received.emit)
	return _steam_transport


func _open(backend: NetTransport) -> void:
	_close()
	connection_error_message = ""
	transport = backend
	transport.lobby_created.connect(_on_transport_created)
	transport.lobby_join_failed.connect(_fail)
	transport.peer_connected.connect(_on_peer_connected)
	transport.peer_disconnected.connect(_on_peer_disconnected)
	transport.message_received.connect(_on_message)


func _close() -> void:
	if transport != null:
		var backend: NetTransport = transport
		transport = null
		backend.lobby_created.disconnect(_on_transport_created)
		backend.lobby_join_failed.disconnect(_fail)
		backend.peer_connected.disconnect(_on_peer_connected)
		backend.peer_disconnected.disconnect(_on_peer_disconnected)
		backend.message_received.disconnect(_on_message)
		if not _joined_handler.is_null():
			backend.lobby_joined.disconnect(_joined_handler)
			_joined_handler = Callable()
		backend.leave_lobby()
	local_slot = -1
	started = false
	state = {}
	players = []
	_seats.clear()
	_pending_handshakes.clear()
	_gameplay_events.clear()
	_active_cutscene = {}
	_gameplay = null
	_gateway = null
	_welcome_deadline = 0
	_heartbeat_due = 0
	_host_deadline = 0
	_rejoining = false


func _fail(error: Error, message: String = "") -> void:
	var was_connected: bool = local_slot >= 0
	_close()
	connection_error_message = message
	if was_connected:
		session_ended.emit()
	connection_failed.emit(error)


func _on_transport_created(_code: String) -> void:
	_publish_lobby()
	connected.emit()


func _on_transport_joined(code: String, player_name: String) -> void:
	_welcome_deadline = Time.get_ticks_msec() + HELLO_TIMEOUT_MS
	var error: Error = transport.send_to_host({
		"type": NetProtocol.HELLO, "version": NetProtocol.VERSION, "game_version": _game_version(), "code": code,
		"name": _clean_name(player_name), "token": player_token, "rejoin": _rejoining,
	})
	if error != OK:
		_fail(error)


func _game_version() -> String:
	return str(ProjectSettings.get_setting("application/config/version"))


func _on_peer_connected(peer_id: int) -> void:
	if transport != null and transport.is_host():
		_pending_handshakes[peer_id] = Time.get_ticks_msec() + HELLO_TIMEOUT_MS


func _on_peer_disconnected(peer_id: int) -> void:
	if transport == null:
		return
	if not transport.is_host():
		if peer_id == NetProtocol.HOST_PEER_ID:
			if local_slot < 0:
				_fail(ERR_CANT_CONNECT)
			else:
				leave_lobby()
		return
	_pending_handshakes.erase(peer_id)
	var slot: int = _slot_for_peer(peer_id)
	if slot < 0:
		return
	if started:
		_seats[slot]["peer"] = 0
		_seats[slot]["pending"] = false
		_publish_lobby()
		_notify_seat(NetProtocol.PLAYER_DISCONNECTED, slot)
		var snapshot: Dictionary = _gameplay.snapshot()
		if snapshot["mode"] != "creation" and slot == int(snapshot["leader"]):
			for offset: int in range(1, NetProtocol.MAX_PLAYERS):
				var successor: int = (slot + offset) % NetProtocol.MAX_PLAYERS
				var seat: Dictionary = _seats[successor]
				if int(seat["peer"]) != 0 and not seat["pending"]:
					if _dispatch_trusted({"type": "transfer_leader", "actor": successor, "revision": snapshot["revision"]}):
						return
		_publish_local_gameplay([])
	else:
		_seats[slot] = _empty_seat(slot)
		_publish_lobby()


func _on_message(peer_id: int, message: Dictionary) -> void:
	if transport == null:
		return
	var kind: String = message["type"]
	if transport.is_host():
		if kind == NetProtocol.HELLO and _pending_handshakes.has(peer_id):
			_accept_hello(peer_id, message)
		elif peer_id != NetProtocol.HOST_PEER_ID:
			var slot: int = _slot_for_peer(peer_id)
			if slot >= 0 and not _seats[slot]["pending"]:
				_apply_host_command(slot, message)
	elif peer_id == NetProtocol.HOST_PEER_ID:
		_receive_host_message(kind, message)


func _accept_hello(peer_id: int, message: Dictionary) -> void:
	var game_version: Variant = message.get("game_version")
	if not game_version is String or game_version != _game_version():
		var guest_version: String = game_version.left(64) if game_version is String and not game_version.is_empty() else "inconnue"
		_reject(peer_id, ERR_INVALID_DATA, "Versions du jeu incompatibles : invité %s, hôte %s." % [guest_version, _game_version()])
		return
	if typeof(message.get("version")) != TYPE_INT or message["version"] != NetProtocol.VERSION:
		_reject(peer_id, ERR_INVALID_DATA, "Protocole réseau incompatible (hôte : v%d)." % NetProtocol.VERSION)
		return
	var code: Variant = message.get("code")
	var token: Variant = message.get("token")
	var name_value: Variant = message.get("name")
	var rejoin: Variant = message.get("rejoin")
	if not code is String or not transport.verify_join_code(code) or not token is String or not _valid_token(token) or not name_value is String or not rejoin is bool:
		_reject(peer_id, ERR_UNAUTHORIZED)
		return
	var slot: int = _slot_for_token(token)
	if slot >= 0 and int(_seats[slot]["peer"]) != 0:
		_reject(peer_id, ERR_BUSY)
		return
	if slot < 0 and rejoin:
		_reject(peer_id, ERR_UNAUTHORIZED)
		return
	var reconnecting: bool = slot >= 0
	if slot < 0:
		slot = _available_seat()
	if slot < 0:
		_reject(peer_id, ERR_ALREADY_IN_USE)
		return

	_pending_handshakes.erase(peer_id)
	if reconnecting:
		name_value = _seats[slot]["name"]
	_assign_seat(slot, peer_id, name_value, token)
	var snapshot: Dictionary = _gameplay.snapshot()
	var pending: bool = started and snapshot["mode"] == "combat"
	_seats[slot]["pending"] = pending
	if pending:
		_seats[slot]["pending_round"] = snapshot["context"]["round"]
	transport.send_to_peer(peer_id, {"type": NetProtocol.WELCOME, "slot": slot, "pending": pending, "started": started})
	_publish_lobby()
	if started:
		_send_gameplay(peer_id, -1 if pending else slot, [], true)
		if not pending:
			_notify_seat(NetProtocol.PLAYER_RECONNECTED, slot)
			_publish_local_gameplay([])


func _reject(peer_id: int, error: Error, message: String = "") -> void:
	transport.send_to_peer(peer_id, {"type": NetProtocol.JOIN_REJECTED, "error": error, "message": message})
	_pending_handshakes[peer_id] = Time.get_ticks_msec() + 1000


func _receive_host_message(kind: String, message: Dictionary) -> void:
	if local_slot < 0:
		match kind:
			NetProtocol.WELCOME:
				local_slot = int(message["slot"])
				_welcome_deadline = 0
				_host_deadline = Time.get_ticks_msec() + _host_timeout
				started = bool(message["started"])
				connected.emit()
				if started:
					state = _gameplay.snapshot()
					game_started.emit()
			NetProtocol.JOIN_REJECTED:
				var error: Error = int(message["error"]) as Error
				_fail(error, str(message.get("message", "")))
		return
	_host_deadline = Time.get_ticks_msec() + _host_timeout
	match kind:
		NetProtocol.HEARTBEAT:
			pass
		NetProtocol.LOBBY_STATE:
			_set_lobby_view(message["players"])
		NetProtocol.START_GAME:
			if not started:
				started = true
				state = _gameplay.snapshot()
				game_started.emit()
		NetProtocol.STATE_SNAPSHOT:
			_receive_gameplay(message["state"], message["events"])
		NetProtocol.PLAYER_DISCONNECTED, NetProtocol.PLAYER_RECONNECTED:
			event_received.emit(message)


func _apply_host_command(slot: int, message: Dictionary) -> void:
	var kind: String = message["type"]
	if not started and kind == NetProtocol.PLAYER_READY and message.get("ready") is bool:
		_set_ready(slot, message["ready"])
	elif started and kind == NetProtocol.GAMEPLAY_COMMAND and message.get("command") is Dictionary:
		_apply_gameplay(slot, message["command"])


func _set_ready(slot: int, ready: bool) -> void:
	_seats[slot]["ready"] = ready
	_publish_lobby()


func _collect_gameplay_event(event: Dictionary) -> void:
	_gameplay_events.append(event)


func _apply_gameplay(slot: int, command: Dictionary) -> bool:
	_gameplay_events.clear()
	if not _gateway.apply_command(slot, command)["accepted"]:
		return false
	_active_cutscene = {}
	_finish_gameplay_command()
	return true


func _dispatch_trusted(command: Dictionary) -> bool:
	_gameplay_events.clear()
	if not _gameplay.dispatch(command, -1):
		return false
	_finish_gameplay_command()
	return true


func _finish_gameplay_command() -> void:
	var events: Array[Dictionary] = _gameplay_events
	_gameplay_events = []
	for event: Dictionary in events:
		if event.type == "cutscene":
			_active_cutscene = event
			_cutscene_started_ms = Time.get_ticks_msec()
			_cutscene_duration_ms = int(Cutscene.total_duration(Cutscene.get_cutscene(str(event.id))) * 1000.0)
	var snapshot: Dictionary = _gameplay.snapshot()
	var resumed: Array[int] = []
	for seat: Dictionary in _seats:
		if seat["pending"] and (snapshot["mode"] != "combat" or int(snapshot["context"]["round"]) > int(seat["pending_round"])):
			seat["pending"] = false
			resumed.append(int(seat["slot"]))
	if not resumed.is_empty():
		_publish_lobby()
	_publish_gameplay(events)
	for slot: int in resumed:
		_notify_seat(NetProtocol.PLAYER_RECONNECTED, slot)


func _publish_gameplay(events: Array[Dictionary] = []) -> void:
	for seat: Dictionary in _seats:
		var peer_id: int = int(seat["peer"])
		if peer_id > NetProtocol.HOST_PEER_ID:
			_send_gameplay(peer_id, -1 if seat["pending"] else int(seat["slot"]), events)
	_publish_local_gameplay(events)


func _send_gameplay(peer_id: int, viewer: int, events: Array[Dictionary], resume: bool = false) -> void:
	var snapshot: Dictionary = _gateway.snapshot(viewer)
	if resume and not _active_cutscene.is_empty():
		var elapsed_ms: int = Time.get_ticks_msec() - _cutscene_started_ms
		if elapsed_ms < _cutscene_duration_ms:
			var cutscene: Dictionary = _gateway.event_view(_active_cutscene, viewer)
			if not cutscene.is_empty():
				cutscene.elapsed_seconds = elapsed_ms / 1000.0
				snapshot.resumed_cutscene = cutscene
	var error: Error = transport.send_to_peer(peer_id, {
		"type": NetProtocol.STATE_SNAPSHOT, "state": snapshot,
		"events": _filtered_events(events, viewer, false),
	})
	if error != OK and error != ERR_UNAVAILABLE:
		push_warning("Gameplay snapshot send failed: " + error_string(error))


func _publish_local_gameplay(events: Array[Dictionary]) -> void:
	var solo: bool = transport.mode == NetTransport.MODE_SOLO
	var snapshot: Dictionary = _gameplay.snapshot()
	var viewer: int = local_slot
	var vat: Dictionary = snapshot if snapshot["mode"] == "vat" else state
	if vat.get("mode") == "vat":
		var target: int = int(vat["context"]["actor"])
		if int(_seats[target]["peer"]) == 0:
			viewer = target
	state = _gateway.snapshot(viewer, solo)
	for event: Dictionary in _filtered_events(events, viewer, solo):
		event_received.emit(event)
	state_updated.emit(state)


func _filtered_events(events: Array[Dictionary], viewer: int, see_all: bool) -> Array[Dictionary]:
	var filtered: Array[Dictionary] = []
	for event: Dictionary in events:
		var view: Dictionary = _gateway.event_view(event, viewer, see_all)
		if not view.is_empty():
			filtered.append(view)
	return filtered


func _receive_gameplay(snapshot: Dictionary, events: Array) -> void:
	if not _gameplay.apply_snapshot(snapshot):
		return
	state = _gameplay.snapshot()
	for event: Dictionary in events:
		event_received.emit(event)
	state_updated.emit(state)


func _notify_seat(kind: String, slot: int) -> void:
	var event: Dictionary = {"type": kind, "slot": slot}
	_send_active(event)
	event_received.emit(event)


func _publish_lobby() -> void:
	var view: Array[Dictionary] = []
	for seat: Dictionary in _seats:
		view.append({
			"slot": seat["slot"], "name": seat["name"], "online": int(seat["peer"]) != 0,
			"ready": seat["ready"], "pending": seat["pending"],
		})
	_send_active({"type": NetProtocol.LOBBY_STATE, "players": view})
	_set_lobby_view(view)


func _send_active(message: Dictionary) -> void:
	for seat: Dictionary in _seats:
		var peer_id: int = int(seat["peer"])
		if peer_id > NetProtocol.HOST_PEER_ID:
			transport.send_to_peer(peer_id, message)


func _set_lobby_view(view: Array) -> void:
	players.assign(view)
	lobby_updated.emit(players)


func _empty_seat(slot: int) -> Dictionary:
	return {"slot": slot, "peer": 0, "ready": false, "pending": false, "name": "", "token": ""}


func _assign_seat(slot: int, peer_id: int, player_name: String, token: String) -> void:
	_seats[slot] = {
		"slot": slot, "peer": peer_id, "name": _clean_name(player_name),
		"ready": false, "pending": false, "token": token,
	}


func _slot_for_peer(peer_id: int) -> int:
	for seat: Dictionary in _seats:
		if int(seat["peer"]) == peer_id:
			return int(seat["slot"])
	return -1


func _slot_for_token(token: String) -> int:
	for seat: Dictionary in _seats:
		if seat["token"] == token:
			return int(seat["slot"])
	return -1


func _available_seat() -> int:
	for seat: Dictionary in _seats:
		if str(seat["token"]).is_empty():
			return int(seat["slot"])
	for seat: Dictionary in _seats:
		if int(seat["peer"]) == 0:
			return int(seat["slot"])
	return -1


func _new_token() -> String:
	return Crypto.new().generate_random_bytes(24).hex_encode()


func _valid_token(token: String) -> bool:
	return token.length() == 48 and token.is_valid_hex_number(false)


func _clean_name(player_name: String) -> String:
	var cleaned: String = player_name.strip_edges().replace("\n", " ").replace("\r", " ").left(32)
	return "Player" if cleaned.is_empty() else cleaned
