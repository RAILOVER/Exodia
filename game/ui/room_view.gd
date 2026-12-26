extends Control

const Art = preload("res://ui/zone_art.gd")
const Mist = preload("res://systems/mist.gd")
const Catalog = preload("res://systems/zone_catalog.gd")
const FONT = preload("res://assets/fonts/JetBrainsMono-Bold.ttf")
const GLYPHS := ".,:;~"
const HERO_ART := "res://assets/baked/explore/hero_%d.png"

var _state: Dictionary
var _room: Dictionary
var _room_id := ""
var _background: Texture2D
var _foreground: Texture2D
var _heroes: Array[Texture2D] = []
var _actors: Array[Dictionary] = []
var _camera := Vector2.ZERO
var _cell := 1.0
var _fade := 0.0
var _time := 0.0

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_NEAREST
	for slot in range(3):
		var path := HERO_ART % slot
		_heroes.append(load(path) as Texture2D if ResourceLoader.exists(path, "Texture2D") else null)

func show_room(state: Dictionary, room: Dictionary) -> void:
	_state = state
	_room = room
	_actors.clear()
	var mist: Dictionary = _state.get("mist", {})
	for event: Dictionary in _room.interactions:
		if not event.has("glyph") or event.glyph == "." or not Catalog.available(event, state.flags, false):
			continue
		var tile: Array = [event.x, event.y]
		var level := Mist.level_at(mist, tile)
		var enemy := event.has("enemy")
		if level == Mist.HIDDEN or (enemy and level < Mist.DIM):
			continue
		var texture: Texture2D
		if enemy:
			texture = Art.enemy(event.enemy)
			if texture.resource_path.is_empty():
				texture = null
		_actors.append({"tile": tile, "glyph": event.glyph, "texture": texture, "enemy": enemy})
	_update_cell_size()
	if _room_id != state.map:
		_background = Art.room(room.zone, state.map)
		_foreground = Art.foreground(room.zone, state.map)
		_camera = _target_camera()
		_fade = 1.0 if not _room_id.is_empty() else 0.0
		_room_id = state.map
	queue_redraw()

func _update_cell_size() -> void:
	_cell = maxf(1.0, size.y / 13.0)

func _process(delta: float) -> void:
	if _room.is_empty() or not is_visible_in_tree():
		return
	_update_cell_size()
	_camera = _camera.lerp(_target_camera(), 1.0 - exp(-10.0 * delta)).clamp(Vector2.ZERO, _camera_max())
	_fade = move_toward(_fade, 0.0, delta * 2.7)
	_time += delta
	queue_redraw()

func _bounds() -> Vector2:
	return Vector2(_room.size[0], _room.size[1])

func _camera_max() -> Vector2:
	return (_bounds() - size / _cell).max(Vector2.ZERO)

func _target_camera() -> Vector2:
	var leader: Array = _state.positions[_state.leader]
	return (Vector2(leader[0], leader[1]) + Vector2(0.5, 0.5) - size / _cell * 0.5).clamp(Vector2.ZERO, _camera_max())

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#0c0a0d"))
	if _room.is_empty() or _background == null:
		return
	var bounds := _bounds()
	var origin := ((size - bounds * _cell).max(Vector2.ZERO) * 0.5 - _camera * _cell).round()
	var first := (Vector2.ZERO - origin) / _cell
	var last := (size - origin) / _cell
	var world := Rect2(origin, bounds * _cell)
	draw_texture_rect(_background, world, false)
	if _background.resource_path.is_empty():
		for y in range(maxi(0, floori(first.y)), mini(int(bounds.y), ceili(last.y))):
			for x in range(maxi(0, floori(first.x)), mini(int(bounds.x), ceili(last.x))):
				var tile: String = _room.tiles[y][x]
				var rect := Rect2(origin + Vector2(x, y) * _cell, Vector2.ONE * _cell)
				var shade := Color("#241f24") if tile == "#" else Color("#0b090e") if tile == "=" else Color("#373034")
				draw_rect(rect.grow(-1), shade)
				_mark(rect.get_center(), "#" if tile == "#" else "." if tile == "." else tile, Color("#6a5f64"), 0.28)
	for marker: Dictionary in _actors:
		var center := origin + (Vector2(marker.tile[0], marker.tile[1]) + Vector2.ONE * 0.5) * _cell
		if marker.texture != null:
			_sprite(marker.texture, center, 0.82)
		else:
			_mark(center, marker.glyph, Color("#c95c54") if marker.enemy else Color("#c7ac86"), 0.36)
	for offset in range(3):
		var slot: int = (_state.leader + 2 - offset) % 3
		var tile: Array = _state.positions[slot]
		var center := origin + (Vector2(tile[0], tile[1]) + Vector2.ONE * 0.5) * _cell
		var stacked := 0
		for other in range(3):
			if other != slot and _state.positions[other] == tile:
				stacked += 1
		if stacked > 0:
			center.x += (slot - 1) * _cell * 0.31
		if slot == _state.leader:
			draw_line(center + Vector2(-0.19, 0.38) * _cell, center + Vector2(0.19, 0.38) * _cell, Color("#d1af7c"), 2)
		if _heroes[slot] != null:
			_sprite(_heroes[slot], center, 0.85 if stacked == 0 else 0.67)
		else:
			_mark(center, str(slot + 1), Color("#e2d4b4"), 0.48)
	if _foreground != null:
		draw_texture_rect(_foreground, world, false)
	_draw_mist(origin, first, last, bounds)
	if _fade > 0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.015, 0.025, _fade))

func _sprite(texture: Texture2D, center: Vector2, fraction: float) -> void:
	var target := texture.get_size() * (_cell * fraction / maxf(texture.get_width(), texture.get_height()))
	draw_texture_rect(texture, Rect2((center - target * 0.5).round(), target.round()), false, Color(1.45, 1.45, 1.45))

func _mark(center: Vector2, glyph: String, color: Color, fraction: float) -> void:
	var font_size := maxi(8, roundi(_cell * fraction))
	var width := FONT.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var point := (center + Vector2(-width * 0.5, font_size * 0.32)).round()
	draw_string(FONT, point + Vector2(1, 2), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("#120d13"))
	draw_string(FONT, point, glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

func _draw_mist(origin: Vector2, first: Vector2, last: Vector2, bounds: Vector2) -> void:
	var mist: Dictionary = _state.get("mist", {})
	var density := clampf(float(mist.get("density", 0)) + 0.14 * int(mist.get("radius_penalty", 0)), 0, 1)
	for y in range(maxi(0, floori(first.y)), mini(int(bounds.y), ceili(last.y))):
		for x in range(maxi(0, floori(first.x)), mini(int(bounds.x), ceili(last.x))):
			var level := Mist.level_at(mist, [x, y])
			var rect := Rect2(origin + Vector2(x, y) * _cell, Vector2.ONE * (_cell + 1))
			if level == Mist.LIT:
				var flicker := 0.035 + 0.012 * sin(_time * 5.0 + x * 0.23 + y * 0.2) + 0.01 * sin(_time * 9.4)
				draw_rect(rect, Color(0.91, 0.53, 0.27, flicker))
				continue
			var wave := 0.5 + 0.5 * sin((x * 0.37 + y * 0.24) - _time * 0.35) * cos(y * 0.44 + _time * 0.18)
			var opacity := 0.94 if level == Mist.HIDDEN else 0.50 if level == Mist.ADJACENT else 0.35
			draw_rect(rect, Color(0.075 + 0.023 * wave, 0.061 + 0.023 * wave, 0.095 + 0.035 * wave,
				minf(0.985, opacity + density * 0.13)))
			var glyph_count := 4 if level == Mist.HIDDEN else 2
			for i in glyph_count:
				var seed := (x * 173 + y * 97 + i * 239) % 997
				var drift := fposmod(float(seed % 101) / 101.0 + _time * (0.025 + 0.00002 * seed), 1.0)
				var t := float(seed % 43) / 43.0
				var alpha := (0.07 + 0.15 * wave + density * 0.1) * sin(PI * drift)
				_mark(rect.position + Vector2(drift, 0.18 + 0.64 * t) * _cell, GLYPHS[seed % GLYPHS.length()],
					Color(0.56, 0.48, 0.63, alpha), 0.16 + 0.10 * t)
