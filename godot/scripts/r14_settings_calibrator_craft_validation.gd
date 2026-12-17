extends SceneTree
## R14-2 craft validation: verifies Dual-Well Settings Sanctum forged brass
## filigree (staged vs synchronous parity, row selection 0..3, live volume &
## accessibility slider response, decorative_motion freeze, GLES3 primitive cap)
## and Precision Vernier Stick Deadzone Calibrator (response() math parity,
## clamping, non-finite safety, 4-axis rendering).
const UI := preload("res://scripts/pilgrimage_interface.gd")
const CHROME := preload("res://scripts/settings_calibrator_chrome.gd")
const METER := preload("res://scripts/stick_response_meter.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const CAPTURE := preload("res://scripts/settings_construction_capture_validation.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")

const SAVE_PATH := "user://r14_settings_calibrator_craft_save.json"
const PREFS_PATH := "user://r14_settings_calibrator_craft_prefs.cfg"

var checks := 0
var failures := 0
var world_phase_completed := false


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("R14_SETTINGS_CALIBRATOR_CRAFT FAIL: " + message)


func controls_count(node: Node) -> int:
	if node == null:
		return 0
	var total := 1 if node is Control else 0
	for child in node.get_children():
		total += controls_count(child)
	return total


func control_structure(snapshot: Dictionary) -> Dictionary:
	var result: Dictionary = snapshot.duplicate(true)
	result.erase("size")
	for index in result.children.size():
		result.children[index] = control_structure(result.children[index])
	return result


func force_render_frame() -> void:
	await process_frame
	if DisplayServer.get_name() != "headless":
		RenderingServer.force_draw(false)
		await process_frame


func image_non_uniform(image: Image, region: Rect2i) -> bool:
	if image == null or image.is_empty():
		return false
	var clipped := region.intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	if clipped.size.x <= 0 or clipped.size.y <= 0:
		return false
	var first := image.get_pixel(clipped.position.x, clipped.position.y)
	for y in range(clipped.position.y, clipped.position.y + clipped.size.y, 2):
		for x in range(clipped.position.x, clipped.position.x + clipped.size.x, 2):
			if image.get_pixel(x, y) != first:
				return true
	return false


func image_differs(a: Image, b: Image, region: Rect2i) -> bool:
	if a == null or b == null or a.get_size() != b.get_size():
		return false
	var clipped := region.intersection(Rect2i(Vector2i.ZERO, a.get_size()))
	for y in range(clipped.position.y, clipped.position.y + clipped.size.y, 2):
		for x in range(clipped.position.x, clipped.position.x + clipped.size.x, 2):
			if a.get_pixel(x, y) != b.get_pixel(x, y):
				return true
	return false


func test_stick_response_meter() -> void:
	# 1. Exact static response() math parity across [0.1..0.6], signs, edges & NaN/INF.
	check(METER.response(0.0, 0.2) == 0.0, "zero raw input stays zero")
	check(METER.response(0.19, 0.2) == 0.0 and METER.response(-0.2, 0.2) == 0.0, "values inside deadzone clamp to 0")
	check(METER.response(0.59, 0.6) == 0.0 and METER.response(-0.6, 0.6) == 0.0, "max deadzone boundary clamps cleanly")
	for dz in [0.1, 0.2, 0.35, 0.5, 0.6]:
		for raw in [-1.0, -0.75, -0.4, 0.0, 0.4, 0.75, 1.0]:
			var expected := signf(raw) * clampf((absf(raw) - dz) / (1.0 - dz), 0.0, 1.0)
			check(is_equal_approx(METER.response(raw, dz), expected),
				"response(%.2f, %.2f) matches reference math" % [raw, dz])
	check(METER.response(1.5, 0.2) == 1.0 and METER.response(-2.4, 0.3) == -1.0, "out-of-range stick values clamp to +/-1")
	check(METER.response(NAN, 0.2) == 0.0 and METER.response(INF, 0.2) == 0.0 and METER.response(-INF, 0.2) == 0.0,
		"non-finite raw stick samples return 0")
	check(is_equal_approx(METER.response(0.6, NAN), 0.5), "NaN deadzone falls back to 0.2")
	check(is_equal_approx(METER.response(0.6, INF), 0.5), "INF deadzone falls back to 0.2")
	check(is_equal_approx(METER.response(0.55, 0.02), (0.55 - 0.1) / 0.9), "below-min deadzone clamps to 0.1")
	check(is_equal_approx(METER.response(0.8, 0.95), (0.8 - 0.6) / 0.4), "above-max deadzone clamps to 0.6")
	check(METER.NAMES == ["左 X", "左 Y", "右 X", "右 Y"], "axis label catalogue stays intact")

	# 2. Live 4-axis control state, array duplication, and rendering craft checks.
	var meter := METER.new()
	meter.position = Vector2(40.0, 40.0)
	meter.size = Vector2(660.0, 120.0)
	root.add_child(meter)
	var source := [0.12, -0.58, 0.85, NAN]
	meter.update_sample(source, 0.25)
	source[0] = -0.99
	check(is_equal_approx(float(meter.axes[0]), 0.12) and is_equal_approx(meter.threshold, 0.25),
		"update_sample duplicates array and clamps threshold")
	meter.update_sample([], NAN)
	check(meter.axes.is_empty() and is_equal_approx(meter.threshold, 0.2), "empty axes and NaN deadzone remain safe")
	await force_render_frame()
	if DisplayServer.get_name() != "headless":
		check(meter.last_primitive_count > 0 and meter.last_primitive_count < 65,
			"empty stick meter stays under 65 primitives (%d)" % meter.last_primitive_count)

	meter.update_sample([0.08, -0.62, 0.88, -0.35], 0.2)
	await force_render_frame()
	var img_a: Image = null
	if DisplayServer.get_name() != "headless":
		check(meter.last_primitive_count > 0 and meter.last_primitive_count < 65,
			"populated 4-axis stick meter stays under 65 primitives (%d)" % meter.last_primitive_count)
		img_a = root.get_texture().get_image()
		check(image_non_uniform(img_a, Rect2i(40, 40, 660, 120)),
			"4-axis vernier stick calibrator renders visible details under OpenGL3")

	meter.update_sample([-0.92, 0.45, -0.15, 0.72], 0.55)
	await force_render_frame()
	if DisplayServer.get_name() != "headless":
		check(meter.last_primitive_count > 0 and meter.last_primitive_count < 65,
			"wide-deadzone stick meter stays under 65 primitives (%d)" % meter.last_primitive_count)
		var img_b := root.get_texture().get_image()
		check(image_differs(img_a, img_b, Rect2i(40, 40, 660, 120)),
			"updating deadzone and stick samples visibly moves brass jaws and vernier diamonds")

	meter.free()
	await process_frame


func test_standalone_filigree_motion_and_primitives() -> void:
	var saved_motion: bool = MOTION.enabled
	MOTION.enabled = true
	var chrome := CHROME.new()
	chrome.position = Vector2(135.0, 48.0)
	chrome.size = Vector2(1010.0, 618.0)
	root.add_child(chrome)
	chrome.set_audio_state(0, [100.0, 75.0, 50.0, 25.0])
	chrome.set_accessibility_ratios([0.4, 0.5, 0.75, 0.25, 1.0])
	await force_render_frame()
	if DisplayServer.get_name() != "headless":
		check(chrome.last_primitive_count > 0 and chrome.last_primitive_count < 65,
			"SettingsSanctumFiligree stays strictly under 65 primitives (%d)" % chrome.last_primitive_count)
	var before_elapsed := chrome.pulse_elapsed
	var stepped := chrome.step_motion(0.05)
	check(stepped and chrome.pulse_elapsed > before_elapsed,
		"visible filigree advances subtle harmonic pulse when decorative_motion is enabled")
	await force_render_frame()
	var serial_before_freeze := chrome.redraw_serial
	var elapsed_before_freeze := chrome.pulse_elapsed

	# Freeze invariant: decorative_motion.enabled = false stops all clock advance & idle redraws.
	MOTION.enabled = false
	for unused in 6:
		var moved := chrome.step_motion(0.05)
		check(not moved, "decorative_motion freeze suppresses idle redraw requests")
	await force_render_frame()
	check(is_equal_approx(chrome.pulse_elapsed, elapsed_before_freeze),
		"decorative_motion freeze preserves exact pulse_elapsed")
	check(chrome.redraw_serial == serial_before_freeze,
		"decorative_motion freeze triggers zero idle redraws")

	# Even while frozen, explicit state changes still redraw cleanly.
	chrome.set_audio_state(2, [30.0, 60.0, 90.0, 10.0])
	await force_render_frame()
	if DisplayServer.get_name() != "headless":
		check(chrome.redraw_serial > serial_before_freeze,
			"frozen filigree still redraws on explicit audio state changes")

	MOTION.enabled = saved_motion
	chrome.free()
	await process_frame


func wait_world_ready(scene: Node, timeout_ms: int = 60000) -> bool:
	var deadline := Time.get_ticks_msec() + timeout_ms
	while is_instance_valid(scene) and not scene.initial_region_ready:
		if Time.get_ticks_msec() >= deadline:
			return false
		await process_frame
	return is_instance_valid(scene) and bool(scene.initial_region_ready)


func test_world_settings_parity_and_live_sync() -> void:
	var saved_motion: bool = MOTION.enabled
	MOTION.enabled = false
	root.process_mode = Node.PROCESS_MODE_DISABLED
	var world: Node = load("res://scenes/World.tscn").instantiate()
	world.world_resume = false
	world.world_save_path = SAVE_PATH
	root.add_child(world)
	var ready := await wait_world_ready(world, 60000)
	check(ready, "World publishes initial region cleanly")
	if not ready:
		RETIRE.retire_tree(world)
		world.free()
		MOTION.enabled = saved_motion
		return
	current_scene = world

	# Step the real staged HUD job plan and verify max controls added <= 32 per step.
	var previous_canvas: CanvasLayer = world.ui_canvas
	previous_canvas.visible = false
	world.initial_region_ready = false
	world.world_loading = true
	var previous_panel: Control = null
	var previous_count := 0
	var max_added := 0
	for job in world._hud_build_jobs():
		world.callv(job.method, job.args)
		var ui_step: Control = world.ui_shell
		var panel: Control = ui_step.settings
		var count := controls_count(panel)
		var added := count - previous_count if panel == previous_panel else count
		if added > 0:
			max_added = maxi(max_added, added)
		previous_panel = panel
		previous_count = count
		await process_frame
	check(max_added <= 32, "staged settings construction stays <= 32 controls per step (max=%d)" % max_added)
	previous_canvas.free()
	for unused in 3:
		await process_frame

	var staged: Control = world.ui_shell
	var staged_filigree := staged.settings.get_node_or_null("SettingsSanctumFiligree") as Control
	check(staged_filigree != null, "staged settings mounts SettingsSanctumFiligree")
	check(staged_filigree != null and staged_filigree.get_index() == 3,
		"SettingsSanctumFiligree sits immediately behind interactive controls (index=%d)" % (staged_filigree.get_index() if staged_filigree != null else -1))
	check(staged_filigree != null and staged_filigree.position == Vector2.ZERO and staged_filigree.size == Vector2(1010, 618),
		"SettingsSanctumFiligree spans exact 1010x618 settings panel")
	check(staged_filigree != null and staged_filigree.mouse_filter == Control.MOUSE_FILTER_IGNORE and staged_filigree.focus_mode == Control.FOCUS_NONE,
		"SettingsSanctumFiligree ignores mouse and focus")
	check(staged_filigree != null and staged_filigree.get_child_count() == 0,
		"SettingsSanctumFiligree adds only a single leaf Control")

	# Synchronous legacy build must match staged control_structure 100%.
	var staged_tree := CAPTURE.snapshot_settings(staged.settings)
	var legacy := UI.new()
	world.ui_canvas.add_child(legacy)
	world.ui_shell = legacy
	legacy.begin_bind(world)
	for method in ["_build_hud", "_build_bag", "_build_dialogue", "_build_settings", "_build_build_panel"]:
		legacy.call(method)
	world._build_settings_overlay()
	legacy.finish_bind()
	var workbench: Node = root.get_node_or_null("JourneyWorkbench")
	if workbench != null:
		workbench.bind_region_ui(world)
	for unused in 3:
		await process_frame
	var sync_tree := CAPTURE.snapshot_settings(legacy.settings)
	check(control_structure(sync_tree) == control_structure(staged_tree),
		"synchronous and staged settings control trees remain 100% identical")
	world.ui_shell = staged
	world._build_settings_overlay()
	if workbench != null:
		workbench.bind_region_ui(world)
	legacy.free()

	# Live interaction checks: open settings, sweep rows 0..3, volumes, and accessibility sliders.
	staged.accessibility_path = PREFS_PATH
	world.initial_region_ready = true
	world.world_loading = false
	world._toggle_audio_settings()
	await force_render_frame()
	check(staged.settings.visible, "settings overlay opens cleanly")

	# Preserve pre-existing audio volumes so repeated headless/OpenGL3 runs stay deterministic.
	var original_volumes: Dictionary = {}
	if world.audio_director != null:
		for row_def in world.AUDIO_SETTINGS_ROWS:
			var bk := String(row_def[0])
			original_volumes[bk] = world.audio_director.get_user_volume(bk)

	var row_images: Array[Image] = []
	for row_idx in world.AUDIO_SETTINGS_ROWS.size():
		var bus_key := String(world.AUDIO_SETTINGS_ROWS[row_idx][0])
		var target_vol := float(20 + row_idx * 25)
		var slider: HSlider = staged.settings_sliders[bus_key]
		slider.set_value_no_signal(100.0 if target_vol < 50.0 else 0.0)
		slider.value = target_vol
		await force_render_frame()
		check(staged_filigree.active_audio_row == row_idx,
			"filigree active_audio_row tracks row %d" % row_idx)
		check(is_equal_approx(staged_filigree.audio_volumes[row_idx], target_vol),
			"filigree audio_volumes[%d] tracks live slider value %.0f" % [row_idx, target_vol])
		if DisplayServer.get_name() != "headless":
			check(staged_filigree.last_primitive_count > 0 and staged_filigree.last_primitive_count < 65,
				"rendered settings filigree stays under 65 primitives (%d)" % staged_filigree.last_primitive_count)
			if row_idx == 0 or row_idx == 2:
				row_images.append(root.get_texture().get_image())
	if DisplayServer.get_name() != "headless" and row_images.size() == 2:
		check(image_differs(row_images[0], row_images[1], Rect2i(135, 130, 480, 240)),
			"switching focused audio row and volumes visibly updates sanctum filigree pixels")

	# Verify accessibility slider synchronization across all 5 right-well sliders.
	for pair in [
		["subtitle_size", 17.0, 26.0],
		["subtitle_speed", 0.5, 2.0],
		["camera_shake", 1.0, 0.25],
		["camera_lookahead", 1.0, 0.5],
		["vibration_strength", 0.0, 0.75],
	]:
		var acc_slider: HSlider = staged.accessibility_controls[pair[0]].slider
		acc_slider.set_value_no_signal(float(pair[1]))
		acc_slider.value = float(pair[2])
	await force_render_frame()
	check(is_equal_approx(staged_filigree.accessibility_ratios[0], 1.0), "subtitle_size max syncs ratio 1.0")
	check(is_equal_approx(staged_filigree.accessibility_ratios[1], 1.0), "subtitle_speed max syncs ratio 1.0")
	check(is_equal_approx(staged_filigree.accessibility_ratios[2], 0.25), "camera_shake syncs ratio 0.25")
	check(is_equal_approx(staged_filigree.accessibility_ratios[3], 0.5), "camera_lookahead syncs ratio 0.5")
	check(is_equal_approx(staged_filigree.accessibility_ratios[4], 0.75), "vibration_strength syncs ratio 0.75")

	# Verify keyboard/gamepad selection sync through refresh_settings_selection without mutating tree.
	world.settings_selection = 1
	staged.refresh_settings_selection()
	staged_filigree.sync_from_ui(staged)
	check(staged_filigree.active_audio_row == 1, "keyboard selection refresh syncs filigree active row")

	if world.audio_director != null:
		for bk in original_volumes:
			world.audio_director.set_user_volume(bk, float(original_volumes[bk]))

	world._close_overlays()
	RETIRE.retire_tree(world)
	world.free()
	current_scene = null
	await process_frame
	preload("res://scripts/audio_director.gd")._stream_cache.clear()
	preload("res://scripts/audio_director.gd")._npc_voice_cache.clear()
	check(await RETIRE.drain(self), "world fixture releases audio owners cleanly")
	MOTION.enabled = saved_motion
	world_phase_completed = true


func run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	await test_stick_response_meter()
	await test_standalone_filigree_motion_and_primitives()
	await test_world_settings_parity_and_live_sync()
	check(world_phase_completed, "full world settings parity & live sync phase completed")
	for path in [SAVE_PATH, SAVE_PATH + ".bak", SAVE_PATH + ".tmp", PREFS_PATH]:
		var abs_path := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(abs_path):
			DirAccess.remove_absolute(abs_path)
	if failures == 0:
		print("R14_SETTINGS_CALIBRATOR_CRAFT_VALIDATION_PASS checks=%d failures=0" % checks)
	else:
		print("R14_SETTINGS_CALIBRATOR_CRAFT_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures])
	quit(0 if failures == 0 else 1)
