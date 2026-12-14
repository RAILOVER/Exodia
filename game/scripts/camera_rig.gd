extends Node3D
## Third-person camera (behind the leader) with an isometric option.

enum Mode { THIRD_PERSON, ISOMETRIC }

const THIRD_PERSON_DISTANCE := 4.6
const THIRD_PERSON_HEIGHT := 3.1
const THIRD_PERSON_PITCH := -22.0
const CAMERA_MARGIN := 0.3
const HEAD_HEIGHT := 1.6
## Physics layer of the scenery; creatures live on other layers.
const WALL_MASK := 1
const ISO_PITCH := -35.264
const ISO_YAW := 45.0
const ISO_DISTANCE := 16.0
const ISO_SIZE := 13.0
const ROTATE_SPEED := 1.8
const FOLLOW_SPEED := 6.0
const REALIGN_SPEED := 1.2

var target: Node3D
var mode: Mode = Mode.THIRD_PERSON
## Scripted rotation used by the demo recording.
var auto_rotate := 0.0

var _camera: Camera3D
var _yaw := 0.0


func _ready() -> void:
	_camera = Camera3D.new()
	_camera.near = 0.2
	_camera.far = 120.0
	add_child(_camera)
	_camera.make_current()
	set_mode(mode)


func set_mode(new_mode: Mode) -> void:
	mode = new_mode
	if mode == Mode.ISOMETRIC:
		_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		_camera.size = ISO_SIZE
		_yaw = deg_to_rad(ISO_YAW)
	else:
		_camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		_camera.fov = 55.0
		if target:
			_yaw = target.facing_yaw() + PI
	_update_camera(1.0)


func toggle_mode() -> void:
	set_mode(Mode.ISOMETRIC if mode == Mode.THIRD_PERSON else Mode.THIRD_PERSON)


func _process(delta: float) -> void:
	if target == null:
		return
	var turn := Input.get_axis("camera_left", "camera_right") + auto_rotate
	if mode == Mode.THIRD_PERSON:
		_yaw -= turn * ROTATE_SPEED * delta
		# Drift back behind the leader while they walk, so we keep seeing their back.
		# Only when walking away from the camera: strafing must not steer the view.
		var forward := -Vector3(sin(_yaw), 0.0, cos(_yaw))
		var walking_forward: bool = target.velocity.length() > 0.5 \
				and target.velocity.normalized().dot(forward) > 0.7
		if walking_forward and absf(turn) < 0.01:
			_yaw = lerp_angle(_yaw, target.facing_yaw() + PI, REALIGN_SPEED * delta)
	else:
		_yaw -= turn * ROTATE_SPEED * delta
	target.view_yaw = _yaw
	_update_camera(clampf(FOLLOW_SPEED * delta, 0.0, 1.0))


func _update_camera(weight: float) -> void:
	if target == null:
		return
	global_position = global_position.lerp(target.global_position, weight)
	var back := Vector3(sin(_yaw), 0.0, cos(_yaw))
	if mode == Mode.ISOMETRIC:
		var pitch := deg_to_rad(ISO_PITCH)
		_camera.position = (back * cos(pitch) + Vector3.UP * -sin(pitch)) * ISO_DISTANCE + Vector3.UP
		_camera.look_at(global_position + Vector3.UP, Vector3.UP)
	else:
		var offset := back * THIRD_PERSON_DISTANCE + Vector3.UP * THIRD_PERSON_HEIGHT
		_camera.global_position = _clear_position(global_position + offset)
		_camera.rotation = Vector3(deg_to_rad(THIRD_PERSON_PITCH), _yaw, 0.0)


## Pulls `wanted` back toward the leader's head until no wall is in between.
func _clear_position(wanted: Vector3) -> Vector3:
	var head := global_position + Vector3.UP * HEAD_HEIGHT
	var query := PhysicsRayQueryParameters3D.create(head, wanted, WALL_MASK)
	if target is CollisionObject3D:
		query.exclude = [target.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return wanted
	var free_length: float = maxf(head.distance_to(hit.position) - CAMERA_MARGIN, 0.0)
	return head + head.direction_to(wanted) * free_length
