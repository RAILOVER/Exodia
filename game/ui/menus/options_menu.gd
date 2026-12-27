extends "res://ui/menus/menu_overlay.gd"

const ACTIONS := {
	"move_up": "Haut", "move_down": "Bas", "move_left": "Gauche", "move_right": "Droite",
	"ui_accept": "Confirmer", "ui_cancel": "Annuler",
}

var settings: Settings
var _sliders: Dictionary = {}
var _key_buttons: Dictionary = {}
var _display_mode: OptionButton
var _scale: OptionButton
var _text_speed: OptionButton
var _flicker: CheckBox
var _notice: Label
var _capture := ""


func _frame_width() -> float:
	return 940.0


func _build() -> void:
	if settings == null:
		settings = Settings.new()
		settings.load_settings()
	make_sections("Options", "Audio  /  Affichage  /  Accessibilité  /  Contrôles")
	var layout := HBoxContainer.new()
	layout.add_theme_constant_override("separation", 12)
	body.add_child(layout)
	var preferences := VBoxContainer.new()
	preferences.add_theme_constant_override("separation", 12)
	preferences.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_child(preferences)
	var audio := _section(preferences, "AUDIO")
	for pair: Array in [["master_volume", "Volume principal"], ["music_volume", "Musique"], ["sfx_volume", "Effets"]]:
		var row := _row(audio, pair[1])
		var slider := HSlider.new()
		slider.max_value = 100
		slider.step = 1
		slider.custom_minimum_size = Vector2(120, 28)
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(slider)
		watch_focus(slider)
		var value := make_label("", Style.BONE, 16)
		value.custom_minimum_size.x = 56
		value.size_flags_horizontal = Control.SIZE_SHRINK_END
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(value)
		_sliders[pair[0]] = [slider, value]
		slider.value_changed.connect(_volume_changed.bind(pair[0], value))
	var display := _section(preferences, "AFFICHAGE")
	_display_mode = _option(display, "Mode", ["Fenêtré", "Plein écran"])
	_display_mode.item_selected.connect(func(index: int) -> void: _change("fullscreen", index == 1))
	_scale = _option(display, "Échelle de résolution", ["75 %", "100 %", "125 %", "150 %"])
	_scale.item_selected.connect(func(index: int) -> void: _change("resolution_scale", Settings.RESOLUTION_SCALES[index]))
	var game := _section(preferences, "JEU & ACCESSIBILITÉ")
	_text_speed = _option(game, "Vitesse du texte", ["Lent", "Normal", "Rapide", "Instantané"])
	_text_speed.item_selected.connect(func(index: int) -> void: _change("text_speed", Settings.TEXT_SPEEDS[index]))
	_flicker = CheckBox.new()
	_flicker.text = "Scintillement"
	Hud.button(_flicker, "light", "Scintillement réduit", 22)
	game.add_child(_flicker)
	watch_focus(_flicker)
	_flicker.toggled.connect(func(enabled: bool) -> void: _change("reduced_flicker", enabled))
	var controls := _section(layout, "CONTRÔLES")
	for action: String in ACTIONS:
		var row := _row(controls, ACTIONS[action])
		_key_buttons[action] = make_button(row, "", _begin_capture.bind(action))
		Hud.button(_key_buttons[action], "settings", ACTIONS[action], 22)
	var reset := make_button(footer, "Réinitialiser", _reset)
	Hud.button(reset, "settings", "Réinitialiser", 22)
	_notice = make_label("", Style.RED, 15)
	footer.move_child(reset, 0)
	footer.add_child(_notice)
	footer.move_child(_notice, 0)
	make_back_button()
	_refresh()


func _section(parent: Control, title: String) -> VBoxContainer:
	var section := make_panel(parent)
	section.add_child(make_label(title, Style.GREY, 15))
	return section


func _row(parent: Control, title: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	row.add_child(make_label(title))
	return row


func _option(parent: Control, title: String, labels: Array[String]) -> OptionButton:
	var row := _row(parent, title)
	var item := OptionButton.new()
	for entry: String in labels:
		item.add_item(entry)
	row.add_child(item)
	watch_focus(item)
	return item


func _volume_changed(amount: float, key: String, value: Label) -> void:
	value.text = "%d %%" % int(amount)
	_change(key, amount / 100.0)


func _change(key: String, value: Variant) -> void:
	settings.set_value(key, value)
	settings.apply_all(get_tree())
	_save()


func _save() -> void:
	_notice.text = "" if settings.save_settings() == OK else "Impossible d’enregistrer les options."


func _refresh() -> void:
	for key: String in _sliders:
		var amount := int(round(float(settings.get_value(key)) * 100.0))
		_sliders[key][0].set_value_no_signal(amount)
		_sliders[key][1].text = "%d %%" % amount
	_display_mode.select(int(settings.get_value("fullscreen")))
	_scale.select(Settings.RESOLUTION_SCALES.find(settings.get_value("resolution_scale")))
	_text_speed.select(Settings.TEXT_SPEEDS.find(settings.get_value("text_speed")))
	_flicker.set_pressed_no_signal(settings.get_value("reduced_flicker"))
	for action: String in _key_buttons:
		var key := int(settings.get_value("keybinds").get(action, KEY_NONE))
		if key == KEY_NONE:
			key = int(Settings.MOVEMENT_KEYS.get(action, KEY_ENTER if action == "ui_accept" else KEY_ESCAPE))
		_key_buttons[action].text = _key_name(key)


func _begin_capture(action: String) -> void:
	_capture = action
	_refresh()
	_key_buttons[action].text = "…"
	_key_buttons[action].grab_focus()


func _input(event: InputEvent) -> void:
	if _capture.is_empty() or not is_visible_in_tree():
		return
	if event is InputEventKey and event.pressed:
		get_viewport().set_input_as_handled()
		if event.echo:
			return
		if event.keycode == KEY_ESCAPE:
			Style.play_cue(self, "ui_back")
		elif event.keycode != KEY_NONE:
			settings.rebind_action(_capture, event.keycode)
			_save()
		_capture = ""
		_refresh()


func _back() -> void:
	if not _capture.is_empty():
		_capture = ""
		_refresh()
		Style.play_cue(self, "ui_back")
	else:
		super._back()


func _reset() -> void:
	_capture = ""
	settings.reset_defaults()
	settings.apply_all(get_tree())
	_refresh()
	_save()


static func _key_name(key: Key) -> String:
	var labels := {
		KEY_UP: "Flèche haut", KEY_DOWN: "Flèche bas", KEY_LEFT: "Flèche gauche",
		KEY_RIGHT: "Flèche droite", KEY_ENTER: "Entrée", KEY_ESCAPE: "Échap",
		KEY_SPACE: "Espace", KEY_BACKSPACE: "Retour arrière", KEY_DELETE: "Suppr.",
		KEY_SHIFT: "Maj", KEY_CTRL: "Ctrl",
	}
	return labels.get(key, OS.get_keycode_string(key))
