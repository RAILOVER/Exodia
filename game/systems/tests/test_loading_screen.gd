extends SceneTree
## Ouroboros : présent en autoload, API sans blocage en headless, écran titre illustré.

const LoadingScreen = preload("res://ui/loading/loading_screen.gd")
const TitleScreen = preload("res://ui/title/title_screen.tscn")

var _checks := 0
var _failures := 0
var _calls := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	await process_frame
	var loader := LoadingScreen.find(self)
	_expect(loader != null, "the Loader autoload exists")
	if loader != null:
		_expect(not loader.visible, "hidden at start")
		LoadingScreen.show_screen(self, "indice")
		_expect(loader.visible and loader._ring.texture != null and loader._hint.text == "indice",
			"show displays the ouroboros and the hint")
		var turned: float = loader._ring.rotation
		loader._process(1.0)
		_expect(loader._ring.rotation != turned, "the ouroboros turns")
		LoadingScreen.hide_screen(self)
		_expect(not loader.visible, "hide removes it")
		LoadingScreen.run(self, func() -> void: _calls += 1)
		_expect(_calls == 1 and not loader.visible, "headless run acts at once")
		LoadingScreen.flash(self)
		_expect(not loader.visible, "headless flash leaves no screen")
		# couverture complète, telle qu'à l'écran
		loader.cover(func() -> void: _calls += 1)
		_expect(loader.visible and loader.is_busy() and _calls == 1, "the screen covers before acting")
		loader.close()
		_expect(loader.visible, "a busy screen cannot be closed early")
		for frame in 3:
			await process_frame
		_expect(_calls == 2 and not loader.is_busy() and not loader.visible, "the action runs, then the screen leaves")

	var title: Control = TitleScreen.instantiate()
	root.add_child(title)
	for art: TextureRect in [title._emblem, title._wordmark, title._jester]:
		_expect(art.texture != null, "title art is loaded")
	title._settings._values.reduced_flicker = false
	title._elapsed = title.JESTER_DELAY + title.JESTER_CROSSING / 2.0
	title._move_jester()
	_expect(title._jester.visible, "the jester shadow crosses")
	title._elapsed = title.JESTER_DELAY + title.JESTER_CROSSING + 1.0
	title._move_jester()
	_expect(not title._jester.visible, "then disappears")
	_expect(title.find_children("*", "Label", true, false).all(func(label: Label) -> bool:
		return not label.text.contains("#") and not label.text.contains("tombe")), "no text banner or slogan")
	title.queue_free()

	print("%d assertions, %d failures — test_loading_screen.gd" % [_checks, _failures])
	quit(int(_failures > 0))

func _expect(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("FAIL: " + label)
