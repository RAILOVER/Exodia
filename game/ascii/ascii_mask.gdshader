// Mask pass: draws a sprite as a flat glyph-class value (red channel) in the
// Mask viewport. Green is 1 for sprites that are not tiles (props, figures):
// tile patterns are not drawn over them. Fully transparent texels are skipped
// so silhouettes stay exact.
shader_type canvas_item;
render_mode unshaded;

uniform float class_value = 0.0;
uniform float sprite_flag = 1.0;

void fragment() {
	if (texture(TEXTURE, UV).a < 0.5) {
		discard;
	}
	COLOR = vec4(class_value, sprite_flag, 0.0, 1.0);
}
