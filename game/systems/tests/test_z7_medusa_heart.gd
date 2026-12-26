extends "res://systems/tests/test_alpha_chain.gd"

func run_zone() -> void:
	super.run_zone()
	if not expect_room("z7_medusa_heart", "z7_room"):
		return
	if not interact("z7_entry_camp") or not expect(state().last_event.type == "checkpoint", "the sas provides a checkpoint"):
		return
	if not walk("east", 4) or not walk("south") or not interact("z7_entry_cache") or not choose("z7_collect_cache"):
		return
	if not expect(state().flags.has("z7_entry_supplies_done"), "the supplies can only be collected once"):
		return
	if not walk("north") or not walk("west", 4):
		return
	if not command("interact", {"option": "z7_entry_camp", "method": "rest"}):
		return
	for slot in range(3):
		if not command("interact", {"option": "z7_entry_camp", "method": "anchor"}, slot):
			return
	if not walk("east", 5) or not interact("z7_to_conduit"):
		return
	if not expect_room("z7_medusa_heart", "z7_conduit") or not command("light", {"option": "toggle_fixed", "target": "z7_conduit_lamp"}):
		return
	if not walk("east", 3) or not interact("z7_wire_vessel_evt"):
		return
	if not defeat_enemy("z7_wire_vessel") or not expect(state().flags.has("z7_wire_vessel_done"), "the conduit fight is cleared"):
		return
	if not walk("east") or not walk("north", 2) or not interact("z7_conduit_to_archive"):
		return
	if not expect_room("z7_medusa_heart", "z7_archive") or not walk("north", 2) or not interact("z7_vision_key_evt"):
		return
	if not choose("z7_watch_key") or not choose("z7_hear_prayer") or not choose("z7_understand_key"):
		return
	if not expect(state().flags.has("z7_exodia_understood"), "S8 reveals the role of Exodia"):
		return
	if not walk("east", 2):
		return
	expect(not dispatch("interact", {"option": "z7_three_truths_evt"}), "the third version is missing before S9")
	if not walk("west", 2) or not walk("south") or not interact("z7_archive_to_conduit"):
		return
	if not walk("south", 4) or not walk("east", 3) or not interact("z7_conduit_to_antechamber"):
		return
	if not expect_room("z7_medusa_heart", "z7_antechamber") or not walk("north") or not walk("east"):
		return
	if not interact("z7_vision_embrace_evt") or not choose("z7_watch_embrace") or not choose("z7_hold_gaze") or not choose("z7_leave_vision"):
		return
	if not expect(state().flags.has("z7_scene_s9_embrace_done"), "S9 is witnessed by the party"):
		return
	if not walk("east", 2) or not interact("z7_whisperer_evt"):
		return
	if not expect(state().mode == "special", "the echo begins a non-lethal encounter") or not choose("z7_leave_echo"):
		return
	if not expect(not state().flags.has("z7_the_whisperer_done"), "leaving does not open the sanctuary") or not interact("z7_whisperer_evt"):
		return
	if not choose("z7_listen_echo") or not choose("z7_listen_echo"):
		return
	if not expect(state().mode == "map" and state().flags.has("z7_the_whisperer_done"), "listening quiets the echo"):
		return
	if not walk("west", 3) or not walk("south") or not interact("z7_ante_to_conduit"):
		return
	if not walk("west", 3) or not walk("north", 4) or not interact("z7_conduit_to_archive"):
		return
	if not walk("north", 2) or not walk("east", 2) or not interact("z7_three_truths_evt"):
		return
	if not choose("z7_read_testimony") or not choose("z7_compare_vision") or not choose("z7_gather_versions"):
		return
	if not expect(state().flags.has("z7_three_versions_gathered"), "the three sources were compared"):
		return
	if not walk("west", 2) or not walk("south") or not interact("z7_archive_to_conduit"):
		return
	if not walk("south", 4) or not walk("east", 3) or not interact("z7_conduit_to_antechamber"):
		return
	if not walk("north") or not walk("east", 6) or not interact("z7_ante_to_sanctum"):
		return
	if not expect_room("z7_medusa_heart", "z7_sanctum") or not walk("north", 2) or not interact("z7_s10_embrace_evt"):
		return
	var target: int = state().context.actor
	for hero: Dictionary in state().party:
		if hero.hp > 0:
			expect(state().party[target].humanism <= hero.humanism, "S10 addresses the most vulnerable standing hero")
	if not choose("z7_hear_offer"):
		return
	expect(not dispatch("choose", {"option": "z7_become_relay"}, target), "an unbroken envoy cannot become the relay")
	expect(state().party[target].humanism >= 50, "the addressed envoy preserved Humanism (%d)" % state().party[target].humanism)
	if not choose("z7_remain_human"):
		return
	expect(state().mode == "map" and state().flags.has("z7_ending_remain_human"), "S10 ends by remaining human")
	expect(not state().flags.has("z7_demon_challenged"), "the non-lethal ending does not start a boss fight")

func choose(id: String) -> bool:
	var context: Dictionary = state().context
	return expect(context.has("actor"), "the story has an addressed envoy") and command("choose", {"option": id}, context.actor)

func defeat_enemy(id: String) -> bool:
	if not expect(state().mode == "combat" and state().context.get("id") == id, "combat begins against " + id):
		return false
	for _turn in range(100):
		var current := state()
		if current.mode != "combat":
			break
		var context: Dictionary = current.context
		var hero: Dictionary = current.party[context.order[context.index]]
		if not (fight("swap") if hero.rank == "back" and not context.swapped else
				fight("guard") if hero.rank == "back" else fight("attack", "torso")):
			return false
	return expect(state().mode == "map", "win against " + id + " through combat commands")
