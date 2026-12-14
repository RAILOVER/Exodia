extends SceneTree

const Session = preload("res://systems/session.gd")

var _checks := 0
var _failures := 0
var _sound_map: Dictionary = {}
var _director: Node
var _events: Array[Dictionary] = []
var _snapshots: Array[Dictionary] = []

func _initialize() -> void:
	_run.call_deferred()

func _expect(ok: bool, label: String) -> void:
	_checks += 1
	if ok:
		return
	_failures += 1
	printerr("FAIL: " + label)

func _run() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://audio/sound_map.json"))
	_expect(parsed is Dictionary, "sound map loads")
	if not (parsed is Dictionary):
		_finish()
		return
	_sound_map = parsed
	var director_script: Script = load("res://audio/audio_director.gd")
	_director = director_script.new()
	root.add_child(_director)
	await process_frame
	_static_resources()
	_volume_check()
	_emitter_coverage()
	_refugee_and_vat()
	await _gate_entry_and_exit()
	_spared_and_fight()
	_sentinel_combat()
	await _lost_beauty_trap()
	_check_observed_events()
	_director.shutdown()
	await create_timer(0.2).timeout
	_director.free()
	_director = null
	await process_frame
	_finish()

func _finish() -> void:
	print("%d assertions, %d failures — audio integration" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)

func _static_resources() -> void:
	var expected_buses := ["Master", "Music", "Ambience", "SFX", "Voice"]
	for bus: String in expected_buses:
		_expect(AudioServer.get_bus_index(bus) >= 0, "bus exists: " + bus)
	var cues: Dictionary = _sound_map.get("cues", {})
	for cue_id: String in cues:
		var cue: Dictionary = cues[cue_id]
		var bus := str(cue.get("bus", ""))
		_expect(AudioServer.get_bus_index(bus) >= 0, "cue bus exists: " + cue_id)
		for path: String in cue.get("files", []):
			_expect(ResourceLoader.exists(path), "resource exists: " + path)
			var stream: Resource = ResourceLoader.load(path)
			_expect(stream is AudioStream, "resource is AudioStream: " + path)
			if bus in ["Music", "Ambience"]:
				var ogg := stream as AudioStreamOggVorbis
				_expect(ogg != null and ogg.loop, "loop enabled for " + cue_id + ": " + path)
	for table_name: String in ["events", "tracks", "enter", "map_transitions"]:
		var table: Dictionary = _sound_map.get(table_name, {})
		for key: String in table:
			_check_action_references(table[key], table_name + ":" + key)
	for table_name: String in ["music", "ambience"]:
		var table: Dictionary = _sound_map.get(table_name, {})
		for key: String in table:
			var value: Variant = table[key]
			if value == null or value == "keep":
				continue
			_expect(cues.has(str(value)), table_name + ":" + key + " references " + str(value))
	var footsteps: Dictionary = _sound_map.get("footsteps", {})
	var gate_data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/gates.json"))
	for map_id: String in gate_data:
		_expect(footsteps.has(map_id), "footsteps configured for map " + map_id)
	for map_id: String in footsteps:
		_expect(cues.has(str(footsteps[map_id])), "footsteps cue exists for " + map_id)
	var details: Dictionary = _sound_map.get("ambience_details", {})
	for key: String in details:
		for cue_id: String in details[key].get("cues", []):
			_expect(cues.has(cue_id), "ambience detail cue exists: " + cue_id)
	var sequences: Dictionary = _sound_map.get("sequences", {})
	for sequence_id: String in sequences:
		_check_sequence_references(sequence_id)
	var expected_phases: Array[String] = [
		"lost_beauty:1_meeting",
		"lost_beauty:2_seduction",
		"lost_beauty:3_success",
		"lost_beauty:4_turn",
		"lost_beauty:5_decapitation",
		"lost_beauty:6_after",
	]
	var found_phases: Array[String] = []
	for table_name: String in ["enter", "tracks"]:
		for action: Dictionary in _sound_map.get(table_name, {}).values():
			var phase := str(action.get("phase", ""))
			if phase.begins_with("lost_beauty:"):
				found_phases.append(phase)
	for sequence: Dictionary in sequences.values():
		for step: Dictionary in sequence.get("steps", []):
			var phase := str(step.get("phase", ""))
			if phase.begins_with("lost_beauty:"):
				found_phases.append(phase)
	_expect(found_phases == expected_phases, "static Lost Beauty phases are exactly ordered")
	var damage_action: Dictionary = _director.resolve_event({"type": "damage_roll", "actor": -1.0})
	_expect(damage_action == _sound_map.events.damage_roll.cases["-1"],
		"integral float event fields normalize to integer strings")

func _volume_check() -> void:
	_director.set_bus_volume("Music", 0.5, false)
	_expect(is_equal_approx(_director.get_bus_volume("Music"), 0.5),
		"linear bus volume round-trips")
	var music_bus := AudioServer.get_bus_index("Music")
	_expect(is_equal_approx(AudioServer.get_bus_volume_db(music_bus), linear_to_db(0.5)),
		"linear bus volume converts to AudioServer dB")

func _check_action_references(value: Variant, label: String) -> void:
	if not (value is Dictionary):
		return
	var action: Dictionary = value
	var cues: Dictionary = _sound_map.get("cues", {})
	if action.has("cue"):
		_expect(cues.has(str(action.cue)), label + " cue exists: " + str(action.cue))
	if action.has("cues"):
		for cue_id: String in action.cues:
			_expect(cues.has(cue_id), label + " cue exists: " + cue_id)
	if action.has("sequence"):
		_check_sequence_references(str(action.sequence))
	for case_name: String in action.get("cases", {}):
		_check_action_references(action.cases[case_name], label + " case " + case_name)
	if action.has("default"):
		_check_action_references(action.default, label + " default")

func _check_sequence_references(sequence_id: String) -> void:
	var sequences: Dictionary = _sound_map.get("sequences", {})
	_expect(sequences.has(sequence_id), "sequence exists: " + sequence_id)
	if not sequences.has(sequence_id):
		return
	var cues: Dictionary = _sound_map.get("cues", {})
	for step: Dictionary in sequences[sequence_id].get("steps", []):
		if step.has("cue"):
			_expect(cues.has(str(step.cue)), sequence_id + " cue exists: " + str(step.cue))
		for cue_id: String in step.get("cues", []):
			_expect(cues.has(cue_id), sequence_id + " cue exists: " + cue_id)

func _emitter_coverage() -> void:
	var systems := DirAccess.open("res://systems")
	var regex := RegEx.new()
	_expect(regex.compile("_emit\\(\"([a-z_]+)\"") == OK, "emitter regex compiles")
	var events: Dictionary = _sound_map.get("events", {})
	for filename: String in systems.get_files():
		if not filename.ends_with(".gd") or filename.begins_with("test_"):
			continue
		var source := FileAccess.get_file_as_string("res://systems/" + filename)
		for result: RegExMatch in regex.search_all(source):
			var event_type := result.get_string(1)
			_expect(events.has(event_type), filename + " emitter has audio rule: " + event_type)

func _attach_session(session: Session) -> void:
	session.event_emitted.connect(_capture_event)
	session.state_changed.connect(_capture_snapshot)
	_director.bind_session(session)

func _capture_event(event: Dictionary) -> void:
	_events.append(event.duplicate(true))

func _capture_snapshot(snapshot: Dictionary) -> void:
	_snapshots.append(snapshot.duplicate(true))
	var music: Array = _director.lookup("music", snapshot)
	var ambience: Array = _director.lookup("ambience", snapshot)
	_expect(music.size() == 2 and bool(music[0]), "music lookup found for " + _director.state_key(snapshot))
	_expect(ambience.size() == 2 and bool(ambience[0]), "ambience lookup found for " + _director.state_key(snapshot))

func _new_session(seed_value: int, presets: Array[int] = [0, 1, 2]) -> Session:
	var session: Session = Session.new(true, seed_value)
	_attach_session(session)
	var catalog: Dictionary = session.catalog()
	for slot in range(3):
		var sheet: Dictionary = catalog.characters.presets[presets[slot]].duplicate(true)
		sheet.bond = (slot + 1) % 3
		_expect(_send(session, "create", slot, {"sheet": sheet}), "create preset " + str(slot))
	_expect(_send(session, "start"), "start assembled party")
	return session

func _send(session: Session, type: String, actor: int = 0, fields: Dictionary = {}) -> bool:
	var command: Dictionary = fields.duplicate(true)
	command.merge({"type": type, "actor": actor, "revision": session.snapshot().revision})
	return session.dispatch(JSON.parse_string(JSON.stringify(command)))

func _walk(session: Session, direction: String, count: int) -> void:
	for step in range(count):
		if not _send(session, "move", 0, {"option": direction}):
			_expect(false, "walk " + direction + " at step " + str(step))
			return

func _refugee_and_vat() -> void:
	var session: Session = _new_session(374)
	_walk(session, "north", 5)
	_expect(_send(session, "interact", 0, {"option": "refugee"}), "open refugee dialogue")
	var state: Dictionary = session.snapshot()
	var addressed := int(state.context.actor)
	var witness := (addressed + 1) % 3
	_expect(_send(session, "gesture", witness, {"option": "advice", "choice": "ask"}),
		"witness makes a dialogue gesture")
	_expect(_send(session, "choose", addressed, {"option": "ask"}), "ask refugee")
	_expect(_send(session, "choose", addressed, {"option": "ration"}), "share refugee ration")
	_walk(session, "north", 17)
	_walk(session, "west", 6)
	_walk(session, "north", 13)
	_expect(_send(session, "interact", 0, {"option": "postern"}), "enter guardroom through postern")
	state = session.snapshot()
	_expect(state.mode == "vat", "guardroom transfer opens vat call")
	if state.mode != "vat":
		return
	_expect(_events.any(func(event: Dictionary) -> bool:
		return event.type == "vat_phase" and event.get("phase") == "call"),
		"vat call phase is emitted")
	var target := int(state.context.actor)
	_expect(_send(session, "vat", target, {"option": "resist"}), "resist vat call")
	for round_index in range(2):
		state = session.snapshot()
		if state.mode != "vat" or state.context.phase != "charmed":
			break
		_send(session, "vat", target, {"option": "resist"})
		for slot in range(3):
			if slot != target and session.snapshot().mode == "vat":
				_send(session, "vat", slot, {"option": "wait"})
	if session.snapshot().mode == "map":
		_walk(session, "north", 5)
		_expect(_send(session, "interact", 0, {"option": "vat"}), "voluntary vat entry")
	state = session.snapshot()
	_expect(state.mode == "vat" and state.context.phase == "inside", "vat reaches inside phase")
	if state.mode != "vat" or state.context.phase != "inside":
		return
	var inside := int(state.context.actor)
	session._state.party[inside].humanism = 80
	session._state.party[inside].tier = "whole"
	for round_index in range(5):
		state = session.snapshot()
		if state.mode != "vat" or state.context.phase != "inside":
			break
		_expect(_send(session, "vat", inside, {"option": "stay"}), "stay through vat vision")
		for slot in range(3):
			if slot != inside and session.snapshot().mode == "vat":
				_send(session, "vat", slot, {"option": "wait"})
	state = session.snapshot()
	_expect(state.mode == "map" and state.flags.get("vat_done", false), "vat exits after its visions")
	_expect(_events.any(func(event: Dictionary) -> bool:
		return event.type == "vat_phase" and event.get("phase") == "charmed"),
		"vat charmed phase is emitted")
	_expect(_events.any(func(event: Dictionary) -> bool:
		return event.type == "vat_phase" and event.get("phase") == "inside"),
		"vat inside phase is emitted")
	_expect(_events.any(func(event: Dictionary) -> bool: return event.type == "vat_round"),
		"vat rounds are emitted")
	_expect(_events.any(func(event: Dictionary) -> bool: return event.type == "vat_vision"),
		"vat visions are emitted")
	_expect(_events.any(func(event: Dictionary) -> bool: return event.type == "vat_exited"),
		"vat exit is emitted")
	_expect(_events.any(func(event: Dictionary) -> bool: return event.type == "humanism_tier"),
		"vat drain changes humanism tier")
	if state.mode == "map":
		_expect(_send(session, "summary"), "open post-vat summary")

func _gate_entry_and_exit() -> void:
	var gate_session: Session
	for seed_value in range(1, 65):
		var candidate: Session = _new_session(seed_value)
		candidate._state.positions[0] = [19, 2]
		_send(candidate, "interact", 0, {"option": "winch", "method": "technology"})
		if candidate.snapshot().flags.get("gate_open", false):
			gate_session = candidate
			break
	_expect(gate_session != null, "winch opens the gate for a seeded session")
	if gate_session == null:
		return
	gate_session._state.positions[0] = [11, 1]
	gate_session._state.flags.vat_called = true
	_expect(_send(gate_session, "interact", 0, {"option": "gate"}), "enter through open gate")
	_expect(gate_session.snapshot().mode == "map" and gate_session.snapshot().map == "guardroom",
		"open gate enters guardroom")
	gate_session._state.positions[0] = [5, 11]
	_expect(_send(gate_session, "interact", 0, {"option": "exit"}), "leave guardroom")
	_expect(gate_session.snapshot().mode == "map" and gate_session.snapshot().map == "outside",
		"guardroom exit returns outside")

func _spared_and_fight() -> void:
	var spared: Session = _new_session(4)
	_walk(spared, "east", 10)
	_walk(spared, "north", 8)
	_expect(spared.snapshot().mode == "special", "spared path reaches Belle égarée")
	if spared.snapshot().mode == "special":
		_expect(_send(spared, "choose", 0, {"option": "offer"}), "offer Belle a ration")
		_expect(_send(spared, "choose", 2, {"option": "offer"}), "offer a second ration")
		_expect(spared.snapshot().mode == "map", "Belle is spared")
	var fight: Session = _new_session(8)
	_walk(fight, "east", 10)
	_walk(fight, "north", 8)
	_expect(fight.snapshot().mode == "special", "fight path reaches Belle égarée")
	if fight.snapshot().mode == "special":
		_expect(_send(fight, "choose", int(fight.snapshot().context.actor), {"option": "fight"}),
			"choose to fight Belle")
		_expect(fight.snapshot().mode == "combat" and fight.snapshot().context.id == "mantis_bride",
			"fight outcome opens the encounter")

func _sentinel_combat() -> void:
	var oil: Session = _new_session(4)
	oil._state.positions[0] = [17, 10]
	_expect(_send(oil, "interact", 0, {"option": "braziers"}), "prepare brazier")
	oil._state.flags.oil_barrel = true
	oil._state.positions[0] = [10, 11]
	_expect(_send(oil, "interact", 0, {"option": "sentinel"}), "open Sentinel combat with oil")
	var oil_roll_seen := _events.any(func(event: Dictionary) -> bool:
		return event.type == "roll" and event.get("label") == "oil_explosion")
	_expect(oil_roll_seen, "Sentinel oil explosion roll is emitted")
	if oil.snapshot().mode == "combat":
		var context: Dictionary = oil._state.context
		var enemy_index: int = context.order.find(3)
		if enemy_index >= 0:
			context.index = (enemy_index - 1 + context.order.size()) % context.order.size()
			context.round = 2
			context.last_cut = -2
			context.announcement.clear()
			context.foe.rank = "front"
			var actor := int(context.order[context.index])
			_send(oil, "combat", actor, {"option": "guard"})
	var telegraph_seen := _events.any(func(event: Dictionary) -> bool: return event.type == "telegraph")
	_expect(telegraph_seen, "Sentinel announces a telegraphed attack")

	var victory: Session = _new_session(39)
	_walk(victory, "north", 25)
	for step in range(30):
		var state: Dictionary = victory.snapshot()
		if state.mode != "combat":
			break
		var actor := int(state.context.order[state.context.index])
		var hero: Dictionary = state.party[actor]
		if state.context.foe.zones.right_arm > 0:
			if hero.rank == "back":
				_send(victory, "combat", actor, {"option": "swap"})
			if _send(victory, "combat", actor, {"option": "attack", "target": "right_arm"}):
				continue
		if _send(victory, "combat", actor, {"option": "ignite"}):
			continue
		if _send(victory, "combat", actor, {"option": "oil"}):
			continue
		if _send(victory, "combat", actor, {"option": "attack", "target": "torso"}):
			continue
		_send(victory, "combat", actor, {"option": "guard"})
	_expect(victory.snapshot().mode == "map" and victory.snapshot().flags.get("sentinel_done", false),
		"Sentinel can be defeated")
	_expect(_events.any(func(event: Dictionary) -> bool: return event.type == "zone_broken"),
		"Sentinel combat breaks a body zone")

	var fled := false
	for seed_value in range(1, 33):
		var candidate: Session = _new_session(seed_value)
		_walk(candidate, "north", 25)
		for step in range(12):
			var state: Dictionary = candidate.snapshot()
			if state.mode != "combat":
				break
			var actor := int(state.context.order[state.context.index])
			_send(candidate, "combat", actor, {"option": "flee"})
		if candidate.snapshot().flags.get("sentinel_passed", false):
			fled = true
			break
	_expect(fled, "a party flees the Sentinel encounter")

func _lost_beauty_trap() -> void:
	var trap_session: Session
	for seed_value in range(1, 32):
		var candidate: Session = _new_session(seed_value)
		_walk(candidate, "north", 4)
		_walk(candidate, "west", 6)
		_expect(_send(candidate, "interact", 0, {"option": "camp"}), "save Belle trap checkpoint")
		_walk(candidate, "east", 16)
		_walk(candidate, "north", 4)
		if candidate.snapshot().mode != "special":
			_expect(false, "trap route reaches Belle égarée")
			return
		_send(candidate, "choose", 1, {"option": "approach"})
		if candidate.snapshot().context.engaged != 1:
			continue
		_send(candidate, "choose", 1, {"option": "charm"})
		if candidate.snapshot().mode == "defeat":
			trap_session = candidate
			break
	_expect(trap_session != null, "two successful Seduction rolls cause the trap")
	if trap_session == null:
		return
	await create_timer(10.0).timeout
	var expected_phases: Array[String] = [
		"lost_beauty:1_meeting",
		"lost_beauty:2_seduction",
		"lost_beauty:3_success",
		"lost_beauty:4_turn",
		"lost_beauty:5_decapitation",
		"lost_beauty:6_after",
	]
	_expect(_contains_subsequence(_director.phases_played, expected_phases),
		"all six Lost Beauty phases play in order: " + str(_director.phases_played))
	var laugh_index: int = _director.played_cues.find("laugh_mocking")
	var bell_index: int = _director.played_cues.find("defeat_bell")
	_expect(laugh_index >= 0 and bell_index > laugh_index,
		"mocking laugh precedes the defeat bell: " + str(_director.played_cues))
	_expect(_send(trap_session, "restore"), "restore after Belle trap")
	await create_timer(5.0).timeout
	_expect(_events.any(func(event: Dictionary) -> bool: return event.type == "restored"),
		"restore event is emitted after the sequence")

func _contains_subsequence(actual: Array[String], expected: Array[String]) -> bool:
	for start in range(actual.size() - expected.size() + 1):
		var matches := true
		for offset in range(expected.size()):
			if actual[start + offset] != expected[offset]:
				matches = false
				break
		if matches:
			return true
	return false

func _check_observed_events() -> void:
	for event: Dictionary in _events:
		var action: Dictionary = _director.resolve_event(event)
		_expect(not action.is_empty(), "event resolves: " + str(event.get("type", "")))
		_check_action_references(action, "event:" + str(event.get("type", "")))
	var required_types: Array[String] = [
		"intro", "clue", "checkpoint", "gate_open", "addressed", "line", "roll",
		"damage_roll", "combat_started", "combat_ended", "telegraph", "cutscene",
		"party_defeated", "restored", "vat_phase", "vat_round", "vat_vision",
		"vat_exited", "humanism_tier", "gesture",
		"zone_broken", "combat_fled", "special_spared",
	]
	for event_type: String in required_types:
		_expect(_events.any(func(event: Dictionary) -> bool: return event.type == event_type),
			"required event observed: " + event_type)
	_expect(_events.any(func(event: Dictionary) -> bool:
		return event.type == "roll" and event.get("label") == "oil_explosion"),
		"oil_explosion roll observed")
