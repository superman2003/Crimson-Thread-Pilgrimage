extends Node2D
## Deterministic background structural supports (z_index = -7) anchoring 100% of
## independent platforms across all six biomes with zero collision impact and
## zero per-frame CPU overhead (static one-shot batched triangle array _draw()).

const RIMS := preload("res://scripts/cave_rim_geometry.gd")
const INK_ART := preload("res://scripts/world_structural_ink_art.gd")

const KIND_WALL_CORBEL := "wall_corbel"
const KIND_FLOOR_PIER := "floor_pier"
const KIND_CEILING_HANGER := "ceiling_hanger"
const KIND_SHAFT_SUSPENSION := "shaft_suspension"

const MAX_WALL_GAP := 190.0
const MAX_FLOOR_GAP := 280.0
const MAX_CEILING_GAP := 380.0
const SHAFT_FADE_HEIGHT := 260.0
const MAX_CHUNK_VERTS := 48000
const CACHE_LIMIT := 16

const INK_BLACK := Color(0.018, 0.024, 0.035, 0.94)
const CRIMSON_SILK := Color(0.76, 0.17, 0.24, 0.92)
const GOLD_INLAY := Color(0.90, 0.76, 0.45, 0.86)
const AMBER_GLOW := Color(0.96, 0.68, 0.24, 0.28)
const AMBER_CORE := Color(0.98, 0.77, 0.32, 0.92)
const SALT_PRISM := Color(0.93, 0.91, 0.85, 0.84)

const PALETTES := {
    "moss_cavern": {
        "dark": Color(0.07, 0.11, 0.09, 0.88),
        "body": Color(0.18, 0.25, 0.20, 0.84),
        "trim": Color(0.36, 0.46, 0.31, 0.78),
        "accent": Color(0.56, 0.50, 0.31, 0.76),
        "chain": Color(0.42, 0.39, 0.25, 0.80),
        "shadow": Color(0.03, 0.06, 0.05, 0.56),
    },
    "rain_foundry": {
        "dark": Color(0.06, 0.11, 0.13, 0.90),
        "body": Color(0.16, 0.25, 0.28, 0.86),
        "trim": Color(0.38, 0.53, 0.55, 0.80),
        "accent": Color(0.62, 0.46, 0.31, 0.80),
        "chain": Color(0.33, 0.44, 0.46, 0.82),
        "shadow": Color(0.03, 0.06, 0.08, 0.58),
    },
    "salt_archive": {
        "dark": Color(0.13, 0.11, 0.15, 0.86),
        "body": Color(0.34, 0.31, 0.30, 0.82),
        "trim": Color(0.66, 0.62, 0.54, 0.78),
        "accent": Color(0.76, 0.65, 0.41, 0.78),
        "chain": Color(0.68, 0.59, 0.39, 0.80),
        "shadow": Color(0.07, 0.06, 0.09, 0.52),
    },
    "string_greenhouse": {
        "dark": Color(0.08, 0.12, 0.09, 0.88),
        "body": Color(0.24, 0.22, 0.15, 0.84),
        "trim": Color(0.42, 0.52, 0.30, 0.78),
        "accent": Color(0.56, 0.69, 0.40, 0.74),
        "chain": Color(0.36, 0.46, 0.26, 0.82),
        "shadow": Color(0.04, 0.07, 0.05, 0.54),
    },
    "obsidian_pilgrim": {
        "dark": Color(0.08, 0.07, 0.10, 0.90),
        "body": Color(0.18, 0.16, 0.22, 0.86),
        "trim": Color(0.36, 0.32, 0.40, 0.78),
        "accent": Color(0.72, 0.42, 0.26, 0.76),
        "chain": Color(0.29, 0.26, 0.33, 0.84),
        "shadow": Color(0.04, 0.03, 0.06, 0.60),
    },
    "silent_crown": {
        "dark": Color(0.09, 0.11, 0.16, 0.88),
        "body": Color(0.27, 0.30, 0.38, 0.84),
        "trim": Color(0.64, 0.67, 0.76, 0.80),
        "accent": Color(0.76, 0.31, 0.38, 0.76),
        "chain": Color(0.68, 0.63, 0.54, 0.82),
        "shadow": Color(0.04, 0.05, 0.09, 0.56),
    },
}


class _SupportTriBatch extends RefCounted:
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

    func add_quad_grad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, ca: Color, cb: Color, cc: Color, cd: Color) -> void:
        _ensure_room(4)
        var base := _pts.size()
        _pts.append(a)
        _pts.append(b)
        _pts.append(c)
        _pts.append(d)
        _cols.append(ca)
        _cols.append(cb)
        _cols.append(cc)
        _cols.append(cd)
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
        add_quad(r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), col)

    func add_poly(pts: PackedVector2Array, col: Color) -> void:
        var n := pts.size()
        if n < 3 or col.a <= 0.004:
            return
        if n == 3:
            add_tri(pts[0], pts[1], pts[2], col)
            return
        var tris := Geometry2D.triangulate_polygon(pts)
        if tris.is_empty():
            return
        _ensure_room(n)
        var base := _pts.size()
        for p in pts:
            _pts.append(p)
            _cols.append(col)
        for ti in tris:
            _idx.append(base + ti)
        total_tris += tris.size() / 3
        total_verts += n

    func add_line(p0: Vector2, p1: Vector2, width: float, col: Color) -> void:
        if col.a <= 0.004 or width <= 0.05:
            return
        var d := p1 - p0
        var length := d.length()
        if length <= 0.15:
            return
        var n := Vector2(-d.y, d.x) * (width * 0.5 / length)
        add_quad(p0 - n, p1 - n, p1 + n, p0 + n, col)

    func add_tapered_stroke(p0: Vector2, p1: Vector2, w_start: float, w_mid: float, w_end: float, col: Color) -> void:
        if col.a <= 0.004:
            return
        var d := p1 - p0
        var length := d.length()
        if length <= 0.8:
            return
        var n := Vector2(-d.y, d.x) / length
        var pm := p0.lerp(p1, 0.48)
        var hs := maxf(0.30, w_start * 0.5)
        var hm := maxf(0.40, w_mid * 0.5)
        var he := maxf(0.25, w_end * 0.5)
        _ensure_room(6)
        var base := _pts.size()
        _pts.append(p0 - n * hs)
        _pts.append(pm - n * hm)
        _pts.append(p1 - n * he)
        _pts.append(p1 + n * he)
        _pts.append(pm + n * hm)
        _pts.append(p0 + n * hs)
        for _k in 6:
            _cols.append(col)
        _idx.append(base); _idx.append(base + 1); _idx.append(base + 4)
        _idx.append(base); _idx.append(base + 4); _idx.append(base + 5)
        _idx.append(base + 1); _idx.append(base + 2); _idx.append(base + 3)
        _idx.append(base + 1); _idx.append(base + 3); _idx.append(base + 4)
        total_tris += 4
        total_verts += 6

    func add_polyline(pts: PackedVector2Array, width: float, col: Color, closed: bool = false) -> void:
        var count := pts.size()
        if count < 2 or col.a <= 0.004 or width <= 0.05:
            return
        var segs := count if closed else count - 1
        var r := width * 0.46
        for i in range(segs):
            var a := pts[i]
            var b := pts[(i + 1) % count]
            add_line(a, b, width, col)
            if i > 0 and r >= 0.7:
                add_quad(
                    a + Vector2(-r, 0.0),
                    a + Vector2(0.0, -r),
                    a + Vector2(r, 0.0),
                    a + Vector2(0.0, r),
                    col
                )

    func add_calligraphic_curve(pts: PackedVector2Array, base_width: float, col: Color, taper_ends: bool = true) -> void:
        var n := pts.size()
        if n < 2 or col.a <= 0.004:
            return
        for i in range(n - 1):
            var t0 := float(i) / float(maxi(1, n - 1))
            var t1 := float(i + 1) / float(maxi(1, n - 1))
            var tm := (t0 + t1) * 0.5
            var s0 := lerpf(0.48, 1.18, sin(t0 * PI)) if taper_ends else lerpf(0.88, 1.14, sin(t0 * PI))
            var sm := lerpf(0.58, 1.24, sin(tm * PI)) if taper_ends else 1.08
            var s1 := lerpf(0.42, 1.18, sin(t1 * PI)) if taper_ends else lerpf(0.88, 1.14, sin(t1 * PI))
            add_tapered_stroke(pts[i], pts[i + 1], base_width * s0, base_width * sm, base_width * s1, col)

    func add_disc(center: Vector2, radius: float, col: Color, segs: int = 8) -> void:
        if col.a <= 0.004 or radius <= 0.15:
            return
        var n := maxi(5, segs)
        _ensure_room(n + 1)
        var c_idx := _pts.size()
        _pts.append(center)
        _cols.append(col)
        for i in range(n):
            var ang := float(i) * TAU / float(n)
            _pts.append(center + Vector2(cos(ang), sin(ang)) * radius)
            _cols.append(col)
        for i in range(n):
            _idx.append(c_idx)
            _idx.append(c_idx + 1 + i)
            _idx.append(c_idx + 1 + ((i + 1) % n))
        total_tris += n
        total_verts += n + 1

    func add_ring_arc(center: Vector2, radius: float, width: float, a0: float, a1: float, col: Color, segs: int = 10) -> void:
        if col.a <= 0.004 or radius <= 0.2 or width <= 0.05:
            return
        var steps := maxi(3, segs)
        var r_in := maxf(0.15, radius - width * 0.5)
        var r_out := radius + width * 0.5
        _ensure_room((steps + 1) * 2)
        var base := _pts.size()
        for i in range(steps + 1):
            var t := float(i) / float(steps)
            var ang := lerpf(a0, a1, t)
            var dir := Vector2(cos(ang), sin(ang))
            _pts.append(center + dir * r_in)
            _cols.append(col)
            _pts.append(center + dir * r_out)
            _cols.append(col)
        for i in range(steps):
            var k := base + i * 2
            _idx.append(k); _idx.append(k + 1); _idx.append(k + 3)
            _idx.append(k); _idx.append(k + 3); _idx.append(k + 2)
        total_tris += steps * 2
        total_verts += (steps + 1) * 2

    func add_rivet(pos: Vector2, radius: float, metal: Color, highlight: Color, ink_alpha: float = 0.92) -> void:
        if radius <= 0.4:
            return
        var ink := Color(INK_BLACK.r, INK_BLACK.g, INK_BLACK.b, ink_alpha)
        add_disc(pos + Vector2(0.4, 0.6), radius + 0.85, ink, 7)
        add_disc(pos, radius, metal, 7)
        add_ring_arc(pos, maxf(0.55, radius * 0.66), 1.0, -PI * 0.88, -PI * 0.16, highlight, 4)

    func add_fracture_seam(origin: Vector2, dir: Vector2, length: float, ink_col: Color, hi_col: Color) -> void:
        if length <= 3.0:
            return
        var u := dir.normalized()
        var perp := Vector2(-u.y, u.x)
        var p1 := origin + u * (length * 0.44) + perp * 1.9
        var p2 := origin + u * length - perp * 0.8
        add_tapered_stroke(origin, p1, 2.0, 1.5, 1.1, ink_col)
        add_tapered_stroke(p1, p2, 1.2, 0.9, 0.45, ink_col)
        add_line(origin + perp * 1.1, p1 + perp * 1.1, 1.0, Color(hi_col.r, hi_col.g, hi_col.b, hi_col.a * 0.48))


var theme_id := "moss_cavern"
var entries: Array[Dictionary] = []
var eligible_platform_total := 0
var last_ink_draw_count := 0
var last_draw_call_count := 0
var last_triangle_count := 0
var last_vertex_count := 0

var _batch_chunks: Array[Dictionary] = []
var _batch_tri_count := 0
var _batch_vert_count := 0
var _batch_corbel_passes := 0
var _batch_pier_passes := 0
var _batch_hanger_passes := 0

static var _support_cache: Dictionary = {}


func _init() -> void:
    z_index = -7
    set_process(false)
    set_physics_process(false)


func _notification(what: int) -> void:
    if what == NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree():
        queue_redraw()


func support_count() -> int:
    return entries.size()


func unanchored_count() -> int:
    return maxi(0, eligible_platform_total - entries.size())


func counts_by_kind() -> Dictionary:
    var out := {
        KIND_WALL_CORBEL: 0,
        KIND_FLOOR_PIER: 0,
        KIND_CEILING_HANGER: 0,
        KIND_SHAFT_SUSPENSION: 0,
    }
    for item in entries:
        var k := String(item.get("kind", ""))
        out[k] = int(out.get(k, 0)) + 1
    return out


func configure(level: Node) -> void:
    entries.clear()
    eligible_platform_total = 0
    _batch_chunks.clear()
    _batch_tri_count = 0
    _batch_vert_count = 0
    _batch_corbel_passes = 0
    _batch_pier_passes = 0
    _batch_hanger_passes = 0
    last_ink_draw_count = 0
    last_draw_call_count = 0
    last_triangle_count = 0
    last_vertex_count = 0
    if level != null and level.has_method("_art_theme_id"):
        theme_id = String(level._art_theme_id())
    else:
        theme_id = "moss_cavern"
    var config: Dictionary = level.get("config") if level != null and level.get("config") is Dictionary else {}
    if config.is_empty():
        set_process(false)
        queue_redraw()
        return

    var config_id := String(config.get("id", ""))
    var raw_platforms: Array = config.get("platforms", [])
    var raw_solids: Array = config.get("cave_world", {}).get("solid_rects", [])
    var raw_terrain: Array = config.get("terrain", [])
    var cache_key := ""
    if not config_id.is_empty():
        cache_key = "%s:%s:%d:%d:%d" % [config_id, theme_id, raw_platforms.size(), raw_solids.size(), raw_terrain.size()]
        if _support_cache.has(cache_key):
            var cached: Dictionary = _support_cache[cache_key]
            entries = cached.entries
            eligible_platform_total = int(cached.eligible)
            _batch_chunks = cached.chunks
            _batch_tri_count = int(cached.tris)
            _batch_vert_count = int(cached.verts)
            _batch_corbel_passes = int(cached.corbel_passes)
            _batch_pier_passes = int(cached.pier_passes)
            _batch_hanger_passes = int(cached.hanger_passes)
            set_process(false)
            queue_redraw()
            return

    var solid_rects: Array[Rect2] = []
    var cave: Variant = level.get("cave_world") if level != null else null
    if is_instance_valid(cave) and cave.get("solid_rects") is Array:
        for r in cave.solid_rects:
            if r is Rect2 and r.has_area():
                solid_rects.append(r)
    else:
        for raw in config.get("cave_world", {}).get("solid_rects", []):
            if raw is Array and raw.size() >= 4:
                var r := Rect2(float(raw[0]), float(raw[1]), float(raw[2]), float(raw[3]))
                if r.has_area():
                    solid_rects.append(r)
    var solid_cells := RIMS.grid_index(solid_rects)

    var terrain_segments: Array[Dictionary] = []
    for form in config.get("terrain", []):
        if not (form is Dictionary):
            continue
        var surf: Array = form.get("surface", [])
        for i in range(surf.size() - 1):
            var pa: Variant = surf[i]
            var pb: Variant = surf[i + 1]
            if pa is Array and pb is Array and pa.size() >= 2 and pb.size() >= 2:
                var x0 := float(pa[0])
                var x1 := float(pb[0])
                if x1 > x0 + 0.5:
                    terrain_segments.append({
                        "x0": x0, "y0": float(pa[1]),
                        "x1": x1, "y1": float(pb[1]),
                    })

    var candidates: Array[Dictionary] = []
    var plat_rects: Array[Rect2] = []
    for raw_plat in config.get("platforms", []):
        if not (raw_plat is Dictionary):
            continue
        if raw_plat.has("terrain_id") and not String(raw_plat.get("terrain_id", "")).is_empty():
            continue
        var role := String(raw_plat.get("collision_role", "")).to_lower()
        if role in ["wall", "ceiling", "ungrippable_wall", "decorative", "no_collision"]:
            continue
        var pid := String(raw_plat.get("id", ""))
        if level != null and level.has_method("_is_post_boss_blocker") and bool(level._is_post_boss_blocker(pid)):
            continue
        var arr: Variant = raw_plat.get("rect", [])
        if not (arr is Array) or arr.size() < 4:
            continue
        var rect := Rect2(float(arr[0]), float(arr[1]), float(arr[2]), float(arr[3]))
        if rect.size.x < 16.0 or rect.size.y <= 0.0:
            continue
        candidates.append({
            "id": pid,
            "rect": rect,
            "one_way": role == "one_way",
            "material": String(raw_plat.get("material", "")),
        })
        plat_rects.append(rect)

    eligible_platform_total = candidates.size()
    var plat_cells := RIMS.grid_index(plat_rects)

    for idx in range(candidates.size()):
        var item: Dictionary = candidates[idx]
        var rect: Rect2 = item.rect
        var is_one_way: bool = item.one_way
        var pid: String = item.id
        var seed_val := absi(int(pid.hash()))
        var query_box := Rect2(
            rect.position.x - (MAX_WALL_GAP + 12.0),
            rect.position.y - (MAX_CEILING_GAP + 12.0),
            rect.size.x + (MAX_WALL_GAP + 12.0) * 2.0,
            rect.size.y + MAX_CEILING_GAP + MAX_FLOOR_GAP + 24.0
        )
        var near_solids := RIMS.grid_query(solid_cells, query_box)

        # 1. Probe left & right solid walls (<= 190px)
        var left_gap := INF
        var left_wall_x := rect.position.x
        var right_gap := INF
        var right_wall_x := rect.end.x
        var strut_drop := clampf(rect.size.x * 0.42, 34.0, 118.0)
        for s_idx in near_solids:
            var s := solid_rects[s_idx]
            if s.end.y < rect.end.y + 14.0 or s.position.y > rect.end.y + strut_drop * 0.65:
                continue
            if s.position.x < rect.position.x + 24.0 and s.end.x <= rect.position.x + 38.0:
                var gap := maxf(0.0, rect.position.x - s.end.x)
                if gap <= MAX_WALL_GAP and gap < left_gap:
                    left_gap = gap
                    left_wall_x = minf(s.end.x, rect.position.x)
            if s.end.x > rect.end.x - 24.0 and s.position.x >= rect.end.x - 38.0:
                var gap := maxf(0.0, s.position.x - rect.end.x)
                if gap <= MAX_WALL_GAP and gap < right_gap:
                    right_gap = gap
                    right_wall_x = maxf(s.position.x, rect.end.x)

        # 2. Probe downward solid / terrain / lower-platform deck (<= 280px)
        var inset_x := clampf(rect.size.x * 0.20, 12.0, 52.0)
        var leg_l := rect.position.x + inset_x
        var leg_r := rect.end.x - inset_x
        if leg_r <= leg_l + 8.0:
            leg_l = rect.get_center().x - 10.0
            leg_r = rect.get_center().x + 10.0
        var near_plats := RIMS.grid_query(plat_cells, Rect2(rect.position.x, rect.end.y, rect.size.x, MAX_FLOOR_GAP + 16.0))
        var hit_l := _ray_down(leg_l, rect.end.y, idx, near_solids, solid_rects, terrain_segments, near_plats, plat_rects)
        var hit_r := _ray_down(leg_r, rect.end.y, idx, near_solids, solid_rects, terrain_segments, near_plats, plat_rects)
        var floor_gap := INF
        var floor_y_l := rect.end.y
        var floor_y_r := rect.end.y
        var floor_trestle := false
        if is_finite(float(hit_l.dist)) and is_finite(float(hit_r.dist)):
            floor_gap = maxf(float(hit_l.dist), float(hit_r.dist))
            floor_y_l = float(hit_l.y)
            floor_y_r = float(hit_r.y)
            floor_trestle = bool(hit_l.trestle) or bool(hit_r.trestle)
        else:
            var hit_c := _ray_down(rect.get_center().x, rect.end.y, idx, near_solids, solid_rects, terrain_segments, near_plats, plat_rects)
            if is_finite(float(hit_c.dist)):
                floor_gap = float(hit_c.dist)
                floor_y_l = float(hit_c.y)
                floor_y_r = float(hit_c.y)
                floor_trestle = bool(hit_c.trestle)
                leg_l = rect.get_center().x - minf(18.0, rect.size.x * 0.18)
                leg_r = rect.get_center().x + minf(18.0, rect.size.x * 0.18)

        # 3. Probe upward solid ceiling (<= 380px)
        var hang_inset := clampf(rect.size.x * 0.18, 10.0, 48.0)
        var hang_l := rect.position.x + hang_inset
        var hang_r := rect.end.x - hang_inset
        if hang_r <= hang_l + 6.0:
            hang_l = rect.get_center().x - 8.0
            hang_r = rect.get_center().x + 8.0
        var ceil_l := _ray_up(hang_l, rect.position.y, near_solids, solid_rects)
        var ceil_r := _ray_up(hang_r, rect.position.y, near_solids, solid_rects)
        var ceiling_gap := INF
        var ceil_y_l := rect.position.y
        var ceil_y_r := rect.position.y
        if is_finite(ceil_l) and is_finite(ceil_r):
            ceiling_gap = maxf(rect.position.y - ceil_l, rect.position.y - ceil_r)
            ceil_y_l = ceil_l
            ceil_y_r = ceil_r
        elif is_finite(ceil_l) or is_finite(ceil_r):
            var c_mid := _ray_up(rect.get_center().x, rect.position.y, near_solids, solid_rects)
            if is_finite(c_mid):
                ceiling_gap = maxf(0.0, rect.position.y - c_mid)
                ceil_y_l = c_mid
                ceil_y_r = c_mid

        var min_wall := minf(left_gap, right_gap)
        var chosen_kind := KIND_SHAFT_SUSPENSION
        if not floor_trestle and floor_gap <= 22.0:
            chosen_kind = KIND_FLOOR_PIER
        elif is_one_way and ceiling_gap <= 260.0 and ceiling_gap < min_wall * 1.45:
            chosen_kind = KIND_CEILING_HANGER
        elif min_wall <= MAX_WALL_GAP:
            chosen_kind = KIND_WALL_CORBEL
        elif floor_gap <= MAX_FLOOR_GAP:
            chosen_kind = KIND_FLOOR_PIER
        elif ceiling_gap <= MAX_CEILING_GAP:
            chosen_kind = KIND_CEILING_HANGER
        else:
            chosen_kind = KIND_SHAFT_SUSPENSION

        var use_left := left_gap <= MAX_WALL_GAP and (right_gap > MAX_WALL_GAP or left_gap <= right_gap + 68.0)
        var use_right := right_gap <= MAX_WALL_GAP and (left_gap > MAX_WALL_GAP or right_gap <= left_gap + 68.0)

        var bx0 := rect.position.x - 16.0
        var bx1 := rect.end.x + 16.0
        var by0 := rect.position.y - 8.0
        var by1 := rect.end.y + 24.0
        match chosen_kind:
            KIND_WALL_CORBEL:
                if use_left:
                    bx0 = minf(bx0, left_wall_x - 12.0)
                if use_right:
                    bx1 = maxf(bx1, right_wall_x + 12.0)
                by1 = maxf(by1, rect.end.y + 148.0)
            KIND_FLOOR_PIER:
                by1 = maxf(by1, maxf(floor_y_l, floor_y_r) + 12.0)
            KIND_CEILING_HANGER:
                by0 = minf(by0, minf(ceil_y_l, ceil_y_r) - 12.0)
            KIND_SHAFT_SUSPENSION:
                by0 = minf(by0, rect.position.y - SHAFT_FADE_HEIGHT - 12.0)
                by1 = maxf(by1, rect.end.y + 48.0)

        entries.append({
            "kind": chosen_kind,
            "rect": rect,
            "one_way": is_one_way,
            "seed": seed_val,
            "use_left": use_left,
            "use_right": use_right,
            "left_wall_x": left_wall_x,
            "right_wall_x": right_wall_x,
            "leg_l": leg_l,
            "leg_r": leg_r,
            "floor_y_l": floor_y_l,
            "floor_y_r": floor_y_r,
            "trestle": floor_trestle,
            "hang_l": hang_l,
            "hang_r": hang_r,
            "ceil_y_l": ceil_y_l,
            "ceil_y_r": ceil_y_r,
            "draw_bounds": Rect2(bx0, by0, bx1 - bx0, by1 - by0),
        })

    _rebuild_static_batch()
    if not cache_key.is_empty():
        if _support_cache.size() >= CACHE_LIMIT:
            _support_cache.erase(_support_cache.keys()[0])
        _support_cache[cache_key] = {
            "entries": entries,
            "eligible": eligible_platform_total,
            "chunks": _batch_chunks,
            "tris": _batch_tri_count,
            "verts": _batch_vert_count,
            "corbel_passes": _batch_corbel_passes,
            "pier_passes": _batch_pier_passes,
            "hanger_passes": _batch_hanger_passes,
        }
    set_process(false)
    queue_redraw()


static func _ray_down(
    x: float,
    from_y: float,
    self_idx: int,
    near_solids: PackedInt32Array,
    solid_rects: Array[Rect2],
    terrain_segments: Array[Dictionary],
    near_plats: PackedInt32Array,
    plat_rects: Array[Rect2]
) -> Dictionary:
    var best_y := INF
    var is_trestle := false
    for s_idx in near_solids:
        var s := solid_rects[s_idx]
        if x < s.position.x - 4.0 or x > s.end.x + 4.0:
            continue
        if s.position.y >= from_y - 14.0 and s.position.y - from_y <= MAX_FLOOR_GAP:
            var hit_y := maxf(from_y, s.position.y)
            if hit_y < best_y:
                best_y = hit_y
                is_trestle = false
    for seg in terrain_segments:
        var x0 := float(seg.x0)
        var x1 := float(seg.x1)
        if x < x0 or x > x1:
            continue
        var t := clampf((x - x0) / maxf(1.0, x1 - x0), 0.0, 1.0)
        var ty := lerpf(float(seg.y0), float(seg.y1), t)
        if ty >= from_y - 14.0 and ty - from_y <= MAX_FLOOR_GAP:
            var hit_y := maxf(from_y, ty)
            if hit_y < best_y:
                best_y = hit_y
                is_trestle = false
    for p_idx in near_plats:
        if p_idx == self_idx:
            continue
        var p := plat_rects[p_idx]
        if x < p.position.x + 4.0 or x > p.end.x - 4.0:
            continue
        if p.position.y >= from_y + 18.0 and p.position.y - from_y <= MAX_FLOOR_GAP:
            if p.position.y < best_y:
                best_y = p.position.y
                is_trestle = true
    if not is_finite(best_y):
        return {"dist": INF, "y": from_y, "trestle": false}
    return {"dist": maxf(0.0, best_y - from_y), "y": best_y, "trestle": is_trestle}


static func _ray_up(x: float, from_y: float, near_solids: PackedInt32Array, solid_rects: Array[Rect2]) -> float:
    var best_y := -INF
    for s_idx in near_solids:
        var s := solid_rects[s_idx]
        if x < s.position.x - 4.0 or x > s.end.x + 4.0:
            continue
        if s.end.y <= from_y + 14.0 and from_y - s.end.y <= MAX_CEILING_GAP:
            var hit_y := minf(from_y, s.end.y)
            if hit_y > best_y:
                best_y = hit_y
    return best_y if is_finite(best_y) else INF


func _rebuild_static_batch() -> void:
    _batch_chunks.clear()
    _batch_tri_count = 0
    _batch_vert_count = 0
    _batch_corbel_passes = 0
    _batch_pier_passes = 0
    _batch_hanger_passes = 0
    if entries.is_empty():
        return

    var batch := _SupportTriBatch.new()
    var pal: Dictionary = PALETTES.get(theme_id, PALETTES["moss_cavern"])
    for item in entries:
        var rect: Rect2 = item.rect
        _batch_belly_shadow(batch, rect, pal)
        match String(item.kind):
            KIND_WALL_CORBEL:
                if bool(item.use_left):
                    _batch_wall_corbel(batch, rect, float(item.left_wall_x), -1.0, int(item.seed), pal)
                if bool(item.use_right):
                    _batch_wall_corbel(batch, rect, float(item.right_wall_x), 1.0, int(item.seed) + 7, pal)
            KIND_FLOOR_PIER:
                _batch_floor_piers(
                    batch,
                    rect,
                    float(item.leg_l),
                    float(item.leg_r),
                    float(item.floor_y_l),
                    float(item.floor_y_r),
                    bool(item.trestle),
                    int(item.seed),
                    pal
                )
            KIND_CEILING_HANGER:
                _batch_ceiling_hangers(
                    batch,
                    rect,
                    float(item.hang_l),
                    float(item.hang_r),
                    float(item.ceil_y_l),
                    float(item.ceil_y_r),
                    int(item.seed),
                    pal
                )
            KIND_SHAFT_SUSPENSION:
                _batch_shaft_suspension(
                    batch,
                    rect,
                    float(item.hang_l),
                    float(item.hang_r),
                    int(item.seed),
                    pal
                )

    _batch_chunks = batch.finish()
    _batch_tri_count = batch.total_tris
    _batch_vert_count = batch.total_verts


func _draw() -> void:
    if _batch_chunks.is_empty() or not is_visible_in_tree():
        last_ink_draw_count = 0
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
    last_ink_draw_count = _batch_corbel_passes + _batch_pier_passes + _batch_hanger_passes
    var biome := INK_ART.canonical_biome(theme_id)
    for _c in _batch_corbel_passes:
        INK_ART._record_pass("corbel", biome)
    for _p in _batch_pier_passes:
        INK_ART._record_pass("pier", biome)
    for _h in _batch_hanger_passes:
        INK_ART._record_pass("hanger", biome)


func _batch_belly_shadow(batch: _SupportTriBatch, rect: Rect2, pal: Dictionary) -> void:
    var sh: Color = pal.shadow
    var clear := Color(sh.r, sh.g, sh.b, 0.0)
    var drop := clampf(rect.size.y * 0.42, 8.0, 16.0)
    var inset := minf(10.0, rect.size.x * 0.08)
    batch.add_quad_grad(
        Vector2(rect.position.x + inset, rect.end.y - 2.0),
        Vector2(rect.end.x - inset, rect.end.y - 2.0),
        Vector2(rect.end.x - inset * 1.6, rect.end.y + drop),
        Vector2(rect.position.x + inset * 1.6, rect.end.y + drop),
        sh, sh, clear, clear
    )


## Class A: 45-degree heavy diagonal wall corbel / bracket (6 biome architectures).
func _batch_wall_corbel(batch: _SupportTriBatch, rect: Rect2, wall_x: float, side: float, seed_val: int, pal: Dictionary) -> void:
    var dark: Color = pal.dark
    var body: Color = pal.body
    var trim: Color = pal.trim
    var accent: Color = pal.accent
    var spec := trim.lightened(0.26)
    var ink := Color(INK_BLACK.r, INK_BLACK.g, INK_BLACK.b, 0.90)
    var reach_dir := -side
    var under_y := rect.end.y - 2.0
    var tip_x := rect.position.x + minf(rect.size.x * 0.62, 74.0) if side < 0.0 else rect.end.x - minf(rect.size.x * 0.62, 74.0)
    var span := maxf(26.0, absf(tip_x - wall_x))
    var drop := clampf(span * 0.88, 30.0, 128.0)
    var foot_y := under_y + drop

    # Wall anchor plate / mortise collar + calligraphic ink contour
    var plate_half_w := 5.5
    batch.add_rect(Rect2(wall_x - plate_half_w, rect.position.y + 2.0, plate_half_w * 2.0, (foot_y - rect.position.y) + 6.0), dark)
    batch.add_line(Vector2(wall_x + reach_dir * 2.5, rect.position.y + 4.0), Vector2(wall_x + reach_dir * 2.5, foot_y + 4.0), 1.8, trim)
    batch.add_tapered_stroke(Vector2(wall_x, rect.position.y + 2.0), Vector2(wall_x, foot_y + 6.0), 2.2, 3.4, 1.8, ink)

    # Top horizontal ledger arm under platform belly + specular bearing lip
    batch.add_line(Vector2(wall_x, under_y + 2.0), Vector2(tip_x, under_y + 2.0), 7.0, dark)
    batch.add_line(Vector2(wall_x, under_y + 1.0), Vector2(tip_x, under_y + 1.0), 2.0, trim)
    batch.add_tapered_stroke(Vector2(wall_x, under_y + 2.2), Vector2(tip_x + reach_dir * 3.0, under_y + 2.2), 3.2, 2.5, 1.3, ink)
    batch.add_line(Vector2(wall_x + reach_dir * 4.0, under_y + 0.4), Vector2(tip_x - reach_dir * 2.0, under_y + 0.4), 1.3, Color(spec.r, spec.g, spec.b, 0.72))

    # Corner shoulder gusset plate & rivets
    var gusset_w := minf(22.0, span * 0.36)
    var gusset_h := minf(22.0, drop * 0.36)
    var c_p0 := Vector2(wall_x + reach_dir * 2.0, under_y + 3.0)
    var c_p1 := Vector2(wall_x + reach_dir * gusset_w, under_y + 3.0)
    var c_p2 := Vector2(wall_x + reach_dir * (gusset_w * 0.58), under_y + gusset_h * 0.58)
    var c_p3 := Vector2(wall_x + reach_dir * 2.0, under_y + gusset_h)
    batch.add_quad(c_p0, c_p1, c_p2, c_p3, body.darkened(0.16))
    batch.add_calligraphic_curve(PackedVector2Array([c_p1, c_p2, c_p3]), 2.2, ink)

    var brace_mid := Vector2(wall_x + reach_dir * span * 0.42, under_y + drop * 0.44)

    match theme_id:
        "rain_foundry":
            # Riveted gusset web + cross-braced I-beam flanges + wall pipe collars
            var g_w := minf(span * 0.54, 48.0)
            var g_h := minf(drop * 0.54, 48.0)
            batch.add_tri(
                Vector2(wall_x, under_y + 3.0),
                Vector2(wall_x + reach_dir * g_w, under_y + 3.0),
                Vector2(wall_x, under_y + g_h),
                body
            )
            var hole_c := Vector2(wall_x + reach_dir * g_w * 0.28, under_y + g_h * 0.30)
            batch.add_disc(hole_c, clampf(g_w * 0.14, 2.5, 5.2), dark, 8)
            batch.add_ring_arc(hole_c, clampf(g_w * 0.14, 2.5, 5.2), 1.3, 0.0, TAU, trim, 8)
            # Cross-braced I-beam diagonal with rolled outer flanges
            batch.add_line(Vector2(wall_x, foot_y), Vector2(tip_x, under_y + 3.0), 9.4, dark)
            batch.add_line(Vector2(wall_x, foot_y - 1.5), Vector2(tip_x, under_y + 1.5), 5.2, body)
            batch.add_line(Vector2(wall_x, foot_y - 3.6), Vector2(tip_x, under_y - 0.5), 1.7, trim)
            batch.add_line(Vector2(wall_x, foot_y + 2.4), Vector2(tip_x, under_y + 5.2), 1.5, ink)
            # Secondary horizontal & vertical cross-truss struts inside knee
            var sp := Vector2(wall_x, foot_y).lerp(Vector2(tip_x, under_y + 2.0), 0.50)
            batch.add_line(Vector2(wall_x + reach_dir * 2.0, sp.y), sp, 3.2, dark)
            batch.add_line(Vector2(wall_x + reach_dir * 2.0, sp.y - 0.8), sp - Vector2(0.0, 0.8), 1.3, trim)
            batch.add_line(Vector2(sp.x, under_y + 3.0), sp, 3.2, dark)
            # Wall pipe collars clasping vertical foundry conduit
            for py_t: float in [0.24, 0.76]:
                var py := lerpf(under_y + 8.0, foot_y - 4.0, py_t)
                batch.add_rect(Rect2(wall_x - 6.8, py - 2.6, 13.6, 5.2), body.lightened(0.08))
                batch.add_line(Vector2(wall_x - 6.8, py - 2.6), Vector2(wall_x + 6.8, py - 2.6), 1.2, spec)
                batch.add_line(Vector2(wall_x - 6.8, py + 2.6), Vector2(wall_x + 6.8, py + 2.6), 1.4, ink)
            for r_i in 3:
                var t := 0.22 + float(r_i) * 0.28
                var rp := Vector2(wall_x, foot_y).lerp(Vector2(tip_x, under_y + 2.0), t)
                batch.add_rivet(rp, 2.0, accent, spec)
            batch.add_tapered_stroke(sp + Vector2(0.0, 2.0), sp + Vector2(0.0, 14.0), 2.4, 1.4, 0.5, Color(0.28, 0.58, 0.54, 0.62))
        "salt_archive":
            # Ribbed Gothic flying-buttress spandrel + scroll volute + salt-crystal encrustation
            var mid_ctrl := Vector2(wall_x + reach_dir * span * 0.34, under_y + drop * 0.32)
            batch.add_poly(PackedVector2Array([
                Vector2(wall_x, under_y + 2.0),
                Vector2(tip_x, under_y + 2.0),
                mid_ctrl + Vector2(reach_dir * 8.0, 6.0),
                Vector2(wall_x, foot_y),
            ]), body)
            var arch := PackedVector2Array([
                Vector2(wall_x + reach_dir * 2.0, foot_y),
                Vector2(wall_x + reach_dir * span * 0.22, under_y + drop * 0.58),
                Vector2(wall_x + reach_dir * span * 0.56, under_y + drop * 0.24),
                Vector2(tip_x, under_y + 3.0),
            ])
            var inner_rib := PackedVector2Array([
                Vector2(wall_x + reach_dir * 3.0, foot_y - 9.0),
                Vector2(wall_x + reach_dir * span * 0.20, under_y + drop * 0.46),
                Vector2(wall_x + reach_dir * span * 0.48, under_y + drop * 0.16),
                Vector2(tip_x - reach_dir * 8.0, under_y + 3.0),
            ])
            batch.add_polyline(arch, 5.0, dark)
            batch.add_polyline(arch, 2.0, trim)
            batch.add_polyline(inner_rib, 2.2, accent)
            var vol_c := Vector2(wall_x + reach_dir * minf(18.0, span * 0.25), under_y + minf(18.0, drop * 0.25))
            batch.add_disc(vol_c, 4.4, dark, 8)
            batch.add_ring_arc(vol_c, 4.4, 1.5, 0.0, TAU, accent, 10)
            batch.add_ring_arc(vol_c, 5.4, 1.5, 0.0, PI * 1.45, ink, 8)
            # Faceted salt-crystal shard cluster on flying buttress shoulder
            var cb := Vector2(wall_x + reach_dir * span * 0.48, under_y + drop * 0.34)
            var cr := PackedVector2Array([cb, cb + Vector2(reach_dir * 4.5, -5.5), cb + Vector2(reach_dir * 7.5, 1.5), cb + Vector2(reach_dir * 2.0, 4.0)])
            batch.add_quad(cr[0], cr[1], cr[2], cr[3], SALT_PRISM)
            batch.add_calligraphic_curve(PackedVector2Array([cr[0], cr[1], cr[2], cr[3], cr[0]]), 1.3, ink, false)
        "string_greenhouse":
            # Braided twin ironwood root arches + glowing amber resin knots + leaf sprouts
            var root_a := PackedVector2Array([
                Vector2(wall_x, foot_y),
                Vector2(wall_x + reach_dir * span * 0.28, under_y + drop * 0.62),
                Vector2(wall_x + reach_dir * span * 0.64, under_y + drop * 0.22),
                Vector2(tip_x, under_y + 2.0),
            ])
            var root_b := PackedVector2Array([
                Vector2(wall_x, foot_y - 12.0),
                Vector2(wall_x + reach_dir * span * 0.22, under_y + drop * 0.48),
                Vector2(wall_x + reach_dir * span * 0.56, under_y + drop * 0.29),
                Vector2(tip_x - reach_dir * 6.0, under_y + 3.0),
            ])
            batch.add_polyline(root_a, 10.2, dark)
            batch.add_polyline(root_a, 6.2, body)
            batch.add_polyline(root_b, 5.4, dark)
            batch.add_polyline(root_b, 3.0, trim)
            batch.add_polyline(root_a, 1.8, trim)
            var sub_b := root_a[1]
            batch.add_line(sub_b, sub_b + Vector2(reach_dir * 14.0, 11.0), 3.0, body)
            batch.add_tri(
                sub_b + Vector2(reach_dir * 13.0, 10.0),
                sub_b + Vector2(reach_dir * 21.0, 8.0),
                sub_b + Vector2(reach_dir * 16.0, 16.0),
                accent
            )
            # Glowing amber resin knot cradled in braided root crotch
            var knot := root_a[1].lerp(root_b[1], 0.5)
            batch.add_disc(knot, 6.4, AMBER_GLOW, 8)
            batch.add_disc(knot, 2.8, AMBER_CORE, 7)
            batch.add_disc(knot + Vector2(-0.7, -0.8), 1.0, Color(1.0, 0.96, 0.84, 0.92), 5)
            var tendril := PackedVector2Array([
                brace_mid + Vector2(reach_dir * 3.0, 2.0),
                brace_mid + Vector2(reach_dir * 11.0, 8.0),
                brace_mid + Vector2(reach_dir * 8.0, 15.0),
                brace_mid + Vector2(reach_dir * 4.0, 12.5),
            ])
            batch.add_calligraphic_curve(tendril, 2.0, ink)
        "obsidian_pilgrim":
            # Chamfered basalt cantilever wedge + forged iron tie-collars + downward spur
            var spike_mid := Vector2(wall_x, foot_y).lerp(Vector2(tip_x, under_y + 2.0), 0.52)
            batch.add_poly(PackedVector2Array([
                Vector2(wall_x, under_y + 2.0),
                Vector2(tip_x, under_y + 2.0),
                spike_mid + Vector2(reach_dir * 7.0, 10.0),
                Vector2(wall_x, foot_y),
            ]), body)
            batch.add_polyline(PackedVector2Array([Vector2(wall_x, foot_y), spike_mid, Vector2(tip_x, under_y + 2.0)]), 5.0, dark)
            batch.add_line(Vector2(wall_x, foot_y - 2.0), Vector2(tip_x, under_y + 2.0), 1.8, trim)
            # Forged iron tie-collar clamping diagonal basalt strut
            var col_p := Vector2(wall_x, foot_y).lerp(Vector2(tip_x, under_y + 2.0), 0.34)
            batch.add_quad(
                col_p + Vector2(-4.5, -5.0),
                col_p + Vector2(4.5, -2.5),
                col_p + Vector2(3.5, 5.0),
                col_p + Vector2(-5.5, 2.5),
                dark.lightened(0.08)
            )
            batch.add_rivet(col_p, 1.8, accent, spec)
            # Forged downward iron spike spur + basalt fracture & ember inlay
            batch.add_tri(
                spike_mid + Vector2(-4.0, 2.0),
                spike_mid + Vector2(4.0, 2.0),
                spike_mid + Vector2(reach_dir * 3.0, 16.5),
                dark
            )
            batch.add_fracture_seam(Vector2(wall_x + reach_dir * 7.0, under_y + 12.0), Vector2(reach_dir * 0.7, 0.7), 16.0, ink, accent)
            batch.add_line(brace_mid + Vector2(-2.0, 2.0), brace_mid + Vector2(reach_dir * 2.5, 12.0), 1.4, Color(accent.r, accent.g, accent.b, 0.78))
        "silent_crown":
            # Inlaid bone-and-gold Gothic lancet rib arch + vaulted spandrel + crimson clasp
            var rib := PackedVector2Array([
                Vector2(wall_x, foot_y),
                Vector2(wall_x + reach_dir * span * 0.20, under_y + drop * 0.52),
                Vector2(wall_x + reach_dir * span * 0.56, under_y + drop * 0.18),
                Vector2(tip_x, under_y + 2.0),
            ])
            batch.add_poly(PackedVector2Array([
                Vector2(wall_x, under_y + 2.0),
                Vector2(tip_x, under_y + 2.0),
                rib[2],
                rib[1],
                Vector2(wall_x, foot_y),
            ]), Color(dark.r, dark.g, dark.b, 0.56))
            batch.add_polyline(rib, 7.4, dark)
            batch.add_polyline(rib, 3.2, trim)
            batch.add_polyline(rib, 1.2, GOLD_INLAY)
            # Gilded trefoil eyelet in spandrel & crimson binding knot
            var eye_c := Vector2(wall_x + reach_dir * minf(16.0, span * 0.24), under_y + minf(16.0, drop * 0.24))
            batch.add_ring_arc(eye_c, 4.0, 1.4, 0.0, TAU, GOLD_INLAY, 8)
            batch.add_disc(rib[1], 3.3, accent, 7)
            batch.add_disc(rib[2], 2.7, GOLD_INLAY, 7)
            var bind_p := Vector2(wall_x + reach_dir * span * 0.38, under_y + drop * 0.34)
            batch.add_line(bind_p + Vector2(-3.5, -2.5), bind_p + Vector2(3.5, 2.5), 2.2, CRIMSON_SILK)
            batch.add_ring_arc(bind_p, 4.2, 1.4, 0.0, TAU, ink, 8)
        _:
            # Moss Cavern: stepped limestone corbel + moss-draped haunch brackets + bronze clamp
            var corbel := PackedVector2Array([
                Vector2(wall_x, under_y + 2.0),
                Vector2(tip_x, under_y + 2.0),
                Vector2(wall_x + reach_dir * span * 0.62, under_y + drop * 0.30),
                Vector2(wall_x + reach_dir * span * 0.28, under_y + drop * 0.64),
                Vector2(wall_x, foot_y),
            ])
            batch.add_poly(corbel, body)
            # Carved haunch step brackets beneath the soffit
            batch.add_quad(
                corbel[2],
                corbel[2] + Vector2(reach_dir * 7.5, -3.5),
                corbel[2] + Vector2(reach_dir * 4.5, 5.0),
                corbel[2] + Vector2(-reach_dir * 3.0, 5.5),
                body.lightened(0.08)
            )
            batch.add_polyline(PackedVector2Array([corbel[1], corbel[2], corbel[3], corbel[4]]), 4.2, dark)
            batch.add_polyline(PackedVector2Array([corbel[1], corbel[2], corbel[3], corbel[4]]), 1.6, trim)
            batch.add_rect(Rect2(tip_x - 4.0, under_y - 1.0, 8.0, 6.0), accent)
            batch.add_fracture_seam(brace_mid + Vector2(-reach_dir * 4.0, -5.0), Vector2(reach_dir * 0.5, 1.0), 14.0, ink, trim)
            for m_i in 2:
                var mx := wall_x + reach_dir * span * (0.34 + float(m_i) * 0.28 + float(seed_val % 3) * 0.03)
                var my := under_y + drop * (0.48 - float(m_i) * 0.16)
                var m_len := 10.0 + float((seed_val + m_i * 5) % 8)
                batch.add_tapered_stroke(Vector2(mx, my), Vector2(mx + reach_dir * 1.5, my + m_len), 3.4, 2.2, 0.6, trim.darkened(0.16))
                batch.add_tapered_stroke(Vector2(mx - 1.0, my), Vector2(mx, my + m_len + 1.5), 1.5, 1.1, 0.4, ink)

    # Diagonal calligraphic ink spine & forged corner rivets
    batch.add_calligraphic_curve(
        PackedVector2Array([Vector2(wall_x + reach_dir * 1.5, foot_y), brace_mid, Vector2(tip_x, under_y + 2.5)]),
        2.8,
        ink
    )
    batch.add_rivet(Vector2(wall_x + reach_dir * 6.5, under_y + 8.0), 2.0, accent, spec)
    batch.add_rivet(Vector2(wall_x + reach_dir * (gusset_w * 0.68), under_y + 6.5), 1.7, accent, spec)
    batch.add_rivet(Vector2(tip_x - reach_dir * 3.5, under_y + 3.0), 2.1, accent, spec)
    _batch_corbel_passes += 1


## Class B: Six-biome colonnades, trusses, root arches & basalt piers sitting on solid ground or lower deck.
func _batch_floor_piers(
    batch: _SupportTriBatch,
    rect: Rect2,
    leg_l: float,
    leg_r: float,
    floor_y_l: float,
    floor_y_r: float,
    is_trestle: bool,
    seed_val: int,
    pal: Dictionary
) -> void:
    var alpha_scale := 0.68 if is_trestle else 0.92
    var dark := Color(pal.dark.r, pal.dark.g, pal.dark.b, pal.dark.a * alpha_scale)
    var body := Color(pal.body.r, pal.body.g, pal.body.b, pal.body.a * alpha_scale)
    var trim := Color(pal.trim.r, pal.trim.g, pal.trim.b, pal.trim.a * alpha_scale)
    var accent := Color(pal.accent.r, pal.accent.g, pal.accent.b, pal.accent.a * alpha_scale)
    var ink := Color(INK_BLACK.r, INK_BLACK.g, INK_BLACK.b, 0.90 * alpha_scale)
    var spec := trim.lightened(0.24)
    var gold_a := Color(GOLD_INLAY.r, GOLD_INLAY.g, GOLD_INLAY.b, GOLD_INLAY.a * alpha_scale)
    var top_y := rect.end.y - 2.0
    var col_half := 4.5 if is_trestle else 7.2
    var legs := [[leg_l, floor_y_l], [leg_r, floor_y_r]]
    if absf(leg_r - leg_l) < 18.0:
        legs = [[(leg_l + leg_r) * 0.5, minf(floor_y_l, floor_y_r)]]

    # Under-deck tie header beam
    if legs.size() == 2:
        batch.add_line(Vector2(leg_l - 8.0, top_y + 4.0), Vector2(leg_r + 8.0, top_y + 4.0), 6.2, dark)
        batch.add_line(Vector2(leg_l - 6.0, top_y + 2.5), Vector2(leg_r + 6.0, top_y + 2.5), 1.7, trim)
        if theme_id == "silent_crown":
            batch.add_line(Vector2(leg_l - 5.0, top_y + 5.4), Vector2(leg_r + 5.0, top_y + 5.4), 1.1, gold_a)

    for idx in range(legs.size()):
        var lx := float(legs[idx][0])
        var by := maxf(top_y + 8.0, float(legs[idx][1]))
        var h := by - top_y
        var cap_w := col_half + 5.8
        var base_w := col_half + 7.2
        var neck_h := minf(12.0, h * 0.35)
        var base_h := minf(11.0, h * 0.35)

        # Column shaft body per biome architecture
        match theme_id:
            "rain_foundry":
                # Rolled steel I-beam column with recessed dark web & bright outer flanges + pipe collars
                batch.add_rect(Rect2(lx - col_half - 1.5, top_y, (col_half + 1.5) * 2.0, h), dark)
                batch.add_rect(Rect2(lx - col_half * 0.55, top_y, col_half * 1.10, h), body.darkened(0.18))
                batch.add_rect(Rect2(lx - col_half, top_y, 2.6, h), body.lightened(0.12))
                batch.add_rect(Rect2(lx + col_half - 2.6, top_y, 2.6, h), body.lightened(0.06))
                batch.add_line(Vector2(lx - col_half + 0.8, top_y + 4.0), Vector2(lx - col_half + 0.8, by - 4.0), 1.4, spec)
                # Riveted triangular capital gusset plates flanking column neck
                batch.add_tri(Vector2(lx - cap_w - 2.0, top_y + 1.0), Vector2(lx - col_half, top_y + 1.0), Vector2(lx - col_half, top_y + neck_h + 6.0), body)
                batch.add_tri(Vector2(lx + cap_w + 2.0, top_y + 1.0), Vector2(lx + col_half, top_y + 1.0), Vector2(lx + col_half, top_y + neck_h + 6.0), body)
                # Flanged cast-iron pipe collars along shaft
                var col_step := 38.0
                var collar_y := top_y + 26.0
                while collar_y < by - 16.0:
                    batch.add_rect(Rect2(lx - col_half - 3.2, collar_y - 2.5, (col_half + 3.2) * 2.0, 5.0), body.lightened(0.10))
                    batch.add_line(Vector2(lx - col_half - 3.2, collar_y - 2.5), Vector2(lx + col_half + 3.2, collar_y - 2.5), 1.1, spec)
                    batch.add_line(Vector2(lx - col_half - 3.2, collar_y + 2.5), Vector2(lx + col_half + 3.2, collar_y + 2.5), 1.4, ink)
                    collar_y += col_step
            "string_greenhouse":
                # Braided ironwood root column with flared root-buttress plinth & amber resin knot
                batch.add_rect(Rect2(lx - col_half - 1.2, top_y, (col_half + 1.2) * 2.0, h), dark)
                var segs := maxi(3, ceili(h / 28.0))
                var braid_a := PackedVector2Array()
                var braid_b := PackedVector2Array()
                for s_i in range(segs + 1):
                    var t := float(s_i) / float(segs)
                    var sy := lerpf(top_y + 4.0, by - 4.0, t)
                    var twist := sin(t * PI * 3.0 + float(seed_val % 5)) * (col_half * 0.55)
                    braid_a.append(Vector2(lx + twist, sy))
                    braid_b.append(Vector2(lx - twist, sy))
                batch.add_polyline(braid_a, col_half * 0.95, body)
                batch.add_polyline(braid_b, col_half * 0.85, body.lightened(0.08))
                batch.add_polyline(braid_a, 1.5, trim)
                # Glowing amber resin knot at capital crown
                var amber_p := Vector2(lx, top_y + minf(9.0, h * 0.25))
                batch.add_disc(amber_p, 5.6, Color(AMBER_GLOW.r, AMBER_GLOW.g, AMBER_GLOW.b, AMBER_GLOW.a * alpha_scale), 7)
                batch.add_disc(amber_p, 2.5, Color(AMBER_CORE.r, AMBER_CORE.g, AMBER_CORE.b, AMBER_CORE.a * alpha_scale), 6)
            "obsidian_pilgrim":
                # Chamfered hexagonal basalt pier (3-facet vertical prism lighting) + forged iron tie-collars
                var third_w := col_half * 0.66
                batch.add_rect(Rect2(lx - col_half - 1.6, top_y, (col_half + 1.6) * 2.0, h), dark)
                batch.add_rect(Rect2(lx - col_half, top_y, third_w, h), body.darkened(0.18))
                batch.add_rect(Rect2(lx - col_half + third_w, top_y, third_w, h), body)
                batch.add_rect(Rect2(lx + col_half - third_w, top_y, third_w, h), body.lightened(0.14))
                batch.add_line(Vector2(lx - col_half + third_w, top_y + 3.0), Vector2(lx - col_half + third_w, by - 3.0), 1.3, ink)
                batch.add_line(Vector2(lx + col_half - third_w, top_y + 3.0), Vector2(lx + col_half - third_w, by - 3.0), 1.3, trim)
                # Forged iron tie-collars with rivets banding basalt prism
                var tie_y := top_y + 28.0
                while tie_y < by - 16.0:
                    batch.add_rect(Rect2(lx - col_half - 2.8, tie_y - 3.0, (col_half + 2.8) * 2.0, 6.0), dark.lightened(0.08))
                    batch.add_line(Vector2(lx - col_half - 2.8, tie_y - 3.0), Vector2(lx + col_half + 2.8, tie_y - 3.0), 1.2, trim)
                    batch.add_rivet(Vector2(lx, tie_y), 1.6, accent, spec, 0.85 * alpha_scale)
                    tie_y += 42.0
            "silent_crown":
                # Inlaid bone-and-gold lancet colonnade shaft with golden vertical flutes
                batch.add_rect(Rect2(lx - col_half - 1.5, top_y, (col_half + 1.5) * 2.0, h), dark)
                batch.add_rect(Rect2(lx - col_half, top_y, col_half * 2.0, h), body)
                batch.add_line(Vector2(lx - col_half + 1.6, top_y + 4.0), Vector2(lx - col_half + 1.6, by - 4.0), 1.6, trim)
                batch.add_line(Vector2(lx, top_y + 6.0), Vector2(lx, by - 6.0), 1.3, gold_a)
                batch.add_line(Vector2(lx + col_half - 1.8, top_y + 6.0), Vector2(lx + col_half - 1.8, by - 6.0), 1.0, Color(trim.r, trim.g, trim.b, trim.a * 0.55))
            _:
                # Moss Cavern & Salt Archive masonry drum column shaft
                batch.add_rect(Rect2(lx - col_half - 1.5, top_y, (col_half + 1.5) * 2.0, h), dark)
                batch.add_rect(Rect2(lx - col_half, top_y, col_half * 2.0, h), body)
                batch.add_line(Vector2(lx - col_half + 1.5, top_y + 4.0), Vector2(lx - col_half + 1.5, by - 4.0), 1.5, trim)
                if theme_id == "salt_archive":
                    batch.add_line(Vector2(lx, top_y + 5.0), Vector2(lx, by - 5.0), 1.3, ink)

        # Biome-specific capital supporting platform belly
        if theme_id == "moss_cavern":
            # Carved bell-capital (abacus slab + flared bell echinus + bronze necking ring)
            batch.add_rect(Rect2(lx - cap_w - 1.2, top_y, (cap_w + 1.2) * 2.0, 3.6), body.lightened(0.14))
            batch.add_quad(
                Vector2(lx - cap_w, top_y + 3.4),
                Vector2(lx + cap_w, top_y + 3.4),
                Vector2(lx + col_half + 1.4, top_y + neck_h + 2.0),
                Vector2(lx - col_half - 1.4, top_y + neck_h + 2.0),
                body.lightened(0.06)
            )
            batch.add_rect(Rect2(lx - col_half - 2.4, top_y + neck_h + 1.0, (col_half + 2.4) * 2.0, 3.0), accent)
        elif theme_id == "salt_archive":
            # Salt-crystal capital (flared limestone echinus + crystalline crown shards)
            batch.add_quad(
                Vector2(lx - cap_w, top_y),
                Vector2(lx + cap_w, top_y),
                Vector2(lx + col_half + 1.5, top_y + neck_h),
                Vector2(lx - col_half - 1.5, top_y + neck_h),
                body.lightened(0.10)
            )
            var salt_a := Color(SALT_PRISM.r, SALT_PRISM.g, SALT_PRISM.b, SALT_PRISM.a * alpha_scale)
            batch.add_tri(Vector2(lx - cap_w + 1.0, top_y + 3.0), Vector2(lx - cap_w - 3.5, top_y + 9.0), Vector2(lx - col_half, top_y + neck_h), salt_a)
            batch.add_tri(Vector2(lx + cap_w - 1.0, top_y + 3.0), Vector2(lx + cap_w + 3.5, top_y + 9.0), Vector2(lx + col_half, top_y + neck_h), salt_a)
        elif theme_id == "silent_crown":
            # Inlaid bone-and-gold lancet capital crown
            batch.add_quad(
                Vector2(lx - cap_w - 1.0, top_y),
                Vector2(lx + cap_w + 1.0, top_y),
                Vector2(lx + col_half + 1.2, top_y + neck_h),
                Vector2(lx - col_half - 1.2, top_y + neck_h),
                trim
            )
            batch.add_line(Vector2(lx - cap_w, top_y + 2.0), Vector2(lx + cap_w, top_y + 2.0), 1.8, gold_a)
            batch.add_disc(Vector2(lx, top_y + neck_h * 0.52), 2.3, accent, 6)
        else:
            batch.add_quad(
                Vector2(lx - cap_w, top_y),
                Vector2(lx + cap_w, top_y),
                Vector2(lx + col_half + 1.5, top_y + neck_h),
                Vector2(lx - col_half - 1.5, top_y + neck_h),
                body.lightened(0.08)
            )
        batch.add_line(Vector2(lx - cap_w, top_y + 1.0), Vector2(lx + cap_w, top_y + 1.0), 2.0, accent)

        # Stepped stone / bolted iron plinth base sitting firmly on lower surface
        var step_h := minf(5.5, base_h * 0.5)
        batch.add_quad(
            Vector2(lx - col_half - 2.4, by - base_h),
            Vector2(lx + col_half + 2.4, by - base_h),
            Vector2(lx + base_w - 2.0, by - step_h),
            Vector2(lx - base_w + 2.0, by - step_h),
            body.darkened(0.06)
        )
        batch.add_rect(Rect2(lx - base_w, by - step_h, base_w * 2.0, step_h), dark.lightened(0.08))
        batch.add_line(Vector2(lx - base_w, by - 1.0), Vector2(lx + base_w, by - 1.0), 2.0, trim)

        # Calligraphic ink verticals, necking ring, rivets & ashlar drum joints
        batch.add_tapered_stroke(Vector2(lx - col_half - 1.5, top_y + 2.0), Vector2(lx - col_half - 1.5, by - 2.0), 2.4, 2.0, 2.5, ink)
        batch.add_tapered_stroke(Vector2(lx + col_half + 1.5, top_y + 2.0), Vector2(lx + col_half + 1.5, by - 2.0), 2.0, 1.6, 2.2, ink)
        var neck_y := top_y + neck_h
        batch.add_tapered_stroke(Vector2(lx - cap_w, top_y + 0.5), Vector2(lx + cap_w, top_y + 0.5), 1.8, 2.6, 1.8, ink)
        batch.add_line(Vector2(lx - col_half - 2.2, neck_y), Vector2(lx + col_half + 2.2, neck_y), 2.0, ink)
        batch.add_rivet(Vector2(lx, top_y + minf(5.5, h * 0.18)), 1.8, accent, spec, 0.85 * alpha_scale)
        batch.add_line(Vector2(lx - col_half - 2.2, by - base_h), Vector2(lx + col_half + 2.2, by - base_h), 1.8, ink)
        batch.add_tapered_stroke(Vector2(lx - base_w - 1.0, by), Vector2(lx + base_w + 1.0, by), 1.6, 2.8, 1.6, ink)

        if h >= 36.0:
            var cy := top_y + 22.0
            var c_idx := 0
            while cy < by - 14.0:
                batch.add_line(Vector2(lx - col_half, cy), Vector2(lx + col_half, cy), 1.5, ink)
                batch.add_line(Vector2(lx - col_half + 1.0, cy + 1.2), Vector2(lx + col_half * 0.5, cy + 1.2), 1.0, Color(spec.r, spec.g, spec.b, 0.42))
                if (seed_val + idx + c_idx) % 2 == 0:
                    batch.add_fracture_seam(Vector2(lx - 1.5, cy), Vector2(0.25, 1.0), minf(11.0, by - cy - 4.0), ink, trim)
                if theme_id == "salt_archive" and c_idx == 0:
                    batch.add_tri(Vector2(lx + col_half, cy), Vector2(lx + col_half + 4.5, cy - 3.5), Vector2(lx + col_half + 3.0, cy + 3.5), Color(0.92, 0.90, 0.84, 0.72 * alpha_scale))
                elif theme_id == "rain_foundry" and c_idx == 0:
                    batch.add_rivet(Vector2(lx - col_half + 2.5, cy - 4.0), 1.5, accent, spec, 0.8 * alpha_scale)
                    batch.add_rivet(Vector2(lx + col_half - 2.5, cy - 4.0), 1.5, accent, spec, 0.8 * alpha_scale)
                elif theme_id == "moss_cavern" and c_idx == 0:
                    batch.add_tapered_stroke(Vector2(lx - col_half, cy), Vector2(lx - col_half - 2.0, cy + 9.0), 2.6, 1.7, 0.5, trim)
                cy += 26.0
                c_idx += 1

    # Twin-pier X-bracing, pointed lancet arcade, or braided root arch
    var min_h := minf(floor_y_l, floor_y_r) - top_y
    if legs.size() == 2 and min_h >= 54.0 and absf(leg_r - leg_l) >= 34.0:
        var mid_x := (leg_l + leg_r) * 0.5
        var y_a := top_y + 12.0
        var y_b := top_y + minf(min_h - 12.0, 136.0)
        if theme_id in ["rain_foundry", "obsidian_pilgrim"] or is_trestle:
            batch.add_line(Vector2(leg_l, y_a), Vector2(leg_r, y_b), 3.8, dark)
            batch.add_line(Vector2(leg_r, y_a), Vector2(leg_l, y_b), 3.8, dark)
            batch.add_line(Vector2(leg_l, y_a), Vector2(leg_r, y_b), 1.3, trim)
            batch.add_line(Vector2(leg_r, y_a), Vector2(leg_l, y_b), 1.1, trim)
            var mid_y := (y_a + y_b) * 0.5
            var plate := PackedVector2Array([
                Vector2(mid_x - 6.8, mid_y),
                Vector2(mid_x, mid_y - 6.8),
                Vector2(mid_x + 6.8, mid_y),
                Vector2(mid_x, mid_y + 6.8),
            ])
            batch.add_quad(plate[0], plate[1], plate[2], plate[3], body.darkened(0.10))
            batch.add_calligraphic_curve(PackedVector2Array([plate[0], plate[1], plate[2], plate[3], plate[0]]), 1.6, ink, false)
            batch.add_rivet(Vector2(mid_x, mid_y), 2.1, accent, spec, 0.88 * alpha_scale)
        else:
            var apex_y := top_y + (7.5 if theme_id in ["salt_archive", "silent_crown"] else 11.0)
            var arch_pts := PackedVector2Array([
                Vector2(leg_l, top_y + minf(46.0, min_h * 0.55)),
                Vector2(lerpf(leg_l, mid_x, 0.52), top_y + 17.0),
                Vector2(mid_x, apex_y),
                Vector2(lerpf(leg_r, mid_x, 0.52), top_y + 17.0),
                Vector2(leg_r, top_y + minf(46.0, min_h * 0.55)),
            ])
            batch.add_polyline(arch_pts, 4.6, dark)
            batch.add_polyline(arch_pts, 1.8, trim)
            if theme_id == "silent_crown":
                batch.add_polyline(arch_pts, 1.0, gold_a)
                batch.add_tri(Vector2(mid_x - 4.0, apex_y), Vector2(mid_x + 4.0, apex_y), Vector2(mid_x, apex_y + 9.0), gold_a)
            elif theme_id == "string_greenhouse":
                batch.add_disc(Vector2(mid_x, apex_y + 1.0), 5.2, Color(AMBER_GLOW.r, AMBER_GLOW.g, AMBER_GLOW.b, AMBER_GLOW.a * alpha_scale), 7)
                batch.add_disc(Vector2(mid_x, apex_y + 1.0), 2.2, Color(AMBER_CORE.r, AMBER_CORE.g, AMBER_CORE.b, AMBER_CORE.a * alpha_scale), 6)
            else:
                batch.add_quad(
                    Vector2(mid_x - 4.5, apex_y - 3.5),
                    Vector2(mid_x + 4.5, apex_y - 3.5),
                    Vector2(mid_x + 3.0, apex_y + 4.5),
                    Vector2(mid_x - 3.0, apex_y + 4.5),
                    accent
                )
    _batch_pier_passes += 1


## Class C: Twin ceiling suspension chains / vine cables / brass rods / bone chains with anchor rings.
func _batch_ceiling_hangers(
    batch: _SupportTriBatch,
    rect: Rect2,
    hang_l: float,
    hang_r: float,
    ceil_y_l: float,
    ceil_y_r: float,
    seed_val: int,
    pal: Dictionary
) -> void:
    var attach_y := rect.position.y + 2.0
    var idx := 0
    for pair in [[hang_l, ceil_y_l], [hang_r, ceil_y_r]]:
        var hx := float(pair[0])
        var cy := minf(attach_y - 6.0, float(pair[1]))
        _batch_single_hanger(batch, hx, cy, attach_y, pal, false, seed_val + idx * 3)
        idx += 1


func _batch_single_hanger(batch: _SupportTriBatch, hx: float, top_y: float, bot_y: float, pal: Dictionary, fade_top: bool, seed_val: int = 0) -> void:
    var dark: Color = pal.dark
    var chain: Color = pal.chain
    var trim: Color = pal.trim
    var accent: Color = pal.accent
    var spec := trim.lightened(0.28)
    var ink := Color(INK_BLACK.r, INK_BLACK.g, INK_BLACK.b, 0.90)
    var span := bot_y - top_y
    if span <= 4.0:
        return

    # Bottom clevis shackle lug on platform shoulder + forged rivets
    var lug := PackedVector2Array([
        Vector2(hx - 6.5, bot_y + 1.0),
        Vector2(hx - 4.8, bot_y - 4.5),
        Vector2(hx + 4.8, bot_y - 4.5),
        Vector2(hx + 6.5, bot_y + 1.0),
    ])
    batch.add_quad(lug[0], lug[1], lug[2], lug[3], pal.body.darkened(0.15))
    batch.add_calligraphic_curve(PackedVector2Array([lug[0], lug[1], lug[2], lug[3]]), 1.8, ink, false)
    batch.add_rivet(Vector2(hx - 3.6, bot_y - 1.5), 1.5, accent, spec)
    batch.add_rivet(Vector2(hx + 3.6, bot_y - 1.5), 1.5, accent, spec)
    batch.add_ring_arc(Vector2(hx, bot_y - 5.0), 4.0, 1.8, 0.0, TAU, accent, 10)
    batch.add_ring_arc(Vector2(hx, bot_y - 5.2), 4.6, 1.4, 0.0, TAU, ink, 10)

    if not fade_top:
        batch.add_quad(
            Vector2(hx - 8.0, top_y),
            Vector2(hx + 8.0, top_y),
            Vector2(hx + 5.0, top_y + 6.0),
            Vector2(hx - 5.0, top_y + 6.0),
            dark
        )
        batch.add_rivet(Vector2(hx - 5.2, top_y + 2.8), 1.5, accent, spec)
        batch.add_rivet(Vector2(hx + 5.2, top_y + 2.8), 1.5, accent, spec)
        batch.add_ring_arc(Vector2(hx, top_y + 8.5), 4.2, 1.8, 0.0, TAU, accent, 10)
        batch.add_ring_arc(Vector2(hx, top_y + 8.5), 4.8, 1.5, 0.0, TAU, ink, 10)

    var steps := maxi(4, ceili(span / 18.0))
    for i in range(steps):
        var t0 := float(i) / float(steps)
        var t1 := float(i + 1) / float(steps)
        var y0 := lerpf(bot_y - 6.0, top_y + (0.0 if fade_top else 9.0), t0)
        var y1 := lerpf(bot_y - 6.0, top_y + (0.0 if fade_top else 9.0), t1)
        var a0 := lerpf(0.78, 0.0, t0) if fade_top else chain.a
        var a1 := lerpf(0.78, 0.0, t1) if fade_top else chain.a
        var seg_a := (a0 + a1) * 0.5
        var c_dark := Color(dark.r, dark.g, dark.b, seg_a * 0.95)
        var c_main := Color(chain.r, chain.g, chain.b, seg_a)
        var c_acc := Color(accent.r, accent.g, accent.b, seg_a * 0.88)

        if theme_id == "salt_archive":
            batch.add_line(Vector2(hx, y0), Vector2(hx, y1), 3.8, c_dark)
            batch.add_line(Vector2(hx - 0.6, y0), Vector2(hx - 0.6, y1), 1.8, c_main)
            if i % 3 == 1:
                var ym := (y0 + y1) * 0.5
                batch.add_rect(Rect2(hx - 3.0, ym - 3.5, 6.0, 7.0), c_acc)
        elif theme_id == "string_greenhouse":
            var sway := sin(float(i) * 1.4) * 1.8
            batch.add_line(Vector2(hx - 1.2, y0), Vector2(hx + sway, y1), 4.2, c_dark)
            batch.add_line(Vector2(hx + 1.0, y0), Vector2(hx - sway * 0.7, y1), 2.2, c_main)
            if i % 2 == 1 and seg_a > 0.22:
                var side := 1.0 if (i % 4 == 1) else -1.0
                var ym := (y0 + y1) * 0.5
                batch.add_tri(Vector2(hx, ym), Vector2(hx + side * 7.0, ym - 3.0), Vector2(hx + side * 4.5, ym + 3.5), c_acc)
        elif theme_id == "silent_crown":
            batch.add_line(Vector2(hx, y0), Vector2(hx, y1), 2.2, c_acc)
            var w := 2.6 if (i % 2 == 0) else 1.2
            batch.add_line(Vector2(hx - w * 0.4, y0 + 1.0), Vector2(hx - w * 0.4, y1 - 1.0), w, c_main)
        else:
            var link_w := 4.2 if (i % 2 == 0) else 2.2
            batch.add_line(Vector2(hx, y0), Vector2(hx, y1), link_w + 1.4, c_dark)
            batch.add_line(Vector2(hx, y0 + 1.0), Vector2(hx, y1 - 1.0), link_w * 0.65, c_main)

    # Biome-specific mid-span turnbuckle / clasp / patina detail
    if span >= 46.0:
        var mid_y := lerpf(bot_y - 14.0, top_y + 18.0, 0.42 if fade_top else 0.50)
        var mid_a := 0.52 if fade_top else 0.90
        var mid_ink := Color(ink.r, ink.g, ink.b, mid_a)
        match theme_id:
            "rain_foundry", "obsidian_pilgrim":
                var bk := PackedVector2Array([
                    Vector2(hx - 4.2, mid_y - 6.0),
                    Vector2(hx + 4.2, mid_y - 6.0),
                    Vector2(hx + 3.2, mid_y + 6.0),
                    Vector2(hx - 3.2, mid_y + 6.0),
                ])
                batch.add_quad(bk[0], bk[1], bk[2], bk[3], Color(pal.body.r, pal.body.g, pal.body.b, mid_a))
                batch.add_calligraphic_curve(PackedVector2Array([bk[0], bk[1], bk[2], bk[3], bk[0]]), 1.6, mid_ink, false)
                batch.add_rivet(Vector2(hx, mid_y), 1.8, accent, spec, mid_a)
            "salt_archive":
                batch.add_ring_arc(Vector2(hx, mid_y), 4.2, 1.8, 0.0, TAU, mid_ink, 8)
                batch.add_line(Vector2(hx - 1.2, mid_y - 7.0), Vector2(hx - 1.2, mid_y + 7.0), 1.2, Color(spec.r, spec.g, spec.b, mid_a * 0.8))
            "silent_crown":
                batch.add_disc(Vector2(hx, mid_y), 3.4, Color(CRIMSON_SILK.r, CRIMSON_SILK.g, CRIMSON_SILK.b, mid_a), 7)
                batch.add_ring_arc(Vector2(hx, mid_y), 3.8, 1.4, 0.0, TAU, mid_ink, 8)
            _:
                if (seed_val % 2) == 0:
                    batch.add_tapered_stroke(Vector2(hx + 1.5, mid_y), Vector2(hx + 4.0, mid_y + 10.0), 2.4, 1.5, 0.5, Color(trim.r, trim.g, trim.b, mid_a))
    _batch_hanger_passes += 1


## Class D: Mid-shaft high suspension cables fading 0.78 -> 0.0 into upper mist + rear shadow arch.
func _batch_shaft_suspension(
    batch: _SupportTriBatch,
    rect: Rect2,
    hang_l: float,
    hang_r: float,
    seed_val: int,
    pal: Dictionary
) -> void:
    var rear := Color(pal.dark.r, pal.dark.g, pal.dark.b, 0.44)
    var rear_trim := Color(pal.trim.r, pal.trim.g, pal.trim.b, 0.28)
    var cx := rect.get_center().x
    var half_w := rect.size.x * 0.46
    var under_y := rect.end.y - 2.0
    var arch_drop := clampf(rect.size.x * 0.22, 18.0, 42.0)
    var belly_arch := PackedVector2Array([
        Vector2(cx - half_w, under_y),
        Vector2(cx + half_w, under_y),
        Vector2(cx + half_w * 0.62, under_y + arch_drop * 0.65),
        Vector2(cx, under_y + arch_drop),
        Vector2(cx - half_w * 0.62, under_y + arch_drop * 0.65),
    ])
    batch.add_poly(belly_arch, rear)
    batch.add_polyline(PackedVector2Array([belly_arch[0], belly_arch[4], belly_arch[3], belly_arch[2], belly_arch[1]]), 2.0, rear_trim)

    var attach_y := rect.position.y + 2.0
    var top_fade_y := attach_y - SHAFT_FADE_HEIGHT
    _batch_single_hanger(batch, hang_l, top_fade_y, attach_y, pal, true, seed_val)
    if absf(hang_r - hang_l) >= 14.0:
        _batch_single_hanger(batch, hang_r, top_fade_y, attach_y, pal, true, seed_val + 3)
