extends "res://systems/tests/gates_route.gd"

const Dice = preload("res://systems/dice.gd")
const Cutscene = preload("res://systems/cutscene.gd")
const ZONE := "z10_docks"


func run_zone() -> void:
	_sluice_kills()
	_talk_the_warden_down()
	_wade_without_oil()
	_full_route()


func _full_route() -> void:
	if not _reach_docks():
		return
	expect(use("z10_tide_mark"), "read the tide mark")
	if not use("z10_stair_to_quay") or not expect_room(ZONE, "z10_quay"):
		return
	expect(state().mist.dark or not state().mist.sources.is_empty(), "the quay has scarce light")
	expect(not dispatch("interact", {"option": "z10_quay_to_pontoon"}), "the pontoon stays closed in the dark")
	if not use("z10_camp") or not use("z10_timetable") or not use("z10_ribbon"):
		return
	expect(session._checkpoint.get("map") == "z10_quay", "the quay camp saves")
	if not _beat("z10_porter_event", "z10_drowned_porter"):
		return
	if not use("z10_quay_to_warehouse") or not _beat("z10_net_event", "z10_net_mender"):
		return
	var oil := _party_count("oil")
	if not use("z10_bales") or not say("z10_bales_oil"):
		return
	expect(_party_count("oil") == oil + 1, "the warehouse gives back one oil")
	if not use("z10_warehouse_to_sluice") or not _beat("z10_eel_event", "z10_lamp_eel"):
		return
	if not _beat("z10_crab_event", "z10_mooring_crab") or not use("z10_sluice_warning"):
		return
	if not use("z10_punitive_sluice") or not say("z10_sluice_leave"):
		return
	if not use("z10_sluice_to_warehouse") or not use("z10_warehouse_to_quay"):
		return
	oil = _party_count("oil")
	var holder := 0
	for hero: Dictionary in state().party:
		if hero.items.get("oil", 0) > 0:
			holder = hero.slot
	if not use("z10_signal_lamp"):
		return
	session._state.context.actor = holder
	if not say("z10_lamp_oil"):
		return
	expect(state().flags.has("z10_lamp_lit") and _party_count("oil") == oil - 1, "the lamp costs one oil")
	if not use("z10_quay_to_pontoon") or not expect_room(ZONE, "z10_pontoon"):
		return
	expect(not dispatch("interact", {"option": "z10_pontoon_to_cabin"}), "the curfew bars the cabin")
	if not approach("z10_warden_event") or not expect(state().mode == "combat", "the warden stops the party"):
		return
	Autoplayer.fight(session)
	if not expect(state().mode == "map" and state().flags.has("z10_curfew_warden_done"), "beat the warden"):
		return
	_hear_ferrywoman()
	if not use("z10_register"):
		return
	expect(not state().flags.has("z7_three_versions_gathered"), "the fourth version does not gather the three")
	if use("z10_cabin_to_pontoon") and use("z10_pontoon_to_quay") and use("z10_quay_to_stair") and use("z10_stair_to_z4"):
		expect_room("z4_undercity", "z4_room")
		_acknowledge_at_medusa()


func _acknowledge_at_medusa() -> void:
	session._place("z7_archive")
	session._stories.open_dialogue("z7_medusa_fragment")
	for option: String in ["z7_read_testimony", "z7_compare_vision", "z7_hear_docks_version"]:
		if not say(option): return
	expect(state().context.node == "z7_docks_version" and not state().flags.has("z7_three_versions_gathered"),
		"the fourth account is acknowledged without gathering the three versions")
	if not say("z7_return_from_docks_version") or not say("z7_gather_versions"): return
	expect(state().flags.has("z7_three_versions_gathered"), "normal gathering remains available after the optional account")


func _hear_ferrywoman() -> void:
	if not use("z10_pontoon_to_cabin") or not expect_room(ZONE, "z10_cabin") or not use("z10_ferrywoman"):
		return
	for option: String in ["z10_ferry_ask", "z10_ferry_listen", "z10_ferry_keep", "z10_ferry_truth"]:
		if not say(option):
			return
	expect(state().mode == "map" and state().flags.has("z10_fourth_version"), "the fourth version is kept")
	expect(not dispatch("interact", {"option": "z10_ferrywoman"}), "the testimony is heard once")


func _talk_the_warden_down() -> void:
	if not _reach_docks() or not use("z10_stair_to_quay") or not use("z10_ribbon"):
		return
	if not _cross_by_wading() or not approach("z10_warden_event"):
		return
	if not expect(state().mode == "combat", "meet the warden"):
		return
	if not _act("warden_hour") or not _act("warden_ribbon"):
		return
	expect(fight("spare"), "spare the warden")
	expect(state().mode == "map" and state().flags.has("z10_curfew_warden_spared")
		and state().flags.has("z10_curfew_lifted"), "the talk fight ends without a death")
	_hear_ferrywoman()


func _wade_without_oil() -> void:
	if not _reach_docks() or not use("z10_stair_to_quay"):
		return
	for hero: Dictionary in session._state.party:
		hero.items.erase("oil")
	if not _reach_the_lamp():
		return
	expect(not dispatch("choose", {"option": "z10_lamp_oil"}, state().context.actor), "no oil, no lamp")
	var before: int = state().party[0].humanism
	expect(say("z10_lamp_wade"), "wading is always possible")
	expect(state().party[0].humanism < before, "wading in the dark costs Humanism")


func _sluice_kills() -> void:
	expect(Cutscene.has_cutscene("z10_sluice_death"), "the sluice cutscene exists")
	expect(Cutscene.validate(Cutscene.get_cutscene("z10_sluice_death")).is_empty(), "the sluice cutscene is valid")
	if not spawn_solo():
		return
	session._place("z10_sluice", [8, 3])
	if not interact("z10_punitive_sluice"):
		return
	expect(say("z10_sluice_dive") and state().mode == "defeat", "diving under the grate ends the run")


func _reach_docks() -> bool:
	if not reach_upper_city() or not walk("north", 11) or not interact("z1_inner_checkpoint"):
		return false
	_seed_next_roll(20)
	if not say("answer") or not say("submit") or not interact("z1_inner_door"):
		return false
	if not walk("east", 2) or not interact("z2_to_z3") or not walk("north") or not interact("z3_to_z4"):
		return false
	return use("z4_to_z10") and expect_room(ZONE, "z10_stair")


func _cross_by_wading() -> bool:
	return _reach_the_lamp() and say("z10_lamp_wade") and use("z10_quay_to_pontoon")


func _reach_the_lamp() -> bool:
	if not approach("z10_signal_lamp"):
		return false
	if state().mode == "combat":
		expect(state().context.id == "z10_drowned_porter", "the porter ambushes in the dark")
		Autoplayer.fight(session)
		if not approach("z10_signal_lamp"):
			return false
	return interact("z10_signal_lamp")


func _beat(event: String, enemy: String) -> bool:
	if not approach(event):
		return false
	if state().mode == "map" and not interact(event):
		return false
	if not expect(state().mode == "combat" and state().context.id == enemy, "fight " + enemy):
		return false
	Autoplayer.fight(session)
	return expect(state().mode == "map" and state().flags.has(enemy + "_done"), "win against " + enemy)


func _act(id: String) -> bool:
	while state().mode == "combat":
		if fight("talk", id):
			return true
		if not fight("guard"):
			break
	return expect(false, "talk act " + id)


func _party_count(item: String) -> int:
	var total := 0
	for hero: Dictionary in state().party:
		total += int(hero.items.get(item, 0))
	return total


func _seed_next_roll(value: int) -> void:
	for seed_value in range(100):
		if Dice.new(seed_value).die(20) == value:
			session._dice = Dice.new(seed_value)
			return
