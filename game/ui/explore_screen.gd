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
const BAR_H := 48.0
const PANEL_X := 1330.0

const BONE := Color(0.886, 0.831, 0.706)
const GREY := Color(0.47, 0.455, 0.424)
const BLOOD := Color(0.47, 0.071, 0.063)
const PANEL_BG := Color(0, 0, 0, 0.78)

var _font: FontFile
var _room_view: Control
var _bar: ColorRect
var _bar_line: ColorRect
var _bar_left: Label
var _bar_right: Label
var _whisper: Label
var _actions_panel: PanelContainer
var _actions_scroll: ScrollContainer
var _actions_box: VBoxContainer
var _log_label: Label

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
	_bar_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bar_left)
	_bar_right = Label.new()
	_bar_right.add_theme_font_override("font", _font)
	_bar_right.add_theme_color_override("font_color", GREY)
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

	_log_label = Label.new()
	_log_label.add_theme_font_override("font", _font)
	_log_label.add_theme_color_override("font_color", BONE)
	_log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_log_label)

	_actions_panel = PanelContainer.new()
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = PANEL_BG
	panel_style.border_color = GREY
	panel_style.set_border_width_all(1)
	panel_style.content_margin_left = 14
	panel_style.content_margin_right = 14
	panel_style.content_margin_top = 10
	panel_style.content_margin_bottom = 10
	_actions_panel.add_theme_stylebox_override("panel", panel_style)
	add_child(_actions_panel)
	_actions_scroll = ScrollContainer.new()
	_actions_panel.add_child(_actions_scroll)
	_actions_box = VBoxContainer.new()
	_actions_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_actions_scroll.add_child(_actions_box)
	# les boutons sont construits par gates.gd — on les style a leur arrivee
	# pour qu'ils portent l'esthetique ossuaire quelle que soit leur origine
	_actions_box.child_entered_tree.connect(_style_action_node)

	resized.connect(_layout)
	_layout()
	if not _state.is_empty():
		show_snapshot(_state, _catalog)


func _rp(x: float, y: float) -> Vector2:
	return _origin + Vector2(x, y) * _scale


func _layout() -> void:
	if size.x <= 0.0:
		return
	_scale = minf(size.x / REF.x, size.y / REF.y)
	_origin = Vector2((size.x - REF.x * _scale) / 2.0, (size.y - REF.y * _scale) / 2.0)
	_room_view.position = _rp(0, 0)
	_room_view.size = Vector2(PANEL_X - 8.0, SCENE_H) * _scale
	_bar.position = _rp(0, SCENE_H)
	_bar.size = Vector2(REF.x * _scale, BAR_H * _scale + size.y - (_origin.y + REF.y * _scale))
	_bar_line.position = _rp(0, SCENE_H)
	_bar_line.size = Vector2(REF.x * _scale, maxf(1.0, 2.0 * _scale))
	var fs := _font_size(20)
	_bar_left.add_theme_font_size_override("font_size", fs)
	_bar_left.position = _rp(18, SCENE_H + 10)
	_bar_right.add_theme_font_size_override("font_size", fs)
	_bar_right.position = _rp(REF.x - 560, SCENE_H + 10)
	# panneau d'actions a droite, sur la zone sombre du tableau — taille fixe,
	# le defilement prend le relais quand les actions sont nombreuses
	_actions_panel.position = _rp(PANEL_X, 60)
	_actions_panel.size = Vector2(460, 1080) * _scale
	_whisper.add_theme_font_size_override("font_size", _font_size(26))
	_whisper.position = _rp(0, 1120)
	_whisper.size = Vector2(1330, 48) * _scale
	_log_label.add_theme_font_size_override("font_size", _font_size(15))
	_log_label.position = _rp(24, 24)
	_log_label.size = Vector2(900, 260) * _scale


func _style_action_node(node: Node) -> void:
	if node is Button:
		var button: Button = node
		button.flat = true
		button.add_theme_font_override("font", _font)
		button.add_theme_font_size_override("font_size", _font_size(16))
		button.add_theme_color_override("font_color", BONE)
		button.add_theme_color_override("font_hover_color", Color(1, 0.92, 0.8))
		button.add_theme_color_override("font_pressed_color", Color(1, 0.8, 0.6))
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color(0, 0, 0, 0)
		var hover := StyleBoxFlat.new()
		hover.bg_color = Color(0.43, 0.078, 0.071, 0.85)
		button.add_theme_stylebox_override("normal", bg)
		button.add_theme_stylebox_override("hover", hover)
		button.add_theme_stylebox_override("pressed", hover)
		button.add_theme_stylebox_override("focus", bg)
	elif node is Label:
		var label: Label = node
		label.add_theme_font_override("font", _font)
		label.add_theme_font_size_override("font_size", _font_size(16))
		label.add_theme_color_override("font_color", GREY)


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
	var torch_times := PackedStringArray()
	var lantern_times := PackedStringArray()
	for equipment: Dictionary in mist.get("portable", []):
		if equipment.torch_lit: torch_times.append(str(equipment.torch_ticks))
		if equipment.lantern_ticks > 0: lantern_times.append(str(equipment.lantern_ticks))
	for lantern: Dictionary in mist.get("ground_lanterns", []):
		if lantern.ticks > 0: lantern_times.append("%d (sol)" % lantern.ticks)
	_bar_left.text = "%s  ·  %s  ·  Torches (%s)  ·  Lanternes (%s)  ·  Tics %d" % [
		str(map.name).to_upper(), _state.party[leader].name, "—" if torch_times.is_empty() else "/".join(torch_times),
		"—" if lantern_times.is_empty() else "/".join(lantern_times), mist.get("tick", 0)]
	_whisper.text = mist.get("whisper", "")
	_bar_right.text = "flèches : marcher · clic : agir · Échap : menu"
	_layout()
	_room_view.show_room(_state, map)


func set_log_lines(lines: Array[String]) -> void:
	if _log_label != null:
		_log_label.text = "\n".join(lines)


func actions_container() -> VBoxContainer:
	return _actions_box
