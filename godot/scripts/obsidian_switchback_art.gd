extends Node2D
## Wind-scoured basalt faces, distant west buttress, and localized warm
## brazier pools in upper_switchback / watch_tower / mirror_approach casting
## directional ember light onto the next landing step without brightening rooms.
const REGION := "demo_ch05_obsidian_pilgrim_road"
const DECORATIVE_MOTION := preload("res://scripts/decorative_motion.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const STONE_RECORDS := [&"terrain_lower_scree_0_1", &"terrain_lower_scree_0_2"]
const DARK_JOINT := Color(0.105, 0.095, 0.15, 0.78)
const LIT_FACET := Color(0.35, 0.32, 0.40, 0.64)
const BASALT_RIM := Color(0.54, 0.49, 0.59, 0.62)
const SLATE := Color(0.20, 0.18, 0.25, 0.73)
const SLATE_SHADOW := Color(0.12, 0.105, 0.17, 0.84)
const BRAZIER_IRON := Color(0.14, 0.12, 0.17, 0.92)
const BRAZIER_RIM := Color(0.52, 0.36, 0.29, 0.82)
const COAL_DARK := Color(0.26, 0.10, 0.10, 0.94)
const EMBER_DEEP := Color(0.78, 0.28, 0.14, 0.90)
const EMBER_CORE := Color(0.95, 0.59, 0.26, 0.88)
const EMBER_HOT := Color(1.00, 0.83, 0.50, 0.86)
const EMBER_POOL := Color(0.90, 0.48, 0.20, 0.24)
const NEXT_LEDGE_CATCH := Color(0.95, 0.64, 0.32, 0.64)
## Pairs each grounded brazier post with the authored next landing segment it illuminates.
const BRAZIERS := [
    # upper_switchback: ascending steps toward watch_tower
    {"room": "upper_switchback", "base": Vector2(1232, 1798), "target_a": Vector2(1404, 1682), "target_b": Vector2(1540, 1682)},
    {"room": "upper_switchback", "base": Vector2(1896, 1596), "target_a": Vector2(2094, 1482), "target_b": Vector2(2236, 1482)},
    {"room": "upper_switchback", "base": Vector2(2514, 1398), "target_a": Vector2(2704, 1284), "target_b": Vector2(2856, 1284)},
    # watch_tower: zig-zag vertical steps leading up to lantern sister & mirror_approach
    {"room": "watch_tower", "base": Vector2(3178, 1224), "target_a": Vector2(3216, 1122), "target_b": Vector2(3396, 1122)},
    {"room": "watch_tower", "base": Vector2(3196, 1014), "target_a": Vector2(3278, 906), "target_b": Vector2(3430, 906)},
    {"room": "watch_tower", "base": Vector2(3224, 796), "target_a": Vector2(3294, 690), "target_b": Vector2(3460, 690)},
    # mirror_approach: warm ceremonial lead-in across mirror_rest_b toward boss_threshold
    {"room": "mirror_approach", "base": Vector2(3892, 662), "target_a": Vector2(4024, 618), "target_b": Vector2(4170, 618)},
    {"room": "mirror_approach", "base": Vector2(4256, 618), "target_a": Vector2(4384, 656), "target_b": Vector2(4540, 656)}
]
var faces: Array[Dictionary] = []
var far_buttress := false


## Background wrought-iron braziers and directional ember pools (zero room tint).
class SwitchbackBrazierBack extends Node2D:
    const FRAME_SECONDS := 1.0 / 30.0
    var items: Array[Dictionary] = []
    var _leans := PackedFloat32Array()
    var _vels := PackedFloat32Array()
    var _active := false
    var _accum := 0.0
    var _last_motion_enabled := true

    func _ready() -> void:
        _last_motion_enabled = DECORATIVE_MOTION.enabled

    func apply_wind_impulse(origin: Vector2, dir_x: float, radius: float, strength: float) -> void:
        if not DECORATIVE_MOTION.enabled or items.is_empty():
            return
        if _leans.size() != items.size():
            _leans.resize(items.size())
            _vels.resize(items.size())
        var reach := radius + 68.0
        var reach_sq := reach * reach
        for i in items.size():
            var bowl: Vector2 = items[i].base + Vector2(0, -34.0)
            var dsq := bowl.distance_squared_to(origin)
            if dsq > reach_sq:
                continue
            var falloff := 1.0 - sqrt(dsq) / reach
            _vels[i] = clampf(_vels[i] + dir_x * strength * 24.0 * falloff, -42.0, 42.0)
            _active = true

    func max_flame_lean() -> float:
        var best := 0.0
        for i in _leans.size():
            best = maxf(best, absf(_leans[i]))
        return best

    func _process(delta: float) -> void:
        var motion_on := DECORATIVE_MOTION.enabled
        if not motion_on:
            var needs_settle := _active or _last_motion_enabled
            _last_motion_enabled = false
            if needs_settle:
                for i in _leans.size():
                    _leans[i] = 0.0
                    _vels[i] = 0.0
                _active = false
                _accum = 0.0
                queue_redraw()
            return
        _last_motion_enabled = true
        if not _active or not is_finite(delta) or delta <= 0.0:
            return
        if not is_inside_tree() or not is_visible_in_tree():
            return
        var host := LEVEL_HOST.of(self)
        if is_instance_valid(host):
            if (&"world_loading" in host and host.get("world_loading") == true) or (&"chapter_transitioning" in host and host.get("chapter_transitioning") == true):
                return
            if &"active_overlay" in host:
                var ov: Variant = host.get("active_overlay")
                if ov is String and not ov.is_empty():
                    return
            if &"player" in host:
                var p: Variant = host.get("player")
                if is_instance_valid(p) and &"hp" in p and float(p.get("hp")) <= 0.0:
                    return
                if is_instance_valid(p) and &"ui_input_locked" in p and bool(p.get("ui_input_locked")):
                    return
        _accum += minf(delta, 0.1)
        if _accum + 0.00001 < FRAME_SECONDS:
            return
        var dt := minf(_accum, 0.1)
        _accum = 0.0
        var any_moving := false
        for i in _leans.size():
            var l := _leans[i]
            var v := _vels[i]
            var acc := -42.0 * l - 6.2 * v
            v += acc * dt
            l = clampf(l + v * dt, -6.0, 6.0)
            if absf(l) < 0.01 and absf(v) < 0.01:
                l = 0.0
                v = 0.0
            else:
                any_moving = true
            _leans[i] = l
            _vels[i] = v
        _active = any_moving
        queue_redraw()

    func _draw() -> void:
        for i in items.size():
            var item: Dictionary = items[i]
            var base: Vector2 = item.base
            var target_mid: Vector2 = (item.target_a + item.target_b) * 0.5
            var bowl := base + Vector2(0, -34.0)
            var reach := (target_mid - bowl).normalized()
            var lean := _leans[i] if i < _leans.size() and DECORATIVE_MOTION.enabled else 0.0
            # Localized warm ember wash cast forward toward the next landing (keeps rooms dark).
            _ember_fan(bowl + reach * 34.0, Vector2(138.0, 92.0), EMBER_POOL)
            _ember_fan(target_mid + Vector2(0, -16.0), Vector2(124.0, 64.0), Color(EMBER_POOL, 0.18))
            # Forged iron tripod legs with splayed claw feet & mid-shaft collar ring.
            draw_polyline(PackedVector2Array([base + Vector2(-13.0, 2.0), base + Vector2(-9.5, -1.0), bowl + Vector2(-6.0, 6.0)]), BRAZIER_IRON, 3.2)
            draw_polyline(PackedVector2Array([base + Vector2(13.0, 2.0), base + Vector2(9.5, -1.0), bowl + Vector2(6.0, 6.0)]), BRAZIER_IRON, 3.2)
            draw_line(base + Vector2(0.0, 2.0), bowl + Vector2(0.0, 7.0), BRAZIER_IRON, 3.8)
            var collar_y := lerpf(base.y, bowl.y, 0.48)
            draw_line(Vector2(base.x - 9.0, collar_y), Vector2(base.x + 9.0, collar_y), BRAZIER_IRON, 4.0)
            draw_line(Vector2(base.x - 8.0, collar_y - 1.2), Vector2(base.x + 8.0, collar_y - 1.2), Color(BRAZIER_RIM, 0.62), 1.4)
            draw_circle(Vector2(base.x, collar_y), 1.6, BRAZIER_RIM)
            # Flared wrought-iron fire-basket cup with ember coal bed and vertical iron sconce cage ribs.
            var cup := PackedVector2Array([
                bowl + Vector2(-15.0, -3.0), bowl + Vector2(15.0, -3.0),
                bowl + Vector2(10.0, 8.0), bowl + Vector2(-10.0, 8.0)
            ])
            draw_colored_polygon(cup, BRAZIER_IRON)
            # Glowing heaped coal bed visible between the iron cage bars.
            draw_colored_polygon(PackedVector2Array([
                bowl + Vector2(-11.0, -3.0), bowl + Vector2(-6.0, -7.2),
                bowl + Vector2(0.0, -8.5), bowl + Vector2(7.0, -7.0),
                bowl + Vector2(11.0, -3.0), bowl + Vector2(8.0, 1.5),
                bowl + Vector2(-8.0, 1.5)
            ]), COAL_DARK)
            draw_colored_polygon(PackedVector2Array([
                bowl + Vector2(-8.5, -3.2), bowl + Vector2(-3.0, -6.4),
                bowl + Vector2(3.5, -6.2), bowl + Vector2(8.5, -3.2),
                bowl + Vector2(5.5, 0.5), bowl + Vector2(-5.5, 0.5)
            ]), EMBER_DEEP)
            # Forged vertical iron sconce cage bars & rim band cradling the glowing coal bed.
            var cage_bars := PackedVector2Array([
                bowl + Vector2(-12.5, -10.5), bowl + Vector2(-9.5, 6.5),
                bowl + Vector2(-4.5, -11.5), bowl + Vector2(-3.5, 7.0),
                bowl + Vector2(4.5, -11.5), bowl + Vector2(3.5, 7.0),
                bowl + Vector2(12.5, -10.5), bowl + Vector2(9.5, 6.5),
                bowl + Vector2(-14.5, -10.0), bowl + Vector2(14.5, -10.0)
            ])
            draw_multiline(cage_bars, BRAZIER_IRON, 2.0)
            draw_line(bowl + Vector2(-15.0, -3.0), bowl + Vector2(15.0, -3.0), BRAZIER_RIM, 2.2)
            # Layered wind-reactive ember tongues and incandescent heart.
            draw_colored_polygon(PackedVector2Array([
                bowl + Vector2(-9.0, -3.5), bowl + Vector2(-3.5 + lean * 0.72, -13.0 - absf(lean) * 0.25),
                bowl + Vector2(1.5 + lean * 0.45, -8.0), bowl + Vector2(6.0 + lean, -14.0 - absf(lean) * 0.30),
                bowl + Vector2(9.0, -3.5)
            ]), EMBER_CORE)
            draw_circle(bowl + Vector2(lean * 0.35, -6.5), 3.8, EMBER_HOT)
            draw_circle(bowl + Vector2(lean * 0.85, -17.0), 1.4, Color(EMBER_HOT, 0.72))

    func _ember_fan(center: Vector2, extent: Vector2, shade: Color) -> void:
        var rim := PackedVector2Array([
            center + Vector2(-extent.x, 0.0),
            center + Vector2(-extent.x * 0.66, -extent.y * 0.72),
            center + Vector2(0.0, -extent.y),
            center + Vector2(extent.x * 0.66, -extent.y * 0.72),
            center + Vector2(extent.x, 0.0),
            center + Vector2(extent.x * 0.58, extent.y * 0.56),
            center + Vector2(-extent.x * 0.58, extent.y * 0.56)
        ])
        var clear := Color(shade, 0.0)
        for i in rim.size():
            draw_polygon(PackedVector2Array([center, rim[i], rim[(i + 1) % rim.size()]]),
                PackedColorArray([shade, clear, clear]))


## Crisp warm rim-catch highlight drawn along the walkable edge of the next landing.
class SwitchbackBrazierRimLight extends Node2D:
    var items: Array[Dictionary] = []

    func _draw() -> void:
        for item in items:
            var a: Vector2 = item.target_a
            var b: Vector2 = item.target_b
            var mid := a.lerp(b, 0.5)
            # Graduated warm ember catch bevel strongest at the arrival lip arris.
            var p0 := a + Vector2(0.0, 1.5)
            var p1 := a.lerp(b, 0.28) + Vector2(0.0, 1.5)
            var p2 := mid + Vector2(0.0, 1.5)
            var p3 := b + Vector2(0.0, 1.5)
            draw_line(p0, p1, NEXT_LEDGE_CATCH, 2.8)
            draw_line(p0 + Vector2(0.0, -0.5), a.lerp(b, 0.14) + Vector2(0.0, 1.0), Color(EMBER_HOT, 0.58), 1.6)
            draw_line(p1, p2, Color(NEXT_LEDGE_CATCH, 0.46), 2.2)
            draw_line(p2, p3, Color(NEXT_LEDGE_CATCH, 0.18), 1.6)
            draw_line(p0 + Vector2(0.0, 3.0), p1 + Vector2(0.0, 3.0), Color(EMBER_POOL, 0.36), 4.0)
            draw_line(p0, p0 + Vector2(0.0, 5.5), Color(NEXT_LEDGE_CATCH, 0.52), 1.8)


static func attach(terrain: Node2D, backdrop: Node2D, chapter: Dictionary) -> void:
    if String(chapter.get("id", "")) != REGION:
        return
    var cut_stone := new()
    cut_stone.name = "SwitchbackBasaltFaces"
    cut_stone.z_index = -4
    cut_stone.set_process(false)
    for form in chapter.get("terrain", []):
        if StringName(form.get("id", "")) not in STONE_RECORDS: continue
        var points := PackedVector2Array()
        for point in form.get("surface", []):
            points.append(Vector2(point[0], point[1]))
        var depth := float(form.get("depth", 0))
        if points.size() >= 2 and depth >= 12.0:
            cut_stone.faces.append({"surface": points, "depth": depth})
    terrain.add_child(cut_stone)
    var west := new()
    west.name = "SwitchbackDistantButtress"
    west.z_index = -83
    west.far_buttress = true
    west.set_process(false)
    backdrop.add_child(west)
    var present_rooms: Dictionary = {}
    for room in chapter.get("map_rooms", []):
        present_rooms[String(room.get("id", ""))] = true
    var active_braziers: Array[Dictionary] = []
    for entry in BRAZIERS:
        if present_rooms.has(String(entry.room)):
            active_braziers.append(entry)
    if not active_braziers.is_empty():
        var back_glow := SwitchbackBrazierBack.new()
        back_glow.name = "SwitchbackBrazierBack"
        back_glow.items = active_braziers
        back_glow.z_index = -82
        backdrop.add_child(back_glow)
        var rim_light := SwitchbackBrazierRimLight.new()
        rim_light.name = "SwitchbackBrazierRimLight"
        rim_light.items = active_braziers
        rim_light.z_index = -2
        rim_light.set_process(false)
        terrain.add_child(rim_light)


func _draw() -> void:
    if far_buttress:
        _draw_buttress()
        return
    # Columnar wind-scoured hexagonal basalt fracture facets strictly honoring face.depth.
    var cleavage_lines := PackedVector2Array()
    var facet_rims := PackedVector2Array()
    for face in faces:
        var surface: PackedVector2Array = face.surface
        var max_depth := maxf(6.0, float(face.depth) - 10.0)
        for i in range(1, surface.size()):
            var a := surface[i - 1]
            var b := surface[i]
            if a.x >= 2240.0 or b.x <= 1450.0: continue
            if b.x > 2240.0:
                b = a.lerp(b, inverse_lerp(a.x, b.x, 2240.0))
            var amount := maxi(2, floori((b.x - a.x) / 36.0))
            for column in amount:
                var t0 := (column + 0.12) / amount
                var t1 := (column + 0.88) / amount
                var p_l := a.lerp(b, t0) + Vector2(0.0, 7.5)
                var p_r := a.lerp(b, t1) + Vector2(0.0, 8.5)
                var crown := p_l.lerp(p_r, 0.36) + Vector2(0.0, -2.5)
                var depth := minf(21.0 + posmod(i * 11 + column * 17, 23), max_depth)
                var ridge_mid := p_l.lerp(p_r, 0.44) + Vector2(0.0, depth * 0.62)
                var b_l := p_l + Vector2(2.0, depth * 0.82)
                var b_mid := p_l.lerp(p_r, 0.56) + Vector2(0.0, depth)
                var b_r := p_r + Vector2(-2.0, depth * 0.78)
                # Hexagonal basalt prism body split into wind-scoured lit face & deep shadow facet.
                draw_colored_polygon(PackedVector2Array([p_l, crown, p_r, b_r, b_mid, b_l]), SLATE)
                draw_colored_polygon(PackedVector2Array([crown, p_r, b_r, b_mid, ridge_mid]), SLATE_SHADOW)
                draw_polyline(PackedVector2Array([p_l, crown, p_r, b_r, b_mid, b_l]), DARK_JOINT, 2.0)
                facet_rims.append(p_l + Vector2(1.0, 1.0))
                facet_rims.append(crown + Vector2(0.0, 0.8))
                facet_rims.append(crown + Vector2(0.0, 0.8))
                facet_rims.append(ridge_mid)
                if depth >= 14.0:
                    cleavage_lines.append(p_l.lerp(b_l, 0.54))
                    cleavage_lines.append(p_r.lerp(b_r, 0.48))
    if not facet_rims.is_empty():
        draw_multiline(facet_rims, BASALT_RIM, 1.5)
    if not cleavage_lines.is_empty():
        draw_multiline(cleavage_lines, LIT_FACET, 1.2)


static func attach_tread(parent: Node2D, region: String, dimensions: Vector2) -> void:
    if region != REGION or parent.name != &"lower_switchback_rest":
        return
    var ties := Node2D.new()
    ties.name = "SwitchbackTreadTies"
    ties.z_index = -1
    ties.set_process(false)
    for x in [-dimensions.x * 0.5 + 16, dimensions.x * 0.5 - 16]:
        var p := Vector2(x, -dimensions.y * 0.5 + 7)
        var tie := Line2D.new()
        tie.points = PackedVector2Array([p + Vector2(-2.0, -1.0), p, p + Vector2(7.0, 13.0), p + Vector2(10.0, 13.0)])
        tie.default_color = Color(0.52, 0.37, 0.33, 0.82)
        tie.width = 3.0
        ties.add_child(tie)
    parent.add_child(ties)


func _draw_buttress() -> void:
    # Distant weathered obsidian spire & crenellated battlements behind the west turn (zero walls).
    var core := Vector2(1528, 2208)
    var rim := PackedVector2Array([Vector2(1440, 2030), Vector2(1720, 2150),
        Vector2(1715, 2330), Vector2(1370, 2300)])
    var glow := Color(0.67, 0.48, 0.42, 0.20)
    for i in rim.size():
        draw_polygon(PackedVector2Array([core, rim[i], rim[(i + 1) % rim.size()]]),
            PackedColorArray([glow, Color(glow, 0), Color(glow, 0)]))
    # Stepped spire silhouette with crenellated parapet merlons & flying buttress flank.
    var shape := PackedVector2Array([
        Vector2(1456, 2320), Vector2(1466, 2168), Vector2(1476, 2168),
        Vector2(1476, 2142), Vector2(1490, 2142), Vector2(1490, 2152),
        Vector2(1500, 2152), Vector2(1506, 2088), Vector2(1522, 2046),
        Vector2(1538, 2088), Vector2(1546, 2138), Vector2(1558, 2138),
        Vector2(1558, 2150), Vector2(1570, 2150), Vector2(1570, 2138),
        Vector2(1584, 2138), Vector2(1594, 2178), Vector2(1612, 2292)
    ])
    draw_colored_polygon(shape, Color(0.16, 0.145, 0.21, 0.72))
    draw_polyline(PackedVector2Array([
        shape[3], shape[4], shape[5], shape[6], shape[7], shape[8], shape[9],
        shape[10], shape[11], shape[12], shape[13], shape[14], shape[15], shape[16]
    ]), Color(0.49, 0.42, 0.47, 0.48), 2.4)
    # Recessed gothic arrow-slit lancets, flying buttress spur, and masonry stringcourses.
    draw_polyline(PackedVector2Array([
        Vector2(1466, 2224), Vector2(1494, 2184), Vector2(1506, 2176)
    ]), Color(0.36, 0.31, 0.38, 0.46), 3.0)
    draw_polyline(PackedVector2Array([
        Vector2(1594, 2216), Vector2(1564, 2182), Vector2(1550, 2174)
    ]), Color(0.36, 0.31, 0.38, 0.46), 3.0)
    draw_multiline(PackedVector2Array([
        Vector2(1522, 2096), Vector2(1522, 2124),
        Vector2(1508, 2178), Vector2(1508, 2206),
        Vector2(1538, 2178), Vector2(1538, 2206)
    ]), Color(0.76, 0.52, 0.38, 0.42), 2.4)
    draw_multiline(PackedVector2Array([
        Vector2(1476, 2170), Vector2(1584, 2170),
        Vector2(1468, 2232), Vector2(1598, 2232)
    ]), Color(0.42, 0.36, 0.44, 0.34), 1.6)
