extends Control

const Session = preload("res://systems/session.gd")
const BattleScreen = preload("res://ui/battle_screen.gd")
const ExploreScreen = preload("res://ui/explore_screen.gd")
const MenuList = preload("res://ui/menu_list.gd")
const PauseMenu = preload("res://ui/menus/pause_menu.gd")
const GameOverMenu = preload("res://ui/menus/game_over_menu.gd")
const ThemeStyle = preload("res://ui/theme/exodia_theme.gd")
const Characters = preload("res://systems/characters.gd")
const FONT_PATH := "res://assets/fonts/JetBrainsMono-Bold.ttf"
const ZoneArt = preload("res://ui/zone_art.gd")
const ZoneCatalog = preload("res://systems/zone_catalog.gd")
const Mist = preload("res://systems/mist.gd")
const Combat = preload("res://systems/combat.gd")
const TITLE_SCENE := "res://ui/title/title_screen.tscn"
const BONE := Color(0.886, 0.831, 0.706)
const GREY := Color(0.47, 0.455, 0.424)
const RED := Color(0.784, 0.157, 0.141)
const PANEL_BG := Color(0, 0, 0, 0.84)
const ITEM_NAMES := {"ration": "ration", "torch": "torche", "potion": "potion"}
const SIGILS := "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789@%&*"

var demo := false
var seed_value := -1
var initial_checkpoint: Dictionary = {}
var initial_checkpoint_loaded := false
var save_slot_index := -1
var saved_play_time_sec := 0
var _session: Session
var _coop: CoopSession
var _data: Dictionary
var _state: Dictionary
var _slot := 0
var _page := 0
var _draft: Dictionary
var _actions: VBoxContainer
var _view: Label
var _story_sprite: TextureRect
var _title: Label
var _log: Label
var _margin: MarginContainer
var _battle: Control
var _explore: Control
var _lines: Array[String] = []
var _combat_card := false
var _trap_playing := false
var _trap_revision := -1
var _pause_overlay: PauseMenu
var _pause_menu: MenuList
var _pause_previous_focus: WeakRef
var _game_over: GameOverMenu
var _play_started_at_ms := Time.get_ticks_msec()
var _end_card_overlay: Control
var _end_menu: MenuList
var _end_card_visible := false

func bind_coop(coop: CoopSession) -> void:
	_coop = coop
	_slot = -1

func _ready() -> void:
	if _coop == null:
		_session = Session.new(true, seed_value)
		if demo:
			_session._save_path = ""
		_data = _session.catalog()
		var audio := _audio_director()
		if DisplayServer.get_name() != "headless" and audio != null and audio.has_method("bind_session"):
			audio.call("bind_session", _session)
	else:
		_data = _coop.gameplay_catalog()
	_margin = MarginContainer.new()
	_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["top", "bottom", "left", "right"]: _margin.add_theme_constant_override("margin_" + side, 12)
	add_child(_margin)
	var body := VBoxContainer.new()
	_margin.add_child(body)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 23)
	body.add_child(_title)
	var middle := HBoxContainer.new()
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(middle)
	var story_column := VBoxContainer.new()
	story_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.add_child(story_column)
	_story_sprite = TextureRect.new()
	_story_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_story_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_story_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_story_sprite.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_story_sprite.visible = false
	story_column.add_child(_story_sprite)
	_view = Label.new()
	_view.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_view.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	story_column.add_child(_view)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.x = 350
	middle.add_child(scroll)
	_actions = VBoxContainer.new()
	_actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_actions)
	_log = Label.new()
	_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(_log)
	_battle = BattleScreen.new()
	_battle.visible = false
	_battle.command_requested.connect(_send)
	add_child(_battle)
	_explore = ExploreScreen.new()
	_explore.visible = false
	_explore.command_requested.connect(_send)
	add_child(_explore)
	if _coop == null:
		if demo:
			_start_demo_party()
		else:
			_preset(0)
		_session.state_changed.connect(_render)
		_session.event_emitted.connect(_event)
		if not initial_checkpoint.is_empty():
			initial_checkpoint_loaded = _session.dispatch({"type": "load", "actor": 0,
				"revision": _session.snapshot().revision, "checkpoint": initial_checkpoint})
			if initial_checkpoint_loaded:
				return
	else:
		_coop.state_updated.connect(_render)
		_coop.event_received.connect(_event)
		_coop.lobby_updated.connect(_on_lobby_updated)
	_render(_current_state())

func _current_state() -> Dictionary:
	return _session.snapshot() if _coop == null else _coop.state

func _start_demo_party() -> void:
	for slot in range(3):
		var sheet: Dictionary = _data.characters.presets[slot].duplicate(true)
		sheet.bond = (slot + 1) % 3
		_session.dispatch({
			"type": "create",
			"actor": slot,
			"revision": _session.snapshot().revision,
			"sheet": sheet,
		})
	_session.dispatch({
		"type": "start",
		"actor": 0,
		"revision": _session.snapshot().revision,
	})

func _audio_director() -> Node:
	if get_tree() == null or get_tree().root == null:
		return null
	return get_tree().root.get_node_or_null("AudioDirector")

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
		var audio := _audio_director()
		if DisplayServer.get_name() != "headless" and audio != null and audio.has_method("play_cue"):
			audio.call("play_cue", "ui_back")
		_log.text = "Action indisponible pour cet envoyé.\n" + "\n".join(_lines)

func _host() -> Control:
	if _explore != null and _explore.visible:
		return _explore.actions_container()
	return _actions


func _button(label: String, action: Callable, parent: Node = null) -> void:
	var button := Button.new()
	button.text = label
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.pressed.connect(func() -> void:
		var audio := _audio_director()
		if DisplayServer.get_name() != "headless" and audio != null and audio.has_method("play_cue"):
			audio.call("play_cue", "ui_select")
	)
	button.pressed.connect(action)
	(_host() if parent == null else parent).add_child(button)

func _action(label: String, type: String, actor: int, fields: Dictionary = {}) -> void:
	if _state.mode not in ["creation", "defeat"] and _state.party[actor].hp <= 0: return
	if _coop != null and not (_coop.is_game_host() if type == "start" else _coop.can_control_slot(actor)):
		return
	_button(label, _send.bind(type, actor, fields))

func _heading(text: String) -> void:
	var label := Label.new()
	label.text = text
	_host().add_child(label)

func _render(snapshot: Dictionary) -> void:
	if snapshot.is_empty():
		return
	_state = snapshot
	_story_sprite.hide()
	if _end_card_visible:
		return
	if _state.mode != "defeat" and _game_over != null:
		_game_over.hide()
		_game_over.queue_free()
		_game_over = null
	if _state.mode == "defeat":
		_discard_pause()
		if not _trap_playing:
			_show_game_over()
			return
	if demo and _state.get("map", "") == "z0_guardroom":
		_end_card_visible = true
		_show_demo_end_card()
		return
	var finale: Dictionary = _data.zones.get(_state.get("zone", ""), {}).get("finale", {})
	for ending: Dictionary in finale.get("endings", []):
		if _state.get("flags", {}).has(ending.flag):
			_end_card_visible = true
			_show_zone_ending(ending, finale.get("credits", []))
			return
	if _state.mode == "combat":
		_margin.visible = false
		if _explore.visible:
			_explore.visible = false
		_battle.show_snapshot(snapshot, _data)
		return
	if _battle.visible:
		_battle.visible = false
	# mode carte : l'ecran d'exploration pre-cuit prend le pas sur l'interface
	# texte — les actions y sont construites par _render_map comme avant,
	# seule leur conteneur change
	if _state.mode == "map":
		for child: Node in _explore.actions_container().get_children():
			child.queue_free()
		_margin.visible = false
		_explore.show_snapshot(snapshot, _data)
		_explore.set_log_lines(_lines)
		if _coop != null:
			_button("Quitter la partie", _coop.leave_lobby)
		_render_map()
		return
	_explore.visible = false
	_margin.visible = true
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
	_title.text = _data.rooms[_state.map].name
	match _state.mode:
		"map": _render_map()
		"combat": _render_combat()
		"dialogue", "special": _render_story()
		"vat": _render_vat()
		"defeat":
			_title.text = "La Belle égarée"
			_view.text = "          @   @\n           @ @\n            &\n\nLes silhouettes se rejoignent. Puis le silence."
			if _trap_revision != int(_state.revision):
				_trap_revision = int(_state.revision)
				_play_trap()
		"summary":
			_title.text = "Les Portes — Bilan"
			_view.text = _party_text() + "\n\nPas : %d\nPoterne : %s\nSentinelle : %s\nCuve : traversée" % [
				_state.steps, "clé trouvée" if _state.party.any(func(hero: Dictionary) -> bool: return hero.items.has("postern_key")) else "sans clé",
				"neutralisée" if _state.flags.has("z0_sentinel_done") else "évitée"]
			_action("Revenir au corps de garde", "continue", _state.leader)

func _play_trap() -> void:
	await get_tree().create_timer(0.9).timeout
	_view.text = ""
	await get_tree().create_timer(1.0).timeout
	_trap_playing = false
	if _state.mode == "defeat": _render(_current_state())

func _show_game_over() -> void:
	if _game_over != null:
		return
	_margin.hide()
	_battle.hide()
	_explore.hide()
	_game_over = GameOverMenu.new()
	_game_over.z_index = 110
	_game_over.state = _state
	var leader: int = _state.leader
	_game_over.has_checkpoint = _session.has_checkpoint() if _coop == null else _coop.can_control_slot(leader)
	_game_over.retry_camp.connect(func() -> void: _send("restore", leader))
	_game_over.return_to_title.connect(_return_to_title)
	add_child(_game_over)

func _event(event: Dictionary) -> void:
	match event.type:
		"roll":
			var bonuses: Array[String] = []
			for label: String in event.bonuses:
				bonuses.append("%s %+d" % [label, event.bonuses[label]])
			_lines.append("%s : d20 %s → %d ; %s = %d / DD %d (%s)" % [
				event.label, str(event.faces), event.natural, ", ".join(bonuses), event.total, event.dc,
				"réussi" if event.success else "raté"])
		"damage_roll":
			var faces: String = str(event.roll.faces) + " → " if event.roll.has("faces") else ""
			_lines.append("Dégâts : %s%d" % [faces, event.roll.total])
			if _battle.visible: _battle.flash_damage()
		"cutscene":
			if event.id == "z0_lost_beauty_death": _trap_playing = true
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
	var map: Dictionary = _data.rooms[_state.map]
	var leader: int = _state.leader
	var position: Array = _state.positions[leader]
	var mist: Dictionary = _state.get("mist", {})
	var nearby: Dictionary = {}
	for event: Dictionary in map.interactions:
		if not ZoneCatalog.available(event, _state.flags, false): continue
		if event.has("light"): continue
		if event.has("enemy") and not event.has("action") and Mist.level_at(mist, [event.x, event.y]) < Mist.DIM: continue
		if event.has("name") and ZoneCatalog.distance(position, event) <= int(event.get("range", 1)):
			nearby[event.id] = event
	_heading("Meneur : " + _state.party[leader].name + " · flèches pour marcher")
	var directions := {"north": "Nord", "south": "Sud", "west": "Ouest", "east": "Est"}
	for direction: String in Session.DELTAS:
		_action(directions[direction], "move", leader, {"option": direction})
	_action("Attendre un tic", "advance_clock", leader)
	var has_help: bool = Session.has_two_standing_heroes(_state.party)
	for id: String in nearby:
		var event: Dictionary = nearby[id]
		var action: String = event.get("action", "")
		if action != "table": _action(event.name, "interact", leader, {"option": id})
		match action:
			"winch":
				if has_help:
					_action("Treuil : agir à deux", "interact", leader, {"option": id, "method": "assist"})
			"vat":
				_action("Examiner le verre", "interact", leader, {"option": id, "method": "examine"})
			"camp":
				_action("Repos long (1 ration par envoyé)", "interact", leader, {"option": id, "method": "rest"})
				for hero: Dictionary in _state.party: _action(hero.name + " : contempler l’Ancrage", "interact", hero.slot, {"option": id, "method": "anchor"})
			"bridge":
				if has_help:
					_action("Discrétion de groupe", "interact", leader, {"option": id, "method": "stealth"})
			"table":
				_heading(event.name)
				if _state.flags.has("z0_implant_used"): continue
				for hero: Dictionary in _state.party:
					for skill: String in ["medicine", "technology"]:
						_action(hero.name + " : poser le Bras armé (" + _data.characters.skills[skill].name + ")", "interact", hero.slot, {"option": id, "method": skill})
	for hero: Dictionary in _state.party:
		for item: String in ["ration", "torch", "potion"]:
			if item == "torch" and Mist.holds_light(hero): continue
			if int(hero.items.get(item, 0)) > 0:
				_action("%s : %s (%d)" % [hero.name, ITEM_NAMES.get(item, item), hero.items[item]],
					"use", hero.slot, {"option": item})
		if hero.get("torch_lit", false):
			_action(hero.name + " : éteindre la torche", "light", hero.slot, {"option": "extinguish_torch"})
		elif not Mist.holds_light(hero) and hero.get("torch_steps", 0) > 0:
			_action(hero.name + " : rallumer la torche", "light", hero.slot, {"option": "light_torch"})
		if int(hero.items.get("lantern", 0)) > 0:
			if not Mist.holds_light(hero) and int(hero.items.get("oil", 0)) > 0:
				_action(hero.name + " : allumer la lanterne", "light", hero.slot, {"option": "light_lantern"})
			_action(hero.name + " : poser la lanterne", "light", hero.slot, {"option": "drop_lantern"})
		elif not Mist.holds_light(hero):
			for lantern: Dictionary in mist.get("ground_lanterns", []):
				if lantern.position == position:
					_action(hero.name + " : ramasser la lanterne", "light", hero.slot,
						{"option": "pick_lantern", "target": lantern.id})
		_action("%s : changer de rang" % hero.name, "rank", hero.slot, {"option": "back" if hero.rank == "front" else "front"})
	for light: Dictionary in map.lights:
		var tile: Array = light.get("position", [light.get("x"), light.get("y")])
		if light.get("toggleable", false) and ZoneCatalog.distance(position, {"x": tile[0], "y": tile[1]}) <= 1:
			var lit: bool = mist.get("sources", []).any(func(source: Dictionary) -> bool: return source.id == light.id)
			_action(light.get("name", "Brasero") + (" : éteindre" if lit else " : allumer"), "light", leader,
				{"option": "toggle_fixed", "target": light.id})
	if _state.flags.has("z0_vat_done"): _action("Bilan", "summary", leader)

func _input(event: InputEvent) -> void:
	if _end_card_visible or _state.get("mode") == "defeat" \
			or (_pause_overlay != null and _pause_overlay.visible):
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_toggle_pause()
		return
	if _state.get("mode") != "map" or event.is_echo():
		return
	for entry: Array in [["move_up", "ui_up", "north"], ["move_down", "ui_down", "south"],
			["move_left", "ui_left", "west"], ["move_right", "ui_right", "east"]]:
		var action: String = entry[0] if InputMap.has_action(entry[0]) else entry[1]
		if event.is_action_pressed(action):
			if _coop == null or _coop.can_control_slot(int(_state.leader)):
				get_viewport().set_input_as_handled()
				_send("move", _state.leader, {"option": entry[2]})
			return

func _toggle_pause() -> void:
	if _end_card_visible or _state.get("mode") == "defeat":
		return
	if _pause_overlay != null and _pause_overlay.visible:
		_close_pause()
		return
	var focused := get_viewport().gui_get_focus_owner()
	_pause_previous_focus = weakref(focused) if focused != null else null
	if _pause_overlay == null:
		_build_pause_overlay()
	else:
		_update_pause()
		_pause_overlay.show()
		_pause_overlay.restore_focus()
		ThemeStyle.fade_in(_pause_overlay)

func _build_pause_overlay() -> void:
	_pause_overlay = PauseMenu.new()
	_pause_overlay.z_index = 100
	_update_pause()
	_pause_overlay.resumed.connect(_close_pause)
	_pause_overlay.return_to_title_requested.connect(_return_to_title)
	_pause_overlay.quit_requested.connect(get_tree().quit)
	_pause_overlay.saved_to_slot.connect(_on_pause_saved)
	add_child(_pause_overlay)
	_pause_menu = _pause_overlay.menu

func _update_pause() -> void:
	var state := _current_state()
	_pause_overlay.state = state
	_pause_overlay.at_camp = Session.is_at_camp(state, _data.rooms)
	@warning_ignore("integer_division")
	_pause_overlay.play_time_sec = saved_play_time_sec + (Time.get_ticks_msec() - _play_started_at_ms) / 1000

func _on_pause_saved(slot_index: int) -> void:
	save_slot_index = slot_index
	if _session != null:
		_session.remember_camp_checkpoint()

func _discard_pause() -> void:
	if _pause_overlay != null:
		_pause_overlay.hide()
		_pause_overlay.queue_free()
		_pause_overlay = null
		_pause_menu = null
		_pause_previous_focus = null

func _close_pause() -> void:
	_pause_overlay.hide()
	if _pause_previous_focus != null:
		var focused := _pause_previous_focus.get_ref() as Control
		if focused != null and focused.is_visible_in_tree():
			focused.grab_focus()
	_pause_previous_focus = null

func _show_demo_end_card() -> void:
	_margin.visible = false
	_battle.visible = false
	_explore.visible = false
	if _pause_overlay != null:
		_pause_overlay.visible = false
	if _end_card_overlay != null:
		_end_card_overlay.visible = true
		return

	_end_card_overlay = Control.new()
	_end_card_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_end_card_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_end_card_overlay.z_index = 110
	add_child(_end_card_overlay)

	var background := ColorRect.new()
	background.color = Color.BLACK
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_end_card_overlay.add_child(background)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_PASS
	_end_card_overlay.add_child(center)

	var content := VBoxContainer.new()
	content.custom_minimum_size = Vector2(minf(size.x * 0.95, 1600), 0)
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 24)
	center.add_child(content)

	var banner := Label.new()
	banner.text = "########################################\n##           FIN DE LA DÉMO           ##\n########################################"
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.add_theme_font_override("font", load(FONT_PATH))
	banner.add_theme_font_size_override("font_size", maxi(28, int(round(size.y * 0.052))))
	banner.add_theme_color_override("font_color", RED)
	banner.add_theme_color_override("font_outline_color", Color.BLACK)
	banner.add_theme_constant_override("outline_size", 2)
	content.add_child(banner)

	var closing := Label.new()
	closing.text = "Les portes ont cédé. Le château vous attend."
	closing.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	closing.add_theme_font_override("font", load(FONT_PATH))
	closing.add_theme_font_size_override("font_size", maxi(16, int(round(size.y * 0.025))))
	closing.add_theme_color_override("font_color", BONE)
	content.add_child(closing)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560, 0)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.add_theme_stylebox_override("panel", _overlay_panel_style())
	content.add_child(panel)

	_end_menu = MenuList.new()
	_end_menu.font_size = maxi(18, int(round(size.y * 0.026)))
	var entries: Array[String] = ["Retour au menu", "Quitter"]
	_end_menu.set_entries(entries)
	_end_menu.activated.connect(_on_end_menu_activated)
	panel.add_child(_end_menu)

func _show_zone_ending(ending: Dictionary, credits: Array) -> void:
	_margin.hide()
	_battle.hide()
	_explore.hide()
	if _pause_overlay != null:
		_pause_overlay.hide()
	get_viewport().gui_release_focus()

	_end_card_overlay = ColorRect.new()
	_end_card_overlay.color = Color.BLACK
	_end_card_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_end_card_overlay.z_index = 110
	add_child(_end_card_overlay)

	var frame := MarginContainer.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["top", "bottom", "left", "right"]:
		frame.add_theme_constant_override("margin_" + side, 24)
	_end_card_overlay.add_child(frame)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	frame.add_child(content)

	content.add_child(_ending_label("EXODIA  /  FIN", RED, 18))
	content.add_child(_ending_label(ending.title, BONE, 36))
	var closing := _ending_label(ending.text, BONE, 20)
	closing.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(closing)

	var viewport := Control.new()
	viewport.clip_contents = true
	viewport.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(viewport)
	var roll := VBoxContainer.new()
	roll.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	roll.add_theme_constant_override("separation", 12)
	for line: String in credits:
		roll.add_child(_ending_label(line, GREY, 18))
	viewport.add_child(roll)

	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 360
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.add_theme_stylebox_override("panel", _overlay_panel_style())
	content.add_child(panel)
	_end_menu = MenuList.new()
	_end_menu.set_entries(["Retour au menu", "Quitter"])
	_end_menu.activated.connect(_on_end_menu_activated)
	panel.add_child(_end_menu)
	_roll_ending_credits.call_deferred(viewport, roll)

func _ending_label(copy: String, color: Color, font_size: int) -> Label:
	var label := Label.new()
	label.text = copy
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", load(FONT_PATH))
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

func _roll_ending_credits(viewport: Control, roll: Control) -> void:
	await get_tree().process_frame
	var start := viewport.size.y
	var finish := start * 0.5 - roll.size.y
	roll.position.y = start
	create_tween().tween_property(roll, "position:y", finish, (start - finish) / 26.0)

func _on_end_menu_activated(index: int) -> void:
	if index == 0:
		_return_to_title()
	elif index == 1:
		get_tree().quit()

func _overlay_panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_BG
	style.border_color = GREY
	style.set_border_width_all(1)
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 20
	style.content_margin_bottom = 20
	return style

func _return_to_title() -> void:
	if _coop != null:
		_coop.leave_lobby()
	var audio := _audio_director()
	if audio != null and audio.has_method("unbind_session"):
		audio.call("unbind_session")
	get_tree().change_scene_to_file(TITLE_SCENE)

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
	if not c.get("darkness", false):
		for zone: String in enemy.zones:
			zones.append("%s : %d" % [enemy.zones[zone].name, c.foe.zones[zone]])
	_view.text = "Round %d — %s\n\nEnnemi %s : %d PV (%s)\n%s\n\nAvant : %s\nArrière : %s\n\n%s" % [
		c.round, c.terrain, enemy.name, c.foe.hp, "avant" if c.foe.rank == "front" else "arrière",
		"\n".join(zones), ", ".join(front), ", ".join(back), _party_text()]
	_heading("Tour de " + hero.name)
	var weapons: Dictionary = _data.characters.weapons
	var can_attack: bool = Combat.can_attack_with(hero, weapons, c.foe)
	var can_attack_secondary: bool = Combat.can_attack_with(hero, weapons, c.foe, true)
	for option: String in ["torso"] if c.get("darkness", false) else ["torso"] + enemy.zones.keys():
		if option != "torso" and int(c.foe.zones[option]) == 0: continue
		var zone: String = "Torse" if option == "torso" else enemy.zones[option].name
		if can_attack:
			_action("Attaquer : " + zone, "combat", actor, {"option": "attack", "target": option})
			if hero.feat == "great_weapon_master" and weapons[hero.weapon].get("two_handed", false):
				_action("Attaque puissante : " + zone, "combat", actor, {"option": "attack", "target": option, "power": true})
		if can_attack_secondary: _action("Arme secondaire : " + zone, "combat", actor, {"option": "attack", "target": option, "secondary": true})
	if hero.torch_lit: _action("Éteindre la torche", "combat", actor, {"option": "extinguish_torch"})
	if hero.lantern_ticks > 0: _action("Poser la lanterne", "combat", actor, {"option": "drop_lantern"})
	for option: Array in [["swap", "Changer de rang"], ["guard", "Se protéger"], ["flee", "Fuir"]]:
		_action(option[1], "combat", actor, {"option": option[0]})
	if hero.feat == "brawler": _action("Frapper du poing", "combat", actor, {"option": "brawl"})
	for member: Dictionary in _state.party:
		if member.slot == actor or member.rank != hero.rank: continue
		_action("Bandage : " + member.name, "combat", actor, {"option": "heal", "target": member.slot})
		var action: String = "aid" if member.hp == 0 else "assist"
		_action(("Relever : " if action == "aid" else "Aider : ") + member.name, "combat", actor, {"option": action, "target": member.slot})
		if hero.feat == "field_medic" and member.hp == 0 and member.death_successes < 3 and not c.get("medic_used", false):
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
	var npc_id := str(def.get("npc", ""))
	if not npc_id.is_empty():
		_story_sprite.texture = ZoneArt.npc(npc_id)
		_story_sprite.show()
	_title.text = def.name
	var actor: int = c.engaged if special and c.engaged >= 0 else c.actor
	var options: Array = def.verbs if special else def.nodes[c.node].options
	var hero_name: String = _state.party[actor].name
	var passage: String = def.prompt if special else def.nodes[c.node].text
	var rows: Array[String] = [passage, "Interpellé : " + hero_name]
	if not special and def.nodes[c.node].has("addressed_line"):
		rows.append(def.nodes[c.node].addressed_line.replace("{hero}", hero_name))
	if not special and (_coop == null or _coop.can_control_slot(actor)):
		var glimpse: Dictionary = def.nodes[c.node].get("glimpse", {})
		if not glimpse.is_empty() and _state.party[actor].humanism <= glimpse.max_humanism:
			rows.append(glimpse.text)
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
			if special and ((row.get("actor_only", false) and slot != int(c.actor)) or (row.get("ally_only", false) and slot == int(c.actor)) or (row.get("engaged_only", false) and c.engaged != slot) or (row.get("engage", false) and c.engaged >= 0)): continue
			if (special or slot == actor) and not _already_grafted(hero, row):
				var label: String = row.label
				if row.has("dc"): label += " · DD %d" % row.dc
				_action(label, "choose", slot, {"option": row.id})
			if slot != actor and not _already_grafted(_state.party[actor], row):
				_action("Avis : " + row.label, "gesture", slot, {"option": "advice", "choice": row.id})
		if slot != actor:
			var gestures: Array[String] = ["breath", "interpose"]
			if special:
				gestures.append("restraint")
			for gesture: String in gestures:
				_action({"breath": "Souffle", "interpose": "S’interposer", "restraint": "Retenue"}[gesture], "gesture", slot, {"option": gesture})
		if special:
			for clue: Dictionary in def.clues:
				if clue.has("skill") and not c.clues.has(clue.id) and (not clue.has("requires_flag") or _state.flags.has(clue.requires_flag)):
					_action("Lire : " + _data.characters.skills[clue.skill].name, "read", slot, {"option": clue.id})

func _already_grafted(hero: Dictionary, row: Dictionary) -> bool:
	return row.has("lacks_implant") and Characters.has_working_implant(hero,
		_data.characters.implants[row.lacks_implant], row.lacks_implant)

func _render_vat() -> void:
	var c: Dictionary = _state.context
	var hero: Dictionary = _state.party[c.actor]
	_title.text = "La cuve — " + hero.name
	match c.phase:
		"call":
			if c.has("prompt"):
				_view.text = "[Murmure isolé : %s]\n%s\n\nLes témoins te voient fixer le verre." % [hero.name, c.prompt]
				_action(c.options.resist, "vat", c.actor, {"option": "resist"})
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
					_action(c.options.wake, "vat", c.actor, {"option": "wake"})
					_action(c.options.stay, "vat", c.actor, {"option": "stay"})
					return
				for slot: int in range(3):
					if slot != int(c.actor) and _coop.can_control_slot(slot):
						_render_vat_witness(_coop.hosted_gameplay_view(slot).context)
						break
				return
			if c.has("prompt") and not c.turn_used.has(str(c.actor)):
				_view.text = "[Vision : %s]\n%s" % [hero.name, c.prompt]
				_action(c.options.wake, "vat", c.actor, {"option": "wake"})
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
