extends SceneTree
## R8-4 Validation Suite: Ch05 Windswept Obsidian Ridge & Ch06 2400px Spiral Crown Spire.
## Verifies non-damaging kinetic gimmicks (`gale_gust_zone`, `funicular_carriage`,
## `clockwork_conveyor`, `gear_pendulum_perch`, `resonance_phase_bridge`), 8+6 new
## copper grapple anchors, >=2400px Spire vertical span, negative-Y camera framing,
## High Crown Belfry arrival, and strict trap-free / inline-hook contracts.

const LEVEL_HOST := preload("res://scripts/level_host.gd")
const READY := preload("res://scripts/world_ready_validation_helper.gd")
const ROUTES := preload("res://scripts/world_routes.gd")
const GRAPPLE_PATH := preload("res://scripts/grapple_path.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")
const AUDIO := preload("res://scripts/audio_director.gd")

const CH05_ID := "demo_ch05_obsidian_pilgrim_road"
const CH06_ID := "demo_ch06_silent_crown_core"
const CH05_PATH := "res://data/demo_ch05_obsidian_pilgrim_road.json"
const CH06_PATH := "res://data/demo_ch06_silent_crown_core.json"

const CH05_LAUNCH_PAIRS := [
	["ch05_ridge_hook_01", Vector2(1715.0, 636.0)],
	["ch05_ridge_hook_02", Vector2(2230.0, 396.0)],
	["ch05_ridge_hook_03", Vector2(2565.0, 336.0)],
	["ch05_ridge_hook_04", Vector2(2915.0, 304.0)],
	["ch05_ridge_hook_05", Vector2(3335.0, 276.0)],
	["ch05_ridge_hook_06", Vector2(3665.0, 306.0)],
	["ch05_ridge_hook_07", Vector2(3340.0, 690.0)],
	["ch05_ridge_hook_08", Vector2(3085.0, 468.0)],
]

const CH06_LAUNCH_PAIRS := [
	["ch06_spire_hook_01", Vector2(2790.0, 352.0)],
	["ch06_spire_hook_02", Vector2(3160.0, -148.0)],
	["ch06_spire_hook_03", Vector2(2445.0, -836.0)],
	["ch06_spire_hook_04", Vector2(3260.0, -1148.0)],
	["ch06_spire_hook_05", Vector2(3125.0, -1524.0)],
	["ch06_spire_hook_06", Vector2(2580.0, -1784.0)],
]

var checks := 0
var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		failures.append(label)
		push_error("SPIRAL_CROWN_FAIL: " + label)


func _frames(count: int) -> void:
	for _i in count:
		await physics_frame
		await process_frame


func _effective_viewport_size() -> Vector2:
	var vp := Vector2(root.size)
	if vp.x < 320.0 or vp.y < 240.0:
		return Vector2(1280.0, 720.0)
	return vp


func _load_json(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


func _run() -> void:
	_validate_static_contracts()
	await _validate_ch05_runtime()
	await _validate_ch06_runtime()
	_write_summary()
	if failures.is_empty():
		print("SPIRAL_CROWN_CH05_CH06_VALIDATION_PASS checks=%d failures=0" % checks)
		quit(0)
	else:
		push_error("SPIRAL_CROWN_CH05_CH06_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures.size()])
		quit(1)


func _validate_static_contracts() -> void:
	var scenery_src := FileAccess.get_file_as_string("res://scripts/level_scenery.gd")
	var scenery_lines := scenery_src.split("\n")
	var top_has_kinetic_const := false
	for i in mini(22, scenery_lines.size()):
		if scenery_lines[i].contains("kinetic_obsidian_crown"):
			top_has_kinetic_const = true
	_check(not top_has_kinetic_const, "level_scenery.gd top lines 1-20 remain free of kinetic_obsidian_crown const")
	_check(
		scenery_src.contains('preload("res://scripts/kinetic_obsidian_crown.gd").attach(LEVEL_HOST.region_parent(level), level.config, level._art_theme_id())'),
		"level_scenery.gd attaches kinetic_obsidian_crown.gd inline inside background_cave"
	)

	var ch05 := _load_json(CH05_PATH)
	var ch06 := _load_json(CH06_PATH)

	_check((ch05.get("map_rooms", []) as Array).size() == 14, "Ch05 preserves all 14 authored base map_rooms")
	_check(int(ch05.get("world", {}).get("width", 0)) == 7150 and int(ch05.get("world", {}).get("height", 0)) == 3262, "Ch05 preserves locked world dimensions 7150x3262")
	_check((ch05.get("hazards", []) as Array).is_empty() and not ch05.has("traps"), "Ch05 remains 100% trap-free and hazard-free")
	_check((ch05.get("grapple_anchors", []) as Array).size() == 8, "Ch05 authors 8 high-ridge obsidian-copper grapple anchors")

	var ch05_gimmicks: Array = ch05.get("obsidian_crown_gimmicks", [])
	var gale_count := 0
	var funic_count := 0
	for item in ch05_gimmicks:
		if item is Dictionary:
			var k := String((item as Dictionary).get("kind", ""))
			if k == "gale_gust_zone":
				gale_count += 1
			elif k == "funicular_carriage":
				funic_count += 1
	_check(gale_count >= 3 and funic_count >= 2, "Ch05 authors >=3 gale_gust_zones and >=2 diagonal funicular_carriages")

	_check((ch06.get("map_rooms", []) as Array).size() == 15, "Ch06 preserves all 15 authored base map_rooms")
	_check(int(ch06.get("world", {}).get("width", 0)) == 5550 and int(ch06.get("world", {}).get("height", 0)) == 3412, "Ch06 preserves locked world dimensions 5550x3412")
	_check((ch06.get("hazards", []) as Array).is_empty() and not ch06.has("traps"), "Ch06 remains 100% trap-free and hazard-free")
	var pstart: Array = ch06.get("player_start", [])
	_check(pstart.size() == 2 and int(pstart[0]) == 2710 and int(pstart[1]) == 660, "Ch06 preserves original player_start [2710, 660]")
	_check((ch06.get("grapple_anchors", []) as Array).size() == 6, "Ch06 authors 6 high-altitude Spiral Crown Spire grapple anchors")

	var ante_preserved := false
	var min_spire_y := INF
	var max_spire_y := -INF
	for plat in ch06.get("platforms", []):
		if not (plat is Dictionary):
			continue
		var pd := plat as Dictionary
		var pid := String(pd.get("id", ""))
		var prect: Array = pd.get("rect", [])
		if pid == "ante_floor" and prect.size() == 4 and int(prect[0]) == 2610 and int(prect[1]) == 700 and int(prect[2]) == 560 and int(prect[3]) == 44:
			ante_preserved = true
		if pid.begins_with("spire_") and String(pd.get("collision_role", "")) != "wall":
			min_spire_y = minf(min_spire_y, float(prect[1]))
			max_spire_y = maxf(max_spire_y, float(prect[1]))
	_check(ante_preserved, "Ch06 preserves original ante_floor [2610, 700, 560, 44]")
	_check((max_spire_y - min_spire_y) >= 2400.0, "Ch06 Spiral Crown Spire walkable platform span >= 2400px (actual %.0fpx)" % (max_spire_y - min_spire_y))
	_check((700.0 - min_spire_y) >= 2400.0, "Ch06 ascent from Crown Antechamber floor to High Crown Belfry >= 2400px (actual %.0fpx)" % (700.0 - min_spire_y))

	var ch06_gimmicks: Array = ch06.get("obsidian_crown_gimmicks", [])
	var conv_count := 0
	var pend_count := 0
	var phase_count := 0
	for item in ch06_gimmicks:
		if item is Dictionary:
			match String((item as Dictionary).get("kind", "")):
				"clockwork_conveyor":
					conv_count += 1
				"gear_pendulum_perch":
					pend_count += 1
				"resonance_phase_bridge":
					phase_count += 1
	_check(conv_count >= 3 and pend_count >= 3 and phase_count >= 4, "Ch06 authors >=3 clockwork_conveyors, >=3 gear_pendulum_perches, and >=4 resonance_phase_bridges")
	_check(String(ch06.get("spiral_crown_spire", {}).get("belfry_title", "")) == "观冠圣坛", "Ch06 Spiral Crown Spire declares summit High Crown Belfry (观冠圣坛)")


func _spawn_world(region_id: String, save_slot: String) -> Node:
	var world: Node = load("res://scenes/World.tscn").instantiate()
	world.config_path = ROUTES.config_path(region_id)
	world.world_resume = false
	world.world_save_path = "user://" + save_slot
	root.add_child(world)
	await READY.wait_for(world)
	current_scene = world
	world.inventory_counts["echo_hook"] = 1
	world.inventory_counts["thread_dash"] = 1
	world.inventory_counts["double_thread_jump"] = 1
	world._sync_player_abilities()
	await _frames(3)
	return world


func _pause_enemies(world: Node) -> void:
	for actor in get_nodes_in_group("enemy"):
		if LEVEL_HOST.owns(world, actor):
			actor.set_physics_process(false)
			actor.set_process(false)


func _warm_world_at(world: Node, point: Vector2) -> void:
	var player: CharacterBody2D = world.player
	player.velocity = Vector2.ZERO
	player.global_position = point
	if world.world_platforms != null:
		world.world_platforms.warm(world, point)
	if is_instance_valid(world.cave_world):
		world.cave_world.warm_collision_focus(point)
	if is_instance_valid(world.chapter_terrain):
		world.chapter_terrain.warm_focus(point)
	var region_parent := LEVEL_HOST.region_parent(world)
	var ctrl := region_parent.get_node_or_null("KineticObsidianCrown")
	if ctrl != null and ctrl.has_method("sync_camera_now"):
		ctrl.sync_camera_now()
	player.reset_camera_after_arrival()


func _retire_world(world: Node) -> void:
	Input.action_release("move_left")
	Input.action_release("move_right")
	Input.action_release("jump")
	RETIRE.retire_tree(world)
	world.queue_free()
	await process_frame
	await process_frame
	AUDIO._stream_cache.clear()
	AUDIO._npc_voice_cache.clear()
	_check(await RETIRE.drain(self), "Audio streams cleanly drained on world teardown")


func _validate_ch05_runtime() -> void:
	var world := await _spawn_world(CH05_ID, "r8_spiral_ch05_validation.json")
	_pause_enemies(world)
	var player: CharacterBody2D = world.player
	var region_parent := LEVEL_HOST.region_parent(world)
	var ctrl := region_parent.get_node_or_null("KineticObsidianCrown")
	_check(ctrl != null and ctrl.is_in_group("kinetic_obsidian_crown"), "Ch05 mounts KineticObsidianCrown controller in World runtime")
	_check(get_nodes_in_group("hazard").is_empty() and get_nodes_in_group("pogo_surface").is_empty(), "Ch05 runtime creates zero hazard or pogo_surface nodes")
	_check(READY.original_camera_zones(world) == 14, "Ch05 retains 14 original camera zones alongside high-ridge upgrade zone")

	# Verify all 8 high-ridge grapple anchors exist, are enabled, and have unobstructed LOS
	var anchor_map := {}
	for node in get_nodes_in_group("grapple_anchor"):
		if LEVEL_HOST.owns(world, node):
			anchor_map[String(node.name)] = node
	for pair in CH05_LAUNCH_PAIRS:
		var aid: String = pair[0]
		var stand_pt: Vector2 = pair[1]
		var anc: Node2D = anchor_map.get(aid)
		_check(anc != null and bool(anc.get_meta("grapple_enabled", false)), "Ch05 anchor %s spawned and grapple_enabled" % aid)
		if anc != null:
			_warm_world_at(world, stand_pt)
			await _frames(2)
			_check(GRAPPLE_PATH.clear(player, anc), "Ch05 anchor %s has clear grapple sightline from %s" % [aid, str(stand_pt)])

	# 1. Gale Gust Zone: grounded idle safety + tailwind boost + headwind tension
	var gale_west: Node2D = ctrl.find_gimmick("ch05_gale_tailwind_west")
	var gale_crest: Node2D = ctrl.find_gimmick("ch05_gale_headwind_crest")
	_check(gale_west != null and gale_crest != null, "Ch05 tailwind and headwind gale_gust_zones instantiated")

	if gale_west != null:
		gale_west.force_active_phase()
		_warm_world_at(world, Vector2(2510.0, 336.0))
		await _frames(6)
		var hp_before: int = player.hp
		var start_idle_x := player.global_position.x
		for _i in 20:
			gale_west.force_active_phase()
			await physics_frame
		_check(absf(player.global_position.x - start_idle_x) < 1.5, "Ch05 gale_gust_zone never slides a grounded idle player")
		_check(player.hp == hp_before, "Ch05 gale_gust_zone deals zero HP damage")

		# Compare airborne leap carry with gale muted vs active tailwind
		gale_west.muted = true
		_warm_world_at(world, Vector2(2460.0, 336.0))
		await _frames(4)
		var calm_start_x := player.global_position.x
		player.velocity = Vector2(220.0, -520.0)
		for _i in 18:
			player.velocity.x = 220.0
			await physics_frame
		var calm_dx := player.global_position.x - calm_start_x

		gale_west.muted = false
		gale_west.always_active = true
		gale_west.force_active_phase()
		_warm_world_at(world, Vector2(2460.0, 336.0))
		await _frames(4)
		var wind_start_x := player.global_position.x
		player.facing = 1
		player.velocity = Vector2(220.0, -520.0)
		for _i in 18:
			player.velocity.x = 220.0
			await physics_frame
		var wind_dx := player.global_position.x - wind_start_x
		_check(wind_dx > calm_dx + 24.0 and int(gale_west.tailwind_frames) > 0, "Ch05 tailwind boosts airborne horizontal leap distance (%.1f vs %.1f)" % [wind_dx, calm_dx])

	if gale_crest != null:
		gale_crest.always_active = true
		gale_crest.force_active_phase()
		_warm_world_at(world, Vector2(3165.0, 276.0))
		await _frames(5)
		var walk_start_x := player.global_position.x
		Input.action_press("move_right")
		for _i in 22:
			await physics_frame
		Input.action_release("move_right")
		var walk_dx := player.global_position.x - walk_start_x
		_check(walk_dx > 25.0 and int(gale_crest.headwind_frames) > 0, "Ch05 headwind applies authentic resistance while allowing forward progress (dx=%.1f)" % walk_dx)

	# 2. Diagonal Funicular Carriage: AnimatableBody2D boarding ascent & lever strike reversal
	var funic_west: Node2D = ctrl.find_gimmick("ch05_funicular_west")
	var funic_east: Node2D = ctrl.find_gimmick("ch05_funicular_east")
	_check(funic_west != null and funic_west.carriage_body is AnimatableBody2D, "Ch05 west funicular uses AnimatableBody2D rack-rail carriage")
	_check(funic_east != null and funic_east.carriage_body is AnimatableBody2D, "Ch05 east funicular uses AnimatableBody2D rack-rail carriage")

	if funic_west != null:
		var start_deck: Vector2 = funic_west.current_deck_position()
		_warm_world_at(world, start_deck)
		await _frames(6)
		_check(funic_west.is_player_aboard(player, 12.0), "Player stands stably aboard Ch05 diagonal funicular deck")
		var ride_hp: int = int(player.hp)
		for _i in 160:
			await physics_frame
			if float(funic_west.progress) >= 0.99 and not bool(funic_west.moving):
				break
		var end_deck: Vector2 = funic_west.current_deck_position()
		_check(float(funic_west.progress) >= 0.99, "Ch05 diagonal funicular reaches upper ridge station")
		_check((end_deck.x - start_deck.x) > 120.0 and (end_deck.y - start_deck.y) < -200.0, "Ch05 funicular ascends diagonally along sloped basalt rack-rail")
		_check(player.global_position.distance_to(end_deck) < 36.0 and player.hp == ride_hp, "Ch05 funicular carries standing player cleanly to upper ridge with zero damage")

		# Strike onboard dispatch lever to send carriage back down-slope
		player.facing = 1
		player.attack_timer = 0.16
		if is_instance_valid(player.get("attack_shape")):
			player.attack_shape.disabled = false
		await physics_frame
		await physics_frame
		if is_instance_valid(player.get("attack_shape")):
			player.attack_shape.disabled = true
		player.attack_timer = 0.0
		_check(bool(funic_west.moving) and is_zero_approx(float(funic_west.target_progress)), "Striking funicular dispatch lever reverses carriage back along diagonal rail")

	# 3. High-Ridge Camera Zone framing check
	var camera: Camera2D = player.get_node("Camera2D")
	var half := _effective_viewport_size() / camera.zoom * 0.5
	_warm_world_at(world, Vector2(3250.0, 276.0))
	await _frames(3)
	var screen := Rect2(camera.get_screen_center_position() - half, half * 2.0)
	_check(String(player.room_camera.current.get("id", "")) == "upgrade_ch05_wind_ridge_crest", "Ch05 high ridge activates upgrade_ch05_wind_ridge_crest camera zone")
	_check(camera.limit_left < camera.limit_right and camera.limit_top < camera.limit_bottom, "Ch05 high ridge camera limits remain ordered")
	_check(screen.has_point(Vector2(3250.0, 236.0)) and screen.has_point(Vector2(3250.0, 291.0)), "Ch05 high ridge frames player body and footing cleanly")

	await _retire_world(world)


func _validate_ch06_runtime() -> void:
	var world := await _spawn_world(CH06_ID, "r8_spiral_ch06_validation.json")
	_pause_enemies(world)
	var player: CharacterBody2D = world.player
	var camera: Camera2D = player.get_node("Camera2D")
	var region_parent := LEVEL_HOST.region_parent(world)
	var ctrl := region_parent.get_node_or_null("KineticObsidianCrown")
	_check(ctrl != null and ctrl.is_in_group("kinetic_obsidian_crown"), "Ch06 mounts KineticObsidianCrown controller in World runtime")
	_check(get_nodes_in_group("hazard").is_empty() and get_nodes_in_group("pogo_surface").is_empty(), "Ch06 runtime creates zero hazard or pogo_surface nodes")
	_check(READY.original_camera_zones(world) == 15, "Ch06 retains all 15 original camera zones alongside Spire upgrade zones")
	_check(player.camera_focus.region_bounds.position.y <= -2200.0, "Ch06 camera_focus.region_bounds expands into negative Y for 2400px+ Spire")
	_check(ctrl.sky_backdrop != null and ctrl.spire_dressings != null, "Ch06 renders cathedral SkySpireBackdrop and HighCrownBelfryDressing")

	# Verify all 6 Spire grapple anchors exist, are enabled, and have unobstructed LOS
	var anchor_map := {}
	for node in get_nodes_in_group("grapple_anchor"):
		if LEVEL_HOST.owns(world, node):
			anchor_map[String(node.name)] = node
	for pair in CH06_LAUNCH_PAIRS:
		var aid: String = pair[0]
		var stand_pt: Vector2 = pair[1]
		var anc: Node2D = anchor_map.get(aid)
		_check(anc != null and bool(anc.get_meta("grapple_enabled", false)), "Ch06 Spire anchor %s spawned and grapple_enabled" % aid)
		if anc != null:
			_warm_world_at(world, stand_pt)
			await _frames(2)
			_check(GRAPPLE_PATH.clear(player, anc), "Ch06 Spire anchor %s has clear grapple sightline from %s" % [aid, str(stand_pt)])

	# 1. Clockwork Conveyor: eastward carry, westward carry, and jump-off momentum boost
	var conv1: Node2D = ctrl.find_gimmick("ch06_conveyor_01")
	var conv2: Node2D = ctrl.find_gimmick("ch06_conveyor_02")
	_check(conv1 != null and conv2 != null, "Ch06 meshed copper-tooth clockwork_conveyors instantiated")

	if conv1 != null:
		_warm_world_at(world, Vector2(2760.0, -56.0))
		await _frames(6)
		var hp0: int = int(player.hp)
		var x0 := player.global_position.x
		for _i in 24:
			await physics_frame
		var dx1 := player.global_position.x - x0
		_check(dx1 > 42.0 and int(conv1.carry_frames) >= 15 and player.hp == hp0, "Ch06 eastward clockwork_conveyor superimposes positive horizontal transport (dx=%.1f)" % dx1)

		# Jump off conveyor -> verify horizontal momentum transfer
		player.velocity = Vector2(0.0, -540.0)
		await physics_frame
		await physics_frame
		_check(player.velocity.x > 65.0, "Jumping off clockwork_conveyor carries forward horizontal momentum (vx=%.1f)" % player.velocity.x)

	if conv2 != null:
		_warm_world_at(world, Vector2(3040.0, -364.0))
		await _frames(6)
		var x0 := player.global_position.x
		for _i in 24:
			await physics_frame
		var dx2 := player.global_position.x - x0
		_check(dx2 < -42.0 and int(conv2.carry_frames) >= 15, "Ch06 westward clockwork_conveyor superimposes negative horizontal transport (dx=%.1f)" % dx2)

	# 2. Gear Pendulum Perch: smooth circular arc geometry & zero-damage rider carry
	var pend1: Node2D = ctrl.find_gimmick("ch06_pendulum_01")
	var pend3: Node2D = ctrl.find_gimmick("ch06_pendulum_03")
	_check(pend1 != null and pend1.perch_body is AnimatableBody2D and pend3 != null, "Ch06 counterweight gear_pendulum_perches use AnimatableBody2D")

	if pend1 != null:
		var perch0: Vector2 = pend1.current_perch_position()
		var rad_err := absf(perch0.distance_to(pend1.pivot) - float(pend1.arm_length))
		_check(rad_err < 1.0, "Ch06 gear_pendulum_perch sits on exact circular radius around pivot")
		_warm_world_at(world, perch0)
		await _frames(5)
		var hp_pend: int = int(player.hp)
		var p_start := player.global_position
		var max_arc_disp := 0.0
		for _i in 48:
			await physics_frame
			max_arc_disp = maxf(max_arc_disp, player.global_position.distance_to(p_start))
		_check(max_arc_disp > 35.0 and int(pend1.rider_frames) >= 20, "Ch06 gear_pendulum_perch carries standing player smoothly along circular arc (disp=%.1f)" % max_arc_disp)
		_check(player.hp == hp_pend, "Ch06 gear_pendulum_perch deals zero HP damage")

	# 3. Resonance Phase Bridge: solid -> pre-fade warning -> ghost -> rematerialize pulse -> solid
	var bridge1: Node2D = ctrl.find_gimmick("ch06_phase_bridge_01")
	_check(bridge1 != null and bridge1.bridge_body is StaticBody2D, "Ch06 resonance_phase_bridge instantiated with one-way StaticBody2D")
	if bridge1 != null:
		var period: float = float(bridge1.beat_period)
		var solid_dur: float = period * float(bridge1.solid_ratio)
		bridge1.set_cycle_time(0.20)
		_check(bridge1.is_solid() and not bool(bridge1.warning_active), "Resonance phase bridge starts solid with active collision")
		bridge1.set_cycle_time(solid_dur - 0.25)
		_check(bridge1.is_solid() and bool(bridge1.warning_active), "Resonance phase bridge shows pre-fade warning pulse before dematerializing")
		bridge1.set_cycle_time(solid_dur + 0.30)
		_check((not bridge1.is_solid()) and bool(bridge1.bridge_shape.disabled), "Resonance phase bridge disables collision cleanly during ghost phase")
		bridge1.set_cycle_time(period - 0.15)
		_check((not bridge1.is_solid()) and bool(bridge1.rematerialize_telegraph), "Resonance phase bridge shows pre-rematerialize pulse before chime beat")
		bridge1.set_cycle_time(0.10)
		for _i in int(ceil(period * 1.35 / (1.0 / 60.0))):
			bridge1.step_bridge(1.0 / 60.0, false)
		_check(int(bridge1.transition_count) >= 2, "Resonance phase bridge alternates phases deterministically on sanctuary chime beat")

	# 4. All 4 stacked Spire camera zones + High Crown Belfry summit arrival (-1900px)
	var half := _effective_viewport_size() / camera.zoom * 0.5
	var spire_samples := [
		["upgrade_ch06_spire_lower_nave", Vector2(3085.0, 236.0)],
		["upgrade_ch06_spire_gear_gallery", Vector2(3165.0, -148.0)],
		["upgrade_ch06_spire_pendulum_vault", Vector2(3210.0, -1148.0)],
		["upgrade_ch06_high_crown_belfry", Vector2(2890.0, -1900.0)],
	]
	for item in spire_samples:
		var expected_zone: String = item[0]
		var pt: Vector2 = item[1]
		_warm_world_at(world, pt)
		await _frames(4)
		var screen := Rect2(camera.get_screen_center_position() - half, half * 2.0)
		_check(String(player.room_camera.current.get("id", "")) == expected_zone, "Ch06 Spire point %s enters camera zone %s" % [str(pt), expected_zone])
		_check(camera.limit_left < camera.limit_right and camera.limit_top < camera.limit_bottom, "Ch06 Spire zone %s maintains ordered camera limits" % expected_zone)
		_check(screen.has_point(pt + Vector2(0.0, -40.0)) and screen.has_point(pt + Vector2(0.0, 15.0)), "Ch06 Spire zone %s frames player body and footing without clipping" % expected_zone)

	await _check_spire_handoff(world)

	# Verify physical standing + summit title announcement on High Crown Belfry (-1900px)
	_warm_world_at(world, Vector2(2890.0, -1900.0))
	await _frames(10)
	_check(player.is_on_floor() and absf(player.global_position.y - (-1900.0)) <= 6.0, "Player stands physically atop High Crown Belfry altar at y=-1900 (2600px above Crown Antechamber floor)")
	_check(bool(ctrl.belfry_announced), "Arriving atop High Crown Belfry triggers sanctum arrival banner")

	var belfry_pickup := LEVEL_HOST.find(world, "col_ch06_high_crown_belfry")
	_check(belfry_pickup != null or bool(world.world_collected_ids.get("col_ch06_high_crown_belfry", false)), "High Crown Belfry summit reward crown_echo_shard is present and collectable")

	await _retire_world(world)



func _check_spire_handoff(world: Node) -> void:
	var player: CharacterBody2D = world.player
	var gear := "upgrade_ch06_spire_gear_gallery"
	var nave := "upgrade_ch06_spire_lower_nave"
	var hp: int = player.hp
	var visits: Array[String] = []
	var last_zone := ""
	var previous := Vector2.INF
	var peak := 0.0
	var upper_bottom := -INF
	var landed := false
	_warm_world_at(world, Vector2(2520.0, -300.0))
	for frame in 165:
		if frame == 85: Input.action_press("jump")
		if frame == 105: Input.action_release("jump")
		await _frames(1)
		var zone: String = player.room_camera.current.get("id", "")
		var bounds: Rect2 = player.room_camera.display_bounds
		var ends := Vector2(bounds.position.y, bounds.end.y)
		if zone != last_zone:
			visits.append(zone)
			last_zone = zone
		if frame >= 4:
			var step := (ends - previous).abs()
			peak = maxf(peak, maxf(step.x, step.y))
			if visits.size() == 1:
				upper_bottom = maxf(upper_bottom, ends.y)
		if zone == nave and player.is_on_floor() and absf(player.global_position.y - 44.0) < 1.0:
			landed = true
		previous = ends
	Input.action_release("jump")
	_check(visits == [gear, nave, gear, nave], "Spire fall and real jump cross only the intended camera seams")
	_check(peak <= 26.0, "Spire seam continuous camera bounds movement is bounded (peak %.1f)" % peak)
	_check(upper_bottom <= 61.0, "Spire upper vertical framing bounds stay unchanged before room handoff")
	_check(landed and player.is_on_floor() and player.hp == hp, "Spire preserves physical foundation and health through handoffs")
	_warm_world_at(world, Vector2(3125.0, -300.0))
	await _frames(64)
	_check(player.room_camera.current.get("id", "") == gear and player.is_on_floor()
		and absf(player.global_position.y + 148.0) < 4.0 and player.room_camera.display_bounds.end.y <= 61.0,
		"Spire adjacent landing retains the gear gallery bounds")


func _write_summary() -> void:
	var summary_abs := ProjectSettings.globalize_path("res://../artifacts/spiral_crown_ch05_ch06/ci.json")
	DirAccess.make_dir_recursive_absolute(summary_abs.get_base_dir())
	var f := FileAccess.open(summary_abs, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({
			"suite": "spiral_crown_ch05_ch06_validation",
			"checks": checks,
			"failures": failures,
			"pass": failures.is_empty(),
		}, "  ") + "\n")
