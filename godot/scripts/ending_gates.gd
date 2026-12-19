extends RefCounted
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const SECRET_SEAL_ART := preload("res://scripts/world_secret_seal_art.gd")
## Ending gates: placing them after the final gatekeeper, what each still needs, choosing one, and the aftermath.
## Each gate renders a bespoke crown-craftsmanship silhouette (sealed bell-crown,
## fractured split-crown arch, or woven loom-crown gateway) readable even in greyscale.
## Visual layers stay strictly behind every Player limb (stationary z=0, running far
## foot z=-10) and strictly in front of throne room backdrops (z=-82..-120).
const GATE_SPRITE_Z := -14
const GATE_CRAFT_Z := -13
const GATE_GLOW_Z := -12
const GATE_CREST_Z := -11


## Procedural bespoke architectural crown silhouette for each of the three ending doors.
## Zero collision; subtle glow pulse strictly obeys DecorativeMotion (reduced motion).
class EndingGateCraft extends Node2D:
    const STONE_DARK := Color(0.08, 0.09, 0.14, 0.94)
    const STONE_MID := Color(0.16, 0.18, 0.25, 0.94)
    const STONE_OBSIDIAN := Color(0.05, 0.04, 0.08, 0.96)
    const IVORY_STONE := Color(0.88, 0.86, 0.82, 0.92)
    const BRONZE_GOLD := Color(0.95, 0.78, 0.36, 0.92)
    const CRIMSON := Color(0.92, 0.25, 0.34, 0.92)
    const EMBER_SPARK := Color(1.0, 0.56, 0.38, 0.94)
    var ending := "ending_a"
    var craft_kind := "sealed_bell_crown"
    var tint := Color(1.0, 0.84, 0.38, 0.92)
    var silhouette_polygon := PackedVector2Array()
    var crown_points := PackedVector2Array()
    var glow_node: Line2D = null
    var elapsed := 0.0
    var clock := MOTION.new()
    var gate_ready := false
    var _ready_override := -1

    func configure(ending_id: String, gate_tint: Color, glow: Line2D) -> void:
        ending = ending_id
        tint = gate_tint
        glow_node = glow
        if ending == "ending_a":
            craft_kind = "sealed_bell_crown"
            # Tall, closed, symmetric bronze cathedral carillon cupola monolith.
            silhouette_polygon = PackedVector2Array([
                Vector2(-56, 68), Vector2(-52, 54), Vector2(-46, 54), Vector2(-46, -16),
                Vector2(-52, -24), Vector2(-44, -44), Vector2(-26, -68), Vector2(0, -88),
                Vector2(26, -68), Vector2(44, -44), Vector2(52, -24), Vector2(46, -16),
                Vector2(46, 54), Vector2(52, 54), Vector2(56, 68)
            ])
            crown_points = PackedVector2Array([
                Vector2(-38, -42), Vector2(-26, -64), Vector2(-12, -52), Vector2(0, -84),
                Vector2(12, -52), Vector2(26, -64), Vector2(38, -42)
            ])
        elif ending == "ending_b":
            craft_kind = "severed_crown_arch"
            # Fractured, split-open twin-wing obsidian shears arch (no closed apex).
            silhouette_polygon = PackedVector2Array([
                Vector2(-58, 68), Vector2(-52, 22), Vector2(-48, -28), Vector2(-54, -52),
                Vector2(-44, -78), Vector2(-24, -56), Vector2(-14, -30), Vector2(0, -22),
                Vector2(14, -34), Vector2(26, -54), Vector2(48, -72), Vector2(54, -44),
                Vector2(48, -22), Vector2(52, 24), Vector2(58, 68)
            ])
            crown_points = PackedVector2Array([
                Vector2(-44, -78), Vector2(-34, -58), Vector2(-24, -56), Vector2(-14, -30),
                Vector2(14, -34), Vector2(26, -54), Vector2(36, -54), Vector2(48, -72)
            ])
        else:
            craft_kind = "woven_loom_crown"
            # Tallest luminous ivory-crimson loom rose-arch & outstretched shuttle gateway.
            silhouette_polygon = PackedVector2Array([
                Vector2(-56, 68), Vector2(-52, -14), Vector2(-64, -34), Vector2(-48, -58),
                Vector2(-26, -66), Vector2(0, -96), Vector2(26, -66), Vector2(48, -58),
                Vector2(64, -34), Vector2(52, -14), Vector2(56, 68)
            ])
            crown_points = PackedVector2Array([
                Vector2(0, -96), Vector2(24, -64), Vector2(60, -34), Vector2(26, -12),
                Vector2(0, -6), Vector2(-26, -12), Vector2(-60, -34), Vector2(-24, -64)
            ])
        set_meta("craft_kind", craft_kind)
        queue_redraw()

    func heraldry_profile() -> Dictionary:
        if ending == "ending_a":
            return {
                "craft_kind": craft_kind,
                "arch_motif": "bronze_carillon_cathedral",
                "keystone_kind": "gilded_bell_crown_keystone",
                "pillar_color": Color(BRONZE_GOLD.r, BRONZE_GOLD.g, BRONZE_GOLD.b, 0.24),
                "secondary_color": BRONZE_GOLD,
                "halo_rings": 4,
            }
        if ending == "ending_b":
            return {
                "craft_kind": craft_kind,
                "arch_motif": "obsidian_fractured_shears",
                "keystone_kind": "cloven_crown_halves",
                "pillar_color": Color(CRIMSON.r, CRIMSON.g, CRIMSON.b, 0.22),
                "secondary_color": EMBER_SPARK,
                "halo_rings": 0,
            }
        return {
            "craft_kind": craft_kind,
            "arch_motif": "ivory_crimson_loom_rose",
            "keystone_kind": "loom_rose_crown_keystone",
            "pillar_color": Color(IVORY_STONE.r, IVORY_STONE.g, IVORY_STONE.b, 0.24),
            "secondary_color": IVORY_STONE,
            "halo_rings": 3,
        }

    func using_hand_drawn_art() -> bool:
        return SECRET_SEAL_ART.has_ending_gate_art(ending)

    func set_gate_ready_override(value: int) -> void:
        _ready_override = value
        gate_ready = _evaluate_gate_ready()
        queue_redraw()

    func refresh_gate_state() -> void:
        gate_ready = _evaluate_gate_ready()
        queue_redraw()

    func is_gate_ready() -> bool:
        return _evaluate_gate_ready()

    func _evaluate_gate_ready() -> bool:
        if _ready_override >= 0:
            return _ready_override == 1
        var host := LEVEL_HOST.of(self)
        if host == null or not is_instance_valid(host):
            return false
        var flags_val: Variant = host.get("story_flags")
        if not (flags_val is Dictionary):
            return false
        var flags: Dictionary = flags_val
        var inv_val: Variant = host.get("inventory_counts")
        var inv: Dictionary = inv_val if inv_val is Dictionary else {}
        var world_mode := bool(host.get("world_mode"))
        var narrative: Variant = host.get("world_narrative")
        var chosen := String(flags.get("ending_chosen", ""))
        if world_mode and narrative != null:
            chosen = String(narrative.restored_ending_flags(flags).get("ending_chosen", ""))
        if not chosen.is_empty():
            if chosen == ending:
                return true
            if world_mode and narrative != null:
                var probe_flags: Dictionary = flags.duplicate(true)
                probe_flags.erase("ending_chosen")
                for eid in ["ending_a", "ending_b", "ending_c"]:
                    probe_flags.erase(eid + "_done")
                return bool(narrative.evaluate_ending(ending, inv, probe_flags).get("available", false))
            return false
        if world_mode and narrative != null:
            return bool(narrative.evaluate_ending(ending, inv, flags).get("available", false))
        var area := get_parent() as Area2D
        if area != null:
            var req: Variant = area.get_meta("requires", {})
            if req is Dictionary:
                for item_value in req.get("items", []):
                    var item_id := String(item_value)
                    if not item_id.is_empty() and int(inv.get(item_id, 0)) <= 0:
                        return false
                for flag_value in req.get("flags", []):
                    var flag := String(flag_value)
                    if not flag.is_empty() and not bool(flags.get(flag, false)):
                        return false
                return true
        return false

    func _process(delta: float) -> void:
        if not clock.step(self, delta):
            return
        elapsed = clock.elapsed
        var next_ready := _evaluate_gate_ready()
        if next_ready != gate_ready:
            gate_ready = next_ready
        if is_instance_valid(glow_node):
            var pulse := 0.5 + 0.5 * sin(elapsed * 2.4)
            var scale_factor := lerpf(0.98, 1.05, pulse)
            glow_node.scale = Vector2(scale_factor, scale_factor)
            var base_alpha := (0.50 if gate_ready else 0.24) if using_hand_drawn_art() else 1.0
            glow_node.modulate.a = lerpf(0.62, 1.0, pulse) * base_alpha
        queue_redraw()

    func _draw() -> void:
        var profile := heraldry_profile()
        var accent := Color(tint.r, tint.g, tint.b, 0.90)
        var highlight := Color(minf(1.0, tint.r + 0.16), minf(1.0, tint.g + 0.16), minf(1.0, tint.b + 0.16), 0.92)
        var inner_stone := STONE_MID.lerp(tint.darkened(0.68), 0.28)
        var pulse := 0.5 + 0.5 * sin(elapsed * 2.4)
        var pillar_col: Color = profile.pillar_color
        gate_ready = _evaluate_gate_ready()
        var slice := SECRET_SEAL_ART.ending_gate_slice(ending, gate_ready)
        if not slice.is_empty():
            _draw_hand_drawn_ending_gate(slice, pillar_col, pulse)
            return
        if ending == "ending_a":
            _draw_sealed_bell_crown(inner_stone, accent, highlight, pillar_col, pulse, int(profile.halo_rings))
        elif ending == "ending_b":
            _draw_severed_crown_arch(inner_stone, accent, highlight, pillar_col, pulse)
        else:
            _draw_woven_loom_crown(inner_stone, accent, highlight, pillar_col, pulse)

    func _draw_hand_drawn_ending_gate(slice: Dictionary, pillar_col: Color, pulse: float) -> void:
        var tex := slice.get("texture") as Texture2D
        var src_rect: Rect2 = slice.get("region", Rect2())
        if tex == null or src_rect.size.x <= 0.0 or src_rect.size.y <= 0.0:
            return
        var art_scale := 0.68 if ending == "ending_c" else 0.65
        var draw_size := src_rect.size * art_scale
        var ground_y := 68.0
        var dst := Rect2(Vector2(-draw_size.x * 0.5, ground_y - draw_size.y), draw_size)
        if gate_ready:
            var glow_col := Color(pillar_col.r, pillar_col.g, pillar_col.b, pillar_col.a * lerpf(0.75, 1.15, pulse))
            _draw_threshold_light_pillar(draw_size.x * 0.22, dst.position.y + draw_size.y * 0.26, ground_y - 4.0, glow_col, pulse)
        var mod_col := Color(1.0, 1.0, 1.0, 0.98) if gate_ready else Color(0.86, 0.87, 0.91, 0.96)
        draw_texture_rect_region(tex, dst, src_rect, mod_col)

    func _draw_threshold_light_pillar(half_w: float, top_y: float, bottom_y: float, base_col: Color, pulse: float) -> void:
        var breath := lerpf(0.76, 1.08, pulse)
        for layer_i in 3:
            var frac := 1.0 - float(layer_i) * 0.28
            var w := half_w * frac
            var col := Color(base_col.r, base_col.g, base_col.b, base_col.a * (0.42 + float(layer_i) * 0.30) * breath)
            draw_colored_polygon(PackedVector2Array([
                Vector2(-w * 0.72, top_y),
                Vector2(w * 0.72, top_y),
                Vector2(w, bottom_y),
                Vector2(-w, bottom_y),
            ]), col)
        # Luminous threshold sill strip anchoring the portal floor
        draw_line(Vector2(-half_w * 1.15, bottom_y), Vector2(half_w * 1.15, bottom_y), Color(base_col.r, base_col.g, base_col.b, minf(0.85, base_col.a * 2.6 * breath)), 2.6, false)

    func _draw_stepped_gothic_plinth(half_w: float, accent: Color, stone: Color) -> void:
        draw_rect(Rect2(-half_w - 6.0, 62.0, (half_w + 6.0) * 2.0, 8.0), stone)
        draw_rect(Rect2(-half_w - 2.0, 56.0, (half_w + 2.0) * 2.0, 6.5), stone.lightened(0.08))
        draw_line(Vector2(-half_w - 6.0, 62.0), Vector2(half_w + 6.0, 62.0), Color(accent.r, accent.g, accent.b, 0.56), 1.6, false)
        draw_line(Vector2(-half_w - 2.0, 56.0), Vector2(half_w + 2.0, 56.0), Color(accent.r, accent.g, accent.b, 0.42), 1.3, false)

    func _draw_sealed_bell_crown(inner_stone: Color, accent: Color, highlight: Color, pillar_col: Color, pulse: float, halo_rings: int) -> void:
        # 1. Golden resonance halo behind the bronze cathedral carillon arch
        var halo_c := Vector2(0.0, -34.0)
        for ring_i in halo_rings:
            var radius := 36.0 + float(ring_i) * 10.5
            var alpha := lerpf(0.32, 0.11, float(ring_i) / float(maxi(1, halo_rings - 1))) * lerpf(0.84, 1.14, pulse)
            draw_arc(halo_c, radius, PI * 1.06, PI * 1.94, 24, Color(BRONZE_GOLD.r, BRONZE_GOLD.g, BRONZE_GOLD.b, alpha), 1.8 - float(ring_i) * 0.2, false)
        for ray_i in 7:
            var ang := lerpf(PI * 1.12, PI * 1.88, float(ray_i) / 6.0)
            var dir := Vector2.from_angle(ang)
            draw_line(halo_c + dir * 42.0, halo_c + dir * (58.0 + 4.0 * pulse), Color(BRONZE_GOLD.r, BRONZE_GOLD.g, BRONZE_GOLD.b, 0.24), 1.3, false)

        # 2. Solid closed bronze cathedral carillon stonework & stepped plinth
        draw_colored_polygon(silhouette_polygon, STONE_DARK)
        draw_polyline(silhouette_polygon, accent, 2.6, false)
        draw_line(silhouette_polygon[silhouette_polygon.size() - 1], silhouette_polygon[0], accent, 2.6, false)
        _draw_stepped_gothic_plinth(54.0, accent, STONE_DARK)

        # Carved gothic stone relief: lancet blind-arches on left/right buttress piers + arch voussoir seams
        for side: float in [-1.0, 1.0]:
            var px := side * 38.0
            var lancet := PackedVector2Array([
                Vector2(px - 4.5, 48.0), Vector2(px - 4.5, -10.0),
                Vector2(px, -22.0), Vector2(px + 4.5, -10.0), Vector2(px + 4.5, 48.0)
            ])
            draw_colored_polygon(lancet, inner_stone.darkened(0.28))
            draw_polyline(lancet, Color(accent, 0.56), 1.4, false)
            # Carved stone masonry courses & pier capital molding
            for course_y: float in [-14.0, 6.0, 26.0, 44.0]:
                draw_line(Vector2(side * 31.0, course_y), Vector2(side * 45.0, course_y), Color(accent, 0.30), 1.2, false)
            # Flanking miniature carillon chime bells set into upper arch spandrels
            var mini_c := Vector2(side * 24.0, -34.0)
            draw_colored_polygon(PackedVector2Array([
                mini_c + Vector2(-4.0, -8.0), mini_c + Vector2(4.0, -8.0),
                mini_c + Vector2(7.0, 4.0), mini_c + Vector2(-7.0, 4.0)
            ]), Color(BRONZE_GOLD.darkened(0.26), 0.82))
            draw_line(mini_c + Vector2(-7.0, 4.0), mini_c + Vector2(7.0, 4.0), highlight, 1.4, false)
            draw_circle(mini_c + Vector2(0.0, 6.5), 1.6, highlight)
        # Carved arch voussoir joints radiating around cupola curve
        for v_i in 7:
            var va := lerpf(PI * 1.14, PI * 1.86, float(v_i) / 6.0)
            var vdir := Vector2.from_angle(va)
            draw_line(Vector2(0.0, -18.0) + vdir * 34.0, Vector2(0.0, -18.0) + vdir * 45.0, Color(accent, 0.36), 1.3, false)

        # 3. Closed twin bronze-shutter door leaves + golden threshold light pillar
        var door_panel := PackedVector2Array([
            Vector2(-30, 58), Vector2(-30, -18), Vector2(-20, -40), Vector2(0, -50),
            Vector2(20, -40), Vector2(30, -18), Vector2(30, 58)
        ])
        draw_colored_polygon(door_panel, inner_stone)
        _draw_threshold_light_pillar(26.0, -46.0, 58.0, pillar_col, pulse)
        draw_polyline(door_panel, Color(accent, 0.78), 2.1, false)
        # Draw shutter seams and forged bronze strapwork hinges around/below the bell niche
        draw_line(Vector2(0, -48), Vector2(0, -36), STONE_DARK, 3.0, false)
        draw_line(Vector2(0, 10), Vector2(0, 58), STONE_DARK, 3.0, false)
        draw_line(Vector2(0, 12), Vector2(0, 56), Color(BRONZE_GOLD, 0.48 * lerpf(0.75, 1.15, pulse)), 1.4, false)
        draw_line(Vector2(-30, -6.0), Vector2(-18, -6.0), Color(accent, 0.72), 2.4, false)
        draw_line(Vector2(18, -6.0), Vector2(30, -6.0), Color(accent, 0.72), 2.4, false)
        for strap_y: float in [24.0, 44.0]:
            draw_line(Vector2(-30, strap_y), Vector2(30, strap_y), Color(accent, 0.72), 2.4, false)
            for rx: float in [-24.0, -12.0, 12.0, 24.0]:
                draw_circle(Vector2(rx, strap_y), 1.5, highlight)

        # 4. Heraldic Gilded Bell-Crown Keystone & Cupola Diadem
        draw_polyline(crown_points, highlight, 2.6, false)
        var keystone := PackedVector2Array([
            Vector2(-10.0, -62.0), Vector2(-7.0, -78.0), Vector2(0.0, -88.0),
            Vector2(7.0, -78.0), Vector2(10.0, -62.0), Vector2(0.0, -56.0)
        ])
        draw_colored_polygon(keystone, Color(BRONZE_GOLD.darkened(0.24), 0.92))
        draw_polyline(keystone, highlight, 1.8, false)
        draw_circle(Vector2(0, -70), 3.2, highlight, true, -1.0, false)
        draw_circle(Vector2(0, -88), 5.0, highlight, true, -1.0, false)
        draw_arc(Vector2(0, -88), 8.2, 0.0, TAU, 16, Color(BRONZE_GOLD, 0.56), 1.3, false)

        # 5. Great central cast-bronze cathedral bell body (EndingGateCrest provides bright rim/clapper above)
        var bell := PackedVector2Array([
            Vector2(-7, -36), Vector2(-16, -6), Vector2(-21, 8), Vector2(21, 8),
            Vector2(16, -6), Vector2(7, -36)
        ])
        draw_colored_polygon(bell, Color(accent.darkened(0.18), 0.92))
        draw_line(Vector2(-17, 2), Vector2(17, 2), Color(highlight, 0.55), 1.4, false)
        draw_circle(Vector2(0, 22), 3.8, highlight, true, -1.0, false)
        # Quiet concentric resonance arcs engraved in the closed tympanum
        draw_arc(Vector2(0, -18), 38.0, PI * 1.15, PI * 1.85, 20, Color(accent, 0.48), 1.6, false)
        draw_arc(Vector2(0, -18), 46.0, PI * 1.22, PI * 1.78, 18, Color(accent, 0.34), 1.4, false)

    func _draw_severed_crown_arch(inner_stone: Color, accent: Color, highlight: Color, pillar_col: Color, pulse: float) -> void:
        # 1. Left and right split obsidian pillars & jagged fractured crown wings derived from silhouette_polygon
        var left_wing := silhouette_polygon.slice(0, 7)
        left_wing.append(Vector2(-26, -12))
        left_wing.append(Vector2(-32, 58))
        var right_wing := silhouette_polygon.slice(8, 15)
        right_wing.append(Vector2(32, 58))
        right_wing.append(Vector2(26, -10))

        # Wide abyssal open breach + obsidian-crimson rift light pillar rising from shattered threshold
        draw_colored_polygon(PackedVector2Array([
            Vector2(-34, 62), Vector2(-28, -14), silhouette_polygon[6], silhouette_polygon[7],
            silhouette_polygon[8], Vector2(28, -12), Vector2(34, 62)
        ]), Color(0.03, 0.02, 0.05, 0.90))
        _draw_threshold_light_pillar(25.0, -34.0, 62.0, pillar_col, pulse)

        draw_colored_polygon(left_wing, STONE_OBSIDIAN)
        draw_colored_polygon(right_wing, STONE_OBSIDIAN)
        # Gothic beveled ashlar stone fractures & forged obsidian-steel shear blades on inner jambs
        for side: float in [-1.0, 1.0]:
            var shear_blade := PackedVector2Array([
                Vector2(side * 28.0, -16.0),
                Vector2(side * 38.0, -28.0),
                Vector2(side * 34.0, 22.0),
                Vector2(side * 21.0, 40.0),
                Vector2(side * 27.0, 12.0),
            ])
            draw_colored_polygon(shear_blade, inner_stone.darkened(0.18))
            draw_polyline(shear_blade, Color(highlight, 0.72), 1.6, false)
            # Jagged fracture fault lines across each obsidian stone pier
            draw_polyline(PackedVector2Array([
                Vector2(side * 50.0, -14.0), Vector2(side * 40.0, -4.0), Vector2(side * 44.0, 8.0), Vector2(side * 34.0, 16.0)
            ]), Color(CRIMSON, 0.52), 1.4, false)
            draw_polyline(PackedVector2Array([
                Vector2(side * 52.0, 32.0), Vector2(side * 41.0, 42.0), Vector2(side * 46.0, 52.0)
            ]), Color(accent, 0.42), 1.3, false)

        # Stroke outer pillar flanks and inner breach jambs
        draw_polyline(silhouette_polygon.slice(0, 5), accent, 2.6, false)
        draw_polyline(silhouette_polygon.slice(10, 15), accent, 2.6, false)
        draw_polyline(PackedVector2Array([silhouette_polygon[6], Vector2(-26, -12), Vector2(-32, 58)]), accent, 2.4, false)
        draw_polyline(PackedVector2Array([silhouette_polygon[8], Vector2(26, -10), Vector2(32, 58)]), accent, 2.4, false)
        # Exposed stepped shear-crack facets rendered directly from crown_points
        draw_polyline(crown_points.slice(0, 4), highlight, 2.8, false)
        draw_polyline(crown_points.slice(4, 8), highlight, 2.8, false)

        # 2. Cloven Crown Keystone Halves clinging separately to the left & right fractured cusps
        for side: float in [-1.0, 1.0]:
            var half_key := PackedVector2Array([
                Vector2(side * 16.0, -34.0), Vector2(side * 26.0, -56.0),
                Vector2(side * 38.0, -64.0), Vector2(side * 30.0, -42.0),
                Vector2(side * 19.0, -28.0)
            ])
            draw_colored_polygon(half_key, Color(CRIMSON.darkened(0.45), 0.90))
            draw_polyline(half_key, highlight, 1.7, false)

        # 3. Severed iron chain links & taut severed crimson threads snapping with ember sparks (zero bridge!)
        var sway := sin(elapsed * 2.4) * 1.4
        for side: float in [-1.0, 1.0]:
            var top_pt := Vector2(side * 22.0, -40.0)
            for link in 3:
                var ly := top_pt.y + 10.0 + float(link) * 12.0
                var lx := top_pt.x - side * float(link) * 2.5 + sway * float(link) * 0.35
                draw_rect(Rect2(lx - 3.5, ly - 4.5, 7.0, 9.0), Color(inner_stone.lightened(0.28), 0.90), false, 1.8)
            # Taut severed crimson thread snapped short at the breach edge + flaring ember spark diamond
            for thread_i in 2:
                var anchor_y := -18.0 + float(thread_i) * 34.0
                var snap_pt := Vector2(side * (13.0 + float(thread_i) * 4.0), anchor_y + 7.0)
                var wall_pt := Vector2(side * 46.0, anchor_y - 4.0)
                draw_line(wall_pt, snap_pt, CRIMSON, 1.8, false)
                var spark_s := lerpf(2.8, 5.2, 0.5 + 0.5 * sin(elapsed * 4.2 + side * 1.1 + float(thread_i) * 1.7))
                var spark_col := Color(EMBER_SPARK.r, EMBER_SPARK.g, EMBER_SPARK.b, lerpf(0.65, 1.0, pulse))
                draw_line(snap_pt + Vector2(-spark_s, 0.0), snap_pt + Vector2(spark_s, 0.0), spark_col, 1.6, false)
                draw_line(snap_pt + Vector2(0.0, -spark_s), snap_pt + Vector2(0.0, spark_s), spark_col, 1.6, false)
                draw_circle(snap_pt, 1.8, highlight)

        # 4. Cracked obsidian stone threshold sill split across the bottom of the open breach
        draw_rect(Rect2(-56.0, 62.0, 48.0, 7.0), STONE_OBSIDIAN)
        draw_rect(Rect2(10.0, 62.0, 46.0, 7.0), STONE_OBSIDIAN)
        draw_line(Vector2(-52, 62), Vector2(-8, 62), accent, 3.0, false)
        draw_line(Vector2(10, 62), Vector2(52, 62), accent, 3.0, false)
        draw_polyline(PackedVector2Array([Vector2(-6, 56), Vector2(1, 63), Vector2(-3, 70)]), EMBER_SPARK, 2.2, false)

    func _draw_woven_loom_crown(inner_stone: Color, accent: Color, highlight: Color, pillar_col: Color, pulse: float) -> void:
        # 1. Tall luminous ivory-crimson loom rose-arch backing & stepped alabaster plinth
        draw_colored_polygon(silhouette_polygon, Color(STONE_DARK, 0.88))
        draw_polyline(silhouette_polygon, Color(IVORY_STONE, 0.62), 2.4, false)
        draw_polyline(silhouette_polygon, Color(accent, 0.72), 1.4, false)
        _draw_stepped_gothic_plinth(56.0, IVORY_STONE, inner_stone.darkened(0.32))

        # Radiant luminous ivory-crimson threshold light pillar ascending through the open loom doorway
        _draw_threshold_light_pillar(28.0, -78.0, 60.0, pillar_col, pulse)
        _draw_threshold_light_pillar(14.0, -68.0, 60.0, Color(CRIMSON.r, CRIMSON.g, CRIMSON.b, 0.16), pulse)

        # 2. Gothic Loom Rose-Arch Tracery (8-petal carved rose medallion behind the diamond crown halo)
        var rose_c := Vector2(0.0, -40.0)
        draw_arc(rose_c, 28.0, 0.0, TAU, 28, Color(IVORY_STONE, 0.56), 1.8, false)
        draw_arc(rose_c, 20.0, 0.0, TAU, 24, Color(accent, 0.46), 1.4, false)
        for petal_i in 8:
            var p_ang := float(petal_i) * (TAU / 8.0)
            var p_dir := Vector2.from_angle(p_ang)
            var petal_tip := rose_c + p_dir * 27.0
            draw_line(rose_c + p_dir * 9.0, petal_tip, Color(IVORY_STONE, 0.50), 1.3, false)
            draw_circle(rose_c + p_dir * 23.0, 2.4, Color(accent, 0.42))

        # 3. Fluted ivory-stone loom spindle piers & outstretched shuttle arms
        for side: float in [-1.0, 1.0]:
            var sx := side * 46.0
            var spindle := PackedVector2Array([
                Vector2(sx - 6.0, 68), Vector2(sx - 4.0, -52), Vector2(sx, -70),
                Vector2(sx + 4.0, -52), Vector2(sx + 6.0, 68)
            ])
            draw_colored_polygon(spindle, inner_stone.lerp(IVORY_STONE, 0.22))
            draw_polyline(spindle, IVORY_STONE, 2.0, false)
            draw_line(Vector2(sx, -56), Vector2(sx, -44), STONE_DARK, 2.6, false)
            # Carved bobbin rings along each spindle shaft
            for ring_y: float in [-10.0, 16.0, 42.0]:
                draw_line(Vector2(sx - 6.5, ring_y), Vector2(sx + 6.5, ring_y), Color(IVORY_STONE, 0.72), 1.8, false)
            # Outstretched horizontal loom shuttle arms
            draw_polyline(PackedVector2Array([
                Vector2(side * 34.0, -34.0), Vector2(side * 64.0, -34.0), Vector2(side * 44.0, -24.0)
            ]), highlight, 2.4, false)

        # 4. Radiant upper diamond-crown loom halo & Loom-Crown Rose Keystone
        draw_polyline(crown_points, highlight, 2.4, false)
        draw_line(crown_points[crown_points.size() - 1], crown_points[0], highlight, 2.4, false)
        var rose_keystone := PackedVector2Array([
            Vector2(0.0, -96.0), Vector2(8.0, -82.0), Vector2(0.0, -70.0), Vector2(-8.0, -82.0)
        ])
        draw_colored_polygon(rose_keystone, Color(IVORY_STONE, 0.88))
        draw_polyline(rose_keystone, highlight, 1.8, false)
        draw_circle(Vector2(0.0, -82.0), 3.0, CRIMSON, true, -1.0, false)
        draw_circle(Vector2(0.0, -96.0), 3.4, highlight, true, -1.0, false)

        # Six radial testimony-stitch pins set around the upper loom crown arc
        for i in 6:
            var angle := lerpf(PI * 1.12, PI * 1.88, float(i) / 5.0)
            var dir := Vector2.from_angle(angle)
            draw_line(rose_c + dir * 24.0, rose_c + dir * 37.0, IVORY_STONE, 1.9, false)
            draw_circle(rose_c + dir * 39.0, 2.3, highlight, true, -1.0, false)

        # 5. Ascending interwoven ivory-and-crimson tapestry threads converging on the central rewoven knot
        var knot := Vector2(0, -38)
        for anchor: Vector2 in [
            Vector2(-58, -34), Vector2(58, -34), Vector2(-46, -50), Vector2(46, -50),
            Vector2(-32, 18), Vector2(32, 18), Vector2(0, -86)
        ]:
            draw_line(anchor, knot, CRIMSON, 1.9, false)
        # Ascending interwoven doorway warp threads & subtle rising luminous stitch beads
        for side: float in [-1.0, 1.0]:
            var base_pt := Vector2(side * 34.0, 58.0)
            var mid_pt := Vector2(side * 24.0, 18.0)
            var top_pt := Vector2(side * 12.0, -8.0)
            draw_polyline(PackedVector2Array([base_pt, mid_pt, top_pt, knot]), Color(CRIMSON, 0.78), 2.0, false)
            draw_polyline(PackedVector2Array([
                Vector2(side * 28.0, 58.0), Vector2(side * 16.0, 22.0), Vector2(side * 22.0, -6.0), Vector2(0.0, -70.0)
            ]), Color(IVORY_STONE, 0.56), 1.4, false)
            # Gentle ascending light-stitch bead moving smoothly with elapsed (frozen when elapsed freezes)
            var bead_t := fposmod(elapsed * 0.35 + (0.0 if side < 0.0 else 0.5), 1.0)
            var bead_pos := base_pt.lerp(knot, bead_t)
            draw_circle(bead_pos, 2.2, Color(IVORY_STONE.r, IVORY_STONE.g, IVORY_STONE.b, 0.85 * sin(bead_t * PI)))
        draw_circle(knot, 6.0, STONE_DARK, true, -1.0, false)
        draw_circle(knot, 4.0, CRIMSON, true, -1.0, false)
        draw_circle(knot, 1.8, highlight, true, -1.0, false)


static func spawn_ending_aftermath(level: Node) -> void:
    if level.ending_aftermath != null and is_instance_valid(level.ending_aftermath):
        level.ending_aftermath.queue_free()
    level.ending_aftermath = null
    if level.world_narrative == null:
        return
    var scene: Dictionary = level.world_narrative.aftermath_scene(String(level.config.get("id", "")), level.story_flags)
    for data in level.config.get("save_points", []) if not scene.is_empty() else []:
        if String(data.get("id", "")) != String(scene.anchor):
            continue
        level.ending_aftermath = Node2D.new()
        level.ending_aftermath.set_script(level.ENDING_AFTERMATH_SCRIPT)
        level.ending_aftermath.name = "EndingAftermath"
        level.ending_aftermath.look = String(scene.get("look", "bells"))
        # Beside the lamp, standing on the floor the pedestal stands on.
        level.ending_aftermath.position = level._vec2(data.position) + Vector2(70, 28)
        level.ending_aftermath.set_meta("aftermath", scene)
        LEVEL_HOST.region_parent(level).add_child(level.ending_aftermath)


static func notice_ending_aftermath(level: Node) -> void:
    if not level.active_overlay.is_empty() or level.ending_aftermath == null or not is_instance_valid(level.ending_aftermath):
        return
    var scene: Dictionary = level.ending_aftermath.get_meta("aftermath")
    var flag := String(scene.get("seen_flag", ""))
    if bool(level.story_flags.get(flag, false)) or level.player.global_position.distance_to(level.ending_aftermath.global_position) > level.AFTERMATH_NOTICE_RANGE:
        return
    level.story_flags[flag] = true
    level._save_world()
    # The shrine's own prompt would cover a toast at once; the banner stays.
    level._show_lore_banner("%s · %s" % [String(scene.get("region_name", "")), String(scene.get("line", ""))])


static func ending_gate_entries(level: Node) -> Array:
    var entries: Array = []
    for gate in level.config.get("ending_gates", []):
        if gate is Dictionary:
            entries.append(gate)
    return entries


static func spawn_ending_gates(level: Node, announce: bool = false) -> void:
    if level.ending_gates_spawned:
        return
    var entries: Array = level._ending_gate_entries()
    if entries.is_empty():
        return
    level.ending_gates_spawned = true
    if announce:
        level._play_sfx("ch06_beat_ending_doors", -6.0)
    var anchor := Vector2(level.world_width * 0.5, level.world_height * 0.5)
    if level.boss_actor != null and is_instance_valid(level.boss_actor):
        anchor = level.boss_actor.global_position
    elif level.config.get("boss", {}).has("position"):
        # Reloaded completed regions have no boss actor: keep the ending choice
        # in the authored arena instead of moving it to the player checkpoint.
        anchor = level._vec2(level.config.boss.position)
    elif level.player != null and is_instance_valid(level.player):
        anchor = level.player.global_position
    for index in range(entries.size()):
        var data: Dictionary = entries[index]
        var ending := String(data.get("ending", String(data.get("id", "ending_%d" % index))))
        var area := Area2D.new()
        area.name = String(data.get("id", "ending_gate_%d" % index))
        var fallback := anchor + Vector2(-230.0 + 230.0 * float(index), 0.0)
        area.position = level._vec2(data.get("position", [fallback.x, fallback.y]))
        area.set_meta("kind", "ending_gate")
        area.set_meta("label", String(data.get("label", "结局之门")))
        area.set_meta("ending", ending)
        area.set_meta("requires", data.get("requires", {}))
        area.set_meta("message", String(data.get("message", "")))
        area.set_meta("reject_message", String(data.get("reject_message", "")))
        area.set_meta("object_id", "interactable/" + area.name)

        var shape := CollisionShape2D.new()
        var rectangle := RectangleShape2D.new()
        rectangle.size = level._vec2(data.get("interaction_size", [150, 150]))
        shape.shape = rectangle
        area.add_child(shape)

        var tint: Color = level.ENDING_GATE_TINTS.get(ending, Color(0.82, 0.90, 1.0, 0.90))
        var has_art := SECRET_SEAL_ART.has_ending_gate_art(ending)
        var sprite := Sprite2D.new()
        sprite.name = "EndingGateSprite"
        sprite.z_index = GATE_SPRITE_Z
        level._apply_original_prop(sprite, "gate_closed" if ending == "ending_a" else "gate_open", 150.0)
        sprite.modulate = Color(tint.r * 0.52 + 0.22, tint.g * 0.52 + 0.22, tint.b * 0.52 + 0.22, 0.08 if has_art else 0.68)
        area.add_child(sprite)

        var glow := Line2D.new()
        glow.name = "EndingGateGlow"
        glow.width = 2.8
        glow.antialiased = false
        glow.closed = ending != "ending_b"
        glow.default_color = Color(tint.r, tint.g, tint.b, 0.34 if has_art else 0.72)
        if ending == "ending_a":
            glow.points = PackedVector2Array([
                Vector2(-48, 56), Vector2(-48, -16), Vector2(-42, -44), Vector2(-26, -68),
                Vector2(0, -88), Vector2(26, -68), Vector2(42, -44), Vector2(48, -16),
                Vector2(48, 56)
            ])
        elif ending == "ending_b":
            glow.points = PackedVector2Array([
                Vector2(-52, 54), Vector2(-48, -28), Vector2(-54, -52), Vector2(-44, -78),
                Vector2(-22, -56), Vector2(-14, -30), Vector2(14, -34), Vector2(26, -54),
                Vector2(48, -72), Vector2(54, -44), Vector2(48, -22), Vector2(52, 54)
            ])
        else:
            glow.points = PackedVector2Array([
                Vector2(0, -96), Vector2(26, -66), Vector2(64, -34), Vector2(50, -10),
                Vector2(52, 56), Vector2(0, 44), Vector2(-52, 56), Vector2(-50, -10),
                Vector2(-64, -34), Vector2(-26, -66)
            ])
        glow.z_index = GATE_GLOW_Z
        area.add_child(glow)

        var craft := EndingGateCraft.new()
        craft.name = "EndingGateCraft"
        craft.z_index = GATE_CRAFT_Z
        craft.configure(ending, tint, glow)
        area.add_child(craft)

        var crest := Line2D.new()
        crest.name = "EndingGateCrest"
        crest.width = 2.2
        crest.antialiased = false
        crest.default_color = Color(minf(1.0, tint.r + 0.14), minf(1.0, tint.g + 0.14), minf(1.0, tint.b + 0.14), 0.26 if has_art else 0.86)
        if ending == "ending_a":
            crest.points = PackedVector2Array([
                Vector2(-16, 8), Vector2(-12, -20), Vector2(0, -36), Vector2(12, -20),
                Vector2(16, 8), Vector2(0, 8), Vector2(0, 22)
            ])
        elif ending == "ending_b":
            crest.points = PackedVector2Array([
                Vector2(-32, -46), Vector2(-18, -28), Vector2(-8, -12), Vector2(8, -20),
                Vector2(20, -34), Vector2(34, -44)
            ])
        else:
            crest.closed = true
            crest.points = PackedVector2Array([
                Vector2(0, -64), Vector2(18, -46), Vector2(32, -38), Vector2(18, -28),
                Vector2(0, -10), Vector2(-18, -28), Vector2(-32, -38), Vector2(-18, -46)
            ])
        crest.z_index = GATE_CREST_Z
        area.add_child(crest)

        level._add_wayfinding(area)
        area.body_entered.connect(level._on_interactable_entered.bind(area))
        area.body_exited.connect(level._on_interactable_exited.bind(area))
        LEVEL_HOST.region_parent(level).add_child(area)
        craft.refresh_gate_state()
    level._toast("守门者陨落 · 结局之门显现")


static func ending_gate_missing_requirements(level: Node, requires_value: Variant) -> Array[String]:
    var missing: Array[String] = []
    if typeof(requires_value) != TYPE_DICTIONARY:
        return missing
    var requires: Dictionary = requires_value
    for item_value in requires.get("items", []):
        var item_id := String(item_value)
        if not item_id.is_empty() and int(level.inventory_counts.get(item_id, 0)) <= 0:
            missing.append(level._item_display_name(item_id))
    for flag_value in requires.get("flags", []):
        var flag := String(flag_value)
        if not flag.is_empty() and not bool(level.story_flags.get(flag, false)):
            missing.append(flag)
    return missing


## Evaluate whether another ending gate meets its world/evidence unlock criteria
## for same-save epilogue revisit without ever replacing the committed canon choice.
static func can_revisit_alternate_ending(level: Node, ending: String) -> Dictionary:
    if ending.is_empty() or not is_instance_valid(level):
        return {"eligible": false, "title": ending, "message": "", "known_missing": [], "hidden_missing_count": 0}
    if level.world_mode and level.world_narrative != null:
        var probe_flags: Dictionary = level.story_flags.duplicate(true)
        probe_flags.erase("ending_chosen")
        for eid in ["ending_a", "ending_b", "ending_c"]:
            probe_flags.erase(eid + "_done")
        var evaluated: Dictionary = level.world_narrative.evaluate_ending(ending, level.inventory_counts, probe_flags)
        return {
            "eligible": bool(evaluated.get("available", false)),
            "title": String(evaluated.get("title", ending)),
            "message": String(evaluated.get("message", "")),
            "known_missing": evaluated.get("known_missing", []),
            "hidden_missing_count": int(evaluated.get("hidden_missing_count", 0)),
        }
    return {"eligible": false, "title": ending, "message": "", "known_missing": [], "hidden_missing_count": 0}


static func eligible_alternate_endings(level: Node, chosen: String) -> Array[String]:
    var result: Array[String] = []
    if chosen.is_empty() or not is_instance_valid(level):
        return result
    for eid in ["ending_a", "ending_b", "ending_c"]:
        if eid == chosen:
            continue
        if bool(can_revisit_alternate_ending(level, eid).get("eligible", false)):
            result.append(eid)
    return result


static func activate_ending_gate(level: Node, area: Area2D) -> void:
    if not level._can_interact_with_world() or area == null or not is_instance_valid(area):
        return
    var ending := String(area.get_meta("ending", ""))
    var chosen := String(level.story_flags.get("ending_chosen", ""))
    if level.world_mode and level.world_narrative != null:
        chosen = String(level.world_narrative.restored_ending_flags(level.story_flags).get("ending_chosen", ""))
    if not chosen.is_empty():
        if chosen == ending:
            if level.win_label != null:
                var saved_message := String(area.get_meta("message", ""))
                if level.world_mode and level.world_narrative != null:
                    saved_message = String(level.world_narrative.evaluate_ending(chosen, level.inventory_counts, level.story_flags).get("message", saved_message))
                level.win_label.text = saved_message
                level.win_label.visible = true
            level._toast("结局已选定：" + String(area.get_meta("label", ending)))
        else:
            var chosen_title := chosen
            if level.world_mode and level.world_narrative != null:
                chosen_title = String(level.world_narrative.evaluate_ending(chosen, level.inventory_counts, level.story_flags).get("title", chosen))
            var revisit := can_revisit_alternate_ending(level, ending)
            if bool(revisit.get("eligible", false)):
                level._toast("正典结局已定（%s）；可于此门再次瞻仰「%s」尾声。" % [chosen_title, String(revisit.get("title", ending))])
            else:
                level._toast("结局已定（%s），此门不再回应。" % chosen_title)
        return
    var evaluated: Dictionary = {}
    var missing: Array[String] = []
    var gate_available := false
    if level.world_mode and level.world_narrative != null:
        evaluated = level.world_narrative.evaluate_ending(ending, level.inventory_counts, level.story_flags)
        gate_available = bool(evaluated.get("available", false))
        for requirement in evaluated.get("known_missing", []):
            missing.append(String(requirement.get("label", requirement.get("id", ""))))
        var hidden_missing_count := int(evaluated.get("hidden_missing_count", 0))
        if hidden_missing_count > 0:
            missing.append("尚有%d条未发现证言" % hidden_missing_count)
        if not gate_available and missing.is_empty():
            missing.append("仍有未完成要求")
    else:
        missing = ending_gate_missing_requirements(level, area.get_meta("requires", {}))
        gate_available = missing.is_empty()
    if not gate_available:
        var reject := String(area.get_meta("reject_message", ""))
        if reject.is_empty():
            reject = "此门未应 · 缺少：" + " / ".join(missing)
        # 门拒绝=取消音（音频规格 §4.5 ui_menu_cancel，Kenney Interface）。
        level._play_sfx("ui_menu_cancel", -4.0)
        level._toast(reject)
        return
    var flags_before: Dictionary = level.story_flags.duplicate(true)
    var currency_before: int = level.currency_count
    var world_before: Dictionary = level.world_state.data.duplicate(true) if level.world_state != null else {}
    var build_before: Dictionary = level.build_system.serialize() if level.build_system != null else {}
    if not evaluated.is_empty():
        for flag in evaluated.get("grant_flags", []):
            level.story_flags[String(flag)] = true
        level.story_flags["ending_consequences"] = evaluated.get("consequences", {}).duplicate(true)
    level.story_flags["ending_chosen"] = ending
    level.story_flags[ending + "_done"] = true
    if level.world_mode and level.world_narrative != null:
        level.story_flags = level.world_narrative.restored_ending_flags(level.story_flags)
    level._check_wish_board_rewards(false)
    if not level._save_world():
        level._rollback_narrative_transaction(flags_before, currency_before, world_before, build_before)
        level._toast("归途记录未能写入；结局尚未选定，请重试。")
        return
    if not evaluated.is_empty():
        area.set_meta("message", String(evaluated.get("message", area.get_meta("message", ""))))
    level._spawn_ending_aftermath()
    for child in LEVEL_HOST.children(level):
        if child is Area2D and String(child.get_meta("kind", "")) == "npc":
            level._apply_world_npc_state(child)
        elif child is Area2D and String(child.get_meta("kind", "")) == "ending_gate":
            var gate_craft := child.get_node_or_null("EndingGateCraft") as Node2D
            if gate_craft != null and gate_craft.has_method("refresh_gate_state"):
                gate_craft.refresh_gate_state()
    level._refresh_wish_board_overlay()
    level._play_sfx("interact", -6.0)
    # 结局确认音 + 终止式 stinger（音频规格 §3.8）：stinger 挂 root 防演出切场截断。
    level._play_sfx("ui_menu_confirm", 0.0)
    level._play_sfx_persistent(String(level.ENDING_STINGER_SFX.get(ending, "ending_a_stinger")), -5.0)
    # 三结局全曲（规格 §3.8）：短 stinger 之后紧跟整曲（MusicStinger 总线）。
    if level.audio_director != null:
        level.audio_director.play_stinger(ending)
    if level.win_label != null:
        level.win_label.text = String(area.get_meta("message", "结局：" + ending))
        level.win_label.visible = true
    level._toast("结局达成：" + String(area.get_meta("label", ending)))
    level._refresh_hud()
