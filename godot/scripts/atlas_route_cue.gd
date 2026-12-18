extends Node2D
## Direction markers inherit the route's knowledge and visibility lifecycle.
## R15-1: Forged cartographic brass compass arrowheads, dotted brass guide spine,
## and forged iron double-bar gate seal diamond (< 20 non-AA draw primitives).
const BRASS_HI := Color(0.86, 0.74, 0.50, 0.94)
const BRASS_DARK := Color(0.30, 0.22, 0.14, 0.92)
const IRON_SEAL := Color(0.16, 0.17, 0.20, 0.96)
const SEAL_AMBER := Color(0.84, 0.61, 0.31, 0.92)
var start := Vector2.ZERO
var finish := Vector2.ZERO
var forward := false
var reverse := false
var tint := Color("b29168")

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
    if not start.is_finite() or not finish.is_finite():
        return
    var length := start.distance_to(finish)
    if length < 20.0:
        return
    var direction := start.direction_to(finish)
    var normal := Vector2(-direction.y, direction.x)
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
