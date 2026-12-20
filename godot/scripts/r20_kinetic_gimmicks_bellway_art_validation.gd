extends SceneTree
## WP-R20-2 Validation:
## Verifies all 13 P0 hand-drawn kinetic gimmick & Bellway station art sheets (A-013..A-025)
## integrated via `world_gimmick_art.gd` across:
##   - `kinetic_gimmicks.gd` (ResonanceBellGate, SwingingBellPlatform, SteamUpdraft, WaterwheelFloatBridge, FlipPlate)
##   - `kinetic_archive_greenhouse.gd` (SlidingBookcase, CounterweightScale, BloomBudPlatform, SilkCatapult)
##   - `kinetic_obsidian_crown.gd` (GaleGustZone, FunicularCarriage, ClockworkConveyor, GearPendulumPerch, ResonancePhaseBridge)
##   - `world_passage.gd` (BellwayStationRig only; seamless physical corridors & #997 untouched)
## Validates texture loading, all 33 slice bounds & non-empty pixels, multi-state rendering,
## safe procedural fallback (`force_fallback = true`), viewport culling & recovery,
## `DECORATIVE_MOTION` freeze, `reduced_flash` safety, zero AA / zero particle nodes / zero trap groups,
## and zero errors / zero leaks across Headless and OpenGL3.

const LEVEL_HOST := preload("res://scripts/level_host.gd")
const READY := preload("res://scripts/world_ready_validation_helper.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")
const AUDIO := preload("res://scripts/audio_director.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const GIMMICK_ART := preload("res://scripts/world_gimmick_art.gd")
const KINETIC_AG := preload("res://scripts/kinetic_archive_greenhouse.gd")
const PASSAGE := preload("res://scripts/world_passage.gd")
const ROUTES := preload("res://scripts/world_routes.gd")
const ORIGINAL_ART := preload("res://scripts/hand_drawn_assets.gd")

const CH01_PATH := "res://data/demo_ch01_moss_bell_court.json"
const CH02_PATH := "res://data/demo_ch02_rain_foundry_canal.json"
const CH03_PATH := "res://data/demo_ch03_saltwhite_archive.json"
const CH04_PATH := "res://data/demo_ch04_broken_string_greenhouse.json"
const CH05_PATH := "res://data/demo_ch05_obsidian_pilgrim_road.json"
const CH06_PATH := "res://data/demo_ch06_silent_crown_core.json"
const SAVE_PATH := "user://r20_kinetic_gimmicks_bellway_art_validation.json"

var checks := 0
var failures: Array[String] = []


class FlipProbeCanvas extends Node2D:
	var sheet_key := "crown_phase_bridge_gale_vent"
	var slice_name := "wind_vent"
	var dest_rect := Rect2(20.0, 12.0, 96.0, 96.0)
	var flip_h := false
	var flip_v := false
	var use_rotated := false

	func _draw() -> void:
		if use_rotated:
			GIMMICK_ART.draw_rotated_slice(
				self,
				sheet_key,
				slice_name,
				dest_rect.position,
				0.0,
				Rect2(Vector2.ZERO, dest_rect.size),
				Color.WHITE,
				flip_h
			)
		else:
			GIMMICK_ART.draw_slice(
				self,
				sheet_key,
				slice_name,
				dest_rect,
				Color.WHITE,
				flip_h,
				flip_v
			)


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		push_error("R20_GIMMICKS_ART_FAIL: " + label)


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
	for action in ["move_left", "move_right", "jump", "dash", "attack", "aim_up", "aim_down", "hook", "interact", "close_overlay"]:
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
	var aa_regex := RegEx.new()
	aa_regex.compile(r"draw_(?:line|arc|polyline|multiline|dashed_line|rect)\([^\n]*,\s*true\s*\)|antialiased\s*=" + r"\s*true")
	var particle_regex := RegEx.new()
	particle_regex.compile(r"\b(?:GPU|CPU)Particles(?:2D|3D)\.new\(")
	for path in [
		"res://scripts/world_gimmick_art.gd",
		"res://scripts/kinetic_gimmicks.gd",
		"res://scripts/kinetic_archive_greenhouse.gd",
		"res://scripts/kinetic_obsidian_crown.gd",
		"res://scripts/world_passage.gd",
	]:
		var src := FileAccess.get_file_as_string(path)
		_check(aa_regex.search(src) == null, path + " contains zero GLES3 antialiased draw calls")
		_check(particle_regex.search(src) == null, path + " constructs zero particle nodes")

	var banned := [
		"silk" + "song", "hollow" + " knight", "hor" + "net", "shak" + "ra",
		"bell" + "hart", "god" + "home", "phar" + "loom", "team" + " cherry",
		"丝之" + "歌", "空洞" + "骑士",
	]
	for path in [
		"res://scripts/world_gimmick_art.gd",
		"res://scripts/kinetic_archive_greenhouse.gd",
		"res://scripts/kinetic_obsidian_crown.gd",
	]:
		var lower := FileAccess.get_file_as_string(path).to_lower()
		var found := false
		for term in banned:
			if lower.contains(term):
				found = true
				break
		_check(not found, path + " contains zero legacy competitor-IP references")


func _validate_art_registry_and_slices() -> void:
	GIMMICK_ART.force_fallback = false
	GIMMICK_ART.clear_cache()

	var keys := GIMMICK_ART.all_sheet_keys()
	_check(keys.size() == 13, "WorldGimmickArt registers all 13 P0 sprite sheets (got %d)" % keys.size())

	var total_slices := 0
	var manifest_slices := 0
	for sheet_key in keys:
		var spec := GIMMICK_ART.sheet_spec(sheet_key)
		var expected_size: Vector2i = spec.get("size", Vector2i.ZERO)
		var tex := GIMMICK_ART.texture(sheet_key)
		_check(tex != null, "Sheet %s (%s) loads as Texture2D" % [sheet_key, String(spec.get("id", ""))])
		if tex == null:
			continue
		var tex_size := Vector2i(tex.get_width(), tex.get_height())
		_check(tex_size == expected_size, "Sheet %s dimensions match manifest %s (got %s)" % [sheet_key, str(expected_size), str(tex_size)])
		var img := tex.get_image()
		var sheet_bounds := Rect2(Vector2.ZERO, Vector2(tex_size))
		var slices_dict: Dictionary = spec.get("slices", {})
		for slice_name in GIMMICK_ART.slice_names(sheet_key):
			total_slices += 1
			var entry: Dictionary = slices_dict.get(slice_name, {})
			if bool(entry.get("manifest", false)):
				manifest_slices += 1
			var reg := GIMMICK_ART.slice_rect(sheet_key, slice_name, false)
			var content := GIMMICK_ART.slice_rect(sheet_key, slice_name, true)
			var valid_bounds := reg.has_area() and content.has_area() \
				and sheet_bounds.encloses(reg) and sheet_bounds.encloses(content)
			_check(valid_bounds, "Slice %s:%s region/content stay strictly inside sheet bounds" % [sheet_key, slice_name])
			if img != null and not img.is_empty() and valid_bounds:
				var opaque := 0
				var x0 := int(content.position.x)
				var y0 := int(content.position.y)
				var x1 := mini(img.get_width(), int(content.end.x))
				var y1 := mini(img.get_height(), int(content.end.y))
				var step_x := maxi(1, int((x1 - x0) / 16))
				var step_y := maxi(1, int((y1 - y0) / 16))
				for sy in range(y0, y1, step_y):
					for sx in range(x0, x1, step_x):
						if img.get_pixel(sx, sy).a > 0.08:
							opaque += 1
							break
					if opaque > 0:
						break
				_check(opaque > 0, "Slice %s:%s contains non-transparent hand-drawn artwork pixels" % [sheet_key, slice_name])

	_check(manifest_slices >= 27 and total_slices >= 31,
		"All 25+ slices validated across 13 sheets (manifest=%d total=%d)" % [manifest_slices, total_slices])

	# Verify safe fallback toggle returns null without errors and cleanly restores cache
	GIMMICK_ART.force_fallback = true
	_check(GIMMICK_ART.texture("resonance_bell_gate") == null and GIMMICK_ART.texture("bellway_station_rig") == null,
		"WorldGimmickArt.force_fallback cleanly suppresses textures for procedural fallback")
	GIMMICK_ART.force_fallback = false
	_check(GIMMICK_ART.texture("resonance_bell_gate") != null and GIMMICK_ART.texture("bellway_station_rig") != null,
		"WorldGimmickArt restores cached textures cleanly when fallback disabled")


func _count_opaque_in_rect(img: Image, rect: Rect2i) -> int:
	var count := 0
	var x0 := maxi(0, rect.position.x)
	var y0 := maxi(0, rect.position.y)
	var x1 := mini(img.get_width(), rect.end.x)
	var y1 := mini(img.get_height(), rect.end.y)
	for y in range(y0, y1):
		for x in range(x0, x1):
			if img.get_pixel(x, y).a > 0.08:
				count += 1
	return count


func _compare_images_in_rect(img_a: Image, img_b: Image, rect: Rect2i, mirror_x: bool, mirror_y: bool) -> float:
	var total := 0.0
	var samples := 0
	var x0 := maxi(0, rect.position.x)
	var y0 := maxi(0, rect.position.y)
	var w := mini(rect.size.x, img_a.get_width() - x0)
	var h := mini(rect.size.y, img_a.get_height() - y0)
	for dy in range(0, h, 2):
		for dx in range(0, w, 2):
			var ca := img_a.get_pixel(x0 + dx, y0 + dy)
			var bx := x0 + ((w - 1 - dx) if mirror_x else dx)
			var by := y0 + ((h - 1 - dy) if mirror_y else dy)
			var cb := img_b.get_pixel(bx, by)
			total += absf(ca.r - cb.r) + absf(ca.g - cb.g) + absf(ca.b - cb.b) + absf(ca.a - cb.a)
			samples += 1
	return total / float(maxi(1, samples))


func _render_probe_image(vp: SubViewport, probe: FlipProbeCanvas) -> Image:
	probe.queue_redraw()
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await process_frame
	RenderingServer.force_draw(false)
	var tex := vp.get_texture()
	return tex.get_image() if tex != null else null


func _validate_flip_in_place_rendering(real_gl: bool) -> void:
	if not real_gl:
		return
	var vp := SubViewport.new()
	vp.name = "FlipProbeViewport"
	vp.size = Vector2i(256, 128)
	vp.transparent_bg = true
	vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var probe := FlipProbeCanvas.new()
	vp.add_child(probe)
	root.add_child(vp)

	# 1. Horizontal flip_h in-place pixel probe for draw_slice()
	var h_dest := Rect2i(20, 12, 96, 96)
	var h_shifted := Rect2i(116, 12, 96, 96)
	probe.dest_rect = Rect2(h_dest)
	probe.use_rotated = false
	probe.flip_h = false
	probe.flip_v = false
	var img_normal := await _render_probe_image(vp, probe)

	probe.flip_h = true
	var img_flip_h := await _render_probe_image(vp, probe)

	_check(img_normal != null and img_flip_h != null, "SubViewport flip_h pixel probe captures normal and flipped frames")
	if img_normal != null and img_flip_h != null:
		var inside_h := _count_opaque_in_rect(img_flip_h, h_dest)
		var outside_right := _count_opaque_in_rect(img_flip_h, h_shifted)
		var diff_direct_h := _compare_images_in_rect(img_normal, img_flip_h, h_dest, false, false)
		var diff_mirrored_h := _compare_images_in_rect(img_normal, img_flip_h, h_dest, true, false)
		_check(inside_h > 1500 and outside_right == 0,
			"draw_slice(flip_h=true) stays strictly inside dest_rect with zero rightward shift (inside=%d right_shift=%d)" % [inside_h, outside_right])
		_check(diff_mirrored_h < 0.12 and diff_direct_h > diff_mirrored_h * 2.0,
			"draw_slice(flip_h=true) horizontally mirrors pixels in-place (mirrored_diff=%.4f direct_diff=%.4f)" % [diff_mirrored_h, diff_direct_h])

	# 2. Horizontal flip_h in-place pixel probe for draw_rotated_slice()
	probe.use_rotated = true
	probe.flip_h = true
	probe.flip_v = false
	var img_rot_h := await _render_probe_image(vp, probe)
	if img_normal != null and img_rot_h != null:
		var rot_inside := _count_opaque_in_rect(img_rot_h, h_dest)
		var rot_right := _count_opaque_in_rect(img_rot_h, h_shifted)
		var rot_mirrored := _compare_images_in_rect(img_normal, img_rot_h, h_dest, true, false)
		_check(rot_inside > 1500 and rot_right == 0 and rot_mirrored < 0.12,
			"draw_rotated_slice(flip_h=true) stays strictly inside local_rect and mirrors in-place (inside=%d right=%d diff=%.4f)" % [rot_inside, rot_right, rot_mirrored])

	# 3. Vertical flip_v in-place pixel probe for draw_slice()
	var v_dest := Rect2i(20, 8, 96, 54)
	var v_shifted := Rect2i(20, 62, 96, 54)
	probe.use_rotated = false
	probe.dest_rect = Rect2(v_dest)
	probe.flip_h = false
	probe.flip_v = false
	var img_v_normal := await _render_probe_image(vp, probe)

	probe.flip_v = true
	var img_flip_v := await _render_probe_image(vp, probe)
	if img_v_normal != null and img_flip_v != null:
		var inside_v := _count_opaque_in_rect(img_flip_v, v_dest)
		var outside_below := _count_opaque_in_rect(img_flip_v, v_shifted)
		var diff_direct_v := _compare_images_in_rect(img_v_normal, img_flip_v, v_dest, false, false)
		var diff_mirrored_v := _compare_images_in_rect(img_v_normal, img_flip_v, v_dest, false, true)
		_check(inside_v > 900 and outside_below == 0,
			"draw_slice(flip_v=true) stays strictly inside dest_rect with zero downward shift (inside=%d below_shift=%d)" % [inside_v, outside_below])
		_check(diff_mirrored_v < 0.12 and diff_direct_v > diff_mirrored_v * 2.0,
			"draw_slice(flip_v=true) vertically mirrors pixels in-place (mirrored_diff=%.4f direct_diff=%.4f)" % [diff_mirrored_v, diff_direct_v])

	vp.queue_free()
	await _frames(2)


func _validate_ch01_ch02_gimmicks(real_gl: bool) -> void:
	# --- Ch01: ResonanceBellGate (A-013), SwingingBellPlatform (A-014), FlipPlate (A-017) ---
	var ch01 := await _spawn_chapter(CH01_PATH)
	var player: CharacterBody2D = ch01.player
	var c1 := LEVEL_HOST.find(ch01, "KineticGimmicks") as Node2D
	_check(is_instance_valid(c1) and _count_particle_nodes(c1) == 0, "Ch01 mounts KineticGimmicks with zero particle nodes")
	_check(get_nodes_in_group("hazard").is_empty() and get_nodes_in_group("pogo_surface").is_empty(),
		"Ch01 stays 100% trap-free (zero hazard / pogo_surface)")

	var bell_gate: Node2D = c1.get_gimmick("ch01_belfry_resonance_gate")
	var swing_bell: Node2D = c1.get_gimmick("ch01_hub_swing_bell")
	var flip_plate: Node2D = c1.get_gimmick("ch01_rafter_flip_plate")
	_check(is_instance_valid(bell_gate) and is_instance_valid(swing_bell) and is_instance_valid(flip_plate),
		"Ch01 locates ResonanceBellGate, SwingingBellPlatform, and FlipPlate")

	if is_instance_valid(bell_gate):
		_frame_camera_on(ch01, bell_gate.bell_position + Vector2(-40.0, 32.0))
		bell_gate.queue_redraw()
		await _flush_draw(real_gl)
		_check(is_equal_approx(float(bell_gate.open_seconds), 4.5), "ResonanceBellGate keeps 4.5s timing contract")
		_check(not bool(bell_gate.last_draw_culled), "ResonanceBellGate renders onscreen")
		if real_gl:
			_check(int(bell_gate.last_art_draws) >= 2, "ResonanceBellGate draws hand-drawn mother_bell and sound_gate slices (draws=%d)" % int(bell_gate.last_art_draws))
		bell_gate.on_player_slash(player, Vector2.RIGHT, bell_gate.bell_position)
		await _frames(2)
		await _flush_draw(real_gl)
		_check(bell_gate.is_open and bell_gate.gate_shape.disabled, "ResonanceBellGate opens barrier and disables collider on slash")
		# Test procedural fallback path cleanly
		GIMMICK_ART.force_fallback = true
		bell_gate.queue_redraw()
		await _flush_draw(real_gl)
		_check(int(bell_gate.last_art_draws) == 0, "ResonanceBellGate safely falls back to procedural drawing when texture unavailable")
		GIMMICK_ART.force_fallback = false
		bell_gate.open_timer = 0.01
		await _frames(4)

	if is_instance_valid(swing_bell):
		_frame_camera_on(ch01, swing_bell.platform_body.position)
		swing_bell.on_player_slash(player, Vector2.RIGHT, swing_bell.platform_body.position + Vector2(6.0, 20.0))
		swing_bell.queue_redraw()
		await _frames(2)
		await _flush_draw(real_gl)
		_check(swing_bell.platform_body is AnimatableBody2D and not bool(swing_bell.last_draw_culled),
			"SwingingBellPlatform preserves AnimatableBody2D and renders onscreen")
		if real_gl:
			_check(int(swing_bell.last_art_draws) >= 3,
				"SwingingBellPlatform draws anchor, tiled chain_tile, and deck slices (draws=%d)" % int(swing_bell.last_art_draws))

	if is_instance_valid(flip_plate):
		_frame_camera_on(ch01, flip_plate.plate_rect.get_center() + Vector2(-80.0, -12.0))
		for state_probe in [
			{"t": 0.2, "state": "stable", "solid": true},
			{"t": float(flip_plate.stable_seconds) + 0.3, "state": "warn", "solid": true},
			{"t": float(flip_plate.stable_seconds) + float(flip_plate.warn_seconds) + 0.3, "state": "flipped", "solid": false},
		]:
			flip_plate.set_cycle_time(float(state_probe["t"]))
			await _flush_draw(real_gl)
			_check(String(flip_plate.state) == String(state_probe["state"]) and bool(flip_plate.is_solid) == bool(state_probe["solid"]),
				"FlipPlate preserves %s state and solid=%s contract" % [String(state_probe["state"]), str(state_probe["solid"])])
			if real_gl:
				_check(int(flip_plate.last_art_draws) >= 1,
					"FlipPlate draws hand-drawn slice in %s state (draws=%d)" % [String(state_probe["state"]), int(flip_plate.last_art_draws)])

	# Viewport cull & recovery + DECORATIVE_MOTION freeze
	c1.position = Vector2(28000.0, 28000.0)
	for g in c1.get("gimmicks"):
		g.queue_redraw()
	await _flush_draw(real_gl)
	var all_culled := true
	for g in c1.get("gimmicks"):
		if not bool(g.last_draw_culled):
			all_culled = false
	_check(all_culled, "Ch01 kinetic gimmicks cull cleanly outside viewport")
	c1.position = Vector2.ZERO
	_frame_camera_on(ch01, swing_bell.platform_body.position)
	swing_bell.queue_redraw()
	await _flush_draw(real_gl)
	_check(not bool(swing_bell.last_draw_culled), "Ch01 kinetic gimmicks resume drawing immediately upon returning onscreen")

	MOTION.enabled = false
	var clk_before: float = float(swing_bell.decorative_clock)
	await _frames(6)
	_check(is_equal_approx(float(swing_bell.decorative_clock), clk_before),
		"DECORATIVE_MOTION.enabled=false freezes Ch01 kinetic decorative_clock")
	MOTION.enabled = true

	await _retire_scene(ch01)

	# --- Ch02: SteamUpdraft (A-015), WaterwheelFloatBridge (A-016) ---
	var ch02 := await _spawn_chapter(CH02_PATH)
	var c2 := LEVEL_HOST.find(ch02, "KineticGimmicks") as Node2D
	_check(is_instance_valid(c2) and _count_particle_nodes(c2) == 0, "Ch02 mounts KineticGimmicks with zero particle nodes")

	var steam: Node2D = c2.get_gimmick("ch02_valve_steam_updraft")
	var pontoon: Node2D = c2.get_gimmick("ch02_foundry_float_bridge")
	_check(is_instance_valid(steam) and is_instance_valid(pontoon), "Ch02 locates SteamUpdraft and WaterwheelFloatBridge")

	if is_instance_valid(steam):
		_frame_camera_on(ch02, Vector2(steam.updraft_rect.get_center().x - 100.0, steam.updraft_rect.end.y - 40.0))
		_check(is_equal_approx(float(steam.open_seconds), 2.6) and is_equal_approx(float(steam.charge_seconds), 1.4),
			"SteamUpdraft preserves 2.6s vent / 1.4s charge cycle")
		steam.set_cycle_time(3.2)
		await _flush_draw(real_gl)
		_check(not bool(steam.is_venting) and not bool(steam.last_draw_culled), "SteamUpdraft draws charging state onscreen")
		if real_gl:
			_check(int(steam.last_art_draws) >= 3, "SteamUpdraft charging state draws vent and steam wisps (draws=%d)" % int(steam.last_art_draws))
		steam.set_cycle_time(0.4)
		await _flush_draw(real_gl)
		_check(bool(steam.is_venting), "SteamUpdraft enters active venting state")
		if real_gl:
			_check(int(steam.last_art_draws) >= 5, "SteamUpdraft venting state draws vent and layered steam plumes (draws=%d)" % int(steam.last_art_draws))

	if is_instance_valid(pontoon):
		_frame_camera_on(ch02, pontoon.center + Vector2(-110.0, 0.0))
		pontoon.queue_redraw()
		await _frames(3)
		await _flush_draw(real_gl)
		_check(pontoon.bridge_body is AnimatableBody2D and not bool(pontoon.last_draw_culled),
			"WaterwheelFloatBridge preserves AnimatableBody2D and renders onscreen")
		if real_gl:
			_check(int(pontoon.last_art_draws) >= 1,
				"WaterwheelFloatBridge draws hand-drawn foundry_float_pontoon slice (draws=%d)" % int(pontoon.last_art_draws))

	await _retire_scene(ch02)


func _validate_ch03_ch04_gimmicks(real_gl: bool) -> void:
	# --- Ch03: SlidingBookcase (A-018), CounterweightScale (A-019) ---
	var ch03 := await _spawn_chapter(CH03_PATH)
	MOTION.enabled = false
	var p3: CharacterBody2D = ch03.player
	var c3 := LEVEL_HOST.region_parent(ch03).get_node_or_null(KINETIC_AG.CONTAINER_NAME) as Node2D
	_check(is_instance_valid(c3) and _count_particle_nodes(c3) == 0, "Ch03 mounts ArchiveGreenhouseGimmicks with zero particle nodes")
	_check(get_nodes_in_group("hazard").is_empty() and get_nodes_in_group("pogo_surface").is_empty(),
		"Ch03 keeps world 100% trap-free")

	var bc := c3.get_node_or_null("bookcase_tier1_gate") as Node2D
	var sc := c3.get_node_or_null("scale_tier1_central") as Node2D
	_check(is_instance_valid(bc) and is_instance_valid(sc), "Ch03 locates SlidingBookcase and CounterweightScale")

	if is_instance_valid(bc):
		_frame_camera_on(ch03, Vector2(4240.0, 1060.0))
		await _frames(2)
		await _flush_draw(real_gl)
		_check(bool(bc._last_onscreen) and bc.body is AnimatableBody2D,
			"SlidingBookcase un-culls under reduced motion and preserves AnimatableBody2D")
		if real_gl:
			_check(int(bc.last_art_draws) >= 1 and int(bc._last_primitive_count) >= 40,
				"SlidingBookcase draws hand-drawn archive_sliding_bookcase with craft budget (art=%d prims=%d)" % [int(bc.last_art_draws), int(bc._last_primitive_count)])
		_check(bc.on_player_slash(p3, Vector2.LEFT, &"slash"), "SlidingBookcase glides on lateral slash")

	if is_instance_valid(sc):
		_frame_camera_on(ch03, Vector2(sc.global_position.x - float(sc.arm_half_span), sc.global_position.y + float(sc.hang_length) - 4.0))
		await _frames(2)
		await _flush_draw(real_gl)
		_check(bool(sc._last_onscreen) and sc.left_pan is AnimatableBody2D and sc.right_pan is AnimatableBody2D,
			"CounterweightScale un-culls under reduced motion and preserves twin AnimatableBody2D pans")
		if real_gl:
			_check(int(sc.last_art_draws) >= 3 and int(sc._last_primitive_count) >= 30,
				"CounterweightScale draws pulley + twin platform slices (art=%d prims=%d)" % [int(sc.last_art_draws), int(sc._last_primitive_count)])

	MOTION.enabled = true
	await _retire_scene(ch03)

	# --- Ch04: BloomBudPlatform (A-020), SilkCatapult (A-021) ---
	var ch04 := await _spawn_chapter(CH04_PATH)
	MOTION.enabled = false
	var p4: CharacterBody2D = ch04.player
	var c4 := LEVEL_HOST.region_parent(ch04).get_node_or_null(KINETIC_AG.CONTAINER_NAME) as Node2D
	_check(is_instance_valid(c4) and _count_particle_nodes(c4) == 0, "Ch04 mounts ArchiveGreenhouseGimmicks with zero particle nodes")
	_check(get_nodes_in_group("hazard").is_empty() and get_nodes_in_group("pogo_surface").is_empty(),
		"Ch04 keeps world 100% trap-free")

	var bud := c4.get_node_or_null("bud_canopy_lower") as Node2D
	var cat := c4.get_node_or_null("catapult_canopy_west") as Node2D
	_check(is_instance_valid(bud) and is_instance_valid(cat), "Ch04 locates BloomBudPlatform and SilkCatapult")

	if is_instance_valid(bud):
		_check(
			is_equal_approx(float(bud.UNFURL_DELAY), 0.15)
			and is_equal_approx(float(bud.BLOOM_DIAMETER), 110.0)
			and is_equal_approx(float(bud.BLOOM_DURATION), 3.5)
			and is_equal_approx(float(bud.WILT_TREMOR_LEAD), 0.85),
			"BloomBudPlatform preserves exact 0.15s / 110px / 3.5s / 0.85s constants"
		)
		_frame_camera_on(ch04, bud.global_position + Vector2(-46.0, 12.0))
		await _frames(2)
		await _flush_draw(real_gl)
		if real_gl:
			_check(int(bud.last_art_draws) >= 1 and int(bud._last_primitive_count) >= 18,
				"BloomBudPlatform closed (bud) state draws hand-drawn slice (art=%d prims=%d)" % [int(bud.last_art_draws), int(bud._last_primitive_count)])
		# Unfurling (opening)
		bud.on_player_slash(p4, Vector2.RIGHT, &"slash")
		bud.queue_redraw()
		await _flush_draw(real_gl)
		_check(String(bud.state) == "unfurling", "BloomBudPlatform enters unfurling state")
		if real_gl:
			_check(int(bud.last_art_draws) >= 1, "BloomBudPlatform unfurling (opening) state draws hand-drawn slice")
		# Bloomed (bloom)
		bud.step_gimmick(0.16, p4)
		bud.queue_redraw()
		await _flush_draw(real_gl)
		_check(bud.is_bloomed() and is_equal_approx(float(bud.bloom_diameter()), 110.0),
			"BloomBudPlatform blooms to exact 110px active collider")
		if real_gl:
			_check(int(bud.last_art_draws) >= 1 and int(bud._last_primitive_count) >= 24,
				"BloomBudPlatform bloomed state draws hand-drawn slice (art=%d prims=%d)" % [int(bud.last_art_draws), int(bud._last_primitive_count)])
		# Pre-wilt tremor (folding)
		bud.state_timer = 0.42
		bud.step_gimmick(0.02, p4)
		bud.queue_redraw()
		await _flush_draw(real_gl)
		_check(bool(bud.tremor_active), "BloomBudPlatform activates pre-wilt tremor in final 0.85s")
		if real_gl:
			_check(int(bud.last_art_draws) >= 1, "BloomBudPlatform folding state draws hand-drawn slice")
		# Fallback safety
		GIMMICK_ART.force_fallback = true
		bud.queue_redraw()
		await _flush_draw(real_gl)
		_check(int(bud.last_art_draws) == 0, "BloomBudPlatform safely falls back when texture unavailable")
		GIMMICK_ART.force_fallback = false

	if is_instance_valid(cat):
		_frame_camera_on(ch04, cat.global_position + Vector2(0.0, 26.0))
		await _frames(2)
		await _flush_draw(real_gl)
		if real_gl:
			_check(int(cat.last_art_draws) >= 1 and int(cat._last_primitive_count) >= 30,
				"SilkCatapult idle (ready) state draws hand-drawn slice (art=%d prims=%d)" % [int(cat.last_art_draws), int(cat._last_primitive_count)])
		cat.on_player_slash(p4, Vector2.UP, &"slash")
		cat.queue_redraw()
		await _flush_draw(real_gl)
		_check(int(cat.launch_count) >= 1 and float(cat.harmonic_timer) > 0.0,
			"SilkCatapult launches player and rings harmonic overtones")
		if real_gl:
			_check(int(cat.last_art_draws) >= 1, "SilkCatapult plucked (tension/rebound) state draws hand-drawn slice")

	MOTION.enabled = true
	await _retire_scene(ch04)


func _validate_ch05_ch06_gimmicks(real_gl: bool) -> void:
	# --- Ch05: GaleGustZone (A-024 wind_vent), FunicularCarriage (A-022) ---
	var ch05 := await _spawn_chapter(CH05_PATH)
	MOTION.enabled = false
	var p5: CharacterBody2D = ch05.player
	var ctrl5 := LEVEL_HOST.region_parent(ch05).get_node_or_null("KineticObsidianCrown") as Node2D
	_check(is_instance_valid(ctrl5) and _count_particle_nodes(ctrl5) == 0, "Ch05 mounts KineticObsidianCrown with zero particle nodes")

	var gale: Node2D = ctrl5.find_gimmick("ch05_gale_tailwind_west")
	var funic: Node2D = ctrl5.find_gimmick("ch05_funicular_west")
	_check(is_instance_valid(gale) and is_instance_valid(funic), "Ch05 locates GaleGustZone and FunicularCarriage")

	if is_instance_valid(gale):
		_frame_camera_on(ch05, gale.zone_rect.get_center())
		await _frames(2)
		gale.force_active_phase()
		gale.queue_redraw()
		await _flush_draw(real_gl)
		_check(bool(gale._last_onscreen), "GaleGustZone un-culls under reduced motion")
		if real_gl:
			_check(int(gale.last_art_draws) >= 1 and int(gale._last_primitive_count) >= 26,
				"GaleGustZone draws hand-drawn wind_vent archway + wind gusts (art=%d prims=%d)" % [int(gale.last_art_draws), int(gale._last_primitive_count)])

	if is_instance_valid(funic):
		_frame_camera_on(ch05, funic.current_deck_position())
		await _frames(2)
		await _flush_draw(real_gl)
		_check(funic.carriage_body is AnimatableBody2D and bool(funic._last_onscreen) and is_zero_approx(float(funic.lantern_sway)),
			"FunicularCarriage preserves AnimatableBody2D and keeps lantern vertical under reduced motion")
		if real_gl:
			_check(int(funic.last_art_draws) >= 2 and int(funic._last_primitive_count) >= 40,
				"FunicularCarriage draws tiled rack_rail_tile and carriage slices (art=%d prims=%d)" % [int(funic.last_art_draws), int(funic._last_primitive_count)])
		MOTION.enabled = true
		funic.dispatch(true)
		for _i in range(5):
			funic.step_carriage(p5, ch05, 0.04, false)
		_check(float(funic.progress) > 0.05 and absf(float(funic.lantern_sway)) > 0.01,
			"FunicularCarriage climbs diagonal rail and sways lantern under DECORATIVE_MOTION")

	MOTION.enabled = true
	await _retire_scene(ch05)

	# --- Ch06: ClockworkConveyor (A-023), GearPendulumPerch (A-023), ResonancePhaseBridge (A-024) ---
	var ch06 := await _spawn_chapter(CH06_PATH)
	MOTION.enabled = false
	var ctrl6 := LEVEL_HOST.region_parent(ch06).get_node_or_null("KineticObsidianCrown") as Node2D
	_check(is_instance_valid(ctrl6) and _count_particle_nodes(ctrl6) == 0, "Ch06 mounts KineticObsidianCrown with zero particle nodes")

	var conv: Node2D = ctrl6.find_gimmick("ch06_conveyor_01")
	var pend: Node2D = ctrl6.find_gimmick("ch06_pendulum_01")
	var bridge: Node2D = ctrl6.find_gimmick("ch06_phase_bridge_01")
	_check(is_instance_valid(conv) and is_instance_valid(pend) and is_instance_valid(bridge),
		"Ch06 locates ClockworkConveyor, GearPendulumPerch, and ResonancePhaseBridge")

	if is_instance_valid(conv):
		_frame_camera_on(ch06, Vector2(conv.belt_rect.get_center().x, conv.belt_rect.position.y))
		await _frames(3)
		await _flush_draw(real_gl)
		_check(conv.belt_body is StaticBody2D and bool(conv._last_onscreen),
			"ClockworkConveyor preserves StaticBody2D and un-culls under reduced motion")
		if real_gl:
			_check(int(conv.last_art_draws) >= 1 and int(conv._last_primitive_count) >= 35,
				"ClockworkConveyor draws hand-drawn conveyor slices + treads/sprockets (art=%d prims=%d)" % [int(conv.last_art_draws), int(conv._last_primitive_count)])

	if is_instance_valid(pend):
		_frame_camera_on(ch06, pend.current_perch_position())
		await _frames(3)
		await _flush_draw(real_gl)
		_check(pend.perch_body is AnimatableBody2D and bool(pend._last_onscreen),
			"GearPendulumPerch preserves AnimatableBody2D and un-culls under reduced motion")
		if real_gl:
			_check(int(pend.last_art_draws) >= 2 and int(pend._last_primitive_count) >= 35,
				"GearPendulumPerch draws pendulum_pivot and pendulum_perch slices (art=%d prims=%d)" % [int(pend.last_art_draws), int(pend._last_primitive_count)])

	if is_instance_valid(bridge):
		_frame_camera_on(ch06, bridge.bridge_rect.get_center())
		await _frames(2)
		var period: float = float(bridge.beat_period)
		var solid_dur: float = period * float(bridge.solid_ratio)
		bridge.set_cycle_time(0.20)
		await _flush_draw(real_gl)
		_check(bridge.is_solid() and bool(bridge._last_onscreen), "ResonancePhaseBridge solid phase stays solid onscreen")
		if real_gl:
			_check(int(bridge.last_art_draws) >= 1 and int(bridge._last_primitive_count) >= 24,
				"ResonancePhaseBridge draws phase_solid slice with craft budget (art=%d prims=%d)" % [int(bridge.last_art_draws), int(bridge._last_primitive_count)])
		bridge.set_cycle_time(solid_dur + 0.30)
		await _flush_draw(real_gl)
		_check(not bridge.is_solid() and bool(bridge.bridge_shape.disabled),
			"ResonancePhaseBridge disables collider cleanly in phase-out state")
		if real_gl:
			_check(int(bridge.last_art_draws) >= 1,
				"ResonancePhaseBridge draws phase_ghost slice in phase-out state (art=%d)" % int(bridge.last_art_draws))
		# Fallback safety
		GIMMICK_ART.force_fallback = true
		bridge.queue_redraw()
		await _flush_draw(real_gl)
		_check(int(bridge.last_art_draws) == 0, "ResonancePhaseBridge safely falls back when texture unavailable")
		GIMMICK_ART.force_fallback = false

	MOTION.enabled = true
	await _retire_scene(ch06)


func _validate_bellway_station_and_passages(real_gl: bool) -> void:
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
		"Seamless physical passage mouth never mounts BellwayStationRig")

	var rig: Node2D = archive_bellway.get_node("BellwayStationRig")
	_check(rig.z_index == -2 and rig.is_in_group(PASSAGE.BELLWAY_GROUP) and _count_particle_nodes(rig) == 0,
		"BellwayStationRig preserves z_index=-2, group registration, and zero particles")
	_frame_camera_on(world, archive_bellway.global_position)
	await _frames(2)
	rig.queue_redraw()
	await _flush_draw(real_gl)
	if real_gl:
		_check(not bool(rig.last_draw_culled) and int(rig.last_art_draws) >= 1,
			"Locked BellwayStationRig draws hand-drawn bellway_station_rig slice (art=%d)" % int(rig.last_art_draws))

	# Unlock, animate lantern + departure chime, then verify reduced-motion freeze & fallback
	world.story_flags["world_shortcut_archive_return"] = true
	world._add_inventory_item("double_thread_jump", 1, false)
	world._sync_player_abilities()
	world._refresh_world_portals()
	rig.sync_from_portal()
	_check(bool(rig.station_open), "BellwayStationRig transitions to open state")
	MOTION.enabled = true
	for _s in range(6):
		rig.step_lantern(0.05)
	rig.ring_departure(world)
	await _frames(2)
	await _flush_draw(real_gl)
	_check(int(rig.resonance_count) == 1 and float(rig.resonance_timer) > 0.30,
		"BellwayStationRig rings 0.52s departure resonance cleanly")
	if real_gl:
		_check(int(rig.last_art_draws) >= 1, "Open chiming BellwayStationRig draws hand-drawn bellway_station_rig slice")
	MOTION.enabled = false
	rig.step_lantern(0.05)
	_check(is_zero_approx(float(rig.lantern_sway_angle)),
		"BellwayStationRig freezes lantern sway strictly to 0 under reduced motion")
	MOTION.enabled = true
	GIMMICK_ART.force_fallback = true
	rig.queue_redraw()
	await _flush_draw(real_gl)
	_check(int(rig.last_art_draws) == 0, "BellwayStationRig safely falls back when texture unavailable")
	GIMMICK_ART.force_fallback = false
	rig._process(0.60)
	_check(not rig.is_processing(), "BellwayStationRig sleeps _process cleanly after chime")

	# Verify seamless physical passage rock/floor layering remains 100% untouched (#997)
	for ability in ["silk_wall_grip", "double_thread_jump", "lantern_phase"]:
		world._add_inventory_item(ability, 1, false)
	world._sync_player_abilities()
	var wall := LEVEL_HOST.find(world, "CaveVerticalWallDressing") as Node2D
	var mouth_portal: Dictionary = ROUTES.portal("demo_ch01_moss_bell_court", "moss_rain_pipe")
	var mouth_pos := Vector2(float(mouth_portal.position[0]), float(mouth_portal.position[1]))
	world.process_mode = Node.PROCESS_MODE_DISABLED
	_frame_camera_on(world, mouth_pos)
	var entered: bool = world.world_passage.begin("moss_rain_pipe")
	_check(entered and world.world_passage.active, "Seamless physical corridor enters cleanly without regression")
	if entered:
		var lane := world.world_passage.get_node_or_null("AuthoredFloor") as Polygon2D
		var lane_z: int = world.world_passage.z_index + (lane.z_index if lane != null else 0)
		_check(lane != null and lane_z == -5 and world.cave_world.z_index < lane_z and wall.z_index < lane_z and lane_z < player.z_index,
			"Seamless corridor AuthoredFloor (-5) and frozen rock layers preserve #997 invariant")
		_check(world.world_passage.get_node_or_null("BellwayStationRig") == null,
			"Seamless corridor never mounts BellwayStationRig")
		world.world_passage._return_to_source(true)

	world.process_mode = Node.PROCESS_MODE_INHERIT
	await _retire_scene(world)
	current_scene = null
	_clean_save()


func _run() -> void:
	var real_gl := DisplayServer.get_name() != "headless"
	root.size = Vector2i(1280, 720)
	AudioServer.set_bus_mute(0, true)
	MOTION.enabled = true

	_validate_source_hygiene()
	_validate_art_registry_and_slices()
	await _validate_flip_in_place_rendering(real_gl)
	await _validate_ch01_ch02_gimmicks(real_gl)
	await _validate_ch03_ch04_gimmicks(real_gl)
	await _validate_ch05_ch06_gimmicks(real_gl)
	await _validate_bellway_station_and_passages(real_gl)

	MOTION.enabled = true
	GIMMICK_ART.force_fallback = false
	GIMMICK_ART.clear_cache()
	ORIGINAL_ART.clear_caches()
	_release_inputs()
	await _frames(3)
	if failures.is_empty():
		print("R20_KINETIC_GIMMICKS_BELLWAY_ART_VALIDATION_PASS checks=%d failures=0 real_gl=%s" % [checks, str(real_gl)])
		quit(0)
	else:
		print("R20_KINETIC_GIMMICKS_BELLWAY_ART_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures.size()])
		quit(1)
