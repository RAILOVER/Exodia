extends SceneTree
## Harnais de capture R2 : pilote une vraie Session jusqu'au combat contre la
## Sentinelle, affiche l'écran de combat pré-cuit et sauvegarde des captures PNG.
## Usage (fenêtré, pas headless) : godot --path game --script res://tools_capture_battle.gd

const Session = preload("res://systems/session.gd")
const BattleScreen = preload("res://ui/battle_screen.gd")

const OUT_DIR := "C:/Users/Pc/exodia/docs/art/review/"

var _session: Session
var _catalog: Dictionary
var _screen: Control
var _frames := 0


func _initialize() -> void:
	root.size = Vector2i(1842, 1280)
	root.move_to_center()
	_session = Session.new(true, 39)
	_session._save_path = ""
	_catalog = _session.catalog()
	for slot in range(3):
		var sheet: Dictionary = _catalog.characters.presets[slot].duplicate(true)
		sheet.bond = (slot + 1) % 3
		_session.dispatch({"type": "create", "actor": slot, "revision": _session.snapshot().revision, "sheet": sheet})
	_session.dispatch({"type": "start", "actor": 0, "revision": _session.snapshot().revision})
	for step in range(30):
		var snap: Dictionary = _session.snapshot()
		if snap.mode == "combat":
			break
		_session.dispatch({"type": "move", "actor": snap.leader, "revision": snap.revision, "option": "north"})
	var final: Dictionary = _session.snapshot()
	print("mode apres marche : ", final.mode, " — ennemi : ", final.context.get("id", "?") if final.mode == "combat" else "-")
	_screen = BattleScreen.new()
	root.add_child(_screen)
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.show_snapshot(final, _catalog)
	var diag := FileAccess.open("C:/Users/Pc/capture_diag.txt", FileAccess.WRITE)
	diag.store_line("mode=" + str(final.mode))
	diag.store_line("party_size=" + str(final.get("party", []).size()))
	if final.mode == "combat":
		diag.store_line("order=" + str(final.context.order) + " index=" + str(final.context.index))
		diag.store_line("hero0=" + str(final.party[0].get("name", "?")) + " hp=" + str(final.party[0].get("hp", "?")))
	diag.store_line("cmd_children=" + str(_screen._cmd_list.get_child_count()))
	diag.store_line("card0_children=" + str(_screen._cards[0].get_child_count()))
	diag.store_line("screen_visible=" + str(_screen.visible))
	diag.close()


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 2:
		_screen.show_snapshot(_session.snapshot(), _catalog)
	elif _frames == 8:
		_capture("r2_combat")
	elif _frames == 9:
		_screen._open_submenu("attack")
	elif _frames == 16:
		_capture("r2_combat_targeting")
		print("captures terminees")
		quit()
	return false


func _capture(name: String) -> void:
	var image := root.get_viewport().get_texture().get_image()
	image.save_png(OUT_DIR + name + ".png")
	print("capture : ", OUT_DIR + name + ".png")
