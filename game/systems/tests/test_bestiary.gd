extends ZoneTestBase

const Bestiary = preload("res://ui/menus/bestiary_menu.gd")
const Catalog = preload("res://systems/zone_catalog.gd")
const PauseMenu = preload("res://ui/menus/pause_menu.gd")
const Balance = preload("res://systems/balance.gd")
const Checks = preload("res://systems/checks.gd")
const Combat = preload("res://systems/combat.gd")

var _new_ids: Array[String] = []

func _run() -> void:
	await run_zone()
	print("%d assertions, %d failures — %s" % [_checks, _failures, get_script().resource_path.get_file()])
	quit(int(_failures > 0))

func run_zone() -> void:
	if not spawn_solo():
		return
	_data()
	_talk_and_unlock()
	await _screen()

func _data() -> void:
	var entries := Bestiary.load_entries()
	var catalog: Dictionary = session.catalog()
	for zone: String in ["z8_catacombs", "z9_chapel", "z10_docks", "z11_circus"]:
		var enemies := Catalog.read_dictionary("res://data/zones/%s/enemies.json" % zone)
		expect(not enemies.is_empty(), "optional zone has enemies: " + zone)
		for id: String in enemies:
			expect(entries.has(id), "optional-zone enemy in bestiary: " + id)
			expect(ResourceLoader.exists("res://assets/baked/enemies/%s.png" % id), "optional-zone enemy has art: " + id)
	var placed := {}
	for room: Dictionary in catalog.rooms.values():
		for event: Dictionary in room.interactions:
			if event.has("enemy"):
				placed[event.enemy] = placed.get(event.enemy, 0) + 1
	for id: String in entries:
		var entry: Dictionary = entries[id]
		expect(session._data.enemies.has(id), "bestiary entry names a real enemy: " + id)
		expect(not str(entry.get("lore", "")).is_empty() and not entry.get("weak_flags", []).is_empty(), "entry is complete: " + id)
		expect(entry.weak == "torso" or session._data.enemies[id].zones.has(entry.weak), "weak point is a body zone: " + id)
		expect(ResourceLoader.exists("res://assets/baked/enemies/%s.png" % id) or not _is_new(id, entry), "baked art exists: " + id)
		if _is_new(id, entry):
			_new_ids.append(id)
	expect(_new_ids.size() >= 24, "at least 24 new monsters")
	for id: String in _new_ids:
		var def: Dictionary = session._data.enemies[id]
		var profile: Dictionary = session._data.encounters.get(id + "_talk", {}).get("combat", {})
		expect(placed.get(id, 0) == 1, "placed in one room: " + id)
		expect(Balance.FIGHTS.has(id), "balance measures it: " + id)
		expect(def.zones.size() == 5 and def.zones[entries[id].weak].hp < 8, "distinct weak zone: " + id)
		expect(def.attacks.any(func(a: Dictionary) -> bool: return a.has("telegraph") and a.has("cooldown")), "telegraphed attack: " + id)
		expect(def.attacks.any(func(a: Dictionary) -> bool: return a.zone == "torso"), "attack without limbs: " + id)
		expect(def.talk.any(func(t: Dictionary) -> bool: return t.has("skill") and t.effects.flag == id + "_weak"), "weakness check: " + id)
		var mercy := 0
		for act: Dictionary in profile.get("acts", []):
			mercy += int(act.get("mercy", 0))
			expect(not act.has("skill") or catalog.characters.skills.has(act.skill), "known skill: " + str(act.id))
		expect(profile.get("mercy_goal", 0) > 0 and mercy >= profile.mercy_goal, "mercy is reachable: " + id)

func _is_new(id: String, entry: Dictionary) -> bool:
	return entry.weak_flags.has(id + "_weak")

func _talk_and_unlock() -> void:
	var entries := Bestiary.load_entries()
	for id: String in _new_ids:
		if not spawn_solo():
			return
		expect(not Bestiary.stage(id, entries[id], state().flags).met, "locked before meeting: " + id)
		session._data.enemies[id].talk[0].dc = -100
		for act: Dictionary in session._data.encounters[id + "_talk"].combat.acts:
			act.erase("skill")
		session._combat.open(id, "test")
		var known := Bestiary.stage(id, entries[id], state().flags)
		expect(known.met and not known.weak and not known.lore, "meeting unlocks the page only: " + id)
		var relief: String = id + "_relief"
		for seed_value in range(40):
			if state().flags.has(id + "_weak"):
				break
			expect(not _choices().has(relief), "relief is hidden before the check: " + id)
			session._combat._talk(state().context.order[state().context.index], id + "_observe")
			if not state().flags.has(id + "_weak"):
				session._state.context.talked.erase(id + "_observe")
		expect(Bestiary.stage(id, entries[id], state().flags).weak and _choices().has(relief), "check reveals the weak point: " + id)
		var actor: int = state().context.order[state().context.index]
		for suffix: String in ["_soothe", "_relief"]:
			session._combat._talk(actor, id + suffix)
		if int(state().context.foe.mercy) < int(state().context.foe.mercy_goal):
			session._combat._talk(actor, id + "_answer")
		fight("spare")
		expect(state().flags.has(id + "_spared") and Bestiary.stage(id, entries[id], state().flags).lore, "sparing reveals the lore: " + id)

func _choices() -> Array:
	var current := state()
	return Combat.talk_choices(current, session._data, current.context.order[current.context.index]) \
		.map(func(row: Dictionary) -> String: return row.id)

func _screen() -> void:
	var menu := Bestiary.new()
	menu.state = {"flags": {"z0_gate_winch_met": true, "z0_grave_porter_killed": true}}
	root.add_child(menu)
	await process_frame
	expect(menu.cells.size() == menu.entries.size(), "one picture per entry")
	menu._show_page("z0_mist_crows", "Nom caché")
	expect(menu.page.find_child("Title", true, false).text == "?", "unmet monster keeps its name hidden")
	expect(menu.page.find_child("Figure", true, false).get_meta("weak") == "", "unmet monster keeps its weak point hidden")
	menu._show_page("z0_gate_winch", "Treuil")
	expect(menu.page.find_child("Title", true, false).text == "Treuil" and menu.page.find_child("Lore", true, false) == null, "met: name without lore")
	menu._show_page("z0_grave_porter", "Porteur")
	expect(menu.page.find_child("Lore", true, false) != null, "killed: lore shown")
	menu.queue_free()
	var pause := PauseMenu.new()
	root.add_child(pause)
	await process_frame
	pause._activate(6)
	expect(pause._child is Bestiary, "pause menu opens the bestiary")
	pause.queue_free()
