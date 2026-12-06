shader_type canvas_item;
render_mode unshaded;

// Analytical radial + four-corner velvet stage framing.
// Strictly avoids hint_screen_texture so GL Compatibility never copies the backbuffer.
// Keeps the central 62% of the viewport completely clear (alpha == 0.0).

uniform vec4 edge_tint : source_color = vec4(0.016, 0.039, 0.039, 1.0);
uniform float corner_opacity : hint_range(0.0, 0.8) = 0.40;
uniform float inner_clear_radius : hint_range(0.3, 0.85) = 0.62;

varying vec4 v_modulate;

void vertex() {
	v_modulate = COLOR;
}

void fragment() {
	vec2 q = abs(UV - vec2(0.5)) * 2.0;
	// Elliptical radial distance; strictly <= inner_clear_radius inside central 62% disk.
	float r = length(q * vec2(0.88, 0.94));
	float radial = smoothstep(inner_clear_radius, 1.28, r);
	// Super-rectangular corner pocket; strictly 0.0 everywhere inside central 62% box.
	float span = max(length(vec2(1.0 - inner_clear_radius)), 0.001);
	float box_excess = length(max(q - vec2(inner_clear_radius), vec2(0.0))) / span;
	float corner = smoothstep(0.0, 1.0, box_excess);
	float mask = clamp(mix(radial, corner, 0.56), 0.0, 1.0);
	// Subtle theatrical proscenium arch weight along the upper corners only.
	float upper_arch = smoothstep(inner_clear_radius, 1.0, q.y) * step(UV.y, 0.5) * 0.12;
	float alpha = clamp((mask + upper_arch * mask) * corner_opacity, 0.0, corner_opacity);
	COLOR = vec4(edge_tint.rgb, alpha * v_modulate.a);
}
