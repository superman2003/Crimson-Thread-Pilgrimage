shader_type canvas_item;
uniform bool upper_body = false;
uniform bool drawn_upper = false;
uniform bool clean_caps = false;
uniform vec4 region = vec4(0.0, 0.0, 1.0, 1.0);
uniform float phase = 0.0;
uniform float shade = 1.0;
uniform float presentation_alpha = 1.0;
uniform float flash_amount = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0);
uniform vec4 ambient_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float rim_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec4 rim_color : source_color = vec4(0.92, 0.88, 0.80, 1.0);
uniform vec2 rim_dir = vec2(0.0, -1.0);
uniform float foot_shade : hint_range(0.0, 1.0) = 0.0;

float tunic_hem_mask(vec2 sample_uv) {
    vec2 p = sample_uv * 384.0;
    float hem = p.x < 174.0 ? 253.0 : (p.x < 185.0 ? 246.0 : (p.x < 205.0 ? 243.0 : 241.0));
    return 1.0 - smoothstep(hem - 1.0, hem + 0.5, p.y);
}

bool part_uv_owned(vec2 sample_uv, vec2 reg_low, vec2 reg_high) {
    return sample_uv.x >= reg_low.x && sample_uv.y >= reg_low.y && sample_uv.x <= reg_high.x && sample_uv.y <= reg_high.y;
}

void fragment() {
    vec2 uv = UV;
    bool mask_hem = upper_body && !drawn_upper;
    if (mask_hem) {
        float cloth = 1.0 - smoothstep(166.0, 190.0, UV.x * 384.0);
        uv.y += sin(phase * 6.2831853 + UV.x * 24.0) * cloth * 0.002;
    }
    vec4 tex = texture(TEXTURE, uv);
    vec2 cell = (UV - region.xy) / max(region.zw, vec2(0.0001));
    if (clean_caps) {
        // Paint over the source's exposed cut-end ovals using its own fabric.
        // Joint pieces overlap; no ring or gap opens when the knee folds.
        float edge = min(cell.y, 1.0 - cell.y);
        if (edge < .17) {
            float sample_y = cell.y < .5 ? .24 : .76;
            tex.rgb = texture(TEXTURE, region.xy + vec2(cell.x, sample_y) * region.zw).rgb;
        }
    }
    if (mask_hem) {
        // Follow the tunic hem around the pelvis instead of a rectangular cut.
        tex.a *= tunic_hem_mask(uv);
    }
    vec3 lit_rgb = tex.rgb * shade;
    if (rim_strength > 0.0001 || foot_shade > 0.0001 || distance(ambient_tint.rgb, vec3(1.0)) > 0.0001) {
        float luma = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
        vec3 env_mul = mix(ambient_tint.rgb, mix(ambient_tint.rgb, vec3(1.0), 0.30), smoothstep(0.64, 0.96, luma));
        lit_rgb *= env_mul;
        if (foot_shade > 0.0001) {
            float v_shade = upper_body
                ? smoothstep(0.54, 0.78, uv.y) * 0.44
                : mix(0.44, 1.0, smoothstep(0.12, 0.90, cell.y));
            lit_rgb *= 1.0 - foot_shade * v_shade;
        }
        if (rim_strength > 0.0001 && tex.a > 0.05) {
            float seam_weight = 0.0;
            if (upper_body) {
                // Keep silhouette rim on hood/shoulders/cloak while fading to zero before
                // the lower tunic hem where the body sprite overlaps separate leg parts.
                seam_weight = 1.0 - smoothstep(232.0, 248.0, uv.y * 384.0);
            } else if (!clean_caps) {
                // Suppress internal ankle/cuff seam tucked under the tunic hem; keep only
                // an outer boot-tip catch weighted toward the foreground foot.
                seam_weight = smoothstep(0.50, 0.74, cell.y) * (shade > 0.95 ? 0.52 : 0.20);
            }
            if (seam_weight > 0.001) {
                vec2 reg_low = region.xy + TEXTURE_PIXEL_SIZE * 0.5;
                vec2 reg_high = region.xy + region.zw - TEXTURE_PIXEL_SIZE * 0.5;
                float dir_len = length(rim_dir);
                vec2 dir = dir_len > 0.0001 ? (rim_dir / dir_len) : vec2(0.0, -1.0);
                vec2 perp = vec2(-dir.y, dir.x);
                vec2 u_near = uv + dir * 2.2 * TEXTURE_PIXEL_SIZE;
                vec2 u_far_a = uv + (dir * 4.6 + perp * 1.2) * TEXTURE_PIXEL_SIZE;
                vec2 u_far_b = uv + (dir * 4.6 - perp * 1.2) * TEXTURE_PIXEL_SIZE;
                float a_near = part_uv_owned(u_near, reg_low, reg_high)
                    ? texture(TEXTURE, u_near).a * (mask_hem ? tunic_hem_mask(u_near) : 1.0)
                    : 0.0;
                float a_far_a = part_uv_owned(u_far_a, reg_low, reg_high)
                    ? texture(TEXTURE, u_far_a).a * (mask_hem ? tunic_hem_mask(u_far_a) : 1.0)
                    : 0.0;
                float a_far_b = part_uv_owned(u_far_b, reg_low, reg_high)
                    ? texture(TEXTURE, u_far_b).a * (mask_hem ? tunic_hem_mask(u_far_b) : 1.0)
                    : 0.0;
                float a_far = 0.5 * (a_far_a + a_far_b);
                float rim_mask = ((1.0 - a_near) * 0.60 + (1.0 - a_far) * 0.40) * seam_weight;
                rim_mask = smoothstep(0.08, 0.88, rim_mask) * smoothstep(0.06, 0.45, tex.a);
                vec3 rim_lift = rim_color.rgb * (rim_strength * rim_mask);
                lit_rgb = lit_rgb + rim_lift * (1.0 - 0.32 * clamp(lit_rgb, vec3(0.0), vec3(1.0)));
            }
        }
    }
    COLOR = vec4(mix(lit_rgb, flash_color.rgb, flash_amount), tex.a * presentation_alpha);
}
