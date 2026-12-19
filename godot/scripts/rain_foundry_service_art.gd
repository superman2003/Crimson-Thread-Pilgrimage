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
const BRASS := Color(0.76, 0.60, 0.36, 0.92)
const BRASS_HI := Color(0.92, 0.80, 0.54, 0.88)
const BRASS_DARK := Color(0.41, 0.30, 0.18, 0.94)
const GAUGE_FACE := Color(0.83, 0.79, 0.68, 0.86)
const DANGER_ARC := Color(0.72, 0.25, 0.22, 0.84)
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
    var _last_motion_enabled := true

    func _ready() -> void:
        _last_motion_enabled = MOTION.enabled

    func _process(delta: float) -> void:
        var motion_on := MOTION.enabled
        if motion_on != _last_motion_enabled:
            _last_motion_enabled = motion_on
            queue_redraw()
        if not motion_on:
            clock.redraw_clock = 0.0
            return
        if clock.step(self, delta):
            elapsed = clock.elapsed
            queue_redraw()

    func _draw() -> void:
        # 1. Stationary cast-iron bearing housing, forged pedestal gussets, and cardinal datum ticks.
        var housing := Color(0.07, 0.13, 0.155, 0.78)
        var housing_rim := Color(0.28, 0.41, 0.44, 0.52)
        draw_line(Vector2(-RADIUS - 34, 0), Vector2(RADIUS + 34, 0), housing, 18.0)
        draw_line(Vector2(-RADIUS - 30, -5), Vector2(RADIUS + 30, -5), housing_rim, 2.0)
        draw_colored_polygon(PackedVector2Array([
            Vector2(-46, 24), Vector2(46, 24), Vector2(60, 122), Vector2(-60, 122)
        ]), Color(housing, 0.68))
        # Forged side pedestal gusset webs and hold-down anchor flanges.
        for side: float in [-1.0, 1.0]:
            draw_colored_polygon(PackedVector2Array([
                Vector2(side * 44, 24), Vector2(side * 76, 86),
                Vector2(side * 76, 122), Vector2(side * 56, 122)
            ]), Color(housing, 0.56))
            draw_line(Vector2(side * 44, 24), Vector2(side * 76, 86), housing_rim, 1.8)
            draw_rect(Rect2(side * 44.0 - 6.0, 114.0, 12.0, 8.0), SHADOW)
            draw_rect(Rect2(side * 44.0 - 3.5, 115.5, 7.0, 3.0), BRASS)
        draw_arc(Vector2.ZERO, RADIUS + 18.0, 0.0, TAU, 48, Color(housing, 0.72), 10.0)
        draw_arc(Vector2.ZERO, RADIUS + 22.0, PI * 1.05, PI * 1.95, 32, housing_rim, 2.2)
        var ticks := PackedVector2Array()
        for index in 4:
            var dir := Vector2.from_angle(index * PI * 0.5)
            ticks.append(dir * (RADIUS + 11.0))
            ticks.append(dir * (RADIUS + 26.0))
        draw_multiline(ticks, OXIDE, 3.0)
        # Fixed top plumb indicator and brass sight-feed oil cup on the crown housing.
        draw_colored_polygon(PackedVector2Array([
            Vector2(-9, -RADIUS - 26.0), Vector2(9, -RADIUS - 26.0), Vector2(0, -RADIUS - 7.0)
        ]), BRASS)
        draw_rect(Rect2(-5.5, -RADIUS - 38.0, 11.0, 11.0), BRASS_DARK)
        draw_rect(Rect2(-3.5, -RADIUS - 36.0, 7.0, 5.5), BRASS_HI)

        # 2. Rotating wheel rim, eight spokes with forged T-gussets, paddles, and brass witness lug.
        var angle := BASE_ANGLE + elapsed * 0.42
        var rim_dark := Color(0.10, 0.18, 0.21, 0.80)
        var rim_wet := Color(0.42, 0.58, 0.60, 0.58)
        draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 48, rim_dark, 14.0)
        draw_arc(Vector2.ZERO, RADIUS - 3.0, 0.0, TAU, 48, rim_wet, 2.0)
        draw_arc(Vector2.ZERO, 34.0, 0.0, TAU, 32, rim_dark, 7.0)
        var spoke_dark := PackedVector2Array()
        var spoke_wet := PackedVector2Array()
        var paddles := PackedVector2Array()
        for index in 8:
            var spoke_angle := angle + index * TAU / 8.0
            var dir := Vector2.from_angle(spoke_angle)
            var tangent := Vector2(-dir.y, dir.x)
            spoke_dark.append(dir * 26.0)
            spoke_dark.append(dir * (RADIUS - 4.0))
            spoke_wet.append(dir * 28.0 + tangent * 2.0)
            spoke_wet.append(dir * (RADIUS - 6.0) + tangent * 2.0)
            var paddle_base := dir * (RADIUS + 3.0)
            var paddle_tip := dir * (RADIUS + 14.0)
            paddles.append(paddle_base - tangent * 7.0)
            paddles.append(paddle_tip + tangent * 3.0)
            # Forged spoke-to-rim T-gusset bracket.
            draw_colored_polygon(PackedVector2Array([
                dir * (RADIUS - 14.0) - tangent * 4.0,
                dir * (RADIUS - 5.0) - tangent * 10.0,
                dir * (RADIUS - 5.0) + tangent * 10.0,
                dir * (RADIUS - 14.0) + tangent * 4.0
            ]), rim_dark)
            if index == 0:
                draw_circle(dir * (RADIUS - 22.0), 6.2, SHADOW)
                draw_circle(dir * (RADIUS - 22.0), 4.0, BRASS)
        draw_multiline(spoke_dark, rim_dark, 8.0)
        draw_multiline(spoke_wet, rim_wet, 1.8)
        draw_multiline(paddles, rim_wet, 3.2)

        # 3. Stationary split cast-iron bearing cap with hold-down bolts and rotating axle keyway.
        draw_colored_polygon(PackedVector2Array([
            Vector2(-32, -9), Vector2(32, -9), Vector2(28, 12), Vector2(-28, 12)
        ]), SHADOW)
        draw_line(Vector2(-30, -8), Vector2(30, -8), housing_rim, 2.0)
        for side: float in [-1.0, 1.0]:
            draw_rect(Rect2(side * 24.5 - 3.5, -13.0, 7.0, 5.0), BRASS_DARK)
            draw_rect(Rect2(side * 24.5 - 2.0, -12.0, 4.0, 2.2), BRASS_HI)
        draw_circle(Vector2.ZERO, 20.0, SHADOW)
        draw_circle(Vector2.ZERO, 13.5, METAL.darkened(0.22))
        draw_arc(Vector2.ZERO, 13.5, PI * 1.1, PI * 1.85, 16, WET_RIM, 1.8)
        # Machined steel shaft core with rectangular axle keyway slot and rotating brass gib key.
        draw_circle(Vector2.ZERO, 7.5, SHADOW)
        draw_circle(Vector2.ZERO, 5.5, METAL.lightened(0.08))
        var key_dir := Vector2.from_angle(angle)
        var key_tan := Vector2(-key_dir.y, key_dir.x)
        draw_colored_polygon(PackedVector2Array([
            key_dir * 3.0 - key_tan * 2.2, key_dir * 9.5 - key_tan * 2.2,
            key_dir * 9.5 + key_tan * 2.2, key_dir * 3.0 + key_tan * 2.2
        ]), BRASS_HI)
        draw_circle(Vector2.ZERO, 2.4, SHADOW)


static func attach(art: Node2D, config: Dictionary) -> void:
    if String(config.get("id", "")) != REGION:
        return
    var depth := new()
    depth.name = "FoundryServiceBackground"
    depth.back = true
    depth.z_index = -83
    depth.set_process(false)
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
    trim.set_process(false)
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
        draw_polyline(surface_offset(surface, 5.0), SHADOW, 7.0)
        draw_polyline(surface_offset(surface, 3.0), RIM, 2.6)
        for index in range(surface.size() - 1):
            var a := surface[index]
            var b := surface[index + 1]
            if absf(a.y - b.y) > 0.5 or b.x - a.x < 50.0:
                continue
            _lug(a + Vector2(11, 6))
            _lug(b + Vector2(-15, 6))
            if b.x - a.x >= 180.0:
                _drip_bead(Vector2((a.x + b.x) * 0.5, a.y + 8.0), 8.0)
    for beam in beam_caps:
        _draw_beam_cap(beam)


static func surface_offset(surface: PackedVector2Array, down: float) -> PackedVector2Array:
    var result := PackedVector2Array()
    for point in surface:
        result.append(point + Vector2(0, down))
    return result


func _drip_bead(origin: Vector2, length: float) -> void:
    draw_line(origin, origin + Vector2(0.0, length), Color(WET_RIM, 0.55), 1.4)
    draw_colored_polygon(PackedVector2Array([
        origin + Vector2(0.0, length - 2.0),
        origin + Vector2(2.3, length + 2.6),
        origin + Vector2(0.0, length + 5.2),
        origin + Vector2(-2.3, length + 2.6)
    ]), WET_SPEC)


func _lug(point: Vector2) -> void:
    # Riveted cast-iron sluice bracket with twin oxide studs and wet underside lip.
    draw_colored_polygon(PackedVector2Array([point + Vector2(-9, -1), point + Vector2(11, -1),
        point + Vector2(9, 14), point + Vector2(-7, 14)]), SHADOW)
    draw_colored_polygon(PackedVector2Array([point + Vector2(-8, 0), point + Vector2(10, 0),
        point + Vector2(8, 12), point + Vector2(-6, 12)]), METAL)
    draw_line(point + Vector2(-6, 1), point + Vector2(8, 1), WET_RIM, 1.4)
    draw_circle(point + Vector2(-2.5, 6.5), 1.5, OXIDE)
    draw_circle(point + Vector2(4.5, 6.5), 1.5, OXIDE)
    _drip_bead(point + Vector2(1.0, 12.0), 5.0)


func _draw_beam_cap(rect: Rect2) -> void:
    var cap_h := clampf(rect.size.y * 0.72, 12.0, 18.0)
    var left := rect.position.x + 2.0
    var right := rect.end.x - 2.0
    var top := rect.position.y + 1.5
    if right - left < 36.0:
        return
    # Deep contact underside lip separates the walkable crossbeam from background trusses.
    draw_line(Vector2(left + 4.0, top + 4.5), Vector2(right - 4.0, top + 4.5), SHADOW, 4.5)
    draw_line(Vector2(left + 3.0, top + 1.0), Vector2(right - 3.0, top + 1.0), WET_RIM, 2.2)
    for side: float in [-1.0, 1.0]:
        var edge_x := left if side < 0.0 else right
        var inner_x := edge_x - side * 13.0
        var lower_inner := edge_x - side * 9.5
        draw_colored_polygon(PackedVector2Array([
            Vector2(edge_x, top), Vector2(inner_x, top),
            Vector2(lower_inner, top + cap_h), Vector2(edge_x, top + cap_h - 2.0)
        ]), SHADOW)
        draw_colored_polygon(PackedVector2Array([
            Vector2(edge_x - side * 1.0, top + 1.0), Vector2(inner_x + side * 1.5, top + 1.0),
            Vector2(lower_inner + side * 1.5, top + cap_h - 2.0), Vector2(edge_x - side * 1.0, top + cap_h - 3.5)
        ]), METAL)
        # Bright wet-iron corner bevel highlight and twin forged flange rivets.
        draw_line(Vector2(edge_x - side * 1.0, top + 1.0), Vector2(inner_x + side * 1.5, top + 1.0), WET_SPEC, 1.8)
        draw_line(Vector2(edge_x - side * 1.0, top + 1.5), Vector2(edge_x - side * 1.0, top + cap_h - 4.0), WET_SPEC, 1.8)
        draw_circle(Vector2(edge_x - side * 5.2, top + cap_h * 0.38), 1.4, OXIDE)
        draw_circle(Vector2(edge_x - side * 6.8, top + cap_h * 0.72), 1.4, BRASS)
    if right - left >= 110.0:
        _drip_bead(Vector2((left + right) * 0.5, top + 5.0), 6.0)


func _draw_gusset(corner: Vector2, dx: float, dy: float) -> void:
    draw_colored_polygon(PackedVector2Array([
        corner, corner + Vector2(dx, 0.0), corner + Vector2(0.0, dy)
    ]), Color(BACK_IRON, 0.78))
    draw_line(corner + Vector2(dx, 0.0), corner + Vector2(0.0, dy), Color(BACK_EDGE, 0.48), 1.6)
    draw_circle(corner + Vector2(dx * 0.24, dy * 0.24), 1.8, Color(OXIDE, 0.52))
    draw_circle(corner + Vector2(dx * 0.56, dy * 0.18), 1.5, Color(OXIDE, 0.44))
    draw_circle(corner + Vector2(dx * 0.18, dy * 0.56), 1.5, Color(OXIDE, 0.44))


func _draw_gantry_depth() -> void:
    if gantry_rooms.has("wheel_shaft"):
        var ws: Rect2 = gantry_rooms["wheel_shaft"]
        var x_left := ws.position.x + 85.0
        var x_right := ws.end.x - 65.0
        var y_top := ws.position.y + 24.0
        var y_bot := ws.end.y - 36.0
        for stanchion_x: float in [x_left, x_right]:
            draw_line(Vector2(stanchion_x, y_top), Vector2(stanchion_x, y_bot), BACK_IRON, 16.0)
            draw_line(Vector2(stanchion_x - 5.0, y_top), Vector2(stanchion_x - 5.0, y_bot), BACK_EDGE, 1.8)
            # Bolted cast-iron overhead bearing cap crowning each gantry stanchion.
            draw_rect(Rect2(stanchion_x - 16.0, y_top + 4.0, 32.0, 12.0), Color(SHADOW, 0.72))
            draw_line(Vector2(stanchion_x - 15.0, y_top + 5.0), Vector2(stanchion_x + 15.0, y_top + 5.0), BACK_EDGE, 1.8)
            draw_circle(Vector2(stanchion_x - 9.0, y_top + 10.0), 1.8, Color(BRASS, 0.52))
            draw_circle(Vector2(stanchion_x + 9.0, y_top + 10.0), 1.8, Color(BRASS, 0.52))
        # Overhead drive-beam header, corner forged iron gussets, and recessed diagonal truss bracing.
        draw_line(Vector2(x_left - 24.0, y_top + 18.0), Vector2(x_right + 24.0, y_top + 18.0), BACK_IRON, 18.0)
        draw_line(Vector2(x_left - 20.0, y_top + 12.0), Vector2(x_right + 20.0, y_top + 12.0), BACK_EDGE, 2.0)
        _draw_gusset(Vector2(x_left + 8.0, y_top + 26.0), 42.0, 42.0)
        _draw_gusset(Vector2(x_right - 8.0, y_top + 26.0), -42.0, 42.0)
        var bay_step := 175.0
        var truss_lines := PackedVector2Array()
        var bay_bars := PackedVector2Array()
        for bay in 3:
            var y0 := y_top + 28.0 + bay * bay_step
            var y1 := minf(y0 + bay_step, y_bot)
            truss_lines.append(Vector2(x_left, y0))
            truss_lines.append(Vector2(x_right, y1))
            truss_lines.append(Vector2(x_right, y0))
            truss_lines.append(Vector2(x_left, y1))
            bay_bars.append(Vector2(x_left, y0))
            bay_bars.append(Vector2(x_right, y0))
            if bay > 0:
                _draw_gusset(Vector2(x_left + 8.0, y0), 26.0, 26.0)
                _draw_gusset(Vector2(x_right - 8.0, y0), -26.0, 26.0)
        draw_multiline(truss_lines, Color(BACK_IRON, 0.36), 5.0)
        draw_multiline(bay_bars, Color(BACK_EDGE, 0.24), 2.0)
    if gantry_rooms.has("spillway_ladder"):
        var sl: Rect2 = gantry_rooms["spillway_ladder"]
        # Twin vertical ladder guide stanchions behind sw201..sw212 rungs.
        var rail_l := 4524.0
        var rail_r := 4778.0
        var top_y := sl.position.y + 165.0
        var bot_y := sl.end.y - 48.0
        for rail_x: float in [rail_l, rail_r]:
            draw_line(Vector2(rail_x, top_y), Vector2(rail_x, bot_y), BACK_IRON, 14.0)
            draw_line(Vector2(rail_x - 4.0, top_y), Vector2(rail_x - 4.0, bot_y), BACK_EDGE, 1.6)
            draw_rect(Rect2(rail_x - 13.0, top_y - 4.0, 26.0, 10.0), Color(SHADOW, 0.66))
            draw_circle(Vector2(rail_x - 7.0, top_y + 1.0), 1.6, Color(OXIDE, 0.48))
            draw_circle(Vector2(rail_x + 7.0, top_y + 1.0), 1.6, Color(OXIDE, 0.48))
        var brace_y := top_y + 40.0
        var sl_braces := PackedVector2Array()
        var sl_bars := PackedVector2Array()
        var bay_idx := 0
        while brace_y + 160.0 <= bot_y:
            sl_braces.append(Vector2(rail_l, brace_y))
            sl_braces.append(Vector2(rail_r, brace_y + 160.0))
            sl_braces.append(Vector2(rail_r, brace_y))
            sl_braces.append(Vector2(rail_l, brace_y + 160.0))
            sl_bars.append(Vector2(rail_l, brace_y))
            sl_bars.append(Vector2(rail_r, brace_y))
            if bay_idx % 2 == 0:
                _draw_gusset(Vector2(rail_l + 7.0, brace_y), 24.0, 24.0)
                _draw_gusset(Vector2(rail_r - 7.0, brace_y), -24.0, 24.0)
            brace_y += 184.0
            bay_idx += 1
        draw_multiline(sl_braces, Color(BACK_IRON, 0.34), 4.5)
        draw_multiline(sl_bars, Color(BACK_EDGE, 0.22), 1.8)
        # Recessed vertical spillway water-level sight column with brass collars left of the ladder shaft.
        var gauge_x := 4462.0
        draw_line(Vector2(gauge_x, top_y + 30.0), Vector2(gauge_x, bot_y - 24.0), Color(BACK_IRON, 0.48), 9.0)
        draw_line(Vector2(gauge_x - 2.0, top_y + 36.0), Vector2(gauge_x - 2.0, bot_y - 30.0), Color(WET_RIM, 0.22), 1.6)
        draw_rect(Rect2(gauge_x - 10.0, top_y + 24.0, 20.0, 8.0), Color(BRASS_DARK, 0.64))
        draw_rect(Rect2(gauge_x - 10.0, bot_y - 28.0, 20.0, 8.0), Color(BRASS_DARK, 0.64))
        var mark_y := top_y + 70.0
        var gauge_ticks := PackedVector2Array()
        while mark_y < bot_y - 40.0:
            gauge_ticks.append(Vector2(gauge_x - 7.0, mark_y))
            gauge_ticks.append(Vector2(gauge_x + 7.0, mark_y))
            mark_y += 92.0
        draw_multiline(gauge_ticks, Color(OXIDE, 0.38), 1.8)


func _draw_depth() -> void:
    # Overhead dark-flume sluice shade, riveted iron pipe-hanger brackets, and hanging wet drip beads.
    _shade(PackedVector2Array([Vector2(3100, 1080), Vector2(3820, 1202),
        Vector2(3775, 1350), Vector2(3135, 1232)]), Color(0.03, 0.085, 0.11, 0.47))
    for bx: float in [3210.0, 3440.0, 3670.0]:
        var t := clampf((bx - 3135.0) / 640.0, 0.0, 1.0)
        var by := lerpf(1232.0, 1350.0, t)
        draw_colored_polygon(PackedVector2Array([
            Vector2(bx - 12.0, by - 36.0), Vector2(bx + 12.0, by - 36.0),
            Vector2(bx + 16.0, by + 6.0), Vector2(bx - 16.0, by + 6.0)
        ]), Color(SHADOW, 0.76))
        draw_line(Vector2(bx - 14.0, by + 4.0), Vector2(bx + 14.0, by + 4.0), Color(WET_RIM, 0.42), 2.0)
        draw_circle(Vector2(bx - 7.0, by - 14.0), 2.0, Color(OXIDE, 0.62))
        draw_circle(Vector2(bx + 7.0, by - 14.0), 2.0, Color(OXIDE, 0.62))
        _drip_bead(Vector2(bx + 4.0, by + 6.0), 11.0)

    # Upper pump intake & outlet pipes with riveted saddle flanges and coiled brass Bourdon tube.
    var pipe := PackedVector2Array([Vector2(3044, 1470), Vector2(3202, 1470),
        Vector2(3240, 1508), Vector2(3228, 1680)])
    draw_polyline(pipe, Color(0.04, 0.11, 0.14, 0.86), 24.0)
    draw_polyline(surface_offset(pipe, -4.0), Color(0.26, 0.40, 0.43, 0.60), 3.0)
    for collar_x: float in [3105.0, 3186.0]:
        draw_rect(Rect2(collar_x - 5.0, 1453.0, 10.0, 34.0), SHADOW)
        draw_line(Vector2(collar_x - 2.0, 1455.0), Vector2(collar_x - 2.0, 1485.0), WET_RIM, 1.6)
        draw_circle(Vector2(collar_x + 1.0, 1460.0), 1.6, BRASS)
        draw_circle(Vector2(collar_x + 1.0, 1480.0), 1.6, BRASS)
    var outlet := PackedVector2Array([DIAL + Vector2(0, 58), DIAL + Vector2(0, 120),
        DIAL + Vector2(38, 158), Vector2(3510, 1703)])
    draw_polyline(outlet, SHADOW, 26.0)
    draw_polyline(surface_offset(outlet, -4.0), METAL.darkened(0.30), 3.0)
    # Riveted brass flange union, stopcock T-valve, and C-coiled Bourdon pressure tube.
    draw_rect(Rect2(DIAL.x - 19.0, DIAL.y + 68.0, 38.0, 14.0), BRASS_DARK)
    draw_line(Vector2(DIAL.x - 17.0, DIAL.y + 70.0), Vector2(DIAL.x + 17.0, DIAL.y + 70.0), BRASS_HI, 1.8)
    for fx: float in [-11.0, 0.0, 11.0]:
        draw_circle(Vector2(DIAL.x + fx, DIAL.y + 75.0), 1.9, SHADOW)
    draw_line(DIAL + Vector2(14.0, 104.0), DIAL + Vector2(34.0, 104.0), BRASS_DARK, 5.0)
    draw_line(DIAL + Vector2(34.0, 92.0), DIAL + Vector2(34.0, 116.0), BRASS, 4.0)
    _drip_bead(DIAL + Vector2(38.0, 170.0), 9.0)
    # Riveted coiled Bourdon tube wrapping outside the left gauge shoulder into the manifold.
    var bourdon := PackedVector2Array([
        DIAL + Vector2(-14.0, 68.0), DIAL + Vector2(-56.0, 60.0),
        DIAL + Vector2(-84.0, 26.0), DIAL + Vector2(-86.0, -24.0),
        DIAL + Vector2(-58.0, -64.0), DIAL + Vector2(-16.0, -76.0)
    ])
    draw_polyline(bourdon, SHADOW, 11.0)
    draw_polyline(bourdon, BRASS_DARK, 7.5)
    draw_polyline(surface_offset(bourdon, -1.5), BRASS_HI, 2.0)
    for clip_pt: Vector2 in [DIAL + Vector2(-56.0, 60.0), DIAL + Vector2(-86.0, -24.0)]:
        draw_circle(clip_pt, 4.4, SHADOW)
        draw_circle(clip_pt, 2.2, BRASS_HI)

    # Stepped cast-iron housing, tarnished brass pressure-gauge bezel, and graduated dial.
    draw_circle(DIAL, 75.0, SHADOW)
    draw_circle(DIAL, 71.0, BRASS_DARK)
    draw_arc(DIAL, 69.5, PI * 0.95, PI * 2.05, 32, BRASS_HI, 3.0)
    draw_circle(DIAL, 62.0, Color(0.16, 0.25, 0.27, 0.96))
    draw_arc(DIAL, 60.0, 0.25, 2.63, 22, Color(0.06, 0.11, 0.13, 0.56), 9.0)
    draw_arc(DIAL, 52.0, deg_to_rad(151.0), deg_to_rad(390.0), 32, Color(GAUGE_FACE, 0.26), 11.0)
    draw_arc(DIAL, 52.0, deg_to_rad(330.0), deg_to_rad(390.0), 12, DANGER_ARC, 4.5)
    # Scuffed glass sheen and six recessed hex bezel bolts.
    draw_arc(DIAL + Vector2(-2.0, 2.0), 54.0, 3.54, 4.96, 17, Color(WET_SPEC, 0.22), 4.5)
    for b_idx in 6:
        var b_angle := 0.46 + b_idx * TAU / 6.0
        var bolt := DIAL + Vector2.from_angle(b_angle) * 66.5
        draw_circle(bolt, 3.2, SHADOW)
        draw_line(bolt + Vector2(-1.8, 0.0), bolt + Vector2(1.8, 0.0), BRASS_HI, 1.3)
    draw_arc(DIAL, 48.0, deg_to_rad(151.0), deg_to_rad(390.0), 34, BRASS, 2.2)
    var major_ticks := PackedVector2Array()
    var minor_ticks := PackedVector2Array()
    for tick in 9:
        var radial := Vector2.from_angle(deg_to_rad(151.0 + tick * 29.0))
        major_ticks.append(DIAL + radial * 38.0)
        major_ticks.append(DIAL + radial * 48.0)
        if tick < 8:
            var mid_radial := Vector2.from_angle(deg_to_rad(151.0 + (tick + 0.5) * 29.0))
            minor_ticks.append(DIAL + mid_radial * 42.5)
            minor_ticks.append(DIAL + mid_radial * 48.0)
    draw_multiline(major_ticks, BRASS_HI, 2.6)
    draw_multiline(minor_ticks, OXIDE, 1.6)
    # Tapered forged needle with brass counterweight tail and stepped central pinion cap.
    draw_line(DIAL + Vector2(-14.0, 14.0), DIAL + Vector2(24.0, -32.0), SHADOW, 5.5)
    draw_line(DIAL + Vector2(-13.0, 13.0), DIAL + Vector2(23.0, -31.0), BRASS_HI, 2.6)
    draw_circle(DIAL + Vector2(-12.0, 12.0), 3.6, BRASS_DARK)
    draw_circle(DIAL, 7.5, SHADOW)
    draw_circle(DIAL, 5.0, BRASS)
    draw_circle(DIAL, 2.0, BRASS_HI)


func _shade(points: PackedVector2Array, color: Color) -> void:
    var middle := (points[0] + points[1] + points[2] + points[3]) * 0.25
    var ink := PackedColorArray([color, color, Color(color, 0), Color(color, 0), color])
    for index in 4:
        var next := (index + 1) % 4
        draw_polygon(PackedVector2Array([middle, points[index], points[next]]),
            PackedColorArray([ink[4], ink[index], ink[next]]))
