shader_type canvas_item;

// R4 Silksong-grade directional lighting & volumetric belly AO for hand-inked
// platform_atlas.png slices. Statically cached as 6 per-theme ShaderMaterials
// (zero per-platform material allocation; zero screen-space texture reads; pure GL
// Compatibility). Preserves dark hand-inked outlines while adding:
//   1. 4-7px Sky-Rim Highlight along sky-facing top contours & walkable lip;
//   2. Mid-belly micro-contrast stroke crispness;
//   3. ~35% volumetric Belly AO darkening toward the underside;
//   4. Subtle world-space value/warmth variation across neighbouring ledges.

uniform vec3 sky_rim_color = vec3(0.84, 0.93, 0.78);
uniform float sky_rim_strength : hint_range(0.0, 1.0) = 0.34;
uniform vec3 belly_shadow_tint = vec3(0.54, 0.62, 0.68);
uniform float belly_ao_strength : hint_range(0.0, 1.0) = 0.35;
uniform float mid_contrast : hint_range(0.0, 0.6) = 0.16;
uniform float world_variation : hint_range(0.0, 0.2) = 0.055;

varying vec4 v_modulate;
varying float v_slice_y;
varying vec2 v_world_pos;

float craft_hash(vec2 cell) {
	return fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
}

float craft_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = craft_hash(i);
	float b = craft_hash(i + vec2(1.0, 0.0));
	float c = craft_hash(i + vec2(0.0, 1.0));
	float d = craft_hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	v_modulate = COLOR;
	// Sprite2D slices use centered = false, so VERTEX.y is 0 at slice top and
	// region_rect.size.y (texels) at slice bottom regardless of scale/flip_h.
	v_slice_y = max(VERTEX.y, 0.0);
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	if (base.a <= 0.001) {
		COLOR = base * v_modulate;
	} else {
		vec2 px = TEXTURE_PIXEL_SIZE;
		// Every variant in the 3x4 (1536x1024) platform_atlas sits strictly
		// inside its 512x256 grid cell; clamp neighbour taps to the cell box.
		vec2 grid = vec2(3.0, 4.0);
		vec2 cell_idx = floor(UV * grid);
		vec2 cell_min = cell_idx / grid + px * 0.5;
		vec2 cell_max = (cell_idx + vec2(1.0)) / grid - px * 0.5;

		// 1. Sky-Rim Highlight (4-7px top sky-facing contour & cropped deck top).
		float up_near_a = texture(TEXTURE, vec2(UV.x, max(cell_min.y, UV.y - 4.5 * px.y))).a;
		float up_far_a = texture(TEXTURE, vec2(UV.x, max(cell_min.y, UV.y - 8.5 * px.y))).a;
		float down_a = texture(TEXTURE, vec2(UV.x, min(cell_max.y, UV.y + 4.0 * px.y))).a;
		float alpha_sky_edge = clamp((base.a - up_near_a) * 0.68 + (base.a - up_far_a) * 0.36, 0.0, 1.0);
		// Suppress false rim on wispy underside tips where alpha also drops immediately below.
		alpha_sky_edge *= smoothstep(0.15, 0.72, down_a);
		float slice_top_band = 1.0 - smoothstep(1.5, 8.5, v_slice_y);
		float upper_zone = 1.0 - smoothstep(42.0, 108.0, v_slice_y);
		float sky_rim = max(alpha_sky_edge * upper_zone, slice_top_band * 0.58);

		float luma = dot(base.rgb, vec3(0.299, 0.587, 0.114));
		// Keep deep black hand-inked outlines dark and crisp instead of chalky.
		float ink_preserve = smoothstep(0.085, 0.30, luma);

		// 2. Mid-belly micro-contrast sharpening for carved stone/rivet/book strokes.
		vec3 tap_l = texture(TEXTURE, vec2(max(cell_min.x, UV.x - 1.6 * px.x), UV.y)).rgb;
		vec3 tap_r = texture(TEXTURE, vec2(min(cell_max.x, UV.x + 1.6 * px.x), UV.y)).rgb;
		vec3 tap_d = texture(TEXTURE, vec2(UV.x, min(cell_max.y, UV.y + 1.6 * px.y))).rgb;
		float neigh_luma = dot((tap_l + tap_r + tap_d) * 0.333333, vec3(0.299, 0.587, 0.114));
		float micro_edge = clamp((luma - neigh_luma) * 2.2, -0.35, 0.42);
		float mid_band = smoothstep(8.0, 32.0, v_slice_y) * (1.0 - smoothstep(105.0, 165.0, v_slice_y));

		// 3. Volumetric Belly AO (~35% underside ambient occlusion darkening).
		float cell_v = fract(UV.y * 4.0);
		float slice_belly = smoothstep(26.0, 146.0, v_slice_y);
		float cell_belly = smoothstep(0.26, 0.78, cell_v);
		float belly_ao = clamp(mix(slice_belly, cell_belly, 0.38), 0.0, 1.0);

		// 4. Low-frequency world-space organic variation across repeated ledges.
		float w_var = (craft_noise(v_world_pos / vec2(220.0, 150.0)) - 0.5) * 2.0 * world_variation;

		vec3 lit = base.rgb * (1.0 + w_var * ink_preserve);
		lit *= (1.0 + micro_edge * mid_contrast * (0.45 + 0.55 * mid_band));
		vec3 ao_factor = mix(vec3(1.0), belly_shadow_tint, belly_ao * belly_ao_strength);
		lit *= ao_factor;
		lit += sky_rim_color * (sky_rim * sky_rim_strength * ink_preserve);

		COLOR = vec4(clamp(lit, vec3(0.0), vec3(1.25)), base.a) * v_modulate;
	}
}
