extends VBoxContainer

signal activated(index: int)
signal selection_changed(index: int)

const ThemeStyle = preload("res://ui/theme/exodia_theme.gd")
const SettingsStore = preload("res://ui/menus/settings_store.gd")
const Hud = preload("res://ui/hud_icons.gd")

var font_size := 22
var selected_index := 0:
	set(index):
		if selected_index == index:
			return
		selected_index = index
		_style_rows()
		_reveal_selected()
		selection_changed.emit(index)

var _entries: Array[String] = []
var _icons: Array[String] = []
var _enabled: Array[bool] = []
var _buttons: Array[Button] = []
var _stick_directions: Dictionary = {}
var _normal_style := ThemeStyle.button_style(Color.TRANSPARENT)
var _selected_style := _accent_style(ThemeStyle.SEL)
var _pressed_style := _accent_style(ThemeStyle.BLOOD_DARK)


func _ready() -> void:
	SettingsStore.ensure_menu_gamepad_bindings()
	theme = ThemeStyle.load_theme()
	focus_mode = Control.FOCUS_ALL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 4)
	_rebuild_rows()


func set_entries(labels: Array[String], icons: Array[String] = []) -> void:
	_entries = labels.duplicate()
	_icons = icons.duplicate()
	_enabled.resize(_entries.size())
	_enabled.fill(true)
	if is_node_ready():
		_rebuild_rows()
	selected_index = 0 if not _entries.is_empty() else -1


func get_entries() -> Array[String]:
	return _entries.duplicate()


func set_entry_enabled(index: int, enabled: bool) -> void:
	if index < 0 or index >= _enabled.size() or _enabled[index] == enabled:
		return
	_enabled[index] = enabled
	if not enabled and selected_index == index:
		_move_selection(1, false)
	elif enabled and not is_entry_enabled(selected_index):
		_set_selected(index, false)
	_style_rows()


func is_entry_enabled(index: int) -> bool:
	return index >= 0 and index < _enabled.size() and _enabled[index]


func _unhandled_key_input(event: InputEvent) -> void:
	_handle_navigation(event)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion:
		_handle_navigation(event)


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey:
		_handle_navigation(event)


func _handle_navigation(event: InputEvent) -> void:
	if not is_visible_in_tree() or _entries.is_empty():
		return
	if event is InputEventJoypadMotion and event.axis == JOY_AXIS_LEFT_Y:
		var direction := 0 if absf(event.axis_value) < 0.5 else int(signf(event.axis_value))
		var previous := int(_stick_directions.get(event.device, 0))
		_stick_directions[event.device] = direction
		if direction != 0:
			get_viewport().set_input_as_handled()
			if direction != previous:
				_move_selection(direction)
		return
	if event.is_action_pressed("ui_up", true):
		get_viewport().set_input_as_handled()
		_move_selection(-1)
	elif event.is_action_pressed("ui_down", true):
		get_viewport().set_input_as_handled()
		_move_selection(1)
	elif event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_activate_selected()


func _move_selection(offset: int, play_sound := true) -> void:
	var start := selected_index if selected_index >= 0 else (-1 if offset > 0 else 0)
	for step in range(1, _entries.size() + 1):
		var index := posmod(start + step * offset, _entries.size())
		if is_entry_enabled(index):
			_set_selected(index, play_sound)
			return
	selected_index = -1


func _reveal_selected() -> void:
	if selected_index < 0 or selected_index >= _buttons.size() or not is_visible_in_tree():
		return
	var ancestor := get_parent()
	while ancestor != null:
		if ancestor is ScrollContainer:
			ancestor.ensure_control_visible(_buttons[selected_index])
			return
		ancestor = ancestor.get_parent()


func _set_selected(index: int, play_sound: bool) -> void:
	if not is_entry_enabled(index) or index == selected_index:
		return
	if play_sound:
		ThemeStyle.play_cue(self, "ui_select")
	selected_index = index


func _activate_selected() -> void:
	if not is_entry_enabled(selected_index):
		return
	ThemeStyle.play_cue(self, "ui_select")
	activated.emit(selected_index)


func _on_row_hovered(index: int) -> void:
	_set_selected(index, true)


func _on_row_pressed(index: int) -> void:
	if not is_entry_enabled(index):
		return
	_set_selected(index, false)
	if selected_index == index:
		_activate_selected()


func _rebuild_rows() -> void:
	for button: Button in _buttons:
		remove_child(button)
		button.queue_free()
	_buttons.clear()
	for index in _entries.size():
		var button := Button.new()
		button.text = _entries[index]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_filter = Control.MOUSE_FILTER_STOP
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = font_size * 1.8
		if index < _icons.size():
			Hud.button(button, _icons[index], _entries[index], font_size + 5)
		button.add_theme_font_size_override("font_size", font_size)
		button.add_theme_color_override("font_disabled_color", ThemeStyle.DIM)
		button.pressed.connect(_on_row_pressed.bind(index))
		button.mouse_entered.connect(_on_row_hovered.bind(index))
		add_child(button)
		_buttons.append(button)
	_style_rows()


func _style_rows() -> void:
	for index in _buttons.size():
		var button: Button = _buttons[index]
		var selected := index == selected_index
		button.disabled = not is_entry_enabled(index)
		button.add_theme_color_override("font_color", ThemeStyle.BONE if selected else ThemeStyle.GREY)
		button.add_theme_stylebox_override("normal", _selected_style if selected else _normal_style)
		button.add_theme_stylebox_override("hover", _selected_style)
		button.add_theme_stylebox_override("pressed", _pressed_style)


static func _accent_style(background: Color) -> StyleBoxFlat:
	var style := ThemeStyle.button_style(background)
	style.border_color = ThemeStyle.RED
	style.set_border_width_all(0)
	style.border_width_left = 2
	return style
