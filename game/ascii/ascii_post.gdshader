// Full-screen ASCII conversion.
// Input: the 3D scene rendered at one texel per fine cell (see ascii_view.gd).
// RGB is the lit colour, alpha carries the glyph class written by
// ascii_mask.gdshader (1.0 = environment, 0.8 characters, 0.6 monsters,
// 0.4 light/fire, 0.2 corruption, 0.0 = nothing rendered).
shader_type canvas_item;

const float LEVELS = 16.0;
const float RAMPS = 5.0;

uniform sampler2D scene_tex : filter_linear, repeat_disable;
uniform sampler2D glyph_atlas : filter_linear_mipmap, repeat_disable;
// Fine grid size in cells (= scene_tex size in texels).
uniform vec2 grid = vec2(240.0, 135.0);
// Screen pixels per fine cell, used to pick the atlas mip level.
uniform float cell_px = 8.0;
// Environment cells are this many fine cells wide.
uniform float coarse_factor = 2.0;
uniform float exposure = 1.5;
// Extra exposure for tagged classes (characters, monsters, light, corruption).
uniform float entity_boost = 2.2;
uniform float gamma = 1.0;
// Below this luminance a cell stays black.
uniform float black_point = 0.035;
// Per-cell random offset on the glyph level (mixes glyphs of similar weight).
uniform float jitter = 1.2;
// Lowest brightness a visible glyph is drawn with (keeps dark areas readable).
uniform float color_floor = 0.4;
uniform float saturation = 1.1;
// Soft light bleeding behind the glyphs around bright cells.
uniform float halo_strength = 0.55;
uniform float halo_threshold = 0.45;
uniform float halo_radius = 2.5;
// 1.0 shows the raw 3D render (debug).
uniform float bypass = 0.0;

float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float glyph_class(float a) {
	if (a > 0.9 || a < 0.1) {
		return 0.0;
	}
	return clamp(floor((1.0 - a) * 5.0 + 0.5), 0.0, RAMPS - 1.0);
}

// Average of the environment texels of a coarse cell, so that a character or
// a flame overlapping the cell does not tint the scenery glyph.
vec4 environment_average(vec2 coarse_cell) {
	ivec2 origin = ivec2(coarse_cell * coarse_factor);
	int n = int(coarse_factor);
	vec4 acc = vec4(0.0);
	for (int y = 0; y < n; y++) {
		for (int x = 0; x < n; x++) {
			vec4 t = texelFetch(scene_tex, origin + ivec2(x, y), 0);
			if (glyph_class(t.a) < 0.5) {
				acc += vec4(t.rgb, 1.0);
			}
		}
	}
	return vec4(acc.rgb / max(acc.a, 1.0), 1.0);
}

vec3 halo(vec2 uv) {
	vec2 px = halo_radius / grid;
	vec3 acc = vec3(0.0);
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.785398;
		float r = (i % 2 == 0) ? 1.0 : 0.6;
		vec3 c = texture(scene_tex, uv + vec2(cos(a), sin(a)) * px * r).rgb;
		acc += max(c - halo_threshold, 0.0);
	}
	acc += max(texture(scene_tex, uv).rgb - halo_threshold, 0.0) * 2.0;
	return acc / 10.0;
}

void fragment() {
	vec2 fine = UV * grid;
	vec2 fine_cell = floor(fine);
	vec4 s = texture(scene_tex, (fine_cell + 0.5) / grid);
	float cls = glyph_class(s.a);
	vec2 cell = fine_cell;
	vec2 cell_uv = fract(fine);
	float px = cell_px;
	if (cls < 0.5) {
		vec2 coarse = fine / coarse_factor;
		cell = floor(coarse);
		cell_uv = fract(coarse);
		px = cell_px * coarse_factor;
		s = environment_average(cell);
	}

	vec3 c = s.rgb;
	float peak = max(c.r, max(c.g, c.b));
	float luma = dot(c, vec3(0.299, 0.587, 0.114));
	float gain = exposure * (cls > 0.5 ? entity_boost : 1.0);
	float lum = pow(clamp(mix(luma, peak, 0.6) * gain, 0.0, 1.0), gamma);

	float level = 0.0;
	if (lum > black_point) {
		level = lum * (LEVELS - 1.0) + (hash(cell + cls * 17.0) - 0.5) * jitter;
		level = clamp(floor(level + 0.5), 1.0, LEVELS - 1.0);
	}
	vec2 atlas_uv = (vec2(level, cls) + cell_uv) / vec2(LEVELS, RAMPS);
	float atlas_cell_px = float(textureSize(glyph_atlas, 0).y) / RAMPS;
	float glyph = textureLod(glyph_atlas, atlas_uv, max(log2(atlas_cell_px / px), 0.0)).r;

	vec3 hue = c / max(peak, 0.0001);
	hue = mix(vec3(dot(hue, vec3(0.299, 0.587, 0.114))), hue, saturation);
	vec3 col = clamp(hue, 0.0, 1.0) * mix(color_floor, 1.0, lum) * glyph;
	col += halo(UV) * halo_strength;

	vec3 raw = texture(scene_tex, UV).rgb;
	COLOR = vec4(mix(col, raw, bypass), 1.0);
}
