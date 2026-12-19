extends Node
## R7-4 Ch3 Overhaul: Ash-Crowned Mantis Warlord (saltwhite_contract_judge).
## Adds Phase 2 guard-parry teleport cross-slash riposte and destructible flanking
## salt-crystal steles that burst shards when struck by Player or Boss blades.

const BOSS_STYLE := preload("res://scripts/boss_combat_style.gd")
const CONTACT_ART := preload("res://scripts/player_contact_art.gd")
const DAMAGE_CONTACT := preload("res://scripts/damage_contact.gd")
const SWEEP := preload("res://scripts/enemy_motion_sweep.gd")
const VISUAL_POLICY := preload("res://scripts/combat_visual_policy.gd")

const BOSS_KIND := "saltwhite_contract_judge"
const CONTROLLER_NAME := "BossOverhaulController"
const MONITOR_NAME := "SaltwhiteJudgeOverhaulMonitor"
const STELE_EDGE_INSET := 34.0
const STELE_MIN_STAND_CLEARANCE := 88.0
const STAND_OFFSET := 260.0

var actor: Node2D
var _observed_phase := 1
var _observed_attack_serial := -1
var _armed_riposte_serial := -1
var _fired_riposte_serial := -1
var _steles_spawned_phase := 0
var _steles: Array[Node2D] = []
var _slashes: Array[Node2D] = []
var riposte_cross_slash_count := 0
var shattered_stele_count := 0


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
	var script_res: GDScript = load("res://scripts/boss_overhaul_saltwhite_contract_judge.gd")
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


func setup(owner_actor: Node) -> void:
	set_meta("_overhaul_setup_done", true)
	actor = owner_actor as Node2D
	if actor == null:
		return
	if not actor.child_entered_tree.is_connected(_on_actor_child_entered):
		actor.child_entered_tree.connect(_on_actor_child_entered)
	_observed_phase = maxi(1, int(actor.get("battle_phase")))
	_observed_attack_serial = int(actor.get("attack_execution_serial"))
	set_physics_process(true)


func _on_actor_child_entered(child: Node) -> void:
	if actor == null or not is_instance_valid(actor) or child == null:
		return
	if String(child.name).begins_with("GuardDeflectSpark"):
		_armed_riposte_serial = int(actor.get("attack_execution_serial"))


func on_attack_started(command: Dictionary = {}) -> void:
	if actor == null or not is_instance_valid(actor):
		return
	_observed_attack_serial = int(actor.get("attack_execution_serial"))
	if String(command.get("id", "")) != "boss_mantis_guard":
		if _armed_riposte_serial != _observed_attack_serial:
			_armed_riposte_serial = -1


func on_phase_changed(new_phase: int = 2) -> void:
	_observed_phase = new_phase
	_clear_slashes()
	if new_phase >= 2 and _is_live_arena():
		_ensure_flanking_steles(new_phase)


func on_hit_taken(_amount: int = 1, hit_direction: int = 0) -> void:
	if actor == null or not is_instance_valid(actor):
		return
	_check_guard_deflect_arm(hit_direction)


func on_reset() -> void:
	_observed_phase = 1
	_observed_attack_serial = int(actor.get("attack_execution_serial")) if actor != null and is_instance_valid(actor) else -1
	_armed_riposte_serial = -1
	_fired_riposte_serial = -1
	_steles_spawned_phase = 0
	_cleanup_all()


func _exit_tree() -> void:
	if actor != null and is_instance_valid(actor) and actor.child_entered_tree.is_connected(_on_actor_child_entered):
		actor.child_entered_tree.disconnect(_on_actor_child_entered)
	_cleanup_all()


func _physics_process(_delta: float) -> void:
	if actor == null or not is_instance_valid(actor) or not actor.is_inside_tree():
		_cleanup_all()
		return
	if (actor.get("dying") == true) or actor.is_queued_for_deletion():
		_cleanup_all()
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
	if float(actor.get("phase_pause")) > 0.0 or ((raw_stagger is float or raw_stagger is int) and float(raw_stagger) > 0.0):
		_clear_slashes()
		return

	var serial := int(actor.get("attack_execution_serial"))
	if serial != _observed_attack_serial:
		var active_cmd: Variant = actor.get("active_attack")
		on_attack_started(active_cmd if active_cmd is Dictionary else {})

	if _is_live_arena() and _steles_spawned_phase == 0:
		_ensure_flanking_steles(maxi(1, current_phase))

	_check_guard_deflect_arm(0)
	if current_phase >= 2 and _armed_riposte_serial == serial and _fired_riposte_serial != serial and String(actor.get("state")) == "active":
		var cmd: Variant = actor.get("active_attack")
		if cmd is Dictionary and String(cmd.get("id", "")) == "boss_mantis_guard":
			_fired_riposte_serial = serial
			_execute_riposte_cross_slash()

	_prune_lists()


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


func _check_guard_deflect_arm(hit_direction: int) -> void:
	if actor == null or not is_instance_valid(actor):
		return
	var cmd: Variant = actor.get("active_attack")
	if not (cmd is Dictionary) or String(cmd.get("id", "")) != "boss_mantis_guard":
		return
	var state_name := String(actor.get("state"))
	if state_name not in ["windup", "active"]:
		return
	var spark := actor.get_node_or_null("GuardDeflectSpark")
	var shortened_windup := state_name == "windup" and float(actor.get("state_timer")) <= 0.085
	var dir_deflected := hit_direction != 0 and hit_direction == -int(actor.get("direction"))
	if (spark != null and not spark.is_queued_for_deletion()) or shortened_windup or dir_deflected:
		_armed_riposte_serial = int(actor.get("attack_execution_serial"))


func _execute_riposte_cross_slash() -> void:
	if actor == null or not is_instance_valid(actor) or actor.get_parent() == null:
		return
	var host := actor.get_parent()
	var target: Node2D = actor._target_player() if actor.has_method("_target_player") else (get_tree().get_first_node_in_group("player") as Node2D)
	var min_x := float(actor.get("arena_min_x"))
	var max_x := float(actor.get("arena_max_x"))
	var bounded := is_finite(min_x) and is_finite(max_x) and min_x < max_x
	var dir := int(actor.get("attack_direction"))
	if dir == 0:
		dir = int(actor.get("direction"))
	if dir == 0:
		dir = 1

	var departure := actor.global_position
	var strike_focus := departure + Vector2(float(dir) * 118.0, -34.0)
	if target != null and is_instance_valid(target):
		var desired_actor_x := target.global_position.x - float(dir) * 76.0
		var step_x := move_toward(departure.x, desired_actor_x, 145.0)
		if bounded:
			step_x = clampf(step_x, min_x + 28.0, max_x - 28.0)
		var stepped := SWEEP.constrain(actor, departure, Vector2(step_x, departure.y), false, true)
		if bounded:
			stepped.x = clampf(stepped.x, min_x + 24.0, max_x - 24.0)
		if absf(stepped.x - departure.x) > 6.0:
			_spawn_afterimage(host, departure, dir)
			actor.global_position = stepped
			actor.reset_physics_interpolation()
		strike_focus = Vector2(target.global_position.x, actor.global_position.y - 34.0)
	else:
		_spawn_afterimage(host, departure, dir)

	if bounded:
		strike_focus.x = clampf(strike_focus.x, min_x + 36.0, max_x - 36.0)

	var slash := MantisCrossSlash.new()
	slash.name = "MantisCrossSlash"
	slash.owner_actor = actor
	slash.controller = self
	slash.slash_direction = dir
	slash.position = strike_focus
	slash.reduced_flash = CONTACT_ART.reduced_for(get_tree())
	VISUAL_POLICY.place_danger(slash, true)
	host.add_child(slash)
	_slashes.append(slash)
	riposte_cross_slash_count += 1
	if actor.has_method("_play_combat_material"):
		actor._play_combat_material("blade", -7.5)


func _spawn_afterimage(host: Node, origin: Vector2, dir: int) -> void:
	var ghost := MantisAfterimage.new()
	ghost.name = "MantisRiposteAfterimage"
	ghost.facing = dir
	ghost.reduced_flash = CONTACT_ART.reduced_for(get_tree())
	if VISUAL_POLICY.attach_secondary(host, ghost, &"motion", actor):
		ghost.global_position = origin + Vector2(0.0, -36.0)


func _ensure_flanking_steles(phase_tag: int) -> void:
	if actor == null or not is_instance_valid(actor) or actor.get_parent() == null:
		return
	_prune_lists()
	if _steles.size() >= 2:
		_steles_spawned_phase = phase_tag
		return
	var min_x := float(actor.get("arena_min_x"))
	var max_x := float(actor.get("arena_max_x"))
	if not (is_finite(min_x) and is_finite(max_x)) or max_x - min_x < 320.0:
		return
	var home_x := float(actor.get("spawn_position").x) if actor.get("spawn_position") is Vector2 and float(actor.get("spawn_position").x) != 0.0 else actor.global_position.x
	var mid_x := (min_x + max_x) * 0.5
	var front := -1.0 if mid_x < home_x else 1.0
	var stand_x := home_x + front * STAND_OFFSET
	var host := actor.get_parent()
	for candidate_x: float in [min_x + STELE_EDGE_INSET, max_x - STELE_EDGE_INSET]:
		if absf(candidate_x - stand_x) < STELE_MIN_STAND_CLEARANCE:
			continue
		var duplicate_near := false
		for existing in _steles:
			if is_instance_valid(existing) and absf(existing.global_position.x - candidate_x) < 48.0:
				duplicate_near = true
				break
		if duplicate_near:
			continue
		var ground := BOSS_STYLE.floor_point(actor, candidate_x, actor.global_position.y + 40.0) + Vector2(0.0, 5.0)
		var stele := SaltCrystalStele.new()
		stele.name = "SaltCrystalStele_%d" % roundi(candidate_x)
		stele.owner_actor = actor
		stele.controller = self
		stele.position = ground
		host.add_child(stele)
		_steles.append(stele)
	_steles_spawned_phase = phase_tag


func _on_stele_shattered(stele: Node2D, hit_dir: int, _source_tag: String) -> void:
	shattered_stele_count += 1
	if actor == null or not is_instance_valid(actor) or (actor.get("dying") == true):
		return
	if actor.get_parent() != null:
		var burst := SaltShardBurst.new()
		burst.name = "SaltSteleShardBurst"
		burst.reduced_flash = CONTACT_ART.reduced_for(get_tree())
		burst.init_shards(hash(stele.name) ^ Engine.get_physics_frames(), hit_dir)
		if VISUAL_POLICY.attach_secondary(actor.get_parent(), burst, &"environment", actor):
			burst.global_position = stele.global_position + Vector2(0.0, -34.0)
	if actor.has_method("_play_combat_material"):
		actor._play_combat_material("bell", -8.0)
	if absf(actor.global_position.x - stele.global_position.x) <= 170.0 and actor.has_method("apply_stagger"):
		actor.apply_stagger(0.22)


func damage_steles_in_rect(world_rect: Rect2, hit_dir: int, source_tag: String, damage_amount: int = 2) -> int:
	var broken := 0
	for i in range(_steles.size() - 1, -1, -1):
		var stele := _steles[i]
		if not is_instance_valid(stele) or stele.is_queued_for_deletion():
			_steles.remove_at(i)
			continue
		if stele.has_method("get_hit_rect") and world_rect.intersects(stele.get_hit_rect()):
			if stele.apply_strike(damage_amount, hit_dir, source_tag):
				broken += 1
	return broken


func get_intact_stele_count() -> int:
	_prune_lists()
	return _steles.size()


func _prune_lists() -> void:
	for i in range(_steles.size() - 1, -1, -1):
		if not is_instance_valid(_steles[i]) or _steles[i].is_queued_for_deletion():
			_steles.remove_at(i)
	for i in range(_slashes.size() - 1, -1, -1):
		if not is_instance_valid(_slashes[i]) or _slashes[i].is_queued_for_deletion():
			_slashes.remove_at(i)


func _clear_slashes() -> void:
	for slash in _slashes:
		if is_instance_valid(slash) and not slash.is_queued_for_deletion():
			if slash.has_method("cancel"):
				slash.cancel()
			else:
				slash.queue_free()
	_slashes.clear()


func _cleanup_all() -> void:
	_clear_slashes()
	for stele in _steles:
		if is_instance_valid(stele) and not stele.is_queued_for_deletion():
			if stele.is_inside_tree():
				stele.queue_free()
			elif stele.get_parent() == null:
				stele.free()
	_steles.clear()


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
			load("res://scripts/boss_overhaul_saltwhite_contract_judge.gd").ensure_attached(node)


class SaltCrystalStele extends Node2D:
	const WIDTH := 30.0
	const HEIGHT := 76.0
	var owner_actor: Node2D
	var controller: Node
	var hp := 2
	var shattered := false
	var flash_timer := 0.0
	var _prev_atk_timer := 0.0
	var _swing_hit_consumed := false
	var _last_boss_serial := -1

	func _ready() -> void:
		z_as_relative = false
		z_index = 18
		add_to_group("salt_crystal_stele")
		queue_redraw()

	func get_hit_rect() -> Rect2:
		return Rect2(global_position + Vector2(-WIDTH * 0.5, -HEIGHT), Vector2(WIDTH, HEIGHT))

	func _physics_process(delta: float) -> void:
		if shattered or is_queued_for_deletion():
			return
		if owner_actor == null or not is_instance_valid(owner_actor) or not owner_actor.is_inside_tree() or (owner_actor.get("dying") == true):
			shattered = true
			queue_free()
			return
		var player := get_tree().get_first_node_in_group("player") as Node2D
		if player != null and (player.get("ui_input_locked") == true):
			return
		if flash_timer > 0.0:
			flash_timer = maxf(0.0, flash_timer - delta)
			queue_redraw()

		var rect := get_hit_rect()
		if player != null and is_instance_valid(player):
			var raw_atk: Variant = player.get("attack_timer")
			var atk_timer := float(raw_atk) if (raw_atk is float or raw_atk is int) else 0.0
			if atk_timer <= 0.0 or atk_timer > _prev_atk_timer + 0.001:
				_swing_hit_consumed = false
			_prev_atk_timer = atk_timer
			var atk_shape: CollisionShape2D = player.get("attack_shape") if player.get("attack_shape") is CollisionShape2D else null
			if atk_timer > 0.0 and not _swing_hit_consumed and (atk_shape == null or not atk_shape.disabled):
				if player.has_method("_attack_size") and player.has_method("_attack_center_offset"):
					var sz: Vector2 = player._attack_size()
					var center: Vector2 = player.global_position + player._attack_center_offset()
					var player_rect := Rect2(center - sz * 0.5, sz)
					if rect.intersects(player_rect):
						_swing_hit_consumed = true
						var dir := -1 if player.global_position.x > global_position.x else 1
						apply_strike(maxi(1, int(player.get("attack_damage"))), dir, "player_melee")
						return

		if String(owner_actor.get("state")) == "active":
			var serial := int(owner_actor.get("attack_execution_serial"))
			var active_cmd: Variant = owner_actor.get("active_attack")
			if serial != _last_boss_serial and active_cmd is Dictionary and owner_actor.has_method("contact_attack_rect"):
				var boss_rect: Rect2 = owner_actor.contact_attack_rect(active_cmd)
				if rect.intersects(boss_rect):
					_last_boss_serial = serial
					var bdir := int(owner_actor.get("attack_direction"))
					apply_strike(2, bdir if bdir != 0 else 1, "boss_blade")

	func apply_strike(amount: int, hit_dir: int, source_tag: String) -> bool:
		if shattered or is_queued_for_deletion() or amount <= 0:
			return false
		hp -= amount
		flash_timer = 0.12
		queue_redraw()
		if hp <= 0:
			shatter(hit_dir if hit_dir != 0 else 1, source_tag)
			return true
		return false

	func shatter(hit_dir: int, source_tag: String) -> void:
		if shattered:
			return
		shattered = true
		visible = false
		if controller != null and is_instance_valid(controller) and controller.has_method("_on_stele_shattered"):
			controller._on_stele_shattered(self, hit_dir, source_tag)
		queue_free()

	func _draw() -> void:
		var hit_flash := flash_timer > 0.0
		var lit_marble := Color(0.95, 0.93, 0.87, 0.96) if not hit_flash else Color(1.0, 0.99, 0.95, 1.0)
		var prism_mid := Color(0.82, 0.84, 0.84, 0.95) if not hit_flash else Color(0.98, 0.97, 0.92, 1.0)
		var shade_marble := Color(0.60, 0.61, 0.63, 0.94) if not hit_flash else Color(0.88, 0.87, 0.82, 1.0)
		var plinth_lit := Color(0.46, 0.44, 0.42, 0.96)
		var plinth_dark := Color(0.28, 0.26, 0.27, 0.96)
		var outline_col := Color(0.15, 0.13, 0.16, 0.92)
		var gilt_col := Color(0.88, 0.74, 0.40, 0.90)
		var wax_col := Color(0.76, 0.18, 0.24, 0.92)
		var gleam_col := Color(1.0, 0.98, 0.92, 0.78)
		# Multi-faceted prismatic salt-marble shaft above the stepped plinth.
		var left_flank := PackedVector2Array([
			Vector2(-12.5, -10.0),
			Vector2(-11.5, -56.0),
			Vector2(-4.5, -66.0),
			Vector2(-3.5, -10.0),
		])
		var center_prism := PackedVector2Array([
			Vector2(-3.5, -10.0),
			Vector2(-4.5, -66.0),
			Vector2(0.0, -HEIGHT),
			Vector2(4.5, -63.0),
			Vector2(4.0, -10.0),
		])
		var right_flank := PackedVector2Array([
			Vector2(4.0, -10.0),
			Vector2(4.5, -63.0),
			Vector2(12.0, -52.0),
			Vector2(13.0, -10.0),
		])
		var apex_crown := PackedVector2Array([
			Vector2(-4.5, -66.0),
			Vector2(0.0, -HEIGHT),
			Vector2(4.5, -63.0),
			Vector2(0.0, -56.0),
		])
		draw_colored_polygon(left_flank, lit_marble)
		draw_colored_polygon(center_prism, prism_mid)
		draw_colored_polygon(right_flank, shade_marble)
		draw_colored_polygon(apex_crown, gleam_col)
		# Basal two-tier stepped salt-stone plinth with bronze clasp corners.
		var base_tier := PackedVector2Array([
			Vector2(-17.0, 0.0),
			Vector2(-15.5, -6.0),
			Vector2(15.5, -6.0),
			Vector2(17.0, 0.0),
		])
		var upper_tier := PackedVector2Array([
			Vector2(-14.0, -6.0),
			Vector2(-12.5, -11.5),
			Vector2(12.5, -11.5),
			Vector2(14.0, -6.0),
		])
		draw_colored_polygon(base_tier, plinth_dark)
		draw_colored_polygon(upper_tier, plinth_lit)
		draw_line(Vector2(-14.5, -6.0), Vector2(14.5, -6.0), gilt_col, 1.3)
		draw_polyline(PackedVector2Array([base_tier[0], base_tier[1], base_tier[2], base_tier[3], base_tier[0]]), outline_col, 1.5)
		draw_polyline(PackedVector2Array([upper_tier[0], upper_tier[1], upper_tier[2], upper_tier[3]]), outline_col, 1.4)
		# Outer ink silhouette & crystalline vertical bevel ridges.
		var hull := PackedVector2Array([
			Vector2(-12.5, -11.0),
			Vector2(-11.5, -56.0),
			Vector2(-4.5, -66.0),
			Vector2(0.0, -HEIGHT),
			Vector2(4.5, -63.0),
			Vector2(12.0, -52.0),
			Vector2(13.0, -11.0),
		])
		draw_polyline(hull, outline_col, 1.8)
		draw_line(Vector2(-4.5, -66.0), Vector2(-3.5, -11.5), gleam_col, 1.2)
		draw_line(Vector2(4.5, -63.0), Vector2(4.0, -11.5), Color(0.42, 0.43, 0.46, 0.72), 1.1)
		# Gilded contract-clause seal glyphs and crimson notary wax dot.
		var cartouche := PackedVector2Array([
			Vector2(0.0, -53.0),
			Vector2(6.5, -45.0),
			Vector2(6.0, -21.0),
			Vector2(0.0, -15.5),
			Vector2(-6.0, -21.0),
			Vector2(-6.5, -45.0),
			Vector2(0.0, -53.0),
		])
		draw_polyline(cartouche, gilt_col, 1.3)
		draw_line(Vector2(-4.0, -42.0), Vector2(4.0, -40.0), gilt_col, 1.2)
		draw_line(Vector2(-4.0, -35.0), Vector2(4.0, -33.0), gilt_col, 1.2)
		draw_line(Vector2(-3.5, -28.0), Vector2(3.5, -26.5), gilt_col, 1.2)
		var wax_seal := PackedVector2Array([
			Vector2(0.0, -23.5),
			Vector2(2.6, -21.0),
			Vector2(0.0, -18.5),
			Vector2(-2.6, -21.0),
		])
		draw_colored_polygon(wax_seal, wax_col)
		if hp <= 1:
			var crack_main := PackedVector2Array([
				Vector2(-8.0, -55.0),
				Vector2(-1.5, -44.0),
				Vector2(4.0, -36.0),
				Vector2(-3.5, -24.0),
				Vector2(5.5, -13.0),
			])
			draw_polyline(crack_main, outline_col, 1.8)
			draw_line(Vector2(-1.5, -44.0), Vector2(-9.5, -36.0), outline_col, 1.3)
			draw_line(Vector2(4.0, -36.0), Vector2(10.5, -31.0), outline_col, 1.3)
			draw_polyline(crack_main, gleam_col, 0.9)


class MantisCrossSlash extends Node2D:
	var effect_kind := "slash"
	const ARM_SPAN := 64.0
	const HIT_RADIUS := 18.0
	var owner_actor: Node2D
	var controller: Node
	var slash_direction := 1
	var arm_delay := 0.24
	var active_life := 0.22
	var age := 0.0
	var cancelled := false
	var hit_player := false
	var reduced_flash := false
	var shared_wound_receipt: Array[bool] = [false]
	var _armed_visual := false
	var _shattered_steles := false

	func _ready() -> void:
		add_to_group("hostile_attack")
		set_meta("blockable", true)
		queue_redraw()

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
		age += delta
		if age >= arm_delay + active_life:
			cancel()
			return
		if age < arm_delay:
			queue_redraw()
			return
		if not _armed_visual:
			_armed_visual = true
			VISUAL_POLICY.place_danger(self, false)
		if not _shattered_steles and controller != null and is_instance_valid(controller) and controller.has_method("damage_steles_in_rect"):
			_shattered_steles = true
			var sweep_rect := Rect2(global_position - Vector2(ARM_SPAN, ARM_SPAN), Vector2(ARM_SPAN * 2.0, ARM_SPAN * 2.0))
			controller.damage_steles_in_rect(sweep_rect, slash_direction, "riposte_cross_slash", 2)
		if target != null and is_instance_valid(target) and not hit_player and not shared_wound_receipt[0]:
			var center := target.global_position - Vector2(0.0, 42.0)
			if _hits_point(center):
				hit_player = true
				shared_wound_receipt[0] = true
				var receipt := DAMAGE_CONTACT.receive(target, 1, global_position, true)
				if receipt != DAMAGE_CONTACT.Receipt.WOUND:
					shared_wound_receipt[0] = false
		queue_redraw()

	func _hits_point(world_point: Vector2) -> bool:
		var local := world_point - global_position
		var a1 := Vector2(-ARM_SPAN, -ARM_SPAN * 0.72)
		var b1 := Vector2(ARM_SPAN, ARM_SPAN * 0.72)
		var a2 := Vector2(-ARM_SPAN, ARM_SPAN * 0.72)
		var b2 := Vector2(ARM_SPAN, -ARM_SPAN * 0.72)
		var c1 := Geometry2D.get_closest_point_to_segment(local, a1, b1)
		var c2 := Geometry2D.get_closest_point_to_segment(local, a2, b2)
		return local.distance_to(c1) <= HIT_RADIUS + 16.0 or local.distance_to(c2) <= HIT_RADIUS + 16.0

	func _draw_quill_blade(p_a: Vector2, p_b: Vector2, half_w: float, upper_col: Color, lower_col: Color, spine_col: Color) -> void:
		var delta_v := p_b - p_a
		var dir := delta_v.normalized() if delta_v.length_squared() > 0.001 else Vector2.RIGHT
		var n := dir.orthogonal()
		var q1 := p_a.lerp(p_b, 0.24)
		var mid := p_a.lerp(p_b, 0.50)
		var q3 := p_a.lerp(p_b, 0.76)
		var upper := PackedVector2Array([
			p_a,
			q1 + n * (half_w * 0.92),
			mid + n * (half_w * 1.18),
			q3 + n * (half_w * 0.78),
			p_b,
		])
		var lower := PackedVector2Array([
			p_a,
			p_b,
			q3 - n * (half_w * 0.56),
			mid - n * (half_w * 0.88),
			q1 - n * (half_w * 0.62),
		])
		draw_colored_polygon(upper, upper_col)
		draw_colored_polygon(lower, lower_col)
		draw_line(p_a, p_b, spine_col, maxf(1.2, half_w * 0.34))

	func _draw_wax_seal_center(radius: float, fill_col: Color, rim_col: Color, cross_col: Color) -> void:
		var pts := PackedVector2Array()
		for i in 8:
			var ang := float(i) * (TAU / 8.0) + PI * 0.125
			var r := radius * (1.0 if i % 2 == 0 else 0.82)
			pts.append(Vector2(cos(ang) * r, sin(ang) * r))
		draw_colored_polygon(pts, fill_col)
		var closed := PackedVector2Array(pts)
		closed.append(pts[0])
		draw_polyline(closed, rim_col, 1.5)
		var c := radius * 0.52
		draw_line(Vector2(-c, -c * 0.72), Vector2(c, c * 0.72), cross_col, 1.4)
		draw_line(Vector2(-c, c * 0.72), Vector2(c, -c * 0.72), cross_col, 1.4)

	func _draw() -> void:
		var a1 := Vector2(-ARM_SPAN, -ARM_SPAN * 0.72)
		var b1 := Vector2(ARM_SPAN, ARM_SPAN * 0.72)
		var a2 := Vector2(-ARM_SPAN, ARM_SPAN * 0.72)
		var b2 := Vector2(ARM_SPAN, -ARM_SPAN * 0.72)
		if age < arm_delay:
			var t := clampf(age / maxf(0.01, arm_delay), 0.0, 1.0)
			var alpha := lerpf(0.46, 0.88, t) * (0.68 if reduced_flash else 1.0)
			var warn_gold := Color(0.95, 0.84, 0.56, alpha)
			var warn_shade := Color(0.54, 0.44, 0.30, alpha * 0.74)
			var warn_spine := Color(1.0, 0.96, 0.84, alpha * 0.95)
			var warn_w := lerpf(2.2, 4.2, t)
			_draw_quill_blade(a1 * 0.90, b1 * 0.90, warn_w, warn_gold, warn_shade, warn_spine)
			_draw_quill_blade(a2 * 0.90, b2 * 0.90, warn_w, warn_gold, warn_shade, warn_spine)
			var seal_r := lerpf(26.0, 9.5, t)
			_draw_wax_seal_center(seal_r, Color(0.68, 0.16, 0.22, alpha * 0.32), warn_gold, warn_spine)
			var ring_pts := PackedVector2Array()
			for step in 17:
				var ang := float(step) / 16.0 * TAU
				ring_pts.append(Vector2(cos(ang), sin(ang)) * (seal_r * 1.24))
			draw_polyline(ring_pts, Color(warn_gold, alpha * 0.55), 1.2)
			return
		var progress := clampf((age - arm_delay) / maxf(0.01, active_life), 0.0, 1.0)
		var fade := (1.0 - progress) * (0.70 if reduced_flash else 0.98)
		var aura_w := lerpf(11.5, 5.2, progress)
		var blade_w := lerpf(6.8, 2.8, progress)
		var aura_col := Color(0.92, 0.82, 0.54, fade * 0.34)
		var upper_col := Color(0.99, 0.97, 0.91, fade)
		var lower_col := Color(0.70, 0.71, 0.74, fade * 0.92)
		var spine_col := Color(1.0, 0.99, 0.96, fade)
		_draw_quill_blade(a1, b1, aura_w, aura_col, aura_col, Color(aura_col, 0.0))
		_draw_quill_blade(a2, b2, aura_w, aura_col, aura_col, Color(aura_col, 0.0))
		_draw_quill_blade(a1, b1, blade_w, upper_col, lower_col, spine_col)
		_draw_quill_blade(a2, b2, blade_w, upper_col, lower_col, spine_col)
		var burst_r := lerpf(14.5, 7.5, progress) * (0.80 if reduced_flash else 1.0)
		_draw_wax_seal_center(burst_r, Color(0.78, 0.16, 0.24, fade * 0.86), Color(0.96, 0.82, 0.44, fade), spine_col)


class MantisAfterimage extends Node2D:
	var facing := 1
	var reduced_flash := false
	var lifetime := 0.28
	var age := 0.0

	func _physics_process(delta: float) -> void:
		if is_queued_for_deletion():
			return
		if is_inside_tree():
			var p := get_tree().get_first_node_in_group("player")
			if p != null and (p.get("ui_input_locked") == true):
				return
		age += maxf(0.0, delta)
		if age >= lifetime:
			visible = false
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var t := clampf(age / maxf(0.01, lifetime), 0.0, 1.0)
		var a := (1.0 - t) * (0.38 if reduced_flash else 0.62)
		var dir := float(facing if facing != 0 else 1)
		var vellum_veil := PackedVector2Array([
			Vector2(-20.0 * dir, 34.0),
			Vector2(-15.0 * dir, -14.0),
			Vector2(-7.0 * dir, -44.0),
			Vector2(6.0 * dir, -54.0),
			Vector2(18.0 * dir, -42.0),
			Vector2(12.0 * dir, 22.0),
			Vector2(4.0 * dir, 34.0),
			Vector2(-6.0 * dir, 24.0),
		])
		var silver_facet := PackedVector2Array([
			Vector2(-10.0 * dir, 20.0),
			Vector2(-5.0 * dir, -36.0),
			Vector2(8.0 * dir, -48.0),
			Vector2(11.0 * dir, -14.0),
			Vector2(2.0 * dir, 24.0),
		])
		var scythe_blade := PackedVector2Array([
			Vector2(-16.0 * dir, -10.0),
			Vector2(8.0 * dir, -28.0),
			Vector2(38.0 * dir, -36.0),
			Vector2(14.0 * dir, -18.0),
		])
		draw_colored_polygon(vellum_veil, Color(0.76, 0.77, 0.79, a * 0.68))
		draw_colored_polygon(silver_facet, Color(0.95, 0.93, 0.87, a * 0.86))
		draw_colored_polygon(scythe_blade, Color(0.98, 0.94, 0.78, a * 0.95))
		draw_polyline(PackedVector2Array([
			Vector2(-15.0 * dir, -14.0),
			Vector2(-7.0 * dir, -44.0),
			Vector2(6.0 * dir, -54.0),
			Vector2(18.0 * dir, -42.0),
		]), Color(0.98, 0.96, 0.90, a), 1.4)
		draw_line(Vector2(-16.0 * dir, -10.0), Vector2(38.0 * dir, -36.0), Color(1.0, 0.98, 0.88, a * 1.1), 1.7)
		draw_line(Vector2(-22.0 * dir, 12.0), Vector2(-4.0 * dir, -4.0), Color(0.90, 0.82, 0.56, a * 0.65), 1.2)


class SaltShardBurst extends Node2D:
	var reduced_flash := false
	var lifetime := 0.46
	var age := 0.0
	var _pts := PackedVector2Array()
	var _vels := PackedVector2Array()
	var _sizes := PackedFloat32Array()
	var _spins := PackedFloat32Array()

	func init_shards(seed_val: int, hit_dir: int) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_val
		var count := 8
		_pts.resize(count)
		_vels.resize(count)
		_sizes.resize(count)
		_spins.resize(count)
		var d := float(1 if hit_dir >= 0 else -1)
		for i in count:
			_pts[i] = Vector2(rng.randf_range(-8.0, 8.0), rng.randf_range(-24.0, 16.0))
			_vels[i] = Vector2(d * rng.randf_range(55.0, 195.0) + rng.randf_range(-45.0, 45.0), -rng.randf_range(75.0, 185.0))
			_sizes[i] = rng.randf_range(3.6, 6.4)
			_spins[i] = rng.randf_range(-7.5, 7.5)

	func _physics_process(delta: float) -> void:
		if is_queued_for_deletion():
			return
		if is_inside_tree():
			var p := get_tree().get_first_node_in_group("player")
			if p != null and (p.get("ui_input_locked") == true):
				return
		var step := maxf(0.0, delta)
		age += step
		for i in _pts.size():
			var v := _vels[i]
			v.y += 460.0 * step
			_vels[i] = v
			_pts[i] += v * step
		if age >= lifetime:
			visible = false
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var t := clampf(age / maxf(0.01, lifetime), 0.0, 1.0)
		var a := (1.0 - t) * (0.58 if reduced_flash else 0.94)
		var lit := Color(0.97, 0.96, 0.91, a)
		var shade := Color(0.68, 0.70, 0.74, a * 0.92)
		var rim := Color(0.18, 0.16, 0.20, a * 0.85)
		var glint := Color(1.0, 0.97, 0.84, a * (0.55 if reduced_flash else 0.95))
		for i in _pts.size():
			var p := _pts[i]
			var s := _sizes[i]
			var ang := (_spins[i] * age + float(i) * 0.75) if i < _spins.size() else float(i) * 0.75
			var tip := Vector2(0.0, -s * 1.25).rotated(ang)
			var right := Vector2(s * 0.82, -s * 0.10).rotated(ang)
			var tail := Vector2(0.0, s * 0.95).rotated(ang)
			var left := Vector2(-s * 0.72, s * 0.15).rotated(ang)
			draw_colored_polygon(PackedVector2Array([p + tip, p + tail, p + left]), lit)
			draw_colored_polygon(PackedVector2Array([p + tip, p + right, p + tail]), shade)
			draw_polyline(PackedVector2Array([p + tip, p + right, p + tail, p + left, p + tip]), rim, 1.0)
			draw_line(p + tip, p + tail, glint, 1.0)
