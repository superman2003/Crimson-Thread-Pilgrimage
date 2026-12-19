extends Node2D
## Ch1 Boss Overhaul — Moss Bell Matriarch (rust_crown_guardian):
## 1. Links the 3 Boss-hall canopy pogo_bells (or mounts fallback canopy bells in standalone arenas).
## 2. Upgrades Phase 2 boss_moss_stamp to double-layer ground pulses while preserving Phase 1 / unit probe wave counts.
## 3. Resonates the 3 bronze canopy bells on stamp impact to drop 0.65s-warned vertical spore light pillars with safe floor gaps.

const CONTROLLER_NAME := "BossOverhaulController"
const POGO_BELL := preload("res://scripts/pogo_bell.gd")
const DAMAGE_CONTACT := preload("res://scripts/damage_contact.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const VISUAL_POLICY := preload("res://scripts/combat_visual_policy.gd")

const SPORE_SHAFT_WARNING := 0.65
const SPORE_SHAFT_ACTIVE := 0.36
const SPORE_SHAFT_HALF_WIDTH := 28.0

var actor: Node2D = null
var active_hazards: Array[Node2D] = []
var fallback_bells: Array[Node2D] = []
var last_stamp_serial: int = -1
var last_stamp_frame: int = -1


class CanopySporeShafts extends Node2D:
	var effect_kind := "column"
	const CONTACT := preload("res://scripts/damage_contact.gd")
	const POLICY := preload("res://scripts/combat_visual_policy.gd")

	var owner_actor: Node2D = null
	var columns: Array[Dictionary] = []
	var arm_delay: float = SPORE_SHAFT_WARNING
	var duration: float = SPORE_SHAFT_WARNING + SPORE_SHAFT_ACTIVE
	var half_width: float = SPORE_SHAFT_HALF_WIDTH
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
				for col: Dictionary in columns:
					if _column_hits(col, center):
						_apply_contact(target, Vector2(float(col.x), center.y))
						break
		queue_redraw()

	func _column_hits(col: Dictionary, center: Vector2) -> bool:
		var cx := float(col.get("x", 0.0))
		var top_y := float(col.get("top_y", 0.0))
		var bottom_y := float(col.get("bottom_y", 0.0))
		return absf(center.x - cx) <= half_width and center.y >= top_y and center.y <= bottom_y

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

	func _draw_bell_crown_halo(x: float, top_y: float, span: float, alpha: float, bronze: Color, gold: Color, reduced: bool) -> void:
		var crown := PackedVector2Array([
			Vector2(x - span * 0.78, top_y - 5.0),
			Vector2(x - span * 0.42, top_y - 10.0),
			Vector2(x, top_y - 13.0),
			Vector2(x + span * 0.42, top_y - 10.0),
			Vector2(x + span * 0.78, top_y - 5.0),
			Vector2(x + span * 0.96, top_y + 4.0),
			Vector2(x - span * 0.96, top_y + 4.0),
		])
		draw_colored_polygon(crown, Color(bronze.r, bronze.g, bronze.b, alpha * 0.62))
		var rim := PackedVector2Array([crown[0], crown[1], crown[2], crown[3], crown[4], crown[5], crown[6], crown[0]])
		draw_polyline(rim, Color(gold.r, gold.g, gold.b, alpha * 0.9), 1.5)
		var ring_count := 1 if reduced else 2
		for r_idx in ring_count:
			var rad := span * (0.68 + float(r_idx) * 0.34)
			var ring_a := alpha * (0.62 - float(r_idx) * 0.24)
			draw_arc(Vector2(x, top_y + 1.0), rad, 0.14 * PI, 0.86 * PI, 14, Color(gold.r, gold.g, gold.b, ring_a), 1.4)

	func _draw_floor_bracket(x: float, bottom_y: float, progress: float, guide_col: Color, bronze_col: Color) -> void:
		var lx := x - half_width
		var rx := x + half_width
		var step_w := 8.0
		draw_polyline(PackedVector2Array([
			Vector2(lx - 4.0, bottom_y - 9.0),
			Vector2(lx, bottom_y - 9.0),
			Vector2(lx, bottom_y - 1.0),
			Vector2(lx + step_w, bottom_y - 1.0),
		]), guide_col, 2.0)
		draw_polyline(PackedVector2Array([
			Vector2(rx + 4.0, bottom_y - 9.0),
			Vector2(rx, bottom_y - 9.0),
			Vector2(rx, bottom_y - 1.0),
			Vector2(rx - step_w, bottom_y - 1.0),
		]), guide_col, 2.0)
		var bracket_rx := lerpf(half_width * 0.96, half_width * 0.32, progress)
		draw_line(Vector2(x - bracket_rx, bottom_y - 3.0), Vector2(x + bracket_rx, bottom_y - 3.0), guide_col, 2.0)
		draw_line(Vector2(lx - 10.0, bottom_y - 1.0), Vector2(lx - 4.0, bottom_y - 1.0), bronze_col, 1.4)
		draw_line(Vector2(rx + 4.0, bottom_y - 1.0), Vector2(rx + 10.0, bottom_y - 1.0), bronze_col, 1.4)

	func _draw_floor_calyx(x: float, bottom_y: float, fade: float, moss_col: Color, gold_col: Color, ivory_col: Color) -> void:
		var outer_w := half_width * 1.16
		var inner_w := half_width * 0.68
		var calyx := PackedVector2Array([
			Vector2(x - outer_w, bottom_y - 1.0),
			Vector2(x - inner_w, bottom_y - 12.0),
			Vector2(x - half_width * 0.24, bottom_y - 7.0),
			Vector2(x, bottom_y - 16.0),
			Vector2(x + half_width * 0.24, bottom_y - 7.0),
			Vector2(x + inner_w, bottom_y - 12.0),
			Vector2(x + outer_w, bottom_y - 1.0),
		])
		draw_colored_polygon(calyx, Color(moss_col.r, moss_col.g, moss_col.b, 0.56 * fade))
		draw_polyline(calyx, Color(gold_col.r, gold_col.g, gold_col.b, 0.88 * fade), 1.6)
		var core_cup := PackedVector2Array([
			Vector2(x - inner_w * 0.72, bottom_y - 1.0),
			Vector2(x - half_width * 0.22, bottom_y - 8.5),
			Vector2(x + half_width * 0.22, bottom_y - 8.5),
			Vector2(x + inner_w * 0.72, bottom_y - 1.0),
		])
		draw_colored_polygon(core_cup, Color(ivory_col.r, ivory_col.g, ivory_col.b, 0.64 * fade))

	func _draw() -> void:
		if columns.is_empty():
			return
		var reduced := _is_reduced_flash()
		var bronze := Color(0.46, 0.39, 0.22, 1.0)
		if age < arm_delay:
			var progress := clampf(age / maxf(0.001, arm_delay), 0.0, 1.0)
			var critical := (arm_delay - age) <= 0.16
			var pulse := 0.44 + (0.14 if reduced else 0.26) * (0.5 + 0.5 * sin(age * (12.0 if reduced else 20.0)))
			if critical and not reduced:
				pulse = 0.86
			var guide_col := Color(0.98, 0.90, 0.62, pulse) if critical else Color(0.84, 0.78, 0.46, pulse * 0.86)
			var veil_col := Color(0.54, 0.72, 0.42, pulse * 0.18)
			var flute_col := Color(0.86, 0.80, 0.46, pulse * 0.14)
			var safe_tick := Color(0.62, 0.76, 0.52, pulse * 0.58)
			for idx in columns.size():
				var col: Dictionary = columns[idx]
				var x := float(col.x) - global_position.x
				var top_y := float(col.top_y) - global_position.y
				var bottom_y := float(col.bottom_y) - global_position.y
				var current_w := lerpf(half_width * 0.42, half_width, progress)
				var veil := PackedVector2Array([
					Vector2(x - current_w * 0.76, top_y + 2.0),
					Vector2(x + current_w * 0.76, top_y + 2.0),
					Vector2(x + current_w, bottom_y - 2.0),
					Vector2(x - current_w, bottom_y - 2.0),
				])
				draw_colored_polygon(veil, veil_col)
				draw_rect(Rect2(x - current_w * 0.34, top_y + 4.0, current_w * 0.68, bottom_y - top_y - 6.0), flute_col, true)
				draw_line(Vector2(x - half_width, top_y + 5.0), Vector2(x - half_width, bottom_y - 9.0), Color(guide_col, guide_col.a * 0.58), 1.3)
				draw_line(Vector2(x + half_width, top_y + 5.0), Vector2(x + half_width, bottom_y - 9.0), Color(guide_col, guide_col.a * 0.58), 1.3)
				var thread_pts := PackedVector2Array()
				for step in 7:
					var st := float(step) / 6.0
					var sway := sin(st * PI * 2.0 + age * (5.0 if reduced else 11.0) + float(idx)) * (half_width * 0.14 * (1.0 - progress * 0.5))
					thread_pts.append(Vector2(x + sway, lerpf(top_y + 4.0, bottom_y - 4.0, st)))
				draw_polyline(thread_pts, guide_col, 1.9 if critical else 1.4)
				_draw_bell_crown_halo(x, top_y, lerpf(half_width * 0.78, half_width * 1.05, progress), pulse, bronze, guide_col, reduced)
				_draw_floor_bracket(x, bottom_y, progress, guide_col, safe_tick)
			return
		_draw_active_shafts(reduced, bronze)

	func _draw_active_shafts(reduced: bool, bronze: Color) -> void:
		var active_elapsed := age - arm_delay
		var fade := clampf((duration - age) / 0.14, 0.0, 1.0)
		var flash := clampf(1.0 - active_elapsed / 0.10, 0.0, 1.0) if not reduced else 0.0
		var outer_col := Color(0.46, 0.68, 0.36, 0.36 * fade)
		var flute_col := Color(0.76, 0.78, 0.40, 0.56 * fade)
		var gold_col := Color(0.94, 0.88, 0.54, 0.84 * fade)
		var core_col := Color(1.0, 0.97, 0.84, (0.82 + 0.18 * flash) * fade)
		var thread_col := Color(0.98, 0.90, 0.62, (0.72 if reduced else 0.92) * fade)
		for idx in columns.size():
			var col: Dictionary = columns[idx]
			var x := float(col.x) - global_position.x
			var top_y := float(col.top_y) - global_position.y
			var bottom_y := float(col.bottom_y) - global_position.y
			var outer_curtain := PackedVector2Array([
				Vector2(x - half_width * 0.84, top_y + 2.0),
				Vector2(x + half_width * 0.84, top_y + 2.0),
				Vector2(x + half_width * 1.04, bottom_y - 2.0),
				Vector2(x - half_width * 1.04, bottom_y - 2.0),
			])
			draw_colored_polygon(outer_curtain, outer_col)
			for flute_sign: float in [-1.0, 1.0]:
				var fx: float = x + flute_sign * half_width * 0.50
				var flute_poly := PackedVector2Array([
					Vector2(fx - half_width * 0.18, top_y + 4.0),
					Vector2(fx + half_width * 0.18, top_y + 4.0),
					Vector2(fx + half_width * 0.24, bottom_y - 4.0),
					Vector2(fx - half_width * 0.24, bottom_y - 4.0),
				])
				draw_colored_polygon(flute_poly, flute_col)
			var core_ribbon := PackedVector2Array([
				Vector2(x - half_width * 0.22, top_y + 2.0),
				Vector2(x + half_width * 0.22, top_y + 2.0),
				Vector2(x + half_width * 0.30, bottom_y - 4.0),
				Vector2(x - half_width * 0.30, bottom_y - 4.0),
			])
			draw_colored_polygon(core_ribbon, core_col)
			for strand in 2:
				var phase_off := float(strand) * PI + float(idx) * 0.9
				var filament := PackedVector2Array()
				for step in 9:
					var st := float(step) / 8.0
					var amp := half_width * (0.28 + 0.14 * st)
					var sx := x + sin(st * PI * 3.0 - active_elapsed * (7.0 if reduced else 13.0) + phase_off) * amp
					filament.append(Vector2(sx, lerpf(top_y + 6.0, bottom_y - 6.0, st)))
				draw_polyline(filament, thread_col, 1.6)
			_draw_bell_crown_halo(x, top_y, half_width * (1.14 + 0.08 * flash), fade, bronze, gold_col, reduced)
			_draw_floor_calyx(x, bottom_y, fade, outer_col, gold_col, core_col)
			for mote in 4:
				var ratio := fmod(active_elapsed * 2.6 + float(mote) * 0.25 + float(idx) * 0.17, 1.0)
				var my := lerpf(top_y + 10.0, bottom_y - 10.0, ratio)
				var mx := x + sin(ratio * TAU + float(mote + idx)) * (half_width * 0.44)
				var dm := 3.6 if not reduced else 2.8
				var petal := PackedVector2Array([
					Vector2(mx, my - dm * 1.25),
					Vector2(mx + dm * 0.72, my),
					Vector2(mx, my + dm * 1.25),
					Vector2(mx - dm * 0.72, my),
				])
				draw_colored_polygon(petal, Color(0.99, 0.95, 0.74, 0.86 * fade))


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
	var script_ref: GDScript = load("res://scripts/boss_overhaul_rust_crown_guardian.gd")
	var ctrl: Node2D = script_ref.new()
	ctrl.name = CONTROLLER_NAME
	target_actor.add_child(ctrl)
	ctrl.setup(target_actor)
	return ctrl


static func on_style_spawn(target_actor: Node2D, _command: Dictionary, _warning: bool) -> void:
	if _arena_live_mode_for(target_actor):
		ensure_attached(target_actor)


static func spawn_canopy_pulses(target_actor: Node2D, command: Dictionary) -> bool:
	var live_arena := _arena_live_mode_for(target_actor)
	var base_count := int(command.get("shot_count", 2))
	var wave_count := 4 if (live_arena and int(target_actor.get("battle_phase")) >= 2) else base_count
	var wave_receipt: Array[bool] = [false]
	var base_speed := float(command.get("projectile_speed", 180.0))
	var speed_step := float(command.get("speed_step", 45.0 if wave_count > 2 else 0.0))
	for i in wave_count:
		var side: int = -1 if i % 2 == 0 else 1
		var layer := floori(float(i) / 2.0)
		var speed := base_speed + float(layer) * speed_step
		var wave: Node2D = target_actor._effect("wave", target_actor.global_position + Vector2(0.0, 24.0), Vector2(side * speed, 0.0), command, float(layer) * 0.24, 2.5)
		if wave != null and wave_count > 2:
			wave.shared_wound_receipt = wave_receipt
	if live_arena:
		var ctrl := ensure_attached(target_actor)
		if ctrl != null and ctrl.has_method("trigger_canopy_bell_resonance"):
			ctrl.trigger_canopy_bell_resonance(command)
	return true


func setup(owner_actor: Node2D) -> void:
	actor = owner_actor
	set_physics_process(true)
	if _arena_live_mode_for(actor):
		get_arena_bells()


func on_attack_started(command: Dictionary) -> void:
	if _arena_live_mode_for(actor):
		get_arena_bells()
	if String(command.get("id", "")) == "boss_moss_stamp":
		pass


func on_phase_changed(_new_phase: int) -> void:
	clear_hazards()


func on_hit_taken(_amount: int, _hit_direction: int) -> void:
	pass


func on_reset() -> void:
	last_stamp_serial = -1
	last_stamp_frame = -1
	clear_hazards()
	clear_fallback_bells()


func _exit_tree() -> void:
	clear_hazards()
	clear_fallback_bells()


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(actor) or not actor.is_inside_tree() or actor.is_queued_for_deletion():
		clear_hazards()
		clear_fallback_bells()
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
		return 400.0
	var fallback_y := actor.global_position.y + float(actor.get("ground_clearance") if actor.get("ground_clearance") != null else 40.0)
	var host := LEVEL_HOST.of(actor)
	if is_instance_valid(host):
		var terrain: Node = host.get("chapter_terrain")
		if terrain != null and terrain.has_method("floor_height"):
			var sampled: float = terrain.floor_height(sample_x, fallback_y, 210.0)
			if is_finite(sampled):
				return sampled
	return fallback_y


func _arena_span() -> Vector2:
	var min_x := float(actor.get("arena_min_x"))
	var max_x := float(actor.get("arena_max_x"))
	if is_finite(min_x) and is_finite(max_x) and min_x < max_x:
		return Vector2(min_x, max_x)
	var cx := actor.global_position.x
	return Vector2(cx - 320.0, cx + 320.0)


func get_arena_bells() -> Array[Node2D]:
	var result: Array[Node2D] = []
	if not is_instance_valid(actor) or not actor.is_inside_tree():
		return result
	var span := _arena_span()
	var floor_y := _resolve_floor_y((span.x + span.y) * 0.5)
	var host := LEVEL_HOST.of(actor)
	for node in actor.get_tree().get_nodes_in_group(POGO_BELL.GROUP):
		if not is_instance_valid(node) or not (node is Node2D) or node.is_queued_for_deletion():
			continue
		var bell := node as Node2D
		if is_instance_valid(host) and LEVEL_HOST.of(bell) != host:
			continue
		if bell.global_position.x >= span.x - 48.0 and bell.global_position.x <= span.y + 48.0 and bell.global_position.y < floor_y - 60.0:
			result.append(bell)
	if result.is_empty() and _arena_live_mode_for(actor):
		if not is_instance_valid(host) or LEVEL_HOST.find(host, "PogoBells") == null:
			_ensure_fallback_bells(span, floor_y)
			for bell in fallback_bells:
				if is_instance_valid(bell) and not bell.is_queued_for_deletion():
					result.append(bell)
	result.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.global_position.x < b.global_position.x)
	return result


func _ensure_fallback_bells(span: Vector2, floor_y: float) -> void:
	for index in range(fallback_bells.size() - 1, -1, -1):
		if not is_instance_valid(fallback_bells[index]) or fallback_bells[index].is_queued_for_deletion():
			fallback_bells.remove_at(index)
	if not fallback_bells.is_empty() or actor.get_parent() == null:
		return
	var center_x := (span.x + span.y) * 0.5
	var spacing := minf(180.0, maxf(110.0, (span.y - span.x - 160.0) * 0.5))
	var bell_y := floor_y - 144.0
	var xs := [center_x - spacing, center_x, center_x + spacing]
	for idx in xs.size():
		var bell: Node2D = POGO_BELL.new()
		bell.name = "BossCanopyBell_%d" % idx
		bell.bell_id = bell.name
		bell.kind = "bell_clapper"
		bell.position = Vector2(xs[idx], bell_y)
		bell.z_index = 2
		bell.chain_length = 96.0
		bell.anchored_to_ceiling = true
		actor.get_parent().add_child(bell)
		fallback_bells.append(bell)


static func resonate_bell(bell: Node2D, source_x: float) -> void:
	if not is_instance_valid(bell) or bell.is_queued_for_deletion():
		return
	var dir := signf(bell.global_position.x - source_x)
	if is_zero_approx(dir):
		dir = 1.0
	bell.set("strike_dir_x", dir)
	bell.set("sway_velocity", clampf(float(bell.get("sway_velocity")) + dir * 6.4, -11.0, 11.0))
	bell.set("sway_angle", clampf(float(bell.get("sway_angle")) + dir * 0.13, -0.58, 0.58))
	bell.set("rebound_y", 5.5)
	bell.set("ring_timer", POGO_BELL.RING_DURATION)
	bell.set_process(true)
	bell.queue_redraw()


func trigger_canopy_bell_resonance(_command: Dictionary) -> Node2D:
	if not _arena_live_mode_for(actor) or actor.get_parent() == null:
		return null
	var serial := int(actor.get("attack_execution_serial"))
	var frame := Engine.get_physics_frames()
	if serial > 0 and serial == last_stamp_serial:
		return null
	if serial <= 0 and frame == last_stamp_frame:
		return null
	last_stamp_serial = serial
	last_stamp_frame = frame

	var bells := get_arena_bells()
	if bells.is_empty():
		return null
	var cols: Array[Dictionary] = []
	for bell: Node2D in bells:
		resonate_bell(bell, actor.global_position.x)
		var bx := bell.global_position.x
		var floor_y := _resolve_floor_y(bx)
		cols.append({
			"x": bx,
			"top_y": bell.global_position.y + 14.0,
			"bottom_y": floor_y - 4.0,
		})
	var shafts := CanopySporeShafts.new()
	shafts.name = "CanopySporeShafts"
	shafts.owner_actor = actor
	shafts.position = Vector2(actor.global_position.x, actor.global_position.y)
	shafts.columns = cols
	shafts.arm_delay = SPORE_SHAFT_WARNING
	shafts.duration = SPORE_SHAFT_WARNING + SPORE_SHAFT_ACTIVE
	shafts.damage = 1
	shafts.blockable = false
	actor.get_parent().add_child(shafts)
	_prune_hazards()
	active_hazards.append(shafts)
	return shafts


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


func clear_fallback_bells() -> void:
	for bell in fallback_bells:
		if is_instance_valid(bell) and not bell.is_queued_for_deletion():
			bell.queue_free()
	fallback_bells.clear()
