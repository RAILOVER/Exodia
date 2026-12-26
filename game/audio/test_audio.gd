extends SceneTree

const ZoneCatalog = preload("res://systems/zone_catalog.gd")

const Session = preload("res://systems/session.gd")
const Dice = preload("res://systems/dice.gd")
const LobbySession = preload("res://net/coop_session.gd")
const Transport = preload("res://net/net_transport.gd")
const NetProto = preload("res://net/net_protocol.gd")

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
	var parsed: Variant = ZoneCatalog.load_sounds("res://audio/sound_map.json")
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
	await _ambient_details_finish()
	await _lobby_audio_path()
	await _refugee_and_vat()
	await _gate_entry_and_exit()
	_spared_and_fight()
	_sentinel_combat()
	await _combat_defeat_audio()
	await _lost_beauty_trap_restore_interrupt()
	await _lost_beauty_trap()
	await _upper_city_audio()
	await _tollkeeper_outcomes()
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
	var detail_cue_ids: Dictionary = {}
	for detail_config: Dictionary in _sound_map.get("ambience_details", {}).values():
		for detail_cue: String in detail_config.get("cues", []):
			detail_cue_ids[detail_cue] = true
	for cue_id: String in cues:
		var cue: Dictionary = cues[cue_id]
		var bus := str(cue.get("bus", ""))
		_expect(AudioServer.get_bus_index(bus) >= 0, "cue bus exists: " + cue_id)
		for path: String in cue.get("files", []):
			_expect(ResourceLoader.exists(path), "resource exists: " + path)
			var stream: Resource = ResourceLoader.load(path)
			_expect(stream is AudioStream, "resource is AudioStream: " + path)
			var ogg := stream as AudioStreamOggVorbis
			if detail_cue_ids.has(cue_id):
				var has_cutoff := float(cue.get("max_seconds", 0.0)) > 0.0
				_expect((ogg != null and not ogg.loop) or has_cutoff,
					"timed ambience detail finishes or has a cutoff: " + cue_id + ": " + path)
			elif bus in ["Music", "Ambience"]:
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
	var rooms: Dictionary = ZoneCatalog.load_gameplay().rooms
	for map_id: String in rooms:
		if rooms[map_id].zone not in ["z0_gates", "z1_upper_city"]: continue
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
	var trap_sequence: Dictionary = sequences.get("lost_beauty_death", {})
	var laugh_stream: AudioStream = load("res://audio/sfx/demon/laugh_mocking.ogg")
	var laugh_at := 0.0
	for step: Dictionary in trap_sequence.get("steps", []):
		if str(step.get("cue", "")) == "laugh_mocking":
			laugh_at = maxf(laugh_at, float(step.get("at", 0.0)))
	var laugh_end := laugh_at + (laugh_stream.get_length() if laugh_stream != null else 999.0)
	_expect(float(trap_sequence.get("release_at", 0.0)) >= laugh_end - 0.05,
		"the Lost Beauty sequence releases defeat audio after the full laugh")
	var defeat_sequence: Dictionary = sequences.get("party_defeat", {})
	_expect(bool(defeat_sequence.get("stop_music", false)) and bool(defeat_sequence.get("stop_ambience", false)),
		"party defeat stops music and ambience before the bells")
	var defeat_steps: Array = defeat_sequence.get("steps", [])
	_expect(not defeat_steps.is_empty() and float(defeat_steps[0].get("at", 0.0)) >= 1.0,
		"party defeat keeps a silent beat before the first bell")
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

func _ambient_details_finish() -> void:
	_director.play_cue("detail_creak")
	var player_index := _latest_sfx_player_index()
	_expect(player_index >= 0, "timed creak ambience starts")
	await create_timer(1.2).timeout
	_expect(player_index < 0 or not _director._sfx_players[player_index].playing,
		"timed creak ambience finishes instead of looping forever")

func _lobby_audio_path() -> void:
	var presentation_root := Node.new()
	presentation_root.name = "LobbyScreen"
	root.add_child(presentation_root)
	current_scene = presentation_root
	var coop: CoopSession = LobbySession.new()
	presentation_root.add_child(coop)
	await process_frame
	_expect(_director._bound_session == coop and _director._bound_kind == "coop",
		"AudioDirector auto-binds the lobby CoopSession")
	_expect(coop.create_lobby(Transport.MODE_SOLO, "Audio test") == OK, "create the solo lobby")
	_expect(coop.set_ready(true) == OK, "ready the solo lobby")
	_expect(coop.start_game() == OK, "start the solo lobby game")
	_expect(str(_director._active_cues.get("Ambience", "")) == "amb_creation",
		"the initial lobby creation snapshot reaches the audio director")
	var catalog: Dictionary = coop.gameplay_catalog()
	for slot in range(3):
		var sheet: Dictionary = catalog.characters.presets[slot].duplicate(true)
		sheet.bond = (slot + 1) % 3
		var create_command := {"type": "create", "actor": slot, "revision": int(coop.state.revision), "sheet": sheet}
		_expect(coop.submit_gameplay(create_command) == OK, "submit lobby creation " + str(slot))
	_director.clear_played_cues()
	var start_command := {"type": "start", "actor": 0, "revision": int(coop.state.revision)}
	_expect(coop.submit_gameplay(start_command) == OK, "submit lobby party start")
	_expect(coop.state.mode == "map" and coop.state.map == "z0_outside", "the lobby party reaches the outside map")
	_expect(_director.played_cues.has("music_explore_castle"),
		"lobby start plays exploration music")
	_expect(_director.played_cues.has("amb_outside"),
		"lobby start plays the outside ambience")
	var map_snapshot: Dictionary = coop.state.duplicate(true)
	_director.clear_played_cues()
	var move_command := {"type": "move", "actor": 0, "revision": int(coop.state.revision), "option": "north"}
	_expect(coop.submit_gameplay(move_command) == OK, "submit a lobby move")
	_expect(_director.played_cues.has("step_gravel"), "lobby movement plays footsteps")
	var moved_snapshot: Dictionary = coop.state.duplicate(true)
	coop.leave_lobby()
	_expect(not _loop_players_playing(), "leaving the lobby game resets active audio")
	_director.unbind_session()
	coop.queue_free()

	var guest: CoopSession = LobbySession.new()
	presentation_root.add_child(guest)
	await process_frame
	_expect(_director._bound_session == guest and _director._bound_kind == "coop",
		"AudioDirector auto-binds a joining CoopSession")
	guest._gameplay = Session.new(false)
	guest.local_slot = 1
	_director.clear_played_cues()
	guest._receive_host_message(NetProto.STATE_SNAPSHOT, {
		"state": map_snapshot,
		"events": [{"type": "intro", "text": "test"}],
	})
	_expect(int(guest.state.get("revision", -1)) == int(map_snapshot.revision),
		"the guest applies the host snapshot")
	_expect(_director.played_cues.has("intro_sting"), "guest events reach the audio director")
	_expect(str(_director._active_cues.get("Music", "")) == "music_explore_castle",
		"the initial guest snapshot starts exploration music")
	_director.clear_played_cues()
	guest._receive_host_message(NetProto.STATE_SNAPSHOT, {"state": moved_snapshot, "events": []})
	_expect(_director.played_cues.has("step_gravel"), "guest state updates derive footsteps")
	guest.queue_free()
	await process_frame
	_expect(_director._bound_session == null and not _loop_players_playing(),
		"freeing a lobby session resets the audio binding and loops")
	current_scene = null
	presentation_root.queue_free()
	await process_frame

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
	session._save_path = ""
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
	_expect(_send(session, "interact", 0, {"option": "z0_refugee"}), "open refugee dialogue")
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
	_director.clear_played_cues()
	_expect(_send(session, "interact", 0, {"option": "z0_postern"}), "enter guardroom through postern")
	await create_timer(1.7).timeout
	_expect(_contains_in_order(_director.played_cues,
		["lock", "door_enter_castle", "door_close_heavy"]),
		"first guardroom entry plays the door sequence: " + str(_director.played_cues))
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
		_expect(_send(session, "interact", 0, {"option": "z0_vat"}), "voluntary vat entry")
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
	_expect(state.mode == "map" and state.flags.get("z0_vat_done", false), "vat exits after its visions")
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
		_send(candidate, "interact", 0, {"option": "z0_winch", "method": "technology"})
		if candidate.snapshot().flags.get("z0_gate_open", false):
			gate_session = candidate
			break
	_expect(gate_session != null, "winch opens the gate for a seeded session")
	if gate_session == null:
		return
	gate_session._state.positions[0] = [11, 1]
	gate_session._state.flags.z0_vat_called = true
	_expect(_send(gate_session, "interact", 0, {"option": "z0_gate"}), "enter through open gate")
	_expect(gate_session.snapshot().mode == "map" and gate_session.snapshot().map == "z0_guardroom",
		"open gate enters guardroom")
	gate_session._state.positions[0] = [5, 11]
	_expect(_send(gate_session, "interact", 0, {"option": "z0_exit"}), "leave guardroom")
	_expect(gate_session.snapshot().mode == "map" and gate_session.snapshot().map == "z0_outside",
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
		_expect(fight.snapshot().mode == "combat" and fight.snapshot().context.id == "z0_mantis_bride",
			"fight outcome opens the encounter")

func _sentinel_combat() -> void:
	var oil: Session = _new_session(4)
	oil._state.positions[0] = [17, 10]
	_expect(_send(oil, "interact", 0, {"option": "z0_braziers"}), "prepare brazier")
	oil._state.flags.z0_oil_barrel = true
	oil._state.positions[0] = [10, 11]
	_expect(_send(oil, "interact", 0, {"option": "z0_sentinel"}), "open Sentinel combat with oil")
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
	_walk(victory, "north", 23)
	_expect(_send(victory, "light", 0, {"option": "light_lantern"}), "light the Sentinel fixture")
	_expect(_send(victory, "light", 0, {"option": "drop_lantern"}), "free both hands for targeted attacks")
	_walk(victory, "north", 2)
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
	_expect(victory.snapshot().mode == "map" and victory.snapshot().flags.get("z0_sentinel_done", false),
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
		if candidate.snapshot().flags.get("z0_sentinel_passed", false):
			fled = true
			break
	_expect(fled, "a party flees the Sentinel encounter")

func _combat_defeat_audio() -> void:
	var session: Session = _new_session(417)
	session._state.positions[0] = [10, 11]
	_expect(_send(session, "interact", 0, {"option": "z0_sentinel"}), "open Sentinel combat for defeat audio")
	if session.snapshot().mode != "combat":
		return
	_expect(str(_director._active_cues.get("Music", "")) == "music_combat_boss",
		"combat music is active before the defeat")
	_expect(str(_director._active_cues.get("Ambience", "")) == "amb_outside",
		"exploration ambience is active before the defeat")
	_director.clear_played_cues()
	var victim := 0
	session._state.party[victim].hp = 0
	session._state.party[victim].death_failures = 2
	session._state.context.order = [1, 0, 2, 3]
	session._state.context.index = 0
	session._dice = Dice.new(_seed_for_d20(1))
	_expect(_send(session, "combat", 1, {"option": "guard"}), "advance to the fatal death save")
	_expect(session.snapshot().mode == "defeat", "the fatal death save defeats the party")
	await create_timer(0.7).timeout
	_expect(not _loop_players_playing(), "combat defeat stops music and ambience before the first bell")
	_expect(not _director.played_cues.has("defeat_bell"), "the first defeat bell waits for the silent beat")
	await create_timer(0.6).timeout
	_expect(_director.played_cues.has("defeat_bell"), "the first defeat bell plays after the silent beat")
	await create_timer(4.2).timeout
	_expect(str(_director._active_cues.get("Music", "")) == "music_defeat"
		and str(_director._active_cues.get("Ambience", "")) == "amb_defeat",
		"the defeat soundtrack starts when the bell sequence ends")

func _make_lost_beauty_trap_session() -> Session:
	for seed_value in range(1, 32):
		var candidate: Session = _new_session(seed_value)
		_walk(candidate, "north", 4)
		_walk(candidate, "west", 6)
		_expect(_send(candidate, "interact", 0, {"option": "z0_camp"}), "save Belle trap checkpoint")
		_walk(candidate, "east", 16)
		_walk(candidate, "north", 4)
		if candidate.snapshot().mode != "special":
			_expect(false, "trap route reaches Belle égarée")
			return null
		_send(candidate, "choose", 1, {"option": "approach"})
		if candidate.snapshot().context.engaged != 1:
			continue
		_send(candidate, "choose", 1, {"option": "charm"})
		if candidate.snapshot().mode == "defeat":
			return candidate
	return null

func _lost_beauty_trap_restore_interrupt() -> void:
	var trap_session: Session = _make_lost_beauty_trap_session()
	_expect(trap_session != null, "two successful Seduction rolls cause the trap for restore interruption")
	if trap_session == null:
		return
	_director.clear_played_cues()
	await create_timer(1.9).timeout
	_expect(_send(trap_session, "restore"), "restore during the Belle trap sequence")
	_expect(not _director._blocking_sequence and _director._queued_events.is_empty()
		and not _director._has_deferred_snapshot,
		"restore clears the queued defeat event and deferred defeat snapshot")
	await create_timer(7.2).timeout
	_expect(not _director.played_cues.has("blade_out")
		and not _director.played_cues.has("laugh_mocking")
		and not _director.played_cues.has("defeat_bell"),
		"an early restore cancels the pending trap and defeat cues: " + str(_director.played_cues))
	_expect(str(_director._active_cues.get("Music", "")) == "music_explore_castle"
		and str(_director._active_cues.get("Ambience", "")) == "amb_outside",
		"an early restore resumes exploration audio immediately")

func _lost_beauty_trap() -> void:
	var trap_session: Session = _make_lost_beauty_trap_session()
	_expect(trap_session != null, "two successful Seduction rolls cause the full trap")
	if trap_session == null:
		return
	_director.clear_played_cues()
	await create_timer(6.3).timeout
	_expect(not _loop_players_playing(), "the trap silence stops dedicated music and ambience loops")
	await create_timer(10.7).timeout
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
	var laugh_index: int = _director.played_cues.rfind("laugh_mocking")
	var bell_index: int = _director.played_cues.rfind("defeat_bell")
	_expect(laugh_index >= 0 and bell_index > laugh_index,
		"mocking laugh precedes the defeat bell: " + str(_director.played_cues))
	if laugh_index >= 0 and bell_index > laugh_index and _director.played_cue_times.size() == _director.played_cues.size():
		var laugh_to_bell: float = _director.played_cue_times[bell_index] - _director.played_cue_times[laugh_index]
		_expect(laugh_to_bell >= 6.4, "the defeat bell does not overlap the laugh (%.2f s)" % laugh_to_bell)
	_expect(_send(trap_session, "restore"), "restore after Belle trap")
	await create_timer(0.2).timeout
	_expect(_events.any(func(event: Dictionary) -> bool: return event.type == "restored"),
		"restore event is emitted immediately after restoration")
	_expect(str(_director._active_cues.get("Music", "")) == "music_explore_castle"
		and str(_director._active_cues.get("Ambience", "")) == "amb_outside",
		"restoring after the trap resumes exploration audio")

func _upper_city_audio() -> void:
	var session: Session = _new_session(914)
	session._place("z0_guardroom")
	session._state.positions[0] = [5, 2]
	session._state.flags.z0_vat_done = true
	_director.unbind_session()
	_director.bind_session(session)
	_director.on_state(session.snapshot())
	_director.clear_played_cues()
	_expect(_send(session, "interact", 0, {"option": "z0_upper_city_gate"}),
		"open the passage from the guardroom to the upper city")
	_expect(session.snapshot().map == "z1_upper_city", "arrive in the upper city")
	await create_timer(1.8).timeout
	_expect(_contains_in_order(_director.played_cues,
		["door_exit_castle", "climb_stairs", "climb_stairs", "climb_stairs"]),
		"the climb_upper_city transition sequence plays: " + str(_director.played_cues))
	_expect(_send(session, "move", 0, {"option": "north"}), "walk in the upper city")
	_expect(_director.played_cues.has("step_upper_city"), "upper-city footsteps play")
	var music: Array = _director.lookup("music", session.snapshot())
	var ambience: Array = _director.lookup("ambience", session.snapshot())
	_expect(bool(music[0]) and music[1] == "music_explore_city"
		and _director.played_cues.has("music_explore_city"), "upper-city exploration music is selected")
	_expect(bool(ambience[0]) and ambience[1] == "amb_upper_city"
		and _director.played_cues.has("amb_upper_city"), "upper-city ambience is selected")

	var save_directory := "user://test-audio-save-failure-%d" % OS.get_process_id()
	var save_directory_access := DirAccess.open("user://")
	var mkdir_error: int = save_directory_access.make_dir_recursive(save_directory) \
		if save_directory_access != null else ERR_CANT_OPEN
	_expect(mkdir_error == OK, "create the unwritable save target directory")
	if mkdir_error == OK:
		session._save_path = save_directory
		session._state.positions[0] = [8, 13]
		var camp_event_start := _events.size()
		_expect(_send(session, "interact", 0, {"option": "z1_camp"}), "camp at the arcades fire")
		var camp_events: Array = _events.slice(camp_event_start)
		_expect(camp_events.any(func(event: Dictionary) -> bool: return event.type == "checkpoint"),
			"camp emits checkpoint")
		_expect(camp_events.any(func(event: Dictionary) -> bool: return event.type == "save_failed"),
			"an unwritable camp save emits save_failed")
		var temporary_save := ProjectSettings.globalize_path(save_directory + ".tmp")
		if FileAccess.file_exists(save_directory + ".tmp"):
			DirAccess.remove_absolute(temporary_save)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_directory))
	session._save_path = ""
	var leader_event_start := _events.size()
	_expect(_send(session, "transfer_leader", 1), "transfer leadership to another envoy")
	_expect(_events.slice(leader_event_start).any(
		func(event: Dictionary) -> bool: return event.type == "leader_changed")
		and _director.played_cues.has("leader_changed"), "leader_changed plays its cue")

	for row: Array in [["z1_patrol", [4, 10], "z1_clockwork_patrol"], ["z1_enforcer", [16, 8], "z1_obedient_enforcer"]]:
		session._state.positions[1] = row[1]
		var combat_event_start := _events.size()
		_expect(_send(session, "interact", 1, {"option": row[0]}), "start the " + str(row[2]) + " combat")
		var state: Dictionary = session.snapshot()
		_expect(state.mode == "combat" and state.context.id == row[2],
			"combat starts with " + str(row[2]))
		if state.mode != "combat" or state.context.id != row[2]:
			break
		session._state.context.foe.hp = 1
		var actor: int = int(state.context.order[int(state.context.index)])
		session._state.party[actor].rank = "front"
		session._dice = Dice.new(_seed_for_d20(20))
		var attack_accepted := _send(session, "combat", actor, {"option": "attack", "target": "torso"})
		_expect(attack_accepted,
			"win the " + str(row[2]) + " combat through Session dispatch (turn=%d actor=%d weapon=%s rank=%s can_strike=%s)" % [
				int(state.context.order[int(state.context.index)]), actor, str(state.party[actor].weapon),
				str(state.party[actor].rank), str(session._combat.can_strike(actor))])
		_expect(session.snapshot().mode == "map", "end the " + str(row[2]) + " combat")
		var combat_events: Array = _events.slice(combat_event_start)
		_expect(combat_events.any(func(event: Dictionary) -> bool:
			return event.type == "combat_started" and event.get("id") == row[2]),
			"combat_started observed for " + str(row[2]))
		_expect(combat_events.any(func(event: Dictionary) -> bool: return event.type == "combat_ended"),
			"combat_ended observed for " + str(row[2]))
		if session.snapshot().mode != "map":
			break

	if session.snapshot().mode == "map":
		var leader := int(session.snapshot().leader)
		session._state.positions[leader] = [10, 14]
		_director.clear_played_cues()
		_expect(_send(session, "interact", leader, {"option": "z1_back_to_gates"}),
			"return from the upper city to the guardroom")
		_expect(session.snapshot().map == "z0_guardroom", "the upper-city return reaches the guardroom")
		await create_timer(1.3).timeout
		_expect(_contains_in_order(_director.played_cues,
			["climb_stairs", "climb_stairs", "door_enter_castle"]),
			"the descend_guardroom transition sequence plays: " + str(_director.played_cues))

func _tollkeeper_outcomes() -> void:
	var implant: Session = _open_tollkeeper(241)
	var implant_event_start := _events.size()
	implant._dice = Dice.new(_seed_for_d20(20))
	_expect(_send(implant, "choose", 0, {"option": "answer"})
		and implant.snapshot().context.tracks.compliance == 1, "raise Péager compliance")
	implant._dice = Dice.new(_seed_for_d20(20))
	_expect(_send(implant, "choose", 0, {"option": "submit"}), "accept the Péager implant")
	_expect(_events.slice(implant_event_start).any(
		func(event: Dictionary) -> bool: return event.type == "implant_forced"),
		"implant_forced starts the graft sequence")
	await create_timer(2.8).timeout
	_expect(_contains_in_order(_director.played_cues,
		["tollkeeper_beep", "graft_zap", "graft_cut", "injury", "graft_glass", "tollkeeper_authorized"]),
		"the graft sequence cues play in order: " + str(_director.played_cues))

	var authorized: Session = _open_tollkeeper(242)
	var authorized_event_start := _events.size()
	authorized._dice = Dice.new(_seed_for_d20(20))
	_expect(_send(authorized, "choose", 0, {"option": "forge"})
		and authorized.snapshot().context.tracks.authorization == 1
		and _director.played_cues.has("tollkeeper_authorized"),
		"the authorization track plays its cue when it increases")
	authorized._dice = Dice.new(_seed_for_d20(20))
	_expect(_send(authorized, "choose", 0, {"option": "rules"}), "present the Péager's authorization")
	_expect(_events.slice(authorized_event_start).any(
		func(event: Dictionary) -> bool: return event.type == "special_spared" and event.get("id") == "z1_tollkeeper"),
		"authorization resolves with special_spared")

	var failed: Session = _open_tollkeeper(243)
	var failure_event_start := _events.size()
	for index in range(3):
		failed._dice = Dice.new(_seed_for_d20(20))
		_expect(_send(failed, "choose", 0, {"option": "unplug"}), "advance the Péager failure track")
	_expect(failed.snapshot().mode == "special" and failed.snapshot().context.unlocked_track == "failure"
		and _director.played_cues.has("tollkeeper_failure"), "the failure track cue plays and unlocks force_door")
	_expect(_events.slice(failure_event_start).any(func(event: Dictionary) -> bool:
		return event.type == "clue" and str(event.get("text", "")).contains("La machine s’éteint")),
		"the force_door outcome emits its clue")

	var alarm: Session = _open_tollkeeper(244)
	var alarm_event_start := _events.size()
	alarm._dice = Dice.new(_seed_for_d20(1))
	_expect(_send(alarm, "choose", 0, {"option": "answer"})
		and alarm.snapshot().context.tracks.alarm == 1
		and _director.played_cues.has("tollkeeper_alarm")
		and _director.played_cues.has("tollkeeper_error"), "the alarm track plays its cues")
	alarm._dice = Dice.new(_seed_for_d20(1))
	_expect(_send(alarm, "choose", 0, {"option": "forge"}), "trigger the Péager alarm")
	var alarm_state: Dictionary = alarm.snapshot()
	_expect(alarm_state.mode == "combat" and alarm_state.context.id == "z1_tollkeeper",
		"the alarm starts tollkeeper combat")
	var boss_music: Array = _director.lookup("music", alarm_state)
	_expect(bool(boss_music[0]) and boss_music[1] == "music_combat_boss",
		"tollkeeper combat selects boss music")
	_expect(_events.slice(alarm_event_start).any(func(event: Dictionary) -> bool:
		return event.type == "combat_started" and event.get("id") == "z1_tollkeeper"),
		"combat_started observed for the tollkeeper")

func _open_tollkeeper(seed_value: int) -> Session:
	var session: Session = _new_session(seed_value)
	session._place("z1_upper_city")
	session._state.positions[0] = [10, 3]
	_director.unbind_session()
	_director.bind_session(session)
	_director.on_state(session.snapshot())
	_director.clear_played_cues()
	_expect(_send(session, "interact", 0, {"option": "z1_inner_checkpoint"}), "open the Péager encounter")
	_expect(session.snapshot().mode == "special" and session.snapshot().context.id == "z1_tollkeeper",
		"enter special:tollkeeper")
	_expect(_director.played_cues.has("tollkeeper_greet")
		and _director.played_cues.has("tollkeeper_beep"), "enter cue plays for special:tollkeeper")
	return session

func _loop_players_playing() -> bool:
	for player: AudioStreamPlayer in _director._music_players:
		if player.playing:
			return true
	for player: AudioStreamPlayer in _director._ambience_players:
		if player.playing:
			return true
	return false

func _latest_sfx_player_index() -> int:
	var best_index := -1
	var best_order := 0
	for index in range(_director._sfx_order.size()):
		if int(_director._sfx_order[index]) > best_order:
			best_order = int(_director._sfx_order[index])
			best_index = index
	return best_index

func _seed_for_d20(face: int) -> int:
	for seed_value in range(1000):
		if Dice.new(seed_value).die(20) == face:
			return seed_value
	return -1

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

func _contains_in_order(actual: Array[String], expected: Array[String]) -> bool:
	var next := 0
	for cue: String in actual:
		if cue == expected[next]:
			next += 1
			if next == expected.size():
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
		"implant_forced", "save_failed", "leader_changed",
	]
	for event_type: String in required_types:
		_expect(_events.any(func(event: Dictionary) -> bool: return event.type == event_type),
			"required event observed: " + event_type)
	_expect(_events.any(func(event: Dictionary) -> bool:
		return event.type == "roll" and event.get("label") == "oil_explosion"),
		"oil_explosion roll observed")
