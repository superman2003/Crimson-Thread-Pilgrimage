extends RefCounted

const GRAVITY := 1850.0
const ACCELERATION := 9.5
const PLAYER_GROUND_ACCEL := 13.0
const PLAYER_GROUND_DECEL := 12.5
const PLAYER_GROUND_TURN := 16.5
const PLAYER_AIR_ACCEL := 10.5
const PLAYER_AIR_DECEL := 5.5
const PLAYER_AIR_TURN := 12.0


static func configure_floor(body: CharacterBody2D) -> void:
    body.floor_snap_length = 18.0
    body.floor_constant_speed = true


static func approach_speed(current_speed: float, target_speed: float, base_speed: float, delta: float) -> float:
    return move_toward(current_speed, target_speed, base_speed * ACCELERATION * delta)


static func approach_player_speed(current_speed: float, target_speed: float, base_speed: float, delta: float, grounded: bool, in_apex: bool = false, apex_accel_mult: float = 1.12) -> float:
    var stopping := is_zero_approx(target_speed)
    var reversing := not stopping and not is_zero_approx(current_speed) and signf(current_speed) != signf(target_speed)
    var rate := PLAYER_GROUND_ACCEL
    if grounded:
        if reversing:
            rate = PLAYER_GROUND_TURN
        elif stopping:
            rate = PLAYER_GROUND_DECEL
        else:
            rate = PLAYER_GROUND_ACCEL
    else:
        if reversing:
            rate = PLAYER_AIR_TURN
        elif stopping:
            rate = PLAYER_AIR_DECEL
        else:
            rate = PLAYER_AIR_ACCEL
        if in_apex and not stopping:
            rate *= maxf(1.0, apex_accel_mult)
    return move_toward(current_speed, target_speed, base_speed * rate * delta)
