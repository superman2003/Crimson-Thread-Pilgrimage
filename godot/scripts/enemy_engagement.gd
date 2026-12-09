extends RefCounted
const LEVEL_HOST := preload("res://scripts/level_host.gd")
## Targeting, line of sight, patrol and aggro, alarms, ally support and spacing while in combat.
## Moved out of enemy_actor.gd unchanged in behaviour; it keeps one-line
## methods of the same names, so callers and validations are unaffected.
const STATIONARY_TURN_DEAD_ZONE := 18.0
const ATTACK_EFFECT := preload("res://scripts/enemy_attack_effect.gd")
const MINOR_SKILL_ART := preload("res://scripts/minor_enemy_skill_art.gd")
const VISUAL_POLICY := preload("res://scripts/combat_visual_policy.gd")


static func target_player(actor: Node) -> CharacterBody2D:
    if actor.lure_timer > 0.0:
        return null
    if actor.interference_timer > 0.0:
        for command in actor.ai_commands:
            if String(command.get("type", "")) in ["projectile", "fan", "mortar", "beam", "throw"]:
                return null
    var nearest: CharacterBody2D = null
    var nearest_distance := INF
    for node in actor.get_tree().get_nodes_in_group("player"):
        var candidate := node as CharacterBody2D
        if candidate == null or not is_instance_valid(candidate):
            continue
        var distance = actor.global_position.distance_to(candidate.global_position)
        if distance < nearest_distance:
            nearest = candidate
            nearest_distance = distance
    return nearest


# Zero indicates that the actor should keep its current aim.
static func target_facing(actor: Node, target: Node2D) -> int:
    var dx: float=target.global_position.x-actor.global_position.x
    var dead_zone:=STATIONARY_TURN_DEAD_ZONE if actor.locomotion == "stationary" else 0.0
    if absf(dx)<=dead_zone:
        return 0
    return -1 if dx < 0.0 else 1


static func face_target(actor: Node, target: Node2D) -> void:
    var aim := target_facing(actor, target)
    if aim == 0:
        return
    actor.direction = aim
    actor._set_sprite_flip(aim < 0)


static func has_line_of_sight(actor: Node, target: CollisionObject2D) -> bool:
    if target == null or not is_instance_valid(target) or not actor.is_inside_tree():
        return false
    if LEVEL_HOST.of(actor).has_method("_ensure_collision_segment"):
        LEVEL_HOST.of(actor)._ensure_collision_segment(actor.global_position + Vector2(0, -24), target.global_position + Vector2(0, -42))
    if LEVEL_HOST.of(actor).has_method("_rock_ray_hit") and not LEVEL_HOST.of(actor)._rock_ray_hit(actor.global_position + Vector2(0, -24), target.global_position + Vector2(0, -42)).is_empty():
        return false
    # Terrain occupies layer 1; player/enemy hurtboxes must not occlude sight.
    var query = PhysicsRayQueryParameters2D.create(actor.global_position + Vector2(0, -24), target.global_position + Vector2(0, -42), 1)
    query.exclude = [actor.get_rid(), target.get_rid()]
    query.collide_with_areas = false
    return actor.get_world_2d().direct_space_state.intersect_ray(query).is_empty()


static func apply_snare(actor: Node, seconds: float) -> void:
    if is_finite(seconds) and seconds > 0.0 and not actor.dying:
        actor.snare_timer = maxf(actor.snare_timer, minf(seconds, 12.0) * float(actor.combat_resistance.get("snare_mult", 0.35 if actor.is_boss else 1.0)))
        if actor.snare_timer > 0.0 and actor.status_cues != null and is_instance_valid(actor.status_cues):
            actor.status_cues.wake()


static func movement_speed(actor: Node) -> float:
    if actor.trip_timer > 0.0:
        return 0.0
    var phase_mult := 1.14 if actor.is_boss and actor.battle_phase >= 2 else 1.0
    var snare_mult := (0.82 if actor.is_boss else 0.5) if actor.snare_timer > 0.0 else 1.0
    return actor.speed * phase_mult * snare_mult


static func update_patrol_or_aggro(actor: Node, delta: float, target: CharacterBody2D) -> void:
    if actor.lure_timer > 0.0 and not actor.is_boss:
        var dx = actor.lure_position.x - actor.global_position.x
        if actor.ground_motion_planning:
            actor.walk_horizontally(signf(dx) * actor._movement_speed(), delta, actor.lure_position.x)
            return
        var step = signf(dx) * minf(absf(dx), actor._movement_speed() * delta)
        var lure_ray = PhysicsRayQueryParameters2D.create(actor.global_position + Vector2(0,-24), actor.global_position + Vector2(step + signf(dx) * 24,-24), 1)
        lure_ray.collide_with_areas = false
        lure_ray.exclude = ATTACK_EFFECT.player_bodies(actor.get_tree())
        if actor.get_world_2d().direct_space_state.intersect_ray(lure_ray).is_empty():
            actor.global_position.x += step
        return
    var aggro_range := float(actor.ai_profile.get("aggro_range", 220.0 if not actor.is_boss else 460.0))
    var tracking = actor.memory_timer > 0.0
    var engage_range = actor._fresh_engage_range(aggro_range) if not tracking else aggro_range
    var engaged = target != null and actor._target_inside_leash(target) and actor._target_in_engage_window(target, engage_range) and actor._has_line_of_sight(target)
    # Brief jumps can put the same visible bank above the normal sight
    # window. Keep a started lookout during existing memory, without
    # refreshing that memory while the target is actually out of sight.
    var remember_bank: bool = tracking and (actor.last_ai_decision == "bank:retreat" or actor.last_ai_decision == "bank:watch")
    if target != null and (engaged or (remember_bank and actor._target_inside_leash(target))) \
            and _watch_across_bank(actor, delta, target, engaged):
        return
    if engaged and actor._search_owns_facing():
        actor._face_target(target)
    if engaged and not actor.engage_announced:
        actor._announce_engagement()
    actor._update_attack_desire(delta, target, engaged)
    if engaged or actor.memory_timer <= 0.0:
        actor.alarm_search = false
    # While answering a call, only leaving the territory sends an ally home; the
    # player's own position (outside this leash) must not cancel the search.
    if actor._should_return_to_spawn(null if actor.alarm_search else target, aggro_range):
        actor.waiting_for_turn = false
        if post_guard_enabled(actor):
            return_to_post(actor, delta, "hold_post")
        else:
            actor.last_ai_decision = "return"
            actor._return_to_spawn(delta)
        return
    if engaged:
        if not tracking and actor.tactical_role == "ambush":
            actor._role_cue("ambush_reveal")
            actor.reveal_hold = actor.AMBUSH_REVEAL_HOLD
        if not tracking and actor.tactical_role == "alarm" and actor.alarm_cooldown <= 0.0:
            actor._raise_alarm(target)
        actor.last_seen_position = target.global_position
        actor.memory_timer = actor.TARGET_MEMORY_SECONDS
        if actor.reveal_hold > 0.0:
            # The reveal itself is the tell: face the player, then act.
            actor.last_ai_decision = "ambush:reveal"
            actor._face_target(target)
            actor._set_enemy_animation("idle")
            return
        if actor._boss_behavior_enabled():
            actor._ensure_boss_brain()
            actor.boss_brain.step(delta,target)
            return
        if actor.is_boss and actor.boss_brain != null and actor.ai_commands.is_empty():
            actor.boss_brain.reset_plan(false)
            return
        if actor._try_start_support():
            return
        if actor._try_start_attack(target):
            return
        # An attack window just beyond the territory does not authorize pursuit.
        # On a short deck, approaching can destroy the runway for that very attack.
        if not actor.is_boss and actor.locomotion == "ground" and actor.tactical_role == "patrol" and actor.leash_radius > 0.0 and absf(target.global_position.x - actor.spawn_position.x) > actor.leash_radius:
            actor.last_ai_decision = "leash:hold"
            actor._set_enemy_animation("idle")
            return
        actor._move_in_combat(delta, target)
        return
    if actor.boss_brain != null:actor.boss_brain.reset_plan()
    actor.waiting_for_turn = false
    if actor.memory_timer > 0.0 and not actor.is_boss:
        if actor.tactical_role == "guard":
            # A guard does not leave its post to search; it resumes watch.
            return_to_post(actor, delta, "hold_post")
            return
        investigate(actor, delta)
        return
    if actor.tactical_role == "ambush":
        return_to_post(actor, delta, "lurk")
        return
    if actor.tactical_role == "guard":
        return_to_post(actor, delta, "hold_post")
        return
    actor.last_ai_decision = "patrol"
    actor._patrol(delta)


# Some authored ground patrols cannot pursue a player past the end of
# their bank. Yield to an interior lookout instead of showing a failed leap.
static func _watch_across_bank(actor: Node, delta: float, target: CharacterBody2D, sighted: bool = true) -> bool:
    if actor.is_boss or actor.locomotion != "ground" or not actor.ai_profile.has("bank_watch_x") or not actor.ai_profile.has("bank_edge_x"):
        return false
    var edge := float(actor.ai_profile.bank_edge_x)
    var lookout := float(actor.ai_profile.bank_watch_x)
    if not is_finite(edge) or not is_finite(lookout) or is_equal_approx(edge, lookout):
        return false
    var direction := signf(edge - lookout)
    if (target.global_position.x - edge) * direction < 0.0:
        return false
    var bounds: Vector2 = actor.movement_limits()
    if bounds.x >= bounds.y or lookout <= bounds.x or lookout >= bounds.y:
        return false
    actor.waiting_for_turn = false
    actor.alarm_search = false
    if sighted:
        actor.memory_timer = actor.TARGET_MEMORY_SECONDS
        actor.last_seen_position = target.global_position
    actor._update_attack_desire(delta, target, false)
    var to_post: float = lookout - actor.global_position.x
    var still_braking: bool = actor.ground_body != null and absf(actor.ground_body.velocity.x) >= 0.6
    if absf(to_post) > 1.0 or still_braking:
        actor.last_ai_decision = "bank:retreat"
        var step_speed: float = minf(actor._movement_speed(), absf(to_post) / maxf(delta, 0.001))
        actor.walk_horizontally(signf(to_post) * step_speed, delta, lookout)
    else:
        actor.last_ai_decision = "bank:watch"
        actor.walk_horizontally(0.0, delta, lookout)
        actor._face_target(target)
    return true


static func fresh_engage_range(actor: Node, aggro_range: float) -> float:
    if actor.tactical_role != "ambush":
        return aggro_range
    return minf(aggro_range, float(actor.ai_profile.get("ambush_trigger_range", actor.AMBUSH_TRIGGER_RANGE)))


static func return_to_post(actor: Node, delta: float, waiting_decision: String) -> void:
    var dx = actor.spawn_position.x - actor.global_position.x
    if actor.locomotion == "stationary" or absf(dx) <= 6.0:
        actor.last_ai_decision = waiting_decision
        actor._set_enemy_animation("idle")
        return
    actor.last_ai_decision = "return_post"
    actor.direction = -1 if dx < 0.0 else 1
    actor._set_sprite_flip(actor.direction < 0)
    var speed: float = minf(absf(dx) / delta, actor._movement_speed() * 0.6) if delta > 0.0 else 0.0
    actor.walk_horizontally(actor.direction * speed, delta, actor.spawn_position.x)
    actor._clamp_movement_bounds()
    actor._set_enemy_animation("walk")


static func raise_alarm(actor: Node, target: CharacterBody2D) -> void:
    actor.alarm_cooldown = actor.ALARM_COOLDOWN
    actor.alarm_alerted = 0
    actor._role_cue("alarm_call")
    for node in actor.get_tree().get_nodes_in_group("enemy"):
        if node == actor or not is_instance_valid(node) or node.is_queued_for_deletion() or not node.has_method("hear_alarm"):
            continue
        if node.has_method("world_residency_active") and not node.world_residency_active():
            continue
        if (node as Node2D).global_position.distance_to(actor.global_position) > actor.ALARM_RADIUS:
            continue
        if node.hear_alarm(target.global_position):
            actor.alarm_alerted += 1


static func hear_alarm(actor: Node, seen_at: Vector2) -> bool:
    if actor.is_boss or actor.dying or actor.memory_timer > 0.0 or actor._is_attack_state():
        return false
    # Search toward the call, but only to the edge of this actor's own territory.
    actor.last_seen_position = seen_at
    if actor.leash_radius > 0.0:
        var reach := maxf(0.0, actor.leash_radius - 20.0)
        actor.last_seen_position.x = clampf(seen_at.x, actor.spawn_position.x - reach, actor.spawn_position.x + reach)
    actor.memory_timer = actor.TARGET_MEMORY_SECONDS
    actor.alarm_search = true
    return true


static func can_receive_support(actor: Node) -> bool:
    return not actor.is_boss and actor.tactical_role != "support" and not actor.dying and not actor.is_queued_for_deletion() and actor.world_residency_active() and actor.hp > 0 and actor.hp < actor.max_hp


static func support_ally_valid(actor: Node, ally: Area2D) -> bool:
    return ally != null and ally != actor and ally.get_parent() == actor.get_parent() and ally.get_meta("optional_challenge_id", "") == actor.get_meta("optional_challenge_id", "") and ally.has_method("_can_receive_support") and ally._can_receive_support() and actor.global_position.distance_to(ally.global_position) <= actor.SUPPORT_RADIUS and absf(actor.global_position.y - ally.global_position.y) <= 90.0 and actor._has_line_of_sight(ally)


static func try_start_support(actor: Node) -> bool:
    if actor.tactical_role != "support" or actor.is_boss or actor.support_cooldown > 0.0 or actor.trip_timer > 0.0 or actor.lure_timer > 0.0 or actor.interference_timer > 0.0:
        return false
    var chosen: Area2D
    var lowest_health := 1.0
    var nearest := INF
    for node in actor.get_tree().get_nodes_in_group("enemy"):
        var ally := node as Area2D
        if not actor._support_ally_valid(ally): continue
        var health := float(ally.hp) / float(ally.max_hp)
        var distance = actor.global_position.distance_squared_to(ally.global_position)
        if health < lowest_health or (is_equal_approx(health, lowest_health) and distance < nearest):
            chosen = ally
            lowest_health = health
            nearest = distance
    if chosen == null: return false
    actor._clear_telegraph()
    actor.support_target = weakref(chosen)
    actor.support_cooldown = actor.SUPPORT_COOLDOWN  # interruptions still spend the attempt
    actor.state = "support"
    actor.state_timer = actor.SUPPORT_WINDUP
    actor.last_ai_decision = "support:windup"
    actor.waiting_for_turn = false
    # Directional clips read attack_direction while channeling; face the ally.
    actor._face_target(chosen)
    actor.attack_direction = actor.direction
    actor._set_enemy_animation("attack", true)
    actor._pose_sprite("windup")
    actor._fit_animation_duration(actor.SUPPORT_WINDUP)
    actor._role_cue("support_mend")
    if MINOR_SKILL_ART.start_support(actor): return true
    var link := Line2D.new()
    link.name = "EnemySupportLink"
    link.width = 2.0
    link.default_color = Color(0.48, 0.88, 0.75, 0.9)
    VISUAL_POLICY.place_danger(link, true)
    actor.add_child(link)
    actor.windup_vfx = link
    update_support_link(actor, chosen)
    return true


static func update_support_link(actor: Node, ally: Area2D) -> void:
    if actor.windup_vfx == null or not is_instance_valid(actor.windup_vfx): return
    var end = actor.to_local(ally.global_position + Vector2(0, -54))
    (actor.windup_vfx as Line2D).points = PackedVector2Array([Vector2(0, -48), end, end + Vector2(-8, 0), end + Vector2(0, -10), end + Vector2(8, 0), end + Vector2(0, 10), end])


static func update_support(actor: Node, delta: float, target: CharacterBody2D) -> void:
    var ally = actor.support_target.get_ref() as Area2D if actor.support_target != null else null
    var aggro_range := float(actor.ai_profile.get("aggro_range", 300.0))
    if not actor._support_ally_valid(ally) or target == null or not actor._target_inside_leash(target) or not actor._target_in_engage_window(target, aggro_range) or not actor._has_line_of_sight(target) or actor.lure_timer > 0.0 or actor.interference_timer > 0.0 or actor.trip_timer > 0.0:
        actor._finish_support()
        return
    update_support_link(actor, ally)
    actor.state_timer -= delta
    if actor.state_timer <= 0.0:
        ally.hp = mini(ally.max_hp, ally.hp + 1)
        MINOR_SKILL_ART.release_support(actor,ally)
        actor._finish_support()


static func finish_support(actor: Node) -> void:
    actor._clear_telegraph()
    actor.state = "recover"
    actor.state_timer = 0.55
    actor.last_ai_decision = "support:recover"
    actor._pose_sprite("recover")


static func investigate(actor: Node, delta: float) -> void:
    # Lost sight: walk to where the player was last seen, then look around.
    actor.last_ai_decision = "investigate"
    var dx = actor.last_seen_position.x - actor.global_position.x
    var limit_ok = actor.leash_radius <= 0.0 or absf(actor.last_seen_position.x - actor.spawn_position.x) <= actor.leash_radius
    if actor.locomotion == "stationary" or absf(dx) <= 14.0 or not limit_ok:
        actor._set_enemy_animation("idle")
        # Fixed enemies cannot follow a last-seen point. Keep their last
        # aim instead of alternating sides while the target is out of sight.
        if actor.locomotion != "stationary" and fposmod(actor.ai_clock, 0.9) < delta:
            actor.direction *= -1
            actor._set_sprite_flip(actor.direction < 0)
        return
    actor.direction = -1 if dx < 0.0 else 1
    actor._set_sprite_flip(actor.direction < 0)
    actor.walk_horizontally(actor.direction * actor._movement_speed() * 0.85, delta, actor.last_seen_position.x)
    actor._clamp_movement_bounds()
    actor._set_enemy_animation("walk")


# Only authored sentries opt in: a door guard should hold the choke rather
# than use the free-roaming melee footwork on a very short patrol strip.
static func post_guard_enabled(actor: Node) -> bool:
    return not actor.is_boss and actor.tactical_role == "guard" and actor.locomotion == "ground" \
        and float(actor.ai_profile.get("guard_post_advance", 0.0)) > 0.0


static func move_at_guard_post(actor: Node, delta: float, target: CharacterBody2D) -> void:
    var advance := minf(float(actor.ai_profile.get("guard_post_advance", 0.0)), maxf(actor.leash_radius, 0.0))
    var x: float = actor.global_position.x
    var target_x: float = target.global_position.x
    var home: float = actor.spawn_position.x
    var direction := signf(target_x - x)
    var spacing := float(actor.ai_profile.get("preferred_range", 54.0))
    var goal := clampf(target_x - direction * spacing, home - advance, home + advance)
    actor._face_target(target)
    # No reactive backpedal around the player. The existing motor plants and
    # brakes on the limit; the same attack selector still owns all strikes.
    if direction * (goal - x) > 6.0 and absf(target_x - x) > spacing + 14.0:
        actor.last_ai_decision = "guard:advance"
        actor.walk_horizontally(direction * actor._movement_speed() * 0.65, delta, goal)
        actor._clamp_movement_bounds()
        actor._set_enemy_animation("walk")
    else:
        actor.last_ai_decision = "guard:hold"
        actor._set_enemy_animation("idle")


# A short ground backstep can keep watching the threat instead of flashing
# a turn between adjacent spacing and windup ticks. Patrol and return still
# face travel; attack phases own aim as before.
static func ground_spacing_keeps_aim(actor: Node) -> bool:
    return not actor.is_boss and actor.locomotion == "ground" \
        and bool(actor.ai_profile.get("keep_ground_spacing_aim", false)) \
        and actor.last_ai_decision in ["space", "threaten"]


static func move_in_combat(actor: Node, delta: float, target: CharacterBody2D) -> void:
    if actor.locomotion == "stationary":
        actor.last_ai_decision="hold_position"
        actor._set_enemy_animation("idle")
        return
    if actor._boss_tactical_enabled():
        actor._move_boss_tactical(delta, target)
        return
    if post_guard_enabled(actor):
        move_at_guard_post(actor, delta, target)
        return
    var preferred := float(actor.ai_profile.get("preferred_range", 54.0))
    var dx = target.global_position.x - actor.global_position.x
    var distance := absf(dx)
    var moved := false
    var attack_range: float = actor._max_attack_range(false)
    var pressure_threshold: float = actor._attack_desire_threshold()
    var pressured = actor.attack_desire >= pressure_threshold * 0.65
    var desired := preferred
    if pressured and attack_range > 0.0:
        desired = minf(preferred, maxf(34.0, attack_range * 0.70))
    if actor.waiting_for_turn:
        # Circle just outside the player's reach until an attacker slot frees.
        desired = maxf(desired, 150.0)
        pressured = false
    desired += ally_queue_offset(actor, target)
    var chase_speed: float = actor._movement_speed() * (float(actor.ai_profile.get("pressure_speed_multiplier", 1.18)) if pressured else 1.0)
    var movement_direction := 0.0
    if distance > desired + 14.0:
        movement_direction = signf(dx)
        var stop_x := target.global_position.x - movement_direction * (desired + 14.0)
        actor.walk_horizontally(movement_direction * chase_speed, delta, stop_x)
        moved = true
        actor.last_ai_decision = "press" if attack_range > 0.0 and distance > attack_range - 10.0 else "advance"
    elif distance < desired - 18.0 and (not pressured or (not actor.is_boss and preferred >= 120.0)):
        # Ordinary profiles authored with a long preferred_range (ranged/air
        # roles) keep their standoff under pressure. Boss spacing remains on
        # its original pressure-forward rule.
        movement_direction = -signf(dx)
        var stop_x := target.global_position.x + movement_direction * (desired - 18.0)
        actor.walk_horizontally(movement_direction * actor._movement_speed() * 0.55, delta, stop_x)
        moved = true
        actor.last_ai_decision = "space"
    else:
        actor.last_ai_decision = "threaten"
    # A regular flyer can retreat while hovering. Its movement vector is
    # independent of aim: set the shared logical/visual facing only once.
    var hover_strafe: bool = not actor.is_boss and actor.locomotion == "flight" and actor.last_ai_decision == "space"
    if moved and movement_direction != 0.0 and not hover_strafe and not ground_spacing_keeps_aim(actor):
        actor.direction = -1 if movement_direction < 0.0 else 1
        actor._set_sprite_flip(actor.direction < 0)
    elif target != null:
        actor._face_target(target)
    actor._clamp_movement_bounds()
    actor._set_enemy_animation("walk" if moved and not hover_strafe else "idle")


static func ally_queue_offset(actor: Node, target: CharacterBody2D) -> float:
    # A closer ally on the same side: hang back instead of stacking.
    if actor.is_boss or actor.locomotion not in ["ground", "flight"]:
        return 0.0
    var is_flight: bool = actor.locomotion == "flight"
    var spacing_x := 76.0 if is_flight else 70.0
    var spacing_y := 75.0 if is_flight else 60.0
    var offset := 54.0 if is_flight else 60.0
    var my_side = signf(actor.global_position.x - target.global_position.x)
    var my_distance := absf(actor.global_position.x - target.global_position.x)
    for node in actor.get_tree().get_nodes_in_group("enemy"):
        if node == actor or not is_instance_valid(node) or not (node is Node2D):
            continue
        if node.get("is_boss") == true or node.get("locomotion") != actor.locomotion:
            continue
        if node.has_method("world_residency_active") and not node.world_residency_active():
            continue
        var other := node as Node2D
        var other_distance := absf(other.global_position.x - target.global_position.x)
        var closer := other_distance < my_distance or (is_flight and is_equal_approx(other_distance, my_distance) and other.get_instance_id() < actor.get_instance_id())
        if signf(other.global_position.x - target.global_position.x) == my_side and closer and my_distance - other_distance < spacing_x and absf(other.global_position.y - actor.global_position.y) < spacing_y:
            return offset
    return 0.0
