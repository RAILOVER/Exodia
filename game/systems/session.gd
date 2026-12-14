extends RefCounted

signal state_changed(snapshot: Dictionary)
signal event_emitted(event: Dictionary)

const Dice = preload("res://systems/dice.gd")
const Characters = preload("res://systems/characters.gd")
const Combat = preload("res://systems/combat.gd")
const Stories = preload("res://systems/stories.gd")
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

func _init(authority: bool = true, seed_value: int = -1) -> void:
	_authority = authority
	_dice = Dice.new(seed_value)
	for key: String in ["characters", "enemies", "encounters", "dialogues", "gates"]:
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % key))
		assert(parsed is Dictionary, "Invalid gameplay data: " + key)
		_data[key] = parsed
	_state = {"revision": 0, "mode": "creation", "party": [{}, {}, {}], "leader": 0}
	_combat = Combat.new(self)
	_stories = Stories.new(self)

func snapshot() -> Dictionary:
	return _state.duplicate(true)

func view_for(slot: int) -> Dictionary:
	var view: Dictionary = snapshot()
	var context: Dictionary = view.get("context", {})
	if view.mode == "vat":
		if context.actor != slot:
			for key: String in ["prompt", "options", "wake_failures", "advantage", "vision_beat"]:
				context.erase(key)
			if context.phase == "inside": context.turn_used.erase(str(context.actor))
		elif context.phase == "inside":
			for key: String in ["sleep", "glass_hp", "cables", "cable_damage", "disconnect", "humanism_loss", "start_hp"]:
				context.erase(key)
			context.turn_used = {str(slot): true} if context.turn_used.has(str(slot)) else {}
	if view.mode == "special" and context.engaged == slot:
		context.clues.erase("shadow")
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
			return _combat.command(command, actor)
		"dialogue", "special", "vat":
			return _stories.command(command, actor)
	return false

func _start(leader: int) -> void:
	_state.merge({"mode": "map", "leader": leader, "flags": {}, "steps": 0, "xp": 0, "xp_awards": {},
		"map": "outside", "positions": [], "context": {}, "last_roll": {}, "last_event": {}}, true)
	_place("outside")
	_checkpoint = snapshot()
	var camp: Dictionary = _nearby_definition("camp")
	var order: Array[int] = _march_order()
	for index in range(3):
		_checkpoint.positions[order[index]] = [int(camp.x) + index, int(camp.y)]
	_emit("intro", {"text": "Trois envoyés. Une chaussée noyée de nuit. Les portes sont barrées de l’intérieur."})

func _march_order() -> Array[int]:
	var order: Array[int] = [int(_state.leader)]
	for slot in range(3):
		if slot != int(_state.leader):
			order.append(slot)
	return order

func _place(map_id: String) -> void:
	_state.map = map_id
	_state.positions = [[], [], []]
	var order: Array[int] = _march_order()
	for index in range(3):
		var tile: Array = _data.gates[map_id].spawn[index]
		_state.positions[order[index]] = [int(tile[0]), int(tile[1])]

func _nearby_definition(id: String) -> Dictionary:
	for event: Dictionary in _data.gates[_state.map].events:
		if event.id == id:
			return event
	return {}

func _distance(tile: Array, event: Dictionary) -> int:
	return absi(int(tile[0]) - int(event.x)) + absi(int(tile[1]) - int(event.y))

func _within(id: String) -> bool:
	for event: Dictionary in _data.gates[_state.map].events:
		if id == event.id and _distance(_state.positions[_state.leader], event) <= int(event.range):
			return true
	return false

func _map_command(command: Dictionary, actor: int) -> bool:
	var option: Variant = command.get("option")
	var hero: Dictionary = _state.party[actor]
	match command.type:
		"advance":
			return _advance_hero(hero, command)
		"craft":
			if not _within("camp") or hero.class_id != "mechanist" or not option is String: return false
			var technique: Dictionary = _data.characters.techniques.get(option, {})
			var limit: int = maxi(0, Characters.modifier(hero.abilities.int) + 1)
			if not technique.get("gadget", false) or hero.get("crafts_left", 0) <= 0 or limit == 0 \
					or not _pay(actor, {"scrap": 1}): return false
			hero.crafts_left -= 1
			_items(actor, {option: 1})
			_emit("gadget_crafted", {"actor": actor, "id": option})
			return true
		"move":
			if actor != _state.leader or option not in DELTAS:
				return false
			return _move(DELTAS[option])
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
					if not _pay(actor, {"torch": 1}): return false
					hero.torch_steps = 80
				"potion":
					if not _pay(actor, {"potion": 1}): return false
					hero.hp = mini(int(hero.hp_max), int(hero.hp) + int(_dice.damage(4, 2, 2).total))
				_: return false
			return true
		"interact":
			if not option is String or not _within(option):
				return false
			return _interact(option, actor, command)
		"summary":
			if actor != _state.leader or not _state.flags.has("vat_done"): return false
			_state.mode = "summary"
			return true
	return false

func _move(delta: Array) -> bool:
	var here: Array = _state.positions[_state.leader]
	var x: int = int(here[0]) + int(delta[0])
	var y: int = int(here[1]) + int(delta[1])
	var tiles: Array = _data.gates[_state.map].tiles
	if y < 0 or y >= tiles.size() or x < 0 or x >= tiles[y].length() or tiles[y][x] in ["#", "="]:
		return false
	var order: Array[int] = _march_order()
	var old: Array = _state.positions.duplicate()
	_state.positions[order[0]] = [x, y]
	_state.positions[order[1]] = old[order[0]]
	_state.positions[order[2]] = old[order[1]]
	_state.steps += 1
	for hero: Dictionary in _state.party:
		hero.torch_steps = maxi(0, int(hero.torch_steps) - 1)
		if int(_state.steps) % 25 == 0:
			var loss: int = 5
			if Characters.has_feat(hero, "iron_stomach"):
				loss = 3 if int(_state.steps) % 100 == 0 else 4
			hero.satiety = maxi(0, int(hero.satiety) - loss)
			if hero.satiety == 0:
				if hero.hp == 1:
					_defeat(hero.slot, "starvation")
					return true
				_hurt(hero.slot, 1, false, "starvation")
				if _state.mode == "defeat": return true
	if _state.map == "outside":
		if _within("headless") and not _state.flags.has("headless_seen"):
			_state.flags.headless_seen = true
			_emit("clue", {"text": "Trois corps sans tête. Aucun ne s’est défendu."})
		if _within("lost_beauty") and not _state.flags.has("lost_beauty_done"):
			if not _state.flags.has("lost_beauty_passed"):
				_stories.open_special("lost_beauty")
		else:
			_state.flags.erase("lost_beauty_passed")
		if y >= 16 and y <= 23 and not _state.flags.has("bridge_seen"):
			_state.flags.bridge_seen = true
			for hero: Dictionary in _state.party:
				if hero.hp <= 0: continue
				if Characters.has_feat(hero, "keen_eye") or 10 + Characters.skill_bonus(hero, "perception", _data.characters) >= 12:
					_emit("clue", {"actor": hero.slot, "text": " ! Des pas de métal, de l’autre côté du pont."})
					break
		if _state.mode == "map" and _within("sentinel") and not _state.flags.has("sentinel_done") \
				and not _state.flags.has("sentinel_passed"):
			var tile: Array = _state.positions[_state.leader]
			_combat.open("sentinel", "bridge" if int(tile[1]) >= 16 else "esplanade")
	return true

static func has_two_standing_heroes(party: Array) -> bool:
	var standing: int = 0
	for hero: Dictionary in party:
		if hero.hp > 0:
			standing += 1
			if standing == 2: return true
	return false

func _interact(id: String, actor: int, command: Dictionary) -> bool:
	var hero: Dictionary = _state.party[actor]
	var method: Variant = command.get("method")
	match id:
		"camp":
			if method == "anchor" and hero.get("anchor_used", false): return false
			if method == "absolution":
				var target: Variant = command.get("target")
				if hero.class_id != "confessor" or hero.get("absolution_used", false) or not Characters.is_integer(target) or target < 0 or target > 2:
					return false
				hero.absolution_used = true
				_humanism(int(target), maxi(0, _dice.die(8) + Characters.modifier(hero.abilities.wis)))
				_emit("technique", {"actor": actor, "id": "absolution", "target": int(target)})
				return true
			if method == "short_rest":
				for member: Dictionary in _state.party:
					for technique: String in ["second_wind", "action_surge", "stimulant", "turn_corrupted"]: member.technique_uses.erase(technique)
					if member.class_id == "occultist" and not member.get("arcane_recovery_used", false):
						var budget: int = ceili(int(member.level) / 2.0)
						for rank: int in [3, 2, 1]:
							var count: int = mini(int(member.spent_slots[rank - 1]), int(budget / float(rank)))
							if count == 0: continue
							member.arcane_recovery_used = true
							member.spent_slots[rank - 1] -= count
							budget -= rank * count
				_emit("short_rest", {"actor": actor})
				return true
			for member: Dictionary in _state.party:
				var downed: bool = member.hp == 0
				if downed:
					member.hp = 1
					member.carried = false
					member.death_failures = 0
					member.death_successes = 0
				if method == "rest":
					member.hp_max -= int(member.get("aid_hp", 0))
					member.aid_hp = 0
					member.technique_uses.clear()
					member.spent_slots = [0, 0, 0]
					member.states.clear()
					member.absolution_used = false
					member.arcane_recovery_used = false
					if member.class_id == "mechanist":
						member.crafts_left = maxi(0, Characters.modifier(member.abilities.int) + 1)
					var fed: bool = _pay(member.slot, {"ration": 1})
					member.hp = member.hp_max if fed else maxi(int(member.hp), ceili(int(member.hp_max) / 2.0))
					if fed:
						member.satiety = mini(100, int(member.satiety) + 40)
						_humanism(member.slot, 15 if Characters.has_feat(member, "flesh_first") and member.implants.is_empty() else 10)
					if Characters.has_feat(member, "lucky"): member.lucky_uses = 2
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
		"refugee":
			if _state.flags.has("refugee_done"): return false
			_stories.open_dialogue("refugee")
		"sentinel", "bridge":
			if _state.flags.has("sentinel_done"): return false
			var tile: Array = _state.positions[_state.leader]
			if method == "stealth":
				if not has_two_standing_heroes(_state.party): return false
				var successes: int = 0
				for member: Dictionary in _state.party:
					if member.hp <= 0: continue
					successes += int(_check(member.slot, "stealth", 12, "group_stealth").success)
				if successes >= 2:
					_state.flags.sentinel_passed = true
					return true
			_combat.open("sentinel", "bridge" if id == "bridge" or int(tile[1]) >= 16 else "esplanade")
		"charnel":
			if _state.flags.has("charnel_seen"): return false
			_state.flags.charnel_seen = true
			for member: Dictionary in _state.party:
				var saved: bool = _save(member.slot, "wis", 12, "terror").success
				_humanism(member.slot, -2 if saved else -4, true)
			if _check(actor, "investigation", 12, "charnel").success:
				_items(actor, {"ration": 1, "potion": 1})
			_emit("clue", {"text": "Au milieu des corps, des pleurs montent du sentier est."})
		"postern":
			if not _party_has("postern_key") and not _check(actor, "sleight", 12, id).success: return true
			_enter_guardroom()
		"winch":
			if method == "assist" and not has_two_standing_heroes(_state.party): return false
			var skill: String = "athletics" if method in ["athletics", "assist"] else "technology"
			if _check(actor, skill, 15 if skill == "athletics" else 12, id, 1 if method == "assist" else 0).success:
				_state.flags.gate_open = true
				_emit("gate_open", {"text": "La herse remonte."})
		"gate":
			if not (_state.flags.has("gate_open") or _state.flags.has("password")): return false
			_enter_guardroom()
		"exit":
			_place("outside")
			var order: Array[int] = _march_order()
			for index in range(3):
				_state.positions[order[index]] = [11, 2 + index]
		"journal":
			if _state.flags.has("journal_seen"): return false
			_state.flags.journal_seen = true
			_items(actor, {"ration": 2, "bandage": 1})
			_emit("clue", {"text": "Journal : « Nous étions trois. La porte s’est refermée derrière nous. »"})
		"vat":
			if _state.flags.has("vat_done"): return false
			if method == "examine":
				if _check(actor, "investigation", 10, id).success:
					_emit("clue", {"text": "L’insigne sous le verre est le vôtre. La silhouette respire."})
			else:
				_stories.open_vat(actor, "inside")
		"table":
			if method not in ["medicine", "technology"]: return false
			var implant: Dictionary = _data.characters.implants.armed_arm
			if _state.flags.has("implant_used"): return false
			if _check(actor, method, implant.dc, "implant").success:
				var weapons: Dictionary = _data.characters.weapons
				var previous_bonus: int = Characters.dual_wield_armor(hero, weapons)
				_install_implant(actor, implant, "armed_arm")
				hero.injuries.erase(implant.slot)
				hero.weapon = implant.weapon
				hero.ac += Characters.dual_wield_armor(hero, weapons) - previous_bonus
				_state.flags.implant_used = true
		"oil_barrel", "water_barrel", "braziers":
			if _state.flags.has(id): return false
			_state.flags[id] = true
			_emit("terrain", {"text": "Vous préparez le décor avant le combat."})
		_:
			var event: Dictionary = _nearby_definition(id)
			if event.has("requires_flag") and not _state.flags.has(event.requires_flag): return false
			if event.has("destination"):
				_place(event.destination)
			elif event.has("vat") and not _state.flags.has(id + "_done"):
				var vat: Dictionary = _stories.vat_definition(event.vat)
				_stories.open_vat(_choose(vat.target), "call", event.vat, id)
			elif event.has("fragment"):
				_discover(event.fragment, event.text)
			elif event.has("text"):
				_emit("line", {"text": event.text})
			elif event.has("dialogue") and not _state.flags.has(event.dialogue + "_done"):
				_stories.open_dialogue(event.dialogue)
			elif event.has("enemy") and not _state.flags.has(event.enemy + "_done"):
				_combat.open(event.enemy, event.get("terrain", "esplanade"), false, event.enemy + "_done")
			elif event.has("encounter") and not _state.flags.has(event.encounter + "_done"):
				_stories.open_special(event.encounter)
			else: return false
	return true

func _discover(id: String, text: String) -> void:
	_state.flags[id] = true
	_emit("clue", {"id": id, "text": text})
	_award_xp("discovery", id)

func _award_xp(kind: String, id: String, amount: int = -1) -> void:
	var key: String = kind + ":" + id
	if _state.xp_awards.has(key): return
	if amount < 0: amount = int(_data.characters.progression.rewards[kind])
	if amount <= 0: return
	_state.xp_awards[key] = true
	_state.xp += amount
	_emit("xp_gained", {"source": kind, "id": id, "amount": amount, "xp": _state.xp})
	var rules: Dictionary = _data.characters.progression
	for hero: Dictionary in _state.party:
		while hero.level < rules.xp_thresholds.size() and _state.xp >= rules.xp_thresholds[hero.level]:
			hero.level += 1
			var gain: int = Characters.hp_gain(hero, _data.characters.classes[hero.class_id])
			hero.hp_max += gain
			if hero.hp > 0: hero.hp += gain
			for milestone: float in rules.advancements:
				if hero.level == int(milestone): hero.advancements.append(hero.level)
			_emit("level_up", {"actor": hero.slot, "level": hero.level, "hp_gain": gain})

func _advance_hero(hero: Dictionary, command: Dictionary) -> bool:
	var choice: Variant = command.get("option")
	var value: Variant = command.get("value")
	if choice == "path":
		if hero.level < 3 or hero.has("path") or not value is String \
				or not _data.characters.progression.paths[hero.class_id].has(value): return false
		hero.path = value
		_emit("advancement_chosen", {"actor": hero.slot, "level": 3, "choice": choice, "value": value})
		return true
	if hero.advancements.is_empty(): return false
	if choice == "ability":
		if value not in Characters.ABILITIES or hero.abilities[value] > 18: return false
		if value == "dex":
			var cap: int = hero.dex_cap
			hero.ac += mini(cap, Characters.modifier(hero.abilities.dex + 2)) - mini(cap, Characters.modifier(hero.abilities.dex))
		elif value == "con":
			hero.hp_max += hero.level
			hero.hp += hero.level
		hero.abilities[value] += 2
	elif choice == "feat":
		if not value is String or not _data.characters.feats.has(value) or value in hero.feats: return false
		if value == "flesh_first" and not hero.implants.is_empty(): return false
		if value == "silver_tongue" and hero.abilities.cha >= 20: return false
		hero.feats.append(value)
		match value:
			"tough":
				hero.hp_max += 2 * hero.level
				hero.hp += 2 * hero.level
			"dual_wielder": hero.ac += Characters.dual_wield_armor(hero, _data.characters.weapons)
			"silver_tongue": hero.abilities.cha += 1
			"lucky": hero.lucky_uses = 2
	else: return false
	var level: int = hero.advancements.pop_front()
	_emit("advancement_chosen", {"actor": hero.slot, "level": level, "choice": choice, "value": value})
	return true

func _enter_guardroom() -> void:
	_place("guardroom")
	if not _state.flags.has("vat_called"):
		_state.flags.vat_called = true
		_stories.open_vat(_choose(_data.encounters.vat.target), "call")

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
	bonuses[skill] = Characters.skill_bonus(hero, skill, _data.characters)
	if hero.states.erase("guided"):
		bonuses["assistance"] = _dice.die(4)
		_emit("status_changed", {"actor": actor, "status":"guided", "rounds":0})
	if hero.states.has("poisoned"): edge -= 1
	if hero.lineage == "marcher" and skill == "persuasion" and _state.context.get("id") == "refugee":
		edge -= 1
	if Characters.has_feat(hero, "ancient_reader") and skill in ["history", "technology"] \
			and (label in ["winch", "implant", "cut_cables"] or _state.context.get("id") == "tollkeeper"):
		bonuses["lecteur des anciens"] = 2
	return _roll(actor, dc, bonuses, label, edge)

func _save(actor: int, stat: String, dc: int, label: String) -> Dictionary:
	var hero: Dictionary = _state.party[actor]
	var bonuses: Dictionary = {stat: Characters.modifier(hero.abilities[stat]), "maîtrise": Characters.proficiency(hero) if stat in hero.saves else 0}
	if (hero.states.has("stunned") or hero.states.has("paralyzed")) and stat in ["str", "dex"]:
		_emit("save_failed", {"actor":actor, "reason":"incapacitated", "label":label})
		return {"success":false}
	if hero.states.has("blessed"): bonuses["bénédiction"] = _dice.die(4)
	if stat == "wis":
		var bonded: Dictionary = _state.party[hero.bond]
		var a: Array = _state.positions[actor]
		var b: Array = _state.positions[hero.bond]
		var dist: int = absi(int(a[0]) - int(b[0])) + absi(int(a[1]) - int(b[1]))
		bonuses["lien"] = int(hero.rank == bonded.rank if _state.mode == "combat" else dist <= 2)
		bonuses["humanisme"] = int(hero.tier == "whole")
	var edge: int = 0
	if label in ["charm", "terror"]:
		edge -= int(hero.humanism < 50)
		edge += int(hero.lineage == "elf" and label == "charm")
	if stat == "con" and label in ["injury", "bleeding", "infection"] and Characters.has_feat(hero, "hardy"): edge += 1
	if stat == "dex" and hero.states.has("restrained"): edge -= 1
	if stat == "str" and hero.states.has("rage"): edge += 1
	return _roll(actor, dc, bonuses, label, edge)

func _install_implant(actor: int, implant: Dictionary, id: String) -> void:
	var hero: Dictionary = _state.party[actor]
	hero.implants[implant.slot] = id
	var discount: int = 2 if Characters.has_feat(hero, "chrome_tolerance") else 0
	hero.chrome += maxi(1, int(implant.cost) - discount)
	_humanism(actor, 0)

func _humanism(actor: int, delta: int, trauma: bool = false) -> void:
	var hero: Dictionary = _state.party[actor]
	if trauma and delta < 0:
		delta -= int(hero.lineage == "elf")
		if Characters.has_feat(hero, "iron_will"): delta = mini(-1, delta + 2)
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
	if effects.has("flag"):
		_state.flags[effects.flag] = true
		if str(effects.flag).begins_with("LORE_"): _award_xp("discovery", effects.flag)
	if effects.has("items"): _items(actor, effects.items)
	if effects.has("text"): _emit("line", {"text": effects.text})

func _available(option: Dictionary, actor: int) -> bool:
	var hero: Dictionary = _state.party[actor]
	return (not option.has("class_id") or option.class_id == hero.class_id) \
		and (not option.has("min_humanism") or hero.humanism >= option.min_humanism) \
		and (not option.has("max_humanism") or hero.humanism <= option.max_humanism) \
		and (not option.has("min_chrome") or hero.chrome >= option.min_chrome or hero.implants.values().has("auxiliary_cortex")) \
		and (not option.has("requires_flag") or _state.flags.has(option.requires_flag)) \
		and _afford(actor, option.get("cost", {}))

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

func _write_checkpoint() -> bool:
	var temporary: String = _save_path + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null: return false
	file.store_string(JSON.stringify({"version": SAVE_VERSION, "checkpoint": _checkpoint}))
	var written: bool = file.get_error() == OK
	file.close()
	return written and DirAccess.rename_absolute(temporary, _save_path) == OK

func _load_checkpoint() -> bool:
	if _save_path.is_empty() or not FileAccess.file_exists(_save_path): return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_save_path))
	if not parsed is Dictionary or parsed.get("version") != SAVE_VERSION: return false
	var saved: Variant = parsed.get("checkpoint")
	if not saved is Dictionary or saved.get("mode") != "map" or not _data.gates.has(saved.get("map")) \
			or not Characters.is_integer(saved.get("leader")) or saved.leader < 0 or saved.leader >= 3 \
			or not saved.get("party") is Array or saved.party.size() != 3 \
			or not saved.get("positions") is Array or saved.positions.size() != 3 \
			or not saved.get("flags") is Dictionary or not Characters.is_integer(saved.get("steps")):
		return false
	var tiles: Array = _data.gates[saved.map].tiles
	for slot in range(3):
		var tile: Variant = saved.positions[slot]
		var hero: Variant = saved.party[slot]
		if not tile is Array or tile.size() != 2 or not Characters.is_integer(tile[0]) or not Characters.is_integer(tile[1]): return false
		if tile[1] < 0 or tile[1] >= tiles.size() or tile[0] < 0 or tile[0] >= tiles[int(tile[1])].length(): return false
		if not hero is Dictionary or hero.get("slot") != slot or not Characters.is_integer(hero.get("hp")) \
				or not _data.characters.classes.has(hero.get("class_id")) or not hero.get("items") is Dictionary \
				or not hero.get("abilities") is Dictionary or not hero.get("appearance") is Dictionary:
			return false
	saved = _restore_integers(saved)
	saved.merge({"xp": 0, "xp_awards": {}})
	for hero: Dictionary in saved.party:
		hero.merge({"level": 1, "feats": [hero.feat], "advancements": [], "dex_cap": 10,
			"states": {}, "technique_uses": {}, "spent_slots": [0, 0, 0]})
		for kit: Dictionary in _data.characters.classes[hero.class_id].kits:
			if kit.weapon == hero.weapon and kit.get("secondary", "") == hero.secondary:
				hero.dex_cap = int(kit.get("dex_cap", 10))
				break
	saved.merge({"revision": _state.revision, "context": {}, "last_roll": {}, "last_event": {}}, true)
	_checkpoint = saved.duplicate(true)
	_state = saved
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
