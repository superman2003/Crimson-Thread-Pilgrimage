extends RefCounted
## Moved out of player_controller.gd: sampling and consuming buffered action input (100ms wall-clock via Time.get_ticks_usec()),
## attack recovery cancels, dashing and thread balance.
## All newly accessed player properties use defensive player.get(...) guards for lightweight probes.

const STREAM_SOURCE := preload("res://scripts/audio_stream_source.gd")
const PLAYER_SEALS := preload("res://scripts/player_seals.gd")
const CREST_MOVESETS := preload("res://scripts/player_crest_movesets.gd")

const BUFFER_WINDOW_USEC := 100_000
const RECOVERY_HANDOFF_MARGIN_USEC := 34_000
const META_DEADLINE_USEC := &"_action_buffer_deadline_usec"
const META_LAST_SAMPLE_USEC := &"_action_buffer_last_sample_usec"
const META_OWNED_TIMER := &"_action_buffer_owned_timer"


## A press used to close PauseMenu can still own the next physics edge,
## despite its held state being released. Ignore only that exact event.
static func just_pressed_for_gameplay(player: Node, action: StringName) -> bool:
	if not Input.is_action_just_pressed(action):
		return false
	var ancestor: Node = player.get_parent() if is_instance_valid(player) else null
	while ancestor != null:
		if ancestor.has_meta(&"pause_resume_input_event"):
			var event := ancestor.get_meta(&"pause_resume_input_event") as InputEvent
			return event == null or not Input.is_action_just_pressed_by_event(action, event)
		ancestor = ancestor.get_parent()
	return true


static func _fget(player: Node, prop: StringName, fallback: float = 0.0) -> float:
	if player == null:
		return fallback
	var raw: Variant = player.get(prop)
	return float(raw) if (raw is float or raw is int) else fallback


static func _iget(player: Node, prop: StringName, fallback: int = 0) -> int:
	if player == null:
		return fallback
	var raw: Variant = player.get(prop)
	return int(raw) if (raw is int or raw is float) else fallback


static func _bget(player: Node, prop: StringName, fallback: bool = false) -> bool:
	if player == null:
		return fallback
	var raw: Variant = player.get(prop)
	return bool(raw) if raw is bool else fallback


static func _snget(player: Node, prop: StringName, fallback: StringName = &"") -> StringName:
	if player == null:
		return fallback
	var raw: Variant = player.get(prop)
	return StringName(raw) if (raw is StringName or raw is String) else fallback


static func _dget(player: Node, prop: StringName) -> Dictionary:
	if player == null:
		return {}
	var raw: Variant = player.get(prop)
	return raw if raw is Dictionary else {}


static func buffer_deadline_usec(player: Node) -> int:
	if player == null or not is_instance_valid(player) or not player.has_meta(META_DEADLINE_USEC):
		return 0
	return int(player.get_meta(META_DEADLINE_USEC, 0))


static func _set_wallclock_buffer(player: Node, seconds: float) -> void:
	var clamped := maxf(0.0, seconds)
	var now_usec: int = Time.get_ticks_usec()
	var dur_usec: int = int(round(clamped * 1_000_000.0))
	if &"action_buffer_timer" in player:
		player.set(&"action_buffer_timer", clamped)
	player.set_meta(META_DEADLINE_USEC, now_usec + dur_usec)
	player.set_meta(META_LAST_SAMPLE_USEC, now_usec)
	player.set_meta(META_OWNED_TIMER, clamped)


static func play_attack_swing_sfx(player: Node) -> void:
	var variant_keys := ["attack_v1", "attack_v2", "attack_v3"]
	var sample_idx := _iget(player, &"attack_sample_index", 0)
	var key: String = variant_keys[posmod(sample_idx, variant_keys.size())]
	if &"attack_sample_index" in player:
		player.set(&"attack_sample_index", (sample_idx + 1) % variant_keys.size())
	var sfx_table := _dget(player, &"SFX")
	if not STREAM_SOURCE.exists(String(sfx_table.get(key, ""))):
		key = "attack"
	var step := _iget(player, &"combo_step", 0)
	var semitone_mult := pow(2.0, float(step) / 12.0)
	if &"last_attack_pitch_mult" in player:
		player.set(&"last_attack_pitch_mult", semitone_mult)
	if player != null and player.has_method("_play_sfx"):
		player._play_sfx(key, -5.0, semitone_mult * randf_range(0.97, 1.03), "player_attack")


static func clear_action_buffer(player: Node) -> void:
	if player == null:
		return
	if &"buffered_action" in player:
		player.set(&"buffered_action", &"")
	if &"action_buffer_timer" in player:
		player.set(&"action_buffer_timer", 0.0)
	if &"buffered_direction" in player:
		player.set(&"buffered_direction", Vector2.ZERO)
	for key in [META_DEADLINE_USEC, META_LAST_SAMPLE_USEC, META_OWNED_TIMER]:
		if player.has_meta(key):
			player.remove_meta(key)


static func _tick_wallclock_buffer(player: Node, delta: float) -> void:
	var cur_action := _snget(player, &"buffered_action", &"")
	if cur_action == &"":
		if _fget(player, &"action_buffer_timer", 0.0) > 0.0:
			clear_action_buffer(player)
		return
	var cur_timer := _fget(player, &"action_buffer_timer", 0.0)
	var now_usec: int = Time.get_ticks_usec()
	if not player.has_meta(META_DEADLINE_USEC) or absf(cur_timer - float(player.get_meta(META_OWNED_TIMER, -999.0))) > 0.0005:
		player.set_meta(META_DEADLINE_USEC, now_usec + int(round(maxf(0.0, cur_timer) * 1_000_000.0)))
		player.set_meta(META_LAST_SAMPLE_USEC, now_usec)
		player.set_meta(META_OWNED_TIMER, cur_timer)
	var deadline_usec := int(player.get_meta(META_DEADLINE_USEC, now_usec))
	var last_usec := int(player.get_meta(META_LAST_SAMPLE_USEC, now_usec))
	var wall_dt_usec := maxi(0, now_usec - last_usec)
	var scale := clampf(Engine.time_scale, 0.0001, 100.0) if Engine.time_scale > 0.0 else 1.0
	var in_hitstop := Engine.time_scale > 0.0 and Engine.time_scale < 0.99
	if in_hitstop and player.is_physics_processing():
		var base_win_usec := maxi(BUFFER_WINDOW_USEC, int(round(_fget(player, &"action_buffer_time", 0.10) * 1_000_000.0)))
		var attack_t := _fget(player, &"attack_timer", 0.0)
		var hold_across_hitstop := _fget(player, &"attack_cancel_lock", 0.0) > 0.0 \
			or _fget(player, &"dash_timer", 0.0) > 0.0 \
			or _bget(player, &"confirmed_basic_wound", false) \
			or _bget(player, &"attack_hit_confirmed", false) \
			or (attack_t > 0.0 and attack_t <= 0.30) \
			or cur_action in [&"skill_1", &"heal"]
		if hold_across_hitstop:
			var post_freeze_need_usec := maxi(base_win_usec, int(round((attack_t + 0.04) * 1_000_000.0)))
			deadline_usec = maxi(deadline_usec, now_usec + post_freeze_need_usec)
			var rem_sec := maxf(0.0, float(deadline_usec - now_usec) / 1_000_000.0)
			player.set_meta(META_DEADLINE_USEC, deadline_usec)
			player.set_meta(META_LAST_SAMPLE_USEC, now_usec)
			player.set_meta(META_OWNED_TIMER, rem_sec)
			player.set(&"action_buffer_timer", rem_sec)
			return
		var unscaled_dt_usec := int(round((maxf(0.0, delta) / scale) * 1_000_000.0))
		var step_usec := maxi(wall_dt_usec, unscaled_dt_usec)
		var rem_early_usec := maxi(0, (deadline_usec - last_usec) - step_usec)
		var rem_early_sec := float(rem_early_usec) / 1_000_000.0
		player.set_meta(META_DEADLINE_USEC, now_usec + rem_early_usec)
		player.set_meta(META_LAST_SAMPLE_USEC, now_usec)
		player.set_meta(META_OWNED_TIMER, rem_early_sec)
		player.set(&"action_buffer_timer", rem_early_sec)
		if rem_early_usec <= 0 or now_usec >= int(player.get_meta(META_DEADLINE_USEC, 0)):
			if player.has_method("_clear_action_buffer"):
				player._clear_action_buffer()
			else:
				clear_action_buffer(player)
		return
	var sim_dt_usec := int(round(maxf(0.0, delta) * 1_000_000.0))
	var next_rem_usec := maxi(0, int(round(maxf(0.0, cur_timer) * 1_000_000.0)) - sim_dt_usec)
	var next_timer := float(next_rem_usec) / 1_000_000.0
	player.set(&"action_buffer_timer", next_timer)
	player.set_meta(META_DEADLINE_USEC, now_usec + next_rem_usec)
	player.set_meta(META_LAST_SAMPLE_USEC, now_usec)
	player.set_meta(META_OWNED_TIMER, next_timer)
	if next_rem_usec <= 0:
		if player.has_method("_clear_action_buffer"):
			player._clear_action_buffer()
		else:
			clear_action_buffer(player)


static func sample_action_input(player: Node, delta: float) -> void:
	if player == null:
		return
	_tick_wallclock_buffer(player, delta)
	# Latest command replaces the pending command; holding never repeats it.
	# Preserve the existing dash priority when both buttons arrive in one tick.
	var resumed: bool = player.has_method("_just_resumed_from_pause") and bool(player.call("_just_resumed_from_pause"))
	var action: StringName = &""
	if not resumed and just_pressed_for_gameplay(player, &"dash") and _bget(player, &"dash_unlocked", false):
		action = &"dash"
	elif not resumed and Input.is_action_just_pressed("bell_guard") and _bget(player, &"bell_guard_unlocked", false):
		action = &"bell_guard"
	elif Input.is_action_just_pressed("attack"):
		action = &"attack"
	elif Input.is_action_just_pressed("hook"):
		# C01: a hook pressed during a swing, its owed recovery or a dash waits
		# like the nail does instead of being dropped.
		action = &"hook"
	elif not resumed and Input.is_action_just_pressed("skill_1") and _can_queue_skill(player):
		action = &"skill_1"
	elif not resumed and just_pressed_for_gameplay(player, &"heal") and _can_queue_heal(player):
		action = &"heal"
	if action == &"":
		return
	var base_window := _fget(player, &"action_buffer_time", float(BUFFER_WINDOW_USEC) / 1_000_000.0)
	var window_sec := base_window
	var active_skill := _dget(player, &"active_skill")
	# A cleave ends after input consumption. Keep a qualifying basic press
	# through that first legal sample, accounting for rounded timer steps.
	if action == &"attack" and String(active_skill.get("id", "")) == "cleave" and delta > 0.0 and Engine.time_scale == 1.0:
		var remaining := _fget(player, &"attack_timer")
		var elapsed := _fget(player, &"attack_duration") - remaining
		if remaining > 0.0 and remaining <= base_window and elapsed > _fget(player, &"attack_windup") + _fget(player, &"attack_active_time"):
			var ticks := ceili(remaining / delta)
			var step_usec := roundi(delta * 1_000_000.0)
			window_sec = maxf(window_sec, float(ticks * step_usec + 1) / 1_000_000.0)
	# A late skill-recovery dash should survive until the first legal tick.
	# Do not cut the skill or extend early presses, cooldowns, or basic attacks.
	if action == &"dash" and base_window > 0.0 and not active_skill.is_empty():
		var remaining := _fget(player, &"attack_timer", 0.0)
		var attack_dur := _fget(player, &"attack_duration", 0.0)
		var windup := _fget(player, &"attack_windup", 0.0)
		var active_t := _fget(player, &"attack_active_time", 0.0)
		var in_recovery: bool = attack_dur - remaining > windup + active_t
		var ward_contact: bool = _bget(player, &"guard_contact_grace", false) and _fget(player, &"hurt_timer", 0.0) > 0.0 and String(active_skill.get("kind", "")) == "defense"
		var action_lock := maxf(remaining, _fget(player, &"hurt_timer", 0.0)) if ward_contact else remaining
		if (in_recovery or ward_contact) and action_lock > 0.0 and action_lock <= base_window + 0.04:
			var margin := maxf(float(RECOVERY_HANDOFF_MARGIN_USEC) / 1_000_000.0, 2.0 * maxf(0.0, delta))
			window_sec = maxf(window_sec, action_lock + margin)
	if action == &"skill_1":
		var hold_after := maxf(
			_fget(player, &"attack_timer", 0.0),
			maxf(_fget(player, &"dash_timer", 0.0), _fget(player, &"attack_cancel_lock", 0.0))
		)
		if hold_after > 0.0:
			window_sec = maxf(window_sec, hold_after + maxf(0.05, 2.0 * maxf(0.0, delta)))
		player.set(&"buffered_direction", Vector2.ZERO)
	elif action == &"heal":
		player.set(&"buffered_direction", Vector2.ZERO)
	elif action == &"attack":
		var atk_dir: Vector2 = player._read_attack_direction() if player.has_method("_read_attack_direction") else Vector2(float(_iget(player, &"facing", 1)), 0.0)
		player.set(&"buffered_direction", atk_dir)
	else:
		var axis: float = float(player._move_axis()) if player.has_method("_move_axis") else 0.0
		var face_dir := float(_iget(player, &"facing", 1))
		player.set(&"buffered_direction", Vector2(signf(axis) if absf(axis) > 0.1 else face_dir, 0.0))
	player.set(&"buffered_action", action)
	_set_wallclock_buffer(player, window_sec)


static func _can_queue_skill(player: Node) -> bool:
	var base_window := _fget(player, &"action_buffer_time", 0.10)
	if base_window <= 0.0 or not _dget(player, &"active_skill").is_empty() \
			or _fget(player, &"skill_cooldown", 0.0) > 0.0 or _fget(player, &"hurt_timer", 0.0) > 0.0 \
			or _fget(player, &"death_timer", 0.0) > 0.0:
		return false
	var attack_t := _fget(player, &"attack_timer", 0.0)
	var dash_t := _fget(player, &"dash_timer", 0.0)
	var cancel_lock := _fget(player, &"attack_cancel_lock", 0.0)
	var on_floor := bool(player.is_on_floor()) if player.has_method("is_on_floor") else true
	var landed_wound := _bget(player, &"confirmed_basic_wound", false) and attack_t > 0.0
	var whiff_recovery := attack_t > 0.0 and player.has_method("_attack_recovery_cancelable") and bool(player.call("_attack_recovery_cancelable"))
	var dash_tail := dash_t > 0.0 and dash_t <= base_window + 0.06
	var airborne_queue := not on_floor
	var owed_lock := cancel_lock > 0.0
	if not (landed_wound or whiff_recovery or dash_tail or airborne_queue or owed_lock):
		return false
	# Preview without spending thread or starting a cooldown. An impossible
	# cast must not take the pending slot away from an attack or hook.
	var skill := _dget(player, &"selected_skill")
	var build_sys: Variant = player.get("build_system")
	if build_sys != null and build_sys.has_method("try_cast"):
		skill = build_sys.selected_skill()
		if skill.is_empty() or float(skill.get("cooldown_remaining", 0.0)) > 0.0:
			return false
	if String(skill.get("id", "")) == "shockwave" and not on_floor:
		return false
	var cost := int(skill.get("energy_cost", _iget(player, &"skill_energy_cost", 30)))
	return _iget(player, &"energy", 0) >= cost


static func _can_queue_landed_skill(player: Node) -> bool:
	return _can_queue_skill(player)


static func _can_queue_heal(player: Node) -> bool:
	if _fget(player, &"action_buffer_time", 0.10) <= 0.0:
		return false
	if _fget(player, &"heal_timer", 0.0) > 0.0 or _fget(player, &"death_timer", 0.0) > 0.0:
		return false
	var hp := _iget(player, &"hp", 1)
	var max_hp := _iget(player, &"max_hp", 1)
	if hp <= 0 or hp >= max_hp:
		return false
	var energy := _iget(player, &"energy", 0)
	var heal_cost := _iget(player, &"heal_energy_cost", 60)
	return energy >= heal_cost


static func consume_action_input(player: Node, action: StringName) -> bool:
	if player == null:
		return false
	var pending := _snget(player, &"buffered_action", &"")
	# player_controller calls consume_action_input(self, &"attack") right after the
	# immediate Input.is_action_just_pressed("heal") check; service pending &"heal" here too.
	if action == &"attack" and pending == &"heal":
		return consume_action_input(player, &"heal")
	if pending != action:
		return false
	if action == &"heal":
		if not player.has_method("get_heal_readiness") or not player.has_method("_try_heal"):
			return false
		var readiness: Variant = player.call("get_heal_readiness")
		if not (readiness is Dictionary) or not bool(readiness.get("available", false)):
			return false
		if player.has_method("_clear_action_buffer"):
			player._clear_action_buffer()
		else:
			clear_action_buffer(player)
		return bool(player.call("_try_heal"))
	var dash := action == &"dash"
	var guard := action == &"bell_guard"
	var cancel_lock := _fget(player, &"attack_cancel_lock", 0.0)
	var can_cancel_swing := can_cancel_attack_for(player, action)
	var allow_guard_grace := action in [&"attack", &"hook", &"skill_1", &"dash"]
	var allow_early_hurt := action in [&"attack", &"dash"]
	var allow_dash_cut := action == &"attack" and cancel_lock <= 0.0 and _fget(player, &"attack_timer", 0.0) <= 0.0
	if not dash and not guard and cancel_lock > 0.0:
		# Buffered attack, hook, or skill_1 waits out owed C01 recovery instead of
		# being dropped or cutting cadence early.
		var needed := maxf(_fget(player, &"action_buffer_timer", 0.0), cancel_lock + 0.05)
		_set_wallclock_buffer(player, needed)
	if not can_start_action(player, dash, false, allow_guard_grace, allow_early_hurt, can_cancel_swing, allow_dash_cut):
		return false
	if dash and (not _bget(player, &"dash_unlocked", false) or _fget(player, &"dash_cooldown", 0.0) > 0.0):
		return false
	if guard and (not _bget(player, &"bell_guard_unlocked", false) or _fget(player, &"guard_cooldown", 0.0) > 0.0 or _iget(player, &"energy", 0) < 8):
		return false
	if not dash and not guard and cancel_lock > 0.0:
		return false
	var raw_dir: Variant = player.get("buffered_direction")
	var direction: Vector2 = raw_dir if raw_dir is Vector2 else Vector2.ZERO
	# Consume before any signal/callback can re-enter action handling.
	if player.has_method("_clear_action_buffer"):
		player._clear_action_buffer()
	else:
		clear_action_buffer(player)
	if absf(direction.x) > 0.1:
		var next_face := -1 if direction.x < 0.0 else 1
		player.set(&"facing", next_face)
		if player.get("sprite") != null:
			player.sprite.flip_h = next_face < 0
		if player.has_method("_sync_attack_hitbox"):
			player._sync_attack_hitbox()
	if allow_guard_grace and player.has_method("_release_guard_contact_grace"):
		player._release_guard_contact_grace()
	if action == &"skill_1":
		player._try_skill_burst()
	elif action == &"attack":
		player._start_attack(&"attack_1", true, direction)
	elif action == &"hook":
		if not player._try_start_grapple():
			player._start_attack(&"hook_throw")
	elif guard:
		cancel_attack_recovery(player)
		player._try_guard()
	else:
		cancel_attack_recovery(player)
		player._start_dash()
	return true


static func can_cancel_attack_for(player: Node, action: StringName) -> bool:
	var attack_t := _fget(player, &"attack_timer", 0.0)
	if attack_t <= 0.0:
		return true
	if player.has_method("_attack_recovery_cancelable") and bool(player.call("_attack_recovery_cancelable")):
		return action in [&"dash", &"bell_guard", &"jump"]
	var cur_atk := _snget(player, &"current_attack", &"")
	if _dget(player, &"active_skill").is_empty() and cur_atk in [&"attack_1", &"attack_2"]:
		if _bget(player, &"attack_pogo_paid", false) and action in [&"dash", &"jump"]:
			return true
		if _bget(player, &"attack_hit_confirmed", false) and action in [&"dash", &"bell_guard"]:
			var dur := _fget(player, &"attack_duration", 0.0)
			var windup := _fget(player, &"attack_windup", 0.0)
			var active_t := _fget(player, &"attack_active_time", 0.0)
			return dur - attack_t >= windup + active_t * 0.65
	return false


static func attack_recovery_cancelable(player: Node) -> bool:
	var attack_t := _fget(player, &"attack_timer", 0.0)
	if attack_t <= 0.0:
		return false
	var active_skill := _dget(player, &"active_skill")
	var is_tool := String(active_skill.get("kind", "")) == "tool"
	var cur_atk := _snget(player, &"current_attack", &"")
	if not is_tool and (not active_skill.is_empty() or cur_atk not in [&"attack_1", &"attack_2", &"hook_throw"]):
		return false
	return _fget(player, &"attack_duration", 0.0) - attack_t > _fget(player, &"attack_windup", 0.0) + _fget(player, &"attack_active_time", 0.0)


static func cancel_attack_recovery(player: Node) -> void:
	var attack_t := _fget(player, &"attack_timer", 0.0)
	if attack_t <= 0.0:
		return
	if _bget(player, &"bell_pressure_hit_confirmed", false):
		player.set(&"bell_pressure", 0)
		player.set(&"bell_pressure_hit_confirmed", false)
		PLAYER_SEALS.sync_aura(player, false)
	if &"attack_bell_pressure_spent" in player:
		player.set(&"attack_bell_pressure_spent", 0)
	var pogo_dive_vault := CREST_MOVESETS.current_move_id(player) == &"crimson_dive" and _bget(player, &"attack_pogo_paid", false)
	player.set(&"attack_cancel_lock", 0.0 if pogo_dive_vault else attack_t)
	player.set(&"recovery_cancel_count", _iget(player, &"recovery_cancel_count", 0) + 1)
	player.set(&"attack_timer", 0.0)
	if player.get("attack_shape") != null:
		player.attack_shape.disabled = true
	_dget(player, &"active_skill").clear()
	if &"skill_effect_started" in player:
		player.set(&"skill_effect_started", false)
	if &"traversal_downstrike_active" in player:
		player.set(&"traversal_downstrike_active", false)
	if &"run_attack_pose" in player:
		player.set(&"run_attack_pose", false)
	if &"attack_pogo_paid" in player:
		player.set(&"attack_pogo_paid", false)
	if &"attack_hit_confirmed" in player:
		player.set(&"attack_hit_confirmed", false)
	CREST_MOVESETS.clear_attack_state(player)


static func start_dash(player: Node) -> void:
	player._release_guard_contact_grace()
	player._clear_action_buffer()
	player._stop_grapple()
	if &"ledge_mantle_timer" in player:
		player.set(&"ledge_mantle_timer", 0.0)
	if &"mantle_air_armed" in player:
		player.set(&"mantle_air_armed", true)
	if &"min_air_feet_y" in player:
		player.set(&"min_air_feet_y", player.global_position.y)
	if &"dash_started_grounded" in player:
		player.set(&"dash_started_grounded", player.is_on_floor())
	if &"swift_stepping" in player:
		player.set(&"swift_stepping", false)
	if &"swift_step_air_grace" in player:
		player.set(&"swift_step_air_grace", 0.0)
	if &"swift_jump_active" in player:
		player.set(&"swift_jump_active", false)
	player.dash_timer = player.dash_time
	player.dash_cooldown = player.dash_cooldown_time
	player.velocity.y = 0.0
	player.velocity.x = player.dash_speed * player.facing
	player.dash_ghost_tick = 0
	player.dash_start_position = player.global_position
	player._sync_attack_hitbox()
	player.ability_action.emit("thread_dash", player.global_position, Vector2(player.facing, 0))
	if player.feel != null:
		player._add_trauma(0.08)
	player._play(&"dash")
	player._play_sfx("dash", -7.0)


static func can_start_action(player: Node, allow_grapple: bool = false, allow_recovery_cancel: bool = false, allow_guard_grace_cancel: bool = false, allow_early_hurt_recovery: bool = false, attack_open_override: bool = false, allow_dash_cut: bool = false) -> bool:
	if player == null:
		return false
	if player.get_parent() != null and player.get_parent().has_method("_walking_world_passage") and player.get_parent()._walking_world_passage():
		return false
	var early_hurt_time := _fget(player, &"EARLY_HURT_RECOVERY_TIME", 0.15)
	var mantle_t := _fget(player, &"ledge_mantle_timer", 0.0)
	var hurt_t := _fget(player, &"hurt_timer", 0.0)
	var guard_grace := _bget(player, &"guard_contact_grace", false)
	var guard_cancelable := _bget(player, &"guard_grace_cancelable", false)
	var hurt_clear: bool = hurt_t <= 0.0 \
		or (allow_guard_grace_cancel and guard_grace and guard_cancelable) \
		or (allow_early_hurt_recovery and hurt_t <= early_hurt_time and not guard_grace)
	var attack_t := _fget(player, &"attack_timer", 0.0)
	var attack_clear: bool = attack_t <= 0.0 or attack_open_override or (allow_recovery_cancel and player.has_method("_attack_recovery_cancelable") and bool(player.call("_attack_recovery_cancelable")))
	var dash_clear: bool = allow_dash_cut or _fget(player, &"dash_timer", 0.0) <= 0.0
	return _fget(player, &"death_timer", 0.0) <= 0.0 and hurt_clear and attack_clear and dash_clear and mantle_t <= 0.0 \
		and (allow_grapple or _fget(player, &"grapple_timer", 0.0) <= 0.0) \
		and _fget(player, &"heal_timer", 0.0) <= 0.0 and _fget(player, &"guard_timer", 0.0) <= 0.0 \
		and not _bget(player, &"phase_active", false) and not _bget(player, &"ui_input_locked", false)


static func apply_thread_balance(player: Node, next_energy: int, next_practice: int) -> void:
	var before := _iget(player, &"energy", 0)
	var max_e := _iget(player, &"max_energy", 100)
	var clamped_e := clampi(next_energy, 0, max_e)
	var clamped_p := clampi(next_practice, 0, clamped_e)
	player.set(&"energy", clamped_e)
	player.set(&"practice_energy", clamped_p)
	if clamped_e != before and player.has_signal("energy_changed"):
		player.emit_signal("energy_changed", clamped_e, max_e)
