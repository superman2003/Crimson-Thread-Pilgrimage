extends Node2D
## A01: a closed ability gate names the permanent ability that opens it. The
## pictogram is always on the gate face at eye height; the written name only
## appears while the Player is close, like interaction captions. The sign is a
## child of the gate body, so opening the gate removes it with the wall.
const FONT := preload("res://assets/fonts/GlobalTypeface.otf")
const PROMPTS := preload("res://scripts/input_prompt_bindings.gd")
const AMBER := Color(0.93, 0.67, 0.30)
const READY_TINT := Color(0.55, 0.92, 0.84)
const RETURN_TINT := Color(0.69, 0.87, 0.68)
const PLATE := Color(0.06, 0.07, 0.07, 0.86)
const NEAR := 180.0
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
    if close != nearby or on_return_side != showing_return or ready != action_ready or hint != _cached_action_hint:
        nearby = close
        showing_return = on_return_side
        action_ready = ready
        _cached_action_hint = hint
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


func _draw() -> void:
    var ready_now := _owns_action_ability()
    var tint := RETURN_TINT if showing_return else (READY_TINT if ready_now else AMBER)
    draw_circle(Vector2.ZERO, 17.0, PLATE)
    draw_arc(Vector2.ZERO, 17.0, 0.0, TAU, 32, tint, 2.0, true)
    if showing_return:
        draw_line(Vector2(0, -8), Vector2(0, 8), tint, 2.0, true)
        draw_polyline(PackedVector2Array([Vector2(-6, -2), Vector2(0, -8), Vector2(6, -2)]), tint, 2.0, true)
    else:
        _glyph(ability, tint)
    var label := caption()
    if nearby and not label.is_empty():
        var size := FONT.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
        var box := Rect2(Vector2(-size.x * 0.5 - 8.0, -52.0), Vector2(size.x + 16.0, 24.0))
        draw_rect(box, PLATE)
        draw_rect(box, tint, false, 1.0)
        draw_string(FONT, Vector2(-size.x * 0.5, -35.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, tint)


## One stroke pictogram per ability, readable at gameplay zoom.
func _glyph(id: String, color: Color = AMBER) -> void:
    match id:
        "thread_dash":
            for x in [-6.0, 3.0]:
                draw_polyline(PackedVector2Array([Vector2(x - 4, -7), Vector2(x + 4, 0), Vector2(x - 4, 7)]), color, 2.5, true)
        "silk_wall_grip":
            draw_line(Vector2(6, -10), Vector2(6, 10), color, 2.5, true)
            for y in [-5.0, 4.0]:
                draw_polyline(PackedVector2Array([Vector2(-6, y + 4), Vector2(2, y), Vector2(6, y)]), color, 2.0, true)
        "double_thread_jump":
            for y in [-4.0, 5.0]:
                draw_polyline(PackedVector2Array([Vector2(-7, y + 4), Vector2(0, y - 3), Vector2(7, y + 4)]), color, 2.5, true)
        "thorn_downstrike":
            draw_line(Vector2(0, -10), Vector2(0, 3), color, 2.5, true)
            draw_polyline(PackedVector2Array([Vector2(-5, -2), Vector2(0, 4), Vector2(5, -2)]), color, 2.5, true)
            draw_polyline(PackedVector2Array([Vector2(-9, 9), Vector2(-3, 7), Vector2(0, 10), Vector2(4, 7), Vector2(9, 9)]), color, 2.0, true)
        "bell_guard":
            draw_polyline(PackedVector2Array([
                Vector2(-9, 6), Vector2(-7, 2), Vector2(-6, -5),
                Vector2(-3, -9), Vector2(3, -9), Vector2(6, -5),
                Vector2(7, 2), Vector2(9, 6), Vector2(-9, 6)
            ]), color, 2.2, true)
            draw_circle(Vector2(0, 9), 2.0, color)
            draw_arc(Vector2(0, 0), 12.0, -PI * 0.78, -PI * 0.22, 10, color, 1.8, true)
        "lantern_phase":
            for index in 8:
                var a := TAU * index / 8.0
                draw_line(Vector2.from_angle(a) * 6.0, Vector2.from_angle(a + 0.4) * 6.0, color, 2.0, true)
            draw_circle(Vector2.ZERO, 2.5, color)
        "crown_resonance":
            draw_circle(Vector2(0, 4), 2.5, color)
            for radius in [6.0, 10.0]:
                draw_arc(Vector2(0, 4), radius, PI * 1.15, PI * 1.85, 10, color, 2.0, true)
        "echo_hook":
            draw_line(Vector2(0, -10), Vector2(0, 3), color, 2.5, true)
            draw_arc(Vector2(-4, 3), 4.0, 0.0, PI, 10, color, 2.5, true)
        _:
            draw_circle(Vector2.ZERO, 3.0, color)
