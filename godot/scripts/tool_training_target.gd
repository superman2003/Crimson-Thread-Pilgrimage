extends "res://scripts/enemy_actor.gd"
## A tool practice puppet in the real level. Unlike the skill practice rack it
## runs the normal enemy AI, so a lure pulls it, salt fog blinds its practice
## beam and a trip spike stops its walk. It deals no damage, is never a
## progression enemy or loot source, and stands back up after being knocked down.
const RELIC_ART := preload("res://scripts/world_relic_wayfinding_art.gd")
const DRAW_CULL_MARGIN := 180.0
const DRAW_LOCAL_BOUNDS := Rect2(-64.0, -96.0, 128.0, 130.0)
const RECOVERY_SECONDS := 1.5

# Named cast-brass, dark-iron escapement, and crimson marionette pull-thread palette.
const PAL_SOCKET_SHADOW := Color(0.039, 0.047, 0.055, 0.52)
const PAL_BRASS_DARK := Color(0.420, 0.325, 0.192, 0.96)
const PAL_BRASS_GOLD := Color(0.847, 0.690, 0.412, 0.98)
const PAL_BRASS_BRIGHT := Color(0.953, 0.835, 0.569, 1.0)
const PAL_SPRING_BRASS := Color(0.761, 0.608, 0.369, 0.94)
const PAL_IRON_WELL := Color(0.129, 0.153, 0.173, 0.96)
const PAL_IRON_BAR := Color(0.286, 0.329, 0.365, 0.96)
const PAL_MARIONETTE_CRIMSON := Color(0.835, 0.294, 0.290, 0.96)
const PAL_MARIONETTE_SILK := Color(0.953, 0.631, 0.545, 0.92)
const PAL_STATUS_TRIP := Color(0.784, 0.451, 0.294, 0.92)
const PAL_STATUS_LURE := Color(0.922, 0.722, 0.353, 0.90)
const PAL_STATUS_FOG := Color(0.886, 0.902, 0.859, 0.84)

var training_reset := 0.0
var last_draw_culled := false
var last_draw_primitives := 0
var _was_culled_or_dirty := true
var _had_dynamic_visual := false

func _ready() -> void:
    super._ready()
    collision_mask = 0
    set_meta("tool_training_target", true)
    _sync_art_sprite_visibility(RELIC_ART.has_sheet("A-073"))

func _sync_art_sprite_visibility(using_art: bool) -> void:
    if sprite != null and is_instance_valid(sprite):
        var want_visible := not using_art
        if sprite.visible != want_visible:
            sprite.visible = want_visible

func current_art_frame() -> int:
    var recovering := hp <= 0 or training_reset > 0.0
    if recovering:
        var progress := clampf(1.0 - training_reset / RECOVERY_SECONDS, 0.0, 1.0)
        return 3 if progress >= 0.65 else 2
    if trip_timer > 0.0:
        return 2
    if lure_timer > 0.0:
        return 1
    if interference_timer > 0.0:
        return 3
    return 0

func _is_onscreen_for_draw() -> bool:
    if not is_inside_tree() or not is_visible_in_tree():
        return false
    var canvas := get_global_transform_with_canvas()
    if not canvas.is_finite():
        return false
    return get_viewport_rect().grow(DRAW_CULL_MARGIN).intersects(canvas * DRAW_LOCAL_BOUNDS)

func _sync_puppet_redraw() -> void:
    var onscreen := _is_onscreen_for_draw()
    var has_dynamic := hp <= 0 or training_reset > 0.0 or trip_timer > 0.0 or lure_timer > 0.0 or interference_timer > 0.0 or salt_mark_timer > 0.0 or snare_timer > 0.0
    if onscreen:
        if has_dynamic or _was_culled_or_dirty or _had_dynamic_visual:
            queue_redraw()
            _was_culled_or_dirty = false
            _had_dynamic_visual = has_dynamic
    elif not _was_culled_or_dirty:
        _was_culled_or_dirty = true
        queue_redraw()

func _physics_process(delta: float) -> void:
    training_reset = maxf(0.0, training_reset - delta)
    if hp <= 0:
        if training_reset <= 0.0:
            hp = max_hp
        _sync_puppet_redraw()
        return
    super._physics_process(delta)
    _sync_puppet_redraw()

func _draw() -> void:
    if not _is_onscreen_for_draw():
        last_draw_culled = true
        last_draw_primitives = 0
        return
    last_draw_culled = false
    var p := 0
    var recovering := hp <= 0 or training_reset > 0.0
    var progress := clampf(1.0 - training_reset / RECOVERY_SECONDS, 0.0, 1.0) if recovering else 1.0

    # Layer 1: Ground shadow and hand-drawn clockwork marionette (A-073: 0=rest,
    # 1=lured, 2=tripped, 3=rebound) with clean procedural spring-socket fallback.
    draw_colored_polygon(PackedVector2Array([
        Vector2(-32.0, 23.0), Vector2(32.0, 23.0), Vector2(28.0, 27.0), Vector2(-28.0, 27.0),
    ]), PAL_SOCKET_SHADOW)
    var facing_sign := -1.0 if direction < 0 else 1.0
    var puppet_tint := Color(1.0, 0.96, 0.88, 1.0) if flash_timer > 0.0 else Color.WHITE
    if RELIC_ART.draw_anchored(self, "A-073", current_art_frame(), Vector2(0.0, 25.0), Vector2(0.62 * facing_sign, 0.62), puppet_tint, true):
        _sync_art_sprite_visibility(true)
        p += 2
    else:
        _sync_art_sprite_visibility(false)
        draw_colored_polygon(PackedVector2Array([
            Vector2(-26.0, 18.0), Vector2(26.0, 18.0), Vector2(30.0, 24.0), Vector2(-30.0, 24.0),
        ]), PAL_BRASS_DARK)
        draw_line(Vector2(-25.0, 18.5), Vector2(25.0, 18.5), PAL_BRASS_BRIGHT, 1.5)
        draw_rect(Rect2(Vector2(-10.0, 17.0), Vector2(20.0, 5.5)), PAL_IRON_WELL, true)
        # Coiled brass return spring (compresses when knocked down, extends upright as winched).
        var spring_top_y := lerpf(15.5, 5.0, progress)
        var spring_mid1_y := lerpf(18.5, 14.0, progress)
        var spring_mid2_y := lerpf(17.0, 9.5, progress)
        var spring_lean := (1.0 - progress) * 8.0
        draw_polyline(PackedVector2Array([
            Vector2(-5.0, 20.0),
            Vector2(5.5 + spring_lean * 0.3, spring_mid1_y),
            Vector2(-5.5 + spring_lean * 0.6, spring_mid2_y),
            Vector2(4.0 + spring_lean, spring_top_y),
        ]), PAL_SPRING_BRASS, 2.0)
        draw_circle(Vector2(-21.0, 21.0), 1.8, PAL_BRASS_BRIGHT)
        draw_circle(Vector2(21.0, 21.0), 1.8, PAL_BRASS_BRIGHT)
        p += 7

    # Layer 2: Tool-status micro-accents while standing.
    if not recovering:
        if trip_timer > 0.0:
            draw_arc(Vector2(0.0, 18.0), 15.0, PI, TAU, 10, PAL_STATUS_TRIP, 2.2)
            p += 1
        if lure_timer > 0.0:
            draw_arc(Vector2(0.0, -14.0), 17.0, -PI * 0.82, -PI * 0.18, 10, PAL_STATUS_LURE, 2.0)
            p += 1
        if interference_timer > 0.0:
            draw_arc(Vector2(0.0, -12.0), 21.0, 0.0, TAU, 14, PAL_STATUS_FOG, 1.6)
            p += 1

    # Layer 3: Knockdown winding brass escapement gear arc & overhead crimson marionette winch threads.
    if recovering:
        var gear_center := Vector2(0.0, 4.0)
        var gear_r := 18.0
        var start_angle := -PI * 0.5
        var sweep := maxf(0.18, TAU * progress)
        draw_arc(gear_center, gear_r, 0.0, TAU, 16, PAL_IRON_WELL, 3.0)
        draw_arc(gear_center, gear_r, start_angle, start_angle + sweep, 16, PAL_BRASS_GOLD, 2.6)
        var spin := progress * TAU * 1.5
        var spoke_a := Vector2(cos(spin), sin(spin)) * 9.0
        var spoke_b := Vector2(-spoke_a.y, spoke_a.x)
        draw_line(gear_center - spoke_a, gear_center + spoke_a, PAL_BRASS_BRIGHT, 1.8)
        draw_line(gear_center - spoke_b, gear_center + spoke_b, PAL_BRASS_GOLD, 1.8)
        draw_circle(gear_center, 3.0, PAL_BRASS_BRIGHT)
        p += 5

        # Overhead forged crossbar & taut crimson marionette pull-threads winching the puppet upright.
        var bar_y := -76.0
        draw_line(Vector2(-28.0, bar_y), Vector2(28.0, bar_y), PAL_IRON_BAR, 3.2)
        draw_circle(Vector2(0.0, bar_y), 4.2, PAL_BRASS_GOLD)
        var anchor_y := lerpf(14.0, -12.0, progress)
        var left_anchor := Vector2(-13.0 + (1.0 - progress) * 5.0, anchor_y + (1.0 - progress) * 3.0)
        var mid_anchor := Vector2(0.0, anchor_y - 4.0)
        var right_anchor := Vector2(13.0 + (1.0 - progress) * 4.0, anchor_y - (1.0 - progress) * 2.0)
        draw_line(Vector2(-22.0, bar_y + 1.5), left_anchor, PAL_MARIONETTE_CRIMSON, 1.6)
        draw_line(Vector2(0.0, bar_y + 3.5), mid_anchor, PAL_MARIONETTE_SILK, 1.8)
        draw_line(Vector2(22.0, bar_y + 1.5), right_anchor, PAL_MARIONETTE_CRIMSON, 1.6)
        draw_circle(left_anchor, 2.2, PAL_BRASS_BRIGHT)
        draw_circle(mid_anchor, 2.5, PAL_BRASS_GOLD)
        draw_circle(right_anchor, 2.2, PAL_BRASS_BRIGHT)
        p += 8

    last_draw_primitives = p

func take_hit(amount: int, _hit_direction: int) -> void:
    if hp <= 0 or amount <= 0:
        return
    hp = maxi(0, hp - amount)
    _set_flash_amount(1.0)
    flash_timer = FLASH_TOTAL_TIME
    if hp <= 0:
        training_reset = 1.5
        _cancel_attack_effects()
        _clear_telegraph()
        active_attack = {}
        state = "patrol"
        queue_redraw()
