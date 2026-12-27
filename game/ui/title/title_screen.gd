extends Control

const MenuList = preload("res://ui/menu_list.gd")
const GatesScene = preload("res://gameplay/gates.tscn")
const Style = preload("res://ui/theme/exodia_theme.gd")
const SettingsStore = preload("res://ui/menus/settings_store.gd")
const SaveSlots = preload("res://ui/menus/save_slots.gd")
const OptionsMenu = preload("res://ui/menus/options_menu.gd")
const SaveLoadMenu = preload("res://ui/menus/save_load_menu.gd")
const CreditsMenu = preload("res://ui/menus/credits_menu.gd")

const REF := Vector2(1920, 1080)
const WARNING := Color(0.59, 0.57, 0.52)
const BASE_BRIGHTNESS := 0.45
const MIST_GLYPHS := "·∘:~░"
const BANNER := [
	["#####", "#    ", "#### ", "#    ", "#    ", "#    ", "#####"],
	["#   #", "#   #", " # # ", "  #  ", " # # ", "#   #", "#   #"],
	["#####", "#   #", "#   #", "#   #", "#   #", "#   #", "#####"],
	["#### ", "#   #", "#   #", "#   #", "#   #", "#   #", "#### "],
	["#####", "  #  ", "  #  ", "  #  ", "  #  ", "  #  ", "#####"],
	[" ### ", "#   #", "#   #", "#####", "#   #", "#   #", "#   #"],
]

var _background: TextureRect
var _mist: Control
var _banner: Label
var _copy_band: ColorRect
var _tagline: Label
var _warning: Label
var _menu_panel: Panel
var _menu_tag: Label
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
	_build_copy()
	_build_menu()
	resized.connect(_layout)
	_layout()
	Style.fade_in(self)
	Style.play_cue(self, "amb_creation")


func _process(delta: float) -> void:
	if _settings.get_value("reduced_flicker"):
		_background.modulate = Color(BASE_BRIGHTNESS, BASE_BRIGHTNESS, BASE_BRIGHTNESS)
		return
	_elapsed += delta
	var light := BASE_BRIGHTNESS + sin(_elapsed * 1.2) * 0.014 + sin(_elapsed * 7.0) * 0.004
	_background.modulate = Color(light, light, light)
	_mist.queue_redraw()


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
	var width := _mist.size.x + 48.0
	for index in range(105):
		var lane := index % 5
		var x := fposmod(index * 71.31 + _elapsed * (9.0 + lane * 3.0), width) - 24.0
		var y := _mist.size.y * (0.52 + (lane * 0.085)) + sin(x * 0.02 + index) * 14.0
		var alpha := 0.13 + 0.08 * sin(index * 2.83)
		var glyph: String = MIST_GLYPHS[index % MIST_GLYPHS.length()]
		_mist.draw_string(theme.default_font, Vector2(x, y), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1,
			maxi(10, int(19 * _scale)), Color(Style.BONE, alpha))


func _build_copy() -> void:
	_banner = _label(_banner_text(), Style.RED, 38, HORIZONTAL_ALIGNMENT_CENTER)
	_banner.add_theme_color_override("font_outline_color", Color.BLACK)
	_banner.add_theme_constant_override("outline_size", 3)
	add_child(_banner)
	_copy_band = ColorRect.new()
	_copy_band.color = Color(0, 0, 0, 0.65)
	_copy_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_copy_band)
	_tagline = _label("Trois envoyés. Une chaussée noyée de nuit.", Style.BONE, 27, HORIZONTAL_ALIGNMENT_CENTER)
	add_child(_tagline)
	_warning = _label("Si un envoyé tombe, les trois tombent.", WARNING, 21, HORIZONTAL_ALIGNMENT_CENTER)
	add_child(_warning)
	_footer = _label("v%s · alpha" % ProjectSettings.get_setting("application/config/version"), Style.GREY, 18,
		HORIZONTAL_ALIGNMENT_RIGHT)
	_footer.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	add_child(_footer)

func _banner_text() -> String:
	var rows: Array[String] = []
	for row in range(7):
		var glyphs: Array[String] = []
		for letter: Array in BANNER:
			glyphs.append(str(letter[row]))
		rows.append("  ".join(glyphs))
	return "\n".join(rows)


func _build_menu() -> void:
	_menu_panel = Panel.new()
	_menu_panel.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_menu_panel)

	_menu = MenuList.new()
	_menu.font_size = 26
	_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var entries: Array[String] = ["Continuer", "Nouvelle partie", "Charger", "Co-op", "Options", "Crédits", "Quitter"]
	_menu.set_entries(entries)
	_menu.activated.connect(_on_menu_activated)
	_menu_panel.add_child(_menu)
	_menu.set_entry_enabled(0, _slots.has_any_save())
	_menu.selected_index = 0
	_menu.grab_focus()

	_menu_tag = _label(" MENU ", Style.BONE, 18, HORIZONTAL_ALIGNMENT_LEFT)
	var tag_style := StyleBoxFlat.new()
	tag_style.bg_color = Color.BLACK
	_menu_tag.add_theme_stylebox_override("normal", tag_style)
	_menu_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_menu_tag)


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
	if _banner == null:
		return
	_banner.position = _rp(40, 50)
	_banner.size = Vector2(1840, 380) * _scale
	_banner.add_theme_font_size_override("font_size", maxi(9, int(round(38 * _scale))))
	_banner.add_theme_constant_override("outline_size", maxi(2, int(round(3 * _scale))))
	_copy_band.position = Vector2(0, _origin.y + 438 * _scale)
	_copy_band.size = Vector2(size.x, 94 * _scale)
	_tagline.position = _rp(160, 448)
	_tagline.size = Vector2(1600, 44) * _scale
	_tagline.add_theme_font_size_override("font_size", maxi(9, int(round(27 * _scale))))
	_warning.position = _rp(160, 484)
	_warning.size = Vector2(1600, 36) * _scale
	_warning.add_theme_font_size_override("font_size", maxi(9, int(round(21 * _scale))))
	_menu_panel.position = _rp(620, 548)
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
	_menu_panel.size = Vector2(680 * _scale, panel_height)
	_menu_panel.add_theme_stylebox_override("panel", _menu_panel_style())
	_menu.offset_left = 18 * _scale
	_menu.offset_top = 16 * _scale
	_menu.offset_right = -18 * _scale
	_menu.offset_bottom = -12 * _scale
	_menu_tag.position = _rp(642, 537)
	_menu_tag.size = Vector2(100, 28) * _scale
	_menu_tag.add_theme_font_size_override("font_size", maxi(9, int(round(18 * _scale))))
	_footer.position = _rp(1220, 1028)
	_footer.size = Vector2(640, 34) * _scale
	_footer.add_theme_font_size_override("font_size", maxi(9, int(round(18 * _scale))))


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
			get_tree().change_scene_to_file("res://ui/lobby/lobby_screen.tscn")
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
	_menu_tag.hide()
	screen.closed.connect(_close_overlay)
	add_child(screen)


func _close_overlay() -> void:
	if _overlay == null:
		return
	_overlay.hide()
	_overlay.queue_free()
	_overlay = null
	_menu_panel.show()
	_menu_tag.show()
	_menu.set_entry_enabled(0, _slots.has_any_save())
	_menu.grab_focus()


func _launch_saved(slot: int, record: Dictionary) -> void:
	if not record.is_empty():
		_launch_gates(false, record, slot)


func _launch_gates(is_demo: bool, record: Dictionary = {}, slot := -1) -> void:
	var gates := GatesScene.instantiate()
	gates.set("demo", is_demo)
	gates.set("initial_checkpoint", record.get("snapshot", {}))
	gates.set("save_slot_index", slot)
	gates.set("saved_play_time_sec", int(record.get("play_time_sec", 0)))
	var tree := get_tree()
	tree.root.add_child(gates)
	if not record.is_empty() and not gates.get("initial_checkpoint_loaded"):
		gates.queue_free()
		_close_overlay()
		_footer.text = "Impossible de charger ce feu de camp."
		return
	tree.current_scene = gates
	queue_free()
