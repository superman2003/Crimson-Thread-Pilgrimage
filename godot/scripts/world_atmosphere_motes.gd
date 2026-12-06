extends Node2D
## Six-biome dual-layer atmospheric motes (48 pre-allocated viewport-wrapped
## particles: mid-ground z=-81 and faint foreground z=11 with 110px player focus
## exclusion) plus blade/dash vortex swirl and opt-in dark-room player rim light.

const LEVEL_HOST := preload("res://scripts/level_host.gd")
const DECORATIVE_MOTION := preload("res://scripts/decorative_motion.gd")

const MOTE_COUNT := 48
const MID_COUNT := 32
const FRAME_SECONDS := 1.0 / 30.0
const WRAP_SIZE := Vector2(1520.0, 960.0)
const PLAYER_FOCUS_OFFSET := Vector2(0.0, -42.0)
const PLAYER_CLEAR_INNER := 72.0
const PLAYER_CLEAR_OUTER := 110.0
const RIM_OWNER_META := &"rim_light_owner_id"

const THEME_CONFIG := {
	"moss_cavern": {
		"primary": Color(0.73, 0.85, 0.60, 0.38),
		"secondary": Color(0.89, 0.93, 0.82, 0.30),
		"vx": Vector2(-8.0, 12.0),
		"vy": Vector2(6.0, 18.0),
		"size": Vector2(1.6, 3.0),
		"style": 0, # gentle moss spores
		"sway": 12.0,
		"rim_strength": 0.0,
		"rim_color": Color(0.92, 0.88, 0.80, 1.0),
	},
	"rain_foundry": {
		"primary": Color(0.66, 0.82, 0.88, 0.22),
		"secondary": Color(0.78, 0.86, 0.88, 0.16),
		"vx": Vector2(-125.0, -90.0),
		"vy": Vector2(300.0, 380.0),
		"size": Vector2(1.2, 2.2),
		"style": 1, # fine slanted rain streaks + low rising steam
		"sway": 6.0,
		"rim_strength": 0.12,
		"rim_color": Color(0.76, 0.88, 0.90, 1.0),
	},
	"salt_archive": {
		"primary": Color(0.92, 0.89, 0.84, 0.32),
		"secondary": Color(0.82, 0.78, 0.88, 0.26),
		"vx": Vector2(-6.0, 6.0),
		"vy": Vector2(10.0, 22.0),
		"size": Vector2(1.4, 2.6),
		"style": 2, # quiet falling salt dust
		"sway": 7.0,
		"rim_strength": 0.0,
		"rim_color": Color(0.92, 0.88, 0.80, 1.0),
	},
	"string_greenhouse": {
		"primary": Color(0.76, 0.94, 0.58, 0.42),
		"secondary": Color(0.95, 0.98, 0.78, 0.36),
		"vx": Vector2(-10.0, 10.0),
		"vy": Vector2(-14.0, 6.0),
		"size": Vector2(1.8, 3.3),
		"style": 3, # breathing glowing pollen
		"sway": 15.0,
		"rim_strength": 0.12,
		"rim_color": Color(0.84, 0.93, 0.74, 1.0),
	},
	"obsidian_pilgrim": {
		"primary": Color(0.56, 0.51, 0.62, 0.34),
		"secondary": Color(0.96, 0.60, 0.28, 0.46),
		"vx": Vector2(-138.0, -88.0),
		"vy": Vector2(14.0, 42.0),
		"size": Vector2(1.6, 3.0),
		"style": 4, # wind-swept ash + warm ember sparks
		"sway": 10.0,
		"rim_strength": 0.12,
		"rim_color": Color(0.96, 0.74, 0.56, 1.0),
	},
	"silent_crown": {
		"primary": Color(0.86, 0.34, 0.46, 0.34),
		"secondary": Color(0.94, 0.80, 0.52, 0.36),
		"vx": Vector2(-7.0, 7.0),
		"vy": Vector2(-5.0, 5.0),
		"size": Vector2(1.5, 2.8),
		"style": 5, # hovering crimson-gold silk dust
		"sway": 9.0,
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
var _variant := PackedInt32Array()

var _near_drawer: NearMotesDrawer
var _accum := 0.0
var _camera_center := Vector2.ZERO
var _has_camera := false
var _player_focus := Vector2(INF, INF)
var _has_player_focus := false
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
	_variant.resize(MOTE_COUNT)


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
	var style := int(cfg.style)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s|%s|atmosphere_motes_v1" % [theme, region_id])
	for i in MOTE_COUNT:
		var is_near := i >= MID_COUNT
		var is_secondary := (i % 3 == 0)
		_mx[i] = rng.randf_range(0.0, WRAP_SIZE.x)
		_my[i] = rng.randf_range(0.0, WRAP_SIZE.y)
		var vx := rng.randf_range(vx_range.x, vx_range.y)
		var vy := rng.randf_range(vy_range.x, vy_range.y)
		if style == 1 and is_secondary:
			# Rain foundry low slow-rising steam wisps.
			vx = rng.randf_range(-10.0, 14.0)
			vy = rng.randf_range(-34.0, -18.0)
		elif style == 4 and is_secondary:
			# Obsidian ember sparks lift slightly against the diagonal wind.
			vx = rng.randf_range(-145.0, -96.0)
			vy = rng.randf_range(-34.0, -8.0)
		_vx[i] = vx
		_vy[i] = vy
		_swirl_x[i] = 0.0
		_swirl_y[i] = 0.0
		_size[i] = rng.randf_range(size_range.x, size_range.y) * (1.15 if is_near else 1.0)
		_phase[i] = rng.randf_range(0.0, TAU)
		_alpha[i] = rng.randf_range(0.55, 1.0) * (0.58 if is_near else 1.0)
		_parallax[i] = rng.randf_range(1.06, 1.20) if is_near else rng.randf_range(0.76, 0.92)
		_variant[i] = 1 if is_secondary else 0
	elapsed = 0.0
	_accum = 0.0
	active_density_scale = 1.0
	active_mote_count = MOTE_COUNT
	_apply_reduced_motion_visibility()
	queue_redraw()
	if is_instance_valid(_near_drawer):
		_near_drawer.queue_redraw()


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
		return
	_accum += minf(delta, 0.1)
	if _accum + 0.00001 < FRAME_SECONDS:
		return
	var dt := minf(_accum, 0.1)
	_accum = 0.0
	elapsed += dt
	active_density_scale = 0.5 if _is_boss_or_quiet_room(host) else 1.0
	active_mote_count = MOTE_COUNT / 2 if active_density_scale < 0.75 else MOTE_COUNT
	var decay := exp(-3.6 * dt)
	for i in MOTE_COUNT:
		_mx[i] = fposmod(_mx[i] + (_vx[i] + _swirl_x[i]) * dt, WRAP_SIZE.x)
		_my[i] = fposmod(_my[i] + (_vy[i] + _swirl_y[i]) * dt, WRAP_SIZE.y)
		_swirl_x[i] *= decay
		_swirl_y[i] *= decay
	queue_redraw()
	if is_instance_valid(_near_drawer):
		_near_drawer.queue_redraw()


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
	if is_instance_valid(host):
		_cache_host_caps(host)
		if _host_has_player:
			var h: Variant = host
			var p: Variant = h.player
			if p is Node2D and is_instance_valid(p):
				_player_focus = (p as Node2D).global_position + PLAYER_FOCUS_OFFSET
				_has_player_focus = true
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
	var half := WRAP_SIZE * 0.5
	var start_idx := MID_COUNT if near_layer else 0
	var end_idx := MOTE_COUNT if near_layer else MID_COUNT
	for i in range(start_idx, end_idx):
		if active_density_scale < 0.75 and (i % 2 == 1):
			continue
		var wx := _mote_world_x(i, half.x)
		var wy := _mote_world_y(i, half.y)
		if style != 1 or _variant[i] == 1:
			wx += sin(elapsed * 0.9 + _phase[i]) * sway_amp
			wy += cos(elapsed * 0.7 + _phase[i] * 1.3) * (sway_amp * 0.45)
		var alpha_mult := _alpha[i]
		if near_layer and _has_player_focus:
			var d := Vector2(wx, wy).distance_to(_player_focus)
			if d <= PLAYER_CLEAR_INNER:
				continue
			if d < PLAYER_CLEAR_OUTER:
				alpha_mult *= smoothstep(PLAYER_CLEAR_INNER, PLAYER_CLEAR_OUTER, d)
		if style == 3:
			alpha_mult *= 0.48 + 0.52 * (0.5 + 0.5 * sin(elapsed * 2.1 + _phase[i]))
		var base_col := secondary if _variant[i] == 1 else primary
		var col := Color(base_col.r, base_col.g, base_col.b, base_col.a * alpha_mult)
		var sz := _size[i]
		if style == 1 and _variant[i] == 0:
			# Fine slanted rain streak.
			var streak := Vector2(_vx[i] + _swirl_x[i], _vy[i] + _swirl_y[i]) * 0.042
			target.draw_line(Vector2(wx, wy), Vector2(wx - streak.x, wy - streak.y), col, maxf(0.9, sz * 0.55), true)
		elif style == 1 and _variant[i] == 1:
			# Soft slow-rising steam wisp.
			target.draw_circle(Vector2(wx, wy), sz * 4.2, Color(col.r, col.g, col.b, col.a * 0.42))
			target.draw_circle(Vector2(wx + 3.0, wy - 2.0), sz * 2.6, Color(col.r, col.g, col.b, col.a * 0.55))
		elif style == 4 and _variant[i] == 1:
			# Warm diagonal ember spark.
			var tail := Vector2(_vx[i] + _swirl_x[i], _vy[i] + _swirl_y[i]) * 0.032
			target.draw_line(Vector2(wx, wy), Vector2(wx - tail.x, wy - tail.y), col, maxf(1.1, sz * 0.65), true)
			target.draw_circle(Vector2(wx, wy), sz * 0.65, Color(1.0, 0.88, 0.62, col.a))
		elif style == 5:
			# Hovering crimson-gold silk dust filament.
			var ang := _phase[i] + elapsed * 0.45
			var seg := Vector2(cos(ang), sin(ang)) * (sz * 2.1)
			target.draw_line(Vector2(wx - seg.x, wy - seg.y), Vector2(wx + seg.x, wy + seg.y), col, maxf(1.0, sz * 0.55), true)
		else:
			target.draw_circle(Vector2(wx, wy), sz, col)
			if style == 3:
				target.draw_circle(Vector2(wx, wy), sz * 2.1, Color(col.r, col.g, col.b, col.a * 0.24))
