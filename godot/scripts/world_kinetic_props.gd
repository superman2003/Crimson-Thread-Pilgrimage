extends Node2D
## Six-biome damped-pendulum hanging props anchored under ceiling/archway
## undersides and sanctuary eaves (bell-cords, hoist-chains, brass scroll-lamps,
## trailing vine-pods, wrought-iron wind-braziers, golden pendulum wires).
## Simulates lightweight 2nd-order pendulum dynamics (`acc = -k * angle - c * omega`)
## with ambient draft and 96px player dash/sprint/jump/slash directional wake impulses.
## Strictly zero-collision, zero-particle, zero-Polygon2D, zero-GC, and viewport-culled.

const LEVEL_HOST := preload("res://scripts/level_host.gd")
const DECORATIVE_MOTION := preload("res://scripts/decorative_motion.gd")

const NODE_NAME := "WorldKineticProps"
const VIEWPORT_MARGIN := 240.0
const CAVE_GRID := 256.0
const WAKE_HALF_EXTENT := 96.0
const MIN_PROPS := 8
const MAX_PROPS := 20
const MAX_ANGLE := 0.82

enum {
	PROP_MOSS_BELL_CORD = 0,
	PROP_FOUNDRY_HOIST_CHAIN = 1,
	PROP_ARCHIVE_SCROLL_LAMP = 2,
	PROP_GREENHOUSE_VINE_POD = 3,
	PROP_OBSIDIAN_WIND_BRAZIER = 4,
	PROP_CROWN_PENDULUM_WIRE = 5,
}

const PROP_STYLES := {
	"moss_cavern": {
		"prop_id": PROP_MOSS_BELL_CORD,
		"prop_name": "moss_bronze_bell_cord",
		"ink": Color(0.035, 0.055, 0.048, 0.94),
		"cord": Color(0.28, 0.34, 0.23, 0.92),
		"body_dark": Color(0.32, 0.29, 0.18, 0.95),
		"body_lit": Color(0.68, 0.59, 0.34, 0.94),
		"accent": Color(0.84, 0.25, 0.31, 0.92),
		"glow": Color(0.62, 0.88, 0.64, 0.24),
		"len_range": Vector2(36.0, 58.0),
		"stiff": 22.0,
		"damp": 2.7,
		"draft_amp": 0.035,
		"draft_freq": 1.35,
		"wind_bias": 0.0,
	},
	"rain_foundry": {
		"prop_id": PROP_FOUNDRY_HOIST_CHAIN,
		"prop_name": "riveted_iron_hoist_chain",
		"ink": Color(0.032, 0.048, 0.060, 0.95),
		"cord": Color(0.30, 0.39, 0.43, 0.93),
		"body_dark": Color(0.22, 0.27, 0.31, 0.96),
		"body_lit": Color(0.72, 0.55, 0.36, 0.94),
		"accent": Color(0.72, 0.93, 0.98, 0.90),
		"glow": Color(0.60, 0.86, 0.95, 0.22),
		"len_range": Vector2(40.0, 66.0),
		"stiff": 20.0,
		"damp": 2.5,
		"draft_amp": 0.042,
		"draft_freq": 1.55,
		"wind_bias": 0.0,
	},
	"salt_archive": {
		"prop_id": PROP_ARCHIVE_SCROLL_LAMP,
		"prop_name": "brass_scroll_lamp",
		"ink": Color(0.06, 0.05, 0.065, 0.94),
		"cord": Color(0.60, 0.53, 0.39, 0.92),
		"body_dark": Color(0.46, 0.39, 0.29, 0.95),
		"body_lit": Color(0.93, 0.88, 0.76, 0.95),
		"accent": Color(0.98, 0.80, 0.44, 0.96),
		"glow": Color(0.98, 0.82, 0.46, 0.30),
		"len_range": Vector2(36.0, 56.0),
		"stiff": 21.0,
		"damp": 2.8,
		"draft_amp": 0.028,
		"draft_freq": 1.20,
		"wind_bias": 0.0,
	},
	"string_greenhouse": {
		"prop_id": PROP_GREENHOUSE_VINE_POD,
		"prop_name": "trailing_vine_pod",
		"ink": Color(0.038, 0.06, 0.044, 0.94),
		"cord": Color(0.28, 0.48, 0.29, 0.93),
		"body_dark": Color(0.36, 0.56, 0.32, 0.95),
		"body_lit": Color(0.74, 0.89, 0.52, 0.95),
		"accent": Color(0.98, 0.86, 0.46, 0.96),
		"glow": Color(0.94, 0.88, 0.48, 0.34),
		"len_range": Vector2(38.0, 62.0),
		"stiff": 18.5,
		"damp": 2.4,
		"draft_amp": 0.050,
		"draft_freq": 1.45,
		"wind_bias": 0.0,
	},
	"obsidian_pilgrim": {
		"prop_id": PROP_OBSIDIAN_WIND_BRAZIER,
		"prop_name": "wrought_iron_wind_brazier",
		"ink": Color(0.034, 0.028, 0.042, 0.96),
		"cord": Color(0.29, 0.26, 0.33, 0.94),
		"body_dark": Color(0.16, 0.14, 0.19, 0.97),
		"body_lit": Color(0.46, 0.36, 0.38, 0.95),
		"accent": Color(0.97, 0.52, 0.24, 0.96),
		"glow": Color(0.98, 0.48, 0.20, 0.32),
		"len_range": Vector2(38.0, 62.0),
		"stiff": 25.0,
		"damp": 2.9,
		"draft_amp": 0.072,
		"draft_freq": 2.15,
		"wind_bias": -0.065,
	},
	"silent_crown": {
		"prop_id": PROP_CROWN_PENDULUM_WIRE,
		"prop_name": "golden_pendulum_wire",
		"ink": Color(0.038, 0.044, 0.064, 0.95),
		"cord": Color(0.68, 0.71, 0.80, 0.92),
		"body_dark": Color(0.56, 0.48, 0.32, 0.96),
		"body_lit": Color(0.94, 0.85, 0.56, 0.96),
		"accent": Color(0.86, 0.26, 0.36, 0.94),
		"glow": Color(0.88, 0.90, 0.98, 0.25),
		"len_range": Vector2(40.0, 68.0),
		"stiff": 23.0,
		"damp": 2.6,
		"draft_amp": 0.030,
		"draft_freq": 1.25,
		"wind_bias": 0.0,
	},
}

var theme_id: String = "moss_cavern"
var region_id: String = ""
var prop_kind_id: int = PROP_MOSS_BELL_CORD
var prop_kind_name: String = "moss_bronze_bell_cord"
var style: Dictionary = PROP_STYLES["moss_cavern"]
var elapsed: float = 0.0
var prop_count: int = 0
var active_pendulum_count: int = 0
var wake_impulse_count: int = 0
var slash_impulse_count: int = 0
var last_drawn_count: int = 0
var redraw_request_count: int = 0

var _motion := DECORATIVE_MOTION.new()
var _motion_bounds: Array[Rect2] = []
var _content_bounds: Rect2 = Rect2()
var _has_explicit_view: bool = false
var _explicit_view_rect: Rect2 = Rect2()
var _cur_view_rect: Rect2 = Rect2()
var _has_visibility_pass: bool = false
var _motion_settled_zero: bool = false

# Pre-allocated SoA pendulum state (zero per-frame allocations).
var _ax := PackedFloat32Array()
var _ay := PackedFloat32Array()
var _len := PackedFloat32Array()
var _angle := PackedFloat32Array()
var _omega := PackedFloat32Array()
var _k := PackedFloat32Array()
var _damping := PackedFloat32Array()
var _phase := PackedFloat32Array()
var _wake_cd := PackedFloat32Array()
var _visible_ids := PackedInt32Array()
var _visible_count: int = 0

var _poly3 := PackedVector2Array()
var _poly4 := PackedVector2Array()

var _cave_grid: Dictionary = {}
var _cave_rects: Array[Rect2] = []
var _platform_rects: Array[Rect2] = []

var _cached_host_id: int = 0
var _host_has_loading: bool = false
var _host_has_transition: bool = false
var _host_has_overlay: bool = false
var _host_has_player: bool = false

var _cached_player_id: int = 0
var _p_has_hp: bool = false
var _p_has_ui_lock: bool = false
var _p_has_velocity: bool = false
var _p_has_dash: bool = false
var _p_has_sprint: bool = false
var _p_has_swift: bool = false
var _p_has_attack: bool = false
var _p_has_attack_dir: bool = false
var _p_has_attack_name: bool = false
var _p_has_attack_sample_index: bool = false
var _p_has_attack_vfx_started: bool = false
var _p_has_active_skill: bool = false
var _p_has_skill_cast_serial: bool = false
var _p_has_facing: bool = false
var _p_has_on_floor: bool = false
var _p_has_jumped: bool = false

var _has_prev_player: bool = false
var _prev_on_floor: bool = true
var _prev_attack_timer: float = 0.0
var _prev_attack_sample_index: int = -1
var _prev_attack_name: StringName = &""
var _prev_attack_vfx_started: bool = false
var _prev_skill_active: bool = false
var _prev_skill_identity: String = ""
var _prev_skill_cast_serial: int = -1


func _init() -> void:
	name = NODE_NAME
	z_index = -3
	_poly3.resize(3)
	_poly4.resize(4)


func _enter_tree() -> void:
	_apply_custom_cull_rect()


func _apply_custom_cull_rect() -> void:
	var ci := get_canvas_item()
	if not ci.is_valid():
		return
	if _content_bounds.has_area():
		RenderingServer.canvas_item_set_custom_rect(ci, true, _content_bounds)
	else:
		RenderingServer.canvas_item_set_custom_rect(ci, false, Rect2())


static func normalize_theme(raw_theme: String, config: Dictionary = {}) -> String:
	var key := raw_theme.strip_edges().to_lower()
	if key in ["moss_cavern", "moss_bell", "moss_bell_court", "ch01"]:
		return "moss_cavern"
	if key in ["rain_foundry", "rain_foundry_canal", "ch02"]:
		return "rain_foundry"
	if key in ["salt_archive", "saltwhite_archive", "ch03"]:
		return "salt_archive"
	if key in ["string_greenhouse", "greenhouse", "broken_string_greenhouse", "ch04"]:
		return "string_greenhouse"
	if key in ["obsidian_pilgrim", "obsidian_road", "obsidian_pilgrim_road", "ch05"]:
		return "obsidian_pilgrim"
	if key in ["silent_crown", "silent_crown_core", "ch06"]:
		return "silent_crown"
	if config is Dictionary:
		var cfg_theme := String(config.get("art_theme", "")).strip_edges().to_lower()
		if not cfg_theme.is_empty() and cfg_theme != key:
			return normalize_theme(cfg_theme, {})
		var cid := String(config.get("id", "")).to_lower()
		if cid.contains("ch02") or cid.contains("rain_foundry"):
			return "rain_foundry"
		if cid.contains("ch03") or cid.contains("salt"):
			return "salt_archive"
		if cid.contains("ch04") or cid.contains("greenhouse"):
			return "string_greenhouse"
		if cid.contains("ch05") or cid.contains("obsidian"):
			return "obsidian_pilgrim"
		if cid.contains("ch06") or cid.contains("crown"):
			return "silent_crown"
	return "moss_cavern"


static func attach(parent: Node, config: Dictionary, raw_theme: String = "") -> Node2D:
	if not is_instance_valid(parent) or not (config is Dictionary):
		return null
	var stale := parent.get_node_or_null(NODE_NAME)
	if stale != null:
		parent.remove_child(stale)
		stale.free()
	var node := new()
	node.configure(raw_theme, config)
	parent.add_child(node)
	return node


func configure(raw_theme: String, config: Dictionary) -> void:
	name = NODE_NAME
	z_index = -3
	theme_id = normalize_theme(raw_theme, config)
	style = PROP_STYLES[theme_id]
	prop_kind_id = int(style.prop_id)
	prop_kind_name = String(style.prop_name)
	region_id = String(config.get("id", ""))
	elapsed = 0.0
	_motion.elapsed = 0.0
	_motion.redraw_clock = 0.0
	active_pendulum_count = 0
	wake_impulse_count = 0
	slash_impulse_count = 0
	last_drawn_count = 0
	redraw_request_count = 0
	_visible_count = 0
	_has_explicit_view = false
	_has_visibility_pass = false
	_motion_settled_zero = false
	_has_prev_player = false
	_prev_on_floor = true
	_prev_attack_timer = 0.0
	_prev_attack_sample_index = -1
	_prev_attack_name = &""
	_prev_attack_vfx_started = false
	_prev_skill_active = false
	_prev_skill_identity = ""
	_prev_skill_cast_serial = -1
	_motion_bounds.clear()
	_content_bounds = Rect2()
	_platform_rects.clear()

	_index_cave_solids(config.get("cave_world", {}).get("solid_rects", []))

	var shrine_points: Array[Vector2] = []
	for sp in config.get("save_points", []):
		if sp is Dictionary and sp.get("position") is Array and (sp.position as Array).size() >= 2:
			shrine_points.append(Vector2(float(sp.position[0]), float(sp.position[1])))

	var boss_pid := ""
	var boss_raw: Variant = config.get("boss", {})
	if boss_raw is Dictionary:
		boss_pid = String((boss_raw as Dictionary).get("platform_id", ""))

	var ceiling_spans: Array[Dictionary] = []
	for plat in config.get("platforms", []):
		if not (plat is Dictionary):
			continue
		var r_arr: Variant = plat.get("rect", [])
		if not (r_arr is Array) or r_arr.size() < 4:
			continue
		var r := Rect2(float(r_arr[0]), float(r_arr[1]), float(r_arr[2]), float(r_arr[3]))
		if not r.has_area():
			continue
		var role := String(plat.get("collision_role", "floor")).to_lower()
		if role not in ["decorative", "no_collision"]:
			_platform_rects.append(r)
		if not boss_pid.is_empty() and String(plat.get("id", "")) == boss_pid:
			continue
		if role in ["one_way", "wall", "decorative", "no_collision", "ungrippable_wall"]:
			continue
		var pid_low := String(plat.get("id", "")).to_lower()
		var mat_low := String(plat.get("material", "")).to_lower()
		if pid_low.contains("gate") or pid_low.contains("lock") or pid_low.contains("seal") or mat_low.contains("gate") or mat_low.contains("wall"):
			continue
		if plat.has("terrain_id") and role != "ceiling":
			continue
		if r.size.x < 56.0 or r.size.y > 240.0:
			continue
		var inset := minf(20.0, r.size.x * 0.18)
		var x0 := r.position.x + inset
		var x1 := r.end.x - inset
		if x1 > x0 + 16.0:
			ceiling_spans.append({"x0": x0, "x1": x1, "y": r.end.y})

	# Also collect exposed cave ceiling soffits (archway undersides).
	for cr in _cave_rects:
		if cr.size.x < 72.0 or cr.size.x > 1800.0:
			continue
		var inset := minf(28.0, cr.size.x * 0.16)
		var x0 := cr.position.x + inset
		var x1 := cr.end.x - inset
		if x1 > x0 + 20.0:
			ceiling_spans.append({"x0": x0, "x1": x1, "y": cr.end.y})

	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s|%s|kinetic_props_r10" % [theme_id, region_id])

	var world_meta: Variant = config.get("world", {})
	var has_world_box := false
	var world_box := Rect2()
	if world_meta is Dictionary:
		var ww := float((world_meta as Dictionary).get("width", 0.0))
		var wh := float((world_meta as Dictionary).get("height", 0.0))
		if ww > 240.0 and wh > 240.0:
			has_world_box = true
			world_box = Rect2(96.0, 48.0, ww - 192.0, wh - 128.0)

	var sanct_cands: Array[Vector2] = []
	var arch_cands: Array[Vector2] = []
	for sp in ceiling_spans:
		var x0 := float(sp.x0)
		var x1 := float(sp.x1)
		var y_under := float(sp.y)
		var span_w := x1 - x0
		var step_w := clampf(span_w / 3.0, 44.0, 148.0)
		var cur_x := x0 + rng.randf_range(6.0, minf(24.0, span_w * 0.35))
		while cur_x <= x1 - 6.0:
			var pt := Vector2(cur_x, y_under)
			if (not has_world_box or world_box.has_point(pt)) and _has_open_hang_clearance(pt, 74.0):
				if _is_sanctuary_eave(pt, shrine_points):
					sanct_cands.append(pt)
				else:
					arch_cands.append(pt)
			cur_x += step_w * rng.randf_range(0.80, 1.22)

	sanct_cands.sort_custom(func(u: Vector2, v: Vector2) -> bool: return u.x < v.x if not is_equal_approx(u.x, v.x) else u.y < v.y)
	arch_cands.sort_custom(func(u: Vector2, v: Vector2) -> bool: return u.x < v.x if not is_equal_approx(u.x, v.x) else u.y < v.y)

	var min_sep := 36.0 if (sanct_cands.size() + arch_cands.size()) < 24 else 72.0
	var chosen: Array[Vector2] = []
	var s_quota := mini(4, sanct_cands.size())
	for si in s_quota:
		var idx := int((si * sanct_cands.size() + (sanct_cands.size() >> 1)) / s_quota)
		var cand := sanct_cands[idx]
		if _far_from_all(cand, chosen, min_sep):
			chosen.append(cand)

	var pool: Array[Vector2] = []
	for pt in arch_cands:
		if _far_from_all(pt, chosen, min_sep) and _far_from_all(pt, pool, min_sep):
			pool.append(pt)
	for pt in sanct_cands:
		if _far_from_all(pt, chosen, min_sep) and _far_from_all(pt, pool, min_sep):
			pool.append(pt)
	pool.sort_custom(func(u: Vector2, v: Vector2) -> bool: return u.x < v.x if not is_equal_approx(u.x, v.x) else u.y < v.y)

	var total_avail := chosen.size() + pool.size()
	var target := 0
	if total_avail > 0:
		target = mini(total_avail, clampi(10 + int(total_avail / 10), MIN_PROPS, MAX_PROPS))
	var rem := maxi(0, target - chosen.size())
	if rem > 0 and not pool.is_empty():
		for ri in rem:
			var idx := ri if rem >= pool.size() else int((ri * pool.size() + (pool.size() >> 1)) / rem)
			chosen.append(pool[idx])

	chosen.sort_custom(func(u: Vector2, v: Vector2) -> bool: return u.x < v.x if not is_equal_approx(u.x, v.x) else u.y < v.y)

	prop_count = chosen.size()
	_ax.resize(prop_count)
	_ay.resize(prop_count)
	_len.resize(prop_count)
	_angle.resize(prop_count)
	_omega.resize(prop_count)
	_k.resize(prop_count)
	_damping.resize(prop_count)
	_phase.resize(prop_count)
	_wake_cd.resize(prop_count)
	_visible_ids.resize(prop_count)
	_visible_count = 0

	var len_r: Vector2 = style.len_range
	var base_k := float(style.stiff)
	var base_d := float(style.damp)
	for i in prop_count:
		var pt := chosen[i]
		var l := rng.randf_range(len_r.x, len_r.y)
		_ax[i] = pt.x
		_ay[i] = pt.y
		_len[i] = l
		_angle[i] = 0.0
		_omega[i] = 0.0
		_k[i] = base_k * rng.randf_range(0.86, 1.16)
		_damping[i] = base_d * rng.randf_range(0.88, 1.14)
		_phase[i] = rng.randf_range(0.0, TAU)
		_wake_cd[i] = 0.0
		var pbox := Rect2(pt.x - 112.0, pt.y - 24.0, 224.0, l + 64.0)
		_motion_bounds.append(pbox)
		_content_bounds = _content_bounds.merge(pbox) if _content_bounds.has_area() else pbox

	_apply_custom_cull_rect()
	queue_redraw()


func _has_open_hang_clearance(anchor: Vector2, drop_px: float) -> bool:
	for probe_y in [8.0, 28.0, 52.0, drop_px]:
		var p := Vector2(anchor.x, anchor.y + probe_y)
		if _is_buried_in_cave(p):
			return false
		for pr in _platform_rects:
			if pr.has_point(p):
				return false
	return true


func _is_sanctuary_eave(anchor: Vector2, shrines: Array[Vector2]) -> bool:
	for sp in shrines:
		var dx := absf(anchor.x - sp.x)
		var dy := sp.y - anchor.y
		if dx <= 240.0 and dy >= 72.0 and dy <= 340.0:
			return true
	return false


func _far_from_all(pt: Vector2, existing: Array[Vector2], min_dist: float) -> bool:
	var min_sq := min_dist * min_dist
	for e in existing:
		if pt.distance_squared_to(e) < min_sq:
			return false
	return true


func _index_cave_solids(raw_rects: Array) -> void:
	_cave_grid.clear()
	_cave_rects.clear()
	for item in raw_rects:
		if not (item is Array) or item.size() < 4:
			continue
		var r := Rect2(float(item[0]), float(item[1]), float(item[2]), float(item[3]))
		if not r.has_area():
			continue
		var idx := _cave_rects.size()
		_cave_rects.append(r)
		var x0 := floori(r.position.x / CAVE_GRID)
		var x1 := floori(r.end.x / CAVE_GRID)
		var y0 := floori(r.position.y / CAVE_GRID)
		var y1 := floori(r.end.y / CAVE_GRID)
		for gx in range(x0, x1 + 1):
			for gy in range(y0, y1 + 1):
				var key := Vector2i(gx, gy)
				if not _cave_grid.has(key):
					_cave_grid[key] = PackedInt32Array()
				_cave_grid[key].append(idx)


func _is_buried_in_cave(point: Vector2) -> bool:
	var key := Vector2i(floori(point.x / CAVE_GRID), floori(point.y / CAVE_GRID))
	if not _cave_grid.has(key):
		return false
	var cell: PackedInt32Array = _cave_grid[key]
	for idx in cell:
		if _cave_rects[idx].has_point(point):
			return true
	return false


func prop_anchor(index: int) -> Vector2:
	if index < 0 or index >= prop_count:
		return Vector2.ZERO
	return Vector2(_ax[index], _ay[index])


func prop_length(index: int) -> float:
	if index < 0 or index >= prop_count:
		return 0.0
	return _len[index]


func prop_angle(index: int) -> float:
	if index < 0 or index >= prop_count:
		return 0.0
	return _angle[index]


func prop_angular_velocity(index: int) -> float:
	if index < 0 or index >= prop_count:
		return 0.0
	return _omega[index]


func max_abs_angle() -> float:
	var best := 0.0
	for i in prop_count:
		best = maxf(best, absf(_angle[i]))
	return best


func max_abs_omega() -> float:
	var best := 0.0
	for i in prop_count:
		best = maxf(best, absf(_omega[i]))
	return best


func visible_prop_count() -> int:
	if not _has_visibility_pass:
		_populate_visibility()
	return _visible_count


func _request_redraw() -> void:
	redraw_request_count += 1
	queue_redraw()


func refresh_view(explicit_local_bounds: Rect2 = Rect2()) -> void:
	if explicit_local_bounds.has_area():
		_has_explicit_view = true
		_explicit_view_rect = explicit_local_bounds.grow(VIEWPORT_MARGIN)
	else:
		_has_explicit_view = false
	_populate_visibility()
	_request_redraw()


func should_step(host: Node, delta: float) -> bool:
	if not DECORATIVE_MOTION.enabled or not is_finite(delta) or delta <= 0.0:
		return false
	if not is_inside_tree() or not is_visible_in_tree():
		return false
	if _host_paused(host):
		return false
	return _motion.active(self, _motion_bounds)


func apply_wake_impulse(origin: Vector2, wake_velocity: Vector2, half_extent: float = WAKE_HALF_EXTENT, is_slash: bool = false) -> int:
	if not DECORATIVE_MOTION.enabled or not origin.is_finite():
		return 0
	var ext := maxf(half_extent, 24.0)
	var speed := clampf(wake_velocity.length(), 140.0, 960.0)
	var speed_norm := speed / 480.0
	var dir_x := signf(wake_velocity.x) if absf(wake_velocity.x) > 20.0 else 0.0
	var affected := 0
	for i in prop_count:
		if not is_slash and _wake_cd[i] > 0.0:
			continue
		var ax := _ax[i]
		var ay := _ay[i]
		var l := _len[i]
		var dx := ax - origin.x
		if absf(dx) > ext:
			continue
		if origin.y < ay - ext * 0.55 or origin.y > ay + l + ext:
			continue
		var mid_y := ay + l * 0.60
		var dy := mid_y - origin.y
		var norm_dist := clampf(Vector2(dx / ext, dy / (ext + l * 0.5)).length(), 0.0, 1.0)
		var falloff := 1.0 - norm_dist * 0.72
		var push_dir := dir_x if dir_x != 0.0 else (1.0 if dx >= 0.0 else -1.0)
		var impulse := (6.2 if is_slash else 3.8) * speed_norm * falloff
		_omega[i] = clampf(_omega[i] + push_dir * impulse, -12.0, 12.0)
		_wake_cd[i] = 0.06 if is_slash else 0.16
		affected += 1
	if affected > 0:
		wake_impulse_count += 1
		if is_slash:
			slash_impulse_count += 1
	return affected


func _process(delta: float) -> void:
	if not is_finite(delta) or delta <= 0.0 or not is_inside_tree() or not is_visible_in_tree():
		return
	var host := LEVEL_HOST.of(self)
	if is_instance_valid(host) and LEVEL_HOST.container(host) != null and not LEVEL_HOST.owns(host, self):
		return
	if prop_count <= 0:
		return
	if not DECORATIVE_MOTION.enabled:
		_has_prev_player = false
		if not _motion_settled_zero:
			_settle_zero_pose()
		elif _populate_visibility():
			_request_redraw()
		return
	if _host_paused(host):
		return

	_motion_settled_zero = false
	var dt := minf(delta, 0.1)
	_sample_player_wake(host)

	var can_advance := _has_explicit_view or _motion.active(self, _motion_bounds)
	if not can_advance:
		_step_offscreen_sleep(dt)
		if _populate_visibility():
			_request_redraw()
		return

	var stepped_30hz := _motion.step(self, dt, _motion_bounds)
	elapsed = _motion.elapsed
	_step_pendulums(dt)
	var vis_changed := _populate_visibility()
	if vis_changed or ((stepped_30hz or active_pendulum_count > 0) and _visible_count > 0):
		_request_redraw()


func _settle_zero_pose() -> void:
	_motion_settled_zero = true
	_motion.redraw_clock = 0.0
	active_pendulum_count = 0
	for i in prop_count:
		_angle[i] = 0.0
		_omega[i] = 0.0
		_wake_cd[i] = 0.0
	_populate_visibility()
	_request_redraw()


func _step_offscreen_sleep(dt: float) -> void:
	var sim_n := 0
	for i in prop_count:
		if _wake_cd[i] > 0.0:
			_wake_cd[i] = maxf(0.0, _wake_cd[i] - dt)
		var ang := _angle[i]
		var w := _omega[i]
		if ang == 0.0 and w == 0.0:
			continue
		if absf(ang) < 0.002 and absf(w) < 0.012:
			_angle[i] = 0.0
			_omega[i] = 0.0
			continue
		sim_n += 1
		var sleep_damp := maxf(_damping[i] * 2.5, 8.5)
		var acc := -_k[i] * ang - sleep_damp * w
		w += acc * dt
		ang = clampf(ang + w * dt, -MAX_ANGLE, MAX_ANGLE)
		if absf(ang) < 0.002 and absf(w) < 0.012:
			ang = 0.0
			w = 0.0
		_angle[i] = ang
		_omega[i] = w
	active_pendulum_count = sim_n


func _step_pendulums(dt: float) -> void:
	var has_view := _compute_local_view_rect()
	var draft_amp := float(style.draft_amp)
	var draft_freq := float(style.draft_freq)
	var wind_bias := float(style.wind_bias)
	var sim_n := 0
	for i in prop_count:
		if _wake_cd[i] > 0.0:
			_wake_cd[i] = maxf(0.0, _wake_cd[i] - dt)
		var in_view := not has_view or _cur_view_rect.has_point(Vector2(_ax[i], _ay[i] + _len[i] * 0.5))
		var ang := _angle[i]
		var w := _omega[i]
		if not in_view:
			if ang == 0.0 and w == 0.0:
				continue
			var sleep_damp := maxf(_damping[i] * 2.5, 8.5)
			var off_acc := -_k[i] * ang - sleep_damp * w
			w += off_acc * dt
			ang = clampf(ang + w * dt, -MAX_ANGLE, MAX_ANGLE)
			if absf(ang) < 0.002 and absf(w) < 0.012:
				ang = 0.0
				w = 0.0
			else:
				sim_n += 1
			_angle[i] = ang
			_omega[i] = w
			continue
		sim_n += 1
		var draft := wind_bias + sin(elapsed * draft_freq + _phase[i]) * draft_amp
		var angular_acc := -_k[i] * (ang - draft) - _damping[i] * w
		w += angular_acc * dt
		ang = clampf(ang + w * dt, -MAX_ANGLE, MAX_ANGLE)
		_angle[i] = ang
		_omega[i] = w
	active_pendulum_count = sim_n


func _sample_player_wake(host: Node) -> void:
	if not is_instance_valid(host) or not _host_has_player:
		return
	var player_var: Variant = host.get("player")
	if not (player_var is Node2D) or not is_instance_valid(player_var) or not (player_var as Node2D).is_visible_in_tree():
		_has_prev_player = false
		return
	var player := player_var as Node2D
	_cache_player_caps(player)
	if _p_has_hp and float(player.get("hp")) <= 0.0:
		_has_prev_player = false
		return
	var p_global := player.global_position
	if not p_global.is_finite():
		return
	var p_local := to_local(p_global)
	var p_torso := p_local + Vector2(0.0, -38.0)

	var vel := Vector2.ZERO
	if _p_has_velocity:
		var rv: Variant = player.get("velocity")
		if rv is Vector2:
			vel = rv
	var on_floor := bool(player.is_on_floor()) if _p_has_on_floor else true
	var dash_t := float(player.get("dash_timer")) if _p_has_dash and player.get("dash_timer") != null else 0.0
	var sprinting := (_p_has_sprint and bool(player.get("hold_sprinting"))) or (_p_has_swift and bool(player.get("swift_stepping"))) or absf(vel.x) >= 220.0
	var attack_t := float(player.get("attack_timer")) if _p_has_attack and player.get("attack_timer") != null else 0.0
	var facing_dir := float(player.get("facing")) if _p_has_facing and player.get("facing") != null else (1.0 if vel.x >= 0.0 else -1.0)
	if is_zero_approx(facing_dir):
		facing_dir = 1.0
	var has_skill := false
	var skill_identity := ""
	if _p_has_active_skill:
		var sk: Variant = player.get("active_skill")
		has_skill = sk is Dictionary and not (sk as Dictionary).is_empty()
		if has_skill:
			var sk_dict := sk as Dictionary
			skill_identity = "%s:%s" % [String(sk_dict.get("id", "")), String(sk_dict.get("kind", ""))]
	var raw_sample_idx: Variant = player.get("attack_sample_index") if _p_has_attack_sample_index else null
	var has_sample_idx := raw_sample_idx is int
	var attack_sample_idx := int(raw_sample_idx) if has_sample_idx else -1
	var raw_attack_name: Variant = player.get("current_attack") if _p_has_attack_name else null
	var cur_attack_name := StringName(raw_attack_name) if (raw_attack_name is StringName or raw_attack_name is String) else &""
	var raw_vfx_started: Variant = player.get("attack_vfx_started") if _p_has_attack_vfx_started else null
	var cur_vfx_started := bool(raw_vfx_started) if raw_vfx_started is bool else false
	var raw_skill_serial: Variant = player.get("last_skill_cast_serial") if _p_has_skill_cast_serial else null
	var has_skill_serial := raw_skill_serial is int
	var skill_cast_serial := int(raw_skill_serial) if has_skill_serial else -1
	var jumped_flag := _p_has_jumped and bool(player.get("jumped_this_frame"))

	var attack_reloaded := attack_t > 0.0 and (
		_prev_attack_timer <= 0.0
		or attack_t > _prev_attack_timer + 0.005
		or (_has_prev_player and has_sample_idx and _prev_attack_sample_index >= 0 and attack_sample_idx != _prev_attack_sample_index)
		or (_has_prev_player and _prev_attack_timer > 0.0 and cur_attack_name != &"" and _prev_attack_name != &"" and cur_attack_name != _prev_attack_name)
		or (_has_prev_player and _prev_attack_timer > 0.0 and _prev_attack_vfx_started and not cur_vfx_started)
	)
	var skill_reloaded := has_skill and (
		not _prev_skill_active
		or (_has_prev_player and skill_identity != _prev_skill_identity)
		or (_has_prev_player and has_skill_serial and _prev_skill_cast_serial >= 0 and skill_cast_serial != _prev_skill_cast_serial)
	)
	var slash_just_started := attack_reloaded or skill_reloaded
	if slash_just_started or (attack_t > 0.0 and not _has_prev_player):
		var atk_dir := Vector2(facing_dir, 0.0)
		if _p_has_attack_dir:
			var rd: Variant = player.get("current_attack_direction")
			if rd is Vector2 and (rd as Vector2).length_squared() > 0.01:
				atk_dir = (rd as Vector2).normalized()
		if absf(atk_dir.x) < 0.15:
			atk_dir.x = facing_dir * 0.55
			atk_dir = atk_dir.normalized()
		apply_wake_impulse(p_torso + atk_dir * 36.0, atk_dir * 720.0, WAKE_HALF_EXTENT, true)

	if dash_t > 0.0:
		var d_vx := vel.x if absf(vel.x) > 80.0 else facing_dir * 760.0
		apply_wake_impulse(p_torso, Vector2(d_vx, vel.y), WAKE_HALF_EXTENT, false)
	elif jumped_flag or ((not on_floor) and (_prev_on_floor or vel.y < -180.0) and vel.y < -110.0):
		var j_vx := vel.x if absf(vel.x) > 40.0 else 0.0
		apply_wake_impulse(p_torso, Vector2(j_vx, vel.y), WAKE_HALF_EXTENT, false)
	elif sprinting:
		var s_vx := vel.x if absf(vel.x) > 80.0 else facing_dir * 340.0
		apply_wake_impulse(p_torso, Vector2(s_vx, vel.y), WAKE_HALF_EXTENT, false)

	_has_prev_player = true
	_prev_on_floor = on_floor
	_prev_attack_timer = attack_t
	_prev_attack_sample_index = attack_sample_idx
	_prev_attack_name = cur_attack_name
	_prev_attack_vfx_started = cur_vfx_started
	_prev_skill_active = has_skill
	_prev_skill_identity = skill_identity
	_prev_skill_cast_serial = skill_cast_serial


func _compute_local_view_rect() -> bool:
	if _has_explicit_view:
		_cur_view_rect = _explicit_view_rect
		return true
	if not is_inside_tree():
		return false
	var vp := get_viewport()
	if vp == null:
		return false
	var vrect := get_viewport_rect()
	var xform := vp.get_canvas_transform() * global_transform
	if not vrect.has_area() or not xform.is_finite() or absf(xform.determinant()) <= 0.0001:
		return false
	var inv := xform.affine_inverse()
	var tl := inv * vrect.position
	var tr := inv * Vector2(vrect.end.x, vrect.position.y)
	var bl := inv * Vector2(vrect.position.x, vrect.end.y)
	var br := inv * vrect.end
	_cur_view_rect = Rect2(tl, Vector2.ZERO).expand(tr).expand(bl).expand(br).grow(VIEWPORT_MARGIN)
	return true


func _populate_visibility() -> bool:
	var has_view := _compute_local_view_rect()
	var prev_count := _visible_count
	var changed := not _has_visibility_pass
	var vis_n := 0
	for i in prop_count:
		var mid := Vector2(_ax[i], _ay[i] + _len[i] * 0.5)
		if not has_view or _cur_view_rect.has_point(mid):
			if vis_n >= prev_count or _visible_ids[vis_n] != i:
				changed = true
			_visible_ids[vis_n] = i
			vis_n += 1
	if vis_n != prev_count:
		changed = true
	_visible_count = vis_n
	if vis_n == 0:
		last_drawn_count = 0
	_has_visibility_pass = true
	return changed


func _cache_player_caps(player: Node) -> void:
	var pid := player.get_instance_id()
	if _cached_player_id == pid:
		return
	_cached_player_id = pid
	_has_prev_player = false
	_prev_attack_timer = 0.0
	_prev_attack_sample_index = -1
	_prev_attack_name = &""
	_prev_attack_vfx_started = false
	_prev_skill_active = false
	_prev_skill_identity = ""
	_prev_skill_cast_serial = -1
	_p_has_hp = &"hp" in player
	_p_has_ui_lock = &"ui_input_locked" in player
	_p_has_velocity = &"velocity" in player
	_p_has_dash = &"dash_timer" in player
	_p_has_sprint = &"hold_sprinting" in player
	_p_has_swift = &"swift_stepping" in player
	_p_has_attack = &"attack_timer" in player
	_p_has_attack_dir = &"current_attack_direction" in player
	_p_has_attack_name = &"current_attack" in player
	_p_has_attack_sample_index = &"attack_sample_index" in player
	_p_has_attack_vfx_started = &"attack_vfx_started" in player
	_p_has_active_skill = &"active_skill" in player
	_p_has_skill_cast_serial = &"last_skill_cast_serial" in player
	_p_has_facing = &"facing" in player
	_p_has_on_floor = player.has_method("is_on_floor")
	_p_has_jumped = &"jumped_this_frame" in player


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
	if _host_has_loading and bool(host.get("world_loading")):
		return true
	if _host_has_transition and bool(host.get("chapter_transitioning")):
		return true
	if _host_has_overlay:
		var ov: Variant = host.get("active_overlay")
		if ov is String and not ov.is_empty():
			return true
	if _host_has_player:
		var p: Variant = host.get("player")
		if is_instance_valid(p):
			_cache_player_caps(p)
			if _p_has_hp and float(p.get("hp")) <= 0.0:
				return true
			if _p_has_ui_lock and bool(p.get("ui_input_locked")):
				return true
	return false


func _draw_tri(a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	_poly3[0] = a
	_poly3[1] = b
	_poly3[2] = c
	draw_colored_polygon(_poly3, col)


func _draw_quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, col: Color) -> void:
	_poly4[0] = a
	_poly4[1] = b
	_poly4[2] = c
	_poly4[3] = d
	draw_colored_polygon(_poly4, col)


func _draw() -> void:
	last_drawn_count = 0
	if prop_count <= 0:
		return
	if not _has_visibility_pass:
		_populate_visibility()
	if _visible_count <= 0:
		return

	var ink: Color = style.ink
	var cord_c: Color = style.cord
	var dark_c: Color = style.body_dark
	var lit_c: Color = style.body_lit
	var acc_c: Color = style.accent
	var glow_c: Color = style.glow

	for vi in _visible_count:
		var i := _visible_ids[vi]
		last_drawn_count += 1
		var anchor := Vector2(_ax[i], _ay[i])
		var l := _len[i]
		var ang := _angle[i]
		# Positive angle swings bob to +X (`x = sin(ang)*y`, `y = cos(ang)*y`).
		# In Godot 2D, rotating +Y downward vector by `-ang` yields `(sin(ang), cos(ang))`.
		var mid_ang := ang * 0.62
		var mid_pt := anchor + Vector2(sin(mid_ang) * l * 0.52, cos(mid_ang) * l * 0.52)
		var bob_pt := anchor + Vector2(sin(ang) * l, cos(ang) * l)

		# Ceiling iron/stone bracket ring.
		draw_circle(anchor, 2.6, ink)
		draw_circle(anchor, 1.5, cord_c)

		match prop_kind_id:
			PROP_MOSS_BELL_CORD:
				# Braided moss-wrapped cord + bronze sanctuary hand-bell & crimson thread tassel.
				draw_line(anchor, mid_pt, cord_c, 2.1)
				draw_line(mid_pt, bob_pt, cord_c, 1.8)
				draw_circle(mid_pt, 2.0, Color(0.32, 0.52, 0.30, 0.88))
				draw_set_transform(bob_pt, -ang, Vector2.ONE)
				_draw_quad(Vector2(-3.2, -1.0), Vector2(3.2, -1.0), Vector2(5.6, 8.2), Vector2(-5.6, 8.2), dark_c)
				_draw_tri(Vector2(-2.2, -0.5), Vector2(1.8, -0.5), Vector2(3.8, 7.6), lit_c)
				draw_line(Vector2(-5.8, 8.2), Vector2(5.8, 8.2), ink, 1.3)
				draw_circle(Vector2(0.0, 9.2), 1.5, lit_c)
				draw_line(Vector2(0.0, 10.2), Vector2(sin(-ang * 0.4) * 2.5, 16.5), acc_c, 1.5)
			PROP_FOUNDRY_HOIST_CHAIN:
				# Riveted iron chain links + copper shackle & hoist hook.
				var segs := 5
				var prev := anchor
				for s in range(1, segs + 1):
					var t := float(s) / float(segs)
					var sa := ang * lerpf(0.35, 1.0, t)
					var nxt := anchor + Vector2(sin(sa) * l * t, cos(sa) * l * t)
					draw_line(prev, nxt, ink, 2.8 if (s % 2 == 1) else 1.8)
					draw_line(prev, nxt, cord_c, 1.6 if (s % 2 == 1) else 1.0)
					prev = nxt
				draw_set_transform(bob_pt, -ang, Vector2.ONE)
				_draw_quad(Vector2(-4.2, -1.5), Vector2(4.2, -1.5), Vector2(3.4, 5.2), Vector2(-3.4, 5.2), dark_c)
				draw_circle(Vector2(-2.0, 1.8), 0.9, lit_c)
				draw_circle(Vector2(2.0, 1.8), 0.9, lit_c)
				draw_arc(Vector2(0.0, 8.5), 3.6, 0.2, PI * 1.35, 10, cord_c, 1.8)
				draw_circle(Vector2(0.8, 12.2), 1.1, acc_c)
			PROP_ARCHIVE_SCROLL_LAMP:
				# Slender brass suspension rod + hexagonal vellum scroll-lamp & parchment slip.
				draw_line(anchor, mid_pt, cord_c, 1.5)
				draw_line(mid_pt, bob_pt, cord_c, 1.4)
				draw_set_transform(bob_pt, -ang, Vector2.ONE)
				draw_circle(Vector2(0.0, 6.2), 8.5, glow_c)
				_draw_tri(Vector2(0.0, -1.5), Vector2(5.4, 2.4), Vector2(-5.4, 2.4), dark_c)
				_draw_quad(Vector2(-4.4, 2.4), Vector2(4.4, 2.4), Vector2(3.6, 10.6), Vector2(-3.6, 10.6), lit_c)
				draw_line(Vector2(-4.4, 2.4), Vector2(-3.6, 10.6), ink, 1.1)
				draw_line(Vector2(4.4, 2.4), Vector2(3.6, 10.6), ink, 1.1)
				draw_circle(Vector2(0.0, 6.4), 1.8, acc_c)
				_draw_quad(Vector2(-1.4, 11.2), Vector2(1.4, 11.2), Vector2(1.8, 17.4), Vector2(-1.0, 17.0), lit_c)
			PROP_GREENHOUSE_VINE_POD:
				# Ribbed trailing vine stem + paired sprout leaves + luminous amber seed-pod.
				draw_line(anchor, mid_pt, cord_c, 2.2)
				draw_line(mid_pt, bob_pt, dark_c, 1.7)
				_draw_tri(mid_pt, mid_pt + Vector2(-6.5, -1.5), mid_pt + Vector2(-2.2, 3.2), lit_c)
				_draw_tri(mid_pt, mid_pt + Vector2(6.2, 1.0), mid_pt + Vector2(2.0, 4.4), dark_c)
				draw_set_transform(bob_pt, -ang, Vector2.ONE)
				draw_circle(Vector2(0.0, 5.2), 7.2, glow_c)
				_draw_quad(Vector2(0.0, -1.0), Vector2(4.2, 4.5), Vector2(0.0, 11.4), Vector2(-4.2, 4.5), dark_c)
				_draw_quad(Vector2(0.0, 1.2), Vector2(2.4, 4.8), Vector2(0.0, 9.2), Vector2(-2.4, 4.8), acc_c)
			PROP_OBSIDIAN_WIND_BRAZIER:
				# Spiked basalt-iron chain + blackened wrought-iron thurible glowing with coals.
				draw_line(anchor, mid_pt, ink, 2.3)
				draw_line(mid_pt, bob_pt, cord_c, 1.9)
				draw_set_transform(bob_pt, -ang, Vector2.ONE)
				draw_circle(Vector2(0.0, 5.8), 8.8, glow_c)
				_draw_quad(Vector2(-6.4, 2.5), Vector2(6.4, 2.5), Vector2(4.2, 9.5), Vector2(-4.2, 9.5), dark_c)
				_draw_tri(Vector2(-4.2, 9.5), Vector2(4.2, 9.5), Vector2(0.0, 13.4), ink)
				draw_line(Vector2(-3.8, 5.2), Vector2(3.8, 5.2), acc_c, 1.8)
				draw_circle(Vector2(-1.6, 3.4), 1.3, acc_c)
				draw_circle(Vector2(1.8, 3.6), 1.1, acc_c)
			_:
				# Golden pendulum wire + clockwork astrolabe ring & crimson tail needle.
				draw_line(anchor, bob_pt, cord_c, 1.2)
				draw_set_transform(bob_pt, -ang, Vector2.ONE)
				draw_circle(Vector2(0.0, 5.5), 7.0, glow_c)
				draw_arc(Vector2(0.0, 5.2), 4.8, 0.0, TAU, 16, lit_c, 1.5)
				_draw_quad(Vector2(0.0, 0.4), Vector2(2.8, 5.2), Vector2(0.0, 10.2), Vector2(-2.8, 5.2), dark_c)
				draw_circle(Vector2(0.0, 5.2), 1.5, lit_c)
				draw_line(Vector2(0.0, 10.2), Vector2(0.0, 16.2), acc_c, 1.4)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
