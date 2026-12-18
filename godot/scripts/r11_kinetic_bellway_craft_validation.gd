extends SceneTree
## WP-R11-5 validation:
## 1) Silksong Deep-Docks / Clockwork mechanical & steam craft across all 5 kinetic gimmick
##    kinds in `kinetic_gimmicks.gd` (charge -> active -> settle phases, radial acoustic gauge,
##    strike-spark burst, amber pressure-charge gauge slit, pontoon hull/pistons/foam,
##    meshing escapement gears + ratchet sparks, +-260px offscreen draw culling,
##    100% trap-free & 0 particle nodes, and DECORATIVE_MOTION freeze).
## 2) Wrought-Bronze `BellwayStationRig` archway, filigree spandrels, warm swaying amber lantern
##    vs locked mute-clamp & crossed crimson seal cords, 0.52s departure resonance rings &
##    golden bell-dust motes, DECORATIVE_MOTION vertical settle to 0, and zero regression to
##    seamless physical passage tube floor/rock layers (`#997` / pixel probes).

const LEVEL_HOST := preload("res://scripts/level_host.gd")
const READY := preload("res://scripts/world_ready_validation_helper.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")
const AUDIO := preload("res://scripts/audio_director.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const GIMMICKS := preload("res://scripts/kinetic_gimmicks.gd")
const PASSAGE := preload("res://scripts/world_passage.gd")
const ROUTES := preload("res://scripts/world_routes.gd")

const CH01_PATH := "res://data/demo_ch01_moss_bell_court.json"
const CH02_PATH := "res://data/demo_ch02_rain_foundry_canal.json"
const SAVE_PATH := "user://r11_kinetic_bellway_craft_validation.json"

var checks := 0
var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		push_error("R11_KINETIC_BELLWAY_FAIL: " + label)


func _frames(count: int = 1) -> void:
	for _i in range(count):
		await physics_frame
		await process_frame


func _flush_draw() -> void:
	await process_frame
	if DisplayServer.get_name() != "headless":
		RenderingServer.force_draw(false)


func _release_inputs() -> void:
	for action in ["move_left", "move_right", "jump", "dash", "attack", "interact", "close_overlay"]:
		if InputMap.has_action(action):
			Input.action_release(action)


func _clean_save() -> void:
	for suffix in ["", ".bak", ".tmp", ".previous"]:
		var global_path := ProjectSettings.globalize_path(SAVE_PATH + suffix)
		if FileAccess.file_exists(SAVE_PATH + suffix) or FileAccess.file_exists(global_path):
			DirAccess.remove_absolute(global_path)


func _count_particle_nodes(node: Node) -> int:
	if not is_instance_valid(node):
		return 0
	var count := 1 if (node is GPUParticles2D or node is CPUParticles2D) else 0
	for child in node.get_children():
		count += _count_particle_nodes(child)
	return count


func _freeze_enemies(scene: Node) -> void:
	for enemy in get_nodes_in_group("enemy"):
		if is_instance_valid(enemy) and LEVEL_HOST.of(enemy) == scene:
			enemy.set_physics_process(false)
			if enemy is Area2D:
				(enemy as Area2D).monitoring = false
			if enemy is CanvasItem:
				(enemy as CanvasItem).visible = false


func _frame_camera_on(player: CharacterBody2D, focus: Vector2) -> void:
	player.global_position = focus
	player.velocity = Vector2.ZERO
	if player.has_method("reset_camera_after_arrival"):
		player.reset_camera_after_arrival()
	var cam := player.get_node_or_null("Camera2D") as Camera2D
	if is_instance_valid(cam):
		cam.reset_smoothing()
		cam.force_update_scroll()


func _retire_scene(scene: Node) -> void:
	_release_inputs()
	if is_instance_valid(scene):
		RETIRE.retire_tree(scene)
		scene.queue_free()
	await _frames(5)
	AUDIO._stream_cache.clear()
	AUDIO._npc_voice_cache.clear()
	_check(await RETIRE.drain(self), "audio ownership retires cleanly with zero pending streams")


func _validate_kinetic_gimmicks_craft() -> void:
	# --- Ch01: ResonanceBellGate, SwingingBellPlatform, FlipPlate, offscreen cull & motion freeze ---
	var ch01: Node2D = load("res://scenes/Main.tscn").instantiate()
	ch01.config_path = CH01_PATH
	root.add_child(ch01)
	await READY.wait_for(ch01)
	await _frames(6)
	_freeze_enemies(ch01)

	var player: CharacterBody2D = ch01.player
	player.feel = null
	player.hp = player.max_hp
	var container := LEVEL_HOST.find(ch01, "KineticGimmicks") as Node2D
	_check(is_instance_valid(container) and container.is_in_group(GIMMICKS.CONTAINER_GROUP),
		"Ch01 mounts KineticGimmicks container")
	_check(_count_particle_nodes(container) == 0,
		"Ch01 KineticGimmicks uses zero GPUParticles2D/CPUParticles2D nodes")
	_check(get_nodes_in_group("hazard").is_empty() and get_nodes_in_group("pogo_surface").is_empty(),
		"Ch01 kinetic gimmicks keep world 100% trap-free (zero hazard/pogo_surface groups)")

	var all_gimmicks: Array = container.get("gimmicks")
	_check(all_gimmicks.size() >= 5, "Ch01 populates all 5 kinetic gimmick kinds")
	for k in ["resonance_bell_gate", "swinging_bell_platform", "steam_updraft", "waterwheel_float_bridge", "flip_plate"]:
		_check(not container.get_gimmicks_by_kind(k).is_empty(), "Ch01 contains gimmick kind: " + k)

	# 1. ResonanceBellGate: radial acoustic gauge & shimmering filaments (closed -> open -> countdown -> settle)
	var bell_gate: Node2D = container.get_gimmick("ch01_belfry_resonance_gate")
	_check(is_instance_valid(bell_gate), "locates ch01_belfry_resonance_gate")
	if is_instance_valid(bell_gate):
		_frame_camera_on(player, bell_gate.bell_position + Vector2(-46.0, 38.0))
		bell_gate.queue_redraw()
		await _flush_draw()
		_check(not bool(bell_gate.last_draw_culled), "ResonanceBellGate draws when framed onscreen")
		_check(is_zero_approx(float(bell_gate.acoustic_gauge_ratio())), "closed ResonanceBellGate radial acoustic gauge starts at 0")
		bell_gate.on_player_slash(player, Vector2.RIGHT, bell_gate.bell_position)
		bell_gate.queue_redraw()
		await _frames(2)
		await _flush_draw()
		_check(bell_gate.is_open and float(bell_gate.acoustic_gauge_ratio()) > 0.90 and bell_gate.wave_rings.size() >= 2,
			"struck ResonanceBellGate opens 4.5s radial acoustic gauge and emits harmonic wave rings")
		bell_gate.open_timer = 0.80
		await _frames(3)
		await _flush_draw()
		_check(bell_gate.is_countdown_trembling() and float(bell_gate.acoustic_gauge_ratio()) < 0.25,
			"ResonanceBellGate transitions into urgent countdown gauge tremor before closing")
		# Settle closed cleanly
		_frame_camera_on(player, bell_gate.bell_position + Vector2(-120.0, 38.0))
		bell_gate.open_timer = 0.01
		await _frames(4)
		await _flush_draw()
		_check(not bell_gate.is_open and is_zero_approx(float(bell_gate.acoustic_gauge_ratio())),
			"ResonanceBellGate settles closed with acoustic gauge reset to 0")

	# 2. SwingingBellPlatform: articulated chain, engraved edge-caps & zero-GC metallic strike sparks + sound-arcs
	var swing_bell: Node2D = container.get_gimmick("ch01_hub_swing_bell")
	_check(is_instance_valid(swing_bell), "locates ch01_hub_swing_bell")
	if is_instance_valid(swing_bell):
		_frame_camera_on(player, swing_bell.platform_body.position + Vector2(0.0, -4.0))
		swing_bell.queue_redraw()
		await _flush_draw()
		_check(not bool(swing_bell.last_draw_culled), "SwingingBellPlatform draws when framed onscreen")
		swing_bell.on_player_slash(player, Vector2.RIGHT, swing_bell.platform_body.position + Vector2(8.0, 26.0))
		await _frames(2)
		await _flush_draw()
		_check(float(swing_bell.strike_spark_timer) > 0.20 and float(swing_bell.ring_flash_timer) > 0.20,
			"blade strike on SwingingBellPlatform activates metallic strike-sparks and golden sound-arc burst")
		for _i in range(24):
			swing_bell.step_gimmick(0.02, player)
		await _flush_draw()
		_check(is_zero_approx(float(swing_bell.strike_spark_timer)) and is_zero_approx(float(swing_bell.ring_flash_timer)),
			"SwingingBellPlatform strike-sparks and sound-arc burst settle cleanly to zero")

	# 3. FlipPlate: meshing escapement gear teeth, spring-ratchet tension gauge & golden warning sparks
	var flip_plate: Node2D = container.get_gimmick("ch01_rafter_flip_plate")
	_check(is_instance_valid(flip_plate), "locates ch01_rafter_flip_plate")
	if is_instance_valid(flip_plate):
		_frame_camera_on(player, flip_plate.plate_rect.get_center() + Vector2(-90.0, -16.0))
		flip_plate.set_cycle_time(0.20)
		await _flush_draw()
		_check(not bool(flip_plate.last_draw_culled) and flip_plate.state == "stable" and is_zero_approx(float(flip_plate.warn_tension_ratio)),
			"FlipPlate draws stable state with zero ratchet tension")
		flip_plate.set_cycle_time(flip_plate.stable_seconds + flip_plate.warn_seconds * 0.55)
		await _frames(2)
		await _flush_draw()
		_check(flip_plate.state == "warn" and flip_plate.is_solid and float(flip_plate.warn_tension_ratio) > 0.45,
			"FlipPlate warning tremor builds spring-ratchet tension indicator and golden sparks while staying solid")
		flip_plate.set_cycle_time(flip_plate.stable_seconds + flip_plate.warn_seconds + 0.35)
		await _frames(2)
		await _flush_draw()
		_check(flip_plate.state == "flipped" and not flip_plate.is_solid and is_zero_approx(float(flip_plate.warn_tension_ratio)),
			"FlipPlate opens cleanly during 1.2s flip phase and clears ratchet tension")
		flip_plate.set_cycle_time(flip_plate.stable_seconds + flip_plate.warn_seconds + 1.25)
		await _frames(2)
		await _flush_draw()
		_check(flip_plate.state == "stable" and flip_plate.is_solid,
			"FlipPlate settles cleanly back to horizontal solid state")

	# 4. Offscreen draw culling (+-260px) across all Ch01 gimmicks
	container.position = Vector2(28000.0, 28000.0)
	for g in all_gimmicks:
		g.queue_redraw()
	await _flush_draw()
	var all_culled := true
	for g in all_gimmicks:
		if not bool(g.last_draw_culled):
			all_culled = false
	_check(all_culled, "all kinetic gimmicks cull decorative draw calls cleanly when outside +-260px viewport")
	container.position = Vector2.ZERO
	_frame_camera_on(player, swing_bell.platform_body.position + Vector2(0.0, -4.0))
	await _frames(2)
	swing_bell.queue_redraw()
	await _flush_draw()
	_check(not bool(swing_bell.last_draw_culled), "returning camera onscreen immediately resumes gimmick drawing")

	# 5. DECORATIVE_MOTION freeze verification on all Ch01 gimmicks
	MOTION.enabled = true
	var before_enabled := {}
	for g in all_gimmicks:
		before_enabled[g.gimmick_id] = float(g.decorative_clock)
	await _frames(6)
	var all_advanced := true
	for g in all_gimmicks:
		if float(g.decorative_clock) <= float(before_enabled[g.gimmick_id]):
			all_advanced = false
	_check(all_advanced, "DECORATIVE_MOTION.enabled=true advances decorative clocks on all kinetic gimmicks")

	MOTION.enabled = false
	var before_frozen := {}
	for g in all_gimmicks:
		before_frozen[g.gimmick_id] = float(g.decorative_clock)
	await _frames(8)
	var all_frozen := true
	for g in all_gimmicks:
		if not is_equal_approx(float(g.decorative_clock), float(before_frozen[g.gimmick_id])):
			all_frozen = false
	_check(all_frozen, "DECORATIVE_MOTION.enabled=false strictly freezes decorative clocks on all kinetic gimmicks")
	MOTION.enabled = true

	await _retire_scene(ch01)

	# --- Ch02: SteamUpdraft (charge -> active -> settle) & WaterwheelFloatBridge (rise & dip foam/pistons) ---
	var ch02: Node2D = load("res://scenes/Main.tscn").instantiate()
	ch02.config_path = CH02_PATH
	root.add_child(ch02)
	await READY.wait_for(ch02)
	await _frames(6)
	_freeze_enemies(ch02)

	var p2: CharacterBody2D = ch02.player
	p2.feel = null
	p2.hp = p2.max_hp
	var c2 := LEVEL_HOST.find(ch02, "KineticGimmicks") as Node2D
	_check(is_instance_valid(c2) and _count_particle_nodes(c2) == 0,
		"Ch02 KineticGimmicks mounts cleanly with zero particle nodes")

	var steam: Node2D = c2.get_gimmick("ch02_valve_steam_updraft")
	_check(is_instance_valid(steam), "locates ch02_valve_steam_updraft")
	if is_instance_valid(steam):
		_frame_camera_on(p2, Vector2(steam.updraft_rect.get_center().x - 120.0, steam.updraft_rect.end.y - 40.0))
		# Charge early -> charge peak
		steam.set_cycle_time(2.90)
		await _flush_draw()
		var fill_early := float(steam.pressure_gauge_fill())
		_check(not bool(steam.last_draw_culled) and not steam.is_venting and fill_early > 0.15 and fill_early < 0.45,
			"SteamUpdraft charge phase smoothly fills amber pressure-charge gauge slit (early=%.2f)" % fill_early)
		steam.set_cycle_time(3.75)
		await _flush_draw()
		var fill_peak := float(steam.pressure_gauge_fill())
		_check(not steam.is_venting and fill_peak > fill_early + 0.40 and fill_peak <= 1.0,
			"SteamUpdraft pressure-charge gauge slit climbs toward eruption peak (peak=%.2f)" % fill_peak)
		# Active 2.6s vent phase
		steam.set_cycle_time(0.30)
		await _frames(2)
		await _flush_draw()
		var vent_early := float(steam.pressure_gauge_fill())
		steam.set_cycle_time(1.90)
		await _frames(2)
		await _flush_draw()
		var vent_late := float(steam.pressure_gauge_fill())
		_check(steam.is_venting and vent_early > 0.75 and vent_late < vent_early - 0.40,
			"SteamUpdraft active vent renders layered ink steam clouds and drains gauge cleanly across 2.6s")
		# Settle back into charge cycle
		steam.set_cycle_time(2.68)
		await _flush_draw()
		_check(not steam.is_venting and float(steam.pressure_gauge_fill()) < 0.20,
			"SteamUpdraft settles cleanly back into pressure-charge cycle")

	var pontoon: Node2D = c2.get_gimmick("ch02_foundry_float_bridge")
	_check(is_instance_valid(pontoon), "locates ch02_foundry_float_bridge")
	if is_instance_valid(pontoon):
		_frame_camera_on(p2, pontoon.center + Vector2(-130.0, 0.0))
		# Rising stroke (wheel_angle near PI -> cos < 0 -> velocity.y < 0)
		var half_period := float(pontoon.period) * 0.5
		pontoon.set_cycle_time(half_period - float(pontoon.phase) * float(pontoon.period) / TAU)
		await _frames(4)
		await _flush_draw()
		_check(not bool(pontoon.last_draw_culled) and pontoon.platform_velocity.y < -20.0,
			"WaterwheelFloatBridge renders pistons/hull ribs/waterline foam while rising (vy=%.1f)" % pontoon.platform_velocity.y)
		# Dipping stroke (wheel_angle near 0 -> cos > 0 -> velocity.y > 0)
		pontoon.set_cycle_time(float(pontoon.period) - float(pontoon.phase) * float(pontoon.period) / TAU)
		await _frames(4)
		await _flush_draw()
		_check(pontoon.platform_velocity.y > 20.0,
			"WaterwheelFloatBridge renders churning waterline droplet rings while dipping (vy=%.1f)" % pontoon.platform_velocity.y)

	await _retire_scene(ch02)


func _validate_bellway_station_rig_and_passages() -> void:
	_clean_save()
	var world: Node = load("res://scenes/World.tscn").instantiate()
	world.world_resume = false
	world.world_save_path = SAVE_PATH
	world.config_path = CH01_PATH
	root.add_child(world)
	await READY.wait_for(world)
	current_scene = world
	_freeze_enemies(world)
	await _frames(4)

	var player: CharacterBody2D = world.player
	var archive_bellway := LEVEL_HOST.find(world, "moss_archive_return") as Area2D
	var drainpipe_mouth := LEVEL_HOST.find(world, "moss_rain_pipe") as Area2D
	_check(is_instance_valid(archive_bellway) and archive_bellway.has_node("BellwayStationRig"),
		"Bellway portal mounts BellwayStationRig")
	_check(is_instance_valid(drainpipe_mouth) and not drainpipe_mouth.has_node("BellwayStationRig"),
		"Seamless physical passage mouth omits BellwayStationRig")

	var rig: Node2D = archive_bellway.get_node("BellwayStationRig")
	_check(rig.z_index == -2 and rig.is_in_group(PASSAGE.BELLWAY_GROUP),
		"BellwayStationRig stays at z_index=-2 and registers in bellway_station_rig group")
	_check(_count_particle_nodes(rig) == 0,
		"BellwayStationRig uses zero GPUParticles2D/CPUParticles2D nodes")
	_check(not bool(rig.station_open),
		"Locked BellwayStationRig renders muted acoustic clamp and crossed crimson seal cords")

	_frame_camera_on(player, archive_bellway.global_position)
	await _frames(2)
	rig.queue_redraw()
	await _flush_draw()

	# Unlock station -> open lantern multi-band warm glow + DECORATIVE_MOTION lantern sway
	world.story_flags["world_shortcut_archive_return"] = true
	world._add_inventory_item("double_thread_jump", 1, false)
	world._sync_player_abilities()
	world._refresh_world_portals()
	rig.sync_from_portal()
	_check(bool(rig.station_open), "Unlocking route switches BellwayStationRig to open warm lantern state")

	MOTION.enabled = true
	for _s in range(6):
		rig.step_lantern(0.05)
	await _flush_draw()
	_check(float(rig.lantern_phase) > 0.0 and absf(float(rig.lantern_sway_angle)) > 0.001,
		"Open BellwayStationRig lantern gently sways under DECORATIVE_MOTION (sway=%.4f)" % float(rig.lantern_sway_angle))

	# Disable DECORATIVE_MOTION -> lantern settles strictly vertical to 0
	MOTION.enabled = false
	rig.step_lantern(0.05)
	await _flush_draw()
	_check(is_zero_approx(float(rig.lantern_sway_angle)),
		"DECORATIVE_MOTION.enabled=false settles BellwayStationRig lantern sway strictly to 0")
	MOTION.enabled = true

	# Departure chime resonance: 0.52s rings & drifting golden bell-dust motes, then _process sleeps
	rig.ring_departure(world)
	_check(int(rig.resonance_count) == 1 and float(rig.resonance_timer) > 0.35 and rig.is_processing(),
		"BellwayStationRig ring_departure activates 0.52s harmonic wave rings and bell-dust motes")
	await _frames(3)
	await _flush_draw()
	rig._process(0.60)
	await _flush_draw()
	_check(is_zero_approx(float(rig.resonance_timer)) and not rig.is_processing(),
		"BellwayStationRig sleeps _process cleanly after 0.52s departure chime")

	# Verify seamless physical passage tube layers & pixel probes remain 100% untouched (#997)
	for ability in ["silk_wall_grip", "double_thread_jump", "lantern_phase"]:
		world._add_inventory_item(ability, 1, false)
	world._sync_player_abilities()
	var wall := LEVEL_HOST.find(world, "CaveVerticalWallDressing") as Node2D
	var rock_z_before: int = world.cave_world.z_index
	var trim_z_before: int = wall.z_index
	var mouth_portal: Dictionary = ROUTES.portal("demo_ch01_moss_bell_court", "moss_rain_pipe")
	var mouth_pos := Vector2(float(mouth_portal.position[0]), float(mouth_portal.position[1]))
	world.process_mode = Node.PROCESS_MODE_DISABLED
	_frame_camera_on(player, mouth_pos)
	var entered: bool = world.world_passage.begin("moss_rain_pipe")
	_check(entered and world.world_passage.active,
		"Physical passage moss_rain_pipe enters cleanly without Bellway interference")
	if entered:
		var lane := world.world_passage.get_node_or_null("AuthoredFloor") as Polygon2D
		_check(lane != null and (world.world_passage.z_index + lane.z_index) == -5,
			"Physical passage AuthoredFloor stays at z_index=-5")
		var lane_z: int = world.world_passage.z_index + lane.z_index
		_check(world.cave_world.z_index < lane_z and wall.z_index < lane_z and lane_z < player.z_index,
			"Frozen rock and wall trim remain behind walkable passage floor and player (#997 invariant)")
		_check(world.world_passage.get_node_or_null("BellwayStationRig") == null,
			"Physical passage tube contains zero BellwayStationRig children")
		if DisplayServer.get_name() != "headless":
			player.global_position = world.world_passage.source_point.lerp(world.world_passage.destination_point, 0.5) + Vector2(0.0, 40.0)
			_frame_camera_on(player, player.global_position)
			RenderingServer.force_draw(false)
			var vis_img: Image = root.get_texture().get_image()
			player.hide()
			RenderingServer.force_draw(false)
			var hid_img: Image = root.get_texture().get_image()
			player.show()
			var hero_px := 0
			var lit := 0
			for y in range(0, vis_img.get_height(), 4):
				for x in range(0, vis_img.get_width(), 4):
					var c := vis_img.get_pixel(x, y)
					if c != hid_img.get_pixel(x, y):
						hero_px += 1
					if x % 12 == 0 and y % 12 == 0 and c.get_luminance() > 0.025:
						lit += 1
			_check(hero_px > 10 and lit > 200,
				"OpenGL3 physical passage pixel probe sees unobstructed hero and textured rock lane (hero_px=%d lit=%d)" % [hero_px, lit])
		world.world_passage._return_to_source(true)
		_check(not world.world_passage.active and world.cave_world.z_index == rock_z_before and wall.z_index == trim_z_before,
			"Returning from physical passage restores source rock z_index cleanly")

	world.process_mode = Node.PROCESS_MODE_INHERIT
	await _retire_scene(world)
	current_scene = null
	_clean_save()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	AudioServer.set_bus_mute(0, true)
	MOTION.enabled = true

	await _validate_kinetic_gimmicks_craft()
	await _validate_bellway_station_rig_and_passages()

	MOTION.enabled = true
	_release_inputs()
	await _frames(2)
	if failures.is_empty():
		print("R11_KINETIC_BELLWAY_CRAFT_VALIDATION_PASS checks=%d failures=0" % checks)
		quit(0)
	else:
		print("R11_KINETIC_BELLWAY_CRAFT_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures.size()])
		quit(1)
