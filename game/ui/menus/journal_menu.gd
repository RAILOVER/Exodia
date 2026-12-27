extends "res://ui/menus/menu_overlay.gd"

const Catalog = preload("res://systems/zone_catalog.gd")
const Slots = preload("res://ui/menus/save_slots.gd")
const NIGHT := [
	["Version de Medusa", "z7_system_record", ["version_1", "z7_unauthorized_key_heard"]],
	["Version des bas-fonds", "z7_lower_testimony", ["version_2", "s5_testimony", "z4_witness_heard"]],
	["Version du Démon", "z7_demon_vision", ["version_3", "z5_night_version_demon"]],
]

var state: Dictionary = {}


func _build() -> void:
	make_sections("Journal", "Z0 — Z11   /   TRACES ET TÉMOIGNAGES")
	var catalog := Catalog.load_gameplay()
	var flags: Dictionary = state.get("flags", {})
	var zone_id := str(state.get("zone", state.get("zone_id", ""))).to_lower()
	var short_id := zone_id.get_slice("_", 0)
	if short_id.is_empty():
		short_id = str(state.get("map", "")).get_slice("_", 0)
	var position := Slots.ZONE_IDS.keys().find(short_id)
	var zone := make_panel(body)
	var zone_data: Dictionary = catalog.zones.get(Slots.ZONE_IDS.get(short_id, ""), {})
	zone.add_child(make_label("Zone actuelle : %s" % zone_data.get("name", "Inconnue"), Style.BONE, 21))
	var progress := HBoxContainer.new()
	zone.add_child(progress)
	for index in range(Slots.ZONE_IDS.size()):
		var stamp := make_label("Z%d" % index, Style.RED if index == position else Style.BONE if index < position else Style.GREY, 17)
		stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		progress.add_child(stamp)

	var night := make_panel(body)
	night.add_child(make_label("LES TROIS VERSIONS DE LA NUIT", Style.GREY, 15))
	var versions: Dictionary = catalog.dialogues.get("z7_medusa_fragment", {}).get("nodes", {})
	for row: Array in NIGHT:
		var discovered := flags.has("z7_three_versions_gathered")
		for flag: String in row[2]:
			discovered = discovered or flags.has(flag)
		night.add_child(make_label(row[0], Style.BONE, 19))
		var copy := "Non élucidée"
		if discovered:
			copy = "Élucidée"
			if flags.has("z7_three_versions_gathered"):
				copy = str(versions.get(row[1], {}).get("text", copy))
		night.add_child(make_label(copy, Style.BONE if discovered else Style.GREY, 16))

	var notes := make_panel(body)
	notes.add_child(make_label("NOTES & INDICES DÉCOUVERTS", Style.GREY, 15))
	var recorded: Dictionary = {}
	for room: Dictionary in catalog.rooms.values():
		for event: Dictionary in room.get("events", []):
			var key := str(event.get("fragment", ""))
			if event.get("action") == "journal":
				key = "z0_journal_seen" if flags.has("z0_journal_seen") else "journal_seen"
			if key.is_empty() or not flags.has(key) or recorded.has(key) or not event.has("text"):
				continue
			recorded[key] = true
			notes.add_child(make_label(str(event.get("name", "Indice")), Style.BONE, 18))
			notes.add_child(make_label(str(event.text), Style.BONE, 16))
	if recorded.is_empty():
		notes.add_child(make_label("Aucun indice consigné.", Style.GREY, 16))
	add_reading_back_button()
