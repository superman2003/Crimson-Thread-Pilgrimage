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
    vec2 dimensions = vec2(textureSize(edge_atlas,0));
    vec2 half_texel = 0.5/dimensions;
    float x = world_position.x / dimensions.x;
    float row_seed = floor(surface_origin.y * 0.03125);
    float span = x * 1.27 + (rock_noise(vec2(x * 0.63 + 1.9, row_seed * 0.37)) - 0.5) * 0.14;
    float f_a = fract(span);
    float id_a = floor(span);
    float id_b = floor(span + 0.5);
    // Cosine partition of unity: w_b = 1 where id_a jumps (f_a = 0/1) and
    // w_b = 0 where id_b jumps (f_a = 0.5), retiring the 1536px mirror axis.
    float w_b = 0.5 + 0.5 * cos(f_a * 6.2831853);
    float u_a = fract(x + rock_lattice(vec2(id_a, row_seed + 3.0)));
    float u_b = fract(x + rock_lattice(vec2(id_b, row_seed + 11.0)));
    float boundary = surface_origin.y + (world_position.x-surface_origin.x)*slope;
    float relief = anchor_v>0.55 ? silhouette_relief : max(silhouette_relief,0.26);
    float anchor_a = mix(texture(edge_curve,vec2(clamp(u_a,half_texel.x,1.0-half_texel.x),0.5)).r,anchor_v,relief);
    float anchor_b = mix(texture(edge_curve,vec2(clamp(u_b,half_texel.x,1.0-half_texel.x),0.5)).r,anchor_v,relief);
    float rel_v = (world_position.y-boundary)/art_height;
    vec4 paint_a = texture(edge_atlas,clamp(vec2(u_a,rel_v+anchor_a),half_texel,vec2(1.0)-half_texel));
    vec4 paint_b = texture(edge_atlas,clamp(vec2(u_b,rel_v+anchor_b),half_texel,vec2(1.0)-half_texel));
    float edge_bias = dot(paint_a.rgb-paint_b.rgb,vec3(0.3333)) * (4.0*w_b*(1.0-w_b));
    float edge_mix = smoothstep(0.18,0.82,clamp(w_b-0.22*edge_bias,0.0,1.0));
    vec4 paint = mix(paint_a,paint_b,edge_mix);
    float luma = dot(paint.rgb,vec3(0.299,0.587,0.114));
    paint.rgb *= mix(0.78,1.05,smoothstep(0.045,0.21,luma));
    float alpha = smoothstep(0.2,0.8,paint.a);
    if (join_body) {
        float depth = (world_position.y-boundary)*(anchor_v>0.55 ? -1.0 : 1.0);
        // Same sampling as the world_rock body it joins.
        vec3 body = rock_stone(body_atlas,world_position,vec2(textureSize(body_atlas,0)));
        float join = smoothstep(join_depth*0.4,join_depth,depth);
        paint.rgb = mix(paint.rgb,body,join);
        alpha = mix(alpha,1.0,join);
    }
    COLOR = vec4(paint.rgb*stone_tint,alpha)*COLOR;
}
