extends RefCounted
## Original procedural forged-bronze, dark-parchment, crimson-silk, and brass-chronometer
## mastery medallion rack for the 12-course practice curriculum desk.
## All geometry uses GLES3-safe non-antialiased primitives, named top-level palette
## constants, shared ui_type_scale sizes, and decorative_motion 30Hz gating.

const MOTION := preload("res://scripts/decorative_motion.gd")
const TYPE := preload("res://scripts/ui_type_scale.gd")
const GLOBAL_FONT_PATH := "res://assets/fonts/GlobalTypeface.otf"
const DESK_ART_PATH := "res://scripts/ui_sanctum_desk_art.gd"
const COURSE_SLOTS := 12

# Named forged-bronze, dark-parchment, crimson-silk, and cold-iron palette.
const PAL_BACKPLATE := Color(0.067, 0.094, 0.110, 0.96)
const PAL_PARCHMENT := Color(0.114, 0.145, 0.161, 0.96)
const PAL_BRONZE := Color(0.718, 0.580, 0.408, 0.96)
const PAL_BRONZE_DIM := Color(0.424, 0.349, 0.259, 0.85)
const PAL_BRONZE_HAIRLINE := Color(0.698, 0.569, 0.408, 0.40)
const PAL_GOLD := Color(0.863, 0.722, 0.467, 0.98)
const PAL_GOLD_BRIGHT := Color(0.957, 0.851, 0.616, 1.0)
const PAL_AURIC_STAMP := Color(0.945, 0.808, 0.502, 1.0)
const PAL_CRIMSON := Color(0.800, 0.318, 0.298, 0.96)
const PAL_CRIMSON_VELVET := Color(0.376, 0.133, 0.149, 0.98)
const PAL_CRIMSON_SOFT := Color(0.761, 0.302, 0.290, 0.46)
const PAL_CRIMSON_PULSE := Color(0.878, 0.408, 0.345, 0.88)
const PAL_IRON_RECESS := Color(0.094, 0.118, 0.133, 0.96)
const PAL_IRON_RIM := Color(0.286, 0.333, 0.365, 0.88)
const PAL_IRON_BAR := Color(0.204, 0.243, 0.271, 0.92)
const PAL_LANTERN_AMBER := Color(0.914, 0.678, 0.322, 0.96)
const PAL_LANTERN_CORE := Color(0.984, 0.906, 0.694, 1.0)
const PAL_LANTERN_HALO := Color(0.914, 0.667, 0.310, 0.42)
const PAL_IVORY := Color(0.902, 0.835, 0.714, 1.0)
const PAL_TEXT_GOLD := Color(0.945, 0.824, 0.569, 1.0)
const PAL_TEXT_MUTED := Color(0.580, 0.616, 0.608, 0.92)
const PAL_ART_WHITE := Color(1.0, 1.0, 1.0, 1.0)
const PAL_ART_RACK := Color(0.950, 0.900, 0.840, 0.86)
const PAL_ART_DIM := Color(0.660, 0.680, 0.720, 0.76)
const PAL_LANTERN_COLD_VEIL := Color(0.067, 0.094, 0.118, 0.52)


static func create_mastery_banner() -> Control:
	return PracticeMasteryBanner.new()


class PracticeMasteryBanner extends Control:
	static var _desk_art_present: int = -1
	const PULSE_SPEED := 3.6
	const LEFT_BAY_WIDTH := 62.0
	const RIGHT_BAY_WIDTH := 106.0

	var medallion_states: Array = []
	var unlocked_count: int = 0
	var completed_count: int = 0
	var total_count: int = COURSE_SLOTS
	var selected_course_id: String = ""
	var rack_nearby: bool = false
	var session_active: bool = false
	var active_course_id: String = ""
	var active_seconds: float = 0.0
	var pending_save: bool = false
	var pulse_phase: float = 0.0
	var motion_redraws: int = 0
	var last_primitive_count: int = 0
	var used_hand_drawn_art: bool = false
	var _anim_clock: float = 0.0

	func _load_desk_art() -> Variant:
		if _desk_art_present == -1:
			_desk_art_present = 1 if ResourceLoader.exists(DESK_ART_PATH) else 0
		if _desk_art_present == 0:
			return null
		return load(DESK_ART_PATH)

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(320, 44)
		medallion_states = _default_medallions()

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		resized.connect(queue_redraw)

	static func _default_medallions() -> Array:
		var items: Array = []
		for index in COURSE_SLOTS:
			items.append({
				"id": "slot_%02d" % (index + 1),
				"state": "locked",
				"selected": false,
				"active": false,
				"best_seconds": INF,
			})
		return items

	func _resolve_font() -> Font:
		var font: Font = get_theme_default_font()
		if font != null:
			return font
		if ResourceLoader.exists(GLOBAL_FONT_PATH):
			return load(GLOBAL_FONT_PATH) as Font
		return null

	static func _diamond_points(center: Vector2, rx: float, ry: float) -> PackedVector2Array:
		return PackedVector2Array([
			center + Vector2(0.0, -ry),
			center + Vector2(rx, 0.0),
			center + Vector2(0.0, ry),
			center + Vector2(-rx, 0.0),
		])

	func sync_state(payload: Dictionary) -> void:
		var raw_courses: Variant = payload.get("courses", [])
		var next_states: Array = []
		var next_unlocked := 0
		var next_completed := 0
		if raw_courses is Array and not raw_courses.is_empty():
			for index in mini(raw_courses.size(), COURSE_SLOTS):
				var entry: Variant = raw_courses[index]
				if not entry is Dictionary:
					continue
				var unlocked := bool(entry.get("unlocked", false))
				var completed := unlocked and bool(entry.get("completed", false))
				var state := "completed" if completed else ("unlocked" if unlocked else "locked")
				if unlocked:
					next_unlocked += 1
				if completed:
					next_completed += 1
				next_states.append({
					"id": String(entry.get("id", "slot_%02d" % (index + 1))),
					"state": state,
					"selected": unlocked and bool(entry.get("selected", false)),
					"active": unlocked and bool(entry.get("active", false)),
					"best_seconds": float(entry.get("best_seconds", INF)) if unlocked else INF,
				})
		while next_states.size() < COURSE_SLOTS:
			next_states.append({
				"id": "slot_%02d" % (next_states.size() + 1),
				"state": "locked",
				"selected": false,
				"active": false,
				"best_seconds": INF,
			})
		medallion_states = next_states
		unlocked_count = next_unlocked
		completed_count = next_completed
		total_count = COURSE_SLOTS
		selected_course_id = String(payload.get("selected_course_id", ""))
		rack_nearby = bool(payload.get("rack_nearby", false))
		session_active = bool(payload.get("session_active", false))
		active_course_id = String(payload.get("active_course_id", ""))
		active_seconds = maxf(0.0, float(payload.get("active_seconds", 0.0)))
		pending_save = bool(payload.get("pending_save", false))
		if not session_active:
			_anim_clock = 0.0
		queue_redraw()

	func _process(delta: float) -> void:
		if not MOTION.enabled or not session_active or not visible or not is_visible_in_tree():
			_anim_clock = 0.0
			return
		if not is_finite(delta) or delta <= 0.0:
			return
		var advance := minf(delta, 0.1)
		_anim_clock += advance
		if _anim_clock < MOTION.FRAME_SECONDS:
			return
		pulse_phase = fmod(pulse_phase + _anim_clock * PULSE_SPEED, TAU)
		_anim_clock = fmod(_anim_clock, MOTION.FRAME_SECONDS)
		motion_redraws += 1
		queue_redraw()

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		if rect.size.x < 120.0 or rect.size.y < 24.0:
			last_primitive_count = 0
			used_hand_drawn_art = false
			return
		var p := 0
		var w := rect.size.x
		var h := rect.size.y
		var cy := h * 0.5
		var art: Variant = _load_desk_art()
		var rack_sheet: Texture2D = art.practice_rack_sheet() as Texture2D if art != null else null
		used_hand_drawn_art = rack_sheet != null

		# Outer forged bronze frame & recessed dark-slate parchment plaque.
		draw_rect(rect, PAL_BACKPLATE, true)
		draw_rect(rect.grow(-2.0), PAL_PARCHMENT, true)
		draw_rect(rect.grow(-0.5), PAL_BRONZE_DIM, false, 1.5)
		p += 3

		# Bay divider hairlines.
		var left_div_x := LEFT_BAY_WIDTH
		var right_div_x := maxf(left_div_x + 120.0, w - RIGHT_BAY_WIDTH)
		if rack_sheet != null:
			var rack_src: Rect2 = art.PRACTICE_RACK_RECTS["rack"] as Rect2
			var rack_right := minf(w - 46.0, right_div_x + 36.0)
			var rack_rect := Rect2(4.0, 1.0, maxf(112.0, rack_right - 4.0), h - 2.0)
			p += int(art.draw_three_patch_h(self, rack_sheet, rack_src, rack_rect, 68.0, 71.0, LEFT_BAY_WIDTH - 4.0, 38.0, PAL_ART_RACK))
		else:
			draw_line(Vector2(6.0, 3.0), Vector2(w - 6.0, 3.0), PAL_BRONZE_HAIRLINE, 1.0)
			draw_line(Vector2(6.0, h - 3.0), Vector2(w - 6.0, h - 3.0), PAL_BRONZE_HAIRLINE, 1.0)
			draw_line(Vector2(left_div_x, 6.0), Vector2(left_div_x, h - 6.0), PAL_BRONZE_HAIRLINE, 1.0)
			draw_line(Vector2(right_div_x, 6.0), Vector2(right_div_x, h - 6.0), PAL_BRONZE_HAIRLINE, 1.0)
			p += 4

		# Left Bay: Rack-Proximity Sanctuary Lantern Glyph (lit amber vs cold iron).
		p += _draw_sanctuary_lantern(Vector2(left_div_x * 0.5, cy), rack_sheet)

		# Center Bay: 12 Forged Bronze-and-Silk Trial Medallions on a silk-strung rail.
		p += _draw_medallion_rack(left_div_x + 12.0, right_div_x - 12.0, cy, art, rack_sheet)

		# Right Bay: Forged Brass Stopwatch Pulse & Mastery Tally.
		p += _draw_stopwatch_bay(right_div_x + 10.0, w - 8.0, cy, rack_sheet)

		last_primitive_count = p

	func _draw_sanctuary_lantern(center: Vector2, rack_sheet: Texture2D = null) -> int:
		var p := 0
		if rack_sheet != null:
			if rack_nearby:
				draw_arc(center + Vector2(0.0, 1.0), 15.0, 0.0, TAU, 16, PAL_LANTERN_HALO, 2.0)
				draw_colored_polygon(_diamond_points(center + Vector2(0.0, 1.0), 3.4, 5.4), PAL_LANTERN_CORE)
				p += 2
			else:
				draw_rect(Rect2(center + Vector2(-12.0, -14.0), Vector2(24.0, 28.0)), PAL_LANTERN_COLD_VEIL, true)
				p += 1
			return p
		var frame_col := PAL_BRONZE if rack_nearby else PAL_IRON_RIM
		var chamber_col := PAL_LANTERN_AMBER if rack_nearby else PAL_IRON_RECESS
		if rack_nearby:
			draw_arc(center + Vector2(0.0, 1.0), 15.0, 0.0, TAU, 16, PAL_LANTERN_HALO, 2.0)
			p += 1
		# Hanging bail & peaked bronze/iron lantern cap.
		draw_arc(center + Vector2(0.0, -13.5), 3.0, PI, TAU, 8, frame_col, 1.5)
		draw_colored_polygon(PackedVector2Array([
			center + Vector2(-8.5, -6.5),
			center + Vector2(0.0, -12.0),
			center + Vector2(8.5, -6.5),
		]), frame_col)
		# Lantern glass chamber + frame bars + base plinth.
		var glass := Rect2(center + Vector2(-6.0, -6.5), Vector2(12.0, 14.5))
		draw_rect(glass, chamber_col, true)
		draw_rect(glass, frame_col, false, 1.5)
		draw_rect(Rect2(center + Vector2(-8.0, 8.0), Vector2(16.0, 3.0)), frame_col, true)
		p += 5
		if rack_nearby:
			# Luminous amber-ivory inner sanctuary flame diamond.
			draw_colored_polygon(_diamond_points(center + Vector2(0.0, 1.0), 3.2, 5.2), PAL_LANTERN_CORE)
			p += 1
		else:
			# Cold-iron unlit center rib bar.
			draw_line(center + Vector2(0.0, -5.5), center + Vector2(0.0, 7.0), PAL_IRON_BAR, 1.5)
			p += 1
		return p

	func _draw_medallion_rack(left_x: float, right_x: float, cy: float, art: Variant = null, rack_sheet: Texture2D = null) -> int:
		var p := 0
		var span := maxf(right_x - left_x, 96.0)
		var step := span / float(COURSE_SLOTS)
		var radius := clampf(minf(step * 0.34, 10.5), 6.0, 10.5)
		var rail_start := Vector2(left_x + step * 0.5, cy)
		var rail_end := Vector2(left_x + step * (float(COURSE_SLOTS) - 0.5), cy)

		if rack_sheet == null:
			# Horizontal forged bronze bar & crimson silk runner cord behind medallions.
			draw_line(rail_start, rail_end, PAL_BRONZE_DIM, 2.0)
			draw_line(rail_start + Vector2(0.0, -2.5), rail_end + Vector2(0.0, -2.5), PAL_CRIMSON_SOFT, 1.0)
			p += 2

		var pulse_wave := 0.5 + 0.5 * sin(pulse_phase) if (session_active and MOTION.enabled) else 0.5
		for index in COURSE_SLOTS:
			var entry: Dictionary = medallion_states[index] if index < medallion_states.size() else {"state": "locked", "selected": false, "active": false}
			var state := String(entry.get("state", "locked"))
			var is_selected := bool(entry.get("selected", false))
			var is_active := bool(entry.get("active", false))
			var center := Vector2(left_x + step * (float(index) + 0.5), cy)

			if rack_sheet != null and art != null:
				var med_src: Rect2 = art.practice_medallion_rect(state) as Rect2
				var med_d := clampf(radius * 2.35, 14.0, 26.0)
				var med_box := Rect2(center - Vector2(med_d * 0.5, med_d * 0.5), Vector2(med_d, med_d))
				var med_tint := PAL_ART_DIM if state == "locked" else PAL_ART_WHITE
				p += int(art.draw_slice_fit(self, rack_sheet, med_src, med_box, med_tint))
			elif state == "completed":
				draw_circle(center, radius, PAL_CRIMSON_VELVET)
				draw_arc(center, radius, 0.0, TAU, 16, PAL_GOLD, 2.0)
				draw_colored_polygon(_diamond_points(center, radius * 0.56, radius * 0.56), PAL_AURIC_STAMP)
				p += 3
			elif state == "unlocked":
				draw_circle(center, radius - 0.5, PAL_PARCHMENT)
				draw_arc(center, radius, 0.0, TAU, 16, PAL_BRONZE, 2.0)
				draw_circle(center, 2.2, PAL_BRONZE_DIM)
				p += 3
			else:
				draw_circle(center, radius - 0.5, PAL_IRON_RECESS)
				draw_arc(center, radius - 0.5, 0.0, TAU, 14, PAL_IRON_RIM, 1.5)
				draw_line(center + Vector2(-radius * 0.42, 0.0), center + Vector2(radius * 0.42, 0.0), PAL_IRON_BAR, 1.5)
				p += 3

			if is_active:
				var ring_r := radius + 3.0 + pulse_wave * 1.6
				draw_arc(center, ring_r, 0.0, TAU, 16, PAL_CRIMSON_PULSE, 1.5)
				p += 1

			if is_selected:
				var sel_r := radius + 3.2
				draw_polyline(PackedVector2Array([
					center + Vector2(0.0, -sel_r),
					center + Vector2(sel_r, 0.0),
					center + Vector2(0.0, sel_r),
					center + Vector2(-sel_r, 0.0),
					center + Vector2(0.0, -sel_r),
				]), PAL_GOLD_BRIGHT, 1.5)
				draw_line(center + Vector2(-3.0, -sel_r - 2.0), center + Vector2(3.0, -sel_r - 2.0), PAL_CRIMSON, 2.0)
				draw_line(center + Vector2(-3.0, sel_r + 2.0), center + Vector2(3.0, sel_r + 2.0), PAL_CRIMSON, 2.0)
				p += 3
		return p

	func _draw_stopwatch_bay(left_x: float, right_x: float, cy: float, rack_sheet: Texture2D = null) -> int:
		var p := 0
		var dial_r := 10.5
		var dial_center := Vector2(left_x + dial_r + 2.0, cy + 1.0)
		var rim_col := PAL_GOLD if session_active else (PAL_LANTERN_AMBER if pending_save else PAL_BRONZE_DIM)

		if session_active:
			var pulse_r := dial_r + 2.4 + (1.6 * (0.5 + 0.5 * sin(pulse_phase)) if MOTION.enabled else 0.8)
			draw_arc(dial_center, pulse_r, 0.0, TAU, 16, PAL_CRIMSON_PULSE, 1.5)
			p += 1

		# Stopwatch crown stem, dark dial face, and forged brass bezel.
		if rack_sheet == null:
			draw_line(dial_center + Vector2(0.0, -dial_r - 3.5), dial_center + Vector2(0.0, -dial_r), rim_col, 2.0)
			p += 1
		draw_circle(dial_center, dial_r - 1.5 if rack_sheet != null else dial_r - 0.5, PAL_BACKPLATE)
		draw_arc(dial_center, dial_r, 0.0, TAU, 16, rim_col, 1.8)
		p += 2

		if session_active:
			var hand_angle := fmod(active_seconds, 15.0) * (TAU / 15.0) - PI * 0.5
			var tip := dial_center + Vector2(cos(hand_angle), sin(hand_angle)) * (dial_r - 2.8)
			draw_line(dial_center, tip, PAL_GOLD_BRIGHT, 1.8)
			p += 1
		elif pending_save:
			draw_circle(dial_center, 3.2, PAL_LANTERN_AMBER)
			p += 1
		else:
			draw_line(dial_center, dial_center + Vector2(0.0, -(dial_r - 3.5)), PAL_BRONZE_DIM, 1.5)
			p += 1

		var font := _resolve_font()
		if font != null:
			var readout := "%.1fs" % active_seconds if session_active else "%d/%d" % [completed_count, total_count]
			var text_col := PAL_TEXT_GOLD if (session_active or completed_count >= total_count) else (PAL_LANTERN_AMBER if pending_save else PAL_IVORY)
			var font_size := TYPE.CAPTION
			var text_x := dial_center.x + dial_r + 8.0
			var max_w := maxf(right_x - text_x, 24.0)
			var ascent := font.get_ascent(font_size)
			var descent := font.get_descent(font_size)
			var baseline_y := cy + (ascent - descent) * 0.5
			draw_string(font, Vector2(text_x, baseline_y), readout, HORIZONTAL_ALIGNMENT_LEFT, max_w, font_size, text_col)
			p += 1
		return p
