extends "res://scripts/enemy_actor.gd"
## A practice fixture in the real level, never a progression enemy or reward source.
const RELIC_ART := preload("res://scripts/world_relic_wayfinding_art.gd")
const DRAW_CULL_MARGIN := 180.0
const DRAW_LOCAL_BOUNDS := Rect2(-76.0, -84.0, 152.0, 116.0)
const RECOVERY_SECONDS := 1.5
const WARD_CHARGE_SECONDS := 1.5

# Named forged-iron, dark-oak, bronze-pendulum, crimson-silk, and salt-crystal palette.
const PAL_PLINTH_SHADOW := Color(0.039, 0.047, 0.055, 0.54)
const PAL_PLINTH_WOOD := Color(0.243, 0.173, 0.125, 0.96)
const PAL_PLINTH_HILITE := Color(0.420, 0.302, 0.212, 0.90)
const PAL_IRON_DARK := Color(0.145, 0.169, 0.192, 0.96)
const PAL_IRON_BAND := Color(0.322, 0.369, 0.404, 0.95)
const PAL_BRONZE_RING := Color(0.678, 0.545, 0.369, 0.78)
const PAL_BRONZE_RIVET := Color(0.824, 0.675, 0.439, 0.96)
const PAL_RING_CRIMSON := Color(0.753, 0.294, 0.282, 0.56)
const PAL_SNARE_SILK := Color(0.847, 0.427, 0.278, 0.94)
const PAL_SNARE_GLINT := Color(0.953, 0.741, 0.451, 0.96)
const PAL_SALT_RING := Color(0.871, 0.894, 0.855, 0.72)
const PAL_SALT_FACET := Color(0.941, 0.933, 0.859, 0.96)
const PAL_SALT_CORE := Color(1.0, 0.988, 0.937, 1.0)
const PAL_REKNIT_TRACK := Color(0.165, 0.129, 0.145, 0.84)
const PAL_REKNIT_SILK := Color(0.847, 0.310, 0.302, 0.98)
const PAL_REKNIT_SPARK := Color(0.969, 0.851, 0.600, 1.0)
const PAL_PENDULUM_BRONZE := Color(0.761, 0.584, 0.349, 0.96)
const PAL_PENDULUM_GOLD := Color(0.941, 0.808, 0.514, 0.98)
const PAL_WARD_GLOW := Color(0.941, 0.796, 0.467, 0.42)
const PAL_WARD_GOLD := Color(0.941, 0.808, 0.514, 0.98)
const PAL_WARD_CORE := Color(1.0, 0.957, 0.824, 1.0)

var training_reset := 0.0
var hit_count := 0
var guard_practice_clock := 0.0
var contact_ready := false
var contact_frame := -1
var last_draw_culled := false
var last_draw_primitives := 0
var _was_culled_or_dirty := true
var _had_status_visual := false
var _ward_strike_dir := -1.0
var _recoil_timer := 0.0

func _ready() -> void:
    super._ready()
    collision_mask = 0
    set_meta("seal_training_target", true)
    _sync_art_sprite_visibility(RELIC_ART.has_sheet("A-072"))

func _sync_art_sprite_visibility(using_art: bool) -> void:
    if sprite != null and is_instance_valid(sprite):
        var want_visible := not using_art
        if sprite.visible != want_visible:
            sprite.visible = want_visible

func current_art_frame() -> int:
    if training_reset > 0.0 or hp <= 0:
        return 3
    if snare_timer > 0.0 or salt_mark_timer > 0.0:
        return 2
    if _recoil_timer > 0.0 or (String(name) == "seal_training_ward" and guard_practice_clock > WARD_CHARGE_SECONDS):
        return 1
    return 0

func _is_onscreen_for_draw() -> bool:
    if not is_inside_tree() or not is_visible_in_tree():
        return false
    var canvas := get_global_transform_with_canvas()
    if not canvas.is_finite():
        return false
    return get_viewport_rect().grow(DRAW_CULL_MARGIN).intersects(canvas * DRAW_LOCAL_BOUNDS)

func _sync_target_redraw(is_ward: bool) -> void:
    var onscreen := _is_onscreen_for_draw()
    var has_dynamic := is_ward or snare_timer > 0.0 or salt_mark_timer > 0.0 or training_reset > 0.0 or _recoil_timer > 0.0
    if onscreen:
        if has_dynamic or _was_culled_or_dirty or _had_status_visual:
            queue_redraw()
            _was_culled_or_dirty = false
            _had_status_visual = has_dynamic
    elif not _was_culled_or_dirty:
        _was_culled_or_dirty = true
        queue_redraw()

static func _ellipse_polyline(center: Vector2, rx: float, ry: float, segments: int) -> PackedVector2Array:
    var pts := PackedVector2Array()
    pts.resize(segments + 1)
    for i in segments + 1:
        var angle := TAU * float(i) / float(segments)
        pts[i] = center + Vector2(cos(angle) * rx, sin(angle) * ry)
    return pts

static func _diamond_poly(center: Vector2, rx: float, ry: float) -> PackedVector2Array:
    return PackedVector2Array([
        center + Vector2(0.0, -ry),
        center + Vector2(rx, 0.0),
        center + Vector2(0.0, ry),
        center + Vector2(-rx, 0.0),
    ])

func _physics_process(delta: float) -> void:
    _refresh_practice_caption()
    var practice_player: Node2D = get_tree().get_first_node_in_group("player")
    if practice_player != null and bool(practice_player.get("ui_input_locked")):
        return
    salt_mark_timer = maxf(0.0, salt_mark_timer - delta)
    snare_timer = maxf(0.0, snare_timer - delta)
    trip_timer = maxf(0.0, trip_timer - delta)
    training_reset = maxf(0.0, training_reset - delta)
    _recoil_timer = maxf(0.0, _recoil_timer - delta)
    if training_reset <= 0.0 and hp <= 0:
        hp = max_hp
        clear_salt_mark()
    modulate = Color("d6a75e") if snare_timer > 0.0 else (Color("e9e1bd") if salt_mark_timer > 0.0 else Color.WHITE)
    var is_ward := String(name) == "seal_training_ward"
    if is_ward:
        if practice_player != null:
            _ward_strike_dir = -1.0 if practice_player.global_position.x <= global_position.x else 1.0
        guard_practice_clock += delta
        if guard_practice_clock >= 2.0:
            guard_practice_clock = 0.0
            if practice_player != null and practice_player.global_position.distance_to(global_position) < 115.0 and practice_player.has_method("practice_guard_contact"):
                if practice_player.practice_guard_contact(global_position):
                    _report_guard_practice(practice_player)
    _sync_target_redraw(is_ward)

func _draw() -> void:
    if not _is_onscreen_for_draw():
        last_draw_culled = true
        last_draw_primitives = 0
        return
    last_draw_culled = false
    var p := 0

    # Layer 1: Ground contact shadow, concentric strike-target base ring, and hand-drawn
    # seal training plinth (A-072: 0=rest, 1=recoil, 2=snared, 3=reweave) with procedural fallback.
    draw_colored_polygon(PackedVector2Array([
        Vector2(-42.0, 23.0), Vector2(42.0, 23.0), Vector2(36.0, 28.0), Vector2(-36.0, 28.0),
    ]), PAL_PLINTH_SHADOW)
    draw_polyline(_ellipse_polyline(Vector2(0.0, 22.0), 39.0, 7.5, 16), PAL_BRONZE_RING, 1.5)
    draw_polyline(_ellipse_polyline(Vector2(0.0, 22.0), 26.0, 4.8, 14), PAL_RING_CRIMSON, 1.5)
    if RELIC_ART.draw_anchored(self, "A-072", current_art_frame(), Vector2(0.0, 25.0), Vector2(0.62, 0.62), Color.WHITE, true):
        _sync_art_sprite_visibility(true)
        p += 4
    else:
        _sync_art_sprite_visibility(false)
        draw_colored_polygon(PackedVector2Array([
            Vector2(-30.0, 16.0), Vector2(30.0, 16.0), Vector2(34.0, 24.0), Vector2(-34.0, 24.0),
        ]), PAL_PLINTH_WOOD)
        draw_line(Vector2(-29.0, 16.5), Vector2(29.0, 16.5), PAL_PLINTH_HILITE, 1.5)
        draw_rect(Rect2(Vector2(-32.0, 16.0), Vector2(8.0, 8.0)), PAL_IRON_BAND, true)
        draw_rect(Rect2(Vector2(24.0, 16.0), Vector2(8.0, 8.0)), PAL_IRON_BAND, true)
        draw_circle(Vector2(-28.0, 20.0), 1.8, PAL_BRONZE_RIVET)
        draw_circle(Vector2(28.0, 20.0), 1.8, PAL_BRONZE_RIVET)
        draw_line(Vector2(-41.0, 22.0), Vector2(-35.0, 22.0), PAL_BRONZE_RIVET, 1.5)
        draw_line(Vector2(35.0, 22.0), Vector2(41.0, 22.0), PAL_BRONZE_RIVET, 1.5)
        p += 11

    # Layer 2: Status-reactive dummy collar glow (snare silk bind, salt facets, re-knitting arc).
    if snare_timer > 0.0:
        draw_polyline(_ellipse_polyline(Vector2(0.0, -2.0), 25.0, 8.5, 14), PAL_SNARE_SILK, 2.2)
        draw_line(Vector2(-22.0, -7.0), Vector2(22.0, 3.0), PAL_SNARE_GLINT, 1.6)
        draw_line(Vector2(-22.0, 3.0), Vector2(22.0, -7.0), PAL_SNARE_SILK, 1.6)
        draw_circle(Vector2(-23.0, -2.0), 2.5, PAL_SNARE_GLINT)
        draw_circle(Vector2(23.0, -2.0), 2.5, PAL_SNARE_GLINT)
        p += 5

    if salt_mark_timer > 0.0:
        draw_polyline(_ellipse_polyline(Vector2(0.0, -10.0), 24.0, 6.5, 14), PAL_SALT_RING, 1.4)
        draw_colored_polygon(_diamond_poly(Vector2(-22.0, -11.0), 4.5, 6.5), PAL_SALT_FACET)
        draw_colored_polygon(_diamond_poly(Vector2(0.0, -19.0), 4.8, 7.0), PAL_SALT_CORE)
        draw_colored_polygon(_diamond_poly(Vector2(22.0, -11.0), 4.5, 6.5), PAL_SALT_FACET)
        p += 4

    if training_reset > 0.0:
        var recover := clampf(1.0 - training_reset / RECOVERY_SECONDS, 0.0, 1.0)
        var sweep := maxf(0.18, TAU * recover)
        var start_angle := -PI * 0.5
        var end_angle := start_angle + sweep
        draw_arc(Vector2(0.0, 0.0), 30.0, 0.0, TAU, 18, PAL_REKNIT_TRACK, 2.5)
        draw_arc(Vector2(0.0, 0.0), 30.0, start_angle, end_angle, 18, PAL_REKNIT_SILK, 2.8)
        var tip := Vector2(cos(end_angle), sin(end_angle)) * 30.0
        draw_colored_polygon(_diamond_poly(tip, 4.2, 4.2), PAL_REKNIT_SPARK)
        p += 3

    # Layer 3: seal_training_ward bronze pendulum charge gauge (0.0 -> 1.5s) & ward-strike lance herald (> 1.5s).
    if String(name) == "seal_training_ward":
        var pivot := Vector2(0.0, -54.0)
        var gauge_r := 20.0
        var arc_start := PI * 0.18
        var arc_end := PI * 0.82
        if guard_practice_clock <= WARD_CHARGE_SECONDS:
            var charge := clampf(guard_practice_clock / WARD_CHARGE_SECONDS, 0.0, 1.0)
            var current_angle := lerpf(arc_end, arc_start, charge)
            var charge_col := PAL_PENDULUM_GOLD if charge >= 0.72 else PAL_PENDULUM_BRONZE
            draw_arc(pivot, gauge_r, arc_start, arc_end, 14, PAL_IRON_DARK, 3.2)
            draw_arc(pivot, gauge_r, current_angle, arc_end, 12, charge_col, 2.6)
            var bob := pivot + Vector2(cos(current_angle), sin(current_angle)) * gauge_r
            draw_line(pivot, bob, PAL_BRONZE_RIVET, 1.8)
            draw_colored_polygon(_diamond_poly(bob, 4.2, 5.5), charge_col)
            draw_circle(pivot, 3.0, PAL_BRONZE_RIVET)
            p += 5
        else:
            var dir := _ward_strike_dir
            var y_lance := -31.0
            var tip_x := dir * 48.0
            var tail_x := -dir * 42.0
            draw_arc(pivot, gauge_r, arc_start, arc_end, 14, PAL_WARD_GOLD, 2.6)
            draw_line(Vector2(tail_x, y_lance), Vector2(tip_x, y_lance), PAL_WARD_GLOW, 8.0)
            draw_colored_polygon(PackedVector2Array([
                Vector2(tip_x, y_lance),
                Vector2(tip_x - dir * 16.0, y_lance - 6.0),
                Vector2(tail_x, y_lance - 2.0),
                Vector2(tail_x, y_lance + 2.0),
                Vector2(tip_x - dir * 16.0, y_lance + 6.0),
            ]), PAL_WARD_GOLD)
            draw_line(Vector2(tail_x + dir * 6.0, y_lance), Vector2(tip_x - dir * 3.0, y_lance), PAL_WARD_CORE, 2.0)
            draw_polyline(PackedVector2Array([
                Vector2(tip_x - dir * 22.0, y_lance - 13.0),
                Vector2(tip_x - dir * 7.0, y_lance),
                Vector2(tip_x - dir * 22.0, y_lance + 13.0),
            ]), PAL_WARD_GOLD, 2.5)
            draw_polyline(PackedVector2Array([
                Vector2(tip_x - dir * 31.0, y_lance - 9.0),
                Vector2(tip_x - dir * 20.0, y_lance),
                Vector2(tip_x - dir * 31.0, y_lance + 9.0),
            ]), PAL_WARD_CORE, 1.8)
            draw_colored_polygon(_diamond_poly(Vector2(tail_x, y_lance), 5.0, 4.0), PAL_REKNIT_SILK)
            p += 7

    last_draw_primitives = p

func take_hit(amount: int, _hit_direction: int) -> void:
    contact_ready=false
    if hp <= 0 or amount<=0:
        return
    hp = maxi(0, hp - maxi(0, amount))
    hit_count += 1
    training_reset = 1.5 if hp <= 0 else 0.0
    _recoil_timer = 0.0 if hp <= 0 else 0.28
    contact_ready=true;contact_frame=Engine.get_physics_frames()
    queue_redraw()

## Contacts are reported explicitly by actual skill hit paths, never by damage alone.
func report_skill_contact(owner_player: Node, skill_id: String, serial: int) -> void:
    if not contact_ready or contact_frame!=Engine.get_physics_frames():return
    contact_ready=false
    var level:=LEVEL_HOST.of(self)
    if level==null or level.get("player")!=owner_player:return
    level._on_skill_practice_hit(skill_id,self,serial,"skill")
    _refresh_practice_caption()

func _report_guard_practice(owner_player: Node) -> void:
    var level:=LEVEL_HOST.of(self)
    if level==null or level.get("player")!=owner_player:return
    level._on_skill_practice_hit("ward",self,int(owner_player.last_skill_cast_serial),"guard")
    _refresh_practice_caption()

func _refresh_practice_caption() -> void:
    var label:=get_node_or_null("PracticeCaption") as Label
    var level:=LEVEL_HOST.of(self)
    if label==null or level==null or not level.has_method("get_skill_practice_progress"):return
    var skill_id:=String(get_meta("practice_skill_id",""))
    var progress: Dictionary=level.get_skill_practice_progress(skill_id)
    var text:=String(label.get_meta("base_text",""))+"\n"
    if not progress.known:text+="未装备"
    elif progress.completed:text+="已练熟 · 找工匠选方向"
    elif progress.pending_save:text+="记录待写入 · 再施放一次"
    else:text+="%d / %d" % [int(progress.count),int(progress.required)]
    if label.text!=text:label.text=text
