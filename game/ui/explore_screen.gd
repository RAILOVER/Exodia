extends Control
## Écran d'exploration : tableau ASCII, cordée, brume et panneau d'actions.
## Lit les instantanés de Session (mode "map"), n'en modifie jamais l'état.
##
## Les actions restent construites par gates.gd (logique unique des
## interactions) : l'écran ne fait que les présenter dans son panneau.

signal command_requested(kind: String, actor: int, fields: Dictionary)

const FONT_PATH := "res://assets/fonts/JetBrainsMono-Bold.ttf"
const RoomView = preload("res://ui/room_view.gd")

const REF := Vector2(1842, 1328)
const SCENE_H := 1280.0
const BAR_H := REF.y - SCENE_H

const BONE := Color(0.886, 0.831, 0.706)
const GREY := Color(0.47, 0.455, 0.424)
const BLOOD := Color(0.47, 0.071, 0.063)
const PANEL_BG := Color(0, 0, 0, 0.84)
const SEL := Color(0.43, 0.078, 0.071)

var _font: FontFile
var _room_view: Control
var _bar: ColorRect
var _bar_line: ColorRect
var _bar_left: Label
var _bar_right: Label
var _whisper: Label
var _context_panel: PanelContainer
var _actions_scroll: ScrollContainer
var _actions_box: VBoxContainer
var _log_label: Label
var _log_panel: PanelContainer

var _state: Dictionary = {}
var _catalog: Dictionary = {}
var _scale := 1.0
var _origin := Vector2.ZERO


func _ready() -> void:
	_font = load(FONT_PATH)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(black)

	_room_view = RoomView.new()
	_room_view.clip_contents = true
	add_child(_room_view)

	_bar = ColorRect.new()
	_bar.color = Color(0.024, 0.02, 0.02)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bar)
	_bar_line = ColorRect.new()
	_bar_line.color = BLOOD
	_bar_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bar_line)

	_bar_left = Label.new()
	_bar_left.add_theme_font_override("font", _font)
	_bar_left.add_theme_color_override("font_color", BONE)
	_bar_left.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_bar_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bar_left)
	_bar_right = Label.new()
	_bar_right.add_theme_font_override("font", _font)
	_bar_right.add_theme_color_override("font_color", GREY)
	_bar_right.text = "Flèches · Marcher    E · Agir    I / Échap · Sac"
	_bar_right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_bar_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bar_right)

	_whisper = Label.new()
	_whisper.add_theme_font_override("font", _font)
	_whisper.add_theme_color_override("font_color", Color("#bd9fc3"))
	_whisper.add_theme_color_override("font_shadow_color", Color("#120c14"))
	_whisper.add_theme_constant_override("shadow_offset_y", 2)
	_whisper.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_whisper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_whisper)

	_log_panel = PanelContainer.new()
	_log_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_log_panel.add_theme_stylebox_override("panel", _panel_style(Color(0, 0, 0, 0.72), Color.TRANSPARENT))
	_log_panel.hide()
	add_child(_log_panel)
	_log_label = Label.new()
	_log_label.add_theme_font_override("font", _font)
	_log_label.add_theme_color_override("font_color", BONE)
	_log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_log_panel.add_child(_log_label)

	_context_panel = PanelContainer.new()
	_context_panel.add_theme_stylebox_override("panel", _panel_style(PANEL_BG, GREY))
	_context_panel.hide()
	add_child(_context_panel)
	_actions_scroll = ScrollContainer.new()
	_actions_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_context_panel.add_child(_actions_scroll)
	_actions_box = VBoxContainer.new()
	_actions_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_actions_scroll.add_child(_actions_box)
	_actions_box.child_entered_tree.connect(_style_action_node)

	resized.connect(_layout)
	_layout()
	if not _state.is_empty():
		show_snapshot(_state, _catalog)


static func _panel_style(background: Color, border: Color) -> StyleBoxFlat:
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = background
	panel_style.border_color = border
	panel_style.set_border_width_all(1)
	panel_style.content_margin_left = 14
	panel_style.content_margin_right = 14
	panel_style.content_margin_top = 10
	panel_style.content_margin_bottom = 10
	return panel_style


func _rp(x: float, y: float) -> Vector2:
	return _origin + Vector2(x, y) * _scale


func _layout() -> void:
	if size.x <= 0.0:
		return
	_scale = minf(size.x / REF.x, size.y / REF.y)
	_origin = Vector2((size.x - REF.x * _scale) / 2.0, (size.y - REF.y * _scale) / 2.0)
	_room_view.position = _rp(0, 0)
	_room_view.size = Vector2(REF.x, SCENE_H) * _scale
	_bar.position = _rp(0, SCENE_H)
	_bar.size = Vector2(REF.x * _scale, BAR_H * _scale + size.y - (_origin.y + REF.y * _scale))
	_bar_line.position = _rp(0, SCENE_H)
	_bar_line.size = Vector2(REF.x * _scale, maxf(1.0, 2.0 * _scale))
	var fs := _font_size(22)
	_bar_left.add_theme_font_size_override("font_size", fs)
	_bar_left.position = _rp(18, SCENE_H + 5)
	_bar_left.size = Vector2(1140, BAR_H - 5.0) * _scale
	_bar_right.add_theme_font_size_override("font_size", fs)
	_bar_right.position = _rp(1170, SCENE_H + 5)
	_bar_right.size = Vector2(REF.x - 1188, BAR_H - 5.0) * _scale
	_whisper.add_theme_font_size_override("font_size", _font_size(26))
	_whisper.position = _rp(0, SCENE_H - 48)
	_whisper.size = Vector2(REF.x, 42) * _scale
	_log_label.add_theme_font_size_override("font_size", _font_size(23))
	_log_panel.position = _rp(24, 24)
	_log_panel.size = Vector2(750 * _scale, 0)
	for child in _actions_box.get_children():
		_style_action_node(child)
	_layout_context()


func _layout_context() -> void:
	var count := _actions_box.get_child_count()
	if count == 0:
		return
	var height := mini(3, count) * (_font_size(26) + 14) + 20
	var width := maxf(270.0, 670 * _scale)
	_context_panel.size = Vector2(width, height)
	_context_panel.position = _rp(24, SCENE_H - 14) - Vector2(0, height)


func _style_action_node(node: Node) -> void:
	if node is Button:
		var button: Button = node
		button.flat = true
		button.add_theme_font_override("font", _font)
		button.add_theme_font_size_override("font_size", _font_size(26))
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		style_action_button(button)


static func style_action_button(button: Button) -> void:
	button.add_theme_color_override("font_color", BONE)
	button.add_theme_color_override("font_hover_color", Color(1, 0.92, 0.8))
	button.add_theme_color_override("font_pressed_color", Color(1, 0.8, 0.6))
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color.TRANSPARENT
	bg.content_margin_left = 6
	bg.content_margin_right = 6
	bg.content_margin_top = 2
	bg.content_margin_bottom = 2
	var hover := bg.duplicate() as StyleBoxFlat
	hover.bg_color = SEL
	button.add_theme_stylebox_override("normal", bg)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	var focus := bg.duplicate() as StyleBoxFlat
	focus.border_color = GREY
	focus.set_border_width_all(1)
	button.add_theme_stylebox_override("focus", focus)


func _font_size(ref_px: float) -> int:
	return maxi(8, int(ref_px * _scale))


func show_snapshot(snapshot: Dictionary, catalog: Dictionary) -> void:
	_state = snapshot
	_catalog = catalog
	if _state.get("mode") != "map":
		visible = false
		return
	visible = true
	if _bar_left == null:
		return
	var leader: int = _state.leader
	var map: Dictionary = _catalog.rooms[_state.map]
	var mist: Dictionary = _state.get("mist", {})
	var stats := PackedStringArray()
	for hero: Dictionary in _state.party:
		stats.append("%s%s · PV %d · Hum %d" % [
			"› " if hero.slot == leader else "", str(hero.name).left(9), hero.hp, hero.humanism])
	_bar_left.text = "  /  ".join(stats)
	_whisper.text = mist.get("whisper", "")
	_layout()
	_room_view.show_room(_state, map)


func set_log_lines(lines: Array[String]) -> void:
	if _log_label != null:
		_log_label.text = "\n".join(lines)
		_log_panel.visible = not lines.is_empty()
		_log_panel.size.y = 0


func finish_context(primary_tile: Array) -> void:
	_context_panel.visible = _actions_box.get_child_count() > 0
	_room_view.set_primary_tile(primary_tile)
	_layout_context()


func actions_container() -> VBoxContainer:
	return _actions_box
