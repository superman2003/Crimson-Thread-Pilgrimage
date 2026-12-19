extends Node2D
const DAMAGE_CONTACT := preload("res://scripts/damage_contact.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")

const SWEEP := preload("res://scripts/attack_sweep.gd")
const VISUAL_POLICY := preload("res://scripts/combat_visual_policy.gd")
const BOSS_SKILL_ART := preload("res://scripts/boss_skill_art.gd")
var boss_command_id := ""
const MINOR_SKILL_ART := preload("res://scripts/minor_enemy_skill_art.gd")
var minor_command_id := ""

const WARNING_ALPHA_MIN := 0.45
const WARNING_ALPHA_MAX := 0.75
const WARNING_WIDTH := 3.0
const OUTLINE_COLOR := Color(0.07,0.05,0.04,0.85)
const OUTLINE_WIDTH := 1.5
const ORB_CORE_SCALE := 0.73
const TRAIL_CAPACITY := 7
const WAKE_MIN_SAMPLE_DIST_SQ := 4.0
const WAKE_WAVE_MIN_SAMPLE_DIST_SQ := 16.0
const WAKE_IVORY_CORE := Color(1.0, 0.96, 0.84, 1.0)
const WAKE_GOLD_REFLECT := Color(0.98, 0.87, 0.54, 1.0)
const UNBLOCKABLE_CRIMSON := Color(0.78, 0.15, 0.19, 1.0)
const UNBLOCKABLE_DARK_CRIMSON := Color(0.38, 0.05, 0.08, 1.0)
const BEAM_CORE_IVORY := Color(1.0, 0.97, 0.88, 1.0)
const BEAM_WALL_SPARK_ANGLES := [-2.42, -2.02, -1.62, 1.62, 2.02, 2.42]

var effect_kind := "projectile"
var velocity := Vector2.ZERO
var gravity := 0.0
var radius := 10.0
var length := 260.0
var beam_max_length := -1.0
var duration := 2.5
var arm_delay := 0.0
var damage := 1
var snare := 0.0
var age := 0.0
var hit_player := false
var reflected := false
var returning := false
var turn_after := 0.65
var return_cruise_speed := 0.0
var steering := 0.0
var heading := Vector2.RIGHT
var tint := Color(0.84,0.33,0.25)
var skin := "thorn"
var owner_actor: Node2D
const BEAM_ART := preload("res://scripts/beam_art.gd")
const TERRAIN_ART := preload("res://scripts/terrain_attack_art.gd")
const GROUND_ART := preload("res://scripts/ground_hazard_art.gd")
const PROJECTILE_ART := preload("res://scripts/projectile_art.gd")

var travelled := 0.0
## Where a shot or beam leaves its owner's body. A muzzle that ends up inside
## a wall the owner stands against (rays ignore the shape they start in) is
## moved back onto the wall: a shot impacts there, a beam has no reach.
var launch_anchor := Vector2.INF
var muzzle_blocked := false
var impact_pool := false
var cancelled := false
var owner_required := false
# Empty for other attacks; sibling effects can share one wound per release.
var shared_wound_receipt: Array[bool] = []
# A two-pass fan can wire a separate receipt for the physically returning leg.
var return_leg_wound_receipt: Array[bool] = []
var _trail_points := PackedVector2Array()
var _trail_head := 0
var _trail_count := 0
var _wake_quad := PackedVector2Array()
var _rim_pts := PackedVector2Array()
var _beam_stepped := false
var last_wake_alpha := 0.0
var last_beam_corona_alpha := 0.0
var last_beam_wall_impact_drawn := false

func _init() -> void:
    _trail_points.resize(TRAIL_CAPACITY)
    _wake_quad.resize(4)
    _rim_pts.resize(25)

func _clear_trail() -> void:
    _trail_head = 0
    _trail_count = 0

func _record_trail_point(world_pos: Vector2, min_dist_sq: float) -> void:
    if not world_pos.is_finite():
        return
    if _trail_count > 0 and min_dist_sq > 0.0:
        var prev_idx := (_trail_head - 1 + TRAIL_CAPACITY) % TRAIL_CAPACITY
        if _trail_points[prev_idx].distance_squared_to(world_pos) < min_dist_sq:
            return
    _trail_points[_trail_head] = world_pos
    _trail_head = (_trail_head + 1) % TRAIL_CAPACITY
    if _trail_count < TRAIL_CAPACITY:
        _trail_count += 1

func _trail_point_at(order_idx: int) -> Vector2:
    var oldest := (_trail_head - _trail_count + TRAIL_CAPACITY) % TRAIL_CAPACITY
    return _trail_points[(oldest + order_idx) % TRAIL_CAPACITY]

func trail_point_count() -> int:
    return _trail_count

func is_beam_wall_clipped() -> bool:
    return effect_kind == "beam" and length > 0.0 and beam_max_length > 0.0 and length < beam_max_length - 2.0

func wake_peak_alpha() -> float:
    if age < arm_delay or effect_kind not in ["projectile", "wave"]:
        return 0.0
    var alpha := clampf((duration - age) / 0.18, 0.0, 1.0)
    if alpha <= 0.01:
        return 0.0
    var reduced := _is_reduced_flash()
    var blockable := bool(get_meta("blockable", true))
    var peak := 0.0
    if _trail_count >= 2:
        peak = maxf(peak, (0.36 if reduced else 0.78) * alpha)
        if effect_kind == "projectile":
            peak = maxf(peak, (0.28 if reduced else 0.80) * alpha)
    if effect_kind == "projectile" and not blockable and not reflected:
        peak = maxf(peak, (0.40 if reduced else 0.86) * alpha)
    return peak

func beam_corona_peak_alpha() -> float:
    if effect_kind != "beam" or age < arm_delay or length <= 0.0:
        return 0.0
    var alpha := clampf((duration - age) / 0.18, 0.0, 1.0)
    if alpha <= 0.01:
        return 0.0
    var reduced := _is_reduced_flash()
    var has_art := not BEAM_ART.family_for(skin, owner_actor).is_empty()
    var peak := 0.0
    if has_art:
        if _beam_stepped:
            peak = maxf(peak, (0.52 if reduced else 0.92) * alpha)
        elif is_beam_wall_clipped():
            peak = maxf(peak, (0.24 if reduced else 0.44) * alpha)
    else:
        peak = maxf(peak, (0.58 if reduced else 0.96) * alpha)
    if is_beam_wall_clipped():
        peak = maxf(peak, (0.36 if reduced else 0.90) * alpha)
    return peak

func _ready() -> void:
    owner_required = is_instance_valid(owner_actor)
    add_to_group("hostile_attack")
    VISUAL_POLICY.place_danger(self)
    if effect_kind == "beam" and beam_max_length < 0: beam_max_length = length
    if effect_kind in ["projectile", "beam"] and launch_anchor.is_finite():
        var blocked := _launch_blocked(launch_anchor, global_position)
        launch_anchor = Vector2.INF
        if not blocked.is_empty():
            global_position = blocked.position
            muzzle_blocked = true
            if effect_kind == "beam": length = 0.0

func _physics_process(delta: float) -> void:
    if cancelled or is_queued_for_deletion() or (owner_required and not is_instance_valid(owner_actor)):
        cancel()
        return
    if is_instance_valid(owner_actor) and (not owner_actor.is_inside_tree() or owner_actor.is_queued_for_deletion() or (owner_actor.get("dying") == true) or (owner_actor.has_method("world_residency_active") and not owner_actor.world_residency_active())):
        cancel()
        return
    var target := get_tree().get_first_node_in_group("player") as CharacterBody2D
    if target != null and target.is_queued_for_deletion():
        target = null
    if target != null and (target.get("ui_input_locked") == true):
        return
    if not is_finite(delta) or delta <= 0.0: return
    if effect_kind == "beam":
        _advance_beam(delta, target)
        return
    if effect_kind == "wave":
        _advance_wave(delta, target)
        return
    age += delta
    if age >= duration:
        # Fade is cosmetic and starts only after the existing damaging lifetime.
        # A skipped entire warning/lifetime or owner cancellation emits no fade.
        if effect_kind == "pool" and duration > arm_delay and age - delta >= arm_delay:
            GROUND_ART.spawn_fade(get_parent(), global_position, GROUND_ART.family_for(skin, owner_actor), radius, tint)
        if effect_kind in ["wave","eruption"] and duration > arm_delay and age - delta >= arm_delay:
            TERRAIN_ART.spawn_fade(get_parent(), global_position, TERRAIN_ART.family_for(effect_kind,skin,owner_actor), radius, velocity.x if effect_kind == "wave" else heading.x, tint)
        cancel()
        return
    if age < arm_delay:
        queue_redraw()
        return
    if effect_kind == "projectile" and muzzle_blocked:
        _terrain_impact({"position": global_position})
        return
    var previous := global_position
    var terrain_hit: Dictionary={}
    if effect_kind == "projectile" or effect_kind == "wave":
        if returning and age > turn_after and is_instance_valid(owner_actor):
            # Only the Crown's authored two-pass fan opts into a fixed return
            # target speed. A target based on the decelerating velocity loses
            # nearly all speed while it reverses. Keep other projectiles and
            # already deflected keys on their existing paths.
            var to_caster := owner_actor.global_position - global_position
            var fixed_return := return_cruise_speed > 0.0 and not reflected
            if fixed_return and to_caster.length_squared() <= pow(maxf(radius, 10.0), 2.0):
                cancel()
                return
            var speed := return_cruise_speed if fixed_return else velocity.length()
            velocity = velocity.move_toward(to_caster.normalized()*speed,delta*900.0)
        if not reflected and steering>0 and age<0.8 and target!=null:
            var desired := (target.global_position-Vector2(0,42)-global_position).normalized()*velocity.length()
            velocity=velocity.move_toward(desired,steering*delta)
        velocity.y += gravity*delta
        if _trail_count == 0:
            _record_trail_point(previous, 0.0)
        position += velocity*delta
        travelled += global_position.distance_to(previous)
        _record_trail_point(global_position, WAKE_MIN_SAMPLE_DIST_SQ)
        if effect_kind == "wave":
            var level := LEVEL_HOST.of(self)
            var terrain: Node = level.get("chapter_terrain")
            if terrain != null:
                var floor_y: float = terrain.floor_height(global_position.x,global_position.y+18,150)
                if is_finite(floor_y):
                    global_position.y=floor_y-18
        else:
            if LEVEL_HOST.of(self).has_method("_ensure_collision_segment"):
                LEVEL_HOST.of(self)._ensure_collision_segment(previous, global_position)
            var query := PhysicsRayQueryParameters2D.create(previous,global_position,1)
            query.collide_with_areas=false
            query.exclude=player_bodies(get_tree())
            var wall := get_world_2d().direct_space_state.intersect_ray(query)
            if LEVEL_HOST.of(self).has_method("_rock_ray_hit"):
                var rock: Dictionary = LEVEL_HOST.of(self)._rock_ray_hit(previous, global_position)
                if not rock.is_empty() and (wall.is_empty() or previous.distance_squared_to(rock.position) < previous.distance_squared_to(wall.position)):
                    wall = rock
            if not wall.is_empty() and (bool(wall.get("authored_rock",false)) or bool(wall.get("authored_static",false)) or wall.get("collider") is StaticBody2D):terrain_hit=wall
    if effect_kind=="projectile":
        if _resolve_swept_projectile(target,previous,global_position,terrain_hit):return
        if not terrain_hit.is_empty():
            _terrain_impact(terrain_hit);return
        queue_redraw();return
    if reflected:
        for actor in get_tree().get_nodes_in_group("enemy"):
            if not is_instance_valid(actor) or not actor is Node2D or not actor.is_visible_in_tree() or actor.is_queued_for_deletion() or (actor.get("dying") == true): continue
            if actor.has_method("world_residency_active") and not actor.world_residency_active(): continue
            if actor.has_method("take_hit"):
                var hit_actor: bool = actor.get_hurtbox_rect().grow(maxf(radius, 8.0)).has_point(global_position) if actor.has_method("get_hurtbox_rect") else actor.global_position.distance_to(global_position) < 44.0
                if hit_actor:
                    _finish_impact(global_position)
                    actor.take_hit(1, 1 if velocity.x >= 0.0 else -1)
                    return
    elif target != null:
        var center := target.global_position-Vector2(0,42)
        if not reflected and not hit_player and _hits_player(center):
            var contacted := _apply_player_contact(target, global_position)
            if contacted and effect_kind=="projectile" and not cancelled and not is_queued_for_deletion():
                _finish_impact(global_position)
    queue_redraw()

func _apply_player_contact(target: Node2D, contact_pos: Vector2) -> bool:
    var wound_receipt := shared_wound_receipt
    # Homing starts before the key has actually reversed. Keep a decelerating
    # outbound key on the first receipt until it is travelling back.
    if not return_leg_wound_receipt.is_empty() and age >= turn_after and velocity.dot(heading) < 0.0:
        wound_receipt = return_leg_wound_receipt
    var shared := not wound_receipt.is_empty()
    if shared and wound_receipt[0]:
        return false
    var guard_before := float(target.get("guard_timer")) if target.get("guard_timer") != null else 0.0
    # The recovery window belongs to a successful guard, not a fresh wound.
    var guard_grace: bool = target.has_method("has_guard_contact_grace") and target.call("has_guard_contact_grace")
    # Consume before callbacks: damage can synchronously re-enter or cancel us.
    hit_player = true
    if shared:wound_receipt[0]=true
    var receipt := DAMAGE_CONTACT.receive(target, damage, contact_pos, bool(get_meta("blockable", true)))
    var accepted := receipt == DAMAGE_CONTACT.Receipt.WOUND
    if shared and not accepted:wound_receipt[0]=false
    if cancelled or is_queued_for_deletion() or not is_instance_valid(target) or target.is_queued_for_deletion():
        return accepted
    var guard_after := float(target.get("guard_timer")) if target.get("guard_timer") != null else 0.0
    var blocked := guard_before > 0.0 and guard_after <= 0.0
    if receipt == DAMAGE_CONTACT.Receipt.REJECTED and not blocked and not guard_grace:
        hit_player = false
        return false
    if accepted and snare > 0 and target.has_method("apply_snare"):
        target.apply_snare(snare)
    return true

func _hits_player(center: Vector2) -> bool:
    if effect_kind=="beam":
        var local := center-global_position
        var along := local.dot(heading)
        return along>=0 and along<=length and absf(local.cross(heading))<radius+19
    if effect_kind=="eruption":
        return Rect2(global_position-Vector2(radius,92),Vector2(radius*2,100)).has_point(center)
    return center.distance_to(global_position)<radius+23

func _draw() -> void:
    last_wake_alpha = 0.0
    last_beam_corona_alpha = 0.0
    last_beam_wall_impact_drawn = false
    if age < arm_delay and (BOSS_SKILL_ART.draw_hazard_warning(self) or MINOR_SKILL_ART.draw_hazard_warning(self)):
        # Authored warning pixels communicate the footprint; add only the fine
        # converging timing cue for delayed ground traps so arming stays readable.
        _draw_trap_countdown_cue()
        return
    if age >= arm_delay and MINOR_SKILL_ART.draw_hazard_execution(self):
        _draw_trap_arm_flash()
        return
    if effect_kind in ["wave","eruption"]:
        var family := TERRAIN_ART.family_for(effect_kind,skin,owner_actor)
        var frame := TERRAIN_ART.frame_for(effect_kind,age,arm_delay)
        var direction := velocity.x if effect_kind == "wave" else heading.x
        if age < arm_delay:
            if TERRAIN_ART.draw_frame(self,family,maxi(0,frame),radius,direction,Color(tint,.55)):
                _draw_trap_countdown_cue()
                return
        else:
            if effect_kind == "wave" and _trail_count >= 2:
                _draw_motion_wake(clampf((duration - age) / 0.18, 0.0, 1.0))
            if TERRAIN_ART.draw_frame(self,family,frame,radius,direction,Color(tint,1)):
                _draw_trap_arm_flash()
                return
    if effect_kind == "pool":
        var family := GROUND_ART.family_for(skin, owner_actor)
        var frame := GROUND_ART.frame_for(age, arm_delay)
        if age < arm_delay:
            if GROUND_ART.draw_frame(self, family, maxi(0,frame), radius, Color(tint, 0.55)):
                _draw_trap_countdown_cue()
                return
        elif GROUND_ART.draw_frame(self, family, frame, radius, Color(tint, 1.0)):
            _draw_trap_arm_flash()
            return
    if age<arm_delay:
        # Pulse never drops below a readable floor, so a glance mid-warning still sees the cue.
        var pulse := WARNING_ALPHA_MIN+(WARNING_ALPHA_MAX-WARNING_ALPHA_MIN)*(.5+.5*sin(age*18))
        var warning := Color(0.96,0.72,0.36,pulse)
        if effect_kind=="beam":
            var channel := _beam_channel_corners()
            draw_colored_polygon(channel,Color(warning,warning.a*.22))
            _draw_beam_channel_outline(channel,warning,WARNING_WIDTH)
            draw_line(Vector2.ZERO,heading*length,Color(1.0,0.91,0.71,pulse),WARNING_WIDTH,true)
        elif effect_kind=="eruption":
            draw_arc(Vector2.ZERO,radius,PI,TAU,24,warning,WARNING_WIDTH,true)
            draw_line(Vector2(-radius,0),Vector2(radius,0),warning,WARNING_WIDTH,true)
            _draw_trap_countdown_cue()
        else:
            draw_arc(Vector2.ZERO,radius,0,TAU,32,warning,WARNING_WIDTH,true)
            _draw_trap_countdown_cue()
        return
    var active_color := tint
    active_color.a=clampf((duration-age)/.18,0,1)
    if effect_kind == "beam":
        var beam_family := BEAM_ART.family_for(skin, owner_actor)
        if not beam_family.is_empty():
            if length > 0.0 and (_beam_stepped or is_beam_wall_clipped()):
                _draw_beam_outer_corona(active_color)
            if BEAM_ART.draw_frame(self, beam_family, length, radius, heading, age - arm_delay):
                if length > 0.0:
                    if _beam_stepped:
                        _draw_beam_hot_core(active_color.a)
                    if is_beam_wall_clipped():
                        _draw_beam_wall_impact(active_color)
                return
    if effect_kind == "projectile":
        var axis := velocity.normalized() if velocity.length() > 1.0 else heading
        var blockable := bool(get_meta("blockable", true))
        if _trail_count >= 2:
            _draw_motion_wake(active_color.a)
        if not blockable and not reflected:
            _draw_unblockable_rim(active_color.a)
        if PROJECTILE_ART.draw_frame(self, PROJECTILE_ART.family_for(skin, owner_actor), PROJECTILE_ART.flight_frame(age - arm_delay), radius, axis, active_color.a, reflected):
            if _trail_count >= 2:
                _draw_leading_glint(axis, active_color.a)
            return
    if effect_kind=="beam":
        if length > 0.0:
            _draw_procedural_beam_corona(active_color)
            if is_beam_wall_clipped():
                _draw_beam_wall_impact(active_color)
    elif effect_kind=="eruption":
        for i in range(5):
            var x := (i-2)*radius*.36
            var h := 56.0+25.0*sin(i*2.1+age*3)
            draw_colored_polygon(PackedVector2Array([Vector2(x-8,0),Vector2(x+5,0),Vector2(x+7,-h)]),active_color)
            draw_line(Vector2(x,-2),Vector2(x+7,-h),Color(0.93,0.86,0.65,active_color.a),1,true)
        _draw_trap_arm_flash()
    elif effect_kind=="pool":
        draw_circle(Vector2.ZERO,radius,Color(active_color,.18))
        draw_arc(Vector2.ZERO,radius,0,TAU,28,active_color,2,true)
        for i in range(5):
            var v := Vector2.from_angle(i*TAU/5+age)*radius*.6
            draw_circle(v,3.0,Color(0.9,0.78,0.5,active_color.a*.6))
        _draw_trap_arm_flash()
    elif effect_kind=="wave":
        var outline := _outline_color(active_color.a)
        draw_arc(Vector2.ZERO,radius,PI*.55,PI*1.8,18,outline,4+OUTLINE_WIDTH*2,true)
        draw_line(Vector2(-radius,8),Vector2(radius,8),outline,2+OUTLINE_WIDTH*2,true)
        draw_arc(Vector2.ZERO,radius,PI*.55,PI*1.8,18,active_color,4,true)
        draw_line(Vector2(-radius,8),Vector2(radius,8),Color(0.96,0.85,0.58,active_color.a),2,true)
    else:
        var axis := velocity.normalized() if velocity.length()>1 else Vector2.RIGHT
        var side := axis.orthogonal()
        var outline := _outline_color(active_color.a)
        if skin in ["spore","pollen","light"]:
            var core := radius*ORB_CORE_SCALE
            draw_circle(Vector2.ZERO,radius,Color(active_color,.22))
            draw_circle(Vector2.ZERO,core+OUTLINE_WIDTH,outline)
            draw_circle(Vector2.ZERO,core,active_color)
            draw_circle(-axis*core*.36,core*.29,Color(1,.91,.69,active_color.a))
        elif skin=="page":
            var points := PackedVector2Array([-axis*radius-side*radius*.7,axis*radius-side*radius*.55,axis*radius*.8+side*radius*.65,-axis*radius+side*radius*.7])
            _draw_polygon_outline(points,outline)
            draw_colored_polygon(points,Color(0.88,0.83,0.66,active_color.a))
            draw_line(-axis*radius*.5,axis*radius*.65,active_color,2,true)
        elif skin=="key":
            draw_line(-axis*radius,axis*radius,outline,4+OUTLINE_WIDTH*2,true)
            draw_arc(-axis*radius,radius*.5,0,TAU,12,outline,2+OUTLINE_WIDTH*2,true)
            draw_line(axis*radius*.65,axis*radius*.65+side*radius*.55,outline,3+OUTLINE_WIDTH*2,true)
            draw_line(-axis*radius,axis*radius,active_color,4,true)
            draw_arc(-axis*radius,radius*.5,0,TAU,12,active_color,2,true)
            draw_line(axis*radius*.65,axis*radius*.65+side*radius*.55,active_color,3,true)
        else:
            var points := PackedVector2Array([axis*radius*1.5,-axis*radius+side*radius*.45,-axis*radius-side*radius*.45])
            _draw_polygon_outline(points,outline)
            draw_colored_polygon(points,active_color)
            draw_line(-axis*radius,axis*radius*1.4,Color(.95,.87,.67,active_color.a),1,true)
        if _trail_count >= 2:
            _draw_leading_glint(axis, active_color.a)

func _draw_motion_wake(alpha: float) -> void:
    if _trail_count < 2 or alpha <= 0.01:
        return
    var reduced := _is_reduced_flash()
    var blockable := bool(get_meta("blockable", true))
    var outer_base := WAKE_GOLD_REFLECT if reflected else (UNBLOCKABLE_CRIMSON if not blockable else tint)
    var core_base := WAKE_GOLD_REFLECT if reflected else WAKE_IVORY_CORE
    var outer_cap := (0.28 if reduced else 0.56) * alpha
    var core_cap := (0.36 if reduced else 0.78) * alpha
    var base_half_w := maxf(3.0, radius * (0.66 if effect_kind == "wave" else 0.76))
    var core_half_w := maxf(1.2, radius * 0.24)
    var count := _trail_count
    var denom := float(count - 1)
    var last_idx := count - 2
    for i in range(count - 1):
        var p0 := _trail_point_at(i) - global_position
        var p1 := Vector2.ZERO if i == last_idx else (_trail_point_at(i + 1) - global_position)
        var seg := p1 - p0
        if seg.length_squared() < 0.25:
            continue
        var normal := seg.normalized().orthogonal()
        var t0 := float(i) / denom
        var t1 := float(i + 1) / denom
        var w0 := base_half_w * pow(t0, 1.15)
        var w1 := base_half_w * pow(t1, 1.15)
        var seg_a := outer_cap * (t1 * t1)
        last_wake_alpha = maxf(last_wake_alpha, seg_a)
        _wake_quad[0] = p0 + normal * w0
        _wake_quad[1] = p1 + normal * w1
        _wake_quad[2] = p1 - normal * w1
        _wake_quad[3] = p0 - normal * w0
        draw_colored_polygon(_wake_quad, Color(outer_base, seg_a))
        if not blockable and not reflected and i >= 1:
            var mid := (p0 + p1) * 0.5
            var barb_len := (w1 + 2.8) * (0.75 if reduced else 1.0)
            var barb_a := (0.30 if reduced else 0.68) * alpha * t1
            last_wake_alpha = maxf(last_wake_alpha, barb_a)
            var back_dir := -seg.normalized()
            draw_line(mid + normal * w1 * 0.5, mid + normal * barb_len + back_dir * 3.5, Color(UNBLOCKABLE_DARK_CRIMSON, barb_a), 1.6, true)
            draw_line(mid - normal * w1 * 0.5, mid - normal * barb_len + back_dir * 3.5, Color(UNBLOCKABLE_DARK_CRIMSON, barb_a), 1.6, true)
        var core_a := core_cap * pow(t1, 1.35)
        last_wake_alpha = maxf(last_wake_alpha, core_a)
        draw_line(p0, p1, Color(core_base, core_a), maxf(1.2, core_half_w * 2.0 * t1), true)

func _draw_unblockable_rim(alpha: float) -> void:
    if alpha <= 0.01:
        return
    var reduced := _is_reduced_flash()
    var inner_r := maxf(4.0, radius * 0.92)
    var outer_r := maxf(6.0, radius * 1.24)
    var spin := 0.0 if reduced else age * 4.2
    for i in range(24):
        var a := spin + TAU * float(i) / 24.0
        var r := outer_r if (i % 2 == 0) else inner_r
        _rim_pts[i] = Vector2(cos(a) * r, sin(a) * r)
    _rim_pts[24] = _rim_pts[0]
    var dark_a := (0.36 if reduced else 0.78) * alpha
    var rim_a := (0.40 if reduced else 0.86) * alpha
    last_wake_alpha = maxf(last_wake_alpha, rim_a)
    draw_polyline(_rim_pts, Color(UNBLOCKABLE_DARK_CRIMSON, dark_a), 2.8, true)
    draw_polyline(_rim_pts, Color(UNBLOCKABLE_CRIMSON, rim_a), 1.45, true)

func _draw_leading_glint(axis: Vector2, alpha: float) -> void:
    if alpha <= 0.01:
        return
    var reduced := _is_reduced_flash()
    var dir := axis.normalized() if axis.length_squared() > 0.0001 else Vector2.RIGHT
    var side := dir.orthogonal()
    var tip := dir * (radius * 0.98)
    var glint_a := (0.28 if reduced else 0.80) * alpha
    var glint_col := Color(WAKE_GOLD_REFLECT if reflected else WAKE_IVORY_CORE, glint_a)
    last_wake_alpha = maxf(last_wake_alpha, glint_a)
    var span := clampf(radius * 0.42, 3.2, 8.0)
    draw_line(tip - dir * span * 0.7, tip + dir * span * 1.15, glint_col, 1.5, true)
    draw_line(tip - side * span * 0.6, tip + side * span * 0.6, Color(glint_col, glint_a * 0.8), 1.2, true)

func _draw_beam_outer_corona(active_color: Color) -> void:
    var axis := heading.normalized() if heading.length_squared() > 0.0001 else Vector2.RIGHT
    var pad := minf(2.0, length * 0.15)
    var start_pt := axis * pad
    var end_pt := axis * maxf(pad, length - pad)
    var reduced := _is_reduced_flash()
    var shimmer := 1.0 if reduced else (0.90 + 0.10 * sin((age - arm_delay) * 26.0))
    var bloom_a := (0.14 if reduced else 0.25) * active_color.a * shimmer
    var sheath_a := (0.24 if reduced else 0.44) * active_color.a
    last_beam_corona_alpha = maxf(last_beam_corona_alpha, maxf(bloom_a, sheath_a))
    draw_line(start_pt, end_pt, Color(active_color, bloom_a), radius * 2.0 + 14.0, true)
    draw_line(start_pt, end_pt, Color(active_color, sheath_a), radius * 2.0 + 3.0, true)

func _draw_beam_hot_core(alpha: float) -> void:
    var axis := heading.normalized() if heading.length_squared() > 0.0001 else Vector2.RIGHT
    var pad := minf(3.0, length * 0.20)
    var start_pt := axis * pad
    var end_pt := axis * maxf(pad, length - pad)
    var reduced := _is_reduced_flash()
    var shimmer := 1.0 if reduced else (0.92 + 0.08 * sin((age - arm_delay) * 32.0))
    var core_a := (0.52 if reduced else 0.92) * alpha * shimmer
    last_beam_corona_alpha = maxf(last_beam_corona_alpha, core_a)
    draw_line(start_pt, end_pt, Color(BEAM_CORE_IVORY, core_a), maxf(1.8, radius * 0.22), true)

func _draw_procedural_beam_corona(active_color: Color) -> void:
    var axis := heading.normalized() if heading.length_squared() > 0.0001 else Vector2.RIGHT
    var end_pt := axis * length
    var reduced := _is_reduced_flash()
    var shimmer := 1.0 if reduced else (0.90 + 0.10 * sin((age - arm_delay) * 26.0))
    var bloom_a := (0.14 if reduced else 0.24) * active_color.a * shimmer
    var sheath_a := (0.58 if reduced else 0.88) * active_color.a
    var jacket_a := (0.45 if reduced else 0.78) * active_color.a
    var core_a := (0.58 if reduced else 0.96) * active_color.a * shimmer
    last_beam_corona_alpha = maxf(last_beam_corona_alpha, maxf(bloom_a, core_a))
    draw_line(Vector2.ZERO, end_pt, Color(active_color, bloom_a), radius * 2.0 + 14.0, true)
    draw_line(Vector2.ZERO, end_pt, Color(active_color, sheath_a), radius * 2.0, true)
    draw_line(Vector2.ZERO, end_pt, Color(active_color.lerp(BEAM_CORE_IVORY, 0.55), jacket_a), maxf(3.5, radius * 0.68), true)
    draw_line(Vector2.ZERO, end_pt, Color(BEAM_CORE_IVORY, core_a), maxf(1.8, radius * 0.24), true)
    _draw_beam_channel_outline(_beam_channel_corners(), Color(0.99, 0.91, 0.71, active_color.a * (0.55 if reduced else 0.9)), 1.5)

func _draw_beam_wall_impact(active_color: Color) -> void:
    last_beam_wall_impact_drawn = true
    var axis := heading.normalized() if heading.length_squared() > 0.0001 else Vector2.RIGHT
    var side := axis.orthogonal()
    var tip := axis * length
    var reduced := _is_reduced_flash()
    var elapsed_active := maxf(0.0, age - arm_delay)
    var pulse := 1.0 if reduced else (0.86 + 0.14 * sin(elapsed_active * 34.0))
    var impact_a := (0.36 if reduced else 0.90) * active_color.a
    last_beam_corona_alpha = maxf(last_beam_corona_alpha, impact_a)
    var flare_r := clampf(radius * 0.95, 8.0, 22.0) * pulse
    draw_circle(tip - axis * 2.0, flare_r, Color(active_color, impact_a * 0.34))
    draw_line(tip - side * flare_r * 1.45, tip + side * flare_r * 1.45, Color(active_color, impact_a * 0.85), 3.0, true)
    draw_line(tip - side * flare_r * 1.05, tip + side * flare_r * 1.05, Color(BEAM_CORE_IVORY, impact_a), 1.5, true)
    draw_line(tip, tip - axis * flare_r * 1.15, Color(BEAM_CORE_IVORY, impact_a * 0.92), 2.0, true)
    for i in range(BEAM_WALL_SPARK_ANGLES.size()):
        var phase := 0.35 if reduced else fposmod(elapsed_active * 4.4 + float(i) * 0.19, 1.0)
        var spark_dir := axis.rotated(float(BEAM_WALL_SPARK_ANGLES[i]))
        var dist := (4.0 + phase * (flare_r * 1.55))
        var tail_dist := maxf(1.5, dist - (5.5 + 3.0 * (1.0 - phase)))
        var spark_a := impact_a * (1.0 - phase * 0.72)
        var col := Color(BEAM_CORE_IVORY if (i % 2 == 0) else active_color, spark_a)
        draw_line(tip + spark_dir * tail_dist, tip + spark_dir * dist, col, 1.6 if (i % 2 == 0) else 1.25, true)

func _outline_color(alpha: float) -> Color:
    return Color(OUTLINE_COLOR,OUTLINE_COLOR.a*alpha)


func _is_reduced_flash() -> bool:
    if not is_inside_tree():
        return false
    var player := get_tree().get_first_node_in_group("player")
    return player != null and not bool(player.get_meta("accessibility", {}).get("flash_enabled", true))


func _draw_ground_ellipse(center: Vector2, rx: float, ry: float, color: Color, width: float) -> void:
    var pts := PackedVector2Array()
    var steps := 18
    pts.resize(steps + 1)
    for i in range(steps + 1):
        var a := TAU * float(i) / float(steps)
        pts[i] = center + Vector2(cos(a) * rx, sin(a) * ry)
    draw_polyline(pts, color, width, true)


func _draw_trap_countdown_cue() -> void:
    if effect_kind not in ["pool", "eruption"] or arm_delay <= 0.0 or age >= arm_delay:
        return
    var progress := clampf(age / maxf(0.001, arm_delay), 0.0, 1.0)
    var remaining := arm_delay - age
    var critical := remaining <= 0.18
    var reduced := _is_reduced_flash()
    var alpha := (0.52 if critical else 0.38) if reduced else (0.86 if critical else 0.54)
    var cue_color := Color(1.0, 0.64, 0.36, alpha) if (critical and not reduced) else Color(0.98, 0.84, 0.50, alpha)
    var line_w := 1.8 if (critical and not reduced) else 1.4
    if effect_kind == "pool":
        var min_r := maxf(24.0, radius * 0.86)
        var max_r := maxf(min_r + 6.0, radius * 1.14)
        var ring_r := lerpf(max_r, min_r, progress)
        draw_arc(Vector2.ZERO, ring_r, 0.0, TAU, 32, cue_color, line_w, true)
    else:
        var floor_center := Vector2(0.0, 6.5)
        var rx := lerpf(radius * 1.12, maxf(6.0, radius * 0.38), progress)
        _draw_ground_ellipse(floor_center, rx, 1.6, cue_color, line_w)
        draw_line(Vector2(-radius - 2.0, 6.5), Vector2(-radius + 2.0, 6.5), cue_color, line_w, true)
        draw_line(Vector2(radius - 2.0, 6.5), Vector2(radius + 2.0, 6.5), cue_color, line_w, true)


func _draw_trap_arm_flash() -> void:
    if effect_kind not in ["pool", "eruption"] or arm_delay <= 0.0 or age < arm_delay:
        return
    var since_arm := age - arm_delay
    if since_arm >= 0.14 or _is_reduced_flash():
        return
    var flash_t := clampf(since_arm / 0.14, 0.0, 1.0)
    var flash_color := Color(1.0, 0.90, 0.62, (1.0 - flash_t) * 0.82)
    var line_w := 2.0 * (1.0 - flash_t * 0.4)
    if effect_kind == "pool":
        var ring_r := lerpf(maxf(24.5, radius * 0.92), radius * 1.18, flash_t)
        draw_arc(Vector2.ZERO, ring_r, 0.0, TAU, 32, flash_color, line_w, true)
    else:
        var rx := lerpf(radius * 0.86, radius * 1.24, flash_t)
        _draw_ground_ellipse(Vector2(0.0, 6.5), rx, 1.6, flash_color, line_w)

# Dark rim drawn under a projectile body so it separates from both pale and dark backgrounds.
func _draw_polygon_outline(points: PackedVector2Array, color: Color) -> void:
    var closed := points.duplicate()
    closed.append(points[0])
    draw_polyline(closed,color,OUTLINE_WIDTH*2,true)

func _beam_channel_corners() -> PackedVector2Array:
    var axis := heading.normalized() if heading.length_squared() > 0.0001 else Vector2.RIGHT
    var side := axis.orthogonal() * maxf(radius, 0.0)
    var endpoint := axis * maxf(length, 0.0)
    return PackedVector2Array([-side, side, endpoint + side, endpoint - side])

func _draw_beam_channel_outline(corners: PackedVector2Array, color: Color, width: float) -> void:
    if corners.size() < 3:
        return
    var outline := corners.duplicate()
    outline.append(corners[0])
    draw_polyline(outline, color, width, true)

func cancel() -> void:
    if cancelled:
        return
    cancelled = true
    hide()
    set_physics_process(false)
    remove_from_group("hostile_attack")
    queue_free()

# Hits retire the damaging object immediately. The four impact cels are a
# separate budgeted decoration; cancellation/expiry/owner death emit no hit.
func _finish_impact(point: Vector2) -> void:
    if cancelled or is_queued_for_deletion():
        return
    if effect_kind == "projectile":
        var host := get_parent() as Node2D
        var axis := velocity.normalized() if velocity.length() > 1.0 else heading
        PROJECTILE_ART.spawn_impact(host, point, PROJECTILE_ART.family_for(skin, owner_actor), radius, axis, reflected)
    cancel()

# The hand-painted silhouette can be smaller than collision during rise/sway.
# Retain an explicit, stable cue until the original damaging object expires.
func _draw_terrain_boundary() -> void:
    var dark := Color(.07,.05,.04,.9)
    var pale := Color(.98,.76,.4,.9)
    if effect_kind == "wave":
        draw_arc(Vector2.ZERO,radius,0,TAU,28,dark,3,true)
        draw_arc(Vector2.ZERO,radius,0,TAU,28,pale,1,true)
    else:
        var corners := [Vector2(-radius,-92),Vector2(radius,-92),Vector2(radius,8),Vector2(-radius,8)]
        for i in range(4):
            var point: Vector2 = corners[i]
            var inward := Vector2(1 if i in [0,3] else -1,1 if i < 2 else -1)
            var marker := PackedVector2Array([point+Vector2(inward.x*6,0),point,point+Vector2(0,inward.y*7)])
            draw_polyline(marker,dark,3,true)
            draw_polyline(marker,pale,1,true)

func _terrain_impact(hit: Dictionary) -> void:
    if impact_pool:
        _clear_trail()
        global_position=hit.position-Vector2(0,5)
        effect_kind="pool";velocity=Vector2.ZERO;gravity=0.0;radius=32.0;age=0.0;arm_delay=.55;duration=1.4
        queue_redraw();return
    _finish_impact(hit.position)

## Solid terrain between the owner's body and the muzzle, if any.
func _launch_blocked(from: Vector2, to: Vector2) -> Dictionary:
    if from.distance_squared_to(to) < 0.01:
        return {}
    var level := LEVEL_HOST.of(self)
    if level.has_method("_ensure_collision_segment"): level._ensure_collision_segment(from, to)
    var query := PhysicsRayQueryParameters2D.create(from, to, 1)
    query.collide_with_areas = false
    var exclude := player_bodies(get_tree())
    if owner_actor is CollisionObject2D: exclude.append(owner_actor.get_rid())
    query.exclude = exclude
    var wall := get_world_2d().direct_space_state.intersect_ray(query)
    if level.has_method("_rock_ray_hit"):
        var rock: Dictionary = level._rock_ray_hit(from, to)
        if not rock.is_empty() and (wall.is_empty() or from.distance_squared_to(rock.position) < from.distance_squared_to(wall.position)): wall = rock
    if wall.is_empty() or from.distance_to(wall.position) > from.distance_to(to) + 0.01:
        return {}
    if bool(wall.get("authored_rock",false)) or bool(wall.get("authored_static",false)) or wall.get("collider") is StaticBody2D:
        return wall
    return {}

func _reflected_hit_time(start: Vector2, finish: Vector2, actor: Node2D) -> float:
    if actor.has_method("get_hurtbox_rect"):
        var hurtbox: Rect2 = actor.get_hurtbox_rect()
        return SWEEP.rect_time(start, finish, hurtbox.grow(maxf(radius, 8.0)))
    return SWEEP.circle_time(start, finish, actor.global_position, 44.0)


func _deflect_direction(target: Node2D) -> Vector2:
    var facing := int(target.get("facing")) if target.get("facing") != null else 1
    if facing == 0:
        facing = 1
    var raw_dir: Variant = target.get("current_attack_direction")
    if raw_dir is Vector2 and not raw_dir.is_zero_approx():
        return raw_dir.normalized()
    return Vector2(float(facing), 0.0)


func _in_deflect_sector(contact: Vector2, center: Vector2, attack_dir: Vector2) -> bool:
    if absf(attack_dir.y) > 0.5:
        return (contact.y - center.y) < 12.0 if attack_dir.y < 0.0 else (contact.y - center.y) > -12.0
    return (contact.x - center.x) * signf(attack_dir.x) > 0.0


func _resolve_swept_projectile(target: Node2D,start: Vector2,finish: Vector2,wall: Dictionary) -> bool:
    var limit:=SWEEP.fraction(start,finish,wall.position) if not wall.is_empty() else INF
    if reflected:
        var chosen: Node2D
        var time:=INF
        for actor in get_tree().get_nodes_in_group("enemy"):
            if not is_instance_valid(actor) or not actor is Node2D or not actor.is_visible_in_tree() or actor.is_queued_for_deletion() or actor.get("dying")==true or not actor.has_method("take_hit"):continue
            if actor.has_method("world_residency_active") and not actor.world_residency_active():continue
            var contact:=_reflected_hit_time(start,finish,actor)
            if contact<time:chosen=actor;time=contact
        if chosen==null or time>=limit:return false
        var direction:=1 if velocity.x>=0.0 else -1
        _finish_impact(start.lerp(finish,time))
        if is_instance_valid(chosen) and not chosen.is_queued_for_deletion():chosen.take_hit(1,direction)
        return true
    if not is_instance_valid(target) or hit_player:return false
    var center:=target.global_position-Vector2(0,42)
    if bool(get_meta("blockable",true)) and target.has_method("can_deflect_projectile") and target.can_deflect_projectile():
        var attack_dir := _deflect_direction(target)
        var parry_center := center + (Vector2(0.0, attack_dir.y * 28.0) if absf(attack_dir.y) > 0.5 else Vector2.ZERO)
        var time:=SWEEP.circle_time(start,finish,parry_center,72.0)
        if time<limit and time<=1:
            var contact:=start.lerp(finish,time)
            if _in_deflect_sector(contact, center, attack_dir):
                global_position=contact;reflected=true
                _clear_trail()
                _record_trail_point(contact, 0.0)
                var speed := maxf(250.0, velocity.length())
                if absf(attack_dir.y) > 0.5:
                    velocity = Vector2(velocity.x * 0.35, signf(attack_dir.y) * speed)
                else:
                    velocity = Vector2(signf(attack_dir.x) * speed, velocity.y * 0.35)
                gravity = 0.0
                duration = maxf(duration, age + 1.2)
                tint=Color(0.94,0.86,0.61)
                if target.has_method("_play_sfx"):
                    target._play_sfx("guard_perfect", -6.0, 1.18, "player_deflect", 0)
                var target_feel: Node = target.get("feel") if target.get("feel") is Node else null
                if target_feel != null and target_feel.has_method("hitstop"):
                    target_feel.hitstop(35.0)
                if target.has_method("_add_trauma"):
                    target._add_trauma(0.10)
                if target.has_method("_spawn_deflect_vfx"):
                    target._spawn_deflect_vfx(contact, attack_dir)
                queue_redraw();return true
    var time:=SWEEP.circle_time(start,finish,center,radius+23)
    if time>=limit or time>1:return false
    var hit_pos:=start.lerp(finish,time)
    if not _apply_player_contact(target, hit_pos):
        return false
    global_position=hit_pos
    if not cancelled and not is_queued_for_deletion():_finish_impact(global_position)
    return true


## Ground waves traverse their active time, including a final partial step.
## Substeps sample authored floors; each segment competes with solid terrain.
func _advance_wave(delta: float, target: Node2D) -> void:
    var observed_active := age >= arm_delay
    var next_age := age + delta
    var seconds := maxf(0.0, minf(next_age, duration) - maxf(age, arm_delay))
    age = minf(next_age, duration)
    if seconds > 0.0:
        var steps := clampi(ceili(velocity.length() * seconds / 32.0), 1, 128)
        var step := seconds / steps
        for index in range(steps):
            if cancelled or is_queued_for_deletion(): return
            var start := global_position
            if _trail_count == 0:
                _record_trail_point(start, 0.0)
            velocity.y += gravity * step
            var finish := start + velocity * step
            var terrain: Node = LEVEL_HOST.of(self).get("chapter_terrain")
            if is_instance_valid(terrain):
                var floor_y: float = terrain.floor_height(finish.x, finish.y + 18, 150)
                if is_finite(floor_y): finish.y = floor_y - 18
            var wall := _wave_wall(start, finish)
            var limit := SWEEP.fraction(start, finish, wall.position) if not wall.is_empty() else INF
            if is_instance_valid(target) and not target.is_queued_for_deletion() and not hit_player:
                var center := target.global_position - Vector2(0, 42)
                var time := SWEEP.circle_time(start, finish, center, radius + 23)
                if time < limit and time <= 1.0:
                    var contact := start.lerp(finish, time)
                    _apply_player_contact(target, contact)
                    if cancelled or is_queued_for_deletion(): return
            if not wall.is_empty():
                global_position = wall.position
                cancel()
                return
            global_position = finish
            travelled += start.distance_to(finish)
            _record_trail_point(finish, WAKE_WAVE_MIN_SAMPLE_DIST_SQ)
    if age >= duration:
        if duration > arm_delay and seconds > 0 and observed_active:
            TERRAIN_ART.spawn_fade(get_parent(), global_position, TERRAIN_ART.family_for(effect_kind, skin, owner_actor), radius, velocity.x, tint)
        cancel()
        return
    queue_redraw()

## The Player body shares terrain layer 1; it is the target, not a wall.
## Treating it as one clipped every beam just short of the Player's centre.
static func player_bodies(tree: SceneTree) -> Array[RID]:
    var bodies: Array[RID] = []
    for body in tree.get_nodes_in_group("player"):
        if body is CollisionObject2D: bodies.append(body.get_rid())
    return bodies

func _wave_wall(start: Vector2, finish: Vector2) -> Dictionary:
    var level := LEVEL_HOST.of(self)
    if level.has_method("_ensure_collision_segment"): level._ensure_collision_segment(start, finish)
    var ray := PhysicsRayQueryParameters2D.create(start, finish, 1)
    ray.collide_with_areas = false
    ray.exclude = player_bodies(get_tree())
    var wall := get_world_2d().direct_space_state.intersect_ray(ray)
    if level.has_method("_rock_ray_hit"):
        var rock: Dictionary = level._rock_ray_hit(start, finish)
        if not rock.is_empty() and (wall.is_empty() or start.distance_squared_to(rock.position) < start.distance_squared_to(wall.position)): wall = rock
    return wall


func _advance_beam(delta: float, target: Node2D) -> void:
    _beam_stepped = true
    var maximum := beam_max_length if beam_max_length >= 0 else length
    length = preload("res://scripts/beam_channel.gd").reach(self, maximum)
    if length < 0:
        length = 0
        cancel()
        return
    if muzzle_blocked:
        length = 0.0
    var next_age := age + delta
    var active_seconds := maxf(0.0, minf(next_age, duration) - maxf(age, arm_delay))
    age = minf(next_age, duration)
    if active_seconds > 0 and length > 0 and not hit_player and is_instance_valid(target) and not target.is_queued_for_deletion() and _hits_player(target.global_position - Vector2(0, 42)):
        _apply_player_contact(target, global_position)
    if cancelled or is_queued_for_deletion(): return
    if age >= duration:
        cancel()
        return
    queue_redraw()
