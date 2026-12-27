extends "res://systems/tests/gates_route.gd"

const Dice = preload("res://systems/dice.gd")

func run_zone() -> void:
	if not reach_upper_city() or not walk("north", 11):
		return
	expect(not dispatch("interact", {"option": "z1_inner_door"}), "the Péager blocks the gardens")
	if not interact("z1_inner_checkpoint"):
		return
	for seed_value in range(100):
		if Dice.new(seed_value).die(20) == 20:
			session._dice = Dice.new(seed_value)
			break
	if not command("choose", {"option": "answer"}):
		return
	if not command("choose", {"option": "submit"}) or not expect(state().mode == "map", "resolve the Péager"):
		return
	if not interact("z1_inner_door") or not expect_room("z2_vat_gardens", "z2_room"):
		return
	if not walk("east", 2) or not interact("z2_to_z3") or not expect_room("z3_passage", "z3_room"):
		return
	if not walk("east", 2):
		return
	expect(not dispatch("interact", {"option": "z3_to_z5"}), "Z5 is gated before the Z4 return")
	if not walk("west", 2) or not walk("north") or not interact("z3_to_z4"):
		return
	if not expect_room("z4_undercity", "z4_room") or not walk("west", 2) or not interact("z4_to_z3"):
		return
	if not expect_room("z3_passage", "z3_room") or not walk("east", 2) or not interact("z3_to_z5"):
		return
	if not expect_room("z5_scientist_home", "z5_room") or not visit_house() or not use("z5_to_z6"):
		return
	if not expect_room("z6_laboratory", "z6_room") or not walk("east", 2) or not interact("z6_to_z7"):
		return
	expect_room("z7_medusa_heart", "z7_room")

## Lit le carnet et regarde dans le miroir : la troisième version de la nuit.
func visit_house() -> bool:
	if not use("z5_hall_to_dining") or not use("z5_dining_to_daughter") or not use("z5_notebook"):
		return false
	if not say("z5_turn_page") or not say("z5_keep_memory"):
		return false
	if not use("z5_daughter_to_dining") or not use("z5_dining_to_father") or not use("z5_floorboard") or not use("z5_wardrobe"):
		return false
	if not approach("z5_great_mirror") or not expect(state().mode == "special", "the reflection steps out"):
		return false
	var original: int = int(state().context.actor)
	for _turn in range(60):
		if state().mode != "special": break
		if not command("choose", {"option": "z5_face"}, original): return false
	return use("z5_still_mirror") and say("z5_watch") and say("z5_answer_truth") \
		and use("z5_gallery_to_father") and use("z5_father_to_dining") and use("z5_dining_to_hall")
