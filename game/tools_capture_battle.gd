extends SceneTree
## Harnais de capture R2 : pilote une vraie Session jusqu'au combat contre la
## Sentinelle, affiche l'écran de combat pré-cuit à la résolution exacte de la
## maquette (1842x1580, via un SubViewport) et sauvegarde des captures PNG.
## Usage (fenêtré) : godot --path game --script res://tools_capture_battle.gd -- <dossier de sortie>

const Session = preload("res://systems/session.gd")
const BattleScreen = preload("res://ui/battle_screen.gd")

const REF := Vector2i(1842, 1580)

var _out_dir := ProjectSettings.globalize_path("res://../docs/art/review")
var _session: Session
var _catalog: Dictionary
var _screen: Control
var _viewport: SubViewport
var _frames := 0
var _figures: Array[TextureRect] = []
var _figure_captures := ["monstre", "heros_0", "heros_1", "heros_2"]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		_out_dir = args[0]
	root.size = Vector2i(920, 790)
	_session = Session.new(true, 7)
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


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 2:
		_screen.show_snapshot(_session.snapshot(), _catalog)
		_figures.append(_screen._monster)
		_figures.append_array(_screen._heroes)
	elif _frames == 8:
		_capture("r2_combat")
	elif _frames == 9:
		_screen._open_submenu("attack")
	elif _frames == 16:
		_capture("r2_combat_targeting")
		_screen._target_panel.hide()
		_screen._target_title.hide()
		_screen._target_line.hide()
	if _frames >= 17 and _frames < 29:
		var index := floori((_frames - 17) / 3.0)
		match (_frames - 17) % 3:
			0:
				for i in range(_figures.size()):
					_figures[i].visible = i == index
			2:
				_capture("r2_" + _figure_captures[index])
	elif _frames == 29:
		print("captures terminees")
		quit()
	return false


func _capture(name: String) -> void:
	var image := _viewport.get_texture().get_image()
	var path := _out_dir.path_join(name + ".png")
	var status := image.save_png(path)
	if status != OK:
		push_error("Échec de la capture : " + path)
		quit(1)
	else:
		print("capture : ", path)
