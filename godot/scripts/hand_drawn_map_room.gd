extends Control
## The coarse room frame stays fixed; charted ink follows collision geometry.
const ART_SCRIPT_PATH := "res://scripts/ui_cartography_art.gd"
static var _art_script_present := -1
var draw_ink := true
var detailed := false
var seed_value := 0
var stroke_scale := 1.0
var contours: Array[PackedVector2Array]=[]
var region_id := ""
var room_state := ""
var is_current_room := false
var last_parchment_art_drawn := false

static func _art() -> Variant:
    if _art_script_present == -1:
        _art_script_present = 1 if ResourceLoader.exists(ART_SCRIPT_PATH) else 0
    if _art_script_present == 0:
        return null
    return load(ART_SCRIPT_PATH)

func _draw() -> void:
    last_parchment_art_drawn = false
    if not draw_ink or size.x <= 0.0 or size.y <= 0.0:
        return
    var scale := maxf(0.25, stroke_scale)
    var art: Variant = _art()
    var has_parchment: bool = art != null and art.room_parchment_sheet() != null
    var gall_primary := Color("573d25")
    var gall_shadow := Color(0.26, 0.18, 0.11, 0.36)
    var vellum_warm := Color(0.84, 0.74, 0.56, 0.16)
    var vellum_hi := Color(0.95, 0.89, 0.76, 0.26)
    if detailed:
        if has_parchment and size.x >= 6.0 and size.y >= 6.0:
            var tile_key := "dashed" if (room_state == "hidden" or room_state == "secret") else "explored"
            var tile_tint: Color = art.chapter_room_tint(region_id, "light_vellum_explored")
            var tile_rect := Rect2(Vector2(1.0, 1.0), size - Vector2(2.0, 2.0))
            last_parchment_art_drawn = bool(art.draw_room_tile(self, tile_key, tile_rect, tile_tint, 10.0))
        for contour in contours:
            var points := PackedVector2Array()
            var center := Vector2.ZERO
            for point in contour:
                var mapped := point * size
                points.append(mapped)
                center += mapped
            if points.size() < 3:
                continue
            center /= float(points.size())
            draw_colored_polygon(points, vellum_warm)
            draw_colored_polygon(points, Color(0.38, 0.27, 0.17, 0.13))
            var inner := PackedVector2Array()
            var shadow_loop := PackedVector2Array()
            var shift := Vector2(0.5, 0.6) * scale
            for pt in points:
                var to_center := center - pt
                var dist := to_center.length()
                var inset_dist := minf(1.8 * scale, dist * 0.22)
                inner.append(pt + (to_center.normalized() * inset_dist if dist > 0.01 else Vector2.ZERO))
                shadow_loop.append(pt + shift)
            inner.append(inner[0])
            shadow_loop.append(shadow_loop[0])
            points.append(points[0])
            draw_polyline(inner, Color(0.24, 0.16, 0.10, 0.26), 1.6 * scale)
            draw_polyline(inner, vellum_hi, 0.85 * scale)
            draw_polyline(shadow_loop, gall_shadow, 2.0 * scale)
            draw_polyline(points, gall_primary, 1.3 * scale)
        if is_current_room and has_parchment:
            art.draw_current_room_corners(self, Rect2(Vector2.ZERO, size), art.chapter_room_tint(region_id, "current"))
        elif size.x >= 18.0 and size.y >= 18.0:
            _draw_corner_ticks(Vector2(2.0, 2.0), size - Vector2(4.0, 4.0), clampf(3.0 * scale, 1.8, 4.5), Color(0.38, 0.27, 0.17, 0.34), 0.9 * scale)
        return
    var ink := Color(0.38, 0.27, 0.17, 0.42)
    var inset := Vector2(minf(3.0, size.x * 0.2), minf(3.0, size.y * 0.2))
    var inner_size := size - inset * 2.0
    if inner_size.x > 1.0 and inner_size.y > 1.0:
        var wash_rect := Rect2(inset, inner_size)
        if has_parchment:
            var draft_key := "hatched" if room_state == "hatched" else ("parchment" if room_state == "parchment" else "dashed")
            var draft_tint: Color = art.chapter_room_tint(region_id, "light_vellum_draft")
            last_parchment_art_drawn = bool(art.draw_room_tile(self, draft_key, wash_rect, draft_tint, 8.0))
        draw_rect(wash_rect, Color(0.84, 0.74, 0.56, 0.10))
        draw_rect(wash_rect.grow(-1.0 * scale) if inner_size.x > 4.0 and inner_size.y > 4.0 else wash_rect, Color(0.28, 0.19, 0.12, 0.14), false, 1.0 * scale)
        draw_line(inset + Vector2(1.0, 1.0), Vector2(size.x - inset.x - 1.0, inset.y + 1.0), Color(0.95, 0.89, 0.76, 0.22), 0.85 * scale)
    var corners := [inset, Vector2(size.x - inset.x, inset.y), size - inset, Vector2(inset.x, size.y - inset.y), inset]
    var strokes := PackedVector2Array()
    var nib_shadow := PackedVector2Array()
    var seed_mod := float(absi(seed_value) % 997)
    var nib_offset := Vector2(0.5, 0.5) * scale
    for side in range(4):
        for step in range(7):
            var point: Vector2 = corners[side].lerp(corners[side + 1], float(step) / 7.0)
            var wobble := sin(seed_mod + float(side) * 17.0 + float(step) * 2.3) * 0.8 * scale
            point += Vector2(wobble, wobble * 0.6)
            strokes.append(point)
            nib_shadow.append(point + nib_offset)
    strokes.append(corners[0])
    nib_shadow.append(corners[0] + nib_offset)
    draw_polyline(nib_shadow, Color(0.30, 0.21, 0.13, 0.18), 1.65 * scale)
    draw_polyline(strokes, ink, 1.0 * scale)
    if is_current_room and has_parchment:
        art.draw_current_room_corners(self, Rect2(inset, inner_size), art.chapter_room_tint(region_id, "current"))
    elif inner_size.x >= 10.0 and inner_size.y >= 10.0:
        _draw_corner_ticks(inset, inner_size, clampf(minf(size.x, size.y) * 0.12, 1.8, 4.0) * scale, Color(0.38, 0.27, 0.17, 0.36), 0.9 * scale)

func _draw_corner_ticks(origin: Vector2, extent: Vector2, arm: float, color: Color, width: float) -> void:
    var pts := [origin, origin + Vector2(extent.x, 0.0), origin + extent, origin + Vector2(0.0, extent.y)]
    var over := arm * 0.45
    for pt in pts:
        draw_line(pt - Vector2(over, 0.0), pt + Vector2(over, 0.0), color, width)
        draw_line(pt - Vector2(0.0, over), pt + Vector2(0.0, over), color, width)
