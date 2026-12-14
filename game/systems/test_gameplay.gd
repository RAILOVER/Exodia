extends SceneTree

const Session = preload("res://systems/session.gd")
const Characters = preload("res://systems/characters.gd")
const Dice = preload("res://systems/dice.gd")
const Gateway = preload("res://systems/gameplay_gateway.gd")

var _failures := 0
var _checks := 0
var _events: Array[Dictionary] = []

class SaveMenu extends "res://gameplay/gates.gd":
	var test_save_path: String

	func _has_camp_save() -> bool:
		return FileAccess.file_exists(test_save_path)

func _initialize() -> void:
	_run.call_deferred()

func _expect(ok: bool, label: String) -> void:
	_checks += 1
	if ok: return
	_failures += 1
	printerr("FAIL: " + label)

func _run() -> void:
	_dice()
	_creation()
	_character_catalog()
	_progression()
	_techniques()
	_disk_checkpoint()
	_offline_lobby_load()
	_dialogue_vat()
	_special()
	_combat()
	_carried_ally_after_fleeing()
	_long_rest_heals_a_carried_ally()
	_group_stealth_requires_two_standing_heroes()
	_winch_assist_requires_a_standing_ally()
	_implant_requires_explicit_choice()
	_stun_cancels_telegraph()
	_rear_rank_blocks_guillotine()
	_vat_attacks_spend_ammunition()
	_vat_shards_preserve_one_hp()
	_prepared_brazier_carries_into_battle()
	_network_gateway()
	_upper_city()
	_vat_gardens()
	_tollkeeper_interposition()
	_brawl_consumes_help()
	_dual_wielder_armor()
	_sentinel_interception_requires_a_hit()
	_host_leader_transfer()
	print("%d assertions, %d failures — dice, creation, dialogue/vat, special, combat and shared defeat" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)

func _send(session: Session, type: String, actor: int = 0, fields: Dictionary = {}) -> bool:
	var command: Dictionary = fields.duplicate(true)
	command.merge({"type": type, "actor": actor, "revision": session.snapshot().revision})
	return session.dispatch(JSON.parse_string(JSON.stringify(command)))

func _new(seed_value: int, presets: Array[int] = [0, 1, 2]) -> Session:
	var session := Session.new(true, seed_value)
	session._save_path = ""
	session.event_emitted.connect(func(event: Dictionary) -> void: _events.append(event))
	var catalog: Dictionary = session.catalog()
	for slot in range(3):
		var sheet: Dictionary = catalog.characters.presets[presets[slot]].duplicate(true)
		sheet.bond = (slot + 1) % 3
		if not _send(session, "create", slot, {"sheet": sheet}):
			_expect(false, "start: preset %d" % slot)
	if not _send(session, "start"):
		_expect(false, "start: assembled party")
	return session

func _disk_checkpoint() -> void:
	var path := "user://test-camp-%d.json" % OS.get_process_id()
	var host: Session = _new(4)
	host._save_path = path
	host._state.positions[0] = [3, 33]
	host._state.flags.test_checkpoint = true
	var replica := Session.new(false)
	replica._save_path = path
	_expect(replica.apply_snapshot(host.snapshot())
		and not _send(replica, "interact", 0, {"option": "camp"})
		and not FileAccess.file_exists(path), "a replica cannot write a camp save")
	var gateway := Gateway.new(host)
	_expect(gateway.apply_command(0, {"type": "interact", "option": "camp", "revision": host.snapshot().revision}).accepted
		and FileAccess.file_exists(path), "an authenticated camp action writes only on its host")
	var payload: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	_expect(payload.version == 1 and payload.checkpoint.flags.test_checkpoint, "camp save is versioned JSON")
	var fresh := Session.new(true, 4)
	fresh._save_path = path
	_expect(not Gateway.new(fresh).apply_command(0, {"type": "load", "revision": 0}).accepted,
		"a remote seat cannot load the host's local file")
	_expect(_send(fresh, "load") and fresh.snapshot().positions[0] == [3, 33]
		and fresh.snapshot().party == host.snapshot().party and fresh.snapshot().revision == 1,
		"the menu loads the camp into a fresh authority and uses its revision")
	payload.version += 1
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(payload))
	file.close()
	var unknown := Session.new(true)
	unknown._save_path = path
	_expect(not _send(unknown, "load") and unknown.snapshot().mode == "creation",
		"unknown versions leave the menu session untouched")
	DirAccess.remove_absolute(path)

func _offline_lobby_load() -> void:
	var coop := CoopSession.new()
	root.add_child(coop)
	_expect(coop.create_lobby(NetTransport.MODE_SOLO, "Test", {"seed": 4}) == OK
		and coop.set_ready(true) == OK and coop.start_game() == OK, "start the offline lobby")
	var path := "user://test-offline-camp-%d.json" % OS.get_process_id()
	var checkpoint: Session = _new(4)
	checkpoint._save_path = path
	checkpoint._state.positions[0] = [3, 33]
	_expect(_send(checkpoint, "interact", 0, {"option": "camp"}) and FileAccess.file_exists(path),
		"write the offline camp fixture")
	coop._gameplay._save_path = path
	var menu := SaveMenu.new()
	menu.test_save_path = path
	menu.bind_coop(coop)
	root.add_child(menu)
	var load_button: Button
	for child: Node in menu._actions.get_children():
		if child is Button and child.text == "Charger le dernier feu":
			load_button = child
			break
	_expect(load_button != null, "the offline lobby's creation menu offers to load its camp save")
	if load_button != null:
		load_button.pressed.emit()
		_expect(coop.state.mode == "map" and coop.state.positions[0] == [3, 33]
			and menu._state.revision == coop.state.revision, "pressing Load restores the offline lobby's authoritative state")
	menu.free()
	coop.free()
	DirAccess.remove_absolute(path)

func _walk(session: Session, direction: String, count: int) -> void:
	for step in range(count):
		if not _send(session, "move", 0, {"option": direction}):
			_expect(false, "walk %s at %s" % [direction, str(session.snapshot())])
			return

func _dice() -> void:
	var a := Dice.new(313)
	var b := Dice.new(313)
	var saw_one := false
	var saw_twenty := false
	var rerolled := false
	for index in range(120):
		var edge: int = index % 3 - 1
		var roll: Dictionary = a.check(14, {"skill": 3}, edge)
		_expect(roll == b.check(14, {"skill": 3}, edge), "identical seeded rolls")
		_expect(roll.faces.size() == (1 if edge == 0 else 2) and roll.total == roll.natural + 3, "visible faces and bonus")
		_expect(roll.success == (roll.natural == 20 or (roll.natural != 1 and roll.total >= 14)), "check outcome")
		if edge != 0:
			_expect(roll.natural == (roll.faces.max() if edge == 1 else roll.faces.min()), "edge selects face")
		saw_one = saw_one or roll.natural == 1
		saw_twenty = saw_twenty or roll.natural == 20
	_expect(saw_one and saw_twenty, "natural extremes")
	var lucky := Dice.new(42)
	for index in range(100):
		var roll: Dictionary = lucky.check(15, {}, 0, true)
		rerolled = rerolled or not roll.rerolls.is_empty()
	_expect(rerolled, "smallfolk rerolls a natural 1")

func _creation() -> void:
	var session := Session.new(true, 47)
	var data: Dictionary = session.catalog().characters
	for draft: Dictionary in data.presets:
		_expect(not Characters.build(draft, 0, data).is_empty(), "valid preset " + draft.name)
	var draft: Dictionary = data.presets[0].duplicate(true)
	var hero: Dictionary = Characters.build(draft, 0, data)
	if hero.is_empty(): return
	_expect(hero.abilities.str == 17 and hero.hp_max == 14 and hero.humanism == 100, "derived statistics")
	draft.abilities.wis = 15
	_expect(Characters.build(draft, 0, data).is_empty(), "reject overspent statistics")
	_expect(not _send(session, "start"), "cannot begin with missing heroes")
	_expect(not session.dispatch({"type":"create", "actor":1, "revision":0, "sheet":data.presets[0]}, 0), "slot authorization")
	var remote := Session.new(false)
	var source: Session = _new(20)
	if source.snapshot().mode != "map": return
	_expect(remote.apply_snapshot(JSON.parse_string(JSON.stringify(source.snapshot()))), "replica accepts revision")
	_expect(not remote.apply_snapshot(source.snapshot()), "replica rejects stale revision")
	_expect(not _send(remote, "move", 0, {"option":"north"}), "replica cannot roll or mutate")
	_expect(not source.dispatch({"actor":0, "type":"move", "option":"north", "revision":0}), "host rejects stale command")
	_expect(not _send(source, "move", 1, {"option":"north"}), "follower cannot move the group")
	_walk(source, "north", 1)
	_expect(source.snapshot().positions == [[10,36],[10,37],[10,38]], "followers keep the trail")

func _character_catalog() -> void:
	var session := Session.new(true, 4)
	var data: Dictionary = session.catalog().characters
	var classes := {"sworn_blade": 10, "berserker": 12, "shade": 8, "huntsman": 10,
		"confessor": 8, "occultist": 6, "mechanist": 8, "surgeon": 8}
	var feats := ["tough", "alert", "great_weapon_master", "sharpshooter", "brawler", "mobile", "sentinel",
		"dual_wielder", "iron_will", "flesh_first", "chrome_tolerance", "iron_stomach", "field_medic", "hardy",
		"keen_eye", "lucky", "silver_tongue", "ancient_reader"]
	_expect(data.classes.size() == classes.size() and data.feats.size() == feats.size(), "complete character catalog")
	for id: String in classes:
		var draft: Dictionary = data.presets[0].duplicate(true)
		var job: Dictionary = data.classes[id]
		draft.class_id = id
		var known: Array = data.backgrounds[draft.background].skills + job.get("fixed", [])
		draft.skills = []
		for skill: String in job.skills:
			if skill not in known and draft.skills.size() < int(job.choices): draft.skills.append(skill)
		draft.skills.append("nature" if data.skills.has("nature") else "seduction" if "seduction" not in draft.skills else "technology")
		for feat: String in feats:
			draft.feat = feat
			var hero: Dictionary = Characters.build(draft, 0, data)
			_expect(not hero.is_empty() and hero.feat == feat and hero.hp_max == classes[id] + 2 + (2 if feat == "tough" else 0)
				and hero.saves == job.saves and hero.weapon == job.kits[0].weapon, "valid %s / %s" % [id, feat])

func _progression() -> void:
	var session: Session = _new(4)
	var hero: Dictionary = session._state.party[0]
	var starting_hp: int = hero.hp_max
	session._combat.open("sentinel", "esplanade")
	session._combat._damage(session._state.context.foe.hp, "torso")
	_expect(session._state.xp == 100 and hero.level == 1, "a won battle grants team XP")
	session._discover("test_progression", "Témoin")
	session._discover("test_progression", "Témoin")
	_expect(session._state.xp == 150, "the same fragment grants XP only once")
	session._award_xp("combat", "test_levels", 2550)
	_expect(hero.level == 4 and hero.hp_max == starting_hp + 3 * 10 and hero.advancements == [4],
		"a threshold jump grants all intervening hit dice and a level-four advancement")
	_expect(_send(session, "advance", 0, {"option": "path", "value": "breaker"})
		and not _send(session, "advance", 0, {"option": "path", "value": "bulwark"}), "one valid class path")
	_expect(not _send(session, "advance", 0, {"option": "feat", "value": "tough"})
		and _send(session, "advance", 0, {"option": "ability", "value": "con"})
		and hero.hp_max == starting_hp + 34, "a duplicate feat is rejected; +2 CON adjusts all four levels")
	session._award_xp("combat", "test_level_five", 3800)
	_expect(Characters.proficiency(hero) == 3, "level five grants +3 proficiency")
	session._award_xp("combat", "test_level_ten", 100000)
	_expect(hero.level == 10 and Characters.proficiency(hero) == 4 and hero.advancements == [8], "cap and mastery at level ten")
	_expect(_send(session, "advance", 0, {"option": "feat", "value": "lucky"})
		and Characters.has_feat(hero, "lucky") and hero.lucky_uses == 2 and hero.advancements.is_empty(),
		"level eight adds a functional feat without replacing the initial feat")

func _techniques() -> void:
	var catalog: Dictionary = _new(4)._data.characters.techniques
	for id: String in catalog:
		var session: Session = _new(4)
		var rule: Dictionary = catalog[id]
		var hero: Dictionary = session._state.party[0]
		hero.class_id = rule.get("class_id", "mechanist")
		hero.level = 5
		hero.hp = 5
		hero.items[id] = 1
		session._combat.open("garden_husk" if id == "turn_corrupted" else "sentinel", "esplanade")
		var context: Dictionary = session._state.context
		context.order = [0, 1, 2, 3]
		context.index = 0
		context.foe.hp = 1 if id == "sleep" else 100
		hero.rank = "front"
		context.foe.rank = "front"
		if id == "lesser_restoration": hero.states.poisoned = 3
		if id == "kit": hero.states.bleeding = 1
		if id == "misty_step": hero.states.restrained = 3
		var rank: int = int(rule.get("rank", 0))
		var blood: bool = id == "shards"
		var before_humanism: int = hero.humanism
		session._dice = Dice.new(_seed_for_d20(1))
		_expect(_send(session, "combat", 0, {"option":"technique", "id":id, "target":0, "blood":blood}),
			"usable technique: " + id)
		if blood:
			_expect(hero.hp == 2 and hero.humanism == before_humanism - 1 and hero.spent_slots[0] == 0, "blood magic pays HP and Humanism, not a slot")
		elif rank > 0:
			_expect(hero.spent_slots[rank - 1] == 1, "rite spends its rank: " + id)
		if rule.get("gadget", false):
			_expect(hero.items[id] == 0, "gadget consumes its item: " + id)
		var cleared: String = {"kit":"bleeding", "lesser_restoration":"poisoned", "misty_step":"restrained"}.get(id, "")
		if not cleared.is_empty():
			_expect(not hero.states.has(cleared), id + " removes " + cleared)
		if rule.has("status"):
			_expect(context.foe.states.has(rule.status), id + " applies " + rule.status)
		var state_effect: String = {"bless":"blessed", "guidance":"guided", "sanctuary":"sanctuary",
			"shield":"shielded", "rage":"rage", "stimulant":"stimulated"}.get(id, "")
		if not state_effect.is_empty():
			_expect(hero.states.has(state_effect), id + " applies " + state_effect)
		if id == "turn_corrupted":
			_expect(context.foe.states.has("stunned"), "Renvoi stuns a corrupted foe that fails its save")
		if id == "sleep":
			_expect(context.foe.states.has("sleeping"), "Sleep incapacitates a foe below the HP roll")
		if id == "aid":
			_expect(hero.aid_hp == 5 and session._state.party[1].aid_hp == 5, "Aid increases the party's max HP")
	var camp: Session = _new(4, [0, 1, 3])
	camp._state.positions[0] = [3, 33]
	var maker: Dictionary = camp._state.party[2]
	var scrap: int = maker.items.scrap
	_expect(not _send(camp, "craft", 2, {"option":"smoke_bomb"}), "crafting requires a long rest")
	_expect(_send(camp, "interact", 0, {"option":"camp", "method":"rest"})
		and _send(camp, "craft", 2, {"option":"smoke_bomb"})
		and maker.items.scrap == scrap - 1 and maker.items.smoke_bomb == 1, "crafting at the fire costs a scrap")

func _dialogue_vat() -> void:
	var session: Session = _new(374)
	if session.snapshot().mode != "map": return
	_walk(session, "north", 5)
	_expect(_send(session, "interact", 0, {"option":"refugee"}), "open refugee")
	var state: Dictionary = session.snapshot()
	_expect(state.mode == "dialogue" and int(state.context.get("actor", -1)) == 2, "NPC prefers the Confessor")
	if state.mode != "dialogue": return
	_expect(not _send(session, "choose", 0, {"option":"ask"}), "only the addressed hero may respond")
	_expect(_send(session, "gesture", 1, {"option":"advice", "choice":"ask"}), "witness marks an option")
	_expect(_send(session, "choose", 2, {"option":"ask"}), "speaker opens node two")
	_expect(_send(session, "choose", 2, {"option":"ration"}), "humane answer")
	_expect(session.snapshot().party[2].items.get("postern_key", 0) == 1, "refugee hands over key")
	_walk(session, "north", 17)
	_walk(session, "west", 6)
	_walk(session, "north", 13)
	_expect(_send(session, "interact", 0, {"option":"postern"}), "key opens postern")
	state = session.snapshot()
	if state.mode != "vat":
		_expect(false, "vat calls the party on map transfer")
		return
	var target: int = state.context.actor
	_expect(_send(session, "vat", target, {"option":"resist"}), "roll against call")
	for index in range(2):
		if session.snapshot().mode != "vat" or session.snapshot().context.phase != "charmed": break
		_send(session, "vat", target, {"option":"resist"})
		for slot in range(3):
			if slot != target and session.snapshot().mode == "vat":
				_send(session, "vat", slot, {"option":"wait"})
	if session.snapshot().mode == "map":
		_walk(session, "north", 5)
		_expect(_send(session, "interact", 0, {"option":"vat"}), "voluntary touch")
	state = session.snapshot()
	if state.mode != "vat" or state.context.phase != "inside":
		_expect(false, "inside the vat")
		return
	var inside: int = state.context.actor
	var before: Dictionary = state.party[inside]
	_expect(not session.view_for(inside).context.has("sleep") and session.view_for((inside + 1) % 3).context.has("sleep"),
		"only witnesses see the sleep track")
	for round_index in range(5):
		_expect(_send(session, "vat", inside, {"option":"stay"}), "vision action")
		for slot in range(3):
			if slot != inside: _expect(_send(session, "vat", slot, {"option":"wait"}), "outside action")
	state = session.snapshot()
	_expect(state.mode == "map" and state.party[inside].hp == 1 and state.party[inside].humanism == int(before.humanism) - 15,
		"vat drains but never kills")
	_expect(_send(session, "summary"), "slice summary after vat")

func _special() -> void:
	var defeated := false
	for seed_value in range(1, 32):
		var session: Session = _new(seed_value)
		if session.snapshot().mode != "map": return
		_walk(session, "north", 4)
		_walk(session, "west", 6)
		_expect(_send(session, "interact", 0, {"option":"camp"}), "camp checkpoint")
		var checkpoint: Dictionary = session.snapshot()
		_walk(session, "east", 16)
		_walk(session, "north", 4)
		var state: Dictionary = session.snapshot()
		if state.mode != "special":
			_expect(false, "contact opens special")
			return
		_expect(not _send(session, "choose", 1, {"option":"charm"}), "charm requires engagement")
		_send(session, "choose", 1, {"option":"approach"})
		state = session.snapshot()
		if state.context.engaged != 1: continue
		_expect(state.context.tracks.desire == 1 and state.context.clues.has("shadow"), "first success gives warning, not defeat")
		_expect(not session.view_for(1).context.clues.has("shadow") and session.view_for(2).context.clues.has("shadow"),
			"the shadow warning belongs to witnesses")
		_expect(not _send(session, "choose", 2, {"option":"charm"}), "second roll must come from the same hero")
		_send(session, "choose", 1, {"option":"charm"})
		state = session.snapshot()
		if state.mode != "defeat": continue
		defeated = true
		_expect(state.context.actor == 1 and state.party[1].dead and not state.party[0].dead and not state.party[2].dead,
			"one death loses the whole party")
		_expect(_events.any(func(event: Dictionary) -> bool: return event.type == "cutscene"), "trap announces cutscene")
		_expect(not _send(session, "move", 0, {"option":"west"}), "no continuation with two survivors")
		_expect(_send(session, "restore"), "restore from camp")
		state = session.snapshot()
		_expect(state.mode == "map" and state.positions == checkpoint.positions and state.party == checkpoint.party and state.flags == checkpoint.flags,
			"rollback restores party, tiles, flags; revision stays monotonic")
		break
	_expect(defeated, "two successful Seduction rolls cause defeat")
	var spare: Session = _new(4)
	if spare.snapshot().mode != "map": return
	_walk(spare, "east", 10)
	_walk(spare, "north", 8)
	if spare.snapshot().mode != "special":
		_expect(false, "spare path reaches encounter")
		return
	_expect(_send(spare, "choose", 0, {"option":"offer"}) and _send(spare, "choose", 2, {"option":"offer"}),
		"offer two rations")
	_expect(spare.snapshot().mode == "map" and spare.snapshot().flags.get("lost_beauty_done", false), "Pity ends encounter without combat")

func _combat() -> void:
	var session: Session = _new(39)
	if session.snapshot().mode != "map": return
	_walk(session, "north", 25)
	var state: Dictionary = session.snapshot()
	if state.mode != "combat":
		_expect(false, "contact opens separated combat")
		return
	_expect(state.context.foe.rank == "front" and state.context.foe.zones.size() == 5, "enemy ranks and five body zones")
	_events.clear()
	for step in range(30):
		state = session.snapshot()
		if state.mode != "combat": break
		var actor: int = state.context.order[state.context.index]
		var hero: Dictionary = state.party[actor]
		if state.context.foe.zones.right_arm > 0:
			if hero.rank == "back": _send(session, "combat", actor, {"option":"swap"})
			if _send(session, "combat", actor, {"option":"attack", "target":"right_arm"}): continue
		if _send(session, "combat", actor, {"option":"ignite"}): continue
		if _send(session, "combat", actor, {"option":"oil"}): continue
		if _send(session, "combat", actor, {"option":"attack", "target":"torso"}): continue
		_send(session, "combat", actor, {"option":"guard"})
	_expect(_events.any(func(event: Dictionary) -> bool: return event.type == "damage_roll"), "combat emits damage dice")
	_expect(_events.any(func(event: Dictionary) -> bool: return event.type == "zone_broken"), "targeted hits destroy a zone")
	_expect(session.snapshot().mode == "map" and session.snapshot().flags.get("sentinel_done", false), "sentinel can be defeated")

	var mortality: Session = _new(11)
	if mortality.snapshot().mode != "map": return
	_walk(mortality, "north", 25)
	for step in range(150):
		state = mortality.snapshot()
		if state.mode != "combat": break
		var actor: int = state.context.order[state.context.index]
		_send(mortality, "combat", actor, {"option":"guard"})
	_expect(mortality.snapshot().mode == "defeat", "combat also uses shared defeat")
	_expect(_events.any(func(event: Dictionary) -> bool: return event.type == "roll" and event.label == "death"), "death saving throws visible")

func _flee_with_downed_leader() -> Session:
	var session: Session = _new(4)
	session._combat.open("sentinel", "esplanade")
	session._state.party[0].hp = 0
	session._state.party[0].death_successes = 2
	session._state.party[0].death_failures = 2
	var context: Dictionary = session._state.context
	context.index = context.order.find(1)
	for seed_value in range(100):
		if Dice.new(seed_value).die(20) == 20:
			session._dice = Dice.new(seed_value)
			break
	_expect(_send(session, "combat", 1, {"option": "flee"}), "a standing ally attempts to flee")
	return session

func _carried_ally_after_fleeing() -> void:
	var session: Session = _flee_with_downed_leader()
	var state: Dictionary = session.snapshot()
	var hero: Dictionary = state.party[0]
	_expect(state.mode == "map" and hero.hp == 0 and hero.carried and state.leader == 1,
		"successful escape stabilizes the downed leader and puts a standing ally in front")
	_expect(hero.death_successes == 0 and hero.death_failures == 0, "stabilization clears the death counters")
	_expect(not _send(session, "move", 0, {"option": "north"})
		and not _send(session, "rank", 0, {"option": "back"})
		and not _send(session, "use", 0, {"option": "ration"})
		and session.snapshot() == state, "a carried ally cannot act or move independently")
	_events.clear()
	_expect(_send(session, "move", 1, {"option": "north"}), "the new leader can still move the party")
	state = session.snapshot()
	_expect(state.positions[0] == [10, 37] and state.party[0].carried and state.party[0].hp == 0
		and not _events.any(func(event: Dictionary) -> bool: return event.type == "roll" and event.label == "death"),
		"the ally moves with the party and does not roll death saves on the map")
	session._state.positions[1] = [3, 33]
	_expect(_send(session, "interact", 1, {"option": "camp"}), "the standing leader can use the campfire")
	_expect(session.snapshot().party[0].hp == 1 and not session.snapshot().party[0].carried
		and session._checkpoint.party[0].hp == 1, "the campfire restores the ally to 1 HP before saving")

	for damaged: bool in [false, true]:
		session = _flee_with_downed_leader()
		if damaged:
			_events.clear()
			session._state.steps = 24
			session._state.party[0].satiety = 0
			_expect(_send(session, "move", 1, {"option": "north"}), "starvation damages the carried ally on a map tick")
			hero = session.snapshot().party[0]
			_expect(not hero.carried and hero.hp == 0 and hero.death_failures == 1 and session.snapshot().mode == "map"
				and not _events.any(func(event: Dictionary) -> bool: return event.type == "roll" and event.label == "death"),
				"damage puts the ally back into the dying state without rolling on the map")
		_events.clear()
		session._state.positions[1] = [10, 11]
		_expect(_send(session, "interact", 1, {"option": "sentinel"}), "re-enter combat after fleeing")
		_expect(not session.snapshot().party[0].carried, "the ally is no longer carried in combat")
		for turn in range(3):
			state = session.snapshot()
			if state.mode != "combat" or state.context.round != 1: break
			var actor: int = state.context.order[state.context.index]
			_send(session, "combat", actor, {"option": "guard"})
		_expect(_events.any(func(event: Dictionary) -> bool:
			return event.type == "roll" and event.label == "death" and event.actor == 0),
			"the downed ally rolls a death save on their first combat turn")

	session = _flee_with_downed_leader()
	session._combat.open("sentinel", "esplanade")
	session._state.party[0].hp = 0
	session._combat._damage(int(session.snapshot().context.foe.hp), "torso")
	state = session.snapshot()
	_expect(state.mode == "map" and state.party[0].hp == 1 and not state.party[0].carried,
		"a victory brings the downed ally back to 1 HP")

	session = _flee_with_downed_leader()
	_expect(session._choose(["highest:wis"]) != 0, "automatic encounters cannot target an unconscious ally for a choice")
	session._stories.open_vat(1, "inside")
	_expect(_send(session, "vat", 1, {"option": "stay"})
		and _send(session, "vat", 2, {"option": "wait"})
		and session.snapshot().context.round == 2, "the vat proceeds without a turn from the carried ally")

func _long_rest_heals_a_carried_ally() -> void:
	for fed: bool in [true, false]:
		var session: Session = _flee_with_downed_leader()
		session._state.positions[1] = [3, 33]
		var hero: Dictionary = session._state.party[0]
		hero.items.ration = int(fed)
		_expect(_send(session, "interact", 1, {"option": "camp", "method": "rest"}),
			"long rest works as the first action at the campfire")
		var expected_hp: int = hero.hp_max if fed else ceili(int(hero.hp_max) / 2.0)
		_expect(hero.hp == expected_hp and not hero.carried and hero.items.ration == 0
			and session._checkpoint.party[0].hp == expected_hp,
			"carried ally gets and saves the normal long-rest healing (fed=%s, HP=%d, expected=%d, rations=%d)"
			% [fed, hero.hp, expected_hp, hero.items.ration])

func _group_stealth_requires_two_standing_heroes() -> void:
	var session: Session = _flee_with_downed_leader()
	session._state.party[2].hp = 0
	session._state.party[2].carried = true
	session._state.positions[1] = [10, 16]
	var before: Dictionary = session.snapshot()
	var fields := {"option": "bridge", "method": "stealth"}
	var accepted: bool = _send(session, "interact", 1, fields)
	var state: Dictionary = session.snapshot()
	_expect(not accepted and state == before, "lone bridge stealth is refused before rolling (accepted=%s, mode=%s)"
		% [accepted, state.mode])
	if not accepted:
		session._state.party[2].hp = 1
		session._state.party[2].carried = false
		_events.clear()
		_expect(_send(session, "interact", 1, fields)
			and _events.filter(func(event: Dictionary) -> bool:
				return event.type == "roll" and event.label == "group_stealth").size() == 2,
			"two standing heroes can still attempt group stealth")

func _winch_assist_requires_a_standing_ally() -> void:
	var session: Session = _flee_with_downed_leader()
	session._state.party[2].hp = 0
	session._state.party[2].carried = true
	session._state.positions[1] = [19, 2]
	var before: Dictionary = session.snapshot()
	var fields := {"option": "winch", "method": "assist"}
	var accepted: bool = _send(session, "interact", 1, fields)
	var state: Dictionary = session.snapshot()
	_expect(not accepted and state == before, "lone winch assist is refused before rolling (accepted=%s, roll=%s, edge=%s)"
		% [accepted, state.last_roll.get("label"), state.last_roll.get("edge")])
	if not accepted:
		_expect(_send(session, "interact", 1, {"option": "winch"})
			and session.snapshot().last_roll.edge == 0, "the winch still supports the unassisted technology check")
		session._state.party[2].hp = 1
		session._state.party[2].carried = false
		_expect(_send(session, "interact", 1, fields)
			and session.snapshot().last_roll.edge == 1, "a standing helper still grants advantage at the winch")

func _implant_requires_explicit_choice() -> void:
	var session: Session = _new(4)
	session._place("guardroom")
	session._state.positions[0] = [2, 6]
	var before: Dictionary = session.snapshot()
	_expect(not _send(session, "interact", 0, {"option": "table"}), "the table requires an explicit technique")
	_expect(not _send(session, "interact", 0, {"option": "table", "method": "unknown"}), "the table rejects an unknown technique")
	_expect(session.snapshot() == before, "an unspecified operation does not consume the implant or roll")
	_expect(_send(session, "interact", 0, {"option": "table", "method": "technology"}), "explicit operation still rolls")
	_expect(session.snapshot().party[0].humanism_max == 85 and session.snapshot().flags.has("implant_used"),
		"successful explicit operation installs the implant")

func _stun_cancels_telegraph() -> void:
	var session: Session = _new(4)
	session._combat.open("sentinel", "esplanade")
	var context: Dictionary = session._state.context
	context.index = context.order.find(3) - 1
	if context.index < 0: context.index = context.order.size() - 1
	var actor: int = context.order[context.index]
	context.round = 2
	context.last_cut = 2
	context.announcement = {"id": "guillotine", "actor": 0}
	_expect(_send(session, "combat", actor, {"option": "talk", "target": "password"}), "talk after a Guillotine warning")
	_expect(session.snapshot().last_roll.success and context.announcement.is_empty(),
		"a successful stun consumes the turn and cancels the pending Guillotine")

func _rear_rank_blocks_guillotine() -> void:
	for pending: bool in [false, true]:
		var session: Session = _new(4)
		session._combat.open("sentinel", "esplanade")
		var context: Dictionary = session._state.context
		context.round = 2
		context.foe.rank = "back"
		if pending:
			context.announcement = {"id": "guillotine", "actor": 0}
			context.last_cut = 2
		_events.clear()
		session._combat._enemy_turn()
		var attempted: bool = _events.any(func(event: Dictionary) -> bool:
			return event.type == "telegraph" or (event.type == "roll" and event.label == "Guillotine"))
		_expect(not attempted and context.announcement.is_empty(),
			"from the rear the sentinel can neither announce nor execute Guillotine")

func _vat_attacks_spend_ammunition() -> void:
	for option: String in ["break_glass", "attack_cables"]:
		var session: Session = _new(4, [0, 1, 3])
		session._stories.open_vat(0, "inside")
		var shooter: Dictionary = session._state.party[2]
		shooter.items.bolts = 0
		var secondary: String = shooter.secondary
		shooter.secondary = ""
		var before: Dictionary = session.snapshot()
		_expect(not _send(session, "vat", 2, {"option": option}) and session.snapshot() == before,
			option + " with no usable weapon neither rolls nor uses a turn")
		shooter.secondary = secondary
		shooter.items.bolts = 1
		_expect(_send(session, "vat", 2, {"option": option}) and shooter.items.bolts == 0,
			option + " spends a bolt on the attack roll")

		var fallback: Session = _new(4, [0, 1, 3])
		fallback._stories.open_vat(0, "inside")
		var mechanic: Dictionary = fallback._state.party[2]
		mechanic.items.bolts = 0
		_expect(_send(fallback, "vat", 2, {"option": option}), option + " falls back to the equipped club")
		var roll: Dictionary = fallback.snapshot().last_roll
		_expect(roll.get("label") == option and roll.get("bonuses", {}).get("arme") == Characters.modifier(mechanic.abilities.str)
			and mechanic.items.bolts == 0, option + " uses melee Strength and spends no ammunition")

func _vat_shards_preserve_one_hp() -> void:
	var session: Session = _new(4)
	session._stories.open_vat(0, "inside")
	session._state.context.glass_hp = 1
	session._state.party[0].hp = 1
	_expect(_send(session, "vat", 1, {"option": "break_glass"}), "attempt to break the weakened glass")
	var state: Dictionary = session.snapshot()
	_expect(state.mode == "map" and state.flags.has("vat_liquid") and state.party[0].hp == 1,
		"breaking the glass releases the hero, but shards do not place them at zero HP")

func _prepared_brazier_carries_into_battle() -> void:
	for terrain: String in ["bridge", "esplanade"]:
		var session: Session = _new(4)
		session._state.positions[0] = [17, 10]
		_expect(_send(session, "interact", 0, {"option": "braziers"}), "overturn the brazier on the map")
		session._state.flags.oil_barrel = true
		_events.clear()
		session._state.positions[0] = [10, 15] if terrain == "bridge" else [10, 11]
		_expect(_send(session, "interact", 0, {"option": "bridge" if terrain == "bridge" else "sentinel"}),
			"start the encounter through the host dispatcher")
		var context: Dictionary = session.snapshot().context
		var exploded: bool = _events.any(func(event: Dictionary) -> bool:
			return event.type == "roll" and event.label == "oil_explosion")
		_expect(context.fire == (terrain == "esplanade") and exploded == (terrain == "esplanade"),
			"the prepared brazier lights the esplanade and ignites prepared oil, but does not reach the bridge")

func _upper_city() -> void:
	var session: Session = _new(4)
	session._place("guardroom")
	session._state.positions[0] = [5, 2]
	var transition := {"option": "upper_city_gate"}
	_expect(not _send(session, "interact", 0, transition), "the Ville haute is gated by the vat resolution")
	session._state.flags.vat_done = true
	_expect(_send(session, "interact", 0, transition) and session.snapshot().map == "upper_city"
		and session.snapshot().positions == [[10, 13], [10, 14], [10, 15]],
		"the passage from Les Portes places the three heroes in the Ville haute")
	session._state.positions[0] = [10, 12]
	session._state.party[2].humanism = 60
	_expect(_send(session, "interact", 0, {"option": "first_instruction"})
		and session.snapshot().mode == "dialogue" and session.snapshot().context.actor == 2,
		"the waiting Fidèle addresses the lowest-Humanism hero")
	_expect(not _send(session, "choose", 0, {"option": "answer"})
		and _send(session, "choose", 2, {"option": "answer"})
		and _send(session, "choose", 2, {"option": "ask"})
		and session.snapshot().flags.has("LORE_Z1_PNJ_01"), "only the addressee can discover the Fidèle's testimony")
	for row: Array in [["schedule", [6, 8], "LORE_Z1_TRM_01"], ["upper_poster", [14, 5], "LORE_Z1_OBJ_01"]]:
		_expect(not session.snapshot().flags.has(row[2]), "the fragment is not revealed before examination")
		session._state.positions[0] = row[1]
		_expect(_send(session, "interact", 0, {"option": row[0]}) and session.snapshot().last_event.get("id") == row[2]
			and session.snapshot().flags.has(row[2]), "the map reveals " + row[2])
	for row: Array in [["patrol", [4, 10], "clockwork_patrol"], ["enforcer", [16, 8], "obedient_enforcer"]]:
		session._state.positions[0] = row[1]
		_expect(_send(session, "interact", 0, {"option": row[0]}) and session.snapshot().mode == "combat"
			and session.snapshot().context.id == row[2], "the map opens combat with " + row[2])
		session._combat._damage(int(session.snapshot().context.foe.hp), "torso")
	session._state.positions[0] = [10, 3]
	_expect(_send(session, "interact", 0, {"option": "inner_checkpoint"}) and session.snapshot().mode == "special"
		and session.snapshot().context.clues.has("table"), "the Péager makes the implant threat visible")
	_expect(not _send(session, "choose", 0, {"option": "submit"}), "only an engaged hero can accept examination")
	for seed_value in range(100):
		if Dice.new(seed_value).die(20) == 20:
			session._dice = Dice.new(seed_value)
			break
	_expect(_send(session, "choose", 0, {"option": "answer"})
		and _send(session, "choose", 0, {"option": "submit"}), "the Péager resolves compliance in two steps")
	var state: Dictionary = session.snapshot()
	_expect(state.mode == "map" and state.flags.has("tollkeeper_done") and not state.party[0].dead
		and state.party[0].implants.get("eyes") == "glass_eyes" and state.party[0].humanism_max == 87,
		"the forced implant costs 13 Humanism max without killing the hero")

func _vat_gardens() -> void:
	var session: Session = _new(4)
	session._place("upper_city")
	session._state.positions[0] = [10, 2]
	_expect(not _send(session, "interact", 0, {"option":"inner_door"}), "the Péager gates the gardens")
	session._state.flags.tollkeeper_done = true
	_expect(_send(session, "interact", 0, {"option":"inner_door"}) and session._state.map == "vat_gardens",
		"the Ville haute opens onto the gardens")
	session._state.positions[0] = [4, 9]
	_expect(_send(session, "interact", 0, {"option":"garden_register"}) and session._state.flags.has("LORE_Z2_TRM_01"),
		"the register reveals decades of immersion")
	for row: Array in [["garden_attendant", [15,9]], ["garden_husk", [14,3]]]:
		session._state.positions[0] = row[1]
		_expect(_send(session, "interact", 0, {"option":row[0]}) and session._state.context.id == row[0],
			"the gardens open combat with " + row[0])
		session._combat._damage(session._state.context.foe.hp, "torso")
	session._state.positions[0] = [6, 7]
	session._state.party[0].humanism = 60
	_expect(_send(session, "interact", 0, {"option":"garden_vat_west"})
		and session._state.context.actor == 0 and not session.view_for(1).context.has("prompt"),
		"only the selected hero receives the garden vat's invitation")
	var hero: Dictionary = session._state.party[0]
	var hp: int = hero.hp
	_expect(not _send(session, "vat", 1, {"option":"enter"})
		and _send(session, "vat", 0, {"option":"back_away"}) and hero.humanism == 58
		and session._state.context.vision_beat == "kingdom", "refusing causes forced entry and the golden vision")
	for beat: String in ["silhouettes", "monster"]:
		_expect(not _send(session, "vat", 0, {"option":"wake"}), "wake opens after the reveal")
		_expect(_send(session, "vat", 0, {"option":"stay"}) and _send(session, "vat", 1, {"option":"wait"})
			and _send(session, "vat", 2, {"option":"wait"})
			and session._state.context.vision_beat == beat and not session.view_for(1).context.has("vision_beat"),
			"the shared turns advance the private vision to " + beat)
	_expect(hero.hp == hp - 4 and hero.humanism == 52, "two rounds drain four life and six Humanism")
	session._dice = Dice.new(_seed_for_d20(20))
	_expect(_send(session, "vat", 0, {"option":"wake"}) and session._state.mode == "map"
		and session._state.flags.has("LORE_Z2_VIS_01"), "the hero wakes with the garden vision fragment")
	session._state.positions[0] = [4, 5]
	_expect(_send(session, "interact", 0, {"option":"sleeping_petitioner"})
		and _send(session, "choose", 0, {"option":"listen"})
		and not _send(session, "choose", 0, {"option":"listen"}), "the sleeper's first trust step cannot be repeated")
	session._dice = Dice.new(_seed_for_d20(20))
	_expect(_send(session, "choose", 0, {"option":"reassure"}) and session._state.mode == "map"
		and session._state.flags.has("LORE_Z2_PNJ_01") and not hero.dead, "reassuring the sleeper resolves the encounter without a fight")

func _seed_for_d20(face: int) -> int:
	for seed_value in range(1000):
		if Dice.new(seed_value).die(20) == face: return seed_value
	return -1

func _tollkeeper_interposition() -> void:
	var session: Session = _new(4)
	session._stories.open_special("tollkeeper")
	session._state.context.actor = 0
	var success_seed: int = _seed_for_d20(20)
	session._dice = Dice.new(success_seed)
	_expect(_send(session, "choose", 0, {"option": "answer"}) and session.snapshot().context.tracks.compliance == 1,
		"the original speaker accepts the first compliance step")
	session._dice = Dice.new(success_seed)
	_expect(_send(session, "gesture", 1, {"option": "interpose"}) and session.snapshot().context.actor == 1,
		"the witness takes over after a successful interposition")
	session._dice = Dice.new(success_seed)
	_expect(_send(session, "choose", 1, {"option": "answer"}), "the new speaker can answer the Péager")
	var state: Dictionary = session.snapshot()
	_expect(state.mode == "special" and state.context.get("tracks", {}).get("compliance") == 1
		and state.party[1].humanism_max == 100, "answering after interposition cannot trigger the implant")
	_expect(_send(session, "choose", 1, {"option": "submit"}) and session.snapshot().party[1].humanism_max == 87,
		"the replacement speaker reaches the trap only after accepting examination")

func _brawl_consumes_help() -> void:
	var session: Session = _new(4)
	session._combat.open("sentinel", "esplanade")
	var context: Dictionary = session._state.context
	context.order = [1, 0, 2, 3]
	context.index = 0
	session._state.party[1].rank = "front"
	session._state.party[0].rank = "front"
	session._state.party[0].feat = "brawler"
	_expect(_send(session, "combat", 1, {"option": "assist", "target": 0}), "an ally helps the brawler")
	_expect(_send(session, "combat", 0, {"option": "brawl"}), "the brawler attacks unarmed")
	var roll: Dictionary = session.snapshot().last_roll
	_expect(roll.label == "brawl" and roll.edge == 1 and not context.help.has("0"),
		"the punch uses and consumes Help (edge=%d, pending=%s)" % [roll.edge, context.help.has("0")])

func _dual_wielder_armor() -> void:
	var session: Session = _new(4)
	var data: Dictionary = session._data.characters
	var draft: Dictionary = data.presets[0].duplicate(true)
	draft.class_id = "huntsman"
	draft.skills = ["survival", "perception", "medicine", "seduction"]
	draft.feat = "dual_wielder"
	var archer: Dictionary = Characters.build(draft, 0, data)
	_expect(archer.ac == 13, "a shortbow and backup sword grant no dual-wield armor (AC=%d)" % archer.ac)

	draft = data.presets[1].duplicate(true)
	draft.bond = 2
	draft.feat = "dual_wielder"
	draft.rank = "front"
	var duelist: Dictionary = Characters.build(draft, 1, data)
	draft.feat = "alert"
	var normal_ac: int = Characters.build(draft, 1, data).ac
	_expect(duelist.ac == normal_ac + 1, "two one-handed weapons grant +1 AC")
	session._state.party[1] = duelist
	duelist.hp = 100
	session._combat.open("sentinel", "esplanade")
	var context: Dictionary = session._state.context
	context.announcement = {"id": "guillotine", "actor": 1}
	for seed_value in range(1000):
		var dice: Dice = Dice.new(seed_value)
		if dice.die(20) != 20: continue
		dice.damage(8, 4, 2)
		if dice.die(20) in [2, 3, 4]:
			session._dice = Dice.new(seed_value)
			break
	session._combat._enemy_turn()
	_expect(duelist.injuries.get("right_arm") == "lost" and duelist.ac == normal_ac,
		"Guillotine removes the dual-wield bonus when it severs the weapon arm (AC=%d)" % duelist.ac)

func _sentinel_interception_requires_a_hit() -> void:
	for hit: bool in [false, true]:
		var session: Session = _new(4)
		session._combat.open("sentinel", "esplanade")
		var context: Dictionary = session._state.context
		var defender: Dictionary = session._state.party[1]
		defender.feat = "sentinel"
		defender.rank = "front"
		defender.hp = 100
		context.guard["1"] = true
		context.announcement = {"id": "guillotine", "actor": 0}
		session._dice = Dice.new(_seed_for_d20(20 if hit else 1))
		session._combat._enemy_turn()
		_expect(context.intercept_round.get("1") == context.round and (defender.hp < 100) == hit,
			"the guarded ally intercepts, and only the hit deals damage")
		context.guard.clear()
		context.round += 1
		context.announcement = {"id": "guillotine", "actor": 0}
		session._events.clear()
		session._dice = Dice.new(_seed_for_d20(10))
		session._combat._enemy_turn()
		var rolls: Array = session._events.filter(func(event: Dictionary) -> bool:
			return event.type == "roll" and event.actor == -1)
		_expect(rolls.size() == 1 and rolls[0].edge == (-1 if hit else 0),
			"the next enemy attack has disadvantage only after an intercepted hit (previous hit=%s)" % hit)

func _host_leader_transfer() -> void:
	var unstarted := Session.new()
	_expect(not _send(unstarted, "transfer_leader", 1), "cannot transfer leadership before the party exists")
	var session: Session = _new(4)
	_expect(not Gateway.new(session).apply_command(1, {
		"type": "transfer_leader", "actor": 1, "revision": session.snapshot().revision,
	}).accepted, "only the local authority can transfer leadership")
	_expect(_send(session, "transfer_leader", 1) and session.snapshot().leader == 1,
		"host can transfer leadership to a connected successor")
	_expect(_send(session, "move", 1, {"option": "north"}), "new leader moves the party")
	session._state.party[0].hp = 0
	session._state.party[0].carried = true
	var before: Dictionary = session.snapshot()
	_expect(not _send(session, "transfer_leader", 0) and session.snapshot() == before,
		"a carried hero at zero HP cannot become leader")
	session._defeat(2, "combat")
	before = session.snapshot()
	_expect(not _send(session, "transfer_leader", 0) and session.snapshot() == before,
		"a zero-HP survivor cannot become leader even during defeat")

func _network_gateway() -> void:
	var session: Session = _new(4)
	var gateway := Gateway.new(session)
	session._stories.open_vat(1, "call")
	var revision: int = session.snapshot().revision
	var command := {"type": "vat", "option": "resist", "revision": revision, "die": 20}
	_expect(not gateway.apply_command(2, command.merged({"actor": 1})).accepted,
		"an authenticated witness cannot impersonate the called hero")
	_expect(not gateway.apply_command(2, command).accepted, "only the called hero can resist")
	_expect(not gateway.apply_command(0, {"type": "start", "revision": revision}).accepted,
		"starting the party is not a client gameplay command")
	for viewer: int in [0, 2, -1]:
		var context: Dictionary = gateway.snapshot(viewer).context
		_expect(context.isolated and int(context.actor) == 1 and not context.has("prompt") and not context.has("options"),
			"isolated prompt and options are absent for witnesses and pending reconnects")
	_expect(gateway.snapshot(1).context.options.has("resist") and gateway.snapshot(2, true).context.has("prompt"),
		"the intended recipient and trusted solo receive the prompt")
	_events.clear()
	var accepted: Dictionary = gateway.apply_command(1, JSON.parse_string(JSON.stringify(command)))
	_expect(accepted.accepted and accepted.revision == revision + 1, "authenticated JSON command advances authority revision")
	var roll: Dictionary = session.snapshot().last_roll
	_expect(roll.get("label") == "charm" and roll.get("natural") != 20,
		"the supplied die is ignored; the authority rolls using its RNG")
	for event: Dictionary in _events:
		if event.type != "roll": continue
		_expect(gateway.event_view(event, 2).is_empty() and gateway.event_view(event, -1).is_empty(),
			"isolated save event is not sent to witnesses or pending reconnects")
		_expect(gateway.event_view(event, 1).natural == roll.natural, "target receives the rolled die")
	_expect(gateway.snapshot(2).last_roll.is_empty() and gateway.snapshot(-1).last_roll.is_empty(),
		"the private roll is still absent after resolution and on reconnect")
	_expect(gateway.snapshot(1).last_roll.natural == roll.natural, "the target retains the roll in their snapshot")
	_expect(not gateway.apply_command(1, command).accepted, "a replayed revision is rejected")
