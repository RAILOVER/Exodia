extends "res://systems/tests/gates_route.gd"

const Dice = preload("res://systems/dice.gd")
const Cutscene = preload("res://systems/cutscene.gd")

const MONSTERS := ["z9_acolyte", "z9_cantor", "z9_censor", "z9_zealot", "z9_preacher"]

func run_zone() -> void:
	_data_is_complete()
	_walk_the_chapel()
	_confessing_is_fatal()
	_failed_sermon_turns_into_a_fight()
	_torn_screen_starts_the_fight()
	_every_monster_can_be_spared()

func _data_is_complete() -> void:
	if not spawn_solo():
		return
	var data: Dictionary = session.catalog()
	var rooms: Array = data.rooms.keys().filter(func(id: String) -> bool: return data.rooms[id].zone == "z9_chapel")
	expect(rooms.size() == 6, "six chapel rooms")
	for id: String in MONSTERS:
		expect(data.enemies.has(id) and data.encounters.has(id + "_talk"), "monster and talk profile: " + id)
		expect(ResourceLoader.exists("res://assets/baked/enemies/%s.png" % id), "baked art: " + id)
	expect(ResourceLoader.exists("res://assets/baked/npcs/z9_preacher.png"), "sermon portrait")
	var cutscene := Cutscene.get_cutscene("z9_confession_death")
	expect(Cutscene.is_lethal(cutscene) and Cutscene.validate(cutscene).is_empty(), "confession cutscene is valid and lethal")

func _walk_the_chapel() -> void:
	if not reach_upper_city() or not walk("north", 5) or not walk("west", 8):
		return
	if not interact("z1_to_west_arcade") or not _go("z1_to_chapel", "z9_chapel", "z9_parvis"):
		return
	if not _clear("z9_parvis_acolyte") or not _go("z9_parvis_to_nave", "z9_chapel", "z9_nave"):
		return
	if not _reach("z9_camp") or not interact("z9_camp") or not _clear("z9_nave_cantor"):
		return
	if not _go("z9_nave_to_confessional", "z9_chapel", "z9_confessional") or not _clear("z9_confessional_censor"):
		return
	if not _examine("z9_votive_wall", "z9_votive_seen") or not _open("z9_punitive_booth"):
		return
	_set_d20(20)
	if not say("z9_booth_probe"):
		return
	expect(state().mode == "map" and state().flags.has("z9_booth_exposed"), "probing the booth is survivable")
	if not _go("z9_confessional_to_nave", "z9_chapel", "z9_nave") or not _go("z9_nave_to_reliquary", "z9_chapel", "z9_reliquary"):
		return
	if not _reach("z9_relic"):
		return
	expect(not dispatch("interact", {"option": "z9_relic"}), "the zealot guards the relic")
	if not _clear("z9_reliquary_zealot") or not _open("z9_relic") or not say("z9_relic_take"):
		return
	expect(state().flags.has("z9_has_key_mold") and _party_items("z9_key_mold") == 1, "take the key mold once")
	if not _go("z9_reliquary_to_nave", "z9_chapel", "z9_nave") or not _go("z9_nave_to_pulpit", "z9_chapel", "z9_pulpit"):
		return
	if not _reach("z9_pulpit_to_sanctuary"):
		return
	expect(not dispatch("interact", {"option": "z9_pulpit_to_sanctuary"}), "the sanctuary waits for the sermon")
	if not _open("z9_sermon") or not say("z9_sermon_listen"):
		return
	_set_d20(20)
	if not say("z9_sermon_face") or not say("z9_sermon_release"):
		return
	expect(state().mode == "map" and state().flags.has("z9_flock_freed"), "the sermon can end without a fight")
	if not _go("z9_pulpit_to_sanctuary", "z9_chapel", "z9_sanctuary") or not _open("z9_altar"):
		return
	var bearer: int = state().context.actor
	if int(state().party[bearer].items.get("z9_key_mold", 0)) > 0:
		expect(say("z9_altar_key"), "the bearer shows the key mold")
	else:
		expect(not dispatch("choose", {"option": "z9_altar_key"}, bearer), "only the bearer can show the mold")
		say("z9_altar_refuse")
	if not _go("z9_sanctuary_shortcut", "z9_chapel", "z9_parvis") or not _go("z9_to_city", "z1_upper_city", "z1_west_arcade"):
		return

func _confessing_is_fatal() -> void:
	if not spawn_solo():
		return
	session._place("z9_confessional", [6, 8], [])
	if not interact("z9_punitive_booth"):
		return
	var speaker: int = state().context.actor
	if not say("z9_booth_sit"):
		return
	expect(state().mode == "defeat" and state().context.cause == "z9_confession_death" and state().party[speaker].dead,
		"sitting in the confessional ends the run")

func _failed_sermon_turns_into_a_fight() -> void:
	if not _at_the_sermon() or not say("z9_sermon_listen"):
		return
	_set_d20(2)
	if not say("z9_sermon_face"):
		return
	if not expect(state().mode == "combat" and state().context.id == "z9_preacher", "a failed check starts the fight"):
		return
	expect(Autoplayer.fight(session) and state().flags.has("z9_sermon_dlg_done") and state().flags.has("z9_preacher_killed"),
		"beating the Preacher resolves the sermon")

func _torn_screen_starts_the_fight() -> void:
	if not _at_the_sermon() or not say("z9_sermon_listen"):
		return
	_set_d20(20)
	if not say("z9_sermon_father") or not say("z9_sermon_alone") or not say("z9_sermon_tear"):
		return
	expect(state().mode == "combat" and state().context.surprised_enemy, "tearing the screen strikes first")

func _every_monster_can_be_spared() -> void:
	for id: String in MONSTERS:
		if not spawn_solo():
			return
		session._combat.open(id, "upper_city")
		var goal: int = state().context.foe.mercy_goal
		for act: String in ["hesitate", "reassure"]:
			for _attempt in range(40):
				if state().mode != "combat" or state().context.talked.has(act):
					break
				_set_d20(20)
				var actor: int = state().context.order[state().context.index]
				if not dispatch("combat", {"option": "talk", "target": act}, actor):
					fight("guard")
		if not expect(state().mode == "combat" and state().context.foe.mercy == goal, "calm " + id):
			continue
		fight("spare")
		expect(state().mode == "map" and state().flags.has(id + "_spared"), "spare " + id)

func _at_the_sermon() -> bool:
	if not spawn_solo():
		return false
	session._place("z9_pulpit", [7, 5], [])
	return interact("z9_sermon")

## Une patrouille cachée dans la brume peut engager avant l'arrivée.
func _reach(id: String) -> bool:
	for _attempt in range(3):
		var arrived := approach(id)
		if state().mode != "combat":
			return arrived
		if not expect(Autoplayer.fight(session), "win the ambush on the way to " + id):
			return false
	return false

func _go(id: String, zone: String, room: String) -> bool:
	return _reach(id) and interact(id) and expect_room(zone, room)

func _open(id: String) -> bool:
	return _reach(id) and interact(id) and expect(state().mode == "dialogue", "open " + id)

func _examine(id: String, flag: String) -> bool:
	return _reach(id) and interact(id) and expect(state().flags.has(flag), "read " + id)

func _clear(id: String) -> bool:
	var events: Array = session.catalog().rooms[state().map].events
	var event: Dictionary = events.filter(func(row: Dictionary) -> bool: return row.id == id)[0]
	var done: String = event.enemy + "_done"
	if not state().flags.has(done):
		if not approach(id):
			return false
		if state().mode == "map" and not state().flags.has(done) and not interact(id):
			return false
		if not expect(Autoplayer.fight(session), "win against " + event.enemy):
			return false
	return expect(state().mode == "map" and state().flags.has(done), "clear " + id)

func _party_items(item: String) -> int:
	var total := 0
	for hero: Dictionary in state().party:
		total += int(hero.items.get(item, 0))
	return total

func _set_d20(face: int) -> void:
	for seed_value in range(100):
		if Dice.new(seed_value).die(20) == face:
			session._dice = Dice.new(seed_value)
			return
	expect(false, "find a deterministic d20 result")
