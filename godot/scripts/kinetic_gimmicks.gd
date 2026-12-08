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

const PLAYER_HALF_W := 17.0
const PLAYER_HEIGHT := 84.0
const SFX_HEARING_DISTANCE := 720.0
const AMBIENT_SFX_DISTANCE := 440.0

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
	if player is Node2D and is_instance_valid(player):
		if (player as Node2D).global_position.distance_squared_to(point) > max_dist * max_dist:
			return
	host._play_sfx(audio_key, volume_db)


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

		if need_redraw:
			queue_redraw()

	func _draw() -> void:
		if pal.is_empty():
			return
		var ink: Color = pal.ink
		var stone_dark: Color = pal.stone_dark
		var stone_mid: Color = pal.stone_mid
		var metal: Color = pal.metal
		var metal_lit: Color = pal.metal_lit
		var gold: Color = pal.gold
		var chain_col: Color = pal.chain

		# 1. Resonant thread/conduit trace between mother bell and distant gate
		var gate_top := closed_rect.position + Vector2(closed_rect.size.x * 0.5, 8.0)
		var mid_ctrl := (bell_position + gate_top) * 0.5 + Vector2(0.0, -34.0)
		var conduit_alpha := 0.58 if is_open else 0.18
		var conduit_col := Color(gold.r, gold.g, gold.b, conduit_alpha)
		draw_line(bell_position + Vector2(0.0, -30.0), mid_ctrl, conduit_col, 2.0 if is_open else 1.2, true)
		draw_line(mid_ctrl, gate_top, conduit_col, 2.0 if is_open else 1.2, true)

		# 2. Mother Bell overhead yoke, chain & swinging bronze bell
		var yoke_top := bell_position + Vector2(0.0, -56.0)
		draw_rect(Rect2(yoke_top.x - 24.0, yoke_top.y - 6.0, 48.0, 9.0), ink)
		draw_rect(Rect2(yoke_top.x - 21.0, yoke_top.y - 4.0, 42.0, 5.0), stone_mid)
		draw_line(yoke_top, bell_position + Vector2(0.0, -26.0), chain_col, 3.2, true)

		var b_dir := Vector2.from_angle(PI * 0.5 + bell_sway_angle)
		var b_perp := Vector2(-b_dir.y, b_dir.x)
		var pivot_pt := bell_position + Vector2(0.0, -26.0)
		var crown_pt := pivot_pt + b_dir * 6.0
		var rim_center := pivot_pt + b_dir * 42.0
		var bell_poly := PackedVector2Array([
			crown_pt - b_perp * 11.0,
			crown_pt + b_perp * 11.0,
			rim_center + b_perp * 25.0,
			rim_center - b_perp * 25.0,
		])
		draw_colored_polygon(bell_poly, metal)
		draw_polyline(PackedVector2Array([bell_poly[0], bell_poly[1], bell_poly[2], bell_poly[3], bell_poly[0]]), ink, 2.8, true)
		draw_line(crown_pt - b_perp * 9.0 + b_dir * 8.0, crown_pt + b_perp * 9.0 + b_dir * 8.0, gold if is_open else metal_lit, 2.4, true)
		draw_line(rim_center - b_perp * 22.0 - b_dir * 3.0, rim_center + b_perp * 22.0 - b_dir * 3.0, metal_lit, 2.6, true)
		var clapper_pt := rim_center + b_dir * 7.0 + b_perp * sin(bell_sway_angle * 1.6) * 5.0
		draw_circle(clapper_pt, 5.5, ink)
		draw_circle(clapper_pt, 3.6, gold if is_open else metal_lit)

		# Countdown arc & expanding soundwave rings around Mother Bell
		if is_open and open_seconds > 0.0:
			var remain := clampf(open_timer / open_seconds, 0.0, 1.0)
			draw_arc(bell_position, 34.0, -PI * 0.5, -PI * 0.5 + TAU * remain, 28, Color(gold.r, gold.g, gold.b, 0.85), 2.6, true)
		for ring in wave_rings:
			var rad := float(ring["radius"])
			var a := float(ring["alpha"])
			draw_arc(bell_position, rad, 0.0, TAU, 36, Color(gold.r, gold.g, gold.b, a * 0.78), 2.4, true)

		# 3. Distant Resonant Stone/Bronze Gate Frame & Trembling Bars
		var frame_rect := closed_rect.grow_individual(4.0, 10.0, 4.0, 2.0)
		draw_rect(Rect2(frame_rect.position.x, frame_rect.position.y, frame_rect.size.x, 12.0), ink)
		draw_rect(Rect2(frame_rect.position.x + 2.0, frame_rect.position.y + 2.0, frame_rect.size.x - 4.0, 8.0), stone_mid)
		# Guide tracks
		draw_line(closed_rect.position, Vector2(closed_rect.position.x, closed_rect.end.y), Color(stone_dark.r, stone_dark.g, stone_dark.b, 0.55), 2.0, true)
		draw_line(Vector2(closed_rect.end.x, closed_rect.position.y), closed_rect.end, Color(stone_dark.r, stone_dark.g, stone_dark.b, 0.55), 2.0, true)

		var jitter := Vector2(sin(tremor_phase) * tremor_intensity, cos(tremor_phase * 1.3) * tremor_intensity * 0.35)
		var cur_rect := Rect2(closed_rect.position + slide_offset * gate_open_ratio + jitter, closed_rect.size)
		draw_rect(cur_rect, ink)
		draw_rect(cur_rect.grow(-2.5), stone_dark)
		# Resonant bronze tuning bars inside gate
		for bx_ratio: float in [0.28, 0.5, 0.72]:
			var bx := cur_rect.position.x + cur_rect.size.x * bx_ratio
			draw_line(Vector2(bx, cur_rect.position.y + 4.0), Vector2(bx, cur_rect.end.y - 4.0), gold if is_open else metal_lit, 2.2, true)
		for rung_i in 4:
			var ry := lerpf(cur_rect.position.y + 16.0, cur_rect.end.y - 14.0, float(rung_i) / 3.0)
			draw_line(Vector2(cur_rect.position.x + 2.0, ry), Vector2(cur_rect.end.x - 2.0, ry), metal, 2.6, true)
		# Gate crest tuning medallion
		var crest_c := Vector2(frame_rect.get_center().x, frame_rect.position.y + 4.0) + jitter * 0.5
		draw_circle(crest_c, 7.5, ink)
		draw_circle(crest_c, 5.0, gold if is_open else metal)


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

	var swing_angle: float = 0.0
	var swing_omega: float = 0.0
	var excited_energy: float = 0.0
	var strike_count: int = 0
	var last_strike_dir: float = 0.0
	var ring_flash_timer: float = 0.0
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
		ring_flash_timer = maxf(0.0, ring_flash_timer - delta)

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
		var ink: Color = pal.ink
		var stone_mid: Color = pal.stone_mid
		var metal: Color = pal.metal
		var metal_lit: Color = pal.metal_lit
		var wood: Color = pal.wood
		var gold: Color = pal.gold
		var chain_col: Color = pal.chain

		var deck_c := platform_body.position
		# Faint arc guide showing pendulum reach
		draw_arc(pivot, arm_length, PI * 0.5 - max_angle_rad, PI * 0.5 + max_angle_rad, 24, Color(chain_col.r, chain_col.g, chain_col.b, 0.16), 1.4, true)

		# Overhead pivot bracket
		draw_rect(Rect2(pivot.x - 18.0, pivot.y - 8.0, 36.0, 12.0), ink)
		draw_rect(Rect2(pivot.x - 15.0, pivot.y - 6.0, 30.0, 8.0), stone_mid)
		draw_circle(pivot, 6.5, ink)
		draw_circle(pivot, 4.0, metal_lit)

		# Swing rod & chain links
		draw_line(pivot, deck_c, ink, 4.8, true)
		draw_line(pivot, deck_c, chain_col, 2.2, true)
		var steps := maxi(3, int(arm_length / 26.0))
		for i in range(1, steps):
			var lp := pivot.lerp(deck_c, float(i) / float(steps))
			draw_circle(lp, 2.6, metal_lit)

		# Horizontal walkable copper-bound deck (stays level while swinging!)
		var half_w := platform_size.x * 0.5
		var d_rect := Rect2(deck_c.x - half_w, deck_c.y, platform_size.x, platform_size.y)
		draw_rect(d_rect, ink)
		draw_rect(d_rect.grow(-2.2), wood)
		draw_line(Vector2(d_rect.position.x + 2.0, d_rect.position.y + 2.0), Vector2(d_rect.end.x - 2.0, d_rect.position.y + 2.0), metal_lit, 2.8, true)
		for rx_ratio: float in [-0.38, 0.0, 0.38]:
			var rx := deck_c.x + platform_size.x * rx_ratio
			draw_circle(Vector2(rx, deck_c.y + platform_size.y * 0.5), 2.2, gold if ring_flash_timer > 0.0 else metal_lit)

		# Underslung bronze bell clapper weight (strike target!)
		var bell_top := deck_c + Vector2(0.0, platform_size.y)
		var bell_flare := 24.0
		var bell_h := 34.0
		var bell_poly := PackedVector2Array([
			bell_top + Vector2(-13.0, 0.0),
			bell_top + Vector2(13.0, 0.0),
			bell_top + Vector2(bell_flare, bell_h),
			bell_top + Vector2(-bell_flare, bell_h),
		])
		draw_colored_polygon(bell_poly, gold.lerp(metal, 0.45) if ring_flash_timer > 0.0 else metal)
		draw_polyline(PackedVector2Array([bell_poly[0], bell_poly[1], bell_poly[2], bell_poly[3], bell_poly[0]]), ink, 2.6, true)
		draw_line(bell_top + Vector2(-bell_flare + 3.0, bell_h - 3.0), bell_top + Vector2(bell_flare - 3.0, bell_h - 3.0), gold if ring_flash_timer > 0.0 else metal_lit, 2.4, true)
		var tongue := bell_top + Vector2(-sin(swing_angle) * 7.0, bell_h + 7.0)
		draw_circle(tongue, 5.2, ink)
		draw_circle(tongue, 3.4, gold)
		if ring_flash_timer > 0.0:
			var r_prog := 1.0 - ring_flash_timer / 0.36
			draw_arc(bell_top + Vector2(0.0, 18.0), 18.0 + r_prog * 36.0, 0.0, TAU, 24, Color(gold.r, gold.g, gold.b, (1.0 - r_prog) * 0.72), 2.2, true)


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
		var ink: Color = pal.ink
		var stone_dark: Color = pal.stone_dark
		var metal: Color = pal.metal
		var metal_lit: Color = pal.metal_lit
		var steam_col: Color = pal.steam
		var gold: Color = pal.gold

		var base_y := updraft_rect.end.y
		var cx := updraft_rect.get_center().x
		var half_w := updraft_rect.size.x * 0.5
		var jitter_x := sin(elapsed * 46.0) * 1.8 * charge_ratio if not is_venting and charge_ratio > 0.55 else 0.0

		# 1. Riveted brass steam grate & pressure gauge housing at base
		var nozzle_w := minf(updraft_rect.size.x + 12.0, 108.0)
		var n_rect := Rect2(cx - nozzle_w * 0.5 + jitter_x, base_y - 16.0, nozzle_w, 18.0)
		draw_rect(n_rect, ink)
		draw_rect(n_rect.grow(-2.2), stone_dark)
		draw_line(Vector2(n_rect.position.x + 2.0, n_rect.position.y + 2.0), Vector2(n_rect.end.x - 2.0, n_rect.position.y + 2.0), metal_lit, 2.4, true)
		for slot_i in 5:
			var sx := lerpf(n_rect.position.x + 10.0, n_rect.end.x - 10.0, float(slot_i) / 4.0)
			draw_line(Vector2(sx, n_rect.position.y + 4.0), Vector2(sx, n_rect.end.y - 4.0), gold if is_venting else metal, 2.2, true)
		# Pressure dial on center flange
		var dial_c := Vector2(cx + jitter_x, base_y - 7.0)
		draw_circle(dial_c, 6.5, ink)
		draw_circle(dial_c, 4.5, gold if (is_venting or charge_ratio > 0.72) else metal)

		# 2. Warm white steam plume (active venting) OR pre-eruption charging wisps
		if is_venting:
			var cycle_pos := fposmod(elapsed + phase_offset, cycle_duration())
			var fade_tail := clampf((open_seconds - cycle_pos) / 0.28, 0.25, 1.0)
			# Soft vertical flow ribbons
			for lane_i in 3:
				var lane_off := (float(lane_i) - 1.0) * (half_w * 0.52)
				var pts := PackedVector2Array()
				for step_i in 7:
					var t := float(step_i) / 6.0
					var py := lerpf(base_y - 16.0, updraft_rect.position.y + 8.0, t)
					var wave := sin(elapsed * 9.5 + t * 5.2 + float(lane_i) * 1.7) * (6.0 + t * 8.0)
					pts.append(Vector2(cx + lane_off + wave, py))
				var ribbon_a := steam_col.a * (0.48 if lane_i == 1 else 0.32) * fade_tail
				draw_polyline(pts, Color(steam_col.r, steam_col.g, steam_col.b, ribbon_a), 9.0 if lane_i == 1 else 5.5, true)
			# Rising procedural steam puffs (zero GPUParticles2D budget!)
			for puff_i in 9:
				var seed_phase := fposmod(elapsed * 1.45 + float(puff_i) * 0.113, 1.0)
				var py := lerpf(base_y - 18.0, updraft_rect.position.y + 10.0, seed_phase)
				var sway := sin(seed_phase * TAU * 1.5 + float(puff_i) * 2.1) * (half_w * 0.55)
				var rad := lerpf(9.0, 21.0, sin(seed_phase * PI))
				var pa := steam_col.a * (1.0 - seed_phase * 0.78) * 0.55 * fade_tail
				draw_circle(Vector2(cx + sway, py), rad, Color(steam_col.r, steam_col.g, steam_col.b, pa))
		else:
			# Charging accumulator hiss wisps near nozzle
			var puffs := 4
			for p_i in puffs:
				var sp := fposmod(elapsed * (1.5 + charge_ratio * 2.2) + float(p_i) * 0.25, 1.0)
				var py := base_y - 18.0 - sp * (18.0 + charge_ratio * 38.0)
				var px := cx + sin(elapsed * 12.0 + float(p_i) * 1.9) * (half_w * 0.38)
				var rad := lerpf(4.0, 9.5, charge_ratio) * (1.0 - sp * 0.5)
				draw_circle(Vector2(px, py), rad, Color(steam_col.r, steam_col.g, steam_col.b, (0.18 + 0.42 * charge_ratio) * (1.0 - sp)))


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
		var ink: Color = pal.ink
		var stone_dark: Color = pal.stone_dark
		var metal: Color = pal.metal
		var metal_lit: Color = pal.metal_lit
		var wood: Color = pal.wood
		var chain_col: Color = pal.chain
		var accent: Color = pal.accent

		var deck_c := bridge_body.position
		var half_w := bridge_size.x * 0.5
		var top_y := center.y - amplitude - 14.0
		var bot_y := center.y + amplitude + bridge_size.y + 18.0

		# 1. Twin vertical sluice guide stanchions
		var rail_col := Color(stone_dark.r, stone_dark.g, stone_dark.b, 0.58)
		for side: float in [-1.0, 1.0]:
			var rx := center.x + side * (half_w - 14.0)
			draw_line(Vector2(rx, top_y), Vector2(rx, bot_y), rail_col, 4.2, true)
			draw_line(Vector2(rx, top_y), Vector2(rx, bot_y), Color(chain_col.r, chain_col.g, chain_col.b, 0.42), 1.6, true)

		# 2. Coupled background brass waterwheel & eccentric crank rod
		var wheel_r := clampf(amplitude * 0.52, 26.0, 48.0)
		var wheel_c := center
		var wheel_dim := Color(metal.r, metal.g, metal.b, 0.55)
		var ink_dim := Color(ink.r, ink.g, ink.b, 0.62)
		draw_circle(wheel_c, wheel_r + 3.0, ink_dim)
		draw_arc(wheel_c, wheel_r, 0.0, TAU, 28, wheel_dim, 4.5, true)
		for paddle_i in 8:
			var ang := wheel_angle + float(paddle_i) * TAU / 8.0
			var dir := Vector2.from_angle(ang)
			draw_line(wheel_c + dir * 6.0, wheel_c + dir * (wheel_r + 5.0), wheel_dim, 2.2, true)
		draw_circle(wheel_c, 6.0, ink_dim)
		draw_circle(wheel_c, 3.5, metal_lit)
		# Crank pin to bridge deck linkage
		var crank_pin := wheel_c + Vector2.from_angle(wheel_angle) * (wheel_r * 0.72)
		draw_line(crank_pin, deck_c + Vector2(0.0, bridge_size.y * 0.5), chain_col, 2.8, true)

		# 3. Riveted copper-timber pontoon float bridge deck
		var d_rect := Rect2(deck_c.x - half_w, deck_c.y, bridge_size.x, bridge_size.y)
		# Underside pontoon floats
		for fx: float in [-half_w + 22.0, half_w - 22.0]:
			draw_circle(Vector2(deck_c.x + fx, deck_c.y + bridge_size.y + 3.0), 8.5, ink)
			draw_circle(Vector2(deck_c.x + fx, deck_c.y + bridge_size.y + 3.0), 6.2, metal)
		draw_rect(d_rect, ink)
		draw_rect(d_rect.grow(-2.4), wood)
		draw_line(Vector2(d_rect.position.x + 2.0, d_rect.position.y + 2.2), Vector2(d_rect.end.x - 2.0, d_rect.position.y + 2.2), metal_lit, 2.8, true)
		for plank_i in 5:
			var px := lerpf(d_rect.position.x + 18.0, d_rect.end.x - 18.0, float(plank_i) / 4.0)
			draw_line(Vector2(px, d_rect.position.y + 3.0), Vector2(px, d_rect.end.y - 3.0), ink, 1.8, true)
			draw_circle(Vector2(px, d_rect.position.y + bridge_size.y * 0.5), 1.8, metal_lit)
		# Subtle water sheen highlight along lower pontoon trim
		draw_line(Vector2(d_rect.position.x + 8.0, d_rect.end.y + 2.0), Vector2(d_rect.end.x - 8.0, d_rect.end.y + 2.0), Color(accent.r, accent.g, accent.b, 0.38), 1.6, true)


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
			tremor_offset = Vector2.ZERO
			plate_angle = 0.0 if snap_angle else move_toward(plate_angle, 0.0, delta * 14.0)
		elif pos < stable_seconds + warn_seconds:
			state = "warn"
			is_solid = true
			var warn_prog := (pos - stable_seconds) / maxf(0.01, warn_seconds)
			var amp := lerpf(1.2, 3.0, warn_prog)
			tremor_offset = Vector2(sin(pos * 62.0) * amp, cos(pos * 48.0) * amp * 0.35)
			plate_angle = sin(pos * 54.0) * deg_to_rad(3.2 * warn_prog)
		else:
			state = "flipped"
			is_solid = false
			tremor_offset = Vector2.ZERO
			var flip_elapsed := pos - (stable_seconds + warn_seconds)
			var reset_lead := flip_seconds - flip_elapsed
			var target_ang := 0.0 if reset_lead <= 0.10 else PI * 0.5
			plate_angle = target_ang if snap_angle else move_toward(plate_angle, target_ang, delta * 16.0)

	func step_gimmick(delta: float, _player: CharacterBody2D) -> void:
		elapsed += delta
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
		var ink: Color = pal.ink
		var stone_mid: Color = pal.stone_mid
		var metal: Color = pal.metal
		var metal_lit: Color = pal.metal_lit
		var wood: Color = pal.wood
		var gold: Color = pal.gold

		var center_pivot := plate_rect.get_center()
		var half := plate_rect.size * 0.5
		# Side axle mounts (stay stationary on left/right ends so the player always sees the plate location!)
		for side: float in [-1.0, 1.0]:
			var ax := Vector2(center_pivot.x + side * (half.x + 5.0), center_pivot.y)
			draw_circle(ax, 6.2, ink)
			draw_circle(ax, 4.0, stone_mid)
			draw_circle(ax, 2.0, gold if state == "warn" else metal_lit)

		# Central clockwork escapement gear behind axle
		var gear_ang := plate_angle * 1.5 + (elapsed * 1.2 if state != "warn" else elapsed * 9.0)
		draw_circle(center_pivot, 11.5, ink)
		for tooth_i in 6:
			var td := Vector2.from_angle(gear_ang + float(tooth_i) * TAU / 6.0)
			draw_line(center_pivot - td * 13.5, center_pivot + td * 13.5, gold if state == "warn" else metal, 3.2, true)
		draw_circle(center_pivot, 8.2, metal)
		draw_circle(center_pivot, 3.2, ink)

		# Rotating plate polygon around center_pivot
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
		draw_polyline(PackedVector2Array([corners[0], corners[1], corners[2], corners[3], corners[0]]), ink, 2.5, true)
		var rim_col := gold if state == "warn" else metal_lit
		draw_line(corners[0] + dir_y * 2.0, corners[1] + dir_y * 2.0, rim_col, 2.6, true)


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
		"player": player as CharacterBody2D if (player is CharacterBody2D and is_instance_valid(player)) else null,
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
