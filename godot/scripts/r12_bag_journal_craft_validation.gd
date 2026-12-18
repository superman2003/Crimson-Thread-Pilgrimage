extends SceneTree
## WP-R12-2 validation: Pilgrim Bag velvet reliquary specimen stage, forged
## category signets, currency silk-cord framing, and illuminated journal folio.
const READY := preload("res://scripts/world_ready_validation_helper.gd")
const BAG_CHROME := preload("res://scripts/bag_journal_chrome.gd")
const BAG := preload("res://scripts/interface_bag.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const SCROLL := preload("res://scripts/reading_scroll.gd")
const ENEMY_JOURNAL := preload("res://scripts/enemy_journal.gd")
const LANGUAGE := preload("res://scripts/ui_language.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")
const MARK_STORE := preload("res://scripts/journal_mark_store.gd")

const SAVE_PATH := "user://r12_bag_journal_craft_validation.json"
const SLOT_A_SAVE_PATH := "user://r12_bag_journal_craft_slot_a.json"
const SLOT_B_SAVE_PATH := "user://r12_bag_journal_craft_slot_b.json"
const PREFS_PATH := "user://r12_bag_journal_craft_prefs.json"

var checks := 0
var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		push_error("FAIL: " + label)


func frames(count: int) -> void:
	for _i in count:
		await process_frame


func _send_key(key: Key) -> void:
	for held in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = held
		Input.parse_input_event(event)
		await frames(2)


func _focused_item() -> String:
	var owner := root.gui_get_focus_owner()
	return String(owner.get_meta("item_id", "")) if is_instance_valid(owner) else ""


func _non_overlapping_controls(ui: Control) -> Array[Control]:
	var list: Array[Control] = []
	for ctrl in [
		ui.bag_icon,
		ui.bag_name,
		ui.bag_category_label,
		ui.bag_description,
		ui.bag_pin,
		ui.journal_mark_button,
		ui.journal_star_button,
		ui.journal_batch_button,
		ui.journal_filters,
		ui.journal_tools,
		ui.journal_count,
		ui.bag_currency,
		ui.bag.get_node_or_null("BagSettingsButton"),
		ui.bag.get_node_or_null("BagPauseMenuButton"),
	]:
		if ctrl is Control and is_instance_valid(ctrl):
			list.append(ctrl)
	return list


func run() -> void:
	var saved_motion := MOTION.enabled
	var saved_locale := TranslationServer.get_locale()
	var saved_catalogue: Translation = LANGUAGE.installed
	var saved_title := root.title
	root.size = Vector2i(1280, 720)
	_cleanup_user_files()

	var world: Node = load("res://scenes/World.tscn").instantiate()
	world.world_resume = false
	world.world_save_path = SAVE_PATH
	root.add_child(world)
	await READY.wait_for(world)
	await frames(4)
	world.set_process(false)
	world.player.set_physics_process(false)
	for enemy in get_nodes_in_group("enemy"):
		enemy.set_physics_process(false)

	var ui: Control = world.ui_shell
	ui.journal_preferences_path = PREFS_PATH
	MOTION.enabled = true

	# 1. Chrome mounting, MOUSE_FILTER_IGNORE, Z-order, and geometric framing.
	var reliquary := BAG_CHROME.reliquary_of(ui)
	var folio := BAG_CHROME.folio_of(ui)
	check(reliquary != null and reliquary.get_parent() == ui.bag, "BackpackOverlay mounts BagReliquaryChrome")
	check(folio != null and folio.get_parent() == ui.bag, "BackpackOverlay mounts JournalFolioChrome")
	if reliquary == null or folio == null:
		_finish(world, saved_motion, saved_locale, saved_catalogue, saved_title)
		return
	check(reliquary.mouse_filter == Control.MOUSE_FILTER_IGNORE, "BagReliquaryChrome uses MOUSE_FILTER_IGNORE")
	check(folio.mouse_filter == Control.MOUSE_FILTER_IGNORE, "JournalFolioChrome uses MOUSE_FILTER_IGNORE")
	check(reliquary.get_index() < ui.bag_icon.get_index() and folio.get_index() < ui.bag_icon.get_index(),
		"chrome overlays sit behind bag_icon and text controls")
	check(reliquary.get_index() < ui.bag_description.get_index() and folio.get_index() < ui.bag_description.get_index(),
		"chrome overlays sit behind bag_description")
	check(reliquary.specimen_well_rect() == Rect2(724.0, 136.0, 356.0, 444.0),
		"BagReliquaryChrome frames the exact right-hand Specimen/Detail Well")
	var curr_rect: Rect2 = reliquary.currency_frame_rect()
	var pause_btn := ui.bag.get_node("BagPauseMenuButton") as Control
	var back_btn: Control = null
	for child in ui.bag.get_children():
		if child is Button and String(child.text) == "返回":
			back_btn = child
			break
	check(curr_rect.encloses(Rect2(ui.bag_currency.position, Vector2(40.0, 28.0)))
		and not curr_rect.intersects(pause_btn.get_rect())
		and (back_btn == null or not curr_rect.intersects(back_btn.get_rect())),
		"currency silk-cord frame encloses bag_currency without overlapping header buttons")
	var div_y: float = reliquary.divider_rule_y()
	check(div_y > ui.bag_category_label.position.y + ui.bag_category_label.size.y
		and div_y < ui.bag_description.position.y,
		"bone-needle divider rule sits cleanly between category header and description")

	# Seed representative items across all families for bag & detail verification.
	for item_id in ["thread_burst", "moss_lens", "moss_chitin", "shell_shards", "bell_key", "map_fragment", "quiet_sole", "heart_knot", "energy_spindle"]:
		world.inventory_counts[item_id] = maxi(1, int(world.inventory_counts.get(item_id, 0)))
	world.story_flags["item_map_fragment_returned"] = false
	world._toggle_backpack()
	await frames(3)
	check(ui.bag.visible and not folio.visible, "opening bag in default category keeps JournalFolioChrome hidden")

	# 2. Active bag_tabs underline tracking across all 6 categories.
	var expected_categories := ["全部", "织具", "遗物", "材料", "要物", "旅记"]
	check(ui.bag_tabs.size() == 6, "BackpackOverlay exposes all 6 category tabs")
	for i in expected_categories.size():
		var tab: Button = ui.bag_tabs[i]
		tab.pressed.emit()
		await frames(2)
		var expected_cat: String = expected_categories[i]
		check(ui.bag_category == expected_cat and reliquary.active_category == expected_cat
			and reliquary.active_tab_index == i and reliquary.active_tab_rect == Rect2(tab.position, tab.size),
			"BagReliquaryChrome tracks active tab underline for category '%s' (index=%d)" % [expected_cat, i])
		check(folio.visible == (expected_cat == "旅记"),
			"JournalFolioChrome visibility matches journal mode on tab '%s'" % expected_cat)

	# 3. Category-adaptive specimen pedestal halo tinting.
	ui.bag_tabs[0].pressed.emit()
	await frames(2)
	var family_cases := [
		["thread_burst", "tools", BAG_CHROME.PAL_THREAD],
		["moss_lens", "relics", BAG_CHROME.PAL_GOLD],
		["moss_chitin", "materials", BAG_CHROME.PAL_COPPER_SLATE],
		["bell_key", "quest", BAG_CHROME.PAL_IVORY_SEAL],
		["currency", "currency", BAG_CHROME.PAL_AMBER_WARM],
	]
	var seen_tints := {}
	for entry in family_cases:
		var item_id: String = entry[0]
		var expected_family: String = entry[1]
		var expected_tint: Color = entry[2]
		BAG.show_inventory_detail(ui, item_id)
		await frames(2)
		check(reliquary.specimen_family == expected_family and reliquary.specimen_tint() == expected_tint,
			"specimen pedestal adapts tint for %s -> %s" % [item_id, expected_family])
		seen_tints[expected_tint] = true
	check(seen_tints.size() == 5, "all 5 specimen families render distinct named-palette pedestal tints")

	# 4. Preserve #972 grid arrow navigation and #991/#992 material & shell_shards detail folding.
	world._refresh_backpack_overlay()
	await frames(3)
	check(ui.bag_grid.get_child_count() > ui.bag_grid.columns, "bag grid has >= 2 rows for arrow navigation check")
	if ui.bag_grid.get_child_count() > ui.bag_grid.columns:
		var tile0: Control = ui.bag_grid.get_child(0)
		var tile1: Control = ui.bag_grid.get_child(1)
		var tile_below: Control = ui.bag_grid.get_child(ui.bag_grid.columns)
		var id0: String = tile0.get_meta("item_id")
		var id1: String = tile1.get_meta("item_id")
		var id_below: String = tile_below.get_meta("item_id")
		world.backpack_selection = world.backpack_entry_ids.find(id0)
		world._refresh_backpack_overlay()
		await frames(2)
		ui.bag_grid.get_child(0).grab_focus()
		await frames(2)
		await _send_key(KEY_RIGHT)
		check(_focused_item() == id1 and ui.inventory_build_selection == id1 and reliquary.selected_item_id == id1,
			"#972 Right arrow updates focused tile, preview, and reliquary selection")
		await _send_key(KEY_LEFT)
		check(_focused_item() == id0 and ui.inventory_build_selection == id0 and reliquary.selected_item_id == id0,
			"#972 Left arrow restores first tile and reliquary selection")
		await _send_key(KEY_DOWN)
		check(_focused_item() == id_below and ui.inventory_build_selection == id_below and reliquary.selected_item_id == id_below,
			"#972 Down arrow moves one row and syncs reliquary specimen stage")
		await _send_key(KEY_UP)
		check(_focused_item() == id0 and ui.inventory_build_selection == id0,
			"#972 Up arrow restores top row cleanly")

	var details_btn := ui.bag.get_node("BagItemDetails") as Button
	for fold_item in ["moss_chitin", "shell_shards"]:
		BAG.show_inventory_detail(ui, fold_item)
		await frames(1)
		var short_copy: String = ui.bag_description.text
		check(details_btn.visible and not reliquary.detail_expanded and not short_copy.is_empty() and not short_copy.contains("\n"),
			"#991/#992 %s starts folded on single-line summary" % fold_item)
		details_btn.pressed.emit()
		await frames(1)
		check(reliquary.detail_expanded and ui.bag_description.text.length() > short_copy.length()
			and ui.bag_pin.position.x == 868.0 and ui.bag_pin.size.x == 200.0,
			"#991/#992 %s expands full lore while preserving BagPin geometry" % fold_item)
		details_btn.pressed.emit()
		await frames(1)
		check(not reliquary.detail_expanded and ui.bag_description.text == short_copy,
			"#991/#992 %s collapses back cleanly" % fold_item)

	# 5. Illuminated Journal & Bestiary Folio Ornaments, Wax Completion Seal, Bookmark Ribbon, and Zero Overlap.
	world.story_flags[ENEMY_JOURNAL.flag_for("moss_larva")] = true
	world.story_flags[ENEMY_JOURNAL.flag_for("rust_crown_guardian")] = true
	world.story_flags["evidence_known_testimony_01"] = true
	world.inventory_counts["testimony_01"] = 1
	ui.bag_tabs[5].pressed.emit()
	await frames(3)
	check(ui.bag_category == "旅记" and folio.visible and reliquary.specimen_family == "journal",
		"switching to Journal tab activates JournalFolioChrome and yields specimen pedestal halo")

	# Check active journal_filters indicator across multiple filters.
	for filter_id in ["all", "guide", "enemy", "evidence"]:
		var fbtn: Button = ui.journal_filter_buttons[filter_id]
		fbtn.pressed.emit()
		await frames(2)
		var ind: Rect2 = folio.active_filter_indicator_rect()
		check(folio.active_filter_id == filter_id and ind.has_area()
			and Rect2(Vector2.ZERO, ui.bag.size).encloses(ind)
			and not ind.intersects(ui.journal_tools.get_rect()),
			"JournalFolioChrome active filter indicator tracks '%s' without overlapping journal_tools" % filter_id)

	# Wax Completion Seal states: unsealed guide vs completed quest vs defeated mob vs defeated boss vs collected testimony.
	ui.journal_filter_buttons["guide"].pressed.emit()
	await frames(2)
	check(not folio.wax_seal_active and folio.wax_seal_kind.is_empty(),
		"field guide note does not display a completion wax seal")

	ui._show_journal_record({
		"id": "r12_completed_quest",
		"title": "归还失落的铭牌",
		"record_kind": "quest",
		"status": "complete",
		"reward_claimed": true,
		"description": "委托已圆满完成。",
		"steps": [{"label": "寻回铭牌", "complete": true}],
		"guidance": "已交付给委托人。",
	})
	await frames(2)
	check(folio.wax_seal_active and folio.wax_seal_kind == "quest_complete",
		"completed quest displays quest_complete Crimson-Gold Wax Seal")

	ui._show_journal_record({
		"id": "r12_active_quest",
		"title": "探寻未完委托",
		"record_kind": "quest",
		"status": "active",
		"description": "委托仍在进行中。",
		"steps": [{"label": "寻找线索", "complete": false}],
		"guidance": "继续探索。",
	})
	await frames(2)
	check(not folio.wax_seal_active, "in-progress quest withholds completion wax seal")

	ui.journal_filter_buttons["enemy"].pressed.emit()
	await frames(2)
	var saw_normal_enemy := false
	var saw_boss_enemy := false
	for doc in ui.journal_documents:
		var entry: Dictionary = doc.entry
		ui._show_journal_record(entry)
		await frames(1)
		if String(entry.get("id", "")) == "enemy_moss_larva":
			saw_normal_enemy = folio.wax_seal_active and folio.wax_seal_kind == "bestiary_defeated"
		elif String(entry.get("id", "")) == "enemy_rust_crown_guardian":
			saw_boss_enemy = folio.wax_seal_active and folio.wax_seal_kind == "bestiary_boss"
	check(saw_normal_enemy, "defeated ordinary bestiary record displays bestiary_defeated Wax Seal")
	check(saw_boss_enemy, "defeated Boss bestiary record displays bestiary_boss imperial Wax Seal")

	ui.journal_filter_buttons["evidence"].pressed.emit()
	await frames(2)
	var saw_testimony_seal := false
	for doc in ui.journal_documents:
		var entry: Dictionary = doc.entry
		if String(entry.get("record_kind", "")) == "evidence" and bool(entry.get("acquired", false)):
			ui._show_journal_record(entry)
			await frames(1)
			saw_testimony_seal = folio.wax_seal_active and folio.wax_seal_kind == "testimony_collected"
			break
	check(saw_testimony_seal, "collected testimony displays testimony_collected Wax Seal")

	# Bookmark ribbon toggle via real journal_star_button.
	ui.journal_filter_buttons["all"].pressed.emit()
	await frames(2)
	var longest: Dictionary = {}
	for doc in ui.journal_documents:
		if String(doc.text).length() > String(longest.get("text", "")).length():
			longest = doc
	check(not longest.is_empty(), "journal has a long document for bookmark and reading_scroll checks")
	if not longest.is_empty():
		ui._show_journal_record(longest.entry)
		await frames(3)
		check(not folio.bookmark_ribbon_active, "unstarred journal entry starts without bookmark ribbon")
		ui.journal_star_button.pressed.emit()
		await frames(2)
		check(folio.bookmark_ribbon_active, "starring journal entry reveals woven crimson silk Bookmark Ribbon")
		# Check zero overlap of BOTH wax seal and bookmark ribbon against all text/interactive controls.
		var seal_box: Rect2 = folio.wax_seal_rect()
		var ribbon_box: Rect2 = folio.bookmark_ribbon_rect()
		var controls := _non_overlapping_controls(ui)
		for ctrl in controls:
			var r := ctrl.get_rect()
			check(not seal_box.intersects(r), "wax seal does not overlap %s" % ctrl.name)
			check(not ribbon_box.intersects(r), "bookmark ribbon does not overlap %s" % ctrl.name)
		check(folio.folio_rect().encloses(seal_box) and folio.folio_rect().encloses(ribbon_box),
			"wax seal and bookmark ribbon remain cleanly inside the folio bounds")
		# Verify reading_scroll right-stick scrolling remains completely unobstructed on a long guide folio.
		ui.journal_filter_buttons["guide"].pressed.emit()
		await frames(2)
		var longest_guide: Dictionary = {}
		for doc in ui.journal_documents:
			if String(doc.text).length() > String(longest_guide.get("text", "")).length():
				longest_guide = doc
		if not longest_guide.is_empty():
			ui._show_journal_record(longest_guide.entry)
			await frames(4)
		check(SCROLL.scrollable(ui.bag_description) and SCROLL.target(ui) == ui.bag_description,
			"reading_scroll still targets bag_description unobstructed with JournalFolioChrome mounted")
		var bar: VScrollBar = ui.bag_description.get_v_scroll_bar()
		bar.value = 0.0
		await frames(2)
		SCROLL.scroll(ui, 60.0)
		check(bar.value > 20.0, "reading_scroll advances journal pane unobstructed")
		# Return to all filter and restore starred document for reduced-motion ribbon test.
		ui.journal_filter_buttons["all"].pressed.emit()
		await frames(2)
		ui._show_journal_record(longest.entry)
		await frames(2)
		# Verify U06 English switch preserves folio geometry and indicator fit.
		check(LANGUAGE.apply("en"), "switch bag/journal to English cleanly")
		await frames(2)
		check(reliquary.active_category == "旅记" and folio.visible and folio.active_filter_indicator_rect().has_area(),
			"U06 English locale preserves active tab and journal filter chrome")
		check(LANGUAGE.apply("zh_CN"), "restore Chinese locale cleanly")
		await frames(2)
		# Keep bookmark ribbon active for the motion freeze test below, then toggle off.

	# 6. DECORATIVE_MOTION.enabled = false zero-redraw steady state & hidden-overlay silence.
	MOTION.enabled = true
	ui.bag_tabs[1].pressed.emit()
	await frames(2)
	check(reliquary.has_active_motion(), "BagReliquaryChrome has gentle cosmetic motion when DECORATIVE_MOTION is enabled")
	var before_motion_tick: int = reliquary.motion_redraw_count()
	reliquary.tick_motion(0.05)
	check(reliquary.motion_redraw_count() > before_motion_tick, "BagReliquaryChrome advances 30Hz motion redraws when enabled")

	MOTION.enabled = false
	reliquary.tick_motion(0.05)
	await frames(3)
	check(not reliquary.has_active_motion(), "DECORATIVE_MOTION=false immediately silences BagReliquaryChrome motion")
	var steady_bag_draws: int = reliquary.redraw_count()
	var steady_bag_motion: int = reliquary.motion_redraw_count()
	for _step in 15:
		check(not reliquary.tick_motion(0.05), "BagReliquaryChrome tick_motion returns false in reduced-motion steady state")
		await process_frame
	check(reliquary.redraw_count() == steady_bag_draws and reliquary.motion_redraw_count() == steady_bag_motion,
		"BagReliquaryChrome incurs strictly 0 redraws in DECORATIVE_MOTION=false steady state (draws=%d->%d)" % [steady_bag_draws, reliquary.redraw_count()])

	ui.bag_tabs[5].pressed.emit()
	await frames(3)
	folio.tick_motion(0.05)
	await frames(3)
	check(not folio.has_active_motion(), "DECORATIVE_MOTION=false immediately silences JournalFolioChrome motion")
	var steady_folio_draws: int = folio.redraw_count()
	var steady_folio_motion: int = folio.motion_redraw_count()
	for _step in 15:
		check(not folio.tick_motion(0.05), "JournalFolioChrome tick_motion returns false in reduced-motion steady state")
		await process_frame
	check(folio.redraw_count() == steady_folio_draws and folio.motion_redraw_count() == steady_folio_motion,
		"JournalFolioChrome incurs strictly 0 redraws in DECORATIVE_MOTION=false steady state (draws=%d->%d)" % [steady_folio_draws, folio.redraw_count()])

	# Unstar and confirm bookmark ribbon clears cleanly even under reduced motion.
	if folio.bookmark_ribbon_active:
		ui.journal_star_button.pressed.emit()
		await frames(2)
		check(not folio.bookmark_ribbon_active, "unstarring journal entry hides Bookmark Ribbon cleanly")

	# 7. Persisted reading-mark silk ribbon cold-start load, slot-switch isolation & live JournalMarkDesk mutation sync.
	MOTION.enabled = true
	var desk: Node = ui.get_node_or_null("JournalMarkDesk")
	check(desk != null and not longest.is_empty(), "JournalMarkDesk is mounted for persisted bookmark ribbon checks")
	if desk != null and not longest.is_empty():
		ui.journal_filter_buttons["all"].pressed.emit()
		await frames(2)
		ui._show_journal_record(longest.entry)
		await frames(4)
		var target_doc: Dictionary = ui.journal_current_document.duplicate(true)
		var target_key := String(target_doc.get("key", ""))
		check(not target_key.is_empty() and not ui.journal_catalog.is_starred(target_key) and not folio.bookmark_ribbon_active,
			"target journal document starts unstarred with bookmark ribbon hidden")

		# (i) Pre-persist a reading mark for Slot A on disk, simulate fresh restart (unconfigured desk.model),
		#     reopen journal directly without opening JournalMarkDesk, and confirm silk ribbon displays immediately.
		var slot_a_seed := MARK_STORE.new()
		slot_a_seed.configure(SLOT_A_SAVE_PATH)
		var seed_res: Dictionary = slot_a_seed.capture(target_doc, 24.0, 200.0, 330.0, 16.0)
		check(bool(seed_res.get("ok", false)) and FileAccess.file_exists(slot_a_seed.path),
			"pre-persisted Slot A reading mark writes cleanly to disk")
		world._close_overlays()
		await frames(2)
		desk.model = MARK_STORE.new()
		world.world_save_path = SLOT_A_SAVE_PATH
		world._toggle_backpack()
		await frames(2)
		ui.bag_tabs[5].pressed.emit()
		await frames(3)
		ui._show_journal_record(longest.entry)
		await frames(4)
		check(desk.window == null or not desk.window.visible,
			"cold-start bookmark ribbon check runs without ever opening JournalMarkDesk")
		check(desk.model.scope == SLOT_A_SAVE_PATH and desk.model.records.has(target_key) and folio.bookmark_ribbon_active,
			"pre-persisted disk reading mark displays silk bookmark ribbon immediately upon opening journal")

		# (ii) Switch world_save_path to clean Slot B and empty scope: no cross-slot leakage.
		world.world_save_path = SLOT_B_SAVE_PATH
		ui.refresh_inventory()
		await frames(2)
		ui._show_journal_record(longest.entry)
		await frames(4)
		check(desk.model.scope == SLOT_B_SAVE_PATH and not desk.model.records.has(target_key) and not folio.bookmark_ribbon_active,
			"switching world_save_path to another slot clears stale slot bookmarks without leakage")
		world.world_save_path = SLOT_A_SAVE_PATH
		ui.refresh_inventory()
		await frames(2)
		ui._show_journal_record(longest.entry)
		await frames(4)
		check(folio.bookmark_ribbon_active, "switching back to Slot A restores its persisted bookmark ribbon immediately")
		world.world_save_path = ""
		ui._show_journal_record(longest.entry)
		await frames(2)
		check(not folio.bookmark_ribbon_active and desk.model.scope == SLOT_A_SAVE_PATH,
			"empty world_save_path hides persisted bookmark ribbon without clobbering active scope")

		# (iii) Live mutation sync inside JournalMarkDesk: save_position, remove_mark, and reload_marks update ribbon immediately.
		world.world_save_path = SLOT_B_SAVE_PATH
		ui.refresh_inventory()
		await frames(2)
		ui._show_journal_record(longest.entry)
		await frames(4)
		check(not folio.bookmark_ribbon_active and not desk.launcher.disabled,
			"Slot B journal entry starts unmarked with JournalMarkDesk launcher enabled")
		desk.launcher.pressed.emit()
		await frames(2)
		check(is_instance_valid(desk.window) and desk.window.visible, "JournalMarkDesk opens cleanly for live ribbon sync")
		desk.save_button.pressed.emit()
		await frames(2)
		check(desk.model.records.has(target_key) and folio.bookmark_ribbon_active,
			"saving a reading mark via JournalMarkDesk immediately activates the silk bookmark ribbon")
		desk.remove_button.pressed.emit()
		await frames(2)
		check(not desk.model.records.has(target_key) and not folio.bookmark_ribbon_active,
			"removing a reading mark via JournalMarkDesk immediately hides the silk bookmark ribbon")
		var external_seed := MARK_STORE.new()
		external_seed.configure(SLOT_B_SAVE_PATH)
		var ext_res: Dictionary = external_seed.capture(target_doc, 16.0, 200.0, 330.0, 16.0)
		check(bool(ext_res.get("ok", false)), "external mark file update writes cleanly for reload_marks check")
		desk.reload_marks()
		await frames(2)
		check(desk.model.records.has(target_key) and folio.bookmark_ribbon_active,
			"reload_marks via JournalMarkDesk immediately refreshes the silk bookmark ribbon")
		desk.remove_button.pressed.emit()
		await frames(2)
		check(not folio.bookmark_ribbon_active, "removing reloaded mark clears the silk bookmark ribbon cleanly")
		desk.window.hide()
		await frames(2)
		world.world_save_path = SAVE_PATH
		ui.refresh_inventory()
		await frames(2)

	# Re-enable motion, close overlay, and confirm zero idle redraws while hidden.
	MOTION.enabled = true
	world._close_overlays()
	await frames(3)
	check(not ui.bag.visible and not reliquary.has_active_motion() and not folio.has_active_motion(),
		"closing BackpackOverlay halts all decorative motion")
	var hidden_rel_draws: int = reliquary.redraw_count()
	var hidden_fol_draws: int = folio.redraw_count()
	await frames(10)
	check(reliquary.redraw_count() == hidden_rel_draws and folio.redraw_count() == hidden_fol_draws,
		"hidden BackpackOverlay incurs strictly 0 chrome redraws")

	_finish(world, saved_motion, saved_locale, saved_catalogue, saved_title)


func _finish(world: Node, saved_motion: bool, saved_locale: String, saved_catalogue: Translation, saved_title: String) -> void:
	MOTION.enabled = saved_motion
	LANGUAGE.uninstall()
	LANGUAGE.installed = saved_catalogue
	if saved_catalogue != null:
		TranslationServer.add_translation(saved_catalogue)
	if TranslationServer.get_locale() == saved_locale:
		notification(MainLoop.NOTIFICATION_TRANSLATION_CHANGED)
	else:
		TranslationServer.set_locale(saved_locale)
	root.title = saved_title

	RETIRE.retire_tree(world)
	world.free()
	await frames(2)
	preload("res://scripts/audio_director.gd")._stream_cache.clear()
	preload("res://scripts/audio_director.gd")._npc_voice_cache.clear()
	check(await RETIRE.drain(self), "audio retirement drains cleanly before exit")
	_cleanup_user_files()
	if failures.is_empty():
		print("R12_BAG_JOURNAL_CRAFT_VALIDATION_PASS checks=%d failures=0" % checks)
		quit(0)
	else:
		push_error("R12_BAG_JOURNAL_CRAFT_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures.size()])
		quit(1)


func _cleanup_user_files() -> void:
	var targets: Array[String] = [SAVE_PATH, SLOT_A_SAVE_PATH, SLOT_B_SAVE_PATH, PREFS_PATH]
	for scope_path in [SAVE_PATH, SLOT_A_SAVE_PATH, SLOT_B_SAVE_PATH]:
		targets.append("user://journal_marks_" + scope_path.sha256_text() + ".cfg")
	for base in targets:
		for suffix in ["", ".tmp", ".bak", ".pending.tmp"]:
			var full := ProjectSettings.globalize_path(base + suffix)
			if FileAccess.file_exists(full):
				DirAccess.remove_absolute(full)
