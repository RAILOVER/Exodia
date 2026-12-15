extends Control
## Écran de combat pré-cuit (tâche R2) : fond, monstre et héros en PNG ASCII
## pré-cuits, HUD en texte réel JetBrains Mono. Lit les instantanés de Session
## (mode "combat"), n'en modifie jamais l'état. Reproduit docs/art/mockups/combat.png.

signal command_requested(kind: String, actor: int, fields: Dictionary)

const FONT_PATH := "res://assets/fonts/JetBrainsMono-Bold.ttf"
const BAKED := "res://assets/baked/battle/"

const BONE := Color(0.886, 0.831, 0.706)
const GREY := Color(0.47, 0.455, 0.424)
const DIM := Color(0.275, 0.259, 0.243)
const RED := Color(0.784, 0.157, 0.141)
const BLOOD := Color(0.47, 0.071, 0.063)
const SEL := Color(0.43, 0.078, 0.071)
const CY := Color(0.314, 0.784, 0.824)
const GOLD := Color(0.843, 0.667, 0.353)
const PANEL_BG := Color(0, 0, 0, 0.86)
const HURT := Color(0.6, 0.59, 0.55)

var _font: FontFile
var _bg: TextureRect
var _monster: TextureRect
var _heroes: Array[TextureRect] = []
var _hud: Control
var _cmd_panel: PanelContainer
var _cmd_list: VBoxContainer
var _cards: Array[PanelContainer] = []
var _target_panel: PanelContainer
var _target_list: VBoxContainer
var _target_line: Line2D
var _log_label: Label
var _flash: ColorRect
var _shake_t := 0.0

var _state: Dictionary = {}
var _catalog: Dictionary = {}
var _menu: Array = []          # lignes du menu de commandes courant
var _submenu: Array = []       # lignes du panneau de ciblage ouvert (vide = fermé)
var _actor := -1

@export var reference_size := Vector2(1842, 1280)


func _ready() -> void:
	_font = load(FONT_PATH)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clip_contents = true

	_bg = TextureRect.new()
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg.texture = load(BAKED + "bg_gates.png")
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)

	_monster = TextureRect.new()
	_monster.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_monster.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	_monster.texture = load(BAKED + "sentinel_battle.png")
	_monster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_monster)

	for i in range(3):
		var hero := TextureRect.new()
		hero.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		hero.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
		hero.texture = load(BAKED + "hero_back_%d.png" % i)
		hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(hero)
		_heroes.append(hero)

	_target_line = Line2D.new()
	_target_line.width = 2.0
	_target_line.default_color = Color(0.784, 0.235, 0.196, 0.63)
	add_child(_target_line)

	_hud = Control.new()
	_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hud)

	_build_command_panel()
	_build_target_panel()
	_build_cards()

	_flash = ColorRect.new()
	_flash.color = Color(0.55, 0.05, 0.04, 0.0)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)

	resized.connect(_layout)
	_layout()


func _build_command_panel() -> void:
	_cmd_panel = PanelContainer.new()
	_cmd_panel.add_theme_stylebox_override("panel", _panel_style(BONE, true))
	_cmd_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 4)
	_cmd_panel.add_child(margin)
	_cmd_list = VBoxContainer.new()
	margin.add_child(_cmd_list)
	_hud.add_child(_cmd_panel)


func _build_target_panel() -> void:
	_target_panel = PanelContainer.new()
	_target_panel.add_theme_stylebox_override("panel", _panel_style(BONE, false, " CIBLE "))
	_target_panel.visible = false
	_target_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	_target_panel.add_child(margin)
	_target_list = VBoxContainer.new()
	margin.add_child(_target_list)
	_hud.add_child(_target_panel)


func _build_cards() -> void:
	for i in range(3):
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _panel_style(DIM, false))
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hud.add_child(card)
		_cards.append(card)


func _panel_style(border: Color, double_line: bool, title := "") -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = PANEL_BG
	box.border_color = border
	for side in ["left", "right", "top", "bottom"]:
		box.set("border_width_" + side, 2)
	box.corner_radius_top_left = 2
	box.corner_radius_top_right = 2
	box.corner_radius_bottom_left = 2
	box.corner_radius_bottom_right = 2
	return box


func _layout() -> void:
	if not is_inside_tree() or size.x < 10:
		return
	var hud_h: float = size.y * 0.27
	var stage_h := size.y - hud_h
	# Monstre : centre haut de la zone de scène, ~55 % de sa hauteur
	var mh := stage_h * 0.62
	var mw := mh * 486.0 / 1140.0
	_monster.position = Vector2((size.x - mw) / 2.0, stage_h * 0.06)
	_monster.size = Vector2(mw, mh)
	# Héros : trois positions en bas de la zone de scène, vus de dos
	var xs := [0.30, 0.55, 0.78]
	var scales := [1.0, 0.93, 0.93]
	for i in range(3):
		var hh: float = stage_h * 0.40 * scales[i]
		var hw: float = hh * 390.0 / 600.0
		if i == 1:
			hw = hh * 300.0 / 600.0
		elif i == 2:
			hw = hh * 258.0 / 600.0
		_heroes[i].size = Vector2(hw, hh)
		_heroes[i].position = Vector2(size.x * xs[i] - hw / 2.0, stage_h - hh + stage_h * 0.04)
	# Panneau de commandes : bas gauche, dans la bande HUD
	var cmd_w := clampf(size.x * 0.16, 180.0, 320.0)
	_cmd_panel.position = Vector2(size.x * 0.012, stage_h + hud_h * 0.06)
	_cmd_panel.size = Vector2(cmd_w, hud_h * 0.88)
	# Cartes des héros : le reste de la bande
	var left := size.x * 0.012 + cmd_w + size.x * 0.012
	var total_w := size.x - left - size.x * 0.012
	var gap := size.x * 0.008
	var cw := (total_w - gap * 2.0) / 3.0
	for i in range(3):
		_cards[i].position = Vector2(left + i * (cw + gap), stage_h + hud_h * 0.06)
		_cards[i].size = Vector2(cw, hud_h * 0.88)
	_refresh_cards_layout()
	# Panneau de ciblage : à droite du monstre
	_target_panel.position = Vector2(size.x * 0.66, stage_h * 0.22)
	_target_panel.size = Vector2(clampf(size.x * 0.2, 240.0, 380.0), stage_h * 0.30)
	_update_target_line()


func _update_target_line() -> void:
	if _target_panel.visible and _monster.visible:
		var from := _target_panel.position + Vector2(0, _target_panel.size.y * 0.4)
		var to := _monster.position + _monster.size * Vector2(0.5, 0.35)
		_target_line.points = PackedVector2Array([from, to])
	else:
		_target_line.points = PackedVector2Array()


# ---------------------------------------------------------------------------
# données
# ---------------------------------------------------------------------------

func show_snapshot(snapshot: Dictionary, catalog: Dictionary) -> void:
	_state = snapshot
	_catalog = catalog
	if _state.get("mode") != "combat":
		visible = false
		return
	visible = true
	var c: Dictionary = _state.context
	_actor = int(c.order[c.index])
	_fill_commands()
	_fill_cards()
	_layout()


func flash_damage() -> void:
	var tween := create_tween()
	_flash.color.a = 0.35
	tween.tween_property(_flash, "color:a", 0.0, 0.45)
	_shake_t = 0.3


func _process(delta: float) -> void:
	if _shake_t > 0.0:
		_shake_t -= delta
		var off := Vector2(randf_range(-4, 4), randf_range(-4, 4)) if _shake_t > 0.0 else Vector2.ZERO
		_monster.position += off - (_monster.get_meta("shake_prev", Vector2.ZERO) as Vector2)
		_monster.set_meta("shake_prev", off)


func _fill_commands() -> void:
	for child in _cmd_list.get_children():
		child.queue_free()
	_menu.clear()
	var c: Dictionary = _state.context
	var hero: Dictionary = _state.party[_actor]
	_menu = [
		{"label": "Attaquer", "kind": "submenu", "sub": "attack"},
		{"label": "Techniques", "kind": "submenu", "sub": "techniques"},
	]
	var enemy: Dictionary = _catalog.enemies[c.id]
	var talks: Array = []
	for row: Dictionary in enemy.get("talk", []):
		if not c.talked.has(row.id) and (not row.has("class_id") or row.class_id == hero.class_id):
			talks.append(row)
	if not talks.is_empty():
		_menu.append({"label": "Parler", "kind": "submenu", "sub": "talk"})
	_menu.append({"label": "Objets", "kind": "submenu", "sub": "items"})
	_menu.append({"label": "Garde", "kind": "submenu", "sub": "guard"})
	var allies: Array = []
	for member: Dictionary in _state.party:
		if member.slot != _actor and member.rank == hero.rank and member.hp > 0:
			allies.append(member)
	if not allies.is_empty():
		_menu.append({"label": "S'interposer", "kind": "submenu", "sub": "interpose"})
	_menu.append({"label": "Fuir", "kind": "direct", "fields": {"option": "flee"}})
	for entry: Dictionary in _menu:
		_cmd_list.add_child(_menu_row(entry.label, entry, false))


func _menu_row(label: String, entry: Dictionary, in_target_panel: bool) -> Button:
	var button := Button.new()
	button.flat = true
	button.text = "  " + label
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_override("font", _font)
	button.add_theme_font_size_override("font_size", 13)
	button.custom_minimum_size.y = 19
	button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	button.add_theme_color_override("font_color", GREY)
	button.add_theme_color_override("font_hover_color", BONE)
	button.add_theme_color_override("font_focus_color", BONE)
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.pressed.connect(_on_menu_chosen.bind(entry, in_target_panel))
	return button


func _on_menu_chosen(entry: Dictionary, in_target_panel: bool) -> void:
	if entry.kind == "direct":
		_close_target_panel()
		var fields: Dictionary = entry.fields.duplicate(true)
		if in_target_panel or entry.has("target"):
			fields.target = entry.get("target", fields.get("target", ""))
		command_requested.emit("combat", _actor, fields)
		return
	_open_submenu(entry.sub)


func _open_submenu(sub: String) -> void:
	for child in _target_list.get_children():
		child.queue_free()
	_submenu.clear()
	var c: Dictionary = _state.context
	var enemy: Dictionary = _catalog.enemies[c.id]
	var hero: Dictionary = _state.party[_actor]
	match sub:
		"attack":
			var zones: Array = ["torso"] + enemy.zones.keys()
			for zone in zones:
				if zone != "torso" and int(c.foe.zones[zone]) == 0:
					continue
				var zname: String = "Torse" if zone == "torso" else enemy.zones[zone].name
				_submenu.append({"label": zname, "kind": "direct", "target": zone, "fields": {"option": "attack", "target": zone}})
				if hero.feat == "great_weapon_master" and _catalog.characters.weapons[hero.weapon].get("two_handed", false):
					_submenu.append({"label": zname + " (puissante)", "kind": "direct", "target": zone, "fields": {"option": "attack", "target": zone, "power": true}})
				if not hero.secondary.is_empty():
					_submenu.append({"label": zname + " (secondaire)", "kind": "direct", "target": zone, "fields": {"option": "attack", "target": zone, "secondary": true}})
			_target_panel.visible = true
		"techniques":
			if hero.feat == "brawler":
				_submenu.append({"label": "Frapper du poing", "kind": "direct", "fields": {"option": "brawl"}})
			if c.terrain == "bridge":
				_submenu.append({"label": "Pousser dans les douves", "kind": "direct", "fields": {"option": "push"}})
			if c.terrain == "esplanade":
				_submenu.append({"label": "Baril d'huile", "kind": "direct", "fields": {"option": "oil"}})
				_submenu.append({"label": "Renverser le brasero", "kind": "direct", "fields": {"option": "ignite"}})
				_submenu.append({"label": "Baril d'eau", "kind": "direct", "fields": {"option": "water"}})
			if _submenu.is_empty():
				_submenu.append({"label": "(aucune technique)", "kind": "none", "fields": {}})
			_target_panel.visible = true
		"talk":
			for row: Dictionary in enemy.get("talk", []):
				if not c.talked.has(row.id) and (not row.has("class_id") or row.class_id == hero.class_id):
					_submenu.append({"label": row.label, "kind": "direct", "fields": {"option": "talk", "target": row.id}})
			_target_panel.visible = true
		"items":
			for member: Dictionary in _state.party:
				if member.rank != hero.rank:
					continue
				_submenu.append({"label": "Bandage : " + member.name, "kind": "direct", "fields": {"option": "heal", "target": member.slot}})
				if hero.feat == "field_medic" and member.hp == 0 and member.death_successes < 3 and not c.get("medic_used", false):
					_submenu.append({"label": "Stabiliser : " + member.name, "kind": "direct", "fields": {"option": "stabilize", "target": member.slot}})
			if _submenu.is_empty():
				_submenu.append({"label": "(rien à utiliser ici)", "kind": "none", "fields": {}})
			_target_panel.visible = true
		"guard":
			_submenu.append({"label": "Se protéger", "kind": "direct", "fields": {"option": "guard"}})
			_submenu.append({"label": "Changer de rang", "kind": "direct", "fields": {"option": "swap"}})
			_target_panel.visible = true
		"interpose":
			for member: Dictionary in _state.party:
				if member.slot == _actor or member.rank != hero.rank:
					continue
				var action: String = "aid" if member.hp == 0 else "assist"
				var lbl: String = ("Relever : " if action == "aid" else "Aider : ") + member.name
				_submenu.append({"label": lbl, "kind": "direct", "fields": {"option": action, "target": member.slot}})
			if _submenu.is_empty():
				_submenu.append({"label": "(personne à portée)", "kind": "none", "fields": {}})
			_target_panel.visible = true
	for entry: Dictionary in _submenu:
		if entry.kind != "none":
			_target_list.add_child(_menu_row(entry.label, entry, true))
		else:
			var label := Label.new()
			label.text = entry.label
			label.add_theme_font_override("font", _font)
			label.add_theme_color_override("font_color", DIM)
			_target_list.add_child(label)
	_update_target_line()


func _close_target_panel() -> void:
	_target_panel.visible = false
	_submenu.clear()
	_update_target_line()


func _fill_cards() -> void:
	for i in range(3):
		var card: PanelContainer = _cards[i]
		for child in card.get_children():
			child.queue_free()
		if i >= _state.party.size() or _state.party[i].is_empty():
			continue
		var hero: Dictionary = _state.party[i]
		var active: bool = i == _actor
		card.add_theme_stylebox_override("panel", _panel_style(BONE if active else DIM, active))
		var root := HBoxContainer.new()
		root.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(root)
		var portrait := TextureRect.new()
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		portrait.texture = load(BAKED + "portrait_%d.png" % i)
		portrait.custom_minimum_size = Vector2(0, 0)
		portrait.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		portrait.size_flags_stretch_ratio = 0.34
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(portrait)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.size_flags_stretch_ratio = 0.66
		info.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(info)
		var name_label := _card_label(hero.name, 19, BONE if active else HURT)
		info.add_child(name_label)
		var cls: String = str(hero.get("class_id", ""))
		if _catalog.has("characters") and _catalog.characters.classes.has(cls):
			cls = _catalog.characters.classes[cls].name
		info.add_child(_card_label(cls, 12, GREY))
		var hp_row := HBoxContainer.new()
		hp_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hp_row.add_child(_card_label("PV  ", 13, GREY))
		var hp_bar := _card_label(_bar(int(hero.hp), int(hero.hp_max), 12), 13, RED)
		hp_row.add_child(hp_bar)
		info.add_child(hp_row)
		info.add_child(_card_label("%d/%d" % [int(hero.hp), int(hero.hp_max)], 12, GREY))
		var hum: int = int(hero.get("humanism", 0))
		var hum_row := HBoxContainer.new()
		hum_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hum_row.add_child(_card_label("HUM ", 13, GREY))
		var hum_color: Color = CY if hum > 50 else (Color(0.35, 0.59, 0.61) if hum > 30 else Color(0.59, 0.314, 0.63))
		hum_row.add_child(_card_label(_bar(hum, 100, 12), 13, hum_color))
		info.add_child(hum_row)
		info.add_child(_card_label("%d%%" % hum, 12, GREY))
		var statuses: Array[String] = []
		if hero.get("carried", false):
			statuses.append("porté")
		if int(hero.hp) <= 0:
			statuses.append("à terre")
		if hero.rank == "back":
			statuses.append("arrière")
		if not statuses.is_empty():
			info.add_child(_card_label("* " + ", ".join(statuses), 12, Color(0.75, 0.51, 0.47)))


func _refresh_cards_layout() -> void:
	pass


func _card_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", _font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _bar(value: int, maximum: int, width: int) -> String:
	var filled: int = clampi(int(round(width * float(value) / float(maximum))), 0, width)
	return "█".repeat(filled) + "░".repeat(width - filled)
