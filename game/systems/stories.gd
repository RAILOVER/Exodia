extends RefCounted

const Characters = preload("res://systems/characters.gd")

var _owner: WeakRef
var _session: RefCounted:
	get: return _owner.get_ref()

func _init(session: RefCounted) -> void:
	_owner = weakref(session)

func open_dialogue(id: String, parent: Dictionary = {}) -> void:
	var def: Dictionary = _session._data.dialogues[id]
	var actor: int = _session._choose(def.target)
	_session._state.party[actor].addressed += 1
	_session._state.mode = "dialogue"
	_session._state.context = {"id": id, "actor": actor, "node": def.start, "gestures": {}, "used": {}, "options_used": {}}
	if not parent.is_empty(): _session._state.context.parent = parent
	_session._emit("addressed", {"actor": actor, "text": def.nodes[def.start].text})

func open_special(id: String) -> void:
	var def: Dictionary = _session._data.encounters[id]
	var actor: int = _session._choose(def.target)
	_session._state.party[actor].addressed += 1
	var tracks: Dictionary = {}
	var clues: Dictionary = {}
	for track: String in def.tracks: tracks[track] = 0
	for clue: Dictionary in def.clues:
		if clue.get("initial", false): clues[clue.id] = true
		if clue.has("map_flag") and _session._state.flags.has(clue.map_flag): clues[clue.id] = true
	_session._state.mode = "special"
	_session._state.context = {"id": id, "actor": actor, "engaged": -1, "tracks": tracks, "clues": clues,
		"gestures": {}, "used": {}, "read": {}, "round": 1, "seduction_bonus": 0}
	_session._emit("addressed", {"actor": actor, "text": def.prompt})

func open_vat(actor: int, phase: String, id: String) -> void:
	var definition: Dictionary = _session._data.encounters[id]
	var hero: Dictionary = _session._state.party[actor]
	var anchor: String = _session._data.characters.anchors[hero.anchor]
	_session._state.mode = "vat"
	_session._state.context = {"id": id, "actor": actor, "phase": phase, "round": 1, "sleep": 0,
		"glass_hp": int(definition.glass_hp), "cables": int(definition.cables),
		"cable_damage": 0, "wake_failures": 0, "advantage": false, "disconnect": false,
		"turn_used": {}, "humanism_loss": 0, "start_hp": int(hero.hp)}
	var context: Dictionary = _session._state.context
	if phase == "call":
		context.isolated = true
		context.prompt = "Une voix promet de rendre ce que tu as perdu : %s." % anchor
		context.options = {"resist": "Résister à l’appel"}
	elif phase == "inside":
		context.prompt = "Près de ton Ancrage (%s), une présence te tend la main." % anchor
		context.options = {"wake": "Se réveiller", "stay": "Rester"}
		if definition.has("enter_cutscene"):
			_session._emit("cutscene", {"id": str(definition.enter_cutscene), "actor": actor, "visible_to": [actor]})
	_session._emit("vat_phase", {"actor": actor, "phase": phase})

func command(cmd: Dictionary, actor: int) -> bool:
	var context: Dictionary = _session._state.context
	var option: Variant = cmd.get("option")
	if not option is String: return false
	if _session._state.mode == "vat":
		return cmd.type == "vat" and _vat(option, actor, context)
	var special: bool = _session._state.mode == "special"
	var def: Dictionary = _session._data.encounters[context.id] if special else _session._data.dialogues[context.id]
	var speaker: int = int(context.engaged) if special and context.engaged >= 0 else int(context.actor)
	if cmd.type == "gesture": return _gesture(option, cmd, actor, speaker, context, def, special)
	if special and cmd.type == "read":
		var key: String = str(actor)
		for clue: Dictionary in def.clues:
			if clue.id != option or not clue.has("skill") or context.clues.has(option) or context.read.has(key): continue
			if clue.has("requires_flag") and not _session._state.flags.has(clue.requires_flag): return false
			context.read[key] = true
			if _session._check(actor, clue.skill, clue.dc, "clue").success:
				context.clues[option] = true
				_session._emit("clue", {"text": clue.text})
			return true
		return false
	if cmd.type != "choose": return false
	if not special:
		if actor != speaker: return false
		return _dialogue(option, actor, context, def)
	return _special(option, actor, context, def)

func _gesture(option: String, cmd: Dictionary, actor: int, speaker: int, context: Dictionary, def: Dictionary, special: bool) -> bool:
	if actor == speaker or option not in ["advice", "breath", "restraint", "interpose"]:
		return false
	if option == "restraint" and not special: return false
	var key: String = str(actor)
	var hero: Dictionary = _session._state.party[actor]
	if option == "advice":
		var choice: Variant = cmd.get("choice")
		var options: Array = def.verbs if special else def.nodes[context.node].options
		for row: Dictionary in options:
			if row.id == choice:
				context.gestures[key] = {"kind": option, "choice": choice}
				_session._emit("gesture", {"actor": actor, "kind": option, "choice": choice})
				return true
		return false
	if option == "interpose":
		if hero.get("interposed", false) or def.get("fixed_target", false): return false
		var skill: Variant = cmd.get("skill", "persuasion")
		if skill not in ["persuasion", "intimidation", "athletics"]: return false
		hero.interposed = true
		if _session._check(actor, skill, def.interpose_dc, option).success:
			context.actor = actor
			context.gestures.clear()
			if special:
				context.engaged = -1
				for track: String in def.tracks:
					if def.tracks[track].outcome in ["trap", "implant"]: context.tracks[track] = 0
		_session._emit("gesture", {"actor": actor, "kind": option})
		return true
	var usage: String = "%d:%s" % [actor, option]
	if context.used.has(usage) or context.gestures.get(key, {}).get("kind") in ["breath", "restraint"]: return false
	context.used[usage] = true
	context.gestures[key] = {"kind": option}
	_session._emit("gesture", {"actor": actor, "kind": option})
	return true

func _support(context: Dictionary) -> Dictionary:
	var bonuses: Dictionary = {}
	for slot: String in context.gestures:
		var kind: String = context.gestures[slot].kind
		if kind in ["breath", "restraint"]:
			var sides: int = 6 if kind == "breath" and _session._state.party[int(slot)].feat == "silver_tongue" else 4
			bonuses["%s P%d" % [kind, int(slot) + 1]] = _session._dice.die(sides) * (-1 if kind == "restraint" else 1)
	context.gestures.clear()
	return bonuses

func _dialogue(option: String, actor: int, context: Dictionary, def: Dictionary) -> bool:
	for row: Dictionary in def.nodes[context.node].options:
		if row.id != option or context.options_used.has(option) or not _session._available(row, actor): continue
		context.options_used[option] = true
		_session._pay(actor, row.get("cost", {}))
		var success := true
		if row.has("skill"):
			context.story_roll = _session._choice_check(actor, row, _support(context))
			success = context.story_roll.success
		_session._effect(actor, row.get("effects" if success else "failure", {}))
		if _session._state.mode == "defeat":
			return true
		var fight: Dictionary = row.get("fight" if success else "on_fail_fight", {})
		if not fight.is_empty() and not _session._state.flags.has(fight.get("unless_flag", "")):
			_session._combat.open(fight.enemy, fight.get("terrain", "east_trail"),
				fight.get("starts", "enemy") == "enemy", context.id + "_done", false, {
					"surprised_enemy": fight.get("starts") == "party", "source": context.id,
					"story_roll": context.get("story_roll", {}), "profile": fight.get("profile", ""),
					"feedback": row.get("effects" if success else "failure", {}).get("text", ""),
					"also_complete": fight.get("also_complete", [])})
			return true
		if success and row.has("dialogue"):
			open_dialogue(row.dialogue, {"mode": "dialogue", "context": context})
			return true
		var next: String = row.get("next", "") if success or not row.has("on_fail_next") else row.on_fail_next
		if next.is_empty():
			_session._state.flags[context.id + "_done"] = true
			if context.has("parent") and not _session._state.flags.has(context.parent.context.id + "_done"):
				_session._state.mode = context.parent.mode
				_session._state.context = context.parent.context
			else:
				_session._to_map()
		elif next != context.node:
			context.node = next
			context.gestures.clear()
			_session._emit("line", {"text": def.nodes[next].text})
		return true
	return false

func _special(option: String, actor: int, context: Dictionary, def: Dictionary) -> bool:
	for verb: Dictionary in def.verbs:
		if verb.id != option or not _session._available(verb, actor): continue
		if verb.has("requires_track") and context.get("unlocked_track") != verb.requires_track: return false
		if context.has("unlocked_track") and not verb.has("requires_track") and verb.get("outcome") != "leave": return false
		if verb.get("engaged_only", false) and context.engaged != actor: return false
		if verb.get("actor_only", false) and actor != context.actor: return false
		if verb.get("ally_only", false) and actor == context.actor: return false
		if verb.has("strike") and not _session._combat.can_strike(actor) and not _session._combat.can_strike(actor, true): return false
		if verb.get("engage", false) and context.engaged >= 0: return false
		_session._pay(actor, verb.get("cost", {}))
		if verb.has("dialogue"):
			open_dialogue(verb.dialogue, {"mode": "special", "context": context})
			return true
		if verb.has("outcome"):
			_finish_special(verb.outcome, actor, def, false)
			return true
		var success: bool = true
		if verb.has("skill") and not (verb.get("clue_auto", false) and not context.clues.is_empty()):
			var extras: Dictionary = _support(context) if actor == context.actor or actor == context.engaged else {}
			if verb.skill == "seduction" and context.seduction_bonus > 0:
				extras["réaction"] = context.seduction_bonus
				context.seduction_bonus = 0
			if actor == context.actor and context.has("actor_bonus"):
				extras["soutien"] = context.actor_bonus
				context.erase("actor_bonus")
			var check: Dictionary = verb
			if verb.get("bond_edge", false) and _session._state.party[actor].bond == context.actor:
				check = verb.merged({"edge": 1}, true)
			context.story_roll = _session._choice_check(actor, check, extras)
			success = context.story_roll.success
		if verb.has("strike"):
			var blow: Dictionary = _session._combat.strike(actor, int(verb.strike.ac), 0, 0, verb.id, not _session._combat.can_strike(actor))
			context.strike_damage = int(context.get("strike_damage", 0)) + int(blow.get("total", 0))
			success = context.strike_damage >= int(verb.strike.hp)
		if success and verb.has("grant_bonus"):
			context.actor_bonus = int(verb.grant_bonus)
		if success and verb.get("engage", false):
			context.engaged = actor
			context.actor = actor
			for clue: Dictionary in def.clues:
				if not clue.get("reaction", false): continue
				context.clues[clue.id] = true
				var witnesses: Array[int] = []
				for slot in range(3):
					if slot != actor: witnesses.append(slot)
				_session._emit("witness_clue", {"visible_to": witnesses, "text": clue.text})
		if success and verb.has("outcome_on_success"):
			_finish_special(verb.outcome_on_success, actor, def, true)
			return true
		if not success:
			if verb.get("engaged_only", false):
				context.engaged = -1
				for track: String in def.tracks:
					if def.tracks[track].outcome == "trap": context.tracks[track] = 0
			context.seduction_bonus += int(verb.get("on_failure_bonus", 0))
		var advance: Dictionary = verb.get("on_success" if success else "on_failure", {})
		_session._effect(actor, verb.get("effects" if success else "failure", {}))
		for track: String in advance:
			context.tracks[track] = clampi(int(context.tracks[track]) + int(advance[track]), 0, int(def.tracks[track].length))
			if context.tracks[track] == def.tracks[track].length:
				if def.tracks[track].outcome == "force_door": context.unlocked_track = track
				var finish: Dictionary = def.tracks[track]
				_session._effect(int(context.actor), finish.get("effects", {}))
				_finish_special(finish.outcome, actor, def.merged({"spared_text": finish.text}, true) if finish.has("text") else def, true)
				return true
		var assault: Dictionary = def.get("ally_strike", {})
		if not assault.is_empty() and int(context.round) % int(assault.every) == 0:
			_strike_ally(int(context.actor), int(assault.die))
		context.round += 1
		context.read.clear()
		return true
	return false

func _strike_ally(target: int, die: int) -> void:
	var allies: Array[int] = []
	for slot in range(3):
		if slot != target and _session._state.party[slot].hp > 1: allies.append(slot)
	if allies.is_empty(): return
	var ally: int = allies[_session._dice.die(allies.size()) - 1]
	var amount: int = mini(_session._dice.die(die), int(_session._state.party[ally].hp) - 1)
	_session._emit("damage_roll", {"actor": -1, "target": ally, "roll": {"total": amount}})
	_session._hurt(ally, amount)

func _finish_special(outcome: String, actor: int, def: Dictionary, revealed: bool) -> void:
	var context: Dictionary = _session._state.context
	match outcome:
		"trap":
			_session._emit("cutscene", {"id": def.trap_scene, "actor": actor,
				"beats": ["silhouettes", "blackout", "decapitation"]})
			_session._defeat(actor, def.trap_scene)
		"fight":
			_session._combat.open(def.fight_enemy, def.get("terrain", "east_trail"), not revealed,
				context.id + "_done", false, {"source": context.id, "story_roll": context.get("story_roll", {}),
				"profile": context.id})
		"spared":
			_session._state.flags[context.id + "_done"] = true
			_session._effect(actor, def.get("spared_effects", {}))
			_session._emit("special_spared", {"id": context.id, "text": def.spared_text})
			_session._to_map()
		"force_door":
			_session._emit("clue", {"text": def.force_text})
		"implant":
			_session._install_implant(actor, _session._data.characters.implants[def.implant], def.implant)
			_session._state.flags[context.id + "_done"] = true
			_session._emit("implant_forced", {"actor": actor, "implant": def.implant, "text": def.implant_text})
			_session._to_map()
		"leave":
			_session._to_map()
		"pass":
			_session._state.flags[context.id + "_passed"] = true
			_session._to_map()

func _vat(option: String, actor: int, context: Dictionary) -> bool:
	var def: Dictionary = _session._data.encounters[context.id]
	var target: int = context.actor
	var hero: Dictionary = _session._state.party[target]
	var key: String = str(actor)
	var active: int = 0
	for member: Dictionary in _session._state.party:
		if member.hp > 0: active += 1
	match context.phase:
		"call":
			if actor != target or option != "resist": return false
			if _session._save(actor, "wis", def.pull_dc, "charm").success:
				_session._emit("vat_resisted", {"actor": actor})
				_session._to_map()
			else:
				context.phase = "charmed"
				for field: String in ["isolated", "prompt", "options"]: context.erase(field)
				_session._emit("vat_phase", {"actor": actor, "phase": "charmed"})
			return true
		"charmed":
			if context.turn_used.has(key): return false
			if actor == target and option == "resist":
				if _session._save(actor, "wis", def.pull_dc, "charm").success:
					_session._to_map()
					return true
			elif actor != target and option == "hold":
				var roll: Dictionary = _session._check(actor, "athletics", 1, "hold")
				var oppose: Dictionary = _session._check(target, "athletics", 1, "resist_hold")
				if int(roll.total) > int(oppose.total):
					_session._to_map()
					return true
			elif actor == target or option != "wait": return false
			context.turn_used[key] = true
			if context.turn_used.size() == active:
				context.turn_used.clear()
				context.round += 1
				if context.round > 2: open_vat(target, "inside", context.id)
			return true
		"inside":
			if context.turn_used.has(key): return false
			if actor == target:
				if option not in ["wake", "stay"]: return false
				if option == "wake":
					var bonuses: Dictionary = {"sagesse": Characters.modifier(hero.abilities.wis),
						"maîtrise": 2 if "wis" in hero.saves else 0, "humanisme": int(hero.tier == "whole")}
					if _session._roll(actor, int(def.wake_dc) + int(def.wake_increment) * int(context.wake_failures),
							bonuses, "wake", int(context.advantage)).success:
						_exit_vat(context, def, "wake")
						return true
					context.advantage = false
					context.wake_failures += 1
				else:
					_session._emit("vat_vision", {"actor": actor, "temporary_hp": 2, "visible_to": [actor]})
			else:
				match option:
					"call_anchor":
						var ally: Dictionary = _session._state.party[actor]
						if _session._check(actor, "persuasion", def.anchor_dc, option, int(ally.bond == target or hero.bond == actor)).success:
							context.advantage = true
					"cut_cables":
						if _session._check(actor, "technology", def.cable_dc, option).success:
							context.disconnect = true
					"break_glass", "attack_cables":
						var secondary: bool = not _session._combat.can_strike(actor)
						if secondary and not _session._combat.can_strike(actor, true): return false
						var attack: Dictionary = _session._combat.strike(actor, int(def.glass_ac if option == "break_glass" else def.cable_ac), 0, 0, option, secondary)
						if not attack.is_empty():
							if option == "break_glass":
								context.glass_hp = maxi(0, int(context.glass_hp) - int(attack.total))
								if context.glass_hp == 0:
									_session._state.flags[context.id + "_liquid"] = true
									hero.hp = maxi(1, int(hero.hp) - _session._dice.die(4))
									_exit_vat(context, def, option)
									return true
							else:
								context.cable_damage += int(attack.total)
								if context.cable_damage >= int(def.cable_hp):
									context.cable_damage = 0
									context.cables -= 1
									if context.cables == 0: context.disconnect = true
					"wait": pass
					_: return false
			context.turn_used[key] = true
			if context.turn_used.size() == active:
				context.turn_used.clear()
				context.round += 1
				context.sleep += 1
				context.humanism_loss += int(def.drain_humanism)
				_session._humanism(target, -int(def.drain_humanism))
				hero.hp = maxi(1, int(hero.hp) - int(def.drain_hp))
				if context.disconnect:
					_exit_vat(context, def, "cables")
				elif context.sleep >= def.rounds:
					hero.hp = 1
					hero.sequelae.vat = _session._dice.die(6)
					_exit_vat(context, def, "abandoned")
				else:
					var witnesses: Array[int] = []
					for slot in range(3):
						if slot != target: witnesses.append(slot)
					_session._emit("vat_round", {"actor": target, "sleep": context.sleep, "visible_to": witnesses})
			return true
	return false

func _exit_vat(context: Dictionary, def: Dictionary, method: String) -> void:
	if method == "wake":
		_session._humanism(context.actor, -maxi(0, int(def.min_loss) - int(context.humanism_loss)))
	_session._state.party[context.actor].vat_memory = true
	_session._state.flags[context.id + "_done"] = true
	_session._emit("vat_exited", {"actor": context.actor, "method": method, "text": "Le bonheur se déchire : derrière le verre, une gueule. La cuve relâche sa prise."})
	_session._to_map()
