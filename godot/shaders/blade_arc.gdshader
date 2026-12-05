shader_type canvas_item;
render_mode blend_add, unshaded;

// Ivory-white razor leading edge (#fffaf0) transitioning into the active seal tint.
uniform vec4 edge_color : source_color = vec4(1.0, 0.980392, 0.941176, 1.0);
uniform vec4 seal_color : source_color = vec4(1.0, 0.231373, 0.337255, 1.0);
uniform float edge_boost : hint_range(0.0, 2.5) = 1.32;
uniform float reduced_flash : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 vcol = COLOR;
	if (TEXTURE_PIXEL_SIZE.x >= 0.1) {
		// Untextured _draw() geometry (inner-arc silk filaments and tip starlight).
		COLOR = vcol;
	} else {
		vec4 tex = texture(TEXTURE, UV);
		// player_contact.png is a 6x3 grid of 192x192 cels (1152x576).
		vec2 cel_uv = vec2(fract(UV.x * 6.0), fract(UV.y * 3.0));
		float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
		float forward_bias = smoothstep(0.26, 0.78, cel_uv.x);
		float tip_taper = 1.0 - 0.18 * smoothstep(0.36, 0.50, abs(cel_uv.y - 0.5));
		float razor_mask = clamp(
			smoothstep(0.45, 0.84, lum) * 0.78 + forward_bias * smoothstep(0.24, 0.72, lum) * 0.42,
			0.0,
			1.0
		);
		razor_mask *= (1.0 - reduced_flash * 0.88);
		vec3 body_tint = mix(seal_color.rgb * 0.84, seal_color.rgb * 1.14, smoothstep(0.10, 0.56, lum));
		vec3 blade_rgb = mix(body_tint, edge_color.rgb, razor_mask);
		float glow_gain = mix(1.0 + edge_boost * (0.34 + 0.66 * razor_mask), 0.74, reduced_flash);
		float alpha = tex.a * vcol.a * tip_taper;
		COLOR = vec4(blade_rgb * vcol.rgb * glow_gain, alpha);
	}
}
