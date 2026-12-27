extends "res://ui/menus/menu_overlay.gd"

const Catalog = preload("res://systems/zone_catalog.gd")
const NIGHT := [
	["Version de Medusa", "z7_system_record", ["version_1", "z7_unauthorized_key_heard"]],
	["Version des bas-fonds", "z7_lower_testimony", ["version_2", "s5_testimony", "z4_witness_heard"]],
	["Version du Démon", "z7_demon_vision", ["version_3", "z5_night_version_demon"]],
]

var state: Dictionary = {}


func _build() -> void:
	make_sections("Journal")
	var catalog := Catalog.load_gameplay()
	var flags: Dictionary = state.get("flags", {})
	var zone_id := str(state.get("zone", state.get("zone_id", ""))).to_lower()
	var room: Dictionary = catalog.rooms.get(state.get("map", ""), {})
	var zone := make_panel(body)
	var zone_data: Dictionary = catalog.zones.get(room.get("zone", zone_id), {})
	var current_zone := HBoxContainer.new()
	zone.add_child(current_zone)
	var short_id := str(zone_data.get("short_id", "")).to_upper()
	if not short_id.is_empty():
		current_zone.add_child(make_label(short_id, Style.RED, 17))
	current_zone.add_child(make_label("Zone actuelle : %s" % zone_data.get("name", "Inconnue"), Style.BONE, 21))

	var night := make_panel(body)
	var has_docks_version := flags.has("z10_fourth_version")
	var has_three_versions := flags.has("z7_three_versions_gathered")
	night.add_child(make_label(
		"LES VERSIONS DE LA NUIT" if has_docks_version else "LES TROIS VERSIONS DE LA NUIT", Style.GREY, 15))
	var versions: Dictionary = catalog.dialogues.get("z7_medusa_fragment", {}).get("nodes", {})
	for row: Array in NIGHT:
		var discovered := has_three_versions
		for flag: String in row[2]:
			discovered = discovered or flags.has(flag)
		var copy := str(versions.get(row[1], {}).get("text", "Élucidée")) if has_three_versions else ("Élucidée" if discovered else "Non élucidée")
		_add_testimony(night, row[0], copy, discovered)
	if has_docks_version:
		_add_testimony(night, "Version de La Passeuse", str(versions.get("z7_docks_version", {}).get("text", "Élucidée")), true)

	var notes := make_panel(body)
	notes.add_child(make_label("NOTES & INDICES DÉCOUVERTS", Style.GREY, 15))
	var recorded: Dictionary = {}
	for area: Dictionary in catalog.rooms.values():
		for event: Dictionary in area.get("events", []):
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


func _add_testimony(panel: VBoxContainer, title: String, copy: String, discovered: bool) -> void:
	panel.add_child(make_label(title, Style.BONE, 19))
	panel.add_child(make_label(copy, Style.BONE if discovered else Style.GREY, 16))
