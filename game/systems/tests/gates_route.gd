extends "res://systems/tests/zone_test_base.gd"

func reach_guardroom() -> bool:
	if not spawn_solo() or not expect_room("z0_gates", "z0_outside"):
		return false
	if not walk("north", 25):
		return false
	if not expect(state().mode == "combat" and state().context.get("id") == "z0_sentinel", "meet the Sentinel"):
		return false
	for _turn in range(120):
		var current := state()
		if current.mode != "combat":
			break
		var context: Dictionary = current.context
		var hero: Dictionary = current.party[context.order[context.index]]
		if not (fight("swap") if hero.rank == "back" and not context.swapped else
				fight("guard") if hero.rank == "back" else fight("attack", "torso")):
			return false
	if not expect(state().mode == "map" and state().flags.has("z0_sentinel_done"), "win through combat commands"):
		return false
	if not walk("west", 5) or not walk("north", 10):
		return false
	for _attempt in range(12):
		if not interact("z0_postern"):
			return false
		if state().map == "z0_guardroom":
			break
	return expect_room("z0_gates", "z0_guardroom") and expect(state().mode == "vat", "first entry opens the vat call")

func reach_upper_city() -> bool:
	if not reach_guardroom():
		return false
	var target: int = state().context.actor
	if not command("vat", {"option": "resist"}, target):
		return false
	for _round in range(2):
		if state().mode != "vat" or state().context.phase != "charmed":
			break
		if not command("vat", {"option": "resist"}, target):
			return false
		for slot in range(3):
			if slot != target and state().mode == "vat" and not command("vat", {"option": "wait"}, slot):
				return false
	if state().mode == "map":
		if not walk("north", 6) or not interact("z0_vat"):
			return false
	if not expect(state().mode == "vat" and state().context.phase == "inside", "enter the vat"):
		return false
	target = state().context.actor
	for _round in range(5):
		if not command("vat", {"option": "stay"}, target):
			return false
		for slot in range(3):
			if slot != target and state().mode == "vat" and not command("vat", {"option": "wait"}, slot):
				return false
	if not expect(state().mode == "map" and state().flags.has("z0_vat_done"), "resolve the vat"):
		return false
	var current := state()
	return (walk("north", current.positions[current.leader][1] - 2) and interact("z0_upper_city_gate")
		and expect_room("z1_upper_city", "z1_upper_city"))
