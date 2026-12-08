extends Node2D
## W04 / R8-5: subtle stone-seam micro-glint, displaced material grain, and faint
## draft dust leaking through a disguised entrance seam (zero 46px spoiler glow rings).
## Dims once the hidden room has been found.
const LIGHT := Color("f3d9a0")
const SEAM_SHADOW := Color(0.05, 0.06, 0.08, 1.0)
const DECORATIVE_MOTION := preload("res://scripts/decorative_motion.gd")
const MATERIAL_STYLES := {
    "ch01": {"kind": "moss", "tint": Color("c1d5a2")},
    "ch02": {"kind": "steam", "tint": Color("e7b58c")},
    "ch03": {"kind": "paper", "tint": Color("e5d5af")},
    "ch04": {"kind": "root", "tint": Color("b7d5a3")},
    "ch05": {"kind": "ash", "tint": Color("b7b8d3")},
    "ch06": {"kind": "thread", "tint": Color("d9bfda")},
}
const DEFAULT_STYLE := {"kind": "thread", "tint": LIGHT}
var _cached_style: Dictionary = {}
var _cached_region := ""
var clue_id := ""
var found := false:
    set(value):
        found=value
        if is_inside_tree():
            set_process(not found and is_visible_in_tree())
            queue_redraw()
var elapsed := 0.0
var _motion := DECORATIVE_MOTION.new()
var _last_motion_enabled := true
var crack: PackedVector2Array
var _micro_splits: Array[PackedVector2Array] = []
var _grain_offsets: PackedVector2Array = PackedVector2Array()

func _ready() -> void:
    z_index = 3
    _last_motion_enabled = DECORATIVE_MOTION.enabled
    set_process(not found and is_visible_in_tree())
    var rng := RandomNumberGenerator.new()
    rng.seed = hash(clue_id)
    crack = PackedVector2Array()
    for index in 6:
        crack.append(Vector2(rng.randf_range(-7.0, 7.0), -30.0 + index * 12.0))
    _micro_splits.clear()
    for branch_idx in [1, 3, 4]:
        var anchor: Vector2 = crack[branch_idx]
        var side := -1.0 if branch_idx % 2 == 1 else 1.0
        var tip := anchor + Vector2(side * rng.randf_range(5.5, 9.5), rng.randf_range(-5.0, 5.0))
        _micro_splits.append(PackedVector2Array([anchor, anchor.lerp(tip, 0.52) + Vector2(0.0, side * 1.4), tip]))
    _grain_offsets = PackedVector2Array([
        Vector2(rng.randf_range(-14.0, -9.0), -17.0),
        Vector2(rng.randf_range(9.0, 14.0), -2.0),
        Vector2(rng.randf_range(-13.0, -8.0), 15.0),
    ])

func _process(delta: float) -> void:
    if _last_motion_enabled != DECORATIVE_MOTION.enabled:
        _last_motion_enabled = DECORATIVE_MOTION.enabled
        queue_redraw()
    if not _motion.step(self, delta):
        return
    elapsed = fposmod(_motion.elapsed, 3600.0)
    queue_redraw()

func has_spoiler_glow_rings() -> bool:
    return false

func max_glow_radius() -> float:
    return 0.0

func micro_split_count() -> int:
    return _micro_splits.size()

func _draw() -> void:
    var style := material_style()
    var light: Color = style.tint
    _draw_material(String(style.kind), light)
    var motion_active := DECORATIVE_MOTION.enabled
    var strength := 0.28 if found else (0.62 + 0.16 * sin(elapsed * 1.9) if motion_active else 0.68)
    _draw_texture_misalignment(String(style.kind), light, strength)
    # Recessed dark stone/panel crevice backing + thin inner micro-glint (no concentric halo circles).
    draw_polyline(crack, Color(SEAM_SHADOW, 0.36 if found else 0.74), 3.4, true)
    draw_polyline(crack, Color(light, 0.46 * strength), 1.35, true)
    for split_line in _micro_splits:
        draw_polyline(split_line, Color(SEAM_SHADOW, 0.28 if found else 0.56), 2.0, true)
        draw_polyline(split_line, Color(light, 0.30 * strength), 1.0, true)
    # Faint airflow wisps and tiny dust motes drifting out of the hairline gap.
    for mote in (0 if found or not motion_active else 4):
        var t := fmod(elapsed * 0.28 + mote * 0.25, 1.0)
        var fade := sin(PI * t)
        var x := sin(elapsed * 1.15 + mote * 1.7) * 5.5
        var y := 22.0 - t * 52.0
        var drift := Vector2(cos(elapsed * 0.9 + mote) * 3.2, -5.0)
        draw_line(Vector2(x, y), Vector2(x, y) + drift, Color(light, 0.20 * strength * fade), 1.0, true)
        draw_circle(Vector2(x, y), 1.15, Color(light, 0.42 * strength * fade))


func _draw_texture_misalignment(kind: String, tint: Color, strength: float) -> void:
    var shadow := Color(SEAM_SHADOW, 0.26 if found else 0.52)
    var edge := Color(tint, 0.24 * strength)
    for index in _grain_offsets.size():
        var pt: Vector2 = _grain_offsets[index]
        var dir := -1.0 if pt.x < 0.0 else 1.0
        match kind:
            "steam":
                draw_line(pt, pt + Vector2(dir * 7.0, 0.0), shadow, 2.2, true)
                draw_line(pt + Vector2(0.0, 1.4), pt + Vector2(dir * 6.5, 1.4), edge, 1.1, true)
            "paper":
                draw_line(pt + Vector2(0.0, -5.0), pt + Vector2(dir * 2.2, 5.0), shadow, 2.0, true)
                draw_line(pt + Vector2(dir * 1.2, -4.5), pt + Vector2(dir * 3.0, 4.5), edge, 1.0, true)
            "root":
                draw_arc(pt, 5.0, -0.7, 0.9, 8, shadow, 2.0, true)
                draw_arc(pt + Vector2(dir * 1.0, 0.5), 4.5, -0.6, 0.8, 8, edge, 1.0, true)
            "ash":
                draw_polyline(PackedVector2Array([pt, pt + Vector2(dir * 5.5, -2.5), pt + Vector2(dir * 8.0, 1.5)]), shadow, 2.0, true)
                draw_line(pt, pt + Vector2(dir * 5.5, -2.5), edge, 1.0, true)
            _:
                draw_line(pt, pt + Vector2(dir * 6.5, 0.8), shadow, 2.2, true)
                draw_line(pt + Vector2(0.0, -1.2), pt + Vector2(dir * 6.0, -0.4), edge, 1.0, true)


func _notification(what: int) -> void:
    if what==NOTIFICATION_VISIBILITY_CHANGED and is_inside_tree():
        set_process(not found and is_visible_in_tree())

func material_style() -> Dictionary:
    var data: Variant=get_meta("hidden_route",{})
    var region:=String(data.get("region_id","")) if data is Dictionary else ""
    if not _cached_style.is_empty() and region == _cached_region:
        return _cached_style
    _cached_region = region
    for key in MATERIAL_STYLES:
        if region.contains(key):
            _cached_style = MATERIAL_STYLES[key]
            return _cached_style
    _cached_style = DEFAULT_STYLE
    return _cached_style

func _draw_material(kind: String,tint: Color) -> void:
    var ink:=Color(tint,0.28 if found else 0.54)
    for side in [-1,1]:
        var x:=float(side)*18.0
        match kind:
            "moss":
                draw_polyline(PackedVector2Array([Vector2(x,27),Vector2(x-3,-3),Vector2(x+2,-28)]),ink,1.6,true)
                for y in [-18,-3,12]:draw_line(Vector2(x,y),Vector2(x+side*6,y-5),ink,2.0,true)
            "steam":
                draw_polyline(PackedVector2Array([Vector2(x,28),Vector2(x,-18),Vector2(x-side*7,-27)]),ink,2.4,true)
                for y in [-11,5,20]:draw_line(Vector2(x-4,y),Vector2(x+4,y),ink,1.5,true)
            "paper":
                for y in [-22,0,22]:
                    if side<0:draw_colored_polygon(PackedVector2Array([Vector2(x-5,y-4),Vector2(x+5,y-7),Vector2(x+2,y+6)]),ink)
                    else:draw_line(Vector2(x-5,y-2),Vector2(x+5,y+2),ink,1.5,true)
            "root":
                draw_polyline(PackedVector2Array([Vector2(x+side*4,28),Vector2(x-2,12),Vector2(x+3,-5),Vector2(x,-28)]),ink,2.0,true)
                draw_arc(Vector2(x,3),7,0,PI,10,ink,1.5,true)
            "ash":
                draw_polyline(PackedVector2Array([Vector2(x,28),Vector2(x-6,9),Vector2(x+5,-8),Vector2(x,-28),Vector2(x+6,-4),Vector2(x,28)]),ink,1.5,true)
                draw_line(Vector2(x,-18),Vector2(x+2,16),ink,1.0,true)
            _:
                for y in [-21,-7,7,21]:
                    draw_polyline(PackedVector2Array([Vector2(x+side*5,y-4),Vector2(x,y),Vector2(x+side*5,y+4)]),ink,1.5,true)
    if found:draw_polyline(PackedVector2Array([Vector2(14,30),Vector2(18,34),Vector2(26,26)]),ink,1.6,true)
