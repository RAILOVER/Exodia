extends Control

signal command_requested(kind: String, actor: int, fields: Dictionary)

const BattleScreen = preload("res://ui/battle_screen.gd")
const ZoneArt = preload("res://ui/zone_art.gd")
const Combat = preload("res://systems/combat.gd")
const FONT = preload("res://assets/fonts/JetBrainsMono-Bold.ttf")
const REF := Vector2(1842, 1580)
const SCENE_H := 1280.0
const HUD_H := 300.0
const BONE := BattleScreen.BONE
const GREY := BattleScreen.GREY
const DIM := BattleScreen.DIM
const RED := BattleScreen.RED
const BLOOD := BattleScreen.BLOOD
const SEL := BattleScreen.SEL
const PANEL_BG := BattleScreen.PANEL_BG
const VIOLET := Color("#c4afce")
const GESTURES := {"breath": "Souffle", "interpose": "S’interposer", "restraint": "Retenue"}

var _canvas: Control
var _background: TextureRect
var _speaker: TextureRect
var _tracks: VBoxContainer
var _notes: PanelContainer
var _clues: VBoxContainer
var _witnesses: Array[VBoxContainer] = []
var _speaker_name: Label
var _actor_name: Label
var _passage: Label
var _feedback: Label
var _choice_title: Label
var _choices: VBoxContainer
var _passage_key: Array = []
var _adviser := -1
var _revealed := 0.0
var _time := 0.0
var _coop: CoopSession
var _state: Dictionary
var _catalog: Dictionary
var _options: Array
var _actor: int
var _special: bool

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_NEAREST
	clip_contents = true
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.mouse_filter = MOUSE_FILTER_IGNORE
	black.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(black)
	_canvas = Control.new()
	_canvas.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_canvas)
	_background = _texture(_canvas, Rect2(0, 0, REF.x, SCENE_H), TextureRect.STRETCH_SCALE)
	_background.modulate = Color("#a29a99")
	var frame := _panel(_canvas, Rect2(20, 20, 1802, 1240), DIM, Color.TRANSPARENT)
	frame.mouse_filter = MOUSE_FILTER_IGNORE
	_speaker = _texture(_canvas, Rect2(530, 70, 782, 1080), TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	var band := _panel(_canvas, Rect2(0, SCENE_H, REF.x, HUD_H), Color.TRANSPARENT, Color(0.024, 0.02, 0.02), 0)
	band.mouse_filter = MOUSE_FILTER_IGNORE
	_panel(_canvas, Rect2(0, SCENE_H, REF.x, 3), BLOOD, BLOOD, 0).mouse_filter = MOUSE_FILTER_IGNORE

	var track_panel := _panel(_canvas, Rect2(32, 32, 510, 0), DIM)
	_tracks = _column(track_panel, 8)
	_notes = _panel(_canvas, Rect2(522, 1110, 798, 142), DIM)
	var notes_scroll := _scroll(_notes)
	_clues = _column(notes_scroll, 8)
	for x in [32, 1380]:
		var witness := _panel(_canvas, Rect2(x, 787, 430, 263), DIM)
		_witnesses.append(_column(witness, 9))

	var text_box := _panel(_canvas, Rect2(20, 1304, 1020, 260), GREY)
	text_box.gui_input.connect(_passage_clicked)
	var text_column := _column(text_box, 9)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 16)
	text_column.add_child(header)
	_speaker_name = _label(header, "", 32, RED)
	_speaker_name.size_flags_horizontal = SIZE_EXPAND_FILL
	_speaker_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_actor_name = _label(header, "", 23, BONE)
	_actor_name.add_theme_stylebox_override("normal", _style(DIM, Color("#251d22"), 6))
	var passage_scroll := _scroll(text_column)
	_passage = _label(passage_scroll, "", 29, BONE, true)
	_passage.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_passage.size_flags_horizontal = SIZE_EXPAND_FILL
	passage_scroll.gui_input.connect(_passage_clicked)
	_feedback = _label(text_column, "", 21, VIOLET)
	_feedback.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_feedback.hide()

	var choice_panel := _panel(_canvas, Rect2(1058, 1304, 764, 260), GREY)
	var choice_body := _column(choice_panel, 7)
	_choice_title = _label(choice_body, "CHOISIR", 22, BONE)
	_choices = _column(_scroll(choice_body), 3)
	resized.connect(_layout)
	visibility_changed.connect(_reset_when_hidden)
	_layout()

func _layout() -> void:
	var fit := minf(size.x / REF.x, size.y / REF.y)
	_canvas.scale = Vector2.ONE * fit
	_canvas.position = ((size - REF * fit) * 0.5).round()

func show_snapshot(snapshot: Dictionary, catalog: Dictionary, coop: CoopSession = null) -> void:
	if snapshot.get("mode") not in ["dialogue", "special"]:
		hide()
		return
	_state = snapshot
	_catalog = catalog
	_coop = coop
	show()
	var context: Dictionary = snapshot.context
	_special = snapshot.mode == "special"
	var definition: Dictionary = (catalog.encounters if _special else catalog.dialogues)[context.id]
	var node: Dictionary = {} if _special else definition.nodes[context.node]
	_actor = int(context.engaged if _special and context.engaged >= 0 else context.actor)
	_options = definition.verbs if _special else node.options
	var hero: Dictionary = snapshot.party[_actor]
	var room: Dictionary = catalog.rooms[snapshot.map]
	var background := ZoneArt.battle(room.zone, snapshot.map)
	if background.resource_path.is_empty():
		background = ZoneArt.room(room.zone, snapshot.map)
	_background.texture = background if not background.resource_path.is_empty() else null
	var npc_id := str(definition.get("npc", ""))
	var portrait := ZoneArt.npc(npc_id) if not npc_id.is_empty() else null
	_speaker.texture = portrait if portrait != null and not portrait.resource_path.is_empty() else null
	_speaker.visible = _speaker.texture != null
	_speaker_name.text = definition.name
	_actor_name.text = hero.name
	var passage: String = definition.prompt if _special else node.text
	if node.has("addressed_line"):
		passage += "\n\n" + str(node.addressed_line).replace("{hero}", hero.name)
	var glimpse: Dictionary = node.get("glimpse", {})
	if _can_control(_actor) and not glimpse.is_empty() and hero.humanism <= glimpse.max_humanism:
		passage += "\n\n" + str(glimpse.text)
	var key := [snapshot.map, context.id, context.get("node")]
	if key != _passage_key:
		_adviser = -1
		_revealed = 0.0
		_passage.visible_characters = 0
		_passage_key = key
	_passage.text = passage
	if _adviser == _actor or (_adviser >= 0 and not _can_act(_adviser)):
		_adviser = -1
	_fill_tracks(definition, context)
	_fill_witnesses(definition, context)
	_fill_choices()

func set_feedback(message: String) -> void:
	_feedback.text = message
	_feedback.tooltip_text = message
	_feedback.visible = not message.is_empty()

func _reset_when_hidden() -> void:
	if not visible:
		_passage_key.clear()
		_adviser = -1
		set_feedback("")

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	_speaker.position.y = 70.0 + sin(_time * 1.7) * 5.0
	if _passage.visible_characters >= 0:
		_revealed += delta * 46.0
		_passage.visible_characters = int(_revealed)
		if _revealed >= _passage.get_total_character_count():
			_passage.visible_characters = -1

func finish_on_key(event: InputEvent) -> bool:
	if not event is InputEventKey or not event.pressed or event.echo or _passage.visible_characters < 0:
		return false
	if event.keycode not in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		return false
	_passage.visible_characters = -1
	return true

func _passage_clicked(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_passage.visible_characters = -1

func _fill_tracks(definition: Dictionary, context: Dictionary) -> void:
	_clear(_tracks)
	_clear(_clues)
	_tracks.get_parent().visible = _special and not definition.get("tracks", {}).is_empty()
	_notes.hide()
	if not _special:
		return
	var names := {}
	for clue: Dictionary in definition.clues:
		if not context.clues.has(clue.id):
			continue
		if clue.has("names_track"):
			names[clue.names_track] = definition.tracks[clue.names_track].name
		var witness: bool = clue.get("reaction", false)
		_label(_clues, ("[Témoins]  " if witness else "") + clue.text, 24, VIOLET if witness else BONE, true)
	_notes.visible = _clues.get_child_count() > 0
	for track: String in definition.tracks:
		var row := HBoxContainer.new()
		_tracks.add_child(row)
		_label(row, names.get(track, "Piste inconnue"), 23, BONE).size_flags_horizontal = SIZE_EXPAND_FILL
		var total := int(definition.tracks[track].length)
		var filled := clampi(int(context.tracks.get(track, 0)), 0, total)
		_label(row, "■ ".repeat(filled), 24, RED)
		_label(row, "□ ".repeat(total - filled), 24, GREY)
	var track_panel: Control = _tracks.get_parent()
	track_panel.size.y = 0

func _fill_witnesses(definition: Dictionary, context: Dictionary) -> void:
	var index := 0
	for slot in range(_state.party.size()):
		if slot == _actor:
			continue
		var hero: Dictionary = _state.party[slot]
		var card := _witnesses[index]
		index += 1
		_clear(card)
		var identity := HBoxContainer.new()
		identity.add_theme_constant_override("separation", 14)
		card.add_child(identity)
		var portrait := _texture(identity, Rect2(), TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
		portrait.custom_minimum_size = Vector2(114, 128)
		portrait.texture = load("res://assets/baked/battle/portrait_%d.png" % slot)
		var caption := _column(identity, 8)
		caption.size_flags_horizontal = SIZE_EXPAND_FILL
		caption.alignment = BoxContainer.ALIGNMENT_CENTER
		_label(caption, hero.name, 26, BONE).text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var gesture: Dictionary = context.gestures.get(str(slot), {})
		var bark := _label(caption, _bark(hero, gesture), 22, VIOLET, true)
		bark.add_theme_stylebox_override("normal", _style(DIM, Color("#251d22"), 10))
		if _can_act(slot):
			var pills := GridContainer.new()
			pills.columns = 2
			pills.add_theme_constant_override("h_separation", 6)
			pills.add_theme_constant_override("v_separation", 6)
			card.add_child(pills)
			for kind: String in GESTURES:
				if (kind == "restraint" and not _special) or (kind == "interpose" and definition.get("fixed_target", false)):
					continue
				var pill := _button(pills, GESTURES[kind], 21, true, _emit_command.bind("gesture", slot, {"option": kind}))
				var supporting: bool = gesture.get("kind") in ["breath", "restraint"]
				pill.disabled = hero.get("interposed", false) if kind == "interpose" else (
					supporting or context.used.has("%d:%s" % [slot, kind]))
			var advise := _button(pills, "Conseiller", 21, true, _toggle_advice.bind(slot, definition, context))
			advise.toggle_mode = true
			advise.set_pressed_no_signal(_adviser == slot)

func _bark(hero: Dictionary, gesture: Dictionary) -> String:
	if gesture.get("kind") == "advice":
		for row: Dictionary in _options:
			if row.id == gesture.get("choice"):
				return "Conseil : " + str(row.label)
	if not gesture.is_empty():
		return GESTURES.get(gesture.get("kind"), "En retrait")
	return "À terre" if hero.hp <= 0 else ("Guette une ouverture" if _special else "Écoute en retrait")

func _toggle_advice(slot: int, definition: Dictionary, context: Dictionary) -> void:
	_adviser = -1 if _adviser == slot else slot
	_fill_witnesses(definition, context)
	_fill_choices()

func _fill_choices() -> void:
	_clear(_choices)
	var context: Dictionary = _state.context
	var definition: Dictionary = (_catalog.encounters if _special else _catalog.dialogues)[context.id]
	_choice_title.text = "CHOISIR" if _adviser < 0 else "CONSEILLER  ·  " + str(_state.party[_adviser].name)
	var slots: Array = [_actor]
	if _special and _adviser < 0:
		for slot in range(_state.party.size()):
			if slot != _actor:
				slots.append(slot)
	for slot: int in slots:
		if (_adviser < 0 and not _can_act(slot)) or _state.party[slot].hp <= 0:
			continue
		var hero: Dictionary = _state.party[slot]
		for option: Dictionary in _options:
			if not _option_available(option, slot, hero, context):
				continue
			var prefix: String = hero.name + "  ·  " if _adviser < 0 else ""
			var tag: String = "  [%s]" % _skill(option.skill) if option.has("skill") else ("  [Test]" if option.has("dc") else "")
			var callback := _emit_command.bind("choose", slot, {"option": option.id})
			if _adviser >= 0:
				callback = _emit_advice.bind(_adviser, option.id, definition, context)
			_choice(prefix + option.label + tag, callback)
		if _special and _adviser < 0 and not context.read.has(str(slot)):
			for clue: Dictionary in definition.clues:
				if clue.has("skill") and not context.clues.has(clue.id) and _flag_available(clue):
					_choice("%s  ·  [Lire · %s]" % [hero.name, _skill(clue.skill)],
						_emit_command.bind("read", slot, {"option": clue.id}))
	if _choices.get_child_count() == 0:
		_label(_choices, "Aucun conseil disponible" if _adviser >= 0 else "En attente d’une décision", 24, BONE)

func _option_available(option: Dictionary, slot: int, hero: Dictionary, context: Dictionary) -> bool:
	if not _flag_available(option) or option.get("class_id", hero.class_id) != hero.class_id:
		return false
	if hero.humanism < option.get("min_humanism", -1) or hero.humanism > option.get("max_humanism", INF):
		return false
	if hero.chrome < option.get("min_chrome", 0) and not hero.implants.values().has("auxiliary_cortex"):
		return false
	var cost: Dictionary = option.get("cost", {})
	for item in cost:
		if hero.items.get(item, 0) < cost[item]:
			return false
	if not _special:
		return not context.options_used.has(option.id)
	if option.has("requires_track") and option.requires_track != context.get("unlocked_track"):
		return false
	if context.has("unlocked_track") and not option.has("requires_track") and option.get("outcome") != "leave":
		return false
	if option.has("strike") and not Combat.can_use_weapon(hero, _catalog.characters.weapons) \
			and not Combat.can_use_weapon(hero, _catalog.characters.weapons, true):
		return false
	return not ((option.get("actor_only", false) and slot != context.actor)
		or (option.get("ally_only", false) and slot == context.actor)
		or (option.get("engaged_only", false) and slot != context.engaged)
		or (option.get("engage", false) and context.engaged >= 0))

func _flag_available(row: Dictionary) -> bool:
	return not row.has("requires_flag") or _state.flags.has(row.requires_flag)

func _skill(id: String) -> String:
	return _catalog.characters.skills.get(id, {}).get("name", "Test")

func _can_control(slot: int) -> bool:
	return _coop == null or _coop.can_control_slot(slot)

func _can_act(slot: int) -> bool:
	return _state.party[slot].hp > 0 and _can_control(slot)

func _emit_advice(slot: int, choice: String, definition: Dictionary, context: Dictionary) -> void:
	_adviser = -1
	_fill_witnesses(definition, context)
	_fill_choices()
	_emit_command("gesture", slot, {"option": "advice", "choice": choice})

func _emit_command(kind: String, slot: int, fields: Dictionary) -> void:
	if _can_act(slot):
		command_requested.emit(kind, slot, fields)

func _choice(copy: String, callback: Callable) -> void:
	var button := _button(_choices, copy, 25, false, callback)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.custom_minimum_size.y = 42

func _button(parent: Control, copy: String, font_size: int, pill: bool, callback: Callable) -> Button:
	var button := Button.new()
	button.text = copy
	button.add_theme_font_override("font", FONT)
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", BONE)
	button.add_theme_color_override("font_hover_color", BONE)
	button.add_theme_color_override("font_pressed_color", BONE)
	button.add_theme_color_override("font_disabled_color", GREY)
	var radius := 7 if pill else 0
	button.add_theme_stylebox_override("normal", _style(DIM if pill else Color.TRANSPARENT,
		Color("#221b20") if pill else Color.TRANSPARENT, 8, radius))
	button.add_theme_stylebox_override("hover", _style(SEL, SEL, 8, radius))
	button.add_theme_stylebox_override("pressed", _style(RED, SEL, 8, radius))
	button.add_theme_stylebox_override("disabled", _style(DIM, PANEL_BG, 8, radius))
	button.add_theme_stylebox_override("focus", _style(GREY, Color.TRANSPARENT, 8, radius))
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func _texture(parent: Control, rect: Rect2, stretch: TextureRect.StretchMode) -> TextureRect:
	var texture := TextureRect.new()
	texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	texture.stretch_mode = stretch
	texture.mouse_filter = MOUSE_FILTER_IGNORE
	texture.position = rect.position
	texture.size = rect.size
	parent.add_child(texture)
	return texture

func _panel(parent: Control, rect: Rect2, border: Color, background := PANEL_BG, padding := 14) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _style(border, background, padding))
	panel.position = rect.position
	panel.size = rect.size
	parent.add_child(panel)
	return panel

func _style(border: Color, background: Color, padding: int, radius := 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1 if border.a > 0.0 else 0)
	style.set_corner_radius_all(radius)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_content_margin(side, padding)
	return style

func _column(parent: Control, separation: int) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", separation)
	column.size_flags_horizontal = SIZE_EXPAND_FILL
	column.mouse_filter = MOUSE_FILTER_PASS
	parent.add_child(column)
	return column

func _scroll(parent: Control) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.follow_focus = true
	parent.add_child(scroll)
	return scroll

func _label(parent: Control, copy: String, font_size: int, color: Color, wrap := false) -> Label:
	var label := Label.new()
	label.text = copy
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label

func _clear(parent: Control) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()
