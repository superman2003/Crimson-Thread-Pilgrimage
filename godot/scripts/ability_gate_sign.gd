extends Node2D
## A01: a closed ability gate carries a recessed dark-bronze seal relief on the
## gate face; the written capsule appears only inside a tight near radius and
## yields whenever an active interaction target already owns the prompt.
const FONT := preload("res://assets/fonts/GlobalTypeface.otf")
const PROMPTS := preload("res://scripts/input_prompt_bindings.gd")
const AMBER := Color(0.86, 0.68, 0.42, 0.94)
const READY_TINT := Color(0.74, 0.88, 0.84, 0.94)
const RETURN_TINT := Color(0.80, 0.77, 0.66, 0.92)
const PLATE := Color(0.05, 0.05, 0.07, 0.88)
const CAPTION_RIM := Color(0.55, 0.43, 0.28, 0.80)
const DISTANT_SEAL_FILL := Color(0.06, 0.06, 0.07, 0.42)
const DISTANT_SEAL_BRONZE := Color(0.58, 0.45, 0.29, 0.42)
const MUTED_NEAR_SEAL := Color(0.66, 0.52, 0.34, 0.68)
const NEAR_SEAL_FILL := Color(0.06, 0.06, 0.08, 0.82)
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


func _process(_delta: float) -> void:
    if not is_instance_valid(host):
        return
    var player: Variant = host.get("player")
    var close: bool = player is Node2D and is_instance_valid(player) and (player as Node2D).global_position.distance_to(global_position) <= NEAR
    var on_return_side: bool = close and return_side != 0 and not return_room.is_empty() \
        and (player.global_position.x - global_position.x) * return_side > 0.0
    var ready := _owns_action_ability()
    var hint := _action_binding() if close and ready and not on_return_side else ""
    var suppressed := close and is_caption_suppressed()
    if close != nearby or on_return_side != showing_return or ready != action_ready or hint != _cached_action_hint or suppressed != _suppressed_by_target:
        nearby = close
        showing_return = on_return_side
        action_ready = ready
        _cached_action_hint = hint
        _suppressed_by_target = suppressed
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


func _draw() -> void:
    var ready_now := _owns_action_ability()
    var tint := RETURN_TINT if showing_return else (READY_TINT if ready_now else AMBER)
    var suppressed := is_caption_suppressed()
    if not nearby:
        draw_circle(Vector2.ZERO, 11.0, DISTANT_SEAL_FILL)
        draw_arc(Vector2.ZERO, 11.0, 0.0, TAU, 24, DISTANT_SEAL_BRONZE, 1.3, true)
        _glyph(ability, DISTANT_SEAL_BRONZE, 0.60)
        return
    var seal_tint := MUTED_NEAR_SEAL if suppressed else tint
    var seal_r := 11.5 if suppressed else 12.0
    draw_circle(Vector2.ZERO, seal_r, NEAR_SEAL_FILL)
    draw_arc(Vector2.ZERO, seal_r, 0.0, TAU, 28, seal_tint, 1.5, true)
    if showing_return:
        var s := 0.68
        draw_line(Vector2(0.0, -8.0 * s), Vector2(0.0, 8.0 * s), seal_tint, 1.8, true)
        draw_polyline(PackedVector2Array([Vector2(-6.0 * s, -2.0 * s), Vector2(0.0, -8.0 * s), Vector2(6.0 * s, -2.0 * s)]), seal_tint, 1.8, true)
    else:
        _glyph(ability, seal_tint, 0.68)
    if suppressed:
        return
    var label := caption()
    if not label.is_empty():
        var size := FONT.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
        var pill_h := 22.0
        var pill_w := size.x + 22.0
        var center_y := -38.0
        var box := Rect2(Vector2(-pill_w * 0.5, center_y - pill_h * 0.5), Vector2(pill_w, pill_h))
        draw_style_box(_pill_style(CAPTION_RIM), box)
        var baseline_y := center_y + (FONT.get_ascent(14) - FONT.get_descent(14)) * 0.5 - 0.5
        draw_string(FONT, Vector2(-size.x * 0.5, baseline_y), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, tint)


## One stroke pictogram per ability, scaled to sit inside the recessed seal.
func _glyph(id: String, color: Color = AMBER, s: float = 0.68) -> void:
    var w := maxf(1.25, 2.1 * s)
    match id:
        "thread_dash":
            for x in [-6.0, 3.0]:
                draw_polyline(PackedVector2Array([Vector2((x - 4.0) * s, -7.0 * s), Vector2((x + 4.0) * s, 0.0), Vector2((x - 4.0) * s, 7.0 * s)]), color, w, true)
        "silk_wall_grip":
            draw_line(Vector2(6.0 * s, -10.0 * s), Vector2(6.0 * s, 10.0 * s), color, w, true)
            for y in [-5.0, 4.0]:
                draw_polyline(PackedVector2Array([Vector2(-6.0 * s, (y + 4.0) * s), Vector2(2.0 * s, y * s), Vector2(6.0 * s, y * s)]), color, maxf(1.15, 1.8 * s), true)
        "double_thread_jump":
            for y in [-4.0, 5.0]:
                draw_polyline(PackedVector2Array([Vector2(-7.0 * s, (y + 4.0) * s), Vector2(0.0, (y - 3.0) * s), Vector2(7.0 * s, (y + 4.0) * s)]), color, w, true)
        "thorn_downstrike":
            draw_line(Vector2(0.0, -10.0 * s), Vector2(0.0, 3.0 * s), color, w, true)
            draw_polyline(PackedVector2Array([Vector2(-5.0 * s, -2.0 * s), Vector2(0.0, 4.0 * s), Vector2(5.0 * s, -2.0 * s)]), color, w, true)
            draw_polyline(PackedVector2Array([Vector2(-9.0 * s, 9.0 * s), Vector2(-3.0 * s, 7.0 * s), Vector2(0.0, 10.0 * s), Vector2(4.0 * s, 7.0 * s), Vector2(9.0 * s, 9.0 * s)]), color, maxf(1.15, 1.8 * s), true)
        "bell_guard":
            draw_polyline(PackedVector2Array([
                Vector2(-9.0 * s, 6.0 * s), Vector2(-7.0 * s, 2.0 * s), Vector2(-6.0 * s, -5.0 * s),
                Vector2(-3.0 * s, -9.0 * s), Vector2(3.0 * s, -9.0 * s), Vector2(6.0 * s, -5.0 * s),
                Vector2(7.0 * s, 2.0 * s), Vector2(9.0 * s, 6.0 * s), Vector2(-9.0 * s, 6.0 * s)
            ]), color, maxf(1.2, 1.9 * s), true)
            draw_circle(Vector2(0.0, 9.0 * s), 1.8 * s, color)
            draw_arc(Vector2.ZERO, 12.0 * s, -PI * 0.78, -PI * 0.22, 10, color, maxf(1.1, 1.6 * s), true)
        "lantern_phase":
            for index in 8:
                var a := TAU * index / 8.0
                draw_line(Vector2.from_angle(a) * (6.0 * s), Vector2.from_angle(a + 0.4) * (6.0 * s), color, maxf(1.15, 1.8 * s), true)
            draw_circle(Vector2.ZERO, 2.2 * s, color)
        "crown_resonance":
            draw_circle(Vector2(0.0, 4.0 * s), 2.2 * s, color)
            for radius in [6.0, 10.0]:
                draw_arc(Vector2(0.0, 4.0 * s), radius * s, PI * 1.15, PI * 1.85, 10, color, maxf(1.15, 1.8 * s), true)
        "echo_hook":
            draw_line(Vector2(0.0, -10.0 * s), Vector2(0.0, 3.0 * s), color, w, true)
            draw_arc(Vector2(-4.0 * s, 3.0 * s), 4.0 * s, 0.0, PI, 10, color, w, true)
        _:
            draw_circle(Vector2.ZERO, 2.6 * s, color)
