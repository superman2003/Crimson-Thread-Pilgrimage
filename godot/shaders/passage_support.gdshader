shader_type canvas_item;
render_mode unshaded;
// Reconcile the painted ornament with the same stone sample as its host wall.
uniform sampler2D stone_atlas : source_color, filter_linear, repeat_enable;
uniform vec2 tile_size = vec2(1254.0);
varying vec2 stone_position;
varying vec4 item_tint;
void vertex() {
    stone_position = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
    item_tint = COLOR;
}
// ROCK_SAMPLE_BEGIN — keep byte-identical in world_rock.gdshader,
// ink_cave_edge.gdshader and passage_support.gdshader (world_material checks
// this) so rims and passage pilasters join the body they sit on.
// R5 stochastic ink-slate sampling: retires the 2-tile Rorschach mirror fold in
// favour of domain-warped, non-mirrored dual-phase stochastic offsets on the
// seamless ink mural, deepened with oblique bedding veins and crevice AO.
float rock_lattice(vec2 cell) {
    return fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
}
float rock_noise(vec2 point) {
    vec2 cell = floor(point);
    vec2 t = fract(point);
    t = t * t * (3.0 - 2.0 * t);
    float a = rock_lattice(cell);
    float b = rock_lattice(cell + vec2(1.0, 0.0));
    float c = rock_lattice(cell + vec2(0.0, 1.0));
    float d = rock_lattice(cell + vec2(1.0, 1.0));
    return mix(mix(a, b, t.x), mix(c, d, t.x), t.y);
}
vec2 rock_layer_offset(float level) {
    return fract(sin(vec2(level * 12.9898 + 1.31, level * 78.233 + 4.17)) * 43758.5453);
}
vec2 rock_phase_uv(vec2 warped_uv, float level) {
    // Small proper rotation (+/-8 deg, det = +1) breaks parallel repeats while
    // keeping top-lit boulder highlights facing upward and never mirroring.
    float angle = (rock_lattice(vec2(level * 3.73 + 0.71, 19.37)) - 0.5) * 0.28;
    float cs = cos(angle);
    float sn = sin(angle);
    mat2 rot = mat2(vec2(cs, sn), vec2(-sn, cs));
    return rot * warped_uv + rock_layer_offset(level);
}
vec3 rock_mirrored(sampler2D atlas, vec2 uv) {
    // Retained only for the legacy mirror_repeat && !break_repetition debug flag.
    uv = 1.0 - abs(mod(uv, 2.0) - 1.0);
    vec2 half_texel = 0.5 / vec2(textureSize(atlas, 0));
    uv = clamp(uv, half_texel, vec2(1.0) - half_texel);
    return texture(atlas, uv).rgb;
}
vec3 rock_stone(sampler2D atlas, vec2 world, vec2 tile) {
    vec2 uv = world / tile;
    vec2 warp_lo = world / (tile * 1.18);
    vec2 warp_hi = world / (tile * 0.46);
    vec2 warp = (vec2(
        rock_noise(warp_lo + vec2(3.17, 1.43)),
        rock_noise(warp_lo + vec2(8.61, 5.29))
    ) - 0.5) * 0.24 + (vec2(
        rock_noise(warp_hi + vec2(11.3, 4.7)),
        rock_noise(warp_hi + vec2(2.9, 13.1))
    ) - 0.5) * 0.07;
    vec2 warped_uv = uv + warp;
    vec2 phase_p = uv * 1.34 + warp * 1.15;
    float level = (rock_noise(phase_p) * 0.68 + rock_noise(phase_p * 2.17 + vec2(5.7, 9.2)) * 0.32) * 9.0;
    float base = floor(level);
    float frac = fract(level);
    vec3 first = texture(atlas, rock_phase_uv(warped_uv, base)).rgb;
    vec3 second = texture(atlas, rock_phase_uv(warped_uv, base + 1.0)).rgb;
    // Envelope vanishes at 0 and 1 so integer level crossings stay C0 seamless,
    // while luminance bias keeps dark ink crevices crisp instead of ghosting.
    float envelope = 4.0 * frac * (1.0 - frac);
    float bias = dot(first - second, vec3(0.3333)) * envelope;
    float weight = smoothstep(0.18, 0.82, clamp(frac - 0.28 * bias, 0.0, 1.0));
    vec3 stone = mix(first, second, weight);
    float luma = dot(stone, vec3(0.299, 0.587, 0.114));
    float crevice_ao = mix(0.74, 1.05, smoothstep(0.045, 0.21, luma));
    float strata_coord = dot(warped_uv, vec2(0.72, 1.48))
        + (rock_noise(warped_uv * 2.35 + vec2(4.2, 1.9)) - 0.5) * 0.55;
    float vein_wave = abs(fract(strata_coord * 2.55) * 2.0 - 1.0);
    float dark_vein = mix(0.85, 1.0, smoothstep(0.06, 0.34, vein_wave));
    float broad_bedding = mix(0.91, 1.06, rock_noise(vec2(strata_coord * 1.15, warped_uv.x * 0.65 + 3.4)));
    return stone * (crevice_ao * dark_vein * broad_bedding);
}
// ROCK_SAMPLE_END
void fragment() {
    vec4 paint = texture(TEXTURE, UV);
    float value = dot(paint.rgb, vec3(0.299, 0.587, 0.114));
    // Remove the bright cyan cast while retaining relief and carved details.
    vec3 mineral = mix(paint.rgb, vec3(value), 0.88) * vec3(0.48, 0.50, 0.35);
    vec3 rock = rock_stone(stone_atlas, stone_position, tile_size);
    // Match the rear wall's dark palette rather than the foreground stone.
    vec3 wall = rock * vec3(0.24, 0.32, 0.30);
    vec3 carving = wall * mix(0.70, 1.65, clamp(value * 2.8, 0.0, 1.0));
    COLOR = vec4(mix(carving, mineral * 0.55, 0.25), paint.a) * item_tint;
}
