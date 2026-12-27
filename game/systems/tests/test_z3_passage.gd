extends "res://systems/tests/gates_route.gd"

const Dice = preload("res://systems/dice.gd")
const ZONE := "z3_passage"

func run_zone() -> void:
	if not _enter_passage() or not _explore_gallery_and_watchpost():
		return
	if not _spare_witness() or not _fight_in_drain():
		return
	_cross_from_below()

func _enter_passage() -> bool:
	if not reach_upper_city() or not walk("north", 11) or not interact("z1_inner_checkpoint"):
		return false
	# Reuse the alpha chain's deterministic answer to the Péager.
	for seed_value in range(100):
		if Dice.new(seed_value).die(20) == 20:
			session._dice = Dice.new(seed_value)
			break
	var actor: int = state().context.actor
	if not command("choose", {"option": "answer"}, actor) or not command("choose", {"option": "submit"}, actor):
		return false
	if not interact("z1_inner_door") or not expect_room("z2_vat_gardens", "z2_room"):
		return false
	if not walk("east", 2) or not interact("z2_to_z3") or not expect_room(ZONE, "z3_room"):
		return false
	if not walk("east", 2):
		return false
	expect(not dispatch("interact", {"option": "z3_to_z5"}), "Z5 requires the return from Z4")
	return walk("west", 2)

func _explore_gallery_and_watchpost() -> bool:
	if not walk("south", 2) or not walk("west") or not interact("z3_to_gallery") or not expect_room(ZONE, "z3_gallery"):
		return false
	if not walk("west", 4) or not interact("z3_gift") or not walk("north") or not interact("z3_plaque"):
		return false
	expect(state().flags.has("z3_gift_seen") and state().flags.has("z3_plaque_read"), "read both S4 traces")
	expect(not dispatch("interact", {"option": "z3_fresh_flower"}), "no flower within reach on the first crossing")
	if not walk("west", 2) or not interact("z3_terminal"):
		return false
	expect(state().flags.has("z3_report_read") and "viol" in state().last_event.get("text", ""), "the terminal shows the report")
	if not walk("south") or not walk("west") or not interact("z3_to_watchpost") or not expect_room(ZONE, "z3_watchpost"):
		return false
	if not walk("west") or not interact("z3_watch_camp"):
		return false
	expect(state().last_event.type == "checkpoint" and session._checkpoint.map == "z3_watchpost", "the camp saves the watchpost checkpoint")
	if not walk("west", 2) or not walk("north", 2) or not interact("z3_warden_intercom"):
		return false
	var current := state()
	if not expect(current.mode == "dialogue" and current.context.id == "z3_warden_intercom", "the intercom opens a dialogue"):
		return false
	var actor: int = current.context.actor
	for hero: Dictionary in current.party:
		if hero.hp > 0:
			expect(current.party[actor].humanism <= hero.humanism, "the intercom chooses the lowest standing Humanism")
	expect(not dispatch("choose", {"option": "z3_ask_gallery"}, (actor + 1) % 3), "a witness cannot answer for the addressed hero")
	if not command("choose", {"option": "z3_ask_gallery"}, actor) or not command("choose", {"option": "z3_close_intercom"}, actor):
		return false
	expect(state().mode == "map" and state().flags.has("z3_warden_intercom_done"), "the addressed hero resolves the dialogue")
	if not interact("z3_secret_ledger"):
		return false
	expect(state().flags.has("z3_ledger_found") and state().last_event.type == "clue", "passive Perception uncovers the ledger")
	return (walk("south", 2) and walk("east", 2) and interact("z3_watchpost_to_gallery")
		and walk("east", 6) and interact("z3_gallery_to_room") and expect_room(ZONE, "z3_room"))

func _spare_witness() -> bool:
	if not walk("east", 4) or not interact("z3_to_alcove") or not expect_room(ZONE, "z3_alcove"):
		return false
	if not walk("east", 4) or not walk("north") or not interact("z3_witness"):
		return false
	var current := state()
	if not expect(current.mode == "special" and current.context.id == "z3_echo_witness", "meet the silent witness"):
		return false
	var actor: int = current.context.actor
	if not command("choose", {"option": "z3_withdraw"}, actor):
		return false
	expect(state().mode == "map" and not state().flags.has("z3_echo_witness_done"), "withdraw without resolving the encounter")
	if not interact("z3_witness"):
		return false
	actor = state().context.actor
	return (command("choose", {"option": "z3_show_hands"}, actor)
		and command("choose", {"option": "z3_show_hands"}, actor)
		and expect(state().mode == "map" and state().flags.has("z3_echo_witness_done"), "spare the witness"))

func _fight_in_drain() -> bool:
	if not walk("east") or not walk("south") or not interact("z3_to_drain") or not expect_room(ZONE, "z3_drain"):
		return false
	expect(state().mist.dark, "the drain begins dark")
	var lamp := {"option": "toggle_fixed", "target": "z3_drain_lamp"}
	expect(not dispatch("light", lamp), "the drain lamp cannot be lit from the entrance")
	if not walk("north") or not walk("east", 2) or not command("light", lamp):
		return false
	expect(state().room_lights.get(lamp.target, false) and not state().mist.dark, "the fixed lamp clears the darkness nearby")
	if not walk("east", 3) or not walk("south", 2) or not interact("z3_drain_crawler"):
		return false
	var current := state()
	if not expect(current.mode == "combat" and current.context.id == "z3_mist_crawler" and not current.context.darkness, "fight the crawler in the light"):
		return false
	var zone_hp: int = current.context.foe.zones.get("left_leg", 0)
	if not expect(zone_hp > 0, "the crawler has a targetable left leg"):
		return false
	var damaged_leg := false
	for _turn in range(40):
		current = state()
		if current.mode != "combat":
			break
		var actor: Dictionary = current.party[current.context.order[current.context.index]]
		if actor.rank == "back":
			if not fight("guard" if current.context.swapped else "swap"):
				return false
		elif not fight("attack", "torso" if damaged_leg else "left_leg"):
			return false
		var after := state()
		if after.mode == "combat" and int(after.context.foe.zones.left_leg) < zone_hp:
			damaged_leg = true
	expect(damaged_leg, "a targeted hit damages the left leg")
	if not expect(state().mode == "map" and state().flags.has("z3_mist_crawler_done"), "defeat the crawler through combat commands"):
		return false
	return (walk("west", 5) and walk("north") and interact("z3_drain_to_alcove")
		and walk("west", 5) and interact("z3_alcove_to_room") and expect_room(ZONE, "z3_room"))

func _cross_from_below() -> void:
	if not walk("west", 3) or not walk("north", 3):
		return
	expect(not state().flags.has("z3_grate_shut_seen"), "the grate has not changed on the way down")
	if not interact("z3_to_z4") or not expect_room("z4_undercity", "z4_room"):
		return
	if not walk("west", 2) or not interact("z4_to_z3") or not expect_room(ZONE, "z3_room"):
		return
	expect(state().flags.has("z4_returned_from_below"), "the Z4 exit marks the return")
	var texts: Array[String] = []
	var listen := func(event: Dictionary) -> void: texts.append(str(event.get("text", "")))
	session.event_emitted.connect(listen)
	if not walk("east", 2):
		return
	session.event_emitted.disconnect(listen)
	expect(state().flags.has("z3_grate_shut_seen") and texts.any(func(text: String) -> bool: return "refermée" in text), "the grate note appears on the second crossing")
	if not walk("south", 2) or not walk("west", 3) or not interact("z3_to_gallery") or not expect_room(ZONE, "z3_gallery"):
		return
	if not walk("west", 3) or not interact("z3_fresh_flower"):
		return
	expect(state().flags.has("z3_flower_seen"), "the fresh flower can be examined on the second crossing")
	if not walk("east", 2) or not interact("z3_gallery_to_room") or not walk("east", 3) or not walk("north", 2) or not interact("z3_to_z5"):
		return
	expect_room("z5_scientist_home", "z5_room")
