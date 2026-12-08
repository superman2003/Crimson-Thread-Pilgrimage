extends Node2D
## Ch05 Windswept Obsidian Ridge & Ch06 Spiral Crown Spire non-damaging kinetic gimmicks.
## Reads `config.get("obsidian_crown_gimmicks", [])` and optional `config.get("spiral_crown_spire", {})`:
##   - "gale_gust_zone"         (Ch05 periodic ash-and-ink mountain ridge wind)
##   - "funicular_carriage"     (Ch05 diagonal rack-rail AnimatableBody2D carriage)
##   - "clockwork_conveyor"     (Ch06 meshed brass-tooth conveyor belt)
##   - "gear_pendulum_perch"    (Ch06 arcuate counterweight brass perch)
##   - "resonance_phase_bridge" (Ch06 chime-cadence alternating solid/ghost bridge)
## Strictly trap-free: deals zero HP damage and never joins hazard or pogo_surface groups.

const LEVEL_HOST := preload("res://scripts/level_host.gd")
const PLATFORM_BODY := preload("res://scripts/world_platform_body.gd")
const DECORATIVE_MOTION := preload("res://scripts/decorative_motion.gd")

const GROUP_ROOT := "kinetic_obsidian_crown"
const GROUP_GIMMICK := "obsidian_crown_gimmick"

var theme_id := "obsidian_pilgrim"
var region_id := ""
var world_width := 5550.0
var world_height := 3412.0
var min_sky_y := 0.0
var spire_zones: Array[Dictionary] = []
var belfry_rect := Rect2()
var belfry_title := ""
var belfry_announced := false

var gale_zones: Array[Node2D] = []
var funiculars: Array[Node2D] = []
var conveyors: Array[Node2D] = []
var pendulums: Array[Node2D] = []
var phase_bridges: Array[Node2D] = []
var sky_backdrop: Node2D = null
var spire_dressings: Node2D = null

var _conveyor_jump_grace := 0.0
var _conveyor_jump_speed := 0.0
var _conveyor_jump_applied := false


static func attach(region_parent: Node, config: Dictionary, art_theme: String) -> Node2D:
	if not is_instance_valid(region_parent) or config.is_empty():
		return null
	var gimmicks_raw: Variant = config.get("obsidian_crown_gimmicks", [])
	var spire_raw: Variant = config.get("spiral_crown_spire", {})
	var has_gimmicks: bool = gimmicks_raw is Array and not (gimmicks_raw as Array).is_empty()
	var has_spire: bool = spire_raw is Dictionary and not (spire_raw as Dictionary).is_empty()
	if not has_gimmicks and not has_spire:
		return null
	var existing := region_parent.get_node_or_null("KineticObsidianCrown") as Node2D
	if existing != null:
		return existing
	var controller := new()
	controller.name = "KineticObsidianCrown"
	controller.add_to_group(GROUP_ROOT)
	region_parent.add_child(controller)
	controller.configure(config, art_theme)
	return controller


class GimmickParse:
	static func vec2(raw: Variant, fallback: Vector2 = Vector2.ZERO) -> Vector2:
		if raw is Array and (raw as Array).size() >= 2:
			var arr := raw as Array
			return Vector2(float(arr[0]), float(arr[1]))
		if raw is Vector2:
			return raw as Vector2
		return fallback

	static func rect2(raw: Variant) -> Rect2:
		if raw is Array and (raw as Array).size() >= 4:
			var arr := raw as Array
			return Rect2(float(arr[0]), float(arr[1]), float(arr[2]), float(arr[3]))
		if raw is Rect2:
			return raw as Rect2
		return Rect2()


static func _vec2(raw: Variant, fallback: Vector2 = Vector2.ZERO) -> Vector2:
	return GimmickParse.vec2(raw, fallback)


static func _rect2(raw: Variant) -> Rect2:
	return GimmickParse.rect2(raw)


class SkySpireBackdrop extends Node2D:
	var theme_id := "silent_crown"
	var world_width := 5550.0
	var top_y := -2400.0
	var shaft_rect := Rect2(2160.0, -2060.0, 1400.0, 2610.0)
	var belfry_center := Vector2(2890.0, -1860.0)
	var wheel_phase := 0.0

	func _init() -> void:
		z_index = -116
		set_physics_process(false)

	func _process(delta: float) -> void:
		if not DECORATIVE_MOTION.enabled or not is_finite(delta) or delta <= 0.0:
			return
		wheel_phase = fposmod(wheel_phase + delta * 0.22, TAU)
		queue_redraw()

	func _draw() -> void:
		var bg_col := Color(0.040, 0.045, 0.062, 1.0) if theme_id == "silent_crown" else Color(0.052, 0.047, 0.052, 1.0)
		draw_rect(Rect2(-420.0, top_y - 380.0, world_width + 840.0, 480.0 - top_y), bg_col)
		if theme_id != "silent_crown":
			return
		var cx := shaft_rect.get_center().x
		var left_x := shaft_rect.position.x + 28.0
		var right_x := shaft_rect.end.x - 28.0
		var vault_ink := Color(0.065, 0.080, 0.125, 0.72)
		var brass_dim := Color(0.56, 0.46, 0.28, 0.34)
		var bone_rib := Color(0.62, 0.68, 0.80, 0.38)
		var crimson_axis := Color(0.82, 0.24, 0.32, 0.36)

		# Outer cathedral spire buttresses & lancet mullions framing the 2400px ascent
		draw_rect(Rect2(left_x - 36.0, top_y, right_x - left_x + 72.0, 560.0 - top_y), Color(0.030, 0.036, 0.054, 0.66))
		for side: float in [-1.0, 1.0]:
			var wx: float = left_x if side < 0.0 else right_x
			draw_line(Vector2(wx, top_y), Vector2(wx, 550.0), vault_ink, 22.0, true)
			draw_line(Vector2(wx - side * 12.0, top_y + 20.0), Vector2(wx - side * 12.0, 540.0), bone_rib, 2.4, true)
			draw_line(Vector2(wx - side * 26.0, top_y + 40.0), Vector2(wx - side * 26.0, 530.0), brass_dim, 1.6, true)

		# Central crimson resonance plumb-line ascending to High Crown Belfry
		draw_line(Vector2(cx, top_y + 40.0), Vector2(cx, 540.0), crimson_axis, 1.8, true)

		# Repeating pointed gothic ribs + distant turning escapement clock-wheels
		var tier_y := 380.0
		var tier_idx := 0
		while tier_y > top_y + 120.0:
			var span := (right_x - left_x) * 0.47
			var apex := tier_y - 110.0
			var arch := PackedVector2Array([
				Vector2(cx - span, tier_y + 36.0),
				Vector2(cx - span * 0.76, tier_y - 34.0),
				Vector2(cx - span * 0.34, apex + 22.0),
				Vector2(cx, apex),
				Vector2(cx + span * 0.34, apex + 22.0),
				Vector2(cx + span * 0.76, tier_y - 34.0),
				Vector2(cx + span, tier_y + 36.0),
			])
			draw_polyline(arch, vault_ink, 8.0, true)
			draw_polyline(arch, bone_rib, 2.2, true)
			var wheel_r := 88.0 if (tier_idx % 2 == 0) else 64.0
			var wheel_x := cx + ((-190.0 if (tier_idx % 2 == 0) else 190.0))
			var wc := Vector2(wheel_x, tier_y - 44.0)
			var dir := 1.0 if (tier_idx % 2 == 0) else -1.35
			draw_arc(wc, wheel_r, 0.0, TAU, 32, brass_dim, 3.2, true)
			draw_arc(wc, wheel_r * 0.72, 0.0, TAU, 24, brass_dim, 1.6, true)
			for spoke in 6:
				var ang := wheel_phase * dir + float(spoke) * PI / 3.0
				var dv := Vector2.from_angle(ang)
				draw_line(wc - dv * (wheel_r * 0.94), wc + dv * (wheel_r * 0.94), brass_dim, 1.8, true)
			tier_y -= 310.0
			tier_idx += 1

		# High Crown Belfry sanctum rose-window & inverted crown halo at pinnacle
		var halo := belfry_center + Vector2(0.0, -92.0)
		draw_circle(halo, 118.0, Color(0.86, 0.72, 0.42, 0.08))
		draw_arc(halo, 96.0, 0.0, TAU, 40, Color(0.86, 0.76, 0.52, 0.44), 3.0, true)
		draw_arc(halo, 68.0, 0.0, TAU, 32, crimson_axis, 2.2, true)
		for tine in range(-3, 4):
			var tx := halo.x + float(tine) * 24.0
			var ty := halo.y - 98.0 - (26.0 - absf(float(tine)) * 5.0)
			draw_line(Vector2(tx, halo.y - 84.0), Vector2(tx, ty), bone_rib, 3.0, true)


class GaleGustZone extends Node2D:
	var gimmick_id := ""
	var zone_rect := Rect2(0, 0, 600, 220)
	var wind_dir_x := 1.0
	var strength := 145.0
	var tailwind_boost := 140.0
	var headwind_drag := 76.0
	var period := 4.8
	var active_ratio := 0.68
	var phase_offset := 0.0
	var always_active := false
	var muted := false

	var elapsed := 0.0
	var gust_intensity := 0.0
	var pre_gust_telegraph := 0.0
	var last_applied_delta_x := 0.0
	var tailwind_frames := 0
	var headwind_frames := 0
	var _particles: Array[Vector3] = []

	func configure(data: Dictionary) -> void:
		gimmick_id = String(data.get("id", "gale_gust_zone"))
		name = gimmick_id
		add_to_group(GROUP_GIMMICK)
		set_meta("gimmick_kind", "gale_gust_zone")
		zone_rect = GimmickParse.rect2(data.get("rect", [0, 0, 600, 220]))
		position = zone_rect.position
		wind_dir_x = -1.0 if float(data.get("dir_x", 1.0)) < 0.0 else 1.0
		strength = maxf(20.0, float(data.get("strength", 145.0)))
		tailwind_boost = maxf(25.0, float(data.get("tailwind_boost", strength)))
		headwind_drag = clampf(float(data.get("headwind_drag", strength * 0.52)), 20.0, 115.0)
		period = maxf(1.2, float(data.get("period", 4.8)))
		active_ratio = clampf(float(data.get("active_ratio", 0.68)), 0.25, 1.0)
		phase_offset = float(data.get("phase_offset", 0.0))
		always_active = bool(data.get("always_active", false)) or active_ratio >= 0.999
		z_index = 14
		_particles.clear()
		var count := clampi(int(round(zone_rect.size.x * zone_rect.size.y / 14000.0)), 10, 28)
		for i in count:
			var px := fposmod(float(i * 97 + 31), maxf(32.0, zone_rect.size.x))
			var py := fposmod(float(i * 53 + 19), maxf(32.0, zone_rect.size.y))
			var spd := 0.72 + float(i % 5) * 0.14
			_particles.append(Vector3(px, py, spd))
		_update_cycle(0.0)
		queue_redraw()

	func is_gust_active() -> bool:
		return gust_intensity >= 0.25

	func contains_player(player: Node2D) -> bool:
		if not is_instance_valid(player):
			return false
		var sample := player.global_position + Vector2(0.0, -36.0)
		return zone_rect.has_point(sample) or zone_rect.has_point(player.global_position)

	func force_active_phase() -> void:
		elapsed = period * active_ratio * 0.35 - phase_offset * period
		_update_cycle(0.0)

	func _update_cycle(delta: float) -> void:
		elapsed += delta
		if always_active:
			gust_intensity = 1.0
			pre_gust_telegraph = 0.0
			return
		var cyc := fposmod(elapsed + phase_offset * period, period)
		var active_dur := period * active_ratio
		var ramp := minf(0.38, active_dur * 0.25)
		if cyc < active_dur:
			pre_gust_telegraph = 0.0
			if cyc < ramp:
				gust_intensity = smoothstep(0.0, ramp, cyc)
			elif cyc > active_dur - ramp:
				gust_intensity = smoothstep(active_dur, active_dur - ramp, cyc)
			else:
				gust_intensity = 1.0
		else:
			gust_intensity = 0.0
			var warn_start := maxf(active_dur, period - 0.65)
			pre_gust_telegraph = smoothstep(warn_start, period, cyc) if cyc >= warn_start else 0.0

	func step_wind(player: CharacterBody2D, delta: float, paused: bool) -> void:
		last_applied_delta_x = 0.0
		if muted:
			gust_intensity = 0.0
			pre_gust_telegraph = 0.0
			queue_redraw()
			return
		if not is_finite(delta) or delta <= 0.0 or paused:
			return
		_update_cycle(delta)
		var stream_speed := (75.0 + 240.0 * gust_intensity + 55.0 * pre_gust_telegraph) * wind_dir_x
		for i in _particles.size():
			var p := _particles[i]
			p.x = fposmod(p.x + stream_speed * p.z * delta, maxf(16.0, zone_rect.size.x))
			p.y = fposmod(p.y + sin(elapsed * 2.4 + float(i)) * 12.0 * delta, maxf(16.0, zone_rect.size.y))
			_particles[i] = p
		queue_redraw()
		if not is_instance_valid(player) or gust_intensity <= 0.05 or not contains_player(player):
			return
		if player.hurt_timer > 0.0 or player.death_timer > 0.0 or player.heal_timer > 0.0:
			return
		var axis: float = float(player._move_axis()) if player.has_method("_move_axis") else 0.0
		var grounded := player.is_on_floor()
		var dashing := float(player.get("dash_timer")) > 0.0
		var grappling := float(player.get("grapple_timer")) > 0.0
		# Grounded idle safety: never slide a standing player off a ledge or road.
		if grounded and absf(axis) <= 0.08 and not dashing:
			return
		var motion_dir := axis
		if absf(motion_dir) <= 0.08:
			if dashing:
				motion_dir = float(player.facing)
			elif absf(player.velocity.x) > 22.0:
				motion_dir = signf(player.velocity.x)
		var alignment := motion_dir * wind_dir_x
		var dx := 0.0
		if alignment > 0.08 or (not grounded and (dashing or grappling) and float(player.facing) * wind_dir_x > 0.0):
			# Tailwind: boost airborne leap / dash / grapple distance, light ground tailwind assist
			var mult := 1.0 if not grounded else 0.45
			if dashing:
				mult = 1.22
			dx = wind_dir_x * tailwind_boost * mult * gust_intensity * delta
			if not grounded and player.velocity.y > -80.0 and not grappling:
				player.velocity.y -= 52.0 * gust_intensity * delta
			tailwind_frames += 1
		elif alignment < -0.08:
			# Headwind: authentic wind-resistance tension without ever reversing progress
			var max_resist := absf(player.velocity.x) * 0.34 * delta if grounded else headwind_drag * gust_intensity * delta
			dx = wind_dir_x * minf(headwind_drag * gust_intensity * delta, maxf(18.0 * delta, max_resist))
			headwind_frames += 1
		elif not grounded:
			# Neutral mid-air drift in active gale
			dx = wind_dir_x * (tailwind_boost * 0.42) * gust_intensity * delta
			tailwind_frames += 1
		if not is_zero_approx(dx):
			var sweep := Vector2(dx, 0.0)
			if not player.test_move(player.global_transform, sweep):
				player.global_position.x += dx
				last_applied_delta_x = dx

	func _draw() -> void:
		var w := zone_rect.size.x
		var h := zone_rect.size.y
		if w <= 8.0 or h <= 8.0:
			return
		var vis := maxf(gust_intensity, pre_gust_telegraph * 0.42)
		if vis <= 0.03:
			return
		var ink_ribbon := Color(0.16, 0.14, 0.21, 0.34 * vis)
		var ash_streak := Color(0.76, 0.68, 0.62, 0.30 * vis)
		var ember_mote := Color(0.94, 0.58, 0.30, 0.44 * gust_intensity + 0.18 * pre_gust_telegraph)
		var lanes := clampi(int(round(h / 46.0)), 3, 7)
		for lane in lanes:
			var base_y := (float(lane) + 0.5) * (h / float(lanes))
			var phase := fposmod(elapsed * (1.8 + float(lane % 3) * 0.35) * wind_dir_x + float(lane) * 0.27, 1.0)
			var seg_len := clampf(w * 0.26, 72.0, 190.0) * (0.55 + 0.45 * vis)
			var sx := lerpf(16.0, maxf(24.0, w - seg_len - 16.0), phase)
			var pts := PackedVector2Array()
			for step_i in 6:
				var u := float(step_i) / 5.0
				var px := sx + u * seg_len
				var py := base_y + sin(u * PI * 2.0 + elapsed * 5.0 + float(lane)) * 5.5 * vis
				pts.append(Vector2(px, py))
			draw_polyline(pts, ink_ribbon, 3.6, true)
			draw_polyline(pts, ash_streak, 1.4, true)
		for i in _particles.size():
			var p := _particles[i]
			var tail := Vector2(-wind_dir_x * (8.0 + 12.0 * gust_intensity), 0.0)
			var pt := Vector2(p.x, p.y)
			draw_line(pt, pt + tail, ash_streak, 1.5, true)
			if i % 3 == 0:
				draw_circle(pt, 2.1, ember_mote)


class FunicularCarriage extends Node2D:
	var gimmick_id := ""
	var start_pos := Vector2.ZERO
	var end_pos := Vector2.ZERO
	var deck_width := 148.0
	var deck_height := 22.0
	var travel_speed := 225.0
	var dwell_time := 1.0
	var carriage_body: AnimatableBody2D = null

	var progress := 0.0
	var target_progress := 0.0
	var moving := false
	var dwell_timer := 0.0
	var board_timer := 0.0
	var lever_strike_cooldown := 0.0
	var wheel_angle := 0.0
	var dispatch_count := 0
	var last_step_motion := Vector2.ZERO

	func configure(data: Dictionary) -> void:
		gimmick_id = String(data.get("id", "funicular_carriage"))
		name = gimmick_id
		add_to_group(GROUP_GIMMICK)
		set_meta("gimmick_kind", "funicular_carriage")
		start_pos = GimmickParse.vec2(data.get("start", [0, 0]))
		end_pos = GimmickParse.vec2(data.get("end", [300, -200]))
		deck_width = maxf(88.0, float(data.get("deck_width", 148.0)))
		deck_height = maxf(18.0, float(data.get("deck_height", 22.0)))
		travel_speed = maxf(60.0, float(data.get("speed", 225.0)))
		dwell_time = maxf(0.25, float(data.get("dwell_time", 0.95)))
		z_index = -4

		carriage_body = AnimatableBody2D.new()
		carriage_body.name = gimmick_id + "_body"
		carriage_body.collision_layer = 1
		carriage_body.collision_mask = 0
		carriage_body.sync_to_physics = false
		carriage_body.position = start_pos
		var col := CollisionShape2D.new()
		var rect_shape := RectangleShape2D.new()
		rect_shape.size = Vector2(deck_width, deck_height)
		col.position = Vector2(0.0, deck_height * 0.5)
		col.shape = rect_shape
		carriage_body.add_child(col)
		PLATFORM_BODY.apply_footstep_surface(carriage_body, "obsidian")
		add_child(carriage_body)
		queue_redraw()

	func current_deck_position() -> Vector2:
		return carriage_body.global_position if is_instance_valid(carriage_body) else start_pos

	func is_player_aboard(player: CharacterBody2D, extra_y: float = 0.0) -> bool:
		if not is_instance_valid(player) or not is_instance_valid(carriage_body):
			return false
		var deck := carriage_body.global_position
		var tol_y := maxf(10.0, extra_y + 8.0)
		return absf(player.global_position.x - deck.x) <= deck_width * 0.5 + 10.0 \
			and absf(player.global_position.y - deck.y) <= tol_y \
			and player.velocity.y >= -18.0

	func dispatch(to_end: Variant = null) -> bool:
		if to_end is bool:
			target_progress = 1.0 if bool(to_end) else 0.0
		else:
			if moving:
				target_progress = 0.0 if target_progress > 0.5 else 1.0
			else:
				target_progress = 1.0 if progress < 0.5 else 0.0
		if is_equal_approx(progress, target_progress):
			return false
		moving = true
		dwell_timer = 0.0
		dispatch_count += 1
		queue_redraw()
		return true

	func _near_any_lever(point: Vector2, radius: float) -> bool:
		var deck := current_deck_position()
		return point.distance_to(deck + Vector2(deck_width * 0.34, -24.0)) <= radius \
			or point.distance_to(start_pos + Vector2(-56.0, -28.0)) <= radius \
			or point.distance_to(end_pos + Vector2(56.0, -28.0)) <= radius

	func step_carriage(player: CharacterBody2D, host: Node, delta: float, paused: bool) -> void:
		last_step_motion = Vector2.ZERO
		if not is_instance_valid(carriage_body) or not is_finite(delta) or delta <= 0.0 or paused:
			return
		lever_strike_cooldown = maxf(0.0, lever_strike_cooldown - delta)
		if dwell_timer > 0.0:
			dwell_timer = maxf(0.0, dwell_timer - delta)

		var span := start_pos.distance_to(end_pos)
		if span < 8.0:
			return
		var max_step_px := travel_speed * delta
		var aboard := is_player_aboard(player, max_step_px) if is_instance_valid(player) else false

		# Lever strike (nail swing near carriage lever or station call post) OR interact press OR boarding auto-start
		if is_instance_valid(player) and lever_strike_cooldown <= 0.0:
			var attack_active: bool = float(player.get("attack_timer")) > 0.0 and is_instance_valid(player.get("attack_shape")) and not bool(player.attack_shape.disabled)
			if attack_active and _near_any_lever(player.global_position + Vector2(float(player.facing) * 38.0, -34.0), 96.0):
				lever_strike_cooldown = 0.36
				if not moving and not aboard:
					var d_start := player.global_position.distance_to(start_pos)
					var d_end := player.global_position.distance_to(end_pos)
					var recall_to_end := d_end < d_start
					if (recall_to_end and progress < 0.95) or (not recall_to_end and progress > 0.05):
						dispatch(recall_to_end)
					else:
						dispatch()
				else:
					dispatch()
				if is_instance_valid(host) and host.has_method("_play_sfx"):
					host._play_sfx("lever_latch", -8.0)

		if aboard and not moving and dwell_timer <= 0.0:
			board_timer += delta
			if board_timer >= 0.36:
				board_timer = 0.0
				dispatch()
				if is_instance_valid(host) and host.has_method("_play_sfx"):
					host._play_sfx("lever_latch", -9.0)
		elif not aboard:
			board_timer = 0.0

		if not moving:
			return

		var prev_pos := carriage_body.position
		var next_prog := move_toward(progress, target_progress, max_step_px / span)
		var next_pos := start_pos.lerp(end_pos, next_prog)
		var motion := next_pos - prev_pos

		if aboard and is_instance_valid(player) and motion.length_squared() > 0.00001:
			var already_excepted := carriage_body in player.get_collision_exceptions()
			if not already_excepted:
				player.add_collision_exception_with(carriage_body)
			var blocked := player.test_move(player.global_transform, motion)
			if not already_excepted:
				player.remove_collision_exception_with(carriage_body)
			if blocked:
				moving = false
				dwell_timer = dwell_time
				queue_redraw()
				return

		progress = next_prog
		carriage_body.position = next_pos
		wheel_angle = fposmod(wheel_angle + motion.length() * 0.06 * (1.0 if target_progress > 0.5 else -1.0), TAU)
		if aboard and is_instance_valid(player):
			# AnimatableBody2D platform velocity carries X via move_and_slide(); lift Y when ascending so deck never penetrates feet.
			if not player.is_on_floor():
				player.global_position += motion
			elif motion.y < 0.0:
				player.global_position.y += motion.y
			last_step_motion = motion
		if is_equal_approx(progress, target_progress):
			moving = false
			dwell_timer = dwell_time
			board_timer = 0.0
			if is_instance_valid(host) and host.has_method("_play_sfx") and aboard:
				host._play_sfx("lever_latch", -10.0)
		queue_redraw()

	func _draw() -> void:
		var dark := Color(0.08, 0.07, 0.11, 0.96)
		var iron := Color(0.28, 0.25, 0.34, 0.94)
		var copper := Color(0.80, 0.50, 0.30, 0.92)
		var ember := Color(0.98, 0.66, 0.32, 0.90)
		var rail_vec := end_pos - start_pos
		var span := rail_vec.length()
		if span < 8.0:
			return
		var dir := rail_vec / span
		var perp := Vector2(-dir.y, dir.x)

		# 1. Diagonal basalt rack-rail girders & sleepers
		draw_line(start_pos + Vector2(0, 14), end_pos + Vector2(0, 14), dark, 10.0, true)
		draw_line(start_pos + Vector2(0, 10), end_pos + Vector2(0, 10), iron, 4.0, true)
		draw_line(start_pos + Vector2(0, -56), end_pos + Vector2(0, -56), Color(iron.r, iron.g, iron.b, 0.65), 2.2, true)
		var sleeper_d := 24.0
		while sleeper_d < span - 16.0:
			var sp := start_pos + dir * sleeper_d + Vector2(0, 14)
			draw_line(sp - perp * 8.0, sp + perp * 8.0, copper.darkened(0.22), 3.0, true)
			sleeper_d += 38.0

		# 2. Station bull-wheels & call-lever posts at both ends
		for idx in 2:
			var st := start_pos if idx == 0 else end_pos
			var wc := st + Vector2(0, -56)
			draw_circle(wc, 16.0, dark)
			draw_arc(wc, 14.0, 0.0, TAU, 20, copper, 2.8, true)
			for s_i in 4:
				var dv := Vector2.from_angle(wheel_angle + float(s_i) * PI * 0.5)
				draw_line(wc - dv * 12.0, wc + dv * 12.0, iron.lightened(0.15), 2.0, true)
			var post_x := -56.0 if idx == 0 else 56.0
			var base := st + Vector2(post_x, 0.0)
			draw_line(base, base + Vector2(0, -44), dark, 5.0, true)
			var tilt := -10.0 if target_progress < 0.5 else 10.0
			draw_line(base + Vector2(0, -24), base + Vector2(tilt, -46), copper, 3.2, true)
			draw_circle(base + Vector2(tilt, -46), 4.5, ember if moving else copper)

		# 3. Carriage deck, waist guardrails, undercarriage cogwheels & onboard dispatch lever
		var cab := carriage_body.position if is_instance_valid(carriage_body) else start_pos
		var hw := deck_width * 0.5
		draw_line(cab + Vector2(0, -56), start_pos.lerp(end_pos, progress) + Vector2(0, -56), copper, 2.4, true)
		draw_line(cab + Vector2(-hw + 18, 0), cab + Vector2(0, -54), dark, 3.6, true)
		draw_line(cab + Vector2(hw - 18, 0), cab + Vector2(0, -54), dark, 3.6, true)
		draw_rect(Rect2(cab.x - hw, cab.y, deck_width, deck_height), dark)
		draw_rect(Rect2(cab.x - hw + 2.0, cab.y + 2.0, deck_width - 4.0, deck_height - 4.0), iron)
		draw_line(Vector2(cab.x - hw, cab.y + 1.2), Vector2(cab.x + hw, cab.y + 1.2), copper, 2.8, true)
		for side: float in [-1.0, 1.0]:
			var rx: float = cab.x + side * (hw - 8.0)
			draw_line(Vector2(rx, cab.y), Vector2(rx, cab.y - 28.0), dark, 4.2, true)
			draw_line(Vector2(rx, cab.y - 28.0), Vector2(cab.x + side * (hw - 34.0), cab.y - 28.0), copper, 2.4, true)
			var cog := Vector2(cab.x + side * (hw - 26.0), cab.y + deck_height + 4.0)
			draw_circle(cog, 9.5, dark)
			draw_arc(cog, 8.0, 0.0, TAU, 14, copper, 2.2, true)
		# Onboard dispatch lever
		var lv_base := cab + Vector2(hw * 0.62, 0.0)
		var lv_tip := lv_base + Vector2(8.0 if target_progress > 0.5 else -8.0, -34.0)
		draw_line(lv_base, lv_tip, dark, 4.6, true)
		draw_line(lv_base, lv_tip, copper, 2.4, true)
		draw_circle(lv_tip, 4.8, ember if moving else copper.lightened(0.18))


class ClockworkConveyor extends Node2D:
	var gimmick_id := ""
	var belt_rect := Rect2(0, 0, 260, 24)
	var belt_speed := 155.0
	var belt_body: StaticBody2D = null
	var gear_phase := 0.0
	var last_carried_x := 0.0
	var carry_frames := 0

	func configure(data: Dictionary) -> void:
		gimmick_id = String(data.get("id", "clockwork_conveyor"))
		name = gimmick_id
		add_to_group(GROUP_GIMMICK)
		set_meta("gimmick_kind", "clockwork_conveyor")
		belt_rect = GimmickParse.rect2(data.get("rect", [0, 0, 260, 24]))
		belt_speed = float(data.get("belt_speed", 155.0))
		if is_zero_approx(belt_speed):
			belt_speed = 150.0
		position = belt_rect.position
		z_index = 2

		belt_body = StaticBody2D.new()
		belt_body.name = gimmick_id + "_body"
		belt_body.collision_layer = 1
		belt_body.collision_mask = 0
		belt_body.position = belt_rect.size * 0.5
		var col := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = belt_rect.size
		col.shape = shape
		belt_body.add_child(col)
		PLATFORM_BODY.apply_footstep_surface(belt_body, "bronze_bridge")
		add_child(belt_body)
		queue_redraw()

	func is_player_on_belt(player: CharacterBody2D) -> bool:
		if not is_instance_valid(player) or not player.is_on_floor():
			return false
		return player.global_position.x >= belt_rect.position.x - 14.0 \
			and player.global_position.x <= belt_rect.end.x + 14.0 \
			and absf(player.global_position.y - belt_rect.position.y) <= 10.0 \
			and float(player.get("grapple_timer")) <= 0.0

	func step_conveyor(player: CharacterBody2D, delta: float, paused: bool) -> float:
		last_carried_x = 0.0
		if not is_finite(delta) or delta <= 0.0 or paused:
			return 0.0
		gear_phase = fposmod(gear_phase + belt_speed * delta * 0.085, TAU)
		queue_redraw()
		if not is_instance_valid(player) or not is_player_on_belt(player):
			return 0.0
		if player.hurt_timer > 0.0 or player.death_timer > 0.0:
			return 0.0
		var dx := belt_speed * delta
		if not player.test_move(player.global_transform, Vector2(dx, 0.0)):
			player.global_position.x += dx
			last_carried_x = dx
			carry_frames += 1
			return belt_speed
		return 0.0

	func _draw() -> void:
		var w := belt_rect.size.x
		var h := belt_rect.size.y
		var dark := Color(0.08, 0.09, 0.14, 0.98)
		var housing := Color(0.22, 0.25, 0.34, 0.96)
		var brass := Color(0.82, 0.64, 0.34, 0.95)
		var copper := Color(0.68, 0.46, 0.26, 0.92)
		var r := h * 0.5

		# Belt casing & top/bottom tread plates
		draw_rect(Rect2(0.0, 0.0, w, h), dark)
		draw_rect(Rect2(4.0, 3.0, w - 8.0, h - 6.0), housing)
		draw_line(Vector2(0.0, 1.2), Vector2(w, 1.2), brass, 2.6, true)
		draw_line(Vector2(0.0, h - 1.2), Vector2(w, h - 1.2), copper.darkened(0.2), 2.0, true)

		# Marching tread links along top surface
		var tread_step := 22.0
		var offset := fposmod(gear_phase / TAU * tread_step * 4.0, tread_step)
		var tx := offset
		while tx < w - 4.0:
			draw_line(Vector2(tx, 0.5), Vector2(tx, 4.5), dark, 2.2, true)
			tx += tread_step

		# Directional brass chevrons inside housing
		var dir_sign := 1.0 if belt_speed >= 0.0 else -1.0
		var cx := 38.0
		while cx < w - 34.0:
			draw_polyline(PackedVector2Array([
				Vector2(cx - dir_sign * 5.0, r - 4.5),
				Vector2(cx + dir_sign * 4.0, r),
				Vector2(cx - dir_sign * 5.0, r + 4.5),
			]), brass, 1.8, true)
			cx += 44.0

		# Rotating meshed copper-tooth sprockets at ends and mid-span
		var gear_xs: Array[float] = [r + 2.0, w * 0.5, w - r - 2.0]
		for gx in gear_xs:
			var gc := Vector2(gx, r)
			var gr := r + 2.5
			draw_circle(gc, gr + 1.5, dark)
			draw_arc(gc, gr - 1.5, 0.0, TAU, 18, copper, 2.6, true)
			for tooth in 8:
				var ang := gear_phase + float(tooth) * TAU / 8.0
				var dv := Vector2.from_angle(ang)
				draw_line(gc + dv * (gr - 2.0), gc + dv * (gr + 2.8), brass, 2.4, true)
			draw_circle(gc, 3.2, brass)


class GearPendulumPerch extends Node2D:
	var gimmick_id := ""
	var pivot := Vector2.ZERO
	var arm_length := 190.0
	var max_angle_rad := deg_to_rad(32.0)
	var period := 4.2
	var phase_offset := 0.0
	var deck_width := 136.0
	var deck_height := 20.0
	var perch_body: AnimatableBody2D = null

	var elapsed := 0.0
	var current_angle := 0.0
	var last_step_motion := Vector2.ZERO
	var rider_frames := 0

	func configure(data: Dictionary) -> void:
		gimmick_id = String(data.get("id", "gear_pendulum_perch"))
		name = gimmick_id
		add_to_group(GROUP_GIMMICK)
		set_meta("gimmick_kind", "gear_pendulum_perch")
		pivot = GimmickParse.vec2(data.get("pivot", [0, 0]))
		arm_length = maxf(60.0, float(data.get("arm_length", 190.0)))
		max_angle_rad = deg_to_rad(clampf(float(data.get("max_angle_deg", 32.0)), 8.0, 68.0))
		period = maxf(1.4, float(data.get("period", 4.2)))
		phase_offset = float(data.get("phase_offset", 0.0))
		deck_width = maxf(84.0, float(data.get("deck_width", 136.0)))
		deck_height = maxf(16.0, float(data.get("deck_height", 20.0)))
		z_index = -3

		perch_body = AnimatableBody2D.new()
		perch_body.name = gimmick_id + "_body"
		perch_body.collision_layer = 1
		perch_body.collision_mask = 0
		perch_body.sync_to_physics = false
		var col := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = Vector2(deck_width, deck_height)
		col.position = Vector2(0.0, deck_height * 0.5)
		col.shape = shape
		perch_body.add_child(col)
		PLATFORM_BODY.apply_footstep_surface(perch_body, "bronze_bridge")
		add_child(perch_body)
		_sync_pose(0.0)
		perch_body.position = _bob_position()
		queue_redraw()

	func _sync_pose(dt: float) -> void:
		elapsed += dt
		current_angle = max_angle_rad * sin(TAU * (elapsed / period + phase_offset))

	func _bob_position() -> Vector2:
		return pivot + Vector2(sin(current_angle), cos(current_angle)) * arm_length

	func current_perch_position() -> Vector2:
		return perch_body.global_position if is_instance_valid(perch_body) else _bob_position()

	func is_player_aboard(player: CharacterBody2D, extra_y: float = 0.0) -> bool:
		if not is_instance_valid(player) or not is_instance_valid(perch_body):
			return false
		var deck := perch_body.global_position
		var tol_y := maxf(10.0, extra_y + 8.0)
		return absf(player.global_position.x - deck.x) <= deck_width * 0.5 + 10.0 \
			and absf(player.global_position.y - deck.y) <= tol_y \
			and player.velocity.y >= -18.0

	func step_pendulum(player: CharacterBody2D, delta: float, paused: bool) -> void:
		last_step_motion = Vector2.ZERO
		if not is_instance_valid(perch_body) or not is_finite(delta) or delta <= 0.0 or paused:
			return
		var prev_pos := perch_body.position
		_sync_pose(delta)
		var next_pos := _bob_position()
		var motion := next_pos - prev_pos
		var aboard := is_player_aboard(player, absf(motion.y)) if is_instance_valid(player) else false
		perch_body.position = next_pos
		if aboard and is_instance_valid(player):
			var already_excepted := perch_body in player.get_collision_exceptions()
			if not already_excepted:
				player.add_collision_exception_with(perch_body)
			var blocked := player.test_move(player.global_transform, motion)
			if not already_excepted:
				player.remove_collision_exception_with(perch_body)
			if not blocked:
				if not player.is_on_floor():
					player.global_position += motion
				elif motion.y < 0.0:
					player.global_position.y += motion.y
				last_step_motion = motion
				rider_frames += 1
		queue_redraw()

	func _draw() -> void:
		var dark := Color(0.07, 0.09, 0.14, 0.96)
		var frame := Color(0.28, 0.32, 0.42, 0.94)
		var brass := Color(0.84, 0.68, 0.36, 0.95)
		var crimson := Color(0.84, 0.32, 0.40, 0.86)
		var bob := perch_body.position if is_instance_valid(perch_body) else _bob_position()

		# Faint circular sweep arc guide
		draw_arc(pivot, arm_length, PI * 0.5 - max_angle_rad, PI * 0.5 + max_angle_rad, 24, Color(brass.r, brass.g, brass.b, 0.18), 1.6, true)

		# Pivot escapement crown wheel
		draw_circle(pivot, 15.0, dark)
		draw_arc(pivot, 13.0, 0.0, TAU, 20, brass, 2.8, true)
		for t_i in 6:
			var dv := Vector2.from_angle(-current_angle * 2.2 + float(t_i) * PI / 3.0)
			draw_line(pivot - dv * 11.0, pivot + dv * 11.0, frame.lightened(0.2), 1.8, true)
		draw_circle(pivot, 4.0, crimson)

		# Twin lattice pendulum arm
		draw_line(pivot, bob + Vector2(0.0, 8.0), dark, 6.4, true)
		draw_line(pivot, bob + Vector2(0.0, 8.0), brass, 2.4, true)

		# Counterweight brass medallion behind horizontal perch deck
		var med := bob + Vector2(0.0, 10.0)
		draw_circle(med, 24.0, dark)
		draw_arc(med, 21.0, 0.0, TAU, 24, brass, 2.6, true)
		draw_arc(med, 13.0, 0.0, TAU, 18, crimson, 1.8, true)

		# Horizontal balanced perch platform
		var hw := deck_width * 0.5
		draw_rect(Rect2(bob.x - hw, bob.y, deck_width, deck_height), dark)
		draw_rect(Rect2(bob.x - hw + 2.0, bob.y + 2.0, deck_width - 4.0, deck_height - 4.0), frame)
		draw_line(Vector2(bob.x - hw, bob.y + 1.2), Vector2(bob.x + hw, bob.y + 1.2), brass, 2.8, true)
		for rx: float in [bob.x - hw + 8.0, bob.x + hw - 8.0]:
			draw_circle(Vector2(rx, bob.y + deck_height * 0.5), 2.4, brass)


class ResonancePhaseBridge extends Node2D:
	var gimmick_id := ""
	var bridge_rect := Rect2(0, 0, 170, 20)
	var beat_period := 3.6
	var solid_ratio := 0.60
	var warning_time := 0.65
	var phase_offset := 0.0

	var bridge_body: StaticBody2D = null
	var bridge_shape: CollisionShape2D = null
	var elapsed := 0.0
	var solid_active := true
	var warning_active := false
	var rematerialize_telegraph := false
	var phase_progress := 0.0
	var transition_count := 0

	func configure(data: Dictionary) -> void:
		gimmick_id = String(data.get("id", "resonance_phase_bridge"))
		name = gimmick_id
		add_to_group(GROUP_GIMMICK)
		set_meta("gimmick_kind", "resonance_phase_bridge")
		bridge_rect = GimmickParse.rect2(data.get("rect", [0, 0, 170, 20]))
		beat_period = maxf(1.5, float(data.get("beat_period", 3.6)))
		solid_ratio = clampf(float(data.get("solid_ratio", 0.60)), 0.30, 0.82)
		warning_time = clampf(float(data.get("warning_time", 0.65)), 0.25, beat_period * solid_ratio * 0.65)
		phase_offset = float(data.get("phase_offset", 0.0))
		position = bridge_rect.position
		z_index = 2

		bridge_body = StaticBody2D.new()
		bridge_body.name = gimmick_id + "_body"
		bridge_body.collision_layer = 1
		bridge_body.collision_mask = 0
		bridge_body.position = bridge_rect.size * 0.5
		bridge_shape = CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = bridge_rect.size
		bridge_shape.shape = shape
		bridge_shape.one_way_collision = true
		bridge_body.add_child(bridge_shape)
		PLATFORM_BODY.apply_footstep_surface(bridge_body, "bronze_bridge")
		add_child(bridge_body)
		_sync_phase(0.0)
		queue_redraw()

	func is_solid() -> bool:
		return solid_active and is_instance_valid(bridge_shape) and not bridge_shape.disabled

	func set_cycle_time(t: float) -> void:
		elapsed = t - phase_offset * beat_period
		_sync_phase(0.0)
		queue_redraw()

	func _sync_phase(dt: float) -> void:
		var prev_solid := solid_active
		elapsed += dt
		var cyc := fposmod(elapsed + phase_offset * beat_period, beat_period)
		var solid_dur := beat_period * solid_ratio
		phase_progress = cyc / beat_period
		solid_active = cyc < solid_dur
		warning_active = solid_active and cyc >= (solid_dur - warning_time)
		rematerialize_telegraph = (not solid_active) and cyc >= (beat_period - minf(0.48, (beat_period - solid_dur) * 0.55))
		if is_instance_valid(bridge_shape):
			bridge_shape.disabled = not solid_active
		if prev_solid != solid_active and dt > 0.0:
			transition_count += 1

	func step_bridge(delta: float, paused: bool) -> void:
		if not is_finite(delta) or delta <= 0.0 or paused:
			return
		_sync_phase(delta)
		queue_redraw()

	func _draw() -> void:
		var w := bridge_rect.size.x
		var h := bridge_rect.size.y
		var mid := Vector2(w * 0.5, h * 0.5)
		var bone := Color(0.84, 0.86, 0.94, 0.94)
		var brass := Color(0.86, 0.70, 0.38, 0.92)
		var crimson := Color(0.90, 0.28, 0.36, 0.90)
		var ghost := Color(0.56, 0.78, 0.94, 0.28)

		# End tuning-fork sconces (always visible so the bridge span is readable in both phases)
		for ex: float in [4.0, w - 4.0]:
			draw_rect(Rect2(ex - 4.0, -3.0, 8.0, h + 6.0), Color(0.10, 0.12, 0.18, 0.94))
			draw_circle(Vector2(ex, h * 0.5), 3.2, crimson if warning_active else brass)

		if solid_active:
			var pulse := 0.5 + 0.5 * sin(elapsed * 22.0) if warning_active else 1.0
			var fill_alpha := lerpf(0.52, 0.94, pulse) if warning_active else 0.94
			var fill_col := Color(0.20, 0.23, 0.33, fill_alpha)
			var edge_col := crimson.lerp(brass, pulse) if warning_active else bone
			draw_rect(Rect2(6.0, 0.0, w - 12.0, h), Color(0.07, 0.09, 0.14, fill_alpha))
			draw_rect(Rect2(8.0, 2.0, w - 16.0, h - 4.0), fill_col)
			draw_line(Vector2(6.0, 1.4), Vector2(w - 6.0, 1.4), edge_col, 2.8, true)
			# Harmonic crimson strings inside the bridge
			for s_i in 2:
				var sy := 6.0 + float(s_i) * 7.0
				var jitter := sin(elapsed * 34.0 + float(s_i) * 2.0) * (2.2 if warning_active else 0.4)
				draw_line(Vector2(10.0, sy), Vector2(w * 0.5, sy + jitter), crimson, 1.5, true)
				draw_line(Vector2(w * 0.5, sy + jitter), Vector2(w - 10.0, sy), crimson, 1.5, true)
			if warning_active:
				draw_arc(mid, 14.0 + (1.0 - pulse) * 8.0, 0.0, TAU, 20, Color(crimson.r, crimson.g, crimson.b, 0.65), 2.0, true)
		else:
			# Ghost / ethereal outline + rematerialize pulse telegraph
			var tele_boost := (0.5 + 0.5 * sin(elapsed * 20.0)) if rematerialize_telegraph else 0.0
			var ghost_col := ghost.lerp(Color(0.92, 0.80, 0.48, 0.72), tele_boost)
			var dash_x := 10.0
			while dash_x < w - 14.0:
				draw_line(Vector2(dash_x, 1.5), Vector2(minf(w - 10.0, dash_x + 12.0), 1.5), ghost_col, 2.0, true)
				draw_line(Vector2(dash_x, h - 1.5), Vector2(minf(w - 10.0, dash_x + 12.0), h - 1.5), ghost_col, 1.4, true)
				dash_x += 20.0
			var ghost_dur := maxf(0.01, beat_period * (1.0 - solid_ratio))
			var ghost_elapsed := fposmod(elapsed + phase_offset * beat_period, beat_period) - beat_period * solid_ratio
			var dial_ratio := clampf(ghost_elapsed / ghost_dur, 0.0, 1.0)
			draw_arc(mid, 10.5, -PI * 0.5, -PI * 0.5 + TAU * dial_ratio, 20, ghost_col, 2.2, true)
			if rematerialize_telegraph:
				draw_circle(mid, 5.0 + tele_boost * 4.0, Color(0.95, 0.82, 0.46, 0.55))


class HighCrownBelfryDressing extends Node2D:
	var altar_rect := Rect2()

	func _init() -> void:
		z_index = -6
		set_process(false)
		set_physics_process(false)

	func _draw() -> void:
		if not altar_rect.has_area():
			return
		var cx := altar_rect.get_center().x
		var top_y := altar_rect.position.y
		var bone := Color(0.84, 0.86, 0.94, 0.90)
		var brass := Color(0.86, 0.70, 0.38, 0.90)
		var crimson := Color(0.88, 0.26, 0.34, 0.86)
		var dark := Color(0.08, 0.10, 0.16, 0.96)
		# Twin belfry sanctum columns & suspended silent crown bell
		for side: float in [-1.0, 1.0]:
			var px: float = cx + side * (altar_rect.size.x * 0.42)
			draw_rect(Rect2(px - 7.0, top_y - 132.0, 14.0, 132.0), dark)
			draw_line(Vector2(px - side * 2.0, top_y - 130.0), Vector2(px - side * 2.0, top_y), bone, 2.2, true)
		var arch := PackedVector2Array([
			Vector2(cx - altar_rect.size.x * 0.44, top_y - 128.0),
			Vector2(cx - altar_rect.size.x * 0.24, top_y - 178.0),
			Vector2(cx, top_y - 198.0),
			Vector2(cx + altar_rect.size.x * 0.24, top_y - 178.0),
			Vector2(cx + altar_rect.size.x * 0.44, top_y - 128.0),
		])
		draw_polyline(arch, dark, 8.0, true)
		draw_polyline(arch, brass, 2.8, true)
		# Inverted ceremonial crown-bell above the sanctum plinth
		var bell_top := top_y - 168.0
		draw_line(Vector2(cx, top_y - 196.0), Vector2(cx, bell_top), brass, 2.4, true)
		draw_colored_polygon(PackedVector2Array([
			Vector2(cx - 22.0, bell_top + 38.0),
			Vector2(cx - 14.0, bell_top),
			Vector2(cx + 14.0, bell_top),
			Vector2(cx + 22.0, bell_top + 38.0),
		]), dark)
		draw_polyline(PackedVector2Array([
			Vector2(cx - 22.0, bell_top + 38.0),
			Vector2(cx - 14.0, bell_top),
			Vector2(cx + 14.0, bell_top),
			Vector2(cx + 22.0, bell_top + 38.0),
		]), bone, 2.2, true)
		draw_circle(Vector2(cx, bell_top + 42.0), 4.8, crimson)


func configure(config: Dictionary, art_theme: String) -> void:
	theme_id = art_theme
	region_id = String(config.get("id", ""))
	var world_dict: Variant = config.get("world", {})
	if world_dict is Dictionary:
		world_width = float((world_dict as Dictionary).get("width", 5550.0))
		world_height = float((world_dict as Dictionary).get("height", 3412.0))

	min_sky_y = 0.0
	for room in config.get("map_rooms", []):
		if room is Dictionary:
			var lr := _rect2((room as Dictionary).get("layout_rect", []))
			if lr.has_area():
				min_sky_y = minf(min_sky_y, lr.position.y)
			var cb := _rect2((room as Dictionary).get("camera_bounds", []))
			if cb.has_area():
				min_sky_y = minf(min_sky_y, cb.position.y)
	for plat in config.get("platforms", []):
		if plat is Dictionary:
			var pr := _rect2((plat as Dictionary).get("rect", []))
			if pr.has_area():
				min_sky_y = minf(min_sky_y, pr.position.y)
	for anc in config.get("grapple_anchors", []):
		if anc is Dictionary:
			var ap := _vec2((anc as Dictionary).get("position", [0, 0]))
			min_sky_y = minf(min_sky_y, ap.y - 120.0)

	spire_zones.clear()
	var spire_cfg: Variant = config.get("spiral_crown_spire", {})
	if spire_cfg is Dictionary:
		var spire_dict := spire_cfg as Dictionary
		belfry_rect = _rect2(spire_dict.get("belfry_altar_rect", []))
		belfry_title = String(spire_dict.get("belfry_title", ""))
		for raw_zone in spire_dict.get("camera_zones", []):
			if not (raw_zone is Dictionary):
				continue
			var zd := raw_zone as Dictionary
			var zid := String(zd.get("id", ""))
			var zbounds := _rect2(zd.get("camera_bounds", []))
			var ztriggers: Array[Rect2] = []
			for tr in zd.get("visit_rects", []):
				var trect := _rect2(tr)
				if trect.has_area():
					ztriggers.append(trect)
					min_sky_y = minf(min_sky_y, trect.position.y)
			if not zid.is_empty() and zbounds.has_area() and not ztriggers.is_empty():
				min_sky_y = minf(min_sky_y, zbounds.position.y)
				spire_zones.append({
					"id": zid,
					"bounds": zbounds,
					"triggers": ztriggers,
					"drop_preview": _rect2(zd.get("camera_drop_preview", [])),
					"soft_seam": String(zd.get("camera_soft_seam", "")),
				})
		if belfry_rect.has_area():
			spire_dressings = HighCrownBelfryDressing.new()
			spire_dressings.name = "HighCrownBelfryDressing"
			(spire_dressings as HighCrownBelfryDressing).altar_rect = belfry_rect
			add_child(spire_dressings)

	for raw in config.get("obsidian_crown_gimmicks", []):
		if not (raw is Dictionary):
			continue
		var entry := raw as Dictionary
		var kind := String(entry.get("kind", ""))
		match kind:
			"gale_gust_zone":
				var gale := GaleGustZone.new()
				gale.configure(entry)
				add_child(gale)
				gale_zones.append(gale)
				min_sky_y = minf(min_sky_y, gale.zone_rect.position.y)
			"funicular_carriage":
				var funic := FunicularCarriage.new()
				funic.configure(entry)
				add_child(funic)
				funiculars.append(funic)
				min_sky_y = minf(min_sky_y, minf(funic.start_pos.y, funic.end_pos.y) - 120.0)
			"clockwork_conveyor":
				var conv := ClockworkConveyor.new()
				conv.configure(entry)
				add_child(conv)
				conveyors.append(conv)
				min_sky_y = minf(min_sky_y, conv.belt_rect.position.y - 120.0)
			"gear_pendulum_perch":
				var pend := GearPendulumPerch.new()
				pend.configure(entry)
				add_child(pend)
				pendulums.append(pend)
				min_sky_y = minf(min_sky_y, pend.pivot.y - 80.0)
			"resonance_phase_bridge":
				var bridge := ResonancePhaseBridge.new()
				bridge.configure(entry)
				add_child(bridge)
				phase_bridges.append(bridge)
				min_sky_y = minf(min_sky_y, bridge.bridge_rect.position.y - 120.0)

	if min_sky_y < -80.0:
		var backdrop := SkySpireBackdrop.new()
		backdrop.name = "ObsidianCrownSkyBackdrop"
		backdrop.theme_id = theme_id
		backdrop.world_width = world_width
		backdrop.top_y = min_sky_y - 180.0
		if belfry_rect.has_area():
			backdrop.belfry_center = belfry_rect.get_center()
		add_child(backdrop)
		sky_backdrop = backdrop

	call_deferred("_post_build_sync", config)


func _post_build_sync(config: Dictionary) -> void:
	if not is_inside_tree():
		return
	var host := LEVEL_HOST.of(self)
	if is_instance_valid(host) and not bool(host.get("world_mode")):
		_ensure_standalone_grapple_anchors(host, config)
	_sync_host_camera_and_zones()


func _ensure_standalone_grapple_anchors(host: Node, config: Dictionary) -> void:
	var region_parent := LEVEL_HOST.region_parent(host)
	if not is_instance_valid(region_parent):
		return
	for raw in config.get("grapple_anchors", []):
		if not (raw is Dictionary):
			continue
		var data := raw as Dictionary
		var aid := String(data.get("id", "grapple_anchor"))
		if region_parent.get_node_or_null(aid) != null:
			continue
		var anchor := Node2D.new()
		anchor.name = aid
		anchor.position = _vec2(data.get("position", [0, 0]))
		anchor.set_meta("required_ability", String(data.get("required_ability", "echo_hook")))
		anchor.set_meta("grapple_enabled", true)
		anchor.add_to_group("grapple_anchor")
		var ring := Line2D.new()
		ring.name = "CopperGrappleRing"
		ring.width = 3.0
		ring.default_color = Color(0.80, 0.62, 0.30)
		for index in 25:
			ring.add_point(Vector2.from_angle(TAU * float(index) / 24.0) * 13.0)
		anchor.add_child(ring)
		var chain := Line2D.new()
		chain.width = 2.0
		chain.default_color = Color(0.48, 0.43, 0.28)
		chain.add_point(Vector2(0, -45))
		chain.add_point(Vector2(0, -13))
		anchor.add_child(chain)
		region_parent.add_child(anchor)


func sync_camera_now() -> void:
	_sync_host_camera_and_zones()


func _sync_host_camera_and_zones() -> void:
	var host := LEVEL_HOST.of(self)
	if not is_instance_valid(host):
		return
	var player_var: Variant = host.get("player")
	if not (player_var is CharacterBody2D) or not is_instance_valid(player_var):
		return
	var player := player_var as CharacterBody2D
	var focus: Variant = player.get("camera_focus")
	var room_cam: Variant = player.get("room_camera")
	var camera := player.get_node_or_null("Camera2D") as Camera2D
	if focus != null and min_sky_y < 80.0:
		var desired_top := minf(-120.0, min_sky_y - 180.0)
		var cur_bounds: Rect2 = focus.region_bounds
		if cur_bounds.has_area() and cur_bounds.position.y > desired_top:
			var bottom_end := cur_bounds.end.y
			focus.region_bounds = Rect2(
				cur_bounds.position.x,
				desired_top,
				cur_bounds.size.x,
				bottom_end - desired_top
			)
			if camera != null:
				focus.apply_limits(camera)
	if room_cam != null and not spire_zones.is_empty():
		var existing_ids := {}
		for z in room_cam.zones:
			if z is Dictionary:
				existing_ids[String((z as Dictionary).get("id", ""))] = true
		var added := false
		for sz in spire_zones:
			var sid := String(sz.get("id", ""))
			if not existing_ids.has(sid):
				room_cam.zones.append(sz.duplicate(true))
				existing_ids[sid] = true
				added = true
		if added and focus != null:
			room_cam.update(focus, player.global_position)
			if camera != null:
				focus.apply_limits(camera)


func _paused_for_host(host: Node) -> bool:
	if not is_instance_valid(host):
		return false
	if (&"world_loading" in host and bool(host.get("world_loading"))) or (&"chapter_transitioning" in host and bool(host.get("chapter_transitioning"))):
		return true
	var ov: Variant = host.get("active_overlay")
	if ov is String and not (ov as String).is_empty():
		return true
	var p: Variant = host.get("player")
	if p is Node and is_instance_valid(p):
		if (&"hp" in p and float(p.get("hp")) <= 0.0) or (&"death_timer" in p and float(p.get("death_timer")) > 0.0):
			return true
		if &"ui_input_locked" in p and bool(p.get("ui_input_locked")):
			return true
	return false


func _process(_delta: float) -> void:
	_sync_host_camera_and_zones()


func _physics_process(delta: float) -> void:
	if not is_finite(delta) or delta <= 0.0:
		return
	_sync_host_camera_and_zones()
	var host := LEVEL_HOST.of(self)
	var paused := _paused_for_host(host)
	var player: CharacterBody2D = null
	if is_instance_valid(host) and host.get("player") is CharacterBody2D:
		player = host.get("player") as CharacterBody2D

	for funic in funiculars:
		(funic as FunicularCarriage).step_carriage(player, host, delta, paused)
	for pend in pendulums:
		(pend as GearPendulumPerch).step_pendulum(player, delta, paused)
	for bridge in phase_bridges:
		(bridge as ResonancePhaseBridge).step_bridge(delta, paused)

	var active_belt_speed := 0.0
	for conv in conveyors:
		var spd := (conv as ClockworkConveyor).step_conveyor(player, delta, paused)
		if not is_zero_approx(spd):
			active_belt_speed = spd

	if is_instance_valid(player) and not paused:
		if not is_zero_approx(active_belt_speed):
			_conveyor_jump_grace = 0.10
			_conveyor_jump_speed = active_belt_speed
			_conveyor_jump_applied = false
		elif _conveyor_jump_grace > 0.0:
			_conveyor_jump_grace = maxf(0.0, _conveyor_jump_grace - delta)
			if not player.is_on_floor() and player.velocity.y < -180.0 and not _conveyor_jump_applied:
				player.velocity.x += _conveyor_jump_speed * 0.85
				_conveyor_jump_applied = true

	for gale in gale_zones:
		var gz := gale as GaleGustZone
		gz.step_wind(player, delta, paused)
		if gz.is_gust_active() and is_instance_valid(host) and is_instance_valid(host.get("chapter_terrain")):
			var brazier_back := (host.get("chapter_terrain") as Node).get_node_or_null("SwitchbackBrazierBack")
			if brazier_back != null and brazier_back.has_method("apply_wind_impulse"):
				brazier_back.apply_wind_impulse(gz.zone_rect.get_center(), gz.wind_dir_x, gz.zone_rect.size.x * 0.5, gz.gust_intensity * 0.25)

	if not belfry_announced and belfry_rect.has_area() and not belfry_title.is_empty() and is_instance_valid(player) and is_instance_valid(host):
		if player.is_on_floor() and absf(player.global_position.x - belfry_rect.get_center().x) <= belfry_rect.size.x * 0.5 + 16.0 and absf(player.global_position.y - belfry_rect.position.y) <= 18.0:
			belfry_announced = true
			if host.has_method("_toast"):
				host._toast(belfry_title)


func find_gimmick(gimmick_id: String) -> Node2D:
	return get_node_or_null(gimmick_id) as Node2D
