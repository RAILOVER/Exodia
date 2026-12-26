extends Node

## Direct Session instances bind explicitly.
## Lobby CoopSession nodes are detected in the scene tree and filtered through the same event/state interface.

const MAP_PATH := "res://audio/sound_map.json"
const SETTINGS_PATH := "user://audio_settings.cfg"

var played_cues: Array[String] = []
var played_cue_times: Array[float] = []
var phases_played: Array[String] = []

var _sound_map: Dictionary = {}
var _settings := ConfigFile.new()
var _rng := RandomNumberGenerator.new()
var _bound_session: Object
var _bound_kind := ""
var _previous_snapshot: Dictionary = {}
var _has_previous_snapshot := false
var _music_players: Array[AudioStreamPlayer] = []
var _ambience_players: Array[AudioStreamPlayer] = []
var _sfx_players: Array[AudioStreamPlayer] = []
var _active_indices := {"Music": -1, "Ambience": -1}
var _active_cues := {"Music": "", "Ambience": ""}
var _loop_tweens: Dictionary = {}
var _last_picks: Dictionary = {}
var _sfx_order: Array[int] = []
var _sfx_generation: Array[int] = []
var _sfx_counter := 0
var _detail_timer: Timer
var _detail_state_key := ""
var _detail_config: Dictionary = {}
var _blocking_sequence := false
var _sequence_generation := 0
var _queued_events: Array[Dictionary] = []
var _deferred_snapshot: Dictionary = {}
var _has_deferred_snapshot := false
var _skip_next_state_derivation := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	var file := FileAccess.open(MAP_PATH, FileAccess.READ)
	if file == null:
		push_error("AudioDirector could not open " + MAP_PATH)
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not (parsed is Dictionary):
		push_error("AudioDirector found invalid JSON in " + MAP_PATH)
		return
	_sound_map = parsed
	_ensure_buses()
	_apply_default_volumes()
	if _settings.load(SETTINGS_PATH) == OK:
		for bus: String in _settings.get_section_keys("volumes"):
			var saved: Variant = _settings.get_value("volumes", bus)
			if saved is float or saved is int:
				set_bus_volume(bus, float(saved), false)
	_create_players()
	call_deferred("_scan_for_coop_sessions")
	if not get_tree().node_added.is_connected(_on_tree_node_added):
		get_tree().node_added.connect(_on_tree_node_added)

func _exit_tree() -> void:
	if get_tree() != null and get_tree().node_added.is_connected(_on_tree_node_added):
		get_tree().node_added.disconnect(_on_tree_node_added)
	shutdown()

func shutdown() -> void:
	unbind_session()
	for tween_value: Variant in _loop_tweens.values():
		if tween_value is Tween and tween_value.is_running():
			tween_value.kill()
	_loop_tweens.clear()
	for player: AudioStreamPlayer in _music_players:
		player.stop()
		player.stream = null
	for player: AudioStreamPlayer in _ambience_players:
		player.stop()
		player.stream = null
	for index in range(_sfx_players.size()):
		_sfx_generation[index] += 1
		_sfx_players[index].stop()
		_sfx_players[index].stream = null

func _ensure_buses() -> void:
	if AudioServer.get_bus_index("Master") < 0:
		AudioServer.add_bus(0)
		AudioServer.set_bus_name(0, "Master")
		AudioServer.set_bus_send(0, "Master")
	var bus_names: Array = ["Master"]
	for bus: Variant in _sound_map.get("buses", []):
		if not bus_names.has(str(bus)):
			bus_names.append(str(bus))
	for bus_name: String in bus_names:
		if AudioServer.get_bus_index(bus_name) >= 0:
			continue
		AudioServer.add_bus()
		var index := AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, bus_name)
		AudioServer.set_bus_send(index, "Master")

func _apply_default_volumes() -> void:
	var defaults: Dictionary = _sound_map.get("default_volume_db", {})
	for bus: String in defaults:
		var index := AudioServer.get_bus_index(bus)
		if index >= 0:
			AudioServer.set_bus_volume_db(index, float(defaults[bus]))
			AudioServer.set_bus_mute(index, false)

func _create_players() -> void:
	for index in range(2):
		var music_player := AudioStreamPlayer.new()
		music_player.name = "Music%d" % index
		music_player.bus = "Music"
		add_child(music_player)
		_music_players.append(music_player)
		var ambience_player := AudioStreamPlayer.new()
		ambience_player.name = "Ambience%d" % index
		ambience_player.bus = "Ambience"
		add_child(ambience_player)
		_ambience_players.append(ambience_player)
	for index in range(16):
		var player := AudioStreamPlayer.new()
		player.name = "SFX%d" % index
		player.bus = "SFX"
		add_child(player)
		_sfx_players.append(player)
		_sfx_order.append(0)
		_sfx_generation.append(0)
	_detail_timer = Timer.new()
	_detail_timer.one_shot = true
	_detail_timer.timeout.connect(_on_detail_timeout)
	add_child(_detail_timer)

func bind_session(session: Object) -> void:
	if _bound_session == session and _bound_kind == "direct":
		return
	unbind_session()
	_bound_session = session
	_bound_kind = "direct"
	if _bound_session.has_signal("event_emitted"):
		_bound_session.connect("event_emitted", Callable(self, "on_event"))
	if _bound_session.has_signal("state_changed"):
		_bound_session.connect("state_changed", Callable(self, "on_state"))
	if _bound_session.has_method("snapshot"):
		var current: Variant = _bound_session.call("snapshot")
		if current is Dictionary and not current.is_empty():
			on_state(current)

func bind_coop_session(session: Object) -> void:
	if _bound_session == session and _bound_kind == "coop":
		return
	if not _is_coop_session(session):
		return
	unbind_session()
	_bound_session = session
	_bound_kind = "coop"
	_bound_session.connect("event_received", Callable(self, "on_event"))
	_bound_session.connect("state_updated", Callable(self, "on_state"))
	_bound_session.connect("session_ended", Callable(self, "_on_coop_session_ended"))
	_bound_session.connect("game_started", Callable(self, "_on_coop_game_started"))
	if _bound_session is Node:
		(_bound_session as Node).connect("tree_exiting", Callable(self, "_on_coop_tree_exiting"))
	var current: Variant = _bound_session.get("state")
	if current is Dictionary and not current.is_empty():
		on_state(current)

func unbind_session() -> void:
	if _bound_session != null and is_instance_valid(_bound_session):
		var event_callable := Callable(self, "on_event")
		var state_callable := Callable(self, "on_state")
		if _bound_kind == "direct":
			if _bound_session.is_connected("event_emitted", event_callable):
				_bound_session.disconnect("event_emitted", event_callable)
			if _bound_session.is_connected("state_changed", state_callable):
				_bound_session.disconnect("state_changed", state_callable)
		elif _bound_kind == "coop":
			if _bound_session.is_connected("event_received", event_callable):
				_bound_session.disconnect("event_received", event_callable)
			if _bound_session.is_connected("state_updated", state_callable):
				_bound_session.disconnect("state_updated", state_callable)
			var ended_callable := Callable(self, "_on_coop_session_ended")
			var started_callable := Callable(self, "_on_coop_game_started")
			if _bound_session.is_connected("session_ended", ended_callable):
				_bound_session.disconnect("session_ended", ended_callable)
			if _bound_session.is_connected("game_started", started_callable):
				_bound_session.disconnect("game_started", started_callable)
			if _bound_session is Node:
				var exiting_callable := Callable(self, "_on_coop_tree_exiting")
				if (_bound_session as Node).is_connected("tree_exiting", exiting_callable):
					(_bound_session as Node).disconnect("tree_exiting", exiting_callable)
	_bound_session = null
	_bound_kind = ""
	_reset_audio_state()

func _reset_audio_state() -> void:
	_sequence_generation += 1
	_blocking_sequence = false
	_previous_snapshot.clear()
	_has_previous_snapshot = false
	_queued_events.clear()
	_deferred_snapshot.clear()
	_has_deferred_snapshot = false
	_skip_next_state_derivation = false
	if _detail_timer != null:
		_detail_timer.stop()
	_detail_state_key = ""
	_detail_config.clear()
	_stop_all_audio()

func _scan_for_coop_sessions() -> void:
	if not is_inside_tree():
		return
	_scan_for_coop_session(get_tree().root)

func _scan_for_coop_session(node: Node) -> void:
	if _is_coop_session(node):
		if _is_presentation_session(node):
			bind_coop_session(node)
		return
	for child: Node in node.get_children():
		_scan_for_coop_session(child)

func _on_tree_node_added(node: Node) -> void:
	if not _is_coop_session(node):
		return
	if _is_presentation_session(node):
		bind_coop_session(node)
	else:
		call_deferred("_bind_deferred_coop_session", node.get_instance_id())

func _bind_deferred_coop_session(instance_id: int) -> void:
	var node: Object = instance_from_id(instance_id)
	if is_instance_valid(node) and _is_coop_session(node) and _is_presentation_session(node):
		bind_coop_session(node)

func _is_presentation_session(node: Object) -> bool:
	if not is_inside_tree() or not (node is Node):
		return false
	var scene: Node = get_tree().current_scene
	return scene != null and (scene == node or scene.is_ancestor_of(node as Node))

func _is_coop_session(node: Object) -> bool:
	return (
		node != null
		and node.has_signal("event_received")
		and node.has_signal("state_updated")
		and node.has_signal("session_ended")
		and node.has_signal("game_started")
		and node.has_method("submit_gameplay")
		and node.has_method("gameplay_catalog")
	)

func _on_coop_tree_exiting() -> void:
	if _bound_kind == "coop":
		unbind_session()

func _on_coop_session_ended() -> void:
	_reset_audio_state()

func _on_coop_game_started() -> void:
	if _bound_session == null or not is_instance_valid(_bound_session):
		return
	var current: Variant = _bound_session.get("state")
	if current is Dictionary and not current.is_empty():
		on_state(current)

func resolve_event(event: Dictionary) -> Dictionary:
	var events: Dictionary = _sound_map.get("events", {})
	var rule: Variant = events.get(str(event.get("type", "")), {})
	if not (rule is Dictionary):
		return {}
	var action: Variant = rule
	if rule.has("field"):
		var field_name := str(rule.get("field", ""))
		var value := _field_string(event.get(field_name, ""))
		var cases: Dictionary = rule.get("cases", {})
		action = cases.get(value, rule.get("default", {}))
	if action is Dictionary:
		return action.duplicate(true)
	return {}

func state_key(snapshot: Dictionary) -> String:
	var mode := str(snapshot.get("mode", ""))
	var context: Dictionary = snapshot.get("context", {})
	if mode == "map":
		return "map:" + str(snapshot.get("map", ""))
	if mode == "vat" and context.has("phase"):
		return "vat:" + str(context.get("phase", ""))
	if context.has("id"):
		return mode + ":" + _field_string(context.get("id"))
	return mode

func lookup(table_name: String, snapshot: Dictionary) -> Array:
	var table: Dictionary = _sound_map.get(table_name, {})
	var full_key := state_key(snapshot)
	if table.has(full_key):
		return [true, table[full_key]]
	var mode := str(snapshot.get("mode", ""))
	if table.has(mode):
		return [true, table[mode]]
	return [false, null]

func set_bus_volume(bus: String, linear: float, save: bool = true) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index < 0:
		return
	var level := clampf(linear, 0.0, 1.0)
	AudioServer.set_bus_volume_db(index, linear_to_db(level) if level > 0.0 else -80.0)
	AudioServer.set_bus_mute(index, level == 0.0)
	if save:
		_settings.set_value("volumes", bus, level)
		var error := _settings.save(SETTINGS_PATH)
		if error != OK:
			push_error("AudioDirector could not save " + SETTINGS_PATH)

func get_bus_volume(bus: String) -> float:
	var index := AudioServer.get_bus_index(bus)
	if index < 0 or AudioServer.is_bus_mute(index):
		return 0.0
	return clampf(db_to_linear(AudioServer.get_bus_volume_db(index)), 0.0, 1.0)

func on_event(event: Dictionary) -> void:
	if str(event.get("type", "")) == "restored":
		_interrupt_for_restore()
		_execute_action(resolve_event(event))
		return
	if _blocking_sequence:
		_queued_events.append(event.duplicate(true))
		return
	_execute_action(resolve_event(event))

func _interrupt_for_restore() -> void:
	_sequence_generation += 1
	_blocking_sequence = false
	_queued_events.clear()
	_deferred_snapshot.clear()
	_has_deferred_snapshot = false
	_skip_next_state_derivation = true
	_stop_all_sfx()

func on_state(snapshot: Dictionary) -> void:
	if snapshot.is_empty():
		return
	if _blocking_sequence:
		_deferred_snapshot = snapshot.duplicate(true)
		_has_deferred_snapshot = true
		return
	_apply_state(snapshot)

func _apply_state(snapshot: Dictionary) -> void:
	var derive_one_shots := _has_previous_snapshot and not _skip_next_state_derivation
	_skip_next_state_derivation = false
	if derive_one_shots:
		_derive_one_shots(_previous_snapshot, snapshot)
	_apply_loop_state("Music", "music", snapshot)
	_apply_loop_state("Ambience", "ambience", snapshot)
	_update_detail_timer(snapshot)
	_previous_snapshot = snapshot.duplicate(true)
	_has_previous_snapshot = true

func _derive_one_shots(previous: Dictionary, current: Dictionary) -> void:
	var previous_mode := str(previous.get("mode", ""))
	var current_mode := str(current.get("mode", ""))
	var previous_map := str(previous.get("map", ""))
	var current_map := str(current.get("map", ""))
	if not previous_map.is_empty() and not current_map.is_empty() and previous_map != current_map:
		var transitions: Dictionary = _sound_map.get("map_transitions", {})
		var action: Variant = transitions.get(previous_map + ">" + current_map, {})
		if action is Dictionary:
			_execute_action(action)
	elif previous_mode == "map" and current_mode == "map" and previous_map == current_map:
		_play_footstep_if_moved(previous, current, current_map)
	var previous_key := state_key(previous)
	var current_key := state_key(current)
	if previous_key != current_key:
		var enter_table: Dictionary = _sound_map.get("enter", {})
		var enter_action: Variant
		if enter_table.has(current_key):
			enter_action = enter_table[current_key]
		elif previous_mode != current_mode and enter_table.has(current_mode):
			enter_action = enter_table[current_mode]
		else:
			enter_action = {}
		if enter_action is Dictionary:
			_execute_action(enter_action)
	if previous_mode == "special" and current_mode == "special":
		var old_context: Dictionary = previous.get("context", {})
		var new_context: Dictionary = current.get("context", {})
		if str(old_context.get("id", "")) == str(new_context.get("id", "")):
			_play_increased_tracks(old_context, new_context)

func _play_footstep_if_moved(previous: Dictionary, current: Dictionary, map_id: String) -> void:
	var old_positions: Array = previous.get("positions", [])
	var new_positions: Array = current.get("positions", [])
	var leader := int(current.get("leader", 0))
	if leader < 0 or leader >= old_positions.size() or leader >= new_positions.size():
		return
	if old_positions[leader] == new_positions[leader]:
		return
	var footsteps: Dictionary = _sound_map.get("footsteps", {})
	var cue_id := str(footsteps.get(map_id, ""))
	if not cue_id.is_empty():
		play_cue(cue_id)

func _play_increased_tracks(old_context: Dictionary, new_context: Dictionary) -> void:
	var old_tracks: Dictionary = old_context.get("tracks", {})
	var new_tracks: Dictionary = new_context.get("tracks", {})
	var track_actions: Dictionary = _sound_map.get("tracks", {})
	var encounter_id := str(new_context.get("id", ""))
	for track: String in new_tracks:
		if float(new_tracks[track]) <= float(old_tracks.get(track, 0)):
			continue
		var action: Variant = track_actions.get(encounter_id + ":" + track, {})
		if action is Dictionary:
			_execute_action(action)

func _apply_loop_state(bus: String, table_name: String, snapshot: Dictionary) -> void:
	var result := lookup(table_name, snapshot)
	if not bool(result[0]):
		return
	var cue_value: Variant = result[1]
	if cue_value == "keep":
		return
	if cue_value == null:
		_fade_loop_out(bus, float(_sound_map.get("crossfade_seconds", {}).get(bus, 0.0)))
		return
	if cue_value is String:
		_start_loop(bus, cue_value)

func _start_loop(bus: String, cue_id: String) -> void:
	if str(_active_cues.get(bus, "")) == cue_id:
		return
	var cue: Dictionary = _sound_map.get("cues", {}).get(cue_id, {})
	var stream := _load_cue_stream(cue_id, cue)
	if stream == null:
		return
	var players := _music_players if bus == "Music" else _ambience_players
	if players.is_empty():
		return
	var old_index := int(_active_indices.get(bus, -1))
	var new_index := 0 if old_index != 0 else 1
	var new_player: AudioStreamPlayer = players[new_index]
	_kill_loop_tween(new_player)
	new_player.stop()
	new_player.stream = stream
	new_player.bus = bus
	new_player.volume_db = -60.0
	new_player.play()
	_record_cue(cue_id)
	var target_volume := float(cue.get("volume_db", 0.0))
	var seconds := maxf(0.0, float(_sound_map.get("crossfade_seconds", {}).get(bus, 0.0)))
	if old_index >= 0:
		var old_player: AudioStreamPlayer = players[old_index]
		_kill_loop_tween(old_player)
		if seconds <= 0.0:
			old_player.stop()
		else:
			var old_tween := create_tween()
			old_tween.set_trans(Tween.TRANS_SINE)
			old_tween.set_ease(Tween.EASE_IN_OUT)
			old_tween.tween_property(old_player, "volume_db", -60.0, seconds)
			old_tween.tween_callback(old_player.stop)
			_loop_tweens[old_player.get_instance_id()] = old_tween
	if seconds <= 0.0:
		new_player.volume_db = target_volume
	else:
		var new_tween := create_tween()
		new_tween.set_trans(Tween.TRANS_SINE)
		new_tween.set_ease(Tween.EASE_IN_OUT)
		new_tween.tween_property(new_player, "volume_db", target_volume, seconds)
		_loop_tweens[new_player.get_instance_id()] = new_tween
	_active_indices[bus] = new_index
	_active_cues[bus] = cue_id

func _fade_loop_out(bus: String, seconds: float) -> void:
	var players := _music_players if bus == "Music" else _ambience_players
	var old_index := int(_active_indices.get(bus, -1))
	if old_index < 0 or old_index >= players.size():
		_active_indices[bus] = -1
		_active_cues[bus] = ""
		return
	var player: AudioStreamPlayer = players[old_index]
	_kill_loop_tween(player)
	_active_indices[bus] = -1
	_active_cues[bus] = ""
	if seconds <= 0.0:
		player.stop()
		return
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(player, "volume_db", -60.0, seconds)
	tween.tween_callback(player.stop)
	_loop_tweens[player.get_instance_id()] = tween

func _fade_all_loops_out(bus: String, seconds: float) -> void:
	var players := _music_players if bus == "Music" else _ambience_players
	for player: AudioStreamPlayer in players:
		_kill_loop_tween(player)
		if not player.playing:
			continue
		if seconds <= 0.0:
			player.stop()
			continue
		var tween := create_tween()
		tween.set_trans(Tween.TRANS_SINE)
		tween.set_ease(Tween.EASE_IN_OUT)
		tween.tween_property(player, "volume_db", -60.0, seconds)
		tween.tween_callback(player.stop)
		_loop_tweens[player.get_instance_id()] = tween
	_active_indices[bus] = -1
	_active_cues[bus] = ""

func _kill_loop_tween(player: AudioStreamPlayer) -> void:
	var id := player.get_instance_id()
	var tween: Variant = _loop_tweens.get(id)
	if tween is Tween and tween.is_running():
		tween.kill()
	_loop_tweens.erase(id)

func play_cue(id: String) -> void:
	var cue: Dictionary = _sound_map.get("cues", {}).get(id, {})
	var stream := _load_cue_stream(id, cue)
	if stream == null:
		return
	var player_index := -1
	for index in range(_sfx_players.size()):
		if not _sfx_players[index].playing:
			player_index = index
			break
	if player_index < 0 and not _sfx_players.is_empty():
		player_index = 0
		for index in range(1, _sfx_players.size()):
			if _sfx_order[index] < _sfx_order[player_index]:
				player_index = index
	if player_index < 0:
		return
	var player: AudioStreamPlayer = _sfx_players[player_index]
	player.stop()
	_sfx_generation[player_index] += 1
	_sfx_counter += 1
	_sfx_order[player_index] = _sfx_counter
	player.stream = stream
	player.bus = str(cue.get("bus", "SFX"))
	var volume := float(cue.get("volume_db", 0.0))
	volume += _rng.randf_range(-float(cue.get("volume_jitter_db", 0.0)), float(cue.get("volume_jitter_db", 0.0)))
	player.volume_db = volume
	var pitch_jitter := float(cue.get("pitch_jitter", 0.0))
	player.pitch_scale = maxf(0.1, 1.0 + _rng.randf_range(-pitch_jitter, pitch_jitter))
	player.play()
	_record_cue(id)
	var max_seconds := float(cue.get("max_seconds", 0.0))
	if max_seconds > 0.0:
		_fade_sfx_after(player_index, _sfx_generation[player_index], max_seconds, volume)

func _fade_sfx_after(index: int, generation: int, duration: float, original_volume: float) -> void:
	var delay := maxf(0.0, duration - 0.3)
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
	if generation != _sfx_generation[index] or not _sfx_players[index].playing:
		return
	var tween := create_tween()
	tween.tween_property(_sfx_players[index], "volume_db", -60.0, 0.3)
	await tween.finished
	if generation == _sfx_generation[index]:
		_sfx_players[index].stop()
		_sfx_players[index].volume_db = original_volume

func _load_cue_stream(cue_id: String, cue: Dictionary) -> AudioStream:
	var files: Array = cue.get("files", [])
	if files.is_empty():
		return null
	var choice := _choose_file_index(cue_id, files.size())
	var loaded: Resource = ResourceLoader.load(str(files[choice]))
	if loaded is AudioStream:
		return loaded as AudioStream
	return null

func _choose_file_index(cue_id: String, file_count: int) -> int:
	if file_count <= 1:
		_last_picks[cue_id] = 0
		return 0
	var candidates: Array[int] = []
	var previous := int(_last_picks.get(cue_id, -1))
	for index in range(file_count):
		if index != previous:
			candidates.append(index)
	var choice := candidates[_rng.randi_range(0, candidates.size() - 1)]
	_last_picks[cue_id] = choice
	return choice

func _update_detail_timer(snapshot: Dictionary) -> void:
	var key := state_key(snapshot)
	if key == _detail_state_key:
		return
	_detail_state_key = key
	_detail_timer.stop()
	_detail_config = _sound_map.get("ambience_details", {}).get(key, {})
	if not _detail_config.is_empty():
		_schedule_detail()

func _schedule_detail() -> void:
	var interval: Array = _detail_config.get("interval", [8.0, 20.0])
	if interval.size() < 2:
		return
	_detail_timer.wait_time = _rng.randf_range(float(interval[0]), float(interval[1]))
	_detail_timer.start()

func _on_detail_timeout() -> void:
	var cues: Array = _detail_config.get("cues", [])
	if cues.is_empty():
		return
	play_cue(str(cues[_rng.randi_range(0, cues.size() - 1)]))
	_schedule_detail()

func _execute_action(action: Dictionary) -> void:
	if action.is_empty():
		return
	if action.has("phase"):
		_record_phase(str(action.phase))
	if action.has("cue"):
		play_cue(str(action.cue))
	if action.has("cues"):
		for cue: Variant in action.cues:
			play_cue(str(cue))
	if action.has("sequence"):
		_play_sequence(str(action.sequence))

func _play_sequence(sequence_id: String) -> void:
	var sequences: Dictionary = _sound_map.get("sequences", {})
	var sequence: Dictionary = sequences.get(sequence_id, {})
	if sequence.is_empty():
		return
	var generation := _sequence_generation
	var blocking := bool(sequence.get("blocking", false))
	if blocking:
		_blocking_sequence = true
	if bool(sequence.get("stop_music", false)):
		_fade_all_loops_out("Music", 0.3)
	if bool(sequence.get("stop_ambience", false)):
		_fade_all_loops_out("Ambience", 0.3)
	var steps: Array = sequence.get("steps", [])
	var previous_at := 0.0
	for step_value: Variant in steps:
		if not (step_value is Dictionary):
			continue
		if generation != _sequence_generation:
			return
		var step: Dictionary = step_value
		var at := maxf(previous_at, float(step.get("at", 0.0)))
		var delay := at - previous_at
		if delay > 0.0:
			await get_tree().create_timer(delay).timeout
			if generation != _sequence_generation:
				return
		previous_at = at
		if bool(step.get("silence", false)):
			_stop_all_audio()
		var action: Dictionary = {}
		if step.has("cue"):
			action.cue = step.cue
		if step.has("cues"):
			action.cues = step.cues
		if step.has("phase"):
			action.phase = step.phase
		_execute_action(action)
	if blocking:
		var release_wait := 1.0
		if sequence.has("release_at"):
			release_wait = maxf(0.0, float(sequence.get("release_at", 0.0)) - previous_at)
		await get_tree().create_timer(release_wait).timeout
		if generation != _sequence_generation:
			return
		_finish_blocking_sequence()

func _finish_blocking_sequence() -> void:
	_blocking_sequence = false
	var queued := _queued_events.duplicate(true)
	_queued_events.clear()
	var deferred := _deferred_snapshot.duplicate(true)
	var apply_deferred := _has_deferred_snapshot
	_deferred_snapshot.clear()
	_has_deferred_snapshot = false
	for event: Dictionary in queued:
		on_event(event)
	if apply_deferred:
		on_state(deferred)

func _stop_all_audio() -> void:
	for player: AudioStreamPlayer in _music_players:
		_kill_loop_tween(player)
		player.stop()
	for player: AudioStreamPlayer in _ambience_players:
		_kill_loop_tween(player)
		player.stop()
	_active_indices["Music"] = -1
	_active_indices["Ambience"] = -1
	_active_cues["Music"] = ""
	_active_cues["Ambience"] = ""
	_stop_all_sfx()

func _stop_all_sfx() -> void:
	for index in range(_sfx_players.size()):
		_sfx_generation[index] += 1
		_sfx_players[index].stop()
		_sfx_players[index].volume_db = 0.0

func clear_played_cues() -> void:
	played_cues.clear()
	played_cue_times.clear()

func _record_cue(cue_id: String) -> void:
	if played_cues.size() >= 256:
		played_cues.pop_front()
		if not played_cue_times.is_empty():
			played_cue_times.pop_front()
	played_cues.append(cue_id)
	played_cue_times.append(float(Time.get_ticks_msec()) / 1000.0)

func _record_phase(phase: String) -> void:
	if phases_played.size() >= 256:
		phases_played.pop_front()
	phases_played.append(phase)

func _field_string(value: Variant) -> String:
	if typeof(value) == TYPE_FLOAT and is_finite(float(value)) and float(value) == floorf(float(value)):
		return str(int(value))
	return str(value)
