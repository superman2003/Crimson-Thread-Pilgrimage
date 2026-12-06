shader_type canvas_item;
render_mode blend_add, unshaded;

// Slanted volumetric skylight shafts (God-Rays) for GL Compatibility.
// Uses analytical transverse Gaussian feathering + dual-sine dust striations
// driven strictly by DecorativeMotion time_sec (zero hint_screen_texture).

uniform float time_sec = 0.0;
uniform float shimmer_strength : hint_range(0.0, 1.0) = 0.24;

varying vec4 v_color;

void vertex() {
	v_color = COLOR;
}

void fragment() {
	// Transverse smooth Gaussian beam profile with zero hard quad edges.
	float edge_guard = smoothstep(0.0, 0.15, UV.x) * smoothstep(1.0, 0.85, UV.x);
	float core = exp(-pow((UV.x - 0.5) * 2.65, 2.0)) * edge_guard;
	// Soft aperture entry below ceiling rock and sustained cavernous decay downward.
	float entry = smoothstep(0.0, 0.10, UV.y);
	float decay = pow(max(0.0, 1.0 - smoothstep(0.28, 1.0, UV.y)), 1.08);
	float vertical = entry * decay;
	// Slow cathedral dust-curtain striations; frozen when time_sec is paused or shimmer_strength == 0.
	float s1 = sin(UV.x * 19.0 + time_sec * 0.52 + UV.y * 2.3) * 0.5 + 0.5;
	float s2 = sin(UV.x * 35.0 - time_sec * 0.33 - UV.y * 1.6) * 0.5 + 0.5;
	float striations = mix(1.0, 0.74 + 0.44 * (s1 * 0.62 + s2 * 0.38), shimmer_strength);
	float mask = clamp(core * vertical * striations, 0.0, 1.0);
	COLOR = vec4(v_color.rgb, clamp(mask * v_color.a, 0.0, 1.0));
}
