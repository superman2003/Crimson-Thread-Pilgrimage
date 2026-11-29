extends Node2D
## Wind-scoured basalt faces only, and a distant buttress at the west ascent.
const REGION := "demo_ch05_obsidian_pilgrim_road"
const STONE_RECORDS := [&"terrain_lower_scree_0_1", &"terrain_lower_scree_0_2"]
const DARK_JOINT := Color(0.105, 0.095, 0.15, 0.78)
const LIT_FACET := Color(0.35, 0.32, 0.40, 0.64)
const SLATE := Color(0.20, 0.18, 0.25, 0.73)
var faces: Array[PackedVector2Array] = []
var resting_ledge := Rect2()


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
        if points.size() >= 2: cut_stone.faces.append(points)
    for platform in chapter.get("platforms", []):
        if platform.get("id") != "lower_switchback_rest": continue
        var rect: Array = platform.get("rect", [])
        if rect.size() == 4:
            cut_stone.resting_ledge = Rect2(rect[0], rect[1], rect[2], rect[3])
    terrain.add_child(cut_stone)
    var west := new()
    west.name = "SwitchbackDistantButtress"
    west.z_index = -83
    backdrop.add_child(west)


func _draw() -> void:
    if faces.is_empty():
        _draw_buttress()
        return
    for surface in faces:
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
                var depth := 21.0 + posmod(i * 11 + column * 17, 23)
                var bottom := top.lerp(edge, 0.75) + Vector2(0, depth)
                draw_colored_polygon(PackedVector2Array([top, edge, bottom]), SLATE)
                draw_polyline(PackedVector2Array([top, edge, bottom]), DARK_JOINT, 2.4, true)
                draw_line(top + Vector2(1, 2), top + Vector2(6, depth * 0.70), LIT_FACET, 1.5, true)
    # Retain the small existing red, cloth-covered tread. Dull diagonal ties
    # attach to its real underside without extending the usable surface.
    if resting_ledge.has_area():
        for x in [resting_ledge.position.x + 16, resting_ledge.end.x - 16]:
            var p := Vector2(x, resting_ledge.position.y + 7)
            draw_line(p, p + Vector2(7, 13), Color(0.48, 0.35, 0.32, 0.77), 3.0, true)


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
