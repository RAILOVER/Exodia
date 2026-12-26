extends "res://systems/tests/gates_route.gd"

const Dice = preload("res://systems/dice.gd")
const Mist = preload("res://systems/mist.gd")
const Characters = preload("res://systems/characters.gd")

func run_zone() -> void:
	if not _reach_laboratory():
		return
	if not walk("north") or not walk("east", 2) or not expect(not dispatch("interact", {"option": "z6_to_z7"}), "La descente est fermée avant la lecture de S7"):
		return
	if not walk("west") or not walk("south") or not walk("east"):
		return
	expect(state().flags.has("z6_instruction_read") and state().flags.has("z6_exodia_read"), "Lire la consigne avant la note")
	if not walk("west", 3) or not walk("south") or not interact("z6_camp") or not walk("north") or not walk("east", 5) or not walk("south", 2) or not interact("z6_to_engines"):
		return
	if not expect_room("z6_laboratory", "z6_engines") or not walk("east", 2) or not interact("z6_pump_plate") or not walk("east", 3) or not interact("z6_trapped_man"):
		return
	if not expect(state().mode == "special" and state().context.id == "z6_supplicie", "Rencontrer le Supplicié"):
		return
	var speaker: int = state().context.actor
	expect(state().context.clues.has("z6_lever_clue"), "L’examen de la pompe révèle un indice")
	var sheets: Dictionary = session.catalog().characters
	var medicine := Characters.skill_bonus(state().party[speaker], "medicine", sheets)
	for hero: Dictionary in state().party:
		expect(medicine >= Characters.skill_bonus(hero, "medicine", sheets), "Sans Chirurgien, le Supplicié choisit la meilleure Médecine")
	if not _choose_with_roll("z6_soothe", 20, speaker):
		return
	expect(state().context.tracks.z6_noise == 0, "Apaiser au calme ne rend pas le bruit négatif")
	if not _choose_with_roll("z6_stop_drive", 20, speaker) or not _choose_with_roll("z6_pull_free", 20, speaker):
		return
	expect(state().context.tracks.z6_release == 2 and state().context.tracks.z6_noise == 2, "La délivrance et le bruit progressent ensemble")
	if not _choose_with_roll("z6_amputate", 20, speaker):
		return
	expect(state().mode == "map" and state().flags.has("z6_pump_account"), "Délivrer le Supplicié et entendre son récit")
	expect(state().party[speaker].items.get("z6_supply_key", 0) == 1, "Le Supplicié confie la clé")
	expect(not dispatch("interact", {"option": "z6_trapped_man"}), "La rencontre résolue ne se rejoue pas")
	if not walk("east", 2) or not interact("z6_engines_to_supply") or not expect_room("z6_laboratory", "z6_supply"):
		return
	if not interact("z6_cache"):
		return
	speaker = state().context.actor
	if not command("choose", {"option": "z6_take_supplies"}, speaker):
		return
	expect(state().party[speaker].items.get("opium", 0) == 1, "Fouiller la réserve grillagée")
	if not interact("z6_supply_to_engines") or not walk("west", 7) or not interact("z6_engines_to_desk"):
		return
	if not walk("north", 3) or not interact("z6_to_benches") or not expect_room("z6_laboratory", "z6_benches"):
		return
	if not walk("south") or not walk("east", 3) or not interact("z6_first_journal") or not walk("east", 5) or not interact("z6_benches_to_gallery") or not expect_room("z6_laboratory", "z6_gallery"):
		return
	expect(state().mist.density > 0.9 and Mist.level_at(state().mist, [8, 2]) == Mist.HIDDEN, "La brume masque le Revenu éloigné")
	if not walk("east") or not interact("z6_returned_witness"):
		return
	speaker = state().context.actor
	expect(not dispatch("choose", {"option": "z6_ask_memory"}, (speaker + 1) % 3), "Seul l’interpellé peut répondre")
	if not command("choose", {"option": "z6_ask_memory"}, speaker) or not command("choose", {"option": "z6_compare_accounts"}, speaker):
		return
	expect(state().flags.has("z6_other_account"), "Comparer les deux récits de la nuit")
	if not walk("west", 2) or not interact("z6_gallery_to_benches") or not walk("west", 8) or not interact("z6_benches_to_desk"):
		return
	if walk("west") and walk("south") and walk("west", 2) and interact("z6_to_z7"):
		expect_room("z7_medusa_heart", "z7_room")

func _reach_laboratory() -> bool:
	return (reach_upper_city()
		and walk("north", 11) and interact("z1_inner_checkpoint")
		and _choose_with_roll("answer", 20) and command("choose", {"option": "submit"})
		and interact("z1_inner_door") and expect_room("z2_vat_gardens", "z2_room")
		and walk("east", 2) and interact("z2_to_z3") and expect_room("z3_passage", "z3_room")
		and walk("north") and interact("z3_to_z4") and expect_room("z4_undercity", "z4_room")
		and walk("west", 2) and interact("z4_to_z3") and expect_room("z3_passage", "z3_room")
		and walk("east", 2) and interact("z3_to_z5") and expect_room("z5_scientist_home", "z5_room")
		and walk("east", 2) and interact("z5_to_z6") and expect_room("z6_laboratory", "z6_room"))

func _choose_with_roll(option: String, face: int, actor: int = -1) -> bool:
	for seed_value in range(1000):
		if Dice.new(seed_value).die(20) == face:
			session._dice = Dice.new(seed_value)
			return command("choose", {"option": option}, actor)
	return expect(false, "Aucun dé déterministe pour " + option)
