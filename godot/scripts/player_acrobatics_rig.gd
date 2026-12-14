extends AnimatedSprite2D
## Non-intrusive sibling acrobatics rig for thread_doll_v2 poses.
## Attaches directly under Player (never under Player.sprite), keeping Player.sprite child count 0
## and preserving Player.sprite.material == Player.flash_material and self_modulate.a == 1.0 in all v1 states.

const CELS := preload("res://scripts/hero_acrobatics_cels.gd")
const CREST_MOVESETS := preload("res://scripts/player_crest_movesets.gd")
const HIT_FLASH_SHADER := preload("res://shaders/hit_flash.gdshader")

const NODE_NAME := &"PlayerAcrobaticsRig"
const META_KEY := &"_player_acrobatics_rig"

const HARPOON_THROW_WINDOW := 0.095
const SKID_BACKFLIP_VISUAL_DURATION := 0.36
const DIVE_VAULT_VISUAL_DURATION := 0.25
const CREST_FLOURISH_DURATION := 0.24
const SHRINE_ENTER_DURATION := 0.21
const SHRINE_STAND_DURATION := 0.18

var player_ref: WeakRef = null
var active: bool = false
var current_state: StringName = &"none"
var current_crest_variant: String = "beast"

var skid_backflip_timer: float = 0.0
var dive_vault_timer: float = 0.0
var crest_flourish_timer: float = 0.0

var _rig_material: ShaderMaterial = null
var _suppressed_grounded_run: bool = false
var _last_physics_frame: int = -1
var _last_combat_gen: int = -1
var _last_crest_id: String = ""
var _crest_initialized: bool = false
var _override_crest: String = ""

var _skid_backflip_elapsed: float = 0.0
var _was_skid_backflip: bool = false
var _harpoon_elapsed: float = 0.0
var _was_harpoon: bool = false
var _sprint_fallback_phase: float = 0.0

var _repose_phase: StringName = &"none"
var _repose_timer: float = 0.0

var _prev_attack_timer: float = 0.0
var _bell_combo_count: int = 0
var _bell_combo_window: float = 0.0


static func ensure_attached(player: Node) -> Node:
	if player == null or not is_instance_valid(player) or player.is_queued_for_deletion():
		return null
	if player.has_meta(META_KEY):
		var cached: Variant = player.get_meta(META_KEY)
		if cached is AnimatedSprite2D and is_instance_valid(cached) and not cached.is_queued_for_deletion() and cached.get_parent() == player:
			return cached
	var existing := player.get_node_or_null(NodePath(NODE_NAME))
	if existing != null and is_instance_valid(existing) and not existing.is_queued_for_deletion():
		player.set_meta(META_KEY, existing)
		return existing
	var rig := new()
	rig.name = NODE_NAME
	rig.attach_to_player(player)
	return rig


static func get_rig(player: Node) -> Node:
	if player == null or not is_instance_valid(player):
		return null
	if player.has_meta(META_KEY):
		var cached: Variant = player.get_meta(META_KEY)
		if cached is AnimatedSprite2D and is_instance_valid(cached) and not cached.is_queued_for_deletion():
			return cached
	return player.get_node_or_null(NodePath(NODE_NAME))


func attach_to_player(player: Node) -> void:
	player_ref = weakref(player)
	centered = true
	visible = false
	active = false
	z_as_relative = true
	z_index = 0
	_rig_material = ShaderMaterial.new()
	_rig_material.shader = HIT_FLASH_SHADER
	_rig_material.set_shader_parameter("hide_source", false)
	material = _rig_material
	var raw_gen: Variant = player.get("combat_effect_generation")
	_last_combat_gen = int(raw_gen) if (raw_gen is int or raw_gen is float) else 0
	player.set_meta(META_KEY, self)
	player.add_child(self)
	if player.has_signal("player_respawned") and not player.is_connected("player_respawned", _on_player_respawned):
		player.connect("player_respawned", _on_player_respawned)


func _process(_delta: float) -> void:
	if active:
		var p := _player()
		if p != null:
			_sync_materials(p)


func _exit_tree() -> void:
	var p := _player()
	if p != null:
		_restore_player_sprite(p)
		if p.has_meta(META_KEY) and p.get_meta(META_KEY) == self:
			p.remove_meta(META_KEY)
	_rig_material = null
	sprite_frames = null


func _player() -> Node:
	if player_ref == null:
		return null
	var p: Variant = player_ref.get_ref()
	if p is Node and is_instance_valid(p) and not p.is_queued_for_deletion():
		return p as Node
	return null


func _on_player_respawned() -> void:
	_clear_transient_states()
	var p := _player()
	if p != null:
		var raw_gen: Variant = p.get("combat_effect_generation")
		_last_combat_gen = int(raw_gen) if (raw_gen is int or raw_gen is float) else _last_combat_gen
		_deactivate(p)


func _clear_transient_states() -> void:
	skid_backflip_timer = 0.0
	dive_vault_timer = 0.0
	crest_flourish_timer = 0.0
	_override_crest = ""
	_skid_backflip_elapsed = 0.0
	_was_skid_backflip = false
	_harpoon_elapsed = 0.0
	_was_harpoon = false
	_repose_phase = &"none"
	_repose_timer = 0.0
	_prev_attack_timer = 0.0
	_bell_combo_count = 0
	_bell_combo_window = 0.0


func set_shrine_repose(repose_active: bool) -> void:
	var p := _player()
	if repose_active:
		if p != null:
			var raw_gen: Variant = p.get("combat_effect_generation")
			_last_combat_gen = int(raw_gen) if (raw_gen is int or raw_gen is float) else _last_combat_gen
		if _repose_phase not in [&"enter", &"loop"]:
			_repose_phase = &"enter"
			_repose_timer = 0.0
	else:
		if _repose_phase in [&"enter", &"loop"]:
			if p != null and _bool_prop(p, &"is_on_floor") and _float_prop(p, &"death_timer") <= 0.0 and _float_prop(p, &"hurt_timer") <= 0.0:
				_repose_phase = &"stand"
				_repose_timer = 0.0
			else:
				_repose_phase = &"none"
				_repose_timer = 0.0
	if p != null:
		sync(p, 0.0)


func is_shrine_repose_active() -> bool:
	return _repose_phase != &"none"


func get_shrine_repose_phase() -> StringName:
	return _repose_phase


func play_crest_flourish(crest_override: String = "") -> void:
	var p := _player()
	if not crest_override.is_empty():
		_override_crest = crest_override
	else:
		_override_crest = ""
	crest_flourish_timer = CREST_FLOURISH_DURATION
	if p != null:
		var raw_gen: Variant = p.get("combat_effect_generation")
		_last_combat_gen = int(raw_gen) if (raw_gen is int or raw_gen is float) else _last_combat_gen
		sync(p, 0.0)


func ensure_all_animations(crest_override: String = "") -> SpriteFrames:
	var p := _player()
	var crest_key := crest_override if not crest_override.is_empty() else (CREST_MOVESETS.crest_id(p) if p != null else "crimson")
	current_crest_variant = CELS.normalize_crest_variant(crest_key)
	sprite_frames = CELS.get_sprite_frames(current_crest_variant)
	return sprite_frames


func step_timers(delta: float) -> void:
	var p := _player()
	if p != null:
		sync(p, maxf(0.0, delta), true)


func sync(player: Node, explicit_delta: float = 0.0, force_delta: bool = false) -> void:
	if player == null or not is_instance_valid(player):
		return
	var src_sprite: AnimatedSprite2D = player.get("sprite") as AnimatedSprite2D
	if src_sprite == null or not is_instance_valid(src_sprite):
		return

	var dt := 0.0
	if force_delta:
		dt = maxf(0.0, explicit_delta)
	elif explicit_delta > 0.0:
		dt = explicit_delta
	elif player.is_physics_processing():
		var pf := Engine.get_physics_frames()
		if pf != _last_physics_frame:
			_last_physics_frame = pf
			dt = player.get_physics_process_delta_time()

	var raw_gen: Variant = player.get("combat_effect_generation")
	var cur_gen := int(raw_gen) if (raw_gen is int or raw_gen is float) else 0
	if cur_gen != _last_combat_gen:
		_last_combat_gen = cur_gen
		_clear_transient_states()

	var cur_crest := CREST_MOVESETS.crest_id(player)
	if not _crest_initialized:
		_crest_initialized = true
		_last_crest_id = cur_crest
	elif cur_crest != _last_crest_id:
		_last_crest_id = cur_crest
		_override_crest = ""
		if player.is_inside_tree() and player.is_physics_processing() and _bool_prop(player, &"is_on_floor") \
				and _float_prop(player, &"attack_timer") <= 0.0 and _float_prop(player, &"ground_motion_speed") <= _float_prop(player, &"GROUND_MOTION_EPSILON", 1.0):
			crest_flourish_timer = CREST_FLOURISH_DURATION

	# Advance rolling combo & flourish timers
	if dt > 0.0:
		if _bell_combo_window > 0.0 and _float_prop(player, &"attack_timer") <= 0.0:
			_bell_combo_window = maxf(0.0, _bell_combo_window - dt)
			if _bell_combo_window <= 0.0:
				_bell_combo_count = 0
		if crest_flourish_timer > 0.0:
			crest_flourish_timer = maxf(0.0, crest_flourish_timer - dt)
			if crest_flourish_timer <= 0.0:
				_override_crest = ""

	# Track Bell Reaper 3-hit horizontal basic swing chain
	var atk_timer := _float_prop(player, &"attack_timer")
	var active_skill_val: Variant = player.get("active_skill")
	var skill_empty: bool = not (active_skill_val is Dictionary) or (active_skill_val as Dictionary).is_empty()
	var move_id := CREST_MOVESETS.current_move_id(player)
	if atk_timer > _prev_attack_timer + 0.02:
		var cur_atk := StringName(player.get("current_attack"))
		var atk_dir: Vector2 = player.get("current_attack_direction") if player.get("current_attack_direction") is Vector2 else Vector2.RIGHT
		if skill_empty and cur_crest == "bell" and cur_atk == &"attack_2" and absf(atk_dir.y) <= 0.5 and move_id == &"":
			_bell_combo_count = (_bell_combo_count + 1) % 3 if _bell_combo_window > 0.0 else 0
			_bell_combo_window = _float_prop(player, &"attack_duration", 0.48) + _float_prop(player, &"COMBO_WINDOW_TIME", 0.45)
		elif cur_crest != "bell":
			_bell_combo_count = 0
	_prev_attack_timer = atk_timer

	# Check hard v1 state overrides: death, hurt, heal, guard, dash, phase, wall_slide, mantle, active skill
	var death_t := _float_prop(player, &"death_timer")
	var hp_val := int(_float_prop(player, &"hp", 1.0))
	var hurt_t := _float_prop(player, &"hurt_timer")
	var early_hurt := _float_prop(player, &"EARLY_HURT_RECOVERY_TIME", 0.15)
	var guard_grace := _flag_prop(player, &"guard_contact_grace")
	var in_hurt := src_sprite.animation == &"hurt" or hurt_t > early_hurt or guard_grace
	var on_floor := _bool_prop(player, &"is_on_floor") if player.has_method("is_on_floor") else true

	if death_t > 0.0 or hp_val <= 0 or in_hurt \
			or _float_prop(player, &"heal_timer") > 0.0 \
			or _float_prop(player, &"guard_timer") > 0.0 \
			or _float_prop(player, &"dash_timer") > 0.0 \
			or _flag_prop(player, &"phase_active") \
			or (_flag_prop(player, &"wall_sliding") and not on_floor) \
			or _float_prop(player, &"ledge_mantle_timer") > 0.0 \
			or not skill_empty:
		_clear_transient_states()
		_deactivate(player)
		return

	var effective_crest := _override_crest if not _override_crest.is_empty() else cur_crest
	var desired_anim: StringName = &"none"
	var desired_frame: int = 0
	var desired_flip_h: bool = src_sprite.flip_h
	var desired_rotation: float = 0.0

	# 1. Combat Needle-Harpoon (harpoon_throw 4f -> harpoon_zip 4f)
	var is_harpoon := _flag_prop(player, &"grapple_is_combat_harpoon") and _float_prop(player, &"grapple_timer") > 0.0
	if is_harpoon:
		var g_timeout := _float_prop(player, &"grapple_timeout", 0.60)
		var g_rem := _float_prop(player, &"grapple_timer")
		var by_timer := maxf(0.0, g_timeout - g_rem)
		if not _was_harpoon:
			_was_harpoon = true
			_harpoon_elapsed = by_timer
		else:
			_harpoon_elapsed = maxf(_harpoon_elapsed + dt, by_timer)
		_repose_phase = &"none"
		crest_flourish_timer = 0.0
		var pull_dir: Vector2 = player.get("grapple_pull_dir") if player.get("grapple_pull_dir") is Vector2 else Vector2.ZERO
		if absf(pull_dir.x) > 0.05:
			desired_flip_h = pull_dir.x < 0.0
		if _harpoon_elapsed < HARPOON_THROW_WINDOW:
			desired_anim = &"harpoon_throw"
			desired_frame = clampi(int((_harpoon_elapsed / HARPOON_THROW_WINDOW) * 4.0), 0, 3)
		else:
			desired_anim = &"harpoon_zip"
			desired_frame = posmod(int(floor((_harpoon_elapsed - HARPOON_THROW_WINDOW) * 24.0)), 4)
			if pull_dir.length_squared() > 0.04:
				var sign_x := -1.0 if desired_flip_h else 1.0
				desired_rotation = clampf(atan2(pull_dir.y, absf(pull_dir.x)), -0.32, 0.32) * sign_x
		_apply_active_pose(player, src_sprite, desired_anim, desired_frame, desired_flip_h, desired_rotation, effective_crest)
		return
	else:
		_was_harpoon = false
		_harpoon_elapsed = 0.0

	# 2. 43° Diagonal Dive-Slash (dive_slash_43 5f) & Swallow Vault Flip (dive_vault_flip 5f)
	var dive_phase := CREST_MOVESETS.current_dive_phase(player)
	var pogo_paid := _flag_prop(player, &"attack_pogo_paid")
	if move_id == &"crimson_dive":
		_repose_phase = &"none"
		crest_flourish_timer = 0.0
		if dive_phase == &"vault_flip" or pogo_paid:
			if dive_vault_timer <= 0.0:
				dive_vault_timer = DIVE_VAULT_VISUAL_DURATION
		elif not on_floor and atk_timer > 0.0:
			dive_vault_timer = 0.0
			desired_anim = &"dive_slash_43"
			var atk_dur := maxf(_float_prop(player, &"attack_duration", 0.34), 0.01)
			var elapsed := atk_dur - atk_timer
			var windup := maxf(_float_prop(player, &"attack_windup", 0.035), 0.005)
			var act_time := maxf(_float_prop(player, &"attack_active_time", 0.215), 0.01)
			if dive_phase == &"windup" or elapsed < windup:
				desired_frame = 0
			elif dive_phase == &"active_dive" or elapsed <= windup + act_time:
				var act_u := clampf((elapsed - windup) / minf(act_time, 0.13), 0.0, 0.999)
				desired_frame = 1 + clampi(int(act_u * 3.0), 0, 2)
			else:
				desired_frame = 4
			_apply_active_pose(player, src_sprite, desired_anim, desired_frame, desired_flip_h, 0.0, effective_crest)
			return

	if dive_vault_timer > 0.0:
		var jumped_now := _flag_prop(player, &"jumped_this_frame")
		var new_non_vault_attack := atk_timer > 0.0 and dive_phase != &"vault_flip" and not pogo_paid
		if on_floor or jumped_now or new_non_vault_attack or _float_prop(player, &"grapple_timer") > 0.0:
			dive_vault_timer = 0.0
		else:
			if dt > 0.0:
				dive_vault_timer = maxf(0.0, dive_vault_timer - dt)
			if dive_vault_timer > 0.0:
				var vault_u := clampf(1.0 - dive_vault_timer / DIVE_VAULT_VISUAL_DURATION, 0.0, 0.999)
				desired_anim = &"dive_vault_flip"
				desired_frame = clampi(int(vault_u * 5.0), 0, 4)
				_apply_active_pose(player, src_sprite, desired_anim, desired_frame, desired_flip_h, 0.0, effective_crest)
				return

	# 3. 3-Hit Combo 3rd-Stage Finisher (combo_finisher_3 6f, Crest-Adaptive)
	if atk_timer > 0.0 and skill_empty:
		var cur_atk := StringName(player.get("current_attack"))
		var atk_dir: Vector2 = player.get("current_attack_direction") if player.get("current_attack_direction") is Vector2 else Vector2.RIGHT
		var combo_step_val := int(_float_prop(player, &"combo_step", 0.0))
		var is_finisher_3 := false
		if absf(atk_dir.y) <= 0.5:
			if move_id in [&"crimson_finisher", &"salt_beam_finisher"]:
				is_finisher_3 = true
			elif cur_atk == &"attack_1" and combo_step_val == 2 and move_id == &"":
				is_finisher_3 = true
			elif cur_crest == "bell" and cur_atk == &"attack_2" and (_bell_combo_count == 2 or combo_step_val == 2) and move_id == &"":
				is_finisher_3 = true
		if is_finisher_3:
			_repose_phase = &"none"
			crest_flourish_timer = 0.0
			var dur := maxf(_float_prop(player, &"attack_duration", 0.28), 0.01)
			var el := dur - atk_timer
			var wu := maxf(_float_prop(player, &"attack_windup", 0.04), 0.005)
			var ac := maxf(_float_prop(player, &"attack_active_time", 0.14), 0.01)
			var rec_start := wu + ac
			var prog := 0.0
			if el < wu:
				prog = (el / wu) / 3.0
			elif el <= rec_start:
				prog = (1.0 + (el - wu) / ac) / 3.0
			else:
				prog = (2.0 + (el - rec_start) / maxf(dur - rec_start, 0.01)) / 3.0
			desired_anim = &"combo_finisher_3"
			desired_frame = clampi(int(prog * 6.0), 0, 5)
			_apply_active_pose(player, src_sprite, desired_anim, desired_frame, desired_flip_h, 0.0, effective_crest)
			return
		# Standard v1 attack (attack_1 hits 1-2, attack_2 hits 1-2, directional slashes, hook_throw)
		_repose_phase = &"none"
		crest_flourish_timer = 0.0
		_deactivate(player)
		return

	# Ordinary anchor grapple or grapple recovery stays on v1 sprite
	if _float_prop(player, &"grapple_timer") > 0.0 or _float_prop(player, &"grapple_recovery_timer") > 0.0:
		_repose_phase = &"none"
		crest_flourish_timer = 0.0
		_deactivate(player)
		return

	# 4. Skid-Backflip (skid_backflip 6f)
	var backflip_flag := _flag_prop(player, &"skid_backflip_active") and not on_floor
	if backflip_flag:
		if not _was_skid_backflip:
			_was_skid_backflip = true
			_skid_backflip_elapsed = 0.0
			skid_backflip_timer = SKID_BACKFLIP_VISUAL_DURATION
		elif _flag_prop(player, &"jumped_this_frame") and not _flag_prop(player, &"air_jump_available"):
			# Double-jump cancels out of skid backflip into standard air jump
			_was_skid_backflip = false
			skid_backflip_timer = 0.0
		else:
			_skid_backflip_elapsed += dt
			skid_backflip_timer = maxf(0.001, SKID_BACKFLIP_VISUAL_DURATION - _skid_backflip_elapsed)
		if skid_backflip_timer > 0.0:
			_repose_phase = &"none"
			crest_flourish_timer = 0.0
			desired_anim = &"skid_backflip"
			desired_frame = clampi(int((_skid_backflip_elapsed / SKID_BACKFLIP_VISUAL_DURATION) * 6.0), 0, 5)
			_apply_active_pose(player, src_sprite, desired_anim, desired_frame, desired_flip_h, 0.0, effective_crest)
			return
	else:
		_was_skid_backflip = false
		_skid_backflip_elapsed = 0.0
		if on_floor:
			skid_backflip_timer = 0.0
		elif skid_backflip_timer > 0.0:
			skid_backflip_timer = maxf(0.0, skid_backflip_timer - dt)
			if skid_backflip_timer > 0.0:
				var bf_u := clampf(1.0 - skid_backflip_timer / SKID_BACKFLIP_VISUAL_DURATION, 0.0, 0.999)
				desired_anim = &"skid_backflip"
				desired_frame = clampi(int(bf_u * 6.0), 0, 5)
				_apply_active_pose(player, src_sprite, desired_anim, desired_frame, desired_flip_h, 0.0, effective_crest)
				return

	# 5. Skid-Brake (skid_brake 4f)
	var skid_t := _float_prop(player, &"sprint_skid_timer")
	if on_floor and skid_t > 0.0:
		_repose_phase = &"none"
		crest_flourish_timer = 0.0
		var skid_win := maxf(_float_prop(player, &"SPRINT_SKID_WINDOW", 0.14), 0.01)
		var skid_u := clampf(1.0 - skid_t / skid_win, 0.0, 0.999)
		var skid_dir := int(_float_prop(player, &"sprint_skid_dir", 0.0))
		# Slide momentum travels opposite to sprint_skid_dir; brace needle forward into the slide
		if skid_dir != 0:
			desired_flip_h = (-skid_dir) < 0
		desired_anim = &"skid_brake"
		desired_frame = clampi(int(skid_u * 4.0), 0, 3)
		_apply_active_pose(player, src_sprite, desired_anim, desired_frame, desired_flip_h, 0.0, effective_crest)
		return

	# 6. Hold-Sprint Loop (sprint_loop 8f)
	var sprinting := _flag_prop(player, &"hold_sprinting") or _flag_prop(player, &"is_sprinting")
	var motion_spd := _float_prop(player, &"ground_motion_speed")
	var eps := _float_prop(player, &"GROUND_MOTION_EPSILON", 1.0)
	if on_floor and sprinting and (motion_spd > eps or not player.is_physics_processing()):
		_repose_phase = &"none"
		crest_flourish_timer = 0.0
		var phase := _float_prop(player, &"run_cycle_phase")
		if motion_spd <= eps and dt > 0.0:
			_sprint_fallback_phase = fposmod(_sprint_fallback_phase + dt * 2.5, 1.0)
			phase = _sprint_fallback_phase
		else:
			_sprint_fallback_phase = phase
		if motion_spd > eps:
			desired_flip_h = _float_prop(player, &"ground_motion_x") < 0.0
		desired_anim = &"sprint_loop"
		desired_frame = posmod(int(floor(phase * 8.0)), 8)
		_apply_active_pose(player, src_sprite, desired_anim, desired_frame, desired_flip_h, 0.0, effective_crest)
		return

	# 7. Shrine Repose (shrine_sit_enter 3f -> shrine_sit_loop 4f -> shrine_sit_stand 3f)
	if _repose_phase != &"none":
		var move_in := float(player.call("_move_axis")) if player.has_method("_move_axis") else 0.0
		var vx := 0.0
		var vel_val: Variant = player.get("velocity")
		if vel_val is Vector2:
			vx = absf((vel_val as Vector2).x)
		if not on_floor or _flag_prop(player, &"jumped_this_frame"):
			_repose_phase = &"none"
			_repose_timer = 0.0
		elif _repose_phase in [&"enter", &"loop"] and (absf(move_in) > 0.1 or motion_spd > eps or vx > 8.0):
			if motion_spd > 42.0:
				_repose_phase = &"none"
				_repose_timer = 0.0
			else:
				_repose_phase = &"stand"
				_repose_timer = 0.0
		if _repose_phase != &"none":
			_repose_timer += dt
			if _repose_phase == &"enter":
				if _repose_timer >= SHRINE_ENTER_DURATION:
					_repose_phase = &"loop"
					_repose_timer = 0.0
					desired_anim = &"shrine_sit_loop"
					desired_frame = 0
				else:
					desired_anim = &"shrine_sit_enter"
					desired_frame = clampi(int((_repose_timer / SHRINE_ENTER_DURATION) * 3.0), 0, 2)
				_apply_active_pose(player, src_sprite, desired_anim, desired_frame, desired_flip_h, 0.0, effective_crest)
				return
			elif _repose_phase == &"loop":
				desired_anim = &"shrine_sit_loop"
				desired_frame = posmod(int(floor(_repose_timer * 5.5)), 4)
				_apply_active_pose(player, src_sprite, desired_anim, desired_frame, desired_flip_h, 0.0, effective_crest)
				return
			elif _repose_phase == &"stand":
				if motion_spd > 42.0 or _repose_timer >= SHRINE_STAND_DURATION:
					_repose_phase = &"none"
					_repose_timer = 0.0
				else:
					desired_anim = &"shrine_sit_stand"
					desired_frame = clampi(int((_repose_timer / SHRINE_STAND_DURATION) * 3.0), 0, 2)
					_apply_active_pose(player, src_sprite, desired_anim, desired_frame, desired_flip_h, 0.0, effective_crest)
					return

	# 8. Crest Switch Flourish (crest_flourish 4f)
	if crest_flourish_timer > 0.0:
		var move_in := float(player.call("_move_axis")) if player.has_method("_move_axis") else 0.0
		if not on_floor or motion_spd > eps or absf(move_in) > 0.1:
			crest_flourish_timer = 0.0
			_override_crest = ""
		else:
			var fl_u := clampf(1.0 - crest_flourish_timer / CREST_FLOURISH_DURATION, 0.0, 0.999)
			desired_anim = &"crest_flourish"
			desired_frame = clampi(int(fl_u * 4.0), 0, 3)
			_apply_active_pose(player, src_sprite, desired_anim, desired_frame, desired_flip_h, 0.0, effective_crest)
			return

	_deactivate(player)


func _apply_active_pose(
	player: Node,
	src_sprite: AnimatedSprite2D,
	anim_name: StringName,
	frame_idx: int,
	flip: bool,
	rot: float,
	crest_key: String
) -> void:
	var variant := CELS.normalize_crest_variant(crest_key)
	current_crest_variant = variant
	var target_frames := CELS.get_lazy_frames(variant, anim_name)
	if target_frames.get_frame_count(anim_name) == 0:
		_deactivate(player)
		return
	if sprite_frames != target_frames:
		sprite_frames = target_frames
	if animation != anim_name:
		animation = anim_name
	pause()
	var count := sprite_frames.get_frame_count(anim_name)
	set_frame_and_progress(clampi(frame_idx, 0, maxi(0, count - 1)), 0.0)

	var base_init := _flag_prop(player, &"sprite_base_initialized")
	position = (player.get("sprite_base_position") as Vector2) if base_init else src_sprite.position
	scale = (player.get("sprite_base_scale") as Vector2) if base_init else src_sprite.scale
	offset = Vector2.ZERO
	rotation = rot
	flip_h = flip
	flip_v = src_sprite.flip_v
	modulate = src_sprite.modulate
	texture_filter = src_sprite.texture_filter

	active = true
	current_state = anim_name
	visible = true

	# Hide main v1 sprite via self_modulate.a = 0.0 while strictly preserving src_sprite.material == player.flash_material
	if src_sprite.self_modulate.a != 0.0:
		src_sprite.self_modulate = Color(src_sprite.self_modulate.r, src_sprite.self_modulate.g, src_sprite.self_modulate.b, 0.0)
	var gr: Variant = player.get("grounded_run")
	if gr is Node2D and is_instance_valid(gr):
		var gr_node := gr as Node2D
		if gr_node.visible:
			gr_node.visible = false
			_suppressed_grounded_run = true

	_sync_materials(player)


func _deactivate(player: Node) -> void:
	if not active and not _suppressed_grounded_run and not visible:
		current_state = &"none"
		return
	active = false
	current_state = &"none"
	visible = false
	_restore_player_sprite(player)


func _restore_player_sprite(player: Node) -> void:
	var src_sprite: AnimatedSprite2D = player.get("sprite") as AnimatedSprite2D
	if src_sprite != null and is_instance_valid(src_sprite):
		if src_sprite.self_modulate.a != 1.0:
			src_sprite.self_modulate = Color(src_sprite.self_modulate.r, src_sprite.self_modulate.g, src_sprite.self_modulate.b, 1.0)
	if _suppressed_grounded_run:
		_suppressed_grounded_run = false
		var gr: Variant = player.get("grounded_run")
		if gr is Node2D and is_instance_valid(gr):
			var gr_node := gr as Node2D
			gr_node.visible = _flag_prop(gr_node, &"active")


func _sync_materials(player: Node) -> void:
	if _rig_material == null:
		return
	var src_mat: ShaderMaterial = player.get("flash_material") as ShaderMaterial
	if src_mat == null:
		var sp: AnimatedSprite2D = player.get("sprite") as AnimatedSprite2D
		if sp != null:
			src_mat = sp.material as ShaderMaterial
	if src_mat == null:
		return
	_rig_material.set_shader_parameter("hide_source", false)
	for key in ["presentation_alpha", "flash_amount", "flash_color", "ambient_tint", "rim_strength", "rim_color", "rim_dir", "foot_shade"]:
		_rig_material.set_shader_parameter(key, src_mat.get_shader_parameter(key))


static func _float_prop(obj: Object, prop: StringName, fallback: float = 0.0) -> float:
	var raw: Variant = obj.get(prop)
	if raw is float or raw is int:
		return float(raw)
	return fallback


static func _flag_prop(obj: Object, prop: StringName) -> bool:
	return obj != null and obj.get(prop) == true


static func _bool_prop(obj: Object, method_or_prop: StringName) -> bool:
	if obj == null:
		return false
	if obj.has_method(method_or_prop):
		return obj.call(method_or_prop) == true
	return obj.get(method_or_prop) == true
