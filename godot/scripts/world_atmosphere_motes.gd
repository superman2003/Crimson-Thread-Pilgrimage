extends Node2D
## Six-biome differentiated hand-drawn weather phenomena (48 pre-allocated
## viewport-wrapped zero-GC SoA elements across mid-ground z=-81 and foreground
## z=11 with 110px player focus exclusion), player high-speed wake deflection,
## blade/dash vortex swirl, and opt-in dark-room player rim light.

const LEVEL_HOST := preload("res://scripts/level_host.gd")
const DECORATIVE_MOTION := preload("res://scripts/decorative_motion.gd")

const MOTE_COUNT := 48
const MID_COUNT := 32
const FRAME_SECONDS := 1.0 / 30.0
const WRAP_SIZE := Vector2(1520.0, 960.0)
const PLAYER_FOCUS_OFFSET := Vector2(0.0, -42.0)
const PLAYER_CLEAR_INNER := 72.0
const PLAYER_CLEAR_OUTER := 110.0
const WAKE_SPEED_MIN := 180.0
const WAKE_RUN_RADIUS := 132.0
const WAKE_DASH_RADIUS := 172.0
const WAKE_TELEPORT_MAX_STEP := 160.0
const RIM_OWNER_META := &"rim_light_owner_id"
const VIEW_CULL_MARGIN := 48.0
const ALPHA_CULL_MIN := 0.015
const DISC_SEGS := 10

const THEME_CONFIG := {
	"moss_cavern": {
		"primary": Color(0.73, 0.88, 0.60, 0.42),
		"secondary": Color(0.92, 0.95, 0.82, 0.34),
		"vx": Vector2(-10.0, 14.0),
		"vy": Vector2(-20.0, -6.0),
		"size": Vector2(1.8, 3.2),
		"style": 0, # luminous moss-spores with trailing cilia + soft bell-dust halos
		"motif": "moss_spores_bell_dust",
		"secondary_motif": "bell_dust_halos",
		"sway": 15.0,
		"sway_freq": 0.95,
		"spin": Vector2(-0.9, 0.9),
		"stretch": Vector2(0.95, 1.45),
		"rim_strength": 0.0,
		"rim_color": Color(0.92, 0.88, 0.80, 1.0),
	},
	"rain_foundry": {
		"primary": Color(0.70, 0.86, 0.92, 0.28),
		"secondary": Color(0.80, 0.88, 0.90, 0.20),
		"vx": Vector2(-134.0, -94.0),
		"vy": Vector2(315.0, 400.0),
		"size": Vector2(1.3, 2.3),
		"style": 1, # velocity-aligned slanted canal rain needles + rising curling forge-steam wisps
		"motif": "canal_rain_forge_steam",
		"secondary_motif": "forge_steam_wisps",
		"sway": 7.0,
		"sway_freq": 0.80,
		"spin": Vector2(-0.7, 0.7),
		"stretch": Vector2(1.15, 1.85),
		"rim_strength": 0.12,
		"rim_color": Color(0.76, 0.88, 0.90, 1.0),
	},
	"salt_archive": {
		"primary": Color(0.93, 0.89, 0.79, 0.38),
		"secondary": Color(0.86, 0.88, 0.98, 0.38),
		"vx": Vector2(-12.0, 12.0),
		"vy": Vector2(12.0, 26.0),
		"size": Vector2(1.8, 3.1),
		"style": 2, # 3D-foreshortened tumbling vellum page-flakes + sharp 4-point diamond salt glints
		"motif": "vellum_pages_salt_glints",
		"secondary_motif": "salt_crystal_glints",
		"sway": 14.0,
		"sway_freq": 1.15,
		"spin": Vector2(1.4, 3.1),
		"stretch": Vector2(1.15, 1.65),
		"rim_strength": 0.0,
		"rim_color": Color(0.92, 0.88, 0.80, 1.0),
	},
	"string_greenhouse": {
		"primary": Color(0.92, 0.84, 0.76, 0.44),
		"secondary": Color(0.96, 0.84, 0.46, 0.44),
		"vx": Vector2(-18.0, 18.0),
		"vy": Vector2(14.0, 28.0),
		"size": Vector2(2.0, 3.4),
		"style": 3, # fluttering botanical flower-petals + warm amber golden pollen clusters
		"motif": "conservatory_petals_pollen",
		"secondary_motif": "golden_pollen_clusters",
		"sway": 22.0,
		"sway_freq": 1.45,
		"spin": Vector2(-2.1, 2.1),
		"stretch": Vector2(1.20, 1.75),
		"rim_strength": 0.12,
		"rim_color": Color(0.84, 0.93, 0.74, 1.0),
	},
	"obsidian_pilgrim": {
		"primary": Color(0.98, 0.48, 0.22, 0.50),
		"secondary": Color(0.38, 0.34, 0.44, 0.42),
		"vx": Vector2(-168.0, -108.0),
		"vy": Vector2(-32.0, -6.0),
		"size": Vector2(1.7, 3.1),
		"style": 4, # fast wind-driven diagonal ember-cinders + tumbling cooling ash flakes
		"motif": "ember_cinders_ash_flakes",
		"secondary_motif": "cooling_ash_flakes",
		"sway": 10.0,
		"sway_freq": 1.30,
		"spin": Vector2(2.0, 4.4),
		"stretch": Vector2(1.10, 1.75),
		"rim_strength": 0.12,
		"rim_color": Color(0.96, 0.74, 0.56, 1.0),
	},
	"silent_crown": {
		"primary": Color(0.95, 0.82, 0.50, 0.40),
		"secondary": Color(0.84, 0.90, 0.99, 0.42),
		"vx": Vector2(-7.0, 7.0),
		"vy": Vector2(-32.0, -14.0),
		"size": Vector2(1.7, 3.0),
		"style": 5, # ascending golden harmonic silk-filaments + crisp 6-ray cold starlight motes
		"motif": "harmonic_silk_starlight",
		"secondary_motif": "starlight_motes",
		"sway": 10.0,
		"sway_freq": 1.10,
		"spin": Vector2(-0.85, 0.85),
		"stretch": Vector2(1.30, 2.05),
		"rim_strength": 0.12,
		"rim_color": Color(0.88, 0.84, 0.94, 1.0),
	},
}

const DARK_ROOM_RIM_STRENGTH := 0.24
const DARK_ROOM_RIM_COLOR := Color(0.95, 0.88, 0.72, 1.0)

var theme := "moss_cavern"
var region_id := ""
var elapsed := 0.0
var active_density_scale := 1.0
var active_mote_count := MOTE_COUNT
var last_applied_rim_strength := 0.0
var wake_deflection_count := 0
var last_wake_speed := 0.0

var _mx := PackedFloat32Array()
var _my := PackedFloat32Array()
var _vx := PackedFloat32Array()
var _vy := PackedFloat32Array()
var _swirl_x := PackedFloat32Array()
var _swirl_y := PackedFloat32Array()
var _size := PackedFloat32Array()
var _phase := PackedFloat32Array()
var _alpha := PackedFloat32Array()
var _parallax := PackedFloat32Array()
var _angle := PackedFloat32Array()
var _spin := PackedFloat32Array()
var _stretch := PackedFloat32Array()
var _variant := PackedInt32Array()

# Pre-allocated scratch buffers for single-batch CanvasItem geometry in _draw_layer.
var _batch_verts := PackedVector2Array()
var _batch_cols := PackedColorArray()
var _batch_indices := PackedInt32Array()
var _disc_cos := PackedFloat32Array()
var _disc_sin := PackedFloat32Array()

var _near_drawer: NearMotesDrawer
var _accum := 0.0
var _camera_center := Vector2.ZERO
var _has_camera := false
var _player_focus := Vector2(INF, INF)
var _prev_player_focus := Vector2(INF, INF)
var _has_player_focus := false
var _has_prev_player_focus := false
var _player_velocity := Vector2.ZERO
var _player_dashing := false
var _boss_room_ids: Dictionary = {}
var _hidden_for_reduced_motion := false

var _cached_host_id := 0
var _host_has_loading := false
var _host_has_transition := false
var _host_has_overlay := false
var _host_has_player := false
var _host_has_room := false
var _host_has_map_room := false
var _host_has_cave := false
var _host_has_boss_actor := false
var _host_has_boss_lock := false
var _host_has_cinema_grade := false
var _cached_player_id := 0
var _player_has_hp := false
var _player_has_flash := false
var _player_has_run := false
var _player_has_ui_lock := false
var _player_has_velocity := false
var _player_has_dash_timer := false
var _applied_rim_player: WeakRef = null
var _applied_rim_value := -1.0
var _applied_rim_color := Color.TRANSPARENT


class NearMotesDrawer extends Node2D:
	var owner_motes: Node2D

	func _draw() -> void:
		if is_instance_valid(owner_motes):
			owner_motes._draw_layer(self, true)


func _init() -> void:
	name = "WorldAtmosphereMotes"
	z_as_relative = false
	z_index = -81
	_mx.resize(MOTE_COUNT)
	_my.resize(MOTE_COUNT)
	_vx.resize(MOTE_COUNT)
	_vy.resize(MOTE_COUNT)
	_swirl_x.resize(MOTE_COUNT)
	_swirl_y.resize(MOTE_COUNT)
	_size.resize(MOTE_COUNT)
	_phase.resize(MOTE_COUNT)
	_alpha.resize(MOTE_COUNT)
	_parallax.resize(MOTE_COUNT)
	_angle.resize(MOTE_COUNT)
	_spin.resize(MOTE_COUNT)
	_stretch.resize(MOTE_COUNT)
	_variant.resize(MOTE_COUNT)
	_disc_cos.resize(DISC_SEGS)
	_disc_sin.resize(DISC_SEGS)
	for k in DISC_SEGS:
		var a := float(k) * (TAU / float(DISC_SEGS))
		_disc_cos[k] = cos(a)
		_disc_sin[k] = sin(a)


func _ensure_near_drawer() -> void:
	if is_instance_valid(_near_drawer):
		return
	_near_drawer = NearMotesDrawer.new()
	_near_drawer.name = "NearAtmosphereMotes"
	_near_drawer.owner_motes = self
	_near_drawer.z_as_relative = false
	_near_drawer.z_index = 11
	_near_drawer.set_process(false)
	add_child(_near_drawer)


func configure(theme_id: String, chapter: Dictionary) -> void:
	name = "WorldAtmosphereMotes"
	theme = theme_id if THEME_CONFIG.has(theme_id) else "moss_cavern"
	region_id = String(chapter.get("id", ""))
	z_as_relative = false
	z_index = -81
	_ensure_near_drawer()
	_boss_room_ids.clear()
	var boss_data: Variant = chapter.get("boss", {})
	if boss_data is Dictionary:
		var boss_room := String(boss_data.get("room_id", ""))
		if not boss_room.is_empty():
			_boss_room_ids[boss_room] = true
	for room in chapter.get("map_rooms", []):
		if not (room is Dictionary):
			continue
		var rid := String(room.get("id", ""))
		var lower := rid.to_lower()
		if lower.contains("boss") or lower == "silent_throne" or lower == "mirror_pool":
			_boss_room_ids[rid] = true

	var cfg: Dictionary = THEME_CONFIG[theme]
	var vx_range: Vector2 = cfg.vx
	var vy_range: Vector2 = cfg.vy
	var size_range: Vector2 = cfg.size
	var spin_range: Vector2 = cfg.spin
	var stretch_range: Vector2 = cfg.stretch
	var style := int(cfg.style)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s|%s|atmosphere_motes_v2" % [theme, region_id])
	for i in MOTE_COUNT:
		var is_near := i >= MID_COUNT
		var is_secondary := ((i >> 1) % 2 == 1) if style == 4 else (i % 3 == 0)
		_mx[i] = rng.randf_range(0.0, WRAP_SIZE.x)
		_my[i] = rng.randf_range(0.0, WRAP_SIZE.y)
		var vx := rng.randf_range(vx_range.x, vx_range.y)
		var vy := rng.randf_range(vy_range.x, vy_range.y)
		var spin_val := rng.randf_range(spin_range.x, spin_range.y)
		if spin_range.x > 0.0 and ((i >> 2) % 2 == 1):
			spin_val = -spin_val
		var stretch_val := rng.randf_range(stretch_range.x, stretch_range.y)
		if style == 0 and is_secondary:
			# Soft bell-dust halos float buoyantly with minimal horizontal drift.
			vx = rng.randf_range(-6.0, 6.0)
			vy = rng.randf_range(-10.0, 4.0)
			spin_val *= 0.4
		elif style == 1 and is_secondary:
			# Rain foundry low curling rising forge-steam wisps.
			vx = rng.randf_range(-12.0, 14.0)
			vy = rng.randf_range(-38.0, -20.0)
			stretch_val = rng.randf_range(1.0, 1.5)
		elif style == 2 and is_secondary:
			# Prismatic salt-crystal glints drift quietly with slow crystalline shimmer.
			vx = rng.randf_range(-6.0, 6.0)
			vy = rng.randf_range(8.0, 18.0)
			spin_val = rng.randf_range(-0.6, 0.6)
			stretch_val = rng.randf_range(1.0, 1.45)
		elif style == 3 and is_secondary:
			# Warm golden amber pollen clusters rise gently in conservatory thermals.
			vx = rng.randf_range(-10.0, 10.0)
			vy = rng.randf_range(-14.0, 6.0)
			spin_val = rng.randf_range(-0.9, 0.9)
		elif style == 4 and is_secondary:
			# Cooling dark ash flakes tumble diagonally downward on the ridge wind.
			vx = rng.randf_range(-148.0, -92.0)
			vy = rng.randf_range(18.0, 48.0)
		elif style == 5 and is_secondary:
			# Cold 6-ray starlight motes drift serenely upward near the Spire.
			vx = rng.randf_range(-5.0, 5.0)
			vy = rng.randf_range(-12.0, -3.0)
			spin_val = rng.randf_range(-0.5, 0.5)
		_vx[i] = vx
		_vy[i] = vy
		_swirl_x[i] = 0.0
		_swirl_y[i] = 0.0
		_size[i] = rng.randf_range(size_range.x, size_range.y) * (1.15 if is_near else 1.0)
		_phase[i] = rng.randf_range(0.0, TAU)
		_alpha[i] = rng.randf_range(0.55, 1.0) * (0.58 if is_near else 1.0)
		_parallax[i] = rng.randf_range(1.06, 1.20) if is_near else rng.randf_range(0.76, 0.92)
		_angle[i] = rng.randf_range(-PI, PI)
		_spin[i] = spin_val
		_stretch[i] = stretch_val
		_variant[i] = 1 if is_secondary else 0
	elapsed = 0.0
	_accum = 0.0
	active_density_scale = 1.0
	active_mote_count = MOTE_COUNT
	wake_deflection_count = 0
	last_wake_speed = 0.0
	_has_prev_player_focus = false
	_prev_player_focus = Vector2(INF, INF)
	_apply_reduced_motion_visibility()
	queue_redraw()
	if is_instance_valid(_near_drawer):
		_near_drawer.queue_redraw()


func biome_weather_profile() -> Dictionary:
	var cfg: Dictionary = THEME_CONFIG.get(theme, THEME_CONFIG["moss_cavern"])
	var mean_speed := 0.0
	var mean_abs_spin := 0.0
	var mean_stretch := 0.0
	var primary_count := 0
	var secondary_count := 0
	var active_primary_count := 0
	var active_secondary_count := 0
	var half_density := active_density_scale < 0.75
	for i in MOTE_COUNT:
		mean_speed += Vector2(_vx[i], _vy[i]).length()
		mean_abs_spin += absf(_spin[i])
		mean_stretch += _stretch[i]
		var is_active := not (half_density and (i % 2 == 1))
		if _variant[i] == 1:
			secondary_count += 1
			if is_active:
				active_secondary_count += 1
		else:
			primary_count += 1
			if is_active:
				active_primary_count += 1
	var inv_n := 1.0 / float(MOTE_COUNT)
	return {
		"theme": theme,
		"style": int(cfg.style),
		"motif": String(cfg.motif),
		"secondary_motif": String(cfg.secondary_motif),
		"mean_speed": mean_speed * inv_n,
		"mean_abs_spin": mean_abs_spin * inv_n,
		"mean_stretch": mean_stretch * inv_n,
		"primary_count": primary_count,
		"secondary_count": secondary_count,
		"active_primary_count": active_primary_count,
		"active_secondary_count": active_secondary_count,
		"active_mote_count": active_mote_count,
		"wake_deflection_count": wake_deflection_count,
	}


func apply_wind_impulse(origin: Vector2, wind_velocity: Vector2, radius: float, is_slash: bool) -> int:
	if not DECORATIVE_MOTION.enabled or not origin.is_finite() or not _has_camera:
		return 0
	var reach := maxf(radius, 90.0)
	var reach_sq := reach * reach
	var affected := 0
	var push_scale := 0.34 if is_slash else 0.16
	var half := WRAP_SIZE * 0.5
	for i in MOTE_COUNT:
		if active_density_scale < 0.75 and (i % 2 == 1):
			continue
		var wx := _mote_world_x(i, half.x)
		var wy := _mote_world_y(i, half.y)
		var dx := wx - origin.x
		var dy := wy - origin.y
		var dist_sq := dx * dx + dy * dy
		if dist_sq > reach_sq:
			continue
		var dist := sqrt(dist_sq)
		var falloff := 1.0 - dist / reach
		var tang_x := -dy / maxf(dist, 12.0)
		var tang_y := dx / maxf(dist, 12.0)
		var spin := (165.0 if is_slash else 70.0) * falloff
		_swirl_x[i] = clampf(_swirl_x[i] + wind_velocity.x * push_scale * falloff + tang_x * spin, -320.0, 320.0)
		_swirl_y[i] = clampf(_swirl_y[i] + wind_velocity.y * push_scale * falloff + tang_y * spin - (28.0 if is_slash else 10.0) * falloff, -280.0, 280.0)
		_angle[i] = wrapf(_angle[i] + (0.65 if is_slash else 0.28) * falloff * (1.0 if tang_x >= 0.0 else -1.0), -PI, PI)
		affected += 1
	if affected > 0:
		queue_redraw()
		if is_instance_valid(_near_drawer):
			_near_drawer.queue_redraw()
	return affected


func swirl_energy() -> float:
	var total := 0.0
	for i in MOTE_COUNT:
		total += absf(_swirl_x[i]) + absf(_swirl_y[i])
	return total


func sync_player_rim_light_now() -> float:
	var host := LEVEL_HOST.of(self)
	if not is_inside_tree() or not _ancestors_visible() or (not visible and not _hidden_for_reduced_motion):
		return 0.0
	if not _owned_by_active_host(host):
		return 0.0
	_sync_player_rim_light(host)
	return last_applied_rim_strength


func _ancestors_visible() -> bool:
	var p := get_parent()
	while p != null:
		if p is CanvasItem and not (p as CanvasItem).visible:
			return false
		p = p.get_parent()
	return true


func _apply_reduced_motion_visibility() -> void:
	if not DECORATIVE_MOTION.enabled:
		if not _hidden_for_reduced_motion or visible or (is_instance_valid(_near_drawer) and _near_drawer.visible):
			_hidden_for_reduced_motion = true
			_swirl_x.fill(0.0)
			_swirl_y.fill(0.0)
			visible = false
			if is_instance_valid(_near_drawer):
				_near_drawer.visible = false
			queue_redraw()
			if is_instance_valid(_near_drawer):
				_near_drawer.queue_redraw()
	elif _hidden_for_reduced_motion:
		_hidden_for_reduced_motion = false
		visible = true
		if is_instance_valid(_near_drawer):
			_near_drawer.visible = true
		queue_redraw()
		if is_instance_valid(_near_drawer):
			_near_drawer.queue_redraw()


func _process(delta: float) -> void:
	if not is_finite(delta) or delta <= 0.0:
		return
	if not is_inside_tree() or not _ancestors_visible():
		return
	if not visible and not _hidden_for_reduced_motion:
		return
	var host := LEVEL_HOST.of(self)
	if not _owned_by_active_host(host):
		return
	# Rim-light readability stays responsive even when decorative motion is off.
	_sync_player_rim_light(host)
	_update_focus_and_camera(host)
	_apply_reduced_motion_visibility()
	if not DECORATIVE_MOTION.enabled or _host_paused(host):
		if _has_player_focus:
			_prev_player_focus = _player_focus
			_has_prev_player_focus = true
		return
	_accum += minf(delta, 0.1)
	if _accum + 0.00001 < FRAME_SECONDS:
		return
	var dt := minf(_accum, 0.1)
	_accum = 0.0
	elapsed += dt
	active_density_scale = 0.5 if _is_boss_or_quiet_room(host) else 1.0
	active_mote_count = MOTE_COUNT / 2 if active_density_scale < 0.75 else MOTE_COUNT
	_step_player_wake(dt)
	var decay := exp(-3.6 * dt)
	for i in MOTE_COUNT:
		_mx[i] = fposmod(_mx[i] + (_vx[i] + _swirl_x[i]) * dt, WRAP_SIZE.x)
		_my[i] = fposmod(_my[i] + (_vy[i] + _swirl_y[i]) * dt, WRAP_SIZE.y)
		_angle[i] = wrapf(_angle[i] + _spin[i] * dt, -PI, PI)
		_swirl_x[i] *= decay
		_swirl_y[i] *= decay
	queue_redraw()
	if is_instance_valid(_near_drawer):
		_near_drawer.queue_redraw()


func _step_player_wake(dt: float) -> void:
	if not _has_player_focus or not _has_camera:
		_has_prev_player_focus = false
		last_wake_speed = 0.0
		return
	var wake_vel := _player_velocity
	if not wake_vel.is_finite() or wake_vel.length_squared() < 100.0:
		if _has_prev_player_focus:
			var step_delta := _player_focus - _prev_player_focus
			if step_delta.is_finite() and step_delta.length() <= WAKE_TELEPORT_MAX_STEP:
				wake_vel = step_delta / maxf(dt, FRAME_SECONDS)
			else:
				wake_vel = Vector2.ZERO
		else:
			wake_vel = Vector2.ZERO
	_prev_player_focus = _player_focus
	_has_prev_player_focus = true
	var speed := wake_vel.length()
	last_wake_speed = speed
	if not _player_dashing and speed < WAKE_SPEED_MIN:
		return
	if speed < 1.0:
		return
	var v_dir := wake_vel / speed
	var radius := WAKE_DASH_RADIUS if _player_dashing else WAKE_RUN_RADIUS
	var radius_sq := radius * radius
	var clamped_speed := minf(speed, 860.0)
	var strength_base := clamped_speed * (0.42 if _player_dashing else 0.20) * clampf(dt * 12.0, 0.25, 1.0)
	var half := WRAP_SIZE * 0.5
	var start_idx := 0 if _player_dashing else MID_COUNT
	for i in range(start_idx, MOTE_COUNT):
		if active_density_scale < 0.75 and (i % 2 == 1):
			continue
		var wx := _mote_world_x(i, half.x)
		var wy := _mote_world_y(i, half.y)
		var dx := wx - _player_focus.x
		var dy := wy - _player_focus.y
		var dist_sq := dx * dx + dy * dy
		if dist_sq > radius_sq:
			continue
		var dist := sqrt(dist_sq)
		var falloff := 1.0 - dist / radius
		var layer_scale := 1.0 if i >= MID_COUNT else 0.45
		var push_mag := strength_base * falloff * layer_scale
		var inv_d := 1.0 / maxf(dist, 12.0)
		var away_x := dx * inv_d
		var away_y := dy * inv_d
		var side := 1.0 if (v_dir.x * dy - v_dir.y * dx) >= 0.0 else -1.0
		var perp_x := -v_dir.y * side
		var perp_y := v_dir.x * side
		var imp_x := (perp_x * 0.70 + away_x * 0.30 + v_dir.x * 0.22) * push_mag
		var imp_y := (perp_y * 0.70 + away_y * 0.30 + v_dir.y * 0.22) * push_mag - 10.0 * falloff * layer_scale
		_swirl_x[i] = clampf(_swirl_x[i] + imp_x, -320.0, 320.0)
		_swirl_y[i] = clampf(_swirl_y[i] + imp_y, -280.0, 280.0)
		_angle[i] = wrapf(_angle[i] + side * 0.45 * falloff * layer_scale, -PI, PI)
		wake_deflection_count += 1


func _exit_tree() -> void:
	_clear_applied_rim_light()


func _owned_by_active_host(host: Node) -> bool:
	if not is_instance_valid(host) or LEVEL_HOST.container(host) == null:
		return true
	var parent := get_parent()
	if parent != null and LEVEL_HOST.owns(host, parent):
		return true
	return LEVEL_HOST.owns(host, self)


func _cache_host_caps(host: Node) -> void:
	var hid := host.get_instance_id()
	if _cached_host_id == hid:
		return
	_cached_host_id = hid
	_host_has_loading = &"world_loading" in host
	_host_has_transition = &"chapter_transitioning" in host
	_host_has_overlay = &"active_overlay" in host
	_host_has_player = &"player" in host
	_host_has_room = &"current_room_id" in host
	_host_has_map_room = host.has_method("_map_room_by_id")
	_host_has_cave = &"cave_world" in host
	_host_has_boss_actor = &"boss_actor" in host
	_host_has_boss_lock = &"boss_arena_lock_body" in host
	_host_has_cinema_grade = &"world_cinema_grade" in host


func _cache_player_caps(player: Node) -> void:
	var pid := player.get_instance_id()
	if _cached_player_id == pid:
		return
	_cached_player_id = pid
	_player_has_hp = &"hp" in player
	_player_has_flash = &"flash_material" in player
	_player_has_run = &"grounded_run" in player
	_player_has_ui_lock = &"ui_input_locked" in player
	_player_has_velocity = &"velocity" in player
	_player_has_dash_timer = &"dash_timer" in player


func _host_paused(host: Node) -> bool:
	if not is_instance_valid(host) or host.is_queued_for_deletion():
		return false
	_cache_host_caps(host)
	var h: Variant = host
	if _host_has_loading and h.world_loading == true:
		return true
	if _host_has_transition and h.chapter_transitioning == true:
		return true
	if _host_has_overlay:
		var overlay: Variant = h.active_overlay
		if overlay is String and not overlay.is_empty():
			return true
	if _host_has_player:
		var p: Variant = h.player
		if is_instance_valid(p):
			_cache_player_caps(p)
			if _player_has_hp and float(p.hp) <= 0.0:
				return true
			if _player_has_ui_lock and bool(p.ui_input_locked):
				return true
	return false


func _is_boss_or_quiet_room(host: Node) -> bool:
	if not is_instance_valid(host):
		return false
	_cache_host_caps(host)
	var h: Variant = host
	if _host_has_boss_lock and is_instance_valid(h.boss_arena_lock_body):
		return true
	if _host_has_room:
		var rid := String(h.current_room_id)
		if _boss_room_ids.has(rid):
			return true
	if _host_has_boss_actor and is_instance_valid(h.boss_actor):
		var boss: Variant = h.boss_actor
		if (&"dying" in boss and not bool(boss.dying)) and (&"engage_announced" in boss and bool(boss.engage_announced)):
			return true
	return false


func _is_dark_room(host: Node) -> bool:
	if not is_instance_valid(host):
		return false
	_cache_host_caps(host)
	var h: Variant = host
	var default_vis := "normal"
	if _host_has_cave and is_instance_valid(h.cave_world):
		var cw: Variant = h.cave_world
		if &"fog" in cw and is_instance_valid(cw.fog) and bool(cw.fog.visible):
			return true
		if &"default_visibility" in cw:
			default_vis = String(cw.default_visibility)
	if _host_has_map_room and _host_has_room:
		var room: Variant = host._map_room_by_id(String(h.current_room_id))
		if room is Dictionary:
			return String(room.get("visibility", default_vis)) == "dark"
	return default_vis == "dark"


func _sync_player_rim_light(host: Node) -> void:
	if not is_instance_valid(host):
		return
	_cache_host_caps(host)
	if not _host_has_player:
		return
	var h: Variant = host
	if _host_has_cinema_grade and is_instance_valid(h.world_cinema_grade):
		return
	var player: Variant = h.player
	if not is_instance_valid(player):
		return
	_cache_player_caps(player)
	if not _player_has_flash:
		return
	var mat: Variant = player.flash_material
	if not (mat is ShaderMaterial):
		return
	var cfg: Dictionary = THEME_CONFIG.get(theme, THEME_CONFIG["moss_cavern"])
	var dark := _is_dark_room(host)
	var target_strength := DARK_ROOM_RIM_STRENGTH if dark else float(cfg.rim_strength)
	var target_color: Color = DARK_ROOM_RIM_COLOR if dark else Color(cfg.rim_color)
	var prev_player: Node = _applied_rim_player.get_ref() if _applied_rim_player != null else null
	if prev_player == player and is_equal_approx(_applied_rim_value, target_strength) and _applied_rim_color.is_equal_approx(target_color):
		return
	(mat as ShaderMaterial).set_shader_parameter("rim_strength", target_strength)
	(mat as ShaderMaterial).set_shader_parameter("rim_color", target_color)
	if _player_has_run and is_instance_valid(player.grounded_run) and player.grounded_run.has_method("_sync_materials"):
		player.grounded_run._sync_materials()
	(player as Node).set_meta(RIM_OWNER_META, get_instance_id())
	_applied_rim_player = weakref(player)
	_applied_rim_value = target_strength
	_applied_rim_color = target_color
	last_applied_rim_strength = target_strength


func _clear_applied_rim_light() -> void:
	if _applied_rim_player == null:
		return
	var player: Variant = _applied_rim_player.get_ref()
	_applied_rim_player = null
	_applied_rim_value = -1.0
	last_applied_rim_strength = 0.0
	if not is_instance_valid(player):
		return
	if int((player as Node).get_meta(RIM_OWNER_META, 0)) != get_instance_id():
		return
	(player as Node).remove_meta(RIM_OWNER_META)
	if &"flash_material" in player and player.flash_material is ShaderMaterial:
		(player.flash_material as ShaderMaterial).set_shader_parameter("rim_strength", 0.0)
	if &"grounded_run" in player and is_instance_valid(player.grounded_run) and player.grounded_run.has_method("_sync_materials"):
		player.grounded_run._sync_materials()


func _update_focus_and_camera(host: Node) -> void:
	_has_player_focus = false
	_player_velocity = Vector2.ZERO
	_player_dashing = false
	if is_instance_valid(host):
		_cache_host_caps(host)
		if _host_has_player:
			var h: Variant = host
			var p: Variant = h.player
			if is_instance_valid(p) and p is Node2D:
				_cache_player_caps(p)
				_player_focus = (p as Node2D).global_position + PLAYER_FOCUS_OFFSET
				_has_player_focus = true
				if _player_has_velocity:
					var pv: Variant = p.velocity
					if pv is Vector2 and (pv as Vector2).is_finite():
						_player_velocity = pv as Vector2
				if _player_has_dash_timer:
					var dt_val: Variant = p.dash_timer
					if (dt_val is float or dt_val is int) and float(dt_val) > 0.0:
						_player_dashing = true
	var vp := get_viewport()
	if vp != null:
		var xform := vp.get_canvas_transform()
		var vrect := get_viewport_rect()
		if vrect.size.x > 0.0 and vrect.size.y > 0.0 and absf(xform.determinant()) > 0.0001:
			_camera_center = xform.affine_inverse() * (vrect.position + vrect.size * 0.5)
			_has_camera = true
			return
	if _has_player_focus:
		_camera_center = _player_focus
		_has_camera = true


func _mote_world_x(i: int, half_w: float) -> float:
	var shifted := _mx[i] - _camera_center.x * _parallax[i]
	return _camera_center.x - half_w + fposmod(shifted, WRAP_SIZE.x)


func _mote_world_y(i: int, half_h: float) -> float:
	var shifted := _my[i] - _camera_center.y * _parallax[i]
	return _camera_center.y - half_h + fposmod(shifted, WRAP_SIZE.y)


func _draw() -> void:
	_draw_layer(self, false)


func _draw_layer(target: CanvasItem, near_layer: bool) -> void:
	if not _has_camera or not DECORATIVE_MOTION.enabled:
		return
	var cfg: Dictionary = THEME_CONFIG.get(theme, THEME_CONFIG["moss_cavern"])
	var primary: Color = cfg.primary
	var secondary: Color = cfg.secondary
	var style := int(cfg.style)
	var sway_amp := float(cfg.sway)
	var sway_freq := float(cfg.sway_freq)
	var half := WRAP_SIZE * 0.5
	var cull_min_x := _camera_center.x - (half.x + VIEW_CULL_MARGIN)
	var cull_max_x := _camera_center.x + (half.x + VIEW_CULL_MARGIN)
	var cull_min_y := _camera_center.y - (half.y + VIEW_CULL_MARGIN)
	var cull_max_y := _camera_center.y + (half.y + VIEW_CULL_MARGIN)
	var vp := target.get_viewport()
	if vp != null:
		var vrect := target.get_viewport_rect()
		var xform := target.get_global_transform_with_canvas()
		if vrect.size.x > 0.0 and vrect.size.y > 0.0 and absf(xform.determinant()) > 0.0001:
			var inv := xform.affine_inverse()
			var p0 := inv * vrect.position
			var p1 := inv * Vector2(vrect.end.x, vrect.position.y)
			var p2 := inv * vrect.end
			var p3 := inv * Vector2(vrect.position.x, vrect.end.y)
			cull_min_x = minf(minf(p0.x, p1.x), minf(p2.x, p3.x)) - VIEW_CULL_MARGIN
			cull_max_x = maxf(maxf(p0.x, p1.x), maxf(p2.x, p3.x)) + VIEW_CULL_MARGIN
			cull_min_y = minf(minf(p0.y, p1.y), minf(p2.y, p3.y)) - VIEW_CULL_MARGIN
			cull_max_y = maxf(maxf(p0.y, p1.y), maxf(p2.y, p3.y)) + VIEW_CULL_MARGIN

	_batch_verts.clear()
	_batch_cols.clear()
	_batch_indices.clear()

	var start_idx := MID_COUNT if near_layer else 0
	var end_idx := MOTE_COUNT if near_layer else MID_COUNT
	for i in range(start_idx, end_idx):
		if active_density_scale < 0.75 and (i % 2 == 1):
			continue
		var wx := _mote_world_x(i, half.x)
		var wy := _mote_world_y(i, half.y)
		var variant := _variant[i]
		var phase := _phase[i]
		if style == 0:
			# Gentle upward thermal eddy loops for moss-spores and bell-dust.
			wx += sin(elapsed * sway_freq + phase) * sway_amp
			wy += cos(elapsed * (sway_freq * 0.78) + phase * 1.4) * (sway_amp * 0.52)
		elif style == 1:
			# Crisp straight rain streaks; curling eddy on rising forge-steam only.
			if variant == 1:
				wx += sin(elapsed * sway_freq + phase) * (sway_amp * 1.4)
				wy += cos(elapsed * 0.65 + phase * 1.2) * (sway_amp * 0.35)
		elif style == 3 and variant == 0:
			# Wide leaf-fall side-to-side flutter for conservatory flower-petals.
			wx += sin(elapsed * sway_freq + phase) * sway_amp
			wy += absf(cos(elapsed * sway_freq + phase)) * (sway_amp * 0.28)
		else:
			wx += sin(elapsed * sway_freq + phase) * sway_amp
			wy += cos(elapsed * (sway_freq * 0.75) + phase * 1.3) * (sway_amp * 0.42)

		if wx < cull_min_x or wx > cull_max_x or wy < cull_min_y or wy > cull_max_y:
			continue

		var alpha_mult := _alpha[i]
		if near_layer and _has_player_focus:
			var d := Vector2(wx, wy).distance_to(_player_focus)
			if d <= PLAYER_CLEAR_INNER:
				continue
			if d < PLAYER_CLEAR_OUTER:
				alpha_mult *= smoothstep(PLAYER_CLEAR_INNER, PLAYER_CLEAR_OUTER, d)

		var base_col := secondary if variant == 1 else primary
		if base_col.a * alpha_mult < ALPHA_CULL_MIN:
			continue
		var sz := _size[i]
		var stretch := _stretch[i]
		var ang := _angle[i]
		var pos := Vector2(wx, wy)
		match style:
			0:
				_draw_moss_cavern(pos, sz, stretch, ang, phase, variant, base_col, alpha_mult)
			1:
				_draw_rain_foundry(i, pos, sz, stretch, ang, variant, base_col, alpha_mult)
			2:
				_draw_salt_archive(pos, sz, stretch, ang, phase, variant, base_col, alpha_mult)
			3:
				_draw_string_greenhouse(pos, sz, stretch, ang, phase, variant, base_col, alpha_mult)
			4:
				_draw_obsidian_pilgrim(i, pos, sz, stretch, ang, phase, variant, base_col, alpha_mult)
			_:
				_draw_silent_crown(pos, sz, stretch, ang, phase, variant, base_col, alpha_mult)

	if not _batch_indices.is_empty():
		RenderingServer.canvas_item_add_triangle_array(target.get_canvas_item(), _batch_indices, _batch_verts, _batch_cols)


func _batch_disc(center: Vector2, radius: float, col: Color) -> void:
	if radius <= 0.05 or col.a < ALPHA_CULL_MIN:
		return
	var base := _batch_verts.size()
	_batch_verts.append(center)
	_batch_cols.append(col)
	for k in DISC_SEGS:
		_batch_verts.append(Vector2(center.x + _disc_cos[k] * radius, center.y + _disc_sin[k] * radius))
		_batch_cols.append(col)
	for k in DISC_SEGS:
		var nxt := 1 if (k + 1 == DISC_SEGS) else (k + 2)
		_batch_indices.append(base)
		_batch_indices.append(base + k + 1)
		_batch_indices.append(base + nxt)


func _batch_ring(center: Vector2, radius: float, width: float, col: Color, a0: float, a1: float, segs: int) -> void:
	if radius <= 0.1 or col.a < ALPHA_CULL_MIN or segs < 2:
		return
	var hw := maxf(0.5, width * 0.5)
	var r_in := maxf(0.1, radius - hw)
	var r_out := radius + hw
	var closed := is_equal_approx(absf(a1 - a0), TAU)
	var ring_pts := segs if closed else (segs + 1)
	var base := _batch_verts.size()
	var step := (a1 - a0) / float(segs)
	for k in ring_pts:
		var a := a0 + float(k) * step
		var ca := cos(a)
		var sa := sin(a)
		_batch_verts.append(Vector2(center.x + ca * r_in, center.y + sa * r_in))
		_batch_verts.append(Vector2(center.x + ca * r_out, center.y + sa * r_out))
		_batch_cols.append(col)
		_batch_cols.append(col)
	for k in segs:
		var i0 := base + k * 2
		var i1 := base + ((0 if (closed and k + 1 == segs) else (k + 1)) * 2)
		_batch_indices.append(i0)
		_batch_indices.append(i0 + 1)
		_batch_indices.append(i1 + 1)
		_batch_indices.append(i0)
		_batch_indices.append(i1 + 1)
		_batch_indices.append(i1)


func _batch_quad(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, col: Color) -> void:
	if col.a < ALPHA_CULL_MIN:
		return
	var base := _batch_verts.size()
	_batch_verts.append(p0)
	_batch_verts.append(p1)
	_batch_verts.append(p2)
	_batch_verts.append(p3)
	_batch_cols.append(col)
	_batch_cols.append(col)
	_batch_cols.append(col)
	_batch_cols.append(col)
	_batch_indices.append(base)
	_batch_indices.append(base + 1)
	_batch_indices.append(base + 2)
	_batch_indices.append(base)
	_batch_indices.append(base + 2)
	_batch_indices.append(base + 3)


func _batch_poly6(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, p4: Vector2, p5: Vector2, col: Color) -> void:
	if col.a < ALPHA_CULL_MIN:
		return
	var base := _batch_verts.size()
	_batch_verts.append(p0)
	_batch_verts.append(p1)
	_batch_verts.append(p2)
	_batch_verts.append(p3)
	_batch_verts.append(p4)
	_batch_verts.append(p5)
	for _k in 6:
		_batch_cols.append(col)
	for k in range(1, 5):
		_batch_indices.append(base)
		_batch_indices.append(base + k)
		_batch_indices.append(base + k + 1)


func _batch_segment(a: Vector2, b: Vector2, width: float, col: Color) -> void:
	if col.a < ALPHA_CULL_MIN:
		return
	var d := b - a
	var len_sq := d.length_squared()
	if len_sq <= 0.0001:
		return
	var inv_len := 1.0 / sqrt(len_sq)
	var hw := maxf(0.5, width * 0.5)
	var n := Vector2(-d.y * inv_len * hw, d.x * inv_len * hw)
	_batch_quad(a - n, b - n, b + n, a + n, col)


func _draw_moss_cavern(pos: Vector2, sz: float, stretch: float, ang: float, phase: float, variant: int, base_col: Color, alpha_mult: float) -> void:
	var pulse := 0.72 + 0.28 * sin(elapsed * 1.9 + phase)
	var col := Color(base_col.r, base_col.g, base_col.b, base_col.a * alpha_mult * pulse)
	if col.a < ALPHA_CULL_MIN:
		return
	if variant == 1:
		# Soft bell-dust halo ring with pale luminous core.
		_batch_disc(pos, sz * 2.25, Color(col.r, col.g, col.b, col.a * 0.18))
		_batch_ring(pos, sz * 1.55 * stretch * 0.85, maxf(1.0, sz * 0.34), Color(col.r, col.g, col.b, col.a * 0.58), 0.0, TAU, 10)
		_batch_disc(pos, sz * 0.68, Color(0.97, 0.99, 0.88, col.a * 0.92))
		return
	# Luminous moss-spore puff with twin trailing organic cilia.
	_batch_disc(pos, sz * 2.05, Color(col.r, col.g, col.b, col.a * 0.22))
	_batch_disc(pos, sz * 1.02, col)
	_batch_disc(pos + Vector2(-sz * 0.18, -sz * 0.18), sz * 0.46, Color(0.95, 0.99, 0.84, col.a * 0.88))
	var tail_ang := PI * 0.5 + sin(elapsed * 2.8 + phase) * 0.32 + ang * 0.12
	var cilia_len := sz * 2.25 * stretch
	var c1 := Vector2(cos(tail_ang - 0.34), sin(tail_ang - 0.34)) * cilia_len
	var c2 := Vector2(cos(tail_ang + 0.34), sin(tail_ang + 0.34)) * (cilia_len * 0.86)
	var cilia_col := Color(col.r, col.g, col.b, col.a * 0.64)
	_batch_segment(pos + c1 * 0.25, pos + c1, maxf(1.0, sz * 0.30), cilia_col)
	_batch_segment(pos + c2 * 0.25, pos + c2, maxf(1.0, sz * 0.28), cilia_col)


func _draw_rain_foundry(i: int, pos: Vector2, sz: float, stretch: float, ang: float, variant: int, base_col: Color, alpha_mult: float) -> void:
	var col := Color(base_col.r, base_col.g, base_col.b, base_col.a * alpha_mult)
	if col.a < ALPHA_CULL_MIN:
		return
	if variant == 1:
		# Rising curling translucent forge-steam wisp.
		var curl := Vector2(cos(ang), sin(ang))
		var r_main := sz * 3.8 * stretch * 0.78
		_batch_disc(pos, r_main, Color(col.r, col.g, col.b, col.a * 0.34))
		_batch_disc(pos + curl * (sz * 2.2) + Vector2(0.0, -sz * 1.3), r_main * 0.68, Color(col.r, col.g, col.b, col.a * 0.44))
		_batch_ring(pos + Vector2(0.0, -sz * 0.8), r_main * 0.78, maxf(1.0, sz * 0.34), Color(col.r, col.g, col.b, col.a * 0.46), ang, ang + 2.1, 6)
		return
	# Crisp velocity-aligned diagonal silver-cyan canal rain needle.
	var vel := Vector2(_vx[i] + _swirl_x[i], _vy[i] + _swirl_y[i])
	var mist_tail := vel * (0.040 * stretch)
	var core_tail := vel * (0.022 * stretch)
	_batch_segment(pos, pos - mist_tail, maxf(1.0, sz * 0.44), Color(col.r, col.g, col.b, col.a * 0.48))
	_batch_segment(pos, pos - core_tail, maxf(1.0, sz * 0.58), Color(0.84, 0.94, 0.98, col.a * 0.92))
	_batch_disc(pos, maxf(0.8, sz * 0.36), Color(0.92, 0.98, 1.0, col.a * 0.95))


func _draw_salt_archive(pos: Vector2, sz: float, stretch: float, ang: float, phase: float, variant: int, base_col: Color, alpha_mult: float) -> void:
	if variant == 1:
		# Sharp 4-point prismatic diamond salt-crystal glint.
		var glint := 0.38 + 0.62 * pow(0.5 + 0.5 * sin(elapsed * 3.1 + phase), 2.0)
		var col := Color(base_col.r, base_col.g, base_col.b, base_col.a * alpha_mult * glint)
		if col.a < ALPHA_CULL_MIN:
			return
		var rx := sz * 1.35 * stretch * 0.82
		var ry := sz * 2.15 * stretch * 0.82
		var ca := cos(ang * 0.35)
		var sa := sin(ang * 0.35)
		var ux := Vector2(ca, sa)
		var uy := Vector2(-sa, ca)
		_batch_quad(pos - uy * ry, pos + ux * rx, pos + uy * ry, pos - ux * rx, Color(col.r, col.g, col.b, col.a * 0.72))
		var ray_col := Color(0.96, 0.98, 1.0, col.a * 0.90)
		_batch_segment(pos - uy * (ry * 1.45), pos + uy * (ry * 1.45), maxf(1.0, sz * 0.28), ray_col)
		_batch_segment(pos - ux * (rx * 1.35), pos + ux * (rx * 1.35), maxf(1.0, sz * 0.26), ray_col)
		_batch_disc(pos, maxf(0.8, sz * 0.38), Color(1.0, 0.99, 0.96, col.a))
		return
	# Miniature 3D-foreshortened tumbling vellum parchment page-flake.
	var col := Color(base_col.r, base_col.g, base_col.b, base_col.a * alpha_mult)
	if col.a < ALPHA_CULL_MIN:
		return
	var foreshort := maxf(0.24, absf(cos(elapsed * 2.1 + phase)))
	var hw := sz * 1.95 * stretch * 0.85
	var hh := sz * 1.28 * foreshort
	var ca := cos(ang)
	var sa := sin(ang)
	var ux := Vector2(ca, sa)
	var uy := Vector2(-sa, ca)
	var skew := sin(elapsed * 1.7 + phase) * (sz * 0.35)
	var q0 := pos - ux * hw - uy * hh + ux * skew
	var q1 := pos + ux * hw - uy * hh + ux * skew
	var q2 := pos + ux * hw + uy * hh - ux * skew
	var q3 := pos - ux * hw + uy * hh - ux * skew
	_batch_quad(q0, q1, q2, q3, col)
	var ink_col := Color(0.46, 0.40, 0.34, col.a * 0.74)
	_batch_segment(q0, q1, 1.0, ink_col)
	_batch_segment(q2, q3, 1.0, ink_col)
	if foreshort > 0.42:
		# Subtle parchment ink script line across the tumbling vellum slip.
		_batch_segment(pos - ux * (hw * 0.55), pos + ux * (hw * 0.55), 1.0, Color(0.52, 0.45, 0.38, col.a * 0.50))


func _draw_string_greenhouse(pos: Vector2, sz: float, stretch: float, ang: float, phase: float, variant: int, base_col: Color, alpha_mult: float) -> void:
	if variant == 1:
		# Breathing warm amber golden pollen cluster.
		var breathe := 0.48 + 0.52 * (0.5 + 0.5 * sin(elapsed * 2.1 + phase))
		var col := Color(base_col.r, base_col.g, base_col.b, base_col.a * alpha_mult * breathe)
		if col.a < ALPHA_CULL_MIN:
			return
		_batch_disc(pos, sz * 2.35, Color(col.r, col.g, col.b, col.a * 0.22))
		var orbit := elapsed * 1.3 + phase
		var r_orb := sz * 0.85
		for k in 3:
			var oa := orbit + float(k) * (TAU / 3.0)
			var gp := pos + Vector2(cos(oa), sin(oa)) * (r_orb * (0.75 if k == 2 else 1.0))
			_batch_disc(gp, sz * (0.52 if k == 0 else 0.38), Color(1.0, 0.91, 0.58, col.a * 0.92))
		return
	# Fluttering curved conservatory flower-petal silhouette with center botanical vein.
	var col := Color(base_col.r, base_col.g, base_col.b, base_col.a * alpha_mult)
	if col.a < ALPHA_CULL_MIN:
		return
	var rock := sin(elapsed * 2.3 + phase) * 0.72 + ang * 0.35
	var foreshort := maxf(0.38, absf(cos(elapsed * 1.9 + phase * 1.2)))
	var plen := sz * 2.15 * stretch * 0.82
	var pw := sz * 1.08 * foreshort
	var ca := cos(rock)
	var sa := sin(rock)
	var ux := Vector2(ca, sa)
	var uy := Vector2(-sa, ca)
	_batch_poly6(
		pos - ux * plen,
		pos - ux * (plen * 0.32) - uy * pw,
		pos + ux * (plen * 0.46) - uy * (pw * 0.82),
		pos + ux * plen,
		pos + ux * (plen * 0.46) + uy * (pw * 0.82),
		pos - ux * (plen * 0.32) + uy * pw,
		col
	)
	_batch_segment(pos - ux * (plen * 0.72), pos + ux * (plen * 0.74), maxf(1.0, sz * 0.28), Color(0.62, 0.76, 0.54, col.a * 0.65))
	_batch_disc(pos + ux * (plen * 0.35), sz * 0.36, Color(0.99, 0.96, 0.88, col.a * 0.72))


func _draw_obsidian_pilgrim(i: int, pos: Vector2, sz: float, stretch: float, ang: float, phase: float, variant: int, base_col: Color, alpha_mult: float) -> void:
	if variant == 1:
		# Tumbling cooling dark ash flake with subtle charcoal silhouette.
		var col := Color(base_col.r, base_col.g, base_col.b, base_col.a * alpha_mult)
		if col.a < ALPHA_CULL_MIN:
			return
		var foreshort := maxf(0.28, absf(cos(elapsed * 2.8 + phase)))
		var rx := sz * 1.48 * stretch * 0.80
		var ry := sz * 1.12 * foreshort
		var ca := cos(ang)
		var sa := sin(ang)
		var ux := Vector2(ca, sa)
		var uy := Vector2(-sa, ca)
		var q0 := pos - ux * rx - uy * (ry * 0.22)
		var q1 := pos + ux * (rx * 0.16) - uy * ry
		var q2 := pos + ux * rx + uy * (ry * 0.26)
		var q3 := pos - ux * (rx * 0.22) + uy * ry
		_batch_quad(q0, q1, q2, q3, col)
		_batch_segment(q0, q1, 1.0, Color(0.84, 0.42, 0.26, col.a * 0.46))
		return
	# Fast wind-driven diagonal glowing orange-crimson ember-cinder with brief tail.
	var flicker := 0.74 + 0.26 * sin(elapsed * 5.2 + phase)
	var col := Color(base_col.r, base_col.g, base_col.b, base_col.a * alpha_mult * flicker)
	if col.a < ALPHA_CULL_MIN:
		return
	var vel := Vector2(_vx[i] + _swirl_x[i], _vy[i] + _swirl_y[i])
	var outer_tail := vel * (0.042 * stretch)
	var inner_tail := vel * (0.022 * stretch)
	_batch_segment(pos, pos - outer_tail, maxf(1.2, sz * 0.72), Color(0.92, 0.26, 0.14, col.a * 0.56))
	_batch_segment(pos, pos - inner_tail, maxf(1.0, sz * 0.52), col)
	_batch_disc(pos, sz * 1.35, Color(0.98, 0.42, 0.18, col.a * 0.24))
	_batch_disc(pos, maxf(0.9, sz * 0.62), Color(1.0, 0.90, 0.64, minf(1.0, col.a * 1.25)))


func _draw_silent_crown(pos: Vector2, sz: float, stretch: float, ang: float, phase: float, variant: int, base_col: Color, alpha_mult: float) -> void:
	if variant == 1:
		# Crisp 6-ray cold starlight mote.
		var twinkle := 0.42 + 0.58 * (0.5 + 0.5 * sin(elapsed * 2.9 + phase))
		var col := Color(base_col.r, base_col.g, base_col.b, base_col.a * alpha_mult * twinkle)
		if col.a < ALPHA_CULL_MIN:
			return
		var r_long := sz * 2.15 * stretch * 0.72
		var r_short := r_long * 0.68
		var rot := ang * 0.22
		for k in 3:
			var ra := rot + float(k) * (PI / 3.0)
			var r_ray := r_long if k == 0 else r_short
			var seg := Vector2(cos(ra), sin(ra)) * r_ray
			_batch_segment(pos - seg, pos + seg, maxf(1.0, sz * 0.30), col)
		_batch_disc(pos, sz * 1.25, Color(col.r, col.g, col.b, col.a * 0.22))
		_batch_disc(pos, maxf(0.85, sz * 0.44), Color(0.97, 0.98, 1.0, minf(1.0, col.a * 1.15)))
		return
	# Ascending golden harmonic silk-filament wisp curving upward toward the Spire.
	var shimmer := 0.70 + 0.30 * sin(elapsed * 2.4 + phase)
	var col := Color(base_col.r, base_col.g, base_col.b, base_col.a * alpha_mult * shimmer)
	if col.a < ALPHA_CULL_MIN:
		return
	var seg_h := sz * 2.35 * stretch
	var amp := sz * 0.95
	var seg_w := maxf(1.0, sz * 0.40)
	var p0 := Vector2(pos.x + sin(elapsed * 2.6 + phase) * amp * 0.4, pos.y - 0.5 * seg_h)
	var prev := p0
	for k in range(1, 4):
		var t := float(k) / 3.0
		var wave_x := sin(elapsed * 2.6 + phase + t * 3.1) * amp * (0.4 + 0.6 * t)
		var nxt := Vector2(pos.x + wave_x, pos.y + (t - 0.5) * seg_h)
		_batch_segment(prev, nxt, seg_w, col)
		prev = nxt
	_batch_disc(p0, maxf(0.8, sz * 0.42), Color(1.0, 0.94, 0.74, minf(1.0, col.a * 1.15)))
