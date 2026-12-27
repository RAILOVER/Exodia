extends SceneTree

const Session = preload("res://systems/session.gd")
const Characters = preload("res://systems/characters.gd")
const Dice = preload("res://systems/dice.gd")
const Gateway = preload("res://systems/gameplay_gateway.gd")
const Gates = preload("res://gameplay/gates.gd")
const TitleScreen = preload("res://ui/title/title_screen.gd")
const SaveSlots = preload("res://ui/menus/save_slots.gd")
const SettingsStore = preload("res://ui/menus/settings_store.gd")
const SaveLoadOverlay = preload("res://ui/menus/save_load_menu.gd")
const PauseOverlay = preload("res://ui/menus/pause_menu.gd")
const InventoryOverlay = preload("res://ui/menus/inventory_menu.gd")
const GameOverOverlay = preload("res://ui/menus/game_over_menu.gd")

var _failures := 0
var _checks := 0
var _events: Array[Dictionary] = []

class SaveMenu extends "res://gameplay/gates.gd":
	var test_save_path: String

	func _has_camp_save() -> bool:
		return FileAccess.file_exists(test_save_path)

class RetryTransport extends NetTransport:
	var command: Dictionary

	func send_to_peer(_peer_id: int, message: Dictionary) -> Error:
		command = message.get("command", {})
		return OK

func _initialize() -> void:
	_run.call_deferred()

func _expect(ok: bool, label: String) -> void:
	_checks += 1
	if ok: return
	_failures += 1
	printerr("FAIL: " + label)

func _run() -> void:
	_dice()
	_creation()
	_character_catalog()
	_disk_checkpoint()
	_legacy_lantern_checkpoint()
	_legacy_brazier_checkpoint()
	_offline_lobby_load()
	await _online_lobby_invitation()
	_dialogue_vat()
	_special()
	_combat()
	_carried_ally_after_fleeing()
	_long_rest_heals_a_carried_ally()
	_group_stealth_requires_two_standing_heroes()
	_winch_assist_requires_a_standing_ally()
	_implant_requires_explicit_choice()
	_stun_cancels_telegraph()
	_rear_rank_blocks_guillotine()
	_vat_attacks_spend_ammunition()
	_vat_shards_preserve_one_hp()
	_prepared_brazier_carries_into_battle()
	_network_gateway()
	_upper_city()
	_tollkeeper_interposition()
	_brawl_consumes_help()
	_dual_wielder_armor()
	_sentinel_interception_requires_a_hit()
	_host_leader_transfer()
	_retry_after_coop_leader_transfer()
	_title_demo_and_pause()
	_out_of_game_menus()
	_automatic_camp_save()
	_coop_pause_save()
	await _demo_reaches_guardroom()
	await _long_story_text_keeps_actions_on_screen()
	_graft_advice_follows_the_speaker()
	print("%d assertions, %d failures — gameplay, audio-safe lobby load, title, demo and pause" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)

func _title_demo_and_pause() -> void:
	var campaign_save_existed := FileAccess.file_exists(Session.SAVE_PATH)
	var campaign_save_mtime: int = FileAccess.get_modified_time(Session.SAVE_PATH) if campaign_save_existed else -1
	var demo_gates := Gates.new()
	demo_gates.demo = true
	demo_gates.seed_value = 39
	root.add_child(demo_gates)
	var state: Dictionary = demo_gates._session.snapshot()
	var full_party: bool = state.party.size() == 3 and state.leader == 0 and state.mode == "map"
	for hero: Dictionary in state.party:
		full_party = full_party and not hero.is_empty()
	_expect(full_party, "the demo starts on the map with three heroes and leader zero")
	var demo_save_disabled: bool = demo_gates._session._save_path == ""
	_expect(demo_save_disabled, "demo sessions disable the campaign save path")
	demo_gates._session._state.positions[int(state.leader)] = [3, 33]
	var camp_revision: int = int(state.revision)
	if demo_save_disabled:
		demo_gates._send("interact", int(state.leader), {"option": "z0_camp", "method": "rest"})
	state = demo_gates._session.snapshot()
	_expect(demo_save_disabled and int(state.revision) > camp_revision,
		"demo rest is issued through the real camp interaction")
	var campaign_save_unchanged: bool = FileAccess.file_exists(Session.SAVE_PATH) == campaign_save_existed
	if campaign_save_unchanged and campaign_save_existed:
		campaign_save_unchanged = FileAccess.get_modified_time(Session.SAVE_PATH) == campaign_save_mtime
	_expect(campaign_save_unchanged, "demo camp rest leaves the campaign save untouched")
	demo_gates._toggle_pause()
	_expect(demo_gates._pause_menu.is_entry_enabled(5), "live pause enables saving at a camp")
	demo_gates._session._state.party[1].humanism = 48
	demo_gates._pause_overlay.saved_to_slot.emit(1)
	demo_gates._pause_overlay.open_inventory()
	var french_torch_action: bool = demo_gates._pause_overlay._child.find_children("*", "Button", true, false).any(
		func(button: Button) -> bool: return button.text.is_empty() and button.tooltip_text == "Torche" and button.icon != null)
	demo_gates._pause_overlay._close_child()
	demo_gates._close_pause()
	_expect(french_torch_action, "exploration item actions use French display names")
	demo_gates._session._defeat(1, "combat")
	demo_gates._render(demo_gates._current_state())
	_expect(demo_gates._game_over != null and demo_gates._game_over.state.party[1].dead
		and demo_gates._game_over.menu.is_entry_enabled(0), "live defeat shows the fallen hero and camp retry")
	demo_gates._game_over.menu.activated.emit(0)
	_expect(demo_gates._game_over == null and demo_gates._current_state().mode == "map"
		and not demo_gates._current_state().party[1].dead
		and demo_gates._current_state().party[1].humanism == 48, "game over retry restores the last manually saved camp")
	var end_state: Dictionary = state.duplicate(true)
	end_state.map = "z0_guardroom"
	demo_gates._render(end_state)
	_expect(demo_gates._end_card_visible and demo_gates._end_card_overlay.visible
		and demo_gates._end_menu.get_entries().size() == 2,
		"the demo end card shows its two-entry menu after reaching the guardroom")
	demo_gates.free()

	var title := TitleScreen.new()
	root.add_child(title)
	var title_entries: Array[String] = title._menu.get_entries()
	_expect(title_entries == ["Continuer", "Jouer", "Charger", "Co-op", "Options", "Crédits", "Quitter"],
		"the title menu has seven entries in campaign order")
	_expect(title._menu._buttons.all(func(button: Button) -> bool: return button.icon != null),
		"every title menu entry has a baked icon")
	var down := InputEventAction.new()
	down.action = "ui_down"
	down.pressed = true
	title._menu._unhandled_key_input(down)
	_expect(title._menu.selected_index == 1, "ui_down selects the second title entry")
	title.free()

	var pause_gates := Gates.new()
	root.add_child(pause_gates)
	var focus_button: Button
	for child: Node in pause_gates._actions.get_children():
		if child is Button:
			focus_button = child as Button
			break
	if focus_button != null:
		focus_button.grab_focus()
	_expect(focus_button != null and root.gui_get_focus_owner() == focus_button,
		"a gates-tree button can receive GUI focus before pausing")
	var cancel := InputEventAction.new()
	cancel.action = "ui_cancel"
	cancel.pressed = true
	pause_gates._input(cancel)
	var opened := pause_gates._pause_overlay != null and pause_gates._pause_overlay.visible
	_expect(root.gui_get_focus_owner() == pause_gates._pause_menu, "opening pause moves focus to the pause menu")
	var menu_down := InputEventAction.new()
	menu_down.action = "ui_down"
	menu_down.pressed = true
	for _step in range(6):
		pause_gates._pause_menu._unhandled_key_input(menu_down)
	_expect(pause_gates._pause_menu.selected_index == 7, "pause menu selection skips saving away from a camp and reaches Quitter")
	root.push_input(cancel)
	_expect(opened and not pause_gates._pause_overlay.visible, "ui_cancel toggles the pause overlay")
	_expect(root.gui_get_focus_owner() == focus_button, "closing pause restores gameplay focus")
	var hidden_activations: Array[int] = []
	pause_gates._pause_menu.activated.connect(func(index: int) -> void: hidden_activations.append(index))
	var hidden_accept := InputEventAction.new()
	hidden_accept.action = "ui_accept"
	hidden_accept.pressed = true
	pause_gates._pause_menu._unhandled_key_input(hidden_accept)
	_expect(hidden_activations.is_empty(), "a hidden pause menu ignores ui_accept")
	pause_gates.free()

func _long_story_text_keeps_actions_on_screen() -> void:
	var previous_size: Vector2i = root.size
	root.size = Vector2i(1280, 720)
	var gates := Gates.new()
	gates.demo = true
	gates.seed_value = 39
	root.add_child(gates)
	gates.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var state: Dictionary = gates._session.snapshot()
	state.map = "z7_room"
	state.mode = "dialogue"
	state.context = {"id": "z7_scene_s8_key", "actor": 0, "node": "z7_key_glow",
		"gestures": {}, "used": {}, "options_used": {}}
	gates._render(state)
	await process_frame
	await process_frame
	var follow: Array = gates._battle._story_panel._choices.get_children().filter(
		func(node: Node) -> bool: return node is Button and (node as Button).text == "Suivre la main")
	_expect(follow.size() == 1 and root.get_visible_rect().encloses((follow[0] as Button).get_global_rect()),
		"a long story text wraps and leaves its choice on screen")
	gates.free()
	root.size = previous_size

func _graft_advice_follows_the_speaker() -> void:
	for grafted: int in [1, 0]:
		var gates := Gates.new()
		gates.demo = true
		gates.seed_value = 39
		root.add_child(gates)
		var session: Session = gates._session
		session._install_implant(grafted, session.catalog().characters.implants.armed_arm, "armed_arm")
		session._stories.open_special("z4_grafter_offer")
		session._state.context.actor = 0
		gates._render(session.snapshot())
		var label := "Accepter le bras armé (coût en Humanisme)"
		var choices: Control = gates._battle._story_panel._choices
		var accepts: int = int(_menu_button(choices, label) != null)
		var advice := 0
		for options: OptionButton in choices.find_children("*", "OptionButton", true, false):
			for index: int in range(1, options.item_count):
				if options.get_item_text(index) == label:
					if options.get_item_text(0) == "Conseiller un choix…":
						advice += 1
					else:
						accepts += 1
		_expect(accepts == 2, "only the two ungrafted heroes can accept the graft")
		_expect(advice == (2 if grafted == 1 else 0),
			"graft advice depends on the speaker's arm, not the adviser's (hero %d grafted)" % grafted)
		gates.free()

func _out_of_game_menus() -> void:
	var directory := "user://menu-test-%d" % Time.get_ticks_usec()
	_expect(DirAccess.make_dir_absolute(directory) == OK, "create isolated menu test directory")
	var slots := SaveSlots.new(directory)
	var title := TitleScreen.new()
	title._slots = slots
	title._settings = SettingsStore.new(directory.path_join("settings.cfg"))
	root.add_child(title)
	_expect(root.gui_get_focus_owner() == title._menu and not title._menu.is_entry_enabled(0),
		"title starts focused and disables Continue with no saves")
	title._menu.activated.emit(4)
	var options := title._overlay as Control
	_expect(options != null and root.gui_get_focus_owner() is HSlider, "options opens with a focused audio slider")
	options._flicker.toggled.emit(true)
	_expect(title._settings.get_value("reduced_flicker"), "options applies reduced flicker live to title settings")
	options._begin_capture("move_up")
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	root.push_input(escape)
	_expect(options._capture.is_empty() and title._overlay == options, "Escape cancels rebinding without closing options")
	root.push_input(escape)
	_expect(title._overlay == null and root.gui_get_focus_owner() == title._menu, "Escape closes options and returns title focus")
	title._settings.reset_defaults()
	title._settings.apply_all(self)

	var demo := Gates.new()
	demo.demo = true
	root.add_child(demo)
	var snapshot: Dictionary = demo._session.snapshot()
	demo.free()
	var save := SaveLoadOverlay.new()
	save.mode = "save"
	save.slots = slots
	save.state = snapshot
	save.play_time_sec = 65
	root.add_child(save)
	_expect(_menu_button(save, "Sauvegarder").disabled, "save screen disables saving away from a camp")
	save.at_camp = true
	save._refresh()
	_menu_button(save, "Sauvegarder").pressed.emit()
	var record := slots.load_slot(1)
	_expect(not record.is_empty() and record.play_time_sec == 65 and record.party[0].max_hp == snapshot.party[0].hp_max,
		"camp saving writes session snapshot, play time and actual hero max HP")
	_menu_button(save, "Supprimer…").pressed.emit()
	_expect(slots.has_any_save() and root.gui_get_focus_owner() == _menu_button(save, "Annuler"),
		"delete requests confirmation focused on Cancel")
	root.push_input(escape)
	_expect(save._pending_slot == 0 and slots.has_any_save(), "Escape preserves an occupied slot during deletion")
	save.free()

	var pause := PauseOverlay.new()
	pause.state = snapshot
	root.add_child(pause)
	_expect(root.gui_get_focus_owner() == pause.menu and not pause.menu.is_entry_enabled(5),
		"pause starts focused and disables saving away from camp")
	pause.at_camp = true
	_expect(pause.menu.is_entry_enabled(5), "pause enables saving at camp")
	for index in [1, 2, 3]:
		pause.menu.activated.emit(index)
		_expect(pause._child != null and root.gui_get_focus_owner() is Button,
			"pause page %d opens and grabs focus" % index)
		root.push_input(escape)
		_expect(pause._child == null and root.gui_get_focus_owner() == pause.menu,
			"Escape returns page %d to pause focus" % index)
	pause.free()

	var defeat := GameOverOverlay.new()
	defeat.state = snapshot
	defeat.dead_hero_index = 1
	defeat.cause_of_death = "Englouti par la cuve"
	root.add_child(defeat)
	_expect(not defeat.menu.is_entry_enabled(0) and root.gui_get_focus_owner() == defeat.menu,
		"game over without checkpoint focuses the menu and disables retry")
	defeat.free()
	for cause: String in ["z8_sump_death", "z9_confession_death", "z10_sluice_death",
		"z11_jester_box_death", "z11_candle_death"]:
		_expect(GameOverOverlay._cause_label(cause) == "Victime d’un piège", "optional-zone trap label: " + cause)
	var items := InventoryOverlay._normalize({"z9_key_mold": 1, "insignia": 1, "prayer_book": 1,
		"lockpicks": 1, "notebook": 1, "signet": 1, "snare": 1, "hood": 1, "flute": 1, "unknown": 1})
	_expect(items.z9_key_mold.name == Gates.ITEM_NAMES.z9_key_mold and items.z9_key_mold.category == "Objet de quête",
		"the key mold is named and listed with quest items")
	for id: String in ["insignia", "prayer_book", "lockpicks", "notebook", "signet", "snare", "hood", "flute"]:
		_expect(items[id].name != "Objet non identifié", "background item is named: " + id)
	_expect(items.unknown.name == "Objet non identifié", "unknown item keeps the fallback label")

	title._menu.activated.emit(2)
	var load_overlay := title._overlay as Control
	_expect(_menu_button(load_overlay, "Charger").disabled == false, "load screen enables occupied slot")
	_menu_button(load_overlay, "Charger").pressed.emit()
	var loaded := current_scene as Gates
	_expect(loaded != null and loaded.initial_checkpoint_loaded and loaded.save_slot_index == 1
		and loaded.saved_play_time_sec == 65 and loaded._session.snapshot().map == snapshot.map,
		"selecting a slot launches Gates with the validated session checkpoint")
	if loaded != null:
		current_scene = null
		loaded.free()
	if is_instance_valid(title):
		title.free()
	slots.delete_slot(1)
	DirAccess.remove_absolute(directory.path_join("settings.cfg"))
	DirAccess.remove_absolute(directory)


func _automatic_camp_save() -> void:
	var directory := "user://camp-menu-test-%d" % Time.get_ticks_usec()
	_expect(DirAccess.make_dir_absolute(directory) == OK, "create isolated camp save directory")
	var slots := SaveSlots.new(directory)
	var session: Session = _new(4)
	_expect(slots.save_slot(1, session.snapshot()), "write an older manual save")
	session._save_path = directory.path_join(SaveSlots.LEGACY_FILENAME)
	session._state.positions[0] = [3, 33]
	session._state.flags.test_auto_save = true
	_expect(_send(session, "interact", 0, {"option": "z0_camp"}), "write newer automatic camp save")
	var latest := slots.load_slot(slots.latest_slot_index())
	_expect(latest.get("snapshot", {}).get("flags", {}).has("test_auto_save"),
		"Continue selects the newer automatic camp save even with an occupied manual slot")
	var found_camp := slots.list_slots().any(func(record: Dictionary) -> bool:
		return not record.empty and record.snapshot.flags.has("test_auto_save"))
	_expect(found_camp, "Load lists the automatic camp save alongside the manual save")
	_expect(not slots.load_slot(1).snapshot.flags.has("test_auto_save"), "automatic saving preserves the manual slot")
	DirAccess.remove_absolute(session._save_path)
	slots.delete_slot(1)
	DirAccess.remove_absolute(directory)

func _coop_pause_save() -> void:
	var session: Session = _new(4)
	session._state.positions[0] = [3, 33]
	var coop := CoopSession.new()
	coop.transport = NetTransport.new()
	coop.transport.mode = NetTransport.MODE_ENET
	coop.transport._is_host = true
	coop._gameplay = session
	coop.state = session.snapshot()
	var gates := Gates.new()
	gates.bind_coop(coop)
	root.add_child(gates)
	gates._toggle_pause()
	var pause: Control = gates._pause_overlay
	_expect(pause.at_camp and not pause.menu.is_entry_enabled(5), "network co-op cannot save to local slots at a camp")
	pause.menu.activated.emit(5)
	_expect(pause._child == null, "network co-op cannot open the local save screen")
	gates.free()
	coop.free()

func _menu_button(parent: Node, copy: String) -> Button:
	for button: Button in parent.find_children("*", "Button", true, false):
		if button.text == copy:
			return button
	return null


func _demo_reaches_guardroom() -> void:
	var gates := Gates.new()
	gates.demo = true
	gates.seed_value = 2
	root.add_child(gates)
	await process_frame

	var session: Session = gates._session
	var state: Dictionary = session.snapshot()
	var north_steps := 0
	while state.mode == "map" and int(state.positions[state.leader][1]) > 12 and north_steps < 40:
		if not _send_gates_command(gates, "move", int(state.leader), {"option": "north"}):
			break
		state = session.snapshot()
		north_steps += 1
	_expect(state.mode == "combat" and state.context.get("id", "") == "z0_sentinel",
		"the demo's real northward path reaches the sentinel")

	var combat_actions := 0
	for _turn in range(120):
		state = session.snapshot()
		if state.mode != "combat":
			break
		var actor: int = int(state.context.order[state.context.index])
		var hero: Dictionary = state.party[actor]
		var battle: Variant = gates._battle
		battle.show_snapshot(state, gates._data)
		var before: int = int(state.revision)
		var acted: bool
		if hero.rank == "back":
			acted = _click_battle_command(battle, "Garde") and (
				_click_battle_target(battle, "Changer de rang") or _click_battle_target(battle, "Se protéger"))
		else:
			acted = _click_battle_command(battle, "Attaquer") and _click_battle_zone(battle, "torso")
		if not acted:
			_expect(false, "the sentinel battle exposes a real attack or rank-change command")
			break
		combat_actions += 1
		if int(session.snapshot().revision) <= before:
			_expect(false, "a sentinel combat command advances the session revision")
			break

	state = session.snapshot()
	_expect(state.mode == "map" and state.flags.get("z0_sentinel_done", false),
		"real combat commands defeat the sentinel and return to the map")
	if state.mode != "map":
		gates.free()
		return

	var west_steps := 0
	while int(state.positions[state.leader][0]) > 5 and west_steps < 20:
		if not _send_gates_command(gates, "move", int(state.leader), {"option": "west"}):
			break
		state = session.snapshot()
		west_steps += 1
	var postern_steps := 0
	while int(state.positions[state.leader][1]) > 2 and postern_steps < 20:
		if not _send_gates_command(gates, "move", int(state.leader), {"option": "north"}):
			break
		state = session.snapshot()
		postern_steps += 1

	var postern_attempts := 0
	while state.map != "z0_guardroom" and postern_attempts < 12:
		if not _send_gates_command(gates, "interact", int(state.leader), {"option": "z0_postern"}):
			break
		state = session.snapshot()
		postern_attempts += 1
	_expect(state.map == "z0_guardroom" and gates._end_card_visible
		and gates._end_menu.get_entries().size() == 2,
		"walking to and interacting with the postern opens the demo end card")
	print("demo E2E: seed=39, north=%d, sentinel combat commands=%d, west=%d/north=%d, postern interactions=%d"
		% [north_steps, combat_actions, west_steps, postern_steps, postern_attempts])
	gates.free()

func _send_gates_command(gates: Variant, kind: String, actor: int, fields: Dictionary) -> bool:
	var before: int = int(gates._session.snapshot().revision)
	gates._send(kind, actor, fields)
	return int(gates._session.snapshot().revision) > before

func _click_battle_command(battle: Variant, label: String) -> bool:
	for row: Dictionary in battle._cmd_rows:
		if row.entry.label == label:
			row.button.pressed.emit()
			return true
	return false

func _click_battle_target(battle: Variant, label: String) -> bool:
	for row: Dictionary in battle._target_rows:
		if row.entry.get("label", "") == label:
			row.button.pressed.emit()
			return true
	return false

func _click_battle_zone(battle: Variant, zone: String) -> bool:
	for row: Dictionary in battle._target_rows:
		if row.entry.get("zone", "") == zone:
			row.button.pressed.emit()
			return true
	return false

func _send(session: Session, type: String, actor: int = 0, fields: Dictionary = {}) -> bool:
	var command: Dictionary = fields.duplicate(true)
	command.merge({"type": type, "actor": actor, "revision": session.snapshot().revision})
	return session.dispatch(JSON.parse_string(JSON.stringify(command)))

func _new(seed_value: int, presets: Array[int] = [0, 1, 2]) -> Session:
	var session := Session.new(true, seed_value)
	session._save_path = ""
	session.event_emitted.connect(func(event: Dictionary) -> void: _events.append(event))
	var catalog: Dictionary = session.catalog()
	for slot in range(3):
		var sheet: Dictionary = catalog.characters.presets[presets[slot]].duplicate(true)
		sheet.bond = (slot + 1) % 3
		if not _send(session, "create", slot, {"sheet": sheet}):
			_expect(false, "start: preset %d" % slot)
	if not _send(session, "start"):
		_expect(false, "start: assembled party")
	ZoneTestBase.soften(session)
	return session

func _disk_checkpoint() -> void:
	var path := "user://test-camp-%d.json" % OS.get_process_id()
	var host: Session = _new(4)
	host._save_path = path
	host._state.positions[0] = [3, 33]
	host._state.flags.test_checkpoint = true
	var replica := Session.new(false)
	replica._save_path = path
	_expect(replica.apply_snapshot(host.snapshot())
		and not _send(replica, "interact", 0, {"option": "z0_camp"})
		and not FileAccess.file_exists(path), "a replica cannot write a camp save")
	var gateway := Gateway.new(host)
	_expect(gateway.apply_command(0, {"type": "interact", "option": "z0_camp", "revision": host.snapshot().revision}).accepted
		and FileAccess.file_exists(path), "an authenticated camp action writes only on its host")
	var payload: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	_expect(payload.version == 1 and payload.checkpoint.flags.test_checkpoint, "camp save is versioned JSON")
	var fresh := Session.new(true, 4)
	fresh._save_path = path
	_expect(not Gateway.new(fresh).apply_command(0, {"type": "load", "revision": 0}).accepted,
		"a remote seat cannot load the host's local file")
	_expect(_send(fresh, "load") and fresh.snapshot().positions[0] == [3, 33]
		and fresh.snapshot().party == host.snapshot().party and fresh.snapshot().revision == 1,
		"the menu loads the camp into a fresh authority and uses its revision")
	payload.version += 1
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(payload))
	file.close()
	var unknown := Session.new(true)
	unknown._save_path = path
	_expect(not _send(unknown, "load") and unknown.snapshot().mode == "creation",
		"unknown versions leave the menu session untouched")
	DirAccess.remove_absolute(path)

func _load_v1_fixture(checkpoint: Dictionary) -> Dictionary:
	var path := "user://test-legacy-camp-%d.json" % OS.get_process_id()
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_expect(false, "write legacy camp fixture")
		return {}
	file.store_string(JSON.stringify({"version": 1, "checkpoint": checkpoint}))
	file.close()
	var session := Session.new(true, 4)
	session._save_path = path
	var loaded := _send(session, "load")
	DirAccess.remove_absolute(path)
	_expect(loaded, "load v1 camp fixture")
	return session.snapshot() if loaded else {}

func _legacy_lantern_checkpoint() -> void:
	var legacy: Dictionary = _new(4).snapshot()
	var modern_without_lantern: Dictionary = legacy.duplicate(true)
	for key: String in ["clock", "mist", "dark_ticks", "room_lights", "ground_lanterns", "next_lantern"]:
		legacy.erase(key)
	for hero: Dictionary in legacy.party:
		hero.erase("lantern_ticks")
		hero.erase("torch_lit")
		hero.items.erase("lantern")
		hero.items.erase("oil")
	var loaded := _load_v1_fixture(legacy)
	_expect(not loaded.is_empty() and loaded.party[0].items.get("lantern", 0) == 1
		and loaded.party[0].items.get("oil", 0) == 1, "a legacy party receives the starter lantern and oil")
	legacy.party[1].items.lantern = 1
	loaded = _load_v1_fixture(legacy)
	_expect(not loaded.is_empty() and not loaded.party[0].items.has("lantern")
		and not loaded.party[0].items.has("oil") and loaded.party[1].items.lantern == 1,
		"migration does not grant supplies if a follower already has a lantern")
	modern_without_lantern.party[0].items.erase("lantern")
	loaded = _load_v1_fixture(modern_without_lantern)
	_expect(not loaded.is_empty() and not loaded.party[0].items.has("lantern"),
		"a lighting-aware save does not replenish missing equipment")

func _legacy_brazier_checkpoint() -> void:
	var checkpoint: Dictionary = _new(4).snapshot()
	checkpoint.positions = [[17, 10], [17, 11], [17, 12]]
	checkpoint.map = "outside"
	checkpoint.erase("room_lights")
	var loaded := _load_v1_fixture(checkpoint)
	_expect(not loaded.is_empty() and not loaded.room_lights.has("z0_gate_brazier")
		and loaded.mist.dark, "a legacy save without preparation leaves the brazier unlit")
	checkpoint.flags.braziers = true
	loaded = _load_v1_fixture(checkpoint)
	_expect(not loaded.is_empty() and loaded.flags.has("z0_braziers") and loaded.room_lights.get("z0_gate_brazier", false)
		and not loaded.mist.dark, "loading a prepared legacy brazier restores its combat flag and its world light")
	checkpoint.room_lights = {"z0_gate_brazier": false}
	loaded = _load_v1_fixture(checkpoint)
	_expect(not loaded.is_empty() and not loaded.room_lights.get("z0_gate_brazier", true)
		and loaded.mist.dark, "an explicit fixed-light state is preserved")

func _offline_lobby_load() -> void:
	var coop := CoopSession.new()
	root.add_child(coop)
	_expect(coop.create_lobby(NetTransport.MODE_SOLO, "Test", {"seed": 4}) == OK
		and coop.set_ready(true) == OK and coop.start_game() == OK, "start the offline lobby")
	var path := "user://test-offline-camp-%d.json" % OS.get_process_id()
	var checkpoint: Session = _new(4)
	checkpoint._save_path = path
	checkpoint._state.positions[0] = [3, 33]
	_expect(_send(checkpoint, "interact", 0, {"option": "z0_camp"}) and FileAccess.file_exists(path),
		"write the offline camp fixture")
	coop._gameplay._save_path = path
	var menu := SaveMenu.new()
	menu.test_save_path = path
	menu.bind_coop(coop)
	root.add_child(menu)
	var load_button: Button
	for child: Node in menu._actions.get_children():
		if child is Button and child.text == "Charger" and child.tooltip_text == "Charger le dernier feu":
			load_button = child
			break
	_expect(load_button != null, "the offline lobby's creation menu offers to load its camp save")
	if load_button != null:
		load_button.pressed.emit()
		_expect(coop.state.mode == "map" and coop.state.positions[0] == [3, 33]
			and menu._state.revision == coop.state.revision, "pressing Load restores the offline lobby's authoritative state")
	menu.free()
	coop.free()
	DirAccess.remove_absolute(path)

func _online_lobby_invitation() -> void:
	var guest = preload("res://ui/lobby/lobby_screen.tscn").instantiate()
	root.add_child(guest)
	guest._mode.select(1)
	guest._on_mode_changed(1)
	_expect(guest._join_row.visible and guest._address.placeholder_text == "CODE@hôte:port"
		and not guest._share_row.visible and not guest._party.visible, "the guest sees one empty invitation field")
	guest._join.pressed.emit()
	_expect(guest._status.visible and guest._session.transport == null, "an empty invitation is rejected")
	guest._address.text = "ABCDEF"
	guest._join.pressed.emit()
	_expect(guest._status.visible and guest._session.transport == null, "an invitation without an address is rejected")

	var socket := PacketPeerUDP.new()
	var bound := socket.bind(0, "127.0.0.1") == OK
	var port := socket.get_local_port()
	socket.close()
	var host := CoopSession.new()
	root.add_child(host)
	var hosted := bound and host.create_lobby(NetTransport.MODE_ENET, "Hôte",
		{"public_host": "127.0.0.1", "port": port}) == OK
	_expect(hosted, "a local host serves the online lobby")
	if hosted:
		guest._address.text = host.transport.get_join_address()
		guest._join.pressed.emit()
		var deadline := Time.get_ticks_msec() + 3000
		while guest._session.local_slot < 0 and Time.get_ticks_msec() < deadline:
			await process_frame
		_expect(guest._session.local_slot == 1 and guest._party.visible and not guest._join_row.visible
			and not guest._invite.visible, "the full invitation joins the ENet lobby without a duplicate Invite button")
	guest.free()
	host.free()

func _walk(session: Session, direction: String, count: int) -> void:
	for step in range(count):
		if not _send(session, "move", 0, {"option": direction}):
			_expect(false, "walk %s at %s" % [direction, str(session.snapshot())])
			return

func _dice() -> void:
	var a := Dice.new(313)
	var b := Dice.new(313)
	var saw_one := false
	var saw_twenty := false
	var rerolled := false
	for index in range(120):
		var edge: int = index % 3 - 1
		var roll: Dictionary = a.check(14, {"skill": 3}, edge)
		_expect(roll == b.check(14, {"skill": 3}, edge), "identical seeded rolls")
		_expect(roll.faces.size() == (1 if edge == 0 else 2) and roll.total == roll.natural + 3, "visible faces and bonus")
		_expect(roll.success == (roll.natural == 20 or (roll.natural != 1 and roll.total >= 14)), "check outcome")
		if edge != 0:
			_expect(roll.natural == (roll.faces.max() if edge == 1 else roll.faces.min()), "edge selects face")
		saw_one = saw_one or roll.natural == 1
		saw_twenty = saw_twenty or roll.natural == 20
	_expect(saw_one and saw_twenty, "natural extremes")
	var lucky := Dice.new(42)
	for index in range(100):
		var roll: Dictionary = lucky.check(15, {}, 0, true)
		rerolled = rerolled or not roll.rerolls.is_empty()
	_expect(rerolled, "smallfolk rerolls a natural 1")

func _creation() -> void:
	var session := Session.new(true, 47)
	var data: Dictionary = session.catalog().characters
	for draft: Dictionary in data.presets:
		_expect(not Characters.build(draft, 0, data).is_empty(), "valid preset " + draft.name)
	var draft: Dictionary = data.presets[0].duplicate(true)
	var hero: Dictionary = Characters.build(draft, 0, data)
	if hero.is_empty(): return
	_expect(hero.abilities.str == 17 and hero.hp_max == 14 and hero.humanism == 100, "derived statistics")
	draft.abilities.wis = 15
	_expect(Characters.build(draft, 0, data).is_empty(), "reject overspent statistics")
	_expect(not _send(session, "start"), "cannot begin with missing heroes")
	_expect(not session.dispatch({"type":"create", "actor":1, "revision":0, "sheet":data.presets[0]}, 0), "slot authorization")
	var remote := Session.new(false)
	var source: Session = _new(20)
	if source.snapshot().mode != "map": return
	_expect(remote.apply_snapshot(JSON.parse_string(JSON.stringify(source.snapshot()))), "replica accepts revision")
	_expect(not remote.apply_snapshot(source.snapshot()), "replica rejects stale revision")
	_expect(not _send(remote, "move", 0, {"option":"north"}), "replica cannot roll or mutate")
	_expect(not source.dispatch({"actor":0, "type":"move", "option":"north", "revision":0}), "host rejects stale command")
	_expect(not _send(source, "move", 1, {"option":"north"}), "follower cannot move the group")
	_walk(source, "north", 1)
	_expect(source.snapshot().positions == [[10,36],[10,37],[10,38]], "followers keep the trail")

func _character_catalog() -> void:
	var session := Session.new(true, 4)
	var data: Dictionary = session.catalog().characters
	var classes := {"sworn_blade": 10, "berserker": 12, "shade": 8, "huntsman": 10,
		"confessor": 8, "occultist": 6, "mechanist": 8, "surgeon": 8}
	var feats := ["tough", "alert", "great_weapon_master", "sharpshooter", "brawler", "mobile", "sentinel",
		"dual_wielder", "iron_will", "flesh_first", "chrome_tolerance", "iron_stomach", "field_medic", "hardy",
		"keen_eye", "lucky", "silver_tongue", "ancient_reader"]
	_expect(data.classes.size() == classes.size() and data.feats.size() == feats.size(), "complete character catalog")
	for id: String in classes:
		var draft: Dictionary = data.presets[0].duplicate(true)
		var job: Dictionary = data.classes[id]
		draft.class_id = id
		var known: Array = data.backgrounds[draft.background].skills + job.get("fixed", [])
		draft.skills = []
		for skill: String in job.skills:
			if skill not in known and draft.skills.size() < int(job.choices): draft.skills.append(skill)
		draft.skills.append("nature" if data.skills.has("nature") else "seduction" if "seduction" not in draft.skills else "technology")
		for feat: String in feats:
			draft.feat = feat
			var hero: Dictionary = Characters.build(draft, 0, data)
			_expect(not hero.is_empty() and hero.feat == feat and hero.hp_max == classes[id] + 2 + (2 if feat == "tough" else 0)
				and hero.saves == job.saves and hero.weapon == job.kits[0].weapon, "valid %s / %s" % [id, feat])

func _dialogue_vat() -> void:
	var session: Session = _new(374)
	if session.snapshot().mode != "map": return
	_walk(session, "north", 5)
	_expect(_send(session, "interact", 0, {"option":"z0_refugee"}), "open refugee")
	var state: Dictionary = session.snapshot()
	_expect(state.mode == "dialogue" and int(state.context.get("actor", -1)) == 2, "NPC prefers the Confessor")
	if state.mode != "dialogue": return
	_expect(not _send(session, "choose", 0, {"option":"ask"}), "only the addressed hero may respond")
	_expect(_send(session, "gesture", 1, {"option":"advice", "choice":"ask"}), "witness marks an option")
	_expect(_send(session, "choose", 2, {"option":"ask"}), "speaker opens node two")
	_expect(_send(session, "choose", 2, {"option":"ration"}), "humane answer")
	_expect(session.snapshot().party[2].items.get("postern_key", 0) == 1, "refugee hands over key")
	_walk(session, "north", 17)
	_walk(session, "west", 6)
	_walk(session, "north", 13)
	_expect(_send(session, "interact", 0, {"option":"z0_postern"}), "key opens postern")
	state = session.snapshot()
	if state.mode != "vat":
		_expect(false, "vat calls the party on map transfer")
		return
	var target: int = state.context.actor
	_expect(_send(session, "vat", target, {"option":"resist"}), "roll against call")
	for index in range(2):
		if session.snapshot().mode != "vat" or session.snapshot().context.phase != "charmed": break
		_send(session, "vat", target, {"option":"resist"})
		for slot in range(3):
			if slot != target and session.snapshot().mode == "vat":
				_send(session, "vat", slot, {"option":"wait"})
	if session.snapshot().mode == "map":
		_walk(session, "north", 5)
		_expect(_send(session, "interact", 0, {"option":"z0_vat"}), "voluntary touch")
	state = session.snapshot()
	if state.mode != "vat" or state.context.phase != "inside":
		_expect(false, "inside the vat")
		return
	var inside: int = state.context.actor
	var before: Dictionary = state.party[inside]
	_expect(not session.view_for(inside).context.has("sleep") and session.view_for((inside + 1) % 3).context.has("sleep"),
		"only witnesses see the sleep track")
	for round_index in range(5):
		_expect(_send(session, "vat", inside, {"option":"stay"}), "vision action")
		for slot in range(3):
			if slot != inside: _expect(_send(session, "vat", slot, {"option":"wait"}), "outside action")
	state = session.snapshot()
	_expect(state.mode == "map" and state.party[inside].hp == 1 and state.party[inside].humanism == int(before.humanism) - 15,
		"vat drains but never kills")
	_expect(_send(session, "summary"), "slice summary after vat")

func _special() -> void:
	var defeated := false
	for seed_value in range(1, 32):
		var session: Session = _new(seed_value)
		if session.snapshot().mode != "map": return
		_walk(session, "north", 4)
		_walk(session, "west", 6)
		_expect(_send(session, "interact", 0, {"option":"z0_camp"}), "camp checkpoint")
		var checkpoint: Dictionary = session.snapshot()
		_walk(session, "east", 16)
		_walk(session, "north", 4)
		var state: Dictionary = session.snapshot()
		if state.mode != "special":
			_expect(false, "contact opens special")
			return
		_expect(not _send(session, "choose", 1, {"option":"charm"}), "charm requires engagement")
		_send(session, "choose", 1, {"option":"approach"})
		state = session.snapshot()
		if state.context.engaged != 1: continue
		_expect(state.context.tracks.desire == 1 and state.context.clues.has("shadow"), "first success gives warning, not defeat")
		_expect(not session.view_for(1).context.clues.has("shadow") and session.view_for(2).context.clues.has("shadow"),
			"the shadow warning belongs to witnesses")
		_expect(not _send(session, "choose", 2, {"option":"charm"}), "second roll must come from the same hero")
		_send(session, "choose", 1, {"option":"charm"})
		state = session.snapshot()
		if state.mode != "defeat": continue
		defeated = true
		_expect(state.context.actor == 1 and state.party[1].dead and not state.party[0].dead and not state.party[2].dead,
			"one death loses the whole party")
		_expect(_events.any(func(event: Dictionary) -> bool: return event.type == "cutscene"), "trap announces cutscene")
		_expect(not _send(session, "move", 0, {"option":"west"}), "no continuation with two survivors")
		_expect(_send(session, "restore"), "restore from camp")
		state = session.snapshot()
		_expect(state.mode == "map" and state.positions == checkpoint.positions and state.party == checkpoint.party and state.flags == checkpoint.flags,
			"rollback restores party, tiles, flags; revision stays monotonic")
		break
	_expect(defeated, "two successful Seduction rolls cause defeat")
	var spare: Session = _new(4)
	if spare.snapshot().mode != "map": return
	_walk(spare, "east", 10)
	_walk(spare, "north", 8)
	if spare.snapshot().mode != "special":
		_expect(false, "spare path reaches encounter")
		return
	_expect(_send(spare, "choose", 0, {"option":"offer"}) and _send(spare, "choose", 2, {"option":"offer"}),
		"offer two rations")
	_expect(spare.snapshot().mode == "map" and spare.snapshot().flags.get("z0_lost_beauty_done", false), "Pity ends encounter without combat")
	var fight: Session = _new(4)
	_walk(fight, "east", 10)
	_walk(fight, "north", 8)
	_expect(_send(fight, "choose", 0, {"option":"fight"}), "the human form can be attacked")
	var combat := fight.snapshot()
	_expect(combat.mode == "combat" and combat.context.id == "z0_mantis_bride" and combat.context.foe.hp == 38,
		"the true form starts combat with 38 HP")

func _combat() -> void:
	var session: Session = _new(39)
	if session.snapshot().mode != "map": return
	_expect(_send(session, "light", 0, {"option": "light_lantern"}), "equip light for targeted combat")
	_walk(session, "north", 25)
	var state: Dictionary = session.snapshot()
	if state.mode != "combat":
		_expect(false, "contact opens separated combat")
		return
	_expect(state.context.foe.rank == "front" and state.context.foe.zones.size() == 5, "enemy ranks and five body zones")
	_events.clear()
	for step in range(30):
		state = session.snapshot()
		if state.mode != "combat": break
		var actor: int = state.context.order[state.context.index]
		var hero: Dictionary = state.party[actor]
		if state.context.foe.zones.right_arm > 0:
			if hero.rank == "back": _send(session, "combat", actor, {"option":"swap"})
			if _send(session, "combat", actor, {"option":"attack", "target":"right_arm"}): continue
		if _send(session, "combat", actor, {"option":"ignite"}): continue
		if _send(session, "combat", actor, {"option":"oil"}): continue
		if _send(session, "combat", actor, {"option":"attack", "target":"torso"}): continue
		_send(session, "combat", actor, {"option":"guard"})
	_expect(_events.any(func(event: Dictionary) -> bool: return event.type == "damage_roll"), "combat emits damage dice")
	_expect(_events.any(func(event: Dictionary) -> bool: return event.type == "zone_broken"), "targeted hits destroy a zone")
	_expect(session.snapshot().mode == "map" and session.snapshot().flags.get("z0_sentinel_done", false), "sentinel can be defeated")

	var mortality: Session = _new(11)
	if mortality.snapshot().mode != "map": return
	_walk(mortality, "north", 25)
	for step in range(150):
		state = mortality.snapshot()
		if state.mode != "combat": break
		var actor: int = state.context.order[state.context.index]
		_send(mortality, "combat", actor, {"option":"guard"})
	_expect(mortality.snapshot().mode == "defeat", "combat also uses shared defeat")
	_expect(_events.any(func(event: Dictionary) -> bool: return event.type == "roll" and event.label == "death"), "death saving throws visible")

func _flee_with_downed_leader() -> Session:
	var session: Session = _new(4)
	session._combat.open("z0_sentinel", "esplanade")
	session._state.party[0].hp = 0
	session._state.party[0].death_successes = 2
	session._state.party[0].death_failures = 2
	var context: Dictionary = session._state.context
	context.index = context.order.find(1)
	for seed_value in range(100):
		if Dice.new(seed_value).die(20) == 20:
			session._dice = Dice.new(seed_value)
			break
	_expect(_send(session, "combat", 1, {"option": "flee"}), "a standing ally attempts to flee")
	return session

func _carried_ally_after_fleeing() -> void:
	var session: Session = _flee_with_downed_leader()
	var state: Dictionary = session.snapshot()
	var hero: Dictionary = state.party[0]
	_expect(state.mode == "map" and hero.hp == 0 and hero.carried and state.leader == 1,
		"successful escape stabilizes the downed leader and puts a standing ally in front")
	_expect(hero.death_successes == 0 and hero.death_failures == 0, "stabilization clears the death counters")
	_expect(not _send(session, "move", 0, {"option": "north"})
		and not _send(session, "rank", 0, {"option": "back"})
		and not _send(session, "use", 0, {"option": "ration"})
		and session.snapshot() == state, "a carried ally cannot act or move independently")
	_events.clear()
	_expect(_send(session, "move", 1, {"option": "north"}), "the new leader can still move the party")
	state = session.snapshot()
	_expect(state.positions[0] == [10, 37] and state.party[0].carried and state.party[0].hp == 0
		and not _events.any(func(event: Dictionary) -> bool: return event.type == "roll" and event.label == "death"),
		"the ally moves with the party and does not roll death saves on the map")
	session._state.positions[1] = [3, 33]
	_expect(_send(session, "interact", 1, {"option": "z0_camp"}), "the standing leader can use the campfire")
	_expect(session.snapshot().party[0].hp == 1 and not session.snapshot().party[0].carried
		and session._checkpoint.party[0].hp == 1, "the campfire restores the ally to 1 HP before saving")

	for damaged: bool in [false, true]:
		session = _flee_with_downed_leader()
		if damaged:
			_events.clear()
			session._state.steps = 24
			session._state.party[0].satiety = 0
			_expect(_send(session, "move", 1, {"option": "north"}), "starvation damages the carried ally on a map tick")
			hero = session.snapshot().party[0]
			_expect(not hero.carried and hero.hp == 0 and hero.death_failures == 1 and session.snapshot().mode == "map"
				and not _events.any(func(event: Dictionary) -> bool: return event.type == "roll" and event.label == "death"),
				"damage puts the ally back into the dying state without rolling on the map")
		_events.clear()
		session._state.positions[1] = [10, 11]
		_expect(_send(session, "interact", 1, {"option": "z0_sentinel"}), "re-enter combat after fleeing")
		_expect(not session.snapshot().party[0].carried, "the ally is no longer carried in combat")
		for turn in range(3):
			state = session.snapshot()
			if state.mode != "combat" or state.context.round != 1: break
			var actor: int = state.context.order[state.context.index]
			_send(session, "combat", actor, {"option": "guard"})
		_expect(_events.any(func(event: Dictionary) -> bool:
			return event.type == "roll" and event.label == "death" and event.actor == 0),
			"the downed ally rolls a death save on their first combat turn")

	session = _flee_with_downed_leader()
	session._combat.open("z0_sentinel", "esplanade")
	session._state.party[0].hp = 0
	session._combat._damage(int(session.snapshot().context.foe.hp), "torso")
	state = session.snapshot()
	_expect(state.mode == "map" and state.party[0].hp == 1 and not state.party[0].carried,
		"a victory brings the downed ally back to 1 HP")

	session = _flee_with_downed_leader()
	_expect(session._choose(["highest:wis"]) != 0, "automatic encounters cannot target an unconscious ally for a choice")
	session._stories.open_vat(1, "inside", "z0_vat")
	_expect(_send(session, "vat", 1, {"option": "stay"})
		and _send(session, "vat", 2, {"option": "wait"})
		and session.snapshot().context.round == 2, "the vat proceeds without a turn from the carried ally")

func _long_rest_heals_a_carried_ally() -> void:
	for fed: bool in [true, false]:
		var session: Session = _flee_with_downed_leader()
		session._state.positions[1] = [3, 33]
		var hero: Dictionary = session._state.party[0]
		hero.items.ration = int(fed)
		_expect(_send(session, "interact", 1, {"option": "z0_camp", "method": "rest"}),
			"long rest works as the first action at the campfire")
		var expected_hp: int = hero.hp_max if fed else ceili(int(hero.hp_max) / 2.0)
		_expect(hero.hp == expected_hp and not hero.carried and hero.items.ration == 0
			and session._checkpoint.party[0].hp == expected_hp,
			"carried ally gets and saves the normal long-rest healing (fed=%s, HP=%d, expected=%d, rations=%d)"
			% [fed, hero.hp, expected_hp, hero.items.ration])

func _group_stealth_requires_two_standing_heroes() -> void:
	var session: Session = _flee_with_downed_leader()
	session._state.party[2].hp = 0
	session._state.party[2].carried = true
	session._state.positions[1] = [10, 16]
	var before: Dictionary = session.snapshot()
	var fields := {"option": "z0_bridge", "method": "stealth"}
	var accepted: bool = _send(session, "interact", 1, fields)
	var state: Dictionary = session.snapshot()
	_expect(not accepted and state == before, "lone bridge stealth is refused before rolling (accepted=%s, mode=%s)"
		% [accepted, state.mode])
	if not accepted:
		session._state.party[2].hp = 1
		session._state.party[2].carried = false
		_events.clear()
		_expect(_send(session, "interact", 1, fields)
			and _events.filter(func(event: Dictionary) -> bool:
				return event.type == "roll" and event.label == "group_stealth").size() == 2,
			"two standing heroes can still attempt group stealth")

func _winch_assist_requires_a_standing_ally() -> void:
	var session: Session = _flee_with_downed_leader()
	session._state.party[2].hp = 0
	session._state.party[2].carried = true
	session._state.positions[1] = [19, 2]
	var before: Dictionary = session.snapshot()
	var fields := {"option": "z0_winch", "method": "assist"}
	var accepted: bool = _send(session, "interact", 1, fields)
	var state: Dictionary = session.snapshot()
	_expect(not accepted and state == before, "lone winch assist is refused before rolling (accepted=%s, roll=%s, edge=%s)"
		% [accepted, state.last_roll.get("label"), state.last_roll.get("edge")])
	if not accepted:
		_expect(_send(session, "interact", 1, {"option": "z0_winch"})
			and session.snapshot().last_roll.edge == 0, "the winch still supports the unassisted technology check")
		session._state.party[2].hp = 1
		session._state.party[2].carried = false
		_expect(_send(session, "interact", 1, fields)
			and session.snapshot().last_roll.edge == 1, "a standing helper still grants advantage at the winch")

func _implant_requires_explicit_choice() -> void:
	var session: Session = _new(4)
	session._place("z0_guardroom")
	session._state.positions[0] = [2, 6]
	var before: Dictionary = session.snapshot()
	_expect(not _send(session, "interact", 0, {"option": "z0_table"}), "the table requires an explicit technique")
	_expect(not _send(session, "interact", 0, {"option": "z0_table", "method": "unknown"}), "the table rejects an unknown technique")
	_expect(session.snapshot() == before, "an unspecified operation does not consume the implant or roll")
	_expect(_send(session, "interact", 0, {"option": "z0_table", "method": "technology"}), "explicit operation still rolls")
	_expect(session.snapshot().party[0].humanism_max == 85 and session.snapshot().flags.has("z0_implant_used"),
		"successful explicit operation installs the implant")

func _stun_cancels_telegraph() -> void:
	var session: Session = _new(4)
	session._combat.open("z0_sentinel", "esplanade")
	var context: Dictionary = session._state.context
	context.index = context.order.find(3) - 1
	if context.index < 0: context.index = context.order.size() - 1
	var actor: int = context.order[context.index]
	context.round = 2
	context.last_cut = 2
	context.announcement = {"id": "guillotine", "actor": 0}
	_expect(_send(session, "combat", actor, {"option": "talk", "target": "password"}), "talk after a Guillotine warning")
	_expect(session.snapshot().last_roll.success and context.announcement.is_empty(),
		"a successful stun consumes the turn and cancels the pending Guillotine")

func _rear_rank_blocks_guillotine() -> void:
	for pending: bool in [false, true]:
		var session: Session = _new(4)
		session._combat.open("z0_sentinel", "esplanade")
		var context: Dictionary = session._state.context
		context.round = 2
		context.foe.rank = "back"
		if pending:
			context.announcement = {"id": "guillotine", "actor": 0}
			context.last_cut = 2
		_events.clear()
		session._combat._enemy_turn()
		var attempted: bool = _events.any(func(event: Dictionary) -> bool:
			return event.type == "telegraph" or (event.type == "roll" and event.label == "Guillotine"))
		_expect(not attempted and context.announcement.is_empty(),
			"from the rear the sentinel can neither announce nor execute Guillotine")

func _vat_attacks_spend_ammunition() -> void:
	for option: String in ["break_glass", "attack_cables"]:
		var session: Session = _new(4, [0, 1, 3])
		session._stories.open_vat(0, "inside", "z0_vat")
		var shooter: Dictionary = session._state.party[2]
		shooter.items.bolts = 0
		var secondary: String = shooter.secondary
		shooter.secondary = ""
		var before: Dictionary = session.snapshot()
		_expect(not _send(session, "vat", 2, {"option": option}) and session.snapshot() == before,
			option + " with no usable weapon neither rolls nor uses a turn")
		shooter.secondary = secondary
		shooter.items.bolts = 1
		_expect(_send(session, "vat", 2, {"option": option}) and shooter.items.bolts == 0,
			option + " spends a bolt on the attack roll")

		var fallback: Session = _new(4, [0, 1, 3])
		fallback._stories.open_vat(0, "inside", "z0_vat")
		var mechanic: Dictionary = fallback._state.party[2]
		mechanic.items.bolts = 0
		_expect(_send(fallback, "vat", 2, {"option": option}), option + " falls back to the equipped club")
		var roll: Dictionary = fallback.snapshot().last_roll
		_expect(roll.get("label") == option and roll.get("bonuses", {}).get("arme") == Characters.modifier(mechanic.abilities.str)
			and mechanic.items.bolts == 0, option + " uses melee Strength and spends no ammunition")

func _vat_shards_preserve_one_hp() -> void:
	var session: Session = _new(4)
	session._stories.open_vat(0, "inside", "z0_vat")
	session._state.context.glass_hp = 1
	session._state.party[0].hp = 1
	_expect(_send(session, "vat", 1, {"option": "break_glass"}), "attempt to break the weakened glass")
	var state: Dictionary = session.snapshot()
	_expect(state.mode == "map" and state.flags.has("z0_vat_liquid") and state.party[0].hp == 1,
		"breaking the glass releases the hero, but shards do not place them at zero HP")

func _prepared_brazier_carries_into_battle() -> void:
	for terrain: String in ["bridge", "esplanade"]:
		var session: Session = _new(4)
		session._state.positions[0] = [17, 10]
		_expect(_send(session, "interact", 0, {"option": "z0_braziers"}), "overturn the brazier on the map")
		session._state.flags.z0_oil_barrel = true
		_events.clear()
		session._state.positions[0] = [10, 15] if terrain == "bridge" else [10, 11]
		_expect(_send(session, "interact", 0, {"option": "z0_bridge" if terrain == "bridge" else "z0_sentinel"}),
			"start the encounter through the host dispatcher")
		var context: Dictionary = session.snapshot().context
		var exploded: bool = _events.any(func(event: Dictionary) -> bool:
			return event.type == "roll" and event.label == "oil_explosion")
		_expect(context.fire == (terrain == "esplanade") and exploded == (terrain == "esplanade"),
			"the prepared brazier lights the esplanade and ignites prepared oil, but does not reach the bridge")

func _upper_city() -> void:
	var session: Session = _new(4)
	session._place("z0_guardroom")
	session._state.positions[0] = [5, 2]
	var transition := {"option": "z0_upper_city_gate"}
	_expect(not _send(session, "interact", 0, transition), "the Ville haute is gated by the vat resolution")
	session._state.flags.z0_vat_done = true
	_expect(_send(session, "interact", 0, transition) and session.snapshot().map == "z1_upper_city"
		and session.snapshot().positions == [[10, 13], [10, 14], [10, 15]],
		"the passage from Les Portes places the three heroes in the Ville haute")
	session._state.positions[0] = [10, 12]
	session._state.party[2].humanism = 60
	_expect(_send(session, "interact", 0, {"option": "z1_first_instruction"})
		and session.snapshot().mode == "dialogue" and session.snapshot().context.actor == 2,
		"the waiting Fidèle addresses the lowest-Humanism hero")
	_expect(not _send(session, "choose", 0, {"option": "answer"})
		and _send(session, "choose", 2, {"option": "answer"})
		and _send(session, "choose", 2, {"option": "ask"})
		and session.snapshot().flags.has("LORE_Z1_PNJ_01"), "only the addressee can discover the Fidèle's testimony")
	for row: Array in [["z1_schedule", [6, 8], "LORE_Z1_TRM_01"], ["z1_upper_poster", [14, 5], "LORE_Z1_OBJ_01"]]:
		_expect(not session.snapshot().flags.has(row[2]), "the fragment is not revealed before examination")
		session._state.positions[0] = row[1]
		_expect(_send(session, "interact", 0, {"option": row[0]}) and session.snapshot().last_event.get("id") == row[2]
			and session.snapshot().flags.has(row[2]), "the map reveals " + row[2])
	for row: Array in [["z1_patrol", [4, 10], "z1_clockwork_patrol"], ["z1_enforcer", [16, 8], "z1_obedient_enforcer"]]:
		session._state.positions[0] = row[1]
		_expect(_send(session, "interact", 0, {"option": row[0]}) and session.snapshot().mode == "combat"
			and session.snapshot().context.id == row[2], "the map opens combat with " + row[2])
		session._combat._damage(int(session.snapshot().context.foe.hp), "torso")
	session._state.positions[0] = [10, 3]
	_expect(_send(session, "interact", 0, {"option": "z1_inner_checkpoint"}) and session.snapshot().mode == "special"
		and session.snapshot().context.clues.has("table"), "the Péager makes the implant threat visible")
	_expect(not _send(session, "choose", 0, {"option": "submit"}), "only an engaged hero can accept examination")
	for seed_value in range(100):
		if Dice.new(seed_value).die(20) == 20:
			session._dice = Dice.new(seed_value)
			break
	_expect(_send(session, "choose", 0, {"option": "answer"})
		and _send(session, "choose", 0, {"option": "submit"}), "the Péager resolves compliance in two steps")
	var state: Dictionary = session.snapshot()
	_expect(state.mode == "map" and state.flags.has("z1_tollkeeper_done") and not state.party[0].dead
		and state.party[0].implants.get("eyes") == "glass_eyes" and state.party[0].humanism_max == 87,
		"the forced implant costs 13 Humanism max without killing the hero")

func _seed_for_d20(face: int) -> int:
	for seed_value in range(1000):
		if Dice.new(seed_value).die(20) == face: return seed_value
	return -1

func _tollkeeper_interposition() -> void:
	var session: Session = _new(4)
	session._stories.open_special("z1_tollkeeper")
	session._state.context.actor = 0
	var success_seed: int = _seed_for_d20(20)
	session._dice = Dice.new(success_seed)
	_expect(_send(session, "choose", 0, {"option": "answer"}) and session.snapshot().context.tracks.compliance == 1,
		"the original speaker accepts the first compliance step")
	session._dice = Dice.new(success_seed)
	_expect(_send(session, "gesture", 1, {"option": "interpose"}) and session.snapshot().context.actor == 1,
		"the witness takes over after a successful interposition")
	session._dice = Dice.new(success_seed)
	_expect(_send(session, "choose", 1, {"option": "answer"}), "the new speaker can answer the Péager")
	var state: Dictionary = session.snapshot()
	_expect(state.mode == "special" and state.context.get("tracks", {}).get("compliance") == 1
		and state.party[1].humanism_max == 100, "answering after interposition cannot trigger the implant")
	_expect(_send(session, "choose", 1, {"option": "submit"}) and session.snapshot().party[1].humanism_max == 87,
		"the replacement speaker reaches the trap only after accepting examination")

func _brawl_consumes_help() -> void:
	var session: Session = _new(4)
	_expect(_send(session, "light", 2, {"option": "light_torch"}), "light the brawl fixture")
	session._combat.open("z0_sentinel", "esplanade")
	var context: Dictionary = session._state.context
	context.order = [1, 0, 2, 3]
	context.index = 0
	session._state.party[1].rank = "front"
	session._state.party[0].rank = "front"
	session._state.party[0].feat = "brawler"
	_expect(_send(session, "combat", 1, {"option": "assist", "target": 0}), "an ally helps the brawler")
	_expect(_send(session, "combat", 0, {"option": "brawl"}), "the brawler attacks unarmed")
	var roll: Dictionary = session.snapshot().last_roll
	_expect(roll.label == "brawl" and roll.edge == 1 and not context.help.has("0"),
		"the punch uses and consumes Help (edge=%d, pending=%s)" % [roll.edge, context.help.has("0")])

func _dual_wielder_armor() -> void:
	var session: Session = _new(4)
	var data: Dictionary = session._data.characters
	var draft: Dictionary = data.presets[0].duplicate(true)
	draft.class_id = "huntsman"
	draft.skills = ["survival", "perception", "medicine", "seduction"]
	draft.feat = "dual_wielder"
	var archer: Dictionary = Characters.build(draft, 0, data)
	_expect(archer.ac == 13, "a shortbow and backup sword grant no dual-wield armor (AC=%d)" % archer.ac)

	draft = data.presets[1].duplicate(true)
	draft.bond = 2
	draft.feat = "dual_wielder"
	draft.rank = "front"
	var duelist: Dictionary = Characters.build(draft, 1, data)
	draft.feat = "alert"
	var normal_ac: int = Characters.build(draft, 1, data).ac
	_expect(duelist.ac == normal_ac + 1, "two one-handed weapons grant +1 AC")
	session._state.party[1] = duelist
	duelist.hp = 100
	session._combat.open("z0_sentinel", "esplanade")
	var context: Dictionary = session._state.context
	context.announcement = {"id": "guillotine", "actor": 1}
	for seed_value in range(1000):
		var dice: Dice = Dice.new(seed_value)
		if dice.die(20) != 20: continue
		dice.damage(8, 4, 2)
		if dice.die(20) in [2, 3, 4]:
			session._dice = Dice.new(seed_value)
			break
	session._combat._enemy_turn()
	_expect(duelist.injuries.get("right_arm") == "lost" and duelist.ac == normal_ac,
		"Guillotine removes the dual-wield bonus when it severs the weapon arm (AC=%d)" % duelist.ac)

func _sentinel_interception_requires_a_hit() -> void:
	for hit: bool in [false, true]:
		var session: Session = _new(4)
		session._combat.open("z0_sentinel", "esplanade")
		var context: Dictionary = session._state.context
		var defender: Dictionary = session._state.party[1]
		defender.feat = "sentinel"
		defender.rank = "front"
		defender.hp = 100
		context.guard["1"] = true
		context.announcement = {"id": "guillotine", "actor": 0}
		session._dice = Dice.new(_seed_for_d20(20 if hit else 1))
		session._combat._enemy_turn()
		_expect(context.intercept_round.get("1") == context.round and (defender.hp < 100) == hit,
			"the guarded ally intercepts, and only the hit deals damage")
		context.guard.clear()
		context.round += 1
		context.announcement = {"id": "guillotine", "actor": 0}
		session._events.clear()
		session._dice = Dice.new(_seed_for_d20(10))
		session._combat._enemy_turn()
		var rolls: Array = session._events.filter(func(event: Dictionary) -> bool:
			return event.type == "roll" and event.actor == -1)
		_expect(rolls.size() == 1 and rolls[0].edge == (-1 if hit else 0),
			"the next enemy attack has disadvantage only after an intercepted hit (previous hit=%s)" % hit)

func _host_leader_transfer() -> void:
	var unstarted := Session.new()
	_expect(not _send(unstarted, "transfer_leader", 1), "cannot transfer leadership before the party exists")
	var session: Session = _new(4)
	_expect(not Gateway.new(session).apply_command(1, {
		"type": "transfer_leader", "actor": 1, "revision": session.snapshot().revision,
	}).accepted, "only the local authority can transfer leadership")
	_expect(_send(session, "transfer_leader", 1) and session.snapshot().leader == 1,
		"host can transfer leadership to a connected successor")
	_expect(_send(session, "move", 1, {"option": "north"}), "new leader moves the party")
	session._state.party[0].hp = 0
	session._state.party[0].carried = true
	var before: Dictionary = session.snapshot()
	_expect(not _send(session, "transfer_leader", 0) and session.snapshot() == before,
		"a carried hero at zero HP cannot become leader")
	session._defeat(2, "combat")
	before = session.snapshot()
	_expect(not _send(session, "transfer_leader", 0) and session.snapshot() == before,
		"a zero-HP survivor cannot become leader even during defeat")

func _retry_after_coop_leader_transfer() -> void:
	var session: Session = _new(4)
	_expect(_send(session, "transfer_leader", 1), "a guest leads the team before defeat")
	session._defeat(1, "combat")
	var host := CoopSession.new()
	host.transport = NetTransport.new()
	host.transport.mode = NetTransport.MODE_ENET
	host.transport._is_host = true
	host.started = true
	host.local_slot = 0
	host._gameplay = session
	host._gateway = Gateway.new(session)
	for slot in range(3):
		host._seats.append(host._empty_seat(slot))
		host._assign_seat(slot, slot + 1, "Test", "")

	var guest := CoopSession.new()
	var transport := RetryTransport.new()
	transport.mode = NetTransport.MODE_ENET
	guest.transport = transport
	guest.started = true
	guest.local_slot = 2
	guest.players = [{"pending": false}, {"pending": false}, {"pending": false}]
	guest._gameplay = Session.new(false)
	guest._receive_gameplay(session.snapshot(), [])
	var gates := Gates.new()
	gates.bind_coop(guest)
	root.add_child(gates)
	var defeat: Control = gates._game_over
	_expect(not defeat.menu.is_entry_enabled(0), "a non-leader cannot initially retry")
	host._on_peer_disconnected(2)
	_expect(host.state.mode == "defeat" and host.state.leader == 2, "disconnect transfers defeat leadership to the next guest")
	guest._receive_gameplay(session.snapshot(), [])
	_expect(gates._game_over == defeat and defeat.menu.is_entry_enabled(0), "the same defeat menu enables retry for the new leader")
	defeat.menu.activated.emit(0)
	_expect(transport.command.get("actor", -1) == 2 and host._apply_gameplay(2, transport.command)
		and host.state.mode == "map", "retry uses the new leader and restores the host checkpoint")
	gates.free()
	guest.free()
	host.free()

func _network_gateway() -> void:
	var session: Session = _new(4)
	var gateway := Gateway.new(session)
	session._stories.open_vat(1, "call", "z0_vat")
	var revision: int = session.snapshot().revision
	var command := {"type": "vat", "option": "resist", "revision": revision, "die": 20}
	_expect(not gateway.apply_command(2, command.merged({"actor": 1})).accepted,
		"an authenticated witness cannot impersonate the called hero")
	_expect(not gateway.apply_command(2, command).accepted, "only the called hero can resist")
	_expect(not gateway.apply_command(0, {"type": "start", "revision": revision}).accepted,
		"starting the party is not a client gameplay command")
	for viewer: int in [0, 2, -1]:
		var context: Dictionary = gateway.snapshot(viewer).context
		_expect(context.isolated and int(context.actor) == 1 and not context.has("prompt") and not context.has("options"),
			"isolated prompt and options are absent for witnesses and pending reconnects")
	_expect(gateway.snapshot(1).context.options.has("resist") and gateway.snapshot(2, true).context.has("prompt"),
		"the intended recipient and trusted solo receive the prompt")
	_events.clear()
	var accepted: Dictionary = gateway.apply_command(1, JSON.parse_string(JSON.stringify(command)))
	_expect(accepted.accepted and accepted.revision == revision + 1, "authenticated JSON command advances authority revision")
	var roll: Dictionary = session.snapshot().last_roll
	_expect(roll.get("label") == "charm" and roll.get("natural") != 20,
		"the supplied die is ignored; the authority rolls using its RNG")
	for event: Dictionary in _events:
		if event.type != "roll": continue
		_expect(gateway.event_view(event, 2).is_empty() and gateway.event_view(event, -1).is_empty(),
			"isolated save event is not sent to witnesses or pending reconnects")
		_expect(gateway.event_view(event, 1).natural == roll.natural, "target receives the rolled die")
	_expect(gateway.snapshot(2).last_roll.is_empty() and gateway.snapshot(-1).last_roll.is_empty(),
		"the private roll is still absent after resolution and on reconnect")
	_expect(gateway.snapshot(1).last_roll.natural == roll.natural, "the target retains the roll in their snapshot")
	_expect(not gateway.apply_command(1, command).accepted, "a replayed revision is rejected")
