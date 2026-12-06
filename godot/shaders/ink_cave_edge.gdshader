shader_type canvas_item;
render_mode unshaded;
uniform sampler2D edge_atlas : source_color, filter_linear, repeat_enable;
uniform sampler2D edge_curve : filter_linear, repeat_disable;
uniform float silhouette_relief = 0.18;
uniform sampler2D body_atlas : source_color, filter_linear, repeat_enable;
uniform bool join_body = false;
uniform float join_depth = 64.0;
uniform vec2 surface_origin;
uniform float slope = 0.0;
uniform float art_height = 600.0;
uniform float anchor_v = 0.3;
uniform vec3 stone_tint = vec3(1.0);
varying vec2 world_position;
void vertex() { world_position = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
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
    vec2 dimensions = vec2(textureSize(edge_atlas, 0));
    vec2 half_texel = 0.5 / dimensions;
    float boundary = surface_origin.y + (world_position.x - surface_origin.x) * slope;
    float depth = (world_position.y - boundary) * (anchor_v > 0.55 ? -1.0 : 1.0);
    float join = join_body ? smoothstep(join_depth * 0.4, join_depth, depth) : 0.0;
    if (join >= 0.999) {
        vec3 body_only = rock_stone(body_atlas, world_position, vec2(textureSize(body_atlas, 0)));
        COLOR = vec4(body_only * stone_tint, 1.0) * COLOR;
    } else {
        float x = world_position.x / dimensions.x;
        float row_seed = floor(surface_origin.y * 0.03125);
        float tri = abs(fract(x * 0.61 + row_seed * 0.173) * 2.0 - 1.0) - 0.5;
        float q = x * 1.23 + tri * 0.08 - 0.5;
        float base = floor(q);
        float fq = fract(q);
        float relief = anchor_v > 0.55 ? silhouette_relief : max(silhouette_relief, 0.26);
        float rel_v = (world_position.y - boundary) / art_height;
        vec4 paint;
        if (fq <= 0.38 || fq >= 0.62) {
            float cid = base + step(0.5, fq);
            float u = fract(x + rock_hash2(vec2(cid, row_seed + 3.0)).x);
            float anchor = mix(textureLod(edge_curve, vec2(clamp(u, half_texel.x, 1.0 - half_texel.x), 0.5), 0.0).r, anchor_v, relief);
            paint = textureLod(edge_atlas, clamp(vec2(u, rel_v + anchor), half_texel, vec2(1.0) - half_texel), 0.0);
        } else {
            float w = smoothstep(0.38, 0.62, fq);
            float u_a = fract(x + rock_hash2(vec2(base, row_seed + 3.0)).x);
            float u_b = fract(x + rock_hash2(vec2(base + 1.0, row_seed + 3.0)).x);
            float anchor_a = mix(textureLod(edge_curve, vec2(clamp(u_a, half_texel.x, 1.0 - half_texel.x), 0.5), 0.0).r, anchor_v, relief);
            float anchor_b = mix(textureLod(edge_curve, vec2(clamp(u_b, half_texel.x, 1.0 - half_texel.x), 0.5), 0.0).r, anchor_v, relief);
            vec4 paint_a = textureLod(edge_atlas, clamp(vec2(u_a, rel_v + anchor_a), half_texel, vec2(1.0) - half_texel), 0.0);
            vec4 paint_b = textureLod(edge_atlas, clamp(vec2(u_b, rel_v + anchor_b), half_texel, vec2(1.0) - half_texel), 0.0);
            float edge_bias = dot(paint_a.rgb - paint_b.rgb, vec3(0.3333)) * (4.0 * w * (1.0 - w));
            paint = mix(paint_a, paint_b, clamp(w - 0.22 * edge_bias, 0.0, 1.0));
        }
        float luma = dot(paint.rgb, vec3(0.299, 0.587, 0.114));
        paint.rgb *= mix(0.78, 1.05, smoothstep(0.045, 0.21, luma));
        float alpha = smoothstep(0.2, 0.8, paint.a);
        if (join > 0.001) {
            // Same sampling as the world_rock body it joins.
            vec3 body = rock_stone(body_atlas, world_position, vec2(textureSize(body_atlas, 0)));
            paint.rgb = mix(paint.rgb, body, join);
            alpha = mix(alpha, 1.0, join);
        }
        COLOR = vec4(paint.rgb * stone_tint, alpha) * COLOR;
    }
}
