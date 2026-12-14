class_name AsciiView
extends Node
## Renders every 3D node placed under `World` as coloured ASCII glyphs.
##
## The 3D scene is drawn in a tiny SubViewport (one texel per fine cell), then
## `Screen` converts it to glyphs with ascii_post.gdshader. Use `AsciiView.tag()`
## to give a node its glyph class; untagged geometry is environment.

enum GlyphClass { ENVIRONMENT, CHARACTER, MONSTER, LIGHT, CORRUPTION }

const MASK_SHADER := preload("res://ascii/ascii_mask.gdshader")
const CLASS_ALPHA := [1.0, 0.8, 0.6, 0.4, 0.2]

## Number of fine cell rows on screen; columns follow the window aspect ratio.
@export_range(60, 270) var rows: int = 108:
	set(value):
		rows = clampi(value, 60, 270)
		_resize()
## Environment cells are this many fine cells wide (1 = same size everywhere).
@export_range(1, 4) var coarse_factor: int = 2:
	set(value):
		coarse_factor = clampi(value, 1, 4)
		_resize()
@export var ascii_enabled: bool = true:
	set(value):
		ascii_enabled = value
		if is_node_ready():
			_material.set_shader_parameter("bypass", 0.0 if value else 1.0)

static var _mask_materials: Dictionary = {}

@onready var world: SubViewport = $World
@onready var screen: ColorRect = $Layer/Screen
@onready var _material: ShaderMaterial = screen.material


func _ready() -> void:
	_material.set_shader_parameter("scene_tex", world.get_texture())
	get_window().size_changed.connect(_resize)
	_resize()


## Gives every mesh under `node` the glyph ramp and cell size of `glyph_class`.
static func tag(node: Node, glyph_class: GlyphClass) -> void:
	if not _mask_materials.has(glyph_class):
		var material := ShaderMaterial.new()
		material.shader = MASK_SHADER
		material.set_shader_parameter("class_alpha", CLASS_ALPHA[glyph_class])
		_mask_materials[glyph_class] = material
	if node is GeometryInstance3D:
		node.material_overlay = null if glyph_class == GlyphClass.ENVIRONMENT else _mask_materials[glyph_class]
	for child in node.get_children():
		tag(child, glyph_class)


func _resize() -> void:
	if not is_node_ready():
		return
	var window_size := Vector2(get_window().size)
	# Keep the fine grid a multiple of the coarse factor so cells never straddle.
	var grid_rows := rows - rows % coarse_factor
	var cell_px := window_size.y / float(grid_rows)
	var grid_cols := int(ceil(window_size.x / cell_px / coarse_factor)) * coarse_factor
	world.size = Vector2i(grid_cols, grid_rows)
	_material.set_shader_parameter("grid", Vector2(grid_cols, grid_rows))
	_material.set_shader_parameter("cell_px", cell_px)
	_material.set_shader_parameter("coarse_factor", float(coarse_factor))
	# The grid may be slightly wider than the window: scale the rect to match.
	screen.size = Vector2(grid_cols * cell_px, window_size.y)
