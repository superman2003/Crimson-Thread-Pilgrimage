extends Node2D
## Ch2 Boss Overhaul — Crimson Thread Scissor Apostle (sunken_hammer_smith):
## 1. Angles boss_shears_thread diagonally upward against airborne / high-hovering players while keeping grounded casts horizontal.
## 2. Weaves a Phase 2 delayed-burst CrimsonCrossSilkWeb (0.75s taut flash warning -> 0.30s burst) on thread/knot casts.
## 3. Shares a single wound_receipt across all web strands and cleans up immediately on Boss reset, stagger, phase shift, or death.

const CONTROLLER_NAME := "BossOverhaulController"
const DAMAGE_CONTACT := preload("res://scripts/damage_contact.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const VISUAL_POLICY := preload("res://scripts/combat_visual_policy.gd")

const WEB_WARNING_SECONDS := 0.75
const WEB_ACTIVE_SECONDS := 0.30
const WEB_HIT_RADIUS := 14.0
const AIRBORNE_AIM_DY_THRESHOLD := -72.0

var actor: Node2D = null
var active_hazards: Array[Node2D] = []
var last_web_serial: int = -1
var last_web_frame: int = -1


class CrimsonCrossSilkWeb extends Node2D:
	var effect_kind := "web"
	const CONTACT := preload("res://scripts/damage_contact.gd")
	const POLICY := preload("res://scripts/combat_visual_policy.gd")

	var owner_actor: Node2D = null
	var strands: Array[Dictionary] = []
	var arm_delay: float = WEB_WARNING_SECONDS
	var duration: float = WEB_WARNING_SECONDS + WEB_ACTIVE_SECONDS
	var hit_radius: float = WEB_HIT_RADIUS
	var damage: int = 1
	var blockable: bool = false
	var age: float = 0.0
	var armed_visual_applied: bool = false
	var cancelled: bool = false
	var hit_player: bool = false
	var shared_wound_receipt: Array[bool] = [false]

	func _ready() -> void:
		add_to_group("hostile_attack")
		POLICY.place_danger(self, true)

	func is_taut_flashing() -> bool:
		return age < arm_delay and (arm_delay - age) <= 0.20

	func cancel() -> void:
		if cancelled:
			return
		cancelled = true
		if not is_queued_for_deletion():
			queue_free()

	func _owner_live() -> bool:
		if not is_instance_valid(owner_actor) or not owner_actor.is_inside_tree() or owner_actor.is_queued_for_deletion():
			return false
		if owner_actor.get("dying") == true:
			return false
		if owner_actor.has_method("world_residency_active") and not owner_actor.world_residency_active():
			return false
		if float(owner_actor.get("phase_pause")) > 0.0 or float(owner_actor.get("trip_timer")) > 0.0:
			return false
		return true

	func _is_reduced_flash() -> bool:
		if not is_inside_tree():
			return false
		var player := get_tree().get_first_node_in_group("player")
		return player != null and not bool(player.get_meta("accessibility", {}).get("flash_enabled", true))

	func _physics_process(delta: float) -> void:
		if cancelled or is_queued_for_deletion() or not _owner_live():
			cancel()
			return
		var target := get_tree().get_first_node_in_group("player") as CharacterBody2D
		if target != null and target.is_queued_for_deletion():
			target = null
		if target != null and (target.get("ui_input_locked") == true):
			return
		if not is_finite(delta) or delta <= 0.0:
			return
		age += delta
		if age >= duration:
			cancel()
			return
		if age >= arm_delay:
			if not armed_visual_applied:
				armed_visual_applied = true
				POLICY.place_danger(self, false)
			if target != null and not hit_player and not shared_wound_receipt[0]:
				var center := target.global_position - Vector2(0.0, 42.0)
				for strand: Dictionary in strands:
					var closest := Geometry2D.get_closest_point_to_segment(center, strand.a, strand.b)
					if center.distance_to(closest) <= hit_radius + 16.0:
						_apply_contact(target, closest)
						break
		queue_redraw()

	func hits_point(world_point: Vector2) -> bool:
		for strand: Dictionary in strands:
			var closest := Geometry2D.get_closest_point_to_segment(world_point, strand.a, strand.b)
			if world_point.distance_to(closest) <= hit_radius + 16.0:
				return true
		return false

	func _apply_contact(target: Node2D, contact_pos: Vector2) -> void:
		if shared_wound_receipt[0]:
			return
		hit_player = true
		shared_wound_receipt[0] = true
		var receipt := CONTACT.receive(target, damage, contact_pos, blockable)
		if receipt != CONTACT.Receipt.WOUND:
			shared_wound_receipt[0] = false
			if receipt == CONTACT.Receipt.REJECTED:
				hit_player = false

	func _draw() -> void:
		if strands.is_empty():
			return
		var reduced := _is_reduced_flash()
		if age < arm_delay:
			var progress := clampf(age / maxf(0.001, arm_delay), 0.0, 1.0)
			var taut := is_taut_flashing()
			var vib_amp := (1.0 - progress) * 2.8 if not taut else 0.0
			var alpha := lerpf(0.46, 0.88, progress)
			var wire_col := Color(0.90, 0.22, 0.34, alpha)
			if taut:
				wire_col = Color(0.98, 0.84, 0.68, 0.86) if reduced else Color(1.0, 0.96, 0.92, 0.95)
			for idx in strands.size():
				var strand: Dictionary = strands[idx]
				var a: Vector2 = strand.a - global_position
				var b: Vector2 = strand.b - global_position
				var mid := (a + b) * 0.5
				var normal := (b - a).normalized().orthogonal()
				var pluck := normal * (sin(age * 46.0 + float(idx) * 1.7) * vib_amp)
				draw_line(a, b, Color(0.42, 0.06, 0.14, alpha * 0.45), 5.0 if taut else 3.6, true)
				if absf(vib_amp) > 0.05:
					draw_polyline(PackedVector2Array([a, mid + pluck, b]), wire_col, 2.2, true)
				else:
					draw_line(a, b, wire_col, 3.0, true)
				draw_circle(a, 3.6, wire_col)
				draw_circle(b, 3.6, wire_col)
			return

		var active_elapsed := age - arm_delay
		var fade := clampf((duration - age) / 0.12, 0.0, 1.0)
		var snap_flash := clampf(1.0 - active_elapsed / 0.09, 0.0, 1.0) if not reduced else 0.0
		var glow_col := Color(0.86, 0.14, 0.28, 0.34 * fade)
		var slash_col := Color(0.96, 0.28, 0.38, 0.88 * fade)
		var edge_col := Color(1.0, 0.95, 0.88, (0.84 + 0.16 * snap_flash) * fade)
		for strand: Dictionary in strands:
			var a: Vector2 = strand.a - global_position
			var b: Vector2 = strand.b - global_position
			draw_line(a, b, glow_col, hit_radius * 1.5, true)
			draw_line(a, b, slash_col, 5.4, true)
			draw_line(a, b, edge_col, 2.0, true)
			draw_circle(a, 4.2, edge_col)
			draw_circle(b, 4.2, edge_col)


static func _is_probe_actor(target_actor: Node) -> bool:
	return target_actor == null or ("emissions" in target_actor)


static func _arena_live_mode_for(target_actor: Node2D) -> bool:
	if not is_instance_valid(target_actor) or not target_actor.is_inside_tree() or target_actor.is_queued_for_deletion():
		return false
	if _is_probe_actor(target_actor):
		return false
	if target_actor.get("dying") == true:
		return false
	if target_actor.has_method("world_residency_active") and not target_actor.world_residency_active():
		return false
	return target_actor.is_physics_processing() or bool(target_actor.get_meta("overhaul_arena_enabled", false))


static func ensure_attached(target_actor: Node2D) -> Node:
	if not is_instance_valid(target_actor) or not target_actor.is_inside_tree() or target_actor.is_queued_for_deletion():
		return null
	if _is_probe_actor(target_actor):
		return null
	var existing := target_actor.get_node_or_null(CONTROLLER_NAME)
	if existing != null:
		if existing.get("actor") == null and existing.has_method("setup"):
			existing.setup(target_actor)
		return existing
	var script_ref: GDScript = load("res://scripts/boss_overhaul_sunken_hammer_smith.gd")
	var ctrl: Node2D = script_ref.new()
	ctrl.name = CONTROLLER_NAME
	target_actor.add_child(ctrl)
	ctrl.setup(target_actor)
	return ctrl


static func compute_crosscut_heading(target_actor: Node2D) -> Vector2:
	var dir := -1.0 if int(target_actor.get("attack_direction")) < 0 else 1.0
	var aim_target: Vector2 = target_actor.get("attack_target")
	if aim_target.y < target_actor.global_position.y + AIRBORNE_AIM_DY_THRESHOLD:
		var origin := target_actor.global_position + Vector2(dir * 18.0, -22.0)
		var raw := aim_target - origin
		var dx := maxf(70.0, absf(raw.x)) * dir
		var dy := clampf(raw.y, -420.0, -56.0)
		return Vector2(dx, dy).normalized()
	return Vector2(dir, -0.02).normalized()


static func on_style_spawn(target_actor: Node2D, command: Dictionary, _warning: bool) -> void:
	if not _arena_live_mode_for(target_actor):
		return
	var ctrl := ensure_attached(target_actor)
	if ctrl == null:
		return
	var cid := String(command.get("id", ""))
	if int(target_actor.get("battle_phase")) >= 2 and cid in ["boss_shears_knots", "boss_shears_thread"]:
		if ctrl.has_method("spawn_cross_silk_web"):
			ctrl.spawn_cross_silk_web(command)


func setup(owner_actor: Node2D) -> void:
	actor = owner_actor
	set_physics_process(true)


func on_attack_started(command: Dictionary) -> void:
	if not _arena_live_mode_for(actor):
		return
	var cid := String(command.get("id", ""))
	if int(actor.get("battle_phase")) >= 2 and cid in ["boss_shears_knots", "boss_shears_thread"]:
		spawn_cross_silk_web(command)


func on_phase_changed(_new_phase: int) -> void:
	clear_hazards()


func on_hit_taken(_amount: int, _hit_direction: int) -> void:
	pass


func on_reset() -> void:
	last_web_serial = -1
	last_web_frame = -1
	clear_hazards()


func _exit_tree() -> void:
	clear_hazards()


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(actor) or not actor.is_inside_tree() or actor.is_queued_for_deletion():
		clear_hazards()
		return
	if actor.get("dying") == true or float(actor.get("phase_pause")) > 0.0 or float(actor.get("trip_timer")) > 0.0:
		clear_hazards()
		return
	if int(actor.get("hp")) == int(actor.get("max_hp")) and String(actor.get("state")) == "patrol" \
			and (actor.get("active_attack") as Dictionary).is_empty() \
			and (actor.get("owned_attack_effects") as Array).is_empty() \
			and (actor.get("cooldowns") as Dictionary).is_empty() \
			and not active_hazards.is_empty():
		clear_hazards()
	_prune_hazards()


func _resolve_floor_y(sample_x: float) -> float:
	if not is_instance_valid(actor):
		return 380.0
	var fallback_y := actor.global_position.y + float(actor.get("ground_clearance") if actor.get("ground_clearance") != null else 40.0)
	var host := LEVEL_HOST.of(actor)
	if is_instance_valid(host):
		var terrain: Node = host.get("chapter_terrain")
		if terrain != null and terrain.has_method("floor_height"):
			var sampled: float = terrain.floor_height(sample_x, fallback_y, 210.0)
			if is_finite(sampled):
				return sampled
	return fallback_y


func _arena_bounds(margin: float) -> Vector2:
	var min_x := float(actor.get("arena_min_x"))
	var max_x := float(actor.get("arena_max_x"))
	if is_finite(min_x) and is_finite(max_x) and min_x < max_x:
		var low := min_x + margin
		var high := max_x - margin
		if low <= high:
			return Vector2(low, high)
		var mid := (min_x + max_x) * 0.5
		return Vector2(mid, mid)
	var cx := actor.global_position.x
	return Vector2(cx - 320.0, cx + 320.0)


func spawn_cross_silk_web(_command: Dictionary) -> Node2D:
	if not _arena_live_mode_for(actor) or actor.get_parent() == null:
		return null
	var serial := int(actor.get("attack_execution_serial"))
	var frame := Engine.get_physics_frames()
	if serial > 0 and serial == last_web_serial:
		return null
	if serial <= 0 and frame == last_web_frame:
		return null
	last_web_serial = serial
	last_web_frame = frame

	var bounds := _arena_bounds(44.0)
	var anchor_low := minf(bounds.x + 115.0, (bounds.x + bounds.y) * 0.5)
	var anchor_high := maxf(bounds.y - 115.0, (bounds.x + bounds.y) * 0.5)
	var aim_target: Vector2 = actor.get("attack_target")
	var desired_x := lerpf(actor.global_position.x, aim_target.x, 0.65)
	var web_x := clampf(desired_x, anchor_low, anchor_high)
	var floor_y := _resolve_floor_y(web_x)
	var clamp_low := bounds.x
	var clamp_high := bounds.y

	var strands: Array[Dictionary] = [
		{
			"a": Vector2(clampf(web_x - 115.0, clamp_low, clamp_high), floor_y - 208.0),
			"b": Vector2(clampf(web_x + 88.0, clamp_low, clamp_high), floor_y - 8.0),
		},
		{
			"a": Vector2(clampf(web_x + 115.0, clamp_low, clamp_high), floor_y - 208.0),
			"b": Vector2(clampf(web_x - 88.0, clamp_low, clamp_high), floor_y - 8.0),
		},
		{
			"a": Vector2(clampf(web_x - 135.0, clamp_low, clamp_high), floor_y - 116.0),
			"b": Vector2(clampf(web_x + 135.0, clamp_low, clamp_high), floor_y - 156.0),
		},
		{
			"a": Vector2(clampf(web_x - 135.0, clamp_low, clamp_high), floor_y - 156.0),
			"b": Vector2(clampf(web_x + 135.0, clamp_low, clamp_high), floor_y - 116.0),
		},
	]

	var web := CrimsonCrossSilkWeb.new()
	web.name = "CrimsonCrossSilkWeb"
	web.owner_actor = actor
	web.position = Vector2(web_x, floor_y - 118.0)
	web.strands = strands
	web.arm_delay = WEB_WARNING_SECONDS
	web.duration = WEB_WARNING_SECONDS + WEB_ACTIVE_SECONDS
	web.hit_radius = WEB_HIT_RADIUS
	web.damage = 1
	web.blockable = false
	actor.get_parent().add_child(web)
	_prune_hazards()
	active_hazards.append(web)
	return web


func _prune_hazards() -> void:
	for i in range(active_hazards.size() - 1, -1, -1):
		var h := active_hazards[i]
		if not is_instance_valid(h) or h.is_queued_for_deletion():
			active_hazards.remove_at(i)


func clear_hazards() -> void:
	for h in active_hazards:
		if is_instance_valid(h) and not h.is_queued_for_deletion():
			if h.has_method("cancel"):
				h.cancel()
			else:
				h.queue_free()
	active_hazards.clear()
