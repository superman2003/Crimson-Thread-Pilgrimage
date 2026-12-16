extends RefCounted
## Persistent single-node melee razor arc on Player (never under AnimatedSprite2D).
## Samples Row 1 (y = 192, 6 hand-drawn 192x192 cels) of player_contact.png with additive
## seal-tinted razor shader, supporting basic attack_1, 1.22x heavy attack_2, and R6-2
## 3-crest signature finishers & dash-slashes (crimson lunge, bell reaper wave, salt 148px beam).

const ATLAS := preload("res://assets/vfx/player_contact/player_contact.png")
const BLADE_SHADER := preload("res://shaders/blade_arc.gdshader")
const CREST_MOVESETS := preload("res://scripts/player_crest_movesets.gd")
const SILK_RIBBON := preload("res://scripts/player_silk_ribbon.gd")

const NODE_NAME := "PlayerBladeArc"
const BLADE_Z := 60
const DURATION := 0.15
const HEAVY_DURATION := 0.18
const FINISHER_DURATION := 0.18
const SALT_BEAM_SPAN := 148.0
const ROW_Y := 192.0
const CEL_SIZE := 192.0
const MIN_SPAN := 116.0
const MAX_SPAN := 138.0
const REDUCED_MAX_ALPHA := 0.40
const TRAIL_POINTS := 10
const TRAIL_LAG_A := 0.018
const TRAIL_LAG_B := 0.036

const EDGE_IVORY := Color("fffaf0")
const BRONZE_RESONANCE := Color("e09132")
const SALT_AZURE := Color("9ad4ff")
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
	SILK_RIBBON.ensure_attached(player)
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
	if player.attack_timer <= 0.0 or player.current_attack not in [&"attack_1", &"attack_2"] or not player.active_skill.is_empty():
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
	var swing_style: StringName = &"basic_1"
	var move_id: StringName = &""
	var base_span := 124.0
	var arc_span := 124.0
	var swing_duration := DURATION
	var reach_factor := 0.76
	var crest_id := "crimson"
	var reduced_flash := false
	var age := 0.0
	var sampled := false
	var current_cel := 0
	var current_alpha := 0.0
	var _pose_entered_swing := false
	var _pose_aborted := false

	var _trail_pts_a := PackedVector2Array()
	var _trail_cols_a := PackedColorArray()
	var _trail_pts_b := PackedVector2Array()
	var _trail_cols_b := PackedColorArray()
	var _converge_pts := PackedVector2Array()
	var _converge_cols := PackedColorArray()
	var _star_quad := PackedVector2Array()
	var _hex_pts := PackedVector2Array()

	func _init() -> void:
		_trail_pts_a.resize(TRAIL_POINTS)
		_trail_cols_a.resize(TRAIL_POINTS)
		_trail_pts_b.resize(TRAIL_POINTS)
		_trail_cols_b.resize(TRAIL_POINTS)
		_converge_pts.resize(6)
		_converge_cols.resize(6)
		_star_quad.resize(4)
		_hex_pts.resize(7)

	func _classify_swing(player: Node2D, computed_base_span: float) -> void:
		move_id = CREST_MOVESETS.current_move_id(player)
		var cur_atk := StringName(player.current_attack)
		var raw_step: Variant = player.get("combo_step")
		var step: int = int(raw_step) if (raw_step is int or raw_step is float) else 0
		var horiz := absf(strike_direction.y) <= 0.5
		var downward := strike_direction.y > 0.5
		var on_floor: bool = bool(player.call("is_on_floor")) if player.has_method("is_on_floor") else true

		reach_factor = 0.76
		if move_id in [&"salt_beam_finisher", &"salt_dash_flash_jab"] or (crest_id == "salt" and cur_atk == &"attack_1" and horiz and step == 2):
			swing_style = &"salt_piercing_beam"
			arc_span = SALT_BEAM_SPAN
			swing_duration = 0.16
			reach_factor = 0.84
		elif move_id in [&"crimson_finisher", &"crimson_dash_slash"] or (crest_id == "crimson" and cur_atk == &"attack_1" and horiz and step == 2):
			swing_style = &"crimson_lunge"
			arc_span = clampf(computed_base_span * 1.28, 152.0, 178.0)
			swing_duration = FINISHER_DURATION
			reach_factor = 0.84
		elif move_id == &"crimson_dive":
			swing_style = &"crimson_dive"
			arc_span = clampf(computed_base_span * 1.18, 142.0, 166.0)
			swing_duration = FINISHER_DURATION
			reach_factor = 0.80
		elif move_id == &"bell_reaper_downsmash" or (crest_id == "bell" and cur_atk == &"attack_2" and downward and not on_floor):
			swing_style = &"bell_reaper_downsmash"
			arc_span = maxf(148.0, computed_base_span * 1.24)
			swing_duration = 0.19
			reach_factor = 0.78
		elif move_id == &"bell_dash_rising_slash":
			swing_style = &"bell_rising_slash"
			arc_span = maxf(154.0, computed_base_span * 1.26)
			swing_duration = 0.19
			reach_factor = 0.80
		elif cur_atk == &"attack_2":
			swing_style = &"heavy_2"
			arc_span = computed_base_span * 1.22
			swing_duration = HEAVY_DURATION
			reach_factor = 0.78
		else:
			swing_style = &"basic_1"
			arc_span = computed_base_span
			swing_duration = DURATION
			reach_factor = 0.76

	func begin_swing(player: Node2D) -> void:
		owner_ref = weakref(player)
		swing_serial += 1
		arc_sign = 1.0 if (swing_serial % 2 == 1) else -1.0
		swing_generation = int(player.combat_effect_generation)
		var dir: Vector2 = player.current_attack_direction
		if not dir.is_finite() or dir.is_zero_approx():
			dir = Vector2(float(player.facing), 0.0)
		strike_direction = dir.normalized()
		crest_id = String(player._crest()) if player.has_method("_crest") else "crimson"
		if not SEAL_PALETTE.has(crest_id):
			crest_id = "crimson"
		var size: Vector2 = player._attack_size()
		var body_origin := Vector2(0.0, -42.0)
		var center_off: Vector2 = player._attack_center_offset()
		var reach_dist := maxf(36.0, (center_off - body_origin).length())
		base_span = clampf(88.0 + maxf(size.x, size.y) * 0.28 + reach_dist * 0.22, MIN_SPAN, MAX_SPAN)
		_classify_swing(player, base_span)
		position = body_origin + strike_direction * (reach_dist * reach_factor)
		rotation = strike_direction.angle()
		reduced_flash = bool(read_reduced.call(player))
		var sp := player.get("sprite") as AnimatedSprite2D
		_pose_entered_swing = (sp == null or not NON_SWING_POSES.has(sp.animation))
		_pose_aborted = false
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
		if _pose_aborted:
			return false
		if player == null or not is_instance_valid(player) or player.is_queued_for_deletion():
			return false
		if player.hp <= 0 or player.death_timer > 0.0 or player.hurt_timer > 0.0 or player.ui_input_locked:
			return false
		if int(player.combat_effect_generation) != swing_generation:
			return false
		if player.attack_timer <= 0.0 or not player.attack_vfx_started or player.current_attack not in [&"attack_1", &"attack_2"] or not player.active_skill.is_empty():
			return false
		if CREST_MOVESETS.current_dive_phase(player) == &"vault_flip":
			return false
		var sp := player.get("sprite") as AnimatedSprite2D
		if sp != null:
			if not NON_SWING_POSES.has(sp.animation):
				_pose_entered_swing = true
			elif _pose_entered_swing:
				return false
		return true

	func _on_player_pose_changed() -> void:
		if not active_swing:
			return
		var player: Node = owner_ref.get_ref() if owner_ref != null else null
		if player != null and is_instance_valid(player):
			var sp := player.get("sprite") as AnimatedSprite2D
			if sp != null:
				if not NON_SWING_POSES.has(sp.animation):
					_pose_entered_swing = true
				else:
					_pose_aborted = true
		if not _is_player_swing_valid(player):
			deactivate()

	static func _cel_for_age(t_sec: float, total_dur: float = DURATION) -> int:
		var scaled_t := t_sec * (DURATION / maxf(total_dur, 0.01))
		if scaled_t < 0.012:
			return 0
		if scaled_t < 0.034:
			return 1
		if scaled_t < 0.072:
			return 2
		if scaled_t < 0.102:
			return 3
		if scaled_t < 0.128:
			return 4
		return 5

	func _should_advance_hitstop_cel(player: Node) -> bool:
		if Engine.time_scale > 0.001 and Engine.time_scale < 0.95:
			return true
		return player != null and is_instance_valid(player) and bool(player.get("attack_hit_confirmed"))

	func _sync_visual_state() -> void:
		var player: Node = owner_ref.get_ref() if owner_ref != null else null
		var dur := maxf(0.05, swing_duration)
		if reduced_flash:
			current_cel = 3
			current_alpha = minf(REDUCED_MAX_ALPHA, 0.38 * clampf((dur - age) / 0.045, 0.0, 1.0))
		else:
			var hitstop_jump := 0.036 * (dur / DURATION)
			if age < hitstop_jump and _should_advance_hitstop_cel(player):
				age = hitstop_jump
			current_cel = _cel_for_age(maxf(0.0, age), dur)
			current_alpha = 0.94 * clampf((dur - age) / 0.04, 0.0, 1.0)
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
		if age >= swing_duration:
			deactivate()
			return
		var host := player as Node2D
		var body_origin := Vector2(0.0, -42.0)
		var reach_dist := maxf(36.0, (host._attack_center_offset() - body_origin).length())
		position = body_origin + strike_direction * (reach_dist * reach_factor)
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
		var dur := maxf(0.05, swing_duration)
		var progress := clampf(lag_age / dur, 0.0, 1.0)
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

	func _draw_lance_segment(x0: float, x1: float, y_mid: float, half_w: float, col: Color) -> void:
		var xm := x0 + (x1 - x0) * 0.62
		_star_quad[0] = Vector2(x1, y_mid)
		_star_quad[1] = Vector2(xm, y_mid + half_w)
		_star_quad[2] = Vector2(x0, y_mid)
		_star_quad[3] = Vector2(xm, y_mid - half_w)
		draw_colored_polygon(_star_quad, col)

	func _draw_hex_facet(center: Vector2, radius: float, rot: float, col: Color, line_w: float) -> void:
		for i in range(6):
			var ang := rot + float(i) * (TAU / 6.0)
			_hex_pts[i] = center + Vector2(cos(ang), sin(ang)) * radius
		_hex_pts[6] = _hex_pts[0]
		draw_polyline(_hex_pts, col, line_w, true)

	func _bounded_alpha(raw_a: float) -> float:
		var lim := REDUCED_MAX_ALPHA if reduced_flash else 1.0
		return clampf(minf(lim, raw_a), 0.0, 1.0)

	func _draw_crimson_lunge_arc(src: Rect2, seal_col: Color) -> void:
		var dur := maxf(0.05, swing_duration)
		var prog := clampf(age / dur, 0.0, 1.0)
		var lunge_push := lerpf(-8.0, 12.0, 1.0 - pow(1.0 - prog, 2.2))
		# Elongated forward spear-thrust razor wake
		var dest := Rect2(-arc_span * 0.44 + lunge_push, -arc_span * 0.28, arc_span * 1.04, arc_span * 0.56)
		draw_texture_rect_region(ATLAS, dest, src, Color(1.0, 1.0, 1.0, current_alpha))

		var tip_x := arc_span * 0.54 + lunge_push
		var tail_x := -arc_span * 0.46 + lunge_push * 0.4
		_draw_lance_segment(tail_x, tip_x, 0.0, 7.2, Color(seal_col.r, seal_col.g, seal_col.b, _bounded_alpha(0.74 * current_alpha)))
		if not reduced_flash:
			_draw_lance_segment(tail_x + 14.0, tip_x + 4.0, 0.0, 3.0, Color(EDGE_IVORY.r, EDGE_IVORY.g, EDGE_IVORY.b, _bounded_alpha(0.95 * current_alpha)))
			# Twin converging scarlet thread lines meeting at the spear tip
			var flank_spread := lerpf(24.0, 11.0, prog)
			for side_sign in [-1.0, 1.0]:
				var side_f: float = float(side_sign)
				for k in range(6):
					var u := float(k) / 5.0
					var px := lerpf(tail_x - 6.0, tip_x, u)
					var py: float = side_f * flank_spread * pow(1.0 - u, 1.35) * (1.0 + 0.16 * sin(u * PI))
					_converge_pts[k] = Vector2(px, py)
					var c := seal_col.lerp(EDGE_IVORY, u * u * 0.85)
					c.a = _bounded_alpha(current_alpha * (0.35 + 0.60 * sin(u * PI)))
					_converge_cols[k] = c
				draw_polyline_colors(_converge_pts, _converge_cols, 1.85, true)
			# Needle-tip star glint
			if prog < 0.85:
				var star_fade := (1.0 - prog / 0.85) * current_alpha
				var tip_pt := Vector2(tip_x, 0.0)
				_draw_star_diamond(tip_pt, 0.0, 17.5, 2.3, Color(seal_col.r, seal_col.g, seal_col.b, _bounded_alpha(0.84 * star_fade)))
				_draw_star_diamond(tip_pt, 0.0, 12.5, 1.3, Color(EDGE_IVORY.r, EDGE_IVORY.g, EDGE_IVORY.b, _bounded_alpha(0.98 * star_fade)))
				_draw_star_diamond(tip_pt, PI * 0.5, 10.5, 1.25, Color(EDGE_IVORY.r, EDGE_IVORY.g, EDGE_IVORY.b, _bounded_alpha(0.90 * star_fade)))
				_draw_star_diamond(tip_pt, PI * 0.25, 6.5, 0.95, Color(seal_col.r, seal_col.g, seal_col.b, _bounded_alpha(0.75 * star_fade)))
				_draw_star_diamond(tip_pt, -PI * 0.25, 6.5, 0.95, Color(seal_col.r, seal_col.g, seal_col.b, _bounded_alpha(0.75 * star_fade)))

	func _draw_bell_wave_arc(src: Rect2, seal_col: Color, is_rising: bool) -> void:
		var dur := maxf(0.05, swing_duration)
		var prog := clampf(age / dur, 0.0, 1.0)
		# Broad burnished-gold bell-wave double arc (>= 148px wide span)
		var outer_w := arc_span * (0.96 if not is_rising else 1.02)
		var outer_h := arc_span * (1.08 if not is_rising else 1.04)
		var outer_dest := Rect2(-outer_w * 0.5, -outer_h * 0.5, outer_w, outer_h)
		draw_texture_rect_region(ATLAS, outer_dest, src, Color(1.0, 1.0, 1.0, current_alpha))

		var inner_scale := 0.78
		var inner_dest := Rect2(-outer_w * inner_scale * 0.5 - 10.0, -outer_h * inner_scale * 0.5, outer_w * inner_scale, outer_h * inner_scale)
		draw_texture_rect_region(ATLAS, inner_dest, src, Color(BRONZE_RESONANCE.r, BRONZE_RESONANCE.g, BRONZE_RESONANCE.b, _bounded_alpha(current_alpha * (0.62 if not reduced_flash else 0.35))))

		# Resonant concentric bronze shock-arcs
		var ease_p := 1.0 - pow(1.0 - prog, 2.2)
		var r_primary := lerpf(arc_span * 0.34, arc_span * 0.52, ease_p)
		var r_secondary := lerpf(arc_span * 0.24, arc_span * 0.41, ease_p)
		var arc_half := 1.16 if not is_rising else 1.24
		var center_shift := Vector2(-arc_span * 0.06, -6.0 if is_rising else 0.0)
		var shock_fade := (1.0 - prog * 0.75) * current_alpha
		draw_arc(center_shift, r_primary, -arc_half, arc_half, 24, Color(seal_col.r, seal_col.g, seal_col.b, _bounded_alpha(0.76 * shock_fade)), lerpf(3.0, 1.2, prog), true)
		if not reduced_flash:
			draw_arc(center_shift, r_secondary, -arc_half * 0.88, arc_half * 0.88, 20, Color(BRONZE_RESONANCE.r, BRONZE_RESONANCE.g, BRONZE_RESONANCE.b, _bounded_alpha(0.68 * shock_fade)), lerpf(2.2, 0.9, prog), true)
			draw_arc(center_shift, r_primary + 4.5, -arc_half * 0.65, arc_half * 0.65, 16, Color(EDGE_IVORY.r, EDGE_IVORY.g, EDGE_IVORY.b, _bounded_alpha(0.82 * shock_fade)), 1.25, true)
			_fill_silk_trail(_trail_pts_a, _trail_cols_a, age, arc_span * 0.40, arc_span * 0.48, -arc_span * 0.02, seal_col, 0.68 * current_alpha)
			draw_polyline_colors(_trail_pts_a, _trail_cols_a, 2.4, true)

	func _draw_salt_piercing_beam(src: Rect2, seal_col: Color) -> void:
		var dur := maxf(0.05, swing_duration)
		var prog := clampf(age / dur, 0.0, 1.0)
		# Razor-thin 148px crystalline silver-white piercing beam
		var half_span := SALT_BEAM_SPAN * 0.5
		var x0 := -half_span + 6.0
		var x1 := half_span + 6.0
		var compressed_dest := Rect2(x0, -16.0, SALT_BEAM_SPAN, 32.0)
		draw_texture_rect_region(ATLAS, compressed_dest, src, Color(1.0, 1.0, 1.0, _bounded_alpha(current_alpha * 0.78)))

		var sheath_w := lerpf(6.4, 2.6, prog)
		var core_w := lerpf(2.8, 1.0, prog)
		_draw_lance_segment(x0, x1, 0.0, sheath_w, Color(SALT_AZURE.r, SALT_AZURE.g, SALT_AZURE.b, _bounded_alpha(0.76 * current_alpha)))
		_draw_lance_segment(x0 + 8.0, x1 + 2.0, 0.0, core_w, Color(EDGE_IVORY.r, EDGE_IVORY.g, EDGE_IVORY.b, _bounded_alpha(0.96 * current_alpha)))

		# Hexagonal salt-glyph refraction facets spaced along the 148px needle axis
		var facet_xs := [-26.0, 14.0, 52.0]
		var facet_radii := [7.5, 9.8, 6.8]
		for idx in range(3):
			var fx := float(facet_xs[idx]) + prog * 8.0
			var fr := float(facet_radii[idx]) * (0.85 + 0.30 * sin(prog * PI))
			var frot := prog * 0.9 * (1.0 if idx % 2 == 0 else -1.0)
			var facet_col := seal_col if idx != 1 else EDGE_IVORY
			var fa := _bounded_alpha((0.82 if not reduced_flash else 0.36) * current_alpha * (1.0 - 0.55 * prog))
			_draw_hex_facet(Vector2(fx, 0.0), fr, frot, Color(facet_col.r, facet_col.g, facet_col.b, fa), 1.45)
			if not reduced_flash:
				_draw_star_diamond(Vector2(fx, 0.0), PI * 0.5, fr * 0.75, 0.9, Color(EDGE_IVORY.r, EDGE_IVORY.g, EDGE_IVORY.b, fa * 0.75))

		if not reduced_flash and prog < 0.85:
			var tip_fade := (1.0 - prog / 0.85) * current_alpha
			var tip_pt := Vector2(x1, 0.0)
			_draw_star_diamond(tip_pt, 0.0, 15.0, 1.9, Color(SALT_AZURE.r, SALT_AZURE.g, SALT_AZURE.b, _bounded_alpha(0.86 * tip_fade)))
			_draw_star_diamond(tip_pt, 0.0, 10.5, 1.1, Color(EDGE_IVORY.r, EDGE_IVORY.g, EDGE_IVORY.b, _bounded_alpha(0.98 * tip_fade)))
			_draw_star_diamond(tip_pt, PI * 0.5, 9.0, 1.0, Color(EDGE_IVORY.r, EDGE_IVORY.g, EDGE_IVORY.b, _bounded_alpha(0.90 * tip_fade)))

	func _draw_heavy_cleave_arc(src: Rect2, seal_col: Color) -> void:
		var dest := Rect2(-arc_span * 0.5, -arc_span * 0.5, arc_span, arc_span)
		draw_texture_rect_region(ATLAS, dest, src, Color(1.0, 1.0, 1.0, current_alpha))
		if not reduced_flash:
			var inner := arc_span * 0.88
			draw_texture_rect_region(ATLAS, Rect2(-inner * 0.5 - 5.0, -inner * 0.5, inner, inner), src, Color(seal_col.r, seal_col.g, seal_col.b, 0.42 * current_alpha))
			# Heavier twin trailing silk ribbons
			_fill_silk_trail(_trail_pts_a, _trail_cols_a, age, arc_span * 0.39, arc_span * 0.45, -arc_span * 0.01, seal_col, 0.76 * current_alpha)
			draw_polyline_colors(_trail_pts_a, _trail_cols_a, 2.7, true)
			if age >= TRAIL_LAG_A:
				_fill_silk_trail(_trail_pts_b, _trail_cols_b, age - TRAIL_LAG_A, arc_span * 0.32, arc_span * 0.39, -arc_span * 0.05, seal_col.lerp(EDGE_IVORY, 0.35), 0.72 * current_alpha)
				draw_polyline_colors(_trail_pts_b, _trail_cols_b, 2.3, true)
			var dur := maxf(0.05, swing_duration)
			if age < dur * 0.78:
				var tip_t := clampf(age / (dur * 0.78), 0.0, 1.0)
				var tip_theta := lerpf(-0.82, 0.98, 1.0 - pow(1.0 - tip_t, 2.0))
				var tip_pos := Vector2(-arc_span * 0.02 + cos(tip_theta) * arc_span * 0.38, sin(tip_theta) * arc_span * 0.43)
				var star_fade := (1.0 - tip_t) * current_alpha
				var tangent := tip_theta + PI * 0.5
				_draw_star_diamond(tip_pos, tangent, arc_span * 0.095, 2.2, Color(seal_col.r, seal_col.g, seal_col.b, 0.80 * star_fade))
				_draw_star_diamond(tip_pos, tangent, arc_span * 0.072, 1.3, Color(EDGE_IVORY.r, EDGE_IVORY.g, EDGE_IVORY.b, 0.96 * star_fade))
				_draw_star_diamond(tip_pos, tangent + PI * 0.5, arc_span * 0.045, 1.1, Color(EDGE_IVORY.r, EDGE_IVORY.g, EDGE_IVORY.b, 0.86 * star_fade))

	func _draw() -> void:
		if not active_swing or not visible or current_alpha <= 0.001:
			return
		var player: Node = owner_ref.get_ref() if owner_ref != null else null
		if not _is_player_swing_valid(player):
			return
		var src := Rect2(float(current_cel) * CEL_SIZE, ROW_Y, CEL_SIZE, CEL_SIZE)
		var seal_col: Color = SEAL_PALETTE.get(crest_id, SEAL_PALETTE["crimson"])
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, arc_sign))

		if swing_style in [&"crimson_lunge", &"crimson_dive"]:
			_draw_crimson_lunge_arc(src, seal_col)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			return
		if swing_style == &"bell_reaper_downsmash":
			_draw_bell_wave_arc(src, seal_col, false)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			return
		if swing_style == &"bell_rising_slash":
			_draw_bell_wave_arc(src, seal_col, true)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			return
		if swing_style == &"salt_piercing_beam":
			_draw_salt_piercing_beam(src, seal_col)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			return
		if swing_style == &"heavy_2":
			_draw_heavy_cleave_arc(src, seal_col)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			return

		var dest := Rect2(-arc_span * 0.5, -arc_span * 0.5, arc_span, arc_span)
		draw_texture_rect_region(ATLAS, dest, src, Color(1.0, 1.0, 1.0, current_alpha))

		if not reduced_flash:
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
