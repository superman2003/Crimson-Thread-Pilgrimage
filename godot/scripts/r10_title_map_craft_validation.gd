extends SceneTree
## WP-R10-1 validation:
## 1) Silksong-grade Living Sanctuary Title Theater (`title_card.gd`):
##    translucent obsidian Shade veil (< 0.90 alpha over live 2D sanctuary worlds),
##    TitleTheaterBackdrop (radial velvet vignette rings, gothic archway ribs, hanging
##    crimson silk threads, 22 zero-GC 30Hz bell-dust & silk-ember motes),
##    TitleCrestEmblem + TitleDividerRule framing Heading, TitleFocusCursor tracking
##    menu focus without altering container spacing constants, and zero-advancement
##    steady-state freeze when DECORATIVE_MOTION.enabled == false.
## 2) Shakra-style Hand-Inked Parchment Cartography (`survey_map_surface.gd`):
##    uncharted 45-degree clipped architect cross-hatching & dashed draft borders,
##    charted warm vellum wash + drop-shadow relief + double-stroked calligraphic edges +
##    3px architectural corner serif ticks, interior-only thick rock hatches with zero
##    thin-platform perimeter ladders, 8-point compass rose & scale cartouche watermark,
##    and 0 child Control nodes across repeated multi-resolution redraws.

const CARD := preload("res://scripts/title_card.gd")
const SURFACE := preload("res://scripts/survey_map_surface.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const TYPE := preload("res://scripts/ui_type_scale.gd")
const SPACING := preload("res://scripts/ui_spacing_scale.gd")
const JOURNAL := preload("res://scripts/pilgrimage_cartography.gd")
const SURVEY := preload("res://scripts/cartography_runtime.gd")
const READY := preload("res://scripts/world_ready_validation_helper.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")
const AUDIO := preload("res://scripts/audio_director.gd")

const SAVE_PATH := "user://r10_title_map_craft_validation.json"

var checks := 0
var failures := 0

class SanctuaryUiShell extends Control:
	const IVORY := Color("e8d7b8")
	const GOLD := Color("bca07a")
	var hud_card := Control.new()
	var settings := Control.new()
	var modal_shade := ColorRect.new()

	func _ready() -> void:
		theme = Theme.new()
		if ResourceLoader.exists("res://assets/fonts/GlobalTypeface.otf"):
			theme.default_font = load("res://assets/fonts/GlobalTypeface.otf")
		theme.default_font_size = TYPE.TITLE
		modal_shade.visible = false
		settings.visible = false
		add_child(modal_shade)
		add_child(hud_card)
		add_child(settings)

class SanctuaryStage extends Node2D:
	var audio_director := Node.new()
	var bgm_player := Node.new()
	var ui_shell := SanctuaryUiShell.new()
	var settings_panel: Control = ui_shell.settings
	var new_journey_dialog := ConfirmationDialog.new()
	var active_overlay := ""
	var world_initial_error := ""
	var world_slot := 1

	func _ready() -> void:
		add_child(audio_director)
		add_child(bgm_player)
		add_child(new_journey_dialog)
		add_child(ui_shell)

	func _sync_ui_input_lock() -> void:
		pass

	func _toggle_audio_settings() -> void:
		if active_overlay == "settings":
			_close_overlays()
			return
		active_overlay = "settings"
		settings_panel.visible = true

	func _close_overlays() -> void:
		active_overlay = ""
		settings_panel.visible = false

	func get_save_slots() -> Array:
		return [
			{"slot": 1, "exists": true, "valid": true, "region_id": "demo_ch01_moss_bell_court", "completion": 38, "play_seconds": 4120},
			{"slot": 2, "exists": true, "valid": true, "region_id": "demo_ch03_saltwhite_archive", "completion": 64, "play_seconds": 8910},
			{"slot": 3, "exists": false, "valid": true, "region_id": "", "completion": 0, "play_seconds": 0},
		]

class BareHarnessWorld extends Node:
	var audio_director := Node.new()
	var new_journey_dialog := ConfirmationDialog.new()
	var active_overlay := ""

	func _ready() -> void:
		add_child(audio_director)
		add_child(new_journey_dialog)


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("R10_1_FAIL: " + label)


func frames(count: int = 2) -> void:
	for _i in count:
		await process_frame


func force_canvas_draw_if_gl() -> void:
	if DisplayServer.get_name() != "headless":
		RenderingServer.force_draw(false)


func cleanup_temp_saves() -> void:
	for suffix in ["", ".bak", ".tmp", ".bak.pending"]:
		var full := ProjectSettings.globalize_path(SAVE_PATH + suffix)
		if FileAccess.file_exists(SAVE_PATH + suffix) or FileAccess.file_exists(full):
			DirAccess.remove_absolute(full)


func run() -> void:
	AudioServer.set_bus_mute(0, true)
	cleanup_temp_saves()
	var initial_window_size := root.size
	var initial_motion := MOTION.enabled

	await _verify_title_sanctuary_theater()
	await _verify_survey_map_hand_inked_cartography()
	await _verify_live_world_title_and_map_integration()

	MOTION.enabled = initial_motion
	CARD.shown = false
	root.size = initial_window_size
	await frames(3)
	AUDIO._stream_cache.clear()
	AUDIO._npc_voice_cache.clear()
	check(await RETIRE.drain(self), "all audio streams and players retire cleanly with zero leaks")
	cleanup_temp_saves()

	if failures > 0:
		push_error("R10_TITLE_MAP_CRAFT_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures])
		call_deferred("quit", 1)
		return
	print("R10_TITLE_MAP_CRAFT_VALIDATION_PASS checks=%d failures=%d" % [checks, failures])
	call_deferred("quit", 0)


func _verify_title_sanctuary_theater() -> void:
	root.size = Vector2i(1280, 720)
	await frames(2)
	MOTION.enabled = true
	CARD.shown = false

	# Bare non-2D harness fallback keeps Shade alpha == 1.0 for legacy mock contracts.
	var bare_world := BareHarnessWorld.new()
	root.add_child(bare_world)
	await frames(1)
	var bare_card: Node = CARD.open(bare_world, true)
	await frames(1)
	var bare_shade := bare_card.get_node_or_null("Shade") as ColorRect
	check(bare_shade != null and is_equal_approx(bare_shade.color.a, 1.0),
		"non-2D mock harness World keeps opaque Shade fallback so empty clear-color cannot show")
	bare_card.choose("continue")
	await frames(2)
	bare_world.free()
	CARD.shown = false

	# Live 2D Sanctuary stage mounts translucent Shade (< 0.90 alpha) and full theater hierarchy.
	var stage := SanctuaryStage.new()
	root.add_child(stage)
	await frames(2)
	var card: Node = CARD.open(stage, true)
	await frames(2)
	force_canvas_draw_if_gl()

	var shade := card.get_node_or_null("Shade") as ColorRect
	var backdrop := card.get_node_or_null("TitleTheaterBackdrop") as Control
	var focus_cursor := card.get_node_or_null("TitleFocusCursor") as Control
	var crest := card.find_child("TitleCrestEmblem", true, false) as Control
	var heading := card.find_child("Heading", true, false) as Label
	var divider := card.find_child("TitleDividerRule", true, false) as Control
	var column := heading.get_parent() as VBoxContainer if heading != null else null
	var centre := column.get_parent() as CenterContainer if column != null else null

	check(shade != null and shade.mouse_filter == Control.MOUSE_FILTER_STOP and shade.color.a > 0.50 and shade.color.a < 0.90,
		"live 2D sanctuary TitleCard mounts translucent obsidian Shade veil (< 0.90 alpha, actual=%.2f)" % (shade.color.a if shade != null else -1.0))
	check(backdrop != null and backdrop.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"TitleTheaterBackdrop mounts with MOUSE_FILTER_IGNORE")
	check(shade != null and backdrop != null and centre != null and shade.get_index() < backdrop.get_index() and backdrop.get_index() < centre.get_index(),
		"TitleTheaterBackdrop sits directly above Shade and below CenterContainer")
	check(backdrop != null and backdrop.mote_count() == 22 and backdrop.thread_count() == 8,
		"TitleTheaterBackdrop preallocates 22 ambient motes and 8 upper crimson silk threads")
	check(crest != null and crest.mouse_filter == Control.MOUSE_FILTER_IGNORE and crest.custom_minimum_size.x >= 360.0 and crest.custom_minimum_size.y >= 64.0,
		"TitleCrestEmblem mounts with MOUSE_FILTER_IGNORE and >= 360x64 minimum size")
	check(heading != null and heading.text == "绯线巡礼" and heading.get_theme_font_size("font_size") == TYPE.BANNER,
		"Heading preserves exact title text and TYPE.BANNER scale")
	check(divider != null and divider.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"TitleDividerRule mounts below Heading with MOUSE_FILTER_IGNORE")
	check(crest != null and heading != null and divider != null and crest.get_index() < heading.get_index() and heading.get_index() < divider.get_index(),
		"TitleCrestEmblem frames Heading above and TitleDividerRule frames Heading below")
	check(column != null and SPACING.SCALE.has(column.get_theme_constant("separation")),
		"TitleCard main column separation stays strictly on shared spacing scale {8, 10, 12, 16}")

	# Focus tracking across all primary menu buttons without altering spacing.
	check(focus_cursor != null and focus_cursor.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"TitleFocusCursor mounts with MOUSE_FILTER_IGNORE")
	check(card.buttons["continue"].has_focus() and focus_cursor != null and focus_cursor.target_action == "continue",
		"TitleFocusCursor initially frames focused continue button")
	var sep_before := column.get_theme_constant("separation") if column != null else -1
	var all_focus_tracked := true
	for action_key in card.buttons.keys():
		var btn: Button = card.buttons[action_key]
		btn.grab_focus()
		await frames(1)
		force_canvas_draw_if_gl()
		if focus_cursor == null or focus_cursor.target_action != String(action_key) or not focus_cursor.target_rect.is_equal_approx(btn.get_global_rect()):
			all_focus_tracked = false
	check(all_focus_tracked, "TitleFocusCursor tracks focus rectangle accurately across every menu button")

	# Regression: focus moving from primary buttons -> save slots -> utility buttons (and non-button outside control)
	# MUST track slot_buttons & utility_buttons accurately and clear cursor when focus leaves TitleCard buttons.
	var all_slots_tracked: bool = card.slot_buttons.size() == 3
	for slot_key in card.slot_buttons.keys():
		var sbtn: Button = card.slot_buttons[slot_key]
		sbtn.grab_focus()
		await frames(1)
		force_canvas_draw_if_gl()
		if focus_cursor == null or focus_cursor.target_action != "slot_%d" % int(slot_key) or not focus_cursor.target_rect.is_equal_approx(sbtn.get_global_rect()):
			all_slots_tracked = false
	check(all_slots_tracked, "TitleFocusCursor follows focus accurately across all save slot buttons")

	var all_utils_tracked: bool = card.utility_buttons.size() == 3
	for util_key in card.utility_buttons.keys():
		var ubtn: Button = card.utility_buttons[util_key]
		ubtn.grab_focus()
		await frames(1)
		force_canvas_draw_if_gl()
		if focus_cursor == null or focus_cursor.target_action != String(util_key) or not focus_cursor.target_rect.is_equal_approx(ubtn.get_global_rect()):
			all_utils_tracked = false
	check(all_utils_tracked, "TitleFocusCursor follows focus accurately across settings/language/credits utility buttons")

	var foreign_ctrl := Control.new()
	foreign_ctrl.focus_mode = Control.FOCUS_ALL
	foreign_ctrl.size = Vector2(20, 20)
	root.add_child(foreign_ctrl)
	foreign_ctrl.grab_focus()
	await frames(1)
	force_canvas_draw_if_gl()
	check(focus_cursor != null and focus_cursor.target_rect == Rect2(),
		"TitleFocusCursor clears target_rect when focus moves to a non-button control outside TitleCard")
	foreign_ctrl.free()

	check(column != null and column.get_theme_constant("separation") == sep_before,
		"focus transitions never alter container spacing constants")
	card.buttons["continue"].grab_focus()
	await frames(1)

	# Active 30Hz motion advancement when DECORATIVE_MOTION.enabled == true.
	var mote0_before: Vector2 = backdrop.mote_position(0)
	var elapsed_before: float = backdrop.motion_elapsed
	for _tick_i in 12:
		backdrop.step_motion(1.0 / 60.0)
		focus_cursor._process(1.0 / 60.0)
	force_canvas_draw_if_gl()
	check(backdrop.motion_elapsed > elapsed_before and backdrop.motion_step_count >= 5 and not backdrop.mote_position(0).is_equal_approx(mote0_before),
		"TitleTheaterBackdrop advances bell-dust and silk-ember motes at 30Hz when DECORATIVE_MOTION.enabled is true")
	check(focus_cursor.motion_elapsed > 0.0 and focus_cursor.motion_step_count >= 5,
		"TitleFocusCursor advances subtle needle poise at 30Hz when DECORATIVE_MOTION.enabled is true")
	if DisplayServer.get_name() != "headless":
		check(backdrop.draw_pass_count > 0 and crest.draw_pass_count > 0 and focus_cursor.draw_pass_count > 0,
			"OpenGL3 rasterizes custom _draw() passes on backdrop, crest emblem, and focus cursor")

	# Steady-state freeze when DECORATIVE_MOTION.enabled == false (0 motion advancement, 0 active redraws).
	MOTION.enabled = false
	backdrop.step_motion(1.0 / 60.0)
	focus_cursor._process(1.0 / 60.0)
	await frames(1)
	force_canvas_draw_if_gl()

	var frozen_elapsed: float = backdrop.motion_elapsed
	var frozen_steps: int = backdrop.motion_step_count
	var frozen_draws: int = backdrop.draw_pass_count
	var frozen_cursor_elapsed: float = focus_cursor.motion_elapsed
	var frozen_cursor_steps: int = focus_cursor.motion_step_count
	var frozen_cursor_draws: int = focus_cursor.draw_pass_count
	var frozen_motes: Array[Vector2] = []
	for m_i in backdrop.mote_count():
		frozen_motes.append(backdrop.mote_position(m_i))

	for _freeze_frame in 36:
		backdrop.step_motion(1.0 / 60.0)
		focus_cursor._process(1.0 / 60.0)
		await process_frame
	force_canvas_draw_if_gl()

	var motes_stationary := true
	for m_i in backdrop.mote_count():
		if not backdrop.mote_position(m_i).is_equal_approx(frozen_motes[m_i]):
			motes_stationary = false
			break
	check(is_equal_approx(backdrop.motion_elapsed, frozen_elapsed) and backdrop.motion_step_count == frozen_steps and motes_stationary,
		"DECORATIVE_MOTION.enabled=false freezes all 22 title motes with 0 motion advancement across 36 frames")
	check(is_equal_approx(focus_cursor.motion_elapsed, frozen_cursor_elapsed) and focus_cursor.motion_step_count == frozen_cursor_steps,
		"DECORATIVE_MOTION.enabled=false freezes TitleFocusCursor motion clock completely")
	check(backdrop.draw_pass_count == frozen_draws and focus_cursor.draw_pass_count == frozen_cursor_draws,
		"DECORATIVE_MOTION.enabled=false triggers zero steady-state motion redraws")
	MOTION.enabled = true

	# Returning from Settings via SettingsReturnWatcher MUST focus utility_buttons["settings"] AND frame it with TitleFocusCursor.
	card._choose_utility("settings")
	await frames(2)
	check(not is_instance_valid(card) and stage.settings_panel.visible and stage.active_overlay == "settings",
		"opening settings from TitleCard releases card and opens settings panel")
	stage._close_overlays()
	await frames(4)
	force_canvas_draw_if_gl()
	var returned_card: Node = stage.get_node_or_null("TitleCard")
	var returned_cursor := returned_card.get_node_or_null("TitleFocusCursor") as Control if returned_card != null else null
	var returned_settings_btn: Button = returned_card.utility_buttons.get("settings") if returned_card != null else null
	check(returned_card != null and returned_cursor != null and returned_settings_btn != null
		and returned_settings_btn.has_focus()
		and returned_cursor.target_action == "settings"
		and returned_cursor.target_rect.is_equal_approx(returned_settings_btn.get_global_rect()),
		"returning from Settings focuses utility_buttons['settings'] and aligns TitleFocusCursor onto it")

	# Compact 960x600 SubViewport fit check (works identically under headless Dummy and OpenGL3)
	# with crest + divider + 4 buttons + 3 save slots + 3 utilities.
	if returned_card != null:
		returned_card.choose("continue")
	await frames(2)
	check(not paused and not is_instance_valid(returned_card) and stage.get_node_or_null("TitleCard") == null,
		"choosing continue releases paused world and frees TitleCard cleanly")
	stage.queue_free()
	await frames(2)
	CARD.shown = false

	var compact_subview := SubViewport.new()
	compact_subview.size = Vector2i(960, 600)
	root.add_child(compact_subview)
	var compact_stage := SanctuaryStage.new()
	compact_subview.add_child(compact_stage)
	await frames(2)
	var compact_card: Node = CARD.open(compact_stage, true)
	await frames(3)
	force_canvas_draw_if_gl()
	var c_crest := compact_card.find_child("TitleCrestEmblem", true, false) as Control
	var c_heading := compact_card.find_child("Heading", true, false) as Label
	var c_divider := compact_card.find_child("TitleDividerRule", true, false) as Control
	var compact_vp := Rect2(Vector2.ZERO, Vector2(960.0, 600.0))
	var all_inside_compact := c_crest != null and c_heading != null and c_divider != null \
		and compact_vp.encloses(c_crest.get_global_rect()) \
		and compact_vp.encloses(c_heading.get_global_rect()) \
		and compact_vp.encloses(c_divider.get_global_rect())
	for b_val in compact_card.buttons.values():
		var b_ctrl := b_val as Control
		if b_ctrl == null or not compact_vp.encloses(b_ctrl.get_global_rect()):
			all_inside_compact = false
	for s_val in compact_card.slot_buttons.values():
		var s_ctrl := s_val as Control
		if s_ctrl == null or not compact_vp.encloses(s_ctrl.get_global_rect()):
			all_inside_compact = false
	for u_val in compact_card.utility_buttons.values():
		var u_ctrl := u_val as Control
		if u_ctrl == null or not compact_vp.encloses(u_ctrl.get_global_rect()):
			all_inside_compact = false
	check(all_inside_compact, "960x600 TitleCard keeps crest, heading, divider, menu buttons, save slots, and utility buttons inside viewport")
	compact_card.choose("continue")
	await frames(2)
	compact_subview.queue_free()
	await frames(2)
	CARD.shown = false


func _verify_survey_map_hand_inked_cartography() -> void:
	root.size = Vector2i(1280, 720)
	await frames(1)
	var holder := Control.new()
	holder.size = Vector2(1108.0, 504.0)
	root.add_child(holder)

	var surface := SURFACE.new()
	surface.size = Vector2(1108.0, 504.0)
	surface.region_id = "demo_ch01_moss_bell_court"
	holder.add_child(surface)

	# 1) Uncharted draft rooms + partly-explored large room clipping + L-shaped charted union.
	var uncharted_a := Rect2(60.0, 50.0, 140.0, 80.0)
	var partly_full := Rect2(240.0, 50.0, 180.0, 80.0)
	var partly_charted := Rect2(240.0, 50.0, 90.0, 80.0)
	var charted_l1 := Rect2(460.0, 60.0, 120.0, 76.0)
	var charted_l2 := Rect2(580.0, 80.0, 90.0, 56.0)

	surface.base_rooms = [uncharted_a, partly_full]
	surface.charted_rooms = [partly_charted, charted_l1, charted_l2]

	# Thin subpixel/platform strips ONLY first -> must produce ZERO terrain interior hatch strokes (no platform ladders!).
	surface.terrain = [
		PackedVector2Array([Vector2(470, 110), Vector2(540, 110), Vector2(540, 113.5), Vector2(470, 113.5)]),
		PackedVector2Array([Vector2(550, 102), Vector2(610, 102), Vector2(610, 106.5), Vector2(550, 106.5)]),
		PackedVector2Array([Vector2(255, 96), Vector2(315, 96), Vector2(315, 98.2), Vector2(255, 98.2)]),
	]
	surface.prepare()
	await frames(1)
	force_canvas_draw_if_gl()

	check(surface.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"SurveyMapSurface enforces MOUSE_FILTER_IGNORE")
	check(surface.get_child_count() == 0,
		"SurveyMapSurface adds 0 child Control nodes")
	check(surface.draft_hatch_segment_count() > 16,
		"SurveyMapSurface precomputes clipped 45-degree architect cross-hatching for uncharted draft rooms")
	check(surface.draft_dash_segment_count() > 16,
		"SurveyMapSurface precomputes dashed charcoal border strokes for uncharted draft edges")
	check(surface.charted_inner_rim_segment_count() == 10,
		"SurveyMapSurface precomputes warm inner parchment hairline segments (4 for rectangle + 6 for L-shape)")
	check(surface.charted_corner_tick_count() == 10,
		"SurveyMapSurface precomputes 3px architectural corner serif ticks at all 10 exterior charted corners")
	check(surface.terrain_interior_hatch_count() == 0,
		"thin platform cutouts produce 0 hatch/perimeter strokes so platforms never turn into tiny ladders")

	# Verify partly-charted room subtracts charted half from draft cross-hatching.
	var leak_into_charted := false
	var shrunk_charted := partly_charted.grow(-1.0)
	var hatch_buf: PackedVector2Array = surface._draft_hatch_lines
	var h_idx := 0
	while h_idx + 1 < hatch_buf.size():
		var mid := (hatch_buf[h_idx] + hatch_buf[h_idx + 1]) * 0.5
		if shrunk_charted.has_point(mid):
			leak_into_charted = true
			break
		h_idx += 2
	check(not leak_into_charted,
		"draft cross-hatching cleanly subtracts charted subsections of partly-explored rooms")

	# Now add thick carved rock masses and verify strictly interior rock-cut hatches.
	var rock_rect := Rect2(476.0, 74.0, 56.0, 32.0)
	var rock_poly := PackedVector2Array([
		rock_rect.position,
		Vector2(rock_rect.end.x, rock_rect.position.y),
		rock_rect.end,
		Vector2(rock_rect.position.x, rock_rect.end.y),
	])
	surface.terrain.append(rock_poly)
	surface.prepare()
	await frames(1)
	force_canvas_draw_if_gl()

	check(surface.terrain_interior_hatch_count() > 0,
		"thick carved rock cutouts precompute subtle interior rock-cut contour hatch strokes")
	var rock_inner := rock_rect.grow(-1.2)
	var all_rock_hatches_interior := true
	var t_buf: PackedVector2Array = surface._terrain_hatch_lines
	var t_idx := 0
	while t_idx + 1 < t_buf.size():
		if not rock_inner.has_point(t_buf[t_idx]) or not rock_inner.has_point(t_buf[t_idx + 1]):
			all_rock_hatches_interior = false
			break
		t_idx += 2
	check(all_rock_hatches_interior,
		"every rock-cut hatch endpoint stays strictly inset inside the rock mass without touching perimeters")

	# 2) Multi-resolution compass rose & scale cartouche + 35 repeated redraws with 0 child controls.
	for res_case in [
		[Vector2(180.0, 120.0), false],
		[Vector2(240.0, 180.0), true],
		[Vector2(960.0, 540.0), true],
		[Vector2(1108.0, 504.0), true],
		[Vector2(1600.0, 900.0), true],
	]:
		var target_sz: Vector2 = res_case[0]
		var expect_rose: bool = res_case[1]
		surface.size = target_sz
		surface.queue_redraw()
		await frames(1)
		force_canvas_draw_if_gl()
		check(surface.should_draw_compass_rose() == expect_rose,
			"SurveyMapSurface compass rose visibility at %s matches expected=%s" % [target_sz, expect_rose])

	for _redraw_i in 35:
		surface.queue_redraw()
		await process_frame
	force_canvas_draw_if_gl()
	check(surface.get_child_count() == 0,
		"SurveyMapSurface maintains 0 child Control nodes after 35+ redraw frames")
	if DisplayServer.get_name() != "headless":
		check(surface.draw_pass_count >= 5 and surface.last_compass_drawn,
			"OpenGL3 executes SurveyMapSurface._draw() including compass rose and scale cartouche")

	# Stacked sibling deduplication (WorldAtlas mounts 6 regional surfaces on one canvas).
	var second_surface := SURFACE.new()
	second_surface.size = Vector2(1108.0, 504.0)
	second_surface.charted_rooms = [Rect2(700.0, 120.0, 80.0, 50.0)]
	holder.add_child(second_surface)
	second_surface.prepare()
	check(surface.should_draw_compass_rose() and not second_surface.should_draw_compass_rose(),
		"stacked sibling SurveyMapSurface layers draw the compass rose watermark once without over-darkening")

	var empty_surface := SURFACE.new()
	empty_surface.size = Vector2(1108.0, 504.0)
	root.add_child(empty_surface)
	empty_surface.prepare()
	check(not empty_surface.should_draw_compass_rose(),
		"empty SurveyMapSurface suppresses compass rose watermark")

	empty_surface.free()
	holder.free()
	await frames(1)


func _verify_live_world_title_and_map_integration() -> void:
	root.size = Vector2i(1280, 720)
	await frames(1)
	var world: Node = load("res://scenes/World.tscn").instantiate()
	world.world_resume = false
	world.world_save_path = SAVE_PATH
	root.add_child(world)
	await READY.wait_for(world)
	await frames(2)
	world.player.set_physics_process(false)
	for enemy in get_nodes_in_group("enemy"):
		enemy.set_physics_process(false)

	# 1) Mount TitleCard directly over live World.tscn (Node2D sanctuary world).
	CARD.shown = false
	var live_card: Node = CARD.open(world, false)
	await frames(2)
	force_canvas_draw_if_gl()
	var live_shade := live_card.get_node_or_null("Shade") as ColorRect
	check(world is Node2D and live_shade != null and live_shade.color.a < 0.90,
		"TitleCard over real World.tscn uses translucent obsidian Shade veil so live sanctuary glows behind it")
	check(paused and not world.ui_shell.visible and live_card.buttons.keys() == ["continue", "achievements", "quit"],
		"TitleCard over real World.tscn holds world paused and hides gameplay HUD")
	live_card.choose("continue")
	await frames(2)
	check(not paused and world.ui_shell.visible,
		"continuing from TitleCard restores live World.tscn gameplay HUD cleanly")

	# 2) Exercise real local survey map & world atlas cartography rendering.
	var reg_id := String(world.config.id)
	JOURNAL.region(world.story_flags, reg_id).owned = true
	JOURNAL.visit(world.story_flags, reg_id, "entry_bell")
	JOURNAL.grant_quill(world.story_flags)
	JOURNAL.rest(world.story_flags)

	world._toggle_map()
	await frames(2)
	force_canvas_draw_if_gl()
	var local_surface := world.map_draw_root.get_node_or_null("SurveySilhouette") as Control
	check(local_surface != null and local_surface.get_script() == SURFACE,
		"real regional map mounts SurveyMapSurface as SurveySilhouette")
	if local_surface != null:
		check(local_surface.base_rooms.size() > 0 and local_surface.charted_rooms.size() > 0 and local_surface.terrain.size() > 0,
			"live CH01 SurveySilhouette populates uncharted draft rooms, charted rooms, and collision terrain")
		check(local_surface.draft_hatch_segment_count() > 0 and local_surface.charted_corner_tick_count() >= 4 and local_surface.get_child_count() == 0,
			"live CH01 SurveySilhouette precomputes draft hatches + corner ticks with 0 child Controls")
		check(local_surface.should_draw_compass_rose(),
			"live CH01 SurveySilhouette enables cartographer compass rose & scale cartouche")
	check(SURVEY.public_room({"id": "probe"}), "cartography_runtime public_room helper remains active")

	world.world_map_view = true
	world._refresh_map_overlay()
	await frames(2)
	force_canvas_draw_if_gl()
	var atlas_surface := world.map_draw_root.get_node_or_null("WorldSilhouette_" + reg_id) as Control
	check(atlas_surface != null and atlas_surface.get_script() == SURFACE and atlas_surface.get_child_count() == 0 and atlas_surface.charted_corner_tick_count() >= 4,
		"live WorldAtlas WorldSilhouette renders upgraded hand-inked SurveyMapSurface with 0 child Controls")

	world._close_overlays()
	await frames(2)
	RETIRE.retire_tree(world)
	world.queue_free()
	await frames(4)
