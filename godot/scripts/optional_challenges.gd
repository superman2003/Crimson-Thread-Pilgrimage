extends RefCounted
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const DECORATIVE_MOTION := preload("res://scripts/decorative_motion.gd")
const FIELD_CONTRACTS := preload("res://scripts/field_contracts.gd")
const RELIC_ART := preload("res://scripts/world_relic_wayfinding_art.gd")
const DEFAULT_SPAWN_CONTACT_GRACE_SECONDS := 0.2
const OVERHEAD_DODGE_MAX_SECONDS := 2.0
const OVERHEAD_HORIZONTAL_MARGIN := 32.0
const TRIAL_GLYPH_TYPES: Array[String] = ["combat_wave", "aerial", "no_heal", "time_trial", "precision"]
const REGION_THEMES: Array[String] = ["moss", "rain", "salt", "greenhouse", "obsidian", "crown"]
const REGION_PALETTES := {
    "moss": {"stone": Color("#273028"), "stone_hi": Color("#4a5d4d"), "iron": Color("#1d231e"), "bronze_dark": Color("#4c3c27"), "bronze_mid": Color("#8e6d3e"), "bronze_hi": Color("#d8b66c"), "silk": Color("#b83c48"), "accent": Color("#79aa86"), "wax": Color("#9c2332"), "gold": Color("#ebd082")},
    "rain": {"stone": Color("#232b34"), "stone_hi": Color("#475866"), "iron": Color("#192026"), "bronze_dark": Color("#543826"), "bronze_mid": Color("#9f6640"), "bronze_hi": Color("#e09f63"), "silk": Color("#b83b46"), "accent": Color("#6ea4ba"), "wax": Color("#a12432"), "gold": Color("#ebb973")},
    "salt": {"stone": Color("#30333b"), "stone_hi": Color("#6d7280"), "iron": Color("#1e2027"), "bronze_dark": Color("#4b4c57"), "bronze_mid": Color("#9498a6"), "bronze_hi": Color("#dfe3ec"), "silk": Color("#b53746"), "accent": Color("#d8be7c"), "wax": Color("#9e2234"), "gold": Color("#f0d890")},
    "greenhouse": {"stone": Color("#272e23"), "stone_hi": Color("#535e43"), "iron": Color("#1b2118"), "bronze_dark": Color("#4f4127"), "bronze_mid": Color("#947842"), "bronze_hi": Color("#dbc370"), "silk": Color("#ba3b4b"), "accent": Color("#94b572"), "wax": Color("#a32436"), "gold": Color("#edd47e")},
    "obsidian": {"stone": Color("#221c28"), "stone_hi": Color("#4a3d54"), "iron": Color("#16121b"), "bronze_dark": Color("#533429"), "bronze_mid": Color("#995843"), "bronze_hi": Color("#e08f65"), "silk": Color("#c43344"), "accent": Color("#df9d66"), "wax": Color("#ad2132"), "gold": Color("#f0c678")},
    "crown": {"stone": Color("#251f2c"), "stone_hi": Color("#5b4c63"), "iron": Color("#18131d"), "bronze_dark": Color("#5c4424"), "bronze_mid": Color("#b58c44"), "bronze_hi": Color("#f0d484"), "silk": Color("#c93046"), "accent": Color("#d45368"), "wax": Color("#b01f36"), "gold": Color("#f7df94")},
}


class VisualCraft:
    static func canonical_region_theme(region_id: String) -> String:
        var low := region_id.strip_edges().to_lower()
        if low.contains("rain") or low.contains("foundry") or low.contains("ch02"):
            return "rain"
        if low.contains("salt") or low.contains("archive") or low.contains("ch03"):
            return "salt"
        if low.contains("greenhouse") or low.contains("string") or low.contains("ch04"):
            return "greenhouse"
        if low.contains("obsidian") or low.contains("pilgrim") or low.contains("ch05"):
            return "obsidian"
        if low.contains("crown") or low.contains("ch06"):
            return "crown"
        return "moss"

    static func resolve_trial_glyph_type(challenge: Dictionary) -> String:
        var raw := String(challenge.get("trial_glyph", challenge.get("rule", challenge.get("trial_rule", "")))).strip_edges().to_lower()
        if TRIAL_GLYPH_TYPES.has(raw):
            return raw
        if raw.contains("aerial") or raw.contains("airborne") or raw.contains("pogo"):
            return "aerial"
        if raw.contains("no_heal") or raw.contains("unscathed") or raw.contains("fragile"):
            return "no_heal"
        if raw.contains("time") or raw.contains("timed") or raw.contains("sprint"):
            return "time_trial"
        if raw.contains("precision") or raw.contains("duel"):
            return "precision"
        var kind := String(challenge.get("kind", "")).strip_edges().to_lower()
        if kind == "fragile_courier" or bool(challenge.get("no_heal", false)):
            return "no_heal"
        if float(challenge.get("time_limit_seconds", 0.0)) > 0.0:
            return "time_trial"
        var overhead: Variant = challenge.get("airborne_overhead_rooms", [])
        if overhead is Array and not overhead.is_empty():
            return "aerial"
        if kind == "optional_boss" or kind == "tracking_hunt":
            return "precision"
        return "combat_wave"

    static func is_reduced_flash(node: Node) -> bool:
        if node == null or not is_instance_valid(node):
            return false
        var host := LEVEL_HOST.of(node)
        var candidate: Variant = host.get("player") if (host != null and is_instance_valid(host)) else null
        if not (candidate is Node and is_instance_valid(candidate)):
            var parent := node.get_parent()
            if parent != null and is_instance_valid(parent) and parent.has_meta("accessibility"):
                candidate = parent
        if candidate is Node and is_instance_valid(candidate) and (candidate as Node).has_meta("accessibility"):
            var acc: Variant = (candidate as Node).get_meta("accessibility", {})
            if acc is Dictionary:
                return not bool(acc.get("flash_enabled", true))
        return false

    static func draw_relief_glyph(canvas: CanvasItem, center: Vector2, glyph: String, primary: Color, accent: Color, s: float = 1.0) -> int:
        match glyph:
            "aerial":
                canvas.draw_polyline(PackedVector2Array([
                    center + Vector2(-8.0 * s, 2.0 * s), center + Vector2(0.0, -7.0 * s), center + Vector2(8.0 * s, 2.0 * s)
                ]), primary, 2.0)
                canvas.draw_polyline(PackedVector2Array([
                    center + Vector2(-5.5 * s, 6.5 * s), center + Vector2(0.0, -1.0 * s), center + Vector2(5.5 * s, 6.5 * s)
                ]), accent, 1.8)
                return 2
            "no_heal":
                canvas.draw_polyline(PackedVector2Array([
                    center + Vector2(-5.5 * s, -6.5 * s), center + Vector2(5.5 * s, -6.5 * s),
                    center + Vector2(4.0 * s, 2.0 * s), center + Vector2(0.0, 6.5 * s),
                    center + Vector2(-4.0 * s, 2.0 * s), center + Vector2(-5.5 * s, -6.5 * s)
                ]), primary, 1.8)
                canvas.draw_line(center + Vector2(-7.0 * s, 6.5 * s), center + Vector2(7.0 * s, -6.5 * s), accent, 2.2)
                return 2
            "time_trial":
                canvas.draw_polyline(PackedVector2Array([
                    center + Vector2(-6.0 * s, -6.5 * s), center + Vector2(6.0 * s, -6.5 * s),
                    center + Vector2(-6.0 * s, 6.5 * s), center + Vector2(6.0 * s, 6.5 * s),
                    center + Vector2(-6.0 * s, -6.5 * s)
                ]), primary, 1.8)
                canvas.draw_line(center + Vector2(0.0, -4.0 * s), center + Vector2(0.0, 4.0 * s), accent, 1.8)
                return 2
            "precision":
                canvas.draw_polyline(PackedVector2Array([
                    center + Vector2(0.0, -7.5 * s), center + Vector2(7.0 * s, 0.0),
                    center + Vector2(0.0, 7.5 * s), center + Vector2(-7.0 * s, 0.0),
                    center + Vector2(0.0, -7.5 * s)
                ]), primary, 1.8)
                canvas.draw_line(center + Vector2(0.0, -8.5 * s), center + Vector2(0.0, 8.5 * s), accent, 1.6)
                return 2
            _:
                canvas.draw_line(center + Vector2(-6.5 * s, -6.5 * s), center + Vector2(6.5 * s, 6.5 * s), primary, 2.0)
                canvas.draw_line(center + Vector2(6.5 * s, -6.5 * s), center + Vector2(-6.5 * s, 6.5 * s), primary, 2.0)
                canvas.draw_line(center + Vector2(-5.0 * s, 7.0 * s), center + Vector2(5.0 * s, 7.0 * s), accent, 1.8)
                return 3


static func canonical_region_theme(region_id: String) -> String:
    return VisualCraft.canonical_region_theme(region_id)


static func region_palette(region_id: String) -> Dictionary:
    return REGION_PALETTES.get(VisualCraft.canonical_region_theme(region_id), REGION_PALETTES["moss"])


static func resolve_trial_glyph_type(challenge: Dictionary) -> String:
    return VisualCraft.resolve_trial_glyph_type(challenge)


class EchoTrialBellVisual extends Node2D:
    const VICTORY_BURST_DURATION := 0.85
    const FAIL_CUE_DURATION := 0.65
    var state := "ready" # "ready", "pending", "cleared"
    var challenge_kind := "arena"
    var region_theme := "moss"
    var glyph_type := "combat_wave"
    var trial_active := false
    var progress_ratio := 0.0
    var grace_ratio := 0.0
    var condition_state := "idle" # "idle", "intact", "warning", "failed", "cleared"
    var motion := DECORATIVE_MOTION.new()
    var _strike_amp := 0.0
    var _sway_angle := 0.0
    var _victory_burst_timer := 0.0
    var _fail_cue_timer := 0.0
    var _static_settled := false
    var _local_bounds: Array[Rect2] = [Rect2(-88.0, -96.0, 176.0, 168.0)]
    var _draw_count := 0
    var _last_draw_primitives := 0
    var _last_draw_reduced_flash := false
    var _last_draw_glyph := "combat_wave"
    var _last_draw_condition := "idle"
    var _last_victory_burst_active := false

    func configure(initial_state: String, kind_value: String = "arena", region_id: String = "", glyph_override: String = "") -> void:
        state = initial_state
        challenge_kind = kind_value
        region_theme = VisualCraft.canonical_region_theme(region_id)
        if TRIAL_GLYPH_TYPES.has(glyph_override):
            glyph_type = glyph_override
        else:
            glyph_type = VisualCraft.resolve_trial_glyph_type({"kind": kind_value})
        condition_state = "cleared" if state == "cleared" else "idle"
        progress_ratio = 1.0 if state == "cleared" else 0.0
        grace_ratio = 0.0
        trial_active = false
        queue_redraw()

    func set_state(new_state: String) -> void:
        state = new_state
        if state == "cleared":
            _strike_amp = 0.0
            _sway_angle = 0.0
            trial_active = false
            progress_ratio = 1.0
            grace_ratio = 0.0
            condition_state = "cleared"
        elif state == "pending":
            trial_active = false
            progress_ratio = 1.0
            grace_ratio = 0.0
            condition_state = "intact"
        queue_redraw()

    func strike() -> void:
        if DECORATIVE_MOTION.enabled:
            _strike_amp = 1.0
        queue_redraw()

    func set_trial_progress(ratio: float, cond_state: String = "intact", grace_val: float = 0.0, active: bool = true) -> void:
        var next_ratio := clampf(ratio, 0.0, 1.0)
        var next_grace := clampf(grace_val, 0.0, 1.0)
        if trial_active == active and condition_state == cond_state and absf(progress_ratio - next_ratio) < 0.002 and absf(grace_ratio - next_grace) < 0.002:
            return
        trial_active = active
        progress_ratio = next_ratio
        grace_ratio = next_grace
        condition_state = cond_state
        queue_redraw()

    func trigger_victory_seal() -> void:
        _victory_burst_timer = VICTORY_BURST_DURATION
        _fail_cue_timer = 0.0
        trial_active = false
        progress_ratio = 1.0
        grace_ratio = 0.0
        condition_state = "cleared"
        queue_redraw()

    func trigger_condition_failed() -> void:
        _fail_cue_timer = FAIL_CUE_DURATION
        trial_active = false
        grace_ratio = 0.0
        condition_state = "failed"
        queue_redraw()

    func _process(delta: float) -> void:
        var step_dt := clampf(delta, 0.0, 0.1) if (is_finite(delta) and delta > 0.0) else 0.0
        var transient_dirty := false
        if _victory_burst_timer > 0.0 and step_dt > 0.0:
            _victory_burst_timer = maxf(0.0, _victory_burst_timer - step_dt)
            transient_dirty = true
        if _fail_cue_timer > 0.0 and step_dt > 0.0:
            _fail_cue_timer = maxf(0.0, _fail_cue_timer - step_dt)
            if _fail_cue_timer <= 0.0 and state == "ready" and not trial_active:
                condition_state = "idle"
                progress_ratio = 0.0
            transient_dirty = true
        if not DECORATIVE_MOTION.enabled:
            if not _static_settled or not is_zero_approx(_sway_angle) or not is_zero_approx(_strike_amp):
                _static_settled = true
                _sway_angle = 0.0
                _strike_amp = 0.0
                queue_redraw()
            elif transient_dirty:
                queue_redraw()
            return
        _static_settled = false
        if transient_dirty:
            queue_redraw()
        if state == "cleared" and not trial_active and _strike_amp <= 0.01 and _victory_burst_timer <= 0.0 and _fail_cue_timer <= 0.0:
            if not is_zero_approx(_sway_angle):
                _sway_angle = 0.0
                queue_redraw()
            return
        if not motion.step(self, delta, _local_bounds):
            return
        var next_angle := 0.0
        if _strike_amp > 0.01:
            _strike_amp = maxf(0.0, _strike_amp - 0.032)
            next_angle = sin(motion.elapsed * 14.0) * 0.16 * _strike_amp
        elif state != "cleared":
            next_angle = sin(motion.elapsed * 1.6) * 0.028
        if absf(next_angle - _sway_angle) > 0.001 or state != "cleared":
            _sway_angle = next_angle
            queue_redraw()

    func _draw() -> void:
        _draw_count += 1
        var pal: Dictionary = REGION_PALETTES.get(region_theme, REGION_PALETTES["moss"])
        var reduced_flash := VisualCraft.is_reduced_flash(self)
        var prims := 0
        var iron: Color = pal["iron"]
        var stone: Color = pal["stone"]
        var stone_hi: Color = pal["stone_hi"]
        var bronze_dark: Color = pal["bronze_dark"] if state != "cleared" else Color("#35403b")
        var bronze_mid: Color = pal["bronze_mid"] if state != "cleared" else Color("#54665c")
        var bronze_hi: Color = pal["bronze_hi"] if state != "cleared" else Color("#95aa9d")
        var silk_col: Color = pal["silk"] if state != "cleared" else Color("#784850")
        var accent: Color = pal["accent"]
        var gold: Color = pal["gold"]
        var wax: Color = pal["wax"]
        var pulse := 0.58 if (not DECORATIVE_MOTION.enabled or state == "cleared") else 0.58 + 0.28 * sin(motion.elapsed * 2.6)

        # Stepped forged stone-and-bronze trial stele plinth & backing tablet
        draw_rect(Rect2(-28.0, 28.0, 56.0, 12.0), stone)
        draw_rect(Rect2(-24.0, 24.0, 48.0, 5.0), stone_hi)
        draw_line(Vector2(-28.0, 28.0), Vector2(28.0, 28.0), bronze_hi, 1.8)
        draw_colored_polygon(PackedVector2Array([
            Vector2(-21.0, 24.0), Vector2(-21.0, -34.0), Vector2(-12.0, -46.0),
            Vector2(12.0, -46.0), Vector2(21.0, -34.0), Vector2(21.0, 24.0)
        ]), stone.darkened(0.22))
        prims += 4
        # Wrought-iron & bronze gallows arch framing the trial bell
        var arch_pts := PackedVector2Array([
            Vector2(-20.0, 26.0), Vector2(-20.0, -34.0), Vector2(-11.0, -45.0),
            Vector2(11.0, -45.0), Vector2(20.0, -34.0), Vector2(20.0, 26.0)
        ])
        draw_polyline(arch_pts, iron, 4.5)
        draw_polyline(arch_pts, stone_hi, 1.5)
        draw_line(Vector2(-16.0, -36.0), Vector2(16.0, -36.0), iron, 3.0)
        prims += 3

        # Pediment relief medallion with distinct challenge-type glyph
        draw_circle(Vector2(0.0, -56.0), 11.5, iron)
        draw_arc(Vector2(0.0, -56.0), 11.5, 0.0, TAU, 20, bronze_hi, 1.8)
        prims += 2 + VisualCraft.draw_relief_glyph(self, Vector2(0.0, -56.0), glyph_type, gold if state != "cleared" else bronze_hi, silk_col if glyph_type == "no_heal" else accent, 0.88)

        # Twin flanking forged bronze brazier bowls
        var flame_outer := Color("#d4783b")
        var flame_core := Color("#f5d682")
        if condition_state == "failed" or _fail_cue_timer > 0.0:
            flame_outer = Color("#6e4c52")
            flame_core = Color("#a8646a")
        elif condition_state == "warning":
            flame_outer = Color("#e05e34")
            flame_core = Color("#ffd98a")
        elif trial_active:
            flame_outer = silk_col.lerp(gold, 0.35)
            flame_core = Color("#fff0bc")
        elif state == "cleared":
            flame_outer = Color("#5f8a78")
            flame_core = Color("#a6cbb9")
        var flame_h := 13.0 if trial_active else (7.0 if state == "cleared" else 10.0)
        if DECORATIVE_MOTION.enabled and state != "cleared":
            flame_h += sin(motion.elapsed * 5.2) * 1.6
        for side: float in [-1.0, 1.0]:
            var bx := side * 26.0
            draw_colored_polygon(PackedVector2Array([
                Vector2(bx - 6.0, -14.0), Vector2(bx + 6.0, -14.0),
                Vector2(bx + 4.0, -8.0), Vector2(bx - 4.0, -8.0)
            ]), bronze_mid)
            draw_line(Vector2(bx - 6.5, -14.0), Vector2(bx + 6.5, -14.0), bronze_hi, 1.6)
            draw_colored_polygon(PackedVector2Array([
                Vector2(bx - 4.0, -14.0), Vector2(bx, -14.0 - flame_h), Vector2(bx + 4.0, -14.0)
            ]), flame_outer)
            draw_colored_polygon(PackedVector2Array([
                Vector2(bx - 2.0, -14.0), Vector2(bx, -14.0 - flame_h * 0.58), Vector2(bx + 2.0, -14.0)
            ]), flame_core)
            prims += 4

        # Radial progress / timer arc ring & condition-intact vs warning vs failed cues
        var ring_center := Vector2(0.0, -10.0)
        if trial_active or grace_ratio > 0.01 or _fail_cue_timer > 0.0:
            var track_alpha := 0.28 if reduced_flash else 0.42
            draw_arc(ring_center, 33.0, 0.0, TAU, 32, Color(bronze_hi.r, bronze_hi.g, bronze_hi.b, track_alpha), 2.2)
            prims += 1
            if _fail_cue_timer > 0.0 or condition_state == "failed":
                var fail_ratio := clampf(_fail_cue_timer / FAIL_CUE_DURATION, 0.25, 1.0)
                var fail_col := Color(0.84, 0.24, 0.30, (0.45 if reduced_flash else 0.80) * fail_ratio)
                draw_arc(ring_center, 33.0, 0.0, TAU, 24, fail_col, 2.8)
                draw_line(ring_center + Vector2(-13.0, -13.0), ring_center + Vector2(13.0, 13.0), fail_col, 2.4)
                draw_line(ring_center + Vector2(13.0, -13.0), ring_center + Vector2(-13.0, 13.0), fail_col, 2.4)
                prims += 3
            else:
                var sweep := maxf(0.18, TAU * progress_ratio)
                var prog_col := Color("#54c98f") if condition_state == "intact" else Color("#f0a642")
                if reduced_flash:
                    prog_col.a = 0.72
                draw_arc(ring_center, 33.0, -PI * 0.5, -PI * 0.5 + sweep, 28, prog_col, 3.0)
                # Top condition-intact diamond pip
                draw_colored_polygon(PackedVector2Array([
                    ring_center + Vector2(0.0, -38.0), ring_center + Vector2(4.0, -33.0),
                    ring_center + Vector2(0.0, -28.0), ring_center + Vector2(-4.0, -33.0)
                ]), prog_col)
                prims += 2
                if grace_ratio > 0.01:
                    var timer_col := Color(0.95, 0.58, 0.26, 0.62 if reduced_flash else 0.92)
                    draw_arc(ring_center, 39.0, -PI * 0.5, -PI * 0.5 - TAU * grace_ratio, 28, timer_col, 2.6)
                    prims += 1
        elif state != "cleared":
            var ring_r := 23.0 if state == "ready" else 27.0
            var ring_alpha := (0.20 if reduced_flash else 0.34) * pulse
            draw_arc(ring_center, ring_r, 0.0, TAU, 28, Color(gold.r, gold.g, gold.b, ring_alpha), 2.0)
            prims += 1

        # Hand-drawn Echo Trial Bell (A-057 cell 0: echo) planted on the stepped stele plinth,
        # with swinging clapper/tassel accents and clean procedural fallback.
        var bell_tint := Color(0.68, 0.78, 0.72, 1.0) if state == "cleared" else Color.WHITE.lerp(gold, 0.10)
        bell_tint.a = 1.0
        if RELIC_ART.draw_anchored(self, "A-057", 0, Vector2(0.0, 28.0), Vector2(0.76, 0.76), bell_tint, true):
            var clapper_dx := sin(_sway_angle) * 24.0
            draw_circle(Vector2(-19.0, 26.0), 2.0, bronze_hi)
            draw_circle(Vector2(19.0, 26.0), 2.0, bronze_hi)
            draw_line(Vector2(0.0, 2.0), Vector2(clapper_dx, 10.0), iron, 2.0)
            draw_circle(Vector2(clapper_dx, 11.0), 3.0, bronze_hi if state != "cleared" else stone_hi)
            draw_line(Vector2(clapper_dx, 14.0), Vector2(clapper_dx * 1.25, 22.0), silk_col, 2.0)
            prims += 6
        else:
            # Hanging flared bronze echo bell pivoted at top crossbeam
            draw_set_transform(Vector2(0.0, -36.0), _sway_angle, Vector2.ONE)
            draw_line(Vector2(0.0, 0.0), Vector2(0.0, 10.0), silk_col, 2.5)
            draw_arc(Vector2(0.0, 11.0), 4.2, PI, TAU, 10, bronze_hi, 2.0)
            var bell_body := PackedVector2Array([
                Vector2(-7.0, 13.0), Vector2(7.0, 13.0),
                Vector2(11.0, 28.0), Vector2(16.0, 39.0),
                Vector2(-16.0, 39.0), Vector2(-11.0, 28.0)
            ])
            draw_colored_polygon(bell_body, bronze_mid)
            draw_colored_polygon(PackedVector2Array([
                Vector2(-6.0, 14.0), Vector2(-1.5, 14.0),
                Vector2(-4.5, 38.0), Vector2(-13.0, 38.0)
            ]), bronze_hi)
            draw_colored_polygon(PackedVector2Array([
                Vector2(3.0, 14.0), Vector2(6.5, 14.0),
                Vector2(14.5, 38.0), Vector2(7.0, 38.0)
            ]), bronze_dark)
            draw_line(Vector2(-10.0, 25.0), Vector2(10.0, 25.0), bronze_dark, 2.0)
            draw_line(Vector2(-15.5, 38.5), Vector2(15.5, 38.5), bronze_hi, 2.2)
            draw_polyline(bell_body, bronze_dark, 1.6)
            draw_line(Vector2(0.0, 38.0), Vector2(0.0, 45.0), iron, 2.2)
            draw_circle(Vector2(0.0, 46.0), 3.4, bronze_hi if state != "cleared" else stone_hi)
            if challenge_kind == "tracking_hunt" or challenge_kind == "optional_boss":
                draw_line(Vector2(0.0, 49.0), Vector2(0.0, 56.0), silk_col, 2.0)
            draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
            prims += 11

        # Permanent ceremonial wax-and-gold completion seal on plinth when cleared
        if state == "cleared":
            draw_line(Vector2(-4.0, 35.0), Vector2(-10.0, 45.0), gold, 2.2)
            draw_line(Vector2(4.0, 35.0), Vector2(10.0, 45.0), silk_col, 2.2)
            draw_circle(Vector2(0.0, 33.0), 7.0, wax)
            draw_arc(Vector2(0.0, 33.0), 7.0, 0.0, TAU, 16, gold, 1.8)
            draw_circle(Vector2(0.0, 33.0), 2.5, gold)
            prims += 5

        # Transient ceremonial wax-and-gold victory seal burst (expires cleanly even under reduced motion)
        var burst_active := _victory_burst_timer > 0.0
        if burst_active:
            var t := 1.0 - clampf(_victory_burst_timer / VICTORY_BURST_DURATION, 0.0, 1.0)
            var fade := clampf(1.0 - t, 0.0, 1.0)
            var calm := reduced_flash or not DECORATIVE_MOTION.enabled
            var burst_r := 38.0 if calm else (18.0 + t * 50.0)
            var burst_alpha := (0.42 if calm else 0.85) * fade
            draw_arc(ring_center, burst_r, 0.0, TAU, 28, Color(gold.r, gold.g, gold.b, burst_alpha), 2.6)
            draw_arc(ring_center, burst_r * 0.72, 0.0, TAU, 24, Color(wax.r, wax.g, wax.b, burst_alpha), 2.2)
            for ray_i in range(8):
                var ang := float(ray_i) * PI * 0.25
                var dir := Vector2(cos(ang), sin(ang))
                var r0 := burst_r * 0.55
                var r1 := burst_r + (6.0 if calm else 12.0 * fade)
                draw_line(ring_center + dir * r0, ring_center + dir * r1, Color(gold.r, gold.g, gold.b, burst_alpha * 0.9), 2.0)
            prims += 10

        _last_draw_primitives = prims
        _last_draw_reduced_flash = reduced_flash
        _last_draw_glyph = glyph_type
        _last_draw_condition = condition_state
        _last_victory_burst_active = burst_active


class ChallengeLockSealVisual extends Node2D:
    var lock_size := Vector2(42.0, 220.0)
    var region_theme := "moss"
    var _draw_count := 0

    func _init() -> void:
        name = "ChallengeLockSealVisual"

    func configure(size_value: Vector2, region_id: String = "") -> void:
        lock_size = size_value
        region_theme = VisualCraft.canonical_region_theme(region_id)
        z_index = 7
        queue_redraw()

    func _draw() -> void:
        _draw_count += 1
        var pal: Dictionary = REGION_PALETTES.get(region_theme, REGION_PALETTES["moss"])
        var half := lock_size * 0.5
        var bronze_mid: Color = pal["bronze_mid"]
        var bronze_hi: Color = pal["bronze_hi"]
        var silk: Color = pal["silk"]
        var wax: Color = pal["wax"]
        var gold: Color = pal["gold"]
        # Forged bronze cross-clamps & taut crimson-silk barrier cords
        draw_rect(Rect2(-half.x, -half.y, lock_size.x, lock_size.y), Color(0.10, 0.06, 0.08, 0.42))
        draw_line(Vector2(-half.x + 2.0, -half.y), Vector2(-half.x + 2.0, half.y), bronze_hi, 2.2)
        draw_line(Vector2(half.x - 2.0, -half.y), Vector2(half.x - 2.0, half.y), bronze_hi, 2.2)
        for frac: float in [-0.34, 0.0, 0.34]:
            var y := half.y * frac * 2.0
            draw_rect(Rect2(-half.x - 2.0, y - 4.0, lock_size.x + 4.0, 8.0), bronze_mid)
            draw_line(Vector2(-half.x - 2.0, y - 4.0), Vector2(half.x + 2.0, y - 4.0), bronze_hi, 1.5)
        draw_line(Vector2(-half.x + 3.0, -half.y * 0.68), Vector2(half.x - 3.0, half.y * 0.68), silk, 2.6)
        draw_line(Vector2(half.x - 3.0, -half.y * 0.68), Vector2(-half.x + 3.0, half.y * 0.68), silk, 2.6)
        # Central crimson wax lock seal (A-071 wax_seal medallion with procedural fallback)
        if not RELIC_ART.draw_centered(self, "A-071", 23, Vector2.ZERO, Vector2(26.0, 26.0), Color.WHITE, true):
            draw_circle(Vector2.ZERO, 10.5, wax)
            draw_arc(Vector2.ZERO, 10.5, 0.0, TAU, 16, gold, 2.0)
            draw_circle(Vector2.ZERO, 3.2, gold)


class ChallengeVictorySealBurst extends Node2D:
    const DURATION := 0.85
    var region_theme := "moss"
    var glyph_type := "combat_wave"
    var _remaining := DURATION
    var _draw_count := 0
    var _last_draw_reduced_flash := false

    func _init() -> void:
        name = "ChallengeVictorySealBurst"

    func configure(region_id: String = "", glyph_value: String = "combat_wave") -> void:
        region_theme = VisualCraft.canonical_region_theme(region_id)
        glyph_type = glyph_value if TRIAL_GLYPH_TYPES.has(glyph_value) else "combat_wave"
        _remaining = DURATION
        z_index = 12
        queue_redraw()

    func _process(delta: float) -> void:
        var step_dt := clampf(delta, 0.0, 0.1) if (is_finite(delta) and delta > 0.0) else 0.0
        if step_dt <= 0.0:
            return
        _remaining = maxf(0.0, _remaining - step_dt)
        if _remaining <= 0.0:
            queue_free()
            return
        queue_redraw()

    func _draw() -> void:
        _draw_count += 1
        var pal: Dictionary = REGION_PALETTES.get(region_theme, REGION_PALETTES["moss"])
        var reduced_flash := VisualCraft.is_reduced_flash(self)
        _last_draw_reduced_flash = reduced_flash
        var calm := reduced_flash or not DECORATIVE_MOTION.enabled
        var t := 1.0 - clampf(_remaining / DURATION, 0.0, 1.0)
        var fade := clampf(1.0 - t, 0.0, 1.0)
        var gold: Color = pal["gold"]
        var wax: Color = pal["wax"]
        var silk: Color = pal["silk"]
        var outer_r := 44.0 if calm else (18.0 + t * 56.0)
        var alpha := (0.45 if calm else 0.90) * fade
        draw_arc(Vector2.ZERO, outer_r, 0.0, TAU, 28, Color(gold.r, gold.g, gold.b, alpha), 2.8)
        draw_arc(Vector2.ZERO, outer_r * 0.68, 0.0, TAU, 24, Color(silk.r, silk.g, silk.b, alpha * 0.92), 2.2)
        var seal_dim := 28.0 * (0.9 + 0.15 * fade)
        if not RELIC_ART.draw_centered(self, "A-071", 23, Vector2.ZERO, Vector2(seal_dim, seal_dim), Color(1.0, 1.0, 1.0, alpha), true):
            draw_circle(Vector2.ZERO, 13.0 * (0.9 + 0.15 * fade), Color(wax.r, wax.g, wax.b, alpha))
            draw_arc(Vector2.ZERO, 13.0, 0.0, TAU, 18, Color(gold.r, gold.g, gold.b, alpha), 2.0)
        VisualCraft.draw_relief_glyph(self, Vector2.ZERO, glyph_type, Color(gold.r, gold.g, gold.b, alpha), Color(1.0, 0.92, 0.78, alpha * 0.85), 0.78)
        for ray_i in range(8):
            var ang := float(ray_i) * PI * 0.25
            var dir := Vector2(cos(ang), sin(ang))
            draw_line(dir * (outer_r * 0.58), dir * (outer_r + (6.0 if calm else 14.0 * fade)), Color(gold.r, gold.g, gold.b, alpha * 0.88), 2.0)


class ChallengeBoundaryBannersVisual extends Node2D:
    var left_pole_x := -180.0
    var right_pole_x := 180.0
    var region_theme := "moss"
    var glyph_type := "combat_wave"
    var progress_ratio := 0.0
    var grace_ratio := 0.0
    var condition_state := "intact"
    var motion := DECORATIVE_MOTION.new()
    var _static_settled := false
    var _local_bounds: Array[Rect2] = [Rect2(-240.0, -160.0, 480.0, 200.0)]
    var _draw_count := 0
    var _last_draw_primitives := 0
    var _last_draw_reduced_flash := false

    func _init() -> void:
        name = "ChallengeBoundaryBanners"

    func configure(left_x_local: float, right_x_local: float, region_id: String = "", glyph_value: String = "combat_wave") -> void:
        left_pole_x = minf(left_x_local, right_x_local)
        right_pole_x = maxf(left_x_local, right_x_local)
        if right_pole_x - left_pole_x < 96.0:
            var mid := (left_pole_x + right_pole_x) * 0.5
            left_pole_x = mid - 48.0
            right_pole_x = mid + 48.0
        region_theme = VisualCraft.canonical_region_theme(region_id)
        glyph_type = glyph_value if TRIAL_GLYPH_TYPES.has(glyph_value) else "combat_wave"
        _local_bounds = [Rect2(left_pole_x - 48.0, -152.0, (right_pole_x - left_pole_x) + 96.0, 196.0)]
        z_index = 5
        queue_redraw()

    func set_trial_state(ratio: float, cond_state: String = "intact", grace_val: float = 0.0) -> void:
        var next_ratio := clampf(ratio, 0.0, 1.0)
        var next_grace := clampf(grace_val, 0.0, 1.0)
        if condition_state == cond_state and absf(progress_ratio - next_ratio) < 0.002 and absf(grace_ratio - next_grace) < 0.002:
            return
        progress_ratio = next_ratio
        grace_ratio = next_grace
        condition_state = cond_state
        queue_redraw()

    func _process(delta: float) -> void:
        if not DECORATIVE_MOTION.enabled:
            if not _static_settled:
                _static_settled = true
                queue_redraw()
            return
        _static_settled = false
        if motion.step(self, delta, _local_bounds):
            queue_redraw()

    func _draw() -> void:
        _draw_count += 1
        var pal: Dictionary = REGION_PALETTES.get(region_theme, REGION_PALETTES["moss"])
        var reduced_flash := VisualCraft.is_reduced_flash(self)
        var prims := 0
        var iron: Color = pal["iron"]
        var stone: Color = pal["stone"]
        var bronze_mid: Color = pal["bronze_mid"]
        var bronze_hi: Color = pal["bronze_hi"]
        var silk: Color = pal["silk"]
        var gold: Color = pal["gold"]
        var state_col := Color("#54c98f") if condition_state == "intact" else (Color("#f0a642") if condition_state == "warning" else Color("#d63d4a"))
        var flutter := 0.0 if not DECORATIVE_MOTION.enabled else sin(motion.elapsed * 3.0) * 3.2
        # Taut crimson-silk & brass ground threshold line across active trial zone
        var cord_alpha := 0.55 if reduced_flash else 0.82
        draw_line(Vector2(left_pole_x, 34.0), Vector2(right_pole_x, 34.0), Color(silk.r, silk.g, silk.b, cord_alpha), 2.2)
        draw_line(Vector2(left_pole_x, 37.0), Vector2(right_pole_x, 37.0), Color(bronze_hi.r, bronze_hi.g, bronze_hi.b, cord_alpha * 0.72), 1.4)
        prims += 2
        # Forged brass & crimson-silk boundary standard poles marking both flanks
        for pole_idx in range(2):
            var px := left_pole_x if pole_idx == 0 else right_pole_x
            var inward := 1.0 if pole_idx == 0 else -1.0
            draw_rect(Rect2(px - 10.0, 26.0, 20.0, 12.0), stone)
            draw_line(Vector2(px - 10.0, 26.0), Vector2(px + 10.0, 26.0), bronze_hi, 1.8)
            draw_line(Vector2(px, 26.0), Vector2(px, -112.0), iron, 4.6)
            draw_line(Vector2(px - 1.0, 24.0), Vector2(px - 1.0, -110.0), bronze_hi, 1.5)
            # Bell-spearhead brass finial & crossbar
            draw_colored_polygon(PackedVector2Array([
                Vector2(px, -126.0), Vector2(px + 5.5, -112.0), Vector2(px - 5.5, -112.0)
            ]), bronze_hi)
            draw_line(Vector2(px - 6.0, -96.0), Vector2(px + inward * 30.0, -96.0), bronze_mid, 2.8)
            # Crimson-silk boundary pennant bearing trial relief glyph
            var cloth := PackedVector2Array([
                Vector2(px + inward * 3.0, -94.0),
                Vector2(px + inward * 28.0, -94.0),
                Vector2(px + inward * (28.0 + flutter), -32.0),
                Vector2(px + inward * (15.5 + flutter * 0.7), -44.0),
                Vector2(px + inward * (3.0 + flutter * 0.35), -32.0),
            ])
            draw_colored_polygon(cloth, silk.darkened(0.18))
            draw_polyline(cloth, gold, 1.6)
            prims += 8
            prims += VisualCraft.draw_relief_glyph(self, Vector2(px + inward * (15.5 + flutter * 0.35), -68.0), glyph_type, gold, bronze_hi, 0.72)
            # Boundary integrity beacon lantern + timer grace halo
            var lantern_pos := Vector2(px, -104.0)
            draw_circle(lantern_pos, 4.6, state_col)
            if grace_ratio > 0.01:
                var arc_a := 0.52 if reduced_flash else 0.90
                draw_arc(lantern_pos, 10.5, -PI * 0.5, -PI * 0.5 - TAU * grace_ratio, 18, Color(state_col.r, state_col.g, state_col.b, arc_a), 2.2)
                prims += 1
            prims += 1
        _last_draw_primitives = prims
        _last_draw_reduced_flash = reduced_flash


class HuntEmberTrackVisual extends Node2D:
    var traced := false
    var motion := DECORATIVE_MOTION.new()
    var _static_settled := false
    var _local_bounds: Array[Rect2] = [Rect2(-32.0, -24.0, 64.0, 60.0)]
    var _draw_count := 0

    func configure(found_value: bool) -> void:
        traced = found_value
        queue_redraw()

    func set_traced(found_value: bool) -> void:
        traced = found_value
        queue_redraw()

    func _process(delta: float) -> void:
        if traced:
            return
        if not DECORATIVE_MOTION.enabled:
            if not _static_settled:
                _static_settled = true
                queue_redraw()
            return
        _static_settled = false
        if motion.step(self, delta, _local_bounds):
            queue_redraw()

    func _draw() -> void:
        _draw_count += 1
        var reduced_flash := VisualCraft.is_reduced_flash(self)
        var scorch := Color("#1c1718")
        var ash := Color("#4c4544")
        var ember_core := Color("#e87a42") if not traced else Color("#6e534a")
        var ember_hi := Color("#f5c26b") if not traced else Color("#9e8074")
        var thread_col := Color("#c44552") if not traced else Color("#8a4650")
        var breath := 0.68 if (traced or reduced_flash or not DECORATIVE_MOTION.enabled) else 0.70 + 0.30 * sin(motion.elapsed * 2.8)
        var track_tint := Color(0.56, 0.52, 0.56, 0.90) if traced else Color(1.0, 0.92 + 0.08 * breath, 0.86 + 0.14 * breath, 1.0)
        if not RELIC_ART.draw_anchored(self, "A-057", 1, Vector2(0.0, 30.0), Vector2(0.56, 0.44), track_tint, true):
            draw_colored_polygon(PackedVector2Array([
                Vector2(-24.0, 22.0), Vector2(-14.0, 12.0), Vector2(12.0, 11.0),
                Vector2(24.0, 21.0), Vector2(16.0, 28.0), Vector2(-18.0, 28.0)
            ]), scorch)
            for offset: float in [-10.0, -2.0, 7.0]:
                draw_line(Vector2(offset - 5.0, 24.0), Vector2(offset + 5.0, 14.0), ash, 2.0)
            draw_circle(Vector2(0.0, 17.0), 8.5, Color(ember_core.r, ember_core.g, ember_core.b, (0.28 if reduced_flash else 0.42) * breath))
            draw_colored_polygon(PackedVector2Array([
                Vector2(-7.0, 20.0), Vector2(-2.0, 12.0), Vector2(5.0, 14.0), Vector2(8.0, 21.0), Vector2(0.0, 23.0)
            ]), ember_core)
            draw_circle(Vector2(-1.0, 17.0), 3.0, Color(ember_hi.r, ember_hi.g, ember_hi.b, breath))
            draw_polyline(PackedVector2Array([
                Vector2(-14.0, 19.0), Vector2(-4.0, 14.0), Vector2(6.0, 18.0), Vector2(15.0, 13.0)
            ]), thread_col, 2.0)
        else:
            draw_circle(Vector2(0.0, 17.0), 10.0, Color(ember_core.r, ember_core.g, ember_core.b, (0.14 if reduced_flash else 0.24) * breath))
        if not traced:
            var lift := 0.0 if not DECORATIVE_MOTION.enabled else sin(motion.elapsed * 2.2) * 3.5
            draw_circle(Vector2(-9.0, 3.0 - lift), 2.0, Color(ember_hi.r, ember_hi.g, ember_hi.b, 0.82 * breath))
            draw_circle(Vector2(7.0, -3.0 + lift * 0.7), 1.8, Color(ember_core.r, ember_core.g, ember_core.b, 0.78 * breath))
            draw_circle(Vector2(1.0, -10.0 - lift * 0.5), 1.5, Color(ember_hi.r, ember_hi.g, ember_hi.b, 0.65 * breath))
        else:
            draw_line(Vector2(0.0, 2.0), Vector2(0.0, 20.0), Color("#8e6d3e"), 2.0)
            draw_arc(Vector2(0.0, 6.0), 4.5, 0.0, TAU, 12, thread_col, 1.8)


class FragileCourierVesselVisual extends Node2D:
    var motion := DECORATIVE_MOTION.new()
    var _static_settled := false
    var _local_bounds: Array[Rect2] = [Rect2(-24.0, -24.0, 48.0, 48.0)]
    var _draw_count := 0

    func _ready() -> void:
        name = "FragileCourierVessel"
        position = Vector2(-22.0, -56.0)
        z_index = 14
        queue_redraw()

    func _process(delta: float) -> void:
        if not DECORATIVE_MOTION.enabled:
            if not _static_settled:
                _static_settled = true
                queue_redraw()
            return
        _static_settled = false
        if motion.step(self, delta, _local_bounds):
            queue_redraw()

    func _draw() -> void:
        _draw_count += 1
        var reduced_flash := VisualCraft.is_reduced_flash(self)
        var bob := sin(motion.elapsed * 3.2) * 2.5 if DECORATIVE_MOTION.enabled else 0.0
        var center := Vector2(0.0, bob)
        draw_circle(center, 11.5, Color(0.72, 0.94, 0.88, 0.14 if reduced_flash else 0.24))
        draw_arc(center, 11.5, 0.0, TAU, 16, Color(0.84, 0.72, 0.42, 0.55), 1.4)
        if not RELIC_ART.draw_centered(self, "A-057", 2, center, Vector2(22.0, 34.0), Color.WHITE, true):
            draw_colored_polygon(PackedVector2Array([
                center + Vector2(0.0, -10.0), center + Vector2(7.0, -2.0),
                center + Vector2(4.0, 8.0), center + Vector2(-4.0, 8.0), center + Vector2(-7.0, -2.0)
            ]), Color(0.86, 0.97, 0.94, 0.92))
            draw_rect(Rect2(center + Vector2(-3.0, -13.0), Vector2(6.0, 3.5)), Color("#d8b66c"))
            draw_polyline(PackedVector2Array([
                center + Vector2(-5.0, -2.0), center + Vector2(0.0, -6.0), center + Vector2(5.0, -2.0)
            ]), Color("#c44552"), 1.6)


class GrandHuntCrimsonTrailVisual extends Node2D:
    var lair_direction := 1
    var motion := DECORATIVE_MOTION.new()
    var _static_settled := false
    var _local_bounds: Array[Rect2] = [Rect2(-34.0, 0.0, 68.0, 36.0)]
    var _draw_count := 0

    func configure(dir_value: int) -> void:
        lair_direction = -1 if dir_value < 0 else 1
        queue_redraw()

    func _process(delta: float) -> void:
        if not DECORATIVE_MOTION.enabled:
            if not _static_settled:
                _static_settled = true
                queue_redraw()
            return
        _static_settled = false
        if motion.step(self, delta, _local_bounds):
            queue_redraw()

    func _draw() -> void:
        _draw_count += 1
        var reduced_flash := VisualCraft.is_reduced_flash(self)
        var dir_f := float(lair_direction)
        var pulse := 0.72 if (reduced_flash or not DECORATIVE_MOTION.enabled) else 0.72 + 0.26 * sin(motion.elapsed * 3.4)
        var crimson := Color(0.86, 0.18, 0.26, pulse)
        var bright := Color(1.0, 0.44, 0.48, pulse * (0.8 if reduced_flash else 1.0))
        var trail_tint := Color(1.0, 0.92, 0.94, clampf(pulse + 0.22, 0.70, 1.0))
        if RELIC_ART.draw_centered(self, "A-057", 3, Vector2(0.0, 17.0), Vector2(36.0, 38.0), trail_tint, true, lair_direction > 0):
            draw_circle(Vector2(14.0 * dir_f, 18.0), 2.4, bright)
        else:
            draw_colored_polygon(PackedVector2Array([
                Vector2(-22.0, 22.0), Vector2(22.0, 22.0), Vector2(18.0, 27.0), Vector2(-18.0, 27.0)
            ]), Color(0.18, 0.06, 0.08, 0.76))
            draw_polyline(PackedVector2Array([
                Vector2(-18.0 * dir_f, 22.0), Vector2(-4.0 * dir_f, 17.0),
                Vector2(10.0 * dir_f, 19.0), Vector2(24.0 * dir_f, 14.0)
            ]), crimson, 2.8)
            draw_polyline(PackedVector2Array([
                Vector2(14.0 * dir_f, 10.0), Vector2(25.0 * dir_f, 14.0), Vector2(15.0 * dir_f, 20.0)
            ]), bright, 2.2)
            draw_circle(Vector2(-8.0 * dir_f, 20.0), 3.0, bright)
            draw_circle(Vector2(6.0 * dir_f, 18.0), 2.4, crimson)
## Optional challenges: shrines, hunt tracks, the locked arena, and first-clear rewards.
## Moved out of main_level.gd unchanged in behaviour; the level keeps one-line
## methods of the same names, so callers and validations are unaffected.

static func optional_challenge(level: Node, challenge_id: String) -> Dictionary:
    for entry in level.config.get("optional_challenges", []):
        if entry is Dictionary and String(entry.get("id", "")) == challenge_id:
            return entry
    return {}


static func challenge_shrine_from_interactive(level: Node, data: Dictionary) -> void:
    # Allow authored interactives of kind challenge_shrine to reuse the same path.
    var challenge: Dictionary = level._optional_challenge(String(data.get("challenge_id", "")))
    if challenge.is_empty():
        challenge = {"id": String(data.get("challenge_id", data.get("id", ""))), "shrine": data, "clear_flag": String(data.get("clear_flag", "")), "name": String(data.get("label", "可选挑战"))}
    level._challenge_shrine(challenge)


static func challenge_shrine(level: Node, challenge: Dictionary) -> void:
    var shrine: Dictionary = challenge.get("shrine", {})
    if shrine.is_empty():
        return
    var area := Area2D.new()
    var shrine_id := String(shrine.get("id", "challenge_shrine_%s" % String(challenge.get("id", "trial"))))
    area.name = shrine_id
    area.position = level._vec2(shrine.get("position", [0, 0]))
    area.set_meta("kind", "challenge_shrine")
    area.set_meta("challenge_id", String(challenge.get("id", "")))
    area.set_meta("object_id", "interactable/" + shrine_id)
    var cleared := bool(level.story_flags.get(String(challenge.get("clear_flag", "")), false))
    var label := String(shrine.get("label", String(challenge.get("name", "可选挑战"))))
    var claim_pending:=bool(level.story_flags.get(level._challenge_pending_flag(challenge),false)) and not cleared
    if claim_pending:label="%s · 胜利待记录" % String(challenge.get("name","可选挑战"))
    if cleared:
        label = "%s · 已清" % String(challenge.get("name", "可选挑战"))
    area.set_meta("label", label)
    area.set_meta("interaction_label", label + (" · 回访" if cleared else " · 领取首清" if claim_pending else " · F 敲响"))
    var shape := CollisionShape2D.new()
    var rectangle := RectangleShape2D.new()
    rectangle.size = Vector2(54, 78)
    shape.shape = rectangle
    area.add_child(shape)
    var visual := EchoTrialBellVisual.new()
    visual.name = "ChallengeShrineVisual"
    var region_id := String(level.config.get("id", "")) if level.get("config") is Dictionary else ""
    visual.configure("cleared" if cleared else ("pending" if claim_pending else "ready"), String(challenge.get("kind", "arena")), region_id, resolve_trial_glyph_type(challenge))
    visual.z_index = 6
    area.add_child(visual)
    level._add_wayfinding(area)
    area.body_entered.connect(level._on_interactable_entered.bind(area))
    area.body_exited.connect(level._on_interactable_exited.bind(area))
    LEVEL_HOST.region_parent(level).add_child(area)
    if level.metsys_bridge != null:
        var room: Dictionary = level._room_for_position(area.global_position)
        level.metsys_bridge.register_object(area, String(area.get_meta("object_id")), String(room.get("id", "")))


static func challenge_kind_label(level: Node, challenge: Dictionary) -> String:
    var kind := String(challenge.get("kind", ""))
    if kind == "optional_boss":
        return "可选首领"
    if kind == "tracking_hunt":
        return "追踪狩猎"
    return "挑战房"


static func challenge_tracks_ready(level: Node, challenge: Dictionary) -> bool:
    var tracks = challenge.get("tracks", [])
    if not (tracks is Array) or tracks.is_empty():
        return true
    for track in tracks:
        if not (track is Dictionary):
            continue
        var flag := String(track.get("flag", ""))
        if flag.is_empty() or not bool(level.story_flags.get(flag, false)):
            return false
    return true


static func hunt_track(level: Node, challenge: Dictionary, track: Dictionary) -> void:
    if track.is_empty():
        return
    var track_id := String(track.get("id", ""))
    if track_id.is_empty():
        return
    var area := Area2D.new()
    area.name = track_id
    area.position = level._vec2(track.get("position", [0, 0]))
    area.set_meta("kind", "hunt_track")
    area.set_meta("challenge_id", String(challenge.get("id", "")))
    area.set_meta("track_flag", String(track.get("flag", "")))
    area.set_meta("track_hint", String(track.get("hint", "")))
    area.set_meta("object_id", "interactable/" + track_id)
    var found := bool(level.story_flags.get(String(track.get("flag", "")), false))
    var label := String(track.get("label", "渠影残迹"))
    if found:
        label = "%s · 已循" % label
    area.set_meta("label", label)
    area.set_meta("interaction_label", label + (" · 回看" if found else " · F 辨认"))
    var shape := CollisionShape2D.new()
    var rectangle := RectangleShape2D.new()
    rectangle.size = Vector2(48, 56)
    shape.shape = rectangle
    area.add_child(shape)
    var visual := HuntEmberTrackVisual.new()
    visual.name = "HuntTrackVisual"
    visual.configure(found)
    visual.z_index = 6
    area.add_child(visual)
    level._add_wayfinding(area)
    area.body_entered.connect(level._on_interactable_entered.bind(area))
    area.body_exited.connect(level._on_interactable_exited.bind(area))
    LEVEL_HOST.region_parent(level).add_child(area)
    if level.metsys_bridge != null:
        var room: Dictionary = level._room_for_position(area.global_position)
        level.metsys_bridge.register_object(area, String(area.get_meta("object_id")), String(room.get("id", "")))


static func activate_hunt_track(level: Node, area: Area2D) -> void:
    if area == null or not is_instance_valid(area):
        return
    if area.has_meta("grand_hunt_id"):
        var dir_word := "东侧" if int(area.get_meta("lair_direction", 1)) >= 0 else "西侧"
        level._toast("地面绯红血丝尚温，正指向%s巢穴深处！" % dir_word)
        return
    var flag := String(area.get_meta("track_flag", ""))
    var hint := String(area.get_meta("track_hint", ""))
    var challenge_id := String(area.get_meta("challenge_id", ""))
    var challenge: Dictionary = level._optional_challenge(challenge_id)
    if flag.is_empty():
        level._toast("这道残迹已经模糊了。")
        return
    var already := bool(level.story_flags.get(flag, false))
    if not already:
        level.story_flags[flag] = true
        level._save_world()
    var base_label := String(area.get_meta("label", "渠影残迹")).replace(" · 已循", "")
    area.set_meta("label", "%s · 已循" % base_label)
    area.set_meta("interaction_label", String(area.get_meta("label")) + " · 回看")
    var visual := area.get_node_or_null("HuntTrackVisual") as HuntEmberTrackVisual
    if visual != null:
        visual.set_traced(true)
    if already:
        level._toast(hint if not hint.is_empty() else "残迹已循过。")
    else:
        var ready: bool = level._challenge_tracks_ready(challenge)
        if ready and not challenge.is_empty():
            level._toast("%s · 残迹已齐 · 去敲余响钟" % String(challenge.get("name", "追踪狩猎")))
        elif not hint.is_empty():
            level._toast(hint)
        else:
            level._toast("循着残迹，猎物还在前方。")


static func activate_challenge_shrine(level: Node, area: Area2D) -> void:
    if area == null or not is_instance_valid(area):
        return
    var challenge_id := String(area.get_meta("challenge_id", ""))
    var challenge: Dictionary = level._optional_challenge(challenge_id)
    if challenge.is_empty():
        level._toast("这座余响钟已经哑了。")
        return
    var clear_flag := String(challenge.get("clear_flag", ""))
    if not clear_flag.is_empty() and bool(level.story_flags.get(clear_flag, false)):
        level._toast("%s已清·可回访，奖励不会再发。" % String(challenge.get("name", "可选挑战")))
        return
    if bool(level.story_flags.get(level._challenge_pending_flag(challenge),false)):
        level._grant_optional_challenge_reward(challenge)
        return
    if String(challenge.get("kind", "")) == "tracking_hunt" and not level._challenge_tracks_ready(challenge):
        level._toast("%s · 猎物未显形 · 先找残迹" % String(challenge.get("name", "追踪狩猎")))
        return
    if not level.active_challenge_id.is_empty():
        level._toast("先了结当前的可选挑战。")
        return
    level._start_optional_challenge(challenge)


static func challenge_lock_inside_x(level: Node, challenge: Dictionary, lock_rect: Rect2) -> float:
    # Prefer shrine / enemy centroid so the push side matches the trial chamber,
    # not a hard-coded "always right of the wall".
    var anchor_x := lock_rect.get_center().x
    var shrine: Dictionary = challenge.get("shrine", {})
    if shrine is Dictionary and shrine.has("position"):
        anchor_x = level._vec2(shrine.get("position", [anchor_x, 0])).x
    else:
        var sum_x := 0.0
        var count := 0
        for spawn in challenge.get("enemies", []):
            if spawn is Dictionary and spawn.has("position"):
                sum_x += level._vec2(spawn.get("position", [anchor_x, 0])).x
                count += 1
        if count > 0:
            anchor_x = sum_x / float(count)
    var authored := String(challenge.get("lock_inside", "")).strip_edges().to_lower()
    if authored == "left" or authored == "right":
        if authored == "left":
            return lock_rect.position.x - 54.0
        return lock_rect.position.x + lock_rect.size.x + 54.0
    if anchor_x < lock_rect.position.x:
        return lock_rect.position.x - 54.0
    return lock_rect.position.x + lock_rect.size.x + 54.0


static func is_optional_challenge_spawn(level: Node, spawn_id: String) -> bool:
    if level.challenge_alive_ids.has(spawn_id):
        return true
    if is_grand_hunt_spawn_id(level, spawn_id):
        return true
    for entry in level.config.get("optional_challenges", []):
        if not (entry is Dictionary):
            continue
        for spawn in entry.get("enemies", []):
            if spawn is Dictionary and String(spawn.get("id", "")) == spawn_id:
                return true
    return false


static func _level_region_id(level: Node) -> String:
    return String(level.config.get("id", "")) if (level != null and level.get("config") is Dictionary) else ""


static func _active_shrine_visual(level: Node, challenge: Dictionary) -> EchoTrialBellVisual:
    if level == null or challenge.is_empty():
        return null
    var shrine_data: Dictionary = challenge.get("shrine", {})
    var shrine_id := String(shrine_data.get("id", "challenge_shrine_%s" % String(challenge.get("id", ""))))
    if shrine_id.is_empty():
        return null
    var shrine_node := LEVEL_HOST.find(level, NodePath(shrine_id))
    if shrine_node != null and is_instance_valid(shrine_node):
        return shrine_node.get_node_or_null("ChallengeShrineVisual") as EchoTrialBellVisual
    return null


static func _clear_challenge_boundary_banners(level: Node) -> void:
    if level == null:
        return
    var parent := LEVEL_HOST.region_parent(level)
    if parent == null or not is_instance_valid(parent):
        return
    var existing := parent.get_node_or_null("ChallengeBoundaryBanners")
    if existing != null and is_instance_valid(existing):
        existing.queue_free()


static func _mount_challenge_boundary_banners(level: Node, challenge: Dictionary, lock_rect: Rect2, inside_x: float) -> void:
    _clear_challenge_boundary_banners(level)
    var parent := LEVEL_HOST.region_parent(level)
    if parent == null or not is_instance_valid(parent):
        return
    var shrine_data: Dictionary = challenge.get("shrine", {})
    var anchor: Vector2 = level._vec2(shrine_data.get("position", [0, 0]))
    var bounds := _trial_room_x_bounds(level, String(challenge.get("room_id", "")))
    var left_x := anchor.x - 160.0
    var right_x := anchor.x + 160.0
    if is_finite(bounds.x) and is_finite(bounds.y) and bounds.y - bounds.x >= 96.0:
        left_x = bounds.x + 28.0
        right_x = bounds.y - 28.0
    if lock_rect.size != Vector2.ZERO and not is_nan(inside_x):
        if inside_x < lock_rect.position.x:
            right_x = lock_rect.position.x - 14.0
        else:
            left_x = lock_rect.position.x + lock_rect.size.x + 14.0
    var banners := ChallengeBoundaryBannersVisual.new()
    banners.position = Vector2(anchor.x, anchor.y)
    banners.configure(left_x - anchor.x, right_x - anchor.x, _level_region_id(level), resolve_trial_glyph_type(challenge))
    parent.add_child(banners)


static func _sync_active_challenge_visuals(level: Node, challenge: Dictionary) -> void:
    if level == null or challenge.is_empty():
        return
    var total := maxi(1, (challenge.get("enemies", []) as Array).size())
    var alive_n := clampi(level.challenge_alive_ids.size(), 0, total)
    var ratio := float(total - alive_n) / float(total)
    var cond := "intact"
    var grace := 0.0
    if float(level.challenge_exit_grace_remaining) > 0.0:
        cond = "warning"
        grace = clampf(float(level.challenge_exit_grace_remaining) / maxf(0.1, float(challenge.get("knockback_return_seconds", 0.55))), 0.0, 1.0)
    elif not level.challenge_overhead_dodge.is_empty():
        cond = "warning"
        var max_air := maxf(0.1, float(challenge.get("overhead_dodge_max_seconds", OVERHEAD_DODGE_MAX_SECONDS)))
        grace = clampf(1.0 - float(level.challenge_overhead_dodge.get("elapsed", 0.0)) / max_air, 0.0, 1.0)
    var bell := _active_shrine_visual(level, challenge)
    if bell != null:
        bell.set_trial_progress(ratio, cond, grace, true)
    var parent := LEVEL_HOST.region_parent(level)
    if parent != null and is_instance_valid(parent):
        var banners := parent.get_node_or_null("ChallengeBoundaryBanners") as ChallengeBoundaryBannersVisual
        if banners != null:
            banners.set_trial_state(ratio, cond, grace)


static func _spawn_victory_seal_burst(level: Node, challenge: Dictionary) -> void:
    if level == null or challenge.is_empty():
        return
    var parent := LEVEL_HOST.region_parent(level)
    if parent == null or not is_instance_valid(parent):
        return
    var shrine_data: Dictionary = challenge.get("shrine", {})
    var pos: Vector2 = level._vec2(shrine_data.get("position", [0, 0]))
    var burst := ChallengeVictorySealBurst.new()
    burst.position = pos + Vector2(0.0, -10.0)
    burst.configure(_level_region_id(level), resolve_trial_glyph_type(challenge))
    parent.add_child(burst)


static func start_optional_challenge(level: Node, challenge: Dictionary) -> void:
    var challenge_id := String(challenge.get("id", ""))
    if challenge_id.is_empty():
        return
    if bool(level.story_flags.get(level._challenge_pending_flag(challenge),false)):
        level._grant_optional_challenge_reward(challenge)
        return
    level.active_challenge_id = challenge_id
    level.challenge_exit_grace_remaining = 0.0
    level.challenge_overhead_dodge.clear()
    level.challenge_alive_ids.clear()
    var shrine_data: Dictionary = challenge.get("shrine", {})
    var shrine_node := LEVEL_HOST.find(level, NodePath(String(shrine_data.get("id", ""))))
    if shrine_node != null and is_instance_valid(shrine_node):
        var bell := shrine_node.get_node_or_null("ChallengeShrineVisual") as EchoTrialBellVisual
        if bell != null:
            bell.strike()
    var lock_rect_value = challenge.get("lock_rect", [])
    var lock_rect := Rect2()
    var lock_inside := NAN
    if lock_rect_value is Array and lock_rect_value.size() >= 4:
        lock_rect = level._rect2(lock_rect_value)
        lock_inside = level._challenge_lock_inside_x(challenge, lock_rect)
        set_challenge_arena_locked(level, true, lock_rect, lock_inside)
    var kind_label := challenge_kind_label(level, challenge)
    level._toast("%s · %s" % [kind_label, String(challenge.get("name", "余响试炼"))])
    var spawn_contact_grace := clampf(float(challenge.get("spawn_contact_grace_seconds", DEFAULT_SPAWN_CONTACT_GRACE_SECONDS)), 0.0, 0.5)
    var skipped_spawns := 0
    for spawn in challenge.get("enemies", []):
        if not (spawn is Dictionary):
            continue
        var spawn_data: Dictionary = spawn.duplicate(true)
        var spawn_id := String(spawn_data.get("id", ""))
        if spawn_id.is_empty():
            continue
        spawn_data["challenge_id"] = challenge_id
        # Register only after a live actor exists. A null / invalid spawn must
        # not stick in the alive set, or the trial can never clear by kills.
        var enemy: Area2D = null
        if not level.challenge_spawn_null_ids_for_validation.has(spawn_id):
            enemy = level._enemy(spawn_data)
        if enemy != null and is_instance_valid(enemy):
            # Only the newly spawned body's contact signal is delayed.
            # Authored attack windups and the player's other damage are unchanged.
            if spawn_contact_grace > 0.0:
                enemy.contact_timer = maxf(enemy.contact_timer, spawn_contact_grace)
            level.challenge_alive_ids[spawn_id] = true
            enemy.set_meta("optional_challenge_id", challenge_id)
        else:
            skipped_spawns += 1
            push_warning("Optional challenge spawn failed, skipping %s" % spawn_id)
    if level.challenge_alive_ids.is_empty():
        level._clear_active_challenge(false)
        level._toast("试炼钟空响了一声。")
    else:
        _mount_challenge_boundary_banners(level, challenge, lock_rect, lock_inside)
        _sync_active_challenge_visuals(level, challenge)
        if skipped_spawns > 0:
            level._toast("有试炼之敌没有显形。")


static func set_challenge_arena_locked(level: Node, locked: bool, lock_rect: Rect2 = Rect2(), inside_x: float = NAN) -> void:
    if locked:
        if level.challenge_arena_lock_body != null and is_instance_valid(level.challenge_arena_lock_body):
            return
        if lock_rect.size == Vector2.ZERO:
            return
        level.challenge_arena_lock_body = level._platform("challenge_arena_lock_wall", lock_rect, level._color("2a1715"), level._theme_boss_material())
        level.challenge_arena_lock_body.set_meta("temporary_challenge_lock", true)
        var seal_vis := ChallengeLockSealVisual.new()
        seal_vis.configure(lock_rect.size, _level_region_id(level))
        level.challenge_arena_lock_body.add_child(seal_vis)
        if level.player != null and is_instance_valid(level.player):
            var safe_x := inside_x
            if is_nan(safe_x):
                safe_x = lock_rect.position.x + lock_rect.size.x + 54.0
            var wall_left := lock_rect.position.x
            var wall_right := lock_rect.position.x + lock_rect.size.x
            var near_wall := absf(level.player.global_position.x - lock_rect.get_center().x) < lock_rect.size.x + 80.0
            var inside_is_left := safe_x < wall_left
            var outside: bool = (inside_is_left and level.player.global_position.x >= wall_left - 8.0) or ((not inside_is_left) and level.player.global_position.x <= wall_right + 8.0)
            if near_wall and outside:
                level.player.global_position = Vector2(safe_x, level.player.global_position.y)
                level.player.set("velocity", Vector2.ZERO)
        return
    if level.challenge_arena_lock_body != null and is_instance_valid(level.challenge_arena_lock_body):
        level._spawn_route_open_effect(level.challenge_arena_lock_body.global_position)
        level.challenge_arena_lock_body.queue_free()
    level.challenge_arena_lock_body = null


static func clear_active_challenge(level: Node, grant_if_empty: bool) -> void:
    var prev_challenge: Dictionary = level._optional_challenge(level.active_challenge_id) if not level.active_challenge_id.is_empty() else {}
    if grant_if_empty and not level.active_challenge_id.is_empty() and level.challenge_alive_ids.is_empty():
        level._grant_optional_challenge_reward(prev_challenge)
    set_challenge_arena_locked(level, false)
    _clear_challenge_boundary_banners(level)
    if not prev_challenge.is_empty():
        var bell := _active_shrine_visual(level, prev_challenge)
        if bell != null and bell.state == "ready" and bell._fail_cue_timer <= 0.0:
            bell.set_trial_progress(0.0, "idle", 0.0, false)
    level.active_challenge_id = ""
    level.challenge_exit_grace_remaining = 0.0
    level.challenge_overhead_dodge.clear()
    level.challenge_alive_ids.clear()


static func _is_airborne_overhead_room(challenge: Dictionary, candidate_room_id: String) -> bool:
    if candidate_room_id.is_empty():
        return false
    var rooms: Variant = challenge.get("airborne_overhead_rooms", [])
    if rooms is Array:
        for entry in rooms:
            if entry is String and String(entry) == candidate_room_id:
                return true
    return false


static func _trial_room_x_bounds(level: Node, room_id: String) -> Vector2:
    var room: Dictionary = level._map_room_by_id(room_id) if level.has_method("_map_room_by_id") else {}
    if room.is_empty():
        return Vector2(-INF, INF)
    var rects: Array = []
    var visit_rects: Variant = room.get("visit_rects", [])
    if visit_rects is Array and not visit_rects.is_empty():
        rects = visit_rects
    elif room.get("layout_rect", []) is Array and room.get("layout_rect", []).size() >= 4:
        rects = [room.get("layout_rect")]
    if rects.is_empty():
        var span: Variant = room.get("range", [])
        if span is Array and span.size() >= 2:
            return Vector2(float(span[0]), float(span[1]))
        return Vector2(-INF, INF)
    var min_x := INF
    var max_x := -INF
    for raw in rects:
        if raw is Array and raw.size() >= 4:
            var left := float(raw[0])
            var right := left + float(raw[2])
            min_x = minf(min_x, left)
            max_x = maxf(max_x, right)
    if not is_finite(min_x) or not is_finite(max_x):
        return Vector2(-INF, INF)
    return Vector2(min_x, max_x)


static func _within_overhead_horizontal_bounds(level: Node, challenge: Dictionary, x: float) -> bool:
    var room_id := String(challenge.get("room_id", ""))
    var bounds := _trial_room_x_bounds(level, room_id)
    if not is_finite(bounds.x) or not is_finite(bounds.y):
        return true
    var margin := maxf(0.0, float(challenge.get("overhead_horizontal_margin", OVERHEAD_HORIZONTAL_MARGIN)))
    return x >= bounds.x - margin and x <= bounds.y + margin


static func _is_knockback_protected(challenge: Dictionary, player: Node) -> bool:
    var return_window := float(challenge.get("knockback_return_seconds", 0.0))
    if return_window <= 0.0 or not is_instance_valid(player) or player.hp <= 0:
        return false
    # A real damage reaction locks movement. A successful guard also sets
    # hurt_timer, but does not give this exception to voluntary exits.
    if bool(player.guard_contact_grace):
        return false
    var forced_drift: bool = bool(challenge.get("knockback_drift_return", false)) and player.has_damage_knockback_drift()
    return player.hurt_timer > 0.0 or forced_drift


static func _overhead_knockback_active(state: Dictionary, challenge: Dictionary, player: Node) -> bool:
    if _is_knockback_protected(challenge, player):
        return true
    if not bool(state.get("knockback", false)):
        return false
    var return_window := float(challenge.get("knockback_return_seconds", 0.0))
    if return_window <= 0.0:
        return false
    var elapsed := float(state.get("elapsed", 0.0))
    var kb_at := float(state.get("knockback_at", -INF))
    return is_finite(kb_at) and (elapsed - kb_at) <= return_window


static func _try_begin_knockback_return(level: Node, challenge: Dictionary, player: Node, entered_via_knockback: bool = false) -> bool:
    if level.challenge_exit_grace_remaining > 0.0:
        return true
    var return_window := float(challenge.get("knockback_return_seconds", 0.0))
    if return_window <= 0.0 or not is_instance_valid(player) or player.hp <= 0:
        return false
    if _is_knockback_protected(challenge, player):
        level.challenge_exit_grace_remaining = player.hurt_timer + return_window
        return true
    if entered_via_knockback:
        level.challenge_exit_grace_remaining = return_window
        return true
    return false


static func abort_challenge_if_left_room(level: Node) -> void:
    if level.active_challenge_id.is_empty():
        return
    var challenge: Dictionary = level._optional_challenge(level.active_challenge_id)
    var room_id := String(challenge.get("room_id", ""))
    if room_id.is_empty():
        return
    if level.current_room_id == room_id:
        level.challenge_exit_grace_remaining = 0.0
        level.challenge_overhead_dodge.clear()
        return
    if level.challenge_exit_grace_remaining > 0.0:
        return
    var player: Node = level.player
    var knockback_now := _is_knockback_protected(challenge, player)
    if _is_airborne_overhead_room(challenge, level.current_room_id) and is_instance_valid(player) and player.hp > 0 and not player.is_on_floor() and _within_overhead_horizontal_bounds(level, challenge, player.global_position.x):
        # Crossing a ceiling room within the chamber's horizontal well in a jump
        # is not an exit. Landing, leaving the well horizontally, or clinging
        # past timeout resolves the departure (honoring knockback grace if hit).
        var prev: Dictionary = level.challenge_overhead_dodge
        var elapsed := float(prev.get("elapsed", 0.0)) if not prev.is_empty() else 0.0
        var kb_active := knockback_now or bool(prev.get("knockback", false))
        var kb_at := elapsed if knockback_now else float(prev.get("knockback_at", -INF))
        level.challenge_overhead_dodge = {
            "room_id": level.current_room_id,
            "elapsed": elapsed,
            "knockback": kb_active,
            "knockback_at": kb_at,
        }
        return
    var was_kb := _overhead_knockback_active(level.challenge_overhead_dodge, challenge, player)
    level.challenge_overhead_dodge.clear()
    if _try_begin_knockback_return(level, challenge, player, was_kb):
        return
    _abort_outside_challenge(level)


static func tick_knockback_exit(level: Node, delta: float) -> void:
    tick_dynamic_wishes(level, delta)
    if level.active_challenge_id.is_empty():
        if not level.challenge_overhead_dodge.is_empty():
            level.challenge_overhead_dodge.clear()
        level.challenge_exit_grace_remaining = 0.0
        return
    var player: Node = level.player
    if not is_instance_valid(player) or player.hp <= 0:
        return
    var challenge: Dictionary = level._optional_challenge(level.active_challenge_id)
    var room_id := String(challenge.get("room_id", ""))
    if not level.challenge_overhead_dodge.is_empty():
        if not room_id.is_empty() and level.current_room_id == room_id:
            level.challenge_overhead_dodge.clear()
            level.challenge_exit_grace_remaining = 0.0
            _sync_active_challenge_visuals(level, challenge)
            return
        if not _is_airborne_overhead_room(challenge, level.current_room_id):
            var was_kb_room := _overhead_knockback_active(level.challenge_overhead_dodge, challenge, player)
            level.challenge_overhead_dodge.clear()
            if not _try_begin_knockback_return(level, challenge, player, was_kb_room):
                _abort_outside_challenge(level)
            else:
                _sync_active_challenge_visuals(level, challenge)
            return
        var elapsed := float(level.challenge_overhead_dodge.get("elapsed", 0.0)) + maxf(delta, 0.0)
        level.challenge_overhead_dodge["elapsed"] = elapsed
        if _is_knockback_protected(challenge, player):
            level.challenge_overhead_dodge["knockback"] = true
            level.challenge_overhead_dodge["knockback_at"] = elapsed
        var landed: bool = player.is_on_floor()
        var horizontal_out: bool = not _within_overhead_horizontal_bounds(level, challenge, player.global_position.x)
        var max_airborne := maxf(0.1, float(challenge.get("overhead_dodge_max_seconds", OVERHEAD_DODGE_MAX_SECONDS)))
        var timed_out: bool = elapsed >= max_airborne
        if landed or horizontal_out or timed_out:
            var was_kb := _overhead_knockback_active(level.challenge_overhead_dodge, challenge, player)
            level.challenge_overhead_dodge.clear()
            if not _try_begin_knockback_return(level, challenge, player, was_kb):
                _abort_outside_challenge(level)
            else:
                _sync_active_challenge_visuals(level, challenge)
            return
    if level.challenge_exit_grace_remaining <= 0.0:
        _sync_active_challenge_visuals(level, challenge)
        return
    # Room-visit callbacks don't repeat if the player stays in the same
    # outside room. Expire the original deadline without extending it on hits.
    level.challenge_exit_grace_remaining = maxf(0.0, level.challenge_exit_grace_remaining - delta)
    if level.challenge_exit_grace_remaining <= 0.0:
        _abort_outside_challenge(level)
    else:
        _sync_active_challenge_visuals(level, challenge)


static func _abort_outside_challenge(level: Node) -> void:
    # Never match an empty trial ID against ordinary enemies.
    if level.active_challenge_id.is_empty():
        level.challenge_overhead_dodge.clear()
        return
    for enemy_node in level.get_tree().get_nodes_in_group("enemy"):
        if String(enemy_node.get_meta("optional_challenge_id", "")) != level.active_challenge_id:
            continue
        if enemy_node.has_method("_cancel_attack_effects"):
            enemy_node._cancel_attack_effects()
        enemy_node.queue_free()
    var aborted_challenge: Dictionary = level._optional_challenge(level.active_challenge_id)
    var aborted_bell := _active_shrine_visual(level, aborted_challenge)
    if aborted_bell != null:
        aborted_bell.trigger_condition_failed()
    level._clear_active_challenge(false)
    level._toast("离开试炼")


static func on_challenge_enemy_died(level: Node, spawn_id: String) -> void:
    if _on_grand_hunt_spawn_died(level, spawn_id):
        return
    if not level.challenge_alive_ids.has(spawn_id):
        return
    level.challenge_alive_ids.erase(spawn_id)
    if level.challenge_alive_ids.is_empty() and not level.active_challenge_id.is_empty():
        var challenge: Dictionary = level._optional_challenge(level.active_challenge_id)
        set_challenge_arena_locked(level, false)
        _clear_challenge_boundary_banners(level)
        level._grant_optional_challenge_reward(challenge)
        level.active_challenge_id = ""
        level.challenge_exit_grace_remaining = 0.0
        level.challenge_overhead_dodge.clear()
    elif not level.active_challenge_id.is_empty():
        _sync_active_challenge_visuals(level, level._optional_challenge(level.active_challenge_id))


static func challenge_pending_flag(level: Node, challenge: Dictionary) -> String:
    return "challenge_reward_pending_"+String(challenge.get("id",""))


static func refresh_challenge_claim_label(level: Node, challenge: Dictionary, pending: bool) -> void:
    var shrine: Dictionary=challenge.get("shrine",{})
    var area:=LEVEL_HOST.find(level, NodePath(String(shrine.get("id",""))))
    if area==null:return
    var label:="%s · %s" % [String(challenge.get("name","可选挑战")),"胜利待记录" if pending else "已清"]
    area.set_meta("label",label);area.set_meta("interaction_label",label+(" · 领取首清" if pending else " · 回访"))
    var visual := area.get_node_or_null("ChallengeShrineVisual") as EchoTrialBellVisual
    if visual != null:
        visual.set_state("pending" if pending else "cleared")
        if not pending:
            visual.trigger_victory_seal()
            _spawn_victory_seal_burst(level, challenge)


static func grant_optional_challenge_reward(level: Node, challenge: Dictionary) -> void:
    if not level.world_mode:grant_optional_challenge_reward_legacy(level, challenge);return
    if challenge.is_empty() or level.world_loading or level.build_system==null:return
    var id:=String(challenge.get("id",""))
    if id.is_empty() or level._optional_challenge(id)!=challenge:return
    var clear_flag:=String(challenge.get("clear_flag",""))
    var pending_flag: String = level._challenge_pending_flag(challenge)
    if clear_flag.is_empty() or bool(level.story_flags.get(clear_flag,false)):return
    var earned: bool=bool(level.story_flags.get(pending_flag,false)) or (level.active_challenge_id==id and level.challenge_alive_ids.is_empty())
    if not earned:return
    var reward: Dictionary=challenge.get("reward",{})
    var flags: Dictionary=level.story_flags.duplicate(true);flags.erase(pending_flag);flags[clear_flag]=true
    var event:=String(reward.get("unlock_event",""))
    if not event.is_empty():flags[event]=true
    var items: Dictionary={}
    var material:=String(level.config.get("enemy_drop_item","moss_chitin"))
    if int(reward.get("material_amount",0))>0:items[material]=int(reward.material_amount)
    var item:=String(reward.get("item_id",""))
    if not item.is_empty():items[item]=int(items.get(item,0))+int(reward.get("item_amount",1))
    var plan: Dictionary=level._prepare_inventory_progress(items,flags,level.currency_count+maxi(0,int(reward.get("currency",0))))
    var result: Dictionary={"ok":false}
    if plan.ok:result=level._persist_world_change({"inventory_counts":plan.counts,"story_flags":plan.flags,"currency":plan.currency,"build_state":plan.build})
    if not result.ok:
        # This is proof of an earned victory, not a paid reward/clear. A later
        # ordinary save carries it across restart; the shrine retries the claim.
        level.story_flags[pending_flag]=true
        refresh_challenge_claim_label(level, challenge,true)
        level._toast("已赢得这次挑战，首清奖励尚未记录；回到这座余响钟可重试领取。")
        return
    level._publish_inventory_progress(plan,result.candidate)
    refresh_challenge_claim_label(level, challenge,false)
    if not item.is_empty():level._announce_lore_pickup(item)
    level._toast(String(reward.get("toast","%s首清。" % String(challenge.get("name","可选挑战")))))
    level._refresh_hud()


static func grant_optional_challenge_reward_legacy(level: Node, challenge: Dictionary) -> void:
    if challenge.is_empty():
        return
    var clear_flag := String(challenge.get("clear_flag", ""))
    if clear_flag.is_empty():
        return
    if bool(level.story_flags.get(clear_flag, false)):
        return
    level.story_flags[clear_flag] = true
    var reward: Dictionary = challenge.get("reward", {})
    var currency := int(reward.get("currency", 0))
    if currency > 0:
        level._add_currency(currency)
    var material_amount := int(reward.get("material_amount", 0))
    if material_amount > 0:
        level._add_inventory_item(String(level.config.get("enemy_drop_item", "moss_chitin")), material_amount, false)
    var item_id := String(reward.get("item_id", ""))
    if not item_id.is_empty():
        level._add_inventory_item(item_id, int(reward.get("item_amount", 1)), false)
        level._announce_lore_pickup(item_id)
    var unlock_event := String(reward.get("unlock_event", ""))
    if not unlock_event.is_empty():
        level.story_flags[unlock_event] = true
        if level.build_system != null:
            level.build_system.unlock_event(unlock_event)
            level._sync_player_build()
    var message := String(reward.get("toast", "%s首清。" % String(challenge.get("name", "可选挑战"))))
    level._toast(message)
    var shrine: Dictionary = challenge.get("shrine", {})
    var shrine_id := String(shrine.get("id", "challenge_shrine_%s" % String(challenge.get("id", ""))))
    var area: Node = LEVEL_HOST.find(level, NodePath(shrine_id))
    if area != null and is_instance_valid(area):
        area.set_meta("label", "%s · 已清" % String(challenge.get("name", "可选挑战")))
        area.set_meta("interaction_label", String(area.get_meta("label")) + " · 回访")
        var visual := area.get_node_or_null("ChallengeShrineVisual") as EchoTrialBellVisual
        if visual != null:
            visual.set_state("cleared")
            visual.trigger_victory_seal()
            _spawn_victory_seal_burst(level, challenge)
    level._save_world()


static func is_grand_hunt_spawn_id(level: Node, spawn_id: String) -> bool:
    if spawn_id.is_empty():
        return false
    if level != null and level.has_meta("_grand_hunt_spawns"):
        var table: Variant = level.get_meta("_grand_hunt_spawns")
        if table is Dictionary and table.has(spawn_id):
            return true
    for item in FIELD_CONTRACTS.dynamic_wishes():
        if String(item.get("kind", "")) != "grand_hunt":
            continue
        var q: Variant = item.get("quarry", {})
        if q is Dictionary and (String(q.get("id", "")) == spawn_id or String(q.get("lair_id", "")) == spawn_id):
            return true
    return false


static func start_fragile_courier(level: Node, courier_id: String) -> bool:
    var contract := FIELD_CONTRACTS.dynamic_contract(courier_id)
    if contract.is_empty() or String(contract.get("kind", "")) != "fragile_courier":
        return false
    if level == null or not (level.get("story_flags") is Dictionary):
        return false
    level.story_flags[FIELD_CONTRACTS.flag(courier_id, "accepted")] = true
    level.story_flags[FIELD_CONTRACTS.flag(courier_id, "shattered")] = false
    level.story_flags[FIELD_CONTRACTS.flag(courier_id, "delivered")] = false
    level.story_flags["courier_active"] = true
    level.story_flags["courier_active_id"] = courier_id
    level.story_flags["dynamic_wishes_unlocked"] = true
    sync_dynamic_wishes(level)
    if level.has_method("_toast"):
        level._toast("易碎信物已起运：严禁受击扣血或跨区快速传送！")
    if level.has_method("_refresh_wish_board_overlay"):
        level._refresh_wish_board_overlay()
    if level.has_method("_save_world") and not bool(level.get("world_loading")):
        level._save_world()
    return true


static func notify_courier_fast_travel(level: Node) -> bool:
    if level == null or not (level.get("story_flags") is Dictionary):
        return false
    if not FIELD_CONTRACTS.marked(level.story_flags, "courier_active"):
        return false
    var cid := String(level.story_flags.get("courier_active_id", ""))
    shatter_fragile_courier(level, cid, "fast_travel")
    return true


static func _clear_courier_visual(level: Node) -> void:
    if level == null:
        return
    var p: Variant = level.get("player")
    if p is Node and is_instance_valid(p):
        var vis := (p as Node).get_node_or_null("FragileCourierVessel")
        if vis != null and is_instance_valid(vis):
            vis.queue_free()


static func _on_courier_player_hp_changed(new_hp: int, level_ref: WeakRef) -> void:
    var level: Variant = level_ref.get_ref()
    if not (level is Node) or not is_instance_valid(level):
        return
    if not (level.get("story_flags") is Dictionary) or not FIELD_CONTRACTS.marked(level.story_flags, "courier_active"):
        return
    var state: Dictionary = level.get_meta("_courier_runtime", {}) if level.has_meta("_courier_runtime") else {}
    if not bool(state.get("armed", false)):
        return
    var prev_hp := int(state.get("hp", new_hp))
    if new_hp < prev_hp or new_hp <= 0:
        shatter_fragile_courier(level, String(level.story_flags.get("courier_active_id", "")), "damage")
    elif new_hp > prev_hp:
        state["hp"] = new_hp
        level.set_meta("_courier_runtime", state)


static func shatter_fragile_courier(level: Node, courier_id: String, cause: String = "damage") -> void:
    if level == null or not (level.get("story_flags") is Dictionary):
        return
    var cid := courier_id if not courier_id.is_empty() else String(level.story_flags.get("courier_active_id", ""))
    level.story_flags["courier_active"] = false
    level.story_flags["courier_active_id"] = ""
    if not cid.is_empty():
        level.story_flags[FIELD_CONTRACTS.flag(cid, "shattered")] = true
        level.story_flags[FIELD_CONTRACTS.flag(cid, "accepted")] = false
    if level.has_meta("_courier_runtime"):
        level.remove_meta("_courier_runtime")
    _clear_courier_visual(level)
    if level.has_method("_toast"):
        if cause == "fast_travel":
            level._toast("跨区快速传送震碎了易碎信物！需返回重新接取。")
        else:
            level._toast("途中受击，易碎信物已碎裂！需返回重新接取。")
    if level.has_method("_refresh_wish_board_overlay"):
        level._refresh_wish_board_overlay()
    if level.has_method("_refresh_hud"):
        level._refresh_hud()
    if level.has_method("_save_world") and not bool(level.get("world_loading")):
        level._save_world()


static func deliver_fragile_courier(level: Node, contract: Dictionary) -> void:
    if level == null or contract.is_empty() or not (level.get("story_flags") is Dictionary):
        return
    var cid := String(contract.get("id", ""))
    level.story_flags["courier_active"] = false
    level.story_flags["courier_active_id"] = ""
    level.story_flags[FIELD_CONTRACTS.flag(cid, "shattered")] = false
    level.story_flags[FIELD_CONTRACTS.flag(cid, "delivered")] = true
    if level.has_meta("_courier_runtime"):
        level.remove_meta("_courier_runtime")
    _clear_courier_visual(level)
    var bonus := maxi(0, int(contract.get("reward_currency", 0)))
    var paid_key := FIELD_CONTRACTS.flag(cid, "bounty_paid")
    if bonus > 0 and not FIELD_CONTRACTS.marked(level.story_flags, paid_key):
        level.story_flags[paid_key] = true
        if level.has_method("_add_currency"):
            level._add_currency(bonus)
    if level.has_method("_toast"):
        level._toast("易碎信物无伤送达！已获速递赏金，回钟龛可领巡礼印。")
    if level.has_method("_refresh_wish_board_overlay"):
        level._refresh_wish_board_overlay()
    if level.has_method("_refresh_hud"):
        level._refresh_hud()
    if level.has_method("_save_world") and not bool(level.get("world_loading")):
        level._save_world()


static func _tick_fragile_courier(level: Node, flags: Dictionary) -> void:
    if not FIELD_CONTRACTS.marked(flags, "courier_active"):
        if level.has_meta("_courier_runtime"):
            level.remove_meta("_courier_runtime")
            _clear_courier_visual(level)
        return
    var cid := String(flags.get("courier_active_id", ""))
    var contract := FIELD_CONTRACTS.dynamic_contract(cid)
    if contract.is_empty():
        flags["courier_active"] = false
        flags["courier_active_id"] = ""
        return
    var p: Node = level.get("player")
    if not is_instance_valid(p):
        return
    if p.get_node_or_null("FragileCourierVessel") == null:
        p.add_child(FragileCourierVesselVisual.new())
    if not p.has_meta("_courier_hp_hook_installed") and p.has_signal("hp_changed"):
        p.set_meta("_courier_hp_hook_installed", true)
        p.connect("hp_changed", _on_courier_player_hp_changed.bind(weakref(level)))
    var state: Dictionary = level.get_meta("_courier_runtime", {}) if level.has_meta("_courier_runtime") else {}
    var cur_region := String(level.config.get("id", "")) if level.get("config") is Dictionary else ""
    if String(state.get("id", "")) != cid or not bool(state.get("armed", false)):
        state = {"id": cid, "hp": int(p.hp), "armed": true, "region": cur_region}
        level.set_meta("_courier_runtime", state)
    else:
        var prev_hp := int(state.get("hp", p.hp))
        if int(p.hp) <= 0 or int(p.hp) < prev_hp:
            shatter_fragile_courier(level, cid, "damage")
            return
        if int(p.hp) > prev_hp:
            state["hp"] = int(p.hp)
            level.set_meta("_courier_runtime", state)
    var target_region := String(contract.get("target_region", contract.get("region", "")))
    var target_room := String(contract.get("target_room", ""))
    if not target_room.is_empty() and cur_region == target_region and String(level.get("current_room_id")) == target_room and int(p.hp) > 0:
        deliver_fragile_courier(level, contract)


static func start_grand_hunt(level: Node, hunt_id: String) -> bool:
    var hunt := FIELD_CONTRACTS.dynamic_contract(hunt_id)
    if hunt.is_empty() or String(hunt.get("kind", "")) != "grand_hunt":
        return false
    if level == null or not (level.get("story_flags") is Dictionary):
        return false
    level.story_flags[FIELD_CONTRACTS.flag(hunt_id, "accepted")] = true
    level.story_flags["dynamic_wishes_unlocked"] = true
    sync_dynamic_wishes(level)
    if level.has_method("_refresh_wish_board_overlay"):
        level._refresh_wish_board_overlay()
    if level.has_method("_save_world") and not bool(level.get("world_loading")):
        level._save_world()
    return true


static func _ensure_grand_hunt_trails(level: Node, hunt: Dictionary) -> void:
    var hunt_id := String(hunt.get("id", ""))
    var parent := LEVEL_HOST.region_parent(level)
    if parent == null or not is_instance_valid(parent):
        return
    var dir_val := int(hunt.get("lair_direction", 1))
    var lair_room := String(hunt.get("lair_room", ""))
    var points: Array = hunt.get("trail_points", [])
    for idx in points.size():
        var node_name := "grand_hunt_trail_%s_%d" % [hunt_id, idx]
        if parent.get_node_or_null(NodePath(node_name)) != null:
            continue
        var pt: Variant = points[idx]
        if not (pt is Array and pt.size() >= 2):
            continue
        var area := Area2D.new()
        area.name = node_name
        area.position = Vector2(float(pt[0]), float(pt[1]))
        area.add_to_group("grand_hunt_trail")
        area.set_meta("kind", "hunt_track")
        area.set_meta("grand_hunt_id", hunt_id)
        area.set_meta("lair_room", lair_room)
        area.set_meta("lair_direction", dir_val)
        area.set_meta("label", "绯红血丝踪迹")
        area.set_meta("interaction_label", "绯红血丝踪迹 · F 循迹")
        var shape := CollisionShape2D.new()
        var rect := RectangleShape2D.new()
        rect.size = Vector2(52.0, 48.0)
        shape.shape = rect
        area.add_child(shape)
        var vis := GrandHuntCrimsonTrailVisual.new()
        vis.name = "CrimsonTrailVisual"
        vis.configure(dir_val)
        vis.z_index = 6
        area.add_child(vis)
        if level.has_method("_on_interactable_entered"):
            area.body_entered.connect(level._on_interactable_entered.bind(area))
        if level.has_method("_on_interactable_exited"):
            area.body_exited.connect(level._on_interactable_exited.bind(area))
        parent.add_child(area)


static func _clear_grand_hunt_trails(level: Node, hunt_id: String) -> void:
    if level == null or not level.is_inside_tree():
        return
    for node in level.get_tree().get_nodes_in_group("grand_hunt_trail"):
        if is_instance_valid(node) and String(node.get_meta("grand_hunt_id", "")) == hunt_id:
            node.queue_free()


static func _register_grand_hunt_spawn(level: Node, spawn_id: String, hunt_id: String, phase: int) -> void:
    var table: Dictionary = level.get_meta("_grand_hunt_spawns", {}) if level.has_meta("_grand_hunt_spawns") else {}
    table[spawn_id] = {"hunt_id": hunt_id, "phase": phase}
    level.set_meta("_grand_hunt_spawns", table)


static func trigger_grand_hunt_retreat(level: Node, hunt: Dictionary, quarry: Area2D) -> void:
    var hunt_id := String(hunt.get("id", ""))
    if hunt_id.is_empty() or level == null or not (level.get("story_flags") is Dictionary):
        return
    var retreat_key := "grand_hunt_" + hunt_id + "_retreated"
    if FIELD_CONTRACTS.marked(level.story_flags, retreat_key):
        return
    level.story_flags[retreat_key] = true
    if is_instance_valid(quarry):
        if quarry.has_method("_cancel_attack_effects"):
            quarry._cancel_attack_effects()
        if quarry.has_method("_clear_telegraph"):
            quarry._clear_telegraph()
        quarry.remove_from_group("enemy")
        quarry.queue_free()
    _ensure_grand_hunt_trails(level, hunt)
    if level.has_method("_toast"):
        level._toast("精英猎物生命跌破半数，留下地面绯红血丝向巢穴撤离！")
    if level.has_method("_refresh_wish_board_overlay"):
        level._refresh_wish_board_overlay()
    if level.has_method("_save_world") and not bool(level.get("world_loading")):
        level._save_world()


static func complete_grand_hunt(level: Node, hunt: Dictionary) -> void:
    var hunt_id := String(hunt.get("id", ""))
    if hunt_id.is_empty() or level == null or not (level.get("story_flags") is Dictionary):
        return
    var hunted_key := "grand_hunt_" + hunt_id + "_hunted"
    if FIELD_CONTRACTS.marked(level.story_flags, hunted_key):
        return
    level.story_flags[hunted_key] = true
    level.story_flags["grand_hunt_" + hunt_id + "_retreated"] = true
    level.story_flags[FIELD_CONTRACTS.flag(hunt_id, "hunted")] = true
    var bonus := maxi(0, int(hunt.get("reward_currency", 0)))
    var paid_key := FIELD_CONTRACTS.flag(hunt_id, "bounty_paid")
    if bonus > 0 and not FIELD_CONTRACTS.marked(level.story_flags, paid_key):
        level.story_flags[paid_key] = true
        if level.has_method("_add_currency"):
            level._add_currency(bonus)
    _clear_grand_hunt_trails(level, hunt_id)
    if level.has_method("_toast"):
        level._toast("跨房大狩猎完结！二阶段狂暴猎物已伏诛，回钟龛可领巡礼印。")
    if level.has_method("_refresh_wish_board_overlay"):
        level._refresh_wish_board_overlay()
    if level.has_method("_refresh_hud"):
        level._refresh_hud()
    if level.has_method("_save_world") and not bool(level.get("world_loading")):
        level._save_world()


static func _on_grand_hunt_spawn_died(level: Node, spawn_id: String) -> bool:
    if level == null or not is_grand_hunt_spawn_id(level, spawn_id):
        return false
    for hunt in FIELD_CONTRACTS.dynamic_wishes():
        if String(hunt.get("kind", "")) != "grand_hunt":
            continue
        var q: Dictionary = hunt.get("quarry", {})
        var hid := String(hunt.get("id", ""))
        if String(q.get("id", "")) == spawn_id:
            trigger_grand_hunt_retreat(level, hunt, null)
            return true
        if String(q.get("lair_id", "")) == spawn_id:
            complete_grand_hunt(level, hunt)
            return true
    return false


static func _find_live_grand_hunt_actor(level: Node, hunt_id: String, phase: int) -> Area2D:
    if level == null or not level.is_inside_tree():
        return null
    for node in level.get_tree().get_nodes_in_group("enemy"):
        if is_instance_valid(node) and String(node.get_meta("grand_hunt_id", "")) == hunt_id and int(node.get_meta("grand_hunt_phase", 0)) == phase:
            return node as Area2D
    return null


static func _spawn_grand_hunt_quarry(level: Node, hunt: Dictionary, phase: int) -> Area2D:
    var hunt_id := String(hunt.get("id", ""))
    var existing := _find_live_grand_hunt_actor(level, hunt_id, phase)
    if existing != null:
        return existing
    var q: Dictionary = hunt.get("quarry", {}).duplicate(true)
    if q.is_empty() or not level.has_method("_enemy"):
        return null
    var spawn_id := String(q.get("id", "")) if phase == 1 else String(q.get("lair_id", ""))
    if spawn_id.is_empty():
        return null
    var spawn_data := q.duplicate(true)
    spawn_data["id"] = spawn_id
    if phase == 2:
        spawn_data["position"] = q.get("lair_position", q.get("position", [0, 0]))
        spawn_data["hp"] = maxi(2, int(q.get("lair_hp", q.get("hp", 12))))
        spawn_data["damage"] = maxi(2, int(q.get("lair_damage", 2)))
    else:
        spawn_data["hp"] = maxi(4, int(q.get("hp", 16)))
        spawn_data["damage"] = maxi(1, int(q.get("damage", 1)))
    _register_grand_hunt_spawn(level, spawn_id, hunt_id, phase)
    var actor: Area2D = level._enemy(spawn_data)
    if actor == null or not is_instance_valid(actor):
        return null
    actor.contact_timer = maxf(float(actor.contact_timer), DEFAULT_SPAWN_CONTACT_GRACE_SECONDS)
    var exact_hp := maxi(2, int(q.get("lair_hp", q.get("hp", 12)))) if phase == 2 else maxi(4, int(q.get("hp", 16)))
    actor.max_hp = exact_hp
    actor.hp = exact_hp
    actor.set_meta("grand_hunt_id", hunt_id)
    actor.set_meta("grand_hunt_phase", phase)
    if phase == 2:
        actor.set_meta("grand_hunt_berserk", true)
        actor.speed = float(actor.speed) * 1.35
        actor.damage = maxi(2, int(q.get("lair_damage", 2)))
        actor.visual_modulate = Color(1.0, 0.48, 0.52)
        if "attack_desire" in actor:
            actor.set("attack_desire", 2.0)
        if actor.get("ai_commands") is Array:
            var tuned: Array = []
            for raw_cmd in actor.ai_commands:
                if raw_cmd is Dictionary:
                    var cmd: Dictionary = raw_cmd.duplicate(true)
                    if cmd.has("cooldown"):
                        cmd["cooldown"] = maxf(0.25, float(cmd["cooldown"]) * 0.72)
                    cmd["damage"] = maxi(2, int(cmd.get("damage", 1)))
                    tuned.append(cmd)
                else:
                    tuned.append(raw_cmd)
            actor.ai_commands = tuned
        if level.has_method("_toast"):
            level._toast("追入巢穴！负伤精英进入二阶段狂暴姿态！")
    return actor


static func _tick_grand_hunts(level: Node, flags: Dictionary) -> void:
    var cur_region := String(level.config.get("id", "")) if level.get("config") is Dictionary else ""
    if cur_region.is_empty():
        return
    var cur_room := String(level.get("current_room_id"))
    for hunt in FIELD_CONTRACTS.dynamic_wishes():
        if String(hunt.get("kind", "")) != "grand_hunt" or String(hunt.get("region", "")) != cur_region:
            continue
        var hid := String(hunt.get("id", ""))
        if not FIELD_CONTRACTS.marked(flags, FIELD_CONTRACTS.flag(hid, "accepted")):
            continue
        if FIELD_CONTRACTS.marked(flags, "grand_hunt_" + hid + "_hunted") or FIELD_CONTRACTS.marked(flags, FIELD_CONTRACTS.flag(hid, "hunted")):
            continue
        var retreated := FIELD_CONTRACTS.marked(flags, "grand_hunt_" + hid + "_retreated")
        if not retreated:
            var p1 := _find_live_grand_hunt_actor(level, hid, 1)
            if p1 == null and cur_room == String(hunt.get("encounter_room", "")):
                p1 = _spawn_grand_hunt_quarry(level, hunt, 1)
            if p1 != null and is_instance_valid(p1):
                var threshold := maxi(1, int(floor(float(p1.max_hp) * 0.50)))
                if int(p1.hp) <= threshold:
                    trigger_grand_hunt_retreat(level, hunt, p1)
        else:
            _ensure_grand_hunt_trails(level, hunt)
            if cur_room == String(hunt.get("lair_room", "")):
                _spawn_grand_hunt_quarry(level, hunt, 2)


static func sync_dynamic_wishes(level: Node) -> void:
    tick_dynamic_wishes(level, 0.0)


static func tick_dynamic_wishes(level: Node, _delta: float) -> void:
    if level == null or not is_instance_valid(level):
        return
    if not bool(level.get("world_mode")) or bool(level.get("world_loading")):
        return
    var flags: Variant = level.get("story_flags")
    if not (flags is Dictionary):
        return
    _tick_fragile_courier(level, flags)
    _tick_grand_hunts(level, flags)
