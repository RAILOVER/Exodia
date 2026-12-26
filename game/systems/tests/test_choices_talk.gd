extends ZoneTestBase

const Checks = preload("res://systems/checks.gd")
const Characters = preload("res://systems/characters.gd")
const Dice = preload("res://systems/dice.gd")

func run_zone() -> void:
	_dice_edges()
	_dialogue_checks()
	_dialogue_combat()
	_spare_only()

func _dice_edges() -> void:
	var dice := Dice.new(71)
	for edge: int in [-1, 0, 1]:
		var roll := dice.check(14, {"wis": 3, "maîtrise": 2}, edge)
		expect(roll.faces.size() == (1 if edge == 0 else 2), "edge decides how many d20 are shown")
		var selected: int = roll.faces.max() if edge > 0 else roll.faces.min()
		expect(roll.natural == selected and roll.total == selected + 5 and roll.dc == 14, "selected d20 plus modifiers against DD")
		expect(roll.success == (selected == 20 or selected != 1 and selected + 5 >= 14), "reported result matches the die and DD")

func _dialogue_checks() -> void:
	if not spawn_solo(39): return
	session._stories.open_dialogue("z0_refugee")
	if not say("z0_refugee_route_open") or not say("z0_refugee_route_choice"): return
	var row: Dictionary = session._data.dialogues.z0_refugee_route.nodes.choice.options[0]
	var actor: int = state().context.actor
	var hero: Dictionary = state().party[actor]
	var check: Dictionary = row.merged({"edge": 1}, true)
	var context := state()
	context.mist.dark = true
	expect(Checks.edge(check, context, hero) == 0, "mist disadvantage cancels advantage")
	expect(not Checks.available({"lineage": "no_such_lineage"}, hero, context.flags), "lineage gate rejects another lineage")
	expect(not Checks.available({"class_id": "no_such_class", "min_humanism": 80}, hero, context.flags), "class gate applies server-side")
	expect(not Checks.available({"max_humanism": 0}, hero, context.flags), "Humanisme gate applies server-side")
	if not say(row.id): return
	var roll: Dictionary = state().context.story_roll
	expect(roll.faces.size() >= 1 and roll.dc == 11 and roll.total == roll.natural + Characters.skill_bonus(hero, "survival", session._data.characters), "selected dialogue keeps its authoritative dice visible")
	expect(state().context.node == ("choice_success" if roll.success else "choice_failure"), "check branches on the actual dice")

func _dialogue_combat() -> void:
	if not spawn_solo(35): return
	session._stories.open_dialogue("z0_beauty_test")
	if not say("z0_beauty_test_choice"): return
	session._data.dialogues.z0_beauty_test.nodes.choice.options[0].dc = 100
	if not say("z0_beauty_test_choice_check"): return
	if not expect(state().mode == "combat", "failed check opens the hidden fight"): return
	var c: Dictionary = state().context
	expect(c.surprise and not c.surprised_enemy and not c.story_roll.success, "enemy starts the clash and retains the failed roll")
	if not spawn_solo(39): return
	for hero: Dictionary in session._state.party:
		hero.hp = 50
		hero.hp_max = 50
		hero.items.postern_key = 1
	session._stories.open_dialogue("z0_beauty_test")
	if not say("z0_beauty_test_choice") or not say("z0_beauty_test_choice_threat"): return
	c = state().context
	if not expect(state().mode == "combat" and c.surprised_enemy and not c.surprise, "chosen ambush surprises the enemy instead"): return
	expect(c.story_source == "z0_beauty_test" and c.foe.mercy == 0, "fight keeps its dialogue source and fresh mercy")
	var actor: int = c.order[c.index]
	expect(not dispatch("combat", {"option": "spare"}, actor), "cannot spare below the threshold")
	expect(not dispatch("combat", {"option": "talk", "target": "show_key"}, actor), "the second act is gated until the first")
	var before: int = state().party[actor].hp
	if not fight("talk", "follow"): return
	expect(state().party[actor].hp <= before - 4 and state().context.foe.mercy == 0, "wrong act provokes immediate brutal damage")
	if not fight("talk", "listen"): return
	expect(state().context.foe.mercy == 1, "correct first act fills per-enemy mercy")
	actor = state().context.order[state().context.index]
	expect(not dispatch("combat", {"option": "talk", "target": "listen"}, actor), "a successful act cannot be farmed")
	if not fight("talk", "show_key"): return
	expect(state().context.foe.mercy == state().context.foe.mercy_goal, "showing the item reaches mercy threshold")
	if not fight("spare"): return
	var flags: Dictionary = state().flags
	expect(flags.has("z0_beauty_released") and flags.has("z0_mantis_bride_spared") and flags.has("z0_lost_beauty_done")
		and not flags.has("z0_mantis_bride_killed"), "mercy applies story rewards without the kill outcome")
	var save_path: String = "user://test-choices-%d.json" % OS.get_process_id()
	session._save_path = save_path
	var camp: Dictionary = session._nearby_definition(session._data.zones.z0_gates.initial_checkpoint)
	session._state.positions[0] = [camp.x, camp.y]
	if command("interact", {"option": camp.id, "method": "rest"}):
		session = Session.new(true, 13)
		session._save_path = save_path
		if command("load"):
			expect(state().flags == flags, "camp save and load preserve dialogue and mercy flags")
	DirAccess.remove_absolute(save_path)

func _spare_only() -> void:
	if not spawn_solo(): return
	session._combat.open("z7_hollow_chorus", "z7_antechamber", false, "", false, {"surprised_enemy": true})
	if not fight("talk", "do_not_answer"): return
	session._combat._damage(200, "torso")
	expect(state().mode == "combat" and state().context.foe.hp == 1 and not state().flags.has("z7_hollow_chorus_killed"),
		"spare-only encounter cannot be ended by lethal damage")
	session._combat.open("z0_mantis_bride", "east_trail", false, "", false, {"surprised_enemy": true})
	session._combat._damage(200, "torso")
	expect(state().mode == "map" and state().flags.has("z0_beauty_slain") and not state().flags.has("z0_beauty_released"),
		"lethal victory applies different consequences")
