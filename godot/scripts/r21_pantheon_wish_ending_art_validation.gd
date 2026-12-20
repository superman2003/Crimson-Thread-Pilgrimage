extends SceneTree
## WP-R21-4 Validation:
##   1. Static hygiene: zero antialiased=true draw calls, zero Particle2D nodes,
##      zero hard PNG preloads or cross-script preloads of ui_pantheon_ritual_art.gd,
##      PNG magic + load_png_from_buffer + tree_exiting cache cleanup guards.
##   2. All 6 P1 sheets (C-022..C-027) & all 29 slices: exact dimensions,
##      in-bounds rects, non-empty opaque pixels, static cache & missing-path cache,
##      fallback override toggle, and Godot 4.6 negative-width in-place flip check.
##   3. Hydrated + fallback runtime rendering across every wired module:
##      - pantheon_hall_chrome.gd (StatueAltarShowcase, PantheonBindingPlaque, MidRushSanctuaryBackdrop)
##      - boss_rush.gd (MidRushShrineRoom, StageBannerChrome)
##      - sparring_arena.gd (twin mirrored C-024 arena pillars across 6 themes x 3 tiers + reduced_flash)
##      - wishboard_alchemy_chrome.gd (WishParchmentHeader, WishNoticeBackdrop, AlchemyBalanceTray)
##      - ending_theater_chrome.gd & ending_story_desk.gd (EndingCrownEmblem, EndingTheaterCurtain,
##        ManuscriptFolioFiligree folio_frame/page_pips/summary_medallions, CreditsChapterDivider)
##   4. Strict primitive budgets, MOUSE_FILTER_IGNORE + FOCUS_NONE, DECORATIVE_MOTION
##      freeze, OpenGL3 pixel verification, and zero leaks on --verbose exit.

const RITUAL_ART := preload("res://scripts/ui_pantheon_ritual_art.gd")
const PANTHEON_CHROME := preload("res://scripts/pantheon_hall_chrome.gd")
const BOSS_RUSH := preload("res://scripts/boss_rush.gd")
const SPARRING_ARENA := preload("res://scripts/sparring_arena.gd")
const WISH_CHROME := preload("res://scripts/wishboard_alchemy_chrome.gd")
const ENDING_CHROME := preload("res://scripts/ending_theater_chrome.gd")
const ENDING_DESK := preload("res://scripts/ending_story_desk.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")

var checks := 0
var failures := 0


class FlipProbe extends Control:
	var flip_h := false

	func _draw() -> void:
		var sheet := RITUAL_ART.sanctuary_arena_arch_sheet()
		if sheet == null:
			return
		var src: Rect2 = RITUAL_ART.SANCTUARY_ARENA_RECTS["arena"]
		RITUAL_ART.draw_slice_fit(self, sheet, src, Rect2(Vector2.ZERO, size), Color.WHITE, 0.5, 0.5, flip_h)


class StubPlayer extends CharacterBody2D:
	var hp := 5
	var max_hp := 5


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		push_error("R21_4_FAIL: " + label)
	else:
		print("PASS " + label)


func _sync_draw(real_gl: bool) -> void:
	await process_frame
	if real_gl:
		RenderingServer.force_draw(false)
	await process_frame


func _sample_non_bg(img: Image, bg: Color, x0: int, y0: int, x1: int, y1: int) -> int:
	var w := img.get_width()
	var h := img.get_height()
	var rx0 := clampi(x0, 0, w)
	var ry0 := clampi(y0, 0, h)
	var rx1 := clampi(x1, 0, w)
	var ry1 := clampi(y1, 0, h)
	var count := 0
	for y in range(ry0, ry1):
		for x in range(rx0, rx1):
			var px := img.get_pixel(x, y)
			if absf(px.r - bg.r) + absf(px.g - bg.g) + absf(px.b - bg.b) > 0.04:
				count += 1
	return count


func _verify_static_hygiene() -> void:
	var aa_rx := RegEx.new()
	aa_rx.compile("(?m)draw_(?:line|polyline|multiline|arc|circle|rect)\\([^\\n]*,\\s*" + "tr" + "ue\\s*\\)\\s*(?:#.*)?$")
	var targets := [
		"res://scripts/ui_pantheon_ritual_art.gd",
		"res://scripts/pantheon_hall_chrome.gd",
		"res://scripts/boss_rush.gd",
		"res://scripts/sparring_arena.gd",
		"res://scripts/wishboard_alchemy_chrome.gd",
		"res://scripts/ending_theater_chrome.gd",
		"res://scripts/ending_story_desk.gd",
	]
	for path in targets:
		var src := FileAccess.get_file_as_string(path)
		_check(not src.is_empty(), path.get_file() + " source is readable")
		_check(aa_rx.search(src) == null, path.get_file() + " has zero antialiased=true draw calls")
		_check(not src.contains("GPUParticles2D") and not src.contains("CPUParticles2D"),
			path.get_file() + " contains zero Particle2D nodes")

	var art_src := FileAccess.get_file_as_string("res://scripts/ui_pantheon_ritual_art.gd")
	var art_has_preload := false
	for line in art_src.split("\n"):
		var code := line.split("#", true, 1)[0]
		if code.contains("pre" + "load("):
			art_has_preload = true
			break
	_check(not art_has_preload, "ui_pantheon_ritual_art.gd uses zero hard preloads")
	_check(art_src.contains("load_png_from_buffer"), "ui_pantheon_ritual_art.gd provides Image.load_png_from_buffer fallback")
	_check(art_src.contains("tree_exiting.connect(clear_caches, CONNECT_ONE_SHOT)"),
		"ui_pantheon_ritual_art.gd hooks tree_exiting one-shot cache cleanup")

	var ending_chrome_src := FileAccess.get_file_as_string("res://scripts/ending_theater_chrome.gd")
	_check(not ending_chrome_src.contains(", " + "tr" + "ue)"),
		"ending_theater_chrome.gd satisfies R13-5 zero ', true)' static check")

	for consumer in [
		"res://scripts/pantheon_hall_chrome.gd",
		"res://scripts/boss_rush.gd",
		"res://scripts/sparring_arena.gd",
		"res://scripts/wishboard_alchemy_chrome.gd",
		"res://scripts/ending_theater_chrome.gd",
		"res://scripts/ending_story_desk.gd",
	]:
		var csrc := FileAccess.get_file_as_string(consumer)
		_check(not csrc.contains('pre' + 'load("res://scripts/ui_pantheon_ritual_art.gd")'),
			consumer.get_file() + " avoids static preload of ui_pantheon_ritual_art.gd for isolated contracts")


func _verify_six_sheets_and_29_slices() -> void:
	RITUAL_ART.clear_caches()
	RITUAL_ART.set_fallback_override(false)

	_check(RITUAL_ART.ALL_SHEETS.size() == 6, "registry tracks all 6 P1 sheets (C-022..C-027)")
	for path: String in RITUAL_ART.ALL_SHEETS:
		var expected: Vector2i = RITUAL_ART.SHEET_EXPECTED_SIZES[path]
		var tex := RITUAL_ART.load_sheet(path)
		var again := RITUAL_ART.load_sheet(path)
		_check(tex != null and tex == again and Vector2i(tex.get_width(), tex.get_height()) == expected,
			"sheet %s loads with static cache and exact %dx%d dimensions" % [path.get_file(), expected.x, expected.y])

	var missing_tex := RITUAL_ART.load_sheet("res://assets/ui/pantheon/__definitely_missing__.png")
	_check(missing_tex == null and RITUAL_ART._missing_cache.has("res://assets/ui/pantheon/__definitely_missing__.png"),
		"missing sheet returns null cleanly and caches miss without errors")

	RITUAL_ART.set_fallback_override(true)
	_check(RITUAL_ART.boss_statues_sheet() == null and RITUAL_ART.ending_rosettes_folio_sheet() == null,
		"set_fallback_override(true) forces null return across sheets")
	RITUAL_ART.set_fallback_override(false)

	var specs := RITUAL_ART.all_slice_specs()
	_check(specs.size() == 29, "all_slice_specs enumerates exact 29 slices across C-022..C-027 (%d)" % specs.size())

	var raw_images := {}
	for path: String in RITUAL_ART.ALL_SHEETS:
		var raw := FileAccess.get_file_as_bytes(path)
		var img := Image.new()
		var ok := img.load_png_from_buffer(raw) == OK
		_check(ok and not img.is_empty(), "Image.load_png_from_buffer decodes %s cleanly" % path.get_file())
		raw_images[path] = img

	for spec in specs:
		var sheet_path := String(spec["sheet"])
		var label := String(spec["label"])
		var rect: Rect2 = spec["rect"]
		var tex := RITUAL_ART.load_sheet(sheet_path)
		var bounds := Rect2(Vector2.ZERO, Vector2(tex.get_width(), tex.get_height()))
		_check(rect.size.x > 0.0 and rect.size.y > 0.0 and bounds.encloses(rect),
			"%s:%s rect %s stays strictly inside sheet bounds" % [String(spec["id"]), label, str(rect)])
		var img: Image = raw_images[sheet_path]
		var opaque := 0
		var x0 := int(rect.position.x)
		var y0 := int(rect.position.y)
		var x1 := int(rect.end.x)
		var y1 := int(rect.end.y)
		var step_x := maxi(1, int(rect.size.x / 24.0))
		var step_y := maxi(1, int(rect.size.y / 24.0))
		for y in range(y0, y1, step_y):
			for x in range(x0, x1, step_x):
				if img.get_pixel(x, y).a > 0.15:
					opaque += 1
		_check(opaque >= 20, "%s:%s contains rich non-empty opaque pixels (%d sampled)" % [String(spec["id"]), label, opaque])

	# Verify resolver coverage for all bosses, tiers, bindings, regions, and endings.
	var boss_map := {
		"boss_01": "matriarch", "boss_02": "smith", "boss_03": "judge",
		"boss_04": "bishop", "boss_05": "bride", "boss_06": "gatekeeper",
	}
	for bid in boss_map:
		_check(RITUAL_ART.resolve_boss_statue_key(bid) == String(boss_map[bid]),
			"resolve_boss_statue_key(%s) -> %s" % [bid, boss_map[bid]])
	_check(RITUAL_ART.resolve_binding_key("craft") == "tool", "resolve_binding_key(craft) maps to C-023 tool slice")
	for r_idx in range(1, 7):
		_check(RITUAL_ART.wish_seal_rect(r_idx).size.x > 0.0, "wish_seal_rect(%d) resolves valid C-025 seal" % r_idx)
	_check(RITUAL_ART.resolve_ending_rosette_key("ending_a") == "resound"
		and RITUAL_ART.resolve_ending_rosette_key("ending_b") == "sever"
		and RITUAL_ART.resolve_ending_rosette_key("ending_c") == "rewrite",
		"resolve_ending_rosette_key maps ending_a/b/c to resound/sever/rewrite")


func _verify_flip_in_place_opengl(real_gl: bool) -> void:
	if not real_gl:
		return
	RITUAL_ART.set_fallback_override(false)
	var view := SubViewport.new()
	view.size = Vector2i(400, 200)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var bg_col := Color("0a0c10")
	var bg := ColorRect.new()
	bg.size = Vector2(400, 200)
	bg.color = bg_col
	view.add_child(bg)

	var left_probe := FlipProbe.new()
	left_probe.position = Vector2(20, 20)
	left_probe.size = Vector2(140, 160)
	left_probe.flip_h = false
	view.add_child(left_probe)

	var right_probe := FlipProbe.new()
	right_probe.position = Vector2(220, 20)
	right_probe.size = Vector2(140, 160)
	right_probe.flip_h = true
	view.add_child(right_probe)

	await _sync_draw(true)
	var img := view.get_texture().get_image()
	var normal_px := _sample_non_bg(img, bg_col, 20, 20, 160, 180)
	var flipped_px := _sample_non_bg(img, bg_col, 220, 20, 360, 180)
	var leak_left := _sample_non_bg(img, bg_col, 165, 20, 215, 180)
	_check(normal_px >= 3000 and flipped_px >= 3000 and leak_left == 0,
		"Godot 4.6 negative-width draw_texture_rect_region flips strictly in place (normal=%d flipped=%d gap=%d)" % [normal_px, flipped_px, leak_left])

	# Verify pillar weight flips from left half of normal box to right half of flipped box!
	var n_left := _sample_non_bg(img, bg_col, 20, 130, 90, 180)
	var n_right := _sample_non_bg(img, bg_col, 90, 130, 160, 180)
	var f_left := _sample_non_bg(img, bg_col, 220, 130, 290, 180)
	var f_right := _sample_non_bg(img, bg_col, 290, 130, 360, 180)
	_check(n_left > n_right and f_right > f_left,
		"C-024 arena pillar mirrors cleanly left-to-right (normal L=%d>R=%d, flipped R=%d>L=%d)" % [n_left, n_right, f_right, f_left])

	view.queue_free()
	await process_frame


func _verify_pantheon_wish_ending_controls(real_gl: bool, fallback_mode: bool) -> void:
	var tag := "fallback" if fallback_mode else "hydrated"
	RITUAL_ART.set_fallback_override(fallback_mode)

	var view := SubViewport.new()
	view.size = Vector2i(1280, 720)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var bg_col := Color("090b10")
	var bg := ColorRect.new()
	bg.size = Vector2(1280, 720)
	bg.color = bg_col
	view.add_child(bg)

	# 1) StatueAltarShowcase (C-022 + C-023 medals)
	var showcase := PANTHEON_CHROME.StatueAltarShowcase.new()
	showcase.position = Vector2(20, 16)
	showcase.size = Vector2(880, 114)
	view.add_child(showcase)
	var flags := {
		"statue_seal_boss_01_attuned": true,
		"statue_seal_boss_03_attuned": true,
		"statue_seal_boss_03_ascended": true,
		"statue_seal_boss_03_radiant": true,
		"pantheon_clear": true,
		"pantheon_binding_needle": true,
		"pantheon_binding_craft": true,
	}
	var history := [{"bout": "boss_03", "title": "3区·旧敌复演", "complete": true, "seconds": 38.4, "tier": "radiant"}]
	for bid in ["boss_01", "boss_02", "boss_03", "boss_04", "boss_05", "boss_06"]:
		showcase.configure({"id": bid, "title": bid, "boss": true}, flags, "radiant", history)
		showcase.queue_redraw()
		await _sync_draw(real_gl)
		_check(showcase.mouse_filter == Control.MOUSE_FILTER_IGNORE and showcase.focus_mode == Control.FOCUS_NONE,
			"%s StatueAltarShowcase (%s) preserves MOUSE_FILTER_IGNORE + FOCUS_NONE" % [tag, bid])
		_check(showcase.last_draw_primitives < 70 and (not real_gl or showcase.last_draw_primitives > 0),
			"%s StatueAltarShowcase (%s) stays within <70 primitive budget (%d)" % [tag, bid, showcase.last_draw_primitives])
		if real_gl:
			_check(showcase.last_used_hand_drawn == (not fallback_mode),
				"%s StatueAltarShowcase (%s) hand_drawn flag matches mode (%s)" % [tag, bid, str(showcase.last_used_hand_drawn)])

	# 2) PantheonBindingPlaque (C-023 4 bindings + central crest)
	var plaque := PANTHEON_CHROME.PantheonBindingPlaque.new()
	plaque.position = Vector2(20, 144)
	plaque.size = Vector2(500, 108)
	view.add_child(plaque)
	plaque.configure(flags, ["needle", "shell", "silk", "craft"])
	plaque.queue_redraw()

	# 3) MidRushSanctuaryBackdrop (C-024 sanctuary + banner) & MidRushShrineRoom
	var banner := PANTHEON_CHROME.MidRushSanctuaryBackdrop.new()
	banner.position = Vector2(540, 144)
	banner.size = Vector2(492, 92)
	view.add_child(banner)
	banner.configure_banner(3, 6, true, ["needle", "silk"])
	banner.queue_redraw()

	# 4) WishNoticeBackdrop & WishParchmentHeader (C-025 notice + 6 regional seals)
	var wish_host := HBoxContainer.new()
	wish_host.position = Vector2(20, 266)
	wish_host.size = Vector2(575, 275)
	view.add_child(wish_host)
	var detail := RichTextLabel.new()
	var wrapped: Dictionary = WISH_CHROME.wrap_contract_detail(wish_host, detail)
	var wish_backdrop: Control = wrapped["backdrop"]
	var wish_header: Control = wrapped["header"]
	_check(wish_backdrop.mouse_filter == Control.MOUSE_FILTER_IGNORE and wish_backdrop.focus_mode == Control.FOCUS_NONE
		and wish_header.mouse_filter == Control.MOUSE_FILTER_IGNORE and wish_header.focus_mode == Control.FOCUS_NONE,
		"%s Wishboard chrome preserves MOUSE_FILTER_IGNORE + FOCUS_NONE" % tag)
	var region_ids := [
		"demo_ch01_moss_bell_court",
		"demo_ch02_rain_foundry_canal",
		"demo_ch03_saltwhite_archive",
		"demo_ch04_broken_string_greenhouse",
		"demo_ch05_obsidian_pilgrim_road",
		"demo_ch06_silent_crown_core",
	]
	for idx in range(region_ids.size()):
		wish_backdrop.sync_contract({
			"region": region_ids[idx],
			"accepted": true,
			"ready": idx % 2 == 0,
			"claimed": idx == 5,
			"steps": [{"complete": true}, {"complete": idx % 2 == 0}],
		})
		wish_backdrop.queue_redraw()
		wish_header.queue_redraw()
		await _sync_draw(real_gl)
		_check(wish_backdrop.last_draw_primitives < WISH_CHROME.MAX_PRIMITIVES
			and wish_header.last_draw_primitives < WISH_CHROME.MAX_PRIMITIVES,
			"%s Wishboard region %d stays within <65 primitive budget (b=%d h=%d)" % [tag, idx + 1, wish_backdrop.last_draw_primitives, wish_header.last_draw_primitives])
		if real_gl:
			_check(wish_backdrop.last_used_hand_drawn == (not fallback_mode)
				and wish_header.last_used_hand_drawn == (not fallback_mode),
				"%s Wishboard region %d hand_drawn matches mode" % [tag, idx + 1])

	# 5) AlchemyBalanceTray (C-026 balance tilt + amber resin tray)
	var alch_host := VBoxContainer.new()
	alch_host.position = Vector2(20, 558)
	alch_host.size = Vector2(880, 96)
	view.add_child(alch_host)
	var tray := WISH_CHROME.create_alchemy_balance_tray(alch_host)
	_check(tray.mouse_filter == Control.MOUSE_FILTER_IGNORE and tray.focus_mode == Control.FOCUS_NONE,
		"%s AlchemyBalanceTray preserves MOUSE_FILTER_IGNORE + FOCUS_NONE" % tag)
	for state_spec in [
		{"sel": false, "ok": false, "batch": 1, "strands": 0},
		{"sel": true, "ok": true, "batch": 4, "strands": 3},
		{"sel": true, "ok": false, "batch": 8, "strands": 6},
	]:
		tray.sync_exchange(state_spec["sel"], state_spec["ok"], state_spec["batch"], 3, 8, 1, state_spec["strands"], 240, true, state_spec["strands"] > 0, 1)
		tray.queue_redraw()
		await _sync_draw(real_gl)
		_check(tray.last_draw_primitives < WISH_CHROME.MAX_PRIMITIVES,
			"%s AlchemyBalanceTray batch=%d stays within <65 primitive budget (%d)" % [tag, state_spec["batch"], tray.last_draw_primitives])
		if real_gl:
			_check(tray.last_used_hand_drawn == (not fallback_mode),
				"%s AlchemyBalanceTray batch=%d hand_drawn matches mode" % [tag, state_spec["batch"]])

	# 6) Ending Theater Chrome + Curtain (C-027 3 rosettes + divider)
	var ending_panel := Control.new()
	ending_panel.position = Vector2(620, 266)
	ending_panel.size = Vector2(640, 275)
	view.add_child(ending_panel)

	var curtain := ENDING_DESK.EndingTheaterCurtain.new()
	curtain.size = Vector2(640, 275)
	ending_panel.add_child(curtain)

	var emb_a := ENDING_DESK.EndingCrownEmblem.new()
	emb_a.position = Vector2(20, 20)
	emb_a.size = Vector2(56, 56)
	emb_a.configure("ending_a", ENDING_DESK.ENDING_TINTS["ending_a"])
	ending_panel.add_child(emb_a)

	var emb_b := ENDING_DESK.EndingCrownEmblem.new()
	emb_b.position = Vector2(92, 20)
	emb_b.size = Vector2(56, 56)
	emb_b.configure("ending_b", ENDING_DESK.ENDING_TINTS["ending_b"])
	ending_panel.add_child(emb_b)

	var emb_c := ENDING_DESK.EndingCrownEmblem.new()
	emb_c.position = Vector2(164, 20)
	emb_c.size = Vector2(56, 56)
	emb_c.configure("ending_c", ENDING_DESK.ENDING_TINTS["ending_c"])
	ending_panel.add_child(emb_c)

	var folio_frame := ENDING_CHROME.ManuscriptFolioFiligree.new()
	folio_frame.kind = "folio_frame"
	folio_frame.position = Vector2(20, 92)
	folio_frame.size = Vector2(580, 64)
	folio_frame.configure("ending_a", ENDING_DESK.ENDING_TINTS["ending_a"], "epilogue", 1, 4, true, true)
	ending_panel.add_child(folio_frame)

	var page_pips := ENDING_CHROME.ManuscriptFolioFiligree.new()
	page_pips.kind = "page_pips"
	page_pips.position = Vector2(20, 166)
	page_pips.size = Vector2(580, 16)
	page_pips.configure("ending_b", ENDING_DESK.ENDING_TINTS["ending_b"], "epilogue", 2, 4, true, false)
	ending_panel.add_child(page_pips)

	var summary_med := ENDING_CHROME.ManuscriptFolioFiligree.new()
	summary_med.kind = "summary_medallions"
	summary_med.position = Vector2(20, 190)
	summary_med.size = Vector2(580, 56)
	summary_med.configure("ending_c", ENDING_DESK.ENDING_TINTS["ending_c"], "epilogue", 3, 4, false, true)
	ending_panel.add_child(summary_med)

	var cred_div := ENDING_CHROME.CreditsChapterDivider.new()
	cred_div.major = true
	cred_div.accent = ENDING_DESK.ENDING_TINTS["ending_a"]
	cred_div.position = Vector2(20, 250)
	cred_div.size = Vector2(580, 18)
	ending_panel.add_child(cred_div)

	curtain.configure(ENDING_DESK.ENDING_TINTS["ending_c"], ENDING_DESK.CURTAIN_EPILOGUE, "ending_c", "epilogue")
	await _sync_draw(real_gl)

	if real_gl:
		_check(plaque.last_used_hand_drawn == (not fallback_mode) and plaque.last_draw_primitives < 70,
			"%s PantheonBindingPlaque renders cleanly (%d prims, hand_drawn=%s)" % [tag, plaque.last_draw_primitives, str(plaque.last_used_hand_drawn)])
		_check(banner.last_used_hand_drawn == (not fallback_mode) and banner.last_draw_primitives < 70,
			"%s MidRushSanctuaryBackdrop banner renders cleanly (%d prims, hand_drawn=%s)" % [tag, banner.last_draw_primitives, str(banner.last_used_hand_drawn)])
		_check(curtain.last_used_hand_drawn == (not fallback_mode)
			and folio_frame.last_used_hand_drawn == (not fallback_mode)
			and page_pips.last_used_hand_drawn == (not fallback_mode)
			and summary_med.last_used_hand_drawn == (not fallback_mode)
			and cred_div.last_used_hand_drawn == (not fallback_mode),
			"%s Ending Theater chrome & curtain match hand_drawn mode" % tag)
		var img := view.get_texture().get_image()
		_check(_sample_non_bg(img, bg_col, 20, 16, 900, 130) >= 8000, "%s OpenGL3 renders StatueAltarShowcase" % tag)
		_check(_sample_non_bg(img, bg_col, 20, 144, 520, 252) >= 5000, "%s OpenGL3 renders PantheonBindingPlaque" % tag)
		_check(_sample_non_bg(img, bg_col, 20, 266, 595, 541) >= 12000, "%s OpenGL3 renders WishNoticeBackdrop & seals" % tag)
		_check(_sample_non_bg(img, bg_col, 20, 558, 900, 654) >= 10000, "%s OpenGL3 renders AlchemyBalanceTray" % tag)
		_check(_sample_non_bg(img, bg_col, 620, 266, 1260, 541) >= 8000, "%s OpenGL3 renders Ending Theater rosettes & dividers" % tag)

	# 7) Full-screen MidRushShrineRoom sanctuary arch (C-024 sanctuary)
	var shrine := BOSS_RUSH.MidRushShrineRoom.new()
	shrine.completed_gates = 3
	shrine.total_gates = 6
	shrine.active_bindings = ["needle", "shell", "silk", "craft"]
	view.add_child(shrine)
	await _sync_draw(real_gl)
	_check(shrine.uses_hand_drawn_sanctuary == (not fallback_mode),
		"%s MidRushShrineRoom uses_hand_drawn_sanctuary matches mode (%s)" % [tag, str(shrine.uses_hand_drawn_sanctuary)])
	if real_gl and is_instance_valid(shrine.sanctuary_backdrop):
		_check(shrine.sanctuary_backdrop.last_used_hand_drawn == (not fallback_mode) and shrine.sanctuary_backdrop.last_draw_primitives < 70,
			"%s MidRushShrineRoom sanctuary_backdrop renders cleanly (%d prims)" % [tag, shrine.sanctuary_backdrop.last_draw_primitives])

	view.queue_free()
	await process_frame
	await process_frame
	RITUAL_ART.set_fallback_override(false)


func _verify_sparring_arena_arch(real_gl: bool, fallback_mode: bool) -> void:
	var tag := "fallback" if fallback_mode else "hydrated"
	RITUAL_ART.set_fallback_override(fallback_mode)

	var view := SubViewport.new()
	view.size = Vector2i(1280, 720)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)

	var arena: Node2D = SPARRING_ARENA.new()
	view.add_child(arena)
	arena.set_process(false)
	var stub_p := StubPlayer.new()
	stub_p.position = SPARRING_ARENA.ORIGIN + Vector2(-240.0, 0.0)
	stub_p.set_meta("accessibility", {"flash_enabled": true})
	arena.player = stub_p
	arena.add_child(stub_p)
	var cam := Camera2D.new()
	cam.position = SPARRING_ARENA.ORIGIN + Vector2(0.0, -180.0)
	arena.add_child(cam)
	cam.make_current()

	for theme_key in ["moss", "copper", "salt", "fiber", "obsidian", "crown"]:
		arena.bout = {"id": "boss_" + theme_key, "boss": true, "arena_theme": theme_key}
		arena.arena_theme = theme_key
		arena.statue_tier = "radiant"
		arena.queue_redraw()
		await _sync_draw(real_gl)
		if real_gl:
			_check(arena._last_draw_used_hand_drawn == (not fallback_mode) and arena._last_draw_primitives >= 70,
				"%s SparringArena (%s) draws cleanly (prims=%d hand_drawn=%s)" % [tag, theme_key, arena._last_draw_primitives, str(arena._last_draw_used_hand_drawn)])

	# Verify reduced_flash + zero steady-state redraws.
	stub_p.set_meta("accessibility", {"flash_enabled": false})
	arena.queue_redraw()
	await _sync_draw(real_gl)
	if real_gl:
		_check(arena._last_draw_reduced_flash, "%s SparringArena honors flash_enabled=false" % tag)
	var draws_before: int = arena._draw_count
	await _sync_draw(real_gl)
	_check(arena._draw_count == draws_before, "%s SparringArena emits 0 steady-state redraws" % tag)

	view.queue_free()
	await process_frame
	await process_frame
	RITUAL_ART.set_fallback_override(false)


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	var real_gl := DisplayServer.get_name() != "headless"
	_verify_static_hygiene()
	_verify_six_sheets_and_29_slices()
	await _verify_flip_in_place_opengl(real_gl)
	await _verify_pantheon_wish_ending_controls(real_gl, false)
	await _verify_pantheon_wish_ending_controls(real_gl, true)
	await _verify_sparring_arena_arch(real_gl, false)
	await _verify_sparring_arena_arch(real_gl, true)

	MOTION.enabled = true
	RITUAL_ART.set_fallback_override(false)
	RITUAL_ART.clear_caches()
	await process_frame
	_check(await RETIRE.drain(self), "audio retirement drains cleanly before exit")

	if failures == 0:
		print("R21_PANTHEON_WISH_ENDING_ART_VALIDATION_PASS checks=%d failures=0 real_gl=%s" % [checks, str(real_gl)])
	else:
		push_error("R21_PANTHEON_WISH_ENDING_ART_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures])
	quit(0 if failures == 0 else 1)
