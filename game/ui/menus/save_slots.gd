extends RefCounted

const SLOT_COUNT := 3
const AUTOMATIC_SLOT := SLOT_COUNT + 1
const DEFAULT_DIRECTORY := "user://"
const LEGACY_FILENAME := "camp-save.json"
const LEGACY_ROOMS := {"outside": "z0_outside", "guardroom": "z0_guardroom", "upper_city": "z1_upper_city"}
const ZONE_IDS := {
	"z0": "z0_gates", "z1": "z1_upper_city", "z2": "z2_vat_gardens", "z3": "z3_passage",
	"z4": "z4_undercity", "z5": "z5_scientist_home", "z6": "z6_laboratory", "z7": "z7_medusa_heart",
	"z8": "z8_catacombs", "z9": "z9_chapel", "z10": "z10_docks", "z11": "z11_circus",
}

var base_dir: String


func _init(directory := DEFAULT_DIRECTORY) -> void:
	base_dir = directory


func list_slots(include_automatic := true) -> Array[Dictionary]:
	var slots: Array[Dictionary] = []
	for slot in range(1, SLOT_COUNT + 1):
		var record := _read_slot(slot)
		slots.append({"slot": slot, "empty": true} if record.is_empty() else record)
	if include_automatic:
		var automatic := _load_automatic()
		if not automatic.is_empty():
			slots.append(automatic)
	return slots


func has_any_save() -> bool:
	return latest_slot_index() != -1


func latest_slot_index() -> int:
	var latest := -1
	var saved_at := ""
	for record: Dictionary in list_slots():
		if not record.empty and (latest == -1 or record.saved_at > saved_at):
			latest = record.slot
			saved_at = record.saved_at
	return latest


func save_slot(slot: int, snapshot: Dictionary, play_time_sec: int = 0) -> bool:
	if not _valid_slot(slot):
		return false
	var record := _record(slot, snapshot, play_time_sec, _timestamp(Time.get_unix_time_from_system()))
	if record.is_empty():
		return false
	var path := _slot_path(slot)
	var temporary := path + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return false
	var written := file.store_string(JSON.stringify(record, "", true, true))
	file.close()
	if written and DirAccess.rename_absolute(temporary, path) == OK:
		return true
	DirAccess.remove_absolute(temporary)
	return false


func load_slot(slot: int) -> Dictionary:
	if slot == AUTOMATIC_SLOT:
		return _load_automatic()
	if not _valid_slot(slot):
		return {}
	return _read_slot(slot)


func delete_slot(slot: int) -> bool:
	if slot == AUTOMATIC_SLOT:
		return DirAccess.remove_absolute(base_dir.path_join(LEGACY_FILENAME)) == OK
	if not _valid_slot(slot):
		return false
	return DirAccess.remove_absolute(_slot_path(slot)) == OK


static func format_play_time(seconds: int) -> String:
	seconds = maxi(0, seconds)
	@warning_ignore("integer_division")
	return "%02d:%02d:%02d" % [seconds / 3600, seconds / 60 % 60, seconds % 60]


func _slot_path(slot: int) -> String:
	return base_dir.path_join("save_slot_%d.json" % slot)


func _read_slot(slot: int) -> Dictionary:
	var parsed := _read_json(_slot_path(slot))
	if parsed.get("slot") != slot or not parsed.get("snapshot") is Dictionary \
			or not parsed.get("saved_at") is String or parsed.saved_at.is_empty():
		return {}
	return _record(slot, parsed.snapshot, _integer_value(parsed.get("play_time_sec")), parsed.saved_at)


func _load_automatic() -> Dictionary:
	var path := base_dir.path_join(LEGACY_FILENAME)
	var parsed := _read_json(path)
	if parsed.get("version") != 1 or not parsed.get("checkpoint") is Dictionary:
		return {}
	var saved_at: Variant = parsed.get("saved_at")
	var timestamp := float(saved_at) if (saved_at is float or saved_at is int) \
		and is_finite(float(saved_at)) else float(FileAccess.get_modified_time(path))
	return _record(AUTOMATIC_SLOT, parsed.checkpoint, 0, _timestamp(timestamp))


static func _record(slot: int, snapshot: Dictionary, play_time_sec: int, saved_at: String) -> Dictionary:
	var map_id: Variant = snapshot.get("map", snapshot.get("map_id"))
	if not map_id is String or map_id.is_empty():
		return {}
	map_id = LEGACY_ROOMS.get(map_id, map_id)
	var zone_id: Variant = snapshot.get("zone", snapshot.get("zone_id", ""))
	var zone_key: String = zone_id.to_lower().get_slice("_", 0) if zone_id is String else ""
	if zone_key not in ZONE_IDS:
		zone_key = map_id.get_slice("_", 0)
	var canonical_zone: String = ZONE_IDS.get(zone_key, "")
	var party: Variant = snapshot.get("party")
	if not party is Array or party.size() != 3:
		return {}
	var summaries: Array[Dictionary] = []
	for index in party.size():
		var hero: Variant = party[index]
		if not hero is Dictionary or not hero.get("name") is String:
			return {}
		summaries.append({
			"name": hero.name,
			"hp": _integer_value(hero.get("hp")),
			"max_hp": _integer_value(hero.get("hp_max", hero.get("max_hp"))),
			"humanism": _integer_value(hero.get("humanism")),
			"dead": hero.get("dead", false) == true,
			"portrait_index": index,
		})
	var zone_name := "Zone inconnue"
	if not canonical_zone.is_empty():
		var zone := _read_json("res://data/zones/%s/zone.json" % canonical_zone)
		zone_name = str(zone.get("name", zone_name))
	return {
		"slot": slot, "empty": false, "saved_at": saved_at, "play_time_sec": maxi(0, play_time_sec),
		"zone_id": canonical_zone if not canonical_zone.is_empty() else str(zone_id),
		"zone_name": zone_name, "map_id": map_id, "party": summaries, "snapshot": snapshot,
	}


static func _valid_slot(slot: int) -> bool:
	return slot >= 1 and slot <= SLOT_COUNT


static func _timestamp(unix_time: float) -> String:
	var seconds := floori(unix_time)
	var fraction := mini(999999, floori((unix_time - seconds) * 1000000.0))
	return "%s.%06dZ" % [Time.get_datetime_string_from_unix_time(seconds), fraction]


static func _integer_value(value: Variant) -> int:
	if (value is int or value is float) and is_finite(float(value)):
		return int(value)
	return 0


static func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return {}
	return json.data
