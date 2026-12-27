extends RefCounted

const TORCH_TICKS := 15
const LANTERN_TICKS := 30
const PENUMBRA := 2
const HIDDEN := 0
const ADJACENT := 1
const DIM := 2
const LIT := 3

static func level_at(visibility: Dictionary, tile: Array) -> int:
	var rows: Array = visibility.get("cells", [])
	var x := int(tile[0])
	var y := int(tile[1])
	if y < 0 or y >= rows.size() or x < 0 or x >= rows[y].length():
		return HIDDEN
	return int(rows[y][x])

static func holds_light(hero: Dictionary) -> bool:
	return hero.get("torch_lit", false) or int(hero.get("lantern_ticks", 0)) > 0

static func calculate(state: Dictionary, room: Dictionary, whispers: Array) -> Dictionary:
	var average := 0.0
	for hero: Dictionary in state.party:
		var maximum: float = 100.0 if hero.get("shop_implanted", false) else maxf(1, float(hero.humanism_max))
		average += 100.0 * float(hero.humanism) / maximum
	average /= state.party.size()
	var penalty := 2 if average < 25.0 else 1 if average < 50.0 else 0
	var leader: Array = state.positions[state.leader]
	var sources: Array[Dictionary] = []
	for light: Dictionary in room.lights:
		if state.room_lights.get(light.id, light.get("lit", false)):
			var tile: Array = light.get("position", [light.get("x"), light.get("y")])
			sources.append(_source(light.id, "fixed", tile, light.radius, penalty))
	var portable: Array[Dictionary] = []
	for hero: Dictionary in state.party:
		var position: Array = state.positions[hero.slot]
		var torch := int(hero.get("torch_steps", 0))
		var lantern := int(hero.get("lantern_ticks", 0))
		var torch_lit: bool = hero.get("torch_lit", false)
		portable.append({"torch_ticks": torch, "torch_lit": torch_lit, "lantern_ticks": lantern})
		if hero.hp <= 0:
			continue
		if torch_lit and torch > 0:
			sources.append(_source("torch_%d" % hero.slot, "torch", position, 4, penalty, torch))
		if lantern > 0:
			sources.append(_source("lantern_%d" % hero.slot, "lantern", position, 5, penalty, lantern))
	var dropped: Array = state.ground_lanterns.get(state.map, [])
	for lantern: Dictionary in dropped:
		if lantern.ticks > 0:
			sources.append(_source(lantern.id, "lantern", lantern.position, 5, penalty, lantern.ticks))
	var rows: Array[String] = []
	var optical_sight: bool = int(state.party[state.leader].get("implant_sight_until", 0)) > int(state.clock)
	for y in int(room.size[1]):
		var row := ""
		for x in int(room.size[0]):
			var level := ADJACENT if _distance(x, y, leader) <= 1 else HIDDEN
			for source: Dictionary in sources:
				var distance := _distance(x, y, source.position)
				if distance <= source.radius:
					level = LIT
					break
				if distance <= source.radius + PENUMBRA:
					level = DIM
			if optical_sight and _distance(x, y, leader) <= 5:
				level = maxi(level, DIM)
			row += str(level)
		rows.append(row)
	var cadence := 3 if penalty == 2 else 6
	var tick: int = state.clock
	var whisper := ""
	if penalty > 0 and tick >= cadence and tick % cadence < 2 and not whispers.is_empty():
		whisper = whispers[(floori(float(tick) / cadence) - 1) % whispers.size()]
	return {"cells": rows, "sources": sources, "portable": portable, "ground_lanterns": dropped,
		"tick": tick, "humanism": average, "radius_penalty": penalty, "density": room.fog_density,
		"whisper": whisper, "dark": int(rows[leader[1]][leader[0]]) < DIM}

static func _source(id: String, kind: String, tile: Array, radius: int, penalty: int, ticks: int = -1) -> Dictionary:
	return {"id": id, "kind": kind, "position": tile, "radius": maxi(1, radius - penalty),
		"penumbra": PENUMBRA, "ticks": ticks}

static func _distance(x: int, y: int, target: Array) -> int:
	return absi(x - int(target[0])) + absi(y - int(target[1]))
