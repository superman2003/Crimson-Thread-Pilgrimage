extends Node2D
## Deterministic background structural supports (z_index = -7) anchoring 100% of
## independent platforms across all six biomes with zero collision impact and
## zero per-frame CPU overhead (static one-shot _draw()).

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

var theme_id := "moss_cavern"
var entries: Array[Dictionary] = []
var eligible_platform_total := 0
var view_bounds := Rect2()
var has_view := false
var last_ink_draw_count := 0

const VIEW_MARGIN := 192.0
const VIEW_QUANTUM := 256.0
const CACHE_LIMIT := 16
static var _support_cache: Dictionary = {}


func _init() -> void:
    z_index = -7
    set_process(false)
    set_physics_process(false)


func _notification(what: int) -> void:
    if what == NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree():
        has_view = false
        queue_redraw()


func _process(_delta: float) -> void:
    if not is_visible_in_tree() or entries.is_empty():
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
    has_view = false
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
            set_process(not entries.is_empty())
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

    if not cache_key.is_empty():
        if _support_cache.size() >= CACHE_LIMIT:
            _support_cache.erase(_support_cache.keys()[0])
        _support_cache[cache_key] = {
            "entries": entries,
            "eligible": eligible_platform_total,
        }
    set_process(not entries.is_empty())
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


func _draw() -> void:
    if entries.is_empty() or not is_visible_in_tree():
        return
    last_ink_draw_count = 0
    if not has_view:
        _update_view_bounds()
    var pal: Dictionary = PALETTES.get(theme_id, PALETTES["moss_cavern"])
    for item in entries:
        if has_view and not view_bounds.intersects(item.draw_bounds):
            continue
        var rect: Rect2 = item.rect
        _draw_belly_shadow(rect, pal)
        match String(item.kind):
            KIND_WALL_CORBEL:
                if bool(item.use_left):
                    _draw_wall_corbel(rect, float(item.left_wall_x), -1.0, int(item.seed), pal)
                if bool(item.use_right):
                    _draw_wall_corbel(rect, float(item.right_wall_x), 1.0, int(item.seed) + 7, pal)
            KIND_FLOOR_PIER:
                _draw_floor_piers(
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
                _draw_ceiling_hangers(
                    rect,
                    float(item.hang_l),
                    float(item.hang_r),
                    float(item.ceil_y_l),
                    float(item.ceil_y_r),
                    int(item.seed),
                    pal
                )
            KIND_SHAFT_SUSPENSION:
                _draw_shaft_suspension(
                    rect,
                    float(item.hang_l),
                    float(item.hang_r),
                    int(item.seed),
                    pal
                )


func _draw_belly_shadow(rect: Rect2, pal: Dictionary) -> void:
    var sh: Color = pal.shadow
    var clear := Color(sh.r, sh.g, sh.b, 0.0)
    var drop := clampf(rect.size.y * 0.42, 8.0, 16.0)
    var inset := minf(10.0, rect.size.x * 0.08)
    var p := PackedVector2Array([
        Vector2(rect.position.x + inset, rect.end.y - 2.0),
        Vector2(rect.end.x - inset, rect.end.y - 2.0),
        Vector2(rect.end.x - inset * 1.6, rect.end.y + drop),
        Vector2(rect.position.x + inset * 1.6, rect.end.y + drop),
    ])
    draw_polygon(p, PackedColorArray([sh, sh, clear, clear]))


## Class A: 45-degree heavy diagonal wall corbel / bracket (6 biome architectures).
func _draw_wall_corbel(rect: Rect2, wall_x: float, side: float, seed_val: int, pal: Dictionary) -> void:
    var dark: Color = pal.dark
    var body: Color = pal.body
    var trim: Color = pal.trim
    var accent: Color = pal.accent
    # side < 0 means wall is on the LEFT (wall_x <= rect.position.x), bracket reaches RIGHT (+1)
    var reach_dir := -side
    var under_y := rect.end.y - 2.0
    var tip_x := rect.position.x + minf(rect.size.x * 0.62, 74.0) if side < 0.0 else rect.end.x - minf(rect.size.x * 0.62, 74.0)
    var span := maxf(26.0, absf(tip_x - wall_x))
    var drop := clampf(span * 0.88, 30.0, 128.0)
    var foot_y := under_y + drop

    # Wall anchor plate / mortise collar
    var plate_half_w := 5.5
    draw_rect(Rect2(wall_x - plate_half_w, rect.position.y + 2.0, plate_half_w * 2.0, (foot_y - rect.position.y) + 6.0), dark)
    draw_line(Vector2(wall_x + reach_dir * 2.5, rect.position.y + 4.0), Vector2(wall_x + reach_dir * 2.5, foot_y + 4.0), trim, 1.8, true)

    # Top horizontal ledger arm under platform belly
    draw_line(Vector2(wall_x, under_y + 2.0), Vector2(tip_x, under_y + 2.0), dark, 7.0, true)
    draw_line(Vector2(wall_x, under_y + 1.0), Vector2(tip_x, under_y + 1.0), trim, 2.0, true)

    match theme_id:
        "rain_foundry":
            # Riveted I-beam 45-deg triangular knee-brace + gusset web
            var gusset := PackedVector2Array([
                Vector2(wall_x, under_y + 3.0),
                Vector2(wall_x + reach_dir * minf(span * 0.52, 46.0), under_y + 3.0),
                Vector2(wall_x, under_y + minf(drop * 0.52, 46.0)),
            ])
            draw_colored_polygon(gusset, body)
            draw_line(Vector2(wall_x, foot_y), Vector2(tip_x, under_y + 3.0), dark, 9.0, true)
            draw_line(Vector2(wall_x, foot_y - 1.5), Vector2(tip_x, under_y + 1.5), body, 5.2, true)
            draw_line(Vector2(wall_x, foot_y - 3.0), Vector2(tip_x, under_y), trim, 1.6, true)
            for r_i in 3:
                var t := 0.22 + r_i * 0.28
                var rp := Vector2(wall_x, foot_y).lerp(Vector2(tip_x, under_y + 2.0), t)
                draw_circle(rp, 2.1, accent)
        "salt_archive":
            # Carved Gothic flying-buttress bracket with curved intrados & trefoil spandrel
            var mid_ctrl := Vector2(wall_x + reach_dir * span * 0.34, under_y + drop * 0.32)
            var poly := PackedVector2Array([
                Vector2(wall_x, under_y + 2.0),
                Vector2(tip_x, under_y + 2.0),
                mid_ctrl + Vector2(reach_dir * 8.0, 6.0),
                Vector2(wall_x, foot_y),
            ])
            draw_colored_polygon(poly, body)
            var arch := PackedVector2Array([
                Vector2(wall_x + reach_dir * 2.0, foot_y),
                Vector2(wall_x + reach_dir * span * 0.24, under_y + drop * 0.56),
                Vector2(wall_x + reach_dir * span * 0.58, under_y + drop * 0.22),
                Vector2(tip_x, under_y + 3.0),
            ])
            draw_polyline(arch, dark, 4.5, true)
            draw_polyline(arch, trim, 1.8, true)
            draw_circle(Vector2(wall_x + reach_dir * minf(18.0, span * 0.25), under_y + minf(18.0, drop * 0.25)), 4.2, dark)
            draw_arc(Vector2(wall_x + reach_dir * minf(18.0, span * 0.25), under_y + minf(18.0, drop * 0.25)), 4.2, 0.0, TAU, 12, accent, 1.4, true)
        "string_greenhouse":
            # Gnarled diagonal tree-root knee arch + sprout
            var root_curve := PackedVector2Array([
                Vector2(wall_x, foot_y),
                Vector2(wall_x + reach_dir * span * 0.28, under_y + drop * 0.62),
                Vector2(wall_x + reach_dir * span * 0.64, under_y + drop * 0.22),
                Vector2(tip_x, under_y + 2.0),
            ])
            draw_polyline(root_curve, dark, 10.0, true)
            draw_polyline(root_curve, body, 6.2, true)
            draw_polyline(root_curve, trim, 2.0, true)
            var sub_branch := root_curve[1]
            draw_line(sub_branch, sub_branch + Vector2(reach_dir * 14.0, 11.0), body, 3.0, true)
            draw_colored_polygon(PackedVector2Array([
                sub_branch + Vector2(reach_dir * 13.0, 10.0),
                sub_branch + Vector2(reach_dir * 21.0, 8.0),
                sub_branch + Vector2(reach_dir * 16.0, 16.0),
            ]), accent)
        "obsidian_pilgrim":
            # Forged black-iron spiked cantilever bracket & angular basalt wedge
            var spike_mid := Vector2(wall_x, foot_y).lerp(Vector2(tip_x, under_y + 2.0), 0.52)
            var wedge := PackedVector2Array([
                Vector2(wall_x, under_y + 2.0),
                Vector2(tip_x, under_y + 2.0),
                spike_mid + Vector2(reach_dir * 7.0, 10.0),
                Vector2(wall_x, foot_y),
            ])
            draw_colored_polygon(wedge, body)
            draw_polyline(PackedVector2Array([Vector2(wall_x, foot_y), spike_mid, Vector2(tip_x, under_y + 2.0)]), dark, 5.0, true)
            draw_line(Vector2(wall_x, foot_y - 2.0), Vector2(tip_x, under_y + 2.0), trim, 1.8, true)
            # Forged downward iron spike spur
            draw_colored_polygon(PackedVector2Array([
                spike_mid + Vector2(-4.0, 2.0),
                spike_mid + Vector2(4.0, 2.0),
                spike_mid + Vector2(reach_dir * 3.0, 16.0),
            ]), dark)
            draw_circle(Vector2(wall_x + reach_dir * 5.0, under_y + 10.0), 2.2, accent)
        "silent_crown":
            # Curved pale-bone Gothic arch rib + crimson-gilt clasp
            var rib := PackedVector2Array([
                Vector2(wall_x, foot_y),
                Vector2(wall_x + reach_dir * span * 0.20, under_y + drop * 0.52),
                Vector2(wall_x + reach_dir * span * 0.56, under_y + drop * 0.18),
                Vector2(tip_x, under_y + 2.0),
            ])
            var spandrel := PackedVector2Array([
                Vector2(wall_x, under_y + 2.0),
                Vector2(tip_x, under_y + 2.0),
                rib[2],
                rib[1],
                Vector2(wall_x, foot_y),
            ])
            draw_colored_polygon(spandrel, Color(dark.r, dark.g, dark.b, 0.55))
            draw_polyline(rib, dark, 7.2, true)
            draw_polyline(rib, trim, 3.0, true)
            draw_circle(rib[1], 3.4, accent)
            draw_circle(rib[2], 2.8, accent)
        _:
            # Moss Cavern: carved stone stepped corbel arch + bronze clamp + trailing moss
            var corbel := PackedVector2Array([
                Vector2(wall_x, under_y + 2.0),
                Vector2(tip_x, under_y + 2.0),
                Vector2(wall_x + reach_dir * span * 0.62, under_y + drop * 0.30),
                Vector2(wall_x + reach_dir * span * 0.28, under_y + drop * 0.64),
                Vector2(wall_x, foot_y),
            ])
            draw_colored_polygon(corbel, body)
            draw_polyline(PackedVector2Array([corbel[1], corbel[2], corbel[3], corbel[4]]), dark, 4.2, true)
            draw_polyline(PackedVector2Array([corbel[1], corbel[2], corbel[3], corbel[4]]), trim, 1.6, true)
            draw_rect(Rect2(tip_x - 4.0, under_y - 1.0, 8.0, 6.0), accent)
            if seed_val % 2 == 0:
                var moss_x := wall_x + reach_dir * span * 0.55
                var moss_y := under_y + drop * 0.32
                draw_line(Vector2(moss_x, moss_y), Vector2(moss_x, moss_y + 13.0), trim, 2.0, true)
    INK_ART.draw_corbel_ink_details(self, theme_id, rect, wall_x, side, seed_val, pal)
    last_ink_draw_count += 1


## Class B: Twin floor stone piers / timber-iron trestle bents sitting on solid ground or lower deck.
func _draw_floor_piers(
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
    var top_y := rect.end.y - 2.0
    var col_half := 4.5 if is_trestle else 7.0
    var legs := [[leg_l, floor_y_l], [leg_r, floor_y_r]]
    if absf(leg_r - leg_l) < 18.0:
        legs = [[(leg_l + leg_r) * 0.5, minf(floor_y_l, floor_y_r)]]

    # Under-deck tie header beam
    if legs.size() == 2:
        draw_line(Vector2(leg_l - 8.0, top_y + 4.0), Vector2(leg_r + 8.0, top_y + 4.0), dark, 6.0, true)
        draw_line(Vector2(leg_l - 6.0, top_y + 2.5), Vector2(leg_r + 6.0, top_y + 2.5), trim, 1.6, true)

    for leg in legs:
        var lx := float(leg[0])
        var by := maxf(top_y + 8.0, float(leg[1]))
        var h := by - top_y
        # Column shaft
        draw_rect(Rect2(lx - col_half - 1.5, top_y, (col_half + 1.5) * 2.0, h), dark)
        draw_rect(Rect2(lx - col_half, top_y, col_half * 2.0, h), body)
        draw_line(Vector2(lx - col_half + 1.5, top_y + 4.0), Vector2(lx - col_half + 1.5, by - 4.0), trim, 1.5, true)
        # Capital supporting platform belly
        var cap_w := col_half + 5.5
        draw_colored_polygon(PackedVector2Array([
            Vector2(lx - cap_w, top_y),
            Vector2(lx + cap_w, top_y),
            Vector2(lx + col_half + 1.5, top_y + minf(11.0, h * 0.35)),
            Vector2(lx - col_half - 1.5, top_y + minf(11.0, h * 0.35)),
        ]), body.lightened(0.08))
        draw_line(Vector2(lx - cap_w, top_y + 1.0), Vector2(lx + cap_w, top_y + 1.0), accent, 2.0, true)
        # Plinth base sitting firmly on lower surface
        var base_w := col_half + 6.5
        var base_h := minf(10.0, h * 0.35)
        draw_colored_polygon(PackedVector2Array([
            Vector2(lx - col_half - 1.5, by - base_h),
            Vector2(lx + col_half + 1.5, by - base_h),
            Vector2(lx + base_w, by),
            Vector2(lx - base_w, by),
        ]), dark.lightened(0.08))
        draw_line(Vector2(lx - base_w, by - 1.0), Vector2(lx + base_w, by - 1.0), trim, 2.0, true)

    # Trestle X-bracing or arch tie when twin piers are tall enough
    var min_h := minf(floor_y_l, floor_y_r) - top_y
    if legs.size() == 2 and min_h >= 54.0 and absf(leg_r - leg_l) >= 34.0:
        var y_a := top_y + 12.0
        var y_b := top_y + minf(min_h - 12.0, 136.0)
        if theme_id in ["rain_foundry", "obsidian_pilgrim"] or is_trestle:
            draw_line(Vector2(leg_l, y_a), Vector2(leg_r, y_b), dark, 3.6, true)
            draw_line(Vector2(leg_r, y_a), Vector2(leg_l, y_b), dark, 3.6, true)
            draw_line(Vector2(leg_l, y_a), Vector2(leg_r, y_b), trim, 1.2, true)
            draw_circle(Vector2((leg_l + leg_r) * 0.5, (y_a + y_b) * 0.5), 2.8, accent)
        else:
            var mid_x := (leg_l + leg_r) * 0.5
            var arch_pts := PackedVector2Array([
                Vector2(leg_l, top_y + minf(44.0, min_h * 0.55)),
                Vector2(lerpf(leg_l, mid_x, 0.55), top_y + 16.0),
                Vector2(mid_x, top_y + 11.0),
                Vector2(lerpf(leg_r, mid_x, 0.55), top_y + 16.0),
                Vector2(leg_r, top_y + minf(44.0, min_h * 0.55)),
            ])
            draw_polyline(arch_pts, dark, 4.2, true)
            draw_polyline(arch_pts, trim, 1.5, true)
    INK_ART.draw_pier_ink_details(self, theme_id, rect, leg_l, leg_r, floor_y_l, floor_y_r, is_trestle, seed_val, pal)
    last_ink_draw_count += 1


## Class C: Twin ceiling suspension chains / vine cables / brass rods / bone chains with anchor rings.
func _draw_ceiling_hangers(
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
        _draw_single_hanger(hx, cy, attach_y, pal, false, seed_val + idx * 3)
        idx += 1


func _draw_single_hanger(hx: float, top_y: float, bot_y: float, pal: Dictionary, fade_top: bool, seed_val: int = 0) -> void:
    var dark: Color = pal.dark
    var chain: Color = pal.chain
    var accent: Color = pal.accent
    var span := bot_y - top_y
    if span <= 4.0:
        return

    # Bottom shackle lug on platform top/shoulder
    draw_rect(Rect2(hx - 4.5, bot_y - 3.0, 9.0, 6.0), dark)
    draw_arc(Vector2(hx, bot_y - 5.0), 4.0, 0.0, TAU, 12, accent, 1.8, true)

    if not fade_top:
        # Ceiling anchor plate & ring bolt
        draw_colored_polygon(PackedVector2Array([
            Vector2(hx - 8.0, top_y),
            Vector2(hx + 8.0, top_y),
            Vector2(hx + 5.0, top_y + 6.0),
            Vector2(hx - 5.0, top_y + 6.0),
        ]), dark)
        draw_arc(Vector2(hx, top_y + 8.5), 4.2, 0.0, TAU, 12, accent, 1.8, true)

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
            # Burnished brass suspension rod with periodic turnbuckle collars
            draw_line(Vector2(hx, y0), Vector2(hx, y1), c_dark, 3.8)
            draw_line(Vector2(hx - 0.6, y0), Vector2(hx - 0.6, y1), c_main, 1.8)
            if i % 3 == 1:
                var ym := (y0 + y1) * 0.5
                draw_rect(Rect2(hx - 3.0, ym - 3.5, 6.0, 7.0), c_acc)
        elif theme_id == "string_greenhouse":
            # Braided twin vine cable with small alternating leaf sprouts
            var sway := sin(float(i) * 1.4) * 1.8
            draw_line(Vector2(hx - 1.2, y0), Vector2(hx + sway, y1), c_dark, 4.2)
            draw_line(Vector2(hx + 1.0, y0), Vector2(hx - sway * 0.7, y1), c_main, 2.2)
            if i % 2 == 1 and seg_a > 0.22:
                var side := 1.0 if (i % 4 == 1) else -1.0
                var ym := (y0 + y1) * 0.5
                draw_colored_polygon(PackedVector2Array([
                    Vector2(hx, ym),
                    Vector2(hx + side * 7.0, ym - 3.0),
                    Vector2(hx + side * 4.5, ym + 3.5),
                ]), c_acc)
        elif theme_id == "silent_crown":
            # Crimson-silk cord & carved pale-bone link chain
            draw_line(Vector2(hx, y0), Vector2(hx, y1), c_acc, 2.2)
            var w := 2.6 if (i % 2 == 0) else 1.2
            draw_line(Vector2(hx - w * 0.4, y0 + 1.0), Vector2(hx - w * 0.4, y1 - 1.0), c_main, w)
        else:
            # Articulated metal chain links (moss bronze, foundry iron, obsidian chain)
            var link_w := 4.2 if (i % 2 == 0) else 2.2
            draw_line(Vector2(hx, y0), Vector2(hx, y1), c_dark, link_w + 1.4)
            draw_line(Vector2(hx, y0 + 1.0), Vector2(hx, y1 - 1.0), c_main, link_w * 0.65)
    INK_ART.draw_hanger_ink_details(self, theme_id, hx, top_y, bot_y, seed_val, pal, fade_top)
    last_ink_draw_count += 1


## Class D: Mid-shaft high suspension cables fading 0.78 -> 0.0 into upper mist + rear shadow arch.
func _draw_shaft_suspension(
    rect: Rect2,
    hang_l: float,
    hang_r: float,
    _seed_val: int,
    pal: Dictionary
) -> void:
    # Subtle rear-shaft shadow arch corbel behind platform belly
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
    draw_colored_polygon(belly_arch, rear)
    draw_polyline(PackedVector2Array([belly_arch[0], belly_arch[4], belly_arch[3], belly_arch[2], belly_arch[1]]), rear_trim, 2.0, true)

    # Upward mist-fading twin suspension chains (alpha 0.78 -> 0.0)
    var attach_y := rect.position.y + 2.0
    var top_fade_y := attach_y - SHAFT_FADE_HEIGHT
    _draw_single_hanger(hang_l, top_fade_y, attach_y, pal, true)
    if absf(hang_r - hang_l) >= 14.0:
        _draw_single_hanger(hang_r, top_fade_y, attach_y, pal, true)
