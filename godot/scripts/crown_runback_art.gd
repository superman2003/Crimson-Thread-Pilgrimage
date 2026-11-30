extends Node2D
## Two non-interactive silhouettes anchored to the existing lamp and boss gate.
const REGION := "demo_ch06_silent_crown_core"
const LAMP := "save_late_runback"
var anchors: Dictionary = {}


static func attach(backdrop: Node2D, chapter: Dictionary) -> void:
    if String(chapter.get("id", "")) != REGION:
        return
    var art := new()
    art.name = "CrownRunbackLandmarks"
    art.z_index = -82
    for rest in chapter.get("save_points", []):
        if rest.get("id") == LAMP:
            art.anchors[LAMP] = point(rest)
    for gate in chapter.get("interactives", []):
        if gate.get("kind") == "boss_gate":
            art.anchors["boss_gate"] = point(gate)
            break
    backdrop.add_child(art)


static func point(record: Dictionary) -> Vector2:
    var p: Array = record.get("position", [0, 0])
    return Vector2(p[0], p[1])


func _draw() -> void:
    if anchors.has(LAMP):
        _lamp(anchors[LAMP])
    if anchors.has("boss_gate"):
        _door(anchors["boss_gate"])


func _lamp(at: Vector2) -> void:
    # Small, grounded and warm; not an instructional icon or pulsing shader.
    var tint := Color(0.72, 0.43, 0.24, 0.30)
    _fade(at + Vector2(0, -3), Vector2(96, 79), tint)
    var socket := PackedVector2Array([at + Vector2(-28, 33), at + Vector2(-23, 1),
        at + Vector2(-12, -19), at + Vector2(0, -25), at + Vector2(12, -19),
        at + Vector2(23, 1), at + Vector2(28, 33)])
    draw_colored_polygon(socket, Color(0.15, 0.13, 0.18, 0.8))
    draw_polyline(socket, Color(0.48, 0.32, 0.25, 0.76), 2.4, true)
    draw_line(at + Vector2(-19, 24), at + Vector2(19, 24), Color(0.63, 0.43, 0.28, 0.76), 2.8, true)
    draw_circle(at + Vector2(0, -4), 5.2, Color(0.75, 0.48, 0.29, 0.78), true, -1.0, true)


func _door(at: Vector2) -> void:
    # Deliberately cooler and larger than the rest lamp. The real brass door
    # continues to show the interaction; this dark far surround never blocks it.
    var ink := Color(0.084, 0.097, 0.16, 0.76)
    var silver := Color(0.36, 0.40, 0.50, 0.54)
    var frame := PackedVector2Array([at + Vector2(-112, 47), at + Vector2(-91, -135),
        at + Vector2(-62, -198), at + Vector2(0, -245), at + Vector2(62, -198),
        at + Vector2(91, -135), at + Vector2(112, 47)])
    draw_colored_polygon(frame, ink)
    draw_polyline(frame, silver, 3.3, true)
    for side in [-1, 1]:
        var direction := float(side)
        draw_polyline(PackedVector2Array([at + Vector2(direction * 72, 26),
            at + Vector2(direction * 68, -120), at + Vector2(direction * 37, -178)]),
            Color(silver, 0.35), 2, true)


func _fade(center: Vector2, extent: Vector2, shade: Color) -> void:
    var rim := PackedVector2Array([center + Vector2(-extent.x, 0),
        center + Vector2(-0.66 * extent.x, -0.7 * extent.y), center + Vector2(0, -extent.y),
        center + Vector2(0.66 * extent.x, -0.7 * extent.y), center + Vector2(extent.x, 0),
        center + Vector2(0.57 * extent.x, 0.57 * extent.y), center + Vector2(-0.57 * extent.x, 0.57 * extent.y)])
    for i in rim.size():
        draw_polygon(PackedVector2Array([center, rim[i], rim[(i + 1) % rim.size()]]),
            PackedColorArray([shade, Color(shade, 0), Color(shade, 0)]))
