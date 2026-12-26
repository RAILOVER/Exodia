extends Control

const MenuList = preload("res://ui/menu_list.gd")
const GatesScene = preload("res://gameplay/gates.tscn")

const FONT_PATH := "res://assets/fonts/JetBrainsMono-Bold.ttf"
const REF := Vector2(1920, 1080)
const BONE := Color(0.886, 0.831, 0.706)
const GREY := Color(0.47, 0.455, 0.424)
const WARNING := Color(0.59, 0.57, 0.52)
const RED := Color(0.784, 0.157, 0.141)
const PANEL_BG := Color(0, 0, 0, 0.84)
const BASE_BRIGHTNESS := 0.45
const BANNER := [
	["#####", "#    ", "#### ", "#    ", "#    ", "#    ", "#####"],
	["#   #", "#   #", " # # ", "  #  ", " # # ", "#   #", "#   #"],
	["#####", "#   #", "#   #", "#   #", "#   #", "#   #", "#####"],
	["#### ", "#   #", "#   #", "#   #", "#   #", "#   #", "#### "],
	["#####", "  #  ", "  #  ", "  #  ", "  #  ", "  #  ", "#####"],
	[" ### ", "#   #", "#   #", "#####", "#   #", "#   #", "#   #"],
]

var _font: FontFile
var _background: TextureRect
var _banner: Label
var _copy_band: ColorRect
var _tagline: Label
var _warning: Label
var _menu_panel: Panel
var _menu_tag: Label
var _menu: MenuList
var _footer: Label
var _scale := 1.0
var _origin := Vector2.ZERO
var _elapsed := 0.0
var _flicker_timer := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_font = load(FONT_PATH)
	_rng.randomize()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_background()
	_build_copy()
	_build_menu()
	resized.connect(_layout)
	_layout()
	_start_creation_ambience()


func _process(delta: float) -> void:
	_elapsed += delta
	_flicker_timer += delta
	if _flicker_timer < 0.07:
		return
	_flicker_timer = 0.0
	var flicker := sin(_elapsed * 2.7) * 0.012 + _rng.randf_range(-0.012, 0.012)
	_background.modulate = Color(BASE_BRIGHTNESS + flicker, BASE_BRIGHTNESS + flicker, BASE_BRIGHTNESS + flicker, 1.0)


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


func _build_copy() -> void:
	_banner = _label(_banner_text(), RED, 38, HORIZONTAL_ALIGNMENT_CENTER)
	_banner.add_theme_color_override("font_outline_color", Color.BLACK)
	_banner.add_theme_constant_override("outline_size", 3)
	add_child(_banner)
	_copy_band = ColorRect.new()
	_copy_band.color = Color(0, 0, 0, 0.65)
	_copy_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_copy_band)
	_tagline = _label("Trois envoyés. Une chaussée noyée de nuit.", BONE, 27, HORIZONTAL_ALIGNMENT_CENTER)
	add_child(_tagline)
	_warning = _label("Si un envoyé tombe, les trois tombent.", WARNING, 21, HORIZONTAL_ALIGNMENT_CENTER)
	add_child(_warning)
	_footer = _label("v%s · alpha" % ProjectSettings.get_setting("application/config/version"), GREY, 18,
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
	var entries: Array[String] = ["Démo — Les Portes", "Nouvelle partie", "Co-op", "Quitter"]
	_menu.set_entries(entries)
	_menu.activated.connect(_on_menu_activated)
	_menu_panel.add_child(_menu)

	_menu_tag = _label(" MENU ", BONE, 18, HORIZONTAL_ALIGNMENT_LEFT)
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
	if _font != null:
		label.add_theme_font_override("font", _font)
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
	for button: Button in _menu.get_children():
		button.custom_minimum_size.y = _menu.font_size * 1.8
		button.add_theme_font_size_override("font_size", _menu.font_size)
	var rows: int = _menu.get_entries().size()
	var panel_height: float = menu_font_size * 1.8 * rows + menu_separation * maxi(0, rows - 1) + 30 * _scale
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
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_BG
	style.border_color = GREY
	style.set_border_width_all(maxi(1, int(round(_scale))))
	style.content_margin_left = 18 * _scale
	style.content_margin_right = 18 * _scale
	style.content_margin_top = 16 * _scale
	style.content_margin_bottom = 12 * _scale
	return style


func _start_creation_ambience() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var audio := _audio_director()
	if audio != null and audio.has_method("play_cue"):
		audio.call("play_cue", "amb_creation")


func _audio_director() -> Node:
	if get_tree() == null or get_tree().root == null:
		return null
	return get_tree().root.get_node_or_null("AudioDirector")


func _on_menu_activated(index: int) -> void:
	match index:
		0:
			_launch_gates(true)
		1:
			_launch_gates(false)
		2:
			get_tree().change_scene_to_file("res://ui/lobby/lobby_screen.tscn")
		3:
			get_tree().quit()


func _launch_gates(is_demo: bool) -> void:
	var gates := GatesScene.instantiate()
	gates.set("demo", is_demo)
	var tree := get_tree()
	tree.root.add_child(gates)
	tree.current_scene = gates
	queue_free()
