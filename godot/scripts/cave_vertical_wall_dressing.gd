extends Node2D
## Static one-shot vertical cave-wall edge dressing (z_index = 13) covering
## CaveWorld's (z_index = 12) 90-degree razor-cut vertical wall edges with
## biome-specific beveled ashlar stone quoins, riveted foundry wall plates,
## gothic archive book-niche pilasters, gnarled root-bark runners, shattered
## obsidian prism cleats, and bone-silver spire ribs.
## Entire region geometry is compiled into a single batched
## RenderingServer.canvas_item_add_triangle_array() draw call with set_process(false).
## Zero changes to VisibleRockMass or rim_descriptors; zero collision shapes.

const RIMS := preload("res://scripts/cave_rim_geometry.gd")

const MAX_CHUNK_VERTS := 48000
const CACHE_LIMIT := 16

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


class _WallTriBatch extends RefCounted:
    var chunks: Array[Dictionary] = []
    var _pts := PackedVector2Array()
    var _cols := PackedColorArray()
    var _idx := PackedInt32Array()
    var total_tris := 0
    var total_verts := 0

    func _ensure_room(add_verts: int) -> void:
        if _pts.size() + add_verts > MAX_CHUNK_VERTS and not _idx.is_empty():
            _flush_chunk()

    func _flush_chunk() -> void:
        if _idx.is_empty():
            return
        chunks.append({
            "indices": _idx,
            "points": _pts,
            "colors": _cols,
        })
        _pts = PackedVector2Array()
        _cols = PackedColorArray()
        _idx = PackedInt32Array()

    func finish() -> Array[Dictionary]:
        _flush_chunk()
        return chunks

    func add_tri(a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
        if col.a <= 0.004:
            return
        _ensure_room(3)
        var base := _pts.size()
        _pts.append(a)
        _pts.append(b)
        _pts.append(c)
        _cols.append(col)
        _cols.append(col)
        _cols.append(col)
        _idx.append(base)
        _idx.append(base + 1)
        _idx.append(base + 2)
        total_tris += 1
        total_verts += 3

    func add_quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, col: Color) -> void:
        if col.a <= 0.004:
            return
        _ensure_room(4)
        var base := _pts.size()
        _pts.append(a)
        _pts.append(b)
        _pts.append(c)
        _pts.append(d)
        _cols.append(col)
        _cols.append(col)
        _cols.append(col)
        _cols.append(col)
        _idx.append(base)
        _idx.append(base + 1)
        _idx.append(base + 2)
        _idx.append(base)
        _idx.append(base + 2)
        _idx.append(base + 3)
        total_tris += 2
        total_verts += 4

    func add_rect(r: Rect2, col: Color) -> void:
        if col.a <= 0.004 or r.size.x <= 0.0 or r.size.y <= 0.0:
            return
        add_quad(
            r.position,
            Vector2(r.end.x, r.position.y),
            r.end,
            Vector2(r.position.x, r.end.y),
            col
        )

    func add_line(p0: Vector2, p1: Vector2, width: float, col: Color) -> void:
        if col.a <= 0.004 or width <= 0.05:
            return
        var d := p1 - p0
        var length := d.length()
        if length <= 0.15:
            return
        var n := Vector2(-d.y, d.x) * (width * 0.5 / length)
        add_quad(p0 - n, p1 - n, p1 + n, p0 + n, col)

    func add_polyline(pts: PackedVector2Array, width: float, col: Color, closed: bool = false) -> void:
        var count := pts.size()
        if count < 2 or col.a <= 0.004 or width <= 0.05:
            return
        var segs := count if closed else count - 1
        var r := width * 0.45
        for i in range(segs):
            var a := pts[i]
            var b := pts[(i + 1) % count]
            add_line(a, b, width, col)
            if i > 0 and r >= 0.65:
                add_quad(
                    a + Vector2(-r, 0.0),
                    a + Vector2(0.0, -r),
                    a + Vector2(r, 0.0),
                    a + Vector2(0.0, r),
                    col
                )

    func add_disc(center: Vector2, radius: float, col: Color, segs: int = 8) -> void:
        if col.a <= 0.004 or radius <= 0.15:
            return
        var n := maxi(5, segs)
        _ensure_room(n + 1)
        var center_idx := _pts.size()
        _pts.append(center)
        _cols.append(col)
        for i in range(n):
            var ang := float(i) * TAU / float(n)
            _pts.append(center + Vector2(cos(ang), sin(ang)) * radius)
            _cols.append(col)
        for i in range(n):
            _idx.append(center_idx)
            _idx.append(center_idx + 1 + i)
            _idx.append(center_idx + 1 + ((i + 1) % n))
        total_tris += n
        total_verts += n + 1

    func add_rivet(pos: Vector2, radius: float, metal: Color, highlight: Color, ink_col: Color) -> void:
        add_disc(pos + Vector2(0.35, 0.45), radius + 0.75, ink_col, 6)
        add_disc(pos, radius, metal, 6)
        add_disc(pos + Vector2(-radius * 0.28, -radius * 0.28), maxf(0.45, radius * 0.38), highlight, 5)


var theme_id := "moss_cavern"
var vertical_edges: Array[Dictionary] = []
var last_draw_call_count := 0
var last_triangle_count := 0
var last_vertex_count := 0

var _batch_chunks: Array[Dictionary] = []
var _batch_tri_count := 0
var _batch_vert_count := 0

static var _edge_cache: Dictionary = {}
static var _batch_cache: Dictionary = {}


func _init() -> void:
    z_index = 13
    set_process(false)
    set_physics_process(false)


func _notification(what: int) -> void:
    if what == NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree():
        queue_redraw()


func edge_count() -> int:
    return vertical_edges.size()


func configure(level: Node) -> void:
    vertical_edges.clear()
    _batch_chunks.clear()
    _batch_tri_count = 0
    _batch_vert_count = 0
    last_draw_call_count = 0
    last_triangle_count = 0
    last_vertex_count = 0
    if level != null and level.has_method("_art_theme_id"):
        theme_id = String(level._art_theme_id())
    else:
        theme_id = "moss_cavern"
    var config: Dictionary = level.get("config") if level != null and level.get("config") is Dictionary else {}
    var world_w := float(level.get("world_width")) if level != null and level.get("world_width") != null else 8192.0
    var config_id := String(config.get("id", ""))
    var raw_solids: Array = config.get("cave_world", {}).get("solid_rects", [])
    var edge_key := ""
    var batch_key := ""
    if not config_id.is_empty():
        edge_key = "%s:%d:%d" % [config_id, raw_solids.size(), int(world_w)]
        batch_key = "%s:%s" % [edge_key, theme_id]
        if _batch_cache.has(batch_key):
            var cached: Dictionary = _batch_cache[batch_key]
            vertical_edges = cached.edges
            _batch_chunks = cached.chunks
            _batch_tri_count = int(cached.tris)
            _batch_vert_count = int(cached.verts)
            set_process(false)
            queue_redraw()
            return

    if not edge_key.is_empty() and _edge_cache.has(edge_key):
        vertical_edges = _edge_cache[edge_key]
    else:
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
        if not edge_key.is_empty():
            if _edge_cache.size() >= CACHE_LIMIT:
                _edge_cache.erase(_edge_cache.keys()[0])
            _edge_cache[edge_key] = vertical_edges

    _rebuild_static_batch()
    if not batch_key.is_empty():
        if _batch_cache.size() >= CACHE_LIMIT:
            _batch_cache.erase(_batch_cache.keys()[0])
        _batch_cache[batch_key] = {
            "edges": vertical_edges,
            "chunks": _batch_chunks,
            "tris": _batch_tri_count,
            "verts": _batch_vert_count,
        }
    set_process(false)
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


func _rebuild_static_batch() -> void:
    _batch_chunks.clear()
    _batch_tri_count = 0
    _batch_vert_count = 0
    if vertical_edges.is_empty():
        return

    var pal: Dictionary = PALETTES.get(theme_id, PALETTES["moss_cavern"])
    var ink: Color = pal.ink
    var body: Color = pal.body
    var mid: Color = pal.mid
    var rim: Color = pal.rim
    var accent: Color = pal.accent
    var spec := rim.lightened(0.22)
    var alt_body := mid.darkened(0.14)
    var shadow_seam := Color(ink.r, ink.g, ink.b, 0.72)
    var gold_inlay := Color(0.88, 0.74, 0.44, 0.80)
    var amber_glow := Color(0.96, 0.68, 0.24, 0.30)
    var amber_core := Color(0.98, 0.76, 0.30, 0.90)
    var crimson_spine := Color(0.76, 0.20, 0.28, 0.84)

    var module_h := 56.0
    if theme_id == "rain_foundry":
        module_h = 72.0
    elif theme_id == "salt_archive":
        module_h = 64.0
    elif theme_id == "silent_crown":
        module_h = 60.0

    var batch := _WallTriBatch.new()

    for edge in vertical_edges:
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

        var outer_contour := PackedVector2Array()
        outer_contour.append(Vector2(x + rock_in * 2.0, y0))

        for i in range(count):
            var sy0 := y0 + float(i) * step
            var sy1 := sy0 + step
            var smid := (sy0 + sy1) * 0.5
            var iy := int(round(sy0 * 0.25)) + i * 13
            var r0 := _hash01(ix, iy)
            var r1 := _hash01(ix + 19, iy + 7)
            var r2 := _hash01(ix + 37, iy + 23)

            # Outward relief into air stays compact (0.8..4.6px) to match wall-grip collision
            var jut_top := 1.4 + r0 * 2.6
            var jut_mid := 2.0 + r1 * 2.6
            var jut_bot := 1.2 + _hash01(ix, iy + 13) * 2.4
            if i == 0:
                jut_top = 0.8
            if i == count - 1:
                jut_bot = 0.8
            var in_w := clampf(5.8 + r0 * 5.6, 5.2, max_in)
            var in_x := x + rock_in * in_w

            # Two strictly convex trapezoids forming the 5-vertex architectural course
            var p0 := Vector2(in_x, sy0)
            var p1 := Vector2(x + air * jut_top, sy0 + 1.5)
            var p2 := Vector2(x + air * jut_mid, smid)
            var p3 := Vector2(x + air * jut_bot, sy1 - 1.5)
            var p4 := Vector2(in_x, sy1)
            var p_in_mid := Vector2(in_x, smid)
            var block_col := body if (i % 2 == 0) else alt_body
            batch.add_quad(p0, p1, p2, p_in_mid, block_col)
            batch.add_quad(p_in_mid, p2, p3, p4, block_col.darkened(0.05))

            outer_contour.append(p1)
            outer_contour.append(p2)
            outer_contour.append(p3)

            match theme_id:
                "rain_foundry":
                    # Overlapping riveted foundry wall plates + bevelled flange + twin hex bolts
                    var bevel_x0 := x + air * (jut_top - 0.8)
                    var bevel_x1 := x + air * (jut_bot - 0.8)
                    batch.add_line(Vector2(bevel_x0, sy0 + 3.5), Vector2(bevel_x1, sy1 - 3.5), 1.9, rim)
                    batch.add_line(Vector2(x + rock_in * 1.4, sy0 + 4.0), Vector2(x + rock_in * 1.4, sy1 - 4.0), 1.3, shadow_seam)
                    # Heavy horizontal lap-seam flange between riveted plates
                    batch.add_line(Vector2(in_x, sy1 - 1.2), Vector2(x + air * jut_bot, sy1 - 1.2), 2.6, ink)
                    batch.add_line(Vector2(in_x + air * 1.5, sy0 + 2.0), Vector2(x + air * (jut_top - 0.6), sy0 + 2.0), 1.1, spec)
                    # Twin forged bolt heads per plate
                    var bolt_x := x + rock_in * minf(3.6, in_w * 0.45)
                    batch.add_rivet(Vector2(bolt_x, sy0 + 8.5), 1.9, accent, spec, ink)
                    batch.add_rivet(Vector2(bolt_x, sy1 - 8.5), 1.9, accent, spec, ink)
                    if r2 > 0.52 and step >= 42.0:
                        var rust_col := Color(0.28, 0.56, 0.53, 0.50)
                        batch.add_line(Vector2(bolt_x, sy0 + 10.5), Vector2(bolt_x, minf(sy1 - 12.0, sy0 + 24.0)), 1.4, rust_col)
                "salt_archive":
                    # Gothic archive book-niche pilaster + fluted shafts + gilt cornice + tucked folio spines
                    var flute_x := x + rock_in * (in_w * 0.44)
                    batch.add_line(Vector2(flute_x, sy0 + 5.0), Vector2(flute_x, sy1 - 5.0), 1.6, ink)
                    batch.add_line(Vector2(flute_x + air * 1.6, sy0 + 5.5), Vector2(flute_x + air * 1.6, sy1 - 5.5), 1.0, spec)
                    batch.add_line(Vector2(x + air * (jut_top - 0.6), sy0 + 3.0), Vector2(x + air * (jut_mid - 0.6), smid), 1.8, rim)
                    # Carved cornice moulding & gilt astragal fillet
                    batch.add_line(Vector2(in_x, sy1 - 1.4), Vector2(x + air * jut_bot, sy1 - 1.4), 2.0, ink)
                    batch.add_line(Vector2(in_x, sy1 - 3.2), Vector2(x + air * (jut_bot - 0.3), sy1 - 3.2), 1.4, accent)
                    # Recessed gothic book-niche pocket on alternating tall courses
                    if (i % 2 == 0) and step >= 34.0 and in_w >= 6.0:
                        var n_w := clampf(in_w * 0.48, 3.0, 5.4)
                        var n_left := minf(x + rock_in * (n_w + 1.6), x + rock_in * 1.6)
                        var n_top := sy0 + 9.0
                        var n_bot := sy1 - 9.0
                        batch.add_rect(Rect2(n_left, n_top, n_w, n_bot - n_top), shadow_seam)
                        # Pointed gothic arch cap above niche
                        var n_mid_x := n_left + n_w * 0.5
                        batch.add_tri(
                            Vector2(n_left, n_top),
                            Vector2(n_mid_x, n_top - 3.8),
                            Vector2(n_left + n_w, n_top),
                            shadow_seam
                        )
                        # Subtle bound folio spine slivers resting inside niche
                        var spine_y := n_bot - 2.0
                        batch.add_line(Vector2(n_left + 1.0, spine_y), Vector2(n_left + 1.0, n_top + 5.0), 1.3, crimson_spine)
                        if n_w >= 4.0:
                            batch.add_line(Vector2(n_left + 2.8, spine_y), Vector2(n_left + 2.8, n_top + 7.5), 1.2, accent)
                "string_greenhouse":
                    # Gnarled root-bark runners + layered bark striations + glowing amber resin nodes
                    var vine_a := Vector2(x + rock_in * 2.8, sy0 + 2.0)
                    var vine_b := Vector2(x + air * (jut_mid + 0.5), smid)
                    var vine_c := Vector2(x + rock_in * 2.4, sy1 - 2.0)
                    batch.add_polyline(PackedVector2Array([vine_a, vine_b, vine_c]), 3.6, ink)
                    batch.add_polyline(PackedVector2Array([vine_a, vine_b, vine_c]), 2.2, mid)
                    batch.add_line(vine_a + Vector2(air * 0.8, 1.0), vine_b + Vector2(air * 0.4, 0.0), 1.1, rim)
                    if r1 > 0.42:
                        batch.add_tri(
                            vine_b,
                            vine_b + Vector2(air * 6.2, -2.6),
                            vine_b + Vector2(air * 3.4, 4.4),
                            accent
                        )
                    # Glowing amber resin knot tucked along root runner
                    if r0 > 0.46 or (i % 3 == 1):
                        var node_p := Vector2(x + rock_in * 1.6, lerpf(sy0 + 10.0, sy1 - 10.0, r2))
                        batch.add_disc(node_p, 4.4, amber_glow, 7)
                        batch.add_disc(node_p, 2.0, amber_core, 6)
                        batch.add_disc(node_p + Vector2(-0.5, -0.6), 0.75, Color(1.0, 0.96, 0.82, 0.92), 5)
                "obsidian_pilgrim":
                    # Shattered obsidian prism cleats + angular volcanic cleavage + ember glints
                    batch.add_line(Vector2(in_x, sy0), Vector2(x + air * jut_mid, smid), 2.3, ink)
                    batch.add_line(Vector2(in_x, sy1), Vector2(x + air * jut_mid, smid), 1.6, shadow_seam)
                    batch.add_line(Vector2(x + air * jut_top, sy0 + 2.0), Vector2(x + air * jut_mid, smid), 1.7, spec)
                    # Protruding angular prism cleat facet
                    var cleat_p0 := Vector2(x + rock_in * 2.6, smid - 8.0)
                    var cleat_tip := Vector2(x + air * minf(4.6, jut_mid + 1.2), smid - 1.5)
                    var cleat_p2 := Vector2(x + rock_in * 3.2, smid + 7.5)
                    batch.add_tri(cleat_p0, cleat_tip, cleat_p2, mid.lightened(0.08))
                    batch.add_line(cleat_p0, cleat_tip, 1.3, rim)
                    batch.add_line(cleat_tip, cleat_p2, 1.5, ink)
                    if r0 > 0.56:
                        batch.add_line(Vector2(x + rock_in * 3.8, smid - 4.5), Vector2(x + rock_in * 1.4, smid + 5.5), 1.4, accent)
                "silent_crown":
                    # Bone-silver spire ribs + carved collar bosses + inlaid gold hairline + crimson clasps
                    var rib_x := x + air * (jut_top - 0.5)
                    var rib_bot_x := x + air * (jut_bot - 0.5)
                    batch.add_line(Vector2(rib_x, sy0 + 3.5), Vector2(rib_bot_x, sy1 - 3.5), 2.4, rim)
                    batch.add_line(Vector2(rib_x - air * 1.8, sy0 + 4.0), Vector2(rib_bot_x - air * 1.8, sy1 - 4.0), 1.1, gold_inlay)
                    # Gothic rib collar cap between spire courses
                    var collar_x0 := minf(x + rock_in * 6.5, x + air * 2.2)
                    batch.add_rect(Rect2(collar_x0, sy1 - 3.4, 8.5, 4.8), mid)
                    batch.add_line(Vector2(collar_x0, sy1 - 3.4), Vector2(collar_x0 + 8.5, sy1 - 3.4), 1.2, spec)
                    batch.add_line(Vector2(collar_x0, sy1 + 1.4), Vector2(collar_x0 + 8.5, sy1 + 1.4), 1.5, ink)
                    if i % 2 == 0:
                        batch.add_line(Vector2(x + rock_in * 5.2, smid), Vector2(x + air * jut_mid, smid), 1.8, accent)
                        batch.add_disc(Vector2(x + rock_in * 1.6, smid), 1.6, gold_inlay, 6)
                _:
                    # Moss Cavern: beveled ashlar stone quoins + V-shaped mortar notches + moss tufts
                    # Upper chamfer bevel highlight catching cave light
                    batch.add_quad(
                        Vector2(in_x, sy0),
                        Vector2(x + air * jut_top, sy0 + 1.5),
                        Vector2(x + air * (jut_top - 0.8), sy0 + 4.5),
                        Vector2(in_x, sy0 + 3.2),
                        Color(rim.r, rim.g, rim.b, 0.34)
                    )
                    batch.add_line(Vector2(x + air * (jut_top - 0.5), sy0 + 2.0), Vector2(x + air * (jut_mid - 0.5), smid), 1.8, rim)
                    # Recessed mortar bed-joint & triangular V-notch at the air-facing quoin seam
                    batch.add_line(Vector2(in_x, sy1), Vector2(x + air * jut_bot, sy1), 2.3, ink)
                    batch.add_tri(
                        Vector2(x + air * jut_bot, sy1 - 3.2),
                        Vector2(x + rock_in * 2.4, sy1),
                        Vector2(x + air * jut_bot, sy1 + 2.4),
                        ink
                    )
                    if r0 > 0.55:
                        batch.add_line(
                            Vector2(x + rock_in * (in_w * 0.65), smid - 3.0),
                            Vector2(x + rock_in * 1.8, smid + 3.5),
                            1.2,
                            shadow_seam
                        )
                    if r1 > 0.48:
                        var tuft := Vector2(x + air * jut_mid, smid + 2.0)
                        batch.add_tri(
                            tuft + Vector2(-1.2, 0.0),
                            tuft + Vector2(air * 2.2, 0.0),
                            tuft + Vector2(air * 1.4, 11.5),
                            rim
                        )

        outer_contour.append(Vector2(x + rock_in * 2.0, y1))
        if outer_contour.size() >= 2:
            batch.add_polyline(outer_contour, 2.4, ink)

        # Top & bottom corner chamfer quoins softening 90-degree stair-step corners
        for end_y: float in [y0, y1]:
            var dir_y := 1.0 if is_equal_approx(end_y, y0) else -1.0
            var qa := Vector2(x + rock_in * 9.5, end_y)
            var qb := Vector2(x + air * 3.2, end_y + dir_y * 4.5)
            var qc := Vector2(x + rock_in * 2.5, end_y + dir_y * 10.5)
            batch.add_tri(qa, qb, qc, mid)
            batch.add_line(qa, qb, 1.3, rim)
            batch.add_polyline(PackedVector2Array([qa, qb, qc, qa]), 1.8, ink)

    _batch_chunks = batch.finish()
    _batch_tri_count = batch.total_tris
    _batch_vert_count = batch.total_verts


func _draw() -> void:
    if _batch_chunks.is_empty() or not is_visible_in_tree():
        last_draw_call_count = 0
        last_triangle_count = 0
        last_vertex_count = 0
        return
    var ci := get_canvas_item()
    for chunk in _batch_chunks:
        RenderingServer.canvas_item_add_triangle_array(
            ci,
            chunk.indices,
            chunk.points,
            chunk.colors
        )
    last_draw_call_count = _batch_chunks.size()
    last_triangle_count = _batch_tri_count
    last_vertex_count = _batch_vert_count
