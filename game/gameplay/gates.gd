extends Control

const Session = preload("res://systems/session.gd")
const Characters = preload("res://systems/characters.gd")
const SIGILS := "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789@%&*"

var _session: Session
var _coop: CoopSession
var _data: Dictionary
var _state: Dictionary
var _slot := 0
var _page := 0
var _draft: Dictionary
var _actions: VBoxContainer
var _view: Label
var _title: Label
var _log: Label
var _lines: Array[String] = []
var _combat_card := false
var _trap_playing := false
var _trap_revision := -1

func bind_coop(coop: CoopSession) -> void:
	_coop = coop
	_slot = -1

func _ready() -> void:
	if _coop == null:
		_session = Session.new()
		_data = _session.catalog()
		_session.state_changed.connect(_render)
		_session.event_emitted.connect(_event)
	else:
		_data = _coop.gameplay_catalog()
		_coop.state_updated.connect(_render)
		_coop.event_received.connect(_event)
		_coop.lobby_updated.connect(_on_lobby_updated)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["top", "bottom", "left", "right"]: margin.add_theme_constant_override("margin_" + side, 12)
	add_child(margin)
	var body := VBoxContainer.new()
	margin.add_child(body)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 23)
	body.add_child(_title)
	var middle := HBoxContainer.new()
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(middle)
	_view = Label.new()
	_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_view.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	middle.add_child(_view)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.x = 350
	middle.add_child(scroll)
	_actions = VBoxContainer.new()
	_actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_actions)
	_log = Label.new()
	_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(_log)
	if _coop == null:
		_preset(0)
	_render(_current_state())

func _current_state() -> Dictionary:
	return _session.snapshot() if _coop == null else _coop.state

func _on_lobby_updated(_players: Array[Dictionary]) -> void:
	if not _current_state().is_empty():
		_render(_current_state())

func _send(kind: String, actor: int, fields: Dictionary = {}) -> void:
	var command: Dictionary = fields.duplicate(true)
	command.merge({"type": kind, "actor": actor, "revision": _state.revision}, true)
	var accepted: bool
	if _coop == null:
		accepted = _session.dispatch(command)
	elif kind == "load" and _is_offline():
		accepted = _coop._dispatch_trusted(command)
	else:
		accepted = _coop.submit_gameplay(command) == OK
	if not accepted:
		_log.text = "Action indisponible pour cet envoyé.\n" + "\n".join(_lines)

func _button(label: String, action: Callable) -> void:
	var button := Button.new()
	button.text = label
	button.pressed.connect(action)
	_actions.add_child(button)

func _action(label: String, type: String, actor: int, fields: Dictionary = {}) -> void:
	if _state.mode not in ["creation", "defeat"] and _state.party[actor].hp <= 0: return
	if _coop != null and not (_coop.is_game_host() if type == "start" else _coop.can_control_slot(actor)):
		return
	_button(label, _send.bind(type, actor, fields))

func _heading(text: String) -> void:
	var label := Label.new()
	label.text = text
	_actions.add_child(label)

func _render(snapshot: Dictionary) -> void:
	if snapshot.is_empty():
		return
	_state = snapshot
	for child: Node in _actions.get_children():
		_actions.remove_child(child)
		child.queue_free()
	if _coop != null:
		_button("Quitter la partie", _coop.leave_lobby)
	if _state.mode == "creation":
		_render_creation()
		return
	_view.add_theme_font_size_override("font_size", 15)
	_view.remove_theme_font_override("font")
	_title.text = _data.gates[_state.map].name
	match _state.mode:
		"map": _render_map()
		"combat": _render_combat()
		"dialogue", "special": _render_story()
		"vat": _render_vat()
		"defeat":
			var hero: Dictionary = _state.party[_state.context.actor]
			if _trap_playing:
				_title.text = "La Belle égarée"
				_view.text = "          @   @\n           @ @\n            &\n\nLes silhouettes se rejoignent. Puis le silence."
				if _trap_revision != int(_state.revision):
					_trap_revision = int(_state.revision)
					_play_trap()
			else:
				_title.text = "Défaite des trois"
				_view.text = "%s est mort.\nLes autres ne peuvent pas continuer." % hero.name
				if _state.context.cause == "lost_beauty_death":
					_view.text = "            o\n          / † \\\n\nLa lame surgit. La tête roule aux pieds des témoins.\n\n" + _view.text
				_action("Reprendre au dernier feu", "restore", _state.leader)
		"summary":
			_title.text = "Les Portes — Bilan"
			_view.text = _party_text() + "\n\nPas : %d\nPoterne : %s\nSentinelle : %s\nCuve : traversée" % [
				_state.steps, "clé trouvée" if _state.party.any(func(hero: Dictionary) -> bool: return hero.items.has("postern_key")) else "sans clé",
				"neutralisée" if _state.flags.has("sentinel_done") else "évitée"]
			_action("Revenir au corps de garde", "continue", _state.leader)

func _play_trap() -> void:
	await get_tree().create_timer(0.9).timeout
	_view.text = ""
	await get_tree().create_timer(1.0).timeout
	_trap_playing = false
	if _state.mode == "defeat": _render(_current_state())

func _event(event: Dictionary) -> void:
	match event.type:
		"roll":
			var bonuses: Array[String] = []
			for label: String in event.bonuses:
				bonuses.append("%s %+d" % [label, event.bonuses[label]])
			_lines.append("%s : d20 %s → %d ; %s = %d / DD %d (%s)" % [
				event.label, str(event.faces), event.natural, ", ".join(bonuses), event.total, event.dc,
				"réussi" if event.success else "raté"])
		"damage_roll": _lines.append("Dégâts : %s → %d" % [str(event.roll.faces), event.roll.total])
		"cutscene":
			if event.id == "lost_beauty_death": _trap_playing = true
		"telegraph": _lines.append("%s vise le bras de %s." % [event.attack, _current_state().party[event.actor].name])
		"witness_clue": pass
		"restored": _lines.clear()
		"vat_vision": _lines.append("Un instant, la vision vous rend 2 PV qui ne vous appartiennent pas.")
		"vat_phase": _lines.append("La cuve : " + str(event.phase))
		"zone_broken": _lines.append("Zone détruite : " + str(event.zone))
		_:
			if event.has("text"): _lines.append(event.text)
	while _lines.size() > 4: _lines.pop_front()
	_log.text = "\n".join(_lines)

func _preset(index: int) -> void:
	_draft = _data.characters.presets[index].duplicate(true)
	_draft.bond = (_slot + 1) % 3
	_draft.appearance.sigil = _slot

func _select_preset(index: int) -> void:
	_preset(index)
	_render(_state)

func _field(key: String, value: Variant) -> void:
	_draft[key] = value
	if key == "class_id": _draft.loadout = 0
	_render(_state)

func _goto(page: int) -> void:
	_page = page
	_render(_state)

func _next_slot() -> void:
	if Characters.build(_draft, _slot, _data.characters).is_empty():
		_log.text = "Fiche invalide : vérifiez les points, les compétences, l’équipement et le lien."
		return
	_send("create", _slot, {"sheet": _draft})
	if _coop != null:
		return
	_slot += 1
	_page = 0
	if _slot < 3: _preset(_slot)
	_render(_session.snapshot())

func _dictionary_choices(key: String, values: Dictionary) -> void:
	for id: String in values:
		var entry: Variant = values[id]
		var label: String = entry.name if entry is Dictionary else str(entry)
		_button(("%s " % ("✓" if _draft[key] == id else " ")) + label, _field.bind(key, id))

func _number(label: String, value: int, minimum: int, maximum: int, change: Callable) -> void:
	var row := HBoxContainer.new()
	var name_label := Label.new()
	name_label.text = label
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	var spin := SpinBox.new()
	spin.min_value = minimum
	spin.max_value = maximum
	spin.value = value
	spin.value_changed.connect(change)
	row.add_child(spin)
	_actions.add_child(row)

func _set_score(value: float, ability: String) -> void:
	_draft.abilities[ability] = int(value)
	_creation_preview()

func _set_look(value: float, key: String) -> void:
	_draft.appearance[key] = int(value)

func _set_skill(skill: String) -> void:
	if skill in _draft.skills: _draft.skills.erase(skill)
	else: _draft.skills.append(skill)
	_render(_state)

func _creation_preview() -> void:
	var spent := 0
	for ability: String in Characters.ABILITIES: spent += int(Characters.POINT_COST[int(_draft.abilities[ability]) - 8])
	_view.text = "%s\n\n%s · %s · %s\n\nPoints : %d / 27\n%s\nBonus +2 : %s · +1 : %s\n\nCompétences choisies : %s" % [
		_draft.name, _data.characters.lineages[_draft.lineage].name, _data.characters.backgrounds[_draft.background].name,
		_data.characters.classes[_draft.class_id].name, spent, str(_draft.abilities), _draft.bonus_two, _draft.bonus_one, ", ".join(_draft.skills)]

func _is_offline() -> bool:
	return _coop == null or (_coop.is_game_host() and _coop.transport.mode == NetTransport.MODE_SOLO)

func _has_camp_save() -> bool:
	return FileAccess.file_exists(Session.SAVE_PATH)

func _render_creation() -> void:
	if _is_offline() and _has_camp_save():
		_action("Charger le dernier feu", "load", 0)
	if _coop != null and not _prepare_coop_sheet():
		var complete: bool = _state.party.all(func(hero: Dictionary) -> bool: return not hero.is_empty())
		_title.text = "Les Portes — Choisir le meneur" if complete else "Les Portes — Création en cours"
		_view.text = _party_text()
		if complete and _coop.is_game_host():
			for hero: Dictionary in _state.party:
				_action(hero.name, "start", hero.slot)
		else:
			_heading("En attente des autres envoyés.")
		return
	if _slot >= 3:
		_title.text = "Les Portes — Choisir le meneur"
		_view.text = _party_text()
		for hero: Dictionary in _state.party:
			_action(hero.name, "start", hero.slot)
		return
	var steps: Array[String] = ["Lignée", "Historique", "Classe", "Caractéristiques", "Compétences",
		"Don", "Équipement et rang", "Ancrage, Lien, Tempérament", "Apparence et nom"]
	_title.text = "Envoyé %d / 3 — %d. %s" % [_slot + 1, _page + 1, steps[_page]]
	_creation_preview()
	if _page == 0:
		for index in _data.characters.presets.size():
			_button("Prêt à jouer : " + _data.characters.presets[index].name, _select_preset.bind(index))
		_dictionary_choices("lineage", _data.characters.lineages)
	elif _page == 1: _dictionary_choices("background", _data.characters.backgrounds)
	elif _page == 2: _dictionary_choices("class_id", _data.characters.classes)
	elif _page == 3:
		for ability: String in Characters.ABILITIES:
			_number(ability.to_upper(), _draft.abilities[ability], 8, 15, _set_score.bind(ability))
		for key: String in ["bonus_two", "bonus_one"]:
			_heading("Bonus +2" if key == "bonus_two" else "Bonus +1")
			for ability: String in Characters.ABILITIES:
				_button(ability.to_upper(), _field.bind(key, ability))
	elif _page == 4:
		var job: Dictionary = _data.characters.classes[_draft.class_id]
		_heading("%d choix de classe, plus les choix libres." % job.choices)
		_heading("Historique : " + ", ".join(_data.characters.backgrounds[_draft.background].skills))
		for skill: String in _data.characters.skills:
			_button(("%s " % ("✓" if skill in _draft.skills else " ")) + _data.characters.skills[skill].name, _set_skill.bind(skill))
	elif _page == 5: _dictionary_choices("feat", _data.characters.feats)
	elif _page == 6:
		var kits: Array = _data.characters.classes[_draft.class_id].kits
		for index in kits.size():
			var kit: Dictionary = kits[index]
			_button(("%s " % ("✓" if _draft.loadout == index else " ")) + kit.weapon, _field.bind("loadout", index))
		_dictionary_choices("rank", {"front": "Avant", "back": "Arrière"})
	elif _page == 7:
		_dictionary_choices("anchor", _data.characters.anchors)
		for slot in range(3):
			if slot != _slot: _button("Lien : envoyé %d%s" % [slot + 1, " ✓" if _draft.bond == slot else ""], _field.bind("bond", slot))
		_dictionary_choices("temperament", _data.characters.temperaments)
	else:
		var input := LineEdit.new()
		input.text = _draft.name
		input.max_length = 20
		input.text_changed.connect(func(value: String) -> void: _draft.name = value)
		_actions.add_child(input)
		for key: String in _data.characters.appearance:
			_number(key, int(_draft.appearance.get(key, 0)), 0, int(_data.characters.appearance[key]) - 1, _set_look.bind(key))
		var pronoun := OptionButton.new()
		var pronouns: Array[String] = ["iel", "elle", "il"]
		for value: String in pronouns: pronoun.add_item(value)
		pronoun.select(pronouns.find(_draft.appearance.get("pronoun", "iel")))
		pronoun.item_selected.connect(func(index: int) -> void: _draft.appearance.pronoun = pronouns[index])
		_actions.add_child(pronoun)
	if _page < steps.size() - 1: _button("Étape suivante", _goto.bind(_page + 1))
	if _page > 0: _button("Étape précédente", _goto.bind(_page - 1))
	_button("Valider cette fiche", _next_slot)

func _prepare_coop_sheet() -> bool:
	if _slot >= 0 and _state.party[_slot].is_empty() and _coop.can_control_slot(_slot):
		return true
	_slot = -1
	for slot: int in range(3):
		if _state.party[slot].is_empty() and _coop.can_control_slot(slot):
			_slot = slot
			_page = 0
			_preset(slot)
			return true
	return false

func _party_text() -> String:
	var rows: Array[String] = []
	for hero: Dictionary in _state.party:
		if hero.is_empty(): continue
		rows.append("%s %s · %d/%d PV%s · Humanisme %d/%d (%s) · Satiété %d\n%s" % [
			SIGILS[hero.appearance.sigil], hero.name, hero.hp, hero.hp_max, " (porté)" if hero.carried else "", hero.humanism, hero.humanism_max,
			hero.tier, hero.satiety, ", ".join(hero.injuries.keys())])
	return "\n".join(rows)

func _render_map() -> void:
	var face := SystemFont.new()
	face.font_names = PackedStringArray(["monospace"])
	_view.add_theme_font_override("font", face)
	var map: Dictionary = _data.gates[_state.map]
	var leader: int = _state.leader
	var position: Array = _state.positions[leader]
	var rows: Array = map.tiles.duplicate()
	var nearby: Dictionary = {}
	for event: Dictionary in map.events:
		var id: String = event.id
		if event.has("requires_flag") and not _state.flags.has(event.requires_flag): continue
		if event.has("enemy") and _state.flags.has(event.enemy + "_done"): continue
		if event.has("encounter") and _state.flags.has(event.encounter + "_done"): continue
		if event.has("vat") and _state.flags.has(id + "_done"): continue
		if event.has("dialogue") and _state.flags.has(event.dialogue + "_done"): continue
		if (id == "sentinel" and _state.flags.has("sentinel_done")) or (id == "lost_beauty" and _state.flags.has("lost_beauty_done")): continue
		rows[int(event.y)][int(event.x)] = event.glyph
		if absi(int(position[0]) - int(event.x)) + absi(int(position[1]) - int(event.y)) <= int(event.range):
			nearby[id] = event.name
	for offset in range(3):
		var slot: int = (leader + 2 - offset) % 3
		var tile: Array = _state.positions[slot]
		rows[tile[1]][tile[0]] = "@" if slot == leader else str(slot + 1)
	var top: int = clampi(int(position[1]) - 9, 0, maxi(0, rows.size() - 19))
	_view.text = "\n".join(rows.slice(top, top + 19)) + "\n\n" + _party_text()
	_heading("Meneur : " + _state.party[leader].name + " · flèches pour marcher")
	var directions := {"north": "Nord", "south": "Sud", "west": "Ouest", "east": "Est"}
	for direction: String in Session.DELTAS:
		_action(directions[direction], "move", leader, {"option": direction})
	var has_help: bool = Session.has_two_standing_heroes(_state.party)
	for id: String in nearby:
		if id != "table": _action(nearby[id], "interact", leader, {"option": id})
		match id:
			"winch":
				if has_help:
					_action("Treuil : agir à deux", "interact", leader, {"option": id, "method": "assist"})
			"vat":
				_action("Examiner le verre", "interact", leader, {"option": id, "method": "examine"})
			"camp":
				_action("Repos long (1 ration par envoyé)", "interact", leader, {"option": id, "method": "rest"})
				_action("Repos court", "interact", leader, {"option": id, "method": "short_rest"})
				for member: Dictionary in _state.party:
					if member.class_id == "mechanist" and member.get("crafts_left", 0) > 0:
						for technique: String in _data.characters.techniques:
							var rule: Dictionary = _data.characters.techniques[technique]
							if rule.get("gadget", false):
								_action("Fabriquer : " + rule.name, "craft", member.slot, {"option": technique})
					if member.class_id == "confessor" and not member.get("absolution_used", false):
						for ally: Dictionary in _state.party:
							_action("Absolution : " + ally.name, "interact", member.slot, {"option": id, "method": "absolution", "target": ally.slot})
				for hero: Dictionary in _state.party: _action(hero.name + " : contempler l’Ancrage", "interact", hero.slot, {"option": id, "method": "anchor"})
			"bridge":
				if has_help:
					_action("Discrétion de groupe", "interact", leader, {"option": id, "method": "stealth"})
			"table":
				_heading(nearby[id])
				if _state.flags.has("implant_used"): continue
				for hero: Dictionary in _state.party:
					for skill: String in ["medicine", "technology"]:
						_action(hero.name + " : poser le Bras armé (" + _data.characters.skills[skill].name + ")", "interact", hero.slot, {"option": id, "method": skill})
	for hero: Dictionary in _state.party:
		for item: String in ["ration", "torch", "potion"]:
			if int(hero.items.get(item, 0)) > 0:
				_action("%s : %s (%d)" % [hero.name, item, hero.items[item]], "use", hero.slot, {"option": item})
		_action("%s : changer de rang" % hero.name, "rank", hero.slot, {"option": "back" if hero.rank == "front" else "front"})
		if hero.get("level", 1) >= 3 and not hero.has("path"):
			var paths: Dictionary = _data.characters.progression.paths[hero.class_id]
			for path: String in paths:
				_action(hero.name + " : " + paths[path], "advance", hero.slot, {"option": "path", "value": path})
		if not hero.get("advancements", []).is_empty():
			for ability: String in Characters.ABILITIES:
				if hero.abilities[ability] <= 18:
					_action(hero.name + " : +2 " + ability.to_upper(), "advance", hero.slot, {"option": "ability", "value": ability})
			for feat: String in _data.characters.feats:
				if feat not in hero.feats and (feat != "flesh_first" or hero.implants.is_empty()):
					_action(hero.name + " : " + _data.characters.feats[feat], "advance", hero.slot, {"option": "feat", "value": feat})
	if _state.flags.has("vat_done"): _action("Bilan", "summary", leader)

func _input(event: InputEvent) -> void:
	if _state.get("mode") != "map" or not event is InputEventKey or not event.pressed or event.echo: return
	var directions: Dictionary = {KEY_UP: "north", KEY_DOWN: "south", KEY_LEFT: "west", KEY_RIGHT: "east"}
	if event.keycode in directions:
		if _coop != null and not _coop.can_control_slot(int(_state.leader)): return
		_send("move", _state.leader, {"option": directions[event.keycode]})
		get_viewport().set_input_as_handled()

func _render_combat() -> void:
	var c: Dictionary = _state.context
	var enemy: Dictionary = _data.enemies[c.id]
	var actor: int = c.order[c.index]
	var hero: Dictionary = _state.party[actor]
	_title.text = "Affrontement — " + enemy.name
	var front: Array[String] = []
	var back: Array[String] = []
	for member: Dictionary in _state.party:
		if member.rank == "front": front.append(member.name)
		else: back.append(member.name)
	var zones: Array[String] = []
	for zone: String in enemy.zones:
		zones.append("%s : %d" % [enemy.zones[zone].name, c.foe.zones[zone]])
	_view.text = "Round %d — %s\n\nEnnemi %s : %d PV (%s)\n%s\n\nAvant : %s\nArrière : %s\n\n%s" % [
		c.round, c.terrain, enemy.name, c.foe.hp, "avant" if c.foe.rank == "front" else "arrière",
		"\n".join(zones), ", ".join(front), ", ".join(back), _party_text()]
	_heading("Tour de " + hero.name)
	for option: String in ["torso"] + enemy.zones.keys():
		if option != "torso" and int(c.foe.zones[option]) == 0: continue
		var zone: String = "Torse" if option == "torso" else enemy.zones[option].name
		_action("Attaquer : " + zone, "combat", actor, {"option": "attack", "target": option})
		if Characters.has_feat(hero, "great_weapon_master") and _data.characters.weapons[hero.weapon].get("two_handed", false):
			_action("Attaque puissante : " + zone, "combat", actor, {"option": "attack", "target": option, "power": true})
		if not hero.secondary.is_empty(): _action("Arme secondaire : " + zone, "combat", actor, {"option": "attack", "target": option, "secondary": true})
	for option: Array in [["swap", "Changer de rang"], ["guard", "Se protéger"], ["flee", "Fuir"]]:
		_action(option[1], "combat", actor, {"option": option[0]})
	if Characters.has_feat(hero, "brawler"): _action("Frapper du poing", "combat", actor, {"option": "brawl"})
	for id: String in _data.characters.techniques:
		var rule: Dictionary = _data.characters.techniques[id]
		if rule.get("gadget", false):
			if hero.items.get(id, 0) <= 0: continue
		elif hero.class_id not in [rule.class_id, rule.get("also_class")] or hero.get("level", 1) < int(rule.get("level", 1)):
			continue
		var rank: int = int(rule.get("rank", 0))
		if rank > 0 and int(_data.characters.rite_slots[mini(5, int(hero.level)) - 1][rank - 1]) == 0: continue
		if rule.get("effect") in ["heal", "restore", "stimulant", "guidance", "sanctuary"]:
			for ally: Dictionary in _state.party:
				_action(rule.name + " : " + ally.name, "combat", actor, {"option":"technique", "id":id, "target":ally.slot})
		else:
			_action(rule.name, "combat", actor, {"option":"technique", "id":id})
			if rank > 0 and hero.class_id == "occultist":
				_action(rule.name + " (Saignée)", "combat", actor, {"option":"technique", "id":id, "blood":true})
	for status: String in ["prone", "restrained", "burning"]:
		if hero.get("states", {}).has(status):
			_action("Se dégager : " + status, "combat", actor, {"option":"recover", "target":status})
	for member: Dictionary in _state.party:
		if member.slot == actor or member.rank != hero.rank: continue
		_action("Bandage : " + member.name, "combat", actor, {"option": "heal", "target": member.slot})
		var action: String = "aid" if member.hp == 0 else "assist"
		_action(("Relever : " if action == "aid" else "Aider : ") + member.name, "combat", actor, {"option": action, "target": member.slot})
		if Characters.has_feat(hero, "field_medic") and member.hp == 0 and member.death_successes < 3 and not c.get("medic_used", false):
			_action("Stabiliser : " + member.name, "combat", actor, {"option": "stabilize", "target": member.slot})
	for row: Dictionary in enemy.get("talk", []):
		if not c.talked.has(row.id) and (not row.has("class_id") or row.class_id == hero.class_id):
			_action("%s (DD %d)" % [row.label, row.dc], "combat", actor, {"option": "talk", "target": row.id})
	if c.terrain == "bridge": _action("Pousser dans les douves", "combat", actor, {"option": "push"})
	if c.terrain == "esplanade":
		for pair: Array in [["oil", "Baril d’huile"], ["ignite", "Renverser le brasero"], ["water", "Baril d’eau"]]:
			_action(pair[1], "combat", actor, {"option": pair[0]})

func _render_story() -> void:
	var c: Dictionary = _state.context
	var special: bool = _state.mode == "special"
	var def: Dictionary = _data.encounters[c.id] if special else _data.dialogues[c.id]
	_title.text = def.name
	var actor: int = c.engaged if special and c.engaged >= 0 else c.actor
	var options: Array = def.verbs if special else def.nodes[c.node].options
	var rows: Array[String] = [def.prompt if special else def.nodes[c.node].text, "Interpellé : " + _state.party[actor].name]
	if special:
		var names: Dictionary = {}
		for clue: Dictionary in def.clues:
			if c.clues.has(clue.id):
				if clue.has("names_track"): names[clue.names_track] = def.tracks[clue.names_track].name
				if clue.get("reaction", false): rows.append("[Témoins] " + clue.text)
				else: rows.append(clue.text)
		for track: String in def.tracks:
			rows.append("%s %s%s" % [names.get(track, "·"), "*".repeat(c.tracks[track]), ".".repeat(int(def.tracks[track].length) - int(c.tracks[track]))])
	for key: String in c.gestures:
		rows.append("%s : %s %s" % [_state.party[int(key)].name, c.gestures[key].kind, c.gestures[key].get("choice", "")])
	_view.text = "\n\n".join(rows)
	for slot in range(3):
		var hero: Dictionary = _state.party[slot]
		_heading(hero.name)
		for row: Dictionary in options:
			var allowed: bool = (not row.has("class_id") or row.class_id == hero.class_id) and (not row.has("min_humanism") or hero.humanism >= row.min_humanism) and (not row.has("max_humanism") or hero.humanism <= row.max_humanism) and (not row.has("requires_flag") or _state.flags.has(row.requires_flag))
			if row.has("min_chrome") and hero.chrome < row.min_chrome and not hero.implants.values().has("auxiliary_cortex"): continue
			if row.has("requires_track") and c.get("unlocked_track") != row.requires_track: continue
			if c.has("unlocked_track") and not row.has("requires_track") and row.get("outcome") != "leave": continue
			if not allowed: continue
			if not special and c.options_used.has(row.id): continue
			if special and ((row.get("engaged_only", false) and c.engaged != slot) or (row.get("engage", false) and c.engaged >= 0)): continue
			if special and row.get("once", false) and c.used.has(row.id): continue
			if special or slot == actor:
				var label: String = row.label
				if row.has("dc"): label += " · DD %d" % row.dc
				_action(label, "choose", slot, {"option": row.id})
			if slot != actor:
				_action("Avis : " + row.label, "gesture", slot, {"option": "advice", "choice": row.id})
		if slot != actor:
			var gestures: Array[String] = ["breath", "interpose", "restraint"] if special else ["breath", "interpose"]
			for gesture: String in gestures:
				_action({"breath": "Souffle", "interpose": "S’interposer", "restraint": "Retenue"}[gesture], "gesture", slot, {"option": gesture})
		if special:
			for clue: Dictionary in def.clues:
				if clue.has("skill") and not c.clues.has(clue.id) and (not clue.has("requires_flag") or _state.flags.has(clue.requires_flag)):
					_action("Lire : " + _data.characters.skills[clue.skill].name, "read", slot, {"option": clue.id})

func _render_vat() -> void:
	var c: Dictionary = _state.context
	var hero: Dictionary = _state.party[c.actor]
	_title.text = "La cuve — " + hero.name
	match c.phase:
		"call":
			if c.has("prompt"):
				_view.text = "[Murmure isolé : %s]\n%s\n\nLes témoins te voient fixer le verre." % [hero.name, c.prompt]
				for option: String in c.options:
					_action(c.options[option], "vat", c.actor, {"option": option})
			else:
				_view.text = "%s fixe le verre. Vous n’entendez pas le murmure." % hero.name
		"charmed":
			_view.text = "La main de %s s’approche de la vitre.\nRound %d / 2" % [hero.name, c.round]
			if not c.turn_used.has(str(c.actor)):
				_action(hero.name + " : Résister", "vat", c.actor, {"option": "resist"})
			for ally: Dictionary in _state.party:
				if ally.slot == c.actor or c.turn_used.has(str(ally.slot)): continue
				_action(ally.name + " : Retenir", "vat", ally.slot, {"option": "hold"})
				_action(ally.name + " : Attendre", "vat", ally.slot, {"option": "wait"})
		"inside":
			if _coop != null and not c.has("sleep"):
				_view.text = "[Vision : %s]\n%s" % [hero.name, c.prompt]
				if not c.turn_used.has(str(c.actor)):
					if c.options.has("wake"): _action(c.options.wake, "vat", c.actor, {"option": "wake"})
					_action(c.options.stay, "vat", c.actor, {"option": "stay"})
					return
				for slot: int in range(3):
					if slot != int(c.actor) and _coop.can_control_slot(slot):
						_render_vat_witness(_coop.hosted_gameplay_view(slot).context)
						break
				return
			if c.has("prompt") and not c.turn_used.has(str(c.actor)):
				_view.text = "[Vision : %s]\n%s" % [hero.name, c.prompt]
				if c.options.has("wake"): _action(c.options.wake, "vat", c.actor, {"option": "wake"})
				_action(c.options.stay, "vat", c.actor, {"option": "stay"})
			else:
				_render_vat_witness(c)

func _render_vat_witness(c: Dictionary) -> void:
	_view.text = "Témoins : le verre est froid. Derrière, un sourire immobile.\nSommeil : %d · Verre : %d PV · Câbles : %d" % [c.sleep, c.glass_hp, c.cables]
	for ally: Dictionary in _state.party:
		if ally.slot == c.actor or c.turn_used.has(str(ally.slot)): continue
		_heading(ally.name)
		for pair: Array in [["call_anchor", "Appeler par son Ancrage"], ["break_glass", "Briser le verre"],
				["cut_cables", "Débrancher les câbles"], ["attack_cables", "Attaquer les câbles"], ["wait", "Attendre"]]:
			_action(pair[1], "vat", ally.slot, {"option": pair[0]})
