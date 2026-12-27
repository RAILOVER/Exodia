extends Control

const Art = preload("res://ui/zone_art.gd")
const Mist = preload("res://systems/mist.gd")
const Catalog = preload("res://systems/zone_catalog.gd")
const Hud = preload("res://ui/hud_icons.gd")
const FONT = preload("res://assets/fonts/JetBrainsMono-Bold.ttf")
const GLYPHS := "~≈·:;,"
const HERO_ART := "res://assets/baked/explore/hero_%d.png"
const HERO_LIGHT := Color(1.28, 1.24, 1.18)
const GOLD := Color("#d1af7c")
const RUST := Color("#c7a180")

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
		if not event.has("name") or event.has("light") or not Catalog.available(event, state.flags, false):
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
		elif event.has("pickup"):
			texture = Hud.texture(Hud.item(event.pickup))
		_actors.append({"tile": tile, "icon": _event_icon(event), "texture": texture, "pickup": event.has("pickup")})
	for light: Dictionary in _room.lights:
		if not light.get("toggleable", false):
			continue
		var tile: Array = light.get("position", [light.get("x"), light.get("y")])
		if Mist.level_at(mist, tile) == Mist.HIDDEN:
			continue
		var lit: bool = mist.get("sources", []).any(func(source: Dictionary) -> bool: return source.id == light.id)
		_actors.append({"tile": tile, "icon": ["^" if lit else "·", "(♦)", GOLD if lit else RUST], "texture": null})
	for lantern: Dictionary in mist.get("ground_lanterns", []):
		if Mist.level_at(mist, lantern.position) != Mist.HIDDEN:
			_actors.append({"tile": lantern.position, "icon": ["┌┐", "▣", GOLD], "texture": null})
	_update_cell_size()
	if _room_id != state.map:
		_background = Art.room(room.zone, state.map, room.get("map_art", ""))
		_foreground = Art.foreground(room.zone, state.map)
		_camera = _target_camera()
		_fade = 1.0 if not _room_id.is_empty() else 0.0
		_room_id = state.map
	queue_redraw()

func _update_cell_size() -> void:
	_cell = maxf(64.0, size.y / 9.5)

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
	var painting := _painting_rect(world)
	if not _background.resource_path.is_empty():
		var view := Rect2(world.position.max(Vector2.ZERO), size.min(world.size))
		var source_scale := _background.get_size() / painting.size
		var tint := Color(1.48, 1.40, 1.36) if _ambient_floor() else Color.WHITE
		draw_texture_rect_region(_background, view,
			Rect2((view.position - painting.position) * source_scale, view.size * source_scale), tint)
	else:
		for y in range(maxi(0, floori(first.y)), mini(int(bounds.y), ceili(last.y))):
			for x in range(maxi(0, floori(first.x)), mini(int(bounds.x), ceili(last.x))):
				var tile: String = _room.tiles[y][x]
				var rect := Rect2(origin + Vector2(x, y) * _cell, Vector2.ONE * _cell)
				var shade := Color("#241f24") if tile == "#" else Color("#0b090e") if tile == "=" else Color("#373034")
				draw_rect(rect, shade)
				_draw_unpainted_tile(rect, tile)
	_draw_mist(origin, first, last, bounds)
	for marker: Dictionary in _actors:
		var center := origin + (Vector2(marker.tile[0], marker.tile[1]) + Vector2(0.5, 0.31)) * _cell
		if marker.texture != null:
			var texture: Texture2D = marker.texture
			var pickup: bool = marker.get("pickup", false)
			_sprite(texture, center + Vector2(0, _cell * (0.25 if pickup else 0.53)),
				_cell * (0.44 if pickup else 0.85), HERO_LIGHT)
		else:
			_draw_icon(center, marker.icon)
	for offset in range(3):
		var slot: int = (_state.leader + 2 - offset) % 3
		var tile: Array = _state.positions[slot]
		var center := origin + (Vector2(tile[0], tile[1]) + Vector2.ONE * 0.5) * _cell
		if _state.positions.count(tile) > 1:
			center.x += (slot - 1) * maxf(29.0, _cell * 0.34)
		var foot := center + Vector2(0, _cell * 0.36)
		if slot == _state.leader:
			var half_width := Vector2(_cell * 0.18, 0)
			draw_line(foot - half_width, foot + half_width, Color.BLACK, 5)
			draw_line(foot - half_width, foot + half_width, GOLD, 2)
		if _heroes[slot] != null:
			var bob := sin(_time * 2.5 + slot) * 1.5
			_sprite(_heroes[slot], foot + Vector2(0, bob - 4), maxf(100.0, _cell * 1.32), HERO_LIGHT)
		else:
			_mark(center, str(slot + 1), Color("#e2d4b4"), 0.48)
	if _foreground != null:
		draw_texture_rect(_foreground, painting, false)
	if _fade > 0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.015, 0.025, _fade))

func _painting_rect(world: Rect2) -> Rect2:
	var visible_size := size.min(world.size)
	var source_size := _background.get_size()
	var cover := maxf(visible_size.x / source_size.x, visible_size.y / source_size.y)
	var view_size := source_size * cover * 1.13
	var limit := _camera_max()
	var travel := Vector2(
		_camera.x / limit.x if limit.x > 0.0 else 0.5,
		_camera.y / limit.y if limit.y > 0.0 else 0.5)
	return Rect2(world.position.max(Vector2.ZERO) - (view_size - visible_size) * travel, view_size)

func _sprite(texture: Texture2D, foot: Vector2, height: float, tint: Color) -> void:
	var target := texture.get_size() * (height / texture.get_height())
	draw_texture_rect(texture, Rect2((foot - target * Vector2(0.5, 1)).round(), target.round()), false, tint)

func _draw_unpainted_tile(rect: Rect2, tile: String) -> void:
	if tile == "#":
		var top := Rect2(rect.position, Vector2(rect.size.x, rect.size.y * 0.68)).grow(-1)
		draw_rect(top, Color("#4e4240"))
		draw_rect(top.grow(-3), Color("#342e30"))
		draw_line(top.position + Vector2(4, top.size.y / 2), top.get_center() + Vector2(top.size.x / 2 - 4, 0), Color("#494042"))
	elif tile != "=":
		draw_line(rect.position + Vector2(4, rect.size.y - 4), rect.end - Vector2(4, 4), Color("#43383b"))

func _event_icon(event: Dictionary) -> Array:
	match event.get("action", ""):
		"camp":
			return ["^", "(♦)", GOLD]
		"vat":
			return ["╔═╗", "║~║", Color(0.32, 0.85, 0.42)]
		"table":
			return ["┬─┬", "┼─┼", Color("#bda6a1")]
		"winch", "bridge":
			return ["[≡]", "", RUST]
		"prepare_terrain":
			return ["[≡]", "", RUST]
		"charnel":
			return ["†", "──", Color("#ad939b")]
	if event.has("to_room") or event.get("glyph", "") in ["<", ">"]:
		return ["┌─┐", "│▪│", RUST]
	if event.has("dialogue") or event.has("special") or event.has("encounter"):
		return ["o", "/│\\", Color("#c9b5d0")]
	if event.has("enemy"):
		return ["▲", "• •", Color("#c95c54")]
	if event.has("fragment") or event.get("action") == "journal":
		return ["┌─┐", "≡", Color("#c5b6a0")]
	return ["✦", "[▪]", GOLD]

func _draw_icon(center: Vector2, icon: Array) -> void:
	var radius := clampf(_cell * 0.246, 18.0, 30.0)
	var color: Color = icon[2]
	if icon[0] == "^":
		var pulse := 0.5 + 0.5 * sin(_time * 7.0 + center.x * 0.015)
		draw_circle(center, radius + 4, Color(0.73, 0.33, 0.16, 0.12 + pulse * 0.10), true, -1.0, true)
		color = color.lightened(pulse * 0.23)
	draw_circle(center, radius, Color.BLACK, true, -1.0, true)
	draw_circle(center, radius - 1.5, Color("#211a21"), true, -1.0, true)
	if icon[1].is_empty():
		_mark(center, icon[0], color, radius * 0.97 / _cell)
	else:
		var offset := Vector2(0, radius * 0.37)
		_mark(center - offset, icon[0], color, radius * 0.82 / _cell)
		_mark(center + offset, icon[1], color, radius * 0.82 / _cell)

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
			var rect := Rect2(origin + Vector2(x, y) * _cell, Vector2.ONE * _cell)
			var wave := 0.5 + 0.5 * sin((x * 0.37 + y * 0.24) - _time * 0.35) * cos(y * 0.44 + _time * 0.18)
			if level == Mist.LIT:
				var flicker := 0.025 + 0.012 * sin(_time * 5.0 + x * 0.23 + y * 0.2) + 0.01 * sin(_time * 9.4)
				draw_rect(rect, Color(0.91, 0.53, 0.27, flicker))
			var corners := PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end,
				Vector2(rect.position.x, rect.end.y), rect.get_center()])
			var colors := PackedColorArray()
			for offset: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.ONE, Vector2i.DOWN]:
				var opacity := _corner_opacity(mist, x + offset.x, y + offset.y, bounds)
				colors.append(Color(0.051, 0.040, 0.069, minf(0.99, opacity * (1.0 + density * 0.12))))
			colors.append(Color(0.051, 0.040, 0.069, minf(0.99, _mist_opacity(level) * (1.0 + density * 0.12))))
			for i in range(4):
				var next := (i + 1) % 4
				draw_polygon(PackedVector2Array([corners[i], corners[next], corners[4]]),
					PackedColorArray([colors[i], colors[next], colors[4]]))
			if level == Mist.LIT:
				continue
			var glyph_count := 4 if level == Mist.HIDDEN else 2
			for i in glyph_count:
				var seed := (x * 173 + y * 97 + i * 239) % 997
				var drift := fposmod(float(seed % 101) / 101.0 + _time * (0.065 + 0.00002 * seed), 1.0)
				var t := float(seed % 43) / 43.0
				var strength := clampf(0.26 + 0.22 * wave + 0.09 * density + 0.04 * (Mist.DIM - level), 0.26, 0.62)
				var alpha := strength * smoothstep(0.0, 0.16, drift) * (1.0 - smoothstep(0.84, 1.0, drift))
				var height := 0.18 + 0.63 * t + 0.06 * sin(_time * 0.8 + seed)
				_mark(rect.position + Vector2(drift, height) * _cell, GLYPHS[seed % GLYPHS.length()],
					Color(0.64, 0.58, 0.74, alpha), 0.16 + 0.10 * t)

func _corner_opacity(mist: Dictionary, x: int, y: int, bounds: Vector2) -> float:
	var opacity := 0.0
	var darkest := 0.0
	for dy in range(-1, 1):
		for dx in range(-1, 1):
			var tile := [clampi(x + dx, 0, int(bounds.x) - 1), clampi(y + dy, 0, int(bounds.y) - 1)]
			var shade := _mist_opacity(Mist.level_at(mist, tile))
			opacity += shade
			darkest = maxf(darkest, shade)
	return lerpf(opacity * 0.25, darkest, 0.38)

func _mist_opacity(level: int) -> float:
	if _ambient_floor():
		return [0.44, 0.32, 0.19, 0.0][level]
	return [0.95, 0.64, 0.36, 0.0][level]

func _ambient_floor() -> bool:
	return _room.get("zone", "") in ["z3_passage", "z4_undercity", "z0_gates"] and _room_id != "z0_outside"
