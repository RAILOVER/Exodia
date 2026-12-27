extends "res://systems/tests/zone_test_base.gd"

const Gates = preload("res://gameplay/gates.tscn")
const Settings = preload("res://ui/menus/settings_store.gd")

var _gates: Control

func run_zone() -> void:
	Settings.new().apply_all(self)
	_gates = Gates.instantiate()
	_gates.demo = true
	_gates.seed_value = 39
	root.add_child(_gates)
	session = _gates._session
	expect(_gates._primary_context.is_empty(), "no context action at the starting tile")
	expect(not _gates._explore._context_panel.visible, "the empty context panel is hidden")
	var revision: int = state().revision
	press(KEY_E)
	expect(state().revision == revision, "E without a contextual action sends no command")
	press(KEY_W)
	expect(state().steps == 1, "W moves the leader")
	if not approach("z0_camp"):
		return
	expect(_gates._explore._context_panel.visible, "the nearby camp opens the contextual prompt")
	expect(_gates._primary_context.get("fields", {}).get("option") == "z0_camp", "the camp is the primary action")
	var prompt: Button = _gates._explore.actions_container().get_child(0)
	expect(prompt.text == "[E]" and prompt.icon != null, "the nearby camp has one key hint and a baked icon")
	press(KEY_ENTER)
	expect(not session._checkpoint.is_empty(), "Enter dispatches the primary camp action")
	revision = state().revision
	press(KEY_I)
	var inventory: Control = _gates._pause_overlay._child
	expect(inventory != null and inventory.is_visible_in_tree(), "I opens pause and inventory")
	press(KEY_UP)
	expect(state().revision == revision, "movement is blocked while inventory is open")
	for button in inventory.find_children("*", "Button", true, false):
		if button.tooltip_text in ["Passer à l’arrière", "Passer à l’avant"]:
			button.pressed.emit()
			break
	expect(state().revision == revision + 1, "a bag action routes through the session")
	press(KEY_I)
	expect(not _gates._pause_overlay.visible, "I closes the inventory")
	press(KEY_T)
	expect(state().revision == revision + 2, "T advances the clock")
	var guardroom: Dictionary = session.catalog().rooms.z0_guardroom
	expect(ResourceLoader.exists(guardroom.get("map_art", ""), "Texture2D"), "the guardroom has baked painted art")

func press(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	_gates._input(event)
