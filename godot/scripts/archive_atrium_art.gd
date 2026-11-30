extends Node2D
## Authored archive cues: two underlying stone bays and small binding
## supports on the real treads. No new ledges or interactive decorations.
const REGION := "demo_ch03_saltwhite_archive"
const SHELVES := [&"atrium_shelf_a", &"atrium_shelf_b", &"atrium_shelf_c",
    &"atrium_shelf_d", &"atrium_shelf_e"]
const LANDINGS := [&"atrium_f2_landing", &"atrium_f3_landing"]
const PAPER := Color(0.88, 0.81, 0.65, 0.87)
const BINDING := Color(0.47, 0.31, 0.33, 0.95)
const BRASS := Color(0.68, 0.56, 0.42, 0.91)
const INK := Color(0.14, 0.11, 0.14, 0.9)
var width := 0.0
var floor_y := 0.0
var stone := false


static func attach_depth(parent: Node2D, chapter: Dictionary) -> void:
    if String(chapter.get("id", "")) != REGION:
        return
    for room in chapter.get("map_rooms", []):
        if room.get("id") != "atrium_shaft":
            continue
        var box: Array = room.get("layout_rect", [])
        if box.size() != 4: return
        var art := new()
        art.name = "ArchiveAtriumDepth"
        art.position = Vector2(box[0], box[1])
        art.z_index = -83
        parent.add_child(art)
        return


static func attach_tread(parent: Node2D, chapter_id: String, dimensions: Vector2) -> void:
    if chapter_id != REGION or (parent.name not in SHELVES and parent.name not in LANDINGS):
        return
    var art := new()
    art.name = "ArchiveAtriumBinding"
    art.width = dimensions.x
    art.floor_y = -dimensions.y * 0.5
    art.stone = parent.name in LANDINGS
    art.z_index = -1
    parent.add_child(art)


func _draw() -> void:
    if width <= 0.0:
        _draw_bays()
        return
    var left := -width * 0.5
    var right := -left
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
