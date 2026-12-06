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
// V03: the plain two-tile mirror fold hides atlas seams but shows four-way
// kaleidoscope axes on large masses. Blend two differently shifted mirror
// layers under low-frequency world noise and bend the axes with a gentle warp.
// Every term is continuous in world space, so no new seams appear.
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
// Offsets span the whole two-tile mirror period.
vec2 rock_layer_offset(float level) {
    return fract(sin(vec2(level * 12.9898 + 1.31, level * 78.233 + 4.17)) * 43758.5453) * 2.0;
}
vec3 rock_mirrored(sampler2D atlas, vec2 uv) {
    // GLSL mod also folds negative world positions into the same period.
    uv = 1.0 - abs(mod(uv, 2.0) - 1.0);
    // Prevent linear filtering across the unrelated opposite atlas edge.
    vec2 half_texel = 0.5 / vec2(textureSize(atlas, 0));
    uv = clamp(uv, half_texel, vec2(1.0) - half_texel);
    return texture(atlas, uv).rgb;
}
vec3 rock_stone(sampler2D atlas, vec2 world, vec2 tile) {
    vec2 uv = world / tile;
    float level = rock_noise(world / (tile * 0.62)) * 8.0;
    float base = floor(level);
    vec2 warp_point = world / (tile * 0.9);
    vec2 warp = (vec2(rock_noise(warp_point + vec2(3.1, 0.0)), rock_noise(warp_point + vec2(0.0, 7.7))) - 0.5) * 0.12;
    vec3 first = rock_mirrored(atlas, uv + warp + rock_layer_offset(base));
    vec3 second = rock_mirrored(atlas, uv + warp + rock_layer_offset(base + 1.0));
    // Luminance bias keeps ink strokes of one layer intact instead of ghosting.
    float bias = dot(first - second, vec3(0.3333));
    return mix(first, second, smoothstep(0.36, 0.64, fract(level) - 0.25 * bias));
}
// ROCK_SAMPLE_END
uniform int biome_mode = 0;
float biome_hash(vec2 cell) {
    vec3 p3 = fract(vec3(cell.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}
float biome_noise(vec2 point) {
    vec2 cell = floor(point);
    vec2 t = fract(point);
    t = t * t * (3.0 - 2.0 * t);
    float a = biome_hash(cell);
    float b = biome_hash(cell + vec2(1.0, 0.0));
    float c = biome_hash(cell + vec2(0.0, 1.0));
    float d = biome_hash(cell + vec2(1.0, 1.0));
    return mix(mix(a, b, t.x), mix(c, d, t.x), t.y);
}
vec3 remap_biome_stone(vec3 s, vec2 wp, int mode) {
    if (mode == 0) {
        return s;
    }
    float luma = clamp(dot(s, vec3(0.299, 0.587, 0.114)), 0.0, 1.0);
    float green_excess = max(0.0, s.g - max(s.r, s.b));
    float olive_excess = max(0.0, s.g - (s.r * 0.60 + s.b * 0.40));
    float moss_mask = clamp(smoothstep(0.006, 0.088, green_excess) * 0.76 + smoothstep(0.010, 0.110, olive_excess) * 0.50, 0.0, 1.0);
    vec3 neutral = mix(s, vec3(luma), clamp(0.72 + 0.28 * moss_mask, 0.0, 1.0));
    float strata = biome_noise(vec2(wp.x * 0.0022, wp.y * 0.019));
    float vein = biome_noise(wp * 0.0065 + vec2(strata * 1.7, -strata * 1.1));
    float relief = mix(0.84, 1.18, smoothstep(0.20, 0.80, strata));
    if (mode == 1) {
        vec3 base_iron = neutral * vec3(0.92, 0.90, 0.96) * relief;
        vec3 oxide_rust = vec3(1.28, 0.84, 0.56) * (0.36 + luma * 0.88);
        float rx = wp.x * 0.021 + strata * 0.45;
        float rcell = floor(rx);
        float rt = fract(rx);
        rt = rt * rt * (3.0 - 2.0 * rt);
        float ry = floor(wp.y * 0.0024);
        float rain_streak = smoothstep(0.60, 0.88, mix(biome_hash(vec2(rcell, ry)), biome_hash(vec2(rcell + 1.0, ry)), rt));
        vec3 wet_metal = mix(base_iron, oxide_rust, moss_mask * (0.58 + 0.42 * smoothstep(0.35, 0.75, vein)));
        return wet_metal + vec3(0.035, 0.052, 0.064) * rain_streak * smoothstep(0.16, 0.54, luma);
    }
    if (mode == 2) {
        float lifted = 0.08 + mix(sqrt(luma), luma, 0.56) * 1.18;
        vec3 limestone = mix(neutral * vec3(0.92, 0.95, 0.86), vec3(lifted) * vec3(1.05, 1.08, 0.90), 0.74) * relief;
        vec3 salt_crystal = vec3(1.18, 1.16, 0.95) * (0.44 + luma * 0.92) + vec3(0.08, 0.07, 0.03) * smoothstep(0.52, 0.84, vein);
        return mix(limestone, salt_crystal, moss_mask);
    }
    if (mode == 3) {
        vec3 bark_humus = neutral * vec3(1.08, 0.95, 0.82) * mix(0.88, 1.12, smoothstep(0.24, 0.76, strata));
        vec3 lush_moss = s * vec3(0.92, 1.08, 0.86) * mix(0.92, 1.14, smoothstep(0.30, 0.75, vein));
        return mix(bark_humus, lush_moss, clamp(moss_mask * 1.15, 0.0, 1.0));
    }
    if (mode == 4) {
        float dark_contrast = luma * mix(1.0, sqrt(luma), 0.24);
        vec3 basalt = vec3(dark_contrast) * vec3(0.86, 1.03, 0.92) * mix(0.80, 1.20, smoothstep(0.18, 0.82, strata));
        vec3 ash_ember = mix(vec3(0.76, 0.88, 0.80) * luma, vec3(1.34, 0.88, 0.50) * (0.24 + luma * 0.76), smoothstep(0.46, 0.82, vein));
        return mix(basalt, ash_ember, moss_mask);
    }
    float bone_lift = 0.07 + mix(sqrt(luma), luma, 0.68) * 1.14;
    vec3 porcelain = mix(neutral * vec3(0.96, 0.95, 0.92), vec3(bone_lift) * vec3(1.08, 1.02, 0.94), 0.70) * relief;
    vec3 bone_vein = mix(vec3(0.66, 0.75, 0.92) * (0.24 + luma * 0.66), vec3(1.18, 1.12, 1.00) * (0.44 + luma * 0.88), smoothstep(0.36, 0.74, vein));
    return mix(porcelain, bone_vein, moss_mask);
}
void fragment() {
    vec2 dimensions = vec2(textureSize(edge_atlas,0));
    float u = 1.0 - abs(mod(world_position.x / dimensions.x,2.0)-1.0);
    float boundary = surface_origin.y + (world_position.x-surface_origin.x)*slope;
    // Follow the authored contour to keep its visual rim near collision.
    float authored_anchor = texture(edge_curve,vec2(u,0.5)).r;
    float aligned_anchor = mix(authored_anchor,anchor_v,silhouette_relief);
    float v = (world_position.y-boundary)/art_height+aligned_anchor;
    vec2 half_texel = 0.5/dimensions;
    vec4 paint = texture(edge_atlas,clamp(vec2(u,v),half_texel,vec2(1.0)-half_texel));
    float alpha = smoothstep(0.2,0.8,paint.a);
    vec3 stone_rgb = paint.rgb;
    if (join_body) {
        float depth = (world_position.y-boundary)*(anchor_v>0.55 ? -1.0 : 1.0);
        float join = smoothstep(join_depth*0.4,join_depth,depth);
        if (join > 0.001) {
            // Same sampling as the world_rock body it joins.
            vec3 body = rock_stone(body_atlas,world_position,vec2(textureSize(body_atlas,0)));
            stone_rgb = mix(stone_rgb,body,join);
            alpha = mix(alpha,1.0,join);
        }
    }
    if (biome_mode != 0 && alpha > 0.001) {
        stone_rgb = remap_biome_stone(stone_rgb, world_position, biome_mode);
    }
    COLOR = vec4(stone_rgb*stone_tint,alpha)*COLOR;
}
