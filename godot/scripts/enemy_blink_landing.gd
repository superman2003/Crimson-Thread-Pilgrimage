extends RefCounted
## Shared blink landing resolution, single terrain sweep, reface, and zero-vector
## projectile protection for both minor enemy blinks and Boss mirror_committed_shift.
const ENEMY_MOTION_SWEEP := preload("res://scripts/enemy_motion_sweep.gd")
const BLINK_MUZZLE_OFFSET := Vector2(20.0, -24.0)


static func clamp_target_x(actor: Node2D, desired_x: float) -> float:
    var limits: Vector2 = actor.movement_limits()
    if is_finite(limits.x) and is_finite(limits.y) and limits.x < limits.y:
        return clampf(desired_x, limits.x, limits.y)
    return desired_x


static func constrain_landing(actor: Node2D, desired: Vector2) -> Vector2:
    # Clamp desired X into movement_limits() FIRST (covering arena, platform, and
    # leash_radius), then run a single solid-terrain sweep ignoring player bodies.
    # Never re-clamp after constrain(), or a wall between origin and limits would
    # be bypassed and push the actor into solid geometry.
    var target_x: float = desired.x if is_finite(desired.x) else actor.global_position.x
    var target_y: float = desired.y if is_finite(desired.y) else actor.global_position.y
    var clamped := Vector2(clamp_target_x(actor, target_x), target_y)
    if actor.is_inside_tree():
        return ENEMY_MOTION_SWEEP.constrain(actor, actor.global_position, clamped, false, true)
    return clamped


static func destination(actor: Node2D, command: Dictionary, default_offset: float = 115.0) -> Vector2:
    var desired_x: float = actor.attack_target.x - actor.attack_direction * float(command.get("blink_offset", default_offset))
    return constrain_landing(actor, Vector2(desired_x, actor.global_position.y))


static func blink_muzzle(actor: Node2D) -> Vector2:
    return actor.global_position + Vector2(actor.attack_direction * BLINK_MUZZLE_OFFSET.x, BLINK_MUZZLE_OFFSET.y)


static func follow_up_direction(actor: Node2D, origin: Vector2) -> Vector2:
    var shot_dir: Vector2 = origin.direction_to(actor.attack_target)
    if not shot_dir.is_finite() or shot_dir.length_squared() <= 0.0001:
        var dir: int = -1 if actor.attack_direction < 0 else 1
        return Vector2(dir, 0.0)
    return shot_dir


static func arrive_and_fire(actor: Node2D, command: Dictionary, target_pos: Vector2, default_speed: float, lifetime: float) -> Node2D:
    actor.global_position = constrain_landing(actor, target_pos)
    actor.reset_physics_interpolation()
    var aim_dx: float = actor.attack_target.x - actor.global_position.x
    if not is_zero_approx(aim_dx):
        actor.attack_direction = -1 if aim_dx < 0.0 else 1
    actor.direction = actor.attack_direction
    actor._set_sprite_flip(actor.direction < 0)
    var origin := blink_muzzle(actor)
    var shot_dir := follow_up_direction(actor, origin)
    return actor._effect("projectile", origin, shot_dir * float(command.get("projectile_speed", default_speed)), command, 0.12, lifetime)
