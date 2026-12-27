extends VBoxContainer

const Hud = preload("res://ui/hud_icons.gd")
const Characters = preload("res://systems/characters.gd")
const CLASSES := {"sworn_blade": 0, "berserker": 0, "mechanist": 0, "shade": 1,
	"huntsman": 1, "surgeon": 1, "confessor": 2, "occultist": 2}
const LINEAGES := {"human": 0, "dwarf": 0, "smallfolk": 1, "marcher": 1, "elf": 2}
const STATS := ["Force", "Dextérité", "Constitution", "Intelligence", "Sagesse", "Charisme"]


func show_draft(draft: Dictionary, data: Dictionary) -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	var images := HBoxContainer.new()
	images.size_flags_vertical = SIZE_EXPAND_FILL
	for entry: Array in [
		["hero_back", CLASSES[draft.class_id], data.classes[draft.class_id].name],
		["portrait", LINEAGES[draft.lineage], data.lineages[draft.lineage].name]
	]:
		var panel := VBoxContainer.new()
		panel.size_flags_horizontal = SIZE_EXPAND_FILL
		var portrait := Hud.art("res://assets/baked/battle/%s_%d.png" % [entry[0], entry[1]], Vector2(120, 120))
		portrait.size_flags_vertical = SIZE_EXPAND_FILL
		panel.add_child(portrait)
		var caption := Label.new()
		caption.text = entry[2]
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		panel.add_child(caption)
		images.add_child(panel)
	add_child(images)
	var scores := HBoxContainer.new()
	scores.alignment = BoxContainer.ALIGNMENT_CENTER
	var spent := 0
	for index: int in range(Characters.ABILITIES.size()):
		var ability: String = Characters.ABILITIES[index]
		var base := int(draft.abilities[ability])
		spent += int(Characters.POINT_COST[base - 8])
		var bonus := 2 if draft.bonus_two == ability else (1 if draft.bonus_one == ability else 0)
		scores.add_child(Hud.meter("stat_" + ability, base + bonus, 17, Hud.AMBER, 28, 24,
			"%s : %d" % [STATS[index], base + bonus]))
	add_child(scores)
	var budget := Hud.meter("item", spent, 27, Hud.RED if spent > 27 else Hud.VIOLET, 140, 24, "Points : %d / 27" % spent)
	budget.size_flags_horizontal = SIZE_SHRINK_CENTER
	add_child(budget)
