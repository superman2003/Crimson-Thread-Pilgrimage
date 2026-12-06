shader_type canvas_item;

uniform float presentation_alpha : hint_range(0.0, 1.0) = 1.0;
uniform bool hide_source = false;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

// Dynamic chapter ambient integration and directional rim-lighting.
// Defaults are strictly identity so standalone/non-world pixel-lock suites stay bit-exact.
uniform vec4 ambient_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float rim_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec4 rim_color : source_color = vec4(0.92, 0.88, 0.80, 1.0);
uniform vec2 rim_dir = vec2(0.0, -1.0);
uniform float foot_shade : hint_range(0.0, 1.0) = 0.0;

// Per-frame body size correction (frame_fit.json): scales the drawn frame about
// the feet so a frame drawn slightly too large or small does not pulse. The
// node's own scale and position stay untouched.
uniform float body_fit = 1.0;
uniform vec2 body_fit_pivot = vec2(0.0);

// Wing beat for hovering creatures whose redrawn loops hold the wings almost
// still (data/creature_wing_flap.json). The wing is the part of the drawing
// inside a sector around its root; it swings about the root as one sheet and
// bends a little towards the tip. Everything is in the frame's own canvas
// pixels, so a flipped sprite needs no special case. wing_swing = 0 is off.
uniform float wing_swing = 0.0;          // degrees, peak to peak
uniform float wing_center = 0.5;         // 0: drawn pose is one end of the beat, 0.5: the middle
uniform float wing_shorten = 1.0;        // wing length at the far end of the beat
uniform float wing_flex = 0.0;           // radians the tip lags behind the root
uniform float wing_phase = 0.0;
uniform vec2 wing_hinge = vec2(0.0);
uniform vec2 wing_sector = vec2(0.0, 0.0);      // degrees, 90 is up, 180 is behind
uniform vec3 wing_radius = vec3(8.0, 30.0, 100.0);  // rigid root, full swing from, wing length
uniform vec2 frame_origin = vec2(0.0);   // atlas pixel of the canvas origin
uniform vec4 frame_region = vec4(0.0);   // atlas pixels the frame owns

void vertex() {
    VERTEX = body_fit_pivot + (VERTEX - body_fit_pivot) * body_fit;
}

float wing_weight(float radius, float angle) {
    float a = mod(angle, 360.0);
    return smoothstep(wing_sector.x - 6.0, wing_sector.x + 6.0, a)
        * (1.0 - smoothstep(wing_sector.y - 6.0, wing_sector.y + 6.0, a))
        * (1.0 - smoothstep(wing_radius.z - 6.0, wing_radius.z, radius))
        * smoothstep(wing_radius.x, wing_radius.y, radius);
}

bool rim_uv_owned(vec2 sample_uv, vec2 uv_low, vec2 uv_high) {
    return sample_uv.x >= uv_low.x && sample_uv.y >= uv_low.y && sample_uv.x <= uv_high.x && sample_uv.y <= uv_high.y;
}

void fragment() {
    vec4 tex = texture(TEXTURE, UV);
    if (wing_swing != 0.0) {
        vec2 canvas = UV / TEXTURE_PIXEL_SIZE - frame_origin;
        vec2 arm = vec2(canvas.x - wing_hinge.x, wing_hinge.y - canvas.y);
        float radius = length(arm);
        float angle = degrees(atan(arm.y, arm.x));
        float beat = 0.5 - 0.5 * cos(wing_phase - wing_flex * radius / wing_radius.z);
        float reach = 1.0 - (1.0 - wing_shorten) * beat;
        float source_radius = radius > wing_radius.x ? wing_radius.x + (radius - wing_radius.x) / reach : radius;
        float source_angle = angle - wing_swing * (beat - wing_center) * smoothstep(wing_radius.x, wing_radius.y, source_radius);
        vec2 source = wing_hinge + source_radius * vec2(cos(radians(source_angle)), -sin(radians(source_angle)));
        vec2 atlas = source + frame_origin;
        vec2 low = frame_region.xy + vec2(0.5);
        vec2 high = frame_region.xy + frame_region.zw - vec2(0.5);
        bool owned = atlas.x >= low.x && atlas.y >= low.y && atlas.x <= high.x && atlas.y <= high.y;
        vec4 wing = owned ? texture(TEXTURE, atlas * TEXTURE_PIXEL_SIZE) : vec4(0.0);
        wing.a *= wing_weight(source_radius, source_angle);
        float body_alpha = tex.a * (1.0 - wing_weight(radius, angle));
        float alpha = wing.a + body_alpha * (1.0 - wing.a);
        vec3 colour = alpha > 0.0001 ? (wing.rgb * wing.a + tex.rgb * body_alpha * (1.0 - wing.a)) / alpha : tex.rgb;
        tex = vec4(colour, alpha);
    }
    vec3 lit_rgb = tex.rgb;
    if (rim_strength > 0.0001 || foot_shade > 0.0001 || distance(ambient_tint.rgb, vec3(1.0)) > 0.0001) {
        float luma = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
        vec3 env_mul = mix(ambient_tint.rgb, mix(ambient_tint.rgb, vec3(1.0), 0.30), smoothstep(0.64, 0.96, luma));
        lit_rgb = tex.rgb * env_mul;
        if (foot_shade > 0.0001) {
            float local_v = (frame_region.z > 1.0 && frame_region.w > 1.0)
                ? clamp((UV.y / TEXTURE_PIXEL_SIZE.y - frame_region.y) / frame_region.w, 0.0, 1.0)
                : UV.y;
            lit_rgb *= 1.0 - foot_shade * smoothstep(0.55, 0.86, local_v);
        }
        if (rim_strength > 0.0001 && tex.a > 0.03) {
            vec2 uv_low = TEXTURE_PIXEL_SIZE * 0.5;
            vec2 uv_high = vec2(1.0) - TEXTURE_PIXEL_SIZE * 0.5;
            if (frame_region.z > 1.0 && frame_region.w > 1.0) {
                uv_low = (frame_region.xy + vec2(0.5)) * TEXTURE_PIXEL_SIZE;
                uv_high = (frame_region.xy + frame_region.zw - vec2(0.5)) * TEXTURE_PIXEL_SIZE;
            }
            float dir_len = length(rim_dir);
            vec2 dir = dir_len > 0.0001 ? (rim_dir / dir_len) : vec2(0.0, -1.0);
            vec2 perp = vec2(-dir.y, dir.x);
            vec2 u_near = UV + dir * 2.4 * TEXTURE_PIXEL_SIZE;
            vec2 u_far_a = UV + (dir * 5.0 + perp * 1.2) * TEXTURE_PIXEL_SIZE;
            vec2 u_far_b = UV + (dir * 5.0 - perp * 1.2) * TEXTURE_PIXEL_SIZE;
            float a_near = rim_uv_owned(u_near, uv_low, uv_high) ? texture(TEXTURE, u_near).a : 0.0;
            float a_far = 0.5 * (
                (rim_uv_owned(u_far_a, uv_low, uv_high) ? texture(TEXTURE, u_far_a).a : 0.0) +
                (rim_uv_owned(u_far_b, uv_low, uv_high) ? texture(TEXTURE, u_far_b).a : 0.0)
            );
            float rim_mask = (1.0 - a_near) * 0.60 + (1.0 - a_far) * 0.40;
            rim_mask = smoothstep(0.08, 0.88, rim_mask) * smoothstep(0.06, 0.45, tex.a);
            vec3 rim_lift = rim_color.rgb * (rim_strength * rim_mask);
            lit_rgb = lit_rgb + rim_lift * (1.0 - 0.32 * clamp(lit_rgb, vec3(0.0), vec3(1.0)));
        }
    }
    COLOR = vec4(mix(lit_rgb, flash_color.rgb, flash_amount), tex.a * presentation_alpha * (hide_source ? 0.0 : 1.0));
}
