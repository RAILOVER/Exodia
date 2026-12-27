extends "res://ui/menus/menu_overlay.gd"

signal slot_selected(slot_index: int, data: Dictionary)
signal slot_saved(slot_index: int)

const Slots = preload("res://ui/menus/save_slots.gd")

var mode := "load"
var at_camp := false
var state: Dictionary = {}
var play_time_sec := 0
var slots: Slots

var _message: Label
var _pending_slot := 0


func _build() -> void:
	if slots == null:
		slots = Slots.new()
	_refresh()


func _refresh(preferred_slot := 0, notice := "") -> void:
	clear_focus_chain()
	for child: Node in content.get_children():
		content.remove_child(child)
		child.queue_free()
	make_sections("Sauvegarder" if mode == "save" else "Charger", "FEUX DE CAMP   /   3 EMPLACEMENTS")
	_message = make_label(notice, Style.BONE, 16)
	if mode == "save" and not at_camp:
		_message.text = "Sauvegarde possible uniquement à un feu de camp."
	if not _message.text.is_empty():
		body.add_child(_message)
	else:
		_message.hide()
		body.add_child(_message)
	for record: Dictionary in slots.list_slots(mode == "load"):
		_add_slot(record, preferred_slot)
	make_back_button()
	restore_focus()


func _add_slot(record: Dictionary, preferred_slot: int) -> void:
	var slot_index: int = record.slot
	var card := make_panel(body, Style.DIM)
	var header := HBoxContainer.new()
	card.add_child(header)
	var label := "DERNIER FEU · SAUVEGARDE AUTOMATIQUE" if slot_index == Slots.AUTOMATIC_SLOT \
		else "EMPLACEMENT %d" % slot_index
	header.add_child(make_label(label, Style.GREY, 15))
	if not record.empty:
		var timestamp := str(record.saved_at).get_slice(".", 0).replace("T", " · ")
		header.add_child(make_label(timestamp + " UTC", Style.GREY, 15))
	var summary := "— Emplacement vide —" if record.empty else "%s    /    %s" % [
		record.zone_name, Slots.format_play_time(record.play_time_sec)]
	card.add_child(make_label(summary, Style.BONE, 20))
	if not record.empty:
		var party := HBoxContainer.new()
		party.add_theme_constant_override("separation", 12)
		card.add_child(party)
		for hero: Dictionary in record.party:
			var member := HBoxContainer.new()
			member.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			party.add_child(member)
			member.add_child(make_portrait(hero.portrait_index, Vector2(40, 46), Style.RED if hero.dead else Color.WHITE))
			member.add_child(make_label("%s\n%d / %d PV%s" % [hero.name, hero.hp, hero.max_hp, " · MORT" if hero.dead else ""],
				Style.RED if hero.dead else Style.BONE, 15))
	var actions := HBoxContainer.new()
	card.add_child(actions)
	if _pending_slot == slot_index:
		actions.add_child(make_label("Supprimer définitivement cet emplacement ?", Style.RED, 16))
		var cancel := make_button(actions, "Annuler", _cancel_delete)
		Hud.button(cancel, "flee", "Annuler", 22)
		set_first_focus(cancel)
		Hud.button(make_button(actions, "Supprimer", _delete_slot.bind(slot_index)), "quit", "Supprimer", 22)
		return
	var choose := make_button(actions, "Sauvegarder" if mode == "save" else "Charger", _choose.bind(record))
	Hud.button(choose, "save", choose.text, 22)
	choose.disabled = not at_camp if mode == "save" else record.empty
	if preferred_slot == slot_index and not choose.disabled:
		set_first_focus(choose)
	if not record.empty:
		Hud.button(make_button(actions, "Supprimer…", _confirm_delete.bind(slot_index)), "quit", "Supprimer…", 22)


func _choose(record: Dictionary) -> void:
	var slot_index: int = record.slot
	if mode == "load" and not record.empty:
		slot_selected.emit(slot_index, record)
	elif mode == "save" and at_camp:
		if slots.save_slot(slot_index, state, play_time_sec):
			_refresh(slot_index, "Emplacement %d sauvegardé." % slot_index)
			slot_saved.emit(slot_index)
		else:
			_refresh(slot_index, "Impossible de sauvegarder cet emplacement.")


func _confirm_delete(slot_index: int) -> void:
	_pending_slot = slot_index
	_refresh()


func _cancel_delete() -> void:
	var slot_index := _pending_slot
	_pending_slot = 0
	_refresh(slot_index)


func _delete_slot(slot_index: int) -> void:
	_pending_slot = 0
	var deleted := slots.delete_slot(slot_index)
	_refresh(slot_index, "Emplacement supprimé." if deleted else "Impossible de supprimer cet emplacement.")


func _back() -> void:
	if _pending_slot != 0:
		Style.play_cue(self, "ui_back")
		_cancel_delete()
	else:
		super._back()
