extends SceneTree
## Harnais de capture R3 : pilote une vraie Session en mode carte et capture
## l'ecran d'exploration pre-cuit a la resolution exacte du repere (1842x1328).
## Usage (fenetre) : godot --path game --script res://tools_capture_explore.gd

const Session = preload("res://systems/session.gd")
const ExploreScreen = preload("res://ui/explore_screen.gd")

const OUT_DIR := "C:/Users/Pc/exodia/docs/art/review/"

var _session: Session
var _catalog: Dictionary
var _screen: Control
var _viewport: SubViewport
var _frames := 0


func _initialize() -> void:
	root.size = Vector2i(920, 664)
	_session = Session.new(true, 39)
	_session._save_path = ""
	_catalog = _session.catalog()
	for slot in range(3):
		var sheet: Dictionary = _catalog.characters.presets[slot].duplicate(true)
		sheet.bond = (slot + 1) % 3
		_session.dispatch({"type": "create", "actor": slot, "revision": _session.snapshot().revision, "sheet": sheet})
	_session.dispatch({"type": "start", "actor": 0, "revision": _session.snapshot().revision})
	# quelques pas pour un etat de marche reel
	for step in range(4):
		var snap: Dictionary = _session.snapshot()
		if snap.mode != "map":
			break
		_session.dispatch({"type": "move", "actor": snap.leader, "revision": snap.revision, "option": "north"})
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(1842, 1328)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_viewport)
	_screen = ExploreScreen.new()
	_viewport.add_child(_screen)
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.size = Vector2(1842, 1328)


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 2:
		_screen.show_snapshot(_session.snapshot(), _catalog)
		# quelques actions factices dans le panneau pour verifier la mise en page
		for label in ["Nord", "Sud", "Ouest", "Est", "Examiner la poterne"]:
			var b := Button.new()
			b.text = label
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			_screen.actions_container().add_child(b)
	elif _frames == 8:
		var image := _viewport.get_texture().get_image()
		image.save_png(OUT_DIR + "r3_exploration.png")
		print("capture : ", OUT_DIR + "r3_exploration.png")
		quit()
	return false
