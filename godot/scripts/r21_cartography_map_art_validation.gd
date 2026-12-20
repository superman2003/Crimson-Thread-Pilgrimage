extends SceneTree
## WP-R21-2 Validation:
##   1. 5 P1 hand-drawn cartography/compass/beacon/marker/pin/route-cue sheets (C-013..C-017):
##      exact dimensions, 8-byte PNG magic, Image.load_png_from_buffer fallback, missing-item
##      caching, and all 32 slices within bounds with non-empty opaque pixels.
##   2. Runtime integration across survey_map_surface.gd, hand_drawn_map_room.gd,
##      cartography_runtime.gd, map_marker_craft.gd, death_recovery_map.gd,
##      map_player_pins.gd, and atlas_route_cue.gd in both hydrated and fallback modes.
##   3. Godot 4.6 in-place horizontal flip (negative width without pos+=size), rotation
##      transform restoration, 6-chapter gentle C-014 tint contrast, DECORATIVE_MOTION
##      freeze, reduced_flash safety, zero extra Control children, zero AA/particles,
##      isolated-sandbox lazy loading safety, and leak-free OpenGL3 --verbose exit.

const CARTOGRAPHY_ART := preload("res://scripts/ui_cartography_art.gd")
const SURFACE := preload("res://scripts/survey_map_surface.gd")
const MAP_ROOM := preload("res://scripts/hand_drawn_map_room.gd")
const SURVEY := preload("res://scripts/cartography_runtime.gd")
const CRAFT := preload("res://scripts/map_marker_craft.gd")
const DEATH_MAP := preload("res://scripts/death_recovery_map.gd")
const PINS := preload("res://scripts/map_player_pins.gd")
const ROUTE_CUE := preload("res://scripts/atlas_route_cue.gd")
const JOURNAL := preload("res://scripts/pilgrimage_cartography.gd")
const ATLAS := preload("res://scripts/world_atlas.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const READY := preload("res://scripts/world_ready_validation_helper.gd")
const AUDIO := preload("res://scripts/audio_director.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")

const SAVE_PATH := "user://r21_cartography_map_art_validation.json"
const CHAPTER_IDS := [
	"demo_ch01_moss_bell_court",
	"demo_ch02_rain_foundry_canal",
	"demo_ch03_saltwhite_archive",
	"demo_ch04_broken_string_greenhouse",
	"demo_ch05_obsidian_pilgrim_road",
	"demo_ch06_silent_crown_core",
]

var checks := 0
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		push_error("R21_2_FAIL: " + label)


func _frames(count: int = 2) -> void:
	for _i in count:
		await process_frame


func _sync_draw(real_gl: bool) -> void:
	await process_frame
	if real_gl:
		RenderingServer.force_draw()
	else:
		await process_frame


func _sample_non_bg(img: Image, bg: Color, x0: int, y0: int, x1: int, y1: int) -> Dictionary:
	var count := 0
	var sum_luma := 0.0
	var red_bias_count := 0
	for y in range(y0, y1):
		for x in range(x0, x1):
			var px := img.get_pixel(x, y)
			var delta := absf(px.r - bg.r) + absf(px.g - bg.g) + absf(px.b - bg.b)
			if delta > 0.04:
				count += 1
				sum_luma += px.r * 0.299 + px.g * 0.587 + px.b * 0.114
				if px.r > px.g + 0.14 and px.r > px.b + 0.14:
					red_bias_count += 1
	return {
		"count": count,
		"avg_luma": (sum_luma / float(count)) if count > 0 else 0.0,
		"red_count": red_bias_count,
	}


func _verify_static_hygiene() -> void:
	var aa_rx := RegEx.new()
	aa_rx.compile("(?m)draw_(?:line|polyline|multiline|arc|circle|rect)\\([^\\n]*,\\s*" + "tr" + "ue\\s*\\)\\s*(?:#.*)?$")
	var particle_rx := RegEx.new()
	particle_rx.compile("\\b(?:GPU|CPU)Particles(?:2D|3D)\\.new\\(\\)")

	var strict_non_aa_files := [
		"res://scripts/ui_cartography_art.gd",
		"res://scripts/hand_drawn_map_room.gd",
		"res://scripts/atlas_route_cue.gd",
	]
	for path in strict_non_aa_files:
		var src := FileAccess.get_file_as_string(path)
		_check(not src.is_empty(), path + " source readable")
		_check(aa_rx.search(src) == null, path + " contains zero antialiased=true draw calls")

	var helper_src := FileAccess.get_file_as_string("res://scripts/ui_cartography_art.gd")
	_check(not helper_src.contains("pre" + "load("), "ui_cartography_art.gd uses zero hard preloads")
	_check(helper_src.contains("PNG_MAGIC") and helper_src.contains("load_png_from_buffer"),
		"ui_cartography_art.gd implements 8-byte PNG magic check and Image.load_png_from_buffer fallback")
	_check(helper_src.contains("_has_imported_ctex") and helper_src.contains("elif ResourceLoader.exists(path):"),
		"ui_cartography_art.gd supports exported .pck builds without raw .png files alongside local .ctex/buffer paths")
	_check(helper_src.contains("tree_exiting.connect(clear_caches, CONNECT_ONE_SHOT)"),
		"ui_cartography_art.gd registers one-shot tree_exiting cache cleanup")

	var all_touched := [
		"res://scripts/ui_cartography_art.gd",
		"res://scripts/survey_map_surface.gd",
		"res://scripts/hand_drawn_map_room.gd",
		"res://scripts/cartography_runtime.gd",
		"res://scripts/map_marker_craft.gd",
		"res://scripts/death_recovery_map.gd",
		"res://scripts/map_player_pins.gd",
		"res://scripts/atlas_route_cue.gd",
	]
	var forbidden_preload := "pre" + "load(\"res://scripts/ui_cartography_art.gd\")"
	for path in all_touched:
		var src := FileAccess.get_file_as_string(path)
		_check(not src.is_empty(), path + " readable")
		_check(particle_rx.search(src) == null, path + " constructs zero particle nodes")
		_check(not src.contains(forbidden_preload), path + " avoids static preload of ui_cartography_art.gd for isolated sandbox contracts")

	var room_src := FileAccess.get_file_as_string("res://scripts/hand_drawn_map_room.gd")
	_check(not room_src.contains("pre" + "load("), "hand_drawn_map_room.gd keeps zero preloads")


func _verify_five_sheets_and_all_32_slices() -> void:
	CARTOGRAPHY_ART.set_fallback_override(false)
	CARTOGRAPHY_ART.clear_caches()

	# Missing path returns null and caches the miss cleanly.
	var missing_path := "res://assets/ui/map/__missing_cartography_probe__.png"
	_check(not CARTOGRAPHY_ART.has_png_magic(missing_path), "has_png_magic rejects nonexistent file cleanly")
	_check(CARTOGRAPHY_ART.load_sheet(missing_path) == null and CARTOGRAPHY_ART._sheet_cache.has(missing_path),
		"load_sheet caches missing path as null without error")

	# Non-PNG file (script file) fails 8-byte PNG magic check and caches null.
	var non_png_path := "res://scripts/ui_cartography_art.gd"
	_check(not CARTOGRAPHY_ART.has_png_magic(non_png_path), "has_png_magic rejects non-PNG text file")
	_check(CARTOGRAPHY_ART.load_sheet(non_png_path) == null, "load_sheet rejects non-PNG file safely")

	# Verify all 5 sheets: PNG magic, exact dimensions, static cache, and buffer fallback decoding.
	for path: String in CARTOGRAPHY_ART.ALL_SHEETS:
		var want: Vector2i = CARTOGRAPHY_ART.EXPECTED_SIZES[path]
		_check(CARTOGRAPHY_ART.has_png_magic(path), path.get_file() + " passes 8-byte PNG magic check")
		var tex := CARTOGRAPHY_ART.load_sheet(path)
		var again := CARTOGRAPHY_ART.load_sheet(path)
		_check(tex != null and tex == again and Vector2i(tex.get_width(), tex.get_height()) == want,
			"%s loads with static cache and exact %dx%d dimensions" % [path.get_file(), want.x, want.y])
		# Verify raw Image.load_png_from_buffer path decodes identical dimensions.
		var raw_bytes := FileAccess.get_file_as_bytes(path)
		var decoded := Image.new()
		_check(decoded.load_png_from_buffer(raw_bytes) == OK and decoded.get_size() == want,
			"%s decodes cleanly via Image.load_png_from_buffer" % path.get_file())

	# Verify all 32 slices across C-013..C-017: bounds + non-empty opaque pixels.
	var slice_groups := [
		[CARTOGRAPHY_ART.SHEET_FRAME_COMPASS, CARTOGRAPHY_ART.FRAME_COMPASS_RECTS],
		[CARTOGRAPHY_ART.SHEET_ROOM_PARCHMENT, CARTOGRAPHY_ART.ROOM_TILE_RECTS],
		[CARTOGRAPHY_ART.SHEET_COMPASS_COCOON, CARTOGRAPHY_ART.BEACON_RECTS],
		[CARTOGRAPHY_ART.SHEET_MARKERS_PINS, CARTOGRAPHY_ART.MARKER_PIN_RECTS],
		[CARTOGRAPHY_ART.SHEET_ROUTE_ARROW_SEAL, CARTOGRAPHY_ART.ROUTE_CUE_RECTS],
	]
	var total_slices := 0
	for group in slice_groups:
		var path := String(group[0])
		var table: Dictionary = group[1]
		var tex := CARTOGRAPHY_ART.load_sheet(path)
		var img := tex.get_image()
		var bounds := Rect2(Vector2.ZERO, Vector2(tex.get_width(), tex.get_height()))
		for key in table:
			total_slices += 1
			var rect: Rect2 = table[key]
			_check(rect.size.x > 0.0 and rect.size.y > 0.0 and bounds.encloses(rect),
				"slice %s:%s fits within sheet bounds" % [path.get_file(), String(key)])
			var opaque_px := 0
			var x0 := int(rect.position.x)
			var y0 := int(rect.position.y)
			var x1 := int(rect.end.x)
			var y1 := int(rect.end.y)
			for y in range(y0, y1):
				for x in range(x0, x1):
					if img.get_pixel(x, y).a > 0.15:
						opaque_px += 1
			_check(opaque_px >= 64,
				"slice %s:%s contains non-empty opaque pixels (%d)" % [path.get_file(), String(key), opaque_px])
			var atlas := CARTOGRAPHY_ART.slice_texture(path, String(key), rect) as AtlasTexture
			_check(atlas != null and atlas.region == rect and atlas.atlas == tex,
				"slice_texture(%s:%s) returns cached AtlasTexture" % [path.get_file(), String(key)])
	_check(total_slices == 32, "validated all 32 slices across 5 cartography sheets (actual=%d)" % total_slices)

	# Verify C-014 repeat tile region and 6-chapter distinct gentle tints.
	var c14_tex := CARTOGRAPHY_ART.room_parchment_sheet()
	var c14_bounds := Rect2(Vector2.ZERO, Vector2(c14_tex.get_width(), c14_tex.get_height()))
	_check(c14_bounds.encloses(CARTOGRAPHY_ART.ROOM_PARCHMENT_REPEAT_RECT),
		"C-014 seamless repeat region fits inside sheet")
	var seen_tints: Dictionary = {}
	for ch_id in CHAPTER_IDS:
		var t_draft := CARTOGRAPHY_ART.chapter_room_tint(ch_id, "draft")
		var t_exp := CARTOGRAPHY_ART.chapter_room_tint(ch_id, "explored")
		var t_hid := CARTOGRAPHY_ART.chapter_room_tint(ch_id, "hidden")
		var t_cur := CARTOGRAPHY_ART.chapter_room_tint(ch_id, "current")
		_check(t_draft.a < t_exp.a and t_exp.a <= 0.45 and t_hid.a <= 0.50 and t_cur.a > 0.70,
			ch_id + " preserves clear draft < explored/hidden < current corner visual hierarchy")
		seen_tints[str(t_exp)] = true
	_check(seen_tints.size() == 6, "all 6 chapters receive distinct C-014 mineral watercolor tints")

	# Verify map_player_pins.gd & death_recovery_map.gd slice helpers in hydrated & fallback modes.
	for kind in ["goal", "warning", "return", ""]:
		for active in [false, true]:
			var ptex := PINS.pin_icon_texture(kind, active) as AtlasTexture
			_check(ptex != null and ptex.atlas == CARTOGRAPHY_ART.markers_pins_sheet(),
				"map_player_pins.pin_icon_texture(%s, active=%s) returns C-016 AtlasTexture" % [kind if not kind.is_empty() else "empty", active])
	var cocoon_tex := DEATH_MAP.cocoon_icon_texture() as AtlasTexture
	_check(cocoon_tex != null and cocoon_tex.atlas == CARTOGRAPHY_ART.compass_cocoon_sheet(),
		"death_recovery_map.cocoon_icon_texture() returns C-015 AtlasTexture")

	CARTOGRAPHY_ART.set_fallback_override(true)
	_check(CARTOGRAPHY_ART.frame_compass_sheet() == null and CARTOGRAPHY_ART.room_parchment_sheet() == null,
		"set_fallback_override(true) forces null sheet returns for fallback verification")
	_check(PINS.pin_icon_texture("goal", false) == null and DEATH_MAP.cocoon_icon_texture() == null,
		"pin and cocoon texture helpers return null cleanly under fallback override")
	CARTOGRAPHY_ART.set_fallback_override(false)


func _verify_components_dual_mode(real_gl: bool, fallback_mode: bool) -> void:
	var tag := "fallback" if fallback_mode else "hydrated"
	CARTOGRAPHY_ART.set_fallback_override(fallback_mode)

	# 1) SurveyMapSurface across all 6 chapters + current room + hidden room + C-013 frame & compass.
	var view := SubViewport.new()
	view.size = Vector2i(960, 500)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var bg_col := SURFACE.PAPER
	var bg := ColorRect.new()
	bg.size = Vector2(960, 500)
	bg.color = bg_col
	view.add_child(bg)

	var surface := SURFACE.new()
	surface.size = Vector2(960, 500)
	surface.region_id = "demo_ch01_moss_bell_court"
	surface.base_rooms = [Rect2(80, 90, 170, 100)]
	surface.charted_rooms = [Rect2(290, 90, 190, 110), Rect2(520, 90, 170, 110), Rect2(290, 240, 190, 110)]
	surface.hidden_rooms = [Rect2(520, 90, 170, 110)]
	surface.current_room_rect = Rect2(290, 240, 190, 110)
	surface.terrain = [PackedVector2Array([Vector2(310, 150), Vector2(460, 150), Vector2(460, 178), Vector2(310, 178)])]
	view.add_child(surface)
	surface.prepare()
	await _sync_draw(real_gl)

	_check(surface.get_child_count() == 0 and surface.mouse_filter == Control.MOUSE_FILTER_IGNORE and surface.focus_mode == Control.FOCUS_NONE,
		"%s SurveyMapSurface keeps 0 child controls, MOUSE_FILTER_IGNORE, and FOCUS_NONE" % tag)
	if real_gl:
		_check(surface.last_frame_art_drawn == (not fallback_mode) and surface.last_compass_art_drawn == (not fallback_mode) and surface.last_tile_art_drawn == (not fallback_mode) and surface.last_current_corners_drawn == (not fallback_mode),
			"%s SurveyMapSurface art-draw flags match mode" % tag)
		var img := view.get_texture().get_image()
		var draft_stats := _sample_non_bg(img, bg_col, 95, 105, 235, 175)
		var explored_stats := _sample_non_bg(img, bg_col, 305, 105, 465, 145)
		var secret_stats := _sample_non_bg(img, bg_col, 535, 105, 675, 185)
		var current_corner := _sample_non_bg(img, bg_col, 290, 240, 315, 265)
		var rose_stats := _sample_non_bg(img, bg_col, 18, 422, 86, 488)
		_check(int(draft_stats["count"]) >= 500 and int(explored_stats["count"]) >= 2000 and int(secret_stats["count"]) >= 2000 and int(current_corner["count"]) >= 120 and int(rose_stats["count"]) >= 120,
			"%s OpenGL3 SurveyMapSurface renders draft, explored, secret, current-room corners, and compass rose" % tag)
		# Verify gentle C-014 blend preserves dark-enough room surface for high contrast against #dfcfb0 cream ink (~0.83 luma).
		_check(float(explored_stats["avg_luma"]) < 0.48,
			"%s explored room interior luminance (%.2f) keeps strong contrast for #dfcfb0 ink/markers" % [tag, float(explored_stats["avg_luma"])])
		if not fallback_mode:
			var top_seal := _sample_non_bg(img, bg_col, 440, 0, 520, 32)
			_check(int(top_seal["count"]) >= 200, "hydrated OpenGL3 renders C-013 top wax-seal pediment on SurveyMapSurface")

	# Exercise all 6 chapters cleanly.
	for ch_id in CHAPTER_IDS:
		surface.region_id = ch_id
		surface.queue_redraw()
		await _sync_draw(real_gl)

	view.queue_free()
	await _frames(2)

	# 2) HandDrawnMapRoom (C-014) coarse, detailed, hidden, current, and draw_ink=false.
	var room_vp := SubViewport.new()
	room_vp.size = Vector2i(200, 140)
	room_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(room_vp)
	var room_bg_col := Color("ede3cc")
	var room_bg := ColorRect.new()
	room_bg.size = Vector2(200, 140)
	room_bg.color = room_bg_col
	room_vp.add_child(room_bg)

	var room := MAP_ROOM.new()
	room.position = Vector2(20, 20)
	room.size = Vector2(160, 100)
	room.region_id = "demo_ch03_saltwhite_archive"
	room.seed_value = 913
	room_vp.add_child(room)

	room.detailed = false
	room.is_current_room = false
	room.room_state = "hatched"
	room.draw_ink = true
	room.queue_redraw()
	await _sync_draw(real_gl)
	if real_gl:
		_check(room.last_parchment_art_drawn == (not fallback_mode), "%s HandDrawnMapRoom coarse art flag matches mode" % tag)
		_check(int(_sample_non_bg(room_vp.get_texture().get_image(), room_bg_col, 16, 16, 184, 124)["count"]) >= 350,
			"%s OpenGL3 HandDrawnMapRoom renders coarse tile cleanly" % tag)

	room.contours = [PackedVector2Array([Vector2(0.1, 0.12), Vector2(0.9, 0.12), Vector2(0.88, 0.88), Vector2(0.12, 0.86)])]
	room.detailed = true
	room.is_current_room = true
	room.room_state = "explored"
	room.queue_redraw()
	await _sync_draw(real_gl)
	if real_gl:
		_check(room.last_parchment_art_drawn == (not fallback_mode), "%s HandDrawnMapRoom detailed art flag matches mode" % tag)
		_check(int(_sample_non_bg(room_vp.get_texture().get_image(), room_bg_col, 16, 16, 184, 124)["count"]) >= 1200,
			"%s OpenGL3 HandDrawnMapRoom renders detailed tile and gilded current corners cleanly" % tag)

	room.draw_ink = false
	room.queue_redraw()
	await _sync_draw(real_gl)
	if real_gl:
		_check(int(_sample_non_bg(room_vp.get_texture().get_image(), room_bg_col, 16, 16, 184, 124)["count"]) == 0,
			"%s OpenGL3 HandDrawnMapRoom draw_ink=false leaves strictly 0 pixels" % tag)

	room_vp.queue_free()
	await _frames(2)

	# 3) AtlasRouteCue (C-017): arrow, node, locked, ability + diagonal rotation + budget < 20.
	var cue_vp := SubViewport.new()
	cue_vp.size = Vector2i(360, 260)
	cue_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(cue_vp)
	var cue_bg_col := Color("162220")
	var cue_bg := ColorRect.new()
	cue_bg.size = Vector2(360, 260)
	cue_bg.color = cue_bg_col
	cue_vp.add_child(cue_bg)

	var cues: Array[Node2D] = []
	var cue_specs := [
		[Vector2(30, 45), Vector2(320, 45), {"open": true, "kind": "open"}, {"open": true, "kind": "open"}],
		[Vector2(30, 105), Vector2(320, 130), {"open": true, "kind": "open"}, {"open": false, "kind": "far_side"}],
		[Vector2(30, 170), Vector2(320, 170), {"open": false, "kind": "far_side"}, {"open": false, "kind": "far_side"}],
		[Vector2(30, 225), Vector2(320, 225), {"open": false, "kind": "ability"}, {"open": false, "kind": "ability"}],
	]
	for spec in cue_specs:
		var cue := ROUTE_CUE.new()
		cue.configure(spec[0], spec[1], spec[2], spec[3])
		cue_vp.add_child(cue)
		cues.append(cue)
		_check(cue.primitive_budget_count() > 0 and cue.primitive_budget_count() < 20,
			"%s AtlasRouteCue keeps primitive_budget_count < 20" % tag)
	_check(cues[2].gate_kind == "locked" and cues[3].gate_kind == "ability",
		"%s AtlasRouteCue distinguishes locked vs ability gate seals" % tag)
	await _sync_draw(real_gl)
	if real_gl:
		var cimg := cue_vp.get_texture().get_image()
		for idx in cues.size():
			_check(cues[idx].last_cue_art_drawn == (not fallback_mode),
				"%s AtlasRouteCue[%d] art flag matches mode" % [tag, idx])
			var mid_y := int(((cue_specs[idx][0] as Vector2).y + (cue_specs[idx][1] as Vector2).y) * 0.5)
			var stats := _sample_non_bg(cimg, cue_bg_col, 90, maxi(0, mid_y - 24), 270, mini(260, mid_y + 24))
			_check(int(stats["count"]) >= 60,
				"%s OpenGL3 AtlasRouteCue[%d] renders visible pixels (%d)" % [tag, idx, int(stats["count"])])

	cue_vp.queue_free()
	await _frames(2)

	# 4) Dedicated OpenGL3 Godot 4.6 in-place horizontal flip check on C-015 compass needle.
	if real_gl and not fallback_mode:
		await _verify_godot46_compass_flip_in_place()


func _verify_godot46_compass_flip_in_place() -> void:
	var flip_vp := SubViewport.new()
	flip_vp.size = Vector2i(128, 128)
	flip_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(flip_vp)
	var bg_col := Color("121b1a")
	var bg := ColorRect.new()
	bg.size = Vector2(128, 128)
	bg.color = bg_col
	flip_vp.add_child(bg)

	var probe := Control.new()
	probe.size = Vector2(128, 128)
	probe.set_meta("flip_west", false)
	probe.draw.connect(func():
		var sheet := CARTOGRAPHY_ART.compass_cocoon_sheet()
		var src: Rect2 = CARTOGRAPHY_ART.BEACON_RECTS["compass"]
		CARTOGRAPHY_ART.draw_centered_slice(probe, sheet, src, Vector2(64.0, 64.0), 80.0, Color.WHITE, bool(probe.get_meta("flip_west")), 0.0)
	)
	flip_vp.add_child(probe)

	probe.set_meta("flip_west", false)
	probe.queue_redraw()
	await _sync_draw(true)
	var east_img := flip_vp.get_texture().get_image()
	var east_left := _sample_non_bg(east_img, bg_col, 24, 52, 64, 76)
	var east_right := _sample_non_bg(east_img, bg_col, 64, 52, 104, 76)
	var east_outside_left := _sample_non_bg(east_img, bg_col, 0, 20, 20, 108)

	probe.set_meta("flip_west", true)
	probe.queue_redraw()
	await _sync_draw(true)
	var west_img := flip_vp.get_texture().get_image()
	var west_left := _sample_non_bg(west_img, bg_col, 24, 52, 64, 76)
	var west_right := _sample_non_bg(west_img, bg_col, 64, 52, 104, 76)
	var west_outside_left := _sample_non_bg(west_img, bg_col, 0, 20, 20, 108)

	_check(int(east_outside_left["count"]) == 0 and int(west_outside_left["count"]) == 0,
		"Godot 4.6 negative-width flip stays strictly in-place centered around (64,64) with zero position shift")
	_check(int(east_right["red_count"]) > int(east_left["red_count"]) and int(west_left["red_count"]) > int(west_right["red_count"]),
		"C-015 compass crimson needle points east for facing=+1 and flips west in-place for facing=-1")

	flip_vp.queue_free()
	await _frames(2)


func _verify_live_world_integration(real_gl: bool) -> void:
	CARTOGRAPHY_ART.set_fallback_override(false)
	var motion_was_enabled := MOTION.enabled
	MOTION.enabled = true

	var scene: Node = load("res://scenes/World.tscn").instantiate()
	scene.world_resume = false
	scene.world_save_path = SAVE_PATH
	root.add_child(scene)
	await READY.wait_for(scene)
	_check(bool(scene.get("initial_region_ready")) and is_instance_valid(scene.get("player")),
		"World.tscn publishes initial region and live player")
	if not bool(scene.get("initial_region_ready")) or not is_instance_valid(scene.get("player")):
		scene.queue_free()
		await _frames(2)
		return
	scene.set_process(false)
	scene.player.set_physics_process(false)
	for enemy in get_nodes_in_group("enemy"):
		enemy.set_physics_process(false)
	scene._close_overlays()

	var region_id := String(scene.config.id)
	var journal := JOURNAL.region(scene.story_flags, region_id)
	journal.owned = true
	JOURNAL.grant_quill(scene.story_flags)
	for room in scene.config.get("map_rooms", []):
		if room is Dictionary:
			journal.charted[String(room.get("id", ""))] = true

	# Enable compass + death cache + all 3 player pin kinds.
	scene.ui_shell.accessibility["navigation_assist"] = true
	scene.currency_count = 80
	scene.last_safe_ground = scene.player.position
	scene.death_recorded = false
	scene._record_death_cache()

	var start_room: Dictionary = PINS.owner(scene.config, scene.player.global_position)
	var start_rect := Rect2(
		float(start_room.layout_rect[0]),
		float(start_room.layout_rect[1]),
		float(start_room.layout_rect[2]),
		float(start_room.layout_rect[3])
	)
	var configs := {region_id: scene.config}
	for idx in PINS.KINDS.size():
		var pin_pt := start_rect.position + Vector2(64.0 + float(idx) * 90.0, start_rect.size.y * 0.5)
		var added := PINS.add(scene.story_flags, configs, region_id, pin_pt, String(PINS.KINDS[idx]))
		if added.ok:
			scene.story_flags[PINS.KEY] = added.records

	scene._toggle_map()
	await _sync_draw(real_gl)

	# Verify DeathRecoveryButton keeps bounded rect and gets C-015 cocoon icon cleanly.
	var rec_btn := scene.map_panel.get_node_or_null(DEATH_MAP.BUTTON) as Button
	_check(rec_btn != null and rec_btn.icon != null and scene.map_panel.get_global_rect().encloses(rec_btn.get_global_rect()),
		"live DeathRecoveryButton attaches C-015 cocoon icon while staying strictly bounded inside map_panel")
	var rec_marker := scene.map_draw_root.get_node_or_null("DeathRecoveryMarker") as Label
	_check(rec_marker != null and String(rec_marker.get_meta("beacon_art_slice", "")) == "cocoon" and bool(rec_marker.get_meta("beacon_art_available", false)),
		"live DeathRecoveryMarker binds C-015 cocoon beacon metadata")

	# Verify SurveySilhouette wiring in cartography_runtime.gd.
	var local_surface := scene.map_draw_root.get_node_or_null("SurveySilhouette") as Control
	_check(local_surface != null and local_surface.region_id == region_id and local_surface.current_room_rect.has_area() and local_surface.get_child_count() == 0,
		"live SurveySilhouette receives region_id and current_room_rect with 0 child controls")
	if real_gl and local_surface != null:
		_check(local_surface.last_frame_art_drawn and local_surface.last_compass_art_drawn and local_surface.last_tile_art_drawn and local_surface.last_current_corners_drawn,
			"live OpenGL3 SurveySilhouette renders C-013 frame/compass and C-014 room/current tiles")

	# Select pin #1 in PinList to verify active highlighted pin rendering in MapMarkerCraftOverlay.
	var pin_list := scene.map_panel.get_node_or_null("PlayerPinToolbar/PinList") as OptionButton
	if pin_list != null and pin_list.item_count > 1:
		pin_list.select(1)
	var view: Control = scene.survey_map_view
	var overlay: Control = view.marker_overlay
	view.sync_marker_craft(scene)
	await _sync_draw(real_gl)

	var summary: Dictionary = overlay.craft_summary()
	_check(overlay.mouse_filter == Control.MOUSE_FILTER_IGNORE and overlay.focus_mode == Control.FOCUS_NONE,
		"live MapMarkerCraftOverlay preserves MOUSE_FILTER_IGNORE and FOCUS_NONE")
	_check(int(summary.selected_pin_id) > 0 and int(summary.pin_count) == 3,
		"live MapMarkerCraftOverlay tracks active selected pin and renders all 3 pin kinds")
	if real_gl:
		_check(bool(summary.compass_art_drawn) and bool(summary.cocoon_art_drawn) and int(summary.badge_art_count) > 0 and int(summary.pin_art_count) == 3,
			"live OpenGL3 MapMarkerCraftOverlay renders C-015 compass/cocoon and C-016 badges/pins")

	# Test real flash_enabled=false accessibility setting, reduced_flash alias, and DECORATIVE_MOTION freeze on live overlay.
	scene.ui_shell.accessibility["flash_enabled"] = true
	scene.ui_shell.accessibility["reduced_flash"] = false
	view._process(1.0 / 60.0)
	await _sync_draw(real_gl)
	_check(not bool(overlay.craft_summary().reduced_flash), "live MapMarkerCraftOverlay disables reduced_flash when flash_enabled=true")
	scene.ui_shell.accessibility["flash_enabled"] = false
	view._process(1.0 / 60.0)
	await _sync_draw(real_gl)
	_check(bool(overlay.craft_summary().reduced_flash), "live MapMarkerCraftOverlay activates reduced_flash when real flash_enabled=false")
	scene.ui_shell.accessibility["flash_enabled"] = true
	scene.ui_shell.accessibility["reduced_flash"] = true
	view._process(1.0 / 60.0)
	await _sync_draw(real_gl)
	_check(bool(overlay.craft_summary().reduced_flash), "live MapMarkerCraftOverlay honors explicit reduced_flash=true alias")
	scene.ui_shell.accessibility["reduced_flash"] = false
	view._process(1.0 / 60.0)
	await _sync_draw(real_gl)
	_check(not bool(overlay.craft_summary().reduced_flash), "live MapMarkerCraftOverlay restores full glow when flash_enabled=true and reduced_flash=false")

	MOTION.enabled = false
	view._process(1.0 / 60.0)
	await _frames(1)
	var frozen_elapsed: float = overlay.elapsed
	var frozen_redraws: int = overlay.active_redraw_count
	for _i in 24:
		view._process(1.0 / 60.0)
		await process_frame
	_check(is_equal_approx(overlay.elapsed, frozen_elapsed) and overlay.active_redraw_count == frozen_redraws,
		"live MapMarkerCraftOverlay freezes cleanly under DECORATIVE_MOTION=false")
	MOTION.enabled = true

	# Test fallback mode live switch on open map with zero errors.
	CARTOGRAPHY_ART.set_fallback_override(true)
	scene._refresh_map_overlay()
	await _sync_draw(real_gl)
	if real_gl:
		var fb_summary: Dictionary = overlay.craft_summary()
		_check(not bool(fb_summary.compass_art_drawn) and not bool(fb_summary.cocoon_art_drawn) and int(fb_summary.badge_art_count) == 0 and int(fb_summary.pin_art_count) == 0,
			"live fallback mode cleanly switches back to procedural medallions with zero errors")
	CARTOGRAPHY_ART.set_fallback_override(false)

	# Switch to World Atlas view and verify multi-region surfaces + AtlasRouteCue rendering.
	scene.world_map_view = true
	scene._refresh_map_overlay()
	await _sync_draw(real_gl)
	var atlas_surface := scene.map_draw_root.get_node_or_null("WorldSilhouette_" + region_id) as Control
	_check(atlas_surface != null and atlas_surface._resolved_region_id() == region_id and atlas_surface.get_child_count() == 0,
		"live WorldAtlas WorldSilhouette resolves chapter tint automatically with 0 child controls")
	var found_cue := false
	for child in scene.map_draw_root.get_children():
		if child is Line2D and String(child.name).begins_with("WorldRoute_"):
			var cue := child.get_node_or_null("DirectionCue") as Node2D
			if cue != null:
				found_cue = true
				if real_gl and child.visible:
					_check(bool(cue.last_cue_art_drawn), "live visible WorldAtlas DirectionCue renders C-017 art")
	_check(found_cue, "live WorldAtlas mounts DirectionCue instances")

	scene._close_overlays()
	await _frames(2)

	# Clean teardown.
	MOTION.enabled = motion_was_enabled
	ATLAS.clear_caches()
	if scene.has_method("_release_region_audio"):
		scene._release_region_audio()
	RETIRE.retire_tree(scene)
	for node in root.get_children():
		if node is AudioStreamPlayer and String(node.name).begins_with("PersistentSfx_"):
			RETIRE.retire_tree(node)
			node.queue_free()
	scene.queue_free()
	await _frames(3)
	AUDIO._stream_cache.clear()
	AUDIO._npc_voice_cache.clear()
	_check(await RETIRE.drain(self), "audio retirement drains cleanly before exit")

	for suffix in ["", ".tmp", ".bak"]:
		var path := SAVE_PATH + String(suffix)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	root.size = Vector2i(1280, 720)
	var real_gl := DisplayServer.get_name() != "headless"

	_verify_static_hygiene()
	_verify_five_sheets_and_all_32_slices()
	await _verify_components_dual_mode(real_gl, false)
	await _verify_components_dual_mode(real_gl, true)
	await _verify_live_world_integration(real_gl)

	# Note: ui_cartography_art.gd connects root.tree_exiting -> clear_caches automatically;
	# verify that connection is live when caches are populated.
	CARTOGRAPHY_ART.set_fallback_override(false)
	CARTOGRAPHY_ART.frame_compass_sheet()
	_check(root.tree_exiting.is_connected(CARTOGRAPHY_ART.clear_caches),
		"root.tree_exiting is connected to CARTOGRAPHY_ART.clear_caches for automatic leak-free exit")

	if failures == 0:
		print("R21_CARTOGRAPHY_MAP_ART_VALIDATION_PASS checks=%d failures=0" % checks)
	else:
		print("R21_CARTOGRAPHY_MAP_ART_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures])
	quit(0 if failures == 0 else 1)
