extends SceneTree
## WP-R18-1 craft validation:
## - DraftParchmentRackBanner across empty / single / full 8-slot / blocked / error-clear states
## - HandoffCompassBridgeBanner across empty / diff (added/kept/dropped) / blocked / applied states
## - ResupplyScaleLedgerBanner across empty / affordable / partial / over-budget / saved / loaded / error states
## - CraftCartCrucibleBanner across empty / affordable / shortage / full 8-batch / staged states
## - Non-interactive invariants, default name in _init() (never overwritten in _ready()),
##   strict < 42 GLES3 non-antialiased primitive cap, and 40-42px compact height
## - decorative_motion.gd freeze contract (1 dirty redraw on state change, 0 steady-state redraws)
## - Production World integration across all 4 dialogs at 1280x720 & 960x540 + zero-leak audio retirement

const CHROME := preload("res://scripts/expedition_market_chrome.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const READY := preload("res://scripts/world_ready_validation_helper.gd")
const RETIREMENT := preload("res://scripts/audio_retirement.gd")
const AUDIO := preload("res://scripts/audio_director.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const CARTOGRAPHY := preload("res://scripts/pilgrimage_cartography.gd")
const DOMAIN := preload("res://journey/fieldwork/itinerary/model.gd")

const SAVE_FIXTURE := "user://r18_expedition_market_craft.json"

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


func press_button(window: Window, caption: String) -> bool:
	for node in window.find_children("*", "Button", true, false):
		if node is Button and String(node.text) == caption:
			node.pressed.emit()
			return true
	return false


func check_window_fit(win: AcceptDialog, label: String) -> void:
	var screen: Rect2 = root.get_visible_rect()
	var rect := Rect2(Vector2(win.position), Vector2(win.size))
	check(screen.encloses(rect), "%s fits inside %dx%d (%s in %s)" % [label, int(screen.size.x), int(screen.size.y), rect, screen])
	var inside := Rect2(Vector2.ZERO, Vector2(win.size))
	var ok_btn := win.get_ok_button()
	if ok_btn != null and ok_btn.get_parent() != null:
		for child in ok_btn.get_parent().get_children(true):
			if child is BaseButton and child.is_visible_in_tree():
				check(inside.encloses(child.get_global_rect()), "%s keeps button inside window at %dx%d" % [label, int(screen.size.x), int(screen.size.y)])


func set_viewport_size(ui: Control, dims: Vector2i) -> void:
	root.content_scale_size = dims
	root.size = dims
	if is_instance_valid(ui):
		ui._fit_viewport()


func run() -> void:
	root.size = Vector2i(1280, 720)
	root.gui_embed_subwindows = true

	await unit_banner_checks()
	await decorative_motion_freeze_checks()
	await production_dialog_checks()

	var tag := "R18_EXPEDITION_MARKET_CRAFT_VALIDATION_PASS" if failures == 0 else "R18_EXPEDITION_MARKET_CRAFT_VALIDATION_FAIL"
	print("%s checks=%d failures=%d" % [tag, checks, failures])
	quit(0 if failures == 0 else 1)


func unit_banner_checks() -> void:
	var stage := Control.new()
	stage.size = Vector2(960, 540)
	root.add_child(stage)

	# 1. DraftParchmentRackBanner: default name, caller-override preservation, state matrix, < 42 prims.
	var draft_banner := CHROME.DraftParchmentRackBanner.new()
	check(String(draft_banner.name) == "DraftParchmentRackBanner", "DraftParchmentRackBanner sets default name in _init()")
	draft_banner.name = "CustomDraftRack"
	draft_banner.position = Vector2(20, 20)
	draft_banner.size = Vector2(880, 40)
	stage.add_child(draft_banner)
	await frames(2)
	check(String(draft_banner.name) == "CustomDraftRack", "DraftParchmentRackBanner never overwrites caller name in _ready()")
	check(draft_banner.mouse_filter == Control.MOUSE_FILTER_IGNORE and draft_banner.focus_mode == Control.FOCUS_NONE,
		"DraftParchmentRackBanner is strictly non-interactive")
	check(draft_banner.custom_minimum_size.y >= 40.0 and draft_banner.custom_minimum_size.y <= 42.0,
		"DraftParchmentRackBanner compact height within 40-42px")

	for state in [
		[0, -1, 0, false, true, false, "empty"],
		[1, 0, 3, true, true, false, "single_valid"],
		[8, 7, 6, true, true, false, "full_8_valid"],
		[4, 2, 5, false, true, true, "error_state"],
		[4, 2, 5, true, true, false, "error_cleared"],
		[3, 1, 2, false, false, true, "read_only_blocked"],
	]:
		draft_banner.sync_rack(state[0], state[1], state[2], state[3], state[4], state[5])
		await frames(2)
		check(draft_banner.last_primitive_count > 0 and draft_banner.last_primitive_count < 42,
			"DraftParchmentRackBanner %s uses %d primitives (< 42)" % [state[6], draft_banner.last_primitive_count])

	# 2. HandoffCompassBridgeBanner: default name, caller override, added/kept/dropped accuracy, < 42 prims.
	var bridge_banner := CHROME.HandoffCompassBridgeBanner.new()
	check(String(bridge_banner.name) == "HandoffCompassBridgeBanner", "HandoffCompassBridgeBanner sets default name in _init()")
	bridge_banner.name = "CustomBridgeBanner"
	bridge_banner.position = Vector2(20, 74)
	bridge_banner.size = Vector2(670, 42)
	stage.add_child(bridge_banner)
	await frames(2)
	check(String(bridge_banner.name) == "CustomBridgeBanner", "HandoffCompassBridgeBanner never overwrites caller name in _ready()")
	check(bridge_banner.mouse_filter == Control.MOUSE_FILTER_IGNORE and bridge_banner.focus_mode == Control.FOCUS_NONE,
		"HandoffCompassBridgeBanner is strictly non-interactive")
	check(bridge_banner.custom_minimum_size.y >= 40.0 and bridge_banner.custom_minimum_size.y <= 42.0,
		"HandoffCompassBridgeBanner compact height within 40-42px")

	bridge_banner.sync_handoff(["a", "b", "c", "d", "e", "f"], ["b", "d", "g", "h", "i", "j"], true, 1, false)
	await frames(2)
	check(bridge_banner.kept_count == 2 and bridge_banner.added_count == 4 and bridge_banner.dropped_count == 4,
		"HandoffCompassBridgeBanner computes exact kept/added/dropped counts (kept=%d added=%d dropped=%d)" % [bridge_banner.kept_count, bridge_banner.added_count, bridge_banner.dropped_count])
	check(bridge_banner.last_primitive_count > 0 and bridge_banner.last_primitive_count < 42,
		"HandoffCompassBridgeBanner max 6v6 diff uses %d primitives (< 42)" % bridge_banner.last_primitive_count)

	bridge_banner.sync_handoff(["a", "b"], [], false, 0, false)
	await frames(2)
	check(not bridge_banner.handoff_ok and bridge_banner.last_primitive_count > 0 and bridge_banner.last_primitive_count < 42,
		"HandoffCompassBridgeBanner blocked state uses %d primitives (< 42)" % bridge_banner.last_primitive_count)

	bridge_banner.sync_handoff(["g", "h"], ["g", "h"], true, 0, true)
	await frames(2)
	check(bridge_banner.applied and bridge_banner.kept_count == 2 and bridge_banner.added_count == 0 and bridge_banner.dropped_count == 0,
		"HandoffCompassBridgeBanner applied state locks cleanly with zero delta")

	# 3. ResupplyScaleLedgerBanner: default name, caller override, scale/budget/pip/seal states, < 42 prims.
	var scale_banner := CHROME.ResupplyScaleLedgerBanner.new()
	check(String(scale_banner.name) == "ResupplyScaleLedgerBanner", "ResupplyScaleLedgerBanner sets default name in _init()")
	scale_banner.name = "CustomScaleLedger"
	scale_banner.position = Vector2(20, 130)
	scale_banner.size = Vector2(630, 42)
	stage.add_child(scale_banner)
	await frames(2)
	check(String(scale_banner.name) == "CustomScaleLedger", "ResupplyScaleLedgerBanner never overwrites caller name in _ready()")
	check(scale_banner.mouse_filter == Control.MOUSE_FILTER_IGNORE and scale_banner.focus_mode == Control.FOCUS_NONE,
		"ResupplyScaleLedgerBanner is strictly non-interactive")
	check(scale_banner.custom_minimum_size.y >= 40.0 and scale_banner.custom_minimum_size.y <= 42.0,
		"ResupplyScaleLedgerBanner compact height within 40-42px")

	for state in [
		[100, 0, 0, 0, 0, false, false, false, false, "none", "empty"],
		[120, 48, 48, 6, 6, true, true, true, true, "saved", "affordable_saved"],
		[40, 96, 36, 12, 4, false, true, true, true, "loaded", "partial_capped_pips"],
		[10, 88, 0, 8, 0, false, false, true, false, "error", "over_budget_error"],
	]:
		scale_banner.sync_ledger(state[0], state[1], state[2], state[3], state[4], state[5], state[6], state[7], state[8], state[9])
		await frames(2)
		check(scale_banner.last_primitive_count > 0 and scale_banner.last_primitive_count < 42,
			"ResupplyScaleLedgerBanner %s uses %d primitives (< 42)" % [state[10], scale_banner.last_primitive_count])

	# 4. CraftCartCrucibleBanner: default name, caller override, batch/expenditure/staged states, < 42 prims.
	var crucible_banner := CHROME.CraftCartCrucibleBanner.new()
	check(String(crucible_banner.name) == "CraftCartCrucibleBanner", "CraftCartCrucibleBanner sets default name in _init()")
	crucible_banner.name = "CustomCrucibleBanner"
	crucible_banner.position = Vector2(20, 186)
	crucible_banner.size = Vector2(700, 40)
	stage.add_child(crucible_banner)
	await frames(2)
	check(String(crucible_banner.name) == "CustomCrucibleBanner", "CraftCartCrucibleBanner never overwrites caller name in _ready()")
	check(crucible_banner.mouse_filter == Control.MOUSE_FILTER_IGNORE and crucible_banner.focus_mode == Control.FOCUS_NONE,
		"CraftCartCrucibleBanner is strictly non-interactive")
	check(crucible_banner.custom_minimum_size.y >= 40.0 and crucible_banner.custom_minimum_size.y <= 42.0,
		"CraftCartCrucibleBanner compact height within 40-42px")

	for state in [
		[0, 6, 0, 300, 0, 0, 0, false, false, "empty"],
		[2, 6, 160, 300, 5, 0, 0, true, false, "affordable_2"],
		[8, 12, 840, 200, 18, 6, 1, false, false, "full_8_shortage"],
		[3, 6, 260, 500, 6, 0, 0, true, true, "staged_confirm"],
	]:
		crucible_banner.sync_crucible(state[0], state[1], state[2], state[3], state[4], state[5], state[6], state[7], state[8])
		await frames(2)
		check(crucible_banner.last_primitive_count > 0 and crucible_banner.last_primitive_count < 42,
			"CraftCartCrucibleBanner %s uses %d primitives (< 42)" % [state[9], crucible_banner.last_primitive_count])

	stage.queue_free()
	await frames(3)


func decorative_motion_freeze_checks() -> void:
	var prev_motion: bool = MOTION.enabled
	var stage := Control.new()
	stage.size = Vector2(900, 320)
	root.add_child(stage)

	var b1 := CHROME.DraftParchmentRackBanner.new()
	var b2 := CHROME.HandoffCompassBridgeBanner.new()
	var b3 := CHROME.ResupplyScaleLedgerBanner.new()
	var b4 := CHROME.CraftCartCrucibleBanner.new()
	var banners: Array[Control] = [b1, b2, b3, b4]
	for i in range(banners.size()):
		banners[i].position = Vector2(12, 12 + i * 54)
		banners[i].size = Vector2(720, 42)
		stage.add_child(banners[i])

	MOTION.enabled = true
	b1.sync_rack(2, 0, 2, true, true, false)
	b2.sync_handoff(["a"], ["a", "b"], true, 0, false)
	b3.sync_ledger(200, 40, 40, 2, 2, true, true, true, true, "saved")
	b4.sync_crucible(2, 5, 160, 400, 4, 0, 0, true, false)
	await frames(3)
	for _step in range(5):
		for banner in banners:
			banner._process(0.05)
	check(b1.motion_redraws > 0 and b2.motion_redraws > 0 and b3.motion_redraws > 0 and b4.motion_redraws > 0,
		"All 4 banners advance decorative motion when MOTION.enabled is true")

	# Freeze decorative motion: verify single dirty redraw on state change, then 0 steady-state redraws.
	MOTION.enabled = false
	await frames(2)
	var before_draws: Array[int] = [b1.draw_count, b2.draw_count, b3.draw_count, b4.draw_count]
	var before_motion: Array[int] = [b1.motion_redraws, b2.motion_redraws, b3.motion_redraws, b4.motion_redraws]
	var before_phase: Array[float] = [b1.pulse_phase, b2.pulse_phase, b3.pulse_phase, b4.pulse_phase]

	b1.sync_rack(3, 1, 4, true, true, false)
	b2.sync_handoff(["a", "b"], ["b", "c"], true, 0, false)
	b3.sync_ledger(200, 80, 80, 4, 4, true, true, true, true, "loaded")
	b4.sync_crucible(3, 5, 240, 400, 6, 0, 0, true, true)
	await frames(2)
	var after_change_draws: Array[int] = [b1.draw_count, b2.draw_count, b3.draw_count, b4.draw_count]
	check(
		after_change_draws[0] == before_draws[0] + 1
		and after_change_draws[1] == before_draws[1] + 1
		and after_change_draws[2] == before_draws[2] + 1
		and after_change_draws[3] == before_draws[3] + 1,
		"Frozen banners execute exactly 1 dirty redraw on state change (%s -> %s)" % [str(before_draws), str(after_change_draws)]
	)

	for _step in range(10):
		for banner in banners:
			banner._process(0.05)
	await frames(6)
	check(
		b1.draw_count == after_change_draws[0]
		and b2.draw_count == after_change_draws[1]
		and b3.draw_count == after_change_draws[2]
		and b4.draw_count == after_change_draws[3],
		"Frozen banners trigger 0 steady-state redraws across subsequent frames"
	)
	check(
		b1.motion_redraws == before_motion[0]
		and b2.motion_redraws == before_motion[1]
		and b3.motion_redraws == before_motion[2]
		and b4.motion_redraws == before_motion[3]
		and is_equal_approx(b1.pulse_phase, before_phase[0])
		and is_equal_approx(b2.pulse_phase, before_phase[1])
		and is_equal_approx(b3.pulse_phase, before_phase[2])
		and is_equal_approx(b4.pulse_phase, before_phase[3]),
		"Frozen banners hold pulse_phase and motion_redraws completely still"
	)

	MOTION.enabled = prev_motion
	stage.queue_free()
	await frames(3)


func production_dialog_checks() -> void:
	var world: Node = load("res://scenes/World.tscn").instantiate()
	world.world_resume = false
	world.world_save_path = SAVE_FIXTURE
	root.add_child(world)
	await READY.wait_for(world)
	await frames(5)
	world.set_process(false)
	world.set_physics_process(false)
	if is_instance_valid(world.player):
		world.player.set_physics_process(false)
		world.player.debug_invulnerable = true
	for enemy in get_nodes_in_group("enemy"):
		enemy.set_physics_process(false)

	var ui: Control = world.ui_shell
	var region := String(world.config.id)
	var room_ids: Array = []
	var chart: Dictionary = CARTOGRAPHY.region(world.story_flags, region)
	chart.owned = true
	for room in world.config.map_rooms.slice(0, 3):
		var rid := String(room.id)
		chart.charted[rid] = true
		world.visited_rooms[rid] = true
		room_ids.append(rid)

	# A. ExpeditionDraftDialog (DraftParchmentRackBanner) live workflow + error clear + 1280x720 & 960x540 fit.
	world._toggle_map()
	await frames(4)
	var desk: Node = ui.get_node_or_null("ExpeditionDesk")
	var desk_btn := world.map_panel.get_node_or_null("ExpeditionDeskButton") as Button
	check(desk != null and desk_btn != null, "ExpeditionDesk and launcher button exist on map overlay")
	var draft_path := ""
	var plan_path := ""
	if desk != null and desk_btn != null:
		desk_btn.pressed.emit()
		await frames(4)
		plan_path = String(desk.plan.store.path)
		check(desk.known.size() >= 2, "ExpeditionDesk supplies at least 2 public charted stops")
		if desk.known.size() >= 2:
			desk.catalog_key = String(desk.known[0].key)
			desk.act("add")
			desk.catalog_key = String(desk.known[1].key)
			desk.act("add")
			check(press_button(desk.window, "具名行程草案"), "ExpeditionDesk opens ExpeditionDraftLibrary")
			await frames(4)
			var draft_dlg: Window = desk.window.get_node_or_null("ExpeditionDraftLibrary")
			check(draft_dlg != null and draft_dlg.visible and draft_dlg.name_input.has_focus(),
				"ExpeditionDraftDialog opens with name_input focused")
			if draft_dlg != null:
				draft_path = String(draft_dlg.model.path)
				var rack: Control = draft_dlg.draft_banner
				check(is_instance_valid(rack) and rack.visible and rack.saved_count == 0,
					"ExpeditionDraftDialog mounts visible DraftParchmentRackBanner")
				# Save draft 1.
				draft_dlg.name_input.text = "巡礼甲线"
				press_button(draft_dlg, "保存当前站序为新草案")
				await frames(3)
				check(rack.saved_count == 1 and rack.selected_stops == 2 and rack.draft_valid and not rack.has_error,
					"DraftParchmentRackBanner updates live after saving draft (saved=%d stops=%d)" % [rack.saved_count, rack.selected_stops])
				# Trigger duplicate-name error -> banner reflects error; editing name_input clears stale error!
				press_button(draft_dlg, "保存当前站序为新草案")
				await frames(3)
				check(rack.has_error, "DraftParchmentRackBanner surfaces duplicate-name error live")
				draft_dlg.name_input.text = "巡礼乙线"
				draft_dlg.name_input.text_changed.emit(draft_dlg.name_input.text)
				await frames(2)
				check(not rack.has_error and rack.draft_valid,
					"DraftParchmentRackBanner clears stale error state immediately on name_input refresh")
				# Save draft 2, trigger error again, then select draft 1 to verify selection clears stale error.
				press_button(draft_dlg, "保存当前站序为新草案")
				await frames(3)
				check(rack.saved_count == 2, "DraftParchmentRackBanner tracks 2 saved drafts")
				press_button(draft_dlg, "保存当前站序为新草案")
				await frames(2)
				check(rack.has_error, "DraftParchmentRackBanner flags second duplicate error before selection")
				draft_dlg.names.select(0)
				draft_dlg.names.item_selected.emit(0)
				await frames(2)
				check(not rack.has_error and rack.selected_index == 0 and rack.draft_valid,
					"DraftParchmentRackBanner clears stale error state immediately on list selection")
				# Regression: failed save_new() -> ask_remove() -> confirm.canceled must never leave has_error latched.
				press_button(draft_dlg, "保存当前站序为新草案")
				await frames(2)
				check(rack.has_error, "DraftParchmentRackBanner flags error before ask_remove()")
				press_button(draft_dlg, "删除所选草案")
				await frames(2)
				check(draft_dlg.confirm.visible and not rack.has_error,
					"DraftParchmentRackBanner clears stale error when ask_remove() opens confirmation")
				draft_dlg.confirm.canceled.emit()
				await frames(2)
				check(not draft_dlg.confirm.visible and not rack.has_error and draft_dlg.action_error.is_empty(),
					"DraftParchmentRackBanner stays synced and unlatched after confirm.canceled")
				# Also verify confirm.canceled directly clears a latched error via _clear_pending().
				press_button(draft_dlg, "保存当前站序为新草案")
				await frames(2)
				check(rack.has_error, "DraftParchmentRackBanner flags error before direct confirm.canceled")
				draft_dlg.confirm.canceled.emit()
				await frames(2)
				check(not rack.has_error and draft_dlg.action_error.is_empty(),
					"DraftParchmentRackBanner resyncs cleanly via _clear_pending() on confirm.canceled")
				check(rack.last_primitive_count > 0 and rack.last_primitive_count < 42,
					"Production DraftParchmentRackBanner stays under 42 primitives (%d)" % rack.last_primitive_count)
				check_window_fit(draft_dlg, "ExpeditionDraftDialog")
				# Compact 960x540 viewport fit check.
				draft_dlg.hide()
				set_viewport_size(ui, Vector2i(960, 540))
				await frames(4)
				draft_dlg.open_for(desk)
				await frames(5)
				check_window_fit(draft_dlg, "ExpeditionDraftDialog")
				draft_dlg.hide()
				set_viewport_size(ui, Vector2i(1280, 720))
				await frames(4)
		desk.window.hide()

	# B. ItineraryHandoffDialog (HandoffCompassBridgeBanner) live diff + apply + 1280x720 & 960x540 fit.
	world._close_overlays()
	await frames(2)
	world._toggle_audio_settings()
	await frames(3)
	var workbench: Node = root.get_node_or_null("JourneyWorkbench")
	check(workbench != null, "JourneyWorkbench autoload present for ItineraryHandoffDialog check")
	if workbench != null:
		workbench.open()
		workbench.context.update()
		var deadline := Time.get_ticks_msec() + 15000
		while not workbench.features.has("i_itinerary") and Time.get_ticks_msec() < deadline:
			await create_timer(0.02, true).timeout
		var feature: RefCounted = workbench.features.get("i_itinerary")
		check(feature != null, "JourneyWorkbench loads i_itinerary feature")
		if feature != null and room_ids.size() >= 3:
			var payload: Dictionary = DOMAIN.capture(workbench.context.snapshot())
			payload.start = room_ids[0]
			payload.stops = room_ids.slice(1)
			feature.draft = payload
			feature.tab = "editor"
			workbench.selected = "i_itinerary"
			workbench.refresh()
			await frames(3)
			var entry := workbench.content.find_child("ItineraryHandoffButton", true, false) as Button
			check(entry != null and entry.is_visible_in_tree(), "ItineraryHandoffButton visible in workbench")
			if entry != null:
				entry.pressed.emit()
				await frames(4)
				var handoff := workbench.dialog.get_node_or_null("ItineraryHandoff") as AcceptDialog
				check(handoff != null and handoff.visible and handoff.get_cancel_button().has_focus(),
					"ItineraryHandoffDialog opens with cancel button focused")
				if handoff != null:
					var bridge: Control = handoff.bridge_banner
					check(is_instance_valid(bridge) and bridge.visible and bridge.handoff_ok and not bridge.applied,
						"ItineraryHandoffDialog mounts visible HandoffCompassBridgeBanner in ready state")
					check(bridge.incoming_count == handoff.pending.candidate.stops.size() and bridge.last_primitive_count > 0 and bridge.last_primitive_count < 42,
						"Production HandoffCompassBridgeBanner tracks stop diff under 42 primitives (%d)" % bridge.last_primitive_count)
					check_window_fit(handoff, "ItineraryHandoffDialog")
					handoff.hide()
					await frames(3)
					# Compact 960x540 check + apply commit state check.
					set_viewport_size(ui, Vector2i(960, 540))
					await frames(4)
					entry.pressed.emit()
					await frames(5)
					handoff = workbench.dialog.get_node_or_null("ItineraryHandoff") as AcceptDialog
					if handoff != null:
						check_window_fit(handoff, "ItineraryHandoffDialog")
						handoff.apply()
						await frames(2)
						check(handoff.bridge_banner.applied and handoff.bridge_banner.added_count == 0 and handoff.bridge_banner.dropped_count == 0,
							"HandoffCompassBridgeBanner transitions to committed state on apply()")
						handoff.hide()
						await frames(2)
					set_viewport_size(ui, Vector2i(1280, 720))
					await frames(4)
		workbench.close()
		await frames(2)

	# C. ResupplyPlanner (ResupplyScaleLedgerBanner) live qty/save/load + 1280x720 & 960x540 fit.
	world._close_overlays()
	await frames(2)
	if world.config.save_points.size() > 0 and is_instance_valid(world.player):
		var sp: Variant = world.config.save_points[0].position
		if sp is Array and sp.size() >= 2:
			world.player.global_position = Vector2(float(sp[0]), float(sp[1]))
		elif sp is Vector2:
			world.player.global_position = sp
	for event_id in ["tool_mine_found", "tool_fog_found", "tool_lure_found"]:
		world.build_system.unlock_event(event_id)
	for tid in world.build_system.state.tool_counts:
		world.build_system.state.tool_counts[tid] = 0
	world.currency_count = 320
	for mat in ["moss_chitin", "wet_chitin", "salt_crystal_shard", "pollen_wax"]:
		world.inventory_counts[mat] = 12
	world._set_build_wallet(world._build_wallet_snapshot())
	world._toggle_build()
	ui.build_category = "战具"
	ui.refresh_build()
	await frames(3)
	ui._open_resupply_planner()
	await frames(5)
	var planner := ui.resupply_planner as ConfirmationDialog
	var resupply_pref_path := ""
	check(planner != null and planner.visible and planner.get_cancel_button().has_focus(),
		"ResupplyPlanner opens with cancel button focused")
	if planner != null:
		resupply_pref_path = String(planner.memory.store.path)
		var scale: Control = planner.scale_banner
		check(is_instance_valid(scale) and scale.visible and scale.wallet_resin == 320 and scale.requested_units > 0 and scale.quote_ok,
			"ResupplyPlanner mounts live ResupplyScaleLedgerBanner (resin=%d cost=%d req=%d)" % [scale.wallet_resin, scale.planned_cost, scale.requested_units])
		check(scale.last_primitive_count > 0 and scale.last_primitive_count < 42,
			"Production ResupplyScaleLedgerBanner stays under 42 primitives (%d)" % scale.last_primitive_count)
		# Preset & quantity updates.
		planner.apply_preset("none")
		await frames(2)
		check(scale.requested_units == 0 and scale.planned_cost == 0, "ResupplyScaleLedgerBanner clears live on preset 'none'")
		planner.apply_preset("one")
		await frames(2)
		check(scale.requested_units == planner.rows.size() and scale.planned_cost > 0,
			"ResupplyScaleLedgerBanner updates live on preset 'one'")
		# Save & load plan seal status.
		planner.save_plan_button.pressed.emit()
		await frames(2)
		check(scale.seal_state == "saved" and scale.has_saved_plan,
			"ResupplyScaleLedgerBanner lights saved-plan wax seal after save")
		planner.apply_preset("none")
		await frames(2)
		planner.load_plan_button.pressed.emit()
		await frames(2)
		check(scale.seal_state == "loaded" and scale.requested_units == planner.rows.size(),
			"ResupplyScaleLedgerBanner updates live on saved-plan restore")
		check_window_fit(planner, "ResupplyPlanner")
		planner.hide()
		set_viewport_size(ui, Vector2i(960, 540))
		await frames(4)
		ui._open_resupply_planner()
		await frames(5)
		check_window_fit(planner, "ResupplyPlanner")
		planner.hide()
		set_viewport_size(ui, Vector2i(1280, 720))
		await frames(4)

	# D. CraftCart (CraftCartCrucibleBanner) live switch toggle + affordability + staged + 1280x720 & 960x540 fit.
	var apprentice: Area2D = null
	for child in LEVEL_HOST.children(world):
		if child is Area2D and String(child.get_meta("npc_id", "")) == "npc_threadsmith_apprentice":
			apprentice = child
			break
	if apprentice != null and is_instance_valid(world.player):
		world.player.global_position = apprentice.global_position
	world.inventory_counts["evidence_crown_echo"] = 1
	world.currency_count = 400
	world._set_build_wallet(world._build_wallet_snapshot())
	ui.build_category = "强化"
	ui.refresh_build()
	await frames(3)
	ui._open_craft_cart()
	await frames(5)
	var cart := ui.craft_cart as ConfirmationDialog
	check(cart != null and cart.visible and cart.get_cancel_button().has_focus(),
		"CraftCart opens with cancel button focused")
	if cart != null:
		var crucible: Control = cart.crucible_banner
		check(is_instance_valid(crucible) and crucible.visible and crucible.selected_count == 0 and crucible.available_count > 0,
			"CraftCart mounts visible CraftCartCrucibleBanner (avail=%d)" % crucible.available_count)
		var target_key := "mod_shard" if cart.switches.has("mod_shard") else (String(cart.switches.keys()[0]) if not cart.switches.is_empty() else "")
		check(not target_key.is_empty(), "CraftCart exposes selectable recipe switch (%s)" % target_key)
		if not target_key.is_empty():
			cart.set_recipe(target_key, true)
			await frames(2)
			check(crucible.selected_count == 1 and crucible.resin_required > 0,
				"CraftCartCrucibleBanner updates selected count and resin expenditure live on switch toggle")
			check(cart.quote.get("ok", false) and crucible.affordable and not crucible.staged,
				"CraftCartCrucibleBanner reports live affordability when quote is ready")
			cart.confirmed.emit()
			await frames(2)
			check(crucible.staged, "CraftCartCrucibleBanner ignites staged confirmation state on first confirm")
			# Toggle off clears selection cleanly.
			cart.set_recipe(target_key, false)
			await frames(2)
			check(crucible.selected_count == 0 and not crucible.staged and crucible.resin_required == 0,
				"CraftCartCrucibleBanner resets cleanly when recipe switch toggles off")
		check(crucible.last_primitive_count > 0 and crucible.last_primitive_count < 42,
			"Production CraftCartCrucibleBanner stays under 42 primitives (%d)" % crucible.last_primitive_count)
		check_window_fit(cart, "CraftCart")
		cart.hide()
		set_viewport_size(ui, Vector2i(960, 540))
		await frames(4)
		ui._open_craft_cart()
		await frames(5)
		check_window_fit(cart, "CraftCart")
		cart.hide()
		set_viewport_size(ui, Vector2i(1280, 720))
		await frames(4)

	# Clean teardown & zero-leak audio retirement.
	world._close_overlays()
	await frames(2)
	RETIREMENT.retire_tree(world)
	world.queue_free()
	await frames(5)
	AUDIO._stream_cache.clear()
	AUDIO._npc_voice_cache.clear()
	check(await RETIREMENT.drain(self), "Production World audio owners retire leak-free")

	# Clean up temporary user:// files.
	for path in [SAVE_FIXTURE, SAVE_FIXTURE + ".bak", draft_path, plan_path, resupply_pref_path]:
		if not path.is_empty() and FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
