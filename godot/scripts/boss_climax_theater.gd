extends Node2D
## Silksong-benchmarked Boss encounter climax theater controller (WP-R10-3):
##   Beat A. Poise-Break Stagger Rupture: expanding forged-brass & crimson-silk double
##           shock-ring, 10 radial fractured poise-seal shards with cubic deceleration,
##           pulsing golden-ivory ground kneel ring + rising exhaustion breath wisps across
##           the 1.85s safe punish/Bind window, and subtle player.feel camera micro-nudge.
##   Beat B. Chapter-Themed Phase 2 & Phase 3 Awakening Surges across all 6 Bosses
##           (plus silent_crown_core Phase 3 crimson-gold harmonic triad).
##   Beat C. Physical Arena Gate Lock (metallic dust wave & crimson warded seal glyph)
##           and Unseal Flourish (ceremonial parting brass & crimson-silk sparks).
## Strictly read-only observation of boss_actor; zero CollisionObject2D and zero Particles2D.

const LEVEL_HOST := preload("res://scripts/level_host.gd")
const DECORATIVE_MOTION := preload("res://scripts/decorative_motion.gd")

const CONTROLLER_NAME := "BossClimaxTheater"
const MAX_REDUCED_ALPHA := 0.38
const RUPTURE_DURATION := 0.62
const RUPTURE_SHARD_COUNT := 10
const KNEEL_WISP_COUNT := 6
const SURGE_DURATION := 1.05
const SURGE_PHASE3_DURATION := 1.22
const GATE_LOCK_DURATION := 0.88
const GATE_UNSEAL_DURATION := 0.96
const GATE_SPARK_COUNT := 14
const STAGGER_CAMERA_TRAUMA := 0.09

const COL_BRASS := Color(0.95, 0.78, 0.44, 1.0)
const COL_ANTIQUE_COPPER := Color(0.76, 0.56, 0.36, 1.0)
const COL_CRIMSON_SILK := Color(0.91, 0.21, 0.31, 1.0)
const COL_IVORY_BONE := Color(0.97, 0.92, 0.81, 1.0)
const COL_COLD_IRON := Color(0.50, 0.57, 0.62, 1.0)
const COL_OBSIDIAN_INK := Color(0.06, 0.05, 0.08, 1.0)

const PHASE_SURGE_THEMES := {
	"rust_crown_guardian": "ch01_matriarch_bell_spore",
	"sunken_hammer_smith": "ch02_apostle_thread_forge",
	"saltwhite_contract_judge": "ch03_warlord_salt_cross",
	"broken_string_gardener": "ch04_bishop_thorn_pollen",
	"silent_pilgrim_commander": "ch05_bride_mirror_moon",
	"silent_crown_core": "ch06_crown_harmonic_keyhole",
}

var level_ref: WeakRef = null
var boss_ref: WeakRef = null
var _motion := DECORATIVE_MOTION.new()

# Observed read-only Boss snapshot tracking
var _observed_boss_id: int = 0
var _prev_hp: int = 0
var _prev_max_hp: int = 1
var _prev_trip_timer: float = 0.0
var _prev_stagger_cooldown: float = 0.0
var _prev_stagger_meter: float = 0.0
var _prev_battle_phase: int = 1
var _prev_phase_pause: float = 0.0
var _boss_core_world: Vector2 = Vector2.ZERO
var _boss_floor_world: Vector2 = Vector2.ZERO

# Beat A — Poise-Break Stagger Rupture & Kneel Aura state
var stagger_rupture_active: bool = false
var stagger_kneel_active: bool = false
var stagger_rupture_count: int = 0
var rupture_elapsed: float = 0.0
var kneel_elapsed: float = 0.0
var last_rupture_origin: Vector2 = Vector2.ZERO
var last_rupture_peak_alpha: float = 0.0
var last_rupture_used_flash: bool = false
var last_rupture_nudged_camera: bool = false
var _rupture_flash_allowed: bool = true
var _shard_angles := PackedFloat32Array()
var _shard_distances := PackedFloat32Array()
var _shard_spins := PackedFloat32Array()
var _shard_scales := PackedFloat32Array()
var _wisp_phases := PackedFloat32Array()
var _wisp_offsets_x := PackedFloat32Array()
var _wisp_speeds := PackedFloat32Array()

# Beat B — Chapter-Themed Phase Awakening Surge state
var phase_surge_active: bool = false
var phase_surge_count: int = 0
var surge_elapsed: float = 0.0
var surge_duration: float = SURGE_DURATION
var last_surge_boss_kind: String = ""
var last_surge_theme_id: String = ""
var last_surge_phase: int = 0
var last_surge_origin: Vector2 = Vector2.ZERO
var last_surge_peak_alpha: float = 0.0
var last_surge_used_flash: bool = false
var phase_surge_history: Array[Dictionary] = []
var _surge_flash_allowed: bool = true

# Beat C — Physical Arena Gate Lock & Unseal Flourish state
var gate_lock_count: int = 0
var gate_unseal_count: int = 0
var last_gate_mode: String = ""
var last_gate_peak_alpha: float = 0.0
var _gate_effects: Array[Dictionary] = []

# Diagnostics & Accessibility telemetry
var reset_count: int = 0
var last_drawn_peak_alpha: float = 0.0
var redraw_request_count: int = 0


func _init() -> void:
	name = CONTROLLER_NAME
	z_index = 14
	_shard_angles.resize(RUPTURE_SHARD_COUNT)
	_shard_distances.resize(RUPTURE_SHARD_COUNT)
	_shard_spins.resize(RUPTURE_SHARD_COUNT)
	_shard_scales.resize(RUPTURE_SHARD_COUNT)
	for i in RUPTURE_SHARD_COUNT:
		var base_ang := float(i) * TAU / float(RUPTURE_SHARD_COUNT)
		var jitter := sin(float(i * 7 + 3) * 1.41) * 0.13
		_shard_angles[i] = base_ang + jitter
		_shard_distances[i] = 94.0 + float((i * 5) % 4) * 16.0
		_shard_spins[i] = (1.65 + float(i % 3) * 0.45) * (1.0 if i % 2 == 0 else -1.0)
		_shard_scales[i] = 0.86 + float(i % 3) * 0.18
	_wisp_phases.resize(KNEEL_WISP_COUNT)
	_wisp_offsets_x.resize(KNEEL_WISP_COUNT)
	_wisp_speeds.resize(KNEEL_WISP_COUNT)
	for i in KNEEL_WISP_COUNT:
		_wisp_phases[i] = float(i) / float(KNEEL_WISP_COUNT)
		_wisp_offsets_x[i] = -32.0 + float(i) * 12.8
		_wisp_speeds[i] = 0.58 + float(i % 3) * 0.14


func _exit_tree() -> void:
	reset_all(false)


static func ensure(level: Node) -> Node2D:
	if not is_instance_valid(level):
		return null
	var host := LEVEL_HOST.region_parent(level)
	if not is_instance_valid(host):
		return null
	var existing := host.get_node_or_null(CONTROLLER_NAME) as Node2D
	if existing != null and is_instance_valid(existing) and not existing.is_queued_for_deletion():
		if existing.has_method("bind_level"):
			existing.bind_level(level)
		return existing
	var instance := new()
	instance.bind_level(level)
	host.add_child(instance)
	return instance


static func attach_to_boss(host: Node, boss_actor: Node, level: Node = null) -> Node2D:
	var target_host: Node = host
	if is_instance_valid(level) and (target_host == null or target_host == level):
		target_host = LEVEL_HOST.region_parent(level)
	if not is_instance_valid(target_host):
		if is_instance_valid(boss_actor) and is_instance_valid(boss_actor.get_parent()):
			target_host = boss_actor.get_parent()
		else:
			return null
	var existing := target_host.get_node_or_null(CONTROLLER_NAME) as Node2D
	if existing == null or not is_instance_valid(existing) or existing.is_queued_for_deletion():
		existing = new()
		target_host.add_child(existing)
	var resolved_level: Node = level
	if not is_instance_valid(resolved_level):
		resolved_level = LEVEL_HOST.of(boss_actor) if is_instance_valid(boss_actor) else target_host
	existing.bind_boss(boss_actor, resolved_level)
	return existing


static func find_controller(level_or_host: Node) -> Node2D:
	if not is_instance_valid(level_or_host):
		return null
	var host := LEVEL_HOST.region_parent(level_or_host)
	if is_instance_valid(host):
		var found := host.get_node_or_null(CONTROLLER_NAME) as Node2D
		if found != null and not found.is_queued_for_deletion():
			return found
	var direct := level_or_host.get_node_or_null(CONTROLLER_NAME) as Node2D
	if direct != null and not direct.is_queued_for_deletion():
		return direct
	return LEVEL_HOST.find(level_or_host, CONTROLLER_NAME) as Node2D


static func notify_arena_gate_transition(level: Node, locked: bool, gate_rects: Array) -> Node2D:
	if not is_instance_valid(level) or gate_rects.is_empty():
		return null
	var ctrl := ensure(level)
	if ctrl != null and ctrl.has_method("stage_gate_flourish"):
		ctrl.stage_gate_flourish(locked, gate_rects)
	return ctrl


static func theme_for_boss(boss_kind: String, target_phase: int = 2) -> String:
	if boss_kind == "silent_crown_core" and target_phase >= 3:
		return "ch06_crown_triad_p3"
	return String(PHASE_SURGE_THEMES.get(boss_kind, "ch01_matriarch_bell_spore"))


static func is_flash_enabled(level_node: Node, boss_node: Node = null) -> bool:
	var has_ui_acc := false
	if is_instance_valid(level_node):
		var ui: Variant = level_node.get("ui_shell")
		if is_instance_valid(ui) and ui is Node:
			var ui_acc: Variant = ui.get("accessibility")
			if ui_acc is Dictionary:
				has_ui_acc = true
				if not bool((ui_acc as Dictionary).get("flash_enabled", true)):
					return false
		if level_node.has_meta("accessibility"):
			var lv_acc: Variant = level_node.get_meta("accessibility", {})
			if lv_acc is Dictionary and not bool((lv_acc as Dictionary).get("flash_enabled", true)):
				return false
		var p_val: Variant = level_node.get("player")
		if is_instance_valid(p_val) and p_val is Node and p_val.has_meta("accessibility"):
			var p_acc: Variant = p_val.get_meta("accessibility", {})
			if p_acc is Dictionary:
				var p_dict := p_acc as Dictionary
				if (not has_ui_acc or p_dict.size() <= 4) and not bool(p_dict.get("flash_enabled", true)):
					return false
	if is_instance_valid(boss_node):
		if boss_node.has_meta("accessibility"):
			var b_acc: Variant = boss_node.get_meta("accessibility", {})
			if b_acc is Dictionary and not bool((b_acc as Dictionary).get("flash_enabled", true)):
				return false
		if not has_ui_acc and boss_node.is_inside_tree():
			var tree_p := boss_node.get_tree().get_first_node_in_group("player")
			if is_instance_valid(tree_p) and tree_p.has_meta("accessibility"):
				var tp_acc: Variant = tree_p.get_meta("accessibility", {})
				if tp_acc is Dictionary and not bool((tp_acc as Dictionary).get("flash_enabled", true)):
					return false
	return true


func bind_level(level: Node) -> void:
	if is_instance_valid(level):
		level_ref = weakref(level)
		var live_boss: Variant = level.get("boss_actor")
		if is_instance_valid(live_boss) and live_boss is Node:
			bind_boss(live_boss as Node, level)


func bind_boss(boss_actor: Node, level: Node = null) -> void:
	if is_instance_valid(level):
		level_ref = weakref(level)
	if not is_instance_valid(boss_actor):
		boss_ref = null
		_observed_boss_id = 0
		_clear_boss_transients()
		return
	boss_ref = weakref(boss_actor)
	var new_id := boss_actor.get_instance_id()
	if new_id != _observed_boss_id:
		_clear_boss_transients()
		_seed_boss_baseline(boss_actor)


func _seed_boss_baseline(boss_actor: Node) -> void:
	_observed_boss_id = boss_actor.get_instance_id()
	_prev_hp = int(boss_actor.get("hp")) if boss_actor.get("hp") != null else 1
	_prev_max_hp = maxi(1, int(boss_actor.get("max_hp")) if boss_actor.get("max_hp") != null else 1)
	_prev_trip_timer = float(boss_actor.get("trip_timer")) if boss_actor.get("trip_timer") != null else 0.0
	_prev_stagger_cooldown = float(boss_actor.get("boss_stagger_cooldown")) if boss_actor.get("boss_stagger_cooldown") != null else 0.0
	_prev_stagger_meter = float(boss_actor.get("boss_stagger_meter")) if boss_actor.get("boss_stagger_meter") != null else 0.0
	_prev_battle_phase = maxi(1, int(boss_actor.get("battle_phase")) if boss_actor.get("battle_phase") != null else 1)
	_prev_phase_pause = float(boss_actor.get("phase_pause")) if boss_actor.get("phase_pause") != null else 0.0
	_sync_boss_world_anchors(boss_actor)


func _sync_boss_world_anchors(boss_actor: Node) -> void:
	if boss_actor is Node2D:
		var pos := (boss_actor as Node2D).global_position
		var g_clear: Variant = boss_actor.get("ground_clearance")
		var clearance := float(g_clear) if (g_clear is float or g_clear is int) else 40.0
		_boss_core_world = pos + Vector2(0.0, -28.0)
		_boss_floor_world = pos + Vector2(0.0, clearance)


func _level() -> Node:
	if level_ref != null:
		var lv: Variant = level_ref.get_ref()
		if is_instance_valid(lv) and lv is Node:
			return lv as Node
	return LEVEL_HOST.of(self)


func _boss() -> Node:
	if boss_ref != null:
		var b: Variant = boss_ref.get_ref()
		if is_instance_valid(b) and b is Node and not (b as Node).is_queued_for_deletion():
			return b as Node
	var lv := _level()
	if is_instance_valid(lv):
		var lb: Variant = lv.get("boss_actor")
		if is_instance_valid(lb) and lb is Node and not (lb as Node).is_queued_for_deletion():
			boss_ref = weakref(lb)
			return lb as Node
	return null


func _player() -> Node2D:
	var lv := _level()
	if is_instance_valid(lv):
		var p: Variant = lv.get("player")
		if is_instance_valid(p) and p is Node2D:
			return p as Node2D
	if is_inside_tree():
		var tp := get_tree().get_first_node_in_group("player")
		if is_instance_valid(tp) and tp is Node2D:
			return tp as Node2D
	return null


func _request_redraw() -> void:
	redraw_request_count += 1
	queue_redraw()


func reset_all(redraw_after: bool = true) -> void:
	_clear_boss_transients(false)
	_gate_effects.clear()
	if redraw_after and is_inside_tree():
		_request_redraw()


func _clear_boss_transients(redraw_after: bool = true) -> void:
	var had_any := stagger_rupture_active or stagger_kneel_active or phase_surge_active
	stagger_rupture_active = false
	stagger_kneel_active = false
	phase_surge_active = false
	rupture_elapsed = 0.0
	kneel_elapsed = 0.0
	surge_elapsed = 0.0
	if had_any and redraw_after and is_inside_tree():
		_request_redraw()


func has_any_active_effect() -> bool:
	return stagger_rupture_active or stagger_kneel_active or phase_surge_active or not _gate_effects.is_empty()


func has_active_gate_flourish(mode_filter: String = "") -> bool:
	if mode_filter.is_empty():
		return not _gate_effects.is_empty()
	for eff: Dictionary in _gate_effects:
		if String(eff.get("mode", "")) == mode_filter:
			return true
	return false


func active_gate_flourish_count() -> int:
	return _gate_effects.size()


func _active_local_bounds() -> Array[Rect2]:
	var bounds: Array[Rect2] = []
	if stagger_rupture_active or stagger_kneel_active or phase_surge_active:
		var local_c := _world_to_local(_boss_core_world)
		bounds.append(Rect2(local_c - Vector2(520.0, 420.0), Vector2(1040.0, 840.0)))
	for eff: Dictionary in _gate_effects:
		var r: Rect2 = eff.get("rect", Rect2())
		if r.has_area():
			var local_tl := _world_to_local(r.position)
			bounds.append(Rect2(local_tl - Vector2(280.0, 220.0), r.size + Vector2(560.0, 440.0)))
	return bounds


func _can_advance_lifecycle() -> bool:
	if not is_inside_tree() or not is_visible_in_tree() or not can_process():
		return false
	var tree := get_tree()
	if tree != null and tree.paused:
		return false
	var lv := _level()
	if is_instance_valid(lv):
		if bool(lv.get("world_loading")) or bool(lv.get("chapter_transitioning")):
			return false
		var overlay: Variant = lv.get("active_overlay")
		if overlay is String and not (overlay as String).is_empty():
			return false
		var ui: Variant = lv.get("ui_shell")
		if is_instance_valid(ui) and ui is Node and ui.has_method("has_modal_window") and bool(ui.has_modal_window()):
			return false
	var p := _player()
	if p != null:
		if bool(p.get("ui_input_locked")):
			return false
		if "hp" in p and int(p.get("hp")) <= 0:
			return false
	return true


func should_step_motion() -> bool:
	if not DECORATIVE_MOTION.enabled:
		return false
	if not _can_advance_lifecycle():
		return false
	var bounds := _active_local_bounds()
	if bounds.is_empty():
		return false
	return _motion.active(self, bounds)


func observe_now() -> void:
	var lv := _level()
	if is_instance_valid(lv):
		if not bool(lv.get("demo_complete")) and bool(lv.get("pending_enemy_respawn")) and not bool(lv.get("boss_spawned")):
			if has_any_active_effect() or _observed_boss_id != 0:
				_observed_boss_id = 0
				reset_count += 1
				reset_all()
			return
	var boss := _boss()
	if boss == null:
		if _observed_boss_id != 0 or stagger_rupture_active or stagger_kneel_active or phase_surge_active:
			_observed_boss_id = 0
			_clear_boss_transients()
		return
	var is_dying := bool(boss.get("dying"))
	var cur_hp := int(boss.get("hp")) if boss.get("hp") != null else 0
	if is_dying or cur_hp <= 0:
		_clear_boss_transients()
		return

	var boss_id := boss.get_instance_id()
	if boss_id != _observed_boss_id:
		_clear_boss_transients()
		_seed_boss_baseline(boss)
		return

	var cur_max_hp := maxi(1, int(boss.get("max_hp")) if boss.get("max_hp") != null else 1)
	var cur_trip := float(boss.get("trip_timer")) if boss.get("trip_timer") != null else 0.0
	var cur_stagger_cd := float(boss.get("boss_stagger_cooldown")) if boss.get("boss_stagger_cooldown") != null else 0.0
	var cur_stagger_meter := float(boss.get("boss_stagger_meter")) if boss.get("boss_stagger_meter") != null else 0.0
	var cur_phase := maxi(1, int(boss.get("battle_phase")) if boss.get("battle_phase") != null else 1)
	var cur_phase_pause := float(boss.get("phase_pause")) if boss.get("phase_pause") != null else 0.0
	var cur_kind := String(boss.get("kind")) if boss.get("kind") != null else "rust_crown_guardian"

	var respawn_reset := cur_phase < _prev_battle_phase or (
		cur_hp == cur_max_hp
		and _prev_hp < cur_max_hp
		and cur_phase == 1
		and cur_trip <= 0.0
		and cur_stagger_cd <= 0.0
		and cur_stagger_meter <= 0.0
	)
	if respawn_reset:
		reset_count += 1
		_clear_boss_transients()
		_seed_boss_baseline(boss)
		return

	_sync_boss_world_anchors(boss)

	# Beat B — Phase 2 & Phase 3 Awakening Surge (1 -> 2, 2 -> 3)
	if cur_phase > _prev_battle_phase:
		for next_p in range(_prev_battle_phase + 1, cur_phase + 1):
			_trigger_phase_awakening_surge(boss, cur_kind, next_p - 1, next_p)

	# Beat A — Poise-Break Stagger Rupture (trip_timer jumps from <= 0 to >= 0.40 while boss_stagger_cooldown > 0)
	if _prev_trip_timer <= 0.0 and cur_trip >= 0.40 and cur_stagger_cd > 0.0:
		_trigger_stagger_rupture(boss)
	elif stagger_kneel_active and (cur_trip <= 0.0 or cur_phase_pause > 0.0):
		stagger_kneel_active = false
		kneel_elapsed = 0.0
		if not DECORATIVE_MOTION.enabled:
			stagger_rupture_active = false
			rupture_elapsed = 0.0
		_request_redraw()

	if not DECORATIVE_MOTION.enabled and phase_surge_active and cur_phase_pause <= 0.0 and _prev_phase_pause > 0.0:
		phase_surge_active = false
		surge_elapsed = 0.0
		_request_redraw()

	_prev_hp = cur_hp
	_prev_max_hp = cur_max_hp
	_prev_trip_timer = cur_trip
	_prev_stagger_cooldown = cur_stagger_cd
	_prev_stagger_meter = cur_stagger_meter
	_prev_battle_phase = cur_phase
	_prev_phase_pause = cur_phase_pause


func _trigger_stagger_rupture(boss: Node) -> void:
	var lv := _level()
	_rupture_flash_allowed = is_flash_enabled(lv, boss)
	var full_intensity := _rupture_flash_allowed and DECORATIVE_MOTION.enabled
	stagger_rupture_active = true
	stagger_kneel_active = true
	stagger_rupture_count += 1
	rupture_elapsed = 0.0
	kneel_elapsed = 0.0
	last_rupture_origin = _boss_core_world
	last_rupture_used_flash = full_intensity
	last_rupture_peak_alpha = 0.88 if full_intensity else MAX_REDUCED_ALPHA
	last_rupture_nudged_camera = _nudge_player_camera(STAGGER_CAMERA_TRAUMA, _rupture_flash_allowed)
	_request_redraw()


func _trigger_phase_awakening_surge(boss: Node, boss_kind: String, from_phase: int, to_phase: int) -> void:
	var lv := _level()
	_surge_flash_allowed = is_flash_enabled(lv, boss)
	var full_intensity := _surge_flash_allowed and DECORATIVE_MOTION.enabled
	var theme_id := theme_for_boss(boss_kind, to_phase)
	stagger_kneel_active = false
	kneel_elapsed = 0.0
	phase_surge_active = true
	phase_surge_count += 1
	surge_elapsed = 0.0
	surge_duration = SURGE_PHASE3_DURATION if to_phase >= 3 else SURGE_DURATION
	last_surge_boss_kind = boss_kind
	last_surge_theme_id = theme_id
	last_surge_phase = to_phase
	last_surge_origin = _boss_core_world
	last_surge_used_flash = full_intensity
	last_surge_peak_alpha = (0.92 if to_phase >= 3 else 0.86) if full_intensity else MAX_REDUCED_ALPHA
	phase_surge_history.append({
		"kind": boss_kind,
		"theme_id": theme_id,
		"from_phase": from_phase,
		"to_phase": to_phase,
		"peak_alpha": last_surge_peak_alpha,
		"used_flash": last_surge_used_flash,
	})
	_request_redraw()


func stage_gate_flourish(locked: bool, gate_rects: Array) -> void:
	var lv := _level()
	var flash_allowed := is_flash_enabled(lv, _boss())
	var full_intensity := flash_allowed and DECORATIVE_MOTION.enabled
	var mode := "lock" if locked else "unseal"
	var dur := GATE_LOCK_DURATION if locked else GATE_UNSEAL_DURATION
	# Replace any lingering gate effect on overlapping doorway seams so rapid lock/unlock resets never stack.
	for raw_rect in gate_rects:
		if not (raw_rect is Rect2):
			continue
		var new_rect := raw_rect as Rect2
		if not new_rect.has_area():
			continue
		for idx in range(_gate_effects.size() - 1, -1, -1):
			var old_rect: Rect2 = _gate_effects[idx].get("rect", Rect2())
			if old_rect.grow(8.0).intersects(new_rect):
				_gate_effects.remove_at(idx)
		_gate_effects.append({
			"mode": mode,
			"rect": new_rect,
			"elapsed": 0.0,
			"duration": dur,
			"flash_allowed": flash_allowed,
			"seed": hash("%s|%d|%d" % [mode, int(new_rect.position.x), int(new_rect.position.y)]),
		})
	if locked:
		gate_lock_count += 1
	else:
		gate_unseal_count += 1
	last_gate_mode = mode
	last_gate_peak_alpha = 0.84 if full_intensity else MAX_REDUCED_ALPHA
	_request_redraw()


func _nudge_player_camera(base_trauma: float, flash_allowed: bool) -> bool:
	if not DECORATIVE_MOTION.enabled or not flash_allowed:
		return false
	var p := _player()
	if p == null or not is_instance_valid(p) or bool(p.get("ui_input_locked")):
		return false
	var shake_scale := 1.0
	var lv := _level()
	if is_instance_valid(lv):
		var ui: Variant = lv.get("ui_shell")
		if is_instance_valid(ui) and ui is Node and ui.get("accessibility") is Dictionary:
			var ui_acc := ui.get("accessibility") as Dictionary
			var raw_ui_shake: Variant = ui_acc.get("camera_shake", 1.0)
			if raw_ui_shake is float or raw_ui_shake is int:
				shake_scale = minf(shake_scale, clampf(float(raw_ui_shake), 0.0, 1.0))
	if p.has_meta("accessibility"):
		var p_acc: Variant = p.get_meta("accessibility", {})
		if p_acc is Dictionary:
			var raw_p_shake: Variant = (p_acc as Dictionary).get("camera_shake", 1.0)
			if raw_p_shake is float or raw_p_shake is int:
				shake_scale = minf(shake_scale, clampf(float(raw_p_shake), 0.0, 1.0))
	if shake_scale <= 0.0:
		return false
	var feel_node: Variant = p.get("feel")
	if is_instance_valid(feel_node) and feel_node is Object and feel_node.has_method("add_trauma"):
		feel_node.add_trauma(base_trauma * shake_scale)
		return true
	return false


func _step_gate_effects(dt: float) -> bool:
	var expired_any := false
	for idx in range(_gate_effects.size() - 1, -1, -1):
		var eff: Dictionary = _gate_effects[idx]
		var next_t := float(eff.get("elapsed", 0.0)) + dt
		var dur := maxf(0.05, float(eff.get("duration", GATE_LOCK_DURATION)))
		if next_t >= dur:
			_gate_effects.remove_at(idx)
			expired_any = true
		else:
			eff["elapsed"] = next_t
			_gate_effects[idx] = eff
	return expired_any


func _process(delta: float) -> void:
	observe_now()
	if not has_any_active_effect():
		return
	if not is_finite(delta) or delta <= 0.0:
		return

	var dt := minf(delta, 0.1)
	if not DECORATIVE_MOTION.enabled:
		# Reduced motion keeps doorway flourishes static (zero intermediate redraws),
		# while still expiring finite lock/unseal cues once their duration elapses
		# during unpaused gameplay so sparks/rings never linger indefinitely.
		if not _gate_effects.is_empty() and _can_advance_lifecycle():
			if _step_gate_effects(dt):
				_request_redraw()
		return

	if not should_step_motion():
		return

	var need_redraw := false

	if stagger_rupture_active:
		rupture_elapsed += dt
		if rupture_elapsed >= RUPTURE_DURATION:
			stagger_rupture_active = false
			rupture_elapsed = 0.0
		need_redraw = true

	if stagger_kneel_active:
		kneel_elapsed += dt
		need_redraw = true

	if phase_surge_active:
		surge_elapsed += dt
		if surge_elapsed >= surge_duration:
			phase_surge_active = false
			surge_elapsed = 0.0
		need_redraw = true

	if not _gate_effects.is_empty():
		_step_gate_effects(dt)
		need_redraw = true

	if need_redraw:
		_request_redraw()


func _world_to_local(world_pt: Vector2) -> Vector2:
	if is_inside_tree():
		return to_local(world_pt)
	return world_pt - position


func _alpha_color(base: Color, raw_alpha: float, flash_allowed: bool) -> Color:
	var cap := 1.0 if (flash_allowed and DECORATIVE_MOTION.enabled) else MAX_REDUCED_ALPHA
	var a := clampf(raw_alpha, 0.0, cap)
	last_drawn_peak_alpha = maxf(last_drawn_peak_alpha, a)
	return Color(base.r, base.g, base.b, a)


func _draw() -> void:
	last_drawn_peak_alpha = 0.0
	if stagger_kneel_active:
		_draw_stagger_kneel_aura()
	if stagger_rupture_active:
		_draw_stagger_rupture_burst()
	if phase_surge_active:
		_draw_phase_awakening_surge()
	for eff: Dictionary in _gate_effects:
		_draw_gate_flourish(eff)


func _draw_stagger_kneel_aura() -> void:
	var floor_c := _world_to_local(_boss_floor_world)
	var motion_on := DECORATIVE_MOTION.enabled
	var pulse := (0.5 + 0.5 * sin(kneel_elapsed * TAU * 2.5)) if motion_on else 0.5
	var ring_r := lerpf(56.0, 66.0, pulse)

	# 1. Grounded golden-ivory kneel sanctuary ring marking the 1.85s contact-safe punish/Bind window.
	draw_set_transform(floor_c + Vector2(0.0, -2.0), 0.0, Vector2(1.0, 0.28))
	draw_arc(Vector2.ZERO, ring_r + 5.0, 0.0, TAU, 40, _alpha_color(COL_OBSIDIAN_INK, 0.44, _rupture_flash_allowed), 3.6, true)
	draw_arc(Vector2.ZERO, ring_r, 0.0, TAU, 40, _alpha_color(COL_IVORY_BONE, 0.26 + 0.18 * pulse, _rupture_flash_allowed), 2.2, true)
	draw_arc(Vector2.ZERO, ring_r * 0.72, 0.0, TAU, 32, _alpha_color(COL_BRASS, 0.20 + 0.16 * pulse, _rupture_flash_allowed), 1.4, true)
	for c_i in 4:
		var ca := float(c_i) * PI * 0.5 + (kneel_elapsed * 0.65 if motion_on else 0.0)
		var dir := Vector2.from_angle(ca)
		draw_line(dir * (ring_r - 9.0), dir * (ring_r + 8.0), _alpha_color(COL_BRASS, 0.34 + 0.16 * pulse, _rupture_flash_allowed), 1.8, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 2. Rising exhaustion breath wisps curling above the kneeling Boss.
	var t_val := kneel_elapsed if motion_on else 0.35
	for i in KNEEL_WISP_COUNT:
		var cycle := fposmod(_wisp_phases[i] + t_val * _wisp_speeds[i], 1.0)
		var fade := sin(cycle * PI)
		if fade <= 0.04:
			continue
		var lift := 16.0 + cycle * 62.0
		var sway := sin(t_val * 2.8 + float(i) * 1.55) * (4.0 + cycle * 9.0) if motion_on else float(i % 2 * 2 - 1) * 3.0
		var wp := floor_c + Vector2(_wisp_offsets_x[i] + sway, -lift)
		var w_col := COL_IVORY_BONE if (i % 2 == 0) else COL_BRASS
		var r := lerpf(2.8, 1.3, cycle)
		draw_circle(wp, r * 1.9, _alpha_color(w_col, 0.16 * fade, _rupture_flash_allowed))
		draw_circle(wp, r, _alpha_color(w_col, 0.42 * fade, _rupture_flash_allowed))
		draw_line(wp + Vector2(0.0, r), wp + Vector2(-sway * 0.22, r + 9.0 * fade), _alpha_color(w_col, 0.28 * fade, _rupture_flash_allowed), 1.1, true)


func _draw_stagger_rupture_burst() -> void:
	var core := _world_to_local(last_rupture_origin)
	var prog := clampf(rupture_elapsed / RUPTURE_DURATION, 0.0, 1.0) if DECORATIVE_MOTION.enabled else 0.32
	var cubic_out := 1.0 - pow(1.0 - prog, 3.0)
	var fade := 1.0 - prog * prog

	# Core ignition cleavage flash (strictly skipped when flash_enabled == false or reduced motion).
	if _rupture_flash_allowed and DECORATIVE_MOTION.enabled and prog < 0.22:
		var ig := 1.0 - prog / 0.22
		draw_circle(core, lerpf(16.0, 46.0, 1.0 - ig), _alpha_color(COL_IVORY_BONE, 0.62 * ig, true))
		draw_line(core + Vector2(-68.0, -14.0), core + Vector2(68.0, 14.0), _alpha_color(COL_IVORY_BONE, 0.84 * ig, true), 2.8, true)
		draw_line(core + Vector2(-46.0, 26.0), core + Vector2(46.0, -26.0), _alpha_color(COL_BRASS, 0.76 * ig, true), 2.0, true)

	# Double shock-ring: outer forged-brass ring + inner crimson-silk shock-ring.
	var outer_r := lerpf(20.0, 152.0, cubic_out)
	var inner_prog := clampf((prog - 0.06) / 0.94, 0.0, 1.0)
	var inner_cubic := 1.0 - pow(1.0 - inner_prog, 3.0)
	var inner_r := lerpf(14.0, 116.0, inner_cubic)
	draw_arc(core, outer_r, 0.0, TAU, 48, _alpha_color(COL_BRASS, 0.84 * fade, _rupture_flash_allowed), lerpf(3.6, 1.1, prog), true)
	draw_arc(core, outer_r * 0.94, 0.0, TAU, 40, _alpha_color(COL_IVORY_BONE, 0.46 * fade, _rupture_flash_allowed), 1.0, true)
	draw_arc(core, inner_r, 0.0, TAU, 44, _alpha_color(COL_CRIMSON_SILK, 0.82 * (1.0 - inner_prog * inner_prog), _rupture_flash_allowed), lerpf(3.0, 1.0, inner_prog), true)

	# 10 radial fractured poise-seal shards flying outward with cubic deceleration.
	for i in RUPTURE_SHARD_COUNT:
		var ang := _shard_angles[i]
		var dir := Vector2.from_angle(ang)
		var travel := lerpf(16.0, _shard_distances[i], cubic_out)
		var droop := prog * prog * 18.0
		var sp := core + dir * travel + Vector2(0.0, droop)
		var rot := ang + cubic_out * _shard_spins[i]
		var sc := _shard_scales[i] * lerpf(1.15, 0.68, prog)
		var ax := Vector2.from_angle(rot) * (9.5 * sc)
		var perp := Vector2(-ax.y, ax.x) * 0.44
		var shard_poly := PackedVector2Array([
			sp + ax,
			sp + perp,
			sp - ax * 0.72,
			sp - perp * 0.82,
		])
		var is_brass := (i % 2 == 0)
		var body_col := COL_BRASS if is_brass else COL_CRIMSON_SILK
		var rim_col := COL_IVORY_BONE if is_brass else COL_BRASS
		draw_colored_polygon(shard_poly, _alpha_color(body_col, 0.84 * fade, _rupture_flash_allowed))
		draw_polyline(PackedVector2Array([shard_poly[0], shard_poly[1], shard_poly[2], shard_poly[3], shard_poly[0]]), _alpha_color(rim_col, 0.68 * fade, _rupture_flash_allowed), 1.1, true)


func _draw_phase_awakening_surge() -> void:
	var core := _world_to_local(last_surge_origin)
	var dur := maxf(0.1, surge_duration)
	var prog := clampf(surge_elapsed / dur, 0.0, 1.0) if DECORATIVE_MOTION.enabled else 0.36
	var ease_out := 1.0 - pow(1.0 - prog, 3.0)
	var fade := sin(clampf(prog, 0.0, 1.0) * PI) if prog < 0.35 else (1.0 - pow((prog - 0.35) / 0.65, 1.8))
	fade = clampf(fade, 0.0, 1.0)
	if not DECORATIVE_MOTION.enabled:
		fade = 0.85

	match last_surge_theme_id:
		"ch01_matriarch_bell_spore":
			_draw_surge_ch01_matriarch(core, prog, ease_out, fade)
		"ch02_apostle_thread_forge":
			_draw_surge_ch02_apostle(core, prog, ease_out, fade)
		"ch03_warlord_salt_cross":
			_draw_surge_ch03_warlord(core, prog, ease_out, fade)
		"ch04_bishop_thorn_pollen":
			_draw_surge_ch04_bishop(core, prog, ease_out, fade)
		"ch05_bride_mirror_moon":
			_draw_surge_ch05_bride(core, prog, ease_out, fade)
		"ch06_crown_triad_p3":
			_draw_surge_ch06_crown(core, prog, ease_out, fade, true)
		_:
			_draw_surge_ch06_crown(core, prog, ease_out, fade, false)


func _draw_surge_ch01_matriarch(core: Vector2, prog: float, ease_out: float, fade: float) -> void:
	var emerald := Color(0.36, 0.82, 0.54, 1.0)
	var bronze := Color(0.78, 0.58, 0.32, 1.0)
	# 3 concentric bronze bell acoustic resonance waves + arched bell silhouette.
	for r_i in 3:
		var rp := clampf((prog - float(r_i) * 0.10) / 0.80, 0.0, 1.0)
		if rp <= 0.0:
			continue
		var rad := lerpf(24.0, 168.0 + float(r_i) * 28.0, 1.0 - pow(1.0 - rp, 2.4))
		var r_col := COL_BRASS if r_i == 0 else (emerald if r_i == 1 else bronze)
		draw_arc(core, rad, 0.0, TAU, 48, _alpha_color(r_col, 0.82 * (1.0 - rp) * fade, _surge_flash_allowed), lerpf(3.4, 1.1, rp), true)
	var bell_r := lerpf(26.0, 44.0, ease_out)
	draw_arc(core + Vector2(0.0, -8.0), bell_r * 0.62, PI, TAU, 24, _alpha_color(COL_BRASS, 0.78 * fade, _surge_flash_allowed), 2.4, true)
	draw_line(core + Vector2(-bell_r * 0.78, 18.0), core + Vector2(bell_r * 0.78, 18.0), _alpha_color(COL_BRASS, 0.76 * fade, _surge_flash_allowed), 2.2, true)
	# 12 drifting emerald-gold luminous moss spores.
	for i in 12:
		var ang := float(i) * TAU / 12.0 + ease_out * (0.45 if i % 2 == 0 else -0.35)
		var dist := lerpf(20.0, 128.0 + float(i % 3) * 22.0, ease_out)
		var sp := core + Vector2.from_angle(ang) * dist + Vector2(0.0, -ease_out * 18.0)
		var s_col := emerald if (i % 2 == 0) else COL_BRASS
		draw_circle(sp, 5.2, _alpha_color(s_col, 0.24 * fade, _surge_flash_allowed))
		draw_circle(sp, 2.5, _alpha_color(s_col, 0.78 * fade, _surge_flash_allowed))


func _draw_surge_ch02_apostle(core: Vector2, prog: float, ease_out: float, fade: float) -> void:
	var forge_orange := Color(0.98, 0.56, 0.24, 1.0)
	# Taut crossing crimson thread-grid loom flash across the arena core.
	var span := lerpf(48.0, 196.0, ease_out)
	for g_i in 4:
		var offset := -42.0 + float(g_i) * 28.0
		var p_a := core + Vector2(-span, offset - 36.0)
		var p_b := core + Vector2(span, offset + 36.0)
		var p_c := core + Vector2(-span, offset + 36.0)
		var p_d := core + Vector2(span, offset - 36.0)
		draw_line(p_a, p_b, _alpha_color(COL_CRIMSON_SILK, 0.80 * fade, _surge_flash_allowed), 2.0, true)
		draw_line(p_c, p_d, _alpha_color(COL_CRIMSON_SILK, 0.76 * fade, _surge_flash_allowed), 1.8, true)
		if g_i == 1 or g_i == 2:
			draw_line(p_a, p_b, _alpha_color(COL_IVORY_BONE, 0.44 * fade, _surge_flash_allowed), 0.85, true)
	# 14 incandescent forge sparks arcing outward.
	for i in 14:
		var ang := float(i) * TAU / 14.0 + 0.18
		var dir := Vector2.from_angle(ang)
		var r0 := lerpf(12.0, 92.0 + float(i % 3) * 24.0, ease_out)
		var r1 := r0 + lerpf(22.0, 8.0, prog)
		var gravity := Vector2(0.0, prog * prog * 28.0)
		var spark_col := COL_IVORY_BONE.lerp(forge_orange, clampf(prog * 1.3, 0.0, 1.0))
		draw_line(core + dir * r0 + gravity, core + dir * r1 + gravity, _alpha_color(spark_col, 0.86 * fade, _surge_flash_allowed), 2.2, true)


func _draw_surge_ch03_warlord(core: Vector2, _prog: float, ease_out: float, fade: float) -> void:
	var silver_salt := Color(0.90, 0.94, 0.98, 1.0)
	var ice_slate := Color(0.68, 0.78, 0.88, 1.0)
	# Razor silver-salt X / orthogonal cross-wave + judicial arc ring.
	var arm := lerpf(40.0, 184.0, ease_out)
	for k in 4:
		var ang := float(k) * PI * 0.25
		var dir := Vector2.from_angle(ang)
		var perp := Vector2(-dir.y, dir.x) * lerpf(8.5, 2.2, ease_out)
		var blade := PackedVector2Array([
			core + dir * arm,
			core + perp,
			core - dir * arm,
			core - perp,
		])
		var b_col := silver_salt if (k % 2 == 1) else ice_slate
		draw_colored_polygon(blade, _alpha_color(b_col, 0.76 * fade, _surge_flash_allowed))
	draw_arc(core, lerpf(28.0, 144.0, ease_out), 0.0, TAU, 48, _alpha_color(silver_salt, 0.82 * fade, _surge_flash_allowed), 2.2, true)
	# 10 floating salt crystal rhombus shards.
	for i in 10:
		var ang := float(i) * TAU / 10.0 - ease_out * 0.28
		var cp := core + Vector2.from_angle(ang) * lerpf(26.0, 126.0 + float(i % 2) * 24.0, ease_out)
		var cr := 6.5 - float(i % 3) * 1.1
		var crystal := PackedVector2Array([
			cp + Vector2(0.0, -cr * 1.35),
			cp + Vector2(cr * 0.78, 0.0),
			cp + Vector2(0.0, cr * 1.35),
			cp + Vector2(-cr * 0.78, 0.0),
		])
		draw_colored_polygon(crystal, _alpha_color(silver_salt, 0.72 * fade, _surge_flash_allowed))
		draw_polyline(PackedVector2Array([crystal[0], crystal[1], crystal[2], crystal[3], crystal[0]]), _alpha_color(ice_slate, 0.84 * fade, _surge_flash_allowed), 1.1, true)


func _draw_surge_ch04_bishop(core: Vector2, _prog: float, ease_out: float, fade: float) -> void:
	var verdant := Color(0.32, 0.76, 0.44, 1.0)
	var pollen_gold := Color(0.98, 0.84, 0.42, 1.0)
	# Verdant thorn-petal spiral vortex (8 sweeping rose-thorn petals + counter-rotating briar arcs).
	var vortex_r := lerpf(26.0, 148.0, ease_out)
	draw_arc(core, vortex_r, ease_out * 1.4, ease_out * 1.4 + PI * 1.55, 36, _alpha_color(verdant, 0.80 * fade, _surge_flash_allowed), 2.6, true)
	draw_arc(core, vortex_r * 0.76, -ease_out * 1.6, -ease_out * 1.6 + PI * 1.55, 32, _alpha_color(COL_CRIMSON_SILK, 0.72 * fade, _surge_flash_allowed), 2.0, true)
	for i in 8:
		var ang := float(i) * TAU / 8.0 + ease_out * 1.25
		var dir := Vector2.from_angle(ang)
		var perp := Vector2(-dir.y, dir.x)
		var pc := core + dir * (vortex_r * 0.82)
		var petal := PackedVector2Array([
			pc - dir * 10.0,
			pc + perp * 5.2,
			pc + dir * 15.0,
			pc - perp * 5.2,
		])
		var p_col := verdant if (i % 2 == 0) else COL_CRIMSON_SILK
		draw_colored_polygon(petal, _alpha_color(p_col, 0.78 * fade, _surge_flash_allowed))
	# 14 golden pollen burst motes.
	for i in 14:
		var ang := float(i) * TAU / 14.0 - ease_out * 0.65
		var mp := core + Vector2.from_angle(ang) * lerpf(16.0, 158.0 - float(i % 3) * 18.0, ease_out)
		draw_circle(mp, 4.6, _alpha_color(pollen_gold, 0.25 * fade, _surge_flash_allowed))
		draw_circle(mp, 2.2, _alpha_color(pollen_gold, 0.84 * fade, _surge_flash_allowed))


func _draw_surge_ch05_bride(core: Vector2, _prog: float, ease_out: float, fade: float) -> void:
	var moon_silver := Color(0.88, 0.91, 0.99, 1.0)
	var mirror_mist := Color(0.66, 0.74, 0.92, 1.0)
	# Obsidian mist base + twin eccentric silver-moon mirror refraction rings.
	var mist_r := lerpf(38.0, 156.0, ease_out)
	draw_circle(core + Vector2(0.0, 14.0), mist_r * 0.74, _alpha_color(COL_OBSIDIAN_INK, 0.36 * fade, _surge_flash_allowed))
	var offset_x := lerpf(6.0, 26.0, ease_out)
	var ring_r := lerpf(28.0, 134.0, ease_out)
	draw_arc(core + Vector2(-offset_x, 0.0), ring_r, 0.0, TAU, 48, _alpha_color(moon_silver, 0.84 * fade, _surge_flash_allowed), 2.4, true)
	draw_arc(core + Vector2(offset_x, 0.0), ring_r, 0.0, TAU, 48, _alpha_color(mirror_mist, 0.78 * fade, _surge_flash_allowed), 2.0, true)
	# Twin crescent mirror refraction arcs & vertical mirror axis.
	draw_line(core + Vector2(0.0, -ring_r - 16.0), core + Vector2(0.0, ring_r + 16.0), _alpha_color(moon_silver, 0.72 * fade, _surge_flash_allowed), 1.6, true)
	draw_arc(core, ring_r * 0.56, -PI * 0.42, PI * 0.42, 24, _alpha_color(COL_IVORY_BONE, 0.76 * fade, _surge_flash_allowed), 2.2, true)
	draw_arc(core, ring_r * 0.56, PI * 0.58, PI * 1.42, 24, _alpha_color(COL_CRIMSON_SILK, 0.64 * fade, _surge_flash_allowed), 2.0, true)


func _draw_surge_ch06_crown(core: Vector2, prog: float, ease_out: float, fade: float, is_phase_three: bool) -> void:
	var crown_gold := Color(0.97, 0.82, 0.44, 1.0)
	# Royal crown-gold keyhole halo at center.
	var key_scale := lerpf(0.75, 1.25 if is_phase_three else 1.08, ease_out)
	var eye_c := core + Vector2(0.0, -10.0 * key_scale)
	draw_arc(eye_c, 16.0 * key_scale, 0.0, TAU, 32, _alpha_color(crown_gold, 0.88 * fade, _surge_flash_allowed), 2.6, true)
	var slot_poly := PackedVector2Array([
		eye_c + Vector2(-7.0, 12.0) * key_scale,
		eye_c + Vector2(7.0, 12.0) * key_scale,
		eye_c + Vector2(12.5, 38.0) * key_scale,
		eye_c + Vector2(-12.5, 38.0) * key_scale,
	])
	draw_polyline(PackedVector2Array([slot_poly[0], slot_poly[1], slot_poly[2], slot_poly[3], slot_poly[0]]), _alpha_color(crown_gold, 0.86 * fade, _surge_flash_allowed), 2.2, true)

	# Concentric harmonic bell-rings (3 on Phase 2; 5 intense crimson-gold triad rings on Phase 3).
	var ring_count := 5 if is_phase_three else 3
	for r_i in ring_count:
		var rp := clampf((prog - float(r_i) * 0.07) / 0.82, 0.0, 1.0)
		if rp <= 0.0:
			continue
		var rad := lerpf(24.0, (206.0 if is_phase_three else 164.0) + float(r_i) * 20.0, 1.0 - pow(1.0 - rp, 2.5))
		var r_col := COL_CRIMSON_SILK if (is_phase_three and r_i % 2 == 1) else crown_gold
		draw_arc(core, rad, 0.0, TAU, 52, _alpha_color(r_col, (0.90 if is_phase_three else 0.82) * (1.0 - rp) * fade, _surge_flash_allowed), lerpf(3.6, 1.1, rp), true)

	# Crown spires & Phase 3 crimson-gold 120-degree harmonic triad resonance lances.
	var spire_count := 9 if is_phase_three else 5
	for s_i in spire_count:
		var sa := -PI * 0.5 + (float(s_i) - float(spire_count - 1) * 0.5) * 0.24
		var dir := Vector2.from_angle(sa)
		var base_r := lerpf(36.0, 74.0, ease_out)
		var tip_r := base_r + (34.0 if (s_i % 2 == 0) else 20.0)
		var sp_col := COL_IVORY_BONE if (s_i == spire_count / 2) else crown_gold
		draw_line(core + dir * base_r, core + dir * tip_r, _alpha_color(sp_col, 0.82 * fade, _surge_flash_allowed), 2.4, true)

	if is_phase_three:
		var triad_span := lerpf(42.0, 224.0, ease_out)
		for t_i in 3:
			var ta := -PI * 0.5 + float(t_i) * TAU / 3.0 + ease_out * 0.22
			var t_dir := Vector2.from_angle(ta)
			var t_perp := Vector2(-t_dir.y, t_dir.x) * 5.0
			draw_line(core + t_dir * 22.0, core + t_dir * triad_span, _alpha_color(COL_CRIMSON_SILK, 0.88 * fade, _surge_flash_allowed), 3.0, true)
			draw_line(core + t_dir * 28.0, core + t_dir * (triad_span * 0.92), _alpha_color(crown_gold, 0.78 * fade, _surge_flash_allowed), 1.4, true)
			var spear_tip := core + t_dir * triad_span
			draw_colored_polygon(PackedVector2Array([
				spear_tip + t_dir * 12.0,
				spear_tip + t_perp,
				spear_tip - t_dir * 6.0,
				spear_tip - t_perp,
			]), _alpha_color(COL_IVORY_BONE, 0.84 * fade, _surge_flash_allowed))


func _draw_gate_flourish(eff: Dictionary) -> void:
	var rect: Rect2 = eff.get("rect", Rect2())
	if not rect.has_area():
		return
	var mode := String(eff.get("mode", "lock"))
	var dur := maxf(0.05, float(eff.get("duration", GATE_LOCK_DURATION)))
	var el := float(eff.get("elapsed", 0.0))
	var flash_allowed := bool(eff.get("flash_allowed", true))
	var prog := clampf(el / dur, 0.0, 1.0) if DECORATIVE_MOTION.enabled else 0.28
	var ease_out := 1.0 - pow(1.0 - prog, 3.0)
	var fade := 1.0 - prog * prog

	var top_pt := _world_to_local(Vector2(rect.get_center().x, rect.position.y + 10.0))
	var floor_y_world := rect.position.y + maxf(24.0, rect.size.y - 44.0)
	var bot_pt := _world_to_local(Vector2(rect.get_center().x, floor_y_world))
	var seam_mid := (top_pt + bot_pt) * 0.5
	var gate_h := maxf(40.0, bot_pt.y - top_pt.y)

	if mode == "lock":
		# 1. Crisp metallic dust impact wave along the gate threshold floor.
		var wave_span := lerpf(16.0, 96.0, ease_out)
		draw_line(bot_pt + Vector2(-wave_span, 0.0), bot_pt + Vector2(wave_span, 0.0), _alpha_color(COL_COLD_IRON, 0.78 * fade, flash_allowed), lerpf(3.2, 1.1, prog), true)
		for side: float in [-1.0, 1.0]:
			for d_i in 3:
				var dx := side * (14.0 + ease_out * (34.0 + float(d_i) * 20.0))
				var dy := -ease_out * (8.0 + float(d_i) * 7.0)
				var dr := lerpf(6.5, 2.2, prog) + float(d_i) * 1.1
				draw_circle(bot_pt + Vector2(dx, dy), dr, _alpha_color(COL_COLD_IRON, 0.44 * fade, flash_allowed))
		# 2. Glowing crimson warded seal glyph & vertical tension spine fading along the gate seam.
		draw_line(top_pt, bot_pt, _alpha_color(COL_CRIMSON_SILK, 0.84 * fade, flash_allowed), 2.4, true)
		draw_line(top_pt + Vector2(0.0, 12.0), bot_pt - Vector2(0.0, 12.0), _alpha_color(COL_BRASS, 0.56 * fade, flash_allowed), 1.0, true)
		for g_i in 3:
			var gy := lerpf(top_pt.y + gate_h * 0.22, bot_pt.y - gate_h * 0.22, float(g_i) / 2.0)
			var gc := Vector2(seam_mid.x, gy)
			var gr := (13.5 if g_i == 1 else 9.0) * lerpf(0.85, 1.08, ease_out)
			var glyph := PackedVector2Array([
				gc + Vector2(0.0, -gr),
				gc + Vector2(gr * 0.72, 0.0),
				gc + Vector2(0.0, gr),
				gc + Vector2(-gr * 0.72, 0.0),
				gc + Vector2(0.0, -gr),
			])
			draw_polyline(glyph, _alpha_color(COL_CRIMSON_SILK, 0.84 * fade, flash_allowed), 2.0, true)
			draw_circle(gc, gr * 0.30, _alpha_color(COL_BRASS if g_i == 1 else COL_IVORY_BONE, 0.76 * fade, flash_allowed))
	else:
		# Unseal flourish: parting silk seam + ceremonial brass & crimson-silk sparks bursting along doorway.
		var part_x := lerpf(2.0, 34.0, ease_out)
		draw_line(top_pt + Vector2(-part_x, 0.0), bot_pt + Vector2(-part_x, 0.0), _alpha_color(COL_BRASS, 0.66 * fade, flash_allowed), 1.5, true)
		draw_line(top_pt + Vector2(part_x, 0.0), bot_pt + Vector2(part_x, 0.0), _alpha_color(COL_BRASS, 0.66 * fade, flash_allowed), 1.5, true)
		draw_arc(seam_mid, lerpf(16.0, 84.0, ease_out), 0.0, TAU, 36, _alpha_color(COL_BRASS, 0.72 * fade, flash_allowed), 1.8, true)
		var seed_val := int(eff.get("seed", 17))
		for i in GATE_SPARK_COUNT:
			var u := (float(i) + 0.5) / float(GATE_SPARK_COUNT)
			var sy := lerpf(top_pt.y + 10.0, bot_pt.y - 8.0, u)
			var side := -1.0 if (i % 2 == 0) else 1.0
			var spread_ang := (0.18 - u * 0.36) + sin(float(seed_val + i * 13)) * 0.16
			var vel_dir := Vector2(side * cos(spread_ang), sin(spread_ang) - 0.18)
			var dist := lerpf(8.0, 68.0 + float((i * 3) % 4) * 16.0, ease_out)
			var sp := Vector2(seam_mid.x, sy) + vel_dir * dist + Vector2(0.0, prog * prog * 16.0)
			var s_col := COL_BRASS if (i % 3 != 0) else COL_CRIMSON_SILK
			draw_line(sp - vel_dir * 8.5, sp, _alpha_color(s_col, 0.84 * fade, flash_allowed), 2.0, true)
			draw_circle(sp, 2.1, _alpha_color(COL_IVORY_BONE if (i % 2 == 0) else s_col, 0.78 * fade, flash_allowed))
