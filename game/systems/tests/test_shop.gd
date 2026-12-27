extends "res://systems/tests/zone_test_base.gd"

const Shop = preload("res://systems/shop.gd")
const Checks = preload("res://systems/checks.gd")
const GRAFTER := "merchant_z1_grafter"
const MEMORY := "z6_motive_read"

func run_zone() -> void:
	if not expect(spawn_solo(), "create party"): return
	_catalog_and_placement()
	_circus_shop()
	_purchase_and_use()
	_payments_and_checkpoint()
	_checks_and_combat()
	_collapse_and_grip()

func _shop(option: String, target: String = "", actor: int = 0) -> bool:
	return dispatch("shop", {"option": option, "target": target}, actor)

func _catalog_and_placement() -> void:
	var catalog := session.catalog()
	expect(catalog.merchants.size() >= 4 and catalog.implants.size() >= 15, "catalog sizes")
	var count := 0
	for room: Dictionary in catalog.rooms.values():
		for event: Dictionary in room.events:
			if not event.has("merchant"): continue
			count += 1
			expect(room.tiles[event.y][event.x] == "." and catalog.merchants[event.merchant].zone == room.zone,
				"merchant is in its own zone, on a floor tile")
			expect(ResourceLoader.exists(catalog.merchants[event.merchant].portrait), "portrait exists")
	expect(count >= 4, "merchant events are present")
	for implant: Dictionary in catalog.implants.values():
		expect(implant.use_humanism > 0 and ResourceLoader.exists(implant.icon), "each implant has a use price and art")

func _grafter() -> void:
	session._to_map()
	session._place("z1_upper_city", [8, 12])
	expect(interact("z1_merchant_grafter"), "open grafter from exploration")

func _circus_shop() -> void:
	session._place("z11_midway", [4, 4])
	expect(not dispatch("interact", {"option": "z11_merchant_jester_fence"}), "distant circus shop is unavailable")
	session._place("z11_midway")
	if not interact("z11_merchant_jester_fence"): return
	expect(state().mode == "shop" and state().context.merchant == "merchant_z11_jester_fence",
		"the fence opens the circus shop")
	expect(_shop("close") and state().mode == "map", "closing the circus shop returns to the midway")

func _purchase_and_use() -> void:
	_grafter()
	var hero: Dictionary = session._state.party[0]
	var optic: Dictionary = session._data.implants.medusa_optic
	var after := Shop.current_after_install(hero, optic)
	var maximum := Shop.maximum_after_install(hero, optic)
	var coins := int(hero.items.coins)
	expect(not _shop("buy", "not_real") and not _shop("buy", "medusa_optic", 1), "bad item and other actor rejected")
	expect(_shop("buy", "medusa_optic"), "buy optic for coins")
	expect(hero.items.coins == coins - 5 and hero.implants.eyes == "medusa_optic", "coins and slot updated")
	expect(hero.humanism == after and hero.humanism_max == maximum and hero.chrome == Shop.chrome_cost(hero, optic),
		"both install costs match the preview")
	expect(not _shop("buy", "medusa_optic"), "sold item cannot be bought twice")
	hero.items.bandage = 0
	expect(not _shop("buy", "chrome_ribs"), "insufficient items")
	hero.items.bandage = 1
	expect(_shop("buy", "chrome_ribs") and hero.items.bandage == 0, "buy ribs using inventory")
	expect(_shop("close"), "close shop")
	expect(not dispatch("use_implant", {"target": "piston_arm"}), "uninstalled power rejected")
	expect(dispatch("use_implant", {"target": "medusa_optic"}), "activate optic on map")
	expect(hero.humanism == Shop.current_after_install({"humanism": after, "humanism_max": maximum, "feat": hero.feat},
		session._data.implants.chrome_ribs) - 3, "use consumes the listed Humanism")
	expect(int(hero.implant_sight_until) > int(state().clock), "optic temporarily grants sight")

func _payments_and_checkpoint() -> void:
	session._place("z2_room", [5, 4])
	expect(dispatch("interact", {"option": "z2_merchant_harvester"}, 1), "second hero opens a different merchant")
	var hero: Dictionary = session._state.party[1]
	expect(_shop("buy", "vat_siphon", 1) and hero.injuries.left_arm == "lost", "pay with a limb")
	expect(_shop("close", "", 1), "close cuve shop")
	var old := int(hero.humanism)
	session._state.clock = 3
	session._state.dark_ticks = 0
	command("advance_clock")
	expect(hero.humanism == old - 1, "installed siphon drains at its interval")
	session._place("z6_room", [3, 2])
	expect(interact("z6_merchant_renegade"), "renegade interaction")
	expect(not _shop("buy", "exodia_relay"), "cannot invent an undiscovered memory")
	session._state.flags.z6_instruction_read = true
	session._state.flags.z6_exodia_read = true
	expect(not _shop("buy", "exodia_relay"), "cannot erase memories that gate the main route")
	session._state.flags[MEMORY] = true
	expect(_shop("buy", "exodia_relay"), "pay with discovered memory")
	var flags: Dictionary = session._state.flags
	expect(not flags.has(MEMORY) and flags.has("shop_forgot_" + MEMORY), "spent memory erased and not reclaimable")
	expect(flags.has("lock_pure_ending") and flags.has("ending_exodia_vessel"), "ending gate flags")
	expect(not Checks.available({"excludes_flag": "lock_pure_ending"}, session._state.party[0], flags), "human ending locked")
	expect(_shop("close"), "close laboratory shop")
	var saved := state()
	var loaded := Session.new(true, 31)
	expect(loaded._restore_checkpoint(JSON.parse_string(JSON.stringify(saved))), "checkpoint accepts JSON data")
	var restored: Dictionary = loaded.snapshot()
	for slot in range(3):
		for field: String in ["implants", "chrome", "humanism", "humanism_max", "injuries", "items"]:
			expect(restored.party[slot][field] == saved.party[slot][field], "checkpoint preserves " + field)
	expect(restored.flags == saved.flags, "checkpoint preserves flags, sales and memories")

func _checks_and_combat() -> void:
	if not expect(spawn_solo(), "fresh party for checks"): return
	_grafter()
	var merchant: Dictionary = session._data.merchants[GRAFTER]
	for verb: String in ["haggle", "threaten", "steal"]:
		merchant.checks[verb].dc = -100
	expect(_shop("talk", "haggle") and state().context.discount == 30, "haggle discount")
	expect(_shop("talk", "threaten") and state().context.discount == 50, "threat discount")
	var coins: int = state().party[0].items.coins
	expect(_shop("talk", "steal") and state().party[0].implants.eyes == "medusa_optic", "successful theft installs")
	expect(state().party[0].items.coins == coins, "theft does not pay coins")
	session._state.party[0].items.scrap = 1
	expect(_shop("buy", "piston_arm"), "discounted piston and scrap payment")
	expect(coins - int(state().party[0].items.coins) == 4, "discount rounds coin price up")
	expect(_shop("buy", "brass_larynx") and state().flags.has("implant_mercy_voice"), "mercy flag unlocked")
	var voice: Dictionary = session._data.encounters.z7_wire_vessel_talk.combat.acts.back()
	expect(Checks.available(voice, session._state.party[0], state().flags), "mercy act actually offered")
	expect(_shop("close"), "leave grafter")
	_grafter()
	expect(state().context.discount == 50 and not _shop("talk", "haggle"), "visit does not reset a check")
	expect(_shop("close"), "leave grafter again")
	session._place("z4_market", [6, 3])
	expect(interact("z4_merchant_broker"), "open broker")
	session._data.merchants.merchant_z4_broker.checks.steal.dc = 100
	expect(_shop("talk", "steal") and state().mode == "combat", "failed theft starts hidden combat")
	if state().mode != "combat": return
	var combat: Dictionary = session._state.context
	expect(combat.id == Shop.enemy_id("merchant_z4_broker"), "fight uses merchant enemy")
	combat.order = [0, 1, 2, 3]
	combat.index = 1
	expect(not dispatch("use_implant", {"target": "piston_arm"}), "cannot activate out of turn")
	combat.index = 0
	var before: int = state().party[0].humanism
	expect(dispatch("use_implant", {"target": "piston_arm"}), "activate piston in combat")
	expect(session._shop.combat_bonuses(session._state.party[0]).damage_bonus == 7, "paid activation provides damage")
	expect(state().party[0].humanism == before - 4, "combat activation charges the hero")
	session._combat._damage(1000, "torso", 0)
	expect(state().mode == "map" and state().party[0].humanism == before - 6, "real kill drains killer's Humanism")
	expect(not dispatch("interact", {"option": "z4_merchant_broker"}), "hostile merchant does not reopen")

func _collapse_and_grip() -> void:
	if not expect(spawn_solo(), "fresh party for machine threshold"): return
	_grafter()
	var hero: Dictionary = session._state.party[0]
	hero.chrome = 97
	session._humanism(0, 0)
	expect(_shop("buy", "medusa_optic") and state().context.pending.unanimous, "zero maximum requires approval")
	expect(_shop("confirm", "medusa_optic") and _shop("confirm", "medusa_optic", 1), "first two votes")
	expect(state().mode == "shop" and not _shop("confirm", "medusa_optic", 1), "repeat votes cannot approve")
	expect(_shop("confirm", "medusa_optic", 2) and state().mode == "defeat", "machine collapse ends run")
	expect(state().context.cause == "humanism_collapse", "machine collapse reported")
	if not expect(spawn_solo(), "fresh party for current Humanism"): return
	_grafter()
	hero = session._state.party[0]
	hero.humanism = 13
	expect(_shop("buy", "medusa_optic") and hero.implants.is_empty(), "sub-25 install requires confirmation")
	expect(_shop("confirm", "medusa_optic") and _shop("close"), "confirm risky purchase")
	hero.humanism = 3
	expect(dispatch("use_implant", {"target": "medusa_optic"}), "power can cost remaining current Humanism")
	expect(state().mode == "map" and hero.tier == "grip" and hero.humanism == 0,
		"current Humanism reaches Grip, not machine defeat")
