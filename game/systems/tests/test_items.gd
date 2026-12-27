extends "res://systems/tests/zone_test_base.gd"

const Items = preload("res://systems/items.gd")
const ZoneCatalog = preload("res://systems/zone_catalog.gd")

func run_zone() -> void:
	var catalog: Dictionary = Items.catalog()
	expect(catalog.size() >= 40, "au moins 40 objets")
	for id: String in catalog:
		var item: Dictionary = catalog[id]
		expect(item.rarity in ["common", "rare", "unique", "legendary"], id + " rareté")
		expect(not item.effect.is_empty() and not str(item.name).is_empty(), id + " effet et nom")
	var placed: Dictionary = {}
	for zone_id: String in ZoneCatalog.directories("res://data/zones"):
		var zone: Dictionary = ZoneCatalog.read_dictionary("res://data/zones/%s/zone.json" % zone_id)
		for room: Dictionary in zone.rooms.values():
			for event: Dictionary in room.events:
				if event.has("pickup"):
					expect(catalog.has(event.pickup), event.id + " référence un objet connu")
					expect(not placed.has(event.pickup), event.id + " objet unique dans le monde")
					placed[event.pickup] = true
	expect(not placed.is_empty(), "des objets sont placés")

	spawn_solo(3)
	var hero: Dictionary = session._state.party[0]
	var ac: int = hero.ac
	var weapon: String = hero.weapon
	var shield: bool = hero.shield
	hero.shield = false
	hero.secondary = ""
	ac = hero.ac
	for id: String in ["it_padded_coat", "it_piston_maul", "it_gauze_roll", "it_control_chip", "it_birthday_candle"]:
		hero.items[id] = 1
	expect(dispatch("use", {"option": "it_padded_coat"}, 0), "équipe le gambison")
	expect(hero.ac == ac + 1 and hero.items.get("it_padded_coat", 0) == 0, "CA du gambison")
	expect(dispatch("use", {"option": "unequip:torso"}, 0), "range le gambison")
	expect(hero.ac == ac and hero.items.it_padded_coat == 1, "CA rendue")
	expect(dispatch("use", {"option": "it_piston_maul"}, 0), "équipe la masse")
	expect(hero.weapon == "it_piston_maul" and session._data.characters.weapons.has(hero.weapon), "arme connue")
	expect(dispatch("use", {"option": "unequip:weapon"}, 0), "range la masse")
	expect(hero.weapon == weapon, "arme d'origine rendue")
	hero.hp = 1
	expect(dispatch("use", {"option": "it_gauze_roll"}, 0), "soigne")
	expect(hero.hp > 1 and hero.items.get("it_gauze_roll", 0) == 0, "objet consommé")
	expect(not dispatch("use", {"option": "it_gauze_roll"}, 0), "plus de stock")
	var maximum: int = hero.humanism_max
	expect(dispatch("use", {"option": "it_control_chip"}, 0), "greffe la puce")
	var grafted: int = hero.humanism_max
	expect(grafted < maximum and Items.bonus(hero, "skills", "athletics") == 5, "puissance contre Humanisme")
	dispatch("use", {"option": "unequip:trinket"}, 0)
	dispatch("use", {"option": "it_control_chip"}, 0)
	expect(hero.humanism_max == grafted, "la greffe n'est payée qu'une fois")
	hero.humanism = hero.humanism_max - 10
	var humanity: int = hero.humanism
	expect(dispatch("use", {"option": "it_birthday_candle"}, 0), "contemple la bougie")
	expect(hero.humanism > humanity and hero.items.it_birthday_candle == 1, "souvenir gardé")
	expect(not dispatch("use", {"option": "it_birthday_candle"}, 0), "souvenir une seule fois")

	var event: Dictionary = {"pickup": "it_tin_eye", "fragment": "test_pickup_taken"}
	expect(Items.pickup(session, 0, event) and hero.items.it_tin_eye == 1, "ramassage")
	expect(not Items.pickup(session, 0, event) and hero.items.it_tin_eye == 1, "une seule fois")
