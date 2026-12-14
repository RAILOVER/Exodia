// Overlay pass that tags a mesh with its glyph class.
// It leaves the colour untouched and multiplies the framebuffer alpha by
// `class_alpha`; ascii_post.gdshader reads that alpha to pick the glyph ramp
// and the cell size. Set through AsciiView.tag(), never by hand.
shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, shadows_disabled, fog_disabled;

uniform float class_alpha : hint_range(0.0, 1.0) = 0.8;

void fragment() {
	ALBEDO = vec3(1.0);
	ALPHA = class_alpha;
}
