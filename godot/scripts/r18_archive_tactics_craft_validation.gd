extends SceneTree
## WP-R18-2 craft validation:
## - CombatTallyPlaqueBanner across empty / active / pending / filter modes / comparison states
## - ScholarMagnifierFindBanner across empty / active_hit / zero_hit / rejected / case-seal / limited states
## - DetachedSourceFolioBanner across unlocked / locked / multi-source (up to 12) / 5 category crests
## - ProfileDiffVernierBanner across insufficient / diff / identical / stale / error / 4 scopes / swap
## - Default name set in _init() (never clobbered in _ready()), MOUSE_FILTER_IGNORE, FOCUS_NONE
## - decorative_motion freeze contract (0 steady-state redraws when disabled)
## - GLES3 primitive cap (< 42 per control)
## - Production World dialog integration, focus invariants, viewport fit (1280x720 & 960x540),
##   and leak-free audio retirement.

const CHROME := preload("res://scripts/archive_tactics_chrome.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const FIND := preload("res://scripts/journal_literal_find.gd")
const ECHOES := preload("res://scripts/observed_echoes.gd")
const HISTORY := preload("res://scripts/scene_history.gd")
const CODEC := preload("res://scripts/settings_profile_codec.gd")
const READY := preload("res://scripts/world_ready_validation_helper.gd")
const RETIREMENT := preload("res://scripts/audio_retirement.gd")
const AUDIO := preload("res://scripts/audio_director.gd")

const SAVE_FIXTURE := "user://r18_archive_tactics_craft_fixture.json"
const MAX_PRIMS := 42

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


func run() -> void:
	root.size = Vector2i(1280, 720)
	root.gui_embed_subwindows = true

	await unit_banner_checks()
	await decorative_motion_freeze_checks()
	await production_dialog_checks()

	var tag := "R18_ARCHIVE_TACTICS_CRAFT_VALIDATION_PASS" if failures == 0 else "R18_ARCHIVE_TACTICS_CRAFT_VALIDATION_FAIL"
	print("%s checks=%d failures=%d" % [tag, checks, failures])
	quit(0 if failures == 0 else 1)


func unit_banner_checks() -> void:
	var stage := Control.new()
	stage.size = Vector2(960, 540)
	root.add_child(stage)

	# 1. CombatTallyPlaqueBanner
	var combat := CHROME.CombatTallyPlaqueBanner.new()
	check(combat.name == "CombatTallyPlaqueBanner", "CombatTallyPlaqueBanner sets default name in _init()")
	combat.name = "CustomCombatPlaque"
	combat.position = Vector2(16, 16)
	combat.size = Vector2(880, 42)
	stage.add_child(combat)
	check(combat.name == "CustomCombatPlaque", "CombatTallyPlaqueBanner never overwrites caller name in _ready()")
	check(combat.mouse_filter == Control.MOUSE_FILTER_IGNORE and combat.focus_mode == Control.FOCUS_NONE,
		"CombatTallyPlaqueBanner is non-interactive and focus-neutral")

	combat.sync_ledger(0, 0, 0, {}, false, false, false)
	await frames(2)
	check(not combat.has_record and combat.last_primitive_count > 0 and combat.last_primitive_count < MAX_PRIMS,
		"CombatTallyPlaqueBanner empty state stays within primitive budget (%d < %d)" % [combat.last_primitive_count, MAX_PRIMS])

	var sample_rec := {"incoming": 4, "outgoing": 18, "hits": 6, "guards": 5, "perfect": 3}
	for mode_idx in range(4):
		combat.sync_ledger(12, 5, mode_idx, sample_rec, mode_idx == 0, mode_idx == 2, mode_idx % 2 == 1)
		await frames(2)
		check(combat.filter_mode == mode_idx and combat.last_primitive_count > 0 and combat.last_primitive_count < MAX_PRIMS,
			"CombatTallyPlaqueBanner mode %d stays within primitive budget (%d < %d)" % [mode_idx, combat.last_primitive_count, MAX_PRIMS])

	# 2. ScholarMagnifierFindBanner
	var finder := CHROME.ScholarMagnifierFindBanner.new()
	check(finder.name == "ScholarMagnifierFindBanner", "ScholarMagnifierFindBanner sets default name in _init()")
	finder.name = "CustomFindLens"
	finder.position = Vector2(16, 72)
	finder.size = Vector2(860, 40)
	stage.add_child(finder)
	check(finder.name == "CustomFindLens", "ScholarMagnifierFindBanner never overwrites caller name in _ready()")
	check(finder.mouse_filter == Control.MOUSE_FILTER_IGNORE and finder.focus_mode == Control.FOCUS_NONE,
		"ScholarMagnifierFindBanner is non-interactive and focus-neutral")

	finder.sync_find("", false, FIND.search("Needle needle", "", false), -1)
	await frames(2)
	check(finder.find_state == "empty" and finder.last_primitive_count > 0 and finder.last_primitive_count < MAX_PRIMS,
		"ScholarMagnifierFindBanner empty state within budget (%d < %d)" % [finder.last_primitive_count, MAX_PRIMS])

	var active_rep := FIND.search("alpha Needle beta needle gamma Needle", "needle", false)
	finder.sync_find("needle", false, active_rep, 1)
	await frames(2)
	check(finder.find_state == "active_hit" and finder.total_hits == 3 and finder.current_index == 1 and finder.last_primitive_count < MAX_PRIMS,
		"ScholarMagnifierFindBanner active_hit state tracks index/total within budget (%d < %d)" % [finder.last_primitive_count, MAX_PRIMS])

	var zero_rep := FIND.search("alpha beta", "missing", true)
	finder.sync_find("missing", true, zero_rep, -1)
	await frames(2)
	check(finder.find_state == "zero_hit" and finder.case_sensitive and finder.last_primitive_count < MAX_PRIMS,
		"ScholarMagnifierFindBanner zero_hit + Aa seal within budget (%d < %d)" % [finder.last_primitive_count, MAX_PRIMS])

	var rejected_rep := FIND.search("short", "x".repeat(FIND.MAX_QUERY + 2), false)
	finder.sync_find("x".repeat(FIND.MAX_QUERY + 2), false, rejected_rep, -1)
	await frames(2)
	check(finder.find_state == "rejected" and finder.last_primitive_count < MAX_PRIMS,
		"ScholarMagnifierFindBanner rejected state within budget (%d < %d)" % [finder.last_primitive_count, MAX_PRIMS])

	var limited_rep := FIND.search("a".repeat(FIND.MAX_MATCHES + 10), "a", false)
	finder.sync_find("a", false, limited_rep, 42)
	await frames(2)
	check(finder.find_state == "active_hit" and finder.is_limited and finder.last_primitive_count > 0 and finder.last_primitive_count < MAX_PRIMS,
		"ScholarMagnifierFindBanner 512+ bounded hits caps ticks within budget (%d < %d)" % [finder.last_primitive_count, MAX_PRIMS])

	# 3. DetachedSourceFolioBanner
	var folio := CHROME.DetachedSourceFolioBanner.new()
	check(folio.name == "DetachedSourceFolioBanner", "DetachedSourceFolioBanner sets default name in _init()")
	folio.name = "CustomSourceFolio"
	folio.position = Vector2(16, 124)
	folio.size = Vector2(840, 40)
	stage.add_child(folio)
	check(folio.name == "CustomSourceFolio", "DetachedSourceFolioBanner never overwrites caller name in _ready()")
	check(folio.mouse_filter == Control.MOUSE_FILTER_IGNORE and folio.focus_mode == Control.FOCUS_NONE,
		"DetachedSourceFolioBanner is non-interactive and focus-neutral")

	folio.sync_folio(-1, 0, "", false)
	await frames(2)
	check(not folio.detached_locked and folio.last_primitive_count > 0 and folio.last_primitive_count < MAX_PRIMS,
		"DetachedSourceFolioBanner idle unlocked state within budget (%d < %d)" % [folio.last_primitive_count, MAX_PRIMS])

	var cats := ["evidence", "quest", "people", "voice", "guide", "unknown"]
	for c_idx in range(cats.size()):
		folio.sync_folio(c_idx, 12, cats[c_idx], true)
		await frames(2)
		check(folio.detached_locked and folio.active_index == c_idx and folio.last_primitive_count > 0 and folio.last_primitive_count < MAX_PRIMS,
			"DetachedSourceFolioBanner 12-pip category '%s' within budget (%d < %d)" % [cats[c_idx], folio.last_primitive_count, MAX_PRIMS])

	# 4. ProfileDiffVernierBanner
	var vernier := CHROME.ProfileDiffVernierBanner.new()
	check(vernier.name == "ProfileDiffVernierBanner", "ProfileDiffVernierBanner sets default name in _init()")
	vernier.name = "CustomVernierBridge"
	vernier.position = Vector2(16, 176)
	vernier.size = Vector2(880, 42)
	stage.add_child(vernier)
	check(vernier.name == "CustomVernierBridge", "ProfileDiffVernierBanner never overwrites caller name in _ready()")
	check(vernier.mouse_filter == Control.MOUSE_FILTER_IGNORE and vernier.focus_mode == Control.FOCUS_NONE,
		"ProfileDiffVernierBanner is non-interactive and focus-neutral")

	for state_info in [
		[-1, -1, 0, 0, 0, true, "insufficient"],
		[0, 1, 0, 4, 16, true, "diff"],
		[1, 0, 1, 2, 10, false, "diff"],
		[0, 2, 2, 0, 12, false, "identical"],
		[2, 3, 3, 0, 0, true, "stale"],
		[0, 1, 0, 0, 0, true, "error"],
	]:
		vernier.sync_comparison(state_info[0], state_info[1], state_info[2], state_info[3], state_info[4], state_info[5], state_info[6])
		await frames(2)
		check(vernier.comparison_state == state_info[6] and vernier.last_primitive_count > 0 and vernier.last_primitive_count < MAX_PRIMS,
			"ProfileDiffVernierBanner state '%s' scope %d within budget (%d < %d)" % [state_info[6], state_info[2], vernier.last_primitive_count, MAX_PRIMS])

	stage.queue_free()
	await frames(2)


func decorative_motion_freeze_checks() -> void:
	var saved_motion := MOTION.enabled
	var stage := Control.new()
	stage.size = Vector2(960, 540)
	root.add_child(stage)

	var combat := CHROME.CombatTallyPlaqueBanner.new()
	combat.size = Vector2(880, 42)
	stage.add_child(combat)
	combat.sync_ledger(4, 4, 0, {"incoming": 2, "hits": 5, "guards": 3, "perfect": 1}, true, false, false)

	var finder := CHROME.ScholarMagnifierFindBanner.new()
	finder.position = Vector2(0, 50)
	finder.size = Vector2(860, 40)
	stage.add_child(finder)
	finder.sync_find("a", false, FIND.search("a b a", "a", false), 0)

	var folio := CHROME.DetachedSourceFolioBanner.new()
	folio.position = Vector2(0, 100)
	folio.size = Vector2(840, 40)
	stage.add_child(folio)
	folio.sync_folio(0, 3, "evidence", true)

	var vernier := CHROME.ProfileDiffVernierBanner.new()
	vernier.position = Vector2(0, 150)
	vernier.size = Vector2(880, 42)
	stage.add_child(vernier)
	vernier.sync_comparison(0, 1, 0, 3, 12, true, "diff")

	MOTION.enabled = true
	await frames(2)
	for _step in range(4):
		combat._process(0.05)
		finder._process(0.05)
		folio._process(0.05)
		vernier._process(0.05)
	check(combat.motion_redraws > 0 and finder.motion_redraws > 0 and folio.motion_redraws > 0 and vernier.motion_redraws > 0,
		"All 4 banners animate smoothly when decorative_motion.enabled is true")

	MOTION.enabled = false
	var phases := [combat.pulse_phase, finder.pulse_phase, folio.pulse_phase, vernier.pulse_phase]
	var draws := [combat.motion_redraws, finder.motion_redraws, folio.motion_redraws, vernier.motion_redraws]
	for _step in range(6):
		combat._process(0.05)
		finder._process(0.05)
		folio._process(0.05)
		vernier._process(0.05)
	await frames(4)
	check(combat.pulse_phase == phases[0] and combat.motion_redraws == draws[0], "CombatTallyPlaqueBanner freezes completely under reduced motion")
	check(finder.pulse_phase == phases[1] and finder.motion_redraws == draws[1], "ScholarMagnifierFindBanner freezes completely under reduced motion")
	check(folio.pulse_phase == phases[2] and folio.motion_redraws == draws[2], "DetachedSourceFolioBanner freezes completely under reduced motion")
	check(vernier.pulse_phase == phases[3] and vernier.motion_redraws == draws[3], "ProfileDiffVernierBanner freezes completely under reduced motion")

	MOTION.enabled = saved_motion
	stage.queue_free()
	await frames(2)


func set_viewport_size(ui: Control, target: Vector2i) -> void:
	root.size = target
	root.content_scale_size = target
	ui._fit_viewport()
	await frames(4)

func check_window_fit(window: AcceptDialog, label: String, expected_size: Vector2i) -> void:
	var screen: Rect2 = root.get_visible_rect()
	check(Vector2i(screen.size) == expected_size, "%s active viewport matches %dx%d (got %s)" % [label, expected_size.x, expected_size.y, screen.size])
	var rect := Rect2(Vector2(window.position), Vector2(window.size))
	check(screen.encloses(rect), "%s fits inside %dx%d (%s in %s)" % [label, int(screen.size.x), int(screen.size.y), rect, screen])
	var inside := Rect2(Vector2.ZERO, Vector2(window.size))
	for button in window.get_ok_button().get_parent().get_children(true):
		if button is BaseButton and button.is_visible_in_tree():
			check(inside.encloses(button.get_global_rect()), "%s keeps button '%s' inside window at %dx%d" % [label, String(button.text), int(screen.size.x), int(screen.size.y)])


func production_dialog_checks() -> void:
	var world: Node = load("res://scenes/World.tscn").instantiate()
	world.world_resume = false
	world.world_save_path = SAVE_FIXTURE
	root.add_child(world)
	current_scene = world
	await READY.wait_for(world)
	if not is_instance_valid(world) or not world.initial_region_ready:
		check(false, "Production World published initial region")
		return

	world.set_process(false)
	world.player.set_physics_process(false)
	for enemy in get_nodes_in_group("enemy"):
		enemy.set_physics_process(false)
	world.player.debug_invulnerable = true
	check(world._save_world(), "Production World fixture saves cleanly")
	await frames(3)

	var ui: Control = world.ui_shell
	var settings_desk: Node = ui.get_node_or_null("SettingsProfilesDesk")
	check(settings_desk != null and not is_instance_valid(settings_desk.comparison),
		"Settings comparison dialog and vernier banner remain lazily unconstructed until opened")

	# A. Combat Review Desk (CombatTallyPlaqueBanner)
	world._toggle_backpack()
	await frames(3)
	var combat_desk: Node = ui.get_node_or_null("CombatDesk")
	var combat_btn := ui.bag.get_node_or_null("CombatDeskButton") as Button
	check(combat_desk != null and combat_btn != null, "Production World exposes CombatDesk and launcher")
	if combat_desk != null and combat_btn != null:
		combat_btn.pressed.emit()
		await frames(5)
		check(is_instance_valid(combat_desk.window) and combat_desk.window.visible and combat_desk.query.has_focus(),
			"CombatDesk opens with search query focused")
		check(is_instance_valid(combat_desk.tally_banner) and combat_desk.tally_banner.visible,
			"CombatDesk mounts visible CombatTallyPlaqueBanner")
		combat_desk.ledger.history = [
			{"region": "demo_ch01_moss_bell_court", "title": "苔钟前庭", "crest": "绯线契印", "seconds": 42.0, "reason": "主动结束", "date": "2026-12-18 19:00", "hits": 7, "outgoing": 24, "incoming": 3, "guards": 4, "perfect": 2, "kills": 2, "boss_kills": 0, "heals": 1, "interruptions": 0, "casts": 2, "energy_in": 12, "energy_out": 8, "events": []},
			{"region": "demo_ch01_moss_bell_court", "title": "苔钟前庭", "crest": "绯线契印", "seconds": 19.0, "reason": "倒下", "date": "2026-12-18 18:40", "hits": 2, "outgoing": 6, "incoming": 8, "guards": 1, "perfect": 0, "kills": 0, "boss_kills": 0, "heals": 0, "interruptions": 1, "casts": 0, "energy_in": 4, "energy_out": 6, "events": []},
		]
		combat_desk.refresh()
		await frames(2)
		check(combat_desk.tally_banner.total_count == 2 and combat_desk.tally_banner.visible_count == 2 and combat_desk.tally_banner.incoming_damage == 3 and combat_desk.tally_banner.perfect_count == 2,
			"CombatTallyPlaqueBanner tracks live encounter tally and damage/parry bars")
		combat_desk.mode.select(1)
		combat_desk.mode.item_selected.emit(1)
		await frames(2)
		check(combat_desk.tally_banner.filter_mode == 1 and combat_desk.tally_banner.visible_count == 1 and combat_desk.tally_banner.incoming_damage == 8,
			"CombatTallyPlaqueBanner updates live across defeat filter mode")
		combat_desk.mode.select(0)
		combat_desk.mode.item_selected.emit(0)
		combat_desk.compare = true
		combat_desk._selection()
		await frames(2)
		check(combat_desk.tally_banner.comparing and combat_desk.tally_banner.last_primitive_count < MAX_PRIMS,
			"CombatTallyPlaqueBanner reflects comparison mode within primitive cap (%d < %d)" % [combat_desk.tally_banner.last_primitive_count, MAX_PRIMS])
		check_window_fit(combat_desk.window, "CombatDeskWindow", Vector2i(1280, 720))
		combat_desk.window.hide()
		await set_viewport_size(ui, Vector2i(960, 540))
		combat_btn.pressed.emit()
		await frames(6)
		check_window_fit(combat_desk.window, "CombatDeskWindow", Vector2i(960, 540))
		combat_desk.window.hide()
		await set_viewport_size(ui, Vector2i(1280, 720))

	# B. Journal Literal Find Dialog (ScholarMagnifierFindBanner)
	ui.bag_category = "旅记"
	ui.refresh_inventory()
	await frames(4)
	var chosen_doc: Dictionary = {}
	for document in ui.journal_documents:
		if String(document.text).length() > String(chosen_doc.get("text", "")).length():
			chosen_doc = document
	check(not chosen_doc.is_empty(), "Production journal provides a disclosed document for literal find")
	if not chosen_doc.is_empty():
		ui._show_journal_record(chosen_doc.entry)
		await frames(3)
		var find_dialog: AcceptDialog = ui.bag.get_node_or_null("JournalDocumentFind")
		check(find_dialog != null and not find_dialog.launcher.disabled, "JournalDocumentFind launcher is active")
		if find_dialog != null:
			find_dialog.launcher.pressed.emit()
			await frames(5)
			check(find_dialog.visible and find_dialog.query.has_focus(), "JournalDocumentFind opens with query focused")
			check(is_instance_valid(find_dialog.find_banner) and find_dialog.find_banner.visible,
				"JournalDocumentFind mounts visible ScholarMagnifierFindBanner")
			check(find_dialog.find_banner.find_state == "empty", "ScholarMagnifierFindBanner opens in empty state")
			var needle: String = "。" if String(chosen_doc.text).contains("。") else String(chosen_doc.text).strip_edges().substr(0, 1)
			find_dialog.query.text = needle
			find_dialog.query.text_changed.emit(needle)
			await frames(2)
			check(find_dialog.find_banner.find_state == "active_hit" and find_dialog.find_banner.total_hits >= 1 and find_dialog.find_banner.current_index == 0,
				"ScholarMagnifierFindBanner updates to active_hit on matching literal query")
			if find_dialog.find_banner.total_hits >= 2:
				find_dialog.next.pressed.emit()
				await frames(2)
				check(find_dialog.find_banner.current_index == 1, "ScholarMagnifierFindBanner advances index on next hit")
			find_dialog.case_button.button_pressed = true
			find_dialog.case_button.toggled.emit(true)
			await frames(2)
			check(find_dialog.find_banner.case_sensitive, "ScholarMagnifierFindBanner reflects case-sensitivity seal live")
			find_dialog.query.text = "未公开秘密987"
			find_dialog.query.text_changed.emit("未公开秘密987")
			await frames(2)
			check(find_dialog.find_banner.find_state == "zero_hit" and find_dialog.find_banner.total_hits == 0,
				"ScholarMagnifierFindBanner updates to zero_hit without latching previous hits")
			find_dialog.query.text = "x".repeat(FIND.MAX_QUERY + 3)
			find_dialog.query.text_changed.emit(find_dialog.query.text)
			await frames(2)
			check(find_dialog.find_banner.find_state == "rejected",
				"ScholarMagnifierFindBanner transitions cleanly to rejected on overlong query")
			find_dialog.query.text = ""
			find_dialog.query.text_changed.emit("")
			await frames(2)
			check(find_dialog.find_banner.find_state == "empty" and find_dialog.find_banner.last_primitive_count < MAX_PRIMS,
				"ScholarMagnifierFindBanner clears rejected state back to empty within cap (%d < %d)" % [find_dialog.find_banner.last_primitive_count, MAX_PRIMS])
			check_window_fit(find_dialog, "JournalDocumentFind", Vector2i(1280, 720))
			find_dialog.hide()
			await frames(2)
			await set_viewport_size(ui, Vector2i(960, 540))
			find_dialog.launcher.pressed.emit()
			await frames(6)
			check_window_fit(find_dialog, "JournalDocumentFind", Vector2i(960, 540))
			find_dialog.hide()
			await frames(2)
			await set_viewport_size(ui, Vector2i(1280, 720))

	# C. Detached Source Codex Desk (DetachedSourceFolioBanner)
	var authored_echo: Dictionary = ECHOES.catalog().entries[0]
	for obs_id in authored_echo.observations_all:
		world.story_flags[HISTORY.FLAG_PREFIX + String(obs_id)] = true
	for ev_id in authored_echo.evidence_all:
		world.inventory_counts[String(ev_id)] = 1
	ui.journal_filter = "voice"
	ui.journal_search.text = String(authored_echo.title)
	ui.journal_unread.button_pressed = false
	ui.journal_stars.button_pressed = false
	ui.refresh_inventory()
	await frames(4)
	check(not ui.bag_pin.disabled, "Observed echo entry activates detached source reader button")
	if not ui.bag_pin.disabled:
		ui.bag_pin.pressed.emit()
		await frames(5)
		var src_dialog: AcceptDialog = ui.journal_source_dialog
		check(is_instance_valid(src_dialog) and src_dialog.visible and src_dialog.chooser.has_focus(),
			"JournalSourceDesk opens with chooser focused")
		check(is_instance_valid(src_dialog.folio_banner) and src_dialog.folio_banner.visible,
			"JournalSourceDesk mounts visible DetachedSourceFolioBanner")
		check(src_dialog.folio_banner.detached_locked and src_dialog.folio_banner.active_index == 0 and src_dialog.folio_banner.total_sources == src_dialog.rows.size(),
			"DetachedSourceFolioBanner tracks locked state and linked source pip count")
		if src_dialog.rows.size() >= 2:
			src_dialog.next.pressed.emit()
			await frames(2)
			check(src_dialog.folio_banner.active_index == 1, "DetachedSourceFolioBanner advances active pip on next source")
			src_dialog.previous.pressed.emit()
			await frames(2)
			check(src_dialog.folio_banner.active_index == 0, "DetachedSourceFolioBanner steps back on previous source")
			src_dialog.chooser.item_selected.emit(1)
			await frames(2)
			check(src_dialog.folio_banner.active_index == 1 and src_dialog.folio_banner.last_primitive_count < MAX_PRIMS,
				"DetachedSourceFolioBanner updates on chooser navigation within cap (%d < %d)" % [src_dialog.folio_banner.last_primitive_count, MAX_PRIMS])
		check_window_fit(src_dialog, "JournalSourceDesk", Vector2i(1280, 720))
		src_dialog.hide()
		await frames(2)
		check(not src_dialog.folio_banner.detached_locked and src_dialog.folio_banner.total_sources == 0,
			"DetachedSourceFolioBanner clears detached state on hide")
		await set_viewport_size(ui, Vector2i(960, 540))
		ui.bag_pin.pressed.emit()
		await frames(6)
		check_window_fit(src_dialog, "JournalSourceDesk", Vector2i(960, 540))
		src_dialog.hide()
		await frames(2)
		await set_viewport_size(ui, Vector2i(1280, 720))

	# D. Settings Profile Comparison Dialog (ProfileDiffVernierBanner)
	world._close_overlays()
	await frames(2)
	world._toggle_audio_settings()
	await frames(3)
	var profiles_btn := ui.settings.get_node_or_null("SettingsProfilesButton") as Button
	var profile_store_path := ""
	if profiles_btn != null and settings_desk != null:
		profiles_btn.pressed.emit()
		await frames(4)
		settings_desk.model.configure("r18_archive_tactics_cmp")
		profile_store_path = settings_desk.model.store.path
		var prof_a: Dictionary = settings_desk.model.capture(ui)
		var prof_b: Dictionary = prof_a.duplicate(true)
		prof_b.values.subtitle_size = 26 if int(prof_a.values.subtitle_size) != 26 else 17
		var key_ev := InputEventKey.new()
		key_ev.physical_keycode = KEY_K
		key_ev.shift_pressed = true
		var next_attack: Array = []
		for ev in prof_a.bindings.get("attack", []):
			if ev is Dictionary and String(ev.get("type", "")) in ["button", "axis"]:
				next_attack.append(ev.duplicate(true))
		next_attack.append(CODEC.encode(key_ev))
		prof_b.bindings.attack = next_attack
		check(settings_desk.model.manage("save", "", "甲方案", prof_a).ok and settings_desk.model.manage("save", "", "乙方案", prof_b).ok,
			"Two saved settings profiles seeded for comparison")
		settings_desk.refresh()
		var cmp_btn := settings_desk.window.find_child("CompareSavedSettings", true, false) as Button
		check(cmp_btn != null and cmp_btn.is_visible_in_tree(), "SettingsProfilesWindow exposes comparison launcher")
		if cmp_btn != null:
			cmp_btn.pressed.emit()
			await frames(5)
			var cmp_dialog: AcceptDialog = settings_desk.comparison
			check(is_instance_valid(cmp_dialog) and cmp_dialog.visible and cmp_dialog.left.has_focus(),
				"SettingsComparisonDialog opens with left selector focused")
			check(is_instance_valid(cmp_dialog.vernier_banner) and cmp_dialog.vernier_banner.visible,
				"SettingsComparisonDialog mounts visible ProfileDiffVernierBanner")
			check(cmp_dialog.vernier_banner.comparison_state == "diff" and cmp_dialog.vernier_banner.changed_count >= 2,
				"ProfileDiffVernierBanner displays live diff ratio across seeded profiles")
			var old_l: int = cmp_dialog.vernier_banner.left_index
			var old_r: int = cmp_dialog.vernier_banner.right_index
			cmp_dialog.swap_sides()
			await frames(2)
			check(cmp_dialog.vernier_banner.left_index == old_r and cmp_dialog.vernier_banner.right_index == old_l,
				"ProfileDiffVernierBanner swaps Left/Right signet badges live")
			cmp_dialog.scope.select(3)
			cmp_dialog.scope.item_selected.emit(3)
			await frames(2)
			check(cmp_dialog.vernier_banner.scope_index == 3 and cmp_dialog.vernier_banner.comparison_state == "identical",
				"ProfileDiffVernierBanner reflects controller-only identical scope live")
			cmp_dialog.only_changes.button_pressed = false
			cmp_dialog.only_changes.toggled.emit(false)
			await frames(2)
			check(not cmp_dialog.vernier_banner.only_changes, "ProfileDiffVernierBanner tracks only_changes toggle live")
			settings_desk.model.profiles["甲方案"].values.subtitle_size = 19
			cmp_dialog.render()
			await frames(2)
			check(cmp_dialog.vernier_banner.comparison_state == "stale",
				"ProfileDiffVernierBanner transitions to stale state on profile mutation")
			cmp_dialog.refresh()
			await frames(2)
			check(cmp_dialog.vernier_banner.comparison_state != "stale" and cmp_dialog.vernier_banner.last_primitive_count < MAX_PRIMS,
				"ProfileDiffVernierBanner clears stale state on reload within cap (%d < %d)" % [cmp_dialog.vernier_banner.last_primitive_count, MAX_PRIMS])
			check_window_fit(cmp_dialog, "SettingsComparisonDialog", Vector2i(1280, 720))
			cmp_dialog.hide()
			await frames(2)
			check(cmp_dialog.vernier_banner.comparison_state == "insufficient",
				"ProfileDiffVernierBanner clears comparison state on hide")
			await set_viewport_size(ui, Vector2i(960, 540))
			cmp_btn.pressed.emit()
			await frames(6)
			check_window_fit(cmp_dialog, "SettingsComparisonDialog", Vector2i(960, 540))
			cmp_dialog.hide()
			settings_desk.window.hide()
			await set_viewport_size(ui, Vector2i(1280, 720))

	# Clean teardown & leak-free audio retirement.
	world._close_overlays()
	await frames(2)
	RETIREMENT.retire_tree(world)
	world.queue_free()
	await frames(5)
	AUDIO._stream_cache.clear()
	AUDIO._npc_voice_cache.clear()
	check(await RETIREMENT.drain(self), "Production World audio owners retire leak-free")

	for fname in DirAccess.get_files_at("user://"):
		if fname.begins_with(SAVE_FIXTURE.get_file()):
			DirAccess.remove_absolute(ProjectSettings.globalize_path("user://" + fname))
	if not profile_store_path.is_empty():
		for suffix in ["", ".tmp", ".bak", ".previous"]:
			if FileAccess.file_exists(profile_store_path + suffix):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(profile_store_path + suffix))
