extends Control

signal closed

const Style = preload("res://ui/theme/exodia_theme.gd")
const MenuList = preload("res://ui/menu_list.gd")
const Hud = preload("res://ui/hud_icons.gd")
const Settings = preload("res://ui/menus/settings_store.gd")

var frame: PanelContainer
var content: VBoxContainer
var body: VBoxContainer
var footer: HBoxContainer
var shade: ColorRect
var scroll: ScrollContainer

var _first_focus: Control
var _focus_chain: Array[Control] = []


func _ready() -> void:
	theme = Style.load_theme()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	Settings.ensure_menu_gamepad_bindings()
	_build_frame()
	_build()
	restore_focus()
	Style.fade_in(self)


func _build_frame() -> void:
	shade = ColorRect.new()
	shade.color = Style.SHADE_BG
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	frame = PanelContainer.new()
	frame.add_theme_stylebox_override("panel", Style.panel_style())
	add_child(frame)
	resized.connect(_layout_frame)
	_layout_frame()

	var margin := MarginContainer.new()
	for side: String in ["top", "bottom", "left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	frame.add_child(margin)
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	margin.add_child(content)


func _layout_frame() -> void:
	var width := minf(_frame_width(), size.x - 28.0)
	var height := minf(_frame_height(), size.y - 28.0)
	if width <= 0.0 or height <= 0.0:
		return
	frame.size = Vector2(width, height)
	frame.position = (size - Vector2(width, height)) * 0.5


func _frame_width() -> float:
	return 940.0


func _frame_height() -> float:
	return 660.0


func _build() -> void:
	pass


func make_sections(title: String, subtitle := "", scroll_content := true) -> void:
	content.add_child(make_label(title, Style.BONE, 29))
	if not subtitle.is_empty():
		content.add_child(make_label(subtitle, Style.GREY, 15))
	content.add_child(HSeparator.new())
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	if scroll_content:
		scroll = ScrollContainer.new()
		scroll.follow_focus = true
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		content.add_child(scroll)
		scroll.add_child(body)
	else:
		content.add_child(body)
	content.add_child(HSeparator.new())
	footer = HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	footer.add_theme_constant_override("separation", 12)
	content.add_child(footer)


func make_back_button() -> Button:
	var button := make_button(footer, "Retour", _back, false)
	Hud.button(button, "flee", "Retour", 22)
	return button


func add_reading_back_button() -> void:
	var button := make_back_button()
	button.gui_input.connect(func(event: InputEvent) -> void:
		var down := event.is_action_pressed("ui_down", true) or event.is_action_pressed("ui_page_down", true)
		var up := event.is_action_pressed("ui_up", true) or event.is_action_pressed("ui_page_up", true)
		if down or up:
			scroll.scroll_vertical += 48 if down else -48
			button.accept_event()
	)


func make_button(parent: Node, title: String, action: Callable, cue := true) -> Button:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size.y = 36
	parent.add_child(button)
	button.pressed.connect(action)
	watch_focus(button, cue)
	return button


func set_first_focus(control: Control) -> void:
	_first_focus = control


func watch_focus(control: Control, cue := true) -> void:
	_focus_chain.append(control)
	if cue:
		control.focus_entered.connect(Style.play_cue.bind(self, "ui_select"))


func clear_focus_chain() -> void:
	_focus_chain.clear()
	_first_focus = null


func restore_focus() -> void:
	var active: Array[Control] = []
	for control: Control in _focus_chain:
		if is_instance_valid(control) and control.is_visible_in_tree() and control.focus_mode != Control.FOCUS_NONE \
				and not (control is BaseButton and control.disabled):
			active.append(control)
	if active.is_empty():
		return
	for index in active.size():
		var current := active[index]
		var previous := current.get_path_to(active[posmod(index - 1, active.size())])
		var next := current.get_path_to(active[(index + 1) % active.size()])
		current.focus_previous = previous
		current.focus_next = next
		if not current is MenuList:
			current.focus_neighbor_top = previous
			current.focus_neighbor_bottom = next
	var target: Control = _first_focus if _first_focus in active else active[0]
	target.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()


func _back() -> void:
	Style.play_cue(self, "ui_back")
	closed.emit()


static func make_label(copy: String, color := Style.BONE, font_size := 18) -> Label:
	var label := Label.new()
	label.text = copy
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", font_size)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


static func make_panel(parent: Node, border := Style.GREY, background := Style.PANEL_BG) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Style.panel_style(border, background))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)
	var margin := MarginContainer.new()
	for side: String in ["top", "bottom", "left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	margin.add_child(column)
	return column


static func make_portrait(index: int, dimensions: Vector2, tint := Color.WHITE) -> TextureRect:
	var portrait := TextureRect.new()
	portrait.texture = load("res://assets/baked/explore/hero_%d.png" % clampi(index, 0, 2))
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.custom_minimum_size = dimensions
	portrait.modulate = tint
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return portrait


static func max_hp(hero: Dictionary) -> int:
	return int(hero.get("hp_max", hero.get("max_hp", 0)))
