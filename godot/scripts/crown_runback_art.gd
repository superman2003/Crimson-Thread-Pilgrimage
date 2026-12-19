extends Node2D
## Non-interactive Ch6 Crown silhouettes anchored to the runback lamp, boss gate,
## and the vertical arch-rib cadence of core_shaft and crown_ribs.
const REGION := "demo_ch06_silent_crown_core"
const LAMP := "save_late_runback"
const VAULT_INK := Color(0.06, 0.075, 0.13, 0.46)
const ARCH_FAR := Color(0.20, 0.25, 0.36, 0.34)
const ARCH_BONE := Color(0.58, 0.64, 0.76, 0.44)
const RIB_BONE := Color(0.68, 0.73, 0.82, 0.46)
const RIB_RECESS := Color(0.32, 0.37, 0.48, 0.30)
const GILT_BONE := Color(0.84, 0.74, 0.48, 0.56)
const GILT_DIM := Color(0.66, 0.56, 0.36, 0.36)
const CRIMSON_AXIS := Color(0.70, 0.22, 0.28, 0.40)
const BRONZE_DARK := Color(0.24, 0.18, 0.16, 0.90)
const BRONZE_RIM := Color(0.62, 0.45, 0.30, 0.84)
const VOTIVE_CRIMSON := Color(0.88, 0.26, 0.30, 0.88)
const VOTIVE_CORE := Color(1.00, 0.82, 0.56, 0.90)
var anchors: Dictionary = {}
var arch_rooms: Dictionary = {}


static func attach(backdrop: Node2D, chapter: Dictionary) -> void:
    if String(chapter.get("id", "")) != REGION:
        return
    var art := new()
    art.name = "CrownRunbackLandmarks"
    art.z_index = -82
    art.set_process(false)
    for rest in chapter.get("save_points", []):
        if rest.get("id") == LAMP:
            art.anchors[LAMP] = point(rest)
    for gate in chapter.get("interactives", []):
        if gate.get("kind") == "boss_gate":
            art.anchors["boss_gate"] = point(gate)
            break
    for room in chapter.get("map_rooms", []):
        var rid := String(room.get("id", ""))
        var box: Array = room.get("layout_rect", [])
        if (rid == "core_shaft" or rid == "crown_ribs") and box.size() == 4:
            art.arch_rooms[rid] = Rect2(float(box[0]), float(box[1]), float(box[2]), float(box[3]))
    backdrop.add_child(art)


static func point(record: Dictionary) -> Vector2:
    var p: Array = record.get("position", [0, 0])
    return Vector2(p[0], p[1])


func _draw() -> void:
    if anchors.has(LAMP):
        _lamp(anchors[LAMP])
    if anchors.has("boss_gate"):
        _door(anchors["boss_gate"])
    if arch_rooms.has("core_shaft"):
        _draw_core_shaft(arch_rooms["core_shaft"])
    if arch_rooms.has("crown_ribs"):
        _draw_crown_ribs(arch_rooms["crown_ribs"])


func _draw_core_shaft(rect: Rect2) -> void:
    var cx := rect.get_center().x
    var half_w := rect.size.x * 0.46
    var top_y := rect.position.y + 30.0
    var bot_y := rect.end.y - 24.0
    # Twin distant shaft piers and a razor-thin vertical crimson thread marking the core axis.
    for side: float in [-1.0, 1.0]:
        draw_line(Vector2(cx + side * (half_w - 8.0), top_y), Vector2(cx + side * (half_w - 8.0), bot_y),
            VAULT_INK, 14.0)
        draw_line(Vector2(cx + side * (half_w - 14.0), top_y), Vector2(cx + side * (half_w - 14.0), bot_y),
            ARCH_FAR, 1.8)
    draw_line(Vector2(cx, top_y + 12.0), Vector2(cx, bot_y - 12.0), CRIMSON_AXIS, 1.5)
    # Six repeating bone-and-gilt cathedral triforium arch bays give clear vertical descent rhythm.
    var bay_count := 6
    var bay_step := (bot_y - top_y - 40.0) / float(bay_count)
    for index in bay_count:
        var spring_y := top_y + 72.0 + index * bay_step
        var apex_y := spring_y - 54.0
        # Recessed far arch echo & gothic triforium twin-lancet tracery behind the primary bone rib.
        var far_span := half_w * 0.68
        draw_polyline(PackedVector2Array([
            Vector2(cx - far_span, spring_y + 18.0),
            Vector2(cx - far_span * 0.72, spring_y - 16.0),
            Vector2(cx, apex_y + 14.0),
            Vector2(cx + far_span * 0.72, spring_y - 16.0),
            Vector2(cx + far_span, spring_y + 18.0)
        ]), ARCH_FAR, 2.2)
        # Triforium sill band, twin pointed sub-arches, and gilt spandrel oculus medallions.
        draw_line(Vector2(cx - far_span, spring_y + 18.0), Vector2(cx + far_span, spring_y + 18.0), Color(GILT_DIM, 0.28), 1.6)
        for side: float in [-1.0, 1.0]:
            var l_mid := cx + side * (far_span * 0.48)
            draw_polyline(PackedVector2Array([
                Vector2(cx + side * 6.0, spring_y + 17.0),
                Vector2(l_mid - side * 12.0, spring_y - 6.0),
                Vector2(l_mid, spring_y - 22.0),
                Vector2(l_mid + side * 14.0, spring_y - 6.0),
                Vector2(cx + side * (far_span - 4.0), spring_y + 17.0)
            ]), Color(GILT_DIM, 0.42), 1.5)
            var oc_pt := Vector2(cx + side * (half_w * 0.66), apex_y + 14.0)
            draw_arc(oc_pt, 10.5, 0.0, TAU, 16, GILT_DIM, 1.6)
            draw_circle(oc_pt, 2.2, Color(GILT_BONE, 0.50))
            # Carved bone-and-gilt pier capital corbel at arch springline.
            var pier_x := cx + side * (half_w - 8.0)
            draw_rect(Rect2(pier_x - 8.0, spring_y + 24.0, 16.0, 7.0), VAULT_INK)
            draw_line(Vector2(pier_x - 9.0, spring_y + 24.0), Vector2(pier_x + 9.0, spring_y + 24.0), GILT_BONE, 1.6)
        # Primary bone-white pointed crown arch with dark vault backing and gilt-lozenge keystone.
        var outer_arch := PackedVector2Array([
            Vector2(cx - half_w + 6.0, spring_y + 34.0),
            Vector2(cx - half_w * 0.80, spring_y - 10.0),
            Vector2(cx - half_w * 0.38, apex_y + 14.0),
            Vector2(cx, apex_y),
            Vector2(cx + half_w * 0.38, apex_y + 14.0),
            Vector2(cx + half_w * 0.80, spring_y - 10.0),
            Vector2(cx + half_w - 6.0, spring_y + 34.0)
        ])
        draw_polyline(outer_arch, VAULT_INK, 7.0)
        draw_polyline(outer_arch, ARCH_BONE, 2.4)
        draw_colored_polygon(PackedVector2Array([
            Vector2(cx, apex_y - 7.0), Vector2(cx + 5.5, apex_y + 3.0),
            Vector2(cx, apex_y + 12.0), Vector2(cx - 5.5, apex_y + 3.0)
        ]), Color(ARCH_BONE, 0.62))
        draw_circle(Vector2(cx, apex_y + 3.0), 2.2, GILT_BONE)


func _draw_crown_ribs(rect: Rect2) -> void:
    var cx := rect.get_center().x
    var half_w := rect.size.x * 0.47
    var top_y := rect.position.y + 36.0
    var bot_y := rect.end.y - 18.0
    # Twin fluted vertical spine rails framing the ascending crown-rib chimney.
    for side: float in [-1.0, 1.0]:
        var wall_x := cx + side * (half_w - 6.0)
        draw_line(Vector2(wall_x, top_y), Vector2(wall_x, bot_y), VAULT_INK, 12.0)
        draw_line(Vector2(wall_x - side * 12.0, top_y + 14.0), Vector2(wall_x - side * 12.0, bot_y - 14.0),
            RIB_RECESS, 2.0)
    # Seven ascending stepped bone-and-gilt rib-vault arches aligned to rib_r1..rib_r7 cadence.
    var rib_count := 7
    var step := (bot_y - top_y - 54.0) / float(rib_count)
    for index in rib_count:
        var y := bot_y - 36.0 - index * step
        var primary := (index % 2) == 0
        var span := half_w - (4.0 if primary else 26.0)
        var crown_rise := 56.0 if primary else 42.0
        var rib_color := RIB_BONE if primary else RIB_RECESS
        var arch := PackedVector2Array([
            Vector2(cx - span, y + 26.0),
            Vector2(cx - span * 0.78, y - 14.0),
            Vector2(cx - span * 0.34, y - crown_rise + 14.0),
            Vector2(cx, y - crown_rise),
            Vector2(cx + span * 0.34, y - crown_rise + 14.0),
            Vector2(cx + span * 0.78, y - 14.0),
            Vector2(cx + span, y + 26.0)
        ])
        if primary:
            draw_polyline(arch, VAULT_INK, 6.5)
            # Cathedral groin-rib tierceron struts & gilt triforium rose bosses on primary vault bays.
            for side: float in [-1.0, 1.0]:
                draw_line(Vector2(cx + side * span, y + 26.0),
                    Vector2(cx + side * span * 0.34, y - crown_rise + 14.0), Color(GILT_DIM, 0.34), 1.6)
                draw_arc(Vector2(cx + side * span * 0.62, y - crown_rise * 0.42), 8.0, 0.0, TAU, 14,
                    Color(GILT_DIM, 0.36), 1.4)
                draw_rect(Rect2(cx + side * (span - 4.0) - 5.0, y + 20.0, 10.0, 6.0), GILT_DIM)
        draw_polyline(arch, rib_color, 2.5 if primary else 1.8)
        # Crimson-and-gilt suture clasp at each ascending rib keystone.
        draw_line(Vector2(cx, y - crown_rise - 7.0), Vector2(cx, y - crown_rise + 8.0),
            CRIMSON_AXIS, 1.8 if primary else 1.3)
        if primary:
            draw_circle(Vector2(cx, y - crown_rise), 2.8, GILT_BONE)


func _lamp(at: Vector2) -> void:
    # Ornate wrought-bronze sanctuary lantern cage & crimson votive filament at save_late_runback.
    var tint := Color(0.72, 0.43, 0.24, 0.30)
    _fade(at + Vector2(0, -3), Vector2(96, 79), tint)
    var socket := PackedVector2Array([at + Vector2(-28, 33), at + Vector2(-23, 1),
        at + Vector2(-12, -19), at + Vector2(0, -25), at + Vector2(12, -19),
        at + Vector2(23, 1), at + Vector2(28, 33)])
    draw_colored_polygon(socket, Color(0.14, 0.12, 0.17, 0.84))
    draw_polyline(socket, BRONZE_RIM, 2.4)
    # Stepped cast-bronze plinth, finial steeple ring, and wrought lantern cage mullions.
    draw_rect(Rect2(at.x - 26.0, at.y + 24.0, 52.0, 8.0), BRONZE_DARK)
    draw_line(at + Vector2(-24, 24), at + Vector2(24, 24), BRONZE_RIM, 2.4)
    draw_arc(at + Vector2(0.0, -31.0), 4.8, 0.0, TAU, 14, BRONZE_RIM, 1.8)
    draw_line(at + Vector2(0.0, -25.0), at + Vector2(0.0, -27.0), BRONZE_RIM, 2.0)
    var cage := PackedVector2Array([
        at + Vector2(-15.0, 23.0), at + Vector2(-12.0, -10.0),
        at + Vector2(15.0, 23.0), at + Vector2(12.0, -10.0),
        at + Vector2(-18.0, 8.0), at + Vector2(18.0, 8.0),
        at + Vector2(-15.0, -8.0), at + Vector2(15.0, -8.0)
    ])
    draw_multiline(cage, BRONZE_RIM, 1.8)
    # Faceted crimson votive filament suspended inside the sanctuary lantern cage.
    draw_colored_polygon(PackedVector2Array([
        at + Vector2(0.0, -15.0), at + Vector2(5.5, -4.0),
        at + Vector2(0.0, 6.0), at + Vector2(-5.5, -4.0)
    ]), VOTIVE_CRIMSON)
    draw_line(at + Vector2(0.0, -18.0), at + Vector2(0.0, -14.0), GILT_BONE, 1.4)
    draw_circle(at + Vector2(0.0, -4.0), 3.4, VOTIVE_CORE)


func _door(at: Vector2) -> void:
    # Monumental cathedral surround & ceremonial tuning-fork arch tympanum framing the boss gate.
    var ink := Color(0.084, 0.097, 0.16, 0.78)
    var silver := Color(0.40, 0.45, 0.56, 0.58)
    var frame := PackedVector2Array([at + Vector2(-112, 47), at + Vector2(-91, -135),
        at + Vector2(-62, -198), at + Vector2(0, -245), at + Vector2(62, -198),
        at + Vector2(91, -135), at + Vector2(112, 47)])
    draw_colored_polygon(frame, ink)
    draw_polyline(frame, silver, 3.3)
    # Recessed inner gothic archivolt molding & fluted colonnette jambs with capitals.
    var inner_arch := PackedVector2Array([
        at + Vector2(-82, -126), at + Vector2(-54, -186),
        at + Vector2(0, -228), at + Vector2(54, -186), at + Vector2(82, -126)
    ])
    draw_polyline(inner_arch, Color(GILT_BONE, 0.46), 2.0)
    draw_line(at + Vector2(-86, -126), at + Vector2(86, -126), silver, 2.6)
    draw_line(at + Vector2(-82, -122), at + Vector2(82, -122), GILT_DIM, 1.6)
    for side in [-1, 1]:
        var direction := float(side)
        draw_polyline(PackedVector2Array([at + Vector2(direction * 72, 26),
            at + Vector2(direction * 68, -120), at + Vector2(direction * 37, -178)]),
            Color(silver, 0.35), 2.0)
        draw_rect(Rect2(at.x + direction * 78.0 - 9.0, at.y - 134.0, 18.0, 8.0), Color(silver, 0.42))
        draw_rect(Rect2(at.x + direction * 84.0 - 11.0, at.y + 30.0, 22.0, 10.0), Color(silver, 0.36))
    # Ceremonial tuning-fork arch tympanum: concentric acoustic rose arcs & resonant twin-prong crest.
    var tymp := at + Vector2(0.0, -166.0)
    draw_arc(tymp, 34.0, PI * 1.05, PI * 1.95, 24, Color(silver, 0.46), 1.8)
    draw_arc(tymp, 23.0, PI * 1.08, PI * 1.92, 20, GILT_DIM, 1.5)
    draw_arc(tymp + Vector2(-42.0, 18.0), 10.0, 0.0, TAU, 14, Color(silver, 0.36), 1.4)
    draw_arc(tymp + Vector2(42.0, 18.0), 10.0, 0.0, TAU, 14, Color(silver, 0.36), 1.4)
    # Central bone-and-gilt ceremonial tuning-fork crest anchored on the transom lintel.
    draw_line(at + Vector2(0.0, -126.0), at + Vector2(0.0, -158.0), GILT_BONE, 3.0)
    draw_polyline(PackedVector2Array([
        at + Vector2(-13.0, -206.0), at + Vector2(-13.0, -168.0),
        at + Vector2(0.0, -156.0),
        at + Vector2(13.0, -168.0), at + Vector2(13.0, -206.0)
    ]), GILT_BONE, 2.8)
    draw_line(at + Vector2(-7.0, -192.0), at + Vector2(-7.0, -168.0), Color(silver, 0.62), 1.4)
    draw_line(at + Vector2(7.0, -192.0), at + Vector2(7.0, -168.0), Color(silver, 0.62), 1.4)
    draw_line(at + Vector2(0.0, -226.0), at + Vector2(0.0, -158.0), CRIMSON_AXIS, 1.6)
    draw_circle(at + Vector2(0.0, -156.0), 3.4, VOTIVE_CRIMSON)
    draw_circle(at + Vector2(0.0, -238.0), 3.2, GILT_BONE)


func _fade(center: Vector2, extent: Vector2, shade: Color) -> void:
    var rim := PackedVector2Array([center + Vector2(-extent.x, 0),
        center + Vector2(-0.66 * extent.x, -0.7 * extent.y), center + Vector2(0, -extent.y),
        center + Vector2(0.66 * extent.x, -0.7 * extent.y), center + Vector2(extent.x, 0),
        center + Vector2(0.57 * extent.x, 0.57 * extent.y), center + Vector2(-0.57 * extent.x, 0.57 * extent.y)])
    for i in rim.size():
        draw_polygon(PackedVector2Array([center, rim[i], rim[(i + 1) % rim.size()]]),
            PackedColorArray([shade, Color(shade, 0), Color(shade, 0)]))
