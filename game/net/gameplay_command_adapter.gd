class_name GameplayCommandAdapter
extends RefCounted
## Temporary serialized fixture. Replace with the gameplay command/state implementation.

const MAX_PATH_STEPS: int = 16
const CALLOUT_TIMEOUT_MS: int = 45000
const LEADER_REQUEST_TIMEOUT_MS: int = 15000
const TETHER_RESCUE_RADIUS: int = 12
const TETHER_RESCUE_DELAY_MS: int = 5000

var heroes: Array[Dictionary] = []
var leader_slot: int = 0
var defeated: bool = false
var combat: Dictionary = {}
var callout: Dictionary = {}
var _leader_offer: Dictionary = {}
var _interpose_used: Array[int] = []
var _stranded_since: Dictionary = {}
var _random: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	for slot: int in range(NetProtocol.MAX_PLAYERS):
		heroes.append({
			"slot": slot, "position": Vector2i(-slot, 0), "hp": 10, "max_hp": 10,
			"humanism": 100, "alive": true, "controller": "ai", "follow_auto": true,
		})


func snapshot(viewer_slot: int, see_all: bool = false) -> Dictionary:
	return {
		"heroes": heroes.duplicate(true), "leader_slot": leader_slot, "defeated": defeated,
		"combat": combat.duplicate(true), "callout": _callout_view(viewer_slot, see_all),
	}


func set_control(slot: int, controlled: bool) -> Array[Dictionary]:
	heroes[slot]["controller"] = "human" if controlled else "ai"
	if controlled:
		return []
	heroes[slot]["follow_auto"] = true
	_leader_offer.clear()
	var events: Array[Dictionary] = []
	if not callout.is_empty() and int(callout["target"]) == slot:
		for offset: int in range(1, heroes.size()):
			var candidate: int = (slot + offset) % heroes.size()
			if heroes[candidate]["controller"] == "human":
				_retarget_callout(candidate)
				events.append({"type": NetProtocol.CALLOUT_NODE})
				break
	if slot == leader_slot:
		for offset: int in range(1, NetProtocol.MAX_PLAYERS):
			var successor: int = (slot + offset) % NetProtocol.MAX_PLAYERS
			if heroes[successor]["controller"] == "human" and heroes[successor]["alive"]:
				events.append(_change_leader(successor))
				break
	return events


func choose_host_slot() -> int:
	if not callout.is_empty() and heroes[int(callout["target"])]["controller"] == "ai":
		return int(callout["target"])
	return -1


func apply_command(slot: int, kind: String, command: Dictionary) -> Array[Dictionary]:
	if slot < 0 or slot >= heroes.size() or not heroes[slot]["alive"] or defeated:
		return []
	match kind:
		NetProtocol.REQUEST_MOVE:
			return _move(slot, command)
		NetProtocol.REQUEST_ACTION:
			return _act(slot, command)
		NetProtocol.REQUEST_INTERACT:
			return _interact(slot, command)
		NetProtocol.REQUEST_PASS_LEADER, NetProtocol.REQUEST_LEADER:
			return _leadership(slot, kind, command)
		NetProtocol.CALLOUT_HOVER, NetProtocol.CALLOUT_CHOOSE, NetProtocol.CALLOUT_ADVICE, NetProtocol.CALLOUT_WHISPER_BONUS, NetProtocol.CALLOUT_RESTRAINT, NetProtocol.CALLOUT_INTERPOSE:
			return _callout_action(slot, kind, command)
		NetProtocol.PING:
			if command.get("position") is Vector2i:
				var position: Vector2i = command["position"]
				if _distance(position, heroes[slot]["position"]) <= NetProtocol.TETHER_RADIUS:
					return [{"type": NetProtocol.PING, "slot": slot, "position": position}]
	return []


func tick(allow_combat_ai: bool) -> Array[Dictionary]:
	if defeated:
		return []
	var now: int = Time.get_ticks_msec()
	if not callout.is_empty():
		if now >= int(callout["deadline"]):
			return _choose(0)
	elif not combat.is_empty() and allow_combat_ai:
		var turn_slot: int = int(combat["turn_slot"])
		if heroes[turn_slot]["controller"] == "ai":
			return _act(turn_slot, {"action": "guard"})
	if callout.is_empty() and combat.is_empty():
		var rescued: bool = false
		for follower: int in _stranded_since.keys():
			if now - int(_stranded_since[follower]) >= TETHER_RESCUE_DELAY_MS:
				heroes[follower]["position"] = heroes[leader_slot]["position"]
				heroes[follower]["follow_auto"] = true
				_stranded_since.erase(follower)
				rescued = true
		if rescued:
			return [{"type": NetProtocol.STATE_SNAPSHOT}]
	if not _leader_offer.is_empty() and now >= int(_leader_offer["deadline"]):
		var candidate: int = int(_leader_offer["candidate"])
		var automatic: bool = bool(_leader_offer["automatic"])
		_leader_offer.clear()
		if automatic and combat.is_empty() and callout.is_empty():
			return [_change_leader(candidate)]
	return []


func _move(slot: int, command: Dictionary) -> Array[Dictionary]:
	if not combat.is_empty() or not callout.is_empty() or not command.get("path") is Array:
		return []
	var path: Array = command["path"]
	if path.is_empty() or path.size() > MAX_PATH_STEPS:
		return []
	var previous: Vector2i = heroes[slot]["position"]
	for step: Variant in path:
		if not step is Vector2i or _distance(step, previous) != 1:
			return []
		if slot != leader_slot:
			var leader_position: Vector2i = heroes[leader_slot]["position"]
			var next_distance: int = _distance(step, leader_position)
			if next_distance > NetProtocol.TETHER_RADIUS and next_distance >= _distance(previous, leader_position):
				return []
		previous = step
	if slot != leader_slot:
		heroes[slot]["follow_auto"] = false
	for step: Vector2i in path:
		var trail: Vector2i = heroes[slot]["position"]
		heroes[slot]["position"] = step
		if slot != leader_slot:
			continue
		for offset: int in range(1, heroes.size()):
			var follower: int = (slot + offset) % heroes.size()
			var old_position: Vector2i = heroes[follower]["position"]
			if heroes[follower]["follow_auto"]:
				var difference: Vector2i = trail - old_position
				if difference.x != 0:
					heroes[follower]["position"] = old_position + Vector2i(signi(difference.x), 0)
				elif difference.y != 0:
					heroes[follower]["position"] = old_position + Vector2i(0, signi(difference.y))
				trail = old_position
	_update_tether()
	return [{"type": NetProtocol.STATE_SNAPSHOT}]


func _distance(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)


func _update_tether() -> void:
	for slot: int in range(heroes.size()):
		if _distance(heroes[slot]["position"], heroes[leader_slot]["position"]) <= TETHER_RESCUE_RADIUS:
			_stranded_since.erase(slot)
		elif not _stranded_since.has(slot):
			_stranded_since[slot] = Time.get_ticks_msec()


func _leadership(slot: int, kind: String, command: Dictionary) -> Array[Dictionary]:
	if not combat.is_empty() or not callout.is_empty():
		return []
	if not _leader_offer.is_empty() and slot == int(_leader_offer["approver"]) and command.get("accept") is bool:
		var candidate: int = int(_leader_offer["candidate"])
		_leader_offer.clear()
		if command["accept"]:
			return [_change_leader(candidate)]
		return [{"type": kind, "accepted": false}]
	if kind == NetProtocol.REQUEST_PASS_LEADER and slot == leader_slot and command.get("target") is int:
		var target: int = command["target"]
		if target < 0 or target >= heroes.size() or target == slot:
			return []
		if heroes[target]["controller"] == "ai":
			return [_change_leader(target)]
		_leader_offer = {"candidate": target, "approver": target, "automatic": false}
	elif kind == NetProtocol.REQUEST_LEADER and slot != leader_slot:
		_leader_offer = {"candidate": slot, "approver": leader_slot, "automatic": true}
	else:
		return []
	_leader_offer["deadline"] = Time.get_ticks_msec() + LEADER_REQUEST_TIMEOUT_MS
	return [{"type": kind, "candidate": _leader_offer["candidate"], "approver": _leader_offer["approver"]}]


func _change_leader(slot: int) -> Dictionary:
	leader_slot = slot
	_stranded_since.clear()
	_update_tether()
	return {"type": NetProtocol.LEADER_CHANGED, "slot": slot}


func _interact(slot: int, command: Dictionary) -> Array[Dictionary]:
	if not callout.is_empty():
		return []
	match command.get("object"):
		"follow":
			if combat.is_empty() and slot != leader_slot:
				heroes[slot]["follow_auto"] = true
				return [{"type": NetProtocol.STATE_SNAPSHOT}]
		"training_combat":
			if slot == leader_slot and combat.is_empty():
				combat = {"round": 1, "turn_slot": leader_slot, "enemy_hp": 12, "actions": 0}
				return [_turn_event()]
		"training_callout", "training_isolated":
			if slot == leader_slot and combat.is_empty():
				return _start_callout(command["object"] == "training_isolated")
	return []


func _turn_event() -> Dictionary:
	return {"type": NetProtocol.TURN_STARTED, "slot": combat["turn_slot"], "round": combat["round"]}


func _act(slot: int, command: Dictionary) -> Array[Dictionary]:
	if combat.is_empty() or not callout.is_empty() or slot != int(combat["turn_slot"]):
		return []
	var action: Variant = command.get("action")
	if action != "attack" and action != "guard":
		return []
	if action == "attack":
		combat["enemy_hp"] = maxi(0, int(combat["enemy_hp"]) - 4)
	var events: Array[Dictionary] = [
		{"type": NetProtocol.ACTION_RESOLVED, "slot": slot, "action": action, "enemy_hp": combat["enemy_hp"]},
	]
	if int(combat["enemy_hp"]) == 0:
		combat.clear()
		events.append({"type": NetProtocol.COMBAT_ENDED, "won": true})
		return events
	combat["turn_slot"] = (slot + 1) % heroes.size()
	combat["actions"] = int(combat["actions"]) + 1
	if int(combat["actions"]) == heroes.size():
		combat["round"] = int(combat["round"]) + 1
		combat["actions"] = 0
		var victim: Dictionary = heroes[leader_slot]
		victim["hp"] = maxi(0, int(victim["hp"]) - 2)
		events.append({"type": NetProtocol.ACTION_RESOLVED, "slot": leader_slot, "action": "enemy_strike", "hp": victim["hp"]})
		if int(victim["hp"]) == 0:
			events.append(_defeat(leader_slot, "training_enemy"))
			return events
	events.append(_turn_event())
	return events


func _start_callout(isolated: bool) -> Array[Dictionary]:
	var target: int = (leader_slot + 1) % heroes.size()
	for offset: int in range(1, heroes.size()):
		var candidate: int = (leader_slot + offset) % heroes.size()
		if heroes[candidate]["controller"] == "human":
			target = candidate
			break
	callout = {
		"target": target, "isolated": isolated, "deadline": Time.get_ticks_msec() + CALLOUT_TIMEOUT_MS,
		"hover": -1, "advice": {}, "bonuses": {}, "restraints": {},
		"text": "A private test prompt." if isolated else "A traveller asks you to stay.",
		"options": ["Leave", "Listen", "Touch the live wire"],
	}
	return [
		{"type": NetProtocol.CALLOUT_STARTED, "target": target, "isolated": isolated},
		{"type": NetProtocol.CALLOUT_NODE},
	]


func _callout_view(viewer_slot: int, see_all: bool) -> Dictionary:
	if callout.is_empty():
		return {}
	var visible: Dictionary = {
		"target": callout["target"], "isolated": callout["isolated"],
		"remaining_ms": maxi(0, int(callout["deadline"]) - Time.get_ticks_msec()),
	}
	if see_all or not callout["isolated"] or viewer_slot == int(callout["target"]):
		visible["text"] = callout["text"]
		visible["options"] = callout["options"].duplicate()
		visible["hover"] = callout["hover"]
		visible["advice"] = callout["advice"].duplicate()
	return visible


func _callout_action(slot: int, kind: String, command: Dictionary) -> Array[Dictionary]:
	if callout.is_empty():
		return []
	var is_target: bool = slot == int(callout["target"])
	var option: int = command["option"] if command.get("option") is int else -1
	var valid_option: bool = option >= 0 and option < callout["options"].size()
	if is_target and valid_option:
		if kind == NetProtocol.CALLOUT_HOVER:
			callout["hover"] = option
			if callout["isolated"]:
				return [{"type": kind, "slot": slot, "option": option, "_private_slot": slot}]
			return [{"type": kind, "slot": slot, "option": option}]
		if kind == NetProtocol.CALLOUT_CHOOSE:
			return _choose(option)
	if is_target or callout["isolated"]:
		return []
	match kind:
		NetProtocol.CALLOUT_ADVICE:
			if valid_option:
				callout["advice"][slot] = option
				return [{"type": kind, "slot": slot, "option": option}]
		NetProtocol.CALLOUT_WHISPER_BONUS, NetProtocol.CALLOUT_RESTRAINT:
			var key: String = "bonuses" if kind == NetProtocol.CALLOUT_WHISPER_BONUS else "restraints"
			if not callout[key].has(slot):
				callout[key][slot] = _random.randi_range(1, 4)
				return [{"type": kind, "slot": slot}]
		NetProtocol.CALLOUT_INTERPOSE:
			if not _interpose_used.has(slot) and command.get("skill") in ["athletics", "intimidation", "persuasion"]:
				_interpose_used.append(slot)
				var die: int = _random.randi_range(1, 20)
				var events: Array[Dictionary] = [_dice(slot, die, 0, 12)]
				if die >= 12:
					_retarget_callout(slot)
					events.append({"type": NetProtocol.CALLOUT_NODE})
				else:
					callout.clear()
					events.append({"type": NetProtocol.CALLOUT_ENDED, "outcome": "interposition_failed"})
				return events
	return []


func _retarget_callout(slot: int) -> void:
	callout["target"] = slot
	callout["hover"] = -1
	callout["advice"].clear()
	callout["bonuses"].clear()
	callout["restraints"].clear()
	callout["deadline"] = Time.get_ticks_msec() + CALLOUT_TIMEOUT_MS


func _choose(option: int) -> Array[Dictionary]:
	var target: int = int(callout["target"])
	var die: int = _random.randi_range(1, 20)
	var bonus: int = 0
	for value: int in callout["bonuses"].values():
		bonus += value
	for value: int in callout["restraints"].values():
		bonus -= value
	var roll: Dictionary = _dice(target, die, bonus, 10)
	if callout["isolated"]:
		roll["_private_slot"] = target
	var events: Array[Dictionary] = [roll]
	callout.clear()
	if option == 2:
		events.append({"type": NetProtocol.CALLOUT_ENDED, "outcome": "injury"})
		events.append(_defeat(target, "training_hazard"))
	else:
		events.append({"type": NetProtocol.CALLOUT_ENDED, "outcome": "safe"})
	return events


func _dice(slot: int, die: int, bonus: int, difficulty: int) -> Dictionary:
	return {
		"type": NetProtocol.DICE_ROLLED, "slot": slot, "die": die,
		"bonus": bonus, "dc": difficulty, "success": die + bonus >= difficulty,
	}


func _defeat(slot: int, reason: String) -> Dictionary:
	heroes[slot]["hp"] = 0
	heroes[slot]["alive"] = false
	defeated = true
	combat.clear()
	callout.clear()
	return {"type": NetProtocol.PARTY_DEFEATED, "slot": slot, "reason": reason}
