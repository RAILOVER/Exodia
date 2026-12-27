extends PanelContainer

signal command_requested(kind: String, actor: int, fields: Dictionary)

const Checks = preload("res://systems/checks.gd")
const Hud = preload("res://ui/hud_icons.gd")
const Combat = preload("res://systems/combat.gd")
const Settings = preload("res://ui/menus/settings_store.gd")
const FocusNavigation = preload("res://ui/focus_navigation.gd")
const BONE := Color(0.886, 0.831, 0.706)
const RED := Color(0.784, 0.157, 0.141)
const MUTED := Color(0.69, 0.65, 0.60)

var _copy: VBoxContainer
var _choices: VBoxContainer
var _passage: Label
var _passage_key: Array = []
var _revealed := 0.0
var _feedback: Label
var _font_size := 16

func _ready() -> void:
	clip_contents = true
	visibility_changed.connect(func() -> void:
		if not is_visible_in_tree():
			_passage_key.clear())
	var border := StyleBoxFlat.new()
	border.bg_color = Color(0.035, 0.026, 0.028, 0.96)
	border.border_color = Color(0.35, 0.22, 0.21)
	border.set_border_width_all(1)
	border.border_width_top = 2
	border.content_margin_left = 18
	border.content_margin_right = 18
	border.content_margin_top = 14
	border.content_margin_bottom = 14
	add_theme_stylebox_override("panel", border)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 22)
	add_child(columns)
	for index in range(2):
		var scroll := ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.follow_focus = true
		scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.size_flags_stretch_ratio = 1.0 if index == 0 else 1.25
		columns.add_child(scroll)
		var list := VBoxContainer.new()
		list.add_theme_constant_override("separation", 7)
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(list)
		if index == 0: _copy = list
		else: _choices = list

func show_story(state: Dictionary, catalog: Dictionary, can_control: Callable, scale_factor: float) -> void:
	_reset_columns(scale_factor)
	var c: Dictionary = state.context
	var special: bool = state.mode == "special"
	var def: Dictionary = catalog.encounters[c.id] if special else catalog.dialogues[c.id]
	var node: Dictionary = {} if special else def.nodes[c.node]
	var actor: int = c.engaged if special and c.engaged >= 0 else c.actor
	var hero: Dictionary = state.party[actor]
	var options: Array = def.verbs if special else node.options
	_label(_copy, def.name, BONE, true)
	_build_story(state, catalog, can_control, def, node, actor, hero, options)
	FocusNavigation.restore(_choices)

func begin_vat(hero: String, scale_factor: float) -> void:
	_reset_columns(scale_factor)
	_passage_key.clear()
	_label(_copy, "La cuve — " + hero, BONE, true)
	_passage = _label(_copy, " ")
	_label(_choices, hero + " · À vous d’agir", BONE, true)
	_feedback = _label(_choices, " ", RED)
	_feedback.hide()

func _reset_columns(scale_factor: float) -> void:
	for list: VBoxContainer in [_copy, _choices]:
		for child: Node in list.get_children():
			list.remove_child(child)
			child.queue_free()
		(list.get_parent() as ScrollContainer).scroll_vertical = 0
	_font_size = maxi(11, roundi(26 * scale_factor))

func _build_story(state: Dictionary, catalog: Dictionary, can_control: Callable, def: Dictionary,
		node: Dictionary, actor: int, hero: Dictionary, options: Array) -> void:
	var c: Dictionary = state.context
	var special: bool = state.mode == "special"
	var passage_key: Array = [state.map, c.id, c.get("node")]
	if _passage_key != passage_key:
		_passage_key = passage_key
		_revealed = 0.0
	_passage = _label(_copy, def.prompt if special else node.text)
	if _passage != null:
		_passage.visible_characters = int(_revealed) if _speed() > 0.0 and not is_inf(_revealed) else -1
		_passage.mouse_filter = Control.MOUSE_FILTER_STOP
		_passage.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
				_finish_passage())
	if node.has("addressed_line"): _label(_copy, node.addressed_line.replace("{hero}", hero.name))
	var glimpse: Dictionary = node.get("glimpse", {})
	if can_control.call(actor) and not glimpse.is_empty() and hero.humanism <= glimpse.max_humanism:
		_label(_copy, glimpse.text, MUTED)
	if not c.get("story_roll", {}).is_empty():
		_copy.add_child(Hud.roll(c.story_roll, catalog.characters.skills, 28))
	if state.get("last_event", {}).get("type") == "line" and state.last_event.text != node.get("text"):
		_label(_copy, state.last_event.text, MUTED)
	if special:
		var tracks: Dictionary = {}
		for clue: Dictionary in def.clues:
			if c.clues.has(clue.id):
				_label(_copy, ("[Témoins] " if clue.get("reaction", false) else "") + clue.text, MUTED)
				if clue.has("names_track"):
					tracks[clue.names_track] = true
		for key: String in def.tracks:
			var track: Dictionary = def.tracks[key]
			var value: int = c.tracks[key]
			_label(_copy, "%s  %s%s" % [track.name if tracks.has(key) else "Piste inconnue",
				"■".repeat(value), "□".repeat(int(track.length) - value)], MUTED)
	for key: String in c.gestures:
		var gesture: Dictionary = c.gestures[key]
		var note: String = {"advice": "conseille", "breath": "prête son souffle", "restraint": "vous retient"}.get(gesture.kind, "")
		if gesture.kind == "advice":
			for row: Dictionary in options:
				if row.id == gesture.choice: note += " : « %s »" % row.label
		_label(_copy, "%s %s" % [state.party[int(key)].name, note], MUTED)
	_label(_choices, "%s · %s" % [hero.name, "À vous de répondre" if can_control.call(actor) else "À l’écoute"], BONE, true)
	var suggestions: Array = []
	for row: Dictionary in options:
		if _can_choose(row, c, hero, special, state.flags, catalog.characters): suggestions.append(row)
	_feedback = _label(_choices, " ", RED)
	_feedback.hide()
	for i in range(3):
		var slot: int = actor if i == 0 else (actor + i) % 3
		var member: Dictionary = state.party[slot]
		if member.hp <= 0 or not can_control.call(slot): continue
		var alternate_actions: Array = []
		for row: Dictionary in options:
			if not special and slot != actor: break
			if not _can_choose(row, c, member, special, state.flags, catalog.characters): continue
			if slot != actor: alternate_actions.append(row)
			else: _button(_choices, _option_label(row, catalog), "choose", slot, {"option": row.id})
		if not alternate_actions.is_empty():
			_dropdown("%s · Intervenir…" % member.name, "choose", slot, alternate_actions)
	for slot in range(3):
		var member: Dictionary = state.party[slot]
		if member.hp <= 0 or not can_control.call(slot): continue
		if slot != actor:
			_label(_choices, "%s · Soutien" % member.name, MUTED)
			if not suggestions.is_empty():
				_dropdown("Conseiller un choix…", "gesture", slot, suggestions)
			var gestures := HFlowContainer.new()
			_choices.add_child(gestures)
			for gesture: Array in [["breath", "Souffle"], ["interpose", "S’interposer"], ["restraint", "Retenue"]]:
				if gesture[0] == "restraint" and not special: continue
				if gesture[0] == "interpose" and (member.get("interposed", false) or def.get("fixed_target", false)): continue
				if c.used.has("%d:%s" % [slot, gesture[0]]): continue
				if gesture[0] in ["breath", "restraint"] and c.gestures.get(str(slot), {}).get("kind") in ["breath", "restraint"]: continue
				_button(gestures, gesture[1], "gesture", slot, {"option": gesture[0]})
		if not special or c.read.has(str(slot)): continue
		for clue: Dictionary in def.clues:
			if clue.has("skill") and not c.clues.has(clue.id) and (not clue.has("requires_flag") or state.flags.has(clue.requires_flag)):
				_button(_choices, "%s · Lire : %s" % [member.name, catalog.characters.skills[clue.skill].name], "read", slot, {"option": clue.id})

func _can_choose(row: Dictionary, c: Dictionary, member: Dictionary, special: bool, flags: Dictionary, characters: Dictionary) -> bool:
	if not Checks.available(row, member, flags, characters.implants): return false
	if not special: return not c.options_used.has(row.id)
	if row.has("requires_track") and c.get("unlocked_track") != row.requires_track: return false
	if c.has("unlocked_track") and not row.has("requires_track") and row.get("outcome") != "leave": return false
	if row.get("actor_only", false) and member.slot != c.actor: return false
	if row.get("ally_only", false) and member.slot == c.actor: return false
	if row.get("engaged_only", false) and c.engaged != member.slot: return false
	if row.has("strike") and not Combat.can_use_weapon(member, characters.weapons) \
			and not Combat.can_use_weapon(member, characters.weapons, true): return false
	return not (row.get("engage", false) and c.engaged >= 0)

func show_feedback(message: String) -> void:
	if _feedback != null:
		_feedback.text = message
		_feedback.show()

func _speed() -> float:
	match get_tree().root.get_meta(Settings.TEXT_SPEED_META, "normal"):
		"lent": return 24.0
		"rapide": return 90.0
		"instantane": return 0.0
		_: return 46.0

func _process(delta: float) -> void:
	if not is_visible_in_tree() or _passage == null or _passage.visible_characters < 0:
		return
	var speed := _speed()
	_revealed += delta * speed
	if speed == 0.0 or _revealed >= _passage.get_total_character_count():
		_finish_passage()
	else:
		_passage.visible_characters = int(_revealed)

func finish_on_key(event: InputEvent) -> bool:
	if not is_visible_in_tree() or not event.is_pressed() or event.is_echo():
		return false
	if event.is_action("ui_accept") or (event is InputEventKey and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]):
		return _finish_passage()
	return false

func _finish_passage() -> bool:
	if _passage == null or _passage.visible_characters < 0:
		return false
	_revealed = INF
	_passage.visible_characters = -1
	return true

func _dropdown(label: String, kind: String, slot: int, rows: Array) -> void:
	var list := OptionButton.new()
	list.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	list.fit_to_longest_item = false
	list.add_item(label)
	for row: Dictionary in rows:
		list.add_item(row.label + (" · DD %d" % row.dc if row.has("dc") else ""))
	list.item_selected.connect(func(index: int) -> void:
		if index <= 0: return
		var id: String = rows[index - 1].id
		var fields: Dictionary = {"option": "advice", "choice": id} if kind == "gesture" else {"option": id}
		command_requested.emit(kind, slot, fields))
	_choices.add_child(list)

func _option_label(row: Dictionary, catalog: Dictionary) -> String:
	var tags: Array[String] = []
	if row.has("class_id"): tags.append(catalog.characters.classes[row.class_id].name)
	if row.has("lineage"): tags.append(catalog.characters.lineages[row.lineage].name)
	if row.has("min_humanism") or row.has("max_humanism"): tags.append("Humanisme")
	if row.has("skill"): tags.append("%s · DD %d" % [catalog.characters.skills[row.skill].name, row.dc])
	var suffix: String = "\n" + "  /  ".join(tags) if not tags.is_empty() else ""
	return row.label + suffix

func _label(parent: Node, value: String, color: Color = BONE, heading := false) -> Label:
	if value.is_empty(): return null
	var label := Label.new()
	label.text = value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", roundi(_font_size * 1.25) if heading else _font_size)
	parent.add_child(label)
	return label

func _button(parent: Node, value: String, kind: String, actor: int, fields: Dictionary) -> void:
	var button := Button.new()
	button.text = value
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.add_theme_font_size_override("font_size", _font_size)
	button.add_theme_color_override("font_color", BONE)
	button.add_theme_color_override("font_hover_color", BONE)
	for variant: String in ["normal", "hover", "pressed", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.085, 0.067, 0.065) if variant == "normal" else Color(0.26, 0.084, 0.079)
		style.border_color = Color(0.32, 0.18, 0.17) if variant == "normal" else RED
		style.border_width_left = 2
		style.content_margin_left = 10
		style.content_margin_right = 8
		style.content_margin_top = 7
		style.content_margin_bottom = 7
		button.add_theme_stylebox_override(variant, style)
	button.pressed.connect(func() -> void: command_requested.emit(kind, actor, fields))
	parent.add_child(button)
