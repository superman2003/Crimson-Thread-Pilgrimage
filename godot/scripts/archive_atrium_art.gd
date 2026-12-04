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
const SALT_GLINT := Color(0.94, 0.93, 0.87, 0.28)
const BINDING := Color(0.47, 0.31, 0.33, 0.95)
const BRASS := Color(0.68, 0.56, 0.42, 0.91)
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
        # Subtle recessed salt-vein arch ribs framing the concealed alcove doorway.
        var arch_left := rect.position.x + 28.0
        var arch_right := rect.end.x - 24.0
        var arch_top := rect.position.y + 34.0
        draw_polyline(PackedVector2Array([
            Vector2(arch_left, rect.end.y - 26.0), Vector2(arch_left + 12.0, arch_top + 48.0),
            Vector2((arch_left + arch_right) * 0.5, arch_top),
            Vector2(arch_right - 12.0, arch_top + 48.0), Vector2(arch_right, rect.end.y - 26.0)
        ]), Color(SALT_SPEC, 0.24), 2.0, true)
        # Diagonal salt-crystal glint marks along the climb path so greyscale reads the hidden route.
        for glint: Vector2 in [Vector2(1618, 1638), Vector2(1445, 1554), Vector2(1596, 1456), Vector2(1420, 1344)]:
            _crystal_glint(glint, 16.0)

    func _draw_sealed_stacks(rect: Rect2) -> void:
        # Towering low-contrast archive stack bays in depth behind the zig-zag descent.
        for column_x: float in [4735.0, 4960.0, 5195.0, 5385.0]:
            var top_y := rect.position.y + 36.0
            var bot_y := rect.end.y - 24.0
            draw_line(Vector2(column_x, top_y), Vector2(column_x, bot_y), STACK_SHADE, 26.0, true)
            draw_line(Vector2(column_x - 10.0, top_y), Vector2(column_x - 10.0, bot_y), Color(SALT_SPEC, 0.14), 1.6, true)
            var shelf_y := top_y + 72.0
            while shelf_y < bot_y - 40.0:
                draw_line(Vector2(column_x - 14.0, shelf_y), Vector2(column_x + 14.0, shelf_y), Color(BRASS, 0.20), 1.6, true)
                shelf_y += 116.0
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
        draw_line(center + Vector2(-radius, 0), center + Vector2(radius, 0), Color(SALT_SPEC, 0.34), 1.4, true)
        draw_line(center + Vector2(0, -radius * 0.72), center + Vector2(0, radius * 0.72), Color(SALT_SPEC, 0.38), 1.4, true)
        draw_circle(center, 2.4, Color(SALT_SPEC, 0.56), true, -1.0, true)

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
            parent.add_child(art)
        elif rid == "secret_nook" or rid == "sealed_stacks":
            salt_rooms[rid] = Rect2(float(box[0]), float(box[1]), float(box[2]), float(box[3]))
    if not salt_rooms.is_empty():
        var anchors := SaltReflectionAnchors.new()
        anchors.name = "ArchiveSaltReflectionAnchors"
        anchors.rooms = salt_rooms
        anchors.z_index = -82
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
    for end in [-1.0, 1.0]:
        var x := (right - 11.0) * float(end)
        var y := floor_y
        if stone:
            # Gallery landings keep stone lips with an inset corner key.
            draw_line(Vector2(x - 10, y + 4), Vector2(x + 10, y + 4), BRASS, 2.5, true)
            draw_polyline(PackedVector2Array([Vector2(x - 4, y + 6), Vector2(x, y + 11),
                Vector2(x + 4, y + 6)]), PAPER, 1.3, true)
        else:
            # Narrow climbable shelves use the ivory cut of a bound volume,
            # visibly attached beneath their existing cloth-covered support.
            draw_colored_polygon(PackedVector2Array([Vector2(x - 9, y + 2), Vector2(x + 9, y + 2),
                Vector2(x + 7, y + 12), Vector2(x - 7, y + 12)]), INK)
            draw_rect(Rect2(x - 7, y + 2, 14, 3), PAPER)
            draw_line(Vector2(x - 6, y + 7), Vector2(x + 6, y + 7), BRASS, 1.5, true)
            draw_line(Vector2(x - 5, y + 11), Vector2(x + 5, y + 11), BINDING, 2, true)
    if stone and width >= 140:
        draw_line(Vector2(left + 31, floor_y + 4), Vector2(right - 31, floor_y + 4),
            Color(PAPER, 0.42), 2, true)


func _draw_reading_ledge(left: float, right: float) -> void:
    var y := floor_y
    var inset := 4.0
    # Three-step reading-ledge edge hierarchy: crisp salt-white top bevel,
    # slim brass index rule, and dark ink shadow line separating ledge from stacks.
    draw_line(Vector2(left + inset, y + 6.5), Vector2(right - inset, y + 6.5), Color(INK, 0.84), 4.0, true)
    draw_line(Vector2(left + inset, y + 1.5), Vector2(right - inset, y + 1.5), SALT_SPEC, 2.2, true)
    draw_line(Vector2(left + 16.0, y + 4.2), Vector2(right - 16.0, y + 4.2), Color(BRASS, 0.72), 1.4, true)
    for end: float in [-1.0, 1.0]:
        var edge := (right - inset) * end
        var inward := edge - end * 11.0
        if tread_style == "nook_shelf":
            # Suspended folio shelf clasp at each end for narrow climbable jumps.
            draw_colored_polygon(PackedVector2Array([
                Vector2(edge, y + 1.0), Vector2(inward, y + 1.0),
                Vector2(inward + end * 2.0, y + 12.0), Vector2(edge - end * 1.0, y + 10.0)
            ]), INK)
            draw_line(Vector2(edge - end * 1.5, y + 2.5), Vector2(inward + end * 1.5, y + 2.5), PAPER, 2.2, true)
            draw_line(Vector2(edge - end * 2.0, y + 8.5), Vector2(inward + end * 2.5, y + 8.5), BINDING, 1.8, true)
        else:
            # Corner brass folio bracket framing marble reading ledges.
            draw_polyline(PackedVector2Array([
                Vector2(inward, y + 2.0), Vector2(edge, y + 2.0),
                Vector2(edge, y + 10.0)
            ]), BRASS, 2.2, true)
            draw_circle(Vector2(edge - end * 4.5, y + 5.5), 1.5, PAPER, true, -1.0, true)


func _draw_bays() -> void:
    # A horizontal reading room would say “gallery”; these two vertical
    # recesses let the same dark negative space read as an archive shaft.
    var tint := Color(0.13, 0.12, 0.19, 0.14)
    _back_vellum(Vector2(446, 545), Vector2(510, 635), tint)
    _back_vellum(Vector2(784, 327), Vector2(465, 480), Color(tint, 0.24))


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
