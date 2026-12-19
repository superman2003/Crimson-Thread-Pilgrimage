extends Node2D
## Six-biome blade-wind and pass-by reactive micro-ecology.
## Deterministically populates damped-spring flora/streamers from chapter
## terrain/platforms using pre-allocated PackedFloat32Arrays (30Hz, viewport-
## culled, zero per-frame allocations) and observes the player read-only.

const LEVEL_HOST := preload("res://scripts/level_host.gd")
const DECORATIVE_MOTION := preload("res://scripts/decorative_motion.gd")

const FRAME_SECONDS := 1.0 / 30.0
const VIEWPORT_MARGIN := 180.0
const MAX_CLUSTERS := 220
const MAX_LANDMARK_SKEW := 0.035
const DETACHED_RING_SIZE := 24
const SOFT_LANDMARK_MOTIFS := {"bell": true, "leaf": true, "banner": true, "pages": true}

const BIOME_STYLE := {
	"moss_cavern": {
		"base": Color(0.32, 0.48, 0.30, 0.90),
		"mid": Color(0.50, 0.66, 0.40, 0.92),
		"tip": Color(0.76, 0.86, 0.56, 0.94),
		"accent": Color(0.84, 0.72, 0.44, 0.92),
		"breeze_amp": 0.09,
		"breeze_freq": 1.6,
		"stiff": 42.0,
		"damp": 5.4,
		"height": Vector2(12.0, 24.0),
		"hanging_chance": 0.18,
		"mode": 0, # bronze-tipped bell-grass & dew nodes
	},
	"rain_foundry": {
		"base": Color(0.34, 0.47, 0.51, 0.90),
		"mid": Color(0.58, 0.71, 0.74, 0.90),
		"tip": Color(0.68, 0.92, 0.96, 0.92),
		"accent": Color(0.76, 0.59, 0.38, 0.90),
		"breeze_amp": 0.11,
		"breeze_freq": 2.1,
		"stiff": 36.0,
		"damp": 4.4,
		"height": Vector2(14.0, 28.0),
		"hanging_chance": 0.55,
		"mode": 1, # forged chain-links & falling condensate beads
	},
	"salt_archive": {
		"base": Color(0.65, 0.58, 0.48, 0.88),
		"mid": Color(0.84, 0.79, 0.68, 0.92),
		"tip": Color(0.95, 0.91, 0.82, 0.94),
		"accent": Color(0.78, 0.36, 0.40, 0.88),
		"breeze_amp": 0.08,
		"breeze_freq": 1.4,
		"stiff": 32.0,
		"damp": 4.8,
		"height": Vector2(13.0, 25.0),
		"hanging_chance": 0.45,
		"mode": 2, # wax-sealed bookmark ribbons
	},
	"string_greenhouse": {
		"base": Color(0.30, 0.50, 0.34, 0.90),
		"mid": Color(0.56, 0.78, 0.48, 0.92),
		"tip": Color(0.84, 0.96, 0.68, 0.96),
		"accent": Color(0.92, 0.99, 0.78, 0.92),
		"breeze_amp": 0.12,
		"breeze_freq": 1.8,
		"stiff": 34.0,
		"damp": 4.6,
		"height": Vector2(14.0, 28.0),
		"hanging_chance": 0.34,
		"mode": 3, # glowing bioluminescent pollen capsules
	},
	"obsidian_pilgrim": {
		"base": Color(0.31, 0.25, 0.34, 0.92),
		"mid": Color(0.58, 0.31, 0.34, 0.92),
		"tip": Color(0.88, 0.48, 0.34, 0.94),
		"accent": Color(0.96, 0.66, 0.32, 0.92),
		"breeze_amp": 0.22,
		"breeze_freq": 3.0,
		"stiff": 48.0,
		"damp": 5.2,
		"height": Vector2(14.0, 28.0),
		"hanging_chance": 0.20,
		"mode": 4, # ember-charred prayer pennants
	},
	"silent_crown": {
		"base": Color(0.45, 0.22, 0.32, 0.90),
		"mid": Color(0.74, 0.28, 0.38, 0.92),
		"tip": Color(0.92, 0.78, 0.48, 0.94),
		"accent": Color(0.84, 0.87, 0.95, 0.90),
		"breeze_amp": 0.08,
		"breeze_freq": 1.3,
		"stiff": 28.0,
		"damp": 4.2,
		"height": Vector2(16.0, 32.0),
		"hanging_chance": 0.62,
		"mode": 5, # silver-thread tuning reeds & silk ribbons
	},
}

var theme := "moss_cavern"
var region_id := ""
var elapsed := 0.0
var cluster_count := 0
var active_spring_count := 0
var wind_impulse_count := 0
var slash_impulse_count := 0
var active_detached_count := 0
var detached_launch_count := 0

var _px := PackedFloat32Array()
var _py := PackedFloat32Array()
var _angle := PackedFloat32Array()
var _vel := PackedFloat32Array()
var _length := PackedFloat32Array()
var _stiff := PackedFloat32Array()
var _damp := PackedFloat32Array()
var _phase := PackedFloat32Array()
var _cut := PackedFloat32Array()
var _cut_cd := PackedFloat32Array()
var _kind := PackedInt32Array() # 0=ground tuft, 1=hanging/tassel, 2=accent/glow
var _visible_ids := PackedInt32Array()
var _visible_count := 0
var _has_visibility_pass := false
var _cur_view_rect := Rect2()
var _static_view_rect := Rect2()
var _static_has_view := false
var _static_vis_ready := false

# Pre-allocated 24-slot ring buffer for detached blade-wind petals/spores/salt-flakes/embers.
var _det_x := PackedFloat32Array()
var _det_y := PackedFloat32Array()
var _det_vx := PackedFloat32Array()
var _det_vy := PackedFloat32Array()
var _det_rot := PackedFloat32Array()
var _det_spin := PackedFloat32Array()
var _det_life := PackedFloat32Array()
var _det_max_life := PackedFloat32Array()
var _det_size := PackedFloat32Array()
var _det_variant := PackedInt32Array()
var _det_cursor := 0
var _det_rng_state: int = 1337

# Pre-allocated scratch polygon arrays to guarantee zero per-frame allocations in _draw().
var _quad_pts := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
var _tri_pts := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])

var _tips_drawer: FoliageTipsDrawer
var _accum := 0.0
var _motion_settled_zero := false
var _links_resolved := false
var _last_sampled_physics_frame := -1

var _surface_vfx: Node2D = null
var _atmosphere_motes: Node2D = null
var _brazier_back: Node2D = null
var _path_lamps: Array[Node2D] = []
var _soft_landmarks: Array[Sprite2D] = []
var _lm_skew := PackedFloat32Array()
var _lm_vel := PackedFloat32Array()
var _lm_center_x := PackedFloat32Array()
var _lm_center_y := PackedFloat32Array()

# Read-only host & player state sampler cache.
var _cached_host_id := 0
var _host_has_loading := false
var _host_has_transition := false
var _host_has_overlay := false
var _host_has_player := false

var _cached_player_id := 0
var _p_has_hp := false
var _p_has_velocity := false
var _p_has_dash := false
var _p_has_attack := false
var _p_has_attack_vfx := false
var _p_has_attack_kind := false
var _p_has_attack_dir := false
var _p_has_active_skill := false
var _p_has_facing := false
var _p_has_on_floor := false
var _p_has_turn := false
var _p_has_ui_lock := false

var _has_prev := false
var _prev_pos := Vector2.ZERO
var _prev_vel := Vector2.ZERO
var _prev_on_floor := true
var _prev_attack_active := false
var _prev_attack_timer := 0.0
var _prev_turn_time := 0.0
var _peak_fall_vy := 0.0
var _passby_cd := 0.0


class FoliageTipsDrawer extends Node2D:
	var owner_flora: Node2D

	func _draw() -> void:
		if is_instance_valid(owner_flora):
			owner_flora._draw_tips(self)


func _init() -> void:
	name = "WorldReactiveFoliage"
	z_index = -2
	_ensure_detached_buffers()


func _ensure_detached_buffers() -> void:
	if _det_x.size() == DETACHED_RING_SIZE:
		return
	_det_x.resize(DETACHED_RING_SIZE)
	_det_y.resize(DETACHED_RING_SIZE)
	_det_vx.resize(DETACHED_RING_SIZE)
	_det_vy.resize(DETACHED_RING_SIZE)
	_det_rot.resize(DETACHED_RING_SIZE)
	_det_spin.resize(DETACHED_RING_SIZE)
	_det_life.resize(DETACHED_RING_SIZE)
	_det_max_life.resize(DETACHED_RING_SIZE)
	_det_size.resize(DETACHED_RING_SIZE)
	_det_variant.resize(DETACHED_RING_SIZE)
	_clear_detached()


func _clear_detached() -> void:
	for k in _det_life.size():
		_det_life[k] = 0.0
		_det_max_life[k] = 1.0
		_det_vx[k] = 0.0
		_det_vy[k] = 0.0
	_det_cursor = 0
	active_detached_count = 0


func _next_det_rand() -> float:
	_det_rng_state = int((_det_rng_state * 1103515245 + 12345) & 0x7fffffff)
	return float(_det_rng_state & 0x00ffffff) / 16777215.0


func _ensure_tips_drawer() -> void:
	if is_instance_valid(_tips_drawer):
		return
	_tips_drawer = FoliageTipsDrawer.new()
	_tips_drawer.name = "ReactiveFoliageTips"
	_tips_drawer.owner_flora = self
	_tips_drawer.z_as_relative = false
	_tips_drawer.z_index = 2
	_tips_drawer.set_process(false)
	add_child(_tips_drawer)


func configure(theme_id: String, chapter: Dictionary) -> void:
	name = "WorldReactiveFoliage"
	theme = theme_id if BIOME_STYLE.has(theme_id) else "moss_cavern"
	region_id = String(chapter.get("id", ""))
	z_index = -2
	_ensure_detached_buffers()
	_clear_detached()
	_ensure_tips_drawer()
	_links_resolved = false
	_surface_vfx = null
	_atmosphere_motes = null
	_brazier_back = null
	_path_lamps.clear()
	_soft_landmarks.clear()
	_lm_skew.resize(0)
	_lm_vel.resize(0)
	_lm_center_x.resize(0)
	_lm_center_y.resize(0)
	elapsed = 0.0
	_accum = 0.0
	active_spring_count = 0
	wind_impulse_count = 0
	slash_impulse_count = 0
	detached_launch_count = 0
	_det_rng_state = int(abs(hash("%s|%s|detached_v1" % [theme, region_id])) & 0x7fffffff) | 1
	_motion_settled_zero = false
	_static_vis_ready = false
	_last_sampled_physics_frame = -1
	_reset_sampler()

	var style: Dictionary = BIOME_STYLE[theme]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s|%s|reactive_flora_v1" % [theme, region_id])
	var avoid_points: Array[Vector2] = []
	for sp in chapter.get("save_points", []):
		if sp is Dictionary and sp.get("position") is Array and (sp.position as Array).size() >= 2:
			avoid_points.append(Vector2(float(sp.position[0]), float(sp.position[1])))
	for npc in chapter.get("npcs", []):
		if npc is Dictionary and npc.get("position") is Array and (npc.position as Array).size() >= 2:
			avoid_points.append(Vector2(float(npc.position[0]), float(npc.position[1])))

	var ground_x := PackedFloat32Array()
	var ground_y := PackedFloat32Array()
	var ground_kind := PackedInt32Array()
	var hang_x := PackedFloat32Array()
	var hang_y := PackedFloat32Array()
	var hang_prob := float(style.hanging_chance)

	# Collect full-chapter candidate points first, then deterministically stride-
	# sample to MAX_CLUSTERS while preserving hanging-strand quota across all rooms.
	for landform in chapter.get("terrain", []):
		if not (landform is Dictionary):
			continue
		var surface: Variant = landform.get("surface", [])
		if not (surface is Array) or surface.size() < 2:
			continue
		for i in range(surface.size() - 1):
			var a := Vector2(float(surface[i][0]), float(surface[i][1]))
			var b := Vector2(float(surface[i + 1][0]), float(surface[i + 1][1]))
			var span := b.x - a.x
			if span < 56.0:
				continue
			var step_px := rng.randf_range(84.0, 128.0)
			var cursor := rng.randf_range(22.0, minf(48.0, span * 0.5))
			while cursor < span - 22.0:
				var t := cursor / span
				var p := a.lerp(b, t)
				if _clear_of_points(p, avoid_points, 56.0):
					ground_x.append(p.x)
					ground_y.append(p.y)
					ground_kind.append(2 if rng.randf() < 0.28 else 0)
				cursor += step_px * rng.randf_range(0.85, 1.25)

	for platform in chapter.get("platforms", []):
		if not (platform is Dictionary):
			continue
		var role := String(platform.get("collision_role", "")).to_lower()
		if role in ["decorative", "no_collision", "ungrippable_wall"]:
			continue
		var mat := String(platform.get("material", "")).to_lower()
		if mat.contains("wall") or mat.contains("gate"):
			continue
		var rect: Variant = platform.get("rect", [])
		if not (rect is Array) or rect.size() < 4:
			continue
		var rx := float(rect[0])
		var ry := float(rect[1])
		var rw := float(rect[2])
		var rh := float(rect[3])
		if rw < 64.0 or rh > 220.0:
			continue
		var spacing := rng.randf_range(92.0, 140.0)
		var x_cur := rx + rng.randf_range(24.0, minf(52.0, rw * 0.4))
		while x_cur < rx + rw - 24.0:
			var hang := role != "one_way" and rh >= 24.0 and rng.randf() < hang_prob
			var py := ry + rh if hang else ry
			var p := Vector2(x_cur, py)
			if _clear_of_points(p, avoid_points, 52.0):
				if hang:
					hang_x.append(p.x)
					hang_y.append(p.y)
				else:
					ground_x.append(p.x)
					ground_y.append(p.y)
					ground_kind.append(2 if rng.randf() < 0.26 else 0)
			x_cur += spacing * rng.randf_range(0.85, 1.25)

	var ground_n := ground_x.size()
	var hang_n := hang_x.size()
	var total_cands := ground_n + hang_n
	var pts_x := PackedFloat32Array()
	var pts_y := PackedFloat32Array()
	var pts_kind := PackedInt32Array()
	if total_cands <= MAX_CLUSTERS:
		pts_x.append_array(ground_x)
		pts_y.append_array(ground_y)
		pts_kind.append_array(ground_kind)
		for hi in hang_n:
			pts_x.append(hang_x[hi])
			pts_y.append(hang_y[hi])
			pts_kind.append(1)
	else:
		var hang_quota := 0
		if hang_n > 0:
			var prop_hang := int(round(float(MAX_CLUSTERS) * float(hang_n) / float(total_cands)))
			var min_hang := mini(hang_n, maxi(18, int(round(float(MAX_CLUSTERS) * hang_prob * 0.50))))
			hang_quota = clampi(maxi(prop_hang, min_hang), 1, MAX_CLUSTERS - mini(ground_n, 64))
		var ground_quota := mini(ground_n, MAX_CLUSTERS - hang_quota)
		if ground_quota + hang_quota < MAX_CLUSTERS and hang_n > hang_quota:
			hang_quota = mini(hang_n, MAX_CLUSTERS - ground_quota)
		for s in ground_quota:
			var gi := s if ground_quota >= ground_n else int((s * ground_n + (ground_n >> 1)) / ground_quota)
			pts_x.append(ground_x[gi])
			pts_y.append(ground_y[gi])
			pts_kind.append(ground_kind[gi])
		for s in hang_quota:
			var hi := s if hang_quota >= hang_n else int((s * hang_n + (hang_n >> 1)) / hang_quota)
			pts_x.append(hang_x[hi])
			pts_y.append(hang_y[hi])
			pts_kind.append(1)

	cluster_count = pts_x.size()
	_px.resize(cluster_count)
	_py.resize(cluster_count)
	_angle.resize(cluster_count)
	_vel.resize(cluster_count)
	_length.resize(cluster_count)
	_stiff.resize(cluster_count)
	_damp.resize(cluster_count)
	_phase.resize(cluster_count)
	_cut.resize(cluster_count)
	_cut_cd.resize(cluster_count)
	_kind.resize(cluster_count)
	_visible_ids.resize(cluster_count)
	_visible_count = 0
	_has_visibility_pass = false

	var h_range: Vector2 = style.height
	var base_stiff := float(style.stiff)
	var base_damp := float(style.damp)
	for i in cluster_count:
		_px[i] = pts_x[i]
		_py[i] = pts_y[i]
		_angle[i] = 0.0
		_vel[i] = 0.0
		_length[i] = rng.randf_range(h_range.x, h_range.y) * (1.15 if pts_kind[i] == 1 else 1.0)
		_stiff[i] = base_stiff * rng.randf_range(0.84, 1.18)
		_damp[i] = base_damp * rng.randf_range(0.88, 1.14)
		_phase[i] = rng.randf_range(0.0, TAU)
		_cut[i] = 1.0
		_cut_cd[i] = 0.0
		_kind[i] = pts_kind[i]

	queue_redraw()
	if is_instance_valid(_tips_drawer):
		_tips_drawer.queue_redraw()


func _clear_of_points(point: Vector2, avoid: Array[Vector2], min_dist: float) -> bool:
	var min_sq := min_dist * min_dist
	for other in avoid:
		if point.distance_squared_to(other) < min_sq:
			return false
	return true


func max_abs_angle() -> float:
	var best := 0.0
	for i in cluster_count:
		best = maxf(best, absf(_angle[i]))
	return best


func cluster_position(index: int) -> Vector2:
	if index < 0 or index >= cluster_count:
		return Vector2.ZERO
	return Vector2(_px[index], _py[index])


func cluster_angle(index: int) -> float:
	if index < 0 or index >= cluster_count:
		return 0.0
	return _angle[index]


func cluster_cut_ratio(index: int) -> float:
	if index < 0 or index >= cluster_count:
		return 1.0
	return _cut[index]


func visible_cluster_count() -> int:
	if not _has_visibility_pass:
		_populate_visibility_now()
	return _visible_count


func detached_ring_capacity() -> int:
	return DETACHED_RING_SIZE


func active_detached_particle_count() -> int:
	return active_detached_count


func detached_particle_position(slot: int) -> Vector2:
	if slot < 0 or slot >= _det_x.size():
		return Vector2.ZERO
	return Vector2(_det_x[slot], _det_y[slot])


func detached_particle_life(slot: int) -> float:
	if slot < 0 or slot >= _det_life.size():
		return 0.0
	return _det_life[slot]


func count_clusters_in_x_range(min_x: float, max_x: float, kind_filter: int = -1) -> int:
	var n := 0
	for i in cluster_count:
		if _px[i] >= min_x and _px[i] <= max_x and (kind_filter < 0 or _kind[i] == kind_filter):
			n += 1
	return n


func bind_peers(surface_vfx: Node2D, atmosphere_motes: Node2D, flat_map_art: Node2D = null) -> void:
	_surface_vfx = surface_vfx
	_atmosphere_motes = atmosphere_motes
	_links_resolved = true
	_collect_art_peers(flat_map_art)


func _resolve_peers(host: Node) -> void:
	if _links_resolved:
		return
	_links_resolved = true
	var parent := get_parent()
	if is_instance_valid(parent):
		if not is_instance_valid(_surface_vfx):
			_surface_vfx = parent.get_node_or_null("WorldSurfaceVfx") as Node2D
		var flat := parent.get_node_or_null("FlatMapArt") as Node2D
		if flat == null and is_instance_valid(host) and &"flat_map_art" in host:
			var f: Variant = host.get("flat_map_art")
			if f is Node2D and is_instance_valid(f):
				flat = f as Node2D
		_collect_art_peers(flat)


func _collect_art_peers(flat: Node2D) -> void:
	_path_lamps.clear()
	_soft_landmarks.clear()
	_brazier_back = null
	if not is_instance_valid(flat):
		return
	if not is_instance_valid(_atmosphere_motes):
		_atmosphere_motes = flat.get_node_or_null("WorldAtmosphereMotes") as Node2D
	_brazier_back = flat.get_node_or_null("SwitchbackBrazierBack") as Node2D
	var lamps := flat.get_node_or_null("OpeningRouteLamps")
	if is_instance_valid(lamps):
		for child in lamps.get_children():
			if child is Node2D and child.has_method("apply_wind_impulse"):
				_path_lamps.append(child as Node2D)
	for child in flat.get_children():
		if not (child is Sprite2D) or not String(child.name).begins_with("Landmark_"):
			continue
		var motif := String(child.get_meta("landmark_motif", ""))
		if SOFT_LANDMARK_MOTIFS.has(motif):
			_soft_landmarks.append(child as Sprite2D)
	var lm_n := _soft_landmarks.size()
	_lm_skew.resize(lm_n)
	_lm_vel.resize(lm_n)
	_lm_center_x.resize(lm_n)
	_lm_center_y.resize(lm_n)
	for i in lm_n:
		var sp := _soft_landmarks[i]
		_lm_skew[i] = 0.0
		_lm_vel[i] = 0.0
		var sz := sp.region_rect.size * sp.scale
		_lm_center_x[i] = sp.position.x + sz.x * 0.5
		_lm_center_y[i] = sp.position.y + sz.y * 0.5


func _launch_detached(px: float, py: float, wind_vel: Vector2, is_slash: bool, kind_val: int) -> void:
	var slot := _det_cursor
	_det_cursor = (_det_cursor + 1) % DETACHED_RING_SIZE
	var r0 := _next_det_rand()
	var r1 := _next_det_rand()
	var r2 := _next_det_rand()
	var was_alive := _det_life[slot] > 0.0
	var dir_x := signf(wind_vel.x) if absf(wind_vel.x) > 12.0 else (1.0 if r0 >= 0.5 else -1.0)
	var spread_x := (r0 - 0.5) * (95.0 if is_slash else 60.0)
	var lift_y := -42.0 - r1 * (82.0 if is_slash else 46.0)
	if kind_val == 1:
		lift_y *= 0.35
	var push_scale := 0.24 if is_slash else 0.16
	_det_x[slot] = px + (r0 - 0.5) * 8.0
	_det_y[slot] = py + (r1 - 0.5) * 6.0
	_det_vx[slot] = clampf(wind_vel.x * push_scale + dir_x * (36.0 + r2 * 48.0) + spread_x, -260.0, 260.0)
	_det_vy[slot] = clampf(wind_vel.y * 0.14 + lift_y, -180.0, 120.0)
	_det_rot[slot] = r0 * TAU
	_det_spin[slot] = (r1 - 0.5) * 11.0
	var max_l := (0.52 if is_slash else 0.42) + r2 * 0.44
	_det_life[slot] = max_l
	_det_max_life[slot] = max_l
	_det_size[slot] = 2.4 + r1 * 1.9
	_det_variant[slot] = int(r2 * 3.0) % 3
	if not was_alive:
		active_detached_count = mini(DETACHED_RING_SIZE, active_detached_count + 1)
	detached_launch_count += 1


func apply_wind_impulse(origin: Vector2, wind_velocity: Vector2, radius: float, is_slash: bool) -> int:
	if not DECORATIVE_MOTION.enabled or not origin.is_finite():
		return 0
	var r := maxf(radius, 48.0)
	var r_sq := r * r
	var cut_r_sq := (r * 0.85) * (r * 0.85)
	var raw_speed := wind_velocity.length()
	var speed := clampf(raw_speed, 140.0, 960.0)
	var speed_norm := speed / 520.0
	var base_dir := signf(wind_velocity.x) if absf(wind_velocity.x) > 12.0 else 0.0
	var affected := 0
	var debris_budget := 3 if is_slash else 0
	var detached_budget := 6 if is_slash else (3 if raw_speed >= 520.0 else 0)

	for i in cluster_count:
		var fx := _px[i]
		var fy := _py[i]
		var cy := fy + (_length[i] * 0.45 if _kind[i] == 1 else -_length[i] * 0.45)
		var dx := fx - origin.x
		var dy := cy - origin.y
		var dist_sq := dx * dx + dy * dy
		if dist_sq > r_sq:
			continue
		var falloff := 1.0 - sqrt(dist_sq) / r
		var push_dir := base_dir if base_dir != 0.0 else (1.0 if dx >= 0.0 else -1.0)
		var impulse := (11.5 if is_slash else 3.8) * speed_norm * falloff
		if _kind[i] == 1:
			# Hanging streamers swing opposite sign relative to downward axis.
			_vel[i] = clampf(_vel[i] - push_dir * impulse, -18.0, 18.0)
		else:
			_vel[i] = clampf(_vel[i] + push_dir * impulse, -18.0, 18.0)
		affected += 1
		if detached_budget > 0 and falloff >= 0.16:
			var burst := 2 if (is_slash and detached_budget >= 2) else 1
			for _bi in burst:
				_launch_detached(fx, cy, wind_velocity, is_slash, _kind[i])
			detached_budget -= burst
		if is_slash and debris_budget > 0 and _cut_cd[i] <= 0.0 and dist_sq <= cut_r_sq:
			_cut[i] = maxf(0.55, _cut[i] - 0.35)
			_cut_cd[i] = 0.45
			debris_budget -= 1
			if is_instance_valid(_surface_vfx) and _surface_vfx.has_method("emit_foliage_debris"):
				_surface_vfx.emit_foliage_debris(Vector2(fx, cy), wind_velocity, theme, _kind[i])

	# Soft landmarks: damped skew only (never touch position, scale, or modulate.a).
	var lm_reach := r + 150.0
	var lm_reach_sq := lm_reach * lm_reach
	for i in _soft_landmarks.size():
		if not is_instance_valid(_soft_landmarks[i]):
			continue
		var dx := _lm_center_x[i] - origin.x
		var dy := _lm_center_y[i] - origin.y
		var dsq := dx * dx + dy * dy
		if dsq > lm_reach_sq:
			continue
		var falloff := 1.0 - sqrt(dsq) / lm_reach
		var dir := base_dir if base_dir != 0.0 else (1.0 if dx >= 0.0 else -1.0)
		var delta_v := dir * (0.28 if is_slash else 0.10) * speed_norm * falloff
		_lm_vel[i] = clampf(_lm_vel[i] + delta_v, -0.45, 0.45)

	# OpeningRouteLamps (PathLamp) flame lean without altering child counts.
	var lamp_reach_sq := (r + 56.0) * (r + 56.0)
	for lamp in _path_lamps:
		if not is_instance_valid(lamp):
			continue
		var dsq := lamp.global_position.distance_squared_to(origin)
		if dsq <= lamp_reach_sq:
			var falloff := 1.0 - sqrt(dsq) / (r + 56.0)
			var dir := base_dir if base_dir != 0.0 else signf(lamp.global_position.x - origin.x)
			lamp.apply_wind_impulse(dir if dir != 0.0 else 1.0, (1.25 if is_slash else 0.55) * falloff)

	# SwitchbackBrazierBack flame lean without altering child counts.
	if is_instance_valid(_brazier_back) and _brazier_back.has_method("apply_wind_impulse"):
		var dir := base_dir if base_dir != 0.0 else 1.0
		_brazier_back.apply_wind_impulse(origin, dir, r, 1.35 if is_slash else 0.60)

	# Forward vortex swirl into atmospheric motes.
	if is_instance_valid(_atmosphere_motes) and _atmosphere_motes.has_method("apply_wind_impulse"):
		_atmosphere_motes.apply_wind_impulse(origin, wind_velocity, r, is_slash)

	wind_impulse_count += 1
	if is_slash:
		slash_impulse_count += 1
	return affected


func _physics_process(delta: float) -> void:
	if not is_processing() or not is_finite(delta) or delta <= 0.0:
		return
	if not is_inside_tree() or not is_visible_in_tree() or not DECORATIVE_MOTION.enabled:
		return
	var host := LEVEL_HOST.of(self)
	if is_instance_valid(host) and LEVEL_HOST.container(host) != null and not LEVEL_HOST.owns(host, self):
		return
	_resolve_peers(host)
	if _host_paused(host):
		return
	_sample_player_wind(host, minf(delta, 0.1))
	_last_sampled_physics_frame = Engine.get_physics_frames()


func _process(delta: float) -> void:
	if not is_finite(delta) or delta <= 0.0:
		return
	if not is_inside_tree() or not is_visible_in_tree():
		return
	var host := LEVEL_HOST.of(self)
	if is_instance_valid(host) and LEVEL_HOST.container(host) != null and not LEVEL_HOST.owns(host, self):
		return
	_resolve_peers(host)
	if not DECORATIVE_MOTION.enabled:
		_has_prev = false
		if not _motion_settled_zero:
			_settle_zero_pose()
		else:
			_refresh_static_visibility(false)
		return
	if _host_paused(host):
		return
	_motion_settled_zero = false
	_static_vis_ready = false
	var step_raw := minf(delta, 0.1)
	var phys_frame := Engine.get_physics_frames()
	if not is_processing() or _last_sampled_physics_frame != phys_frame:
		_sample_player_wind(host, step_raw)
		_last_sampled_physics_frame = phys_frame
	_accum += step_raw
	if _accum + 0.00001 < FRAME_SECONDS:
		return
	var dt := minf(_accum, 0.1)
	_accum = 0.0
	elapsed += dt
	_step_springs(dt)
	queue_redraw()
	if is_instance_valid(_tips_drawer):
		_tips_drawer.queue_redraw()


func _update_cur_view_rect() -> bool:
	var vp := get_viewport()
	if vp != null:
		var xform := vp.get_canvas_transform()
		var vrect := get_viewport_rect()
		if vrect.size.x > 0.0 and vrect.size.y > 0.0 and absf(xform.determinant()) > 0.0001:
			var inv := xform.affine_inverse()
			var tl := inv * vrect.position
			var tr := inv * Vector2(vrect.end.x, vrect.position.y)
			var bl := inv * Vector2(vrect.position.x, vrect.end.y)
			var br := inv * vrect.end
			_cur_view_rect = Rect2(tl, Vector2.ZERO).expand(tr).expand(bl).expand(br).grow(VIEWPORT_MARGIN)
			return true
	return false


func _populate_visibility_now() -> bool:
	var has_view := _update_cur_view_rect()
	var vis_n := 0
	for i in cluster_count:
		if not has_view or _cur_view_rect.has_point(Vector2(_px[i], _py[i])):
			_visible_ids[vis_n] = i
			vis_n += 1
	_visible_count = vis_n
	_has_visibility_pass = true
	return has_view


func _refresh_static_visibility(force_redraw: bool) -> void:
	var has_view := _update_cur_view_rect()
	if not force_redraw and _static_vis_ready and has_view == _static_has_view:
		if not has_view or (_cur_view_rect.position.distance_squared_to(_static_view_rect.position) <= 4.0 and _cur_view_rect.size.distance_squared_to(_static_view_rect.size) <= 4.0):
			return
	var vis_n := 0
	for i in cluster_count:
		if not has_view or _cur_view_rect.has_point(Vector2(_px[i], _py[i])):
			_visible_ids[vis_n] = i
			vis_n += 1
	_visible_count = vis_n
	_has_visibility_pass = true
	_static_has_view = has_view
	_static_view_rect = _cur_view_rect
	_static_vis_ready = true
	active_spring_count = 0
	queue_redraw()
	if is_instance_valid(_tips_drawer):
		_tips_drawer.queue_redraw()


func _settle_zero_pose() -> void:
	_motion_settled_zero = true
	for i in cluster_count:
		_angle[i] = 0.0
		_vel[i] = 0.0
	for i in _soft_landmarks.size():
		_lm_skew[i] = 0.0
		_lm_vel[i] = 0.0
		if is_instance_valid(_soft_landmarks[i]):
			_soft_landmarks[i].skew = 0.0
	_clear_detached()
	_refresh_static_visibility(true)


func _step_springs(dt: float) -> void:
	var style: Dictionary = BIOME_STYLE[theme]
	var breeze_amp := float(style.breeze_amp)
	var breeze_freq := float(style.breeze_freq)
	var mode := int(style.mode)
	var has_view := _update_cur_view_rect()

	var vis_n := 0
	var sim_n := 0
	var wind_bias := -0.14 if theme == "obsidian_pilgrim" else 0.0
	for i in cluster_count:
		if _cut_cd[i] > 0.0:
			_cut_cd[i] = maxf(0.0, _cut_cd[i] - dt)
		var in_view := not has_view or _cur_view_rect.has_point(Vector2(_px[i], _py[i]))
		if not in_view:
			var off_ang := _angle[i]
			var off_v := _vel[i]
			if off_ang == 0.0 and off_v == 0.0:
				continue
			if absf(off_ang) < 0.003 and absf(off_v) < 0.018:
				_angle[i] = 0.0
				_vel[i] = 0.0
				continue
			sim_n += 1
			var sleep_damp := maxf(_damp[i] * 2.4, 13.5)
			var off_acc := -_stiff[i] * off_ang - sleep_damp * off_v
			off_v += off_acc * dt
			off_ang = clampf(off_ang + off_v * dt, -1.12, 1.12)
			if absf(off_ang) < 0.003 and absf(off_v) < 0.018:
				off_ang = 0.0
				off_v = 0.0
			_angle[i] = off_ang
			_vel[i] = off_v
			continue
		_visible_ids[vis_n] = i
		vis_n += 1
		sim_n += 1
		var breeze := wind_bias + sin(elapsed * breeze_freq + _phase[i]) * breeze_amp
		var ang := _angle[i]
		var v := _vel[i]
		var acc := -_stiff[i] * (ang - breeze) - _damp[i] * v
		v += acc * dt
		ang = clampf(ang + v * dt, -1.12, 1.12)
		_angle[i] = ang
		_vel[i] = v
	_visible_count = vis_n
	active_spring_count = sim_n
	_has_visibility_pass = true

	# Step pre-allocated detached micro-petal / spore / salt-flake / ember ring buffer.
	if active_detached_count > 0:
		var det_grav := 42.0
		var det_drag := 2.4
		var det_flutter := 26.0
		var det_wind_x := 0.0
		match mode:
			1: # rain_foundry condensate droplets
				det_grav = 185.0
				det_drag = 0.9
				det_flutter = 6.0
			2: # salt_archive salt-flakes & wax shavings
				det_grav = 28.0
				det_drag = 2.8
				det_flutter = 34.0
			3: # string_greenhouse buoyant glowing spores
				det_grav = -14.0
				det_drag = 2.2
				det_flutter = 30.0
			4: # obsidian_pilgrim rising embers & ash
				det_grav = -46.0
				det_drag = 1.6
				det_flutter = 24.0
				det_wind_x = -28.0
			5: # silent_crown silver-thread motes
				det_grav = 12.0
				det_drag = 2.5
				det_flutter = 22.0
		var drag_k := maxf(0.0, 1.0 - det_drag * dt)
		var alive := 0
		for k in DETACHED_RING_SIZE:
			var life := _det_life[k]
			if life <= 0.0:
				continue
			life -= dt
			if life <= 0.0:
				_det_life[k] = 0.0
				continue
			_det_life[k] = life
			var vx := _det_vx[k] * drag_k + (det_wind_x + sin(elapsed * 5.2 + float(k) * 1.7) * det_flutter) * dt
			var vy := _det_vy[k] * drag_k + det_grav * dt
			_det_vx[k] = vx
			_det_vy[k] = vy
			_det_x[k] = _det_x[k] + vx * dt
			_det_y[k] = _det_y[k] + vy * dt
			_det_rot[k] = _det_rot[k] + _det_spin[k] * dt
			alive += 1
		active_detached_count = alive

	# Soft landmark damped skew recovery (strictly <= 0.035 rad; position/scale/modulate.a untouched).
	for i in _soft_landmarks.size():
		var sp := _soft_landmarks[i]
		if not is_instance_valid(sp):
			continue
		var sk := _lm_skew[i]
		var sv := _lm_vel[i]
		if absf(sk) < 0.0002 and absf(sv) < 0.0002:
			if sp.skew != 0.0:
				sp.skew = 0.0
			continue
		var acc := -24.0 * sk - 6.2 * sv
		sv += acc * dt
		sk = clampf(sk + sv * dt, -MAX_LANDMARK_SKEW, MAX_LANDMARK_SKEW)
		_lm_skew[i] = sk
		_lm_vel[i] = sv
		sp.skew = sk


func _reset_sampler() -> void:
	_has_prev = false
	_prev_pos = Vector2.ZERO
	_prev_vel = Vector2.ZERO
	_prev_on_floor = true
	_prev_attack_active = false
	_prev_attack_timer = 0.0
	_prev_turn_time = 0.0
	_peak_fall_vy = 0.0
	_passby_cd = 0.0


func _sample_player_wind(host: Node, delta: float) -> void:
	if not is_instance_valid(host) or not _host_has_player:
		return
	var h: Variant = host
	var player: Variant = h.player
	if not (player is Node2D) or not is_instance_valid(player) or not player.is_visible_in_tree():
		_has_prev = false
		return
	_cache_player_caps(player)
	if _p_has_hp and float(player.hp) <= 0.0:
		_has_prev = false
		return
	var p_node := player as Node2D
	var cur_pos := p_node.global_position
	if not cur_pos.is_finite():
		return
	var cur_vel: Vector2 = player.velocity if _p_has_velocity else Vector2.ZERO
	var on_floor: bool = bool(player.is_on_floor()) if _p_has_on_floor else false
	var dash_t: float = float(player.dash_timer) if _p_has_dash else 0.0
	var attack_t: float = float(player.attack_timer) if _p_has_attack else 0.0
	var facing_dir: float = float(player.facing) if _p_has_facing else (1.0 if cur_vel.x >= 0.0 else -1.0)
	var turn_t: float = float(player.ground_turn_time) if _p_has_turn else 0.0
	var attack_active := attack_t > 0.0 and (bool(player.attack_vfx_started) if _p_has_attack_vfx else true)

	_passby_cd = maxf(0.0, _passby_cd - delta)

	if not _has_prev or _prev_pos.distance_squared_to(cur_pos) > 250.0 * 250.0:
		_has_prev = true
		_prev_pos = cur_pos
		_prev_vel = cur_vel
		_prev_on_floor = on_floor
		_prev_attack_active = attack_active
		_prev_attack_timer = attack_t
		_prev_turn_time = turn_t
		_peak_fall_vy = 0.0
		return

	if not on_floor:
		_peak_fall_vy = maxf(_peak_fall_vy, maxf(cur_vel.y, _prev_vel.y))

	# 1) Slash active first-frame blade-wind pulse.
	var slash_first := (attack_active and not _prev_attack_active) if _p_has_attack_vfx else (attack_t > 0.0 and _prev_attack_timer <= 0.0)
	if slash_first:
		var dir := Vector2(facing_dir, 0.0)
		if _p_has_attack_dir:
			var raw_dir: Vector2 = player.current_attack_direction
			if raw_dir.length_squared() > 0.01:
				dir = raw_dir.normalized()
		var atk_name: StringName = player.current_attack if _p_has_attack_kind else &"attack_1"
		var has_skill := _p_has_active_skill and player.active_skill is Dictionary and not (player.active_skill as Dictionary).is_empty()
		var heavy := atk_name == &"attack_2" or has_skill
		var reach := 138.0 if heavy else 112.0
		var origin := cur_pos + Vector2(0.0, -38.0) + dir * (56.0 if heavy else 44.0)
		apply_wind_impulse(origin, dir * (900.0 if heavy else 680.0), reach, true)

	# 2) Dash slipstream wind pulse.
	if dash_t > 0.0 and _passby_cd <= 0.0:
		apply_wind_impulse(cur_pos + Vector2(0.0, -32.0), Vector2(facing_dir * 760.0, -35.0), 118.0, false)
		_passby_cd = 0.055
	# 3) Landing downwash gust.
	elif not _prev_on_floor and on_floor and _peak_fall_vy > 180.0:
		var gust := clampf(_peak_fall_vy, 220.0, 820.0)
		apply_wind_impulse(cur_pos + Vector2(0.0, -8.0), Vector2(0.0, gust), 96.0 if _peak_fall_vy >= 620.0 else 72.0, false)
		_peak_fall_vy = 0.0
	# 4) Turn skid gust.
	elif on_floor and _p_has_turn and turn_t > 0.0 and _prev_turn_time <= 0.0:
		apply_wind_impulse(cur_pos + Vector2(0.0, -20.0), Vector2(signf(_prev_vel.x) * 320.0, -25.0), 76.0, false)
	# 5) Fast pass-by breeze.
	elif absf(cur_vel.x) >= 120.0 and _passby_cd <= 0.0:
		apply_wind_impulse(cur_pos + Vector2(0.0, -24.0), Vector2(cur_vel.x, cur_vel.y * 0.25), 68.0, false)
		_passby_cd = 0.075

	if on_floor:
		_peak_fall_vy = 0.0
	_prev_pos = cur_pos
	_prev_vel = cur_vel
	_prev_on_floor = on_floor
	_prev_attack_active = attack_active
	_prev_attack_timer = attack_t
	_prev_turn_time = turn_t


func _cache_player_caps(player: Node) -> void:
	var pid := player.get_instance_id()
	if _cached_player_id == pid:
		return
	_cached_player_id = pid
	_p_has_hp = &"hp" in player
	_p_has_velocity = &"velocity" in player
	_p_has_dash = &"dash_timer" in player
	_p_has_attack = &"attack_timer" in player
	_p_has_attack_vfx = &"attack_vfx_started" in player
	_p_has_attack_kind = &"current_attack" in player
	_p_has_attack_dir = &"current_attack_direction" in player
	_p_has_active_skill = &"active_skill" in player
	_p_has_facing = &"facing" in player
	_p_has_on_floor = player.has_method("is_on_floor")
	_p_has_turn = &"ground_turn_time" in player
	_p_has_ui_lock = &"ui_input_locked" in player


func _host_paused(host: Node) -> bool:
	if not is_instance_valid(host) or host.is_queued_for_deletion():
		return false
	var hid := host.get_instance_id()
	if _cached_host_id != hid:
		_cached_host_id = hid
		_host_has_loading = &"world_loading" in host
		_host_has_transition = &"chapter_transitioning" in host
		_host_has_overlay = &"active_overlay" in host
		_host_has_player = &"player" in host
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
			if _p_has_hp and float(p.hp) <= 0.0:
				return true
			if _p_has_ui_lock and bool(p.ui_input_locked):
				return true
	return false


func _draw_diamond(target: CanvasItem, center: Vector2, rx: float, ry: float, col: Color) -> void:
	_quad_pts[0] = Vector2(center.x, center.y - ry)
	_quad_pts[1] = Vector2(center.x + rx, center.y)
	_quad_pts[2] = Vector2(center.x, center.y + ry)
	_quad_pts[3] = Vector2(center.x - rx, center.y)
	target.draw_colored_polygon(_quad_pts, col)


func _draw() -> void:
	if cluster_count <= 0:
		return
	if not _has_visibility_pass:
		_populate_visibility_now()
	var style: Dictionary = BIOME_STYLE[theme]
	var base_col: Color = style.base
	var mid_col: Color = style.mid
	var tip_col: Color = style.tip
	var accent_col: Color = style.accent
	var mode := int(style.mode)
	var draw_count := _visible_count
	for vi in draw_count:
		var i := _visible_ids[vi]
		var root_pos := Vector2(_px[i], _py[i])
		var h := _length[i] * _cut[i]
		var ang := _angle[i]
		var kind := _kind[i]
		if kind == 1:
			var mid_p := root_pos + Vector2(sin(ang * 0.65) * h * 0.5, cos(ang * 0.65) * h * 0.5)
			var tip_p := root_pos + Vector2(sin(ang) * h, cos(ang) * h)
			draw_line(root_pos, mid_p, base_col, 2.0, false)
			draw_line(mid_p, tip_p, mid_col, 1.5, false)
			if mode == 0:
				# Moss cavern hanging vine with bronze bell-bud & glistening dew node.
				_draw_diamond(self, mid_p, 2.2, 1.5, mid_col)
				_quad_pts[0] = tip_p + Vector2(-1.6, -0.5)
				_quad_pts[1] = tip_p + Vector2(1.6, -0.5)
				_quad_pts[2] = tip_p + Vector2(2.8, 4.0)
				_quad_pts[3] = tip_p + Vector2(-2.8, 4.0)
				draw_colored_polygon(_quad_pts, accent_col)
				draw_rect(Rect2(tip_p.x - 0.9, tip_p.y + 4.2, 1.8, 2.0), Color(0.88, 0.98, 0.90, 0.92))
			elif mode == 1:
				# Rain foundry forged chain-links & falling condensate bead.
				for li in 3:
					var u := (float(li) + 0.5) / 3.0
					var lp := root_pos.lerp(tip_p, u)
					draw_rect(Rect2(lp.x - 1.9, lp.y - 2.3, 3.8, 4.6), base_col, false, 1.1)
					if li == 1:
						draw_rect(Rect2(lp.x - 1.2, lp.y - 1.2, 2.4, 2.4), accent_col)
				var drip_stretch := 1.0 + (0.28 * maxf(0.0, sin(elapsed * 2.4 + _phase[i])) if DECORATIVE_MOTION.enabled else 0.0)
				_quad_pts[0] = tip_p + Vector2(0.0, -0.8)
				_quad_pts[1] = tip_p + Vector2(2.1, 2.2 * drip_stretch)
				_quad_pts[2] = tip_p + Vector2(0.0, 5.2 * drip_stretch)
				_quad_pts[3] = tip_p + Vector2(-2.1, 2.2 * drip_stretch)
				draw_colored_polygon(_quad_pts, tip_col)
				draw_rect(Rect2(tip_p.x - 0.6, tip_p.y + 1.2, 1.2, 1.4), Color(0.94, 1.0, 1.0, 0.92))
			elif mode == 2:
				# Salt archive wax-sealed bookmark ribbon with forked swallowtail tips.
				var seal_p := root_pos.lerp(mid_p, 0.72)
				_draw_diamond(self, seal_p, 2.8, 2.8, accent_col)
				draw_rect(Rect2(seal_p.x - 0.8, seal_p.y - 0.8, 1.6, 1.6), Color(0.98, 0.86, 0.82, 0.85))
				draw_line(tip_p, tip_p + Vector2(sin(ang + 0.35) * 4.5 - 1.4, 5.2), tip_col, 1.6, false)
				draw_line(tip_p, tip_p + Vector2(sin(ang - 0.25) * 4.5 + 1.4, 4.6), accent_col, 1.6, false)
			elif mode == 3:
				# String greenhouse hanging bioluminescent pollen capsule.
				_draw_diamond(self, tip_p + Vector2(0.0, 2.2), 4.2, 4.8, Color(accent_col.r, accent_col.g, accent_col.b, 0.26))
				_draw_diamond(self, tip_p + Vector2(0.0, 2.2), 2.1, 2.8, accent_col)
				draw_rect(Rect2(tip_p.x - 0.8, tip_p.y + 1.2, 1.6, 1.8), Color(1.0, 1.0, 0.92, 0.96))
			elif mode == 4:
				# Obsidian pilgrim scorched prayer banner strip with ember-charred edge.
				_tri_pts[0] = mid_p
				_tri_pts[1] = tip_p + Vector2(3.6, 3.2)
				_tri_pts[2] = tip_p + Vector2(-2.6, 5.0)
				draw_colored_polygon(_tri_pts, mid_col)
				draw_line(_tri_pts[1], _tri_pts[2], accent_col, 1.6, false)
			else:
				# Silent crown draped silk ribbon with silver-thread tuning filament & finial.
				draw_line(root_pos + Vector2(1.4, 0.0), tip_p + Vector2(sin(ang) * 3.5 + 1.6, 3.8), accent_col, 1.2, false)
				_draw_diamond(self, tip_p + Vector2(sin(ang) * 3.5 + 1.6, 4.4), 2.0, 2.8, accent_col)
		else:
			# Ground-rooted multi-strand biome tuft (zero antialiased lines).
			for blade in [-1, 0, 1]:
				var b_ang := ang + float(blade) * 0.24
				var bh := h * (1.0 if blade == 0 else 0.76)
				var bx := root_pos + Vector2(float(blade) * 3.8, 0.0)
				var mid_p := bx + Vector2(sin(b_ang * 0.65) * bh * 0.52, -cos(b_ang * 0.65) * bh * 0.52)
				var tip_p := bx + Vector2(sin(b_ang) * bh, -cos(b_ang) * bh)
				draw_line(bx, mid_p, base_col, 2.2 if blade == 0 else 1.6, false)
				draw_line(mid_p, tip_p, mid_col if blade != 0 else tip_col, 1.4, false)
				if blade == -1 and mode == 0:
					# Dew node perched on moss-cavern blade.
					draw_rect(Rect2(mid_p.x - 1.0, mid_p.y - 1.0, 2.0, 2.0), Color(0.86, 0.98, 0.88, 0.86))
				elif blade == 1 and mode == 1:
					# Forged copper collar + condensate node on rain-foundry reed.
					draw_rect(Rect2(mid_p.x - 1.3, mid_p.y - 1.0, 2.6, 2.0), accent_col)
			if kind == 2:
				var tip_accent := root_pos + Vector2(sin(ang) * h, -cos(ang) * h)
				if mode == 0:
					# Bronze-tipped nodding bell-grass cup + glistening dew bead.
					_quad_pts[0] = tip_accent + Vector2(-1.6, -2.2)
					_quad_pts[1] = tip_accent + Vector2(1.6, -2.2)
					_quad_pts[2] = tip_accent + Vector2(3.0, 1.8)
					_quad_pts[3] = tip_accent + Vector2(-3.0, 1.8)
					draw_colored_polygon(_quad_pts, accent_col)
					draw_rect(Rect2(tip_accent.x - 0.9, tip_accent.y + 2.0, 1.8, 1.8), Color(0.88, 0.98, 0.90, 0.94))
				elif mode == 1:
					# Forged foundry loop + suspended cyan condensate bead.
					draw_rect(Rect2(tip_accent.x - 2.0, tip_accent.y - 2.0, 4.0, 3.6), accent_col, false, 1.2)
					_draw_diamond(self, tip_accent + Vector2(0.0, 2.6), 1.8, 2.5, tip_col)
				elif mode == 2:
					# Wax-sealed parchment bookmark tag pinned to reed tip.
					var tail := tip_accent + Vector2(sin(ang) * 5.0 + 4.5, 4.0)
					draw_line(tip_accent, tail, tip_col, 2.0, false)
					_draw_diamond(self, tip_accent, 2.6, 2.6, accent_col)
				elif mode == 3:
					# Glowing bioluminescent pollen capsule (translucent outer halo + luminous core).
					_draw_diamond(self, tip_accent, 4.6, 4.6, Color(accent_col.r, accent_col.g, accent_col.b, 0.28))
					_draw_diamond(self, tip_accent, 2.3, 2.7, accent_col)
					draw_rect(Rect2(tip_accent.x - 0.8, tip_accent.y - 0.8, 1.6, 1.6), Color(1.0, 1.0, 0.94, 0.96))
				elif mode == 4:
					# Ember-charred prayer pennant streaming with wind + ember border.
					var flag_tip := tip_accent + Vector2(sin(ang) * 8.0 - 7.0, 2.6)
					var flag_low := tip_accent + Vector2(sin(ang) * 3.0 - 2.2, 5.4)
					_tri_pts[0] = tip_accent
					_tri_pts[1] = flag_tip
					_tri_pts[2] = flag_low
					draw_colored_polygon(_tri_pts, mid_col)
					draw_line(flag_tip, flag_low, accent_col, 1.8, false)
				else:
					# Silent crown silver-thread tuning-fork tines + harmonic pearl.
					var left_tine := tip_accent + Vector2(-3.2 + sin(ang) * 2.0, -5.2)
					var right_tine := tip_accent + Vector2(3.2 + sin(ang) * 2.0, -5.2)
					draw_line(tip_accent, left_tine, accent_col, 1.3, false)
					draw_line(tip_accent, right_tine, accent_col, 1.3, false)
					_draw_diamond(self, tip_accent + Vector2(sin(ang) * 1.4, -3.2), 1.6, 1.6, Color(0.96, 0.97, 1.0, 0.95))


func _draw_tips(target: CanvasItem) -> void:
	if cluster_count <= 0 and active_detached_count <= 0:
		return
	if not _has_visibility_pass:
		_populate_visibility_now()
	var style: Dictionary = BIOME_STYLE[theme]
	var tip_col: Color = style.tip
	var accent_col: Color = style.accent
	var mode := int(style.mode)
	var subtle := Color(tip_col.r, tip_col.g, tip_col.b, 0.42)
	var draw_count := _visible_count
	for vi in draw_count:
		var i := _visible_ids[vi]
		if (i % 3) != 0 or _kind[i] == 1:
			continue
		var root_pos := Vector2(_px[i], _py[i])
		var h := _length[i] * _cut[i] * 0.72
		var ang := _angle[i] * 1.08
		var mid_p := root_pos + Vector2(sin(ang * 0.6) * h * 0.5, -cos(ang * 0.6) * h * 0.5)
		var tip_p := root_pos + Vector2(sin(ang) * h, -cos(ang) * h)
		target.draw_line(mid_p, tip_p, subtle, 1.1, false)

	# Render pre-allocated detached blade-wind micro-petals / spores / salt-flakes / embers.
	if active_detached_count <= 0:
		return
	var cull := _cur_view_rect.has_area()
	for k in DETACHED_RING_SIZE:
		var life := _det_life[k]
		if life <= 0.0:
			continue
		var pos := Vector2(_det_x[k], _det_y[k])
		if cull and not _cur_view_rect.has_point(pos):
			continue
		var max_l := maxf(0.05, _det_max_life[k])
		var fade := clampf(life / max_l, 0.0, 1.0)
		var alpha := minf(1.0, fade * 1.35) * 0.92
		var sz := _det_size[k]
		var rot := _det_rot[k]
		var cs := cos(rot)
		var sn := sin(rot)
		var variant := _det_variant[k]
		var rx := sz * (1.25 if mode in [2, 4, 5] else 1.0)
		var ry := sz * (0.55 if mode in [0, 2, 5] else 0.85)
		var col := accent_col if variant == 0 else tip_col
		if mode == 3 or mode == 4:
			# Soft luminescent halo around greenhouse pollen spores & pilgrim embers.
			var hx := rx * 1.85
			var hy := ry * 1.85
			_quad_pts[0] = pos + Vector2(-sn * hy, cs * hy)
			_quad_pts[1] = pos + Vector2(cs * hx, sn * hx)
			_quad_pts[2] = pos + Vector2(sn * hy, -cs * hy)
			_quad_pts[3] = pos + Vector2(-cs * hx, -sn * hx)
			target.draw_colored_polygon(_quad_pts, Color(col.r, col.g, col.b, alpha * 0.28))
		_quad_pts[0] = pos + Vector2(-sn * ry, cs * ry)
		_quad_pts[1] = pos + Vector2(cs * rx, sn * rx)
		_quad_pts[2] = pos + Vector2(sn * ry, -cs * ry)
		_quad_pts[3] = pos + Vector2(-cs * rx, -sn * rx)
		target.draw_colored_polygon(_quad_pts, Color(col.r, col.g, col.b, alpha))
