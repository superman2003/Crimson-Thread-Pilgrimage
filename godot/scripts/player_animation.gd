extends RefCounted
## Choosing and posing the player's animation: ground motion, run pose, sprite anchor and attack poses.
## Moved out of player_controller.gd unchanged in behaviour; it keeps one-line
## methods of the same names, so callers and validations are unaffected.

const ACROBATICS_RIG := preload("res://scripts/player_acrobatics_rig.gd")
const RUN_BODY_MAX_LEAN_DEG := 4.0

static func _sync_acrobatics_rig(player: Node) -> void:
    var rig := ACROBATICS_RIG.get_rig(player)
    if rig != null and rig.has_method("sync"):
        rig.sync(player)

static func update_ground_motion(player: Node, delta: float, platform_motion: Vector2 = Vector2.ZERO, input_axis: float = 0.0) -> void:
    player.ground_turn_time = maxf(0.0, player.ground_turn_time - delta)
    player.ground_motion_x = 0.0
    player.ground_motion_speed = 0.0
    if not player.is_on_floor() or delta <= 0.0:
        player.ground_turn_time = 0.0
        player.last_ground_direction = 0
        player.run_body_lean = 0.0
        return
    # get_position_delta excludes teleports/room handoffs before move_and_slide.
    # Subtract carrier travel so standing on a lift does not make the legs run.
    player.ground_motion_x = player.get_position_delta().x - platform_motion.x
    player.ground_motion_speed = absf(player.ground_motion_x) / delta
    if player.ground_motion_speed <= player.GROUND_MOTION_EPSILON:
        player.ground_motion_x = 0.0
        player.ground_motion_speed = 0.0
        player.run_body_lean = 0.0
        return
    var travel_direction: int = player.signi(player.ground_motion_x)
    var reversing_braking: bool = absf(input_axis) > 0.1 and int(player.signi(input_axis)) != travel_direction and float(player.ground_motion_speed) > float(player.speed) * 0.65
    if reversing_braking and player._can_start_action() and player.skid_dust_cooldown <= 0.0:
        player.skid_dust_cooldown = 0.18
        player.MOVEMENT_ART.skid_dust(player, travel_direction)
    if player.last_ground_direction != 0 and travel_direction != player.last_ground_direction and player.ground_motion_speed < player.speed * .6 and player._can_start_action() and player._has_pose(&"turn"):
        player.ground_turn_from = player.last_ground_direction
        player.ground_turn_time = player.GROUND_TURN_DURATION
        if player.skid_dust_cooldown <= 0.0:
            player.skid_dust_cooldown = 0.18
            player.MOVEMENT_ART.skid_dust(player, player.last_ground_direction)
    player.last_ground_direction = travel_direction
    var target_lean_deg := 0.0
    if player._can_start_action() and player.ground_turn_time <= 0.0:
        var speed_ratio := clampf(player.ground_motion_speed / maxf(player.speed, 1.0), 0.0, 1.0)
        if absf(input_axis) > 0.1:
            if player.signi(input_axis) == travel_direction:
                target_lean_deg = RUN_BODY_MAX_LEAN_DEG if speed_ratio < 0.92 else 2.4
            else:
                target_lean_deg = -RUN_BODY_MAX_LEAN_DEG
        elif player.ground_motion_speed > 20.0:
            target_lean_deg = -2.4 * speed_ratio
    var max_lean_rad := deg_to_rad(RUN_BODY_MAX_LEAN_DEG)
    player.run_body_lean = clampf(lerpf(player.run_body_lean, deg_to_rad(target_lean_deg), 1.0 - exp(-delta * 16.0)), -max_lean_rad, max_lean_rad)
    # The run pose is driven by this phase; its two foot contacts are poses 0
    # (left) and the half cycle (right). Count crossings for the footstep sound.
    var half_cycles = player.run_cycle_phase * 2.0 + absf(player.ground_motion_x) / player.RUN_CYCLE_DISTANCE * 2.0
    player.footstep_contacts += int(floor(half_cycles)) - int(floor(player.run_cycle_phase * 2.0))
    player.run_cycle_phase = fposmod(player.run_cycle_phase + absf(player.ground_motion_x) / player.RUN_CYCLE_DISTANCE, 1.0)


static func pose_ground_run(player: Node) -> void:
    player._play(&"run")
    player.sprite.pause()
    var count = player.sprite.sprite_frames.get_frame_count(&"run")
    var phase = player.run_cycle_phase * count
    player.sprite.set_frame_and_progress(clampi(int(phase), 0, count - 1), fposmod(phase, 1.0))
    # Gameplay facing still responds immediately to input/queued attacks.
    # Only the walking silhouette waits for actual motion to reverse, avoiding
    # backwards skating during the existing acceleration/deceleration curve.
    player.sprite.flip_h = player.ground_motion_x < 0.0
    player._sync_sprite_pose_anchor()


static func _current_land_squash(player: Node) -> Vector2:
    if player.land_squash_timer <= 0.0 or player.land_squash_duration <= 0.0:
        return Vector2.ONE
    var u := clampf(1.0 - player.land_squash_timer / player.land_squash_duration, 0.0, 1.0)
    if player.land_squash_rebound:
        if u < 0.65:
            return player.land_squash_peak.lerp(Vector2(0.97, 1.03), smoothstep(0.0, 0.65, u))
        return Vector2(0.97, 1.03).lerp(Vector2.ONE, smoothstep(0.65, 1.0, u))
    var ease_out := 1.0 - pow(1.0 - u, 2.0)
    return player.land_squash_peak.lerp(Vector2.ONE, ease_out)


static func _grounded_floor_normal(player: Node) -> Vector2:
    if not player.is_on_floor():
        return Vector2.UP
    var fallback: Vector2 = player.get_floor_normal()
    if not player.is_inside_tree() or not (player is CharacterBody2D):
        return fallback
    var body := player as CharacterBody2D
    var world := body.get_world_2d()
    if world == null or world.direct_space_state == null:
        return fallback
    var up := body.up_direction
    var depth := maxf(body.floor_snap_length, 8.0) + 4.0
    var query := PhysicsRayQueryParameters2D.create(
        body.global_position + up * 4.0,
        body.global_position - up * depth,
        body.collision_mask,
        [body.get_rid()]
    )
    query.collide_with_areas = false
    query.collide_with_bodies = true
    var hit := world.direct_space_state.intersect_ray(query)
    if hit.is_empty():
        return fallback
    var normal := Vector2(hit.get("normal", Vector2.ZERO))
    if normal.dot(up) >= cos(body.floor_max_angle):
        return normal
    return fallback


static func sync_sprite_pose_anchor(player: Node) -> void:
    player.sprite.offset = Vector2.ZERO
    # Differentiate the otherwise similar neutral air cels at small scale.
    # Use speed, not timers, so the body eases through level at the apex.
    # Attacks, wall holds and other authored poses keep their original angle.
    var pitch := 0.0
    if player.sprite.animation == &"jump_loop" or player.sprite.animation == &"fall":
        var vy: float = player.velocity.y
        pitch = signf(vy) * smoothstep(0.0, 190.0, absf(vy)) * deg_to_rad(9.0)
    player.sprite.rotation = pitch * (-1.0 if player.sprite.flip_h else 1.0)
    var pogo_active: bool = is_instance_valid(player.pogo_squash_tween) and player.pogo_squash_tween.is_running()
    var land_squash := _current_land_squash(player)
    if player.sprite_base_initialized and not pogo_active:
        if player.sprite.animation == &"land" and land_squash != Vector2.ONE:
            player.sprite.scale = Vector2(player.sprite_base_scale.x * land_squash.x, player.sprite_base_scale.y * land_squash.y)
            player.sprite.position = Vector2(player.sprite_base_position.x, player.sprite_base_position.y * land_squash.y)
        else:
            player.sprite.scale = player.sprite_base_scale
            player.sprite.position = player.sprite_base_position
    if player.sprite.animation == &"idle" and player.sprite.frame < player.idle_foot_centers.size():
        var correction: float = float(player.idle_foot_centers[0]) - float(player.idle_foot_centers[player.sprite.frame])
        player.sprite.offset.x = correction * (-1.0 if player.sprite.flip_h else 1.0)
    elif player.grounded_pose_foot_centers.has(String(player.sprite.animation)):
        var centers: Array = player.grounded_pose_foot_centers[String(player.sprite.animation)]
        if player.sprite.frame < centers.size():
            var correction: float = float(player.idle_foot_centers[0]) - float(centers[player.sprite.frame])
            player.sprite.offset.x = correction * (-1.0 if player.sprite.flip_h else 1.0)
    if is_instance_valid(player.layered_idle):
        player.layered_idle.sync_pose()
    if is_instance_valid(player.grounded_run):
        var floor_normal := _grounded_floor_normal(player)
        # At production doll scale the fixed leg lengths can follow authored
        # ramps up to rise/run .65 (Moss Court has .625). Preserve the old
        # reach limit at smaller art scales and bound steep corner normals.
        var limit := 0.65 if absf(player.sprite.scale.x) >= 0.64 else float(player.RUN_RIG_MAX_SLOPE)
        var slope := clampf(-floor_normal.x / minf(floor_normal.y, -0.01), -limit, limit)
        player.grounded_run.sync(player.run_cycle_phase, slope * (-1.0 if player.sprite.flip_h else 1.0))
        if is_instance_valid(player.grounded_run.body):
            var run_body: Sprite2D = player.grounded_run.body
            if player.grounded_run.active:
                var pivot: Vector2 = player.RUN_GAIT.HIP
                var base_pos := run_body.position
                run_body.offset = -pivot
                run_body.position = base_pos + pivot
                var is_swift := bool(player.get("swift_stepping")) or bool(player.get("hold_sprinting"))
                var raw_swift_deg: Variant = player.get("SWIFT_STEP_LEAN_DEG")
                var swift_deg: float = float(raw_swift_deg) if (raw_swift_deg is float or raw_swift_deg is int) else 7.5
                var raw_lean: Variant = player.get("run_body_lean")
                var base_lean: float = float(raw_lean) if (raw_lean is float or raw_lean is int) else 0.0
                run_body.rotation = deg_to_rad(swift_deg) if is_swift else base_lean
                run_body.scale = land_squash
            else:
                run_body.offset = Vector2.ZERO
                run_body.rotation = 0.0
                run_body.scale = Vector2.ONE
    _sync_acrobatics_rig(player)


static func update_animation(player: Node, _input_axis: float) -> void:
    player.sprite.flip_h = player.facing < 0
    if not player.is_on_floor() or not player._can_start_action():
        player.ground_turn_time = 0.0
    var raw_early_hurt: Variant = player.get("EARLY_HURT_RECOVERY_TIME")
    var early_hurt_time: float = float(raw_early_hurt) if (raw_early_hurt is float or raw_early_hurt is int) else 0.15
    var raw_mantle_timer: Variant = player.get("ledge_mantle_timer")
    var mantle_timer: float = float(raw_mantle_timer) if (raw_mantle_timer is float or raw_mantle_timer is int) else 0.0
    var hard_hurt: bool = player.hurt_timer > early_hurt_time or player.guard_contact_grace
    var hurt_idle_hold: bool = player.hurt_timer > 0.0 and player.attack_timer <= 0.0 and player.dash_timer <= 0.0 \
        and mantle_timer <= 0.0 and not (player.velocity.y < -100.0 and player.sprite.animation == &"jump_start") \
        and (absf(_input_axis) <= 0.1 or player.ground_motion_speed <= player.GROUND_MOTION_EPSILON)
    if hard_hurt or hurt_idle_hold:
        player._play(&"hurt")
    elif player.heal_timer > 0.0:
        player._pose_progress(&"heal", 1.0 - player.heal_timer / maxf(player.heal_duration, 0.01))
    elif player.guard_timer > 0.0:
        player._pose_progress(&"guard", 1.0 - player.guard_timer / maxf(player.guard_initial_duration, 0.01))
    elif player.attack_timer > 0.0:
        player._update_attack_pose()
    elif player.grapple_timer > 0.0:
        # Hold the pull pose; do not replay release every 0.4 seconds.
        var elapsed = player.grapple_timeout - player.grapple_timer
        player._pose_progress(&"hook_throw", 0.25 if elapsed < 0.05 else 0.5)
    elif player.dash_timer > 0.0:
        player._pose_progress(&"dash", 1.0 - player.dash_timer / maxf(player.dash_time, 0.01))
    elif player.wall_sliding and not player.is_on_floor():
        player._play(&"wall_slide")
    elif player.phase_active:
        player._play(&"phase")
    elif player.grapple_recovery_timer > 0.0:
        player._pose_progress(&"hook_throw", 0.75)
    elif mantle_timer > 0.0:
        var raw_mantle_dur: Variant = player.get("LEDGE_MANTLE_DURATION")
        var mantle_dur: float = float(raw_mantle_dur) if (raw_mantle_dur is float or raw_mantle_dur is int) else 0.095
        player._pose_progress(&"jump_start", 1.0 - mantle_timer / maxf(mantle_dur, 0.01))
    elif not player.is_on_floor():
        if player.velocity.y < 0.0 and player.sprite.animation == &"jump_start" and player.sprite.is_playing():
            _sync_acrobatics_rig(player)
            return # Preserve takeoff instead of replacing it on the same tick.
        var air_pose: StringName = &"jump_loop" if player.velocity.y < 0.0 else &"fall"
        if player.sprite.animation != air_pose:
            player._play(air_pose, true)
        # The four authored air cels settle into their terminal pose. Replaying
        # the first tuck/extension on every loop creates a visible knee snap.
    elif player.ground_turn_time > 0.0:
        player._pose_progress(&"turn", 1.0 - player.ground_turn_time / player.GROUND_TURN_DURATION)
        player.sprite.flip_h = player.ground_turn_from < 0
    elif player.ground_motion_speed > player.GROUND_MOTION_EPSILON:
        pose_ground_run(player)
    elif player.land_timer > 0.0:
        player._pose_progress(&"land", 1.0 - player.land_timer / maxf(player.land_duration, 0.14))
    else:
        player._play(&"idle")
    player._sync_sprite_pose_anchor()


static func play(player: Node, name: StringName, restart: bool = false) -> void:
    if player.sprite.sprite_frames == null or not player.sprite.sprite_frames.has_animation(name):
        return
    if restart:
        player.sprite.stop()
    if player.sprite.animation != name or not player.sprite.is_playing() or restart:
        player.sprite.play(name)
    player._sync_sprite_pose_anchor()


static func has_pose(player: Node, name: StringName) -> bool:
    return player.sprite != null and player.sprite.sprite_frames != null and player.sprite.sprite_frames.has_animation(name)


static func pose_progress(player: Node, name: StringName, progress: float) -> void:
    if not player.sprite.sprite_frames.has_animation(name):
        return
    player._play(name)
    player.sprite.pause()
    var count = player.sprite.sprite_frames.get_frame_count(name)
    player.sprite.set_frame_and_progress(clampi(int(progress * count), 0, count - 1), 0.0)


static func update_attack_pose(player: Node) -> void:
    var animation = player.current_attack
    var kind := String(player.active_skill.get("kind", ""))
    if kind == "tool": animation = &"item_use"
    elif kind == "resonance": animation = &"resonance"
    elif not player.active_skill.is_empty():
        if kind == "ranged": animation = &"skill_projectile"
        elif kind == "defense": animation = &"skill_defense"
        elif String(player.active_skill.get("id", "")) == "shockwave": animation = &"skill_wave"
        elif kind == "control": animation = &"skill_control"
        else: animation = &"skill_melee"
    elif player.current_attack != &"hook_throw":
        if player.current_attack_direction.y > 0.5:
            animation = &"ground_down_attack" if player.attack_started_grounded and player._has_pose(&"ground_down_attack") else &"down_attack"
        elif player.current_attack_direction.y < -0.5 and player._has_pose(&"up_attack"):
            animation = &"up_attack" if player.attack_started_grounded or not player._has_pose(&"air_up_attack") else &"air_up_attack"
        elif not player.is_on_floor() or not player.attack_started_grounded: animation = &"air_attack"
        elif player.run_attack_pose and player.current_attack == &"attack_1": animation = &"run_attack"
    var elapsed = player.attack_duration - player.attack_timer
    var progress := 0.0
    if kind == "tool":
        progress = elapsed / maxf(player.attack_duration, 0.01)
    elif player._has_pose(animation) and player.sprite.sprite_frames.get_frame_count(animation) >= 6:
        # Six authored cels: two each for wind-up, slash and recovery, so no
        # single pose is held through the whole damage window.
        var recovery_start = player.attack_windup + player.attack_active_time
        if elapsed < player.attack_windup:
            progress = elapsed / maxf(player.attack_windup, 0.01) / 3.0
        elif elapsed <= recovery_start:
            progress = (1.0 + (elapsed - player.attack_windup) / maxf(player.attack_active_time, 0.01)) / 3.0
        else:
            progress = (2.0 + (elapsed - recovery_start) / maxf(player.attack_duration - recovery_start, 0.01)) / 3.0
    elif elapsed < player.attack_windup:
        progress = 0.5 * elapsed / maxf(player.attack_windup, 0.01)
    elif elapsed <= player.attack_windup + player.attack_active_time:
        progress = 0.25 if player.current_attack == &"hook_throw" else 0.5
    else:
        progress = 0.75
    player._pose_progress(animation, progress)
