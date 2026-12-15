extends SceneTree
## Harnais de capture R2 : pilote une vraie Session jusqu'au combat contre la
## Sentinelle, affiche l'écran de combat pré-cuit à la résolution exacte de la
## maquette (1842x1580, via un SubViewport) et sauvegarde des captures PNG.
## Usage (fenêtré, pas headless) : godot --path game --script res://tools_capture_battle.gd

const Session = preload("res://systems/session.gd")
const BattleScreen = preload("res://ui/battle_screen.gd")

const OUT_DIR := "C:/Users/Pc/exodia/docs/art/review/"
const REF := Vector2i(1842, 1580)

var _session: Session
var _catalog: Dictionary
var _screen: Control
var _viewport: SubViewport
var _frames := 0


func _initialize() -> void:
	root.size = Vector2i(920, 790)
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
	_viewport = SubViewport.new()
	_viewport.size = REF
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_viewport)
	_screen = BattleScreen.new()
	_viewport.add_child(_screen)
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.size = Vector2(REF)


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
	var image := _viewport.get_texture().get_image()
	image.save_png(OUT_DIR + name + ".png")
	print("capture : ", OUT_DIR + name + ".png")
