class_name DemoBattleRules
extends Node
## Placeholder driver for the prototype only, to be replaced by the gameplay team's systems/combat.gd events.

signal finished(result: String)

const ACTIONS: Array[String] = ["Attaquer", "Se défendre", "Fuir"]

var battle: Battle
var autopilot := false

var _hero_names: Array[String] = []
var _hero_hp: Array[int] = []
var _hero_max_hp: Array[int] = []
var _monster_hp := 0
var _monster_max_hp := 0
var _rng := RandomNumberGenerator.new()
var _awaiting_action := false


func setup(battle_view: Battle, data: Dictionary, use_autopilot: bool) -> void:
	battle = battle_view
	autopilot = use_autopilot
	var monster: Dictionary = data.get("monster", {})
	_monster_hp = int(monster.get("hp", 0))
	_monster_max_hp = int(monster.get("max_hp", 0))
	_hero_names.clear()
	_hero_hp.clear()
	_hero_max_hp.clear()
	for hero_variant in data.get("heroes", []):
		var hero: Dictionary = hero_variant
		_hero_names.append(str(hero.get("name", "")))
		_hero_hp.append(int(hero.get("hp", 0)))
		_hero_max_hp.append(int(hero.get("max_hp", 0)))


func _ready() -> void:
	_rng.seed = 11
	_run()


func _run() -> void:
	battle.say("Une chose pâle se déplie devant vous.")
	await get_tree().create_timer(1.2).timeout
	while is_inside_tree():
		if not await _take_turn():
			return


func _take_turn() -> bool:
	var action := await _prompt()
	var defending := false
	match action:
		0:
			for i in _hero_hp.size():
				await battle.play_hero_attack(i)
				var damage := _rng.randi_range(6, 9)
				_monster_hp = maxi(_monster_hp - damage, 0)
				battle.set_monster_hp(_monster_hp)
				await battle.play_monster_hit(damage)
				if _monster_hp <= 0:
					await battle.play_victory()
					finished.emit("victory")
					return false
		1:
			defending = true
			battle.say("Le groupe serre les rangs.")
			await get_tree().create_timer(0.6).timeout
		2:
			if _rng.randf() < 0.6:
				await battle.play_flee()
				finished.emit("fled")
				return false
			battle.say("La chose vous coupe la retraite.")
			await get_tree().create_timer(0.6).timeout
		_:
			return false
	await _monster_turn(defending)
	for i in _hero_hp.size():
		if _hero_hp[i] <= 0:
			await battle.play_defeat(i)
			finished.emit("defeat")
			return false
	return true


func _prompt() -> int:
	if autopilot:
		_awaiting_action = true
		var timer := get_tree().create_timer(0.9)
		timer.timeout.connect(func() -> void:
			if _awaiting_action and is_inside_tree():
				battle.action_chosen.emit(0)
		)
	var action: int = await battle.prompt(ACTIONS)
	_awaiting_action = false
	return action


func _monster_turn(defending: bool) -> void:
	if _hero_hp.is_empty():
		return
	var target := _rng.randi() % _hero_hp.size()
	await battle.play_monster_attack(target)
	var damage := _rng.randi_range(5, 9)
	if defending:
		damage = int(damage / 2.0)
	_hero_hp[target] = maxi(_hero_hp[target] - damage, 0)
	battle.set_hero_hp(target, _hero_hp[target])
	await battle.play_hero_hit(target, damage)
