extends RefCounted

const ThemeStyle = preload("res://ui/theme/exodia_theme.gd")

const DEFAULT_PATH := "user://settings.cfg"
const RESOLUTION_SCALES := [0.75, 1.0, 1.25, 1.5]
const TEXT_SPEEDS := ["lent", "normal", "rapide", "instantane"]
const TEXT_SPEED_META := &"exodia_text_speed"
const MOVEMENT_KEYS := {"move_up": KEY_UP, "move_down": KEY_DOWN, "move_left": KEY_LEFT, "move_right": KEY_RIGHT}
const MOVEMENT_PHYSICAL_KEYS := {"move_up": KEY_W, "move_down": KEY_S, "move_left": KEY_A, "move_right": KEY_D}
const MOVEMENT_BUTTONS := {
	"move_up": JOY_BUTTON_DPAD_UP, "move_down": JOY_BUTTON_DPAD_DOWN,
	"move_left": JOY_BUTTON_DPAD_LEFT, "move_right": JOY_BUTTON_DPAD_RIGHT,
}
const REBINDABLE_ACTIONS := ["move_up", "move_down", "move_left", "move_right", "ui_accept", "ui_cancel"]
const DEFAULTS := {
	"master_volume": 1.0, "music_volume": 0.85, "sfx_volume": 1.0,
	"fullscreen": false, "resolution_scale": 1.0, "text_speed": "normal",
	"reduced_flicker": false, "keybinds": {},
}

static var _default_keys: Dictionary = {}

var config_path: String
var _values: Dictionary = DEFAULTS.duplicate(true)


func _init(path := DEFAULT_PATH) -> void:
	config_path = path


func load_settings() -> Error:
	reset_defaults()
	var config := ConfigFile.new()
	var error := config.load(config_path)
	if error != OK:
		return error
	for key: String in DEFAULTS:
		if config.has_section_key("settings", key):
			set_value(key, config.get_value("settings", key))
	return OK


func save_settings() -> Error:
	var config := ConfigFile.new()
	for key: String in _values:
		config.set_value("settings", key, _values[key])
	return config.save(config_path)


func apply_all(tree: SceneTree = null) -> void:
	ensure_menu_gamepad_bindings()
	_apply_volume("Master", _values.master_volume)
	for bus: String in ["Music", "Ambience"]:
		_apply_volume(bus, _values.music_volume)
	for bus: String in ["SFX", "Voice"]:
		_apply_volume(bus, _values.sfx_volume)
	for action: String in REBINDABLE_ACTIONS:
		_apply_key_binding(action)
	if tree == null:
		tree = Engine.get_main_loop() as SceneTree
	if tree != null:
		tree.root.set_meta(ThemeStyle.REDUCED_FLICKER_META, _values.reduced_flicker)
		tree.root.set_meta(TEXT_SPEED_META, _values.text_speed)
		if DisplayServer.get_name() != "headless":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if _values.fullscreen
				else DisplayServer.WINDOW_MODE_WINDOWED)
			tree.root.content_scale_factor = _values.resolution_scale


func reset_defaults() -> void:
	_values = DEFAULTS.duplicate(true)


func get_value(key: String, default: Variant = null) -> Variant:
	var value: Variant = _values.get(key, default)
	if key == "keybinds":
		return value.duplicate()
	return value


func set_value(key: String, value: Variant) -> void:
	match key:
		"master_volume", "music_volume", "sfx_volume":
			if (value is float or value is int) and is_finite(float(value)):
				_values[key] = clampf(float(value), 0.0, 1.0)
		"fullscreen", "reduced_flicker":
			if value is bool:
				_values[key] = value
		"resolution_scale":
			if (value is float or value is int) and float(value) in RESOLUTION_SCALES:
				_values[key] = float(value)
		"text_speed":
			if value is String and value in TEXT_SPEEDS:
				_values[key] = value
		"keybinds":
			if value is Dictionary:
				_values.keybinds = {}
				for action: String in REBINDABLE_ACTIONS:
					var keycode: Variant = value.get(action)
					if keycode is int and _is_valid_key(keycode):
						_values.keybinds[action] = keycode


func rebind_action(action: String, keycode: Key) -> void:
	if action not in REBINDABLE_ACTIONS or not _is_valid_key(keycode):
		return
	_values.keybinds[action] = keycode
	_apply_key_binding(action)


static func _is_valid_key(keycode: int) -> bool:
	return keycode > KEY_NONE and not OS.get_keycode_string(keycode).is_empty()


static func _apply_volume(bus: String, level: float) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index >= 0:
		AudioServer.set_bus_volume_db(index, linear_to_db(level) if level > 0.0 else -80.0)
		AudioServer.set_bus_mute(index, level == 0.0)


static func ensure_menu_gamepad_bindings() -> void:
	for binding: Array in [[&"ui_accept", JOY_BUTTON_A], [&"ui_cancel", JOY_BUTTON_B]]:
		var event := _joy_button_event(binding[1])
		if not InputMap.action_has_event(binding[0], event):
			InputMap.action_add_event(binding[0], event)


func _apply_key_binding(action: String) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
		if MOVEMENT_KEYS.has(action):
			InputMap.action_add_event(action, _key_event(MOVEMENT_KEYS[action]))
			var physical := InputEventKey.new()
			physical.physical_keycode = MOVEMENT_PHYSICAL_KEYS[action]
			InputMap.action_add_event(action, physical)
			InputMap.action_add_event(action, _joy_button_event(MOVEMENT_BUTTONS[action]))
			var stick := InputEventJoypadMotion.new()
			stick.device = -1
			stick.axis = JOY_AXIS_LEFT_Y if action in ["move_up", "move_down"] else JOY_AXIS_LEFT_X
			stick.axis_value = -1.0 if action in ["move_up", "move_left"] else 1.0
			InputMap.action_add_event(action, stick)
	if not _default_keys.has(action):
		var defaults: Array[InputEventKey] = []
		for event: InputEvent in InputMap.action_get_events(action):
			if event is InputEventKey:
				defaults.append(event)
		_default_keys[action] = defaults
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventKey:
			InputMap.action_erase_event(action, event)
	if _values.keybinds.has(action):
		InputMap.action_add_event(action, _key_event(_values.keybinds[action]))
	else:
		for event: InputEventKey in _default_keys[action]:
			InputMap.action_add_event(action, event)


static func _key_event(keycode: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = keycode
	return event


static func _joy_button_event(button_index: JoyButton) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.device = -1
	event.button_index = button_index
	return event
