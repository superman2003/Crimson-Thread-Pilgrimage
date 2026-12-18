extends SceneTree
## WP-R15-4 craft validation:
## - DifficultyOathBanner across gentle (lantern ring), standard (crossed needle-and-bell),
##   and harsh (thorny crown) tiers with distinct geometry and < 50 GLES3 non-AA primitives
## - DisplayCalibrationBanner across off / protan / deutan colour-assist, FPS caps, VSync,
##   and fullscreen states with live optical signal swatches
## - InquiryThreadBanner across topic-list carved bone-needle mode and testimony thread
##   wax-bead progression (including capped > 10 line counts)
## - ReceiptLedgerBanner across 0/32 empty, expenditure-only, income-only, mixed, and
##   32/32 overflow/problem states with balance scales
## - decorative_motion freeze contract across all 4 banners
## - Production World sub-dialog integration, 0 extra controls on ui.settings before open,
##   focus invariants, viewport fit (1280x720 & 960x540), and leak-free audio retirement.

const CHROME := preload("res://scripts/sanctum_subdialogs_chrome.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const DIFFICULTY_MODEL := preload("res://scripts/difficulty_setting.gd")
const DISPLAY_MODEL := preload("res://scripts/display_preferences.gd")
const INQUIRIES := preload("res://scripts/narrative_inquiries.gd")
const INQUIRY_DESK := preload("res://scripts/narrative_inquiry_desk.gd")
const MARKET := preload("res://scripts/material_exchange.gd")
const RECEIPT_OWNER := preload("res://scripts/field_receipt_owner.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const READY := preload("res://scripts/world_ready_validation_helper.gd")
const RETIREMENT := preload("res://scripts/audio_retirement.gd")
const AUDIO := preload("res://scripts/audio_director.gd")

const SAVE_FIXTURE := "user://r15_sanctum_subdialogs_fixture.json"

var checks := 0
var failures := 0


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, label: String) -> void:
	checks += 1
	print("CHECK %s %s" % ["PASS" if ok else "FAIL", label])
	if not ok:
		failures += 1


func frames(count: int) -> void:
	for _i in range(count):
		await process_frame


func force_render_frame() -> void:
	await process_frame
	if DisplayServer.get_name() != "headless":
		RenderingServer.force_draw(false)
		await process_frame


func capture_region() -> Image:
	if DisplayServer.get_name() == "headless":
		return null
	var tex := root.get_texture()
	return tex.get_image() if tex != null else null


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


func grant_sources(sources: Array, inventory: Dictionary, flags: Dictionary) -> void:
	for source in sources:
		var kind := String(source.get("kind", ""))
		var id := String(source.get("id", ""))
		if kind == "item":
			inventory[id] = maxi(1, int(inventory.get(id, 0)))
		elif kind == "history":
			flags["scene_history_" + id] = true
		elif not id.is_empty():
			flags[id] = true


func run() -> void:
	root.size = Vector2i(1280, 720)
	root.gui_embed_subwindows = true

	await unit_banner_checks()
	await decorative_motion_freeze_checks()
	await production_dialog_checks()

	var tag := "R15_SANCTUM_SUBDIALOGS_CRAFT_VALIDATION_PASS" if failures == 0 else "R15_SANCTUM_SUBDIALOGS_CRAFT_VALIDATION_FAIL"
	print("%s checks=%d failures=%d" % [tag, checks, failures])
	quit(0 if failures == 0 else 1)


func unit_banner_checks() -> void:
	var saved_motion := MOTION.enabled
	MOTION.enabled = false

	var stage := Control.new()
	stage.size = Vector2(960, 540)
	root.add_child(stage)

	# 1. DifficultyOathBanner (gentle lantern ring / standard needle-and-bell / harsh thorny crown).
	var oath := CHROME.DifficultyOathBanner.new()
	oath.position = Vector2(20, 20)
	oath.size = Vector2(380, 44)
	stage.add_child(oath)
	check(oath.mouse_filter == Control.MOUSE_FILTER_IGNORE, "DifficultyOathBanner ignores mouse input")
	check(oath.focus_mode == Control.FOCUS_NONE, "DifficultyOathBanner never steals focus")

	oath.sync_tier("gentle", DIFFICULTY_MODEL.ORDER)
	await force_render_frame()
	var img_gentle := capture_region()
	check(oath.active_tier == "gentle" and oath.active_crest_kind() == "lantern_ring",
		"DifficultyOathBanner maps gentle tier to sanctuary lantern ring crest")
	check(oath.last_primitive_count > 0 and oath.last_primitive_count < 50,
		"DifficultyOathBanner gentle stays under 50 primitives (%d)" % oath.last_primitive_count)

	oath.sync_tier("standard", DIFFICULTY_MODEL.ORDER)
	await force_render_frame()
	var img_standard := capture_region()
	check(oath.active_tier == "standard" and oath.active_crest_kind() == "needle_bell",
		"DifficultyOathBanner maps standard tier to crossed needle-and-bell crest")
	check(oath.last_primitive_count > 0 and oath.last_primitive_count < 50,
		"DifficultyOathBanner standard stays under 50 primitives (%d)" % oath.last_primitive_count)

	oath.sync_tier("harsh", DIFFICULTY_MODEL.ORDER)
	await force_render_frame()
	var img_harsh := capture_region()
	check(oath.active_tier == "harsh" and oath.active_crest_kind() == "thorny_crown",
		"DifficultyOathBanner maps harsh tier to austere thorny crown crest")
	check(oath.last_primitive_count > 0 and oath.last_primitive_count < 50,
		"DifficultyOathBanner harsh stays under 50 primitives (%d)" % oath.last_primitive_count)

	if img_gentle != null:
		var oath_rect := Rect2i(20, 20, 380, 44)
		check(image_non_uniform(img_standard, oath_rect), "DifficultyOathBanner renders non-uniform OpenGL3 pixels")
		check(image_differs(img_gentle, img_standard, oath_rect) and image_differs(img_standard, img_harsh, oath_rect),
			"DifficultyOathBanner renders distinct OpenGL3 pixels across gentle/standard/harsh")

	# 2. DisplayCalibrationBanner (off / protan / deutan swatches + FPS cap + VSync + fullscreen).
	var calib := CHROME.DisplayCalibrationBanner.new()
	calib.position = Vector2(20, 80)
	calib.size = Vector2(380, 42)
	stage.add_child(calib)
	check(calib.mouse_filter == Control.MOUSE_FILTER_IGNORE, "DisplayCalibrationBanner ignores mouse input")
	check(calib.focus_mode == Control.FOCUS_NONE, "DisplayCalibrationBanner never steals focus")

	calib.sync_display("off", 0, true, false)
	await force_render_frame()
	var img_off := capture_region()
	check(calib.assist_badge() == "0" and calib.fps_label() == "∞" and calib.vsync_enabled,
		"DisplayCalibrationBanner renders off/unlimited/vsync-on state")
	check(calib.last_primitive_count > 0 and calib.last_primitive_count < 50,
		"DisplayCalibrationBanner off stays under 50 primitives (%d)" % calib.last_primitive_count)

	calib.sync_display("protan", 60, true, true)
	await force_render_frame()
	var img_protan := capture_region()
	check(calib.assist_badge() == "P" and calib.fps_label() == "60" and calib.fullscreen_enabled,
		"DisplayCalibrationBanner renders protan/60/fullscreen state")
	check(calib.last_primitive_count > 0 and calib.last_primitive_count < 50,
		"DisplayCalibrationBanner protan stays under 50 primitives (%d)" % calib.last_primitive_count)

	calib.sync_display("deutan", 144, false, false)
	await force_render_frame()
	var img_deutan := capture_region()
	check(calib.assist_badge() == "D" and calib.fps_label() == "144" and not calib.vsync_enabled,
		"DisplayCalibrationBanner renders deutan/144/vsync-off state")
	check(calib.last_primitive_count > 0 and calib.last_primitive_count < 50,
		"DisplayCalibrationBanner deutan stays under 50 primitives (%d)" % calib.last_primitive_count)

	if img_off != null:
		var calib_rect := Rect2i(20, 80, 380, 42)
		check(image_non_uniform(img_off, calib_rect), "DisplayCalibrationBanner renders non-uniform OpenGL3 pixels")
		check(image_differs(img_off, img_protan, calib_rect) and image_differs(img_protan, img_deutan, calib_rect),
			"DisplayCalibrationBanner renders distinct OpenGL3 pixels across off/protan/deutan")

	# 3. InquiryThreadBanner (bone-needle topic list mode + crimson testimony wax-bead thread mode).
	var thread := CHROME.InquiryThreadBanner.new()
	thread.position = Vector2(20, 140)
	thread.size = Vector2(650, 42)
	stage.add_child(thread)
	check(thread.mouse_filter == Control.MOUSE_FILTER_IGNORE, "InquiryThreadBanner ignores mouse input")
	check(thread.focus_mode == Control.FOCUS_NONE, "InquiryThreadBanner never steals focus")

	thread.sync_topics(5, 2)
	await force_render_frame()
	var img_topics := capture_region()
	check(thread.mode == "topics" and thread.total_topics == 5 and thread.recorded_topics == 2,
		"InquiryThreadBanner tracks topic-list mode and recorded counts")
	check(thread.last_primitive_count > 0 and thread.last_primitive_count < 50,
		"InquiryThreadBanner topic mode stays under 50 primitives (%d)" % thread.last_primitive_count)

	thread.sync_topics(18, 12)
	await force_render_frame()
	check(thread.last_primitive_count > 0 and thread.last_primitive_count < 50,
		"InquiryThreadBanner caps >10 topic pips strictly under 50 primitives (%d)" % thread.last_primitive_count)

	thread.sync_thread(0, 4)
	await force_render_frame()
	var img_line1 := capture_region()
	check(thread.mode == "thread" and thread.line_number == 1 and thread.total_lines == 4 and not thread.is_final_line,
		"InquiryThreadBanner tracks first testimony line")
	check(thread.last_primitive_count > 0 and thread.last_primitive_count < 50,
		"InquiryThreadBanner thread step 1 stays under 50 primitives (%d)" % thread.last_primitive_count)

	thread.sync_thread(3, 4)
	await force_render_frame()
	var img_line4 := capture_region()
	check(thread.line_number == 4 and thread.is_final_line,
		"InquiryThreadBanner marks final testimony line ready to inscribe")
	check(thread.last_primitive_count > 0 and thread.last_primitive_count < 50,
		"InquiryThreadBanner final line stays under 50 primitives (%d)" % thread.last_primitive_count)

	thread.sync_thread(11, 16)
	await force_render_frame()
	check(thread.last_primitive_count > 0 and thread.last_primitive_count < 50,
		"InquiryThreadBanner caps >10 testimony beads under 50 primitives (%d)" % thread.last_primitive_count)

	if img_topics != null:
		var thread_rect := Rect2i(20, 140, 650, 42)
		check(image_non_uniform(img_topics, thread_rect), "InquiryThreadBanner renders non-uniform OpenGL3 pixels")
		check(image_differs(img_topics, img_line1, thread_rect) and image_differs(img_line1, img_line4, thread_rect),
			"InquiryThreadBanner distinguishes topic-list, first bead, and final wax seal in OpenGL3")

	# 4. ReceiptLedgerBanner (32-slot ring buffer + expenditure-vs-income brass balance scales).
	var receipt := CHROME.ReceiptLedgerBanner.new()
	receipt.position = Vector2(20, 200)
	receipt.size = Vector2(880, 44)
	stage.add_child(receipt)
	check(receipt.mouse_filter == Control.MOUSE_FILTER_IGNORE, "ReceiptLedgerBanner ignores mouse input")
	check(receipt.focus_mode == Control.FOCUS_NONE, "ReceiptLedgerBanner never steals focus")

	receipt.sync_ledger({"rows": [], "dropped": 0, "problem": ""}, [], {})
	await force_render_frame()
	var img_empty := capture_region()
	check(receipt.filled_slots == 0 and not receipt.has_selection and is_equal_approx(receipt.balance_tilt, 0.0),
		"ReceiptLedgerBanner renders empty 0/32 level balance state")
	check(receipt.last_primitive_count > 0 and receipt.last_primitive_count < 50,
		"ReceiptLedgerBanner empty stays under 50 primitives (%d)" % receipt.last_primitive_count)

	var spent_entry := {"sequence": 1, "currency_delta": -24, "spent": true, "received": false, "items": [{"delta": -2}]}
	receipt.sync_ledger({"rows": [spent_entry], "dropped": 0, "problem": ""}, [spent_entry], spent_entry)
	await force_render_frame()
	var img_spent := capture_region()
	check(receipt.filled_slots == 1 and receipt.selected_spent and not receipt.selected_received and receipt.balance_tilt < 0.0,
		"ReceiptLedgerBanner tips left pan for expenditure-only receipt")
	check(receipt.last_primitive_count > 0 and receipt.last_primitive_count < 50,
		"ReceiptLedgerBanner expenditure state stays under 50 primitives (%d)" % receipt.last_primitive_count)

	var income_entry := {"sequence": 2, "currency_delta": 35, "spent": false, "received": true, "items": [{"delta": 3}]}
	receipt.sync_ledger({"rows": [income_entry, spent_entry], "dropped": 0, "problem": ""}, [income_entry, spent_entry], income_entry)
	await force_render_frame()
	var img_income := capture_region()
	check(receipt.filled_slots == 2 and receipt.selected_received and not receipt.selected_spent and receipt.balance_tilt > 0.0,
		"ReceiptLedgerBanner tips right pan for income-only receipt")
	check(receipt.last_primitive_count > 0 and receipt.last_primitive_count < 50,
		"ReceiptLedgerBanner income state stays under 50 primitives (%d)" % receipt.last_primitive_count)

	var full_rows: Array = []
	for idx in range(32):
		full_rows.append({"sequence": idx + 1})
	var mixed_entry := {"sequence": 35, "currency_delta": -16, "spent": true, "received": true, "items": [{"delta": -6}, {"delta": 2}]}
	receipt.sync_ledger({"rows": full_rows, "dropped": 5, "problem": "read warning"}, [mixed_entry], mixed_entry)
	await force_render_frame()
	check(receipt.filled_slots == 32 and receipt.dropped_count == 5 and receipt.has_problem and receipt.selected_spent and receipt.selected_received,
		"ReceiptLedgerBanner handles 32/32 full ring buffer, dropped counter, warning state, and mixed receipt")
	check(receipt.last_primitive_count > 0 and receipt.last_primitive_count < 50,
		"ReceiptLedgerBanner full 32/32 stays strictly under 50 primitives (%d)" % receipt.last_primitive_count)

	if img_empty != null:
		var receipt_rect := Rect2i(20, 200, 880, 44)
		check(image_non_uniform(img_spent, receipt_rect), "ReceiptLedgerBanner renders non-uniform OpenGL3 pixels")
		check(image_differs(img_empty, img_spent, receipt_rect) and image_differs(img_spent, img_income, receipt_rect),
			"ReceiptLedgerBanner distinguishes empty, expenditure, and income balances in OpenGL3")

	MOTION.enabled = saved_motion
	stage.queue_free()
	await frames(2)


func decorative_motion_freeze_checks() -> void:
	var saved_motion := MOTION.enabled
	var stage := Control.new()
	stage.size = Vector2(920, 260)
	root.add_child(stage)

	var oath := CHROME.DifficultyOathBanner.new()
	oath.size = Vector2(380, 44)
	stage.add_child(oath)
	oath.sync_tier("standard", DIFFICULTY_MODEL.ORDER)

	var calib := CHROME.DisplayCalibrationBanner.new()
	calib.position = Vector2(0, 52)
	calib.size = Vector2(380, 42)
	stage.add_child(calib)
	calib.sync_display("protan", 60, true, false)

	var thread := CHROME.InquiryThreadBanner.new()
	thread.position = Vector2(0, 102)
	thread.size = Vector2(650, 42)
	stage.add_child(thread)
	thread.sync_thread(1, 3)

	var receipt := CHROME.ReceiptLedgerBanner.new()
	receipt.position = Vector2(0, 152)
	receipt.size = Vector2(880, 44)
	stage.add_child(receipt)
	receipt.sync_ledger({"rows": [{"sequence": 1}], "dropped": 0, "problem": ""}, [{"sequence": 1}], {"sequence": 1, "currency_delta": -8, "spent": true, "received": true, "items": [{"delta": 1}]})

	MOTION.enabled = true
	await frames(2)
	for _step in range(4):
		oath._process(0.05)
		calib._process(0.05)
		thread._process(0.05)
		receipt._process(0.05)
	check(oath.motion_redraws > 0 and calib.motion_redraws > 0 and thread.motion_redraws > 0 and receipt.motion_redraws > 0,
		"All 4 banners animate when decorative_motion.enabled is true")

	MOTION.enabled = false
	var phases := [oath.pulse_phase, calib.pulse_phase, thread.pulse_phase, receipt.pulse_phase]
	var draws := [oath.motion_redraws, calib.motion_redraws, thread.motion_redraws, receipt.motion_redraws]
	for _step in range(6):
		oath._process(0.05)
		calib._process(0.05)
		thread._process(0.05)
		receipt._process(0.05)
	await frames(3)
	check(oath.pulse_phase == phases[0] and oath.motion_redraws == draws[0], "DifficultyOathBanner freezes completely when decorative_motion is disabled")
	check(calib.pulse_phase == phases[1] and calib.motion_redraws == draws[1], "DisplayCalibrationBanner freezes completely when decorative_motion is disabled")
	check(thread.pulse_phase == phases[2] and thread.motion_redraws == draws[2], "InquiryThreadBanner freezes completely when decorative_motion is disabled")
	check(receipt.pulse_phase == phases[3] and receipt.motion_redraws == draws[3], "ReceiptLedgerBanner freezes completely when decorative_motion is disabled")

	MOTION.enabled = saved_motion
	stage.queue_free()
	await frames(2)


func check_window_fit(window: AcceptDialog, label: String) -> void:
	var screen: Rect2 = root.get_visible_rect()
	var rect := Rect2(Vector2(window.position), Vector2(window.size))
	check(screen.encloses(rect), "%s fits inside %dx%d (%s in %s)" % [label, int(screen.size.x), int(screen.size.y), rect, screen])
	var inside := Rect2(Vector2.ZERO, Vector2(window.size))
	for button in window.get_ok_button().get_parent().get_children(true):
		if button is BaseButton and button.is_visible_in_tree():
			check(inside.encloses(button.get_global_rect()), "%s keeps button inside window at %dx%d" % [label, int(screen.size.x), int(screen.size.y)])


func production_dialog_checks() -> void:
	# Preserve any pre-existing installation display settings file on user://.
	var display_probe := DISPLAY_MODEL.new()
	display_probe.store.configure("display", "installation")
	var display_store_path: String = display_probe.store.path
	var had_display_store := FileAccess.file_exists(display_store_path)
	var saved_display_bytes: PackedByteArray = FileAccess.get_file_as_bytes(display_store_path) if had_display_store else PackedByteArray()

	var world: Node = load("res://scenes/World.tscn").instantiate()
	world.world_resume = false
	world.world_save_path = SAVE_FIXTURE
	world.world_slot = 1
	root.add_child(world)
	current_scene = world
	await READY.wait_for(world)
	if not is_instance_valid(world) or not world.initial_region_ready:
		check(false, "Production World published initial region")
		return

	world.set_process(false)
	world.player.set_physics_process(false)
	world.player.debug_invulnerable = true
	for enemy in get_nodes_in_group("enemy"):
		enemy.set_physics_process(false)
	check(world._save_world(), "Production World fixture saves cleanly")
	await frames(3)

	var ui: Control = world.ui_shell
	var diff_desk: Node = ui.get_node_or_null("DifficultyDesk")
	var disp_desk: Node = ui.get_node_or_null("DisplayDesk")
	check(diff_desk != null and disp_desk != null, "DifficultyDesk and DisplayDesk installed on UI shell")
	check(not is_instance_valid(diff_desk.window) and not is_instance_valid(disp_desk.window),
		"Neither difficulty nor display dialog builds controls before first open (0 extra controls on ui.settings)")

	# A. Difficulty Dialog + DifficultyOathBanner.
	world._toggle_audio_settings()
	await frames(3)
	var diff_btn := ui.settings.get_node_or_null("DifficultyButton") as Button
	check(diff_btn != null and diff_btn.is_visible_in_tree(), "DifficultyButton is visible on settings overlay")
	if diff_btn != null:
		diff_btn.pressed.emit()
		await force_render_frame()
		await frames(3)
		check(is_instance_valid(diff_desk.window) and diff_desk.window.visible and diff_desk.options.has_focus(),
			"DifficultyDialog opens with options focused")
		check(is_instance_valid(diff_desk.oath_banner) and diff_desk.oath_banner.visible,
			"DifficultyDialog mounts visible DifficultyOathBanner")
		check(diff_desk.oath_banner.active_tier == "standard" and diff_desk.oath_banner.active_crest_kind() == "needle_bell",
			"DifficultyDialog banner defaults to standard needle-and-bell crest")
		check(diff_desk.oath_banner.last_primitive_count > 0 and diff_desk.oath_banner.last_primitive_count < 50,
			"DifficultyDialog banner stays under 50 primitives (%d)" % diff_desk.oath_banner.last_primitive_count)
		diff_desk.options.select(0)
		diff_desk.options.item_selected.emit(0)
		await force_render_frame()
		check(diff_desk.oath_banner.active_tier == "gentle" and diff_desk.oath_banner.active_crest_kind() == "lantern_ring" and diff_desk.status.text == DIFFICULTY_MODEL.TIERS.gentle.note,
			"DifficultyDialog switches oath banner to gentle lantern ring and updates note")
		diff_desk.options.select(2)
		diff_desk.options.item_selected.emit(2)
		await force_render_frame()
		check(diff_desk.oath_banner.active_tier == "harsh" and diff_desk.oath_banner.active_crest_kind() == "thorny_crown",
			"DifficultyDialog switches oath banner to harsh thorny crown")
		diff_desk.options.select(1)
		diff_desk.options.item_selected.emit(1)
		await force_render_frame()
		check_window_fit(diff_desk.window, "DifficultyDialog")
		diff_desk.window.hide()
		root.content_scale_size = Vector2i(960, 540)
		root.size = Vector2i(960, 540)
		ui._fit_viewport()
		await frames(4)
		diff_btn.pressed.emit()
		await frames(6)
		check_window_fit(diff_desk.window, "DifficultyDialog")
		diff_desk.window.hide()
		root.content_scale_size = Vector2i(1280, 720)
		root.size = Vector2i(1280, 720)
		ui._fit_viewport()
		await frames(4)

	# B. Display Dialog + DisplayCalibrationBanner.
	var disp_btn := ui.settings.get_node_or_null("DisplaySettingsButton") as Button
	check(disp_btn != null and disp_btn.is_visible_in_tree(), "DisplaySettingsButton is visible on settings overlay")
	if disp_btn != null:
		var orig_assist := String(disp_desk.model.values.colour_assist)
		var orig_cap := int(disp_desk.model.values.fps_cap)
		var orig_vsync := bool(disp_desk.model.values.vsync)
		disp_btn.pressed.emit()
		await force_render_frame()
		await frames(3)
		check(is_instance_valid(disp_desk.window) and disp_desk.window.visible and disp_desk.fullscreen.has_focus(),
			"DisplayDialog opens with fullscreen toggle focused")
		check(is_instance_valid(disp_desk.calibration_banner) and disp_desk.calibration_banner.visible,
			"DisplayDialog mounts visible DisplayCalibrationBanner")
		check(disp_desk.calibration_banner.last_primitive_count > 0 and disp_desk.calibration_banner.last_primitive_count < 50,
			"DisplayDialog banner stays under 50 primitives (%d)" % disp_desk.calibration_banner.last_primitive_count)

		disp_desk.assist.select(1)
		disp_desk.assist.item_selected.emit(1)
		await force_render_frame()
		check(disp_desk.calibration_banner.colour_assist == "protan" and disp_desk.calibration_banner.assist_badge() == "P",
			"DisplayDialog banner updates live to protan optical calibration")
		check(root.get_node_or_null("ColourAssist") != null, "DisplayDialog mounts live ColourAssist layer for protan")

		disp_desk.assist.select(2)
		disp_desk.assist.item_selected.emit(2)
		disp_desk.cap.select(2)
		disp_desk.cap.item_selected.emit(2)
		await force_render_frame()
		check(disp_desk.calibration_banner.colour_assist == "deutan" and disp_desk.calibration_banner.fps_cap == 60,
			"DisplayDialog banner updates live to deutan and 60 FPS cap")

		# Restore colour assist & cap cleanly so ColourAssist layer retires before exit.
		disp_desk.assist.select(maxi(DISPLAY_MODEL.ASSISTS.find(orig_assist), 0))
		disp_desk.assist.item_selected.emit(maxi(DISPLAY_MODEL.ASSISTS.find(orig_assist), 0))
		disp_desk.cap.select(maxi(DISPLAY_MODEL.CAPS.find(orig_cap), 0))
		disp_desk.cap.item_selected.emit(maxi(DISPLAY_MODEL.CAPS.find(orig_cap), 0))
		disp_desk.vsync.button_pressed = orig_vsync
		await force_render_frame()
		check(root.get_node_or_null("ColourAssist") == null or orig_assist != "off",
			"DisplayDialog retires ColourAssist layer cleanly when restored to off")

		check_window_fit(disp_desk.window, "DisplayDialog")
		disp_desk.window.hide()
		root.content_scale_size = Vector2i(960, 540)
		root.size = Vector2i(960, 540)
		ui._fit_viewport()
		await frames(4)
		disp_btn.pressed.emit()
		await frames(6)
		check_window_fit(disp_desk.window, "DisplayDialog")
		disp_desk.window.hide()
		root.content_scale_size = Vector2i(1280, 720)
		root.size = Vector2i(1280, 720)
		ui._fit_viewport()
		await frames(4)

	# C. Narrative Inquiry Desk + InquiryThreadBanner.
	world._close_overlays()
	await frames(2)
	var catalog := INQUIRIES.catalog()
	check(not catalog.is_empty(), "Narrative inquiries catalog is non-empty")
	if not catalog.is_empty():
		var sample_entry: Dictionary = catalog[0]
		grant_sources(sample_entry.requires, world.inventory_counts, world.story_flags)
		var npc_area := Area2D.new()
		npc_area.name = "R15InquiryProbeNpc"
		npc_area.position = world.player.global_position
		npc_area.set_meta("kind", "npc")
		npc_area.set_meta("npc_id", String(sample_entry.npc))
		world.add_child(npc_area)
		world.active_overlay = "dialogue"
		ui.dialogue.show()
		ui.dialogue_area = npc_area

		var inq_desk: AcceptDialog = INQUIRY_DESK.new()
		ui.add_child(inq_desk)
		inq_desk.open(ui, npc_area)
		await force_render_frame()
		await frames(3)
		check(inq_desk.visible and is_instance_valid(inq_desk.thread_banner) and inq_desk.thread_banner.visible,
			"NarrativeInquiryDesk mounts visible InquiryThreadBanner")
		check(inq_desk.thread_banner.mode == "topics" and inq_desk.thread_banner.total_topics >= 1,
			"NarrativeInquiryDesk opens in carved bone-needle topic mode")
		check(inq_desk.thread_banner.last_primitive_count > 0 and inq_desk.thread_banner.last_primitive_count < 50,
			"NarrativeInquiryDesk topic banner stays under 50 primitives (%d)" % inq_desk.thread_banner.last_primitive_count)
		check_window_fit(inq_desk, "NarrativeInquiryDesk")

		inq_desk._select(String(sample_entry.id))
		await force_render_frame()
		var expected_lines: int = inq_desk.selected.lines.size()
		check(inq_desk.thread_banner.mode == "thread" and inq_desk.thread_banner.line_number == 1 and inq_desk.thread_banner.total_lines == expected_lines,
			"NarrativeInquiryDesk enters crimson testimony thread mode on first line")
		while inq_desk.line_index < expected_lines - 1:
			inq_desk._advance()
			await force_render_frame()
		check(inq_desk.thread_banner.line_number == expected_lines and inq_desk.thread_banner.is_final_line,
			"NarrativeInquiryDesk advances wax beads step-by-step to final testimony line")
		check(inq_desk.thread_banner.last_primitive_count > 0 and inq_desk.thread_banner.last_primitive_count < 50,
			"NarrativeInquiryDesk testimony thread stays under 50 primitives (%d)" % inq_desk.thread_banner.last_primitive_count)

		inq_desk.hide()
		await frames(2)
		check(inq_desk.thread_banner.mode == "topics" and inq_desk.line_index == -1,
			"NarrativeInquiryDesk resets banner cleanly when closed midway without committing")
		root.content_scale_size = Vector2i(960, 540)
		root.size = Vector2i(960, 540)
		ui._fit_viewport()
		await frames(4)
		inq_desk.open(ui, npc_area)
		await frames(6)
		check_window_fit(inq_desk, "NarrativeInquiryDesk")
		inq_desk.hide()
		inq_desk.queue_free()
		npc_area.queue_free()
		ui.dialogue.hide()
		ui.dialogue_area = null
		world.active_overlay = ""
		root.content_scale_size = Vector2i(1280, 720)
		root.size = Vector2i(1280, 720)
		ui._fit_viewport()
		await frames(4)

	# D. Transaction Receipt Dialog + ReceiptLedgerBanner.
	for child in LEVEL_HOST.children(world):
		if child is Area2D and child.get_meta("kind", "") == "save_point":
			world.player.global_position = child.global_position
			break
	await physics_frame
	await physics_frame
	world._toggle_build()
	await frames(3)
	var market_desk: Node = ui.get_node_or_null("MaterialExchangeDesk")
	var market_btn := ui.build_panel.get_node_or_null("MaterialExchangeButton") as Button
	check(market_desk != null and market_btn != null, "MaterialExchangeDesk and launcher exist on build overlay")
	if market_desk != null and market_btn != null:
		market_btn.pressed.emit()
		await frames(3)
		var recipe: Dictionary = MARKET.recipes()[1]
		world.world_state.capture_region(String(recipe.target_region), {})
		world.inventory_counts[recipe.requires_item] = 1
		world.inventory_counts[recipe.input] = 30
		world.inventory_counts[recipe.output] = 0
		world.currency_count = 100
		check(world._save_world(), "Fixture saves canonical resources for receipt trade")
		market_desk.open()
		var quote := MARKET.quote(world, String(recipe.id), 2)
		check(quote.ok and MARKET.perform(world, String(recipe.id), 2, String(quote.fingerprint)).ok,
			"Canonical material exchange commits durable receipt")
		var receipts_btn := market_desk.window.find_child("FieldReceiptsButton", true, false) as Button
		check(receipts_btn != null and receipts_btn.is_visible_in_tree(), "FieldReceiptsButton visible inside material exchange window")
		if receipts_btn != null:
			receipts_btn.pressed.emit()
			await force_render_frame()
			await frames(4)
			var receipt_dlg: AcceptDialog = market_desk.receipts
			check(is_instance_valid(receipt_dlg) and receipt_dlg.visible and receipt_dlg.query.has_focus(),
				"TransactionReceiptDialog opens with query search focused")
			check(is_instance_valid(receipt_dlg.ledger_banner) and receipt_dlg.ledger_banner.visible,
				"TransactionReceiptDialog mounts visible ReceiptLedgerBanner")
			check(receipt_dlg.ledger_banner.filled_slots == 1 and receipt_dlg.ledger_banner.has_selection and receipt_dlg.ledger_banner.selected_spent and receipt_dlg.ledger_banner.selected_received,
				"ReceiptLedgerBanner reflects 1/32 slot filled and live mixed expenditure/income balance")
			check(receipt_dlg.ledger_banner.last_primitive_count > 0 and receipt_dlg.ledger_banner.last_primitive_count < 50,
				"ReceiptLedgerBanner in production dialog stays under 50 primitives (%d)" % receipt_dlg.ledger_banner.last_primitive_count)
			check_window_fit(receipt_dlg, "TransactionReceiptDialog")

			receipt_dlg.ask_clear()
			receipt_dlg.confirm_clear()
			await force_render_frame()
			check(receipt_dlg.ledger_banner.filled_slots == 0 and not receipt_dlg.ledger_banner.has_selection,
				"ReceiptLedgerBanner clears ring buffer pips and resets scales after session clear")

			receipt_dlg.hide()
			root.content_scale_size = Vector2i(960, 540)
			root.size = Vector2i(960, 540)
			ui._fit_viewport()
			await frames(4)
			receipts_btn.pressed.emit()
			await frames(6)
			check_window_fit(receipt_dlg, "TransactionReceiptDialog")
			receipt_dlg.hide()
			root.content_scale_size = Vector2i(1280, 720)
			root.size = Vector2i(1280, 720)
			ui._fit_viewport()
			await frames(4)
		market_desk.window.hide()

	# Clean teardown & audio retirement.
	var diff_store_path: String = diff_desk.model.store.path if is_instance_valid(diff_desk) else ""
	world._close_overlays()
	await frames(3)
	RETIREMENT.retire_tree(world)
	world.queue_free()
	await frames(6)
	AUDIO._stream_cache.clear()
	AUDIO._npc_voice_cache.clear()
	check(await RETIREMENT.drain(self), "Production World audio owners retire leak-free")

	# Clean up temporary fixture files and restore any pre-existing installation display settings.
	for name in DirAccess.get_files_at("user://"):
		if name.begins_with(SAVE_FIXTURE.get_file()):
			DirAccess.remove_absolute(ProjectSettings.globalize_path("user://" + name))
	if not diff_store_path.is_empty() and FileAccess.file_exists(diff_store_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(diff_store_path))
	if had_display_store:
		var restore := FileAccess.open(display_store_path, FileAccess.WRITE)
		restore.store_buffer(saved_display_bytes)
		restore.close()
	elif FileAccess.file_exists(display_store_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(display_store_path))
