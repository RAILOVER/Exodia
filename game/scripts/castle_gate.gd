extends Node3D
## Builds the reference level (the castle gate and its first hall) from the
## free KayKit dungeon modules. Tiles are 4 m wide; walls are 4 m wide, 4 m high.

const KIT := "res://assets/models/kaykit_dungeon/%s.glb"
const TILE := 4.0
const TORCH_SCRIPT := preload("res://scripts/torch.gd")

var _cache: Dictionary = {}


func _ready() -> void:
	_build_floor()
	_build_walls()
	_build_props()


func _build_floor() -> void:
	# Outside the gate: dirt. Inside: paving.
	for ix in range(-3, 4):
		for iz in range(1, 5):
			var rocky := (ix * 7 + iz * 3) % 5 == 0
			_place("floor_dirt_large_rocky" if rocky else "floor_dirt_large", Vector3(ix * TILE, 0.0, iz * TILE))
	for ix in range(-2, 3):
		for iz in range(-4, 1):
			_place("floor_tile_large", Vector3(ix * TILE, 0.0, iz * TILE))
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	add_child(ground)


func _build_walls() -> void:
	var front_z := 2.0
	var back_z := -18.0
	var front := ["wall_pillar", "wall_archedwindow_gated", "wall_doorway", "wall_cracked", "wall_pillar"]
	var back := ["wall", "wall_arched", "wall_gated", "wall_arched", "wall"]
	for i in 5:
		var x := (i - 2) * TILE
		_place_wall(front[i], Vector3(x, 0.0, front_z), 0.0, front[i] != "wall_doorway")
		if front[i] == "wall_doorway":
			# Swing the door leaf open so it never hides the leader from the camera.
			var door := get_child(-1).find_child("wall_doorway_door", true, false) as Node3D
			if door:
				door.rotation_degrees.y = 105.0
		_place_wall(back[i], Vector3(x, 0.0, back_z), 0.0, true)
	var side := ["wall", "wall_cracked", "wall", "wall_broken", "wall"]
	for i in 5:
		var z := front_z - 2.0 - i * TILE
		_place_wall(side[i], Vector3(-10.0, 0.0, z), 90.0, true)
		_place_wall(side[(i + 2) % 5], Vector3(10.0, 0.0, z), -90.0, true)
	# The doorway keeps two solid jambs so the player has to walk through it.
	_add_box(Vector3(-1.5, 2.0, front_z), Vector3(1.0, 4.0, 1.0))
	_add_box(Vector3(1.5, 2.0, front_z), Vector3(1.0, 4.0, 1.0))


func _build_props() -> void:
	for x in [-4.0, 4.0]:
		for z in [-4.0, -12.0]:
			_place("pillar", Vector3(x, 0.0, z))
			_add_box(Vector3(x, 2.0, z), Vector3(1.5, 4.0, 1.5))
	# Torches: both sides of the gate, then deeper in the hall.
	_place_torch(Vector3(-2.6, 2.3, 2.5), 0.0, true)
	_place_torch(Vector3(2.6, 2.3, 2.5), 0.0, false)
	_place_torch(Vector3(-9.5, 2.3, -8.0), 90.0, true)
	_place_torch(Vector3(9.5, 2.3, -8.0), -90.0, false)
	_place("banner_red", Vector3(-4.0, 0.0, -18.0))
	_place("banner_patternA_red", Vector3(4.0, 0.0, -18.0))
	_place("banner_red", Vector3(-8.0, 0.0, 2.0))
	_place("banner_red", Vector3(8.0, 0.0, 2.0))
	_place("barrel_large", Vector3(-7.5, 0.0, 4.2))
	_place("barrel_small_stack", Vector3(7.2, 0.0, 4.0), 20.0)
	_place("rubble_large", Vector3(6.0, 0.0, -15.0), 25.0)
	_place("chest", Vector3(-7.5, 0.0, -15.5), 30.0)
	_place("column", Vector3(-6.0, 0.0, 9.0))
	_place("column", Vector3(6.0, 0.0, 11.0))


func _place(model: String, at: Vector3, yaw_degrees: float = 0.0) -> Node3D:
	if not _cache.has(model):
		_cache[model] = load(KIT % model)
	var node: Node3D = _cache[model].instantiate()
	node.position = at
	node.rotation_degrees.y = yaw_degrees
	add_child(node)
	return node


func _place_wall(model: String, at: Vector3, yaw_degrees: float, solid: bool) -> void:
	_place(model, at, yaw_degrees)
	if solid:
		_add_box(at + Vector3(0.0, 2.0, 0.0), Vector3(4.0, 4.0, 1.0), yaw_degrees)


func _place_torch(at: Vector3, yaw_degrees: float, casts_shadow: bool) -> void:
	var torch := _place("torch_mounted", at, yaw_degrees)
	torch.set_script(TORCH_SCRIPT)
	# The script is attached after the node entered the tree: enable _process by hand.
	torch.set_process(true)
	torch.casts_shadow = casts_shadow
	torch.build()


func _add_box(at: Vector3, size: Vector3, yaw_degrees: float = 0.0) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = at
	body.rotation_degrees.y = yaw_degrees
	add_child(body)
