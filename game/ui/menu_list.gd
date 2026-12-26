extends VBoxContainer

signal activated(index: int)

const FONT_PATH := "res://assets/fonts/JetBrainsMono-Bold.ttf"
const BONE := Color(0.886, 0.831, 0.706)
const GREY := Color(0.47, 0.455, 0.424)
const SEL := Color(0.43, 0.078, 0.071)

var font_size := 22
var selected_index := 0

var _entries: Array[String] = []
var _buttons: Array[Button] = []
var _font: FontFile


func _ready() -> void:
	_font = load(FONT_PATH)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 4)
	_rebuild_rows()


func set_entries(labels: Array[String]) -> void:
	_entries = labels.duplicate()
	selected_index = 0 if not _entries.is_empty() else -1
	_rebuild_rows()


func get_entries() -> Array[String]:
	return _entries.duplicate()


func _unhandled_key_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _entries.is_empty():
		return
	if event.is_action_pressed("ui_up"):
		_move_selection(-1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_down"):
		_move_selection(1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_accept"):
		_activate_selected()
		get_viewport().set_input_as_handled()


func _move_selection(offset: int) -> void:
	if _entries.is_empty():
		return
	_set_selected(posmod(selected_index + offset, _entries.size()), true)


func _set_selected(index: int, play_sound: bool) -> void:
	if index < 0 or index >= _entries.size():
		return
	var changed := selected_index != index
	selected_index = index
	_style_rows()
	if changed and play_sound:
		_play_select_cue()


func _activate_selected() -> void:
	if selected_index < 0 or selected_index >= _entries.size():
		return
	_play_select_cue()
	activated.emit(selected_index)


func _on_row_hovered(index: int) -> void:
	_set_selected(index, true)


func _on_row_pressed(index: int) -> void:
	_set_selected(index, false)
	_activate_selected()


func _rebuild_rows() -> void:
	for button: Button in _buttons:
		button.queue_free()
	_buttons.clear()
	for index in _entries.size():
		var button := Button.new()
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_filter = Control.MOUSE_FILTER_STOP
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = font_size * 1.8
		button.pressed.connect(_on_row_pressed.bind(index))
		button.mouse_entered.connect(_on_row_hovered.bind(index))
		add_child(button)
		_buttons.append(button)
	_style_rows()


func _style_rows() -> void:
	for index in _buttons.size():
		var button: Button = _buttons[index]
		var selected := index == selected_index
		button.text = ("▶ " if selected else "") + _entries[index]
		if _font != null:
			button.add_theme_font_override("font", _font)
		button.add_theme_font_size_override("font_size", font_size)
		button.add_theme_color_override("font_color", BONE if selected else GREY)
		button.add_theme_color_override("font_hover_color", BONE)
		button.add_theme_color_override("font_pressed_color", BONE)
		button.add_theme_stylebox_override("normal", _row_style(SEL if selected else Color(0, 0, 0, 0)))
		button.add_theme_stylebox_override("hover", _row_style(SEL))
		button.add_theme_stylebox_override("pressed", _row_style(SEL))
		button.add_theme_stylebox_override("focus", _row_style(Color(0, 0, 0, 0)))


func _row_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 3
	style.content_margin_bottom = 3
	return style


func _play_select_cue() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if get_tree() == null or get_tree().root == null:
		return
	var audio := get_tree().root.get_node_or_null("AudioDirector")
	if audio != null and audio.has_method("play_cue"):
		audio.call("play_cue", "ui_select")
