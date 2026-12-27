extends "res://systems/tests/zone_test_base.gd"

const Cutscene = preload("res://systems/cutscene.gd")

func _goto(zone_id: String, room_id: String, pos: Array) -> void:
	session._state.zone = zone_id
	session._state.map = room_id
	session._state.positions = [pos.duplicate(), pos.duplicate(), pos.duplicate()]

func _speaker() -> int:
	return int(state().context.get("actor", state().leader))

func run_zone() -> void:
	_test_catalog_and_cutscenes()
	_test_z0_jester_riddle()
	_test_z4_punitive_box()
	_test_z11_circus_traversal_and_verdict()
	_test_z11_punitive_candle()
	_test_z7_jester_endings()

func _test_catalog_and_cutscenes() -> void:
	if not spawn_solo(41):
		return
	var cat: Dictionary = session.catalog()
	expect(cat.zones.has("z11_circus"), "z11_circus zone loaded")
	var z11: Dictionary = cat.zones["z11_circus"]
	expect(z11.rooms.size() == 6, "z11_circus has 6 rooms")
	for eid in ["z11_tin_barker", "z11_mirror_mimic", "z11_wire_marionette", "z11_candle_hound", "z11_jester_boss"]:
		expect(cat.enemies.has(eid), "enemy loaded: " + eid)
	expect(cat.encounters.has("z11_jester_duel"), "z11_jester_duel encounter loaded")
	for cid in ["z11_jester_box_death", "z11_candle_death"]:
		expect(Cutscene.has_cutscene(cid), "cutscene loaded: " + cid)
		expect(Cutscene.is_lethal(Cutscene.get_cutscene(cid)), "cutscene lethal: " + cid)
	var appearances := {
		"z0_gates": ["z0_outside", "jester_z0_screen"],
		"z1_upper_city": ["z1_upper_city", "jester_z1_stage"],
		"z2_vat_gardens": ["z2_room", "jester_z2_bargain"],
		"z3_passage": ["z3_room", "jester_z3_boundary"],
		"z4_undercity": ["z4_room", "jester_z4_betrayal"],
	}
	for zid in appearances:
		var room_id: String = appearances[zid][0]
		var evt_id: String = appearances[zid][1]
		var events: Array = cat.zones[zid].rooms[room_id].events
		var found := events.any(func(e: Dictionary) -> bool: return str(e.get("id", "")) == evt_id)
		expect(found, "Jester appearance %s in %s/%s" % [evt_id, zid, room_id])

func _test_z0_jester_riddle() -> void:
	if not spawn_solo(42):
		return
	expect_room("z0_gates", "z0_outside")
	_goto("z0_gates", "z0_outside", [14, 34])
	if interact("jester_z0_screen"):
		expect(state().mode == "dialogue", "Z0 Jester screen opens dialogue")
		if command("choose", {"option": "z11_z0_answer_daughter"}, _speaker()):
			expect(state().flags.has("z11_jester_riddle_1"), "Z0 riddle sets z11_jester_riddle_1")

func _test_z4_punitive_box() -> void:
	if not spawn_solo(43):
		return
	_goto("z4_undercity", "z4_room", [5, 4])
	expect_room("z4_undercity", "z4_room")
	if interact("jester_z4_betrayal"):
		expect(state().mode == "dialogue", "Z4 Jester box opens dialogue")
		if command("choose", {"option": "z11_z4_open_trap"}, _speaker()):
			expect(state().mode == "defeat", "Opening Jester trap box ends run")
			expect(str(state().context.get("cause", "")) == "z11_jester_box_death", "Defeat cause is z11_jester_box_death")

func _test_z11_circus_traversal_and_verdict() -> void:
	if not spawn_solo(44):
		return
	_goto("z5_scientist_home", "z5_room", [6, 7])
	expect_room("z5_scientist_home", "z5_room")
	if not interact("z5_to_z11"):
		return
	expect_room("z11_circus", "z11_fairground_gate")
	_goto("z11_circus", "z11_fairground_gate", [8, 4])
	if not interact("z11_gate_to_midway"):
		return
	expect_room("z11_circus", "z11_midway")
	_goto("z11_circus", "z11_midway", [6, 2])
	if not interact("z11_midway_to_mirrors"):
		return
	expect_room("z11_circus", "z11_mirror_maze")
	_goto("z11_circus", "z11_mirror_maze", [8, 3])
	if not interact("z11_mirrors_to_cake"):
		return
	expect_room("z11_circus", "z11_cake_tent")
	_goto("z11_circus", "z11_midway", [6, 5])
	if not interact("z11_midway_to_puppets"):
		return
	expect_room("z11_circus", "z11_puppet_stage")
	_goto("z11_circus", "z11_puppet_stage", [8, 4])
	if not interact("z11_puppets_to_cake"):
		return
	expect_room("z11_circus", "z11_cake_tent")
	_goto("z11_circus", "z11_cake_tent", [9, 4])
	if not interact("z11_cake_to_ring"):
		return
	expect_room("z11_circus", "z11_jester_ring")
	_goto("z11_circus", "z11_jester_ring", [6, 4])
	if interact("z11_jester_duel_evt"):
		expect(state().mode == "special", "Jester duel starts special encounter")
		var guard := 0
		while state().mode == "special" and guard < 10:
			guard += 1
			command("choose", {"option": "z11_act_remember"}, _speaker())
		if state().mode == "combat":
			while state().mode == "combat" and guard < 40:
				guard += 1
				fight("strike", "torso")
	expect(state().flags.has("z11_jester_duel_done") or state().flags.has("z11_jester_boss_done"), "Jester duel resolved")
	if interact("z11_jester_verdict_evt"):
		expect(state().mode == "dialogue", "Jester verdict opens dialogue")
		if command("choose", {"option": "z11_verdict_ally"}, _speaker()):
			expect(state().flags.has("z11_jester_ally"), "Verdict sets z11_jester_ally")
			expect(state().flags.has("z11_jester_key_guide"), "Verdict sets z11_jester_key_guide")

func _test_z11_punitive_candle() -> void:
	if not spawn_solo(45):
		return
	_goto("z11_circus", "z11_cake_tent", [6, 2])
	if interact("z11_punitive_candle_evt"):
		expect(state().mode == "dialogue", "Punitive candle opens dialogue")
		if command("choose", {"option": "z11_candle_blow"}, _speaker()):
			expect(state().mode == "defeat", "Blowing wired candle ends run")
			expect(str(state().context.get("cause", "")) == "z11_candle_death", "Defeat cause is z11_candle_death")

func _test_z7_jester_endings() -> void:
	if not spawn_solo(46):
		return
	var z7: Dictionary = session.catalog().zones["z7_medusa_heart"]
	var endings: Array = z7.finale.endings
	for ef in ["z7_ending_jester_relay", "z7_ending_jester_pull_key", "z7_ending_jester_silent_heart"]:
		var has_ef := endings.any(func(e: Dictionary) -> bool: return str(e.get("flag", "")) == ef)
		expect(has_ef, "Z7 finale has Jester ending: " + ef)
	session._state.flags["z11_jester_ally"] = true
	_goto("z7_medusa_heart", "z7_sanctum", [6, 5])
	if interact("z7_s10_embrace_evt"):
		command("choose", {"option": "z7_hear_offer"}, _speaker())
		if command("choose", {"option": "z7_jester_take_relay"}, _speaker()):
			expect(state().flags.has("z7_ending_jester_relay"), "Jester ally unlocks z7_ending_jester_relay")
