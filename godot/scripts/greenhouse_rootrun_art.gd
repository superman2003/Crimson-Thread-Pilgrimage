extends Node2D
## Decorative root beds under the authored floor, east-side canopy break,
## and tree_crown layered glasshouse steel ribs with gentle branch-ledge flex
## cues (pure visual, zero collision change, strictly respects reduced motion).
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const REGION := "demo_ch04_broken_string_greenhouse"
const TERRAIN := "terrain_garden_floor_0_0"
const BEDS := [Vector2(1400, 1880), Vector2(2460, 2920), Vector2(3530, 4020)]
const BRANCH_LEDGE_IDS := [&"crown_up_a", &"crown_up_b", &"crown_up_c",
    &"crown_up_d", &"crown_up_e", &"crown_up_f"]
const HUMUS := Color(0.14, 0.17, 0.13, 0.91)
const BARK := Color(0.37, 0.33, 0.20, 0.79)
const FIBER := Color(0.49, 0.47, 0.28, 0.53)
const LEAF_TIP := Color(0.55, 0.69, 0.42, 0.76)
const SAP_SPEC := Color(0.76, 0.86, 0.58, 0.64)
const GLASS_FAR := Color(0.24, 0.36, 0.30, 0.30)
const GLASS_PANE := Color(0.56, 0.69, 0.53, 0.09)
const STEEL_MID := Color(0.11, 0.19, 0.16, 0.64)
const STEEL_DEW := Color(0.46, 0.63, 0.51, 0.44)
var surface := PackedVector2Array()


## Layered conservatory glass-and-steel vault frames behind tree_crown:
## far translucent mullions vs. mid-depth dark steel arches and purlins.
class TreeCrownGlasshouse extends Node2D:
    var room_rect := Rect2()

    func _draw() -> void:
        if not room_rect.has_area():
            return
        var left := room_rect.position.x + 20.0
        var right := room_rect.end.x - 16.0
        var top := room_rect.position.y + 12.0
        var bottom := room_rect.end.y - 24.0
        # Layer 1 (far): soft skylight pane wash and closely spaced thin conservatory mullions.
        var far_step := 108.0
        var x := left + 26.0
        while x < right - 24.0:
            var pane := PackedVector2Array([
                Vector2(x, top + 28.0), Vector2(x + 76.0, top + 12.0),
                Vector2(x + 76.0, bottom - 120.0), Vector2(x, bottom - 96.0)
            ])
            draw_polygon(pane, PackedColorArray([
                GLASS_PANE, Color(GLASS_PANE, 0.04), Color(GLASS_PANE, 0.0), Color(GLASS_PANE, 0.0)
            ]))
            draw_line(Vector2(x, top + 20.0), Vector2(x, bottom - 38.0), GLASS_FAR, 2.2, true)
            x += far_step
        for far_y: float in [top + 110.0, top + 280.0, top + 455.0]:
            draw_line(Vector2(left + 12.0, far_y), Vector2(right - 12.0, far_y), Color(GLASS_FAR, 0.24), 2.0, true)

        # Layer 2 (mid-depth): wider, darker arched iron ribs, horizontal purlins, and knee-braces.
        for rib_x: float in [left + 130.0, left + 455.0, left + 785.0]:
            draw_line(Vector2(rib_x, top + 4.0), Vector2(rib_x, bottom), STEEL_MID, 12.0, true)
            draw_line(Vector2(rib_x - 4.0, top + 4.0), Vector2(rib_x - 4.0, bottom), STEEL_DEW, 1.8, true)
            # Arched conservatory vault ribs springing from each vertical steel pier.
            for dir: float in [-1.0, 1.0]:
                var arch := PackedVector2Array([
                    Vector2(rib_x, top + 175.0),
                    Vector2(rib_x + dir * 42.0, top + 92.0),
                    Vector2(rib_x + dir * 112.0, top + 36.0),
                    Vector2(rib_x + dir * 165.0, top + 18.0)
                ])
                draw_polyline(arch, STEEL_MID, 7.5, true)
                draw_polyline(arch, Color(STEEL_DEW, 0.34), 1.6, true)
                # Riveted mid-height knee-brace ties.
                draw_line(Vector2(rib_x, top + 430.0), Vector2(rib_x + dir * 68.0, top + 365.0), Color(STEEL_MID, 0.72), 4.5, true)
        for purlin_y: float in [top + 185.0, top + 365.0, top + 550.0]:
            draw_line(Vector2(left, purlin_y), Vector2(right, purlin_y), Color(STEEL_MID, 0.56), 5.0, true)
            draw_line(Vector2(left, purlin_y - 2.0), Vector2(right, purlin_y - 2.0), Color(STEEL_DEW, 0.32), 1.4, true)


## Organic branch-ledge underside tendrils with subtle visual load dip when
## the player stands on crown_up_a..f. Zero collision change; respects reduced motion.
class TreeCrownBranchFlex extends Node2D:
    var branches: Array[Rect2] = []
    var flex: PackedFloat32Array = PackedFloat32Array()
    var clock := MOTION.new()

    func _process(delta: float) -> void:
        if branches.is_empty():
            return
        if not clock.step(self, delta):
            return
        var host := LEVEL_HOST.of(self)
        var player: Node2D = host.get("player") as Node2D if is_instance_valid(host) else null
        var on_floor := false
        var foot := Vector2.ZERO
        if is_instance_valid(player) and player.has_method("is_on_floor"):
            on_floor = bool(player.call("is_on_floor"))
            foot = player.global_position
        var changed := false
        for i in branches.size():
            var rect: Rect2 = branches[i]
            var pressed := on_floor and foot.x >= rect.position.x - 8.0 and foot.x <= rect.end.x + 8.0 \
                and absf(foot.y - rect.position.y) <= 18.0
            var target := 1.0 if pressed else 0.0
            var rate := 8.5 if pressed else 5.0
            var next_val := move_toward(flex[i], target, minf(delta, 0.1) * rate)
            if not is_equal_approx(next_val, flex[i]):
                flex[i] = next_val
                changed = true
        if changed:
            queue_redraw()

    func _draw() -> void:
        for i in branches.size():
            var rect: Rect2 = branches[i]
            var load_t := flex[i] if i < flex.size() else 0.0
            var dip := 3.2 * load_t
            var left := rect.position - global_position
            var right := Vector2(rect.end.x, rect.position.y) - global_position
            var mid_x := (left.x + right.x) * 0.5
            var y_base := left.y + rect.size.y * 0.55
            # Elastic vine-branch underside arc bowing subtly under load.
            var bow := PackedVector2Array([
                Vector2(left.x + 4.0, y_base),
                Vector2(lerpf(left.x, mid_x, 0.5), y_base + 5.5 + dip * 0.72),
                Vector2(mid_x, y_base + 7.5 + dip),
                Vector2(lerpf(mid_x, right.x, 0.5), y_base + 5.5 + dip * 0.72),
                Vector2(right.x - 4.0, y_base)
            ])
            draw_polyline(bow, HUMUS, 5.5, true)
            draw_polyline(bow, BARK, 2.8, true)
            if load_t > 0.05:
                draw_line(Vector2(mid_x - 24.0, y_base + 4.0 + dip * 0.8),
                    Vector2(mid_x + 24.0, y_base + 4.0 + dip * 0.8),
                    Color(SAP_SPEC, 0.55 * load_t), 1.8, true)
            # Paired branch-tip leaf sprigs that droop subtly when stepped on.
            for side: float in [-1.0, 1.0]:
                var anchor := Vector2(left.x + 12.0, y_base + 2.0) if side < 0.0 else Vector2(right.x - 12.0, y_base + 2.0)
                var droop := Vector2(side * 10.0, 5.0 + dip * 0.9)
                draw_line(anchor, anchor + droop, FIBER, 1.8, true)
                draw_colored_polygon(PackedVector2Array([
                    anchor + droop * 0.4,
                    anchor + droop + Vector2(side * 6.0, -2.0 + dip * 0.35),
                    anchor + droop + Vector2(side * 2.0, 5.5 + dip * 0.45)
                ]), LEAF_TIP)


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
            break
        var roots := new()
        roots.name = "SouthRootBeds"
        roots.surface = points
        roots.z_index = -4
        terrain.add_child(roots)
        var opening := new()
        opening.name = "SouthRootCanopyBreak"
        opening.z_index = -83
        backdrop.add_child(opening)
        break
    for room in chapter.get("map_rooms", []):
        if String(room.get("id", "")) != "tree_crown":
            continue
        var box: Array = room.get("layout_rect", [])
        if box.size() == 4:
            var glass := TreeCrownGlasshouse.new()
            glass.name = "TreeCrownGlasshouseDepth"
            glass.room_rect = Rect2(float(box[0]), float(box[1]), float(box[2]), float(box[3]))
            glass.z_index = -82
            backdrop.add_child(glass)
            var branch_rects: Array[Rect2] = []
            for platform in chapter.get("platforms", []):
                if StringName(platform.get("id", "")) not in BRANCH_LEDGE_IDS:
                    continue
                var pr: Array = platform.get("rect", [])
                if pr.size() == 4:
                    branch_rects.append(Rect2(float(pr[0]), float(pr[1]), float(pr[2]), float(pr[3])))
            if not branch_rects.is_empty():
                var flex_node := TreeCrownBranchFlex.new()
                flex_node.name = "TreeCrownBranchFlex"
                flex_node.position = Vector2(float(box[0]) + float(box[2]) * 0.65, float(box[1]) + float(box[3]) * 0.55)
                flex_node.branches = branch_rects
                flex_node.flex.resize(branch_rects.size())
                flex_node.z_index = -1
                terrain.add_child(flex_node)
        break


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
