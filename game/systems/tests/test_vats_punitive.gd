extends SceneTree

const Session = preload("res://systems/session.gd")
const Cutscene = preload("res://systems/cutscene.gd")
const CutscenePlayer = preload("res://ui/cutscene/cutscene_player.gd")
const Gates = preload("res://gameplay/gates.tscn")
const GameplayGateway = preload("res://systems/gameplay_gateway.gd")

var _checks := 0
var _failures: Array[String] = []

const PUNITIVE_CASES := [
	{
		"zone": "z1_upper_city", "room": "z1_west_arcade",
		"clue_id": "z1_chute_scratch", "clue_pos": [13, 3],
		"event_id": "z1_punitive_chute", "event_pos": [14, 3],
		"fatal_option": "z1_chute_jump", "safe_option": "z1_chute_leave",
		"cutscene_id": "z1_chute_death", "cause": "z1_chute_death"
	},
	{
		"zone": "z2_vat_gardens", "room": "z2_nave",
		"clue_id": "z2_deep_vat_plaque", "clue_pos": [13, 10],
		"event_id": "z2_deep_vat_punitive", "event_pos": [14, 10],
		"fatal_option": "z2_deep_vat_enter", "safe_option": "z2_deep_vat_leave",
		"cutscene_id": "vat_fatal", "cause": "z2_deep_vat_death"
	},
	{
		"zone": "z3_passage", "room": "z3_alcove",
		"clue_id": "z3_well_clue", "clue_pos": [2, 2],
		"event_id": "z3_punitive_well", "event_pos": [3, 2],
		"fatal_option": "z3_well_jump", "safe_option": "z3_well_leave",
		"cutscene_id": "z3_well_death", "cause": "z3_well_death"
	},
	{
		"zone": "z4_undercity", "room": "z4_workshop",
		"clue_id": "z4_chair_clue", "clue_pos": [2, 2],
		"event_id": "z4_punitive_chair", "event_pos": [1, 2],
		"fatal_option": "z4_chair_sit", "safe_option": "z4_chair_leave",
		"cutscene_id": "z4_chair_death", "cause": "z4_chair_death"
	},
	{
		"zone": "z5_scientist_home", "room": "z5_dining",
		"clue_id": "z5_cake_clue", "clue_pos": [11, 7],
		"event_id": "z5_punitive_cake", "event_pos": [12, 7],
		"fatal_option": "z5_cake_eat", "safe_option": "z5_cake_leave",
		"cutscene_id": "z5_cake_death", "cause": "z5_cake_death"
	},
	{
		"zone": "z6_laboratory", "room": "z6_benches",
		"clue_id": "z6_vial_note", "clue_pos": [3, 4],
		"event_id": "z6_punitive_vial", "event_pos": [2, 4],
		"fatal_option": "z6_vial_inject", "safe_option": "z6_vial_leave",
		"cutscene_id": "z6_vial_death", "cause": "z6_vial_death"
	},
	{
		"zone": "z7_medusa_heart", "room": "z7_conduit",
		"clue_id": "z7_socket_clue", "clue_pos": [3, 6],
		"event_id": "z7_punitive_socket", "event_pos": [2, 6],
		"fatal_option": "z7_socket_touch", "safe_option": "z7_socket_leave",
		"cutscene_id": "z7_socket_death", "cause": "z7_socket_death"
	}
]

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	_test_cutscene_catalog()
	_test_cutscene_player_ui()
	_test_vat_enter_cutscene_and_safe_escape()
	for spec: Dictionary in PUNITIVE_CASES:
		_test_punitive_case(spec)
	_test_counter_item_z2_torch()
	_test_counter_item_z6_ration()
	_test_skill_check_z3_well()

	if _failures.is_empty():
		print("PASS: %d assertions, 0 failures — vats, cutscenes and seven punitive choices" % _checks)
		quit(0)
	else:
		for msg in _failures:
			printerr("FAIL: " + msg)
		printerr("FAILED: %d/%d assertions failed" % [_failures.size(), _checks])
		quit(1)

func _expect(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_failures.append(label)

func _cmd(s: Session, kind: String, fields: Dictionary = {}, actor: int = 0) -> bool:
	var snap := s.snapshot()
	var payload := fields.duplicate(true)
	payload["type"] = kind
	payload["actor"] = actor
	payload["revision"] = snap.revision
	return s.dispatch(payload)

func _new_session(seed_val: int, room_id: String, pos: Array, session: Session = null) -> Session:
	var s := session if session != null else Session.new(true, seed_val)
	s._save_path = ""
	var presets: Array = s.catalog().characters.presets
	for slot in range(3):
		var sheet: Dictionary = presets[slot].duplicate(true)
		sheet.bond = (slot + 1) % 3
		_cmd(s, "create", {"sheet": sheet}, slot)
	_cmd(s, "start", {}, 0)
	s._place(room_id, pos)
	return s

func _test_cutscene_catalog() -> void:
	var all := Cutscene.load_all()
	_expect(all.size() >= 9, "cutscene catalog loads >= 9 cutscenes (got %d)" % all.size())
	var expected := [
		"vat_enter", "vat_fatal", "z1_chute_death", "z3_well_death",
		"z4_chair_death", "z5_cake_death", "z6_vial_death", "z7_socket_death",
		"z0_lost_beauty_death"
	]
	for cid in expected:
		_expect(Cutscene.has_cutscene(cid), "cutscene exists: " + cid)
		var def := Cutscene.get_cutscene(cid)
		var errs := Cutscene.validate(def)
		_expect(errs.is_empty(), "cutscene valid (%s): %s" % [cid, str(errs)])
		_expect(str(def.get("proposition", "")) == "[PROPOSITION]", "cutscene marked [PROPOSITION]: " + cid)
	_expect(not Cutscene.is_lethal(Cutscene.get_cutscene("vat_enter")), "vat_enter is non-lethal")
	_expect(Cutscene.is_lethal(Cutscene.get_cutscene("vat_fatal")), "vat_fatal is lethal")
	_expect(Cutscene.beat_count(Cutscene.get_cutscene("vat_fatal")) == 4, "vat_fatal has 4 beats")

func _test_cutscene_player_ui() -> void:
	var player := CutscenePlayer.new()
	root.add_child(player)
	var finished_ids: Array[String] = []
	player.finished.connect(func(cid: String) -> void: finished_ids.append(cid))
	var ok := player.play_cutscene("vat_fatal", {"name": "Silex"}, "sa sœur", false)
	_expect(ok and player.is_playing(), "CutscenePlayer starts vat_fatal")
	_expect(player.current_beat_index() == 0, "CutscenePlayer starts at beat 0")
	player.step_next()
	player.step_next()
	player.step_next()
	_expect(player.current_beat_index() == 3, "CutscenePlayer reaches beat 3")
	player.step_next()
	_expect(not player.is_playing() and finished_ids == ["vat_fatal"], "CutscenePlayer finishes vat_fatal cleanly")
	player.queue_free()

func _test_vat_enter_cutscene_and_safe_escape() -> void:
	var s := _new_session(7, "z2_nave", [8, 5])
	var events: Array = []
	s.event_emitted.connect(func(e: Dictionary) -> void: events.append(e))
	s._state.flags.z2_great_vat_called = true
	var ok := _cmd(s, "interact", {"option": "z2_s3_vat"}, 0)
	_expect(ok, "enter z2_great_vat succeeds")
	var snap := s.snapshot()
	_expect(snap.mode == "vat" and snap.context.phase == "inside", "z2_great_vat reaches inside phase")
	_expect(events.any(func(e: Dictionary) -> bool: return e.type == "cutscene" and e.get("id") == "vat_enter"),
		"entering z2_great_vat emits vat_enter cutscene")
	for event: Dictionary in events:
		if event.type != "cutscene":
			continue
		var actor: int = snap.context.actor
		var gateway := GameplayGateway.new(s)
		_expect(not gateway.event_view(event, actor).is_empty(), "the immersed hero sees the entry cinematic")
		_expect(gateway.event_view(event, (actor + 1) % 3).is_empty(), "witnesses do not see the private vision")
	var escaped := false
	for seed_val in range(1, 40):
		var s2 := _new_session(seed_val, "z2_nave", [8, 5])
		s2._state.flags.z2_great_vat_called = true
		_cmd(s2, "interact", {"option": "z2_s3_vat"}, 0)
		var target := int(s2.snapshot().context.actor)
		_cmd(s2, "vat", {"option": "wake"}, target)
		if s2.snapshot().mode == "map":
			escaped = true
			break
	_expect(escaped, "safe wake-up path from z2_great_vat returns to map")

func _test_punitive_case(spec: Dictionary) -> void:
	var zone: String = spec.event_id
	var gates := Gates.instantiate()
	gates.seed_value = 11
	root.add_child(gates)
	var s := _new_session(11, spec.room, spec.clue_pos, gates._session)
	var events: Array = []
	s.event_emitted.connect(func(e: Dictionary) -> void: events.append(e))
	_expect(_cmd(s, "interact", {"option": spec.clue_id}, 0), "%s clue is interactable" % zone)
	s._place(spec.room, spec.event_pos)
	_expect(_cmd(s, "interact", {"option": spec.event_id}, 0), "%s punitive event opens dialogue" % zone)
	var snap := s.snapshot()
	_expect(snap.mode == "dialogue", "%s punitive event enters dialogue mode" % zone)
	var speaker := int(snap.context.actor)
	events.clear()
	_expect(_cmd(s, "choose", {"option": spec.fatal_option}, speaker), "%s fatal option dispatches" % zone)
	snap = s.snapshot()
	_expect(snap.mode == "defeat", "%s fatal choice ends run (mode=defeat)" % zone)
	_expect(bool(snap.party[speaker].dead) and int(snap.party[speaker].hp) == 0, "%s fatal choice kills selected hero" % zone)
	_expect(str(snap.context.get("cause", "")) == spec.cause, "%s defeat records cause %s" % [zone, spec.cause])
	_expect(events.any(func(e: Dictionary) -> bool: return e.type == "cutscene" and e.get("id") == spec.cutscene_id),
		"%s fatal choice emits cutscene %s" % [zone, spec.cutscene_id])
	_expect(events.any(func(e: Dictionary) -> bool: return e.type == "party_defeated"),
		"%s fatal choice emits party_defeated" % zone)
	_expect(gates._cutscene_player.visible and gates._game_over == null, "%s shows the cinematic before game over" % zone)
	gates._cutscene_player.finish_now()
	_expect(gates._game_over != null and gates._game_over.visible, "%s shows game over after the cinematic" % zone)
	gates.free()

	var s_safe := _new_session(11, spec.room, spec.event_pos)
	_expect(_cmd(s_safe, "interact", {"option": spec.event_id}, 0), "%s safe path opens dialogue" % zone)
	var safe_speaker := int(s_safe.snapshot().context.actor)
	_expect(_cmd(s_safe, "choose", {"option": spec.safe_option}, safe_speaker), "%s safe refusal dispatches" % zone)
	var safe_snap := s_safe.snapshot()
	_expect(safe_snap.mode == "map", "%s safe refusal returns to map" % zone)
	_expect(safe_snap.party.all(func(h: Dictionary) -> bool: return not bool(h.dead) and int(h.hp) > 0),
		"%s safe refusal keeps all 3 heroes alive" % zone)

func _test_counter_item_z2_torch() -> void:
	var s := _new_session(5, "z2_nave", [14, 10])
	_cmd(s, "interact", {"option": "z2_deep_vat_punitive"}, 0)
	var speaker := int(s.snapshot().context.actor)
	s._state.party[speaker].items["torch"] = 1
	var before_potions := int(s._state.party[speaker].items.get("potion", 0))
	_expect(_cmd(s, "choose", {"option": "z2_deep_vat_wedge"}, speaker),
		"Z2 deep vat counter-item (torch) saves hero")
	var snap := s.snapshot()
	_expect(snap.mode == "map", "Z2 counter-item returns to map")
	_expect(snap.flags.get("z2_deep_vat_looted", false), "Z2 counter-item sets looted flag")
	_expect(int(snap.party[speaker].items.get("potion", 0)) == before_potions + 1, "Z2 counter-item grants potion")
	_expect(not bool(snap.party[speaker].dead), "Z2 counter-item hero survives")

func _test_counter_item_z6_ration() -> void:
	var s := _new_session(5, "z6_benches", [2, 4])
	_cmd(s, "interact", {"option": "z6_punitive_vial"}, 0)
	var speaker := int(s.snapshot().context.actor)
	s._state.party[speaker].items["ration"] = 1
	_expect(_cmd(s, "choose", {"option": "z6_vial_seal"}, speaker),
		"Z6 vial counter-item (ration) seals vial")
	var snap := s.snapshot()
	_expect(snap.mode == "map" and snap.flags.get("z6_vial_sealed", false), "Z6 counter-item neutralizes vial safely")
	_expect(not bool(snap.party[speaker].dead), "Z6 counter-item hero survives")

func _test_skill_check_z3_well() -> void:
	var saw_save := false
	var saw_fail_fatal := false
	for seed_val in range(1, 60):
		var s := _new_session(seed_val, "z3_alcove", [3, 2])
		_cmd(s, "interact", {"option": "z3_punitive_well"}, 0)
		var speaker := int(s.snapshot().context.actor)
		_cmd(s, "choose", {"option": "z3_well_climb"}, speaker)
		var snap := s.snapshot()
		if snap.mode == "map" and snap.flags.get("z3_well_cleared", false):
			saw_save = true
		elif snap.mode == "defeat" and str(snap.context.get("cause", "")) == "z3_well_death":
			saw_fail_fatal = true
		if saw_save and saw_fail_fatal:
			break
	_expect(saw_save, "Z3 well athletics check can save hero and grant reward")
	_expect(saw_fail_fatal, "Z3 well failed athletics check is fatal (game over)")
