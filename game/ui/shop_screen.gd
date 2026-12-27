extends Control

signal command_requested(kind: String, actor: int, fields: Dictionary)

const Shop = preload("res://systems/shop.gd")
const Hud = preload("res://ui/hud_icons.gd")
const ThemeStyle = preload("res://ui/theme/exodia_theme.gd")
const FocusNavigation = preload("res://ui/focus_navigation.gd")
const ITEM_NAMES := {"bandage": "Bandage", "scrap": "Ferraille", "oil": "Huile"}
const PART_NAMES := {"left_arm": "Bras gauche", "right_arm": "Bras droit"}
const PRICE_MARKS := {
	"coins": '<circle cx="8" cy="8" r="6"/><circle cx="8" cy="8" r="2"/>',
	"bandage": '<path d="M6 2h4v4h4v4h-4v4H6v-4H2V6h4z"/>',
	"scrap": '<path d="M5 2h6l3 4v4l-3 4H5l-3-4V6z"/><circle cx="8" cy="8" r="2"/>',
	"oil": '<path d="M8 2s-5 5-5 8a5 5 0 0 0 10 0c0-3-5-8-5-8z"/>',
	"body_part": '<circle cx="3.5" cy="12" r="2.5"/><circle cx="12.5" cy="12" r="2.5"/><path d="m5 10 7-8M11 10 4 2"/>',
	"memory": '<path d="m8 1 7 7-7 7-7-7z"/><path d="m8 5 3 3-3 3-3-3z"/>'
}

var _layout: PanelContainer
var _price_textures: Dictionary = {}

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = ThemeStyle.load_theme()
	texture_filter = TEXTURE_FILTER_NEAREST
	var black := ColorRect.new()
	black.color = Color(0.015, 0.013, 0.014)
	black.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(black)

func show_snapshot(state: Dictionary, catalog: Dictionary, can_control: Callable) -> void:
	show()
	if _layout != null:
		remove_child(_layout)
		_layout.queue_free()
	var c: Dictionary = state.context
	var hero: Dictionary = state.party[c.actor]
	var merchant: Dictionary = catalog.merchants[c.merchant]
	var enabled: bool = can_control.call(c.actor)
	_layout = PanelContainer.new()
	_layout.add_theme_stylebox_override("panel", ThemeStyle.panel_style())
	add_child(_layout)
	_layout.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_layout.offset_left = 32
	_layout.offset_right = -32
	_layout.offset_top = 24
	_layout.offset_bottom = -24
	var margin := MarginContainer.new()
	for side in ["top", "bottom", "left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	_layout.add_child(margin)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 12)
	margin.add_child(rows)
	var content := HBoxContainer.new()
	content.size_flags_vertical = SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 18)
	rows.add_child(content)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 0.8
	content.add_child(left)
	var portrait := _art(merchant.portrait)
	portrait.size_flags_vertical = SIZE_EXPAND_FILL
	left.add_child(portrait)
	var greeting := _label(merchant.greeting, ThemeStyle.GREY)
	greeting.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	greeting.tooltip_text = merchant.plot_link
	left.add_child(greeting)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	content.add_child(grid)
	for id: String in merchant.stock:
		var implant: Dictionary = catalog.implants[id]
		var sold: bool = state.flags.has(Shop.sold_flag(c.merchant, id))
		var payable := Shop.can_afford(hero, implant, c.discount, state.flags, catalog)
		var available: bool = enabled and not sold and c.pending.is_empty() and payable and Shop.can_install(hero, implant)
		_card(grid, implant, id, c.actor, hero, c.discount, sold, available)
	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_theme_constant_override("separation", 12)
	rows.add_child(footer)
	if not c.pending.is_empty():
		var warning := "Coquille" if c.pending.unanimous else "Seuil machine"
		footer.add_child(_label(warning, ThemeStyle.RED))
		for member: Dictionary in state.party:
			if not c.pending.unanimous and member.slot != c.actor: continue
			var voted: bool = c.pending.votes.has(str(member.slot))
			var label: String = ("✓ " if voted else "✚ ") + member.name if c.pending.unanimous else "Confirmer"
			_button(footer, label, "confirm", c.pending.id, member.slot, can_control.call(member.slot) and not voted)
		_button(footer, "Annuler", "cancel", "", c.actor, enabled)
	else:
		for pair: Array in [["Marchander", "haggle"], ["Menacer", "threaten"], ["Voler", "steal"]]:
			var checked: bool = c.checked.has(pair[1])
			var mark := (" ✓" if c.checked.get(pair[1], false) else " ×") if checked else ""
			_button(footer, pair[0] + mark, "talk", pair[1], c.actor, enabled and not checked)
		_button(footer, "Partir", "close", "", c.actor, enabled)
	FocusNavigation.restore(_layout)

func _card(grid: GridContainer, implant: Dictionary, id: String, actor: int, hero: Dictionary,
		discount: int, sold: bool, available: bool) -> void:
	var frame := Button.new()
	frame.size_flags_horizontal = SIZE_EXPAND_FILL
	frame.size_flags_vertical = SIZE_EXPAND_FILL
	frame.disabled = not available
	frame.mouse_default_cursor_shape = CURSOR_POINTING_HAND if available else CURSOR_ARROW
	var current := Shop.current_after_install(hero, implant)
	var maximum := Shop.maximum_after_install(hero, implant)
	frame.tooltip_text = "%s — %s\n%s\nHumanisme : %d → %d · max. %d → %d" % [
		implant.name, implant.tag, _price_detail(implant, discount), hero.humanism, current, hero.humanism_max, maximum]
	if available:
		frame.pressed.connect(_send.bind("buy", id, actor))
	grid.add_child(frame)
	var stack := VBoxContainer.new()
	stack.mouse_filter = MOUSE_FILTER_IGNORE
	frame.add_child(stack)
	stack.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	stack.offset_left = 12
	stack.offset_right = -12
	stack.offset_top = 6
	stack.offset_bottom = -8
	var art := _art(implant.icon)
	art.size_flags_vertical = SIZE_EXPAND_FILL
	if sold: art.modulate.a = 0.2
	stack.add_child(art)
	if sold:
		stack.add_child(_label("×", ThemeStyle.BONE))
	else:
		_price(stack, implant, discount)
	_bar(stack, int(hero.humanism), current, 6, "Humanisme")
	_bar(stack, int(hero.humanism_max), maximum, 3, "Maximum")

func _bar(parent: Control, before: int, after: int, height: int, hint: String) -> void:
	var row := HBoxContainer.new()
	row.mouse_filter = MOUSE_FILTER_IGNORE
	row.tooltip_text = hint
	row.add_child(Hud.art("humanism", Vector2(16, 16)))
	parent.add_child(row)
	var track := ColorRect.new()
	track.color = ThemeStyle.DIM
	track.custom_minimum_size.y = height
	track.size_flags_horizontal = SIZE_EXPAND_FILL
	track.size_flags_vertical = SIZE_SHRINK_CENTER
	track.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_child(track)
	for segment in [[before, ThemeStyle.BLOOD_DARK], [after, ThemeStyle.RED]]:
		var fill := ColorRect.new()
		fill.color = segment[1]
		fill.mouse_filter = MOUSE_FILTER_IGNORE
		track.add_child(fill)
		fill.anchor_right = float(segment[0]) / 100.0
		fill.anchor_bottom = 1.0

func _price(parent: Control, implant: Dictionary, discount: int) -> void:
	var payment: Dictionary = implant.payment
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	if payment.has("coins"): _price_mark(row, "coins", Shop.coin_price(implant, discount))
	for item: String in payment.get("items", {}):
		_price_mark(row, item, int(payment.items[item]))
	if payment.has("body_part"): _price_mark(row, "body_part")
	if payment.has("memory"): _price_mark(row, "memory")

func _price_mark(row: Control, kind: String, count: int = -1) -> void:
	var pair := HBoxContainer.new()
	pair.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_child(pair)
	if kind not in ["coins", "body_part", "memory", "scrap"]:
		pair.add_child(Hud.art(Hud.item(kind), Vector2(21, 21)))
		if count >= 0: pair.add_child(_label(str(count), ThemeStyle.BONE))
		return
	var icon := TextureRect.new()
	icon.mouse_filter = MOUSE_FILTER_IGNORE
	icon.size_flags_vertical = SIZE_SHRINK_CENTER
	if not _price_textures.has(kind):
		var pixels := Image.new()
		pixels.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16">' +
			'<g fill="none" stroke="#e2d4b4" stroke-width="1.4">' + PRICE_MARKS[kind] + '</g></svg>')
		_price_textures[kind] = ImageTexture.create_from_image(pixels)
	icon.texture = _price_textures[kind]
	pair.add_child(icon)
	if count >= 0: pair.add_child(_label(str(count), ThemeStyle.BONE))

func _price_detail(implant: Dictionary, discount: int) -> String:
	var payment: Dictionary = implant.payment
	var detail: PackedStringArray = []
	if payment.has("coins"): detail.append("Pièces ×%d" % Shop.coin_price(implant, discount))
	for item: String in payment.get("items", {}):
		detail.append("%s ×%d" % [ITEM_NAMES.get(item, item), payment.items[item]])
	if payment.has("body_part"): detail.append(PART_NAMES.get(payment.body_part, "Membre"))
	if payment.has("memory"): detail.append("Un souvenir")
	return " · ".join(detail)

func _art(path: String) -> TextureRect:
	var art := TextureRect.new()
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.texture_filter = TEXTURE_FILTER_NEAREST
	art.mouse_filter = MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(path): art.texture = load(path) as Texture2D
	return art

func _label(copy: String, color: Color) -> Label:
	var label := Label.new()
	label.text = copy
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", color)
	return label

func _button(parent: Control, label: String, option: String, target: String, actor: int, enabled: bool) -> void:
	var button := Button.new()
	button.text = label
	Hud.button(button, {"confirm": "humanism", "cancel": "quit", "close": "flee",
		"haggle": "talk", "threaten": "attack", "steal": "item"}.get(target if option == "talk" else option, "item"), label, 24)
	button.disabled = not enabled
	button.pressed.connect(_send.bind(option, target, actor))
	parent.add_child(button)

func _send(option: String, target: String, actor: int) -> void:
	command_requested.emit("shop", actor, {"option": option, "target": target})
