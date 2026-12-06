shader_type canvas_item;
render_mode unshaded;
uniform sampler2D stone_atlas : source_color, filter_linear, repeat_enable;
uniform vec3 stone_tint = vec3(1.0);
uniform vec2 tile_size = vec2(4096.0,4096.0);
// False is retained only for reproducible before/after rendering.
uniform bool mirror_repeat = true;
// False reproduces the plain mirror fold for before/after rendering.
uniform bool break_repetition = true;
varying vec2 world_position;
void vertex() {
    world_position = (MODEL_MATRIX * vec4(VERTEX,0.0,1.0)).xy;
}
// ROCK_SAMPLE_BEGIN — keep byte-identical in world_rock.gdshader,
// ink_cave_edge.gdshader and passage_support.gdshader (world_material checks
// this) so rims and passage pilasters join the body they sit on.
// R5 stochastic ink-slate sampling: retires the 2-tile Rorschach mirror fold in
// favour of trig-free algebraic cell-offset sampling with narrow Hermite seam
// blending (single texture fetch across >77% cell interiors) and crevice AO.
vec2 rock_hash2(vec2 cell) {
    vec2 h = fract(cell * vec2(0.1031, 0.1030) + cell.yx * vec2(0.0973, 0.1379) + vec2(0.17, 0.53));
    h += dot(h, h.yx + 33.33);
    return fract((h.x + h.y) * h);
}
vec3 rock_cell_sample(sampler2D atlas, vec2 uv, vec2 cell) {
    return textureLod(atlas, uv + rock_hash2(cell), 0.0).rgb;
}
vec3 rock_mirrored(sampler2D atlas, vec2 uv) {
    // Retained only for the legacy mirror_repeat && !break_repetition debug flag.
    uv = 1.0 - abs(mod(uv, 2.0) - 1.0);
    vec2 half_texel = 0.5 / vec2(textureSize(atlas, 0));
    uv = clamp(uv, half_texel, vec2(1.0) - half_texel);
    return textureLod(atlas, uv, 0.0).rgb;
}
vec3 rock_stone(sampler2D atlas, vec2 world, vec2 tile) {
    vec2 uv = world / tile;
    vec2 tri = abs(fract(uv.yx * vec2(0.73, 0.59) + vec2(0.17, 0.41)) * 2.0 - 1.0) - 0.5;
    vec2 warped_uv = uv + tri * 0.07;
    vec2 q = warped_uv * 1.17 - 0.5;
    vec2 base = floor(q);
    vec2 f = fract(q);
    bool bx = f.x > 0.44 && f.x < 0.56;
    bool by = f.y > 0.44 && f.y < 0.56;
    vec3 stone;
    if (!bx && !by) {
        stone = rock_cell_sample(atlas, warped_uv, base + step(vec2(0.5), f));
    } else if (bx && !by) {
        float cy = base.y + step(0.5, f.y);
        float wx = smoothstep(0.44, 0.56, f.x);
        vec3 s0 = rock_cell_sample(atlas, warped_uv, vec2(base.x, cy));
        vec3 s1 = rock_cell_sample(atlas, warped_uv, vec2(base.x + 1.0, cy));
        float bias = dot(s0 - s1, vec3(0.3333)) * (4.0 * wx * (1.0 - wx));
        stone = mix(s0, s1, clamp(wx - 0.22 * bias, 0.0, 1.0));
    } else if (!bx && by) {
        float cx = base.x + step(0.5, f.x);
        float wy = smoothstep(0.44, 0.56, f.y);
        vec3 s0 = rock_cell_sample(atlas, warped_uv, vec2(cx, base.y));
        vec3 s1 = rock_cell_sample(atlas, warped_uv, vec2(cx, base.y + 1.0));
        float bias = dot(s0 - s1, vec3(0.3333)) * (4.0 * wy * (1.0 - wy));
        stone = mix(s0, s1, clamp(wy - 0.22 * bias, 0.0, 1.0));
    } else {
        vec2 w = smoothstep(vec2(0.44), vec2(0.56), f);
        vec3 s00 = rock_cell_sample(atlas, warped_uv, base);
        vec3 s10 = rock_cell_sample(atlas, warped_uv, base + vec2(1.0, 0.0));
        vec3 s01 = rock_cell_sample(atlas, warped_uv, base + vec2(0.0, 1.0));
        vec3 s11 = rock_cell_sample(atlas, warped_uv, base + vec2(1.0, 1.0));
        vec3 sx0 = mix(s00, s10, clamp(w.x - 0.22 * dot(s00 - s10, vec3(0.3333)) * (4.0 * w.x * (1.0 - w.x)), 0.0, 1.0));
        vec3 sx1 = mix(s01, s11, clamp(w.x - 0.22 * dot(s01 - s11, vec3(0.3333)) * (4.0 * w.x * (1.0 - w.x)), 0.0, 1.0));
        stone = mix(sx0, sx1, clamp(w.y - 0.22 * dot(sx0 - sx1, vec3(0.3333)) * (4.0 * w.y * (1.0 - w.y)), 0.0, 1.0));
    }
    float luma = dot(stone, vec3(0.299, 0.587, 0.114));
    float crevice_ao = mix(0.75, 1.05, smoothstep(0.045, 0.21, luma));
    float strata = dot(warped_uv, vec2(0.72, 1.48)) + tri.x * 0.28;
    float vein_wave = abs(fract(strata * 2.4) * 2.0 - 1.0);
    float dark_vein = mix(0.87, 1.02, smoothstep(0.06, 0.36, vein_wave));
    return stone * (crevice_ao * dark_vein);
}
// ROCK_SAMPLE_END
void fragment() {
    vec3 stone;
    if (mirror_repeat && break_repetition) {
        stone = rock_stone(stone_atlas, world_position, tile_size);
    } else if (mirror_repeat) {
        stone = rock_mirrored(stone_atlas, world_position / tile_size);
    } else {
        stone = textureLod(stone_atlas, world_position / tile_size, 0.0).rgb;
    }
    // UVs never reset at collision or visible-draw subdivisions.
    COLOR = vec4(stone * stone_tint,1.0)*COLOR;
}
