extends Node
## Scripted walk used to record the reference video (`-- --demo`).
## Each step: [duration in seconds, move (x, y), run, camera turn, action].

const STEPS := [
	[1.5, Vector2.ZERO, false, 0.0, ""],
	[3.4, Vector2(0, -1), false, 0.0, ""],
	[1.2, Vector2.ZERO, false, 0.35, ""],
	[1.2, Vector2.ZERO, false, -0.35, ""],
	[2.4, Vector2(0, -1), false, 0.0, ""],
	[1.6, Vector2(0, -1), true, 0.0, ""],
	[1.0, Vector2.ZERO, false, 0.0, ""],
	[1.2, Vector2.ZERO, false, 0.0, "attack"],
	[2.5, Vector2.ZERO, false, 0.0, "camera"],
	[2.5, Vector2(-1, 0), false, 0.0, ""],
	[2.0, Vector2(1, 1), false, 0.0, ""],
	[1.5, Vector2.ZERO, false, 0.0, "camera"],
	[1.5, Vector2.ZERO, false, 0.0, "raw"],
	[2.5, Vector2.ZERO, false, 0.0, "raw"],
	[0.1, Vector2.ZERO, false, 0.0, "quit"],
]

var scene: Node

var _index := -1
var _left := 0.0


func _process(delta: float) -> void:
	_left -= delta
	if _left > 0.0:
		return
	_index += 1
	if _index >= STEPS.size():
		return
	var step: Array = STEPS[_index]
	_left = step[0]
	scene.player.auto_move = step[1]
	scene.player.auto_run = step[2]
	scene.camera_rig.auto_rotate = step[3]
	match step[4]:
		"attack":
			scene.player.attack()
		"camera":
			scene.camera_rig.toggle_mode()
		"raw":
			scene.ascii.ascii_enabled = not scene.ascii.ascii_enabled
		"quit":
			get_tree().quit()
