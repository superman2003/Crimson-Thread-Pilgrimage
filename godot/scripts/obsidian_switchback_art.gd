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
const SLATE := Color(0.20, 0.18, 0.25, 0.73)
const BRAZIER_IRON := Color(0.14, 0.12, 0.17, 0.90)
const BRAZIER_RIM := Color(0.48, 0.34, 0.28, 0.78)
const EMBER_CORE := Color(0.95, 0.59, 0.26, 0.88)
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
        if not _active or not is_finite(delta) or delta <= 0.0:
            return
        if not DECORATIVE_MOTION.enabled:
            for i in _leans.size():
                _leans[i] = 0.0
                _vels[i] = 0.0
            _active = false
            queue_redraw()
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
            # Directional warm ember wash cast forward toward the next landing.
            _ember_fan(bowl + reach * 34.0, Vector2(138.0, 92.0), EMBER_POOL)
            _ember_fan(target_mid + Vector2(0, -16.0), Vector2(124.0, 64.0), Color(EMBER_POOL, 0.18))
            # Grounded wrought-iron tripod & flared ember bowl.
            draw_line(base + Vector2(-9.0, 2.0), bowl + Vector2(-5.0, 4.0), BRAZIER_IRON, 3.4, true)
            draw_line(base + Vector2(9.0, 2.0), bowl + Vector2(5.0, 4.0), BRAZIER_IRON, 3.4, true)
            draw_line(base + Vector2(0.0, 2.0), bowl + Vector2(0.0, 5.0), BRAZIER_IRON, 3.8, true)
            var cup := PackedVector2Array([
                bowl + Vector2(-14.0, -3.0), bowl + Vector2(14.0, -3.0),
                bowl + Vector2(9.0, 7.0), bowl + Vector2(-9.0, 7.0)
            ])
            draw_colored_polygon(cup, BRAZIER_IRON)
            draw_line(bowl + Vector2(-14.0, -3.0), bowl + Vector2(14.0, -3.0), BRAZIER_RIM, 2.2, true)
            draw_colored_polygon(PackedVector2Array([
                bowl + Vector2(-9.0, -3.0), bowl + Vector2(-3.0 + lean * 0.7, -11.0 - absf(lean) * 0.2),
                bowl + Vector2(2.0 + lean * 0.45, -7.0), bowl + Vector2(6.0 + lean, -12.0 - absf(lean) * 0.25), bowl + Vector2(9.0, -3.0)
            ]), EMBER_CORE)
            draw_circle(bowl + Vector2(lean * 0.35, -6.0), 4.0, Color(1.0, 0.80, 0.48, 0.82), true, -1.0, true)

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
            # Softened ends with brightest ember catch near the arrival lip.
            var p0 := a + Vector2(0.0, 1.5)
            var p1 := a.lerp(b, 0.28) + Vector2(0.0, 1.5)
            var p2 := mid + Vector2(0.0, 1.5)
            var p3 := b + Vector2(0.0, 1.5)
            draw_line(p0, p1, NEXT_LEDGE_CATCH, 2.8, true)
            draw_line(p1, p2, Color(NEXT_LEDGE_CATCH, 0.46), 2.2, true)
            draw_line(p2, p3, Color(NEXT_LEDGE_CATCH, 0.18), 1.6, true)
            draw_line(p0 + Vector2(0.0, 3.0), p1 + Vector2(0.0, 3.0), Color(EMBER_POOL, 0.36), 4.0, true)


static func attach(terrain: Node2D, backdrop: Node2D, chapter: Dictionary) -> void:
    if String(chapter.get("id", "")) != REGION:
        return
    var cut_stone := new()
    cut_stone.name = "SwitchbackBasaltFaces"
    cut_stone.z_index = -4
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
        terrain.add_child(rim_light)


func _draw() -> void:
    if far_buttress:
        _draw_buttress()
        return
    for face in faces:
        var surface: PackedVector2Array = face.surface
        for i in range(1, surface.size()):
            var a := surface[i - 1]
            var b := surface[i]
            if a.x >= 2240.0 or b.x <= 1450.0: continue
            if b.x > 2240.0:
                b = a.lerp(b, inverse_lerp(a.x, b.x, 2240.0))
            var amount := maxi(2, floori((b.x - a.x) / 36.0))
            for column in amount:
                var t0 := (column + 0.20) / amount
                var t1 := (column + 0.80) / amount
                var top := a.lerp(b, t0) + Vector2(0, 9)
                var edge := a.lerp(b, t1) + Vector2(0, 10)
                var depth := minf(21.0 + posmod(i * 11 + column * 17, 23), float(face.depth) - 12.0)
                var bottom := top.lerp(edge, 0.75) + Vector2(0, depth)
                draw_colored_polygon(PackedVector2Array([top, edge, bottom]), SLATE)
                draw_polyline(PackedVector2Array([top, edge, bottom]), DARK_JOINT, 2.4, true)
                draw_line(top.lerp(edge, 0.12) + Vector2(0, 1), top.lerp(edge, 0.72) + Vector2(0, depth * 0.70), LIT_FACET, 1.5, true)
static func attach_tread(parent: Node2D, region: String, dimensions: Vector2) -> void:
    if region != REGION or parent.name != &"lower_switchback_rest":
        return
    var ties := Node2D.new()
    ties.name = "SwitchbackTreadTies"
    ties.z_index = -1
    for x in [-dimensions.x * 0.5 + 16, dimensions.x * 0.5 - 16]:
        var p := Vector2(x, -dimensions.y * 0.5 + 7)
        var tie := Line2D.new()
        tie.points = PackedVector2Array([p, p + Vector2(7, 13)])
        tie.default_color = Color(0.48, 0.35, 0.32, 0.77)
        tie.width = 3.0
        tie.antialiased = true
        ties.add_child(tie)
    parent.add_child(ties)


func _draw_buttress() -> void:
    # A broken ridge behind the real stone gives the west turn a silhouette.
    # Vertices are drawn in the far composition plane and do not create walls.
    var shape := PackedVector2Array([Vector2(1465, 2320), Vector2(1471, 2140),
        Vector2(1494, 2140), Vector2(1504, 2105), Vector2(1542, 2109),
        Vector2(1560, 2146), Vector2(1589, 2158), Vector2(1604, 2286)])
    draw_colored_polygon(shape, Color(0.18, 0.16, 0.23, 0.63))
    draw_polyline(PackedVector2Array([shape[2], shape[3], shape[4], shape[5], shape[6]]),
        Color(0.45, 0.39, 0.44, 0.45), 3, true)
    var rim := PackedVector2Array([Vector2(1440, 2030), Vector2(1720, 2150),
        Vector2(1715, 2330), Vector2(1370, 2300)])
    var core := Vector2(1528, 2208)
    var glow := Color(0.67, 0.48, 0.42, 0.20)
    for i in rim.size():
        draw_polygon(PackedVector2Array([core, rim[i], rim[(i + 1) % rim.size()]]),
            PackedColorArray([glow, Color(glow, 0), Color(glow, 0)]))
