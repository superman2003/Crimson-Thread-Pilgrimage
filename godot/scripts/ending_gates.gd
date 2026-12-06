extends RefCounted
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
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
    const CRIMSON := Color(0.92, 0.25, 0.34, 0.92)
    var ending := "ending_a"
    var craft_kind := "sealed_bell_crown"
    var tint := Color(1.0, 0.84, 0.38, 0.92)
    var silhouette_polygon := PackedVector2Array()
    var crown_points := PackedVector2Array()
    var glow_node: Line2D = null
    var elapsed := 0.0
    var clock := MOTION.new()

    func configure(ending_id: String, gate_tint: Color, glow: Line2D) -> void:
        ending = ending_id
        tint = gate_tint
        glow_node = glow
        if ending == "ending_a":
            craft_kind = "sealed_bell_crown"
            # Tall, closed, symmetric bell-cupola crown monolith.
            silhouette_polygon = PackedVector2Array([
                Vector2(-56, 68), Vector2(-52, 54), Vector2(-46, 54), Vector2(-46, -16),
                Vector2(-52, -24), Vector2(-44, -44), Vector2(-26, -68), Vector2(0, -86),
                Vector2(26, -68), Vector2(44, -44), Vector2(52, -24), Vector2(46, -16),
                Vector2(46, 54), Vector2(52, 54), Vector2(56, 68)
            ])
            crown_points = PackedVector2Array([
                Vector2(-36, -42), Vector2(-24, -64), Vector2(-12, -52), Vector2(0, -82),
                Vector2(12, -52), Vector2(24, -64), Vector2(36, -42)
            ])
        elif ending == "ending_b":
            craft_kind = "severed_crown_arch"
            # Fractured, split-open twin-wing broken crown (no closed apex).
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
            # Tallest diamond-halo & outstretched shuttle-arm loom gateway.
            silhouette_polygon = PackedVector2Array([
                Vector2(-54, 68), Vector2(-50, -14), Vector2(-62, -34), Vector2(-48, -56),
                Vector2(-26, -64), Vector2(0, -92), Vector2(26, -64), Vector2(48, -56),
                Vector2(62, -34), Vector2(50, -14), Vector2(54, 68)
            ])
            crown_points = PackedVector2Array([
                Vector2(0, -92), Vector2(22, -62), Vector2(58, -34), Vector2(24, -12),
                Vector2(0, -6), Vector2(-24, -12), Vector2(-58, -34), Vector2(-22, -62)
            ])
        set_meta("craft_kind", craft_kind)
        queue_redraw()

    func _process(delta: float) -> void:
        if not clock.step(self, delta):
            return
        elapsed = clock.elapsed
        if is_instance_valid(glow_node):
            var pulse := 0.5 + 0.5 * sin(elapsed * 2.4)
            var scale_factor := lerpf(0.98, 1.05, pulse)
            glow_node.scale = Vector2(scale_factor, scale_factor)
            glow_node.modulate.a = lerpf(0.62, 1.0, pulse)

    func _draw() -> void:
        var accent := Color(tint.r, tint.g, tint.b, 0.90)
        var highlight := Color(minf(1.0, tint.r + 0.16), minf(1.0, tint.g + 0.16), minf(1.0, tint.b + 0.16), 0.92)
        var inner_stone := STONE_MID.lerp(tint.darkened(0.68), 0.28)
        if ending == "ending_a":
            _draw_sealed_bell_crown(inner_stone, accent, highlight)
        elif ending == "ending_b":
            _draw_severed_crown_arch(inner_stone, accent, highlight)
        else:
            _draw_woven_loom_crown(inner_stone, accent, highlight)

    func _draw_sealed_bell_crown(inner_stone: Color, accent: Color, highlight: Color) -> void:
        # Solid closed bell-cupola stonework & stepped plinth.
        draw_colored_polygon(silhouette_polygon, STONE_DARK)
        draw_polyline(silhouette_polygon, accent, 2.6, true)
        draw_line(silhouette_polygon[silhouette_polygon.size() - 1], silhouette_polygon[0], accent, 2.6, true)
        # Closed twin bronze-shutter door leaves inside the arch.
        var door_panel := PackedVector2Array([
            Vector2(-30, 58), Vector2(-30, -18), Vector2(-20, -40), Vector2(0, -50),
            Vector2(20, -40), Vector2(30, -18), Vector2(30, 58)
        ])
        draw_colored_polygon(door_panel, inner_stone)
        draw_polyline(door_panel, Color(accent, 0.72), 2.0, true)
        # Draw shutter seams and straps only on exposed leaves around/below the bell niche.
        draw_line(Vector2(0, -48), Vector2(0, -36), STONE_DARK, 3.0, true)
        draw_line(Vector2(0, 10), Vector2(0, 58), STONE_DARK, 3.0, true)
        draw_line(Vector2(-30, -6.0), Vector2(-18, -6.0), Color(accent, 0.68), 2.4, true)
        draw_line(Vector2(18, -6.0), Vector2(30, -6.0), Color(accent, 0.68), 2.4, true)
        for strap_y: float in [24.0, 44.0]:
            draw_line(Vector2(-30, strap_y), Vector2(30, strap_y), Color(accent, 0.68), 2.4, true)
        # Closed three-point crown diadem wrapping the cupola.
        draw_polyline(crown_points, highlight, 2.6, true)
        draw_circle(Vector2(0, -86), 5.0, highlight, true, -1.0, true)
        # Shaded bronze bell body (EndingGateCrest provides the bright rim and clapper above it).
        var bell := PackedVector2Array([
            Vector2(-7, -36), Vector2(-16, -6), Vector2(-21, 8), Vector2(21, 8),
            Vector2(16, -6), Vector2(7, -36)
        ])
        draw_colored_polygon(bell, Color(accent.darkened(0.18), 0.90))
        draw_circle(Vector2(0, 22), 3.8, highlight, true, -1.0, true)
        # Quiet concentric resonance arcs engraved in the closed tympanum.
        draw_arc(Vector2(0, -18), 38.0, PI * 1.15, PI * 1.85, 20, Color(accent, 0.44), 1.6, true)
        draw_arc(Vector2(0, -18), 46.0, PI * 1.22, PI * 1.78, 18, Color(accent, 0.30), 1.4, true)

    func _draw_severed_crown_arch(inner_stone: Color, accent: Color, highlight: Color) -> void:
        # Left and right split pillars & jagged fractured crown wings derived from silhouette_polygon.
        var left_wing := silhouette_polygon.slice(0, 7)
        left_wing.append(Vector2(-26, -12))
        left_wing.append(Vector2(-32, 58))
        var right_wing := silhouette_polygon.slice(8, 15)
        right_wing.append(Vector2(32, 58))
        right_wing.append(Vector2(26, -10))
        # Wide dark open breach between the severed wings.
        draw_colored_polygon(PackedVector2Array([
            Vector2(-34, 62), Vector2(-28, -14), silhouette_polygon[6], silhouette_polygon[7],
            silhouette_polygon[8], Vector2(28, -12), Vector2(34, 62)
        ]), Color(0.03, 0.03, 0.06, 0.84))
        draw_colored_polygon(left_wing, STONE_DARK)
        draw_colored_polygon(right_wing, STONE_DARK)
        # Stroke only outer pillar flanks and inner breach jambs (no double-stroke on top fracture cusps).
        draw_polyline(silhouette_polygon.slice(0, 5), accent, 2.6, true)
        draw_polyline(silhouette_polygon.slice(10, 15), accent, 2.6, true)
        draw_polyline(PackedVector2Array([silhouette_polygon[6], Vector2(-26, -12), Vector2(-32, 58)]), accent, 2.4, true)
        draw_polyline(PackedVector2Array([silhouette_polygon[8], Vector2(26, -10), Vector2(32, 58)]), accent, 2.4, true)
        # Exposed stepped shear-crack facets rendered directly from crown_points.
        draw_polyline(crown_points.slice(0, 4), highlight, 2.8, true)
        draw_polyline(crown_points.slice(4, 8), highlight, 2.8, true)
        # Severed iron chain links hanging loose from each broken cusp (no bridge across).
        for side: float in [-1.0, 1.0]:
            var top_pt := Vector2(side * 22.0, -40.0)
            for link in 3:
                var y := top_pt.y + 10.0 + link * 12.0
                var x := top_pt.x - side * float(link) * 2.5
                draw_rect(Rect2(x - 3.5, y - 4.5, 7.0, 9.0), Color(inner_stone.lightened(0.28), 0.90), false, 1.8)
        # Cracked stone threshold sill at the bottom of the open breach.
        draw_line(Vector2(-46, 62), Vector2(-8, 62), accent, 3.0, true)
        draw_line(Vector2(10, 62), Vector2(46, 62), accent, 3.0, true)
        draw_polyline(PackedVector2Array([Vector2(-6, 56), Vector2(1, 63), Vector2(-3, 69)]), highlight, 2.0, true)

    func _draw_woven_loom_crown(inner_stone: Color, accent: Color, highlight: Color) -> void:
        # Tall woven loom-crown gateway backing drawn directly from silhouette_polygon.
        draw_colored_polygon(silhouette_polygon, Color(STONE_DARK, 0.86))
        draw_polyline(silhouette_polygon, Color(accent, 0.76), 2.2, true)
        for side: float in [-1.0, 1.0]:
            var sx := side * 46.0
            # Slender loom spindle shaft with needle eye near the top.
            var spindle := PackedVector2Array([
                Vector2(sx - 6.0, 68), Vector2(sx - 4.0, -52), Vector2(sx, -68),
                Vector2(sx + 4.0, -52), Vector2(sx + 6.0, 68)
            ])
            draw_colored_polygon(spindle, inner_stone)
            draw_polyline(spindle, accent, 2.2, true)
            draw_line(Vector2(sx, -56), Vector2(sx, -44), STONE_DARK, 2.6, true)
            # Outstretched horizontal loom shuttle arms.
            draw_polyline(PackedVector2Array([
                Vector2(side * 34.0, -34.0), Vector2(side * 62.0, -34.0), Vector2(side * 44.0, -24.0)
            ]), highlight, 2.4, true)
        # Radiant upper diamond-crown loom halo rendered directly from crown_points.
        draw_polyline(crown_points, highlight, 2.4, true)
        draw_line(crown_points[crown_points.size() - 1], crown_points[0], highlight, 2.4, true)
        # Six radial testimony-stitch pins set around the upper loom crown arc.
        for i in 6:
            var angle := lerpf(PI * 1.12, PI * 1.88, float(i) / 5.0)
            var dir := Vector2.from_angle(angle)
            draw_line(Vector2(0, -40) + dir * 24.0, Vector2(0, -40) + dir * 36.0, accent, 2.0, true)
            draw_circle(Vector2(0, -40) + dir * 38.0, 2.2, highlight, true, -1.0, true)
        # Taut crimson warp-and-weft threads converging on the central rewoven knot.
        var knot := Vector2(0, -38)
        for anchor: Vector2 in [
            Vector2(-56, -34), Vector2(56, -34), Vector2(-46, -50), Vector2(46, -50),
            Vector2(-32, 18), Vector2(32, 18), Vector2(0, -86)
        ]:
            draw_line(anchor, knot, CRIMSON, 1.9, true)
        draw_circle(knot, 5.6, STONE_DARK, true, -1.0, true)
        draw_circle(knot, 3.8, CRIMSON, true, -1.0, true)
        draw_circle(knot, 1.6, highlight, true, -1.0, true)
        # Parted woven curtain edges framing the open rewoven doorway.
        for side: float in [-1.0, 1.0]:
            draw_polyline(PackedVector2Array([
                Vector2(side * 12.0, -4.0), Vector2(side * 28.0, 20.0), Vector2(side * 34.0, 58.0)
            ]), Color(CRIMSON, 0.72), 2.0, true)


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
        var sprite := Sprite2D.new()
        sprite.name = "EndingGateSprite"
        sprite.z_index = GATE_SPRITE_Z
        level._apply_original_prop(sprite, "gate_closed" if ending == "ending_a" else "gate_open", 150.0)
        sprite.modulate = Color(tint.r * 0.52 + 0.22, tint.g * 0.52 + 0.22, tint.b * 0.52 + 0.22, 0.68)
        area.add_child(sprite)

        var glow := Line2D.new()
        glow.name = "EndingGateGlow"
        glow.width = 2.8
        glow.antialiased = true
        glow.closed = ending != "ending_b"
        glow.default_color = Color(tint.r, tint.g, tint.b, 0.72)
        if ending == "ending_a":
            glow.points = PackedVector2Array([
                Vector2(-48, 56), Vector2(-48, -16), Vector2(-42, -44), Vector2(-26, -68),
                Vector2(0, -86), Vector2(26, -68), Vector2(42, -44), Vector2(48, -16),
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
                Vector2(0, -92), Vector2(24, -64), Vector2(62, -34), Vector2(48, -10),
                Vector2(50, 56), Vector2(0, 44), Vector2(-50, 56), Vector2(-48, -10),
                Vector2(-62, -34), Vector2(-24, -64)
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
        crest.antialiased = true
        crest.default_color = Color(minf(1.0, tint.r + 0.14), minf(1.0, tint.g + 0.14), minf(1.0, tint.b + 0.14), 0.86)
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
