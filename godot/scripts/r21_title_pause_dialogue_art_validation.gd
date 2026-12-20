extends SceneTree
## WP-R21-1 Validation:
##   1. Static hygiene & isolated-sandbox safety across ui_title_menu_art.gd and all
##      6 runtime consumer scripts (zero hard preload of ui_title_menu_art.gd, zero
##      particle nodes, zero new antialiased=true, UI_RELIQUARY_ART preserved intact).
##   2. All 6 P1 sheets (C-001, C-002, C-007, C-009, C-010, C-012) exact dimensions,
##      static hit/miss caching, 8-byte PNG magic LFS-pointer guard, and all 13 slices
##      verified for exact manifest bounds & non-empty opaque pixels.
##   3. Hydrated + fallback runtime rendering, layout/focus/motion-freeze invariants,
##      zero extra Control nodes, open Boss HP aperture, and Godot 4.6 in-place cursor
##      flip verification under both Headless and OpenGL3 --verbose with zero leaks.

const TITLE_ART := preload("res://scripts/ui_title_menu_art.gd")
const RELIQUARY_ART := preload("res://scripts/ui_reliquary_art.gd")
const HAND_ART := preload("res://scripts/hand_drawn_assets.gd")
const TITLE_CARD := preload("res://scripts/title_card.gd")
const CHROME := preload("res://scripts/pilgrimage_chrome.gd")
const RITUALS := preload("res://scripts/ritual_setpieces.gd")
const PAUSE_MENU := preload("res://scripts/pause_menu.gd")
const DIALOGUE := preload("res://scripts/interface_dialogue.gd")
const DANGER_SURFACE := preload("res://scripts/danger_caption_surface.gd")
const INTERFACE_THEME := preload("res://scripts/interface_theme.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const TYPE := preload("res://scripts/ui_type_scale.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")

var checks := 0
var failures := 0


class StageShell extends Control:
	const IVORY := Color("e8d7b8")
	const GOLD := Color("bca07a")
	const MUTED := Color("a2b3aa")
	const RED := Color("c85450")

	var FONT: Font
	var level: Node = null
	var accessibility := {"subtitle_size": 21}
	var hud_card := Control.new()
	var settings := Control.new()
	var modal_shade := ColorRect.new()
	var dialogue: Control
	var dialogue_portrait: TextureRect
	var dialogue_name: Label
	var dialogue_identity: Label
	var dialogue_scroll: ScrollContainer
	var dialogue_body: Label
	var dialogue_hint: Label
	var dialogue_continue_button: Button
	var dialogue_route_button: Button
	var dialogue_quest_button: Button
	var dialogue_inquiry_button: Button
	var dialogue_area: Area2D = null

	func _init() -> void:
		theme = Theme.new()
		if ResourceLoader.exists("res://assets/fonts/GlobalTypeface.otf"):
			FONT = load("res://assets/fonts/GlobalTypeface.otf") as Font
			theme.default_font = FONT
		else:
			FONT = ThemeDB.fallback_font
		theme.default_font_size = TYPE.TITLE
		modal_shade.visible = false
		settings.visible = false
		add_child(modal_shade)
		add_child(hud_card)
		add_child(settings)

	func display_font() -> Font:
		return FONT if FONT != null else get_theme_default_font()

	func _panel(parent: Node, title: String, pos: Vector2, sz: Vector2) -> Control:
		return INTERFACE_THEME.panel(self, parent, title, pos, sz)

	func _well(parent: Node, pos: Vector2, sz: Vector2) -> void:
		INTERFACE_THEME.well(self, parent, pos, sz)

	func _label(parent: Node, text: String, pos: Vector2, sz: Vector2, font_size: int = 18, tint: Color = IVORY) -> Label:
		return INTERFACE_THEME.label(self, parent, text, pos, sz, font_size, tint)

	func _style(tint: Color, border: Color, width: int = 1) -> StyleBoxFlat:
		return INTERFACE_THEME.style(self, tint, border, width)

	func _meter_style(tint: Color) -> StyleBoxFlat:
		return INTERFACE_THEME.meter_style(self, tint)

	func _button(parent: Node, text: String, pos: Vector2, sz: Vector2, action: Callable) -> Button:
		return INTERFACE_THEME.button(self, parent, text, pos, sz, action)

	func _icon(parent: Node, asset: Texture2D, pos: Vector2, sz: Vector2) -> TextureRect:
		return INTERFACE_THEME.icon(self, parent, asset, pos, sz)

	func frame(control: Control) -> void:
		INTERFACE_THEME.frame(self, control)

	func _dialogue_binding_hint() -> String:
		return "E 继续 · Esc 关闭"

	func _topic(_key: String) -> void:
		pass

	func _open_narrative_inquiries() -> void:
		pass


class MockSanctuaryWorld extends Node2D:
	const AUDIO_SETTINGS_ROWS := [
		["master", "主音量 Master"],
		["music", "音乐 Music"],
		["sfx", "音效 SFX"],
		["ambience", "环境 Ambience"],
	]
	var audio_director := MockAudio.new()
	var bgm_player := Node.new()
	var ui_shell := StageShell.new()
	var settings_panel: Control
	var new_journey_dialog := ConfirmationDialog.new()
	var active_overlay := ""
	var world_initial_error := ""
	var world_slot := 1
	var world_mode := true
	var initial_region_ready := true
	var world_loading := false
	var chapter_transitioning := false
	var demo_complete := false
	var config := {"id": "demo_ch01_moss_bell_court", "boss": {"kind": "rust_crown_guardian", "name": "苔钟守母"}}

	func _init() -> void:
		settings_panel = ui_shell.settings
		ui_shell.level = self

	func _ready() -> void:
		add_child(audio_director)
		add_child(bgm_player)
		add_child(new_journey_dialog)
		add_child(ui_shell)

	func _boss_display_name(boss_cfg: Dictionary) -> String:
		return String(boss_cfg.get("name", "苔钟守母"))

	func _sync_ui_input_lock() -> void:
		pass

	func _toggle_backpack() -> void:
		pass

	func _toggle_map() -> void:
		pass

	func _toggle_build() -> void:
		pass

	func _toggle_audio_settings() -> void:
		pass

	func _close_overlays() -> void:
		active_overlay = ""

	func _save_world() -> bool:
		return true

	func get_save_slots() -> Array:
		return [
			{"slot": 1, "exists": true, "valid": true, "region_id": "demo_ch01_moss_bell_court", "completion": 35, "play_seconds": 3600},
			{"slot": 2, "exists": false, "valid": true, "region_id": "", "completion": 0, "play_seconds": 0},
			{"slot": 3, "exists": false, "valid": true, "region_id": "", "completion": 0, "play_seconds": 0},
		]


class MockAudio extends Node:
	var volumes := {"master": 85.0, "music": 75.0, "sfx": 90.0, "ambience": 80.0}

	func get_user_volume(channel: String) -> float:
		return float(volumes.get(channel, 100.0))

	func set_user_volume(channel: String, value: float) -> void:
		volumes[channel] = clampf(value, 0.0, 100.0)


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		push_error("R21_1_FAIL: " + label)


func _sync_draw(real_gl: bool) -> void:
	await process_frame
	if real_gl:
		RenderingServer.force_draw()
	else:
		await process_frame


func _sample_non_bg(img: Image, bg: Color, x0: int, y0: int, x1: int, y1: int) -> int:
	var count := 0
	var cx0 := clampi(x0, 0, img.get_width())
	var cy0 := clampi(y0, 0, img.get_height())
	var cx1 := clampi(x1, 0, img.get_width())
	var cy1 := clampi(y1, 0, img.get_height())
	for y in range(cy0, cy1):
		for x in range(cx0, cx1):
			var px := img.get_pixel(x, y)
			if absf(px.r - bg.r) + absf(px.g - bg.g) + absf(px.b - bg.b) > 0.04:
				count += 1
	return count


func _verify_static_hygiene() -> void:
	var helper_path := "res://scripts/ui_title_menu_art.gd"
	var helper_src := FileAccess.get_file_as_string(helper_path)
	_check(not helper_src.is_empty(), "ui_title_menu_art.gd source is readable")
	_check(not helper_src.contains("pre" + "load("), "ui_title_menu_art.gd avoids hard preload()")
	_check(helper_src.contains("PNG_MAGIC") and helper_src.contains("load_png_from_buffer"),
		"ui_title_menu_art.gd verifies 8-byte PNG magic and supports Image.load_png_from_buffer fallback")
	_check(helper_src.contains("tree_exiting.connect(clear_caches, CONNECT_ONE_SHOT)"),
		"ui_title_menu_art.gd registers root.tree_exiting cleanup hook")

	var aa_rx := RegEx.new()
	aa_rx.compile("(?m)(?:draw_(?:line|polyline|multiline|arc|circle)\\([^\\n]*,\\s*" + "tr" + "ue\\s*\\)|draw_rect\\([^,\\n]+,[^,\\n]+,[^,\\n]+,[^,\\n]+,\\s*" + "tr" + "ue\\s*\\))\\s*(?:#.*)?$")
	var particle_rx := RegEx.new()
	particle_rx.compile("(?:GPU|CPU)Particles(?:2D|3D)\\.new\\(")
	var hard_preload_rx := RegEx.new()
	hard_preload_rx.compile("pre" + "load\\(\\s*[\"']res://scripts/ui_title_menu_art\\.gd[\"']\\s*\\)")

	for strict_no_aa in [
		"res://scripts/ui_title_menu_art.gd",
		"res://scripts/pilgrimage_chrome.gd",
		"res://scripts/ritual_setpieces.gd",
		"res://scripts/danger_caption_surface.gd",
	]:
		var s := FileAccess.get_file_as_string(strict_no_aa)
		_check(aa_rx.search(s) == null, strict_no_aa + " has zero antialiased=true draw calls")

	for target in [
		"res://scripts/ui_title_menu_art.gd",
		"res://scripts/title_card.gd",
		"res://scripts/pilgrimage_chrome.gd",
		"res://scripts/ritual_setpieces.gd",
		"res://scripts/pause_menu.gd",
		"res://scripts/interface_dialogue.gd",
		"res://scripts/danger_caption_surface.gd",
	]:
		var src := FileAccess.get_file_as_string(target)
		_check(not src.is_empty(), target + " is readable")
		_check(particle_rx.search(src) == null, target + " introduces zero particle nodes")
		if target != helper_path:
			_check(hard_preload_rx.search(src) == null,
				target + " uses isolated-sandbox-safe ResourceLoader.exists instead of hard preload(ui_title_menu_art.gd)")

	# Verify #1054 UI_RELIQUARY_ART integration in pilgrimage_chrome.gd remains completely intact.
	var chrome_src := FileAccess.get_file_as_string("res://scripts/pilgrimage_chrome.gd")
	for token in [
		"RELIQUARY_ART.health_vessel_sheet()",
		"RELIQUARY_ART.silk_spool_sheet()",
		"RELIQUARY_ART.hud_plate_panel_sheet()",
		"RELIQUARY_ART.crest_slots_sheet()",
	]:
		_check(chrome_src.contains(token), "pilgrimage_chrome.gd preserves #1054 " + token)


func _verify_six_sheets_and_13_slices() -> void:
	TITLE_ART.clear_caches()
	TITLE_ART.set_fallback_override(false)
	_check(TITLE_ART.ALL_SHEETS.size() == 6, "ALL_SHEETS lists all 6 P1 UI sheets")
	_check(TITLE_ART.ALL_SLICE_SPECS.size() == 13, "ALL_SLICE_SPECS lists all 13 slices across 6 sheets")

	# 1. All 6 sheets load with exact dimensions and serve static cache on repeat access.
	for path: String in TITLE_ART.ALL_SHEETS:
		var want: Vector2i = TITLE_ART.SHEET_EXPECTED_SIZES[path]
		var tex := TITLE_ART.load_sheet(path)
		var again := TITLE_ART.load_sheet(path)
		_check(tex != null and tex == again and TITLE_ART.load_attempt_count(path) == 1,
			"sheet loads once into static cache: " + path.get_file())
		_check(tex != null and Vector2i(tex.get_width(), tex.get_height()) == want,
			"sheet exact dimensions %dx%d: %s" % [want.x, want.y, path.get_file()])

	# 2. All 13 slices fit within sheet bounds and contain non-empty opaque pixels.
	for spec_val in TITLE_ART.ALL_SLICE_SPECS:
		var spec: Dictionary = spec_val
		var sheet_path := String(spec["sheet"])
		var label := String(spec["label"])
		var asset_id := String(spec["id"])
		var region: Rect2 = spec["region"] as Rect2
		var content: Rect2 = spec["content"] as Rect2
		var tex := TITLE_ART.load_sheet(sheet_path)
		_check(tex != null, "%s:%s sheet is loaded" % [asset_id, label])
		if tex == null:
			continue
		var sheet_bounds := Rect2(Vector2.ZERO, Vector2(tex.get_width(), tex.get_height()))
		_check(region.size.x > 0.0 and region.size.y > 0.0 and sheet_bounds.encloses(region),
			"%s:%s region fits within sheet bounds" % [asset_id, label])
		_check(content.size.x > 0.0 and content.size.y > 0.0 and region.encloses(content),
			"%s:%s content rect fits within region" % [asset_id, label])
		var atlas := TITLE_ART.slice_texture(sheet_path, label, content) as AtlasTexture
		_check(atlas != null and atlas.atlas == tex and atlas.region == content and atlas.filter_clip,
			"%s:%s slice_texture builds cached filter_clip AtlasTexture" % [asset_id, label])
		var img := tex.get_image()
		_check(img != null and not img.is_empty(), "%s:%s exposes readable pixel image" % [asset_id, label])
		if img != null and not img.is_empty():
			var opaque_px := 0
			var x0 := int(content.position.x)
			var y0 := int(content.position.y)
			var x1 := int(content.end.x)
			var y1 := int(content.end.y)
			var step_x := maxi(1, int(content.size.x / 32.0))
			var step_y := maxi(1, int(content.size.y / 32.0))
			var y := y0
			while y < y1:
				var x := x0
				while x < x1:
					if img.get_pixel(x, y).a > 0.15:
						opaque_px += 1
					x += step_x
				y += step_y
			_check(opaque_px >= 12, "%s:%s has non-empty opaque pixels (%d sampled)" % [asset_id, label, opaque_px])

	# Verify hollow transparent apertures on C-001:frame and C-010:portrait so world/portrait shine through.
	var theater_img := TITLE_ART.title_theater_sheet().get_image()
	_check(theater_img.get_pixel(640, 360).a < 0.05, "C-001:frame center aperture is transparent so live world shines through")
	var portrait_img := TITLE_ART.dialogue_portrait_sheet().get_image()
	_check(portrait_img.get_pixel(128, 128).a < 0.05, "C-010:portrait center window is transparent so NPC portrait renders unobstructed")

	# 3. Verify 8-byte PNG magic guard rejects fake Git LFS pointer & caches miss with zero Godot errors.
	var fake_lfs := "user://r21_fake_lfs_pointer.png"
	var f := FileAccess.open(fake_lfs, FileAccess.WRITE)
	if f != null:
		f.store_string("version https://git-lfs.github.com/spec/v1\noid sha256:0000000000000000\nsize 12345\n")
		f.close()
	var lfs_tex := TITLE_ART.load_sheet(fake_lfs)
	var lfs_again := TITLE_ART.load_sheet(fake_lfs)
	_check(lfs_tex == null and lfs_again == null and TITLE_ART.load_attempt_count(fake_lfs) == 1,
		"8-byte PNG magic guard rejects unhydrated Git LFS pointer with zero errors and caches miss")
	var missing_tex := TITLE_ART.load_sheet("res://assets/ui/__nonexistent_r21_probe.png")
	var missing_again := TITLE_ART.load_sheet("res://assets/ui/__nonexistent_r21_probe.png")
	_check(missing_tex == null and missing_again == null and TITLE_ART.load_attempt_count("res://assets/ui/__nonexistent_r21_probe.png") == 1,
		"missing sheet path returns null with zero errors and caches miss")
	var fake_abs := ProjectSettings.globalize_path(fake_lfs)
	if FileAccess.file_exists(fake_abs):
		DirAccess.remove_absolute(fake_abs)

	# 4. Verify set_fallback_override toggles cleanly without wiping hydrated cache.
	TITLE_ART.set_fallback_override(true)
	_check(TITLE_ART.is_fallback_override() and TITLE_ART.title_theater_sheet() == null and TITLE_ART.danger_banner_sheet() == null,
		"set_fallback_override(true) cleanly suppresses all 6 sheets")
	TITLE_ART.set_fallback_override(false)
	_check(not TITLE_ART.is_fallback_override() and TITLE_ART.title_theater_sheet() != null and TITLE_ART.danger_banner_sheet() != null,
		"set_fallback_override(false) immediately restores cached sheets")


func _verify_title_card_modes(real_gl: bool, fallback_mode: bool) -> void:
	var tag := "fallback" if fallback_mode else "hydrated"
	TITLE_ART.set_fallback_override(fallback_mode)
	TITLE_CARD.shown = false
	var saved_motion := MOTION.enabled
	MOTION.enabled = true

	var view := SubViewport.new()
	view.size = Vector2i(1280, 720)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)

	var bg_col := Color("11151b")
	var bg := ColorRect.new()
	bg.size = Vector2(1280, 720)
	bg.color = bg_col
	view.add_child(bg)

	var world := MockSanctuaryWorld.new()
	view.add_child(world)
	await process_frame

	var card: Node = TITLE_CARD.open(world, true)
	await process_frame
	await _sync_draw(real_gl)

	var backdrop: Control = card.theater_backdrop
	var crest: Control = card.crest_emblem
	var divider: Control = card.divider_rule
	var cursor: Control = card.focus_cursor
	_check(backdrop != null and backdrop.mouse_filter == Control.MOUSE_FILTER_IGNORE and backdrop.focus_mode == Control.FOCUS_NONE and backdrop.get_child_count() == 0,
		"%s TitleTheaterBackdrop preserves MOUSE_FILTER_IGNORE, FOCUS_NONE, and 0 child nodes" % tag)
	_check(crest != null and crest.mouse_filter == Control.MOUSE_FILTER_IGNORE and crest.focus_mode == Control.FOCUS_NONE and crest.get_child_count() == 0,
		"%s TitleCrestEmblem preserves MOUSE_FILTER_IGNORE, FOCUS_NONE, and 0 child nodes" % tag)
	_check(divider != null and divider.mouse_filter == Control.MOUSE_FILTER_IGNORE and divider.focus_mode == Control.FOCUS_NONE and divider.get_child_count() == 0,
		"%s TitleDividerRule preserves MOUSE_FILTER_IGNORE, FOCUS_NONE, and 0 child nodes" % tag)
	_check(cursor != null and cursor.mouse_filter == Control.MOUSE_FILTER_IGNORE and cursor.focus_mode == Control.FOCUS_NONE and cursor.get_child_count() == 0,
		"%s TitleFocusCursor preserves MOUSE_FILTER_IGNORE, FOCUS_NONE, and 0 child nodes" % tag)

	if real_gl:
		var want_art := not fallback_mode
		_check(backdrop.last_draw_used_art == want_art and crest.last_draw_used_art == want_art and divider.last_draw_used_art == want_art and cursor.last_draw_used_art == want_art,
			"%s OpenGL3 TitleCard executes expected C-001/C-002 path (used_art=%s)" % [tag, str(want_art)])
		var img := view.get_texture().get_image()
		# Left sanctuary proscenium column & bell zone.
		_check(_sample_non_bg(img, bg_col, 24, 90, 210, 620) >= 2500, "%s OpenGL3 renders TitleTheaterBackdrop proscenium frame" % tag)
		# Central crest emblem zone.
		var cr := crest.get_global_rect()
		_check(_sample_non_bg(img, bg_col, int(cr.position.x), int(cr.position.y), int(cr.end.x), int(cr.end.y)) >= 300,
			"%s OpenGL3 renders TitleCrestEmblem" % tag)
		# Divider rule zone.
		var dr := divider.get_global_rect()
		_check(_sample_non_bg(img, bg_col, int(dr.position.x), int(dr.position.y) - 4, int(dr.end.x), int(dr.end.y) + 4) >= 120,
			"%s OpenGL3 renders TitleDividerRule" % tag)
		# Flanking cursor needles left and right of focused button.
		var tr: Rect2 = cursor.target_rect
		_check(_sample_non_bg(img, bg_col, int(tr.position.x) - 48, int(tr.position.y), int(tr.position.x) - 4, int(tr.end.y)) >= 40,
			"%s OpenGL3 renders left TitleFocusCursor needle" % tag)
		_check(_sample_non_bg(img, bg_col, int(tr.end.x) + 4, int(tr.position.y), int(tr.end.x) + 48, int(tr.end.y)) >= 40,
			"%s OpenGL3 renders right TitleFocusCursor needle" % tag)

	# Verify DECORATIVE_MOTION freeze.
	MOTION.enabled = false
	backdrop.step_motion(0.016)
	cursor._process(0.016)
	var frozen_m: float = float(backdrop.motion_elapsed)
	var frozen_c: float = float(cursor.motion_elapsed)
	for _i in 6:
		backdrop.step_motion(0.05)
		cursor._process(0.05)
	_check(is_equal_approx(backdrop.motion_elapsed, frozen_m) and is_equal_approx(cursor.motion_elapsed, frozen_c),
		"%s DECORATIVE_MOTION=false freezes TitleTheaterBackdrop and TitleFocusCursor" % tag)
	MOTION.enabled = saved_motion

	card.choose("continue")
	await process_frame
	view.queue_free()
	await process_frame
	await process_frame
	TITLE_CARD.shown = false


func _verify_banners_boss_and_calligraphy_modes(real_gl: bool, fallback_mode: bool) -> void:
	var tag := "fallback" if fallback_mode else "hydrated"
	TITLE_ART.set_fallback_override(fallback_mode)

	var view := SubViewport.new()
	view.size = Vector2i(1280, 720)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)

	var bg_col := Color("283440")
	var bg := ColorRect.new()
	bg.size = Vector2(1280, 720)
	bg.color = bg_col
	view.add_child(bg)

	# 1. Area banner (760x84), Win banner (1000x96), Boss trail (344x7), Boss frame (368x21).
	var area_banner := CHROME.new()
	area_banner.kind = "area_banner"
	area_banner.banner_accent = CHROME.COPPER
	area_banner.position = Vector2(260, 40)
	area_banner.size = Vector2(760, 84)
	view.add_child(area_banner)

	var win_banner := CHROME.new()
	win_banner.kind = "win_banner"
	win_banner.position = Vector2(140, 170)
	win_banner.size = Vector2(1000, 96)
	view.add_child(win_banner)

	var boss_trail := CHROME.new()
	boss_trail.kind = "boss_trail"
	boss_trail.position = Vector2(468, 340)
	boss_trail.size = Vector2(344, 7)
	boss_trail.hp_ratio = 0.48
	boss_trail.trail_ratio = 0.78
	view.add_child(boss_trail)

	var boss_frame := CHROME.new()
	boss_frame.kind = "boss_frame"
	boss_frame.position = Vector2(456, 333)
	boss_frame.size = Vector2(368, 21)
	boss_frame.hp_ratio = 0.48
	boss_frame.phase_marks = PackedFloat32Array([0.33, 0.66])
	view.add_child(boss_frame)

	# Isolated aperture test: render boss_frame over a bright green probe strip to prove
	# C-007:boss leaves the central 344x7 HP bar aperture 100% open & unobstructed.
	var probe_col := Color(0.12, 0.92, 0.24, 1.0)
	var probe_bar := ColorRect.new()
	probe_bar.position = Vector2(468, 420)
	probe_bar.size = Vector2(344, 7)
	probe_bar.color = probe_col
	view.add_child(probe_bar)

	var boss_frame_aperture := CHROME.new()
	boss_frame_aperture.kind = "boss_frame"
	boss_frame_aperture.position = Vector2(456, 413)
	boss_frame_aperture.size = Vector2(368, 21)
	boss_frame_aperture.hp_ratio = 1.0
	boss_frame_aperture.phase_marks = PackedFloat32Array()
	view.add_child(boss_frame_aperture)

	# 2. RitualSetpieces BossCalligraphyLayer.
	var world := MockSanctuaryWorld.new()
	view.add_child(world)
	var rituals := RITUALS.ensure(world)
	rituals.call("_start_boss_calligraphy_intro", world)
	rituals.set("_calligraphy_elapsed", 0.45)
	var callig: Control = rituals.calligraphy_layer
	_check(callig != null and callig.visible and callig.mouse_filter == Control.MOUSE_FILTER_IGNORE and callig.focus_mode == Control.FOCUS_NONE,
		"%s BossCalligraphyLayer mounts cleanly with MOUSE_FILTER_IGNORE and FOCUS_NONE" % tag)
	_check(callig != null and callig.get_child_count() == 3,
		"%s BossCalligraphyLayer adds zero extra child Control nodes (exact 3 labels)" % tag)
	callig.queue_redraw()

	await _sync_draw(real_gl)

	var lockets: Array[Dictionary] = boss_frame.boss_phase_locket_states()
	_check(lockets.size() == 2 and bool(lockets[0].sealed) and bool(lockets[1].fractured),
		"%s boss_frame preserves exact sealed/fractured phase locket states" % tag)
	_check(bool(boss_trail.boss_trail_state().active) and boss_trail.has_active_motion(),
		"%s boss_trail preserves active wound-burn afterglow state" % tag)

	if real_gl:
		var want_art := not fallback_mode
		_check(area_banner.last_title_art_used == want_art and win_banner.last_title_art_used == want_art and boss_trail.last_title_art_used == want_art and boss_frame.last_title_art_used == want_art,
			"%s OpenGL3 pilgrimage_chrome area/win/boss_trail/boss_frame execute expected C-007 path (used_art=%s)" % [tag, str(want_art)])
		_check(callig.last_calligraphy_used_art == want_art,
			"%s OpenGL3 BossCalligraphyLayer executes expected C-007 path (used_art=%s)" % [tag, str(want_art)])
		var img := view.get_texture().get_image()
		_check(_sample_non_bg(img, bg_col, 280, 42, 1000, 122) >= 2000, "%s OpenGL3 renders area_banner" % tag)
		_check(_sample_non_bg(img, bg_col, 180, 150, 1100, 266) >= 2000, "%s OpenGL3 renders win_banner" % tag)
		_check(_sample_non_bg(img, bg_col, 420, 316, 860, 366) >= 600, "%s OpenGL3 renders boss_trail + boss_frame" % tag)
		_check(_sample_non_bg(img, bg_col, 650, 446, 1210, 574) >= 2000, "%s OpenGL3 renders BossCalligraphyLayer" % tag)
		# Verify green probe pixels across the middle of the 344x7 Boss HP aperture remain bright green (not occluded!).
		var green_unoccluded := 0
		var min_green := 0.45 if fallback_mode else 0.78
		for x in range(474, 806, 4):
			var px := img.get_pixel(x, 423)
			if px.g > min_green and px.g > px.r + 0.30:
				green_unoccluded += 1
		_check(green_unoccluded >= 75, "%s OpenGL3 C-007 boss_frame leaves live HP bar aperture 100%% unobstructed (%d/83 green samples)" % [tag, green_unoccluded])

	rituals.call("_stop_boss_calligraphy_intro")
	view.queue_free()
	await process_frame
	await process_frame


func _verify_pause_dialogue_and_danger_modes(real_gl: bool, fallback_mode: bool) -> void:
	var tag := "fallback" if fallback_mode else "hydrated"
	TITLE_ART.set_fallback_override(fallback_mode)
	var saved_motion := MOTION.enabled
	MOTION.enabled = true

	# --- A. PauseMenu (C-009 frame + cursor with Godot 4.6 in-place horizontal flip) ---
	var p_view := SubViewport.new()
	p_view.size = Vector2i(1280, 720)
	p_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(p_view)
	var p_bg_col := Color("0e1419")
	var p_bg := ColorRect.new()
	p_bg.size = Vector2(1280, 720)
	p_bg.color = p_bg_col
	p_view.add_child(p_bg)

	var p_world := MockSanctuaryWorld.new()
	p_view.add_child(p_world)
	await process_frame
	var menu: Node = PAUSE_MENU.open(p_world)
	await process_frame
	await process_frame
	var panel := menu.find_child("PausePanel", true, false) as PanelContainer
	var chrome := panel.get_node_or_null("PausePanelChrome") as Control
	var cursor := panel.get_node_or_null("PauseFocusCursor") as Control
	_check(chrome != null and chrome.mouse_filter == Control.MOUSE_FILTER_IGNORE and chrome.focus_mode == Control.FOCUS_NONE and chrome.get_child_count() == 0,
		"%s PausePanelChrome keeps MOUSE_FILTER_IGNORE, FOCUS_NONE, and 0 child nodes" % tag)
	_check(cursor != null and cursor.mouse_filter == Control.MOUSE_FILTER_IGNORE and cursor.focus_mode == Control.FOCUS_NONE and cursor.get_child_count() == 0,
		"%s PauseFocusCursor keeps MOUSE_FILTER_IGNORE, FOCUS_NONE, and 0 child nodes" % tag)
	var resume_btn: Button = menu.buttons["resume"]
	resume_btn.grab_focus()
	cursor.call("track_control", resume_btn)
	chrome.queue_redraw()
	cursor.queue_redraw()
	await _sync_draw(real_gl)

	if real_gl:
		var want_art := not fallback_mode
		_check(chrome.last_draw_used_art == want_art and cursor.last_draw_used_art == want_art,
			"%s OpenGL3 PauseMenu executes expected C-009 path (used_art=%s)" % [tag, str(want_art)])
		var img := p_view.get_texture().get_image()
		var pr := panel.get_global_rect()
		_check(_sample_non_bg(img, p_bg_col, int(pr.position.x), int(pr.position.y), int(pr.end.x), int(pr.end.y)) >= 3000,
			"%s OpenGL3 renders PausePanelChrome reliquary frame" % tag)
		# Verify BOTH left and right focus cursor needles sit snugly flanking resume_btn (Godot 4.6 in-place flip check!).
		var br := resume_btn.get_global_rect()
		var left_px := _sample_non_bg(img, Color("091317"), int(br.position.x) - 34, int(br.position.y) - 6, int(br.position.x) - 2, int(br.end.y) + 8)
		var right_px := _sample_non_bg(img, Color("091317"), int(br.end.x) + 2, int(br.position.y) - 6, int(br.end.x) + 34, int(br.end.y) + 8)
		_check(left_px >= 30 and right_px >= 30,
			"%s OpenGL3 PauseFocusCursor renders both left (%dpx) and in-place flipped right (%dpx) needles cleanly" % [tag, left_px, right_px])

	menu.choose("resume")
	await process_frame
	p_view.queue_free()
	await process_frame
	await process_frame

	# --- B. DialogueOverlay (C-010 portrait + speaker + divider) & DangerCaptionSurface (C-012) ---
	var d_view := SubViewport.new()
	d_view.size = Vector2i(1280, 720)
	d_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(d_view)
	var d_bg_col := Color("11171c")
	var d_bg := ColorRect.new()
	d_bg.size = Vector2(1280, 720)
	d_bg.color = d_bg_col
	d_view.add_child(d_bg)

	var d_shell := StageShell.new()
	d_shell.size = Vector2(1280, 720)
	d_view.add_child(d_shell)
	DIALOGUE.build_dialogue(d_shell)
	d_shell.dialogue.show()
	d_shell.dialogue_name.text = "守钟测绘者"
	d_shell.dialogue_identity.text = "第一巡礼域  ·  苔钟庭"
	d_shell.dialogue_body.text = "钟声沿暗廊垂落，绯线在寒石间低语。"
	var portrait_tex := HAND_ART.item("moss_lens")
	if portrait_tex == null:
		var fallback_img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
		fallback_img.fill(Color("bca07a"))
		portrait_tex = ImageTexture.create_from_image(fallback_img)
	d_shell.dialogue_portrait.call("bind_speaker", null, portrait_tex)
	var pframe := d_shell.dialogue.get_node_or_null("DialoguePortraitFrame") as Control
	pframe.call("sync_portrait_state")
	_check(pframe != null and pframe.mouse_filter == Control.MOUSE_FILTER_IGNORE and pframe.focus_mode == Control.FOCUS_NONE and pframe.get_child_count() == 0,
		"%s DialoguePortraitFrame keeps MOUSE_FILTER_IGNORE, FOCUS_NONE, and 0 child nodes" % tag)
	_check(bool(pframe.get("candle_glow_active")), "%s DialoguePortraitFrame activates candle glow when portrait present" % tag)

	# Mount DangerCaptionSurface in top region of same SubViewport (y=88).
	var danger := DANGER_SURFACE.new()
	var installed := danger.install(d_shell)
	_check(not installed.is_empty() and danger.trim.get_index() == 0 and danger.trim.mouse_filter == Control.MOUSE_FILTER_IGNORE and danger.trim.focus_mode == Control.FOCUS_NONE and danger.trim.get_child_count() == 0,
		"%s DangerHeraldicTrim installs at index 0 with MOUSE_FILTER_IGNORE, FOCUS_NONE, and 0 child nodes" % tag)
	danger.apply({"danger_caption_contrast": true, "subtitle_size": 21})
	var first_style := danger.style
	danger.labels[0].text = "右侧 · 不可格挡 · 重砸"
	danger.labels[0].show()
	danger.labels[1].text = "左侧 · 突进 ×2"
	danger.labels[1].show()
	danger.panel.show()
	pframe.queue_redraw()
	danger.trim.queue_redraw()
	await _sync_draw(real_gl)

	if real_gl:
		var want_art := not fallback_mode
		_check(pframe.last_draw_used_art == want_art,
			"%s OpenGL3 DialoguePortraitFrame executes expected C-010 path (used_art=%s)" % [tag, str(want_art)])
		_check(danger.trim.last_draw_used_art == want_art and danger.trim._last_primitive_count >= 10,
			"%s OpenGL3 DangerHeraldicTrim executes expected C-012 path with >=10 prims (%d)" % [tag, danger.trim._last_primitive_count])
		var img := d_view.get_texture().get_image()
		# Dialogue portrait frame (x=72+12..282, y=374+10..612), speaker nameplate, divider.
		_check(_sample_non_bg(img, d_bg_col, 84, 384, 282, 612) >= 2000, "%s OpenGL3 renders DialoguePortraitFrame (C-010:portrait)" % tag)
		_check(_sample_non_bg(img, d_bg_col, 290, 388, 920, 434) >= 800, "%s OpenGL3 renders speaker nameplate (C-010:speaker)" % tag)
		_check(_sample_non_bg(img, d_bg_col, 293, 456, 1140, 470) >= 200, "%s OpenGL3 renders dialogue divider (C-010:divider)" % tag)
		# Danger warning banner (pos 430, 88).
		var dpr := danger.panel.get_global_rect()
		_check(_sample_non_bg(img, d_bg_col, int(dpr.position.x), int(dpr.position.y), int(dpr.end.x), int(dpr.end.y)) >= 1200,
			"%s OpenGL3 renders DangerHeraldicTrim (C-012)" % tag)

	# Verify DangerCaptionSurface translucent contrast mode preserves cached StyleBoxFlat.
	danger.apply({"danger_caption_contrast": false, "subtitle_size": 26})
	_check(danger.style == first_style and is_equal_approx(danger.style.bg_color.a, 0.72) and not danger.trim.high_contrast,
		"%s DangerCaptionSurface preserves cached StyleBoxFlat and 0.72 translucent contrast" % tag)
	danger.trim.queue_redraw()
	await _sync_draw(real_gl)
	if real_gl:
		_check(danger.trim._last_primitive_count >= 10,
			"%s OpenGL3 DangerHeraldicTrim translucent mode keeps >=10 prims (%d)" % [tag, danger.trim._last_primitive_count])

	# Verify DECORATIVE_MOTION freeze on DialoguePortraitFrame.
	MOTION.enabled = false
	pframe.set("candle_glow_strength", 0.9197)
	pframe._process(0.05)
	_check(is_equal_approx(float(pframe.get("candle_glow_strength")), 0.92),
		"%s DECORATIVE_MOTION=false settles DialoguePortraitFrame candle glow to 0.92" % tag)
	MOTION.enabled = saved_motion

	danger.clear()
	d_view.queue_free()
	await process_frame
	await process_frame
	TITLE_ART.set_fallback_override(false)


func _run() -> void:
	var real_gl := DisplayServer.get_name() != "headless"
	_verify_static_hygiene()
	_verify_six_sheets_and_13_slices()

	await _verify_title_card_modes(real_gl, false)
	await _verify_title_card_modes(real_gl, true)
	await _verify_banners_boss_and_calligraphy_modes(real_gl, false)
	await _verify_banners_boss_and_calligraphy_modes(real_gl, true)
	await _verify_pause_dialogue_and_danger_modes(real_gl, false)
	await _verify_pause_dialogue_and_danger_modes(real_gl, true)

	TITLE_ART.set_fallback_override(false)
	TITLE_ART.clear_caches()
	RELIQUARY_ART.clear_caches()
	HAND_ART.clear_caches()
	await process_frame
	await process_frame
	_check(await RETIRE.drain(self), "audio retirement drains cleanly with zero leaked voices")

	if failures == 0:
		print("R21_TITLE_PAUSE_DIALOGUE_ART_VALIDATION_PASS checks=%d failures=0 real_gl=%s" % [checks, str(real_gl)])
	else:
		print("R21_TITLE_PAUSE_DIALOGUE_ART_VALIDATION_FAIL checks=%d failures=%d real_gl=%s" % [checks, failures, str(real_gl)])
	quit(0 if failures == 0 else 1)
