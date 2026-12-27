extends CanvasLayer
## Écran de chargement : l'ouroboros qui tourne. Autoload « Loader » ; on
## l'appelle par les fonctions statiques, qui ne font rien sans l'autoload.

const NODE_NAME := "Loader"
const RING_PATH := "res://assets/baked/branding/ouroboros.png"
const GREY := Color(0.47, 0.455, 0.424)
const REDUCED_FLICKER_META := &"exodia_reduced_flicker"
const MIN_VISIBLE := 0.7
const FADE := 0.2
const STEPS_PER_TURN := 48
const TURN_SECONDS := 4.0

var _screen: Control
var _ring: TextureRect
var _hint: Label
var _tween: Tween
var _elapsed := 0.0
var _shown_at := 0
var _busy := false


static func find(tree: SceneTree) -> CanvasLayer:
	return tree.root.get_node_or_null(NODE_NAME) as CanvasLayer


static func is_covering(tree: SceneTree) -> bool:
	var loader := find(tree)
	return loader != null and loader.visible


static func show_screen(tree: SceneTree, hint := "") -> void:
	var loader := find(tree)
	if loader != null:
		loader.open(hint)


static func hide_screen(tree: SceneTree) -> void:
	var loader := find(tree)
	if loader != null:
		loader.close()


## Pour une opération déjà faite (sauvegarde, chargement, changement de zone).
static func flash(tree: SceneTree) -> void:
	show_screen(tree)
	hide_screen(tree)


## Affiche l'ouroboros, exécute `action` une fois l'écran dessiné, puis se retire.
## Sans affichage (tests), l'action est immédiate.
static func run(tree: SceneTree, action: Callable, hint := "") -> void:
	var loader := find(tree)
	if loader == null or DisplayServer.get_name() == "headless" or loader.is_busy():
		action.call()
		return
	loader.cover(action, hint)


static func change_scene(tree: SceneTree, path: String) -> void:
	run(tree, tree.change_scene_to_file.bind(path))


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_screen = Control.new()
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_screen)

	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(black)

	_ring = TextureRect.new()
	_ring.texture = load(RING_PATH)
	_ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ring.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_ring.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(_ring)

	_hint = Label.new()
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_color_override("font_color", GREY)
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(_hint)

	visible = false
	set_process(false)
	set_process_input(false)


func is_busy() -> bool:
	return _busy


func open(hint := "") -> void:
	if _tween != null:
		_tween.kill()
	_hint.text = hint
	_screen.modulate.a = 1.0
	_screen.mouse_filter = Control.MOUSE_FILTER_STOP
	if not visible:
		_shown_at = Time.get_ticks_msec()
	visible = true
	set_process(true)
	set_process_input(true)
	_animate(0.0)


func close() -> void:
	if not visible or _busy:
		return
	if DisplayServer.get_name() == "headless":
		_finish()
		return
	if _tween != null:
		_tween.kill()
	var remaining := MIN_VISIBLE - (Time.get_ticks_msec() - _shown_at) / 1000.0
	_tween = create_tween().set_ignore_time_scale(true)
	_tween.tween_interval(maxf(0.0, remaining))
	_tween.tween_property(_screen, "modulate:a", 0.0, FADE)
	_tween.tween_callback(_finish)


func cover(action: Callable, hint := "") -> void:
	open(hint)
	_busy = true
	# deux images : l'anneau est à l'écran avant le blocage du chargement
	await get_tree().process_frame
	await get_tree().process_frame
	if action.is_valid():
		action.call()
	_busy = false
	close()


func _finish() -> void:
	visible = false
	set_process(false)
	set_process_input(false)


func _input(_event: InputEvent) -> void:
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_animate(delta)


func _animate(delta: float) -> void:
	_elapsed += delta
	var view := _screen.get_viewport_rect().size
	var side := roundf(minf(view.x, view.y) * 0.42)
	_ring.size = Vector2(side, side)
	_ring.position = ((view - _ring.size) / 2.0).round()
	_ring.pivot_offset = _ring.size / 2.0
	var step := floorf(_elapsed / TURN_SECONDS * STEPS_PER_TURN)
	_ring.rotation = step * TAU / STEPS_PER_TURN
	var pulse := 0.0 if get_tree().root.get_meta(REDUCED_FLICKER_META, false) else sin(_elapsed * 3.0)
	_ring.scale = Vector2.ONE * (1.0 + pulse * 0.025)
	var light := 0.92 + pulse * 0.08
	_ring.modulate = Color(light, light, light)
	_hint.add_theme_font_size_override("font_size", maxi(9, int(view.y / 60.0)))
	_hint.position = Vector2(0, _ring.position.y + side + view.y * 0.05)
	_hint.size = Vector2(view.x, view.y * 0.04)
