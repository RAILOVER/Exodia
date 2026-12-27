extends RefCounted

const Characters = preload("res://systems/characters.gd")

static func available(option: Dictionary, hero: Dictionary, flags: Dictionary, implants: Dictionary = {}) -> bool:
	if option.has("class_id") and option.class_id != hero.class_id: return false
	if option.has("lineage") and option.lineage != hero.lineage: return false
	if option.has("min_humanism") and hero.humanism < option.min_humanism: return false
	if option.has("max_humanism") and hero.humanism > option.max_humanism: return false
	if option.has("min_chrome") and hero.chrome < option.min_chrome and not hero.implants.values().has("auxiliary_cortex"): return false
	if option.has("requires_flag") and not flags.has(option.requires_flag): return false
	if option.has("excludes_flag") and flags.has(option.excludes_flag): return false
	if option.has("requires_item") and int(hero.items.get(option.requires_item, 0)) <= 0: return false
	if option.has("lacks_implant") and implants.has(option.lacks_implant) \
			and not Characters.can_fit_story_implant(hero, implants[option.lacks_implant], option.lacks_implant): return false
	for item: String in option.get("cost", {}):
		if int(hero.items.get(item, 0)) < int(option.cost[item]): return false
	return true

static func edge(row: Dictionary, state: Dictionary, hero: Dictionary) -> int:
	var advantage: bool = int(row.get("edge", 0)) > 0 or state.flags.has(row.get("advantage_flag", ""))
	var disadvantage: bool = int(row.get("edge", 0)) < 0 or state.flags.has(row.get("disadvantage_flag", ""))
	disadvantage = disadvantage or (row.get("dark_disadvantage", false) and state.get("mist", {}).get("dark", false))
	disadvantage = disadvantage or (row.get("wounded_disadvantage", false) and not hero.injuries.is_empty())
	return int(advantage) - int(disadvantage)

static func roll_text(roll: Dictionary) -> String:
	if roll.is_empty(): return ""
	var faces: Array[String] = []
	for face: int in roll.faces: faces.append(str(face))
	var mode: String = " · avantage" if roll.edge > 0 else (" · désavantage" if roll.edge < 0 else "")
	var rerolls: Array[String] = []
	for face: int in roll.rerolls: rerolls.append(str(face))
	var retries: String = " ↻ " + " / ".join(rerolls) if not rerolls.is_empty() else ""
	return "D20 : %s%s%s → %d %+d = %d · DD %d · %s" % [
		" / ".join(faces), retries, mode, roll.natural, int(roll.total) - int(roll.natural),
		roll.total, roll.dc, "Réussite" if roll.success else "Échec"]
