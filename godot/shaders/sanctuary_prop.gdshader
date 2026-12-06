shader_type canvas_item;

uniform vec4 shadow_tint : source_color = vec4(0.07, 0.08, 0.11, 1.0);
uniform vec4 warmth_tint : source_color = vec4(1.0, 0.86, 0.60, 1.0);
uniform float depth_shade : hint_range(0.0, 1.0) = 0.20;
uniform float warmth_strength : hint_range(0.0, 1.0) = 0.24;
uniform float contrast_power : hint_range(0.8, 1.6) = 1.12;

varying vec4 v_tint;

void vertex() {
    v_tint = COLOR;
}

void fragment() {
    vec4 tex = texture(TEXTURE, UV);
    float luma = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
    vec3 rich = pow(max(tex.rgb, vec3(0.0)), vec3(contrast_power));
    // Preserve dark hand-inked contours while recessing midtones into sanctuary depth.
    float ink_keep = smoothstep(0.06, 0.34, luma);
    vec3 shaded = mix(rich, mix(rich, shadow_tint.rgb, depth_shade), ink_keep);
    // Lift lit faces and wax/brass highlights toward warm sanctuary candlelight.
    float highlight = smoothstep(0.38, 0.86, luma);
    vec3 lit = shaded + warmth_tint.rgb * (highlight * warmth_strength);
    COLOR = vec4(lit * v_tint.rgb, tex.a * v_tint.a);
}
