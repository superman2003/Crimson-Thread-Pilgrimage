extends Node2D
## Decorative root beds under the authored floor, and an east-side canopy break.
const REGION := "demo_ch04_broken_string_greenhouse"
const TERRAIN := "terrain_garden_floor_0_0"
const BEDS := [Vector2(1400, 1880), Vector2(2460, 2920), Vector2(3530, 4020)]
const HUMUS := Color(0.14, 0.17, 0.13, 0.91)
const BARK := Color(0.37, 0.33, 0.20, 0.79)
const FIBER := Color(0.49, 0.47, 0.28, 0.53)
var surface := PackedVector2Array()


static func attach(terrain: Node2D, backdrop: Node2D, chapter: Dictionary) -> void:
    if String(chapter.get("id", "")) != REGION:
        return
    for form in chapter.get("terrain", []):
        if form.get("id") != TERRAIN:
            continue
        var points := PackedVector2Array()
        for p in form.get("surface", []):
            points.append(Vector2(p[0], p[1]))
        if points.size() < 2:
            return
        var roots := new()
        roots.name = "SouthRootBeds"
        roots.surface = points
        roots.z_index = -4
        terrain.add_child(roots)
        var opening := new()
        opening.name = "SouthRootCanopyBreak"
        opening.z_index = -83
        backdrop.add_child(opening)
        return


func _draw() -> void:
    if surface.is_empty():
        _draw_opening()
        return
    for bed in BEDS:
        _draw_bed(bed.x, bed.y)


func _y_at(x: float) -> float:
    for i in range(1, surface.size()):
        var a := surface[i - 1]
        var b := surface[i]
        if x <= b.x and b.x > a.x:
            return lerpf(a.y, b.y, clampf(inverse_lerp(a.x, b.x, x), 0.0, 1.0))
    return surface[-1].y


func _draw_bed(start: float, finish: float) -> void:
    var upper := PackedVector2Array()
    var lower := PackedVector2Array()
    for i in range(25):
        var t := i / 24.0
        var x := lerpf(start, finish, t)
        var y := _y_at(x) + 7.0
        upper.append(Vector2(x, y))
        lower.append(Vector2(x, y + 1.0 + 24.0 * sin(t * PI)))
    for i in range(1, upper.size()):
        var opacity := 0.9 * sin((i - 0.5) / 24.0 * PI)
        draw_colored_polygon(PackedVector2Array([upper[i-1], upper[i],
            lower[i], lower[i-1]]), Color(HUMUS, opacity))
    for j in range(4):
        var x := lerpf(start, finish, 0.18 + j * 0.19)
        var direction := -1.0 if j % 2 == 0 else 1.0
        var path := PackedVector2Array()
        for i in range(7):
            var t := i / 6.0
            var u := x + direction * (30.0 * t + 11.0 * t * t)
            path.append(Vector2(u, _y_at(u) + 9.0 + 38.0 * t))
        for i in range(1, path.size()):
            draw_line(path[i-1], path[i], BARK, maxf(1.8, 6.5 - i), true)
        var tip := path[3] + Vector2(direction * 15.0, 1.0)
        draw_line(path[2], tip, FIBER, 2.1, true)


func _draw_opening() -> void:
    # A soft parchment-green break in the canopy marks the east approach.
    # All geometry lives behind contact surfaces and actors; no lamp/pickup icon.
    var core := Vector2(4235, 2230)
    var rim := PackedVector2Array([Vector2(3995, 1995), Vector2(4170, 1950),
        Vector2(4445, 2020), Vector2(4575, 2370), Vector2(4370, 2470),
        Vector2(4080, 2390)])
    var shade := Color(0.65, 0.66, 0.37, 0.24)
    for i in rim.size():
        draw_polygon(PackedVector2Array([core, rim[i], rim[(i + 1) % rim.size()]]),
            PackedColorArray([shade, Color(shade, 0), Color(shade, 0)]))
    var stem := PackedVector2Array([Vector2(4090, 1980), Vector2(4112, 2086),
        Vector2(4148, 2160), Vector2(4130, 2216)])
    draw_polyline(stem, Color(0.14, 0.22, 0.17, 0.75), 6, true)
    draw_colored_polygon(PackedVector2Array([Vector2(4143, 2179), Vector2(4107, 2148),
        Vector2(4087, 2155), Vector2(4116, 2181)]), Color(0.29, 0.38, 0.24, 0.56))
    draw_colored_polygon(PackedVector2Array([Vector2(4140, 2168), Vector2(4178, 2137),
        Vector2(4193, 2147), Vector2(4173, 2171)]), Color(0.39, 0.45, 0.28, 0.56))
