shader_type canvas_item;
render_mode blend_mix, unshaded;

// Shallow planar mirror water & real-time refracted reflection proxy shader
// for GL Compatibility (opengl3 / software_gl). Zero screen-buffer sampling.

uniform float time_sec = 0.0;
uniform float proxy_mode : hint_range(0.0, 1.0) = 0.0;
uniform vec4 deep_color : source_color = vec4(0.045, 0.125, 0.155, 0.58);
uniform vec4 shallow_color : source_color = vec4(0.145, 0.335, 0.395, 0.42);
uniform vec4 rim_highlight : source_color = vec4(0.74, 0.94, 0.98, 0.76);
uniform vec4 reflection_tint : source_color = vec4(0.78, 0.92, 0.98, 0.52);
uniform float wave_amplitude : hint_range(0.0, 0.12) = 0.022;
uniform float wave_frequency : hint_range(1.0, 64.0) = 20.0;
uniform float wave_speed : hint_range(0.0, 8.0) = 1.75;
uniform float edge_softness : hint_range(0.01, 0.35) = 0.085;
uniform vec2 pool_size = vec2(512.0, 44.0);

// x: normalized pool X [0..1], y: normalized height above water [0..1], z: opacity [0..1], w: half-width in UV.x
uniform vec4 player_reflection = vec4(-1.0, 0.0, 0.0, 0.06);
// x: normalized pool X [0..1], y: reach in UV.y [0..1], z: intensity [0..1], w: warmth [0=cyan, 1=amber-gold]
uniform vec4 lamp_0 = vec4(-1.0, 0.0, 0.0, 1.0);
uniform vec4 lamp_1 = vec4(-1.0, 0.0, 0.0, 1.0);
// x: normalized pool X [0..1], y: current radius in UV.x, z: ring strength [0..1], w: unused
uniform vec4 ripple_0 = vec4(-1.0, 0.0, 0.0, 0.0);
uniform vec4 ripple_1 = vec4(-1.0, 0.0, 0.0, 0.0);

varying vec4 v_color;

void vertex() {
	v_color = COLOR;
}

float ripple_wave(vec2 uv, vec4 rip, float aspect) {
	if (rip.z <= 0.001 || rip.x < -0.5) {
		return 0.0;
	}
	vec2 delta = vec2(uv.x - rip.x, (uv.y - 0.10) / max(aspect * 3.2, 0.12));
	float dist = length(delta);
	float band = exp(-pow((dist - rip.y) / 0.024, 2.0));
	float osc = cos((dist - rip.y) * 150.0);
	return band * osc * rip.z;
}

void fragment() {
	float aspect = max(pool_size.y / max(pool_size.x, 1.0), 0.02);
	float w1 = sin(UV.y * wave_frequency * 1.9 + time_sec * wave_speed + UV.x * 11.0);
	float w2 = sin(UV.y * wave_frequency * 3.3 - time_sec * wave_speed * 1.32 - UV.x * 19.0);
	float rip_disp = ripple_wave(UV, ripple_0, aspect) + ripple_wave(UV, ripple_1, aspect);

	if (proxy_mode > 0.5) {
		// Refracted silhouette/texture proxy pass for mirrored protagonist & bell lanterns.
		float depth_factor = clamp(UV.y, 0.0, 1.0);
		float disp_x = (w1 * 0.62 + w2 * 0.38) * wave_amplitude * (0.35 + depth_factor * 1.25) + rip_disp * 0.032;
		float disp_y = w2 * wave_amplitude * 0.22 * depth_factor;
		vec2 sample_uv = clamp(UV + vec2(disp_x, disp_y), vec2(0.002), vec2(0.998));
		vec4 tex = texture(TEXTURE, sample_uv);
		float bank_fade = smoothstep(0.0, 0.08, UV.x) * smoothstep(1.0, 0.92, UV.x);
		float vertical_fade = (1.0 - smoothstep(0.18, 0.98, depth_factor)) * smoothstep(0.0, 0.06, depth_factor);
		float ribbon_break = mix(1.0, 0.68 + 0.32 * (w1 * 0.5 + 0.5), depth_factor * 0.65);
		vec3 tinted = mix(tex.rgb * v_color.rgb, reflection_tint.rgb, 0.42 + depth_factor * 0.28);
		float alpha = tex.a * v_color.a * reflection_tint.a * bank_fade * vertical_fade * ribbon_break;
		COLOR = vec4(tinted, clamp(alpha, 0.0, 1.0));
	} else {
		// Planar shallow water mirror sheet pass.
		float bank = smoothstep(0.0, edge_softness, UV.x) * smoothstep(1.0, 1.0 - edge_softness, UV.x);
		float bottom_soft = 1.0 - smoothstep(0.72, 1.0, UV.y);
		float top_soft = smoothstep(0.0, 0.055, UV.y);
		float refract_x = UV.x + (w1 * 0.65 + w2 * 0.35) * wave_amplitude * 0.42 + rip_disp * 0.018;

		// Base shallow-to-deep water body gradient + travelling subsurface caustics.
		vec4 base_col = mix(shallow_color, deep_color, smoothstep(0.04, 0.88, UV.y));
		float caustic_a = sin(refract_x * 46.0 + time_sec * wave_speed * 0.85 + UV.y * 14.0) * 0.5 + 0.5;
		float caustic_b = sin(refract_x * 78.0 - time_sec * wave_speed * 1.15 - UV.y * 21.0) * 0.5 + 0.5;
		float caustic = pow(caustic_a * 0.55 + caustic_b * 0.45, 2.6) * (1.0 - UV.y * 0.65);

		vec3 rgb = base_col.rgb + rim_highlight.rgb * caustic * 0.14;
		float alpha = base_col.a;

		// Bell / shrine / brazier symmetric shimmer columns on the water plane.
		for (int li = 0; li < 2; li++) {
			vec4 lamp = (li == 0) ? lamp_0 : lamp_1;
			if (lamp.z > 0.001 && lamp.x >= -0.2 && lamp.x <= 1.2) {
				float dx = abs(refract_x - lamp.x);
				float col_width = 0.032 + UV.y * 0.045;
				float col_profile = exp(-pow(dx / max(col_width, 0.008), 2.0));
				float reach = 1.0 - smoothstep(0.05, max(lamp.y, 0.15), UV.y);
				float broken_ribbons = 0.55 + 0.45 * sin(UV.y * 34.0 - time_sec * wave_speed * 1.8 + float(li) * 1.7);
				vec3 lamp_rgb = mix(rim_highlight.rgb, vec3(1.0, 0.78, 0.40), lamp.w);
				float glow = col_profile * reach * broken_ribbons * lamp.z;
				rgb = mix(rgb, lamp_rgb, clamp(glow * 0.62, 0.0, 0.72));
				alpha = max(alpha, glow * 0.52);
			}
		}

		// Protagonist symmetric dark-silk reflection column modulation on the mirror surface.
		if (player_reflection.z > 0.001 && player_reflection.x >= -0.1 && player_reflection.x <= 1.1) {
			float hw = max(player_reflection.w, 0.015);
			float pdx = abs(refract_x - player_reflection.x) / hw;
			float p_reach = clamp(0.88 - player_reflection.y * 0.55, 0.18, 0.92);
			float p_mask = exp(-pdx * pdx * 1.65) * (1.0 - smoothstep(0.06, p_reach, UV.y));
			float p_strength = p_mask * player_reflection.z;
			rgb = mix(rgb, reflection_tint.rgb * 0.52, clamp(p_strength * 0.48, 0.0, 0.55));
			alpha = max(alpha, p_strength * 0.46);
		}

		// Softened shoreline waterline highlight & active wading ripple crest sheen.
		float waterline = exp(-pow((UV.y - (0.055 + w1 * 0.012)) / 0.028, 2.0));
		float crest_sheen = waterline * (0.68 + 0.32 * (w2 * 0.5 + 0.5)) * bank;
		float rip_sheen = clamp(abs(rip_disp) * 1.35, 0.0, 0.85) * bank;
		rgb = mix(rgb, rim_highlight.rgb, clamp(crest_sheen * 0.68 + rip_sheen * 0.55, 0.0, 0.88));
		alpha = clamp((alpha + crest_sheen * rim_highlight.a * 0.58 + rip_sheen * 0.36) * bank * bottom_soft * top_soft, 0.0, 1.0);

		COLOR = vec4(rgb * v_color.rgb, alpha * v_color.a);
	}
}
