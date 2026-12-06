extends RefCounted
## Sampling and consuming buffered action input, attack recovery cancels, dashing and thread balance.
## Moved out of player_controller.gd unchanged in behaviour; it keeps one-line
## methods of the same names, so callers and validations are unaffected.

const STREAM_SOURCE := preload("res://scripts/audio_stream_source.gd")
const PLAYER_SEALS := preload("res://scripts/player_seals.gd")

static func play_attack_swing_sfx(player: Node) -> void:
    var variant_keys := ["attack_v1", "attack_v2", "attack_v3"]
    var key: String = variant_keys[player.attack_sample_index % variant_keys.size()]
    player.attack_sample_index = (player.attack_sample_index + 1) % variant_keys.size()
    if not STREAM_SOURCE.exists(String(player.SFX.get(key, ""))):
        key = "attack"
    var raw_step: Variant = player.get("combo_step")
    var step: int = int(raw_step) if (raw_step is int or raw_step is float) else 0
    var semitone_mult := pow(2.0, float(step) / 12.0)
    if &"last_attack_pitch_mult" in player:
        player.set(&"last_attack_pitch_mult", semitone_mult)
    player._play_sfx(key, -5.0, semitone_mult * randf_range(0.97, 1.03), "player_attack")


static func clear_action_buffer(player: Node) -> void:
    player.buffered_action = &""
    player.action_buffer_timer = 0.0
    player.buffered_direction = Vector2.ZERO


static func sample_action_input(player: Node, delta: float) -> void:
    player.action_buffer_timer = maxf(0.0, player.action_buffer_timer - delta)
    if player.action_buffer_timer <= 0.0:
        player._clear_action_buffer()
    # Latest command replaces the pending command; holding never repeats it.
    # Preserve the existing dash priority when both buttons arrive in one tick.
    var resumed: bool = player.has_method("_just_resumed_from_pause") and bool(player.call("_just_resumed_from_pause"))
    var action: StringName = &""
    if not resumed and Input.is_action_just_pressed("dash") and player.dash_unlocked:
        action = &"dash"
    elif not resumed and Input.is_action_just_pressed("bell_guard") and player.bell_guard_unlocked:
        action = &"bell_guard"
    elif Input.is_action_just_pressed("attack"):
        action = &"attack"
    elif Input.is_action_just_pressed("hook"):
        # C01: a hook pressed during a swing, its owed recovery or a dash waits
        # like the nail does instead of being dropped.
        action = &"hook"
    elif not resumed and Input.is_action_just_pressed("skill_1") and _can_queue_landed_skill(player):
        action = &"skill_1"
    if action == &"":
        return
    player.buffered_action = action
    player.action_buffer_timer = player.action_buffer_time
    # A late skill-recovery dash should survive until the first legal tick.
    # Do not cut the skill or extend early presses, cooldowns, or basic attacks.
    if action == &"dash" and player.action_buffer_time > 0.0 and not player.active_skill.is_empty():
        var remaining: float = player.attack_timer
        var in_recovery: bool = player.attack_duration - remaining > player.attack_windup + player.attack_active_time
        # A successful ward can end its action before guard-hit recovery ends.
        # Only extend for that existing short protection, not ordinary hitstun.
        var ward_contact: bool = player.guard_contact_grace and player.hurt_timer > 0.0 and String(player.active_skill.get("kind", "")) == "defense"
        var action_lock := maxf(remaining, player.hurt_timer) if ward_contact else remaining
        if (in_recovery or ward_contact) and action_lock > 0.0 and action_lock <= player.action_buffer_time + 0.04:
            player.action_buffer_timer = maxf(player.action_buffer_timer, action_lock + 2.0 * delta)
    if action == &"skill_1":
        # Hitstop may sample L at a tiny delta. Keep one normal consume
        # window after the original strike ends, without cutting recovery.
        player.action_buffer_timer = maxf(player.action_buffer_timer, player.attack_timer + maxf(.05, 2.0 * delta))
        player.buffered_direction = Vector2.ZERO
    elif action == &"attack":
        player.buffered_direction = player._read_attack_direction()
    else:
        var axis: float = player._move_axis()
        player.buffered_direction = Vector2(signf(axis) if absf(axis) > 0.1 else float(player.facing), 0.0)


static func _can_queue_landed_skill(player: Node) -> bool:
    # Floor contact is required when the wound happens, not again for every
    # input. The selected skill still has its own floor restriction.
    if player.action_buffer_time <= 0.0 or not player.confirmed_basic_wound \
        or not player.active_skill.is_empty() or player.attack_timer <= 0.0 \
        or player.skill_cooldown > 0.0 or player.hurt_timer > 0.0:
        return false
    # Preview without spending thread or starting a cooldown. An impossible
    # cast must not take the pending slot away from an attack or hook.
    var skill: Dictionary = player.selected_skill
    if player.build_system != null and player.build_system.has_method("try_cast"):
        skill = player.build_system.selected_skill()
        if skill.is_empty() or float(skill.get("cooldown_remaining", 0.0)) > 0.0:
            return false
    if String(skill.get("id", "")) == "shockwave" and not player.is_on_floor():
        return false
    return player.energy >= int(skill.get("energy_cost", player.skill_energy_cost))


static func consume_action_input(player: Node, action: StringName) -> bool:
    if player.buffered_action != action:
        return false
    var dash := action == &"dash"
    var guard := action == &"bell_guard"
    var can_cancel_swing := can_cancel_attack_for(player, action)
    var allow_guard_grace := action in [&"attack", &"hook", &"skill_1", &"dash"]
    var allow_early_hurt := action in [&"attack", &"dash"]
    if not dash and not guard and action != &"skill_1" and player.attack_cancel_lock > 0.0:
        # The buffered swing or hook waits out the cut recovery instead of being
        # lost, even when that recovery is longer than the input buffer and the
        # dash that cut it is still running.
        player.action_buffer_timer = maxf(player.action_buffer_timer, player.attack_cancel_lock + 0.05)
    if not can_start_action(player, dash, false, allow_guard_grace, allow_early_hurt, can_cancel_swing):
        return false
    if dash and (not player.dash_unlocked or player.dash_cooldown > 0.0):
        return false
    if guard and (not player.bell_guard_unlocked or player.guard_cooldown > 0.0 or player.energy < 8):
        return false
    if not dash and not guard and player.attack_cancel_lock > 0.0:
        return false
    var direction = player.buffered_direction
    # Consume before any signal/callback can re-enter action handling.
    player._clear_action_buffer()
    if absf(direction.x) > 0.1:
        player.facing = player.signi(direction.x)
        player.sprite.flip_h = player.facing < 0
        player._sync_attack_hitbox()
    if allow_guard_grace:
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
    if player.attack_timer <= 0.0:
        return true
    if player._attack_recovery_cancelable():
        return action in [&"dash", &"bell_guard", &"jump"]
    if player.active_skill.is_empty() and player.current_attack in [&"attack_1", &"attack_2"]:
        if bool(player.get("attack_pogo_paid")) and action in [&"dash", &"jump"]:
            return true
        if bool(player.get("attack_hit_confirmed")) and action in [&"dash", &"bell_guard"]:
            return player.attack_duration - player.attack_timer >= player.attack_windup + player.attack_active_time * 0.65
    return false


static func attack_recovery_cancelable(player: Node) -> bool:
    if player.attack_timer <= 0.0:
        return false
    var is_tool := String(player.active_skill.get("kind", "")) == "tool"
    if not is_tool and (not player.active_skill.is_empty() or player.current_attack not in [&"attack_1", &"attack_2", &"hook_throw"]):
        return false
    return player.attack_duration - player.attack_timer > player.attack_windup + player.attack_active_time


static func cancel_attack_recovery(player: Node) -> void:
    if player.attack_timer <= 0.0:
        return
    if player.bell_pressure_hit_confirmed:
        player.bell_pressure = 0
        player.bell_pressure_hit_confirmed = false
        PLAYER_SEALS.sync_aura(player, false)
    player.attack_bell_pressure_spent = 0
    player.attack_cancel_lock = player.attack_timer
    player.recovery_cancel_count += 1
    player.attack_timer = 0.0
    player.attack_shape.disabled = true
    player.active_skill.clear()
    player.skill_effect_started = false
    player.traversal_downstrike_active = false
    player.run_attack_pose = false
    if &"attack_pogo_paid" in player:
        player.set(&"attack_pogo_paid", false)
    if &"attack_hit_confirmed" in player:
        player.set(&"attack_hit_confirmed", false)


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


static func can_start_action(player: Node, allow_grapple: bool = false, allow_recovery_cancel: bool = false, allow_guard_grace_cancel: bool = false, allow_early_hurt_recovery: bool = false, attack_open_override: bool = false) -> bool:
    if player.get_parent() != null and player.get_parent().has_method("_walking_world_passage") and player.get_parent()._walking_world_passage():
        return false
    var raw_early_hurt: Variant = player.get("EARLY_HURT_RECOVERY_TIME")
    var early_hurt_time: float = float(raw_early_hurt) if (raw_early_hurt is float or raw_early_hurt is int) else 0.15
    var raw_mantle_t: Variant = player.get("ledge_mantle_timer")
    var mantle_t: float = float(raw_mantle_t) if (raw_mantle_t is float or raw_mantle_t is int) else 0.0
    var hurt_clear: bool = player.hurt_timer <= 0.0 \
        or (allow_guard_grace_cancel and player.guard_contact_grace and player.guard_grace_cancelable) \
        or (allow_early_hurt_recovery and player.hurt_timer <= early_hurt_time and not player.guard_contact_grace)
    var attack_clear: bool = player.attack_timer <= 0.0 or attack_open_override or (allow_recovery_cancel and player._attack_recovery_cancelable())
    return player.death_timer <= 0.0 and hurt_clear and attack_clear and player.dash_timer <= 0.0 and mantle_t <= 0.0 and (allow_grapple or player.grapple_timer <= 0.0) and player.heal_timer <= 0.0 and player.guard_timer <= 0.0 and not player.phase_active and not player.ui_input_locked


static func apply_thread_balance(player: Node, next_energy: int, next_practice: int) -> void:
    var before = player.energy
    player.energy=clampi(next_energy,0,player.max_energy)
    player.practice_energy=clampi(next_practice,0,player.energy)
    if player.energy != before:
        player.energy_changed.emit(player.energy, player.max_energy)
