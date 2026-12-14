extends Node3D
## Flickering torch: a warm omni light plus opaque flame particles tagged with
## the LIGHT glyph class (opaque so they can carry the class in the alpha mask).

var casts_shadow := false

var _light: OmniLight3D
var _base_energy := 3.5
var _time := 0.0
var _seed := 0.0


func build() -> void:
	_seed = position.x * 3.1 + position.z * 1.7
	_light = OmniLight3D.new()
	_light.position = Vector3(0.0, 0.9, 0.45)
	_light.light_color = Color(1.0, 0.55, 0.18)
	_light.light_energy = _base_energy
	_light.omni_range = 11.0
	_light.omni_attenuation = 1.4
	_light.shadow_enabled = casts_shadow
	add_child(_light)

	var flame_material := StandardMaterial3D.new()
	flame_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame_material.vertex_color_use_as_albedo = true
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * 0.16
	mesh.material = flame_material

	var flames := CPUParticles3D.new()
	flames.position = Vector3(0.0, 0.62, 0.38)
	flames.mesh = mesh
	flames.amount = 14
	flames.lifetime = 0.7
	flames.direction = Vector3.UP
	flames.spread = 18.0
	flames.gravity = Vector3(0.0, 1.2, 0.0)
	flames.initial_velocity_min = 0.5
	flames.initial_velocity_max = 1.1
	flames.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	flames.emission_sphere_radius = 0.12
	var scale_curve := Curve.new()
	scale_curve.add_point(Vector2(0.0, 1.0))
	scale_curve.add_point(Vector2(1.0, 0.15))
	flames.scale_amount_curve = scale_curve
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.9, 0.55))
	ramp.set_color(1, Color(0.9, 0.2, 0.05))
	flames.color_ramp = ramp
	flames.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flames)
	AsciiView.tag(flames, AsciiView.GlyphClass.LIGHT)


func _process(delta: float) -> void:
	if _light == null:
		return
	_time += delta
	var flicker := sin(_time * 11.0 + _seed) * 0.12 + sin(_time * 23.0 + _seed * 2.0) * 0.08
	_light.light_energy = _base_energy * (1.0 + flicker)
