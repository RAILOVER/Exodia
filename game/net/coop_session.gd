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

var transport: NetTransport
var local_slot: int = -1
var player_token: String = ""
var started: bool = false
var state: Dictionary = {}
var players: Array[Dictionary] = []

var _adapter: GameplayCommandAdapter
var _seats: Array[Dictionary] = []
var _pending_handshakes: Dictionary = {}
var _last_hover: Dictionary = {}
var _welcome_deadline: int = 0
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
	_adapter = GameplayCommandAdapter.new()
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
	return submit(NetProtocol.PLAYER_READY, {"ready": value})


func start_game() -> Error:
	return submit(NetProtocol.START_GAME)


func listen_for_steam_invites(app_id: int = 0) -> Error:
	if transport != null and transport.mode == NetTransport.MODE_SOLO:
		return ERR_UNAVAILABLE
	var error: Error = _get_steam_transport().initialize(app_id)
	_listen_for_steam = error == OK
	return error


func submit(kind: String, data: Dictionary = {}, as_slot: int = -1) -> Error:
	if transport == null or local_slot < 0:
		return ERR_UNAVAILABLE
	var message: Dictionary = data.duplicate(true)
	message["type"] = kind
	if transport.is_host():
		var slot: int = local_slot if as_slot < 0 else as_slot
		if slot != local_slot and (slot >= _seats.size() or (transport.mode != NetTransport.MODE_SOLO and slot != _adapter.choose_host_slot())):
			return ERR_UNAUTHORIZED
		_apply_host_command(slot, message)
		return OK
	return transport.send_to_host(message)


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
		_fail(ERR_TIMEOUT)
		return
	if transport.is_host():
		for peer_id: int in _pending_handshakes.keys():
			if now >= int(_pending_handshakes[peer_id]):
				_pending_handshakes.erase(peer_id)
				transport.disconnect_peer(peer_id)
		if started:
			var events: Array[Dictionary] = _adapter.tick(transport.mode != NetTransport.MODE_SOLO)
			if not events.is_empty():
				_publish_gameplay(events)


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
	_last_hover.clear()
	_adapter = null
	_welcome_deadline = 0
	_rejoining = false


func _fail(error: Error) -> void:
	_close()
	connection_failed.emit(error)


func _on_transport_created(_code: String) -> void:
	_publish_lobby()
	connected.emit()


func _on_transport_joined(code: String, player_name: String) -> void:
	_welcome_deadline = Time.get_ticks_msec() + HELLO_TIMEOUT_MS
	var error: Error = transport.send_to_host({
		"type": NetProtocol.HELLO, "version": NetProtocol.VERSION, "code": code,
		"name": _clean_name(player_name), "token": player_token, "rejoin": _rejoining,
	})
	if error != OK:
		_fail(error)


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
	_last_hover.erase(slot)
	if started:
		_seats[slot]["peer"] = 0
		_seats[slot]["pending"] = false
		var events: Array[Dictionary] = _adapter.set_control(slot, false)
		events.append({"type": NetProtocol.PLAYER_DISCONNECTED, "slot": slot})
		_publish_lobby()
		_publish_gameplay(events)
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
	if typeof(message.get("version")) != TYPE_INT or message["version"] != NetProtocol.VERSION:
		_reject(peer_id, ERR_INVALID_DATA)
		return
	var code: Variant = message.get("code")
	var token: Variant = message.get("token")
	var name_value: Variant = message.get("name")
	var rejoin: Variant = message.get("rejoin")
	if not code is String or not transport.verify_join_code(code) or not token is String or not _valid_token(token) or not name_value is String or not rejoin is bool:
		_reject(peer_id, ERR_UNAUTHORIZED)
		return
	var slot: int = _slot_for_token(token)
	if (slot >= 0 and int(_seats[slot]["peer"]) != 0) or (slot < 0 and rejoin):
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
	var pending: bool = started and not _adapter.combat.is_empty()
	_seats[slot]["pending"] = pending
	transport.send_to_peer(peer_id, {"type": NetProtocol.WELCOME, "slot": slot, "pending": pending, "started": started})
	_publish_lobby()
	if started:
		if not pending:
			_adapter.set_control(slot, true)
		var events: Array[Dictionary] = []
		if not pending:
			events.append({
				"type": NetProtocol.PLAYER_RECONNECTED, "slot": slot, "reconnected": reconnecting,
			})
		_publish_gameplay(events)


func _reject(peer_id: int, error: Error) -> void:
	transport.send_to_peer(peer_id, {"type": NetProtocol.JOIN_REJECTED, "error": error})
	_pending_handshakes[peer_id] = Time.get_ticks_msec() + 1000


func _receive_host_message(kind: String, message: Dictionary) -> void:
	if local_slot < 0:
		match kind:
			NetProtocol.WELCOME:
				local_slot = int(message["slot"])
				_welcome_deadline = 0
				started = bool(message["started"])
				connected.emit()
				if started:
					game_started.emit()
			NetProtocol.JOIN_REJECTED:
				var error: Error = int(message["error"]) as Error
				_fail(error)
		return
	match kind:
		NetProtocol.LOBBY_STATE:
			_set_lobby_view(message["players"])
		NetProtocol.START_GAME:
			if not started:
				started = true
				game_started.emit()
		NetProtocol.STATE_SNAPSHOT:
			_set_state(message["state"])
		_:
			event_received.emit(message)


func _apply_host_command(slot: int, message: Dictionary) -> void:
	var kind: String = message["type"]
	if not started:
		match kind:
			NetProtocol.PLAYER_READY:
				if message.get("ready") is bool:
					_seats[slot]["ready"] = message["ready"]
					_publish_lobby()
			NetProtocol.START_GAME:
				if slot == 0:
					_start()
		return
	if kind == NetProtocol.CALLOUT_HOVER:
		var now: int = Time.get_ticks_usec()
		var interval: int = int(1000000.0 / NetProtocol.HOVER_RATE_LIMIT_HZ)
		if _last_hover.has(slot) and now - int(_last_hover[slot]) < interval:
			return
		_last_hover[slot] = now
	var events: Array[Dictionary] = _adapter.apply_command(slot, kind, message)
	if not events.is_empty():
		_publish_gameplay(events)


func _start() -> void:
	for seat: Dictionary in _seats:
		if int(seat["peer"]) != 0 and int(seat["slot"]) != 0 and not seat["ready"]:
			return
	started = true
	for seat: Dictionary in _seats:
		if int(seat["peer"]) != 0 or transport.mode == NetTransport.MODE_SOLO:
			_adapter.set_control(int(seat["slot"]), true)
	_send_active({"type": NetProtocol.START_GAME})
	game_started.emit()
	_publish_gameplay([])


func _publish_gameplay(events: Array[Dictionary]) -> void:
	var entering_round: bool = false
	for event: Dictionary in events:
		if (event["type"] == NetProtocol.TURN_STARTED and int(_adapter.combat.get("actions", -1)) == 0) or event["type"] in [NetProtocol.COMBAT_ENDED, NetProtocol.PARTY_DEFEATED]:
			entering_round = true
			break
	if entering_round:
		var changed: bool = false
		for seat: Dictionary in _seats:
			if seat["pending"] and int(seat["peer"]) != 0:
				seat["pending"] = false
				var slot: int = int(seat["slot"])
				_adapter.set_control(slot, true)
				events.append({"type": NetProtocol.PLAYER_RECONNECTED, "slot": slot})
				changed = true
		if changed:
			_publish_lobby()
	for seat: Dictionary in _seats:
		var peer_id: int = int(seat["peer"])
		if peer_id > NetProtocol.HOST_PEER_ID:
			var slot: int = int(seat["slot"])
			var view_slot: int = -1 if seat["pending"] else slot
			transport.send_to_peer(peer_id, {"type": NetProtocol.STATE_SNAPSHOT, "state": _adapter.snapshot(view_slot)})
			for event: Dictionary in events:
				var view: Dictionary = _event_view(event, view_slot, false)
				if not view.is_empty():
					transport.send_to_peer(peer_id, view)
	var see_all: bool = transport.mode == NetTransport.MODE_SOLO
	var host_slot: int = _adapter.choose_host_slot()
	if host_slot < 0:
		host_slot = local_slot
	_set_state(_adapter.snapshot(host_slot, see_all))
	for event: Dictionary in events:
		var view: Dictionary = _event_view(event, host_slot, see_all)
		if not view.is_empty():
			event_received.emit(view)


func _event_view(event: Dictionary, slot: int, see_all: bool) -> Dictionary:
	if event["type"] == NetProtocol.STATE_SNAPSHOT:
		return {}
	if event.has("_private_slot") and not see_all and int(event["_private_slot"]) != slot:
		return {}
	if event["type"] == NetProtocol.CALLOUT_NODE:
		return {"type": NetProtocol.CALLOUT_NODE, "node": _adapter.snapshot(slot, see_all)["callout"]}
	var view: Dictionary = event.duplicate(true)
	view.erase("_private_slot")
	return view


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


func _set_state(view: Dictionary) -> void:
	state = view
	state_updated.emit(state)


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
