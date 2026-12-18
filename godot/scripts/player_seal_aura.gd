extends Node2D
## Diegetic on-body seal aura (single zero-GC custom _draw Node2D, relative z=1).
## Attached directly to Player (never under AnimatedSprite2D), outside Line2D
## and secondary/action-trace pools. Draws zero pixels whenever all seal stacks
## and post-heal buff timers are inactive or the Player is dead/hidden, dims
## during Lantern Phase / respawn reveal, and sleeps while idle or UI-locked.

const AURA_Z := 1
const PHASE_ALPHA_SCALE := 0.25
const CRIMSON_BEAD := Color(0.95, 0.30, 0.36, 0.92)
const CRIMSON_GOLD := Color(0.98, 0.82, 0.44, 0.95)
const CRIMSON_GLOW := Color(0.95, 0.36, 0.38, 0.32)
const CRIMSON_RING := Color(0.96, 0.56, 0.40, 0.58)
const CRIMSON_RING_INNER := Color(1.0, 0.90, 0.62, 0.72)
const CRIMSON_EYE := Color(0.32, 0.06, 0.11, 0.90)
const BRONZE_ARC := Color(0.86, 0.64, 0.32, 0.78)
const BRONZE_BEVEL := Color(0.46, 0.31, 0.14, 0.68)
const BRONZE_FULL := Color(1.0, 0.86, 0.48, 0.92)
const BRONZE_GLOW := Color(0.96, 0.76, 0.38, 0.34)
const SPEED_WIND := Color(1.0, 0.93, 0.82, 0.68)
const STABILITY_ARC := Color(0.90, 0.68, 0.34, 0.80)
const WARD_IRON := Color(0.28, 0.25, 0.24, 0.88)

var owner_ref: WeakRef = null
var crest_id := "crimson"
var line_stacks := 0
var bell_pressure := 0
var heal_speed_timer := 0.0
var heal_stability_timer := 0.0
var facing := 1
var reduced_flash := false
var phase_active := false
var visibility_alpha := 1.0
var ui_locked := false
var clock := 0.0
var full_pulse := 0.0
var ready_chime_count := 0
var redraw_serial := 0
var _prev_line_stacks := 0
var _prev_bell_pressure := 0
var _prev_crest := ""
var _initialized := false


func _ready() -> void:
	z_as_relative = true
	z_index = AURA_Z
	visible = false
	set_process(false)


func _request_redraw() -> void:
	redraw_serial += 1
	queue_redraw()


func _sync_process_state() -> void:
	set_process(visible and not ui_locked and (not reduced_flash or full_pulse > 0.0))


func set_paused(player: Node, paused: bool) -> void:
	ui_locked = paused
	if not paused and is_instance_valid(player) and not player.is_queued_for_deletion():
		sync_state(player, false, false)
	else:
		_sync_process_state()


func _compute_visibility_alpha(player: Node) -> float:
	var alpha := 1.0
	var reveal_timer := float(player.respawn_reveal_timer)
	if reveal_timer > 0.0:
		var reveal_total := maxf(0.01, float(player.RESPAWN_REVEAL_SECONDS))
		alpha = minf(alpha, clampf(1.0 - reveal_timer / reveal_total, 0.0, 1.0))
	if player.flash_material is ShaderMaterial:
		var raw_pres: Variant = (player.flash_material as ShaderMaterial).get_shader_parameter("presentation_alpha")
		if raw_pres is float or raw_pres is int:
			alpha = minf(alpha, clampf(float(raw_pres), 0.0, 1.0))
	if bool(player.phase_active):
		alpha *= PHASE_ALPHA_SCALE
	return clampf(alpha, 0.0, 1.0)


func has_active_aura() -> bool:
	return (crest_id == "crimson" and line_stacks > 0) \
		or (crest_id == "bell" and bell_pressure > 0) \
		or heal_speed_timer > 0.0 \
		or heal_stability_timer > 0.0


func reset_visuals() -> void:
	line_stacks = 0
	bell_pressure = 0
	heal_speed_timer = 0.0
	heal_stability_timer = 0.0
	full_pulse = 0.0
	_prev_line_stacks = 0
	_prev_bell_pressure = 0
	if visible:
		visible = false
		_request_redraw()
	_sync_process_state()


func sync_state(player: Node, allow_chime: bool = true, force_ready: bool = false) -> void:
	if not is_instance_valid(player) or player.is_queued_for_deletion():
		visible = false
		set_process(false)
		queue_free()
		return
	owner_ref = weakref(player)
	if int(player.hp) <= 0 or float(player.death_timer) > 0.0:
		reset_visuals()
		_prev_crest = player._crest()
		_initialized = true
		return
	var next_crest: String = player._crest()
	var mech_ready: bool = player._seal_mechanism_ready()
	var next_line: int = clampi(int(player.line_stacks), 0, 3) if next_crest == "crimson" and mech_ready else 0
	var next_bell: int = clampi(int(player.bell_pressure), 0, 2) if next_crest == "bell" and mech_ready else 0
	var next_speed: float = maxf(0.0, float(player.heal_speed_timer))
	var next_stab: float = maxf(0.0, float(player.heal_stability_timer))
	var next_reduced: bool = not bool(player._accessibility().get("flash_enabled", true))
	var next_facing: int = -1 if int(player.facing) < 0 else 1
	var next_phase: bool = bool(player.phase_active)
	var next_vis_alpha := _compute_visibility_alpha(player)
	ui_locked = bool(player.ui_input_locked)

	var same_crest := _initialized and next_crest == _prev_crest
	var crimson_reached_full := next_crest == "crimson" and next_line >= 3 and ((same_crest and _prev_line_stacks < 3) or (force_ready and _prev_line_stacks < 3))
	var bell_reached_full := next_crest == "bell" and next_bell >= 2 and ((same_crest and _prev_bell_pressure < 2) or (force_ready and _prev_bell_pressure < 2))
	if allow_chime and crimson_reached_full:
		full_pulse = 0.0 if next_reduced else 1.0
		ready_chime_count += 1
		player._play_sfx("pogo", -11.0, 1.35, "player_seal_ready", 2)
	elif allow_chime and bell_reached_full:
		full_pulse = 0.0 if next_reduced else 1.0
		ready_chime_count += 1
		player._play_sfx("pogo", -10.5, 0.92, "player_seal_ready", 2)

	if not same_crest:
		full_pulse = 0.0
	if next_reduced:
		full_pulse = 0.0

	var changed := crest_id != next_crest or line_stacks != next_line or bell_pressure != next_bell \
		or (heal_speed_timer > 0.0) != (next_speed > 0.0) or (heal_stability_timer > 0.0) != (next_stab > 0.0) \
		or reduced_flash != next_reduced or facing != next_facing \
		or phase_active != next_phase or not is_equal_approx(visibility_alpha, next_vis_alpha)
	crest_id = next_crest
	line_stacks = next_line
	bell_pressure = next_bell
	heal_speed_timer = next_speed
	heal_stability_timer = next_stab
	reduced_flash = next_reduced
	facing = next_facing
	phase_active = next_phase
	visibility_alpha = next_vis_alpha
	_prev_line_stacks = next_line
	_prev_bell_pressure = next_bell
	_prev_crest = next_crest
	_initialized = true

	var active := has_active_aura() and visibility_alpha > 0.01
	if not active:
		if not has_active_aura():
			full_pulse = 0.0
		if visible:
			visible = false
			_request_redraw()
		_sync_process_state()
		return
	var was_hidden := not visible
	visible = true
	_sync_process_state()
	if was_hidden or changed:
		_request_redraw()


func _process(delta: float) -> void:
	var player: Node = owner_ref.get_ref() if owner_ref != null else null
	if not is_instance_valid(player) or player.is_queued_for_deletion():
		visible = false
		set_process(false)
		queue_free()
		return
	if int(player.hp) <= 0 or float(player.death_timer) > 0.0:
		reset_visuals()
		return
	if bool(player.ui_input_locked):
		ui_locked = true
		_sync_process_state()
		return
	if not player.is_physics_processing() or bool(player.phase_active) != phase_active or (line_stacks > 0 and int(player.line_stacks) == 0):
		sync_state(player, false, false)
	if not visible:
		_sync_process_state()
		return
	if not reduced_flash and is_finite(delta) and delta > 0.0:
		clock += delta
		if full_pulse > 0.0:
			full_pulse = maxf(0.0, full_pulse - delta * 3.2)
		_request_redraw()
	elif full_pulse > 0.0:
		full_pulse = 0.0
		_sync_process_state()
		_request_redraw()
	else:
		_sync_process_state()


func _draw() -> void:
	if not visible or not has_active_aura() or visibility_alpha <= 0.01:
		return
	var alpha_scale := (0.55 if reduced_flash else 1.0) * visibility_alpha
	if crest_id == "crimson" and line_stacks > 0:
		_draw_crimson_aura(alpha_scale)
	elif crest_id == "bell" and bell_pressure > 0:
		_draw_bell_aura(alpha_scale)
	if heal_speed_timer > 0.0:
		_draw_speed_wind(alpha_scale)
	if heal_stability_timer > 0.0:
		_draw_stability_arc(alpha_scale)


func _draw_crimson_aura(alpha_scale: float) -> void:
	var center := Vector2(0.0, -44.0)
	var full := line_stacks >= 3
	var base_angle := 0.0 if reduced_flash else clock * (2.6 if full else 1.85)
	# Delicate figure-eight silk-thread arcs interwoven across the torso.
	var weave_phase := 0.0 if reduced_flash else clock * 1.35
	var weave_steps := 16 if full else (12 if line_stacks == 2 else 8)
	var weave_span := TAU if full else (PI * 1.45 if line_stacks == 2 else PI * 0.95)
	var silk_pts := PackedVector2Array()
	for s in range(weave_steps + 1):
		var u := weave_phase + float(s) / float(weave_steps) * weave_span
		silk_pts.append(center + Vector2(cos(u) * 24.5, sin(u * 2.0) * 8.2))
	var silk_alpha := (0.62 if full else 0.44) * alpha_scale
	draw_polyline(silk_pts, Color(CRIMSON_BEAD.r, CRIMSON_BEAD.g, CRIMSON_BEAD.b, silk_alpha), 1.4)
	if line_stacks >= 2:
		var gold_pts := PackedVector2Array()
		for s in range(weave_steps + 1):
			var u := -weave_phase * 0.8 + PI * 0.5 + float(s) / float(weave_steps) * weave_span
			gold_pts.append(center + Vector2(cos(u) * 21.5, sin(u * 2.0) * 6.4))
		draw_polyline(gold_pts, Color(CRIMSON_GOLD.r, CRIMSON_GOLD.g, CRIMSON_GOLD.b, (0.58 if full else 0.36) * alpha_scale), 1.1)
	if full:
		var pulse_grow := full_pulse * 4.0 if not reduced_flash else 0.0
		var ring_alpha := clampf((CRIMSON_RING.a + full_pulse * 0.24) * alpha_scale, 0.0, 0.92 * alpha_scale)
		var inner_alpha := clampf((CRIMSON_RING_INNER.a + full_pulse * 0.20) * alpha_scale, 0.0, 0.95 * alpha_scale)
		draw_set_transform(center, 0.0, Vector2(1.0, 0.52))
		draw_arc(Vector2.ZERO, 24.5 + pulse_grow, 0.0, TAU, 28, Color(CRIMSON_RING.r, CRIMSON_RING.g, CRIMSON_RING.b, ring_alpha), 2.2)
		draw_arc(Vector2.ZERO, 22.0 + pulse_grow * 0.6, 0.0, TAU, 24, Color(CRIMSON_RING_INNER.r, CRIMSON_RING_INNER.g, CRIMSON_RING_INNER.b, inner_alpha), 1.1)
		draw_set_transform(Vector2.ZERO)
		# Auric crown-stitch halo perched above the shoulders at max stacks.
		var crown_center := Vector2(0.0, -64.0)
		var crown_r := 14.0 + pulse_grow * 0.4
		draw_arc(crown_center, crown_r, PI + 0.55, TAU - 0.55, 16, Color(CRIMSON_GOLD.r, CRIMSON_GOLD.g, CRIMSON_GOLD.b, inner_alpha), 1.7)
		var pip_col := Color(CRIMSON_RING_INNER.r, CRIMSON_RING_INNER.g, CRIMSON_RING_INNER.b, inner_alpha)
		for offset_ang in [-0.55, 0.0, 0.55]:
			var ca := -PI * 0.5 + float(offset_ang)
			var cp := crown_center + Vector2(cos(ca) * (crown_r + 1.4), sin(ca) * (crown_r + 1.4))
			var ph := 3.2 if is_zero_approx(float(offset_ang)) else 2.4
			var pw := 1.9 if is_zero_approx(float(offset_ang)) else 1.5
			draw_colored_polygon(
				PackedVector2Array([
					cp + Vector2(0.0, -ph),
					cp + Vector2(pw, 0.0),
					cp + Vector2(0.0, ph),
					cp + Vector2(-pw, 0.0),
				]),
				pip_col
			)
	# Sculpted needle-eye diamond beads orbiting the silhouette.
	var rx := 24.0
	var ry := 12.5
	var glow_rx := 4.8 if full else 3.8
	var glow_ry := 7.0 if full else 5.6
	var core_rx := 3.0 if full else 2.4
	var core_ry := 5.2 if full else 4.2
	var core_color := CRIMSON_GOLD if full else CRIMSON_BEAD
	var glow_col := Color(CRIMSON_GLOW.r, CRIMSON_GLOW.g, CRIMSON_GLOW.b, CRIMSON_GLOW.a * alpha_scale)
	var bead_col := Color(core_color.r, core_color.g, core_color.b, core_color.a * alpha_scale)
	var eye_col := Color(CRIMSON_EYE.r, CRIMSON_EYE.g, CRIMSON_EYE.b, CRIMSON_EYE.a * alpha_scale)
	for i in range(line_stacks):
		var angle := base_angle + float(i) * (TAU / 3.0)
		var pos := center + Vector2(cos(angle) * rx, sin(angle) * ry)
		draw_colored_polygon(
			PackedVector2Array([
				pos + Vector2(0.0, -glow_ry),
				pos + Vector2(glow_rx, 0.0),
				pos + Vector2(0.0, glow_ry),
				pos + Vector2(-glow_rx, 0.0),
			]),
			glow_col
		)
		draw_colored_polygon(
			PackedVector2Array([
				pos + Vector2(0.0, -core_ry),
				pos + Vector2(core_rx, 0.0),
				pos + Vector2(0.0, core_ry),
				pos + Vector2(-core_rx, 0.0),
			]),
			bead_col
		)
		draw_colored_polygon(
			PackedVector2Array([
				pos + Vector2(0.0, -2.0),
				pos + Vector2(0.85, 0.0),
				pos + Vector2(0.0, 2.0),
				pos + Vector2(-0.85, 0.0),
			]),
			eye_col
		)


func _draw_bell_aura(alpha_scale: float) -> void:
	var center := Vector2(0.0, -54.0)
	var full := bell_pressure >= 2
	var breath := 0.0 if reduced_flash else sin(clock * 4.2) * 1.1
	var pulse_grow := full_pulse * 3.5 if not reduced_flash else 0.0
	var primary_color := BRONZE_FULL if full else BRONZE_ARC
	var primary_a := primary_color.a * alpha_scale
	var bevel_col := Color(BRONZE_BEVEL.r, BRONZE_BEVEL.g, BRONZE_BEVEL.b, BRONZE_BEVEL.a * alpha_scale)
	var yoke_col := Color(primary_color.r, primary_color.g, primary_color.b, primary_a)
	var r1 := 21.5 + breath
	# Double-beveled bronze bell-yoke resonance arcs.
	draw_arc(center, r1 - 1.6, -0.56, 0.56, 12, bevel_col, 1.3)
	draw_arc(center, r1 - 1.6, PI - 0.56, PI + 0.56, 12, bevel_col, 1.3)
	draw_arc(center, r1, -0.58, 0.58, 12, yoke_col, 2.3 if full else 1.8)
	draw_arc(center, r1, PI - 0.58, PI + 0.58, 12, yoke_col, 2.3 if full else 1.8)
	if full:
		var r2 := 26.5 + breath + pulse_grow
		var glow_a := clampf((BRONZE_GLOW.a + full_pulse * 0.25) * alpha_scale, 0.0, 0.85 * alpha_scale)
		var outer_col := Color(BRONZE_FULL.r, BRONZE_FULL.g, BRONZE_FULL.b, glow_a)
		draw_arc(center, r2, -0.70, 0.70, 14, outer_col, 1.7)
		draw_arc(center, r2, PI - 0.70, PI + 0.70, 14, outer_col, 1.7)
		draw_arc(center, r1 + 2.2, -PI * 0.68, -PI * 0.32, 10, Color(BRONZE_FULL.r, BRONZE_FULL.g, BRONZE_FULL.b, 0.68 * alpha_scale), 1.4)
	# Acoustic tick pips aligned along the yoke resonance perimeter.
	var tick_angles := PackedFloat32Array([-0.42, 0.0, 0.42]) if full else PackedFloat32Array([-0.30, 0.30])
	var tick_r := (25.5 + breath + pulse_grow * 0.5) if full else (r1 + 1.2)
	var tick_col := Color(BRONZE_FULL.r, BRONZE_FULL.g, BRONZE_FULL.b, (0.90 if full else 0.72) * alpha_scale)
	for base_a in tick_angles:
		var dir_r := Vector2(cos(base_a), sin(base_a))
		draw_line(center + dir_r * (tick_r - 2.0), center + dir_r * (tick_r + 2.8), tick_col, 1.5)
		var dir_l := Vector2(cos(PI + base_a), sin(PI + base_a))
		draw_line(center + dir_l * (tick_r - 2.0), center + dir_l * (tick_r + 2.8), tick_col, 1.5)


func _draw_speed_wind(alpha_scale: float) -> void:
	var back := -float(facing)
	var phase := 0.0 if reduced_flash else fmod(clock * 3.8, 1.0)
	var shift := phase * 5.0 * back
	var fade := clampf(minf(heal_speed_timer * 2.0, 1.0), 0.25, 1.0) * alpha_scale
	var c1 := Color(SPEED_WIND.r, SPEED_WIND.g, SPEED_WIND.b, SPEED_WIND.a * fade)
	var c2 := Color(CRIMSON_BEAD.r, CRIMSON_BEAD.g, CRIMSON_BEAD.b, 0.52 * fade)
	# Swept gossamer wind-feathers streaming behind the pilgrim's stride.
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(back * 7.0 + shift, -10.0),
			Vector2(back * 16.5 + shift, -12.6),
			Vector2(back * 25.0 + shift, -10.8),
			Vector2(back * 15.0 + shift, -8.8),
		]),
		c1
	)
	draw_polyline(
		PackedVector2Array([
			Vector2(back * 6.0 + shift, -9.8),
			Vector2(back * 15.0 + shift, -11.0),
			Vector2(back * 24.0 + shift, -10.6),
			Vector2(back * 29.0 + shift, -12.2),
		]),
		Color(CRIMSON_RING_INNER.r, CRIMSON_RING_INNER.g, CRIMSON_RING_INNER.b, 0.72 * fade),
		1.2
	)
	var shift2 := shift * 0.7
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(back * 10.0 + shift2, -5.0),
			Vector2(back * 19.5 + shift2, -6.8),
			Vector2(back * 28.0 + shift2, -5.2),
			Vector2(back * 18.0 + shift2, -3.6),
		]),
		c2
	)
	draw_polyline(
		PackedVector2Array([
			Vector2(back * 9.0 + shift2, -4.6),
			Vector2(back * 18.0 + shift2, -5.4),
			Vector2(back * 27.0 + shift2, -5.0),
			Vector2(back * 32.0 + shift2, -6.4),
		]),
		c1,
		1.1
	)


func _draw_stability_arc(alpha_scale: float) -> void:
	var fade := clampf(minf(heal_stability_timer * 1.5, 1.0), 0.30, 1.0) * alpha_scale
	draw_set_transform(Vector2(0.0, -3.0), 0.0, Vector2(1.0, 0.36))
	draw_arc(Vector2.ZERO, 22.0, 0.12, PI - 0.12, 18, Color(STABILITY_ARC.r, STABILITY_ARC.g, STABILITY_ARC.b, STABILITY_ARC.a * fade), 2.4)
	draw_arc(Vector2.ZERO, 17.5, 0.25, PI - 0.25, 14, Color(BRONZE_FULL.r, BRONZE_FULL.g, BRONZE_FULL.b, 0.48 * fade), 1.2)
	draw_set_transform(Vector2.ZERO)
	# Forged iron-gold ward corner shields bracing both lower flanks.
	var iron_col := Color(WARD_IRON.r, WARD_IRON.g, WARD_IRON.b, WARD_IRON.a * fade)
	var gold_col := Color(BRONZE_FULL.r, BRONZE_FULL.g, BRONZE_FULL.b, 0.86 * fade)
	var rim_col := Color(STABILITY_ARC.r, STABILITY_ARC.g, STABILITY_ARC.b, 0.90 * fade)
	for side in [-1.0, 1.0]:
		var sx := float(side)
		var base := Vector2(sx * 21.0, -9.0)
		draw_colored_polygon(
			PackedVector2Array([
				base + Vector2(sx * -4.0, -5.5),
				base + Vector2(sx * 3.5, -3.0),
				base + Vector2(sx * 4.5, 3.5),
				base + Vector2(sx * 0.0, 7.0),
				base + Vector2(sx * -4.5, 2.5),
			]),
			iron_col
		)
		draw_colored_polygon(
			PackedVector2Array([
				base + Vector2(sx * -1.8, -3.0),
				base + Vector2(sx * 2.0, -1.2),
				base + Vector2(sx * 0.6, 3.8),
				base + Vector2(sx * -2.2, 1.4),
			]),
			gold_col
		)
		draw_polyline(
			PackedVector2Array([
				base + Vector2(sx * -4.0, -5.5),
				base + Vector2(sx * 3.5, -3.0),
				base + Vector2(sx * 4.5, 3.5),
			]),
			rim_col,
			1.3
		)
