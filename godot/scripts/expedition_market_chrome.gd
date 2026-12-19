extends RefCounted
## Original procedural forged-brass, bone-parchment, wax-seal, crimson-silk, and
## amber-resin apothecary header banners for expedition drafts, itinerary handoff,
## sanctuary resupply budgeting, and multi-recipe craft carts (WP-R18-1).
##
## Hard invariants:
## - Non-interactive Controls (MOUSE_FILTER_IGNORE, FOCUS_NONE), default name set in _init().
## - Compact height (40-42px) and strictly < 42 non-antialiased GLES3 primitives per control.
## - Top-level PAL_* palette constants (test_ui_text_colors.py).
## - Shared ui_type_scale.gd font sizes (test_ui_type_scale.py) and centralized font lookup.
## - Pure geometric / ASCII-ratio telemetry (audit_ui_translations.py problems=0).
## - decorative_motion.gd freeze honored (1 dirty redraw on state change, 0 steady-state).

const MOTION := preload("res://scripts/decorative_motion.gd")
const TYPE := preload("res://scripts/ui_type_scale.gd")
const GLOBAL_FONT_PATH := "res://assets/fonts/GlobalTypeface.otf"

# Forged brass, dark slate parchment, bone scroll, crimson silk, amber resin, and sealing wax palette.
const PAL_BACKPLATE := Color(0.067, 0.098, 0.114, 0.96)
const PAL_PARCHMENT := Color(0.118, 0.149, 0.165, 0.96)
const PAL_PARCHMENT_WARM := Color(0.169, 0.145, 0.125, 0.98)
const PAL_PARCHMENT_SCROLL := Color(0.753, 0.678, 0.545, 0.94)
const PAL_PARCHMENT_SELECTED := Color(0.898, 0.808, 0.631, 0.98)
const PAL_BONE := Color(0.835, 0.776, 0.663, 0.96)
const PAL_BONE_DIM := Color(0.518, 0.478, 0.412, 0.88)
const PAL_SLATE_EMPTY := Color(0.086, 0.118, 0.133, 0.94)
const PAL_SLATE_EDGE := Color(0.243, 0.302, 0.333, 0.88)
const PAL_TROUGH := Color(0.094, 0.129, 0.145, 0.96)
const PAL_BRONZE := Color(0.710, 0.576, 0.408, 0.95)
const PAL_BRONZE_DIM := Color(0.424, 0.353, 0.267, 0.82)
const PAL_BRONZE_HAIRLINE := Color(0.710, 0.576, 0.408, 0.42)
const PAL_GOLD := Color(0.863, 0.722, 0.475, 0.98)
const PAL_GOLD_BRIGHT := Color(0.961, 0.859, 0.635, 1.0)
const PAL_GOLD_SOFT := Color(0.761, 0.639, 0.451, 0.62)
const PAL_CRIMSON := Color(0.800, 0.333, 0.314, 0.98)
const PAL_CRIMSON_SOFT := Color(0.800, 0.333, 0.314, 0.52)
const PAL_WAX_RED := Color(0.612, 0.196, 0.200, 0.98)
const PAL_WAX_RIM := Color(0.875, 0.475, 0.431, 0.95)
const PAL_WAX_GOLD := Color(0.757, 0.584, 0.275, 0.98)
const PAL_EMERALD_SEAL := Color(0.329, 0.639, 0.514, 0.96)
const PAL_EMERALD_RIM := Color(0.580, 0.847, 0.722, 0.98)
const PAL_AMBER := Color(0.863, 0.627, 0.235, 0.98)
const PAL_AMBER_HI := Color(0.980, 0.878, 0.620, 1.0)
const PAL_CRUCIBLE_IRON := Color(0.247, 0.325, 0.357, 0.96)
const PAL_IRON_DARK := Color(0.180, 0.212, 0.231, 0.96)
const PAL_IRON_ALERT := Color(0.608, 0.251, 0.227, 0.98)
const PAL_IRON_BAND := Color(0.412, 0.467, 0.498, 0.90)
const PAL_TEXT_IVORY := Color(0.918, 0.855, 0.737, 1.0)
const PAL_TEXT_MUTED := Color(0.584, 0.620, 0.608, 0.92)
const PAL_TEXT_GOLD := Color(0.953, 0.831, 0.580, 1.0)
const PAL_TEXT_ALERT := Color(0.882, 0.486, 0.439, 1.0)


class _MarketChromeBanner extends Control:
	var last_primitive_count: int = 0
	var draw_count: int = 0
	var motion_redraws: int = 0
	var pulse_phase: float = 0.0
	var _anim_clock: float = 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		size_flags_horizontal = Control.SIZE_EXPAND_FILL

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		if not resized.is_connected(queue_redraw):
			resized.connect(queue_redraw)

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

	static func _diamond_points(center: Vector2, radius: float) -> PackedVector2Array:
		return PackedVector2Array([
			center + Vector2(0.0, -radius),
			center + Vector2(radius, 0.0),
			center + Vector2(0.0, radius),
			center + Vector2(-radius, 0.0),
		])

	func _step_motion(delta: float, active: bool, speed: float) -> void:
		if not MOTION.enabled or not active or not visible or not is_visible_in_tree():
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


class DraftParchmentRackBanner extends _MarketChromeBanner:
	const MAX_DRAFTS := 8
	const MAX_STOPS := 6
	const PULSE_SPEED := 2.1

	var saved_count: int = 0
	var selected_index: int = -1
	var selected_stops: int = 0
	var draft_valid: bool = false
	var writable: bool = true
	var has_error: bool = false

	func _init() -> void:
		super._init()
		name = "DraftParchmentRackBanner"
		custom_minimum_size = Vector2(360, 40)

	func sync_rack(
		next_saved: int,
		next_selected_index: int,
		next_selected_stops: int,
		next_valid: bool,
		next_writable: bool = true,
		next_error: bool = false
	) -> void:
		var clamped_saved := clampi(next_saved, 0, MAX_DRAFTS)
		var clamped_sel := next_selected_index if (next_selected_index >= 0 and next_selected_index < clamped_saved) else -1
		var clamped_stops := clampi(next_selected_stops, 0, MAX_STOPS) if clamped_sel >= 0 else 0
		var changed := (
			saved_count != clamped_saved
			or selected_index != clamped_sel
			or selected_stops != clamped_stops
			or draft_valid != next_valid
			or writable != next_writable
			or has_error != next_error
		)
		saved_count = clamped_saved
		selected_index = clamped_sel
		selected_stops = clamped_stops
		draft_valid = next_valid
		writable = next_writable
		has_error = next_error
		if changed or draw_count == 0:
			queue_redraw()

	func _process(delta: float) -> void:
		_step_motion(delta, draft_valid and not has_error and writable, PULSE_SPEED)

	func _draw() -> void:
		draw_count += 1
		var prims := 0
		if size.x < 120.0 or size.y < 24.0:
			last_primitive_count = 0
			return
		var font := _resolve_font()
		var blocked := has_error or not writable
		var pulse := 0.5 + 0.5 * sin(pulse_phase) if MOTION.enabled else 0.5
		var mid_y := size.y * 0.5

		# Forged slate backplate, bronze perimeter, and upper bone hairline.
		draw_rect(Rect2(Vector2.ZERO, size), PAL_BACKPLATE, true)
		var frame_tint := PAL_IRON_ALERT if blocked else (PAL_GOLD if draft_valid else PAL_BRONZE_DIM)
		draw_rect(Rect2(Vector2(0.5, 0.5), size - Vector2.ONE), frame_tint, false, 1.2 if (draft_valid or blocked) else 1.0, false)
		draw_line(Vector2(10.0, 4.0), Vector2(size.x - 10.0, 4.0), PAL_CRIMSON_SOFT if blocked else PAL_BRONZE_HAIRLINE, 1.0, false)
		prims += 3

		# Left carved bone-scroll & wax-seal emblem.
		var scroll_x := 16.0
		draw_rect(Rect2(scroll_x, mid_y - 9.0, 12.0, 18.0), PAL_PARCHMENT_SCROLL if saved_count > 0 else PAL_SLATE_EMPTY, true)
		draw_line(Vector2(scroll_x - 1.0, mid_y - 10.0), Vector2(scroll_x + 13.0, mid_y - 10.0), PAL_BONE if saved_count > 0 else PAL_BONE_DIM, 2.0, false)
		draw_line(Vector2(scroll_x - 1.0, mid_y + 10.0), Vector2(scroll_x + 13.0, mid_y + 10.0), PAL_BONE if saved_count > 0 else PAL_BONE_DIM, 2.0, false)
		draw_circle(Vector2(scroll_x + 6.0, mid_y + 1.0), 3.2, PAL_IRON_ALERT if blocked else (PAL_WAX_RED if saved_count > 0 else PAL_SLATE_EDGE))
		prims += 4

		# Saved draft ratio readout ("saved/8").
		var count_tint := PAL_TEXT_ALERT if blocked else (PAL_TEXT_GOLD if draft_valid else (PAL_TEXT_IVORY if saved_count > 0 else PAL_TEXT_MUTED))
		_draw_centered_text(font, Vector2(52.0, mid_y + 1.0), "%d/%d" % [saved_count, MAX_DRAFTS], TYPE.CONTROL, count_tint)
		prims += 1

		# 8-bay carved bone-scroll parchment library rack.
		var rack_left := 78.0
		var right_zone := clampf(size.x * 0.34, 136.0, 210.0)
		var rack_right := maxf(rack_left + 96.0, size.x - right_zone - 14.0)
		var rack_rect := Rect2(rack_left, mid_y - 11.0, rack_right - rack_left, 22.0)
		draw_rect(rack_rect, PAL_PARCHMENT, true)
		draw_rect(rack_rect, PAL_BRONZE_DIM, false, 1.0, false)
		prims += 2

		var bay_gap := 3.0
		var inner_x := rack_left + 4.0
		var inner_w := maxf(32.0, rack_rect.size.x - 8.0)
		var bay_w := maxf(5.0, (inner_w - bay_gap * float(MAX_DRAFTS - 1)) / float(MAX_DRAFTS))
		for idx in range(MAX_DRAFTS):
			var bx := inner_x + float(idx) * (bay_w + bay_gap)
			var bay_rect := Rect2(bx, mid_y - 8.0, bay_w, 16.0)
			if idx < saved_count:
				var is_sel := idx == selected_index
				var fill := PAL_PARCHMENT_SELECTED if is_sel else PAL_PARCHMENT_SCROLL
				draw_rect(bay_rect, fill, true)
				prims += 1
				if is_sel:
					draw_rect(bay_rect.grow(1.0), PAL_IRON_ALERT if blocked else PAL_GOLD_BRIGHT, false, 1.4, false)
					draw_colored_polygon(_diamond_points(Vector2(bx + bay_w * 0.5, mid_y), 3.1 + (0.4 * pulse if draft_valid and not blocked else 0.0)), PAL_IRON_ALERT if blocked else PAL_WAX_RED)
					prims += 2
				else:
					draw_line(Vector2(bx + 1.5, mid_y), Vector2(bx + bay_w - 1.5, mid_y), PAL_WAX_RED, 1.4, false)
					prims += 1
			else:
				draw_rect(bay_rect, PAL_SLATE_EMPTY, true)
				prims += 1

		# Right section: Selected draft stop pips (0..6) linked by crimson silk thread.
		var stop_left := rack_right + 14.0
		var seal_center := Vector2(size.x - 20.0, mid_y + 1.0)
		var stop_ratio_x := seal_center.x - 32.0
		var stop_right := maxf(stop_left + 44.0, stop_ratio_x - 24.0)
		var rail_y := mid_y + 1.0
		draw_line(Vector2(stop_left, rail_y), Vector2(stop_right, rail_y), PAL_IRON_BAND if blocked else (PAL_CRIMSON if selected_stops > 0 else PAL_SLATE_EDGE), 1.4, false)
		prims += 1

		var step := (stop_right - stop_left) / float(MAX_STOPS - 1)
		for idx in range(MAX_STOPS):
			var px := stop_left + float(idx) * step
			var lit := idx < selected_stops
			if lit:
				draw_colored_polygon(_diamond_points(Vector2(px, rail_y), 4.0), PAL_IRON_ALERT if blocked else (PAL_GOLD_BRIGHT if draft_valid else PAL_AMBER))
			else:
				draw_circle(Vector2(px, rail_y), 2.3, PAL_SLATE_EMPTY)
			prims += 1

		_draw_centered_text(font, Vector2(stop_ratio_x, rail_y), "%d/%d" % [selected_stops, MAX_STOPS], TYPE.CAPTION, count_tint)
		prims += 1

		# Far-right active draft validity wax seal.
		var seal_fill := PAL_IRON_ALERT if blocked else (PAL_EMERALD_SEAL if draft_valid else PAL_SLATE_EMPTY)
		var seal_rim := PAL_TEXT_ALERT if blocked else (PAL_EMERALD_RIM if draft_valid else PAL_SLATE_EDGE)
		draw_circle(seal_center, 9.5, seal_fill)
		draw_arc(seal_center, 9.5, 0.0, TAU, 16, seal_rim, 1.3, false)
		if blocked:
			draw_line(seal_center + Vector2(-4.0, -4.0), seal_center + Vector2(4.0, 4.0), PAL_GOLD_BRIGHT, 1.5, false)
		else:
			draw_colored_polygon(_diamond_points(seal_center, 3.2 if draft_valid else 2.2), PAL_GOLD_BRIGHT if draft_valid else PAL_SLATE_EDGE)
		prims += 3

		last_primitive_count = prims


class HandoffCompassBridgeBanner extends _MarketChromeBanner:
	const MAX_STOPS := 6
	const PULSE_SPEED := 2.3

	var current_count: int = 0
	var incoming_count: int = 0
	var kept_count: int = 0
	var added_count: int = 0
	var dropped_count: int = 0
	var omitted_count: int = 0
	var handoff_ok: bool = false
	var applied: bool = false
	var current_roles: Array[String] = []
	var incoming_roles: Array[String] = []

	func _init() -> void:
		super._init()
		name = "HandoffCompassBridgeBanner"
		custom_minimum_size = Vector2(360, 42)

	func sync_handoff(
		current_stops: Array,
		incoming_stops: Array,
		next_ok: bool,
		next_omitted: int = 0,
		next_applied: bool = false
	) -> void:
		var incoming_set := {}
		for stop in incoming_stops:
			incoming_set[String(stop)] = true
		var current_set := {}
		for stop in current_stops:
			current_set[String(stop)] = true

		var next_cur_roles: Array[String] = []
		var next_kept := 0
		var next_dropped := 0
		for stop in current_stops.slice(0, MAX_STOPS):
			var key := String(stop)
			if incoming_set.has(key):
				next_cur_roles.append("kept")
				next_kept += 1
			else:
				next_cur_roles.append("dropped")
				next_dropped += 1

		var next_inc_roles: Array[String] = []
		var next_added := 0
		for stop in incoming_stops.slice(0, MAX_STOPS):
			var key := String(stop)
			if current_set.has(key):
				next_inc_roles.append("kept")
			else:
				next_inc_roles.append("added")
				next_added += 1

		var next_cur_count := mini(current_stops.size(), MAX_STOPS)
		var next_inc_count := mini(incoming_stops.size(), MAX_STOPS)
		var clamped_omitted := maxi(0, next_omitted)
		var changed := (
			current_count != next_cur_count
			or incoming_count != next_inc_count
			or kept_count != next_kept
			or added_count != next_added
			or dropped_count != next_dropped
			or omitted_count != clamped_omitted
			or handoff_ok != next_ok
			or applied != next_applied
			or current_roles != next_cur_roles
			or incoming_roles != next_inc_roles
		)
		current_count = next_cur_count
		incoming_count = next_inc_count
		kept_count = next_kept
		added_count = next_added
		dropped_count = next_dropped
		omitted_count = clamped_omitted
		handoff_ok = next_ok
		applied = next_applied
		current_roles = next_cur_roles
		incoming_roles = next_inc_roles
		if changed or draw_count == 0:
			queue_redraw()

	func _process(delta: float) -> void:
		_step_motion(delta, handoff_ok and not applied, PULSE_SPEED)

	func _draw() -> void:
		draw_count += 1
		var prims := 0
		if size.x < 140.0 or size.y < 24.0:
			last_primitive_count = 0
			return
		var font := _resolve_font()
		var pulse := 0.5 + 0.5 * sin(pulse_phase) if MOTION.enabled else 0.5
		var mid_y := size.y * 0.5

		# Forged bronze & slate backplate.
		draw_rect(Rect2(Vector2.ZERO, size), PAL_BACKPLATE, true)
		var frame_tint := PAL_EMERALD_RIM if applied else (PAL_GOLD if handoff_ok else PAL_IRON_ALERT)
		draw_rect(Rect2(Vector2(0.5, 0.5), size - Vector2.ONE), frame_tint, false, 1.2, false)
		prims += 2

		# Left forged brass surveyor divider compass glyph.
		var pivot := Vector2(22.0, mid_y - 9.0)
		var leg_tint := PAL_GOLD_BRIGHT if (handoff_ok or applied) else PAL_IRON_BAND
		draw_circle(pivot, 3.0, leg_tint)
		draw_line(pivot + Vector2(-1.0, 2.5), Vector2(13.0, mid_y + 11.0), leg_tint, 1.6, false)
		draw_line(pivot + Vector2(1.0, 2.5), Vector2(31.0, mid_y + 11.0), leg_tint, 1.6, false)
		draw_arc(pivot, 13.0, PI * 0.30, PI * 0.70, 8, PAL_CRIMSON if handoff_ok else PAL_BRONZE_DIM, 1.2, false)
		prims += 4

		# Route count transition ("cur>inc").
		var flow_tint := PAL_EMERALD_RIM if applied else (PAL_TEXT_GOLD if handoff_ok else PAL_TEXT_ALERT)
		_draw_centered_text(font, Vector2(56.0, mid_y + 1.0), "%d>%d" % [current_count, incoming_count], TYPE.CONTROL, flow_tint)
		prims += 1

		# Left active itinerary stop rail, center crimson-silk bridge, right incoming stop rail.
		var left_start := 84.0
		var seal_center := Vector2(size.x - 20.0, mid_y)
		var diff_center_x := seal_center.x - 54.0
		var right_end := maxf(left_start + 120.0, diff_center_x - 42.0)
		var span := right_end - left_start
		var bridge_w := clampf(span * 0.24, 34.0, 74.0)
		var rail_w := maxf(36.0, (span - bridge_w) * 0.5)
		var left_end := left_start + rail_w
		var right_start := left_end + bridge_w

		# Active itinerary rail (left): kept in gold, dropped in fractured crimson-iron.
		draw_line(Vector2(left_start, mid_y), Vector2(left_end, mid_y), PAL_BRONZE_DIM, 1.4, false)
		prims += 1
		var left_slots := maxi(current_count, 1)
		for idx in range(left_slots):
			var t := 0.5 if left_slots == 1 else float(idx) / float(left_slots - 1)
			var pos := Vector2(lerpf(left_start + 4.0, left_end - 4.0, t), mid_y)
			if idx < current_roles.size():
				var role := current_roles[idx]
				if role == "kept":
					draw_circle(pos, 4.0, PAL_GOLD)
				else:
					draw_circle(pos, 3.6, PAL_IRON_ALERT)
			else:
				draw_circle(pos, 2.5, PAL_SLATE_EMPTY)
			prims += 1

		# Crimson silk route-link bridge (or dark iron lock crossbar when blocked).
		var bridge_mid_x := (left_end + right_start) * 0.5
		if handoff_ok or applied:
			var arch_h := 9.0 + (1.2 * pulse if not applied else 0.0)
			var pts := PackedVector2Array([
				Vector2(left_end, mid_y),
				Vector2(lerpf(left_end, bridge_mid_x, 0.5), mid_y - arch_h * 0.72),
				Vector2(bridge_mid_x, mid_y - arch_h),
				Vector2(lerpf(bridge_mid_x, right_start, 0.5), mid_y - arch_h * 0.72),
				Vector2(right_start, mid_y),
			])
			draw_polyline(pts, PAL_EMERALD_RIM if applied else PAL_CRIMSON, 1.8, false)
			draw_line(Vector2(bridge_mid_x - 5.0, mid_y + 4.0), Vector2(bridge_mid_x + 5.0, mid_y + 4.0), PAL_GOLD_SOFT, 1.2, false)
			draw_colored_polygon(_diamond_points(Vector2(bridge_mid_x, mid_y - arch_h), 3.0), PAL_EMERALD_RIM if applied else PAL_GOLD_BRIGHT)
			prims += 3
		else:
			draw_line(Vector2(left_end + 3.0, mid_y), Vector2(right_start - 3.0, mid_y), PAL_IRON_BAND, 2.0, false)
			draw_rect(Rect2(bridge_mid_x - 5.0, mid_y - 5.0, 10.0, 10.0), PAL_IRON_ALERT, true)
			prims += 2

		# Incoming handoff rail (right): kept in gold, added in crimson-gold diamond.
		draw_line(Vector2(right_start, mid_y), Vector2(right_end, mid_y), PAL_GOLD_SOFT if handoff_ok else PAL_SLATE_EDGE, 1.4, false)
		prims += 1
		var right_slots := maxi(incoming_count, 1)
		for idx in range(right_slots):
			var t := 0.5 if right_slots == 1 else float(idx) / float(right_slots - 1)
			var pos := Vector2(lerpf(right_start + 4.0, right_end - 4.0, t), mid_y)
			if idx < incoming_roles.size():
				var role := incoming_roles[idx]
				if role == "added":
					draw_colored_polygon(_diamond_points(pos, 4.4), PAL_CRIMSON if not applied else PAL_EMERALD_RIM)
				else:
					draw_circle(pos, 4.0, PAL_GOLD_BRIGHT if applied else PAL_GOLD)
			else:
				draw_circle(pos, 2.5, PAL_SLATE_EMPTY)
			prims += 1

		# Pure ASCII arithmetic diff summary ("+added =kept -dropped").
		var diff_text := "+%d =%d -%d" % [added_count, kept_count, dropped_count]
		_draw_centered_text(font, Vector2(diff_center_x, mid_y + 1.0), diff_text, TYPE.CAPTION, PAL_TEXT_IVORY if (handoff_ok or applied) else PAL_TEXT_MUTED)
		prims += 1

		# Far-right status compass seal.
		var seal_fill := PAL_EMERALD_SEAL if applied else (PAL_WAX_GOLD if handoff_ok else PAL_IRON_ALERT)
		var seal_rim := PAL_EMERALD_RIM if applied else (PAL_GOLD_BRIGHT if handoff_ok else PAL_TEXT_ALERT)
		draw_circle(seal_center, 9.5, seal_fill)
		draw_arc(seal_center, 9.5, 0.0, TAU, 16, seal_rim, 1.3, false)
		if handoff_ok or applied:
			draw_colored_polygon(_diamond_points(seal_center, 3.3), PAL_GOLD_BRIGHT)
		else:
			draw_line(seal_center + Vector2(-4.0, -4.0), seal_center + Vector2(4.0, 4.0), PAL_GOLD_BRIGHT, 1.5, false)
		prims += 3

		last_primitive_count = prims


class ResupplyScaleLedgerBanner extends _MarketChromeBanner:
	const MAX_PIPS := 8
	const PULSE_SPEED := 2.0

	var wallet_resin: int = 0
	var planned_cost: int = 0
	var quoted_cost: int = 0
	var requested_units: int = 0
	var fulfilled_units: int = 0
	var full_affordable: bool = false
	var quote_ok: bool = false
	var memory_enabled: bool = false
	var has_saved_plan: bool = false
	var seal_state: String = "none"

	func _init() -> void:
		super._init()
		name = "ResupplyScaleLedgerBanner"
		custom_minimum_size = Vector2(360, 42)

	func sync_ledger(
		next_wallet_resin: int,
		next_planned_cost: int,
		next_quoted_cost: int,
		next_requested: int,
		next_fulfilled: int,
		next_full_affordable: bool,
		next_quote_ok: bool,
		next_memory_enabled: bool,
		next_has_saved: bool,
		next_seal_state: String = "ready"
	) -> void:
		var w := maxi(0, next_wallet_resin)
		var p := maxi(0, next_planned_cost)
		var q := maxi(0, next_quoted_cost)
		var req := maxi(0, next_requested)
		var ful := clampi(next_fulfilled, 0, req) if req > 0 else 0
		var norm_seal := next_seal_state if next_seal_state in ["none", "ready", "saved", "loaded", "error"] else "ready"
		var changed := (
			wallet_resin != w
			or planned_cost != p
			or quoted_cost != q
			or requested_units != req
			or fulfilled_units != ful
			or full_affordable != next_full_affordable
			or quote_ok != next_quote_ok
			or memory_enabled != next_memory_enabled
			or has_saved_plan != next_has_saved
			or seal_state != norm_seal
		)
		wallet_resin = w
		planned_cost = p
		quoted_cost = q
		requested_units = req
		fulfilled_units = ful
		full_affordable = next_full_affordable
		quote_ok = next_quote_ok
		memory_enabled = next_memory_enabled
		has_saved_plan = next_has_saved
		seal_state = norm_seal
		if changed or draw_count == 0:
			queue_redraw()

	func _process(delta: float) -> void:
		_step_motion(delta, quote_ok and requested_units > 0, PULSE_SPEED)

	func _draw() -> void:
		draw_count += 1
		var prims := 0
		if size.x < 160.0 or size.y < 24.0:
			last_primitive_count = 0
			return
		var font := _resolve_font()
		var pulse := 0.5 + 0.5 * sin(pulse_phase) if MOTION.enabled else 0.5
		var mid_y := size.y * 0.5
		var shortage := requested_units > 0 and (not full_affordable or fulfilled_units < requested_units)
		var over_budget := planned_cost > wallet_resin

		# Apothecary ledger backplate and brass rim.
		draw_rect(Rect2(Vector2.ZERO, size), PAL_BACKPLATE, true)
		var frame_tint := PAL_IRON_ALERT if (requested_units > 0 and not quote_ok) else (PAL_AMBER if shortage else (PAL_GOLD if quote_ok else PAL_BRONZE_DIM))
		draw_rect(Rect2(Vector2(0.5, 0.5), size - Vector2.ONE), frame_tint, false, 1.2 if requested_units > 0 else 1.0, false)
		prims += 2

		# Left sanctuary apothecary twin-pan brass balance scale.
		var fulcrum_x := 28.0
		var base_y := mid_y + 13.0
		var top_y := mid_y - 11.0
		draw_line(Vector2(fulcrum_x - 10.0, base_y), Vector2(fulcrum_x + 10.0, base_y), PAL_BRONZE, 2.0, false)
		draw_line(Vector2(fulcrum_x, base_y), Vector2(fulcrum_x, top_y), PAL_BRONZE, 1.6, false)
		draw_circle(Vector2(fulcrum_x, top_y), 2.6, PAL_GOLD_BRIGHT if quote_ok else PAL_BRONZE)
		var tilt := 0.0
		if requested_units > 0:
			if over_budget or not quote_ok:
				tilt = 4.2
			elif shortage:
				tilt = 2.0
			else:
				tilt = -1.2 + (0.5 * (pulse - 0.5) if MOTION.enabled else 0.0)
		var left_tip := Vector2(fulcrum_x - 15.0, top_y + 3.0 - tilt)
		var right_tip := Vector2(fulcrum_x + 15.0, top_y + 3.0 + tilt)
		draw_line(left_tip, right_tip, PAL_GOLD if quote_ok else PAL_BRONZE, 1.8, false)
		draw_line(left_tip, left_tip + Vector2(0.0, 9.0), PAL_BRONZE_HAIRLINE, 1.0, false)
		draw_line(right_tip, right_tip + Vector2(0.0, 9.0), PAL_BRONZE_HAIRLINE, 1.0, false)
		draw_line(left_tip + Vector2(-5.5, 9.0), left_tip + Vector2(5.5, 9.0), PAL_AMBER_HI if wallet_resin > 0 else PAL_SLATE_EDGE, 2.2, false)
		draw_line(right_tip + Vector2(-5.5, 9.0), right_tip + Vector2(5.5, 9.0), PAL_CRIMSON if (over_budget or not quote_ok and requested_units > 0) else PAL_AMBER, 2.2, false)
		prims += 8

		# Center-left amber-resin budget bar (planned basket cost vs current resin stock).
		var bar_left := 58.0
		var seal_center := Vector2(size.x - 20.0, mid_y)
		var qty_text_x := seal_center.x - 36.0
		var pip_right := qty_text_x - 24.0
		var pip_w := clampf(size.x * 0.22, 76.0, 128.0)
		var pip_left := maxf(bar_left + 126.0, pip_right - pip_w)
		var resin_text_x := pip_left - 44.0
		var bar_right := maxf(bar_left + 54.0, resin_text_x - 38.0)
		var bar_rect := Rect2(bar_left, mid_y - 6.0, bar_right - bar_left, 12.0)

		draw_rect(bar_rect, PAL_TROUGH, true)
		draw_rect(bar_rect, PAL_IRON_ALERT if over_budget else PAL_BRONZE_DIM, false, 1.0, false)
		prims += 2
		var ratio := 0.0
		if planned_cost > 0:
			ratio = 1.0 if wallet_resin <= 0 else clampf(float(planned_cost) / float(wallet_resin), 0.0, 1.0)
		if ratio > 0.0:
			var fill_w := maxf(3.0, (bar_rect.size.x - 4.0) * ratio)
			var fill_tint := PAL_CRIMSON if over_budget else (PAL_AMBER if shortage else PAL_AMBER_HI)
			draw_rect(Rect2(bar_rect.position + Vector2(2.0, 2.0), Vector2(fill_w, bar_rect.size.y - 4.0)), fill_tint, true)
			prims += 1
		if over_budget:
			draw_rect(Rect2(bar_rect.end.x - 5.0, bar_rect.position.y + 1.0, 4.0, bar_rect.size.y - 2.0), PAL_IRON_ALERT, true)
			prims += 1

		var resin_tint := PAL_TEXT_ALERT if over_budget else (PAL_TEXT_GOLD if planned_cost > 0 else PAL_TEXT_MUTED)
		_draw_centered_text(font, Vector2(resin_text_x, mid_y + 1.0), "%d/%d" % [planned_cost, wallet_resin], TYPE.CAPTION, resin_tint)
		prims += 1

		# Center-right item quantity pips (fulfilled vs requested, capped to 8 pips).
		draw_line(Vector2(pip_left, mid_y), Vector2(pip_right, mid_y), PAL_BRONZE_HAIRLINE, 1.2, false)
		prims += 1
		var pip_count := clampi(requested_units if requested_units > 0 else 4, 1, MAX_PIPS)
		var lit_pips := 0
		if requested_units > 0:
			lit_pips = fulfilled_units if requested_units <= MAX_PIPS else int(round(float(fulfilled_units) / float(requested_units) * float(pip_count)))
			if fulfilled_units > 0:
				lit_pips = maxi(1, lit_pips)
		var pip_step := 0.0 if pip_count <= 1 else (pip_right - pip_left - 8.0) / float(pip_count - 1)
		for idx in range(pip_count):
			var px := (pip_left + pip_right) * 0.5 if pip_count == 1 else (pip_left + 4.0 + float(idx) * pip_step)
			if requested_units == 0:
				draw_circle(Vector2(px, mid_y), 2.3, PAL_SLATE_EMPTY)
			elif idx < lit_pips:
				draw_colored_polygon(_diamond_points(Vector2(px, mid_y), 3.9), PAL_AMBER_HI if full_affordable else PAL_AMBER)
			else:
				draw_circle(Vector2(px, mid_y), 3.2, PAL_IRON_ALERT)
			prims += 1

		var qty_tint := PAL_TEXT_GOLD if (requested_units > 0 and full_affordable) else (PAL_TEXT_ALERT if (requested_units > 0 and fulfilled_units == 0) else PAL_TEXT_IVORY)
		_draw_centered_text(font, Vector2(qty_text_x, mid_y + 1.0), "%d/%d" % [fulfilled_units, requested_units], TYPE.CAPTION, qty_tint)
		prims += 1

		# Far-right saved-plan wax seal status badge.
		var seal_fill := PAL_SLATE_EMPTY
		var seal_rim := PAL_SLATE_EDGE
		var seal_core := PAL_SLATE_EDGE
		if seal_state == "error":
			seal_fill = PAL_IRON_ALERT
			seal_rim = PAL_TEXT_ALERT
			seal_core = PAL_GOLD_BRIGHT
		elif seal_state == "saved" or seal_state == "loaded":
			seal_fill = PAL_WAX_RED
			seal_rim = PAL_GOLD_BRIGHT
			seal_core = PAL_GOLD_BRIGHT
		elif memory_enabled and has_saved_plan:
			seal_fill = PAL_WAX_GOLD
			seal_rim = PAL_GOLD
			seal_core = PAL_GOLD_BRIGHT
		elif memory_enabled:
			seal_fill = PAL_PARCHMENT_WARM
			seal_rim = PAL_BRONZE
			seal_core = PAL_BRONZE
		draw_circle(seal_center, 9.5, seal_fill)
		draw_arc(seal_center, 9.5, 0.0, TAU, 16, seal_rim, 1.3, false)
		if seal_state == "error":
			draw_line(seal_center + Vector2(-4.0, -4.0), seal_center + Vector2(4.0, 4.0), seal_core, 1.5, false)
		else:
			draw_colored_polygon(_diamond_points(seal_center, 3.2 if (has_saved_plan or seal_state in ["saved", "loaded"]) else 2.2), seal_core)
		prims += 3

		last_primitive_count = prims


class CraftCartCrucibleBanner extends _MarketChromeBanner:
	const MAX_BATCH := 8
	const PULSE_SPEED := 2.4

	var selected_count: int = 0
	var available_count: int = 0
	var resin_required: int = 0
	var resin_owned: int = 0
	var material_required: int = 0
	var material_missing: int = 0
	var pattern_missing: int = 0
	var affordable: bool = false
	var staged: bool = false

	func _init() -> void:
		super._init()
		name = "CraftCartCrucibleBanner"
		custom_minimum_size = Vector2(360, 40)

	func sync_crucible(
		next_selected: int,
		next_available: int,
		next_resin_req: int,
		next_resin_owned: int,
		next_mat_req: int,
		next_mat_missing: int,
		next_pattern_missing: int,
		next_affordable: bool,
		next_staged: bool
	) -> void:
		var sel := clampi(next_selected, 0, MAX_BATCH)
		var avail := maxi(0, next_available)
		var r_req := maxi(0, next_resin_req)
		var r_own := maxi(0, next_resin_owned)
		var m_req := maxi(0, next_mat_req)
		var m_mis := maxi(0, next_mat_missing)
		var p_mis := maxi(0, next_pattern_missing)
		var next_stg := next_staged and next_affordable and sel > 0
		var changed := (
			selected_count != sel
			or available_count != avail
			or resin_required != r_req
			or resin_owned != r_own
			or material_required != m_req
			or material_missing != m_mis
			or pattern_missing != p_mis
			or affordable != next_affordable
			or staged != next_stg
		)
		selected_count = sel
		available_count = avail
		resin_required = r_req
		resin_owned = r_own
		material_required = m_req
		material_missing = m_mis
		pattern_missing = p_mis
		affordable = next_affordable
		staged = next_stg
		if changed or draw_count == 0:
			queue_redraw()

	func _process(delta: float) -> void:
		_step_motion(delta, selected_count > 0 and affordable, PULSE_SPEED)

	func _draw() -> void:
		draw_count += 1
		var prims := 0
		if size.x < 160.0 or size.y < 24.0:
			last_primitive_count = 0
			return
		var font := _resolve_font()
		var pulse := 0.5 + 0.5 * sin(pulse_phase) if MOTION.enabled else 0.5
		var mid_y := size.y * 0.5
		var has_sel := selected_count > 0
		var blocked := has_sel and not affordable
		var resin_short := resin_required > resin_owned
		var mat_short := material_missing > 0 or pattern_missing > 0

		# Crucible manifold backplate and brass border.
		draw_rect(Rect2(Vector2.ZERO, size), PAL_BACKPLATE, true)
		var frame_tint := PAL_GOLD_BRIGHT if staged else (PAL_EMERALD_RIM if affordable else (PAL_IRON_ALERT if blocked else PAL_BRONZE_DIM))
		draw_rect(Rect2(Vector2(0.5, 0.5), size - Vector2.ONE), frame_tint, false, 1.3 if (staged or blocked) else 1.0, false)
		prims += 2

		# Left alchemical brass crucible emblem.
		var cx := 23.0
		var vessel := PackedVector2Array([
			Vector2(cx - 10.0, mid_y - 4.0),
			Vector2(cx + 10.0, mid_y - 4.0),
			Vector2(cx + 6.5, mid_y + 11.0),
			Vector2(cx - 6.5, mid_y + 11.0),
		])
		draw_colored_polygon(vessel, PAL_CRUCIBLE_IRON)
		draw_line(Vector2(cx - 11.0, mid_y - 4.0), Vector2(cx + 11.0, mid_y - 4.0), PAL_GOLD_BRIGHT if staged else PAL_BRONZE, 2.0, false)
		var molten_tint := PAL_GOLD_BRIGHT if staged else (PAL_AMBER_HI if affordable else (PAL_IRON_ALERT if blocked else PAL_SLATE_EDGE))
		draw_line(Vector2(cx - 7.0, mid_y - 1.5), Vector2(cx + 7.0, mid_y - 1.5), molten_tint, 2.4, false)
		if has_sel:
			var spark_y := mid_y - 9.0 - (1.4 * pulse if affordable else 0.0)
			draw_colored_polygon(_diamond_points(Vector2(cx, spark_y), 3.0 if staged else 2.5), molten_tint)
			prims += 1
		prims += 3

		# Selected vs available recipe switch counter ("sel/avail").
		var count_tint := PAL_TEXT_GOLD if (staged or affordable) else (PAL_TEXT_ALERT if blocked else PAL_TEXT_IVORY)
		_draw_centered_text(font, Vector2(58.0, mid_y + 1.0), "%d/%d" % [selected_count, available_count], TYPE.CONTROL, count_tint)
		prims += 1

		# 8-slot batch-order tally strip.
		var strip_left := 84.0
		var seal_center := Vector2(size.x - 20.0, mid_y)
		var mat_text_x := seal_center.x - 42.0
		var resin_text_x := mat_text_x - 58.0
		var meter_w := clampf(size.x * 0.17, 62.0, 118.0)
		var meter_right := resin_text_x - 36.0
		var meter_left := maxf(strip_left + 108.0, meter_right - meter_w)
		var strip_right := meter_left - 12.0
		var strip_rect := Rect2(strip_left, mid_y - 9.0, maxf(64.0, strip_right - strip_left), 18.0)

		draw_rect(strip_rect, PAL_TROUGH, true)
		draw_rect(strip_rect, PAL_GOLD if staged else PAL_BRONZE_DIM, false, 1.0, false)
		prims += 2

		var cell_gap := 2.0
		var inner_x := strip_rect.position.x + 3.0
		var inner_w := maxf(32.0, strip_rect.size.x - 6.0)
		var cell_w := maxf(4.0, (inner_w - cell_gap * float(MAX_BATCH - 1)) / float(MAX_BATCH))
		for idx in range(MAX_BATCH):
			var cell_x := inner_x + float(idx) * (cell_w + cell_gap)
			var cell_rect := Rect2(cell_x, mid_y - 6.0, cell_w, 12.0)
			if idx < selected_count:
				var cell_fill := PAL_GOLD_BRIGHT if staged else (PAL_AMBER if affordable else PAL_CRIMSON)
				draw_rect(cell_rect, cell_fill, true)
			else:
				draw_rect(cell_rect, PAL_SLATE_EMPTY, true)
			prims += 1
		if has_sel:
			var lit_end := inner_x + float(selected_count) * cell_w + float(maxi(0, selected_count - 1)) * cell_gap
			draw_line(Vector2(inner_x, mid_y - 6.0), Vector2(lit_end, mid_y - 6.0), PAL_GOLD_BRIGHT if affordable else PAL_TEXT_ALERT, 1.3, false)
			prims += 1

		# Net resin expenditure bar.
		var meter_rect := Rect2(meter_left, mid_y - 6.0, maxf(36.0, meter_right - meter_left), 12.0)
		draw_rect(meter_rect, PAL_TROUGH, true)
		draw_rect(meter_rect, PAL_IRON_ALERT if resin_short else PAL_BRONZE_DIM, false, 1.0, false)
		prims += 2
		if resin_required > 0:
			var r_ratio := 1.0 if resin_owned <= 0 else clampf(float(resin_required) / float(resin_owned), 0.0, 1.0)
			var r_w := maxf(3.0, (meter_rect.size.x - 4.0) * r_ratio)
			draw_rect(Rect2(meter_rect.position + Vector2(2.0, 2.0), Vector2(r_w, meter_rect.size.y - 4.0)), PAL_CRIMSON if resin_short else PAL_AMBER, true)
			prims += 1
		if resin_short or mat_short:
			draw_rect(Rect2(meter_rect.end.x - 5.0, meter_rect.position.y + 1.0, 4.0, meter_rect.size.y - 2.0), PAL_IRON_ALERT, true)
			prims += 1

		# Pure ASCII resin & material expenditure counters.
		_draw_centered_text(font, Vector2(resin_text_x, mid_y + 1.0), "%d/%d" % [resin_required, resin_owned], TYPE.CAPTION, PAL_TEXT_ALERT if resin_short else (PAL_TEXT_GOLD if has_sel else PAL_TEXT_MUTED))
		var mat_text := "M%d-%d" % [material_required, material_missing] if material_missing > 0 else "M%d" % material_required
		_draw_centered_text(font, Vector2(mat_text_x, mid_y + 1.0), mat_text, TYPE.CAPTION, PAL_TEXT_ALERT if mat_short else (PAL_TEXT_IVORY if has_sel else PAL_TEXT_MUTED))
		prims += 2

		# Far-right affordability / staged confirmation crucible seal.
		var seal_fill := PAL_WAX_GOLD if staged else (PAL_EMERALD_SEAL if affordable else (PAL_IRON_ALERT if blocked else PAL_SLATE_EMPTY))
		var seal_rim := PAL_GOLD_BRIGHT if staged else (PAL_EMERALD_RIM if affordable else (PAL_TEXT_ALERT if blocked else PAL_SLATE_EDGE))
		draw_circle(seal_center, 9.5, seal_fill)
		draw_arc(seal_center, 9.5, 0.0, TAU, 16, seal_rim, 1.3, false)
		if blocked:
			draw_line(seal_center + Vector2(-4.0, -4.0), seal_center + Vector2(4.0, 4.0), PAL_GOLD_BRIGHT, 1.5, false)
		else:
			draw_colored_polygon(_diamond_points(seal_center, 3.6 if staged else (3.1 if affordable else 2.1)), PAL_GOLD_BRIGHT if (staged or affordable) else PAL_SLATE_EDGE)
		prims += 3

		last_primitive_count = prims
