extends RefCounted
## Original procedural forged-iron, optical-brass, illuminated-vellum, and crimson-silk
## header plaques for the Combat Review desk, Journal Literal Find reader, Detached Source
## Codex folio, and Settings Profile Comparison vernier bridge.
## All geometry uses GLES3-safe non-antialiased primitives (< 42 per control), named
## top-level PAL_* constants, shared ui_type_scale sizes, and decorative_motion gating.

const MOTION := preload("res://scripts/decorative_motion.gd")
const TYPE := preload("res://scripts/ui_type_scale.gd")
const GLOBAL_FONT_PATH := "res://assets/fonts/GlobalTypeface.otf"

# Forged iron, dark scriptorium parchment, optical brass, crimson silk, and verdigris palette.
const PAL_BACKPLATE := Color(0.067, 0.090, 0.106, 0.96)
const PAL_PARCHMENT := Color(0.118, 0.137, 0.153, 0.96)
const PAL_PARCHMENT_WARM := Color(0.165, 0.145, 0.125, 0.98)
const PAL_SLATE_WELL := Color(0.082, 0.110, 0.125, 0.95)
const PAL_IRON_DARK := Color(0.157, 0.188, 0.212, 0.96)
const PAL_IRON_EDGE := Color(0.314, 0.365, 0.400, 0.90)
const PAL_BRASS := Color(0.725, 0.592, 0.404, 0.96)
const PAL_BRASS_DIM := Color(0.427, 0.353, 0.255, 0.82)
const PAL_BRASS_HAIRLINE := Color(0.725, 0.592, 0.404, 0.38)
const PAL_GOLD := Color(0.867, 0.725, 0.467, 0.98)
const PAL_GOLD_GLINT := Color(0.957, 0.855, 0.635, 1.0)
const PAL_CRIMSON := Color(0.804, 0.314, 0.306, 0.98)
const PAL_CRIMSON_DEEP := Color(0.569, 0.188, 0.200, 0.96)
const PAL_CRIMSON_SOFT := Color(0.804, 0.314, 0.306, 0.45)
const PAL_SAGE_TEAL := Color(0.455, 0.722, 0.659, 0.96)
const PAL_SAGE_DEEP := Color(0.184, 0.341, 0.322, 0.94)
const PAL_AMBER := Color(0.875, 0.624, 0.318, 0.98)
const PAL_AMBER_DEEP := Color(0.451, 0.298, 0.145, 0.94)
const PAL_IVORY := Color(0.914, 0.851, 0.733, 1.0)
const PAL_IVORY_MUTED := Color(0.580, 0.612, 0.596, 0.90)

const ROMAN_SLOTS: Array[String] = ["I", "II", "III", "IV", "V", "VI"]
const MAX_RULER_TICKS := 10
const VERNIER_PIPS := 10


class _ScholarTacticsBanner extends Control:
	var last_primitive_count: int = 0
	var motion_redraws: int = 0
	var pulse_phase: float = 0.0
	var _anim_clock: float = 0.0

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


class CombatTallyPlaqueBanner extends _ScholarTacticsBanner:
	const PULSE_SPEED := 2.4
	const HISTORY_CAP := 20

	var total_count: int = 0
	var visible_count: int = 0
	var filter_mode: int = 0
	var has_record: bool = false
	var incoming_damage: int = 0
	var outgoing_damage: int = 0
	var strike_hits: int = 0
	var guard_count: int = 0
	var perfect_count: int = 0
	var observing: bool = false
	var pending_save: bool = false
	var comparing: bool = false

	func _init() -> void:
		name = "CombatTallyPlaqueBanner"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(360, 42)

	func sync_ledger(
		next_total_count: int,
		next_visible_count: int,
		next_filter_mode: int,
		selected_record: Dictionary,
		next_observing: bool,
		next_pending: bool,
		next_comparing: bool
	) -> void:
		total_count = clampi(next_total_count, 0, HISTORY_CAP)
		visible_count = clampi(next_visible_count, 0, HISTORY_CAP)
		filter_mode = clampi(next_filter_mode, 0, 3)
		has_record = not selected_record.is_empty()
		incoming_damage = maxi(0, int(selected_record.get("incoming", 0))) if has_record else 0
		outgoing_damage = maxi(0, int(selected_record.get("outgoing", 0))) if has_record else 0
		strike_hits = maxi(0, int(selected_record.get("hits", 0))) if has_record else 0
		guard_count = maxi(0, int(selected_record.get("guards", 0))) if has_record else 0
		perfect_count = clampi(maxi(0, int(selected_record.get("perfect", 0))), 0, maxi(guard_count, maxi(0, int(selected_record.get("perfect", 0))))) if has_record else 0
		observing = next_observing
		pending_save = next_pending
		comparing = next_comparing
		queue_redraw()

	func _process(delta: float) -> void:
		_step_motion(delta, observing or has_record, PULSE_SPEED)

	func _draw() -> void:
		var prims := 0
		if size.x < 96.0 or size.y < 24.0:
			last_primitive_count = 0
			return
		var font := _resolve_font()
		var pulse := 0.5 + 0.5 * sin(pulse_phase) if MOTION.enabled else 0.5

		# Forged iron chronicle backplate and crimson silk top trim.
		draw_rect(Rect2(Vector2.ZERO, size), PAL_BACKPLATE, true)
		var frame_tint := PAL_CRIMSON if observing else (PAL_AMBER if pending_save else PAL_IRON_EDGE)
		draw_rect(Rect2(Vector2(0.5, 0.5), size - Vector2.ONE), frame_tint, false, 1.0, false)
		draw_line(Vector2(8.0, 2.5), Vector2(size.x - 8.0, 2.5), PAL_CRIMSON if observing else PAL_CRIMSON_SOFT, 1.0, false)
		prims += 3

		# Left zone: recorded encounter tally plaque + 5 capacity brass notches.
		var tally_w := clampf(size.x * 0.21, 92.0, 168.0)
		var tally_rect := Rect2(8.0, 6.0, tally_w, size.y - 12.0)
		draw_rect(tally_rect, PAL_IRON_DARK, true)
		draw_rect(tally_rect, PAL_BRASS_DIM if total_count > 0 else PAL_IRON_EDGE, false, 1.0, false)
		var beacon_center := Vector2(tally_rect.position.x + 11.0, tally_rect.get_center().y)
		var beacon_tint := PAL_CRIMSON if observing else (PAL_AMBER if pending_save else (PAL_GOLD if total_count > 0 else PAL_IRON_EDGE))
		draw_colored_polygon(_diamond_points(beacon_center, 3.8 + (pulse * 0.7 if observing else 0.0)), beacon_tint)
		var tally_text := "%d/%d" % [total_count, HISTORY_CAP] if (filter_mode == 0 and visible_count == total_count) else "%d:%d" % [visible_count, total_count]
		_draw_centered_text(font, Vector2(tally_rect.position.x + tally_w * 0.52, tally_rect.get_center().y - 3.5), tally_text, TYPE.CAPTION, PAL_IVORY if total_count > 0 else PAL_IVORY_MUTED)
		prims += 4

		var notch_y := tally_rect.end.y - 4.5
		var notch_start := tally_rect.position.x + 22.0
		var notch_span := maxf(24.0, tally_rect.size.x - 30.0)
		var notch_w := maxf(3.0, (notch_span - 12.0) / 5.0)
		for idx in range(5):
			var threshold := (idx + 1) * 4
			var lit := total_count >= threshold or (total_count > idx * 4 and total_count < threshold)
			var notch_tint := PAL_GOLD if total_count >= threshold else (PAL_BRASS if lit else PAL_SLATE_WELL)
			draw_rect(Rect2(notch_start + float(idx) * (notch_w + 3.0), notch_y, notch_w, 2.5), notch_tint, true)
			prims += 1

		# Center-left zone: filter mode crest & comparison clasp.
		var crest_x := tally_rect.end.x + 8.0
		var crest_w := clampf(size.x * 0.14, 58.0, 112.0)
		var crest_rect := Rect2(crest_x, 6.0, crest_w, size.y - 12.0)
		draw_rect(crest_rect, PAL_PARCHMENT, true)
		var crest_edge := PAL_GOLD if comparing else (PAL_CRIMSON if filter_mode == 1 else (PAL_BRASS if filter_mode > 0 else PAL_IRON_EDGE))
		draw_rect(crest_rect, crest_edge, false, 1.0, false)
		prims += 2

		var emblem_center := Vector2(crest_rect.position.x + (crest_w * 0.34 if comparing else crest_w * 0.5), crest_rect.get_center().y)
		if filter_mode == 0:
			# All records: crossed bronze lozenge crest.
			draw_colored_polygon(_diamond_points(emblem_center, 6.5), PAL_BRASS_DIM)
			draw_arc(emblem_center, 8.5, 0.0, TAU, 16, PAL_BRASS, 1.2, false)
			prims += 2
		elif filter_mode == 1:
			# Defeat filter: fractured crimson shield crest.
			draw_colored_polygon(_diamond_points(emblem_center, 6.8), PAL_CRIMSON_DEEP)
			draw_line(emblem_center + Vector2(-5.5, -5.0), emblem_center + Vector2(5.5, 5.0), PAL_CRIMSON, 1.6, false)
			draw_line(emblem_center + Vector2(5.5, -5.0), emblem_center + Vector2(-5.5, 5.0), PAL_GOLD_GLINT, 1.1, false)
			prims += 3
		elif filter_mode == 2:
			# Manual finish filter: sheathed brass wax signet with needle spine.
			draw_circle(emblem_center, 6.8, PAL_AMBER_DEEP)
			draw_arc(emblem_center, 6.8, 0.0, TAU, 16, PAL_GOLD, 1.3, false)
			draw_line(emblem_center + Vector2(0.0, -5.5), emblem_center + Vector2(0.0, 5.5), PAL_IVORY, 1.3, false)
			prims += 3
		else:
			# Overlay exit filter: iron arch gateway crest.
			var arch := PackedVector2Array([
				emblem_center + Vector2(-6.0, 6.0),
				emblem_center + Vector2(-6.0, -3.0),
				emblem_center + Vector2(0.0, -7.0),
				emblem_center + Vector2(6.0, -3.0),
				emblem_center + Vector2(6.0, 6.0),
			])
			draw_polyline(arch, PAL_SAGE_TEAL, 1.5, false)
			draw_line(emblem_center + Vector2(-8.0, 6.0), emblem_center + Vector2(8.0, 6.0), PAL_IRON_EDGE, 1.2, false)
			prims += 2

		if comparing:
			var ring_center := Vector2(crest_rect.position.x + crest_w * 0.72, crest_rect.get_center().y)
			draw_arc(ring_center + Vector2(-3.2, 0.0), 4.6, 0.0, TAU, 12, PAL_GOLD, 1.2, false)
			draw_arc(ring_center + Vector2(3.2, 0.0), 4.6, 0.0, TAU, 12, PAL_CRIMSON, 1.2, false)
			prims += 2

		# Right zone: twin rhythm bars — Damage Taken (top) vs Parry/Stagger Rhythm (bottom).
		var bars_x := crest_rect.end.x + 10.0
		var readout_w := 56.0
		var track_w := maxf(48.0, size.x - bars_x - readout_w - 14.0)
		var bar_h := 9.0
		var top_y := 8.0
		var bot_y := size.y - 8.0 - bar_h

		# Top bar: incoming damage taken.
		var dmg_track := Rect2(bars_x, top_y, track_w, bar_h)
		draw_rect(dmg_track, PAL_SLATE_WELL, true)
		draw_rect(dmg_track, PAL_CRIMSON_SOFT if has_record else PAL_IRON_EDGE, false, 1.0, false)
		prims += 2
		if has_record and incoming_damage > 0:
			var dmg_scale := maxf(8.0, float(incoming_damage + guard_count * 2 + maxi(1, strike_hits)))
			var dmg_ratio := clampf(float(incoming_damage) / dmg_scale, 0.08, 1.0)
			draw_rect(Rect2(bars_x + 1.0, top_y + 1.0, (track_w - 2.0) * dmg_ratio, bar_h - 2.0), PAL_CRIMSON, true)
			prims += 1
		var dmg_label := "-%d" % incoming_damage if has_record else "-"
		_draw_centered_text(font, Vector2(dmg_track.end.x + readout_w * 0.52, top_y + bar_h * 0.5), dmg_label, TYPE.BREADCRUMB, PAL_CRIMSON if (has_record and incoming_damage > 0) else PAL_IVORY_MUTED)
		prims += 1

		# Bottom bar: guard / perfect-parry & strike rhythm.
		var parry_track := Rect2(bars_x, bot_y, track_w, bar_h)
		draw_rect(parry_track, PAL_SLATE_WELL, true)
		draw_rect(parry_track, PAL_BRASS_DIM if has_record else PAL_IRON_EDGE, false, 1.0, false)
		prims += 2
		if has_record and (guard_count > 0 or strike_hits > 0):
			var rhythm_total := maxf(6.0, float(guard_count * 2 + strike_hits + incoming_damage))
			var guard_ratio := clampf(float(guard_count * 2 + strike_hits) / rhythm_total, 0.10, 1.0)
			var fill_w := (track_w - 2.0) * guard_ratio
			draw_rect(Rect2(bars_x + 1.0, bot_y + 1.0, fill_w, bar_h - 2.0), PAL_BRASS, true)
			prims += 1
			if perfect_count > 0:
				var perf_ratio := clampf(float(perfect_count) / maxf(1.0, float(maxi(guard_count, perfect_count))), 0.18, 1.0)
				draw_rect(Rect2(bars_x + 1.0, bot_y + 2.0, fill_w * perf_ratio, bar_h - 4.0), PAL_GOLD_GLINT, true)
				prims += 1
			# Rhythm cadence pip near tip.
			draw_circle(Vector2(bars_x + 1.0 + fill_w, bot_y + bar_h * 0.5), 2.2 + (pulse * 0.4 if observing else 0.0), PAL_GOLD)
			prims += 1
		var parry_label := "%d/%d" % [perfect_count, guard_count] if has_record else "-"
		_draw_centered_text(font, Vector2(parry_track.end.x + readout_w * 0.52, bot_y + bar_h * 0.5), parry_label, TYPE.BREADCRUMB, PAL_GOLD if (has_record and perfect_count > 0) else (PAL_IVORY if has_record else PAL_IVORY_MUTED))
		prims += 1

		last_primitive_count = prims


class ScholarMagnifierFindBanner extends _ScholarTacticsBanner:
	const PULSE_SPEED := 2.6

	var find_state: String = "empty"
	var case_sensitive: bool = false
	var current_index: int = -1
	var total_hits: int = 0
	var is_limited: bool = false
	var selected_ratio: float = 0.0
	var tick_ratios: PackedFloat32Array = PackedFloat32Array()

	func _init() -> void:
		name = "ScholarMagnifierFindBanner"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(360, 40)

	func sync_find(query_text: String, next_case_sensitive: bool, next_report: Dictionary, next_selected: int) -> void:
		case_sensitive = next_case_sensitive
		var ok := bool(next_report.get("ok", false))
		var matches: Array = next_report.get("matches", []) if next_report.get("matches") is Array else []
		total_hits = matches.size()
		is_limited = bool(next_report.get("limited", false))
		current_index = next_selected if (next_selected >= 0 and next_selected < total_hits) else -1
		tick_ratios = PackedFloat32Array()
		selected_ratio = 0.0

		if next_report.is_empty():
			find_state = "empty"
		elif not ok:
			find_state = "rejected"
		elif query_text.is_empty():
			find_state = "empty"
		elif total_hits == 0:
			find_state = "zero_hit"
		else:
			find_state = "active_hit"
			var body_len := maxi(1, String(next_report.get("text", "")).length())
			if current_index >= 0:
				var hit_item: Variant = matches[current_index]
				if hit_item is Dictionary:
					selected_ratio = clampf(float(hit_item.get("start", 0)) / float(body_len), 0.0, 1.0)
			var count := mini(total_hits, MAX_RULER_TICKS)
			for idx in range(count):
				var sample_idx := idx if total_hits <= MAX_RULER_TICKS else int(round(float(idx) * float(total_hits - 1) / float(maxi(1, count - 1))))
				var sample: Variant = matches[clampi(sample_idx, 0, total_hits - 1)]
				if sample is Dictionary:
					tick_ratios.append(clampf(float(sample.get("start", 0)) / float(body_len), 0.0, 1.0))

		queue_redraw()

	func _process(delta: float) -> void:
		_step_motion(delta, find_state == "active_hit", PULSE_SPEED)

	func _draw() -> void:
		var prims := 0
		if size.x < 96.0 or size.y < 24.0:
			last_primitive_count = 0
			return
		var font := _resolve_font()
		var pulse := 0.5 + 0.5 * sin(pulse_phase) if MOTION.enabled else 0.5

		# Brass optical lens chamber & frame.
		draw_rect(Rect2(Vector2.ZERO, size), PAL_BACKPLATE, true)
		var border_tint := PAL_GOLD if find_state == "active_hit" else (PAL_CRIMSON if find_state in ["zero_hit", "rejected"] else PAL_BRASS_DIM)
		draw_rect(Rect2(Vector2(0.5, 0.5), size - Vector2.ONE), border_tint, false, 1.0, false)
		draw_line(Vector2(8.0, size.y - 2.5), Vector2(size.x - 8.0, size.y - 2.5), PAL_BRASS_HAIRLINE, 1.0, false)
		prims += 3

		# Left zone: brass optical reading lens emblem.
		var lens_center := Vector2(26.0, size.y * 0.46)
		var lens_r := minf(10.5, size.y * 0.28)
		var glass_tint := PAL_SAGE_DEEP if find_state == "active_hit" else (PAL_CRIMSON_DEEP if find_state in ["zero_hit", "rejected"] else PAL_SLATE_WELL)
		var rim_tint := PAL_GOLD if find_state == "active_hit" else (PAL_CRIMSON if find_state in ["zero_hit", "rejected"] else PAL_BRASS)
		draw_circle(lens_center, lens_r, glass_tint)
		draw_arc(lens_center, lens_r, 0.0, TAU, 18, rim_tint, 1.5, false)
		draw_line(lens_center + Vector2(lens_r * 0.72, lens_r * 0.72), lens_center + Vector2(lens_r + 6.5, lens_r + 5.5), PAL_BRASS, 2.0, false)
		prims += 3
		if find_state == "active_hit":
			draw_circle(lens_center + Vector2(-3.0, -3.0), 2.1 + pulse * 0.4, PAL_GOLD_GLINT)
			prims += 1
		elif find_state in ["zero_hit", "rejected"]:
			draw_line(lens_center + Vector2(-4.5, -4.5), lens_center + Vector2(4.5, 4.5), PAL_CRIMSON, 1.4, false)
			draw_line(lens_center + Vector2(4.5, -4.5), lens_center + Vector2(-4.5, 4.5), PAL_CRIMSON, 1.4, false)
			prims += 2
		else:
			draw_line(lens_center + Vector2(-4.0, 0.0), lens_center + Vector2(4.0, 0.0), PAL_BRASS_DIM, 1.0, false)
			prims += 1

		# Rightmost seals: Hit count plaque & Case-Sensitivity ("Aa") seal.
		var seal_w := 44.0
		var count_w := clampf(size.x * 0.14, 62.0, 96.0)
		var seal_rect := Rect2(size.x - seal_w - 8.0, 6.0, seal_w, size.y - 12.0)
		var count_rect := Rect2(seal_rect.position.x - count_w - 8.0, 6.0, count_w, size.y - 12.0)

		# Center zone: manuscript line-match ruler.
		var ruler_x := 50.0
		var ruler_w := maxf(44.0, count_rect.position.x - ruler_x - 10.0)
		var ruler_rect := Rect2(ruler_x, 9.0, ruler_w, size.y - 18.0)
		draw_rect(ruler_rect, PAL_PARCHMENT, true)
		draw_rect(ruler_rect, PAL_BRASS_DIM if find_state != "zero_hit" else PAL_CRIMSON_SOFT, false, 1.0, false)
		var mid_y := ruler_rect.get_center().y
		draw_line(Vector2(ruler_rect.position.x + 4.0, mid_y), Vector2(ruler_rect.end.x - 4.0, mid_y), PAL_BRASS_HAIRLINE, 1.0, false)
		prims += 3

		if find_state == "active_hit":
			var usable_w := maxf(8.0, ruler_rect.size.x - 12.0)
			for ratio in tick_ratios:
				var tx := ruler_rect.position.x + 6.0 + usable_w * ratio
				draw_line(Vector2(tx, ruler_rect.position.y + 3.0), Vector2(tx, ruler_rect.end.y - 3.0), PAL_SAGE_TEAL, 1.5, false)
				prims += 1
			var active_x := ruler_rect.position.x + 6.0 + usable_w * selected_ratio
			draw_line(Vector2(active_x, ruler_rect.position.y + 1.0), Vector2(active_x, ruler_rect.end.y - 1.0), PAL_GOLD, 2.0, false)
			draw_colored_polygon(_diamond_points(Vector2(active_x, mid_y), 3.6 + pulse * 0.6), PAL_GOLD_GLINT)
			prims += 2
		elif find_state == "zero_hit":
			draw_line(Vector2(ruler_rect.position.x + 8.0, mid_y), Vector2(ruler_rect.end.x - 8.0, mid_y), PAL_CRIMSON_SOFT, 1.4, false)
			prims += 1
		elif find_state == "rejected":
			draw_line(Vector2(ruler_rect.position.x + 8.0, ruler_rect.position.y + 4.0), Vector2(ruler_rect.end.x - 8.0, ruler_rect.end.y - 4.0), PAL_AMBER, 1.4, false)
			prims += 1

		# Hit counter plaque.
		draw_rect(count_rect, PAL_IRON_DARK, true)
		draw_rect(count_rect, PAL_SAGE_TEAL if find_state == "active_hit" else (PAL_CRIMSON if find_state in ["zero_hit", "rejected"] else PAL_IRON_EDGE), false, 1.0, false)
		var count_text := "-"
		if find_state == "active_hit":
			count_text = "%d/%d%s" % [current_index + 1, total_hits, "+" if is_limited else ""]
		elif find_state == "zero_hit":
			count_text = "0/0"
		elif find_state == "rejected":
			count_text = "!"
		var count_tint := PAL_GOLD_GLINT if find_state == "active_hit" else (PAL_CRIMSON if find_state == "zero_hit" else (PAL_AMBER if find_state == "rejected" else PAL_IVORY_MUTED))
		_draw_centered_text(font, count_rect.get_center(), count_text, TYPE.CAPTION, count_tint)
		prims += 3

		# Case-sensitivity wax/brass seal ("Aa").
		draw_rect(seal_rect, PAL_AMBER_DEEP if case_sensitive else PAL_SLATE_WELL, true)
		draw_rect(seal_rect, PAL_AMBER if case_sensitive else PAL_IRON_EDGE, false, 1.3 if case_sensitive else 1.0, false)
		_draw_centered_text(font, seal_rect.get_center(), "Aa", TYPE.CAPTION, PAL_GOLD_GLINT if case_sensitive else PAL_IVORY_MUTED)
		prims += 3
		if case_sensitive:
			draw_colored_polygon(_diamond_points(Vector2(seal_rect.get_center().x, seal_rect.position.y), 2.5), PAL_GOLD)
			prims += 1

		last_primitive_count = prims


class DetachedSourceFolioBanner extends _ScholarTacticsBanner:
	const PULSE_SPEED := 2.1
	const MAX_PIPS := 12

	var active_index: int = -1
	var total_sources: int = 0
	var category_kind: String = "codex"
	var detached_locked: bool = false

	func _init() -> void:
		name = "DetachedSourceFolioBanner"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(360, 40)

	static func _normalize_category(raw: String) -> String:
		var token := raw.to_lower().strip_edges()
		if token in ["evidence", "quest", "people", "voice", "guide"]:
			return token
		return "codex"

	func sync_folio(next_index: int, next_total: int, next_category_kind: String, next_detached_locked: bool) -> void:
		total_sources = clampi(next_total, 0, MAX_PIPS)
		active_index = clampi(next_index, 0, total_sources - 1) if total_sources > 0 else -1
		category_kind = _normalize_category(next_category_kind)
		detached_locked = next_detached_locked and total_sources > 0
		queue_redraw()

	func _process(delta: float) -> void:
		_step_motion(delta, detached_locked, PULSE_SPEED)

	func _draw() -> void:
		var prims := 0
		if size.x < 96.0 or size.y < 24.0:
			last_primitive_count = 0
			return
		var font := _resolve_font()
		var pulse := 0.5 + 0.5 * sin(pulse_phase) if MOTION.enabled else 0.5

		# Illuminated witness-codex parchment header & gilded folio trim.
		draw_rect(Rect2(Vector2.ZERO, size), PAL_BACKPLATE, true)
		draw_rect(Rect2(Vector2(3.0, 3.0), size - Vector2(6.0, 6.0)), PAL_PARCHMENT_WARM if detached_locked else PAL_PARCHMENT, true)
		draw_rect(Rect2(Vector2(0.5, 0.5), size - Vector2.ONE), PAL_GOLD if detached_locked else PAL_BRASS_DIM, false, 1.0, false)
		prims += 3

		# Left zone: detached reader lock emblem + crimson silk bookmark ticks.
		var lock_x := 26.0
		var lock_y := size.y * 0.54
		var lock_tint := PAL_GOLD if detached_locked else PAL_IRON_EDGE
		draw_arc(Vector2(lock_x, lock_y - 5.5), 5.0, PI, TAU, 12, lock_tint, 1.5, false)
		draw_rect(Rect2(lock_x - 6.5, lock_y - 5.5, 13.0, 10.5), PAL_IRON_DARK, true)
		draw_rect(Rect2(lock_x - 6.5, lock_y - 5.5, 13.0, 10.5), lock_tint, false, 1.2, false)
		draw_circle(Vector2(lock_x, lock_y - 0.5), 1.8, PAL_GOLD_GLINT if detached_locked else PAL_IVORY_MUTED)
		draw_line(Vector2(11.0, 5.0), Vector2(11.0, size.y - 5.0), PAL_CRIMSON if detached_locked else PAL_CRIMSON_SOFT, 1.5, false)
		prims += 5

		# Right zones: index fraction plaque & citation category crest.
		var crest_w := 52.0
		var index_w := 58.0
		var crest_rect := Rect2(size.x - crest_w - 8.0, 6.0, crest_w, size.y - 12.0)
		var index_rect := Rect2(crest_rect.position.x - index_w - 8.0, 6.0, index_w, size.y - 12.0)

		# Center zone: linked sources codex pips threaded along crimson silk.
		var rail_left := 48.0
		var rail_right := maxf(rail_left + 32.0, index_rect.position.x - 12.0)
		var rail_y := size.y * 0.5
		draw_line(Vector2(rail_left, rail_y), Vector2(rail_right, rail_y), PAL_CRIMSON_SOFT if detached_locked else PAL_BRASS_HAIRLINE, 1.3, false)
		prims += 1

		if total_sources > 0:
			var span := maxf(12.0, rail_right - rail_left - 20.0)
			for idx in range(total_sources):
				var u := 0.5 if total_sources == 1 else float(idx) / float(total_sources - 1)
				var px := rail_left + 10.0 + span * u
				var center := Vector2(px, rail_y)
				if idx == active_index:
					draw_colored_polygon(_diamond_points(center, 6.0 + pulse * 0.5), PAL_GOLD)
					draw_circle(center, 2.1, PAL_GOLD_GLINT)
					prims += 2
				else:
					draw_colored_polygon(_diamond_points(center, 3.6), PAL_BRASS_DIM)
					prims += 1

		# Index fraction plaque ("1/3").
		draw_rect(index_rect, PAL_IRON_DARK, true)
		draw_rect(index_rect, PAL_BRASS if detached_locked else PAL_IRON_EDGE, false, 1.0, false)
		var idx_text := "%d/%d" % [active_index + 1, total_sources] if total_sources > 0 else "-"
		_draw_centered_text(font, index_rect.get_center(), idx_text, TYPE.CAPTION, PAL_IVORY if total_sources > 0 else PAL_IVORY_MUTED)
		prims += 3

		# Citation category crest cartouche.
		draw_rect(crest_rect, PAL_SLATE_WELL, true)
		var cat_tint := PAL_BRASS
		if category_kind == "evidence":
			cat_tint = PAL_CRIMSON
		elif category_kind == "quest":
			cat_tint = PAL_AMBER
		elif category_kind == "people":
			cat_tint = PAL_SAGE_TEAL
		elif category_kind == "voice":
			cat_tint = PAL_GOLD
		draw_rect(crest_rect, cat_tint if detached_locked else PAL_IRON_EDGE, false, 1.2, false)
		prims += 2

		var cc := crest_rect.get_center()
		if category_kind == "evidence":
			# Witness wax seal + crimson needle bar.
			draw_circle(cc, 7.0, PAL_CRIMSON_DEEP)
			draw_arc(cc, 7.0, 0.0, TAU, 16, PAL_GOLD, 1.2, false)
			draw_line(cc + Vector2(0.0, -5.0), cc + Vector2(0.0, 5.0), PAL_GOLD_GLINT, 1.3, false)
			prims += 3
		elif category_kind == "quest":
			# Four-point pilgrimage compass star.
			draw_colored_polygon(_diamond_points(cc, 6.8), PAL_AMBER_DEEP)
			draw_line(cc + Vector2(-8.0, 0.0), cc + Vector2(8.0, 0.0), PAL_AMBER, 1.3, false)
			draw_line(cc + Vector2(0.0, -8.0), cc + Vector2(0.0, 8.0), PAL_GOLD, 1.3, false)
			prims += 3
		elif category_kind == "people":
			# Witness lantern cloak arch.
			draw_arc(cc + Vector2(0.0, 2.0), 6.5, PI, TAU, 12, PAL_SAGE_TEAL, 1.5, false)
			draw_circle(cc + Vector2(0.0, -3.5), 2.8, PAL_SAGE_TEAL)
			draw_line(cc + Vector2(-6.5, 5.0), cc + Vector2(6.5, 5.0), PAL_BRASS_DIM, 1.2, false)
			prims += 3
		elif category_kind == "voice":
			# Concentric bell-resonance arcs.
			draw_arc(cc, 3.6, 0.0, TAU, 12, PAL_GOLD_GLINT, 1.2, false)
			draw_arc(cc, 7.2, -0.8, 0.8, 8, PAL_GOLD, 1.3, false)
			draw_arc(cc, 7.2, PI - 0.8, PI + 0.8, 8, PAL_GOLD, 1.3, false)
			prims += 3
		else:
			# Open codex twin-leaf chevron.
			var left_leaf := PackedVector2Array([cc + Vector2(-8.0, -4.0), cc + Vector2(0.0, -1.5), cc + Vector2(0.0, 6.0), cc + Vector2(-8.0, 3.5)])
			var right_leaf := PackedVector2Array([cc + Vector2(8.0, -4.0), cc + Vector2(0.0, -1.5), cc + Vector2(0.0, 6.0), cc + Vector2(8.0, 3.5)])
			draw_polyline(left_leaf, PAL_BRASS, 1.3, false)
			draw_polyline(right_leaf, PAL_BRASS, 1.3, false)
			prims += 2

		last_primitive_count = prims


class ProfileDiffVernierBanner extends _ScholarTacticsBanner:
	const PULSE_SPEED := 2.2

	var left_index: int = -1
	var right_index: int = -1
	var scope_index: int = 0
	var changed_count: int = 0
	var same_count: int = 0
	var only_changes: bool = true
	var comparison_state: String = "insufficient"

	func _init() -> void:
		name = "ProfileDiffVernierBanner"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(360, 42)

	func sync_comparison(
		next_left_index: int,
		next_right_index: int,
		next_scope: int,
		next_changed: int,
		next_same: int,
		next_only_changes: bool,
		next_state: String
	) -> void:
		left_index = next_left_index if (next_left_index >= 0 and next_left_index < ROMAN_SLOTS.size()) else -1
		right_index = next_right_index if (next_right_index >= 0 and next_right_index < ROMAN_SLOTS.size()) else -1
		scope_index = clampi(next_scope, 0, 3)
		changed_count = maxi(0, next_changed)
		same_count = maxi(0, next_same)
		only_changes = next_only_changes
		comparison_state = next_state if next_state in ["diff", "identical", "stale", "insufficient", "error"] else "insufficient"
		queue_redraw()

	func _process(delta: float) -> void:
		_step_motion(delta, comparison_state in ["diff", "identical"], PULSE_SPEED)

	func _signet_label(side: String, idx: int) -> String:
		if idx < 0 or idx >= ROMAN_SLOTS.size():
			return "%s·-" % side
		return "%s·%s" % [side, ROMAN_SLOTS[idx]]

	func _draw() -> void:
		var prims := 0
		if size.x < 120.0 or size.y < 24.0:
			last_primitive_count = 0
			return
		var font := _resolve_font()
		var pulse := 0.5 + 0.5 * sin(pulse_phase) if MOTION.enabled else 0.5
		var active_pair := comparison_state in ["diff", "identical"]

		# Dual-signet vernier backplate & brass frame.
		draw_rect(Rect2(Vector2.ZERO, size), PAL_BACKPLATE, true)
		var frame_tint := PAL_AMBER if comparison_state == "stale" else (PAL_CRIMSON if comparison_state == "error" else (PAL_SAGE_TEAL if comparison_state == "identical" else PAL_BRASS))
		if comparison_state == "insufficient":
			frame_tint = PAL_IRON_EDGE
		draw_rect(Rect2(Vector2(0.5, 0.5), size - Vector2.ONE), frame_tint, false, 1.0, false)
		var rail_y := size.y * 0.5
		draw_line(Vector2(44.0, rail_y), Vector2(size.x - 44.0, rail_y), PAL_BRASS_HAIRLINE, 1.0, false)
		prims += 3

		# Left Profile Signet (crimson-brass ring).
		var signet_r := minf(14.0, size.y * 0.36)
		var left_center := Vector2(24.0, rail_y)
		var right_center := Vector2(size.x - 24.0, rail_y)
		draw_circle(left_center, signet_r, PAL_PARCHMENT_WARM if active_pair else PAL_IRON_DARK)
		draw_arc(left_center, signet_r, 0.0, TAU, 18, PAL_CRIMSON if active_pair else PAL_IRON_EDGE, 1.4, false)
		_draw_centered_text(font, left_center, _signet_label("L", left_index), TYPE.BREADCRUMB, PAL_IVORY if left_index >= 0 else PAL_IVORY_MUTED)
		prims += 3

		# Right Profile Signet (verdigris-brass ring).
		draw_circle(right_center, signet_r, PAL_PARCHMENT_WARM if active_pair else PAL_IRON_DARK)
		draw_arc(right_center, signet_r, 0.0, TAU, 18, PAL_SAGE_TEAL if active_pair else PAL_IRON_EDGE, 1.4, false)
		_draw_centered_text(font, right_center, _signet_label("R", right_index), TYPE.BREADCRUMB, PAL_IVORY if right_index >= 0 else PAL_IVORY_MUTED)
		prims += 3

		# Left-center Scope Emblem cartouche.
		var scope_w := 48.0
		var scope_rect := Rect2(48.0, 6.0, scope_w, size.y - 12.0)
		draw_rect(scope_rect, PAL_PARCHMENT, true)
		draw_rect(scope_rect, PAL_BRASS if active_pair else PAL_IRON_EDGE, false, 1.0, false)
		prims += 2
		var sc := scope_rect.get_center()
		if scope_index == 0:
			# All saved values: brass 4-cardinal reticle.
			draw_arc(sc, 6.5, 0.0, TAU, 16, PAL_GOLD, 1.2, false)
			draw_line(sc + Vector2(-9.0, 0.0), sc + Vector2(9.0, 0.0), PAL_BRASS, 1.0, false)
			draw_line(sc + Vector2(0.0, -9.0), sc + Vector2(0.0, 9.0), PAL_BRASS, 1.0, false)
			prims += 3
		elif scope_index == 1:
			# Settings only: twin brass calibration sliders.
			draw_line(sc + Vector2(-10.0, -4.0), sc + Vector2(10.0, -4.0), PAL_BRASS, 1.3, false)
			draw_line(sc + Vector2(-10.0, 4.0), sc + Vector2(10.0, 4.0), PAL_BRASS, 1.3, false)
			draw_colored_polygon(_diamond_points(sc + Vector2(-3.0, -4.0), 3.0), PAL_GOLD_GLINT)
			draw_colored_polygon(_diamond_points(sc + Vector2(4.0, 4.0), 3.0), PAL_GOLD_GLINT)
			prims += 4
		elif scope_index == 2:
			# Keyboard + mouse: beveled keycap silhouette.
			draw_rect(Rect2(sc.x - 8.5, sc.y - 6.5, 17.0, 13.0), PAL_SLATE_WELL, true)
			draw_rect(Rect2(sc.x - 8.5, sc.y - 6.5, 17.0, 13.0), PAL_GOLD, false, 1.3, false)
			draw_line(sc + Vector2(-4.0, 2.5), sc + Vector2(4.0, 2.5), PAL_IVORY, 1.2, false)
			prims += 3
		else:
			# Gamepad: twin analog-ring crest.
			draw_arc(sc + Vector2(-5.5, 0.0), 4.8, 0.0, TAU, 12, PAL_SAGE_TEAL, 1.3, false)
			draw_arc(sc + Vector2(5.5, 0.0), 4.8, 0.0, TAU, 12, PAL_GOLD, 1.3, false)
			draw_line(sc + Vector2(-1.5, -3.5), sc + Vector2(1.5, -3.5), PAL_BRASS, 1.2, false)
			prims += 3

		# Right-center Ratio Readout plaque.
		var ratio_w := clampf(size.x * 0.12, 58.0, 88.0)
		var ratio_rect := Rect2(size.x - 48.0 - ratio_w, 6.0, ratio_w, size.y - 12.0)
		draw_rect(ratio_rect, PAL_IRON_DARK, true)
		draw_rect(ratio_rect, PAL_CRIMSON if comparison_state == "diff" else (PAL_SAGE_TEAL if comparison_state == "identical" else (PAL_AMBER if comparison_state == "stale" else PAL_IRON_EDGE)), false, 1.0, false)
		var ratio_text := "-"
		if active_pair:
			ratio_text = "%d:%d" % [changed_count, same_count]
		elif comparison_state in ["stale", "error"]:
			ratio_text = "!"
		var ratio_tint := PAL_AMBER if comparison_state == "stale" else (PAL_CRIMSON if comparison_state in ["diff", "error"] else (PAL_SAGE_TEAL if comparison_state == "identical" else PAL_IVORY_MUTED))
		_draw_centered_text(font, ratio_rect.get_center(), ratio_text, TYPE.CAPTION, ratio_tint)
		prims += 3

		# Center Vernier Bridge: 10 calibrated changed-vs-identical pips + vernier needle.
		var bridge_left := scope_rect.end.x + 10.0
		var bridge_right := maxf(bridge_left + 44.0, ratio_rect.position.x - 10.0)
		var bridge_w := bridge_right - bridge_left
		var pip_gap := 4.0
		var pip_w := maxf(3.0, (bridge_w - pip_gap * float(VERNIER_PIPS - 1)) / float(VERNIER_PIPS))
		var pip_h := 11.0
		var pip_y := rail_y - pip_h * 0.5

		if comparison_state in ["stale", "error"]:
			var warn_tint := PAL_AMBER if comparison_state == "stale" else PAL_CRIMSON
			for idx in range(3):
				var sx := bridge_left + bridge_w * (0.25 + float(idx) * 0.25)
				draw_line(Vector2(sx - 6.0, pip_y + pip_h), Vector2(sx + 6.0, pip_y), warn_tint, 1.6, false)
				prims += 1
		else:
			var total_items := changed_count + same_count
			var changed_pips := 0
			if active_pair and total_items > 0:
				var raw_pips := int(round(float(VERNIER_PIPS) * float(changed_count) / float(total_items)))
				changed_pips = clampi(raw_pips, 1 if changed_count > 0 else 0, VERNIER_PIPS if same_count == 0 else VERNIER_PIPS - 1)
			for idx in range(VERNIER_PIPS):
				var px := bridge_left + float(idx) * (pip_w + pip_gap)
				var pip_tint := PAL_SLATE_WELL
				if active_pair and total_items > 0:
					if idx < changed_pips:
						pip_tint = PAL_CRIMSON if idx == changed_pips - 1 else PAL_AMBER
					else:
						pip_tint = PAL_SAGE_DEEP if only_changes else PAL_SAGE_TEAL
				draw_rect(Rect2(px, pip_y, pip_w, pip_h), pip_tint, true)
				prims += 1
			if active_pair and total_items > 0:
				var split_x := bridge_left + float(changed_pips) * (pip_w + pip_gap) - (pip_gap * 0.5 if changed_pips > 0 else 0.0)
				split_x = clampf(split_x, bridge_left, bridge_right)
				var needle := PackedVector2Array([
					Vector2(split_x, pip_y - 4.0 - pulse * 0.6),
					Vector2(split_x + 3.0, pip_y - 1.0),
					Vector2(split_x, pip_y + pip_h + 4.0),
					Vector2(split_x - 3.0, pip_y - 1.0),
				])
				draw_polyline(needle, PAL_GOLD_GLINT, 1.3, false)
				prims += 1

		last_primitive_count = prims
