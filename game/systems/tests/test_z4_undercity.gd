extends "res://systems/tests/gates_route.gd"

const Dice = preload("res://systems/dice.gd")
const ZONE := "z4_undercity"

func run_zone() -> void:
	_graft_needs_a_missing_arm()
	_story_grafts_preserve_purchased_piston()
	if not _reach_undercity() or not _explore_market() or not _visit_workshop():
		return
	if not _meet_pack() or not _explore_den():
		return
	if not walk("west", 6) or not walk("south") or not interact("z4_den_to_alley"):
		return
	if not expect_room(ZONE, "z4_alley") or not walk("west", 8) or not interact("z4_alley_to_market"):
		return
	if not expect_room(ZONE, "z4_market") or not walk("west", 8) or not interact("z4_market_to_entry"):
		return
	if not expect_room(ZONE, "z4_room") or not walk("west", 6) or not interact("z4_to_z3"):
		return
	expect_room("z3_passage", "z3_room")
	expect(state().flags.has("z4_returned_from_below"), "return from below unlocks the way to the Scientist's house")

func _graft_needs_a_missing_arm() -> void:
	if not spawn_solo():
		return
	var actor: int = 0
	var implant: Dictionary = session.catalog().characters.implants.armed_arm
	session._install_implant(actor, implant, "armed_arm")
	session._stories.open_special("z4_grafter_offer")
	var before: Dictionary = state().party[actor]
	expect(not dispatch("choose", {"option": "z4_accept_graft"}, actor), "a working armed arm cannot be grafted twice")
	expect(state().party[actor].chrome == before.chrome and state().party[actor].humanism_max == before.humanism_max,
		"the refused graft costs no Chrome")
	session._state.party[actor].injuries.right_arm = "severed"
	expect(command("choose", {"option": "z4_accept_graft"}, actor) and not state().party[actor].injuries.has("right_arm"),
		"a lost armed arm can be grafted again")

func _story_grafts_preserve_purchased_piston() -> void:
	if not spawn_solo():
		return
	var actor := 0
	session._state.party[actor].items.merge({"coins": 7, "scrap": 1}, true)
	session._place(session.catalog().zones.z1_upper_city.entry_room)
	if not expect(session._shop.open("merchant_z1_grafter", actor), "open the grafter's shop"):
		return
	if not command("shop", {"option": "buy", "target": "piston_arm"}, actor) \
			or not command("shop", {"option": "close"}, actor):
		return
	var before: Dictionary = state().party[actor]
	if not expect(before.implants.get("right_arm") == "piston_arm", "the bought piston occupies the right arm"):
		return
	session._place("z4_workshop", [4, 3])
	if not interact("z4_grafter_event"):
		return
	var before_choice: Dictionary = state().party[actor]
	expect(not dispatch("choose", {"option": "z4_accept_graft"}, actor), "Z4 cannot replace a bought piston")
	expect(state().party[actor] == before_choice, "the blocked replacement changes no hero stats")
	session._state.party[actor].injuries.right_arm = "severed"
	expect(not dispatch("choose", {"option": "z4_accept_graft"}, actor), "a severed piston is not an armed arm")
	if not command("choose", {"option": "z4_refuse_graft"}, actor):
		return
	session._place("z0_guardroom", [2, 5])
	_seed_next_roll(20)
	expect(not dispatch("interact", {"option": "z0_table", "method": "medicine"}, actor),
		"the return path to the Z0 table cannot overwrite a piston either")
	expect(state().party[actor].implants.get("right_arm") == "piston_arm" and not state().flags.has("z0_implant_used"),
		"the piston and the unused operation table are preserved")

func _reach_undercity() -> bool:
	if not reach_upper_city() or not walk("north", 11) or not interact("z1_inner_checkpoint"):
		return false
	_seed_next_roll(20)
	if not _choose("answer") or not _choose("submit") or not interact("z1_inner_door"):
		return false
	if not expect_room("z2_vat_gardens", "z2_room") or not walk("east", 2) or not interact("z2_to_z3"):
		return false
	if not expect_room("z3_passage", "z3_room") or not walk("north") or not interact("z3_to_z4"):
		return false
	return expect_room(ZONE, "z4_room")

func _explore_market() -> bool:
	expect(not dispatch("interact", {"option": "z4_tract"}), "the tract cannot be read from the stairs")
	if not walk("east", 2) or not walk("north") or not interact("z4_tract"):
		return false
	expect(state().flags.has("z4_tract_seen"), "the tract is recorded")
	expect(not dispatch("interact", {"option": "z4_tract"}), "the tract cannot be read twice")
	if not walk("south") or not walk("east", 2) or not interact("z4_to_market") or not expect_room(ZONE, "z4_market"):
		return false
	if not walk("east", 2) or not walk("south") or not interact("z4_camp_fire"):
		return false
	expect(session._checkpoint.get("map") == "z4_market", "the market camp saves a checkpoint")
	if not walk("north", 2) or not interact("z4_witness") or not _story("dialogue", "z4_witness"):
		return false
	var witness: Dictionary = state().party[state().context.actor]
	for hero: Dictionary in state().party:
		expect(witness.humanism >= hero.humanism, "the witness addresses the highest Humanism")
	if not _choose("z4_witness_listen") or not _choose("z4_witness_acknowledge"):
		return false
	expect(state().flags.has("z4_witness_heard"), "the witness's testimony is recorded")
	if not walk("east", 3) or not interact("z4_merchant") or not _story("dialogue", "z4_merchant"):
		return false
	var actor: int = state().context.actor
	var before: Dictionary = state().party[actor].items
	if not _choose("z4_trade_ration"):
		return false
	var after: Dictionary = state().party[actor].items
	expect(after.get("ration", 0) == before.get("ration", 0) - 1, "the merchant takes one ration")
	expect(after.get("scrap", 0) == before.get("scrap", 0) + 1, "the merchant pays one scrap")
	expect(not dispatch("choose", {"option": "z4_trade_ration"}, actor), "a completed trade offer cannot be used twice")
	if not _choose("z4_ask_refaits") or not _choose("z4_refaits_back") or not _choose("z4_trade_oil"):
		return false
	after = state().party[actor].items
	expect(after.get("oil", 0) == before.get("oil", 0) + 1 and after.get("scrap", 0) == before.get("scrap", 0),
		"the second trade buys oil with the scrap")
	return _choose("z4_merchant_leave")

func _visit_workshop() -> bool:
	if not walk("west") or not walk("north") or not interact("z4_market_to_workshop"):
		return false
	if not expect_room(ZONE, "z4_workshop") or not walk("north", 3) or not interact("z4_grafter_event"):
		return false
	if not _story("special", "z4_grafter_offer"):
		return false
	var actor: int = state().context.actor
	var before: Dictionary = state().party[actor]
	for hero: Dictionary in state().party:
		expect(before.humanism <= hero.humanism, "the offer addresses the lowest Humanism")
	if not _choose("z4_leave_workshop") or not interact("z4_grafter_event") or not _story("special", "z4_grafter_offer"):
		return false
	if not _choose("z4_refuse_graft"):
		return false
	var after: Dictionary = state().party[actor]
	expect(after.implants == before.implants and after.humanism == mini(before.humanism + 3, before.humanism_max),
		"refusal preserves the arm and restores Humanism")
	expect(state().flags.has("z4_grafter_offer_done"), "the graft offer is resolved")
	if not walk("south", 3) or not interact("z4_workshop_to_market"):
		return false
	return expect_room(ZONE, "z4_market")

func _meet_pack() -> bool:
	if not walk("south", 2) or not walk("east", 4) or not interact("z4_market_to_alley"):
		return false
	if not expect_room(ZONE, "z4_alley"):
		return false
	expect(state().mist.dark and is_equal_approx(state().mist.density, 0.78), "the unlit alley starts in deep mist")
	if not walk("east", 2) or not interact("z4_pack_bones") or not walk("east", 3):
		return false
	if not _story("special", "z4_the_pack"):
		return false
	expect(state().context.clues.has("z4_bones_clue"), "the alley's bones are carried into the encounter")
	if not _choose("z4_pack_pass") or not walk("west") or not walk("east") or not _story("special", "z4_the_pack"):
		return false
	var paid := 0
	for hero: Dictionary in state().party:
		for _ration in range(int(hero.items.get("ration", 0))):
			if paid == 3:
				break
			if not command("choose", {"option": "z4_feed"}, hero.slot):
				return false
			paid += 1
			expect(state().party[hero.slot].items.ration == hero.items.ration - (1 + _ration), "feeding consumes one ration")
	return expect(paid == 3 and state().mode == "map" and state().flags.has("z4_the_pack_done"),
		"three rations resolve the pack peacefully")

func _explore_den() -> bool:
	if not walk("east", 3) or not interact("z4_alley_to_den") or not expect_room(ZONE, "z4_den"):
		return false
	if not walk("east", 2) or not interact("z4_gang_event") or not _story("combat", "z4_gang_enforcer"):
		return false
	expect(state().context.foe.zones.has("right_arm"), "the enforcer's crowbar arm is targetable")
	_seed_next_roll(20)
	if not fight("talk", "z4_gang_negotiate"):
		return false
	if not expect(state().mode == "map" and state().flags.has("z4_gang_enforcer_done"), "negotiation ends combat"):
		return false
	if not walk("north") or not walk("east", 3) or not interact("z4_bandit_event") or not _story("dialogue", "z4_old_bandit"):
		return false
	if not _choose("z4_bandit_ask") or not _choose("z4_bandit_acknowledge"):
		return false
	expect(state().flags.has("z4_bandit_confessed"), "the old bandit's confession is recorded")
	if not walk("east") or not walk("south", 2):
		return false
	expect(not dispatch("interact", {"option": "z4_den_mark"}), "the secret is not available before investigating")
	if not interact("z4_den_stash") or not walk("south") or not interact("z4_den_mark"):
		return false
	if not expect(state().flags.has("z4_den_mark_seen"), "investigation exposes the hidden mark"):
		return false
	return walk("north", 3)

func _story(mode: String, id: String) -> bool:
	var current := state()
	return expect(current.mode == mode and current.context.get("id") == id, "entered %s %s" % [mode, id])

func _choose(option: String) -> bool:
	return command("choose", {"option": option}, state().context.actor)

func _seed_next_roll(value: int) -> void:
	for seed_value in range(100):
		if Dice.new(seed_value).die(20) == value:
			session._dice = Dice.new(seed_value)
			return
