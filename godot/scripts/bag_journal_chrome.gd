extends RefCounted
## WP-R12-2: Pilgrim Bag velvet reliquary specimen stage, forged bone-needle
## category signets, currency silk-cord framing, and illuminated journal folio.
const MOTION := preload("res://scripts/decorative_motion.gd")
const LOOM_BAG_ART_PATH := "res://scripts/ui_loom_bag_art.gd"

## Named palette constants (U01 palette contract; zero inline literal text colours).
const PAL_INK := Color("091719")
const PAL_DARK_IRON := Color("10191d")
const PAL_FORGED_SLATE := Color("1e2c32")
const PAL_COLD_IRON := Color("768690")
const PAL_SILVER_EDGE := Color("ccd7dd")
const PAL_BRASS_DARK := Color("4a3820")
const PAL_BRASS := Color("c59c5b")
const PAL_GOLD := Color("bca07a")
const PAL_COPPER := Color("b29168")
const PAL_BONE := Color("e8d7b8")
const PAL_THREAD := Color("c85450")
const PAL_SILK_SHADOW := Color("491d22")
const PAL_SILK_GLINT := Color("f2baa6")
const PAL_VELVET_RELIQUARY := Color("131b1f")
const PAL_AMBER_WARM := Color("d69d52")
const PAL_COPPER_SLATE := Color("6a8086")
const PAL_IVORY_SEAL := Color("dfd3b8")
const PAL_PARCHMENT_EDGE := Color("9a8668")
const PAL_WAX_CRIMSON := Color("8f292b")
const PAL_WAX_GOLD := Color("dfbe7b")

const WELL_RECT := Rect2(724.0, 136.0, 356.0, 444.0)
const CURRENCY_FRAME_RECT := Rect2(840.0, 23.0, 170.0, 42.0)
const DIVIDER_RULE_Y := 347.0
const LOWER_RULE_Y := 523.5
const DESCRIPTION_FRAME_RECT := Rect2(734.0, 351.0, 338.0, 166.0)
const WAX_SEAL_CENTER := Vector2(1024.0, 204.0)
const WAX_SEAL_RADIUS := 25.0
const BOOKMARK_RIBBON_RECT := Rect2(752.0, 138.0, 22.0, 82.0)

const ANIM_FRAME_SECONDS := 1.0 / 30.0
const TAB_SLIDE_SECONDS := 0.18
const HALO_BLOOM_SECONDS := 0.26
const SEAL_STAMP_SECONDS := 0.24

const BOSS_ENEMY_IDS := [
	"enemy_rust_crown_guardian",
	"enemy_sunken_hammer_smith",
	"enemy_saltwhite_contract_judge",
	"enemy_broken_string_gardener",
	"enemy_silent_pilgrim_commander",
	"enemy_silent_crown_core",
]


static func mount(ui: Node) -> void:
	if ui == null or not is_instance_valid(ui) or not is_instance_valid(ui.bag):
		return
	var reliquary := ui.bag.get_node_or_null("BagReliquaryChrome") as BagReliquaryChrome
	if reliquary == null:
		reliquary = BagReliquaryChrome.new()
		reliquary.name = "BagReliquaryChrome"
		reliquary.position = Vector2.ZERO
		reliquary.size = ui.bag.size
		reliquary.mouse_filter = Control.MOUSE_FILTER_IGNORE
		reliquary.focus_mode = Control.FOCUS_NONE
		ui.bag.add_child(reliquary)
	var folio := ui.bag.get_node_or_null("JournalFolioChrome") as JournalFolioChrome
	if folio == null:
		folio = JournalFolioChrome.new()
		folio.name = "JournalFolioChrome"
		folio.position = Vector2.ZERO
		folio.size = ui.bag.size
		folio.mouse_filter = Control.MOUSE_FILTER_IGNORE
		folio.focus_mode = Control.FOCUS_NONE
		folio.visible = false
		ui.bag.add_child(folio)
	# Keep both ornamental layers right after the frame and wells, strictly behind icons, labels and buttons.
	var target_index := mini(3, maxi(0, ui.bag.get_child_count() - 2))
	if reliquary.get_index() != target_index:
		ui.bag.move_child(reliquary, target_index)
	var folio_index := mini(target_index + 1, ui.bag.get_child_count() - 1)
	if folio.get_index() != folio_index:
		ui.bag.move_child(folio, folio_index)
	reliquary.bind_host(ui)
	folio.bind_host(ui)


static func reliquary_of(ui: Node) -> Control:
	if ui == null or not is_instance_valid(ui) or not is_instance_valid(ui.bag):
		return null
	return ui.bag.get_node_or_null("BagReliquaryChrome") as Control


static func folio_of(ui: Node) -> Control:
	if ui == null or not is_instance_valid(ui) or not is_instance_valid(ui.bag):
		return null
	return ui.bag.get_node_or_null("JournalFolioChrome") as Control


static func sync_bag(ui: Node, selected_item_id: String = "", raw_category: String = "", detail_expanded: bool = false) -> void:
	if ui == null or not is_instance_valid(ui) or not is_instance_valid(ui.bag):
		return
	mount(ui)
	var reliquary := ui.bag.get_node_or_null("BagReliquaryChrome") as BagReliquaryChrome
	if reliquary != null:
		reliquary.sync_state(ui, selected_item_id, raw_category, detail_expanded)
	if String(ui.bag_category) != "旅记":
		var folio := ui.bag.get_node_or_null("JournalFolioChrome") as JournalFolioChrome
		if folio != null:
			folio.set_journal_active(false)


static func sync_journal(ui: Node, entry: Dictionary = {}, document: Dictionary = {}, has_entry: bool = false) -> void:
	if ui == null or not is_instance_valid(ui) or not is_instance_valid(ui.bag):
		return
	mount(ui)
	var reliquary := ui.bag.get_node_or_null("BagReliquaryChrome") as BagReliquaryChrome
	if reliquary != null:
		reliquary.sync_state(ui, "", "Journal", false)
	var folio := ui.bag.get_node_or_null("JournalFolioChrome") as JournalFolioChrome
	if folio != null:
		folio.sync_entry(ui, entry, document, has_entry)


static func sync_journal_marks(ui: Node) -> void:
	if ui == null or not is_instance_valid(ui) or not is_instance_valid(ui.bag):
		return
	var folio := ui.bag.get_node_or_null("JournalFolioChrome") as JournalFolioChrome
	if folio != null and String(ui.bag_category) == "旅记":
		folio.sync_marks(ui)


class BagReliquaryChrome extends Control:
	var _ui_ref: WeakRef
	var _owner_connected := false
	var active_category := "全部"
	var active_tab_index := 0
	var active_tab_rect := Rect2(34.0, 136.0, 65.0, 38.0)
	var tab_strip_span := Vector2(34.0, 680.0)
	var tab_bottom_y := 174.0
	var specimen_family := "empty"
	var selected_item_id := ""
	var detail_expanded := false
	var is_pinned := false
	var is_wish_deliverable := false
	var icon_center := Vector2(881.5, 213.5)

	var _indicator_x := 34.0
	var _indicator_w := 65.0
	var _slide_from_x := 34.0
	var _slide_from_w := 65.0
	var _slide_timer := 0.0
	var _halo_bloom_timer := 0.0
	var _pulse_elapsed := 0.0
	var _motion_clock := 0.0
	var _last_drawn_active := false
	var _initialized := false
	var _draw_calls := 0
	var _motion_redraws := 0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		set_process(false)
		resized.connect(queue_redraw)

	static var _art_script_present := -1

	static func _loom_bag_art() -> Variant:
		if _art_script_present == -1:
			_art_script_present = 1 if ResourceLoader.exists(LOOM_BAG_ART_PATH) else 0
		if _art_script_present == 0:
			return null
		return load(LOOM_BAG_ART_PATH)

	func using_hand_drawn_art() -> bool:
		var art: Variant = _loom_bag_art()
		return art != null and (art.bag_stage_sheet() as Texture2D) != null

	func _is_reduced_flash() -> bool:
		var art: Variant = _loom_bag_art()
		if art == null:
			return false
		var ui := _host_ui()
		if ui != null:
			return bool(art.is_reduced_flash(ui))
		return bool(art.is_reduced_flash(self))

	func _notification(what: int) -> void:
		if what == NOTIFICATION_TRANSLATION_CHANGED:
			_refresh_tab_geometry()
			queue_redraw()

	func bind_host(ui: Node) -> void:
		_ui_ref = weakref(ui)
		if not _owner_connected and is_instance_valid(ui.bag):
			_owner_connected = true
			ui.bag.visibility_changed.connect(_on_bag_visibility_changed)

	func _on_bag_visibility_changed() -> void:
		var ui := _host_ui()
		if ui == null or not is_instance_valid(ui.bag) or not ui.bag.visible:
			_slide_timer = 0.0
			_halo_bloom_timer = 0.0
			_motion_clock = 0.0
			_last_drawn_active = false
			_indicator_x = active_tab_rect.position.x
			_indicator_w = active_tab_rect.size.x
			set_process(false)
			return
		_refresh_tab_geometry()
		if not MOTION.enabled:
			_indicator_x = active_tab_rect.position.x
			_indicator_w = active_tab_rect.size.x
			_slide_timer = 0.0
			_halo_bloom_timer = 0.0
			_last_drawn_active = false
			set_process(false)
		else:
			set_process(has_active_motion())
		queue_redraw()

	func _host_ui() -> Node:
		if _ui_ref == null:
			return null
		var ui: Variant = _ui_ref.get_ref()
		if ui is Node and is_instance_valid(ui) and not ui.is_queued_for_deletion():
			return ui
		return null

	func specimen_well_rect() -> Rect2:
		return WELL_RECT

	func currency_frame_rect() -> Rect2:
		return CURRENCY_FRAME_RECT

	func divider_rule_y() -> float:
		return DIVIDER_RULE_Y

	func specimen_tint() -> Color:
		return _family_tint(specimen_family)

	static func _resolve_specimen_family(item_id: String, raw_category: String, bag_category: String) -> String:
		if bag_category == "旅记":
			return "journal"
		if item_id.is_empty():
			return "empty"
		if item_id == "currency" or raw_category == "Currency":
			return "currency"
		if raw_category in ["Tools", "Abilities", "Charms", "Upgrades"]:
			return "tools"
		if raw_category == "Relics":
			return "relics"
		if raw_category == "Materials":
			return "materials"
		if raw_category in ["Quest", "Combat"]:
			return "quest"
		match bag_category:
			"织具":
				return "tools"
			"遗物":
				return "relics"
			"材料":
				return "materials"
			"要物":
				return "quest"
		return "currency"

	static func _family_tint(family: String) -> Color:
		match family:
			"tools":
				return PAL_THREAD
			"relics":
				return PAL_GOLD
			"materials":
				return PAL_COPPER_SLATE
			"quest":
				return PAL_IVORY_SEAL
			"currency":
				return PAL_AMBER_WARM
		return PAL_COLD_IRON

	func redraw_count() -> int:
		return _draw_calls

	func motion_redraw_count() -> int:
		return _motion_redraws

	func has_active_motion() -> bool:
		if not MOTION.enabled:
			return false
		if not is_inside_tree() or not is_visible_in_tree():
			return false
		if _slide_timer > 0.0 or _halo_bloom_timer > 0.0:
			return true
		return specimen_family != "journal" and specimen_family != "empty"

	func _refresh_tab_geometry() -> void:
		var ui := _host_ui()
		if ui == null or not ("bag_tabs" in ui):
			return
		var tabs: Array = ui.bag_tabs
		if tabs.is_empty():
			return
		var min_x := INF
		var max_x := 0.0
		var max_bottom := tab_bottom_y
		var found_index := -1
		for i in tabs.size():
			var tab := tabs[i] as Control
			if not is_instance_valid(tab):
				continue
			min_x = minf(min_x, tab.position.x)
			max_x = maxf(max_x, tab.position.x + tab.size.x)
			max_bottom = maxf(max_bottom, tab.position.y + tab.size.y)
			var cat := String(tab.get_meta("bag_category", tab.text))
			if cat == active_category:
				found_index = i
				active_tab_rect = Rect2(tab.position, tab.size)
		if min_x < max_x:
			tab_strip_span = Vector2(min_x, max_x)
			tab_bottom_y = max_bottom
		if found_index >= 0:
			active_tab_index = found_index
		if is_instance_valid(ui.bag_icon):
			icon_center = ui.bag_icon.position + ui.bag_icon.size * 0.5

	func sync_state(ui: Node, next_item_id: String, raw_category: String, next_expanded: bool) -> void:
		bind_host(ui)
		var next_category := String(ui.bag_category)
		var next_family: String = _resolve_specimen_family(next_item_id, raw_category, next_category)
		var next_pinned := false
		var next_wish := false
		if not next_item_id.is_empty() and "level" in ui and is_instance_valid(ui.level):
			var flags: Variant = ui.level.get("story_flags")
			if flags is Dictionary:
				next_pinned = bool(flags.get("ui_pin_" + next_item_id, false))
			if "bag_grid" in ui and is_instance_valid(ui.bag_grid):
				for child in ui.bag_grid.get_children():
					if String(child.get_meta("item_id", "")) == next_item_id:
						next_wish = bool(child.get_meta("wish_deliverable", false))
						break
		var prev_category := active_category
		var prev_item := selected_item_id
		var prev_rect := active_tab_rect
		var prev_family := specimen_family
		var prev_expanded := detail_expanded
		var prev_pinned := is_pinned
		var prev_wish := is_wish_deliverable
		active_category = next_category
		_refresh_tab_geometry()
		var changed := (
			not _initialized
			or prev_category != active_category
			or prev_rect != active_tab_rect
			or prev_item != next_item_id
			or prev_family != next_family
			or prev_expanded != next_expanded
			or prev_pinned != next_pinned
			or prev_wish != next_wish
		)
		selected_item_id = next_item_id
		specimen_family = next_family
		detail_expanded = next_expanded
		is_pinned = next_pinned
		is_wish_deliverable = next_wish
		if not _initialized:
			_initialized = true
			_indicator_x = active_tab_rect.position.x
			_indicator_w = active_tab_rect.size.x
			_slide_timer = 0.0
			_halo_bloom_timer = 0.0
		elif MOTION.enabled and is_visible_in_tree():
			if prev_category != active_category or not is_equal_approx(prev_rect.position.x, active_tab_rect.position.x):
				_slide_from_x = _indicator_x
				_slide_from_w = _indicator_w
				_slide_timer = TAB_SLIDE_SECONDS
			if prev_item != next_item_id or prev_family != next_family:
				_halo_bloom_timer = HALO_BLOOM_SECONDS if next_family not in ["journal", "empty"] else 0.0
		else:
			_indicator_x = active_tab_rect.position.x
			_indicator_w = active_tab_rect.size.x
			_slide_timer = 0.0
			_halo_bloom_timer = 0.0
		set_process(has_active_motion())
		if changed:
			queue_redraw()

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			set_process(false)
			return
		tick_motion(delta)
		if not has_active_motion() and not _last_drawn_active:
			set_process(false)

	func tick_motion(delta: float) -> bool:
		if not MOTION.enabled:
			var had_transient := _slide_timer > 0.0 or _halo_bloom_timer > 0.0 or _last_drawn_active
			_slide_timer = 0.0
			_halo_bloom_timer = 0.0
			_indicator_x = active_tab_rect.position.x
			_indicator_w = active_tab_rect.size.x
			_motion_clock = 0.0
			_last_drawn_active = false
			set_process(false)
			if had_transient:
				queue_redraw()
				return true
			return false
		if not has_active_motion():
			_motion_clock = 0.0
			if _last_drawn_active:
				_last_drawn_active = false
				queue_redraw()
				return true
			return false
		if not is_finite(delta) or delta <= 0.0:
			return false
		var step := minf(delta, 0.1)
		_pulse_elapsed += step
		_last_drawn_active = true
		var finished := false
		if _slide_timer > 0.0:
			_slide_timer = maxf(0.0, _slide_timer - step)
			var p := clampf(1.0 - _slide_timer / TAB_SLIDE_SECONDS, 0.0, 1.0)
			var ease_p := 1.0 - pow(1.0 - p, 3.0)
			_indicator_x = lerpf(_slide_from_x, active_tab_rect.position.x, ease_p)
			_indicator_w = lerpf(_slide_from_w, active_tab_rect.size.x, ease_p)
			if _slide_timer <= 0.0:
				_indicator_x = active_tab_rect.position.x
				_indicator_w = active_tab_rect.size.x
				finished = true
		if _halo_bloom_timer > 0.0:
			_halo_bloom_timer = maxf(0.0, _halo_bloom_timer - step)
			if _halo_bloom_timer <= 0.0:
				finished = true
		_motion_clock += step
		if finished or _motion_clock >= ANIM_FRAME_SECONDS:
			if _motion_clock >= ANIM_FRAME_SECONDS:
				_motion_clock = fmod(_motion_clock, ANIM_FRAME_SECONDS)
			_motion_redraws += 1
			queue_redraw()
			return true
		return false

	func _draw_diamond(c: Vector2, radius: float, tint: Color, width: float = 1.0) -> void:
		var pts := PackedVector2Array([
			c + Vector2(0.0, -radius),
			c + Vector2(radius * 0.72, 0.0),
			c + Vector2(0.0, radius),
			c + Vector2(-radius * 0.72, 0.0),
			c + Vector2(0.0, -radius),
		])
		draw_polyline(pts, tint, width, false)

	func _draw_filled_diamond(c: Vector2, radius: float, tint: Color) -> void:
		var pts := PackedVector2Array([
			c + Vector2(0.0, -radius),
			c + Vector2(radius * 0.72, 0.0),
			c + Vector2(0.0, radius),
			c + Vector2(-radius * 0.72, 0.0),
		])
		draw_colored_polygon(pts, tint)

	func _draw_rivet(c: Vector2, r: float, gilded: bool) -> void:
		draw_circle(c + Vector2(0.5, 0.7), r + 0.45, Color(PAL_INK, 0.68))
		draw_circle(c, r, PAL_BRASS if gilded else PAL_COLD_IRON)
		draw_circle(c - Vector2(r * 0.32, r * 0.32), maxf(0.65, r * 0.42), PAL_BONE if gilded else PAL_SILVER_EDGE)

	func _draw_corner_spandrel(corner: Vector2, sx: float, sy: float, accent: Color) -> void:
		var outer := PackedVector2Array([
			corner,
			corner + Vector2(sx * 24.0, 0.0),
			corner + Vector2(sx * 16.0, sy * 5.0),
			corner + Vector2(sx * 5.0, sy * 16.0),
			corner + Vector2(0.0, sy * 24.0),
		])
		draw_colored_polygon(outer, Color(PAL_FORGED_SLATE, 0.88))
		var edge := outer.duplicate()
		edge.append(outer[0])
		draw_polyline(edge, Color(PAL_BRASS, 0.78), 1.05, false)
		draw_line(corner + Vector2(sx * 2.0, sy * 2.0), corner + Vector2(sx * 14.0, sy * 2.0), Color(PAL_SILVER_EDGE, 0.45), 0.7, false)
		draw_line(corner + Vector2(sx * 2.0, sy * 2.0), corner + Vector2(sx * 2.0, sy * 14.0), Color(PAL_SILVER_EDGE, 0.45), 0.7, false)
		_draw_rivet(corner + Vector2(sx * 6.5, sy * 6.5), 1.65, true)
		draw_circle(corner + Vector2(sx * 14.5, sy * 3.0), 1.0, Color(accent, 0.72))
		draw_circle(corner + Vector2(sx * 3.0, sy * 14.5), 1.0, Color(accent, 0.72))

	func _draw_specimen_well() -> void:
		var rect := WELL_RECT
		var is_journal := specimen_family == "journal"
		var accent := specimen_tint()
		# Deep velvet specimen backdrop inside the right well (subtler under journal folio).
		var inner := rect.grow(-2.0)
		draw_rect(inner, Color(PAL_VELVET_RELIQUARY, 0.32 if not is_journal else 0.16))
		# Outer cold-iron & inner engraved antique-brass double reliquary border.
		draw_rect(rect, Color(PAL_COLD_IRON, 0.62 if not is_journal else 0.42), false, 1.25, false)
		var brass_inset := rect.grow(-4.0)
		draw_rect(brass_inset, Color(PAL_BRASS, 0.56 if not is_journal else 0.34), false, 0.85, false)
		# Four forged corner spandrels with antique-brass rivets.
		_draw_corner_spandrel(rect.position, 1.0, 1.0, accent)
		_draw_corner_spandrel(Vector2(rect.end.x, rect.position.y), -1.0, 1.0, accent)
		_draw_corner_spandrel(Vector2(rect.position.x, rect.end.y), 1.0, -1.0, accent)
		_draw_corner_spandrel(rect.end, -1.0, -1.0, accent)
		if is_journal:
			return
		# Subtle top keystone finial (kept strictly at y >= 133 to stay clear of More tool buttons at y <= 129).
		var mid_x := rect.get_center().x
		var keystone := PackedVector2Array([
			Vector2(mid_x - 16.0, rect.position.y),
			Vector2(mid_x, rect.position.y - 3.0),
			Vector2(mid_x + 16.0, rect.position.y),
			Vector2(mid_x, rect.position.y + 5.0),
		])
		draw_colored_polygon(keystone, PAL_FORGED_SLATE)
		var key_closed := keystone.duplicate()
		key_closed.append(keystone[0])
		draw_polyline(key_closed, PAL_BRASS, 0.9, false)
		_draw_filled_diamond(Vector2(mid_x, rect.position.y + 1.0), 2.2, accent if specimen_family != "empty" else PAL_COLD_IRON)
		# Soft radial warm-amber museum pedestal halo behind ui.bag_icon.
		_draw_specimen_pedestal(accent)
		# Delicate bone-needle & diamond calligraphic divider separating primary item header/purpose from lore.
		_draw_bone_needle_divider(rect, accent)

	func _draw_specimen_pedestal(accent: Color) -> void:
		var c := icon_center
		var has_item := specimen_family != "empty"
		var reduced_flash := _is_reduced_flash()
		var breath := 0.0
		if has_item and MOTION.enabled:
			breath = sin(_pulse_elapsed * TAU * 0.55) * 0.045
		var bloom_boost := 0.0
		if has_item and _halo_bloom_timer > 0.0 and MOTION.enabled and not reduced_flash:
			var bt := clampf(_halo_bloom_timer / HALO_BLOOM_SECONDS, 0.0, 1.0)
			bloom_boost = sin(bt * PI) * 0.14
		var art: Variant = _loom_bag_art()
		var stage_sheet: Texture2D = art.bag_stage_sheet() as Texture2D if art != null else null
		if stage_sheet != null:
			var stage_src: Rect2 = art.BAG_STAGE_RECTS["stage"] as Rect2
			var stage_h := 132.0
			var stage_w := stage_h * (stage_src.size.x / maxf(1.0, stage_src.size.y))
			var stage_dst := Rect2(c.x - stage_w * 0.5, WELL_RECT.position.y + 3.0, stage_w, stage_h)
			var stage_tint := Color.WHITE if has_item else Color(0.76, 0.78, 0.82, 0.76)
			draw_texture_rect_region(stage_sheet, stage_dst, stage_src, stage_tint)
			if has_item:
				var halo_mix := PAL_AMBER_WARM.lerp(accent, 0.48)
				for step in 5:
					var u := float(step) / 4.0
					var radius := lerpf(44.0, 14.0, u) * (1.0 + breath)
					var falloff := (0.025 + 0.045 * u * u) + bloom_boost * (1.0 - u * 0.5) * 0.55
					draw_circle(c, radius, Color(halo_mix, clampf(falloff, 0.015, 0.16)))
			if is_wish_deliverable or is_pinned:
				var badge_tint := PAL_GOLD if is_wish_deliverable else PAL_THREAD
				var plinth_y := c.y + 45.0
				_draw_diamond(Vector2(c.x - 68.0, plinth_y), 3.0, badge_tint, 0.95)
				_draw_diamond(Vector2(c.x + 68.0, plinth_y), 3.0, badge_tint, 0.95)
			var signet_source := specimen_family if specimen_family in ["tools", "relics", "materials", "quest"] else active_category
			var signet_key: String = String(art.category_to_signet_key(signet_source))
			var signet_src: Rect2 = art.BAG_STAGE_RECTS[signet_key] as Rect2
			var plaque_c := Vector2(1042.0, 174.0)
			draw_circle(plaque_c + Vector2(1.0, 1.5), 20.0, Color(PAL_INK, 0.52))
			art.draw_slice_centered(self, stage_sheet, signet_src, plaque_c, Vector2(38.0, 38.0), Color.WHITE if has_item else Color(0.80, 0.82, 0.86, 0.82))
			return
		# Recessed circular velvet showcase medallion behind the icon.
		draw_circle(c, 55.0, Color(PAL_INK, 0.42))
		if has_item:
			var halo_mix := PAL_AMBER_WARM.lerp(accent, 0.46)
			for step in 8:
				var u := float(step) / 7.0
				var radius := lerpf(56.0, 14.0, u) * (1.0 + breath)
				var falloff := (0.045 + 0.075 * u * u) + bloom_boost * (1.0 - u * 0.5)
				var ring_color := halo_mix.lerp(PAL_AMBER_WARM, u * 0.55)
				draw_circle(c, radius, Color(ring_color, clampf(falloff, 0.02, 0.28)))
			# Engraved circular museum astrolabe plinth rings & cardinal ticks.
			draw_arc(c, 47.0, 0.0, TAU, 44, Color(PAL_BRASS, 0.48), 0.95, false)
			draw_arc(c, 42.0, 0.0, TAU, 40, Color(accent, 0.40), 0.75, false)
			draw_arc(c, 52.0, -PI * 0.85, -PI * 0.15, 20, Color(PAL_COPPER, 0.36), 0.7, false)
			draw_arc(c, 52.0, PI * 0.15, PI * 0.85, 20, Color(PAL_COPPER, 0.36), 0.7, false)
			for dir in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				draw_line(c + dir * 43.0, c + dir * 50.0, Color(PAL_GOLD, 0.70), 1.0, false)
			_draw_diamond(c + Vector2(-50.0, 0.0), 3.0, Color(accent, 0.78), 0.85)
			_draw_diamond(c + Vector2(50.0, 0.0), 3.0, Color(accent, 0.78), 0.85)
		else:
			draw_arc(c, 45.0, 0.0, TAU, 36, Color(PAL_COLD_IRON, 0.30), 0.85, false)
			draw_arc(c, 37.0, 0.0, TAU, 32, Color(PAL_COPPER, 0.22), 0.7, false)
		# Tapered forged-brass museum pedestal ledge below icon (y ≈ 258, cleanly above bag_name at y = 273).
		var plinth_y := c.y + 45.0
		var half_w := 62.0
		var plinth := PackedVector2Array([
			Vector2(c.x - half_w, plinth_y),
			Vector2(c.x + half_w, plinth_y),
			Vector2(c.x + half_w - 10.0, plinth_y + 4.5),
			Vector2(c.x - half_w + 10.0, plinth_y + 4.5),
		])
		draw_colored_polygon(plinth, Color(PAL_BRASS_DARK, 0.76 if has_item else 0.42))
		draw_line(Vector2(c.x - half_w - 8.0, plinth_y), Vector2(c.x + half_w + 8.0, plinth_y), Color(PAL_BRASS if has_item else PAL_COLD_IRON, 0.75 if has_item else 0.35), 1.05, false)
		draw_line(Vector2(c.x - half_w + 10.0, plinth_y + 4.5), Vector2(c.x + half_w - 10.0, plinth_y + 4.5), Color(PAL_INK, 0.65), 1.0, false)
		_draw_filled_diamond(Vector2(c.x, plinth_y + 2.0), 3.2, accent if has_item else PAL_COLD_IRON)
		if is_wish_deliverable or is_pinned:
			var badge_tint := PAL_GOLD if is_wish_deliverable else PAL_THREAD
			_draw_diamond(Vector2(c.x - half_w - 10.0, plinth_y), 3.0, badge_tint, 0.95)
			_draw_diamond(Vector2(c.x + half_w + 10.0, plinth_y), 3.0, badge_tint, 0.95)

	func _draw_bone_needle_divider(rect: Rect2, accent: Color) -> void:
		var mid_x := rect.get_center().x
		var y := DIVIDER_RULE_Y
		var left_x := rect.position.x + 22.0
		var right_x := rect.end.x - 22.0
		# Forged bone-needle horizontal shaft between item header/category (y<=340) and description (y>=354).
		draw_line(Vector2(left_x + 7.0, y + 1.0), Vector2(right_x, y + 1.0), Color(PAL_INK, 0.55), 1.8, false)
		draw_line(Vector2(left_x + 7.0, y), Vector2(mid_x - 10.0, y), Color(PAL_BONE, 0.72), 1.1, false)
		draw_line(Vector2(mid_x + 10.0, y), Vector2(right_x - 7.0, y), Color(PAL_BONE, 0.72), 1.1, false)
		# Pointed right needle tip.
		var tip := PackedVector2Array([
			Vector2(right_x - 8.0, y - 2.0),
			Vector2(right_x + 4.0, y),
			Vector2(right_x - 8.0, y + 2.0),
		])
		draw_colored_polygon(tip, Color(PAL_BONE, 0.86))
		# Left hollow needle-eye & delicate crimson silk thread tail.
		var eye_c := Vector2(left_x + 3.0, y)
		draw_circle(eye_c, 3.2, PAL_DARK_IRON)
		draw_arc(eye_c, 3.2, 0.0, TAU, 14, Color(PAL_BONE, 0.80), 0.9, false)
		draw_polyline(PackedVector2Array([
			eye_c + Vector2(-7.0, 2.2),
			eye_c + Vector2(-2.5, -1.2),
			eye_c + Vector2(1.5, 0.4),
		]), Color(PAL_THREAD, 0.85), 0.95, false)
		# Central engraved diamond filigree clasp.
		_draw_filled_diamond(Vector2(mid_x, y), 4.6, PAL_DARK_IRON)
		_draw_diamond(Vector2(mid_x, y), 4.8, PAL_BRASS if not detail_expanded else PAL_GOLD, 1.05)
		_draw_filled_diamond(Vector2(mid_x, y), 2.2, accent if specimen_family != "empty" else PAL_COPPER)
		# Flanking calligraphic tick curls.
		draw_line(Vector2(mid_x - 16.0, y - 2.5), Vector2(mid_x - 11.0, y), Color(PAL_COPPER, 0.65), 0.8, false)
		draw_line(Vector2(mid_x - 16.0, y + 2.5), Vector2(mid_x - 11.0, y), Color(PAL_COPPER, 0.65), 0.8, false)
		draw_line(Vector2(mid_x + 16.0, y - 2.5), Vector2(mid_x + 11.0, y), Color(PAL_COPPER, 0.65), 0.8, false)
		draw_line(Vector2(mid_x + 16.0, y + 2.5), Vector2(mid_x + 11.0, y), Color(PAL_COPPER, 0.65), 0.8, false)
		# Subtle expanded-lore frame brackets outside bag_description when Detail is expanded.
		if detail_expanded:
			var df := DESCRIPTION_FRAME_RECT
			var tick := 10.0
			draw_line(df.position, df.position + Vector2(tick, 0.0), Color(PAL_BRASS, 0.58), 0.9, false)
			draw_line(df.position, df.position + Vector2(0.0, tick), Color(PAL_BRASS, 0.58), 0.9, false)
			draw_line(Vector2(df.end.x, df.position.y), Vector2(df.end.x - tick, df.position.y), Color(PAL_BRASS, 0.58), 0.9, false)
			draw_line(Vector2(df.end.x, df.position.y), Vector2(df.end.x, df.position.y + tick), Color(PAL_BRASS, 0.58), 0.9, false)
			draw_line(Vector2(df.position.x, df.end.y), Vector2(df.position.x + tick, df.end.y), Color(PAL_BRASS, 0.58), 0.9, false)
			draw_line(Vector2(df.position.x, df.end.y), Vector2(df.position.x, df.end.y - tick), Color(PAL_BRASS, 0.58), 0.9, false)
			draw_line(df.end, df.end - Vector2(tick, 0.0), Color(PAL_BRASS, 0.58), 0.9, false)
			draw_line(df.end, df.end - Vector2(0.0, tick), Color(PAL_BRASS, 0.58), 0.9, false)
		# Lower subtle rule between description (y<=514) and action buttons (y>=533).
		var ly := LOWER_RULE_Y
		draw_line(Vector2(left_x + 6.0, ly), Vector2(right_x - 6.0, ly), Color(PAL_COPPER, 0.36), 0.75, false)
		_draw_diamond(Vector2(left_x + 6.0, ly), 2.5, Color(PAL_BRASS, 0.52), 0.8)
		_draw_diamond(Vector2(right_x - 6.0, ly), 2.5, Color(PAL_BRASS, 0.52), 0.8)

	func _draw_tab_signet_bar() -> void:
		var rail_y := tab_bottom_y + 4.0
		# Cold-iron baseline rail running neatly in the y=174..186 channel below bag_tabs.
		draw_line(Vector2(tab_strip_span.x, rail_y), Vector2(tab_strip_span.y, rail_y), Color(PAL_COLD_IRON, 0.36), 0.9, false)
		var left_x := _indicator_x + 4.0
		var right_x := _indicator_x + maxf(18.0, _indicator_w) - 4.0
		var mid_x := (left_x + right_x) * 0.5
		# Forged bone-needle active tab underline with crimson silk binding and micro-crest.
		draw_line(Vector2(left_x, rail_y + 1.1), Vector2(right_x, rail_y + 1.1), Color(PAL_INK, 0.72), 2.4, false)
		draw_line(Vector2(left_x + 4.0, rail_y), Vector2(right_x - 5.0, rail_y), PAL_BONE, 1.5, false)
		draw_line(Vector2(mid_x - 14.0, rail_y), Vector2(mid_x + 14.0, rail_y), PAL_THREAD, 1.8, false)
		# Needle eye on left, pointed spearhead tip on right.
		draw_circle(Vector2(left_x + 2.0, rail_y), 2.1, PAL_DARK_IRON)
		draw_arc(Vector2(left_x + 2.0, rail_y), 2.1, 0.0, TAU, 12, PAL_GOLD, 0.85, false)
		var spear := PackedVector2Array([
			Vector2(right_x - 6.0, rail_y - 2.0),
			Vector2(right_x + 2.0, rail_y),
			Vector2(right_x - 6.0, rail_y + 2.0),
		])
		draw_colored_polygon(spear, PAL_BONE)
		# Category micro-crest emblem centered cleanly at (mid_x, rail_y + 1.0).
		var crest_c := Vector2(mid_x, rail_y + 1.0)
		var art: Variant = _loom_bag_art()
		var stage_sheet: Texture2D = art.bag_stage_sheet() as Texture2D if art != null else null
		if stage_sheet != null:
			var signet_key: String = String(art.category_to_signet_key(active_category))
			var signet_src: Rect2 = art.BAG_STAGE_RECTS[signet_key] as Rect2
			draw_circle(crest_c + Vector2(0.5, 0.8), 9.4, Color(PAL_INK, 0.84))
			art.draw_slice_centered(self, stage_sheet, signet_src, crest_c, Vector2(18.0, 18.0), Color.WHITE)
			return
		_draw_filled_diamond(crest_c, 4.6, PAL_DARK_IRON)
		_draw_diamond(crest_c, 4.8, PAL_BRASS, 0.95)
		match active_category:
			"织具":
				draw_line(crest_c + Vector2(-2.6, 2.2), crest_c + Vector2(2.6, -2.2), PAL_BONE, 0.95, false)
				draw_circle(crest_c, 1.35, PAL_THREAD)
			"遗物":
				_draw_filled_diamond(crest_c, 2.3, PAL_GOLD)
			"材料":
				draw_line(crest_c + Vector2(-2.0, 1.8), crest_c + Vector2(-0.5, -2.0), PAL_COPPER_SLATE, 1.1, false)
				draw_line(crest_c + Vector2(0.5, 1.8), crest_c + Vector2(2.0, -1.6), PAL_BONE, 1.0, false)
			"要物":
				draw_circle(crest_c, 2.1, PAL_IVORY_SEAL)
				draw_circle(crest_c, 0.9, PAL_THREAD)
			"旅记":
				draw_polyline(PackedVector2Array([
					crest_c + Vector2(-2.5, -1.0),
					crest_c + Vector2(0.0, 1.8),
					crest_c + Vector2(2.5, -1.0),
				]), PAL_BONE, 1.0, false)
			_:
				draw_line(crest_c - Vector2(3.0, 0.0), crest_c + Vector2(3.0, 0.0), PAL_GOLD, 0.9, false)
				draw_line(crest_c - Vector2(0.0, 3.0), crest_c + Vector2(0.0, 3.0), PAL_GOLD, 0.9, false)
				draw_circle(crest_c, 1.1, PAL_THREAD)

	func _draw_currency_flourish() -> void:
		var r := CURRENCY_FRAME_RECT
		var art: Variant = _loom_bag_art()
		var stage_sheet: Texture2D = art.bag_stage_sheet() as Texture2D if art != null else null
		if stage_sheet != null:
			var counter_src: Rect2 = art.BAG_STAGE_RECTS["counter"] as Rect2
			var dst := Rect2(r.position.x - 4.0, r.position.y - 3.4, r.size.x + 8.0, 66.0)
			art.draw_three_patch_h(self, stage_sheet, counter_src, dst, 54.0, 44.0, 40.0, 32.0, Color.WHITE)
			return
		var cut := 7.0
		var oct := PackedVector2Array([
			Vector2(r.position.x + cut, r.position.y),
			Vector2(r.end.x - cut, r.position.y),
			Vector2(r.end.x, r.position.y + cut),
			Vector2(r.end.x, r.end.y - cut),
			Vector2(r.end.x - cut, r.end.y),
			Vector2(r.position.x + cut, r.end.y),
			Vector2(r.position.x, r.end.y - cut),
			Vector2(r.position.x, r.position.y + cut),
		])
		draw_colored_polygon(oct, Color(PAL_DARK_IRON, 0.62))
		var oct_closed := oct.duplicate()
		oct_closed.append(oct[0])
		draw_polyline(oct_closed, Color(PAL_BRASS, 0.66), 1.0, false)
		var inner_top := Vector2(r.position.x + cut + 4.0, r.position.y + 2.5)
		draw_line(inner_top, Vector2(r.end.x - cut - 4.0, r.position.y + 2.5), Color(PAL_COPPER, 0.38), 0.7, false)
		# Draped crimson silk cord along the lower cradle rim.
		var cord := PackedVector2Array()
		for step in 13:
			var t := float(step) / 12.0
			var px := lerpf(r.position.x + 5.0, r.end.x - 5.0, t)
			var py := r.end.y - 1.0 + sin(t * PI) * 3.0
			cord.append(Vector2(px, py))
		draw_polyline(cord, Color(PAL_SILK_SHADOW, 0.75), 1.8, false)
		draw_polyline(cord, PAL_THREAD, 0.95, false)
		draw_polyline(cord, Color(PAL_SILK_GLINT, 0.42), 0.45, false)
		# Twin engraved amber resin beads on the left and right shoulders.
		for bx in [r.position.x + 3.0, r.end.x - 3.0]:
			var bc := Vector2(bx, r.get_center().y)
			draw_circle(bc + Vector2(0.5, 0.8), 4.1, Color(PAL_INK, 0.70))
			draw_circle(bc, 3.6, PAL_BRASS_DARK)
			draw_circle(bc, 2.9, PAL_AMBER_WARM)
			draw_arc(bc, 3.4, 0.0, TAU, 14, PAL_GOLD, 0.85, false)
			draw_circle(bc - Vector2(0.9, 1.0), 1.05, PAL_BONE)
		# Center bottom brass clasp diamond.
		var clasp := Vector2(r.get_center().x, r.end.y + 2.0)
		_draw_filled_diamond(clasp, 3.2, PAL_DARK_IRON)
		_draw_diamond(clasp, 3.4, PAL_GOLD, 0.9)

	func _draw() -> void:
		_draw_calls += 1
		if size.x < 4.0 or size.y < 4.0:
			return
		_draw_currency_flourish()
		_draw_tab_signet_bar()
		_draw_specimen_well()


class JournalFolioChrome extends Control:
	var _ui_ref: WeakRef
	var _owner_connected := false
	var _filters_connected := false
	var wax_seal_active := false
	var wax_seal_kind := ""
	var bookmark_ribbon_active := false
	var entry_is_read := false
	var has_active_entry := false
	var active_filter_id := "all"
	var current_doc_key := ""

	var _seal_stamp_timer := 0.0
	var _sway_elapsed := 0.0
	var _motion_clock := 0.0
	var _last_drawn_active := false
	var _draw_calls := 0
	var _motion_redraws := 0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		set_process(false)
		resized.connect(queue_redraw)

	static var _art_script_present := -1

	static func _loom_bag_art() -> Variant:
		if _art_script_present == -1:
			_art_script_present = 1 if ResourceLoader.exists(LOOM_BAG_ART_PATH) else 0
		if _art_script_present == 0:
			return null
		return load(LOOM_BAG_ART_PATH)

	func using_hand_drawn_art() -> bool:
		var art: Variant = _loom_bag_art()
		return art != null and (art.journal_folio_sheet() as Texture2D) != null

	func _is_reduced_flash() -> bool:
		var art: Variant = _loom_bag_art()
		if art == null:
			return false
		var ui := _host_ui()
		if ui != null:
			return bool(art.is_reduced_flash(ui))
		return bool(art.is_reduced_flash(self))

	func _notification(what: int) -> void:
		if what == NOTIFICATION_TRANSLATION_CHANGED:
			queue_redraw()

	func bind_host(ui: Node) -> void:
		_ui_ref = weakref(ui)
		if not _owner_connected and is_instance_valid(ui.bag):
			_owner_connected = true
			ui.bag.visibility_changed.connect(_on_bag_visibility_changed)
		if not _filters_connected and "journal_filters" in ui and is_instance_valid(ui.journal_filters):
			_filters_connected = true
			ui.journal_filters.sort_children.connect(queue_redraw)

	func _on_bag_visibility_changed() -> void:
		var ui := _host_ui()
		if ui == null or not is_instance_valid(ui.bag) or not ui.bag.visible:
			_seal_stamp_timer = 0.0
			_motion_clock = 0.0
			_last_drawn_active = false
			set_process(false)
			return
		if visible:
			if not MOTION.enabled:
				_seal_stamp_timer = 0.0
				_last_drawn_active = false
				set_process(false)
			else:
				set_process(has_active_motion())
			queue_redraw()

	func _host_ui() -> Node:
		if _ui_ref == null:
			return null
		var ui: Variant = _ui_ref.get_ref()
		if ui is Node and is_instance_valid(ui) and not ui.is_queued_for_deletion():
			return ui
		return null

	func folio_rect() -> Rect2:
		return WELL_RECT

	func wax_seal_rect() -> Rect2:
		return Rect2(
			WAX_SEAL_CENTER - Vector2(WAX_SEAL_RADIUS, WAX_SEAL_RADIUS),
			Vector2(WAX_SEAL_RADIUS * 2.0, WAX_SEAL_RADIUS * 2.0)
		)

	func bookmark_ribbon_rect() -> Rect2:
		return BOOKMARK_RIBBON_RECT

	func active_filter_indicator_rect() -> Rect2:
		var ui := _host_ui()
		if ui == null or not ("journal_filters" in ui) or not is_instance_valid(ui.journal_filters):
			return Rect2()
		if not ui.journal_filters.visible or not ("journal_filter_buttons" in ui):
			return Rect2()
		var btn: Variant = ui.journal_filter_buttons.get(active_filter_id)
		if not (btn is Control and is_instance_valid(btn)):
			return Rect2()
		var control := btn as Control
		var origin: Vector2 = ui.journal_filters.position + control.position
		var w := maxf(control.size.x, 12.0)
		return Rect2(origin.x + 2.0, origin.y + control.size.y + 1.0, maxf(8.0, w - 4.0), 3.0)

	func redraw_count() -> int:
		return _draw_calls

	func motion_redraw_count() -> int:
		return _motion_redraws

	func has_active_motion() -> bool:
		if not MOTION.enabled:
			return false
		if not visible or not is_inside_tree() or not is_visible_in_tree():
			return false
		if _seal_stamp_timer > 0.0:
			return true
		return bookmark_ribbon_active

	func set_journal_active(active: bool) -> void:
		if visible == active:
			return
		visible = active
		if not visible:
			_seal_stamp_timer = 0.0
			_motion_clock = 0.0
			_last_drawn_active = false
			set_process(false)
		else:
			set_process(has_active_motion())
			queue_redraw()

	static func _active_mark_scope(ui: Node) -> String:
		if ui == null or not ("level" in ui) or ui.level == null or not is_instance_valid(ui.level):
			return ""
		var raw_scope: Variant = ui.level.get("world_save_path")
		return String(raw_scope) if raw_scope is String else ""

	func _resolve_marks(ui: Node, document: Dictionary) -> void:
		var doc_key := String(document.get("key", ""))
		current_doc_key = doc_key
		var starred := false
		var read_flag := false
		if not doc_key.is_empty() and "journal_catalog" in ui and ui.journal_catalog != null:
			starred = bool(ui.journal_catalog.is_starred(doc_key))
			read_flag = bool(ui.journal_catalog.is_read(document))
		var has_desk_mark := false
		if not doc_key.is_empty() and ui.has_node("JournalMarkDesk"):
			var desk := ui.get_node("JournalMarkDesk")
			var active_scope := _active_mark_scope(ui)
			if not active_scope.is_empty() and desk != null and "model" in desk and desk.model != null:
				if desk.model.has_method("configure"):
					desk.model.configure(active_scope)
				if desk.model.records is Dictionary:
					has_desk_mark = desk.model.records.has(doc_key)
		bookmark_ribbon_active = starred or has_desk_mark
		entry_is_read = read_flag

	static func _resolve_wax_seal_kind(entry: Dictionary) -> String:
		if entry.is_empty():
			return ""
		var kind := String(entry.get("record_kind", ""))
		if kind == "quest":
			return "quest_complete" if String(entry.get("status", "")) == "complete" else ""
		if kind == "enemy":
			var enemy_id := String(entry.get("id", ""))
			return "bestiary_boss" if enemy_id in BOSS_ENEMY_IDS else "bestiary_defeated"
		if kind == "evidence":
			if bool(entry.get("history_note", false)):
				return ""
			return "testimony_collected" if bool(entry.get("acquired", false)) else ""
		if kind == "ending":
			return "ending_chosen" if bool(entry.get("chosen", false)) else ""
		if kind == "main":
			var steps: Variant = entry.get("steps", [])
			if steps is Array and not steps.is_empty():
				var all_done := true
				for step in steps:
					if not (step is Dictionary and bool(step.get("complete", false))):
						all_done = false
						break
				if all_done:
					return "main_complete"
		return ""

	func sync_entry(ui: Node, entry: Dictionary, document: Dictionary, next_has_entry: bool) -> void:
		bind_host(ui)
		var prev_vis := visible
		var prev_seal := wax_seal_kind
		var prev_bookmark := bookmark_ribbon_active
		var prev_read := entry_is_read
		var prev_filter := active_filter_id
		var prev_key := current_doc_key
		var prev_has := has_active_entry

		visible = true
		has_active_entry = next_has_entry
		active_filter_id = String(ui.journal_filter) if "journal_filter" in ui else "all"
		wax_seal_kind = _resolve_wax_seal_kind(entry) if next_has_entry else ""
		wax_seal_active = not wax_seal_kind.is_empty()
		if next_has_entry and not document.is_empty():
			_resolve_marks(ui, document)
		else:
			current_doc_key = ""
			bookmark_ribbon_active = false
			entry_is_read = false

		var changed := (
			not prev_vis
			or prev_seal != wax_seal_kind
			or prev_bookmark != bookmark_ribbon_active
			or prev_read != entry_is_read
			or prev_filter != active_filter_id
			or prev_key != current_doc_key
			or prev_has != has_active_entry
		)
		if MOTION.enabled and is_visible_in_tree() and wax_seal_active and (prev_key != current_doc_key or prev_seal != wax_seal_kind):
			_seal_stamp_timer = SEAL_STAMP_SECONDS
		elif not MOTION.enabled:
			_seal_stamp_timer = 0.0
		set_process(has_active_motion())
		if changed:
			queue_redraw()

	func sync_marks(ui: Node) -> void:
		if not visible:
			return
		var prev_bookmark := bookmark_ribbon_active
		var prev_read := entry_is_read
		var doc: Dictionary = ui.journal_current_document if ("journal_current_document" in ui and ui.journal_current_document is Dictionary) else {}
		if has_active_entry and not doc.is_empty():
			_resolve_marks(ui, doc)
		else:
			bookmark_ribbon_active = false
			entry_is_read = false
		if prev_bookmark != bookmark_ribbon_active or prev_read != entry_is_read:
			set_process(has_active_motion())
			queue_redraw()

	func _process(delta: float) -> void:
		if not visible or not is_visible_in_tree():
			set_process(false)
			return
		tick_motion(delta)
		if not has_active_motion() and not _last_drawn_active:
			set_process(false)

	func tick_motion(delta: float) -> bool:
		if not MOTION.enabled:
			var had_transient := _seal_stamp_timer > 0.0 or _last_drawn_active
			_seal_stamp_timer = 0.0
			_motion_clock = 0.0
			_last_drawn_active = false
			set_process(false)
			if had_transient:
				queue_redraw()
				return true
			return false
		if not has_active_motion():
			_motion_clock = 0.0
			if _last_drawn_active:
				_last_drawn_active = false
				queue_redraw()
				return true
			return false
		if not is_finite(delta) or delta <= 0.0:
			return false
		var step := minf(delta, 0.1)
		_sway_elapsed += step
		_last_drawn_active = true
		var finished := false
		if _seal_stamp_timer > 0.0:
			_seal_stamp_timer = maxf(0.0, _seal_stamp_timer - step)
			if _seal_stamp_timer <= 0.0:
				finished = true
		_motion_clock += step
		if finished or _motion_clock >= ANIM_FRAME_SECONDS:
			if _motion_clock >= ANIM_FRAME_SECONDS:
				_motion_clock = fmod(_motion_clock, ANIM_FRAME_SECONDS)
			_motion_redraws += 1
			queue_redraw()
			return true
		return false

	func _draw_diamond(c: Vector2, radius: float, tint: Color, width: float = 0.9) -> void:
		var pts := PackedVector2Array([
			c + Vector2(0.0, -radius),
			c + Vector2(radius * 0.72, 0.0),
			c + Vector2(0.0, radius),
			c + Vector2(-radius * 0.72, 0.0),
			c + Vector2(0.0, -radius),
		])
		draw_polyline(pts, tint, width, false)

	func _draw_filled_diamond(c: Vector2, radius: float, tint: Color) -> void:
		var pts := PackedVector2Array([
			c + Vector2(0.0, -radius),
			c + Vector2(radius * 0.72, 0.0),
			c + Vector2(0.0, radius),
			c + Vector2(-radius * 0.72, 0.0),
		])
		draw_colored_polygon(pts, tint)

	func _draw_folio_margins() -> void:
		var rect := WELL_RECT
		# Subtle warm vellum wash keeping high-contrast ivory/gold text legibility.
		draw_rect(rect.grow(-5.0), Color(PAL_PARCHMENT_EDGE, 0.055))
		# Stitched parchment folio margin rules.
		var outer_margin := rect.grow(-6.0)
		draw_rect(outer_margin, Color(PAL_PARCHMENT_EDGE, 0.42), false, 0.9, false)
		var inner_margin := rect.grow(-9.5)
		draw_rect(inner_margin, Color(PAL_BRASS, 0.24), false, 0.7, false)
		# Left binding spine stitch line (x=731.5, strictly left of bag_name x=734 & bag_description x=738).
		var spine_x := rect.position.x + 7.5
		draw_line(Vector2(spine_x, rect.position.y + 14.0), Vector2(spine_x, rect.end.y - 14.0), Color(PAL_SILK_SHADOW, 0.65), 1.4, false)
		var stitch_y := rect.position.y + 24.0
		while stitch_y <= rect.end.y - 24.0:
			draw_circle(Vector2(spine_x, stitch_y), 1.15, PAL_INK)
			draw_line(Vector2(spine_x - 2.6, stitch_y - 2.2), Vector2(spine_x + 2.2, stitch_y + 2.2), Color(PAL_THREAD, 0.62), 0.85, false)
			draw_line(Vector2(spine_x - 2.2, stitch_y + 2.2), Vector2(spine_x + 2.6, stitch_y - 2.2), Color(PAL_COPPER, 0.52), 0.75, false)
			stitch_y += 18.0
		# Non-overlapping reading-pane corner framing ticks outside bag_description (Rect2(738,354,330,160)).
		var df := DESCRIPTION_FRAME_RECT
		var arm := 12.0
		for corner_data in [
			[df.position, Vector2(arm, 0.0), Vector2(0.0, arm)],
			[Vector2(df.end.x, df.position.y), Vector2(-arm, 0.0), Vector2(0.0, arm)],
			[Vector2(df.position.x, df.end.y), Vector2(arm, 0.0), Vector2(0.0, -arm)],
			[df.end, Vector2(-arm, 0.0), Vector2(0.0, -arm)],
		]:
			var pt: Vector2 = corner_data[0]
			var dx: Vector2 = corner_data[1]
			var dy: Vector2 = corner_data[2]
			draw_line(pt, pt + dx, Color(PAL_PARCHMENT_EDGE, 0.52), 0.9, false)
			draw_line(pt, pt + dy, Color(PAL_PARCHMENT_EDGE, 0.52), 0.9, false)
		# Lower folio rule above action buttons (y = 523.5, clear of description <=514 and bag_pin >=533).
		draw_line(Vector2(rect.position.x + 24.0, LOWER_RULE_Y), Vector2(rect.end.x - 24.0, LOWER_RULE_Y), Color(PAL_PARCHMENT_EDGE, 0.40), 0.8, false)
		var art: Variant = _loom_bag_art()
		var folio_sheet: Texture2D = art.journal_folio_sheet() as Texture2D if art != null else null
		if folio_sheet != null:
			var tl_src: Rect2 = art.JOURNAL_FOLIO_RECTS["top_left"] as Rect2
			var tr_src: Rect2 = art.JOURNAL_FOLIO_RECTS["top_right"] as Rect2
			var bl_src: Rect2 = art.JOURNAL_FOLIO_RECTS["bottom_left"] as Rect2
			var br_src: Rect2 = art.JOURNAL_FOLIO_RECTS["bottom_right"] as Rect2
			draw_texture_rect_region(folio_sheet, Rect2(rect.position.x + 6.0, rect.position.y + 6.0, 38.0, 31.0), tl_src, Color(1.0, 1.0, 1.0, 0.86))
			draw_texture_rect_region(folio_sheet, Rect2(rect.end.x - 42.5, rect.position.y + 6.0, 36.5, 31.0), tr_src, Color(1.0, 1.0, 1.0, 0.86))
			draw_texture_rect_region(folio_sheet, Rect2(rect.position.x + 6.0, rect.end.y - 30.0, 36.0, 24.0), bl_src, Color(1.0, 1.0, 1.0, 0.78))
			draw_texture_rect_region(folio_sheet, Rect2(rect.end.x - 41.5, rect.end.y - 30.0, 35.5, 24.0), br_src, Color(1.0, 1.0, 1.0, 0.78))

	func _draw_quill_header_flourish() -> void:
		var rect := WELL_RECT
		var crown_x := 881.5
		var crown_y := rect.position.y + 15.0
		var art: Variant = _loom_bag_art()
		var folio_sheet: Texture2D = art.journal_folio_sheet() as Texture2D if art != null else null
		if folio_sheet != null:
			var quill_src: Rect2 = art.JOURNAL_FOLIO_RECTS["quill"] as Rect2
			var qh := 40.0
			var qw := qh * (quill_src.size.x / maxf(1.0, quill_src.size.y))
			draw_texture_rect_region(folio_sheet, Rect2(crown_x - qw * 0.5, rect.position.y + 1.0, qw, qh), quill_src, Color(1.0, 1.0, 1.0, 0.94))
			var emblem_c := Vector2(881.5, 213.5)
			draw_arc(emblem_c, 45.0, 0.0, TAU, 36, Color(PAL_PARCHMENT_EDGE, 0.28), 0.85, false)
			var mid_x := rect.get_center().x
			var div_y := DIVIDER_RULE_Y
			draw_texture_rect_region(folio_sheet, Rect2(rect.position.x + 28.0, div_y - 8.5, rect.size.x - 56.0, 17.0), art.QUILL_DIVIDER_SUBRECT as Rect2, Color(1.0, 1.0, 1.0, 0.92))
			draw_circle(Vector2(mid_x, div_y), 1.6, PAL_THREAD if has_active_entry and not entry_is_read else PAL_GOLD)
			return
		# Symmetrical gothic header scroll rules above bag_icon (y=166).
		draw_line(Vector2(rect.position.x + 56.0, crown_y), Vector2(crown_x - 16.0, crown_y), Color(PAL_BRASS, 0.54), 0.9, false)
		draw_line(Vector2(crown_x + 16.0, crown_y), Vector2(rect.end.x - 56.0, crown_y), Color(PAL_BRASS, 0.54), 0.9, false)
		draw_line(Vector2(rect.position.x + 84.0, crown_y + 3.0), Vector2(crown_x - 12.0, crown_y + 3.0), Color(PAL_PARCHMENT_EDGE, 0.34), 0.7, false)
		draw_line(Vector2(crown_x + 12.0, crown_y + 3.0), Vector2(rect.end.x - 84.0, crown_y + 3.0), Color(PAL_PARCHMENT_EDGE, 0.34), 0.7, false)
		# Gothic quill-and-seal crown centerpiece at (881.5, 151).
		var c := Vector2(crown_x, crown_y)
		_draw_filled_diamond(c, 5.2, PAL_DARK_IRON)
		_draw_diamond(c, 5.4, PAL_GOLD, 0.95)
		# Crossed miniature quill nibs flanking the crown diamond.
		draw_line(c + Vector2(-9.0, 3.0), c + Vector2(9.0, -3.0), Color(PAL_BONE, 0.72), 0.9, false)
		draw_line(c + Vector2(-9.0, -3.0), c + Vector2(9.0, 3.0), Color(PAL_COPPER, 0.65), 0.85, false)
		_draw_filled_diamond(c, 2.0, PAL_THREAD)
		# Delicate illuminated folio crest ring behind moss_lens icon (881.5, 213.5).
		var emblem_c := Vector2(881.5, 213.5)
		draw_arc(emblem_c, 45.0, 0.0, TAU, 36, Color(PAL_PARCHMENT_EDGE, 0.32), 0.85, false)
		draw_arc(emblem_c, 49.0, -PI * 0.75, -PI * 0.25, 16, Color(PAL_BRASS, 0.42), 0.8, false)
		draw_arc(emblem_c, 49.0, PI * 0.25, PI * 0.75, 16, Color(PAL_BRASS, 0.42), 0.8, false)
		# Calligraphic parchment ink-rule & quill nib divider between category label (y<=340) and body (y>=354).
		var mid_x := rect.get_center().x
		var y := DIVIDER_RULE_Y
		draw_line(Vector2(rect.position.x + 22.0, y), Vector2(mid_x - 14.0, y), Color(PAL_PARCHMENT_EDGE, 0.62), 0.95, false)
		draw_line(Vector2(mid_x + 14.0, y), Vector2(rect.end.x - 22.0, y), Color(PAL_PARCHMENT_EDGE, 0.62), 0.95, false)
		var nib := PackedVector2Array([
			Vector2(mid_x - 11.0, y),
			Vector2(mid_x, y - 4.2),
			Vector2(mid_x + 11.0, y),
			Vector2(mid_x, y + 4.2),
		])
		draw_colored_polygon(nib, PAL_DARK_IRON)
		var nib_closed := nib.duplicate()
		nib_closed.append(nib[0])
		draw_polyline(nib_closed, PAL_GOLD, 0.9, false)
		draw_line(Vector2(mid_x - 5.0, y), Vector2(mid_x + 5.0, y), PAL_BONE, 0.85, false)
		draw_circle(Vector2(mid_x, y), 1.4, PAL_THREAD if has_active_entry and not entry_is_read else PAL_GOLD)

	func _draw_wax_completion_seal() -> void:
		var c := WAX_SEAL_CENTER
		if not wax_seal_active:
			# Subtle unsealed corner medallion hairline so the header corner stays balanced.
			draw_arc(c, 18.0, 0.0, TAU, 24, Color(PAL_PARCHMENT_EDGE, 0.14), 0.75, false)
			_draw_diamond(c, 4.0, Color(PAL_PARCHMENT_EDGE, 0.18), 0.7)
			return
		var stamp_scale := 1.0
		var sheen := 0.0
		var reduced_flash := _is_reduced_flash()
		if _seal_stamp_timer > 0.0 and MOTION.enabled:
			var t := clampf(_seal_stamp_timer / SEAL_STAMP_SECONDS, 0.0, 1.0)
			stamp_scale = 1.0 + 0.08 * t
			if not reduced_flash:
				sheen = sin(t * PI) * 0.35
		var r := WAX_SEAL_RADIUS * stamp_scale
		var art: Variant = _loom_bag_art()
		var folio_sheet: Texture2D = art.journal_folio_sheet() as Texture2D if art != null else null
		if folio_sheet != null:
			var seal_key: String = String(art.wax_seal_to_key(wax_seal_kind))
			var src: Rect2 = art.JOURNAL_FOLIO_RECTS[seal_key] as Rect2
			var d := r * 2.0
			var draw_w := d
			var draw_h := d * (src.size.y / maxf(1.0, src.size.x))
			draw_circle(c + Vector2(1.4, 2.0), r * 0.94, Color(PAL_INK, 0.50))
			var tint := Color(0.92, 0.88, 0.86, 0.96) if wax_seal_kind == "bestiary_defeated" else Color(1.0 + sheen * 0.25, 1.0 + sheen * 0.18, 1.0 + sheen * 0.10, 1.0)
			art.draw_slice_centered(self, folio_sheet, src, c, Vector2(draw_w, draw_h), tint)
			return
		# Twin short crimson-gold silk seal tails tucked beneath the wax puddle (still >= 29px above bag_name).
		var left_tail := PackedVector2Array([
			c + Vector2(-9.0, r * 0.62),
			c + Vector2(-14.5, r + 15.0),
			c + Vector2(-7.0, r + 11.0),
			c + Vector2(-2.0, r + 16.0),
			c + Vector2(-1.5, r * 0.72),
		])
		var right_tail := PackedVector2Array([
			c + Vector2(1.5, r * 0.72),
			c + Vector2(3.0, r + 15.0),
			c + Vector2(9.0, r + 10.5),
			c + Vector2(15.0, r + 14.0),
			c + Vector2(9.5, r * 0.62),
		])
		draw_colored_polygon(left_tail, Color(PAL_SILK_SHADOW, 0.88))
		draw_colored_polygon(right_tail, Color(PAL_WAX_CRIMSON, 0.86))
		draw_line(c + Vector2(-6.0, r * 0.75), c + Vector2(-9.0, r + 10.0), Color(PAL_WAX_GOLD, 0.65), 0.8, false)
		draw_line(c + Vector2(6.0, r * 0.75), c + Vector2(9.5, r + 9.5), Color(PAL_WAX_GOLD, 0.65), 0.8, false)
		# Organic 16-lobe scalloped crimson wax puddle silhouette + ink shadow.
		var wax_shadow := PackedVector2Array()
		var wax_body := PackedVector2Array()
		var lobes := 32
		for i in lobes:
			var ang := float(i) * (TAU / float(lobes))
			var ripple := 1.0 + 0.075 * sin(ang * 8.0 + 0.4) + 0.035 * cos(ang * 5.0)
			var pt := c + Vector2(cos(ang), sin(ang)) * (r * ripple)
			wax_body.append(pt)
			wax_shadow.append(pt + Vector2(1.6, 2.2))
		draw_colored_polygon(wax_shadow, Color(PAL_INK, 0.62))
		draw_colored_polygon(wax_body, PAL_WAX_CRIMSON)
		var wax_closed := wax_body.duplicate()
		wax_closed.append(wax_body[0])
		draw_polyline(wax_closed, Color(PAL_SILK_SHADOW, 0.88), 1.2, false)
		# Double-struck raised wax bevel ring.
		draw_circle(c, r * 0.76, Color(PAL_SILK_SHADOW, 0.45))
		draw_circle(c, r * 0.70, PAL_WAX_CRIMSON)
		draw_arc(c, r * 0.78, -PI * 0.88, -PI * 0.12, 18, Color(PAL_SILK_GLINT, 0.56 + sheen), 1.3, false)
		draw_arc(c, r * 0.74, 0.0, TAU, 28, Color(PAL_WAX_GOLD, 0.88), 1.25, false)
		draw_arc(c, r * 0.61, 0.0, TAU, 24, Color(PAL_GOLD, 0.58), 0.75, false)
		# Embossed gilded completion emblem inside the wax seal.
		var emblem_tint := PAL_WAX_GOLD.lerp(PAL_BONE, sheen)
		match wax_seal_kind:
			"quest_complete":
				# Four-point pilgrim star + completion check-chevron.
				draw_line(c - Vector2(9.5, 0.0), c + Vector2(9.5, 0.0), Color(emblem_tint, 0.78), 1.0, false)
				draw_line(c - Vector2(0.0, 9.5), c + Vector2(0.0, 9.5), Color(emblem_tint, 0.78), 1.0, false)
				draw_polyline(PackedVector2Array([
					c + Vector2(-5.5, 0.5),
					c + Vector2(-1.2, 5.0),
					c + Vector2(6.5, -4.5),
				]), PAL_BONE, 1.8, false)
			"bestiary_boss":
				# Imperial 3-prong crown + crossed needle emblem for defeated Bosses.
				draw_polyline(PackedVector2Array([
					c + Vector2(-8.0, 3.5),
					c + Vector2(-9.0, -4.0),
					c + Vector2(-3.5, 0.0),
					c + Vector2(0.0, -8.5),
					c + Vector2(3.5, 0.0),
					c + Vector2(9.0, -4.0),
					c + Vector2(8.0, 3.5),
					c + Vector2(-8.0, 3.5),
				]), emblem_tint, 1.35, false)
				draw_line(c + Vector2(-6.5, 6.5), c + Vector2(6.5, 6.5), PAL_BONE, 1.15, false)
				draw_circle(c + Vector2(0.0, -8.5), 1.4, PAL_BONE)
			"bestiary_defeated":
				# Crossed bone-needles & gilded diamond for defeated bestiary foes.
				draw_line(c + Vector2(-7.5, -7.5), c + Vector2(7.5, 7.5), emblem_tint, 1.35, false)
				draw_line(c + Vector2(7.5, -7.5), c + Vector2(-7.5, 7.5), emblem_tint, 1.35, false)
				_draw_filled_diamond(c, 3.6, PAL_BONE)
			"testimony_collected":
				# Embossed scroll-and-quill diamond sigil for collected testimonies.
				draw_rect(Rect2(c - Vector2(6.0, 7.5), Vector2(12.0, 15.0)), emblem_tint, false, 1.15, false)
				draw_line(c + Vector2(-3.2, -3.0), c + Vector2(3.2, -3.0), PAL_BONE, 0.9, false)
				draw_line(c + Vector2(-3.2, 0.5), c + Vector2(3.2, 0.5), PAL_BONE, 0.9, false)
				draw_line(c + Vector2(-3.2, 4.0), c + Vector2(2.0, 4.0), PAL_BONE, 0.9, false)
			_:
				# Radiant crimson-gold rose ring for completed main line / chosen ending.
				_draw_diamond(c, 9.0, emblem_tint, 1.25)
				_draw_filled_diamond(c, 3.8, PAL_BONE)

	func _draw_bookmark_ribbon() -> void:
		if not bookmark_ribbon_active:
			return
		var r := BOOKMARK_RIBBON_RECT
		var art: Variant = _loom_bag_art()
		var folio_sheet: Texture2D = art.journal_folio_sheet() as Texture2D if art != null else null
		if folio_sheet != null:
			var src: Rect2 = art.JOURNAL_FOLIO_RECTS["bookmark"] as Rect2
			var ribbon_h := r.size.y
			var ribbon_w := minf(r.size.x, ribbon_h * (src.size.x / maxf(1.0, src.size.y)))
			var pivot := Vector2(r.get_center().x, r.position.y)
			var sway_rad := sin(_sway_elapsed * TAU * 0.45) * deg_to_rad(1.6) if MOTION.enabled else 0.0
			draw_set_transform(pivot, sway_rad, Vector2.ONE)
			draw_texture_rect_region(folio_sheet, Rect2(-ribbon_w * 0.5 + 1.5, 1.8, ribbon_w, ribbon_h), src, Color(PAL_INK, 0.45))
			draw_texture_rect_region(folio_sheet, Rect2(-ribbon_w * 0.5, 0.0, ribbon_w, ribbon_h), src, Color.WHITE)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			return
		var sway := sin(_sway_elapsed * TAU * 0.45) * 1.6 if MOTION.enabled else 0.0
		var left_x := r.position.x
		var right_x := r.end.x
		var mid_x := r.get_center().x
		var top_y := r.position.y
		var bot_y := r.end.y
		var notch_y := bot_y - 14.0
		var ribbon := PackedVector2Array([
			Vector2(left_x, top_y),
			Vector2(right_x, top_y),
			Vector2(right_x + sway, bot_y),
			Vector2(mid_x + sway * 0.8, notch_y),
			Vector2(left_x + sway, bot_y),
		])
		var shadow := PackedVector2Array()
		for pt in ribbon:
			shadow.append(pt + Vector2(1.8, 2.0))
		draw_colored_polygon(shadow, Color(PAL_INK, 0.58))
		draw_colored_polygon(ribbon, PAL_THREAD)
		# Darker silk fold shading on right edge & woven gold border trim lines.
		var right_fold := PackedVector2Array([
			Vector2(right_x - 4.0, top_y),
			Vector2(right_x, top_y),
			Vector2(right_x + sway, bot_y),
			Vector2(right_x - 4.0 + sway * 0.9, bot_y - 4.0),
		])
		draw_colored_polygon(right_fold, Color(PAL_SILK_SHADOW, 0.44))
		draw_line(Vector2(left_x + 3.0, top_y + 2.0), Vector2(left_x + 3.0 + sway * 0.92, bot_y - 6.0), Color(PAL_GOLD, 0.78), 0.9, false)
		draw_line(Vector2(right_x - 3.0, top_y + 2.0), Vector2(right_x - 3.0 + sway * 0.92, bot_y - 6.0), Color(PAL_GOLD, 0.78), 0.9, false)
		var rim := ribbon.duplicate()
		rim.append(ribbon[0])
		draw_polyline(rim, Color(PAL_SILK_SHADOW, 0.85), 0.95, false)
		# Gilded stitched clasp bar at top edge & woven silk star-diamond ornament.
		draw_rect(Rect2(left_x - 2.0, top_y - 1.0, r.size.x + 4.0, 4.5), PAL_BRASS)
		draw_line(Vector2(left_x - 2.0, top_y - 1.0), Vector2(right_x + 2.0, top_y - 1.0), PAL_BONE, 0.8, false)
		var star_c := Vector2(mid_x + sway * 0.45, top_y + 34.0)
		_draw_diamond(star_c, 5.2, PAL_WAX_GOLD, 1.0)
		_draw_filled_diamond(star_c, 2.2, PAL_BONE)

	func _draw_active_filter_indicator() -> void:
		var bar := active_filter_indicator_rect()
		if not bar.has_area():
			return
		var y := bar.position.y + 1.0
		var mid_x := bar.get_center().x
		draw_line(Vector2(bar.position.x, y + 0.8), Vector2(bar.end.x, y + 0.8), Color(PAL_INK, 0.65), 1.8, false)
		draw_line(Vector2(bar.position.x, y), Vector2(bar.end.x, y), PAL_GOLD, 1.35, false)
		draw_line(Vector2(mid_x - minf(12.0, bar.size.x * 0.3), y), Vector2(mid_x + minf(12.0, bar.size.x * 0.3), y), PAL_THREAD, 1.5, false)
		_draw_filled_diamond(Vector2(mid_x, y), 2.5, PAL_BONE)

	func _draw() -> void:
		_draw_calls += 1
		if not visible or size.x < 4.0 or size.y < 4.0:
			return
		_draw_folio_margins()
		_draw_quill_header_flourish()
		_draw_wax_completion_seal()
		_draw_bookmark_ribbon()
		_draw_active_filter_indicator()
