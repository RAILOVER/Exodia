extends "res://systems/tests/test_z7_medusa_heart.gd"
## Partie complète : menu titre, « Nouvelle partie », trois envoyés prêts à jouer,
## Z0 à Z7 puis une fin, avec feu de camp, défaite et chargement en route.

const TitleScreen = preload("res://ui/title/title_screen.tscn")
const CAMPS := {"z2_vat_gardens": "z2_camp", "z1_upper_city": "z1_camp",
	"z6_laboratory": "z6_camp", "z7_medusa_heart": "z7_entry_camp"}
const Autoplayer = preload("res://systems/autoplayer.gd")
const SAVE := "user://alpha_e2e_save.json"

var _gates: Control
var _camped: Dictionary = {}

func _run() -> void:
	DirAccess.remove_absolute(SAVE)
	run_zone()
	await process_frame
	expect(_camped.size() >= 3, "camp, defeat and load checked in %s" % [_camped.keys()])
	expect(_gates != null and _gates._end_card_overlay != null and _gates._end_card_overlay.visible,
		"the ending screen is shown")
	DirAccess.remove_absolute(SAVE)
	print("%d assertions, %d failures — %s" % [_checks, _failures, get_script().resource_path.get_file()])
	quit(int(_failures > 0))

func spawn_solo(_seed: int = 39) -> bool:
	var title: Control = TitleScreen.instantiate()
	root.add_child(title)
	title._menu.activated.emit(1)
	_gates = current_scene
	if not expect(_gates != null and not _gates.demo, "Nouvelle partie opens the full game"):
		return false
	session = _gates._session
	session._dice = Dice.new(_seed)
	session._save_path = SAVE
	for slot in range(3):
		if not press("Valider cette fiche"):
			return false
	return press(str(state().party[0].name)) and expect(state().mode == "map", "the party sets out")

func press(label: String) -> bool:
	for button: Button in _gates._actions.find_children("*", "Button", true, false):
		if button.text == label and not button.is_queued_for_deletion():
			button.pressed.emit()
			return true
	return expect(false, "button " + label)

func expect_room(zone: String, room: String) -> bool:
	if not super.expect_room(zone, room):
		return false
	if CAMPS.has(zone) and not _camped.has(zone):
		_camped[zone] = true
		camp_cycle(CAMPS[zone])
	return true

## Sauvegarde au feu, tombe, reprend puis recharge depuis le disque ;
## la partie reprend ensuite là où elle en était.
func camp_cycle(camp: String) -> void:
	var before := state()
	var checkpoint: Dictionary = session._checkpoint.duplicate(true)
	var dice := session._dice
	session._dice = Dice.new(1)
	if approach(camp) and command("interact", {"option": camp, "method": "rest"}):
		var saved := state()
		session._defeat(saved.leader, "test")
		expect(state().mode == "defeat", "defeat at " + camp)
		if command("restore"):
			expect(state().map == saved.map and state().flags == saved.flags
				and state().party == saved.party, "restore returns to " + camp)
		var loaded := Session.new(true, 1)
		loaded._save_path = SAVE
		var ok: bool = loaded.dispatch({"type": "load", "actor": 0, "revision": loaded.snapshot().revision})
		if expect(ok, "load the save of " + camp):
			var disk := loaded.snapshot()
			expect(disk.map == saved.map and disk.zone == saved.zone and disk.flags == saved.flags
				and disk.party == saved.party, "the disk save matches " + camp)
			loaded.dispatch({"type": "move", "actor": disk.leader, "revision": disk.revision, "option": "south"})
	before.revision = state().revision
	session._state = before
	session._checkpoint = checkpoint
	session._dice = dice
	session.state_changed.emit(session.snapshot())

func choose(id: String) -> bool:
	if id == "z7_remain_human":
		other_endings()
	return super.choose(id)

## Joue les quatre autres fins depuis le même choix, puis revient à ce choix.
func other_endings() -> void:
	var before := state()
	var checkpoint: Dictionary = session._checkpoint.duplicate(true)
	for row: Array in [["z7_accept_bargain", "z7_ending_bargain"], ["z7_pull_key", "z7_ending_pull_key"],
			["z7_become_relay", "z7_ending_relay"], ["z7_challenge_demon", "z7_ending_slay"]]:
		var target: int = state().context.actor
		if row[0] == "z7_become_relay":
			session._state.party[target].humanism = 0
		if command("choose", {"option": row[0]}, target):
			if row[0] == "z7_challenge_demon":
				slay_demon()
			expect(state().flags.has(row[1]), "reach " + str(row[1]))
			expect(_gates._end_card_visible, "ending screen for " + str(row[1]))
		close_ending()
		var next := before.duplicate(true)
		next.revision = state().revision
		session._state = next
		session._checkpoint = checkpoint.duplicate(true)
		session.state_changed.emit(session.snapshot())

func close_ending() -> void:
	if _gates._end_card_overlay != null:
		_gates._end_card_overlay.hide()
		_gates._end_card_overlay = null
	_gates._end_card_visible = false
	_gates._margin.show()

func slay_demon() -> void:
	if not approach("z7_demon_evt"):
		return
	var start := state()
	for seed_value in range(1, 40):
		if state().mode == "map" and not interact("z7_demon_evt"):
			return
		session._dice = Dice.new(seed_value)
		if Autoplayer.fight(session):
			break
		start.revision = state().revision
		session._state = start.duplicate(true)
	if expect(state().flags.has("z7_demon_done"), "the Demon can be beaten") \
			and use("z7_final_column_evt"):
		say("z7_confirm_slay")
