extends Node2D
## In-world obsidian-bronze plaques and single-line velvet proximity capsules.
const COORD := preload("res://scripts/world_coordinates.gd")
const INK := Color(0.86, 0.79, 0.66, 0.94)
const CAPTION_INK := Color(0.91, 0.85, 0.74, 0.96)
const OBSIDIAN_SLATE := Color(0.06, 0.06, 0.08, 0.84)
const OBSIDIAN_VELVET := Color(0.05, 0.05, 0.07, 0.88)
const BRONZE_RIM := Color(0.55, 0.43, 0.28, 0.82)
const BRONZE_HI := Color(0.76, 0.62, 0.40, 0.90)
const BRONZE_MUTED := Color(0.38, 0.30, 0.21, 0.72)
const IRON_MOUNT := Color(0.13, 0.12, 0.14, 0.86)
const LOCK_AMBER := Color(0.86, 0.63, 0.32, 0.92)
const DISTANT_SIGN_ALPHA := 0.63
## Same layer the proximity pictograms of shrines and people use.
const CAPTION_Z := 20
var host: Node
var area: Area2D
var symbol := "rest"
var direction := Vector2.RIGHT
var physical_sign := false
var interact_to_enter := false
var nearby := false
var gate_state := "open"
var key_hint := ""
var mount := "post"
var interaction_caption := ""
var caption_lift := 0.0
var _last_state: Array = []
var _prompt_box: StyleBoxFlat
const FONT := preload("res://assets/fonts/GlobalTypeface.otf")

static func caption_for(kind: String, label: String, key: String, recorded: bool=false, service: String="", access: String="open") -> String:
    var clean:=""
    for character in label:
        var code:=character.unicode_at(0)
        if code>=32 and code!=127:clean+=character
    clean=clean.strip_edges()
    var action: String={"save_point":"安坐","lever":"操作","npc":"交谈","world_portal":"通行","boss_gate":"钟门","death_cache":"找回","challenge_shrine":"查看挑战","hunt_track":"观察踪迹","ending_gate":"查看"}.get(kind,"互动")
    if kind == "world_portal" and access != "open":
        action = "查看门闩" if access == "far_side" else "查看通行条件"
    if kind=="history":
        action="重读旧物" if recorded else "观察旧物"
        if not recorded:clean=""
    if kind=="npc" and service in ["map","shop"]:action="查看报价"
    var binding := String(TranslationServer.translate(key))
    var verb := String(TranslationServer.translate(action))
    if clean.is_empty():
        return "%s · %s" % [binding, verb]
    # Look up the whole name before trimming it to the width of a sign.
    var name_text := String(TranslationServer.translate(clean))
    name_text = name_text.left(48 if name_text != clean else 24)
    return String(TranslationServer.translate("%s · %s：%s")) % [binding, verb, name_text]

static func region_symbol(region: String) -> String:
    for pair in [["ch01", "bell"], ["ch02", "forge"], ["ch03", "book"],
            ["ch04", "leaf"], ["ch05", "crystal"], ["ch06", "crown"]]:
        if region.contains(pair[0]):
            return pair[1]
    return "passage"

func configure_portal(data: Dictionary, region: String) -> void:
    symbol = region_symbol(String(data.get("target_config_id", "")))
    physical_sign = true
    interact_to_enter = bool(data.get("interact_to_enter", false))
    # Authored clearance for a caption that crosses a nearby playable route.
    # Move only the caption, never the bronze mounting or interaction point.
    caption_lift = clampf(float(data.get("sign_caption_lift", 0.0)), 0.0, 240.0)
    mount = String(data.get("sign_mount", ["stone", "wall", "lantern"][posmod(String(data.get("id", "")).hash(), 3)]))
    var start := COORD.to_world(region, Vector2(data.position[0], data.position[1]))
    var spawn: Array = data.get("target_spawn", [0, 0])
    var end := COORD.to_world(String(data.get("target_config_id", "")), Vector2(spawn[0], spawn[1]))
    if start.is_finite() and end.is_finite():
        var delta := end - start
        direction = Vector2(signf(delta.x), 0) if absf(delta.x) >= absf(delta.y) else Vector2(0, signf(delta.y))
    queue_redraw()

func _process(_delta: float) -> void:
    if not is_instance_valid(host) or not is_instance_valid(area) or host.is_queued_for_deletion() or area.is_queued_for_deletion():
        nearby=false;key_hint="";interaction_caption="";visible=false
        set_process(false)
        return
    var kind:=String(area.get_meta("kind", ""))
    # The bell has already started this fight. Suppress only its floating
    # decoration, leaving the bell itself, input and post-fight claim intact.
    var active_trial_bell: bool = kind == "challenge_shrine" and not host.active_challenge_id.is_empty() and area.get_meta("challenge_id", "") == host.active_challenge_id
    # Use the same chosen object/range as interaction, not a larger hint radius.
    nearby = not active_trial_bell and area.is_visible_in_tree() and host.interaction_target(area) == area
    if kind == "npc":
        symbol = "map" if area.has_meta("map_seller_region") else "shop" if area.has_meta("shop_items") or area.has_meta("shop") else "talk"
    key_hint = host.ui_shell._short_binding("interact") if nearby and is_instance_valid(host.ui_shell) else ""
    var recorded:=false
    if kind=="history" and area.get("seen") is bool:recorded=bool(area.get("seen"))
    interaction_caption=caption_for(kind,String(area.get_meta("label","")),key_hint,recorded,symbol,gate_state) if nearby and not key_hint.is_empty() else ""
    if nearby:
        host._show_first_interaction_hint(area)
    # Off-route plaques remain discoverable across every region without
    # outshining the active prompt. Only the sign artwork is dimmed when
    # compact HUD is enabled; the caption has its own layer.
    var next_alpha := distant_sign_alpha() if physical_sign and not nearby else 1.0
    if self_modulate.a != next_alpha:
        self_modulate.a = next_alpha
    var next_visible := physical_sign or nearby
    if visible != next_visible:
        visible = next_visible
    var plaque_band := int(roundf(_proximity_gain() * 12.0)) if physical_sign else 12
    var caption_band := int(roundf(_caption_alpha() * 12.0)) if nearby else 0
    if _last_state.size() == 10 \
            and _last_state[0] == symbol and _last_state[1] == nearby and _last_state[2] == gate_state \
            and _last_state[3] == key_hint and _last_state[4] == interaction_caption \
            and _last_state[5] == mount and _last_state[6] == physical_sign and _last_state[7] == scale \
            and _last_state[8] == plaque_band and _last_state[9] == caption_band:
        return
    _last_state = [symbol, nearby, gate_state, key_hint, interaction_caption, mount, physical_sign, scale, plaque_band, caption_band]
    queue_redraw()

func _compact_hud_enabled() -> bool:
    if is_instance_valid(host):
        var shell: Variant = host.get("ui_shell")
        if shell is Object and is_instance_valid(shell):
            var prefs: Variant = shell.get("accessibility")
            if prefs is Dictionary:
                return bool(prefs.get("compact_hud", true))
    return true

func distant_sign_alpha() -> float:
    return DISTANT_SIGN_ALPHA if physical_sign and _compact_hud_enabled() else 1.0

func _player_distance() -> float:
    if not is_instance_valid(host):
        return NAN
    var player_node: Variant = host.get("player")
    if player_node is Node2D and is_instance_valid(player_node):
        var origin := area.global_position if is_instance_valid(area) else global_position
        return (player_node as Node2D).global_position.distance_to(origin)
    return NAN

func _proximity_gain() -> float:
    if nearby:
        return 1.0
    var d := _player_distance()
    if not is_finite(d):
        return 1.0
    return lerpf(0.58, 1.0, clampf((135.0 - d) / 20.0, 0.0, 1.0))

func _caption_alpha() -> float:
    var d := _player_distance()
    if not is_finite(d):
        return 1.0
    return clampf((148.0 - d) / 33.0, 0.24, 1.0)

func _defers_to_parent_caption() -> bool:
    return is_instance_valid(area) and area.get("inspection_caption") is Control

func _sign_center() -> Vector2:
    if physical_sign:
        return Vector2(0.0, -44.0 if mount == "lantern" else -36.0 if mount == "wall" else -28.0)
    return Vector2(0.0, -66.0)

func _tone(base: Color, gain: float, alpha_scale: float = 1.0) -> Color:
    var shade := lerpf(0.72, 1.0, gain)
    return Color(base.r * shade, base.g * shade, base.b * shade, base.a * lerpf(0.68, 1.0, gain) * alpha_scale)

func _plaque_polygon(c: Vector2, w: float, h: float, chamfer: float) -> PackedVector2Array:
    return PackedVector2Array([
        c + Vector2(-w + chamfer, -h),
        c + Vector2(w - chamfer, -h),
        c + Vector2(w, -h + chamfer),
        c + Vector2(w, h - chamfer),
        c + Vector2(w - chamfer, h),
        c + Vector2(-w + chamfer, h),
        c + Vector2(-w, h - chamfer),
        c + Vector2(-w, -h + chamfer),
    ])

func _housing(c: Vector2, _wide: bool = true) -> void:
    var gain := _proximity_gain()
    var w := 20.0
    var h := 9.5
    var slate := _tone(OBSIDIAN_SLATE, gain)
    var rim := _tone(BRONZE_RIM, gain)
    var hi := _tone(BRONZE_HI, gain, 0.72)
    var iron := _tone(IRON_MOUNT, gain)
    if mount == "lantern":
        # Short 16px wrought-iron bracket instead of sky-high chains.
        var stem_top := c.y - h - 16.0
        draw_arc(Vector2(c.x, stem_top + 2.5), 2.5, 0.0, TAU, 12, rim, 1.2, true)
        draw_line(Vector2(c.x, stem_top + 5.0), Vector2(c.x, c.y - h - 3.0), iron, 2.0, true)
        draw_colored_polygon(PackedVector2Array([
            c + Vector2(-w + 3.0, -h),
            c + Vector2(-w + 8.0, -h - 3.2),
            c + Vector2(w - 8.0, -h - 3.2),
            c + Vector2(w - 3.0, -h),
        ]), iron)
        draw_line(c + Vector2(-w + 4.0, -h - 0.5), c + Vector2(w - 4.0, -h - 0.5), rim, 1.2, true)
    elif mount == "stone":
        var feet := 30.0
        var plinth := PackedVector2Array([
            c + Vector2(-w * 0.56, h),
            c + Vector2(w * 0.56, h),
            Vector2(c.x + w * 0.70, feet),
            Vector2(c.x - w * 0.70, feet),
        ])
        draw_colored_polygon(plinth, iron)
        var plinth_edge := plinth.duplicate()
        plinth_edge.append(plinth[0])
        draw_polyline(plinth_edge, _tone(BRONZE_MUTED, gain), 1.2, true)
    elif mount == "post":
        draw_line(Vector2(c.x, 30.0), c + Vector2(0.0, h), iron, 4.0, true)
    else:
        # Compact 16px cast-iron wall bracket with diagonal gusset.
        draw_polyline(PackedVector2Array([
            c + Vector2(-w - 16.0, -6.0),
            c + Vector2(-w - 16.0, 2.5),
            c + Vector2(-w, 0.0),
        ]), iron, 2.2, true)
        draw_line(c + Vector2(-w - 15.0, -3.5), c + Vector2(-w - 4.0, 0.0), _tone(BRONZE_MUTED, gain), 1.2, true)
    var plate := _plaque_polygon(c, w, h, 2.8)
    draw_colored_polygon(plate, slate)
    var border := plate.duplicate()
    border.append(plate[0])
    draw_polyline(border, rim, 1.4, true)
    draw_line(c + Vector2(-w + 4.0, -h + 1.8), c + Vector2(w - 4.0, -h + 1.8), hi, 1.0, true)
    draw_circle(c + Vector2(-w + 3.6, 0.0), 1.0, rim)
    if mount == "lantern":
        draw_circle(c + Vector2(0.0, h + 2.2), 1.5, rim)

func _draw() -> void:
    if physical_sign:
        var c := _sign_center()
        var gain := _proximity_gain()
        var glyph_col := _tone(INK, gain)
        _housing(c, true)
        _draw_icon_on(self, symbol, c + Vector2(-8.2, 0.0), 0.36, glyph_col, 1.7)
        if interact_to_enter:
            _draw_icon_on(self, "passage", c + Vector2(8.6, 0.0), 0.34, glyph_col, 1.6)
        else:
            var arrow_c := c + Vector2(8.6, 0.0)
            var tail := arrow_c - direction * 5.6
            var tip := arrow_c + direction * 5.6
            draw_line(tail, tip, glyph_col, 1.8, true)
            var normal := Vector2(-direction.y, direction.x)
            draw_polyline(PackedVector2Array([
                tip - direction * 3.8 + normal * 3.0,
                tip,
                tip - direction * 3.8 - normal * 3.0,
            ]), glyph_col, 1.8, true)
        if gate_state != "open":
            # Corner-recessed bronze seal rivet rather than a dangling +39px padlock.
            var badge := c + Vector2(18.0, -8.0)
            var lock_col := _tone(LOCK_AMBER, gain, 0.96)
            draw_circle(badge, 4.8, _tone(OBSIDIAN_SLATE, gain, 0.96))
            draw_arc(badge, 4.8, 0.0, TAU, 16, lock_col, 1.15, true)
            _draw_icon_on(self, "lock" if gate_state == "far_side" else "ability", badge, 0.22, lock_col, 1.35)
    _caption_layer().queue_redraw()

## The sign itself may hang behind the actors (a portal plate is scenery), but
## the key and caption must stay readable when somebody stands in front of it.
class Caption extends Node2D:
    func _draw() -> void:
        (get_parent() as Node2D).call("_draw_caption", self)

func _caption_layer() -> Node2D:
    var layer := get_node_or_null("Caption") as Node2D
    if layer == null:
        layer = Caption.new()
        layer.name = "Caption"
        layer.z_as_relative = false
        layer.z_index = CAPTION_Z
        add_child(layer)
    layer.position.y = -caption_lift
    return layer

func _draw_caption(canvas: Node2D) -> void:
    if not nearby or key_hint.is_empty() or _defers_to_parent_caption():
        return
    var text_scale := 1.0 / maxf(0.1, minf(scale.x, scale.y))
    canvas.self_modulate.a = _caption_alpha()
    var font := FONT
    var font_size := ceili(14.0 * text_scale)
    var width := font.get_string_size(interaction_caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
    var icon_slot := 16.0 * text_scale
    var pad_x := 11.0 * text_scale
    var pill_h := 22.0 * text_scale
    var pill_w := width + icon_slot + pad_x * 2.0
    var center_y := (_sign_center().y - 26.0 * text_scale) if physical_sign else -66.0
    var pill_rect := Rect2(Vector2(-pill_w * 0.5, center_y - pill_h * 0.5), Vector2(pill_w, pill_h))
    canvas.draw_style_box(_key_box(), pill_rect)
    var tick := 3.2 * text_scale
    for side in [-1.0, 1.0]:
        var edge_x: float = float(side) * pill_w * 0.5
        canvas.draw_line(Vector2(edge_x, center_y), Vector2(edge_x + float(side) * tick, center_y), BRONZE_HI, maxf(1.0, 1.1 * text_scale), true)
    var icon_center := Vector2(pill_rect.position.x + pad_x + 5.2 * text_scale, center_y)
    _draw_icon_on(canvas, symbol, icon_center, 0.34 * text_scale, BRONZE_HI, maxf(1.2, 1.45 * text_scale))
    var divider_x := pill_rect.position.x + pad_x + 12.2 * text_scale
    canvas.draw_line(Vector2(divider_x, center_y - 5.2 * text_scale), Vector2(divider_x, center_y + 5.2 * text_scale), BRONZE_RIM, maxf(1.0, text_scale), true)
    var baseline_y := center_y + (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5 - 0.5 * text_scale
    var anchor := Vector2(pill_rect.position.x + pad_x + icon_slot, baseline_y)
    canvas.draw_string(font, anchor, interaction_caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, CAPTION_INK)

func _key_box() -> StyleBoxFlat:
    if _prompt_box != null:
        return _prompt_box
    var box := StyleBoxFlat.new()
    box.bg_color = OBSIDIAN_VELVET
    box.border_color = BRONZE_RIM
    box.set_border_width_all(1)
    box.set_corner_radius_all(10)
    _prompt_box = box
    return box

func _stroke_on(canvas: CanvasItem, points: Array, center: Vector2, scale_value: float, color: Color, width: float) -> void:
    var path := PackedVector2Array()
    for point in points:
        path.append(center + Vector2(point[0], point[1]) * scale_value)
    canvas.draw_polyline(path, color, width, true)

func _stroke(points: Array, center: Vector2, scale_value: float) -> void:
    _stroke_on(self, points, center, scale_value, INK, 1.8)

func _icon(kind: String, c: Vector2, s: float) -> void:
    _draw_icon_on(self, kind, c, s, INK, 1.8)

func _draw_icon_on(canvas: CanvasItem, kind: String, c: Vector2, s: float, color: Color, width: float) -> void:
    match kind:
        "rest":
            _stroke_on(canvas, [[-11,10],[-13,0],[-5,-9],[-3,0],[4,-15],[11,-3],[12,5],[5,11],[-11,10]], c, s, color, width)
            _stroke_on(canvas, [[-15,15],[15,15]], c, s, color, width)
        "bell":
            _stroke_on(canvas, [[-13,9],[-9,3],[-8,-8],[-4,-12],[4,-12],[8,-8],[9,3],[13,9],[-13,9]], c, s, color, width)
            _stroke_on(canvas, [[-3,13],[3,13]], c, s, color, width)
        "forge":
            _stroke_on(canvas, [[-14,-3],[14,-3],[6,3],[4,9],[10,13],[-10,13],[-4,9],[-6,3],[-14,-3]], c, s, color, width)
            _stroke_on(canvas, [[0,-7],[4,-14]], c, s, color, width)
        "book", "map":
            _stroke_on(canvas, [[-14,-11],[-2,-8],[0,-5],[2,-8],[14,-11],[14,10],[2,13],[0,10],[-2,13],[-14,10],[-14,-11]], c, s, color, width)
            _stroke_on(canvas, [[0,-5],[0,10]], c, s, color, width)
            if kind == "map":
                _stroke_on(canvas, [[-10,2],[-5,-2],[5,5],[10,0]], c, s, color, width)
        "leaf":
            _stroke_on(canvas, [[-12,12],[-12,-2],[-5,-11],[13,-13],[11,5],[2,12],[-12,12],[8,-8]], c, s, color, width)
        "crystal":
            _stroke_on(canvas, [[0,-15],[12,-3],[8,13],[-8,13],[-12,-3],[0,-15],[0,13]], c, s, color, width)
        "crown":
            _stroke_on(canvas, [[-13,12],[-15,-10],[-6,0],[0,-14],[6,0],[15,-10],[13,12],[-13,12]], c, s, color, width)
        "lock":
            _stroke_on(canvas, [[-10,0],[-10,13],[10,13],[10,0],[-10,0],[-7,0],[-7,-9],[0,-13],[7,-9],[7,0]], c, s, color, width)
        "ability":
            _stroke_on(canvas, [[0,-14],[11,0],[0,14],[-11,0],[0,-14]], c, s, color, width)
            _stroke_on(canvas, [[0,-6],[0,6]], c, s, color, width)
        "lever":
            _stroke_on(canvas, [[-12,13],[12,13],[5,7],[-5,7],[-12,13]], c, s, color, width)
            _stroke_on(canvas, [[0,7],[9,-12]], c, s, color, width)
        "shop":
            _stroke_on(canvas, [[-12,-5],[-10,13],[10,13],[12,-5],[-12,-5],[-6,-5],[-6,-12],[6,-12],[6,-5]], c, s, color, width)
        "talk":
            _stroke_on(canvas, [[-14,-11],[14,-11],[14,7],[0,7],[-8,14],[-8,7],[-14,7],[-14,-11]], c, s, color, width)
        _:
            _stroke_on(canvas, [[-10,13],[-10,-10],[10,-10],[10,13]], c, s, color, width)
