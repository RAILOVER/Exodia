extends RefCounted

const ROOT := "res://data/zones"
const ZONE_TABLES := ["enemies", "encounters", "dialogues"]

static func read_dictionary(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file != null:
		var value: Variant = JSON.parse_string(file.get_as_text())
		if value is Dictionary:
			return value
	push_error("Invalid JSON dictionary: " + path)
	return {}


static func directories(root: String = ROOT) -> PackedStringArray:
	var result := DirAccess.get_directories_at(root)
	result.sort()
	return result


static func load_gameplay(root: String = ROOT) -> Dictionary:
	var catalog := {"zones": {}, "rooms": {}, "enemies": {}, "encounters": {}, "dialogues": {}}
	for folder in directories(root):
		var path := root.path_join(folder)
		if not FileAccess.file_exists(path.path_join("zone.json")):
			continue
		var zone := read_dictionary(path.path_join("zone.json"))
		var prefix := str(zone.get("short_id", "")) + "_"
		var rooms: Dictionary = zone.get("rooms", {})
		if zone.get("id") != folder or prefix == "_" or not folder.begins_with(prefix) \
				or not rooms.has(zone.get("entry_room")):
			push_error("Invalid zone definition: " + path)
			continue
		catalog.zones[folder] = zone
		for id: String in rooms:
			if not _accept_id(catalog.rooms, id, prefix, path):
				continue
			var room: Dictionary = rooms[id]
			catalog.rooms[id] = room.duplicate(true)
			catalog.rooms[id]["zone"] = folder
			catalog.rooms[id]["interactions"] = room.get("events", []) + room.get("exits", [])
		for key: String in ZONE_TABLES:
			var definitions := read_dictionary(path.path_join(key + ".json"))
			for id: String in definitions:
				if _accept_id(catalog[key], id, prefix, path):
					catalog[key][id] = definitions[id]
	return catalog


static func _accept_id(table: Dictionary, id: String, prefix: String, path: String) -> bool:
	if table.has(id) or not id.begins_with(prefix):
		push_error("Duplicate or unprefixed zone ID %s in %s" % [id, path])
		return false
	return true


static func load_sounds(base_path: String, root: String = ROOT) -> Dictionary:
	var merged := read_dictionary(base_path)
	for folder in directories(root):
		var path := root.path_join(folder)
		if FileAccess.file_exists(path.path_join("zone.json")):
			_merge_tables(merged, read_dictionary(path.path_join("sounds.json")))
	return merged


static func _merge_tables(base: Dictionary, additions: Dictionary) -> void:
	for key: String in additions:
		if base.get(key) is Dictionary and additions[key] is Dictionary:
			_merge_tables(base[key], additions[key])
		else:
			base[key] = additions[key]


static func distance(tile: Array, interaction: Dictionary) -> int:
	if interaction.has("area"):
		var area: Array = interaction.area
		var dx := absi(int(tile[0]) - clampi(int(tile[0]), int(area[0]), int(area[0]) + int(area[2]) - 1))
		var dy := absi(int(tile[1]) - clampi(int(tile[1]), int(area[1]), int(area[1]) + int(area[3]) - 1))
		return dx + dy
	return absi(int(tile[0]) - int(interaction.x)) + absi(int(tile[1]) - int(interaction.y))


static func done_flag(interaction: Dictionary, field: String) -> String:
	return interaction.get("done_flag", str(interaction[field]) + "_done")


static func available(interaction: Dictionary, flags: Dictionary, check_locked: bool = true) -> bool:
	if interaction.has("fragment") and flags.has("shop_forgot_" + str(interaction.fragment)):
		return false
	if interaction.has("merchant") and flags.has("merchant_enemy_" + str(interaction.merchant) + "_hostile"):
		return false
	if interaction.has("requires_flag") and not flags.has(interaction.requires_flag):
		return false
	if interaction.has("excludes_flag") and flags.has(interaction.excludes_flag):
		return false
	for flag: String in interaction.get("requires_all_flags", []):
		if not flags.has(flag):
			return false
	if check_locked and interaction.has("requires_any_flag"):
		var found := false
		for flag: String in interaction.requires_any_flag:
			found = found or flags.has(flag)
		if not found:
			return false
	for field: String in ["enemy", "dialogue", "encounter"]:
		if interaction.has(field) and flags.has(done_flag(interaction, field)):
			return false
	return not (interaction.get("once", false) and flags.has(interaction.get("fragment")))
