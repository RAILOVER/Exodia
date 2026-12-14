extends RefCounted

const Characters = preload("res://systems/characters.gd")

var _owner: WeakRef
var _session: RefCounted:
	get: return _owner.get_ref()

func _init(session: RefCounted) -> void:
	_owner = weakref(session)

func open(id: String, terrain: String, surprise: bool = false, completion: String = "") -> void:
	var def: Dictionary = _session._data.enemies[id]
	var party: Array = _session._state.party
	var foe: Dictionary = {"hp": int(def.hp), "rank": def.rank, "zones": {}, "stun": false, "states": {}}
	for hero: Dictionary in party:
		hero.carried = false
		if hero.hp > 0 and hero.class_id == "huntsman": surprise = false
	for zone: String in def.zones: foe.zones[zone] = int(def.zones[zone].hp)
	var initiatives: Array[Dictionary] = []
	for slot in range(4):
		var dex: int = int(def.dex) if slot == 3 else Characters.modifier(party[slot].abilities.dex)
		var score: int = _session._dice.die(4) + dex
		if slot != 3 and Characters.has_feat(party[slot], "alert"): score += 2
		initiatives.append({"slot": slot, "score": score, "dex": dex, "tie": _session._dice.die(1000)})
	initiatives.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.score != b.score: return a.score > b.score
		if a.dex != b.dex: return a.dex > b.dex
		return a.tie > b.tie)
	var order: Array[int] = []
	for entry: Dictionary in initiatives: order.append(entry.slot)
	var esplanade: bool = terrain == "esplanade"
	var oil: bool = esplanade and _session._state.flags.has("oil_barrel")
	var fire: bool = esplanade and _session._state.flags.has("braziers")
	var scenery: Dictionary = {"ignite": true} if fire else {}
	_session._state.mode = "combat"
	_session._state.context = {"id": id, "terrain": terrain, "foe": foe, "order": order, "index": 0,
		"round": 1, "swapped": false, "announcement": {}, "talked": {}, "guard": {}, "help": {},
		"surprise": surprise, "oil": oil, "fire": fire, "water": false, "scenery": scenery, "last_cut": -2,
		"completion": completion if not completion.is_empty() else id + "_done", "dark": def.get("dark", false)}
	_session._emit("combat_started", {"id": id, "terrain": terrain, "initiative": initiatives})
	if def.has("trauma_die"):
		var loss: int = _session._dice.die(def.trauma_die)
		for slot in range(3):
			var saved: bool = _session._save(slot, "wis", def.trauma_dc, "terror").success
			_session._humanism(slot, -(ceili(loss / 2.0) if saved else loss), true)
	if fire and oil: _explode()
	if _session._state.mode == "combat": _ready_turn()

func _front_alive() -> bool:
	for hero: Dictionary in _session._state.party:
		if hero.hp > 0 and hero.rank == "front": return true
	return false

func can_strike(actor: int, secondary: bool = false) -> bool:
	var hero: Dictionary = _session._state.party[actor]
	var weapon_id: String = hero.secondary if secondary else hero.weapon
	if weapon_id.is_empty() or (hero.injuries.get("right_arm") == "lost" and not secondary): return false
	var weapon: Dictionary = _session._data.characters.weapons[weapon_id]
	return not weapon.get("ranged", false) or _session._afford(actor, {weapon.get("ammo", "bolts"): 1})

func strike(actor: int, ac: int, aim: int, edge: int, label: String, secondary: bool = false, power: bool = false) -> Dictionary:
	if not can_strike(actor, secondary): return {}
	var hero: Dictionary = _session._state.party[actor]
	var weapon_id: String = hero.secondary if secondary else hero.weapon
	var weapon: Dictionary = _session._data.characters.weapons[weapon_id]
	var ranged: bool = weapon.get("ranged", false)
	if ranged: _session._pay(actor, {weapon.get("ammo", "bolts"): 1})
	var stat: int = Characters.modifier(hero.abilities.dex if ranged else hero.abilities.str)
	if weapon.get("finesse", false): stat = maxi(stat, Characters.modifier(hero.abilities.dex))
	var bonus: Dictionary = {"arme": stat, "maîtrise": Characters.proficiency(hero), "visée": aim}
	if hero.states.has("stimulated"): bonus["stimulant"] = _session._dice.die(4)
	if hero.states.has("blessed"): bonus["bénédiction"] = _session._dice.die(4)
	if power: bonus["arme lourde"] = -5
	var roll: Dictionary = _session._roll(actor, ac, bonus, label, edge)
	if not roll.success: return {}
	var damage_stat: int = 0 if secondary and not ranged and not Characters.has_feat(hero, "dual_wielder") else stat
	var damage: Dictionary = _session._dice.damage(weapon.die, 2 if roll.natural == 20 else 1, damage_stat + (10 if power else 0))
	var event := {"actor": actor, "roll": damage}
	if _session._state.mode == "vat":
		var witnesses: Array[int] = []
		for slot in range(3):
			if slot != int(_session._state.context.actor): witnesses.append(slot)
		event.visible_to = witnesses
	_session._emit("damage_roll", event)
	return damage

func _attack_edge(context: Dictionary, hero: Dictionary) -> int:
	return int(context.help.erase(str(hero.slot))) - int(hero.injuries.get("head") == "lost") \
		- int(hero.states.has("restrained") or hero.states.has("blinded") or hero.states.has("poisoned")) \
		+ int(context.foe.states.has("restrained") or context.foe.states.has("blinded"))

func command(cmd: Dictionary, actor: int) -> bool:
	if cmd.type != "combat": return false
	var c: Dictionary = _session._state.context
	var hero: Dictionary = _session._state.party[actor]
	if c.order[c.index] != actor or hero.hp <= 0: return false
	var option: Variant = cmd.get("option")
	var target: Variant = cmd.get("target")
	var def: Dictionary = _session._data.enemies[c.id]
	var foe: Dictionary = c.foe
	match option:
		"technique":
			return _technique(cmd, actor, c, def)
		"recover":
			if target not in ["prone", "restrained", "burning"] or not hero.states.has(target): return false
			if target == "prone":
				if c.get("bonus_used", false): return false
				c.bonus_used = true
				_clear_state(hero, target, actor)
				return true
			if target == "burning" or _session._check(actor, "athletics", 13, "escape_restraint").success:
				_clear_state(hero, target, actor)
		"swap":
			if c.swapped or hero.states.has("restrained") or hero.injuries.get("left_leg") == "lost" or hero.injuries.get("right_leg") == "lost": return false
			hero.rank = "back" if hero.rank == "front" else "front"
			c.swapped = true
			if Characters.has_feat(hero, "mobile") or hero.lineage not in ["smallfolk", "dwarf"]: return true
		"attack":
			if target != "torso" and hero.states.has("blinded"): return false
			var dark: bool = c.get("dark", false) and c.get("lit_until", 0) <= c.round and not c.fire \
				and not _session._state.party.any(func(member: Dictionary) -> bool: return member.torch_steps > 0)
			if dark and target != "torso": return false
			if target != "torso" and target not in foe.zones: return false
			if target != "torso" and foe.zones[target] <= 0: return false
			var secondary: bool = cmd.get("secondary", false) == true
			if not can_strike(actor, secondary): return false
			var weapon_id: String = hero.secondary if secondary else hero.weapon
			var weapon: Dictionary = _session._data.characters.weapons[weapon_id]
			var ranged: bool = weapon.get("ranged", false)
			if not ranged and (hero.rank != "front" or foe.rank != "front"): return false
			var power: bool = cmd.get("power", false) == true
			if power and (not Characters.has_feat(hero, "great_weapon_master") or not weapon.get("two_handed", false)): return false
			var aim: int = 0 if target == "torso" else int(def.zones[target].aim)
			if ranged and Characters.has_feat(hero, "sharpshooter"): aim = mini(0, aim + 2)
			if weapon_id == "bone_saw" and (str(target).ends_with("_arm") or str(target).ends_with("_leg")): aim += 2
			var edge: int = _attack_edge(c, hero)
			if foe.states.has("prone"): edge += -1 if ranged else 1
			if dark and not Characters.has_feat(hero, "keen_eye"): edge -= 1
			if not ranged: edge += int(c.get("reckless", {}).has(str(actor)))
			var cover: int = 2 if ranged and def.get("cover", false) and not Characters.has_feat(hero, "sharpshooter") else 0
			var damage: Dictionary = strike(actor, _armor(def, foe) + cover, aim, edge, "attack", secondary, power)
			if not damage.is_empty():
				var extra: int = 2 if not ranged and hero.states.has("rage") else 0
				if c.foe.get("marked_by", -1) == actor:
					extra += _session._dice.die(6)
				_damage(int(damage.total) + extra, target)
			if _session._state.mode == "combat" and hero.level >= 5 \
					and hero.class_id in ["sworn_blade", "berserker", "huntsman"] and not c.get("extra_attack", false):
				c.extra_attack = true
				return true
		"guard":
			c.guard[str(actor)] = true
		"brawl":
			if not Characters.has_feat(hero, "brawler") or hero.rank != "front" or foe.rank != "front": return false
			var strength: int = Characters.modifier(hero.abilities.str)
			var roll: Dictionary = _session._roll(actor, _armor(def, foe), {"force": strength, "maîtrise": Characters.proficiency(hero)}, "brawl", _attack_edge(c, hero))
			if roll.success:
				var damage: Dictionary = _session._dice.damage(4, 2 if roll.natural == 20 else 1, strength)
				_session._emit("damage_roll", {"actor": actor, "roll": damage})
				_damage(damage.total, "torso")
		"stabilize":
			if not Characters.has_feat(hero, "field_medic") or c.get("medic_used", false) or not Characters.is_integer(target) or target < 0 or target >= 3: return false
			var ally: Dictionary = _session._state.party[int(target)]
			if ally.rank != hero.rank or ally.hp != 0 or ally.death_successes >= 3: return false
			c.medic_used = true
			if _session._check(actor, "medicine", 10, "stabilize").success: ally.death_successes = 3
			return true
		"heal", "aid", "assist":
			if not Characters.is_integer(target) or target < 0 or target >= 3 or int(target) == actor: return false
			var ally: Dictionary = _session._state.party[int(target)]
			if ally.rank != hero.rank: return false
			if option == "heal":
				if not _session._pay(actor, {"bandage": 1}): return false
				ally.hp = mini(int(ally.hp_max), int(ally.hp) + (4 if Characters.has_feat(hero, "field_medic") else 2))
				_clear_state(ally, "bleeding", int(target))
			elif option == "aid":
				if ally.hp != 0: return false
				ally.hp = mini(int(ally.hp_max), _session._dice.die(6) + 2) if Characters.has_feat(hero, "field_medic") else 1
			else:
				if ally.hp <= 0: return false
				if ally.states.has("restrained"): _clear_state(ally, "restrained", int(target))
				else: c.help[str(int(target))] = true
			if ally.hp > 0:
				ally.death_failures = 0
				ally.death_successes = 0
		"talk":
			if hero.states.has("rage"): return false
			for row: Dictionary in def.get("talk", []):
				if row.id != target or c.talked.has(target) or not _session._available(row, actor): continue
				c.talked[target] = true
				var extras: Dictionary = {}
				if foe.hp < 8: extras["faiblesse"] = 2
				if row.id == "password" and _session._state.flags.has("password_hint"): extras["indice"] = 2
				if _session._check(actor, row.skill, row.dc, row.id, 0, extras).success:
					_session._effect(actor, row.effects)
					if row.effects.get("stun", false): foe.stun = true
					if row.effects.get("retreat", false): foe.rank = "back"
					if row.effects.get("spare", false): _end("spared")
				if _session._state.mode == "combat": _advance()
				return true
			return false
		"push":
			if c.terrain != "bridge" or hero.rank != "front" or foe.rank != "front": return false
			var roll: Dictionary = _session._check(actor, "athletics", 1, "push")
			var defense: Dictionary = _session._roll(-1, 1, {"athlétisme": 4}, "resist_push")
			if int(roll.total) > int(defense.total): _end("fallen")
		"oil", "ignite", "water":
			if c.terrain != "esplanade" or c.scenery.has(option): return false
			c.scenery[option] = true
			match option:
				"oil":
					c.oil = true
					if c.fire: _explode()
				"ignite":
					c.fire = true
					c.water = false
					if c.oil: _explode()
				"water":
					c.fire = false
					c.water = true
			_session._emit("terrain", {"surface": option})
		"flee":
			if hero.states.has("restrained"): return false
			var modifiers: Dictionary = {"mobile": 2} if Characters.has_feat(hero, "mobile") else {}
			if _session._check(actor, "acrobatics", 12, "flee", int(hero.lineage == "smallfolk"), modifiers).success:
				_session._carry_fleeing_party(actor)
				_session._emit("combat_fled", {"id": c.id})
				_session._to_map()
				if c.id == "sentinel":
					_session._state.flags.sentinel_passed = true
				else:
					_session._state.flags[c.completion.trim_suffix("_done") + "_passed"] = true
		_: return false
	if _session._state.mode == "combat": _finish_action(c)
	return true

func _finish_action(context: Dictionary) -> void:
	if context.get("surge", false):
		context.surge = false
		context.extra_attack = false
	else:
		_advance()

func _technique(cmd: Dictionary, actor: int, context: Dictionary, enemy: Dictionary) -> bool:
	var hero: Dictionary = _session._state.party[actor]
	var id: Variant = cmd.get("id")
	if not id is String: return false
	var data: Dictionary = _session._data.characters
	var rule: Dictionary = data.techniques.get(id, {})
	var gadget: bool = rule.get("gadget", false)
	var bonus: bool = rule.get("bonus", false)
	if rule.is_empty() or (not gadget and hero.class_id not in [rule.class_id, rule.get("also_class")]) \
			or hero.level < int(rule.get("level", 1)) or (bonus and context.get("bonus_used", false)): return false
	var effect: String = rule.get("effect", "enemy")
	var foe: Dictionary = context.foe
	var target: Variant = cmd.get("target")
	var ally: Dictionary = {}
	if effect in ["heal", "restore", "stimulant", "guidance", "sanctuary"]:
		if not Characters.is_integer(target) or target < 0 or target >= 3: return false
		ally = _session._state.party[int(target)]
		if rule.get("contact", false) and ally.rank != hero.rank: return false
	elif effect == "enemy":
		if rule.get("contact", false) and (hero.rank != "front" or foe.rank != "front"): return false
		if rule.get("front", false) and foe.rank != "front": return false
	elif effect == "turn" and not enemy.get("corrupted", false): return false
	var rank: int = int(rule.get("rank", 0))
	var blood: bool = cmd.get("blood", false) == true
	if rule.has("rank") and hero.states.has("rage"): return false
	if blood and (hero.class_id != "occultist" or rank == 0): return false
	var costs: Array = data.rite_slots[mini(5, int(hero.level)) - 1]
	if rank > 0:
		if int(costs[rank - 1]) == 0: return false
		if blood:
			var hp_cost: int = rank * (2 if hero.get("path") == "hemomancer" else 3)
			if hero.hp <= hp_cost: return false
			_session._hurt(actor, hp_cost)
			_session._humanism(actor, -1 if rank < 3 else -2)
		else:
			if hero.spent_slots[rank - 1] >= costs[rank - 1]: return false
			hero.spent_slots[rank - 1] += 1
	if gadget and not _session._pay(actor, {id: 1}): return false
	if rule.has("limit"):
		var used: int = hero.technique_uses.get(id, 0)
		if used >= Characters.technique_limit(hero, rule): return false
		hero.technique_uses[id] = used + 1
	var modifier: int = Characters.modifier(hero.abilities["int" if id == "hold_person" and hero.class_id == "occultist" else rule.get("stat", "int")])
	_session._emit("technique", {"actor": actor, "id": id, "target": target})
	match effect:
		"heal":
			var count: int = 2 if id == "kit" and hero.level >= 5 else 1
			var healing: int = _technique_damage(actor, rule, count, modifier)
			ally.hp = mini(int(ally.hp_max), int(ally.hp) + healing)
			if ally.hp > 0:
				ally.death_failures = 0
				ally.death_successes = 0
			if id == "kit":
				_clear_state(ally, "bleeding", int(target))
				if hero.level >= 5 and ally.states.get("infection", 0) == 1: _clear_state(ally, "infection", int(target))
		"restore":
			for state: String in ["blinded", "poisoned", "paralyzed"]:
				if ally.states.has(state):
					_clear_state(ally, state, int(target))
					break
		"step":
			_clear_state(hero, "restrained", actor)
			hero.rank = "back" if hero.rank == "front" else "front"
		"light":
			context.lit_until = int(context.round) + 10
			_session._emit("terrain", {"surface": "light", "rounds": 10})
		"guidance": _set_state(ally, "guided", 10, int(target))
		"sanctuary":
			_set_state(ally, "sanctuary", 10, int(target))
			ally.sanctuary_dc = 8 + Characters.proficiency(hero) + modifier
		"shield": _set_state(hero, "shielded", 1, actor)
		"bless":
			context.blessed_by = actor
			for member: Dictionary in _session._state.party: _set_state(member, "blessed", 10, member.slot)
		"aid":
			for member: Dictionary in _session._state.party:
				if member.get("aid_hp", 0) > 0: continue
				member.aid_hp = 5
				member.hp_max += 5
				member.hp += 5
		"sleep":
			if foe.hp <= _session._dice.damage(8, 5, 0).total: _set_state(foe, "sleeping", 10, -1)
		"turn":
			if not _session._roll(-1, 8 + Characters.proficiency(hero) + modifier, {"wis": int(enemy.get("wis", 0))}, id).success:
				if hero.level >= 5 and int(enemy.hp) <= 15: _damage(foe.hp, "torso")
				else: _set_state(foe, "stunned", 3, -1)
		"self_heal":
			hero.hp = mini(int(hero.hp_max), int(hero.hp) + _technique_damage(actor, rule, 1, int(hero.level)))
		"surge": context.surge = true
		"rage": _set_state(hero, "rage", 10, actor)
		"reckless":
			if not context.has("reckless"): context.reckless = {}
			context.reckless[str(actor)] = true
		"mark": foe.marked_by = actor
		"stimulant":
			ally.satiety = maxi(0, int(ally.satiety) - 5)
			if ally.states.has("terror"): _clear_state(ally, "terror", int(target))
			else: _set_state(ally, "stimulated", 3, int(target))
		"enemy":
			var dc: int = int(rule.get("dc", 8 + Characters.proficiency(hero) + modifier))
			var hit: Dictionary = {}
			if rule.get("hit", false):
				hit = _session._roll(actor, _armor(enemy, foe), {"rite": modifier, "maîtrise": Characters.proficiency(hero)}, id, _attack_edge(context, hero))
			var saved: bool = false
			if rule.has("save"):
				saved = _session._roll(-1, dc, {rule.save: int(enemy.get(rule.save, 0))}, id + "_save", -int(rule.save == "dex" and foe.states.has("restrained"))).success
			if rule.get("oil", false):
				context.oil = true
				_session._emit("terrain", {"surface": "oil"})
			if rule.get("ignite", false) and (context.oil or gadget):
				context.fire = true
				_session._emit("terrain", {"surface": "ignite"})
			if context.fire and context.oil: _explode()
			if _session._state.mode == "combat" and (hit.is_empty() or hit.success):
				if rule.has("status") and not saved:
					_set_state(foe, rule.status, int(rule.rounds), -1)
					if rule.status == "paralyzed": foe.paralysis_dc = dc
				if rule.get("push", false) and not saved and not foe.states.has("restrained"): foe.rank = "back"
				if rule.has("die") and (not saved or rule.get("half", false)):
					var count: int = int(rule.get("dice", 1))
					if (gadget and hero.class_id == "mechanist" and hero.level >= 5) or hit.get("natural", 0) == 20: count *= 2
					var amount: int = _technique_damage(actor, rule, count, int(rule.get("damage_bonus", 0)))
					if rule.get("electric", false) and context.water: amount *= 2
					_damage(amount / 2 if saved else amount, "torso")
	if _session._state.mode == "combat":
		if bonus: context.bonus_used = true
		else: _finish_action(context)
	return true

func _technique_damage(actor: int, rule: Dictionary, count: int, bonus: int) -> int:
	var roll: Dictionary = _session._dice.damage(rule.die, count, bonus)
	_session._emit("damage_roll", {"actor": actor, "roll": roll})
	return int(roll.total)

func _set_state(target: Dictionary, state: String, rounds: int, actor: int) -> void:
	target.states[state] = rounds
	_session._emit("status_changed", {"actor": actor, "status": state, "rounds": rounds})

func _clear_state(target: Dictionary, state: String, actor: int) -> void:
	if target.states.erase(state):
		_session._emit("status_changed", {"actor": actor, "status": state, "rounds": 0})

func _explode() -> void:
	var c: Dictionary = _session._state.context
	c.oil = false
	var damage: int = _session._dice.damage(6, 3, 0).total
	if _session._roll(-1, 13, {"dex": int(_session._data.enemies[c.id].dex)}, "oil_explosion").success: damage = ceili(damage / 2.0)
	_damage(damage, "torso")

func _armor(def: Dictionary, foe: Dictionary) -> int:
	if foe.zones.get("left_leg", 1) == 0 or foe.zones.get("right_leg", 1) == 0:
		return int(def.ac) - 2
	return int(def.ac)

func _damage(amount: int, zone: String) -> void:
	var c: Dictionary = _session._state.context
	var foe: Dictionary = c.foe
	if amount > 0: _clear_state(foe, "sleeping", -1)
	if zone != "torso":
		var before: int = foe.zones[zone]
		foe.zones[zone] = maxi(0, before - amount)
		if before > 0 and foe.zones[zone] == 0:
			_session._emit("zone_broken", {"enemy": c.id, "zone": zone})
	foe.hp = maxi(0, int(foe.hp) - amount)
	if foe.hp == 0: _end("killed")

func _advance() -> void:
	var c: Dictionary = _session._state.context
	if c.order[c.index] != 3:
		var actor: int = c.order[c.index]
		_tick_states(_session._state.party[actor], actor)
	c.index = (int(c.index) + 1) % c.order.size()
	if c.index == 0: c.round += 1
	_ready_turn()

func _ready_turn() -> void:
	var c: Dictionary = _session._state.context
	while _session._state.mode == "combat":
		var slot: int = c.order[c.index]
		c.swapped = false
		c.medic_used = false
		c.bonus_used = false
		c.extra_attack = false
		if slot == 3:
			_enemy_turn()
			_tick_states(c.foe, -1)
		else:
			c.guard.erase(str(slot))
			var hero: Dictionary = _session._state.party[slot]
			_clear_state(hero, "shielded", slot)
			if c.has("reckless"): c.reckless.erase(str(slot))
			if hero.hp > 0:
				for status: String in ["bleeding", "burning", "poisoned"]:
					if not hero.states.has(status): continue
					_session._hurt(slot, _session._dice.die(6 if status == "burning" else 4))
					if _session._state.mode != "combat": return
			if hero.hp == 0:
				if hero.death_successes < 3: _death_save(hero)
				if hero.hp > 0: return
			elif hero.states.has("terror"):
				if not hero.states.has("restrained"): hero.rank = "back"
			elif not hero.states.has("stunned") and not hero.states.has("paralyzed") \
					and not (c.surprise and c.round == 1 and not Characters.has_feat(hero, "alert")):
				return
			_tick_states(hero, slot)
		c.index = (int(c.index) + 1) % c.order.size()
		if c.index == 0: c.round += 1

func _tick_states(target: Dictionary, actor: int) -> void:
	for state: String in target.states.keys():
		if state in ["bleeding", "burning", "infection", "shielded"]: continue
		if state == "paralyzed" and _session._state.mode == "combat":
			var recovered: bool
			if actor >= 0: recovered = _session._save(actor, "wis", 13, "paralyzed").success
			else:
				var enemy: Dictionary = _session._data.enemies[_session._state.context.id]
				recovered = _session._roll(-1, int(target.get("paralysis_dc", 13)), {"wis":int(enemy.get("wis", 0))}, "paralyzed").success
			if recovered: _clear_state(target, state, actor)
			continue
		target.states[state] -= 1
		if target.states[state] <= 0: _clear_state(target, state, actor)

func _death_save(hero: Dictionary) -> void:
	var roll: Dictionary = _session._roll(hero.slot, 10, {}, "death")
	if roll.natural == 20:
		hero.hp = 1
		hero.death_successes = 0
		hero.death_failures = 0
	elif roll.success:
		hero.death_successes += 1
	else:
		hero.death_failures += 2 if roll.natural == 1 else 1
		if hero.death_failures >= 3: _session._defeat(hero.slot, "combat")

func _enemy_turn() -> void:
	var c: Dictionary = _session._state.context
	var def: Dictionary = _session._data.enemies[c.id]
	var foe: Dictionary = c.foe
	if foe.states.has("blades"):
		_damage(_session._dice.damage(4, 4, 0).total, "torso")
		if _session._state.mode != "combat": return
	if c.fire:
		_damage(_session._dice.die(4), "torso")
		if _session._state.mode != "combat": return
	if def.get("surrender_disarmed", false) and foe.zones.right_arm == 0 and foe.zones.left_arm == 0:
		_session._state.flags.gate_open = true
		_end("disarmed")
		return
	if foe.stun or foe.states.has("stunned") or foe.states.has("paralyzed") or foe.states.has("sleeping"):
		foe.stun = false
		c.announcement.clear()
		return
	var candidates: Array[Dictionary] = []
	var front: Array[Dictionary] = []
	for hero: Dictionary in _session._state.party:
		if hero.hp <= 0: continue
		candidates.append(hero)
		if hero.rank == "front": front.append(hero)
	if candidates.is_empty():
		for hero: Dictionary in _session._state.party:
			if hero.hp == 0 and hero.death_successes < 3: return
		_session._defeat(0, "incapacitated")
		return
	var attack: Dictionary = {}
	var target: Dictionary = {}
	if not c.announcement.is_empty():
		for move: Dictionary in def.attacks:
			if move.id == c.announcement.id and _legal(move, foe) and not front.is_empty():
				var marked: Dictionary = _session._state.party[c.announcement.actor]
				if marked.hp > 0 and marked.rank == "front":
					attack = move
					target = marked
		c.announcement.clear()
	if attack.is_empty():
		var picks: Array[Dictionary] = front if not front.is_empty() else candidates
		picks.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			if a.chrome != b.chrome: return a.chrome > b.chrome
			return a.hp < b.hp)
		target = picks[0]
		for move: Dictionary in def.attacks:
			if not _legal(move, foe): continue
			if move.get("telegraph", false) and c.round > 1 and not front.is_empty() and int(c.round) - int(c.last_cut) >= int(move.cooldown):
				c.announcement = {"id": move.id, "actor": target.slot}
				c.last_cut = c.round
				_session._emit("telegraph", {"attack": move.name, "actor": target.slot})
				return
		for move: Dictionary in def.attacks:
			if move.get("telegraph", false) or not _legal(move, foe): continue
			if c.round == 1 or not move.get("ranged", false) or attack.is_empty(): attack = move
			if c.round == 1: break
		if attack.get("ranged", false) and c.round == 1:
			candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.torch_steps > b.torch_steps)
			target = candidates[0]
	if attack.is_empty():
		if foe.rank == "back": foe.rank = "front"
		return
	var ranged: bool = attack.get("ranged", false)
	var intercepted: bool = false
	for ally: Dictionary in candidates:
		if ally.slot != target.slot and ally.rank == target.rank and Characters.has_feat(ally, "sentinel") and c.guard.has(str(ally.slot)) \
				and c.get("intercept_round", {}).get(str(ally.slot), 0) != c.round:
			if not c.has("intercept_round"): c.intercept_round = {}
			c.intercept_round[str(ally.slot)] = c.round
			target = ally
			intercepted = true
			break
	var guard: bool = c.guard.has(str(target.slot))
	if target.states.has("sanctuary") and not _session._roll(-1, int(target.sanctuary_dc), {"wis": int(def.get("wis", 0))}, "sanctuary").success:
		return
	var ac: int = int(target.ac) + (2 if guard else 0) + (5 if target.states.has("shielded") else 0)
	var edge: int = -int(ranged and target.rank == "back" and _front_alive())
	edge += int(target.states.has("restrained") or target.states.has("blinded") or c.get("reckless", {}).has(str(target.slot)))
	edge -= int(foe.states.has("blinded") or foe.states.has("restrained") or foe.states.has("prone"))
	edge -= int(foe.get("intercepted", false))
	foe.intercepted = false
	var roll: Dictionary = _session._roll(-1, ac, {"attaque": int(attack.hit)}, attack.name, edge)
	if not roll.success: return
	foe.intercepted = intercepted
	var critical: bool = roll.natural == 20 or (not ranged and target.states.has("paralyzed"))
	var damage: Dictionary = _session._dice.damage(attack.die, int(attack.get("dice", 1)) * (2 if critical else 1), int(attack.get("bonus", 0)))
	_session._emit("damage_roll", {"actor": -1, "target": target.slot, "roll": damage})
	_session._hurt(target.slot, int(damage.total) / 2 if target.states.has("rage") else damage.total, critical)
	if _session._state.mode != "combat": return
	if c.get("blessed_by", -1) == target.slot and not _session._save(target.slot, "con", maxi(10, int(damage.total) / 2), "concentration").success:
		for member: Dictionary in _session._state.party: _clear_state(member, "blessed", member.slot)
		c.erase("blessed_by")
	if attack.has("status") and target.hp > 0 and not _session._save(target.slot, "con", int(attack.get("status_dc", 12)), attack.status).success:
		_set_state(target, attack.status, int(attack.get("status_rounds", 3)), target.slot)
	if attack.has("injury_dc") or critical:
		if not _session._save(target.slot, "con", int(attack.get("injury_dc", 12)), "injury").success:
			var zone: String = "right_arm" if attack.has("injury_dc") else "torso"
			var injury: String = "lost" if attack.has("injury_dc") else "wounded"
			var weapons: Dictionary = _session._data.characters.weapons
			var previous_bonus: int = Characters.dual_wield_armor(target, weapons)
			target.injuries[zone] = injury
			target.ac += Characters.dual_wield_armor(target, weapons) - previous_bonus
			_session._emit("injury", {"actor": target.slot, "zone": zone, "severity": injury})

func _legal(attack: Dictionary, foe: Dictionary) -> bool:
	return (attack.get("ranged", false) or foe.rank == "front") \
		and int(foe.zones.get(attack.zone, 1)) > 0 \
		and (not attack.get("sight", false) or int(foe.zones.get("head", 1)) > 0)

func _end(outcome: String) -> void:
	var c: Dictionary = _session._state.context
	var defeated_id: String = c.id
	var def: Dictionary = _session._data.enemies[defeated_id]
	if outcome == "killed": _session._items(_session._state.leader, def.get("loot", {}))
	_session._state.flags[c.completion] = true
	for hero: Dictionary in _session._state.party:
		for state: String in ["rage", "blessed", "shielded", "sanctuary", "stimulated"]: _clear_state(hero, state, hero.slot)
		if hero.hp == 0: hero.hp = 1
		hero.death_successes = 0
		hero.death_failures = 0
	_session._emit("combat_ended", {"outcome": outcome, "id": defeated_id})
	_session._award_xp("combat", c.completion, int(def.get("xp", -1)))
	_session._to_map()
