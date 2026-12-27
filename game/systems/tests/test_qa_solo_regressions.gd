extends "res://systems/tests/zone_test_base.gd"

const Dice = preload("res://systems/dice.gd")
const Cutscene = preload("res://systems/cutscene.gd")
const Inventory = preload("res://ui/menus/inventory_menu.gd")
const Journal = preload("res://ui/menus/journal_menu.gd")
const Slots = preload("res://ui/menus/save_slots.gd")
const Catalog = preload("res://systems/zone_catalog.gd")

class HighDice extends Dice:
	func die(sides: int) -> int:
		return sides


func run_zone() -> void:
	_torch_duration()
	_bargain_tonic()
	_jester_verdict()
	_candle()
	_trap_audio()
	_water_barrel()
	_daughter_lamp()
	_optional_zone_menus()
	_docks_testimony()
	_inventory_labels()


func _torch_duration() -> void:
	if not spawn_solo(): return
	var hero: Dictionary = session._state.party[0]
	hero.items.merge({"torch": 1, "it_tallow_stub": 1, "it_phosphor_tube": 1}, true)
	expect(not dispatch("use", {"option": "it_bitter_tonic"}), "refuse unowned item")
	if command("use", {"option": "it_tallow_stub"}):
		expect(hero.torch_steps == 15, "tallow candle lasts 15 steps")
	expect(not dispatch("use", {"option": "it_phosphor_tube"}), "refuse replacement while holding a light")
	command("light", {"option": "extinguish_torch"})
	hero.torch_steps = 0
	if command("use", {"option": "torch"}):
		expect(hero.torch_steps == 15, "ordinary torch lasts 15 steps")
	command("light", {"option": "extinguish_torch"})
	if not command("use", {"option": "it_phosphor_tube"}): return
	expect(hero.torch_lit and hero.torch_steps == 60, "phosphor tube provides 60 steps")
	command("advance_clock")
	expect(hero.torch_steps == 59, "phosphor light ticks normally")
	var saved := state()
	session = Session.new(true, 9)
	session._save_path = ""
	if command("load", {"checkpoint": JSON.parse_string(JSON.stringify(saved))}):
		expect(state().party[0].torch_steps == 59, "checkpoint preserves the longer light")


func _bargain_tonic() -> void:
	if not spawn_solo(): return
	session._place("z2_room", [8, 5])
	if not interact("jester_z2_bargain"): return
	var actor: int = state().context.actor
	if say("z11_z2_accept"):
		_use_reward(actor, "bargain")


func _use_reward(actor: int, source: String) -> void:
	var items: Dictionary = state().party[actor].items
	expect(items.get("it_bitter_tonic", 0) == 1 and not items.has("tonic"), source + " grants the catalogued tonic")
	if command("use", {"option": "it_bitter_tonic"}, actor):
		expect(state().party[actor].items.get("it_bitter_tonic", 0) == 0, source + " tonic is consumed")


func _jester_verdict() -> void:
	if not spawn_solo(): return
	session._dice = HighDice.new(1)
	session._place("z11_jester_ring", [7, 4])
	expect(not dispatch("interact", {"option": "z11_jester_verdict_evt"}), "no verdict before duel")
	session._state.flags.z11_jester_boss_done = true
	expect(not dispatch("interact", {"option": "z11_jester_verdict_evt"}), "old boss flag alone cannot open the verdict")
	session._state.flags.erase("z11_jester_boss_done")
	var before_duel := state()
	if not interact("z11_jester_duel_evt") or not say("z11_act_projector"): return
	expect(state().flags.has("z11_jester_duel_done") and not state().flags.has("z11_jester_killed"), "nonlethal duel leaves Jester alive")
	if not interact("z11_jester_verdict_evt") or not say("z11_verdict_ally"): return
	expect(state().flags.has("z11_jester_ally"), "live Jester can still be recruited")

	before_duel.revision = state().revision
	session._state = before_duel
	if not interact("z11_jester_duel_evt") or not say("z11_act_attack"): return
	if not expect(state().mode == "combat" and state().context.id == "z11_jester_boss", "duel opens the boss fight"): return
	var context: Dictionary = session._state.context
	context.foe.hp = 1
	context.foe.rank = "front"
	session._state.party[context.order[context.index]].rank = "front"
	if not fight("attack", "torso"): return
	if not expect(state().mode == "map" and state().flags.has("z11_jester_boss_killed"), "boss dies from a finishing blow"): return
	expect(state().flags.has("z11_jester_killed") and state().flags.has("z11_jester_duel_done"), "combat death records the finale and duel flags")
	expect(not dispatch("interact", {"option": "z11_jester_verdict_evt"}), "no verdict for the dead Jester")
	_use_reward(state().leader, "boss loot")
	session._place("z7_sanctum", [6, 5])
	if interact("z7_s10_embrace_evt") and say("z7_hear_offer") and say("z7_jester_silent_heart"):
		expect(state().flags.has("z7_ending_jester_silent_heart"), "combat kill enables the Silent Heart ending")


func _candle() -> void:
	if not spawn_solo(): return
	session._place("z11_cake_tent", [6, 2])
	if not interact("z11_punitive_candle_evt"): return
	var dialogue: Dictionary = session.catalog().dialogues[state().context.id]
	expect(dialogue.npc.is_empty(), "the wired candle has no Jester portrait")
	if say("z11_candle_blow"):
		expect(state().mode == "defeat" and state().context.cause == "z11_candle_death", "the candle still triggers its trap")


func _trap_audio() -> void:
	var director: Node = root.get_node("AudioDirector")
	var sound_map := Catalog.load_sounds("res://audio/sound_map.json")
	var cue: Dictionary = sound_map.get("cues", {}).get("trap_snap", {})
	expect(cue.get("bus") == "SFX", "trap snap is assigned to the sound effects bus")
	expect(director._load_cue_stream("trap_snap", cue) is AudioStream, "audio director loads the trap snap stream")
	var count := 0
	for cutscene: Dictionary in Cutscene.load_catalog().values():
		for beat: Dictionary in cutscene.beats:
			if beat.cue == "trap_snap":
				count += 1
	expect(count == 8, "all eight trap beats retain the shared cue")


func _water_barrel() -> void:
	for prepared: bool in [false, true]:
		if not spawn_solo(): return
		session._place("z0_outside", [5, 11])
		if prepared:
			if not interact("z0_water_barrel"): return
			expect(not dispatch("interact", {"option": "z0_water_barrel"}), "barrel preparation is single-use")
		session._place("z0_outside", [9, 10])
		if interact("z0_sentinel"):
			expect(state().mode == "combat" and state().context.get("water") == prepared,
				"esplanade carries the prepared barrel state: %s" % prepared)


func _daughter_lamp() -> void:
	if not spawn_solo(): return
	session._place("z5_daughter_room")
	var target := {"option": "toggle_fixed", "target": "z5_daughter_lamp"}
	expect(not dispatch("light", target), "cannot toggle bedside lamp from the entrance")
	if not walk("east", 5) or not walk("north"): return
	if command("light", target):
		expect(state().room_lights.get("z5_daughter_lamp") == true, "can light bedside lamp from a walkable tile")
	if command("light", target):
		expect(state().room_lights.get("z5_daughter_lamp") == false, "can turn bedside lamp off")


func _optional_zone_menus() -> void:
	if not spawn_solo(): return
	var directory := "user://qa-solo-%d" % Time.get_ticks_usec()
	if not expect(DirAccess.make_dir_absolute(directory) == OK, "create isolated save directory"): return
	var slots := Slots.new(directory)
	for zone_id: String in ["z8_catacombs", "z9_chapel", "z10_docks", "z11_circus"]:
		var zone: Dictionary = session.catalog().zones[zone_id]
		session._place(zone.entry_room)
		var current := state()
		if expect(slots.save_slot(1, current), "write an optional-zone save for " + zone_id):
			var record := slots.load_slot(1)
			expect(record.get("zone_id") == zone_id and record.get("zone_name") == zone.name, "save slot names " + zone_id)
		var journal := Journal.new()
		journal.state = current
		root.add_child(journal)
		var heading := "Zone actuelle : %s" % zone.name
		var stamp := str(zone.short_id).to_upper()
		var labels := journal.body.find_children("*", "Label", true, false)
		expect(labels.any(func(label: Label) -> bool: return label.text == heading), "journal names " + zone_id)
		expect(labels.any(func(label: Label) -> bool:
			return label.text == stamp and label.get_theme_color("font_color") == Journal.Style.RED),
			"journal highlights " + stamp)
		journal.queue_free()
	slots.delete_slot(1)
	DirAccess.remove_absolute(directory)


func _docks_testimony() -> void:
	var versions: Dictionary = Catalog.load_gameplay().dialogues.z7_medusa_fragment.nodes
	var title := "Version de La Passeuse"
	var transcript: String = versions.z7_docks_version.text
	for flags: Dictionary in [{}, {"z7_three_versions_gathered": true}, {"z10_fourth_version": true},
			{"z7_three_versions_gathered": true, "z10_fourth_version": true}]:
		var journal := Journal.new()
		journal.state = {"flags": flags}
		root.add_child(journal)
		var labels: Dictionary = {}
		for label: Label in journal.body.find_children("*", "Label", true, false):
			labels[label.text] = label
		var has_docks := flags.has("z10_fourth_version")
		expect(labels.has(title) == has_docks and labels.has(transcript) == has_docks, "the Docks flag alone reveals La Passeuse")
		expect(labels.has(versions.z7_system_record.text) == flags.has("z7_three_versions_gathered"),
			"the Docks flag does not reveal the original versions")
		if labels.has(title) and labels.has(transcript):
			expect(labels[title].get_theme_font_size("font_size") == labels["Version de Medusa"].get_theme_font_size("font_size")
				and labels[transcript].get_theme_color("font_color") == Journal.Style.BONE,
				"the Docks testimony uses the established journal style")
		journal.free()


func _inventory_labels() -> void:
	var items := Inventory._normalize({"dagger": 1, "bolts": 4, "opium": 1, "z6_supply_key": 1, "unknown": 1, "empty": 0})
	var labels := {"dagger": "Dague", "bolts": "Carreaux", "opium": "Opium", "z6_supply_key": "Clé de la réserve"}
	for id: String in labels:
		expect(items[id].name == labels[id], "inventory labels " + id)
	expect(items.unknown.name == "Objet non identifié" and not items.has("empty"), "unknown and zero-count items retain existing behavior")
