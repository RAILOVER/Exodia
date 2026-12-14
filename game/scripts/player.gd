extends CharacterBody3D
## Keyboard-driven party leader, seen from behind. Movement is relative to the
## active camera; the model turns to face the direction it walks in.

const MODEL := preload("res://assets/models/kaykit_adventurers/Rogue_Hooded.glb")
const WALK_SPEED := 2.6
const RUN_SPEED := 5.2
const TURN_SPEED := 10.0
const HIDDEN_ITEMS := ["1H_Crossbow", "2H_Crossbow", "Throwable", "Knife_Offhand"]

## Set by the camera rig: yaw of the view, in radians.
var view_yaw := 0.0
## Scripted input used by the demo recording (zero when a human plays).
var auto_move := Vector2.ZERO
var auto_run := false

var _model: Node3D
var _animation: AnimationPlayer
var _attacking := false


func _ready() -> void:
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.45
	capsule.height = 2.0
	shape.shape = capsule
	shape.position.y = 1.0
	add_child(shape)

	_model = MODEL.instantiate()
	add_child(_model)
	for item in HIDDEN_ITEMS:
		var node := _model.find_child(item, true, false)
		if node:
			node.visible = false
	_animation = _model.get_node("AnimationPlayer")
	_animation.animation_finished.connect(_on_animation_finished)
	for clip in ["Idle", "Walking_A", "Running_A"]:
		_animation.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	AsciiView.tag(_model, AsciiView.GlyphClass.CHARACTER)

	# Faint personal light so the hero always reads against the dark.
	var lantern := OmniLight3D.new()
	lantern.position = Vector3(0.0, 2.4, 0.3)
	lantern.light_color = Color(0.75, 0.8, 1.0)
	lantern.light_energy = 1.6
	lantern.omni_range = 6.0
	add_child(lantern)
	_play("Idle")


func _physics_process(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back") + auto_move
	input = input.limit_length(1.0)
	var running := Input.is_action_pressed("run") or auto_run
	if Input.is_action_just_pressed("attack"):
		attack()

	var direction := Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, view_yaw)
	if _attacking:
		direction = Vector3.ZERO
	var speed := RUN_SPEED if running else WALK_SPEED
	velocity = direction * speed
	move_and_slide()

	if direction.length() > 0.05:
		var target_yaw := atan2(direction.x, direction.z)
		_model.rotation.y = lerp_angle(_model.rotation.y, target_yaw, TURN_SPEED * delta)
		_play("Running_A" if running else "Walking_A")
	elif not _attacking:
		_play("Idle")


func attack() -> void:
	if _attacking:
		return
	_attacking = true
	_animation.play("1H_Melee_Attack_Slice_Diagonal", 0.1)


func facing_yaw() -> float:
	return _model.rotation.y


func _play(clip: String) -> void:
	if _animation.current_animation != clip:
		_animation.play(clip, 0.2)


func _on_animation_finished(_clip: StringName) -> void:
	_attacking = false
