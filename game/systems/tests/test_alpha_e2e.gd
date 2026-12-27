extends "res://systems/tests/test_z7_medusa_heart.gd"
## Partie complète : menu titre, trois envoyés, Z0 à Z7 et détours Z8 à Z11,
## avec feu de camp, défaite, chargement et cinq fins.

const TitleScreen = preload("res://ui/title/title_screen.tscn")
const CAMPS := {"z2_vat_gardens": "z2_camp", "z1_upper_city": "z1_camp",
	"z6_laboratory": "z6_camp", "z7_medusa_heart": "z7_entry_camp"}
const SAVE := "user://alpha_e2e_save.json"
const OPTIONAL_ROUTES := {
	"z1_upper_city": [
		["z1_to_west_arcade", "z1_west_arcade"], ["z1_to_chapel", "z9_parvis"],
		["z9_parvis_to_nave", "z9_nave"], ["z9_nave_to_parvis", "z9_parvis"],
		["z9_to_city", "z1_west_arcade"], ["z1_arcade_to_plaza", "z1_upper_city"]],
	"z3_room": [
		["z3_to_alcove", "z3_alcove"], ["z3_to_drain", "z3_drain"], ["z3_to_catacombs", "z8_chute"],
		["z8_chute_to_ossuary", "z8_ossuary"], ["z8_ossuary_to_chute", "z8_chute"],
		["z8_chute_to_drain", "z3_drain"], ["z3_drain_to_alcove", "z3_alcove"], ["z3_alcove_to_room", "z3_room"]],
	"z4_room": [
		["z4_to_z10", "z10_stair"], ["z10_stair_to_quay", "z10_quay"],
		["z10_quay_to_stair", "z10_stair"], ["z10_stair_to_z4", "z4_room"]],
	"z5_room": [
		["z5_to_z11", "z11_fairground_gate"], ["z11_gate_to_midway", "z11_midway"],
		["z11_midway_to_gate", "z11_fairground_gate"], ["z11_gate_to_z5", "z5_room"]],
}
## La partie est jouée à la difficulté réelle : ces deux graines la rendent reproductible.
const SEED := 8
const DEMON_SEED := 1

var _gates: Control
var _camped: Dictionary = {}
var _returned: Dictionary = {}

func _run() -> void:
	DirAccess.remove_absolute(SAVE)
	run_zone()
	await process_frame
	expect(_camped.size() >= 3, "camp, defeat and load checked in %s" % [_camped.keys()])
	for room: String in OPTIONAL_ROUTES:
		expect(_returned.has(room), "optional detour explored and returned to " + room)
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
	session._dice = Dice.new(SEED)
	session._save_path = SAVE
	for slot in range(3):
		if not press("Valider"):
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
	if OPTIONAL_ROUTES.has(room) and not _returned.has(room):
		if not optional_detour(OPTIONAL_ROUTES[room]):
			return false
		_returned[room] = true
	return true

## Le détour emprunte les vraies sorties ; la reprise préserve le trajet
## principal et ses jets reproductibles, comme pour les autres fins.
func optional_detour(route: Array) -> bool:
	var before := state()
	var dice := session._dice
	session._dice = Dice.new(SEED)
	var catalog := session.catalog()
	var ok := true
	for leg: Array in route:
		var destination: Dictionary = catalog.rooms[leg[1]]
		if leg[0] == "z9_parvis_to_nave":
			ok = walk("north") and walk("east", 2) and walk("north", 6) and walk("west", 2)
		elif leg[0] == "z9_to_city":
			ok = walk("south") and walk("east", 2) and walk("south", 6) and walk("west", 2)
		if not ok or not use(leg[0]) or not super.expect_room(destination.zone, leg[1]) \
				or not expect(state().mode == "map" and _gates._explore.visible, "exploration resumes after " + str(leg[0])):
			ok = false
			break
	if ok:
		ok = expect(state().map == before.map and state().zone == before.zone and state().leader == before.leader,
			"the same party returns to " + str(before.map))
	before.revision = state().revision
	session._state = before
	session._dice = dice
	session.state_changed.emit(session.snapshot())
	return ok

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
	if not interact("z7_demon_evt") if approach("z7_demon_evt") else true:
		return
	var dice := session._dice
	session._dice = Dice.new(DEMON_SEED)
	var won: bool = Autoplayer.fight(session)
	session._dice = dice
	if expect(won and state().flags.has("z7_demon_done"), "the prepared party beats the Demon") \
			and use("z7_final_column_evt"):
		say("z7_confirm_slay")
