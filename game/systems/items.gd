extends RefCounted
## Catalogue d'objets (data/items/) et leurs effets.

const ZoneCatalog = preload("res://systems/zone_catalog.gd")
const Characters = preload("res://systems/characters.gd")
const Mist = preload("res://systems/mist.gd")
const PATH := "res://data/items/items.json"
const UI_ICONS := "res://data/ui_icons.json"
const UNEQUIP := "unequip:"

static var _catalog: Dictionary = {}

static func catalog() -> Dictionary:
	if _catalog.is_empty():
		_catalog = ZoneCatalog.read_dictionary(PATH)
	return _catalog

static func definition(id: String) -> Dictionary:
	return catalog().get(id, {})

static func max_torch_steps() -> int:
	var limit := Mist.TORCH_TICKS
	for item: Dictionary in catalog().values():
		limit = maxi(limit, int(item.effect.get("torch_steps", 0)))
	return limit

static func weapons() -> Dictionary:
	var result: Dictionary = {}
	for id: String in catalog():
		var effect: Dictionary = catalog()[id].effect
		if effect.has("weapon"):
			var weapon: Dictionary = effect.weapon.duplicate()
			weapon.die = int(weapon.die)
			result[id] = weapon
	return result

## Somme des bonus des objets portés pour une compétence ("skills") ou une sauvegarde ("saves").
static func bonus(hero: Dictionary, kind: String, key: String) -> int:
	var total: int = 0
	for id: String in hero.get("gear", {}).values():
		total += int(definition(id).get("effect", {}).get(kind, {}).get(key, 0))
	return total

static func initiative(hero: Dictionary) -> int:
	var total: int = 0
	for id: String in hero.get("gear", {}).values():
		total += int(definition(id).get("effect", {}).get("init", 0))
	return total

static func pickup(session: RefCounted, actor: int, event: Dictionary) -> bool:
	if session._state.flags.has(event.fragment): return false
	var id: String = event.pickup
	session._state.flags[event.fragment] = true
	session._items(actor, {id: 1})
	session._emit("item_found", {"actor": actor, "item": id, "icon": definition(id).icon,
		"text": definition(id).name})
	return true

static func usable(hero: Dictionary, id: String, in_combat: bool = false) -> bool:
	var def: Dictionary = definition(id)
	if def.is_empty() or int(hero.items.get(id, 0)) <= 0: return false
	var effect: Dictionary = def.effect
	if def.has("slot"):
		if in_combat: return false
		if effect.get("weapon", {}).get("two_handed", false):
			return not hero.get("shield", false) and str(hero.get("secondary", "")).is_empty()
		return true
	if effect.get("keep", false) and (in_combat or hero.get("contemplated", {}).has(id)):
		return false
	if effect.has("lantern_ticks") and int(hero.items.get("lantern", 0)) <= 0: return false
	if effect.has("torch_steps") or effect.has("lantern_ticks"):
		return not in_combat and not Mist.holds_light(hero) and hero.injuries.get("left_arm") != "lost"
	if in_combat:
		return effect.has("heal") or effect.has("mend") or effect.has("humanism")
	return true

## Utilise ou équipe un objet ; "unequip:<emplacement>" le range.
static func use(session: RefCounted, actor: int, option: Variant, in_combat: bool = false) -> bool:
	if not option is String: return false
	var hero: Dictionary = session._state.party[actor]
	if option.begins_with(UNEQUIP):
		var slot: String = option.trim_prefix(UNEQUIP)
		if in_combat or not hero.get("gear", {}).has(slot): return false
		_unequip(session, actor, slot)
		return true
	if not usable(hero, option, in_combat): return false
	var def: Dictionary = definition(option)
	var effect: Dictionary = def.effect
	if def.has("slot"):
		_equip(session, actor, option, def)
		return true
	if effect.get("keep", false):
		if not hero.has("contemplated"): hero.contemplated = {}
		hero.contemplated[option] = true
	else:
		session._items(actor, {option: -1})
	if effect.has("heal"):
		var dice: Array = effect.heal
		var roll: Dictionary = session._dice.damage(int(dice[1]), int(dice[0]), int(dice[2]))
		hero.hp = mini(int(hero.hp_max), int(hero.hp) + int(roll.total))
	for _wound in range(int(effect.get("mend", 0))):
		for zone: String in hero.injuries.keys():
			if hero.injuries[zone] != "wounded": continue
			_with_armor(session, hero, func() -> void: hero.injuries.erase(zone))
			break
	if effect.has("satiety"):
		hero.satiety = mini(100, int(hero.satiety) + int(effect.satiety))
	if effect.has("torch_steps"):
		hero.torch_steps = maxi(int(hero.torch_steps), int(effect.torch_steps))
		hero.torch_lit = true
	if effect.has("lantern_ticks"):
		hero.lantern_ticks = mini(Mist.LANTERN_TICKS, int(hero.lantern_ticks) + int(effect.lantern_ticks))
	if effect.has("items"):
		session._items(actor, effect.items)
	if effect.has("humanism"):
		session._humanism(actor, int(effect.humanism))
	session._emit("item_used", {"actor": actor, "item": option, "icon": def.icon})
	return true

static func _with_armor(session: RefCounted, hero: Dictionary, change: Callable) -> void:
	var weapon_table: Dictionary = session._data.characters.weapons
	var before: int = Characters.dual_wield_armor(hero, weapon_table)
	change.call()
	hero.ac += Characters.dual_wield_armor(hero, weapon_table) - before

static func _equip(session: RefCounted, actor: int, id: String, def: Dictionary) -> void:
	var hero: Dictionary = session._state.party[actor]
	var slot: String = def.slot
	if not hero.has("gear"): hero.gear = {}
	if hero.gear.has(slot): _unequip(session, actor, slot)
	session._items(actor, {id: -1})
	hero.gear[slot] = id
	if slot == "weapon":
		hero.base_weapon = hero.weapon
		_with_armor(session, hero, func() -> void: hero.weapon = id)
	hero.ac += int(def.effect.get("ac", 0))
	# Les greffes restent : ranger l'objet ne rend pas l'Humanisme maximal.
	if def.effect.has("chrome") and not hero.get("grafted", {}).has(id):
		if not hero.has("grafted"): hero.grafted = {}
		hero.grafted[id] = true
		hero.chrome += int(def.effect.chrome)
		session._humanism(actor, 0)
	session._emit("item_equipped", {"actor": actor, "item": id, "slot": slot, "icon": def.icon})

static func _unequip(session: RefCounted, actor: int, slot: String) -> void:
	var hero: Dictionary = session._state.party[actor]
	var id: String = hero.gear[slot]
	hero.gear.erase(slot)
	hero.ac -= int(definition(id).effect.get("ac", 0))
	if slot == "weapon" and hero.weapon == id:
		_with_armor(session, hero, func() -> void: hero.weapon = hero.base_weapon)
	session._items(actor, {id: 1})
