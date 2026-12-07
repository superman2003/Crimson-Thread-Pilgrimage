extends RefCounted
## Persistent single-node basic-attack crescent slash on Player (never under AnimatedSprite2D).
## Samples Row 1 (y = 192, 6 hand-drawn 192x192 cels) of player_contact.png with additive
## seal-tinted razor shader, alternating combo parity, and two lagging inner-arc silk trails.

const ATLAS := preload("res://assets/vfx/player_contact/player_contact.png")
const BLADE_SHADER := preload("res://shaders/blade_arc.gdshader")

const NODE_NAME := "PlayerBladeArc"
const BLADE_Z := 60
const DURATION := 0.15
const ROW_Y := 192.0
const CEL_SIZE := 192.0
const MIN_SPAN := 116.0
const MAX_SPAN := 138.0
const REDUCED_MAX_ALPHA := 0.40
const TRAIL_POINTS := 10
const TRAIL_LAG_A := 0.018
const TRAIL_LAG_B := 0.036

const EDGE_IVORY := Color("fffaf0")
const SEAL_PALETTE := {
	"crimson": Color("ff3b56"),
	"bell": Color("ffd275"),
	"salt": Color("dce8ff"),
}
const NON_SWING_POSES := [
	&"idle", &"settle", &"anticipation", &"hurt", &"death",
	&"heal", &"dash", &"guard", &"wall_slide", &"phase",
	&"land", &"turn", &"run",
]

static var _material_cache: Dictionary = {}


static func material_for(crest: String, is_reduced: bool) -> ShaderMaterial:
	var safe_crest := crest if SEAL_PALETTE.has(crest) else "crimson"
	var key := safe_crest + ("_reduced" if is_reduced else "_vivid")
	var cached: ShaderMaterial = _material_cache.get(key)
	if cached != null:
		return cached
	var mat := ShaderMaterial.new()
	mat.shader = BLADE_SHADER
	mat.set_shader_parameter("edge_color", EDGE_IVORY)
	mat.set_shader_parameter("seal_color", SEAL_PALETTE[safe_crest])
	mat.set_shader_parameter("edge_boost", 0.0 if is_reduced else 1.32)
	mat.set_shader_parameter("reduced_flash", 1.0 if is_reduced else 0.0)
	_material_cache[key] = mat
	return mat


static func is_reduced_flash(player: Node) -> bool:
	if player == null or not is_instance_valid(player):
		return false
	if player.has_method("_reduced_flash_enabled") and bool(player.call("_reduced_flash_enabled")):
		return true
	var prefs: Variant = player.get_meta("accessibility", {})
	if prefs is Dictionary and not bool(prefs.get("flash_enabled", true)):
		return true
	var feel_node: Variant = player.get("feel")
	if feel_node is Object and is_instance_valid(feel_node) and feel_node.get("_flash_enabled") == false:
		return true
	if player.is_inside_tree():
		var a11y := player.get_tree().root.get_node_or_null("AccessibilityState")
		if a11y != null and (a11y.get("reduced_flash") == true or a11y.get("flash_enabled") == false):
			return true
	return false


static func ensure_attached(player: Node2D) -> PlayerBladeArc:
	var existing := player.get_node_or_null(NODE_NAME) as PlayerBladeArc
	if existing != null:
		return existing
	var arc := PlayerBladeArc.new()
	arc.name = NODE_NAME
	arc.z_as_relative = false
	arc.z_index = BLADE_Z
	arc.visible = false
	arc.owner_ref = weakref(player)
	arc.read_reduced = is_reduced_flash
	arc.select_material = material_for
	player.add_child(arc)
	var sp := player.get("sprite") as AnimatedSprite2D
	if sp != null:
		if not sp.animation_changed.is_connected(arc._on_player_pose_changed):
			sp.animation_changed.connect(arc._on_player_pose_changed)
		if not sp.frame_changed.is_connected(arc._on_player_pose_changed):
			sp.frame_changed.connect(arc._on_player_pose_changed)
	return arc


static func trigger(player: Node) -> PlayerBladeArc:
	if player == null or not is_instance_valid(player) or not (player is Node2D):
		return null
	if not player.is_inside_tree() or player.is_queued_for_deletion():
		return null
	if player.hp <= 0 or player.death_timer > 0.0 or player.hurt_timer > 0.0 or player.ui_input_locked:
		return null
	if player.attack_timer <= 0.0 or player.current_attack != &"attack_1" or not player.active_skill.is_empty():
		return null
	var host := player as Node2D
	var arc := ensure_attached(host)
	arc.begin_swing(host)
	return arc


class PlayerBladeArc extends Node2D:
	var owner_ref: WeakRef
	var read_reduced: Callable
	var select_material: Callable
	var active_swing := false
	var swing_serial := 0
	var arc_sign := 1.0
	var swing_generation := -1
	var strike_direction := Vector2.RIGHT
	var arc_span := 124.0
	var crest_id := "crimson"
	var reduced_flash := false
	var age := 0.0
	var sampled := false
	var current_cel := 0
	var current_alpha := 0.0

	var _trail_pts_a := PackedVector2Array()
	var _trail_cols_a := PackedColorArray()
	var _trail_pts_b := PackedVector2Array()
	var _trail_cols_b := PackedColorArray()
	var _star_quad := PackedVector2Array()

	func _init() -> void:
		_trail_pts_a.resize(TRAIL_POINTS)
		_trail_cols_a.resize(TRAIL_POINTS)
		_trail_pts_b.resize(TRAIL_POINTS)
		_trail_cols_b.resize(TRAIL_POINTS)
		_star_quad.resize(4)

	func begin_swing(player: Node2D) -> void:
		owner_ref = weakref(player)
		swing_serial += 1
		arc_sign = 1.0 if (swing_serial % 2 == 1) else -1.0
		swing_generation = int(player.combat_effect_generation)
		var dir: Vector2 = player.current_attack_direction
		if not dir.is_finite() or dir.is_zero_approx():
			dir = Vector2(float(player.facing), 0.0)
		strike_direction = dir.normalized()
		var size: Vector2 = player._attack_size()
		var body_origin := Vector2(0.0, -42.0)
		var center_off: Vector2 = player._attack_center_offset()
		var reach_dist := maxf(36.0, (center_off - body_origin).length())
		arc_span = clampf(88.0 + maxf(size.x, size.y) * 0.28 + reach_dist * 0.22, MIN_SPAN, MAX_SPAN)
		position = body_origin + strike_direction * (reach_dist * 0.76)
		rotation = strike_direction.angle()
		crest_id = String(player._crest()) if player.has_method("_crest") else "crimson"
		if not SEAL_PALETTE.has(crest_id):
			crest_id = "crimson"
		reduced_flash = bool(read_reduced.call(player))
		age = 0.0
		sampled = false
		active_swing = true
		_sync_visual_state()
		visible = true
		queue_redraw()

	func deactivate() -> void:
		active_swing = false
		age = 0.0
		sampled = false
		current_alpha = 0.0
		if visible:
			visible = false
			queue_redraw()

	func _is_player_swing_valid(player: Node) -> bool:
		if player == null or not is_instance_valid(player) or player.is_queued_for_deletion():
			return false
		if player.hp <= 0 or player.death_timer > 0.0 or player.hurt_timer > 0.0 or player.ui_input_locked:
			return false
		if int(player.combat_effect_generation) != swing_generation:
			return false
		if player.attack_timer <= 0.0 or not player.attack_vfx_started or player.current_attack != &"attack_1" or not player.active_skill.is_empty():
			return false
		var sp := player.get("sprite") as AnimatedSprite2D
		if sp != null and NON_SWING_POSES.has(sp.animation):
			return false
		return true

	func _on_player_pose_changed() -> void:
		if not active_swing:
			return
		var player: Node = owner_ref.get_ref() if owner_ref != null else null
		if not _is_player_swing_valid(player):
			deactivate()

	static func _cel_for_age(t_sec: float) -> int:
		if t_sec < 0.012:
			return 0
		if t_sec < 0.034:
			return 1
		if t_sec < 0.072:
			return 2
		if t_sec < 0.102:
			return 3
		if t_sec < 0.128:
			return 4
		return 5

	func _should_advance_hitstop_cel(player: Node) -> bool:
		if Engine.time_scale > 0.001 and Engine.time_scale < 0.95:
			return true
		return player != null and is_instance_valid(player) and bool(player.get("attack_hit_confirmed"))

	func _sync_visual_state() -> void:
		var player: Node = owner_ref.get_ref() if owner_ref != null else null
		if reduced_flash:
			current_cel = 3
			current_alpha = minf(REDUCED_MAX_ALPHA, 0.38 * clampf((DURATION - age) / 0.045, 0.0, 1.0))
		else:
			if age < 0.036 and _should_advance_hitstop_cel(player):
				age = 0.036
			current_cel = _cel_for_age(maxf(0.0, age))
			current_alpha = 0.94 * clampf((DURATION - age) / 0.04, 0.0, 1.0)
		var mat: ShaderMaterial = select_material.call(crest_id, reduced_flash)
		if material != mat:
			material = mat

	func _process(delta: float) -> void:
		if not active_swing:
			if visible:
				visible = false
			return
		var player: Node = owner_ref.get_ref() if owner_ref != null else null
		if not _is_player_swing_valid(player):
			deactivate()
			return
		var wall_dt := maxf(0.0, delta) / maxf(Engine.time_scale, 0.001) if is_finite(delta) else 0.0
		if sampled:
			age += wall_dt
		else:
			sampled = true
		if age >= DURATION:
			deactivate()
			return
		var host := player as Node2D
		var body_origin := Vector2(0.0, -42.0)
		var reach_dist := maxf(36.0, (host._attack_center_offset() - body_origin).length())
		position = body_origin + strike_direction * (reach_dist * 0.76)
		reduced_flash = bool(read_reduced.call(player))
		_sync_visual_state()
		queue_redraw()

	func _fill_silk_trail(
		pts: PackedVector2Array,
		cols: PackedColorArray,
		lag_age: float,
		rx: float,
		ry: float,
		center_shift_x: float,
		seal_col: Color,
		peak_alpha: float
	) -> void:
		var progress := clampf(lag_age / DURATION, 0.0, 1.0)
		var sweep_head := lerpf(-0.92, 1.06, 1.0 - pow(1.0 - progress, 2.1))
		var arc_len := lerpf(0.95, 1.48, sin(progress * PI))
		var sweep_tail := sweep_head - arc_len
		var life_fade := clampf(1.0 - pow(progress, 1.75), 0.0, 1.0)
		for i in range(TRAIL_POINTS):
			var u := float(i) / float(TRAIL_POINTS - 1)
			var theta := lerpf(sweep_tail, sweep_head, u)
			pts[i] = Vector2(center_shift_x + cos(theta) * rx, sin(theta) * ry)
			var profile := sin(u * PI) * (0.45 + 0.55 * u)
			var col := seal_col.lerp(EDGE_IVORY, u * u * 0.82)
			col.a = peak_alpha * life_fade * profile
			cols[i] = col

	func _draw_star_diamond(center: Vector2, dir_angle: float, half_len: float, half_w: float, col: Color) -> void:
		var ux := Vector2(cos(dir_angle), sin(dir_angle))
		var uy := Vector2(-ux.y, ux.x)
		_star_quad[0] = center + ux * half_len
		_star_quad[1] = center + uy * half_w
		_star_quad[2] = center - ux * half_len
		_star_quad[3] = center - uy * half_w
		draw_colored_polygon(_star_quad, col)

	func _draw() -> void:
		if not active_swing or not visible or current_alpha <= 0.001:
			return
		var player: Node = owner_ref.get_ref() if owner_ref != null else null
		if not _is_player_swing_valid(player):
			return
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, arc_sign))
		var dest := Rect2(-arc_span * 0.5, -arc_span * 0.5, arc_span, arc_span)
		var src := Rect2(float(current_cel) * CEL_SIZE, ROW_Y, CEL_SIZE, CEL_SIZE)
		draw_texture_rect_region(ATLAS, dest, src, Color(1.0, 1.0, 1.0, current_alpha))

		if not reduced_flash:
			var seal_col: Color = SEAL_PALETTE.get(crest_id, SEAL_PALETTE["crimson"])
			if age < 0.095:
				_fill_silk_trail(
					_trail_pts_a,
					_trail_cols_a,
					age,
					arc_span * 0.35,
					arc_span * 0.42,
					-arc_span * 0.01,
					seal_col,
					0.52 * current_alpha
				)
				draw_polyline_colors(_trail_pts_a, _trail_cols_a, 1.5, true)
			if age >= TRAIL_LAG_A:
				_fill_silk_trail(
					_trail_pts_a,
					_trail_cols_a,
					age - TRAIL_LAG_A,
					arc_span * 0.30,
					arc_span * 0.38,
					-arc_span * 0.04,
					seal_col,
					0.64 * current_alpha
				)
				draw_polyline_colors(_trail_pts_a, _trail_cols_a, 1.6, true)
			if age >= TRAIL_LAG_B:
				_fill_silk_trail(
					_trail_pts_b,
					_trail_cols_b,
					age - TRAIL_LAG_B,
					arc_span * 0.24,
					arc_span * 0.32,
					-arc_span * 0.08,
					seal_col,
					0.36 * current_alpha
				)
				draw_polyline_colors(_trail_pts_b, _trail_cols_b, 1.1, true)
			if age < 0.115:
				var tip_t := clampf(age / 0.115, 0.0, 1.0)
				var tip_theta := lerpf(-0.78, 0.96, 1.0 - pow(1.0 - tip_t, 2.0))
				var tip_pos := Vector2(-arc_span * 0.02 + cos(tip_theta) * arc_span * 0.37, sin(tip_theta) * arc_span * 0.42)
				var star_fade := (1.0 - tip_t) * current_alpha
				var tangent := tip_theta + PI * 0.5
				_draw_star_diamond(tip_pos, tangent, arc_span * 0.085, 1.7, Color(seal_col.r, seal_col.g, seal_col.b, 0.72 * star_fade))
				_draw_star_diamond(tip_pos, tangent, arc_span * 0.065, 1.05, Color(EDGE_IVORY.r, EDGE_IVORY.g, EDGE_IVORY.b, 0.95 * star_fade))
				_draw_star_diamond(tip_pos, tangent + PI * 0.5, arc_span * 0.038, 0.95, Color(EDGE_IVORY.r, EDGE_IVORY.g, EDGE_IVORY.b, 0.82 * star_fade))

		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
