extends "res://systems/tests/gates_route.gd"

func run_zone() -> void:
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
