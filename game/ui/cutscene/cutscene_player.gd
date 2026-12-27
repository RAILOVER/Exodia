extends Control

const Cutscene = preload("res://systems/cutscene.gd")
const Style = preload("res://ui/theme/exodia_theme.gd")
const LoadingScreen = preload("res://ui/loading/loading_screen.gd")
const Settings = preload("res://ui/menus/settings_store.gd")

signal finished(cutscene_id: String)
signal beat_changed(beat_index: int, beat: Dictionary)

const FONT_PATH := "res://assets/fonts/JetBrainsMono-Bold.ttf"
const BG_COLOR := Color(0.0, 0.0, 0.0, 1.0)
const PANEL_BG := Color(0.03, 0.03, 0.03, 0.94)
const BONE := Color(0.886, 0.831, 0.706)
const GREY := Color(0.47, 0.455, 0.424)
const RED := Color(0.784, 0.157, 0.141)
const GOLD := Color(0.92, 0.76, 0.38)
const TOXIC := Color(0.32, 0.82, 0.36)
const DISSOLVE_GLYPHS := "@#%&$*+=-:.;/\\|?!~^"

var _font: Font
var _def: Dictionary = {}
var _hero: Dictionary = {}
var _anchor_name: String = ""
var _beat_index: int = -1
var _elapsed: float = 0.0
var _auto_advance: bool = true
var _playing: bool = false
var _dissolve_time: float = 0.0
var _shake_time: float = 0.0
var _rng := RandomNumberGenerator.new()

var _backdrop: ColorRect
var _title_label: Label
var _progress_label: Label
var _frame_box: PanelContainer
var _frame_tex: TextureRect
var _dissolve_label: Label
var _eyes_label: Label
var _caption_box: PanelContainer
var _speaker_label: Label
var _body_label: Label
var _hint_label: Label
var _frame_base_pos: Vector2 = Vector2.ZERO

func _ready() -> void:
	Settings.ensure_menu_gamepad_bindings()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Style.load_theme()
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_rng.seed = 424242
	_font = load(FONT_PATH)
	_build_ui()

func _build_ui() -> void:
	_backdrop = ColorRect.new()
	_backdrop.color = BG_COLOR
	add_child(_backdrop)
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var root := VBoxContainer.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 36
	root.offset_top = 20
	root.offset_right = -36
	root.offset_bottom = -20
	root.add_theme_constant_override("separation", 10)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	root.add_child(header)

	_title_label = _make_label(14, GREY)
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title_label)

	_progress_label = _make_label(14, GREY)
	_progress_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	header.add_child(_progress_label)

	_frame_box = PanelContainer.new()
	_frame_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_frame_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_panel_style(_frame_box, BG_COLOR, GREY)
	root.add_child(_frame_box)

	var frame_layer := Control.new()
	frame_layer.clip_contents = true
	_frame_box.add_child(frame_layer)

	_frame_tex = TextureRect.new()
	_frame_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_frame_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_frame_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	frame_layer.add_child(_frame_tex)
	_frame_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_dissolve_label = _make_label(13, TOXIC)
	_dissolve_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dissolve_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_dissolve_label.clip_text = true
	_dissolve_label.modulate = Color(1, 1, 1, 0)
	frame_layer.add_child(_dissolve_label)
	_dissolve_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_eyes_label = _make_label(28, RED)
	_eyes_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_eyes_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_eyes_label.text = "o       o"
	_eyes_label.visible = false
	frame_layer.add_child(_eyes_label)
	_eyes_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_caption_box = PanelContainer.new()
	_caption_box.custom_minimum_size = Vector2(0, 126)
	_apply_panel_style(_caption_box, PANEL_BG, GREY)
	root.add_child(_caption_box)

	var cap_margin := MarginContainer.new()
	cap_margin.add_theme_constant_override("margin_left", 18)
	cap_margin.add_theme_constant_override("margin_right", 18)
	cap_margin.add_theme_constant_override("margin_top", 12)
	cap_margin.add_theme_constant_override("margin_bottom", 10)
	_caption_box.add_child(cap_margin)

	var cap_box := VBoxContainer.new()
	cap_box.add_theme_constant_override("separation", 6)
	cap_margin.add_child(cap_box)

	_speaker_label = _make_label(13, TOXIC)
	cap_box.add_child(_speaker_label)

	_body_label = _make_label(16, BONE)
	_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cap_box.add_child(_body_label)

	_hint_label = _make_label(11, GREY)
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint_label.text = "Suivant · Entrée / A / Clic    Passer · Échap / B"
	cap_box.add_child(_hint_label)
	for child: Control in find_children("*", "Control", true, false):
		child.mouse_filter = Control.MOUSE_FILTER_IGNORE

func is_playing() -> bool:
	return _playing

func current_cutscene_id() -> String:
	return str(_def.get("id", ""))

func current_beat_index() -> int:
	return _beat_index

func play_cutscene(cutscene_id: String, hero: Dictionary = {}, anchor_name: String = "", auto_advance: bool = true,
		elapsed_seconds: float = 0.0) -> bool:
	var def := Cutscene.get_cutscene(cutscene_id)
	if def.is_empty():
		return false
	_def = def
	_hero = hero.duplicate(true)
	_anchor_name = anchor_name
	_auto_advance = auto_advance
	_beat_index = -1
	_playing = true
	visible = true
	_title_label.text = str(_def.get("title", cutscene_id)).to_upper()
	if elapsed_seconds <= 0.0:
		step_next()
	else:
		var beats: Array = _def.beats
		for index in range(beats.size()):
			var duration: float = beats[index].duration
			if elapsed_seconds < duration:
				seek_beat(index, minf(1.0, elapsed_seconds / 0.65))
				_elapsed = elapsed_seconds
				return true
			elapsed_seconds -= duration
		finish_now()
	return true

func step_next() -> void:
	if not _playing:
		return
	var beats: Array = _def.get("beats", [])
	_beat_index += 1
	if _beat_index >= beats.size():
		finish_now()
		return
	seek_beat(_beat_index, 0.0)

func seek_beat(index: int, dissolve_progress: float = 0.0) -> void:
	var beats: Array = _def.get("beats", [])
	if index < 0 or index >= beats.size():
		return
	_beat_index = index
	_elapsed = 0.0
	var beat: Dictionary = beats[index]
	var tint_color := _tint_color(str(beat.get("tint", "bone")))
	_apply_panel_style(_frame_box, BG_COLOR, tint_color)
	_apply_panel_style(_caption_box, PANEL_BG, tint_color.lerp(GREY, 0.45))

	var frame_path := str(beat.get("frame", ""))
	if frame_path != "" and ResourceLoader.exists(frame_path):
		_frame_tex.texture = load(frame_path)
		_frame_tex.visible = true
	else:
		_frame_tex.texture = null
		_frame_tex.visible = false

	var speaker := str(beat.get("speaker", ""))
	_speaker_label.visible = speaker != ""
	_speaker_label.text = speaker
	_speaker_label.add_theme_color_override("font_color", _speaker_color(speaker, tint_color))

	_body_label.text = Cutscene.resolve_text(str(beat.get("text", "")), _hero, _anchor_name)
	_update_progress_dots(index, beats.size())

	var dissolve_mode := str(beat.get("dissolve", "glyph_fade"))
	_dissolve_time = 0.65 if dissolve_progress <= 0.0 else maxf(0.0, 0.65 * (1.0 - dissolve_progress))
	_shake_time = 0.42 if bool(beat.get("shake", false)) else 0.0
	_render_dissolve(dissolve_mode, 1.0 - clampf(dissolve_progress, 0.0, 1.0), tint_color)
	_play_cue(str(beat.get("cue", "")))
	beat_changed.emit(index, beat)

func finish_now() -> void:
	if not _playing:
		return
	var id := str(_def.get("id", ""))
	_playing = false
	visible = false
	_frame_tex.position = Vector2.ZERO
	_dissolve_label.modulate.a = 0.0
	_eyes_label.visible = false
	finished.emit(id)

func _process(delta: float) -> void:
	if not _playing:
		return
	var beats: Array = _def.get("beats", [])
	if _beat_index < 0 or _beat_index >= beats.size():
		return
	var beat: Dictionary = beats[_beat_index]
	_elapsed += delta
	if _dissolve_time > 0.0:
		_dissolve_time = maxf(0.0, _dissolve_time - delta)
		var strength := _dissolve_time / 0.65
		_render_dissolve(str(beat.get("dissolve", "glyph_fade")), strength, _tint_color(str(beat.get("tint", "bone"))))
	elif str(beat.get("dissolve", "")) == "blackout":
		_frame_tex.modulate = Color(0.18, 0.06, 0.06, 1.0)
		_eyes_label.visible = true
	else:
		_dissolve_label.modulate.a = 0.0
		_eyes_label.visible = false
		_frame_tex.modulate = Color(1, 1, 1, 1)

	if _shake_time > 0.0:
		_shake_time = maxf(0.0, _shake_time - delta)
		var amp := 5.0 * (_shake_time / 0.42)
		_frame_tex.position = Vector2(_rng.randf_range(-amp, amp), _rng.randf_range(-amp, amp))
	else:
		_frame_tex.position = Vector2.ZERO

	if _auto_advance and _elapsed >= float(beat.get("duration", Cutscene.FALLBACK_DURATION)):
		step_next()

func _gui_input(event: InputEvent) -> void:
	if not _playing:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		step_next()

func _input(event: InputEvent) -> void:
	if not _playing or event.is_echo() or LoadingScreen.is_covering(get_tree()):
		return
	if event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		step_next()
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		finish_now()

func _render_dissolve(mode: String, strength: float, tint_color: Color) -> void:
	_eyes_label.visible = false
	if mode == "none" or strength <= 0.01:
		_dissolve_label.modulate.a = 0.0
		_frame_tex.modulate = Color(1, 1, 1, 1)
		return
	if mode == "blackout":
		_frame_tex.modulate = Color(0.12, 0.04, 0.04, 1.0)
		_dissolve_label.modulate.a = 0.0
		_eyes_label.visible = true
		return
	var color := tint_color
	var density := 0.24 * strength
	if mode == "glyph_corrupt":
		color = RED
		density = 0.36 * strength
		_eyes_label.visible = strength > 0.35
	elif mode == "blood_spread":
		color = RED
		density = 0.30 * strength
	elif mode == "glyph_fade":
		color = tint_color.lerp(BONE, 0.35)
		density = 0.26 * strength
	_dissolve_label.add_theme_color_override("font_color", color)
	_dissolve_label.text = _build_glyph_veil(74, 24, density, mode)
	_dissolve_label.modulate = Color(1, 1, 1, clampf(strength * 0.85, 0.0, 0.85))
	_frame_tex.modulate = Color(1, 1, 1, clampf(1.0 - strength * 0.45, 0.35, 1.0))

func _build_glyph_veil(cols: int, rows: int, density: float, mode: String) -> String:
	var lines: PackedStringArray = []
	for r in range(rows):
		var chars := ""
		var row_bias := float(r) / float(maxi(1, rows - 1)) if mode == "blood_spread" else 0.5
		for _c in range(cols):
			var threshold := density * (0.4 + 1.2 * row_bias) if mode == "blood_spread" else density
			if _rng.randf() < threshold:
				chars += DISSOLVE_GLYPHS[_rng.randi_range(0, DISSOLVE_GLYPHS.length() - 1)]
			else:
				chars += " "
		lines.append(chars)
	return "\n".join(lines)

func _update_progress_dots(current: int, total: int) -> void:
	var parts: PackedStringArray = []
	for i in range(total):
		parts.append("●" if i == current else "○")
	_progress_label.text = " ".join(parts)

func _tint_color(name: String) -> Color:
	match name:
		"toxic": return TOXIC
		"gold": return GOLD
		"red": return RED
		"void": return GREY
		_: return BONE

func _speaker_color(speaker: String, fallback: Color) -> Color:
	var upper := speaker.to_upper()
	if "MEDUSA" in upper:
		return TOXIC
	if "VISION" in upper or "VOIX" in upper:
		return GOLD
	return fallback

func _play_cue(cue_id: String) -> void:
	if cue_id == "" or DisplayServer.get_name() == "headless":
		return
	var audio := get_node_or_null("/root/AudioDirector")
	if audio != null and audio.has_method("play_cue"):
		audio.call("play_cue", cue_id)

func _make_label(size: int, color: Color) -> Label:
	var label := Label.new()
	if _font != null:
		label.add_theme_font_override("font", _font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label

func _apply_panel_style(panel: PanelContainer, bg: Color, border: Color) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(1)
	panel.add_theme_stylebox_override("panel", style)
