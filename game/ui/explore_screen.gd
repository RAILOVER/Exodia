extends Control

signal command_requested(kind: String, actor: int, fields: Dictionary)

const RoomView = preload("res://ui/room_view.gd")
const Hud = preload("res://ui/hud_icons.gd")
const Mist = preload("res://systems/mist.gd")
const REF := Vector2(1842, 1328)
const SCENE_H := 1280.0

var _room_view: Control
var _status: HBoxContainer
var _context_panel: PanelContainer
var _actions_box: HBoxContainer
var _notice: Label
var _notice_tween: Tween
var _last_whisper := ""
var _state: Dictionary = {}
var _catalog: Dictionary = {}
var _scale := 1.0
var _origin := Vector2.ZERO


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(black)
	_room_view = RoomView.new()
	_room_view.clip_contents = true
	add_child(_room_view)
	_status = HBoxContainer.new()
	_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(_status)

	_notice = Label.new()
	_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice.add_theme_color_override("font_color", Hud.BONE)
	_notice.add_theme_color_override("font_shadow_color", Color.BLACK)
	_notice.add_theme_constant_override("shadow_offset_y", 2)
	_notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_notice.hide()
	add_child(_notice)

	_context_panel = PanelContainer.new()
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(0, 0, 0, 0.88)
	panel.border_color = Hud.GREY
	panel.set_border_width_all(1)
	_context_panel.add_theme_stylebox_override("panel", panel)
	_context_panel.hide()
	add_child(_context_panel)
	_actions_box = HBoxContainer.new()
	_actions_box.add_theme_constant_override("separation", 2)
	_context_panel.add_child(_actions_box)
	resized.connect(_resize)
	_resize()
	if not _state.is_empty():
		show_snapshot(_state, _catalog)


func _resize() -> void:
	_layout()
	if not _state.is_empty():
		_refresh_status()


func _rp(x: float, y: float) -> Vector2:
	return _origin + Vector2(x, y) * _scale


func _layout() -> void:
	if size.x <= 0:
		return
	_scale = minf(size.x / REF.x, size.y / REF.y)
	_origin = (size - REF * _scale) * 0.5
	_room_view.position = _origin
	_room_view.size = Vector2(REF.x, SCENE_H) * _scale
	_status.position = _rp(0, SCENE_H + 3)
	_status.size = Vector2(REF.x * _scale, 43 * _scale)
	_status.add_theme_constant_override("separation", maxi(8, roundi(30 * _scale)))
	_notice.position = _rp(250, 25)
	_notice.size = Vector2(1342, 140) * _scale
	_notice.add_theme_font_size_override("font_size", maxi(12, roundi(24 * _scale)))
	finish_context()


func _refresh_status() -> void:
	for child: Node in _status.get_children():
		_status.remove_child(child)
		child.queue_free()
	var side := maxf(18, 34 * _scale)
	for hero: Dictionary in _state.party:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		var portrait := Hud.art("res://assets/baked/battle/portrait_%d.png" % hero.slot, Vector2.ONE * side)
		portrait.modulate = Color.WHITE if hero.slot == _state.leader else Color(0.68, 0.68, 0.68)
		row.add_child(portrait)
		row.add_child(Hud.stats(hero, 44 * _scale, side))
		_status.add_child(row)
	var leader: Dictionary = _state.party[_state.leader]
	var lantern := int(leader.get("lantern_ticks", 0))
	var torch := int(leader.get("torch_steps", 0))
	_status.add_child(Hud.meter("lantern" if lantern > 0 else "light", lantern if lantern > 0 else torch,
		Mist.LANTERN_TICKS if lantern > 0 else Mist.TORCH_TICKS, Hud.AMBER, 66 * _scale, side, "Lumière"))


func show_snapshot(snapshot: Dictionary, catalog: Dictionary) -> void:
	if not _state.is_empty() and _state.get("map") != snapshot.get("map") and _notice != null:
		_notice.hide()
	_state = snapshot
	_catalog = catalog
	visible = snapshot.get("mode") == "map"
	if not visible or _status == null:
		return
	_refresh_status()
	var whisper: String = snapshot.get("mist", {}).get("whisper", "")
	if whisper != _last_whisper:
		_last_whisper = whisper
		show_notice(whisper)
	_room_view.show_room(snapshot, catalog.rooms[snapshot.map])


func show_notice(copy: String) -> void:
	if copy.is_empty():
		return
	if _notice_tween != null:
		_notice_tween.kill()
	_notice.text = copy
	_notice.modulate.a = 1
	_notice.show()
	_notice_tween = create_tween()
	_notice_tween.tween_interval(4.0)
	_notice_tween.tween_property(_notice, "modulate:a", 0.0, 0.4)
	_notice_tween.tween_callback(_notice.hide)


func style_action(button: Button, icon_id: String, hint: String, primary: bool) -> void:
	button.text = "[E]" if primary else ""
	button.flat = true
	button.add_theme_font_size_override("font_size", maxi(11, roundi(19 * _scale)))
	button.add_theme_color_override("font_color", Hud.BONE)
	var side := maxi(26, roundi(38 * _scale))
	button.custom_minimum_size = Vector2(side + (25 if primary else 0), side)
	Hud.button(button, icon_id, hint, side - 6)


func finish_context() -> void:
	_context_panel.visible = _actions_box.get_child_count() > 0
	if _context_panel.visible:
		_context_panel.reset_size()
		_context_panel.position = _rp(24, SCENE_H - 15) - Vector2(0, _context_panel.size.y)


func actions_container() -> HBoxContainer:
	return _actions_box
