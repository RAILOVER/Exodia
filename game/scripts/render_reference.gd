extends Node
## Rendering reference scene: castle gate, animated leader seen from behind,
## torches and one monster, all converted to coloured ASCII glyphs.
##
## Run with `-- --demo` to play a scripted walk (used to record the video).

const PLAYER_SCRIPT := preload("res://scripts/player.gd")
const MONSTER_SCRIPT := preload("res://scripts/monster.gd")
const CAMERA_SCRIPT := preload("res://scripts/camera_rig.gd")
const LEVEL_SCRIPT := preload("res://scripts/castle_gate.gd")
const DEMO_SCRIPT := preload("res://scripts/demo_autopilot.gd")

const KEYS := {
	"move_forward": [KEY_W, KEY_UP],
	"move_back": [KEY_S, KEY_DOWN],
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"camera_left": [KEY_Q],
	"camera_right": [KEY_E],
	"run": [KEY_SHIFT],
	"attack": [KEY_SPACE],
	"toggle_camera": [KEY_C],
	"toggle_ascii": [KEY_F1],
	"toggle_help": [KEY_H],
	"cells_smaller": [KEY_PAGEUP],
	"cells_larger": [KEY_PAGEDOWN],
}

@onready var ascii: AsciiView = $AsciiView
@onready var help: Label = $Hud/Help
@onready var stats: Label = $Hud/Stats

var player: CharacterBody3D
var camera_rig: Node3D


func _ready() -> void:
	_register_keys()
	var world := ascii.world
	world.add_child(_make_environment())

	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-55.0, -30.0, 0.0)
	moon.light_color = Color(0.45, 0.5, 0.8)
	moon.light_energy = 0.5
	world.add_child(moon)

	var level := Node3D.new()
	level.name = "CastleGate"
	level.set_script(LEVEL_SCRIPT)
	world.add_child(level)

	player = CharacterBody3D.new()
	player.name = "Leader"
	player.set_script(PLAYER_SCRIPT)
	player.position = Vector3(0.0, 0.0, 11.0)
	player.rotation.y = 0.0
	world.add_child(player)
	player.get_child(1).rotation.y = PI  # face the gate

	var monster := CharacterBody3D.new()
	monster.name = "Monster"
	monster.set_script(MONSTER_SCRIPT)
	monster.position = Vector3(1.0, 0.0, -9.0)
	monster.target = player
	world.add_child(monster)

	camera_rig = Node3D.new()
	camera_rig.name = "CameraRig"
	camera_rig.set_script(CAMERA_SCRIPT)
	camera_rig.target = player
	world.add_child(camera_rig)
	camera_rig.global_position = player.global_position
	camera_rig.set_mode(camera_rig.mode)

	if "--demo" in OS.get_cmdline_user_args():
		var demo := Node.new()
		demo.set_script(DEMO_SCRIPT)
		demo.scene = self
		add_child(demo)


func _process(_delta: float) -> void:
	stats.text = "%d i/s   grille %d x %d   %s" % [
		Engine.get_frames_per_second(), ascii.world.size.x, ascii.world.size.y,
		"isométrique" if camera_rig.mode == camera_rig.Mode.ISOMETRIC else "troisième personne",
	]


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_camera"):
		camera_rig.toggle_mode()
	elif event.is_action_pressed("toggle_ascii"):
		ascii.ascii_enabled = not ascii.ascii_enabled
	elif event.is_action_pressed("toggle_help"):
		help.visible = not help.visible
	elif event.is_action_pressed("cells_smaller"):
		ascii.rows += 15
	elif event.is_action_pressed("cells_larger"):
		ascii.rows -= 15


func _make_environment() -> WorldEnvironment:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color.BLACK
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.22, 0.25, 0.4)
	environment.ambient_light_energy = 0.6
	environment.fog_enabled = true
	environment.fog_light_color = Color.BLACK
	environment.fog_density = 0.02
	var node := WorldEnvironment.new()
	node.environment = environment
	return node


func _register_keys() -> void:
	for action in KEYS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for key in KEYS[action]:
			var event := InputEventKey.new()
			# Physical keys: WASD positions, so ZQSD on a French keyboard.
			event.physical_keycode = key
			InputMap.action_add_event(action, event)
