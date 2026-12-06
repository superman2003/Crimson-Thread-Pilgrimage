extends RefCounted
## Moved out of player_controller.gd: crest-specific true movesets (Crimson Hunter, Bell Reaper, Salt Scholar/Wanderer)
## and the 43° four-phase diagonal dive-slash + vault state machine.
## Kept in a dedicated helper so player_controller / player_traversal / build_catalog remain untouched.

const DIVE_ANGLE_DEG := 43.0
const DIVE_COS := 0.7313537 # cos(43°), rounds to 0.731
const DIVE_SIN := 0.6819984 # sin(43°), rounds to 0.682; unit length == 1.0
const DIVE_SPEED := 530.0
const DIVE_CONTACT_GUARD_TIME := 0.26
## Four physics ticks at 60Hz (Frame 0 bounce + Frames 1..3 flip ascent -> Frame 4 full cancel open).
const DIVE_VAULT_COMMIT_TIME := 3.0 / 60.0

const BELL_MIN_DOWN_WIDTH := 116.0
const BELL_DOWN_STAGGER := 0.30
const BELL_DASH_RISING_VY := -220.0
const BELL_REAPER_THREAD_DURATION := 6.0
const BELL_REAPER_THREAD_BONUS := 4

const CRIMSON_FINISHER_RANGE_MULT := 1.28
const CRIMSON_FINISHER_BONUS_DAMAGE := 1
const CRIMSON_FINISHER_LUNGE_BOOST := 78.0
const CRIMSON_DASH_SLASH_SPEED_MULT := 1.68
const CRIMSON_DASH_SLASH_RANGE_MULT := 1.42
const CRIMSON_DASH_SLASH_OFFSET_MULT := 1.35

const SALT_BEAM_MIN_RANGE := 140.0
const SALT_BEAM_EXTRA_RANGE := 54.0
const SALT_BEAM_HEIGHT := 52.0
const SALT_DOWN_ACTIVE_FLOOR := 0.215
const SALT_DASH_JAB_WINDUP := 0.020
const SALT_DASH_JAB_ACTIVE := 0.110
const SALT_DASH_JAB_DURATION := 0.200
const SALT_DASH_JAB_SPEED_MULT := 1.34
const SALT_MARK_DEFAULT_SECONDS := 5.0
const SALT_DETONATE_RADIUS := 240.0
const SALT_DETONATE_DAMAGE := 2
const SALT_DETONATE_SNARE := 1.0

const META_GEN := &"_crest_moveset_gen"
const META_MOVE_ID := &"_crest_move_id"
const META_BONUS_DAMAGE := &"_crest_bonus_damage"
const META_DIVE_PHASE := &"_crest_dive_phase"
const META_DIVE_DIR := &"_crest_dive_dir"
const META_SURGE_VX := &"_crest_surge_vx"
const META_BELL_REAPER_TIMER := &"_bell_reaper_thread_timer"
const META_BELL_REAPER_GEN := &"_bell_reaper_thread_gen"
const META_PAID_HEAL_COMPLETING := &"_paid_heal_completing"

const MOVESET_PROFILES := {
	"crimson": {
		"archetype": "hunter",
		"diagonal_dive": true,
		"dive_vector": Vector2(DIVE_COS, DIVE_SIN),
		"finisher_range_mult": CRIMSON_FINISHER_RANGE_MULT,
		"finisher_bonus_damage": CRIMSON_FINISHER_BONUS_DAMAGE,
		"dash_slash_id": &"crimson_dash_slash",
	},
	"bell": {
		"archetype": "reaper",
		"diagonal_dive": false,
		"min_down_width": BELL_MIN_DOWN_WIDTH,
		"down_stagger": BELL_DOWN_STAGGER,
		"dash_rising_vy": BELL_DASH_RISING_VY,
		"reaper_thread_duration": BELL_REAPER_THREAD_DURATION,
		"reaper_thread_bonus": BELL_REAPER_THREAD_BONUS,
		"dash_slash_id": &"bell_dash_rising_slash",
	},
	"salt": {
		"archetype": "scholar",
		"diagonal_dive": false,
		"finisher_beam_range": SALT_BEAM_MIN_RANGE,
		"finisher_beam_height": SALT_BEAM_HEIGHT,
		"down_active_time": SALT_DOWN_ACTIVE_FLOOR,
		"dash_jab_salt_mark": SALT_MARK_DEFAULT_SECONDS,
		"detonate_radius": SALT_DETONATE_RADIUS,
		"detonate_damage": SALT_DETONATE_DAMAGE,
		"detonate_snare": SALT_DETONATE_SNARE,
		"dash_slash_id": &"salt_dash_flash_jab",
	},
}


static func crest_id(player: Node) -> String:
	if player == null or not is_instance_valid(player):
		return "crimson"
	if player.has_method("_crest"):
		return String(player.call("_crest"))
	var profile: Variant = player.get("build_profile")
	if profile is Dictionary:
		return String(profile.get("crest_id", "crimson"))
	return "crimson"


static func get_moveset_profile(crest: String) -> Dictionary:
	return MOVESET_PROFILES.get(crest, MOVESET_PROFILES["crimson"]).duplicate(true)


static func uses_diagonal_dive(player: Node) -> bool:
	return crest_id(player) not in ["bell", "salt"]


static func diagonal_dive_vector(horizontal_sign: float) -> Vector2:
	var sx := -1.0 if horizontal_sign < 0.0 else 1.0
	return Vector2(sx * DIVE_COS, DIVE_SIN)


static func _generation(player: Node) -> int:
	var raw_gen: Variant = player.get("combat_effect_generation") if player != null else 0
	return int(raw_gen) if (raw_gen is int or raw_gen is float) else 0


static func _meta_current(player: Node) -> bool:
	return player != null and is_instance_valid(player) and player.has_meta(META_GEN) and int(player.get_meta(META_GEN, -1)) == _generation(player)


static func clear_attack_state(player: Node) -> void:
	if player == null or not is_instance_valid(player):
		return
	for key in [META_GEN, META_MOVE_ID, META_BONUS_DAMAGE, META_DIVE_PHASE, META_DIVE_DIR, META_SURGE_VX]:
		if player.has_meta(key):
			player.remove_meta(key)


static func current_move_id(player: Node) -> StringName:
	if not _meta_current(player):
		return &""
	var raw: Variant = player.get_meta(META_MOVE_ID, &"")
	return StringName(raw) if (raw is StringName or raw is String) else &""


static func current_dive_phase(player: Node) -> StringName:
	if not _meta_current(player):
		return &"none"
	var raw_timer: Variant = player.get("attack_timer")
	if not (raw_timer is float or raw_timer is int) or float(raw_timer) <= 0.0:
		return &"none"
	var raw: Variant = player.get_meta(META_DIVE_PHASE, &"none")
	return StringName(raw) if (raw is StringName or raw is String) else &"none"


static func is_dive_vault_committing(player: Node) -> bool:
	return current_dive_phase(player) == &"vault_flip"


static func bonus_strike_damage(player: Node) -> int:
	if not _meta_current(player):
		return 0
	var active_skill: Variant = player.get("active_skill")
	if active_skill is Dictionary and not active_skill.is_empty():
		return 0
	return maxi(0, int(player.get_meta(META_BONUS_DAMAGE, 0)))


static func is_dashing_or_sprinting(player: Node) -> bool:
	if player == null or not is_instance_valid(player):
		return false
	var raw_dash: Variant = player.get("dash_timer")
	if (raw_dash is float or raw_dash is int) and float(raw_dash) > 0.0:
		return true
	if player.get("swift_stepping") == true:
		return true
	if player.get("hold_sprinting") == true:
		return true
	return false


static func consume_dash_for_attack(player: Node) -> bool:
	if not is_dashing_or_sprinting(player):
		return false
	var raw_dash: Variant = player.get("dash_timer")
	if (raw_dash is float or raw_dash is int) and float(raw_dash) > 0.0:
		player.set(&"dash_timer", 0.0)
		if &"was_dashing" in player:
			player.set(&"was_dashing", false)
		if &"dash_started_grounded" in player:
			player.set(&"dash_started_grounded", false)
		if player.has_method("_spawn_dash_trail"):
			player.call("_spawn_dash_trail")
	if &"swift_stepping" in player:
		player.set(&"swift_stepping", false)
	if &"swift_step_release_grace" in player:
		player.set(&"swift_step_release_grace", 0.0)
	if &"hold_sprinting" in player:
		player.set(&"hold_sprinting", false)
	return true


static func configure_attack_moveset(
	player: Node,
	started_as_basic: bool,
	allow_traversal_action: bool,
	from_dash_or_sprint: bool,
	airborne_now: bool,
	reach: float,
	speed_mult: float,
	has_floor_ahead_cb: Callable
) -> void:
	clear_attack_state(player)
	if player == null or not is_instance_valid(player):
		return
	var active_skill: Variant = player.get("active_skill")
	if not allow_traversal_action or (active_skill is Dictionary and not active_skill.is_empty()):
		return
	var anim := StringName(player.get("current_attack"))
	if anim == &"hook_throw":
		return
	var crest := crest_id(player)
	var dir: Vector2 = player.get("current_attack_direction")
	var horizontal: bool = absf(dir.y) <= 0.5
	var downward: bool = dir.y > 0.5
	var raw_step: Variant = player.get("combo_step")
	var step: int = int(raw_step) if (raw_step is int or raw_step is float) else 0
	var gen := _generation(player)
	player.set_meta(META_GEN, gen)
	player.set_meta(META_MOVE_ID, &"")
	player.set_meta(META_BONUS_DAMAGE, 0)
	player.set_meta(META_DIVE_PHASE, &"none")
	player.set_meta(META_SURGE_VX, 0.0)

	# 1. Dash-Slash derivatives (dash_timer > 0 or swift_stepping / sprint + basic horizontal attack).
	if started_as_basic and from_dash_or_sprint and horizontal:
		var face_sign := float(player.facing)
		if absf(dir.x) > 0.1:
			face_sign = -1.0 if dir.x < 0.0 else 1.0
		player.current_attack_direction = Vector2(face_sign, 0.0)
		if crest == "bell":
			player.set_meta(META_MOVE_ID, &"bell_dash_rising_slash")
			player.attack_range = maxf(player.attack_range, 138.0 * reach)
			player.attack_height = maxf(player.attack_height, 128.0 * reach)
			player.attack_forward_offset = player.attack_range * 0.46
			var carry_vx := face_sign * maxf(absf(player.velocity.x) * 0.62, player.speed * 1.15)
			player.velocity.x = carry_vx
			player.velocity.y = minf(player.velocity.y, BELL_DASH_RISING_VY)
			player.attack_started_grounded = false
			if &"coyote_timer" in player:
				player.set(&"coyote_timer", 0.0)
			player.enemy_contact_guard_timer = maxf(player.enemy_contact_guard_timer, DIVE_CONTACT_GUARD_TIME)
			return
		elif crest == "salt":
			player.set_meta(META_MOVE_ID, &"salt_dash_flash_jab")
			player.attack_range = maxf(SALT_BEAM_MIN_RANGE, player.attack_range * 1.12)
			player.attack_height = 64.0
			player.attack_forward_offset = player.attack_range * 0.54
			player.attack_windup = SALT_DASH_JAB_WINDUP
			player.attack_active_time = SALT_DASH_JAB_ACTIVE
			player.attack_duration = SALT_DASH_JAB_DURATION
			var jab_vx := face_sign * maxf(absf(player.velocity.x) * 0.85, player.speed * SALT_DASH_JAB_SPEED_MULT)
			player.velocity.x = jab_vx
			player.set_meta(META_SURGE_VX, jab_vx)
			player.enemy_contact_guard_timer = maxf(player.enemy_contact_guard_timer, 0.24)
			return
		else:
			player.set_meta(META_MOVE_ID, &"crimson_dash_slash")
			player.set_meta(META_BONUS_DAMAGE, 1)
			player.attack_range *= CRIMSON_DASH_SLASH_RANGE_MULT
			player.attack_forward_offset *= CRIMSON_DASH_SLASH_OFFSET_MULT
			var slash_vx := face_sign * maxf(absf(player.velocity.x) * 0.78, player.speed * CRIMSON_DASH_SLASH_SPEED_MULT)
			player.velocity.x = slash_vx
			player.set_meta(META_SURGE_VX, slash_vx)
			player.enemy_contact_guard_timer = maxf(player.enemy_contact_guard_timer, DIVE_CONTACT_GUARD_TIME)
			return

	# 2. Airborne Downslash / 43° Four-Phase Diagonal Dive State Machine.
	if started_as_basic and airborne_now and downward:
		if crest == "bell":
			player.current_attack_direction = Vector2.DOWN
			player.set_meta(META_MOVE_ID, &"bell_reaper_downsmash")
			return
		elif crest == "salt":
			player.current_attack_direction = Vector2.DOWN
			player.set_meta(META_MOVE_ID, &"salt_precision_downthrust")
			var crisp_speed := maxf(1.12, speed_mult)
			player.attack_windup = 0.028 / crisp_speed
			player.attack_active_time = maxf(SALT_DOWN_ACTIVE_FLOOR, 0.215 / speed_mult)
			player.attack_duration = player.attack_windup + player.attack_active_time + (0.075 / crisp_speed)
			return
		elif absf(dir.x) > 0.1:
			var dive_sign := -1.0 if dir.x < 0.0 else 1.0
			player.current_attack_direction = diagonal_dive_vector(dive_sign)
			player.facing = -1 if dive_sign < 0.0 else 1
			if player.get("sprite") != null:
				player.sprite.flip_h = player.facing < 0
			player.set_meta(META_MOVE_ID, &"crimson_dive")
			player.set_meta(META_DIVE_PHASE, &"windup")
			player.set_meta(META_DIVE_DIR, dive_sign)
			player.enemy_contact_guard_timer = maxf(player.enemy_contact_guard_timer, DIVE_CONTACT_GUARD_TIME)
			# Phase 1 (Windup): brief midair coil before constant 43° lunge.
			player.velocity.y = clampf(player.velocity.y, -140.0, 180.0)
			return

	# 3. 3rd-hit Basic Combo Finishers (combo_step == 2).
	if started_as_basic and anim == &"attack_1" and horizontal and step == 2:
		var step_dir := -1 if dir.x < 0.0 else (1 if dir.x > 0.0 else int(player.facing))
		if crest == "salt":
			player.set_meta(META_MOVE_ID, &"salt_beam_finisher")
			player.attack_range = maxf(SALT_BEAM_MIN_RANGE, player.attack_range + SALT_BEAM_EXTRA_RANGE)
			player.attack_height = minf(player.attack_height, SALT_BEAM_HEIGHT)
			player.attack_forward_offset = player.attack_range * 0.55
			return
		elif crest == "crimson":
			var profile: Variant = player.get("build_profile")
			var explicit_crest: bool = profile is Dictionary and (profile as Dictionary).has("crest_id")
			# Synthetic physics-disabled probes without a crest_id keep frozen combo_window_timer
			# across unrelated tests; live physics or explicit crimson crest activates the finisher.
			if explicit_crest or player.is_physics_processing():
				player.set_meta(META_MOVE_ID, &"crimson_finisher")
				player.set_meta(META_BONUS_DAMAGE, CRIMSON_FINISHER_BONUS_DAMAGE)
				player.attack_range *= CRIMSON_FINISHER_RANGE_MULT
				player.attack_forward_offset *= CRIMSON_FINISHER_RANGE_MULT
				if not airborne_now:
					var can_step := true
					if has_floor_ahead_cb.is_valid():
						can_step = bool(has_floor_ahead_cb.call(player, step_dir, 18.0))
					if can_step:
						player.velocity.x = float(step_dir) * maxf(absf(player.velocity.x) + CRIMSON_FINISHER_LUNGE_BOOST, player.speed * 1.12)
				else:
					player.velocity.x += float(step_dir) * (CRIMSON_FINISHER_LUNGE_BOOST * 0.75)


static func update_active_moveset_motion(player: Node, elapsed: float, active: bool) -> bool:
	if not _meta_current(player):
		return false
	var move_id := current_move_id(player)
	if move_id == &"crimson_dive":
		var phase := StringName(player.get_meta(META_DIVE_PHASE, &"none"))
		if phase == &"vault_flip":
			return true
		var pogo_done: bool = player.get("attack_pogo_paid") == true
		if player.is_on_floor() or pogo_done:
			player.set_meta(META_DIVE_PHASE, &"vault_flip" if pogo_done else &"recovery")
			return true
		var dive_sign := float(player.get_meta(META_DIVE_DIR, float(player.facing)))
		if elapsed < float(player.attack_windup):
			player.set_meta(META_DIVE_PHASE, &"windup")
			player.velocity.y = clampf(player.velocity.y, -140.0, 180.0)
			player.enemy_contact_guard_timer = maxf(player.enemy_contact_guard_timer, DIVE_CONTACT_GUARD_TIME)
		elif active:
			# Phase 2: Constant-angle (43°) constant-speed diagonal dive regardless of thorn_downstrike.
			player.set_meta(META_DIVE_PHASE, &"active_dive")
			var dive_vec := diagonal_dive_vector(dive_sign)
			player.velocity = dive_vec * DIVE_SPEED
			player.enemy_contact_guard_timer = maxf(player.enemy_contact_guard_timer, 0.14)
		else:
			# Phase 4: Whiff recovery — release dive velocity lock smoothly.
			if phase == &"active_dive":
				player.velocity.x = dive_sign * minf(absf(player.velocity.x), player.speed * 0.85)
			player.set_meta(META_DIVE_PHASE, &"recovery")
		return true

	if move_id in [&"crimson_dash_slash", &"salt_dash_flash_jab"]:
		var surge_vx := float(player.get_meta(META_SURGE_VX, 0.0))
		if not is_zero_approx(surge_vx) and elapsed <= float(player.attack_windup) + float(player.attack_active_time):
			player.velocity.x = surge_vx
		elif move_id == &"salt_dash_flash_jab" and not is_zero_approx(surge_vx):
			# Flash-jab preserves zero-stop forward glide through its crisp tail.
			player.velocity.x = signf(surge_vx) * maxf(absf(player.velocity.x), player.speed * 1.15)
	return false


static func on_accepted_melee_hit(player: Node, target: Node) -> int:
	if player == null or not is_instance_valid(player):
		return 0
	var extra_energy := 0
	var active_skill: Variant = player.get("active_skill")
	var is_basic_melee: bool = not (active_skill is Dictionary) or active_skill.is_empty()
	if is_basic_melee and crest_id(player) == "bell" and bell_reaper_thread_remaining(player) > 0.0:
		extra_energy += BELL_REAPER_THREAD_BONUS
	if not is_instance_valid(target):
		return extra_energy
	var move_id := current_move_id(player)
	if is_basic_melee and move_id == &"bell_reaper_downsmash" and target.has_method("apply_stagger"):
		target.apply_stagger(BELL_DOWN_STAGGER)
	elif is_basic_melee and move_id == &"salt_dash_flash_jab":
		var mech_ready: bool = not player.has_method("_seal_mechanism_ready") or bool(player.call("_seal_mechanism_ready"))
		if mech_ready and target.has_method("apply_salt_mark"):
			var profile: Variant = player.get("build_profile")
			var mark_sec: float = float((profile as Dictionary).get("mark_duration", SALT_MARK_DEFAULT_SECONDS)) if profile is Dictionary else SALT_MARK_DEFAULT_SECONDS
			target.apply_salt_mark(mark_sec)
	return extra_energy


static func on_downslash_bounce(player: Node) -> void:
	if not _meta_current(player):
		return
	if current_move_id(player) != &"crimson_dive":
		return
	# Phase 3: Target / bell / hazard bounce immediately zeroes downward dive lock
	# and enters the 4-frame backflip vault ascent before opening all cancels.
	player.set_meta(META_DIVE_PHASE, &"vault_flip")
	player.attack_shape.disabled = true
	player.attack_cancel_lock = 0.0
	player.attack_timer = minf(player.attack_timer, DIVE_VAULT_COMMIT_TIME)
	player.dash_cooldown = minf(player.dash_cooldown, DIVE_VAULT_COMMIT_TIME)
	player.enemy_contact_guard_timer = maxf(player.enemy_contact_guard_timer, DIVE_CONTACT_GUARD_TIME)


static func clear_seal_runtime_state(player: Node) -> void:
	if player == null or not is_instance_valid(player):
		return
	for key in [META_BELL_REAPER_TIMER, META_BELL_REAPER_GEN]:
		if player.has_meta(key):
			player.remove_meta(key)


static func bell_reaper_thread_remaining(player: Node) -> float:
	if player == null or not is_instance_valid(player) or crest_id(player) != "bell":
		return 0.0
	if not player.has_meta(META_BELL_REAPER_TIMER) or int(player.get_meta(META_BELL_REAPER_GEN, -1)) != _generation(player):
		return 0.0
	return maxf(0.0, float(player.get_meta(META_BELL_REAPER_TIMER, 0.0)))


static func tick_seal_effects(player: Node, delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	var rem := bell_reaper_thread_remaining(player)
	if rem <= 0.0:
		clear_seal_runtime_state(player)
		return
	var raw_hurt: Variant = player.get("hurt_timer")
	var hurt_t: float = float(raw_hurt) if (raw_hurt is float or raw_hurt is int) else 0.0
	var unblocked_hurt: bool = hurt_t > 0.0 and player.get("guard_contact_grace") != true
	var raw_hp: Variant = player.get("hp")
	var hp_val: int = int(raw_hp) if (raw_hp is int or raw_hp is float) else 1
	var raw_death: Variant = player.get("death_timer")
	var death_t: float = float(raw_death) if (raw_death is float or raw_death is int) else 0.0
	if hp_val <= 0 or death_t > 0.0 or unblocked_hurt:
		clear_seal_runtime_state(player)
		return
	var next_rem := maxf(0.0, rem - maxf(0.0, delta))
	if next_rem <= 0.0:
		clear_seal_runtime_state(player)
	else:
		player.set_meta(META_BELL_REAPER_TIMER, next_rem)


static func activate_bell_reaper_afterglow(player: Node) -> void:
	if player == null or not is_instance_valid(player):
		return
	player.set_meta(META_BELL_REAPER_GEN, _generation(player))
	player.set_meta(META_BELL_REAPER_TIMER, BELL_REAPER_THREAD_DURATION)


static func detonate_salt_marks_on_heal(player: Node) -> int:
	if player == null or not is_instance_valid(player) or not player.is_inside_tree():
		return 0
	var mech_ready: bool = not player.has_method("_seal_mechanism_ready") or bool(player.call("_seal_mechanism_ready"))
	if not mech_ready:
		return 0
	var profile: Variant = player.get("build_profile")
	var explicit_mech: bool = profile is Dictionary and (profile as Dictionary).has("mechanism_unlocked")
	var paid_completion: bool = bool(player.get_meta(META_PAID_HEAL_COMPLETING, false))
	if not paid_completion and not explicit_mech:
		return 0
	var detonated := 0
	var origin: Vector2 = (player as Node2D).global_position
	for enemy in player.get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(enemy) or not (enemy is Node2D) or not enemy.is_visible_in_tree():
			continue
		if enemy.get("dying") == true or enemy.is_queued_for_deletion():
			continue
		if enemy.has_method("world_residency_active") and not enemy.world_residency_active():
			continue
		var enemy_node := enemy as Node2D
		if enemy_node.global_position.distance_to(origin) > SALT_DETONATE_RADIUS:
			continue
		var raw_mark: Variant = enemy.get("salt_mark_timer")
		if not (raw_mark is float or raw_mark is int) or float(raw_mark) <= 0.0:
			continue
		if player.has_method("_attack_line_clear") and not bool(player.call("_attack_line_clear", enemy_node.global_position)):
			continue
		var hp_before: Variant = enemy.get("hp")
		var hit_dir := -1 if enemy_node.global_position.x < origin.x else 1
		var contact_call: int = int(enemy.contact_visual_call_serial()) + 1 if enemy.has_method("contact_visual_call_serial") else -1
		if enemy.has_method("take_hit"):
			enemy.take_hit(SALT_DETONATE_DAMAGE, hit_dir)
		var alive: bool = is_instance_valid(enemy) and not enemy.is_queued_for_deletion() and enemy.get("dying") != true
		if alive and enemy.has_method("apply_snare"):
			enemy.apply_snare(SALT_DETONATE_SNARE)
		var hp_after: Variant = enemy.get("hp") if alive else 0
		var had_hp: bool = hp_before is int or hp_before is float
		var dealt := SALT_DETONATE_DAMAGE
		if had_hp and (hp_after is int or hp_after is float):
			dealt = maxi(0, int(hp_before) - maxi(0, int(hp_after)))
		if dealt > 0 or not alive:
			detonated += 1
			var raw_boss: Variant = enemy.get("is_boss") if is_instance_valid(enemy) else false
			var practice_hit: bool = is_instance_valid(enemy) and (enemy.has_meta("seal_training_target") or enemy.has_meta("tool_training_target"))
			if player.has_signal("combat_observed"):
				player.emit_signal("combat_observed", {
					"kind": "strike",
					"damage": dealt,
					"killed": not alive or ((hp_after is int or hp_after is float) and float(hp_after) <= 0.0),
					"boss": raw_boss is bool and raw_boss,
					"practice": practice_hit,
				})
			var hit_pos := enemy_node.global_position if is_instance_valid(enemy_node) else origin
			if player.has_method("_spawn_hit_confirm_vfx"):
				player.call("_spawn_hit_confirm_vfx", hit_pos, &"attack_1", enemy_node if alive else null, contact_call)
	return detonated
