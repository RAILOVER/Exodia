extends SceneTree
## Équilibrage à la Fear & Hunger (docs/design/DIFFICULTY.md) : 100 combats par ennemi avec les trois envoyés prêts à jouer, au lieu
## et avec la lumière où on les rencontre, sans parole ni fuite.
## godot --headless --path game --script res://systems/balance.gd [-- <id>...]

const Session = preload("res://systems/session.gd")
const Autoplayer = preload("res://systems/autoplayer.gd")
const Mist = preload("res://systems/mist.gd")

const RUNS := 100
const ELITE := [0.30, 0.45]
const REGULAR := [0.55, 0.70]
const BOSS := [0.15, 0.30]
const PREPARED := [0.45, 0.60]
const PREPARATION := ["z7_three_versions_gathered", "z7_echo_spared"]
## ennemi: [salle, évènement ou rencontre qui ouvre le combat, rang visé]
const FIGHTS := {
	"z0_sentinel": ["z0_outside", "", REGULAR],
	"z0_mantis_bride": ["z0_outside", "z0_lost_beauty", ELITE],
	"z1_clockwork_patrol": ["z1_upper_city", "", REGULAR],
	"z1_obedient_enforcer": ["z1_upper_city", "", REGULAR],
	"z1_tollkeeper": ["z1_upper_city", "z1_tollkeeper", ELITE],
	"z2_vat_emergent": ["z2_nave", "", REGULAR],
	"z2_mire_leech": ["z2_basins", "", REGULAR],
	"z2_vat_warden": ["z2_conservatory", "", ELITE],
	"z3_mist_crawler": ["z3_drain", "", REGULAR],
	"z4_grafted_hound": ["z4_alley", "z4_the_pack", REGULAR],
	"z4_complete_refait": ["z4_workshop", "", ELITE],
	"z4_gang_enforcer": ["z4_den", "", REGULAR],
	"z5_reflection": ["z5_mirror_gallery", "z5_reflection", REGULAR],
	"z6_failed_trial": ["z6_benches", "", REGULAR],
	"z6_returned": ["z6_gallery", "", REGULAR],
	"z6_pump_patrol": ["z6_engines", "z6_supplicie", REGULAR],
	"z7_wire_vessel": ["z7_conduit", "", REGULAR],
	"z7_hollow_chorus": ["z7_antechamber", "z7_the_whisperer", REGULAR],
	"z7_demon": ["z7_sanctum", "", BOSS],
	"z7_demon+prep": ["z7_sanctum", "", PREPARED],
	"z0_grave_porter": ["z0_outside", "", REGULAR],
	"z0_gate_winch": ["z0_guardroom", "", REGULAR],
	"z0_mist_crows": ["z0_outside", "", REGULAR],
	"z1_schedule_crier": ["z1_east_promenade", "", REGULAR],
	"z1_stalled_citizen": ["z1_west_arcade", "", REGULAR],
	"z1_choir_warden": ["z1_toll_annex", "", ELITE],
	"z2_failed_sleeper": ["z2_nursery", "", REGULAR],
	"z2_cable_gardener": ["z2_room", "", REGULAR],
	"z2_smiling_mask": ["z2_basins", "", REGULAR],
	"z3_echo_walker": ["z3_room", "", REGULAR],
	"z3_drain_sleeper": ["z3_room", "", REGULAR],
	"z3_blind_watcher": ["z3_watchpost", "", REGULAR],
	"z4_scrap_drone": ["z4_room", "", REGULAR],
	"z4_hate_preacher": ["z4_market", "", REGULAR],
	"z4_cult_beast": ["z4_alley", "", ELITE],
	"z5_house_automaton": ["z5_room", "", REGULAR],
	"z5_candle_mask": ["z5_father_room", "", REGULAR],
	"z5_party_guest": ["z5_daughter_room", "", REGULAR],
	"z6_failed_prototype": ["z6_engines", "", REGULAR],
	"z6_surgeon_arm": ["z6_supply", "", ELITE],
	"z6_vat_hound": ["z6_engines", "", REGULAR],
	"z7_key_keeper": ["z7_conduit", "", ELITE],
	"z7_obedience_mask": ["z7_room", "", REGULAR],
	"z7_old_sleeper": ["z7_archive", "", REGULAR],
}

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var only: PackedStringArray = OS.get_cmdline_user_args()
	if only.size() > 0 and only[0] == "--tune":
		for id: String in only.slice(1):
			tune(id)
		quit()
		return
	var outside := 0
	print("| Ennemi | Rang | Cible | Victoires | Rounds moyens | Fuite réussie |")
	print("|---|---|---|---|---|---|")
	for id: String in FIGHTS:
		if not only.is_empty() and id not in only: continue
		var result := series(id)
		var wins: int = result.won
		var goal: Array = FIGHTS[id][2]
		var rate: float = float(wins) / RUNS
		var ok: bool = rate >= goal[0] and rate <= goal[1]
		outside += int(not ok)
		var tier: String = "élite" if goal == ELITE else ("normal" if goal == REGULAR else "boss final")
		var fled := 0
		for seed_value in range(RUNS):
			fled += int(simulate(id, seed_value, [], true).won)
		print("| %s | %s | %d–%d %% | %d %%%s | %.1f | %d %% |" % [id, tier, roundi(goal[0] * 100),
			roundi(goal[1] * 100), wins, "" if ok else " (hors cible)", float(result.rounds) / RUNS, fled])
	quit(int(outside > 0))

func series(id: String, change: Array = []) -> Dictionary:
	var total := {"won": 0, "rounds": 0}
	for seed_value in range(RUNS):
		var result := simulate(id, seed_value, change)
		total.won += int(result.won)
		total.rounds += int(result.rounds)
	return total

## Cherche le nombre d'actions et le palier de PV et de dégâts qui placent l'ennemi dans sa cible.
func tune(id: String) -> void:
	var goal: Array = FIGHTS[id][2]
	var best := []
	for actions: int in [2, 1, 3]:
		var low := -6
		var high := 24
		while low <= high:
			var step := floori((low + high) / 2.0)
			var rate: float = float(series(id, [actions, step]).won) / RUNS
			var gap: float = absf(rate - (goal[0] + goal[1]) * 0.5)
			if best.is_empty() or gap < best[0]: best = [gap, actions, step, rate]
			if rate > goal[1]: low = step + 1
			elif rate < goal[0]: high = step - 1
			else:
				print("TUNE %s actions %d step %d rate %.2f" % [id, actions, step, rate])
				return
	print("TUNE %s closest actions %d step %d rate %.2f" % [id, best[1], best[2], best[3]])

static func harden(def: Dictionary, actions: int, step: int) -> void:
	def.actions = actions
	if not def.get("keep_hp", false):
		def.hp = roundi(def.hp * (1.0 + 0.08 * step))
	for attack: Dictionary in def.attacks:
		attack.hit = int(attack.hit) + clampi(floori(step / 3.0), -1, 3)
		attack.bonus = maxi(0, int(attack.get("bonus", 0)) + floori((step + 1) / 2.0))

func simulate(label: String, seed_value: int, change: Array = [], flee: bool = false) -> Dictionary:
	var fight: Array = FIGHTS[label]
	var id: String = label.trim_suffix("+prep")
	var session := Session.new(true, seed_value)
	session._save_path = ""
	if not change.is_empty():
		var def: Dictionary = session._data.enemies[id].duplicate(true)
		def.keep_hp = id.begins_with("z0_")
		harden(def, change[0], change[1])
		session._data.enemies[id] = def
	var presets: Array = session.catalog().characters.presets
	for slot in range(3):
		var sheet: Dictionary = presets[slot].duplicate(true)
		sheet.bond = (slot + 1) % 3
		Autoplayer.send(session, slot, "create", {"sheet": sheet})
	Autoplayer.send(session, 0, "start", {})
	if label.ends_with("+prep"):
		for flag: String in PREPARATION:
			session._state.flags[flag] = true
	var room: Dictionary = session.catalog().rooms[fight[0]]
	var terrain := ""
	var at: Array = room.spawn
	for event: Dictionary in room.interactions:
		var encounter: String = event.get("encounter", "")
		if (fight[1] == "" and event.get("enemy") == id) or (fight[1] != "" and encounter == fight[1]):
			at = [event.x, event.y]
			terrain = event.get("terrain", "")
			break
	if fight[1] != "":
		terrain = session.catalog().encounters[fight[1]].get("terrain", "east_trail")
	session._place(fight[0], at, [[0, 0], [0, 0]])
	if session._state.mist.dark:
		Autoplayer.send(session, 0, "light", {"option": "light_lantern"})
	session._state.context = {"actor": seed_value % 3}
	session._combat.open(id, terrain)
	var rounds := [1]
	session.state_changed.connect(func(state: Dictionary) -> void:
		if state.mode == "combat": rounds[0] = state.context.round)
	var won: bool = Autoplayer.flee(session) if flee else Autoplayer.fight(session)
	return {"won": won, "rounds": rounds[0]}
