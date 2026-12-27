extends "res://ui/menus/menu_overlay.gd"

const Catalog = preload("res://systems/zone_catalog.gd")
const ZoneArt = preload("res://ui/zone_art.gd")
const ROOT := "res://data/bestiary"
const COLUMNS := 8
const CELL_SIZE := 100.0
const WEAK_POINTS := {
	"head": Rect2(38, 0, 24, 24), "torso": Rect2(34, 27, 32, 48), "left_arm": Rect2(68, 28, 12, 46),
	"right_arm": Rect2(20, 28, 12, 46), "left_leg": Rect2(52, 78, 14, 54), "right_leg": Rect2(34, 78, 14, 54),
}
const SILHOUETTE := "shader_type canvas_item;
void fragment() { COLOR = vec4(0.23, 0.21, 0.22, texture(TEXTURE, UV).a); }"

var state: Dictionary = {}
var entries: Dictionary = {}
var cells: Dictionary = {}
var page: HBoxContainer


static func load_entries(root: String = ROOT) -> Dictionary:
	var found := {}
	var files := Array(DirAccess.get_files_at(root))
	files.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
	for file: String in files:
		if file.ends_with(".json"):
			found.merge(Catalog.read_dictionary(root.path_join(file)))
	return found


static func stage(id: String, entry: Dictionary, flags: Dictionary) -> Dictionary:
	var lore: bool = flags.has(id + "_killed") or flags.has(id + "_spared") or flags.has(id + "_disarmed")
	var weak := false
	for flag: String in entry.get("weak_flags", []):
		weak = weak or flags.has(flag)
	return {"met": lore or weak or flags.has(id + "_met"), "weak": weak, "lore": lore}


func _build() -> void:
	make_sections("Bestiaire", "", false)
	entries = load_entries()
	var enemies: Dictionary = Catalog.load_gameplay().enemies
	var flags: Dictionary = state.get("flags", {})
	page = HBoxContainer.new()
	page.custom_minimum_size.y = 220
	page.add_theme_constant_override("separation", 18)
	body.add_child(page)
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	scroll = ScrollContainer.new()
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(scroll)
	scroll.add_child(grid)
	scroll.resized.connect(_fit_grid.bind(grid))
	var first := ""
	for id: String in entries:
		if not enemies.has(id):
			continue
		var known := stage(id, entries[id], flags)
		var cell := make_button(grid, "", _show_page.bind(id, str(enemies[id].name)))
		cell.custom_minimum_size = Vector2.ONE * CELL_SIZE
		var art := _art(id, known.met)
		art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
		cell.add_child(art)
		cells[id] = cell
		if first.is_empty() or (known.met and not stage(first, entries[first], flags).met):
			first = id
	if not first.is_empty():
		_show_page(first, str(enemies[first].name))
	make_back_button()


func _fit_grid(grid: GridContainer) -> void:
	var gap := grid.get_theme_constant("h_separation")
	grid.columns = clampi(floori((scroll.size.x - 16.0 + gap) / (CELL_SIZE + gap)), 1, COLUMNS)


func _art(id: String, met: bool) -> TextureRect:
	var art := TextureRect.new()
	art.texture = ZoneArt.enemy(id)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not met:
		var shader := Shader.new()
		shader.code = SILHOUETTE
		art.material = ShaderMaterial.new()
		art.material.shader = shader
	return art


func _show_page(id: String, title: String) -> void:
	for child in page.get_children():
		page.remove_child(child)
		child.queue_free()
	var known := stage(id, entries[id], state.get("flags", {}))
	var art := _art(id, known.met)
	art.custom_minimum_size = Vector2(180, 220)
	page.add_child(art)

	var figure := Control.new()
	figure.name = "Figure"
	figure.custom_minimum_size = Vector2(100, 134)
	figure.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var weak: String = entries[id].get("weak", "torso") if known.weak else ""
	figure.set_meta("weak", weak)
	figure.draw.connect(func() -> void:
		for zone: String in WEAK_POINTS:
			figure.draw_rect(WEAK_POINTS[zone], Style.RED if zone == weak else Style.GREY, zone == weak, -1.0 if zone == weak else 1.0))
	page.add_child(figure)

	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	page.add_child(text)
	var heading := make_label(title if known.met else "?", Style.BONE if known.met else Style.GREY, 22)
	heading.name = "Title"
	text.add_child(heading)
	if known.lore:
		var lore := make_label(str(entries[id].get("lore", "")), Style.GREY, 16)
		lore.name = "Lore"
		lore.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.add_child(lore)
