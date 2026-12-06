extends Node2D
## Static one-shot vertical cave-wall edge dressing (z_index = 13) covering
## CaveWorld's (z_index = 12) 90-degree razor-cut vertical wall edges with
## biome-specific stone quoins, riveted plates, pilasters, bark runners,
## columnar basalt prisms, and pale-bone relief columns.
## Zero changes to VisibleRockMass or rim_descriptors; zero collision shapes.

const RIMS := preload("res://scripts/cave_rim_geometry.gd")

const PALETTES := {
    "moss_cavern": {
        "ink": Color(0.06, 0.11, 0.09, 0.94),
        "body": Color(0.19, 0.27, 0.21, 0.92),
        "mid": Color(0.28, 0.37, 0.27, 0.88),
        "rim": Color(0.46, 0.58, 0.36, 0.84),
        "accent": Color(0.56, 0.52, 0.32, 0.78),
    },
    "rain_foundry": {
        "ink": Color(0.05, 0.10, 0.13, 0.95),
        "body": Color(0.16, 0.25, 0.28, 0.93),
        "mid": Color(0.25, 0.37, 0.40, 0.88),
        "rim": Color(0.50, 0.68, 0.70, 0.86),
        "accent": Color(0.64, 0.47, 0.32, 0.84),
    },
    "salt_archive": {
        "ink": Color(0.12, 0.10, 0.15, 0.93),
        "body": Color(0.38, 0.35, 0.33, 0.92),
        "mid": Color(0.54, 0.50, 0.45, 0.88),
        "rim": Color(0.80, 0.76, 0.66, 0.86),
        "accent": Color(0.78, 0.66, 0.42, 0.82),
    },
    "string_greenhouse": {
        "ink": Color(0.07, 0.12, 0.09, 0.94),
        "body": Color(0.23, 0.22, 0.15, 0.92),
        "mid": Color(0.33, 0.36, 0.22, 0.88),
        "rim": Color(0.48, 0.62, 0.35, 0.84),
        "accent": Color(0.62, 0.74, 0.44, 0.80),
    },
    "obsidian_pilgrim": {
        "ink": Color(0.07, 0.06, 0.10, 0.95),
        "body": Color(0.17, 0.15, 0.21, 0.93),
        "mid": Color(0.27, 0.24, 0.32, 0.88),
        "rim": Color(0.44, 0.40, 0.49, 0.84),
        "accent": Color(0.78, 0.45, 0.27, 0.76),
    },
    "silent_crown": {
        "ink": Color(0.08, 0.10, 0.15, 0.94),
        "body": Color(0.29, 0.32, 0.40, 0.92),
        "mid": Color(0.45, 0.48, 0.58, 0.88),
        "rim": Color(0.74, 0.77, 0.86, 0.86),
        "accent": Color(0.76, 0.31, 0.38, 0.80),
    },
}

var theme_id := "moss_cavern"
var vertical_edges: Array[Dictionary] = []
var view_bounds := Rect2()
var has_view := false

const VIEW_MARGIN := 192.0
const VIEW_QUANTUM := 256.0
const CACHE_LIMIT := 16
static var _edge_cache: Dictionary = {}


func _init() -> void:
    z_index = 13
    set_process(false)
    set_physics_process(false)


func _notification(what: int) -> void:
    if what == NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree():
        has_view = false
        queue_redraw()


func _process(_delta: float) -> void:
    if not is_visible_in_tree() or vertical_edges.is_empty():
        return
    if _update_view_bounds():
        queue_redraw()


func _update_view_bounds() -> bool:
    var vp := get_viewport()
    if vp == null:
        return false
    var size := get_viewport_rect().size
    if size.x <= 0.0 or size.y <= 0.0:
        return false
    var xform := get_global_transform_with_canvas()
    if absf(xform.determinant()) <= 0.0001:
        return false
    var inverse := xform.affine_inverse()
    var bounds := Rect2(inverse * Vector2.ZERO, Vector2.ZERO)
    bounds = bounds.expand(inverse * Vector2(size.x, 0.0))
    bounds = bounds.expand(inverse * size)
    bounds = bounds.expand(inverse * Vector2(0.0, size.y))
    bounds = bounds.grow(VIEW_MARGIN)
    var start := (bounds.position / VIEW_QUANTUM).floor() * VIEW_QUANTUM
    var finish := (bounds.end / VIEW_QUANTUM).ceil() * VIEW_QUANTUM
    var snapped := Rect2(start, finish - start)
    if has_view and snapped == view_bounds:
        return false
    view_bounds = snapped
    has_view = true
    return true


func edge_count() -> int:
    return vertical_edges.size()


func configure(level: Node) -> void:
    vertical_edges.clear()
    has_view = false
    if level != null and level.has_method("_art_theme_id"):
        theme_id = String(level._art_theme_id())
    else:
        theme_id = "moss_cavern"
    var config: Dictionary = level.get("config") if level != null and level.get("config") is Dictionary else {}
    var world_w := float(level.get("world_width")) if level != null and level.get("world_width") != null else 8192.0
    var config_id := String(config.get("id", ""))
    var raw_solids: Array = config.get("cave_world", {}).get("solid_rects", [])
    var cache_key := ""
    if not config_id.is_empty():
        cache_key = "%s:%d:%d" % [config_id, raw_solids.size(), int(world_w)]
        if _edge_cache.has(cache_key):
            vertical_edges = _edge_cache[cache_key]
            set_process(not vertical_edges.is_empty())
            queue_redraw()
            return

    var rects: Array[Rect2] = []
    var cave: Variant = level.get("cave_world") if level != null else null
    if is_instance_valid(cave) and cave.get("solid_rects") is Array:
        for r in cave.solid_rects:
            if r is Rect2 and r.has_area():
                rects.append(r)
    else:
        for raw in raw_solids:
            if raw is Array and raw.size() >= 4:
                var r := Rect2(float(raw[0]), float(raw[1]), float(raw[2]), float(raw[3]))
                if r.has_area():
                    rects.append(r)

    if rects.is_empty():
        set_process(false)
        queue_redraw()
        return

    vertical_edges = exposed_vertical(rects, world_w)
    if not cache_key.is_empty():
        if _edge_cache.size() >= CACHE_LIMIT:
            _edge_cache.erase(_edge_cache.keys()[0])
        _edge_cache[cache_key] = vertical_edges
    set_process(not vertical_edges.is_empty())
    queue_redraw()


static func exposed_vertical(rects: Array[Rect2], world_w: float) -> Array[Dictionary]:
    var raw_edges: Array[Dictionary] = []
    var cells := RIMS.grid_index(rects)
    for index in range(rects.size()):
        var rect := rects[index]
        if rect.size.x < 14.0 or rect.size.y < 18.0:
            continue
        var candidates := RIMS.grid_query(cells, rect.grow(1.0))
        for right_face in [false, true]:
            var x := rect.end.x if right_face else rect.position.x
            var air_sign := 1.0 if right_face else -1.0
            if (x <= 8.0 and air_sign < 0.0) or (x >= world_w - 8.0 and air_sign > 0.0):
                continue
            var probe_x := x + (0.05 if right_face else -0.05)
            var spans: Array = [Vector2(rect.position.y, rect.end.y)]
            for other_index in candidates:
                if other_index == index:
                    continue
                var other := rects[other_index]
                if other.position.y >= rect.end.y or other.end.y <= rect.position.y:
                    continue
                var other_x := other.end.x if right_face else other.position.x
                var blocks := probe_x > other.position.x and probe_x < other.end.x
                var duplicate := other_index < index and is_equal_approx(other_x, x)
                if blocks or duplicate:
                    spans = RIMS.subtract_span(spans, Vector2(other.position.y, other.end.y))
                if spans.is_empty():
                    break
            for span in spans:
                if span.y - span.x >= 18.0:
                    raw_edges.append({
                        "x": x,
                        "y0": float(span.x),
                        "y1": float(span.y),
                        "air_sign": air_sign,
                        "depth": clampf(rect.size.x * 0.35, 7.0, 16.0),
                    })

    raw_edges.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
        if a.air_sign != b.air_sign:
            return float(a.air_sign) < float(b.air_sign)
        if not is_equal_approx(float(a.x), float(b.x)):
            return float(a.x) < float(b.x)
        return float(a.y0) < float(b.y0)
    )

    var merged: Array[Dictionary] = []
    for edge in raw_edges:
        if not merged.is_empty():
            var prev: Dictionary = merged[-1]
            if prev.air_sign == edge.air_sign \
                and is_equal_approx(float(prev.x), float(edge.x)) \
                and absf(float(prev.y1) - float(edge.y0)) <= 0.5:
                prev.y1 = edge.y1
                prev.depth = minf(float(prev.depth), float(edge.depth))
                continue
        merged.append(edge.duplicate())
    for edge in merged:
        var ex := float(edge.x)
        var ey0 := float(edge.y0)
        var ey1 := float(edge.y1)
        edge["draw_bounds"] = Rect2(ex - 20.0, ey0 - 16.0, 40.0, (ey1 - ey0) + 32.0)
    return merged


static func _hash01(ix: int, iy: int) -> float:
    var h := (ix * 374761393 + iy * 668265263) & 0x7fffffff
    h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
    return float(h & 0xffff) / 65535.0


func _draw() -> void:
    if vertical_edges.is_empty() or not is_visible_in_tree():
        return
    if not has_view:
        _update_view_bounds()
    var pal: Dictionary = PALETTES.get(theme_id, PALETTES["moss_cavern"])
    var ink: Color = pal.ink
    var body: Color = pal.body
    var mid: Color = pal.mid
    var rim: Color = pal.rim
    var accent: Color = pal.accent

    var module_h := 56.0
    if theme_id == "rain_foundry":
        module_h = 72.0
    elif theme_id == "salt_archive":
        module_h = 64.0
    elif theme_id == "silent_crown":
        module_h = 60.0

    var cull_y0 := view_bounds.position.y - 24.0
    var cull_y1 := view_bounds.end.y + 24.0

    for edge in vertical_edges:
        if has_view and not view_bounds.intersects(edge.draw_bounds):
            continue
        var x := float(edge.x)
        var y0 := float(edge.y0)
        var y1 := float(edge.y1)
        var air := float(edge.air_sign)
        var rock_in := -air
        var max_in := float(edge.depth)
        var span_h := y1 - y0
        var count := maxi(1, ceili(span_h / module_h))
        var step := span_h / float(count)
        var ix := int(round(x * 0.25))
        var i_start := 0
        var i_end := count
        if has_view and step > 0.0:
            i_start = clampi(floori((cull_y0 - y0) / step), 0, count)
            i_end = clampi(ceili((cull_y1 - y0) / step), i_start, count)
            if i_start >= i_end:
                continue

        var outer_contour := PackedVector2Array()
        if i_start == 0:
            outer_contour.append(Vector2(x + rock_in * 2.0, y0))

        for i in range(i_start, i_end):
            var sy0 := y0 + float(i) * step
            var sy1 := sy0 + step
            var smid := (sy0 + sy1) * 0.5
            var iy := int(round(sy0 * 0.25)) + i * 13
            var r0 := _hash01(ix, iy)
            var r1 := _hash01(ix + 19, iy + 7)

            # Outward relief into air stays compact (1.5..4.8px) to match wall-grip collision
            var jut_top := 1.4 + r0 * 2.8
            var jut_mid := 2.0 + r1 * 3.0
            var jut_bot := 1.2 + _hash01(ix, iy + 13) * 2.6
            if i == 0:
                jut_top = 0.8
            if i == count - 1:
                jut_bot = 0.8
            var in_w := clampf(5.5 + r0 * 5.5, 5.0, max_in)

            # Stepped / faceted architectural block covering the 90-degree cut
            var block := PackedVector2Array([
                Vector2(x + rock_in * in_w, sy0),
                Vector2(x + air * jut_top, sy0 + 1.5),
                Vector2(x + air * jut_mid, smid),
                Vector2(x + air * jut_bot, sy1 - 1.5),
                Vector2(x + rock_in * in_w, sy1),
            ])
            draw_colored_polygon(block, body if (i % 2 == 0) else mid.darkened(0.14))

            outer_contour.append(Vector2(x + air * jut_top, sy0 + 1.5))
            outer_contour.append(Vector2(x + air * jut_mid, smid))
            outer_contour.append(Vector2(x + air * jut_bot, sy1 - 1.5))

            # Biome-specific surface craft per course
            match theme_id:
                "rain_foundry":
                    # Vertical riveted armor plate flange + twin bolt heads + wet edge specular
                    draw_line(Vector2(x + air * (jut_mid - 0.8), sy0 + 4.0), Vector2(x + air * (jut_bot - 0.8), sy1 - 4.0), rim, 1.8)
                    draw_line(Vector2(x + rock_in * in_w, sy1), Vector2(x + air * jut_bot, sy1), ink, 2.4)
                    draw_circle(Vector2(x + rock_in * 3.2, sy0 + 8.0), 1.7, accent)
                    draw_circle(Vector2(x + rock_in * 3.2, sy1 - 8.0), 1.7, accent)
                "salt_archive":
                    # Carved limestone pilaster flute + cornice moulding joint + gilt fillet
                    var flute_x := x + rock_in * (in_w * 0.48)
                    draw_line(Vector2(flute_x, sy0 + 5.0), Vector2(flute_x, sy1 - 5.0), ink, 1.6)
                    draw_line(Vector2(x + air * (jut_top - 0.6), sy0 + 3.0), Vector2(x + air * (jut_mid - 0.6), smid), rim, 1.8)
                    draw_line(Vector2(x + rock_in * in_w, sy1 - 1.0), Vector2(x + air * jut_bot, sy1 - 1.0), accent, 1.5)
                "string_greenhouse":
                    # Knotted bark-and-vine runner + sprouting leaf tip
                    var vine_a := Vector2(x + rock_in * 2.5, sy0 + 2.0)
                    var vine_b := Vector2(x + air * (jut_mid + 0.6), smid)
                    var vine_c := Vector2(x + rock_in * 2.0, sy1 - 2.0)
                    draw_polyline(PackedVector2Array([vine_a, vine_b, vine_c]), mid, 2.6)
                    if r1 > 0.45:
                        draw_colored_polygon(PackedVector2Array([
                            vine_b,
                            vine_b + Vector2(air * 6.5, -2.5),
                            vine_b + Vector2(air * 3.5, 4.5),
                        ]), accent)
                "obsidian_pilgrim":
                    # Sharp columnar-basalt prism bevel + dark cleavage + faint ember glint
                    draw_line(Vector2(x + rock_in * in_w, sy0), Vector2(x + air * jut_mid, smid), ink, 2.2)
                    draw_line(Vector2(x + air * jut_top, sy0 + 2.0), Vector2(x + air * jut_mid, smid), rim, 1.6)
                    if r0 > 0.62:
                        draw_line(Vector2(x + rock_in * 3.5, smid - 4.0), Vector2(x + rock_in * 1.5, smid + 5.0), accent, 1.3)
                "silent_crown":
                    # Pale-bone vertical relief pilaster + gothic rib collar + crimson binding
                    draw_line(Vector2(x + air * (jut_top - 0.5), sy0 + 4.0), Vector2(x + air * (jut_bot - 0.5), sy1 - 4.0), rim, 2.0)
                    draw_rect(Rect2(minf(x + rock_in * 6.0, x + air * 2.0), sy1 - 3.0, 8.0, 4.5), mid)
                    if i % 2 == 0:
                        draw_line(Vector2(x + rock_in * 5.0, smid), Vector2(x + air * jut_mid, smid), accent, 1.6)
                _:
                    # Moss Cavern: stepped ashlar stone quoin + mortar notch + hanging moss tuft
                    draw_line(Vector2(x + rock_in * in_w, sy1), Vector2(x + air * jut_bot, sy1), ink, 2.2)
                    draw_line(Vector2(x + air * (jut_top - 0.5), sy0 + 2.0), Vector2(x + air * (jut_mid - 0.5), smid), rim, 1.8)
                    if r1 > 0.50:
                        var tuft := Vector2(x + air * jut_mid, smid + 2.0)
                        draw_line(tuft, tuft + Vector2(air * 1.5, 11.0), rim, 2.0)

        if i_end == count:
            outer_contour.append(Vector2(x + rock_in * 2.0, y1))
        if outer_contour.size() >= 2:
            draw_polyline(outer_contour, ink, 2.4)

        # Top & bottom corner chamfer quoins softening 90-degree stair-step corners
        for end_y: float in [y0, y1]:
            if has_view and (end_y < cull_y0 or end_y > cull_y1):
                continue
            var dir_y := 1.0 if is_equal_approx(end_y, y0) else -1.0
            var quoin := PackedVector2Array([
                Vector2(x + rock_in * 9.0, end_y),
                Vector2(x + air * 3.2, end_y + dir_y * 4.5),
                Vector2(x + rock_in * 2.5, end_y + dir_y * 10.0),
            ])
            draw_colored_polygon(quoin, mid)
            draw_polyline(quoin, ink, 1.8)
