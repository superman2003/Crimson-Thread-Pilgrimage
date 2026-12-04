extends Node2D
## In-world depth and support details for one Foundry route, not collision
## or navigation UI. Upper pump dial, dark flume overhead, wet metal lips,
## and wheel_shaft / spillway_ladder gantry layering with wheel-axle reference.
const MOTION := preload("res://scripts/decorative_motion.gd")
const REGION := "demo_ch02_rain_foundry_canal"
const SUPPORTS := [&"terrain_pipe_tunnel_0_0", &"terrain_flume_return",
    &"terrain_pump_west_bank_0_0", &"terrain_pump_east_bank_0_0"]
const BEAM_CAP_IDS := [&"ws_base", &"ws_up1", &"ws_up2", &"ws_up3", &"ff_s1",
    &"sw201", &"sw203", &"sw204", &"sw205", &"sw206", &"sw207", &"sw208",
    &"sw209", &"sw210", &"sw211", &"sw212", &"sw_top", &"sw_bridge",
    &"sw_bridge2", &"sv_floor", &"sv_e"]
const METAL := Color(0.29, 0.41, 0.44, 0.86)
const RIM := Color(0.51, 0.66, 0.67, 0.73)
const WET_RIM := Color(0.65, 0.82, 0.82, 0.84)
const WET_SPEC := Color(0.79, 0.92, 0.91, 0.88)
const SHADOW := Color(0.05, 0.10, 0.12, 0.92)
const OXIDE := Color(0.65, 0.52, 0.37, 0.86)
const BACK_IRON := Color(0.08, 0.145, 0.17, 0.56)
const BACK_EDGE := Color(0.23, 0.35, 0.38, 0.34)
const DIAL := Vector2(3318, 1545)
const WHEEL_HUB := Vector2(5060, 4345)
var surfaces: Array[PackedVector2Array] = []
var beam_caps: Array[Rect2] = []
var gantry_rooms: Dictionary = {}
var back := false


## Moving spoked wheel silhouette set inside a fixed cast-iron bearing frame
## so wheel_shaft gives an immediate static-vs-dynamic depth reference.
## Strictly obeys DecorativeMotion (reduced motion freezes current angle).
class WheelAxleReference extends Node2D:
    const RADIUS := 104.0
    const BASE_ANGLE := 0.28
    var elapsed := 0.0
    var clock := MOTION.new()

    func _process(delta: float) -> void:
        if clock.step(self, delta):
            elapsed = clock.elapsed
            queue_redraw()

    func _draw() -> void:
        # 1. Stationary cast-iron bearing housing and cardinal datum ticks.
        var housing := Color(0.07, 0.13, 0.155, 0.78)
        var housing_rim := Color(0.28, 0.41, 0.44, 0.52)
        draw_line(Vector2(-RADIUS - 34, 0), Vector2(RADIUS + 34, 0), housing, 18.0, true)
        draw_line(Vector2(-RADIUS - 30, -5), Vector2(RADIUS + 30, -5), housing_rim, 2.0, true)
        draw_colored_polygon(PackedVector2Array([
            Vector2(-44, 24), Vector2(44, 24), Vector2(56, 122), Vector2(-56, 122)
        ]), Color(housing, 0.64))
        draw_arc(Vector2.ZERO, RADIUS + 18.0, 0.0, TAU, 48, Color(housing, 0.72), 10.0, true)
        draw_arc(Vector2.ZERO, RADIUS + 22.0, PI * 1.05, PI * 1.95, 32, housing_rim, 2.2, true)
        for index in 4:
            var dir := Vector2.from_angle(index * PI * 0.5)
            draw_line(dir * (RADIUS + 11.0), dir * (RADIUS + 26.0), OXIDE, 3.0, true)
        # Fixed top plumb indicator to contrast with the turning spokes below.
        draw_colored_polygon(PackedVector2Array([
            Vector2(-9, -RADIUS - 26.0), Vector2(9, -RADIUS - 26.0), Vector2(0, -RADIUS - 7.0)
        ]), OXIDE)

        # 2. Rotating wheel rim, eight spokes, paddles, and single brass witness lug.
        var angle := BASE_ANGLE + elapsed * 0.42
        var rim_dark := Color(0.10, 0.18, 0.21, 0.80)
        var rim_wet := Color(0.42, 0.58, 0.60, 0.58)
        draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 48, rim_dark, 14.0, true)
        draw_arc(Vector2.ZERO, RADIUS - 3.0, 0.0, TAU, 48, rim_wet, 2.0, true)
        draw_arc(Vector2.ZERO, 34.0, 0.0, TAU, 32, rim_dark, 7.0, true)
        for index in 8:
            var spoke_angle := angle + index * TAU / 8.0
            var dir := Vector2.from_angle(spoke_angle)
            var tangent := Vector2(-dir.y, dir.x)
            draw_line(dir * 26.0, dir * (RADIUS - 4.0), rim_dark, 8.0, true)
            draw_line(dir * 28.0 + tangent * 2.0, dir * (RADIUS - 6.0) + tangent * 2.0, rim_wet, 1.8, true)
            var paddle_base := dir * (RADIUS + 3.0)
            var paddle_tip := dir * (RADIUS + 14.0)
            draw_line(paddle_base - tangent * 7.0, paddle_tip + tangent * 3.0, rim_wet, 3.2, true)
            if index == 0:
                draw_circle(dir * (RADIUS - 22.0), 6.2, SHADOW, true, -1.0, true)
                draw_circle(dir * (RADIUS - 22.0), 4.0, OXIDE, true, -1.0, true)
        # Stationary central axle cap locking the moving wheel to the housing.
        draw_circle(Vector2.ZERO, 20.0, SHADOW, true, -1.0, true)
        draw_circle(Vector2.ZERO, 13.0, METAL.darkened(0.22), true, -1.0, true)
        draw_arc(Vector2.ZERO, 13.0, PI * 1.1, PI * 1.85, 16, WET_RIM, 1.8, true)
        draw_circle(Vector2.ZERO, 4.5, OXIDE, true, -1.0, true)


static func attach(art: Node2D, config: Dictionary) -> void:
    if String(config.get("id", "")) != REGION:
        return
    var depth := new()
    depth.name = "FoundryServiceBackground"
    depth.back = true
    depth.z_index = -83
    for room in config.get("map_rooms", []):
        var room_id := String(room.get("id", ""))
        var box: Array = room.get("layout_rect", [])
        if (room_id == "wheel_shaft" or room_id == "spillway_ladder") and box.size() == 4:
            depth.gantry_rooms[room_id] = Rect2(float(box[0]), float(box[1]), float(box[2]), float(box[3]))
    art.add_child(depth)
    if depth.gantry_rooms.has("wheel_shaft"):
        var wheel_ref := WheelAxleReference.new()
        wheel_ref.name = "FoundryWheelAxleRef"
        wheel_ref.position = WHEEL_HUB
        wheel_ref.z_index = -82
        art.add_child(wheel_ref)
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
    for platform in config.get("platforms", []):
        if StringName(platform.get("id", "")) not in BEAM_CAP_IDS:
            continue
        var rect_data: Array = platform.get("rect", [])
        if rect_data.size() == 4:
            trim.beam_caps.append(Rect2(float(rect_data[0]), float(rect_data[1]),
                float(rect_data[2]), float(rect_data[3])))
    art.add_child(trim)


func _draw() -> void:
    if back:
        _draw_depth()
        _draw_gantry_depth()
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
    for beam in beam_caps:
        _draw_beam_cap(beam)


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


func _draw_beam_cap(rect: Rect2) -> void:
    var cap_h := clampf(rect.size.y * 0.72, 12.0, 18.0)
    var left := rect.position.x + 2.0
    var right := rect.end.x - 2.0
    var top := rect.position.y + 1.5
    if right - left < 36.0:
        return
    # Deep contact underside lip separates the walkable crossbeam from background trusses.
    draw_line(Vector2(left + 4.0, top + 4.5), Vector2(right - 4.0, top + 4.5), SHADOW, 4.5, true)
    draw_line(Vector2(left + 3.0, top + 1.0), Vector2(right - 3.0, top + 1.0), WET_RIM, 2.2, true)
    for side: float in [-1.0, 1.0]:
        var edge_x := left if side < 0.0 else right
        var inner_x := edge_x - side * 12.0
        var lower_inner := edge_x - side * 9.0
        draw_colored_polygon(PackedVector2Array([
            Vector2(edge_x, top), Vector2(inner_x, top),
            Vector2(lower_inner, top + cap_h), Vector2(edge_x, top + cap_h - 2.0)
        ]), SHADOW)
        draw_colored_polygon(PackedVector2Array([
            Vector2(edge_x - side * 1.0, top + 1.0), Vector2(inner_x + side * 1.5, top + 1.0),
            Vector2(lower_inner + side * 1.5, top + cap_h - 2.0), Vector2(edge_x - side * 1.0, top + cap_h - 3.5)
        ]), METAL)
        # Bright wet-iron corner bevel highlight so crossbeam ends read unmistakably.
        draw_line(Vector2(edge_x - side * 1.0, top + 1.0), Vector2(inner_x + side * 1.5, top + 1.0), WET_SPEC, 1.8, true)
        draw_line(Vector2(edge_x - side * 1.0, top + 1.5), Vector2(edge_x - side * 1.0, top + cap_h - 4.0), WET_SPEC, 1.8, true)
        draw_circle(Vector2(edge_x - side * 5.8, top + cap_h * 0.52), 1.6, OXIDE, true, -1.0, true)


func _draw_gantry_depth() -> void:
    if gantry_rooms.has("wheel_shaft"):
        var ws: Rect2 = gantry_rooms["wheel_shaft"]
        var x_left := ws.position.x + 85.0
        var x_right := ws.end.x - 65.0
        var y_top := ws.position.y + 24.0
        var y_bot := ws.end.y - 36.0
        for stanchion_x: float in [x_left, x_right]:
            draw_line(Vector2(stanchion_x, y_top), Vector2(stanchion_x, y_bot), BACK_IRON, 16.0, true)
            draw_line(Vector2(stanchion_x - 5.0, y_top), Vector2(stanchion_x - 5.0, y_bot), BACK_EDGE, 1.8, true)
        # Overhead drive-beam header and recessed diagonal truss bracing.
        draw_line(Vector2(x_left - 24.0, y_top + 18.0), Vector2(x_right + 24.0, y_top + 18.0), BACK_IRON, 18.0, true)
        draw_line(Vector2(x_left - 20.0, y_top + 12.0), Vector2(x_right + 20.0, y_top + 12.0), BACK_EDGE, 2.0, true)
        var bay_step := 175.0
        for bay in 3:
            var y0 := y_top + 28.0 + bay * bay_step
            var y1 := minf(y0 + bay_step, y_bot)
            draw_line(Vector2(x_left, y0), Vector2(x_right, y1), Color(BACK_IRON, 0.36), 5.0, true)
            draw_line(Vector2(x_right, y0), Vector2(x_left, y1), Color(BACK_IRON, 0.36), 5.0, true)
            draw_line(Vector2(x_left, y0), Vector2(x_right, y0), Color(BACK_EDGE, 0.24), 2.0, true)
    if gantry_rooms.has("spillway_ladder"):
        var sl: Rect2 = gantry_rooms["spillway_ladder"]
        # Twin vertical ladder guide stanchions behind sw201..sw212 rungs.
        var rail_l := 4524.0
        var rail_r := 4778.0
        var top_y := sl.position.y + 165.0
        var bot_y := sl.end.y - 48.0
        for rail_x: float in [rail_l, rail_r]:
            draw_line(Vector2(rail_x, top_y), Vector2(rail_x, bot_y), BACK_IRON, 14.0, true)
            draw_line(Vector2(rail_x - 4.0, top_y), Vector2(rail_x - 4.0, bot_y), BACK_EDGE, 1.6, true)
        var brace_y := top_y + 40.0
        while brace_y + 160.0 <= bot_y:
            draw_line(Vector2(rail_l, brace_y), Vector2(rail_r, brace_y + 160.0), Color(BACK_IRON, 0.34), 4.5, true)
            draw_line(Vector2(rail_r, brace_y), Vector2(rail_l, brace_y + 160.0), Color(BACK_IRON, 0.34), 4.5, true)
            draw_line(Vector2(rail_l, brace_y), Vector2(rail_r, brace_y), Color(BACK_EDGE, 0.22), 1.8, true)
            brace_y += 184.0
        # Recessed vertical spillway water-level column left of the ladder shaft.
        var gauge_x := 4462.0
        draw_line(Vector2(gauge_x, top_y + 30.0), Vector2(gauge_x, bot_y - 24.0), Color(BACK_IRON, 0.48), 9.0, true)
        var mark_y := top_y + 70.0
        while mark_y < bot_y - 40.0:
            draw_line(Vector2(gauge_x - 7.0, mark_y), Vector2(gauge_x + 7.0, mark_y), Color(OXIDE, 0.38), 1.8, true)
            mark_y += 92.0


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
