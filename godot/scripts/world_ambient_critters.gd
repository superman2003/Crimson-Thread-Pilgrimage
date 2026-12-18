extends Node2D
## Six-biome non-hostile background micro-fauna (Silksong living world benchmark).
## Deterministically places 10..18 hand-crafted vector/ink species silhouettes per
## region on safe non-boss stone tops and sanctuary fringes. Idles peacefully when
## approached softly, startles along smooth cubic Bezier upward trajectories when
## rushed/slashed, and quietly returns only after the player retreats > 680px.
## Strictly zero-collision, zero-particle, zero-Polygon2D, zero-GC, and viewport-culled.

const LEVEL_HOST := preload("res://scripts/level_host.gd")
const DECORATIVE_MOTION := preload("res://scripts/decorative_motion.gd")

const NODE_NAME := "WorldAmbientCritters"
const VIEWPORT_MARGIN := 240.0
const CAVE_GRID := 256.0
const MIN_CRITTERS := 10
const MAX_CRITTERS := 18
const STARTLE_RUSH_RADIUS := 165.0
const STARTLE_RUSH_MIN_VX := 150.0
const STARTLE_ACTION_RADIUS := 195.0
const STARTLE_PERSONAL_RADIUS := 42.0
const RETURN_MIN_DISTANCE := 680.0

enum {
	STATE_PERCHED = 0,
	STATE_FLYING = 1,
	STATE_AWAY = 2,
}

enum {
	SPECIES_MOSS_FLUTTER_MOTH = 0,
	SPECIES_COPPER_SPARK_BEETLE = 1,
	SPECIES_PARCHMENT_PAPER_MOTH = 2,
	SPECIES_LUMINOUS_POLLEN_SPRITE = 3,
	SPECIES_ASH_CLIFF_SWIFT = 4,
	SPECIES_CLOCKWORK_FILIGREE_FLY = 5,
}

const SPECIES_PROFILES := {
	"moss_cavern": {
		"species_id": SPECIES_MOSS_FLUTTER_MOTH,
		"species_name": "moss_flutter_moth",
		"ink": Color(0.04, 0.07, 0.06, 0.94),
		"body": Color(0.16, 0.27, 0.19, 0.96),
		"wing_back": Color(0.28, 0.46, 0.29, 0.92),
		"wing_lit": Color(0.64, 0.80, 0.46, 0.94),
		"accent": Color(0.96, 0.80, 0.42, 0.96),
		"glow": Color(0.62, 0.92, 0.74, 0.30),
		"flight_dur": Vector2(0.92, 1.30),
		"lift": Vector2(150.0, 215.0),
		"span": Vector2(72.0, 138.0),
	},
	"rain_foundry": {
		"species_id": SPECIES_COPPER_SPARK_BEETLE,
		"species_name": "copper_spark_beetle",
		"ink": Color(0.035, 0.05, 0.065, 0.95),
		"body": Color(0.22, 0.17, 0.14, 0.96),
		"wing_back": Color(0.54, 0.36, 0.22, 0.95),
		"wing_lit": Color(0.86, 0.64, 0.38, 0.95),
		"accent": Color(0.74, 0.94, 0.98, 0.92),
		"glow": Color(0.70, 0.90, 0.96, 0.36),
		"flight_dur": Vector2(0.86, 1.18),
		"lift": Vector2(142.0, 198.0),
		"span": Vector2(96.0, 162.0),
	},
	"salt_archive": {
		"species_id": SPECIES_PARCHMENT_PAPER_MOTH,
		"species_name": "parchment_paper_moth",
		"ink": Color(0.10, 0.08, 0.09, 0.92),
		"body": Color(0.44, 0.38, 0.31, 0.95),
		"wing_back": Color(0.79, 0.73, 0.62, 0.94),
		"wing_lit": Color(0.96, 0.93, 0.84, 0.96),
		"accent": Color(0.76, 0.26, 0.30, 0.92),
		"glow": Color(0.96, 0.88, 0.68, 0.28),
		"flight_dur": Vector2(0.88, 1.24),
		"lift": Vector2(160.0, 226.0),
		"span": Vector2(82.0, 148.0),
	},
	"string_greenhouse": {
		"species_id": SPECIES_LUMINOUS_POLLEN_SPRITE,
		"species_name": "luminous_pollen_sprite",
		"ink": Color(0.06, 0.10, 0.07, 0.90),
		"body": Color(0.96, 0.78, 0.36, 0.96),
		"wing_back": Color(0.68, 0.88, 0.56, 0.56),
		"wing_lit": Color(0.92, 0.99, 0.78, 0.68),
		"accent": Color(1.00, 0.92, 0.58, 0.98),
		"glow": Color(0.98, 0.84, 0.42, 0.36),
		"flight_dur": Vector2(0.96, 1.34),
		"lift": Vector2(154.0, 220.0),
		"span": Vector2(78.0, 144.0),
	},
	"obsidian_pilgrim": {
		"species_id": SPECIES_ASH_CLIFF_SWIFT,
		"species_name": "ash_cliff_swift",
		"ink": Color(0.03, 0.025, 0.04, 0.96),
		"body": Color(0.11, 0.10, 0.14, 0.97),
		"wing_back": Color(0.19, 0.17, 0.24, 0.96),
		"wing_lit": Color(0.36, 0.31, 0.40, 0.94),
		"accent": Color(0.97, 0.89, 0.76, 0.96),
		"glow": Color(0.96, 0.54, 0.28, 0.28),
		"flight_dur": Vector2(0.85, 1.15),
		"lift": Vector2(168.0, 238.0),
		"span": Vector2(124.0, 196.0),
	},
	"silent_crown": {
		"species_id": SPECIES_CLOCKWORK_FILIGREE_FLY,
		"species_name": "clockwork_filigree_fly",
		"ink": Color(0.04, 0.05, 0.08, 0.95),
		"body": Color(0.76, 0.64, 0.38, 0.96),
		"wing_back": Color(0.66, 0.70, 0.80, 0.68),
		"wing_lit": Color(0.91, 0.94, 0.99, 0.82),
		"accent": Color(0.96, 0.84, 0.50, 0.96),
		"glow": Color(0.86, 0.90, 0.99, 0.30),
		"flight_dur": Vector2(0.86, 1.20),
		"lift": Vector2(162.0, 228.0),
		"span": Vector2(106.0, 174.0),
	},
}

var theme_id: String = "moss_cavern"
var region_id: String = ""
var species_id: int = SPECIES_MOSS_FLUTTER_MOTH
var species_name: String = "moss_flutter_moth"
var profile: Dictionary = SPECIES_PROFILES["moss_cavern"]
var elapsed: float = 0.0
var critter_count: int = 0
var startle_event_count: int = 0
var return_event_count: int = 0
var last_drawn_count: int = 0
var redraw_request_count: int = 0

var _motion := DECORATIVE_MOTION.new()
var _motion_bounds: Array[Rect2] = []
var _content_bounds: Rect2 = Rect2()
var _has_explicit_view: bool = false
var _explicit_view_rect: Rect2 = Rect2()
var _cur_view_rect: Rect2 = Rect2()
var _has_view_rect: bool = false
var _has_visibility_pass: bool = false
var _motion_settled_zero: bool = false

# Pre-allocated fixed SoA pools (zero per-frame heap allocations).
var _px := PackedFloat32Array()
var _py := PackedFloat32Array()
var _cur_x := PackedFloat32Array()
var _cur_y := PackedFloat32Array()
var _c1x := PackedFloat32Array()
var _c1y := PackedFloat32Array()
var _c2x := PackedFloat32Array()
var _c2y := PackedFloat32Array()
var _p3x := PackedFloat32Array()
var _p3y := PackedFloat32Array()
var _flight_age := PackedFloat32Array()
var _flight_dur := PackedFloat32Array()
var _flight_seed := PackedFloat32Array()
var _alpha := PackedFloat32Array()
var _scale := PackedFloat32Array()
var _facing := PackedFloat32Array()
var _phase := PackedFloat32Array()
var _idle_ox := PackedFloat32Array()
var _idle_oy := PackedFloat32Array()
var _wing_open := PackedFloat32Array()
var _body_tilt := PackedFloat32Array()
var _state := PackedInt32Array()
var _visible_ids := PackedInt32Array()
var _visible_count: int = 0

var _poly3 := PackedVector2Array()
var _poly4 := PackedVector2Array()

var _cave_grid: Dictionary = {}
var _cave_rects: Array[Rect2] = []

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
var _p_has_active_skill: bool = false
var _p_has_facing: bool = false


func _init() -> void:
	name = NODE_NAME
	z_index = -1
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
	z_index = -1
	theme_id = normalize_theme(raw_theme, config)
	profile = SPECIES_PROFILES[theme_id]
	species_id = int(profile.species_id)
	species_name = String(profile.species_name)
	region_id = String(config.get("id", ""))
	elapsed = 0.0
	_motion.elapsed = 0.0
	_motion.redraw_clock = 0.0
	startle_event_count = 0
	return_event_count = 0
	last_drawn_count = 0
	redraw_request_count = 0
	_visible_count = 0
	_has_explicit_view = false
	_has_visibility_pass = false
	_motion_settled_zero = false
	_motion_bounds.clear()
	_content_bounds = Rect2()

	_index_cave_solids(config.get("cave_world", {}).get("solid_rects", []))
	var excluded_rects: Array[Rect2] = []
	var excluded_pids: Dictionary = {}
	_collect_excluded_zones(config, excluded_rects, excluded_pids)

	var shrine_points: Array[Vector2] = []
	var npc_points: Array[Vector2] = []
	for sp in config.get("save_points", []):
		if sp is Dictionary and sp.get("position") is Array and (sp.position as Array).size() >= 2:
			shrine_points.append(Vector2(float(sp.position[0]), float(sp.position[1])))
	for npc in config.get("npcs", []):
		if npc is Dictionary and npc.get("position") is Array and (npc.position as Array).size() >= 2:
			npc_points.append(Vector2(float(npc.position[0]), float(npc.position[1])))

	var spans: Array[Dictionary] = []
	var total_span_width := 0.0
	for plat in config.get("platforms", []):
		if not (plat is Dictionary):
			continue
		var pid := String(plat.get("id", ""))
		var pid_low := pid.to_lower()
		if excluded_pids.has(pid):
			continue
		var role := String(plat.get("collision_role", "floor")).to_lower()
		if role in ["one_way", "ceiling", "wall", "decorative", "no_collision", "ungrippable_wall"]:
			continue
		var mat := String(plat.get("material", "moss_stone")).to_lower()
		if _is_excluded_surface_token(pid_low, mat):
			continue
		var r_arr: Variant = plat.get("rect", [])
		if not (r_arr is Array) or r_arr.size() < 4:
			continue
		var rw := float(r_arr[2])
		var rh := float(r_arr[3])
		if rw < 64.0 or rh < 10.0 or rh > 260.0:
			continue
		var inset := minf(18.0, rw * 0.16)
		var x0 := float(r_arr[0]) + inset
		var x1 := float(r_arr[0]) + rw - inset
		if x1 > x0 + 16.0:
			spans.append({"a": Vector2(x0, float(r_arr[1])), "b": Vector2(x1, float(r_arr[1]))})
			total_span_width += (x1 - x0)

	for form in config.get("terrain", []):
		if not (form is Dictionary):
			continue
		if String(form.get("kind", "ground")).to_lower() == "bridge":
			continue
		var surface: Variant = form.get("surface", [])
		if not (surface is Array) or surface.size() < 2:
			continue
		for i in range(surface.size() - 1):
			var a := Vector2(float(surface[i][0]), float(surface[i][1]))
			var b := Vector2(float(surface[i + 1][0]), float(surface[i + 1][1]))
			var dx := b.x - a.x
			if dx < 72.0 or absf((b.y - a.y) / dx) > 0.30:
				continue
			var inset := minf(20.0, dx * 0.15)
			var sa := a.lerp(b, inset / dx)
			var sb := a.lerp(b, 1.0 - inset / dx)
			spans.append({"a": sa, "b": sb})
			total_span_width += (sb.x - sa.x)

	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s|%s|ambient_critters_r10" % [theme_id, region_id])

	var base_step := clampf(total_span_width / 36.0, 26.0, 96.0)
	var sanctuary_cands: Array[Vector2] = []
	var regular_cands: Array[Vector2] = []

	var world_meta: Variant = config.get("world", {})
	var has_world_box := false
	var world_box := Rect2()
	if world_meta is Dictionary:
		var ww := float((world_meta as Dictionary).get("width", 0.0))
		var wh := float((world_meta as Dictionary).get("height", 0.0))
		if ww > 240.0 and wh > 240.0:
			has_world_box = true
			world_box = Rect2(96.0, 64.0, ww - 192.0, wh - 128.0)

	for span in spans:
		var a: Vector2 = span.a
		var b: Vector2 = span.b
		var seg_len := b.x - a.x
		var cursor := rng.randf_range(4.0, minf(22.0, seg_len * 0.35))
		while cursor <= seg_len - 4.0:
			var t := clampf(cursor / maxf(seg_len, 1.0), 0.0, 1.0)
			var pt := a.lerp(b, t)
			if (not has_world_box or world_box.has_point(pt)) and _is_safe_perch(pt, excluded_rects, shrine_points, npc_points):
				if _is_sanctuary_fringe(pt, shrine_points):
					sanctuary_cands.append(pt)
				else:
					regular_cands.append(pt)
			cursor += base_step * rng.randf_range(0.78, 1.24)

	sanctuary_cands.sort_custom(func(u: Vector2, v: Vector2) -> bool: return u.x < v.x if not is_equal_approx(u.x, v.x) else u.y < v.y)
	regular_cands.sort_custom(func(u: Vector2, v: Vector2) -> bool: return u.x < v.x if not is_equal_approx(u.x, v.x) else u.y < v.y)

	var min_sep := 24.0 if (sanctuary_cands.size() + regular_cands.size()) < 28 else 52.0
	var chosen: Array[Vector2] = []
	var sanct_quota := mini(4, sanctuary_cands.size())
	if sanct_quota > 0:
		for s_idx in sanct_quota:
			var pick_i := int((s_idx * sanctuary_cands.size() + (sanctuary_cands.size() >> 1)) / sanct_quota)
			var cand := sanctuary_cands[pick_i]
			if _far_from_all(cand, chosen, min_sep):
				chosen.append(cand)

	var combined_pool: Array[Vector2] = []
	for pt in regular_cands:
		if _far_from_all(pt, chosen, min_sep):
			combined_pool.append(pt)
	for pt in sanctuary_cands:
		if _far_from_all(pt, chosen, min_sep) and _far_from_all(pt, combined_pool, min_sep):
			combined_pool.append(pt)
	combined_pool.sort_custom(func(u: Vector2, v: Vector2) -> bool: return u.x < v.x if not is_equal_approx(u.x, v.x) else u.y < v.y)

	var spaced_pool: Array[Vector2] = []
	for pt in combined_pool:
		if _far_from_all(pt, spaced_pool, min_sep):
			spaced_pool.append(pt)

	var total_avail := chosen.size() + spaced_pool.size()
	var target_total := 0
	if total_avail > 0:
		target_total = mini(total_avail, clampi(12 + int(total_avail / 12), MIN_CRITTERS, MAX_CRITTERS))
	var rem := maxi(0, target_total - chosen.size())
	if rem > 0 and not spaced_pool.is_empty():
		for r_i in rem:
			var idx := r_i if rem >= spaced_pool.size() else int((r_i * spaced_pool.size() + (spaced_pool.size() >> 1)) / rem)
			chosen.append(spaced_pool[idx])

	chosen.sort_custom(func(u: Vector2, v: Vector2) -> bool: return u.x < v.x if not is_equal_approx(u.x, v.x) else u.y < v.y)

	critter_count = chosen.size()
	_px.resize(critter_count)
	_py.resize(critter_count)
	_cur_x.resize(critter_count)
	_cur_y.resize(critter_count)
	_c1x.resize(critter_count)
	_c1y.resize(critter_count)
	_c2x.resize(critter_count)
	_c2y.resize(critter_count)
	_p3x.resize(critter_count)
	_p3y.resize(critter_count)
	_flight_age.resize(critter_count)
	_flight_dur.resize(critter_count)
	_flight_seed.resize(critter_count)
	_alpha.resize(critter_count)
	_scale.resize(critter_count)
	_facing.resize(critter_count)
	_phase.resize(critter_count)
	_idle_ox.resize(critter_count)
	_idle_oy.resize(critter_count)
	_wing_open.resize(critter_count)
	_body_tilt.resize(critter_count)
	_state.resize(critter_count)
	_visible_ids.resize(critter_count)
	_visible_count = 0

	var dur_range: Vector2 = profile.flight_dur
	for i in critter_count:
		var pt := chosen[i]
		_px[i] = pt.x
		_py[i] = pt.y
		_cur_x[i] = pt.x
		_cur_y[i] = pt.y
		_c1x[i] = pt.x
		_c1y[i] = pt.y
		_c2x[i] = pt.x
		_c2y[i] = pt.y
		_p3x[i] = pt.x
		_p3y[i] = pt.y
		_flight_age[i] = 0.0
		_flight_dur[i] = rng.randf_range(dur_range.x, dur_range.y)
		_flight_seed[i] = rng.randf()
		_alpha[i] = 1.0
		_scale[i] = rng.randf_range(0.88, 1.18)
		_facing[i] = -1.0 if rng.randf() < 0.5 else 1.0
		_phase[i] = rng.randf_range(0.0, TAU)
		_idle_ox[i] = 0.0
		_idle_oy[i] = 0.0
		_wing_open[i] = 0.0
		_body_tilt[i] = 0.0
		_state[i] = STATE_PERCHED
		var cbox := Rect2(pt.x - 220.0, pt.y - 260.0, 440.0, 290.0)
		_motion_bounds.append(cbox)
		_content_bounds = _content_bounds.merge(cbox) if _content_bounds.has_area() else cbox

	_apply_custom_cull_rect()
	queue_redraw()


func _collect_excluded_zones(config: Dictionary, out_rects: Array[Rect2], out_pids: Dictionary) -> void:
	var boss: Variant = config.get("boss", {})
	if boss is Dictionary and not (boss as Dictionary).is_empty():
		var bd := boss as Dictionary
		var bpid := String(bd.get("platform_id", ""))
		if not bpid.is_empty():
			out_pids[bpid] = true
		var bpos := Vector2.ZERO
		var has_bpos := false
		if bd.get("position") is Array and (bd.position as Array).size() >= 2:
			bpos = Vector2(float(bd.position[0]), float(bd.position[1]))
			has_bpos = true
			out_rects.append(Rect2(bpos.x - 420.0, bpos.y - 340.0, 840.0, 500.0))
		if bd.has("arena_min_x") and bd.has("arena_max_x"):
			var ax0 := float(bd.get("arena_min_x", 0.0)) - 72.0
			var ax1 := float(bd.get("arena_max_x", 0.0)) + 72.0
			if ax1 > ax0:
				var ay0 := (bpos.y - 380.0) if has_bpos else -10000.0
				var ah := 540.0 if has_bpos else 30000.0
				out_rects.append(Rect2(ax0, ay0, ax1 - ax0, ah))
		if bd.get("lock_rect") is Array and (bd.lock_rect as Array).size() >= 4:
			var lr: Array = bd.lock_rect
			out_rects.append(Rect2(float(lr[0]), float(lr[1]), float(lr[2]), float(lr[3])).grow(48.0))

	for room in config.get("map_rooms", []):
		if not (room is Dictionary):
			continue
		var rd := room as Dictionary
		var rid := String(rd.get("id", "")).to_lower()
		var rkind := String(rd.get("kind", "")).to_lower()
		var rarch := String(rd.get("archetype", "")).to_lower()
		var is_boss_or_trial := false
		for tok in ["boss", "trial", "arena", "gauntlet", "throne", "mantis_court", "fracture_dome", "rust_crown_hall", "mirror_pool"]:
			if rid == tok or rkind.contains(tok) or rarch.contains(tok) or rid.contains("boss") or rid.contains("trial"):
				is_boss_or_trial = true
				break
		if is_boss_or_trial and rd.get("layout_rect") is Array and (rd.layout_rect as Array).size() >= 4:
			var lr: Array = rd.layout_rect
			out_rects.append(Rect2(float(lr[0]), float(lr[1]), float(lr[2]), float(lr[3])).grow(16.0))

	for key in ["hazards", "traps"]:
		for hz in config.get(key, []):
			if hz is Dictionary and (hz as Dictionary).get("rect") is Array and ((hz as Dictionary).rect as Array).size() >= 4:
				var hr: Array = (hz as Dictionary).rect
				out_rects.append(Rect2(float(hr[0]), float(hr[1]), float(hr[2]), float(hr[3])).grow(96.0))


func _is_excluded_surface_token(pid_low: String, mat_low: String) -> bool:
	for tok in ["wall", "gate", "ceiling", "roof", "blocker", "seal", "boss", "lock", "spike", "hazard"]:
		if pid_low.contains(tok) or mat_low.contains(tok):
			return true
	return false


func _is_safe_perch(pt: Vector2, excluded_rects: Array[Rect2], shrines: Array[Vector2], npcs: Array[Vector2]) -> bool:
	for r in excluded_rects:
		if r.has_point(pt):
			return false
	if _is_buried_in_cave(pt + Vector2(0.0, -8.0)) or _is_buried_in_cave(pt + Vector2(0.0, -48.0)):
		return false
	for sp in shrines:
		if pt.distance_squared_to(sp) < 34.0 * 34.0:
			return false
	for npc in npcs:
		if pt.distance_squared_to(npc) < 44.0 * 44.0:
			return false
	return true


func _is_sanctuary_fringe(pt: Vector2, shrines: Array[Vector2]) -> bool:
	for sp in shrines:
		var dsq := pt.distance_squared_to(sp)
		if dsq >= 38.0 * 38.0 and dsq <= 165.0 * 165.0:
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


func critter_perch_position(index: int) -> Vector2:
	if index < 0 or index >= critter_count:
		return Vector2.ZERO
	return Vector2(_px[index], _py[index])


func critter_current_position(index: int) -> Vector2:
	if index < 0 or index >= critter_count:
		return Vector2.ZERO
	return Vector2(_cur_x[index] + _idle_ox[index], _cur_y[index] + _idle_oy[index])


func critter_state(index: int) -> int:
	if index < 0 or index >= critter_count:
		return STATE_AWAY
	return _state[index]


func perched_count() -> int:
	var n := 0
	for i in critter_count:
		if _state[i] == STATE_PERCHED:
			n += 1
	return n


func flying_count() -> int:
	var n := 0
	for i in critter_count:
		if _state[i] == STATE_FLYING:
			n += 1
	return n


func away_count() -> int:
	var n := 0
	for i in critter_count:
		if _state[i] == STATE_AWAY:
			n += 1
	return n


func max_residual_motion() -> float:
	var peak := 0.0
	for i in critter_count:
		peak = maxf(peak, absf(_idle_ox[i]) + absf(_idle_oy[i]) + absf(_wing_open[i]) + absf(_body_tilt[i]))
		if _state[i] == STATE_FLYING:
			peak = maxf(peak, 1.0)
	return peak


func visible_critter_count() -> int:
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


func startle_critter(index: int, away_from_x: float) -> bool:
	if not DECORATIVE_MOTION.enabled or index < 0 or index >= critter_count:
		return false
	if _state[index] != STATE_PERCHED:
		return false
	var p0 := Vector2(_px[index], _py[index])
	var dx := p0.x - away_from_x
	var dir_x := (1.0 if dx >= 0.0 else -1.0) if absf(dx) > 2.0 else _facing[index]
	var seed_v := _flight_seed[index]
	var lift_r: Vector2 = profile.lift
	var span_r: Vector2 = profile.span
	var total_lift := lerpf(lift_r.x, lift_r.y, seed_v)
	var total_span := lerpf(span_r.x, span_r.y, fposmod(seed_v * 3.17 + 0.23, 1.0))
	var c1 := p0 + Vector2(dir_x * total_span * 0.22, -total_lift * 0.36)
	var c2 := p0 + Vector2(dir_x * total_span * 0.68, -total_lift * 0.82)
	var p3 := p0 + Vector2(dir_x * total_span, -total_lift)
	if species_id == SPECIES_COPPER_SPARK_BEETLE:
		# Scuttle-hop outward first before buzzing steeply into Foundry mist.
		c1 = p0 + Vector2(dir_x * total_span * 0.42, -total_lift * 0.12)
	elif species_id == SPECIES_ASH_CLIFF_SWIFT:
		# Low skim launch, then sharp banking climb into the wind.
		c1 = p0 + Vector2(dir_x * total_span * 0.48, -total_lift * 0.18)
		c2 = p0 + Vector2(dir_x * total_span * 0.85, -total_lift * 0.68)
	elif species_id == SPECIES_CLOCKWORK_FILIGREE_FLY:
		# Crisp 45-degree clockwork vector zip.
		c1 = p0 + Vector2(dir_x * total_span * 0.34, -total_lift * 0.34)
		c2 = p0 + Vector2(dir_x * total_span * 0.67, -total_lift * 0.67)
	_c1x[index] = c1.x
	_c1y[index] = c1.y
	_c2x[index] = c2.x
	_c2y[index] = c2.y
	_p3x[index] = p3.x
	_p3y[index] = p3.y
	_facing[index] = dir_x
	_flight_age[index] = 0.0
	_idle_ox[index] = 0.0
	_idle_oy[index] = 0.0
	_state[index] = STATE_FLYING
	startle_event_count += 1
	return true


func _process(delta: float) -> void:
	if not is_finite(delta) or delta <= 0.0 or not is_inside_tree() or not is_visible_in_tree():
		return
	var host := LEVEL_HOST.of(self)
	if is_instance_valid(host) and LEVEL_HOST.container(host) != null and not LEVEL_HOST.owns(host, self):
		return
	if critter_count <= 0:
		return
	if not DECORATIVE_MOTION.enabled:
		if not _motion_settled_zero:
			_settle_zero_pose()
		elif _populate_visibility():
			_request_redraw()
		return
	if _host_paused(host):
		return

	_motion_settled_zero = false
	var dt := minf(delta, 0.1)
	_sample_player_startle_and_return(host)

	var can_advance := _has_explicit_view or _motion.active(self, _motion_bounds)
	if not can_advance:
		# Still finish any already-fleeing offscreen critter decay without advancing decorative elapsed clock.
		_step_offscreen_flights_only(dt)
		if _populate_visibility():
			_request_redraw()
		return

	var stepped_30hz := _motion.step(self, dt, _motion_bounds)
	elapsed = _motion.elapsed
	var any_flying := _step_critters(dt)
	var vis_changed := _populate_visibility()
	if vis_changed or ((stepped_30hz or any_flying) and _visible_count > 0):
		_request_redraw()


func _settle_zero_pose() -> void:
	_motion_settled_zero = true
	_motion.redraw_clock = 0.0
	for i in critter_count:
		_idle_ox[i] = 0.0
		_idle_oy[i] = 0.0
		_wing_open[i] = 0.0
		_body_tilt[i] = 0.0
		if _state[i] == STATE_FLYING:
			_state[i] = STATE_PERCHED
			_cur_x[i] = _px[i]
			_cur_y[i] = _py[i]
			_flight_age[i] = 0.0
			_alpha[i] = 1.0
	_populate_visibility()
	_request_redraw()


func _step_offscreen_flights_only(dt: float) -> void:
	for i in critter_count:
		if _state[i] != STATE_FLYING:
			continue
		var age := _flight_age[i] + dt
		var dur := maxf(_flight_dur[i], 0.1)
		if age >= dur:
			_state[i] = STATE_AWAY
			_flight_age[i] = dur
			_alpha[i] = 0.0
		else:
			_flight_age[i] = age


func _sample_player_startle_and_return(host: Node) -> void:
	if not is_instance_valid(host) or not _host_has_player:
		return
	var player_var: Variant = host.get("player")
	if not (player_var is Node2D) or not is_instance_valid(player_var) or not (player_var as Node2D).is_visible_in_tree():
		return
	var player := player_var as Node2D
	_cache_player_caps(player)
	if _p_has_hp and float(player.get("hp")) <= 0.0:
		return
	var p_global := player.global_position
	if not p_global.is_finite():
		return
	var p_local := to_local(p_global)
	var p_body := p_local + Vector2(0.0, -28.0)

	var vel := Vector2.ZERO
	if _p_has_velocity:
		var rv: Variant = player.get("velocity")
		if rv is Vector2:
			vel = rv
	var dash_t := float(player.get("dash_timer")) if _p_has_dash and player.get("dash_timer") != null else 0.0
	var sprinting := (_p_has_sprint and bool(player.get("hold_sprinting"))) or (_p_has_swift and bool(player.get("swift_stepping")))
	var attack_t := float(player.get("attack_timer")) if _p_has_attack and player.get("attack_timer") != null else 0.0
	var has_skill := false
	if _p_has_active_skill:
		var sk: Variant = player.get("active_skill")
		has_skill = sk is Dictionary and not (sk as Dictionary).is_empty()

	var rushing := absf(vel.x) > STARTLE_RUSH_MIN_VX or absf(vel.y) > 230.0 or dash_t > 0.0 or sprinting
	var slashing_or_casting := attack_t > 0.0 or has_skill
	var walking_overlap := vel.length_squared() > 35.0 * 35.0

	var rush_sq := STARTLE_RUSH_RADIUS * STARTLE_RUSH_RADIUS
	var action_sq := STARTLE_ACTION_RADIUS * STARTLE_ACTION_RADIUS
	var personal_sq := STARTLE_PERSONAL_RADIUS * STARTLE_PERSONAL_RADIUS
	var return_sq := RETURN_MIN_DISTANCE * RETURN_MIN_DISTANCE

	for i in critter_count:
		var perch := Vector2(_px[i], _py[i])
		var st := _state[i]
		if st == STATE_PERCHED:
			var d_feet_sq := perch.distance_squared_to(p_local)
			var d_body_sq := perch.distance_squared_to(p_body)
			var d_sq := minf(d_feet_sq, d_body_sq)
			if (slashing_or_casting and d_sq <= action_sq) or (rushing and d_sq <= rush_sq) or (walking_overlap and d_sq <= personal_sq):
				startle_critter(i, p_local.x)
		elif st == STATE_AWAY:
			var d_ret_sq := perch.distance_squared_to(p_local)
			if d_ret_sq > return_sq:
				_state[i] = STATE_PERCHED
				_cur_x[i] = _px[i]
				_cur_y[i] = _py[i]
				_flight_age[i] = 0.0
				_alpha[i] = 1.0
				_idle_ox[i] = 0.0
				_idle_oy[i] = 0.0
				_wing_open[i] = 0.0
				_body_tilt[i] = 0.0
				return_event_count += 1


func _step_critters(dt: float) -> bool:
	var any_flying := false
	for i in critter_count:
		var st := _state[i]
		if st == STATE_PERCHED:
			_cur_x[i] = _px[i]
			_cur_y[i] = _py[i]
			_alpha[i] = 1.0
			_step_idle_habit(i)
		elif st == STATE_FLYING:
			any_flying = true
			var age := _flight_age[i] + dt
			var dur := maxf(_flight_dur[i], 0.1)
			if age >= dur:
				_state[i] = STATE_AWAY
				_flight_age[i] = dur
				_alpha[i] = 0.0
				_idle_ox[i] = 0.0
				_idle_oy[i] = 0.0
				_wing_open[i] = 0.0
				_body_tilt[i] = 0.0
				continue
			_flight_age[i] = age
			var u := clampf(age / dur, 0.0, 1.0)
			var pos := _eval_bezier_flight(i, u)
			var prev_pos := Vector2(_cur_x[i], _cur_y[i])
			_cur_x[i] = pos.x
			_cur_y[i] = pos.y
			_idle_ox[i] = 0.0
			_idle_oy[i] = 0.0
			_alpha[i] = 1.0 - smoothstep(0.40, 1.0, u)
			_wing_open[i] = sin(age * 42.0 + _phase[i])
			var vel_dir := pos - prev_pos
			if vel_dir.length_squared() > 0.04:
				_body_tilt[i] = clampf(vel_dir.y / maxf(absf(vel_dir.x), 8.0) * 0.32, -0.65, 0.35)
	return any_flying


func _step_idle_habit(i: int) -> void:
	var ph := _phase[i]
	var dir := _facing[i]
	match species_id:
		SPECIES_MOSS_FLUTTER_MOTH:
			# Gentle leaf-wing breath + subtle antenna sway.
			_idle_ox[i] = 0.0
			_idle_oy[i] = 0.0
			_wing_open[i] = 0.18 + 0.16 * sin(elapsed * 1.65 + ph)
			_body_tilt[i] = 0.03 * sin(elapsed * 0.95 + ph)
		SPECIES_COPPER_SPARK_BEETLE:
			# Short pause-and-scuttle gait along wet bronze/stone rim.
			var cyc := fposmod(elapsed * 0.72 + ph, TAU)
			var scuttle := smoothstep(0.4, 1.5, cyc) - smoothstep(3.4, 4.5, cyc)
			_idle_ox[i] = (scuttle - 0.5) * 6.0 * dir
			_idle_oy[i] = -absf(sin(elapsed * 9.0 + ph)) * (0.7 if (cyc > 0.4 and cyc < 1.5) or (cyc > 3.4 and cyc < 4.5) else 0.0)
			_wing_open[i] = 0.06 * maxf(0.0, sin(elapsed * 1.3 + ph * 1.7))
			_body_tilt[i] = 0.0
		SPECIES_PARCHMENT_PAPER_MOTH:
			# Crisp origami calligraphy-fold micro-tilt.
			_idle_ox[i] = 0.0
			_idle_oy[i] = 0.0
			_wing_open[i] = 0.14 + 0.20 * pow(maxf(0.0, sin(elapsed * 1.35 + ph)), 3.0)
			_body_tilt[i] = 0.05 * sin(elapsed * 1.1 + ph)
		SPECIES_LUMINOUS_POLLEN_SPRITE:
			# Floating bioluminescent bob 3..7px above greenhouse moss.
			_idle_ox[i] = sin(elapsed * 1.45 + ph) * 2.4
			_idle_oy[i] = -4.6 - sin(elapsed * 2.55 + ph) * 2.2
			_wing_open[i] = 0.45 + 0.35 * sin(elapsed * 7.5 + ph)
			_body_tilt[i] = 0.08 * cos(elapsed * 1.45 + ph)
		SPECIES_ASH_CLIFF_SWIFT:
			# Double stone-ledge peck cycle followed by watchful head-up scan.
			var t_mod := fposmod(elapsed + ph, 2.8)
			var peck := 0.0
			if t_mod < 0.16:
				peck = sin((t_mod / 0.16) * PI)
			elif t_mod >= 0.22 and t_mod < 0.38:
				peck = sin(((t_mod - 0.22) / 0.16) * PI)
			_idle_ox[i] = dir * peck * 1.4
			_idle_oy[i] = 0.0
			_wing_open[i] = 0.08 * peck
			_body_tilt[i] = peck * 0.46
		_:
			# Clockwork filigree-fly: quantized 6 Hz escapement hover-tick.
			var q_time := floorf((elapsed + ph) * 6.0) / 6.0
			_idle_ox[i] = sin(q_time * 2.2) * 1.5
			_idle_oy[i] = -2.4 - cos(q_time * 3.4) * 1.2
			_wing_open[i] = 0.28 + 0.24 * sin(q_time * 9.0)
			_body_tilt[i] = 0.06 * sin(q_time * 2.2)


func _eval_bezier_flight(i: int, u: float) -> Vector2:
	var inv := 1.0 - u
	var inv2 := inv * inv
	var u2 := u * u
	var w0 := inv2 * inv
	var w1 := 3.0 * inv2 * u
	var w2 := 3.0 * inv * u2
	var w3 := u2 * u
	var bx := w0 * _px[i] + w1 * _c1x[i] + w2 * _c2x[i] + w3 * _p3x[i]
	var by := w0 * _py[i] + w1 * _c1y[i] + w2 * _c2y[i] + w3 * _p3y[i]
	var dir := _facing[i]
	var ph := _phase[i]
	match species_id:
		SPECIES_MOSS_FLUTTER_MOTH:
			# Erratic fluttering spiral ascent.
			var spiral_env := sin(u * PI) * 15.0
			bx += cos(u * 17.5 + ph) * spiral_env
			by += sin(u * 17.5 + ph) * spiral_env * 0.45
		SPECIES_PARCHMENT_PAPER_MOTH:
			# Blown-page crisp lateral dart gusts.
			bx += sin(u * 13.0 + ph) * 12.0 * (1.0 - u * 0.35)
		SPECIES_LUMINOUS_POLLEN_SPRITE:
			# Sweeping glowing S-arc.
			bx += sin(u * TAU * 1.25 + ph) * 16.0 * dir
		SPECIES_CLOCKWORK_FILIGREE_FLY:
			# Mid-flight angular escapement inflection.
			var jag := triangle_wave(u * 3.0) * 8.0 * (1.0 - u)
			bx += jag * dir
	return Vector2(bx, by)


static func triangle_wave(x: float) -> float:
	return absf(fposmod(x, 2.0) - 1.0) * 2.0 - 1.0


func _compute_local_view_rect() -> bool:
	if _has_explicit_view:
		_cur_view_rect = _explicit_view_rect
		_has_view_rect = true
		return true
	if not is_inside_tree():
		_has_view_rect = false
		return false
	var vp := get_viewport()
	if vp == null:
		_has_view_rect = false
		return false
	var vrect := get_viewport_rect()
	var xform := vp.get_canvas_transform() * global_transform
	if not vrect.has_area() or not xform.is_finite() or absf(xform.determinant()) <= 0.0001:
		_has_view_rect = false
		return false
	var inv := xform.affine_inverse()
	var tl := inv * vrect.position
	var tr := inv * Vector2(vrect.end.x, vrect.position.y)
	var bl := inv * Vector2(vrect.position.x, vrect.end.y)
	var br := inv * vrect.end
	_cur_view_rect = Rect2(tl, Vector2.ZERO).expand(tr).expand(bl).expand(br).grow(VIEWPORT_MARGIN)
	_has_view_rect = true
	return true


func _populate_visibility() -> bool:
	var has_view := _compute_local_view_rect()
	var prev_count := _visible_count
	var changed := not _has_visibility_pass
	var vis_n := 0
	for i in critter_count:
		if _state[i] == STATE_AWAY or _alpha[i] <= 0.015:
			continue
		var pt := Vector2(_cur_x[i] + _idle_ox[i], _cur_y[i] + _idle_oy[i])
		if not has_view or _cur_view_rect.has_point(pt):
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
	_p_has_hp = &"hp" in player
	_p_has_ui_lock = &"ui_input_locked" in player
	_p_has_velocity = &"velocity" in player
	_p_has_dash = &"dash_timer" in player
	_p_has_sprint = &"hold_sprinting" in player
	_p_has_swift = &"swift_stepping" in player
	_p_has_attack = &"attack_timer" in player
	_p_has_active_skill = &"active_skill" in player
	_p_has_facing = &"facing" in player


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


func _with_alpha(col: Color, mult: float) -> Color:
	return Color(col.r, col.g, col.b, col.a * mult)


func _draw() -> void:
	last_drawn_count = 0
	if critter_count <= 0:
		return
	if not _has_visibility_pass:
		_populate_visibility()
	if _visible_count <= 0:
		return

	var ink_base: Color = profile.ink
	var body_base: Color = profile.body
	var w_back_base: Color = profile.wing_back
	var w_lit_base: Color = profile.wing_lit
	var acc_base: Color = profile.accent
	var glow_base: Color = profile.glow

	for vi in _visible_count:
		var i := _visible_ids[vi]
		var a := _alpha[i]
		if a <= 0.015:
			continue
		last_drawn_count += 1
		var center := Vector2(_cur_x[i] + _idle_ox[i], _cur_y[i] + _idle_oy[i])
		var sc := _scale[i]
		var dir := _facing[i]
		var flying := _state[i] == STATE_FLYING
		var flap := _wing_open[i]
		var tilt := _body_tilt[i]

		var ink := _with_alpha(ink_base, a)
		var body_c := _with_alpha(body_base, a)
		var wb_c := _with_alpha(w_back_base, a)
		var wl_c := _with_alpha(w_lit_base, a)
		var acc_c := _with_alpha(acc_base, a)
		var glow_c := _with_alpha(glow_base, a)

		draw_set_transform(center, tilt * dir, Vector2(dir * sc, sc))
		match species_id:
			SPECIES_MOSS_FLUTTER_MOTH:
				# Folded triangular leaf-wings + warm amber antenna dots.
				var lift_y := (-11.0 - flap * 7.5) if flying else (-11.5 - flap * 4.5)
				var spread_x := (-8.5 + flap * 5.0) if flying else (-7.5 - flap * 2.5)
				_draw_tri(Vector2(1.5, -2.0), Vector2(spread_x - 2.5, lift_y + 1.5), Vector2(-3.5, -1.5), wb_c)
				_draw_tri(Vector2(2.5, -2.0), Vector2(spread_x, lift_y), Vector2(-5.0, -2.0), wl_c)
				draw_line(Vector2(1.8, -2.2), Vector2(spread_x * 0.78, lift_y * 0.82), ink, 1.0)
				draw_line(Vector2(-2.5, -1.5), Vector2(3.5, -3.0), body_c, 2.2)
				var ant_a := Vector2(5.4, -7.8 - flap * 1.2)
				var ant_b := Vector2(3.6, -8.6 + flap * 0.8)
				draw_line(Vector2(3.0, -3.2), ant_a, ink, 0.9)
				draw_line(Vector2(2.6, -3.2), ant_b, ink, 0.9)
				draw_circle(ant_a, 1.15, acc_c)
				draw_circle(ant_b, 0.95, acc_c)
			SPECIES_COPPER_SPARK_BEETLE:
				# Burnished domed copper carapace + glinting metallic wing-cases.
				if flying:
					var wing_y := -8.0 - flap * 5.5
					_draw_tri(Vector2(0.0, -3.5), Vector2(-10.5, wing_y), Vector2(-4.0, -1.5), _with_alpha(acc_c, 0.46))
					_draw_tri(Vector2(1.0, -4.0), Vector2(-7.5, -10.0 - absf(flap) * 3.0), Vector2(-5.5, -3.0), wl_c)
				_draw_quad(Vector2(-5.5, -1.5), Vector2(-3.8, -6.2), Vector2(2.8, -6.0), Vector2(4.8, -1.5), wb_c)
				_draw_tri(Vector2(-3.4, -5.8), Vector2(2.2, -5.7), Vector2(0.4, -2.2), wl_c)
				draw_line(Vector2(0.8, -5.8), Vector2(0.8, -1.6), ink, 1.1)
				draw_circle(Vector2(-0.8, -4.6), 1.15, acc_c)
				draw_line(Vector2(-3.5, -1.5), Vector2(-4.6, 0.0), ink, 1.0)
				draw_line(Vector2(0.0, -1.5), Vector2(0.2, 0.0), ink, 1.0)
				draw_line(Vector2(3.2, -1.5), Vector2(4.4, 0.0), ink, 1.0)
			SPECIES_PARCHMENT_PAPER_MOTH:
				# Ivory calligraphy-fold origami wings + crimson seal speck.
				var wing_h := (-12.5 - flap * 6.5) if flying else (-12.0 - flap * 3.5)
				_draw_tri(Vector2(2.0, -1.5), Vector2(-8.5, wing_h + 2.5), Vector2(-5.5, -1.5), wb_c)
				_draw_tri(Vector2(3.2, -1.8), Vector2(-4.2, wing_h), Vector2(-7.0, -2.2), wl_c)
				draw_line(Vector2(3.2, -1.8), Vector2(-4.2, wing_h), ink, 0.9)
				draw_line(Vector2(-4.2, wing_h), Vector2(-2.0, -2.0), body_c, 0.85)
				draw_circle(Vector2(1.6, -4.2), 1.2, acc_c)
			SPECIES_LUMINOUS_POLLEN_SPRITE:
				# Warm amber bioluminescent core + translucent gossamer petal-wings.
				draw_circle(Vector2(0.0, -3.0), 6.2, glow_c)
				var wy1 := -8.5 - flap * 4.8
				var wy2 := -5.5 + flap * 3.2
				_draw_tri(Vector2(0.5, -3.2), Vector2(-8.2, wy1), Vector2(-3.2, -4.6), wl_c)
				_draw_tri(Vector2(-0.4, -2.8), Vector2(-7.0, wy2), Vector2(-2.6, -1.6), wb_c)
				draw_line(Vector2(-1.5, -2.8), Vector2(-8.5, -1.2), wb_c, 1.0)
				draw_circle(Vector2(1.0, -3.2), 2.5, body_c)
				draw_circle(Vector2(1.4, -3.4), 1.35, acc_c)
			SPECIES_ASH_CLIFF_SWIFT:
				# Sleek swallowtail dark silhouette + pale ember-ivory eye-speck.
				if flying:
					var wy := -11.0 - flap * 7.5
					_draw_tri(Vector2(2.5, -3.5), Vector2(-6.5, wy), Vector2(-3.5, -3.0), wl_c)
					_draw_tri(Vector2(1.0, -3.0), Vector2(-9.5, -2.0 + flap * 5.0), Vector2(-4.0, -2.2), wb_c)
				else:
					_draw_tri(Vector2(2.4, -5.8), Vector2(-8.6, -1.6), Vector2(-2.0, -1.6), wb_c)
					_draw_tri(Vector2(2.8, -6.2), Vector2(-6.4, -3.0), Vector2(-1.0, -2.4), wl_c)
				# Forked swallowtail + head + beak + pale eye-speck.
				draw_line(Vector2(-5.0, -2.4), Vector2(-11.2, -4.4), ink, 1.3)
				draw_line(Vector2(-5.0, -2.0), Vector2(-10.6, -0.8), ink, 1.2)
				draw_circle(Vector2(3.4, -6.0), 2.3, body_c)
				_draw_tri(Vector2(5.2, -6.5), Vector2(8.0, -5.6), Vector2(5.0, -5.0), ink)
				draw_circle(Vector2(4.0, -6.3), 0.9, acc_c)
			_:
				# Clockwork filigree-fly: geometric brass-and-silver dragonfly silhouette.
				var wf := flap * (6.2 if flying else 2.6)
				_draw_quad(Vector2(1.2, -4.2), Vector2(-5.5, -10.5 - wf), Vector2(-9.2, -9.2 - wf), Vector2(-1.2, -3.8), wl_c)
				_draw_quad(Vector2(0.0, -3.6), Vector2(-6.8, -7.2 + wf * 0.6), Vector2(-9.8, -5.8 + wf * 0.6), Vector2(-2.0, -3.2), wb_c)
				draw_line(Vector2(2.8, -4.2), Vector2(-8.8, -2.6), body_c, 1.6)
				draw_line(Vector2(-3.2, -3.4), Vector2(-3.2, -2.2), ink, 1.0)
				draw_line(Vector2(-6.0, -3.0), Vector2(-6.0, -1.8), ink, 1.0)
				draw_circle(Vector2(2.6, -4.3), 1.9, acc_c)
				draw_circle(Vector2(3.1, -4.4), 0.85, ink)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
