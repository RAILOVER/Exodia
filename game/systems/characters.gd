extends RefCounted

const ABILITIES := ["str", "dex", "con", "int", "wis", "cha"]
const POINT_COST := [0, 1, 2, 3, 4, 5, 7, 9]
const FEAT_ALIASES := {"healer": "field_medic", "durable": "hardy"}

static func modifier(score: int) -> int:
	return floori((score - 10) / 2.0)

static func is_integer(value: Variant) -> bool:
	return value is int or (value is float and is_finite(value) and floor(value) == value)

static func build(sheet: Dictionary, slot: int, data: Dictionary) -> Dictionary:
	var lineage: Variant = sheet.get("lineage")
	var background: Variant = sheet.get("background")
	var class_id: Variant = sheet.get("class_id")
	var feat: Variant = sheet.get("feat")
	feat = FEAT_ALIASES.get(feat, feat)
	var anchor: Variant = sheet.get("anchor")
	var temperament: Variant = sheet.get("temperament")
	var hero_name: Variant = sheet.get("name")
	var rank: Variant = sheet.get("rank")
	var loadout: Variant = sheet.get("loadout")
	var bond: Variant = sheet.get("bond")
	var bases: Variant = sheet.get("abilities")
	var bonus_two: Variant = sheet.get("bonus_two")
	var bonus_one: Variant = sheet.get("bonus_one")
	var picks: Variant = sheet.get("skills")
	var appearance: Variant = sheet.get("appearance")
	if not (lineage in data.lineages and background in data.backgrounds and class_id in data.classes \
			and feat in data.feats and anchor in data.anchors and temperament in data.temperaments):
		return {}
	if not (hero_name is String and not hero_name.strip_edges().is_empty() and hero_name.length() <= 20 \
			and rank in ["front", "back"] and is_integer(bond) and bond >= 0 and bond < 3 and bond != slot):
		return {}
	if not (bases is Dictionary and bases.size() == ABILITIES.size() and bonus_two in ABILITIES \
			and bonus_one in ABILITIES and bonus_two != bonus_one and picks is Array and appearance is Dictionary):
		return {}
	var scores: Dictionary = {}
	var spent: int = 0
	for ability: String in ABILITIES:
		var score: Variant = bases.get(ability)
		if not is_integer(score) or score < 8 or score > 15:
			return {}
		spent += int(POINT_COST[int(score) - 8])
		scores[ability] = int(score) + (2 if ability == bonus_two else 0) + (1 if ability == bonus_one else 0)
	if spent > 27:
		return {}
	if feat == "silver_tongue": scores.cha += 1
	var job: Dictionary = data.classes[class_id]
	var origin: Dictionary = data.backgrounds[background]
	if not is_integer(loadout) or loadout < 0 or loadout >= job.kits.size():
		return {}
	var kit: Dictionary = job.kits[int(loadout)]
	if lineage == "smallfolk" and kit.get("heavy", false):
		return {}
	var known: Array = origin.skills.duplicate()
	for passive: String in job.get("fixed", []) + data.lineages[lineage].get("fixed", []):
		if passive not in known:
			known.append(passive)
	var unrestricted: int = int(lineage == "human") + origin.skills.size() + job.get("fixed", []).size() \
		+ data.lineages[lineage].get("fixed", []).size() - known.size()
	if picks.size() != int(job.choices) + unrestricted:
		return {}
	var outside_class: int = 0
	for skill: Variant in picks:
		if skill not in data.skills or skill in known:
			return {}
		if skill not in job.skills:
			outside_class += 1
		known.append(skill)
	if outside_class > unrestricted:
		return {}
	var look: Dictionary = {}
	for key: String in data.appearance:
		var choice: Variant = appearance.get(key, 0)
		if not is_integer(choice) or choice < 0 or choice >= int(data.appearance[key]):
			return {}
		look[key] = int(choice)
	var pronoun: Variant = appearance.get("pronoun", "iel")
	if pronoun not in ["elle", "il", "iel"]:
		return {}
	look.pronoun = pronoun
	var hp: int = int(job.hit_die) + modifier(scores.con) + int(lineage == "dwarf") + (2 if feat == "tough" else 0)
	var items: Dictionary = {"ration": 2, "torch": 1, "bandage": 1, "coins": 10}
	for pack: Dictionary in [origin.items, kit.get("items", {})]:
		for item: String in pack:
			items[item] = int(items.get(item, 0)) + int(pack[item])
	var hero := {
		"slot": slot, "name": hero_name.strip_edges(), "lineage": lineage, "background": background,
		"class_id": class_id, "feat": feat, "feats": [feat], "level": 1, "advancements": [],
		"dex_cap": int(kit.get("dex_cap", 10)), "anchor": anchor, "bond": int(bond), "temperament": temperament,
		"states": {}, "technique_uses": {}, "spent_slots": [0, 0, 0],
		"rank": rank, "appearance": look, "abilities": scores, "skills": known, "saves": job.saves.duplicate(),
		"weapon": kit.weapon, "secondary": kit.get("secondary", ""), "shield": kit.get("shield", false),
		"ac": int(kit.armor) + mini(modifier(scores.dex), int(kit.get("dex_cap", 10))) + (2 if kit.get("shield", false) else 0),
		"items": items, "hp": hp, "hp_max": hp, "humanism": 100, "humanism_max": 100, "tier": "whole",
		"chrome": 0, "implants": {}, "scars": 0, "sequelae": {}, "satiety": 100, "resolve": 0,
		"death_failures": 0, "death_successes": 0, "carried": false, "dead": false, "endured": false,
		"injuries": {}, "addressed": 0, "torch_steps": 0, "lucky_uses": 2 if feat == "lucky" else 0
	}
	hero.ac += dual_wield_armor(hero, data.weapons)
	return hero

static func has_feat(hero: Dictionary, feat: String) -> bool:
	if feat == "flesh_first" and not hero.get("implants", {}).is_empty(): return false
	return hero.feat == feat or feat in hero.get("feats", [])

static func proficiency(hero: Dictionary) -> int:
	return 2 + int(hero.get("level", 1) >= 5) + int(hero.get("level", 1) >= 9)

static func technique_limit(hero: Dictionary, rule: Dictionary) -> int:
	match rule.get("limit", 0):
		"proficiency": return proficiency(hero)
		"kit": return maxi(0, 3 + modifier(hero.abilities.wis))
		var limit: return int(limit)

static func hp_gain(hero: Dictionary, job: Dictionary) -> int:
	return maxi(1, ceili((int(job.hit_die) + 1) / 2.0) + modifier(hero.abilities.con)
		+ int(hero.lineage == "dwarf") + 2 * int(has_feat(hero, "tough")))

static func dual_wield_armor(hero: Dictionary, weapons: Dictionary) -> int:
	if not has_feat(hero, "dual_wielder") or hero.injuries.get("right_arm") == "lost" or hero.injuries.get("left_arm") == "lost":
		return 0
	return int(weapons.has(hero.weapon) and weapons.has(hero.secondary)
		and not weapons[hero.weapon].get("two_handed", false) and not weapons[hero.secondary].get("two_handed", false))

static func skill_bonus(hero: Dictionary, skill: String, data: Dictionary) -> int:
	return modifier(hero.abilities[data.skills[skill].ability]) + (proficiency(hero) if skill in hero.skills else 0)
