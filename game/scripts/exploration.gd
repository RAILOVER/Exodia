class_name Exploration
extends Node2D
## Top-down RPG exploration: the castle gates, a party of three in a file,
## grid movement with collisions, torches, 2D lights and one monster.

signal encounter(monster: Node2D)

const TILE := SpriteBank.TILE
const STEP_TIME := 0.24
const RUN_STEP_TIME := 0.15
const VISIBLE_TILES_Y := 5.5
const WALL_TOP_LIGHT_MASK := 2

## Map legend: '#' wall, '.' castle floor (flagstones), ',' grass, ':' dirt,
## 'b' blood on the flagstones, 'G' open gate, 'T' wall with a torch,
## 'C' column, 'P' party start, 'M' monster start.
const MAP := [
	"##########################",
	"##########################",
	"###T#####T######T#####T###",
	"##......b.....b.....b...##",
	"##.C....bb...........C..##",
	"##........b...M.........##",
	"##.C.......b..b......C..##",
	"##.......b........b.....##",
	"##.C.....b...........C..##",
	"##.....b.......b........##",
	"##.C.................C..##",
	"##..........b...........##",
	"######T###.GGG.###T#######",
	"##########.....###########",
	"##########.....###########",
	",,,,,:,,,,::::,,,,,:,,,,,,",
	",,,,::,,,,,::::,,,,,:,,,,,",
	",,,,,,,,,,,::::,,,,,,,,,,,",
	",,:,,,,,,,,:::,,,,,,,,:,,,",
	",,,,,,,,,,,:::P,,,,,,,,,,,",
	",,,,,,,,,,,::::,,,,,,,,,,,",
	",,,,,,,,,,,,:::,,,,,,,,,,,",
]

var blocked := {}
## Read by AsciiView: one texel per tile, red = AsciiView.TileMaterial.
var material_map: ImageTexture
var material_tile := TILE
var party: Array[PartyMember] = []
var monster: Monster
var leader_torch: PointLight2D
var camera: Camera2D
var input_locked := false
## Directions requested by the demo autopilot instead of the keyboard.
var autopilot_dir := Vector2i.ZERO

var _trail: Array[Vector2i] = []
var _move_left := 0.0
var _rng := RandomNumberGenerator.new()
var _torch_lights: Array[PointLight2D] = []
var _entities: Node2D
var _clock := 0.0


func _ready() -> void:
	_rng.seed = 7
	var modulate_node := CanvasModulate.new()
	modulate_node.color = Color(0.2, 0.2, 0.25)
	add_child(modulate_node)
	var floor_layer := Node2D.new()
	floor_layer.name = "Floor"
	add_child(floor_layer)
	var walls := Node2D.new()
	walls.name = "Walls"
	add_child(walls)
	_entities = Node2D.new()
	_entities.name = "Entities"
	_entities.y_sort_enabled = true
	add_child(_entities)
	_build_map(floor_layer, walls)
	_add_fog()

	camera = Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 6.0
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = MAP[0].length() * TILE
	camera.limit_bottom = MAP.size() * TILE
	party[0].add_child(camera)
	camera.make_current()


func _process(delta: float) -> void:
	var zoom := float(get_viewport().size.y) / (VISIBLE_TILES_Y * TILE)
	camera.zoom = Vector2(zoom, zoom)
	_flicker(delta)
	if input_locked:
		return
	_move_left -= delta
	if _move_left > 0.0:
		return
	var dir := autopilot_dir if autopilot_dir != Vector2i.ZERO else _read_input()
	if dir == Vector2i.ZERO:
		for member in party:
			member.idle()
		return
	var leader := party[0]
	leader.face(dir)
	var target := leader.cell + dir
	if monster and target == monster.cell:
		encounter.emit(monster)
		return
	if not _walkable(target):
		leader.idle()
		return
	var step := RUN_STEP_TIME if Input.is_action_pressed("run") else STEP_TIME
	_move_left = step
	_trail.push_front(leader.cell)
	_trail.resize(party.size() - 1)
	leader.walk_to(target, step)
	for i in range(1, party.size()):
		party[i].walk_to(_trail[i - 1], step)


func _read_input() -> Vector2i:
	if Input.is_action_pressed("move_up"):
		return Vector2i.UP
	if Input.is_action_pressed("move_down"):
		return Vector2i.DOWN
	if Input.is_action_pressed("move_left"):
		return Vector2i.LEFT
	if Input.is_action_pressed("move_right"):
		return Vector2i.RIGHT
	return Vector2i.ZERO


func is_free(cell: Vector2i) -> bool:
	if not _walkable(cell):
		return false
	for member in party:
		if member.cell == cell:
			return false
	return true


func _walkable(cell: Vector2i) -> bool:
	if cell.y < 0 or cell.y >= MAP.size() or cell.x < 0 or cell.x >= MAP[cell.y].length():
		return false
	return not blocked.has(cell)


func remove_monster() -> void:
	if monster:
		blocked.erase(monster.cell)
		monster.queue_free()
		monster = null


func _build_map(floor_layer: Node2D, walls: Node2D) -> void:
	var flagstones := SpriteBank.variants("rect_gray").filter(func(s: String) -> bool: return s.ends_with("_old"))
	var blood := SpriteBank.variants("cobble_blood")
	var grass := SpriteBank.variants("grass_")
	var dirt := SpriteBank.variants("grey_dirt")
	var wall_faces := ["catacombs_0", "catacombs_1", "catacombs_8", "catacombs_9", "catacombs_10", "catacombs_11"]
	var wall_tops := SpriteBank.variants("stone_dark")
	var start := Vector2i.ZERO
	var monster_start := Vector2i.ZERO
	var materials := Image.create(MAP[0].length(), MAP.size(), false, Image.FORMAT_R8)
	for y in MAP.size():
		var line: String = MAP[y]
		for x in line.length():
			var cell := Vector2i(x, y)
			var ch := line[x]
			var pos := Vector2(cell * TILE)
			materials.set_pixelv(cell, Color(_material_of(cell) / 255.0, 0, 0))
			match ch:
				"#", "T":
					var face := _is_face(cell)
					var sprite := _tile_sprite(walls, pos, _pick(wall_faces) if face else _pick(wall_tops))
					blocked[cell] = true
					if face:
						_add_wall_shadow(floor_layer, pos + Vector2(0, TILE))
					else:
						sprite.modulate = Color(0.3, 0.3, 0.33)
						# Lit by nearby lights but not shadowed by its own occluder.
						sprite.light_mask = WALL_TOP_LIGHT_MASK
						_add_occluder(walls, pos)
					# Mask copy: entities walking behind a wall stay hidden.
					AsciiView.tag(sprite, AsciiView.GlyphClass.ENVIRONMENT, true)
					if ch == "T":
						_add_torch(pos)
				",":
					_tile_sprite(floor_layer, pos, _pick(grass)).modulate = Color(0.55, 0.55, 0.55)
				":":
					_tile_sprite(floor_layer, pos, _pick(dirt))
				"G":
					_tile_sprite(floor_layer, pos, _pick(flagstones))
					var part: String = ["gate_open_left", "gate_open_middle", "gate_open_right"][x - line.find("G")]
					_tile_sprite(walls, pos, part)
				_:
					var slab := _tile_sprite(floor_layer, pos, _pick(blood) if ch == "b" else _pick(flagstones))
					# Floors stay darker than the figures: silhouettes first.
					slab.modulate = Color(0.5, 0.5, 0.55)
			if ch == "C":
				_add_column(cell)
			elif ch == "P":
				start = cell
			elif ch == "M":
				monster_start = cell
	material_map = ImageTexture.create_from_image(materials)
	_spawn_party(start)
	monster = Monster.new()
	monster.setup_monster(self, monster_start)
	_entities.add_child(monster)
	blocked[monster_start] = true


func _material_of(cell: Vector2i) -> int:
	var line: String = MAP[cell.y]
	match line[cell.x]:
		"#", "T":
			return AsciiView.TileMaterial.BRICK_WALL if _is_face(cell) else AsciiView.TileMaterial.WALL_TOP
		",":
			return AsciiView.TileMaterial.GRASS
		":":
			return AsciiView.TileMaterial.DIRT
		"G":
			var middle := cell.x - line.find("G") == 1
			return AsciiView.TileMaterial.PAVING if middle else AsciiView.TileMaterial.WOOD_DOOR
	return AsciiView.TileMaterial.PAVING


func _is_face(cell: Vector2i) -> bool:
	if cell.y + 1 >= MAP.size():
		return true
	return not (MAP[cell.y + 1][cell.x] in ["#", "T"])


func _pick(options: Array) -> String:
	return options[_rng.randi() % options.size()]


func _tile_sprite(parent: Node2D, pos: Vector2, stem: String) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = SpriteBank.tile(stem)
	sprite.centered = false
	sprite.position = pos
	parent.add_child(sprite)
	return sprite


func _add_wall_shadow(parent: Node2D, pos: Vector2) -> void:
	var shadow := Polygon2D.new()
	shadow.polygon = PackedVector2Array([Vector2(0, 0), Vector2(TILE, 0), Vector2(TILE, 12), Vector2(0, 12)])
	shadow.vertex_colors = PackedColorArray([Color(0, 0, 0, 0.75), Color(0, 0, 0, 0.75), Color(0, 0, 0, 0), Color(0, 0, 0, 0)])
	shadow.position = pos
	shadow.z_index = 1
	parent.add_child(shadow)


func _add_occluder(parent: Node2D, pos: Vector2) -> void:
	var occluder := LightOccluder2D.new()
	var polygon := OccluderPolygon2D.new()
	polygon.polygon = PackedVector2Array([Vector2(0, 0), Vector2(TILE, 0), Vector2(TILE, TILE), Vector2(0, TILE)])
	occluder.occluder = polygon
	occluder.position = pos
	parent.add_child(occluder)


func _add_torch(wall_pos: Vector2) -> void:
	var flame := Sprite2D.new()
	flame.texture = SpriteBank.tile("torch_0")
	flame.centered = false
	flame.position = wall_pos
	flame.z_index = 2
	flame.set_meta("frame_time", _rng.randf())
	add_child(flame)
	AsciiView.tag(flame, AsciiView.GlyphClass.LIGHT)
	var light := PointLight2D.new()
	light.texture = SpriteBank.radial(256, Color.WHITE, Color(1, 1, 1, 0))
	light.texture_scale = 2.6
	light.color = Color(1.0, 0.62, 0.3)
	light.energy = 2.0
	light.height = 40.0
	light.range_item_cull_mask = 1 | WALL_TOP_LIGHT_MASK
	light.shadow_enabled = true
	light.shadow_filter = Light2D.SHADOW_FILTER_PCF5
	light.position = wall_pos + Vector2(TILE * 0.5, TILE + 6)
	light.set_meta("flame", flame)
	add_child(light)
	_torch_lights.append(light)


func _add_column(cell: Vector2i) -> void:
	var column := Sprite2D.new()
	column.texture = SpriteBank.tile(["crumbled_column", "crumbled_column_1", "crumbled_column_3", "crumbled_column_5"][_rng.randi() % 4])
	column.offset = Vector2(0, -10)
	column.scale = Vector2(1.0, 1.35)
	column.position = Vector2(cell * TILE) + Vector2(TILE * 0.5, TILE * 0.5)
	_entities.add_child(column)
	AsciiView.tag(column, AsciiView.GlyphClass.ENVIRONMENT)
	PartyMember.add_blob_shadow(column, 22.0)
	blocked[cell] = true


func _spawn_party(start: Vector2i) -> void:
	var sheets := ["leader_map", "companion_a_map", "companion_b_map"]
	for i in sheets.size():
		var member := PartyMember.new()
		member.setup(sheets[i], start + Vector2i(0, i))
		_entities.add_child(member)
		party.append(member)
	leader_torch = PointLight2D.new()
	leader_torch.texture = SpriteBank.radial(256, Color.WHITE, Color(1, 1, 1, 0))
	leader_torch.texture_scale = 1.9
	leader_torch.color = Color(1.0, 0.7, 0.42)
	leader_torch.energy = 1.6
	leader_torch.height = 48.0
	leader_torch.range_item_cull_mask = 1 | WALL_TOP_LIGHT_MASK
	leader_torch.shadow_enabled = true
	leader_torch.position = Vector2(8, -20)
	party[0].add_child(leader_torch)
	_trail.clear()
	for i in range(1, party.size()):
		_trail.append(party[i].cell)


func _add_fog() -> void:
	# Foreground layer drifting faster than the map: depth by parallax.
	var parallax := Parallax2D.new()
	parallax.scroll_scale = Vector2(1.25, 1.25)
	parallax.repeat_size = Vector2(512, 512)
	parallax.repeat_times = 3
	parallax.autoscroll = Vector2(6, 2)
	parallax.z_index = 10
	var noise := FastNoiseLite.new()
	noise.frequency = 0.012
	noise.fractal_octaves = 3
	var texture := NoiseTexture2D.new()
	texture.width = 512
	texture.height = 512
	texture.seamless = true
	texture.noise = noise
	var fog := Sprite2D.new()
	fog.texture = texture
	fog.centered = false
	fog.modulate = Color(0.55, 0.6, 0.7, 0.14)
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	fog.material = additive
	parallax.add_child(fog)
	add_child(parallax)


func _flicker(delta: float) -> void:
	_clock += delta
	var t := _clock
	for light in _torch_lights:
		var flame: Sprite2D = light.get_meta("flame")
		var phase: float = flame.get_meta("frame_time")
		light.energy = 1.9 + 0.3 * sin(t * 9.0 + phase * 20.0) + 0.12 * sin(t * 23.0 + phase * 7.0)
		flame.texture = SpriteBank.tile("torch_%d" % (int(t * 8.0 + phase * 5.0) % 5))
	if leader_torch:
		leader_torch.energy = 1.55 + 0.15 * sin(t * 11.0) + 0.06 * sin(t * 29.0)
