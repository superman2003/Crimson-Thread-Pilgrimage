extends Node2D
## Persistent zero-GC Verlet silk-ribbon & chest-knot streamer on Player (never under AnimatedSprite2D).
## Simulates a 7-node primary chest-knot crimson ribbon + 5-node woven cloth-tail streamer in world space,
## inward figure-eight coil during Bind healing, taut vibrating silk tether + vault ring burst during
## Combat Needle-Harpoon / grapple, and crest-adaptive palettes (crimson / bell / salt).

const DECORATIVE_MOTION := preload("res://scripts/decorative_motion.gd")
const CREST_MOVESETS := preload("res://scripts/player_crest_movesets.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")

const NODE_NAME := &"PlayerSilkRibbon"
const META_KEY := &"_player_silk_ribbon"
const PROBE_OPT_IN_META := &"enable_silk_ribbon_probe"
const RIBBON_Z := 1
const PRIMARY_COUNT := 7
const SECONDARY_COUNT := 5
const TETHER_SAMPLES := 9
const REDUCED_MAX_ALPHA := 0.40
const PHASE_ALPHA_SCALE := 0.25
const SPRINT_FLARE_SPEED := 340.0
const TELEPORT_SNAP_DIST_SQ := 180.0 * 180.0
const VAULT_BURST_DURATION := 0.24
const BIND_SNAP_DURATION := 0.22

const CHEST_KNOT_BASE := Vector2(0.0, -48.0)
const CLOTH_TAIL_BASE := Vector2(0.0, -43.0)

const CREST_PALETTES := {
	"crimson": {
		"primary": Color(0.96, 0.20, 0.31, 0.90),
		"secondary": Color(0.75, 0.15, 0.24, 0.76),
		"core": Color(1.0, 0.96, 0.88, 0.95),
		"tether": Color(0.98, 0.25, 0.36, 0.92),
	},
	"bell": {
		"primary": Color(0.89, 0.65, 0.27, 0.90),
		"secondary": Color(0.68, 0.43, 0.19, 0.76),
		"core": Color(0.94, 0.24, 0.33, 0.92),
		"tether": Color(0.95, 0.74, 0.34, 0.92),
	},
	"salt": {
		"primary": Color(0.85, 0.90, 0.98, 0.90),
		"secondary": Color(0.66, 0.77, 0.91, 0.76),
		"core": Color(0.72, 0.93, 1.0, 0.95),
		"tether": Color(0.84, 0.94, 1.0, 0.92),
	},
}

var owner_ref: WeakRef = null
var crest_id: String = "crimson"
var motion_mode: StringName = &"idle"
var reduced_flash: bool = false
var current_alpha: float = 0.0
var flare_intensity: float = 0.0
var primary_color: Color = CREST_PALETTES["crimson"]["primary"]
var secondary_color: Color = CREST_PALETTES["crimson"]["secondary"]
var core_color: Color = CREST_PALETTES["crimson"]["core"]
var tether_color: Color = CREST_PALETTES["crimson"]["tether"]

var tether_active: bool = false
var tether_is_harpoon: bool = false
var tether_target_world: Vector2 = Vector2.ZERO
var vault_burst_timer: float = 0.0
var vault_burst_world: Vector2 = Vector2.ZERO
var bind_snap_timer: float = 0.0
var sim_clock: float = 0.0
var sim_step_count: int = 0
var redraw_request_count: int = 0

var _initialized_rope: bool = false
var _last_combat_gen: int = -1
var _was_bind_healing: bool = false
var _was_tether_active: bool = false
var _last_tether_was_harpoon: bool = false
var _last_tether_target_world: Vector2 = Vector2.ZERO

var _primary_world := PackedVector2Array()
var _primary_prev := PackedVector2Array()
var _secondary_world := PackedVector2Array()
var _secondary_prev := PackedVector2Array()
var _draw_primary := PackedVector2Array()
var _draw_secondary := PackedVector2Array()
var _draw_tether_target_local: Vector2 = Vector2.ZERO
var _draw_vault_burst_local: Vector2 = Vector2.ZERO
var _tether_pts := PackedVector2Array()
var _quad_buf := PackedVector2Array()


func _init() -> void:
	_primary_world.resize(PRIMARY_COUNT)
	_primary_prev.resize(PRIMARY_COUNT)
	_secondary_world.resize(SECONDARY_COUNT)
	_secondary_prev.resize(SECONDARY_COUNT)
	_draw_primary.resize(PRIMARY_COUNT)
	_draw_secondary.resize(SECONDARY_COUNT)
	_tether_pts.resize(TETHER_SAMPLES)
	_quad_buf.resize(4)


static func is_reduced_flash(player: Node) -> bool:
	if not is_instance_valid(player):
		return false
	if player.has_method("_reduced_flash_enabled") and bool(player.call("_reduced_flash_enabled")):
		return true
	var prefs: Variant = player.get_meta("accessibility", {})
	if prefs is Dictionary and not bool((prefs as Dictionary).get("flash_enabled", true)):
		return true
	var feel_node: Variant = player.get("feel")
	if is_instance_valid(feel_node) and feel_node is Object and feel_node.get("_flash_enabled") == false:
		return true
	if player.is_inside_tree():
		var a11y := player.get_tree().root.get_node_or_null("AccessibilityState")
		if is_instance_valid(a11y) and (a11y.get("reduced_flash") == true or a11y.get("flash_enabled") == false):
			return true
	return false


static func _has_live_gameplay_host(player: Node) -> bool:
	if not is_instance_valid(player) or not (player is Node2D):
		return false
	if player.get_meta(PROBE_OPT_IN_META, false) == true:
		return true
	if not player.is_inside_tree():
		return false
	var host: Variant = LEVEL_HOST.of(player)
	if not is_instance_valid(host) or not (host is Node):
		return false
	var host_node := host as Node
	# Real gameplay hosts: main_level.gd (Main / World / GeneratedMain) exposes world_node()/world_mode;
	# sparring_arena.gd exposes chapter_terrain + level. Isolated bare-stage pixel-comparison fixtures
	# (e.g. player_idle_motion_validation.gd) use a plain Node2D/SubViewport parent and stay untouched.
	if host_node.has_method("world_node") or host_node.get("world_mode") != null:
		return true
	if host_node.get("chapter_terrain") != null and host_node.get("level") != null:
		return true
	return false


static func ensure_attached(player: Node) -> Node2D:
	if not is_instance_valid(player) or not (player is Node2D) or player.is_queued_for_deletion():
		return null
	if not _has_live_gameplay_host(player):
		return null
	if player.has_meta(META_KEY):
		var cached: Variant = player.get_meta(META_KEY)
		if is_instance_valid(cached) and cached is Node2D and not (cached as Node).is_queued_for_deletion() and (cached as Node).get_parent() == player:
			return cached as Node2D
	var existing := player.get_node_or_null(NodePath(NODE_NAME)) as Node2D
	if is_instance_valid(existing) and not existing.is_queued_for_deletion():
		player.set_meta(META_KEY, existing)
		return existing
	var ribbon := new()
	ribbon.name = NODE_NAME
	ribbon.z_as_relative = true
	ribbon.z_index = RIBBON_Z
	ribbon.owner_ref = weakref(player)
	player.set_meta(META_KEY, ribbon)
	player.add_child(ribbon)
	if player.has_signal("player_respawned") and not player.is_connected("player_respawned", ribbon._on_player_respawned):
		player.connect("player_respawned", ribbon._on_player_respawned)
	ribbon._apply_palette_for(CREST_MOVESETS.crest_id(player))
	ribbon._reset_rope_to_player(player as Node2D)
	return ribbon


static func get_ribbon(player: Node) -> Node2D:
	if not is_instance_valid(player):
		return null
	if player.has_meta(META_KEY):
		var cached: Variant = player.get_meta(META_KEY)
		if is_instance_valid(cached) and cached is Node2D and not (cached as Node).is_queued_for_deletion():
			return cached as Node2D
	return player.get_node_or_null(NodePath(NODE_NAME)) as Node2D


func _exit_tree() -> void:
	var p := _player()
	if p != null and p.has_meta(META_KEY) and p.get_meta(META_KEY) == self:
		p.remove_meta(META_KEY)


func _player() -> Node2D:
	if owner_ref == null:
		return null
	var p: Variant = owner_ref.get_ref()
	if is_instance_valid(p) and p is Node2D and not (p as Node).is_queued_for_deletion():
		return p as Node2D
	return null


func _request_redraw() -> void:
	redraw_request_count += 1
	queue_redraw()


func _on_player_respawned() -> void:
	tether_active = false
	tether_is_harpoon = false
	vault_burst_timer = 0.0
	bind_snap_timer = 0.0
	_was_bind_healing = false
	_was_tether_active = false
	var p := _player()
	if p != null:
		_reset_rope_to_player(p)
		_request_redraw()


func _apply_palette_for(raw_crest: String) -> void:
	var safe := raw_crest if CREST_PALETTES.has(raw_crest) else "crimson"
	crest_id = safe
	var pal: Dictionary = CREST_PALETTES[safe]
	primary_color = pal["primary"]
	secondary_color = pal["secondary"]
	core_color = pal["core"]
	tether_color = pal["tether"]


func _knot_world_for(player: Node2D) -> Vector2:
	var face := _facing_sign(player)
	return player.global_position + Vector2(-face * 3.0, CHEST_KNOT_BASE.y)


func _cloth_world_for(player: Node2D) -> Vector2:
	var face := _facing_sign(player)
	return player.global_position + Vector2(-face * 6.0, CLOTH_TAIL_BASE.y)


func _sync_draw_local_points(player: Node2D) -> void:
	var use_to_local := is_inside_tree()
	for i in range(PRIMARY_COUNT):
		_draw_primary[i] = to_local(_primary_world[i]) if use_to_local else (_primary_world[i] - player.global_position)
	for j in range(SECONDARY_COUNT):
		_draw_secondary[j] = to_local(_secondary_world[j]) if use_to_local else (_secondary_world[j] - player.global_position)
	if tether_active:
		_draw_tether_target_local = to_local(tether_target_world) if use_to_local else (tether_target_world - player.global_position)
	if vault_burst_timer > 0.0:
		_draw_vault_burst_local = to_local(vault_burst_world) if use_to_local else (vault_burst_world - player.global_position)


func _reset_rope_to_player(player: Node2D) -> void:
	var face := _facing_sign(player)
	var knot := _knot_world_for(player)
	var cloth := _cloth_world_for(player)
	for i in range(PRIMARY_COUNT):
		var pt := knot + Vector2(-face * float(i) * 2.2, float(i) * 4.6)
		_primary_world[i] = pt
		_primary_prev[i] = pt
	for j in range(SECONDARY_COUNT):
		var pt2 := cloth + Vector2(-face * float(j) * 2.0, float(j) * 3.8)
		_secondary_world[j] = pt2
		_secondary_prev[j] = pt2
	var raw_gen: Variant = player.get("combat_effect_generation")
	_last_combat_gen = int(raw_gen) if (raw_gen is int or raw_gen is float) else 0
	_initialized_rope = true
	_sync_draw_local_points(player)


func primary_nodes_world() -> PackedVector2Array:
	return _primary_world


func secondary_nodes_world() -> PackedVector2Array:
	return _secondary_world


func primary_tail_extension() -> float:
	if not _initialized_rope:
		return 0.0
	return _primary_world[0].distance_to(_primary_world[PRIMARY_COUNT - 1])


func primary_horizontal_span() -> float:
	if not _initialized_rope:
		return 0.0
	return absf(_primary_world[PRIMARY_COUNT - 1].x - _primary_world[0].x)


func primary_mean_knot_radius() -> float:
	if not _initialized_rope:
		return 0.0
	var origin := _primary_world[0]
	var acc := 0.0
	for i in range(1, PRIMARY_COUNT):
		acc += _primary_world[i].distance_to(origin)
	return acc / float(PRIMARY_COUNT - 1)


func _is_character_body_visible(player: Node2D) -> bool:
	if not player.is_visible_in_tree():
		return false
	var raw_sp: Variant = player.get("sprite")
	var sp: CanvasItem = raw_sp as CanvasItem if (is_instance_valid(raw_sp) and raw_sp is CanvasItem) else null
	var rig := player.get_node_or_null("PlayerAcrobaticsRig") as CanvasItem
	if sp != null and not sp.visible and (rig == null or not rig.visible):
		return false
	return true


func _compute_visibility_alpha(player: Node2D) -> float:
	var alpha := 1.0
	var reveal_t := _float_prop(player, &"respawn_reveal_timer", 0.0)
	if reveal_t > 0.0:
		var reveal_total := maxf(0.01, _float_prop(player, &"RESPAWN_REVEAL_SECONDS", 0.18))
		alpha = minf(alpha, clampf(1.0 - reveal_t / reveal_total, 0.0, 1.0))
	var fm: Variant = player.get("flash_material")
	if is_instance_valid(fm) and fm is ShaderMaterial:
		var raw_pres: Variant = (fm as ShaderMaterial).get_shader_parameter("presentation_alpha")
		if raw_pres is float or raw_pres is int:
			alpha = minf(alpha, clampf(float(raw_pres), 0.0, 1.0))
	if player.get("phase_active") == true:
		alpha *= PHASE_ALPHA_SCALE
	return clampf(alpha, 0.0, 1.0)


func _process(delta: float) -> void:
	step_simulation(delta)


func step_simulation(delta: float) -> void:
	var player := _player()
	if player == null or not player.is_inside_tree() or not _has_live_gameplay_host(player):
		current_alpha = 0.0
		if visible:
			visible = false
		return

	var hp_val := int(_float_prop(player, &"hp", 1.0))
	var death_t := _float_prop(player, &"death_timer", 0.0)
	if hp_val <= 0 or death_t > 0.0:
		current_alpha = 0.0
		tether_active = false
		vault_burst_timer = 0.0
		bind_snap_timer = 0.0
		_was_bind_healing = false
		_was_tether_active = false
		if visible:
			visible = false
			_request_redraw()
		return

	var vis_alpha := _compute_visibility_alpha(player)
	if not _is_character_body_visible(player) or vis_alpha <= 0.001:
		current_alpha = 0.0
		if visible:
			visible = false
			_request_redraw()
		return

	var dirty := false
	var prev_crest := crest_id
	var prev_reduced := reduced_flash
	var prev_alpha := current_alpha

	_apply_palette_for(CREST_MOVESETS.crest_id(player))
	if crest_id != prev_crest:
		dirty = true
	reduced_flash = is_reduced_flash(player)
	if reduced_flash != prev_reduced:
		dirty = true
	var max_alpha := REDUCED_MAX_ALPHA if reduced_flash else 0.92
	current_alpha = minf(max_alpha, max_alpha * vis_alpha)
	if not is_equal_approx(current_alpha, prev_alpha):
		dirty = true

	if not _initialized_rope:
		_reset_rope_to_player(player)
		dirty = true

	var raw_gen: Variant = player.get("combat_effect_generation")
	var cur_gen := int(raw_gen) if (raw_gen is int or raw_gen is float) else 0
	var knot_now := _knot_world_for(player)
	if cur_gen != _last_combat_gen and knot_now.distance_squared_to(_primary_world[0]) > TELEPORT_SNAP_DIST_SQ:
		_reset_rope_to_player(player)
		dirty = true
	elif knot_now.distance_squared_to(_primary_world[0]) > TELEPORT_SNAP_DIST_SQ:
		_reset_rope_to_player(player)
		dirty = true
	_last_combat_gen = cur_gen

	if not visible:
		visible = true
		dirty = true

	# Freeze decorative Verlet integration cleanly when UI-locked, decorative motion disabled, or time_scale == 0.
	if player.get("ui_input_locked") == true or not DECORATIVE_MOTION.enabled:
		if dirty:
			_request_redraw()
		return
	if Engine.time_scale <= 0.0001 or not is_finite(delta) or delta <= 0.0:
		if dirty:
			_request_redraw()
		return

	var dt := clampf(delta, 0.0005, 0.05)
	sim_clock += dt
	sim_step_count += 1

	if vault_burst_timer > 0.0:
		vault_burst_timer = maxf(0.0, vault_burst_timer - dt)
	if bind_snap_timer > 0.0:
		bind_snap_timer = maxf(0.0, bind_snap_timer - dt)

	var cloth_now := _cloth_world_for(player)
	var face := _facing_sign(player)
	var vel := _vec2_prop(player, &"velocity")
	var ground_spd := _float_prop(player, &"ground_motion_speed", 0.0)
	var horiz_spd := maxf(absf(vel.x), ground_spd)
	var on_floor := bool(player.call("is_on_floor")) if player.has_method("is_on_floor") else true

	# 1. Grapple / Combat Needle-Harpoon tether & arrival vault ring burst
	var grapple_t := _float_prop(player, &"grapple_timer", 0.0)
	var anchor_obj: Variant = player.get("grapple_anchor")
	var anchor_node: Node2D = anchor_obj as Node2D if (is_instance_valid(anchor_obj) and anchor_obj is Node2D) else null
	if grapple_t > 0.0 and anchor_node != null:
		tether_active = true
		tether_is_harpoon = player.get("grapple_is_combat_harpoon") == true
		tether_target_world = anchor_node.global_position
		_was_tether_active = true
		_last_tether_was_harpoon = tether_is_harpoon
		_last_tether_target_world = tether_target_world
	else:
		if _was_tether_active:
			var rec_t := _float_prop(player, &"grapple_recovery_timer", 0.0)
			if rec_t > 0.0 or (_last_tether_was_harpoon and vel.y < -200.0):
				vault_burst_timer = VAULT_BURST_DURATION
				vault_burst_world = _last_tether_target_world
		tether_active = false
		tether_is_harpoon = false
		_was_tether_active = false

	# 2. Bind Healing inward figure-eight coil -> outward radial snap on completion
	var heal_t := _float_prop(player, &"heal_timer", 0.0)
	if heal_t > 0.0:
		motion_mode = &"bind_heal"
		flare_intensity = 0.85
		_was_bind_healing = true
		_step_bind_coil(knot_now, cloth_now, face, dt)
		_sync_draw_local_points(player)
		_request_redraw()
		return
	elif _was_bind_healing:
		_was_bind_healing = false
		if _float_prop(player, &"hurt_timer", 0.0) <= 0.0:
			bind_snap_timer = BIND_SNAP_DURATION
			_inject_bind_outward_snap(knot_now, cloth_now, face)

	# 3. Locomotion, Sprint Flare (364.8 px/s), Acrobatics, Dive 43°, Wall-Slide, Skid-Backflip
	var seg_primary := 5.2
	var seg_secondary := 4.2
	var damping := 0.86
	var accel := Vector2(-face * 36.0, 260.0)
	var move_id := CREST_MOVESETS.current_move_id(player)
	var atk_t := _float_prop(player, &"attack_timer", 0.0)

	if tether_active:
		motion_mode = &"harpoon" if tether_is_harpoon else &"grapple"
		var pull_dir := (tether_target_world - knot_now).normalized()
		if pull_dir.is_zero_approx():
			pull_dir = Vector2(face, 0.0)
		seg_primary = 8.4
		seg_secondary = 6.2
		damping = 0.90
		flare_intensity = 1.0 if tether_is_harpoon else 0.72
		accel = -pull_dir * 1650.0 + Vector2(0.0, 40.0)
	elif _float_prop(player, &"dash_timer", 0.0) > 0.0:
		motion_mode = &"dash"
		seg_primary = 8.6
		seg_secondary = 6.2
		damping = 0.90
		flare_intensity = 1.0
		accel = Vector2(-face * 1750.0, -18.0 + sin(sim_clock * 28.0) * 90.0)
	elif move_id == &"crimson_dive" and atk_t > 0.0 and not on_floor:
		motion_mode = &"dive_slash"
		var dive_dir: Vector2 = _vec2_prop(player, &"current_attack_direction")
		if dive_dir.is_zero_approx():
			dive_dir = CREST_MOVESETS.diagonal_dive_vector(face)
		else:
			dive_dir = dive_dir.normalized()
		seg_primary = 8.2
		seg_secondary = 5.8
		damping = 0.90
		flare_intensity = 0.92
		accel = -dive_dir * 1620.0
	elif player.get("skid_backflip_active") == true and not on_floor:
		motion_mode = &"skid_backflip"
		var arc_flow := (-vel).normalized() if vel.length_squared() > 25.0 else Vector2(-face, 0.35).normalized()
		seg_primary = 7.8
		seg_secondary = 5.6
		damping = 0.89
		flare_intensity = 0.80
		accel = arc_flow * 1380.0 + Vector2(0.0, 95.0)
	elif player.get("wall_sliding") == true and not on_floor:
		motion_mode = &"wall_slide"
		seg_primary = 6.8
		seg_secondary = 5.0
		damping = 0.88
		flare_intensity = 0.48
		accel = Vector2(-face * 180.0, -980.0 + sin(sim_clock * 20.0) * 85.0)
	elif player.get("hold_sprinting") == true or (on_floor and horiz_spd >= SPRINT_FLARE_SPEED):
		motion_mode = &"sprint"
		var stream_dir := -signf(vel.x) if absf(vel.x) > 8.0 else -face
		var spd_ratio := clampf(horiz_spd / 364.8, 0.82, 1.15)
		seg_primary = 8.6 * spd_ratio
		seg_secondary = 6.0
		damping = 0.90
		flare_intensity = clampf((horiz_spd - 260.0) / 104.8, 0.72, 1.0)
		accel = Vector2(stream_dir * 1680.0 * spd_ratio, 26.0 + sin(sim_clock * 26.0) * 115.0)
	elif player.get("swift_stepping") == true or (on_floor and horiz_spd > 24.0):
		motion_mode = &"run"
		var run_dir := -signf(vel.x) if absf(vel.x) > 8.0 else -face
		var run_ratio := clampf(horiz_spd / 285.0, 0.35, 1.15)
		seg_primary = lerpf(5.6, 7.0, clampf(run_ratio, 0.0, 1.0))
		seg_secondary = lerpf(4.4, 5.3, clampf(run_ratio, 0.0, 1.0))
		damping = 0.88
		flare_intensity = 0.35 * clampf(run_ratio, 0.0, 1.0)
		accel = Vector2(run_dir * (820.0 * run_ratio), 120.0 + sin(sim_clock * 18.0) * 65.0)
	elif not on_floor:
		motion_mode = &"airborne"
		var air_flow := -vel * 2.4
		air_flow.x = clampf(air_flow.x, -1250.0, 1250.0)
		air_flow.y = clampf(air_flow.y, -1100.0, 1100.0)
		seg_primary = 6.6
		seg_secondary = 4.9
		damping = 0.88
		flare_intensity = 0.32
		accel = air_flow + Vector2(-face * 120.0, 165.0)
	else:
		motion_mode = &"idle"
		seg_primary = 5.2
		seg_secondary = 4.0
		damping = 0.84
		flare_intensity = 0.12
		var breathe := sin(sim_clock * 2.6) * 26.0
		accel = Vector2(-face * (52.0 + breathe * 0.45), 420.0)

	_integrate_verlet_chain(_primary_world, _primary_prev, PRIMARY_COUNT, knot_now, seg_primary, damping, accel, dt)
	_integrate_verlet_chain(_secondary_world, _secondary_prev, SECONDARY_COUNT, cloth_now, seg_secondary, damping, accel * 0.88 + Vector2(0.0, 45.0), dt)
	_sync_draw_local_points(player)
	_request_redraw()


func _step_bind_coil(knot_world: Vector2, cloth_world: Vector2, face: float, dt: float) -> void:
	var blend := clampf(1.0 - exp(-dt * 20.0), 0.15, 0.85)
	_primary_world[0] = knot_world
	_primary_prev[0] = knot_world
	for i in range(1, PRIMARY_COUNT):
		var phase := sim_clock * 8.5 + float(i) * (TAU / float(PRIMARY_COUNT - 1))
		# Figure-eight (Bernoulli / Lissajous 1:2 weave) centered tightly around Jian's chest-knot
		var rx := 15.5 + float(i % 2) * 2.5
		var ry := 8.5
		var target := knot_world + Vector2(cos(phase) * rx * face, sin(phase * 2.0) * ry)
		var next_pt := _primary_world[i].lerp(target, blend)
		_primary_prev[i] = _primary_world[i]
		_primary_world[i] = next_pt

	_secondary_world[0] = cloth_world
	_secondary_prev[0] = cloth_world
	for j in range(1, SECONDARY_COUNT):
		var phase2 := -sim_clock * 7.2 + float(j) * (TAU / float(SECONDARY_COUNT - 1))
		var target2 := knot_world + Vector2(cos(phase2) * 11.5 * face, sin(phase2 * 2.0) * 6.5)
		var next_pt2 := _secondary_world[j].lerp(target2, blend)
		_secondary_prev[j] = _secondary_world[j]
		_secondary_world[j] = next_pt2


func _inject_bind_outward_snap(knot_world: Vector2, cloth_world: Vector2, face: float) -> void:
	for i in range(1, PRIMARY_COUNT):
		var radial := _primary_world[i] - knot_world
		if radial.length_squared() < 1.0:
			var ang := -PI * 0.5 + float(i) * 0.55 * -face
			radial = Vector2(cos(ang), sin(ang))
		else:
			radial = radial.normalized()
		var impulse := radial * (5.5 + float(i) * 1.4) + Vector2(-face * 3.5, -1.5)
		_primary_world[i] += impulse
		_primary_prev[i] = _primary_world[i] - impulse * 0.75
	for j in range(1, SECONDARY_COUNT):
		var radial2 := _secondary_world[j] - cloth_world
		if radial2.length_squared() < 1.0:
			radial2 = Vector2(-face, 0.25).normalized()
		else:
			radial2 = radial2.normalized()
		var imp2 := radial2 * (4.0 + float(j) * 1.1)
		_secondary_world[j] += imp2
		_secondary_prev[j] = _secondary_world[j] - imp2 * 0.70


func _integrate_verlet_chain(
	pts: PackedVector2Array,
	prev_pts: PackedVector2Array,
	count: int,
	anchor: Vector2,
	seg_len: float,
	damping: float,
	accel: Vector2,
	dt: float
) -> void:
	pts[0] = anchor
	prev_pts[0] = anchor
	var dt_sq := dt * dt
	for i in range(1, count):
		var cur := pts[i]
		var vel := (cur - prev_pts[i]) * damping
		if vel.length_squared() > 960.0:
			vel = vel.normalized() * 31.0
		prev_pts[i] = cur
		pts[i] = cur + vel + accel * dt_sq

	for _iter in range(3):
		pts[0] = anchor
		for i in range(count - 1):
			var a := pts[i]
			var b := pts[i + 1]
			var diff := b - a
			var dist := diff.length()
			if dist < 0.0001:
				pts[i + 1] = a + Vector2(0.0, seg_len)
				continue
			var err := (dist - seg_len) / dist
			if i == 0:
				pts[i + 1] = b - diff * err
			else:
				var half_corr := diff * (err * 0.5)
				pts[i] = a + half_corr
				pts[i + 1] = b - half_corr


func _clamp_col(c: Color, alpha_scale: float) -> Color:
	var a := c.a * current_alpha * alpha_scale
	if reduced_flash:
		a = minf(REDUCED_MAX_ALPHA, a)
	return Color(c.r, c.g, c.b, clampf(a, 0.0, 1.0))


func _draw_tapered_chain(
	local_pts: PackedVector2Array,
	count: int,
	root_width: float,
	tip_width: float,
	body_col: Color,
	thread_core_col: Color,
	draw_core: bool
) -> void:
	for i in range(count - 1):
		var p0 := local_pts[i]
		var p1 := local_pts[i + 1]
		var seg := p1 - p0
		var seg_len := seg.length()
		if seg_len < 0.05:
			continue
		var n := Vector2(-seg.y, seg.x) / seg_len
		var u0 := float(i) / float(count - 1)
		var u1 := float(i + 1) / float(count - 1)
		var hw0 := lerpf(root_width, tip_width, u0) * 0.5
		var hw1 := lerpf(root_width, tip_width, u1) * 0.5
		_quad_buf[0] = p0 + n * hw0
		_quad_buf[1] = p1 + n * hw1
		_quad_buf[2] = p1 - n * hw1
		_quad_buf[3] = p0 - n * hw0
		var seg_fade := 1.0 - 0.24 * u0
		draw_colored_polygon(_quad_buf, _clamp_col(body_col, seg_fade))
		if draw_core:
			draw_line(p0, p1, _clamp_col(thread_core_col, (1.0 - 0.35 * u0) * (0.55 + 0.45 * flare_intensity)), maxf(0.85, hw0 * 0.72), false)
	draw_polyline(local_pts, _clamp_col(body_col, 0.65), 1.0, false)


func _draw_diamond(center: Vector2, dir_angle: float, half_len: float, half_w: float, col: Color) -> void:
	var ux := Vector2(cos(dir_angle), sin(dir_angle))
	var uy := Vector2(-ux.y, ux.x)
	_quad_buf[0] = center + ux * half_len
	_quad_buf[1] = center + uy * half_w
	_quad_buf[2] = center - ux * half_len
	_quad_buf[3] = center - uy * half_w
	draw_colored_polygon(_quad_buf, col)


func _draw() -> void:
	if not visible or current_alpha <= 0.001 or not _initialized_rope:
		return
	var player := _player()
	if player == null or not _has_live_gameplay_host(player) or not _is_character_body_visible(player):
		return

	# 1. Secondary woven cloth-tail streamer (underneath primary crimson ribbon)
	_draw_tapered_chain(_draw_secondary, SECONDARY_COUNT, 2.5, 0.7, secondary_color, core_color, false)

	# 2. Primary 7-node chest-knot silk ribbon + highlight thread core
	var root_w := lerpf(3.2, 4.1, flare_intensity)
	var tip_w := lerpf(0.85, 1.25, flare_intensity)
	_draw_tapered_chain(_draw_primary, PRIMARY_COUNT, root_w, tip_w, primary_color, core_color, not reduced_flash or flare_intensity > 0.6)

	# Closed figure-eight loop bridge & chest-knot pin glint during Bind or Sprint/Snap flare
	if motion_mode == &"bind_heal":
		draw_line(_draw_primary[PRIMARY_COUNT - 1], _draw_primary[1], _clamp_col(primary_color, 0.75), 1.4, false)
		if not reduced_flash:
			_draw_diamond(_draw_primary[0], sim_clock * 4.0, 5.5, 1.8, _clamp_col(core_color, 0.90))
			_draw_diamond(_draw_primary[0], sim_clock * 4.0 + PI * 0.5, 4.2, 1.4, _clamp_col(primary_color, 0.85))
	elif (flare_intensity > 0.65 or bind_snap_timer > 0.0) and not reduced_flash:
		var snap_boost := clampf(bind_snap_timer / BIND_SNAP_DURATION, 0.0, 1.0)
		var glint_len := 4.8 + 3.4 * maxf(flare_intensity, snap_boost)
		_draw_diamond(_draw_primary[0], 0.0, glint_len, 1.35, _clamp_col(core_color, 0.78))

	# 3. Combat Needle-Harpoon / Grapple taut vibrating silk tether
	if tether_active:
		var origin_local: Vector2 = player.call("thread_origin_offset") if player.has_method("thread_origin_offset") else _draw_primary[0]
		var target_local := _draw_tether_target_local
		var span := target_local - origin_local
		var dist := span.length()
		if dist > 2.0:
			var dir := span / dist
			var perp := Vector2(-dir.y, dir.x)
			var vib_amp := 0.0 if reduced_flash else (2.4 if tether_is_harpoon else 1.4)
			for k in range(TETHER_SAMPLES):
				var u := float(k) / float(TETHER_SAMPLES - 1)
				var env := sin(u * PI)
				var wave := sin(sim_clock * 58.0 + u * PI * 3.0) * vib_amp * env
				_tether_pts[k] = origin_local + span * u + perp * wave
			draw_polyline(_tether_pts, _clamp_col(tether_color, 0.92), 2.5 if tether_is_harpoon else 2.0, false)
			if not reduced_flash:
				draw_polyline(_tether_pts, _clamp_col(core_color, 0.96), 1.15, false)
				var ang := dir.angle()
				_draw_diamond(target_local, ang, 7.5, 2.2, _clamp_col(tether_color, 0.90))
				_draw_diamond(target_local, ang + PI * 0.5, 5.2, 1.6, _clamp_col(core_color, 0.94))

	# 4. Arrival vault ring burst when harpoon / grapple latches target
	if vault_burst_timer > 0.0:
		var bt := clampf(1.0 - vault_burst_timer / VAULT_BURST_DURATION, 0.0, 1.0)
		var ease_b := 1.0 - pow(1.0 - bt, 2.4)
		var fade_b := 1.0 - bt
		var center_local := _draw_vault_burst_local
		var r_outer := lerpf(10.0, 36.0, ease_b)
		var r_inner := lerpf(6.0, 23.0, ease_b)
		draw_arc(center_local, r_outer, 0.0, TAU, 24, _clamp_col(tether_color, 0.88 * fade_b), lerpf(2.4, 0.8, bt), false)
		if not reduced_flash:
			draw_arc(center_local, r_inner, 0.0, TAU, 20, _clamp_col(core_color, 0.92 * fade_b), lerpf(1.6, 0.6, bt), false)
			for idx in range(4):
				var a_ang := float(idx) * PI * 0.5 + PI * 0.25
				var d_vec := Vector2(cos(a_ang), sin(a_ang))
				draw_line(center_local + d_vec * (r_inner * 0.75), center_local + d_vec * (r_outer + 6.0 * fade_b), _clamp_col(core_color, 0.85 * fade_b), 1.3, false)


static func _facing_sign(player: Node) -> float:
	var raw: Variant = player.get("facing")
	if raw is int or raw is float:
		return -1.0 if float(raw) < 0.0 else 1.0
	return 1.0


static func _float_prop(obj: Object, prop: StringName, fallback: float = 0.0) -> float:
	var raw: Variant = obj.get(prop)
	if raw is float or raw is int:
		return float(raw)
	return fallback


static func _vec2_prop(obj: Object, prop: StringName) -> Vector2:
	var raw: Variant = obj.get(prop)
	if raw is Vector2:
		return raw as Vector2
	return Vector2.ZERO
