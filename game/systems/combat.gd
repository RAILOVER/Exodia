extends RefCounted

const Characters = preload("res://systems/characters.gd")
const Mist = preload("res://systems/mist.gd")
const Checks = preload("res://systems/checks.gd")
const Items = preload("res://systems/items.gd")

var _owner: WeakRef
var _session: RefCounted:
	get: return _owner.get_ref()

func _init(session: RefCounted) -> void:
	_owner = weakref(session)

func open(id: String, terrain: String, surprise: bool = false, completion: String = "", unseen_contact: bool = false, story: Dictionary = {}) -> void:
	var def: Dictionary = _session._data.enemies[id]
	_session._state.flags[id + "_met"] = true
	var party: Array = _session._state.party
	_session._refresh_mist()
	var darkness: bool = _session._state.mist.dark
	surprise = surprise or (darkness and unseen_contact)
	var foe: Dictionary = {"hp": int(def.hp), "rank": def.rank, "zones": {}, "stun": false}
	var profile_id: String = story.get("profile", "")
	if not _session._data.encounters.get(profile_id, {}).has("combat"):
		profile_id = id + "_talk"
	var profile: Dictionary = _session._data.encounters.get(profile_id, {}).get("combat", {})
	foe.mercy = 0
	foe.mercy_goal = int(profile.get("mercy_goal", 0))
	foe.spare_only = profile.get("spare_only", false)
	for hero: Dictionary in party:
		hero.carried = false
		if hero.hp > 0 and hero.class_id == "huntsman": surprise = false
	for zone: String in def.zones: foe.zones[zone] = int(def.zones[zone].hp)
	for prep: Dictionary in def.get("preparations", []):
		if not _session._state.flags.has(prep.flag): continue
		foe.hp -= int(prep.get("hp", 0))
	if def.get("mirror", false):
		_copy_hero(foe, int(_session._state.context.get("actor", _session._state.leader)))
		foe.hp = roundi(foe.hp * float(def.get("mirror_hp", 1)))
	var initiatives: Array[Dictionary] = []
	for slot in range(4):
		var dex: int = int(def.dex) if slot == 3 else Characters.modifier(party[slot].abilities.dex)
		var score: int = _session._dice.die(4) + dex
		if slot != 3 and party[slot].feat == "alert": score += 2
		if slot != 3: score += Items.initiative(party[slot])
		initiatives.append({"slot": slot, "score": score, "dex": dex, "tie": _session._dice.die(1000)})
	initiatives.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.score != b.score: return a.score > b.score
		if a.dex != b.dex: return a.dex > b.dex
		return a.tie > b.tie)
	var order: Array[int] = []
	for entry: Dictionary in initiatives: order.append(entry.slot)
	var esplanade: bool = terrain == "esplanade"
	var oil: bool = esplanade and _session._state.flags.has("z0_oil_barrel")
	var water: bool = esplanade and _session._state.flags.has("z0_water_barrel")
	var fire: bool = esplanade and _session._state.flags.has("z0_braziers")
	var scenery: Dictionary = {"ignite": true} if fire else {}
	_session._state.mode = "combat"
	_session._state.context = {"id": id, "terrain": terrain, "foe": foe, "order": order, "index": 0,
		"round": 1, "swapped": false, "announcement": {}, "talked": {}, "guard": {}, "help": {},
		"surprise": surprise, "darkness": darkness and not fire,
		"surprised_enemy": story.get("surprised_enemy", false), "story_source": story.get("source", ""),
		"story_roll": story.get("story_roll", {}), "talk_profile": profile_id,
		"talk_feedback": story.get("feedback", ""),
		"also_complete": story.get("also_complete", []),
		"oil": oil, "fire": fire, "water": water, "scenery": scenery, "last_cut": -2,
		"completion": completion if not completion.is_empty() else id + "_done"}
	_session._emit("combat_started", {"id": id, "terrain": terrain, "initiative": initiatives,
		"darkness": _session._state.context.darkness, "surprise": _session._state.context.surprise,
		"surprised_enemy": _session._state.context.surprised_enemy, "story_source": _session._state.context.story_source})
	if def.has("trauma_die"):
		var loss: int = _session._dice.die(def.trauma_die)
		for slot in range(3):
			var saved: bool = _session._save(slot, "wis", def.trauma_dc, "terror").success
			_session._humanism(slot, -(ceili(loss / 2.0) if saved else loss), true)
	if fire and oil: _explode()
	if _session._state.mode == "combat": _ready_turn()

func _copy_hero(foe: Dictionary, slot: int) -> void:
	var hero: Dictionary = _session._state.party[slot]
	var weapon: Dictionary = _session._data.characters.weapons[hero.weapon]
	var stat: int = Characters.modifier(hero.abilities.dex if weapon.get("ranged", false) else hero.abilities.str)
	if weapon.get("finesse", false): stat = maxi(stat, Characters.modifier(hero.abilities.dex))
	foe.merge({"mirror": slot, "hp": int(hero.hp), "ac": int(hero.ac),
		"attack": {"hit": stat + 2, "die": int(weapon.die), "bonus": stat}}, true)

func _front_alive() -> bool:
	for hero: Dictionary in _session._state.party:
		if hero.hp > 0 and hero.rank == "front": return true
	return false

func can_strike(actor: int, secondary: bool = false) -> bool:
	return can_use_weapon(_session._state.party[actor], _session._data.characters.weapons, secondary)

static func can_use_weapon(hero: Dictionary, weapons: Dictionary, secondary: bool = false) -> bool:
	var weapon_id: String = hero.secondary if secondary else hero.weapon
	if weapon_id.is_empty() or (hero.injuries.get("right_arm") == "lost" and not secondary): return false
	var weapon: Dictionary = weapons[weapon_id]
	if Mist.holds_light(hero) and (secondary or weapon.get("two_handed", false)):
		return false
	return not weapon.get("ranged", false) or int(hero.items.get(weapon.get("ammo", "bolts"), 0)) > 0

static func can_attack_with(hero: Dictionary, weapons: Dictionary, foe: Dictionary, secondary: bool = false) -> bool:
	if not can_use_weapon(hero, weapons, secondary): return false
	var weapon_id: String = hero.secondary if secondary else hero.weapon
	return weapons[weapon_id].get("ranged", false) or (hero.rank == "front" and foe.rank == "front")

func strike(actor: int, ac: int, aim: int, edge: int, label: String, secondary: bool = false, power: bool = false) -> Dictionary:
	if not can_strike(actor, secondary): return {}
	var hero: Dictionary = _session._state.party[actor]
	var weapon_id: String = hero.secondary if secondary else hero.weapon
	var weapon: Dictionary = _session._data.characters.weapons[weapon_id]
	var ranged: bool = weapon.get("ranged", false)
	if ranged: _session._pay(actor, {weapon.get("ammo", "bolts"): 1})
	var stat: int = Characters.modifier(hero.abilities.dex if ranged else hero.abilities.str)
	if weapon.get("finesse", false): stat = maxi(stat, Characters.modifier(hero.abilities.dex))
	var bonus: Dictionary = {"arme": stat, "maîtrise": 2, "visée": aim}
	var chrome: Dictionary = _session._shop.combat_bonuses(hero)
	if chrome.attack_bonus != 0: bonus["chrome"] = chrome.attack_bonus
	if power: bonus["arme lourde"] = -5
	var roll: Dictionary = _session._roll(actor, ac, bonus, label, edge)
	if not roll.success: return {}
	var damage_stat: int = 0 if secondary and not ranged and hero.feat != "dual_wielder" else stat
	var damage: Dictionary = _session._dice.damage(weapon.die, 2 if roll.natural == 20 else 1,
		damage_stat + int(chrome.damage_bonus) + (10 if power else 0))
	var event := {"actor": actor, "roll": damage}
	if _session._state.mode == "vat":
		var witnesses: Array[int] = []
		for slot in range(3):
			if slot != int(_session._state.context.actor): witnesses.append(slot)
		event.visible_to = witnesses
	_session._emit("damage_roll", event)
	return damage

func _attack_edge(context: Dictionary, hero: Dictionary) -> int:
	var night_vision: bool = hero.lineage == "elf" or hero.feat == "keen_eye" or hero.implants.get("eyes") == "glass_eyes"
	night_vision = night_vision or has_implant_sight(_session._state, hero)
	return int(context.help.erase(str(hero.slot))) - int(hero.injuries.get("head") == "lost") \
		- int(context.darkness and not night_vision)

static func has_implant_sight(state: Dictionary, hero: Dictionary) -> bool:
	return int(hero.get("implant_sight_until", 0)) > int(state.clock)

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
		"swap":
			if c.swapped or hero.injuries.get("left_leg") == "lost" or hero.injuries.get("right_leg") == "lost": return false
			hero.rank = "back" if hero.rank == "front" else "front"
			c.swapped = true
			if hero.feat == "mobile" or hero.lineage not in ["smallfolk", "dwarf"]: return true
		"attack":
			if c.darkness and target != "torso" and not has_implant_sight(_session._state, hero): return false
			if target != "torso" and target not in foe.zones: return false
			if target != "torso" and foe.zones[target] <= 0: return false
			var secondary: bool = cmd.get("secondary", false) == true
			if not can_attack_with(hero, _session._data.characters.weapons, foe, secondary): return false
			var weapon_id: String = hero.secondary if secondary else hero.weapon
			var weapon: Dictionary = _session._data.characters.weapons[weapon_id]
			var ranged: bool = weapon.get("ranged", false)
			var power: bool = cmd.get("power", false) == true
			if power and (hero.feat != "great_weapon_master" or not weapon.get("two_handed", false)): return false
			var aim: int = 0 if target == "torso" else int(def.zones[target].aim)
			if ranged and hero.feat == "sharpshooter": aim = mini(0, aim + 2)
			if weapon_id == "bone_saw" and (str(target).ends_with("_arm") or str(target).ends_with("_leg")): aim += 2
			var edge: int = _attack_edge(c, hero)
			var damage: Dictionary = strike(actor, _armor(def, foe), aim, edge, "attack", secondary, power)
			if not damage.is_empty(): _damage(int(damage.total), target, actor)
		"guard":
			c.guard[str(actor)] = true
		"extinguish_torch", "drop_lantern":
			if option == "extinguish_torch":
				if not _session._light_command(option, null, actor): return false
			elif hero.lantern_ticks <= 0 or not _session._drop_lantern(hero, _session._state.positions[actor]):
				return false
			_session._refresh_mist()
		"brawl":
			if hero.feat != "brawler" or hero.rank != "front" or foe.rank != "front": return false
			var strength: int = Characters.modifier(hero.abilities.str)
			var roll: Dictionary = _session._roll(actor, _armor(def, foe), {"force": strength, "maîtrise": 2}, "brawl", _attack_edge(c, hero))
			if roll.success:
				var damage: Dictionary = _session._dice.damage(4, 2 if roll.natural == 20 else 1, strength)
				_session._emit("damage_roll", {"actor": actor, "roll": damage})
				_damage(damage.total, "torso", actor)
		"stabilize":
			if hero.feat != "field_medic" or c.get("medic_used", false) or not Characters.is_integer(target) or target < 0 or target >= 3: return false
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
				ally.hp = mini(int(ally.hp_max), int(ally.hp) + (4 if hero.feat == "field_medic" else 2))
			elif option == "aid":
				if ally.hp != 0: return false
				ally.hp = mini(int(ally.hp_max), _session._dice.die(6) + 2) if hero.feat == "field_medic" else 1
			else:
				if ally.hp <= 0: return false
				c.help[str(int(target))] = true
			if ally.hp > 0:
				ally.death_failures = 0
				ally.death_successes = 0
		"item":
			if not Items.use(_session, actor, target, true): return false
		"talk":
			if not _talk(actor, target): return false
		"spare":
			if foe.mercy_goal <= 0 or foe.mercy < foe.mercy_goal: return false
			_end("spared", actor)
		"push":
			if foe.spare_only or c.terrain != "bridge" or hero.rank != "front" or foe.rank != "front": return false
			var roll: Dictionary = _session._check(actor, "athletics", 1, "push")
			var defense: Dictionary = _session._roll(-1, 1, {"athlétisme": 4}, "resist_push")
			if int(roll.total) > int(defense.total): _end("fallen", actor)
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
			if _session._state.mode == "combat": _session._refresh_mist()
			_session._emit("terrain", {"surface": option})
		"flee":
			var modifiers: Dictionary = {"mobile": 2} if hero.feat == "mobile" else {}
			if _session._check(actor, "acrobatics", 12, "flee", int(hero.lineage == "smallfolk"), modifiers).success:
				_session._carry_fleeing_party(actor)
				_session._emit("combat_fled", {"id": c.id})
				_session._to_map()
				_session._state.flags[c.completion.trim_suffix("_done") + "_passed"] = true
		_: return false
	if _session._state.mode == "combat": _advance()
	return true

func _explode() -> void:
	var c: Dictionary = _session._state.context
	c.oil = false
	var damage: int = _session._dice.damage(6, 3, 0).total
	if _session._roll(-1, 13, {"dex": int(_session._data.enemies[c.id].dex)}, "oil_explosion").success: damage = ceili(damage / 2.0)
	_damage(damage, "torso")

static func talk_choices(state: Dictionary, catalog: Dictionary, actor: int) -> Array[Dictionary]:
	var c: Dictionary = state.context
	var profile: Dictionary = catalog.encounters.get(c.talk_profile, {}).get("combat", {})
	var choices: Array[Dictionary] = []
	for row: Dictionary in profile.get("acts", []) + catalog.enemies[c.id].get("talk", []):
		if c.talked.has(row.id) or not Checks.available(row, state.party[actor], state.flags): continue
		if int(c.foe.mercy) < int(row.get("min_mercy", 0)): continue
		choices.append(row)
	return choices

func _talk(actor: int, target: Variant) -> bool:
	var c: Dictionary = _session._state.context
	var foe: Dictionary = c.foe
	for row: Dictionary in talk_choices(_session._state, _session._data, actor):
		if row.id != target: continue
		_session._pay(actor, row.get("cost", {}))
		var extras: Dictionary = {}
		if foe.hp < 8: extras["faiblesse"] = 2
		if _session._state.flags.has(row.get("hint_flag", "")): extras["indice"] = 2
		var success: bool = not row.get("wrong", false)
		c.story_roll = {}
		if row.has("skill"):
			c.story_roll = _session._choice_check(actor, row, extras)
			success = success and c.story_roll.success
		if success or not row.get("retry_on_failure", false): c.talked[target] = true
		if success and row.has("skill"): _session._state.flags[c.id + "_checked"] = true
		var effects: Dictionary = row.get("effects" if success else "failure", {})
		c.talk_feedback = effects.get("text", "")
		_session._effect(actor, effects)
		if success:
			foe.mercy = clampi(int(foe.mercy) + int(row.get("mercy", 0)), 0, int(foe.mercy_goal))
			if effects.get("stun", false): foe.stun = true
			if effects.get("retreat", false): foe.rank = "back"
			if effects.get("spare", false) and not foe.spare_only: _end("spared", actor)
		elif row.has("mercy") or row.get("wrong", false):
			var profile: Dictionary = _session._data.encounters[c.talk_profile].combat
			var reprisal: Dictionary = profile.reprisal
			if c.talk_feedback.is_empty(): c.talk_feedback = reprisal.text
			var damage: Dictionary = _session._dice.damage(int(reprisal.die), int(reprisal.get("dice", 1)), int(reprisal.bonus))
			_session._emit("damage_roll", {"actor": -1, "target": actor, "roll": damage})
			_session._hurt(actor, damage.total, false, "talk")
		return true
	return false

func _armor(def: Dictionary, foe: Dictionary) -> int:
	if foe.zones.get("left_leg", 1) == 0 or foe.zones.get("right_leg", 1) == 0:
		return int(def.ac) - 2
	return int(foe.get("ac", def.ac))

func _damage(amount: int, zone: String, actor: int = -1) -> void:
	var c: Dictionary = _session._state.context
	var foe: Dictionary = c.foe
	if zone != "torso":
		var before: int = foe.zones[zone]
		foe.zones[zone] = maxi(0, before - amount)
		if before > 0 and foe.zones[zone] == 0:
			_session._emit("zone_broken", {"enemy": c.id, "zone": zone})
	var dealt: int = mini(amount, int(foe.hp))
	foe.hp = maxi(1 if foe.spare_only else 0, int(foe.hp) - amount)
	if foe.has("mirror") and foe.hp > 0:
		_session._hurt(int(foe.mirror), ceili(dealt / 2.0), false, "mirror")
		if _session._state.mode != "combat": return
	if foe.hp == 0: _end("killed", actor)

func _advance() -> void:
	var c: Dictionary = _session._state.context
	c.index = (int(c.index) + 1) % c.order.size()
	if c.index == 0: c.round += 1
	_ready_turn()

func _ready_turn() -> void:
	var c: Dictionary = _session._state.context
	while _session._state.mode == "combat":
		var slot: int = c.order[c.index]
		c.swapped = false
		c.medic_used = false
		if slot == 3:
			if not (c.surprised_enemy and c.round == 1): _enemy_phase()
		else:
			c.guard.erase(str(slot))
			var hero: Dictionary = _session._state.party[slot]
			if hero.hp == 0:
				if hero.death_successes < 3: _death_save(hero)
				if hero.hp > 0: return
			elif not (c.surprise and c.round == 1 and hero.feat != "alert"):
				return
		c.index = (int(c.index) + 1) % c.order.size()
		if c.index == 0: c.round += 1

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

## Un ennemi à plusieurs actions s'arrête après une annonce, pour laisser le temps de réagir.
func _enemy_phase() -> void:
	var c: Dictionary = _session._state.context
	if c.fire:
		_damage(_session._dice.die(4), "torso")
		if _session._state.mode != "combat": return
	var stunned: bool = c.foe.stun
	var actions: int = 1 if c.surprise and c.round == 1 else int(_session._data.enemies[c.id].get("actions", 1))
	for _action in range(actions):
		_enemy_turn()
		if _session._state.mode != "combat" or stunned or not c.announcement.is_empty(): break

func _enemy_turn() -> void:
	var c: Dictionary = _session._state.context
	var def: Dictionary = _session._data.enemies[c.id]
	var foe: Dictionary = c.foe
	if not foe.spare_only and def.get("surrender_disarmed", false) and foe.zones.right_arm == 0 and foe.zones.left_arm == 0:
		if def.has("surrender_flag"):
			_session._state.flags[def.surrender_flag] = true
		_end("disarmed")
		return
	if foe.stun:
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
	if foe.has("mirror"):
		var original := func(hero: Dictionary) -> bool: return hero.slot != int(foe.mirror)
		candidates.assign(candidates.filter(original))
		front.assign(front.filter(original))
		if candidates.is_empty(): return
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
			candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return Mist.holds_light(a) and not Mist.holds_light(b))
			target = candidates[0]
	if attack.is_empty():
		if foe.rank == "back": foe.rank = "front"
		return
	attack = attack.merged(foe.get("attack", {}), true)
	var ranged: bool = attack.get("ranged", false)
	var intercepted: bool = false
	for ally: Dictionary in candidates:
		if ally.slot != target.slot and ally.rank == target.rank and ally.feat == "sentinel" and c.guard.has(str(ally.slot)) \
				and c.get("intercept_round", {}).get(str(ally.slot), 0) != c.round:
			if not c.has("intercept_round"): c.intercept_round = {}
			c.intercept_round[str(ally.slot)] = c.round
			target = ally
			intercepted = true
			break
	var guard: bool = c.guard.has(str(target.slot))
	var ac: int = int(target.ac) + int(_session._shop.combat_bonuses(target).ac_bonus) + (2 if guard else 0)
	if Mist.holds_light(target):
		ac -= (2 if target.shield else 0) + Characters.dual_wield_armor(target, _session._data.characters.weapons)
	var edge: int = -int(ranged and target.rank == "back" and _front_alive())
	edge -= int(foe.get("intercepted", false))
	foe.intercepted = false
	var roll: Dictionary = _session._roll(-1, ac, {"attaque": int(attack.hit)}, attack.name, edge)
	if not roll.success: return
	foe.intercepted = intercepted
	var critical: bool = roll.natural == 20
	var corruption := 0
	if def.get("feeds_on_mist", false):
		for member: Dictionary in _session._state.party:
			if member.get("shop_implanted", false):
				corruption = 2 * int(_session._state.mist.radius_penalty)
				break
	var damage: Dictionary = _session._dice.damage(attack.die, int(attack.get("dice", 1)) * (2 if critical else 1),
		int(attack.get("bonus", 0)) + corruption)
	_session._emit("damage_roll", {"actor": -1, "target": target.slot, "roll": damage})
	_session._hurt(target.slot, damage.total, critical)
	if _session._state.mode != "combat": return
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

func _end(outcome: String, actor: int = -1) -> void:
	var c: Dictionary = _session._state.context
	if c.foe.spare_only and outcome != "spared": return
	var defeated_id: String = c.id
	var def: Dictionary = _session._data.enemies[defeated_id]
	if outcome == "killed": _session._items(_session._state.leader, def.get("loot", {}))
	if actor >= 0 and outcome in ["killed", "fallen"]: _session._shop.on_kill(actor)
	var profile: Dictionary = _session._data.encounters.get(c.talk_profile, {}).get("combat", {})
	var recipient: int = _session._state.leader if actor == -1 or outcome != "spared" else actor
	_session._effect(recipient, profile.get(outcome + "_effects", {}))
	_session._state.flags[c.completion.trim_suffix("_done") + "_" + outcome] = true
	_session._state.flags[defeated_id + "_" + outcome] = true
	for flag: String in c.also_complete: _session._state.flags[flag] = true
	_session._state.flags[c.completion] = true
	for hero: Dictionary in _session._state.party:
		if hero.hp == 0: hero.hp = 1
		hero.death_successes = 0
		hero.death_failures = 0
	if outcome == "killed" and c.foe.has("mirror"):
		_fall_with_reflection(int(c.foe.mirror))
	_session._emit("combat_ended", {"outcome": outcome, "id": defeated_id})
	_session._to_map()

func _fall_with_reflection(slot: int) -> void:
	var hero: Dictionary = _session._state.party[slot]
	hero.hp = 0
	_session._carry_fleeing_party((slot + 1) % 3)
	hero.death_failures = 2
