// Mask pass: draws a sprite as a flat glyph-class value (red channel) in the
// Mask viewport. Fully transparent texels are skipped so silhouettes stay exact.
shader_type canvas_item;
render_mode unshaded;

uniform float class_value = 0.0;

void fragment() {
	if (texture(TEXTURE, UV).a < 0.5) {
		discard;
	}
	COLOR = vec4(class_value, 0.0, 0.0, 1.0);
}
