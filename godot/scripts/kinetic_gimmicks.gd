extends Node2D
## Universal Silksong-inspired non-harmful spatial & kinetic gimmick framework.
## Deep Docks / Bone Bottom physical interactions:
##   1. "resonance_bell_gate"    - Bronze mother bell & 4.5s timed acoustic gate with golden wave rings & overtone tremor
##   2. "swinging_bell_platform" - Struck pendulum bell-clapper platform (AnimatableBody2D) with directional slash momentum
##   3. "steam_updraft"          - Intermittent steam updraft well (2.6s vent / 1.4s pressure charge) with cloak-glide lift
##   4. "waterwheel_float_bridge"- Waterwheel-coupled sinusoidal rising/falling riveted copper-wood pontoon bridge
##   5. "flip_plate"             - Timed clockwork gear flip plate (ratchet warning tremor -> 1.2s flip -> reset)
##
## Strictly 100% trap-free: deals zero contact/crush damage, never uses "hazards"/"traps",
## and never enters "hazard" or "pogo_surface" groups.

const CONTAINER_GROUP := "kinetic_gimmicks_container"
const GIMMICK_GROUP := "kinetic_gimmick"
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const PLATFORM_BODY := preload("res://scripts/world_platform_body.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const GIMMICK_ART := preload("res://scripts/world_gimmick_art.gd")

const PLAYER_HALF_W := 17.0
const PLAYER_HEIGHT := 84.0
const SFX_HEARING_DISTANCE := 720.0
const AMBIENT_SFX_DISTANCE := 440.0
const DRAW_CULL_MARGIN := 260.0

const GIMMICK_PALETTES := {
	"moss_cavern": {
		"ink": Color(0.035, 0.055, 0.048, 0.96),
		"stone_dark": Color(0.11, 0.16, 0.14, 0.95),
		"stone_mid": Color(0.19, 0.27, 0.22, 0.94),
		"metal": Color(0.45, 0.41, 0.25, 0.96),
		"metal_lit": Color(0.76, 0.66, 0.38, 0.94),
		"wood": Color(0.28, 0.22, 0.15, 0.95),
		"chain": Color(0.34, 0.36, 0.27, 0.90),
		"gold": Color(0.96, 0.82, 0.42, 0.92),
		"steam": Color(0.93, 0.96, 0.92, 0.72),
		"accent": Color(0.54, 0.86, 0.72, 0.86),
	},
	"rain_foundry": {
		"ink": Color(0.032, 0.048, 0.060, 0.96),
		"stone_dark": Color(0.10, 0.15, 0.18, 0.95),
		"stone_mid": Color(0.19, 0.27, 0.31, 0.94),
		"metal": Color(0.52, 0.38, 0.25, 0.96),
		"metal_lit": Color(0.80, 0.61, 0.39, 0.94),
		"wood": Color(0.31, 0.22, 0.16, 0.95),
		"chain": Color(0.35, 0.46, 0.50, 0.90),
		"gold": Color(0.96, 0.80, 0.44, 0.92),
		"steam": Color(0.96, 0.95, 0.90, 0.78),
		"accent": Color(0.64, 0.88, 0.94, 0.86),
	},
	"salt_archive": {
		"ink": Color(0.055, 0.046, 0.062, 0.96),
		"stone_dark": Color(0.18, 0.16, 0.21, 0.95),
		"stone_mid": Color(0.32, 0.29, 0.33, 0.94),
		"metal": Color(0.62, 0.55, 0.42, 0.96),
		"metal_lit": Color(0.88, 0.80, 0.58, 0.94),
		"wood": Color(0.36, 0.28, 0.22, 0.95),
		"chain": Color(0.64, 0.57, 0.42, 0.90),
		"gold": Color(0.98, 0.86, 0.52, 0.92),
		"steam": Color(0.96, 0.94, 0.89, 0.74),
		"accent": Color(0.92, 0.84, 0.62, 0.86),
	},
	"string_greenhouse": {
		"ink": Color(0.038, 0.058, 0.044, 0.96),
		"stone_dark": Color(0.13, 0.18, 0.13, 0.95),
		"stone_mid": Color(0.24, 0.30, 0.20, 0.94),
		"metal": Color(0.46, 0.52, 0.32, 0.96),
		"metal_lit": Color(0.72, 0.80, 0.48, 0.94),
		"wood": Color(0.32, 0.23, 0.16, 0.95),
		"chain": Color(0.38, 0.48, 0.30, 0.90),
		"gold": Color(0.96, 0.86, 0.50, 0.92),
		"steam": Color(0.94, 0.97, 0.90, 0.74),
		"accent": Color(0.88, 0.62, 0.68, 0.86),
	},
	"obsidian_pilgrim": {
		"ink": Color(0.036, 0.030, 0.044, 0.96),
		"stone_dark": Color(0.11, 0.10, 0.14, 0.95),
		"stone_mid": Color(0.21, 0.18, 0.25, 0.94),
		"metal": Color(0.48, 0.36, 0.32, 0.96),
		"metal_lit": Color(0.84, 0.54, 0.34, 0.94),
		"wood": Color(0.26, 0.19, 0.18, 0.95),
		"chain": Color(0.34, 0.30, 0.38, 0.90),
		"gold": Color(0.98, 0.68, 0.34, 0.92),
		"steam": Color(0.94, 0.90, 0.86, 0.74),
		"accent": Color(0.96, 0.52, 0.28, 0.86),
	},
	"silent_crown": {
		"ink": Color(0.038, 0.044, 0.064, 0.96),
		"stone_dark": Color(0.15, 0.17, 0.24, 0.95),
		"stone_mid": Color(0.29, 0.32, 0.41, 0.94),
		"metal": Color(0.60, 0.64, 0.74, 0.96),
		"metal_lit": Color(0.88, 0.90, 0.96, 0.94),
		"wood": Color(0.28, 0.28, 0.35, 0.95),
		"chain": Color(0.66, 0.68, 0.76, 0.90),
		"gold": Color(0.96, 0.86, 0.58, 0.92),
		"steam": Color(0.93, 0.95, 0.99, 0.76),
		"accent": Color(0.88, 0.34, 0.44, 0.86),
	},
}

var theme_id: String = "moss_cavern"
var palette: Dictionary = GIMMICK_PALETTES["moss_cavern"]
var gimmicks: Array[Node2D] = []
var gimmicks_by_id: Dictionary = {}
var slash_sensor: Node2D = null
var _prev_player_attack_timer: float = 0.0
var _struck_in_swing: Dictionary = {}


static func normalize_theme(raw_theme: String) -> String:
	var key := raw_theme.strip_edges().to_lower()
	if key.is_empty() or key == "moss_bell":
		return "moss_cavern"
	return key if GIMMICK_PALETTES.has(key) else "moss_cavern"


static func attach(parent: Node, config: Dictionary, raw_theme: String = "") -> Node2D:
	if not is_instance_valid(parent) or not (config is Dictionary):
		return null
	var items: Variant = config.get("kinetic_gimmicks", [])
	if not (items is Array) or items.is_empty():
		return null
	var stale := parent.get_node_or_null("KineticGimmicks")
	if stale != null:
		parent.remove_child(stale)
		stale.free()
	var container := new()
	container.name = "KineticGimmicks"
	container.z_index = 1
	container.configure(config, raw_theme)
	parent.add_child(container)
	return container


static func _vec2(raw: Variant, fallback: Vector2 = Vector2.ZERO) -> Vector2:
	if raw is Vector2:
		return raw if raw.is_finite() else fallback
	if raw is Array and raw.size() >= 2:
		var v := Vector2(float(raw[0]), float(raw[1]))
		return v if v.is_finite() else fallback
	return fallback


static func _rect2(raw: Variant, fallback: Rect2 = Rect2()) -> Rect2:
	if raw is Rect2:
		return raw if raw.size.x > 0.0 and raw.size.y > 0.0 else fallback
	if raw is Array and raw.size() >= 4:
		var r := Rect2(float(raw[0]), float(raw[1]), float(raw[2]), float(raw[3]))
		return r if r.position.is_finite() and r.size.is_finite() and r.size.x > 0.0 and r.size.y > 0.0 else fallback
	return fallback


static func _player_body_rect(player: CharacterBody2D) -> Rect2:
	return Rect2(player.global_position - Vector2(PLAYER_HALF_W, PLAYER_HEIGHT), Vector2(PLAYER_HALF_W * 2.0, PLAYER_HEIGHT))


static func _is_player_standing_on_deck(player: CharacterBody2D, deck_top_center: Vector2, half_width: float, step_y: float = 0.0) -> bool:
	if not is_instance_valid(player):
		return false
	if bool(player.get("jumped_this_frame")) or float(player.get("grapple_timer")) > 0.0:
		return false
	var tol_y := maxf(9.0, absf(step_y) + 7.0)
	return absf(player.global_position.x - deck_top_center.x) <= half_width + 12.0 \
		and absf(player.global_position.y - deck_top_center.y) <= tol_y \
		and player.velocity.y >= -6.0


static func _carry_rider_with_deck(player: CharacterBody2D, body: AnimatableBody2D, prev_top_center: Vector2, next_top_center: Vector2, half_width: float) -> bool:
	var motion := next_top_center - prev_top_center
	var riding := is_instance_valid(player) and _is_player_standing_on_deck(player, prev_top_center, half_width, motion.y)
	body.position = next_top_center
	if not riding or motion.is_zero_approx():
		return riding
	# Note: Because KineticGimmicks runs at physics priority -5 (before Player.move_and_slide),
	# AnimatableBody2D's transform update already supplies horizontal platform velocity to
	# CharacterBody2D.move_and_slide(). Only pre-lift vertical rise (motion.y < 0) so the
	# deck never penetrates the rider's feet before move_and_slide + floor_snap resolves.
	if motion.y < 0.0:
		var lift := Vector2(0.0, motion.y)
		var already_excepted := body in player.get_collision_exceptions()
		if not already_excepted:
			player.add_collision_exception_with(body)
		var blocked := player.test_move(player.global_transform, lift)
		if not already_excepted:
			player.remove_collision_exception_with(body)
		if not blocked:
			player.global_position += lift
	return true


static func _slash_line_clear(player: CharacterBody2D, target: Vector2, extra_exclude: Array[RID] = []) -> bool:
	if not is_instance_valid(player) or not player.is_inside_tree():
		return false
	var world := player.get_world_2d()
	if world == null or world.direct_space_state == null:
		return true
	var exclude: Array[RID] = [player.get_rid()]
	for rid in extra_exclude:
		if rid.is_valid():
			exclude.append(rid)
	var query := PhysicsRayQueryParameters2D.create(player.global_position + Vector2(0.0, -42.0), target, 1, exclude)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	return world.direct_space_state.intersect_ray(query).is_empty()


static func _play_world_sfx(node: Node2D, point: Vector2, audio_key: String, volume_db: float = -9.0, max_dist: float = SFX_HEARING_DISTANCE) -> void:
	var host := LEVEL_HOST.of(node)
	if not is_instance_valid(host) or not host.has_method("_play_sfx"):
		return
	var player: Variant = host.get("player")
	if is_instance_valid(player) and player is Node2D:
		if (player as Node2D).global_position.distance_squared_to(point) > max_dist * max_dist:
			return
	host._play_sfx(audio_key, volume_db)


static func _is_bounds_onscreen(node: Node2D, local_bounds: Rect2, margin: float = DRAW_CULL_MARGIN) -> bool:
	if not is_instance_valid(node) or not node.is_inside_tree():
		return true
	var vp := node.get_viewport_rect()
	if not vp.has_area():
		return true
	var canvas := node.get_global_transform_with_canvas()
	if not canvas.is_finite():
		return true
	return vp.grow(margin).intersects(canvas * local_bounds)


static func _draw_chain_links(canvas: CanvasItem, from_pt: Vector2, to_pt: Vector2, ink: Color, chain_col: Color, metal_lit: Color, link_len: float = 16.0) -> void:
	var span := to_pt - from_pt
	var total := span.length()
	if total < 2.0:
		return
	var dir := span / total
	var count := maxi(2, int(round(total / maxf(8.0, link_len))))
	var step := total / float(count)
	for i in count:
		var a := from_pt + dir * (float(i) * step + 1.0)
		var b := from_pt + dir * (float(i + 1) * step - 1.0)
		canvas.draw_line(a, b, ink, 6.2 if i % 2 == 0 else 4.2, false)
	for i in count:
		var a := from_pt + dir * (float(i) * step + 1.0)
		var b := from_pt + dir * (float(i + 1) * step - 1.0)
		if i % 2 == 0:
			canvas.draw_line(a, b, chain_col, 3.8, false)
			if step > 7.5:
				canvas.draw_line(a + dir * 2.4, b - dir * 2.4, ink, 1.7, false)
		else:
			canvas.draw_line(a, b, chain_col, 1.9, false)
	for i in count:
		var a := from_pt + dir * (float(i) * step + 1.0)
		canvas.draw_rect(Rect2(a - Vector2(1.0, 1.0), Vector2(2.0, 2.0)), metal_lit)
	canvas.draw_circle(to_pt, 2.5, ink)
	canvas.draw_circle(to_pt, 1.3, metal_lit)


static func _draw_gear_wheel(canvas: CanvasItem, center_pt: Vector2, radius: float, tooth_count: int, angle: float, ink: Color, body_col: Color, rim_col: Color, highlight_col: Color) -> void:
	var teeth := maxi(5, tooth_count)
	var step := TAU / float(teeth)
	var inner_r := radius * 0.84
	var outer_r := radius + clampf(radius * 0.28, 2.4, 4.2)
	var half_base := step * 0.28
	var half_tip := step * 0.16
	var ink_half_base := step * 0.33
	var ink_half_tip := step * 0.20
	var ink_poly := PackedVector2Array()
	var rim_poly := PackedVector2Array()
	ink_poly.resize(teeth * 4)
	rim_poly.resize(teeth * 4)
	for t_i in teeth:
		var a := angle + float(t_i) * step
		var idx := t_i * 4
		ink_poly[idx] = center_pt + Vector2.from_angle(a - ink_half_base) * (radius + 0.8)
		ink_poly[idx + 1] = center_pt + Vector2.from_angle(a - ink_half_tip) * (outer_r + 1.1)
		ink_poly[idx + 2] = center_pt + Vector2.from_angle(a + ink_half_tip) * (outer_r + 1.1)
		ink_poly[idx + 3] = center_pt + Vector2.from_angle(a + ink_half_base) * (radius + 0.8)
		rim_poly[idx] = center_pt + Vector2.from_angle(a - half_base) * inner_r
		rim_poly[idx + 1] = center_pt + Vector2.from_angle(a - half_tip) * outer_r
		rim_poly[idx + 2] = center_pt + Vector2.from_angle(a + half_tip) * outer_r
		rim_poly[idx + 3] = center_pt + Vector2.from_angle(a + half_base) * inner_r
	canvas.draw_colored_polygon(ink_poly, ink)
	canvas.draw_colored_polygon(rim_poly, rim_col)
	canvas.draw_circle(center_pt, radius - 0.8, body_col)
	canvas.draw_arc(center_pt, radius * 0.62, 0.0, TAU, 14, ink, 1.6, false)
	canvas.draw_arc(center_pt, radius * 0.84, -PI * 0.85, -PI * 0.15, 8, Color(highlight_col.r, highlight_col.g, highlight_col.b, 0.78), 1.4, false)
	for spoke_i in 2:
		var s_dir := Vector2.from_angle(angle + float(spoke_i) * PI * 0.5)
		var p0 := center_pt - s_dir * (radius * 0.62)
		var p1 := center_pt + s_dir * (radius * 0.62)
		canvas.draw_line(p0, p1, ink, 2.0, false)
		canvas.draw_line(p0, p1, highlight_col, 0.9, false)
	canvas.draw_circle(center_pt, radius * 0.30, ink)
	canvas.draw_circle(center_pt, radius * 0.16, highlight_col)


class SlashSensor extends Node2D:
	var owner_container: Node2D = null

	func _ready() -> void:
		process_physics_priority = 10
		set_process(false)

	func _physics_process(_delta: float) -> void:
		if is_instance_valid(owner_container) and owner_container.has_method("_poll_player_slashes"):
			owner_container._poll_player_slashes()


# ==============================================================================
# 1. ResonanceBellGate ("resonance_bell_gate")
# ==============================================================================
class ResonanceBellGate extends Node2D:
	var gimmick_id: String = ""
	var kind: String = "resonance_bell_gate"
	var theme_id: String = "moss_cavern"
	var pal: Dictionary = {}
	var physics_enabled: bool = true

	var bell_position: Vector2 = Vector2.ZERO
	var bell_half_size: Vector2 = Vector2(34.0, 38.0)
	var closed_rect: Rect2 = Rect2(0.0, 0.0, 26.0, 120.0)
	var slide_offset: Vector2 = Vector2(0.0, -116.0)
	var open_seconds: float = 4.5
	var open_timer: float = 0.0
	var is_open: bool = false
	var closing_held_by_player: bool = false
	var gate_open_ratio: float = 0.0
	var strike_count: int = 0
	var bell_sway_angle: float = 0.0
	var bell_sway_omega: float = 0.0
	var tremor_phase: float = 0.0
	var tremor_intensity: float = 0.0
	var wave_rings: Array[Dictionary] = []
	var decorative_clock: float = 0.0
	var last_draw_culled: bool = false
	var last_art_draws: int = 0

	var gate_body: AnimatableBody2D = null
	var gate_shape: CollisionShape2D = null

	func configure(data: Dictionary, palette_data: Dictionary, theme_key: String) -> void:
		gimmick_id = String(data.get("id", "resonance_bell_gate"))
		name = gimmick_id
		theme_id = theme_key
		pal = palette_data
		bell_position = preload("res://scripts/kinetic_gimmicks.gd")._vec2(data.get("bell_position", [0.0, 0.0]))
		closed_rect = preload("res://scripts/kinetic_gimmicks.gd")._rect2(data.get("gate_rect", [0.0, 0.0, 26.0, 120.0]))
		open_seconds = maxf(0.5, float(data.get("open_seconds", 4.5)))
		var default_slide := Vector2(0.0, -(closed_rect.size.y - 6.0))
		slide_offset = preload("res://scripts/kinetic_gimmicks.gd")._vec2(data.get("slide_offset", default_slide), default_slide)

		gate_body = AnimatableBody2D.new()
		gate_body.name = "ResonanceGateBody"
		gate_body.collision_layer = 1
		gate_body.collision_mask = 0
		gate_body.sync_to_physics = false
		gate_body.set_meta("wall_grip_disabled", true)
		gate_body.set_meta("ledge_mantle_disabled", true)
		gate_body.position = closed_rect.get_center()
		gate_shape = CollisionShape2D.new()
		var rect_shape := RectangleShape2D.new()
		rect_shape.size = closed_rect.size
		gate_shape.shape = rect_shape
		gate_body.add_child(gate_shape)
		add_child(gate_body)

	func _ready() -> void:
		add_to_group(GIMMICK_GROUP)
		set_process(false)
		set_physics_process(false)
		_sync_collision()

	func set_physics_enabled(active: bool) -> void:
		physics_enabled = active
		_sync_collision()

	func _sync_collision() -> void:
		if not is_instance_valid(gate_body) or not is_instance_valid(gate_shape):
			return
		var solid := physics_enabled and not is_open
		gate_body.collision_layer = 1 if solid else 0
		gate_shape.disabled = not solid

	func get_bell_strike_rect() -> Rect2:
		return Rect2(bell_position - bell_half_size, bell_half_size * 2.0)

	func get_excluded_rids() -> Array[RID]:
		if is_instance_valid(gate_body):
			return [gate_body.get_rid()]
		return []

	func is_countdown_trembling() -> bool:
		return is_open and open_timer > 0.0 and open_timer <= minf(1.5, open_seconds * 0.36)

	func acoustic_gauge_ratio() -> float:
		if not is_open or open_seconds <= 0.0:
			return 0.0
		return clampf(open_timer / open_seconds, 0.0, 1.0)

	func get_visual_bounds() -> Rect2:
		var bell_pad := 196.0 if not wave_rings.is_empty() else 68.0
		var bounds := Rect2(bell_position - Vector2(bell_pad, maxf(bell_pad, 84.0)), Vector2(bell_pad * 2.0, bell_pad * 2.0 + 18.0))
		bounds = bounds.merge(closed_rect.grow(28.0))
		bounds = bounds.merge(Rect2(closed_rect.position + slide_offset, closed_rect.size).grow(28.0))
		return bounds

	func on_player_slash(player: Node, dir: Vector2, contact: Vector2) -> void:
		strike_count += 1
		open_timer = open_seconds
		is_open = true
		closing_held_by_player = false
		var swing_dir := signf(dir.x) if absf(dir.x) > 0.1 else (1.0 if not is_instance_valid(player) else float(player.get("facing") if player.get("facing") != null else 1))
		if is_zero_approx(swing_dir):
			swing_dir = 1.0
		bell_sway_omega = clampf(bell_sway_omega + swing_dir * 5.8, -9.5, 9.5)
		bell_sway_angle = clampf(bell_sway_angle + swing_dir * 0.16, -0.52, 0.52)
		wave_rings.append({"radius": 14.0, "max_radius": 190.0, "alpha": 0.95})
		wave_rings.append({"radius": 4.0, "max_radius": 128.0, "alpha": 0.72})
		if player is CharacterBody2D and dir.y > 0.5 and not bool(player.get("attack_pogo_paid")):
			if player.has_method("_apply_downslash_bounce"):
				player._apply_downslash_bounce(contact)
				player.set("attack_pogo_paid", true)
		if is_instance_valid(player) and player.has_method("_spawn_hit_confirm_vfx"):
			player._spawn_hit_confirm_vfx(contact, player.get("current_attack"))
		_sync_collision()
		var kg := preload("res://scripts/kinetic_gimmicks.gd")
		kg._play_world_sfx(self, bell_position, "gate_crown", -7.5)
		kg._play_world_sfx(self, closed_rect.get_center(), "door_open", -9.0)
		queue_redraw()

	func step_gimmick(delta: float, player: CharacterBody2D) -> void:
		var need_redraw := false
		if MOTION.enabled:
			decorative_clock += minf(delta, 0.1)
		if absf(bell_sway_angle) > 0.002 or absf(bell_sway_omega) > 0.01:
			var accel := -196.0 * bell_sway_angle - 7.6 * bell_sway_omega
			bell_sway_omega += accel * delta
			bell_sway_angle += bell_sway_omega * delta
			need_redraw = true
		else:
			bell_sway_angle = 0.0
			bell_sway_omega = 0.0

		for idx in range(wave_rings.size() - 1, -1, -1):
			var ring: Dictionary = wave_rings[idx]
			ring["radius"] = float(ring["radius"]) + 280.0 * delta
			ring["alpha"] = maxf(0.0, 1.0 - float(ring["radius"]) / maxf(1.0, float(ring["max_radius"])))
			if float(ring["radius"]) >= float(ring["max_radius"]):
				wave_rings.remove_at(idx)
			else:
				wave_rings[idx] = ring
			need_redraw = true

		if is_open:
			if open_timer > 0.0:
				open_timer = maxf(0.0, open_timer - delta)
			var warn_window := minf(1.5, open_seconds * 0.36)
			if open_timer > 0.0 and open_timer <= warn_window:
				var urgency := 1.0 - (open_timer / maxf(0.01, warn_window))
				tremor_phase += delta * lerpf(26.0, 56.0, urgency)
				tremor_intensity = lerpf(1.2, 3.6, urgency)
			elif open_timer <= 0.0:
				var player_blocking := false
				if is_instance_valid(player):
					var p_rect := preload("res://scripts/kinetic_gimmicks.gd")._player_body_rect(player)
					player_blocking = p_rect.intersects(closed_rect.grow(4.0))
				if player_blocking:
					closing_held_by_player = true
					tremor_phase += delta * 42.0
					tremor_intensity = 2.4
				else:
					closing_held_by_player = false
					is_open = false
					tremor_intensity = 0.0
					_sync_collision()
					preload("res://scripts/kinetic_gimmicks.gd")._play_world_sfx(self, closed_rect.get_center(), "lever_latch", -9.5)
			else:
				tremor_intensity = 0.35
				tremor_phase += delta * 14.0
			need_redraw = true
		else:
			tremor_intensity = 0.0

		var target_ratio := 1.0 if is_open else 0.0
		if not is_equal_approx(gate_open_ratio, target_ratio):
			gate_open_ratio = move_toward(gate_open_ratio, target_ratio, delta * 4.8)
			if is_instance_valid(gate_body):
				gate_body.position = closed_rect.get_center() + slide_offset * gate_open_ratio
			need_redraw = true

		if last_draw_culled and preload("res://scripts/kinetic_gimmicks.gd")._is_bounds_onscreen(self, get_visual_bounds()):
			need_redraw = true
		if need_redraw:
			queue_redraw()

	func _draw() -> void:
		if pal.is_empty():
			return
		var kg := preload("res://scripts/kinetic_gimmicks.gd")
		if not kg._is_bounds_onscreen(self, get_visual_bounds()):
			last_draw_culled = true
			last_art_draws = 0
			return
		last_draw_culled = false
		last_art_draws = 0
		var ink: Color = pal.ink
		var stone_dark: Color = pal.stone_dark
		var stone_mid: Color = pal.stone_mid
		var metal: Color = pal.metal
		var metal_lit: Color = pal.metal_lit
		var gold: Color = pal.gold
		var chain_col: Color = pal.chain
		var accent: Color = pal.accent
		var dec_t := decorative_clock

		# 1. Arched dual-filament acoustic conduit trace between mother bell and distant gate
		var conduit_start := bell_position + Vector2(0.0, -34.0)
		var gate_top := closed_rect.position + Vector2(closed_rect.size.x * 0.5, 8.0)
		var mid_ctrl := (conduit_start + gate_top) * 0.5 + Vector2(0.0, -38.0)
		var conduit_alpha := 0.68 if is_open else 0.24
		var conduit_col := Color(gold.r, gold.g, gold.b, conduit_alpha)
		var conduit_pts := PackedVector2Array()
		for seg_i in 9:
			var t := float(seg_i) / 8.0
			var inv := 1.0 - t
			var pt := inv * inv * conduit_start + 2.0 * inv * t * mid_ctrl + t * t * gate_top
			if is_open:
				var hum := sin(t * TAU * 3.0 - dec_t * 14.0) * (1.8 if MOTION.enabled else 0.0)
				pt.y += hum * sin(t * PI)
			conduit_pts.append(pt)
		if is_open:
			draw_polyline(conduit_pts, Color(ink.r, ink.g, ink.b, 0.42), 3.6, false)
		draw_polyline(conduit_pts, conduit_col, 1.9 if is_open else 1.4, false)
		if is_open:
			for bead_i in 3:
				var bt := fposmod(dec_t * 0.72 + float(bead_i) / 3.0, 1.0)
				var bi := 1.0 - bt
				var bp := bi * bi * conduit_start + 2.0 * bi * bt * mid_ctrl + bt * bt * gate_top
				draw_circle(bp, 3.0, Color(gold.r, gold.g, gold.b, 0.82))

		# 2. Hand-Drawn Bronze Mother Bell Shrine (A-013) with safe procedural fallback
		var bell_tint := Color(1.10, 1.04, 0.94, 1.0) if is_open else Color.WHITE
		var bell_art_drawn := GIMMICK_ART.draw_rotated_slice(
			self,
			"resonance_bell_gate",
			"mother_bell",
			bell_position + Vector2(0.0, -32.0),
			bell_sway_angle * 0.24,
			Rect2(-44.0, -44.0, 88.0, 118.0),
			bell_tint
		)
		if bell_art_drawn:
			last_art_draws += 1
		else:
			var yoke_top := bell_position + Vector2(0.0, -58.0)
			# Gothic stepped stone-and-bronze overhead yoke beam & arch corbels
			var yoke_arch := PackedVector2Array([
				yoke_top + Vector2(-30.0, 2.0),
				yoke_top + Vector2(-24.0, -8.0),
				yoke_top + Vector2(-10.0, -13.0),
				yoke_top + Vector2(0.0, -18.0),
				yoke_top + Vector2(10.0, -13.0),
				yoke_top + Vector2(24.0, -8.0),
				yoke_top + Vector2(30.0, 2.0),
			])
			draw_colored_polygon(yoke_arch, stone_dark)
			draw_polyline(PackedVector2Array([yoke_arch[0], yoke_arch[1], yoke_arch[2], yoke_arch[3], yoke_arch[4], yoke_arch[5], yoke_arch[6], yoke_arch[0]]), ink, 2.4, false)
			draw_rect(Rect2(yoke_top.x - 28.0, yoke_top.y - 5.0, 56.0, 9.0), ink)
			draw_rect(Rect2(yoke_top.x - 25.0, yoke_top.y - 3.0, 50.0, 5.0), stone_mid)
			draw_rect(Rect2(yoke_top.x - 24.0, yoke_top.y - 3.8, 48.0, 1.6), metal_lit)
			# Carved gothic trefoil crest & side bronze saddle ears
			for ear_side: float in [-1.0, 1.0]:
				var ear_pt := yoke_top + Vector2(ear_side * 19.0, -2.0)
				draw_circle(ear_pt, 4.2, ink)
				draw_circle(ear_pt, 2.4, metal_lit)
			draw_circle(yoke_top + Vector2(0.0, -11.0), 4.8, ink)
			draw_circle(yoke_top + Vector2(0.0, -11.0), 2.8, gold if is_open else metal_lit)
			# Articulated wrought-iron suspension chain to bell crown
			var pivot_pt := bell_position + Vector2(0.0, -26.0)
			kg._draw_chain_links(self, yoke_top + Vector2(0.0, 2.0), pivot_pt, ink, chain_col, metal_lit, 16.0)

			var b_dir := Vector2.from_angle(PI * 0.5 + bell_sway_angle)
			var b_perp := Vector2(-b_dir.y, b_dir.x)
			var crown_pt := pivot_pt + b_dir * 6.0
			var shoulder_pt := pivot_pt + b_dir * 16.0
			var waist_pt := pivot_pt + b_dir * 30.0
			var rim_center := pivot_pt + b_dir * 43.0
			# Carved bronze crown cannon loops
			for lug_side: float in [-1.0, 1.0]:
				var lug_c := crown_pt + b_perp * (lug_side * 7.5) - b_dir * 2.5
				draw_circle(lug_c, 4.0, ink)
				draw_circle(lug_c, 2.2, metal_lit)
			# Sculpted gothic bronze bell body with waist curve & flared sound-bow
			var bell_poly := PackedVector2Array([
				crown_pt - b_perp * 10.5,
				crown_pt + b_perp * 10.5,
				shoulder_pt + b_perp * 16.5,
				waist_pt + b_perp * 20.0,
				rim_center + b_perp * 27.0,
				rim_center + b_perp * 23.0 + b_dir * 3.0,
				rim_center - b_perp * 23.0 + b_dir * 3.0,
				rim_center - b_perp * 27.0,
				waist_pt - b_perp * 20.0,
				shoulder_pt - b_perp * 16.5,
			])
			draw_colored_polygon(bell_poly, metal.lerp(gold, 0.24) if is_open else metal)
			# Interior bell cavity recess under sound-bow
			var cavity := PackedVector2Array([
				rim_center - b_perp * 21.0,
				rim_center + b_perp * 21.0,
				rim_center + b_perp * 16.0 + b_dir * 4.5,
				rim_center - b_perp * 16.0 + b_dir * 4.5,
			])
			draw_colored_polygon(cavity, stone_dark)
			var bell_outline := PackedVector2Array()
			for bp in bell_poly:
				bell_outline.append(bp)
			bell_outline.append(bell_poly[0])
			draw_polyline(bell_outline, ink, 2.6, false)
			# Engraved gothic shoulder & sound-bow relief bands + specular sheen
			draw_line(shoulder_pt - b_perp * 14.0, shoulder_pt + b_perp * 14.0, gold if is_open else metal_lit, 2.2, false)
			draw_line(waist_pt - b_perp * 17.5, waist_pt + b_perp * 17.5, ink, 1.8, false)
			draw_line(waist_pt - b_perp * 17.0 + b_dir * 2.0, waist_pt + b_perp * 17.0 + b_dir * 2.0, metal_lit, 1.4, false)
			draw_line(rim_center - b_perp * 24.0 - b_dir * 2.5, rim_center + b_perp * 24.0 - b_dir * 2.5, gold if is_open else metal_lit, 2.6, false)
			draw_line(crown_pt - b_perp * 6.0 + b_dir * 3.0, rim_center - b_perp * 17.5 - b_dir * 4.0, Color(gold.r, gold.g, gold.b, 0.45 if is_open else 0.24), 2.2, false)
			# Articulated bronze clapper rod & faceted striker orb
			var clapper_sway := sin(bell_sway_angle * 1.7) * 6.0
			var clapper_pt := rim_center + b_dir * 8.5 + b_perp * clapper_sway
			draw_line(rim_center - b_dir * 4.0, clapper_pt, ink, 3.4, false)
			draw_line(rim_center - b_dir * 4.0, clapper_pt, metal_lit, 1.4, false)
			draw_circle(clapper_pt, 6.0, ink)
			draw_circle(clapper_pt, 4.1, gold if is_open else metal_lit)
			draw_circle(clapper_pt - b_perp * 1.3 - b_dir * 1.3, 1.5, Color(1.0, 0.96, 0.82, 0.78))

		# Radial Acoustic Remaining-Time Ring Gauge around Mother Bell
		var gauge_r := 40.0
		var remain := acoustic_gauge_ratio()
		var urgent := is_countdown_trembling()
		# Subtle carved dormant dial bezel & 8 compass tick notches
		draw_arc(bell_position, gauge_r, 0.0, TAU, 24, Color(ink.r, ink.g, ink.b, 0.56 if is_open else 0.24), 5.0 if is_open else 2.2, false)
		draw_arc(bell_position, gauge_r, 0.0, TAU, 24, Color(metal.r, metal.g, metal.b, 0.36 if is_open else 0.22), 1.6, false)
		for tick_i in 8:
			var ta := -PI * 0.5 + float(tick_i) * TAU / 8.0
			var t_dir := Vector2.from_angle(ta)
			var lit_tick := is_open and (float(tick_i) / 8.0) <= remain
			draw_line(bell_position + t_dir * (gauge_r - 3.6), bell_position + t_dir * (gauge_r + 3.4), gold if lit_tick else Color(metal_lit.r, metal_lit.g, metal_lit.b, 0.35), 1.6 if lit_tick else 1.1, false)
		if is_open and remain > 0.0:
			var pulse := 0.5 + 0.5 * sin(dec_t * 16.0) if MOTION.enabled else 0.5
			var arc_col := gold.lerp(accent, 0.28 + 0.32 * pulse) if urgent else gold
			draw_arc(bell_position, gauge_r, -PI * 0.5, -PI * 0.5 + TAU * remain, 24, Color(arc_col.r, arc_col.g, arc_col.b, 0.94), 3.4, false)
			draw_arc(bell_position, gauge_r - 5.5, -PI * 0.5, -PI * 0.5 + TAU * remain, 18, Color(arc_col.r, arc_col.g, arc_col.b, 0.36), 1.4, false)
			var tip_pt := bell_position + Vector2.from_angle(-PI * 0.5 + TAU * remain) * gauge_r
			draw_circle(tip_pt, 4.4, ink)
			draw_circle(tip_pt, 2.8, arc_col)
			draw_circle(tip_pt, 1.4, Color(1.0, 0.97, 0.86, 0.95))
		for ring in wave_rings:
			var rad := float(ring["radius"])
			var a := float(ring["alpha"])
			draw_arc(bell_position, rad, 0.0, TAU, 24, Color(gold.r, gold.g, gold.b, a * 0.78), 2.5, false)
			if rad > 14.0:
				draw_arc(bell_position, rad - 7.5, 0.0, TAU, 18, Color(accent.r, accent.g, accent.b, a * 0.34), 1.3, false)

		# 3. Distant Resonant Stone/Bronze Gate Frame & Shimmering Harmonic Chord Filaments
		var frame_rect := closed_rect.grow_individual(5.0, 12.0, 5.0, 2.0)
		draw_rect(Rect2(frame_rect.position.x, frame_rect.position.y, frame_rect.size.x, 14.0), ink)
		draw_rect(Rect2(frame_rect.position.x + 2.0, frame_rect.position.y + 2.0, frame_rect.size.x - 4.0, 10.0), stone_mid)
		draw_rect(Rect2(frame_rect.position.x + 2.0, frame_rect.position.y + 1.2, frame_rect.size.x - 4.0, 1.6), metal_lit)
		# Guide tracks with forged rail lugs
		var track_col := Color(stone_dark.r, stone_dark.g, stone_dark.b, 0.65)
		draw_rect(Rect2(closed_rect.position.x - 1.4, closed_rect.position.y, 2.8, closed_rect.size.y), track_col)
		draw_rect(Rect2(closed_rect.end.x - 1.4, closed_rect.position.y, 2.8, closed_rect.size.y), track_col)

		var jitter := Vector2(sin(tremor_phase) * tremor_intensity, cos(tremor_phase * 1.3) * tremor_intensity * 0.35)
		var cur_rect := Rect2(closed_rect.position + slide_offset * gate_open_ratio + jitter, closed_rect.size)
		var gate_art_w := clampf(cur_rect.size.x + 30.0, 52.0, 76.0)
		var gate_art_rect := Rect2(cur_rect.get_center().x - gate_art_w * 0.5, cur_rect.position.y - 12.0, gate_art_w, cur_rect.size.y + 16.0)
		var gate_tint := Color(1.14, 1.08, 0.94, 0.94) if is_open else Color.WHITE
		var gate_art_drawn := GIMMICK_ART.draw_slice(self, "resonance_bell_gate", "sound_gate", gate_art_rect, gate_tint)
		if gate_art_drawn:
			last_art_draws += 1
		else:
			draw_rect(cur_rect, ink)
			draw_rect(cur_rect.grow(-2.5), stone_dark)
			var bar_col := metal_lit if not is_open else gold.lerp(metal_lit, 0.35)
			var y_top_fb := cur_rect.position.y + 5.0
			var y_bot_fb := cur_rect.end.y - 5.0
			var bar_h_fb := maxf(2.0, y_bot_fb - y_top_fb)
			for bar_ratio: float in [0.26, 0.5, 0.74]:
				var bx := cur_rect.position.x + cur_rect.size.x * bar_ratio
				if is_open:
					draw_rect(Rect2(bx - 2.1, y_top_fb + 4.0, 4.2, maxf(1.0, bar_h_fb - 8.0)), Color(accent.r, accent.g, accent.b, 0.44))
				draw_rect(Rect2(bx - 1.1, y_top_fb, 2.2, bar_h_fb), bar_col)
			for rung_i in 4:
				var ry := lerpf(cur_rect.position.y + 16.0, cur_rect.end.y - 14.0, float(rung_i) / 3.0)
				draw_rect(Rect2(cur_rect.position.x + 2.0, ry - 1.8, cur_rect.size.x - 4.0, 3.6), ink)
				draw_rect(Rect2(cur_rect.position.x + 2.5, ry - 1.0, cur_rect.size.x - 5.0, 2.0), metal)
				draw_rect(Rect2(cur_rect.position.x + 3.4, ry - 1.1, 2.2, 2.2), metal_lit)
				draw_rect(Rect2(cur_rect.end.x - 5.6, ry - 1.1, 2.2, 2.2), metal_lit)
		# Dynamic shimmering harmonic chord filaments overlaid along the acoustic gate
		var chord_amp := (1.4 + minf(2.2, tremor_intensity * 0.7)) if is_open else 0.55
		var chord_active := MOTION.enabled
		var bar_ratios := [0.26, 0.5, 0.74]
		var y_top := cur_rect.position.y + 5.0
		var y_bot := cur_rect.end.y - 5.0
		var fil_col := Color(gold.r, gold.g, gold.b, 0.88 if is_open else 0.32)
		for bar_idx in bar_ratios.size():
			var bx := cur_rect.position.x + cur_rect.size.x * float(bar_ratios[bar_idx])
			var fil_pts := PackedVector2Array()
			for s_i in 7:
				var ft := float(s_i) / 6.0
				var env := sin(ft * PI)
				var wave := sin(ft * TAU * 2.0 + dec_t * (16.0 if is_open else 4.5) + float(bar_idx) * 2.1) if chord_active else 0.0
				fil_pts.append(Vector2(bx + wave * chord_amp * env, lerpf(y_top, y_bot, ft)))
			draw_polyline(fil_pts, fil_col, 1.4 if is_open else 1.0, false)
		# Gate crest tuning medallion
		var crest_c := Vector2(frame_rect.get_center().x, frame_rect.position.y + 5.0) + jitter * 0.5
		draw_circle(crest_c, 8.2, ink)
		draw_circle(crest_c, 5.6, gold if is_open else metal)
		draw_circle(crest_c, 2.5, Color(1.0, 0.96, 0.82, 0.85) if is_open else metal_lit)


# ==============================================================================
# 2. SwingingBellPlatform ("swinging_bell_platform")
# ==============================================================================
class SwingingBellPlatform extends Node2D:
	var gimmick_id: String = ""
	var kind: String = "swinging_bell_platform"
	var theme_id: String = "moss_cavern"
	var pal: Dictionary = {}
	var physics_enabled: bool = true

	var pivot: Vector2 = Vector2.ZERO
	var arm_length: float = 142.0
	var platform_size: Vector2 = Vector2(124.0, 20.0)
	var one_way: bool = true
	var idle_angle_rad: float = deg_to_rad(4.2)
	var max_angle_rad: float = deg_to_rad(44.0)
	var idle_clock: float = 0.0

	const STRIKE_SPARK_DURATION := 0.34
	var swing_angle: float = 0.0
	var swing_omega: float = 0.0
	var excited_energy: float = 0.0
	var strike_count: int = 0
	var last_strike_dir: float = 0.0
	var ring_flash_timer: float = 0.0
	var strike_spark_timer: float = 0.0
	var strike_contact_local: Vector2 = Vector2.ZERO
	var decorative_clock: float = 0.0
	var last_draw_culled: bool = false
	var last_art_draws: int = 0
	var platform_velocity: Vector2 = Vector2.ZERO
	var _was_rider_aboard: bool = false

	var platform_body: AnimatableBody2D = null
	var platform_shape: CollisionShape2D = null

	func configure(data: Dictionary, palette_data: Dictionary, theme_key: String) -> void:
		gimmick_id = String(data.get("id", "swinging_bell_platform"))
		name = gimmick_id
		theme_id = theme_key
		pal = palette_data
		pivot = preload("res://scripts/kinetic_gimmicks.gd")._vec2(data.get("pivot", [0.0, 0.0]))
		arm_length = clampf(float(data.get("arm_length", 142.0)), 64.0, 360.0)
		platform_size = preload("res://scripts/kinetic_gimmicks.gd")._vec2(data.get("platform_size", [124.0, 20.0]), Vector2(124.0, 20.0))
		one_way = bool(data.get("one_way", true))
		idle_angle_rad = deg_to_rad(clampf(float(data.get("idle_angle_deg", 4.2)), 0.5, 14.0))
		max_angle_rad = deg_to_rad(clampf(float(data.get("max_angle_deg", 44.0)), 18.0, 62.0))
		idle_clock = float(data.get("phase_offset", 0.0))
		swing_angle = sin(idle_clock) * idle_angle_rad

		platform_body = AnimatableBody2D.new()
		platform_body.name = "SwingingBellDeck"
		platform_body.collision_layer = 1
		platform_body.collision_mask = 0
		platform_body.sync_to_physics = false
		PLATFORM_BODY.apply_footstep_surface(platform_body, "bronze_bridge")
		platform_body.position = _deck_top_center_for_angle(swing_angle)

		platform_shape = CollisionShape2D.new()
		var rect_shape := RectangleShape2D.new()
		rect_shape.size = platform_size
		platform_shape.shape = rect_shape
		platform_shape.position = Vector2(0.0, platform_size.y * 0.5)
		platform_shape.one_way_collision = one_way
		platform_shape.one_way_collision_margin = 3.0
		platform_body.add_child(platform_shape)
		add_child(platform_body)

	func _ready() -> void:
		add_to_group(GIMMICK_GROUP)
		set_process(false)
		set_physics_process(false)
		_sync_collision()

	func set_physics_enabled(active: bool) -> void:
		physics_enabled = active
		_sync_collision()

	func _sync_collision() -> void:
		if not is_instance_valid(platform_body) or not is_instance_valid(platform_shape):
			return
		platform_body.collision_layer = 1 if physics_enabled else 0
		platform_shape.disabled = not physics_enabled

	func _deck_top_center_for_angle(angle_rad: float) -> Vector2:
		return pivot + Vector2(sin(angle_rad), cos(angle_rad)) * arm_length

	func get_visual_bounds() -> Rect2:
		var reach_x := arm_length * sin(max_angle_rad) + platform_size.x * 0.65 + 78.0
		return Rect2(pivot.x - reach_x, pivot.y - 26.0, reach_x * 2.0, arm_length + platform_size.y + 110.0)

	func get_strike_rect() -> Rect2:
		var center := platform_body.position if is_instance_valid(platform_body) else _deck_top_center_for_angle(swing_angle)
		# Covers the suspended bell-clapper housing under the deck and upper bell yoke so
		# slashing from on top of the deck, beside it, or below it cleanly rings & swings it.
		var w := maxf(platform_size.x * 0.85, 92.0)
		return Rect2(center.x - w * 0.5, center.y - 38.0, w, platform_size.y + 82.0)

	func get_excluded_rids() -> Array[RID]:
		if is_instance_valid(platform_body):
			return [platform_body.get_rid()]
		return []

	func is_player_riding(player: CharacterBody2D) -> bool:
		if not is_instance_valid(platform_body) or not is_instance_valid(player):
			return false
		return preload("res://scripts/kinetic_gimmicks.gd")._is_player_standing_on_deck(player, platform_body.position, platform_size.x * 0.5)

	func on_player_slash(player: Node, dir: Vector2, contact: Vector2) -> void:
		strike_count += 1
		var slash_x := dir.x
		if absf(slash_x) <= 0.15 and is_instance_valid(player):
			var facing_val: Variant = player.get("facing")
			if facing_val is int or facing_val is float:
				slash_x = float(facing_val)
		if absf(slash_x) <= 0.05:
			slash_x = 1.0 if (not is_instance_valid(player) or contact.x >= (player as Node2D).global_position.x) else -1.0
		var sign_dir := signf(slash_x)
		last_strike_dir = sign_dir
		excited_energy = 1.0
		ring_flash_timer = 0.36
		strike_spark_timer = STRIKE_SPARK_DURATION
		strike_contact_local = to_local(contact) if is_inside_tree() else contact
		# Positive swing_angle displaces x by +arm_length * sin(swing_angle), matching slash direction!
		var impulse := 3.65 * sign_dir
		if signf(swing_omega) == sign_dir:
			swing_omega = clampf(swing_omega + impulse * 0.78, -5.0, 5.0)
		else:
			swing_omega = clampf(impulse, -5.0, 5.0)
		if is_instance_valid(player) and player.has_method("_spawn_hit_confirm_vfx"):
			player._spawn_hit_confirm_vfx(contact, player.get("current_attack"))
		var deck_pos := platform_body.position if is_instance_valid(platform_body) else pivot
		preload("res://scripts/kinetic_gimmicks.gd")._play_world_sfx(self, deck_pos, "gate_hookring", -7.5)
		queue_redraw()

	func step_gimmick(delta: float, player: CharacterBody2D) -> void:
		if not is_instance_valid(platform_body):
			return
		var prev_pos := platform_body.position
		idle_clock += delta * 1.85
		if MOTION.enabled:
			decorative_clock += minf(delta, 0.1)
		ring_flash_timer = maxf(0.0, ring_flash_timer - delta)
		strike_spark_timer = maxf(0.0, strike_spark_timer - delta)

		if excited_energy > 0.001 or absf(swing_omega) > 0.08 or absf(swing_angle) > idle_angle_rad * 1.35:
			var natural_freq_sq := 14.8
			var damping := 1.05
			var alpha := -natural_freq_sq * sin(swing_angle) - damping * swing_omega
			swing_omega += alpha * delta
			swing_angle += swing_omega * delta
			if absf(swing_angle) > max_angle_rad:
				swing_angle = signf(swing_angle) * max_angle_rad
				swing_omega *= -0.45
			excited_energy = move_toward(excited_energy, 0.0, delta * 0.24)
			if excited_energy <= 0.01 and absf(swing_omega) < 0.12 and absf(swing_angle) <= idle_angle_rad * 1.2:
				excited_energy = 0.0
				idle_clock = asin(clampf(swing_angle / maxf(0.001, idle_angle_rad), -1.0, 1.0))
		else:
			var target_idle := sin(idle_clock) * idle_angle_rad
			swing_angle = lerpf(swing_angle, target_idle, minf(1.0, delta * 6.0))
			swing_omega = cos(idle_clock) * idle_angle_rad * 1.85

		var next_pos := _deck_top_center_for_angle(swing_angle)
		platform_velocity = (next_pos - prev_pos) / maxf(delta, 1.0 / 240.0)

		# Vaulted jump momentum transfer when leaping off an actively swinging bell platform
		if _was_rider_aboard and is_instance_valid(player) and bool(player.get("jumped_this_frame")):
			if absf(platform_velocity.x) > 35.0:
				player.velocity.x += clampf(platform_velocity.x * 0.52, -190.0, 190.0)
			if platform_velocity.y < -20.0:
				player.velocity.y += clampf(platform_velocity.y * 0.42, -110.0, 0.0)

		_was_rider_aboard = preload("res://scripts/kinetic_gimmicks.gd")._carry_rider_with_deck(
			player, platform_body, prev_pos, next_pos, platform_size.x * 0.5
		)
		queue_redraw()

	func _draw() -> void:
		if pal.is_empty() or not is_instance_valid(platform_body):
			return
		var kg := preload("res://scripts/kinetic_gimmicks.gd")
		if not kg._is_bounds_onscreen(self, get_visual_bounds()):
			last_draw_culled = true
			last_art_draws = 0
			return
		last_draw_culled = false
		last_art_draws = 0
		var ink: Color = pal.ink
		var stone_dark: Color = pal.stone_dark
		var stone_mid: Color = pal.stone_mid
		var metal: Color = pal.metal
		var metal_lit: Color = pal.metal_lit
		var wood: Color = pal.wood
		var gold: Color = pal.gold
		var chain_col: Color = pal.chain
		var accent: Color = pal.accent

		var deck_c := platform_body.position
		# Faint arc guide showing pendulum reach & carved end ticks
		draw_arc(pivot, arm_length, PI * 0.5 - max_angle_rad, PI * 0.5 + max_angle_rad, 16, Color(chain_col.r, chain_col.g, chain_col.b, 0.18), 1.4, false)
		for lim_sign: float in [-1.0, 1.0]:
			var lim_dir := Vector2(sin(lim_sign * max_angle_rad), cos(lim_sign * max_angle_rad))
			draw_line(pivot + lim_dir * (arm_length - 5.0), pivot + lim_dir * (arm_length + 5.0), Color(metal_lit.r, metal_lit.g, metal_lit.b, 0.28), 1.4, false)

		# Hand-Drawn Swinging Bell Platform (A-014) with safe procedural fallback
		var bell_top := deck_c + Vector2(0.0, platform_size.y)
		var swing_tint := Color(1.14, 1.07, 0.94, 1.0) if ring_flash_timer > 0.0 else Color.WHITE
		if GIMMICK_ART.texture("swinging_bell_platform") != null:
			var clevis_pt := deck_c + Vector2(0.0, -10.0)
			var tiled := GIMMICK_ART.draw_tiled_segment(
				self, "swinging_bell_platform", "chain_tile",
				pivot + Vector2(0.0, 8.0), clevis_pt, 17.0, "y", swing_tint
			)
			last_art_draws += tiled
			if GIMMICK_ART.draw_slice(
				self, "swinging_bell_platform", "anchor",
				Rect2(pivot.x - 42.0, pivot.y - 16.0, 84.0, 39.0), swing_tint
			):
				last_art_draws += 1
			var deck_w := platform_size.x + 18.0
			var deck_h := clampf(deck_w * (103.0 / 202.0), 58.0, 94.0)
			var deck_art_rect := Rect2(deck_c.x - deck_w * 0.5, deck_c.y - deck_h * (33.0 / 103.0), deck_w, deck_h)
			if GIMMICK_ART.draw_slice(self, "swinging_bell_platform", "deck", deck_art_rect, swing_tint):
				last_art_draws += 1
			# Dynamic pivot jewel and clapper glint overlay
			draw_circle(pivot, 3.0, gold if ring_flash_timer > 0.0 else metal_lit)
		else:
			# Heavy wrought-iron gothic overhead pivot anchor
			var anchor_poly := PackedVector2Array([
				pivot + Vector2(-24.0, -10.0),
				pivot + Vector2(24.0, -10.0),
				pivot + Vector2(18.0, 4.0),
				pivot + Vector2(-18.0, 4.0),
			])
			draw_colored_polygon(anchor_poly, stone_dark)
			draw_polyline(PackedVector2Array([anchor_poly[0], anchor_poly[1], anchor_poly[2], anchor_poly[3], anchor_poly[0]]), ink, 2.4, false)
			draw_rect(Rect2(pivot.x - 19.0, pivot.y - 8.0, 38.0, 9.0), stone_mid)
			draw_rect(Rect2(pivot.x - 19.0, pivot.y - 8.8, 38.0, 1.6), metal_lit)
			for bolt_x: float in [-13.0, 13.0]:
				draw_circle(pivot + Vector2(bolt_x, -3.5), 2.3, ink)
				draw_rect(Rect2(pivot.x + bolt_x - 1.1, pivot.y - 4.6, 2.2, 2.2), metal_lit)
			draw_circle(pivot, 7.5, ink)
			draw_circle(pivot, 5.2, metal)
			draw_circle(pivot, 2.6, gold if ring_flash_timer > 0.0 else metal_lit)

			# Articulated wrought-iron chain links up to the pivot anchor + forged deck clevis yoke
			var clevis_pt := deck_c + Vector2(0.0, -10.0)
			kg._draw_chain_links(self, pivot + Vector2(0.0, 4.0), clevis_pt, ink, chain_col, metal_lit, 16.0)
			# Twin forged iron spreader straps gripping the walkable deck
			for strap_side: float in [-1.0, 1.0]:
				var strap_foot := deck_c + Vector2(strap_side * minf(22.0, platform_size.x * 0.22), 1.0)
				draw_line(clevis_pt, strap_foot, ink, 4.2, false)
				draw_line(clevis_pt, strap_foot, chain_col, 1.8, false)
			draw_circle(clevis_pt, 4.2, ink)
			draw_circle(clevis_pt, 2.3, gold if ring_flash_timer > 0.0 else metal_lit)

			# Horizontal walkable copper-bound deck with engraved bronze edge-caps
			var half_w := platform_size.x * 0.5
			var d_rect := Rect2(deck_c.x - half_w, deck_c.y, platform_size.x, platform_size.y)
			draw_rect(d_rect, ink)
			draw_rect(d_rect.grow(-2.2), wood)
			# Plank seams & top forged bronze tread strip
			draw_rect(Rect2(d_rect.position.x + 2.0, d_rect.position.y + 0.8, d_rect.size.x - 4.0, 2.8), metal_lit)
			draw_rect(Rect2(d_rect.position.x + 12.0, d_rect.end.y - 3.0, d_rect.size.x - 24.0, 1.6), metal)
			var seam_col := Color(ink.r, ink.g, ink.b, 0.62)
			for seam_ratio: float in [-0.24, 0.0, 0.24]:
				var sx := deck_c.x + platform_size.x * seam_ratio
				draw_rect(Rect2(sx - 0.7, d_rect.position.y + 4.0, 1.4, d_rect.size.y - 7.0), seam_col)
			# Engraved bronze deck edge-caps on both ends
			var cap_w := clampf(platform_size.x * 0.14, 13.0, 19.0)
			for cap_side: float in [-1.0, 1.0]:
				var outer_x := deck_c.x + cap_side * (half_w + 2.5)
				var inner_x := deck_c.x + cap_side * (half_w - cap_w)
				var cap_poly := PackedVector2Array([
					Vector2(inner_x, d_rect.position.y - 1.5),
					Vector2(outer_x - cap_side * 3.0, d_rect.position.y - 1.5),
					Vector2(outer_x + cap_side * 2.5, deck_c.y + platform_size.y * 0.5),
					Vector2(outer_x - cap_side * 3.0, d_rect.end.y + 1.5),
					Vector2(inner_x, d_rect.end.y + 1.5),
				])
				draw_colored_polygon(cap_poly, metal_lit if ring_flash_timer > 0.0 else metal)
				draw_polyline(PackedVector2Array([cap_poly[0], cap_poly[1], cap_poly[2], cap_poly[3], cap_poly[4], cap_poly[0]]), ink, 2.0, false)
				# Engraved scrollwork filigree line & twin rivets on each bronze cap
				var mid_cap_x := lerpf(inner_x, outer_x, 0.52)
				var x_lo := minf(inner_x + cap_side * 3.0, outer_x - cap_side * 2.0)
				var x_hi := maxf(inner_x + cap_side * 3.0, outer_x - cap_side * 2.0)
				draw_rect(Rect2(x_lo, deck_c.y + platform_size.y * 0.5 - 0.8, maxf(1.0, x_hi - x_lo), 1.6), gold if ring_flash_timer > 0.0 else metal_lit)
				draw_rect(Rect2(mid_cap_x - 1.4, d_rect.position.y + 2.8, 2.8, 2.8), ink)
				draw_rect(Rect2(mid_cap_x - 1.4, d_rect.end.y - 5.6, 2.8, 2.8), ink)
				draw_circle(Vector2(mid_cap_x, deck_c.y + platform_size.y * 0.5), 1.8, gold if ring_flash_timer > 0.0 else metal_lit)
			# Center bronze medallion stud on deck face
			var med_c := Vector2(deck_c.x, deck_c.y + platform_size.y * 0.5)
			draw_circle(med_c, 4.4, ink)
			draw_circle(med_c, 2.7, gold if ring_flash_timer > 0.0 else metal_lit)

			# Underslung sculpted bronze bell clapper weight (strike target!) + iron truss struts
			for strut_side: float in [-1.0, 1.0]:
				draw_line(deck_c + Vector2(strut_side * 26.0, platform_size.y), bell_top + Vector2(strut_side * 12.0, 9.0), ink, 3.2, false)
				draw_line(deck_c + Vector2(strut_side * 26.0, platform_size.y), bell_top + Vector2(strut_side * 12.0, 9.0), chain_col, 1.4, false)
			var bell_flare := 25.0
			var bell_h := 35.0
			var bell_poly := PackedVector2Array([
				bell_top + Vector2(-12.5, 0.0),
				bell_top + Vector2(12.5, 0.0),
				bell_top + Vector2(16.5, 11.0),
				bell_top + Vector2(19.5, 22.0),
				bell_top + Vector2(bell_flare, bell_h),
				bell_top + Vector2(-bell_flare, bell_h),
				bell_top + Vector2(-19.5, 22.0),
				bell_top + Vector2(-16.5, 11.0),
			])
			draw_colored_polygon(bell_poly, gold.lerp(metal, 0.35) if ring_flash_timer > 0.0 else metal)
			var bell_outline := PackedVector2Array()
			for bp in bell_poly:
				bell_outline.append(bp)
			bell_outline.append(bell_poly[0])
			draw_polyline(bell_outline, ink, 2.5, false)
			draw_rect(Rect2(bell_top.x - 15.0, bell_top.y + 10.2, 30.0, 1.6), metal_lit)
			draw_rect(Rect2(bell_top.x - bell_flare + 3.0, bell_top.y + bell_h - 4.2, (bell_flare - 3.0) * 2.0, 2.5), gold if ring_flash_timer > 0.0 else metal_lit)
			var tongue := bell_top + Vector2(-sin(swing_angle) * 7.5, bell_h + 7.5)
			draw_line(bell_top + Vector2(0.0, bell_h - 4.0), tongue, ink, 3.0, false)
			draw_circle(tongue, 5.4, ink)
			draw_circle(tongue, 3.6, gold)

		# Brief zero-GC metallic strike-spark & golden sound-arc burst on blade strike
		if ring_flash_timer > 0.0:
			var r_prog := 1.0 - ring_flash_timer / 0.36
			var bell_center := bell_top + Vector2(0.0, 18.0)
			var arc_alpha := (1.0 - r_prog) * 0.80
			var burst_col := Color(gold.r, gold.g, gold.b, arc_alpha)
			draw_arc(bell_center, 18.0 + r_prog * 44.0, 0.0, TAU, 20, Color(gold.r, gold.g, gold.b, arc_alpha * 0.55), 1.8, false)
			# Bilateral directional golden sound-arcs radiating along strike impulse
			var base_ang := 0.0 if last_strike_dir >= 0.0 else PI
			draw_arc(bell_center, 20.0 + r_prog * 54.0, base_ang - 0.78, base_ang + 0.78, 12, burst_col, 2.8 * (1.0 - r_prog * 0.45), false)
			draw_arc(bell_center, 15.0 + r_prog * 36.0, base_ang + PI - 0.58, base_ang + PI + 0.58, 10, Color(accent.r, accent.g, accent.b, arc_alpha * 0.68), 1.8, false)
		if strike_spark_timer > 0.0:
			var sp := 1.0 - strike_spark_timer / STRIKE_SPARK_DURATION
			var fade := (1.0 - sp) * (1.0 - sp * 0.30)
			var bell_center := bell_top + Vector2(0.0, 17.0)
			var origin := bell_center
			if strike_contact_local.is_finite() and strike_contact_local.distance_squared_to(bell_center) <= 90.0 * 90.0:
				origin = bell_center.lerp(strike_contact_local, 0.45)
			var dir_x := 1.0 if last_strike_dir >= 0.0 else -1.0
			var hot_col := Color(1.0, 0.96, 0.80, fade * 0.95)
			var spark_gold := Color(gold.r, gold.g, gold.b, fade * 0.90)
			if sp < 0.45:
				var star_r := (1.0 - sp / 0.45) * 14.0
				draw_line(origin + Vector2(-star_r, 0.0), origin + Vector2(star_r, 0.0), hot_col, 2.2, false)
				draw_line(origin + Vector2(0.0, -star_r * 0.78), origin + Vector2(0.0, star_r * 0.78), hot_col, 2.0, false)
			for s_i in 8:
				var spread := -1.15 + float(s_i) * (2.30 / 7.0)
				var ang := (0.0 if dir_x > 0.0 else PI) + spread * 0.65
				var speed := 34.0 + float((s_i * 19) % 29)
				var vel := Vector2.from_angle(ang) * speed
				var head := origin + vel * sp + Vector2(0.0, 26.0 * sp * sp)
				var tail_t := maxf(0.0, sp - 0.16)
				var tail := origin + vel * tail_t + Vector2(0.0, 26.0 * tail_t * tail_t)
				draw_line(tail, head, spark_gold, 2.2 if s_i % 2 == 0 else 1.5, false)
			for s_i in 8:
				var spread := -1.15 + float(s_i) * (2.30 / 7.0)
				var ang := (0.0 if dir_x > 0.0 else PI) + spread * 0.65
				var speed := 34.0 + float((s_i * 19) % 29)
				var head := origin + Vector2.from_angle(ang) * (speed * sp) + Vector2(0.0, 26.0 * sp * sp)
				draw_rect(Rect2(head - Vector2(1.4, 1.4), Vector2(2.8, 2.8)), hot_col)


# ==============================================================================
# 3. SteamUpdraft ("steam_updraft")
# ==============================================================================
class SteamUpdraft extends Node2D:
	var gimmick_id: String = ""
	var kind: String = "steam_updraft"
	var theme_id: String = "rain_foundry"
	var pal: Dictionary = {}
	var physics_enabled: bool = true

	var updraft_rect: Rect2 = Rect2(0.0, 0.0, 88.0, 280.0)
	var open_seconds: float = 2.6
	var charge_seconds: float = 1.4
	var phase_offset: float = 0.0
	var elapsed: float = 0.0
	var is_venting: bool = true
	var charge_ratio: float = 0.0
	var lift_velocity: float = -435.0
	var glide_lift_velocity: float = -545.0
	var lift_accel: float = 3100.0
	var active_riders: int = 0
	var decorative_clock: float = 0.0
	var last_draw_culled: bool = false
	var last_art_draws: int = 0
	var _was_venting: bool = false

	func configure(data: Dictionary, palette_data: Dictionary, theme_key: String) -> void:
		gimmick_id = String(data.get("id", "steam_updraft"))
		name = gimmick_id
		theme_id = theme_key
		pal = palette_data
		updraft_rect = preload("res://scripts/kinetic_gimmicks.gd")._rect2(data.get("rect", [0.0, 0.0, 88.0, 280.0]))
		open_seconds = maxf(0.4, float(data.get("open_seconds", 2.6)))
		charge_seconds = maxf(0.3, float(data.get("charge_seconds", 1.4)))
		phase_offset = float(data.get("phase_offset", 0.0))
		lift_velocity = -absf(float(data.get("lift_velocity", 435.0)))
		glide_lift_velocity = -absf(float(data.get("glide_lift_velocity", 545.0)))
		lift_accel = maxf(1800.0, float(data.get("lift_accel", 3100.0)))
		_update_cycle_flags()
		_was_venting = is_venting

	func _ready() -> void:
		add_to_group(GIMMICK_GROUP)
		set_process(false)
		set_physics_process(false)

	func set_physics_enabled(active: bool) -> void:
		physics_enabled = active

	func cycle_duration() -> float:
		return open_seconds + charge_seconds

	func pressure_gauge_fill() -> float:
		if not is_venting:
			return clampf(charge_ratio, 0.0, 1.0)
		var pos := fposmod(elapsed + phase_offset, cycle_duration())
		return clampf(1.0 - pos / maxf(0.01, open_seconds), 0.0, 1.0)

	func get_visual_bounds() -> Rect2:
		return updraft_rect.grow_individual(36.0, 28.0, 36.0, 30.0)

	func set_cycle_time(t: float) -> void:
		elapsed = t - phase_offset
		_update_cycle_flags()
		_was_venting = is_venting
		queue_redraw()

	func _update_cycle_flags() -> void:
		var cycle := cycle_duration()
		var pos := fposmod(elapsed + phase_offset, cycle)
		is_venting = pos < open_seconds
		charge_ratio = 0.0 if is_venting else clampf((pos - open_seconds) / maxf(0.01, charge_seconds), 0.0, 1.0)

	func contains_player(player: CharacterBody2D) -> bool:
		if not is_instance_valid(player):
			return false
		return updraft_rect.intersects(preload("res://scripts/kinetic_gimmicks.gd")._player_body_rect(player))

	func step_gimmick(delta: float, player: CharacterBody2D) -> void:
		elapsed += delta
		if MOTION.enabled:
			decorative_clock += minf(delta, 0.1)
		_update_cycle_flags()
		if is_venting and not _was_venting and physics_enabled:
			var nozzle := Vector2(updraft_rect.get_center().x, updraft_rect.end.y)
			preload("res://scripts/kinetic_gimmicks.gd")._play_world_sfx(self, nozzle, "gate_wallshaft", -13.5, AMBIENT_SFX_DISTANCE)
		_was_venting = is_venting

		active_riders = 0
		if physics_enabled and is_venting and is_instance_valid(player):
			var busy := float(player.get("dash_timer")) > 0.0 \
				or float(player.get("grapple_timer")) > 0.0 \
				or bool(player.get("traversal_downstrike_active")) \
				or float(player.get("death_timer")) > 0.0
			if not busy and contains_player(player):
				active_riders = 1
				var cloak_open := Input.is_action_pressed("jump") or bool(player.get_meta("cloak_glide_override", false))
				var target_vy := glide_lift_velocity if cloak_open else lift_velocity
				# Taper slightly in the top 36px of the plume so cresting feels buoyant and controllable.
				var head_depth := clampf((player.global_position.y - updraft_rect.position.y) / 48.0, 0.38, 1.0)
				target_vy *= head_depth
				# Pre-compensate for Player._physics_process gravity step so net post-gravity velocity matches target_vy.
				var grav := float(player.get("gravity")) if player.get("gravity") != null else 1850.0
				var compensated_target := target_vy - grav * delta
				player.velocity.y = move_toward(player.velocity.y, compensated_target, (lift_accel + grav) * delta)
				player.set("air_jump_available", true)
		queue_redraw()

	func _draw() -> void:
		if pal.is_empty():
			return
		var kg := preload("res://scripts/kinetic_gimmicks.gd")
		if not kg._is_bounds_onscreen(self, get_visual_bounds()):
			last_draw_culled = true
			last_art_draws = 0
			return
		last_draw_culled = false
		last_art_draws = 0
		var ink: Color = pal.ink
		var stone_dark: Color = pal.stone_dark
		var stone_mid: Color = pal.stone_mid
		var metal: Color = pal.metal
		var metal_lit: Color = pal.metal_lit
		var steam_col: Color = pal.steam
		var gold: Color = pal.gold
		var accent: Color = pal.accent
		var dec_t := decorative_clock

		var base_y := updraft_rect.end.y
		var cx := updraft_rect.get_center().x
		var half_w := updraft_rect.size.x * 0.5
		var jitter_x := (sin(dec_t * 46.0) * 1.8 * charge_ratio) if (not is_venting and charge_ratio > 0.55 and MOTION.enabled) else 0.0
		var gauge_fill := pressure_gauge_fill()
		var amber_hot := Color(0.98, 0.56, 0.18, 0.94)
		var amber_col := amber_hot.lerp(gold, gauge_fill)

		# 1. Hand-Drawn Cast-Iron Boiler Steam Vent (A-015) with safe procedural fallback
		var nozzle_w := minf(updraft_rect.size.x + 18.0, 116.0)
		var vent_w := clampf(updraft_rect.size.x + 26.0, 96.0, 138.0)
		var vent_h := clampf(vent_w * (205.0 / 214.0) * 0.72, 66.0, 98.0)
		var vent_rect := Rect2(cx + jitter_x - vent_w * 0.5, base_y - vent_h + 4.0, vent_w, vent_h)
		var vent_tint := Color(1.08, 1.03, 0.96, 1.0) if (is_venting or charge_ratio > 0.65) else Color.WHITE
		var vent_art_drawn := GIMMICK_ART.draw_slice(self, "foundry_steam_vent", "vent", vent_rect, vent_tint)
		if vent_art_drawn:
			last_art_draws += 1
		else:
			var n_rect := Rect2(cx - nozzle_w * 0.5 + jitter_x, base_y - 22.0, nozzle_w, 24.0)
			# Angled cast-iron side gussets & exhaust flanges
			for side: float in [-1.0, 1.0]:
				var fx := cx + jitter_x + side * (nozzle_w * 0.5)
				var gusset := PackedVector2Array([
					Vector2(fx, base_y - 18.0),
					Vector2(fx + side * 8.0, base_y - 12.0),
					Vector2(fx + side * 10.0, base_y + 2.0),
					Vector2(fx, base_y + 2.0),
				])
				draw_colored_polygon(gusset, stone_dark)
				draw_polyline(PackedVector2Array([gusset[0], gusset[1], gusset[2], gusset[3], gusset[0]]), ink, 2.0, false)
				draw_rect(Rect2(fx + side * 4.5 - 1.5, base_y - 7.0, 3.0, 3.0), metal_lit)
			draw_rect(n_rect, ink)
			draw_rect(n_rect.grow(-2.2), stone_dark)
			# Upper cast-iron grate hood with warm boiler backlight
			var grate_rect := Rect2(n_rect.position.x + 5.0, n_rect.position.y + 2.5, n_rect.size.x - 10.0, 8.0)
			var furnace_glow := 0.82 if is_venting else (0.14 + charge_ratio * 0.62)
			draw_rect(grate_rect, Color(amber_col.r, amber_col.g, amber_col.b, furnace_glow * 0.55))
			draw_rect(Rect2(n_rect.position.x + 2.0, n_rect.position.y + 0.8, n_rect.size.x - 4.0, 2.4), metal_lit)
			var slot_col := gold if is_venting else metal
			for slot_i in 7:
				var sx := lerpf(grate_rect.position.x + 3.0, grate_rect.end.x - 3.0, float(slot_i) / 6.0)
				draw_rect(Rect2(sx - 1.5, grate_rect.position.y, 3.0, grate_rect.size.y), ink)
				draw_rect(Rect2(sx - 0.7, grate_rect.position.y + 0.5, 1.4, grate_rect.size.y - 1.0), slot_col)
			# Rivet studs along the cast-iron collar band
			for r_i in 6:
				var rx := lerpf(n_rect.position.x + 7.0, n_rect.end.x - 7.0, float(r_i) / 5.0)
				draw_rect(Rect2(rx - 1.6, n_rect.end.y - 4.6, 3.2, 3.2), ink)
				draw_rect(Rect2(rx - 0.9, n_rect.end.y - 3.9, 1.8, 1.8), metal_lit)
		# Dynamic Glowing Amber Pressure-Charge Gauge Slit (smoothly fills during 1.4s charge, drains across 2.6s vent)
		var slit_w := nozzle_w * 0.54
		var slit_rect := Rect2(cx + jitter_x - slit_w * 0.5, base_y - 10.5, slit_w, 6.2)
		if gauge_fill > 0.04:
			var halo_a := (0.28 if is_venting else (0.10 + charge_ratio * 0.32)) * gauge_fill
			draw_rect(slit_rect.grow(3.2), Color(amber_col.r, amber_col.g, amber_col.b, halo_a))
		draw_rect(slit_rect.grow(1.6), ink)
		draw_rect(slit_rect, Color(stone_mid.r * 0.45, stone_mid.g * 0.45, stone_mid.b * 0.45, 0.96))
		var fill_w := (slit_rect.size.x - 2.0) * gauge_fill
		if fill_w > 0.5:
			var fill_rect := Rect2(slit_rect.position.x + 1.0, slit_rect.position.y + 1.0, fill_w, slit_rect.size.y - 2.0)
			draw_rect(fill_rect, amber_col)
			draw_rect(Rect2(fill_rect.position.x, fill_rect.position.y + 0.5, fill_rect.size.x, 1.2), Color(1.0, 0.94, 0.72, 0.85))
		for tick_i in range(1, 4):
			var tx := slit_rect.position.x + slit_rect.size.x * (float(tick_i) / 4.0)
			draw_rect(Rect2(tx - 0.6, slit_rect.position.y, 1.2, slit_rect.size.y), ink)
		# Brass pressure manometer dial on left collar with rotating needle
		var dial_c := Vector2(slit_rect.position.x - 9.0, base_y - 7.5)
		draw_circle(dial_c, 6.4, ink)
		draw_circle(dial_c, 4.6, stone_mid)
		var needle_ang := lerpf(-PI * 0.85, -PI * 0.15, gauge_fill)
		draw_line(dial_c, dial_c + Vector2.from_angle(needle_ang) * 3.8, gold if (is_venting or charge_ratio > 0.68) else metal_lit, 1.4, false)
		draw_circle(dial_c, 1.3, gold)

		# 2. Hand-Drawn Curling Steam Plume (A-015) + Dynamic Upward Thermal Streamlines
		var has_steam_art := GIMMICK_ART.texture("foundry_steam_vent") != null
		if is_venting:
			var cycle_pos := fposmod(elapsed + phase_offset, cycle_duration())
			var fade_tail := clampf((open_seconds - cycle_pos) / 0.28, 0.25, 1.0)
			# Nozzle amber-warm thermal flare at mouth
			draw_circle(Vector2(cx, base_y - 24.0), half_w * 0.58, Color(amber_col.r, amber_col.g, amber_col.b, 0.18 * fade_tail))
			if has_steam_art:
				for plume_i in 4:
					var sp := fposmod(dec_t * 1.15 + float(plume_i) * 0.25, 1.0)
					var py := lerpf(base_y - 22.0, updraft_rect.position.y + 18.0, sp)
					var sway := sin(sp * TAU * 1.25 + float(plume_i) * 1.9) * (half_w * 0.28)
					var pw := lerpf(half_w * 1.15, half_w * 1.75, sin(sp * PI))
					var ph := clampf(pw * (214.0 / 112.0) * 0.68, 72.0, 144.0)
					var pa := clampf(sin(sp * PI) * 0.86 * fade_tail, 0.08, 0.86)
					var p_rect := Rect2(cx + sway - pw * 0.5, py - ph * 0.65, pw, ph)
					if GIMMICK_ART.draw_slice(
						self, "foundry_steam_vent", "steam", p_rect,
						Color(steam_col.r, steam_col.g, steam_col.b, pa),
						plume_i % 2 == 1
					):
						last_art_draws += 1
			else:
				# Soft aerodynamic vertical flow ribbons
				for lane_i in 5:
					var lane_norm := (float(lane_i) - 2.0) / 2.0
					var lane_off := lane_norm * (half_w * 0.72)
					var pts := PackedVector2Array()
					for step_i in 6:
						var t := float(step_i) / 5.0
						var py := lerpf(base_y - 22.0, updraft_rect.position.y + 8.0, t)
						var wave := sin(dec_t * 9.2 + t * 5.4 + float(lane_i) * 1.45) * (4.5 + t * 7.0)
						pts.append(Vector2(cx + lane_off + wave, py))
					var is_core := lane_i == 2
					var ribbon_a := steam_col.a * (0.44 if is_core else (0.28 if absf(lane_norm) <= 0.6 else 0.18)) * fade_tail
					draw_polyline(pts, Color(steam_col.r, steam_col.g, steam_col.b, ribbon_a), 8.0 if is_core else 3.8, false)
				# Layered curling ink-shaded steam clouds (zero GPUParticles2D budget!)
				for puff_i in 8:
					var seed_phase := fposmod(dec_t * 1.38 + float(puff_i) * 0.125, 1.0)
					var py := lerpf(base_y - 24.0, updraft_rect.position.y + 12.0, seed_phase)
					var curl_dir := -1.0 if puff_i % 2 == 0 else 1.0
					var sway := sin(seed_phase * TAU * 1.45 + float(puff_i) * 2.05) * (half_w * 0.56)
					var p_center := Vector2(cx + sway, py)
					var rad := lerpf(9.5, 22.0, sin(seed_phase * PI))
					var pa := steam_col.a * (1.0 - seed_phase * 0.76) * 0.58 * fade_tail
					draw_circle(p_center + Vector2(curl_dir * 1.8, 3.0), rad * 0.92, Color(ink.r, ink.g, ink.b, pa * 0.36))
					draw_circle(p_center, rad, Color(steam_col.r, steam_col.g, steam_col.b, pa))
					draw_circle(p_center + Vector2(curl_dir * rad * 0.48, -rad * 0.22), rad * 0.68, Color(steam_col.r, steam_col.g, steam_col.b, pa * 0.82))
					var curl_ang := (-PI * 0.15 if curl_dir > 0.0 else PI * 0.45) + seed_phase * 0.6 * curl_dir
					draw_arc(p_center, rad * 0.96, curl_ang, curl_ang + PI * 0.82, 8, Color(ink.r, ink.g, ink.b, pa * 0.55), 1.35, false)
					draw_arc(p_center, rad * 0.74, -PI * 0.85, -PI * 0.25, 6, Color(1.0, 0.99, 0.95, pa * 0.72), 1.3, false)
			# Crisp rising thermal wind streamline streaks & upward chevrons overlaid
			for streak_i in 6:
				var sp := fposmod(dec_t * 2.1 + float(streak_i) * 0.167, 1.0)
				var sy := lerpf(base_y - 24.0, updraft_rect.position.y + 18.0, sp)
				var sx := cx + sin(float(streak_i) * 2.4 + dec_t * 1.4) * (half_w * 0.64)
				var slen := lerpf(24.0, 44.0, sin(sp * PI))
				var sa := (1.0 - sp * 0.65) * 0.62 * fade_tail
				var line_col := Color(accent.r, accent.g, accent.b, sa * 0.75).lerp(Color(steam_col.r, steam_col.g, steam_col.b, sa), 0.65)
				draw_rect(Rect2(sx - 0.9, sy, 1.8, slen), line_col)
			for streak_i in 6:
				var sp := fposmod(dec_t * 2.1 + float(streak_i) * 0.167, 1.0)
				var sy := lerpf(base_y - 24.0, updraft_rect.position.y + 18.0, sp)
				var sx := cx + sin(float(streak_i) * 2.4 + dec_t * 1.4) * (half_w * 0.64)
				var sa := (1.0 - sp * 0.65) * 0.62 * fade_tail
				draw_polyline(PackedVector2Array([
					Vector2(sx - 4.0, sy + 5.0),
					Vector2(sx, sy),
					Vector2(sx + 4.0, sy + 5.0),
				]), Color(steam_col.r, steam_col.g, steam_col.b, sa * 0.85), 1.3, false)
		else:
			if has_steam_art:
				for w_i in 2:
					var sp := fposmod(dec_t * (1.1 + charge_ratio * 1.8) + float(w_i) * 0.5, 1.0)
					var wy := base_y - 34.0 - sp * (18.0 + charge_ratio * 38.0)
					var wx := cx + sin(dec_t * 7.5 + float(w_i) * 2.4) * (half_w * 0.25)
					var ww := lerpf(22.0, 40.0, charge_ratio)
					var wh := ww * (214.0 / 112.0) * 0.62
					var wa := (0.16 + 0.42 * charge_ratio) * (1.0 - sp)
					if GIMMICK_ART.draw_slice(
						self, "foundry_steam_vent", "steam",
						Rect2(wx - ww * 0.5, wy - wh * 0.75, ww, wh),
						Color(steam_col.r, steam_col.g, steam_col.b, wa),
						w_i == 1
					):
						last_art_draws += 1
			else:
				# Charging accumulator hiss wisps curling from boiler nozzle slots
				for p_i in 5:
					var sp := fposmod(dec_t * (1.4 + charge_ratio * 2.2) + float(p_i) * 0.20, 1.0)
					var py := base_y - 22.0 - sp * (20.0 + charge_ratio * 44.0)
					var px := cx + sin(dec_t * 10.5 + float(p_i) * 1.85) * (half_w * 0.42)
					var rad := lerpf(4.5, 11.0, charge_ratio) * (1.0 - sp * 0.48)
					var wa := (0.20 + 0.46 * charge_ratio) * (1.0 - sp)
					draw_circle(Vector2(px, py + 1.5), rad * 0.9, Color(ink.r, ink.g, ink.b, wa * 0.30))
					draw_circle(Vector2(px, py), rad, Color(steam_col.r, steam_col.g, steam_col.b, wa))
					draw_arc(Vector2(px, py), rad * 0.92, 0.2, PI * 0.95, 6, Color(ink.r, ink.g, ink.b, wa * 0.42), 1.0, false)


# ==============================================================================
# 4. WaterwheelFloatBridge ("waterwheel_float_bridge")
# ==============================================================================
class WaterwheelFloatBridge extends Node2D:
	var gimmick_id: String = ""
	var kind: String = "waterwheel_float_bridge"
	var theme_id: String = "rain_foundry"
	var pal: Dictionary = {}
	var physics_enabled: bool = true

	var center: Vector2 = Vector2.ZERO
	var bridge_size: Vector2 = Vector2(144.0, 22.0)
	var amplitude: float = 84.0
	var period: float = 5.0
	var phase: float = 0.0
	var one_way: bool = true
	var elapsed: float = 0.0
	var wheel_angle: float = 0.0
	var decorative_clock: float = 0.0
	var last_draw_culled: bool = false
	var last_art_draws: int = 0
	var platform_velocity: Vector2 = Vector2.ZERO

	var bridge_body: AnimatableBody2D = null
	var bridge_shape: CollisionShape2D = null

	func configure(data: Dictionary, palette_data: Dictionary, theme_key: String) -> void:
		gimmick_id = String(data.get("id", "waterwheel_float_bridge"))
		name = gimmick_id
		theme_id = theme_key
		pal = palette_data
		center = preload("res://scripts/kinetic_gimmicks.gd")._vec2(data.get("center", [0.0, 0.0]))
		bridge_size = preload("res://scripts/kinetic_gimmicks.gd")._vec2(data.get("size", [144.0, 22.0]), Vector2(144.0, 22.0))
		amplitude = clampf(float(data.get("amplitude", 84.0)), 12.0, 420.0)
		period = maxf(1.2, float(data.get("period", 5.0)))
		phase = float(data.get("phase", 0.0))
		one_way = bool(data.get("one_way", true))
		wheel_angle = phase

		bridge_body = AnimatableBody2D.new()
		bridge_body.name = "FloatBridgeDeck"
		bridge_body.collision_layer = 1
		bridge_body.collision_mask = 0
		bridge_body.sync_to_physics = false
		PLATFORM_BODY.apply_footstep_surface(bridge_body, "sluice_bridge")
		bridge_body.position = _deck_top_center()

		bridge_shape = CollisionShape2D.new()
		var rect_shape := RectangleShape2D.new()
		rect_shape.size = bridge_size
		bridge_shape.shape = rect_shape
		bridge_shape.position = Vector2(0.0, bridge_size.y * 0.5)
		bridge_shape.one_way_collision = one_way
		bridge_shape.one_way_collision_margin = 3.0
		bridge_body.add_child(bridge_shape)
		add_child(bridge_body)

	func _ready() -> void:
		add_to_group(GIMMICK_GROUP)
		set_process(false)
		set_physics_process(false)
		_sync_collision()

	func set_physics_enabled(active: bool) -> void:
		physics_enabled = active
		_sync_collision()

	func _sync_collision() -> void:
		if not is_instance_valid(bridge_body) or not is_instance_valid(bridge_shape):
			return
		bridge_body.collision_layer = 1 if physics_enabled else 0
		bridge_shape.disabled = not physics_enabled

	func _deck_top_center() -> Vector2:
		return Vector2(center.x, center.y + sin(wheel_angle) * amplitude)

	func get_visual_bounds() -> Rect2:
		var half_x := maxf(bridge_size.x * 0.5, 56.0) + 38.0
		return Rect2(center.x - half_x, center.y - amplitude - 42.0, half_x * 2.0, amplitude * 2.0 + bridge_size.y + 92.0)

	func set_cycle_time(t: float) -> void:
		elapsed = t
		wheel_angle = TAU * (elapsed / period) + phase
		if is_instance_valid(bridge_body):
			bridge_body.position = _deck_top_center()
		queue_redraw()

	func is_player_riding(player: CharacterBody2D) -> bool:
		if not is_instance_valid(bridge_body) or not is_instance_valid(player):
			return false
		return preload("res://scripts/kinetic_gimmicks.gd")._is_player_standing_on_deck(player, bridge_body.position, bridge_size.x * 0.5)

	func step_gimmick(delta: float, player: CharacterBody2D) -> void:
		if not is_instance_valid(bridge_body):
			return
		var prev_pos := bridge_body.position
		elapsed += delta
		if MOTION.enabled:
			decorative_clock += minf(delta, 0.1)
		wheel_angle = TAU * (elapsed / period) + phase
		var next_pos := _deck_top_center()
		platform_velocity = (next_pos - prev_pos) / maxf(delta, 1.0 / 240.0)
		preload("res://scripts/kinetic_gimmicks.gd")._carry_rider_with_deck(
			player, bridge_body, prev_pos, next_pos, bridge_size.x * 0.5
		)
		queue_redraw()

	func _draw() -> void:
		if pal.is_empty() or not is_instance_valid(bridge_body):
			return
		var kg := preload("res://scripts/kinetic_gimmicks.gd")
		if not kg._is_bounds_onscreen(self, get_visual_bounds()):
			last_draw_culled = true
			last_art_draws = 0
			return
		last_draw_culled = false
		last_art_draws = 0
		var ink: Color = pal.ink
		var stone_dark: Color = pal.stone_dark
		var stone_mid: Color = pal.stone_mid
		var metal: Color = pal.metal
		var metal_lit: Color = pal.metal_lit
		var wood: Color = pal.wood
		var chain_col: Color = pal.chain
		var accent: Color = pal.accent
		var steam_col: Color = pal.steam
		var dec_t := decorative_clock

		var deck_c := bridge_body.position
		var half_w := bridge_size.x * 0.5
		var top_y := center.y - amplitude - 18.0
		var bot_y := center.y + amplitude + bridge_size.y + 22.0

		# 1. Twin Brass Guide-Rod Pistons with top/bottom cast-iron cylinder caps & sliding stuffing-box collars
		var shaft_h := maxf(2.0, (bot_y - 9.0) - (top_y + 9.0))
		var sheath_y := deck_c.y + bridge_size.y
		var sheath_h := maxf(1.0, (bot_y - 9.0) - sheath_y)
		var lit_shaft := Color(metal_lit.r, metal_lit.g, metal_lit.b, 0.82)
		var sheath_ink := Color(stone_dark.r, stone_dark.g, stone_dark.b, 0.62)
		var sheath_mid := Color(chain_col.r, chain_col.g, chain_col.b, 0.50)
		for side: float in [-1.0, 1.0]:
			var rx := center.x + side * (half_w - 14.0)
			# Cast-iron hydraulic cylinder anchor caps at top and bottom of stroke
			for cap_y: float in [top_y, bot_y - 10.0]:
				var c_rect := Rect2(rx - 8.5, cap_y, 17.0, 10.0)
				draw_rect(c_rect, ink)
				draw_rect(c_rect.grow(-1.8), stone_mid)
				draw_rect(Rect2(c_rect.position.x + 2.0, c_rect.position.y + 1.3, c_rect.size.x - 4.0, 1.4), metal_lit)
			# Machined brass guide-rod piston shaft
			draw_rect(Rect2(rx - 3.2, top_y + 9.0, 6.4, shaft_h), ink)
			draw_rect(Rect2(rx - 1.8, top_y + 9.0, 3.6, shaft_h), metal)
			draw_rect(Rect2(rx - 1.6, top_y + 10.0, 1.3, maxf(1.0, shaft_h - 2.0)), lit_shaft)
			# Hydraulic cylinder sleeve below deck (compression shaft sheath)
			draw_rect(Rect2(rx - 3.1, sheath_y, 6.2, sheath_h), sheath_ink)
			draw_rect(Rect2(rx - 1.2, sheath_y, 2.4, sheath_h), sheath_mid)

		# 2. Coupled background double-rimmed brass waterwheel & eccentric crank rod
		var wheel_r := clampf(amplitude * 0.52, 26.0, 48.0)
		var wheel_c := center
		var wheel_dim := Color(metal.r, metal.g, metal.b, 0.62)
		var wheel_hi := Color(metal_lit.r, metal_lit.g, metal_lit.b, 0.58)
		var ink_dim := Color(ink.r, ink.g, ink.b, 0.66)
		draw_circle(wheel_c, wheel_r + 3.5, ink_dim)
		draw_arc(wheel_c, wheel_r, 0.0, TAU, 20, wheel_dim, 5.0, false)
		draw_arc(wheel_c, wheel_r * 0.66, 0.0, TAU, 16, Color(wood.r, wood.g, wood.b, 0.60), 3.0, false)
		# 4 diameter spokes = 8 paddles + 8 paddle blades (all batched draw_lines)
		for spoke_i in 4:
			var ang := wheel_angle + float(spoke_i) * (TAU / 8.0)
			var dir := Vector2.from_angle(ang)
			var perp := Vector2(-dir.y, dir.x)
			draw_line(wheel_c - dir * (wheel_r + 6.5), wheel_c + dir * (wheel_r + 6.5), ink_dim, 3.6, false)
			draw_line(wheel_c - dir * (wheel_r + 5.5), wheel_c + dir * (wheel_r + 5.5), wheel_dim, 2.0, false)
			var tip_a := wheel_c + dir * (wheel_r + 4.5)
			var tip_b := wheel_c - dir * (wheel_r + 4.5)
			draw_line(tip_a - perp * 4.5, tip_a + perp * 4.5, wheel_hi, 2.4, false)
			draw_line(tip_b - perp * 4.5, tip_b + perp * 4.5, wheel_hi, 2.4, false)
		draw_circle(wheel_c, 8.0, ink_dim)
		draw_circle(wheel_c, 5.2, wheel_dim)
		draw_circle(wheel_c, 2.4, metal_lit)
		# Articulated eccentric crank pin & brass connecting rod to bridge deck
		var crank_pin := wheel_c + Vector2.from_angle(wheel_angle) * (wheel_r * 0.72)
		var deck_pin := deck_c + Vector2(0.0, bridge_size.y * 0.55)
		draw_line(crank_pin, deck_pin, ink, 5.0, false)
		draw_line(crank_pin, deck_pin, chain_col, 2.6, false)
		draw_circle(crank_pin, 4.2, ink)
		draw_circle(crank_pin, 2.3, metal_lit)

		# 3. Hand-Drawn Riveted Copper-Wood Float Pontoon Bridge (A-016) with safe procedural fallback
		var d_rect := Rect2(deck_c.x - half_w, deck_c.y, bridge_size.x, bridge_size.y)
		var hull_bot := deck_c.y + bridge_size.y + 13.5
		var pontoon_w := bridge_size.x + 18.0
		var pontoon_h := clampf(pontoon_w * (102.0 / 322.0), 46.0, 74.0)
		var pontoon_rect := Rect2(deck_c.x - pontoon_w * 0.5, deck_c.y - pontoon_h * (44.0 / 102.0), pontoon_w, pontoon_h)
		if GIMMICK_ART.draw_slice(self, "foundry_float_pontoon", "main", pontoon_rect, Color.WHITE):
			last_art_draws += 1
		else:
			var hull_poly := PackedVector2Array([
				Vector2(d_rect.position.x + 4.0, d_rect.end.y - 1.0),
				Vector2(d_rect.end.x - 4.0, d_rect.end.y - 1.0),
				Vector2(d_rect.end.x - 16.0, hull_bot),
				Vector2(d_rect.position.x + 16.0, hull_bot),
			])
			draw_colored_polygon(hull_poly, metal.darkened(0.18))
			draw_polyline(PackedVector2Array([hull_poly[0], hull_poly[1], hull_poly[2], hull_poly[3], hull_poly[0]]), ink, 2.4, false)
			# Curved riveted copper hull ribs bracing the pontoon belly
			for rib_i in 5:
				var t := float(rib_i) / 4.0
				var rx_top := lerpf(d_rect.position.x + 16.0, d_rect.end.x - 16.0, t)
				var rx_bot := lerpf(d_rect.position.x + 22.0, d_rect.end.x - 22.0, t)
				draw_line(Vector2(rx_top, d_rect.end.y - 1.0), Vector2(rx_bot, hull_bot - 1.0), ink, 4.4, false)
				draw_line(Vector2(rx_top, d_rect.end.y), Vector2(rx_bot, hull_bot - 1.5), metal_lit, 2.0, false)
			for rib_i in 5:
				var t := float(rib_i) / 4.0
				var rx_mid := lerpf(d_rect.position.x + 19.0, d_rect.end.x - 19.0, t)
				draw_rect(Rect2(rx_mid - 1.2, lerpf(d_rect.end.y, hull_bot, 0.5) - 1.2, 2.4, 2.4), ink)
			# Twin cylindrical riveted copper buoyancy pontoons flanking hull ends
			for fx: float in [-half_w + 20.0, half_w - 20.0]:
				var pc := Vector2(deck_c.x + fx, deck_c.y + bridge_size.y + 5.5)
				draw_circle(pc, 9.2, ink)
				draw_circle(pc, 7.0, metal)
				draw_arc(pc, 5.2, -PI * 0.85, -PI * 0.15, 8, metal_lit, 1.5, false)
				draw_circle(pc, 2.2, ink)
				draw_circle(pc, 1.1, metal_lit)

			# Walkable copper-timber deck
			draw_rect(d_rect, ink)
			draw_rect(d_rect.grow(-2.4), wood)
			draw_rect(Rect2(d_rect.position.x + 2.0, d_rect.position.y + 0.8, d_rect.size.x - 4.0, 2.8), metal_lit)
			for plank_i in 5:
				var px := lerpf(d_rect.position.x + 18.0, d_rect.end.x - 18.0, float(plank_i) / 4.0)
				draw_rect(Rect2(px - 0.9, d_rect.position.y + 3.0, 1.8, d_rect.size.y - 6.0), ink)
				draw_rect(Rect2(px - 1.6, d_rect.position.y + bridge_size.y * 0.5 - 1.6, 3.2, 3.2), metal_lit)
		# Sliding brass stuffing-box piston sleeves bolted to bridge deck ends
		for side: float in [-1.0, 1.0]:
			var rx := center.x + side * (half_w - 14.0)
			var sleeve := Rect2(rx - 6.5, deck_c.y - 3.5, 13.0, bridge_size.y + 7.0)
			draw_rect(sleeve, ink)
			draw_rect(sleeve.grow(-1.6), metal)
			draw_rect(Rect2(sleeve.position.x + 1.5, sleeve.position.y + 1.2, sleeve.size.x - 3.0, 1.6), metal_lit)
			draw_rect(Rect2(sleeve.position.x + 1.5, sleeve.end.y - 2.8, sleeve.size.x - 3.0, 1.6), metal_lit)

		# 4. Churning Waterline Foam & Droplet Rings as the pontoon rises and dips
		var churn := clampf(absf(platform_velocity.y) / 90.0, 0.25, 1.0)
		var foam_col := accent.lerp(steam_col, 0.58)
		var wave_pts := PackedVector2Array()
		for w_i in 9:
			var wt := float(w_i) / 8.0
			var wx := lerpf(d_rect.position.x + 6.0, d_rect.end.x - 6.0, wt)
			var wy := hull_bot + 1.5 + sin(wt * TAU * 2.5 + dec_t * 6.5) * (1.8 + churn * 2.4)
			wave_pts.append(Vector2(wx, wy))
		draw_polyline(wave_pts, Color(foam_col.r, foam_col.g, foam_col.b, 0.36 + churn * 0.38), 2.4, false)
		# Expanding waterline droplet rings & churning spray droplets around hull flanks
		for ring_i in 4:
			var rp := fposmod(dec_t * (0.75 + churn * 0.65) + float(ring_i) * 0.25, 1.0)
			var side_sign := -1.0 if ring_i % 2 == 0 else 1.0
			var rc := Vector2(deck_c.x + side_sign * (half_w * (0.48 + rp * 0.32)), hull_bot + 2.0 + rp * 5.0)
			var ring_a := (1.0 - rp) * (0.30 + churn * 0.42)
			draw_arc(rc, 5.0 + rp * 12.0, PI * 0.08, PI * 0.92, 8, Color(foam_col.r, foam_col.g, foam_col.b, ring_a), 1.5, false)
		for drop_i in 6:
			var dp := fposmod(dec_t * (1.2 + churn * 1.1) + float(drop_i) * 0.167, 1.0)
			var dx := lerpf(d_rect.position.x + 14.0, d_rect.end.x - 14.0, float(drop_i) / 5.0) + sin(dec_t * 5.0 + float(drop_i)) * 4.0
			var vert_bias := 1.0 if platform_velocity.y <= 0.0 else -0.6
			var dy := hull_bot + 2.0 + dp * 14.0 * vert_bias + (4.0 * dp * dp)
			var da := (1.0 - dp) * (0.32 + churn * 0.46)
			draw_circle(Vector2(dx, dy), lerpf(2.2, 1.1, dp), Color(foam_col.r, foam_col.g, foam_col.b, da))


# ==============================================================================
# 5. FlipPlate ("flip_plate")
# ==============================================================================
class FlipPlate extends Node2D:
	var gimmick_id: String = ""
	var kind: String = "flip_plate"
	var theme_id: String = "moss_cavern"
	var pal: Dictionary = {}
	var physics_enabled: bool = true

	var plate_rect: Rect2 = Rect2(0.0, 0.0, 116.0, 20.0)
	var stable_seconds: float = 2.2
	var warn_seconds: float = 0.65
	var flip_seconds: float = 1.2
	var phase_offset: float = 0.0
	var one_way: bool = true

	var elapsed: float = 0.0
	var state: String = "stable"
	var is_solid: bool = true
	var plate_angle: float = 0.0
	var tremor_offset: Vector2 = Vector2.ZERO
	var warn_tension_ratio: float = 0.0
	var decorative_clock: float = 0.0
	var last_draw_culled: bool = false
	var last_art_draws: int = 0
	var flip_count: int = 0
	var _prev_state: String = "stable"

	var plate_body: AnimatableBody2D = null
	var plate_shape: CollisionShape2D = null

	func configure(data: Dictionary, palette_data: Dictionary, theme_key: String) -> void:
		gimmick_id = String(data.get("id", "flip_plate"))
		name = gimmick_id
		theme_id = theme_key
		pal = palette_data
		plate_rect = preload("res://scripts/kinetic_gimmicks.gd")._rect2(data.get("rect", [0.0, 0.0, 116.0, 20.0]))
		stable_seconds = maxf(0.5, float(data.get("stable_seconds", 2.2)))
		warn_seconds = maxf(0.2, float(data.get("warn_seconds", 0.65)))
		flip_seconds = maxf(0.3, float(data.get("flip_seconds", 1.2)))
		phase_offset = float(data.get("phase_offset", 0.0))
		one_way = bool(data.get("one_way", true))

		plate_body = AnimatableBody2D.new()
		plate_body.name = "FlipPlateBody"
		plate_body.collision_layer = 1
		plate_body.collision_mask = 0
		plate_body.sync_to_physics = false
		PLATFORM_BODY.apply_footstep_surface(plate_body, "wet_metal" if theme_key == "rain_foundry" else "bronze_bridge")
		plate_body.position = Vector2(plate_rect.get_center().x, plate_rect.position.y)

		plate_shape = CollisionShape2D.new()
		var rect_shape := RectangleShape2D.new()
		rect_shape.size = plate_rect.size
		plate_shape.shape = rect_shape
		plate_shape.position = Vector2(0.0, plate_rect.size.y * 0.5)
		plate_shape.one_way_collision = one_way
		plate_shape.one_way_collision_margin = 3.0
		plate_body.add_child(plate_shape)
		add_child(plate_body)

		_evaluate_cycle(0.0, false)
		_prev_state = state

	func _ready() -> void:
		add_to_group(GIMMICK_GROUP)
		set_process(false)
		set_physics_process(false)
		_sync_collision()

	func set_physics_enabled(active: bool) -> void:
		physics_enabled = active
		_sync_collision()

	func _sync_collision() -> void:
		if not is_instance_valid(plate_body) or not is_instance_valid(plate_shape):
			return
		var active := physics_enabled and is_solid
		plate_body.collision_layer = 1 if active else 0
		plate_shape.disabled = not active

	func cycle_duration() -> float:
		return stable_seconds + warn_seconds + flip_seconds

	func get_visual_bounds() -> Rect2:
		return plate_rect.grow(maxf(plate_rect.size.x * 0.55, 48.0))

	func set_cycle_time(t: float) -> void:
		elapsed = t - phase_offset
		_evaluate_cycle(0.0, true)
		_prev_state = state
		_sync_collision()
		queue_redraw()

	func is_player_riding(player: CharacterBody2D) -> bool:
		if not is_solid or not is_instance_valid(plate_body) or not is_instance_valid(player):
			return false
		return preload("res://scripts/kinetic_gimmicks.gd")._is_player_standing_on_deck(player, plate_body.position, plate_rect.size.x * 0.5)

	func _evaluate_cycle(delta: float, snap_angle: bool) -> void:
		var cycle := cycle_duration()
		var pos := fposmod(elapsed + phase_offset, cycle)
		if pos < stable_seconds:
			state = "stable"
			is_solid = true
			warn_tension_ratio = 0.0
			tremor_offset = Vector2.ZERO
			plate_angle = 0.0 if snap_angle else move_toward(plate_angle, 0.0, delta * 14.0)
		elif pos < stable_seconds + warn_seconds:
			state = "warn"
			is_solid = true
			var warn_prog := (pos - stable_seconds) / maxf(0.01, warn_seconds)
			warn_tension_ratio = clampf(warn_prog, 0.0, 1.0)
			var amp := lerpf(1.2, 3.0, warn_prog)
			tremor_offset = Vector2(sin(pos * 62.0) * amp, cos(pos * 48.0) * amp * 0.35)
			plate_angle = sin(pos * 54.0) * deg_to_rad(3.2 * warn_prog)
		else:
			state = "flipped"
			is_solid = false
			warn_tension_ratio = 0.0
			tremor_offset = Vector2.ZERO
			var flip_elapsed := pos - (stable_seconds + warn_seconds)
			var reset_lead := flip_seconds - flip_elapsed
			var target_ang := 0.0 if reset_lead <= 0.10 else PI * 0.5
			plate_angle = target_ang if snap_angle else move_toward(plate_angle, target_ang, delta * 16.0)

	func step_gimmick(delta: float, _player: CharacterBody2D) -> void:
		elapsed += delta
		if MOTION.enabled:
			decorative_clock += minf(delta, 0.1)
		_evaluate_cycle(delta, false)
		if state != _prev_state:
			if state == "warn" and physics_enabled:
				preload("res://scripts/kinetic_gimmicks.gd")._play_world_sfx(self, plate_rect.get_center(), "ui_menu_move_1", -13.0, AMBIENT_SFX_DISTANCE)
			elif state == "flipped":
				flip_count += 1
				if physics_enabled:
					preload("res://scripts/kinetic_gimmicks.gd")._play_world_sfx(self, plate_rect.get_center(), "lever_latch", -11.5, AMBIENT_SFX_DISTANCE)
			_prev_state = state
			_sync_collision()
		queue_redraw()

	func _draw() -> void:
		if pal.is_empty():
			return
		var kg := preload("res://scripts/kinetic_gimmicks.gd")
		if not kg._is_bounds_onscreen(self, get_visual_bounds()):
			last_draw_culled = true
			last_art_draws = 0
			return
		last_draw_culled = false
		last_art_draws = 0
		var ink: Color = pal.ink
		var stone_dark: Color = pal.stone_dark
		var stone_mid: Color = pal.stone_mid
		var metal: Color = pal.metal
		var metal_lit: Color = pal.metal_lit
		var wood: Color = pal.wood
		var gold: Color = pal.gold
		var accent: Color = pal.accent
		var dec_t := decorative_clock

		var center_pivot := plate_rect.get_center()
		var half := plate_rect.size * 0.5
		# 1. Stationary riveted cast-iron side axle pillow blocks
		for side: float in [-1.0, 1.0]:
			var ax := Vector2(center_pivot.x + side * (half.x + 6.0), center_pivot.y)
			var block := Rect2(ax.x - 6.5, ax.y - 8.5, 13.0, 17.0)
			draw_rect(block, ink)
			draw_rect(block.grow(-1.6), stone_dark)
			draw_rect(Rect2(ax.x - 1.1, ax.y - 6.9, 2.2, 2.2), metal_lit)
			draw_rect(Rect2(ax.x - 1.1, ax.y + 4.7, 2.2, 2.2), metal_lit)
			draw_circle(ax, 5.2, ink)
			draw_circle(ax, 3.6, stone_mid)
			draw_circle(ax, 1.9, gold if state == "warn" else (metal_lit if is_solid else metal))

		# 2. Visible meshing brass escapement gear teeth (primary + counter-rotating pinion + ratchet pawl)
		var gear_ang := plate_angle * 1.5 + (dec_t * 1.25 if state != "warn" else dec_t * 10.5)
		var primary_r := 11.8
		var pinion_c := center_pivot + Vector2(18.5, 8.5)
		var pinion_r := 7.2
		var pinion_ang := -gear_ang * (10.0 / 7.0) + PI / 7.0
		var tooth_col := gold if state == "warn" else metal_lit
		kg._draw_gear_wheel(self, pinion_c, pinion_r, 7, pinion_ang, ink, stone_mid, tooth_col, metal_lit)
		kg._draw_gear_wheel(self, center_pivot, primary_r, 10, gear_ang, ink, metal, tooth_col, gold if state == "warn" else metal_lit)

		# Pivoted brass escapement ratchet pawl tooth engaging the primary gear
		var pawl_anchor := center_pivot + Vector2(-15.5, 10.5)
		var pawl_chatter := (sin(dec_t * 58.0) * 0.14) if (state == "warn" and MOTION.enabled) else 0.0
		var pawl_tip := center_pivot + Vector2(-9.5, 6.0).rotated(pawl_chatter)
		draw_line(pawl_anchor, pawl_tip, ink, 4.0, false)
		draw_line(pawl_anchor, pawl_tip, gold if state == "warn" else metal_lit, 2.0, false)
		draw_circle(pawl_anchor, 3.2, ink)
		draw_circle(pawl_anchor, 1.7, metal_lit)

		# 3. Spring-ratchet tension indicator arc gauge around escapement housing
		var tension_r := 17.5
		draw_arc(center_pivot, tension_r, PI * 0.15, PI * 0.85, 12, Color(ink.r, ink.g, ink.b, 0.52), 3.6, false)
		draw_arc(center_pivot, tension_r, PI * 0.15, PI * 0.85, 12, Color(metal.r, metal.g, metal.b, 0.34), 1.4, false)
		if state == "warn" and warn_tension_ratio > 0.01:
			var t_end := lerpf(PI * 0.85, PI * 0.15, warn_tension_ratio)
			var tension_col := gold.lerp(accent, 0.35 * warn_tension_ratio)
			draw_arc(center_pivot, tension_r, t_end, PI * 0.85, 12, Color(tension_col.r, tension_col.g, tension_col.b, 0.94), 2.8, false)
			var pip := center_pivot + Vector2.from_angle(t_end) * tension_r
			draw_circle(pip, 3.2, ink)
			draw_circle(pip, 1.9, Color(1.0, 0.96, 0.80, 0.95))

		# 4. Hand-Drawn 3-State Copper-Iron Flip Plate (A-017) with safe procedural fallback
		var slice_name := "ready" if state == "stable" else ("warning" if state == "warn" else "flipped")
		var sheet_hinge := Vector2(64.0, 62.0) if slice_name == "ready" else (Vector2(192.0, 63.0) if slice_name == "warning" else Vector2(320.0, 43.0))
		var src_plate := GIMMICK_ART.slice_rect("flip_plate", slice_name, true)
		var px_scale := (plate_rect.size.x + 10.0) / 106.0
		var plate_local_rect := Rect2((src_plate.position - sheet_hinge) * px_scale, src_plate.size * px_scale)
		var plate_tint := Color(1.08, 1.02, 0.92, 1.0) if state == "warn" else (Color(0.92, 0.92, 0.96, 0.90) if state == "flipped" else Color.WHITE)
		var micro_angle := plate_angle * 0.35 if state == "warn" else 0.0
		if GIMMICK_ART.draw_rotated_slice(self, "flip_plate", slice_name, center_pivot + tremor_offset, micro_angle, plate_local_rect, plate_tint):
			last_art_draws += 1
		else:
			var dir_x := Vector2.from_angle(plate_angle)
			var dir_y := Vector2(-dir_x.y, dir_x.x)
			var c := center_pivot + tremor_offset
			var corners := PackedVector2Array([
				c - dir_x * half.x - dir_y * half.y,
				c + dir_x * half.x - dir_y * half.y,
				c + dir_x * half.x + dir_y * half.y,
				c - dir_x * half.x + dir_y * half.y,
			])
			draw_colored_polygon(corners, wood if state != "flipped" else Color(wood.r, wood.g, wood.b, 0.72))
			draw_polyline(PackedVector2Array([corners[0], corners[1], corners[2], corners[3], corners[0]]), ink, 2.5, false)
			var rim_col := gold if state == "warn" else metal_lit
			draw_line(corners[0] + dir_y * 2.0, corners[1] + dir_y * 2.0, rim_col, 2.6, false)
			# Bronze end-caps & central hinge strap across the rotating plate
			for end_sign: float in [-1.0, 1.0]:
				var cap_in := c + dir_x * (end_sign * (half.x - 11.0))
				draw_line(cap_in - dir_y * (half.y - 2.0), cap_in + dir_y * (half.y - 2.0), ink, 2.2, false)
			draw_line(c - dir_y * (half.y - 2.0), c + dir_y * (half.y - 2.0), ink, 3.2, false)
			for end_sign: float in [-1.0, 1.0]:
				var cap_mid := c + dir_x * (end_sign * (half.x - 6.25))
				draw_rect(Rect2(cap_mid - Vector2(1.7, 1.7), Vector2(3.4, 3.4)), rim_col)
			draw_circle(c, 3.2, ink)
			draw_circle(c, 1.8, rim_col)

		# 5. Tiny golden ratchet sparks flicking off the escapement pawl during warning tremor
		if state == "warn":
			var spark_origin := pawl_tip
			var intensity := clampf(0.35 + warn_tension_ratio * 0.65, 0.35, 1.0)
			for s_i in 6:
				var sp := fposmod(dec_t * (3.2 + warn_tension_ratio * 2.4) + float(s_i) * 0.167, 1.0)
				var ang := PI * 0.55 + (float(s_i) - 2.5) * 0.34
				var dist := 4.0 + sp * (16.0 + warn_tension_ratio * 10.0)
				var head := spark_origin + Vector2.from_angle(ang) * dist + Vector2(0.0, sp * sp * 7.0)
				var tail_d := maxf(2.0, dist - 5.5)
				var tail := spark_origin + Vector2.from_angle(ang) * tail_d + Vector2(0.0, sp * sp * 4.0)
				var sa := (1.0 - sp) * intensity * 0.92
				draw_line(tail, head, Color(gold.r, gold.g, gold.b, sa), 1.6, false)
			for s_i in 6:
				var sp := fposmod(dec_t * (3.2 + warn_tension_ratio * 2.4) + float(s_i) * 0.167, 1.0)
				var ang := PI * 0.55 + (float(s_i) - 2.5) * 0.34
				var dist := 4.0 + sp * (16.0 + warn_tension_ratio * 10.0)
				var head := spark_origin + Vector2.from_angle(ang) * dist + Vector2(0.0, sp * sp * 7.0)
				var sa := (1.0 - sp) * intensity * 0.92
				draw_rect(Rect2(head - Vector2(1.1, 1.1), Vector2(2.2, 2.2)), Color(1.0, 0.97, 0.84, sa))


# ==============================================================================
# Container Lifecycle & Dispatch
# ==============================================================================
func configure(config: Dictionary, raw_theme: String = "") -> void:
	theme_id = normalize_theme(raw_theme)
	palette = GIMMICK_PALETTES[theme_id]
	gimmicks.clear()
	gimmicks_by_id.clear()
	var items: Variant = config.get("kinetic_gimmicks", [])
	if not (items is Array):
		return
	for index in items.size():
		var item: Variant = items[index]
		if not (item is Dictionary):
			continue
		var kind_name := String(item.get("kind", "")).strip_edges()
		var node: Node2D = null
		match kind_name:
			"resonance_bell_gate":
				var g := ResonanceBellGate.new()
				g.configure(item, palette, theme_id)
				node = g
			"swinging_bell_platform":
				var g := SwingingBellPlatform.new()
				g.configure(item, palette, theme_id)
				node = g
			"steam_updraft":
				var g := SteamUpdraft.new()
				g.configure(item, palette, theme_id)
				node = g
			"waterwheel_float_bridge":
				var g := WaterwheelFloatBridge.new()
				g.configure(item, palette, theme_id)
				node = g
			"flip_plate":
				var g := FlipPlate.new()
				g.configure(item, palette, theme_id)
				node = g
		if node != null:
			if String(item.get("id", "")).is_empty():
				node.name = "%s_%d" % [kind_name, index]
				node.set("gimmick_id", node.name)
			add_child(node)
			gimmicks.append(node)
			gimmicks_by_id[String(node.get("gimmick_id"))] = node
	slash_sensor = SlashSensor.new()
	slash_sensor.name = "KineticSlashSensor"
	slash_sensor.owner_container = self
	add_child(slash_sensor)


func _ready() -> void:
	add_to_group(CONTAINER_GROUP)
	process_physics_priority = -5
	set_process(false)
	set_physics_process(true)
	_sync_visibility_physics()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_VISIBILITY_CHANGED, NOTIFICATION_ENTER_TREE]:
		_sync_visibility_physics()


func _sync_visibility_physics() -> void:
	var active := is_inside_tree() and is_visible_in_tree()
	for g in gimmicks:
		if is_instance_valid(g) and g.has_method("set_physics_enabled"):
			g.set_physics_enabled(active)


func get_gimmick(id: String) -> Node2D:
	return gimmicks_by_id.get(id, null) as Node2D


func get_gimmicks_by_kind(kind_name: String) -> Array[Node2D]:
	var out: Array[Node2D] = []
	for g in gimmicks:
		if is_instance_valid(g) and String(g.get("kind")) == kind_name:
			out.append(g)
	return out


func _active_host_and_player() -> Dictionary:
	if not is_inside_tree() or not is_visible_in_tree():
		return {}
	var host := LEVEL_HOST.of(self)
	if not is_instance_valid(host) or not LEVEL_HOST.owns(host, self):
		return {}
	if host.get("world_loading") == true or host.get("chapter_transitioning") == true:
		return {}
	var overlay: Variant = host.get("active_overlay")
	if overlay is String and not overlay.is_empty():
		return {}
	var player: Variant = host.get("player")
	return {
		"host": host,
		"player": player as CharacterBody2D if (is_instance_valid(player) and player is CharacterBody2D) else null,
	}


func _physics_process(delta: float) -> void:
	if not is_finite(delta) or delta <= 0.0:
		return
	var ctx := _active_host_and_player()
	if ctx.is_empty():
		return
	var dt := minf(delta, 0.05)
	var player: CharacterBody2D = ctx.get("player")
	for g in gimmicks:
		if is_instance_valid(g):
			g.step_gimmick(dt, player)


func _poll_player_slashes() -> void:
	var ctx := _active_host_and_player()
	if ctx.is_empty():
		return
	var player: CharacterBody2D = ctx.get("player")
	if not is_instance_valid(player) or not player.is_inside_tree():
		_struck_in_swing.clear()
		_prev_player_attack_timer = 0.0
		return
	var cur_timer := float(player.get("attack_timer"))
	if cur_timer <= 0.0:
		_struck_in_swing.clear()
		_prev_player_attack_timer = 0.0
		return
	if cur_timer > _prev_player_attack_timer + 0.001:
		_struck_in_swing.clear()
	_prev_player_attack_timer = cur_timer

	var attack_shape := player.get("attack_shape") as CollisionShape2D
	if attack_shape == null or attack_shape.disabled:
		return
	var attack_size: Vector2 = player._attack_size()
	var attack_center: Vector2 = player.global_position + player._attack_center_offset()
	var attack_rect := Rect2(attack_center - attack_size * 0.5, attack_size)
	var attack_dir: Vector2 = player.get("current_attack_direction")

	for g in gimmicks:
		if not is_instance_valid(g):
			continue
		var gid := g.get_instance_id()
		if _struck_in_swing.has(gid):
			continue
		var g_kind := String(g.get("kind"))
		var target_rect := Rect2()
		if g_kind == "resonance_bell_gate":
			target_rect = g.get_bell_strike_rect()
		elif g_kind == "swinging_bell_platform":
			target_rect = g.get_strike_rect()
		else:
			continue
		if target_rect.size == Vector2.ZERO or not attack_rect.intersects(target_rect):
			continue
		var contact := Vector2(
			clampf(attack_center.x, target_rect.position.x, target_rect.end.x),
			clampf(attack_center.y, target_rect.position.y, target_rect.end.y)
		)
		var excluded: Array[RID] = g.get_excluded_rids() if g.has_method("get_excluded_rids") else []
		if not _slash_line_clear(player, contact, excluded):
			continue
		_struck_in_swing[gid] = true
		g.on_player_slash(player, attack_dir, contact)
