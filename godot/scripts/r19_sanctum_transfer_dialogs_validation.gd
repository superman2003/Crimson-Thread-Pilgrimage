extends SceneTree
## WP-R19-1 craft & contract validation for the five untouched Sanctum sub-dialogs
## and archive browser:
## - ProfileCipherWaxSealBanner (settings_profile_transfer_dialog.gd)
## - JourneyChronicleFolioBanner (journey_history_browser.gd)
## - LoadoutSignetAnvilBanner (loadout_manager.gd)
## - BatchReadBookmarkClaspBanner (journal_batch_read.gd)
## - WishVotivePactBanner (wish_confirmation.gd)
## Verifies lazy-loading, default names in _init(), GLES3 primitive caps (< 60),
## decorative_motion freeze & 0 steady-state redraws, stale error clearing,
## preserved dialog contracts, and viewport fit at 1280x720 and 960x540.

const CHROME := preload("res://scripts/sanctum_transfer_chrome.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const TRANSFER_DIALOG := preload("res://scripts/settings_profile_transfer_dialog.gd")
const TRANSFER_MODEL := preload("res://scripts/settings_profiles.gd")
const PROFILE_CODEC := preload("res://scripts/settings_profile_codec.gd")
const HISTORY_BROWSER := preload("res://scripts/journey_history_browser.gd")
const LOADOUT_MANAGER := preload("res://scripts/loadout_manager.gd")
const BUILD_SYSTEM := preload("res://scripts/build_system.gd")
const JOURNAL_DIALOG := preload("res://scripts/journal_batch_read.gd")
const JOURNAL_CATALOG := preload("res://scripts/journal_catalog.gd")
const WISH_DIALOG := preload("res://scripts/wish_confirmation.gd")

var checks := 0
var failures := 0


class TransferUIStub extends Control:
	var REMAPPABLE_ACTIONS: Dictionary = {"heal": "治疗"}
	var settings: Control
	var accessibility: Dictionary = {}

	func _init() -> void:
		accessibility = TRANSFER_MODEL.values({})
		settings = Control.new()
		add_child(settings)


class TransferWindowStub extends AcceptDialog:
	var status: Label

	func _init() -> void:
		status = Label.new()
		add_child(status)


class TransferOwnerStub extends Node:
	var ui: TransferUIStub
	var window: TransferWindowStub
	var model: RefCounted
	var selected := "默认"
	var refreshes := 0

	func refresh() -> void:
		refreshes += 1


class JournalOwnerStub extends Control:
	var journal_catalog: RefCounted
	var documents: Array = []
	var available := true
	var results: Array = []

	func _journal_batch_available() -> bool:
		return available

	func _journal_batch_documents() -> Array:
		return documents

	func _journal_preference_result(value: Dictionary) -> void:
		results.append(value)


class WishLevelStub extends Node:
	var next_quote: Dictionary = {}

	func quote_wish_topic(_quest: Dictionary, _area: Area2D) -> Dictionary:
		return next_quote.duplicate(true)


class WishUIStub extends Control:
	var level: WishLevelStub
	var commit_result := false

	func _commit_wish_topic(_quest: Dictionary, _area: Area2D) -> bool:
		return commit_result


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


func run() -> void:
	root.size = Vector2i(1280, 720)
	root.gui_embed_subwindows = true

	static_source_checks()
	await unit_banner_checks()
	await motion_and_steady_state_checks()
	await dialog_integration_checks(Vector2i(1280, 720))
	await dialog_integration_checks(Vector2i(960, 540))

	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	await frames(2)
	var tag := "R19_SANCTUM_TRANSFER_DIALOGS_VALIDATION_PASS" if failures == 0 else "R19_SANCTUM_TRANSFER_DIALOGS_VALIDATION_FAIL"
	print("%s checks=%d failures=%d" % [tag, checks, failures])
	quit(0 if failures == 0 else 1)


func _contains_han(text: String) -> bool:
	for i in range(text.length()):
		var cp := text.unicode_at(i)
		if (cp >= 0x4E00 and cp <= 0x9FFF) or (cp >= 0x3400 and cp <= 0x4DBF):
			return true
	return false


func static_source_checks() -> void:
	var chrome_src := FileAccess.get_file_as_string("res://scripts/sanctum_transfer_chrome.gd")
	var fb_token := "Theme" + "DB.fallback" + "_font"
	var aa_token := "anti" + "aliased" + " = " + "true"
	check(not chrome_src.contains(fb_token), "sanctum_transfer_chrome.gd never references fallback font token")
	check(not chrome_src.contains(aa_token), "sanctum_transfer_chrome.gd never sets AA-enabled property")
	check(not _contains_han(chrome_src), "sanctum_transfer_chrome.gd contains zero Han characters")
	var aa_draw_re := RegEx.new()
	aa_draw_re.compile("draw_(?:line|polyline|arc|circle)\\([^\\n]*," + "\\s*tr" + "ue\\s*\\)")
	check(aa_draw_re.search(chrome_src) == null, "sanctum_transfer_chrome.gd has zero trailing AA draw args")
	var ip_terms := [
		"Hollow" + " Knight",
		"Silk" + "song",
		"Hallown" + "est",
		"Pharlo" + "om",
		"空洞" + "骑士",
		"丝之" + "歌",
		"圣" + "巢",
		"纺" + "络",
	]
	var ip_hits := 0
	for term in ip_terms:
		if chrome_src.findn(term) != -1:
			ip_hits += 1
	check(ip_hits == 0, "sanctum_transfer_chrome.gd contains zero external IP terms")
	var hard_preload := "preload(\"res://scripts/sanctum_transfer_chrome.gd\")"
	var dialog_files := [
		"res://scripts/settings_profile_transfer_dialog.gd",
		"res://scripts/journey_history_browser.gd",
		"res://scripts/loadout_manager.gd",
		"res://scripts/journal_batch_read.gd",
		"res://scripts/wish_confirmation.gd",
	]
	for path in dialog_files:
		var src := FileAccess.get_file_as_string(path)
		check(not src.contains(hard_preload), "%s never hard-preloads sanctum_transfer_chrome.gd" % path.get_file())
		check(src.contains("ResourceLoader.exists(CHROME_PATH)"), "%s lazy-loads chrome via ResourceLoader.exists" % path.get_file())
		check(not src.contains("self.get_viewport()"), "%s never resolves self.get_viewport()" % path.get_file())
	var loadout_src := FileAccess.get_file_as_string("res://scripts/loadout_manager.gd")
	var mutation_line := "if snapshot.is_empty():return \"原方案暂不可预览。\""
	check(loadout_src.count(mutation_line) == 1, "loadout_manager.gd preserves exact upgrade_e04 mutation target once")


func unit_banner_checks() -> void:
	var stage := Control.new()
	stage.size = Vector2(900, 420)
	root.add_child(stage)

	var b1 := CHROME.ProfileCipherWaxSealBanner.new()
	check(b1.name == "ProfileCipherWaxSealBanner", "ProfileCipherWaxSealBanner sets default name in _init()")
	b1.position = Vector2(10, 10)
	b1.size = Vector2(740, 38)
	stage.add_child(b1)
	check(b1.mouse_filter == Control.MOUSE_FILTER_IGNORE and b1.focus_mode == Control.FOCUS_NONE, "ProfileCipherWaxSealBanner is non-interactive")
	for st in [["export", 512, 65536, true, false, false, false], ["export", 512, 65536, true, false, false, true], ["import", 0, 65536, false, false, false, false], ["import", 2048, 65536, true, false, true, false], ["import", 70000, 65536, false, true, true, false]]:
		b1.sync_state(st[0], st[1], st[2], st[3], st[4], st[5], st[6])
		await frames(2)
		check(b1.last_primitive_count > 0 and b1.last_primitive_count < 60, "ProfileCipherWaxSealBanner state %s stays <60 prims (%d)" % [st[0], b1.last_primitive_count])

	var b2 := CHROME.JourneyChronicleFolioBanner.new()
	check(b2.name == "JourneyChronicleFolioBanner", "JourneyChronicleFolioBanner sets default name in _init()")
	b2.position = Vector2(10, 60)
	b2.size = Vector2(820, 40)
	stage.add_child(b2)
	check(b2.mouse_filter == Control.MOUSE_FILTER_IGNORE and b2.focus_mode == Control.FOCUS_NONE, "JourneyChronicleFolioBanner is non-interactive")
	for st in [[1, 1, 0, 0, -1, false, false, false, false, false], [3, 12, 12, 140, 2, true, false, false, true, false], [1, 2, 4, 16, 1, false, false, true, false, false], [1, 2, 4, 16, 0, true, false, false, true, true]]:
		b2.sync_state(st[0], st[1], st[2], st[3], st[4], st[5], st[6], st[7], st[8], st[9])
		await frames(2)
		check(b2.last_primitive_count > 0 and b2.last_primitive_count < 60, "JourneyChronicleFolioBanner page %d/%d stays <60 prims (%d)" % [st[0], st[1], b2.last_primitive_count])

	var b3 := CHROME.LoadoutSignetAnvilBanner.new()
	check(b3.name == "LoadoutSignetAnvilBanner", "LoadoutSignetAnvilBanner sets default name in _init()")
	b3.position = Vector2(10, 110)
	b3.size = Vector2(580, 38)
	stage.add_child(b3)
	check(b3.mouse_filter == Control.MOUSE_FILTER_IGNORE and b3.focus_mode == Control.FOCUS_NONE, "LoadoutSignetAnvilBanner is non-interactive")
	for st in [[false, true, false, false, true, 6], [false, false, true, false, false, 0], [true, true, false, false, true, 12], [true, false, false, true, true, 8]]:
		b3.sync_state(st[0], st[1], st[2], st[3], st[4], st[5], 24)
		await frames(2)
		check(b3.last_primitive_count > 0 and b3.last_primitive_count < 60, "LoadoutSignetAnvilBanner copy=%s pending=%s stays <60 prims (%d)" % [str(st[0]), str(st[3]), b3.last_primitive_count])

	var b4 := CHROME.BatchReadBookmarkClaspBanner.new()
	check(b4.name == "BatchReadBookmarkClaspBanner", "BatchReadBookmarkClaspBanner sets default name in _init()")
	b4.position = Vector2(10, 160)
	b4.size = Vector2(550, 36)
	stage.add_child(b4)
	check(b4.mouse_filter == Control.MOUSE_FILTER_IGNORE and b4.focus_mode == Control.FOCUS_NONE, "BatchReadBookmarkClaspBanner is non-interactive")
	for st in [[0, false, false], [3, true, false], [18, true, true]]:
		b4.sync_state(st[0], st[1], st[2])
		await frames(2)
		check(b4.last_primitive_count > 0 and b4.last_primitive_count < 60, "BatchReadBookmarkClaspBanner count=%d stays <60 prims (%d)" % [st[0], b4.last_primitive_count])

	var b5 := CHROME.WishVotivePactBanner.new()
	check(b5.name == "WishVotivePactBanner", "WishVotivePactBanner sets default name in _init()")
	b5.position = Vector2(10, 210)
	b5.size = Vector2(590, 38)
	stage.add_child(b5)
	check(b5.mouse_filter == Control.MOUSE_FILTER_IGNORE and b5.focus_mode == Control.FOCUS_NONE, "WishVotivePactBanner is non-interactive")
	for st in [[true, true, false, false], [true, false, false, false], [true, true, true, false], [false, true, false, true]]:
		b5.sync_state(st[0], st[1], st[2], st[3])
		await frames(2)
		check(b5.last_primitive_count > 0 and b5.last_primitive_count < 60, "WishVotivePactBanner deliverable=%s stays <60 prims (%d)" % [str(st[0]), b5.last_primitive_count])

	stage.free()
	await frames(2)


func motion_and_steady_state_checks() -> void:
	var stage := Control.new()
	stage.size = Vector2(860, 260)
	root.add_child(stage)
	var banners: Array[Control] = [
		CHROME.ProfileCipherWaxSealBanner.new(),
		CHROME.JourneyChronicleFolioBanner.new(),
		CHROME.LoadoutSignetAnvilBanner.new(),
		CHROME.BatchReadBookmarkClaspBanner.new(),
		CHROME.WishVotivePactBanner.new(),
	]
	for idx in banners.size():
		banners[idx].position = Vector2(10, 10 + idx * 46)
		banners[idx].size = Vector2(600, 38)
		stage.add_child(banners[idx])
	await frames(3)
	var before_draws: Array[int] = []
	for banner in banners:
		before_draws.append(banner.redraw_count)
	await frames(8)
	var steady_delta := 0
	for idx in banners.size():
		steady_delta += banners[idx].redraw_count - before_draws[idx]
	check(steady_delta == 0, "all five banners produce 0 steady-state redraws when idle (%d)" % steady_delta)

	var saved_motion := MOTION.enabled
	MOTION.enabled = false
	var folio := banners[1]
	var anvil := banners[2]
	folio.sync_state(1, 3, 5, 30, 0, true, true, false, true, false)
	anvil.sync_state(true, false, false, true, true, 5, 24)
	await frames(2)
	var folio_m0: int = folio.motion_redraws
	var anvil_m0: int = anvil.motion_redraws
	var folio_p0: float = folio.pulse_phase
	var anvil_p0: float = anvil.pulse_phase
	for _i in range(6):
		folio._process(0.05)
		anvil._process(0.05)
		await process_frame
	check(folio.motion_redraws == folio_m0 and is_equal_approx(folio.pulse_phase, folio_p0), "JourneyChronicleFolioBanner freezes motion when decorative_motion disabled")
	check(anvil.motion_redraws == anvil_m0 and is_equal_approx(anvil.pulse_phase, anvil_p0), "LoadoutSignetAnvilBanner freezes motion when decorative_motion disabled")

	# Re-enabling MOTION.enabled resumes processing without requiring another sync_state().
	MOTION.enabled = true
	for _i in range(6):
		folio._process(0.05)
		anvil._process(0.05)
		await process_frame
	check(folio.motion_redraws > folio_m0 and folio.pulse_phase > folio_p0 and folio.is_processing(), "JourneyChronicleFolioBanner resumes motion when decorative_motion re-enabled")
	check(anvil.motion_redraws > anvil_m0 and anvil.pulse_phase > anvil_p0 and anvil.is_processing() and anvil.last_primitive_count < 60, "LoadoutSignetAnvilBanner resumes pending pulse feedback when decorative_motion re-enabled")

	# Active motion started while hidden (e.g. request_page before popup_centered) sleeps while hidden and recovers on visibility.
	folio.hide()
	anvil.hide()
	await frames(2)
	folio.sync_state(1, 3, 5, 30, 0, true, true, false, true, false)
	anvil.sync_state(true, false, false, true, true, 5, 24)
	folio._process(0.05)
	anvil._process(0.05)
	check(not folio.is_processing() and not anvil.is_processing(), "hidden animated banners suspend _process while invisible")
	var folio_m_vis: int = folio.motion_redraws
	var anvil_m_vis: int = anvil.motion_redraws
	var folio_p_vis: float = folio.pulse_phase
	var anvil_p_vis: float = anvil.pulse_phase
	folio.show()
	anvil.show()
	await frames(2)
	check(folio.is_processing() and anvil.is_processing(), "NOTIFICATION_VISIBILITY_CHANGED restores _process when animated banners become visible")
	for _i in range(6):
		folio._process(0.05)
		anvil._process(0.05)
		await process_frame
	check(folio.motion_redraws > folio_m_vis and folio.pulse_phase != folio_p_vis, "JourneyChronicleFolioBanner animates after hidden-to-visible transition")
	check(anvil.motion_redraws > anvil_m_vis and anvil.pulse_phase != anvil_p_vis, "LoadoutSignetAnvilBanner animates after hidden-to-visible transition")

	MOTION.enabled = saved_motion
	stage.free()
	await frames(2)


func _check_dialog_fit(dialog: AcceptDialog, tag: String) -> void:
	var screen: Rect2 = root.get_visible_rect()
	var rect := Rect2(Vector2(dialog.position), Vector2(dialog.size))
	check(screen.encloses(rect), "%s fits viewport (%s in %s)" % [tag, rect, screen])
	var inside := Rect2(Vector2.ZERO, Vector2(dialog.size))
	for btn in dialog.get_ok_button().get_parent().get_children(true):
		if btn is BaseButton and btn.is_visible_in_tree():
			check(inside.encloses(btn.get_global_rect()), "%s keeps button '%s' inside window" % [tag, String(btn.text)])


func dialog_integration_checks(vp_size: Vector2i) -> void:
	root.size = vp_size
	root.content_scale_size = vp_size
	await frames(3)
	var tag_vp := "%dx%d" % [vp_size.x, vp_size.y]

	# 1. SettingsProfileTransferDialog
	var t_ui := TransferUIStub.new()
	var t_win := TransferWindowStub.new()
	var t_owner := TransferOwnerStub.new()
	t_owner.ui = t_ui
	t_owner.window = t_win
	t_owner.model = TRANSFER_MODEL.new()
	var stub_key := InputEventKey.new()
	stub_key.physical_keycode = KEY_H
	t_owner.model.profiles["默认"] = {"values": TRANSFER_MODEL.values({}), "bindings": {"heal": [PROFILE_CODEC.encode(stub_key)]}}
	root.add_child(t_ui)
	t_ui.add_child(t_win)
	t_ui.add_child(t_owner)
	t_win.popup_centered()
	var transfer := TRANSFER_DIALOG.new()
	t_win.add_child(transfer)
	var src_btn := Button.new()
	t_win.add_child(src_btn)
	transfer.open_export(t_owner, src_btn)
	await frames(3)
	check(is_instance_valid(transfer.seal_banner) and transfer.seal_banner.mode == "export" and not transfer.seal_banner.has_error, "%s transfer export mounts clean seal_banner" % tag_vp)
	_check_dialog_fit(transfer, "%s transfer export" % tag_vp)
	transfer.clipboard_writer = func(_text: String): pass
	transfer.copy_code()
	check(transfer.seal_banner.copied_ok and not transfer.seal_banner.has_error, "%s transfer copy updates copied seal" % tag_vp)
	transfer.open_import(t_owner, src_btn)
	await frames(3)
	check(transfer.seal_banner.mode == "import" and not transfer.seal_banner.has_error, "%s transfer open_import clears state" % tag_vp)
	_check_dialog_fit(transfer, "%s transfer import" % tag_vp)
	transfer.code.text = "not-a-valid-share-code"
	transfer.confirm_transfer()
	check(transfer.seal_banner.has_error, "%s transfer invalid import sets banner error" % tag_vp)
	transfer.reset_preview()
	check(not transfer.seal_banner.has_error, "%s transfer reset_preview clears stale error" % tag_vp)
	transfer.confirm_transfer()
	check(transfer.seal_banner.has_error, "%s transfer re-error sets banner error" % tag_vp)
	transfer.open_export(t_owner, src_btn)
	check(not transfer.seal_banner.has_error, "%s transfer open_export clears stale error" % tag_vp)
	transfer.hide()
	t_win.hide()
	t_ui.free()
	await frames(2)

	# 2. JourneyHistoryBrowser
	var browser := HISTORY_BROWSER.new()
	root.add_child(browser)
	var fake_rows := [
		{"file": "slot1_a.json", "sha256": "a".repeat(64), "modified": 1700000000, "region_name": "苔钟庭院", "regions": 2, "rooms": 8, "bosses": 1, "currency": 45, "valid": true},
		{"file": "slot1_b.json", "sha256": "b".repeat(64), "modified": 1700000100, "valid": false, "error": "校验失败"},
	]
	browser.open(
		func(req_off: int, _lim: int): return {"offset": req_off, "total": 2, "has_more": false, "entries": fake_rows},
		func(_f: String, _s: String): return {"ok": true, "summary": "归档记录"},
		func(_f: String, _s: String): return {"ok": true, "summary": "核对完成"}
	)
	await frames(3)
	check(is_instance_valid(browser.folio_banner) and browser.folio_banner.total_count == 2 and not browser.folio_banner.loading and not browser.folio_banner.has_error, "%s history browser mounts JourneyChronicleFolioBanner" % tag_vp)
	_check_dialog_fit(browser, "%s journey history browser" % tag_vp)
	browser.select_entry(0)
	check(browser.folio_banner.selected_slot == 0 and browser.folio_banner.selected_valid and browser.folio_banner.compare_ready, "%s history browser valid selection lights comparison clasp" % tag_vp)
	browser.compare_selected()
	check(browser.folio_banner.comparing and not browser.folio_banner.loading, "%s history browser compare updates banner clasp" % tag_vp)
	browser.select_entry(1)
	check(browser.folio_banner.selected_slot == 1 and not browser.folio_banner.selected_valid and not browser.folio_banner.compare_ready, "%s history browser unreadable selection marks slot invalid" % tag_vp)
	browser.page_query = func(_o: int, _l: int): return {"offset": 0, "total": 0, "has_more": false, "entries": [], "error": "读取目录失败"}
	browser.request_page(0)
	check(browser.folio_banner.has_error, "%s history browser error page sets banner error state" % tag_vp)
	browser.hide()
	browser.free()
	await frames(2)

	# 3. LoadoutManager
	var build := BUILD_SYSTEM.new()
	build.save_loadout("原方案")
	var mgr := LOADOUT_MANAGER.new()
	root.add_child(mgr)
	mgr.open("原方案", func(n, c): return build.preview_loadout_management("原方案", n, c), func(_n, _c): return {"ok": true})
	await frames(3)
	check(is_instance_valid(mgr.signet_banner) and mgr.signet_banner.has_preview and mgr.signet_banner.has_error, "%s loadout manager initial duplicate name marks error seal" % tag_vp)
	_check_dialog_fit(mgr, "%s loadout manager" % tag_vp)
	mgr.target_input.text = "巡礼新方案"
	mgr.choose_copy_mode(true)
	await frames(2)
	check(mgr.signet_banner.copy_mode and mgr.signet_banner.can_apply and not mgr.signet_banner.has_error, "%s loadout manager copy mode valid name enables signet seal" % tag_vp)
	mgr.hide()
	mgr.free()
	await frames(2)

	# 4. JournalBatchRead
	var j_cat := JOURNAL_CATALOG.new()
	j_cat.path = "user://r19_journal_batch_test.json"
	j_cat.configure("r19_slot")
	j_cat.writer = func(_d): return OK
	var j_owner := JournalOwnerStub.new()
	j_owner.journal_catalog = j_cat
	j_owner.documents = [j_cat.document("r19_a", "标题A", "证据", "正文A"), j_cat.document("r19_b", "标题B", "证据", "正文B")]
	root.add_child(j_owner)
	var j_dlg := JOURNAL_DIALOG.new()
	j_owner.add_child(j_dlg)
	var q: Dictionary = j_dlg.open_for(j_owner)
	await frames(3)
	check(q.ok and j_dlg.dialog_text.contains("2条") and j_dlg.get_label().text == j_dlg.dialog_text, "%s journal batch preserves dialog_text and get_label() text" % tag_vp)
	check(is_instance_valid(j_dlg.bookmark_banner) and j_dlg.bookmark_banner.unread_count == 2 and not j_dlg.get_label().visible and j_dlg.body_label.text == j_dlg.dialog_text, "%s journal batch mounts banner without overlapping get_label()" % tag_vp)
	_check_dialog_fit(j_dlg, "%s journal batch read" % tag_vp)
	j_owner.documents = [j_cat.document("r19_c", "标题C", "证据", "正文C")]
	j_dlg.apply()
	check(j_dlg.bookmark_banner.stale_warning and j_dlg.dialog_text.contains("重新核对"), "%s journal batch filter change marks stale warning" % tag_vp)
	j_dlg.hide()
	check(not j_dlg.bookmark_banner.stale_warning, "%s journal batch hide clears transient stale warning" % tag_vp)
	j_owner.free()
	await frames(2)

	# 5. WishConfirmation
	var w_ui := WishUIStub.new()
	var w_level := WishLevelStub.new()
	w_ui.level = w_level
	var w_area := Area2D.new()
	root.add_child(w_ui)
	w_ui.add_child(w_level)
	w_ui.add_child(w_area)
	var wish := WISH_DIALOG.new()
	w_ui.add_child(wish)
	wish.setup(w_ui)
	var quote_ok := {"ok": true, "delivered": true, "fingerprint": "fp1", "summary": "交付：花粉蜂蜡 × 1\n回礼：灵丝轴"}
	wish.open(w_area, {"item": "pollen_wax", "consume": true}, quote_ok)
	await frames(3)
	check(is_instance_valid(wish.pact_banner) and is_instance_valid(wish.description) and wish.pact_banner.deliverable and wish.pact_banner.consumes_item, "%s wish confirmation mounts pact_banner alongside description" % tag_vp)
	check(not wish.pact_banner.get_global_rect().intersects(wish.description.get_global_rect()), "%s wish pact_banner does not overlap description" % tag_vp)
	_check_dialog_fit(wish, "%s wish confirmation" % tag_vp)
	w_level.next_quote = {"ok": true, "delivered": true, "fingerprint": "fp2", "summary": "交付：花粉蜂蜡 × 1\n回礼：灵丝轴"}
	wish._confirm_delivery()
	check(wish.pact_banner.state_changed and wish.description.text.contains("状态已变化"), "%s wish fingerprint change sets state_changed seal" % tag_vp)
	w_level.next_quote = {"ok": true, "delivered": true, "fingerprint": "fp2", "summary": "交付：花粉蜂蜡 × 1\n回礼：灵丝轴"}
	w_ui.commit_result = false
	wish._confirm_delivery()
	check(wish.pact_banner.write_failed and wish.description.text.contains("记录未写入"), "%s wish commit failure sets write_failed seal" % tag_vp)
	wish.hide()
	check(not wish.pact_banner.state_changed and not wish.pact_banner.write_failed, "%s wish hide clears transient error seals" % tag_vp)
	w_ui.free()
	await frames(2)
