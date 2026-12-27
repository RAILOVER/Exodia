extends "res://ui/menus/menu_overlay.gd"

const Catalog = preload("res://systems/items.gd")

const ITEMS := {
	"torch": ["Torche", "Éclairage"], "ration": ["Ration", "Provisions"], "lantern": ["Lanterne", "Éclairage"],
	"oil": ["Fiole d’huile", "Éclairage"], "bandage": ["Bandage", "Soins"], "potion": ["Potion", "Soins"],
	"coins": ["Pièces", "Monnaie"], "scrap": ["Ferraille", "Matériaux"],
	"key": ["Clé", "Objet de quête"], "quest_item": ["Objet de quête", "Objet de quête"],
	"postern_key": ["Clé de la poterne", "Objet de quête"],
	"z9_key_mold": ["Empreinte de la Clef Ancienne", "Objet de quête"],
	"z6_supply_key": ["Clé de la réserve", "Objet de quête"],
	"dagger": ["Dague", "Arme"], "bolts": ["Carreaux", "Munitions"], "opium": ["Opium", "Objet"],
	"insignia": ["Insigne", "Effets personnels"], "prayer_book": ["Livre de prières", "Effets personnels"],
	"lockpicks": ["Crochets de serrurier", "Outils"], "notebook": ["Carnet", "Effets personnels"],
	"signet": ["Chevalière", "Effets personnels"], "snare": ["Collet", "Outils"],
	"hood": ["Cagoule", "Effets personnels"], "flute": ["Flûte", "Effets personnels"],
}

var state: Dictionary = {}
var party_actions: Callable
var _items: VBoxContainer
var _detail_name: Label
var _detail_art: TextureRect
var _detail_description: Label
var _back_button: Button


func _build() -> void:
	make_sections("Inventaire", "", false)
	var layout := HBoxContainer.new()
	layout.add_theme_constant_override("separation", 12)
	layout.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(layout)
	var list_panel := make_panel(layout)
	var list_scroll := ScrollContainer.new()
	list_scroll.follow_focus = true
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list_panel.add_child(list_scroll)
	_items = VBoxContainer.new()
	_items.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_scroll.add_child(_items)
	var detail := make_panel(layout, Style.DIM)
	_detail_art = Hud.art("", Vector2(0, 172))
	detail.add_child(_detail_art)
	_detail_name = make_label("—", Style.BONE, 26)
	detail.add_child(_detail_name)
	_detail_description = make_label("", Style.BONE, 17)
	detail.add_child(_detail_description)
	refresh(state)
	_back_button = make_back_button()


func refresh(snapshot: Dictionary) -> void:
	state = snapshot
	var focused := get_viewport().gui_get_focus_owner()
	var restore := focused == null or is_ancestor_of(focused)
	clear_focus_chain()
	for child in _items.get_children():
		_items.remove_child(child)
		child.queue_free()
	_detail_name.text = "—"
	_detail_art.texture = null
	_detail_description.text = ""
	var party: Array = state.get("party", [])
	var shared := _normalize(state.get("inventory", state.get("items", {})))
	if shared.is_empty():
		for hero: Dictionary in party:
			for item: Dictionary in _normalize(hero.get("inventory", hero.get("items", {}))).values():
				if item.id in ["torch", "ration"] or item.category == "Objet de quête":
					if not shared.has(item.id):
						shared[item.id] = item.duplicate()
					else:
						shared[item.id].count += item.count
	_add_group(_items, "RÉSERVES DE LA CORDÉE", shared)
	for index in party.size():
		var hero: Dictionary = party[index]
		_add_group(_items, str(hero.get("name", "Envoyé %d" % (index + 1))),
			_normalize(hero.get("inventory", hero.get("items", {}))), hero)
		if party_actions.is_valid():
			var actions := HFlowContainer.new()
			_items.add_child(actions)
			party_actions.call(hero, actions)
			for button: Node in actions.get_children():
				if button is Button:
					watch_focus(button, false)
	if is_instance_valid(_back_button):
		watch_focus(_back_button, false)
		if restore and is_visible_in_tree():
			restore_focus()


func _add_group(column: VBoxContainer, title: String, items: Dictionary, hero := {}) -> void:
	column.add_child(make_label(title, Style.GREY, 16))
	if hero.has("hp_max") and hero.has("humanism_max"):
		column.add_child(Hud.stats(hero, 42, 23))
	if items.is_empty():
		column.add_child(make_label("—", Style.GREY, 15))
	var slots := HFlowContainer.new()
	column.add_child(slots)
	for item: Dictionary in items.values():
		var action := _show_item.bind(item)
		var button := make_button(slots, "×%d" % item.count, action)
		button.custom_minimum_size = Vector2(74, 50)
		Hud.button(button, Hud.item(item.id), item.name, 36)
		button.focus_entered.connect(action)
	column.add_child(HSeparator.new())


func _show_item(item: Dictionary) -> void:
	_detail_name.text = item.name
	_detail_art.texture = Hud.texture(Hud.item(item.id))
	_detail_description.text = item.description


static func _normalize(inventory: Variant) -> Dictionary:
	var entries: Array = []
	if inventory is Dictionary:
		for id: String in inventory:
			var entry: Variant = inventory[id]
			if entry is Dictionary:
				var copy: Dictionary = entry.duplicate()
				copy["id"] = id
				entries.append(copy)
			else:
				entries.append({"id": id, "count": entry})
	elif inventory is Array:
		entries = inventory
	var result: Dictionary = {}
	for entry: Variant in entries:
		var item: Dictionary = entry if entry is Dictionary else {"id": str(entry)}
		var id := str(item.get("id", item.get("name", "")))
		var quantity := int(item.get("count", item.get("quantity", 1)))
		if id.is_empty() or quantity <= 0:
			continue
		if result.has(id):
			result[id].count += quantity
			continue
		var category := "Objet de quête" if id.contains("key") or item.get("quest", false) else "Objet"
		var known: Dictionary = Catalog.definition(id)
		var defaults: Array = ITEMS.get(id, [known.get("name", "Objet non identifié"), known.get("category", category)])
		result[id] = {"id": id, "name": item.get("name", defaults[0]), "category": defaults[1],
			"count": quantity, "description": item.get("description", known.get("description", ""))}
	return result
