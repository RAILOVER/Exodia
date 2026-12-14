class_name Battle
extends Node2D

signal action_chosen(index: int)

const VIEW := Vector2(480, 270)
const HERO_X := [240.0, 105.0, 375.0]
const HERO_FEET_Y := 300.0
const MONSTER_FEET := Vector2(240, 212)
const HERO_CLIPS := {"idle": [0, 4], "attack": [4, 6], "hit": [10, 3]}
const MONSTER_CLIPS := {"idle": [0, 6], "attack": [6, 6], "hit": [12, 3]}
const DEFAULT_ACTIONS: Array[String] = ["Attaquer", "Se défendre", "Fuir"]

var ui: AsciiCanvas
var material_map: ImageTexture
var material_tile := 32

var _monster_data: Dictionary = {}
var _hero_data: Array = []
var _hero_names: Array[String] = []
var _hero_hp: Array[int] = []
var _hero_max_hp: Array[int] = []
var _monster_name := ""
var _monster_hp := 0
var _monster_max_hp := 0
var _heroes: Array[Sprite2D] = []
var _monster: Sprite2D
var _clips := {}
var _menu_actions: Array[String] = []
var _menu_index := 0
var _prompt_actor := -1
var _choosing := false
var _attack_hero := -1
var _pending_target := -1
var _hit_hero := -1
var _hit_until := 0
var _camera: Camera2D
var _flash: PointLight2D
var _log_text := ""
var _clock := 0.0
var _torches: Array[PointLight2D] = []
var _rng := RandomNumberGenerator.new()


func setup(data: Dictionary) -> void:
	_monster_data = data.get("monster", {}).duplicate(true)
	_hero_data = data.get("heroes", []).duplicate(true)
	_monster_name = str(_monster_data.get("name", ""))
	_monster_hp = int(_monster_data.get("hp", 0))
	_monster_max_hp = int(_monster_data.get("max_hp", 0))
	_hero_names.clear()
	_hero_hp.clear()
	_hero_max_hp.clear()
	for hero_variant in _hero_data:
		var hero: Dictionary = hero_variant
		_hero_names.append(str(hero.get("name", "")))
		_hero_hp.append(int(hero.get("hp", 0)))
		_hero_max_hp.append(int(hero.get("max_hp", 0)))
	_menu_actions = DEFAULT_ACTIONS.duplicate()


func _ready() -> void:
	_rng.seed = 11
	var material_image := Image.create(16, 4, false, Image.FORMAT_R8)
	for y in 4:
		var material := (
			AsciiView.TileMaterial.WALL_TOP
			if y == 0
			else AsciiView.TileMaterial.BRICK_WALL
		)
		for x in 16:
			material_image.set_pixel(x, y, Color(float(material) / 255.0, 0.0, 0.0))
	material_map = ImageTexture.create_from_image(material_image)
	var dark := CanvasModulate.new()
	dark.color = Color(0.26, 0.26, 0.32)
	add_child(dark)
	_build_background()
	_monster = _add_actor(
		str(_monster_data.get("sheet", "")),
		15,
		MONSTER_FEET,
		0.84,
		AsciiView.GlyphClass.MONSTER
	)
	PartyMember.add_blob_shadow(_monster, 150.0)
	var eyes := PointLight2D.new()
	eyes.texture = SpriteBank.radial(64, Color.WHITE, Color(1, 1, 1, 0))
	eyes.color = Color(1, 0.06, 0.03)
	eyes.energy = 2.0
	eyes.texture_scale = 0.9
	eyes.height = 30.0
	eyes.position = Vector2(0, -150)
	_monster.add_child(eyes)
	for i in _hero_data.size():
		var hero_data: Dictionary = _hero_data[i]
		var hero := _add_actor(
			str(hero_data.get("sheet", "")),
			13,
			Vector2(HERO_X[i], HERO_FEET_Y),
			1.0 if i == 0 else 0.95,
			AsciiView.GlyphClass.CHARACTER
		)
		hero.z_index = 2 if i == 0 else 1
		_heroes.append(hero)
	_flash = PointLight2D.new()
	_flash.texture = SpriteBank.radial(256, Color.WHITE, Color(1, 1, 1, 0))
	_flash.texture_scale = 3.0
	_flash.energy = 0.0
	_flash.height = 60.0
	add_child(_flash)
	_camera = Camera2D.new()
	_camera.position = VIEW * 0.5
	add_child(_camera)
	_camera.make_current()
	if ui:
		if not ui.resized_grid.is_connected(_render_ui):
			ui.resized_grid.connect(_render_ui)
		_render_ui()


func _process(delta: float) -> void:
	var zoom := float(get_viewport().size.y) / VIEW.y
	_camera.zoom = Vector2(zoom, zoom)
	_clock += delta
	for sprite: Sprite2D in _clips:
		var clip: Array = _clips[sprite]
		var info: Array = clip[0]
		var t: float = _clock - clip[1]
		var index := int(t * clip[2])
		if clip[3]:
			index %= info[1]
		sprite.frame = info[0] + mini(index, info[1] - 1)
	for i in _torches.size():
		_torches[i].energy = 1.3 + 0.25 * sin(_clock * 9.0 + i * 3.0) + 0.1 * sin(_clock * 21.0 + i)
		var flame: Sprite2D = _torches[i].get_meta("flame")
		flame.texture = SpriteBank.tile("torch_%d" % (int(_clock * 8.0 + i * 2.0) % 5))
	if _choosing:
		if Input.is_action_just_pressed("move_up") or Input.is_action_just_pressed("ui_up"):
			_menu_index = (_menu_index + _menu_actions.size() - 1) % _menu_actions.size()
			_render_ui()
		elif Input.is_action_just_pressed("move_down") or Input.is_action_just_pressed("ui_down"):
			_menu_index = (_menu_index + 1) % _menu_actions.size()
			_render_ui()
		elif Input.is_action_just_pressed("ui_accept"):
			_choose_action()
	if _hit_hero >= 0 and Time.get_ticks_msec() >= _hit_until:
		_hit_hero = -1
		_render_ui()


func prompt(actions: Array[String], actor := -1) -> int:
	if actions.is_empty():
		return -1
	_menu_actions = actions.duplicate()
	_menu_index = 0
	_prompt_actor = actor
	_choosing = true
	_render_ui()
	var chosen_index: int = await action_chosen
	_choosing = false
	_render_ui()
	return chosen_index


func say(text: String) -> void:
	_log_text = text
	_render_ui()


func set_hero_hp(index: int, hp: int) -> void:
	if index < 0 or index >= _hero_hp.size():
		return
	_hero_hp[index] = hp
	_render_ui()


func set_monster_hp(hp: int) -> void:
	_monster_hp = hp
	_render_ui()


func play_hero_attack(index: int) -> void:
	if index < 0 or index >= _heroes.size():
		return
	_attack_hero = index
	var hero := _heroes[index]
	var home := hero.position
	_play(hero, HERO_CLIPS.attack, 10.0, false)
	var tween := create_tween()
	tween.tween_property(hero, "position", home + Vector2((MONSTER_FEET.x - home.x) * 0.25, -26), 0.25)
	tween.tween_property(hero, "position", home, 0.3)
	await get_tree().create_timer(0.3).timeout


func play_monster_hit(amount: int) -> void:
	if _attack_hero >= 0 and _attack_hero < _hero_names.size():
		say("%s frappe : %d." % [_hero_names[_attack_hero], amount])
	_play(_monster, MONSTER_CLIPS.hit, 9.0, false)
	_flash_at(_monster.position + Vector2(0, -130), Color(1, 0.15, 0.08), 2.2)
	await get_tree().create_timer(0.4).timeout
	if _attack_hero >= 0 and _attack_hero < _heroes.size():
		_play(_heroes[_attack_hero], HERO_CLIPS.idle, 5.0, true)
	_attack_hero = -1
	_play(_monster, MONSTER_CLIPS.idle, 6.0, true)


func play_monster_attack(target: int) -> void:
	_pending_target = target
	_play(_monster, MONSTER_CLIPS.attack, 9.0, false)
	var tween := create_tween()
	tween.tween_property(_monster, "scale", _monster.scale * 1.08, 0.3)
	tween.tween_property(_monster, "scale", _monster.scale, 0.35)
	await get_tree().create_timer(0.35).timeout


func play_hero_hit(index: int, amount: int) -> void:
	var hit_index := index
	if _pending_target >= 0 and _pending_target < _heroes.size():
		hit_index = _pending_target
	_pending_target = -1
	if hit_index < 0 or hit_index >= _heroes.size():
		return
	say("La chose frappe %s : %d." % [_hero_names[hit_index], amount])
	_hit_hero = hit_index
	_hit_until = Time.get_ticks_msec() + 500
	_render_ui()
	var hero := _heroes[hit_index]
	_play(hero, HERO_CLIPS.hit, 9.0, false)
	_flash_at(hero.position + Vector2(0, -110), Color(1, 0.05, 0.03), 3.0)
	_shake()
	await get_tree().create_timer(0.6).timeout
	_play(hero, HERO_CLIPS.idle, 5.0, true)
	_play(_monster, MONSTER_CLIPS.idle, 6.0, true)


func play_victory() -> void:
	say("La chose s'effondre.")
	var tween := create_tween()
	tween.tween_property(_monster, "modulate", Color(0.3, 0.05, 0.05, 0.0), 1.2)
	await get_tree().create_timer(0.5).timeout
	var mask := _monster.get_meta("ascii_mask") as Sprite2D
	if mask:
		mask.visible = false
	await tween.finished


func play_flee() -> void:
	say("Vous reculez dans l'ombre...")
	await get_tree().create_timer(0.8).timeout


func play_defeat(fallen: int) -> void:
	var name := _hero_names[fallen] if fallen >= 0 and fallen < _hero_names.size() else "Un héros"
	say("%s est tombé : le groupe a perdu." % name)
	await get_tree().create_timer(2.0).timeout


func _choose_action() -> void:
	var selected := _menu_index
	_choosing = false
	action_chosen.emit(selected)
	_render_ui()


func _render_ui() -> void:
	if ui == null or ui.grid_size.x < 32 or ui.grid_size.y < 12:
		return
	var grid_width := ui.grid_size.x
	var grid_height := ui.grid_size.y
	var log_box := Rect2i(Vector2i(1, 1), Vector2i(grid_width - 2, 3))
	ui.box(log_box, AsciiCanvas.FRAME_COLOR)
	if not _log_text.is_empty():
		var log_width := log_box.size.x - 2
		var log_cells := ui.text_cells(_log_text)
		var log_col := log_box.position.x + 1 + maxi((log_width - log_cells) / 2, 0)
		ui.text(log_col, log_box.position.y + 1, _log_text, AsciiCanvas.TEXT_COLOR)

	var panel_y := grid_height - 9
	var actions_box := Rect2i(Vector2i(2, panel_y), Vector2i(25, 9))
	var group_box := Rect2i(Vector2i(28, panel_y), Vector2i(grid_width - 30, 9))
	var action_title := "Actions"
	if _prompt_actor >= 0 and _prompt_actor < _hero_names.size():
		action_title += " - " + _hero_names[_prompt_actor]
	ui.box(actions_box, AsciiCanvas.FRAME_COLOR, action_title)
	ui.box(group_box, AsciiCanvas.FRAME_COLOR, "Groupe")

	var action_color: Color
	for i in _menu_actions.size():
		if _choosing:
			action_color = AsciiCanvas.SELECTION_COLOR if i == _menu_index else AsciiCanvas.TEXT_COLOR
		else:
			action_color = AsciiCanvas.DIM_COLOR
		var prefix := "> " if _choosing and i == _menu_index else "  "
		ui.text(actions_box.position.x + 1, panel_y + 1 + i, prefix + _menu_actions[i], action_color)

	var group_x := group_box.position.x + 1
	var row := panel_y + 1
	var monster_bar_color := AsciiCanvas.DANGER_COLOR
	var monster_label_cells := ui.text(
		group_x,
		row,
		_pad_name(_monster_name) + " PV ",
		AsciiCanvas.DANGER_COLOR
	)
	ui.bar(
		group_x + monster_label_cells,
		row,
		14,
		_monster_hp,
		_monster_max_hp,
		monster_bar_color,
		AsciiCanvas.DANGER_COLOR
	)
	ui.text(
		group_x + monster_label_cells + 14,
		row,
		" %d/%d" % [_monster_hp, _monster_max_hp],
		AsciiCanvas.DANGER_COLOR
	)
	for i in _hero_names.size():
		var hero_row := row + i + 1
		var hero_color := AsciiCanvas.DANGER_COLOR if i == _hit_hero else AsciiCanvas.TEXT_COLOR
		var bar_color := (
			AsciiCanvas.DANGER_COLOR
			if float(_hero_hp[i]) <= float(_hero_max_hp[i]) * 0.3
			else AsciiCanvas.TEXT_COLOR
		)
		var hero_label_cells := ui.text(
			group_x,
			hero_row,
			_pad_name(_hero_names[i]) + " PV ",
			hero_color
		)
		ui.bar(
			group_x + hero_label_cells,
			hero_row,
			14,
			_hero_hp[i],
			_hero_max_hp[i],
			bar_color,
			AsciiCanvas.DIM_COLOR
		)
		ui.text(
			group_x + hero_label_cells + 14,
			hero_row,
			" %d/%d" % [_hero_hp[i], _hero_max_hp[i]],
			hero_color
		)


func _pad_name(name: String) -> String:
	return name.substr(0, mini(name.length(), 12)).rpad(12)


func _add_actor(
	sheet_name: String,
	columns: int,
	feet: Vector2,
	scale_factor: float,
	glyph_class: AsciiView.GlyphClass
) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = SpriteBank.sheet(sheet_name)
	sprite.hframes = columns
	sprite.centered = false
	var frame_size := Vector2(sprite.texture.get_width() / float(columns), sprite.texture.get_height())
	sprite.offset = Vector2(-frame_size.x * 0.5, -frame_size.y + frame_size.y * 0.04)
	sprite.position = feet
	sprite.scale = Vector2.ONE * scale_factor
	add_child(sprite)
	AsciiView.tag(sprite, glyph_class)
	_play(sprite, (MONSTER_CLIPS if glyph_class == AsciiView.GlyphClass.MONSTER else HERO_CLIPS).idle, 5.0 + _rng.randf(), true)
	return sprite


func _play(sprite: Sprite2D, clip: Array, fps: float, loop: bool) -> void:
	_clips[sprite] = [clip, _clock, fps, loop]


func _flash_at(pos: Vector2, color: Color, energy: float) -> void:
	_flash.position = pos
	_flash.color = color
	_flash.energy = energy
	create_tween().tween_property(_flash, "energy", 0.0, 0.45)


func _shake() -> void:
	var tween := create_tween()
	for i in 6:
		tween.tween_property(_camera, "offset", Vector2(_rng.randf_range(-5, 5), _rng.randf_range(-3, 3)), 0.04)
	tween.tween_property(_camera, "offset", Vector2.ZERO, 0.05)


func _build_background() -> void:
	var faces := ["catacombs_0", "catacombs_1", "catacombs_8", "catacombs_9", "catacombs_10", "catacombs_11"]
	for y in 4:
		for x in 16:
			var stone := Sprite2D.new()
			stone.texture = SpriteBank.tile(faces[_rng.randi() % faces.size()] if y > 0 else "stone_dark_%d" % (_rng.randi() % 4))
			stone.centered = false
			stone.position = Vector2(x * 32 - 16, y * 32 - 8)
			stone.modulate = Color.WHITE.darkened(0.15 * (3 - y))
			add_child(stone)
	var flagstones: Texture2D = SpriteBank.tile("rect_gray_1_new").diffuse_texture
	var horizon := 120.0
	var strips := 14
	for i in strips:
		var t0 := float(i) / strips
		var t1 := float(i + 1) / strips
		var y0 := lerpf(horizon, VIEW.y + 40.0, t0 * t0)
		var y1 := lerpf(horizon, VIEW.y + 40.0, t1 * t1)
		var w0 := lerpf(1.0, 2.6, t0 * t0)
		var w1 := lerpf(1.0, 2.6, t1 * t1)
		var strip := Polygon2D.new()
		strip.texture = flagstones
		strip.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		var cx := VIEW.x * 0.5
		var half := VIEW.x * 0.75
		strip.polygon = PackedVector2Array([Vector2(cx - half * w0, y0), Vector2(cx + half * w0, y0), Vector2(cx + half * w1, y1), Vector2(cx - half * w1, y1)])
		var v0 := t0 * 7.0 * 32.0
		var v1 := t1 * 7.0 * 32.0
		strip.uv = PackedVector2Array([Vector2(-12 * 32, v0), Vector2(12 * 32, v0), Vector2(12 * 32, v1), Vector2(-12 * 32, v1)])
		add_child(strip)
	var shadow := Polygon2D.new()
	shadow.polygon = PackedVector2Array([Vector2(-20, horizon), Vector2(VIEW.x + 20, horizon), Vector2(VIEW.x + 20, horizon + 22), Vector2(-20, horizon + 22)])
	shadow.vertex_colors = PackedColorArray([Color(0, 0, 0, 0.8), Color(0, 0, 0, 0.8), Color(0, 0, 0, 0), Color(0, 0, 0, 0)])
	add_child(shadow)
	for x in [96.0, 384.0]:
		var flame := Sprite2D.new()
		flame.texture = SpriteBank.tile("torch_0")
		flame.position = Vector2(x, 70)
		add_child(flame)
		AsciiView.tag(flame, AsciiView.GlyphClass.LIGHT)
		var light := PointLight2D.new()
		light.texture = SpriteBank.radial(256, Color.WHITE, Color(1, 1, 1, 0))
		light.texture_scale = 2.4
		light.color = Color(1.0, 0.6, 0.28)
		light.height = 50.0
		light.position = Vector2(x, 90)
		light.set_meta("flame", flame)
		add_child(light)
		_torches.append(light)
	var cold := PointLight2D.new()
	cold.texture = SpriteBank.radial(256, Color.WHITE, Color(1, 1, 1, 0))
	cold.texture_scale = 2.2
	cold.color = Color(0.55, 0.6, 0.75)
	cold.energy = 1.3
	cold.height = 80.0
	cold.position = Vector2(240, 150)
	add_child(cold)
