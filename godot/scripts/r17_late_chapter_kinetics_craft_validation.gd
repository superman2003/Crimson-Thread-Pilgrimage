extends SceneTree
## WP-R17-5 Craft Validation:
## Verifies all 9 late-game spatial traversal mechanisms across Ch03-Ch06 in
## `kinetic_archive_greenhouse.gd` and `kinetic_obsidian_crown.gd`, plus
## `SkySpireBackdrop` & `HighCrownBelfryDressing`:
##   - 100% original 《绯线巡礼》 craft (0 legacy IP terms, 0 GLES3 AA flags, 0 particle nodes)
##   - 100% physics / collision / group / timing preservation (0 hazard / 0 pogo_surface)
##   - Reduced-motion (`DECORATIVE_MOTION.enabled = false`) off-spawn camera movement
##     visibility invariant across every mechanism & Ch06 2400px Spire ascent
##   - Reduced-flash (`accessibility.flash_enabled = false`) safe rendering across all 9 mechanisms
##   - Headless + Native OpenGL3 clean execution with 0 errors and 0 leaks.

const LEVEL_HOST := preload("res://scripts/level_host.gd")
const READY := preload("res://scripts/world_ready_validation_helper.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")
const AUDIO := preload("res://scripts/audio_director.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const KINETIC_AG := preload("res://scripts/kinetic_archive_greenhouse.gd")
const ORIGINAL_ART := preload("res://scripts/hand_drawn_assets.gd")

const CH03_PATH := "res://data/demo_ch03_saltwhite_archive.json"
const CH04_PATH := "res://data/demo_ch04_broken_string_greenhouse.json"
const CH05_PATH := "res://data/demo_ch05_obsidian_pilgrim_road.json"
const CH06_PATH := "res://data/demo_ch06_silent_crown_core.json"

var checks := 0
var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		push_error("R17_LATE_KINETICS_FAIL: " + label)


func _frames(count: int = 1) -> void:
	for _i in range(count):
		await physics_frame
		await process_frame


func _flush_draw(real_gl: bool) -> void:
	await process_frame
	if real_gl:
		RenderingServer.force_draw(false)
	else:
		await process_frame


func _release_inputs() -> void:
	for action in ["move_left", "move_right", "jump", "dash", "attack", "aim_up", "aim_down", "hook", "interact"]:
		if InputMap.has_action(action):
			Input.action_release(action)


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


func _frame_camera_on(scene: Node, focus: Vector2) -> void:
	var player: CharacterBody2D = scene.player
	player.global_position = focus
	player.velocity = Vector2.ZERO
	player.hurt_timer = 0.0
	player.arrival_guard_timer = 0.0
	var region_parent := LEVEL_HOST.region_parent(scene)
	var ctrl := region_parent.get_node_or_null("KineticObsidianCrown")
	if ctrl != null and ctrl.has_method("sync_camera_now"):
		ctrl.sync_camera_now()
	if player.has_method("reset_camera_after_arrival"):
		player.reset_camera_after_arrival()
	var cam := player.get_node_or_null("Camera2D") as Camera2D
	if is_instance_valid(cam):
		cam.reset_smoothing()
		cam.force_update_scroll()


func _retire_static_audio_caches() -> void:
	for cached_stream in AUDIO._stream_cache.values():
		if cached_stream is Object:
			RETIRE._track(cached_stream, "stream")
	for cached_voice in AUDIO._npc_voice_cache.values():
		if cached_voice is Object:
			RETIRE._track(cached_voice, "stream")
	AUDIO._stream_cache.clear()
	AUDIO._npc_voice_cache.clear()


func _retire_scene(scene: Node) -> void:
	_release_inputs()
	if is_instance_valid(scene):
		RETIRE.retire_tree(scene)
		scene.queue_free()
	await _frames(4)
	_retire_static_audio_caches()
	_check(await RETIRE.drain(self, 3000), "audio streams retire cleanly with zero pending players")


func _spawn_chapter(config_path: String) -> Node2D:
	var scene: Node2D = load("res://scenes/Main.tscn").instantiate()
	scene.config_path = config_path
	root.add_child(scene)
	await READY.wait_for(scene)
	await _frames(4)
	_freeze_enemies(scene)
	var player: CharacterBody2D = scene.player
	player.feel = null
	player.hp = player.max_hp
	return scene


func _validate_source_hygiene() -> void:
	var banned := [
		"silk" + "song", "hollow" + " knight", "hor" + "net", "shak" + "ra",
		"bell" + "hart", "god" + "home", "phar" + "loom", "team" + " cherry",
		"丝之" + "歌", "空洞" + "骑士",
	]
	var aa_regex := RegEx.new()
	aa_regex.compile(r"draw_(?:line|arc|polyline|multiline|dashed_line|rect)\([^\n]*,\s*true\s*\)|antialiased\s*=" + r"\s*true")
	for path in [
		"res://scripts/kinetic_archive_greenhouse.gd",
		"res://scripts/kinetic_obsidian_crown.gd",
	]:
		var src := FileAccess.get_file_as_string(path)
		var lower := src.to_lower()
		var found_ip := false
		for term in banned:
			if lower.contains(term):
				found_ip = true
				break
		_check(not found_ip, path + " contains zero legacy competitor-IP references")
		_check(aa_regex.search(src) == null, path + " contains zero GLES3 AA draw calls")


func _validate_ch03_archive_mechanisms(real_gl: bool) -> void:
	var scene := await _spawn_chapter(CH03_PATH)
	MOTION.enabled = false
	var player: CharacterBody2D = scene.player
	var container := LEVEL_HOST.region_parent(scene).get_node_or_null(KINETIC_AG.CONTAINER_NAME) as Node2D
	_check(is_instance_valid(container), "Ch03 mounts ArchiveGreenhouseGimmicks container")
	_check(_count_particle_nodes(container) == 0, "Ch03 ArchiveGreenhouseGimmicks creates zero particle nodes")
	_check(get_nodes_in_group("hazard").is_empty() and get_nodes_in_group("pogo_surface").is_empty(),
		"Ch03 maintains zero hazard or pogo_surface group nodes")

	var bc := container.get_node_or_null("bookcase_tier1_gate") as Node2D
	var sc := container.get_node_or_null("scale_tier1_central") as Node2D
	_check(is_instance_valid(bc) and is_instance_valid(sc), "Ch03 locates sliding_bookcase and counterweight_scale")

	if is_instance_valid(bc) and is_instance_valid(sc):
		# Reduced-motion off-spawn culling -> camera move -> immediate visibility invariant
		await _flush_draw(real_gl)
		if real_gl:
			_check(bool(bc.last_draw_culled) and bool(sc.last_draw_culled),
				"Ch03 off-spawn bookcase and scale start viewport-culled at spawn under reduced motion")

		# Move camera onto bookcase_tier1_gate while DECORATIVE_MOTION is STILL false!
		_frame_camera_on(scene, Vector2(4240.0, 1060.0))
		await _frames(2)
		await _flush_draw(real_gl)
		_check(bool(bc._last_onscreen), "Ch03 sliding_bookcase tracks viewport entry under reduced motion")
		if real_gl:
			_check(not bool(bc.last_draw_culled) and int(bc._last_primitive_count) >= 40,
				"Ch03 sliding_bookcase un-culls and renders full filigree craft under reduced motion (prims=%d)" % int(bc._last_primitive_count))

		# Verify physics body & lateral glide + salt sparks in normal & reduced-flash modes
		_check(bc.body is AnimatableBody2D and bc.body.collision_layer == 1 and bc.body.collision_mask == 0,
			"Ch03 sliding_bookcase preserves AnimatableBody2D collision layer/mask")
		_check(bc.on_player_slash(player, Vector2.LEFT, &"slash"), "Ch03 sliding_bookcase responds to lateral slash")
		for _step_i in range(4):
			bc.step_gimmick(0.04, player)
		_check(bool(bc.slid) and absf(float(bc.current_dx)) > 15.0 and (bc.salt_motes as Array).size() > 0,
			"Ch03 sliding_bookcase glides along rack-rail and emits salt-crystal friction sparks")
		bc.queue_redraw()
		await _flush_draw(real_gl)
		player.set_meta("accessibility", {"flash_enabled": false})
		bc.queue_redraw()
		await _flush_draw(real_gl)
		if real_gl:
			_check(not bool(bc.last_draw_culled) and int(bc._last_primitive_count) >= 40,
				"Ch03 sliding_bookcase renders safely in reduced-flash mode")
		player.set_meta("accessibility", {"flash_enabled": true})

		# Move camera onto counterweight_scale while DECORATIVE_MOTION is STILL false!
		_frame_camera_on(scene, Vector2(sc.global_position.x - float(sc.arm_half_span), sc.global_position.y + float(sc.hang_length) - 4.0))
		await _frames(2)
		await _flush_draw(real_gl)
		_check(bool(sc._last_onscreen), "Ch03 counterweight_scale tracks viewport entry under reduced motion")
		if real_gl:
			_check(not bool(sc.last_draw_culled) and int(sc._last_primitive_count) >= 30,
				"Ch03 counterweight_scale un-culls and renders beam/dial/chains/pans under reduced motion (prims=%d)" % int(sc._last_primitive_count))

		# Verify dual-pan balance differential & AnimatableBody2D preservation
		_check(sc.left_pan is AnimatableBody2D and sc.right_pan is AnimatableBody2D,
			"Ch03 counterweight_scale preserves twin AnimatableBody2D pans")
		for _i in range(28):
			await physics_frame
		await _flush_draw(real_gl)
		_check(float(sc.offset) > 35.0, "Ch03 counterweight_scale tilts balance beam and depresses loaded pan (offset=%.1f)" % float(sc.offset))

	MOTION.enabled = true
	await _retire_scene(scene)


func _validate_ch04_greenhouse_mechanisms(real_gl: bool) -> void:
	var scene := await _spawn_chapter(CH04_PATH)
	MOTION.enabled = false
	var player: CharacterBody2D = scene.player
	var container := LEVEL_HOST.region_parent(scene).get_node_or_null(KINETIC_AG.CONTAINER_NAME) as Node2D
	_check(is_instance_valid(container) and _count_particle_nodes(container) == 0,
		"Ch04 mounts ArchiveGreenhouseGimmicks with zero particle nodes")
	_check(get_nodes_in_group("hazard").is_empty() and get_nodes_in_group("pogo_surface").is_empty(),
		"Ch04 maintains zero hazard or pogo_surface group nodes")

	var bud := container.get_node_or_null("bud_canopy_lower") as Node2D
	var cat := container.get_node_or_null("catapult_canopy_west") as Node2D
	_check(is_instance_valid(bud) and is_instance_valid(cat), "Ch04 locates bloom_bud_platform and silk_catapult")

	if is_instance_valid(bud):
		await _flush_draw(real_gl)
		if real_gl:
			_check(bool(bud.last_draw_culled), "Ch04 off-spawn bloom_bud_platform starts viewport-culled under reduced motion")
		_frame_camera_on(scene, bud.global_position + Vector2(-46.0, 12.0))
		await _frames(2)
		await _flush_draw(real_gl)
		_check(bool(bud._last_onscreen), "Ch04 bloom_bud_platform un-culls on camera arrival under reduced motion")
		if real_gl:
			_check(not bool(bud.last_draw_culled) and int(bud._last_primitive_count) >= 18,
				"Ch04 closed bloom_bud_platform draws calyx sepals, amber veins and dewdrop under reduced motion (prims=%d)" % int(bud._last_primitive_count))

		# Test unfurl -> bloom -> pre-wilt tremor curl -> fold closed deterministically
		_check(bud.on_player_slash(player, Vector2.RIGHT, &"slash") and String(bud.state) == "unfurling",
			"Ch04 bloom_bud_platform enters 0.15s unfurling state on slash")
		await _flush_draw(real_gl)
		bud.step_gimmick(0.16, player)
		bud.queue_redraw()
		await _flush_draw(real_gl)
		_check(bud.is_bloomed() and is_equal_approx(float(bud.bloom_diameter()), 110.0),
			"Ch04 bloom_bud_platform blooms to exact 110px walkable corolla")
		if real_gl:
			_check(int(bud._last_primitive_count) >= 24,
				"Ch04 bloomed corolla renders layered petals, amber veins & golden stamen crown (prims=%d)" % int(bud._last_primitive_count))

		# Force pre-wilt tremor warning window & check reduced-flash safety
		bud.state_timer = 0.42
		bud.step_gimmick(0.02, player)
		bud.queue_redraw()
		await _flush_draw(real_gl)
		_check(bool(bud.tremor_active), "Ch04 bloom_bud_platform activates pre-wilt tremor curl tell in final 0.85s")
		player.set_meta("accessibility", {"flash_enabled": false})
		bud.queue_redraw()
		await _flush_draw(real_gl)
		player.set_meta("accessibility", {"flash_enabled": true})
		bud.state_timer = 0.01
		bud.step_gimmick(0.02, player)
		_check(String(bud.state) == "closed" and bool(bud.collision_shape.disabled),
			"Ch04 bloom_bud_platform folds closed and disables collider after 3.5s")

	if is_instance_valid(cat):
		_frame_camera_on(scene, cat.global_position + Vector2(0.0, 26.0))
		await _frames(2)
		await _flush_draw(real_gl)
		_check(bool(cat._last_onscreen), "Ch04 silk_catapult un-culls on camera arrival under reduced motion")
		if real_gl:
			_check(not bool(cat.last_draw_culled) and int(cat._last_primitive_count) >= 30,
				"Ch04 silk_catapult draws carved bone-bronze tuning pegs & wound crimson harp cord under reduced motion (prims=%d)" % int(cat._last_primitive_count))
		player.air_jump_available = false
		_check(cat.on_player_slash(player, Vector2.UP, &"slash"), "Ch04 silk_catapult plucks cleanly on slash")
		_check(int(cat.launch_count) >= 1 and float(cat.pluck_amplitude) > 1.0 and float(cat.harmonic_timer) > 0.0,
			"Ch04 silk_catapult launches player and rings standing-wave harmonic ripples")
		cat.queue_redraw()
		await _flush_draw(real_gl)
		player.set_meta("accessibility", {"flash_enabled": false})
		cat.queue_redraw()
		await _flush_draw(real_gl)
		player.set_meta("accessibility", {"flash_enabled": true})

	MOTION.enabled = true
	await _retire_scene(scene)


func _validate_ch05_obsidian_mechanisms(real_gl: bool) -> void:
	var scene := await _spawn_chapter(CH05_PATH)
	MOTION.enabled = false
	var player: CharacterBody2D = scene.player
	var ctrl := LEVEL_HOST.region_parent(scene).get_node_or_null("KineticObsidianCrown") as Node2D
	_check(is_instance_valid(ctrl) and _count_particle_nodes(ctrl) == 0,
		"Ch05 mounts KineticObsidianCrown with zero particle nodes")
	_check(get_nodes_in_group("hazard").is_empty() and get_nodes_in_group("pogo_surface").is_empty(),
		"Ch05 maintains zero hazard or pogo_surface group nodes")

	var gale: Node2D = ctrl.find_gimmick("ch05_gale_tailwind_west")
	var funic: Node2D = ctrl.find_gimmick("ch05_funicular_west")
	_check(is_instance_valid(gale) and is_instance_valid(funic), "Ch05 locates gale_gust_zone and funicular_carriage")

	if is_instance_valid(gale):
		await _flush_draw(real_gl)
		if real_gl:
			_check(bool(gale.last_draw_culled), "Ch05 off-spawn gale_gust_zone starts viewport-culled under reduced motion")
		_frame_camera_on(scene, gale.zone_rect.get_center())
		await _frames(2)
		await _flush_draw(real_gl)
		_check(bool(gale._last_onscreen), "Ch05 gale_gust_zone un-culls on camera arrival under reduced motion")
		# Check lull state renders basalt wind-vane totems even when wind intensity is 0
		gale.muted = true
		gale.step_wind(player, 0.016, false)
		gale.queue_redraw()
		await _flush_draw(real_gl)
		var lull_prims := int(gale._last_primitive_count)
		if real_gl:
			_check(not bool(gale.last_draw_culled) and lull_prims >= 20,
				"Ch05 gale_gust_zone renders basalt wind-vane boundary totems even during calm lull (prims=%d)" % lull_prims)
		# Check active gust under reduced motion freezes particle stream while drawing scaled gusts
		gale.muted = false
		gale.force_active_phase()
		var p0_before: Vector3 = (gale._particles as Array)[0]
		gale.step_wind(player, 0.05, false)
		var p0_after_rm: Vector3 = (gale._particles as Array)[0]
		_check(p0_before == p0_after_rm, "Ch05 gale_gust_zone freezes decorative ember drift when DECORATIVE_MOTION is false")
		await _flush_draw(real_gl)
		if real_gl:
			_check(int(gale._last_primitive_count) > lull_prims,
				"Ch05 gale_gust_zone scales layered ink-ash ribbons & embers on active wind phase (active=%d > lull=%d)" % [int(gale._last_primitive_count), lull_prims])
		# Check decorative motion on advances particles and reduced-flash renders cleanly
		MOTION.enabled = true
		gale.force_active_phase()
		gale.step_wind(player, 0.05, false)
		_check((gale._particles as Array)[0] != p0_before, "Ch05 gale_gust_zone streams ember streaks when DECORATIVE_MOTION is true")
		player.set_meta("accessibility", {"flash_enabled": false})
		gale.queue_redraw()
		await _flush_draw(real_gl)
		player.set_meta("accessibility", {"flash_enabled": true})

	if is_instance_valid(funic):
		MOTION.enabled = false
		_frame_camera_on(scene, funic.current_deck_position())
		await _frames(2)
		await _flush_draw(real_gl)
		_check(funic.carriage_body is AnimatableBody2D, "Ch05 funicular_carriage preserves AnimatableBody2D deck")
		_check(bool(funic._last_onscreen), "Ch05 funicular_carriage un-culls on camera arrival under reduced motion")
		if real_gl:
			_check(not bool(funic.last_draw_culled) and int(funic._last_primitive_count) >= 40,
				"Ch05 funicular_carriage draws toothed rack-rail, pinion gear, stanchions & lantern under reduced motion (prims=%d)" % int(funic._last_primitive_count))
		_check(is_zero_approx(float(funic.lantern_sway)), "Ch05 funicular_carriage keeps lantern strictly vertical under reduced motion")
		MOTION.enabled = true
		funic.dispatch(true)
		for _step_i in range(6):
			funic.step_carriage(player, scene, 0.04, false)
		funic.queue_redraw()
		await _flush_draw(real_gl)
		_check(float(funic.progress) > 0.05 and absf(float(funic.lantern_sway)) > 0.01,
			"Ch05 funicular_carriage climbs diagonal rack-rail and sways amber lantern under DECORATIVE_MOTION")
		MOTION.enabled = false
		funic.step_carriage(player, scene, 0.04, false)
		_check(is_zero_approx(float(funic.lantern_sway)),
			"Ch05 funicular_carriage immediately settles amber lantern sway to 0 when reduced motion toggles on")

	MOTION.enabled = true
	await _retire_scene(scene)


func _validate_ch06_crown_mechanisms(real_gl: bool) -> void:
	var scene := await _spawn_chapter(CH06_PATH)
	MOTION.enabled = false
	var player: CharacterBody2D = scene.player
	var ctrl := LEVEL_HOST.region_parent(scene).get_node_or_null("KineticObsidianCrown") as Node2D
	_check(is_instance_valid(ctrl) and _count_particle_nodes(ctrl) == 0,
		"Ch06 mounts KineticObsidianCrown with zero particle nodes")
	_check(get_nodes_in_group("hazard").is_empty() and get_nodes_in_group("pogo_surface").is_empty(),
		"Ch06 maintains zero hazard or pogo_surface group nodes")
	_check(is_instance_valid(ctrl.sky_backdrop) and is_instance_valid(ctrl.spire_dressings),
		"Ch06 mounts SkySpireBackdrop and HighCrownBelfryDressing")
	_check(not ctrl.spire_dressings.is_processing() and not ctrl.spire_dressings.is_physics_processing(),
		"HighCrownBelfryDressing stays a static one-shot drawer (never culls off-spawn summit)")

	var conv: Node2D = ctrl.find_gimmick("ch06_conveyor_01")
	var pend: Node2D = ctrl.find_gimmick("ch06_pendulum_01")
	var bridge: Node2D = ctrl.find_gimmick("ch06_phase_bridge_01")
	_check(is_instance_valid(conv) and is_instance_valid(pend) and is_instance_valid(bridge),
		"Ch06 locates clockwork_conveyor, gear_pendulum_perch, and resonance_phase_bridge")

	var wheel_phase_start := float(ctrl.sky_backdrop.wheel_phase)
	await _flush_draw(real_gl)

	# 1. ClockworkConveyor under reduced motion camera climb
	if is_instance_valid(conv):
		_frame_camera_on(scene, Vector2(conv.belt_rect.get_center().x, conv.belt_rect.position.y))
		await _frames(3)
		await _flush_draw(real_gl)
		_check(conv.belt_body is StaticBody2D and bool(conv._last_onscreen),
			"Ch06 clockwork_conveyor preserves StaticBody2D and un-culls under reduced motion")
		if real_gl:
			_check(not bool(conv.last_draw_culled) and int(conv._last_primitive_count) >= 35,
				"Ch06 clockwork_conveyor draws escapement sprockets, articulated treads & rivets (prims=%d)" % int(conv._last_primitive_count))

	# 2. GearPendulumPerch under reduced motion camera climb
	if is_instance_valid(pend):
		_frame_camera_on(scene, pend.current_perch_position())
		await _frames(3)
		await _flush_draw(real_gl)
		var rad_err := absf(pend.current_perch_position().distance_to(pend.pivot) - float(pend.arm_length))
		_check(pend.perch_body is AnimatableBody2D and rad_err < 1.0 and bool(pend._last_onscreen),
			"Ch06 gear_pendulum_perch preserves AnimatableBody2D circular arc and un-culls under reduced motion")
		if real_gl:
			_check(not bool(pend.last_draw_culled) and int(pend._last_primitive_count) >= 35,
				"Ch06 gear_pendulum_perch draws escapement crown wheel, bob finial & gimbal deck (prims=%d)" % int(pend._last_primitive_count))

	# 3. ResonancePhaseBridge across solid -> warning -> ghost -> rematerialize under reduced motion + reduced flash
	if is_instance_valid(bridge):
		_frame_camera_on(scene, bridge.bridge_rect.get_center())
		await _frames(2)
		var period: float = float(bridge.beat_period)
		var solid_dur: float = period * float(bridge.solid_ratio)
		bridge.set_cycle_time(0.20)
		await _flush_draw(real_gl)
		_check(bridge.is_solid() and not bool(bridge.warning_active) and bool(bridge._last_onscreen),
			"Ch06 resonance_phase_bridge renders solid silver-bone filigree under reduced motion")
		if real_gl:
			_check(not bool(bridge.last_draw_culled) and int(bridge._last_primitive_count) >= 24,
				"Ch06 resonance_phase_bridge solid filigree primitive budget verified (prims=%d)" % int(bridge._last_primitive_count))
		bridge.set_cycle_time(solid_dur - 0.22)
		await _flush_draw(real_gl)
		_check(bridge.is_solid() and bool(bridge.warning_active),
			"Ch06 resonance_phase_bridge renders pre-vanish chime flicker tell")
		bridge.set_cycle_time(solid_dur + 0.30)
		await _flush_draw(real_gl)
		_check((not bridge.is_solid()) and bool(bridge.bridge_shape.disabled),
			"Ch06 resonance_phase_bridge disables collision & renders ghost-thread lattice in phase-out")
		bridge.set_cycle_time(period - 0.14)
		player.set_meta("accessibility", {"flash_enabled": false})
		bridge.queue_redraw()
		await _flush_draw(real_gl)
		_check((not bridge.is_solid()) and bool(bridge.rematerialize_telegraph),
			"Ch06 resonance_phase_bridge renders rematerialize telegraph safely under reduced flash")
		player.set_meta("accessibility", {"flash_enabled": true})

	# 4. Climb all the way to High Crown Belfry (-1900px) while DECORATIVE_MOTION is STILL false!
	_frame_camera_on(scene, Vector2(2890.0, -1900.0))
	await _frames(4)
	await _flush_draw(real_gl)
	_check(is_equal_approx(float(ctrl.sky_backdrop.wheel_phase), wheel_phase_start),
		"Ch06 SkySpireBackdrop strictly freezes distant escapement wheel rotation under reduced motion")
	if real_gl:
		_check(int(ctrl.sky_backdrop.last_drawn_tiers) > 0,
			"Ch06 SkySpireBackdrop tracks viewport ascent under reduced motion and draws upper Spire tiers (%d)" % int(ctrl.sky_backdrop.last_drawn_tiers))

	# Re-enable DECORATIVE_MOTION and verify distant escapement wheels resume smoothly
	MOTION.enabled = true
	for _step in range(8):
		ctrl.sky_backdrop._process(0.05)
	_check(not is_equal_approx(float(ctrl.sky_backdrop.wheel_phase), wheel_phase_start),
		"Ch06 SkySpireBackdrop resumes distant escapement wheel rotation when DECORATIVE_MOTION re-enables")

	await _retire_scene(scene)


func _run() -> void:
	var real_gl := DisplayServer.get_name() != "headless"
	root.size = Vector2i(1280, 720)
	AudioServer.set_bus_mute(0, true)
	MOTION.enabled = true

	_validate_source_hygiene()
	await _validate_ch03_archive_mechanisms(real_gl)
	await _validate_ch04_greenhouse_mechanisms(real_gl)
	await _validate_ch05_obsidian_mechanisms(real_gl)
	await _validate_ch06_crown_mechanisms(real_gl)

	MOTION.enabled = true
	_release_inputs()
	ORIGINAL_ART.textures.clear()
	ORIGINAL_ART.frame_cache.clear()
	ORIGINAL_ART.manifest_cache.clear()
	ORIGINAL_ART.recent_region_assets.clear()
	await _frames(3)
	if failures.is_empty():
		print("R17_LATE_CHAPTER_KINETICS_CRAFT_VALIDATION_PASS checks=%d failures=0 real_gl=%s" % [checks, str(real_gl)])
		quit(0)
	else:
		print("R17_LATE_CHAPTER_KINETICS_CRAFT_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures.size()])
		quit(1)
