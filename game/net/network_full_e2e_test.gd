extends SceneTree

const Dice = preload("res://systems/dice.gd")
const Combat = preload("res://systems/combat.gd")
const Cutscene = preload("res://systems/cutscene.gd")
const GATES = preload("res://gameplay/gates.tscn")
const ROLES := ["host", "guest-a", "guest-b"]
const DIRECTIONS := {"north": Vector2i.UP, "south": Vector2i.DOWN, "west": Vector2i.LEFT, "east": Vector2i.RIGHT}
const WAIT_MS := 12000

var _session: CoopSession
var _slot: int
var _phase: String
var _address: String
var _dir: String
var _saved_path: String
var _catalog: Dictionary
var _request_id := 0
var _reconnecting := false
var _failed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 4 or args[0] not in ROLES or args[2] not in ["campaign", "load"]:
		printerr("Usage: -- <host|guest-a|guest-b> <port|invite> <campaign|load> <log-dir>")
		quit(2)
		return
	_slot = ROLES.find(args[0])
	_address = args[1]
	_phase = args[2]
	_dir = args[3].path_join(_phase)
	_saved_path = args[3].path_join("expected-save")
	_session = CoopSession.new()
	root.add_child(_session)
	_session.connected.connect(_connected)
	_session.connection_failed.connect(func(error: Error) -> void:
		_fail("connection: %s %s" % [error_string(error), _session.connection_error_message]))
	if _slot == 0:
		if not _check(_session.create_lobby(NetTransport.MODE_ENET, ROLES[0], {
			"port": _address.to_int(), "public_host": "127.0.0.1", "seed": 374,
		}) == OK, "create lobby"):
			return
		print("JOIN_ADDRESS=", _session.transport.get_join_address())
		_catalog = _session.gameplay_catalog()
		if not await _wait_for(func() -> bool:
			return _session.players.all(func(seat: Dictionary) -> bool: return seat.online and seat.ready),
			"all three seats ready"):
			return
		var ok: bool = await _campaign() if _phase == "campaign" else await _load()
		if ok and await _request(1, {"op": "done"}) and await _request(2, {"op": "done"}):
			print("PASS host: ", _phase)
			quit(0)
	else:
		if _check(_session.join_lobby(NetTransport.MODE_ENET, _address, ROLES[_slot]) == OK, "join"):
			await _guest()


func _connected() -> void:
	if not _check(_session.local_slot == _slot, "assigned expected seat"):
		return
	if not _reconnecting and _check(_session.set_ready(true) == OK, "ready") and _slot != 0:
		_write(_dir.path_join(ROLES[_slot] + ".joined"), true)


func _hosted() -> Dictionary:
	return _session.state


func _public_state(state: Dictionary) -> Dictionary:
	var result := {}
	for key: String in ["mode", "zone", "map", "leader", "positions", "flags", "party", "context"]:
		result[key] = state.get(key)
	return result


func _mark(label: String) -> bool:
	for slot in [1, 2]:
		if not await _request(slot, {
			"op": "check", "state": _public_state(_hosted()), "revision": _hosted().revision, "label": label,
		}):
			return false
	print("ÉTAPE ", label, " — révision ", _hosted().revision)
	return true


func _rejoin(slot: int, label: String, scene_id: String = "") -> bool:
	if not _check(slot in [1, 2], "%s must exercise a guest seat" % label):
		return false
	if not await _request(slot, {"op": "leave", "revision": _hosted().revision}):
		return false
	if not await _wait_for(func() -> bool: return not _session.players[slot].online, "host detects " + label + " disconnect"):
		return false
	if not scene_id.is_empty():
		await create_timer(Cutscene.get_cutscene(scene_id).beats[0].duration).timeout
	return await _request(slot, {
		"op": "rejoin", "state": _public_state(_hosted()), "revision": _hosted().revision,
		"label": label, "scene_id": scene_id, "pending": _hosted().mode == "combat",
	})


func _guest() -> void:
	var mailbox := _dir.path_join(ROLES[_slot] + ".request")
	var reply := _dir.path_join(ROLES[_slot] + ".reply")
	var token := ""
	var seen := 0
	var sent := 0
	while not _failed:
		await process_frame
		var request: Variant = _read(mailbox)
		if not request is Dictionary or request.id <= seen:
			continue
		seen = request.id
		var op: String = request.op
		if op == "rejoin":
			_reconnecting = true
			if not _check(_session.join_lobby(NetTransport.MODE_ENET, _address, ROLES[_slot], token) == OK, "rejoin"):
				return
		if request.has("revision") and not await _wait_for(func() -> bool:
			return (_session.state.get("revision", -1) >= request.revision and _session.local_slot == _slot
				and _session.players.size() == ROLES.size()),
			"receive revision %s for %s" % [request.revision, op]):
			return
		match op:
			"command":
				if not _check(_session.state.revision == request.revision and _session.can_control_slot(_slot),
					"current revision and control for %s" % request.command):
					return
				if not _check(_session.submit_gameplay(request.command) == OK, "send %s" % request.command):
					return
				sent += 1
			"check", "rejoin":
				if not _check(_session.state.revision == request.revision and _public_state(_session.state) == request.state,
					"snapshot matches host: " + request.label):
					return
				if op == "rejoin":
					_reconnecting = false
					if not _check(_session.can_control_slot(_slot) == (not request.pending), "seat control: " + request.label):
						return
					if not request.scene_id.is_empty() and not _verify_cutscene(request.scene_id):
						return
					if request.scene_id.is_empty() and not _check(not _session.state.has("resumed_cutscene"), "no stale cutscene"):
						return
					print("ÉTAPE reprise ", request.label, " — siège ", _slot)
			"leave":
				token = _session.player_token
				_session.leave_lobby()
			"done":
				if not _check(_phase == "load" or sent > 0, "guest issued gameplay commands"):
					return
			_:
				_fail("unknown operation: " + op)
				return
		if not _write(reply, seen):
			return
		if op == "done":
			print("PASS ", ROLES[_slot], ": ", _phase, " (", sent, " commandes)")
			quit(0)
			return


func _verify_cutscene(id: String) -> bool:
	var active: Dictionary = _session.state.get("resumed_cutscene", {})
	if not _check(active.get("id") == id and _session.state.mode == "defeat", "active lethal cutscene in resumed snapshot"):
		return false
	var view := GATES.instantiate()
	view.bind_coop(_session)
	root.add_child(view)
	var resumed: bool = view._cutscene_player.visible and view._cutscene_player.current_beat_index() > 0 \
		and not is_instance_valid(view._game_over)
	view._cutscene_player.finish_now()
	var defeated: bool = is_instance_valid(view._game_over) and view._game_over.visible
	root.remove_child(view)
	view.queue_free()
	return _check(resumed and defeated, "Gates resumes the cutscene at a later beat before the defeat menu")


func _request(slot: int, request: Dictionary) -> bool:
	_request_id += 1
	request.id = _request_id
	var base := _dir.path_join(ROLES[slot])
	if not _write(base + ".request", request):
		return false
	return await _wait_for(func() -> bool: return _read(base + ".reply") == request.id,
		"%s acknowledges %s: %s" % [ROLES[slot], request.op, request.get("label", request.get("command", ""))])


func _read(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	return file.get_var() if file != null else null


func _write(path: String, value: Variant) -> bool:
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if not _check(file != null, "open " + path):
		return false
	file.store_var(value)
	file.close()
	return _check(DirAccess.rename_absolute(path + ".tmp", path) == OK, "publish " + path)


func _wait_for(predicate: Callable, label: String) -> bool:
	var deadline := Time.get_ticks_msec() + WAIT_MS
	while not _failed and not predicate.call() and Time.get_ticks_msec() < deadline:
		await process_frame
	return not _failed and _check(predicate.call(), "timeout: " + label)


func _check(ok: bool, label: String) -> bool:
	if not ok:
		_fail(label)
	return ok


func _fail(label: String) -> void:
	if _failed:
		return
	_failed = true
	var state := _session.state
	printerr("FAIL ", ROLES[_slot], ": ", label, " — ",
		[state.get("revision"), state.get("map"), state.get("mode"), state.get("positions"), state.get("context")])
	quit(1)


func _cmd(kind: String, fields: Dictionary = {}, actor: int = -1) -> bool:
	var state := _hosted()
	if actor < 0:
		actor = state.leader
	var command := fields.duplicate(true)
	command.merge({"type": kind, "actor": actor, "revision": state.revision})
	if actor == 0:
		if not _check(_session.submit_gameplay(command) == OK, "accept %s" % command):
			return false
	elif not await _request(actor, {"op": "command", "command": command, "revision": state.revision}):
		return false
	return await _wait_for(func() -> bool: return _hosted().revision == state.revision + 1,
		"host accepts %s" % command)


func _walk(direction: String, count: int = 1) -> bool:
	for i in range(count):
		if not await _cmd("move", {"option": direction}):
			return false
	return true


func _interact(id: String, actor: int = -1, method: String = "") -> bool:
	return await _cmd("interact", {"option": id, "method": method}, actor)


func _choose(option: String) -> bool:
	return await _cmd("choose", {"option": option}, _hosted().context.actor)


func _approach(id: String) -> bool:
	var state := _hosted()
	var room: Dictionary = _catalog.rooms[state.map]
	var target: Dictionary = {}
	for row: Dictionary in room.interactions:
		if row.id == id:
			target = row
			break
	if not _check(not target.is_empty(), "interaction is in room: " + id):
		return false
	var position: Array = state.positions[state.leader]
	var start := Vector2i(position[0], position[1])
	var goal := Vector2i(target.x, target.y)
	var queue: Array = [[start, []]]
	var seen := {start: true}
	while not queue.is_empty():
		var entry: Array = queue.pop_front()
		var tile: Vector2i = entry[0]
		if absi(tile.x - goal.x) + absi(tile.y - goal.y) <= int(target.get("range", 1)):
			for direction: String in entry[1]:
				if _hosted().mode != "map":
					break
				if not await _walk(direction):
					return false
			return true
		for direction: String in DIRECTIONS:
			var next: Vector2i = tile + DIRECTIONS[direction]
			if seen.has(next) or next.y < 0 or next.y >= room.tiles.size() or next.x < 0 \
					or next.x >= room.tiles[next.y].length() or room.tiles[next.y][next.x] in ["#", "="]:
				continue
			seen[next] = true
			queue.append([next, entry[1] + [direction]])
	return _check(false, "path to " + id)


func _use(id: String, actor: int = -1) -> bool:
	return await _approach(id) and await _interact(id, actor)


func _zone(id: String) -> bool:
	return _check(_hosted().zone == id, "reach " + id) and await _mark(id)


func _turn() -> bool:
	var state := _hosted()
	var context: Dictionary = state.context
	var actor: int = context.order[context.index]
	var hero: Dictionary = state.party[actor]
	for ally: Dictionary in state.party:
		if ally.slot == actor or ally.rank != hero.rank:
			continue
		if ally.hp == 0:
			return await _cmd("combat", {"option": "aid", "target": ally.slot}, actor)
		if ally.hp * 3 <= ally.hp_max and hero.items.get("bandage", 0) > 0:
			return await _cmd("combat", {"option": "heal", "target": ally.slot}, actor)
	for secondary: bool in [false, true]:
		if Combat.can_attack_with(hero, _catalog.characters.weapons, context.foe, secondary):
			return await _cmd("combat", {"option": "attack", "target": "torso", "secondary": secondary}, actor)
	if hero.rank == "back" and not context.swapped and hero.injuries.get("left_leg") != "lost" \
			and hero.injuries.get("right_leg") != "lost":
		return await _cmd("combat", {"option": "swap"}, actor)
	return await _cmd("combat", {"option": "guard"}, actor)


func _fight(reconnect: bool = false) -> bool:
	if not _check(_hosted().mode == "combat", "combat opened"):
		return false
	var resumed_slot := -1
	for i in range(160):
		var state := _hosted()
		if state.mode != "combat":
			return _check(state.mode == "map" and (not reconnect or (resumed_slot > 0
				and not _session.players[resumed_slot].pending)), "fight won and guest resumed")
		var context: Dictionary = state.context
		if reconnect and resumed_slot == -1 and context.index > 0:
			for candidate in [1, 2]:
				if candidate in context.order.slice(0, context.index) and candidate not in context.order.slice(context.index):
					resumed_slot = candidate
					break
			if resumed_slot > 0:
				if not await _rejoin(resumed_slot, "combat (siège en attente)"):
					return false
		if not await _turn():
			return false
	return _check(false, "combat turn limit")


func _campaign() -> bool:
	if not _check(_session.start_game() == OK, "enter character creation"):
		return false
	for slot in range(3):
		var sheet: Dictionary = _catalog.characters.presets[slot].duplicate(true)
		sheet.bond = (slot + 1) % 3
		if not await _cmd("create", {"sheet": sheet}, slot):
			return false
	if not await _cmd("start", {}, 0) or not await _zone("z0_gates"):
		return false
	return await _gates() and await _to_laboratory() and await _heart()


func _gates() -> bool:
	if not await _cmd("light", {"option": "light_torch"}) or not await _walk("north") \
			or not await _cmd("light", {"option": "extinguish_torch"}) or not await _walk("north", 3) \
			or not await _walk("west", 6) or not await _interact("z0_camp"):
		return false
	var camp := _public_state(_hosted())
	if not _check(_session.has_camp_save(), "initial checkpoint written") or not await _walk("east", 16) \
			or not await _walk("north", 4) or not _check(_hosted().mode == "special", "Belle encounter"):
		return false
	for attempt in range(12):
		if _hosted().mode != "special":
			break
		var context: Dictionary = _hosted().context
		if not await _choose("charm" if context.engaged == context.actor else "approach"):
			return false
	if not _check(_hosted().mode == "defeat" and _hosted().party[1].dead, "one death ends the run"):
		return false
	if not await _rejoin(2, "cinématique létale", "z0_lost_beauty_death") \
			or not await _mark("défaite commune") or not await _cmd("restore") \
			or not _check(_public_state(_hosted()) == camp, "retry restores camp state") or not await _mark("reprise au feu"):
		return false
	if not await _walk("east", 6) or not await _walk("north") or not await _interact("z0_refugee") \
			or not _check(_hosted().mode == "dialogue" and _hosted().context.actor == 2, "refugee addresses guest-b") \
			or not await _choose("ask") or not await _rejoin(2, "dialogue du réfugié") or not await _choose("ration"):
		return false
	if not await _cmd("light", {"option": "light_lantern"}) or not await _walk("north", 20) \
			or not await _fight(true) or not await _mark("Sentinelle battue, siège repris"):
		return false
	if not await _use("z0_postern") or not _check(_hosted().mode == "vat", "isolated Murmur opens"):
		return false
	var target: int = _hosted().context.actor
	if not await _cmd("vat", {"option": "resist"}, target):
		return false
	for round_index in range(2):
		if _hosted().mode != "vat" or _hosted().context.phase != "charmed":
			break
		if not await _cmd("vat", {"option": "resist"}, target):
			return false
		for slot in range(3):
			if slot != target and _hosted().mode == "vat" and not await _cmd("vat", {"option": "wait"}, slot):
				return false
	if _hosted().mode == "map" and (not await _walk("north", 6) or not await _interact("z0_vat")):
		return false
	if not _check(_hosted().mode == "vat" and _hosted().context.phase == "inside", "enter vat"):
		return false
	target = _hosted().context.actor
	for round_index in range(5):
		if not await _cmd("vat", {"option": "stay"}, target):
			return false
		for slot in range(3):
			if slot != target and _hosted().mode == "vat" and not await _cmd("vat", {"option": "wait"}, slot):
				return false
	return _check(_hosted().flags.has("z0_vat_done"), "resolve vat") and await _use("z0_upper_city_gate") \
		and await _zone("z1_upper_city")


func _to_laboratory() -> bool:
	if not await _use("z1_merchant_grafter", 1) or not _check(_hosted().mode == "shop",
		"guest-a opens the grafter's shop") or not await _rejoin(1, "boutique du greffeur") \
			or not await _cmd("shop", {"option": "close"}, 1):
		return false
	if not await _use("z1_inner_checkpoint"):
		return false
	for seed_value in range(100):
		if Dice.new(seed_value).die(20) == 20:
			_session._gameplay._dice = Dice.new(seed_value)
			break
	if not await _choose("answer") or not await _choose("submit") or not await _use("z1_inner_door") \
			or not await _zone("z2_vat_gardens"):
		return false
	if not await _walk("east", 2) or not await _interact("z2_to_z3") or not await _zone("z3_passage") \
			or not await _walk("north") or not await _interact("z3_to_z4") or not await _zone("z4_undercity") \
			or not await _walk("west", 2) or not await _interact("z4_to_z3") or not await _walk("east", 2) \
			or not await _interact("z3_to_z5") or not await _zone("z5_scientist_home"):
		return false
	if not await _use("z5_hall_to_dining") or not await _use("z5_dining_to_daughter") \
			or not await _use("z5_notebook") or not await _choose("z5_turn_page") or not await _choose("z5_keep_memory") \
			or not await _use("z5_daughter_to_dining") or not await _use("z5_dining_to_father") \
			or not await _use("z5_floorboard") or not await _use("z5_wardrobe") or not await _approach("z5_great_mirror"):
		return false
	if not _check(_hosted().mode == "special", "reflection opens"):
		return false
	for turn in range(60):
		if _hosted().mode != "special":
			break
		if not await _choose("z5_face"):
			return false
	return await _use("z5_still_mirror") and await _choose("z5_watch") and await _choose("z5_answer_truth") \
		and await _use("z5_gallery_to_father") and await _use("z5_father_to_dining") \
		and await _use("z5_dining_to_hall") and await _use("z5_to_z6") and await _zone("z6_laboratory")


func _heart() -> bool:
	if not await _walk("east", 2) or not await _interact("z6_to_z7") or not await _zone("z7_medusa_heart"):
		return false
	if not await _interact("z7_entry_camp") or not await _walk("east", 4) or not await _walk("south") \
			or not await _interact("z7_entry_cache") or not await _choose("z7_collect_cache") \
			or not await _walk("north") or not await _walk("west", 4) or not await _interact("z7_entry_camp", 0, "rest"):
		return false
	if not _write(_saved_path, _public_state(_hosted())) or not await _mark("sauvegarde Z7"):
		return false
	for slot in range(3):
		if not await _interact("z7_entry_camp", slot, "anchor"):
			return false
	if not await _walk("east", 5) or not await _interact("z7_to_conduit") \
			or not await _cmd("light", {"option": "toggle_fixed", "target": "z7_conduit_lamp"}) \
			or not await _walk("east", 3) or not await _interact("z7_wire_vessel_evt") or not await _fight():
		return false
	if not await _walk("east") or not await _walk("north", 2) or not await _interact("z7_conduit_to_archive") \
			or not await _walk("north", 2) or not await _interact("z7_vision_key_evt") \
			or not await _choose("z7_watch_key") or not await _choose("z7_hear_prayer") \
			or not await _choose("z7_understand_key") or not await _walk("south") or not await _interact("z7_archive_to_conduit"):
		return false
	if not await _walk("south", 4) or not await _walk("east", 3) or not await _interact("z7_conduit_to_antechamber") \
			or not await _walk("north") or not await _walk("east") or not await _interact("z7_vision_embrace_evt") \
			or not await _choose("z7_watch_embrace") or not await _choose("z7_hold_gaze") or not await _choose("z7_leave_vision") \
			or not await _walk("east", 2) or not await _interact("z7_whisperer_evt") \
			or not await _choose("z7_listen_echo") or not await _choose("z7_listen_echo"):
		return false
	if not await _walk("west", 3) or not await _walk("south") or not await _interact("z7_ante_to_conduit") \
			or not await _walk("west", 3) or not await _walk("north", 4) or not await _interact("z7_conduit_to_archive") \
			or not await _walk("north", 2) or not await _walk("east", 2) or not await _interact("z7_three_truths_evt") \
			or not await _choose("z7_read_testimony") or not await _choose("z7_compare_vision") or not await _choose("z7_gather_versions"):
		return false
	if not await _walk("west", 2) or not await _walk("south") or not await _interact("z7_archive_to_conduit") \
			or not await _walk("south", 4) or not await _walk("east", 3) or not await _interact("z7_conduit_to_antechamber") \
			or not await _walk("north") or not await _walk("east", 6) or not await _interact("z7_ante_to_sanctum") \
			or not await _walk("north", 2) or not await _interact("z7_s10_embrace_evt") \
			or not await _choose("z7_hear_offer") or not await _choose("z7_remain_human"):
		return false
	return _check(_hosted().flags.has("z7_ending_remain_human"), "Remain Human ending") and await _mark("fin : rester humain")


func _load() -> bool:
	return _check(_session.has_camp_save() and _session.load_last_campfire() == OK, "new host loads disk save") \
		and _check(_hosted().revision == 1 and _public_state(_hosted()) == _read(_saved_path),
			"loaded party, flags, positions and room match Z7 checkpoint") and await _mark("rechargement disque Z7")
