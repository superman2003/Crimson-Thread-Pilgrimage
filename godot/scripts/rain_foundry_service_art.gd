extends Node2D
## In-world depth and support details for one Foundry route, not collision
## or navigation UI. Upper pump dial, dark flume overhead and wet metal lips.
const REGION := "demo_ch02_rain_foundry_canal"
const SUPPORTS := [&"terrain_pipe_tunnel_0_0", &"terrain_flume_return",
    &"terrain_pump_west_bank_0_0", &"terrain_pump_east_bank_0_0"]
const METAL := Color(0.29, 0.41, 0.44, 0.86)
const RIM := Color(0.51, 0.66, 0.67, 0.73)
const SHADOW := Color(0.05, 0.10, 0.12, 0.92)
const OXIDE := Color(0.65, 0.52, 0.37, 0.86)
const DIAL := Vector2(3318, 1545)
var surfaces: Array[PackedVector2Array] = []
var back := false


static func attach(art: Node2D, config: Dictionary) -> void:
    if String(config.get("id", "")) != REGION:
        return
    var depth := new()
    depth.name = "FoundryServiceBackground"
    depth.back = true
    depth.z_index = -83
    art.add_child(depth)
    var trim := new()
    trim.name = "FoundryServiceTreads"
    trim.z_index = -1
    for landform in config.get("terrain", []):
        if StringName(landform.get("id", "")) not in SUPPORTS:
            continue
        var surface := PackedVector2Array()
        for point in landform.get("surface", []):
            surface.append(Vector2(float(point[0]), float(point[1])))
        if surface.size() >= 2:
            trim.surfaces.append(surface)
    art.add_child(trim)


func _draw() -> void:
    if back:
        _draw_depth()
        return
    for surface in surfaces:
        # Pull the line below feet and follow only the authored tops, never
        # connect separate terrain records across a traversable opening.
        draw_polyline(surface_offset(surface, 5.0), SHADOW, 7.0, true)
        draw_polyline(surface_offset(surface, 3.0), RIM, 2.6, true)
        for index in range(surface.size() - 1):
            var a := surface[index]
            var b := surface[index + 1]
            if absf(a.y - b.y) > 0.5 or b.x - a.x < 50.0:
                continue
            _lug(a + Vector2(11, 6))
            _lug(b + Vector2(-15, 6))


static func surface_offset(surface: PackedVector2Array, down: float) -> PackedVector2Array:
    var result := PackedVector2Array()
    for point in surface:
        result.append(point + Vector2(0, down))
    return result


func _lug(point: Vector2) -> void:
    draw_colored_polygon(PackedVector2Array([point + Vector2(-8, 0), point + Vector2(10, 0),
        point + Vector2(8, 13), point + Vector2(-6, 13)]), METAL)
    draw_line(point + Vector2(-6, 1), point + Vector2(8, 1), RIM, 1.2, true)
    draw_circle(point + Vector2(1, 7), 1.5, OXIDE, true, -1.0, true)


func _draw_depth() -> void:
    # The low screen-left service run has depth, not a dark full-room tint.
    _shade(PackedVector2Array([Vector2(3100, 1080), Vector2(3820, 1202),
        Vector2(3775, 1350), Vector2(3135, 1232)]), Color(0.03, 0.085, 0.11, 0.47))
    # Transition out of the ceiling compression: an offset mechanical fixture
    # says "pump" before the player reaches the lower waterwheel.
    var pipe := PackedVector2Array([Vector2(3044, 1470), Vector2(3202, 1470),
        Vector2(3240, 1508), Vector2(3228, 1680)])
    draw_polyline(pipe, Color(0.04, 0.11, 0.14, 0.86), 24, true)
    draw_polyline(surface_offset(pipe, -4), Color(0.26, 0.40, 0.43, 0.60), 3, true)
    var outlet := PackedVector2Array([DIAL + Vector2(0, 58), DIAL + Vector2(0, 120),
        DIAL + Vector2(38, 158), Vector2(3510, 1703)])
    draw_polyline(outlet, SHADOW, 26.0, true)
    draw_polyline(surface_offset(outlet, -4), METAL.darkened(0.30), 3, true)
    draw_circle(DIAL, 72, Color(0.07, 0.16, 0.19, 0.96), true, -1, true)
    draw_circle(DIAL, 62, Color(0.19, 0.29, 0.31, 0.95), true, -1, true)
    draw_arc(DIAL, 66, PI, TAU, 32, Color(0.37, 0.48, 0.49, 0.80), 3, true)
    draw_arc(DIAL, 62, 0.25, 2.63, 22, Color(0.08, 0.14, 0.16, 0.50), 10, true)
    # Scuffed glaze and three fasteners give the dial some material without
    # making it look like an interactive icon.
    draw_arc(DIAL + Vector2(-2, 2), 55, 3.54, 4.96, 17, Color(0.33, 0.48, 0.49, 0.23), 5, true)
    for angle in [0.46, 2.61, 4.89]:
        var bolt := DIAL + Vector2.from_angle(angle) * 58.0
        draw_circle(bolt, 3.3, SHADOW, true, -1, true)
        draw_line(bolt + Vector2(-1.6, 0), bolt + Vector2(1.6, 0), OXIDE.darkened(0.35), 1.2, true)
    draw_arc(DIAL, 48, deg_to_rad(151.0), deg_to_rad(390.0), 34, OXIDE.darkened(0.20), 2.2, true)
    for tick in 9:
        var radial := Vector2.from_angle(deg_to_rad(151.0 + tick * 29.0))
        draw_line(DIAL + radial * 40, DIAL + radial * 47, OXIDE, 2.6, true)
    draw_line(DIAL + Vector2(-10, 9), DIAL + Vector2(22, -30), OXIDE, 3.5, true)
    draw_circle(DIAL, 5, RIM.darkened(0.37), true, -1, true)


func _shade(points: PackedVector2Array, color: Color) -> void:
    var middle := (points[0] + points[1] + points[2] + points[3]) * 0.25
    var ink := PackedColorArray([color, color, Color(color, 0), Color(color, 0), color])
    for index in 4:
        var next := (index + 1) % 4
        draw_polygon(PackedVector2Array([middle, points[index], points[next]]),
            PackedColorArray([ink[4], ink[index], ink[next]]))
