extends SceneTree

var _session: CoopSession
var _role: String
var _address: String
var _phase: int = 0
var _saw_pending: bool = false
var _saw_private_check: bool = false
var _saw_dialogue_roll: bool = false
var _saw_bad_code: bool = false
var _saw_host_close: bool = false
var _last_action: String = ""
var _failure: String = ""


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	if arguments.size() != 2 or not arguments[0] in ["host", "guest-a", "guest-b", "solo"]:
		printerr("Usage: -- <host|guest-a|guest-b|solo> <port|join-address|unused>")
		quit(1)
		return
	_role = arguments[0]
	_address = arguments[1]
	_session = CoopSession.new()
	root.add_child(_session)
	_session.connected.connect(_on_connected)
	_session.connection_failed.connect(_on_connection_failed)
	_session.event_received.connect(_on_event)
	_session.session_ended.connect(_on_session_ended)

	if _role == "solo":
		_test_solo()
		return
	if _role == "host":
		if _session.create_lobby(NetTransport.MODE_ENET, _role, {"port": _address.to_int(), "public_host": "127.0.0.1"}) != OK:
			_fail("host could not create lobby")
			return
		print("JOIN_ADDRESS=", _session.transport.get_join_address())
	elif _role == "guest-b":
		var wrong_code: String = "AAAAAA" if not _address.begins_with("AAAAAA@") else "BBBBBB"
		_session.join_lobby(NetTransport.MODE_ENET, wrong_code + "@" + _address.get_slice("@", 1), _role)
	else:
		_session.join_lobby(NetTransport.MODE_ENET, _address, _role)

	var timeout: int = Time.get_ticks_msec() + 20000
	while _failure.is_empty() and Time.get_ticks_msec() < timeout:
		await create_timer(0.015).timeout
		if _role == "host":
			_advance_host()
		_advance_guest_or_host()
		if _session.state.get("defeated", false):
			if not _saw_private_check or not _saw_dialogue_roll or (_role != "guest-b" and not _saw_pending) or (_role == "guest-b" and not _saw_bad_code):
				_fail("missing a privacy, dialogue roll, or reconnect checkpoint")
				return
			if _role == "host":
				await create_timer(0.5).timeout
				_session.leave_lobby()
			else:
				var close_deadline: int = Time.get_ticks_msec() + 3000
				while not _saw_host_close and Time.get_ticks_msec() < close_deadline:
					await create_timer(0.02).timeout
				if not _saw_host_close:
					_fail("guest did not close after the host left")
					return
			print("PASS ", _role, ": shared defeat and clean host shutdown after movement, dialogue and combat")
			quit(0)
			return
	if _failure.is_empty():
		_fail("timed out in phase %d" % _phase)


func _test_solo() -> void:
	if Engine.has_singleton("Steam"):
		print("Steam installed, skipping unavailable-path check")
	elif _session.create_lobby(NetTransport.MODE_STEAM, _role) != ERR_UNAVAILABLE:
		_fail("missing Steam runtime should return ERR_UNAVAILABLE")
		return
	if _session.create_lobby(NetTransport.MODE_SOLO, _role) != OK or not _session.transport.get_connected_peer_ids().is_empty():
		_fail("solo should run without remote peers")
		return
	_session.start_game()
	_session.submit(NetProtocol.REQUEST_MOVE, {"path": [Vector2i(2, 0)]})
	if _session.state["heroes"][0]["position"] != Vector2i.ZERO:
		_fail("non-adjacent move should not change the state")
		return
	_session.submit(NetProtocol.REQUEST_MOVE, {"path": [Vector2i(1, 0)]})
	if _session.state["heroes"][0]["position"] != Vector2i(1, 0) or _session.state["heroes"][2]["position"] != Vector2i(-1, 0):
		_fail("solo followers did not follow")
		return
	var beyond_tether: Array[Vector2i] = []
	for offset: int in range(1, NetProtocol.TETHER_RADIUS + 1):
		beyond_tether.append(Vector2i(-1 - offset, 0))
	_session.submit(NetProtocol.REQUEST_MOVE, {"path": beyond_tether}, 2)
	if _session.state["heroes"][2]["position"] != Vector2i(-1, 0):
		_fail("an invalid follower path exceeded the tether")
		return
	_session.submit(NetProtocol.REQUEST_INTERACT, {"object": "training_isolated"})
	var node: Dictionary = _session.state["callout"]
	if not node.has("options"):
		_fail("solo should see every dialogue")
		return
	_session.submit(NetProtocol.CALLOUT_CHOOSE, {"option": 0}, int(node["target"]))
	if not _session.state["callout"].is_empty():
		_fail("solo should choose for the targeted character")
		return
	print("PASS solo: local control and movement validation")
	quit(0)


func _on_connected() -> void:
	if _role != "host" and not _session.started:
		_session.set_ready(true)


func _on_connection_failed(error: Error) -> void:
	if _role == "solo":
		return
	if _role == "guest-b" and not _saw_bad_code and error == ERR_UNAUTHORIZED:
		_saw_bad_code = true
		_session.join_lobby.call_deferred(NetTransport.MODE_ENET, _address, _role)
		return
	_fail("connection error %s" % error_string(error))


func _on_session_ended() -> void:
	if _phase == 2 and _role != "host":
		_saw_host_close = true


func _on_event(event: Dictionary) -> void:
	match event["type"]:
		NetProtocol.CALLOUT_NODE:
			var node: Dictionary = event["node"]
			if _role != "solo" and node["isolated"] and node["target"] != _session.local_slot and (node.has("text") or node.has("options")):
				_fail("isolated node event exposed private dialogue")
		NetProtocol.CALLOUT_ENDED:
			if _role == "host":
				if _phase == 2:
					_phase = 3
				elif _phase == 4:
					_phase = 5
		NetProtocol.DICE_ROLLED:
			if _saw_private_check:
				_saw_dialogue_roll = true


func _advance_host() -> void:
	match _phase:
		0:
			if _session.players.size() == 3 and _session.players[1]["ready"] and _session.players[2]["ready"]:
				_session.start_game()
				_session.submit(NetProtocol.REQUEST_MOVE, {"path": [Vector2i(1, 0), Vector2i(2, 0)]})
				_phase = 1
		1:
			_phase = 2
			_session.submit(NetProtocol.REQUEST_INTERACT, {"object": "training_isolated"})
		3:
			_phase = 4
			_session.submit(NetProtocol.REQUEST_INTERACT, {"object": "training_callout"})
		5:
			_phase = 6
			_session.submit(NetProtocol.REQUEST_INTERACT, {"object": "training_combat"})
		6:
			var guest: Dictionary = _guest_a()
			if not guest.is_empty() and guest["pending"]:
				_saw_pending = true
			if _saw_pending and _session.state["combat"].is_empty():
				_phase = 7
				_session.submit(NetProtocol.REQUEST_INTERACT, {"object": "training_callout"})


func _advance_guest_or_host() -> void:
	if _session.state.is_empty():
		return
	var heroes: Array = _session.state["heroes"]
	var node: Dictionary = _session.state["callout"]
	var combat: Dictionary = _session.state["combat"]
	if not node.is_empty():
		if heroes[0]["position"] != Vector2i(2, 0) or heroes[1]["position"] != Vector2i(1, 0) or heroes[2]["position"] != Vector2i.ZERO:
			_fail("party positions were not synchronized")
			return
		var target: bool = int(node["target"]) == _session.local_slot
		if node["isolated"]:
			if node.has("text") != target or node.has("options") != target:
				_fail("incorrect visibility for isolated dialogue")
				return
			_saw_private_check = true
			if target and _last_action != "private":
				_last_action = "private"
				_session.submit(NetProtocol.CALLOUT_CHOOSE, {"option": 0})
		elif _last_action != "public":
			if _role == "host" and _phase == 4:
				_last_action = "public"
				_session.submit(NetProtocol.CALLOUT_ADVICE, {"option": 0})
				_session.submit(NetProtocol.CALLOUT_WHISPER_BONUS)
			elif target and node["advice"].has(0):
				_last_action = "public"
				_session.submit(NetProtocol.CALLOUT_CHOOSE, {"option": 0})
		if not node["isolated"] and target and _phase == 2 and _last_action != "defeat":
			_last_action = "defeat"
			_session.submit(NetProtocol.CALLOUT_CHOOSE, {"option": 2})
		return
	if combat.is_empty():
		return
	if _role == "guest-a" and _phase == 0:
		_phase = 1
		var token: String = _session.player_token
		var original_slot: int = _session.local_slot
		_session.leave_lobby()
		await create_timer(0.4).timeout
		_session.join_lobby(NetTransport.MODE_ENET, _address, _role, token)
		await _session.connected
		if _session.local_slot != original_slot:
			_fail("reconnecting player got a different character")
		return
	if _role != "host":
		if _phase < 2 and int(combat["round"]) >= 2:
			_phase = 2
		if _role == "guest-a" and not _session.players.is_empty():
			if _session.players[_session.local_slot]["pending"]:
				_saw_pending = true
				if heroes[_session.local_slot]["controller"] != "ai":
					_fail("pending player resumed before next round")
				return
			if int(combat["round"]) >= 2 and heroes[_session.local_slot]["controller"] != "human":
				_fail("player did not resume on the next round")
	if (_role == "host" and not _saw_pending) or int(combat["turn_slot"]) != _session.local_slot:
		return
	var turn: String = "%d:%d" % [combat["round"], combat["turn_slot"]]
	if turn != _last_action:
		_last_action = turn
		_session.submit(NetProtocol.REQUEST_ACTION, {"action": "guard" if int(combat["round"]) == 1 else "attack"})


func _guest_a() -> Dictionary:
	for player: Dictionary in _session.players:
		if player["name"] == "guest-a":
			return player
	return {}


func _fail(reason: String) -> void:
	_failure = reason
	printerr("FAIL ", _role, ": ", reason)
	quit(1)
