extends "res://ui/menus/menu_overlay.gd"


func _frame_width() -> float:
	return 680.0


func _frame_height() -> float:
	return 560.0


func _build() -> void:
	make_sections("Crédits", "EXODIA   /   ALPHA")
	_credit("JEU & DIRECTION ARTISTIQUE", "Exodia  ·  RAILOVER")
	_credit("AUDIO  /  CC0", "Juhani Junkala (SubspaceAudio), yd, Tsorthan Grove, vitalezzz, Kenney.\nSources et attributions complètes : game/audio/CREDITS.md.")
	_credit("POLICE  /  SIL OFL", "JetBrains Mono  ·  JetBrains")
	_credit("MOTEUR", "Godot Engine 4.8  ·  Godot Engine et ses contributeurs")
	add_reading_back_button()


func _credit(role: String, copy: String) -> void:
	var panel := make_panel(body)
	panel.add_child(make_label(role, Style.GREY, 15))
	panel.add_child(make_label(copy))
