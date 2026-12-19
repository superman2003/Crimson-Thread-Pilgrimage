extends Node2D
## A01: a closed ability gate carries a recessed dark-bronze seal relief on the
## gate face; the written capsule appears only inside a tight near radius and
## yields whenever an active interaction target already owns the prompt.
const FONT := preload("res://assets/fonts/GlobalTypeface.otf")
const PROMPTS := preload("res://scripts/input_prompt_bindings.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const SECRET_SEAL_ART := preload("res://scripts/world_secret_seal_art.gd")
const AMBER := Color(0.86, 0.68, 0.42, 0.94)
const READY_TINT := Color(0.74, 0.88, 0.84, 0.94)
const RETURN_TINT := Color(0.80, 0.77, 0.66, 0.92)
const PLATE := Color(0.05, 0.05, 0.07, 0.88)
const CAPTION_RIM := Color(0.55, 0.43, 0.28, 0.80)
const DISTANT_SEAL_FILL := Color(0.06, 0.06, 0.07, 0.48)
const DISTANT_SEAL_BRONZE := Color(0.58, 0.45, 0.29, 0.50)
const MUTED_NEAR_SEAL := Color(0.66, 0.52, 0.34, 0.72)
const NEAR_SEAL_FILL := Color(0.06, 0.06, 0.08, 0.88)
const SEAL_SHADOW := Color(0.02, 0.02, 0.03, 0.74)
const SEAL_BRONZE_BEVEL := Color(0.46, 0.35, 0.21, 0.90)
const SEAL_FILIGREE_WARM := Color(0.96, 0.78, 0.44, 0.36)
const SEAL_FILIGREE_READY := Color(0.68, 0.92, 0.86, 0.34)
const NEAR := 112.0
const GLYPHS := ["thread_dash", "silk_wall_grip", "double_thread_jump", "thorn_downstrike", "bell_guard", "lantern_phase", "crown_resonance", "echo_hook"]

var ability := ""
var ability_name := ""
var requires_action := ""
var return_room := ""
var return_side := 0
var host: Node
var nearby := false
var showing_return := false
var action_ready := false
var _cached_action_hint := ""
var _suppressed_by_target := false
var _caption_box: StyleBoxFlat
var _shimmer_clock := MOTION.new()
var _shimmer_elapsed := 0.0


func _ready() -> void:
    action_ready = _owns_action_ability()


func _owns_action_ability() -> bool:
    if requires_action.is_empty() or not is_instance_valid(host):
        return false
    if host.has_method("_owns_permanent_item"):
        return bool(host._owns_permanent_item(requires_action))
    var inventory: Variant = host.get("inventory_counts")
    if inventory is Dictionary:
        return int(inventory.get(requires_action, 0)) > 0
    return false


func is_caption_suppressed() -> bool:
    return is_instance_valid(host) and host.has_method("interaction_target") and host.interaction_target() != null


func using_hand_drawn_art() -> bool:
    return SECRET_SEAL_ART.has_ability_seal_art(ability)


func current_seal_state() -> String:
    return "unlocked" if _owns_action_ability() else "sealed"


func _key_text(action: String) -> String:
    if not InputMap.has_action(action):
        return ""
    return String(TranslationServer.translate(PROMPTS.action_label(action)))


func _action_binding() -> String:
    match requires_action:
        "thread_dash":
            return _key_text("dash")
        "silk_wall_grip":
            return _key_text("jump")
        "double_thread_jump":
            var jump_key := _key_text("jump")
            return "%s+%s" % [jump_key, jump_key] if not jump_key.is_empty() else ""
        "echo_hook":
            return _key_text("hook")
        "bell_guard":
            return _key_text("bell_guard")
        "thorn_downstrike":
            var down_key := _key_text("aim_down")
            var atk_key := _key_text("attack")
            return "%s+%s" % [down_key, atk_key] if not down_key.is_empty() and not atk_key.is_empty() else atk_key
        "lantern_phase":
            return _key_text("lantern_phase")
        "crown_resonance":
            return _key_text("crown_resonance")
        _:
            return ""


func _process(delta: float) -> void:
    if not is_instance_valid(host):
        return
    var player: Variant = host.get("player")
    var close: bool = player is Node2D and is_instance_valid(player) and (player as Node2D).global_position.distance_to(global_position) <= NEAR
    var on_return_side: bool = close and return_side != 0 and not return_room.is_empty() \
        and (player.global_position.x - global_position.x) * return_side > 0.0
    var ready := _owns_action_ability()
    var hint := _action_binding() if close and ready and not on_return_side else ""
    var suppressed := close and is_caption_suppressed()
    var state_changed := close != nearby or on_return_side != showing_return or ready != action_ready or hint != _cached_action_hint or suppressed != _suppressed_by_target
    if state_changed:
        nearby = close
        showing_return = on_return_side
        action_ready = ready
        _cached_action_hint = hint
        _suppressed_by_target = suppressed
        queue_redraw()
    elif nearby and not suppressed and _shimmer_clock.step(self, delta):
        _shimmer_elapsed = _shimmer_clock.elapsed
        queue_redraw()


func caption() -> String:
    if showing_return:
        return "↑ " + tr(return_room)
    if ability_name.is_empty():
        return ""
    if _owns_action_ability():
        var binding := _action_binding()
        if not binding.is_empty():
            return "%s · %s" % [binding, tr(ability_name)]
        return tr(ability_name)
    return tr("需要 · %s") % tr(ability_name)


func _notification(what: int) -> void:
    if what == NOTIFICATION_TRANSLATION_CHANGED and is_inside_tree():
        queue_redraw()


func _pill_style(border: Color) -> StyleBoxFlat:
    if _caption_box == null:
        var box := StyleBoxFlat.new()
        box.bg_color = PLATE
        box.set_border_width_all(1)
        box.set_corner_radius_all(9)
        _caption_box = box
    _caption_box.border_color = border
    return _caption_box


static func _octagon_points(radius: float) -> PackedVector2Array:
    var pts := PackedVector2Array()
    pts.resize(8)
    for i in 8:
        var angle := PI * 0.125 + float(i) * (TAU * 0.125)
        pts[i] = Vector2.from_angle(angle) * radius
    return pts


func _draw_closed_octagon(pts: PackedVector2Array, color: Color, width: float) -> void:
    if pts.size() < 3:
        return
    draw_polyline(pts, color, width, false)
    draw_line(pts[pts.size() - 1], pts[0], color, width, false)


func _draw_octagonal_medallion(radius: float, fill: Color, rim_tint: Color, awakened: bool, ready_now: bool) -> void:
    var outer_shadow := _octagon_points(radius + 1.8)
    var outer := _octagon_points(radius)
    var inner := _octagon_points(radius * 0.80)
    var shimmer := 0.86 + 0.14 * sin(_shimmer_elapsed * 2.8) if (awakened and MOTION.enabled) else 0.90

    if awakened:
        var halo_base := SEAL_FILIGREE_READY if ready_now else SEAL_FILIGREE_WARM
        draw_circle(Vector2.ZERO, radius + 4.8, Color(halo_base.r, halo_base.g, halo_base.b, halo_base.a * 0.45 * shimmer))
        draw_circle(Vector2.ZERO, radius + 1.4, Color(halo_base.r, halo_base.g, halo_base.b, halo_base.a * 0.72 * shimmer))

    draw_colored_polygon(outer_shadow, SEAL_SHADOW)
    draw_colored_polygon(outer, fill)
    var bevel_alpha := 0.92 if awakened else 0.46
    _draw_closed_octagon(outer, Color(SEAL_BRONZE_BEVEL.r, SEAL_BRONZE_BEVEL.g, SEAL_BRONZE_BEVEL.b, bevel_alpha), 2.4)
    _draw_closed_octagon(outer, rim_tint, 1.4 if awakened else 1.15)
    var filigree_col := Color(rim_tint.r, rim_tint.g, rim_tint.b, (0.58 * shimmer) if awakened else 0.28)
    _draw_closed_octagon(inner, filigree_col, 1.0)

    # Eight forged corner rivets & four cardinal filigree ticks on the antique-bronze rim
    for i in 8:
        var pt := outer[i] * 0.90
        draw_circle(pt, 1.05 if awakened else 0.85, rim_tint)
    if awakened:
        var spur_col := Color(rim_tint.r, rim_tint.g, rim_tint.b, 0.72 * shimmer)
        for dir: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
            draw_line(dir * (radius * 0.74), dir * (radius * 0.93), spur_col, 1.2, false)


func _draw_hand_drawn_seal_stele(target_h: float, ready_now: bool, awakened: bool, muted: bool) -> bool:
    var slice := SECRET_SEAL_ART.ability_seal_slice(ability, ready_now)
    if slice.is_empty():
        return false
    var tex := slice.get("texture") as Texture2D
    var src_rect: Rect2 = slice.get("region", Rect2())
    if tex == null or src_rect.size.y <= 0.0:
        return false
    var scale_factor := target_h / src_rect.size.y
    var draw_size := src_rect.size * scale_factor
    var center := Vector2(0.0, 2.0)
    var dst := Rect2(center - draw_size * 0.5, draw_size)
    var shimmer := 0.86 + 0.14 * sin(_shimmer_elapsed * 2.8) if (awakened and MOTION.enabled) else 0.90
    if awakened:
        var halo_base := SEAL_FILIGREE_READY if ready_now else SEAL_FILIGREE_WARM
        draw_circle(center, maxf(draw_size.x, draw_size.y) * 0.44, Color(halo_base.r, halo_base.g, halo_base.b, halo_base.a * 0.42 * shimmer))
    var mod_col := Color(0.82, 0.80, 0.78, 0.78)
    if awakened:
        var hi := lerpf(0.94, 1.0, shimmer)
        mod_col = Color(hi, hi, hi, 0.98)
    elif muted:
        mod_col = Color(0.86, 0.84, 0.82, 0.84)
    draw_texture_rect_region(tex, dst, src_rect, mod_col)
    return true


func _draw() -> void:
    var ready_now := _owns_action_ability()
    var tint := RETURN_TINT if showing_return else (READY_TINT if ready_now else AMBER)
    var suppressed := is_caption_suppressed()
    if not nearby:
        if not _draw_hand_drawn_seal_stele(46.0, ready_now, false, false):
            _draw_octagonal_medallion(13.0, DISTANT_SEAL_FILL, DISTANT_SEAL_BRONZE, false, false)
            _glyph(ability, DISTANT_SEAL_BRONZE, 0.62)
        return
    var seal_tint := MUTED_NEAR_SEAL if suppressed else tint
    var seal_r := 14.0 if suppressed else 15.0
    var glyph_scale := 0.70 if suppressed else 0.76
    if showing_return:
        _draw_octagonal_medallion(seal_r, NEAR_SEAL_FILL, seal_tint, not suppressed, ready_now)
        var s := glyph_scale
        draw_line(Vector2(0.0, -8.5 * s), Vector2(0.0, 8.5 * s), seal_tint, 1.9, false)
        draw_polyline(PackedVector2Array([Vector2(-6.0 * s, -2.0 * s), Vector2(0.0, -8.5 * s), Vector2(6.0 * s, -2.0 * s)]), seal_tint, 1.9, false)
    else:
        if not _draw_hand_drawn_seal_stele(50.0 if suppressed else 54.0, ready_now, not suppressed, suppressed):
            _draw_octagonal_medallion(seal_r, NEAR_SEAL_FILL, seal_tint, not suppressed, ready_now)
            _glyph(ability, seal_tint, glyph_scale)
    if suppressed:
        return
    var label := caption()
    if not label.is_empty():
        var size := FONT.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
        var pill_h := 22.0
        var pill_w := size.x + 22.0
        var center_y := -40.0
        var box := Rect2(Vector2(-pill_w * 0.5, center_y - pill_h * 0.5), Vector2(pill_w, pill_h))
        draw_style_box(_pill_style(CAPTION_RIM), box)
        var baseline_y := center_y + (FONT.get_ascent(14) - FONT.get_descent(14)) * 0.5 - 0.5
        draw_string(FONT, Vector2(-size.x * 0.5, baseline_y), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, tint)


## Iconic engraved heraldic relief geometry for each of the 8 core abilities.
## Single source of truth consumed directly by _glyph() during rendering.
static func glyph_geometry(id: String, s: float = 0.76) -> Dictionary:
    var polygons: Array[PackedVector2Array] = []
    var polylines: Array[PackedVector2Array] = []
    var lines: Array[Array] = []
    var arcs: Array[Dictionary] = []
    var circles: Array[Dictionary] = []
    match id:
        "thread_dash":
            # Horizontal winged needle & twin wake streaks
            polygons.append(PackedVector2Array([
                Vector2(-5.2 * s, -1.6 * s), Vector2(3.8 * s, -1.8 * s),
                Vector2(10.8 * s, 0.0), Vector2(3.8 * s, 1.8 * s), Vector2(-5.2 * s, 1.6 * s)
            ]))
            polylines.append(PackedVector2Array([
                Vector2(-1.8 * s, -1.6 * s), Vector2(2.0 * s, -7.2 * s), Vector2(-4.4 * s, -4.4 * s)
            ]))
            polylines.append(PackedVector2Array([
                Vector2(-1.8 * s, 1.6 * s), Vector2(2.0 * s, 7.2 * s), Vector2(-4.4 * s, 4.4 * s)
            ]))
            lines.append([Vector2(-11.2 * s, -4.2 * s), Vector2(-4.4 * s, -4.2 * s)])
            lines.append([Vector2(-11.2 * s, 4.2 * s), Vector2(-4.4 * s, 4.2 * s)])
            lines.append([Vector2(-10.4 * s, 0.0), Vector2(-7.8 * s, 0.0)])
            circles.append({"c": Vector2(-6.4 * s, 0.0), "r": 1.6 * s, "filled": false})
        "silk_wall_grip":
            # Twin opposing climbing-claw hooks & vertical thread
            lines.append([Vector2(0.0, -10.8 * s), Vector2(0.0, 10.8 * s)])
            circles.append({"c": Vector2(0.0, -9.8 * s), "r": 1.3 * s, "filled": true})
            circles.append({"c": Vector2(0.0, 9.8 * s), "r": 1.3 * s, "filled": true})
            polylines.append(PackedVector2Array([
                Vector2(-1.2 * s, -6.4 * s), Vector2(-7.4 * s, -4.4 * s), Vector2(-9.6 * s, -0.8 * s), Vector2(-6.2 * s, -1.6 * s)
            ]))
            polylines.append(PackedVector2Array([
                Vector2(-1.2 * s, 2.4 * s), Vector2(-7.4 * s, 4.4 * s), Vector2(-9.6 * s, 8.0 * s), Vector2(-6.2 * s, 7.2 * s)
            ]))
            polylines.append(PackedVector2Array([
                Vector2(1.2 * s, -8.0 * s), Vector2(7.4 * s, -6.0 * s), Vector2(9.6 * s, -2.4 * s), Vector2(6.2 * s, -3.2 * s)
            ]))
            polylines.append(PackedVector2Array([
                Vector2(1.2 * s, 0.8 * s), Vector2(7.4 * s, 2.8 * s), Vector2(9.6 * s, 6.4 * s), Vector2(6.2 * s, 5.6 * s)
            ]))
        "echo_hook":
            # Ringed grapple anchor & taut diagonal cord
            lines.append([Vector2(-9.6 * s, 9.6 * s), Vector2(4.4 * s, -4.4 * s)])
            circles.append({"c": Vector2(6.2 * s, -6.2 * s), "r": 2.6 * s, "filled": false})
            polylines.append(PackedVector2Array([
                Vector2(2.6 * s, -2.6 * s), Vector2(-2.8 * s, -8.4 * s), Vector2(-6.8 * s, -6.6 * s)
            ]))
            polylines.append(PackedVector2Array([
                Vector2(2.6 * s, -2.6 * s), Vector2(8.4 * s, 2.8 * s), Vector2(6.6 * s, 6.8 * s)
            ]))
            arcs.append({"c": Vector2(6.2 * s, -6.2 * s), "r": 5.4 * s, "a0": -PI * 0.88, "a1": PI * 0.36, "pts": 12})
            circles.append({"c": Vector2(-9.2 * s, 9.2 * s), "r": 1.4 * s, "filled": true})
        "double_thread_jump":
            # Symmetrical ascending thread-wings
            lines.append([Vector2(0.0, 9.8 * s), Vector2(0.0, -5.2 * s)])
            polygons.append(PackedVector2Array([
                Vector2(0.0, -11.0 * s), Vector2(2.5 * s, -7.2 * s),
                Vector2(0.0, -4.8 * s), Vector2(-2.5 * s, -7.2 * s)
            ]))
            polylines.append(PackedVector2Array([
                Vector2(-1.4 * s, -3.0 * s), Vector2(-6.4 * s, -7.4 * s), Vector2(-10.4 * s, -2.2 * s), Vector2(-5.2 * s, -0.8 * s)
            ]))
            polylines.append(PackedVector2Array([
                Vector2(1.4 * s, -3.0 * s), Vector2(6.4 * s, -7.4 * s), Vector2(10.4 * s, -2.2 * s), Vector2(5.2 * s, -0.8 * s)
            ]))
            polylines.append(PackedVector2Array([
                Vector2(-1.4 * s, 4.4 * s), Vector2(-5.6 * s, 0.8 * s), Vector2(-9.2 * s, 5.2 * s)
            ]))
            polylines.append(PackedVector2Array([
                Vector2(1.4 * s, 4.4 * s), Vector2(5.6 * s, 0.8 * s), Vector2(9.2 * s, 5.2 * s)
            ]))
        "thorn_downstrike":
            # Downward cleft spike-needle & impact chevron
            polygons.append(PackedVector2Array([
                Vector2(-2.6 * s, -10.4 * s), Vector2(2.6 * s, -10.4 * s),
                Vector2(3.4 * s, -2.2 * s), Vector2(0.0, 6.2 * s), Vector2(-3.4 * s, -2.2 * s)
            ]))
            lines.append([Vector2(-6.6 * s, -4.6 * s), Vector2(6.6 * s, -4.6 * s)])
            polylines.append(PackedVector2Array([
                Vector2(-8.8 * s, 3.8 * s), Vector2(0.0, 9.8 * s), Vector2(8.8 * s, 3.8 * s)
            ]))
            lines.append([Vector2(-10.4 * s, 9.2 * s), Vector2(-4.4 * s, 8.2 * s)])
            lines.append([Vector2(4.4 * s, 8.2 * s), Vector2(10.4 * s, 9.2 * s)])
        "lantern_phase":
            # Crescent eclipse lantern & phase veil ring
            for seg_i in 4:
                var base_a := float(seg_i) * PI * 0.5 + 0.22
                arcs.append({"c": Vector2.ZERO, "r": 10.2 * s, "a0": base_a, "a1": base_a + PI * 0.34, "pts": 8})
            arcs.append({"c": Vector2(0.0, 0.0), "r": 6.2 * s, "a0": PI * 0.22, "a1": PI * 1.78, "pts": 16})
            arcs.append({"c": Vector2(2.4 * s, 0.0), "r": 4.6 * s, "a0": PI * 0.34, "a1": PI * 1.66, "pts": 12})
            circles.append({"c": Vector2(-2.2 * s, 0.0), "r": 1.8 * s, "filled": true})
            circles.append({"c": Vector2(0.0, -7.8 * s), "r": 1.5 * s, "filled": false})
            lines.append([Vector2(0.0, 6.0 * s), Vector2(0.0, 8.6 * s)])
        "crown_resonance":
            # Three-pronged silent crown & concentric tuning arcs
            polygons.append(PackedVector2Array([
                Vector2(-8.0 * s, 5.4 * s), Vector2(-9.0 * s, -1.6 * s), Vector2(-4.2 * s, 1.8 * s),
                Vector2(0.0, -5.6 * s), Vector2(4.2 * s, 1.8 * s), Vector2(9.0 * s, -1.6 * s), Vector2(8.0 * s, 5.4 * s)
            ]))
            lines.append([Vector2(-8.2 * s, 7.6 * s), Vector2(8.2 * s, 7.6 * s)])
            circles.append({"c": Vector2(0.0, 2.2 * s), "r": 1.5 * s, "filled": false})
            arcs.append({"c": Vector2(0.0, -0.8 * s), "r": 8.6 * s, "a0": PI * 1.18, "a1": PI * 1.82, "pts": 12})
            arcs.append({"c": Vector2(0.0, -0.8 * s), "r": 11.4 * s, "a0": PI * 1.24, "a1": PI * 1.76, "pts": 12})
        "bell_guard":
            # Forged bell-shield & cross-ward
            polygons.append(PackedVector2Array([
                Vector2(-8.0 * s, 5.6 * s), Vector2(-6.6 * s, 0.8 * s), Vector2(-5.6 * s, -5.0 * s),
                Vector2(-2.8 * s, -8.6 * s), Vector2(2.8 * s, -8.6 * s), Vector2(5.6 * s, -5.0 * s),
                Vector2(6.6 * s, 0.8 * s), Vector2(8.0 * s, 5.6 * s), Vector2(0.0, 9.6 * s)
            ]))
            lines.append([Vector2(0.0, -7.6 * s), Vector2(0.0, 8.2 * s)])
            lines.append([Vector2(-6.0 * s, -0.8 * s), Vector2(6.0 * s, -0.8 * s)])
            circles.append({"c": Vector2(0.0, -0.8 * s), "r": 2.0 * s, "filled": false})
            arcs.append({"c": Vector2.ZERO, "r": 11.0 * s, "a0": -PI * 0.78, "a1": -PI * 0.22, "pts": 12})
        _:
            circles.append({"c": Vector2.ZERO, "r": 2.8 * s, "filled": true})
    return {
        "id": id,
        "polygons": polygons,
        "polylines": polylines,
        "lines": lines,
        "arcs": arcs,
        "circles": circles,
    }


## Renders the engraved heraldic bronze relief inside the octagonal seal.
func _glyph(id: String, color: Color = AMBER, s: float = 0.76) -> void:
    var geom := glyph_geometry(id, s)
    var stroke_w := maxf(1.2, 2.0 * s)
    var fill_col := Color(color.r, color.g, color.b, color.a * 0.30)
    var shadow_off := Vector2(0.65, 0.85)
    var shadow_col := Color(SEAL_SHADOW.r, SEAL_SHADOW.g, SEAL_SHADOW.b, color.a * 0.70)

    for poly: PackedVector2Array in geom.polygons:
        draw_colored_polygon(poly, fill_col)
        draw_polyline(poly, color, stroke_w, false)
        draw_line(poly[poly.size() - 1], poly[0], color, stroke_w, false)
    if id == "thorn_downstrike":
        # Central dark cleft slit down the downward spike-needle
        draw_line(Vector2(0.0, -9.2 * s), Vector2(0.0, 2.2 * s), SEAL_SHADOW, maxf(1.1, 1.5 * s), false)
    for line_pair: Array in geom.lines:
        var a: Vector2 = line_pair[0]
        var b: Vector2 = line_pair[1]
        draw_line(a + shadow_off, b + shadow_off, shadow_col, stroke_w, false)
        draw_line(a, b, color, stroke_w, false)
    for path: PackedVector2Array in geom.polylines:
        var shifted := PackedVector2Array()
        shifted.resize(path.size())
        for idx in path.size():
            shifted[idx] = path[idx] + shadow_off
        draw_polyline(shifted, shadow_col, stroke_w, false)
        draw_polyline(path, color, stroke_w, false)
    for arc_data: Dictionary in geom.arcs:
        var c: Vector2 = arc_data.c
        var r: float = float(arc_data.r)
        draw_arc(c, r, float(arc_data.a0), float(arc_data.a1), int(arc_data.pts), color, maxf(1.1, 1.7 * s), false)
    for circle_data: Dictionary in geom.circles:
        var c: Vector2 = circle_data.c
        var r: float = float(circle_data.r)
        if bool(circle_data.filled):
            draw_circle(c, r, color)
        else:
            draw_arc(c, r, 0.0, TAU, 14, color, maxf(1.1, 1.65 * s), false)
