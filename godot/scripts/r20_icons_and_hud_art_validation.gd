extends SceneTree
## WP-R20-5 Validation:
##   1. C-035 missing narrative item icons (7 items + salt_page_1..3 + seventh_name_part_1..5),
##      tri_pin / spike_sphere tool icons, and old Kenney UI icon replacement.
##   2. C-003..C-006 core combat HUD hand-drawn sheets (hud_plate/panel, health vessels,
##      silk spool/gauge/fill/thresholds, crest & tactical sockets) + HudSpoolFiligree + HealReservationTrack.
##   3. C-008 PilgrimageButton 4-state 9-patch frames, margin parity, focus/overflow/medallion/tab invariants.
##   4. Graceful procedural fallback when sheets are unavailable (isolated sandbox mode) + zero AA + leak-free exit.

const ART := preload("res://scripts/hand_drawn_assets.gd")
const RELIQUARY_ART := preload("res://scripts/ui_reliquary_art.gd")
const CHROME := preload("res://scripts/pilgrimage_chrome.gd")
const SPOOL_CHROME := preload("res://scripts/hud_spool_chrome.gd")
const TRACK := preload("res://scripts/heal_reservation_track.gd")
const READOUT := preload("res://scripts/heal_resource_readout.gd")
const INTERFACE_HUD := preload("res://scripts/interface_hud.gd")
const INTERFACE_THEME := preload("res://scripts/interface_theme.gd")
const PILGRIMAGE_BUTTON := preload("res://scripts/pilgrimage_button.gd")
const MAIN_LEVEL := preload("res://scripts/main_level.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")

const ITEMS_MANIFEST_PATH := "res://assets/sprites/original_items/manifest.json"

var checks := 0
var failures := 0


class ThemeUiStub extends Control:
	const IVORY := Color("e8d7b8")
	const GOLD := Color("bca07a")
	const MUTED := Color("a2b3aa")
	const RED := Color("c85450")

	var level: Node = null
	var dialogue: Control = null
	var modal_shade: ColorRect = null
	var healing_payment: Label
	var healing_payment_track: Control
	var hud_card: Control
	var hud_backing: Control
	var hud_crest: TextureRect
	var health_glyphs: Control
	var hearts: Label
	var energy_status: Label
	var thread_bar: ProgressBar
	var thread_thresholds: Control
	var currency_emblem: TextureRect
	var currency: Label
	var location_rule: Control
	var location: Label
	var toast: Label
	var prompt: Label
	var combat_status: Label
	var mechanism_status: Label
	var healing_status: Label
	var healing_bar: ProgressBar
	var pinned: Label
	var tactical_cards: Array[Panel] = []
	var tactical_icons: Array[TextureRect] = []
	var tactical_values: Array[Label] = []
	var tactical_names: Array[Label] = []
	var tutorial_hint: Label
	var quick_actions: Array[Button] = []
	var quick_action_recent_timers: Array[float] = [0.0, 0.0, 0.0, 0.0]
	var tactical_signatures: Array[String] = ["", "", "", ""]
	var area_banner: Control
	var area_banner_chrome: Control
	var area_banner_title: Label
	var area_banner_subtitle: Label
	var boss_intro_banner: Control
	var boss_intro_chrome: Control
	var boss_intro_title: Label
	var boss_intro_subtitle: Label
	var boss_name: Label
	var boss_bar_trail: Control
	var boss_bar: ProgressBar
	var boss_bar_chrome: Control

	func display_font() -> Font:
		return get_theme_default_font()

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

	func _request_build_toggle() -> void: pass


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		push_error("R20_5_FAIL: " + label)


func _sync_draw(real_gl: bool) -> void:
	await process_frame
	if real_gl:
		RenderingServer.force_draw()
	else:
		await process_frame


func _sample_non_bg(img: Image, bg: Color, x0: int, y0: int, x1: int, y1: int) -> int:
	var count := 0
	for y in range(y0, y1):
		for x in range(x0, x1):
			var px := img.get_pixel(x, y)
			if absf(px.r - bg.r) + absf(px.g - bg.g) + absf(px.b - bg.b) > 0.05:
				count += 1
	return count


func _verify_static_hygiene() -> void:
	var aa_rx := RegEx.new()
	aa_rx.compile("(?m)draw_(?:line|polyline|multiline|arc|circle|rect)\\([^\\n]*,\\s*" + "tr" + "ue\\s*\\)\\s*(?:#.*)?$")
	var files := [
		"res://scripts/ui_reliquary_art.gd",
		"res://scripts/pilgrimage_chrome.gd",
		"res://scripts/hud_spool_chrome.gd",
		"res://scripts/heal_reservation_track.gd",
		"res://scripts/pilgrimage_button.gd",
	]
	for path in files:
		var src := FileAccess.get_file_as_string(path)
		_check(not src.is_empty(), path + " source is readable")
		_check(aa_rx.search(src) == null, path + " has zero antialiased=true draw calls")

	var helper_src := FileAccess.get_file_as_string("res://scripts/ui_reliquary_art.gd")
	_check(not helper_src.contains("pre" + "load("), "ui_reliquary_art.gd uses ResourceLoader.exists instead of hard preload")
	_check(helper_src.contains("ResourceLoader.exists("), "ui_reliquary_art.gd guards sheet loads with ResourceLoader.exists")

	var main_src := FileAccess.get_file_as_string("res://scripts/main_level.gd")
	_check(not main_src.contains("sprites/ui/kenney/"), "main_level.gd removes all legacy sprites/ui/kenney/ paths")
	for key in ["hud_key", "hud_heart", "hud_coin"]:
		var val := String(MAIN_LEVEL.SPRITES.get(key, ""))
		_check(val.begins_with("res://") and not val.contains("kenney") and ResourceLoader.exists(val),
			"main_level.SPRITES.%s points to hydrated original art (%s)" % [key, val])


func _verify_six_sheets_and_c035_icons() -> void:
	RELIQUARY_ART.set_fallback_override(false)
	var expected_sizes := {
		RELIQUARY_ART.SHEET_HUD_PLATE_PANEL: Vector2i(512, 256),
		RELIQUARY_ART.SHEET_HEALTH_VESSELS: Vector2i(256, 64),
		RELIQUARY_ART.SHEET_SILK_SPOOL: Vector2i(512, 128),
		RELIQUARY_ART.SHEET_CREST_SLOTS: Vector2i(512, 128),
		RELIQUARY_ART.SHEET_BUTTON_9PATCH: Vector2i(512, 256),
		RELIQUARY_ART.SHEET_MISSING_ITEMS: Vector2i(640, 384),
	}
	for path: String in expected_sizes:
		var tex := RELIQUARY_ART.load_sheet(path)
		var again := RELIQUARY_ART.load_sheet(path)
		var want: Vector2i = expected_sizes[path]
		_check(tex != null and tex == again and Vector2i(tex.get_width(), tex.get_height()) == want,
			"sheet loads with static cache and exact dimensions: %s (%dx%d)" % [path.get_file(), want.x, want.y])

	var rect_groups := [
		[RELIQUARY_ART.SHEET_HUD_PLATE_PANEL, RELIQUARY_ART.HUD_PLATE_PANEL_RECTS],
		[RELIQUARY_ART.SHEET_HEALTH_VESSELS, RELIQUARY_ART.HEALTH_VESSEL_RECTS],
		[RELIQUARY_ART.SHEET_SILK_SPOOL, RELIQUARY_ART.SILK_SPOOL_RECTS],
		[RELIQUARY_ART.SHEET_CREST_SLOTS, RELIQUARY_ART.CREST_SLOT_RECTS],
		[RELIQUARY_ART.SHEET_BUTTON_9PATCH, RELIQUARY_ART.BUTTON_9PATCH_RECTS],
		[RELIQUARY_ART.SHEET_MISSING_ITEMS, RELIQUARY_ART.PATCH_ICON_RECTS],
	]
	for pair in rect_groups:
		var tex := RELIQUARY_ART.load_sheet(String(pair[0]))
		var bounds := Rect2(Vector2.ZERO, Vector2(tex.get_width(), tex.get_height()))
		var table: Dictionary = pair[1]
		for key in table:
			var r: Rect2 = table[key]
			_check(r.size.x > 0.0 and r.size.y > 0.0 and bounds.encloses(r),
				"slice %s:%s fits within sheet bounds" % [String(pair[0]).get_file(), String(key)])

	# Verify C-035 entries in original_items/manifest.json and HandDrawnAssets.item().
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ITEMS_MANIFEST_PATH))
	var fallback_spec: Dictionary = manifest["map_fragment"]
	var narrative_ids := [
		"silent_mark_moss",
		"pollen_filter",
		"burned_banner_ash",
		"final_charm_crimson_loop",
		"salt_page_1_3",
		"greenhouse_song_page",
		"seventh_name_parts",
	]
	var seen_regions := {}
	for item_id in narrative_ids:
		_check(manifest.has(item_id), "original_items/manifest.json defines " + item_id)
		var tex := ART.item(item_id) as AtlasTexture
		_check(tex != null and tex.atlas != null and tex.atlas.resource_path == RELIQUARY_ART.SHEET_MISSING_ITEMS,
			item_id + " resolves to C-035 patch atlas instead of map_fragment fallback")
		_check(String(manifest[item_id].atlas) != String(fallback_spec.atlas), item_id + " no longer shares map_fragment atlas")
		var rkey := str(tex.region)
		_check(not seen_regions.has(rkey), item_id + " uses a unique non-overlapping C-035 region")
		seen_regions[rkey] = item_id

	for alias_id in ["salt_page_1", "salt_page_2", "salt_page_3", "seventh_name_part_1", "seventh_name_part_2", "seventh_name_part_3", "seventh_name_part_4", "seventh_name_part_5", "tri_pin", "relic_tool_tri_pin", "spike_sphere", "relic_tool_spike_sphere"]:
		var atex := ART.item(alias_id) as AtlasTexture
		_check(atex != null and atex.atlas != null and atex.atlas.resource_path == RELIQUARY_ART.SHEET_MISSING_ITEMS,
			alias_id + " maps cleanly to C-035 atlas slice")

	for ui_icon_id in ["guide_flag", "resin_coin", "bone_heart", "bronze_key", "exit_arch", "arrow_right", "hud_key", "hud_heart", "hud_coin"]:
		var utex := RELIQUARY_ART.patch_icon_texture(ui_icon_id) as AtlasTexture
		_check(utex != null and utex.atlas != null and utex.atlas.resource_path == RELIQUARY_ART.SHEET_MISSING_ITEMS,
			"patch_icon_texture(%s) returns valid C-035 AtlasTexture" % ui_icon_id)

	# Tool HUD/Build icons for tri_pin & spike_sphere resolve to C-035 slices and cache cleanly.
	INTERFACE_HUD._seal_icon_cache.clear()
	for tool_id in ["tri_pin", "spike_sphere"]:
		var ttex := INTERFACE_HUD.seal_icon_texture(tool_id) as AtlasTexture
		_check(ttex != null and ttex.atlas != null and ttex.atlas.resource_path == RELIQUARY_ART.SHEET_MISSING_ITEMS,
			"INTERFACE_HUD.seal_icon_texture(%s) returns bespoke C-035 AtlasTexture" % tool_id)
		var loads_before := INTERFACE_HUD._seal_icon_loads
		var ttex_cached := INTERFACE_HUD.seal_icon_texture(tool_id)
		_check(ttex_cached == ttex and INTERFACE_HUD._seal_icon_loads == loads_before,
			"INTERFACE_HUD.seal_icon_texture(%s) serves static cache on repeat access" % tool_id)


func _verify_hud_and_buttons(real_gl: bool, fallback_mode: bool) -> void:
	var tag := "fallback" if fallback_mode else "hydrated"
	RELIQUARY_ART.set_fallback_override(fallback_mode)
	if fallback_mode:
		INTERFACE_HUD._seal_icon_cache.clear()
		for tool_id in ["tri_pin", "spike_sphere"]:
			var fb_tex := INTERFACE_HUD.seal_icon_texture(tool_id)
			_check(fb_tex != null and not (fb_tex is AtlasTexture),
				"fallback seal_icon_texture(%s) gracefully falls back to SVG seal icon" % tool_id)

	var view := SubViewport.new()
	view.size = Vector2i(1280, 720)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var bg_col := Color("12171d")
	var bg := ColorRect.new()
	bg.size = Vector2(1280, 720)
	bg.color = bg_col
	view.add_child(bg)

	var ui := ThemeUiStub.new()
	ui.size = Vector2(1280, 720)
	view.add_child(ui)
	INTERFACE_HUD.build_hud(ui)

	# Verify exact HUD invariants & zero extra child controls.
	_check(ui.hud_card.position == Vector2(26, 24) and ui.hud_card.size == Vector2(330, 106),
		"%s hud_card preserves exact 330x106 bounds" % tag)
	_check(ui.hud_backing.mouse_filter == Control.MOUSE_FILTER_IGNORE and ui.health_glyphs.mouse_filter == Control.MOUSE_FILTER_IGNORE and ui.thread_thresholds.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"%s HUD chrome controls preserve MOUSE_FILTER_IGNORE" % tag)
	_check(ui.healing_payment.position == Vector2(30, 208) and ui.healing_payment.size == Vector2(360, 25),
		"%s HealReservationReadout keeps exact (30,208)/(360,25) bounds" % tag)
	_check(ui.healing_payment_track.position == Vector2(30, 236) and ui.healing_payment_track.size == Vector2(300, 4) and ui.healing_payment_track.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"%s heal_reservation_track keeps exact (30,236)/(300,4) bounds below readout" % tag)

	# Drive health (full/empty/critical), thresholds (lit/dim), spool, tactical cards, reservation track.
	ui.health_glyphs.sync_health(3, 5)
	ui.hud_backing.sync_spool(75, 100, "crimson")
	ui.thread_thresholds.sync_thresholds(75, 60, 25, 100, true)
	SPOOL_CHROME.sync_hud_filigree(ui, 75, 100, 60, "crimson", true)
	var snap := READOUT.snapshot({"reason": "channeling", "remaining": 0.5, "duration": 1.0, "reserved": 60, "cost": 60, "interrupt_loss": 30, "amount": 1}, 80, 100)
	ui.healing_payment_track.update_snapshot(snap, false)

	for i in 4:
		var card: Panel = ui.tactical_cards[i]
		card.show()
		card.set_meta("inscription_active", i % 2 == 0)
		card.set_meta("slot_ready", i % 2 == 0)
		card.get_child(0).queue_redraw()
		SPOOL_CHROME.sync_tactical_filigree(card, i % 2 == 0, i % 2 == 0, "ready" if i % 2 == 0 else "cooldown", "crimson")
		_check(card.get_child(0) is CHROME and card.get_theme_stylebox("panel") is StyleBoxEmpty,
			"%s tactical card %d preserves CHROME child(0) and StyleBoxEmpty panel" % [tag, i])

	# Verify panel frame (C-003 panel 9-patch) & 4-state PilgrimageButton (C-008 9-patch).
	var panel := ColorRect.new()
	panel.position = Vector2(460, 120)
	panel.size = Vector2(520, 340)
	panel.color = Color(0, 0, 0, 0)
	ui.add_child(panel)
	ui.frame(panel)
	_check(panel.get_child_count() == 1 and panel.get_child(0) is CHROME,
		"%s ui.frame mounts single CHROME child without inflating panel tree" % tag)

	var btn_normal := ui._button(panel, "常规按钮", Vector2(36, 120), Vector2(180, 38), func(): pass)
	var btn_focus := ui._button(panel, "焦点按钮", Vector2(236, 120), Vector2(180, 38), func(): pass)
	var btn_disabled := ui._button(panel, "禁用按钮", Vector2(36, 176), Vector2(180, 38), func(): pass)
	btn_disabled.disabled = true
	var btn_compact := ui._button(panel, "这是一段用于测试溢出的超长按钮文字", Vector2(236, 176), Vector2(88, 30), func(): pass)
	btn_compact.clip_text = true
	btn_compact._refresh_overflow_hint()
	_check(btn_compact.tooltip_text == btn_compact.text, "%s PilgrimageButton preserves overflow tooltip" % tag)
	_check(btn_normal.get_child_count() == 0, "%s PilgrimageButton adds zero extra child nodes" % tag)

	var normal_sb := btn_normal.get_theme_stylebox("normal")
	var focus_sb := btn_normal.get_theme_stylebox("focus")
	var disabled_sb := btn_normal.get_theme_stylebox("disabled")
	if not fallback_mode:
		_check(normal_sb is StyleBoxTexture and disabled_sb is StyleBoxTexture and focus_sb is StyleBoxFlat,
			"hydrated PilgrimageButton uses C-008 StyleBoxTexture for base states and transparent StyleBoxFlat for focus overlay")
		_check(is_equal_approx(normal_sb.get_minimum_size().x, 20.0) and is_equal_approx(normal_sb.get_minimum_size().y, 8.0),
			"hydrated StyleBoxTexture preserves exact 20x8 minimum content margin parity with StyleBoxFlat")
	else:
		_check(normal_sb is StyleBoxFlat and disabled_sb is StyleBoxFlat,
			"fallback PilgrimageButton gracefully uses StyleBoxFlat when C-008 sheet is absent")
	_check(is_zero_approx((focus_sb as StyleBoxFlat).bg_color.a),
		"%s button focus StyleBox keeps transparent center so text is never obscured" % tag)

	# Verify DECORATIVE_MOTION freeze on HUD chrome.
	var saved_motion := MOTION.enabled
	MOTION.enabled = false
	ui.health_glyphs.sync_health(1, 5)
	_check(not ui.health_glyphs.has_active_motion() and not ui.hud_backing.has_active_motion() and not ui.thread_thresholds.has_active_motion(),
		"%s DECORATIVE_MOTION=false freezes HUD chrome motion cleanly" % tag)
	MOTION.enabled = saved_motion

	ui.health_glyphs.queue_redraw()
	ui.hud_backing.queue_redraw()
	ui.thread_thresholds.queue_redraw()
	ui.healing_payment_track.queue_redraw()
	btn_focus.grab_focus()
	btn_normal.queue_redraw()
	btn_focus.queue_redraw()
	btn_disabled.queue_redraw()
	await _sync_draw(real_gl)

	if real_gl:
		var img := view.get_texture().get_image()
		_check(_sample_non_bg(img, bg_col, 24, 22, 360, 134) >= 1200, "%s OpenGL3 renders top-left HUD crest/vessels/spool" % tag)
		_check(_sample_non_bg(img, bg_col, 24, 232, 336, 244) >= 500, "%s OpenGL3 renders compact heal_reservation_track" % tag)
		_check(_sample_non_bg(img, bg_col, 26, 608, 440, 690) >= 1200, "%s OpenGL3 renders 4 tactical socket cards" % tag)
		_check(_sample_non_bg(img, bg_col, 460, 120, 980, 460) >= 3000, "%s OpenGL3 renders panel frame and 4-state buttons" % tag)

	# Also test hp==1 critical vessel & heal flash drawing cleanly.
	ui.health_glyphs.sync_health(1, 5)
	ui.health_glyphs.queue_redraw()
	await _sync_draw(real_gl)
	ui.health_glyphs.sync_health(2, 5)
	ui.health_glyphs.queue_redraw()
	await _sync_draw(real_gl)

	view.queue_free()
	await process_frame
	await process_frame
	RELIQUARY_ART.set_fallback_override(false)


func _run() -> void:
	var real_gl := DisplayServer.get_name() != "headless"
	_verify_static_hygiene()
	_verify_six_sheets_and_c035_icons()
	await _verify_hud_and_buttons(real_gl, false)
	await _verify_hud_and_buttons(real_gl, true)

	INTERFACE_HUD._seal_icon_cache.clear()
	RELIQUARY_ART.clear_caches()
	ART.clear_caches()
	await process_frame
	_check(await RETIRE.drain(self), "audio retirement drains cleanly with zero leaked voices")

	if failures == 0:
		print("R20_ICONS_AND_HUD_ART_VALIDATION_PASS checks=%d failures=0" % checks)
	else:
		print("R20_ICONS_AND_HUD_ART_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures])
	quit(0 if failures == 0 else 1)
