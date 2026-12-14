// Bake pass: writes the camera-space normal as a colour (2D normal map).
shader_type spatial;
render_mode unshaded;

void fragment() {
	vec3 n = normalize(NORMAL);
	ALBEDO = vec3(n.x, n.y, n.z) * 0.5 + 0.5;
}
