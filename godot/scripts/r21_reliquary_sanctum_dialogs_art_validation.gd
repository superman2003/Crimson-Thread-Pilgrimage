extends SceneTree
## WP-R21-5 Validation:
##   1. All 8 P1 hand-drawn achievement, save reliquary, settings calibrator,
##      expedition itinerary/astrolabe, atlas directory glyphs, practice rack,
##      and sanctum sub-dialog sheets (C-011, C-028..C-034) and all 36 slices:
##      exact PNG magic, exact dimensions, strict bounds, non-empty opaque pixels,
##      static cache identity, and missing/LFS-pointer fallback caching.
##   2. Live hydrated AND procedural fallback rendering across all 10 integrated
##      modules (AchievementNotice, AchievementsDialog, SaveSlotSealBanner,
##      BellRoadNetworkBanner, AchievementTallyBanner, SaveDesk, ShrineReturnDialog,
##      SettingsCalibratorChrome, StickResponseMeter, ItineraryChainBanner,
##      GoalAstrolabeBanner, AtlasDirectoryBanner, PracticeMasteryBanner,
##      DifficultyOathBanner, DisplayCalibrationBanner, InquiryThreadBanner,
##      ReceiptLedgerBanner).
##   3. OpenGL3 pixel verification (non-background output + hydrated vs fallback
##      visual delta), primitive caps, MOUSE_FILTER_IGNORE + FOCUS_NONE, zero
##      extra Control children, DECORATIVE_MOTION freeze, zero AA, zero particles,
##      and leak-free tree_exiting cache cleanup.

const DESK_ART := preload("res://scripts/ui_sanctum_desk_art.gd")
const NOTICE := preload("res://scripts/achievement_notice.gd")
const ACH_DIALOG := preload("res://scripts/achievements_dialog.gd")
const RELIQUARY_CHROME := preload("res://scripts/journey_reliquary_chrome.gd")
const SAVE_DESK := preload("res://scripts/save_desk.gd")
const SHRINE_DIALOG := preload("res://scripts/shrine_return_dialog.gd")
const SETTINGS_CHROME := preload("res://scripts/settings_calibrator_chrome.gd")
const STICK_METER := preload("res://scripts/stick_response_meter.gd")
const EXPEDITION_CHROME := preload("res://scripts/expedition_goal_chrome.gd")
const PRACTICE_CHROME := preload("res://scripts/practice_rack_chrome.gd")
const SUBDIALOG_CHROME := preload("res://scripts/sanctum_subdialogs_chrome.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")

const OWNED_SCRIPTS: Array[String] = [
	"res://scripts/ui_sanctum_desk_art.gd",
	"res://scripts/achievement_notice.gd",
	"res://scripts/achievements_dialog.gd",
	"res://scripts/journey_reliquary_chrome.gd",
	"res://scripts/save_desk.gd",
	"res://scripts/shrine_return_dialog.gd",
	"res://scripts/settings_calibrator_chrome.gd",
	"res://scripts/stick_response_meter.gd",
	"res://scripts/expedition_goal_chrome.gd",
	"res://scripts/practice_rack_chrome.gd",
	"res://scripts/sanctum_subdialogs_chrome.gd",
]

var checks := 0
var failures := 0


class MinimalShellStub extends Control:
	var settings := Control.new()

	func _ready() -> void:
		add_child(settings)

	func _button(parent: Node, text: String, pos: Vector2, sz: Vector2, callback: Callable) -> Button:
		var btn := Button.new()
		btn.text = text
		btn.position = pos
		btn.size = sz
		parent.add_child(btn)
		btn.pressed.connect(callback)
		return btn

	func register_text_entry_window(_window: Window) -> void:
		pass


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		push_error("R21_5_FAIL: " + label)


func _sync_draw(real_gl: bool) -> void:
	await process_frame
	if real_gl:
		RenderingServer.force_draw(false)
		await process_frame
	else:
		await process_frame


func _sample_non_bg(img: Image, bg: Color, region: Rect2i) -> int:
	if img == null or img.is_empty():
		return 0
	var clipped := region.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	if clipped.size.x <= 0 or clipped.size.y <= 0:
		return 0
	var count := 0
	for y in range(clipped.position.y, clipped.position.y + clipped.size.y):
		for x in range(clipped.position.x, clipped.position.x + clipped.size.x):
			var px := img.get_pixel(x, y)
			if absf(px.r - bg.r) + absf(px.g - bg.g) + absf(px.b - bg.b) > 0.04:
				count += 1
	return count


func _images_differ(a: Image, b: Image, region: Rect2i) -> bool:
	if a == null or b == null or a.get_size() != b.get_size():
		return false
	var clipped := region.intersection(Rect2i(Vector2i.ZERO, a.get_size()))
	var diff_px := 0
	for y in range(clipped.position.y, clipped.position.y + clipped.size.y, 2):
		for x in range(clipped.position.x, clipped.position.x + clipped.size.x, 2):
			var pa := a.get_pixel(x, y)
			var pb := b.get_pixel(x, y)
			if absf(pa.r - pb.r) + absf(pa.g - pb.g) + absf(pa.b - pb.b) > 0.03:
				diff_px += 1
				if diff_px >= 12:
					return true
	return false


func _count_opaque_pixels(img: Image, rect: Rect2) -> int:
	var x0 := clampi(int(rect.position.x), 0, img.get_width())
	var y0 := clampi(int(rect.position.y), 0, img.get_height())
	var x1 := clampi(int(ceilf(rect.end.x)), 0, img.get_width())
	var y1 := clampi(int(ceilf(rect.end.y)), 0, img.get_height())
	var count := 0
	for y in range(y0, y1):
		for x in range(x0, x1):
			if img.get_pixel(x, y).a > 0.05:
				count += 1
	return count


func _verify_static_hygiene() -> void:
	var aa_rx := RegEx.new()
	aa_rx.compile("(?m)draw_(?:line|polyline|multiline|arc)\\([^\\n]*,\\s*" + "tr" + "ue\\s*\\)\\s*(?:#.*)?$")
	var aa_rect_rx := RegEx.new()
	aa_rect_rx.compile("(?m)draw_rect\\([^,\\n]+,[^,\\n]+,[^,\\n]+,[^,\\n]+,\\s*" + "tr" + "ue\\s*\\)\\s*(?:#.*)?$")
	var aa_prop_token := "anti" + "aliased" + " = " + "true"
	var particle_rx := RegEx.new()
	particle_rx.compile("\\b(?:GPU|CPU)Particles(?:2D|3D)\\.new\\(")
	var hard_preload := "pre" + "load(\"res://scripts/ui_sanctum_desk_art.gd\")"

	for path in OWNED_SCRIPTS:
		var src := FileAccess.get_file_as_string(path)
		_check(not src.is_empty(), path.get_file() + " source is readable")
		_check(aa_rx.search(src) == null and aa_rect_rx.search(src) == null and not src.contains(aa_prop_token),
			path.get_file() + " has zero antialiased=true draw calls")
		_check(particle_rx.search(src) == null,
			path.get_file() + " constructs zero particle nodes")
		if path != "res://scripts/ui_sanctum_desk_art.gd":
			_check(not src.contains(hard_preload),
				path.get_file() + " avoids hard preload of ui_sanctum_desk_art.gd for isolated sandboxes")
			_check(src.contains("res://scripts/ui_sanctum_desk_art.gd"),
				path.get_file() + " retains literal ui_sanctum_desk_art.gd path for dependency closure")

	var loader_src := FileAccess.get_file_as_string("res://scripts/ui_sanctum_desk_art.gd")
	_check(not loader_src.contains("pre" + "load("), "ui_sanctum_desk_art.gd uses zero hard preloads")
	_check(loader_src.contains("PNG_MAGIC") and loader_src.contains("load_png_from_buffer"),
		"ui_sanctum_desk_art.gd validates 8-byte PNG magic and supports Image.load_png_from_buffer fallback")
	_check(loader_src.contains("tree_exiting.connect(clear_caches, CONNECT_ONE_SHOT)"),
		"ui_sanctum_desk_art.gd connects root.tree_exiting one-shot cache cleanup")

	var sub_src := FileAccess.get_file_as_string("res://scripts/sanctum_subdialogs_chrome.gd")
	var has_han := false
	for idx in range(sub_src.length()):
		var cp := sub_src.unicode_at(idx)
		if (cp >= 0x4E00 and cp <= 0x9FFF) or (cp >= 0x3400 and cp <= 0x4DBF):
			has_han = true
			break
	_check(not has_han, "sanctum_subdialogs_chrome.gd preserves zero Han characters invariant")


func _verify_eight_sheets_and_36_slices() -> void:
	DESK_ART.clear_caches()
	DESK_ART.set_fallback_override(false)

	var specs: Array[Dictionary] = DESK_ART.all_sheet_specs()
	_check(specs.size() == 8, "ui_sanctum_desk_art.gd registers all 8 P1 sheets (%d)" % specs.size())

	var total_slices := 0
	for spec in specs:
		var sheet_id := String(spec["id"])
		var path := String(spec["path"])
		var want_size: Vector2i = spec["size"]
		var rects: Dictionary = spec["rects"]

		_check(DESK_ART._is_valid_png_file(path), "%s (%s) passes 8-byte PNG magic check" % [sheet_id, path.get_file()])
		var tex: Texture2D = DESK_ART.load_sheet(path)
		var tex_again: Texture2D = DESK_ART.load_sheet(path)
		_check(tex != null and tex == tex_again, "%s loads cleanly and returns static-cached Texture2D" % sheet_id)
		if tex == null:
			continue
		var actual_size := Vector2i(tex.get_width(), tex.get_height())
		_check(actual_size == want_size, "%s exact sheet dimensions %dx%d == %dx%d" % [sheet_id, actual_size.x, actual_size.y, want_size.x, want_size.y])

		var img := tex.get_image()
		_check(img != null and not img.is_empty(), "%s exposes readable RGBA image data" % sheet_id)
		var bounds := Rect2(Vector2.ZERO, Vector2(float(want_size.x), float(want_size.y)))
		for key in rects:
			total_slices += 1
			var r: Rect2 = rects[key]
			_check(r.size.x > 0.0 and r.size.y > 0.0 and bounds.encloses(r),
				"%s slice '%s' fits strictly inside %dx%d bounds" % [sheet_id, String(key), want_size.x, want_size.y])
			if img != null and not img.is_empty():
				var opaque := _count_opaque_pixels(img, r)
				_check(opaque >= 100, "%s slice '%s' has non-empty opaque art (%d px)" % [sheet_id, String(key), opaque])

	_check(total_slices == 36, "all 8 sheets expose exact 36 manifest slices (%d)" % total_slices)

	# Verify missing-file guard caches misses without Godot errors.
	var bogus := "res://assets/ui/menus/nonexistent_r21_5_probe.png"
	_check(DESK_ART.load_sheet(bogus) == null and DESK_ART._missing_cache.has(bogus),
		"missing sheet path returns null and records miss in _missing_cache")

	# Verify fallback override disables all sheets and icons cleanly.
	DESK_ART.set_fallback_override(true)
	for path in DESK_ART.ALL_SHEETS:
		_check(DESK_ART.load_sheet(path) == null, "fallback_override=true returns null for " + path.get_file())
	_check(DESK_ART.achievement_seal_icon(true) == null and DESK_ART.save_locket_icon("active") == null and DESK_ART.bellroad_arch_icon() == null,
		"fallback_override=true returns null for all AtlasTexture icon accessors")
	DESK_ART.set_fallback_override(false)

	# Verify AtlasTexture icon accessors cache properly when hydrated.
	var earned_a := DESK_ART.achievement_seal_icon(true)
	var earned_b := DESK_ART.achievement_seal_icon(true)
	var locked_a := DESK_ART.achievement_seal_icon(false)
	var locket_a := DESK_ART.save_locket_icon("selected")
	var arch_a := DESK_ART.bellroad_arch_icon()
	_check(earned_a != null and earned_a == earned_b and locked_a != null and earned_a != locked_a,
		"C-011 earned/locked AtlasTexture icons cache distinctly")
	_check(locket_a != null and arch_a != null and locket_a != arch_a,
		"C-028 locket/arch AtlasTexture icons cache distinctly")


func _render_banner_stage(real_gl: bool, fallback_mode: bool) -> Image:
	var tag := "fallback" if fallback_mode else "hydrated"
	DESK_ART.set_fallback_override(fallback_mode)

	var view := SubViewport.new()
	view.size = Vector2i(1280, 720)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)

	var bg_col := Color("0a1014")
	var bg := ColorRect.new()
	bg.size = Vector2(1280, 720)
	bg.color = bg_col
	view.add_child(bg)

	# 1. AchievementNotice (C-011 banner + earned)
	var notice_host := Node.new()
	view.add_child(notice_host)
	NOTICE.show_on(notice_host, ["第一缕线", "叩开钟门"])
	var notice := notice_host.get_node_or_null("AchievementNotice")
	var plaque := notice.get_node_or_null("AchievementPlaque") as Control if notice != null else null
	_check(plaque != null and plaque.mouse_filter == Control.MOUSE_FILTER_IGNORE and plaque.focus_mode == Control.FOCUS_NONE,
		"%s AchievementPlaque preserves non-interactive focus/mouse contract" % tag)
	if notice != null:
		notice.slide_offset = 0.0
		notice.glint_progress = 1.0
		notice.call("_apply_visuals")

	# 2. SaveSlotSealBanner (C-028 lockets)
	var save_banner := RELIQUARY_CHROME.SaveSlotSealBanner.new()
	save_banner.position = Vector2(20, 14)
	save_banner.size = Vector2(690, 52)
	view.add_child(save_banner)
	save_banner.sync_state([
		{"slot": 1, "exists": true, "valid": true, "backup": {"exists": true, "valid": true}},
		{"slot": 2, "exists": true, "valid": true, "backup": {"exists": true, "valid": true}},
		{"slot": 3, "exists": true, "valid": false, "backup": {"exists": false, "valid": false}},
	], 1, 2, "recover", true)

	# 3. BellRoadNetworkBanner (C-028 arch)
	var bell_banner := RELIQUARY_CHROME.BellRoadNetworkBanner.new()
	bell_banner.position = Vector2(20, 74)
	bell_banner.size = Vector2(740, 50)
	view.add_child(bell_banner)
	bell_banner.sync_network(
		"demo_ch01_moss_bell_court",
		"demo_ch04_broken_string_greenhouse",
		["demo_ch01_moss_bell_court", "demo_ch02_rain_foundry_canal", "demo_ch04_broken_string_greenhouse"],
		["demo_ch01_moss_bell_court", "demo_ch02_rain_foundry_canal", "demo_ch04_broken_string_greenhouse"],
		["demo_ch01_moss_bell_court", "demo_ch02_rain_foundry_canal", "demo_ch04_broken_string_greenhouse"],
		true
	)

	# 4. AchievementTallyBanner (C-011 banner + earned/locked)
	var tally_banner := RELIQUARY_CHROME.AchievementTallyBanner.new()
	tally_banner.position = Vector2(780, 14)
	tally_banner.size = Vector2(460, 46)
	view.add_child(tally_banner)
	tally_banner.sync_tally(7, 12)

	# 5. StickResponseMeter (C-029 rail + stick dial)
	var stick_meter := STICK_METER.new()
	stick_meter.position = Vector2(20, 134)
	stick_meter.size = Vector2(660, 120)
	view.add_child(stick_meter)
	stick_meter.update_sample([0.42, -0.58, 0.78, -0.25], 0.22)

	# 6. ItineraryChainBanner (C-030 itinerary)
	var itin_banner := EXPEDITION_CHROME.ItineraryChainBanner.new()
	itin_banner.position = Vector2(20, 264)
	itin_banner.size = Vector2(760, 44)
	view.add_child(itin_banner)
	itin_banner.sync_itinerary({
		"stops": ["room:a:1", "room:a:2", "room:a:3", "room:a:4"],
		"done": ["room:a:1"],
		"deferred": ["room:a:2"],
		"active": true,
	}, "room:a:3")

	# 7. GoalAstrolabeBanner (C-030 astrolabe)
	var astro_banner := EXPEDITION_CHROME.GoalAstrolabeBanner.new()
	astro_banner.position = Vector2(20, 316)
	astro_banner.size = Vector2(760, 44)
	view.add_child(astro_banner)
	astro_banner.sync_goals([
		{"key": "main:pilgrimage", "complete": false, "entry": {"record_kind": "main"}},
		{"key": "quest:bell_keeper", "complete": true, "entry": {"record_kind": "quest"}},
		{"key": "contract:canal_01", "complete": false, "entry": {"record_kind": "contract"}},
	], ["main:pilgrimage", "contract:canal_01"], true, "main:pilgrimage", 0)

	# 8. AtlasDirectoryBanner (C-031 8x2 glyphs)
	var atlas_banner := EXPEDITION_CHROME.AtlasDirectoryBanner.new()
	atlas_banner.position = Vector2(20, 368)
	atlas_banner.size = Vector2(760, 42)
	view.add_child(atlas_banner)
	var all_rows := [
		{"kind": "room"}, {"kind": "gate"}, {"kind": "shortcut"},
		{"kind": "hazard"}, {"kind": "pin"}, {"kind": "clue"}, {"kind": "exit"},
	]
	atlas_banner.sync_directory(all_rows, [{"kind": "gate"}], "gate")

	# 9. PracticeMasteryBanner (C-032 rack + locked/learned/mastery)
	var practice_banner := PRACTICE_CHROME.PracticeMasteryBanner.new()
	practice_banner.position = Vector2(20, 418)
	practice_banner.size = Vector2(760, 44)
	view.add_child(practice_banner)
	practice_banner.sync_state({
		"courses": [
			{"id": "c1", "unlocked": true, "completed": true, "selected": false, "active": false},
			{"id": "c2", "unlocked": true, "completed": false, "selected": true, "active": true},
			{"id": "c3", "unlocked": false, "completed": false, "selected": false, "active": false},
		],
		"selected_course_id": "c2",
		"rack_nearby": true,
		"session_active": true,
		"active_course_id": "c2",
		"active_seconds": 4.2,
		"pending_save": false,
	})

	# 10. DifficultyOathBanner (C-033 oath)
	var oath_banner := SUBDIALOG_CHROME.DifficultyOathBanner.new()
	oath_banner.position = Vector2(20, 470)
	oath_banner.size = Vector2(380, 44)
	view.add_child(oath_banner)
	oath_banner.sync_tier("harsh", ["gentle", "standard", "harsh"])

	# 11. DisplayCalibrationBanner (C-033 prism)
	var prism_banner := SUBDIALOG_CHROME.DisplayCalibrationBanner.new()
	prism_banner.position = Vector2(416, 470)
	prism_banner.size = Vector2(380, 42)
	view.add_child(prism_banner)
	prism_banner.sync_display("protan", 60, true, true)

	# 12. InquiryThreadBanner (C-034 inquiry)
	var inquiry_banner := SUBDIALOG_CHROME.InquiryThreadBanner.new()
	inquiry_banner.position = Vector2(20, 522)
	inquiry_banner.size = Vector2(650, 42)
	view.add_child(inquiry_banner)
	inquiry_banner.sync_thread(2, 4)

	# 13. ReceiptLedgerBanner (C-034 receipt)
	var receipt_banner := SUBDIALOG_CHROME.ReceiptLedgerBanner.new()
	receipt_banner.position = Vector2(20, 572)
	receipt_banner.size = Vector2(880, 44)
	view.add_child(receipt_banner)
	receipt_banner.sync_ledger(
		{"rows": [{"sequence": 1}, {"sequence": 2}], "dropped": 0, "problem": ""},
		[{"sequence": 1}],
		{"sequence": 1, "currency_delta": -18, "spent": true, "received": true, "items": [{"delta": 2}]}
	)

	# 14. SettingsCalibratorChrome (C-029 rail + tuning_fork + stick hallmark) in dedicated mini-check below.
	await _sync_draw(real_gl)
	await _sync_draw(real_gl)

	var want_art := not fallback_mode
	_check(bool(plaque.get("used_hand_drawn_art")) == want_art, "%s AchievementPlaque used_hand_drawn_art==%s" % [tag, str(want_art)])
	_check(save_banner.used_hand_drawn_art == want_art and save_banner.last_primitive_count > 0 and save_banner.last_primitive_count < 60,
		"%s SaveSlotSealBanner art=%s prims=%d < 60" % [tag, str(want_art), save_banner.last_primitive_count])
	_check(bell_banner.used_hand_drawn_art == want_art and bell_banner.last_primitive_count > 0 and bell_banner.last_primitive_count < 60,
		"%s BellRoadNetworkBanner art=%s prims=%d < 60" % [tag, str(want_art), bell_banner.last_primitive_count])
	_check(tally_banner.used_hand_drawn_art == want_art and tally_banner.last_primitive_count > 0 and tally_banner.last_primitive_count < 60,
		"%s AchievementTallyBanner art=%s prims=%d < 60" % [tag, str(want_art), tally_banner.last_primitive_count])
	_check(stick_meter.used_hand_drawn_art == want_art and stick_meter.last_primitive_count > 0 and stick_meter.last_primitive_count < 65,
		"%s StickResponseMeter art=%s prims=%d < 65" % [tag, str(want_art), stick_meter.last_primitive_count])
	_check(itin_banner.used_hand_drawn_art == want_art and itin_banner.last_primitive_count > 0 and itin_banner.last_primitive_count < 55,
		"%s ItineraryChainBanner art=%s prims=%d < 55" % [tag, str(want_art), itin_banner.last_primitive_count])
	_check(astro_banner.used_hand_drawn_art == want_art and astro_banner.last_primitive_count > 0 and astro_banner.last_primitive_count < 55,
		"%s GoalAstrolabeBanner art=%s prims=%d < 55" % [tag, str(want_art), astro_banner.last_primitive_count])
	_check(atlas_banner.used_hand_drawn_art == want_art and atlas_banner.last_primitive_count > 0 and atlas_banner.last_primitive_count < 55,
		"%s AtlasDirectoryBanner art=%s prims=%d < 55" % [tag, str(want_art), atlas_banner.last_primitive_count])
	_check(practice_banner.used_hand_drawn_art == want_art and practice_banner.last_primitive_count > 0,
		"%s PracticeMasteryBanner art=%s prims=%d" % [tag, str(want_art), practice_banner.last_primitive_count])
	_check(oath_banner.used_hand_drawn_art == want_art and oath_banner.last_primitive_count > 0 and oath_banner.last_primitive_count < 50,
		"%s DifficultyOathBanner art=%s prims=%d < 50" % [tag, str(want_art), oath_banner.last_primitive_count])
	_check(prism_banner.used_hand_drawn_art == want_art and prism_banner.last_primitive_count > 0 and prism_banner.last_primitive_count < 50,
		"%s DisplayCalibrationBanner art=%s prims=%d < 50" % [tag, str(want_art), prism_banner.last_primitive_count])
	_check(inquiry_banner.used_hand_drawn_art == want_art and inquiry_banner.last_primitive_count > 0 and inquiry_banner.last_primitive_count < 50,
		"%s InquiryThreadBanner art=%s prims=%d < 50" % [tag, str(want_art), inquiry_banner.last_primitive_count])
	_check(receipt_banner.used_hand_drawn_art == want_art and receipt_banner.last_primitive_count > 0 and receipt_banner.last_primitive_count < 50,
		"%s ReceiptLedgerBanner art=%s prims=%d < 50" % [tag, str(want_art), receipt_banner.last_primitive_count])

	# Verify PracticeMasteryBanner rack_nearby adds warm aura primitives over cold iron.
	var lit_practice_prims := practice_banner.last_primitive_count
	practice_banner.sync_state({"courses": [], "rack_nearby": false, "session_active": false})
	await _sync_draw(real_gl)
	_check(lit_practice_prims > practice_banner.last_primitive_count,
		"%s PracticeMasteryBanner lit lantern has more primitives than cold iron (%d > %d)" % [tag, lit_practice_prims, practice_banner.last_primitive_count])

	# Re-restore lit practice banner before OpenGL3 capture so hydrated vs fallback compares rich states.
	practice_banner.sync_state({
		"courses": [
			{"id": "c1", "unlocked": true, "completed": true, "selected": false, "active": false},
			{"id": "c2", "unlocked": true, "completed": false, "selected": true, "active": true},
		],
		"selected_course_id": "c2",
		"rack_nearby": true,
		"session_active": true,
		"active_course_id": "c2",
		"active_seconds": 4.2,
	})
	await _sync_draw(real_gl)

	var capture: Image = null
	if real_gl:
		capture = view.get_texture().get_image()
		_check(_sample_non_bg(capture, bg_col, Rect2i(20, 14, 690, 52)) >= 1200, "%s OpenGL3 renders SaveSlotSealBanner" % tag)
		_check(_sample_non_bg(capture, bg_col, Rect2i(20, 74, 740, 50)) >= 1200, "%s OpenGL3 renders BellRoadNetworkBanner" % tag)
		_check(_sample_non_bg(capture, bg_col, Rect2i(780, 14, 460, 46)) >= 800, "%s OpenGL3 renders AchievementTallyBanner" % tag)
		_check(_sample_non_bg(capture, bg_col, Rect2i(20, 134, 660, 120)) >= 2500, "%s OpenGL3 renders StickResponseMeter" % tag)
		_check(_sample_non_bg(capture, bg_col, Rect2i(20, 264, 760, 44)) >= 1000, "%s OpenGL3 renders ItineraryChainBanner" % tag)
		_check(_sample_non_bg(capture, bg_col, Rect2i(20, 316, 760, 44)) >= 1000, "%s OpenGL3 renders GoalAstrolabeBanner" % tag)
		_check(_sample_non_bg(capture, bg_col, Rect2i(20, 368, 760, 42)) >= 1000, "%s OpenGL3 renders AtlasDirectoryBanner" % tag)
		_check(_sample_non_bg(capture, bg_col, Rect2i(20, 418, 760, 44)) >= 1000, "%s OpenGL3 renders PracticeMasteryBanner" % tag)
		_check(_sample_non_bg(capture, bg_col, Rect2i(20, 470, 380, 44)) >= 600, "%s OpenGL3 renders DifficultyOathBanner" % tag)
		_check(_sample_non_bg(capture, bg_col, Rect2i(416, 470, 380, 42)) >= 600, "%s OpenGL3 renders DisplayCalibrationBanner" % tag)
		_check(_sample_non_bg(capture, bg_col, Rect2i(20, 522, 650, 42)) >= 800, "%s OpenGL3 renders InquiryThreadBanner" % tag)
		_check(_sample_non_bg(capture, bg_col, Rect2i(20, 572, 880, 44)) >= 1000, "%s OpenGL3 renders ReceiptLedgerBanner" % tag)

	view.queue_free()
	await process_frame
	await process_frame
	return capture


func _verify_settings_chrome_and_dialog_icons(real_gl: bool) -> void:
	# 1. SettingsCalibratorChrome hydrated vs fallback + zero extra Control children + motion freeze.
	var view := SubViewport.new()
	view.size = Vector2i(1040, 640)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var bg_col := Color("091014")
	var bg := ColorRect.new()
	bg.size = Vector2(1040, 640)
	bg.color = bg_col
	view.add_child(bg)

	var chrome := SETTINGS_CHROME.new()
	chrome.position = Vector2(15, 10)
	chrome.size = Vector2(1010, 618)
	view.add_child(chrome)
	chrome.set_audio_state(1, [90.0, 70.0, 55.0, 40.0])
	chrome.set_accessibility_ratios([0.5, 0.5, 0.75, 0.25, 1.0])
	_check(chrome.get_child_count() == 0 and chrome.mouse_filter == Control.MOUSE_FILTER_IGNORE and chrome.focus_mode == Control.FOCUS_NONE,
		"SettingsCalibratorChrome adds zero child controls and ignores mouse/focus")

	DESK_ART.set_fallback_override(false)
	chrome.queue_redraw()
	await _sync_draw(real_gl)
	await _sync_draw(real_gl)
	_check(chrome.used_hand_drawn_art and chrome.last_primitive_count > 0 and chrome.last_primitive_count < 65,
		"hydrated SettingsCalibratorChrome renders C-029 under 65 primitives (%d)" % chrome.last_primitive_count)
	var img_hydrated: Image = view.get_texture().get_image() if real_gl else null

	DESK_ART.set_fallback_override(true)
	chrome.queue_redraw()
	await _sync_draw(real_gl)
	await _sync_draw(real_gl)
	_check(not chrome.used_hand_drawn_art and chrome.last_primitive_count > 0 and chrome.last_primitive_count < 65,
		"fallback SettingsCalibratorChrome degrades cleanly under 65 primitives (%d)" % chrome.last_primitive_count)
	var img_fallback: Image = view.get_texture().get_image() if real_gl else null

	if real_gl:
		_check(_sample_non_bg(img_hydrated, bg_col, Rect2i(37, 108, 965, 280)) >= 2000,
			"hydrated SettingsCalibratorChrome renders dual-well brass filigree in OpenGL3")
		_check(_images_differ(img_hydrated, img_fallback, Rect2i(37, 108, 965, 280)),
			"SettingsCalibratorChrome hydrated C-029 pixels visibly enrich procedural fallback")

	# Verify DECORATIVE_MOTION freeze on SettingsCalibratorChrome.
	var saved_motion := MOTION.enabled
	MOTION.enabled = false
	var before_elapsed := chrome.pulse_elapsed
	_check(not chrome.step_motion(0.05) and is_equal_approx(chrome.pulse_elapsed, before_elapsed),
		"SettingsCalibratorChrome freezes motion cleanly when DECORATIVE_MOTION is disabled")
	MOTION.enabled = saved_motion

	view.queue_free()
	await process_frame
	await process_frame

	# 2. AchievementsDialog C-011 ItemList icons (hydrated vs fallback).
	var shell := MinimalShellStub.new()
	root.add_child(shell)
	await process_frame
	var ach_desk := ACH_DIALOG.new()
	ach_desk.name = "AchievementsDesk"
	shell.add_child(ach_desk)
	ach_desk.setup(shell)
	DESK_ART.set_fallback_override(false)
	ach_desk.open()
	await process_frame
	_check(is_instance_valid(ach_desk.list) and ach_desk.list.item_count > 0 and ach_desk.list.get_item_icon(0) != null,
		"hydrated AchievementsDialog assigns C-011 seal icons to list rows")
	DESK_ART.set_fallback_override(true)
	ach_desk.open()
	await process_frame
	_check(ach_desk.list.get_item_icon(0) == null,
		"fallback AchievementsDialog clears row icons cleanly without errors")
	ach_desk.window.hide()
	shell.queue_free()
	await process_frame

	# 3. SaveDesk overview & ShrineReturnDialog station C-028 icons (hydrated vs fallback).
	var desk := SAVE_DESK.new()
	root.add_child(desk)
	desk.overview_list = ItemList.new()
	desk.add_child(desk.overview_list)
	desk.overview_rows = [
		{"slot": 1, "current": true, "primary": {"exists": true, "valid": true}},
		{"slot": 2, "current": false, "primary": {"exists": true, "valid": true}},
		{"slot": 3, "current": false, "primary": {"exists": false, "valid": false}},
	]
	for idx in 3:
		desk.overview_list.add_item("槽%d" % (idx + 1))
	DESK_ART.set_fallback_override(false)
	desk._apply_overview_icons()
	_check(desk.overview_list.get_item_icon(0) != null and desk.overview_list.get_item_icon(1) != null and desk.overview_list.get_item_icon(2) != null,
		"hydrated SaveDesk overview assigns C-028 locket icons to all 3 slots")
	DESK_ART.set_fallback_override(true)
	desk._apply_overview_icons()
	_check(desk.overview_list.get_item_icon(0) == null,
		"fallback SaveDesk overview clears slot icons cleanly")
	desk.queue_free()

	var station_list := ItemList.new()
	root.add_child(station_list)
	station_list.add_item("苔钟庭 · 钟龛")
	station_list.add_item("铸雨渠 · 钟龛")
	var rows := [{"region": "demo_ch01_moss_bell_court"}, {"region": "demo_ch02_rain_foundry_canal"}]
	DESK_ART.set_fallback_override(false)
	SHRINE_DIALOG._apply_station_icons(station_list, null, rows)
	_check(station_list.get_item_icon(0) != null and station_list.get_item_icon(1) != null,
		"hydrated ShrineReturnDialog assigns C-028 icons to station rows")
	DESK_ART.set_fallback_override(true)
	SHRINE_DIALOG._apply_station_icons(station_list, null, rows)
	_check(station_list.get_item_icon(0) == null,
		"fallback ShrineReturnDialog clears station icons cleanly")
	station_list.queue_free()
	await process_frame
	DESK_ART.set_fallback_override(false)


func _run() -> void:
	var real_gl := DisplayServer.get_name() != "headless"
	var saved_motion := MOTION.enabled
	MOTION.enabled = false

	_verify_static_hygiene()
	_verify_eight_sheets_and_36_slices()

	var img_hydrated := await _render_banner_stage(real_gl, false)
	var img_fallback := await _render_banner_stage(real_gl, true)
	if real_gl:
		for pair in [
			["SaveSlotSealBanner", Rect2i(20, 14, 690, 52)],
			["BellRoadNetworkBanner", Rect2i(20, 74, 740, 50)],
			["AchievementTallyBanner", Rect2i(780, 14, 460, 46)],
			["StickResponseMeter", Rect2i(20, 134, 660, 120)],
			["ItineraryChainBanner", Rect2i(20, 264, 760, 44)],
			["GoalAstrolabeBanner", Rect2i(20, 316, 760, 44)],
			["AtlasDirectoryBanner", Rect2i(20, 368, 760, 42)],
			["PracticeMasteryBanner", Rect2i(20, 418, 760, 44)],
			["DifficultyOathBanner", Rect2i(20, 470, 380, 44)],
			["DisplayCalibrationBanner", Rect2i(416, 470, 380, 42)],
			["InquiryThreadBanner", Rect2i(20, 522, 650, 42)],
			["ReceiptLedgerBanner", Rect2i(20, 572, 880, 44)],
		]:
			_check(_images_differ(img_hydrated, img_fallback, pair[1] as Rect2i),
				"OpenGL3 hydrated C-011/C-028..C-034 pixels visibly differ from procedural fallback for " + String(pair[0]))

	await _verify_settings_chrome_and_dialog_icons(real_gl)

	# Leave at least one sheet cached before quit so root.tree_exiting one-shot
	# cleanup proves zero Leaked instance / resources still in use under --verbose.
	DESK_ART.set_fallback_override(false)
	_check(DESK_ART.achievement_sheet() != null, "sheet stays cached until root.tree_exiting auto-cleanup")

	MOTION.enabled = saved_motion
	await process_frame
	_check(await RETIRE.drain(self), "audio retirement drains cleanly")

	if failures == 0:
		print("R21_RELIQUARY_SANCTUM_DIALOGS_ART_VALIDATION_PASS checks=%d failures=0" % checks)
	else:
		print("R21_RELIQUARY_SANCTUM_DIALOGS_ART_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures])
	quit(0 if failures == 0 else 1)
