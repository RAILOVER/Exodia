extends "res://systems/tests/gates_route.gd"

const Dice = preload("res://systems/dice.gd")
const ZONE := "z2_vat_gardens"

func run_zone() -> void:
	if not _reach_gardens() or not _explore_forecourt() or not _explore_nave():
		return
	if not _spare_caretaker() or not _explore_conservatory() or not _explore_basins():
		return
	if walk("north", 3) and walk("east", 2) and interact("z2_to_z3"):
		expect_room("z3_passage", "z3_room")

func _reach_gardens() -> bool:
	if not reach_upper_city() or not walk("north", 11) or not interact("z1_inner_checkpoint"):
		return false
	if not _seed_roll(20) or not command("choose", {"option": "answer"}) \
			or not command("choose", {"option": "submit"}):
		return false
	return interact("z1_inner_door") and expect_room(ZONE, "z2_room")

func _explore_forecourt() -> bool:
	if not walk("east", 3) or not walk("south", 2) or not interact("z2_entry_terminal"):
		return false
	if not expect(state().flags.has("LORE_Z2_TRM_01"), "record the tank register") \
			or not expect(not dispatch("interact", {"option": "z2_entry_terminal"}), "register is discovered once"):
		return false
	if not walk("west", 4) or not interact("z2_camp") \
			or not expect(state().last_event.type == "checkpoint", "camp saves the route"):
		return false
	return walk("east") and walk("north", 3) and interact("z2_entry_plaque") \
		and walk("north", 2) and interact("z2_to_nave") and expect_room(ZONE, "z2_nave")

func _explore_nave() -> bool:
	if not _escape_vat():
		return false
	if not walk("west", 2) or not walk("north", 3) or not walk("west") or not interact("z2_awakened_sleeper"):
		return false
	var speaker: int = state().context.actor
	if not expect(state().mode == "dialogue" and state().party[speaker].class_id == "confessor", "the sleeper addresses the Confessor"):
		return false
	if not expect(not dispatch("choose", {"option": "z2_sleeper_comfort"}, (speaker + 1) % 3), "a witness cannot answer for the Confessor"):
		return false
	if not command("choose", {"option": "z2_sleeper_comfort"}, speaker) \
			or not command("choose", {"option": "z2_sleeper_stay"}, speaker) \
			or not expect(state().flags.has("LORE_Z2_PNJ_01"), "hear the sleeper's testimony"):
		return false
	if not walk("north") or not walk("east", 7) or not interact("z2_nave_vision_note") \
			or not expect(state().flags.has("LORE_Z2_VIS_01"), "record the fractured vision"):
		return false
	if not walk("west", 4) or not walk("north", 3):
		return false
	if state().mode == "map" and not interact("z2_nave_watcher"):
		return false
	if not _defeat_emergent():
		return false
	return walk("south", 3) and walk("east", 6) and interact("z2_nave_to_nursery") \
		and expect_room(ZONE, "z2_nursery")

func _escape_vat() -> bool:
	var current := state()
	if not expect(current.mode == "vat" and current.context.id == "z2_great_vat" \
			and current.context.phase == "call" and current.context.isolated, "S3 begins with a private call"):
		return false
	var target: int = current.context.actor
	for hero: Dictionary in current.party:
		if not expect(current.party[target].humanism <= hero.humanism, "the vat seeks the lowest Humanism"):
			return false
	if not expect(not dispatch("vat", {"option": "resist"}, (target + 1) % 3), "a witness cannot answer the call"):
		return false
	if not _seed_roll(2, 2) or not command("vat", {"option": "resist"}, target) \
			or not expect(state().context.phase == "charmed", "failing the call charms the target"):
		return false
	for _round in range(2):
		if not _seed_roll(2, 2) or not command("vat", {"option": "resist"}, target) or not _witnesses_wait(target):
			return false
	current = state()
	if not expect(current.context.phase == "inside" and current.context.glass_hp == 16, "enter the great vat"):
		return false
	var before: Dictionary = current.party[target]
	if not command("vat", {"option": "stay"}, target) or not _witnesses_wait(target):
		return false
	var drained: Dictionary = state().party[target]
	if not expect(drained.hp == maxi(1, before.hp - 2) and drained.humanism == maxi(0, before.humanism - 3),
			"an inside turn drains life and Humanism"):
		return false
	return _seed_roll(20) and command("vat", {"option": "wake"}, target) \
		and expect(state().mode == "map" and state().flags.has("z2_great_vat_done"), "wake and return to the cordée")

func _witnesses_wait(target: int) -> bool:
	for slot in range(3):
		if slot != target and not command("vat", {"option": "wait"}, slot):
			return false
	return true

func _defeat_emergent() -> bool:
	var current := state()
	if not expect(current.mode == "combat" and current.context.id == "z2_vat_emergent" \
			and current.context.foe.zones.has("right_arm"), "the Émergé starts combat with targetable limbs"):
		return false
	var leader: int = current.leader
	var bandages := int(current.party[leader].items.get("bandage", 0))
	for _turn in range(60):
		current = state()
		if current.mode != "combat":
			break
		var context: Dictionary = current.context
		var hero: Dictionary = current.party[context.order[context.index]]
		if not (fight("swap") if hero.rank == "back" and not context.swapped else
				fight("guard") if hero.rank == "back" else fight("attack", "torso")):
			return false
	current = state()
	return expect(current.mode == "map" and current.flags.has("z2_vat_emergent_done")
		and int(current.party[leader].items.get("bandage", 0)) == bandages + 1, "defeat the Émergé and receive its loot")

func _spare_caretaker() -> bool:
	if not walk("east", 5) or not interact("z2_caretaker_event"):
		return false
	var current := state()
	if not expect(current.mode == "special" and current.context.id == "z2_vat_caretaker"
			and current.context.clues.has("z2_caretaker_breath"), "approach the Gardienne with the vision clue"):
		return false
	var speaker: int = current.context.actor
	if not command("choose", {"option": "z2_caretaker_lower_voice"}, speaker) \
			or not expect(state().context.tracks.z2_soothe == 1, "lowering the voice advances the soothe track") \
			or not command("choose", {"option": "z2_caretaker_follow_rhythm"}, speaker) \
			or not expect(state().mode == "map" and state().flags.has("z2_caretaker_calmed"), "spare the Gardienne without combat"):
		return false
	return walk("west", 4) and interact("z2_nursery_to_nave") and expect_room(ZONE, "z2_nave")

func _explore_conservatory() -> bool:
	if not walk("west", 12) or not interact("z2_nave_to_conservatory") or not expect_room(ZONE, "z2_conservatory"):
		return false
	if not walk("west", 6) or not interact("z2_conservatory_sleeper") \
			or not expect(state().flags.has("z2_smiling_sleeper"), "see the sleeper close his eyes"):
		return false
	return walk("east", 5) and interact("z2_conservatory_to_nave") and expect_room(ZONE, "z2_nave") \
		and walk("east", 6) and walk("south", 4) and interact("z2_nave_to_entry") and expect_room(ZONE, "z2_room")

func _explore_basins() -> bool:
	if not walk("south", 6) or not interact("z2_to_basins") or not expect_room(ZONE, "z2_basins"):
		return false
	var valve := {"option": "toggle_fixed", "target": "z2_basin_valve_west"}
	if not expect(not dispatch("light", valve), "a distant valve cannot be toggled"):
		return false
	if not walk("south", 4) or not walk("west", 4) \
			or not expect(state().mist.dark, "the unlit basin obscures the party") \
			or not command("light", valve) or not expect(not state().mist.dark, "the green valve clears the mist"):
		return false
	if not walk("south", 3) \
			or not expect(not dispatch("interact", {"option": "z2_basin_cache"}), "the cache is hidden before inspection") \
			or not interact("z2_basin_secret") or not interact("z2_basin_cache"):
		return false
	var current := state()
	var speaker: int = current.context.actor
	var before: Dictionary = current.party[speaker].items
	if not command("choose", {"option": "z2_cache_collect"}, speaker):
		return false
	current = state()
	var after: Dictionary = current.party[speaker].items
	if not expect(current.flags.has("z2_drain_cache_taken") and int(after.get("ration", 0)) == int(before.get("ration", 0)) + 1
			and int(after.get("bandage", 0)) == int(before.get("bandage", 0)) + 1, "take the hidden maintenance supplies"):
		return false
	return walk("north", 3) and walk("east", 4) and walk("north", 3) \
		and interact("z2_basins_to_entry") and expect_room(ZONE, "z2_room")

func _seed_roll(first: int, second: int = 0) -> bool:
	for seed_value in range(10000):
		var sample := Dice.new(seed_value)
		if sample.die(20) == first and (second == 0 or sample.die(20) == second):
			session._dice = Dice.new(seed_value)
			return true
	return expect(false, "find a deterministic seed for the requested roll")
