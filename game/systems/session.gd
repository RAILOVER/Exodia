extends RefCounted

signal state_changed(snapshot: Dictionary)
signal event_emitted(event: Dictionary)

const Dice = preload("res://systems/dice.gd")
const Characters = preload("res://systems/characters.gd")
const Combat = preload("res://systems/combat.gd")
const Stories = preload("res://systems/stories.gd")
const Checks = preload("res://systems/checks.gd")
const ZoneCatalog = preload("res://systems/zone_catalog.gd")
const Mist = preload("res://systems/mist.gd")
const Items = preload("res://systems/items.gd")
const Shop = preload("res://systems/shop.gd")
const START_ZONE := "z0_gates"
const LEGACY_ROOMS := {"outside": "z0_outside", "guardroom": "z0_guardroom", "upper_city": "z1_upper_city"}
const LEGACY_Z0_FLAGS := ["headless_seen", "bridge_seen", "refugee_wound", "password_hint",
	"charnel_seen", "journal_seen", "implant_used", "password", "gate_open", "vat_done", "vat_called",
	"refugee_done", "sentinel_done", "sentinel_passed", "lost_beauty_done", "lost_beauty_passed",
	"oil_barrel", "water_barrel", "braziers", "vat_liquid"]
const LEGACY_Z1_FLAGS := ["tollkeeper_done", "tollkeeper_passed", "clockwork_patrol_done",
	"clockwork_patrol_passed", "obedient_enforcer_done", "obedient_enforcer_passed", "waiting_faithful_done"]
const SAVE_VERSION := 1
const SAVE_PATH := "user://camp-save.json"
const DELTAS := {"north": [0, -1], "south": [0, 1], "west": [-1, 0], "east": [1, 0]}

var _authority: bool
var _dice: Dice
var _state: Dictionary
var _data: Dictionary = {}
var _checkpoint: Dictionary
var _save_path: String = SAVE_PATH
var _events: Array[Dictionary] = []
var _dispatching := false
var _combat: Combat
var _stories: Stories
var _shop: Shop
var _whispers: Array

func _init(authority: bool = true, seed_value: int = -1) -> void:
	_authority = authority
	_dice = Dice.new(seed_value)
	_data = ZoneCatalog.load_gameplay()
	_data.characters = ZoneCatalog.read_dictionary("res://data/characters.json")
	_data.characters.weapons.merge(Items.weapons())
	_data.merge(Shop.load_catalog())
	_data.characters.implants.merge(_data.implants)
	for id: String in _data.merchants:
		_data.enemies[Shop.enemy_id(id)] = _data.merchants[id].enemy
	_whispers = ZoneCatalog.read_dictionary("res://data/mist_whispers.json").get("lines", [])
	_state = {"revision": 0, "mode": "creation", "party": [{}, {}, {}], "leader": 0}
	_combat = Combat.new(self)
	_stories = Stories.new(self)
	_shop = Shop.new(self)

func snapshot() -> Dictionary:
	return _state.duplicate(true)

func has_checkpoint() -> bool:
	return not _checkpoint.is_empty()

static func is_at_camp(state: Dictionary, rooms: Dictionary) -> bool:
	if state.get("mode") != "map":
		return false
	var room: Dictionary = rooms.get(state.map, {})
	var position: Array = state.positions[int(state.leader)]
	for event: Dictionary in room.get("interactions", []):
		if event.get("action") == "camp" and ZoneCatalog.available(event, state.flags) and (
				ZoneCatalog.distance(position, event) <= int(event.get("range", 1))):
			return true
	return false

func remember_camp_checkpoint() -> void:
	if _authority and is_at_camp(_state, _data.rooms):
		_checkpoint = snapshot()

func view_for(slot: int) -> Dictionary:
	var view: Dictionary = snapshot()
	var context: Dictionary = view.get("context", {})
	if view.mode == "vat":
		if context.actor != slot:
			for key: String in ["prompt", "options", "wake_failures", "advantage"]:
				context.erase(key)
			if context.phase == "inside": context.turn_used.erase(str(context.actor))
		elif context.phase == "inside":
			for key: String in ["sleep", "glass_hp", "cables", "cable_damage", "disconnect", "humanism_loss", "start_hp"]:
				context.erase(key)
			context.turn_used = {str(slot): true} if context.turn_used.has(str(slot)) else {}
	var context_mode: String = view.mode
	var story_context: Dictionary = context
	while context_mode in ["dialogue", "special"]:
		if context_mode == "special" and story_context.engaged == slot:
			for clue: Dictionary in _data.encounters[story_context.id].clues:
				if clue.get("reaction", false):
					story_context.clues.erase(clue.id)
		if not story_context.has("parent"): break
		context_mode = story_context.parent.mode
		story_context = story_context.parent.context
	for key: String in ["last_event", "last_roll"]:
		var event: Dictionary = view.get(key, {})
		if event.has("visible_to") and slot not in event.visible_to:
			view[key] = {}
		else:
			event.erase("visible_to")
	return view

func catalog() -> Dictionary:
	return _data.duplicate(true)

func apply_snapshot(value: Dictionary) -> bool:
	if _authority or not Characters.is_integer(value.get("revision")) or value.revision <= _state.revision:
		return false
	_state = value.duplicate(true)
	state_changed.emit(snapshot())
	return true

func dispatch(command: Dictionary, permitted_slot: int = -1) -> bool:
	if not _authority or _dispatching:
		return false
	var actor: Variant = command.get("actor")
	var kind: Variant = command.get("type")
	var revision: Variant = command.get("revision")
	if not (kind is String and Characters.is_integer(actor) and actor >= 0 and actor < 3 \
			and Characters.is_integer(revision) and revision == _state.revision):
		return false
	if permitted_slot != -1 and permitted_slot != int(actor):
		return false
	if kind in ["load", "transfer_leader"] and permitted_slot != -1:
		return false
	_dispatching = true
	_events.clear()
	var accepted: bool = _execute(command, int(actor))
	if accepted:
		if _state.has("map"):
			_refresh_mist()
		_state.revision += 1
		for event: Dictionary in _events:
			event_emitted.emit(event.duplicate(true))
		state_changed.emit(snapshot())
	_dispatching = false
	return accepted

func _execute(command: Dictionary, actor: int) -> bool:
	if _state.mode not in ["creation", "defeat"] and _state.party[actor].hp <= 0:
		return false
	if command.type == "transfer_leader":
		if _state.mode == "creation" or actor == _state.leader:
			return false
		var successor: Dictionary = _state.party[actor]
		if successor.hp <= 0 or successor.dead:
			return false
		_state.leader = actor
		_checkpoint.leader = actor
		_emit("leader_changed", {"actor": actor})
		return true
	match _state.mode:
		"creation":
			if command.type == "load" and actor == 0:
				if command.has("checkpoint"):
					return _restore_checkpoint(command.checkpoint)
				return _load_checkpoint()
			if command.type == "create" and command.get("sheet") is Dictionary:
				var sheet: Dictionary = Characters.build(command.sheet, actor, _data.characters)
				if not sheet.is_empty():
					_state.party[actor] = sheet
					return true
			if command.type == "start":
				for hero: Dictionary in _state.party:
					if hero.is_empty():
						return false
				_start(actor)
				return true
		"defeat":
			if command.type == "restore" and actor == _state.leader:
				var revision: int = _state.revision
				_state = _checkpoint.duplicate(true)
				_state.revision = revision
				_emit("restored", {"map": _state.map, "positions": _state.positions})
				return true
		"map":
			return _map_command(command, actor)
		"summary":
			if command.type == "continue" and actor == _state.leader:
				_to_map()
				return true
		"combat":
			if command.type == "use_implant":
				return _shop.use_implant(actor, str(command.get("target", "")))
			return _combat.command(command, actor)
		"shop":
			return _shop.command(command, actor)
		"dialogue", "special", "vat":
			return _stories.command(command, actor)
	return false

func _start(leader: int) -> void:
	var zone: Dictionary = _data.zones[START_ZONE]
	_state.merge({"mode": "map", "leader": leader, "flags": {}, "steps": 0,
		"positions": [], "context": {}, "last_roll": {}, "last_event": {}, "clock": 0, "dark_ticks": 0,
		"room_lights": {}, "ground_lanterns": {}, "next_lantern": 0}, true)
	_items(leader, _data.characters.get("party_supplies", {}))
	_place(zone.entry_room)
	_checkpoint = snapshot()
	var camp := _nearby_definition(zone.get("initial_checkpoint", ""))
	if not camp.is_empty():
		_checkpoint.positions = _formation_positions(_data.rooms[_state.map], [camp.x, camp.y], [[1, 0], [2, 0]])
		_checkpoint.mist = Mist.calculate(_checkpoint, _data.rooms[_state.map], _whispers)
	_emit("intro", {"text": zone.get("intro", "")})

func _march_order() -> Array[int]:
	var order: Array[int] = [int(_state.leader)]
	for slot in range(3):
		if slot != int(_state.leader):
			order.append(slot)
	return order

func _place(map_id: String, spawn: Array = [], formation: Array = []) -> void:
	var room: Dictionary = _data.rooms[map_id]
	_state.map = map_id
	_state.zone = room.zone
	_state.positions = _formation_positions(room, room.spawn if spawn.is_empty() else spawn,
		room.get("formation", []) if formation.is_empty() else formation)
	_refresh_mist()

func _formation_positions(room: Dictionary, spawn: Array, formation: Array) -> Array:
	var positions := [[], [], []]
	var order: Array[int] = _march_order()
	var x := int(spawn[0])
	var y := int(spawn[1])
	for index in range(3):
		var offset: Array = formation[index - 1] if index >= 1 and index <= formation.size() else [0, 0]
		var fx := x + int(offset[0])
		var fy := y + int(offset[1])
		positions[order[index]] = [fx, fy] if _walkable(room.tiles, fx, fy) else [x, y]
	return positions

func _walkable(tiles: Array, x: int, y: int) -> bool:
	return y >= 0 and y < tiles.size() and x >= 0 and x < tiles[y].length() and tiles[y][x] not in ["#", "="]

func _nearby_definition(id: String) -> Dictionary:
	for event: Dictionary in _data.rooms[_state.map].interactions:
		if event.id == id:
			return event
	return {}

func _within(event: Dictionary) -> bool:
	return ZoneCatalog.distance(_state.positions[_state.leader], event) <= int(event.get("range", 1))

func _map_command(command: Dictionary, actor: int) -> bool:
	var option: Variant = command.get("option")
	var hero: Dictionary = _state.party[actor]
	match command.type:
		"use_implant":
			return _shop.use_implant(actor, str(command.get("target", "")))
		"move":
			if actor != _state.leader or option not in DELTAS:
				return false
			return _move(DELTAS[option])
		"advance_clock":
			if actor != _state.leader: return false
			_tick_mist()
			return true
		"light":
			return _light_command(option, command.get("target"), actor)
		"rank":
			if option not in ["front", "back"]:
				return false
			hero.rank = option
			return true
		"use":
			match option:
				"ration":
					if not _pay(actor, {"ration": 1}): return false
					hero.satiety = mini(100, int(hero.satiety) + 40)
				"torch":
					return _light_command("light_torch", null, actor)
				"potion":
					if not _pay(actor, {"potion": 1}): return false
					hero.hp = mini(int(hero.hp_max), int(hero.hp) + int(_dice.damage(4, 2, 2).total))
				_: return Items.use(self, actor, option)
			return true
		"interact":
			if not option is String:
				return false
			var event := _nearby_definition(option)
			if event.is_empty() or not _within(event) or not ZoneCatalog.available(event, _state.flags):
				return false
			return _interact(event, actor, command)
		"summary":
			if actor != _state.leader or not _state.flags.has("z0_vat_done"): return false
			_state.mode = "summary"
			return true
	return false

func _move(delta: Array) -> bool:
	var previous_mist: Dictionary = _state.mist
	var here: Array = _state.positions[_state.leader]
	var x: int = int(here[0]) + int(delta[0])
	var y: int = int(here[1]) + int(delta[1])
	var tiles: Array = _data.rooms[_state.map].tiles
	if not _walkable(tiles, x, y):
		return false
	var order: Array[int] = _march_order()
	var old: Array = _state.positions.duplicate()
	_state.positions[order[0]] = [x, y]
	_state.positions[order[1]] = old[order[0]]
	_state.positions[order[2]] = old[order[1]]
	_state.steps += 1
	_tick_mist()
	for hero: Dictionary in _state.party:
		if int(_state.steps) % 25 == 0:
			var loss: int = 5
			if hero.feat == "iron_stomach":
				loss = 3 if int(_state.steps) % 100 == 0 else 4
			hero.satiety = maxi(0, int(hero.satiety) - loss)
			if hero.satiety == 0:
				if hero.hp == 1:
					_defeat(hero.slot, "starvation")
					return true
				_hurt(hero.slot, 1, false, "starvation")
				if _state.mode == "defeat": return true
	_contact_events(previous_mist)
	return true

func _passed_flag(event: Dictionary) -> String:
	return ZoneCatalog.done_flag(event, "enemy").trim_suffix("_done") + "_passed"

func _contact_events(previous_mist: Dictionary) -> void:
	for event: Dictionary in _data.rooms[_state.map].events:
		var contact: bool = event.get("trigger") == "contact"
		var hidden_enemy: bool = event.has("enemy") and not event.has("action") \
			and _state.mist.dark and Mist.level_at(_state.mist, [event.x, event.y]) < Mist.DIM
		if not contact and not hidden_enemy:
			continue
		var encounter: String = event.get("encounter", event.get("enemy", ""))
		var passed: String = _passed_flag(event) if event.has("enemy") and not event.has("encounter") else encounter + "_passed"
		if not (_within(event) if contact else ZoneCatalog.distance(_state.positions[_state.leader], event) <= 1):
			if event.get("reset_pass_on_leave", false):
				_state.flags.erase(passed)
			continue
		if not _state.flags.has(passed) and ZoneCatalog.available(event, _state.flags):
			var spotted := false
			if event.has("enemy"):
				var tile := [event.x, event.y]
				spotted = _state.flags.has(event.get("spot_flag")) or Mist.level_at(_state.mist, tile) >= Mist.DIM \
					or Mist.level_at(previous_mist, tile) >= Mist.DIM
			_interact(event, _state.leader, {}, not spotted)
			if _state.mode != "map":
				return

static func has_two_standing_heroes(party: Array) -> bool:
	var standing: int = 0
	for hero: Dictionary in party:
		if hero.hp > 0:
			standing += 1
			if standing == 2: return true
	return false

func _interact(event: Dictionary, actor: int, command: Dictionary, unseen_contact: bool = false) -> bool:
	var hero: Dictionary = _state.party[actor]
	var method: Variant = command.get("method")
	if event.has("to_room"):
		return _use_exit(event, actor)
	if event.has("pickup"):
		return Items.pickup(self, actor, event)
	if event.has("merchant"):
		return _shop.open(event.merchant, actor)
	match event.get("action", ""):
		"camp":
			if method == "anchor" and hero.get("anchor_used", false): return false
			for member: Dictionary in _state.party:
				var downed: bool = member.hp == 0
				if downed:
					member.hp = 1
					member.carried = false
					member.death_failures = 0
					member.death_successes = 0
				if method == "rest":
					var fed: bool = _pay(member.slot, {"ration": 1})
					member.hp = member.hp_max if fed else maxi(int(member.hp), ceili(int(member.hp_max) / 2.0))
					if fed:
						member.satiety = mini(100, int(member.satiety) + 40)
						_humanism(member.slot, 15 if member.feat == "flesh_first" and member.implants.is_empty() else 10)
					if member.feat == "lucky": member.lucky_uses = 2
					member.endured = false
					member.interposed = false
					member.anchor_used = false
					member.death_failures = 0
					member.death_successes = 0
			if method == "anchor":
				hero.anchor_used = true
				_humanism(actor, 5)
				return true
			_checkpoint = snapshot()
			_emit("checkpoint", {"text": "Feu de camp sauvegardé. Mangez, allumez une torche ou contemplez un Ancrage."})
			if not _save_path.is_empty() and not _write_checkpoint():
				_emit("save_failed", {"text": "Écriture impossible. Le feu reste un point de reprise pour cette session."})
		"bridge":
			if method == "stealth":
				if not has_two_standing_heroes(_state.party): return false
				var successes: int = 0
				for member: Dictionary in _state.party:
					if member.hp <= 0: continue
					successes += int(_check(member.slot, "stealth", 12, "group_stealth").success)
				if successes >= 2:
					_state.flags[_passed_flag(event)] = true
					return true
			_combat.open(event.enemy, event.terrain)
		"charnel":
			if _state.flags.has("z0_charnel_seen"): return false
			_state.flags.z0_charnel_seen = true
			for member: Dictionary in _state.party:
				var saved: bool = _save(member.slot, "wis", 12, "terror").success
				_humanism(member.slot, -2 if saved else -4, true)
			if _check(actor, "investigation", 12, "charnel").success:
				_items(actor, {"ration": 1, "potion": 1})
			_emit("clue", {"text": event.text})
		"winch":
			if method == "assist" and not has_two_standing_heroes(_state.party): return false
			var skill: String = "athletics" if method in ["athletics", "assist"] else "technology"
			if _check(actor, skill, 15 if skill == "athletics" else 12, "winch", 1 if method == "assist" else 0).success:
				_state.flags.z0_gate_open = true
				_emit("gate_open", {"text": "La herse remonte."})
		"journal":
			if _state.flags.has("z0_journal_seen"): return false
			_state.flags.z0_journal_seen = true
			_items(actor, {"ration": 2, "bandage": 1})
			_emit("clue", {"text": event.text})
		"vat":
			if method == "examine":
				if _check(actor, "investigation", 10, "vat").success:
					_emit("clue", {"text": event.text})
			else:
				_stories.open_vat(actor, "inside", event.encounter)
		"table":
			if method not in ["medicine", "technology"]: return false
			var implant: Dictionary = _data.characters.implants.armed_arm
			if _state.flags.has("z0_implant_used") or not Characters.can_fit_story_implant(hero, implant, "armed_arm"): return false
			if _check(actor, method, implant.dc, "implant").success:
				_install_implant(actor, implant, "armed_arm")
				_state.flags.z0_implant_used = true
		"prepare_terrain":
			if event.has("light"):
				return _light_command("toggle_fixed", event.light, actor)
			if _state.flags.has(event.terrain_flag): return false
			_state.flags[event.terrain_flag] = true
			_emit("terrain", {"text": "Vous préparez le décor avant le combat."})
		_:
			if event.has("fragment"):
				_state.flags[event.fragment] = true
				if event.has("passive_check"):
					var check: Dictionary = event.passive_check
					for member: Dictionary in _state.party:
						if member.hp > 0 and (member.feat == check.get("feat", "") or
								10 + Characters.skill_bonus(member, check.skill, _data.characters) >= int(check.dc)):
							if check.has("set_flag"):
								_state.flags[check.set_flag] = true
							_emit("clue", {"actor": member.slot, "text": event.text})
							break
				else:
					_emit("clue", {"id": event.fragment, "text": event.text})
			elif event.has("text"):
				_emit("line", {"text": event.text})
			elif event.has("dialogue") and not _state.flags.has(event.dialogue + "_done"):
				_stories.open_dialogue(event.dialogue)
			elif event.has("enemy") and not _state.flags.has(ZoneCatalog.done_flag(event, "enemy")):
				_combat.open(event.enemy, event.get("terrain", "esplanade"), false, ZoneCatalog.done_flag(event, "enemy"), unseen_contact)
			elif event.has("encounter") and not _state.flags.has(event.encounter + "_done"):
				_stories.open_special(event.encounter)
			else: return false
	return true

func _use_exit(exit: Dictionary, actor: int) -> bool:
	var destination: Dictionary = _data.rooms.get(exit.to_room, {})
	if destination.is_empty() or destination.zone != exit.get("to_zone", _state.zone):
		return false
	var spawn: Array = exit.get("to_spawn", destination.spawn)
	if not _walkable(destination.tiles, int(spawn[0]), int(spawn[1])):
		return false
	if exit.has("lock") and not _party_has(exit.lock.key) and not _check(actor, exit.lock.skill, exit.lock.dc, exit.id.trim_prefix(_data.zones[_state.zone].short_id + "_")).success:
		return true
	if exit.has("set_flag"):
		_state.flags[exit.set_flag] = true
	_place(exit.to_room, spawn, exit.get("to_formation", []))
	if exit.has("text"):
		_emit("line", {"text": exit.text})
	var entry: Dictionary = destination.get("on_first_entry", {})
	if entry.has("encounter"):
		var encounter: String = entry.encounter
		var seen := encounter + "_called"
		if not _state.flags.has(seen):
			_state.flags[seen] = true
			var def: Dictionary = _data.encounters[encounter]
			if def.get("kind") == "vat":
				_stories.open_vat(_choose(def.target), "call", encounter)
			else:
				_stories.open_special(encounter)
	return true

func _choose(rules: Array) -> int:
	var candidates: Array[int] = []
	for hero: Dictionary in _state.party:
		if hero.hp > 0: candidates.append(hero.slot)
	for rule: String in rules:
		if candidates.size() == 1: break
		if rule == "random":
			return candidates[_dice.die(candidates.size()) - 1]
		var ranked: Array[int] = []
		var best: int = -10000
		for slot: int in candidates:
			var hero: Dictionary = _state.party[slot]
			var score: int = 0
			if rule.begins_with("class:"):
				score = int(hero.class_id == rule.get_slice(":", 1))
			elif rule.begins_with("highest:"):
				score = hero.abilities[rule.get_slice(":", 1)]
			elif rule.begins_with("highest_skill:"):
				score = Characters.skill_bonus(hero, rule.get_slice(":", 1), _data.characters)
			else:
				match rule:
					"highest_humanism": score = hero.humanism
					"lowest_humanism": score = -int(hero.humanism)
					"most_chrome": score = hero.chrome
					"least_addressed": score = -int(hero.addressed)
			if score > best:
				best = score
				ranked.clear()
			if score == best: ranked.append(slot)
		candidates = ranked
	return candidates[0]

func _emit(kind: String, payload: Dictionary = {}) -> void:
	var event: Dictionary = payload.duplicate(true)
	event.type = kind
	event.revision = int(_state.revision) + 1
	_events.append(event)
	_state.last_event = event

func _roll(actor: int, dc: int, bonuses: Dictionary, label: String, edge: int = 0) -> Dictionary:
	var lucky: bool = actor >= 0 and _state.party[actor].lineage == "smallfolk"
	var retry: bool = actor >= 0 and _state.party[actor].get("lucky_uses", 0) > 0
	var roll: Dictionary = _dice.check(dc, bonuses, edge, lucky, retry)
	if roll.retried: _state.party[actor].lucky_uses -= 1
	roll.merge({"actor": actor, "label": label})
	if _state.mode == "vat" and label in ["charm", "wake"]:
		roll.visible_to = [actor]
	elif _state.mode == "vat" and _state.context.phase == "inside":
		var witnesses: Array[int] = []
		for slot in range(3):
			if slot != int(_state.context.actor): witnesses.append(slot)
		roll.visible_to = witnesses
	_state.last_roll = roll
	_emit("roll", roll)
	return roll

func _check(actor: int, skill: String, dc: int, label: String, edge: int = 0, extras: Dictionary = {}) -> Dictionary:
	var hero: Dictionary = _state.party[actor]
	var bonuses: Dictionary = extras.duplicate()
	var gear: int = Items.bonus(hero, "skills", skill)
	if gear != 0: bonuses["objets"] = gear
	bonuses[skill] = Characters.skill_bonus(hero, skill, _data.characters)
	if hero.lineage == "marcher" and skill == "persuasion" and _state.context.get("id") == "z0_refugee":
		edge -= 1
	if hero.feat == "ancient_reader" and skill in ["history", "technology"] \
			and (label in ["winch", "implant", "cut_cables"] or _state.context.get("id") == "z1_tollkeeper"):
		bonuses["lecteur des anciens"] = 2
	return _roll(actor, dc, bonuses, label, edge)

func _save(actor: int, stat: String, dc: int, label: String) -> Dictionary:
	var hero: Dictionary = _state.party[actor]
	var bonuses: Dictionary = {stat: Characters.modifier(hero.abilities[stat]), "maîtrise": 2 if stat in hero.saves else 0}
	if stat == "wis":
		var bonded: Dictionary = _state.party[hero.bond]
		var a: Array = _state.positions[actor]
		var b: Array = _state.positions[hero.bond]
		var dist: int = absi(int(a[0]) - int(b[0])) + absi(int(a[1]) - int(b[1]))
		bonuses["lien"] = int(hero.rank == bonded.rank if _state.mode == "combat" else dist <= 2)
		bonuses["humanisme"] = int(hero.tier == "whole")
	var gear: int = Items.bonus(hero, "saves", stat)
	if gear != 0: bonuses["objets"] = gear
	var edge: int = 0
	if label in ["charm", "terror"]:
		edge -= int(hero.humanism < 50)
		edge += int(hero.lineage == "elf" and label == "charm")
	if stat == "con" and label in ["injury", "bleeding", "infection"] and hero.feat == "hardy": edge += 1
	return _roll(actor, dc, bonuses, label, edge)

func _install_implant(actor: int, implant: Dictionary, id: String) -> void:
	var hero: Dictionary = _state.party[actor]
	hero.implants[implant.slot] = id
	var weapons: Dictionary = _data.characters.weapons
	var previous_bonus: int = Characters.dual_wield_armor(hero, weapons)
	hero.injuries.erase(implant.slot)
	if implant.has("weapon"):
		hero.weapon = implant.weapon
	hero.ac += Characters.dual_wield_armor(hero, weapons) - previous_bonus
	hero.chrome += Shop.chrome_cost(hero, implant)
	_humanism(actor, 0)

func _humanism(actor: int, delta: int, trauma: bool = false) -> void:
	var hero: Dictionary = _state.party[actor]
	if trauma and delta < 0:
		delta -= int(hero.lineage == "elf")
		if hero.feat == "iron_will": delta = mini(-1, delta + 2)
	var before: String = hero.tier
	hero.humanism_max = maxi(0, 100 - int(hero.chrome) - 5 * int(hero.scars))
	hero.humanism = clampi(int(hero.humanism) + delta, 0, int(hero.humanism_max))
	var value: int = hero.humanism
	hero.tier = "whole" if value >= 75 else "shaken" if value >= 50 else "cracked" if value >= 25 else "brink" if value > 0 else "grip"
	for threshold: Array in [[50, "cracked"], [25, "brink"]]:
		if value < int(threshold[0]) and not hero.sequelae.has(threshold[1]):
			hero.sequelae[threshold[1]] = _dice.die(6)
	if before != hero.tier:
		_emit("humanism_tier", {"actor": actor, "tier": hero.tier})

func _items(actor: int, changes: Dictionary) -> void:
	var items: Dictionary = _state.party[actor].items
	for item: String in changes:
		items[item] = int(items.get(item, 0)) + int(changes[item])

func _party_has(item: String) -> bool:
	for hero: Dictionary in _state.party:
		if int(hero.items.get(item, 0)) > 0: return true
	return false

func _afford(actor: int, cost: Dictionary) -> bool:
	for item: String in cost:
		if int(_state.party[actor].items.get(item, 0)) < int(cost[item]): return false
	return true

func _pay(actor: int, cost: Dictionary) -> bool:
	if not _afford(actor, cost): return false
	for item: String in cost:
		_items(actor, {item: -int(cost[item])})
	return true

func _effect(actor: int, effects: Dictionary) -> void:
	if effects.has("humanism"): _humanism(actor, int(effects.humanism))
	if effects.has("witness_humanism"):
		for slot in range(3):
			if slot != actor: _humanism(slot, int(effects.witness_humanism))
	if effects.has("resolve"):
		var hero: Dictionary = _state.party[actor]
		hero.resolve = mini(4 if hero.lineage == "human" else 3, int(hero.resolve) + int(effects.resolve))
	if effects.has("flag"): _state.flags[effects.flag] = true
	for flag: String in effects.get("flags", []): _state.flags[flag] = true
	for flag: String in effects.get("clear_flags", []): _state.flags.erase(flag)
	if effects.has("items"): _items(actor, effects.items)
	if effects.has("text"): _emit("line", {"text": effects.text})
	if effects.has("cutscene"): _emit("cutscene", {"id": str(effects.cutscene), "actor": actor})
	if effects.has("defeat"): _defeat(actor, str(effects.defeat))

func _available(option: Dictionary, actor: int) -> bool:
	return Checks.available(option, _state.party[actor], _state.flags, _data.characters.implants)

func _choice_check(actor: int, row: Dictionary, extras: Dictionary = {}) -> Dictionary:
	var edge: int = Checks.edge(row, _state, _state.party[actor])
	return _check(actor, row.skill, row.dc, row.id, edge, extras)

func _hurt(actor: int, amount: int, critical: bool = false, cause: String = "combat") -> void:
	if amount <= 0: return
	var hero: Dictionary = _state.party[actor]
	if hero.hp == 0:
		if hero.carried:
			hero.carried = false
			_emit("downed", {"actor": actor})
		hero.death_failures += 2 if critical else 1
		if hero.death_failures >= 3: _defeat(actor, cause)
		return
	hero.hp = maxi(0, int(hero.hp) - amount)
	if hero.hp != 0: return
	if hero.lineage == "marcher" and not hero.endured:
		hero.endured = true
		hero.hp = 1
		return
	hero.death_failures = 0
	hero.death_successes = 0
	var zones: Array = ["head", "right_arm", "left_arm", "right_leg", "left_leg", "torso"]
	var zone: String = zones[_dice.die(6) - 1]
	if not hero.injuries.has(zone): hero.injuries[zone] = "wounded"
	_humanism(actor, -5, true)
	for slot in range(3):
		if slot != actor: _humanism(slot, -4 if _state.party[slot].bond == actor else -2, true)
	if _state.mode == "combat": _refresh_mist()
	_emit("downed", {"actor": actor})

func _defeat(actor: int, cause: String) -> void:
	if _state.mode == "defeat": return
	var hero: Dictionary = _state.party[actor]
	hero.hp = 0
	hero.dead = true
	_state.mode = "defeat"
	_state.context = {"actor": actor, "cause": cause}
	_emit("party_defeated", _state.context)

func _carry_fleeing_party(actor: int) -> void:
	for hero: Dictionary in _state.party:
		if hero.hp != 0: continue
		hero.carried = true
		hero.death_successes = 0
		hero.death_failures = 0
	var leader: int = _state.leader
	if _state.party[leader].hp == 0:
		var front: Array = _state.positions[leader]
		_state.positions[leader] = _state.positions[actor]
		_state.positions[actor] = front
		_state.leader = actor

func _to_map() -> void:
	_state.mode = "map"
	_state.context = {}

func _refresh_mist() -> void:
	_state.mist = Mist.calculate(_state, _data.rooms[_state.map], _whispers)
	if _state.mode == "combat":
		_state.context.darkness = _state.mist.dark and not _state.context.fire

func _tick_mist() -> void:
	_state.clock += 1
	_shop.tick_implants()
	for hero: Dictionary in _state.party:
		if hero.get("torch_lit", false):
			hero.torch_steps = maxi(0, int(hero.torch_steps) - 1)
			hero.torch_lit = hero.torch_steps > 0
		hero.lantern_ticks = maxi(0, int(hero.get("lantern_ticks", 0)) - 1)
	for room_id: String in _state.ground_lanterns:
		for lantern: Dictionary in _state.ground_lanterns[room_id]:
			lantern.ticks = maxi(0, int(lantern.ticks) - 1)
	_refresh_mist()
	if not _state.mist.dark:
		_state.dark_ticks = 0
		return
	_state.dark_ticks += 1
	if int(_state.dark_ticks) % 2 == 0:
		for hero: Dictionary in _state.party:
			_humanism(hero.slot, -1)
		_refresh_mist()

func _light_command(option: Variant, target: Variant, actor: int) -> bool:
	var hero: Dictionary = _state.party[actor]
	var position: Array = _state.positions[_state.leader]
	var available_hand: bool = not Mist.holds_light(hero) and hero.injuries.get("left_arm") != "lost"
	match option:
		"light_torch":
			if not available_hand: return false
			if int(hero.torch_steps) == 0:
				if not _pay(actor, {"torch": 1}): return false
				hero.torch_steps = Mist.TORCH_TICKS
			hero.torch_lit = true
		"extinguish_torch":
			if not hero.torch_lit: return false
			hero.torch_lit = false
		"light_lantern":
			if not available_hand or not _afford(actor, {"lantern": 1}) or not _pay(actor, {"oil": 1}): return false
			hero.lantern_ticks = Mist.LANTERN_TICKS
		"drop_lantern":
			return _drop_lantern(hero, position)
		"pick_lantern":
			if _afford(actor, {"lantern": 1}): return false
			var lanterns: Array = _state.ground_lanterns.get(_state.map, [])
			for index in lanterns.size():
				var lamp: Dictionary = lanterns[index]
				if lamp.id != target or lamp.position != position or (lamp.ticks > 0 and not available_hand):
					continue
				_items(actor, {"lantern": 1})
				hero.lantern_ticks = lamp.ticks
				lanterns.remove_at(index)
				return true
			return false
		"toggle_fixed":
			for light: Dictionary in _data.rooms[_state.map].lights:
				if light.id != target or not light.get("toggleable", false): continue
				var tile: Array = light.get("position", [light.get("x"), light.get("y")])
				if absi(int(tile[0]) - int(position[0])) + absi(int(tile[1]) - int(position[1])) > 1:
					return false
				_state.room_lights[light.id] = not _state.room_lights.get(light.id, light.get("lit", false))
				if light.has("terrain_flag"):
					if _state.room_lights[light.id]:
						_state.flags[light.terrain_flag] = true
					else:
						_state.flags.erase(light.terrain_flag)
				return true
			return false
		_: return false
	return true

func _drop_lantern(hero: Dictionary, position: Array) -> bool:
	if not _pay(hero.slot, {"lantern": 1}): return false
	if not _state.ground_lanterns.has(_state.map):
		_state.ground_lanterns[_state.map] = []
	_state.ground_lanterns[_state.map].append({"id": "ground_lantern_%d" % _state.next_lantern,
		"position": position.duplicate(), "ticks": hero.lantern_ticks})
	_state.next_lantern += 1
	hero.lantern_ticks = 0
	return true

func _write_checkpoint() -> bool:
	var temporary: String = _save_path + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null: return false
	file.store_string(JSON.stringify({"version": SAVE_VERSION, "checkpoint": _checkpoint,
		"saved_at": Time.get_unix_time_from_system()}, "", true, true))
	var written: bool = file.get_error() == OK
	file.close()
	return written and DirAccess.rename_absolute(temporary, _save_path) == OK

func _load_checkpoint() -> bool:
	if _save_path.is_empty() or not FileAccess.file_exists(_save_path): return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_save_path))
	if not parsed is Dictionary or parsed.get("version") != SAVE_VERSION: return false
	return _restore_checkpoint(parsed.get("checkpoint"))

func _restore_checkpoint(saved: Variant) -> bool:
	if not saved is Dictionary or saved.get("mode") != "map" \
			or not Characters.is_integer(saved.get("leader")) or saved.leader < 0 or saved.leader >= 3 \
			or not saved.get("party") is Array or saved.party.size() != 3 \
			or not saved.get("positions") is Array or saved.positions.size() != 3 \
			or not saved.get("flags") is Dictionary or not Characters.is_integer(saved.get("steps")):
		return false
	var room_id: Variant = LEGACY_ROOMS.get(saved.get("map"), saved.get("map"))
	if not _data.rooms.has(room_id):
		return false
	var tiles: Array = _data.rooms[room_id].tiles
	for slot in range(3):
		var tile: Variant = saved.positions[slot]
		var hero: Variant = saved.party[slot]
		if not tile is Array or tile.size() != 2 or not Characters.is_integer(tile[0]) or not Characters.is_integer(tile[1]): return false
		if tile[1] < 0 or tile[1] >= tiles.size() or tile[0] < 0 or tile[0] >= tiles[int(tile[1])].length(): return false
		if not hero is Dictionary or hero.get("slot") != slot or not Characters.is_integer(hero.get("hp")) \
				or not _data.characters.classes.has(hero.get("class_id")) or not hero.get("items") is Dictionary \
				or not hero.get("abilities") is Dictionary or not hero.get("appearance") is Dictionary:
			return false
	saved = _restore_integers(saved.duplicate(true))
	saved.map = room_id
	saved.zone = _data.rooms[room_id].zone
	var legacy_lanterns: bool = not saved.has("ground_lanterns")
	var legacy_fixed_lights: bool = not saved.has("room_lights")
	saved.merge({"clock": saved.steps, "dark_ticks": 0, "room_lights": {}, "ground_lanterns": {}, "next_lantern": 0})
	var torch_limit := Items.max_torch_steps()
	for hero: Dictionary in saved.party:
		hero.merge({"torch_lit": hero.get("torch_steps", 0) > 0, "lantern_ticks": 0})
		hero.torch_steps = clampi(int(hero.get("torch_steps", 0)), 0, torch_limit)
	for flag: String in LEGACY_Z0_FLAGS + LEGACY_Z1_FLAGS:
		if saved.flags.has(flag):
			var prefix := "z0_" if flag in LEGACY_Z0_FLAGS else "z1_"
			saved.flags[prefix + flag] = saved.flags[flag]
			saved.flags.erase(flag)
	if legacy_fixed_lights:
		for room: Dictionary in _data.rooms.values():
			for light: Dictionary in room.lights:
				if light.has("terrain_flag") and saved.flags.has(light.terrain_flag):
					saved.room_lights[light.id] = true
	saved.merge({"revision": _state.revision, "context": {}, "last_roll": {}, "last_event": {}}, true)
	_state = saved
	if legacy_lanterns and not _party_has("lantern"):
		_items(_state.leader, _data.characters.get("party_supplies", {}))
	_refresh_mist()
	_checkpoint = snapshot()
	_emit("restored", {"map": _state.map, "positions": _state.positions})
	return true

func _restore_integers(value: Variant) -> Variant:
	if value is Dictionary:
		for key: Variant in value:
			value[key] = _restore_integers(value[key])
	elif value is Array:
		for index in value.size():
			value[index] = _restore_integers(value[index])
	elif value is float and Characters.is_integer(value):
		return int(value)
	return value
