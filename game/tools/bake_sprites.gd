extends SceneTree
## Offline tool: renders free 3D models (CC0) into 2D sprite sheets + normal maps.
## The game itself never loads a 3D scene; it only uses the PNG files written here.
##
## Usage (from game/, needs a display):
##   godot --path . --script tools/bake_sprites.gd [-- <job name>]
##
## Sheet layout: one row per direction (down, left, right, up for 4 directions),
## clips side by side, `frames` columns per clip.

const SRC := "res://art_source/models/"
const OUT := "res://assets/sprites/"
const ANIMATIONS := SRC + "quaternius_animations/UAL1_Standard.glb"
const NORMAL_SHADER := preload("res://tools/bake_normal.gdshader")

const RANGER := "quaternius_outfits/Male_Ranger.gltf"
const RANGER_F := "quaternius_outfits/Female_Ranger.gltf"
const PEASANT := "quaternius_outfits/Male_Peasant.gltf"
const BODY := "quaternius_base/Superhero_Male_FullBody.gltf"

const MAP_CLIPS := [["Walk", 8], ["Idle", 4]]
const BATTLE_CLIPS := [["Sword_Idle", 4], ["Sword_Attack", 6], ["Hit_Chest", 3]]
## Yaw of the model for each sheet row: facing down, left, right, up.
const FOUR_WAYS := [0.0, -90.0, 90.0, 180.0]

## name, model, frame size, camera pitch, yaws, clips, metres shown vertically, monster?
const JOBS := [
	["leader_map", RANGER, Vector2i(48, 64), -35.0, FOUR_WAYS, MAP_CLIPS, 2.35, false],
	["companion_a_map", RANGER_F, Vector2i(48, 64), -35.0, FOUR_WAYS, MAP_CLIPS, 2.35, false],
	["companion_b_map", PEASANT, Vector2i(48, 64), -35.0, FOUR_WAYS, MAP_CLIPS, 2.35, false],
	["leader_battle", RANGER, Vector2i(128, 160), -12.0, [180.0], BATTLE_CLIPS, 2.3, false],
	["companion_a_battle", RANGER_F, Vector2i(128, 160), -12.0, [180.0], BATTLE_CLIPS, 2.3, false],
	["companion_b_battle", PEASANT, Vector2i(128, 160), -12.0, [180.0], BATTLE_CLIPS, 2.3, false],
	["monster_map", BODY, Vector2i(64, 88), -35.0, FOUR_WAYS, [["Crouch_Fwd", 8], ["Crouch_Idle", 4]], 3.2, true],
	["monster_battle", BODY, Vector2i(224, 288), 8.0, [0.0], [["Idle", 6], ["Punch_Cross", 6], ["Hit_Chest", 3]], 3.6, true],
]

## Bone name -> scale, applied after each pose (the monster is a stretched human).
const MONSTER_BONES := {
	"spine_02": Vector3(0.82, 1.18, 0.82),
	"neck_01": Vector3(0.9, 2.1, 0.9),
	"Head": Vector3(0.95, 0.62, 0.95),
	"upperarm_l": Vector3(0.75, 1.5, 0.75),
	"upperarm_r": Vector3(0.75, 1.5, 0.75),
	"lowerarm_l": Vector3(0.7, 1.55, 0.7),
	"lowerarm_r": Vector3(0.7, 1.55, 0.7),
	"hand_l": Vector3(1.5, 1.25, 1.5),
	"hand_r": Vector3(1.5, 1.25, 1.5),
	"thigh_l": Vector3(0.78, 1.12, 0.78),
	"thigh_r": Vector3(0.78, 1.12, 0.78),
}


func _initialize() -> void:
	var only := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for job in JOBS:
		if only.is_empty() or job[0] in only:
			await _bake(job)
	quit()


func _bake(job: Array) -> void:
	var frame: Vector2i = job[2]
	var yaws: Array = job[4]
	var clips: Array = job[5]
	var is_monster: bool = job[7]
	var scale := 4  # supersampling, reduced with a box filter at the end

	var viewport := SubViewport.new()
	viewport.size = frame * scale
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)

	var pivot := Node3D.new()
	viewport.add_child(pivot)
	var model: Node3D = load(SRC + job[1]).instantiate()
	pivot.add_child(model)
	var skeleton: Skeleton3D = model.find_child("Skeleton3D", true, false)
	var player := _add_animations(model)
	if is_monster:
		_dress_monster(model)

	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = job[6]
	var pitch := deg_to_rad(job[3])
	camera.position = Vector3(0.0, job[6] * 0.5 - 0.12, 0.0) + Vector3(0.0, -sin(pitch), cos(pitch)) * 10.0
	camera.rotation.x = pitch
	# Keep the feet at the bottom of the frame whatever the pitch.
	camera.position.y -= (job[6] * 0.5 - 0.12) * (1.0 - cos(pitch))
	viewport.add_child(camera)

	# Flat, soft lighting: the relief comes from the 2D lights and the normal map.
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color.WHITE
	environment.ambient_light_energy = 0.75
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	viewport.add_child(world_environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 25.0, 0.0)
	sun.light_energy = 0.55
	viewport.add_child(sun)

	var columns := 0
	for clip in clips:
		columns += clip[1]
	var sheet_size := Vector2i(columns * frame.x, yaws.size() * frame.y)
	var normal_material := ShaderMaterial.new()
	normal_material.shader = NORMAL_SHADER

	for pass_name in ["", "_n"]:
		var sheet := Image.create(sheet_size.x, sheet_size.y, false, Image.FORMAT_RGBA8)
		_set_override(model, normal_material if pass_name == "_n" else null)
		for row in yaws.size():
			pivot.rotation_degrees.y = yaws[row]
			var column := 0
			for clip in clips:
				var animation := player.get_animation(clip[0])
				player.play(clip[0])
				player.pause()
				for i in clip[1]:
					player.seek(animation.length * i / float(clip[1]), true)
					if is_monster:
						for bone in MONSTER_BONES:
							skeleton.set_bone_pose_scale(skeleton.find_bone(bone), MONSTER_BONES[bone])
					await process_frame
					await process_frame
					await RenderingServer.frame_post_draw
					var shot := viewport.get_texture().get_image()
					shot.convert(Image.FORMAT_RGBA8)
					shot.resize(frame.x, frame.y, Image.INTERPOLATE_BILINEAR if scale == 1 else Image.INTERPOLATE_LANCZOS)
					sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, frame), Vector2i(column * frame.x, row * frame.y))
					column += 1
		sheet.save_png(OUT + job[0] + pass_name + ".png")
	print("baked ", job[0], " ", sheet_size, " frame ", frame)
	viewport.queue_free()
	await process_frame


func _add_animations(model: Node3D) -> AnimationPlayer:
	var source: Node = load(ANIMATIONS).instantiate()
	var library: AnimationLibrary = source.find_child("AnimationPlayer", true, false).get_animation_library("")
	source.free()
	var player := AnimationPlayer.new()
	model.add_child(player)
	player.add_animation_library("", library)
	return player


func _dress_monster(model: Node3D) -> void:
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.78, 0.74, 0.7)
	skin.roughness = 1.0
	var eyes := StandardMaterial3D.new()
	eyes.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	eyes.albedo_color = Color(1.0, 0.05, 0.03)
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mesh.name == "Eyebrows":
			mesh.visible = false
		else:
			mesh.set_meta("bake_material", eyes if mesh.name == "Eyes" else skin)


func _set_override(model: Node3D, material: Material) -> void:
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = material if material else (mesh.get_meta("bake_material") if mesh.has_meta("bake_material") else null)
