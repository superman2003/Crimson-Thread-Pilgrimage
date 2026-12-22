extends RefCounted
const LEVEL_HOST := preload("res://scripts/level_host.gd")
## Building a region from its config: geometry jobs, lifts, platforms and gates, practice targets, history props, hidden-route clues and spawning the player.
## Moved out of main_level.gd unchanged in behaviour; it keeps one-line
## methods of the same names, so callers and validations are unaffected.
const CAVE_LIFT_SCRIPT := preload("res://scripts/cave_lift.gd")
const CAVE_VERTICAL_WALL_DRESSING := preload("res://scripts/cave_vertical_wall_dressing.gd")
const HISTORY_PROP := preload("res://scripts/scene_history_prop.gd")
const PLATFORM_STRUCTURAL_SUPPORTS := preload("res://scripts/platform_structural_supports.gd")
const PLAYER_SCENE := preload("res://scenes/Player.tscn")
const SCENE_HISTORY := preload("res://scripts/scene_history.gd")
const WORLD_ROUTES_SCRIPT := preload("res://scripts/world_routes.gd")


## Architectural barrier art for tall vertical ability gates (rect.size.y > rect.size.x * 1.4),
## replacing the 0.093x horizontally-squashed bridge sprite with crisp ability-specific gates.
class GateArchitecturalArt extends Node2D:
    var gate_size := Vector2(42.0, 280.0)
    var ability := ""
    var theme_id := "moss_cavern"

    func _init() -> void:
        z_index = 1
        set_process(false)
        set_physics_process(false)

    func configure(size_value: Vector2, ability_id: String, region_theme: String) -> void:
        gate_size = size_value
        ability = ability_id
        theme_id = region_theme
        queue_redraw()

    func _palette() -> Dictionary:
        match ability:
            "thread_dash":
                return {"frame": Color(0.11, 0.13, 0.16, 0.96), "bar": Color(0.30, 0.35, 0.40, 0.94), "accent": Color(0.92, 0.42, 0.38, 0.90), "glow": Color(0.98, 0.76, 0.44, 0.62)}
            "silk_wall_grip":
                return {"frame": Color(0.09, 0.14, 0.15, 0.96), "bar": Color(0.24, 0.36, 0.38, 0.94), "accent": Color(0.66, 0.80, 0.78, 0.88), "glow": Color(0.76, 0.56, 0.34, 0.72)}
            "echo_hook":
                return {"frame": Color(0.14, 0.12, 0.09, 0.96), "bar": Color(0.38, 0.31, 0.20, 0.94), "accent": Color(0.84, 0.68, 0.36, 0.92), "glow": Color(0.95, 0.82, 0.48, 0.68)}
            "double_thread_jump":
                return {"frame": Color(0.15, 0.14, 0.18, 0.96), "bar": Color(0.42, 0.40, 0.46, 0.94), "accent": Color(0.86, 0.84, 0.92, 0.90), "glow": Color(0.94, 0.52, 0.58, 0.66)}
            "bell_guard":
                return {"frame": Color(0.13, 0.11, 0.09, 0.97), "bar": Color(0.44, 0.33, 0.21, 0.95), "accent": Color(0.86, 0.66, 0.34, 0.92), "glow": Color(0.96, 0.78, 0.42, 0.64)}
            "lantern_phase":
                return {"frame": Color(0.08, 0.09, 0.14, 0.94), "bar": Color(0.20, 0.24, 0.35, 0.90), "accent": Color(0.52, 0.86, 0.92, 0.88), "glow": Color(0.62, 0.95, 0.96, 0.46)}
            _:
                return {"frame": Color(0.12, 0.13, 0.19, 0.96), "bar": Color(0.46, 0.49, 0.58, 0.94), "accent": Color(0.88, 0.84, 0.74, 0.92), "glow": Color(0.86, 0.34, 0.42, 0.72)}

    func _draw() -> void:
        if gate_size.x <= 4.0 or gate_size.y <= 8.0:
            return
        var half := gate_size * 0.5
        var pal := _palette()
        var frame_c: Color = pal.frame
        var bar_c: Color = pal.bar
        var acc_c: Color = pal.accent
        var glow_c: Color = pal.glow

        # 1. Recessed dark gate core + side jamb rails
        draw_rect(Rect2(-half.x, -half.y, gate_size.x, gate_size.y), Color(0.04, 0.05, 0.07, 0.92))
        draw_rect(Rect2(-half.x + 2.0, -half.y + 4.0, gate_size.x - 4.0, gate_size.y - 8.0), frame_c)
        draw_line(Vector2(-half.x + 1.5, -half.y), Vector2(-half.x + 1.5, half.y), bar_c, 3.0, true)
        draw_line(Vector2(half.x - 1.5, -half.y), Vector2(half.x - 1.5, half.y), bar_c, 3.0, true)

        # 2. Top ceiling lintel & bottom threshold socket caps
        var cap_h := clampf(gate_size.y * 0.06, 10.0, 18.0)
        var cap_over := 5.0
        for top_cap: bool in [true, false]:
            var cy := -half.y if top_cap else (half.y - cap_h)
            draw_rect(Rect2(-half.x - cap_over, cy, gate_size.x + cap_over * 2.0, cap_h), frame_c.darkened(0.18))
            draw_rect(Rect2(-half.x - cap_over + 1.5, cy + 1.5, gate_size.x + (cap_over - 1.5) * 2.0, cap_h - 3.0), bar_c)
            var lip_y := (cy + cap_h) if top_cap else cy
            draw_line(Vector2(-half.x - cap_over, lip_y), Vector2(half.x + cap_over, lip_y), acc_c, 2.0, true)

        var y_top := -half.y + cap_h + 2.0
        var y_bot := half.y - cap_h - 2.0
        var inner_w := maxf(10.0, gate_size.x - 8.0)

        # 3. Ability-specific vertical barrier craft
        match ability:
            "thread_dash":
                # Wind-slit portcullis bars + diagonal dash chevrons + crimson thread ties
                for rx: float in [-inner_w * 0.28, inner_w * 0.28]:
                    draw_line(Vector2(rx, y_top), Vector2(rx, y_bot), bar_c.lightened(0.12), 3.2, true)
                var step := 36.0
                var y := y_top + 14.0
                while y < y_bot - 10.0:
                    draw_polyline(PackedVector2Array([
                        Vector2(-inner_w * 0.44, y - 6.0),
                        Vector2(0.0, y + 4.0),
                        Vector2(inner_w * 0.44, y - 6.0),
                    ]), acc_c, 2.2, true)
                    draw_line(Vector2(-inner_w * 0.36, y + 8.0), Vector2(inner_w * 0.36, y + 2.0), glow_c, 1.4, true)
                    y += step
            "silk_wall_grip":
                # Serrated climbing-spur iron gate with alternating wall-claw teeth
                draw_line(Vector2(0.0, y_top), Vector2(0.0, y_bot), bar_c.lightened(0.10), 4.5, true)
                var step := 32.0
                var idx := 0
                var y := y_top + 12.0
                while y < y_bot - 12.0:
                    var side := -1.0 if (idx % 2 == 0) else 1.0
                    var bx := side * (half.x - 2.0)
                    draw_colored_polygon(PackedVector2Array([
                        Vector2(bx, y - 6.0),
                        Vector2(bx - side * (inner_w * 0.56), y),
                        Vector2(bx, y + 6.0),
                    ]), bar_c.lightened(0.16))
                    draw_line(Vector2(-inner_w * 0.45, y), Vector2(inner_w * 0.45, y), frame_c.darkened(0.25), 2.4, true)
                    draw_circle(Vector2(0.0, y), 2.2, acc_c)
                    y += step
                    idx += 1
            "echo_hook":
                # Bronze bell-beam shutter with recessed forged pull-rings & latch chain
                draw_rect(Rect2(-inner_w * 0.24, y_top, inner_w * 0.48, y_bot - y_top), bar_c)
                draw_line(Vector2(0.0, y_top), Vector2(0.0, y_bot), glow_c, 1.8, true)
                var step := 48.0
                var y := y_top + 22.0
                while y < y_bot - 18.0:
                    draw_circle(Vector2(0.0, y), 7.5, frame_c)
                    draw_arc(Vector2(0.0, y), 6.5, 0.0, TAU, 16, acc_c, 2.2, true)
                    draw_line(Vector2(-half.x + 2.0, y - 10.0), Vector2(half.x - 2.0, y - 10.0), bar_c.lightened(0.14), 3.0, true)
                    y += step
            "double_thread_jump":
                # Split twin stone monolith leaves + ascending wing-chevron runes
                draw_rect(Rect2(-inner_w * 0.44, y_top, inner_w * 0.38, y_bot - y_top), bar_c)
                draw_rect(Rect2(inner_w * 0.06, y_top, inner_w * 0.38, y_bot - y_top), bar_c)
                draw_line(Vector2(0.0, y_top), Vector2(0.0, y_bot), glow_c, 2.0, true)
                var step := 44.0
                var y := y_top + 20.0
                while y < y_bot - 16.0:
                    for off: float in [0.0, 8.0]:
                        draw_polyline(PackedVector2Array([
                            Vector2(-inner_w * 0.38, y + off + 5.0),
                            Vector2(0.0, y + off - 4.0),
                            Vector2(inner_w * 0.38, y + off + 5.0),
                        ]), acc_c, 2.0, true)
                    y += step
            "bell_guard":
                # Heavy overlapping bronze shield-plates + embossed bell bosses & rivets
                var step := 42.0
                var y := y_top
                while y < y_bot - 6.0:
                    var h_seg := minf(step - 3.0, y_bot - y)
                    draw_rect(Rect2(-inner_w * 0.45, y, inner_w * 0.90, h_seg), bar_c)
                    draw_line(Vector2(-inner_w * 0.45, y + 1.5), Vector2(inner_w * 0.45, y + 1.5), acc_c, 2.0, true)
                    var mid_y := y + h_seg * 0.5
                    draw_circle(Vector2(0.0, mid_y), 5.2, frame_c)
                    draw_arc(Vector2(0.0, mid_y), 4.5, 0.0, TAU, 14, acc_c, 1.8, true)
                    draw_circle(Vector2(-inner_w * 0.32, mid_y), 1.8, glow_c)
                    draw_circle(Vector2(inner_w * 0.32, mid_y), 1.8, glow_c)
                    y += step
            "lantern_phase":
                # Spectral wrought-iron lantern lattice + ghostly cyan phase veins
                for rx: float in [-inner_w * 0.30, 0.0, inner_w * 0.30]:
                    draw_line(Vector2(rx, y_top), Vector2(rx, y_bot), bar_c.lightened(0.15), 2.4, true)
                var step := 38.0
                var y := y_top + 18.0
                while y < y_bot - 14.0:
                    var diamond := PackedVector2Array([
                        Vector2(0.0, y - 12.0),
                        Vector2(inner_w * 0.40, y),
                        Vector2(0.0, y + 12.0),
                        Vector2(-inner_w * 0.40, y),
                        Vector2(0.0, y - 12.0),
                    ])
                    draw_colored_polygon(PackedVector2Array([diamond[0], diamond[1], diamond[2], diamond[3]]), glow_c)
                    draw_polyline(diamond, acc_c, 1.8, true)
                    y += step
            _:
                # Crown Resonance / royal bone gate: pale bone lancet ribs + taut crimson strings
                for rx: float in [-inner_w * 0.34, inner_w * 0.34]:
                    draw_line(Vector2(rx, y_top), Vector2(rx, y_bot), acc_c, 3.2, true)
                for sx: float in [-inner_w * 0.14, 0.0, inner_w * 0.14]:
                    draw_line(Vector2(sx, y_top), Vector2(sx, y_bot), glow_c, 1.5, true)
                var step := 46.0
                var y := y_top + 20.0
                while y < y_bot - 16.0:
                    draw_polyline(PackedVector2Array([
                        Vector2(-half.x + 2.0, y + 6.0),
                        Vector2(0.0, y - 6.0),
                        Vector2(half.x - 2.0, y + 6.0),
                    ]), acc_c, 2.4, true)
                    draw_circle(Vector2(0.0, y - 6.0), 2.8, glow_c)
                    y += step

        # 4. Crossed seal-clasp framing the AbilityGateSign medallion at eye height
        var sign_y := clampf(maxf(0.0, gate_size.y * 0.5 - 92.0), y_top + 20.0, y_bot - 20.0)
        draw_line(Vector2(-half.x, sign_y - 20.0), Vector2(half.x, sign_y + 20.0), acc_c, 2.4, true)
        draw_line(Vector2(half.x, sign_y - 20.0), Vector2(-half.x, sign_y + 20.0), acc_c, 2.4, true)


## Breakable downstrike floor craft (position = Vector2.ZERO, z_index = 2):
## draws glowing slab-spanning fissures, loosened sagging stone blocks, and
## underside spall teeth; shudders with on_gate_struck and settles to Vector2.ZERO.
class FragileFloorCracks extends Node2D:
    var floor_size := Vector2(140.0, 26.0)
    var crack_stage := 0

    func _init() -> void:
        z_index = 2
        set_process(false)
        set_physics_process(false)

    func _ready() -> void:
        set_notify_local_transform(true)
        _sync_crack_stage()

    func configure(size_value: Vector2) -> void:
        floor_size = size_value
        queue_redraw()

    func _notification(what: int) -> void:
        if what == NOTIFICATION_LOCAL_TRANSFORM_CHANGED:
            _sync_crack_stage()

    func _sync_crack_stage() -> void:
        var parent_node := get_parent()
        if parent_node == null:
            return
        var current := int(parent_node.get_meta("crack_count", 0))
        if current != crack_stage:
            crack_stage = current
            queue_redraw()

    func _draw() -> void:
        if floor_size.x <= 8.0 or floor_size.y <= 4.0:
            return
        var half := floor_size * 0.5
        var struck_boost := clampf(float(crack_stage), 0.0, 3.0)
        var sag := 2.0 + struck_boost * 1.1
        var ink := Color(0.05, 0.04, 0.06, 0.96)
        var stone_loose := Color(0.28, 0.24, 0.22, 0.90)
        var stone_rim := Color(0.68, 0.58, 0.44, 0.88)
        var glow_outer := Color(0.94, 0.42, 0.26, 0.46 + struck_boost * 0.14)
        var glow_core := Color(1.0, 0.78, 0.38, 0.84 + minf(0.16, struck_boost * 0.08))

        # 1. Displaced loose stone blocks & sagging central keystone along top surface
        var span_w := floor_size.x * 0.76
        var block_count := clampi(int(round(span_w / 32.0)), 3, 7)
        var start_x := -span_w * 0.5
        var bw := span_w / float(block_count)
        for i in range(block_count):
            var bx0 := start_x + float(i) * bw + 1.5
            var bx1 := start_x + float(i + 1) * bw - 1.5
            var center_weight := 1.0 - absf((float(i) + 0.5) / float(block_count) - 0.5) * 1.7
            var drop := maxf(0.5, center_weight * sag)
            var tilt := (1.4 if (i % 2 == 0) else -1.4) * (1.0 + struck_boost * 0.35)
            var blk := PackedVector2Array([
                Vector2(bx0, -half.y + drop),
                Vector2(bx1, -half.y + drop + tilt),
                Vector2(bx1 - 2.0, -half.y + minf(floor_size.y * 0.52, 13.0) + drop),
                Vector2(bx0 + 2.0, -half.y + minf(floor_size.y * 0.48, 12.0) + drop),
            ])
            draw_colored_polygon(blk, stone_loose)
            draw_polyline(PackedVector2Array([blk[0], blk[1], blk[2], blk[3], blk[0]]), ink, 1.8, true)
            draw_line(blk[0] + Vector2(1.5, 1.0), blk[1] + Vector2(-1.5, 1.0), stone_rim, 1.6, true)

        # 2. Glowing radial / branched fracture fissures cutting fully through the slab
        var fissure_xs := [-floor_size.x * 0.24, -floor_size.x * 0.03, floor_size.x * 0.21]
        for idx in range(fissure_xs.size()):
            var fx := float(fissure_xs[idx])
            var zig := 5.5 if (idx % 2 == 0) else -5.5
            var path := PackedVector2Array([
                Vector2(fx, -half.y + 0.5),
                Vector2(fx + zig, -half.y + floor_size.y * 0.38),
                Vector2(fx - zig * 0.65, -half.y + floor_size.y * 0.72),
                Vector2(fx + zig * 0.4, half.y),
            ])
            draw_polyline(path, glow_outer, 5.2 + struck_boost * 1.4, true)
            draw_polyline(path, ink, 3.0 + struck_boost * 0.8, true)
            draw_polyline(path, glow_core, 1.5 + struck_boost * 0.5, true)
            # Transverse cross-fracture branch
            var mid_p := path[1]
            var branch_end := mid_p + Vector2((14.0 if idx != 2 else -14.0), floor_size.y * 0.24)
            draw_line(mid_p, branch_end, ink, 2.2, true)
            draw_line(mid_p, branch_end, glow_core, 1.1, true)

        # 3. Underside hanging spall teeth & loose rubble crumbs signaling breakability
        var tooth_count := clampi(int(round(floor_size.x / 26.0)), 4, 9)
        for t_i in range(tooth_count):
            var u := (float(t_i) + 0.5) / float(tooth_count)
            var tx := lerpf(-half.x + 12.0, half.x - 12.0, u)
            var center_bias := sin(u * PI)
            var th := (4.5 + float((t_i * 5) % 4) * 1.8) * (0.65 + 0.55 * center_bias) + struck_boost * 1.2
            var tw := 4.5 + float((t_i * 3) % 3) * 1.4
            var shard := PackedVector2Array([
                Vector2(tx - tw, half.y - 1.5),
                Vector2(tx + tw, half.y - 1.5),
                Vector2(tx + (1.2 if t_i % 2 == 0 else -1.2), half.y + th),
            ])
            draw_colored_polygon(shard, stone_loose.darkened(0.18))
            draw_polyline(shard, ink, 1.6, true)
            if t_i % 2 == 1:
                var crumb := Vector2(tx, half.y + th + 4.5 + struck_boost * 1.5)
                draw_circle(crumb, 1.7, stone_loose)
                draw_circle(crumb + Vector2(0.0, -1.5), 1.1, glow_outer)

static func build_world_from_config(level: Node) -> void:
    for job in level._region_build_jobs():
        level.callv(job.method, job.args)


static func region_build_jobs(level: Node) -> Array:
    var jobs: Array = level._background_jobs()
    if level.world_mode:
        for data in level.config.get("grapple_anchors", []):
            jobs.append({"method": "_world_grapple_anchor", "args": [data]})
    for data in level.config.get("cave_lifts", []):
        jobs.append({"method": "_region_lift", "args": [data]})
    for data in level.config.get("environment_blocks", []):
        if data is Dictionary:
            jobs.append({"method": "_environment_block", "args": [data]})
    for data in level.config.get("platforms", []):
        if not data.has("terrain_id"):
            jobs.append({"method": "_region_platform", "args": [data]})
    level.locked_gate_bodies.clear()
    for data in level.config.get("locked_gates", []):
        jobs.append({"method": "_region_gate", "args": [data]})
    level.collectible_total = 0
    for data in level.config.get("collectibles", []):
        if not level._combat_progression_enabled() or (data is Dictionary and (String(data.get("kind", "")) == "item" or (level.world_mode and String(data.get("kind", "")) == "currency"))):
            jobs.append({"method": "_collectible", "args": [data]})
            level.collectible_total += 1
    for data in level.config.get("interactives", []):
        var method: String = {"lever": "_lever", "boss_gate": "_boss_door", "world_portal": "_world_portal", "chapter_exit": "_chapter_exit", "ending_exit": "_chapter_exit", "challenge_shrine": "_challenge_shrine_from_interactive"}.get(String(data.get("kind", "")), "")
        if not String(method).is_empty():
            jobs.append({"method": method, "args": [data]})
    for data in level.config.get("optional_challenges", []):
        if data is Dictionary:
            jobs.append({"method": "_challenge_shrine", "args": [data]})
            for track in data.get("tracks", []):
                if track is Dictionary:
                    jobs.append({"method": "_hunt_track", "args": [data, track]})
    for data in level.config.get("save_points", []):
        jobs.append({"method": "_save_point", "args": [data]})
    for data in level.config.get("npcs", []):
        jobs.append({"method": "_npc", "args": [data]})
    for data in level.config.get("enemy_spawns", []):
        if data is Dictionary:
            jobs.append({"method": "_enemy", "args": [data]})
    if level.world_mode:
        jobs.append({"method": "_spawn_seal_practice_targets", "args": []})
        jobs.append({"method": "_spawn_tool_practice_targets", "args": []})

        jobs.append({"method": "_spawn_hidden_route_clues", "args": []})
        jobs.append({"method": "_spawn_ending_aftermath", "args": []})
        for entry in SCENE_HISTORY.region_entries(String(level.config.get("id",""))):
            jobs.append({"method":"_spawn_history_prop","args":[entry]})
    jobs.append({"method": "_finish_region_geometry", "args": []})
    return jobs


static func region_lift(level: Node, data: Dictionary) -> void:
    var lift = CAVE_LIFT_SCRIPT.new()
    LEVEL_HOST.region_parent(level).add_child(lift)
    lift.configure(data, level)
    level.cave_lifts.append(lift)


static func region_platform(level: Node, data: Dictionary) -> void:
    if level.world_platforms != null and not level._is_post_boss_blocker(String(data.get("id", ""))):
        var focus = level.entry_spawn_override if level.entry_spawn_override_enabled else level.active_spawn
        level.world_platforms.register(level, data, focus)
    else:
        level._make_region_platform(data)


static func make_region_platform(level: Node, data: Dictionary) -> StaticBody2D:
    var warmed: StaticBody2D = level.world_prefetch.take_platform(String(level.config.id), data) if level.world_mode and level.world_prefetch != null else null
    return level._platform(String(data.get("id", "platform")), level._rect2(data.get("rect", [])),
        level._color(data.get("color", "333333")), String(data.get("material", "moss_stone")), String(data.get("collision_role", "")), warmed)


static func region_gate(level: Node, data: Dictionary) -> void:
    var gate_rect: Rect2 = level._rect2(data.get("rect", []))
    var gate = level._platform(String(data.get("id", "locked_gate")), gate_rect,
        level._color(data.get("color", "875f29")), String(data.get("material", "bronze_bridge")))
    var ability := String(data.get("required_ability", ""))
    var requires_action := String(data.get("requires_action", ""))
    gate.set_meta("required_ability", ability)
    gate.set_meta("required_ability_name", String(data.get("required_ability_name", "")))
    gate.set_meta("requires_action", requires_action)
    if requires_action == "lantern_phase":
        gate.add_to_group("phase_gate")
    if requires_action == "thorn_downstrike":
        gate.add_to_group("fragile_terrain")
        gate.set_meta("gate_size", gate_rect.size)
    if gate_rect.size.y > gate_rect.size.x * 1.4:
        for child in gate.get_children():
            if child is Sprite2D or (child is Line2D and child.name == "WalkableEdge"):
                child.visible = false
        var gate_art := GateArchitecturalArt.new()
        gate_art.name = "GateArchitecturalArt"
        gate_art.position = Vector2.ZERO
        var theme_name := String(level._art_theme_id()) if level.has_method("_art_theme_id") else "moss_cavern"
        gate_art.configure(gate_rect.size, ability, theme_name)
        gate.add_child(gate_art)
    elif requires_action == "thorn_downstrike" or ability == "thorn_downstrike":
        var cracks := FragileFloorCracks.new()
        cracks.name = "FragileFloorCracks"
        cracks.position = Vector2.ZERO
        cracks.configure(gate_rect.size)
        gate.add_child(cracks)
    if not ability.is_empty():
        var sign := Node2D.new()
        sign.set_script(level.ABILITY_GATE_SIGN)
        sign.name = "AbilityGateSign"
        sign.ability = ability
        sign.ability_name = String(data.get("required_ability_name", ""))
        sign.requires_action = String(data.get("requires_action", ""))
        var return_hint: Variant = data.get("return_hint", {})
        if return_hint is Dictionary:
            sign.return_room = String(return_hint.get("room", ""))
            sign.return_side = signi(int(return_hint.get("side", 0)))
        sign.host = level
        # Eye height above the gate's floor end (tall walls) or centred (short ledges).
        var size = level._rect2(data.get("rect", [])).size
        sign.position = Vector2(0, maxf(0.0, size.y * 0.5 - 92.0))
        sign.z_index = 3
        gate.add_child(sign)
    level.locked_gate_bodies[String(data.get("id", "locked_gate"))] = gate


static func finish_region_geometry(level: Node) -> void:
    var region_parent := LEVEL_HOST.region_parent(level)
    if is_instance_valid(region_parent):
        preload("res://scripts/ahe_return.gd").attach(level, region_parent)
        if region_parent.get_node_or_null("PlatformStructuralSupports") == null:
            var supports := PLATFORM_STRUCTURAL_SUPPORTS.new()
            supports.name = "PlatformStructuralSupports"
            supports.configure(level)
            region_parent.add_child(supports)
        if region_parent.get_node_or_null("CaveVerticalWallDressing") == null:
            var wall_dressing := CAVE_VERTICAL_WALL_DRESSING.new()
            wall_dressing.name = "CaveVerticalWallDressing"
            wall_dressing.configure(level)
            region_parent.add_child(wall_dressing)
    level.hazard_total = 0
    level.save_point_total = level.config.get("save_points", []).size()
    level.hidden_save_point_total = 0
    for point in level.config.get("save_points", []):
        if point is Dictionary and bool(point.get("hidden", false)):
            level.hidden_save_point_total += 1
    level.enemy_total = level.config.get("enemy_spawns", []).size()
    if level._combat_progression_enabled() and level._combat_goal_met():
        level._open_all_shortcuts(false)


static func spawn_seal_practice_targets(level: Node) -> void:
    var region_id := String(level.config.get("id", ""))
    for entry in WORLD_ROUTES_SCRIPT.cached_region_list("seal_practice_plan", region_id):
        var target := Area2D.new()
        target.set_script(load("res://scripts/seal_training_target.gd"))
        target.name = String(entry.training_id)
        target.set_meta("practice_skill_id",String(entry.get("skill_id","")))
        target.position = level._vec2(entry.position)
        for platform in level.config.get("platforms", []):
            if String(platform.get("id", "")) == String(entry.room_id) + "_foundation":
                target.position.y = float(platform.rect[1]) - 23.0
                if level.world_platforms != null:
                    level._hold_actor_support(String(platform.id))
        target.configure({"id": String(entry.training_id), "kind": "seal_training", "hp": 30,
            "visual_scale": 0.7, "body_size": [50, 46], "hurtbox_size": [58, 56], "hurtbox_offset": [0, 0],
            "speed": 0, "damage": 0}, "res://assets/ui/seals/ward.svg", false, {"attacks": [], "locomotion": "stationary"})
        LEVEL_HOST.region_parent(level).add_child(target)
        var label := Label.new()
        label.name="PracticeCaption"
        # Short title over its own rack; the tool puppet's caption sits lower,
        # so neighbouring racks never stack their captions.
        label.position = Vector2(-80, -175)
        label.size = Vector2(160, 44)
        label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        label.add_theme_font_override("font", load("res://assets/fonts/GlobalTypeface.otf"))
        label.add_theme_font_size_override("font_size", 13)
        # T03: join the tree before the text is set; a detached label shapes
        # its wrapped caption first with the default font, then again.
        target.add_child(label)
        label.text = String(entry.get("label", "练针架：没有接触伤害，击倒后复位。"))
        label.set_meta("base_text",label.text)


static func spawn_tool_practice_targets(level: Node) -> void:
    var region_id := String(level.config.get("id", ""))
    level.tool_practice_rooms.clear()
    level.tool_encounter_hints.clear()
    for entry in WORLD_ROUTES_SCRIPT.cached_region_list("tool_encounter_plan", region_id):
        level.tool_encounter_hints[String(entry.get("room_id", ""))] = entry
    for entry in WORLD_ROUTES_SCRIPT.cached_region_list("tool_practice_plan", region_id):
        level.tool_practice_rooms[String(entry.get("room_id", ""))] = true
        var target := Area2D.new()
        target.set_script(load("res://scripts/tool_training_target.gd"))
        target.name = String(entry.training_id)
        target.position = level._vec2(entry.position)
        var floor_id := ""
        for platform in level.config.get("platforms", []):
            if String(platform.get("id", "")) == String(entry.room_id) + "_foundation":
                floor_id = String(platform.id)
                target.position.y = float(platform.rect[1]) - 23.0
                if level.world_platforms != null:
                    level._hold_actor_support(floor_id)
        var data := {"id": String(entry.training_id), "kind": "tool_training", "hp": 30,
            "visual_scale": 0.7, "body_size": [50, 46], "hurtbox_size": [58, 56], "hurtbox_offset": [0, 0],
            "damage": 0, "patrol": 40, "combat_resistance": {"trip_immune": false, "lure_immune": false, "snare_mult": 1.0}}
        target.configure(data, "res://assets/ui/seals/ward.svg", false, Dictionary(entry.get("puppet", {})).duplicate(true))
        target.set_meta("tool_practice_id", String(entry.get("tool_id", "")))
        target.set_meta("tool_practice_room", String(entry.room_id))
        var bounds: Array = level._enemy_platform_movement_bounds(floor_id, target.position, data)
        if bounds.size() >= 2:
            target.set_platform_movement_bounds(float(bounds[0]), float(bounds[1]))
        LEVEL_HOST.region_parent(level).add_child(target)
        var label := Label.new()
        label.position = Vector2(-80, -118)
        label.size = Vector2(160, 22)
        label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        label.add_theme_font_override("font", load("res://assets/fonts/GlobalTypeface.otf"))
        label.add_theme_font_size_override("font_size", 13)
        # T03: join the tree before the text is set (see seal practice labels).
        target.add_child(label)
        label.text = String(entry.get("label", "战具练习傀儡：没有伤害，击倒后复位。"))


static func in_tool_practice_room(level: Node) -> bool:
    return level.tool_practice_rooms.has(level.current_room_id)


static func show_tool_encounter_hint(level: Node) -> void:
    if level.build_system == null:
        return
    if level.tool_encounter_hints.has(level.current_room_id):
        var entry: Dictionary = level.tool_encounter_hints[level.current_room_id]
        var tool_id := String(entry.get("tool_id", ""))
        var flag = "tool_hint_%s_%s" % [String(level.config.get("id", "")), level.current_room_id]
        if bool(level.story_flags.get(flag, false)) or not level.build_system.state.unlocked_tools.has(tool_id) or not level.build_system.state.tools.has(tool_id):
            return
        level.story_flags[flag] = true
        level._toast("战具提示 · %s：%s" % [String(level.build_system.catalog.tools[tool_id].get("name", tool_id)), String(entry.get("note", ""))])


static func spawn_history_prop(level: Node, entry: Dictionary) -> void:
    var prop = HISTORY_PROP.new()
    prop.entry=entry.duplicate(true)
    prop.name="History_"+String(entry.id)
    prop.position=level._vec2(entry.position)
    prop.seen=SCENE_HISTORY.discovered(level.story_flags,String(entry.id))
    prop.set_meta("kind","history")
    prop.set_meta("label",String(entry.title))
    prop.set_meta("identity","环境痕迹 · 观察不会代替原始证词")
    prop.set_meta("interaction_label","查看 · "+String(entry.title))
    prop.set_meta("history_data",entry.duplicate(true))
    prop.body_entered.connect(level._on_interactable_entered.bind(prop))
    prop.body_exited.connect(level._on_interactable_exited.bind(prop))
    LEVEL_HOST.region_parent(level).add_child(prop)
    level._add_wayfinding(prop)


static func read_history_prop(level: Node, area: Area2D) -> void:
    if level.active_overlay=="dialogue" and level.ui_shell.dialogue_area==area:
        if bool(area.get_meta("world_line_committed",false)):level._close_overlays()
        return
    area.set_meta("world_line_committed",false)
    area.set_meta("dialogue_state","history")
    area.set_meta("world_displayed_index",0)
    area.set_meta("world_displayed_total",1)
    level._show_dialogue(area,String(area.get_meta("history_data",{}).get("text","")))


static func commit_history_prop(level: Node, area: Area2D) -> void:
    if not area.is_inside_tree() or area.is_queued_for_deletion() or not area.is_visible_in_tree() or not area.accessible_from(level.player) or level.player.global_position.distance_to(area.global_position)>level.INTERACTION_REACH:
        return
    var entry: Dictionary=area.get_meta("history_data",{})
    if SCENE_HISTORY.discovered(level.story_flags,String(entry.id)):
        area.set_meta("world_line_committed",true)
        level.ui_shell.forget_dialogue_reading()
        return
    var flags_before = level.story_flags.duplicate(true)
    var world_before = level.world_state.data.duplicate(true)
    level.story_flags[SCENE_HISTORY.FLAG_PREFIX+String(entry.id)]=true
    if not level._save_world():
        level.story_flags=flags_before
        level.world_state.data=world_before
        level._toast("观察尚未记下；归途记录写入失败，请重试。")
        return
    area.set_meta("world_line_committed",true)
    area.mark_seen()
    level.ui_shell.forget_dialogue_reading()


const BREAKABLE_SECRET_WALL_SCRIPT := preload("res://scripts/breakable_secret_wall.gd")


static func spawn_hidden_route_clues(level: Node) -> void:
    level.hidden_route_clues.clear()
    var region_id := String(level.config.get("id", ""))
    var parent := LEVEL_HOST.region_parent(level)
    for entry in WORLD_ROUTES_SCRIPT.cached_region_list("hidden_route_plan", region_id):
        var entry_id := String(entry.id)
        var clue_pos: Vector2 = level._vec2(entry.clue.position)
        var clue := Node2D.new()
        clue.set_script(level.HIDDEN_ROUTE_CLUE_SCRIPT)
        clue.name = "HiddenClue_" + entry_id
        clue.clue_id = entry_id
        clue.found = bool(level.story_flags.get("hidden_found_" + entry_id, false))
        clue.position = clue_pos
        clue.set_meta("hidden_route", entry)
        parent.add_child(clue)
        level.hidden_route_clues.append(clue)
        var wall := BREAKABLE_SECRET_WALL_SCRIPT.new()
        wall.name = "SecretWall_" + entry_id
        wall.position = clue_pos
        wall.configure(entry, level)
        parent.add_child(wall)
    level._sync_hidden_route_clues_with_visits()


static func sync_hidden_route_clues_with_visits(level: Node) -> void:
    for clue in level.hidden_route_clues:
        if not is_instance_valid(clue) or clue.found:
            continue
        var entry: Dictionary = clue.get_meta("hidden_route")
        if bool(level.visited_rooms.get(String(entry.get("hidden_room_id", "")), false)):
            clue.found = true
            level.story_flags["hidden_found_" + String(entry.id)] = true


static func notice_hidden_route_clues(level: Node) -> void:
    preload("res://scripts/hidden_clue_notes.gd").notice(level)


static func is_hidden_room(level: Node, room_id: String) -> bool:
    if not level.world_mode or room_id.is_empty():
        return false
    return WORLD_ROUTES_SCRIPT.has_hidden_room(String(level.config.get("id", "")), room_id)


static func mark_hidden_route_found(level: Node) -> void:
    for clue in level.hidden_route_clues:
        if not is_instance_valid(clue) or clue.found:
            continue
        var entry: Dictionary = clue.get_meta("hidden_route")
        if String(entry.get("hidden_room_id", "")) != level.current_room_id:
            continue
        clue.found = true
        level.story_flags["hidden_found_" + String(entry.id)] = true


static func get_skill_practice_progress(level: Node, skill_id: String) -> Dictionary:
    var known: bool=level.build_system!=null and skill_id in level.build_system.state.unlocked_skills
    var completed: bool=known and level.story_flags.get("skill_practiced_"+skill_id,false)==true
    var count:=clampi(int(level.skill_practice_hits.get(skill_id,0)),0,level.SKILL_PRACTICE_HITS) if known else 0
    return {"known":known,"completed":completed,"count":level.SKILL_PRACTICE_HITS if completed else count,"required":level.SKILL_PRACTICE_HITS,"pending_save":not completed and count>=level.SKILL_PRACTICE_HITS}


static func on_skill_practice_hit(level: Node, skill_id: String, target: Area2D=null, serial: int=0, contact_kind: String="skill") -> void:
    if not level.world_mode or level.world_loading or level.player==null or level.build_system==null or level.player.hp<=0 or level.player.ui_input_locked:return
    if not is_instance_valid(target) or not LEVEL_HOST.owns(level, target) or not target.is_inside_tree() or not target.get_meta("seal_training_target",false):return
    if String(target.get_meta("practice_skill_id",""))!=skill_id or skill_id not in level.build_system.state.unlocked_skills:return
    if (skill_id=="ward" and contact_kind!="guard") or (skill_id!="ward" and contact_kind!="skill"):return
    if String(level.player.last_skill_cast)!=skill_id or serial<=0 or serial!=level.player.last_skill_cast_serial:return
    var age = Time.get_ticks_msec()-int(level.player.last_skill_cast_msec)
    if age<0 or age>level.SKILL_PRACTICE_WINDOW_MSEC or target.global_position.distance_to(level.player.global_position)>900:return
    if serial<=int(level.skill_practice_serials.get(skill_id,0)):return
    var flag:="skill_practiced_"+skill_id
    if bool(level.story_flags.get(flag,false)):return
    level.skill_practice_serials[skill_id]=serial
    level.skill_practice_hits[skill_id]=mini(level.SKILL_PRACTICE_HITS,int(level.skill_practice_hits.get(skill_id,0))+1)
    if int(level.skill_practice_hits[skill_id])<level.SKILL_PRACTICE_HITS:return
    var flags = level.story_flags.duplicate(true);flags[flag]=true
    var result: Dictionary = level._persist_world_change({"story_flags":flags})
    if not result.ok:level._toast("练习已达标，记录尚未写入；下次有效施放会重试。");return
    level.world_state.data=result.candidate;level.story_flags=flags
    level._toast("已练熟「%s」· 找工匠选方向" % String(level.build_system.catalog.skills[skill_id].get("name",skill_id)))


static func spawn_player(level: Node) -> void:
    if not is_instance_valid(level.player):
        level.player = PLAYER_SCENE.instantiate()
        level.add_child(level.player)
    level.player.global_position = level.active_spawn
    level.player.set_spawn(level.active_spawn)
    if not level.player.hp_changed.is_connected(level._on_hp_changed):
        level.player.hp_changed.connect(level._on_hp_changed)
        level.player.energy_changed.connect(level._on_energy_changed)
        level.player.player_respawned.connect(level._on_player_respawned)
        level.player.ability_action.connect(level._on_ability_action)
    if level.player.has_signal("gate_struck") and not level.player.gate_struck.is_connected(level._on_gate_struck):
        level.player.gate_struck.connect(level._on_gate_struck)
    if level.world_mode:
        level.player.build_system = level.build_system
        level._sync_player_build()
    # 材质化脚步（音频规格 §4.2）：按章节 art theme 指定脚步材质组。
    level.player.set("footstep_material", String(level.FOOTSTEP_MATERIAL_BY_THEME.get(level._art_theme_id(), "moss")))
    level._configure_player_camera()
    level._refresh_ability_gates()
