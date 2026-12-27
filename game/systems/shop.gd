extends RefCounted

const Catalog = preload("res://systems/zone_catalog.gd")
const Characters = preload("res://systems/characters.gd")

var _owner: WeakRef
var _session: RefCounted:
	get: return _owner.get_ref()

func _init(session: RefCounted) -> void:
	_owner = weakref(session)

static func load_catalog() -> Dictionary:
	return {
		"implants": Catalog.read_dictionary("res://data/implants/implants.json"),
		"merchants": Catalog.read_dictionary("res://data/merchants/merchants.json")
	}

static func enemy_id(merchant_id: String) -> String:
	return "merchant_enemy_" + merchant_id

static func sold_flag(merchant_id: String, id: String) -> String:
	return "shop_sold_" + merchant_id + "_" + id

static func maximum_after_install(hero: Dictionary, implant: Dictionary) -> int:
	return maxi(0, int(hero.humanism_max) - chrome_cost(hero, implant))

static func chrome_cost(hero: Dictionary, implant: Dictionary) -> int:
	return maxi(1, int(implant.cost) - (2 if hero.feat == "chrome_tolerance" else 0))

static func current_after_install(hero: Dictionary, implant: Dictionary) -> int:
	return maxi(0, mini(int(hero.humanism), maximum_after_install(hero, implant)) - int(implant.install_humanism))

static func coin_price(implant: Dictionary, discount: int) -> int:
	return ceili(int(implant.payment.get("coins", 0)) * (100 - discount) / 100.0)

static func memory_to_erase(flags: Dictionary, catalog: Dictionary, requirement: String) -> String:
	if requirement.is_empty(): return ""
	var found: Array[String] = []
	var route_flags: Dictionary = {}
	for room: Dictionary in catalog.rooms.values():
		for interaction: Dictionary in room.interactions:
			route_flags[interaction.get("requires_flag", "")] = true
			for flag: String in interaction.get("requires_all_flags", []) + interaction.get("requires_any_flag", []):
				route_flags[flag] = true
		for event: Dictionary in room.events:
			var fragment: String = event.get("fragment", "")
			if flags.has(fragment) and (requirement == "any" or fragment == requirement):
				found.append(fragment)
	found.sort()
	for fragment: String in found:
		if not route_flags.has(fragment): return fragment
	return ""

static func can_install(hero: Dictionary, implant: Dictionary) -> bool:
	return not hero.implants.has(implant.slot) and hero.hp > 0 and hero.humanism > 0

static func can_afford(hero: Dictionary, implant: Dictionary, discount: int, flags: Dictionary, catalog: Dictionary) -> bool:
	var payment: Dictionary = implant.payment
	if int(hero.items.get("coins", 0)) < coin_price(implant, discount): return false
	for item: String in payment.get("items", {}):
		if int(hero.items.get(item, 0)) < int(payment.items[item]): return false
	if payment.has("body_part") and hero.injuries.get(payment.body_part) == "lost": return false
	return not payment.has("memory") or not memory_to_erase(flags, catalog, payment.memory).is_empty()

func open(merchant_id: String, actor: int) -> bool:
	if _session._state.mode != "map" or not _session._data.merchants.has(merchant_id) \
			or _session._state.flags.has(enemy_id(merchant_id) + "_hostile"):
		return false
	var merchant: Dictionary = _session._data.merchants[merchant_id]
	if merchant.zone != _session._state.zone: return false
	var history: Dictionary = _session._state.flags.get("shop_history_" + merchant_id, {})
	_session._state.mode = "shop"
	_session._state.context = {"merchant": merchant_id, "actor": actor, "discount": history.get("discount", 0),
		"checked": history.get("checked", {}).duplicate(), "last_result": "", "pending": {}}
	return true

func command(cmd: Dictionary, actor: int) -> bool:
	if cmd.type != "shop" or not cmd.get("option") is String: return false
	var c: Dictionary = _session._state.context
	var option: String = cmd.option
	var target: Variant = cmd.get("target", "")
	if not target is String: return false
	if option == "confirm": return _confirm(c, target, actor)
	if actor != c.actor: return false
	match option:
		"buy": return _offer(c, actor, target, false)
		"talk": return _talk(c, actor, target)
		"close":
			_session._to_map()
			return true
		"cancel":
			if c.pending.is_empty(): return false
			c.pending = {}
			return true
	return false

func _in_stock(c: Dictionary, id: String) -> bool:
	return id in _session._data.merchants[c.merchant].stock \
		and _session._data.implants.has(id) and not _session._state.flags.has(sold_flag(c.merchant, id))

func _offer(c: Dictionary, actor: int, id: String, free: bool) -> bool:
	if not c.pending.is_empty() or not _in_stock(c, id): return false
	var hero: Dictionary = _session._state.party[actor]
	var implant: Dictionary = _session._data.implants[id]
	if not can_install(hero, implant) or (not free and not can_afford(hero, implant, c.discount,
			_session._state.flags, _session._data)):
		return false
	if maximum_after_install(hero, implant) < 25 or current_after_install(hero, implant) < 25:
		c.pending = {"id": id, "free": free, "unanimous": maximum_after_install(hero, implant) == 0, "votes": {}}
		return true
	_install(c, actor, id, free)
	return true

func _confirm(c: Dictionary, id: String, actor: int) -> bool:
	var pending: Dictionary = c.pending
	if pending.is_empty() or pending.id != id or (not pending.unanimous and actor != c.actor) \
			or pending.votes.has(str(actor)):
		return false
	pending.votes[str(actor)] = true
	if not pending.unanimous or pending.votes.size() == _session._state.party.size():
		_install(c, c.actor, id, pending.free)
	return true

func _install(c: Dictionary, actor: int, id: String, free: bool) -> void:
	var implant: Dictionary = _session._data.implants[id]
	var flags: Dictionary = _session._state.flags
	var hero: Dictionary = _session._state.party[actor]
	if not free:
		var payment: Dictionary = implant.payment
		var items: Dictionary = payment.get("items", {}).duplicate()
		items["coins"] = coin_price(implant, c.discount)
		_session._pay(actor, items)
		if payment.has("body_part"):
			var weapons: Dictionary = _session._data.characters.weapons
			var prior := Characters.dual_wield_armor(hero, weapons)
			hero.injuries[payment.body_part] = "lost"
			hero.ac += Characters.dual_wield_armor(hero, weapons) - prior
			_session._emit("injury", {"actor": actor, "zone": payment.body_part, "severity": "lost"})
		if payment.has("memory"):
			var memory := memory_to_erase(flags, _session._data, payment.memory)
			flags.erase(memory)
			flags["shop_forgot_" + memory] = true
	_session._install_implant(actor, implant, id)
	hero.shop_implanted = true
	_session._humanism(actor, -int(implant.install_humanism))
	for flag: String in implant.unlocks_flags + implant.locks_flags:
		flags[flag] = true
	if implant.has("ending_tag"): flags[implant.ending_tag] = true
	flags[sold_flag(c.merchant, id)] = true
	c.pending = {}
	c.last_result = "installed"
	_session._emit("implant_installed", {"actor": actor, "implant": id})
	if hero.humanism_max <= 0:
		_session._defeat(actor, "humanism_collapse")

func _talk(c: Dictionary, actor: int, verb: String) -> bool:
	var merchant: Dictionary = _session._data.merchants[c.merchant]
	if not c.pending.is_empty() or not merchant.checks.has(verb) or c.checked.has(verb): return false
	var first := ""
	if verb == "steal":
		for id: String in merchant.stock:
			if _in_stock(c, id) and can_install(_session._state.party[actor], _session._data.implants[id]):
				first = id
				break
		if first.is_empty(): return false
	var check: Dictionary = merchant.checks[verb]
	var success: bool = _session._check(actor, check.skill, int(check.dc), "shop_" + verb).success
	c.checked[verb] = success
	c.last_result = "success" if success else "failure"
	if success and verb in ["haggle", "threaten"]:
		c.discount = maxi(c.discount, 30 if verb == "haggle" else 50)
	_session._state.flags["shop_history_" + c.merchant] = {"checked": c.checked.duplicate(), "discount": c.discount}
	if success and verb == "steal":
		return _offer(c, actor, first, true)
	if not success and verb != "haggle":
		var id := enemy_id(c.merchant)
		_session._state.flags[id + "_hostile"] = true
		_session._combat.open(id, "market", verb == "steal")
	return true

static func available_power(hero: Dictionary, implant: Dictionary, id: String, state: Dictionary) -> bool:
	if not Characters.has_working_implant(hero, implant, id) or hero.hp <= 0 or hero.humanism <= 0:
		return false
	var power: Dictionary = implant.power
	if state.mode == "map":
		return (power.has("heal_hp") and hero.hp < hero.hp_max) or power.get("night_vision", false)
	if state.mode != "combat": return false
	var c: Dictionary = state.context
	if int(c.order[c.index]) != int(hero.slot): return false
	if power.has("mercy") and c.foe.mercy_goal <= 0 and not (power.has("heal_hp") or power.has("stun_foe")):
		return false
	return true

func use_implant(actor: int, id: String) -> bool:
	var state: Dictionary = _session._state
	var hero: Dictionary = state.party[actor]
	var implant: Dictionary = _session._data.implants.get(id, {})
	if implant.is_empty() or not available_power(hero, implant, id, state): return false
	var power: Dictionary = implant.power
	_session._humanism(actor, -int(implant.use_humanism))
	_session._emit("implant_used", {"actor": actor, "implant": id})
	if hero.humanism > 0:
		hero.hp = mini(int(hero.hp_max), int(hero.hp) + int(power.get("heal_hp", 0)))
		if power.get("night_vision", false):
			hero.implant_sight_until = state.clock + 5
		if state.mode == "combat":
			var c: Dictionary = state.context
			if not c.has("implant_powers"): c.implant_powers = {}
			if not c.implant_powers.has(str(actor)): c.implant_powers[str(actor)] = {}
			c.implant_powers[str(actor)][id] = c.round + 1
			if power.get("stun_foe", false): c.foe.stun = true
			if power.has("mercy") and c.foe.mercy_goal > 0:
				c.foe.mercy = mini(int(c.foe.mercy_goal), int(c.foe.mercy) + int(power.mercy))
			if power.has("free_strike"):
				_session._combat._damage(int(power.free_strike), "torso", actor)
	if state.mode == "combat": _session._combat._advance()
	return true

func tick_implants() -> void:
	for hero: Dictionary in _session._state.party:
		if hero.hp <= 0: continue
		var loss := 0
		for id: String in hero.implants.values():
			var implant: Dictionary = _session._data.implants.get(id, {})
			var interval := int(implant.get("tick_interval", 0))
			if interval > 0 and int(_session._state.clock) % interval == 0 \
					and Characters.has_working_implant(hero, implant, id):
				loss += int(implant.tick_humanism)
		if loss > 0: _session._humanism(hero.slot, -loss)

func on_kill(actor: int) -> void:
	var hero: Dictionary = _session._state.party[actor]
	var loss := 0
	for id: String in hero.implants.values():
		var implant: Dictionary = _session._data.implants.get(id, {})
		if implant.has("kill_humanism") and Characters.has_working_implant(hero, implant, id):
			loss += int(implant.kill_humanism)
	if loss > 0: _session._humanism(actor, -loss)

func combat_bonuses(hero: Dictionary) -> Dictionary:
	var c: Dictionary = _session._state.context
	var activated: Dictionary = c.get("implant_powers", {}).get(str(hero.slot), {})
	var bonus := {"attack_bonus": 0, "damage_bonus": 0, "ac_bonus": 0}
	if hero.humanism <= 0: return bonus
	for id: String in activated:
		var implant: Dictionary = _session._data.implants[id]
		if int(activated[id]) < int(c.round) or not Characters.has_working_implant(hero, implant, id): continue
		for stat: String in bonus:
			bonus[stat] += int(implant.power.get(stat, 0))
	return bonus
