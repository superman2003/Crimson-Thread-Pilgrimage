extends RefCounted
## Cosmetic event hooks; never mutate the Player's contact, velocity or jump budget.
const POLICY := preload("res://scripts/combat_visual_policy.gd")
const ATLAS := preload("res://assets/vfx/player_movement/player_movement.png")
const FAMILIES := ["double_jump","wall_grip","land"]
const SIDE_META := &"movement_art_wall_side"
const INK_DUST := Color("#1c232b")
const DUST_WARM := Color("#d7cebe")
const DUST_PALE := Color("#f3ede0")
const SILK_CRIMSON := Color("#e03b57")
const SILK_IVORY := Color("#fbf5e6")
const SPARK_GOLD := Color("#f7d688")
const REDUCED_OVERLAY_ALPHA := 0.36
const MAX_FRAME_DELTA := 0.032

static func land_tier_profile(tier: int) -> Dictionary:
    if tier >= 3:
        return {
            "tier": 3,
            "spread_x": 84.0,
            "arc_count": 3,
            "pebble_count": 6,
            "has_shock_ellipse": true,
            "plume_height": 22.0,
            "stroke_w": 2.6,
        }
    if tier == 2:
        return {
            "tier": 2,
            "spread_x": 56.0,
            "arc_count": 2,
            "pebble_count": 4,
            "has_shock_ellipse": false,
            "plume_height": 14.0,
            "stroke_w": 2.0,
        }
    return {
        "tier": 1,
        "spread_x": 34.0,
        "arc_count": 1,
        "pebble_count": 0,
        "has_shock_ellipse": false,
        "plume_height": 8.5,
        "stroke_w": 1.5,
    }

static func _overlay_color(base: Color, alpha: float, reduced: bool) -> Color:
    var clamped := clampf(alpha, 0.0, 1.0)
    if reduced:
        clamped = minf(clamped, REDUCED_OVERLAY_ALPHA)
    return Color(base.r, base.g, base.b, clamped)

static func _quad_curve(p0: Vector2, p1: Vector2, p2: Vector2, steps: int = 5) -> PackedVector2Array:
    var count := maxi(2, steps)
    var pts := PackedVector2Array()
    pts.resize(count + 1)
    for idx in range(count + 1):
        var u := float(idx) / float(count)
        var inv := 1.0 - u
        pts[idx] = p0 * (inv * inv) + p1 * (2.0 * inv * u) + p2 * (u * u)
    return pts
static func frame_rect(family: String, frame: int) -> Rect2:
    var row := FAMILIES.find(family)
    return Rect2(frame*192,row*192,192,192) if row>=0 and frame>=0 and frame<6 else Rect2()
static func paint(host: Node2D, family: String, frame: int, direction: int, size: float, alpha: float) -> void:
    host.draw_set_transform(Vector2.ZERO,0,Vector2(direction,1))
    var anchor_y := .5 if family=="wall_grip" else 154.0/192.0
    host.draw_texture_rect_region(ATLAS,Rect2(-size/2,-size*anchor_y,size,size),frame_rect(family,frame),Color(1,1,1,alpha))
    host.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
static func clear(player: Node) -> void:
    player.set_meta(SIDE_META,0)
    for node in player.get_children():
        if node.has_meta("player_movement_art"): node.visible=false; node.queue_free()
static func clear_wall(player: Node) -> void:
    for node in player.get_children():
        if node.has_meta("player_movement_art") and node.family=="wall_grip" and node.held:
            node.visible=false; node.queue_free()
static func double_jump(player: Node2D) -> Node2D: return _attach(player,"double_jump",player.facing,false,false,0)
static func land(player: CharacterBody2D, fall_speed: float, heavy_impact: bool = false) -> Node2D:
    var tier3 := heavy_impact or fall_speed >= 1050.0
    var heavy := tier3 or fall_speed >= 620.0
    var node := _attach(player,"land",player.facing,false,heavy,fall_speed,tier3) as MotionVisual
    if node == null:
        return null
    # The marker belongs to a contact, not the player who is already moving
    # away. Keep the existing player-owned budget and cleanup, but not its transform.
    node.top_level = true
    node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
    node.global_position = player.global_position
    for index in range(player.get_slide_collision_count() - 1, -1, -1):
        var hit := player.get_slide_collision(index)
        if hit.get_normal().dot(player.up_direction) < cos(player.floor_max_angle):
            continue
        var floor_body := hit.get_collider() as Node2D
        if is_instance_valid(floor_body):
            node.support = weakref(floor_body)
            node.support_point = floor_body.to_local(node.global_position)
        break
    return node
static func skid_dust(player: Node2D, slide_dir: int) -> Node2D:
    var host := player.get_parent()
    if not is_instance_valid(host) or not host.is_inside_tree():
        return null
    var dir := -1 if slide_dir < 0 else 1
    var node := SkidDustVisual.new()
    node.name = "PlayerSkidDust"
    node.owner_ref = weakref(player)
    node.direction = dir
    node.z_index = 34
    node.size = 56.0
    node.duration = 0.20
    node.paint_frame = paint
    node.paint_overlay = paint_skid_overlay
    node.reduced = not bool(player.get_meta("accessibility", {}).get("flash_enabled", true))
    node.opacity = 0.30 if node.reduced else 0.62
    if node.reduced:
        node.frame = 3
    node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
    if not POLICY.attach_secondary(host, node, &"motion", player):
        return null
    node.global_position = player.global_position + Vector2(float(dir) * 8.0, 0.0)
    return node
static func wall_jump(player: Node2D, contact_side: int) -> Node2D:
    clear_wall(player); player.set_meta(SIDE_META,0)
    return _attach(player,"wall_grip",contact_side,false,false,0)
static func side_from_wall_normal(normal: Vector2) -> int:
    if is_zero_approx(normal.x): return 0
    return -1 if normal.x > 0.0 else 1
static func wall_state(player: Node2D) -> void:
    var side := 0
    if player.wall_sliding and player.is_on_wall() and not player.is_on_floor() and not player.ui_input_locked:
        side=side_from_wall_normal(player.get_wall_normal())
    if side==int(player.get_meta(SIDE_META,0)):return
    clear_wall(player); player.set_meta(SIDE_META,side)
    # Latch the edge even when a full cosmetic budget rejects admission.
    if side!=0:_attach(player,"wall_grip",side,true,false,0)
static func _attach(player: Node2D, family: String, direction: int, held: bool, heavy: bool, fall_speed: float, tier3: bool = false) -> Node2D:
    var node := MotionVisual.new()
    node.set_meta("player_movement_art",true)
    node.name="PlayerMovementArt_"+family
    node.owner_ref=weakref(player); node.family=family; node.direction=direction; node.held=held; node.heavy=heavy; node.fall_speed=fall_speed
    node.land_tier = (3 if tier3 else (2 if heavy else 1)) if family == "land" else 0
    node.position=Vector2(direction*17,-42) if family=="wall_grip" else Vector2.ZERO
    node.z_index=34 if family=="land" else 58
    node.size=(156.0 if tier3 else (128.0 if heavy else 88.0)) if family=="land" else (52.0 if family=="wall_grip" else 106.0)
    node.duration=(.28 if tier3 else (.24 if heavy else .18)) if family=="land" else .24
    node.paint_frame=paint
    node.paint_overlay=paint_motion_overlay
    node.reduced=not bool(player.get_meta("accessibility",{}).get("flash_enabled",true))
    node.opacity=.4 if node.reduced else .8
    if node.reduced:node.frame=3
    return node if POLICY.attach_secondary(player,node,&"state" if held else &"motion",player) else null

static func paint_motion_overlay(host: Node2D, family: String, land_tier: int, heavy: bool, held: bool, direction: int, age: float, duration: float, reduced: bool) -> void:
    var life := maxf(0.001, duration)
    var raw_t := clampf(age / life, 0.0, 1.0)
    var t := 0.42 if reduced else raw_t
    var fade := 1.0 if held else clampf((life - age) / 0.06, 0.0, 1.0)
    if fade <= 0.001:
        return
    if family == "land":
        _paint_land_overlay(host, land_tier if land_tier > 0 else (2 if heavy else 1), t, fade, reduced)
    elif family == "double_jump":
        _paint_double_jump_wings(host, direction, t, fade, reduced)
    elif family == "wall_grip":
        if held:
            _paint_wall_grip_sparks(host, direction, age, reduced)
        else:
            _paint_wall_jump_rebound(host, direction, t, fade, reduced)

static func _paint_land_overlay(host: Node2D, tier: int, t: float, fade: float, reduced: bool) -> void:
    var profile := land_tier_profile(tier)
    var spread_x := float(profile.spread_x)
    var plume_h := float(profile.plume_height)
    var stroke_w := float(profile.stroke_w)
    var arc_count := int(profile.arc_count)
    var pebble_count := int(profile.pebble_count)
    var has_shock := bool(profile.has_shock_ellipse)
    var ease_out := 1.0 - pow(1.0 - t, 2.3)
    var ground_span := spread_x * (0.28 + 0.62 * ease_out)
    # Shared ground-compression ink crease across all 3 landing tiers.
    host.draw_line(
        Vector2(-ground_span, -0.5),
        Vector2(ground_span, -0.5),
        _overlay_color(INK_DUST, (0.34 + 0.14 * float(tier - 1)) * fade, reduced),
        stroke_w * 1.15,
        true
    )
    # Tier 3 ground-hugging horizontal shock-compression ellipse + crimson resonance chord.
    if has_shock:
        var shock_rx := lerpf(16.0, spread_x * 0.98, ease_out)
        var shock_alpha := (1.0 - t * 0.72) * fade
        host.draw_set_transform(Vector2(0.0, -2.5), 0.0, Vector2(1.0, 0.24))
        host.draw_arc(Vector2.ZERO, shock_rx + 1.8, 0.0, TAU, 18, _overlay_color(INK_DUST, 0.44 * shock_alpha, reduced), 3.4, false)
        host.draw_arc(Vector2.ZERO, shock_rx, 0.0, TAU, 18, _overlay_color(DUST_PALE, 0.76 * shock_alpha, reduced), lerpf(3.0, 0.9, t), false)
        host.draw_arc(Vector2.ZERO, shock_rx * 0.68, 0.0, TAU, 16, _overlay_color(SILK_CRIMSON, 0.52 * shock_alpha, reduced), lerpf(2.0, 0.6, t), false)
        host.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
    # Outward sweeping dust wisps / twin low-skimming air-cushion arcs / billowing plumes.
    for side: float in [-1.0, 1.0]:
        for arc_idx in range(arc_count):
            var layer_ratio := float(arc_idx) / float(maxi(1, arc_count))
            var x0 := side * (6.0 + 10.0 * layer_ratio + spread_x * 0.14 * ease_out)
            var x2 := side * lerpf(14.0 + 6.0 * layer_ratio, spread_x * (1.0 - 0.16 * layer_ratio), ease_out)
            var x1 := lerpf(x0, x2, 0.58)
            var rise := plume_h * (1.0 - 0.22 * layer_ratio) * (0.45 + 0.55 * sin(t * PI * 0.85))
            var y0 := -1.5 - 2.0 * layer_ratio
            var y1 := -rise * (0.55 if tier == 1 else 0.78)
            var y2 := -rise * (0.85 if tier >= 3 else 0.48)
            var curve := _quad_curve(Vector2(x0, y0), Vector2(x1, y1), Vector2(x2, y2), 5)
            var arc_alpha := (0.68 - 0.12 * layer_ratio) * (1.0 - t * 0.55) * fade
            host.draw_polyline(curve, _overlay_color(INK_DUST, arc_alpha * 0.68, reduced), stroke_w + 1.4, false)
            var dust_col := DUST_PALE if arc_idx == 0 else DUST_WARM
            host.draw_polyline(curve, _overlay_color(dust_col, arc_alpha, reduced), maxf(1.0, stroke_w * (1.0 - 0.2 * layer_ratio)), false)
            if tier >= 3 and arc_idx == 0:
                var curl_tip := Vector2(x2, y2)
                var curl_pts := _quad_curve(
                    curl_tip,
                    curl_tip + Vector2(side * 6.0, -7.0),
                    curl_tip + Vector2(-side * 4.0, -10.5),
                    4
                )
                host.draw_polyline(curl_pts, _overlay_color(DUST_PALE, arc_alpha * 0.82, reduced), 1.8, false)
    # Tier 2 / Tier 3 kicked stone pebble specks hopping along deterministic ballistic arcs.
    if pebble_count > 0:
        for i in range(pebble_count):
            var side := -1.0 if (i % 2 == 0) else 1.0
            var rank := float(int(i / 2))
            var px := side * lerpf(10.0 + rank * 6.0, spread_x * (0.62 + 0.16 * rank), ease_out)
            var peak := (11.0 if tier == 2 else 19.0) + rank * 4.5
            var py := -2.5 - sin(clampf(t * 1.15, 0.0, 1.0) * PI) * peak
            var rad := (2.0 if tier == 2 else 2.6) - rank * 0.25
            var p_alpha := (1.0 - t * 0.65) * fade
            host.draw_circle(Vector2(px, py), rad + 0.9, _overlay_color(INK_DUST, p_alpha * 0.78, reduced))
            host.draw_circle(Vector2(px, py), rad, _overlay_color(DUST_WARM, p_alpha * 0.92, reduced))
            if tier >= 3:
                host.draw_line(
                    Vector2(px - side * 5.0, py + 2.5),
                    Vector2(px, py),
                    _overlay_color(DUST_PALE, p_alpha * 0.48, reduced),
                    1.2,
                    true
                )

static func _paint_double_jump_wings(host: Node2D, _direction: int, t: float, fade: float, reduced: bool) -> void:
    var unfurl := 1.0 - pow(1.0 - t, 2.2)
    var alpha := (1.0 - t * 0.52) * fade
    # Central downward silk-knot chevron beneath Jian's boots.
    var knot := PackedVector2Array([
        Vector2(-6.5 * (0.7 + 0.3 * unfurl), -1.0),
        Vector2(0.0, 8.5 + 4.5 * unfurl),
        Vector2(6.5 * (0.7 + 0.3 * unfurl), -1.0),
    ])
    host.draw_polyline(knot, _overlay_color(SILK_CRIMSON, 0.72 * alpha, reduced), 2.4, true)
    host.draw_polyline(knot, _overlay_color(SILK_IVORY, 0.88 * alpha, reduced), 1.1, true)
    # Twin symmetrical gossamer crimson-and-ivory silk-wing filaments unfurling beneath the feet.
    for side: float in [-1.0, 1.0]:
        var span := lerpf(20.0, 52.0, unfurl)
        var droop := lerpf(-4.0, 12.0, t)
        var outer := _quad_curve(
            Vector2(side * 4.0, -2.0),
            Vector2(side * span * 0.62, -13.0 + droop * 0.35),
            Vector2(side * span, 4.0 + droop),
            5
        )
        var mid := _quad_curve(
            Vector2(side * 3.0, 0.0),
            Vector2(side * span * 0.56, -7.5 + droop * 0.45),
            Vector2(side * span * 0.86, 8.0 + droop * 0.9),
            5
        )
        var inner := _quad_curve(
            Vector2(side * 2.5, 2.0),
            Vector2(side * span * 0.44, -2.0 + droop * 0.5),
            Vector2(side * span * 0.68, 12.0 + droop * 0.75),
            4
        )
        host.draw_polyline(outer, _overlay_color(SILK_CRIMSON, 0.82 * alpha, reduced), lerpf(2.8, 1.1, t), false)
        host.draw_polyline(mid, _overlay_color(SILK_IVORY, 0.90 * alpha, reduced), lerpf(2.0, 0.8, t), false)
        host.draw_polyline(inner, _overlay_color(SILK_CRIMSON, 0.60 * alpha, reduced), lerpf(1.5, 0.6, t), false)
        # Delicate drifting gossamer wingtip motes.
        for mote_i in range(2):
            var m_off := float(mote_i) * 0.25
            var tip_pos := Vector2(side * (span * (0.78 + 0.18 * float(mote_i))), 3.0 + droop - 6.0 * unfurl - m_off * 10.0)
            host.draw_circle(tip_pos, 1.7 - 0.4 * float(mote_i), _overlay_color(SILK_IVORY, 0.85 * alpha, reduced))

static func _paint_wall_grip_sparks(host: Node2D, direction: int, age: float, reduced: bool) -> void:
    var dir_f := -1.0 if direction < 0 else 1.0
    var wall_x := dir_f * 7.0
    var away := -dir_f
    # Vertical friction scrape seam hugging the wall contact edge.
    host.draw_line(
        Vector2(wall_x, -16.0),
        Vector2(wall_x, 16.0),
        _overlay_color(INK_DUST, 0.52, reduced),
        2.6,
        true
    )
    host.draw_line(
        Vector2(wall_x - away * 0.6, -13.0),
        Vector2(wall_x - away * 0.6, 13.0),
        _overlay_color(DUST_PALE, 0.64, reduced),
        1.2,
        true
    )
    # Five bright friction grit/sparks drifting upward and peeling off the wall edge.
    for i in range(5):
        var phase := (0.22 + float(i) * 0.17) if reduced else fmod(age * 4.6 + float(i) * 0.21, 1.0)
        var s_fade := sin(phase * PI)
        if s_fade <= 0.02:
            continue
        var sx := wall_x + away * (1.8 + (7.5 + float(i % 3) * 3.5) * phase * phase)
        var sy := (11.0 - float(i) * 4.2) - 21.0 * phase
        var tail := Vector2(sx - away * 3.2, sy + 5.2)
        var spark_col := SPARK_GOLD if (i % 2 == 0) else SILK_IVORY
        host.draw_line(tail, Vector2(sx, sy), _overlay_color(spark_col, 0.86 * s_fade, reduced), 1.6, true)
        host.draw_circle(Vector2(sx, sy), 1.5, _overlay_color(INK_DUST, 0.58 * s_fade, reduced))
        host.draw_circle(Vector2(sx, sy), 1.0, _overlay_color(spark_col, 0.94 * s_fade, reduced))

static func _paint_wall_jump_rebound(host: Node2D, direction: int, t: float, fade: float, reduced: bool) -> void:
    var dir_f := -1.0 if direction < 0 else 1.0
    var wall_x := dir_f * 7.0
    var kick := -dir_f
    var ease_out := 1.0 - pow(1.0 - t, 2.2)
    var alpha := (1.0 - t * 0.55) * fade
    # Directional wall-kick rebound crescent braced against the wall plane.
    var crescent := _quad_curve(
        Vector2(wall_x, -18.0 - 5.0 * ease_out),
        Vector2(wall_x + kick * (14.0 + 18.0 * ease_out), -2.0),
        Vector2(wall_x, 16.0 + 5.0 * ease_out),
        10
    )
    host.draw_polyline(crescent, _overlay_color(INK_DUST, 0.62 * alpha, reduced), 3.4, true)
    host.draw_polyline(crescent, _overlay_color(SILK_IVORY, 0.88 * alpha, reduced), 1.9, true)
    # Outer directional rebound slipstream arc pushing away along kick direction.
    var outer_arc := _quad_curve(
        Vector2(wall_x + kick * 8.0, -14.0),
        Vector2(wall_x + kick * (24.0 + 22.0 * ease_out), -8.0 - 8.0 * ease_out),
        Vector2(wall_x + kick * (16.0 + 14.0 * ease_out), 10.0),
        8
    )
    host.draw_polyline(outer_arc, _overlay_color(SILK_CRIMSON, 0.66 * alpha, reduced), 1.7, true)
    # Four kicked wall-grit sparks streaking diagonally upward away from the wall.
    for i in range(4):
        var frac := float(i) / 3.0
        var vy := lerpf(-22.0, 6.0, frac)
        var dist := lerpf(8.0, 34.0 + float(i % 2) * 8.0, ease_out)
        var head := Vector2(wall_x + kick * dist, vy * (0.45 + 0.55 * ease_out))
        var tail := head - Vector2(kick * 7.5, vy * 0.22)
        host.draw_line(tail, head, _overlay_color(SPARK_GOLD, 0.88 * alpha, reduced), 1.8, true)
        host.draw_circle(head, 1.3, _overlay_color(SILK_IVORY, 0.92 * alpha, reduced))

static func paint_skid_overlay(host: Node2D, direction: int, age: float, duration: float, reduced: bool) -> void:
    var life := maxf(0.001, duration)
    var raw_t := clampf(age / life, 0.0, 1.0)
    var t := 0.42 if reduced else raw_t
    var fade := clampf((life - age) / 0.08, 0.0, 1.0)
    if fade <= 0.001:
        return
    var dir_f := -1.0 if direction < 0 else 1.0
    var back := -dir_f
    var ease_out := 1.0 - pow(1.0 - t, 2.0)
    var alpha := (0.76 * (1.0 - t * 0.45)) * fade
    var max_a := 0.30 if reduced else 1.0
    # Twin trailing heel-scrape streaks along the ground.
    var scrape_len := lerpf(16.0, 38.0, ease_out)
    host.draw_line(
        Vector2(back * 3.0, -1.2),
        Vector2(back * scrape_len, -1.2),
        Color(INK_DUST.r, INK_DUST.g, INK_DUST.b, minf(max_a, 0.58 * alpha)),
        2.2,
        true
    )
    host.draw_line(
        Vector2(back * 5.0, -3.4),
        Vector2(back * scrape_len * 0.82, -3.8),
        Color(DUST_PALE.r, DUST_PALE.g, DUST_PALE.b, minf(max_a, 0.80 * alpha)),
        1.4,
        true
    )
    # Curling heel-kick dust wave crest.
    var wave := _quad_curve(
        Vector2(back * 4.0, -2.0),
        Vector2(back * (15.0 + 10.0 * ease_out), -11.0 - 4.0 * ease_out),
        Vector2(back * (24.0 + 12.0 * ease_out), -6.0 - 6.0 * ease_out),
        7
    )
    host.draw_polyline(wave, Color(DUST_WARM.r, DUST_WARM.g, DUST_WARM.b, minf(max_a, 0.72 * alpha)), 2.0, true)
    # Three scraped grit specks skittering low off the braking boot.
    for i in range(3):
        var gx := back * lerpf(8.0 + float(i) * 5.0, 24.0 + float(i) * 8.0, ease_out)
        var gy := -2.5 - sin(t * PI) * (6.5 + float(i) * 2.5)
        host.draw_circle(Vector2(gx, gy), 1.8, Color(INK_DUST.r, INK_DUST.g, INK_DUST.b, minf(max_a, 0.64 * alpha)))
        host.draw_circle(Vector2(gx, gy), 1.1, Color(SPARK_GOLD.r, SPARK_GOLD.g, SPARK_GOLD.b, minf(max_a, 0.84 * alpha)))

class MotionVisual extends Node2D:
    var owner_ref: WeakRef
    var support: WeakRef
    var support_point := Vector2.ZERO
    var family:="double_jump"
    var direction:=1
    var held:=false
    var heavy:=false
    var land_tier:=0
    var fall_speed:=0.0
    var size:=106.0
    var duration:=.24
    var age:=0.0
    var sampled:=false
    var frame:=0
    var opacity:=.8
    var reduced:=false
    var paint_frame:Callable
    var paint_overlay:Callable
    func valid_owner(player: Node) -> bool:
        if not is_instance_valid(player) or player.is_queued_for_deletion() or player.death_timer>0:return false
        return not held or (not player.ui_input_locked and player.wall_sliding and not player.is_on_floor() and player.is_on_wall() and -int(signf(player.get_wall_normal().x))==direction)
    func _process(delta: float) -> void:
        var player:Node=owner_ref.get_ref()
        if not valid_owner(player):
            if held and is_instance_valid(player) and int(player.get_meta(SIDE_META,0))==direction:player.set_meta(SIDE_META,0)
            visible=false;queue_free();return
        if support != null:
            var floor_body := support.get_ref() as Node2D
            if is_instance_valid(floor_body) and not floor_body.is_queued_for_deletion():
                global_position = floor_body.to_global(support_point)
        if sampled:age+=clampf(delta,0.0,MAX_FRAME_DELTA) if is_finite(delta) else 0.0
        else:sampled=true
        reduced=not bool(player.get_meta("accessibility",{}).get("flash_enabled",true))
        opacity=.4 if reduced else .8
        if held:frame=3 if reduced else mini(2,int(age*24))
        else:
            if age>=duration:visible=false;queue_free();return
            frame=3 if reduced else mini(5,int(age*6/duration))
            opacity*=clampf((duration-age)/.06,0,1)
        queue_redraw()
    func _draw() -> void:
        var player:Node=owner_ref.get_ref()
        if valid_owner(player):
            paint_frame.call(self,family,frame,direction,size,opacity)
            if paint_overlay.is_valid():
                paint_overlay.call(self,family,land_tier,heavy,held,direction,age,duration,reduced)
class SkidDustVisual extends Node2D:
    var owner_ref: WeakRef
    var direction := 1
    var size := 56.0
    var duration := 0.20
    var age := 0.0
    var sampled := false
    var frame := 0
    var opacity := 0.62
    var reduced := false
    var paint_frame: Callable
    var paint_overlay: Callable
    func _process(delta: float) -> void:
        var player: Node = owner_ref.get_ref()
        if not is_instance_valid(player) or player.is_queued_for_deletion() or player.death_timer > 0.0:
            visible = false
            queue_free()
            return
        var step_dt := clampf(delta, 0.0, MAX_FRAME_DELTA) if is_finite(delta) else 0.0
        if sampled:
            age += step_dt
            global_position.x += float(direction) * 28.0 * step_dt
        else:
            sampled = true
        reduced = not bool(player.get_meta("accessibility", {}).get("flash_enabled", true))
        opacity = 0.30 if reduced else 0.62
        if age >= duration:
            visible = false
            queue_free()
            return
        frame = 3 if reduced else mini(5, int(age * 6.0 / duration))
        opacity *= clampf((duration - age) / 0.08, 0.0, 1.0)
        queue_redraw()
    func _draw() -> void:
        var player: Node = owner_ref.get_ref()
        if is_instance_valid(player) and not player.is_queued_for_deletion() and player.death_timer <= 0.0:
            paint_frame.call(self, "land", frame, direction, size, opacity)
            if paint_overlay.is_valid():
                paint_overlay.call(self, direction, age, duration, reduced)
