extends Control

const Session = preload("res://systems/session.gd")
const BattleScreen = preload("res://ui/battle_screen.gd")
const ExploreScreen = preload("res://ui/explore_screen.gd")
const ShopScreen = preload("res://ui/shop_screen.gd")
const Shop = preload("res://systems/shop.gd")
const CutscenePlayer = preload("res://ui/cutscene/cutscene_player.gd")
const Cutscene = preload("res://systems/cutscene.gd")
const MenuList = preload("res://ui/menu_list.gd")
const PauseMenu = preload("res://ui/menus/pause_menu.gd")
const GameOverMenu = preload("res://ui/menus/game_over_menu.gd")
const ThemeStyle = preload("res://ui/theme/exodia_theme.gd")
const Characters = preload("res://systems/characters.gd")
const FONT_PATH := "res://assets/fonts/JetBrainsMono-Bold.ttf"
const ZoneCatalog = preload("res://systems/zone_catalog.gd")
const Mist = preload("res://systems/mist.gd")
const LoadingScreen = preload("res://ui/loading/loading_screen.gd")
const FocusNavigation = preload("res://ui/focus_navigation.gd")
const Items = preload("res://systems/items.gd")
const Hud = preload("res://ui/hud_icons.gd")
const CreationPreview = preload("res://ui/lobby/creation_preview.gd")
const TITLE_SCENE := "res://ui/title/title_screen.tscn"
const BONE := Color(0.886, 0.831, 0.706)
const GREY := Color(0.47, 0.455, 0.424)
const RED := Color(0.784, 0.157, 0.141)
const PANEL_BG := Color(0, 0, 0, 0.84)
const ITEM_NAMES := {"ration": "Ration", "torch": "Torche", "potion": "Potion",
	"z9_key_mold": "Empreinte de la Clef Ancienne"}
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
var _title: Label
var _log: Label
var _margin: MarginContainer
var _battle: Control
var _explore: Control
var _shop_screen: Control
var _cutscene_player: CutscenePlayer
var _lines: Array[String] = []
var _pause_overlay: PauseMenu
var _pause_menu: MenuList
var _pause_previous_focus: WeakRef
var _game_over: GameOverMenu
var _play_started_at_ms := Time.get_ticks_msec()
var _primary_context: Dictionary = {}
var _end_card_overlay: Control
var _end_menu: MenuList
var _end_card_visible := false
var _shown_map := ""
var _shown_mode := ""
var _resumed_cutscene_revision := -1
var _creation_art: VBoxContainer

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
	_view = Label.new()
	_view.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_view.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	story_column.add_child(_view)
	_creation_art = CreationPreview.new()
	_creation_art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_creation_art.hide()
	story_column.add_child(_creation_art)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.x = 350
	scroll.follow_focus = true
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
	_shop_screen = ShopScreen.new()
	_shop_screen.hide()
	_shop_screen.command_requested.connect(_send)
	add_child(_shop_screen)
	_cutscene_player = CutscenePlayer.new()
	_cutscene_player.z_index = 120
	_cutscene_player.visible = false
	_cutscene_player.finished.connect(func(_id: String) -> void:
		if not _state.is_empty(): _render(_current_state()))
	add_child(_cutscene_player)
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
	if _cutscene_player.visible:
		return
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
		if _explore.visible:
			_explore.show_notice("Action indisponible.")
		if _battle.visible:
			_battle.show_feedback("Action indisponible pour cet envoyé.")

func _host() -> Control:
	if _explore != null and _explore.visible:
		return _explore.actions_container()
	return _actions


func _button(label: String, action: Callable, parent: Node = null) -> Button:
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
	return button

func _action(label: String, type: String, actor: int, fields: Dictionary = {}, parent: Node = null) -> Button:
	if _state.mode not in ["creation", "defeat"] and _state.party[actor].hp <= 0: return null
	if _coop != null and not (_coop.is_game_host() if type == "start" else _coop.can_control_slot(actor)):
		return null
	return _button(label, _send.bind(type, actor, fields), parent)

func _heading(text: String) -> void:
	var label := Label.new()
	label.text = text
	_host().add_child(label)

func _render(snapshot: Dictionary) -> void:
	if snapshot.is_empty():
		return
	_state = snapshot
	var resumed_cutscene: Dictionary = snapshot.get("resumed_cutscene", {})
	if _coop != null and int(resumed_cutscene.get("revision", -1)) > _resumed_cutscene_revision:
		_resumed_cutscene_revision = resumed_cutscene.revision
		_event(resumed_cutscene)
	if _state.mode != "shop": _shop_screen.hide()
	if _end_card_visible:
		return
	var map_id := str(_state.get("map", ""))
	var mode: String = _state.mode
	if not _shown_mode.is_empty() and (map_id != _shown_map or mode != _shown_mode):
		LoadingScreen.flash(get_tree())
	_shown_map = map_id
	_shown_mode = mode
	if _state.mode != "defeat" and _game_over != null:
		_game_over.hide()
		_game_over.queue_free()
		_game_over = null
	if _state.mode == "defeat":
		_discard_pause()
		if not _cutscene_player.visible:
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
	if _state.mode == "shop":
		_margin.hide()
		_battle.hide()
		_explore.hide()
		_discard_pause()
		_shop_screen.show_snapshot(snapshot, _data, _can_control_actor)
		return
	if _state.mode in ["combat", "dialogue", "special", "vat"]:
		_margin.visible = false
		if _explore.visible:
			_explore.visible = false
		_battle.show_snapshot(snapshot, _data, _can_control_actor)
		if _state.mode == "vat":
			var story: Control = _battle._story_panel
			_render_vat(story._passage, story._choices)
			FocusNavigation.restore(story._choices)
		return
	if _battle.visible:
		_battle.visible = false
	if _state.mode == "map":
		for child: Node in _explore.actions_container().get_children():
			_explore.actions_container().remove_child(child)
			child.queue_free()
		_margin.visible = false
		_explore.show_snapshot(snapshot, _data)
		_render_map()
		if _pause_overlay != null and _pause_overlay.visible:
			_update_pause()
		return
	_explore.visible = false
	_margin.visible = true
	_creation_art.hide()
	_view.show()
	for child: Node in _actions.get_children():
		_actions.remove_child(child)
		child.queue_free()
	if _coop != null:
		Hud.button(_button("Quitter", _coop.leave_lobby), "quit", "Quitter la partie")
	if _state.mode == "creation":
		_margin.theme = ThemeStyle.load_theme()
		_render_creation()
		FocusNavigation.restore(_actions)
		return
	_view.add_theme_font_size_override("font_size", 15)
	_view.remove_theme_font_override("font")
	_title.text = _data.rooms[_state.map].name
	match _state.mode:
		"summary":
			_title.text = "Les Portes — Bilan"
			_view.text = _party_text() + "\n\nPas : %d\nPoterne : %s\nSentinelle : %s\nCuve : traversée" % [
				_state.steps, "clé trouvée" if _state.party.any(func(hero: Dictionary) -> bool: return hero.items.has("postern_key")) else "sans clé",
				"neutralisée" if _state.flags.has("z0_sentinel_done") else "évitée"]
			_action("Revenir au corps de garde", "continue", _state.leader)
			FocusNavigation.restore(_actions)

func _can_control_actor(actor: int) -> bool:
	return _coop == null or _coop.can_control_slot(actor)

func _show_game_over() -> void:
	var can_retry := _session.has_checkpoint() if _coop == null else _coop.can_control_slot(int(_state.leader))
	if _game_over != null:
		_game_over.has_checkpoint = can_retry
		return
	_margin.hide()
	_battle.hide()
	_explore.hide()
	_game_over = GameOverMenu.new()
	_game_over.z_index = 110
	_game_over.state = _state
	_game_over.has_checkpoint = can_retry
	_game_over.retry_camp.connect(func() -> void: _send("restore", int(_state.leader)))
	_game_over.return_to_title.connect(_return_to_title)
	add_child(_game_over)

func _event(event: Dictionary) -> void:
	if event.type in ["checkpoint", "restored"] and is_inside_tree():
		LoadingScreen.flash(get_tree())
	match event.type:
		"roll": pass
		"damage_roll":
			var faces: String = str(event.roll.faces) + " → " if event.roll.has("faces") else ""
			_lines.append("Dégâts : %s%d" % [faces, event.roll.total])
			if _battle.visible: _battle.flash_damage()
		"cutscene":
			var cid := str(event.get("id", ""))
			if _cutscene_player != null and Cutscene.has_cutscene(cid):
				var state := _current_state()
				var actor_idx := int(event.get("actor", state.get("leader", 0)))
				var hero: Dictionary = state.party[actor_idx] if state.has("party") and actor_idx >= 0 and actor_idx < state.party.size() else {}
				var anchor_name := str(_data.characters.anchors.get(hero.get("anchor", ""), ""))
				_discard_pause()
				get_viewport().gui_release_focus()
				_cutscene_player.play_cutscene(cid, hero, anchor_name, true, float(event.get("elapsed_seconds", 0.0)))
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
	if _explore.visible and event.type in ["line", "clue", "gate_open", "terrain", "checkpoint", "save_failed"]:
		_explore.show_notice(str(event.get("text", "")))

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
		var icon_id: String = {"lineage": "humanism", "class_id": "attack", "background": "journal",
			"feat": "technique", "rank": "guard", "anchor": "mercy", "temperament": "talk"}.get(key, "item")
		var button := _creation_button(label, icon_id, _field.bind(key, id))
		button.button_pressed = _draft[key] == id

func _creation_button(label: String, icon_id: String, action: Callable) -> Button:
	var button := _button(label.get_slice(" ", 0), action)
	button.toggle_mode = true
	button.custom_minimum_size.y = 34
	Hud.button(button, icon_id, label, 27)
	return button

func _number(label: String, value: int, minimum: int, maximum: int, change: Callable) -> void:
	var row := HBoxContainer.new()
	if label.to_lower() in Characters.ABILITIES:
		row.add_child(Hud.art("stat_" + label.to_lower(), Vector2(25, 25)))
	else:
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
	_view.hide()
	_creation_art.show()
	_creation_art.show_draft(_draft, _data.characters)

func _is_offline() -> bool:
	return _coop == null or (_coop.is_game_host() and _coop.transport.mode == NetTransport.MODE_SOLO)

func _has_camp_save() -> bool:
	return FileAccess.file_exists(Session.SAVE_PATH)

func _render_creation() -> void:
	if _is_offline() and _has_camp_save():
		var load_button := _action("Charger", "load", 0)
		if load_button != null: Hud.button(load_button, "save", "Charger le dernier feu")
	if _coop != null and not _prepare_coop_sheet():
		var complete: bool = _state.party.all(func(hero: Dictionary) -> bool: return not hero.is_empty())
		_title.text = "Les Portes — Choisir le meneur" if complete else "Les Portes — Création en cours"
		_view.text = _party_text()
		if complete and _coop.is_game_host():
			for hero: Dictionary in _state.party:
				_creation_start(hero)
		else:
			_heading("En attente des autres envoyés.")
		return
	if _slot >= 3:
		_title.text = "Les Portes — Choisir le meneur"
		_view.text = _party_text()
		for hero: Dictionary in _state.party:
			_creation_start(hero)
		return
	var steps: Array[String] = ["Lignée", "Historique", "Classe", "Caractéristiques", "Compétences",
		"Don", "Équipement et rang", "Ancrage, Lien, Tempérament", "Apparence et nom"]
	_title.text = "Envoyé %d / 3 — %d. %s" % [_slot + 1, _page + 1, steps[_page]]
	_creation_preview()
	if _page == 0:
		for index in _data.characters.presets.size():
			_creation_button(_data.characters.presets[index].name, "save", _select_preset.bind(index))
		_dictionary_choices("lineage", _data.characters.lineages)
	elif _page == 1: _dictionary_choices("background", _data.characters.backgrounds)
	elif _page == 2: _dictionary_choices("class_id", _data.characters.classes)
	elif _page == 3:
		for ability: String in Characters.ABILITIES:
			_number(ability.to_upper(), _draft.abilities[ability], 8, 15, _set_score.bind(ability))
		for key: String in ["bonus_two", "bonus_one"]:
			_heading("Bonus +2" if key == "bonus_two" else "Bonus +1")
			for ability: String in Characters.ABILITIES:
				var button := _creation_button(ability.to_upper(), "stat_" + ability, _field.bind(key, ability))
				button.button_pressed = _draft[key] == ability
	elif _page == 4:
		var job: Dictionary = _data.characters.classes[_draft.class_id]
		_heading("%d choix de classe, plus les choix libres." % job.choices)
		_heading("Historique : " + ", ".join(_data.characters.backgrounds[_draft.background].skills))
		for skill: String in _data.characters.skills:
			var skill_data: Dictionary = _data.characters.skills[skill]
			var button := _creation_button(skill_data.name, "stat_" + skill_data.ability, _set_skill.bind(skill))
			button.button_pressed = skill in _draft.skills
	elif _page == 5: _dictionary_choices("feat", _data.characters.feats)
	elif _page == 6:
		var kits: Array = _data.characters.classes[_draft.class_id].kits
		for index in kits.size():
			var kit: Dictionary = kits[index]
			var button := _creation_button(kit.weapon, "attack", _field.bind("loadout", index))
			button.button_pressed = _draft.loadout == index
		_dictionary_choices("rank", {"front": "Avant", "back": "Arrière"})
	elif _page == 7:
		_dictionary_choices("anchor", _data.characters.anchors)
		for slot in range(3):
			if slot != _slot:
				var button := _creation_button(str(slot + 1), "interpose", _field.bind("bond", slot))
				button.button_pressed = _draft.bond == slot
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
	if _page < steps.size() - 1: _creation_button("Suivant", "map", _goto.bind(_page + 1))
	if _page > 0: _creation_button("Retour", "flee", _goto.bind(_page - 1))
	_creation_button("Valider", "save", _next_slot)


func _creation_start(hero: Dictionary) -> void:
	var hero_name: String = hero.name
	var button := _action(hero_name.get_slice(" ", 0), "start", hero.slot)
	if button != null:
		Hud.button(button, "interpose", hero_name)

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
	var nearby: Array[Dictionary] = []
	_primary_context.clear()
	for event: Dictionary in map.interactions:
		if not ZoneCatalog.available(event, _state.flags, false): continue
		if event.has("light"): continue
		if event.has("enemy") and not event.has("action") and Mist.level_at(mist, [event.x, event.y]) < Mist.DIM: continue
		if event.has("name") and ZoneCatalog.distance(position, event) <= int(event.get("range", 1)):
			nearby.append(event)
	nearby.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var a_distance := ZoneCatalog.distance(position, a)
		var b_distance := ZoneCatalog.distance(position, b)
		return a_distance < b_distance if a_distance != b_distance else str(a.id) < str(b.id))
	var has_help: bool = Session.has_two_standing_heroes(_state.party)
	for event in nearby:
		var id: String = event.id
		var tile: Array = [event.x, event.y]
		var action: String = event.get("action", "")
		if event.has("merchant"):
			for member: Dictionary in _state.party:
				if member.hp <= 0 or not _can_control_actor(member.slot): continue
				var label: String = event.name if member.slot == leader else "✚ " + member.name
				_context_action(label, "interact", member.slot, {"option": id}, tile)
			continue
		if action == "vat":
			_context_action("Examiner le verre", "interact", leader, {"option": id, "method": "examine"}, tile)
		if action != "table":
			_context_action(event.name, "interact", leader, {"option": id}, tile, Hud.interaction(event))
		match action:
			"winch":
				if has_help:
					_context_action("Treuil : agir à deux", "interact", leader, {"option": id, "method": "assist"}, tile)
			"camp":
				_context_action("Repos long (1 ration par envoyé)", "interact", leader, {"option": id, "method": "rest"}, tile)
				for hero: Dictionary in _state.party:
					_context_action(hero.name + " : contempler l’Ancrage", "interact", hero.slot, {"option": id, "method": "anchor"}, tile)
			"bridge":
				if has_help:
					_context_action("Discrétion de groupe", "interact", leader, {"option": id, "method": "stealth"}, tile)
			"table":
				if _state.flags.has("z0_implant_used"): continue
				for hero: Dictionary in _state.party:
					if not Characters.can_fit_story_implant(hero, _data.characters.implants.armed_arm, "armed_arm"): continue
					for skill: String in ["medicine", "technology"]:
						_context_action("%s : %s [%s]" % [hero.name, "Bras armé", _data.characters.skills[skill].name],
							"interact", hero.slot, {"option": id, "method": skill}, tile)
	for lantern: Dictionary in mist.get("ground_lanterns", []):
		if lantern.position != position: continue
		for hero: Dictionary in _state.party:
			if int(hero.items.get("lantern", 0)) > 0 or (lantern.ticks > 0 and not _has_light_hand(hero)):
				continue
			_context_action(hero.name + " : ramasser la lanterne", "light", hero.slot,
				{"option": "pick_lantern", "target": lantern.id}, position)
	for light: Dictionary in map.lights:
		var tile: Array = light.get("position", [light.get("x"), light.get("y")])
		if light.get("toggleable", false) and ZoneCatalog.distance(position, {"x": tile[0], "y": tile[1]}) <= 1:
			var lit: bool = mist.get("sources", []).any(func(source: Dictionary) -> bool: return source.id == light.id)
			_context_action(light.get("name", "Brasero") + (" : éteindre" if lit else " : allumer"), "light", leader,
				{"option": "toggle_fixed", "target": light.id}, tile)
	if _state.flags.has("z0_vat_done"): _context_action("Bilan", "summary", leader, {}, [])
	_explore.finish_context()

func _context_action(label: String, kind: String, actor: int, fields: Dictionary, tile: Array, icon_id := "") -> void:
	var primary := _primary_context.is_empty()
	var button := _action("", kind, actor, fields)
	if button == null:
		return
	var hint_icon := icon_id
	if hint_icon.is_empty():
		hint_icon = "lantern" if kind == "light" else str({
			"rest": "ration", "anchor": "humanism", "examine": "journal", "stealth": "guard",
			"assist": "interpose", "medicine": "hp", "technology": "technique"
		}.get(fields.get("method", ""), "item"))
	_explore.style_action(button, hint_icon, label, primary)
	if primary:
		_primary_context = {"kind": kind, "actor": actor, "fields": fields, "tile": tile}

func _has_light_hand(hero: Dictionary) -> bool:
	return not Mist.holds_light(hero) and hero.injuries.get("left_arm") != "lost"

func _input(event: InputEvent) -> void:
	if _cutscene_player.visible or _end_card_visible or _state.get("mode") == "defeat" \
			or LoadingScreen.is_covering(get_tree()):
		return
	var map_key: bool = _state.get("mode") == "map" and event is InputEventKey and event.pressed and not event.echo
	if map_key and event.keycode == KEY_I:
		get_viewport().set_input_as_handled()
		if _pause_overlay != null and _pause_overlay.visible:
			_pause_overlay._close_child()
		_toggle_pause()
		if _pause_overlay.visible:
			_pause_overlay.open_inventory()
		return
	if _pause_overlay != null and _pause_overlay.visible:
		return
	if _battle.visible and _battle.finish_story_on_key(event):
		get_viewport().set_input_as_handled()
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
	var actions: HBoxContainer = _explore.actions_container()
	var focused := get_viewport().gui_get_focus_owner()
	if event is InputEventJoypadButton and event.pressed \
			and event.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER] \
			and actions.get_child_count() > 0:
		var direction := 1 if event.button_index == JOY_BUTTON_RIGHT_SHOULDER else -1
		var index := focused.get_index() if focused != null and focused.get_parent() == actions else 0
		actions.get_child(posmod(index + direction, actions.get_child_count())).grab_focus()
		get_viewport().set_input_as_handled()
		return
	if (map_key and event.keycode == KEY_E) or event.is_action_pressed("ui_accept"):
		if event.is_action_pressed("ui_accept") and focused != null and focused.get_parent() == actions:
			return
		if not _primary_context.is_empty():
			_send(_primary_context.kind, _primary_context.actor, _primary_context.fields)
		get_viewport().set_input_as_handled()
		return
	if not map_key: return
	if _coop != null and not _coop.can_control_slot(int(_state.leader)): return
	if event.keycode == KEY_T:
		_send("advance_clock", _state.leader)
		get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel") or _cutscene_player.visible or _end_card_visible \
			or _state.get("mode") == "defeat" or LoadingScreen.is_covering(get_tree()) \
			or (_pause_overlay != null and _pause_overlay.visible):
		return
	if not _battle.visible or not _battle.dismiss_target_panel():
		_toggle_pause()
	get_viewport().set_input_as_handled()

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
	_pause_overlay.allow_local_save = _is_offline()
	_pause_overlay.inventory_actions = _inventory_actions
	_update_pause()
	_pause_overlay.resumed.connect(_close_pause)
	_pause_overlay.return_to_title_requested.connect(_return_to_title)
	_pause_overlay.quit_requested.connect(get_tree().quit)
	_pause_overlay.saved_to_slot.connect(_on_pause_saved)
	add_child(_pause_overlay)
	_pause_menu = _pause_overlay.menu

func _update_pause() -> void:
	var state := _current_state()
	_pause_overlay.update_state(state)
	_pause_overlay.at_camp = Session.is_at_camp(state, _data.rooms)
	@warning_ignore("integer_division")
	_pause_overlay.play_time_sec = saved_play_time_sec + (Time.get_ticks_msec() - _play_started_at_ms) / 1000

func _on_pause_saved(slot_index: int) -> void:
	save_slot_index = slot_index
	LoadingScreen.flash(get_tree())
	if _session != null:
		_session.remember_camp_checkpoint()

func _inventory_actions(hero: Dictionary, parent: Control) -> void:
	if _state.mode != "map" or hero.hp <= 0 or not _can_control_actor(hero.slot):
		return
	var light_hand := _has_light_hand(hero)
	for id: String in hero.implants.values():
		var implant: Dictionary = _data.implants.get(id, {})
		if not implant.is_empty() and Shop.available_power(hero, implant, id, _state):
			_inventory_button(implant.name, implant.icon, "use_implant", hero.slot, {"target": id}, parent)
	for item: String in ["ration", "torch", "potion"]:
		var count := int(hero.items.get(item, 0))
		if count > 0 and (item != "torch" or light_hand):
			_inventory_button(ITEM_NAMES[item], Hud.item(item), "use", hero.slot, {"option": item}, parent)
	if hero.get("torch_lit", false):
		_inventory_button("Éteindre la torche", "light", "light", hero.slot, {"option": "extinguish_torch"}, parent)
	elif light_hand and hero.get("torch_steps", 0) > 0:
		_inventory_button("Rallumer la torche", "light", "light", hero.slot, {"option": "light_torch"}, parent)
	if int(hero.items.get("lantern", 0)) > 0:
		if light_hand and int(hero.items.get("oil", 0)) > 0:
			_inventory_button("Allumer la lanterne", "lantern", "light", hero.slot, {"option": "light_lantern"}, parent)
		_inventory_button("Poser la lanterne", "lantern", "light", hero.slot, {"option": "drop_lantern"}, parent)
	_inventory_button("Passer à l’arrière" if hero.rank == "front" else "Passer à l’avant", "guard", "rank", hero.slot,
		{"option": "back" if hero.rank == "front" else "front"}, parent)
	for id: String in hero.items:
		if Items.usable(hero, id):
			_inventory_button(Items.definition(id).name, Hud.item(id), "use", hero.slot, {"option": id}, parent)
	for slot: String in hero.get("gear", {}):
		var id: String = hero.gear[slot]
		_inventory_button("Ranger : " + Items.definition(id).name, Hud.item(id), "use", hero.slot, {"option": Items.UNEQUIP + slot}, parent)


func _inventory_button(hint: String, icon_id: String, kind: String, actor: int, fields: Dictionary, parent: Control) -> void:
	var button := _action("", kind, actor, fields, parent)
	if button != null:
		button.custom_minimum_size = Vector2(38, 38)
		Hud.button(button, icon_id, hint, 30)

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
	banner.text = "FIN DE LA DÉMO"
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
	_end_menu.set_entries(["Titre", "Quitter"], ["map", "quit"])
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
	_end_menu.set_entries(["Titre", "Quitter"], ["map", "quit"])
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
	LoadingScreen.change_scene(get_tree(), TITLE_SCENE)

func _render_vat(passage: Label, choices: Control) -> void:
	var c: Dictionary = _state.context
	var hero: Dictionary = _state.party[c.actor]
	match c.phase:
		"call":
			if c.has("prompt"):
				passage.text = "[Murmure isolé : %s]\n%s\n\nLes témoins te voient fixer le verre." % [hero.name, c.prompt]
				_action(c.options.resist, "vat", c.actor, {"option": "resist"}, choices)
			else:
				passage.text = "%s fixe le verre. Vous n’entendez pas le murmure." % hero.name
		"charmed":
			passage.text = "La main de %s s’approche de la vitre.\nTour %d / 2" % [hero.name, c.round]
			if not c.turn_used.has(str(c.actor)):
				_action(hero.name + " : Résister", "vat", c.actor, {"option": "resist"}, choices)
			for ally: Dictionary in _state.party:
				if ally.slot == c.actor or c.turn_used.has(str(ally.slot)): continue
				_action(ally.name + " : Retenir", "vat", ally.slot, {"option": "hold"}, choices)
				_action(ally.name + " : Attendre", "vat", ally.slot, {"option": "wait"}, choices)
		"inside":
			if _coop != null and not c.has("sleep"):
				passage.text = "[Vision : %s]\n%s" % [hero.name, c.prompt]
				if not c.turn_used.has(str(c.actor)):
					_action(c.options.wake, "vat", c.actor, {"option": "wake"}, choices)
					_action(c.options.stay, "vat", c.actor, {"option": "stay"}, choices)
					return
				for slot: int in range(3):
					if slot != int(c.actor) and _coop.can_control_slot(slot):
						_render_vat_witness(_coop.hosted_gameplay_view(slot).context, passage, choices)
						break
				return
			if c.has("prompt") and not c.turn_used.has(str(c.actor)):
				passage.text = "[Vision : %s]\n%s" % [hero.name, c.prompt]
				_action(c.options.wake, "vat", c.actor, {"option": "wake"}, choices)
				_action(c.options.stay, "vat", c.actor, {"option": "stay"}, choices)
			else:
				_render_vat_witness(c, passage, choices)

func _render_vat_witness(c: Dictionary, passage: Label, choices: Control) -> void:
	passage.text = "Témoins : le verre est froid. Derrière, un sourire immobile.\nSommeil : %d · Verre : %d PV · Câbles : %d" % [c.sleep, c.glass_hp, c.cables]
	for ally: Dictionary in _state.party:
		if ally.slot == c.actor or c.turn_used.has(str(ally.slot)): continue
		for pair: Array in [["call_anchor", "Appeler par son Ancrage"], ["break_glass", "Briser le verre"],
				["cut_cables", "Débrancher les câbles"], ["attack_cables", "Attaquer les câbles"], ["wait", "Attendre"]]:
			_action(ally.name + " · " + pair[1], "vat", ally.slot, {"option": pair[0]}, choices)
