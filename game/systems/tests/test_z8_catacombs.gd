extends "res://systems/tests/gates_route.gd"

const Dice = preload("res://systems/dice.gd")
const ZONE := "z8_catacombs"

func run_zone() -> void:
	if not _enter_catacombs() or not _spare_gleaner():
		return
	if not _rest_and_provoke_gravedigger() or not _cross_gutter():
		return
	if not _soothe_sleeper() or not _burn_porter():
		return
	_climb_back_and_drink()

func _roll_next(natural: int) -> void:
	for seed_value in range(400):
		if Dice.new(seed_value).die(20) == natural:
			session._dice = Dice.new(seed_value)
			return
	expect(false, "no seed rolls %d" % natural)

## The thick mist lets enemies jump the party before it can act.
func _meet(event: String, enemy: String) -> bool:
	if not approach(event) or (state().mode == "map" and not interact(event)):
		return false
	return expect(state().mode == "combat" and state().context.id == enemy, "meet " + enemy)

func _enter_catacombs() -> bool:
	if not reach_upper_city() or not walk("north", 11) or not interact("z1_inner_checkpoint"):
		return false
	_roll_next(20)
	if not say("answer") or not say("submit"):
		return false
	if not interact("z1_inner_door") or not walk("east", 2) or not interact("z2_to_z3"):
		return false
	if not use("z3_to_alcove") or not use("z3_to_drain"):
		return false
	return (expect(not dispatch("interact", {"option": "z3_to_catacombs"}), "the hatch is out of reach from the drain entrance")
		and use("z3_to_catacombs") and expect_room(ZONE, "z8_chute"))

func _spare_gleaner() -> bool:
	if not use("z8_fallen_tags") or not use("z8_chute_to_ossuary") or not expect_room(ZONE, "z8_ossuary"):
		return false
	if not use("z8_tag_wall") or not _meet("z8_gleaner_evt", "z8_tag_gleaner"):
		return false
	expect(not dispatch("combat", {"option": "spare"}, state().context.order[state().context.index]), "no mercy before listening")
	if not fight("talk", "z8_show_wrist"):
		return false
	_roll_next(20)
	if not fight("talk", "z8_return_tags") or not fight("spare"):
		return false
	return expect(state().mode == "map" and state().flags.has("z8_gleaner_spared"), "the gleaner is spared")

func _rest_and_provoke_gravedigger() -> bool:
	if not use("z8_ossuary_to_vigil") or not expect_room(ZONE, "z8_vigil") or not use("z8_camp"):
		return false
	expect(session._checkpoint.get("map") == "z8_vigil", "the camp saves a catacomb checkpoint")
	if not use("z8_gravedigger") or not expect(state().mode == "dialogue", "the gravedigger talks first"):
		return false
	if not say("z8_ask_vats"):
		return false
	_roll_next(20)
	if not say("z8_see_wrist"):
		return false
	expect(state().mode == "dialogue" and state().context.node == "z8_digger_wrist", "the wrist opens the hidden branch")
	if not say("z8_strike_first"):
		return false
	if not expect(state().mode == "combat" and state().context.id == "z8_gravedigger", "the dialogue hides a fight"):
		return false
	Autoplayer.fight(session)
	return (expect(state().mode == "map" and state().flags.has("z8_digger_done"), "the gravedigger falls")
		and use("z8_vigil_to_ossuary"))

func _cross_gutter() -> bool:
	if not use("z8_ossuary_to_gutter") or not expect_room(ZONE, "z8_gutter") or not use("z8_sump_clue"):
		return false
	if not _meet("z8_sac_evt", "z8_drain_sac"):
		return false
	Autoplayer.fight(session)
	return expect(state().mode == "map" and state().flags.has("z8_drain_sac_done"), "the drain sac bursts")

func _soothe_sleeper() -> bool:
	if not use("z8_gutter_to_niches") or not expect_room(ZONE, "z8_niches") or not use("z8_niche_names"):
		return false
	if not use("z8_unwoken_evt") or not expect(state().mode == "special" and state().context.id == "z8_unwoken", "meet the sleeper"):
		return false
	if not say("z8_leave_bed"):
		return false
	expect(state().mode == "map" and not state().flags.has("z8_unwoken_done"), "she can be left asleep")
	if not use("z8_unwoken_evt") or not say("z8_say_name"):
		return false
	_roll_next(20)
	return (say("z8_hum")
		and expect(state().mode == "map" and state().flags.has("z8_unwoken_released"), "the sleeper is released"))

func _burn_porter() -> bool:
	if not use("z8_niches_to_furnace") or not expect_room(ZONE, "z8_furnace"):
		return false
	expect(not dispatch("interact", {"option": "z8_register"}), "the porter guards the register")
	if not _meet("z8_porter_evt", "z8_ash_porter"):
		return false
	Autoplayer.fight(session)
	if not expect(state().mode == "map" and state().flags.has("z8_ash_porter_done"), "the porter stops"):
		return false
	return use("z8_register") and expect(state().flags.has("z8_register_read"), "read the furnace register")

func _climb_back_and_drink() -> void:
	if not use("z8_furnace_to_niches") or not use("z8_niches_to_gutter") or not use("z8_gutter_to_ossuary"):
		return
	if not use("z8_ossuary_to_chute") or not use("z8_chute_to_drain") or not expect_room("z3_passage", "z3_drain"):
		return
	if not use("z3_to_catacombs") or not use("z8_chute_to_ossuary") or not use("z8_ossuary_to_gutter"):
		return
	if not use("z8_sump") or not expect(state().mode == "dialogue", "the sump is still there"):
		return
	_roll_next(2)
	if not say("z8_sump_fish"):
		return
	expect(state().mode == "defeat", "failing to fish the flask ends the run")
