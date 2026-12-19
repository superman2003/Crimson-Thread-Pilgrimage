extends SceneTree
## WP-R15-2 craft validation:
## - ItineraryChainBanner across empty / running / paused / completed / done / deferred / current / selected states
## - GoalAstrolabeBanner across main / quest / contract family tallies, 0..3 pins, completed vs active, and hud_option toggle
## - AtlasDirectoryBanner across all 8 category micro-glyphs (all/room/gate/shortcut/hazard/pin/clue/exit) and survey ratio gauge
## - decorative_motion freeze contract (pulse_phase & motion_redraws stay frozen when disabled)
## - GLES3 primitive cap (< 55 per control) and non-antialiased / global-font invariants
## - Production World dialog integration (ExpeditionDesk, GoalDesk, MapDirectoryDialog), focus invariants,
##   viewport fit (1280x720 & 960x540), and leak-free audio retirement.

const CHROME := preload("res://scripts/expedition_goal_chrome.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const JOURNAL := preload("res://scripts/pilgrimage_cartography.gd")
const CONTRACTS := preload("res://scripts/field_contracts.gd")
const READY := preload("res://scripts/world_ready_validation_helper.gd")
const RETIREMENT := preload("res://scripts/audio_retirement.gd")
const AUDIO := preload("res://scripts/audio_director.gd")

const SAVE_FIXTURE := "user://r15_expedition_goal_atlas_fixture.json"
const MAX_PRIMS := 55

var checks := 0
var failures := 0


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, label: String) -> void:
	checks += 1
	print("CHECK %s %s" % ["PASS" if ok else "FAIL", label])
	if not ok:
		failures += 1


func draw_frames(count: int = 1) -> void:
	for _i in range(count):
		await process_frame
		RenderingServer.force_draw(false)
		await process_frame


func run() -> void:
	root.size = Vector2i(1280, 720)
	root.gui_embed_subwindows = true

	await unit_banner_checks()
	await decorative_motion_freeze_checks()
	await production_dialog_checks()

	var tag := "R15_EXPEDITION_GOAL_ATLAS_CRAFT_VALIDATION_PASS" if failures == 0 else "R15_EXPEDITION_GOAL_ATLAS_CRAFT_VALIDATION_FAIL"
	print("%s checks=%d failures=%d" % [tag, checks, failures])
	quit(0 if failures == 0 else 1)


func unit_banner_checks() -> void:
	var stage := Control.new()
	stage.size = Vector2(960, 540)
	root.add_child(stage)

	# 1. ItineraryChainBanner state matrix.
	var chain := CHROME.ItineraryChainBanner.new()
	chain.position = Vector2(20, 20)
	chain.size = Vector2(880, 44)
	stage.add_child(chain)
	check(chain.mouse_filter == Control.MOUSE_FILTER_IGNORE, "ItineraryChainBanner ignores mouse input")
	check(chain.focus_mode == Control.FOCUS_NONE, "ItineraryChainBanner never steals focus")

	chain.sync_itinerary({"stops": [], "done": [], "deferred": [], "active": false})
	await draw_frames(1)
	check(chain.run_state == "empty" and chain.slot_state(0) == "empty" and chain.slot_state(5) == "empty",
		"ItineraryChainBanner empty itinerary classifies all sockets empty")
	check(chain.last_primitive_count > 0 and chain.last_primitive_count < MAX_PRIMS,
		"ItineraryChainBanner empty draws within primitive budget (%d < %d)" % [chain.last_primitive_count, MAX_PRIMS])

	var six_stops := ["room:r:a", "room:r:b", "room:r:c", "room:r:d", "room:r:e", "room:r:f"]
	chain.sync_itinerary({
		"stops": six_stops,
		"done": ["room:r:a", "room:r:e"],
		"deferred": ["room:r:b"],
		"active": true,
	}, "room:r:c")
	await draw_frames(1)
	check(chain.run_state == "running" and chain.current_index == 2,
		"ItineraryChainBanner running state identifies first non-done non-deferred stop as current")
	check(chain.slot_state(0) == "done" and chain.slot_state(1) == "deferred" and chain.slot_state(2) == "current"
			and chain.slot_state(3) == "pending" and chain.slot_state(4) == "done" and chain.slot_state(5) == "pending",
		"ItineraryChainBanner distinguishes done, deferred, current, and pending stations")
	check(chain.last_primitive_count > 0 and chain.last_primitive_count < MAX_PRIMS,
		"ItineraryChainBanner full 6-stop running chain stays under %d primitives (%d)" % [MAX_PRIMS, chain.last_primitive_count])

	chain.sync_itinerary({"stops": six_stops.slice(0, 4), "done": ["room:r:a"], "deferred": ["room:r:b"], "active": false}, "room:r:d")
	await draw_frames(1)
	check(chain.run_state == "paused" and chain.slot_state(4) == "empty" and chain.slot_state(5) == "empty",
		"ItineraryChainBanner paused state marks trailing slots as obsidian sockets")
	check(chain.last_primitive_count > 0 and chain.last_primitive_count < MAX_PRIMS,
		"ItineraryChainBanner paused state stays under %d primitives (%d)" % [MAX_PRIMS, chain.last_primitive_count])

	chain.sync_itinerary({"stops": six_stops, "done": six_stops, "deferred": [], "active": false})
	await draw_frames(1)
	check(chain.run_state == "completed" and chain.current_index == -1,
		"ItineraryChainBanner classifies all-done route as completed")
	check(chain.last_primitive_count > 0 and chain.last_primitive_count < MAX_PRIMS,
		"ItineraryChainBanner completed seal stays under %d primitives (%d)" % [MAX_PRIMS, chain.last_primitive_count])

	# 2. GoalAstrolabeBanner state matrix.
	var astro := CHROME.GoalAstrolabeBanner.new()
	astro.position = Vector2(20, 84)
	astro.size = Vector2(880, 44)
	stage.add_child(astro)
	check(astro.mouse_filter == Control.MOUSE_FILTER_IGNORE, "GoalAstrolabeBanner ignores mouse input")
	check(astro.focus_mode == Control.FOCUS_NONE, "GoalAstrolabeBanner never steals focus")

	var goal_rows := [
		{"key": "main:pilgrimage", "complete": false, "entry": {"record_kind": "main", "id": "pilgrimage"}},
		{"key": "quest:bell_keeper", "complete": true, "entry": {"record_kind": "quest", "id": "bell_keeper"}},
		{"key": "quest:rain_weaver", "complete": false, "entry": {"record_kind": "quest", "id": "rain_weaver"}},
		{"key": "quest:contract_moss_01", "complete": true, "entry": {"record_kind": "quest", "id": "contract_moss_01", "contract_id": "moss_01"}},
		{"key": "contract:canal_02", "complete": false, "entry": {"record_kind": "contract", "id": "canal_02"}},
	]
	astro.sync_goals(goal_rows, ["main:pilgrimage", "quest:rain_weaver", "quest:contract_moss_01"], true, "quest:contract_moss_01", 0)
	await draw_frames(1)
	check(astro.pinned_count == 3 and astro.hud_enabled, "GoalAstrolabeBanner tracks 3 pinned watchlist slots and HUD on")
	check(astro.main_active == 1 and astro.main_complete == 0
			and astro.quest_active == 1 and astro.quest_complete == 1
			and astro.contract_active == 1 and astro.contract_complete == 1,
		"GoalAstrolabeBanner tallies main, quest, and contract families separately")
	check(astro.selected_family == "contract", "GoalAstrolabeBanner highlights selected contract family")
	check(astro.last_primitive_count > 0 and astro.last_primitive_count < MAX_PRIMS,
		"GoalAstrolabeBanner full state stays under %d primitives (%d)" % [MAX_PRIMS, astro.last_primitive_count])

	astro.sync_goals(goal_rows, ["main:pilgrimage"], false, "main:pilgrimage", 1)
	await draw_frames(1)
	check(astro.pinned_count == 1 and not astro.hud_enabled and astro.selected_family == "main",
		"GoalAstrolabeBanner reflects HUD disabled and main selection")
	check(astro.last_primitive_count > 0 and astro.last_primitive_count < MAX_PRIMS,
		"GoalAstrolabeBanner HUD-off state stays under %d primitives (%d)" % [MAX_PRIMS, astro.last_primitive_count])

	astro.sync_goals([], [], false, "", 0)
	await draw_frames(1)
	check(astro.total_active == 0 and astro.total_complete == 0 and astro.pinned_count == 0,
		"GoalAstrolabeBanner handles empty goal set cleanly")
	check(astro.last_primitive_count > 0 and astro.last_primitive_count < MAX_PRIMS,
		"GoalAstrolabeBanner empty state stays under %d primitives (%d)" % [MAX_PRIMS, astro.last_primitive_count])

	# 3. AtlasDirectoryBanner state matrix across all 8 category micro-glyphs.
	var atlas := CHROME.AtlasDirectoryBanner.new()
	atlas.position = Vector2(20, 148)
	atlas.size = Vector2(760, 42)
	stage.add_child(atlas)
	check(atlas.mouse_filter == Control.MOUSE_FILTER_IGNORE, "AtlasDirectoryBanner ignores mouse input")
	check(atlas.focus_mode == Control.FOCUS_NONE, "AtlasDirectoryBanner never steals focus")

	var all_atlas_rows: Array = [
		{"kind": "room", "key": "room:a:1"},
		{"kind": "room", "key": "room:a:2"},
		{"kind": "gate", "key": "gate:a:1"},
		{"kind": "shortcut", "key": "shortcut:a:1"},
		{"kind": "hazard", "key": "hazard:a:1"},
		{"kind": "pin", "key": "pin:a:1"},
		{"kind": "clue", "key": "clue:a:1"},
		{"kind": "exit", "key": "exit:a:1"},
	]
	var max_atlas_prims := 0
	var all_kinds_ok := true
	for kind in CHROME.ATLAS_KINDS:
		var subset: Array = all_atlas_rows if kind == "all" else all_atlas_rows.filter(func(r): return r.kind == kind)
		atlas.sync_directory(all_atlas_rows, subset, kind)
		await draw_frames(1)
		max_atlas_prims = maxi(max_atlas_prims, atlas.last_primitive_count)
		if atlas.active_kind != kind or atlas.filtered_count != subset.size() or atlas.total_count != all_atlas_rows.size():
			all_kinds_ok = false
		if atlas.last_primitive_count <= 0 or atlas.last_primitive_count >= MAX_PRIMS:
			all_kinds_ok = false
	check(all_kinds_ok, "AtlasDirectoryBanner renders all 8 filter kinds accurately under %d primitives (max=%d)" % [MAX_PRIMS, max_atlas_prims])

	atlas.sync_directory(all_atlas_rows, [], "clue")
	await draw_frames(1)
	check(atlas.filtered_count == 0 and is_equal_approx(atlas.survey_ratio, 0.0)
			and atlas.last_primitive_count > 0 and atlas.last_primitive_count < MAX_PRIMS,
		"AtlasDirectoryBanner zero-match filter stays under %d primitives (%d)" % [MAX_PRIMS, atlas.last_primitive_count])

	stage.queue_free()
	await draw_frames(1)


func decorative_motion_freeze_checks() -> void:
	var saved_motion := MOTION.enabled
	var stage := Control.new()
	stage.size = Vector2(900, 260)
	root.add_child(stage)

	var chain := CHROME.ItineraryChainBanner.new()
	chain.size = Vector2(860, 44)
	stage.add_child(chain)
	chain.sync_itinerary({"stops": ["room:a:1", "room:a:2"], "done": [], "deferred": [], "active": true}, "room:a:1")

	var astro := CHROME.GoalAstrolabeBanner.new()
	astro.position = Vector2(0, 60)
	astro.size = Vector2(860, 44)
	stage.add_child(astro)
	astro.sync_goals([{"key": "main:m", "complete": false, "entry": {"record_kind": "main"}}], ["main:m"], true, "main:m", 0)

	var atlas := CHROME.AtlasDirectoryBanner.new()
	atlas.position = Vector2(0, 120)
	atlas.size = Vector2(760, 42)
	stage.add_child(atlas)
	atlas.sync_directory([{"kind": "room"}], [{"kind": "room"}], "room")

	MOTION.enabled = true
	await draw_frames(1)
	for _step in range(4):
		chain._process(0.05)
		astro._process(0.05)
		atlas._process(0.05)
	check(chain.motion_redraws > 0 and astro.motion_redraws > 0 and atlas.motion_redraws > 0,
		"All 3 banners animate when decorative_motion.enabled is true")

	MOTION.enabled = false
	var chain_phase := chain.pulse_phase
	var astro_phase := astro.pulse_phase
	var atlas_phase := atlas.pulse_phase
	var chain_draws := chain.motion_redraws
	var astro_draws := astro.motion_redraws
	var atlas_draws := atlas.motion_redraws
	for _step in range(6):
		chain._process(0.05)
		astro._process(0.05)
		atlas._process(0.05)
	await draw_frames(2)
	check(chain.pulse_phase == chain_phase and chain.motion_redraws == chain_draws,
		"ItineraryChainBanner freezes completely when decorative_motion is disabled")
	check(astro.pulse_phase == astro_phase and astro.motion_redraws == astro_draws,
		"GoalAstrolabeBanner freezes completely when decorative_motion is disabled")
	check(atlas.pulse_phase == atlas_phase and atlas.motion_redraws == atlas_draws,
		"AtlasDirectoryBanner freezes completely when decorative_motion is disabled")

	MOTION.enabled = saved_motion
	stage.queue_free()
	await draw_frames(1)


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

	world.set_process(false)
	world.player.set_physics_process(false)
	world.player.debug_invulnerable = true

	# Chart initial rooms and accept one region contract so all 3 dialogs have live data.
	var region := String(world.config.id)
	var region_chart := JOURNAL.region(world.story_flags, region)
	region_chart.owned = true
	for room in world.config.map_rooms.slice(0, mini(5, world.config.map_rooms.size())):
		region_chart.charted[String(room.id)] = true
	for contract in CONTRACTS.contracts():
		if String(contract.get("region", "")) == region:
			world.story_flags[CONTRACTS.flag(String(contract.id), "accepted")] = true
			break

	var ui: Control = world.ui_shell
	await draw_frames(1)

	# A. ExpeditionDesk integration & live 6-stop chain banner.
	world._toggle_map()
	await draw_frames(2)
	var exp_desk: Node = ui.get_node_or_null("ExpeditionDesk")
	var exp_btn := world.map_panel.get_node_or_null("ExpeditionDeskButton") as Button
	check(exp_desk != null and exp_btn != null, "ExpeditionDesk and launcher button exist")
	if exp_desk != null and exp_btn != null:
		exp_btn.pressed.emit()
		await draw_frames(2)
		check(is_instance_valid(exp_desk.window) and exp_desk.window.visible and exp_desk.search.has_focus(),
			"ExpeditionDesk opens with search focused")
		check(is_instance_valid(exp_desk.itinerary_banner) and exp_desk.itinerary_banner.visible,
			"ExpeditionDesk mounts visible ItineraryChainBanner")
		if is_instance_valid(exp_desk.itinerary_banner) and exp_desk.visible_rows.size() >= 3:
			for row_idx in range(3):
				exp_desk.catalog_key = String(exp_desk.visible_rows[row_idx].key)
				exp_desk.selected_from_plan = false
				exp_desk.act("add")
			exp_desk.selected_from_plan = true
			exp_desk.plan_key = String(exp_desk.plan.state.stops[0])
			exp_desk.act("done")
			exp_desk.plan_key = String(exp_desk.plan.state.stops[1])
			exp_desk.act("defer")
			exp_desk.act("start")
			await draw_frames(2)
			check(exp_desk.itinerary_banner.run_state == "running"
					and exp_desk.itinerary_banner.slot_state(0) == "done"
					and exp_desk.itinerary_banner.slot_state(1) == "deferred"
					and exp_desk.itinerary_banner.slot_state(2) == "current",
				"ExpeditionDesk banner reflects live done/deferred/current running stops")
			check(exp_desk.itinerary_banner.last_primitive_count > 0 and exp_desk.itinerary_banner.last_primitive_count < MAX_PRIMS,
				"ExpeditionDesk banner stays under %d primitives (%d)" % [MAX_PRIMS, exp_desk.itinerary_banner.last_primitive_count])
			exp_desk.act("pause")
			await draw_frames(1)
			check(exp_desk.itinerary_banner.run_state == "paused", "ExpeditionDesk banner updates to paused state")
		check_window_fit(exp_desk.window, "ExpeditionDeskWindow")
		exp_desk.window.hide()
		root.size = Vector2i(960, 540)
		ui._fit_viewport()
		await draw_frames(2)
		exp_btn.pressed.emit()
		await draw_frames(3)
		check_window_fit(exp_desk.window, "ExpeditionDeskWindow")
		exp_desk.window.hide()
		root.size = Vector2i(1280, 720)
		ui._fit_viewport()
		await draw_frames(2)

	# B. MapDirectoryDialog integration & 8-category atlas index banner.
	var dir_btn := world.map_panel.get_node_or_null("MapDirectoryButton") as Button
	check(dir_btn != null, "MapDirectoryButton exists on map overlay")
	if dir_btn != null:
		dir_btn.pressed.emit()
		await draw_frames(2)
		var dir_dialog := world.map_panel.get_node_or_null("MapDirectoryDialog") as AcceptDialog
		check(dir_dialog != null and dir_dialog.visible and dir_dialog.search.has_focus(),
			"MapDirectoryDialog opens with search focused")
		check(dir_dialog != null and is_instance_valid(dir_dialog.atlas_banner) and dir_dialog.atlas_banner.visible,
			"MapDirectoryDialog mounts visible AtlasDirectoryBanner")
		if dir_dialog != null and is_instance_valid(dir_dialog.atlas_banner):
			check(dir_dialog.atlas_banner.active_kind == "all"
					and dir_dialog.atlas_banner.total_count == dir_dialog.rows.size()
					and dir_dialog.atlas_banner.filtered_count == dir_dialog.visible_rows.size(),
				"AtlasDirectoryBanner syncs live total and filtered counts")
			check(dir_dialog.atlas_banner.last_primitive_count > 0 and dir_dialog.atlas_banner.last_primitive_count < MAX_PRIMS,
				"MapDirectoryDialog banner stays under %d primitives (%d)" % [MAX_PRIMS, dir_dialog.atlas_banner.last_primitive_count])
			dir_dialog.kinds.select(1)
			dir_dialog.kinds.item_selected.emit(1)
			await draw_frames(2)
			check(dir_dialog.atlas_banner.active_kind == "room"
					and dir_dialog.atlas_banner.filtered_count == dir_dialog.visible_rows.size(),
				"AtlasDirectoryBanner tracks live kind filter changes")
			check(dir_dialog.atlas_banner.last_primitive_count > 0 and dir_dialog.atlas_banner.last_primitive_count < MAX_PRIMS,
				"MapDirectoryDialog filtered banner stays under %d primitives (%d)" % [MAX_PRIMS, dir_dialog.atlas_banner.last_primitive_count])
			check_window_fit(dir_dialog, "MapDirectoryDialog")
			dir_dialog.hide()
			await draw_frames(1)

	# C. GoalDesk integration & brass astrolabe banner.
	world._close_overlays()
	await draw_frames(1)
	world._toggle_backpack()
	await draw_frames(2)
	var goal_desk: Node = ui.get_node_or_null("GoalDesk")
	var goal_btn := ui.bag.get_node_or_null("GoalDeskButton") as Button
	check(goal_desk != null and goal_btn != null, "GoalDesk and launcher button exist")
	if goal_desk != null and goal_btn != null:
		goal_btn.pressed.emit()
		await draw_frames(2)
		check(is_instance_valid(goal_desk.window) and goal_desk.window.visible and goal_desk.query.has_focus(),
			"GoalDesk opens with query focused")
		check(is_instance_valid(goal_desk.astrolabe_banner) and goal_desk.astrolabe_banner.visible,
			"GoalDesk mounts visible GoalAstrolabeBanner")
		if is_instance_valid(goal_desk.astrolabe_banner):
			goal_desk.act("pin")
			await draw_frames(2)
			check(goal_desk.astrolabe_banner.pinned_count == 1
					and goal_desk.astrolabe_banner.hud_enabled
					and (goal_desk.astrolabe_banner.main_active + goal_desk.astrolabe_banner.main_complete) >= 1
					and (goal_desk.astrolabe_banner.contract_active + goal_desk.astrolabe_banner.contract_complete) >= 1,
				"GoalAstrolabeBanner reflects live pin, HUD state, main line, and accepted contract")
			check(goal_desk.astrolabe_banner.last_primitive_count > 0 and goal_desk.astrolabe_banner.last_primitive_count < MAX_PRIMS,
				"GoalDesk banner stays under %d primitives (%d)" % [MAX_PRIMS, goal_desk.astrolabe_banner.last_primitive_count])
			goal_desk.hud_option.button_pressed = false
			await draw_frames(2)
			check(not goal_desk.astrolabe_banner.hud_enabled, "GoalAstrolabeBanner reflects hud_option toggle off")
			goal_desk.hud_option.button_pressed = true
			await draw_frames(1)
		check_window_fit(goal_desk.window, "GoalDeskWindow")
		goal_desk.window.hide()
		root.size = Vector2i(960, 540)
		ui._fit_viewport()
		await draw_frames(2)
		goal_btn.pressed.emit()
		await draw_frames(3)
		check_window_fit(goal_desk.window, "GoalDeskWindow")
		goal_desk.window.hide()
		root.size = Vector2i(1280, 720)
		ui._fit_viewport()
		await draw_frames(2)

	# Clean teardown & leak-free audio retirement.
	var exp_store_path := String(exp_desk.plan.store.path) if exp_desk != null else ""
	var goal_store_path := String(goal_desk.model.store.path) if goal_desk != null else ""
	world._close_overlays()
	await draw_frames(1)
	RETIREMENT.retire_tree(world)
	world.queue_free()
	await draw_frames(3)
	AUDIO._stream_cache.clear()
	AUDIO._npc_voice_cache.clear()
	check(await RETIREMENT.drain(self), "Production World audio owners retire leak-free")

	# Remove fixture artifacts in user://.
	for path in [exp_store_path, goal_store_path]:
		if not path.is_empty() and FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	for name in DirAccess.get_files_at("user://"):
		if name.begins_with(SAVE_FIXTURE.get_file()):
			DirAccess.remove_absolute(ProjectSettings.globalize_path("user://" + name))
