extends "res://ui/menus/menu_overlay.gd"

const Catalog = preload("res://systems/zone_catalog.gd")
const STATS := {"str": "FOR", "dex": "DEX", "con": "CON", "int": "INT", "wis": "SAG", "cha": "CHA"}
const ZONES := {"head": "Tête", "torso": "Torse", "left_arm": "Bras gauche", "right_arm": "Bras droit",
	"left_leg": "Jambe gauche", "right_leg": "Jambe droite"}

var state: Dictionary = {}

var _tabs: Array[Button] = []
var _details: HBoxContainer
var _selected := -1
var _catalog: Dictionary


func _build() -> void:
	_catalog = Catalog.read_dictionary("res://data/characters.json")
	make_sections("Personnages", "FICHES DE LA CORDÉE")
	var strip := HBoxContainer.new()
	strip.add_theme_constant_override("separation", 8)
	body.add_child(strip)
	var party: Array = state.get("party", [])
	for index in range(3):
		var hero: Dictionary = party[index] if index < party.size() else {}
		var text := "%s  ·  %d/%d PV%s" % [hero.get("name", "Envoyé %d" % (index + 1)),
			hero.get("hp", 0), max_hp(hero), "  ·  MORT" if hero.get("dead", false) else ""]
		var short_name: String = str(hero.get("name", index + 1)).get_slice(" ", 0)
		var tab := make_button(strip, short_name, _select.bind(index))
		Hud.button(tab, "humanism", text, 22)
		tab.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.toggle_mode = true
		if hero.get("dead", false):
			tab.add_theme_color_override("font_color", Style.RED)
		tab.focus_entered.connect(_select.bind(index))
		_tabs.append(tab)
	for index in _tabs.size():
		_tabs[index].focus_neighbor_left = _tabs[index].get_path_to(_tabs[posmod(index - 1, 3)])
		_tabs[index].focus_neighbor_right = _tabs[index].get_path_to(_tabs[(index + 1) % 3])
	_details = HBoxContainer.new()
	_details.add_theme_constant_override("separation", 12)
	body.add_child(_details)
	_select(0)
	make_back_button()


func _select(index: int) -> void:
	for i in _tabs.size():
		_tabs[i].set_pressed_no_signal(i == index)
	if _selected == index:
		return
	_selected = index
	for child: Node in _details.get_children():
		_details.remove_child(child)
		child.queue_free()
	var party: Array = state.get("party", [])
	var hero: Dictionary = party[index] if index < party.size() else {}
	if hero.is_empty():
		_details.add_child(make_label("Aucune fiche disponible.", Style.GREY))
		return
	var identity := make_panel(_details)
	var portrait := make_panel(identity, Style.DIM, Color.BLACK)
	portrait.add_child(make_portrait(index, Vector2(108, 112), Style.RED if hero.get("dead", false) else Color.WHITE))
	identity.add_child(make_label(str(hero.name), Style.BONE, 24))
	identity.add_child(make_label("Archétype : %s\nDon : %s" % [
		_lookup("classes", str(hero.get("class_id", ""))), _lookup("feats", str(hero.get("feat", "")))], Style.GREY, 16))
	_add_meter(identity, "Santé", int(hero.get("hp", 0)), max_hp(hero), Style.RED)
	var humanity := int(hero.get("humanism", 0))
	_add_meter(identity, "Humanisme", humanity, int(hero.get("humanism_max", 100)),
		Style.RED if humanity < 50 else Style.BONE if humanity < 75 else Style.TOXIC_GREEN)
	var stats := GridContainer.new()
	stats.columns = 3
	identity.add_child(stats)
	var scores: Dictionary = hero.get("abilities", hero.get("stats", {}))
	for key: String in STATS:
		stats.add_child(make_label("%s  %s" % [STATS[key], scores.get(key, "—")], Style.BONE, 16))
	var condition := make_panel(_details)
	condition.add_child(make_label("BLESSURES", Style.GREY, 15))
	for key: String in ZONES:
		var severity := _wound(hero, key)
		var row := HBoxContainer.new()
		condition.add_child(row)
		row.add_child(make_label(ZONES[key], Style.BONE, 16))
		var label := make_label(severity, Style.RED if severity == "Membre perdu" else
			Style.BONE if severity == "Blessé" else Style.GREY, 16)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(label)
	condition.add_child(HSeparator.new())
	var implants: Variant = hero.get("implants", [])
	if implants is Dictionary:
		implants = implants.values()
	if not implants is Array:
		implants = []
	condition.add_child(make_label("IMPLANTS  /  %02d" % implants.size(), Style.GREY, 15))
	if implants.is_empty():
		condition.add_child(make_label("Aucun implant — chair intacte", Style.BONE, 16))
	for implant: Variant in implants:
		var label: String = str(implant.get("name", "")) if implant is Dictionary else _lookup("implants", str(implant))
		condition.add_child(make_label(label, Style.TOXIC_GREEN, 17))


func _lookup(table: String, id: String) -> String:
	var source: Dictionary = _catalog.get(table, {})
	var entry: Variant = source.get(id, "—")
	return entry.get("name", "—") if entry is Dictionary else str(entry)


static func _wound(hero: Dictionary, key: String) -> String:
	if key in hero.get("lost_limbs", []):
		return "Membre perdu"
	var wounded := false
	for field: String in ["injuries", "wounds", "limbs"]:
		var zones: Dictionary = hero.get(field, {})
		var status: Variant = zones.get(key, "")
		if status in ["lost", "amputated", "missing"] or (field == "limbs" and status is bool and not status):
			return "Membre perdu"
		if status in ["wounded", "injured"] or (field == "wounds" and
				((status is bool and status) or ((status is float or status is int) and status > 0))):
			wounded = true
	return "Blessé" if wounded else "Intact"


static func _add_meter(parent: Control, caption: String, current: int, maximum: int, color: Color) -> void:
	parent.add_child(make_label("%s  %d / %d" % [caption, current, maximum], Style.BONE, 16))
	var meter := ProgressBar.new()
	meter.max_value = maxi(1, maximum)
	meter.value = current
	meter.show_percentage = false
	meter.custom_minimum_size.y = 9
	meter.add_theme_stylebox_override("fill", Style.panel_style(color, color))
	parent.add_child(meter)
