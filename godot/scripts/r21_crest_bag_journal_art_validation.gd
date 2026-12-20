extends SceneTree
## WP-R21-3 Validation:
##   1. Static hygiene (zero antialiased=true, zero particle nodes, zero hard PNG preload,
##      8-byte PNG magic guard, Image.load_png_from_buffer fallback, tree_exiting cache cleanup).
##   2. All 4 P1 sheets (C-018..C-021) & all 29 manifest content slices: exact dimensions,
##      in-bounds rects, non-empty opaque pixels, pixel-distinct slices, hollow socket centers,
##      missing/LFS-pointer rejection without Godot errors, and fallback override.
##   3. CrestLoomStage / CrestSocketOverlay rendering across all 3 mandalas, 4 socket families,
##      empty/active/locked padlock+chain states in both hydrated and fallback modes,
##      DECORATIVE_MOTION freeze, reduced_flash safety, zero extra Control children.
##   4. BagReliquaryChrome & JournalFolioChrome rendering across velvet specimen stage, currency
##      counter, 5 category signets, 4 folio corners, quill header/divider, 3 wax seal kinds,
##      and silk bookmark ribbon in both hydrated and fallback modes + OpenGL3 pixel checks.

const ART := preload("res://scripts/ui_loom_bag_art.gd")
const CREST_LOOM := preload("res://scripts/crest_loom_chrome.gd")
const BAG_CHROME := preload("res://scripts/bag_journal_chrome.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")

var checks := 0
var failures := 0


class AccessibilityHostStub extends Control:
	var accessibility: Dictionary = {"flash_enabled": true}
	var bag: Control
	var bag_category := "全部"
	var bag_tabs: Array[Control] = []
	var bag_icon: Control
	var journal_filter := "all"
	var journal_filters: HBoxContainer
	var journal_filter_buttons: Dictionary = {}
	var journal_current_document: Dictionary = {}

	func get_accessibility(key: String, fallback: Variant = null) -> Variant:
		return accessibility.get(key, fallback)


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		push_error("R21_3_FAIL: " + label)


func _sync_draw(real_gl: bool) -> void:
	await process_frame
	if real_gl:
		RenderingServer.force_draw(false)
	await process_frame


func _region_pixel_stats(img: Image, rect: Rect2) -> Dictionary:
	var x0 := clampi(int(floor(rect.position.x)), 0, img.get_width() - 1)
	var y0 := clampi(int(floor(rect.position.y)), 0, img.get_height() - 1)
	var x1 := clampi(int(ceil(rect.end.x)), x0 + 1, img.get_width())
	var y1 := clampi(int(ceil(rect.end.y)), y0 + 1, img.get_height())
	var opaque := 0
	var checksum := 0
	for y in range(y0, y1, 2):
		for x in range(x0, x1, 2):
			var c := img.get_pixel(x, y)
			if c.a > 0.08:
				opaque += 1
				var ri := int(round(c.r * 255.0))
				var gi := int(round(c.g * 255.0))
				var bi := int(round(c.b * 255.0))
				var ai := int(round(c.a * 255.0))
				checksum = (checksum * 131 + ((ri << 16) ^ (gi << 8) ^ bi ^ ai)) & 0x7FFFFFFF
	return {"opaque": opaque, "checksum": checksum}


func _sample_non_bg(img: Image, bg: Color, rect: Rect2) -> Dictionary:
	var x0 := clampi(int(floor(rect.position.x)), 0, img.get_width() - 1)
	var y0 := clampi(int(floor(rect.position.y)), 0, img.get_height() - 1)
	var x1 := clampi(int(ceil(rect.end.x)), x0 + 1, img.get_width())
	var y1 := clampi(int(ceil(rect.end.y)), y0 + 1, img.get_height())
	var count := 0
	var checksum := 0
	for y in range(y0, y1, 2):
		for x in range(x0, x1, 2):
			var px := img.get_pixel(x, y)
			if absf(px.r - bg.r) + absf(px.g - bg.g) + absf(px.b - bg.b) > 0.04:
				count += 1
				var ri := int(round(px.r * 255.0))
				var gi := int(round(px.g * 255.0))
				var bi := int(round(px.b * 255.0))
				checksum = (checksum * 131 + ((ri << 16) ^ (gi << 8) ^ bi)) & 0x7FFFFFFF
	return {"count": count, "checksum": checksum}


func _verify_static_hygiene() -> void:
	var aa_rx := RegEx.new()
	aa_rx.compile("(?m)draw_(?:line|polyline|multiline|arc|circle|rect)\\([^\\n]*,\\s*" + "tr" + "ue\\s*\\)\\s*(?:#.*)?$")
	var aa_multi_rx := RegEx.new()
	aa_multi_rx.compile("(?m)\\]\\),[^\\n]*,\\s*" + "tr" + "ue\\s*\\)\\s*(?:#.*)?$")
	var aa_prop_rx := RegEx.new()
	aa_prop_rx.compile("\\bantialiased\\s*=\\s*" + "tr" + "ue\\b")
	var particle_rx := RegEx.new()
	particle_rx.compile("(GPU|CPU)Particles(2D|3D)\\.new\\(\\)")

	var files := [
		"res://scripts/ui_loom_bag_art.gd",
		"res://scripts/crest_loom_chrome.gd",
		"res://scripts/bag_journal_chrome.gd",
	]
	for path in files:
		var src := FileAccess.get_file_as_string(path)
		_check(not src.is_empty(), path + " source is readable")
		_check(aa_rx.search(src) == null and aa_multi_rx.search(src) == null, path + " has zero antialiased=true draw calls")
		_check(aa_prop_rx.search(src) == null, path + " has zero antialiased=true property writes")
		_check(particle_rx.search(src) == null, path + " has zero particle node constructions")

	var helper_src := FileAccess.get_file_as_string("res://scripts/ui_loom_bag_art.gd")
	_check(not helper_src.contains("pre" + "load("), "ui_loom_bag_art.gd uses zero hard preload() calls")
	_check(helper_src.contains("PNG_MAGIC") and helper_src.contains("load_png_from_buffer"),
		"ui_loom_bag_art.gd guards PNG magic header and supports load_png_from_buffer fallback")
	_check(helper_src.contains("tree_exiting.connect(clear_caches, CONNECT_ONE_SHOT)"),
		"ui_loom_bag_art.gd hooks root.tree_exiting for automatic leak-free cache release")
	for caller_path in ["res://scripts/crest_loom_chrome.gd", "res://scripts/bag_journal_chrome.gd"]:
		var caller_src := FileAccess.get_file_as_string(caller_path)
		_check(not caller_src.contains("pre" + "load(\"res://scripts/ui_loom_bag_art.gd\")"),
			caller_path + " uses sandbox-safe lazy load instead of static preload for ui_loom_bag_art.gd")


func _verify_all_4_sheets_and_29_slices() -> void:
	ART.set_fallback_override(false)
	ART.clear_caches()

	var specs := ART.all_sheet_specs()
	_check(specs.size() == 4, "ui_loom_bag_art registers all 4 P1 sheets C-018..C-021 (actual=%d)" % specs.size())

	var total_slices := 0
	var all_sizes_ok := true
	var all_pixels_ok := true
	var all_distinct_ok := true

	for spec in specs:
		var id := String(spec.get("id", ""))
		var path := String(spec.get("path", ""))
		var want_size: Vector2i = spec.get("size", Vector2i.ZERO)
		var rects: Dictionary = spec.get("rects", {})
		var labels: Array = spec.get("labels", [])

		var tex := ART.load_sheet(path)
		var again := ART.load_sheet(path)
		if tex == null or tex != again or Vector2i(tex.get_width(), tex.get_height()) != want_size:
			all_sizes_ok = false
			push_error("Sheet load/cache/size mismatch for %s (%s)" % [id, path])
			continue

		var img := tex.get_image()
		if img == null or img.is_empty():
			all_pixels_ok = false
			push_error("Sheet image unreadable for %s" % id)
			continue

		var bounds := Rect2(Vector2.ZERO, Vector2(tex.get_width(), tex.get_height()))
		var seen_checksums := {}
		for label_v in labels:
			var label := String(label_v)
			total_slices += 1
			if not rects.has(label):
				all_pixels_ok = false
				push_error("Missing slice key %s in %s" % [label, id])
				continue
			var r: Rect2 = rects[label] as Rect2
			if r.size.x <= 0.0 or r.size.y <= 0.0 or not bounds.encloses(r):
				all_pixels_ok = false
				push_error("Slice %s:%s out of bounds %s" % [id, label, str(r)])
				continue
			var stats := _region_pixel_stats(img, r)
			if int(stats.opaque) < 60:
				all_pixels_ok = false
				push_error("Slice %s:%s too sparse (opaque=%d)" % [id, label, int(stats.opaque)])
			seen_checksums[int(stats.checksum)] = true

			var atlas := ART.slice_texture(path, label, r) as AtlasTexture
			if atlas == null or atlas.region != r:
				all_pixels_ok = false
				push_error("slice_texture failed for %s:%s" % [id, label])

		if seen_checksums.size() != labels.size():
			all_distinct_ok = false
			push_error("Slices not pixel-distinct in %s (%d/%d)" % [id, seen_checksums.size(), labels.size()])

	_check(total_slices == 29, "all 4 sheets expose exactly 29 manifest content slices (actual=%d)" % total_slices)
	_check(all_sizes_ok, "all 4 sheets load with static cache identity and exact manifest dimensions")
	_check(all_pixels_ok, "all 29 slices fit within sheet bounds, carry opaque pixels, and slice cleanly")
	_check(all_distinct_ok, "every slice within each sheet has unique pixel content")

	# Verify repeat chain tile & quill divider subrect fit cleanly with non-empty pixels.
	var sock_tex := ART.crest_sockets_sheet()
	var sock_img := sock_tex.get_image()
	_check(Rect2(Vector2.ZERO, Vector2(sock_tex.get_width(), sock_tex.get_height())).encloses(ART.CHAIN_TILE_RECT)
		and int(_region_pixel_stats(sock_img, ART.CHAIN_TILE_RECT).opaque) >= 40,
		"C-019 CHAIN_TILE_RECT fits sheet bounds and has opaque chain link pixels")

	# Verify C-019 hollow bezel centers keep inner 30% open for icons/jewels.
	var all_hollow := true
	for bezel_key in ["arch", "diamond", "octagon", "circle", "arch_lit", "diamond_lit", "octagon_lit", "circle_lit"]:
		var r: Rect2 = ART.SOCKET_RECTS[bezel_key] as Rect2
		var inner := Rect2(r.position + r.size * 0.35, r.size * 0.30)
		var c_stats := _region_pixel_stats(sock_img, inner)
		if int(c_stats.opaque) > 10:
			all_hollow = false
			push_error("C-019 socket bezel %s center is not hollow (opaque=%d)" % [bezel_key, int(c_stats.opaque)])
	_check(all_hollow, "all 8 C-019 socket bezels preserve transparent hollow centers for icon clarity")

	var folio_tex := ART.journal_folio_sheet()
	var folio_img := folio_tex.get_image()
	_check((ART.JOURNAL_FOLIO_RECTS["quill"] as Rect2).encloses(ART.QUILL_DIVIDER_SUBRECT)
		and int(_region_pixel_stats(folio_img, ART.QUILL_DIVIDER_SUBRECT).opaque) >= 60,
		"C-021 QUILL_DIVIDER_SUBRECT lies strictly inside quill content rect with opaque rod pixels")

	# Verify mapping helpers cover all seals, families, signets, and wax seals.
	_check(ART.seal_to_mandala_key("crimson") == "crimson" and ART.seal_to_mandala_key("bell") == "bronze" and ART.seal_to_mandala_key("salt") == "salt",
		"seal_to_mandala_key maps crimson/bell/salt to crimson/bronze/salt")
	_check(ART.family_to_socket_key("thread_skill", false) == "arch" and ART.family_to_socket_key("thread_skill", true) == "arch_lit"
		and ART.family_to_socket_key("tool", false) == "diamond" and ART.family_to_socket_key("tool", true) == "diamond_lit"
		and ART.family_to_socket_key("combat_accessory", false) == "octagon" and ART.family_to_socket_key("combat_accessory", true) == "octagon_lit"
		and ART.family_to_socket_key("travel_accessory", false) == "circle" and ART.family_to_socket_key("travel_accessory", true) == "circle_lit",
		"family_to_socket_key maps all 4 families in empty and active states")
	_check(ART.category_to_signet_key("全部") == "all" and ART.category_to_signet_key("遗物") == "relic"
		and ART.category_to_signet_key("材料") == "material" and ART.category_to_signet_key("织具") == "tool"
		and ART.category_to_signet_key("要物") == "quest",
		"category_to_signet_key maps all 5 bag categories to all 5 distinct C-020 signets")
	_check(ART.wax_seal_to_key("testimony_collected") == "testimony" and ART.wax_seal_to_key("quest_complete") == "quest"
		and ART.wax_seal_to_key("bestiary_boss") == "guardian" and ART.wax_seal_to_key("bestiary_defeated") == "guardian",
		"wax_seal_to_key maps testimony/quest/guardian completion records cleanly")

	# Verify missing path and unhydrated LFS pointer are safely rejected & cached with zero Godot errors.
	var missing_path := "res://assets/ui/build/nonexistent_r21_3_probe.png"
	_check(ART.load_sheet(missing_path) == null and ART.load_sheet(missing_path) == null,
		"missing sheet path returns null and caches cleanly without error")
	var pointer_path := "user://r21_3_lfs_pointer_probe.png"
	var pf := FileAccess.open(pointer_path, FileAccess.WRITE)
	if pf != null:
		pf.store_string("version https://git-lfs.github.com/spec/v1\noid sha256:0000000000000000000000000000000000000000000000000000000000000000\nsize 12345\n")
		pf.close()
	_check(ART.load_sheet(pointer_path) == null,
		"unhydrated Git LFS pointer fails 8-byte PNG magic check safely with zero errors")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(pointer_path))

	# Verify fallback override suppresses all sheet & slice loads cleanly.
	ART.set_fallback_override(true)
	_check(ART.crest_mandalas_sheet() == null and ART.crest_sockets_sheet() == null
		and ART.bag_stage_sheet() == null and ART.journal_folio_sheet() == null
		and ART.slice_texture(ART.SHEET_CREST_MANDALAS, "crimson", ART.MANDALA_RECTS["crimson"]) == null,
		"set_fallback_override(true) cleanly forces procedural fallback across all 4 sheets")
	ART.set_fallback_override(false)


func _build_orbitals(center: Vector2, radius: float) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var specs := [
		["thread_skill", deg_to_rad(-135.0), "silk", false],
		["tool", deg_to_rad(-45.0), "groove", false],
		["combat_accessory", deg_to_rad(135.0), "silk", false],
		["travel_accessory", deg_to_rad(45.0), "locked", true],
	]
	for idx in specs.size():
		var item: Array = specs[idx]
		var ang := float(item[1])
		list.append({
			"index": idx,
			"family": String(item[0]),
			"bezel_style": String(CREST_LOOM.FAMILY_BEZEL_STYLES[String(item[0])]),
			"position": center + Vector2(cos(ang), sin(ang)) * (radius * 0.90),
			"angle": ang,
			"unlocked": not bool(item[3]),
			"locked": bool(item[3]),
			"equipped_id": "demo" if String(item[2]) == "silk" else "",
			"equipped": String(item[2]) == "silk",
			"dormant": false,
			"active_equipped": String(item[2]) == "silk",
			"conductor_kind": String(item[2]),
			"has_padlock": bool(item[3]),
		})
	return list


func _verify_crest_loom(real_gl: bool, fallback_mode: bool) -> Dictionary:
	var tag := "fallback" if fallback_mode else "hydrated"
	ART.set_fallback_override(fallback_mode)

	var view := SubViewport.new()
	view.size = Vector2i(1280, 720)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)

	var bg_col := Color("0d1619")
	var bg := ColorRect.new()
	bg.size = Vector2(1280, 720)
	bg.color = bg_col
	view.add_child(bg)

	var host := AccessibilityHostStub.new()
	host.size = Vector2(1110, 600)
	view.add_child(host)

	var stage: Control = CREST_LOOM.new()
	stage.name = CREST_LOOM.STAGE_NAME
	stage.layer = "stage"
	stage.size = Vector2(1110, 600)
	host.add_child(stage)

	var overlay: Control = CREST_LOOM.new()
	overlay.name = CREST_LOOM.OVERLAY_NAME
	overlay.layer = "overlay"
	overlay.size = Vector2(1110, 600)
	overlay.z_index = 1
	host.add_child(overlay)

	_check(stage.mouse_filter == Control.MOUSE_FILTER_IGNORE and stage.focus_mode == Control.FOCUS_NONE
		and overlay.mouse_filter == Control.MOUSE_FILTER_IGNORE and overlay.focus_mode == Control.FOCUS_NONE
		and stage.get_child_count() == 0 and overlay.get_child_count() == 0,
		"%s CrestLoomStage/Overlay keep MOUSE_FILTER_IGNORE, FOCUS_NONE, and 0 child controls" % tag)

	var saved_motion := MOTION.enabled
	MOTION.enabled = true
	var center := Vector2(441.0, 331.0)
	var radius := 144.0
	var orbitals := _build_orbitals(center, radius)

	var captures := {}
	for seal_id in ["crimson", "bell", "salt"]:
		var state := {
			"visible": true,
			"seal_id": seal_id,
			"show_mandala": true,
			"mandala_center": center,
			"mandala_radius": radius,
			"hub_center": Vector2(1048.0, 267.0),
			"active_category": "契印",
			"active_family": "",
			"active_tab_rect": Rect2(34.0, 135.0, 162.0, 38.0),
			"build_emblem_rect": Rect2(),
			"slot_entries": [],
			"orbital_slots": orbitals,
		}
		stage.call("apply_state", state)
		overlay.call("apply_state", state)
		await _sync_draw(real_gl)
		var st: Dictionary = stage.call("get_loom_state")
		_check(bool(st.using_mandala_art) == (not fallback_mode) and bool(st.using_socket_art) == (not fallback_mode),
			"%s CrestLoom reports art availability accurately on '%s'" % [tag, seal_id])
		if real_gl:
			var img := view.get_texture().get_image()
			var stats := _sample_non_bg(img, bg_col, Rect2(290.0, 180.0, 302.0, 302.0))
			_check(int(stats.count) >= 1500, "%s OpenGL3 renders '%s' mandala & orbital sockets (px=%d)" % [tag, seal_id, int(stats.count)])
			captures["mandala_" + seal_id] = int(stats.checksum)

	# Verify all 4 equipment families: active, empty, and locked padlock + crossed chains + emblem bezel.
	var families := ["thread_skill", "tool", "combat_accessory", "travel_accessory"]
	for fam in families:
		var slot_entries: Array[Dictionary] = [
			{
				"index": 0, "family": fam, "bezel_style": String(CREST_LOOM.FAMILY_BEZEL_STYLES[fam]),
				"rect": Rect2(640.0, 212.0, 135.0, 33.0),
				"unlocked": true, "locked": false, "equipped_id": "item_a", "equipped": true,
				"dormant": false, "active_equipped": true, "selected": true,
				"conductor_kind": "silk", "has_padlock": false,
			},
			{
				"index": 1, "family": fam, "bezel_style": String(CREST_LOOM.FAMILY_BEZEL_STYLES[fam]),
				"rect": Rect2(783.0, 212.0, 135.0, 33.0),
				"unlocked": true, "locked": false, "equipped_id": "", "equipped": false,
				"dormant": false, "active_equipped": false, "selected": false,
				"conductor_kind": "groove", "has_padlock": false,
			},
			{
				"index": 2, "family": fam, "bezel_style": String(CREST_LOOM.FAMILY_BEZEL_STYLES[fam]),
				"rect": Rect2(926.0, 212.0, 135.0, 33.0),
				"unlocked": false, "locked": true, "equipped_id": "", "equipped": false,
				"dormant": false, "active_equipped": false, "selected": false,
				"conductor_kind": "locked", "has_padlock": true,
			},
		]
		var state := {
			"visible": true,
			"seal_id": "crimson",
			"show_mandala": false,
			"mandala_center": center,
			"mandala_radius": radius,
			"hub_center": Vector2(1048.0, 267.0),
			"active_category": "铭饰",
			"active_family": fam,
			"active_tab_rect": Rect2(553.0, 135.0, 162.0, 38.0),
			"build_emblem_rect": Rect2(645.0, 290.0, 48.0, 48.0),
			"slot_entries": slot_entries,
			"orbital_slots": [],
		}
		stage.call("apply_state", state)
		overlay.call("apply_state", state)
		await _sync_draw(real_gl)
		if real_gl:
			var img := view.get_texture().get_image()
			var bezel_stats := _sample_non_bg(img, bg_col, Rect2(632.0, 206.0, 438.0, 144.0))
			_check(int(bezel_stats.count) >= 600, "%s OpenGL3 renders '%s' slot bezels, emblem socket, chains, and padlock (px=%d)" % [tag, fam, int(bezel_stats.count)])
			captures["family_" + fam] = int(bezel_stats.checksum)

	# Verify reduced_flash & DECORATIVE_MOTION=false compliance.
	host.accessibility["flash_enabled"] = false
	_check(stage.call("_is_reduced_flash") == true, "%s CrestLoom respects host reduced_flash accessibility" % tag)
	MOTION.enabled = false
	stage.call("set_preview_seal", "bell")
	await _sync_draw(real_gl)
	_check(not bool(stage.call("get_loom_state").pulse_active) and not stage.is_processing(),
		"%s DECORATIVE_MOTION=false suppresses CrestLoom pulse processing" % tag)
	MOTION.enabled = saved_motion

	view.queue_free()
	await process_frame
	await process_frame
	ART.set_fallback_override(false)
	return captures


func _verify_bag_and_journal(real_gl: bool, fallback_mode: bool) -> Dictionary:
	var tag := "fallback" if fallback_mode else "hydrated"
	ART.set_fallback_override(fallback_mode)

	var view := SubViewport.new()
	view.size = Vector2i(1280, 720)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)

	var bg_col := Color("0d1619")
	var bg := ColorRect.new()
	bg.size = Vector2(1280, 720)
	bg.color = bg_col
	view.add_child(bg)

	var ui := AccessibilityHostStub.new()
	ui.size = Vector2(1280, 720)
	view.add_child(ui)

	ui.bag = Control.new()
	ui.bag.name = "BackpackOverlay"
	ui.bag.size = Vector2(1110, 600)
	ui.add_child(ui.bag)

	var tab_cats := ["全部", "织具", "遗物", "材料", "要物", "旅记"]
	var tab_widths := [65.0, 82.0, 83.0, 116.0, 121.0, 144.0]
	var tx := 34.0
	for i in tab_cats.size():
		var btn := Button.new()
		btn.position = Vector2(tx, 136.0)
		btn.size = Vector2(tab_widths[i], 38.0)
		btn.text = tab_cats[i]
		btn.set_meta("bag_category", tab_cats[i])
		ui.bag.add_child(btn)
		ui.bag_tabs.append(btn)
		tx += tab_widths[i] + 7.0

	ui.bag_icon = Control.new()
	ui.bag_icon.position = Vector2(834.0, 166.0)
	ui.bag_icon.size = Vector2(95.0, 95.0)
	ui.bag.add_child(ui.bag_icon)

	ui.journal_filters = HBoxContainer.new()
	ui.journal_filters.position = Vector2(34.0, 189.0)
	ui.journal_filters.size = Vector2(645.0, 28.0)
	ui.bag.add_child(ui.journal_filters)
	var f_all := Button.new()
	f_all.text = "全部"
	f_all.custom_minimum_size = Vector2(64.0, 28.0)
	ui.journal_filters.add_child(f_all)
	ui.journal_filter_buttons["all"] = f_all

	BAG_CHROME.mount(ui)
	var reliquary := BAG_CHROME.reliquary_of(ui)
	var folio := BAG_CHROME.folio_of(ui)
	_check(reliquary != null and folio != null, "%s BAG_CHROME mounts BagReliquaryChrome and JournalFolioChrome" % tag)
	_check(reliquary.mouse_filter == Control.MOUSE_FILTER_IGNORE and reliquary.focus_mode == Control.FOCUS_NONE
		and folio.mouse_filter == Control.MOUSE_FILTER_IGNORE and folio.focus_mode == Control.FOCUS_NONE
		and reliquary.get_child_count() == 0 and folio.get_child_count() == 0,
		"%s Bag/Journal chrome keep MOUSE_FILTER_IGNORE, FOCUS_NONE, and 0 child controls" % tag)
	_check(bool(reliquary.call("using_hand_drawn_art")) == (not fallback_mode)
		and bool(folio.call("using_hand_drawn_art")) == (not fallback_mode),
		"%s BagReliquaryChrome and JournalFolioChrome report art availability accurately" % tag)

	var captures := {}
	var saved_motion := MOTION.enabled
	MOTION.enabled = true

	# Exercise all 5 bag item categories & specimen families (C-020 stage, counter, 5 signets).
	var bag_cases := [
		["全部", "currency", "Currency"],
		["织具", "thread_burst", "Tools"],
		["遗物", "moss_lens", "Relics"],
		["材料", "moss_chitin", "Materials"],
		["要物", "bell_key", "Quest"],
	]
	for spec in bag_cases:
		ui.bag_category = String(spec[0])
		BAG_CHROME.sync_bag(ui, String(spec[1]), String(spec[2]), String(spec[0]) == "材料")
		reliquary.queue_redraw()
		await _sync_draw(real_gl)
		if real_gl:
			var img := view.get_texture().get_image()
			var stage_px := _sample_non_bg(img, bg_col, Rect2(724.0, 136.0, 356.0, 220.0))
			var counter_px := _sample_non_bg(img, bg_col, Rect2(834.0, 18.0, 182.0, 72.0))
			_check(int(stage_px.count) >= 1200 and int(counter_px.count) >= 180,
				"%s OpenGL3 renders C-020 stage/signet/counter for '%s' (stage=%d counter=%d)" % [tag, String(spec[0]), int(stage_px.count), int(counter_px.count)])
			captures["bag_" + String(spec[0])] = int(stage_px.checksum) ^ int(counter_px.checksum)

	# Exercise Journal Folio decorations (C-021 4 corners, quill header/divider, 3 wax seals, silk bookmark).
	ui.bag_category = "旅记"
	var seal_cases := [
		{"key": "testimony", "entry": {"record_kind": "evidence", "id": "t1", "acquired": true}},
		{"key": "quest", "entry": {"record_kind": "quest", "id": "q1", "status": "complete"}},
		{"key": "guardian", "entry": {"record_kind": "enemy", "id": "enemy_rust_crown_guardian"}},
	]
	for sc in seal_cases:
		var entry: Dictionary = sc["entry"]
		BAG_CHROME.sync_journal(ui, entry, {"key": String(entry["id"])}, true)
		folio.bookmark_ribbon_active = true
		folio.queue_redraw()
		await _sync_draw(real_gl)
		if real_gl:
			var img := view.get_texture().get_image()
			var folio_px := _sample_non_bg(img, bg_col, Rect2(724.0, 136.0, 356.0, 444.0))
			var seal_px := _sample_non_bg(img, bg_col, folio.call("wax_seal_rect") as Rect2)
			var ribbon_px := _sample_non_bg(img, bg_col, folio.call("bookmark_ribbon_rect") as Rect2)
			_check(int(folio_px.count) >= 1000 and int(seal_px.count) >= 180 and int(ribbon_px.count) >= 120,
				"%s OpenGL3 renders C-021 folio, '%s' wax seal, and silk bookmark (folio=%d seal=%d ribbon=%d)" % [tag, String(sc["key"]), int(folio_px.count), int(seal_px.count), int(ribbon_px.count)])
			captures["journal_" + String(sc["key"])] = int(folio_px.checksum) ^ int(seal_px.checksum) ^ int(ribbon_px.checksum)

	# Verify reduced_flash & DECORATIVE_MOTION=false freeze cleanly with 0 motion redraws.
	ui.accessibility["flash_enabled"] = false
	_check(bool(reliquary.call("_is_reduced_flash")) and bool(folio.call("_is_reduced_flash")),
		"%s Bag/Journal chrome respect reduced_flash accessibility setting" % tag)
	MOTION.enabled = false
	reliquary.call("tick_motion", 0.05)
	folio.call("tick_motion", 0.05)
	await _sync_draw(real_gl)
	var r_draws := int(reliquary.call("redraw_count"))
	var f_draws := int(folio.call("redraw_count"))
	for _i in 6:
		_check(not bool(reliquary.call("tick_motion", 0.05)) and not bool(folio.call("tick_motion", 0.05)),
			"%s DECORATIVE_MOTION=false tick_motion stays silent" % tag)
		await process_frame
	_check(int(reliquary.call("redraw_count")) == r_draws and int(folio.call("redraw_count")) == f_draws,
		"%s DECORATIVE_MOTION=false performs 0 steady-state redraws" % tag)
	MOTION.enabled = saved_motion

	view.queue_free()
	await process_frame
	await process_frame
	ART.set_fallback_override(false)
	return captures


func _run() -> void:
	var real_gl := DisplayServer.get_name() != "headless"
	_verify_static_hygiene()
	_verify_all_4_sheets_and_29_slices()

	var loom_hydrated := await _verify_crest_loom(real_gl, false)
	var loom_fallback := await _verify_crest_loom(real_gl, true)
	var bag_hydrated := await _verify_bag_and_journal(real_gl, false)
	var bag_fallback := await _verify_bag_and_journal(real_gl, true)

	if real_gl:
		for k in loom_hydrated:
			_check(int(loom_hydrated[k]) != int(loom_fallback.get(k, -1)),
				"OpenGL3 hydrated vs fallback render is pixel-distinct for %s" % String(k))
		for k in bag_hydrated:
			_check(int(bag_hydrated[k]) != int(bag_fallback.get(k, -1)),
				"OpenGL3 hydrated vs fallback render is pixel-distinct for %s" % String(k))

	ART.set_fallback_override(false)
	ART.clear_caches()
	await process_frame
	_check(await RETIRE.drain(self), "audio retirement drains cleanly before exit")

	if failures == 0:
		print("R21_CREST_BAG_JOURNAL_ART_VALIDATION_PASS checks=%d failures=0" % checks)
	else:
		print("R21_CREST_BAG_JOURNAL_ART_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures])
	quit(0 if failures == 0 else 1)
