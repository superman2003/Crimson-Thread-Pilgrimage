extends Node2D
## 64-slot zero-GC ring buffer for material-aware surface contact splashes,
## ripples, and foliage debris. Observes the player read-only without modifying
## any player script, and stays independent of SECONDARY_GROUP combat budgets.

const LEVEL_HOST := preload("res://scripts/level_host.gd")
const DECORATIVE_MOTION := preload("res://scripts/decorative_motion.gd")
const PLAYER_AUDIO := preload("res://scripts/player_audio.gd")

const CAPACITY := 64
const FRAME_SECONDS := 1.0 / 30.0
const VIEWPORT_MARGIN := 220.0
const HEAVY_LAND_THRESHOLD := 620.0
const WALL_SLIDE_INTERVAL := 0.08
const GROUND_DASH_INTERVAL := 0.034
const TURN_COOLDOWN := 0.22
const STEP_COOLDOWN := 0.14

const SHAPE_DOT := 0
const SHAPE_STREAK := 1
const SHAPE_RIPPLE := 2
const SHAPE_SHRED := 3
const SHAPE_MARK := 4
const SHAPE_CHIP := 5
const SHAPE_SHARD := 6
const SHAPE_POLLEN := 7

const FORGE_SPARK_STYLES := {
	"copper": true,
	"wet_copper": true,
	"obsidian": true,
	"ember_bridge": true,
}

const FORGE_SPARK_EVENTS := {
	"land_light": true,
	"land_heavy": true,
	"dash": true,
	"turn": true,
	"wall_slide": true,
	"slash": true,
}

const SPARK_WHITE_GOLD := Color(1.00, 0.96, 0.80, 0.98)
const SPARK_BLAZING_ORANGE := Color(1.00, 0.52, 0.14, 0.94)
const SPARK_DARK_RED := Color(0.50, 0.10, 0.06, 0.86)

## Maps all 19 authored footstep_surface tags (plus 7 fallback audio keys)
## onto visually distinct surface VFX profiles.
const SURFACE_TO_STYLE := {
	"moss_stone": "moss",
	"boss_stone": "moss",
	"bronze_bridge": "copper",
	"rain_stone": "wet_copper",
	"wet_metal": "wet",
	"foundry_boss": "wet",
	"sluice_bridge": "wet_copper",
	"salt_marble": "salt",
	"archive_boss": "salt",
	"vellum_bridge": "vellum",
	"greenhouse_loam": "fiber",
	"root_boss": "fiber",
	"glassvine_bridge": "glass",
	"obsidian_basalt": "obsidian",
	"pilgrim_boss": "obsidian",
	"ember_bridge": "ember_bridge",
	"crown_bone": "crown_bone",
	"core_boss": "crown_bone",
	"void_bridge": "void_bridge",
	"moss": "moss",
	"copper": "copper",
	"wet": "wet",
	"wet_copper": "wet_copper",
	"salt": "salt",
	"vellum": "vellum",
	"fiber": "fiber",
	"glass": "glass",
	"obsidian": "obsidian",
	"stone": "stone",
	"metal": "copper",
	"water": "wet",
	"wood": "wood",
	"ash": "ash",
	"bone": "crown_bone",
}

const STYLE_PALETTES := {
	"stone": {
		"primary": Color(0.56, 0.59, 0.56, 0.88),
		"secondary": Color(0.80, 0.82, 0.78, 0.84),
		"ripple": Color(0.0, 0.0, 0.0, 0.0),
		"kind": SHAPE_CHIP,
		"gravity": 480.0,
	},
	"wood": {
		"primary": Color(0.58, 0.42, 0.26, 0.88),
		"secondary": Color(0.86, 0.72, 0.44, 0.86),
		"ripple": Color(0.0, 0.0, 0.0, 0.0),
		"kind": SHAPE_CHIP,
		"gravity": 340.0,
	},
	"ash": {
		"primary": Color(0.36, 0.34, 0.40, 0.86),
		"secondary": Color(0.95, 0.58, 0.26, 0.88),
		"ripple": Color(0.0, 0.0, 0.0, 0.0),
		"kind": SHAPE_POLLEN,
		"gravity": 135.0,
	},
	"moss": {
		"primary": Color(0.49, 0.67, 0.38, 0.86),
		"secondary": Color(0.75, 0.85, 0.56, 0.82),
		"ripple": Color(0.0, 0.0, 0.0, 0.0),
		"kind": SHAPE_SHRED,
		"gravity": 420.0,
	},
	"wet": {
		"primary": Color(0.58, 0.89, 0.94, 0.90),
		"secondary": Color(0.86, 0.97, 1.00, 0.88),
		"ripple": Color(0.68, 0.92, 0.96, 0.58),
		"kind": SHAPE_STREAK,
		"gravity": 560.0,
	},
	"wet_copper": {
		"primary": Color(0.62, 0.90, 0.94, 0.88),
		"secondary": Color(0.95, 0.72, 0.40, 0.92),
		"ripple": Color(0.64, 0.88, 0.92, 0.50),
		"kind": SHAPE_STREAK,
		"gravity": 540.0,
	},
	"copper": {
		"primary": Color(0.94, 0.71, 0.39, 0.92),
		"secondary": Color(1.00, 0.88, 0.64, 0.90),
		"ripple": Color(0.0, 0.0, 0.0, 0.0),
		"kind": SHAPE_STREAK,
		"gravity": 520.0,
	},
	"salt": {
		"primary": Color(0.94, 0.91, 0.86, 0.86),
		"secondary": Color(0.84, 0.80, 0.88, 0.80),
		"ripple": Color(0.0, 0.0, 0.0, 0.0),
		"kind": SHAPE_SHARD,
		"gravity": 260.0,
	},
	"vellum": {
		"primary": Color(0.95, 0.89, 0.75, 0.88),
		"secondary": Color(0.85, 0.76, 0.60, 0.84),
		"ripple": Color(0.0, 0.0, 0.0, 0.0),
		"kind": SHAPE_SHRED,
		"gravity": 190.0,
	},
	"fiber": {
		"primary": Color(0.66, 0.91, 0.55, 0.88),
		"secondary": Color(0.96, 0.84, 0.48, 0.88),
		"ripple": Color(0.0, 0.0, 0.0, 0.0),
		"kind": SHAPE_POLLEN,
		"gravity": 165.0,
	},
	"glass": {
		"primary": Color(0.73, 0.95, 0.89, 0.90),
		"secondary": Color(0.93, 0.99, 0.96, 0.90),
		"ripple": Color(0.74, 0.95, 0.88, 0.44),
		"kind": SHAPE_SHARD,
		"gravity": 340.0,
	},
	"obsidian": {
		"primary": Color(0.45, 0.40, 0.50, 0.86),
		"secondary": Color(0.94, 0.56, 0.28, 0.90),
		"ripple": Color(0.0, 0.0, 0.0, 0.0),
		"kind": SHAPE_CHIP,
		"gravity": 290.0,
	},
	"ember_bridge": {
		"primary": Color(0.98, 0.62, 0.26, 0.94),
		"secondary": Color(1.00, 0.85, 0.48, 0.92),
		"ripple": Color(0.0, 0.0, 0.0, 0.0),
		"kind": SHAPE_STREAK,
		"gravity": 220.0,
	},
	"crown_bone": {
		"primary": Color(0.87, 0.89, 0.95, 0.86),
		"secondary": Color(0.68, 0.72, 0.84, 0.82),
		"ripple": Color(0.0, 0.0, 0.0, 0.0),
		"kind": SHAPE_CHIP,
		"gravity": 240.0,
	},
	"void_bridge": {
		"primary": Color(0.90, 0.34, 0.45, 0.90),
		"secondary": Color(0.88, 0.90, 0.97, 0.88),
		"ripple": Color(0.0, 0.0, 0.0, 0.0),
		"kind": SHAPE_POLLEN,
		"gravity": 150.0,
	},
}

const THEME_FALLBACK_STYLE := {
	"moss_cavern": "moss",
	"rain_foundry": "wet",
	"salt_archive": "salt",
	"string_greenhouse": "fiber",
	"obsidian_pilgrim": "obsidian",
	"silent_crown": "crown_bone",
}

const DEBRIS_COLORS := {
	"moss_cavern": [Color(0.48, 0.68, 0.38, 0.88), Color(0.76, 0.86, 0.54, 0.86)],
	"rain_foundry": [Color(0.56, 0.88, 0.94, 0.86), Color(0.84, 0.72, 0.46, 0.84)],
	"salt_archive": [Color(0.94, 0.88, 0.75, 0.90), Color(0.84, 0.79, 0.86, 0.84)],
	"string_greenhouse": [Color(0.70, 0.93, 0.56, 0.90), Color(0.92, 0.98, 0.76, 0.88)],
	"obsidian_pilgrim": [Color(0.78, 0.38, 0.36, 0.88), Color(0.96, 0.62, 0.28, 0.92)],
	"silent_crown": [Color(0.88, 0.32, 0.44, 0.90), Color(0.95, 0.79, 0.46, 0.90)],
}

var theme := "moss_cavern"
var region_id := ""
var elapsed := 0.0
var total_emitted := 0
var total_sparks_emitted := 0
var total_spark_bounces := 0
var last_emitted_style := ""
var last_emitted_event := ""

var _life := PackedFloat32Array()
var _max_life := PackedFloat32Array()
var _px := PackedFloat32Array()
var _py := PackedFloat32Array()
var _vx := PackedFloat32Array()
var _vy := PackedFloat32Array()
var _grav := PackedFloat32Array()
var _drag := PackedFloat32Array()
var _size := PackedFloat32Array()
var _rot := PackedFloat32Array()
var _rot_vel := PackedFloat32Array()
var _shape := PackedInt32Array()
var _color := PackedColorArray()
var _is_spark := PackedByteArray()
var _bounced := PackedByteArray()
var _floor_y := PackedFloat32Array()
var _restitution := PackedFloat32Array()
var _floor_spans: Array[Vector3] = []
var _pts := PackedVector2Array()
var _cols := PackedColorArray()
var _idx := PackedInt32Array()
var _flash_suppressed := false
var last_draw_batches := 0
var last_draw_triangles := 0
var draw_count := 0

var _cursor := 0
var _active_count := 0
var _accum := 0.0
var _rng := RandomNumberGenerator.new()
var _last_sampled_physics_frame := -1

# Read-only host & player sampler cache (zero edits to player_*.gd).
var _cached_host_id := 0
var _host_has_loading := false
var _host_has_transition := false
var _host_has_overlay := false
var _host_has_player := false

var _cached_player_id := 0
var _p_has_hp := false
var _p_has_velocity := false
var _p_has_dash := false
var _p_has_wall := false
var _p_has_attack := false
var _p_has_facing := false
var _p_has_turn := false
var _p_has_run_phase := false
var _p_has_on_floor := false
var _p_has_wall_normal := false
var _p_has_slide_collisions := false
var _p_has_ui_lock := false

var _has_prev := false
var _prev_pos := Vector2.ZERO
var _prev_vel := Vector2.ZERO
var _prev_on_floor := true
var _prev_turn_time := 0.0
var _prev_half_step := 0
var _peak_fall_vy := 0.0
var _step_dist := 0.0
var _step_cd := 0.0
var _turn_cd := 0.0
var _wall_cd := 0.0
var _dash_cd := 0.0
var _last_grounded_style := ""


func _init() -> void:
	name = "WorldSurfaceVfx"
	z_index = 34
	_life.resize(CAPACITY)
	_max_life.resize(CAPACITY)
	_px.resize(CAPACITY)
	_py.resize(CAPACITY)
	_vx.resize(CAPACITY)
	_vy.resize(CAPACITY)
	_grav.resize(CAPACITY)
	_drag.resize(CAPACITY)
	_size.resize(CAPACITY)
	_rot.resize(CAPACITY)
	_rot_vel.resize(CAPACITY)
	_shape.resize(CAPACITY)
	_color.resize(CAPACITY)
	_is_spark.resize(CAPACITY)
	_bounced.resize(CAPACITY)
	_floor_y.resize(CAPACITY)
	_restitution.resize(CAPACITY)
	for i in CAPACITY:
		_life[i] = 0.0
		_max_life[i] = 1.0
		_is_spark[i] = 0
		_bounced[i] = 0
		_floor_y[i] = INF
		_restitution[i] = 0.0


func configure(theme_id: String, chapter: Dictionary) -> void:
	name = "WorldSurfaceVfx"
	theme = theme_id if not theme_id.is_empty() else "moss_cavern"
	region_id = String(chapter.get("id", ""))
	z_index = 34
	_rng.seed = hash("%s|%s|surface_vfx_v1" % [theme, region_id])
	_floor_spans.clear()
	for entry in chapter.get("platforms", []):
		if entry is Dictionary:
			var r_arr: Variant = (entry as Dictionary).get("rect", [])
			if r_arr is Array and r_arr.size() >= 4:
				var rw := float(r_arr[2])
				var rh := float(r_arr[3])
				if rw > 0.0 and rh > 0.0 and rh <= 110.0:
					_floor_spans.append(Vector3(float(r_arr[0]), float(r_arr[0]) + rw, float(r_arr[1])))
	clear_particles()
	_reset_sampler()
	_flash_suppressed = false
	last_draw_batches = 0
	last_draw_triangles = 0
	draw_count = 0


func clear_particles() -> void:
	for i in CAPACITY:
		_life[i] = 0.0
		_is_spark[i] = 0
		_bounced[i] = 0
	_active_count = 0
	_cursor = 0
	total_spark_bounces = 0
	total_sparks_emitted = 0
	last_draw_batches = 0
	last_draw_triangles = 0
	queue_redraw()


func active_particle_count() -> int:
	return _active_count


func active_spark_count() -> int:
	var count := 0
	for i in CAPACITY:
		if _life[i] > 0.0 and _is_spark[i] == 1:
			count += 1
	return count


func bounced_spark_count() -> int:
	var count := 0
	for i in CAPACITY:
		if _life[i] > 0.0 and _is_spark[i] == 1 and _bounced[i] == 1:
			count += 1
	return count


static func forge_spark_color(life_ratio: float) -> Color:
	var t := clampf(life_ratio, 0.0, 1.0)
	if t >= 0.52:
		var u := (1.0 - t) / 0.48
		return SPARK_WHITE_GOLD.lerp(SPARK_BLAZING_ORANGE, u)
	var u_cool := (0.52 - t) / 0.52
	var rgb := SPARK_BLAZING_ORANGE.lerp(SPARK_DARK_RED, u_cool)
	var fade := clampf(t / 0.30, 0.0, 1.0)
	return Color(rgb.r, rgb.g, rgb.b, rgb.a * fade)


func slot_current_color(idx: int) -> Color:
	if idx < 0 or idx >= CAPACITY or _life[idx] <= 0.0:
		return Color(0.0, 0.0, 0.0, 0.0)
	var t := clampf(_life[idx] / maxf(_max_life[idx], 0.001), 0.0, 1.0)
	if _is_spark[idx] == 1:
		return forge_spark_color(t)
	var base_col := _color[idx]
	return Color(base_col.r, base_col.g, base_col.b, base_col.a * t)


func slot_state(idx: int) -> Dictionary:
	if idx < 0 or idx >= CAPACITY:
		return {}
	return {
		"life": _life[idx],
		"max_life": _max_life[idx],
		"pos": Vector2(_px[idx], _py[idx]),
		"vel": Vector2(_vx[idx], _vy[idx]),
		"shape": _shape[idx],
		"is_spark": _is_spark[idx] == 1,
		"bounced": _bounced[idx] == 1,
		"floor_y": _floor_y[idx],
		"restitution": _restitution[idx],
		"color": slot_current_color(idx),
	}


func _resolve_spark_floor_y(world_pos: Vector2, event_kind: String) -> float:
	if event_kind != "wall_slide":
		return world_pos.y
	var best_y := world_pos.y + 34.0
	var best_dist := INF
	for span in _floor_spans:
		if world_pos.x < span.x - 40.0 or world_pos.x > span.y + 40.0:
			continue
		var dy := span.z - world_pos.y
		if dy >= 6.0 and dy <= 180.0 and dy < best_dist:
			best_dist = dy
			best_y = span.z
	return best_y


static func visual_style_for(surface_or_key: String, theme_id: String = "moss_cavern") -> String:
	var key := surface_or_key.strip_edges().to_lower()
	if SURFACE_TO_STYLE.has(key):
		var mapped := String(SURFACE_TO_STYLE[key])
		if key == "obsidian" and theme_id == "silent_crown":
			return "crown_bone"
		if key == "fiber" and theme_id == "salt_archive":
			return "vellum"
		if key == "fiber" and theme_id == "obsidian_pilgrim":
			return "ember_bridge"
		if key == "glass" and theme_id == "silent_crown":
			return "void_bridge"
		return mapped
	return String(THEME_FALLBACK_STYLE.get(theme_id, "moss"))


func resolve_visual_material(player: Node) -> String:
	if not is_instance_valid(player):
		return String(THEME_FALLBACK_STYLE.get(theme, "moss"))
	# Peek the admitted floor collider's footstep_surface meta first (0 extra physics queries).
	if player is CharacterBody2D:
		var body := player as CharacterBody2D
		if body.is_on_floor():
			var floor_dot := cos(body.floor_max_angle)
			var foot_x := body.global_position.x
			var best_surface := ""
			var best_dist := INF
			for i in range(body.get_slide_collision_count()):
				var hit := body.get_slide_collision(i)
				if hit.get_normal().dot(body.up_direction) < floor_dot:
					continue
				var collider := hit.get_collider()
				if not is_instance_valid(collider):
					continue
				var surface := String(collider.get_meta("footstep_surface", ""))
				if surface.is_empty():
					continue
				var dist := absf(hit.get_position().x - foot_x)
				if best_surface.is_empty() or dist < best_dist:
					best_dist = dist
					best_surface = surface
			if not best_surface.is_empty():
				return visual_style_for(best_surface, theme)
		var audio_key := PLAYER_AUDIO.footstep_material_key(body)
		return visual_style_for(audio_key, theme)
	if &"footstep_material" in player:
		return visual_style_for(String(player.get("footstep_material")), theme)
	return String(THEME_FALLBACK_STYLE.get(theme, "moss"))


func resolve_wall_visual_material(player: Node, wall_side: float = 1.0) -> String:
	if not is_instance_valid(player):
		return String(THEME_FALLBACK_STYLE.get(theme, "moss"))
	if player is CharacterBody2D:
		var body := player as CharacterBody2D
		var floor_dot := cos(body.floor_max_angle)
		var best_surface := ""
		var best_nx := -1.0
		for i in range(body.get_slide_collision_count()):
			var hit := body.get_slide_collision(i)
			var normal := hit.get_normal()
			if absf(normal.dot(body.up_direction)) >= floor_dot or absf(normal.x) < 0.35:
				continue
			var collider := hit.get_collider()
			if not is_instance_valid(collider):
				continue
			var surface := String(collider.get_meta("footstep_surface", ""))
			if surface.is_empty():
				continue
			if absf(normal.x) > best_nx:
				best_nx = absf(normal.x)
				best_surface = surface
		if not best_surface.is_empty():
			return visual_style_for(best_surface, theme)
		if body.is_inside_tree():
			var probe_dir := 1.0 if wall_side >= 0.0 else -1.0
			var wall_hit := KinematicCollision2D.new()
			if body.test_move(body.global_transform, Vector2(probe_dir * 4.0, 0.0), wall_hit, body.safe_margin):
				var wall_col := wall_hit.get_collider()
				if is_instance_valid(wall_col):
					var probed_surface := String(wall_col.get_meta("footstep_surface", ""))
					if not probed_surface.is_empty():
						return visual_style_for(probed_surface, theme)
	return resolve_visual_material(player)


func emit_contact(event_kind: String, world_pos: Vector2, material_key: String, dir_x: float = 1.0, intensity: float = 1.0, reduced: bool = false) -> int:
	if not world_pos.is_finite():
		return 0
	var style_key := visual_style_for(material_key, theme)
	var style: Dictionary = STYLE_PALETTES.get(style_key, STYLE_PALETTES["moss"])
	var primary: Color = style.primary
	var secondary: Color = style.secondary
	var ripple: Color = style.ripple
	var base_shape := int(style.kind)
	var grav := float(style.gravity)
	var motion_off := reduced or not DECORATIVE_MOTION.enabled
	last_emitted_style = style_key
	last_emitted_event = event_kind

	if motion_off:
		# Under reduced flash or reduced motion, suppress rapid continuous sprays
		# and show a quiet, steady contact imprint for discrete landings/turns/jumps.
		if event_kind in ["footstep", "wall_slide", "dash"]:
			return 0
		var mark_size := 10.0 if event_kind == "land_heavy" else 7.0
		var mark_col := Color(primary.r, primary.g, primary.b, minf(primary.a * 0.46, 0.42))
		_write_slot(world_pos.x, world_pos.y - 1.5, 0.0, 0.0, 0.0, 0.0, mark_size, 0.0, 0.0, 0.24, SHAPE_MARK, mark_col)
		total_emitted += 1
		queue_redraw()
		return 1

	var written := 0
	var dir_sign := 1.0 if dir_x >= 0.0 else -1.0
	var strength := clampf(intensity, 0.5, 1.8)
	var count := 2
	var spread_x := 64.0
	var lift_y := 95.0
	var life_base := 0.28
	var add_ripple := false
	var ripple_size := 14.0

	match event_kind:
		"footstep":
			count = 1 if _rng.randf() < 0.35 else 2
			spread_x = 48.0
			lift_y = 66.0
			life_base = 0.24
			add_ripple = ripple.a > 0.05
			ripple_size = 11.0
		"turn":
			count = 4
			spread_x = 92.0
			lift_y = 95.0
			life_base = 0.32
			add_ripple = ripple.a > 0.05
			ripple_size = 15.0
		"jump":
			count = 3
			spread_x = 76.0
			lift_y = 85.0
			life_base = 0.28
			add_ripple = ripple.a > 0.05
			ripple_size = 14.0
		"land_light":
			count = 4
			spread_x = 96.0
			lift_y = 112.0
			life_base = 0.34
			add_ripple = ripple.a > 0.05
			ripple_size = 18.0
		"land_heavy":
			count = 7
			spread_x = 146.0
			lift_y = 165.0
			life_base = 0.44
			add_ripple = ripple.a > 0.05
			ripple_size = 28.0
		"wall_slide":
			count = 2 if (FORGE_SPARK_STYLES.has(style_key)) else 1
			spread_x = 34.0
			lift_y = 32.0
			life_base = 0.30
		"dash":
			count = 3 if (FORGE_SPARK_STYLES.has(style_key)) else 2
			spread_x = 84.0
			lift_y = 74.0
			life_base = 0.26
			add_ripple = ripple.a > 0.05
			ripple_size = 13.0
		"slash":
			count = 4 if (FORGE_SPARK_STYLES.has(style_key)) else 3
			spread_x = 118.0
			lift_y = 92.0
			life_base = 0.30
			add_ripple = ripple.a > 0.05
			ripple_size = 16.0

	if add_ripple:
		_write_slot(
			world_pos.x, world_pos.y - 1.0,
			0.0, 0.0, 0.0, 0.0,
			ripple_size * strength, 0.0, 0.0,
			life_base * 1.15, SHAPE_RIPPLE, ripple
		)
		written += 1

	var spark_capable := FORGE_SPARK_STYLES.has(style_key) and FORGE_SPARK_EVENTS.has(event_kind)
	var spark_floor_y := _resolve_spark_floor_y(world_pos, event_kind) if spark_capable else INF

	for i in count:
		var use_secondary := (i % 2 == 1)
		var is_forge_spark := spark_capable
		if spark_capable and style_key == "wet_copper" and count >= 3 and i == 0:
			is_forge_spark = false
		elif spark_capable and style_key == "obsidian" and count >= 4 and i == 0:
			is_forge_spark = false

		var col := SPARK_WHITE_GOLD if is_forge_spark else (secondary if use_secondary else primary)
		var vx := 0.0
		var vy := 0.0
		var ox := _rng.randf_range(-8.0, 8.0)
		var oy := _rng.randf_range(-3.5, -0.8) if is_forge_spark else _rng.randf_range(-3.0, 0.0)
		if event_kind == "wall_slide":
			vx = -dir_sign * _rng.randf_range(24.0, 68.0) if is_forge_spark else -dir_sign * _rng.randf_range(16.0, 44.0)
			vy = _rng.randf_range(-52.0, 18.0) if is_forge_spark else _rng.randf_range(-18.0, 28.0)
		elif event_kind == "dash":
			vx = -dir_sign * _rng.randf_range(75.0, 165.0) * strength
			vy = -_rng.randf_range(88.0, maxf(132.0, lift_y)) * strength if is_forge_spark else -_rng.randf_range(28.0, lift_y) * strength
		elif event_kind == "turn":
			vx = dir_sign * _rng.randf_range(42.0, spread_x * 1.12) * strength
			vy = -_rng.randf_range(86.0, maxf(128.0, lift_y)) * strength if is_forge_spark else -_rng.randf_range(35.0, lift_y) * strength
		elif event_kind == "footstep":
			vx = -dir_sign * _rng.randf_range(16.0, spread_x) * strength + _rng.randf_range(-18.0, 18.0)
			vy = -_rng.randf_range(24.0, lift_y) * strength
		elif event_kind == "slash":
			vx = dir_sign * _rng.randf_range(48.0, spread_x * 1.15) * strength + _rng.randf_range(-16.0, 16.0)
			vy = -_rng.randf_range(38.0, lift_y) * strength
		else:
			var side := -1.0 if (i % 2 == 0) else 1.0
			vx = side * _rng.randf_range(32.0, spread_x) * strength
			vy = -_rng.randf_range(96.0, maxf(142.0, lift_y)) * strength if is_forge_spark else -_rng.randf_range(44.0, lift_y) * strength
		var p_shape := SHAPE_STREAK if is_forge_spark else base_shape
		if not is_forge_spark:
			if style_key == "moss" and use_secondary:
				p_shape = SHAPE_CHIP
			elif style_key == "salt" and use_secondary and event_kind in ["land_heavy", "turn", "dash", "slash"]:
				p_shape = SHAPE_SHARD
			elif style_key == "obsidian" and use_secondary:
				p_shape = SHAPE_STREAK
			elif style_key == "void_bridge" and use_secondary:
				p_shape = SHAPE_SHRED
			elif style_key == "crown_bone" and use_secondary:
				p_shape = SHAPE_POLLEN
		var sz := _rng.randf_range(2.2, 4.0) * (1.2 if event_kind == "land_heavy" else 1.0)
		var life := life_base * _rng.randf_range(0.78, 1.24)
		var drag := 3.2 if p_shape == SHAPE_SHRED else 1.6
		var p_grav := grav * (0.45 if p_shape == SHAPE_SHRED else 1.0)
		var rest := 0.0
		if is_forge_spark:
			p_grav = _rng.randf_range(680.0, 810.0)
			drag = 1.05
			life = maxf(life_base, 0.50) * _rng.randf_range(0.96, 1.26)
			rest = _rng.randf_range(0.46, 0.62)
			total_sparks_emitted += 1
		elif style_key == "ember_bridge" and use_secondary:
			p_grav = -45.0
		_write_slot(
			world_pos.x + ox, world_pos.y + oy,
			vx, vy, p_grav, drag,
			sz, _rng.randf_range(0.0, TAU), _rng.randf_range(-7.5, 7.5),
			life, p_shape, col, is_forge_spark, spark_floor_y, rest
		)
		written += 1

	total_emitted += written
	queue_redraw()
	return written


func emit_foliage_debris(world_pos: Vector2, wind_vel: Vector2, theme_id: String, flora_kind: int = 0) -> int:
	if not world_pos.is_finite() or not DECORATIVE_MOTION.enabled:
		return 0
	var colors: Array = DEBRIS_COLORS.get(theme_id, DEBRIS_COLORS["moss_cavern"])
	var count := _rng.randi_range(2, 4)
	var push_dir := signf(wind_vel.x) if absf(wind_vel.x) > 10.0 else 1.0
	var base_shape := SHAPE_SHRED
	if theme_id == "rain_foundry" or (theme_id == "string_greenhouse" and flora_kind == 2):
		base_shape = SHAPE_DOT
	for i in count:
		var col: Color = colors[i % colors.size()]
		var vx := push_dir * _rng.randf_range(55.0, 155.0) + _rng.randf_range(-28.0, 28.0)
		var vy := -_rng.randf_range(35.0, 115.0) + wind_vel.y * 0.08
		var grav := 175.0 if base_shape == SHAPE_SHRED else 120.0
		if theme_id == "obsidian_pilgrim" and i % 2 == 1:
			grav = -35.0
		var sz := _rng.randf_range(2.6, 4.4)
		var life := _rng.randf_range(0.42, 0.76)
		_write_slot(
			world_pos.x + _rng.randf_range(-10.0, 10.0),
			world_pos.y + _rng.randf_range(-8.0, 4.0),
			vx, vy, grav, 2.8,
			sz, _rng.randf_range(0.0, TAU), _rng.randf_range(-9.0, 9.0),
			life, base_shape, col
		)
	total_emitted += count
	last_emitted_event = "foliage_debris"
	queue_redraw()
	return count


func _write_slot(x: float, y: float, vx: float, vy: float, grav: float, drag: float, sz: float, rot: float, rot_vel: float, life: float, shape_id: int, col: Color, is_spark: bool = false, floor_y: float = INF, restitution: float = 0.0) -> void:
	var idx := _cursor
	_cursor = (_cursor + 1) % CAPACITY
	if _life[idx] <= 0.0:
		_active_count += 1
	_life[idx] = life
	_max_life[idx] = maxf(life, 0.001)
	_px[idx] = x
	_py[idx] = y
	_vx[idx] = vx
	_vy[idx] = vy
	_grav[idx] = grav
	_drag[idx] = drag
	_size[idx] = sz
	_rot[idx] = rot
	_rot_vel[idx] = rot_vel
	_shape[idx] = shape_id
	_color[idx] = col
	_is_spark[idx] = 1 if is_spark else 0
	_bounced[idx] = 0
	_floor_y[idx] = floor_y
	_restitution[idx] = restitution


func _purge_non_mark_particles(mark_dt: float) -> void:
	var still_active := 0
	var changed := false
	for i in CAPACITY:
		if _life[i] <= 0.0:
			continue
		if _shape[i] == SHAPE_MARK:
			if mark_dt > 0.0:
				_life[i] -= mark_dt
				changed = true
			if _life[i] > 0.0:
				still_active += 1
			else:
				_life[i] = 0.0
				_is_spark[i] = 0
				_bounced[i] = 0
				changed = true
		else:
			_life[i] = 0.0
			_is_spark[i] = 0
			_bounced[i] = 0
			changed = true
	if changed or still_active != _active_count:
		_active_count = still_active
		queue_redraw()


func _physics_process(delta: float) -> void:
	if not is_processing() or not is_finite(delta) or delta <= 0.0:
		return
	if not is_inside_tree() or not is_visible_in_tree():
		return
	var host := LEVEL_HOST.of(self)
	if is_instance_valid(host) and LEVEL_HOST.container(host) != null and not LEVEL_HOST.owns(host, self):
		return
	if _host_paused(host):
		return
	_sample_player(host, minf(delta, 0.1))
	_last_sampled_physics_frame = Engine.get_physics_frames()


func _process(delta: float) -> void:
	if not is_finite(delta) or delta <= 0.0:
		return
	if not is_inside_tree() or not is_visible_in_tree():
		return
	var host := LEVEL_HOST.of(self)
	if is_instance_valid(host) and LEVEL_HOST.container(host) != null and not LEVEL_HOST.owns(host, self):
		return
	var paused := _host_paused(host)
	var step_raw := minf(delta, 0.1)
	if not DECORATIVE_MOTION.enabled:
		if not paused:
			var pf := Engine.get_physics_frames()
			if not is_processing() or _last_sampled_physics_frame != pf:
				_sample_player(host, step_raw)
				_last_sampled_physics_frame = pf
		if _active_count > 0:
			_purge_non_mark_particles(0.0 if paused else step_raw)
		_accum = 0.0
		return
	if paused:
		return
	var phys_frame := Engine.get_physics_frames()
	if not is_processing() or _last_sampled_physics_frame != phys_frame:
		_sample_player(host, step_raw)
		_last_sampled_physics_frame = phys_frame
	if _active_count <= 0:
		_accum = 0.0
		return
	_accum += step_raw
	if _accum + 0.00001 < FRAME_SECONDS:
		return
	var dt := minf(_accum, 0.1)
	_accum = 0.0
	elapsed += dt
	var alive := 0
	for i in CAPACITY:
		var rem := _life[i]
		if rem <= 0.0:
			continue
		rem -= dt
		if rem <= 0.0:
			_life[i] = 0.0
			_is_spark[i] = 0
			_bounced[i] = 0
			continue
		_life[i] = rem
		alive += 1
		var kind := _shape[i]
		if kind == SHAPE_RIPPLE or kind == SHAPE_MARK:
			continue
		var damp := maxf(0.0, 1.0 - _drag[i] * dt)
		_vx[i] *= damp
		_vy[i] = _vy[i] * damp + _grav[i] * dt
		_px[i] += _vx[i] * dt
		_py[i] += _vy[i] * dt
		if _is_spark[i] == 1 and _bounced[i] == 0 and _vy[i] > 0.0 and _py[i] >= _floor_y[i]:
			_py[i] = _floor_y[i] - 0.5
			_vy[i] = -maxf(absf(_vy[i]) * _restitution[i], 38.0)
			_vx[i] *= 0.78
			_bounced[i] = 1
			total_spark_bounces += 1
		_rot[i] += _rot_vel[i] * dt
	_active_count = alive
	queue_redraw()


func _reset_sampler() -> void:
	_has_prev = false
	_prev_pos = Vector2.ZERO
	_prev_vel = Vector2.ZERO
	_prev_on_floor = true
	_prev_turn_time = 0.0
	_prev_half_step = 0
	_peak_fall_vy = 0.0
	_step_dist = 0.0
	_step_cd = 0.0
	_turn_cd = 0.0
	_wall_cd = 0.0
	_dash_cd = 0.0
	_last_grounded_style = ""
	_last_sampled_physics_frame = -1


func _sample_player(host: Node, delta: float) -> void:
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
	var wall_slide: bool = bool(player.wall_sliding) if _p_has_wall else false
	var attack_t: float = float(player.attack_timer) if _p_has_attack else 0.0
	var facing_dir: float = float(player.facing) if _p_has_facing else (1.0 if cur_vel.x >= 0.0 else -1.0)
	var turn_t: float = float(player.ground_turn_time) if _p_has_turn else 0.0
	var run_phase: float = float(player.run_cycle_phase) if _p_has_run_phase else 0.0
	var half_step := int(floor(run_phase * 2.0))

	_step_cd = maxf(0.0, _step_cd - delta)
	_turn_cd = maxf(0.0, _turn_cd - delta)
	_wall_cd = maxf(0.0, _wall_cd - delta)
	_dash_cd = maxf(0.0, _dash_cd - delta)

	if not _has_prev or _prev_pos.distance_squared_to(cur_pos) > 250.0 * 250.0:
		_has_prev = true
		_prev_pos = cur_pos
		_prev_vel = cur_vel
		_prev_on_floor = on_floor
		_prev_turn_time = turn_t
		_prev_half_step = half_step
		_peak_fall_vy = 0.0
		_step_dist = 0.0
		if on_floor:
			_last_grounded_style = resolve_visual_material(p_node)
		return

	var acc: Variant = p_node.get_meta("accessibility", {})
	var flash_on := true
	if acc is Dictionary:
		flash_on = bool(acc.get("flash_enabled", true))
	_flash_suppressed = not flash_on
	var reduced := not flash_on or not DECORATIVE_MOTION.enabled
	var mat_key := ""
	if on_floor:
		mat_key = resolve_visual_material(p_node)
		_last_grounded_style = mat_key

	if not on_floor:
		_peak_fall_vy = maxf(_peak_fall_vy, maxf(cur_vel.y, _prev_vel.y))

	# 1) Landing (light / heavy).
	if not _prev_on_floor and on_floor and _peak_fall_vy > 120.0:
		var heavy := _peak_fall_vy >= HEAVY_LAND_THRESHOLD
		emit_contact("land_heavy" if heavy else "land_light", cur_pos, mat_key, facing_dir, clampf(_peak_fall_vy / 520.0, 0.8, 1.5), reduced)
		_peak_fall_vy = 0.0
		_step_dist = 0.0
	elif on_floor:
		_peak_fall_vy = 0.0

	# 2) Jump takeoff (uses cached grounded surface before liftoff cleared is_on_floor).
	if _prev_on_floor and not on_floor and cur_vel.y < -150.0:
		var jump_mat := _last_grounded_style if not _last_grounded_style.is_empty() else resolve_visual_material(p_node)
		emit_contact("jump", _prev_pos, jump_mat, facing_dir, 1.0, reduced)

	# 3) Ground turn / hard stop.
	if on_floor and _turn_cd <= 0.0 and dash_t <= 0.0:
		var turn_triggered := (_p_has_turn and turn_t > 0.0 and _prev_turn_time <= 0.0)
		if not turn_triggered and absf(_prev_vel.x) >= 150.0:
			if (cur_vel.x * _prev_vel.x < -100.0) or (absf(cur_vel.x) < 35.0 and absf(_prev_vel.x) >= 185.0):
				turn_triggered = true
		if turn_triggered:
			var skid_dir := signf(_prev_vel.x) if absf(_prev_vel.x) > 1.0 else facing_dir
			emit_contact("turn", cur_pos, mat_key, skid_dir, 1.0, reduced)
			_turn_cd = TURN_COOLDOWN

	# 4) Ground running footsteps.
	if on_floor and dash_t <= 0.0 and attack_t <= 0.0 and absf(cur_vel.x) > 58.0:
		var stepped := false
		if _p_has_run_phase:
			if half_step != _prev_half_step and _step_cd <= 0.0:
				stepped = true
		else:
			_step_dist += absf(cur_pos.x - _prev_pos.x)
			if _step_dist >= 88.0 and _step_cd <= 0.0:
				_step_dist = 0.0
				stepped = true
		if stepped:
			emit_contact("footstep", cur_pos, mat_key, signf(cur_vel.x), 0.9, reduced)
			_step_cd = STEP_COOLDOWN

	# 5) Ground dash wake.
	if dash_t > 0.0 and on_floor and _dash_cd <= 0.0:
		emit_contact("dash", cur_pos, mat_key, facing_dir, 1.15, reduced)
		_dash_cd = GROUND_DASH_INTERVAL

	# 6) Wall slide droplets / grit (reads wall collider footstep_surface first).
	if wall_slide and not on_floor and _wall_cd <= 0.0:
		var wall_side := facing_dir
		if _p_has_wall_normal:
			var normal: Vector2 = player.get_wall_normal()
			if not is_zero_approx(normal.x):
				wall_side = -signf(normal.x)
		var wall_mat := resolve_wall_visual_material(p_node, wall_side)
		emit_contact("wall_slide", cur_pos + Vector2(wall_side * 16.0, -34.0), wall_mat, wall_side, 0.85, reduced)
		_wall_cd = WALL_SLIDE_INTERVAL

	_prev_pos = cur_pos
	_prev_vel = cur_vel
	_prev_on_floor = on_floor
	_prev_turn_time = turn_t
	_prev_half_step = half_step


func _cache_player_caps(player: Node) -> void:
	var pid := player.get_instance_id()
	if _cached_player_id == pid:
		return
	_cached_player_id = pid
	_p_has_hp = &"hp" in player
	_p_has_velocity = &"velocity" in player
	_p_has_dash = &"dash_timer" in player
	_p_has_wall = &"wall_sliding" in player
	_p_has_attack = &"attack_timer" in player
	_p_has_facing = &"facing" in player
	_p_has_turn = &"ground_turn_time" in player
	_p_has_run_phase = &"run_cycle_phase" in player
	_p_has_on_floor = player.has_method("is_on_floor")
	_p_has_wall_normal = player.has_method("get_wall_normal")
	_p_has_slide_collisions = player.has_method("get_slide_collision_count")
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


func _add_tri(a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	if col.a <= 0.004:
		return
	var base := _pts.size()
	_pts.append(a); _pts.append(b); _pts.append(c)
	_cols.append(col); _cols.append(col); _cols.append(col)
	_idx.append(base); _idx.append(base + 1); _idx.append(base + 2)


func _add_quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, col: Color) -> void:
	if col.a <= 0.004:
		return
	var base := _pts.size()
	_pts.append(a); _pts.append(b); _pts.append(c); _pts.append(d)
	_cols.append(col); _cols.append(col); _cols.append(col); _cols.append(col)
	_idx.append(base); _idx.append(base + 1); _idx.append(base + 2)
	_idx.append(base); _idx.append(base + 2); _idx.append(base + 3)


func _add_ellipse_disc(cx: float, cy: float, rx: float, ry: float, col: Color, segs: int = 8) -> void:
	if rx <= 0.15 or ry <= 0.15 or col.a <= 0.004:
		return
	var base := _pts.size()
	_pts.append(Vector2(cx, cy)); _cols.append(col)
	var step := TAU / float(segs)
	for s in segs:
		var ang := float(s) * step
		_pts.append(Vector2(cx + cos(ang) * rx, cy + sin(ang) * ry))
		_cols.append(col)
	for s in segs:
		_idx.append(base); _idx.append(base + 1 + s); _idx.append(base + 1 + ((s + 1) % segs))


func _add_ellipse_ring(cx: float, cy: float, rx: float, ry: float, thick: float, col: Color, segs: int = 14) -> void:
	if rx <= 0.25 or ry <= 0.15 or thick <= 0.05 or col.a <= 0.004:
		return
	var hw := thick * 0.5
	var rx_in := maxf(0.1, rx - hw)
	var ry_in := maxf(0.08, ry - hw * 0.45)
	var rx_out := rx + hw
	var ry_out := ry + hw * 0.45
	var base := _pts.size()
	var step := TAU / float(segs)
	for s in segs:
		var ang := float(s) * step
		var ca := cos(ang)
		var sa := sin(ang)
		_pts.append(Vector2(cx + ca * rx_in, cy + sa * ry_in))
		_pts.append(Vector2(cx + ca * rx_out, cy + sa * ry_out))
		_cols.append(col); _cols.append(col)
	for s in segs:
		var next := (s + 1) % segs
		var a0 := base + s * 2
		var b0 := base + next * 2
		_idx.append(a0); _idx.append(a0 + 1); _idx.append(b0 + 1)
		_idx.append(a0); _idx.append(b0 + 1); _idx.append(b0)


func _draw() -> void:
	draw_count += 1
	last_draw_batches = 0
	last_draw_triangles = 0
	if _active_count <= 0:
		return
	var has_view := false
	var view_rect := Rect2()
	var vp := get_viewport()
	if vp != null:
		var canvas_xform := vp.get_canvas_transform()
		var vrect := get_viewport_rect()
		if vrect.size.x > 0.0 and vrect.size.y > 0.0 and absf(canvas_xform.determinant()) > 0.0001:
			var inv := canvas_xform.affine_inverse()
			var tl := inv * vrect.position
			var tr := inv * Vector2(vrect.end.x, vrect.position.y)
			var bl := inv * Vector2(vrect.position.x, vrect.end.y)
			var br := inv * vrect.end
			view_rect = Rect2(tl, Vector2.ZERO).expand(tr).expand(bl).expand(br).grow(VIEWPORT_MARGIN)
			has_view = true
	_pts.clear()
	_cols.clear()
	_idx.clear()
	for i in CAPACITY:
		var rem := _life[i]
		if rem <= 0.0:
			continue
		var x := _px[i]
		var y := _py[i]
		if has_view and not view_rect.has_point(Vector2(x, y)):
			continue
		var t := clampf(rem / _max_life[i], 0.0, 1.0)
		var is_spark_slot := _is_spark[i] == 1
		var base_col := _color[i]
		var col := forge_spark_color(t) if is_spark_slot else Color(base_col.r, base_col.g, base_col.b, base_col.a * t)
		var sz := _size[i]
		var kind := _shape[i]
		if kind == SHAPE_RIPPLE:
			# Dual-ring elliptical water ripple (outer primary + delayed harmonic inner ring).
			var progress := 1.0 - t
			var rx_outer := sz * lerpf(0.32, 1.05, progress)
			var ry_outer := rx_outer * 0.34
			_add_ellipse_ring(x, y, rx_outer, ry_outer, maxf(1.0, 1.85 * t), col, 14)
			var rx_inner := sz * lerpf(0.18, 0.68, progress)
			var inner_col := Color(minf(1.0, col.r + 0.14), minf(1.0, col.g + 0.10), minf(1.0, col.b + 0.08), col.a * 0.72)
			_add_ellipse_ring(x, y, rx_inner, rx_inner * 0.32, maxf(0.8, 1.25 * t), inner_col, 12)
		elif kind == SHAPE_STREAK:
			var vel := Vector2(_vx[i], _vy[i])
			var tail := vel * (0.034 if is_spark_slot else 0.026)
			if tail.length_squared() < 4.0:
				tail = Vector2(0.0, sz * 1.4)
			var head := Vector2(x, y)
			var end_pt := head - tail
			var d := head - end_pt
			var d_len := maxf(0.1, d.length())
			var perp := Vector2(-d.y, d.x) / d_len
			if is_spark_slot and not _flash_suppressed:
				_add_ellipse_disc(x, y, maxf(1.7, sz * 0.96), maxf(1.7, sz * 0.96), Color(col.r, col.g, col.b, col.a * 0.26), 7)
			var hw_head := maxf(0.65, sz * 0.36)
			var hw_tail := maxf(0.18, sz * 0.10)
			_add_quad(head - perp * hw_head, end_pt - perp * hw_tail, end_pt + perp * hw_tail, head + perp * hw_head, col)
			_add_ellipse_disc(x, y, maxf(0.95, sz * 0.44), maxf(0.95, sz * 0.44), col, 6)
		elif kind == SHAPE_SHRED:
			var c := cos(_rot[i])
			var s := sin(_rot[i])
			var hx := sz * 1.22
			var hy := sz * 0.54
			var p0 := Vector2(x + c * hx, y + s * hx)
			var p1 := Vector2(x - s * hy, y + c * hy)
			var p2 := Vector2(x - c * hx, y - s * hx)
			var p3 := Vector2(x + s * hy, y - c * hy)
			_add_quad(p0, p1, p2, p3, col)
			var hi := Color(minf(1.0, col.r + 0.16), minf(1.0, col.g + 0.16), minf(1.0, col.b + 0.14), col.a * 0.70)
			_add_tri(p0, p1, Vector2(x, y), hi)
		elif kind == SHAPE_CHIP:
			# Carved stone / bone / wood faceted polygonal chip with top bevel & underside shadow.
			var c := cos(_rot[i])
			var s := sin(_rot[i])
			var u := Vector2(c, s)
			var v := Vector2(-s, c)
			var p0 := Vector2(x, y) + u * (sz * 1.08) + v * (sz * 0.18)
			var p1 := Vector2(x, y) + u * (sz * 0.22) + v * (sz * 0.88)
			var p2 := Vector2(x, y) - u * (sz * 0.96) + v * (sz * 0.34)
			var p3 := Vector2(x, y) - u * (sz * 0.52) - v * (sz * 0.76)
			var p4 := Vector2(x, y) + u * (sz * 0.64) - v * (sz * 0.62)
			var dark := Color(col.r * 0.56, col.g * 0.56, col.b * 0.60, col.a)
			var hi := Color(minf(1.0, col.r + 0.20), minf(1.0, col.g + 0.20), minf(1.0, col.b + 0.18), col.a)
			_add_tri(p0, p1, p2, hi)
			_add_tri(p0, p2, p3, col)
			_add_tri(p0, p3, p4, dark)
		elif kind == SHAPE_SHARD:
			# Faceted salt-crystal / glass prism shard with bright specular ridge.
			var c := cos(_rot[i])
			var s := sin(_rot[i])
			var u := Vector2(c, s)
			var v := Vector2(-s, c)
			var tip_a := Vector2(x, y) + u * (sz * 1.45)
			var tip_b := Vector2(x, y) - u * (sz * 1.15)
			var side_l := Vector2(x, y) + v * (sz * 0.58)
			var side_r := Vector2(x, y) - v * (sz * 0.48)
			var spec := Color(minf(1.0, col.r + 0.22), minf(1.0, col.g + 0.22), minf(1.0, col.b + 0.22), col.a)
			var shade := Color(col.r * 0.74, col.g * 0.76, col.b * 0.86, col.a)
			_add_tri(tip_a, side_l, tip_b, spec)
			_add_tri(tip_a, tip_b, side_r, shade)
		elif kind == SHAPE_POLLEN:
			# Soft amber pollen puff / crimson-silk dust mote with gentle outer halo + warm core.
			var rad := maxf(1.1, sz * (0.72 + 0.36 * t))
			_add_ellipse_disc(x, y, rad * 1.55, rad * 1.55, Color(col.r, col.g, col.b, col.a * 0.26), 7)
			_add_ellipse_disc(x, y, rad * 0.86, rad * 0.86, col, 7)
			_add_ellipse_disc(x - rad * 0.18, y - rad * 0.18, rad * 0.40, rad * 0.40, Color(minf(1.0, col.r + 0.25), minf(1.0, col.g + 0.22), minf(1.0, col.b + 0.18), col.a * 0.90), 5)
		elif kind == SHAPE_MARK:
			# Quiet reduced-motion / reduced-flash ground contact imprint (zero bright flash).
			_add_ellipse_disc(x, y, sz, sz * 0.35, col, 10)
			_add_ellipse_ring(x, y, sz * 0.76, sz * 0.27, 1.0, Color(col.r, col.g, col.b, col.a * 0.65), 10)
		else:
			var rad := maxf(1.0, sz * (0.65 + 0.35 * t))
			_add_ellipse_disc(x, y, rad, rad, col, 7)
	last_draw_triangles = _idx.size() / 3
	if not _idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _idx, _pts, _cols)
		last_draw_batches = 1
