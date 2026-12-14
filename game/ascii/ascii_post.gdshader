// Full-screen ASCII conversion of the 2D world.
// scene_tex: the lit 2D world, one texel per glyph cell (World viewport).
// mask_tex: glyph class per cell in the red channel (Mask viewport, see
// ascii_mask.gdshader): 0 environment, 1/8 characters, 2/8 monsters,
// 3/8 light and fire, 4/8 corruption.
shader_type canvas_item;

const float LEVELS = 16.0;
const float ROWS = 6.0;  // 5 glyph ramps + 1 row of edge glyphs
const float EDGE_ROW = 5.0;

uniform sampler2D scene_tex : filter_nearest, repeat_disable;
uniform sampler2D mask_tex : filter_nearest, repeat_disable;
uniform sampler2D glyph_atlas : filter_linear_mipmap, repeat_disable;
uniform vec2 grid = vec2(214.0, 120.0);
// Screen pixels per cell, used to pick the atlas mip level.
uniform float cell_px = 6.0;
uniform float exposure = 2.2;
// Extra exposure for characters and monsters: silhouettes read as white/grey.
uniform float entity_boost = 2.0;
// Lowest glyph level of a character or monster cell: silhouettes stay dense.
uniform float entity_floor = 0.55;
uniform float black_point = 0.1;
// Contrast curve of the scenery: dark areas fall to black, lit areas keep detail.
uniform float environment_gamma = 1.5;
uniform float jitter = 1.2;
uniform float color_floor = 0.5;
// Saturation per class: environment, characters, monsters, light, corruption.
uniform vec4 class_saturation = vec4(0.35, 0.12, 0.08, 1.25);
uniform float corruption_saturation = 1.0;
// Red hues (blood, the monster's eyes) keep their colour in the environment.
uniform float blood_keep = 1.0;
// Edge glyphs: silhouette (class change) and strong luminance steps.
uniform float silhouette_edges = 1.0;
uniform float scenery_edge_threshold = 0.9;
uniform float halo_strength = 0.5;
uniform float halo_threshold = 0.42;
uniform float halo_radius = 2.5;
// 0 = black, 1 = image (scene transitions).
uniform float fade = 1.0;
// 1 = raw world, 2 = class mask (debug views).
uniform int debug_view = 0;

float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float cls_at(ivec2 c) {
	return floor(texelFetch(mask_tex, clamp(c, ivec2(0), ivec2(grid) - 1), 0).r * 8.0 + 0.5);
}

float entity_at(ivec2 c) {
	float k = cls_at(c);
	return (k > 0.5 && k < 2.5) ? 1.0 : 0.0;
}

float luma_at(ivec2 c) {
	vec3 t = texelFetch(scene_tex, clamp(c, ivec2(0), ivec2(grid) - 1), 0).rgb;
	return dot(t, vec3(0.299, 0.587, 0.114));
}

// Sobel gradient of a per-cell field (mode 0: entity mask, 1: luminance).
vec2 sobel(ivec2 c, int mode) {
	float v[9];
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			ivec2 p = c + ivec2(x, y);
			v[(y + 1) * 3 + x + 1] = mode == 0 ? entity_at(p) : luma_at(p);
		}
	}
	float gx = (v[2] + 2.0 * v[5] + v[8]) - (v[0] + 2.0 * v[3] + v[6]);
	float gy = (v[6] + 2.0 * v[7] + v[8]) - (v[0] + 2.0 * v[1] + v[2]);
	return vec2(gx, gy);
}

vec3 halo(vec2 uv) {
	vec2 px = halo_radius / grid;
	vec3 acc = vec3(0.0);
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.785398;
		float r = (i % 2 == 0) ? 1.0 : 0.6;
		acc += max(texture(scene_tex, uv + vec2(cos(a), sin(a)) * px * r).rgb - halo_threshold, 0.0);
	}
	acc += max(texture(scene_tex, uv).rgb - halo_threshold, 0.0) * 2.0;
	return acc / 10.0;
}

float glyph(float level, float row, vec2 cell_uv) {
	vec2 atlas_uv = (vec2(level, row) + cell_uv) / vec2(LEVELS, ROWS);
	float atlas_cell_px = float(textureSize(glyph_atlas, 0).y) / ROWS;
	float ink = textureLod(glyph_atlas, atlas_uv, max(log2(atlas_cell_px / cell_px) - 0.7, 0.0)).r;
	return smoothstep(0.08, 0.55, ink);
}

void fragment() {
	vec2 fine = UV * grid;
	ivec2 cell = ivec2(floor(fine));
	vec2 cell_uv = fract(fine);
	vec3 c = texelFetch(scene_tex, cell, 0).rgb;
	float cls = cls_at(cell);
	bool entity = cls > 0.5 && cls < 2.5;

	float peak = max(c.r, max(c.g, c.b));
	float luma = dot(c, vec3(0.299, 0.587, 0.114));
	float gain = exposure * (entity ? entity_boost : 1.0);
	float lum = clamp(mix(luma, peak, 0.5) * gain, 0.0, 1.0);
	if (entity) {
		lum = mix(entity_floor, 1.0, lum);
	} else {
		lum = pow(lum, environment_gamma);
	}

	float level = 0.0;
	float row = cls;
	if (lum > black_point) {
		level = lum * (LEVELS - 1.0) + (hash(vec2(cell) + cls * 17.0) - 0.5) * jitter;
		level = clamp(floor(level + 0.5), 1.0, LEVELS - 1.0);
	}

	// Oriented glyphs on silhouettes and on strong steps of the scenery.
	vec2 g = vec2(0.0);
	if (entity && silhouette_edges > 0.5) {
		g = sobel(cell, 0);
		if (length(g) < 2.5) {
			g = vec2(0.0);
		}
	} else if (cls < 0.5 && lum > black_point) {
		g = sobel(cell, 1);
		if (length(g) < scenery_edge_threshold) {
			g = vec2(0.0);
		}
	}
	if (g != vec2(0.0)) {
		float bin = mod(floor(atan(g.y, g.x) / 0.785398 + 0.5), 4.0);
		row = EDGE_ROW;
		level = bin + 1.0;
		lum = max(lum, entity ? 0.75 : lum);
	}
	float ink = glyph(level, row, cell_uv);

	float sat = cls < 0.5 ? class_saturation.x : cls < 1.5 ? class_saturation.y : cls < 2.5 ? class_saturation.z : cls < 3.5 ? class_saturation.w : corruption_saturation;
	vec3 hue = c / max(peak, 0.0001);
	float redness = clamp((c.r - max(c.g, c.b)) / max(peak, 0.0001), 0.0, 1.0);
	sat = mix(sat, max(sat, 1.1), smoothstep(0.45, 0.8, redness) * blood_keep);
	hue = mix(vec3(dot(hue, vec3(0.299, 0.587, 0.114))), hue, sat);
	vec3 col = clamp(hue, 0.0, 1.0) * mix(color_floor, 1.0, lum) * ink;
	col += halo(UV) * halo_strength;
	col *= fade;

	if (debug_view == 1) {
		col = texture(scene_tex, UV).rgb;
	} else if (debug_view == 2) {
		col = vec3(cls / 4.0, entity ? 1.0 : 0.0, luma);
	}
	COLOR = vec4(col, 1.0);
}
