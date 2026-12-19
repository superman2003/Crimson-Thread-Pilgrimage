extends RefCounted
## Original procedural forged-bronze, stitched-vellum, crimson-silk, and sealing-wax
## header banners for five Sanctum sub-dialogs and archive browsers:
## - ProfileCipherWaxSealBanner (settings profile export/import transfer)
## - JourneyChronicleFolioBanner (archived journey history browser)
## - LoadoutSignetAnvilBanner (saved loadout rename/copy manager)
## - BatchReadBookmarkClaspBanner (journal batch mark-read confirmation)
## - WishVotivePactBanner (wish delivery confirmation)
## All geometry uses GLES3-safe non-antialiased primitives (< 60 per control),
## top-level PAL_* constants, ui_type_scale sizes, and decorative_motion gating
## with zero steady-state redraws when idle or frozen.

const MOTION := preload("res://scripts/decorative_motion.gd")
const TYPE := preload("res://scripts/ui_type_scale.gd")
const GLOBAL_FONT_PATH := "res://assets/fonts/GlobalTypeface.otf"

# Forged bronze, dark slate parchment, stitched vellum, crimson silk, and wax seal palette.
const PAL_BACKPLATE := Color(0.064, 0.092, 0.108, 0.96)
const PAL_WELL := Color(0.094, 0.126, 0.142, 0.96)
const PAL_VELLUM := Color(0.142, 0.130, 0.112, 0.96)
const PAL_VELLUM_STITCH := Color(0.616, 0.502, 0.352, 0.54)
const PAL_ANVIL := Color(0.118, 0.138, 0.152, 0.98)
const PAL_BRONZE := Color(0.710, 0.576, 0.412, 0.96)
const PAL_BRONZE_DIM := Color(0.420, 0.348, 0.262, 0.82)
const PAL_BRONZE_HAIRLINE := Color(0.698, 0.569, 0.408, 0.42)
const PAL_BRASS := Color(0.796, 0.651, 0.396, 0.96)
const PAL_BRASS_DARK := Color(0.325, 0.262, 0.184, 0.94)
const PAL_GOLD := Color(0.882, 0.745, 0.486, 0.98)
const PAL_GOLD_SOFT := Color(0.765, 0.635, 0.435, 0.55)
const PAL_CRIMSON := Color(0.784, 0.329, 0.314, 0.96)
const PAL_CRIMSON_SOFT := Color(0.784, 0.329, 0.314, 0.46)
const PAL_WAX_RED := Color(0.588, 0.192, 0.200, 0.98)
const PAL_WAX_RIM := Color(0.863, 0.475, 0.431, 0.96)
const PAL_WAX_GOLD := Color(0.576, 0.412, 0.208, 0.98)
const PAL_WAX_GOLD_RIM := Color(0.902, 0.765, 0.490, 0.96)
const PAL_FRACTURE := Color(0.745, 0.282, 0.251, 0.98)
const PAL_FRACTURE_BG := Color(0.245, 0.110, 0.114, 0.96)
const PAL_IRON_DARK := Color(0.165, 0.196, 0.216, 0.96)
const PAL_IRON_EDGE := Color(0.365, 0.420, 0.451, 0.86)
const PAL_IVORY := Color(0.914, 0.847, 0.725, 1.0)
const PAL_IVORY_MUTED := Color(0.592, 0.616, 0.596, 0.90)
const PAL_TEXT_GOLD := Color(0.945, 0.824, 0.576, 1.0)
const PAL_TEXT_ERROR := Color(0.922, 0.525, 0.475, 1.0)


class _SanctumBanner extends Control:
	var last_primitive_count: int = 0
	var redraw_count: int = 0
	var motion_redraws: int = 0
	var pulse_phase: float = 0.0
	var _anim_clock: float = 0.0
	var _animate_active: bool = false

	func _sync_process_state() -> void:
		var should_run := _animate_active and is_inside_tree() and is_visible_in_tree()
		if not should_run or not MOTION.enabled:
			_anim_clock = 0.0
		set_process(should_run)

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		resized.connect(queue_redraw)
		_sync_process_state()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_VISIBILITY_CHANGED or what == NOTIFICATION_ENTER_TREE:
			var was_processing := is_processing()
			_sync_process_state()
			if not was_processing and is_processing():
				queue_redraw()
		elif what == NOTIFICATION_EXIT_TREE:
			_anim_clock = 0.0
			set_process(false)

	func _set_motion_active(active: bool) -> void:
		_animate_active = active
		_sync_process_state()

	func _step_motion(delta: float, speed: float) -> void:
		if not _animate_active or not visible or not is_visible_in_tree():
			_anim_clock = 0.0
			set_process(false)
			return
		if not MOTION.enabled:
			_anim_clock = 0.0
			return
		if not is_finite(delta) or delta <= 0.0:
			return
		var advance := minf(delta, 0.1)
		_anim_clock += advance
		if _anim_clock < MOTION.FRAME_SECONDS:
			return
		pulse_phase = fmod(pulse_phase + _anim_clock * speed, TAU)
		_anim_clock = fmod(_anim_clock, MOTION.FRAME_SECONDS)
		motion_redraws += 1
		queue_redraw()

	func _resolve_font() -> Font:
		var font: Font = get_theme_default_font()
		if font != null:
			return font
		if ResourceLoader.exists(GLOBAL_FONT_PATH):
			return load(GLOBAL_FONT_PATH) as Font
		return null

	func _draw_centered_text(font: Font, center: Vector2, text: String, font_size: int, tint: Color) -> void:
		if font == null or text.is_empty():
			return
		var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		var ascent := font.get_ascent(font_size)
		var descent := font.get_descent(font_size)
		var baseline_y := center.y + (ascent - descent) * 0.5
		draw_string(font, Vector2(center.x - text_size.x * 0.5, baseline_y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, tint)

	static func _diamond_points(center: Vector2, rx: float, ry: float) -> PackedVector2Array:
		return PackedVector2Array([
			center + Vector2(0.0, -ry),
			center + Vector2(rx, 0.0),
			center + Vector2(0.0, ry),
			center + Vector2(-rx, 0.0),
		])

	static func _octagon_points(center: Vector2, radius: float) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for i in range(8):
			var angle := float(i) * (TAU / 8.0) + PI / 8.0
			pts.append(center + Vector2(cos(angle), sin(angle)) * radius)
		return pts

	func _draw_frame_plate(bg: Color, border: Color, corner: Color) -> int:
		draw_rect(Rect2(Vector2.ZERO, size), bg, true)
		draw_rect(Rect2(Vector2(0.5, 0.5), size - Vector2.ONE), border, false, 1.0, false)
		draw_rect(Rect2(Vector2(3.0, 3.0), size - Vector2(6.0, 6.0)), PAL_BRONZE_HAIRLINE, false, 1.0, false)
		# Corner forged studs.
		for pt in [Vector2(6.0, 6.0), Vector2(size.x - 6.0, 6.0), Vector2(6.0, size.y - 6.0), Vector2(size.x - 6.0, size.y - 6.0)]:
			draw_colored_polygon(_diamond_points(pt, 2.5, 2.5), corner)
		return 7


class ProfileCipherWaxSealBanner extends _SanctumBanner:
	var mode: String = "import"
	var byte_count: int = 0
	var max_bytes: int = 65536
	var preview_ready: bool = false
	var has_error: bool = false
	var has_name: bool = false
	var copied_ok: bool = false

	func _init() -> void:
		name = "ProfileCipherWaxSealBanner"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(260, 38)

	func sync_state(next_mode: String, next_bytes: int, next_max_bytes: int, next_preview_ready: bool, next_has_error: bool, next_has_name: bool = false, next_copied: bool = false) -> void:
		var norm_mode := "export" if next_mode == "export" else "import"
		var norm_max := maxi(1, next_max_bytes)
		var norm_bytes := maxi(0, next_bytes)
		var changed := norm_mode != mode or norm_bytes != byte_count or norm_max != max_bytes \
			or next_preview_ready != preview_ready or next_has_error != has_error \
			or next_has_name != has_name or next_copied != copied_ok
		mode = norm_mode
		byte_count = norm_bytes
		max_bytes = norm_max
		preview_ready = next_preview_ready
		has_error = next_has_error
		has_name = next_has_name
		copied_ok = next_copied
		_set_motion_active(false)
		if changed:
			queue_redraw()

	static func _format_bytes(count: int) -> String:
		if count >= 1024:
			return "%.1fK" % (float(count) / 1024.0)
		return "%dB" % count

	func _draw() -> void:
		redraw_count += 1
		if size.x < 96.0 or size.y < 24.0:
			last_primitive_count = 0
			return
		var prims := 0
		var font := _resolve_font()
		var cy := size.y * 0.5
		var border_col := PAL_FRACTURE if has_error else (PAL_GOLD if (preview_ready or copied_ok) else PAL_BRONZE_DIM)
		var corner_col := PAL_FRACTURE if has_error else (PAL_CRIMSON if mode == "export" else PAL_BRASS)
		prims += _draw_frame_plate(PAL_BACKPLATE, border_col, corner_col)

		# Left brass cipher cylinder with notched tumblers and mode direction crest.
		var cyl_x := 16.0
		var cyl_w := 56.0
		var cyl_h := maxf(18.0, size.y - 16.0)
		var cyl_rect := Rect2(cyl_x, cy - cyl_h * 0.5, cyl_w, cyl_h)
		draw_rect(cyl_rect, PAL_WELL, true)
		draw_rect(cyl_rect, PAL_BRASS if not has_error else PAL_FRACTURE, false, 1.0, false)
		prims += 2
		for idx in range(1, 4):
			var tx := cyl_x + cyl_w * (float(idx) / 4.0)
			draw_line(Vector2(tx, cyl_rect.position.y + 2.0), Vector2(tx, cyl_rect.end.y - 2.0), PAL_BRONZE_DIM, 1.0, false)
			prims += 1
		# Export (outward) vs Import (inward) crest chevron beside cylinder.
		var crest_x := cyl_rect.end.x + 14.0
		var crest_tint := PAL_CRIMSON if mode == "export" else PAL_GOLD
		draw_colored_polygon(_diamond_points(Vector2(crest_x, cy), 6.0, 6.0), PAL_IRON_DARK)
		if mode == "export":
			draw_polyline(PackedVector2Array([Vector2(crest_x - 3.0, cy - 3.0), Vector2(crest_x + 3.0, cy), Vector2(crest_x - 3.0, cy + 3.0)]), crest_tint, 1.5, false)
		else:
			draw_polyline(PackedVector2Array([Vector2(crest_x + 3.0, cy - 3.0), Vector2(crest_x - 3.0, cy), Vector2(crest_x + 3.0, cy + 3.0)]), crest_tint, 1.5, false)
		prims += 2

		# Central share-code byte gauge rail.
		var gauge_left := crest_x + 16.0
		var seal_cx := size.x - 28.0
		var gauge_right := maxf(gauge_left + 32.0, seal_cx - 24.0)
		var gauge_w := gauge_right - gauge_left
		var bar_h := 8.0
		var bar_rect := Rect2(gauge_left, cy - bar_h * 0.5 + 4.0, gauge_w, bar_h)
		draw_rect(bar_rect, PAL_IRON_DARK, true)
		draw_rect(bar_rect, PAL_BRONZE_DIM, false, 1.0, false)
		prims += 2
		var ratio := clampf(float(byte_count) / float(max_bytes), 0.0, 1.0)
		var fill_w := (gauge_w - 2.0) * ratio
		if fill_w > 0.5:
			var fill_col := PAL_FRACTURE if (has_error or byte_count > max_bytes) else (PAL_GOLD if (preview_ready or mode == "export") else PAL_CRIMSON)
			draw_rect(Rect2(bar_rect.position.x + 1.0, bar_rect.position.y + 1.0, fill_w, bar_h - 2.0), fill_col, true)
			prims += 1
		for tick in range(1, 4):
			var tick_x := gauge_left + gauge_w * (float(tick) * 0.25)
			draw_line(Vector2(tick_x, bar_rect.position.y - 2.0), Vector2(tick_x, bar_rect.end.y + 2.0), PAL_BRONZE_HAIRLINE, 1.0, false)
			prims += 1
		var mode_tag := "OUT" if mode == "export" else "IN"
		var label_text := "%s  %s / %s" % [mode_tag, _format_bytes(byte_count), _format_bytes(max_bytes)]
		var text_tint := PAL_TEXT_ERROR if has_error else (PAL_TEXT_GOLD if (preview_ready or copied_ok) else PAL_IVORY)
		_draw_centered_text(font, Vector2((gauge_left + gauge_right) * 0.5, cy - 7.0), label_text, TYPE.CAPTION, text_tint)
		prims += 1

		# Right wax signet readiness medallion.
		var seal_center := Vector2(seal_cx, cy)
		var wax_fill := PAL_FRACTURE_BG if has_error else (PAL_WAX_RED if (preview_ready or copied_ok or (mode == "export" and byte_count > 0)) else PAL_WELL)
		var wax_rim := PAL_FRACTURE if has_error else (PAL_WAX_GOLD_RIM if (preview_ready or copied_ok) else (PAL_WAX_RIM if mode == "export" else PAL_BRONZE_DIM))
		var seal_pts := _octagon_points(seal_center, 12.0)
		draw_colored_polygon(seal_pts, wax_fill)
		var seal_ring := seal_pts.duplicate()
		seal_ring.append(seal_pts[0])
		draw_polyline(seal_ring, wax_rim, 1.5, false)
		prims += 2
		if has_error:
			draw_line(seal_center + Vector2(-4.0, -4.0), seal_center + Vector2(4.0, 4.0), PAL_TEXT_ERROR, 1.5, false)
			draw_line(seal_center + Vector2(4.0, -4.0), seal_center + Vector2(-4.0, 4.0), PAL_TEXT_ERROR, 1.5, false)
			prims += 2
		elif preview_ready or copied_ok or (mode == "export" and byte_count > 0):
			draw_colored_polygon(_diamond_points(seal_center, 4.5, 4.5), PAL_GOLD)
			prims += 1
		else:
			draw_colored_polygon(_diamond_points(seal_center, 3.0, 3.0), PAL_BRONZE_DIM if has_name else PAL_IRON_EDGE)
			prims += 1
		last_primitive_count = prims


class JourneyChronicleFolioBanner extends _SanctumBanner:
	const LOADING_SPEED := 3.2
	const MAX_PIPS := 7
	var page_index: int = 1
	var page_count: int = 1
	var shown_count: int = 0
	var total_count: int = 0
	var selected_slot: int = -1
	var selected_valid: bool = false
	var loading: bool = false
	var has_error: bool = false
	var compare_ready: bool = false
	var comparing: bool = false

	func _init() -> void:
		name = "JourneyChronicleFolioBanner"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(320, 40)

	func sync_state(next_page_index: int, next_page_count: int, next_shown: int, next_total: int, next_selected: int, next_selected_valid: bool, next_loading: bool, next_has_error: bool, next_compare_ready: bool, next_comparing: bool = false) -> void:
		var norm_pages := maxi(1, next_page_count)
		var norm_page := clampi(next_page_index, 1, norm_pages)
		var norm_shown := maxi(0, next_shown)
		var norm_total := maxi(0, next_total)
		var norm_sel := next_selected if next_selected >= 0 else -1
		var changed := norm_page != page_index or norm_pages != page_count \
			or norm_shown != shown_count or norm_total != total_count \
			or norm_sel != selected_slot or next_selected_valid != selected_valid \
			or next_loading != loading or next_has_error != has_error \
			or next_compare_ready != compare_ready or next_comparing != comparing
		page_index = norm_page
		page_count = norm_pages
		shown_count = norm_shown
		total_count = norm_total
		selected_slot = norm_sel
		selected_valid = next_selected_valid
		loading = next_loading
		has_error = next_has_error
		compare_ready = next_compare_ready
		comparing = next_comparing
		_set_motion_active(loading)
		if changed:
			queue_redraw()

	func _process(delta: float) -> void:
		_step_motion(delta, LOADING_SPEED)

	func _draw() -> void:
		redraw_count += 1
		if size.x < 120.0 or size.y < 24.0:
			last_primitive_count = 0
			return
		var prims := 0
		var font := _resolve_font()
		var cy := size.y * 0.5
		var border_col := PAL_FRACTURE if has_error else (PAL_GOLD if comparing else PAL_BRONZE_DIM)
		prims += _draw_frame_plate(PAL_VELLUM, border_col, PAL_GOLD if compare_ready else PAL_BRONZE)

		# Stitched leather trim ticks along top and bottom margins (capped at 6 pairs).
		var stitch_count := 6
		var span := maxf(40.0, size.x - 116.0)
		for idx in range(stitch_count):
			var sx := 58.0 + span * (float(idx) + 0.5) / float(stitch_count)
			draw_line(Vector2(sx - 4.0, 5.0), Vector2(sx + 4.0, 5.0), PAL_VELLUM_STITCH, 1.0, false)
			draw_line(Vector2(sx - 4.0, size.y - 5.0), Vector2(sx + 4.0, size.y - 5.0), PAL_VELLUM_STITCH, 1.0, false)
			prims += 2

		# Left selected archive slot medallion.
		var med_c := Vector2(28.0, cy)
		var med_fill := PAL_FRACTURE_BG if (selected_slot >= 0 and not selected_valid) else (PAL_WAX_RED if selected_valid else PAL_IRON_DARK)
		var med_rim := PAL_FRACTURE if (selected_slot >= 0 and not selected_valid) else (PAL_GOLD if selected_valid else (PAL_BRASS if loading else PAL_BRONZE_DIM))
		draw_colored_polygon(_octagon_points(med_c, 12.5), med_fill)
		var med_ring := _octagon_points(med_c, 12.5)
		med_ring.append(med_ring[0])
		draw_polyline(med_ring, med_rim, 1.5, false)
		var slot_text := "--" if selected_slot < 0 else ("#%d" % (selected_slot + 1))
		if loading:
			slot_text = ".."
		var slot_tint := PAL_TEXT_ERROR if (selected_slot >= 0 and not selected_valid) else (PAL_TEXT_GOLD if selected_valid else PAL_IVORY_MUTED)
		_draw_centered_text(font, med_c, slot_text, TYPE.CAPTION, slot_tint)
		prims += 3

		# Center pagination pips and archive tally along gilded folio spine.
		var rail_left := 54.0
		var clasp_cx := size.x - 32.0
		var rail_right := maxf(rail_left + 44.0, clasp_cx - 28.0)
		var rail_mid := (rail_left + rail_right) * 0.5
		var pip_y := cy + 7.0
		draw_line(Vector2(rail_left, pip_y), Vector2(rail_right, pip_y), PAL_FRACTURE if has_error else PAL_BRONZE_HAIRLINE, 1.0, false)
		prims += 1
		var pip_count := mini(MAX_PIPS, page_count)
		var active_pip := clampi(page_index - 1, 0, pip_count - 1)
		if page_count > MAX_PIPS:
			active_pip = clampi(int(round(float(page_index - 1) / float(maxi(1, page_count - 1)) * float(pip_count - 1))), 0, pip_count - 1)
		var pip_step := minf(22.0, (rail_right - rail_left - 16.0) / float(maxi(1, pip_count)))
		var pip_start := rail_mid - pip_step * float(pip_count - 1) * 0.5
		for idx in range(pip_count):
			var px := pip_start + float(idx) * pip_step
			var is_curr := idx == active_pip
			var rad := 4.5 if is_curr else 2.8
			var pcol := PAL_FRACTURE if (has_error and is_curr) else (PAL_GOLD if is_curr else PAL_BRONZE_DIM)
			draw_colored_polygon(_diamond_points(Vector2(px, pip_y), rad, rad), pcol)
			prims += 1
		var folio_text := "P%d/%d  %d/%d" % [page_index, page_count, shown_count, total_count]
		if loading:
			var wave := int(floor(pulse_phase * 2.0)) % 3
			folio_text = "P%d/%d  %s" % [page_index, page_count, ".".repeat(wave + 1)]
		var folio_tint := PAL_TEXT_ERROR if has_error else (PAL_TEXT_GOLD if comparing else PAL_IVORY)
		_draw_centered_text(font, Vector2(rail_mid, cy - 7.0), folio_text, TYPE.CAPTION, folio_tint)
		prims += 1

		# Right twin-hook brass comparison clasp.
		var clasp_col := PAL_GOLD if comparing else (PAL_CRIMSON if compare_ready else PAL_IRON_EDGE)
		var clasp_bg := PAL_WAX_GOLD if comparing else (PAL_WELL if compare_ready else PAL_IRON_DARK)
		var clasp_rect := Rect2(clasp_cx - 17.0, cy - 10.0, 34.0, 20.0)
		draw_rect(clasp_rect, clasp_bg, true)
		draw_rect(clasp_rect, clasp_col, false, 1.5, false)
		draw_colored_polygon(_diamond_points(Vector2(clasp_cx - 6.0, cy), 4.0, 4.0), clasp_col)
		draw_colored_polygon(_diamond_points(Vector2(clasp_cx + 6.0, cy), 4.0, 4.0), clasp_col)
		draw_line(Vector2(clasp_cx - 2.0, cy), Vector2(clasp_cx + 2.0, cy), PAL_IVORY if (compare_ready or comparing) else PAL_IRON_EDGE, 1.5, false)
		prims += 5
		last_primitive_count = prims


class LoadoutSignetAnvilBanner extends _SanctumBanner:
	const PENDING_SPEED := 3.0
	var copy_mode: bool = false
	var can_apply: bool = false
	var has_error: bool = false
	var pending: bool = false
	var has_preview: bool = false
	var target_len: int = 0
	var max_len: int = 24

	func _init() -> void:
		name = "LoadoutSignetAnvilBanner"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(260, 38)

	func sync_state(next_copy_mode: bool, next_can_apply: bool, next_has_error: bool, next_pending: bool, next_has_preview: bool, next_target_len: int = 0, next_max_len: int = 24) -> void:
		var norm_max := maxi(1, next_max_len)
		var norm_len := clampi(next_target_len, 0, norm_max)
		var changed := next_copy_mode != copy_mode or next_can_apply != can_apply \
			or next_has_error != has_error or next_pending != pending \
			or next_has_preview != has_preview or norm_len != target_len or norm_max != max_len
		copy_mode = next_copy_mode
		can_apply = next_can_apply
		has_error = next_has_error
		pending = next_pending
		has_preview = next_has_preview
		target_len = norm_len
		max_len = norm_max
		_set_motion_active(pending)
		if changed:
			queue_redraw()

	func _process(delta: float) -> void:
		_step_motion(delta, PENDING_SPEED)

	func _draw() -> void:
		redraw_count += 1
		if size.x < 110.0 or size.y < 24.0:
			last_primitive_count = 0
			return
		var prims := 0
		var font := _resolve_font()
		var cy := size.y * 0.5
		var pulse := sin(pulse_phase) if (pending and MOTION.enabled) else 0.0
		var border_col := PAL_FRACTURE if has_error else (PAL_WAX_GOLD_RIM if pending else (PAL_GOLD if can_apply else PAL_BRONZE_DIM))
		var corner_col := PAL_CRIMSON if copy_mode else PAL_BRASS
		prims += _draw_frame_plate(PAL_ANVIL, border_col, corner_col)

		# Left mode crest: single bronze signet (rename) vs twin linked spools (copy).
		var crest_x := 28.0
		if copy_mode:
			draw_rect(Rect2(crest_x - 13.0, cy - 8.0, 11.0, 16.0), PAL_WELL, true)
			draw_rect(Rect2(crest_x - 13.0, cy - 8.0, 11.0, 16.0), PAL_BRONZE, false, 1.0, false)
			draw_rect(Rect2(crest_x + 1.0, cy - 8.0, 11.0, 16.0), PAL_WAX_GOLD if pending else PAL_WAX_RED, true)
			draw_rect(Rect2(crest_x + 1.0, cy - 8.0, 11.0, 16.0), PAL_GOLD, false, 1.0, false)
			draw_line(Vector2(crest_x - 2.0, cy), Vector2(crest_x + 1.0, cy), PAL_GOLD if pending else PAL_CRIMSON, 2.0, false)
			prims += 5
		else:
			draw_colored_polygon(_diamond_points(Vector2(crest_x, cy), 11.0, 9.0), PAL_WELL)
			var crest_ring := _diamond_points(Vector2(crest_x, cy), 11.0, 9.0)
			crest_ring.append(crest_ring[0])
			draw_polyline(crest_ring, PAL_WAX_GOLD_RIM if pending else PAL_BRASS, 1.5, false)
			draw_colored_polygon(_diamond_points(Vector2(crest_x, cy), 4.0 + (0.9 * absf(pulse) if pending else 0.0), 4.0 + (0.9 * absf(pulse) if pending else 0.0)), PAL_TEXT_GOLD if pending else (PAL_GOLD if has_preview else PAL_BRONZE_DIM))
			prims += 3

		# Center source -> destination thread-spool bridge and arrow medallion.
		var bridge_left := 62.0
		var seal_cx := size.x - 28.0
		var bridge_right := maxf(bridge_left + 64.0, seal_cx - 28.0)
		var bridge_mid := (bridge_left + bridge_right) * 0.5
		var bridge_col := PAL_FRACTURE if has_error else (PAL_GOLD if pending else (PAL_CRIMSON if copy_mode else PAL_BRASS))
		draw_line(Vector2(bridge_left + 10.0, cy + 5.0), Vector2(bridge_right - 10.0, cy + 5.0), bridge_col, 1.5, false)
		prims += 1
		# Source spool (left end of bridge).
		var src_col := PAL_GOLD if has_preview else PAL_IRON_EDGE
		draw_rect(Rect2(bridge_left, cy - 1.0, 10.0, 12.0), PAL_WELL, true)
		draw_rect(Rect2(bridge_left, cy - 1.0, 10.0, 12.0), src_col, false, 1.0, false)
		# Destination spool (right end of bridge).
		var dst_col := PAL_FRACTURE if has_error else (PAL_WAX_GOLD_RIM if pending else (PAL_GOLD if can_apply else PAL_BRONZE_DIM))
		draw_rect(Rect2(bridge_right - 10.0, cy - 1.0, 10.0, 12.0), PAL_WAX_GOLD if pending else (PAL_WAX_RED if can_apply else PAL_IRON_DARK), true)
		draw_rect(Rect2(bridge_right - 10.0, cy - 1.0, 10.0, 12.0), dst_col, false, 1.0, false)
		# Central arrow medallion (pulses along the bridge rail while pending).
		var arrow_x := bridge_mid + (pulse * 4.5 if pending else 0.0)
		draw_colored_polygon(_diamond_points(Vector2(arrow_x, cy + 5.0), 8.0, 6.0), PAL_WAX_GOLD if pending else PAL_BACKPLATE)
		draw_polyline(PackedVector2Array([Vector2(arrow_x - 3.0, cy + 2.0), Vector2(arrow_x + 3.0, cy + 5.0), Vector2(arrow_x - 3.0, cy + 8.0)]), PAL_TEXT_GOLD if pending else dst_col, 1.5, false)
		prims += 6
		var op_tag := "+>" if copy_mode else "->"
		var bridge_label := "%s  %d/%d" % [op_tag, target_len, max_len]
		if pending:
			var dots := "..."
			if MOTION.enabled:
				var wave := int(floor(pulse_phase * 2.0)) % 3
				dots = ".".repeat(wave + 1)
			bridge_label = "%s  %s" % [op_tag, dots]
		var label_tint := PAL_TEXT_ERROR if has_error else (PAL_TEXT_GOLD if (can_apply or pending) else PAL_IVORY)
		_draw_centered_text(font, Vector2(bridge_mid, cy - 8.0), bridge_label, TYPE.CAPTION, label_tint)
		prims += 1

		# Right validation / error / pending wax seal.
		var seal_c := Vector2(seal_cx, cy)
		var seal_fill := PAL_FRACTURE_BG if has_error else (PAL_WAX_GOLD if pending else (PAL_WAX_RED if can_apply else PAL_IRON_DARK))
		var seal_rim := PAL_FRACTURE if has_error else (PAL_WAX_GOLD_RIM if (can_apply or pending) else PAL_BRONZE_DIM)
		draw_colored_polygon(_octagon_points(seal_c, 11.5), seal_fill)
		var seal_ring := _octagon_points(seal_c, 11.5)
		seal_ring.append(seal_ring[0])
		draw_polyline(seal_ring, seal_rim, 1.5, false)
		prims += 2
		if has_error:
			draw_line(seal_c + Vector2(-4.0, -4.0), seal_c + Vector2(4.0, 4.0), PAL_TEXT_ERROR, 1.5, false)
			draw_line(seal_c + Vector2(4.0, -4.0), seal_c + Vector2(-4.0, 4.0), PAL_TEXT_ERROR, 1.5, false)
			prims += 2
		elif pending:
			var r := 3.2 + 1.3 * absf(pulse)
			draw_colored_polygon(_diamond_points(seal_c, r, r), PAL_TEXT_GOLD)
			prims += 1
		elif can_apply:
			draw_colored_polygon(_diamond_points(seal_c, 4.5, 4.5), PAL_GOLD)
			prims += 1
		else:
			draw_colored_polygon(_diamond_points(seal_c, 2.8, 2.8), PAL_IRON_EDGE)
			prims += 1
		last_primitive_count = prims


class BatchReadBookmarkClaspBanner extends _SanctumBanner:
	const MAX_RIBBONS := 5
	var unread_count: int = 0
	var valid: bool = true
	var stale_warning: bool = false

	func _init() -> void:
		name = "BatchReadBookmarkClaspBanner"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(240, 36)

	func sync_state(next_count: int, next_valid: bool, next_stale_warning: bool = false) -> void:
		var norm_count := maxi(0, next_count)
		var changed := norm_count != unread_count or next_valid != valid or next_stale_warning != stale_warning
		unread_count = norm_count
		valid = next_valid
		stale_warning = next_stale_warning
		_set_motion_active(false)
		if changed:
			queue_redraw()

	func _draw() -> void:
		redraw_count += 1
		if size.x < 100.0 or size.y < 24.0:
			last_primitive_count = 0
			return
		var prims := 0
		var font := _resolve_font()
		var cy := size.y * 0.5
		var border_col := PAL_FRACTURE if (not valid or stale_warning) else PAL_BRONZE
		prims += _draw_frame_plate(PAL_VELLUM, border_col, PAL_GOLD if valid else PAL_FRACTURE)

		# Left-to-center brass ribbon-bookmark sheaf with swallowtail tails.
		var sheaf_left := 20.0
		var seal_cx := size.x - 30.0
		var clasp_right := maxf(sheaf_left + 72.0, seal_cx - 28.0)
		var ribbon_slots := MAX_RIBBONS
		var lit_ribbons := 0 if (not valid or unread_count <= 0) else clampi(unread_count, 1, MAX_RIBBONS)
		var rib_step := minf(26.0, (clasp_right - sheaf_left - 24.0) / float(ribbon_slots))
		var rib_start := sheaf_left + 14.0
		for idx in range(ribbon_slots):
			var rx := rib_start + float(idx) * rib_step
			var lit := idx < lit_ribbons
			var rcol := PAL_CRIMSON if (lit and not stale_warning) else (PAL_WAX_GOLD if lit else PAL_IRON_DARK)
			var pts := PackedVector2Array([
				Vector2(rx - 5.0, 7.0),
				Vector2(rx + 5.0, 7.0),
				Vector2(rx + 5.0, size.y - 7.0),
				Vector2(rx, size.y - 12.0),
				Vector2(rx - 5.0, size.y - 7.0),
			])
			draw_colored_polygon(pts, rcol)
			prims += 1
		# Horizontal brass bookmark clasp bar binding the sheaf.
		var bar_rect := Rect2(sheaf_left, cy - 3.5, clasp_right - sheaf_left, 7.0)
		draw_rect(bar_rect, PAL_BRASS_DARK, true)
		draw_rect(bar_rect, PAL_GOLD if (valid and not stale_warning) else PAL_FRACTURE, false, 1.0, false)
		draw_colored_polygon(_diamond_points(Vector2((sheaf_left + clasp_right) * 0.5, cy), 4.0, 4.0), PAL_GOLD if valid else PAL_IRON_EDGE)
		prims += 3

		# Right crimson wax stamp counter medallion.
		var seal_c := Vector2(seal_cx, cy)
		var wax_fill := PAL_FRACTURE_BG if (not valid) else (PAL_WAX_GOLD if stale_warning else PAL_WAX_RED)
		var wax_rim := PAL_FRACTURE if (not valid) else (PAL_GOLD if stale_warning else PAL_WAX_RIM)
		draw_colored_polygon(_octagon_points(seal_c, 12.0), wax_fill)
		var seal_ring := _octagon_points(seal_c, 12.0)
		seal_ring.append(seal_ring[0])
		draw_polyline(seal_ring, wax_rim, 1.5, false)
		var count_text := "0" if not valid else ("x%d" % unread_count)
		var count_tint := PAL_TEXT_ERROR if not valid else PAL_TEXT_GOLD
		_draw_centered_text(font, seal_c, count_text, TYPE.CAPTION, count_tint)
		prims += 3
		last_primitive_count = prims


class WishVotivePactBanner extends _SanctumBanner:
	var deliverable: bool = false
	var consumes_item: bool = true
	var state_changed: bool = false
	var write_failed: bool = false

	func _init() -> void:
		name = "WishVotivePactBanner"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(240, 38)

	func sync_state(next_deliverable: bool, next_consumes_item: bool = true, next_state_changed: bool = false, next_write_failed: bool = false) -> void:
		var changed := next_deliverable != deliverable or next_consumes_item != consumes_item \
			or next_state_changed != state_changed or next_write_failed != write_failed
		deliverable = next_deliverable
		consumes_item = next_consumes_item
		state_changed = next_state_changed
		write_failed = next_write_failed
		_set_motion_active(false)
		if changed:
			queue_redraw()

	func _draw() -> void:
		redraw_count += 1
		if size.x < 100.0 or size.y < 24.0:
			last_primitive_count = 0
			return
		var prims := 0
		var cy := size.y * 0.5
		var warn := state_changed or write_failed or not deliverable
		var border_col := PAL_FRACTURE if warn else PAL_GOLD
		var corner_col := PAL_FRACTURE if warn else PAL_CRIMSON
		prims += _draw_frame_plate(PAL_VELLUM, border_col, corner_col)

		# Carved inner votive wax tablet recess.
		var tablet_rect := Rect2(14.0, 6.0, size.x - 28.0, size.y - 12.0)
		draw_rect(tablet_rect, PAL_BACKPLATE, true)
		draw_rect(tablet_rect, PAL_BRONZE_DIM, false, 1.0, false)
		prims += 2

		# Left offering medallion: solid crimson wax (consumes) vs hollow gilded ring (show-only).
		var left_c := Vector2(36.0, cy)
		var offer_fill := PAL_WAX_RED if (consumes_item and deliverable) else PAL_WELL
		var offer_rim := PAL_WAX_RIM if consumes_item else PAL_GOLD
		if not deliverable:
			offer_rim = PAL_IRON_EDGE
		draw_colored_polygon(_octagon_points(left_c, 9.0), offer_fill)
		var offer_ring := _octagon_points(left_c, 9.0)
		offer_ring.append(offer_ring[0])
		draw_polyline(offer_ring, offer_rim, 1.5, false)
		if not consumes_item:
			draw_colored_polygon(_diamond_points(left_c, 3.5, 3.5), PAL_GOLD if deliverable else PAL_IRON_EDGE)
			prims += 1
		prims += 2

		# Center crimson-thread figure-eight pact knot bridging offering and votive seal.
		var mid_x := size.x * 0.5
		var right_c := Vector2(size.x - 36.0, cy)
		var thread_col := PAL_FRACTURE if (write_failed or state_changed) else (PAL_CRIMSON if deliverable else PAL_IRON_EDGE)
		draw_line(Vector2(left_c.x + 11.0, cy), Vector2(mid_x - 16.0, cy), thread_col, 1.5, false)
		draw_line(Vector2(mid_x + 16.0, cy), Vector2(right_c.x - 11.0, cy), thread_col, 1.5, false)
		# Interwoven twin crimson loops of the pact knot.
		var loop_l := _diamond_points(Vector2(mid_x - 8.0, cy), 8.0, 6.0)
		loop_l.append(loop_l[0])
		var loop_r := _diamond_points(Vector2(mid_x + 8.0, cy), 8.0, 6.0)
		loop_r.append(loop_r[0])
		draw_polyline(loop_l, thread_col, 1.5, false)
		draw_polyline(loop_r, thread_col, 1.5, false)
		draw_colored_polygon(_diamond_points(Vector2(mid_x, cy), 4.0, 4.0), PAL_GOLD if (deliverable and not warn) else thread_col)
		prims += 5

		# Right votive pact seal medallion.
		var seal_fill := PAL_FRACTURE_BG if warn else PAL_WAX_GOLD
		var seal_rim := PAL_FRACTURE if warn else PAL_WAX_GOLD_RIM
		draw_colored_polygon(_octagon_points(right_c, 9.5), seal_fill)
		var seal_ring := _octagon_points(right_c, 9.5)
		seal_ring.append(seal_ring[0])
		draw_polyline(seal_ring, seal_rim, 1.5, false)
		prims += 2
		if warn:
			draw_line(right_c + Vector2(-3.5, -3.5), right_c + Vector2(3.5, 3.5), PAL_TEXT_ERROR, 1.5, false)
			draw_line(right_c + Vector2(3.5, -3.5), right_c + Vector2(-3.5, 3.5), PAL_TEXT_ERROR, 1.5, false)
			prims += 2
		else:
			draw_colored_polygon(_diamond_points(right_c, 4.0, 4.0), PAL_TEXT_GOLD)
			prims += 1
		last_primitive_count = prims
