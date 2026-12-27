extends RefCounted

const BAKED := "res://assets/baked/"
const LEGACY_ENEMIES := {"z0_sentinel": "sentinel", "z1_clockwork_patrol": "clockwork_patrol"}
static var _placeholder: Texture2D

static func room(zone: String, id: String, override_path := "") -> Texture2D:
	var fallback := BAKED + "explore/courtyard.png" if id == "z0_outside" else ""
	var path := _room_path(zone, id) + ".png"
	return _resolve(override_path, path) if not override_path.is_empty() else _resolve(path, fallback)

static func foreground(zone: String, id: String) -> Texture2D:
	return _resolve(_room_path(zone, id) + "_fg.png", "", false)

static func battle(zone: String, id: String) -> Texture2D:
	var fallback := BAKED + "battle/bg_gates.png" if zone == "z0_gates" else ""
	return _resolve(_room_path(zone, id) + "_battle.png", fallback)

static func enemy(id: String) -> Texture2D:
	var fallback := BAKED + ("npcs/z0_seductress.png" if id == "z0_mantis_bride" else "battle/%s_battle.png" % LEGACY_ENEMIES.get(id, id))
	return _resolve(BAKED + "enemies/" + id + ".png", fallback)

static func npc(id: String) -> Texture2D:
	return _resolve(BAKED + "npcs/" + id + ".png")

static func _room_path(zone: String, id: String) -> String:
	return BAKED + "zones/%s/%s" % [zone, id]

static func _resolve(path: String, fallback: String = "", placeholder: bool = true) -> Texture2D:
	for candidate: String in [path, fallback]:
		if not candidate.is_empty() and ResourceLoader.exists(candidate, "Texture2D"):
			var texture := ResourceLoader.load(candidate, "Texture2D") as Texture2D
			if texture != null:
				return texture
	if not placeholder:
		return null
	if _placeholder == null:
		var pixels := Image.create_empty(8, 8, false, Image.FORMAT_RGB8)
		pixels.fill(Color(0.12, 0.10, 0.12))
		_placeholder = ImageTexture.create_from_image(pixels)
	return _placeholder
