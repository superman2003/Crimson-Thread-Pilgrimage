extends SceneTree
## End-to-end validation for R8-2 Silksong-style non-harmful kinetic gimmicks
## (`godot/scripts/kinetic_gimmicks.gd`) and Ch01/Ch02 high/lateral routes.

const RETIRE := preload("res://scripts/audio_retirement.gd")
const AUDIO := preload("res://scripts/audio_director.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const READY := preload("res://scripts/world_ready_validation_helper.gd")
const GIMMICKS := preload("res://scripts/kinetic_gimmicks.gd")

const CH01_PATH := "res://data/demo_ch01_moss_bell_court.json"
const CH02_PATH := "res://data/demo_ch02_rain_foundry_canal.json"

var checks := 0
var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		push_error("KINETIC_CH01_CH02_FAIL: " + label)


func frames(n: int = 1) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func release_inputs() -> void:
	for action in ["move_left", "move_right", "jump", "dash", "attack", "aim_up", "aim_down", "interact"]:
		if InputMap.has_action(action):
			Input.action_release(action)


func freeze_enemies(scene: Node) -> void:
	for enemy in get_nodes_in_group("enemy"):
		if is_instance_valid(enemy) and LEVEL_HOST.of(enemy) == scene:
			enemy.set_physics_process(false)
			if enemy is Area2D:
				(enemy as Area2D).monitoring = false
			if enemy is CanvasItem:
				(enemy as CanvasItem).visible = false


func instantiate_chapter(path: String) -> Node2D:
	var scene: Node2D = load("res://scenes/Main.tscn").instantiate()
	scene.config_path = path
	root.add_child(scene)
	await READY.wait_for(scene)
	await frames(8)
	freeze_enemies(scene)
	return scene


func retire_scene(scene: Node) -> void:
	release_inputs()
	RETIRE.retire_tree(scene)
	scene.queue_free()
	await frames(5)
	AUDIO._stream_cache.clear()
	AUDIO._npc_voice_cache.clear()
	check(await RETIRE.drain(self), "audio ownership retires cleanly with zero pending streams")


func run() -> void:
	root.size = Vector2i(1280, 720)
	AudioServer.set_bus_mute(0, true)

	await validate_ch01()
	await validate_ch02()
	await validate_world_staging_isolation()

	release_inputs()
	await frames(2)
	if failures.is_empty():
		print("KINETIC_GIMMICKS_CH01_CH02_VALIDATION_PASS checks=%d failures=0" % checks)
		quit(0)
	else:
		print("KINETIC_GIMMICKS_CH01_CH02_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures.size()])
		quit(1)


func check_trap_free_invariants(scene: Node2D, expected_theme: String, expected_count: int, prefix: String) -> Node2D:
	check(scene.config.get("hazards", []).is_empty(), prefix + " keeps hazards array empty")
	check(scene.config.get("traps", []).is_empty(), prefix + " keeps legacy traps array empty")
	check(int(scene.hazard_total) == 0, prefix + " reports zero hazard_total")
	check(get_nodes_in_group("hazard").is_empty(), prefix + " creates zero hazard group nodes")
	check(get_nodes_in_group("pogo_surface").is_empty(), prefix + " creates zero pogo_surface group nodes")

	var container := LEVEL_HOST.find(scene, "KineticGimmicks") as Node2D
	check(is_instance_valid(container) and container.is_in_group(GIMMICKS.CONTAINER_GROUP),
		prefix + " mounts KineticGimmicks container via level_scenery.background_shade")
	if not is_instance_valid(container):
		return null
	check(String(container.get("theme_id")) == expected_theme,
		prefix + " normalizes theme_id to " + expected_theme)
	var list: Array = container.get("gimmicks")
	check(list.size() == expected_count,
		prefix + " instantiates all %d authored kinetic_gimmicks (got %d)" % [expected_count, list.size()])
	for g in list:
		check(is_instance_valid(g) and g.is_in_group(GIMMICKS.GIMMICK_GROUP),
			prefix + " gimmick " + String(g.name) + " joins kinetic_gimmick group")
		check(not g.is_in_group("hazard") and not g.is_in_group("pogo_surface"),
			prefix + " gimmick " + String(g.name) + " stays out of hazard and pogo_surface groups")
	return container


func validate_ch01() -> void:
	var scene := await instantiate_chapter(CH01_PATH)
	var player: CharacterBody2D = scene.player
	player.feel = null
	player.hp = player.max_hp

	var container := check_trap_free_invariants(scene, "moss_cavern", 6, "Ch01")
	if container == null:
		await retire_scene(scene)
		return

	# 1. Verify all 5 kinetic gimmick kinds exist in Ch01
	for k in ["resonance_bell_gate", "swinging_bell_platform", "steam_updraft", "waterwheel_float_bridge", "flip_plate"]:
		check(not container.get_gimmicks_by_kind(k).is_empty(), "Ch01 authors kinetic gimmick kind: " + k)

	# 2. Test ResonanceBellGate ("ch01_belfry_resonance_gate") - 4.5s open window, wave rings, tremor, anti-crush
	var bell_gate: Node2D = container.get_gimmick("ch01_belfry_resonance_gate")
	check(is_instance_valid(bell_gate), "Ch01 locates ch01_belfry_resonance_gate")
	if is_instance_valid(bell_gate):
		check(is_equal_approx(float(bell_gate.open_seconds), 4.5), "Ch01 resonance gate configures exact 4.5s open_seconds")
		check(not bell_gate.is_open and bell_gate.gate_body.collision_layer == 1, "Ch01 resonance gate starts closed and solid")
		var probe_start := Vector2(bell_gate.closed_rect.position.x - 24.0, bell_gate.closed_rect.end.y)
		var blocked_when_closed := player.test_move(Transform2D(0.0, probe_start), Vector2(36.0, 0.0))
		check(blocked_when_closed, "Ch01 closed resonance gate physically blocks horizontal passage")

		# Place player on hg_rafter_c beside Mother Bell and slash rightward
		player.global_position = bell_gate.bell_position + Vector2(-46.0, 38.0)
		player.velocity = Vector2.ZERO
		player.facing = 1
		player.attack_timer = 0.0
		player.attack_cancel_lock = 0.0
		await frames(2)
		player._start_attack(&"attack_1", false, Vector2.RIGHT)
		for _tick in 10:
			await frames(1)
			if bell_gate.is_open:
				break
		check(bell_gate.strike_count >= 1 and bell_gate.is_open, "Ch01 needle slash on bronze Mother Bell opens distant resonance gate")
		check(bell_gate.wave_rings.size() >= 1, "Ch01 Mother Bell strike emits golden soundwave rings")
		check(bell_gate.open_timer > 4.1 and bell_gate.open_timer <= 4.5, "Ch01 resonance gate starts ~4.5s countdown")
		check(bell_gate.gate_body.collision_layer == 0 and bell_gate.gate_shape.disabled, "Ch01 opened resonance gate removes collision barrier")
		var blocked_when_open := player.test_move(Transform2D(0.0, probe_start), Vector2(36.0, 0.0))
		check(not blocked_when_open, "Ch01 opened resonance gate allows unobstructed player passage")

		# Fast-forward into final countdown window to verify overtone tremor
		bell_gate.open_timer = 0.85
		await frames(3)
		check(bell_gate.is_countdown_trembling() and bell_gate.tremor_intensity > 1.0,
			"Ch01 resonance gate exhibits countdown overtone tremor before closing")

		# Anti-crush / non-harmful threshold hold when player stands inside doorway as timer expires
		player.global_position = Vector2(bell_gate.closed_rect.get_center().x, bell_gate.closed_rect.end.y)
		player.velocity = Vector2.ZERO
		bell_gate.open_timer = 0.02
		await frames(4)
		check(bell_gate.closing_held_by_player and bell_gate.is_open and player.hp == player.max_hp,
			"Ch01 resonance gate holds open harmlessly if player stands in doorway at expiry")

		# Step clear onto high belfry alcove and confirm gate latches shut & collectible is reachable
		player.global_position = Vector2(3936.0, 2368.0)
		player.velocity = Vector2.ZERO
		await frames(6)
		check(not bell_gate.is_open and bell_gate.gate_body.collision_layer == 1,
			"Ch01 resonance gate latches closed cleanly once player clears doorway")
		check(player.is_on_floor() and player.hp == player.max_hp,
			"Ch01 high belfry alcove kg_ch01_belfry_alcove supports player cleanly with zero damage")
		check(int(scene.inventory_counts.get("moss_chitin", 0)) >= 4,
			"Ch01 high belfry alcove rewards optional exploration moss_chitin bundle")

	# 3. Test SwingingBellPlatform ("ch01_hub_swing_bell") - idle sway, directional slash swing, rider carry
	var swing_bell: Node2D = container.get_gimmick("ch01_hub_swing_bell")
	check(is_instance_valid(swing_bell) and swing_bell.platform_body is AnimatableBody2D,
		"Ch01 ch01_hub_swing_bell uses AnimatableBody2D deck")
	if is_instance_valid(swing_bell):
		check(absf(swing_bell.swing_angle) <= deg_to_rad(8.0), "Ch01 swinging bell platform begins in gentle idle sway")
		# Stand on deck and slash rightward
		player.global_position = swing_bell.platform_body.position + Vector2(0.0, -1.0)
		player.velocity = Vector2.ZERO
		await frames(4)
		check(player.is_on_floor(), "Ch01 player stands solidly on swinging bell platform deck")
		player.facing = 1
		player.attack_timer = 0.0
		player.attack_cancel_lock = 0.0
		player._start_attack(&"attack_1", false, Vector2.RIGHT)
		var max_east_dx := 0.0
		var min_deck_y: float = float(swing_bell.platform_body.position.y)
		for _tick in 26:
			await frames(1)
			max_east_dx = maxf(max_east_dx, swing_bell.platform_body.position.x - swing_bell.pivot.x)
			min_deck_y = minf(min_deck_y, swing_bell.platform_body.position.y)
		check(swing_bell.strike_count >= 1 and swing_bell.last_strike_dir > 0.0,
			"Ch01 rightward slash registers directional strike on swinging bell platform")
		check(max_east_dx > 52.0 and min_deck_y < swing_bell.pivot.y + swing_bell.arm_length - 10.0,
			"Ch01 swinging bell platform arcs strongly along rightward slash and gains upward elevation (dx=%.1f)" % max_east_dx)
		check(absf(player.global_position.x - swing_bell.platform_body.position.x) < 42.0 and player.hp == player.max_hp,
			"Ch01 swinging bell platform carries standing rider along the pendulum arc harmlessly")

		# Now slash leftward from beside/on platform and verify westward swing
		await frames(12)
		player.global_position = swing_bell.platform_body.position + Vector2(0.0, -1.0)
		player.velocity = Vector2.ZERO
		player.facing = -1
		player.attack_timer = 0.0
		player.attack_cancel_lock = 0.0
		await frames(2)
		player._start_attack(&"attack_1", false, Vector2.LEFT)
		var min_west_dx := 0.0
		for _tick in 28:
			await frames(1)
			min_west_dx = minf(min_west_dx, swing_bell.platform_body.position.x - swing_bell.pivot.x)
		check(swing_bell.last_strike_dir < 0.0 and min_west_dx < -48.0,
			"Ch01 leftward slash swings bell platform strongly westward (dx=%.1f)" % min_west_dx)

	# 4. Test FlipPlate ("ch01_rafter_flip_plate") - stable -> warn click tremor -> 1.2s flip -> reset
	var flip_plate: Node2D = container.get_gimmick("ch01_rafter_flip_plate")
	check(is_instance_valid(flip_plate), "Ch01 locates ch01_rafter_flip_plate")
	if is_instance_valid(flip_plate):
		check(is_equal_approx(float(flip_plate.flip_seconds), 1.2), "Ch01 flip_plate configures exact 1.2s flip_seconds")
		flip_plate.set_cycle_time(0.2)
		player.global_position = Vector2(flip_plate.plate_rect.get_center().x, flip_plate.plate_rect.position.y - 1.0)
		player.velocity = Vector2.ZERO
		await frames(5)
		check(flip_plate.state == "stable" and flip_plate.is_solid and player.is_on_floor(),
			"Ch01 flip_plate physically supports standing player during stable phase")

		# Enter pre-flip warning window
		flip_plate.set_cycle_time(flip_plate.stable_seconds + 0.25)
		await frames(3)
		check(flip_plate.state == "warn" and flip_plate.is_solid and flip_plate.tremor_offset.length() > 0.05 and player.is_on_floor(),
			"Ch01 flip_plate emits clicking warning tremor while keeping footing solid before flipping")

		# Cross into 1.2s flipped phase -> player drops cleanly without damage
		flip_plate.set_cycle_time(flip_plate.stable_seconds + flip_plate.warn_seconds - 0.03)
		await frames(14)
		check(flip_plate.state == "flipped" and not flip_plate.is_solid and flip_plate.plate_body.collision_layer == 0,
			"Ch01 flip_plate disables solid deck during 1.2s flipped window")
		check(player.global_position.y > flip_plate.plate_rect.end.y + 18.0 and player.hp == player.max_hp,
			"Ch01 player drops harmlessly when flip_plate rotates open")

		# Verify automatic reset after 1.2s flip duration
		flip_plate.set_cycle_time(flip_plate.stable_seconds + flip_plate.warn_seconds + 1.22)
		await frames(4)
		check(flip_plate.state == "stable" and flip_plate.is_solid and flip_plate.plate_body.collision_layer == 1 and absf(flip_plate.plate_angle) < 0.2,
			"Ch01 flip_plate resets to horizontal solid state right after 1.2s")

	# Verify Ch01 Gear Terrace loft perch
	player.global_position = Vector2(5200.0, 3565.0)
	player.velocity = Vector2.ZERO
	await frames(5)
	check(player.is_on_floor() and player.hp == player.max_hp, "Ch01 kg_ch01_gear_loft supports player cleanly")

	await retire_scene(scene)


func validate_ch02() -> void:
	var scene := await instantiate_chapter(CH02_PATH)
	var player: CharacterBody2D = scene.player
	player.feel = null
	player.hp = player.max_hp

	var container := check_trap_free_invariants(scene, "rain_foundry", 6, "Ch02")
	if container == null:
		await retire_scene(scene)
		return

	for k in ["resonance_bell_gate", "swinging_bell_platform", "steam_updraft", "waterwheel_float_bridge", "flip_plate"]:
		check(not container.get_gimmicks_by_kind(k).is_empty(), "Ch02 authors kinetic gimmick kind: " + k)

	# 1. Test SteamUpdraft ("ch02_valve_steam_updraft") - exact 2.6s open / 1.4s charge & passive vs cloak-glide lift
	var steam: Node2D = container.get_gimmick("ch02_valve_steam_updraft")
	check(is_instance_valid(steam), "Ch02 locates ch02_valve_steam_updraft")
	if is_instance_valid(steam):
		check(is_equal_approx(float(steam.open_seconds), 2.6) and is_equal_approx(float(steam.charge_seconds), 1.4),
			"Ch02 steam_updraft configures exact 2.6s open / 1.4s charge cycle")
		check(is_equal_approx(float(steam.cycle_duration()), 4.0), "Ch02 steam_updraft total cycle equals 4.0s")

		# Charging window (2.6s..4.0s): no upward lift
		steam.set_cycle_time(2.9)
		player.global_position = Vector2(steam.updraft_rect.get_center().x, steam.updraft_rect.end.y - 40.0)
		player.velocity = Vector2.ZERO
		await frames(6)
		check(not steam.is_venting and steam.charge_ratio > 0.1 and player.velocity.y > 0.0,
			"Ch02 steam_updraft builds pressure during 1.4s charge phase without lifting player")

		# Active venting window (0.0s..2.6s) passive entry lift
		steam.set_cycle_time(0.15)
		var start_y: float = float(steam.updraft_rect.end.y) - 26.0
		player.global_position = Vector2(steam.updraft_rect.get_center().x, start_y)
		player.velocity = Vector2(0.0, 140.0)
		player.air_jump_available = false
		var passive_min_vy := 0.0
		for _tick in 22:
			await frames(1)
			passive_min_vy = minf(passive_min_vy, player.velocity.y)
		var passive_rise: float = start_y - player.global_position.y
		check(steam.is_venting and passive_min_vy < -320.0 and passive_rise > 95.0,
			"Ch02 steam_updraft arrests fall and lifts airborne player steadily upward (rise=%.1f, vy=%.1f)" % [passive_rise, passive_min_vy])
		check(player.air_jump_available and player.hp == player.max_hp,
			"Ch02 steam_updraft refreshes air jump and deals zero damage")

		# Cloak-glide (holding jump) achieves stronger upward lift than passive entry
		steam.set_cycle_time(0.15)
		player.global_position = Vector2(steam.updraft_rect.get_center().x, start_y)
		player.velocity = Vector2(0.0, 140.0)
		player.set_meta("cloak_glide_override", true)
		var glide_min_vy := 0.0
		for _tick in 22:
			await frames(1)
			glide_min_vy = minf(glide_min_vy, player.velocity.y)
		player.remove_meta("cloak_glide_override")
		check(glide_min_vy < passive_min_vy - 60.0,
			"Ch02 cloak-gliding in steam_updraft grants stronger upward lift (glide=%.1f vs passive=%.1f)" % [glide_min_vy, passive_min_vy])

		# Land on high steam loft perch
		player.global_position = Vector2(4400.0, 2087.0)
		player.velocity = Vector2.ZERO
		await frames(5)
		check(player.is_on_floor(), "Ch02 kg_ch02_steam_loft supports player above steam updraft")

	# 2. Test WaterwheelFloatBridge ("ch02_foundry_float_bridge") - smooth sinusoidal lift carrying player
	var float_bridge: Node2D = container.get_gimmick("ch02_foundry_float_bridge")
	check(is_instance_valid(float_bridge) and float_bridge.bridge_body is AnimatableBody2D,
		"Ch02 ch02_foundry_float_bridge uses AnimatableBody2D pontoon deck")
	if is_instance_valid(float_bridge):
		# Start at bottom of sinusoidal cycle (phase = PI * 0.5 -> y = center.y + amplitude) and ride upward
		float_bridge.set_cycle_time(float(float_bridge.period) * 0.25)
		var bottom_deck_y: float = float(float_bridge.bridge_body.position.y)
		player.global_position = float_bridge.bridge_body.position + Vector2(0.0, -1.0)
		player.velocity = Vector2.ZERO
		await frames(4)
		check(player.is_on_floor() and float_bridge.is_player_riding(player),
			"Ch02 player stands solidly on waterwheel_float_bridge at lower dock")
		for _tick in 75:
			await frames(1)
		var risen_deck_y: float = float(float_bridge.bridge_body.position.y)
		check(bottom_deck_y - risen_deck_y > 55.0,
			"Ch02 waterwheel_float_bridge rises smoothly with waterwheel rotation (dy=%.1f)" % (bottom_deck_y - risen_deck_y))
		check(player.is_on_floor() and absf(player.global_position.y - risen_deck_y) < 5.0 and player.hp == player.max_hp,
			"Ch02 waterwheel_float_bridge carries standing player smoothly upward without slip or damage")

	# 3. Test Ch02 Foundry Resonance Gate + Swinging Bell + High Cache Ledge reward
	var foundry_gate: Node2D = container.get_gimmick("ch02_foundry_resonance_gate")
	var foundry_swing: Node2D = container.get_gimmick("ch02_foundry_swing_bell")
	check(is_instance_valid(foundry_gate) and is_instance_valid(foundry_swing),
		"Ch02 hook_gallery mounts coupled resonance gate and swinging bell platform")
	if is_instance_valid(foundry_gate):
		player.global_position = foundry_gate.bell_position + Vector2(36.0, 42.0)
		player.velocity = Vector2.ZERO
		player.facing = -1
		player.attack_timer = 0.0
		player.attack_cancel_lock = 0.0
		await frames(2)
		player._start_attack(&"attack_1", false, Vector2.LEFT)
		for _tick in 10:
			await frames(1)
			if foundry_gate.is_open:
				break
		check(foundry_gate.is_open and is_equal_approx(foundry_gate.open_seconds, 4.5),
			"Ch02 striking foundry Mother Bell opens upper sluice gate for 4.5s")

		# Claim optional wet_chitin cache on kg_ch02_foundry_cache_ledge
		player.global_position = Vector2(4832.0, 1747.0)
		player.velocity = Vector2.ZERO
		await frames(6)
		check(player.is_on_floor() and int(scene.inventory_counts.get("wet_chitin", 0)) >= 4,
			"Ch02 kg_ch02_foundry_cache_ledge supports player and awards optional wet_chitin bundle")

	await retire_scene(scene)


func validate_world_staging_isolation() -> void:
	var save_path := "user://kinetic_gimmicks_world_validation.json"
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path + suffix))
	var world: Node2D = load("res://scenes/World.tscn").instantiate()
	world.world_resume = false
	world.world_save_path = save_path
	world.config_path = CH01_PATH
	root.add_child(world)
	await READY.wait_for(world)
	await frames(8)
	freeze_enemies(world)

	var container := LEVEL_HOST.find(world, "KineticGimmicks") as Node2D
	check(is_instance_valid(container), "Production World mounts KineticGimmicks in active region_root")
	if is_instance_valid(container):
		var swing: Node2D = container.get_gimmick("ch01_hub_swing_bell")
		check(is_instance_valid(swing) and swing.platform_body.collision_layer == 1,
			"Visible World region enables gimmick physics collision_layer=1")
		# Simulate hidden W00 staging container visibility transition
		world.region_root.visible = false
		await frames(2)
		check(swing.platform_body.collision_layer == 0,
			"Hidden W00 staging region_root isolates gimmick colliders to collision_layer=0")
		world.region_root.visible = true
		await frames(2)
		check(swing.platform_body.collision_layer == 1,
			"Revealing W00 region_root at handover immediately restores collision_layer=1")

	await retire_scene(world)
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path + suffix))
