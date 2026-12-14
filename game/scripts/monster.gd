extends CharacterBody3D
## Reference monster: wakes up, stalks the player slowly, stops at arm's length.
## Tagged MONSTER (own glyph ramp), red emissive eyes and a blood-red light.

const MODEL := preload("res://assets/models/kaykit_skeletons/Skeleton_Warrior.glb")
const SPEED := 1.1
const WAKE_DISTANCE := 13.0
const STOP_DISTANCE := 2.4
const MONSTER_LAYER := 2

var target: Node3D

var _model: Node3D
var _animation: AnimationPlayer
var _awake := false
var _busy := false


func _ready() -> void:
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.45
	capsule.height = 2.0
	shape.shape = capsule
	shape.position.y = 1.0
	add_child(shape)
	# Own layer: walls stop the monster, but it never blocks the leader's way
	# (no combat in this rendering reference) nor the camera ray.
	collision_layer = MONSTER_LAYER

	_model = MODEL.instantiate()
	add_child(_model)
	_animation = _model.get_node("AnimationPlayer")
	_animation.animation_finished.connect(func(_clip: StringName) -> void: _busy = false)
	for clip in ["Idle", "Walking_D_Skeletons"]:
		_animation.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	AsciiView.tag(_model, AsciiView.GlyphClass.MONSTER)

	var eyes := _model.find_child("Skeleton_Warrior_Eyes", true, false) as MeshInstance3D
	if eyes:
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.albedo_color = Color(1.0, 0.05, 0.05)
		eyes.material_override = glow

	var blood_light := OmniLight3D.new()
	blood_light.position = Vector3(0.0, 1.6, 0.6)
	blood_light.light_color = Color(1.0, 0.06, 0.04)
	blood_light.light_energy = 2.2
	blood_light.omni_range = 6.0
	add_child(blood_light)
	_animation.play("Skeletons_Inactive_Floor_Pose")


func _physics_process(delta: float) -> void:
	if target == null or _busy:
		return
	var offset := target.global_position - global_position
	offset.y = 0.0
	var distance := offset.length()
	if not _awake:
		if distance < WAKE_DISTANCE:
			_awake = true
			_busy = true
			_animation.play("Skeletons_Awaken_Floor")
		return
	rotation.y = lerp_angle(rotation.y, atan2(offset.x, offset.z), 4.0 * delta)
	if distance > STOP_DISTANCE:
		velocity = offset.normalized() * SPEED
		move_and_slide()
		_play("Walking_D_Skeletons")
	else:
		_busy = true
		_animation.play("Taunt", 0.2)


func _play(clip: String) -> void:
	if _animation.current_animation != clip:
		_animation.play(clip, 0.3)
