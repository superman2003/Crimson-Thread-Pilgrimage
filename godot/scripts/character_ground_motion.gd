extends RefCounted

const GRAVITY := 1850.0
const ACCELERATION := 9.5
# R3 (#856) locomotion curve is the shipped baseline: six-region routes are
# tuned against it. R4 START/STOP/TURN names alias the same rates.
const PLAYER_GROUND_ACCEL := 11.5
const PLAYER_GROUND_DECEL := 9.6
const PLAYER_GROUND_TURN := 16.5
const PLAYER_AIR_ACCEL := 10.5
const PLAYER_AIR_DECEL := 9.8
const PLAYER_AIR_TURN := 13.5

const PLAYER_GROUND_START := PLAYER_GROUND_ACCEL
const PLAYER_GROUND_STOP := PLAYER_GROUND_DECEL
const PLAYER_AIR_START := PLAYER_AIR_ACCEL
const PLAYER_AIR_STOP := PLAYER_AIR_DECEL


static func configure_floor(body: CharacterBody2D) -> void:
	body.floor_snap_length = 18.0
	body.floor_constant_speed = true


static func approach_speed(current_speed: float, target_speed: float, base_speed: float, delta: float) -> float:
	return move_toward(current_speed, target_speed, base_speed * ACCELERATION * delta)


static func approach_ground_speed(current_speed: float, target_speed: float, base_speed: float, delta: float) -> float:
	return approach_speed(current_speed, target_speed, base_speed, delta)


static func approach_player_speed(current_speed: float, target_speed: float, base_speed: float, delta: float, grounded: bool = true, in_apex: bool = false, apex_accel_mult: float = 1.12) -> float:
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
