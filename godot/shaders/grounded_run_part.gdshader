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
uniform float rim_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec4 rim_color : source_color = vec4(0.92, 0.88, 0.80, 1.0);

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
    vec3 base_rgb = tex.rgb * shade;
    if (rim_strength > 0.0001 && tex.a > 0.05) {
        float seam_weight = 0.0;
        if (upper_body) {
            // Keep silhouette rim on hood/shoulders/cloak while fading to zero before
            // the lower tunic hem where the body sprite overlaps separate leg parts.
            seam_weight = 1.0 - smoothstep(232.0, 248.0, uv.y * 384.0);
        } else if (!clean_caps) {
            // Suppress internal ankle/cuff seam tucked under the tunic hem; keep only
            // a subdued outer boot-tip catch on the foreground foot.
            seam_weight = smoothstep(0.50, 0.74, cell.y) * (shade > 0.95 ? 0.35 : 0.0);
        }
        if (seam_weight > 0.001) {
            vec2 px = TEXTURE_PIXEL_SIZE * 1.5;
            vec2 reg_low = region.xy + TEXTURE_PIXEL_SIZE * 0.5;
            vec2 reg_high = region.xy + region.zw - TEXTURE_PIXEL_SIZE * 0.5;
            vec2 u_left = uv - vec2(px.x, 0.0);
            vec2 u_right = uv + vec2(px.x, 0.0);
            vec2 u_ortho = upper_body ? (uv - vec2(0.0, px.y)) : (uv + vec2(0.0, px.y));
            float n_left = part_uv_owned(u_left, reg_low, reg_high) ? texture(TEXTURE, u_left).a * (mask_hem ? tunic_hem_mask(u_left) : 1.0) : 0.0;
            float n_right = part_uv_owned(u_right, reg_low, reg_high) ? texture(TEXTURE, u_right).a * (mask_hem ? tunic_hem_mask(u_right) : 1.0) : 0.0;
            float n_ortho = part_uv_owned(u_ortho, reg_low, reg_high) ? texture(TEXTURE, u_ortho).a * (upper_body && mask_hem ? tunic_hem_mask(u_ortho) : 1.0) : 0.0;
            float min_neighbor = min(min(n_left, n_right), n_ortho);
            float edge = clamp((tex.a - min_neighbor) * 1.6, 0.0, 1.0) * seam_weight;
            base_rgb = mix(base_rgb, rim_color.rgb, edge * rim_strength * (1.0 - flash_amount));
        }
    }
    COLOR = vec4(mix(base_rgb, flash_color.rgb, flash_amount), tex.a * presentation_alpha);
}
