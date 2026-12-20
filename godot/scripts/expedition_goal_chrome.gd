extends RefCounted
## Original procedural cartographic and brass-instrument header banners for
## the six-stop expedition itinerary planner, the goal-tracking astrolabe desk,
## and the surveyed atlas directory dialog.
## All geometry uses GLES3-safe non-antialiased primitives (< 55 per control),
## top-level PAL_* color constants, shared ui_type_scale sizes, and
## decorative_motion gating.

const MOTION := preload("res://scripts/decorative_motion.gd")
const TYPE := preload("res://scripts/ui_type_scale.gd")
const GLOBAL_FONT_PATH := "res://assets/fonts/GlobalTypeface.otf"
const DESK_ART_PATH := "res://scripts/ui_sanctum_desk_art.gd"

# Forged brass, obsidian slate, crimson silk, and sealing wax palette.
const PAL_BACKPLATE := Color(0.067, 0.098, 0.114, 0.96)
const PAL_PARCHMENT := Color(0.114, 0.145, 0.161, 0.96)
const PAL_PARCHMENT_ACTIVE := Color(0.165, 0.122, 0.133, 0.98)
const PAL_OBSIDIAN_SOCKET := Color(0.055, 0.075, 0.090, 0.96)
const PAL_SLATE_EDGE := Color(0.220, 0.275, 0.302, 0.86)
const PAL_BRONZE := Color(0.698, 0.569, 0.408, 0.95)
const PAL_BRONZE_DIM := Color(0.412, 0.341, 0.259, 0.82)
const PAL_BRONZE_HAIRLINE := Color(0.698, 0.569, 0.408, 0.42)
const PAL_GOLD := Color(0.847, 0.706, 0.471, 0.98)
const PAL_GOLD_SOFT := Color(0.737, 0.627, 0.478, 0.62)
const PAL_COMPLETE_GLINT := Color(0.953, 0.843, 0.620, 1.0)
const PAL_CRIMSON := Color(0.784, 0.329, 0.314, 0.96)
const PAL_CRIMSON_SOFT := Color(0.784, 0.329, 0.314, 0.52)
const PAL_WAX_RED := Color(0.588, 0.188, 0.196, 0.98)
const PAL_WAX_AURIC := Color(0.667, 0.486, 0.212, 0.98)
const PAL_WAX_BRONZE := Color(0.506, 0.357, 0.204, 0.96)
const PAL_WAX_RIM := Color(0.855, 0.467, 0.427, 0.95)
const PAL_TARNISHED := Color(0.490, 0.467, 0.416, 0.92)
const PAL_TARNISHED_DIM := Color(0.353, 0.337, 0.306, 0.80)
const PAL_IVORY := Color(0.910, 0.843, 0.722, 1.0)
const PAL_IVORY_MUTED := Color(0.569, 0.600, 0.588, 0.90)
const PAL_TEXT_GOLD := Color(0.941, 0.816, 0.569, 1.0)
const PAL_SOCKET_NUMERAL := Color(0.369, 0.424, 0.443, 0.88)
const PAL_ART_WHITE := Color(1.0, 1.0, 1.0, 1.0)
const PAL_ART_NORMAL := Color(0.950, 0.910, 0.850, 0.96)
const PAL_ART_MUTED := Color(0.550, 0.580, 0.600, 0.46)
const PAL_ART_ITINERARY := Color(0.960, 0.910, 0.840, 0.78)
const PAL_ART_ASTROLABE := Color(0.960, 0.900, 0.820, 0.92)
const PAL_ART_ASTROLABE_DIM := Color(0.680, 0.690, 0.720, 0.68)

const ROMAN_SIX: Array[String] = ["I", "II", "III", "IV", "V", "VI"]
const ATLAS_KINDS: Array[String] = ["all", "room", "gate", "shortcut", "hazard", "pin", "clue", "exit"]


class _InstrumentBanner extends Control:
	static var _desk_art_present: int = -1
	var last_primitive_count: int = 0
	var motion_redraws: int = 0
	var pulse_phase: float = 0.0
	var used_hand_drawn_art: bool = false
	var _anim_clock: float = 0.0

	func _load_desk_art() -> Variant:
		if _desk_art_present == -1:
			_desk_art_present = 1 if ResourceLoader.exists(DESK_ART_PATH) else 0
		if _desk_art_present == 0:
			return null
		return load(DESK_ART_PATH)

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		resized.connect(queue_redraw)

	func _resolve_font() -> Font:
		var font: Font = get_theme_default_font()
		if font != null:
			return font
		if ResourceLoader.exists(GLOBAL_FONT_PATH):
			return load(GLOBAL_FONT_PATH) as Font
		return null

	func _draw_centered_text(font: Font, center: Vector2, text: String, font_size: int, tint: Color) -> int:
		if font == null or text.is_empty():
			return 0
		var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		var ascent := font.get_ascent(font_size)
		var descent := font.get_descent(font_size)
		var baseline_y := center.y + (ascent - descent) * 0.5
		draw_string(font, Vector2(center.x - text_size.x * 0.5, baseline_y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, tint)
		return 1

	static func _diamond_points(center: Vector2, radius: float) -> PackedVector2Array:
		return PackedVector2Array([
			center + Vector2(0.0, -radius),
			center + Vector2(radius, 0.0),
			center + Vector2(0.0, radius),
			center + Vector2(-radius, 0.0),
		])

	static func _triangle_points(center: Vector2, radius: float) -> PackedVector2Array:
		return PackedVector2Array([
			center + Vector2(0.0, -radius),
			center + Vector2(radius * 0.95, radius * 0.78),
			center + Vector2(-radius * 0.95, radius * 0.78),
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


class ItineraryChainBanner extends _InstrumentBanner:
	const PULSE_SPEED := 2.4
	var stops: Array[String] = []
	var done_keys: Array[String] = []
	var deferred_keys: Array[String] = []
	var selected_key: String = ""
	var active_run: bool = false
	var run_state: String = "empty"
	var current_index: int = -1
	var slot_states: Array[String] = ["empty", "empty", "empty", "empty", "empty", "empty"]

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(460, 44)

	func sync_itinerary(plan_state: Dictionary, highlighted_key: String = "") -> void:
		stops.clear()
		done_keys.clear()
		deferred_keys.clear()
		var raw_stops: Variant = plan_state.get("stops", [])
		if raw_stops is Array:
			for entry in raw_stops:
				if stops.size() >= 6:
					break
				var key := String(entry)
				if not key.is_empty():
					stops.append(key)
		var raw_done: Variant = plan_state.get("done", [])
		if raw_done is Array:
			for entry in raw_done:
				var key := String(entry)
				if stops.has(key) and not done_keys.has(key):
					done_keys.append(key)
		var raw_deferred: Variant = plan_state.get("deferred", [])
		if raw_deferred is Array:
			for entry in raw_deferred:
				var key := String(entry)
				if stops.has(key) and not done_keys.has(key) and not deferred_keys.has(key):
					deferred_keys.append(key)
		active_run = bool(plan_state.get("active", false)) and not stops.is_empty()
		selected_key = highlighted_key if stops.has(highlighted_key) else ""

		current_index = -1
		for idx in range(stops.size()):
			var key := stops[idx]
			if not done_keys.has(key) and not deferred_keys.has(key):
				current_index = idx
				break

		slot_states = ["empty", "empty", "empty", "empty", "empty", "empty"]
		for idx in range(stops.size()):
			var key := stops[idx]
			if done_keys.has(key):
				slot_states[idx] = "done"
			elif deferred_keys.has(key):
				slot_states[idx] = "deferred"
			elif idx == current_index:
				slot_states[idx] = "current"
			else:
				slot_states[idx] = "pending"

		if stops.is_empty():
			run_state = "empty"
		elif done_keys.size() >= stops.size():
			run_state = "completed"
		elif active_run:
			run_state = "running"
		else:
			run_state = "paused"
		queue_redraw()

	func slot_state(index: int) -> String:
		if index < 0 or index >= slot_states.size():
			return "empty"
		return slot_states[index]

	func _process(delta: float) -> void:
		_step_motion(delta, active_run or run_state == "completed", PULSE_SPEED)

	func _draw() -> void:
		var prims := 0
		if size.x < 120.0 or size.y < 24.0:
			last_primitive_count = 0
			used_hand_drawn_art = false
			return
		var font := _resolve_font()
		var pulse := 0.5 + 0.5 * sin(pulse_phase) if MOTION.enabled else 0.5
		var mid_y := size.y * 0.5
		var art: Variant = _load_desk_art()
		var exp_sheet: Texture2D = art.expedition_astrolabe_sheet() as Texture2D if art != null else null
		used_hand_drawn_art = exp_sheet != null

		# Forged obsidian-slate tray and bronze bezel.
		draw_rect(Rect2(Vector2.ZERO, size), PAL_BACKPLATE, true)
		var frame_tint := PAL_GOLD if run_state == "completed" else (PAL_CRIMSON if run_state == "running" else PAL_BRONZE_DIM)
		draw_rect(Rect2(Vector2(0.5, 0.5), size - Vector2.ONE), frame_tint, false, 1.2 if run_state != "empty" else 1.0, false)
		prims += 2

		# Left run/paused/completed seal medallion.
		var seal_c := Vector2(26.0, mid_y)
		var seal_r := minf(13.0, size.y * 0.32)
		if run_state == "running":
			draw_circle(seal_c, seal_r, PAL_WAX_RED)
			draw_arc(seal_c, seal_r, 0.0, TAU, 18, PAL_GOLD, 1.5, false)
			var play_pts := PackedVector2Array([
				seal_c + Vector2(-4.0, -5.2),
				seal_c + Vector2(6.2, 0.0),
				seal_c + Vector2(-4.0, 5.2),
			])
			draw_colored_polygon(play_pts, PAL_COMPLETE_GLINT)
			prims += 3
		elif run_state == "completed":
			draw_circle(seal_c, seal_r, PAL_WAX_AURIC)
			draw_arc(seal_c, seal_r, 0.0, TAU, 18, PAL_COMPLETE_GLINT, 1.6, false)
			draw_colored_polygon(_diamond_points(seal_c, 4.6 + pulse * 0.6), PAL_COMPLETE_GLINT)
			prims += 3
		elif run_state == "paused":
			draw_circle(seal_c, seal_r, PAL_PARCHMENT)
			draw_arc(seal_c, seal_r, 0.0, TAU, 16, PAL_BRONZE, 1.3, false)
			draw_line(seal_c + Vector2(-3.2, -4.5), seal_c + Vector2(-3.2, 4.5), PAL_GOLD, 2.0, false)
			draw_line(seal_c + Vector2(3.2, -4.5), seal_c + Vector2(3.2, 4.5), PAL_GOLD, 2.0, false)
			prims += 4
		else:
			draw_circle(seal_c, seal_r, PAL_OBSIDIAN_SOCKET)
			draw_arc(seal_c, seal_r, 0.0, TAU, 14, PAL_SLATE_EDGE, 1.0, false)
			prims += 2

		# Vertical filigree dividers flanking the six-station route chain.
		var left_div_x := 48.0
		var right_div_x := maxf(left_div_x + 120.0, size.x - 62.0)
		draw_line(Vector2(left_div_x, 7.0), Vector2(left_div_x, size.y - 7.0), PAL_BRONZE_HAIRLINE, 1.0, false)
		draw_line(Vector2(right_div_x, 7.0), Vector2(right_div_x, size.y - 7.0), PAL_BRONZE_HAIRLINE, 1.0, false)
		prims += 2

		# Right numeric station count readout ("%d/6").
		var count_tint := PAL_TEXT_GOLD if run_state == "completed" else (PAL_IVORY if not stops.is_empty() else PAL_IVORY_MUTED)
		prims += _draw_centered_text(font, Vector2((right_div_x + size.x) * 0.5, mid_y), "%d/6" % stops.size(), TYPE.CONTROL, count_tint)

		# Six station anchors along the central pilgrimage span.
		var chain_left := left_div_x + 28.0
		var chain_right := right_div_x - 28.0
		var chain_span := maxf(60.0, chain_right - chain_left)
		if exp_sheet != null:
			var itin_src: Rect2 = art.EXPEDITION_ASTROLABE_RECTS["itinerary"] as Rect2
			var corr_w := maxf(80.0, right_div_x - left_div_x - 12.0)
			var art_h := maxf(20.0, size.y - 4.0)
			var art_w := minf(corr_w, art_h * 6.8)
			var art_x := (left_div_x + right_div_x - art_w) * 0.5
			prims += int(art.draw_slice_direct(self, exp_sheet, itin_src, Rect2(art_x, 2.0, art_w, art_h), PAL_ART_ITINERARY))
		var centers := PackedVector2Array()
		for idx in range(6):
			var u := float(idx) / 5.0
			centers.append(Vector2(chain_left + chain_span * u, mid_y))

		# Connecting crimson-silk / forged-brass waylines (5 segments).
		for idx in range(5):
			var a := centers[idx]
			var b := centers[idx + 1]
			var occupied_leg := idx + 1 < stops.size()
			var line_tint := PAL_SLATE_EDGE
			var line_w := 1.0
			if occupied_leg:
				if slot_states[idx] == "done" and slot_states[idx + 1] == "done":
					line_tint = PAL_GOLD
					line_w = 2.0
				elif active_run and (idx == current_index or idx + 1 == current_index):
					line_tint = PAL_CRIMSON
					line_w = 2.0
				elif slot_states[idx] == "done":
					line_tint = PAL_GOLD_SOFT
					line_w = 1.8
				else:
					line_tint = PAL_BRONZE
					line_w = 1.5
			draw_line(a, b, line_tint, line_w, false)
			prims += 1

		# Six itinerary stations (I..VI).
		for idx in range(6):
			var pos := centers[idx]
			var state := slot_states[idx]
			var is_selected := idx < stops.size() and not selected_key.is_empty() and stops[idx] == selected_key

			if state == "done":
				draw_circle(pos, 11.5, PAL_WAX_AURIC)
				draw_arc(pos, 11.5, 0.0, TAU, 16, PAL_COMPLETE_GLINT, 1.5, false)
				draw_colored_polygon(_diamond_points(pos + Vector2(0.0, -13.8), 2.3), PAL_COMPLETE_GLINT)
				prims += 3
				prims += _draw_centered_text(font, pos, ROMAN_SIX[idx], TYPE.BREADCRUMB, PAL_IVORY)
			elif state == "current":
				var beacon_r := 12.2
				draw_circle(pos, beacon_r, PAL_WAX_RED)
				draw_arc(pos, beacon_r, 0.0, TAU, 18, PAL_GOLD, 1.7, false)
				draw_arc(pos, beacon_r + 2.8 + (pulse * 1.4 if active_run else 0.0), 0.0, TAU, 18, PAL_CRIMSON if active_run else PAL_GOLD_SOFT, 1.2, false)
				draw_colored_polygon(_diamond_points(pos + Vector2(0.0, -15.2), 2.4), PAL_GOLD)
				prims += 4
				prims += _draw_centered_text(font, pos, ROMAN_SIX[idx], TYPE.BREADCRUMB, PAL_COMPLETE_GLINT)
			elif state == "deferred":
				draw_circle(pos, 10.5, PAL_BACKPLATE)
				draw_arc(pos, 10.5, 0.0, TAU, 14, PAL_TARNISHED, 1.5, false)
				draw_line(pos + Vector2(-6.8, 6.8), pos + Vector2(6.8, -6.8), PAL_TARNISHED_DIM, 1.2, false)
				prims += 3
				prims += _draw_centered_text(font, pos, ROMAN_SIX[idx], TYPE.BREADCRUMB, PAL_IVORY_MUTED)
			elif state == "pending":
				draw_circle(pos, 10.5, PAL_PARCHMENT)
				draw_arc(pos, 10.5, 0.0, TAU, 14, PAL_BRONZE, 1.3, false)
				prims += 2
				prims += _draw_centered_text(font, pos, ROMAN_SIX[idx], TYPE.BREADCRUMB, PAL_IVORY)
			else:
				draw_circle(pos, 9.5, PAL_OBSIDIAN_SOCKET)
				draw_arc(pos, 9.5, 0.0, TAU, 12, PAL_SLATE_EDGE, 1.0, false)
				prims += 2
				prims += _draw_centered_text(font, pos, ROMAN_SIX[idx], TYPE.BREADCRUMB, PAL_SOCKET_NUMERAL)

			if is_selected:
				draw_line(pos + Vector2(-9.5, 15.8), pos + Vector2(9.5, 15.8), PAL_GOLD, 1.8, false)
				prims += 1

		last_primitive_count = prims


class GoalAstrolabeBanner extends _InstrumentBanner:
	const PULSE_SPEED := 2.1
	var pinned_count: int = 0
	var hud_enabled: bool = true
	var main_active: int = 0
	var main_complete: int = 0
	var quest_active: int = 0
	var quest_complete: int = 0
	var contract_active: int = 0
	var contract_complete: int = 0
	var total_active: int = 0
	var total_complete: int = 0
	var selected_family: String = ""
	var filter_mode: int = 0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(460, 44)

	static func classify_row(row: Dictionary) -> String:
		var key := String(row.get("key", ""))
		var entry: Variant = row.get("entry", {})
		if key.begins_with("main:"):
			return "main"
		if entry is Dictionary and String(entry.get("record_kind", "")) == "main":
			return "main"
		if key.begins_with("contract:") or key.begins_with("quest:contract_"):
			return "contract"
		if entry is Dictionary:
			if entry.has("contract_id") or String(entry.get("record_kind", "")) == "contract" or String(entry.get("id", "")).begins_with("contract_"):
				return "contract"
		return "quest"

	func sync_goals(known_rows: Array, pins: Array, hud_on: bool, chosen_key: String = "", active_mode: int = 0) -> void:
		main_active = 0
		main_complete = 0
		quest_active = 0
		quest_complete = 0
		contract_active = 0
		contract_complete = 0
		selected_family = ""
		for item in known_rows:
			if not item is Dictionary:
				continue
			var family := classify_row(item)
			var done := bool(item.get("complete", false))
			if family == "main":
				if done:
					main_complete += 1
				else:
					main_active += 1
			elif family == "contract":
				if done:
					contract_complete += 1
				else:
					contract_active += 1
			else:
				if done:
					quest_complete += 1
				else:
					quest_active += 1
			if not chosen_key.is_empty() and String(item.get("key", "")) == chosen_key:
				selected_family = family
		if selected_family.is_empty() and not chosen_key.is_empty():
			selected_family = classify_row({"key": chosen_key})
		total_active = main_active + quest_active + contract_active
		total_complete = main_complete + quest_complete + contract_complete
		pinned_count = clampi(pins.size(), 0, 3)
		hud_enabled = hud_on
		filter_mode = active_mode
		queue_redraw()

	func _process(delta: float) -> void:
		_step_motion(delta, hud_enabled and (pinned_count > 0 or total_active > 0), PULSE_SPEED)

	func _draw() -> void:
		var prims := 0
		if size.x < 160.0 or size.y < 24.0:
			last_primitive_count = 0
			used_hand_drawn_art = false
			return
		var font := _resolve_font()
		var pulse := 0.5 + 0.5 * sin(pulse_phase) if MOTION.enabled else 0.5
		var mid_y := size.y * 0.5
		var total_all := total_active + total_complete
		var complete_ratio := float(total_complete) / float(total_all) if total_all > 0 else 0.0
		var art: Variant = _load_desk_art()
		var astro_sheet: Texture2D = art.expedition_astrolabe_sheet() as Texture2D if art != null else null
		used_hand_drawn_art = astro_sheet != null

		# Dark parchment-slate chamber and bronze bezel.
		draw_rect(Rect2(Vector2.ZERO, size), PAL_BACKPLATE, true)
		draw_rect(Rect2(Vector2(0.5, 0.5), size - Vector2.ONE), PAL_GOLD if (hud_enabled and pinned_count > 0) else PAL_BRONZE_DIM, false, 1.2 if hud_enabled else 1.0, false)
		prims += 2

		# Left forged brass pilgrimage astrolabe arc & 3-pin watchlist sockets.
		var astro_c := Vector2(46.0, size.y - 7.0)
		var outer_r := minf(24.0, size.y - 13.0)
		var inner_r := outer_r * 0.60
		if astro_sheet != null:
			var astro_src: Rect2 = art.EXPEDITION_ASTROLABE_RECTS["astrolabe"] as Rect2
			var astro_tint := PAL_ART_ASTROLABE if hud_enabled else PAL_ART_ASTROLABE_DIM
			prims += int(art.draw_slice_direct(self, astro_sheet, astro_src, Rect2(4.0, 3.0, 136.0, size.y - 6.0), astro_tint))
		else:
			draw_arc(astro_c, outer_r, PI + 0.12, TAU - 0.12, 18, PAL_GOLD if hud_enabled else PAL_BRONZE_DIM, 1.5, false)
			draw_arc(astro_c, inner_r, PI + 0.22, TAU - 0.22, 14, PAL_CRIMSON if (hud_enabled and pinned_count > 0) else PAL_BRONZE_HAIRLINE, 1.1, false)
			draw_line(astro_c + Vector2(-outer_r - 3.0, 0.0), astro_c + Vector2(outer_r + 3.0, 0.0), PAL_BRONZE, 1.2, false)
			prims += 3
		var needle_ang := lerpf(PI + 0.35, TAU - 0.35, complete_ratio) + ((pulse - 0.5) * 0.08 if hud_enabled and pinned_count > 0 else 0.0)
		var needle_tip := astro_c + Vector2(cos(needle_ang), sin(needle_ang)) * (outer_r - 3.0)
		draw_line(astro_c, needle_tip, PAL_COMPLETE_GLINT if hud_enabled else PAL_BRONZE_DIM, 1.5, false)
		draw_circle(astro_c, 2.8, PAL_GOLD if hud_enabled else PAL_SLATE_EDGE)
		prims += 2

		# Three watchlist jewel sockets along the astrolabe arc (0..3 pinned).
		var gem_angles: Array[float] = [PI + 0.52, PI * 1.5, TAU - 0.52]
		for slot in range(3):
			var ang := gem_angles[slot]
			var gp := astro_c + Vector2(cos(ang), sin(ang)) * outer_r
			if slot < pinned_count:
				draw_circle(gp, 3.8, PAL_CRIMSON if hud_enabled else PAL_WAX_BRONZE)
				draw_arc(gp, 3.8, 0.0, TAU, 10, PAL_COMPLETE_GLINT if hud_enabled else PAL_BRONZE, 1.2, false)
			else:
				draw_circle(gp, 3.0, PAL_OBSIDIAN_SOCKET)
				draw_arc(gp, 3.0, 0.0, TAU, 10, PAL_SLATE_EDGE, 1.0, false)
			prims += 2

		# Watchlist count ("%d/3") and HUD lantern state sigil.
		prims += _draw_centered_text(font, Vector2(96.0, mid_y), "%d/3" % pinned_count, TYPE.CONTROL, PAL_TEXT_GOLD if (hud_enabled and pinned_count > 0) else PAL_IVORY_MUTED)
		var hud_c := Vector2(126.0, mid_y)
		if hud_enabled:
			draw_colored_polygon(_diamond_points(hud_c, 4.6 + pulse * 0.5), PAL_GOLD)
			draw_arc(hud_c, 7.6, 0.0, TAU, 12, PAL_CRIMSON if pinned_count > 0 else PAL_GOLD_SOFT, 1.1, false)
		else:
			draw_colored_polygon(_diamond_points(hud_c, 4.2), PAL_SLATE_EDGE)
			draw_line(hud_c + Vector2(-6.5, 6.5), hud_c + Vector2(6.5, -6.5), PAL_TARNISHED, 1.3, false)
		prims += 2

		var div_x := 144.0
		draw_line(Vector2(div_x, 7.0), Vector2(div_x, size.y - 7.0), PAL_BRONZE_HAIRLINE, 1.0, false)
		prims += 1

		# Center three-family tally medallions (main, quest, contract).
		var right_gauge_left := maxf(div_x + 170.0, size.x - 134.0)
		var med_left := div_x + 10.0
		var med_right := right_gauge_left - 12.0
		var gap_x := 8.0
		var med_w := maxf(48.0, (med_right - med_left - gap_x * 2.0) / 3.0)
		var med_h := maxf(24.0, size.y - 12.0)
		var med_y := (size.y - med_h) * 0.5

		var families: Array[Dictionary] = [
			{"id": "main", "done": main_complete, "total": main_active + main_complete},
			{"id": "quest", "done": quest_complete, "total": quest_active + quest_complete},
			{"id": "contract", "done": contract_complete, "total": contract_active + contract_complete},
		]
		for idx in range(3):
			var info := families[idx]
			var fam := String(info.id)
			var f_done := int(info.done)
			var f_total := int(info.total)
			var is_sel := selected_family == fam
			var mx := med_left + float(idx) * (med_w + gap_x)
			var rect := Rect2(mx, med_y, med_w, med_h)

			var bg_tint := PAL_PARCHMENT_ACTIVE if is_sel else (PAL_PARCHMENT if f_total > 0 else PAL_OBSIDIAN_SOCKET)
			var edge_tint := PAL_GOLD if is_sel else (PAL_BRONZE if f_total > 0 else PAL_SLATE_EDGE)
			draw_rect(rect, bg_tint, true)
			draw_rect(rect, edge_tint, false, 1.4 if is_sel else 1.0, false)
			prims += 2

			var icon_c := Vector2(mx + 16.0, mid_y)
			if fam == "main":
				# Crown Star medallion.
				draw_arc(icon_c, 7.6, 0.0, TAU, 14, PAL_GOLD if f_total > 0 else PAL_SLATE_EDGE, 1.2, false)
				draw_colored_polygon(_diamond_points(icon_c, 5.2), PAL_COMPLETE_GLINT if f_total > 0 else PAL_SLATE_EDGE)
				prims += 2
			elif fam == "quest":
				# Crimson Thread Spool medallion.
				draw_circle(icon_c, 5.6, PAL_CRIMSON if f_total > 0 else PAL_SLATE_EDGE)
				draw_line(icon_c + Vector2(-7.5, -5.8), icon_c + Vector2(7.5, -5.8), PAL_GOLD if f_total > 0 else PAL_BRONZE_DIM, 1.6, false)
				draw_line(icon_c + Vector2(-7.5, 5.8), icon_c + Vector2(7.5, 5.8), PAL_GOLD if f_total > 0 else PAL_BRONZE_DIM, 1.6, false)
				prims += 3
			else:
				# Bronze Wax Seal medallion.
				draw_circle(icon_c, 7.0, PAL_WAX_BRONZE if f_total > 0 else PAL_OBSIDIAN_SOCKET)
				draw_arc(icon_c, 7.0, 0.0, TAU, 14, PAL_GOLD if f_total > 0 else PAL_SLATE_EDGE, 1.2, false)
				draw_colored_polygon(_diamond_points(icon_c, 2.8), PAL_COMPLETE_GLINT if f_total > 0 else PAL_SLATE_EDGE)
				prims += 3

			var tally_tint := PAL_TEXT_GOLD if (f_total > 0 and f_done >= f_total) else (PAL_IVORY if f_total > 0 else PAL_IVORY_MUTED)
			prims += _draw_centered_text(font, Vector2(mx + 30.0 + (med_w - 34.0) * 0.5, mid_y), "%d/%d" % [f_done, f_total], TYPE.CAPTION, tally_tint)

		# Right completion vs active balance bar.
		var bar_x := right_gauge_left + 4.0
		var bar_w := maxf(48.0, size.x - bar_x - 12.0)
		var bar_h := 9.0
		var bar_y := size.y - 16.0
		prims += _draw_centered_text(font, Vector2(bar_x + bar_w * 0.5, 13.0), "%d/%d" % [total_complete, total_all], TYPE.CAPTION, PAL_TEXT_GOLD if (total_all > 0 and total_complete >= total_all) else PAL_IVORY)
		draw_rect(Rect2(bar_x, bar_y, bar_w, bar_h), PAL_OBSIDIAN_SOCKET, true)
		draw_rect(Rect2(bar_x, bar_y, bar_w, bar_h), PAL_BRONZE, false, 1.0, false)
		prims += 2
		if total_all > 0:
			var inner_w := maxf(0.0, bar_w - 2.0)
			var done_w := inner_w * complete_ratio
			var active_w := inner_w - done_w
			if done_w > 0.5:
				draw_rect(Rect2(bar_x + 1.0, bar_y + 1.0, done_w, bar_h - 2.0), PAL_GOLD, true)
				prims += 1
			if active_w > 0.5:
				draw_rect(Rect2(bar_x + 1.0 + done_w, bar_y + 1.0, active_w, bar_h - 2.0), PAL_CRIMSON_SOFT, true)
				prims += 1

		last_primitive_count = prims


class AtlasDirectoryBanner extends _InstrumentBanner:
	const PULSE_SPEED := 2.2
	var active_kind: String = "all"
	var filtered_count: int = 0
	var total_count: int = 0
	var survey_ratio: float = 0.0
	var kind_counts: Dictionary = {}
	var filtered_kind_counts: Dictionary = {}

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(460, 42)

	func sync_directory(all_rows: Array, filtered_rows: Array, current_kind: String) -> void:
		total_count = all_rows.size()
		filtered_count = filtered_rows.size()
		survey_ratio = clampf(float(filtered_count) / float(total_count), 0.0, 1.0) if total_count > 0 else 0.0
		active_kind = current_kind if ATLAS_KINDS.has(current_kind) else "all"

		kind_counts.clear()
		filtered_kind_counts.clear()
		for kind in ATLAS_KINDS:
			kind_counts[kind] = 0
			filtered_kind_counts[kind] = 0
		kind_counts["all"] = total_count
		filtered_kind_counts["all"] = filtered_count
		for row in all_rows:
			if row is Dictionary:
				var k := String(row.get("kind", ""))
				if kind_counts.has(k):
					kind_counts[k] = int(kind_counts[k]) + 1
		for row in filtered_rows:
			if row is Dictionary:
				var k := String(row.get("kind", ""))
				if filtered_kind_counts.has(k):
					filtered_kind_counts[k] = int(filtered_kind_counts[k]) + 1
		queue_redraw()

	func _process(delta: float) -> void:
		_step_motion(delta, filtered_count > 0, PULSE_SPEED)

	func _draw_kind_glyph(kind: String, c: Vector2, glyph_tint: Color, accent_tint: Color) -> int:
		match kind:
			"all":
				draw_colored_polygon(_diamond_points(c, 5.4), glyph_tint)
				draw_arc(c, 7.4, 0.0, TAU, 12, accent_tint, 1.1, false)
				return 2
			"room":
				draw_rect(Rect2(c - Vector2(6.5, 4.6), Vector2(13.0, 9.2)), glyph_tint, false, 1.4, false)
				draw_circle(c, 2.0, accent_tint)
				return 2
			"gate":
				var arch := PackedVector2Array([
					c + Vector2(-5.5, 5.8),
					c + Vector2(-5.5, -1.5),
					c + Vector2(0.0, -6.2),
					c + Vector2(5.5, -1.5),
					c + Vector2(5.5, 5.8),
				])
				draw_polyline(arch, glyph_tint, 1.4, false)
				draw_line(c + Vector2(-6.5, 1.0), c + Vector2(6.5, 1.0), accent_tint, 1.5, false)
				return 2
			"shortcut":
				var zig := PackedVector2Array([
					c + Vector2(-6.0, 4.0),
					c + Vector2(-1.5, 4.0),
					c + Vector2(1.5, -3.5),
					c + Vector2(6.0, -3.5),
				])
				draw_polyline(zig, glyph_tint, 1.5, false)
				draw_circle(c + Vector2(5.5, -3.5), 2.1, accent_tint)
				return 2
			"hazard":
				draw_colored_polygon(_triangle_points(c, 6.2), glyph_tint)
				draw_line(c + Vector2(0.0, -2.5), c + Vector2(0.0, 2.8), accent_tint, 1.4, false)
				return 2
			"pin":
				draw_circle(c + Vector2(0.0, -2.8), 3.5, glyph_tint)
				draw_line(c + Vector2(0.0, 0.5), c + Vector2(0.0, 6.5), accent_tint, 1.5, false)
				return 2
			"clue":
				var lens := PackedVector2Array([
					c + Vector2(-6.8, 0.0),
					c + Vector2(0.0, -4.6),
					c + Vector2(6.8, 0.0),
					c + Vector2(0.0, 4.6),
					c + Vector2(-6.8, 0.0),
				])
				draw_polyline(lens, glyph_tint, 1.3, false)
				draw_circle(c, 2.2, accent_tint)
				return 2
			"exit":
				var chev := PackedVector2Array([
					c + Vector2(-1.0, -5.2),
					c + Vector2(5.8, 0.0),
					c + Vector2(-1.0, 5.2),
				])
				draw_polyline(chev, glyph_tint, 1.5, false)
				draw_line(c + Vector2(-6.4, 0.0), c + Vector2(4.6, 0.0), accent_tint, 1.4, false)
				return 2
		return 0

	func _draw() -> void:
		var prims := 0
		if size.x < 180.0 or size.y < 24.0:
			last_primitive_count = 0
			used_hand_drawn_art = false
			return
		var font := _resolve_font()
		var pulse := 0.5 + 0.5 * sin(pulse_phase) if MOTION.enabled else 0.5
		var art: Variant = _load_desk_art()
		var glyph_sheet: Texture2D = art.atlas_glyphs_sheet() as Texture2D if art != null else null
		used_hand_drawn_art = glyph_sheet != null

		# Engraved brass index bar plate.
		draw_rect(Rect2(Vector2.ZERO, size), PAL_BACKPLATE, true)
		draw_rect(Rect2(Vector2(0.5, 0.5), size - Vector2.ONE), PAL_GOLD if filtered_count > 0 else PAL_BRONZE_DIM, false, 1.1, false)
		prims += 2

		# Split width between the 8 category micro-glyphs (left) and survey ratio gauge (right).
		var gauge_w := clampf(size.x * 0.28, 128.0, 200.0)
		var div_x := maxf(200.0, size.x - gauge_w)
		var strip_left := 10.0
		var strip_right := div_x - 10.0
		var gap_x := 4.0
		var cell_w := maxf(18.0, (strip_right - strip_left - gap_x * 7.0) / 8.0)
		var cell_h := maxf(22.0, size.y - 12.0)
		var cell_y := (size.y - cell_h) * 0.5

		for idx in range(8):
			var kind := ATLAS_KINDS[idx]
			var is_active := kind == active_kind
			var has_rows := int(kind_counts.get(kind, 0)) > 0
			var cx := strip_left + float(idx) * (cell_w + gap_x)
			var cell_rect := Rect2(cx, cell_y, cell_w, cell_h)

			var fill_tint := PAL_PARCHMENT_ACTIVE if is_active else (PAL_PARCHMENT if has_rows else PAL_OBSIDIAN_SOCKET)
			var border_tint := PAL_GOLD if is_active else (PAL_BRONZE_DIM if has_rows else PAL_SLATE_EDGE)
			draw_rect(cell_rect, fill_tint, true)
			draw_rect(cell_rect, border_tint, false, 1.5 if is_active else 1.0, false)
			prims += 2

			if glyph_sheet != null:
				var glyph_src: Rect2 = art.atlas_glyph_rect(kind, is_active) as Rect2
				var art_tint := PAL_ART_WHITE if is_active else (PAL_ART_NORMAL if has_rows else PAL_ART_MUTED)
				prims += int(art.draw_slice_fit(self, glyph_sheet, glyph_src, cell_rect, art_tint, 1.5))
			else:
				var glyph_tint := PAL_COMPLETE_GLINT if is_active else (PAL_IVORY if has_rows else PAL_SOCKET_NUMERAL)
				var accent_tint := PAL_CRIMSON if is_active else (PAL_GOLD_SOFT if has_rows else PAL_SLATE_EDGE)
				prims += _draw_kind_glyph(kind, cell_rect.get_center(), glyph_tint, accent_tint)

			if is_active:
				var tick_half := minf(cell_w * 0.36, 10.0 + pulse * 1.5)
				var tick_y := cell_y + cell_h + 2.5
				draw_line(Vector2(cell_rect.get_center().x - tick_half, tick_y), Vector2(cell_rect.get_center().x + tick_half, tick_y), PAL_GOLD, 1.6, false)
				prims += 1

		# Vertical brass divider between micro-glyph bar and survey ratio gauge.
		draw_line(Vector2(div_x, 7.0), Vector2(div_x, size.y - 7.0), PAL_BRONZE_HAIRLINE, 1.0, false)
		prims += 1

		# Right filtered / total survey ratio gauge.
		var bar_x := div_x + 12.0
		var bar_w := maxf(54.0, size.x - bar_x - 12.0)
		var bar_h := 9.0
		var bar_y := size.y - 15.0
		var ratio_text := "%d/%d" % [filtered_count, total_count]
		var full_match := total_count > 0 and filtered_count >= total_count
		var num_tint := PAL_TEXT_GOLD if full_match else (PAL_IVORY if filtered_count > 0 else PAL_IVORY_MUTED)
		prims += _draw_centered_text(font, Vector2(bar_x + bar_w * 0.5, 13.0), ratio_text, TYPE.CAPTION, num_tint)

		draw_rect(Rect2(bar_x, bar_y, bar_w, bar_h), PAL_OBSIDIAN_SOCKET, true)
		draw_rect(Rect2(bar_x, bar_y, bar_w, bar_h), PAL_GOLD if full_match else PAL_BRONZE, false, 1.0, false)
		prims += 2

		if filtered_count > 0 and total_count > 0:
			var fill_w := maxf(2.0, (bar_w - 2.0) * survey_ratio)
			draw_rect(Rect2(bar_x + 1.0, bar_y + 1.0, fill_w, bar_h - 2.0), PAL_GOLD if full_match else PAL_CRIMSON, true)
			draw_line(Vector2(bar_x + 1.0, bar_y + 1.5), Vector2(bar_x + 1.0 + fill_w, bar_y + 1.5), PAL_COMPLETE_GLINT if full_match else PAL_GOLD, 1.0, false)
			var tip := Vector2(bar_x + 1.0 + fill_w, bar_y + bar_h * 0.5)
			draw_colored_polygon(_diamond_points(tip, 2.4 + pulse * 0.4), PAL_COMPLETE_GLINT)
			prims += 3

		last_primitive_count = prims
