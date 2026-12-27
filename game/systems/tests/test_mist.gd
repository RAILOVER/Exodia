extends "res://systems/tests/zone_test_base.gd"

const Mist = preload("res://systems/mist.gd")
const BattleScreen = preload("res://ui/battle_screen.gd")
const Dice = preload("res://systems/dice.gd")

func run_zone() -> void:
	if not spawn_solo():
		return
	_light_cycle()
	_darkness_and_whispers()
	_contact_and_combat()
	_dark_surprise_exceptions()
	_combat_fire_lights_the_arena()
	_combat_light_and_two_handed_weapon()
	_combat_after_last_torchbearer_falls()

func _level(x: int, y: int) -> int:
	return Mist.level_at(state().mist, [x, y])

func _light(option: String, target: String = "") -> bool:
	return command("light", {"option": option, "target": target})

func _wait_ticks(count: int) -> void:
	for tick in count:
		if not command("advance_clock"): return

func _light_cycle() -> void:
	expect(state().mist.dark and _level(10, 36) == Mist.ADJACENT and _level(10, 35) == Mist.HIDDEN,
		"only adjacent terrain is visible without a light")
	expect(not dispatch("light", {"option": "toggle_fixed", "target": "z0_gate_brazier"}), "reject distant brazier")
	if not _light("light_torch"): return
	expect(_level(10, 33) == Mist.LIT and _level(10, 32) == Mist.DIM and _level(10, 30) == Mist.HIDDEN,
		"torch radius 4, penumbra 2")
	expect(state().mist.portable[0].torch_ticks == 15 and Mist.holds_light(state().party[0]), "torch lasts 15 and occupies hand")
	expect(not dispatch("light", {"option": "light_lantern"}), "same hand cannot carry two lights")
	walk("north")
	expect(state().mist.portable[0].torch_ticks == 14, "move burns one tick")
	if not _light("extinguish_torch"): return
	_wait_ticks(1)
	expect(state().mist.portable[0].torch_ticks == 14 and state().mist.dark, "extinguished torch stops burning")
	if not _light("light_torch"): return
	_wait_ticks(14)
	expect(state().mist.portable[0].torch_ticks == 0 and not Mist.holds_light(state().party[0]), "torch expires and frees hand")
	if not _light("light_lantern"): return
	expect(state().mist.portable[0].lantern_ticks == 30 and _level(10, 31) == Mist.LIT and _level(10, 30) == Mist.DIM,
		"lantern radius 5, penumbra 2, lasts 30")
	if not _light("drop_lantern"): return
	var lamp: Dictionary = state().mist.ground_lanterns[0]
	expect(not Mist.holds_light(state().party[0]) and lamp.position == state().positions[0]
		and _level(10, 31) == Mist.LIT, "lantern lights the room after dropping and frees hand")
	walk("north")
	expect(not dispatch("light", {"option": "pick_lantern", "target": lamp.id}), "reject pickup from another cell")
	walk("south")
	if not _light("pick_lantern", lamp.id): return
	expect(state().mist.ground_lanterns.is_empty() and state().mist.portable[0].lantern_ticks == 28,
		"ground lantern burns and resumes carrying with remaining oil")
	expect(not dispatch("light", {"option": "light_lantern"}), "reject lighting an already burning lantern")
	session._state.positions[0] = [17, 9]
	if not _light("toggle_fixed", "z0_gate_brazier"): return
	expect(state().mist.sources.any(func(source: Dictionary) -> bool:
		return source.id == "z0_gate_brazier" and source.radius == 3), "fixed brazier lights from room data")
	if not _light("toggle_fixed", "z0_gate_brazier"): return
	expect(not state().mist.sources.any(func(source: Dictionary) -> bool:
		return source.id == "z0_gate_brazier"), "fixed brazier can be extinguished")

func _darkness_and_whispers() -> void:
	if not spawn_solo(): return
	_wait_ticks(1)
	expect(state().party[0].humanism == 100, "one dark tick has no drain")
	_wait_ticks(1)
	expect(state().party.all(func(hero: Dictionary) -> bool: return hero.humanism == 99), "two dark ticks drain every hero by one")
	for hero: Dictionary in session._state.party: hero.humanism = 49
	if not _light("light_torch"): return
	expect(state().mist.humanism == 49.0 and state().mist.radius_penalty == 1 and _level(10, 34) == Mist.LIT
		and _level(10, 33) == Mist.DIM, "less than 50% reduces torch radius to 3")
	_wait_ticks(4)
	expect(not state().mist.whisper.is_empty() and state().party[0].humanism == 49, "whisper at tick 6; light prevents drain")
	_wait_ticks(2)
	expect(state().mist.whisper.is_empty(), "whisper does not remain indefinitely")
	for hero: Dictionary in session._state.party: hero.humanism = 24
	_wait_ticks(1)
	expect(state().mist.radius_penalty == 2 and _level(10, 35) == Mist.LIT
		and _level(10, 34) == Mist.DIM and not state().mist.whisper.is_empty(),
		"less than 25% reduces radius to 2 and whispers again at tick 9")
	for slot in range(3):
		expect(session.view_for(slot).mist == state().mist, "all slots see the same authoritative mist")

func _contact_and_combat() -> void:
	if not spawn_solo(): return
	var events: Array[Dictionary] = []
	session.event_emitted.connect(func(event: Dictionary) -> void: events.append(event))
	session._state.positions = [[10, 13], [10, 14], [10, 15]]
	if not walk("north"): return
	var combat: Dictionary = state().context
	if not expect(state().mode == "combat" and combat.get("darkness", false) and combat.get("surprise", false)
		and combat.get("round") == 2, "unspotted dark contact consumes the whole first round before heroes act"): return
	expect(events.any(func(event: Dictionary) -> bool: return event.type == "roll" and event.actor == -1),
		"enemy gets an actual turn in the opening round")
	var actor: int = combat.order[combat.index]
	expect(not dispatch("combat", {"option": "attack", "target": "right_arm"}, actor), "reject limb targeting in darkness")
	var human: Dictionary = session._state.party[0]
	var elf: Dictionary = session._state.party[2]
	expect(session._combat._attack_edge(combat, human) == -1 and session._combat._attack_edge(combat, elf) == 0,
		"darkness attack disadvantage exempts night vision")
	expect(not dispatch("advance_clock", {}, actor) and state().mist.tick == 1, "clock advance is rejected in combat")
	if not spawn_solo() or not _light("light_torch"): return
	session._combat.open("z0_sentinel", "esplanade")
	var before: Dictionary = state().mist
	if not fight("guard"): return
	expect(state().mist.tick == before.tick and state().mist.portable[0].torch_ticks == 15,
		"combat advances without consuming torch fuel")

func _dark_surprise_exceptions() -> void:
	if not spawn_solo(): return
	session._state.party[0].feat = "alert"
	session._state.positions = [[10, 13], [10, 14], [10, 15]]
	if not walk("north"): return
	var combat: Dictionary = state().context
	expect(combat.darkness and combat.surprise and combat.round == 1 and combat.order[combat.index] == 0,
		"Alert hero acts in the first round of a dark ambush")
	if not spawn_solo(): return
	session._state.party[1].class_id = "huntsman"
	session._state.positions = [[10, 13], [10, 14], [10, 15]]
	if not walk("north"): return
	combat = state().context
	expect(combat.darkness and not combat.surprise and combat.round == 1,
		"Standing Huntsman prevents surprise for the party in darkness")

func _combat_fire_lights_the_arena() -> void:
	if not spawn_solo(): return
	session._combat.open("z0_sentinel", "esplanade")
	if not expect(state().context.darkness, "Sentinel fight starts in darkness"): return
	if not fight("ignite"): return
	expect(state().context.fire and not state().context.darkness and state().mist.dark,
		"Overturning the brazier lights combat without changing the room's light")
	if not fight("water"): return
	expect(not state().context.fire and state().context.darkness, "Water restores darkness without another light")

func _combat_light_and_two_handed_weapon() -> void:
	for lamp: Array in [["light_torch", "extinguish_torch"], ["light_lantern", "drop_lantern"]]:
		if not spawn_solo() or not _light(lamp[0]): return
		session._state.party[0].weapon = "battleaxe"
		session._state.party[0].rank = "front"
		session._combat.open("z0_sentinel", "esplanade")
		var combat: Dictionary = session._state.context
		combat.index = combat.order.find(0)
		expect(not dispatch("combat", {"option": "attack", "target": "torso"}, 0),
			"A bearer cannot attack with a two-handed weapon")
		var screen := BattleScreen.new()
		root.add_child(screen)
		screen.show_snapshot(state(), session.catalog())
		expect(screen._cmd_rows.all(func(row: Dictionary) -> bool:
			return row.button.text.is_empty() and row.button.icon != null and not row.button.tooltip_text.is_empty()),
			"combat commands use baked icons with tooltips instead of visible labels")
		screen._open_submenu("attack")
		expect(screen._target_rows.is_empty() and not screen._target_panel.visible,
			"The targeting panel does not offer an illegal attack")
		screen._open_submenu("items")
		expect(screen._submenu.any(func(row: Dictionary) -> bool: return row.fields.get("option") == lamp[1]),
			"The items panel shows how to free the occupied hand")
		var supplied := state()
		supplied.party[0].items["it_gauze_roll"] = 1
		screen.show_snapshot(supplied, session.catalog())
		screen._open_submenu("items")
		expect(screen._target_rows.any(func(row: Dictionary) -> bool:
			return (row.entry.fields.get("target") == "it_gauze_roll" and row.button.icon != null
				and row.button.icon.resource_path.ends_with("it_gauze_roll.png"))),
			"a usable catalog item has its own baked art and item target")
		if command("combat", {"option": lamp[1]}, 0):
			expect(not Mist.holds_light(state().party[0]) and state().context.darkness == (lamp[0] == "light_torch"),
				"Freeing the hand updates the combat lighting")
			combat.index = combat.order.find(0)
			screen.show_snapshot(state(), session.catalog())
			screen._open_submenu("attack")
			expect(screen._target_rows.any(func(row: Dictionary) -> bool:
				return row.entry.get("fields", {}).get("target") == "torso"),
				"The two-handed weapon offers targets after the hand is freed")
		screen.free()

func _combat_after_last_torchbearer_falls() -> void:
	for light: String in ["none", "room", "fire"]:
		if not spawn_solo(): return
		if light == "room":
			session._place("z0_outside", [3, 33], [[1, 0], [2, 0]])
		elif light == "fire":
			session._state.flags.z0_braziers = true
		if not _light("light_torch") or not command("light", {"option": "light_torch"}, 1): return
		session._combat.open("z0_sentinel", "esplanade")
		var combat: Dictionary = session._state.context
		combat.order = [0, 1, 3, 2]
		combat.index = 0
		var bearer: Dictionary = session._state.party[1]
		bearer.hp = 1
		bearer.ac = 0
		if not fight("extinguish_torch"): return
		expect(not state().context.darkness and not state().mist.dark, "the second torch still lights combat")
		for seed_value in range(100):
			if Dice.new(seed_value).die(20) >= 10:
				session._dice = Dice.new(seed_value)
				break
		if not fight("guard"): return
		var snapshot := state()
		if not expect(snapshot.party[1].hp == 0 and snapshot.mode == "combat", "the Sentinel downs the last bearer"): return
		expect(snapshot.mist.dark == (light != "room") and snapshot.context.darkness == (light == "none"),
			"combat lighting reflects surviving sources (%s)" % light)
		if light == "none":
			expect(not dispatch("combat", {"option": "attack", "target": "right_arm"}, 2),
				"the next hero cannot target a limb after the last light is lost")
			fight("attack", "torso")
		else:
			fight("attack", "right_arm")
