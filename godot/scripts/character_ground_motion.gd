extends RefCounted

const GRAVITY := 1850.0
const ACCELERATION := 9.5

const PLAYER_GROUND_START := 13.5
const PLAYER_GROUND_STOP := 10.5
const PLAYER_GROUND_TURN := 20.5
const PLAYER_AIR_START := 9.5
const PLAYER_AIR_STOP := 8.2
const PLAYER_AIR_TURN := 17.0


static func configure_floor(body: CharacterBody2D) -> void:
    body.floor_snap_length = 18.0
    body.floor_constant_speed = true


static func approach_speed(current_speed: float, target_speed: float, base_speed: float, delta: float) -> float:
    return move_toward(current_speed, target_speed, base_speed * ACCELERATION * delta)


static func approach_ground_speed(current_speed: float, target_speed: float, base_speed: float, delta: float) -> float:
    return approach_speed(current_speed, target_speed, base_speed, delta)


static func approach_player_speed(current_speed: float, target_speed: float, base_speed: float, delta: float, grounded: bool = true) -> float:
    var rate: float
    if absf(target_speed) > 0.001 and current_speed * target_speed < -0.001:
        rate = PLAYER_GROUND_TURN if grounded else PLAYER_AIR_TURN
    elif absf(target_speed) < absf(current_speed) - 0.001:
        rate = PLAYER_GROUND_STOP if grounded else PLAYER_AIR_STOP
    else:
        rate = PLAYER_GROUND_START if grounded else PLAYER_AIR_START
    return move_toward(current_speed, target_speed, base_speed * rate * delta)
