shader_type canvas_item;

// Clamped per-region 5-tap disk defocus for 1.36x / 1.52x foreground silhouettes.
// Strictly avoids hint_screen_texture; clarity aperture operates in screen pixels.
uniform vec4 region_uv = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec4 atlas_regions[6];
uniform int atlas_region_count = 0;
uniform float blur_radius_px : hint_range(0.0, 10.0) = 2.4;
uniform vec4 velvet_ink : source_color = vec4(0.08, 0.10, 0.12, 1.0);
uniform vec4 rim_color : source_color = vec4(0.46, 0.62, 0.66, 1.0);
uniform float rim_strength : hint_range(0.0, 1.0) = 0.30;
uniform vec2 focus_points[8];
uniform int focus_count = 0;
uniform float clear_radius = 155.0;
uniform float min_occlusion_alpha = 0.18;
uniform float reduced_motion = 0.0;

varying vec4 v_meta;
varying vec2 v_screen_px;

void vertex() {
    v_meta = COLOR;
    v_screen_px = VERTEX;
}

void fragment() {
    vec4 reg = region_uv;
    if (atlas_region_count > 0) {
        int idx = clamp(int(floor(v_meta.r * 8.0)), 0, atlas_region_count - 1);
        reg = atlas_regions[idx];
    }
    vec2 texel = TEXTURE_PIXEL_SIZE;
    vec2 uv_min = reg.xy + texel * 0.75;
    vec2 uv_max = max(uv_min, reg.zw - texel * 0.75);
    vec2 r_uv = texel * blur_radius_px;

    // 5-tap optical disk defocus strictly clamped inside the slice's region_uv.
    vec4 c0 = texture(TEXTURE, clamp(UV, uv_min, uv_max));
    vec4 c1 = texture(TEXTURE, clamp(UV + vec2( 0.866,  0.500) * r_uv, uv_min, uv_max));
    vec4 c2 = texture(TEXTURE, clamp(UV + vec2(-0.866,  0.500) * r_uv, uv_min, uv_max));
    vec4 c3 = texture(TEXTURE, clamp(UV + vec2( 0.000, -1.000) * r_uv, uv_min, uv_max));
    vec4 c4 = texture(TEXTURE, clamp(UV + vec2( 0.000,  0.720) * r_uv, uv_min, uv_max));
    vec4 blurred = c0 * 0.32 + (c1 + c2 + c3 + c4) * 0.17;

    // Subtle skylight contour along upper and inward hand-inked edges.
    float flip_dir = (v_meta.b > 0.5) ? -1.0 : 1.0;
    vec2 sky_probe = clamp(UV + vec2(0.55 * flip_dir, -1.15) * texel * max(2.2, blur_radius_px * 1.15), uv_min, uv_max);
    float sky_alpha = texture(TEXTURE, sky_probe).a;
    float contour = clamp(blurred.a - sky_alpha, 0.0, 1.0);

    // Compress brightness into 8%~13% deep chapter velvet ink while keeping subtle ink relief.
    float src_luma = dot(blurred.rgb, vec3(0.299, 0.587, 0.114));
    vec3 base_col = velvet_ink.rgb * mix(0.76, 1.22, smoothstep(0.05, 0.75, src_luma));
    vec3 final_col = base_col + rim_color.rgb * (contour * rim_strength * v_meta.g);

    // Smooth 155px clarity aperture around Player and active combat enemies (-> 0.18).
    float focus_gain = 1.0;
    if (focus_count > 0) {
        float min_d = 99999.0;
        for (int i = 0; i < 8; i++) {
            if (i >= focus_count) {
                break;
            }
            min_d = min(min_d, distance(v_screen_px, focus_points[i]));
        }
        if (reduced_motion >= 0.5) {
            focus_gain = (min_d < clear_radius * 0.85) ? min_occlusion_alpha : 1.0;
        } else {
            float t = smoothstep(26.0, clear_radius, min_d);
            focus_gain = mix(min_occlusion_alpha, 1.0, t);
        }
    }

    COLOR = vec4(final_col, blurred.a * v_meta.a * focus_gain);
}
