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
const BARK_DEEP := Color(0.16, 0.14, 0.09, 0.90)
const BARK_RIDGE := Color(0.56, 0.49, 0.30, 0.74)
const FIBER := Color(0.49, 0.47, 0.28, 0.53)
const LEAF_TIP := Color(0.55, 0.69, 0.42, 0.76)
const LEAF_VEIN := Color(0.75, 0.86, 0.60, 0.70)
const SAP_SPEC := Color(0.76, 0.86, 0.58, 0.64)
const AMBER_RESIN := Color(0.92, 0.62, 0.22, 0.86)
const AMBER_SPEC := Color(1.00, 0.86, 0.54, 0.90)
const AMBER_HALO := Color(0.86, 0.54, 0.18, 0.22)
const GLASS_FAR := Color(0.24, 0.36, 0.30, 0.30)
const GLASS_PANE := Color(0.56, 0.69, 0.53, 0.09)
const GLASS_DEW := Color(0.84, 0.94, 0.86, 0.62)
const STEEL_MID := Color(0.11, 0.19, 0.16, 0.64)
const STEEL_DEW := Color(0.46, 0.63, 0.51, 0.44)
const RIVET_BRONZE := Color(0.64, 0.56, 0.38, 0.66)
var surface := PackedVector2Array()


## Layered conservatory glass-and-steel vault frames behind tree_crown:
## far translucent mullions vs. mid-depth dark steel arches, rivets, and purlins.
class TreeCrownGlasshouse extends Node2D:
    var room_rect := Rect2()

    func _draw() -> void:
        if not room_rect.has_area():
            return
        var left := room_rect.position.x + 20.0
        var right := room_rect.end.x - 16.0
        var top := room_rect.position.y + 12.0
        var bottom := room_rect.end.y - 24.0
        # Layer 1 (far): soft skylight pane wash, thin conservatory mullions, and cracked-pane highlights.
        var far_step := 108.0
        var x := left + 26.0
        var mullion_lines := PackedVector2Array()
        var crack_lines := PackedVector2Array()
        var pane_idx := 0
        while x < right - 24.0:
            var pane := PackedVector2Array([
                Vector2(x, top + 28.0), Vector2(x + 76.0, top + 12.0),
                Vector2(x + 76.0, bottom - 120.0), Vector2(x, bottom - 96.0)
            ])
            draw_polygon(pane, PackedColorArray([
                GLASS_PANE, Color(GLASS_PANE, 0.04), Color(GLASS_PANE, 0.0), Color(GLASS_PANE, 0.0)
            ]))
            mullion_lines.append(Vector2(x, top + 20.0))
            mullion_lines.append(Vector2(x, bottom - 38.0))
            if pane_idx % 3 == 1:
                var cy := top + 145.0 + float(pane_idx % 2) * 85.0
                crack_lines.append(Vector2(x + 6.0, cy))
                crack_lines.append(Vector2(x + 34.0, cy + 28.0))
                crack_lines.append(Vector2(x + 34.0, cy + 28.0))
                crack_lines.append(Vector2(x + 66.0, cy + 16.0))
                draw_circle(Vector2(x + 34.0, cy + 28.0), 2.0, Color(GLASS_DEW, 0.45))
            x += far_step
            pane_idx += 1
        draw_multiline(mullion_lines, GLASS_FAR, 2.2)
        if not crack_lines.is_empty():
            draw_multiline(crack_lines, Color(GLASS_DEW, 0.28), 1.4)
        var far_horz := PackedVector2Array()
        for far_y: float in [top + 110.0, top + 280.0, top + 455.0]:
            far_horz.append(Vector2(left + 12.0, far_y))
            far_horz.append(Vector2(right - 12.0, far_y))
        draw_multiline(far_horz, Color(GLASS_FAR, 0.24), 2.0)

        # Layer 2 (mid-depth): arched steel ribs with rivet rows, Victorian spandrel rings, and purlins.
        for rib_x: float in [left + 130.0, left + 455.0, left + 785.0]:
            draw_line(Vector2(rib_x, top + 4.0), Vector2(rib_x, bottom), STEEL_MID, 12.0)
            draw_line(Vector2(rib_x - 4.0, top + 4.0), Vector2(rib_x - 4.0, bottom), STEEL_DEW, 1.8)
            var r_y := top + 36.0
            while r_y < bottom - 28.0:
                draw_rect(Rect2(rib_x - 2.0, r_y - 1.5, 4.0, 3.0), Color(RIVET_BRONZE, 0.50))
                r_y += 68.0
            # Arched conservatory vault ribs springing from each vertical steel pier.
            for dir: float in [-1.0, 1.0]:
                var arch := PackedVector2Array([
                    Vector2(rib_x, top + 175.0),
                    Vector2(rib_x + dir * 42.0, top + 92.0),
                    Vector2(rib_x + dir * 112.0, top + 36.0),
                    Vector2(rib_x + dir * 165.0, top + 18.0)
                ])
                draw_polyline(arch, STEEL_MID, 7.5)
                draw_polyline(arch, Color(STEEL_DEW, 0.34), 1.6)
                # Rivets along the arched steel rib flange and Victorian filigree spandrel ring.
                for r_pt: Vector2 in [arch[1], arch[2]]:
                    draw_circle(r_pt, 2.2, RIVET_BRONZE)
                draw_arc(Vector2(rib_x + dir * 32.0, top + 64.0), 14.0, 0.0, TAU, 16, Color(STEEL_DEW, 0.30), 1.8)
                draw_arc(Vector2(rib_x + dir * 70.0, top + 38.0), 9.0, 0.0, TAU, 14, Color(STEEL_DEW, 0.24), 1.4)
                # Riveted mid-height knee-brace ties & triangular gusset web.
                draw_line(Vector2(rib_x, top + 430.0), Vector2(rib_x + dir * 68.0, top + 365.0), Color(STEEL_MID, 0.72), 4.5)
                draw_arc(Vector2(rib_x + dir * 24.0, top + 386.0), 9.5, 0.0, TAU, 14, Color(STEEL_DEW, 0.26), 1.4)
        for purlin_y: float in [top + 185.0, top + 365.0, top + 550.0]:
            draw_line(Vector2(left, purlin_y), Vector2(right, purlin_y), Color(STEEL_MID, 0.56), 5.0)
            draw_line(Vector2(left, purlin_y - 2.0), Vector2(right, purlin_y - 2.0), Color(STEEL_DEW, 0.32), 1.4)
            for rib_x: float in [left + 130.0, left + 455.0, left + 785.0]:
                draw_rect(Rect2(rib_x - 10.0, purlin_y - 5.0, 20.0, 10.0), Color(STEEL_MID, 0.78))
                draw_circle(Vector2(rib_x - 5.5, purlin_y), 1.5, RIVET_BRONZE)
                draw_circle(Vector2(rib_x + 5.5, purlin_y), 1.5, RIVET_BRONZE)


## Organic branch-ledge underside tendrils with subtle visual load dip when
## the player stands on an individual crown_up_a..f ledge. Mounted per platform
## in local coordinates so DecorativeMotion's viewport culling tracks each ledge
## independently across the 546px shaft. Zero collision change; respects reduced motion.
class TreeCrownBranchFlex extends Node2D:
    var branch_id := &""
    var branch_size := Vector2.ZERO
    var flex := 0.0
    var elapsed := 0.0
    var clock := MOTION.new()
    var _last_motion_enabled := true

    func _ready() -> void:
        _last_motion_enabled = MOTION.enabled

    func configure(id: StringName, rect: Rect2) -> void:
        branch_id = id
        branch_size = rect.size
        position = rect.get_center()
        flex = 0.0
        elapsed = 0.0
        _last_motion_enabled = MOTION.enabled
        set_meta("branch_id", String(id))
        queue_redraw()

    func _process(delta: float) -> void:
        if branch_size.x <= 0.0 or branch_size.y <= 0.0:
            return
        var motion_on := MOTION.enabled
        if motion_on != _last_motion_enabled:
            _last_motion_enabled = motion_on
            queue_redraw()
        if not motion_on:
            clock.redraw_clock = 0.0
            return
        if not clock.step(self, delta):
            return
        var step_dt := maxf(clock.elapsed - elapsed, 0.0)
        elapsed = clock.elapsed
        var host := LEVEL_HOST.of(self)
        var player: Node2D = host.get("player") as Node2D if is_instance_valid(host) else null
        var on_floor := false
        var local_foot := Vector2.ZERO
        if is_instance_valid(player) and player.has_method("is_on_floor"):
            on_floor = bool(player.call("is_on_floor"))
            local_foot = to_local(player.global_position)
        var half := branch_size * 0.5
        var pressed := on_floor and local_foot.x >= -half.x - 14.0 and local_foot.x <= half.x + 14.0 \
            and absf(local_foot.y - (-half.y)) <= 14.0
        var target := 1.0 if pressed else 0.0
        var rate := 8.5 if pressed else 5.0
        var next_val := move_toward(flex, target, minf(step_dt, 0.1) * rate)
        if not is_equal_approx(next_val, flex):
            flex = next_val
            queue_redraw()

    func _draw() -> void:
        if branch_size.x <= 0.0 or branch_size.y <= 0.0:
            return
        var half := branch_size * 0.5
        var left_x := -half.x
        var right_x := half.x
        var y_base := -half.y + branch_size.y * 0.55
        var dip := 3.2 * flex
        # Elastic ironwood vine-branch underside arc bowing subtly under load.
        var bow := PackedVector2Array([
            Vector2(left_x + 4.0, y_base),
            Vector2(left_x * 0.5, y_base + 5.5 + dip * 0.72),
            Vector2(0.0, y_base + 7.5 + dip),
            Vector2(right_x * 0.5, y_base + 5.5 + dip * 0.72),
            Vector2(right_x - 4.0, y_base)
        ])
        draw_polyline(bow, HUMUS, 5.5)
        draw_polyline(bow, BARK, 2.8)
        draw_line(bow[1] + Vector2(0.0, -1.2), bow[3] + Vector2(0.0, -1.2), Color(BARK_RIDGE, 0.52), 1.3)
        # Subtle botanical leaf-node buds along the flexed ironwood bough.
        for side: float in [-1.0, 1.0]:
            var node_pt := Vector2(side * half.x * 0.44, y_base + 5.4 + dip * 0.72)
            draw_circle(node_pt, 2.6, BARK_DEEP)
            draw_circle(node_pt + Vector2(-0.5, -0.5), 1.5, AMBER_RESIN if flex > 0.05 else LEAF_TIP)
            draw_colored_polygon(PackedVector2Array([
                node_pt,
                node_pt + Vector2(side * 6.5, 4.5 + dip * 0.35),
                node_pt + Vector2(side * 2.0, 6.2 + dip * 0.40)
            ]), Color(LEAF_TIP, 0.72))
        if flex > 0.05:
            var sap_half := minf(24.0, maxf(8.0, half.x - 12.0))
            draw_line(Vector2(-sap_half, y_base + 4.0 + dip * 0.8),
                Vector2(sap_half, y_base + 4.0 + dip * 0.8),
                Color(SAP_SPEC, 0.55 * flex), 1.8)
        # Paired veined branch-tip leaf sprigs that droop subtly when stepped on.
        for side: float in [-1.0, 1.0]:
            var anchor := Vector2(left_x + 12.0, y_base + 2.0) if side < 0.0 else Vector2(right_x - 12.0, y_base + 2.0)
            var droop := Vector2(side * 10.0, 5.0 + dip * 0.9)
            draw_line(anchor, anchor + droop, FIBER, 1.8)
            var leaf_tip := anchor + droop + Vector2(side * 7.5, -1.5 + dip * 0.35)
            draw_colored_polygon(PackedVector2Array([
                anchor + droop * 0.35,
                leaf_tip,
                anchor + droop + Vector2(side * 2.0, 5.8 + dip * 0.45)
            ]), LEAF_TIP)
            draw_line(anchor + droop * 0.45, leaf_tip - Vector2(side * 1.5, 0.0), Color(LEAF_VEIN, 0.62), 1.2)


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
        roots.set_process(false)
        terrain.add_child(roots)
        var opening := new()
        opening.name = "SouthRootCanopyBreak"
        opening.z_index = -83
        opening.set_process(false)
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
            glass.set_process(false)
            backdrop.add_child(glass)
        for platform in chapter.get("platforms", []):
            var platform_id := StringName(platform.get("id", ""))
            if platform_id not in BRANCH_LEDGE_IDS:
                continue
            var pr: Array = platform.get("rect", [])
            if pr.size() != 4:
                continue
            var flex_node := TreeCrownBranchFlex.new()
            flex_node.name = "TreeCrownBranchFlex_" + String(platform_id)
            flex_node.z_index = -1
            flex_node.configure(platform_id, Rect2(float(pr[0]), float(pr[1]), float(pr[2]), float(pr[3])))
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


func _draw_amber_nodule(at: Vector2, radius: float) -> void:
    draw_circle(at, radius * 2.2, AMBER_HALO)
    draw_colored_polygon(PackedVector2Array([
        at + Vector2(0.0, -radius * 1.05),
        at + Vector2(radius * 0.92, -radius * 0.1),
        at + Vector2(radius * 0.65, radius * 0.95),
        at + Vector2(-radius * 0.65, radius * 0.95),
        at + Vector2(-radius * 0.92, -radius * 0.1)
    ]), AMBER_RESIN)
    draw_circle(at + Vector2(-radius * 0.25, -radius * 0.25), radius * 0.36, AMBER_SPEC)


func _draw_bed(start: float, finish: float) -> void:
    var upper := PackedVector2Array()
    var lower := PackedVector2Array()
    for i in range(25):
        var t := i / 24.0
        var x := lerpf(start, finish, t)
        var y := _y_at(x) + 7.0
        upper.append(Vector2(x, y))
        lower.append(Vector2(x, y + 1.0 + 26.0 * sin(t * PI)))
    for i in range(1, upper.size()):
        var opacity := 0.9 * sin((i - 0.5) / 24.0 * PI)
        draw_colored_polygon(PackedVector2Array([upper[i - 1], upper[i],
            lower[i], lower[i - 1]]), Color(HUMUS, opacity))
    # Gnarled interwoven ironwood roots with raised bark-ridge striations & amber-resin nodules.
    var ridges := PackedVector2Array()
    for j in range(4):
        var x := lerpf(start, finish, 0.16 + j * 0.21)
        var direction := -1.0 if j % 2 == 0 else 1.0
        var path := PackedVector2Array()
        var braid := PackedVector2Array()
        for i in range(7):
            var t := i / 6.0
            var u := x + direction * (32.0 * t + 12.0 * t * t)
            var base_y := _y_at(u) + 9.0 + 38.0 * t
            path.append(Vector2(u, base_y))
            braid.append(Vector2(u - direction * (5.0 * sin(t * PI * 2.0)), base_y + 3.5 * cos(t * PI)))
        for i in range(1, path.size()):
            var w := maxf(2.0, 6.8 - i)
            draw_line(path[i - 1], path[i], BARK_DEEP, w + 2.2)
            draw_line(path[i - 1], path[i], BARK, w)
            draw_line(braid[i - 1], braid[i], FIBER, maxf(1.4, w * 0.45))
            if i <= 4:
                ridges.append(path[i - 1] + Vector2(0.0, -1.2))
                ridges.append(path[i] + Vector2(direction * 1.5, -1.4))
        var tip := path[3] + Vector2(direction * 16.0, 2.0)
        draw_line(path[2], tip, BARK_RIDGE, 2.1)
        if j == 0 or j == 2 or j == 3:
            _draw_amber_nodule(path[2] + Vector2(direction * 3.0, 2.5), 3.4 if j == 2 else 2.8)
    if not ridges.is_empty():
        draw_multiline(ridges, Color(BARK_RIDGE, 0.66), 1.4)


func _draw_opening() -> void:
    # A soft parchment-green canopy break framed by wrought-iron Victorian conservatory filigree
    # and cracked-pane dew highlights (behind contact surfaces and actors; no pickup/lamp icon).
    var core := Vector2(4235, 2230)
    var rim := PackedVector2Array([Vector2(3995, 1995), Vector2(4170, 1950),
        Vector2(4445, 2020), Vector2(4575, 2370), Vector2(4370, 2470),
        Vector2(4080, 2390)])
    var shade := Color(0.65, 0.66, 0.37, 0.24)
    for i in rim.size():
        draw_polygon(PackedVector2Array([core, rim[i], rim[(i + 1) % rim.size()]]),
            PackedColorArray([shade, Color(shade, 0), Color(shade, 0)]))
    # Broken Victorian wrought-iron conservatory rib & arched mullion filigree framing the opening.
    var iron_arch := PackedVector2Array([
        Vector2(4022, 2368), Vector2(4036, 2180), Vector2(4098, 2036),
        Vector2(4216, 1972), Vector2(4364, 2012), Vector2(4462, 2128)
    ])
    draw_polyline(iron_arch, Color(STEEL_MID, 0.72), 6.5)
    draw_polyline(iron_arch, Color(STEEL_DEW, 0.42), 1.8)
    var filigree_ribs := PackedVector2Array([
        Vector2(4098, 2036), Vector2(4078, 2285),
        Vector2(4216, 1972), Vector2(4208, 2145),
        Vector2(4364, 2012), Vector2(4388, 2248),
        Vector2(4046, 2146), Vector2(4432, 2146)
    ])
    draw_multiline(filigree_ribs, Color(STEEL_MID, 0.56), 2.8)
    # Victorian wrought-iron filigree scrollwork rings & shattered skylight glass shards.
    for ring_pt: Vector2 in [Vector2(4142, 2042), Vector2(4286, 2030), Vector2(4396, 2096)]:
        draw_arc(ring_pt, 15.0, 0.0, TAU, 16, Color(STEEL_MID, 0.58), 2.0)
        draw_arc(ring_pt, 9.0, 0.0, TAU, 14, Color(STEEL_DEW, 0.34), 1.4)
    draw_colored_polygon(PackedVector2Array([
        Vector2(4098, 2036), Vector2(4188, 2054), Vector2(4152, 2138), Vector2(4086, 2128)
    ]), Color(GLASS_DEW, 0.14))
    draw_colored_polygon(PackedVector2Array([
        Vector2(4364, 2012), Vector2(4436, 2098), Vector2(4376, 2142), Vector2(4338, 2076)
    ]), Color(GLASS_DEW, 0.12))
    # Cracked-pane specular fracture lines & glistening dew beads along broken glass edges.
    draw_multiline(PackedVector2Array([
        Vector2(4188, 2054), Vector2(4152, 2138),
        Vector2(4152, 2138), Vector2(4116, 2106),
        Vector2(4376, 2142), Vector2(4338, 2076)
    ]), Color(GLASS_DEW, 0.44), 1.4)
    for dew: Vector2 in [Vector2(4152, 2142), Vector2(4208, 2148), Vector2(4376, 2145), Vector2(4116, 2110)]:
        draw_circle(dew, 2.5, GLASS_DEW)
        draw_circle(dew + Vector2(-0.6, -0.6), 1.1, AMBER_SPEC)
    var stem := PackedVector2Array([Vector2(4090, 1980), Vector2(4112, 2086),
        Vector2(4148, 2160), Vector2(4130, 2216)])
    draw_polyline(stem, Color(0.14, 0.22, 0.17, 0.75), 6.0)
    draw_colored_polygon(PackedVector2Array([Vector2(4143, 2179), Vector2(4107, 2148),
        Vector2(4087, 2155), Vector2(4116, 2181)]), Color(0.29, 0.38, 0.24, 0.56))
    draw_colored_polygon(PackedVector2Array([Vector2(4140, 2168), Vector2(4178, 2137),
        Vector2(4193, 2147), Vector2(4173, 2171)]), Color(0.39, 0.45, 0.28, 0.56))
