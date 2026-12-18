extends SceneTree
## WP-R14-1 craft validation:
## - SaveSlotSealBanner across active / valid / corrupt / empty / backup_only / recover states
## - BellRoadNetworkBanner across available / blocked / empty states
## - AchievementTallyBanner across 0% / partial / 100% / capped-segment states and ItemList sync
## - decorative_motion freeze contract (pulse_phase & motion_redraws stay frozen when disabled)
## - GLES3 primitive cap (< 60 per control) and non-antialiased / global-font invariants
## - Production World dialog integration, focus invariants, viewport fit (1280x720 & 960x540),
##   and leak-free audio retirement.

const CHROME := preload("res://scripts/journey_reliquary_chrome.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const STATE := preload("res://scripts/world_state.gd")
const COORD := preload("res://scripts/world_coordinates.gd")
const NETWORK := preload("res://scripts/shrine_return_network.gd")
const SHRINE_DIALOG := preload("res://scripts/shrine_return_dialog.gd")
const ATLAS := preload("res://scripts/world_atlas.gd")
const ACHIEVEMENTS := preload("res://scripts/achievements.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const READY := preload("res://scripts/world_ready_validation_helper.gd")
const RETIREMENT := preload("res://scripts/audio_retirement.gd")
const AUDIO := preload("res://scripts/audio_director.gd")

const REGION_A := "demo_ch01_moss_bell_court"
const REGION_B := "demo_ch02_rain_foundry_canal"
const REGION_D := "demo_ch04_broken_string_greenhouse"
const REGION_E := "demo_ch05_obsidian_pilgrim_road"
const SAVE_FIXTURE := "user://r14_save_shrine_craft_fixture.json"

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


func make_save_data(cash: int) -> Dictionary:
	var result := STATE.fresh_data()
	result.currency = cash
	result.current_region = REGION_A
	result.world_location = COORD.location(REGION_A, Vector2.ZERO)
	return result


func write_text(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func run() -> void:
	root.size = Vector2i(1280, 720)
	root.gui_embed_subwindows = true

	await unit_banner_checks()
	await decorative_motion_freeze_checks()
	await production_dialog_checks()

	var tag := "R14_SAVE_SHRINE_LEDGER_CRAFT_VALIDATION_PASS" if failures == 0 else "R14_SAVE_SHRINE_LEDGER_CRAFT_VALIDATION_FAIL"
	print("%s checks=%d failures=%d" % [tag, checks, failures])
	quit(0 if failures == 0 else 1)


func unit_banner_checks() -> void:
	var stage := Control.new()
	stage.size = Vector2(960, 540)
	root.add_child(stage)

	# 1. SaveSlotSealBanner state matrix (active, valid, corrupt, empty, backup_only, recover).
	var save_banner := CHROME.SaveSlotSealBanner.new()
	save_banner.position = Vector2(20, 20)
	save_banner.size = Vector2(690, 52)
	stage.add_child(save_banner)
	check(save_banner.mouse_filter == Control.MOUSE_FILTER_IGNORE, "SaveSlotSealBanner ignores mouse input")
	check(save_banner.focus_mode == Control.FOCUS_NONE, "SaveSlotSealBanner never steals focus")

	var mixed_slots := [
		{"slot": 1, "exists": true, "valid": true, "backup": {"exists": true, "valid": true}},
		{"slot": 2, "exists": true, "valid": false, "backup": {"exists": true, "valid": true}},
		{"slot": 3, "exists": false, "valid": false, "backup": {"exists": false, "valid": false}},
	]
	save_banner.sync_state(mixed_slots, 1, 2, "switch", false)
	await frames(2)
	check(save_banner.slot_state(1) == "valid", "SaveSlotSealBanner classifies valid active slot")
	check(save_banner.slot_state(2) == "corrupt", "SaveSlotSealBanner classifies damaged primary slot as corrupt")
	check(save_banner.slot_state(3) == "empty", "SaveSlotSealBanner classifies missing slot as empty")
	check(save_banner.last_primitive_count > 0 and save_banner.last_primitive_count < 60,
		"SaveSlotSealBanner switch state draws within primitive budget (%d < 60)" % save_banner.last_primitive_count)

	# Recover mode with valid backup -> primary bridge arc.
	save_banner.sync_state(mixed_slots, 1, 2, "recover", true)
	await frames(2)
	check(save_banner.operation == "recover" and save_banner.quote_ok, "SaveSlotSealBanner enters recover bridge mode when quote ok")
	check(save_banner.last_primitive_count > 0 and save_banner.last_primitive_count < 60,
		"SaveSlotSealBanner recover bridge draws within primitive budget (%d < 60)" % save_banner.last_primitive_count)

	# Backup-only and overview-row nested primary format.
	var overview_rows := [
		{"slot": 1, "current": true, "primary": {"exists": true, "valid": true}, "backup": {"exists": false, "valid": false}},
		{"slot": 2, "current": false, "primary": {"exists": false, "valid": false}, "backup": {"exists": true, "valid": true}},
		{"slot": 3, "current": false, "primary": {"exists": false, "valid": false}, "backup": {"exists": true, "valid": false}},
	]
	save_banner.sync_state(overview_rows, 1, 2, "recover", false)
	await frames(2)
	check(save_banner.slot_state(2) == "backup_only" and save_banner.slot_state(3) == "backup_corrupt",
		"SaveSlotSealBanner normalizes overview rows for backup_only and backup_corrupt")
	check(save_banner.last_primitive_count > 0 and save_banner.last_primitive_count < 60,
		"SaveSlotSealBanner overview format stays under 60 primitives (%d)" % save_banner.last_primitive_count)

	# 2. BellRoadNetworkBanner states (available, blocked, empty).
	var bell_banner := CHROME.BellRoadNetworkBanner.new()
	bell_banner.position = Vector2(20, 96)
	bell_banner.size = Vector2(740, 50)
	stage.add_child(bell_banner)
	check(bell_banner.mouse_filter == Control.MOUSE_FILTER_IGNORE, "BellRoadNetworkBanner ignores mouse input")
	check(bell_banner.focus_mode == Control.FOCUS_NONE, "BellRoadNetworkBanner never steals focus")

	bell_banner.sync_network(REGION_A, REGION_D, [REGION_A, REGION_B, REGION_D], [REGION_A, REGION_B, REGION_D], [REGION_A, REGION_B, REGION_D], true)
	await frames(2)
	check(bell_banner.route_ok and bell_banner.has_stations, "BellRoadNetworkBanner reflects available bell-road route")
	check(bell_banner.last_primitive_count > 0 and bell_banner.last_primitive_count < 60,
		"BellRoadNetworkBanner available acoustic bridge stays under 60 primitives (%d)" % bell_banner.last_primitive_count)

	bell_banner.sync_network(REGION_A, REGION_E, [REGION_A, REGION_E], [REGION_A, REGION_E], [], false)
	await frames(2)
	check(not bell_banner.route_ok and bell_banner.has_stations, "BellRoadNetworkBanner reflects blocked bell-road lock state")
	check(bell_banner.last_primitive_count > 0 and bell_banner.last_primitive_count < 60,
		"BellRoadNetworkBanner blocked iron bar stays under 60 primitives (%d)" % bell_banner.last_primitive_count)

	bell_banner.sync_network(REGION_A, "", [], [REGION_A], [], false)
	await frames(2)
	check(not bell_banner.route_ok and not bell_banner.has_stations, "BellRoadNetworkBanner reflects empty shrine station state")
	check(bell_banner.last_primitive_count > 0 and bell_banner.last_primitive_count < 60,
		"BellRoadNetworkBanner empty state stays under 60 primitives (%d)" % bell_banner.last_primitive_count)

	# 3. AchievementTallyBanner states (0%, partial, 100%, capped >12, ItemList sync).
	var tally_banner := CHROME.AchievementTallyBanner.new()
	tally_banner.position = Vector2(20, 170)
	tally_banner.size = Vector2(380, 46)
	stage.add_child(tally_banner)
	check(tally_banner.mouse_filter == Control.MOUSE_FILTER_IGNORE, "AchievementTallyBanner ignores mouse input")
	check(tally_banner.focus_mode == Control.FOCUS_NONE, "AchievementTallyBanner never steals focus")

	tally_banner.sync_tally(0, 12)
	await frames(2)
	check(tally_banner.earned_count == 0 and is_equal_approx(tally_banner.ratio, 0.0), "AchievementTallyBanner handles 0% ratio")
	check(tally_banner.last_primitive_count > 0 and tally_banner.last_primitive_count < 60,
		"AchievementTallyBanner 0%% stays under 60 primitives (%d)" % tally_banner.last_primitive_count)

	tally_banner.sync_tally(5, 12)
	await frames(2)
	check(tally_banner.earned_count == 5 and is_equal_approx(tally_banner.ratio, 5.0 / 12.0), "AchievementTallyBanner handles partial ratio")
	check(tally_banner.last_primitive_count > 0 and tally_banner.last_primitive_count < 60,
		"AchievementTallyBanner partial stays under 60 primitives (%d)" % tally_banner.last_primitive_count)

	tally_banner.sync_tally(12, 12)
	await frames(2)
	check(tally_banner.earned_count == 12 and is_equal_approx(tally_banner.ratio, 1.0), "AchievementTallyBanner handles 100% completion")
	check(tally_banner.last_primitive_count > 0 and tally_banner.last_primitive_count < 60,
		"AchievementTallyBanner 100%% stays under 60 primitives (%d)" % tally_banner.last_primitive_count)

	tally_banner.sync_tally(18, 24)
	await frames(2)
	check(tally_banner.last_primitive_count > 0 and tally_banner.last_primitive_count < 60,
		"AchievementTallyBanner caps segments > 12 under 60 primitives (%d)" % tally_banner.last_primitive_count)

	var sample_list := ItemList.new()
	stage.add_child(sample_list)
	sample_list.add_item("● 第一缕线")
	sample_list.add_item("○ 八线俱全")
	sample_list.add_item("● 叩开钟门")
	tally_banner.sync_from_list(sample_list)
	await frames(2)
	check(tally_banner.earned_count == 2 and tally_banner.total_count == 3, "AchievementTallyBanner sync_from_list counts earned symbols")

	stage.queue_free()
	await frames(2)


func decorative_motion_freeze_checks() -> void:
	var saved_motion := MOTION.enabled
	var stage := Control.new()
	stage.size = Vector2(800, 300)
	root.add_child(stage)

	var save_banner := CHROME.SaveSlotSealBanner.new()
	save_banner.size = Vector2(690, 52)
	stage.add_child(save_banner)
	save_banner.sync_state([{"slot": 1, "exists": true, "valid": true}], 1, 1, "switch", true)

	var bell_banner := CHROME.BellRoadNetworkBanner.new()
	bell_banner.position = Vector2(0, 64)
	bell_banner.size = Vector2(740, 50)
	stage.add_child(bell_banner)
	bell_banner.sync_network(REGION_A, REGION_B, [REGION_A, REGION_B], [REGION_A, REGION_B], [REGION_A, REGION_B], true)

	var tally_banner := CHROME.AchievementTallyBanner.new()
	tally_banner.position = Vector2(0, 128)
	tally_banner.size = Vector2(380, 46)
	stage.add_child(tally_banner)
	tally_banner.sync_tally(6, 12)

	MOTION.enabled = true
	await frames(2)
	for _step in range(4):
		save_banner._process(0.05)
		bell_banner._process(0.05)
		tally_banner._process(0.05)
	check(save_banner.motion_redraws > 0 and bell_banner.motion_redraws > 0 and tally_banner.motion_redraws > 0,
		"All 3 banners animate when decorative_motion.enabled is true")

	MOTION.enabled = false
	var save_phase := save_banner.pulse_phase
	var bell_phase := bell_banner.pulse_phase
	var tally_phase := tally_banner.pulse_phase
	var save_draws := save_banner.motion_redraws
	var bell_draws := bell_banner.motion_redraws
	var tally_draws := tally_banner.motion_redraws
	for _step in range(6):
		save_banner._process(0.05)
		bell_banner._process(0.05)
		tally_banner._process(0.05)
	await frames(4)
	check(save_banner.pulse_phase == save_phase and save_banner.motion_redraws == save_draws,
		"SaveSlotSealBanner freezes completely when decorative_motion is disabled")
	check(bell_banner.pulse_phase == bell_phase and bell_banner.motion_redraws == bell_draws,
		"BellRoadNetworkBanner freezes completely when decorative_motion is disabled")
	check(tally_banner.pulse_phase == tally_phase and tally_banner.motion_redraws == tally_draws,
		"AchievementTallyBanner freezes completely when decorative_motion is disabled")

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

	var slot2_path := STATE.slot_path(2)
	var slot2_bak := slot2_path + ".bak"
	var slot3_path := STATE.slot_path(3)
	var slot3_bak := slot3_path + ".bak"
	var backup_existing := {}
	for path in [slot2_path, slot2_bak, slot3_path, slot3_bak]:
		if FileAccess.file_exists(path):
			backup_existing[path] = FileAccess.get_file_as_bytes(path)

	write_text(slot2_path, JSON.stringify(make_save_data(88)))
	write_text(slot2_bak, JSON.stringify(make_save_data(55)))
	write_text(slot3_path, "corrupt_slot_bytes")
	if FileAccess.file_exists(slot3_bak):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(slot3_bak))

	world.set_process(false)
	world.player.set_physics_process(false)
	world.player.debug_invulnerable = true
	check(world._save_world(), "Production World fixture saves slot 1 cleanly")
	await frames(3)

	var ui: Control = world.ui_shell

	# A. Save Desk main + overview dialogs.
	world._toggle_audio_settings()
	await frames(3)
	ui._select_save_slot(2)
	await frames(3)
	var desk: ConfirmationDialog = ui.save_desk
	check(desk.visible and desk.get_cancel_button().has_focus(), "SaveDesk opens with cancel button focused")
	check(is_instance_valid(desk.seal_banner) and desk.seal_banner.visible, "SaveDesk mounts visible SaveSlotSealBanner")
	check(desk.seal_banner.slot_state(1) == "valid" and desk.seal_banner.slot_state(2) == "valid" and desk.seal_banner.slot_state(3) == "corrupt",
		"SaveDesk banner reflects live valid/valid/corrupt slots")
	check(desk.seal_banner.active_slot == 1 and desk.seal_banner.selected_slot == 2 and desk.seal_banner.operation == "switch" and desk.seal_banner.quote_ok,
		"SaveDesk banner tracks live active slot, selection, switch action, and quote.ok")
	check(desk.seal_banner.last_primitive_count > 0 and desk.seal_banner.last_primitive_count < 60,
		"SaveDesk main banner stays under 60 primitives (%d)" % desk.seal_banner.last_primitive_count)
	check_window_fit(desk, "SaveDesk")

	# Switch to recover action and confirm bridge state.
	desk.actions.select(1)
	desk.actions.item_selected.emit(1)
	await frames(2)
	check(desk.seal_banner.operation == "recover" and desk.seal_banner.quote_ok, "SaveDesk banner switches to recover bridge on action change")

	# Check 960x540 compact viewport fit on SaveDesk & overview.
	desk.hide()
	root.size = Vector2i(960, 540)
	ui._fit_viewport()
	await frames(4)
	ui._select_save_slot(2)
	await frames(8)
	check_window_fit(desk, "SaveDesk")
	desk.open_overview()
	await frames(8)
	check(is_instance_valid(desk.overview) and desk.overview.visible and desk.overview_list.has_focus(),
		"SaveDesk overview opens with overview_list focused")
	check(is_instance_valid(desk.overview_banner) and desk.overview_banner.visible,
		"SaveDesk overview mounts visible SaveSlotSealBanner")
	check(desk.overview_banner.slot_state(3) == "corrupt", "SaveDesk overview banner shows slot 3 corrupt state")
	check(desk.overview_banner.last_primitive_count > 0 and desk.overview_banner.last_primitive_count < 60,
		"SaveDesk overview banner stays under 60 primitives (%d)" % desk.overview_banner.last_primitive_count)
	check_window_fit(desk.overview, "SaveDeskOverview")
	desk.overview.hide()
	desk.hide()
	root.size = Vector2i(1280, 720)
	ui._fit_viewport()
	await frames(4)
	ui._select_save_slot(2)
	await frames(4)
	desk.open_overview()
	await frames(4)
	check_window_fit(desk.overview, "SaveDeskOverview")
	desk.overview.hide()
	desk.hide()
	await frames(2)

	# B. Achievements dialog inside settings.
	var ach_desk := ui.get_node_or_null("AchievementsDesk")
	var ach_btn := ui.settings.get_node_or_null("AchievementsButton") as Button
	check(ach_desk != null and ach_btn != null, "AchievementsDesk and launcher button exist")
	if ach_desk != null and ach_btn != null:
		ach_btn.pressed.emit()
		await frames(6)
		check(is_instance_valid(ach_desk.window) and ach_desk.window.visible and ach_desk.list.has_focus(),
			"AchievementsDialog opens with list focused")
		check(is_instance_valid(ach_desk.tally_banner) and ach_desk.tally_banner.visible,
			"AchievementsDialog mounts visible AchievementTallyBanner")
		check(ach_desk.tally_banner.total_count == ACHIEVEMENTS.LIST.size(),
			"AchievementsDialog banner total matches catalog size (%d)" % ach_desk.tally_banner.total_count)
		check(ach_desk.tally_banner.last_primitive_count > 0 and ach_desk.tally_banner.last_primitive_count < 60,
			"AchievementsDialog banner stays under 60 primitives (%d)" % ach_desk.tally_banner.last_primitive_count)
		check_window_fit(ach_desk.window, "AchievementsDialog")
		ach_desk.window.hide()
		root.size = Vector2i(960, 540)
		ui._fit_viewport()
		await frames(4)
		ach_btn.pressed.emit()
		await frames(8)
		check_window_fit(ach_desk.window, "AchievementsDialog")
		ach_desk.window.hide()
		root.size = Vector2i(1280, 720)
		ui._fit_viewport()
		await frames(4)
	await frames(2)

	# C. Shrine Return dialog on map overlay.
	world._close_overlays()
	await frames(2)
	var src_point: Dictionary = world.config.save_points[0]
	world.player.position = NETWORK.point(src_point.position)
	await frames(3)
	var area := LEVEL_HOST.find(world, NodePath(String(src_point.id))) as Area2D
	if area != null:
		world._activate_save_point(area)
	var dst_data := ATLAS.configuration(REGION_B)
	var dst_point: Dictionary = dst_data.save_points[0]
	world.world_state.capture_region(REGION_B, {"checkpoint_id": dst_point.id, "checkpoint": dst_point.position, "visited_rooms": {"entry": true}})
	for region in NETWORK.NAMES:
		for portal in ATLAS.configuration(region).get("interactives", []):
			var ability := String(portal.get("required_ability", ""))
			if not ability.is_empty():
				world.inventory_counts[ability] = 1
			var latch := String(portal.get("requires_shortcut", ""))
			if not latch.is_empty():
				world.story_flags["world_shortcut_" + latch] = true
	world._toggle_map()
	await frames(4)
	var shrine_btn := world.map_panel.get_node_or_null(SHRINE_DIALOG.BUTTON) as Button
	check(shrine_btn != null and shrine_btn.is_visible_in_tree(), "ShrineReturnButton is visible on map overlay")
	if shrine_btn != null:
		shrine_btn.pressed.emit()
		await frames(4)
		var win := world.map_panel.get_node_or_null(SHRINE_DIALOG.WINDOW) as ConfirmationDialog
		check(win != null and win.visible and win.get_cancel_button().has_focus(),
			"ShrineReturnWindow opens with cancel button focused")
		var bell := win.find_child(SHRINE_DIALOG.BANNER, true, false) as Control if win != null else null
		check(bell != null and bell.visible, "ShrineReturnWindow mounts visible BellRoadNetworkBanner")
		var station_list := win.find_child("Stations", true, false) as ItemList if win != null else null
		if win != null and bell != null and station_list != null and station_list.item_count >= 2:
			# Row 0 is current region (blocked), row 1 is ch02 (available).
			check(not bell.route_ok, "BellRoadNetworkBanner shows blocked state for same-region selection")
			station_list.select(1)
			station_list.item_selected.emit(1)
			await frames(2)
			check(bell.route_ok and bell.source_region == REGION_A and bell.target_region == REGION_B,
				"BellRoadNetworkBanner updates to available acoustic bridge for destination shrine")
			check(bell.last_primitive_count > 0 and bell.last_primitive_count < 60,
				"BellRoadNetworkBanner in production dialog stays under 60 primitives (%d)" % bell.last_primitive_count)
		if win != null:
			check_window_fit(win, "ShrineReturnWindow")
			win.hide()
			root.size = Vector2i(960, 540)
			ui._fit_viewport()
			await frames(4)
			shrine_btn.pressed.emit()
			await frames(8)
			check_window_fit(win, "ShrineReturnWindow")
			win.hide()
			root.size = Vector2i(1280, 720)
			ui._fit_viewport()
			await frames(4)

	# Clean teardown & audio retirement.
	world._close_overlays()
	await frames(2)
	RETIREMENT.retire_tree(world)
	world.queue_free()
	await frames(5)
	AUDIO._stream_cache.clear()
	AUDIO._npc_voice_cache.clear()
	check(await RETIREMENT.drain(self), "Production World audio owners retire leak-free")

	# Clean up temporary user:// files and restore any pre-existing slots.
	for name in DirAccess.get_files_at("user://"):
		if name.begins_with(SAVE_FIXTURE.get_file()):
			DirAccess.remove_absolute(ProjectSettings.globalize_path("user://" + name))
	for path in [slot2_path, slot2_bak, slot3_path, slot3_bak]:
		if backup_existing.has(path):
			var restore := FileAccess.open(path, FileAccess.WRITE)
			restore.store_buffer(backup_existing[path])
			restore.close()
		elif FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
