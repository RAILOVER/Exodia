extends "res://systems/tests/zone_test_base.gd"

const Gates = preload("res://gameplay/gates.tscn")

var _screen: Control
var _commands: Array[Dictionary] = []

func run_zone() -> void:
	var gates := Gates.instantiate()
	gates.demo = true
	gates.seed_value = 39
	root.add_child(gates)
	session = gates._session
	_screen = gates._encounter
	_screen.command_requested.connect(func(kind: String, actor: int, fields: Dictionary) -> void:
		_commands.append({"kind": kind, "actor": actor, "fields": fields}))
	expect(not _screen.visible, "encounter screen starts hidden on the map")
	if not use("z0_refugee"):
		return
	expect(state().mode == "dialogue" and _screen.visible, "dialogue routes to the encounter screen")
	expect(not gates._margin.visible and not gates._explore.visible and not gates._battle.visible,
		"dialogue replaces the other screens")
	expect(not _screen._speaker.visible and not _screen._notes.visible, "no portrait or clues for the refugee")
	_check_copy("[Médecine]")
	expect(_screen._passage.visible_characters == 0, "dialogue starts with a typewriter")
	var skip := InputEventKey.new()
	skip.keycode = KEY_ENTER
	skip.pressed = true
	gates._input(skip)
	expect(_screen._passage.visible_characters == -1 and _commands.is_empty(), "Enter reveals without choosing")
	var dialogue_actor: int = state().context.actor
	var witness := 1 if dialogue_actor == 0 else 0
	var first_card: Control = _screen._witnesses[0]
	if _press(first_card, "Conseiller"):
		expect(_screen._choice_title.text.begins_with("CONSEILLER"), "one pill switches the choice list to advice")
		if _press(_screen._choices, "[Médecine]"):
			expect(_commands.back() == {"kind": "gesture", "actor": witness, "fields": {"option": "advice", "choice": "medicine"}},
				"advice preserves the witness slot and choice ID")
			expect(_has_text(_screen, "Conseil : Regarder sa plaie"), "advice is reflected in the witness bark")
	if _press(_screen._choices, "Que s’est-il passé ici"):
		expect(_commands.back() == {"kind": "choose", "actor": dialogue_actor, "fields": {"option": "ask"}},
			"choosing preserves the actor slot and option ID")
		expect(state().context.node == "n2", "choice reaches the session")
	var unavailable := CoopSession.new()
	_screen.show_snapshot(state(), gates._data, unavailable)
	expect(_screen._choices.find_children("*", "Button", true, false).is_empty()
		and not _has_text(_screen, "Conseiller"), "uncontrolled slots cannot choose or advise")
	var count := _commands.size()
	_screen._emit_command("choose", dialogue_actor, {"option": "persuade"})
	expect(count == _commands.size(), "control is rechecked at command emission")
	unavailable.free()
	if not say("leave") or not approach("z0_lost_beauty"):
		return
	if not expect(state().mode == "special" and _screen.visible, "La Belle égarée routes to the encounter screen"):
		return
	expect(_screen._speaker.visible and _has_text(_screen, "Piste inconnue") and _has_text(_screen, "□"),
		"special mode shows a speaker and undiscovered tracks")
	_check_copy("[Séduction]")
	var actor: int = state().context.actor
	var hero: String = state().party[actor].name
	if _press(_screen._choices, hero + "  ·  [Lire · Perception]"):
		expect(_commands.back() == {"kind": "read", "actor": actor, "fields": {"option": "nails"}},
			"reading preserves clue ID and acting slot")
		expect(state().context.read.has(str(actor)), "clue read reaches the session")
	var discovered := state()
	discovered.context.clues.merge({"shadow": true, "nails": true}, true)
	discovered.context.tracks.desire = 1
	_screen.show_snapshot(discovered, gates._data)
	expect(_has_text(_screen, "Désir") and _has_text(_screen, "■") and _has_text(_screen, "[Témoins]"),
		"discovered tracks and witness clues replace the raw strings")

func _check_copy(skill: String) -> void:
	expect(_has_text(_screen._choices, skill), "choice panel shows " + skill)
	for token: String in ["Avis :", "Interpellé :", "DD "]:
		expect(not _has_text(_screen, token), "encounter does not show " + token)
	expect(not _has_text(_screen._choices, "%"), "choices do not display percentages")

func _has_text(host: Node, copy: String) -> bool:
	for child in host.find_children("*", "Control", true, false):
		if (child is Label or child is Button) and copy in child.text:
			return true
	return false

func _press(host: Node, copy: String) -> bool:
	for button in host.find_children("*", "Button", true, false):
		if copy in button.text and not button.disabled:
			button.pressed.emit()
			return true
	return expect(false, "missing enabled button: " + copy)
