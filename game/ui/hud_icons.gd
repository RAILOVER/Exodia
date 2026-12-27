extends RefCounted

const Catalog = preload("res://systems/zone_catalog.gd")
const Items = preload("res://systems/items.gd")
const BONE := Color(0.886, 0.831, 0.706)
const GREY := Color(0.47, 0.455, 0.424)
const RED := Color(0.784, 0.157, 0.141)
const VIOLET := Color("#ac82ba")
const AMBER := Color("#c39a65")
const WOUNDS := {"head": "wound_head", "torso": "wound_torso", "left_arm": "wound_arms",
	"right_arm": "wound_arms", "left_leg": "wound_legs", "right_leg": "wound_legs"}

static var _paths: Dictionary


static func texture(id: String) -> Texture2D:
	if _paths.is_empty():
		_paths = Catalog.read_dictionary(Items.UI_ICONS)
	var path: String = id if id.begins_with("res://") else _paths.get(id, "")
	return load(path) as Texture2D if not path.is_empty() and ResourceLoader.exists(path, "Texture2D") else null


static func item(id: String) -> String:
	return Items.definition(id).get("icon", {
		"potion": "hp", "torch": "light", "oil": "oil", "lantern": "lantern",
		"ration": "ration", "bandage": "bandage", "postern_key": "map"
	}.get(id, "item"))

static func interaction(event: Dictionary) -> String:
	if event.has("pickup"): return item(event.pickup)
	if event.has("merchant"): return "item"
	if event.has("to_room"): return "map"
	match event.get("action", ""):
		"camp": return "save"
		"vat": return "humanism"
		"table", "winch", "prepare_terrain": return "technique"
	if event.has("enemy"): return "attack"
	if event.has("dialogue") or event.has("encounter"): return "talk"
	return "journal"

static func button(control: Button, icon_id: String, hint: String, icon_size: int = 32) -> void:
	control.icon = texture(icon_id)
	control.tooltip_text = hint
	control.expand_icon = true
	control.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT if not control.text.is_empty() else HORIZONTAL_ALIGNMENT_CENTER
	control.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	control.add_theme_constant_override("icon_max_width", icon_size)


static func art(icon_id: String, dimensions: Vector2) -> TextureRect:
	var image := TextureRect.new()
	image.texture = texture(icon_id)
	image.custom_minimum_size = dimensions
	image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return image


static func meter(icon_id: String, current: float, maximum: float, tint: Color,
		width: float, height: float, hint: String = "") -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	row.tooltip_text = hint
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(art(icon_id, Vector2.ONE * height))
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(width, maxf(3, height * 0.28))
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.show_percentage = false
	bar.max_value = maxf(1, maximum)
	bar.value = current
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("#31292d")
	bar.add_theme_stylebox_override("background", bg)
	var fill := StyleBoxFlat.new()
	fill.bg_color = tint
	bar.add_theme_stylebox_override("fill", fill)
	row.add_child(bar)
	return row


static func wounds(injuries: Dictionary, side: float) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_theme_constant_override("separation", 0)
	if injuries.is_empty():
		var body := art("wound_torso", Vector2.ONE * side)
		body.modulate = Color(0.55, 0.52, 0.49)
		row.add_child(body)
	else:
		for zone: String in injuries:
			var limb := art(WOUNDS.get(zone, "wound_torso"), Vector2.ONE * side)
			if zone.begins_with("left_"): limb.flip_h = true
			if injuries[zone] == "lost": limb.modulate = RED
			row.add_child(limb)
	row.tooltip_text = "Blessures" if not injuries.is_empty() else "Indemne"
	return row


static func stats(hero: Dictionary, width: float, height: float) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	row.add_child(meter("hp", hero.hp, hero.hp_max, RED, width, height, "Vie"))
	row.add_child(meter("humanism", hero.humanism, hero.humanism_max, VIOLET, width, height, "Humanisme"))
	row.add_child(wounds(hero.get("injuries", {}), height))
	return row


static func roll(checked: Dictionary, skills: Dictionary, side: float) -> HBoxContainer:
	var row := HBoxContainer.new()
	if checked.is_empty():
		return row
	var stat := ""
	for bonus: String in checked.get("bonuses", {}):
		if bonus in ["str", "dex", "con", "int", "wis", "cha"]:
			stat = bonus
		elif skills.has(bonus):
			stat = skills[bonus].ability
		elif bonus == "force":
			stat = "str"
		if not stat.is_empty(): break
	row.add_child(art("stat_" + stat if not stat.is_empty() else "attack", Vector2.ONE * side))
	var shape := Control.new()
	shape.custom_minimum_size = Vector2.ONE * side
	shape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shape.draw.connect(func() -> void:
		var outline := PackedVector2Array([Vector2(0.5, 0.08), Vector2(0.9, 0.31), Vector2(0.9, 0.69),
			Vector2(0.5, 0.92), Vector2(0.1, 0.69), Vector2(0.1, 0.31), Vector2(0.5, 0.08)])
		var triangle := PackedVector2Array([Vector2(0.5, 0.08), Vector2(0.9, 0.69),
			Vector2(0.1, 0.69), Vector2(0.5, 0.08)])
		var scale_points := Transform2D(Vector2(side, 0), Vector2(0, side), Vector2.ZERO)
		shape.draw_polyline(scale_points * outline, BONE, 1.5, true)
		shape.draw_polyline(scale_points * triangle, GREY, 1.0, true))
	row.add_child(shape)
	var die := Label.new()
	die.text = str(checked.get("natural", 0))
	die.add_theme_font_size_override("font_size", maxi(12, roundi(side * 0.68)))
	die.add_theme_color_override("font_color", BONE if checked.get("success", false) else RED)
	row.add_child(die)
	row.tooltip_text = "%d / %d" % [checked.get("total", 0), checked.get("dc", 0)]
	return row
