extends Node2D
## Wave B — R7-5: Ch6 Silent Crown Core (silent_crown_core) true 3-phase overhaul controller.
## Monitors <33% HP (phase_three_threshold = 0.33), triggers Movement III outer-arena collapse
## (~24% total shrinkage preserving player gate/spawn safe zone & STAND=260 combat core, soft
## inward push + shattered-gold fissure light barriers, 100% restored on reset/death), adds
## Phase 3 high-altitude keyhole cross-beams, and surges forward during Phase 3 heavy cleaves.

const VISUAL_POLICY := preload("res://scripts/combat_visual_policy.gd")
const DAMAGE_CONTACT := preload("res://scripts/damage_contact.gd")
const CONTACT_ART := preload("res://scripts/player_contact_art.gd")
const BOSS_SKILL_ART := preload("res://scripts/boss_skill_art.gd")
const SWEEP := preload("res://scripts/enemy_motion_sweep.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")

const CONTROLLER_NAME := "BossOverhaulController"
const TARGET_SHRINK_RATIO := 0.24
const MIN_SIDE_SHRINK_RATIO := 0.055
const KEYHOLE_WARNING_SECONDS := 0.68
const KEYHOLE_ACTIVE_SECONDS := 0.32
const KEYHOLE_FADE_SECONDS := 0.16
const KEYHOLE_COOLDOWN_SECONDS := 2.35
const PHASE_THREE_CLEAVE_SURGE_SPEED := 145.0

var actor_ref: WeakRef = null
var _bounds_captured := false
var _saved_arena_min_x := -INF
var _saved_arena_max_x := INF
var _collapsed_min_x := -INF
var _collapsed_max_x := INF
var _collapse_active := false
var _barrier_node: Node2D = null
var _active_hazards: Array[Node2D] = []
var _keyhole_cooldown := 0.0
var _last_spawned_serial := -1
var _last_seen_phase := 1
var _had_activity := false


static func ensure_attached(actor: Node2D) -> Node2D:
	if not is_instance_valid(actor) or not actor.is_inside_tree() or actor.is_queued_for_deletion():
		return null
	if bool(actor.get("dying")) or not bool(actor.get("is_boss")) or String(actor.get("kind")) != "silent_crown_core":
		return null
	var existing := actor.get_node_or_null(CONTROLLER_NAME) as Node2D
	if existing != null and not existing.is_queued_for_deletion():
		if existing.has_method("setup"):
			existing.call("setup", actor)
		return existing
	var ctrl: Node2D = load("res://scripts/boss_overhaul_silent_crown_core.gd").new()
	ctrl.name = CONTROLLER_NAME
	actor.add_child(ctrl)
	ctrl.call("setup", actor)
	return ctrl


static func notify_spawn(actor: Node2D, command: Dictionary, warning: bool) -> void:
	var ctrl := ensure_attached(actor)
	if ctrl != null and ctrl.has_method("on_pattern_spawn"):
		ctrl.call("on_pattern_spawn", command, warning)


func setup(owner_actor: Node2D) -> void:
	if not is_instance_valid(owner_actor):
		return
	actor_ref = weakref(owner_actor)
	_capture_initial_bounds(owner_actor)
	_last_seen_phase = int(owner_actor.get("battle_phase")) if owner_actor.get("battle_phase") != null else 1


func _actor() -> Node2D:
	return actor_ref.get_ref() as Node2D if actor_ref != null else null


func _is_live_encounter(actor: Node2D) -> bool:
	if not is_instance_valid(actor) or not actor.is_inside_tree() or actor.is_queued_for_deletion():
		return false
	if bool(actor.get("dying")):
		return false
	if actor.has_method("world_residency_active") and not bool(actor.call("world_residency_active")):
		return false
	return actor.is_physics_processing() or bool(actor.get_meta("boss_overhaul_live", false))


func is_collapse_active() -> bool:
	_sync_reset_if_needed()
	return _collapse_active


func saved_arena_bounds() -> Vector2:
	return Vector2(_saved_arena_min_x, _saved_arena_max_x)


func collapsed_arena_bounds() -> Vector2:
	return Vector2(_collapsed_min_x, _collapsed_max_x)


func active_keyhole_count() -> int:
	_sync_reset_if_needed()
	_prune_hazards()
	return _active_hazards.size()


func _sync_reset_if_needed() -> void:
	if not _had_activity:
		return
	var actor := _actor()
	if actor == null or not is_instance_valid(actor) or actor.is_queued_for_deletion() or bool(actor.get("dying")):
		clear_hazards()
		_restore_arena_bounds()
		return
	var phase := int(actor.get("battle_phase"))
	if phase < _last_seen_phase:
		on_reset()
		return
	if String(actor.get("state")) == "patrol" and Dictionary(actor.get("active_attack")).is_empty():
		var completed_serial := int(actor.get("attack_completed_serial"))
		var exec_serial := int(actor.get("attack_execution_serial"))
		if (completed_serial == -1 and int(actor.get("completed_attack_count")) == 0 and int(actor.get("hp")) == int(actor.get("max_hp")) and exec_serial > _last_spawned_serial) \
				or (_last_spawned_serial >= 0 and completed_serial < _last_spawned_serial and float(actor.get("state_timer")) == 0.0 and int(actor.get("hp")) == int(actor.get("max_hp"))):
			on_reset()


func _capture_initial_bounds(actor: Node2D) -> void:
	if _bounds_captured or _collapse_active or not is_instance_valid(actor):
		return
	var amin := float(actor.get("arena_min_x"))
	var amax := float(actor.get("arena_max_x"))
	if is_finite(amin) and is_finite(amax) and amin < amax:
		_saved_arena_min_x = amin
		_saved_arena_max_x = amax
		_bounds_captured = true


func on_attack_started(_command: Dictionary) -> void:
	_had_activity = true


func on_hit_taken(_amount: int, _hit_direction: int) -> void:
	_had_activity = true


func on_phase_changed(new_phase: int) -> void:
	_last_seen_phase = new_phase
	clear_hazards()
	var actor := _actor()
	if new_phase >= 3 and actor != null and is_instance_valid(actor):
		_activate_phase_three_collapse(actor)
	elif new_phase < 3:
		_restore_arena_bounds()


func on_reset() -> void:
	_last_spawned_serial = -1
	_last_seen_phase = 1
	_keyhole_cooldown = 0.0
	_had_activity = false
	clear_hazards()
	_restore_arena_bounds()


func clear_hazards() -> void:
	for index in range(_active_hazards.size() - 1, -1, -1):
		var hz := _active_hazards[index]
		if is_instance_valid(hz) and not hz.is_queued_for_deletion():
			hz.call("cancel")
	_active_hazards.clear()


func _prune_hazards() -> void:
	for index in range(_active_hazards.size() - 1, -1, -1):
		var hz := _active_hazards[index]
		if not is_instance_valid(hz) or hz.is_queued_for_deletion():
			_active_hazards.remove_at(index)


func on_pattern_spawn(command: Dictionary, _warning: bool) -> void:
	_sync_reset_if_needed()
	var actor := _actor()
	if not _is_live_encounter(actor):
		return
	_capture_initial_bounds(actor)
	var serial := int(actor.get("attack_execution_serial"))
	if serial == _last_spawned_serial:
		return
	_last_spawned_serial = serial
	_had_activity = true
	if int(actor.get("battle_phase")) < 3 or _keyhole_cooldown > 0.0:
		return
	var move_id := String(command.get("id", ""))
	if move_id in ["boss_key_gate", "boss_key_rings", "boss_key_return"]:
		_spawn_keyhole_cross_beam(actor)
		_keyhole_cooldown = KEYHOLE_COOLDOWN_SECONDS


func sync_phase_state() -> void:
	var actor := _actor()
	if actor == null or not is_instance_valid(actor) or actor.is_queued_for_deletion() or bool(actor.get("dying")):
		return
	_capture_initial_bounds(actor)
	var phase := int(actor.get("battle_phase"))
	var hp := int(actor.get("hp"))
	var max_hp := maxi(1, int(actor.get("max_hp")))
	if phase == 2 and hp > 0 and float(actor.get("phase_pause")) <= 0.0:
		var profile: Dictionary = actor.get("ai_profile") if actor.get("ai_profile") is Dictionary else {}
		var p3_threshold := float(profile.get("phase_three_threshold", 0.33))
		if p3_threshold > 0.0 and float(hp) <= float(max_hp) * p3_threshold:
			_transition_actor_to_phase_three(actor, profile)
			phase = 3
	if phase >= 3 and not _collapse_active:
		_activate_phase_three_collapse(actor)


func _transition_actor_to_phase_three(actor: Node2D, profile: Dictionary) -> void:
	var active_cmd: Dictionary = actor.get("active_attack") if actor.get("active_attack") is Dictionary else {}
	var interrupted_vault: bool = String(actor.get("state")) == "active" and String(active_cmd.get("type", "")) == "vault"
	var brain: Node = actor.get("boss_brain")
	if brain != null and brain.has_method("reset_plan"):
		brain.call("reset_plan")
		var committed: Variant = brain.get("committed_phases")
		if committed is Dictionary:
			committed[3] = true
	actor.set("battle_phase", 3)
	actor.set("phase_pause", 0.9)
	if actor.has_method("_boss_sfx_key") and actor.has_method("_play_sfx"):
		var sfx_key := String(actor.call("_boss_sfx_key", "phase_shift"))
		actor.call("_play_sfx", sfx_key, -4.5, 1.06, 0)
		actor.call("_play_sfx", "ch06_beat_crown_resonance", -6.0)
	if actor.has_method("_cancel_attack_effects"):
		actor.call("_cancel_attack_effects")
	if actor.has_method("_clear_telegraph"):
		actor.call("_clear_telegraph")
	if interrupted_vault:
		var start_pos: Vector2 = actor.get("attack_start_position")
		if actor.is_inside_tree():
			actor.global_position = SWEEP.constrain(actor, actor.global_position, Vector2(actor.global_position.x, start_pos.y), false, true)
		else:
			actor.global_position.y = start_pos.y
		actor.reset_physics_interpolation()
	actor.set("state", "patrol")
	actor.set("active_attack", {})
	actor.set("windup_elapsed", INF)
	actor.set("attack_recovery", false)
	actor.set("recovery_velocity_x", 0.0)
	actor.set("vault_needs_ground_landing", false)
	actor.set("vault_rise_blocked", false)
	actor.set("vault_rise_landed", false)
	actor.set("knockback_velocity", 0.0)
	actor.set("knockback_velocity_y", 0.0)
	actor.set("hurt_pose_timer", 0.0)
	actor.set("snare_timer", 0.0)
	actor.set("trip_timer", 0.0)
	actor.set("boss_stagger_meter", 0.0)
	actor.set("pose_loop_animation", "")
	actor.set("pose_loop_role", "")
	actor.set("pose_loop_fit", 0.0)
	if actor.has_method("_clear_hit_visuals"):
		actor.call("_clear_hit_visuals", true)
	if actor.has_method("_set_enemy_animation"):
		actor.call("_set_enemy_animation", "phase", true)
	if actor.has_method("_fit_animation_duration"):
		actor.call("_fit_animation_duration", 0.9)
	BOSS_SKILL_ART.spawn_phase(actor)
	if actor.has_method("_trigger_feel_feedback"):
		actor.call("_trigger_feel_feedback", 85.0, 0.36)
	var host := LEVEL_HOST.of(actor)
	if host != null and host.has_method("_toast"):
		host.call("_toast", String(profile.get("phase_three_name", "第三乐章")))
	var director_script := load("res://scripts/audio_director.gd")
	var director: Node = director_script.get("instance") if director_script != null else null
	if is_instance_valid(director) and bool(director.get("boss_active")) and String(director.get("active_boss_id")) == "silent_crown_core":
		director.call("set_boss_phase", 3)
	on_phase_changed(3)


func _compute_collapsed_bounds(actor: Node2D, orig_min: float, orig_max: float) -> Vector2:
	var span := orig_max - orig_min
	if not is_finite(span) or span < 280.0:
		return Vector2(orig_min, orig_max)
	var target_span := span * (1.0 - TARGET_SHRINK_RATIO)
	var min_side := span * MIN_SIDE_SHRINK_RATIO
	var home_x := float(actor.get("spawn_position").x) if actor.get("spawn_position") is Vector2 and actor.get("spawn_position") != Vector2.ZERO else actor.global_position.x

	var host := LEVEL_HOST.of(actor)
	var front := -1.0
	var gate_x := NAN
	if host != null and host.get("config") is Dictionary:
		var cfg: Dictionary = host.get("config")
		var ck: Variant = cfg.get("boss_checkpoint", null)
		if ck is Array and ck.size() >= 2:
			front = -1.0 if float(ck[0]) < home_x else 1.0
		if host.has_method("_boss_gate_position"):
			var gp: Vector2 = host.call("_boss_gate_position")
			if gp.x >= orig_min + 24.0 and gp.x <= orig_max - 24.0:
				gate_x = gp.x
	var player := actor.get_tree().get_first_node_in_group("player") as Node2D if actor.is_inside_tree() else null
	if is_nan(gate_x) and player != null and player.get("spawn_position") is Vector2:
		var sp_x := float((player.get("spawn_position") as Vector2).x)
		if sp_x >= orig_min + 24.0 and sp_x <= orig_max - 24.0:
			gate_x = sp_x
	if player != null and host == null:
		front = -1.0 if player.global_position.x <= home_x else 1.0

	var stand_x := clampf(home_x + front * 260.0, orig_min + min_side + 24.0, orig_max - min_side - 24.0)
	var protect_min := minf(home_x - 64.0, stand_x - 36.0)
	var protect_max := maxf(home_x + 64.0, stand_x + 36.0)
	if not is_nan(gate_x):
		protect_min = minf(protect_min, gate_x - 4.0)
		protect_max = maxf(protect_max, gate_x + 24.0)
	protect_min = maxf(protect_min, orig_min + min_side)
	protect_max = minf(protect_max, orig_max - min_side)

	var new_min := orig_min + (span - target_span) * 0.5
	var new_max := new_min + target_span
	if protect_max - protect_min <= target_span:
		if new_min > protect_min:
			new_min = protect_min
			new_max = new_min + target_span
		elif new_max < protect_max:
			new_max = protect_max
			new_min = new_max - target_span
	else:
		# Never exceed 25% shrink or fall below 22% shrink while keeping core safe.
		var max_allowed_span := span * 0.78
		var center := (protect_min + protect_max) * 0.5
		new_min = clampf(center - max_allowed_span * 0.5, orig_min + min_side, orig_max - min_side - max_allowed_span)
		new_max = new_min + max_allowed_span

	new_min = clampf(new_min, orig_min + min_side, orig_max - min_side - target_span)
	new_max = clampf(new_min + target_span, new_min + span * 0.75, orig_max - min_side)
	return Vector2(new_min, new_max)


func _activate_phase_three_collapse(actor: Node2D) -> void:
	if _collapse_active:
		return
	_capture_initial_bounds(actor)
	if not _bounds_captured:
		return
	var bounds := _compute_collapsed_bounds(actor, _saved_arena_min_x, _saved_arena_max_x)
	if bounds.x >= bounds.y:
		return
	_collapsed_min_x = bounds.x
	_collapsed_max_x = bounds.y
	_collapse_active = true
	_had_activity = true
	actor.set("arena_min_x", _collapsed_min_x)
	actor.set("arena_max_x", _collapsed_max_x)
	if actor.global_position.x < _collapsed_min_x or actor.global_position.x > _collapsed_max_x:
		var clamped_boss := Vector2(clampf(actor.global_position.x, _collapsed_min_x, _collapsed_max_x), actor.global_position.y)
		actor.global_position = SWEEP.constrain(actor, actor.global_position, clamped_boss, false, true) if actor.is_inside_tree() else clamped_boss

	if _is_live_encounter(actor) and actor.get_parent() != null:
		_mount_collapse_barriers(actor)
		_nudge_player_inside_safe_stage(actor, 1.0)


func _mount_collapse_barriers(actor: Node2D) -> void:
	if is_instance_valid(_barrier_node) and not _barrier_node.is_queued_for_deletion():
		_barrier_node.queue_free()
	var host := actor.get_parent()
	if host == null or not is_instance_valid(host):
		return
	var floor_y := _resolve_floor_y(actor)
	var barrier := CrownCollapseBarrierSet.new()
	barrier.name = "CrownCollapseBarrierSet"
	barrier.owner_actor_ref = weakref(actor)
	barrier.orig_min_x = _saved_arena_min_x
	barrier.orig_max_x = _saved_arena_max_x
	barrier.collapsed_min_x = _collapsed_min_x
	barrier.collapsed_max_x = _collapsed_max_x
	barrier.floor_y = floor_y
	VISUAL_POLICY.place_danger(barrier, true)
	host.add_child(barrier)
	_barrier_node = barrier


func _restore_arena_bounds() -> void:
	var actor := _actor()
	if _collapse_active and _bounds_captured and actor != null and is_instance_valid(actor):
		actor.set("arena_min_x", _saved_arena_min_x)
		actor.set("arena_max_x", _saved_arena_max_x)
	_collapse_active = false
	_collapsed_min_x = -INF
	_collapsed_max_x = INF
	if is_instance_valid(_barrier_node) and not _barrier_node.is_queued_for_deletion():
		_barrier_node.visible = false
		_barrier_node.queue_free()
	_barrier_node = null


func _resolve_floor_y(actor: Node2D) -> float:
	var clearance := float(actor.get("ground_clearance")) if actor.get("ground_clearance") != null else 40.0
	var fallback := actor.global_position.y + clearance
	var host := LEVEL_HOST.of(actor)
	var terrain: Node = host.get("chapter_terrain") if host != null else null
	if terrain != null and terrain.has_method("floor_height"):
		var sampled := float(terrain.call("floor_height", actor.global_position.x, fallback, 210.0))
		if is_finite(sampled):
			return sampled
	return fallback


func _nudge_player_inside_safe_stage(actor: Node2D, delta: float) -> void:
	if not _collapse_active or not actor.is_inside_tree():
		return
	var player := actor.get_tree().get_first_node_in_group("player") as CharacterBody2D
	if player == null or not is_instance_valid(player) or player.is_queued_for_deletion():
		return
	if int(player.get("hp")) <= 0 or (player.get("ui_input_locked") == true):
		return
	var floor_y := _resolve_floor_y(actor)
	if absf(player.global_position.y - floor_y) > 360.0:
		return
	var px := player.global_position.x
	if px < _saved_arena_min_x - 90.0 or px > _saved_arena_max_x + 90.0:
		return
	var safe_left := _collapsed_min_x + 18.0
	var safe_right := _collapsed_max_x - 18.0
	if px < safe_left:
		var target_x := clampf(safe_left + 6.0, _saved_arena_min_x + 36.0, _saved_arena_max_x - 36.0)
		player.global_position.x = move_toward(px, target_x, maxf(540.0 * delta, 24.0 if delta >= 0.5 else 0.0))
		player.velocity.x = maxf(player.velocity.x, 165.0)
		if is_instance_valid(_barrier_node):
			_barrier_node.call("pulse_side", -1)
	elif px > safe_right:
		var target_x := clampf(safe_right - 6.0, _saved_arena_min_x + 36.0, _saved_arena_max_x - 36.0)
		player.global_position.x = move_toward(px, target_x, maxf(540.0 * delta, 24.0 if delta >= 0.5 else 0.0))
		player.velocity.x = minf(player.velocity.x, -165.0)
		if is_instance_valid(_barrier_node):
			_barrier_node.call("pulse_side", 1)


func _spawn_keyhole_cross_beam(actor: Node2D) -> void:
	var host := actor.get_parent()
	if host == null or not is_instance_valid(host):
		return
	var floor_y := _resolve_floor_y(actor)
	var min_x := _collapsed_min_x if _collapse_active else _saved_arena_min_x
	var max_x := _collapsed_max_x if _collapse_active else _saved_arena_max_x
	var target := actor.get_tree().get_first_node_in_group("player") as Node2D
	var focus_x := target.global_position.x if target != null else (min_x + max_x) * 0.5
	if is_finite(min_x) and is_finite(max_x) and min_x < max_x:
		focus_x = clampf(focus_x, min_x + 72.0, max_x - 72.0)
	# Positioned high above the floor (floor_y - 192) with shallow +/-16 deg cross-arms so
	# high-altitude air-stall / air-heal is denied while grounded STAND=260 remains 100% clear.
	var anchor := Vector2(focus_x, floor_y - 192.0)
	var beam := CrownKeyholeCrossBeam.new()
	beam.name = "CrownKeyholeCrossBeam"
	beam.owner_actor_ref = weakref(actor)
	beam.floor_y = floor_y
	beam.arm_delay = KEYHOLE_WARNING_SECONDS
	beam.active_duration = KEYHOLE_ACTIVE_SECONDS
	beam.fade_duration = KEYHOLE_FADE_SECONDS
	beam.half_span = 185.0
	beam.beam_radius = 14.0
	beam.damage = 1
	beam.position = anchor
	VISUAL_POLICY.place_danger(beam, true)
	host.add_child(beam)
	_prune_hazards()
	_active_hazards.append(beam)


func _tick_phase_three_cleave_surge(actor: Node2D, delta: float) -> void:
	if int(actor.get("battle_phase")) < 3 or String(actor.get("state")) != "active":
		return
	var active_cmd: Dictionary = actor.get("active_attack") if actor.get("active_attack") is Dictionary else {}
	if String(active_cmd.get("id", "")) != "boss_key_cleave":
		return
	var active_total := maxf(0.01, float(active_cmd.get("active", 0.3)))
	var progress := clampf(float(actor.get("attack_elapsed")) / active_total, 0.0, 1.0)
	if progress < 0.18 or progress > 0.72:
		return
	var dir := int(actor.get("attack_direction"))
	var prev := actor.global_position
	var desired := prev + Vector2(float(dir) * PHASE_THREE_CLEAVE_SURGE_SPEED * delta, 0.0)
	actor.global_position = SWEEP.constrain(actor, prev, desired, false, false)
	if actor.has_method("_clamp_movement_bounds"):
		actor.call("_clamp_movement_bounds")


func _physics_process(delta: float) -> void:
	var actor := _actor()
	if actor == null or not is_instance_valid(actor) or actor.is_queued_for_deletion():
		clear_hazards()
		_restore_arena_bounds()
		return
	if bool(actor.get("dying")) or (actor.has_method("world_residency_active") and not bool(actor.call("world_residency_active"))):
		clear_hazards()
		_restore_arena_bounds()
		return
	var player := actor.get_tree().get_first_node_in_group("player")
	if player != null and (player.get("ui_input_locked") == true):
		return

	_capture_initial_bounds(actor)
	var phase := int(actor.get("battle_phase"))
	if phase < _last_seen_phase:
		on_reset()
		return
	if _had_activity and String(actor.get("state")) == "patrol" and Dictionary(actor.get("active_attack")).is_empty() and int(actor.get("hp")) == int(actor.get("max_hp")) and int(actor.get("completed_attack_count")) == 0 and float(actor.get("state_timer")) == 0.0:
		on_reset()
		return

	if _keyhole_cooldown > 0.0 and is_finite(delta) and delta > 0.0:
		_keyhole_cooldown = maxf(0.0, _keyhole_cooldown - delta)

	sync_phase_state()
	_last_seen_phase = int(actor.get("battle_phase"))

	if float(actor.get("phase_pause")) > 0.0 or float(actor.get("trip_timer")) > 0.0:
		clear_hazards()
	elif _is_live_encounter(actor) and is_finite(delta) and delta > 0.0:
		_tick_phase_three_cleave_surge(actor, delta)

	if _collapse_active and _is_live_encounter(actor) and is_finite(delta) and delta > 0.0:
		_nudge_player_inside_safe_stage(actor, delta)

	_prune_hazards()


func _exit_tree() -> void:
	clear_hazards()
	_restore_arena_bounds()


class CrownCollapseBarrierSet extends Node2D:
	var owner_actor_ref: WeakRef = null
	var orig_min_x := 0.0
	var orig_max_x := 0.0
	var collapsed_min_x := 0.0
	var collapsed_max_x := 0.0
	var floor_y := 0.0
	var clock := 0.0
	var west_flash := 0.45
	var east_flash := 0.45
	var reduced_flash := false

	func _is_reduced_flash() -> bool:
		return reduced_flash or (CONTACT_ART.reduced_for(get_tree()) if is_inside_tree() else false)

	func pulse_side(side: int) -> void:
		if side < 0:
			west_flash = 1.0
		else:
			east_flash = 1.0

	func _process(delta: float) -> void:
		var actor := owner_actor_ref.get_ref() as Node2D if owner_actor_ref != null else null
		if actor == null or not is_instance_valid(actor) or actor.is_queued_for_deletion() or bool(actor.get("dying")) or int(actor.get("battle_phase")) < 3:
			visible = false
			queue_free()
			return
		clock += delta
		west_flash = move_toward(west_flash, 0.0, delta * 2.4)
		east_flash = move_toward(east_flash, 0.0, delta * 2.4)
		queue_redraw()

	func _draw() -> void:
		var reduced := _is_reduced_flash()
		var pulse := 0.5 + 0.5 * sin(clock * (3.2 if reduced else 6.4))
		_draw_side_fissure(orig_min_x, collapsed_min_x, collapsed_min_x, pulse, west_flash, reduced)
		_draw_side_fissure(collapsed_max_x, orig_max_x, collapsed_max_x, pulse, east_flash, reduced)

	func _draw_side_fissure(strip_left: float, strip_right: float, pillar_x: float, pulse: float, side_flash: float, reduced: bool) -> void:
		if strip_right <= strip_left + 1.0:
			return
		var flash_scale := 0.72 if reduced else 1.0
		var gold := Color(0.98, 0.84, 0.46, (0.60 + 0.28 * side_flash + 0.10 * pulse) * flash_scale)
		var gilt_bright := Color(1.0, 0.94, 0.76, minf(1.0, gold.a * 1.08))
		var bone := Color(0.84, 0.80, 0.70, 0.94)
		var bronze := Color(0.22, 0.17, 0.12, 0.96)
		var crimson := Color(0.84, 0.26, 0.26, (0.40 + 0.26 * side_flash) * flash_scale)
		var ink := Color(0.08, 0.06, 0.05, 0.94)
		var outer_x := strip_left if absf(pillar_x - strip_right) <= absf(pillar_x - strip_left) else strip_right
		# Collapsed floor fissure apron & shattered-gold seams
		var strip := PackedVector2Array([
			Vector2(strip_left, floor_y - 10.0),
			Vector2(strip_right, floor_y - 10.0),
			Vector2(strip_right, floor_y + 12.0),
			Vector2(strip_left, floor_y + 12.0),
		])
		draw_colored_polygon(strip, Color(crimson, crimson.a * 0.46))
		var segments := maxi(2, int((strip_right - strip_left) / 26.0))
		for i in segments:
			var x0 := lerpf(strip_left + 6.0, strip_right - 6.0, float(i) / float(segments))
			var jag := PackedVector2Array([
				Vector2(x0, floor_y + 4.0),
				Vector2(x0 + 6.0, floor_y - 8.0),
				Vector2(x0 - 4.0, floor_y - 22.0 - 8.0 * pulse),
			])
			draw_polyline(jag, gold, 1.8)
		# Crimson-silk harmonic lattice threads strung across collapsed zone
		var top_y := floor_y - 255.0
		var thread_col := Color(0.86, 0.24, 0.28, (0.48 + 0.26 * side_flash + 0.08 * pulse) * flash_scale)
		for tier in 4:
			var y_a := floor_y - 36.0 - float(tier) * 52.0
			var y_b := y_a - 44.0
			draw_line(Vector2(pillar_x, y_a), Vector2(outer_x, y_b), thread_col, 1.5)
			draw_line(Vector2(pillar_x, y_b), Vector2(outer_x, y_a), Color(gold, gold.a * 0.42), 1.2)
		# Gothic bone-and-gilt boundary light column + obelisk finial
		draw_line(Vector2(pillar_x, floor_y + 4.0), Vector2(pillar_x, top_y), Color(gold, gold.a * 0.24), 14.0)
		var obelisk := PackedVector2Array([
			Vector2(pillar_x - 7.0, floor_y - 8.0),
			Vector2(pillar_x - 5.5, top_y + 30.0),
			Vector2(pillar_x - 10.0, top_y + 22.0),
			Vector2(pillar_x, top_y - 16.0),
			Vector2(pillar_x + 10.0, top_y + 22.0),
			Vector2(pillar_x + 5.5, top_y + 30.0),
			Vector2(pillar_x + 7.0, floor_y - 8.0),
		])
		draw_colored_polygon(obelisk, bone)
		draw_polyline(PackedVector2Array([obelisk[0], obelisk[1], obelisk[2], obelisk[3], obelisk[4], obelisk[5], obelisk[6], obelisk[0]]), ink, 1.8)
		draw_line(Vector2(pillar_x, floor_y - 8.0), Vector2(pillar_x, top_y - 8.0), gold, 2.4)
		# Floor anchor pedestal seated at boundary base
		var plinth := PackedVector2Array([
			Vector2(pillar_x - 17.0, floor_y + 7.0),
			Vector2(pillar_x - 13.0, floor_y - 10.0),
			Vector2(pillar_x + 13.0, floor_y - 10.0),
			Vector2(pillar_x + 17.0, floor_y + 7.0),
		])
		draw_colored_polygon(plinth, bronze)
		draw_polyline(PackedVector2Array([plinth[0], plinth[1], plinth[2], plinth[3], plinth[0]]), ink, 1.8)
		draw_line(Vector2(pillar_x - 12.0, floor_y - 8.0), Vector2(pillar_x + 12.0, floor_y - 8.0), gilt_bright, 2.0)
		# Gilt keyhole escutcheon crest on the boundary obelisk
		var crest_y := floor_y - 115.0
		var diamond := PackedVector2Array([
			Vector2(pillar_x, crest_y - 16.0),
			Vector2(pillar_x + 11.0, crest_y),
			Vector2(pillar_x, crest_y + 16.0),
			Vector2(pillar_x - 11.0, crest_y),
		])
		draw_colored_polygon(diamond, bronze)
		draw_polyline(PackedVector2Array([diamond[0], diamond[1], diamond[2], diamond[3], diamond[0]]), gilt_bright, 2.0)
		draw_circle(Vector2(pillar_x, crest_y - 3.0), 3.2, gilt_bright)
		draw_line(Vector2(pillar_x, crest_y), Vector2(pillar_x, crest_y + 9.0), gilt_bright, 2.0)


class CrownKeyholeCrossBeam extends Node2D:
	var effect_kind := "cross_beam"
	var owner_actor_ref: WeakRef = null
	var floor_y := 0.0
	var arm_delay := 0.68
	var active_duration := 0.32
	var fade_duration := 0.16
	var half_span := 185.0
	var beam_radius := 14.0
	var damage := 1
	var age := 0.0
	var cancelled := false
	var placed_active := false
	var shared_wound_receipt: Array[bool] = [false]
	var reduced_flash := false
	const ARM_ANGLES := [-0.26, 0.26]

	func _is_reduced_flash() -> bool:
		return reduced_flash or (CONTACT_ART.reduced_for(get_tree()) if is_inside_tree() else false)

	func _ready() -> void:
		add_to_group("hostile_attack")
		VISUAL_POLICY.place_danger(self, true)

	func cancel() -> void:
		if cancelled:
			return
		cancelled = true
		visible = false
		if not is_queued_for_deletion():
			queue_free()

	func _hits_center(center: Vector2) -> bool:
		# Strictly anti-air: never hits grounded standing/healing players near floor_y.
		if center.y > floor_y - 98.0:
			return false
		var local := center - global_position
		for angle: float in ARM_ANGLES:
			var axis := Vector2.from_angle(angle)
			var along := local.dot(axis)
			if absf(along) <= half_span and absf(local.cross(axis)) <= beam_radius + 16.0:
				return true
		return false

	func _physics_process(delta: float) -> void:
		if cancelled or is_queued_for_deletion():
			return
		var actor := owner_actor_ref.get_ref() as Node2D if owner_actor_ref != null else null
		if actor == null or not is_instance_valid(actor) or not actor.is_inside_tree() or actor.is_queued_for_deletion() or bool(actor.get("dying")):
			cancel()
			return
		if actor.has_method("world_residency_active") and not bool(actor.call("world_residency_active")):
			cancel()
			return
		var target := get_tree().get_first_node_in_group("player") as CharacterBody2D
		if target != null and target.is_queued_for_deletion():
			target = null
		if target != null and (target.get("ui_input_locked") == true):
			return
		if not is_finite(delta) or delta <= 0.0:
			return

		age += delta
		var total := arm_delay + active_duration + fade_duration
		if age >= total:
			cancel()
			return
		if age >= arm_delay and not placed_active:
			placed_active = true
			VISUAL_POLICY.place_danger(self, false)

		if age >= arm_delay and age < arm_delay + active_duration and not shared_wound_receipt[0] and target != null:
			var center := target.global_position - Vector2(0.0, 42.0)
			if _hits_center(center):
				shared_wound_receipt[0] = true
				var receipt := DAMAGE_CONTACT.receive(target, damage, global_position, false)
				if receipt != DAMAGE_CONTACT.Receipt.WOUND:
					shared_wound_receipt[0] = false
		queue_redraw()

	func _draw_escutcheon_plate(scale_r: float, gold: Color, core: Color, bronze: Color, ink: Color) -> void:
		# Ornate wrought-gold gothic keyhole escutcheon plate
		var plate := PackedVector2Array([
			Vector2(0.0, -24.0 * scale_r),
			Vector2(15.0 * scale_r, -12.0 * scale_r),
			Vector2(17.0 * scale_r, 6.0 * scale_r),
			Vector2(10.0 * scale_r, 22.0 * scale_r),
			Vector2(0.0, 28.0 * scale_r),
			Vector2(-10.0 * scale_r, 22.0 * scale_r),
			Vector2(-17.0 * scale_r, 6.0 * scale_r),
			Vector2(-15.0 * scale_r, -12.0 * scale_r),
		])
		draw_colored_polygon(plate, bronze)
		var border := plate.duplicate()
		border.append(plate[0])
		draw_polyline(border, gold, 2.2)
		draw_polyline(PackedVector2Array([
			Vector2(0.0, -19.0 * scale_r),
			Vector2(11.0 * scale_r, -9.0 * scale_r),
			Vector2(12.5 * scale_r, 5.0 * scale_r),
			Vector2(0.0, 22.0 * scale_r),
			Vector2(-12.5 * scale_r, 5.0 * scale_r),
			Vector2(-11.0 * scale_r, -9.0 * scale_r),
			Vector2(0.0, -19.0 * scale_r),
		]), Color(core, core.a * 0.72), 1.3)
		# Incised keyhole aperture + ward slit
		draw_circle(Vector2(0.0, -4.0 * scale_r), 5.6 * scale_r, ink)
		draw_arc(Vector2(0.0, -4.0 * scale_r), 5.8 * scale_r, 0.0, TAU, 16, core, 1.6)
		var slot := PackedVector2Array([
			Vector2(-3.2 * scale_r, 0.5 * scale_r),
			Vector2(3.2 * scale_r, 0.5 * scale_r),
			Vector2(5.6 * scale_r, 15.5 * scale_r),
			Vector2(-5.6 * scale_r, 15.5 * scale_r),
		])
		draw_colored_polygon(slot, ink)
		draw_polyline(PackedVector2Array([slot[0], slot[1], slot[2], slot[3], slot[0]]), core, 1.6)

	func _draw() -> void:
		if cancelled:
			return
		var reduced := _is_reduced_flash()
		var scale_a := 0.76 if reduced else 1.0
		var total := arm_delay + active_duration + fade_duration
		var fade := 1.0
		if age > arm_delay + active_duration:
			fade = clampf((total - age) / maxf(0.01, fade_duration), 0.0, 1.0)

		var gold := Color(0.98, 0.85, 0.48, 0.88 * fade * scale_a)
		var core := Color(1.0, 0.96, 0.84, 0.95 * fade * scale_a)
		var crimson := Color(0.86, 0.28, 0.26, 0.74 * fade * scale_a)
		var bronze := Color(0.20, 0.15, 0.10, 0.94 * fade)
		var ink := Color(0.07, 0.05, 0.04, 0.95 * fade)

		if age < arm_delay:
			var p := clampf(age / maxf(0.01, arm_delay), 0.0, 1.0)
			var warn := Color(0.96, 0.74, 0.36, (0.48 + 0.34 * p) * scale_a)
			var rail_sep := lerpf(11.0, 4.5, p)
			# Tuning-fork converging warning rails & resonance nodes
			for angle: float in ARM_ANGLES:
				var axis := Vector2.from_angle(angle)
				var perp := Vector2(-axis.y, axis.x)
				draw_line(-axis * half_span + perp * rail_sep, axis * half_span + perp * rail_sep, warn, 1.8)
				draw_line(-axis * half_span - perp * rail_sep, axis * half_span - perp * rail_sep, warn, 1.8)
				draw_line(-axis * half_span, axis * half_span, Color(crimson, crimson.a * (0.55 + 0.35 * p)), 1.4)
				for node_d: float in [-half_span * 0.62, half_span * 0.62]:
					var nc := axis * node_d
					draw_line(nc - perp * (rail_sep + 4.0), nc + perp * (rail_sep + 4.0), core, 1.6)
			draw_arc(Vector2.ZERO, lerpf(32.0, 20.0, p), 0.0, TAU, 24, warn, 2.0)
			_draw_escutcheon_plate(lerpf(1.06, 0.94, p), gold, core, bronze, ink)
		else:
			# Multi-layered tuning-fork harmonic beam cores + crisp resonance collars
			for angle: float in ARM_ANGLES:
				var axis := Vector2.from_angle(angle)
				var perp := Vector2(-axis.y, axis.x)
				var aura := PackedVector2Array([
					-axis * half_span + perp * (beam_radius * 1.25),
					axis * half_span + perp * (beam_radius * 1.25),
					axis * half_span - perp * (beam_radius * 1.25),
					-axis * half_span - perp * (beam_radius * 1.25),
				])
				draw_colored_polygon(aura, Color(gold, gold.a * 0.24))
				var fork_gap := beam_radius * 0.56
				draw_line(-axis * half_span + perp * fork_gap, axis * half_span + perp * fork_gap, gold, 4.0)
				draw_line(-axis * half_span - perp * fork_gap, axis * half_span - perp * fork_gap, gold, 4.0)
				draw_line(-axis * half_span, axis * half_span, Color(gold, gold.a * 0.72), beam_radius * 0.78)
				draw_line(-axis * half_span, axis * half_span, core, 2.8)
				for collar_d: float in [-half_span * 0.74, -half_span * 0.36, half_span * 0.36, half_span * 0.74]:
					var cc := axis * collar_d
					draw_line(cc - perp * (beam_radius * 1.32), cc + perp * (beam_radius * 1.32), core, 2.0)
					draw_line(cc - axis * 4.0 - perp * (beam_radius * 0.96), cc - axis * 4.0 + perp * (beam_radius * 0.96), crimson, 1.5)
			draw_arc(Vector2.ZERO, 24.0, 0.0, TAU, 24, gold, 2.2)
			draw_arc(Vector2.ZERO, 19.0, 0.0, TAU, 24, core, 1.8)
			_draw_escutcheon_plate(1.0, gold, core, bronze, ink)
