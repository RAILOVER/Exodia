class_name Battle
extends Node2D
## Turn-based battle screen: one large monster facing the party of three,
## seen from behind. Drawn in a 480 x 270 virtual space, converted to ASCII
## like the map. The menu and numbers live in `ui` (outside the ASCII view).

signal finished(result: String)  # "victory", "fled", "defeat"

const VIEW := Vector2(480, 270)
const HERO_SHEETS := ["leader_battle", "companion_a_battle", "companion_b_battle"]
const HERO_NAMES := ["Meneur", "Éclaireuse", "Paysan"]
const HERO_X := [240.0, 105.0, 375.0]
const HERO_FEET_Y := 300.0
const MONSTER_FEET := Vector2(240, 212)
## Battle sheet columns: idle, attack, hit.
const HERO_CLIPS := {"idle": [0, 4], "attack": [4, 6], "hit": [10, 3]}
const MONSTER_CLIPS := {"idle": [0, 6], "attack": [6, 6], "hit": [12, 3]}
const ACTIONS := ["Attaquer", "Se défendre", "Fuir"]

var ui: Control
var autopilot := false
var hero_hp: Array[int] = [30, 30, 30]
var hero_max := 30
var monster_hp := 60
var monster_max := 60

var _heroes: Array[Sprite2D] = []
var _monster: Sprite2D
var _clips := {}
var _menu_index := 0
var _choosing := false
var _defending := false
var _camera: Camera2D
var _flash: PointLight2D
var _menu_label: Label
var _status_label: Label
var _log_label: Label
var _clock := 0.0
var _torches: Array[PointLight2D] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 11
	var dark := CanvasModulate.new()
	dark.color = Color(0.26, 0.26, 0.32)
	add_child(dark)
	_build_background()
	_monster = _add_actor("monster_battle", 15, MONSTER_FEET, 0.84, AsciiView.GlyphClass.MONSTER)
	PartyMember.add_blob_shadow(_monster, 150.0)
	var eyes := PointLight2D.new()
	eyes.texture = SpriteBank.radial(64, Color.WHITE, Color(1, 1, 1, 0))
	eyes.color = Color(1, 0.06, 0.03)
	eyes.energy = 2.0
	eyes.texture_scale = 0.9
	eyes.height = 30.0
	eyes.position = Vector2(0, -150)
	_monster.add_child(eyes)
	for i in HERO_SHEETS.size():
		var hero := _add_actor(HERO_SHEETS[i], 13, Vector2(HERO_X[i], HERO_FEET_Y), 1.0 if i == 0 else 0.95, AsciiView.GlyphClass.CHARACTER)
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
	_build_ui()
	_say("Une chose pâle se déplie devant vous.")
	await get_tree().create_timer(1.2).timeout
	_start_turn()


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
	_refresh_ui()


func _unhandled_input(event: InputEvent) -> void:
	if not _choosing or autopilot:
		return
	if event.is_action_pressed("move_up") or event.is_action_pressed("ui_up"):
		_menu_index = (_menu_index + ACTIONS.size() - 1) % ACTIONS.size()
	elif event.is_action_pressed("move_down") or event.is_action_pressed("ui_down"):
		_menu_index = (_menu_index + 1) % ACTIONS.size()
	elif event.is_action_pressed("ui_accept"):
		_choosing = false
		_act(_menu_index)
	get_viewport().set_input_as_handled()


func _start_turn() -> void:
	_defending = false
	_choosing = true
	_say("Que fait le groupe ?")
	if autopilot:
		await get_tree().create_timer(0.9).timeout
		_choosing = false
		_act(0)


func _act(index: int) -> void:
	match ACTIONS[index]:
		"Attaquer":
			for i in _heroes.size():
				await _hero_attack(i)
				if monster_hp <= 0:
					await _victory()
					return
		"Se défendre":
			_defending = true
			_say("Le groupe serre les rangs.")
			await get_tree().create_timer(0.6).timeout
		"Fuir":
			if _rng.randf() < 0.6:
				_say("Vous reculez dans l'ombre...")
				await get_tree().create_timer(0.8).timeout
				finished.emit("fled")
				return
			_say("La chose vous coupe la retraite.")
			await get_tree().create_timer(0.6).timeout
	await _monster_attack()
	for hp in hero_hp:
		if hp <= 0:
			await _defeat()
			return
	_start_turn()


func _hero_attack(i: int) -> void:
	var hero := _heroes[i]
	var home := hero.position
	_play(hero, HERO_CLIPS.attack, 10.0, false)
	var tween := create_tween()
	tween.tween_property(hero, "position", home + Vector2((MONSTER_FEET.x - home.x) * 0.25, -26), 0.25)
	tween.tween_property(hero, "position", home, 0.3)
	await get_tree().create_timer(0.3).timeout
	var damage := _rng.randi_range(6, 9)
	monster_hp = maxi(monster_hp - damage, 0)
	_say("%s frappe : %d." % [HERO_NAMES[i], damage])
	_play(_monster, MONSTER_CLIPS.hit, 9.0, false)
	_flash_at(_monster.position + Vector2(0, -130), Color(1, 0.15, 0.08), 2.2)
	await get_tree().create_timer(0.4).timeout
	_play(hero, HERO_CLIPS.idle, 5.0, true)
	_play(_monster, MONSTER_CLIPS.idle, 6.0, true)


func _monster_attack() -> void:
	var target := _rng.randi() % _heroes.size()
	var hero := _heroes[target]
	_play(_monster, MONSTER_CLIPS.attack, 9.0, false)
	var tween := create_tween()
	tween.tween_property(_monster, "scale", _monster.scale * 1.08, 0.3)
	tween.tween_property(_monster, "scale", _monster.scale, 0.35)
	await get_tree().create_timer(0.35).timeout
	var damage := _rng.randi_range(5, 9)
	if _defending:
		damage = int(damage / 2.0)
	hero_hp[target] = maxi(hero_hp[target] - damage, 0)
	_say("La chose frappe %s : %d." % [HERO_NAMES[target], damage])
	_play(hero, HERO_CLIPS.hit, 9.0, false)
	_flash_at(hero.position + Vector2(0, -110), Color(1, 0.05, 0.03), 3.0)
	_shake()
	await get_tree().create_timer(0.6).timeout
	_play(hero, HERO_CLIPS.idle, 5.0, true)
	_play(_monster, MONSTER_CLIPS.idle, 6.0, true)


func _victory() -> void:
	_say("La chose s'effondre.")
	var tween := create_tween()
	tween.tween_property(_monster, "modulate", Color(0.3, 0.05, 0.05, 0.0), 1.2)
	await get_tree().create_timer(0.5).timeout
	(_monster.get_meta("ascii_mask") as Sprite2D).visible = false
	await tween.finished
	finished.emit("victory")


func _defeat() -> void:
	_say("Un héros est tombé : les trois ont perdu.")
	await get_tree().create_timer(2.0).timeout
	finished.emit("defeat")


func _add_actor(sheet_name: String, columns: int, feet: Vector2, scale_factor: float, glyph_class: AsciiView.GlyphClass) -> Sprite2D:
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
	# Back wall: a band of masonry, darker towards the vault.
	var faces := ["catacombs_0", "catacombs_1", "catacombs_8", "catacombs_9", "catacombs_10", "catacombs_11"]
	for y in 4:
		for x in 16:
			var stone := Sprite2D.new()
			stone.texture = SpriteBank.tile(faces[_rng.randi() % faces.size()] if y > 0 else "stone_dark_%d" % (_rng.randi() % 4))
			stone.centered = false
			stone.position = Vector2(x * 32 - 16, y * 32 - 8)
			stone.modulate = Color.WHITE.darkened(0.15 * (3 - y))
			add_child(stone)
	# Floor in perspective: strips narrowing towards the wall (fake depth).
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
		# Texture coordinates in "tiles": rows get taller towards the camera.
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


func _build_ui() -> void:
	if ui == null:
		return
	var font: Font = load("res://assets/fonts/JetBrainsMono-Bold.ttf")
	_menu_label = _label(font, Vector2(0.03, 0.74), 22, Color(0.85, 0.85, 0.85))
	_status_label = _label(font, Vector2(0.56, 0.74), 20, Color(0.75, 0.75, 0.75))
	_log_label = _label(font, Vector2(0.03, 0.04), 22, Color(0.9, 0.88, 0.85))


func _label(font: Font, anchor: Vector2, size: int, color: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color.BLACK)
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.set_anchors_preset(Control.PRESET_TOP_LEFT)
	label.anchor_left = anchor.x
	label.anchor_top = anchor.y
	label.anchor_right = anchor.x
	label.anchor_bottom = anchor.y
	ui.add_child(label)
	return label


func _refresh_ui() -> void:
	if _menu_label == null:
		return
	var lines := PackedStringArray()
	for i in ACTIONS.size():
		lines.append(("> " if i == _menu_index and _choosing else "  ") + ACTIONS[i])
	_menu_label.text = "\n".join(lines)
	_menu_label.modulate.a = 1.0 if _choosing else 0.4
	var status := PackedStringArray()
	for i in HERO_NAMES.size():
		status.append("%-11s PV %s %2d" % [HERO_NAMES[i], _bar(hero_hp[i], hero_max, 10), hero_hp[i]])
	status.append("")
	status.append("%-11s    %s" % ["La chose", _bar(monster_hp, monster_max, 10)])
	_status_label.text = "\n".join(status)


func _bar(value: int, maximum: int, width: int) -> String:
	var filled := int(ceil(width * value / float(maximum)))
	return "[" + "#".repeat(filled) + ".".repeat(width - filled) + "]"


func _say(text: String) -> void:
	if _log_label:
		_log_label.text = text


func _exit_tree() -> void:
	if ui:
		for child in ui.get_children():
			child.queue_free()
