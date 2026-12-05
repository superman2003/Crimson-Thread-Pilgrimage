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

const LEDGE_MANTLE_DURATION := 0.095
const LEDGE_MANTLE_MIN_LIFT := 4.0
const LEDGE_MANTLE_MAX_LIFT := 24.0
const LEDGE_MANTLE_FORWARD := 14.0
const LEDGE_MANTLE_COOLDOWN := 0.16
const VAULT_HOP_VELOCITY_Y := -640.0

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
    if best == null:
        return false
    player._clear_action_buffer()
    player.ability_action.emit("echo_hook", player.global_position, (best.global_position - origin).normalized())
    player.grapple_anchor = best
    player.grapple_timer = player.grapple_timeout
    player.grapple_recovery_timer = 0.0
    player.coyote_timer = 0.0
    player.jump_buffer_timer = 0.0
    player.wall_sliding = false
    player.ledge_mantle_timer = 0.0
    player.mantle_air_armed = true
    player.min_air_feet_y = player.global_position.y
    player.swift_stepping = false
    player.swift_jump_active = false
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
    if not preload("res://scripts/grapple_path.gd").available(player.grapple_anchor):
        player._stop_grapple()
        return
    var offset = player.grapple_anchor.global_position - (player.global_position + Vector2(0.0, -42.0))
    player.grapple_timer = maxf(0.0, player.grapple_timer - delta)
    if offset.length() <= 36.0 or player.grapple_timer <= 0.0:
        player._stop_grapple(true)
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
        if player.sprite != null:
            player.sprite.scale = player.sprite_base_scale
    player.respawn_reveal_timer = 0.0
    player._set_death_visibility(1.0)
    player.camera_focus.clear_look()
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
    player.air_jump_available = true
    player.coyote_timer = 0.0
    player.jump_buffer_timer = 0.0
    player.dash_timer = 0.0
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
    if collider.has_meta("required_ability") and not collider.is_in_group("fragile_terrain"):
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
    camera.position = player.camera_focus.follow_position(camera, player.global_position, player.velocity, player.is_on_floor(), delta, strength, observation)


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
