extends Node
## Entry point: the ASCII view, the map, the battle screen and the transitions.
##
## Keys: arrows / ZQSD (WASD) move, Shift runs, Enter/Space validate in battle,
## F1 cycles the views (ASCII / raw 2D / glyph classes), PageUp/PageDown
## change the cell size, H toggles the help.
## Command line (after `--`): --demo plays by itself, --shots=<dir> saves
## screenshots at key moments, --quit-after=<s> quits.

const ASCII_VIEW := preload("res://ascii/ascii_view.tscn")

var ascii: AsciiView
var exploration: Exploration
var battle: Battle
var ui: Control
var help: Label
var demo := false
var shots_dir := ""
var _clock := 0.0
var _quit_after := 0.0
var _shot_queue: Array = []
var _transitioning := false


func _ready() -> void:
	_setup_input()
	for arg in OS.get_cmdline_user_args():
		if arg == "--demo":
			demo = true
		elif arg.begins_with("--shots="):
			shots_dir = arg.trim_prefix("--shots=")
			DirAccess.make_dir_recursive_absolute(shots_dir)
		elif arg.begins_with("--quit-after="):
			_quit_after = float(arg.trim_prefix("--quit-after="))
	ascii = ASCII_VIEW.instantiate()
	add_child(ascii)
	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	ui = Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ui)
	var battle_ui := Control.new()
	battle_ui.name = "BattleUI"
	battle_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	battle_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(battle_ui)
	help = Label.new()
	help.add_theme_font_override("font", load("res://assets/fonts/JetBrainsMono-Bold.ttf"))
	help.add_theme_font_size_override("font_size", 16)
	help.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
	help.position = Vector2(16, 12)
	help.text = "ZQSD / flèches : marcher   Maj : courir   F1 : vues   PgUp/PgDn : cellules   H : aide"
	help.visible = not demo
	ui.add_child(help)
	_start_exploration()


func _start_exploration() -> void:
	exploration = Exploration.new()
	exploration.encounter.connect(_on_encounter)
	ascii.world.add_child(exploration)


func _process(delta: float) -> void:
	_clock += delta
	if _quit_after > 0.0 and _clock > _quit_after:
		get_tree().quit()
	if demo and exploration and exploration.is_inside_tree():
		_autopilot()
	if not _shot_queue.is_empty() and _clock >= _shot_queue[0][0]:
		var entry: Array = _shot_queue.pop_front()
		_save_shot(entry[1], entry[2])


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_view"):
		var mode := (int(ascii.material.get_shader_parameter("debug_view")) + 1) % 3
		ascii.material.set_shader_parameter("debug_view", mode)
	elif event.is_action_pressed("cells_finer"):
		ascii.rows += 12
	elif event.is_action_pressed("cells_coarser"):
		ascii.rows -= 12
	elif event.is_action_pressed("toggle_help"):
		help.visible = not help.visible


func _on_encounter(_monster: Node2D) -> void:
	if _transitioning:
		return
	_transitioning = true
	exploration.input_locked = true
	await _fade(0.0)
	ascii.world.remove_child(exploration)
	battle = Battle.new()
	battle.ui = ui.get_node("BattleUI")
	battle.autopilot = demo
	battle.finished.connect(_on_battle_finished)
	ascii.world.add_child(battle)
	_shot(_clock + 2.2, "battle_start")
	_shot(_clock + 3.5, "battle_attack")
	_shot(_clock + 3.6, "battle_attack_raw", 1)
	_shot(_clock + 3.7, "battle_attack_mask", 2)
	await _fade(1.0)
	_transitioning = false


func _on_battle_finished(result: String) -> void:
	_transitioning = true
	await _fade(0.0)
	battle.queue_free()
	battle = null
	if result == "defeat":
		exploration.queue_free()
		_start_exploration()
	else:
		ascii.world.add_child(exploration)
		exploration.camera.make_current()
		exploration.input_locked = false
		if result == "victory":
			exploration.remove_monster()
		elif exploration.monster:
			exploration.monster.set("_think", 3.0)
	await _fade(1.0)
	_transitioning = false


func _fade(target: float) -> void:
	var tween := create_tween()
	tween.tween_method(func(v: float) -> void: ascii.material.set_shader_parameter("fade", v),
		float(ascii.material.get_shader_parameter("fade")), target, 0.45)
	await tween.finished


## Demo: walk north through the gate into the hall until the monster comes.
func _autopilot() -> void:
	var leader := exploration.party[0]
	if not has_meta("shots_planned"):
		set_meta("shots_planned", true)
		_shot(2.0, "map_courtyard")
	if leader.cell.y == 13 and not has_meta("gate_shot"):
		set_meta("gate_shot", true)
		_shot(_clock + 0.6, "map_gate")
		_shot(_clock + 0.7, "map_gate_raw", 1)
		_shot(_clock + 0.8, "map_gate_mask", 2)
	if leader.cell.y == 9 and not has_meta("hall_shot"):
		set_meta("hall_shot", true)
		_shot(_clock + 0.5, "map_hall")
	exploration.autopilot_dir = Vector2i.UP if leader.cell.y > 3 else Vector2i.ZERO


func _shot(at: float, shot_name: String, view := 0) -> void:
	if shots_dir.is_empty():
		return
	_shot_queue.append([at, shot_name, view])
	_shot_queue.sort_custom(func(a, b): return a[0] < b[0])


func _save_shot(shot_name: String, view: int) -> void:
	var previous: int = ascii.material.get_shader_parameter("debug_view")
	ascii.material.set_shader_parameter("debug_view", view)
	await RenderingServer.frame_post_draw
	ascii.material.set_shader_parameter("debug_view", previous)
	get_viewport().get_texture().get_image().save_png(shots_dir.path_join(shot_name + ".png"))
	print("shot ", shot_name)


func _setup_input() -> void:
	var keys := {
		"move_up": [KEY_W, KEY_UP], "move_down": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"run": [KEY_SHIFT], "toggle_view": [KEY_F1], "toggle_help": [KEY_H],
		"cells_finer": [KEY_PAGEUP], "cells_coarser": [KEY_PAGEDOWN],
	}
	for action: String in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for key: Key in keys[action]:
			var event := InputEventKey.new()
			# Physical keys: W/A/S/D positions are Z/Q/S/D on an AZERTY keyboard.
			event.physical_keycode = key
			InputMap.action_add_event(action, event)
