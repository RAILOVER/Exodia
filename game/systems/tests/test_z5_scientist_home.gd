extends ZoneTestBase

const STEPS := {"north": Vector2i(0, -1), "south": Vector2i(0, 1), "west": Vector2i(-1, 0), "east": Vector2i(1, 0)}

func leader_tile() -> Vector2i:
	var current := state()
	var tile: Array = current.positions[current.leader]
	return Vector2i(int(tile[0]), int(tile[1]))

func approach(id: String) -> bool:
	var room: Dictionary = session.catalog().rooms[state().map]
	var target: Dictionary
	for row: Dictionary in room.interactions:
		if row.id == id: target = row
	var goal := Vector2i(int(target.x), int(target.y))
	var queue: Array = [[leader_tile(), []]]
	var seen := {leader_tile(): true}
	while not queue.is_empty():
		var entry: Array = queue.pop_front()
		var tile: Vector2i = entry[0]
		var distance: int = absi(tile.x - goal.x) + absi(tile.y - goal.y)
		if distance <= int(target.get("range", 1)):
			for direction: String in entry[1]:
				if state().mode != "map": break
				if not walk(direction): return false
			return true
		for direction: String in STEPS:
			var next: Vector2i = tile + STEPS[direction]
			if seen.has(next) or room.tiles[next.y][next.x] in ["#", "="]: continue
			seen[next] = true
			queue.append([next, entry[1] + [direction]])
	return expect(false, "no path to " + id)

func use(id: String) -> bool:
	return approach(id) and interact(id)

func say(option: String) -> bool:
	return command("choose", {"option": option}, int(state().context.actor))

func arrive() -> void:
	spawn_solo()
	session._place("z5_room", [3, 3], [])
	session._refresh_mist()
	expect_room("z5_scientist_home", "z5_room")

func reach_gallery() -> void:
	use("z5_hall_to_dining")
	expect_room("z5_scientist_home", "z5_dining")
	use("z5_dining_to_father")
	approach("z5_wardrobe")
	expect(not dispatch("interact", {"option": "z5_wardrobe"}), "the passage stays hidden before the floorboard")
	use("z5_floorboard")
	use("z5_wardrobe")
	expect_room("z5_scientist_home", "z5_mirror_gallery")

func meet_reflection() -> void:
	approach("z5_great_mirror")
	expect(state().mode == "special" and state().context.id == "z5_reflection", "approaching the mirror opens the encounter")

func explore() -> void:
	arrive()
	use("z5_hall_dust")
	use("z5_coats")
	use("z5_hall_to_kitchen")
	expect_room("z5_scientist_home", "z5_kitchen")
	use("z5_hearth")
	use("z5_bills")
	use("z5_pantry")
	var taker: int = int(state().context.actor)
	var rations: int = int(state().party[taker].items.get("ration", 0))
	say("z5_take_supplies")
	expect(int(state().party[taker].items.get("ration", 0)) == rations + 2, "the pantry gives two rations")
	use("z5_kitchen_to_hall")
	use("z5_hall_to_dining")
	for id: String in ["z5_table", "z5_candle", "z5_chair", "z5_clock"]:
		use(id)
	use("z5_dining_to_daughter")
	use("z5_dress")
	use("z5_notebook")
	say("z5_turn_page")
	say("z5_keep_memory")
	expect(state().flags.has("z5_notebook_read"), "the notebook is read")
	use("z5_daughter_to_dining")
	use("z5_dining_to_father")
	use("z5_unmade_bed")
	use("z5_desk_note")
	use("z5_father_to_dining")
	use("z5_dining_to_hall")

func recognise() -> void:
	explore()
	reach_gallery()
	meet_reflection()
	var original: int = int(state().context.actor)
	var ally: int = (original + 1) % 3
	expect(not dispatch("choose", {"option": "z5_face"}, ally), "only the original can face itself")
	expect(not dispatch("choose", {"option": "z5_speak"}, original), "only an ally can speak of the original")
	expect(not dispatch("gesture", {"option": "interpose"}, ally), "nobody takes the reflection's place")
	for turn in range(60):
		if state().mode != "special": break
		command("choose", {"option": "z5_face"}, original)
	expect(state().mode == "map" and state().flags.has("z5_reflection_done"), "recognition spares the reflection")
	use("z5_still_mirror")
	say("z5_watch")
	say("z5_answer_truth")
	expect(state().flags.has("z5_night_version_demon"), "the third version of the night is kept")
	use("z5_gallery_to_father")
	use("z5_father_to_dining")
	use("z5_dining_to_hall")
	use("z5_to_z6")
	expect(state().flags.has("z5_left_house"), "the clock stops on the way out")
	expect_room("z6_laboratory", "z6_room")

func strike_the_reflection() -> void:
	arrive()
	reach_gallery()
	meet_reflection()
	var original: int = int(state().context.actor)
	var before: int = int(state().party[original].hp)
	command("choose", {"option": "z5_strike_reflection"}, original)
	expect(state().mode == "combat" and int(state().context.foe.mirror) == original, "the reflection fights with a copy")
	expect(int(state().context.foe.hp) == before, "the reflection has the original's hit points")
	var shared := false
	for turn in range(120):
		if state().mode != "combat": break
		var foe_hp: int = int(state().context.foe.hp)
		var hp: int = int(state().party[original].hp)
		var context: Dictionary = state().context
		if not dispatch("combat", {"option": "attack", "target": "torso"}, context.order[context.index]):
			fight("guard")
		if state().mode == "combat" and int(state().context.foe.hp) < foe_hp and hp > 0:
			shared = shared or int(state().party[original].hp) < hp
	expect(shared, "wounding the reflection wounds the original")
	expect(state().mode == "map" and int(state().party[original].hp) == 0
		and int(state().party[original].death_failures) == 2, "killing the reflection fells the original")

func shatter_or_leave() -> void:
	arrive()
	reach_gallery()
	meet_reflection()
	var original: int = int(state().context.actor)
	var allies := func() -> int:
		return int(state().party[(original + 1) % 3].hp) + int(state().party[(original + 2) % 3].hp)
	var before: int = allies.call()
	for turn in range(3):
		command("choose", {"option": "z5_speak"}, (original + 1) % 3)
	expect(allies.call() < before, "the reflection strikes an ally every third round")
	expect(state().context.has("actor_bonus"), "an ally's words help the original")
	command("choose", {"option": "z5_step_back"}, original)
	expect(state().mode == "map" and state().flags.has("z5_reflection_passed"), "the reflection can be left")
	approach("z5_gallery_to_father")
	meet_reflection()
	var humanism: int = int(state().party[int(state().context.actor)].humanism)
	original = int(state().context.actor)
	for turn in range(60):
		if state().mode != "special": break
		command("choose", {"option": "z5_shatter"}, (original + turn % 2) % 3)
	expect(state().mode == "map" and state().flags.has("z5_reflection_done"), "the mirror breaks")
	expect(int(state().party[original].humanism) <= humanism - 5, "breaking the mirror costs humanism")

func run_zone() -> void:
	recognise()
	strike_the_reflection()
	shatter_or_leave()
