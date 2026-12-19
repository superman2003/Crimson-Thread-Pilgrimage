extends Node2D
## Authored archive cues: underlying stone bays, salt-white hidden-route
## reflection anchors in secret_nook / sealed_stacks, and small binding /
## reading-ledge bevel supports on the real treads. No new ledges or icons.
const REGION := "demo_ch03_saltwhite_archive"
const SHELVES := [&"atrium_shelf_a", &"atrium_shelf_b", &"atrium_shelf_c",
    &"atrium_shelf_d", &"atrium_shelf_e"]
const LANDINGS := [&"atrium_f2_landing", &"atrium_f3_landing"]
const NOOK_SHELVES := [&"nook_rise_a", &"nook_rise_b", &"f2_drop_shelf", &"chute_fall_b"]
const READING_LEDGES := [&"nook_floor", &"f2_gap_ledge", &"mezz_gallery_floor",
    &"mezz_west_stand", &"stacks_shelf_a", &"stacks_slide_b", &"stacks_low_c",
    &"stacks_drop_d", &"stacks_drop_e", &"stacks_out", &"index_rest"]
const PAPER := Color(0.88, 0.81, 0.65, 0.87)
const SALT_SPEC := Color(0.95, 0.94, 0.88, 0.80)
const SALT_PRISM := Color(0.86, 0.90, 0.94, 0.42)
const SALT_GLINT := Color(0.94, 0.93, 0.87, 0.28)
const BINDING := Color(0.47, 0.31, 0.33, 0.95)
const TOME_WINE := Color(0.39, 0.19, 0.23, 0.92)
const TOME_SLATE := Color(0.24, 0.23, 0.31, 0.90)
const BRASS := Color(0.68, 0.56, 0.42, 0.91)
const GILT := Color(0.86, 0.75, 0.51, 0.86)
const STONE_MOLD := Color(0.44, 0.42, 0.49, 0.46)
const STONE_HILITE := Color(0.76, 0.73, 0.68, 0.34)
const INK := Color(0.14, 0.11, 0.14, 0.90)
const STACK_SHADE := Color(0.11, 0.10, 0.15, 0.50)
var width := 0.0
var floor_y := 0.0
var stone := false
var tread_style := ""


## Subtle salt-white mineral sheen anchors that betray climbable alcoves and
## stepped pockets in secret_nook and sealed_stacks without text or arrows.
class SaltReflectionAnchors extends Node2D:
    var rooms: Dictionary = {}

    func _draw() -> void:
        if rooms.has("secret_nook"):
            _draw_secret_nook(rooms["secret_nook"])
        if rooms.has("sealed_stacks"):
            _draw_sealed_stacks(rooms["sealed_stacks"])

    func _draw_secret_nook(rect: Rect2) -> void:
        # Cool salt-frost reflection stepping upward from mezz_west_stand into secret_nook.
        _salt_fan(Vector2(1612, 1650), Vector2(118, 92), Color(SALT_GLINT, 0.26))
        _salt_fan(Vector2(1450, 1568), Vector2(138, 108), Color(SALT_GLINT, 0.24))
        _salt_fan(Vector2(1590, 1464), Vector2(132, 98), Color(SALT_GLINT, 0.24))
        _salt_fan(Vector2(1425, 1364), Vector2(188, 114), Color(SALT_GLINT, 0.28))
        # Subtle recessed salt-vein gothic arch ribs & corner tracery framing the concealed alcove.
        var arch_left := rect.position.x + 28.0
        var arch_right := rect.end.x - 24.0
        var arch_top := rect.position.y + 34.0
        var mid_x := (arch_left + arch_right) * 0.5
        draw_polyline(PackedVector2Array([
            Vector2(arch_left, rect.end.y - 26.0), Vector2(arch_left + 12.0, arch_top + 48.0),
            Vector2(mid_x, arch_top),
            Vector2(arch_right - 12.0, arch_top + 48.0), Vector2(arch_right, rect.end.y - 26.0)
        ]), Color(SALT_SPEC, 0.24), 2.0)
        draw_arc(Vector2(arch_left + 26.0, arch_top + 24.0), 11.0, 0.0, TAU, 16, Color(SALT_SPEC, 0.18), 1.4)
        draw_arc(Vector2(arch_right - 26.0, arch_top + 24.0), 11.0, 0.0, TAU, 16, Color(SALT_SPEC, 0.18), 1.4)
        # Faceted salt-crystal prism glints along the climb path so greyscale reads the hidden route.
        for glint: Vector2 in [Vector2(1618, 1638), Vector2(1445, 1554), Vector2(1596, 1456), Vector2(1420, 1344)]:
            _crystal_glint(glint, 16.0)

    func _draw_sealed_stacks(rect: Rect2) -> void:
        # Towering low-contrast archive stack bays in depth behind the zig-zag descent.
        var top_y := rect.position.y + 36.0
        var bot_y := rect.end.y - 24.0
        var shelf_bars := PackedVector2Array()
        var cols: Array[float] = [4735.0, 4960.0, 5195.0, 5385.0]
        for idx in cols.size():
            var column_x: float = cols[idx]
            draw_line(Vector2(column_x, top_y), Vector2(column_x, bot_y), STACK_SHADE, 26.0)
            draw_line(Vector2(column_x - 10.0, top_y), Vector2(column_x - 10.0, bot_y), Color(SALT_SPEC, 0.14), 1.6)
            draw_line(Vector2(column_x + 10.0, top_y), Vector2(column_x + 10.0, bot_y), Color(INK, 0.34), 2.0)
            var shelf_y := top_y + 72.0
            while shelf_y < bot_y - 40.0:
                shelf_bars.append(Vector2(column_x - 15.0, shelf_y))
                shelf_bars.append(Vector2(column_x + 15.0, shelf_y))
                shelf_y += 116.0
            # Recessed gothic bay crown spanning between adjacent archive stack piers.
            if idx + 1 < cols.size():
                var next_x: float = cols[idx + 1]
                var bay_mid := (column_x + next_x) * 0.5
                draw_polyline(PackedVector2Array([
                    Vector2(column_x + 12.0, top_y + 84.0),
                    Vector2(lerpf(column_x, bay_mid, 0.45), top_y + 30.0),
                    Vector2(bay_mid, top_y + 12.0),
                    Vector2(lerpf(next_x, bay_mid, 0.45), top_y + 30.0),
                    Vector2(next_x - 12.0, top_y + 84.0)
                ]), Color(STONE_MOLD, 0.32), 2.0)
        draw_multiline(shelf_bars, Color(BRASS, 0.22), 1.8)
        # Stepped salt-white reflection pools anchored to the concealed drop pockets.
        for pool in [
            [Vector2(5340, 1702), Vector2(156, 98)],
            [Vector2(5090, 1834), Vector2(162, 102)],
            [Vector2(4830, 1966), Vector2(168, 106)],
            [Vector2(4970, 2130), Vector2(154, 102)],
            [Vector2(4795, 2296), Vector2(162, 106)],
            [Vector2(5030, 2450), Vector2(174, 108)]
        ]:
            _salt_fan(pool[0], pool[1], Color(SALT_GLINT, 0.22))
            _crystal_glint(pool[0] + Vector2(0, -10.0), 14.0)

    func _crystal_glint(center: Vector2, radius: float) -> void:
        # Faceted translucent salt-crystal prism cluster with crisp specular bevels (no icon framing).
        var h := radius * 0.72
        var w := radius * 0.34
        draw_colored_polygon(PackedVector2Array([
            center + Vector2(0.0, -h),
            center + Vector2(w, -h * 0.16),
            center + Vector2(w * 0.65, h * 0.78),
            center + Vector2(0.0, h),
            center + Vector2(-w * 0.65, h * 0.78),
            center + Vector2(-w, -h * 0.16)
        ]), SALT_PRISM)
        draw_colored_polygon(PackedVector2Array([
            center + Vector2(0.0, -h),
            center + Vector2(0.0, h),
            center + Vector2(-w * 0.65, h * 0.78),
            center + Vector2(-w, -h * 0.16)
        ]), Color(SALT_SPEC, 0.26))
        draw_colored_polygon(PackedVector2Array([
            center + Vector2(w * 0.7, 1.0),
            center + Vector2(w * 1.65, -h * 0.32),
            center + Vector2(w * 1.9, h * 0.42),
            center + Vector2(w * 0.9, h * 0.56)
        ]), Color(SALT_PRISM, 0.32))
        draw_line(center + Vector2(-radius, 0.0), center + Vector2(radius, 0.0), Color(SALT_SPEC, 0.32), 1.4)
        draw_line(center + Vector2(0.0, -h * 1.15), center + Vector2(0.0, h * 1.15), Color(SALT_SPEC, 0.38), 1.4)
        draw_circle(center + Vector2(-w * 0.2, -h * 0.2), 2.1, Color(SALT_SPEC, 0.62))

    func _salt_fan(center: Vector2, extent: Vector2, tint: Color) -> void:
        var outer := PackedVector2Array([
            center + Vector2(-extent.x * 0.5, -extent.y * 0.32),
            center + Vector2(0, -extent.y * 0.54),
            center + Vector2(extent.x * 0.5, -extent.y * 0.32),
            center + Vector2(extent.x * 0.52, extent.y * 0.38),
            center + Vector2(0, extent.y * 0.54),
            center + Vector2(-extent.x * 0.52, extent.y * 0.38)])
        var clear := Color(tint, 0.0)
        for i in outer.size():
            draw_polygon(PackedVector2Array([center, outer[i], outer[(i + 1) % outer.size()]]),
                PackedColorArray([tint, clear, clear]))


static func attach_depth(parent: Node2D, chapter: Dictionary) -> void:
    if String(chapter.get("id", "")) != REGION:
        return
    var salt_rooms: Dictionary = {}
    for room in chapter.get("map_rooms", []):
        var rid := String(room.get("id", ""))
        var box: Array = room.get("layout_rect", [])
        if box.size() != 4:
            continue
        if rid == "atrium_shaft":
            var art := new()
            art.name = "ArchiveAtriumDepth"
            art.position = Vector2(box[0], box[1])
            art.z_index = -83
            art.set_process(false)
            parent.add_child(art)
        elif rid == "secret_nook" or rid == "sealed_stacks":
            salt_rooms[rid] = Rect2(float(box[0]), float(box[1]), float(box[2]), float(box[3]))
    if not salt_rooms.is_empty():
        var anchors := SaltReflectionAnchors.new()
        anchors.name = "ArchiveSaltReflectionAnchors"
        anchors.rooms = salt_rooms
        anchors.z_index = -82
        anchors.set_process(false)
        parent.add_child(anchors)


static func attach_tread(parent: Node2D, chapter_id: String, dimensions: Vector2) -> void:
    if chapter_id != REGION:
        return
    var style := ""
    var is_stone := false
    if parent.name in SHELVES:
        style = "atrium_shelf"
    elif parent.name in LANDINGS:
        style = "atrium_landing"
        is_stone = true
    elif parent.name in NOOK_SHELVES:
        style = "nook_shelf"
    elif parent.name in READING_LEDGES:
        style = "reading_ledge"
        is_stone = true
    else:
        return
    var art := new()
    art.name = "ArchiveAtriumBinding"
    art.width = dimensions.x
    art.floor_y = -dimensions.y * 0.5
    art.stone = is_stone
    art.tread_style = style
    art.z_index = -1
    art.set_process(false)
    parent.add_child(art)


func _draw() -> void:
    if width <= 0.0:
        _draw_bays()
        return
    var left := -width * 0.5
    var right := -left
    if tread_style == "nook_shelf" or tread_style == "reading_ledge":
        _draw_reading_ledge(left, right)
        return
    var y := floor_y
    if stone:
        # Beveled stone reading-ledge cornice & carved stepped corbel moldings on atrium_f2/f3_landing.
        draw_line(Vector2(left + 4.0, y + 6.5), Vector2(right - 4.0, y + 6.5), Color(INK, 0.86), 4.0)
        draw_line(Vector2(left + 4.0, y + 1.8), Vector2(right - 4.0, y + 1.8), SALT_SPEC, 2.0)
        if width >= 140.0:
            draw_line(Vector2(left + 30.0, y + 4.2), Vector2(right - 30.0, y + 4.2), Color(GILT, 0.54), 1.8)
            var mid_x := 0.0
            draw_colored_polygon(PackedVector2Array([
                Vector2(mid_x, y + 1.5), Vector2(mid_x + 5.0, y + 4.5),
                Vector2(mid_x, y + 7.5), Vector2(mid_x - 5.0, y + 4.5)
            ]), GILT)
        for end: float in [-1.0, 1.0]:
            var edge := (right - 4.0) * end
            var inner := edge - end * 22.0
            var mid := edge - end * 12.0
            draw_colored_polygon(PackedVector2Array([
                Vector2(edge, y + 3.0), Vector2(inner, y + 3.0),
                Vector2(inner + end * 3.0, y + 8.5), Vector2(mid, y + 11.0),
                Vector2(edge - end * 2.0, y + 14.5), Vector2(edge, y + 12.5)
            ]), INK)
            draw_colored_polygon(PackedVector2Array([
                Vector2(edge - end * 1.5, y + 3.5), Vector2(inner + end * 1.5, y + 3.5),
                Vector2(mid + end * 1.0, y + 9.5), Vector2(edge - end * 2.0, y + 12.5)
            ]), Color(STONE_MOLD, 0.84))
            draw_line(Vector2(inner + end * 1.5, y + 4.0), Vector2(edge - end * 1.5, y + 4.0), BRASS, 2.2)
            draw_polyline(PackedVector2Array([
                Vector2(mid - end * 3.5, y + 6.0), Vector2(mid, y + 10.5),
                Vector2(mid + end * 3.5, y + 6.0)
            ]), PAPER, 1.4)
        return

    # Narrow climbable archive shelves (atrium_shelf_a..e): gilded leather tome-spine relief & brass bookend clasps.
    var span_l := left + 21.0
    var span_r := right - 21.0
    if span_r - span_l >= 32.0:
        var tome_count := clampi(floori((span_r - span_l) / 28.0), 2, 5)
        var slot_w := (span_r - span_l) / float(tome_count)
        var gilt_ribs := PackedVector2Array()
        for t_idx in tome_count:
            var tx0 := span_l + t_idx * slot_w + 1.5
            var tx1 := tx0 + slot_w - 3.0
            var spine_col := TOME_WINE if (t_idx % 2 == 0) else TOME_SLATE
            draw_rect(Rect2(tx0, y + 2.5, tx1 - tx0, 8.5), INK)
            draw_rect(Rect2(tx0 + 1.0, y + 3.0, tx1 - tx0 - 2.0, 6.5), spine_col)
            draw_line(Vector2(tx0 + 1.5, y + 3.2), Vector2(tx1 - 1.5, y + 3.2), Color(PAPER, 0.56), 1.4)
            # Raised gilded spine bands & central gilt tooling rule.
            for rib_frac: float in [0.22, 0.78]:
                var rx := lerpf(tx0 + 2.0, tx1 - 2.0, rib_frac)
                gilt_ribs.append(Vector2(rx, y + 3.5))
                gilt_ribs.append(Vector2(rx, y + 9.2))
            gilt_ribs.append(Vector2(lerpf(tx0, tx1, 0.36), y + 6.4))
            gilt_ribs.append(Vector2(lerpf(tx0, tx1, 0.64), y + 6.4))
        draw_multiline(gilt_ribs, GILT, 1.4)
    for end: float in [-1.0, 1.0]:
        var x := (right - 11.0) * end
        draw_colored_polygon(PackedVector2Array([Vector2(x - 9, y + 2), Vector2(x + 9, y + 2),
            Vector2(x + 7, y + 12), Vector2(x - 7, y + 12)]), INK)
        draw_rect(Rect2(x - 7, y + 2, 14, 3), PAPER)
        draw_line(Vector2(x - 6, y + 7), Vector2(x + 6, y + 7), GILT, 1.6)
        draw_line(Vector2(x - 5, y + 11), Vector2(x + 5, y + 11), BINDING, 2.0)
        # Forged brass L-clasp corner bookend pinning the volume ends.
        var outer_x := (right - 2.5) * end
        draw_polyline(PackedVector2Array([
            Vector2(outer_x - end * 9.0, y + 1.8),
            Vector2(outer_x, y + 1.8),
            Vector2(outer_x, y + 11.5),
            Vector2(outer_x - end * 4.5, y + 11.5)
        ]), BRASS, 2.2)
        draw_circle(Vector2(outer_x - end * 3.5, y + 5.5), 1.4, GILT)


func _draw_reading_ledge(left: float, right: float) -> void:
    var y := floor_y
    var inset := 4.0
    # Three-step reading-ledge edge hierarchy: crisp salt-white top bevel,
    # slim brass index rule, and dark ink shadow line separating ledge from stacks.
    draw_line(Vector2(left + inset, y + 6.5), Vector2(right - inset, y + 6.5), Color(INK, 0.84), 4.0)
    draw_line(Vector2(left + inset, y + 1.5), Vector2(right - inset, y + 1.5), SALT_SPEC, 2.2)
    draw_line(Vector2(left + 16.0, y + 4.2), Vector2(right - 16.0, y + 4.2), Color(BRASS, 0.72), 1.4)
    for end: float in [-1.0, 1.0]:
        var edge := (right - inset) * end
        var inward := edge - end * 11.0
        if tread_style == "nook_shelf":
            # Suspended folio shelf clasp at each end for narrow climbable jumps.
            draw_colored_polygon(PackedVector2Array([
                Vector2(edge, y + 1.0), Vector2(inward, y + 1.0),
                Vector2(inward + end * 2.0, y + 12.0), Vector2(edge - end * 1.0, y + 10.0)
            ]), INK)
            draw_line(Vector2(edge - end * 1.5, y + 2.5), Vector2(inward + end * 1.5, y + 2.5), PAPER, 2.2)
            draw_line(Vector2(edge - end * 2.0, y + 8.5), Vector2(inward + end * 2.5, y + 8.5), BINDING, 1.8)
            draw_circle(Vector2(edge - end * 4.5, y + 5.5), 1.3, GILT)
        else:
            # Corner brass folio bracket framing marble reading ledges.
            draw_polyline(PackedVector2Array([
                Vector2(inward, y + 2.0), Vector2(edge, y + 2.0),
                Vector2(edge, y + 10.0)
            ]), BRASS, 2.2)
            draw_circle(Vector2(edge - end * 4.5, y + 5.5), 1.5, PAPER)


func _draw_bays() -> void:
    # Two vertical recessed archive bays framed with carved gothic stone tracery spandrels.
    var tint := Color(0.13, 0.12, 0.19, 0.14)
    _back_vellum(Vector2(446, 545), Vector2(510, 635), tint)
    _draw_gothic_bay_tracery(Vector2(446, 545), Vector2(510, 635), 1.0)
    _back_vellum(Vector2(784, 327), Vector2(465, 480), Color(tint, 0.24))
    _draw_gothic_bay_tracery(Vector2(784, 327), Vector2(465, 480), 0.85)


func _draw_gothic_bay_tracery(center: Vector2, extent: Vector2, weight: float) -> void:
    var half_w := extent.x * 0.44
    var spring_y := center.y - extent.y * 0.18
    var apex_y := center.y - extent.y * 0.47
    var bot_y := center.y + extent.y * 0.36
    var molding := Color(STONE_MOLD, 0.36 * weight)
    var hilite := Color(STONE_HILITE, 0.26 * weight)
    var spandrel := Color(INK, 0.26 * weight)
    # Recessed gothic masonry pilasters & stepped capitals flanking the vertical shaft bay.
    for side: float in [-1.0, 1.0]:
        var px := center.x + side * half_w
        draw_line(Vector2(px, spring_y - 10.0), Vector2(px, bot_y), spandrel, 14.0)
        draw_line(Vector2(px - side * 5.0, spring_y - 8.0), Vector2(px - side * 5.0, bot_y), molding, 1.8)
        draw_rect(Rect2(px - 11.0, spring_y - 12.0, 22.0, 9.0), molding)
        draw_line(Vector2(px - 12.0, spring_y - 12.0), Vector2(px + 12.0, spring_y - 12.0), hilite, 1.6)
        # Carved upper corner spandrel panel and pierced gothic oculus medallion.
        var sp_x := center.x + side * (half_w * 0.68)
        var sp_y := lerpf(apex_y, spring_y, 0.34)
        draw_arc(Vector2(sp_x, sp_y), 16.0 * weight, 0.0, TAU, 20, molding, 2.0)
        draw_arc(Vector2(sp_x, sp_y), 9.0 * weight, 0.0, TAU, 16, hilite, 1.3)
        draw_circle(Vector2(sp_x, sp_y), 2.5, Color(BRASS, 0.24 * weight))
    # Pointed hood molding & twin lancet sub-arch tracery under the gothic crown.
    var arch := PackedVector2Array([
        Vector2(center.x - half_w, spring_y),
        Vector2(center.x - half_w * 0.78, lerpf(spring_y, apex_y, 0.44)),
        Vector2(center.x - half_w * 0.34, lerpf(spring_y, apex_y, 0.84)),
        Vector2(center.x, apex_y),
        Vector2(center.x + half_w * 0.34, lerpf(spring_y, apex_y, 0.84)),
        Vector2(center.x + half_w * 0.78, lerpf(spring_y, apex_y, 0.44)),
        Vector2(center.x + half_w, spring_y)
    ])
    draw_polyline(arch, spandrel, 6.0)
    draw_polyline(arch, molding, 2.2)
    draw_line(Vector2(center.x, apex_y + 10.0), Vector2(center.x, spring_y + 6.0), Color(molding, 0.28 * weight), 1.8)
    for side: float in [-1.0, 1.0]:
        var sub_mid := center.x + side * (half_w * 0.46)
        draw_polyline(PackedVector2Array([
            Vector2(center.x, spring_y + 4.0),
            Vector2(sub_mid - side * 14.0, spring_y - 26.0),
            Vector2(sub_mid, lerpf(spring_y, apex_y, 0.56)),
            Vector2(sub_mid + side * 16.0, spring_y - 24.0),
            Vector2(center.x + side * (half_w - 6.0), spring_y + 4.0)
        ]), hilite, 1.6)
    # Carved finial keystone at the pointed bay apex.
    draw_colored_polygon(PackedVector2Array([
        Vector2(center.x, apex_y - 7.0), Vector2(center.x + 5.0, apex_y + 2.0),
        Vector2(center.x, apex_y + 11.0), Vector2(center.x - 5.0, apex_y + 2.0)
    ]), hilite)


func _back_vellum(center: Vector2, extent: Vector2, tint: Color) -> void:
    # Procedural dither-free vertex fades: no hard overlay rectangle, no
    # room-wide color grade and no per-frame lighting or shader uniform.
    var outer := PackedVector2Array([
        center + Vector2(-extent.x * 0.5, -extent.y * 0.38),
        center + Vector2(0, -extent.y * 0.54),
        center + Vector2(extent.x * 0.5, -extent.y * 0.38),
        center + Vector2(extent.x * 0.55, extent.y * 0.42),
        center + Vector2(0, extent.y * 0.58),
        center + Vector2(-extent.x * 0.55, extent.y * 0.42)])
    var clear := Color(tint, 0.0)
    for i in outer.size():
        draw_polygon(PackedVector2Array([center, outer[i], outer[(i + 1) % outer.size()]]),
            PackedColorArray([tint, clear, clear]))
