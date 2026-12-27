extends "res://ui/menus/menu_overlay.gd"

signal resumed
signal return_to_title_requested
signal quit_requested
signal saved_to_slot(slot_index: int)

const InventoryMenu = preload("res://ui/menus/inventory_menu.gd")
const CharacterSheetMenu = preload("res://ui/menus/character_sheet_menu.gd")
const JournalMenu = preload("res://ui/menus/journal_menu.gd")
const BestiaryMenu = preload("res://ui/menus/bestiary_menu.gd")
const OptionsMenu = preload("res://ui/menus/options_menu.gd")
const SaveLoadMenu = preload("res://ui/menus/save_load_menu.gd")

var state: Dictionary = {}
var inventory_actions: Callable
var allow_local_save := true
var at_camp := false:
	set(available):
		at_camp = available
		if menu != null:
			menu.set_entry_enabled(5, allow_local_save and available)
		if _camp_notice != null:
			_camp_notice.visible = not allow_local_save or not available
var play_time_sec := 0

var menu: MenuList
var _child: Control
var _camp_notice: Label


func _frame_width() -> float:
	return 510.0


func _frame_height() -> float:
	return 550.0


func _build() -> void:
	make_sections("Pause", "")
	menu = MenuList.new()
	menu.font_size = 19
	menu.set_entries(["Reprendre", "Inventaire", "Cordée", "Journal", "Options",
		"Sauvegarder", "Bestiaire", "Titre", "Quitter"],
		["attack", "item", "humanism", "journal", "settings", "save", "bestiary", "map", "quit"])
	menu.set_entry_enabled(5, allow_local_save and at_camp)
	menu.activated.connect(_activate)
	body.add_child(menu)
	watch_focus(menu, false)
	var notice := "Sauvegarde possible uniquement à un feu de camp." if allow_local_save \
		else "En co-op, utilisez un feu de camp pour sauvegarder la partie chez l’hôte."
	_camp_notice = make_label(notice, Style.GREY, 15)
	_camp_notice.visible = not allow_local_save or not at_camp
	body.add_child(_camp_notice)
	footer.hide()


func _activate(index: int) -> void:
	match index:
		0:
			resumed.emit()
		1:
			open_inventory()
		2:
			var screen := CharacterSheetMenu.new()
			screen.state = state
			_open(screen)
		3:
			var screen := JournalMenu.new()
			screen.state = state
			_open(screen)
		4:
			_open(OptionsMenu.new())
		5:
			if allow_local_save and at_camp:
				var screen := SaveLoadMenu.new()
				screen.mode = "save"
				screen.at_camp = true
				screen.state = state
				screen.play_time_sec = play_time_sec
				screen.slot_saved.connect(saved_to_slot.emit)
				_open(screen)
		6:
			var screen := BestiaryMenu.new()
			screen.state = state
			_open(screen)
		7:
			return_to_title_requested.emit()
		8:
			quit_requested.emit()


func update_state(snapshot: Dictionary) -> void:
	state = snapshot
	if _child is InventoryMenu:
		_child.refresh(snapshot)


func open_inventory() -> void:
	if _child != null:
		return
	var screen := InventoryMenu.new()
	screen.state = state
	screen.party_actions = inventory_actions
	_open(screen)


func _open(screen: Control) -> void:
	_child = screen
	frame.hide()
	shade.hide()
	screen.closed.connect(_close_child)
	add_child(screen)


func _close_child() -> void:
	if _child == null:
		return
	_child.hide()
	_child.queue_free()
	_child = null
	frame.show()
	shade.show()
	restore_focus()


func _back() -> void:
	if _child != null:
		_child._back()
	else:
		Style.play_cue(self, "ui_back")
		resumed.emit()
