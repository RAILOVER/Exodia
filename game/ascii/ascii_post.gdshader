// Full-screen ASCII conversion of the 2D world.
// scene_tex: the lit 2D world, one texel per glyph cell (World viewport).
// mask_tex: glyph class per cell in the red channel (Mask viewport, see
// ascii_mask.gdshader): 0 environment, 1/8 characters, 2/8 monsters,
// 3/8 light and fire, 4/8 corruption. Green: a prop or figure covers the cell.
// material_map: one texel per map tile (AsciiView.TileMaterial in red, 0-255).
// Environment cells of a tile with a material draw its glyph pattern, anchored
// to world pixels, instead of the brightness ramp: each tile stays recognisable.
shader_type canvas_item;

const float LEVELS = 16.0;
const float ROWS = 8.0;  // 5 glyph ramps, 1 row of edge glyphs, 2 pattern rows
const float EDGE_ROW = 5.0;
const float PATTERN_ROW = 6.0;  // " .,:;'\"`_-=+|/\\#"
const float PATTERN_ROW_2 = 7.0;  // " %&*~o^v()[]IXHN"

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
// Monsters are pale with a cold red cast, the heroes stay white/grey.
uniform vec3 monster_tint = vec3(1.0, 0.7, 0.66);
// Red hues (blood, the monster's eyes) keep their colour in the environment.
uniform float blood_keep = 1.0;
// Edge glyphs: silhouette (class change) and strong luminance steps.
uniform float silhouette_edges = 1.0;
uniform float scenery_edge_threshold = 0.9;
uniform float halo_strength = 0.5;
uniform float halo_threshold = 0.42;
uniform float halo_radius = 2.5;
uniform sampler2D material_map : filter_nearest, repeat_disable;
uniform bool use_materials = false;
// World position of the World viewport's pixel (0, 0) and world pixels per cell.
uniform vec2 world_origin = vec2(0.0);
uniform float world_per_cell = 1.0;
uniform float tile_px = 32.0;
// Brightness of tile patterns: gain on the lit colour, cut-off to black.
uniform float pattern_gain = 2.4;
uniform float pattern_black = 0.06;
// Environment cells touching a figure stay empty: a dark outline around it.
uniform float entity_gap = 1.0;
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

bool sprite_at(ivec2 c) {
	return texelFetch(mask_tex, clamp(c, ivec2(0), ivec2(grid) - 1), 0).g > 0.5;
}

// True when the cell [x - hw, x + hw] crosses a line of a grid of `period`.
bool crosses(float x, float period, float hw) {
	return floor((x + hw) / period) != floor((x - hw) / period);
}

// Glyph of a tile pattern: (column, row, weight). Column 0 = empty cell.
vec3 tile_pattern(float m, vec2 wp, float hw, vec2 cell) {
	float h = hash(cell * 1.37 + m * 11.0);
	float h2 = hash(cell.yx * 2.11 + 5.0);
	if (m < 1.5) {
		// Paving: staggered 16 px slabs drawn by their joints.
		float row = floor(wp.y / 16.0);
		bool hz = crosses(wp.y, 16.0, hw);
		bool vt = crosses(wp.x + mod(row, 2.0) * 8.0, 16.0, hw);
		if (hz && vt) return vec3(11.0, PATTERN_ROW, 0.9);
		if (hz) return vec3(9.0, PATTERN_ROW, 0.9);
		if (vt) return vec3(12.0, PATTERN_ROW, 0.9);
		if (h < 0.12) return vec3(1.0, PATTERN_ROW, 0.5);
		if (h < 0.17) return vec3(2.0, PATTERN_ROW, 0.5);
		return vec3(0.0);
	} else if (m < 2.5) {
		// Grass: blades leaning both ways.
		if (h > 0.62) return vec3(0.0);
		float k = floor(h2 * 6.0);
		float col = k < 1.0 ? 13.0 : k < 2.0 ? 14.0 : k < 3.0 ? 2.0 : k < 4.0 ? 5.0 : k < 5.0 ? 6.0 : 13.0;
		return vec3(col, PATTERN_ROW, 0.75);
	} else if (m < 3.5) {
		// Dirt: sparse grains.
		if (h > 0.38) return vec3(0.0);
		float k = floor(h2 * 4.0);
		return k < 1.0 ? vec3(1.0, PATTERN_ROW, 0.6) : k < 2.0 ? vec3(3.0, PATTERN_ROW, 0.6) : k < 3.0 ? vec3(4.0, PATTERN_ROW_2, 0.6) : vec3(2.0, PATTERN_ROW, 0.6);
	} else if (m < 4.5) {
		// Brick wall face: staggered 16 x 8 px bricks.
		float row = floor(wp.y / 8.0);
		bool hz = crosses(wp.y, 8.0, hw);
		bool vt = crosses(wp.x + mod(row, 2.0) * 8.0, 16.0, hw);
		if (vt) return vec3(12.0, PATTERN_ROW, 0.85);
		if (hz) return vec3(8.0, PATTERN_ROW, 0.85);
		return vec3(10.0, PATTERN_ROW, 0.55);
	} else if (m < 5.5) {
		// Top of a wall: a dim hatch, a solid mass next to the walkable floor.
		return mod(cell.x + cell.y, 2.0) < 0.5 ? vec3(3.0, PATTERN_ROW, 0.45) : vec3(0.0);
	} else {
		// Wooden door: vertical planks and two iron bands.
		float v = fract(wp.y / tile_px) * tile_px;
		if (abs(v - 7.0) < hw || abs(v - 25.0) < hw) return vec3(10.0, PATTERN_ROW, 1.0);
		if (crosses(wp.x, 6.0, hw)) return vec3(12.0, PATTERN_ROW, 0.9);
		return vec3(3.0, PATTERN_ROW, 0.6);
	}
}

float entity_near(ivec2 c) {
	float k = 0.0;
	for (int i = 0; i < 4; i++) {
		ivec2 d = i == 0 ? ivec2(1, 0) : i == 1 ? ivec2(-1, 0) : i == 2 ? ivec2(0, 1) : ivec2(0, -1);
		float n = cls_at(c + d);
		k = max(k, (n > 0.5 && n < 2.5) ? 1.0 : 0.0);
	}
	return k;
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
	} else if (cls < 0.5 && lum > black_point && !(use_materials && !sprite_at(cell))) {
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
	// Tile patterns replace the ramp on bare tiles (no prop or figure on them).
	float tile_m = 0.0;
	if (use_materials && cls < 0.5 && !sprite_at(cell)) {
		vec2 wp = world_origin + (vec2(cell) + 0.5) * world_per_cell;
		ivec2 tile = ivec2(floor(wp / tile_px));
		ivec2 map_size = textureSize(material_map, 0);
		if (all(greaterThanEqual(tile, ivec2(0))) && all(lessThan(tile, map_size))) {
			tile_m = floor(texelFetch(material_map, tile, 0).r * 255.0 + 0.5);
		}
		if (tile_m > 0.5) {
			// Brighter glyphs on world-anchored cells: hash the world cell, not the screen cell.
			vec3 p = tile_pattern(tile_m, wp, world_per_cell * 0.5, floor(wp / world_per_cell));
			float bright = clamp(mix(luma, peak, 0.5) * pattern_gain, 0.0, 1.0);
			lum = bright * p.z;
			level = (p.x > 0.5 && lum > pattern_black) ? p.x : 0.0;
			row = p.y;
		}
	}
	if (entity_gap > 0.5 && !entity && cls < 2.5 && entity_near(cell) > 0.5) {
		level = 0.0;
	}
	float ink = level > 0.5 ? glyph(level, row, cell_uv) : 0.0;

	float sat = cls < 0.5 ? class_saturation.x : cls < 1.5 ? class_saturation.y : cls < 2.5 ? class_saturation.z : cls < 3.5 ? class_saturation.w : corruption_saturation;
	vec3 hue = c / max(peak, 0.0001);
	float redness = clamp((c.r - max(c.g, c.b)) / max(peak, 0.0001), 0.0, 1.0);
	sat = mix(sat, max(sat, 1.1), smoothstep(0.45, 0.8, redness) * blood_keep);
	hue = mix(vec3(dot(hue, vec3(0.299, 0.587, 0.114))), hue, sat);
	if (cls > 1.5 && cls < 2.5) {
		hue *= monster_tint;
	}
	vec3 col = clamp(hue, 0.0, 1.0) * mix(color_floor, 1.0, lum) * ink;
	col += halo(UV) * halo_strength;
	col *= fade;

	if (debug_view == 1) {
		col = texture(scene_tex, UV).rgb;
	} else if (debug_view == 2) {
		col = vec3(cls / 4.0, entity ? 1.0 : 0.0, tile_m / 6.0);
	}
	COLOR = vec4(col, 1.0);
}
