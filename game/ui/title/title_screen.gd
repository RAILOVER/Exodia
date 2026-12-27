extends Control

const MenuList = preload("res://ui/menu_list.gd")
const GatesScene = preload("res://gameplay/gates.tscn")
const Style = preload("res://ui/theme/exodia_theme.gd")
const SettingsStore = preload("res://ui/menus/settings_store.gd")
const SaveSlots = preload("res://ui/menus/save_slots.gd")
const OptionsMenu = preload("res://ui/menus/options_menu.gd")
const SaveLoadMenu = preload("res://ui/menus/save_load_menu.gd")
const CreditsMenu = preload("res://ui/menus/credits_menu.gd")
const LoadingScreen = preload("res://ui/loading/loading_screen.gd")

const REF := Vector2(1920, 1080)
const BASE_BRIGHTNESS := 0.45
const MIST_GLYPHS := "·∘:~░"
const EMBLEM_PATH := "res://assets/baked/branding/emblem_a.png"
const WORDMARK_PATH := "res://assets/baked/branding/wordmark.png"
const JESTER_PATH := "res://assets/baked/branding/jester_shadow.png"
const JESTER_PERIOD := 12.0
const JESTER_CROSSING := 3.6
const JESTER_DELAY := 1.5
const FOG := Color(0.47, 0.43, 0.5)

var _background: TextureRect
var _mist: Control
var _fog: GradientTexture2D
var _jester: TextureRect
var _emblem: TextureRect
var _wordmark: TextureRect
var _menu_panel: Panel
var _menu: MenuList
var _settings := SettingsStore.new()
var _slots := SaveSlots.new()
var _overlay: Control
var _footer: Label
var _scale := 1.0
var _origin := Vector2.ZERO
var _elapsed := 0.0


func _ready() -> void:
	theme = Style.load_theme()
	_settings.load_settings()
	_settings.apply_all(get_tree())
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_background()
	_build_logo()
	_build_menu()
	resized.connect(_layout)
	_layout()
	Style.fade_in(self)
	Style.play_cue(self, "amb_creation")


func _process(delta: float) -> void:
	if _settings.get_value("reduced_flicker"):
		_background.modulate = Color(BASE_BRIGHTNESS, BASE_BRIGHTNESS, BASE_BRIGHTNESS)
		_jester.hide()
		return
	_elapsed += delta
	var light := BASE_BRIGHTNESS + sin(_elapsed * 1.2) * 0.014 + sin(_elapsed * 7.0) * 0.004
	_background.modulate = Color(light, light, light)
	_mist.queue_redraw()
	_move_jester()


func _move_jester() -> void:
	var time := fposmod(_elapsed - JESTER_DELAY, JESTER_PERIOD)
	_jester.visible = _elapsed >= JESTER_DELAY and time < JESTER_CROSSING
	if not _jester.visible:
		return
	var progress := time / JESTER_CROSSING
	var width := _jester.size.x
	# il regarde vers la droite : il traverse de gauche à droite en sautillant
	_jester.position = Vector2(lerpf(-width, size.x, progress),
		_origin.y + (330 - absf(sin(time * 5.0)) * 26.0) * _scale)
	_jester.modulate.a = 0.72 * minf(1.0, sin(progress * PI) * 2.0)


func _build_background() -> void:
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(black)

	_background = TextureRect.new()
	_background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_background.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_background.texture = load("res://assets/baked/explore/courtyard.png")
	_background.modulate = Color(BASE_BRIGHTNESS, BASE_BRIGHTNESS, BASE_BRIGHTNESS, 1.0)
	_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_background)

	var falloff := Gradient.new()
	falloff.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	_fog = GradientTexture2D.new()
	_fog.gradient = falloff
	_fog.fill = GradientTexture2D.FILL_RADIAL
	_fog.fill_from = Vector2(0.5, 0.5)
	_fog.fill_to = Vector2(1.0, 0.5)

	_mist = Control.new()
	_mist.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mist.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mist.draw.connect(_draw_mist)
	add_child(_mist)

	var vignette := TextureRect.new()
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0.85)])
	gradient.offsets = PackedFloat32Array([0.0, 1.0])
	var radial := GradientTexture2D.new()
	radial.gradient = gradient
	radial.fill = GradientTexture2D.FILL_RADIAL
	radial.fill_from = Vector2(0.5, 0.5)
	radial.fill_to = Vector2(1.0, 0.5)
	radial.width = 1024
	radial.height = 1024
	vignette.texture = radial
	vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vignette.stretch_mode = TextureRect.STRETCH_SCALE
	vignette.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vignette)


func _draw_mist() -> void:
	for index in range(14):
		var cloud := Vector2(560 + (index % 4) * 130, 150 + (index % 3) * 45) * _scale
		var span := _mist.size.x + cloud.x
		var speed := (14.0 + (index % 5) * 7.0) * (1.0 if index % 2 == 0 else -1.0)
		var x := fposmod(index * 397.0 + _elapsed * speed, span) - cloud.x
		var y := _mist.size.y * (0.62 + (index % 5) * 0.085) + sin(_elapsed * 0.4 + index) * 18.0
		_mist.draw_texture_rect(_fog, Rect2(Vector2(x, y - cloud.y / 2.0), cloud), false, Color(FOG, 0.11))
	var width := _mist.size.x + 48.0
	for index in range(105):
		var lane := index % 5
		var x := fposmod(index * 71.31 + _elapsed * (9.0 + lane * 3.0), width) - 24.0
		var y := _mist.size.y * (0.52 + (lane * 0.085)) + sin(x * 0.02 + index) * 14.0
		var alpha := 0.13 + 0.08 * sin(index * 2.83)
		var glyph: String = MIST_GLYPHS[index % MIST_GLYPHS.length()]
		_mist.draw_string(theme.default_font, Vector2(x, y), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1,
			maxi(10, int(19 * _scale)), Color(Style.BONE, alpha))


func _build_logo() -> void:
	_jester = _art(JESTER_PATH)
	_jester.hide()
	_emblem = _art(EMBLEM_PATH)
	_wordmark = _art(WORDMARK_PATH)
	_footer = _label("v%s" % ProjectSettings.get_setting("application/config/version"), Style.GREY, 16,
		HORIZONTAL_ALIGNMENT_RIGHT)
	_footer.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	add_child(_footer)


func _art(path: String) -> TextureRect:
	var art := TextureRect.new()
	art.texture = load(path)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(art)
	return art


func _build_menu() -> void:
	_menu_panel = Panel.new()
	_menu_panel.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_menu_panel)

	_menu = MenuList.new()
	_menu.font_size = 26
	_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu.set_entries(["Continuer", "Jouer", "Charger", "Co-op", "Options", "Crédits", "Quitter"],
		["lantern", "attack", "save", "interpose", "settings", "journal", "quit"])
	_menu.activated.connect(_on_menu_activated)
	_menu_panel.add_child(_menu)
	_menu.set_entry_enabled(0, _slots.has_any_save())
	_menu.selected_index = 0
	_menu.grab_focus()


func _label(text: String, color: Color, ref_size: float, alignment: HorizontalAlignment) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = alignment
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", maxi(9, int(round(ref_size * _scale))))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _rp(x: float, y: float) -> Vector2:
	return _origin + Vector2(x, y) * _scale


func _layout() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	_scale = minf(size.x / REF.x, size.y / REF.y)
	_origin = Vector2((size.x - REF.x * _scale) / 2.0, (size.y - REF.y * _scale) / 2.0)
	if _emblem == null:
		return
	_emblem.position = _rp(110, 24)
	_emblem.size = Vector2(_emblem.texture.get_size()) * _scale
	_wordmark.position = Vector2(_rp(500, 844).x - _wordmark.texture.get_width() * _scale / 2.0, _rp(500, 844).y)
	_wordmark.size = Vector2(_wordmark.texture.get_size()) * _scale
	_jester.size = Vector2(_jester.texture.get_size()) * 0.9 * _scale
	_menu_panel.position = _rp(1150, 330)
	var menu_font_size: int = maxi(9, int(round(26 * _scale)))
	_menu.font_size = menu_font_size
	var menu_separation: int = maxi(2, int(round(4 * _scale)))
	_menu.add_theme_constant_override("separation", menu_separation)
	var panel_height: float = 30 * _scale
	for button: Button in _menu.get_children():
		button.custom_minimum_size.y = _menu.font_size * 1.8
		button.add_theme_font_size_override("font_size", _menu.font_size)
		panel_height += button.get_combined_minimum_size().y
	var rows: int = _menu.get_entries().size()
	panel_height += menu_separation * maxi(0, rows - 1)
	_menu_panel.size = Vector2(580 * _scale, panel_height)
	_menu_panel.add_theme_stylebox_override("panel", _menu_panel_style())
	_menu.offset_left = 18 * _scale
	_menu.offset_top = 16 * _scale
	_menu.offset_right = -18 * _scale
	_menu.offset_bottom = -12 * _scale
	_footer.position = _rp(1220, 1028)
	_footer.size = Vector2(640, 34) * _scale
	_footer.add_theme_font_size_override("font_size", maxi(9, int(round(16 * _scale))))


func _menu_panel_style() -> StyleBoxFlat:
	var style := Style.panel_style()
	style.content_margin_left = 18 * _scale
	style.content_margin_right = 18 * _scale
	style.content_margin_top = 16 * _scale
	style.content_margin_bottom = 12 * _scale
	return style


func _on_menu_activated(index: int) -> void:
	match index:
		0:
			var slot := _slots.latest_slot_index()
			if slot != -1:
				_launch_saved(slot, _slots.load_slot(slot))
		1:
			_launch_gates(false)
		2:
			var screen := SaveLoadMenu.new()
			screen.slots = _slots
			screen.slot_selected.connect(_launch_saved)
			_open_overlay(screen)
		3:
			LoadingScreen.change_scene(get_tree(), "res://ui/lobby/lobby_screen.tscn")
		4:
			var screen := OptionsMenu.new()
			screen.settings = _settings
			_open_overlay(screen)
		5:
			_open_overlay(CreditsMenu.new())
		6:
			get_tree().quit()


func _open_overlay(screen: Control) -> void:
	_overlay = screen
	_menu_panel.hide()
	screen.closed.connect(_close_overlay)
	add_child(screen)


func _close_overlay() -> void:
	if _overlay == null:
		return
	_overlay.hide()
	_overlay.queue_free()
	_overlay = null
	_menu_panel.show()
	_menu.set_entry_enabled(0, _slots.has_any_save())
	_menu.grab_focus()


func _launch_saved(slot: int, record: Dictionary) -> void:
	if not record.is_empty():
		_launch_gates(false, record, slot)


func _launch_gates(is_demo: bool, record: Dictionary = {}, slot := -1) -> void:
	LoadingScreen.run(get_tree(), _swap_to_gates.bind(is_demo, record, slot))


func _swap_to_gates(is_demo: bool, record: Dictionary, slot: int) -> void:
	var gates := GatesScene.instantiate()
	gates.set("demo", is_demo)
	gates.set("initial_checkpoint", record.get("snapshot", {}))
	gates.set("save_slot_index", slot)
	gates.set("saved_play_time_sec", int(record.get("play_time_sec", 0)))
	var tree := get_tree()
	hide()
	tree.root.add_child(gates)
	if not record.is_empty() and not gates.get("initial_checkpoint_loaded"):
		gates.hide()
		gates.queue_free()
		show()
		_close_overlay()
		_menu.grab_focus()
		_footer.text = "Impossible de charger ce feu de camp."
		return
	tree.current_scene = gates
	queue_free()
