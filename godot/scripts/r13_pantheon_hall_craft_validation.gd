extends SceneTree
## R13-1 validation: Hall of Statues 3-Tier Altars (`StatueAltarShowcase`),
## Pantheon Binding Setup Plaque (`PantheonBindingPlaque`), and Mid-Rush
## Sanctuary / Stage Banner Theater (`MidRushSanctuaryBackdrop`).
## Validates headless & OpenGL3 rendering, primitive budget (< 70), zero AA lines,
## decorative_motion freeze, 1280x720 viewport fit, focus preservation, and zero leaks.

const CHROME := preload("res://scripts/pantheon_hall_chrome.gd")
const RUSH := preload("res://scripts/boss_rush.gd")
const ARENA := preload("res://scripts/sparring_arena.gd")
const POLICY := preload("res://scripts/sparring_policy.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const READY := preload("res://scripts/world_ready_validation_helper.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")
const AUDIO := preload("res://scripts/audio_director.gd")

const SAVE_PATH := "user://r13_pantheon_hall_craft_validation.json"

var checks := 0
var failures := 0
var shot_dir := ""


class StubRushWorld extends Node:
	var active_overlay := ""
	func _sync_ui_input_lock() -> void:
		pass


class StubRushStage extends Node:
	var boss_actor: Node
	var demo_complete := false


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--screenshot-dir="):
			shot_dir = arg.trim_prefix("--screenshot-dir=").strip_edges()
	call_deferred("run")


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("R13_PANTHEON_FAIL: " + label)
	else:
		print("PASS " + label)


func frames(count: int = 2) -> void:
	for _i in count:
		await process_frame


func flush_draw() -> void:
	await frames(2)
	if DisplayServer.get_name() != "headless":
		RenderingServer.force_draw(false)
		await process_frame


func maybe_capture(filename: String) -> void:
	if shot_dir.is_empty() or DisplayServer.get_name() == "headless":
		return
	DirAccess.make_dir_recursive_absolute(shot_dir)
	RenderingServer.force_draw(false)
	await process_frame
	var img := root.get_texture().get_image()
	if img != null:
		img.save_png(shot_dir.path_join(filename))


func check_draw_budget(ctrl: Control, label: String) -> void:
	var ops := int(ctrl.get("last_draw_primitives"))
	if DisplayServer.get_name() != "headless":
		check(ops > 0 and ops < 70, "%s renders cleanly within primitive budget (%d in 1..69)" % [label, ops])
	else:
		check(ops >= 0 and ops < 70, "%s respects primitive budget ceiling (%d < 70)" % [label, ops])


func wipe_temp_files() -> void:
	for suffix in ["", ".bak", ".tmp", ".bak.pending"]:
		var abs_p := ProjectSettings.globalize_path(SAVE_PATH + suffix)
		if FileAccess.file_exists(SAVE_PATH + suffix) or FileAccess.file_exists(abs_p):
			DirAccess.remove_absolute(abs_p)
	var store := preload("res://scripts/journey_desk_store.gd").new()
	store.configure("sparring", SAVE_PATH)
	if FileAccess.file_exists(store.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(store.path))


func _verify_static_hygiene() -> void:
	for path in [
		"res://scripts/pantheon_hall_chrome.gd",
		"res://scripts/sparring_desk.gd",
		"res://scripts/boss_rush.gd",
	]:
		var src := FileAccess.get_file_as_string(path)
		check(not src.is_empty(), path.get_file() + " source is readable")
		check(not src.contains("GPUParticles2D.new") and not src.contains("CPUParticles2D.new"),
			path.get_file() + " constructs zero particle nodes")
		var bad_aa := false
		for line in src.split("\n"):
			var trimmed := line.strip_edges()
			if trimmed.begins_with("#"):
				continue
			if (trimmed.contains("draw_line(") or trimmed.contains("draw_arc(") or trimmed.contains("draw_polyline(")) and trimmed.contains(", true)"):
				bad_aa = true
		check(not bad_aa, path.get_file() + " avoids GLES3 antialiased=true line/arc batches")


func _verify_sparring_desk_and_pantheon_setup() -> void:
	root.size = Vector2i(1280, 720)
	root.gui_embed_subwindows = true
	var world: Node = load("res://scenes/World.tscn").instantiate()
	world.world_startup_options_enabled = false
	world.world_resume = false
	world.world_save_path = SAVE_PATH
	root.add_child(world)
	current_scene = world
	await READY.wait_for(world)
	world.set_process(false)
	world.player.set_physics_process(false)

	# Unlock all sparring regions, enemies, and bosses in world_state & story_flags.
	var bouts := POLICY.bouts()
	for bout in bouts:
		var reg := String(bout.region)
		world.story_flags["visited_" + reg] = true
		if world.get("world_state") != null and world.world_state.has_method("get_region") and world.world_state.get("data") is Dictionary:
			var regions_dict: Variant = world.world_state.data.get("regions")
			if regions_dict is Dictionary and not (regions_dict as Dictionary).has(reg):
				(regions_dict as Dictionary)[reg] = world.world_state.get_region(reg)
		var src := POLICY.sources(bout)
		for wave in bout.waves:
			for aid in wave:
				if src.actors.has(aid):
					world.story_flags["journal_enemy_" + String(src.actors[aid].kind)] = true

	# Seed 3-tier statue clear flags & Pantheon flags.
	world.story_flags[ARENA.statue_seal_flag("boss_01", "attuned")] = true
	world.story_flags[ARENA.statue_seal_flag("boss_02", "attuned")] = true
	world.story_flags[ARENA.statue_seal_flag("boss_02", "ascended")] = true
	world.story_flags[ARENA.statue_seal_flag("boss_03", "attuned")] = true
	world.story_flags[ARENA.statue_seal_flag("boss_03", "ascended")] = true
	world.story_flags[ARENA.statue_seal_flag("boss_03", "radiant")] = true
	world.story_flags[RUSH.PANTHEON_CLEAR_FLAG] = true
	world.story_flags["pantheon_binding_needle"] = true
	world.story_flags["pantheon_binding_shell"] = true

	# Move player onto a Bell Shrine to open the Build page and SparringDesk.
	for child in LEVEL_HOST.children(world):
		if child is Area2D and String(child.get_meta("kind", "")) == "save_point":
			world.player.global_position = child.global_position
			break
	await frames(3)
	world._toggle_build()
	await frames(3)

	var desk: Node = world.ui_shell.get_node_or_null("SparringDesk")
	var open_btn: Button = world.ui_shell.build_panel.get_node_or_null("SparringButton") as Button
	check(desk != null and open_btn != null, "World mounts SparringDesk and SparringButton")

	# Populate sparring history with complete + incomplete records for stopwatch crest verification.
	desk.history = [
		{"bout": "boss_03", "title": "3区·旧敌复演", "boss": true, "tier": "radiant", "complete": true, "seconds": 42.35, "reason": "通关"},
		{"bout": "boss_03", "title": "3区·旧敌复演", "boss": true, "tier": "attuned", "complete": true, "seconds": 58.9, "reason": "通关"},
		{"bout": "boss_03", "title": "3区·旧敌复演", "boss": true, "tier": "radiant", "complete": false, "seconds": 12.1, "reason": "失败"},
		{"bout": "field_01", "title": "1区·守路轮战", "boss": false, "tier": "attuned", "complete": true, "seconds": 19.72, "reason": "通关"},
	]

	open_btn.pressed.emit()
	await flush_draw()

	var win: AcceptDialog = desk.window
	var showcase: Control = desk.statue_showcase
	check(is_instance_valid(win) and win.visible, "SparringDesk window opens cleanly")
	check(is_instance_valid(showcase) and showcase.name == "StatueAltarShowcase", "SparringDesk mounts StatueAltarShowcase")
	check(showcase.mouse_filter == Control.MOUSE_FILTER_IGNORE and showcase.focus_mode == Control.FOCUS_NONE,
		"StatueAltarShowcase never steals mouse or focus")
	check(is_instance_valid(desk.tier_selector) and desk.tier_selector.name == "StatueTierSelector" and desk.tier_selector.item_count == 3,
		"StatueTierSelector node name and 3 tier items preserved")
	check(is_instance_valid(desk.pantheon_button) and desk.pantheon_button.name == "PantheonButton",
		"PantheonButton node name preserved")

	var screen := Rect2(Vector2.ZERO, Vector2(1280, 720))
	var win_rect := Rect2(Vector2(win.position), Vector2(win.size))
	check(screen.encloses(win_rect), "SparringDesk window fits within 1280x720 viewport (%s)" % [win_rect])
	var win_inside := Rect2(Vector2.ZERO, Vector2(win.size))
	check(win_inside.encloses(win.get_ok_button().get_global_rect()), "SparringDesk OK/Return button stays inside window")

	# Verify empty selection state.
	desk.list.deselect_all()
	desk._selection()
	await flush_draw()
	check(not bool(showcase.get("has_selection")) and desk.tier_selector.disabled,
		"Empty selection puts StatueAltarShowcase into dormant plinth state and disables tier selector")
	check_draw_budget(showcase, "StatueAltarShowcase empty")

	# Verify non-boss field row (`field_01`).
	var field_idx := -1
	var boss_indices := {}
	for i in desk.rows.size():
		var rid := String(desk.rows[i].get("id", ""))
		if rid == "field_01":
			field_idx = i
		elif rid.begins_with("boss_"):
			boss_indices[rid] = i
	check(field_idx >= 0 and boss_indices.size() == 6, "SparringDesk rows expose field_01 and all 6 unlocked boss bouts")

	if field_idx >= 0:
		desk.list.select(field_idx)
		desk._selection()
		await flush_draw()
		check(bool(showcase.get("has_selection")) and not bool(showcase.get("is_boss")) and desk.tier_selector.disabled,
			"Non-boss field_01 configures sparring trophy plinth and locks tier selector")
		check(is_equal_approx(float(showcase.get("best_seconds")), 19.72) and int(showcase.get("clear_count")) == 1,
			"Non-boss field_01 resolves best clear time from history")
		check_draw_budget(showcase, "StatueAltarShowcase field_01")

	# Verify boss rows across all 3 tiers (`attuned` / `ascended` / `radiant`) and chapter themes!
	for bid in ["boss_01", "boss_02", "boss_03", "boss_04", "boss_05", "boss_06"]:
		if not boss_indices.has(bid):
			continue
		desk.list.select(int(boss_indices[bid]))
		for tier_id in ["attuned", "ascended", "radiant"]:
			desk.select_statue_tier(tier_id)
			await flush_draw()
			check(bool(showcase.get("is_boss")) and String(showcase.get("selected_tier")) == tier_id and not desk.tier_selector.disabled,
				"%s selects %s tier cleanly on StatueAltarShowcase" % [bid, tier_id])
			check_draw_budget(showcase, "StatueAltarShowcase %s/%s" % [bid, tier_id])

	# Verify exact seal states & best-time stopwatch on boss_03 (all 3 seals + fastest 42.35s).
	if boss_indices.has("boss_03"):
		desk.list.select(int(boss_indices["boss_03"]))
		desk.select_statue_tier("radiant")
		await flush_draw()
		var seals: Dictionary = showcase.get("tier_seals")
		check(bool(seals.get("attuned", false)) and bool(seals.get("ascended", false)) and bool(seals.get("radiant", false)) and int(showcase.get("seals_earned_count")) == 3,
			"boss_03 lights all 3 Godhome Seal Medallions from story_flags")
		check(is_equal_approx(float(showcase.get("best_seconds")), 42.35) and int(showcase.get("clear_count")) == 2 and CHROME.format_stopwatch(42.35) == "0:42.3",
			"boss_03 stopwatch crest displays fastest completed clear (0:42.3) ignoring failed attempts")
		await maybe_capture("statue_altar_boss_radiant.png")

		# Verify decorative_motion freeze on StatueAltarShowcase radiant shimmer.
		MOTION.enabled = true
		var phase_a := float(showcase.get("motion_phase"))
		var redraws_a := int(showcase.get("_motion_redraws"))
		for _step in 4:
			showcase._process(0.05)
		check(float(showcase.get("motion_phase")) > phase_a and int(showcase.get("_motion_redraws")) > redraws_a,
			"StatueAltarShowcase radiant glow advances when decorative_motion is enabled")
		MOTION.enabled = false
		var frozen_phase := float(showcase.get("motion_phase"))
		var frozen_redraws := int(showcase.get("_motion_redraws"))
		for _step in 4:
			showcase._process(0.05)
		check(is_equal_approx(float(showcase.get("motion_phase")), frozen_phase) and int(showcase.get("_motion_redraws")) == frozen_redraws,
			"StatueAltarShowcase freezes deterministically when decorative_motion is disabled")
		MOTION.enabled = true

	# Verify PantheonBindingPlaque mounted in real boss_rush.gd open_pantheon_setup dialog!
	var setup_dlg: AcceptDialog = RUSH.open_pantheon_setup(world, win)
	await flush_draw()
	check(is_instance_valid(setup_dlg) and setup_dlg.visible and setup_dlg.name == "PantheonSetupDialog",
		"open_pantheon_setup opens PantheonSetupDialog cleanly")
	var dlg_rect := Rect2(Vector2(setup_dlg.position), Vector2(setup_dlg.size))
	check(screen.encloses(dlg_rect), "PantheonSetupDialog fits within 1280x720 viewport (%s)" % [dlg_rect])
	var plaque: Control = setup_dlg.find_child("PantheonBindingPlaque", true, false) as Control
	var badge_summary: Label = setup_dlg.find_child("BadgeSummary", true, false) as Label
	check(plaque != null and badge_summary != null, "PantheonSetupDialog mounts PantheonBindingPlaque and preserves BadgeSummary")
	check(plaque.mouse_filter == Control.MOUSE_FILTER_IGNORE and plaque.focus_mode == Control.FOCUS_NONE,
		"PantheonBindingPlaque never interferes with CheckBox/Button focus")

	var cleared_map: Dictionary = plaque.get("cleared_bindings")
	check(bool(plaque.get("pantheon_cleared")) and not bool(plaque.get("all_bindings_cleared"))
		and bool(cleared_map.get("needle", false)) and bool(cleared_map.get("shell", false))
		and not bool(cleared_map.get("silk", false)) and not bool(cleared_map.get("craft", false)),
		"PantheonBindingPlaque reflects persistent story_flags cleared seals")
	check_draw_budget(plaque, "PantheonBindingPlaque initial")

	var cbs := {}
	for bid in RUSH.BINDING_IDS:
		var cb := setup_dlg.find_child("Bind_" + bid, true, false) as CheckBox
		check(cb != null and cb.focus_mode != Control.FOCUS_NONE, "CheckBox Bind_%s remains present and focusable" % bid)
		cbs[bid] = cb

	# Test 4 binding combinations via real CheckBox toggles.
	var combos := [
		["needle"],
		["needle", "silk"],
		["needle", "shell", "craft"],
		["needle", "shell", "silk", "craft"],
		[],
	]
	for combo in combos:
		for bid in RUSH.BINDING_IDS:
			var cb: CheckBox = cbs[bid]
			cb.button_pressed = combo.has(bid)
		await flush_draw()
		check(plaque.get("active_bindings") == combo, "PantheonBindingPlaque live-syncs CheckBox combination %s" % [combo])
		check_draw_budget(plaque, "PantheonBindingPlaque combo=%d" % combo.size())

	# Test pantheon_all_bindings auric crown state & decorative_motion freeze.
	var all_flags: Dictionary = (world.story_flags as Dictionary).duplicate(true)
	for bid in RUSH.BINDING_IDS:
		all_flags["pantheon_binding_" + bid] = true
	all_flags[RUSH.PANTHEON_ALL_BINDINGS_FLAG] = true
	plaque.configure(all_flags, ["needle", "shell", "silk", "craft"])
	await flush_draw()
	check(bool(plaque.get("all_bindings_cleared")), "PantheonBindingPlaque activates auric central crest on pantheon_all_bindings")
	check_draw_budget(plaque, "PantheonBindingPlaque all_bindings_cleared")
	await maybe_capture("pantheon_binding_plaque.png")

	MOTION.enabled = true
	var p_phase := float(plaque.get("motion_phase"))
	for _s in 4:
		plaque._process(0.05)
	check(float(plaque.get("motion_phase")) > p_phase, "PantheonBindingPlaque animates shackle glow when decorative_motion is enabled")
	MOTION.enabled = false
	var p_frozen := float(plaque.get("motion_phase"))
	for _s in 4:
		plaque._process(0.05)
	check(is_equal_approx(float(plaque.get("motion_phase")), p_frozen), "PantheonBindingPlaque freezes cleanly when decorative_motion is disabled")
	MOTION.enabled = true

	setup_dlg.hide()
	setup_dlg.queue_free()
	world._close_overlays()
	if world.has_method("_release_region_audio"):
		world._release_region_audio()
	await frames(2)
	RETIRE.retire_tree(world)
	world.queue_free()
	current_scene = null
	for node in root.get_children():
		if node is AudioStreamPlayer and String(node.name).begins_with("PersistentSfx_"):
			RETIRE.retire_tree(node)
			node.queue_free()
	await frames(4)


func _verify_mid_rush_sanctuary_and_banner() -> void:
	root.size = Vector2i(1280, 720)
	var continued := [false]
	var shrine := RUSH.MidRushShrineRoom.new()
	shrine.completed_gates = 3
	shrine.total_gates = 6
	shrine.active_bindings = ["needle", "shell", "silk", "craft"]
	shrine.on_continue = func(): continued[0] = true
	root.add_child(shrine)
	await flush_draw()

	var backdrop: Control = shrine.sanctuary_backdrop
	var cont_btn: Button = shrine.find_child("ContinueRushButton", true, false) as Button
	check(shrine.name == "MidRushShrineRoom", "MidRushShrineRoom preserves exact node name")
	check(is_instance_valid(shrine.title_label) and is_instance_valid(shrine.status_label) and cont_btn != null,
		"MidRushShrineRoom keeps title_label, status_label, and ContinueRushButton intact")
	check(is_instance_valid(backdrop) and backdrop.name == "MidRushSanctuaryBackdrop" and backdrop.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"MidRushShrineRoom mounts MidRushSanctuaryBackdrop with MOUSE_FILTER_IGNORE")
	check(int(backdrop.get("completed_gates")) == 3 and int(backdrop.get("total_gates")) == 6,
		"MidRushSanctuaryBackdrop configures 3 conquered / 6 total gates")
	check(cont_btn.is_visible_in_tree() and cont_btn.focus_mode != Control.FOCUS_NONE,
		"ContinueRushButton remains visible and focusable over sanctuary backdrop")
	check_draw_budget(backdrop, "MidRushSanctuaryBackdrop sanctuary")
	await maybe_capture("mid_rush_sanctuary.png")

	# Verify decorative_motion advance + freeze on MidRushSanctuaryBackdrop.
	MOTION.enabled = true
	var m_phase := float(backdrop.get("motion_phase"))
	var m_redraws := int(backdrop.get("_motion_redraws"))
	for _s in 4:
		backdrop._process(0.05)
	await flush_draw()
	check(float(backdrop.get("motion_phase")) > m_phase and int(backdrop.get("_motion_redraws")) > m_redraws,
		"MidRushSanctuaryBackdrop candle/mote motion advances when decorative_motion is enabled")
	MOTION.enabled = false
	var m_frozen_phase := float(backdrop.get("motion_phase"))
	var m_frozen_redraws := int(backdrop.get("_motion_redraws"))
	for _s in 4:
		backdrop._process(0.05)
	await flush_draw()
	check(is_equal_approx(float(backdrop.get("motion_phase")), m_frozen_phase) and int(backdrop.get("_motion_redraws")) == m_frozen_redraws,
		"MidRushSanctuaryBackdrop freezes dust motes and candle halo when decorative_motion is disabled")
	MOTION.enabled = true

	# Verify ContinueRushButton callback fires.
	cont_btn.pressed.emit()
	check(bool(continued[0]), "ContinueRushButton triggers on_continue callback")

	shrine.queue_free()
	await frames(3)

	# Verify MidRushSanctuaryBackdrop in-rush stage banner mode across stages 0..5 & mid-rest.
	var banner := CHROME.MidRushSanctuaryBackdrop.new()
	banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	banner.offset_left = -246
	banner.offset_right = 246
	banner.offset_top = 84
	banner.offset_bottom = 176
	root.add_child(banner)
	for stg in range(6):
		banner.configure_banner(stg, 6, stg == 3, ["needle", "craft"] if stg % 2 == 0 else [])
		await flush_draw()
		check(String(banner.get("mode")) == "banner" and int(banner.get("current_gate")) == stg,
			"Stage banner configures stage %d / 6 cleanly" % (stg + 1))
		check_draw_budget(banner, "MidRushSanctuaryBackdrop banner stage=%d" % stg)
	banner.queue_free()
	await frames(3)

	# Verify default names from _init() and custom caller name preservation across _ready().
	var name_host := Control.new()
	root.add_child(name_host)
	var default_altar := CHROME.StatueAltarShowcase.new()
	var custom_altar := CHROME.StatueAltarShowcase.new()
	custom_altar.name = "CustomAltarChrome"
	var default_plaque := CHROME.PantheonBindingPlaque.new()
	var custom_plaque := CHROME.PantheonBindingPlaque.new()
	custom_plaque.name = "CustomPlaqueChrome"
	var default_backdrop := CHROME.MidRushSanctuaryBackdrop.new()
	var custom_backdrop := CHROME.MidRushSanctuaryBackdrop.new()
	custom_backdrop.name = "StageBannerChrome"
	for ctrl in [default_altar, custom_altar, default_plaque, custom_plaque, default_backdrop, custom_backdrop]:
		name_host.add_child(ctrl)
	await frames(2)
	check(default_altar.name == "StatueAltarShowcase" and custom_altar.name == "CustomAltarChrome",
		"StatueAltarShowcase sets default name in _init() without clobbering custom caller name")
	check(default_plaque.name == "PantheonBindingPlaque" and custom_plaque.name == "CustomPlaqueChrome",
		"PantheonBindingPlaque sets default name in _init() without clobbering custom caller name")
	check(default_backdrop.name == "MidRushSanctuaryBackdrop" and custom_backdrop.name == "StageBannerChrome",
		"MidRushSanctuaryBackdrop sets default name in _init() without clobbering custom caller name")
	name_host.queue_free()
	await frames(2)

	# Verify real BossRush StageBannerChrome node name and mid-rest completed_gates == 3 parity.
	var starter := StubRushWorld.new()
	root.add_child(starter)
	current_scene = starter
	await frames(2)
	var rush := RUSH.new()
	rush.stages = ["s0", "s1", "s2", "s3", "s4", "s5"]
	rush.stage_clear_delay = 0.0
	rush.make_stage = func(_path: String): return StubRushStage.new()
	rush.make_world = func(): return StubRushWorld.new()
	rush.begin(starter, {"bindings": ["needle", "silk"], "mid_rest_enabled": true, "mid_rest_duration": 10.0})
	await flush_draw()

	var rush_banner: Control = rush.stage_banner
	check(is_instance_valid(rush_banner) and rush_banner.name == "StageBannerChrome" and rush.get_node_or_null("StageBannerChrome") == rush_banner,
		"BossRush preserves StageBannerChrome node name in scene tree")
	check(int(rush_banner.get("completed_gates")) == 0 and int(rush_banner.get("current_gate")) == 0 and not bool(rush_banner.get("is_mid_rest")),
		"BossRush stage 1 initializes StageBannerChrome to 0 completed / gate 1 active")

	# Clear gates 1..3 (stages 0, 1, 2) through real BossRush._process() to enter mid-rest.
	for _cleared_idx in range(RUSH.MID_REST_AFTER_STAGE + 1):
		var st: Node = rush.scene
		var boss := Node.new()
		st.boss_actor = boss
		st.add_child(boss)
		for _w in 8:
			await process_frame
			if rush.fighting:
				break
		st.demo_complete = true
		for _w in 8:
			await process_frame
			if rush.scene != st:
				break
	await flush_draw()

	var rest_room := rush.scene as RUSH.MidRushShrineRoom
	check(rush.stage == RUSH.MID_REST_AFTER_STAGE and rush.in_mid_rest and rest_room != null,
		"BossRush enters real MidRushShrineRoom after clearing stage 3 (stage == MID_REST_AFTER_STAGE)")
	var rest_backdrop: Control = rest_room.sanctuary_backdrop if rest_room != null else null
	check(is_instance_valid(rest_backdrop) and int(rest_backdrop.get("completed_gates")) == 3,
		"MidRushShrineRoom sanctuary_backdrop reports 3 completed gates during intermission")
	rush._refresh()
	await flush_draw()
	check(bool(rush_banner.get("is_mid_rest")) and int(rush_banner.get("completed_gates")) == 3 and rest_backdrop != null and int(rush_banner.get("completed_gates")) == int(rest_backdrop.get("completed_gates")),
		"BossRush mid-rest _refresh() keeps StageBannerChrome at 3 conquered gold gates matching sanctuary_backdrop")
	check_draw_budget(rush_banner, "BossRush mid-rest StageBannerChrome")

	# Advance past intermission into stage 4 and confirm gate 4 becomes active with 3 conquered.
	rush.complete_mid_rest()
	await flush_draw()
	check(not rush.in_mid_rest and rush.stage == RUSH.MID_REST_AFTER_STAGE + 1,
		"BossRush complete_mid_rest() advances to stage 4")
	check(not bool(rush_banner.get("is_mid_rest")) and int(rush_banner.get("completed_gates")) == 3 and int(rush_banner.get("current_gate")) == 3,
		"BossRush stage 4 keeps 3 conquered gates and activates gate 4 on StageBannerChrome")

	# Cleanly retire BossRush and its stub scene so OpenGL3 --verbose has zero leaks.
	rush.done = true
	if is_instance_valid(rush.scene):
		var active_scene: Node = rush.scene
		rush.scene = null
		if active_scene.get_parent() != null:
			active_scene.get_parent().remove_child(active_scene)
		active_scene.queue_free()
	if rush.get_parent() != null:
		rush.get_parent().remove_child(rush)
	rush.queue_free()
	current_scene = null
	await frames(3)


func run() -> void:
	AudioServer.set_bus_mute(0, true)
	wipe_temp_files()
	_verify_static_hygiene()
	await _verify_sparring_desk_and_pantheon_setup()
	await _verify_mid_rush_sanctuary_and_banner()

	MOTION.enabled = true
	wipe_temp_files()
	for node in root.get_children():
		if node is AudioStreamPlayer and String(node.name).begins_with("PersistentSfx_"):
			RETIRE.retire_tree(node)
			node.queue_free()
	RETIRE.retire_tree(root)
	AUDIO._stream_cache.clear()
	AUDIO._npc_voice_cache.clear()
	AUDIO._voice_entries.clear()
	AUDIO._voice_last_ms.clear()
	AUDIO._voice_last_ticket.clear()
	AUDIO._explore_owners.clear()
	AUDIO._explore_resume.clear()
	await frames(2)
	check(await RETIRE.drain(self, 3000), "all audio streams and playback retire cleanly with zero leaks")

	if failures > 0:
		push_error("R13_PANTHEON_HALL_CRAFT_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures])
		quit(1)
		return
	print("R13_PANTHEON_HALL_CRAFT_VALIDATION_PASS checks=%d failures=%d" % [checks, failures])
	quit(0)
