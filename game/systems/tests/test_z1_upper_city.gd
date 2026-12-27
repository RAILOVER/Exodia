extends "res://systems/tests/gates_route.gd"

const Dice = preload("res://systems/dice.gd")
const ZoneCatalog = preload("res://systems/zone_catalog.gd")

func run_zone() -> void:
	_fleeing_a_side_patrol_passes_only_that_placement()
	_fleeing_the_plaza_patrol_spares_no_other()
	_return_to_guardroom()
	_explore_to_gardens()

func _fleeing_a_side_patrol_passes_only_that_placement() -> void:
	if not spawn_solo() or not expect(_ambushed("z1_west_arcade", "z1_arcade_patrol"), "the arcade patrol ambushes in the dark"):
		return
	if not expect(Autoplayer.flee(session) and state().mode == "map", "flee the arcade patrol"):
		return
	expect(not _ambushed("z1_west_arcade", "z1_arcade_patrol"), "the escaped patrol does not restart in the dark")
	expect(_ambushed("z1_watch_post", "z1_watch_patrol"), "an untouched patrol still ambushes")

func _fleeing_the_plaza_patrol_spares_no_other() -> void:
	if not spawn_solo():
		return
	session._place("z1_upper_city", [4, 11], [])
	if not interact("z1_patrol") or not expect(Autoplayer.flee(session) and state().mode == "map", "flee the plaza patrol"):
		return
	expect(_ambushed("z1_west_arcade", "z1_arcade_patrol"), "the arcade patrol still ambushes after the plaza escape")

func _ambushed(room: String, id: String) -> bool:
	var event: Dictionary = session._data.rooms[room].events.filter(
		func(candidate: Dictionary) -> bool: return candidate.id == id)[0]
	session._place(room, [event.x, event.y + 1], [])
	for hero: Dictionary in session._state.party:
		hero.torch_ticks = 0
		hero.lantern_ticks = 0
	session._refresh_mist()
	session._contact_events(session._state.mist)
	return state().mode == "combat" and state().context.completion == ZoneCatalog.done_flag(event, "enemy")

func _return_to_guardroom() -> void:
	if not reach_upper_city():
		return
	if not walk("north", 1) or not interact("z1_first_instruction"):
		return
	var speaker: int = state().context.actor
	if not command("choose", {"option": "answer"}, speaker) or not command("choose", {"option": "ask"}, speaker):
		return
	expect(state().mode == "map" and state().flags.has("LORE_Z1_PNJ_01"), "hear the Fidèle's testimony")
	expect(not dispatch("interact", {"option": "z1_inner_door"}), "reject an out-of-range exit")
	if walk("south", 2) and interact("z1_back_to_gates"):
		expect_room("z0_gates", "z0_guardroom")

func _explore_to_gardens() -> void:
	if not reach_upper_city() or not walk("north", 5) or not walk("west", 8):
		return
	if not interact("z1_to_west_arcade") or not expect_room("z1_upper_city", "z1_west_arcade"):
		return
	if not walk("west", 4) or not interact("z1_refugee_event"):
		return
	if not expect(state().mode == "dialogue" and state().context.actor == 2, "the refugee addresses the confessor"):
		return
	var supplies: Dictionary = state().party[2].items
	var ration := {"option": "z1_refugee_give_ration"}
	expect(not dispatch("choose", ration, 0), "the leader cannot answer for the confessor")
	if not command("choose", {"option": "z1_refugee_ask_city"}, 2) \
			or not command("choose", {"option": "z1_refugee_return"}, 2) or not command("choose", ration, 2):
		return
	expect(state().flags.has("z1_refugee_helped") and state().party[2].items.scrap == supplies.get("scrap", 0) + 2
		and state().party[2].items.ration == supplies.ration - 1, "sharing a ration gives scrap and a warning")
	expect(not dispatch("interact", {"option": "z1_refugee_event"}), "the refugee cannot be rewarded twice")
	if not _visit_watch_post() or not walk("south", 5) or not walk("east", 7):
		return
	if not interact("z1_arcade_to_plaza") or not walk("north", 2) or not walk("east", 16) or not walk("south", 2):
		return
	if not interact("z1_to_east_promenade") or not expect_room("z1_upper_city", "z1_east_promenade"):
		return
	if not walk("east", 7) or not walk("north", 4) or not interact("z1_propaganda_wall") or not walk("north"):
		return
	if not _visit_toll_annex() or not walk("south", 5) or not walk("west", 7):
		return
	if not interact("z1_promenade_to_plaza") or not walk("north", 2) or not walk("west", 8) or not walk("north", 4):
		return
	expect(not dispatch("interact", {"option": "z1_inner_door"}), "the gardens stay locked until the Péager is resolved")
	if not interact("z1_inner_checkpoint") or not expect(state().mode == "special", "meet the Péager"):
		return
	expect(state().context.clues.has("eyes"), "the annex discovery reveals a Péager clue")
	for _step in range(2):
		_set_d20(20)
		if not command("choose", {"option": "rules"}):
			return
	if not expect(state().mode == "map" and state().flags.has("z1_tollkeeper_done"), "obtain non-lethal clearance"):
		return
	if interact("z1_inner_door"):
		expect_room("z2_vat_gardens", "z2_room")

func _visit_watch_post() -> bool:
	if not walk("west", 3) or not walk("north", 5) or not interact("z1_arcade_to_watch"):
		return false
	if not expect_room("z1_upper_city", "z1_watch_post"):
		return false
	expect(state().mist.dark and is_equal_approx(state().mist.density, 0.72), "the watch post starts in deep mist")
	if not command("light", {"option": "toggle_fixed", "target": "z1_watch_lamp"}):
		return false
	expect(not state().mist.dark, "the watch lamp lights the arrival tile")
	if not walk("east", 5) or not walk("north", 7) or not interact("z1_watch_locker"):
		return false
	if not expect(state().mode == "dialogue" and state().context.actor == 1, "the locker addresses the highest Intelligence"):
		return false
	var supplies: Dictionary = state().party[1].items
	_set_d20(2)
	if not command("choose", {"option": "z1_locker_technology"}, 1):
		return false
	expect(state().mode == "dialogue" and not state().flags.has("z1_locker_opened"), "a failed check does not open the locker")
	_set_d20(20)
	if not command("choose", {"option": "z1_locker_athletics"}, 1):
		return false
	expect(state().flags.has("z1_locker_opened") and state().party[1].items.scrap == supplies.get("scrap", 0) + 2
		and state().party[1].items.ration == supplies.ration + 1, "the locker yields maintenance supplies once")
	return walk("south", 7) and walk("west", 5) and interact("z1_watch_to_arcade")

func _visit_toll_annex() -> bool:
	if not interact("z1_promenade_to_annex") or not expect_room("z1_upper_city", "z1_toll_annex"):
		return false
	if not walk("west", 4) or not walk("north", 6) or not interact("z1_glass_eyes_bodies"):
		return false
	expect(state().flags.has("z1_glass_eyes_clue"), "discover the identical glass eyes in the annex")
	return walk("south", 6) and walk("east", 4) and interact("z1_annex_to_promenade")

func _set_d20(face: int) -> void:
	for seed_value in range(100):
		if Dice.new(seed_value).die(20) == face:
			session._dice = Dice.new(seed_value)
			return
	expect(false, "find a deterministic d20 result")
