extends Node2D
## Wind-scoured basalt faces only, and a distant buttress at the west ascent.
const REGION := "demo_ch05_obsidian_pilgrim_road"
const STONE_RECORDS := [&"terrain_lower_scree_0_1", &"terrain_lower_scree_0_2"]
const DARK_JOINT := Color(0.105, 0.095, 0.15, 0.78)
const LIT_FACET := Color(0.35, 0.32, 0.40, 0.64)
const SLATE := Color(0.20, 0.18, 0.25, 0.73)
var faces: Array[Dictionary] = []
var far_buttress := false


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
