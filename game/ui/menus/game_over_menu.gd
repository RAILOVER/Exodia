extends "res://ui/menus/menu_overlay.gd"

signal retry_camp
signal return_to_title

var state: Dictionary = {}
var cause_of_death := ""
var dead_hero_index := -1
var has_checkpoint := false:
	set(available):
		has_checkpoint = available
		if menu != null:
			menu.set_entry_enabled(0, available)
var menu: MenuList


func _frame_width() -> float:
	return 880.0


func _frame_height() -> float:
	return 510.0


func _build() -> void:
	shade.color = Color.BLACK
	var vignette := TextureRect.new()
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color.BLACK, Color.BLACK, Style.BLOOD_DARK])
	gradient.offsets = PackedFloat32Array([0.0, 0.42, 1.0])
	var radial := GradientTexture2D.new()
	radial.width = 256
	radial.height = 256
	radial.gradient = gradient
	radial.fill = GradientTexture2D.FILL_RADIAL
	radial.fill_from = Vector2(0.5, 0.5)
	radial.fill_to = Vector2(1.0, 0.5)
	vignette.texture = radial
	vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vignette)
	move_child(vignette, 1)
	frame.add_theme_stylebox_override("panel", Style.panel_style(Style.RED, Color(0.028, 0.009, 0.009, 0.96)))

	var heading := make_label("LA CORDÉE EST ROMPUE", Style.RED, 38)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(heading)
	var subtitle := make_label("Si un envoyé tombe, les trois tombent.", Style.BONE, 18)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(subtitle)
	content.add_child(HSeparator.new())

	var party: Array = state.get("party", [])
	var context: Dictionary = state.get("context", {})
	var index: int = dead_hero_index if dead_hero_index >= 0 else int(context.get("actor", -1))
	if index < 0 or index >= party.size():
		index = party.find_custom(func(hero: Dictionary) -> bool: return hero.get("dead", false))
	var memorial := make_panel(content, Style.BLOOD_DARK, Color.BLACK)
	memorial.get_parent().get_parent().size_flags_vertical = Control.SIZE_EXPAND_FILL
	var hero_row := HBoxContainer.new()
	hero_row.add_theme_constant_override("separation", 16)
	memorial.add_child(hero_row)
	if index >= 0:
		hero_row.add_child(make_portrait(index, Vector2(94, 96), Color(0.95, 0.24, 0.19)))
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	hero_row.add_child(words)
	words.add_child(make_label("ENVOYÉ TOMBÉ", Style.RED, 15))
	words.add_child(make_label(party[index].get("name", "Envoyé inconnu") if index >= 0 else "Envoyé inconnu", Style.BONE, 26))
	var cause: String = cause_of_death if not cause_of_death.is_empty() else _cause_label(str(context.get("cause", "")))
	words.add_child(make_label(cause, Style.GREY, 19))
	menu = MenuList.new()
	menu.set_entries(["Recommencer depuis le dernier camp", "Retour au menu"])
	menu.set_entry_enabled(0, has_checkpoint)
	menu.activated.connect(_activate)
	content.add_child(menu)
	watch_focus(menu, false)


func _activate(index: int) -> void:
	if index == 0 and has_checkpoint:
		retry_camp.emit()
	elif index == 1:
		return_to_title.emit()


func _back() -> void:
	Style.play_cue(self, "ui_back")
	return_to_title.emit()


static func _cause_label(cause: String) -> String:
	match cause:
		"combat", "strike":
			return "Tombé au combat"
		"vat", "vat_dream", "z2_deep_vat_death":
			return "Englouti par la cuve"
		"trap", "beheading", "z0_lost_beauty_death", "z1_chute_death", "z3_well_death", \
				"z4_chair_death", "z5_cake_death", "z6_vial_death", "z7_socket_death", \
				"z8_sump_death", "z9_confession_death", "z10_sluice_death", \
				"z11_jester_box_death", "z11_candle_death":
			return "Victime d’un piège"
		"starvation", "hunger":
			return "Succombé à la faim"
		_:
			return "Succombé à ses blessures"
