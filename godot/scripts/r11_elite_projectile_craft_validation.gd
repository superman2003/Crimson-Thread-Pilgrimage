extends SceneTree
## WP-R11-3 validation: six-chapter 10-elite smoldering silk-ember threat auras
## and enemy projectile tapered motion-wakes / multi-layer beam corona.

const LEVEL_RESIDENTS := preload("res://scripts/level_residents.gd")
const ELITE_AURA := preload("res://scripts/enemy_elite_aura.gd")
const ENEMY_SCRIPT := preload("res://scripts/enemy_actor.gd")
const ATTACK_EFFECT := preload("res://scripts/enemy_attack_effect.gd")
const VISUAL_POLICY := preload("res://scripts/combat_visual_policy.gd")
const DECORATIVE_MOTION := preload("res://scripts/decorative_motion.gd")
const RETIREMENT := preload("res://scripts/audio_retirement.gd")
const AUDIO_DIRECTOR := preload("res://scripts/audio_director.gd")

const EXPECTED_ELITES := {
	"demo_ch01_moss_bell_court.json": ["E13", "E14"],
	"demo_ch02_rain_foundry_canal.json": ["E11"],
	"demo_ch03_saltwhite_archive.json": ["E13", "E14"],
	"demo_ch04_broken_string_greenhouse.json": ["E02"],
	"demo_ch05_obsidian_pilgrim_road.json": ["E02", "E12"],
	"demo_ch06_silent_crown_core.json": ["E01", "E08"],
}

var checks := 0
var failures := 0


class PrefabLevelStub extends Node2D:
	const ENEMY_ACTOR_SCRIPT := preload("res://scripts/enemy_actor.gd")
	const SPRITES := {"moss_larva": "res://assets/sprites/original_creatures/moss_larva/manifest.json"}


class MockPlayer extends CharacterBody2D:
	var hp := 5
	var max_hp := 5
	var ui_input_locked := false
	var guard_timer := 0.0
	var facing := 1
	var deflect_enabled := false
	var hits := 0
	var damage_taken := 0

	func take_damage(amount: int, _origin: Vector2, _blockable: bool = true) -> bool:
		hits += 1
		damage_taken += amount
		return true

	func can_deflect_projectile() -> bool:
		return deflect_enabled


class MotionHost extends Node2D:
	var active_overlay := ""
	var world_loading := false
	var chapter_transitioning := false
	var chapter_terrain: Node = null
	var player: MockPlayer = null


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("R11_ELITE_PROJECTILE_CRAFT_FAIL: " + label)


func _frames(count: int) -> void:
	for _i in range(count):
		await physics_frame
		await process_frame


func _flush_render_frame() -> void:
	await process_frame
	if DisplayServer.get_name() == "headless":
		RenderingServer.force_draw(false)
	elif RenderingServer.render_loop_enabled:
		await RenderingServer.frame_post_draw
	else:
		RenderingServer.force_draw(false)
	await process_frame


func _count_descendants_by_class(node: Node, class_names: Array[String]) -> int:
	var found := 0
	for child in node.get_children():
		if child.get_class() in class_names:
			found += 1
		found += _count_descendants_by_class(child, class_names)
	return found


func _run() -> void:
	await _verify_six_chapter_elite_inventory_and_mounting()
	await _verify_live_chapter_elite_vs_normal_mounting()
	await _verify_elite_aura_behavior_and_accessibility()
	await _verify_projectile_wakes_and_receipts()
	await _verify_beam_corona_and_wall_termination()
	if DisplayServer.get_name() != "headless":
		await _verify_real_gl_render_pixels()

	DECORATIVE_MOTION.enabled = true
	RETIREMENT.retire_tree(root)
	AUDIO_DIRECTOR._stream_cache.clear()
	AUDIO_DIRECTOR._npc_voice_cache.clear()
	await _frames(2)
	_check(await RETIREMENT.drain(self), "audio mixer references drained before exit")

	if failures == 0:
		print("R11_ELITE_PROJECTILE_CRAFT_VALIDATION_PASS checks=%d" % checks)
	else:
		print("R11_ELITE_PROJECTILE_CRAFT_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures])
	call_deferred("quit", 0 if failures == 0 else 1)


func _verify_six_chapter_elite_inventory_and_mounting() -> void:
	var stub := PrefabLevelStub.new()
	root.add_child(stub)
	var total_elites := 0
	var normal_tested := 0
	for chapter_file in EXPECTED_ELITES.keys():
		var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/" + chapter_file))
		_check(raw is Dictionary, chapter_file + " parses cleanly")
		if not (raw is Dictionary):
			continue
		var data: Dictionary = raw
		var profiles: Dictionary = data.get("ai_profiles", {})
		var found_ids: Array[String] = []
		for spawn_v in data.get("enemy_spawns", []):
			if not (spawn_v is Dictionary):
				continue
			var spawn: Dictionary = spawn_v
			var kind := String(spawn.get("kind", "moss_larva"))
			var profile: Dictionary = profiles.get(kind, {})
			if bool(spawn.get("elite", false)):
				var sid := String(spawn.get("id", ""))
				found_ids.append(sid)
				total_elites += 1
				var enemy := LEVEL_RESIDENTS.make_enemy_prefab(stub, spawn, profile)
				var aura := enemy.get_node_or_null(ELITE_AURA.NODE_NAME) as Node2D
				_check(aura != null and aura.get_parent() == enemy, "%s/%s prefab mounts EnemyEliteAura as sibling child" % [chapter_file, sid])
				_check(aura != null and aura.get_index() == 0, "%s/%s aura renders behind sprite at child index 0" % [chapter_file, sid])
				_check(enemy.sprite != null and enemy.sprite.get_child_count() == 0, "%s/%s EnemyActor.sprite remains child-free" % [chapter_file, sid])
				_check(enemy.sprite != null and enemy.sprite.scale == enemy.sprite_base_scale and enemy.sprite.modulate == enemy.visual_modulate, "%s/%s aura leaves sprite transform and modulate untouched" % [chapter_file, sid])
				if aura != null:
					var colliders := _count_descendants_by_class(aura, ["CollisionObject2D", "Area2D", "StaticBody2D", "CharacterBody2D", "RigidBody2D", "CollisionShape2D", "CollisionPolygon2D"])
					var particles := _count_descendants_by_class(aura, ["GPUParticles2D", "CPUParticles2D"])
					_check(colliders == 0 and particles == 0, "%s/%s aura has zero colliders and zero particle nodes" % [chapter_file, sid])
					_check(not aura.is_in_group(VISUAL_POLICY.SECONDARY_GROUP) and not aura.is_in_group(VISUAL_POLICY.CONTACT_GROUP), "%s/%s aura stays outside combat hit-spark and secondary budgets" % [chapter_file, sid])
					var again := ELITE_AURA.ensure_attached(enemy)
					_check(again == aura and enemy.get_children().filter(func(c): return c.name == ELITE_AURA.NODE_NAME).size() == 1, "%s/%s ensure_attached is idempotent" % [chapter_file, sid])
				enemy.free()
			elif normal_tested < 6:
				normal_tested += 1
				var normal_enemy := LEVEL_RESIDENTS.make_enemy_prefab(stub, spawn, profile)
				_check(normal_enemy.get_node_or_null(ELITE_AURA.NODE_NAME) == null, "%s non-elite %s does not mount EnemyEliteAura" % [chapter_file, String(spawn.get("id", ""))])
				normal_enemy.free()
		var expected_list: Array = EXPECTED_ELITES[chapter_file]
		found_ids.sort()
		var expected_sorted := expected_list.duplicate()
		expected_sorted.sort()
		_check(found_ids == expected_sorted, chapter_file + " elite inventory matches expected IDs")
	_check(total_elites == 10, "all 10 campaign elites across 6 chapters verified (%d)" % total_elites)
	stub.free()


func _verify_live_chapter_elite_vs_normal_mounting() -> void:
	var main_scene: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	main_scene.set("config_path", "res://data/demo_ch01_moss_bell_court.json")
	root.add_child(main_scene)
	await preload("res://scripts/world_ready_validation_helper.gd").wait_for(main_scene)
	await _frames(4)
	var elite_count := 0
	var normal_count := 0
	for node in get_nodes_in_group("enemy"):
		if not is_instance_valid(node) or bool(node.get("is_boss")):
			continue
		var aura := node.get_node_or_null(ELITE_AURA.NODE_NAME)
		if bool(node.get("is_elite")):
			elite_count += 1
			_check(aura != null and node.sprite != null and node.sprite.get_child_count() == 0, "live ch01 elite %s has sibling aura and untouched sprite" % String(node.get("spawn_id")))
		else:
			normal_count += 1
			_check(aura == null, "live ch01 normal enemy %s has no elite aura" % String(node.get("spawn_id")))
	_check(elite_count == 2 and normal_count >= 5, "live ch01 spawned both elites and normal enemies (%d elites, %d normals)" % [elite_count, normal_count])
	RETIREMENT.retire_tree(main_scene)
	main_scene.queue_free()
	await _frames(3)


func _verify_elite_aura_behavior_and_accessibility() -> void:
	var host := MotionHost.new()
	var player := MockPlayer.new()
	player.position = Vector2(260, 260)
	player.set_meta("accessibility", {"flash_enabled": true})
	host.player = player
	host.add_child(player)
	player.add_to_group("player")
	root.add_child(host)

	var ground_elite := ENEMY_SCRIPT.new()
	ground_elite.configure({"id": "probe_ground_elite", "kind": "corridor_heavy", "hp": 12, "elite": true}, "", false, {})
	ground_elite.position = Vector2(360, 240)
	host.add_child(ground_elite)
	ground_elite.set_physics_process(false)
	var aura := ELITE_AURA.ensure_attached(ground_elite)
	_check(aura != null, "ground elite probe mounts EnemyEliteAura")
	if aura != null:
		aura.set_process(false)
		DECORATIVE_MOTION.enabled = true
		aura._process(0.05)
		var state_ground: Dictionary = aura.sample_visual_state()
		_check(aura.elapsed > 0.0 and not aura.is_frozen, "visible in-view elite aura advances decorative clock")
		_check(bool(state_ground.ground_ring) and not bool(state_ground.dorsal_halo), "grounded elite renders ground pressure crest ring instead of dorsal halo")
		_check(float(state_ground.max_alpha) > 0.35, "normal flash mode allows rich crimson-gold intensity above reduced-flash cap")

		# Windup & active combat state intensification.
		var base_intensity: float = aura.threat_intensity
		ground_elite.state = "windup"
		for _s in range(10):
			aura._process(0.05)
		var windup_intensity: float = aura.threat_intensity
		ground_elite.state = "active"
		for _s in range(10):
			aura._process(0.05)
		var active_intensity: float = aura.threat_intensity
		_check(windup_intensity > base_intensity + 0.10 and active_intensity > windup_intensity, "crown-thorn aura intensifies during windup and peaks during active state")
		ground_elite.state = "patrol"

		# Overlay, world_loading, ui_input_locked, and DECORATIVE_MOTION freeze checks.
		var frozen_clock: float = aura.elapsed
		host.active_overlay = "map"
		aura._process(0.08)
		_check(is_equal_approx(aura.elapsed, frozen_clock) and aura.is_frozen, "active overlay freezes elite aura decorative clock")
		host.active_overlay = ""
		host.world_loading = true
		aura._process(0.08)
		_check(is_equal_approx(aura.elapsed, frozen_clock) and aura.is_frozen, "world_loading freezes elite aura decorative clock")
		host.world_loading = false
		player.ui_input_locked = true
		aura._process(0.08)
		_check(is_equal_approx(aura.elapsed, frozen_clock) and aura.is_frozen, "ui_input_locked freezes elite aura decorative clock")
		player.ui_input_locked = false
		DECORATIVE_MOTION.enabled = false
		aura._process(0.08)
		_check(is_equal_approx(aura.elapsed, frozen_clock) and aura.is_frozen and aura.visible, "DECORATIVE_MOTION=false freezes elite aura motion while keeping static threat signifier visible")
		DECORATIVE_MOTION.enabled = true
		aura._process(0.05)
		_check(aura.elapsed > frozen_clock, "elite aura resumes cleanly after overlays and reduced-motion clear")

		# Reduced-flash alpha clamp (<= 0.35).
		player.set_meta("accessibility", {"flash_enabled": false})
		aura._process(0.05)
		var state_reduced: Dictionary = aura.sample_visual_state()
		_check(aura.reduced_flash and float(state_reduced.max_alpha) > 0.0 and float(state_reduced.max_alpha) <= ELITE_AURA.REDUCED_FLASH_MAX_ALPHA + 0.001, "reduced flash clamps every elite aura alpha <= 0.35 (got %.3f)" % float(state_reduced.max_alpha))
		player.set_meta("accessibility", {"flash_enabled": true})
		aura._process(0.05)

		# Viewport culling & static-mode re-entry redraw regression (real draw flush, no manual queue_redraw).
		var saved_pos := ground_elite.position
		var cull_clock: float = aura.elapsed
		ground_elite.position = Vector2(90000, 90000)
		aura._process(0.05)
		await _flush_render_frame()
		_check(aura.offscreen_culled and not aura.visible and is_equal_approx(aura.elapsed, cull_clock) and is_zero_approx(aura.last_max_drawn_alpha), "offscreen elite aura hides, freezes, and clears drawn alpha without manual redraw")
		# Waking residency while still off-screen must keep aura hidden and culled.
		ground_elite.set_meta("world_residency_active", false)
		aura._process(0.05)
		ground_elite.set_meta("world_residency_active", true)
		aura._process(0.05)
		await _flush_render_frame()
		_check(aura.offscreen_culled and not aura.visible and is_zero_approx(aura.last_max_drawn_alpha), "residency wake while still off-screen keeps elite aura hidden and culled")
		ground_elite.position = saved_pos
		aura._process(0.05)
		await _flush_render_frame()
		_check(not aura.offscreen_culled and aura.visible and aura.last_max_drawn_alpha > 0.35, "returning to viewport restores elite aura visibility and real drawn alpha")

		# Full on-screen -> off-screen -> re-enter cycle under DECORATIVE_MOTION.enabled = false (no state change, no manual queue_redraw).
		DECORATIVE_MOTION.enabled = false
		aura._process(0.05)
		await _flush_render_frame()
		_check(aura.visible and not aura.offscreen_culled and aura.last_max_drawn_alpha > 0.35, "static mode (DECORATIVE_MOTION=false) draws visible elite aura on-screen")
		var static_clock: float = aura.elapsed
		ground_elite.position = Vector2(90000, 90000)
		aura._process(0.05)
		await _flush_render_frame()
		_check(aura.offscreen_culled and not aura.visible and is_zero_approx(aura.last_max_drawn_alpha), "static mode off-screen culling hides aura and clears last_max_drawn_alpha")
		ground_elite.position = saved_pos
		aura._process(0.05)
		await _flush_render_frame()
		_check(not aura.offscreen_culled and aura.visible and aura.is_frozen and is_equal_approx(aura.elapsed, static_clock) and aura.last_max_drawn_alpha > 0.35 and aura.ground_ring_visible, "static mode viewport re-entry automatically redraws elite aura without manual queue_redraw (alpha=%.3f)" % aura.last_max_drawn_alpha)

		# Elite spawned off-screen under DECORATIVE_MOTION=false also draws on first viewport entry.
		var offscreen_spawn := ENEMY_SCRIPT.new()
		offscreen_spawn.configure({"id": "probe_offscreen_static_elite", "kind": "corridor_heavy", "hp": 12, "elite": true}, "", false, {})
		offscreen_spawn.position = Vector2(90000, 90000)
		host.add_child(offscreen_spawn)
		offscreen_spawn.set_physics_process(false)
		var offscreen_aura := ELITE_AURA.ensure_attached(offscreen_spawn)
		_check(offscreen_aura != null, "off-screen static elite mounts EnemyEliteAura")
		if offscreen_aura != null:
			offscreen_aura.set_process(false)
			offscreen_aura._process(0.05)
			await _flush_render_frame()
			_check(offscreen_aura.offscreen_culled and not offscreen_aura.visible and is_zero_approx(offscreen_aura.last_max_drawn_alpha), "off-screen spawned elite stays hidden with zero drawn alpha")
			offscreen_spawn.position = saved_pos
			offscreen_aura._process(0.05)
			await _flush_render_frame()
			_check(not offscreen_aura.offscreen_culled and offscreen_aura.visible and offscreen_aura.last_max_drawn_alpha > 0.35, "off-screen spawned elite draws immediately upon first viewport entry under DECORATIVE_MOTION=false")
		offscreen_spawn.queue_free()
		DECORATIVE_MOTION.enabled = true
		aura._process(0.05)

		# Residency suspension.
		ground_elite.set_meta("world_residency_active", false)
		aura._process(0.05)
		_check(not aura.visible and aura.is_frozen, "inactive world residency hides and freezes elite aura")
		ground_elite.set_meta("world_residency_active", true)
		aura._process(0.05)
		_check(aura.visible, "active world residency restores elite aura visibility")

		# Death fade-out on actor.dying and actor.hp <= 0.
		ground_elite.dying = true
		aura._process(0.10)
		_check(aura.fade_alpha < 1.0 and aura.fade_alpha > 0.0, "dying elite smoothly fades aura alpha")
		for _step in range(8):
			aura._process(0.06)
		_check(is_zero_approx(aura.fade_alpha) and not aura.visible, "dying elite fades aura completely to zero and hides")
		ground_elite.dying = false
		ground_elite.hp = 0
		aura.fade_alpha = 1.0
		for _step in range(10):
			aura._process(0.06)
		_check(is_zero_approx(aura.fade_alpha) and not aura.visible, "zero-HP elite also fades aura cleanly out")

	# Flying elite dorsal halo replacement.
	var flyer_elite := ENEMY_SCRIPT.new()
	flyer_elite.configure({"id": "probe_flyer_elite", "kind": "wax_bee", "hp": 10, "elite": true, "locomotion": "flight"}, "", false, {"locomotion": "flight", "hover_height": 110.0})
	flyer_elite.position = Vector2(460, 260)
	host.add_child(flyer_elite)
	flyer_elite.set_physics_process(false)
	var flyer_aura := ELITE_AURA.ensure_attached(flyer_elite)
	_check(flyer_aura != null, "flying elite mounts EnemyEliteAura")
	if flyer_aura != null:
		flyer_aura.set_process(false)
		flyer_aura._process(0.05)
		var state_flyer: Dictionary = flyer_aura.sample_visual_state()
		_check(not bool(state_flyer.ground_ring) and bool(state_flyer.dorsal_halo), "high flying elite hides ground ring and renders faint dorsal halo")

	# Boss must never mount EnemyEliteAura.
	var boss := ENEMY_SCRIPT.new()
	boss.configure({"id": "probe_boss", "kind": "rust_crown_guardian", "hp": 30, "elite": true}, "", true, {})
	host.add_child(boss)
	boss.set_physics_process(false)
	_check(ELITE_AURA.ensure_attached(boss) == null and boss.get_node_or_null(ELITE_AURA.NODE_NAME) == null, "boss never mounts EnemyEliteAura")

	RETIREMENT.retire_tree(host)
	host.queue_free()
	await _frames(2)


func _verify_projectile_wakes_and_receipts() -> void:
	var host := MotionHost.new()
	var player := MockPlayer.new()
	player.position = Vector2(900, 300)
	player.set_meta("accessibility", {"flash_enabled": true})
	host.player = player
	host.add_child(player)
	player.add_to_group("player")
	root.add_child(host)

	# 1. Moving blockable projectile fills zero-GC 7-point ring buffer and draws wake.
	var shot := ATTACK_EFFECT.new()
	shot.effect_kind = "projectile"
	shot.skin = "bolt"
	shot.radius = 12.0
	shot.velocity = Vector2(360.0, 0.0)
	shot.heading = Vector2.RIGHT
	shot.duration = 2.0
	shot.position = Vector2(100, 200)
	shot.set_meta("blockable", true)
	host.add_child(shot)
	shot.set_physics_process(false)
	for _i in range(10):
		shot._physics_process(0.03)
	_check(shot.trail_point_count() == ATTACK_EFFECT.TRAIL_CAPACITY, "projectile trail ring buffer caps cleanly at 7 points (%d)" % shot.trail_point_count())
	var normal_wake_a: float = shot.wake_peak_alpha()
	_check(normal_wake_a > 0.35, "moving projectile renders visible tapered motion-wake (alpha=%.2f)" % normal_wake_a)

	# 2. Unblockable projectile differentiates with crimson rim & reduced-flash clamping.
	var unblockable := ATTACK_EFFECT.new()
	unblockable.effect_kind = "projectile"
	unblockable.skin = "blade"
	unblockable.radius = 12.0
	unblockable.velocity = Vector2(360.0, 0.0)
	unblockable.heading = Vector2.RIGHT
	unblockable.duration = 2.0
	unblockable.position = Vector2(100, 260)
	unblockable.set_meta("blockable", false)
	host.add_child(unblockable)
	unblockable.set_physics_process(false)
	for _i in range(4):
		unblockable._physics_process(0.03)
	var unblockable_normal_a: float = unblockable.wake_peak_alpha()
	player.set_meta("accessibility", {"flash_enabled": false})
	var unblockable_reduced_a: float = unblockable.wake_peak_alpha()
	_check(unblockable_normal_a > 0.55 and unblockable_reduced_a > 0.0 and unblockable_reduced_a <= 0.42, "unblockable projectile renders crimson rim and clamps under reduced flash (%.2f -> %.2f)" % [unblockable_normal_a, unblockable_reduced_a])
	player.set_meta("accessibility", {"flash_enabled": true})

	# 3. Moving wave records motion-wake points without breaking _hits_player.
	var wave := ATTACK_EFFECT.new()
	wave.effect_kind = "wave"
	wave.skin = "surge"
	wave.radius = 16.0
	wave.velocity = Vector2(280.0, 0.0)
	wave.heading = Vector2.RIGHT
	wave.duration = 2.0
	wave.position = Vector2(120, 320)
	wave.set_meta("blockable", false)
	host.add_child(wave)
	wave.set_physics_process(false)
	for _i in range(4):
		wave._physics_process(0.05)
	_check(wave.trail_point_count() >= 2 and wave.wake_peak_alpha() > 0.25, "moving ground wave records trail ring buffer and draws wake")
	_check(wave._hits_player(wave.global_position + Vector2(38.5, 0.0)) and not wave._hits_player(wave.global_position + Vector2(39.5, 0.0)), "wave _hits_player geometry remains unchanged")

	# 4. shared_wound_receipt & return_leg_wound_receipt remain 100% preserved.
	player.position = Vector2(300, 342)
	player.hits = 0
	player.damage_taken = 0
	var shared_receipt: Array[bool] = [false]
	var sibling_a := ATTACK_EFFECT.new()
	sibling_a.effect_kind = "projectile"
	sibling_a.radius = 12.0
	sibling_a.damage = 2
	sibling_a.velocity = Vector2(120.0, 0.0)
	sibling_a.heading = Vector2.RIGHT
	sibling_a.duration = 2.0
	sibling_a.position = Vector2(298, 300)
	sibling_a.shared_wound_receipt = shared_receipt
	host.add_child(sibling_a)
	sibling_a.set_physics_process(false)

	var sibling_b := ATTACK_EFFECT.new()
	sibling_b.effect_kind = "projectile"
	sibling_b.radius = 12.0
	sibling_b.damage = 2
	sibling_b.velocity = Vector2(120.0, 0.0)
	sibling_b.heading = Vector2.RIGHT
	sibling_b.duration = 2.0
	sibling_b.position = Vector2(298, 300)
	sibling_b.shared_wound_receipt = shared_receipt
	host.add_child(sibling_b)
	sibling_b.set_physics_process(false)

	sibling_a._physics_process(0.01)
	sibling_b._physics_process(0.01)
	_check(player.hits == 1 and player.damage_taken == 2 and shared_receipt[0], "shared_wound_receipt prevents duplicate wounds from sibling projectiles")

	# Returning key with return_leg_wound_receipt.
	var caster := Node2D.new()
	caster.position = Vector2(100, 300)
	host.add_child(caster)
	var return_receipt: Array[bool] = [false]
	var key_shot := ATTACK_EFFECT.new()
	key_shot.effect_kind = "projectile"
	key_shot.skin = "key"
	key_shot.radius = 12.0
	key_shot.damage = 1
	key_shot.returning = true
	key_shot.turn_after = 0.2
	key_shot.return_cruise_speed = 240.0
	key_shot.heading = Vector2.RIGHT
	key_shot.velocity = Vector2(-240.0, 0.0)
	key_shot.age = 0.4
	key_shot.duration = 2.0
	key_shot.owner_actor = caster
	key_shot.shared_wound_receipt = shared_receipt
	key_shot.return_leg_wound_receipt = return_receipt
	key_shot.position = Vector2(302, 300)
	host.add_child(key_shot)
	key_shot.set_physics_process(false)
	key_shot._physics_process(0.01)
	_check(player.hits == 2 and return_receipt[0], "return_leg_wound_receipt permits returning leg contact cleanly")

	shot.cancel()
	unblockable.cancel()
	wave.cancel()
	sibling_a.cancel()
	sibling_b.cancel()
	key_shot.cancel()
	host.queue_free()
	await _frames(2)


func _verify_beam_corona_and_wall_termination() -> void:
	var host := MotionHost.new()
	var player := MockPlayer.new()
	player.position = Vector2(900, 600)
	player.set_meta("accessibility", {"flash_enabled": true})
	host.player = player
	host.add_child(player)
	player.add_to_group("player")
	root.add_child(host)

	# Unclipped beam: corona draws, wall impact star does NOT draw.
	var open_beam := ATTACK_EFFECT.new()
	open_beam.effect_kind = "beam"
	open_beam.skin = "steam"
	open_beam.radius = 14.0
	open_beam.length = 320.0
	open_beam.beam_max_length = 320.0
	open_beam.heading = Vector2.RIGHT
	open_beam.arm_delay = 0.2
	open_beam.duration = 1.2
	open_beam.position = Vector2(100, 200)
	host.add_child(open_beam)
	open_beam.set_physics_process(false)
	open_beam._physics_process(0.3)
	_check(not open_beam.is_beam_wall_clipped() and open_beam.beam_corona_peak_alpha() > 0.4, "unclipped live beam draws layered corona without false wall-impact flare")

	# Wall-clipped beam against real StaticBody2D wall.
	var wall := StaticBody2D.new()
	wall.position = Vector2(240, 200)
	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(20, 200)
	col.shape = rect
	wall.add_child(col)
	host.add_child(wall)
	await _frames(2)

	var clipped_beam := ATTACK_EFFECT.new()
	clipped_beam.effect_kind = "beam"
	clipped_beam.skin = "steam"
	clipped_beam.radius = 14.0
	clipped_beam.length = 320.0
	clipped_beam.beam_max_length = 320.0
	clipped_beam.heading = Vector2.RIGHT
	clipped_beam.arm_delay = 0.2
	clipped_beam.duration = 1.2
	clipped_beam.position = Vector2(100, 200)
	host.add_child(clipped_beam)
	clipped_beam.set_physics_process(false)
	clipped_beam._physics_process(0.3)
	var normal_corona_a: float = clipped_beam.beam_corona_peak_alpha()
	_check(clipped_beam.is_beam_wall_clipped() and is_equal_approx(clipped_beam.length, 130.0), "wall clips live beam reach cleanly to rock face (len=%.1f)" % clipped_beam.length)
	_check(normal_corona_a > 0.6, "wall-clipped beam renders termination star and sparks at impact point")
	_check(clipped_beam._hits_player(Vector2(220, 200)) and not clipped_beam._hits_player(Vector2(260, 200)), "wall-clipped beam _hits_player stops strictly at wall")

	# Reduced flash clamps beam corona & wall termination intensity.
	player.set_meta("accessibility", {"flash_enabled": false})
	var reduced_corona_a: float = clipped_beam.beam_corona_peak_alpha()
	_check(reduced_corona_a < normal_corona_a and reduced_corona_a <= 0.56, "reduced flash clamps beam corona and wall-impact flare (%.2f -> %.2f)" % [normal_corona_a, reduced_corona_a])

	open_beam.cancel()
	clipped_beam.cancel()
	host.queue_free()
	await _frames(2)


func _verify_real_gl_render_pixels() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(520, 320)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)

	var host := MotionHost.new()
	view.add_child(host)
	var bg := Polygon2D.new()
	bg.polygon = PackedVector2Array([Vector2.ZERO, Vector2(520, 0), Vector2(520, 320), Vector2(0, 320)])
	bg.color = Color(0.05, 0.06, 0.08, 1.0)
	bg.z_index = -20
	host.add_child(bg)

	var player := MockPlayer.new()
	player.position = Vector2(480, 280)
	player.set_meta("accessibility", {"flash_enabled": true})
	host.player = player
	host.add_child(player)
	player.add_to_group("player")

	# 1. Elite aura alone (empty sprite hidden) verifies non-background pixels rendered by aura.
	var elite := ENEMY_SCRIPT.new()
	elite.configure({"id": "gl_elite", "kind": "corridor_heavy", "hp": 12, "elite": true}, "", false, {})
	elite.position = Vector2(120, 180)
	host.add_child(elite)
	elite.set_physics_process(false)
	if elite.sprite != null:
		elite.sprite.visible = false
	var aura := ELITE_AURA.ensure_attached(elite)
	aura.set_process(false)
	aura._process(0.05)

	# 2. Moving projectile wake.
	var shot := ATTACK_EFFECT.new()
	shot.effect_kind = "projectile"
	shot.skin = "bolt"
	shot.radius = 12.0
	shot.velocity = Vector2(420.0, 0.0)
	shot.heading = Vector2.RIGHT
	shot.duration = 2.0
	shot.position = Vector2(200, 120)
	shot.set_meta("blockable", false)
	host.add_child(shot)
	shot.set_physics_process(false)
	for _i in range(6):
		shot._physics_process(0.03)

	# 3. Wall-clipped beam termination star.
	var beam := ATTACK_EFFECT.new()
	beam.effect_kind = "beam"
	beam.skin = "thorn"
	beam.radius = 12.0
	beam.length = 120.0
	beam.beam_max_length = 300.0
	beam.heading = Vector2.RIGHT
	beam.arm_delay = 0.0
	beam.duration = 2.0
	beam.age = 0.2
	beam.position = Vector2(240, 220)
	host.add_child(beam)
	beam.set_physics_process(false)
	beam.queue_redraw()

	await _flush_render_frame()
	await _flush_render_frame()
	var img := view.get_texture().get_image()

	var aura_lit := _count_lit_pixels(img, Rect2i(65, 110, 110, 125), bg.color)
	var wake_lit := _count_lit_pixels(img, Rect2i(205, 100, 60, 40), bg.color)
	var impact_lit := _count_lit_pixels(img, Rect2i(340, 196, 36, 48), bg.color)
	_check(aura_lit >= 60 and aura.last_max_drawn_alpha > 0.35, "real GL renders visible elite silk-ember aura pixels (%d)" % aura_lit)
	_check(wake_lit >= 35 and shot.last_wake_alpha > 0.35, "real GL renders visible projectile tapered wake pixels (%d)" % wake_lit)
	_check(impact_lit >= 40 and beam.last_beam_wall_impact_drawn and beam.last_beam_corona_alpha > 0.6, "real GL renders visible wall-clipped beam termination flare pixels (%d)" % impact_lit)

	# Verify real GL reduced-flash draw pass clamps aura alpha <= 0.35.
	player.set_meta("accessibility", {"flash_enabled": false})
	aura._process(0.05)
	aura.queue_redraw()
	shot.queue_redraw()
	beam.queue_redraw()
	await _flush_render_frame()
	await _flush_render_frame()
	_check(aura.last_max_drawn_alpha > 0.0 and aura.last_max_drawn_alpha <= ELITE_AURA.REDUCED_FLASH_MAX_ALPHA + 0.001, "real GL reduced-flash _draw clamps elite aura <= 0.35 (got %.3f)" % aura.last_max_drawn_alpha)
	_check(shot.last_wake_alpha <= 0.42 and beam.last_beam_corona_alpha <= 0.58, "real GL reduced-flash _draw clamps projectile wake and beam corona")

	# Verify real GL pixels clear on offscreen cull and redraw on viewport re-entry under DECORATIVE_MOTION=false (no manual queue_redraw).
	player.set_meta("accessibility", {"flash_enabled": true})
	DECORATIVE_MOTION.enabled = false
	aura._process(0.05)
	await _flush_render_frame()
	var saved_gl_pos := elite.position
	elite.position = Vector2(90000, 90000)
	aura._process(0.05)
	await _flush_render_frame()
	var img_culled := view.get_texture().get_image()
	var culled_lit := _count_lit_pixels(img_culled, Rect2i(65, 110, 110, 125), bg.color)
	_check(not aura.visible and aura.offscreen_culled and culled_lit == 0, "real GL off-screen cull clears elite aura pixels completely (%d)" % culled_lit)
	elite.position = saved_gl_pos
	aura._process(0.05)
	await _flush_render_frame()
	var img_reentered := view.get_texture().get_image()
	var reentered_lit := _count_lit_pixels(img_reentered, Rect2i(65, 110, 110, 125), bg.color)
	_check(aura.visible and not aura.offscreen_culled and reentered_lit >= 60 and aura.last_max_drawn_alpha > 0.35, "real GL static-mode viewport re-entry redraws elite aura pixels without manual queue_redraw (%d)" % reentered_lit)
	DECORATIVE_MOTION.enabled = true

	shot.cancel()
	beam.cancel()
	RETIREMENT.retire_tree(view)
	view.queue_free()
	await _frames(2)


func _count_lit_pixels(img: Image, region: Rect2i, bg_color: Color) -> int:
	var lit := 0
	var clamped := region.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	for y in range(clamped.position.y, clamped.end.y):
		for x in range(clamped.position.x, clamped.end.x):
			var c := img.get_pixel(x, y)
			if absf(c.r - bg_color.r) + absf(c.g - bg_color.g) + absf(c.b - bg_color.b) > 0.08:
				lit += 1
	return lit
