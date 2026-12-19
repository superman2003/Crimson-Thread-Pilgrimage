extends Node
## R7-4 Ch4 Overhaul: Broken-String Bishop / Copperroot Gardener (broken_string_gardener).
## Spawns intermittent pulsing Thorny Mother-Roots in Phase 2 with a 0.75s warning,
## partitioning the greenhouse dome arena so the player crosses via the 110px side
## flower-stand trellises, double-jump, or downslash pogo while keeping STAND=260 clear.

const CONTACT_ART := preload("res://scripts/player_contact_art.gd")
const DAMAGE_CONTACT := preload("res://scripts/damage_contact.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const VISUAL_POLICY := preload("res://scripts/combat_visual_policy.gd")

const BOSS_KIND := "broken_string_gardener"
const CONTROLLER_NAME := "BossOverhaulController"
const MONITOR_NAME := "BrokenStringGardenerOverhaulMonitor"
const WARNING_SECONDS := 0.75
const ACTIVE_SECONDS := 1.65
const RETRACT_SECONDS := 0.24
const PULSE_INTERVAL := 5.4
const STAND_OFFSET := 260.0
const MIN_STAND_CLEARANCE := 115.0
const ARENA_MARGIN := 88.0

var actor: Node2D
var _observed_phase := 1
var _observed_attack_serial := -1
var _pulse_cooldown := 0.0
var _pulse_index := 0
var _pending_phase_opening_root := false
var _mother_roots: Array[Node2D] = []
var mother_root_pulse_count := 0


static func ensure_attached(candidate: Node) -> Node:
	if candidate == null or not is_instance_valid(candidate) or candidate.is_queued_for_deletion():
		return null
	if (candidate.get("is_boss") != true) or String(candidate.get("kind") if candidate.get("kind") != null else "") != BOSS_KIND:
		return null
	var existing := candidate.get_node_or_null(CONTROLLER_NAME)
	if existing != null and is_instance_valid(existing) and not existing.is_queued_for_deletion():
		if existing.has_method("setup") and existing.get("actor") == null:
			existing.setup(candidate)
		return existing
	var script_res: GDScript = load("res://scripts/boss_overhaul_broken_string_gardener.gd")
	var controller: Node = script_res.new()
	controller.name = CONTROLLER_NAME
	candidate.add_child(controller)
	controller.setup(candidate)
	return controller


static func install_scene_monitor(tree: SceneTree) -> Node:
	if tree == null or tree.root == null:
		return null
	var existing := tree.root.get_node_or_null(MONITOR_NAME)
	if existing != null and is_instance_valid(existing) and not existing.is_queued_for_deletion():
		existing._scan_existing()
		return existing
	var monitor := SceneMonitor.new()
	monitor.name = MONITOR_NAME
	tree.root.add_child(monitor)
	monitor._scan_existing()
	return monitor


static func notify_style_spawn(owner_actor: Node, command: Dictionary, warning: bool) -> void:
	if owner_actor == null or not is_instance_valid(owner_actor) or not owner_actor.is_inside_tree():
		return
	if (owner_actor.get("is_boss") != true) or String(owner_actor.get("kind") if owner_actor.get("kind") != null else "") != BOSS_KIND:
		return
	var forced := bool(owner_actor.get_meta("force_boss_overhaul", false))
	if not forced:
		if not owner_actor.is_physics_processing():
			return
		var cmds: Variant = owner_actor.get("ai_commands")
		if not (cmds is Array) or (cmds as Array).is_empty():
			return
	var ctrl := ensure_attached(owner_actor)
	if ctrl != null and ctrl.has_method("_on_style_spawn"):
		ctrl._on_style_spawn(command, warning)


func setup(owner_actor: Node) -> void:
	set_meta("_overhaul_setup_done", true)
	actor = owner_actor as Node2D
	if actor == null:
		return
	_observed_phase = maxi(1, int(actor.get("battle_phase")))
	_observed_attack_serial = int(actor.get("attack_execution_serial"))
	if _observed_phase >= 2:
		_pending_phase_opening_root = true
	set_physics_process(true)


func on_attack_started(_command: Dictionary = {}) -> void:
	if actor == null or not is_instance_valid(actor):
		return
	_observed_attack_serial = int(actor.get("attack_execution_serial"))
	if int(actor.get("battle_phase")) >= 2 and _is_live_arena() and _pulse_cooldown <= 0.0 and float(actor.get("phase_pause")) <= 0.0:
		spawn_mother_root_pulse()


func on_phase_changed(new_phase: int = 2) -> void:
	_observed_phase = new_phase
	if new_phase >= 2:
		_pending_phase_opening_root = true
		_pulse_cooldown = 0.0
	else:
		_cleanup_roots()


func on_hit_taken(_amount: int = 1, _hit_direction: int = 0) -> void:
	pass


func on_reset() -> void:
	_observed_phase = 1
	_observed_attack_serial = int(actor.get("attack_execution_serial")) if actor != null and is_instance_valid(actor) else -1
	_pulse_cooldown = 0.0
	_pulse_index = 0
	_pending_phase_opening_root = false
	_cleanup_roots()


func _on_style_spawn(_command: Dictionary, _warning: bool) -> void:
	if actor == null or not is_instance_valid(actor):
		return
	if int(actor.get("battle_phase")) >= 2 and _is_live_arena() and _pulse_cooldown <= 0.0 and float(actor.get("phase_pause")) <= 0.0:
		spawn_mother_root_pulse()


func _exit_tree() -> void:
	_cleanup_roots()


func _physics_process(delta: float) -> void:
	if actor == null or not is_instance_valid(actor) or not actor.is_inside_tree():
		_cleanup_roots()
		return
	if (actor.get("dying") == true) or actor.is_queued_for_deletion():
		_cleanup_roots()
		return
	if actor.has_method("world_residency_active") and not actor.world_residency_active():
		return
	var player := get_tree().get_first_node_in_group("player")
	if player != null and (player.get("ui_input_locked") == true):
		return

	var current_phase := int(actor.get("battle_phase"))
	if current_phase == 1 and _observed_phase > 1:
		on_reset()
		return
	if current_phase != _observed_phase:
		on_phase_changed(current_phase)

	var raw_stagger: Variant = actor.get("boss_stagger_timer")
	if (raw_stagger is float or raw_stagger is int) and float(raw_stagger) > 0.0:
		_cleanup_roots()
		return
	if float(actor.get("phase_pause")) > 0.0:
		return

	var serial := int(actor.get("attack_execution_serial"))
	if serial != _observed_attack_serial:
		var active_cmd: Variant = actor.get("active_attack")
		on_attack_started(active_cmd if active_cmd is Dictionary else {})

	if _pulse_cooldown > 0.0:
		_pulse_cooldown = maxf(0.0, _pulse_cooldown - maxf(0.0, delta))

	if current_phase >= 2 and _is_live_arena():
		if _pending_phase_opening_root and _pulse_cooldown <= 0.0:
			_pending_phase_opening_root = false
			spawn_mother_root_pulse()
		elif _pulse_cooldown <= 0.0 and get_active_mother_root_count() == 0:
			spawn_mother_root_pulse()

	_prune_roots()


func _is_live_arena() -> bool:
	if actor == null or not is_instance_valid(actor) or not actor.is_inside_tree():
		return false
	if bool(actor.get_meta("force_boss_overhaul", false)):
		return true
	if not actor.is_physics_processing():
		return false
	var cmds: Variant = actor.get("ai_commands")
	if not (cmds is Array) or (cmds as Array).is_empty():
		return false
	var min_x := float(actor.get("arena_min_x"))
	var max_x := float(actor.get("arena_max_x"))
	return is_finite(min_x) and is_finite(max_x) and (max_x - min_x) >= 320.0


func spawn_mother_root_pulse() -> Node2D:
	if actor == null or not is_instance_valid(actor) or actor.get_parent() == null:
		return null
	_prune_roots()
	var root_x := _select_partition_x()
	var floor_y := _resolve_floor_y(root_x, actor.global_position.y + 40.0)
	var mother_root := ThornyMotherRoot.new()
	mother_root.name = "ThornyMotherRoot_%d" % mother_root_pulse_count
	mother_root.owner_actor = actor
	mother_root.arm_delay = WARNING_SECONDS
	mother_root.active_life = ACTIVE_SECONDS
	mother_root.retract_life = RETRACT_SECONDS
	mother_root.reduced_flash = CONTACT_ART.reduced_for(get_tree())
	mother_root.position = Vector2(root_x, floor_y)
	VISUAL_POLICY.place_danger(mother_root, true)
	actor.get_parent().add_child(mother_root)
	_mother_roots.append(mother_root)
	_pulse_index += 1
	_pulse_cooldown = PULSE_INTERVAL
	mother_root_pulse_count += 1
	return mother_root


func _select_partition_x() -> float:
	var min_x := float(actor.get("arena_min_x"))
	var max_x := float(actor.get("arena_max_x"))
	if not (is_finite(min_x) and is_finite(max_x)) or max_x <= min_x:
		return actor.global_position.x - 120.0
	var low := min_x + ARENA_MARGIN
	var high := max_x - ARENA_MARGIN
	if low > high:
		var mid_fallback := (min_x + max_x) * 0.5
		return mid_fallback
	var mid_x := (min_x + max_x) * 0.5
	var home_x := float(actor.get("spawn_position").x) if actor.get("spawn_position") is Vector2 and float(actor.get("spawn_position").x) != 0.0 else actor.global_position.x
	var front := -1.0 if mid_x < home_x else 1.0
	var stand_x := home_x + front * STAND_OFFSET
	var desired := mid_x + (-14.0 if (_pulse_index % 2 == 0) else 26.0)
	desired = clampf(desired, low, high)
	if absf(desired - stand_x) < MIN_STAND_CLEARANCE:
		var shift_away := stand_x - front * MIN_STAND_CLEARANCE
		desired = clampf(shift_away, low, high)
	return desired


func _resolve_floor_y(world_x: float, fallback_y: float) -> float:
	var host := LEVEL_HOST.of(actor)
	if host != null:
		var terrain: Node = host.get("chapter_terrain")
		if terrain != null and terrain.has_method("floor_height"):
			var sampled: float = terrain.floor_height(world_x, fallback_y, 210.0)
			if is_finite(sampled):
				return sampled
	return fallback_y


func get_active_mother_root_count() -> int:
	_prune_roots()
	return _mother_roots.size()


func _prune_roots() -> void:
	for i in range(_mother_roots.size() - 1, -1, -1):
		if not is_instance_valid(_mother_roots[i]) or _mother_roots[i].is_queued_for_deletion():
			_mother_roots.remove_at(i)


func _cleanup_roots() -> void:
	for root_node in _mother_roots:
		if is_instance_valid(root_node) and not root_node.is_queued_for_deletion():
			if root_node.is_inside_tree():
				if root_node.has_method("cancel"):
					root_node.cancel()
				else:
					root_node.queue_free()
			elif root_node.get_parent() == null:
				root_node.free()
	_mother_roots.clear()


class SceneMonitor extends Node:
	func _ready() -> void:
		get_tree().node_added.connect(_on_node_added)

	func _exit_tree() -> void:
		if get_tree() != null and get_tree().node_added.is_connected(_on_node_added):
			get_tree().node_added.disconnect(_on_node_added)

	func _scan_existing() -> void:
		if get_tree() == null:
			return
		for node in get_tree().get_nodes_in_group("enemy"):
			_try_attach(node)

	func _on_node_added(node: Node) -> void:
		if node is Area2D:
			call_deferred("_try_attach", node)

	func _try_attach(node: Node) -> void:
		if node == null or not is_instance_valid(node) or not node.is_inside_tree():
			return
		if (node.get("is_boss") == true) and String(node.get("kind") if node.get("kind") != null else "") == BOSS_KIND:
			load("res://scripts/boss_overhaul_broken_string_gardener.gd").ensure_attached(node)


class ThornyMotherRoot extends Node2D:
	var effect_kind := "root"
	const HALF_WIDTH := 24.0
	const ROOT_HEIGHT := 92.0
	var owner_actor: Node2D
	var arm_delay := 0.75
	var active_life := 1.65
	var retract_life := 0.24
	var age := 0.0
	var cancelled := false
	var hit_player := false
	var reduced_flash := false
	var pogo_bounce_count := 0
	var shared_wound_receipt: Array[bool] = [false]
	var _armed_visual := false
	var _pogo_grace := 0.0

	func _ready() -> void:
		add_to_group("hostile_attack")
		add_to_group("pogo_bell")
		add_to_group("thorny_mother_root")
		set_meta("blockable", true)
		queue_redraw()

	func is_armed() -> bool:
		return not cancelled and age >= arm_delay and age < arm_delay + active_life

	func get_pogo_surface_rect() -> Rect2:
		if not is_armed():
			return Rect2()
		return Rect2(global_position + Vector2(-30.0, -ROOT_HEIGHT - 8.0), Vector2(60.0, 44.0))

	func on_pogo_struck(_player: Node, contact: Vector2) -> void:
		pogo_bounce_count += 1
		_pogo_grace = 0.26
		if owner_actor != null and is_instance_valid(owner_actor) and owner_actor.get_parent() != null:
			var burst := MotherRootSporeBurst.new()
			burst.name = "MotherRootPogoSparks"
			burst.reduced_flash = reduced_flash
			if VISUAL_POLICY.attach_secondary(owner_actor.get_parent(), burst, &"environment", owner_actor):
				burst.global_position = contact
		if owner_actor != null and is_instance_valid(owner_actor) and owner_actor.has_method("_play_combat_material"):
			owner_actor._play_combat_material("impact", -9.0)

	func cancel() -> void:
		if cancelled:
			return
		cancelled = true
		visible = false
		if not is_queued_for_deletion():
			queue_free()

	func _physics_process(delta: float) -> void:
		if cancelled or is_queued_for_deletion():
			return
		if owner_actor == null or not is_instance_valid(owner_actor) or not owner_actor.is_inside_tree() or (owner_actor.get("dying") == true):
			cancel()
			return
		var target := get_tree().get_first_node_in_group("player") as CharacterBody2D
		if target != null and (target.get("ui_input_locked") == true):
			return
		if not is_finite(delta) or delta <= 0.0:
			return
		if _pogo_grace > 0.0:
			_pogo_grace = maxf(0.0, _pogo_grace - delta)
		age += delta
		var total_life := arm_delay + active_life + retract_life
		if age >= total_life:
			cancel()
			return
		if age < arm_delay:
			queue_redraw()
			return
		if not _armed_visual:
			_armed_visual = true
			VISUAL_POLICY.place_danger(self, false)
			if owner_actor.has_method("_play_combat_material"):
				owner_actor._play_combat_material("root", -9.5)
		if is_armed() and target != null and is_instance_valid(target) and _pogo_grace <= 0.0 and not hit_player and not shared_wound_receipt[0]:
			var pogo_paid: bool = (target.get("attack_pogo_paid") == true)
			if not pogo_paid:
				var center := target.global_position - Vector2(0.0, 42.0)
				var hurt_zone := Rect2(global_position + Vector2(-HALF_WIDTH, -ROOT_HEIGHT + 4.0), Vector2(HALF_WIDTH * 2.0, ROOT_HEIGHT - 4.0))
				if hurt_zone.grow(14.0).has_point(center):
					hit_player = true
					shared_wound_receipt[0] = true
					var receipt := DAMAGE_CONTACT.receive(target, 1, global_position, true)
					if receipt != DAMAGE_CONTACT.Receipt.WOUND:
						hit_player = false
						shared_wound_receipt[0] = false
		queue_redraw()

	func _is_reduced_flash() -> bool:
		return reduced_flash or (CONTACT_ART.reduced_for(get_tree()) if is_inside_tree() else false)

	func _draw() -> void:
		var reduced := _is_reduced_flash()
		var ink := Color(0.08, 0.06, 0.05, 0.94)
		var stone_dark := Color(0.24, 0.23, 0.21, 0.95)
		var stone_rim := Color(0.46, 0.44, 0.39, 0.92)
		var soil_dark := Color(0.16, 0.12, 0.09, 0.94)
		if age < arm_delay:
			var t := clampf(age / maxf(0.01, arm_delay), 0.0, 1.0)
			var pulse := 0.52 + 0.34 * (0.5 + 0.5 * sin(age * (12.0 if reduced else 20.0)))
			if reduced:
				pulse *= 0.68
			var resin_glow := Color(0.95, 0.72, 0.30, pulse)
			var glass_vine := Color(0.46, 0.76, 0.44, pulse * 0.85)
			var spread := lerpf(0.86, 1.18, t)
			# Soil-rupture conservatory stone collar cracking upward
			var left_slab := PackedVector2Array([
				Vector2(-HALF_WIDTH * 1.48, 3.0),
				Vector2(-HALF_WIDTH * 1.10, -4.0 - 5.0 * t),
				Vector2(-6.0, -2.0 - 6.0 * t),
				Vector2(-4.0, 3.0),
			])
			var right_slab := PackedVector2Array([
				Vector2(4.0, 3.0),
				Vector2(6.0, -2.0 - 6.0 * t),
				Vector2(HALF_WIDTH * 1.10, -4.0 - 5.0 * t),
				Vector2(HALF_WIDTH * 1.48, 3.0),
			])
			draw_colored_polygon(left_slab, stone_dark)
			draw_colored_polygon(right_slab, stone_dark)
			draw_polyline(PackedVector2Array([left_slab[0], left_slab[1], left_slab[2], left_slab[3], left_slab[0]]), ink, 1.6)
			draw_polyline(PackedVector2Array([right_slab[0], right_slab[1], right_slab[2], right_slab[3], right_slab[0]]), ink, 1.6)
			draw_line(Vector2(-HALF_WIDTH * 1.25, 0.0), Vector2(HALF_WIDTH * 1.25, 0.0), resin_glow, 2.8)
			draw_arc(Vector2.ZERO, lerpf(HALF_WIDTH * 1.32, HALF_WIDTH * 0.56, t), PI, TAU, 20, resin_glow, 2.2)
			# Budding ironwood-and-glassvine warning shoot with miniature thorns
			var sprout_h := lerpf(12.0, 36.0, t)
			var bud := PackedVector2Array([
				Vector2(-10.0 * spread, 0.0),
				Vector2(-6.0, -sprout_h * 0.45),
				Vector2(0.0, -sprout_h),
				Vector2(6.0, -sprout_h * 0.42),
				Vector2(10.0 * spread, 0.0),
			])
			draw_colored_polygon(bud, Color(0.28, 0.21, 0.14, 0.88))
			draw_polyline(PackedVector2Array([bud[0], bud[1], bud[2], bud[3], bud[4]]), glass_vine, 2.0)
			draw_line(Vector2(0.0, -3.0), Vector2(0.0, -sprout_h * 0.86), resin_glow, 1.8)
			return

		var rise := 1.0
		if age < arm_delay + 0.14:
			rise = clampf((age - arm_delay) / 0.14, 0.15, 1.0)
		elif age >= arm_delay + active_life:
			rise = clampf(1.0 - (age - arm_delay - active_life) / maxf(0.01, retract_life), 0.0, 1.0)
		var h := ROOT_HEIGHT * rise
		if h <= 2.0:
			return
		var sway := sin((age - arm_delay) * 9.0) * 3.5
		var bark_dark := Color(0.25, 0.18, 0.12, 0.97)
		var bark_ridge := Color(0.39, 0.29, 0.20, 0.94)
		var amber_vein := Color(0.95, 0.72, 0.28, 0.90 if not reduced else 0.58)
		var amber_core := Color(1.0, 0.90, 0.62, 0.88 if not reduced else 0.52)
		var thorn_body := Color(0.68, 0.24, 0.26, 0.96)
		var thorn_edge := Color(0.94, 0.78, 0.48, 0.92 if not reduced else 0.66)
		var trunk := PackedVector2Array([
			Vector2(-HALF_WIDTH, 0.0),
			Vector2(-HALF_WIDTH * 0.78 + sway * 0.30, -h * 0.36),
			Vector2(-HALF_WIDTH * 0.56 + sway * 0.58, -h * 0.68),
			Vector2(-8.0 + sway * 0.92, -h * 0.90),
			Vector2(sway, -h),
			Vector2(9.0 + sway * 0.92, -h * 0.88),
			Vector2(HALF_WIDTH * 0.58 + sway * 0.55, -h * 0.64),
			Vector2(HALF_WIDTH * 0.80 + sway * 0.30, -h * 0.34),
			Vector2(HALF_WIDTH, 0.0),
		])
		draw_colored_polygon(trunk, bark_dark)
		# Gnarled ironwood bark ridges sculpted along the heartwood shaft
		if h >= 12.0:
			var base_y := -h * 0.04
			var ridge_l := PackedVector2Array([
				Vector2(-HALF_WIDTH * 0.66, base_y),
				Vector2(-HALF_WIDTH * 0.44 + sway * 0.35, -h * 0.42),
				Vector2(-5.5 + sway * 0.82, -h * 0.84),
				Vector2(-2.0 + sway * 0.76, -h * 0.78),
				Vector2(-HALF_WIDTH * 0.24 + sway * 0.30, -h * 0.38),
				Vector2(-HALF_WIDTH * 0.36, base_y),
			])
			var ridge_r := PackedVector2Array([
				Vector2(HALF_WIDTH * 0.28, base_y),
				Vector2(HALF_WIDTH * 0.42 + sway * 0.32, -h * 0.40),
				Vector2(4.0 + sway * 0.80, -h * 0.80),
				Vector2(7.0 + sway * 0.84, -h * 0.76),
				Vector2(HALF_WIDTH * 0.64 + sway * 0.34, -h * 0.36),
				Vector2(HALF_WIDTH * 0.62, base_y),
			])
			draw_colored_polygon(ridge_l, bark_ridge)
			draw_colored_polygon(ridge_r, bark_ridge)
		draw_polyline(PackedVector2Array([trunk[0], trunk[1], trunk[2], trunk[3], trunk[4], trunk[5], trunk[6], trunk[7], trunk[8], trunk[0]]), ink, 2.0)
		# Glowing amber-resin sap veins branching up the ironwood core
		if h >= 12.0:
			var main_vein := PackedVector2Array([
				Vector2(-3.0, -h * 0.06),
				Vector2(3.5 + sway * 0.35, -h * 0.38),
				Vector2(-2.5 + sway * 0.68, -h * 0.70),
				Vector2(sway, -h * 0.92),
			])
			draw_polyline(main_vein, amber_vein, 3.0)
			draw_polyline(main_vein, amber_core, 1.3)
			draw_line(Vector2(3.5 + sway * 0.35, -h * 0.38), Vector2(HALF_WIDTH * 0.50 + sway * 0.45, -h * 0.54), amber_vein, 1.6)
			draw_line(Vector2(-2.5 + sway * 0.68, -h * 0.70), Vector2(-HALF_WIDTH * 0.42 + sway * 0.75, -h * 0.78), amber_vein, 1.5)
		# Recurved glassvine rose-thorns flanking both sides
		if h >= 18.0:
			for ratio: float in [0.24, 0.48, 0.72]:
				var ty := -h * ratio
				var side := -1.0 if int(round(ratio * 100.0)) % 2 == 0 else 1.0
				for flip: float in [side, -side]:
					var tier_scale := 1.0 if flip == side else 0.74
					var base_x := sway * ratio + flip * (HALF_WIDTH * (1.0 - ratio * 0.46))
					var barb := PackedVector2Array([
						Vector2(base_x, ty + 6.0 * tier_scale),
						Vector2(base_x + flip * 10.5 * tier_scale, ty + 1.0),
						Vector2(base_x + flip * 14.5 * tier_scale, ty - 7.5 * tier_scale),
						Vector2(base_x + flip * 4.5 * tier_scale, ty - 4.5 * tier_scale),
						Vector2(base_x - flip * 2.0, ty - 6.0 * tier_scale),
					])
					draw_colored_polygon(barb, thorn_body)
					draw_polyline(PackedVector2Array([barb[0], barb[1], barb[2], barb[3], barb[4]]), ink, 1.4)
					draw_line(barb[1], barb[2], thorn_edge, 1.4)
		# Conservatory stone rupture collar & dark soil heave anchoring the base
		var collar_l := PackedVector2Array([
			Vector2(-HALF_WIDTH * 1.44, 4.0),
			Vector2(-HALF_WIDTH * 1.18, -9.0),
			Vector2(-HALF_WIDTH * 0.54, -12.0),
			Vector2(-HALF_WIDTH * 0.28, 4.0),
		])
		var collar_r := PackedVector2Array([
			Vector2(HALF_WIDTH * 0.28, 4.0),
			Vector2(HALF_WIDTH * 0.54, -12.0),
			Vector2(HALF_WIDTH * 1.18, -9.0),
			Vector2(HALF_WIDTH * 1.44, 4.0),
		])
		draw_colored_polygon(PackedVector2Array([
			Vector2(-HALF_WIDTH * 1.24, 4.0),
			Vector2(-HALF_WIDTH * 0.72, -6.0),
			Vector2(HALF_WIDTH * 0.72, -6.0),
			Vector2(HALF_WIDTH * 1.24, 4.0),
		]), soil_dark)
		draw_colored_polygon(collar_l, stone_dark)
		draw_colored_polygon(collar_r, stone_dark)
		draw_line(collar_l[1], collar_l[2], stone_rim, 1.8)
		draw_line(collar_r[1], collar_r[2], stone_rim, 1.8)
		draw_polyline(PackedVector2Array([collar_l[0], collar_l[1], collar_l[2], collar_l[3], collar_l[0]]), ink, 1.6)
		draw_polyline(PackedVector2Array([collar_r[0], collar_r[1], collar_r[2], collar_r[3], collar_r[0]]), ink, 1.6)


class MotherRootSporeBurst extends Node2D:
	var reduced_flash := false
	var lifetime := 0.32
	var age := 0.0

	func _physics_process(delta: float) -> void:
		if is_queued_for_deletion():
			return
		age += maxf(0.0, delta)
		if age >= lifetime:
			visible = false
			queue_free()
			return
		queue_redraw()

	func _is_reduced_flash() -> bool:
		return reduced_flash or (CONTACT_ART.reduced_for(get_tree()) if is_inside_tree() else false)

	func _draw() -> void:
		var reduced := _is_reduced_flash()
		var t := clampf(age / maxf(0.01, lifetime), 0.0, 1.0)
		var ease := 1.0 - pow(1.0 - t, 2.0)
		var r := lerpf(8.0, 34.0, ease)
		var fade := 1.0 - t
		var a := fade * (0.50 if reduced else 0.88)
		var calyx_col := Color(0.42, 0.72, 0.40, a * 0.85)
		var pollen_col := Color(0.95, 0.78, 0.34, a)
		var silk_col := Color(0.84, 0.30, 0.32, a * 0.90)
		var ink := Color(0.10, 0.08, 0.06, a * 0.72)
		# Inner botanical pollen-calyx sepals
		var calyx_r := lerpf(6.0, 18.0, ease)
		var calyx := PackedVector2Array()
		for i in 12:
			var ang := TAU * float(i) / 12.0 + t * 0.45
			var rad := calyx_r * (1.0 if i % 2 == 0 else 0.56)
			calyx.append(Vector2(cos(ang) * rad, sin(ang) * rad))
		draw_colored_polygon(calyx, Color(calyx_col, calyx_col.a * 0.55))
		var calyx_ring := calyx.duplicate()
		calyx_ring.append(calyx[0])
		draw_polyline(calyx_ring, calyx_col, 1.6)
		# Severed-silk petal ring drifting outward
		for i in 6:
			var ang := TAU * float(i) / 6.0 + t * 0.72
			var axis := Vector2(cos(ang), sin(ang))
			var perp := Vector2(-axis.y, axis.x)
			var base := axis * lerpf(6.0, r * 0.74, ease)
			var tip := axis * (r + 4.0)
			var petal := PackedVector2Array([
				base,
				base + axis * 5.0 + perp * 4.5,
				tip,
				base + axis * 5.0 - perp * 4.5,
			])
			draw_colored_polygon(petal, silk_col if i % 2 == 0 else pollen_col)
			draw_polyline(PackedVector2Array([petal[0], petal[1], petal[2], petal[3], petal[0]]), ink, 1.2)
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 20, pollen_col, 1.8)
		draw_circle(Vector2.ZERO, lerpf(5.0, 1.6, t), Color(1.0, 0.92, 0.64, a * 0.9))
