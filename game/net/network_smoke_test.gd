extends SceneTree

class NoUPnPGateway extends ENetTransport:
	func _upnp_discovery() -> Callable:
		return func(_upnp: UPNP) -> int: return UPNP.UPNP_RESULT_NO_DEVICES

class LegacyENetGuest extends ENetTransport:
	func send_to_peer(peer_id: int, message: Dictionary) -> Error:
		if message.type == NetProtocol.HELLO:
			message = message.merged({"version": 4}, true)
		return super.send_to_peer(peer_id, message)

class VersionedGuest extends CoopSession:
	var test_version: String = "999.0.0"
	var legacy_protocol := false

	func _game_version() -> String:
		return test_version

	func _make_transport(mode: String) -> NetTransport:
		return LegacyENetGuest.new() if legacy_protocol and mode == NetTransport.MODE_ENET else super._make_transport(mode)

var _session: CoopSession
var _role: String
var _address: String
var _load_camp: bool
var _catalog: Dictionary
var _failed: bool
var _bad_code: bool
var _rejoin_slot: int = -1
var _token: String
var _retry_join: bool
var _pending_seen: bool
var _resumed: bool
var _movement: bool
var _checkpoint: Dictionary
var _restored: bool
var _defeat_events: Array[String] = []
var _beauty_roll: bool
var _vat_seen: bool
var _vat_actor: int = -1
var _vat_revision: int = -1
var _private_roll: bool
var _vat_verified: bool
var _completed: bool
var _sent_revision: int = -1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() not in [2, 3] or args[0] not in ["host", "guest-a", "guest-b", "solo"]:
		printerr("Usage: -- <host|guest-a|guest-b|solo> <port|join-address> [load]")
		quit(1)
		return
	_role = args[0]
	_address = args[1]
	_load_camp = args.size() == 3 and args[2] == "load"
	_session = CoopSession.new()
	root.add_child(_session)
	_session.connected.connect(_connected)
	_session.connection_failed.connect(_connection_failed)
	_session.session_ended.connect(_session_ended)
	_session.state_updated.connect(_observe_state)
	_session.event_received.connect(_observe_event)

	if _role == "solo":
		await _solo()
		return
	create_timer(24.0).timeout.connect(func() -> void:
		_fail("timeout at revision %s, mode %s, context %s, seats %s" % [
			_session.state.get("revision"), _session.state.get("mode"), _session.state.get("context"), _session.players]))
	if _role == "host":
		if not _check(_session.create_lobby(NetTransport.MODE_ENET, _role, {
			"port": _address.to_int(), "public_host": "127.0.0.1", "seed": 374,
		}) == OK, "create ENet lobby"): return
		print("JOIN_ADDRESS=", _session.transport.get_join_address())
		if _load_camp:
			await _host_load()
		else:
			await _host()
	else:
		var wrong: String = "AAAAAA" if not _address.begins_with("AAAAAA@") else "BBBBBB"
		_join(wrong + "@" + _address.get_slice("@", 1) if _role == "guest-b" and not _load_camp else _address)
		while not _failed and not _completed:
			await process_frame
			if _load_camp:
				_guest_load()
			else:
				_guest_step()


func _host() -> void:
	_catalog = _session.gameplay_catalog()
	while not _session.players.all(func(seat: Dictionary) -> bool: return seat.online and seat.ready):
		await process_frame
	if not _check(not _session.has_camp_save() and _session.load_last_campfire() == ERR_INVALID_DATA
			and not _session.started, "missing save leaves ENet lobby open without starting"): return
	if not _check(_session.start_game() == OK, "open real creation"): return
	if not _check(_session.submit_gameplay(_command("start", 0)) == ERR_INVALID_DATA, "start requires three sheets"): return
	if not _send("create", 0, {"sheet": _sheet(0)}): return
	while _session.state.party.any(func(hero: Dictionary) -> bool: return hero.is_empty()):
		await process_frame
	if not _send("start", 0): return
	ZoneTestBase.soften(_session._gameplay)
	if not _send("light", 0, {"option": "light_torch"}) or not _walk("north", 1): return
	if not _send("light", 0, {"option": "extinguish_torch"}) or not _walk("north", 3) or not _walk("west", 6): return
	if not _send("interact", 0, {"option": "z0_camp"}): return
	if not _check(_session.has_camp_save(), "ENet host writes the campfire save"): return
	if not _walk("east", 16) or not _walk("north", 4): return
	if not _check(_session.state.mode == "special" and _session.state.context.id == "z0_lost_beauty", "find La Belle égarée"): return
	while _session.state.mode == "special":
		await process_frame
	if not _check(_session.state.mode == "defeat" and _session.state.context.actor == 1 and _beauty_roll, "Belle causes shared defeat"): return
	if not _check(_session.submit_gameplay(_command("restore", 1)) == ERR_UNAUTHORIZED, "non-controller cannot restore"): return
	if not _send("restore", 0): return

	if not _walk("east", 6) or not _walk("north", 1): return
	if not _send("interact", 0, {"option": "z0_refugee"}): return
	while _session.state.mode == "dialogue":
		await process_frame
	if not _check(_session.state.party[2].items.has("postern_key"), "targeted refugee dialogue gives key"): return
	if not _send("light", 0, {"option": "light_lantern"}): return
	if not _walk("north", 20): return
	if not _check(_session.state.mode == "combat", "open sentinel combat"): return
	var guest_slot: int = _seat_named("guest-a")
	while not _session.players[guest_slot].pending:
		await process_frame
	if not _check(_session.can_control_slot(guest_slot), "host can control pending seat"): return
	while _session.state.mode == "combat":
		var context: Dictionary = _session.state.context
		var actor: int = context.order[context.index]
		if _session.can_control_slot(actor):
			if not _send("combat", actor, {"option": "guard" if context.round == 1 else "flee"}): return
		await process_frame
	if not _check(_session.state.mode == "map" and not _session.players[guest_slot].pending, "combat round ended and seat resumed"): return

	if not _walk("south", 3) or not _walk("west", 6) or not _walk("north", 13): return
	if not _send("interact", 0, {"option": "z0_postern"}): return
	if not _check(_session.state.mode == "vat", "postern opens isolated Murmur"): return
	if _vat_actor == 0 and not _send("vat", 0, {"option": "resist"}): return
	while _session.players[guest_slot].online or _session.players[_seat_named("guest-b")].online:
		await process_frame
	if not _check(_vat_verified, "host did not verify Murmur"): return
	_session.leave_lobby()
	print("PASS host: cordée, Belle, shared defeat and campfire, combat round, reconnect and isolated Murmur")
	quit(0)


func _host_load() -> void:
	while not _session.players.all(func(seat: Dictionary) -> bool: return seat.online and seat.ready):
		await process_frame
	if not _check(_session.has_camp_save() and _session.load_last_campfire() == OK
			and _restored, "host loads the previous ENet session's save"): return
	while _session.players.any(func(seat: Dictionary) -> bool: return seat.slot != 0 and seat.online):
		await process_frame
	print("PASS host: loaded saved campfire for both ENet guests")
	quit(0)


func _guest_load() -> void:
	if not _restored:
		return
	var slot: int = _session.local_slot
	if not _check(slot == _rejoin_slot and _session.can_control_slot(slot)
			and _session.state.party[slot].name == _sheet(slot).name
			and not _session.can_control_slot(0), "guest retained its authenticated saved hero"): return
	_completed = true
	_session.leave_lobby()
	print("PASS ", _role, ": received loaded campfire and kept saved hero")
	quit(0)


func _guest_step() -> void:
	if _retry_join:
		_retry_join = false
		_join(_address)
		return
	if not _session.started or _session.state.is_empty() or _session.players.is_empty(): return
	var state: Dictionary = _session.state
	var slot: int = _session.local_slot
	match state.mode:
		"creation":
			if state.party[slot].is_empty() and not state.party[slot - 1].is_empty() and _sent_revision != state.revision:
				if slot == 1:
					var spoof: Dictionary = _command("create", 0, {"sheet": _sheet(1)})
					_check(_session.transport.send_to_host({"type": NetProtocol.GAMEPLAY_COMMAND, "slot": 0, "command": spoof}) == OK,
						"send forged slot to exercise host validation")
					_check(_session.transport.send_to_host({"type": NetProtocol.GAMEPLAY_COMMAND,
						"command": _command("start", slot)}) == OK, "send host-only start from guest")
				_guest_send("create", {"sheet": _sheet(slot)})
		"special":
			if slot == 1:
				_guest_send("choose", {"option": "charm" if state.context.engaged == slot else "approach"})
		"dialogue":
			if state.context.actor == slot:
				_guest_send("choose", {"option": "ask" if state.context.node == "n1" else "ration"})
		"combat":
			if _role == "guest-a" and _rejoin_slot == -1:
				_rejoin_slot = slot
				_token = _session.player_token
				_session.leave_lobby()
				_retry_join = true
				return
			if _session.can_control_slot(slot) and state.context.order[state.context.index] == slot:
				_guest_send("combat", {"option": "guard" if state.context.round == 1 else "flee"})
		"vat":
			if state.context.phase == "call" and state.context.actor == slot:
				_guest_send("vat", {"option": "resist"})
	if _vat_verified:
		if not _check(_restored and _beauty_roll and _movement, "missing movement, Belle roll or campfire checkpoint"): return
		if not _check(_role != "guest-a" or (_pending_seen and _resumed), "did not reclaim seat at next combat round"): return
		if not _check(_role != "guest-b" or _bad_code, "wrong code was not rejected"): return
		_completed = true
		_session.leave_lobby()
		print("PASS ", _role, ": cordée, Belle, shared defeat and campfire, combat round, reconnect and isolated Murmur")
		quit(0)


func _observe_state(state: Dictionary) -> void:
	if state.get("steps") == 1 and state.get("mist", {}).get("portable", [{}])[0].get("torch_lit", false):
		_movement = _check(state.positions == [[10,36], [10,37], [10,38]], "cordée positions")
		var mist: Dictionary = state.mist
		_movement = _movement and _check(mist.tick == 1 and mist.portable[0].torch_ticks == 14
			and mist.cells[32][10] == "3" and mist.cells[30][10] == "2" and mist.cells[29][10] == "0"
			and mist.sources.any(func(source: Dictionary) -> bool:
				return source.kind == "torch" and source.position == [10, 36] and source.radius == 4),
			"host and guests receive the same lit cells, penumbra, source and torch fuel")
	if state.get("mode") == "combat" and _rejoin_slot >= 0:
		if _session.players[_rejoin_slot].pending:
			_pending_seen = _check(state.context.round == 1 and not _session.can_control_slot(_rejoin_slot), "pending player must wait for next round")
		elif _pending_seen and state.context.round > 1:
			_resumed = _session.can_control_slot(_rejoin_slot)
	if state.get("mode") == "vat" and state.context.phase == "call":
		_vat_actor = state.context.actor
		_vat_revision = state.revision
		var target: bool = _vat_actor == _session.local_slot
		_vat_seen = _check(state.context.has("prompt") == target and state.context.has("options") == target,
			"Murmur options and prompt must only reach target")
	if _vat_seen and state.revision == _vat_revision + 1 and not _vat_verified:
		_vat_verified = _validate_vat()
	if state.get("mode") == "defeat":
		_check(_defeat_events == ["cutscene", "party_defeated"], "defeat events missing or out of order")
		_check(state.party[1].dead and not state.party[0].dead and not state.party[2].dead, "one death loses the whole team")


func _observe_event(event: Dictionary) -> void:
	if event.has("revision"):
		_check(event.revision == _session.state.revision, "event published with wrong snapshot revision")
		_check(not event.has("visible_to"), "transport exposed recipient metadata")
	match event.type:
		"checkpoint": _checkpoint = _session.state
		"cutscene", "party_defeated": _defeat_events.append(event.type)
		"restored":
			if _load_camp:
				_restored = _check(_session.state.mode == "map" and _session.state.positions[0] == [4, 33]
					and _session.state.revision == 1, "received restored disk checkpoint at fresh revision")
			else:
				_restored = _check(_session.state.positions == _checkpoint.get("positions")
					and _session.state.party == _checkpoint.get("party"), "restored campfire positions and party")
		"roll":
			if _session.state.mode in ["special", "defeat"] and event.label in ["approach", "charm"]:
				_beauty_roll = true
			elif _vat_seen and event.label == "charm":
				_private_roll = _check(_vat_actor == _session.local_slot, "private Murmur die leaked to witness")


func _validate_vat() -> bool:
	var target: bool = _vat_actor == _session.local_slot
	var last_roll: Dictionary = _session.state.get("last_roll", {})
	return _check(_vat_seen and _private_roll == target and ((last_roll.get("label") == "charm") == target),
		"Murmur roll checkpoint missing or leaked")


func _solo() -> void:
	if not Engine.has_singleton("Steam") and not _check(
		_session.create_lobby(NetTransport.MODE_STEAM, _role) == ERR_UNAVAILABLE, "unavailable Steam"): return
	if not _check(_session.create_lobby(NetTransport.MODE_SOLO, _role) == OK
		and _session.transport.get_connected_peer_ids().is_empty(), "solo opens no connection"): return
	if not _check(_session.set_ready(true) == OK and _session.start_game() == OK, "solo opens creation"): return
	_catalog = _session.gameplay_catalog()
	for slot: int in range(3):
		if not _send("create", slot, {"sheet": _sheet(slot)}): return
	if not _send("start", 0): return
	if not _check(_session.submit_gameplay(_command("move", 1, {"option": "north"})) == ERR_INVALID_DATA, "follower cannot move lead"): return
	if not _send("light", 0, {"option": "light_torch"}): return
	var command: Dictionary = _command("move", 0, {"option": "north"})
	if not _check(_session.submit_gameplay(command) == OK and _movement, "solo cordée"): return
	if not _check(_session.submit_gameplay(command) == ERR_INVALID_DATA, "stale revision must be rejected"): return
	var port: int = _address.to_int() if _address.is_valid_int() else 17777
	if not await _test_upnp_fallback(port): return
	if not await _test_connection_robustness(port): return
	print("PASS solo: three local sheets, cordée, stale revision, follower rejection, UPnP fallback, game/protocol version rejection and host timeout")
	quit(0)


func _test_upnp_fallback(port: int) -> bool:
	var host := NoUPnPGateway.new()
	var guest := ENetTransport.new()
	var status: Array[String] = []
	host.upnp_finished.connect(func(message: String) -> void: status.append(message))
	if not _check(host.get_upnp_status() == ENetTransport.PortMapping.Status.IDLE, "UPnP is idle before hosting"):
		return false
	var error: Error = host.create_lobby({"port": port, "public_host": "127.0.0.1", "enable_upnp": true})
	if not _check(error == OK and status.is_empty(), "ENet opens without waiting for UPnP"):
		return false
	if not _check(host.get_upnp_status() == ENetTransport.PortMapping.Status.CHECKING, "UPnP is checking"):
		host.leave_lobby()
		return false
	var invite: String = host.get_join_address()
	var deadline: int = Time.get_ticks_msec() + 3000
	while status.is_empty() and Time.get_ticks_msec() < deadline:
		await process_frame
		host.poll()
	if not _check(status.size() == 1 and "redirigez le port UDP manuellement" in status[0]
			and host.get_join_address() == invite, "UPnP failure reports manual forwarding and preserves the invite"):
		host.leave_lobby()
		return false
	if not _check(host.get_upnp_status() == ENetTransport.PortMapping.Status.UNAVAILABLE, "UPnP fallback has a structured status"):
		host.leave_lobby()
		return false
	error = guest.join_lobby(invite)
	deadline = Time.get_ticks_msec() + 3000
	while error == OK and guest.get_local_peer_id() == 0 and Time.get_ticks_msec() < deadline:
		await process_frame
		guest.poll()
		host.poll()
	var connected: bool = guest.get_local_peer_id() != 0
	guest.leave_lobby()
	host.leave_lobby()
	if not _check(host.get_upnp_status() == ENetTransport.PortMapping.Status.IDLE, "UPnP resets after leaving"):
		return false
	return _check(connected, "guest connects using the fallback invite")


func _test_connection_robustness(port: int) -> bool:
	var host := CoopSession.new()
	var guest := VersionedGuest.new()
	root.add_child(host)
	root.add_child(guest)
	var errors: Array[int] = []
	var endings: Array[int] = []
	guest.connection_failed.connect(func(error: Error) -> void: errors.append(error))
	guest.session_ended.connect(func() -> void: endings.append(guest.local_slot))
	var options: Dictionary = {"host_timeout_ms": 1600}
	var ok: bool = _check(host.create_lobby(NetTransport.MODE_ENET, "host", {"port": port, "public_host": "127.0.0.1"}) == OK,
		"open host for connection checks")
	if ok:
		var invite: String = host.transport.get_join_address()
		ok = _check(guest.join_lobby(NetTransport.MODE_ENET, invite, "guest", "", options) == OK, "send mismatched version")
		if ok:
			var deadline: int = Time.get_ticks_msec() + 3000
			while errors.is_empty() and Time.get_ticks_msec() < deadline:
				await process_frame
			ok = _check(errors == [ERR_INVALID_DATA] and guest.transport == null and guest.local_slot == -1
				and "999.0.0" in guest.connection_error_message and host._game_version() in guest.connection_error_message
				and not host.players[1].online and not host.players[2].online, "version mismatch reports both versions without admitting guest")
		if ok:
			errors.clear()
			guest.test_version = host._game_version()
			guest.legacy_protocol = true
			ok = _check(guest.join_lobby(NetTransport.MODE_ENET, invite, "guest", "", options) == OK, "send Wave 2 protocol version")
		if ok:
			var deadline: int = Time.get_ticks_msec() + 3000
			while errors.is_empty() and Time.get_ticks_msec() < deadline:
				await process_frame
			ok = _check(errors == [ERR_INVALID_DATA] and guest.transport == null and guest.local_slot == -1
				and "Protocole réseau incompatible" in guest.connection_error_message
				and not host.players[1].online and not host.players[2].online, "Wave 2 protocol rejected before admission")
		if ok:
			errors.clear()
			guest.legacy_protocol = false
			ok = _check(guest.join_lobby(NetTransport.MODE_ENET, invite, "guest", "", options) == OK, "join with matching game version")
		if ok:
			await create_timer(2.0).timeout
			ok = _check(errors.is_empty() and guest.local_slot > 0 and guest.connection_error_message.is_empty(),
				"heartbeats preserve an idle connection")
		if ok:
			host.set_process(false)
			var deadline: int = Time.get_ticks_msec() + 3000
			while errors.is_empty() and Time.get_ticks_msec() < deadline:
				await process_frame
			ok = _check(errors == [ERR_TIMEOUT] and endings == [-1] and guest.transport == null
				and "ne répond plus" in guest.connection_error_message, "silent host times out and closes with an actionable message")
	guest.free()
	host.free()
	return ok


func _join(address: String) -> void:
	_check(_session.join_lobby(NetTransport.MODE_ENET, address, _role, _token) == OK, "join ENet")


func _connected() -> void:
	_catalog = _session.gameplay_catalog()
	if _role == "host":
		_session.set_ready(true)
	elif _load_camp:
		_rejoin_slot = _session.local_slot
		_check(not _session.has_camp_save() and _session.load_last_campfire() == ERR_UNAVAILABLE,
			"guest cannot load the host's save")
		_session.set_ready(true)
	elif _rejoin_slot >= 0:
		_check(_session.local_slot == _rejoin_slot, "reconnected into wrong seat")
	else:
		_session.set_ready(true)


func _connection_failed(error: Error) -> void:
	if _role == "solo": return
	if _role == "guest-b" and not _bad_code and error == ERR_UNAUTHORIZED:
		_bad_code = true
		_retry_join = true
	elif _rejoin_slot >= 0 and error == ERR_BUSY:
		_retry_join = true
	else:
		_fail("connection error: " + error_string(error))


func _session_ended() -> void:
	if not _completed and _rejoin_slot == -1 and _role not in ["host", "solo"]:
		_fail("session ended before checkpoints")


func _sheet(slot: int) -> Dictionary:
	var sheet: Dictionary = _catalog.characters.presets[slot].duplicate(true)
	sheet.bond = (slot + 1) % 3
	return sheet


func _seat_named(name: String) -> int:
	for seat: Dictionary in _session.players:
		if seat.name == name: return seat.slot
	return -1


func _walk(option: String, count: int) -> bool:
	for step: int in range(count):
		if not _send("move", 0, {"option": option}): return false
	return true


func _command(kind: String, actor: int, fields: Dictionary = {}) -> Dictionary:
	var command: Dictionary = fields.duplicate()
	command.merge({"type": kind, "actor": actor, "revision": _session.state.revision})
	return command


func _guest_send(kind: String, fields: Dictionary) -> void:
	if _sent_revision == _session.state.revision: return
	_sent_revision = _session.state.revision
	_send(kind, _session.local_slot, fields)


func _send(kind: String, actor: int, fields: Dictionary = {}) -> bool:
	var command: Dictionary = _command(kind, actor, fields)
	var error: Error = _session.submit_gameplay(command)
	return _check(error == OK, "%s failed: %s (mode %s, positions %s)" % [
		command, error_string(error), _session.state.get("mode"), _session.state.get("positions")])


func _check(ok: bool, reason: String) -> bool:
	if not ok: _fail(reason)
	return ok


func _fail(reason: String) -> void:
	if _failed: return
	_failed = true
	printerr("FAIL ", _role, ": ", reason)
	quit(1)
