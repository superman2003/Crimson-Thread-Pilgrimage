extends RefCounted
## Wall grip and grappling, phasing through gates, traversal resets, and the follow camera with its room locks.
## Moved out of player_controller.gd unchanged in behaviour; it keeps one-line
## methods of the same names, so callers and validations are unaffected.
const CONTACT_ART := preload("res://scripts/player_contact_art.gd")
const DASH_ART := preload("res://scripts/player_dash_art.gd")
const GUARD_ART := preload("res://scripts/player_guard_art.gd")
const HEAL_ART := preload("res://scripts/player_heal_art.gd")
const HURT_ART := preload("res://scripts/player_hurt_art.gd")
const MOVEMENT_ART := preload("res://scripts/player_movement_art.gd")
const VISUAL_POLICY := preload("res://scripts/combat_visual_policy.gd")
const ABILITY_ART := preload("res://scripts/player_ability_art.gd")
const HOOK_ART := preload("res://scripts/player_hook_art.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const HEAD_CORNER_MAX := 8.0
const HEAD_CORNER_STEP := 2.0
const HEAD_CORNER_PROBE_Y := 6.0
const DASH_LEDGE_MAX := 4.0
const DASH_LEDGE_STEP := 2.0
const DASH_LEDGE_PROBE_X := 12.0
const BOSS_DUAL_FOCUS_WEIGHT := 0.22
const BOSS_DUAL_FOCUS_MAX_X := 96.0
const BOSS_DUAL_FOCUS_MAX_Y := 36.0


static func _is_excluded_gate_or_fragile(player: Node, collider: Object) -> bool:
    if not (collider is Node) or not is_instance_valid(collider):
        return false
    var node := collider as Node
    if node.is_in_group("phase_gate") or node.is_in_group("fragile_terrain") or node.is_in_group("locked_gate"):
        return true
    if not String(node.get_meta("required_ability", "")).is_empty() or not String(node.get_meta("requires_action", "")).is_empty():
        return true
    var host := LEVEL_HOST.of(player)
    if is_instance_valid(host) and host.get("locked_gate_bodies") is Dictionary:
        if (host.locked_gate_bodies as Dictionary).values().has(node):
            return true
    return false


static func _is_unsafe_nudge_area(player: Node, area: Area2D) -> bool:
    if not is_instance_valid(area) or area == player.get("attack_hitbox") or player.is_ancestor_of(area):
        return false
    if area.is_in_group("pogo_surface") or area.is_in_group("hazard") or area.is_in_group("enemy") \
            or area.is_in_group("enemy_projectile") or area.is_in_group("trap") \
            or area.is_in_group("secret_room") or area.is_in_group("hidden_room") \
            or area.is_in_group("room_trigger") or area.is_in_group("world_portal"):
        return true
    if area.has_meta("damage") and float(area.get_meta("damage", 0.0)) > 0.0:
        return true
    var dmg_prop: Variant = area.get("damage")
    if (dmg_prop is int or dmg_prop is float) and float(dmg_prop) > 0.0:
        return true
    if area.get("boss_command_id") != null:
        return true
    if bool(area.get_meta("hidden", false)) or area.has_meta("hidden_route") or area.has_meta("secret_room"):
        return true
    var kind := String(area.get_meta("kind", ""))
    if kind in ["hazard", "spikes", "trap", "secret", "hidden_room", "world_portal", "chapter_exit", "ending_exit", "ending_gate", "boss_gate"]:
        return true
    return false


static func _nudge_destination_safe(player: CharacterBody2D, offset: Vector2) -> bool:
    var world := player.get_world_2d()
    if world == null or world.direct_space_state == null:
        return true
    var space := world.direct_space_state
    var body_shape := player.get_node_or_null("CollisionShape2D") as CollisionShape2D
    if body_shape != null and body_shape.shape != null:
        var shape_query := PhysicsShapeQueryParameters2D.new()
        shape_query.shape = body_shape.shape
        shape_query.transform = body_shape.global_transform.translated(offset)
        shape_query.collision_mask = 0x7FFFFFFF
        shape_query.collide_with_areas = true
        shape_query.collide_with_bodies = false
        for hit in space.intersect_shape(shape_query, 16):
            if hit.collider is Area2D and _is_unsafe_nudge_area(player, hit.collider as Area2D):
                return false
    var point_query := PhysicsPointQueryParameters2D.new()
    point_query.collision_mask = 0x7FFFFFFF
    point_query.collide_with_areas = true
    point_query.collide_with_bodies = false
    for sample in [Vector2(0.0, -4.0), Vector2(0.0, -42.0), Vector2(0.0, -80.0)]:
        point_query.position = player.global_position + offset + sample
        for hit in space.intersect_point(point_query, 16):
            if hit.collider is Area2D and _is_unsafe_nudge_area(player, hit.collider as Area2D):
                return false
    var host := LEVEL_HOST.of(player)
    if is_instance_valid(host) and host.has_method("_room_for_position") and host.has_method("_is_hidden_room"):
        var cur_room: Dictionary = host._room_for_position(player.global_position)
        var dst_room: Dictionary = host._room_for_position(player.global_position + offset)
        var cur_id := String(cur_room.get("id", ""))
        var dst_id := String(dst_room.get("id", ""))
        if not dst_id.is_empty() and dst_id != cur_id and bool(host._is_hidden_room(dst_id)):
            return false
    return true


static func apply_corner_correction(player: CharacterBody2D, delta: float) -> void:
    if not is_finite(delta) or delta <= 0.0 or not player.is_inside_tree():
        return
    var raw_mantle_t: Variant = player.get("ledge_mantle_timer")
    var in_mantle: bool = (raw_mantle_t is float or raw_mantle_t is int) and float(raw_mantle_t) > 0.0
    if player.death_timer > 0.0 or player.hurt_timer > 0.0 or in_mantle:
        return
    if player.velocity.y < 0.0 and not player.is_on_floor() and player.dash_timer <= 0.0 and player.grapple_timer <= 0.0:
        var rise_y := minf(player.velocity.y * delta, -HEAD_CORNER_PROBE_Y)
        var rise_motion := Vector2(0.0, rise_y)
        var head_hit := KinematicCollision2D.new()
        var blocked := player.test_move(player.global_transform, rise_motion, head_hit)
        if not blocked and not is_zero_approx(player.velocity.x):
            var rise_x := clampf(player.velocity.x * delta, -HEAD_CORNER_MAX, HEAD_CORNER_MAX)
            rise_motion = Vector2(rise_x, rise_y)
            blocked = player.test_move(player.global_transform, rise_motion, head_hit)
        if blocked and head_hit.get_normal().y > 0.7 and not _is_excluded_gate_or_fragile(player, head_hit.get_collider()):
            var left_shift := 0.0
            var right_shift := 0.0
            var step := HEAD_CORNER_STEP
            while step <= HEAD_CORNER_MAX + 0.01:
                if left_shift <= 0.0:
                    var shift_l := Vector2(-step, 0.0)
                    if not player.test_move(player.global_transform, shift_l) and not player.test_move(player.global_transform.translated(shift_l), rise_motion):
                        left_shift = step
                if right_shift <= 0.0:
                    var shift_r := Vector2(step, 0.0)
                    if not player.test_move(player.global_transform, shift_r) and not player.test_move(player.global_transform.translated(shift_r), rise_motion):
                        right_shift = step
                step += HEAD_CORNER_STEP
            if (left_shift > 0.0) != (right_shift > 0.0):
                var nudge_dir := -1 if left_shift > 0.0 else 1
                var nudge_amount := left_shift if left_shift > 0.0 else right_shift
                var input_axis: float = player._move_axis()
                if absf(input_axis) <= 0.1 or signf(input_axis) == float(nudge_dir):
                    var shift := Vector2(float(nudge_dir) * nudge_amount, 0.0)
                    if _nudge_destination_safe(player, shift) and _nudge_destination_safe(player, shift + rise_motion):
                        player.global_position.x += shift.x
        return
    if player.dash_timer > 0.0 and player.velocity.y >= 0.0 and not is_zero_approx(player.velocity.x):
        var dir_x := signf(player.velocity.x)
        var horiz_probe := Vector2(dir_x * DASH_LEDGE_PROBE_X, 0.0)
        var side_hit := KinematicCollision2D.new()
        if not player.test_move(player.global_transform, horiz_probe, side_hit):
            return
        if absf(side_hit.get_normal().x) <= 0.7 or _is_excluded_gate_or_fragile(player, side_hit.get_collider()):
            return
        var wall_dist := absf(side_hit.get_travel().x)
        var step_onto := Vector2(dir_x * (wall_dist + 4.0), 0.0)
        var floor_dot := cos(player.floor_max_angle)
        var lift := DASH_LEDGE_STEP
        while lift <= DASH_LEDGE_MAX + 0.01:
            if player.test_move(player.global_transform, Vector2(0.0, -lift)):
                return
            var lifted := player.global_transform.translated(Vector2(0.0, -lift))
            if not player.test_move(lifted, step_onto):
                var floor_hit := KinematicCollision2D.new()
                if player.test_move(lifted.translated(step_onto), Vector2(0.0, lift + 4.0), floor_hit) \
                        and floor_hit.get_normal().dot(player.up_direction) >= floor_dot \
                        and not _is_excluded_gate_or_fragile(player, floor_hit.get_collider()):
                    if _nudge_destination_safe(player, Vector2(0.0, -lift)) and _nudge_destination_safe(player, Vector2(step_onto.x, -lift)):
                        player.global_position.y -= lift
                    return
            lift += DASH_LEDGE_STEP

const LEDGE_MANTLE_DURATION := 0.095
const LEDGE_MANTLE_MIN_LIFT := 4.0
const LEDGE_MANTLE_MAX_LIFT := 24.0
const LEDGE_MANTLE_FORWARD := 14.0
const LEDGE_MANTLE_COOLDOWN := 0.16
const VAULT_HOP_VELOCITY_Y := -640.0
const HARPOON_ENERGY_COST := 12
const HARPOON_RANGE := 380.0
const HARPOON_MIN_DISTANCE := 80.0
const HARPOON_MIN_DOT := 0.40
const HARPOON_SPEED := 1050.0
const HARPOON_STANDOFF := 36.0
const HARPOON_ARRIVAL_DISTANCE := 46.0
const HARPOON_PULL_CONTACT_GUARD := 0.30
const HARPOON_EXIT_CONTACT_GUARD := 0.18
const HARPOON_VAULT_VY := -560.0
const HARPOON_VAULT_VX := 115.0
const HARPOON_DASH_COOLDOWN_CAP := 0.08

static func can_grip_current_wall(player: Node) -> bool:
    for index in range(player.get_slide_collision_count()):
        var contact = player.get_slide_collision(index)
        if absf(contact.get_normal().x) < 0.5:
            continue
        var collider = contact.get_collider()
        if is_instance_valid(collider) and not bool(collider.get_meta("wall_grip_disabled", false)):
            return true
    return false


static func try_start_grapple(player: Node) -> bool:
    if not player.thread_grapple_unlocked or player.grapple_timer > 0.0:
        return false
    var origin = player.global_position + Vector2(0.0, -42.0)
    var aim := Vector2(float(player.facing), 0.0)
    if Input.is_action_pressed("aim_up"):
        aim = Vector2(float(player.facing) * 0.45, -1.0).normalized()
    elif Input.is_action_pressed("aim_down"):
        aim = Vector2(float(player.facing) * 0.45, 1.0).normalized()
    var best: Node2D = null
    var best_score := INF
    for candidate in player.get_tree().get_nodes_in_group("grapple_anchor"):
        if not preload("res://scripts/grapple_path.gd").available(candidate): continue
        var offset: Vector2 = candidate.global_position - origin
        var distance := offset.length()
        if distance < 36.0 or distance > player.grapple_range:
            continue
        var alignment := aim.dot(offset.normalized())
        if alignment < 0.35:
            continue
        if not preload("res://scripts/grapple_path.gd").clear(player, candidate): continue
        var score = distance + (1.0 - alignment) * player.grapple_range
        if preload("res://scripts/grapple_path.gd").preferred(score, candidate, best_score, best):
            best = candidate
            best_score = score
    if best == null and int(player.energy) >= HARPOON_ENERGY_COST:
        var best_enemy: Node2D = null
        var best_enemy_score := INF
        for candidate in player.get_tree().get_nodes_in_group("enemy"):
            if not preload("res://scripts/grapple_path.gd").enemy_available(candidate):
                continue
            var enemy_node := candidate as Node2D
            var offset: Vector2 = enemy_node.global_position - origin
            var distance := offset.length()
            if distance < HARPOON_MIN_DISTANCE or distance > HARPOON_RANGE:
                continue
            var alignment := aim.dot(offset.normalized())
            if alignment < HARPOON_MIN_DOT:
                continue
            if not preload("res://scripts/grapple_path.gd").enemy_clear(player, enemy_node):
                continue
            var score := distance + (1.0 - alignment) * HARPOON_RANGE
            if preload("res://scripts/grapple_path.gd").preferred(score, enemy_node, best_enemy_score, best_enemy):
                best_enemy = enemy_node
                best_enemy_score = score
        if best_enemy != null:
            best = best_enemy
            if &"grapple_is_combat_harpoon" in player:
                player.set(&"grapple_is_combat_harpoon", true)
            player.gain_energy(-HARPOON_ENERGY_COST)
            player.enemy_contact_guard_timer = maxf(player.enemy_contact_guard_timer, HARPOON_PULL_CONTACT_GUARD)
            var to_enemy_x: float = best.global_position.x - origin.x
            if absf(to_enemy_x) > 1.0:
                player.facing = player.signi(to_enemy_x)
                player.sprite.flip_h = player.facing < 0
                player._sync_attack_hitbox()
    elif best != null and &"grapple_is_combat_harpoon" in player:
        player.set(&"grapple_is_combat_harpoon", false)
    if best == null:
        return false
    player._clear_action_buffer()
    player.ability_action.emit("echo_hook", player.global_position, (best.global_position - origin).normalized())
    player.grapple_anchor = best
    player.grapple_timer = player.grapple_timeout
    player.grapple_pull_dir = (best.global_position - origin).normalized()
    player.grapple_recovery_timer = 0.0
    player.coyote_timer = 0.0
    player.wall_coyote_timer = 0.0
    player.wall_coyote_dir = 0
    player.jump_apex_eligible = false
    player.jump_buffer_timer = 0.0
    player.wall_sliding = false
    player.ledge_mantle_timer = 0.0
    player.mantle_air_armed = true
    player.min_air_feet_y = player.global_position.y
    player.swift_stepping = false
    player.swift_jump_active = false
    if &"hold_sprinting" in player:
        player.set(&"hold_sprinting", false)
    if &"hold_sprint_air_grace" in player:
        player.set(&"hold_sprint_air_grace", 0.0)
    if &"hold_sprint_release_grace" in player:
        player.set(&"hold_sprint_release_grace", 0.0)
    if &"sprint_skid_timer" in player:
        player.set(&"sprint_skid_timer", 0.0)
    if &"sprint_skid_dir" in player:
        player.set(&"sprint_skid_dir", 0)
    if &"skid_backflip_active" in player:
        player.set(&"skid_backflip_active", false)
    player.grapple_line = Line2D.new()
    player.grapple_line.name = "TraversalThread"
    player.grapple_line.width = 3.0
    player.grapple_line.default_color = player.THREAD_T1_CORE
    player.grapple_line.z_index = 59
    player.add_child(player.grapple_line)
    player._play(&"hook_throw")
    player._play_sfx("hook_latch", -6.0)
    player._play_sfx("hook_reel", -8.0)
    HOOK_ART.attached(player)
    return true


static func update_grapple(player: Node, delta: float) -> void:
    if not is_finite(delta) or delta <= 0.0: return
    if bool(player.get("grapple_is_combat_harpoon")):
        var target: Node2D = player.grapple_anchor
        player.enemy_contact_guard_timer = maxf(player.enemy_contact_guard_timer, HARPOON_PULL_CONTACT_GUARD)
        var target_valid: bool = preload("res://scripts/grapple_path.gd").enemy_available(target)
        var offset := Vector2.ZERO
        if is_instance_valid(target):
            offset = target.global_position - (player.global_position + Vector2(0.0, -42.0))
            if offset.length() > 4.0:
                player.grapple_pull_dir = offset.normalized()
        player.grapple_timer = maxf(0.0, player.grapple_timer - delta)
        var reached := target_valid and offset.length() <= HARPOON_ARRIVAL_DISTANCE
        if target_valid and not reached and player.grapple_timer > 0.0:
            if offset.length() > HARPOON_RANGE * 1.25 or not preload("res://scripts/grapple_path.gd").enemy_clear(player, target):
                player._stop_grapple()
                player.enemy_contact_guard_timer = maxf(player.enemy_contact_guard_timer, HARPOON_EXIT_CONTACT_GUARD)
                return
        if reached or player.grapple_timer <= 0.0 or not target_valid:
            var pull_dir: Vector2 = player.grapple_pull_dir
            if pull_dir.length_squared() < 0.01:
                pull_dir = offset.normalized() if offset.length() > 0.01 else Vector2(float(player.facing), 0.0)
            var dir: int = player.signi(pull_dir.x) if absf(pull_dir.x) > 0.05 else int(player.facing)
            player._stop_grapple(reached)
            if target_valid and target.has_method("take_hit") and preload("res://scripts/grapple_path.gd").enemy_clear(player, target):
                target.take_hit(1, dir)
                player._play_sfx("hook_latch", -5.0, 1.06)
            player.enemy_contact_guard_timer = maxf(player.enemy_contact_guard_timer, HARPOON_EXIT_CONTACT_GUARD)
            player.velocity = Vector2(float(dir) * HARPOON_VAULT_VX, HARPOON_VAULT_VY)
            player.jump_apex_eligible = true
            player.air_jump_available = true
            player.dash_cooldown = minf(player.dash_cooldown, HARPOON_DASH_COOLDOWN_CAP)
            player.mantle_air_armed = true
            player.min_air_feet_y = player.global_position.y
            player._play(&"jump_start", true)
            return
        player.velocity = offset.normalized() * minf(HARPOON_SPEED, maxf(0.0, offset.length() - HARPOON_STANDOFF) / delta)
        if is_instance_valid(player.grapple_line):
            player.grapple_line.points = PackedVector2Array([player.thread_origin_offset(), player.to_local(target.global_position)])
        return
    if not preload("res://scripts/grapple_path.gd").available(player.grapple_anchor):
        player._stop_grapple()
        return
    var anchor_pos: Vector2 = player.grapple_anchor.global_position
    var offset: Vector2 = anchor_pos - (player.global_position + Vector2(0.0, -42.0))
    if offset.length() > 4.0:
        player.grapple_pull_dir = offset.normalized()
    player.grapple_timer = maxf(0.0, player.grapple_timer - delta)
    var reached := offset.length() <= 36.0
    if reached or player.grapple_timer <= 0.0:
        var pull_dir: Vector2 = player.grapple_pull_dir
        if pull_dir.length_squared() < 0.01:
            pull_dir = offset.normalized() if offset.length() > 0.01 else Vector2(float(player.facing), 0.0)
        player._stop_grapple(true)
        if reached:
            var max_carry: float = player.speed * 1.2
            player.velocity.x = clampf(pull_dir.x * 340.0, -max_carry, max_carry)
            if anchor_pos.y <= player.global_position.y and pull_dir.y <= 0.2:
                player.velocity.y = minf(player.velocity.y, -260.0)
            else:
                player.velocity.y *= 0.35
            player.air_jump_available = true
            player.dash_cooldown = minf(player.dash_cooldown, 0.12)
            player.jump_apex_eligible = true
        else:
            player.velocity *= 0.35
        return
    # Sweep each physics tick instead of teleporting through solid terrain.
    if offset.length() > player.grapple_range * 1.15 or not preload("res://scripts/grapple_path.gd").clear(player, player.grapple_anchor):
        player._stop_grapple()
        return
    player.velocity = offset.normalized() * minf(player.grapple_speed, maxf(0.0, offset.length() - 30.0) / delta)
    if is_instance_valid(player.grapple_line):
        player.grapple_line.points = PackedVector2Array([player.thread_origin_offset(), player.to_local(player.grapple_anchor.global_position)])


static func thread_origin_offset(player: Node) -> Vector2:
    var anchors: Array = player.pose_thread_anchors.get(String(player.sprite.animation), [])
    if anchors.is_empty(): return Vector2(0,-42)
    var point: Array = anchors[clampi(player.sprite.frame,0,anchors.size()-1)]
    var local := Vector2(float(point[0]),float(point[1])) - Vector2(192,192)
    if player.sprite.flip_h: local.x = -local.x
    return player.to_local(player.sprite.to_global(local + player.sprite.offset))


static func stop_grapple(player: Node, recover: bool = false) -> void:
    HOOK_ART.stopped(player, recover)
    player.grapple_timer = 0.0
    player.grapple_recovery_timer = player.GRAPPLE_RECOVERY_TIME if recover else 0.0
    player.grapple_anchor = null
    player.grapple_pull_dir = Vector2.ZERO
    if &"grapple_is_combat_harpoon" in player:
        player.set(&"grapple_is_combat_harpoon", false)
    if is_instance_valid(player.grapple_line):
        player.grapple_line.queue_free()
    player.grapple_line = null


static func reset_traversal_state(player: Node) -> void:
    player.combat_effect_generation += 1
    if player.is_inside_tree():
        for effect in player.get_tree().get_nodes_in_group("player_combat_effect"):
            if is_instance_valid(effect) and effect.get("owner_player") == player and effect.has_method("cancel"): effect.cancel()
    CONTACT_ART.clear_player(player)
    ABILITY_ART.clear(player)
    HOOK_ART.clear(player)
    DASH_ART.clear(player)
    HURT_ART.clear(player)
    MOVEMENT_ART.clear(player)
    GUARD_ART.clear(player)
    VISUAL_POLICY.clear_secondary(player)
    if is_instance_valid(player.pogo_squash_tween):
        player.pogo_squash_tween.kill()
        player.pogo_squash_tween = null
    player.land_squash_timer = 0.0
    player.land_squash_duration = 0.0
    player.land_squash_peak = Vector2.ONE
    player.land_squash_rebound = false
    player.land_squash_tier = 0
    player.land_duration = 0.14
    player.run_body_lean = 0.0
    player.skid_dust_cooldown = 0.0
    if player.sprite != null and player.sprite_base_initialized:
        player.sprite.scale = player.sprite_base_scale
        player.sprite.position = player.sprite_base_position
    if is_instance_valid(player.grounded_run) and is_instance_valid(player.grounded_run.body):
        player.grounded_run.body.rotation = 0.0
        player.grounded_run.body.scale = Vector2.ONE
        player.grounded_run.body.offset = Vector2.ZERO
    player.respawn_reveal_timer = 0.0
    player._set_death_visibility(1.0)
    player.camera_focus.clear_look()
    player.camera_focus.reset_horizontal_look(player.global_position.x)
    player._clear_action_buffer()
    player._stop_grapple()
    player._interrupt_heal()
    HEAL_ART.clear(player)
    player._stop_phase()
    player.guard_timer = 0.0
    player.guard_cooldown = 0.0
    player.guard_grace_cancelable = false
    player.attack_bell_pressure_spent = 0
    player.bell_pressure_hit_confirmed = false
    player.active_skill.clear()
    player.traversal_downstrike_active = false
    player.wall_jump_lock = 0.0
    player.wall_coyote_timer = 0.0
    player.wall_coyote_dir = 0
    player.jump_apex_eligible = false
    player.air_jump_available = true
    player.coyote_timer = 0.0
    player.jump_buffer_timer = 0.0
    player.dash_timer = 0.0
    player.was_dashing = false
    player.dash_started_grounded = false
    player.dash_cooldown = 0.0
    player.attack_timer = 0.0
    player.attack_cancel_lock = 0.0
    player.land_timer = 0.0
    player.ground_motion_x = 0.0
    player.ground_motion_speed = 0.0
    player.run_cycle_phase = 0.0
    player.ground_turn_time = 0.0
    player.last_ground_direction = 0
    player.wall_sliding = false
    player.ledge_mantle_timer = 0.0
    player.ledge_mantle_cooldown = 0.0
    player.mantle_air_armed = false
    player.min_air_feet_y = INF
    player.swift_stepping = false
    player.swift_step_air_grace = 0.0
    player.swift_step_release_grace = 0.0
    player.swift_jump_active = false
    if &"hold_sprinting" in player:
        player.set(&"hold_sprinting", false)
    if &"hold_sprint_air_grace" in player:
        player.set(&"hold_sprint_air_grace", 0.0)
    if &"hold_sprint_release_grace" in player:
        player.set(&"hold_sprint_release_grace", 0.0)
    if &"sprint_skid_timer" in player:
        player.set(&"sprint_skid_timer", 0.0)
    if &"sprint_skid_dir" in player:
        player.set(&"sprint_skid_dir", 0)
    if &"skid_backflip_active" in player:
        player.set(&"skid_backflip_active", false)
    player.combo_step = 0
    player.combo_window_timer = 0.0
    player.attack_hit_confirmed = false
    if is_instance_valid(player.attack_shape):
        player.attack_shape.set_deferred("disabled", true)


static func _is_one_way_collider_shape(collider: Object, shape_index: int = -1) -> bool:
    var body := collider as CollisionObject2D
    if body == null:
        return false
    if shape_index >= 0:
        var owner_id := body.shape_find_owner(shape_index)
        if owner_id >= 0:
            if body.is_shape_owner_one_way_collision_enabled(owner_id):
                return true
            var owner_node := body.shape_owner_get_owner(owner_id)
            if owner_node is CollisionShape2D and (owner_node as CollisionShape2D).one_way_collision:
                return true
            if owner_node is CollisionPolygon2D and (owner_node as CollisionPolygon2D).one_way_collision:
                return true
    for child in body.get_children():
        if child is CollisionShape2D and not child.disabled and child.one_way_collision:
            return true
        if child is CollisionPolygon2D and not child.disabled and child.one_way_collision:
            return true
    return false


static func _is_mantle_collider_allowed(player: Node, collider: Object, shape_index: int = -1) -> bool:
    if collider == null or not is_instance_valid(collider) or not collider is PhysicsBody2D:
        return false
    if bool(collider.get_meta("ledge_mantle_disabled", false)) or bool(collider.get_meta("wall_grip_disabled", false)):
        return false
    if collider.is_in_group("phase_gate") or player.phase_exceptions.has(collider):
        return false
    if _is_excluded_gate_or_fragile(player, collider):
        return false
    var body_name := String(collider.name)
    if body_name.begins_with("BossGate") or body_name.begins_with("PostBoss"):
        return false
    if _is_one_way_collider_shape(collider, shape_index):
        return false
    return true


static func try_ledge_mantle(player: Node, input_axis: float) -> bool:
    if not player.is_inside_tree() or player.is_on_floor() or player.wall_sliding or not player.mantle_air_armed:
        return false
    if player.ledge_mantle_timer > 0.0 or player.ledge_mantle_cooldown > 0.0:
        return false
    if player.death_timer > 0.0 or player.hurt_timer > 0.0 or player.heal_timer > 0.0 or player.guard_timer > 0.0 or player.grapple_timer > 0.0 or player.phase_active or player.ui_input_locked:
        return false
    if not player.active_skill.is_empty() or (player.attack_timer > 0.0 and player.current_attack_direction.y > 0.5):
        return false
    if player.dash_timer > 0.0 and not (player.dash_timer <= 0.04 and player.is_on_wall()):
        return false
    if player.velocity.y < -220.0 or player.velocity.y > 220.0 or absf(input_axis) <= 0.1:
        return false
    var world: World2D = player.get_world_2d()
    if world == null or world.direct_space_state == null:
        return false
    var dir: int = player.signi(input_axis)
    var side_hit := KinematicCollision2D.new()
    if not player.test_move(player.global_transform, Vector2(float(dir) * 8.0, 0.0), side_hit):
        return false
    if side_hit.get_normal().x * float(dir) >= -0.7:
        return false
    if not _is_mantle_collider_allowed(player, side_hit.get_collider(), side_hit.get_collider_shape_index()):
        return false
    var body_shape := player.get_node_or_null("CollisionShape2D") as CollisionShape2D
    var half_w := 17.0
    var box_h := 84.0
    if body_shape != null and body_shape.shape is RectangleShape2D:
        var rect_size: Vector2 = (body_shape.shape as RectangleShape2D).size
        half_w = rect_size.x * 0.5
        box_h = rect_size.y
    var pos: Vector2 = player.global_position
    var wall_x: float = pos.x + side_hit.get_travel().x + float(dir) * half_w
    var lip_probe_x: float = wall_x + float(dir) * 5.0
    var floor_dot: float = cos(player.floor_max_angle)
    var exclude: Array[RID] = [player.get_rid()]
    for gate in player.phase_exceptions:
        if is_instance_valid(gate):
            exclude.append(gate.get_rid())
    var lip_ray := PhysicsRayQueryParameters2D.create(
        Vector2(lip_probe_x, pos.y - (LEDGE_MANTLE_MAX_LIFT + 2.0)),
        Vector2(lip_probe_x, pos.y),
        player.collision_mask,
        exclude
    )
    lip_ray.collide_with_areas = false
    lip_ray.collide_with_bodies = true
    var lip_hit := world.direct_space_state.intersect_ray(lip_ray)
    if lip_hit.is_empty():
        return false
    if Vector2(lip_hit.get("normal", Vector2.ZERO)).dot(player.up_direction) < floor_dot:
        return false
    if not _is_mantle_collider_allowed(player, lip_hit.get("collider"), int(lip_hit.get("shape", -1))):
        return false
    var raw_top_y: float = Vector2(lip_hit.get("position", Vector2.ZERO)).y
    var raw_lift: float = pos.y - raw_top_y
    if raw_lift < LEDGE_MANTLE_MIN_LIFT - 0.5 or raw_lift > LEDGE_MANTLE_MAX_LIFT + 0.5:
        return false
    if player.min_air_feet_y < raw_top_y - 2.0:
        return false
    var clear_y: float = raw_top_y - 1.5
    if player.test_move(Transform2D(0.0, pos), Vector2(0.0, clear_y - pos.y)):
        return false
    var target_x: float = pos.x + float(dir) * LEDGE_MANTLE_FORWARD
    if player.test_move(Transform2D(0.0, Vector2(pos.x, clear_y)), Vector2(target_x - pos.x, 0.0)):
        return false
    var floor_hit := KinematicCollision2D.new()
    if not player.test_move(Transform2D(0.0, Vector2(target_x, clear_y)), Vector2(0.0, 5.0), floor_hit):
        return false
    if floor_hit.get_normal().dot(player.up_direction) < floor_dot:
        return false
    if not _is_mantle_collider_allowed(player, floor_hit.get_collider(), floor_hit.get_collider_shape_index()):
        return false
    var target_y: float = clear_y + floor_hit.get_travel().y
    var lift: float = pos.y - target_y
    if lift < LEDGE_MANTLE_MIN_LIFT or lift > LEDGE_MANTLE_MAX_LIFT:
        return false
    if body_shape != null and body_shape.shape != null:
        var box_query := PhysicsShapeQueryParameters2D.new()
        box_query.shape = body_shape.shape
        box_query.transform = Transform2D(0.0, Vector2(target_x, target_y - box_h * 0.5 - 0.5))
        box_query.collision_mask = player.collision_mask
        box_query.exclude = exclude
        box_query.collide_with_areas = false
        if not world.direct_space_state.intersect_shape(box_query, 1).is_empty():
            return false
    if player.dash_timer > 0.0:
        player.dash_timer = 0.0
        player.was_dashing = false
        player.dash_started_grounded = false
        player._spawn_dash_trail()
    player.ledge_mantle_start = pos
    player.ledge_mantle_target = Vector2(target_x, target_y)
    player.ledge_mantle_dir = dir
    player.ledge_mantle_entry_vx = maxf(absf(player.velocity.x), player.speed * (player.SWIFT_STEP_SPEED_MULT if player.swift_jump_active else 0.88))
    player.ledge_mantle_timer = LEDGE_MANTLE_DURATION
    player.facing = dir
    player.sprite.flip_h = dir < 0
    player._sync_attack_hitbox()
    player.coyote_timer = 0.0
    player.wall_coyote_timer = 0.0
    player.wall_coyote_dir = 0
    player.jump_apex_eligible = false
    player.jump_buffer_timer = 0.0
    player.air_jump_available = true
    player.pogo_chain = 0
    player.velocity = Vector2.ZERO
    player._play(&"jump_start", true)
    player._play_sfx("land_soft", -11.0, 1.18, "player_land")
    return true


static func update_ledge_mantle(player: Node, delta: float, input_axis: float) -> void:
    if not player._just_resumed_from_pause() and (Input.is_action_just_pressed("jump") or player.jump_buffer_timer > 0.0):
        var clear_y: float = player.ledge_mantle_target.y - 1.0
        if player.global_position.y > clear_y:
            player.move_and_collide(Vector2(0.0, clear_y - player.global_position.y))
        var rem_x: float = player.ledge_mantle_target.x - player.global_position.x
        if absf(rem_x) > 0.01:
            player.move_and_collide(Vector2(rem_x, 0.0))
        player.ledge_mantle_timer = 0.0
        player.ledge_mantle_cooldown = LEDGE_MANTLE_COOLDOWN
        player.jump_buffer_timer = 0.0
        player.coyote_timer = 0.0
        player.air_jump_available = true
        player.swift_stepping = false
        player.swift_jump_active = true
        player.swift_jump_dir = player.ledge_mantle_dir
        player.mantle_air_armed = true
        player.min_air_feet_y = player.global_position.y
        player.jumped_this_frame = true
        player.jump_apex_eligible = true
        player.land_squash_timer = 0.0
        player.vault_hop_count += 1
        player.velocity = Vector2(float(player.ledge_mantle_dir) * player.speed * 1.18, VAULT_HOP_VELOCITY_Y)
        player._play(&"jump_start", true)
        player._play_sfx("jump", -6.0, 1.08)
        return
    player.ledge_mantle_timer = maxf(0.0, player.ledge_mantle_timer - delta)
    var start: Vector2 = player.ledge_mantle_start
    var target: Vector2 = player.ledge_mantle_target
    var u := clampf(1.0 - player.ledge_mantle_timer / LEDGE_MANTLE_DURATION, 0.0, 1.0)
    if player.ledge_mantle_timer > 0.0:
        var desired: Vector2
        if u <= 0.52:
            var t_up := smoothstep(0.0, 0.52, u)
            desired = Vector2(start.x, lerpf(start.y, target.y - 1.0, t_up))
        else:
            var t_across := smoothstep(0.52, 1.0, u)
            desired = Vector2(lerpf(start.x, target.x, t_across), lerpf(target.y - 1.0, target.y, t_across))
        player.velocity = (desired - player.global_position) / maxf(delta, 0.001)
    else:
        if player.global_position.y > target.y - 1.0:
            player.move_and_collide(Vector2(0.0, (target.y - 1.0) - player.global_position.y))
        var rem_x: float = target.x - player.global_position.x
        if absf(rem_x) > 0.01:
            player.move_and_collide(Vector2(rem_x, 0.0))
        player.ledge_mantle_cooldown = 0.08
        player.mantle_count += 1
        var hold_same: bool = absf(input_axis) > 0.1 and int(player.signi(input_axis)) == int(player.ledge_mantle_dir)
        if hold_same and player.dash_unlocked and player.ledge_mantle_entry_vx >= player.speed * 1.15:
            player.swift_stepping = true
            player.swift_step_release_grace = 0.06
        player.velocity = Vector2(float(player.ledge_mantle_dir) * (player.ledge_mantle_entry_vx if hold_same else player.speed * 0.45), 24.0)


static func update_phase(player: Node, delta: float) -> void:
    if player.phase_active:
        if not Input.is_action_pressed("lantern_phase") or player.energy <= 0 or player.hurt_timer > 0.0 or player.death_timer > 0.0:
            player._stop_phase()
            return
        player.phase_energy_fraction += delta * 24.0
        var drain := int(player.phase_energy_fraction)
        if drain > 0:
            player.phase_energy_fraction -= drain
            player.gain_energy(-drain)
        sync_phase_gates(player)
        _emit_nearby_phase_gates(player)
        if phase_position_clear(player):
            player.phase_safe_position = player.global_position
    elif player.lantern_phase_unlocked and Input.is_action_pressed("lantern_phase") and player._can_start_action() and player.energy >= 8:
        player.gain_energy(-8)
        player.phase_active = true
        player.phase_energy_fraction = 0.0
        player.phase_safe_position = player.global_position
        player.phase_reported_gates.clear()
        sync_phase_gates(player)
        player.ability_action.emit("lantern_phase", player.global_position, Vector2(player.facing, 0))
        _record_nearby_phase_gates(player)
        ABILITY_ART.phase_enter(player)
        player._play_sfx("phase_enter", -8.0)


static func _phase_gate_rect(gate: Node2D) -> Rect2:
    for child in gate.get_children():
        if child is CollisionShape2D and child.shape is RectangleShape2D:
            var size: Vector2 = (child.shape as RectangleShape2D).size
            return Rect2(child.global_position - size * 0.5, size)
    return Rect2(gate.global_position, Vector2.ZERO)


static func _phase_gate_action_range(player: Node, gate: Node2D) -> float:
    if gate.has_meta("action_range"):
        return float(gate.get_meta("action_range", 150.0))
    var host := player.get_parent()
    if is_instance_valid(host) and host.get("config") is Dictionary:
        var gate_id := String(gate.name)
        for entry in host.config.get("locked_gates", []):
            if entry is Dictionary and String(entry.get("id", "")) == gate_id:
                return float(entry.get("action_range", 150.0))
    return 150.0


static func _gate_within_phase_range(player: Node, gate: Node2D) -> bool:
    var rect := _phase_gate_rect(gate)
    var probe: Vector2 = player.global_position - Vector2(0.0, 42.0)
    var closest := Vector2(clampf(probe.x, rect.position.x, rect.end.x), clampf(probe.y, rect.position.y, rect.end.y))
    return closest.distance_to(probe) <= _phase_gate_action_range(player, gate)


static func _record_nearby_phase_gates(player: Node) -> void:
    if not player.is_inside_tree():
        return
    for gate in player.get_tree().get_nodes_in_group("phase_gate"):
        if is_instance_valid(gate) and gate is Node2D and gate.is_visible_in_tree() and _gate_within_phase_range(player, gate):
            player.phase_reported_gates[gate.get_instance_id()] = true


static func _emit_nearby_phase_gates(player: Node) -> void:
    if not player.is_inside_tree():
        return
    var newly_entered := false
    for gate in player.get_tree().get_nodes_in_group("phase_gate"):
        if not is_instance_valid(gate) or not gate is Node2D or not gate.is_visible_in_tree():
            continue
        var gate_id := gate.get_instance_id()
        if player.phase_reported_gates.has(gate_id):
            continue
        if _gate_within_phase_range(player, gate):
            player.phase_reported_gates[gate_id] = true
            newly_entered = true
    if newly_entered:
        player.ability_action.emit("lantern_phase", player.global_position, Vector2(player.facing, 0))


static func sync_phase_gates(player: Node) -> void:
    for gate in player.get_tree().get_nodes_in_group("phase_gate"):
        if is_instance_valid(gate) and gate is PhysicsBody2D and gate.is_visible_in_tree() and not player.phase_exceptions.has(gate):
            player.add_collision_exception_with(gate)
            player.phase_exceptions.append(gate)


static func phase_position_clear(player: Node) -> bool:
    var body_shape = player.get_node_or_null("CollisionShape2D") as CollisionShape2D
    if body_shape == null:
        return true
    var query := PhysicsShapeQueryParameters2D.new()
    query.shape = body_shape.shape
    query.transform = body_shape.global_transform
    query.collision_mask = player.collision_mask
    query.exclude = [player.get_rid()]
    for hit in player.get_world_2d().direct_space_state.intersect_shape(query):
        if hit.collider is PhysicsBody2D:
            return false
    return true


static func stop_phase(player: Node) -> void:
    ABILITY_ART.phase_stop(player)
    if player.phase_active and player.is_inside_tree() and not phase_position_clear(player):
        player.global_position = player.phase_safe_position
        player.velocity = Vector2.ZERO
    for gate in player.phase_exceptions:
        if is_instance_valid(gate):
            player.remove_collision_exception_with(gate)
    player.phase_exceptions.clear()
    player.phase_reported_gates.clear()
    player.phase_active = false
    player.phase_energy_fraction = 0.0


static func _boss_dual_focus_offset(player: Node, strength: float) -> Vector2:
    if strength <= 0.0 or player.camera_focus.active_lock != "boss_arena":
        return Vector2.ZERO
    var host := LEVEL_HOST.of(player)
    if not is_instance_valid(host):
        return Vector2.ZERO
    var boss_variant: Variant = host.get("boss_actor")
    if not (boss_variant is Node2D):
        return Vector2.ZERO
    var boss := boss_variant as Node2D
    if not is_instance_valid(boss) or boss.is_queued_for_deletion() or not boss.is_inside_tree() or not boss.is_visible_in_tree():
        return Vector2.ZERO
    var boss_hp: Variant = boss.get("hp")
    if (boss_hp is int or boss_hp is float) and float(boss_hp) <= 0.0:
        return Vector2.ZERO
    var boss_dead: Variant = boss.get("dead")
    if boss_dead is bool and boss_dead:
        return Vector2.ZERO
    if not boss.global_position.is_finite() or not player.global_position.is_finite():
        return Vector2.ZERO
    var relative: Vector2 = boss.global_position - (player as Node2D).global_position
    return Vector2(
        clampf(relative.x * BOSS_DUAL_FOCUS_WEIGHT, -BOSS_DUAL_FOCUS_MAX_X, BOSS_DUAL_FOCUS_MAX_X) * strength,
        clampf(relative.y * BOSS_DUAL_FOCUS_WEIGHT, -BOSS_DUAL_FOCUS_MAX_Y, BOSS_DUAL_FOCUS_MAX_Y) * strength
    )


static func update_camera(player: Node, delta: float) -> void:
    var camera = player.get_node_or_null("Camera2D") as Camera2D
    if camera == null:
        return
    player.room_camera.update(player.camera_focus, player.global_position, delta)
    # Feet remain in view during falls; world-owned limits and zoom are preserved.
    var strength := clampf(float(player._accessibility().get("camera_lookahead", 1.0)), 0.0, 1.0)
    var look_up := Input.is_action_pressed("aim_up")
    var look_down := Input.is_action_pressed("aim_down")
    var direction := 0 if look_up == look_down else (-1 if look_up else 1)
    var eligible = player.is_on_floor() and absf(player.velocity.x) < 12.0 and absf(player._move_axis()) < 0.1 and player.land_timer <= 0.0 and player._can_start_action()
    var observation_strength: float = preload("res://scripts/camera_observation_preferences.gd").strength(player._accessibility(),strength)
    var observation_delay: float = preload("res://scripts/camera_observation_preferences.gd").normalize(player._accessibility()).observation_delay
    var observation: float = player.camera_focus.update(camera, delta, direction, eligible, observation_strength, observation_delay)
    var dual_focus := _boss_dual_focus_offset(player, strength)
    camera.position = player.camera_focus.follow_position(camera, player.global_position, player.velocity, player.is_on_floor(), delta, strength, observation, dual_focus)


static func configure_camera_focus(player: Node, bounds: Rect2) -> void:
    var camera = player.get_node_or_null("Camera2D") as Camera2D
    if camera != null:
        player.camera_focus.configure(camera, bounds)
        player.room_camera.configure([], player.camera_focus)


static func configure_room_camera(player: Node, rooms: Array) -> void:
    player.room_camera.configure(rooms, player.camera_focus)
    player.room_camera.update(player.camera_focus, player.global_position)
    var camera = player.get_node_or_null("Camera2D") as Camera2D
    if camera != null:
        player.camera_focus.apply_limits(camera)


static func push_camera_lock(player: Node, id: String, bounds: Rect2, priority: int = 0, prevent_up: bool = false, prevent_down: bool = false) -> bool:
    var accepted: bool = player.camera_focus.push_lock(id, bounds, priority, prevent_up, prevent_down)
    var camera = player.get_node_or_null("Camera2D") as Camera2D
    if camera != null:
        player.camera_focus.apply_limits(camera)
    return accepted


static func remove_camera_lock(player: Node, id: String) -> void:
    player.camera_focus.remove_lock(id)
    var camera = player.get_node_or_null("Camera2D") as Camera2D
    if camera != null:
        player.camera_focus.apply_limits(camera)
