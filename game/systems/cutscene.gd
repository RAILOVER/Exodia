extends RefCounted

const DATA_DIR := "res://data/cutscenes"
const FALLBACK_DISSOLVE := "glyph_fade"
const FALLBACK_TINT := "bone"
const FALLBACK_DURATION := 2.8

static func load_catalog(dir_path: String = DATA_DIR) -> Dictionary:
	var result: Dictionary = {}
	var files: PackedStringArray = DirAccess.get_files_at(dir_path)
	files.sort()
	for file_name in files:
		if not file_name.ends_with(".json"):
			continue
		var full_path := dir_path.path_join(file_name)
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(full_path))
		if typeof(parsed) != TYPE_DICTIONARY:
			continue
		if parsed.has("cutscenes") and typeof(parsed.cutscenes) == TYPE_ARRAY:
			for entry in parsed.cutscenes:
				if typeof(entry) == TYPE_DICTIONARY and entry.has("id"):
					result[str(entry.id)] = _normalize(entry)
		elif parsed.has("id"):
			result[str(parsed.id)] = _normalize(parsed)
	return result

static func load_all(dir_path: String = DATA_DIR) -> Dictionary:
	return load_catalog(dir_path)

static func has_cutscene(id: String) -> bool:
	return load_all().has(id)

static func get_cutscene(id: String) -> Dictionary:
	var all := load_all()
	if all.has(id):
		return all[id].duplicate(true)
	return {}

static func ids() -> Array:
	var keys := load_all().keys()
	keys.sort()
	return keys

static func beat_count(def: Dictionary) -> int:
	return def.get("beats", []).size()

static func is_lethal(def: Dictionary) -> bool:
	return bool(def.get("lethal", false))

static func total_duration(def: Dictionary) -> float:
	var total := 0.0
	for beat in def.get("beats", []):
		total += float(beat.get("duration", FALLBACK_DURATION))
	return total

static func resolve_text(text: String, hero: Dictionary = {}, anchor_name: String = "") -> String:
	var hero_name := str(hero.get("name", "L'envoyé"))
	var anchor := anchor_name if anchor_name != "" else str(hero.get("anchor", "un nom oublié"))
	return text.replace("{hero}", hero_name).replace("{anchor}", anchor)

static func validate(def: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	if str(def.get("id", "")) == "":
		errors.append("missing cutscene id")
	var beats: Variant = def.get("beats", [])
	if typeof(beats) != TYPE_ARRAY or beats.is_empty():
		errors.append("cutscene %s has no beats" % str(def.get("id", "?")))
		return errors
	for i in range(beats.size()):
		var beat: Variant = beats[i]
		if typeof(beat) != TYPE_DICTIONARY:
			errors.append("beat %d is not a dictionary" % i)
			continue
		if str(beat.get("text", "")).strip_edges() == "":
			errors.append("cutscene %s beat %d has empty text" % [str(def.get("id", "?")), i])
		var frame := str(beat.get("frame", ""))
		if frame != "" and not ResourceLoader.exists(frame) and not FileAccess.file_exists(frame):
			errors.append("cutscene %s beat %d missing frame %s" % [str(def.get("id", "?")), i, frame])
	return errors

static func _normalize(raw: Dictionary) -> Dictionary:
	var out: Dictionary = raw.duplicate(true)
	var normalized_beats: Array = []
	for beat in out.get("beats", []):
		if typeof(beat) != TYPE_DICTIONARY:
			continue
		var row: Dictionary = beat.duplicate(true)
		row["id"] = str(row.get("id", "beat_%d" % normalized_beats.size()))
		row["frame"] = str(row.get("frame", ""))
		row["speaker"] = str(row.get("speaker", ""))
		row["text"] = str(row.get("text", ""))
		row["duration"] = maxf(0.4, float(row.get("duration", FALLBACK_DURATION)))
		row["dissolve"] = str(row.get("dissolve", FALLBACK_DISSOLVE))
		row["tint"] = str(row.get("tint", FALLBACK_TINT))
		row["cue"] = str(row.get("cue", ""))
		row["shake"] = bool(row.get("shake", false))
		normalized_beats.append(row)
	out["beats"] = normalized_beats
	out["lethal"] = bool(out.get("lethal", false))
	out["title"] = str(out.get("title", out.get("id", "")))
	out["proposition"] = str(out.get("proposition", "[PROPOSITION]"))
	return out
