class_name ZoneTestBase
extends SceneTree

const Session = preload("res://systems/session.gd")
const STEPS := {"north": Vector2i(0, -1), "south": Vector2i(0, 1), "west": Vector2i(-1, 0), "east": Vector2i(1, 0)}

var session: Session
var _checks := 0
var _failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	run_zone()
	print("%d assertions, %d failures — %s" % [_checks, _failures, get_script().resource_path.get_file()])
	quit(int(_failures > 0))

func run_zone() -> void:
	expect(false, "Missing zone test")

func expect(ok: bool, label: String) -> bool:
	_checks += 1
	if not ok:
		_failures += 1
		printerr("FAIL: " + label)
	return ok

func spawn_solo(seed_value: int = 39) -> bool:
	session = Session.new(true, seed_value)
	session._save_path = ""
	var presets: Array = session.catalog().characters.presets
	for slot in range(3):
		var sheet: Dictionary = presets[slot].duplicate(true)
		sheet.bond = (slot + 1) % 3
		if not command("create", {"sheet": sheet}, slot):
			return false
	soften(session)
	return command("start", {}, 0)

## Les tests de parcours vérifient les règles, pas la difficulté (systems/balance.gd la mesure).
static func soften(target: RefCounted) -> void:
	for def: Dictionary in target._data.enemies.values():
		def.actions = 1
		for attack: Dictionary in def.attacks:
			attack.bonus = 0

func state() -> Dictionary:
	return session.snapshot()

func dispatch(kind: String, fields: Dictionary = {}, actor: int = -1) -> bool:
	var current := state()
	var payload := fields.duplicate(true)
	payload.merge({"type": kind, "actor": current.leader if actor < 0 else actor, "revision": current.revision})
	return session.dispatch(payload)

func command(kind: String, fields: Dictionary = {}, actor: int = -1) -> bool:
	return expect(dispatch(kind, fields, actor), "%s %s in %s" % [kind, fields, state().get("map", "")])

func walk(direction: String, count: int = 1) -> bool:
	for _step in range(count):
		if not command("move", {"option": direction}):
			return false
	return true

func interact(id: String) -> bool:
	return command("interact", {"option": id})

func fight(option: String, target: String = "") -> bool:
	var context: Dictionary = state().context
	return command("combat", {"option": option, "target": target}, context.order[context.index])

func expect_room(zone: String, room: String) -> bool:
	var current := state()
	return expect(current.get("zone") == zone and current.get("map") == room,
		"expected %s/%s, got %s/%s" % [zone, room, current.get("zone"), current.get("map")])

func leader_tile() -> Vector2i:
	var current := state()
	var tile: Array = current.positions[current.leader]
	return Vector2i(int(tile[0]), int(tile[1]))

func approach(id: String) -> bool:
	var room: Dictionary = session.catalog().rooms[state().map]
	var target: Dictionary
	for row: Dictionary in room.interactions:
		if row.id == id: target = row
	var goal := Vector2i(int(target.x), int(target.y))
	var queue: Array = [[leader_tile(), []]]
	var seen := {leader_tile(): true}
	while not queue.is_empty():
		var entry: Array = queue.pop_front()
		var tile: Vector2i = entry[0]
		var distance: int = absi(tile.x - goal.x) + absi(tile.y - goal.y)
		if distance <= int(target.get("range", 1)):
			for direction: String in entry[1]:
				if state().mode != "map": break
				if not walk(direction): return false
			return true
		for direction: String in STEPS:
			var next: Vector2i = tile + STEPS[direction]
			if seen.has(next) or room.tiles[next.y][next.x] in ["#", "="]: continue
			seen[next] = true
			queue.append([next, entry[1] + [direction]])
	return expect(false, "no path to " + id)

func use(id: String) -> bool:
	return approach(id) and interact(id)

func say(option: String) -> bool:
	return command("choose", {"option": option}, int(state().context.actor))
