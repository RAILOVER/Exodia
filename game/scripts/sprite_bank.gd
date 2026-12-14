class_name SpriteBank
extends RefCounted
## Loads the 2D assets once and prepares them for the ASCII renderer:
## mipmapped textures (the world is drawn at one texel per glyph cell, so every
## sprite is minified) paired with their normal maps in a CanvasTexture.

const TILE := 32
const TILE_ATLAS := "res://assets/tiles/dcss_atlas.png"
const TILE_NORMALS := "res://assets/tiles/dcss_atlas_n.png"
const TILE_INDEX := "res://assets/tiles/dcss_atlas.json"
const SPRITES := "res://assets/sprites/"

static var _tiles: Dictionary = {}
static var _index: Dictionary = {}
static var _atlas: Image
static var _atlas_n: Image
static var _cache: Dictionary = {}


## One DCSS tile (file stem, e.g. "rect_gray_2") with its normal map.
static func tile(stem: String) -> CanvasTexture:
	if _tiles.has(stem):
		return _tiles[stem]
	if _atlas == null:
		_load_index()
		_atlas = load(TILE_ATLAS).get_image()
		_atlas_n = load(TILE_NORMALS).get_image()
		_atlas.decompress()
		_atlas_n.decompress()
	assert(_index.has(stem), "unknown tile " + stem)
	var cell: Array = _index[stem]
	var rect := Rect2i(int(cell[0]) * TILE, int(cell[1]) * TILE, TILE, TILE)
	var texture := _canvas_texture(_atlas.get_region(rect), _atlas_n.get_region(rect))
	_tiles[stem] = texture
	return texture


## Tiles whose stem starts with `prefix`, sorted (variants of one material).
static func variants(prefix: String) -> Array[String]:
	_load_index()
	var out: Array[String] = []
	for key: String in _index:
		if key.begins_with(prefix):
			out.append(key)
	out.sort()
	return out


## A baked sprite sheet from assets/sprites/ (name without extension).
static func sheet(sheet_name: String) -> CanvasTexture:
	if _cache.has(sheet_name):
		return _cache[sheet_name]
	var color: Image = load(SPRITES + sheet_name + ".png").get_image()
	var normal: Image = load(SPRITES + sheet_name + "_n.png").get_image()
	var texture := _canvas_texture(color, normal)
	_cache[sheet_name] = texture
	return texture


## Radial gradient used for 2D lights and soft blob shadows.
static func radial(size: int, inner: Color, outer: Color, falloff := 1.0) -> GradientTexture2D:
	var key := "radial_%d_%s_%s_%f" % [size, inner, outer, falloff]
	if _cache.has(key):
		return _cache[key]
	var gradient := Gradient.new()
	gradient.set_color(0, inner)
	gradient.set_color(1, outer)
	gradient.add_point(clampf(0.5 * falloff, 0.05, 0.95), inner.lerp(outer, 0.75))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = size
	texture.height = size
	_cache[key] = texture
	return texture


static func _load_index() -> void:
	if _index.is_empty():
		_index = JSON.parse_string(FileAccess.get_file_as_string(TILE_INDEX))


static func _canvas_texture(color: Image, normal: Image) -> CanvasTexture:
	color.decompress()
	normal.decompress()
	color.generate_mipmaps()
	normal.generate_mipmaps()
	var texture := CanvasTexture.new()
	texture.diffuse_texture = ImageTexture.create_from_image(color)
	texture.normal_texture = ImageTexture.create_from_image(normal)
	return texture
