extends "res://systems/tests/zone_test_base.gd"

const Gates = preload("res://gameplay/gates.tscn")
const Settings = preload("res://ui/menus/settings_store.gd")

var _screen: Control
var _commands: Array[Dictionary] = []

func run_zone() -> void:
	var gates := Gates.instantiate()
	gates.demo = true
	gates.seed_value = 39
	root.add_child(gates)
	session = gates._session
	_screen = gates._battle._story_panel
	_screen.command_requested.connect(func(kind: String, actor: int, fields: Dictionary) -> void:
		_commands.append({"kind": kind, "actor": actor, "fields": fields}))
	expect(not _screen.visible, "encounter screen starts hidden on the map")
	if not use("z0_refugee"):
		return
	expect(state().mode == "dialogue" and _screen.visible, "dialogue routes to the encounter screen")
	expect(not gates._margin.visible and not gates._explore.visible and gates._battle.visible and not gates._battle._cmd_panel.visible,
		"dialogue uses the battle screen without combat commands")
	expect(gates._battle._monster.texture == null and not _has_text(_screen._copy, "Piste inconnue"), "no portrait or clues for the refugee")
	_check_copy("Médecine")
	expect(_screen._passage.visible_characters == 0, "dialogue starts with a typewriter")
	var skip := InputEventKey.new()
	skip.keycode = KEY_ENTER
	skip.pressed = true
	gates._input(skip)
	expect(_screen._passage.visible_characters == -1 and _commands.is_empty(), "Enter reveals without choosing")
	var dialogue_actor: int = state().context.actor
	var witness := 1 if dialogue_actor == 0 else 0
	var menus: Array = _screen._choices.find_children("*", "OptionButton", true, false)
	expect(not menus.is_empty() and menus[0].get_item_text(0) == "Conseiller un choix…", "witness has an advice menu")
	if not menus.is_empty():
		var advice: OptionButton = menus[0]
		for index: int in range(1, advice.item_count):
			if not "Regarder sa plaie" in advice.get_item_text(index):
				continue
			advice.item_selected.emit(index)
			expect(_commands.back() == {"kind": "gesture", "actor": witness, "fields": {"option": "advice", "choice": "medicine"}},
				"advice preserves the witness slot and choice ID")
			expect(_has_text(_screen, "conseille : « Regarder sa plaie"), "advice is reflected in the witness bark")
			break
	if _press(_screen._choices, "Que s’est-il passé ici"):
		expect(_commands.back() == {"kind": "choose", "actor": dialogue_actor, "fields": {"option": "ask"}},
			"choosing preserves the actor slot and option ID")
		expect(state().context.node == "n2", "choice reaches the session")
	_screen.show_story(state(), gates._data, func(_slot: int) -> bool: return false, 1.0)
	expect(_screen._choices.find_children("*", "Button", true, false).is_empty()
		and not _has_text(_screen, "Conseiller"), "uncontrolled slots cannot choose or advise")
	var count := _commands.size()
	expect(count == _commands.size() and _screen._choices.find_children("*", "OptionButton", true, false).is_empty(),
		"an uncontrolled rendering cannot emit advice")
	if not say("leave") or not approach("z0_lost_beauty"):
		return
	if not expect(state().mode == "special" and _screen.visible, "La Belle égarée routes to the encounter screen"):
		return
	expect(gates._battle._monster.texture != null and _has_text(_screen, "Piste inconnue") and _has_text(_screen, "□"),
		"special mode shows a speaker and undiscovered tracks")
	_check_copy("Séduction")
	var actor: int = state().context.actor
	var hero: String = state().party[actor].name
	if _press(_screen._choices, hero + " · Lire : Perception"):
		expect(_commands.back() == {"kind": "read", "actor": actor, "fields": {"option": "nails"}},
			"reading preserves clue ID and acting slot")
		expect(state().context.read.has(str(actor)), "clue read reaches the session")
	var discovered := state()
	discovered.context.clues.merge({"shadow": true, "nails": true}, true)
	discovered.context.tracks.desire = 1
	gates._render(discovered)
	expect(_has_text(_screen, "Désir") and _has_text(_screen, "■") and _has_text(_screen, "[Témoins]"),
		"discovered tracks and witness clues replace the raw strings")
	root.set_meta(Settings.TEXT_SPEED_META, "instantane")
	_screen._passage_key.clear()
	gates._render(discovered)
	expect(_screen._passage.visible_characters == -1, "instant text reveals a new passage without typing")
	root.remove_meta(Settings.TEXT_SPEED_META)

func _check_copy(skill: String) -> void:
	expect(_has_text(_screen._choices, skill), "choice panel shows " + skill)
	for token: String in ["Avis :", "Interpellé :"]:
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
