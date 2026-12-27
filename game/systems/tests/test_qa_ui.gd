extends "res://systems/tests/zone_test_base.gd"

const Title = preload("res://ui/title/title_screen.tscn")
const Slots = preload("res://ui/menus/save_slots.gd")
const Journal = preload("res://ui/menus/journal_menu.gd")
const Settings = preload("res://ui/menus/settings_store.gd")
const Loader = preload("res://ui/loading/loading_screen.gd")
const Lobby = preload("res://ui/lobby/lobby_screen.tscn")
const Saves = preload("res://ui/menus/save_load_menu.gd")
const FontPath := "res://assets/fonts/JetBrainsMono-Bold.ttf"

var _gates: Control
var _capture := ""
var _baseline := false
var _slots: Slots
var _directory := ""


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var args := OS.get_cmdline_user_args()
	_capture = args[0] if not args.is_empty() else ""
	_baseline = args.has("--baseline")
	_directory = "user://qa-ui-%d" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(_directory)
	_slots = Slots.new(_directory)
	if not _baseline:
		await _lobby()
	await _title_and_party()
	if is_instance_valid(_gates) and is_instance_valid(session) and state().mode == "map":
		await _combat()
		if not _baseline:
			await _exploration_and_saves()
			await _story_and_shops()
			await _defeat_flow()
	for slot in range(1, Slots.AUTOMATIC_SLOT + 1):
		_slots.delete_slot(slot)
	DirAccess.remove_absolute(_directory.path_join("settings.cfg"))
	DirAccess.remove_absolute(_directory)
	print("%d assertions, %d failures — %s" % [_checks, _failures, get_script().resource_path.get_file()])
	quit(int(_failures > 0))


func _title_and_party() -> void:
	var previous := current_scene
	if is_instance_valid(previous):
		previous.free()
	var title: Control = Title.instantiate()
	title._slots = _slots
	root.add_child(title)
	current_scene = title
	await _settle()
	_check_font(title, "title")
	await _shot("titre")
	_tap(_key(KEY_UP))
	expect(title._menu.selected_index == 6, "keyboard wraps the title menu")
	_tap(_pad(JOY_BUTTON_DPAD_UP))
	expect(title._menu.selected_index == 5, "gamepad moves in the title menu")
	await _click(title._menu._buttons[4])
	if expect(title._overlay != null, "mouse opens options"):
		var options: Control = title._overlay
		_check_font(options, "options")
		await _shot("options")
		_tap(_pad(JOY_BUTTON_DPAD_DOWN))
		expect(root.gui_get_focus_owner() == options._sliders.music_volume[0], "gamepad navigates options")
		_tap(_key(KEY_ESCAPE))
		expect(title._overlay == null and root.gui_get_focus_owner() == title._menu, "closing options restores title focus")
	var path := _directory.path_join("settings.cfg")
	var settings := Settings.new(path)
	settings.set_value("text_speed", "instantane")
	settings.set_value("master_volume", 0.42)
	settings.set_value("reduced_flicker", true)
	settings.rebind_action("ui_accept", KEY_F)
	var restarted := Settings.new(path)
	expect(settings.save_settings() == OK and restarted.load_settings() == OK
		and restarted.get_value("text_speed") == "instantane"
		and is_equal_approx(restarted.get_value("master_volume"), 0.42)
		and restarted.get_value("reduced_flicker") and restarted.get_value("keybinds").ui_accept == KEY_F,
		"fresh options store restores accessibility, audio and bindings")
	title._settings.apply_all(self)
	await _click(title._menu._buttons[1])
	await _shot("chargement", false)
	await _settle()
	_gates = current_scene
	if not expect(is_instance_valid(_gates) and _gates != title, "title launches the game"):
		return
	session = _gates._session
	session._save_path = _directory.path_join(Slots.LEGACY_FILENAME)
	_check_font(_gates, "creation")
	if not _baseline:
		expect(_has_focus(_gates._actions), "creation has initial focus")
	await _shot("creation")
	_gates._start_demo_party()
	await _settle()


func _combat() -> void:
	session._combat.open("z0_sentinel", "esplanade")
	session._state.context.order = [0, 1, 2, 3]
	session._state.context.index = 0
	_gates._render(state())
	await _settle()
	var battle: Control = _gates._battle
	_tap(_key(KEY_ENTER))
	await _shot("combat-clavier")
	if _baseline:
		return
	if expect(battle._target_panel.visible and _has_focus(battle._target_panel),
			"keyboard opens and focuses combat targets"):
		_tap(_pad(JOY_BUTTON_B))
		expect(not battle._target_panel.visible and _has_focus(battle._cmd_panel),
			"gamepad cancel closes targets and returns to commands")
		await _click(battle._cmd_rows[0].button)
		expect(battle._target_panel.visible, "mouse opens combat targets")
		_check_font(battle, "combat")
		_tap(_pad(JOY_BUTTON_B))
		_tap(_key(KEY_ESCAPE))
		await _click(battle._cmd_rows[0].button)
		expect(not battle._target_panel.visible, "clicking outside pause does not activate underlying combat")
		_tap(_key(KEY_ESCAPE))
	session._to_map()
	_gates._render(state())
	await _settle()


func _exploration_and_saves() -> void:
	var catalog := session.catalog()
	var restored := Session.new(true, 39)
	restored._save_path = _directory.path_join(Slots.LEGACY_FILENAME)
	var camps := {}
	for room_id: String in catalog.rooms:
		var area: Dictionary = catalog.rooms[room_id]
		for event: Dictionary in area.events:
			if event.get("action") == "camp" and not camps.has(area.zone):
				camps[area.zone] = [room_id, event]
	expect(camps.size() == 12, "all twelve zones have a saveable camp")
	for zone_id: String in camps:
		var camp: Array = camps[zone_id]
		session._place(camp[0], [camp[1].x, camp[1].y])
		_gates._render(state())
		await _settle()
		var snapshot := state()
		var zone_name: String = catalog.zones[zone_id].name
		expect(_gates._explore.visible and _gates._explore._context_panel.visible, zone_id + " renders camp actions")
		if not _capture.is_empty():
			await _shot(zone_id, false)
		var revision: int = snapshot.revision
		_tap(_pad(JOY_BUTTON_A))
		expect(state().revision > revision, zone_id + " gamepad activates the camp")
		var automatic := _slots.load_slot(Slots.AUTOMATIC_SLOT)
		expect(automatic.get("zone_name") == zone_name, zone_id + " automatic slot displays the correct zone")
		expect(restored._load_checkpoint() and restored.snapshot().map == snapshot.map,
			zone_id + " reloads the automatic camp from disk")
		for slot in range(1, Slots.SLOT_COUNT + 1):
			var saved := _slots.save_slot(slot, snapshot, 123)
			var record := Slots.new(_directory).load_slot(slot)
			expect(saved and record.get("zone_id") == zone_id and record.get("zone_name") == zone_name,
				"%s slot %d uses the zone catalogue" % [zone_id, slot])
			expect(restored._restore_checkpoint(record.get("snapshot", {})) and restored.snapshot().positions == snapshot.positions
				and restored.snapshot().map == snapshot.map and restored.snapshot().party == snapshot.party,
				"%s slot %d restores party and positions from disk" % [zone_id, slot])
		var journal: Control = Journal.new()
		journal.state = snapshot
		root.add_child(journal)
		expect(journal.find_children("*", "Label", true, false).any(func(label: Label) -> bool:
			return label.text.contains(zone_name)), zone_id + " is named in the journal")
		journal.free()
		await _settle()
	_check_font(_gates._explore, "exploration")
	_tap(_pad(JOY_BUTTON_RIGHT_SHOULDER))
	expect(_has_focus(_gates._explore.actions_container()), "gamepad can focus alternate camp actions")
	_tap(_key(KEY_ESCAPE))
	if expect(_gates._pause_overlay != null and _gates._pause_overlay.visible, "keyboard opens pause"):
		_check_font(_gates._pause_overlay, "pause")
		await _shot("pause")
		await _pause_children()
		_tap(_pad(JOY_BUTTON_B))
		expect(not _gates._pause_overlay.visible, "gamepad closes pause")
	await _save_screen()
	for room_id: String in catalog.zones[state().zone].rooms:
		if room_id != state().map:
			session._place(room_id)
			break
	_gates._render(state())
	if DisplayServer.get_name() != "headless":
		expect(Loader.find(self).visible, "changing rooms within one zone displays loading")
	await _settle()
	var loader := Loader.find(self)
	var previous: int = state().revision
	loader.open()
	_tap(_key(KEY_T))
	expect(loader.visible and state().revision == previous, "loading cover blocks gameplay input")
	loader.close()
	await _settle()


func _pause_children() -> void:
	var pause: Control = _gates._pause_overlay
	for entry: Array in [[1, "inventaire"], [2, "cordee"], [3, "journal"], [6, "bestiaire"]]:
		await _click(pause.menu._buttons[entry[0]])
		if not expect(is_instance_valid(pause._child), "mouse opens " + entry[1]):
			continue
		_check_font(pause._child, entry[1])
		await _shot(entry[1])
		expect(_has_focus(pause._child), entry[1] + " gets focus")
		if entry[0] == 1:
			var inventory: Control = pause._child
			for button: Button in inventory.find_children("*", "Button", true, false):
				if button.tooltip_text in ["Passer à l’avant", "Passer à l’arrière"]:
					button.grab_focus()
					_tap(_pad(JOY_BUTTON_A))
					break
			expect(_has_focus(inventory), "inventory refresh retains usable focus after a gamepad action")
		if entry[0] == 6:
			root.size = Vector2i(800, 540)
			await _settle()
			var grid: GridContainer = pause._child.scroll.get_child(0)
			expect(grid.columns < 8 and grid.get_combined_minimum_size().x <= pause._child.scroll.size.x,
				"bestiary grid fits the narrow viewport")
			root.size = Vector2i(1280, 720)
		_tap(_pad(JOY_BUTTON_B))
		expect(pause._child == null and root.gui_get_focus_owner() == pause.menu, "gamepad returns from " + entry[1])


func _save_screen() -> void:
	var save: Control = Saves.new()
	save.slots = _slots
	save.mode = "save"
	save.at_camp = true
	save.state = state()
	save.play_time_sec = 456
	root.add_child(save)
	_check_font(save, "save slots")
	await _click(_button(save, "Sauvegarder"))
	expect(_slots.load_slot(1).get("play_time_sec") == 456, "mouse saves to the selected slot")
	save.free()
	var load_menu: Control = Saves.new()
	load_menu.slots = _slots
	var selected: Array[int] = []
	load_menu.slot_selected.connect(func(slot: int, _record: Dictionary) -> void: selected.append(slot))
	_gates.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(load_menu)
	await _settle()
	await _shot("chargement-emplacements")
	expect(root.gui_get_focus_owner() == _button(load_menu, "Charger"), "load starts on the first populated slot")
	_tap(_pad(JOY_BUTTON_A))
	expect(selected == [1], "gamepad selects a populated load slot")
	load_menu.free()
	_gates.process_mode = Node.PROCESS_MODE_INHERIT


func _story_and_shops() -> void:
	session._place("z0_outside", [11, 32])
	_gates._render(state())
	await _settle()
	expect(dispatch("interact", {"option": "z0_refugee"}), "refugee dialogue opens")
	await _settle()
	_check_font(_gates._battle, "dialogue")
	expect(_has_focus(_gates._battle._story_panel), "dialogue focuses an available action")
	await _shot("dialogue")
	_tap(_key(KEY_ENTER))
	_tap(_pad(JOY_BUTTON_A))
	session._to_map()
	session._stories.open_special("z0_lost_beauty")
	_gates._render(state())
	await _settle()
	expect(_has_focus(_gates._battle._story_panel), "special encounter focuses an available action")
	_check_font(_gates._battle, "special encounter")
	await _shot("rencontre")
	session._to_map()
	session._stories.open_vat(0, "call", "z0_vat")
	_gates._render(state())
	await _settle()
	expect(_has_focus(_gates._battle._story_panel), "vat focuses an available action")
	_check_font(_gates._battle, "vat")
	await _shot("cuve")
	var player: Control = _gates._cutscene_player
	expect(player.play_cutscene("vat_enter", {}, "", false), "vat cinematic opens")
	_check_font(player, "cinematic")
	await _shot("cinematique")
	_tap(_pad(JOY_BUTTON_A))
	expect(player.current_beat_index() == 1, "gamepad advances the cinematic")
	_tap(_pad(JOY_BUTTON_B))
	expect(not player.is_playing(), "gamepad skips the cinematic")
	session._to_map()
	var catalog := session.catalog()
	for merchant_id: String in catalog.merchants:
		var merchant: Dictionary = catalog.merchants[merchant_id]
		session._place(catalog.zones[merchant.zone].entry_room)
		if not expect(session._shop.open(merchant_id, 0), merchant_id + " opens"):
			continue
		_gates._render(state())
		await _settle()
		var shop: Control = _gates._shop_screen
		_check_font(shop, merchant_id)
		expect(_has_focus(shop), merchant_id + " focuses an enabled choice")
		var leave := _button(shop, "Partir")
		if not _capture.is_empty():
			await _shot(merchant_id, false)
		if leave != null:
			await _click(leave)
		expect(state().mode == "map", merchant_id + " can be left by mouse")


func _defeat_flow() -> void:
	var camp: String = session._checkpoint.map
	session._defeat(state().leader, "combat")
	_gates._render(state())
	await _settle()
	if expect(_gates._game_over != null and _gates._game_over.visible, "one death shows game over"):
		_check_font(_gates._game_over, "game over")
		await _shot("defaite")
		_tap(_key(KEY_ENTER))
		await _settle()
		expect(state().mode == "map" and state().map == camp and _gates._game_over == null,
			"keyboard retries from the last camp")
		session._defeat(state().leader, "combat")
		_gates._render(state())
		await _settle()
		_tap(_pad(JOY_BUTTON_DPAD_DOWN))
		_tap(_pad(JOY_BUTTON_A))
		await _settle()
		expect(current_scene.scene_file_path == "res://ui/title/title_screen.tscn", "gamepad returns from game over to title")


func _lobby() -> void:
	var lobby: Control = Lobby.instantiate()
	root.add_child(lobby)
	current_scene = lobby
	await _settle()
	_check_font(lobby, "lobby")
	expect(root.gui_get_focus_owner() == lobby._mode, "lobby starts with navigable mode selection")
	await _shot("salon")
	_tap(_pad(JOY_BUTTON_B))
	await _settle()
	expect(is_instance_valid(current_scene) and current_scene.scene_file_path == "res://ui/title/title_screen.tscn",
		"gamepad returns from lobby to title")


func _has_focus(scope: Control) -> bool:
	var owner := root.gui_get_focus_owner()
	return owner != null and scope.is_ancestor_of(owner)


func _check_font(scope: Control, screen: String) -> void:
	var mismatches: Array[String] = []
	for node: Control in scope.find_children("*", "Control", true, false):
		if not node.is_visible_in_tree() or not (node is Label or node is Button):
			continue
		if node.get_theme_font("font").resource_path != FontPath:
			mismatches.append(str(node.name))
	expect(mismatches.is_empty(), "%s uses JetBrains Mono (%s)" % [screen, ", ".join(mismatches)])


func _button(scope: Control, copy: String) -> Button:
	for node: Button in scope.find_children("*", "Button", true, false):
		if node.text == copy:
			return node
	return null


func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	return event


func _pad(index: JoyButton) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = index
	return event


func _tap(event: InputEvent) -> void:
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	var release := event.duplicate() as InputEvent
	release.pressed = false
	Input.parse_input_event(release)
	Input.flush_buffered_events()


func _click(button: Button) -> void:
	await process_frame
	var motion := InputEventMouseMotion.new()
	motion.position = button.get_global_rect().get_center()
	motion.global_position = motion.position
	root.push_input(motion, true)
	var event := InputEventMouseButton.new()
	event.position = motion.position
	event.global_position = event.position
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	root.push_input(event, true)
	var release := event.duplicate() as InputEventMouseButton
	release.pressed = false
	root.push_input(release, true)


func _settle() -> void:
	await process_frame
	await process_frame
	if DisplayServer.get_name() != "headless":
		while Loader.find(self).visible:
			await process_frame


func _shot(name: String, settle := true) -> void:
	if _capture.is_empty():
		return
	if settle:
		await create_timer(0.25).timeout
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	expect(image.save_png(_capture.path_join(name + ".png")) == OK, "capture " + name)
