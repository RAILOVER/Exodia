extends Control
## Écran de combat pré-cuit (tâche R2) : fond, monstre et héros en PNG ASCII
## pré-cuits, HUD en texte réel JetBrains Mono. Lit les instantanés de Session
## (mode "combat"), n'en modifie jamais l'état.
##
## Mise en page MESURÉE sur la maquette docs/art/mockups/combat.png (règle 6 de
## la roadmap) : repère de référence 1842x1580, tout élément est placé en
## coordonnées de référence puis mis à l'échelle — aucune proportion estimée.

signal command_requested(kind: String, actor: int, fields: Dictionary)

const FONT_PATH := "res://assets/fonts/JetBrainsMono-Bold.ttf"
const FocusNavigation = preload("res://ui/focus_navigation.gd")
const BAKED := "res://assets/baked/battle/"
const ZoneArt = preload("res://ui/zone_art.gd")
const Combat = preload("res://systems/combat.gd")
const Shop = preload("res://systems/shop.gd")
const Items = preload("res://systems/items.gd")
const Hud = preload("res://ui/hud_icons.gd")
const StoryPanel = preload("res://ui/story_panel.gd")

# --- repère de référence de la maquette (v9batt3.py / v8c.py) ---
const REF := Vector2(1842, 1580)
const SCENE_H := 1280.0
const HUD_H := 300.0
# Cadres mesurés sur combat.png ; le HUD masque le bas des héros.
const MONSTER_H := 1120.0
const MONSTER_TOP := 90.0
const MONSTER_CX := 921.0
const HERO_XS := [297.0, 636.0, 1497.0]
const HERO_H := 600.0
const HERO_TOP := 720.0
const TARGET_RECT := Rect2(1270, 330, 380, 230)
const TARGET_ROW_H := 48.0
const AIM_FROM := Vector2(1270, 460)
const AIM_TO := Vector2(1010, 300)
const CMD_RECT := Rect2(20, 1304, 300, 260)
const CARD_X0 := 340.0
const CARD_W := 494.0
const CARD_GAP := 16.0

const BONE := Color(0.886, 0.831, 0.706)
const GREY := Color(0.47, 0.455, 0.424)
const DIM := Color(0.275, 0.259, 0.243)
const RED := Color(0.784, 0.157, 0.141)
const BLOOD := Color(0.47, 0.071, 0.063)
const SEL := Color(0.43, 0.078, 0.071)
const HURT := Color(0.667, 0.627, 0.569)
const EFFECT := Color(0.9, 0.59, 0.55)
const PANEL_BG := Color(0, 0, 0, 0.84)

var _font: FontFile
var _black: ColorRect
var _bg: TextureRect
var _monster: TextureRect
var _heroes: Array[TextureRect] = []
var _hud_band: ColorRect
var _hud_line: ColorRect
var _cmd_panel: PanelContainer
var _cmd_rows: Array[Dictionary] = []
var _cards: Array[PanelContainer] = []
var _target_panel: PanelContainer
var _target_rows: Array[Dictionary] = []
var _target_line: Line2D
var _flash: ColorRect
var _story_panel: StoryPanel
var _response: Label
var _mercy: Control
var _roll_box: HBoxContainer
var _last_roll: Dictionary
var _roll_tween: Tween
var _can_control: Callable
var _talk_open := false
var _target_caption := " CIBLE "
var _shake_t := 0.0

var _state: Dictionary = {}
var _catalog: Dictionary = {}
var _menu: Array = []
var _submenu: Array = []
var _actor := -1
var _scale := 1.0
var _origin := Vector2.ZERO
var _nav := {"zone": "", "power": false, "secondary": false, "step": "menu"}


func _ready() -> void:
	_font = load(FONT_PATH)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_black = ColorRect.new()
	_black.color = Color.BLACK
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_black)

	_bg = TextureRect.new()
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_SCALE
	_bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bg.texture = ZoneArt.battle("z0_gates", "z0_outside")
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)

	_monster = TextureRect.new()
	_monster.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_monster.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	# nearest : les glyphes sont de la pixel-art — le filtrage bilineaire
	# ecrasait les hautes lumieres lors de la mise a l'echelle
	_monster.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_monster.texture = ZoneArt.enemy("z0_sentinel")
	_monster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_monster)

	for i in range(3):
		var hero := TextureRect.new()
		hero.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		hero.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
		hero.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		hero.texture = load(BAKED + "hero_back_%d.png" % i)
		hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(hero)
		_heroes.append(hero)

	_target_line = Line2D.new()
	_target_line.width = 2.0
	_target_line.default_color = Color(0.784, 0.235, 0.196, 0.63)
	add_child(_target_line)

	_hud_band = ColorRect.new()
	_hud_band.color = Color(0.024, 0.02, 0.02)
	_hud_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hud_band)

	_hud_line = ColorRect.new()
	_hud_line.color = BLOOD
	_hud_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hud_line)

	_build_command_panel()
	_build_target_panel()
	_build_cards()
	_story_panel = StoryPanel.new()
	_story_panel.hide()
	_story_panel.command_requested.connect(func(kind: String, actor: int, fields: Dictionary) -> void:
		command_requested.emit(kind, actor, fields))
	add_child(_story_panel)
	_response = Label.new()
	_response.hide()
	_response.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_response.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_response.add_theme_font_override("font", _font)
	_response.add_theme_stylebox_override("normal", _panel_style(BLOOD, false))
	_response.add_theme_color_override("font_color", BONE)
	add_child(_response)
	_roll_box = HBoxContainer.new()
	_roll_box.hide()
	add_child(_roll_box)

	_flash = ColorRect.new()
	_flash.color = Color(0.55, 0.05, 0.04, 0.0)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)

	resized.connect(_layout)
	_layout()
	if not _state.is_empty():
		show_snapshot(_state, _catalog)


func _build_command_panel() -> void:
	_cmd_panel = PanelContainer.new()
	_cmd_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cmd_panel)


func _build_target_panel() -> void:
	_target_panel = PanelContainer.new()
	_target_panel.visible = false
	_target_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_target_panel)


func _build_cards() -> void:
	for i in range(3):
		var card := PanelContainer.new()
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.clip_contents = true
		add_child(card)
		_cards.append(card)


# ---------------------------------------------------------------------------
# mise en page mesurée — repère 1842x1580 mis à l'échelle, bandes noires sinon
# ---------------------------------------------------------------------------

func _rp(x: float, y: float) -> Vector2:
	return _origin + Vector2(x, y) * _scale


func _layout() -> void:
	if not is_inside_tree() or size.x < 10:
		return
	_scale = minf(size.x / REF.x, size.y / REF.y)
	_origin = Vector2((size.x - REF.x * _scale) / 2.0, (size.y - REF.y * _scale) / 2.0)
	# fond : exactement la zone de scène 1842x1280 du repère
	_bg.position = _rp(0, 0)
	_bg.size = Vector2(1842, 1280) * _scale
	var mh := MONSTER_H * _scale
	var mw := mh * 486.0 / 1140.0
	if _monster.texture != null:
		mw = mh * float(_monster.texture.get_width()) / float(_monster.texture.get_height())
	_monster.size = Vector2(mw, mh)
	_monster.position = _rp(MONSTER_CX, MONSTER_TOP) - Vector2(mw / 2.0, 0)
	for i in range(3):
		var hh := HERO_H * _scale
		var texture := _heroes[i].texture
		var hw := hh * float(texture.get_width()) / float(texture.get_height())
		_heroes[i].size = Vector2(hw, hh)
		_heroes[i].position = _rp(HERO_XS[i], HERO_TOP) - Vector2(hw / 2.0, 0)
	# bande HUD : y 1280-1580, filet rouge sang de 3 px en haut
	_hud_band.position = _rp(0, SCENE_H)
	_hud_band.size = Vector2(1842 * _scale, HUD_H * _scale + size.y - (_origin.y + REF.y * _scale))
	_hud_line.position = _rp(0, SCENE_H)
	_hud_line.size = Vector2(1842 * _scale, maxf(1.0, 3.0 * _scale))
	# panneau de commandes
	_cmd_panel.position = _rp(CMD_RECT.position.x, CMD_RECT.position.y)
	_cmd_panel.size = CMD_RECT.size * _scale
	_layout_command_rows()
	# cartes
	for i in range(3):
		var x0 := CARD_X0 + i * CARD_W
		_cards[i].position = _rp(x0, CMD_RECT.position.y)
		_cards[i].size = Vector2((CARD_W - CARD_GAP) * _scale, CMD_RECT.size.y * _scale)
	# panneau de ciblage
	_target_panel.position = _rp(TARGET_RECT.position.x, TARGET_RECT.position.y)
	_target_panel.size = Vector2(_target_width(), _target_panel_height()) * _scale
	_layout_target_rows()
	_story_panel.position = _rp(250, 564)
	_story_panel.size = Vector2(1342, 656) * _scale
	_response.position = _rp(58, 154)
	_response.size = Vector2(670, 0) * _scale
	_response.add_theme_font_size_override("font_size", _font_size(24))
	_roll_box.position = _rp(58, 78)
	if _mercy != null:
		_mercy.position = _rp(1270, 255)
	_layout_card_contents()
	_layout_titles()
	_update_target_line()


var _target_title: Label


func _layout_titles() -> void:
	# cartouche de titre mesuré : rectangle noir posé sur la bordure haute
	if _target_title == null:
		_target_title = Label.new()
		_target_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_target_title.add_theme_color_override("font_color", BONE)
		add_child(_target_title)
	_target_title.text = _target_caption
	_target_title.add_theme_font_override("font", _font)
	_target_title.add_theme_font_size_override("font_size", _font_size(14))
	_target_title.position = _rp(TARGET_RECT.position.x + 20, TARGET_RECT.position.y) - Vector2(0, _font_size(14) * 0.75)
	_target_title.visible = _target_panel.visible
	# fond noir derrière le cartouche
	_target_title.add_theme_stylebox_override("normal", _title_bg())


func _title_bg() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color.BLACK
	return box


func _update_target_line() -> void:
	if _target_panel.visible and not _talk_open and is_inside_tree():
		_target_line.points = PackedVector2Array([_rp(AIM_FROM.x, AIM_FROM.y), _rp(AIM_TO.x, AIM_TO.y)])
	else:
		_target_line.points = PackedVector2Array()


func _font_size(ref_px: float) -> int:
	return maxi(9, int(round(ref_px * _scale)))


# ---------------------------------------------------------------------------
# données
# ---------------------------------------------------------------------------

func show_snapshot(snapshot: Dictionary, catalog: Dictionary, can_control: Callable = Callable()) -> void:
	var previous_mode: String = _state.get("mode", "")
	var previous_revision: int = _state.get("revision", -1)
	_state = snapshot
	_catalog = catalog
	_can_control = can_control if can_control.is_valid() else func(_slot: int) -> bool: return true
	var mode: String = _state.get("mode", "")
	if mode not in ["combat", "dialogue", "special", "vat"]:
		visible = false
		return
	visible = true
	if _cmd_panel == null:
		return  # appelé avant _ready : _ready rejouera show_snapshot
	var c: Dictionary = _state.context
	var combat: bool = mode == "combat"
	if previous_mode != mode:
		_close_target_panel()
		_roll_box.hide()
		_last_roll.clear()
	elif combat and previous_revision != snapshot.get("revision", -1):
		_close_target_panel()
	if _mercy != null:
		remove_child(_mercy)
		_mercy.queue_free()
		_mercy = null
	_actor = int(c.order[c.index]) if combat else int(c.engaged if mode == "special" and c.engaged >= 0 else c.actor)
	var room_id := str(_state.get("map", "z0_outside"))
	var room: Dictionary = _catalog.get("rooms", {}).get(room_id, {})
	var zone: String = room.get("zone", _state.get("zone", "z0_gates"))
	_bg.texture = ZoneArt.battle(zone, room_id)
	if _bg.texture.resource_path.is_empty():
		_bg.texture = ZoneArt.room(zone, room_id, room.get("map_art", ""))
	_cmd_panel.visible = combat
	_story_panel.visible = not combat
	if combat:
		var merchant: Dictionary = _catalog.get("merchants", {}).get(str(c.id).trim_prefix("merchant_enemy_"), {})
		if str(c.id).begins_with("merchant_enemy_") and not merchant.is_empty():
			_monster.texture = load(merchant.portrait) as Texture2D
		else:
			_monster.texture = ZoneArt.enemy(c.id)
		_fill_commands()
		if int(c.foe.mercy_goal) > 0:
			_mercy = Hud.meter("mercy", c.foe.mercy, c.foe.mercy_goal, Hud.VIOLET, 370 * _scale, 54 * _scale, "Pitié")
			add_child(_mercy)
		var checked: Dictionary = snapshot.get("last_roll", {})
		if not checked.is_empty() and checked != _last_roll:
			_last_roll = checked.duplicate(true)
			_show_roll(checked)
		var notes: Array[String] = []
		if not c.story_source.is_empty():
			if c.surprised_enemy: notes.append("Vous avez pris l’adversaire de court.")
			if c.surprise: notes.append("La cordée est prise de court.")
		if not c.get("talk_feedback", "").is_empty(): notes.append(c.talk_feedback)
		_response.text = "\n".join(notes)
		_response.visible = not notes.is_empty()
	elif mode == "vat":
		_monster.texture = null
		_response.hide()
	else:
		var def: Dictionary = _catalog.encounters[c.id] if mode == "special" else _catalog.dialogues[c.id]
		var npc: String = def.get("npc", "")
		if npc.is_empty() and c.has("parent"):
			var parent: Dictionary = c.parent.context
			var parent_table: Dictionary = _catalog.encounters if c.parent.mode == "special" else _catalog.dialogues
			npc = parent_table[parent.id].get("npc", "")
		_monster.texture = ZoneArt.npc(npc) if not npc.is_empty() else null
		_response.hide()
	_fill_cards()
	_layout()
	if combat:
		var scope := _target_panel if _target_panel.visible else _cmd_panel
		FocusNavigation.restore(scope)
	elif mode == "vat":
		_story_panel.begin_vat(_state.party[_actor].name, _scale)
	elif not combat:
		_story_panel.show_story(_state, _catalog, _can_control, _scale)

func finish_story_on_key(event: InputEvent) -> bool:
	return _story_panel.finish_on_key(event)

func show_feedback(message: String) -> void:
	if _story_panel.visible:
		_story_panel.show_feedback(message)
	else:
		_response.text = message
		_response.show()

func flash_damage() -> void:
	var tween := create_tween()
	_flash.color.a = 0.35
	tween.tween_property(_flash, "color:a", 0.0, 0.45)
	_shake_t = 0.3


func _show_roll(checked: Dictionary) -> void:
	for child: Node in _roll_box.get_children():
		_roll_box.remove_child(child)
		child.queue_free()
	_roll_box.add_child(Hud.roll(checked, _catalog.characters.skills, 45 * _scale))
	if _roll_tween != null:
		_roll_tween.kill()
	_roll_box.show()
	_roll_box.modulate.a = 1
	_roll_tween = create_tween()
	_roll_tween.tween_interval(2.4)
	_roll_tween.tween_property(_roll_box, "modulate:a", 0.0, 0.4)
	_roll_tween.tween_callback(_roll_box.hide)


func _process(delta: float) -> void:
	if _shake_t > 0.0:
		_shake_t -= delta
		var off: Vector2 = Vector2(randf_range(-4, 4), randf_range(-4, 4)) if _shake_t > 0.0 else Vector2.ZERO
		_monster.position += off - (_monster.get_meta("shake_prev", Vector2.ZERO) as Vector2)
		_monster.set_meta("shake_prev", off)


# ---------------------------------------------------------------------------
# panneau de commandes — mesuré : titre = nom de l'actif, lignes de 34 px,
# ligne choisie sur fond rouge avec « ▶ »
# ---------------------------------------------------------------------------

func _fill_commands() -> void:
	_menu.clear()
	var c: Dictionary = _state.context
	var hero: Dictionary = _state.party[_actor]
	_menu = [
		{"label": "Attaquer", "kind": "submenu", "sub": "attack"},
		{"label": "Techniques", "kind": "submenu", "sub": "techniques"},
	]
	if c.foe.mercy_goal > 0 or not Combat.talk_choices(_state, _catalog, _actor).is_empty():
		_menu.append({"label": "Parler", "kind": "submenu", "sub": "talk"})
	_menu.append({"label": "Objets", "kind": "submenu", "sub": "items"})
	_menu.append({"label": "Garde", "kind": "submenu", "sub": "guard"})
	var allies: Array = []
	for member: Dictionary in _state.party:
		if member.slot != _actor and member.rank == hero.rank:
			allies.append(member)
	if not allies.is_empty():
		_menu.append({"label": "S'interposer", "kind": "submenu", "sub": "interpose"})
	_menu.append({"label": "Fuir", "kind": "direct", "fields": {"option": "flee"}})
	if c.foe.mercy_goal > 0 and c.foe.mercy >= c.foe.mercy_goal:
		_menu.append({"label": "Épargner", "kind": "direct", "fields": {"option": "spare"}})
	_build_command_rows()


func _build_command_rows() -> void:
	for row: Dictionary in _cmd_rows:
		row.button.get_parent().remove_child(row.button)
		row.button.queue_free()
	_cmd_rows.clear()
	if _cmd_panel.get_child_count() == 0:
		var box := Control.new()
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cmd_panel.add_child(box)
	_cmd_panel.add_theme_stylebox_override("panel", _panel_style(BONE, true))
	for i in range(_menu.size()):
		var entry: Dictionary = _menu[i]
		var button := Button.new()
		var id: String = entry.get("sub", entry.get("fields", {}).get("option", ""))
		var icon_id: String = {"items": "item", "techniques": "technique"}.get(id, id)
		Hud.button(button, icon_id, entry.label, _font_size(59))
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.mouse_filter = Control.MOUSE_FILTER_STOP
		button.pressed.connect(_on_menu_chosen.bind(entry))
		button.mouse_entered.connect(_select_command_row.bind(i))
		button.focus_entered.connect(_select_command_row.bind(i))
		_cmd_panel.get_child(0).add_child(button)
		_cmd_rows.append({"button": button, "entry": entry})
	_select_command_row(0)


func _select_command_row(index: int) -> void:
	for i in range(_cmd_rows.size()):
		var row: Dictionary = _cmd_rows[i]
		var button: Button = row.button
		var selected: bool = i == index
		var bg := StyleBoxFlat.new()
		bg.bg_color = SEL if selected else Color(0, 0, 0, 0)
		button.add_theme_stylebox_override("normal", bg)
		button.add_theme_stylebox_override("hover", bg)
		button.add_theme_stylebox_override("focus", bg)
		button.add_theme_stylebox_override("pressed", bg)


func _layout_command_rows() -> void:
	if _cmd_panel.get_child_count() == 0:
		return
	var box: Control = _cmd_panel.get_child(0)
	box.position = Vector2.ZERO
	box.size = _cmd_panel.size
	for i in range(_cmd_rows.size()):
		var button: Button = _cmd_rows[i].button
		button.position = Vector2(12 + (i % 3) * 92, 10 + floori(float(i) / 3) * 80) * _scale
		button.size = Vector2(86, 74) * _scale
		button.add_theme_constant_override("icon_max_width", _font_size(59))


# ---------------------------------------------------------------------------
# panneau de ciblage — mesuré : une ligne par zone (nom + effet tiré des
# données), ligne choisie sur fond rouge, titre « CIBLE »
# ---------------------------------------------------------------------------

func _zone_effect(zone: String) -> String:
	if zone == "torso":
		return ""
	var c: Dictionary = _state.context
	var enemy: Dictionary = _catalog.enemies[c.id]
	var disabled: Array[String] = []
	for attack: Dictionary in enemy.get("attacks", []):
		if attack.get("zone", "") == zone:
			disabled.append(str(attack.get("name", attack.get("id", ""))))
	if disabled.is_empty():
		return ""
	return "désarme : " + ", ".join(disabled)


func _open_submenu(sub: String) -> void:
	_submenu.clear()
	_talk_open = sub == "talk"
	_target_caption = " CIBLE "
	_nav = {"zone": "", "power": false, "secondary": false, "step": "zones"}
	var c: Dictionary = _state.context
	var enemy: Dictionary = _catalog.enemies[c.id]
	var hero: Dictionary = _state.party[_actor]
	var attack_modes: Array[String] = []
	match sub:
		"attack":
			var weapons: Dictionary = _catalog.characters.weapons
			if Combat.can_attack_with(hero, weapons, c.foe):
				attack_modes.append("normale")
				if hero.feat == "great_weapon_master" and weapons[hero.weapon].get("two_handed", false):
					attack_modes.append("puissante")
			if Combat.can_attack_with(hero, weapons, c.foe, true):
				attack_modes.append("secondaire")
			if attack_modes.is_empty():
				_build_target_rows(sub, attack_modes)
				_close_target_panel()
				return
			_nav.secondary = attack_modes[0] == "secondaire"
			var limited: bool = c.get("darkness", false) and not Combat.has_implant_sight(_state, hero)
			var zones: Array = ["torso"] if limited else ["torso"] + enemy.zones.keys()
			for zone in zones:
				if zone != "torso" and int(c.foe.zones[zone]) == 0:
					continue
				var zname: String = "Torse" if zone == "torso" else enemy.zones[zone].name
				_submenu.append({"label": zname, "effect": _zone_effect(zone), "zone": zone,
					"fields": {"option": "attack", "target": zone}})
			_target_panel.visible = true
		"techniques":
			for id: String in hero.implants.values():
				var implant: Dictionary = _catalog.get("implants", {}).get(id, {})
				if not implant.is_empty() and Shop.available_power(hero, implant, id, _state):
					_submenu.append({"label": implant.name, "effect": "", "kind": "use_implant", "fields": {"target": id}})
			if hero.feat == "brawler":
				_submenu.append({"label": "Frapper du poing", "effect": "", "fields": {"option": "brawl"}})
			if c.terrain == "bridge":
				_submenu.append({"label": "Pousser dans les douves", "effect": "", "fields": {"option": "push"}})
			if c.terrain == "esplanade":
				_submenu.append({"label": "Baril d'huile", "effect": "", "fields": {"option": "oil"}})
				_submenu.append({"label": "Renverser le brasero", "effect": "", "fields": {"option": "ignite"}})
				_submenu.append({"label": "Baril d'eau", "effect": "", "fields": {"option": "water"}})
			if _submenu.is_empty():
				_submenu.append({"label": "(aucune technique)", "effect": "", "fields": {}})
			_target_panel.visible = true
		"talk":
			var goal: int = c.foe.mercy_goal
			var mercy: int = c.foe.mercy
			_target_caption = " PARLER "
			for row: Dictionary in Combat.talk_choices(_state, _catalog, _actor):
				var detail: String = "%s · DD %d" % [_catalog.characters.skills[row.skill].name, row.dc] if row.has("skill") else ""
				_submenu.append({"label": row.label, "effect": detail, "fields": {"option": "talk", "target": row.id}})
			if goal > 0 and mercy >= goal:
				_submenu.push_front({"label": "Épargner", "icon": "spare", "fields": {"option": "spare"}})
			if _submenu.is_empty():
				_submenu.append({"label": "Plus rien à dire", "effect": "", "fields": {}})
			_target_panel.visible = true
		"items":
			for id: String in hero.items:
				if Items.usable(hero, id, true):
					_submenu.append({"label": Items.definition(id).name, "icon": Hud.item(id),
						"fields": {"option": "item", "target": id}})
			if hero.torch_lit:
				_submenu.append({"label": "Éteindre la torche", "icon": "light", "fields": {"option": "extinguish_torch"}})
			if hero.lantern_ticks > 0:
				_submenu.append({"label": "Poser la lanterne", "icon": "lantern", "fields": {"option": "drop_lantern"}})
			for member: Dictionary in _state.party:
				if member.rank != hero.rank:
					continue
				if member.slot != _actor and int(hero.items.get("bandage", 0)) > 0:
					_submenu.append({"label": member.name, "icon": Hud.item("bandage"), "fields": {"option": "heal", "target": member.slot}})
				if hero.feat == "field_medic" and member.hp == 0 and member.death_successes < 3 and not c.get("medic_used", false):
					_submenu.append({"label": "Stabiliser : " + member.name, "icon": "hp", "fields": {"option": "stabilize", "target": member.slot}})
			if _submenu.is_empty():
				_submenu.append({"label": "(rien à utiliser ici)", "effect": "", "fields": {}})
			_target_panel.visible = true
		"guard":
			_submenu.append({"label": "Se protéger", "effect": "", "fields": {"option": "guard"}})
			_submenu.append({"label": "Changer de rang", "effect": "", "fields": {"option": "swap"}})
			_target_panel.visible = true
		"interpose":
			for member: Dictionary in _state.party:
				if member.slot == _actor or member.rank != hero.rank:
					continue
				var action: String = "aid" if member.hp == 0 else "assist"
				var lbl: String = ("Relever : " if action == "aid" else "Aider : ") + member.name
				_submenu.append({"label": lbl, "effect": "", "fields": {"option": action, "target": member.slot}})
			if _submenu.is_empty():
				_submenu.append({"label": "(personne à portée)", "effect": "", "fields": {}})
			_target_panel.visible = true
	_build_target_rows(sub, attack_modes)


func _build_target_rows(sub: String, attack_modes: Array[String]) -> void:
	for row: Dictionary in _target_rows:
		row.button.get_parent().remove_child(row.button)
		row.button.queue_free()
	_target_rows.clear()
	if _target_panel.get_child_count() == 0:
		var box := Control.new()
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_target_panel.add_child(box)
	_target_panel.add_theme_stylebox_override("panel", _panel_style(BONE, false, " CIBLE "))
	for i in range(_submenu.size()):
		var entry: Dictionary = _submenu[i]
		var button := Button.new()
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_OFF
		button.mouse_filter = Control.MOUSE_FILTER_STOP
		button.clip_text = true
		button.disabled = entry.fields.is_empty()
		if entry.has("icon"):
			button.text = entry.label
			Hud.button(button, entry.icon, entry.label, _font_size(36))
		button.pressed.connect(_on_target_chosen.bind(entry, sub))
		button.mouse_entered.connect(_select_target_row.bind(i))
		button.focus_entered.connect(_select_target_row.bind(i))
		_target_panel.get_child(0).add_child(button)
		_target_rows.append({"button": button, "entry": entry})
	# la bascule puissante/secondaire est un choix à part, en pied de panneau
	if sub == "attack" and not attack_modes.is_empty() and attack_modes != ["normale"]:
		var toggle := Button.new()
		toggle.flat = true
		toggle.alignment = HORIZONTAL_ALIGNMENT_LEFT
		toggle.name = "mode_toggle"
		toggle.mouse_filter = Control.MOUSE_FILTER_STOP
		toggle.set_meta("modes", attack_modes)
		toggle.set_meta("current", attack_modes[0])
		toggle.disabled = attack_modes.size() == 1
		if not toggle.disabled:
			toggle.pressed.connect(_cycle_attack_mode.bind(toggle))
		_target_panel.get_child(0).add_child(toggle)
		_target_rows.append({"button": toggle, "entry": {"toggle": true}})
		_refresh_attack_toggle(toggle)
	_select_target_row(0)
	_layout()
	if _target_title != null:
		_target_title.visible = _target_panel.visible
	if _target_panel.visible:
		var focused := get_viewport().gui_get_focus_owner()
		if focused != null and _cmd_panel.is_ancestor_of(focused):
			focused.release_focus()
		FocusNavigation.restore(_target_panel)


func _target_row_height() -> float:
	# lignes de 48 px mesurées ; le panneau grandit vers le bas quand les zones
	# réelles dépassent les 4 lignes de la maquette (adaptation déterministe)
	return TARGET_ROW_H

func _target_width() -> float:
	return 520.0 if _talk_open else TARGET_RECT.size.x


func _target_panel_height() -> float:
	var count := 0
	var has_toggle := false
	for row: Dictionary in _target_rows:
		if row.entry.get("toggle", false):
			has_toggle = true
		else:
			count += 1
	return 26.0 + count * TARGET_ROW_H + (34.0 if has_toggle else 0.0) + 8.0


func _cycle_attack_mode(toggle: Button) -> void:
	var order: Array = toggle.get_meta("modes")
	var current: String = toggle.get_meta("current", "normale")
	var next: String = order[(order.find(current) + 1) % order.size()]
	toggle.set_meta("current", next)
	_nav.power = next == "puissante"
	_nav.secondary = next == "secondaire"
	_refresh_attack_toggle(toggle)


func _refresh_attack_toggle(toggle: Button) -> void:
	var current: String = toggle.get_meta("current", "normale")
	toggle.text = "  mode : " + current
	toggle.add_theme_font_override("font", _font)
	toggle.add_theme_font_size_override("font_size", _font_size(14))
	toggle.add_theme_color_override("font_color", EFFECT if current != "normale" else DIM)
	var pos_y: float = (_target_panel_height() - 34.0) * _scale
	toggle.position = Vector2(10.0 * _scale, pos_y)
	toggle.size = Vector2((TARGET_RECT.size.x - 20.0) * _scale, 28.0 * _scale)


func _select_target_row(index: int) -> void:
	for i in range(_target_rows.size()):
		var row: Dictionary = _target_rows[i]
		if row.entry.get("toggle", false):
			continue
		var button: Button = row.button
		var selected: bool = i == index
		var effect: String = row.entry.get("effect", "")
		var text: String = row.entry.label
		if not effect.is_empty():
			text += "\n      " + effect
		button.text = text
		button.add_theme_font_override("font", _font)
		button.add_theme_color_override("font_color", BONE if selected else GREY)
		button.add_theme_color_override("font_hover_color", BONE)
		var bg := StyleBoxFlat.new()
		bg.bg_color = SEL if selected else Color(0, 0, 0, 0)
		button.add_theme_stylebox_override("normal", bg)
		button.add_theme_stylebox_override("hover", bg)
		button.add_theme_stylebox_override("focus", bg)
		button.add_theme_stylebox_override("pressed", bg)


func _layout_target_rows() -> void:
	if _target_panel.get_child_count() == 0:
		return
	var box: Control = _target_panel.get_child(0)
	box.position = Vector2.ZERO
	box.size = _target_panel.size
	var rows_seen := 0
	var row_h := _target_row_height()
	for i in range(_target_rows.size()):
		var row: Dictionary = _target_rows[i]
		var button: Button = row.button
		if row.entry.get("toggle", false):
			_refresh_attack_toggle(button)
			continue
		var w: float = _target_width() * _scale - 20.0 * _scale
		button.position = Vector2(10.0 * _scale, (26.0 + rows_seen * row_h) * _scale)
		button.size = Vector2(w, row_h * _scale)
		# les lignes compressées réduisent la fonte en proportion (17 px mesuré
		# pour des lignes de 48 px)
		button.add_theme_font_size_override("font_size", _font_size(17.0 * row_h / TARGET_ROW_H))
		rows_seen += 1


func _on_menu_chosen(entry: Dictionary) -> void:
	if entry.kind == "direct":
		_close_target_panel()
		command_requested.emit("combat", _actor, entry.fields.duplicate(true))
		return
	_open_submenu(entry.sub)


func _on_target_chosen(entry: Dictionary, sub: String) -> void:
	if entry.get("toggle", false) or entry.fields.is_empty():
		return
	var fields: Dictionary = entry.fields.duplicate(true)
	if sub == "attack":
		if _nav.power:
			fields.power = true
		if _nav.secondary:
			fields.secondary = true
	_close_target_panel()
	command_requested.emit(entry.get("kind", "combat"), _actor, fields)


func _close_target_panel() -> void:
	_target_panel.visible = false
	_talk_open = false
	_submenu.clear()
	_nav.power = false
	_nav.secondary = false
	_update_target_line()


func dismiss_target_panel() -> bool:
	if not _target_panel.visible:
		return false
	_close_target_panel()
	FocusNavigation.restore(_cmd_panel)
	return true


# ---------------------------------------------------------------------------
# cartes — mesuré : portrait de 200 px à (x0+12, cy0+14), nom 22 px, barres
# ---------------------------------------------------------------------------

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
	if title.is_empty():
		return box
	return box


func _fill_cards() -> void:
	for i in range(3):
		var card: PanelContainer = _cards[i]
		for child in card.get_children():
			card.remove_child(child)
			child.queue_free()
		if i >= _state.party.size() or _state.party[i].is_empty():
			continue
		var hero: Dictionary = _state.party[i]
		var active: bool = i == _actor
		card.add_theme_stylebox_override("panel", _panel_style(BONE if active else DIM, active))
		var root := Control.new()
		root.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(root)
		var portrait := TextureRect.new()
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		portrait.texture = load(BAKED + "portrait_%d.png" % i)
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		portrait.set_meta("ref_rect", Rect2(12, 14, 200 * 300.0 / 280.0, 200))
		root.add_child(portrait)
		var rows_data: Array = [
			{"key": "name", "text": str(hero.name).to_upper(), "size": 22, "color": BONE if active else HURT, "dy": 16},
		]
		var stats := VBoxContainer.new()
		var side := maxf(13, 27 * _scale)
		stats.add_child(Hud.meter("hp", hero.hp, hero.hp_max, Hud.RED, 142 * _scale, side, "Vie"))
		stats.add_child(Hud.meter("humanism", hero.humanism, hero.humanism_max, Hud.VIOLET, 142 * _scale, side, "Humanisme"))
		stats.add_child(Hud.wounds(hero.get("injuries", {}), side))
		stats.set_meta("ref_pos", Vector2(238, 57))
		root.add_child(stats)
		var statuses: Array[String] = []
		if hero.get("carried", false):
			statuses.append("porté")
		if int(hero.hp) <= 0:
			statuses.append("à terre")
		if hero.rank == "back":
			statuses.append("arrière")
		if not statuses.is_empty():
			rows_data.append({"key": "status", "text": "* " + ", ".join(statuses), "size": 14, "color": Color(0.75, 0.51, 0.47), "dy": 190})
		for row: Dictionary in rows_data:
			var label := Label.new()
			label.text = row.text
			label.add_theme_font_override("font", _font)
			label.add_theme_font_size_override("font_size", _font_size(row.size))
			label.add_theme_color_override("font_color", row.color)
			label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			label.set_meta("ref_pos", Vector2(24 + 200 * 300.0 / 280.0, row.dy))
			label.set_meta("ref_size", row.size)
			root.add_child(label)
		card.set_meta("filled", true)
	_layout_card_contents()


func _layout_card_contents() -> void:
	for card in _cards:
		if not card.get_meta("filled", false) or card.get_child_count() == 0:
			continue
		var root: Control = card.get_child(0)
		root.position = Vector2.ZERO
		root.size = card.size
		for child in root.get_children():
			if child is TextureRect:
				var rr: Rect2 = child.get_meta("ref_rect")
				child.position = Vector2(rr.position.x, rr.position.y) * _scale
				child.size = rr.size * _scale
			elif child is Label:
				var pos: Vector2 = child.get_meta("ref_pos")
				child.position = pos * _scale
				child.add_theme_font_size_override("font_size", _font_size(child.get_meta("ref_size")))
			elif child is VBoxContainer:
				child.position = child.get_meta("ref_pos") * _scale
