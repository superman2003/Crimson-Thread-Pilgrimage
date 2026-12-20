extends Node2D
## Direction markers inherit the route's knowledge and visibility lifecycle.
## R15-1 + R21-2: Hand-drawn brass compass arrowheads, dotted brass guide spine,
## and iron/ability gate seal diamonds (C-017) with < 20 non-AA fallback primitives.
const CARTOGRAPHY_ART_PATH := "res://scripts/ui_cartography_art.gd"
static var _cartography_art_present := -1

static func _art() -> Variant:
    if _cartography_art_present == -1:
        _cartography_art_present = 1 if ResourceLoader.exists(CARTOGRAPHY_ART_PATH) else 0
    if _cartography_art_present == 0:
        return null
    return load(CARTOGRAPHY_ART_PATH)

const BRASS_HI := Color(0.86, 0.74, 0.50, 0.94)
const BRASS_DARK := Color(0.30, 0.22, 0.14, 0.92)
const IRON_SEAL := Color(0.16, 0.17, 0.20, 0.96)
const SEAL_AMBER := Color(0.84, 0.61, 0.31, 0.92)
var start := Vector2.ZERO
var finish := Vector2.ZERO
var forward := false
var reverse := false
var gate_kind := "locked"
var tint := Color("b29168")
var last_cue_art_drawn := false

static func state(a: Dictionary, b: Dictionary) -> String:
    var outgoing: Variant=a.get("open",false)
    var incoming: Variant=b.get("open",false)
    var left: bool=outgoing is bool and outgoing
    var right: bool=incoming is bool and incoming
    return "双向可通" if left and right else "仅正向可通" if left else "仅反向可通" if right else "两侧均有门槛"

func configure(a: Vector2,b: Vector2,outgoing: Dictionary,incoming: Dictionary) -> void:
    start=a;finish=b
    forward=outgoing.get("open") is bool and outgoing.get("open",false)
    reverse=incoming.get("open") is bool and incoming.get("open",false)
    var out_kind := String(outgoing.get("kind", ""))
    var in_kind := String(incoming.get("kind", ""))
    gate_kind = "ability" if (out_kind == "ability" or in_kind == "ability") else "locked"
    queue_redraw()

func arrow_tip(point: Vector2,direction: Vector2) -> PackedVector2Array:
    var normal:=Vector2(-direction.y,direction.x)
    return PackedVector2Array([point-direction*6+normal*4,point,point-direction*6-normal*4])

func compass_spearhead(point: Vector2, direction: Vector2) -> PackedVector2Array:
    var normal := Vector2(-direction.y, direction.x)
    return PackedVector2Array([
        point,
        point - direction * 8.2 + normal * 4.2,
        point - direction * 5.6,
        point - direction * 8.2 - normal * 4.2,
    ])

func primitive_budget_count() -> int:
    if not start.is_finite() or not finish.is_finite():
        return 0
    var length := start.distance_to(finish)
    if length < 20.0:
        return 0
    if not forward and not reverse:
        return 5
    var dashes := 3 if length >= 44.0 else 1
    var arrows := (4 if forward else 0) + (4 if reverse else 0)
    return dashes + arrows

func _draw_compass_arrow(tip: Vector2, direction: Vector2, normal: Vector2) -> void:
    var head := compass_spearhead(tip, direction)
    draw_colored_polygon(PackedVector2Array([head[0], head[1], head[2]]), BRASS_HI)
    draw_colored_polygon(PackedVector2Array([head[0], head[2], head[3]]), tint)
    var rim := head.duplicate()
    rim.append(head[0])
    draw_polyline(rim, BRASS_DARK, 1.1)
    var fletch_c := tip - direction * 7.6
    draw_line(fletch_c + normal * 2.1, fletch_c - normal * 2.1, BRASS_HI, 1.2)

func _draw() -> void:
    last_cue_art_drawn = false
    if not start.is_finite() or not finish.is_finite():
        return
    var length := start.distance_to(finish)
    if length < 20.0:
        return
    var direction := start.direction_to(finish)
    var normal := Vector2(-direction.y, direction.x)
    var art: Variant = _art()
    var sheet: Texture2D = art.route_arrow_seal_sheet() if art != null else null
    if sheet != null:
        last_cue_art_drawn = true
        if forward or reverse:
            var mid := start.lerp(finish, 0.5)
            var node_src: Rect2 = art.ROUTE_CUE_RECTS["node"]
            var node_w := clampf(length * 0.24, 14.0, 34.0)
            var node_h := clampf(node_w * (node_src.size.y / node_src.size.x), 5.5, 10.5)
            var spine_tint := Color(minf(1.0, tint.r * 1.16), minf(1.0, tint.g * 1.14), minf(1.0, tint.b * 1.08), 0.88)
            draw_set_transform(mid, direction.angle(), Vector2.ONE)
            draw_texture_rect_region(sheet, Rect2(-node_w * 0.5, -node_h * 0.5, node_w, node_h), node_src, spine_tint)
            draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
            var arrow_src: Rect2 = art.ROUTE_CUE_RECTS["arrow"]
            var arrow_h := clampf(length * 0.16, 13.0, 17.0)
            var arrow_tint := Color(1.0, 0.96, 0.88, 0.96)
            if forward:
                art.draw_centered_slice(self, sheet, arrow_src, start.lerp(finish, 0.65), arrow_h, arrow_tint, false, direction.angle())
            if reverse:
                art.draw_centered_slice(self, sheet, arrow_src, start.lerp(finish, 0.35), arrow_h, arrow_tint, false, (-direction).angle())
        else:
            var center := start.lerp(finish, 0.5)
            var seal_key := "ability" if gate_kind == "ability" else "locked"
            var seal_src: Rect2 = art.ROUTE_CUE_RECTS[seal_key]
            art.draw_centered_slice(self, sheet, seal_src, center, 19.0, Color.WHITE)
        return
    if forward or reverse:
        # Subtle dotted brass guide spine between reverse (0.35) and forward (0.65).
        var spine_col := Color(tint, 0.54)
        var dash_half := direction * minf(2.4, length * 0.03)
        var stops := PackedFloat32Array([0.43, 0.50, 0.57]) if length >= 44.0 else PackedFloat32Array([0.50])
        for t in stops:
            var mid := start.lerp(finish, t)
            draw_line(mid - dash_half, mid + dash_half, spine_col, 1.3)
        if forward:
            _draw_compass_arrow(start.lerp(finish, 0.65), direction, normal)
        if reverse:
            _draw_compass_arrow(start.lerp(finish, 0.35), -direction, -normal)
    else:
        # Forged iron double-bar gate seal diamond at 0.5.
        var center := start.lerp(finish, 0.5)
        var diamond := PackedVector2Array([
            center + direction * 5.6,
            center + normal * 5.0,
            center - direction * 5.6,
            center - normal * 5.0,
        ])
        draw_colored_polygon(diamond, IRON_SEAL)
        var diamond_rim := diamond.duplicate()
        diamond_rim.append(diamond[0])
        draw_polyline(diamond_rim, SEAL_AMBER, 1.25)
        for shift: float in [-1.8, 1.8]:
            var bar_c: Vector2 = center + direction * shift
            draw_line(bar_c - normal * 5.4, bar_c + normal * 5.4, tint, 1.6)
        draw_circle(center, 1.3, BRASS_HI)
