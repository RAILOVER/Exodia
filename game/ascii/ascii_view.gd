class_name AsciiView
extends Node
## Renders the 2D world placed under `World` as coloured ASCII glyphs.
##
## `World` draws the lit 2D scene at one texel per glyph cell. `Mask` shares the
## same World2D but only draws visibility layer 2, where AsciiView.tag() puts a
## flat-colour copy of each tagged sprite: that copy tells the shader which glyph
## ramp to use. Untagged items are environment. Culling is hierarchical, so plain
## Node2D containers under World are put on both layers automatically.
##
## Tile patterns: a node directly under World may expose `material_map`
## (Texture2D, one texel per tile, red = TileMaterial value) and `material_tile`
## (tile size in world pixels). The shader then draws each environment cell with
## the glyph pattern of its tile (paving, grass, bricks, wood) instead of the
## brightness ramp, anchored to the world so the pattern scrolls with the map.

enum TileMaterial { NONE, PAVING, GRASS, DIRT, BRICK_WALL, WALL_TOP, WOOD_DOOR }

enum GlyphClass { ENVIRONMENT, CHARACTER, MONSTER, LIGHT, CORRUPTION }

const MASK_SHADER := preload("res://ascii/ascii_mask.gdshader")
const DRAW_LAYER := 1
const MASK_LAYER := 2
const BOTH_LAYERS := 3
## Readability limits: glyphs never smaller than this, and at least this many
## columns so the battle panels fit. Both hold for any window >= MIN_WINDOW.
const MIN_CELL_PX := 10.0
const MIN_COLS := 100
const MIN_WINDOW := Vector2i(1024, 576)

## Number of cell rows on screen; columns follow the window aspect ratio.
@export_range(40, 240) var rows: int = 68:
	set(value):
		rows = clampi(value, 40, 240)
		_resize()

## Emitted when the glyph grid changes (window resize, cell size).
signal grid_changed(grid_size: Vector2i, cell_px: float)

## Glyph grid in cells and the size of one cell in screen pixels.
var grid_size := Vector2i.ZERO
var cell_px := 16.0

static var _mask_materials: Dictionary = {}

@onready var world: SubViewport = $World
@onready var mask: SubViewport = $Mask
@onready var screen: ColorRect = $Layer/Screen
@onready var material: ShaderMaterial = screen.material


func _ready() -> void:
	process_priority = 1000  # after the cameras moved
	mask.world_2d = world.world_2d
	world.canvas_cull_mask = DRAW_LAYER
	mask.canvas_cull_mask = MASK_LAYER
	material.set_shader_parameter("scene_tex", world.get_texture())
	material.set_shader_parameter("mask_tex", mask.get_texture())
	material.set_shader_parameter("fade", 1.0)
	material.set_shader_parameter("debug_view", 0)
	get_window().min_size = MIN_WINDOW
	get_window().size_changed.connect(_resize)
	get_tree().node_added.connect(_on_node_added)
	_resize()


func _on_node_added(node: Node) -> void:
	if node.get_class() == "Node2D" and world.is_ancestor_of(node):
		(node as Node2D).visibility_layer = BOTH_LAYERS


func _process(_delta: float) -> void:
	mask.canvas_transform = world.canvas_transform
	_update_material_map()


func _update_material_map() -> void:
	var source: Node = null
	for child in world.get_children():
		if child.get("material_map") is Texture2D:
			source = child
			break
	material.set_shader_parameter("use_materials", source != null)
	if source == null:
		return
	var to_world := world.canvas_transform.affine_inverse()
	material.set_shader_parameter("material_map", source.get("material_map"))
	material.set_shader_parameter("tile_px", float(source.get("material_tile")))
	material.set_shader_parameter("world_origin", to_world.origin)
	material.set_shader_parameter("world_per_cell", to_world.x.x)


## Gives `item` (Sprite2D, already parented) the glyph ramp of `glyph_class` by
## adding a mask copy as its next sibling, so it keeps the same y-sort slot.
## ENVIRONMENT copies are useful for scenery that must hide entities behind it;
## pass `is_tile` for wall tiles so they keep their tile pattern.
## The copy follows the item's transform, frame, z_index and alpha.
static func tag(item: Sprite2D, glyph_class: GlyphClass, is_tile := false) -> Sprite2D:
	var key := Vector2i(glyph_class, int(is_tile))
	if not _mask_materials.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = MASK_SHADER
		mat.set_shader_parameter("class_value", float(glyph_class) / 8.0)
		mat.set_shader_parameter("sprite_flag", 0.0 if is_tile else 1.0)
		_mask_materials[key] = mat
	item.visibility_layer = DRAW_LAYER
	var copy := Sprite2D.new()
	copy.name = "Mask"
	copy.visibility_layer = MASK_LAYER
	copy.material = _mask_materials[key]
	var parent := item.get_parent()
	parent.add_child(copy)
	parent.move_child(copy, item.get_index() + 1)
	var follow := RemoteTransform2D.new()
	follow.update_scale = true
	item.add_child(follow)
	follow.remote_path = follow.get_path_to(copy)
	item.set_meta("ascii_mask", copy)
	var sync := func() -> void:
		copy.texture = item.texture
		copy.hframes = item.hframes
		copy.vframes = item.vframes
		copy.frame = item.frame
		copy.centered = item.centered
		copy.offset = item.offset
		copy.flip_h = item.flip_h
		copy.region_enabled = item.region_enabled
		copy.region_rect = item.region_rect
		copy.z_index = item.z_index
		copy.visible = item.visible and item.modulate.a > 0.35
	sync.call()
	item.frame_changed.connect(sync)
	item.texture_changed.connect(sync)
	item.draw.connect(sync)
	return copy


func _resize() -> void:
	if not is_node_ready():
		return
	var window_size := Vector2(get_window().size)
	var max_rows := maxi(int(window_size.y / MIN_CELL_PX), 1)
	var min_rows := mini(ceili(MIN_COLS * window_size.y / window_size.x), max_rows)
	var shown_rows := clampi(rows, min_rows, max_rows)
	cell_px = window_size.y / float(shown_rows)
	var cols := int(ceil(window_size.x / cell_px))
	grid_size = Vector2i(cols, shown_rows)
	world.size = grid_size
	mask.size = world.size
	material.set_shader_parameter("grid", Vector2(grid_size))
	material.set_shader_parameter("cell_px", cell_px)
	screen.size = Vector2(cols * cell_px, window_size.y)
	grid_changed.emit(grid_size, cell_px)
