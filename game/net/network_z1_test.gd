extends SceneTree
## Trois joueurs en ENet, chacun avec son envoyé, des portes jusqu'à la Ville haute.

var _session: CoopSession
var _role: String
var _address: String
var _sent_revision: int = -1
var _z1_entry: Array = []
var _completed: bool
var _failed: bool
var _turns: int


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_role = args[0]
	_address = args[1]
	_session = CoopSession.new()
	root.add_child(_session)
	_session.connected.connect(func() -> void: _session.set_ready(true))
	_session.connection_failed.connect(func(error: Error) -> void: _fail(error_string(error)))
	_session.session_ended.connect(func() -> void:
		if not _completed and _role != "host": _fail("session ended early"))
	create_timer(25.0).timeout.connect(func() -> void:
		_fail("timeout in %s, mode %s" % [_session.state.get("map"), _session.state.get("mode")]))
	if _role == "host":
		if not _check(_session.create_lobby(NetTransport.MODE_ENET, _role, {
			"port": _address.to_int(), "public_host": "127.0.0.1", "seed": 39,
		}) == OK, "create lobby"): return
		print("JOIN_ADDRESS=", _session.transport.get_join_address())
		await _host()
	else:
		_check(_session.join_lobby(NetTransport.MODE_ENET, _address, _role, "") == OK, "join")
		while not _failed and not _completed:
			await process_frame
			_guest()


func _host() -> void:
	while not _session.players.all(func(seat: Dictionary) -> bool: return seat.online and seat.ready):
		await process_frame
	if not _check(_session.start_game() == OK, "open creation"): return
	if not _send("create", 0, {"sheet": _sheet(0)}): return
	while _session.state.party.any(func(hero: Dictionary) -> bool: return hero.is_empty()):
		await process_frame
	if not _send("start", 0): return
	ZoneTestBase.soften(_session._gameplay)
	if not _walk("north", 25): return
	if not _check(_session.state.mode == "combat", "meet the Sentinel"): return
	await _play_until_map()
	if not _check(_session.state.flags.has("z0_sentinel_done") and _turns > 0, "three players win the fight"): return
	if not _walk("west", 5) or not _walk("north", 10): return
	for _attempt in range(12):
		if _session.state.map == "z0_guardroom": break
		if not _send("interact", 0, {"option": "z0_postern"}): return
	await _play_until_map()
	if not _session.state.flags.has("z0_vat_done"):
		if not _walk("north", 6) or not _send("interact", 0, {"option": "z0_vat"}): return
		await _play_until_map()
	if not _walk("north", _session.state.positions[0][1] - 2): return
	if not _send("interact", 0, {"option": "z0_upper_city_gate"}): return
	if not _check(_session.state.zone == "z1_upper_city", "reach the upper city"): return
	await create_timer(0.3).timeout
	if not _walk("north", 3): return
	while _session.players.any(func(seat: Dictionary) -> bool: return seat.slot != 0 and seat.online):
		await process_frame
	print("PASS host: three players fought and walked into z1_upper_city")
	quit(0)


func _play_until_map() -> void:
	while not _failed and _session.state.mode != "map":
		if _session.state.mode == "defeat":
			_fail("the party was defeated")
			return
		_act()
		await process_frame


func _guest() -> void:
	if not _session.started or _session.state.is_empty() or _session.players.is_empty(): return
	var state: Dictionary = _session.state
	var slot: int = _session.local_slot
	if state.mode == "creation":
		if state.party[slot].is_empty() and not state.party[slot - 1].is_empty() and _sent_revision != state.revision:
			_sent_revision = state.revision
			_send("create", slot, {"sheet": _sheet(slot)})
		return
	_act()
	if state.get("zone") != "z1_upper_city": return
	if _z1_entry.is_empty():
		_z1_entry = state.positions[slot].duplicate()
	elif state.positions[slot] != _z1_entry:
		if not _check(state.party[slot].name == _sheet(slot).name and _turns > 0, "kept own hero and played"): return
		_completed = true
		_session.leave_lobby()
		print("PASS ", _role, ": followed the party into z1_upper_city")
		quit(0)


## Joue le tour du joueur local, au plus une commande par révision.
func _act() -> void:
	var state: Dictionary = _session.state
	var slot: int = _session.local_slot
	if state.revision == _sent_revision: return
	if state.mode == "combat":
		var context: Dictionary = state.context
		if context.order[context.index] != slot: return
		var option: String = "attack"
		if state.party[slot].rank == "back":
			option = "guard" if context.swapped else "swap"
		_sent_revision = state.revision
		_turns += int(_send("combat", slot, {"option": option, "target": "torso"}))
	elif state.mode == "vat":
		var context: Dictionary = state.context
		var option: String = "wait"
		if context.actor == slot:
			option = "stay" if context.phase == "inside" else "resist"
		elif context.phase == "call":
			return
		_sent_revision = state.revision
		# Une attente hors tour est simplement refusée par l'hôte.
		_session.submit_gameplay({"type": "vat", "actor": slot, "revision": state.revision, "option": option})


func _sheet(slot: int) -> Dictionary:
	var sheet: Dictionary = _session.gameplay_catalog().characters.presets[slot].duplicate(true)
	sheet.bond = (slot + 1) % 3
	return sheet


func _walk(option: String, count: int) -> bool:
	for _step in range(count):
		if not _send("move", 0, {"option": option}): return false
	return true


func _send(kind: String, actor: int, fields: Dictionary = {}) -> bool:
	var command: Dictionary = fields.duplicate()
	command.merge({"type": kind, "actor": actor, "revision": _session.state.revision})
	var error: Error = _session.submit_gameplay(command)
	return _check(error == OK, "%s failed: %s (mode %s)" % [command, error_string(error), _session.state.get("mode")])


func _check(ok: bool, reason: String) -> bool:
	if not ok: _fail(reason)
	return ok


func _fail(reason: String) -> void:
	if _failed: return
	_failed = true
	printerr("FAIL ", _role, ": ", reason)
	quit(1)
