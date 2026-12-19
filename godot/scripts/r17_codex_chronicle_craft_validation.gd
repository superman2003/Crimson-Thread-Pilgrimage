extends SceneTree
## WP-R17-3 craft validation:
## - CreditsMemorialHeader across all/category/empty/error states (< 50 GLES3 non-AA primitives)
## - KnownWishVotiveBanner across empty/mixed/filtered/complete 6-region states & spare-proof ward
## - ResourceApothecaryBanner across currency/thread/shortfall/empty states & 4 purpose medallions
## - ProfileSignetBanner across 0/6 empty, matched, changed-delta, and conflict-error states
## - Default name set in _init() (never overwritten in _ready()), non-interactive & focus invariants
## - decorative_motion.gd freeze contract across all 4 banners
## - Production World integration: 0 extra controls before open, viewport fit at 1280x720 & 960x540,
##   live model sync, and leak-free audio retirement.

const CHROME := preload("res://scripts/codex_chronicle_chrome.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const CODEC := preload("res://scripts/settings_profile_codec.gd")
const READY := preload("res://scripts/world_ready_validation_helper.gd")
const RETIREMENT := preload("res://scripts/audio_retirement.gd")
const AUDIO := preload("res://scripts/audio_director.gd")

const SAVE_FIXTURE := "user://r17_codex_chronicle_fixture.json"
const PROFILE_SCOPE := "r17_codex_chronicle_profiles"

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


func force_render_frame() -> void:
	await process_frame
	if DisplayServer.get_name() != "headless":
		RenderingServer.force_draw(false)
		await process_frame


func capture_region() -> Image:
	if DisplayServer.get_name() == "headless":
		return null
	var tex := root.get_texture()
	return tex.get_image() if tex != null else null


func image_non_uniform(image: Image, region: Rect2i) -> bool:
	if image == null or image.is_empty():
		return false
	var clipped := region.intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	if clipped.size.x <= 0 or clipped.size.y <= 0:
		return false
	var first := image.get_pixel(clipped.position.x, clipped.position.y)
	for y in range(clipped.position.y, clipped.position.y + clipped.size.y, 2):
		for x in range(clipped.position.x, clipped.position.x + clipped.size.x, 2):
			if image.get_pixel(x, y) != first:
				return true
	return false


func image_differs(a: Image, b: Image, region: Rect2i) -> bool:
	if a == null or b == null or a.get_size() != b.get_size():
		return false
	var clipped := region.intersection(Rect2i(Vector2i.ZERO, a.get_size()))
	for y in range(clipped.position.y, clipped.position.y + clipped.size.y, 2):
		for x in range(clipped.position.x, clipped.position.x + clipped.size.x, 2):
			if a.get_pixel(x, y) != b.get_pixel(x, y):
				return true
	return false


func check_window_fit(win: Window, label: String) -> void:
	var screen := root.get_visible_rect()
	var rect := Rect2(Vector2(win.position), Vector2(win.size))
	check(screen.encloses(rect), "%s fits viewport (%s in %s)" % [label, rect, screen])


func run() -> void:
	root.size = Vector2i(1280, 720)
	root.gui_embed_subwindows = true

	await unit_banner_checks()
	await decorative_motion_freeze_checks()
	await production_world_checks()

	var tag := "R17_CODEX_CHRONICLE_CRAFT_VALIDATION_PASS" if failures == 0 else "R17_CODEX_CHRONICLE_CRAFT_VALIDATION_FAIL"
	print("%s checks=%d failures=%d" % [tag, checks, failures])
	quit(0 if failures == 0 else 1)


func unit_banner_checks() -> void:
	var saved_motion := MOTION.enabled
	MOTION.enabled = false

	var stage := Control.new()
	stage.size = Vector2(960, 540)
	root.add_child(stage)

	# 1. CreditsMemorialHeader: default name in _init(), rename safety across _ready(), states & GL pixels.
	var credits_probe := CHROME.CreditsMemorialHeader.new()
	check(String(credits_probe.name) == "CreditsMemorialHeader", "CreditsMemorialHeader sets default name in _init()")
	credits_probe.name = "CustomCreditsBanner"
	stage.add_child(credits_probe)
	await frames(1)
	check(String(credits_probe.name) == "CustomCreditsBanner", "CreditsMemorialHeader does not overwrite name in _ready()")
	credits_probe.queue_free()

	var credits := CHROME.CreditsMemorialHeader.new()
	credits.position = Vector2(20, 20)
	credits.size = Vector2(880, 42)
	stage.add_child(credits)
	check(credits.mouse_filter == Control.MOUSE_FILTER_IGNORE and credits.focus_mode == Control.FOCUS_NONE,
		"CreditsMemorialHeader ignores mouse and never steals focus")

	credits.sync_chronicle(0, 20, 20, 0, false, false)
	await force_render_frame()
	var img_credits_all := capture_region()
	check(credits.active_filter_key() == "all" and credits.last_primitive_count > 0 and credits.last_primitive_count < 50,
		"CreditsMemorialHeader all-entries renders under 50 primitives (%d)" % credits.last_primitive_count)

	credits.sync_chronicle(2, 3, 20, 1, true, false)
	await force_render_frame()
	var img_credits_filtered := capture_region()
	check(credits.active_filter_key() == "engine" and credits.last_primitive_count > 0 and credits.last_primitive_count < 50,
		"CreditsMemorialHeader filtered state renders under 50 primitives (%d)" % credits.last_primitive_count)

	credits.sync_chronicle(0, 0, 20, -1, true, true)
	await force_render_frame()
	var img_credits_err := capture_region()
	check(credits.has_error and credits.last_primitive_count > 0 and credits.last_primitive_count < 50,
		"CreditsMemorialHeader error state renders under 50 primitives (%d)" % credits.last_primitive_count)

	if img_credits_all != null:
		var r_credits := Rect2i(20, 20, 880, 42)
		check(image_non_uniform(img_credits_all, r_credits), "CreditsMemorialHeader draws non-uniform OpenGL3 pixels")
		check(image_differs(img_credits_all, img_credits_filtered, r_credits) and image_differs(img_credits_filtered, img_credits_err, r_credits),
			"CreditsMemorialHeader renders distinct OpenGL3 pixels across all/filtered/error states")

	# 2. KnownWishVotiveBanner: default name, 6-region wax rack, lead gauge & spare-proof clasp.
	var wish_probe := CHROME.KnownWishVotiveBanner.new()
	check(String(wish_probe.name) == "KnownWishVotiveBanner", "KnownWishVotiveBanner sets default name in _init()")
	wish_probe.name = "CustomWishBanner"
	stage.add_child(wish_probe)
	await frames(1)
	check(String(wish_probe.name) == "CustomWishBanner", "KnownWishVotiveBanner does not overwrite name in _ready()")
	wish_probe.queue_free()

	var wish := CHROME.KnownWishVotiveBanner.new()
	wish.position = Vector2(20, 76)
	wish.size = Vector2(880, 42)
	stage.add_child(wish)
	check(wish.mouse_filter == Control.MOUSE_FILTER_IGNORE and wish.focus_mode == Control.FOCUS_NONE,
		"KnownWishVotiveBanner ignores mouse and never steals focus")

	wish.sync_manifest({"ok": true, "rows": []}, [], "", "", 0, false)
	await force_render_frame()
	var img_wish_empty := capture_region()
	check(wish.total_known == 0 and is_equal_approx(wish.lead_ratio(), 0.0) and wish.last_primitive_count > 0 and wish.last_primitive_count < 50,
		"KnownWishVotiveBanner empty state renders under 50 primitives (%d)" % wish.last_primitive_count)

	var mixed_rows := [
		{"key": "ch01:a", "region_id": "demo_ch01_moss_bell_court", "complete": false, "ready": true},
		{"key": "ch02:b", "region_id": "demo_ch02_rain_foundry_canal", "complete": false, "ready": false},
		{"key": "ch03:c", "region_id": "demo_ch03_saltwhite_archive", "complete": true, "ready": false},
	]
	wish.sync_manifest({"ok": true, "rows": mixed_rows}, [mixed_rows[0]], "ch01:a", "demo_ch01_moss_bell_court", 1, true)
	await force_render_frame()
	var img_wish_mixed := capture_region()
	check(wish.region_states[0] == "ready" and wish.region_states[1] == "pending" and wish.region_states[2] == "complete" and wish.region_states[5] == "unknown",
		"KnownWishVotiveBanner tracks per-region wax rack states accurately")
	check(wish.highlighted_region == 0 and wish.preserve_proof and wish.last_primitive_count > 0 and wish.last_primitive_count < 50,
		"KnownWishVotiveBanner mixed state renders under 50 primitives (%d)" % wish.last_primitive_count)

	var all_done_rows: Array = []
	for rid in CHROME.SIX_REGIONS:
		all_done_rows.append({"key": rid + ":done", "region_id": rid, "complete": true, "ready": false})
	wish.sync_manifest({"ok": true, "rows": all_done_rows}, all_done_rows, "", "", 3, false)
	await force_render_frame()
	var img_wish_done := capture_region()
	check(is_equal_approx(wish.lead_ratio(), 1.0) and wish.completed_count == 6 and wish.last_primitive_count > 0 and wish.last_primitive_count < 50,
		"KnownWishVotiveBanner all-six-regions complete stays under 50 primitives (%d)" % wish.last_primitive_count)

	if img_wish_empty != null:
		var r_wish := Rect2i(20, 76, 880, 42)
		check(image_non_uniform(img_wish_mixed, r_wish), "KnownWishVotiveBanner draws non-uniform OpenGL3 pixels")
		check(image_differs(img_wish_empty, img_wish_mixed, r_wish) and image_differs(img_wish_mixed, img_wish_done, r_wish),
			"KnownWishVotiveBanner renders distinct OpenGL3 pixels across empty/mixed/complete states")

	# 3. ResourceApothecaryBanner: mortar, amber-resin scale tilt & 4 purpose category medallions.
	var apoth_probe := CHROME.ResourceApothecaryBanner.new()
	check(String(apoth_probe.name) == "ResourceApothecaryBanner", "ResourceApothecaryBanner sets default name in _init()")
	apoth_probe.name = "CustomApothBanner"
	stage.add_child(apoth_probe)
	await frames(1)
	check(String(apoth_probe.name) == "CustomApothBanner", "ResourceApothecaryBanner does not overwrite name in _ready()")
	apoth_probe.queue_free()

	check(CHROME.ResourceApothecaryBanner.classify_use({"id": "recipe_passive_a"}) == "craft", "Apothecary classifies passive recipe as craft")
	check(CHROME.ResourceApothecaryBanner.classify_use({"id": "tool_shard"}) == "exchange", "Apothecary classifies tool resupply as exchange")
	check(CHROME.ResourceApothecaryBanner.classify_use({"id": "recipe_branch_cleave_a"}) == "upgrade", "Apothecary classifies skill branch recipe as upgrade")
	check(CHROME.ResourceApothecaryBanner.classify_use({"id": "heal"}) == "quest", "Apothecary classifies thread heal ritual as quest")

	var apoth := CHROME.ResourceApothecaryBanner.new()
	apoth.position = Vector2(20, 132)
	apoth.size = Vector2(880, 42)
	stage.add_child(apoth)
	check(apoth.mouse_filter == Control.MOUSE_FILTER_IGNORE and apoth.focus_mode == Control.FOCUS_NONE,
		"ResourceApothecaryBanner ignores mouse and never steals focus")

	var sample_report := {
		"ok": true,
		"rows": [
			{"id": "currency", "count": 240},
			{"id": "thread", "count": 75, "maximum": 100},
			{"id": "moss_chitin", "count": 1},
		],
		"uses": [
			{"id": "recipe_passive_a", "currency": 40, "materials": {"moss_chitin": {"required": 2, "owned": 1}}, "ready": true},
			{"id": "tool_shard", "currency": 8, "materials": {"moss_chitin": {"required": 1, "owned": 1}}, "ready": true},
			{"id": "recipe_branch_cleave_a", "currency": 100, "materials": {"moss_chitin": {"required": 4, "owned": 1}}, "ready": false},
			{"id": "heal", "thread": 60, "ready": true},
			{"id": "skill_cleave", "thread": 30, "ready": true},
		],
	}
	apoth.sync_apothecary(sample_report, {"id": "currency", "count": 240, "pending_uses": 3, "ready_uses": 2, "short_uses": 0, "largest_shortfall": 0}, false, 3)
	await force_render_frame()
	var img_apoth_resin := capture_region()
	check(apoth.balance_tilt() > 0.0 and int(apoth.category_counts["craft"]) == 1 and int(apoth.category_counts["exchange"]) == 1 and int(apoth.category_counts["upgrade"]) == 1,
		"ResourceApothecaryBanner populates craft/exchange/upgrade medallions and positive scale tilt")
	check(apoth.last_primitive_count > 0 and apoth.last_primitive_count < 50,
		"ResourceApothecaryBanner resin state renders under 50 primitives (%d)" % apoth.last_primitive_count)

	apoth.sync_apothecary(sample_report, {"id": "thread", "count": 75, "maximum": 100, "pending_uses": 2, "ready_uses": 2, "short_uses": 0, "largest_shortfall": 0}, false, 3)
	await force_render_frame()
	var img_apoth_thread := capture_region()
	check(int(apoth.category_counts["quest"]) == 2 and apoth.last_primitive_count > 0 and apoth.last_primitive_count < 50,
		"ResourceApothecaryBanner thread state lights quest medallion under 50 primitives (%d)" % apoth.last_primitive_count)

	apoth.sync_apothecary(sample_report, {"id": "moss_chitin", "count": 1, "pending_uses": 3, "ready_uses": 0, "short_uses": 2, "largest_shortfall": 3}, false, 3)
	await force_render_frame()
	var img_apoth_short := capture_region()
	check(apoth.balance_tilt() < 0.0 and apoth.last_primitive_count > 0 and apoth.last_primitive_count < 50,
		"ResourceApothecaryBanner shortfall state tilts negatively under 50 primitives (%d)" % apoth.last_primitive_count)

	if img_apoth_resin != null:
		var r_apoth := Rect2i(20, 132, 880, 42)
		check(image_non_uniform(img_apoth_resin, r_apoth), "ResourceApothecaryBanner draws non-uniform OpenGL3 pixels")
		check(image_differs(img_apoth_resin, img_apoth_thread, r_apoth) and image_differs(img_apoth_thread, img_apoth_short, r_apoth),
			"ResourceApothecaryBanner renders distinct OpenGL3 pixels across resin/thread/shortfall states")

	# 4. ProfileSignetBanner: carved wax-signet 6-slot rack, active crest & comparison delta status.
	var signet_probe := CHROME.ProfileSignetBanner.new()
	check(String(signet_probe.name) == "ProfileSignetBanner", "ProfileSignetBanner sets default name in _init()")
	signet_probe.name = "CustomSignetBanner"
	stage.add_child(signet_probe)
	await frames(1)
	check(String(signet_probe.name) == "CustomSignetBanner", "ProfileSignetBanner does not overwrite name in _ready()")
	signet_probe.queue_free()

	var signet := CHROME.ProfileSignetBanner.new()
	signet.position = Vector2(20, 188)
	signet.size = Vector2(880, 42)
	stage.add_child(signet)
	check(signet.mouse_filter == Control.MOUSE_FILTER_IGNORE and signet.focus_mode == Control.FOCUS_NONE,
		"ProfileSignetBanner ignores mouse and never steals focus")

	signet.sync_profiles(0, -1, 0, 0, false, 0)
	await force_render_frame()
	var img_signet_empty := capture_region()
	check(signet.delta_state == "empty" and not signet.can_compare and signet.last_primitive_count > 0 and signet.last_primitive_count < 50,
		"ProfileSignetBanner empty state renders under 50 primitives (%d)" % signet.last_primitive_count)

	signet.sync_profiles(1, 0, 1, 0, true, 0)
	await force_render_frame()
	var img_signet_matched := capture_region()
	check(signet.delta_state == "matched" and not signet.can_compare and signet.last_primitive_count > 0 and signet.last_primitive_count < 50,
		"ProfileSignetBanner matched state renders under 50 primitives (%d)" % signet.last_primitive_count)

	signet.sync_profiles(4, 2, 2, 5, true, 0)
	await force_render_frame()
	var img_signet_changed := capture_region()
	check(signet.delta_state == "changed" and signet.can_compare and signet.last_primitive_count > 0 and signet.last_primitive_count < 50,
		"ProfileSignetBanner changed-delta state renders under 50 primitives (%d)" % signet.last_primitive_count)

	signet.sync_profiles(6, 5, 3, 0, false, 1)
	await force_render_frame()
	var img_signet_err := capture_region()
	check(signet.delta_state == "error" and signet.can_compare and signet.last_primitive_count > 0 and signet.last_primitive_count < 50,
		"ProfileSignetBanner conflict-error state renders under 50 primitives (%d)" % signet.last_primitive_count)

	if img_signet_empty != null:
		var r_signet := Rect2i(20, 188, 880, 42)
		check(image_non_uniform(img_signet_changed, r_signet), "ProfileSignetBanner draws non-uniform OpenGL3 pixels")
		check(image_differs(img_signet_empty, img_signet_matched, r_signet) and image_differs(img_signet_matched, img_signet_changed, r_signet) and image_differs(img_signet_changed, img_signet_err, r_signet),
			"ProfileSignetBanner renders distinct OpenGL3 pixels across empty/matched/changed/error states")

	stage.queue_free()
	await frames(2)
	MOTION.enabled = saved_motion


func decorative_motion_freeze_checks() -> void:
	var saved_motion := MOTION.enabled
	var stage := Control.new()
	stage.size = Vector2(960, 540)
	root.add_child(stage)

	var credits := CHROME.CreditsMemorialHeader.new()
	credits.size = Vector2(880, 42)
	stage.add_child(credits)
	credits.sync_chronicle(0, 10, 20, 2, false, false)

	var wish := CHROME.KnownWishVotiveBanner.new()
	wish.size = Vector2(880, 42)
	stage.add_child(wish)
	wish.sync_manifest({"ok": true, "rows": [{"key": "a", "region_id": "demo_ch01_moss_bell_court", "complete": false, "ready": true}]}, [], "a", "", 0, false)

	var apoth := CHROME.ResourceApothecaryBanner.new()
	apoth.size = Vector2(880, 42)
	stage.add_child(apoth)
	apoth.sync_apothecary({"ok": true, "rows": [{"id": "currency", "count": 50}], "uses": []}, {"id": "currency", "count": 50, "pending_uses": 1, "ready_uses": 1, "short_uses": 0, "largest_shortfall": 0}, false, 1)

	var signet := CHROME.ProfileSignetBanner.new()
	signet.size = Vector2(880, 42)
	stage.add_child(signet)
	signet.sync_profiles(2, 0, 0, 2, true, 0)

	var banners: Array[Control] = [credits, wish, apoth, signet]

	MOTION.enabled = true
	await frames(2)
	for _step in range(4):
		for b in banners:
			b._process(0.05)
	for b in banners:
		check(b.motion_redraws > 0, "%s animates when DECORATIVE_MOTION is enabled (%d)" % [String(b.name), b.motion_redraws])

	MOTION.enabled = false
	var snap_redraws: Array[int] = []
	var snap_phases: Array[float] = []
	for b in banners:
		snap_redraws.append(b.motion_redraws)
		snap_phases.append(b.pulse_phase)
	await frames(4)
	for _step in range(4):
		for b in banners:
			b._process(0.05)
	for idx in range(banners.size()):
		var b := banners[idx]
		check(b.motion_redraws == snap_redraws[idx] and is_equal_approx(b.pulse_phase, snap_phases[idx]),
			"%s freezes cleanly when DECORATIVE_MOTION is disabled" % String(b.name))

	stage.queue_free()
	await frames(2)
	MOTION.enabled = saved_motion


func production_world_checks() -> void:
	var world: Node = load("res://scenes/World.tscn").instantiate()
	world.world_resume = false
	world.world_save_path = SAVE_FIXTURE
	root.add_child(world)
	await READY.wait_for(world)
	if world.player == null:
		check(false, "World became ready")
		world.queue_free()
		return
	for _i in range(4):
		await physics_frame
	world.set_process(false)
	world.player.set_physics_process(false)
	for enemy in get_nodes_in_group("enemy"):
		enemy.set_physics_process(false)

	var ui: Control = world.ui_shell
	var credits_desk: Node = ui.get_node_or_null("CreditsReader")
	var profiles_desk: Node = ui.get_node_or_null("SettingsProfilesDesk")
	var purpose_dialog: AcceptDialog = ui.get_node_or_null("ResourcePurposeWindow") as AcceptDialog
	var goal_desk: Node = ui.get_node_or_null("GoalDesk")

	# Zero extra controls before opening dialogs.
	check(credits_desk != null and credits_desk.window == null, "CreditsReader builds lazily on first open (0 upfront ui.settings controls)")
	check(profiles_desk != null and profiles_desk.window == null, "SettingsProfilesDesk builds lazily on first open (0 upfront ui.settings controls)")
	check(purpose_dialog != null and purpose_dialog.resources == null and purpose_dialog.get_child_count(false) == 0,
		"ResourcePurposeWindow builds lazily on first open (0 upfront children)")
	check(goal_desk != null and goal_desk.wish_manifest == null, "KnownWishDialog builds lazily on first open")

	# 1. Production CreditsReader + CreditsMemorialHeader.
	world._toggle_audio_settings()
	await frames(3)
	ui.settings.get_node("CreditsReaderButton").pressed.emit()
	await frames(4)
	check(credits_desk.window.visible and credits_desk.search.has_focus(), "Production CreditsReader opens with search focus")
	check(is_instance_valid(credits_desk.memorial_header) and credits_desk.memorial_header.is_visible_in_tree(),
		"Production CreditsReader mounts visible CreditsMemorialHeader")
	check(credits_desk.memorial_header.total_count >= 2 and credits_desk.memorial_header.filtered_count == credits_desk.rows.size(),
		"Production CreditsMemorialHeader syncs entry totals")
	if credits_desk.groups.size() > 1:
		credits_desk.category.select(1)
		credits_desk.category.item_selected.emit(1)
		await frames(2)
		check(credits_desk.memorial_header.active_group_slot > 0, "Production CreditsMemorialHeader updates active section filter")
	credits_desk.search.text = "r17-no-such-record"
	credits_desk.search.text_changed.emit(credits_desk.search.text)
	await frames(2)
	check(credits_desk.memorial_header.filtered_count == 0 and credits_desk.memorial_header.query_active,
		"Production CreditsMemorialHeader reflects empty search query")
	credits_desk.clear_search()
	await frames(2)
	check_window_fit(credits_desk.window, "CreditsReaderWindow 1280x720")
	credits_desk.window.hide()
	root.content_scale_size = Vector2i(960, 540)
	root.size = Vector2i(960, 540)
	ui._fit_viewport()
	await frames(4)
	ui.settings.get_node("CreditsReaderButton").pressed.emit()
	await frames(6)
	check_window_fit(credits_desk.window, "CreditsReaderWindow 960x540")
	credits_desk.window.hide()
	root.content_scale_size = Vector2i(1280, 720)
	root.size = Vector2i(1280, 720)
	ui._fit_viewport()
	await frames(4)

	# 2. Production SettingsProfilesDesk + ProfileSignetBanner.
	profiles_desk.model.configure(PROFILE_SCOPE)
	ui.settings.get_node("SettingsProfilesButton").pressed.emit()
	await frames(4)
	check(profiles_desk.window.visible and profiles_desk.name_input.has_focus(), "Production SettingsProfilesDesk opens with name_input focus")
	check(profiles_desk.window.column.get_child(0) is Label, "SettingsProfilesWindow keeps explanatory Label at column child 0")
	check(is_instance_valid(profiles_desk.signet_banner) and profiles_desk.signet_banner.is_visible_in_tree(),
		"Production SettingsProfilesDesk mounts visible ProfileSignetBanner")
	profiles_desk.name_input.text = "R17甲"
	profiles_desk.manage("save")
	var second: Dictionary = profiles_desk.model.capture(ui)
	second.values.subtitle_size = 26 if int(second.values.subtitle_size) != 26 else 17
	profiles_desk.model.manage("save", "", "R17乙", second)
	profiles_desk.refresh()
	await frames(2)
	check(profiles_desk.signet_banner.saved_count == 2 and profiles_desk.signet_banner.can_compare,
		"Production ProfileSignetBanner reflects saved seal count and comparison availability")
	profiles_desk.selected = "R17乙"
	profiles_desk._preview()
	await frames(2)
	check(profiles_desk.signet_banner.delta_state == "changed" and profiles_desk.signet_banner.delta_count >= 1,
		"Production ProfileSignetBanner reflects live comparison delta count")
	check_window_fit(profiles_desk.window, "SettingsProfilesWindow 1280x720")
	profiles_desk.window.hide()
	root.content_scale_size = Vector2i(960, 540)
	root.size = Vector2i(960, 540)
	ui._fit_viewport()
	await frames(4)
	ui.settings.get_node("SettingsProfilesButton").pressed.emit()
	await frames(6)
	check_window_fit(profiles_desk.window, "SettingsProfilesWindow 960x540")
	var profile_store_path: String = profiles_desk.model.store.path
	profiles_desk.window.hide()
	world._close_overlays()
	root.content_scale_size = Vector2i(1280, 720)
	root.size = Vector2i(1280, 720)
	ui._fit_viewport()
	await frames(4)

	# 3. Production ResourcePurposeWindow + ResourceApothecaryBanner.
	world._toggle_backpack()
	await frames(3)
	ui.bag.get_node("ResourcePurposeButton").pressed.emit()
	await frames(4)
	check(purpose_dialog.visible and purpose_dialog.resources.has_focus(), "Production ResourcePurposeWindow opens with list focus")
	check(is_instance_valid(purpose_dialog.apothecary_banner) and purpose_dialog.apothecary_banner.is_visible_in_tree(),
		"Production ResourcePurposeWindow mounts visible ResourceApothecaryBanner")
	check(purpose_dialog.apothecary_banner.selected_id == "currency" and purpose_dialog.apothecary_banner.currency_balance == world.currency_count,
		"Production ResourceApothecaryBanner syncs amber-resin balance")
	purpose_dialog.resources.select(1)
	purpose_dialog.resources.item_selected.emit(1)
	await frames(2)
	check(purpose_dialog.apothecary_banner.selected_id == "thread" and int(purpose_dialog.apothecary_banner.category_counts["quest"]) >= 1,
		"Production ResourceApothecaryBanner syncs thread selection and quest medallion")
	check_window_fit(purpose_dialog, "ResourcePurposeWindow 1280x720")
	purpose_dialog.hide()
	root.content_scale_size = Vector2i(960, 540)
	root.size = Vector2i(960, 540)
	ui._fit_viewport()
	await frames(4)
	ui.bag.get_node("ResourcePurposeButton").pressed.emit()
	await frames(6)
	check_window_fit(purpose_dialog, "ResourcePurposeWindow 960x540")
	purpose_dialog.hide()
	root.content_scale_size = Vector2i(1280, 720)
	root.size = Vector2i(1280, 720)
	ui._fit_viewport()
	await frames(4)

	# 4. Production KnownWishDialog + KnownWishVotiveBanner.
	ui.bag.get_node("GoalDeskButton").pressed.emit()
	await frames(3)
	var wish_btn := goal_desk.window.find_child("KnownWishManifestButton", true, false) as Button
	check(wish_btn != null and wish_btn.is_visible_in_tree(), "Production GoalDesk exposes KnownWishManifestButton")
	wish_btn.pressed.emit()
	await frames(4)
	var wish_dialog: AcceptDialog = goal_desk.wish_manifest
	check(wish_dialog != null and wish_dialog.visible and wish_dialog.query.has_focus(), "Production KnownWishDialog opens with query focus")
	check(is_instance_valid(wish_dialog.votive_banner) and wish_dialog.votive_banner.is_visible_in_tree(),
		"Production KnownWishDialog mounts visible KnownWishVotiveBanner")
	check(wish_dialog.votive_banner.total_known == 0, "Production KnownWishVotiveBanner starts clean with 0 known wishes")
	var person: Dictionary = {}
	for npc in world.config.npcs:
		if not String(npc.get("dialogue_topics", {}).get("quest", {}).get("accept_flag", "")).is_empty():
			person = npc
			break
	if not person.is_empty():
		var quest: Dictionary = person.dialogue_topics.quest
		var saved_flags: Dictionary = world.story_flags.duplicate(true)
		var saved_inv: Dictionary = world.inventory_counts.duplicate(true)
		world.story_flags[String(quest.accept_flag)] = true
		world.inventory_counts[String(quest.item)] = 1
		wish_dialog.refresh()
		await frames(2)
		check(wish_dialog.votive_banner.total_known == 1 and wish_dialog.votive_banner.region_states[0] == "ready",
			"Production KnownWishVotiveBanner lights Ch01 votive wax tag when wish is ready")
		wish_dialog.preserve.button_pressed = true
		wish_dialog.preserve.toggled.emit(true)
		await frames(1)
		check(wish_dialog.votive_banner.preserve_proof, "Production KnownWishVotiveBanner syncs spare-proof ward clasp")
		world.story_flags = saved_flags
		world.inventory_counts = saved_inv
	check_window_fit(wish_dialog, "KnownWishManifestWindow 1280x720")
	wish_dialog.hide()
	root.content_scale_size = Vector2i(960, 540)
	root.size = Vector2i(960, 540)
	ui._fit_viewport()
	await frames(4)
	wish_btn.pressed.emit()
	await frames(6)
	check_window_fit(wish_dialog, "KnownWishManifestWindow 960x540")
	wish_dialog.hide()
	root.content_scale_size = Vector2i(1280, 720)
	root.size = Vector2i(1280, 720)
	ui._fit_viewport()
	world._close_overlays()
	await frames(3)

	RETIREMENT.retire_tree(world)
	world.queue_free()
	await frames(6)
	AUDIO._stream_cache.clear()
	AUDIO._npc_voice_cache.clear()
	check(await RETIREMENT.drain(self), "Production World audio owners retire with zero leaks")

	for base_path in [SAVE_FIXTURE, profile_store_path]:
		for suffix in ["", ".tmp", ".bak", ".previous"]:
			var full := ProjectSettings.globalize_path(base_path + suffix)
			if FileAccess.file_exists(full):
				DirAccess.remove_absolute(full)
