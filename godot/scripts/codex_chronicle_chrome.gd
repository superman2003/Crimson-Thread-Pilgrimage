extends RefCounted
## Original procedural gothic-bronze, dark-vellum, sealing-wax, apothecary-amber,
## and crimson-silk chrome banners for the four codex & chronicle windows of
## 《绯线巡礼》:
## 1. CreditsMemorialHeader    (credits_reader.gd)
## 2. KnownWishVotiveBanner    (known_wish_dialog.gd)
## 3. ResourceApothecaryBanner (resource_purpose_dialog.gd)
## 4. ProfileSignetBanner      (settings_profiles_desk.gd)
##
## Hard invariants:
## - Non-interactive (MOUSE_FILTER_IGNORE, FOCUS_NONE), default name set in _init() only.
## - GLES3-safe non-antialiased primitives only (< 50 primitives per control).
## - Named top-level const PAL_* palette only (zero inline Color() literals in methods).
## - Shared ui_type_scale.gd font sizes and GlobalTypeface.otf resolution only.
## - Zero untranslated Chinese strings; decorative_motion.gd freeze honored strictly.

const MOTION := preload("res://scripts/decorative_motion.gd")
const TYPE := preload("res://scripts/ui_type_scale.gd")
const GLOBAL_FONT_PATH := "res://assets/fonts/GlobalTypeface.otf"

# Forged bronze, dark slate vellum, antique gold, sealing wax, amber resin & crimson silk.
const PAL_BACKPLATE := Color(0.067, 0.094, 0.114, 0.96)
const PAL_VELLUM := Color(0.110, 0.141, 0.161, 0.96)
const PAL_VELLUM_ACTIVE := Color(0.169, 0.133, 0.125, 0.98)
const PAL_VELLUM_GOLD := Color(0.157, 0.149, 0.114, 0.98)
const PAL_VELLUM_ALERT := Color(0.184, 0.106, 0.114, 0.98)
const PAL_SLATE_WELL := Color(0.051, 0.075, 0.090, 0.98)
const PAL_SLATE_EMPTY := Color(0.082, 0.114, 0.133, 0.92)
const PAL_SLATE_EDGE := Color(0.243, 0.302, 0.333, 0.86)
const PAL_BRONZE := Color(0.698, 0.569, 0.408, 0.96)
const PAL_BRONZE_DIM := Color(0.412, 0.341, 0.259, 0.82)
const PAL_BRONZE_HAIRLINE := Color(0.698, 0.569, 0.408, 0.38)
const PAL_GOLD := Color(0.867, 0.722, 0.467, 0.98)
const PAL_GOLD_SOFT := Color(0.761, 0.627, 0.435, 0.58)
const PAL_GLINT := Color(0.965, 0.863, 0.635, 1.0)
const PAL_AMBER := Color(0.886, 0.616, 0.251, 0.98)
const PAL_AMBER_DIM := Color(0.510, 0.365, 0.176, 0.85)
const PAL_CRIMSON := Color(0.780, 0.294, 0.290, 0.96)
const PAL_CRIMSON_BRIGHT := Color(0.914, 0.369, 0.341, 0.98)
const PAL_CRIMSON_SOFT := Color(0.780, 0.294, 0.290, 0.45)
const PAL_WAX_RED := Color(0.580, 0.176, 0.184, 0.98)
const PAL_WAX_RIM := Color(0.855, 0.471, 0.427, 0.96)
const PAL_VERDIGRIS := Color(0.322, 0.639, 0.565, 0.96)
const PAL_SALT_CYAN := Color(0.455, 0.745, 0.820, 0.96)
const PAL_BONE_IVORY := Color(0.906, 0.851, 0.741, 0.98)
const PAL_IVORY_MUTED := Color(0.580, 0.616, 0.608, 0.90)
const PAL_TEXT_GOLD := Color(0.945, 0.824, 0.576, 1.0)
const PAL_TEXT_CRIMSON := Color(0.922, 0.506, 0.455, 1.0)

# Six pilgrimage region votive wax hues (Ch01..Ch06).
const PAL_BIOME_MOSS := Color(0.380, 0.659, 0.478, 0.96)
const PAL_BIOME_FOUNDRY := Color(0.435, 0.616, 0.757, 0.96)
const PAL_BIOME_ARCHIVE := Color(0.737, 0.824, 0.871, 0.96)
const PAL_BIOME_GREENHOUSE := Color(0.855, 0.631, 0.314, 0.96)
const PAL_BIOME_OBSIDIAN := Color(0.776, 0.365, 0.329, 0.96)
const PAL_BIOME_CROWN := Color(0.914, 0.808, 0.553, 0.96)

const ROMAN_SIX: Array[String] = ["I", "II", "III", "IV", "V", "VI"]
const GROUP_TAGS: Array[String] = ["*", "I", "II", "III", "IV"]
const PURPOSE_KEYS: Array[String] = ["craft", "exchange", "upgrade", "quest"]
const SIX_REGIONS: Array[String] = [
	"demo_ch01_moss_bell_court",
	"demo_ch02_rain_foundry_canal",
	"demo_ch03_saltwhite_archive",
	"demo_ch04_broken_string_greenhouse",
	"demo_ch05_obsidian_pilgrim_road",
	"demo_ch06_silent_crown_core",
]
const BIOME_PALETTE: Array[Color] = [
	PAL_BIOME_MOSS,
	PAL_BIOME_FOUNDRY,
	PAL_BIOME_ARCHIVE,
	PAL_BIOME_GREENHOUSE,
	PAL_BIOME_OBSIDIAN,
	PAL_BIOME_CROWN,
]


class _ChronicleBanner extends Control:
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

	func _draw_frame_plate() -> int:
		draw_rect(Rect2(Vector2.ZERO, size), PAL_BACKPLATE, true)
		draw_rect(Rect2(Vector2(0.5, 0.5), size - Vector2.ONE), PAL_BRONZE_DIM, false, 1.0, false)
		draw_line(Vector2(10.0, size.y * 0.5), Vector2(size.x - 10.0, size.y * 0.5), PAL_BRONZE_HAIRLINE, 1.0, false)
		var corners := PackedVector2Array([
			Vector2(4.0, 4.0), Vector2(11.0, 4.0),
			Vector2(4.0, 4.0), Vector2(4.0, 10.0),
			Vector2(size.x - 11.0, 4.0), Vector2(size.x - 4.0, 4.0),
			Vector2(size.x - 4.0, 4.0), Vector2(size.x - 4.0, 10.0),
			Vector2(4.0, size.y - 4.0), Vector2(11.0, size.y - 4.0),
			Vector2(4.0, size.y - 10.0), Vector2(4.0, size.y - 4.0),
			Vector2(size.x - 11.0, size.y - 4.0), Vector2(size.x - 4.0, size.y - 4.0),
			Vector2(size.x - 4.0, size.y - 10.0), Vector2(size.x - 4.0, size.y - 4.0),
		])
		draw_multiline(corners, PAL_BRONZE, 1.2, false)
		return 4

	static func _diamond_points(center: Vector2, radius: float) -> PackedVector2Array:
		return PackedVector2Array([
			center + Vector2(0.0, -radius),
			center + Vector2(radius, 0.0),
			center + Vector2(0.0, radius),
			center + Vector2(-radius, 0.0),
		])

	static func _hex_points(center: Vector2, radius: float) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for idx in range(6):
			var angle := -PI * 0.5 + float(idx) * TAU / 6.0
			pts.append(center + Vector2(cos(angle), sin(angle)) * radius)
		return pts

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


class CreditsMemorialHeader extends _ChronicleBanner:
	const PULSE_SPEED := 1.6
	const MAX_PIPS := 20
	var active_group_slot: int = 0
	var filtered_count: int = 0
	var total_count: int = 0
	var selected_index: int = -1
	var query_active: bool = false
	var has_error: bool = false

	func _init() -> void:
		name = "CreditsMemorialHeader"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(240, 42)

	func sync_chronicle(group_slot: int, filtered: int, total: int, selected_row: int = -1, search_active: bool = false, error_state: bool = false) -> void:
		active_group_slot = clampi(group_slot, 0, GROUP_TAGS.size() - 1)
		total_count = maxi(0, total)
		filtered_count = clampi(filtered, 0, maxi(total_count, filtered))
		selected_index = selected_row if (selected_row >= 0 and selected_row < filtered_count) else -1
		query_active = search_active
		has_error = error_state
		queue_redraw()

	func active_filter_key() -> String:
		match active_group_slot:
			1:
				return "project"
			2:
				return "engine"
			3:
				return "font"
			4:
				return "asset"
			_:
				return "all"

	func _process(delta: float) -> void:
		_step_motion(delta, not has_error and filtered_count > 0, PULSE_SPEED)

	func _draw() -> void:
		if size.x < 120.0 or size.y < 24.0:
			last_primitive_count = 0
			return
		var prims := _draw_frame_plate()
		var font := _resolve_font()
		var pulse := 0.5 + 0.5 * sin(pulse_phase) if MOTION.enabled else 0.5
		var cy := size.y * 0.5

		# Left gothic bell-and-needle colophon medallion.
		var emblem_c := Vector2(30.0, cy)
		var bell_tint := PAL_CRIMSON_BRIGHT if has_error else (PAL_GOLD if filtered_count > 0 else PAL_BRONZE_DIM)
		draw_arc(emblem_c, 14.0, PI, TAU, 12, PAL_BRONZE, 1.3, false)
		draw_line(emblem_c + Vector2(-13.0, 9.0), emblem_c + Vector2(13.0, -9.0), PAL_BONE_IVORY, 1.5, false)
		var bell_poly := PackedVector2Array([
			emblem_c + Vector2(-6.5, 6.0),
			emblem_c + Vector2(-4.5, -5.0),
			emblem_c + Vector2(0.0, -8.5),
			emblem_c + Vector2(4.5, -5.0),
			emblem_c + Vector2(6.5, 6.0),
		])
		draw_colored_polygon(bell_poly, bell_tint)
		draw_circle(emblem_c + Vector2(0.0, 8.0), 2.1 + pulse * 0.35, PAL_CRIMSON_BRIGHT if not has_error else PAL_WAX_RED)
		prims += 4

		# Right-side folio counter cartouche.
		var badge_w := 68.0
		var badge_x := size.x - badge_w - 10.0
		var badge_rect := Rect2(badge_x, 7.0, badge_w, size.y - 14.0)
		draw_rect(badge_rect, PAL_VELLUM_ALERT if has_error else (PAL_VELLUM_ACTIVE if query_active else PAL_VELLUM), true)
		draw_rect(badge_rect, PAL_CRIMSON_BRIGHT if has_error else (PAL_GOLD if filtered_count > 0 else PAL_SLATE_EDGE), false, 1.2, false)
		var counter_text := "!" if has_error else ("%d/%d" % [filtered_count, total_count])
		_draw_centered_text(font, badge_rect.get_center(), counter_text, TYPE.CAPTION, PAL_TEXT_CRIMSON if has_error else PAL_TEXT_GOLD)
		prims += 3

		# Five illuminated section-filter bookmark tabs (*, I, II, III, IV).
		var tabs_x := 56.0
		var tab_w := 26.0 if size.x >= 420.0 else 20.0
		var tab_gap := 4.0
		var tab_h := size.y - 14.0
		var tab_y := 7.0
		for idx in range(GROUP_TAGS.size()):
			var tx := tabs_x + float(idx) * (tab_w + tab_gap)
			var is_active := idx == active_group_slot
			var tab_rect := Rect2(tx, tab_y, tab_w, tab_h)
			draw_rect(tab_rect, PAL_VELLUM_ACTIVE if is_active else PAL_SLATE_EMPTY, true)
			draw_rect(tab_rect, PAL_GOLD if is_active else PAL_SLATE_EDGE, false, 1.5 if is_active else 1.0, false)
			_draw_centered_text(font, tab_rect.get_center() + Vector2(0.0, 1.0), GROUP_TAGS[idx], TYPE.CAPTION, PAL_TEXT_GOLD if is_active else PAL_IVORY_MUTED)
			prims += 3
			if is_active:
				draw_line(Vector2(tx + 3.0, tab_y + 1.0), Vector2(tx + tab_w - 3.0, tab_y + 1.0), PAL_CRIMSON_BRIGHT if query_active else PAL_CRIMSON, 2.0, false)
				prims += 1

		# Batched chronicle entry pip frieze between filter tabs and counter cartouche.
		var rack_left := tabs_x + float(GROUP_TAGS.size()) * (tab_w + tab_gap) + 12.0
		var rack_right := badge_x - 12.0
		if rack_right - rack_left >= 44.0:
			var rack_rect := Rect2(rack_left, 9.0, rack_right - rack_left, size.y - 18.0)
			draw_rect(rack_rect, PAL_SLATE_WELL, true)
			draw_rect(rack_rect, PAL_BRONZE_DIM, false, 1.0, false)
			draw_line(Vector2(rack_left + 6.0, cy), Vector2(rack_right - 6.0, cy), PAL_CRIMSON_SOFT, 1.2, false)
			prims += 3

			var pip_total := clampi(total_count, 0, MAX_PIPS)
			var pip_lit := 0
			if total_count > 0 and pip_total > 0:
				pip_lit = clampi(int(round(float(filtered_count) * float(pip_total) / float(total_count))), 0, pip_total)
				if filtered_count > 0 and pip_lit == 0:
					pip_lit = 1
			var selected_pip := -1
			if selected_index >= 0 and filtered_count > 0 and pip_lit > 0:
				selected_pip = clampi(int(floor(float(selected_index) * float(pip_lit) / float(filtered_count))), 0, pip_lit - 1)

			if pip_total > 0:
				var span := maxf(12.0, (rack_right - rack_left) - 18.0)
				var step := span / float(maxi(pip_total - 1, 1))
				var muted_seg := PackedVector2Array()
				var lit_seg := PackedVector2Array()
				for p_idx in range(pip_total):
					var px := rack_left + 9.0 + (span * 0.5 if pip_total == 1 else float(p_idx) * step)
					var half_h := 5.5 if p_idx < pip_lit else 3.5
					if p_idx < pip_lit:
						lit_seg.append(Vector2(px, cy - half_h))
						lit_seg.append(Vector2(px, cy + half_h))
					else:
						muted_seg.append(Vector2(px, cy - half_h))
						muted_seg.append(Vector2(px, cy + half_h))
				if not muted_seg.is_empty():
					draw_multiline(muted_seg, PAL_SLATE_EDGE, 2.5, false)
					prims += 1
				if not lit_seg.is_empty():
					draw_multiline(lit_seg, PAL_CRIMSON_BRIGHT if query_active else PAL_GOLD, 3.0, false)
					prims += 1
				if selected_pip >= 0:
					var sx := rack_left + 9.0 + (span * 0.5 if pip_total == 1 else float(selected_pip) * step)
					draw_colored_polygon(_diamond_points(Vector2(sx, cy), 5.0 + pulse * 0.5), PAL_GLINT)
					draw_circle(Vector2(sx, cy), 2.0, PAL_CRIMSON_BRIGHT)
					prims += 2

		last_primitive_count = prims


class KnownWishVotiveBanner extends _ChronicleBanner:
	const PULSE_SPEED := 1.8
	var region_states: Array[String] = ["unknown", "unknown", "unknown", "unknown", "unknown", "unknown"]
	var region_counts: Array[int] = [0, 0, 0, 0, 0, 0]
	var total_known: int = 0
	var active_count: int = 0
	var ready_count: int = 0
	var completed_count: int = 0
	var filtered_count: int = 0
	var highlighted_region: int = -1
	var view_mode: int = 0
	var preserve_proof: bool = false
	var report_ok: bool = false

	func _init() -> void:
		name = "KnownWishVotiveBanner"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(240, 42)

	func sync_manifest(report: Dictionary, visible_rows: Array, selected_key: String = "", active_region_id: String = "", mode: int = 0, preserve_proof_flag: bool = false) -> void:
		region_states = ["unknown", "unknown", "unknown", "unknown", "unknown", "unknown"]
		region_counts = [0, 0, 0, 0, 0, 0]
		total_known = 0
		active_count = 0
		ready_count = 0
		completed_count = 0
		filtered_count = visible_rows.size()
		view_mode = clampi(mode, 0, 3)
		preserve_proof = preserve_proof_flag
		report_ok = bool(report.get("ok", false))
		highlighted_region = SIX_REGIONS.find(active_region_id)

		if report_ok:
			var per_done: Array[int] = [0, 0, 0, 0, 0, 0]
			var per_ready: Array[int] = [0, 0, 0, 0, 0, 0]
			for entry in report.get("rows", []):
				if not entry is Dictionary:
					continue
				total_known += 1
				var is_done := bool(entry.get("complete", false))
				var is_ready := bool(entry.get("ready", false))
				if is_done:
					completed_count += 1
				else:
					active_count += 1
					if is_ready:
						ready_count += 1
				var rid := String(entry.get("region_id", ""))
				var ridx := SIX_REGIONS.find(rid)
				if ridx >= 0:
					region_counts[ridx] += 1
					if is_done:
						per_done[ridx] += 1
					elif is_ready:
						per_ready[ridx] += 1
					if highlighted_region < 0 and String(entry.get("key", "")) == selected_key:
						highlighted_region = ridx
			for idx in range(SIX_REGIONS.size()):
				if region_counts[idx] <= 0:
					region_states[idx] = "unknown"
				elif per_done[idx] >= region_counts[idx]:
					region_states[idx] = "complete"
				elif per_ready[idx] > 0:
					region_states[idx] = "ready"
				else:
					region_states[idx] = "pending"
		queue_redraw()

	func lead_ratio() -> float:
		if total_known <= 0:
			return 0.0
		return clampf(float(completed_count + ready_count) / float(total_known), 0.0, 1.0)

	func _process(delta: float) -> void:
		_step_motion(delta, report_ok and (ready_count > 0 or active_count > 0), PULSE_SPEED)

	func _draw() -> void:
		if size.x < 120.0 or size.y < 24.0:
			last_primitive_count = 0
			return
		var prims := _draw_frame_plate()
		var font := _resolve_font()
		var pulse := 0.5 + 0.5 * sin(pulse_phase) if MOTION.enabled else 0.5
		var cy := size.y * 0.5

		# Left forged six-region votive wax-tag rack (I..VI).
		var rack_left := 14.0
		var tag_w := 28.0 if size.x >= 460.0 else 22.0
		var tag_gap := 6.0 if size.x >= 460.0 else 4.0
		var rack_w := float(SIX_REGIONS.size()) * tag_w + float(SIX_REGIONS.size() - 1) * tag_gap
		var bar_y := 8.0
		draw_line(Vector2(rack_left - 2.0, bar_y), Vector2(rack_left + rack_w + 2.0, bar_y), PAL_BRONZE, 2.0, false)
		prims += 1

		var cords := PackedVector2Array()
		for idx in range(SIX_REGIONS.size()):
			var cx := rack_left + float(idx) * (tag_w + tag_gap) + tag_w * 0.5
			cords.append(Vector2(cx, bar_y))
			cords.append(Vector2(cx, bar_y + 5.0))
		draw_multiline(cords, PAL_CRIMSON, 1.2, false)
		prims += 1

		for idx in range(SIX_REGIONS.size()):
			var tx := rack_left + float(idx) * (tag_w + tag_gap)
			var tag_rect := Rect2(tx, bar_y + 5.0, tag_w, size.y - bar_y - 11.0)
			var st := region_states[idx]
			var is_hl := idx == highlighted_region
			var fill := PAL_SLATE_EMPTY
			var rim := PAL_SLATE_EDGE
			var text_tint := PAL_IVORY_MUTED
			if st == "complete":
				fill = PAL_VELLUM_GOLD
				rim = PAL_GOLD
				text_tint = PAL_TEXT_GOLD
			elif st == "ready":
				fill = PAL_VELLUM_ACTIVE
				rim = PAL_VERDIGRIS
				text_tint = PAL_GLINT
			elif st == "pending":
				fill = PAL_WAX_RED
				rim = PAL_WAX_RIM
				text_tint = PAL_BONE_IVORY
			if is_hl:
				rim = PAL_CRIMSON_BRIGHT if st != "complete" else PAL_GLINT
			draw_rect(tag_rect, fill, true)
			draw_rect(tag_rect, rim, false, 1.6 if (is_hl or st == "ready" or st == "complete") else 1.0, false)
			_draw_centered_text(font, tag_rect.get_center() + Vector2(0.0, 1.0), ROMAN_SIX[idx], TYPE.CAPTION, text_tint)
			prims += 3
			if st != "unknown":
				draw_circle(Vector2(tx + tag_w - 4.0, tag_rect.position.y + 4.0), 2.0 + (pulse * 0.35 if st == "ready" else 0.0), BIOME_PALETTE[idx])
				prims += 1

		# Right-side crimson-thread lead gauge + counter cartouche.
		var badge_w := 74.0
		var badge_x := size.x - badge_w - 10.0
		var badge_rect := Rect2(badge_x, 7.0, badge_w, size.y - 14.0)
		draw_rect(badge_rect, PAL_VELLUM_GOLD if (total_known > 0 and completed_count == total_known) else PAL_VELLUM, true)
		draw_rect(badge_rect, PAL_GOLD if completed_count > 0 else (PAL_CRIMSON if active_count > 0 else PAL_SLATE_EDGE), false, 1.2, false)
		var summary_text := "%d/%d" % [filtered_count, total_known]
		_draw_centered_text(font, badge_rect.get_center(), summary_text, TYPE.CAPTION, PAL_TEXT_GOLD if total_known > 0 else PAL_IVORY_MUTED)
		prims += 3

		var gauge_left := rack_left + rack_w + 16.0
		var gauge_right := badge_x - 14.0
		if gauge_right - gauge_left >= 52.0:
			var track_rect := Rect2(gauge_left, cy - 6.0, gauge_right - gauge_left, 12.0)
			draw_rect(track_rect, PAL_SLATE_WELL, true)
			draw_rect(track_rect, PAL_BRONZE_DIM, false, 1.0, false)
			prims += 2

			var inner_w := maxf(4.0, track_rect.size.x - 4.0)
			var inner_x := track_rect.position.x + 2.0
			if total_known > 0:
				var done_w := inner_w * (float(completed_count) / float(total_known))
				var ready_w := inner_w * (float(ready_count) / float(total_known))
				var pending_w := maxf(0.0, inner_w - done_w - ready_w)
				if done_w > 0.5:
					draw_rect(Rect2(inner_x, cy - 4.0, done_w, 8.0), PAL_GOLD, true)
					prims += 1
				if ready_w > 0.5:
					draw_rect(Rect2(inner_x + done_w, cy - 4.0, ready_w, 8.0), PAL_VERDIGRIS, true)
					prims += 1
				if pending_w > 0.5:
					draw_rect(Rect2(inner_x + done_w + ready_w, cy - 2.0, pending_w, 4.0), PAL_CRIMSON, true)
					prims += 1
				var lead_x := inner_x + inner_w * lead_ratio()
				draw_colored_polygon(_diamond_points(Vector2(lead_x, cy), 4.6 + pulse * 0.45), PAL_GLINT if ready_count > 0 else PAL_CRIMSON_BRIGHT)
				prims += 1
			else:
				draw_line(Vector2(inner_x, cy), Vector2(inner_x + inner_w, cy), PAL_SLATE_EDGE, 1.2, false)
				prims += 1

			if preserve_proof:
				# Spare proof token ward diamond on the lead gauge clasp.
				draw_colored_polygon(_diamond_points(Vector2(gauge_right + 5.0, cy), 4.0), PAL_SALT_CYAN)
				prims += 1

		last_primitive_count = prims


class ResourceApothecaryBanner extends _ChronicleBanner:
	const PULSE_SPEED := 1.9
	var selected_id: String = ""
	var held_count: int = 0
	var max_count: int = 0
	var currency_balance: int = 0
	var pending_uses: int = 0
	var ready_uses: int = 0
	var short_uses: int = 0
	var largest_shortfall: int = 0
	var ready_only: bool = false
	var visible_count: int = 0
	var report_ok: bool = false
	var category_counts: Dictionary = {"craft": 0, "exchange": 0, "upgrade": 0, "quest": 0}

	func _init() -> void:
		name = "ResourceApothecaryBanner"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(240, 42)

	static func classify_use(use: Dictionary) -> String:
		var explicit := String(use.get("category", "")).to_lower()
		if explicit in PURPOSE_KEYS:
			return explicit
		var uid := String(use.get("id", "")).to_lower()
		if uid.begins_with("tool_") or uid.contains("exchange") or uid.contains("resupply"):
			return "exchange"
		if uid.begins_with("skill_") or uid == "heal" or uid.begins_with("quest_") or uid.begins_with("wish_"):
			return "quest"
		if uid.begins_with("recipe_branch_") or uid.begins_with("recipe_mod_") or uid.begins_with("recipe_pilgrim_") or uid.begins_with("recipe_clasp_") or uid.contains("upgrade") or uid.contains("capacity"):
			return "upgrade"
		return "craft"

	func sync_apothecary(report: Dictionary, selected_row: Dictionary = {}, only_ready: bool = false, shown_resources: int = 0, explicit_categories: Dictionary = {}) -> void:
		report_ok = bool(report.get("ok", false))
		ready_only = only_ready
		visible_count = maxi(0, shown_resources)
		selected_id = String(selected_row.get("id", ""))
		held_count = maxi(0, int(selected_row.get("count", 0)))
		max_count = maxi(0, int(selected_row.get("maximum", 0)))
		pending_uses = maxi(0, int(selected_row.get("pending_uses", 0)))
		ready_uses = maxi(0, int(selected_row.get("ready_uses", 0)))
		short_uses = maxi(0, int(selected_row.get("short_uses", 0)))
		largest_shortfall = maxi(0, int(selected_row.get("largest_shortfall", 0)))
		currency_balance = 0
		category_counts = {"craft": 0, "exchange": 0, "upgrade": 0, "quest": 0}

		if report_ok:
			for row in report.get("rows", []):
				if row is Dictionary and String(row.get("id", "")) == "currency":
					currency_balance = maxi(0, int(row.get("count", 0)))
					break
			if not explicit_categories.is_empty():
				for key in PURPOSE_KEYS:
					category_counts[key] = maxi(0, int(explicit_categories.get(key, 0)))
			elif not selected_id.is_empty():
				for use in report.get("uses", []):
					if not use is Dictionary:
						continue
					var relevant := false
					if selected_id == "thread":
						relevant = use.has("thread")
					elif selected_id == "currency":
						relevant = int(use.get("currency", 0)) > 0
					else:
						var mats: Variant = use.get("materials", {})
						relevant = mats is Dictionary and mats.has(selected_id)
					if not relevant:
						continue
					if ready_only and not bool(use.get("ready", false)):
						continue
					var cat := classify_use(use)
					category_counts[cat] = int(category_counts.get(cat, 0)) + 1
		queue_redraw()

	func balance_tilt() -> float:
		if not report_ok or selected_id.is_empty():
			return 0.0
		if short_uses > 0 and ready_uses == 0:
			return -1.0
		if short_uses > ready_uses:
			return -0.55
		if ready_uses > 0 and short_uses == 0:
			return 1.0
		if ready_uses > short_uses:
			return 0.55
		return 0.0

	func _process(delta: float) -> void:
		_step_motion(delta, report_ok and not selected_id.is_empty(), PULSE_SPEED)

	func _draw() -> void:
		if size.x < 120.0 or size.y < 24.0:
			last_primitive_count = 0
			return
		var prims := _draw_frame_plate()
		var font := _resolve_font()
		var pulse := 0.5 + 0.5 * sin(pulse_phase) if MOTION.enabled else 0.5
		var cy := size.y * 0.5

		# Left apothecary mortar, bone pestle & reagent core droplet.
		var mc := Vector2(30.0, cy + 2.0)
		var reagent_tint := PAL_SLATE_EDGE
		if selected_id == "currency":
			reagent_tint = PAL_AMBER
		elif selected_id == "thread":
			reagent_tint = PAL_CRIMSON_BRIGHT
		elif not selected_id.is_empty():
			reagent_tint = PAL_VERDIGRIS if ready_uses > 0 else (PAL_CRIMSON if short_uses > 0 else PAL_SALT_CYAN)
		var mortar_poly := PackedVector2Array([
			mc + Vector2(-11.0, -3.0),
			mc + Vector2(11.0, -3.0),
			mc + Vector2(8.0, 7.0),
			mc + Vector2(-8.0, 7.0),
		])
		draw_line(mc + Vector2(3.0, -3.0), mc + Vector2(10.0, -13.0), PAL_BONE_IVORY, 2.2, false)
		draw_colored_polygon(mortar_poly, PAL_BRONZE_DIM)
		draw_line(mc + Vector2(-12.0, -3.0), mc + Vector2(12.0, -3.0), PAL_GOLD, 1.8, false)
		draw_circle(mc + Vector2(-1.0, -7.0), 3.0 + pulse * 0.4, reagent_tint)
		prims += 4

		# Center-left amber-resin balance scale & balance readout.
		var scale_c := Vector2(86.0, cy)
		var tilt := balance_tilt() * 4.2
		var beam_l := scale_c + Vector2(-16.0, -5.0 - tilt)
		var beam_r := scale_c + Vector2(16.0, -5.0 + tilt)
		var scale_lines := PackedVector2Array([
			scale_c + Vector2(0.0, -9.0), scale_c + Vector2(0.0, 10.0),
			scale_c + Vector2(-8.0, 10.0), scale_c + Vector2(8.0, 10.0),
			beam_l, beam_r,
			beam_l, beam_l + Vector2(-3.5, 9.0),
			beam_l, beam_l + Vector2(3.5, 9.0),
			beam_r, beam_r + Vector2(-3.5, 9.0),
			beam_r, beam_r + Vector2(3.5, 9.0),
		])
		draw_multiline(scale_lines, PAL_GOLD if report_ok else PAL_SLATE_EDGE, 1.3, false)
		draw_line(beam_l + Vector2(-5.5, 9.0), beam_l + Vector2(5.5, 9.0), PAL_CRIMSON_BRIGHT if short_uses > 0 else PAL_AMBER, 2.0, false)
		draw_line(beam_r + Vector2(-5.5, 9.0), beam_r + Vector2(5.5, 9.0), PAL_VERDIGRIS if ready_uses > 0 else PAL_BRONZE, 2.0, false)
		prims += 3

		var balance_rect := Rect2(114.0, 8.0, 74.0, size.y - 16.0)
		if size.x >= 320.0:
			draw_rect(balance_rect, PAL_SLATE_WELL, true)
			draw_rect(balance_rect, PAL_AMBER if selected_id == "currency" else (PAL_CRIMSON_BRIGHT if selected_id == "thread" else PAL_BRONZE_DIM), false, 1.2, false)
			var balance_text := "%d/%d" % [held_count, max_count] if (selected_id == "thread" and max_count > 0) else "%d" % (held_count if not selected_id.is_empty() else currency_balance)
			_draw_centered_text(font, balance_rect.get_center(), balance_text, TYPE.CAPTION, PAL_AMBER if selected_id != "thread" else PAL_TEXT_CRIMSON)
			prims += 3

		# Far-right ready/pending ratio badge.
		var right_w := 64.0
		var right_x := size.x - right_w - 10.0
		var right_rect := Rect2(right_x, 7.0, right_w, size.y - 14.0)
		draw_rect(right_rect, PAL_VELLUM_ALERT if short_uses > 0 else (PAL_VELLUM_GOLD if ready_uses > 0 else PAL_VELLUM), true)
		draw_rect(right_rect, PAL_VERDIGRIS if (ready_uses > 0 and short_uses == 0) else (PAL_CRIMSON if short_uses > 0 else PAL_SLATE_EDGE), false, 1.2, false)
		var ratio_text := "%d/%d" % [ready_uses, pending_uses] if report_ok else "0/0"
		_draw_centered_text(font, right_rect.get_center(), ratio_text, TYPE.CAPTION, PAL_GLINT if ready_uses > 0 else PAL_IVORY_MUTED)
		prims += 3

		# Four purpose category medallions (craft / exchange / upgrade / quest).
		var med_left := 200.0 if size.x >= 320.0 else 116.0
		var med_right := right_x - 12.0
		if med_right - med_left >= 96.0:
			var gap := 6.0
			var slot_w := minf(84.0, (med_right - med_left - gap * 3.0) * 0.25)
			var total_w := slot_w * 4.0 + gap * 3.0
			var start_x := med_left + maxf(0.0, (med_right - med_left - total_w) * 0.5)
			for idx in range(PURPOSE_KEYS.size()):
				var key := PURPOSE_KEYS[idx]
				var cnt := int(category_counts.get(key, 0))
				var active := cnt > 0
				var mx := start_x + float(idx) * (slot_w + gap)
				var mrect := Rect2(mx, 7.0, slot_w, size.y - 14.0)
				var accent := PAL_GOLD
				if key == "exchange":
					accent = PAL_AMBER
				elif key == "upgrade":
					accent = PAL_VERDIGRIS
				elif key == "quest":
					accent = PAL_CRIMSON_BRIGHT
				draw_rect(mrect, PAL_VELLUM_ACTIVE if active else PAL_SLATE_EMPTY, true)
				draw_rect(mrect, accent if active else PAL_SLATE_EDGE, false, 1.4 if active else 1.0, false)
				var ic := Vector2(mx + 14.0, cy)
				var ic_tint := accent if active else PAL_IVORY_MUTED
				if key == "craft":
					var x_pts := PackedVector2Array([
						ic + Vector2(-4.5, -4.5), ic + Vector2(4.5, 4.5),
						ic + Vector2(4.5, -4.5), ic + Vector2(-4.5, 4.5),
					])
					draw_multiline(x_pts, ic_tint, 1.4, false)
				elif key == "exchange":
					draw_arc(ic + Vector2(-2.0, 0.0), 4.0, 0.0, TAU, 10, ic_tint, 1.3, false)
				elif key == "upgrade":
					var chev := PackedVector2Array([
						ic + Vector2(-4.5, 2.5), ic + Vector2(0.0, -3.5), ic + Vector2(4.5, 2.5),
					])
					draw_polyline(chev, ic_tint, 1.5, false)
				else:
					draw_colored_polygon(_diamond_points(ic, 4.5), ic_tint)
				_draw_centered_text(font, Vector2(mx + slot_w - 13.0, cy), "%d" % cnt, TYPE.CAPTION, PAL_TEXT_GOLD if active else PAL_IVORY_MUTED)
				prims += 4

		last_primitive_count = prims


class ProfileSignetBanner extends _ChronicleBanner:
	const PULSE_SPEED := 1.7
	const SLOT_LIMIT := 6
	var saved_count: int = 0
	var rejected_count: int = 0
	var selected_index: int = -1
	var scope_index: int = 0
	var delta_count: int = 0
	var quote_ok: bool = false
	var can_compare: bool = false
	var delta_state: String = "empty"

	func _init() -> void:
		name = "ProfileSignetBanner"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(240, 42)

	func sync_profiles(saved: int, selected_slot: int, scope: int = 0, diff_lines: int = 0, quote_valid: bool = false, rejected: int = 0) -> void:
		saved_count = clampi(saved, 0, SLOT_LIMIT)
		rejected_count = maxi(0, rejected)
		selected_index = selected_slot if (selected_slot >= 0 and selected_slot < saved_count) else -1
		scope_index = clampi(scope, 0, 3)
		delta_count = maxi(0, diff_lines)
		quote_ok = quote_valid
		can_compare = saved_count >= 2
		if saved_count <= 0 or selected_index < 0:
			delta_state = "empty"
		elif not quote_ok:
			delta_state = "error"
		elif delta_count == 0:
			delta_state = "matched"
		else:
			delta_state = "changed"
		queue_redraw()

	func _process(delta: float) -> void:
		_step_motion(delta, selected_index >= 0 and delta_state != "empty", PULSE_SPEED)

	func _draw() -> void:
		if size.x < 120.0 or size.y < 24.0:
			last_primitive_count = 0
			return
		var prims := _draw_frame_plate()
		var font := _resolve_font()
		var pulse := 0.5 + 0.5 * sin(pulse_phase) if MOTION.enabled else 0.5
		var cy := size.y * 0.5

		# Left active selection carved wax-signet crest.
		var crest_c := Vector2(30.0, cy)
		var outer_hex := _hex_points(crest_c, 13.5)
		var closed_hex := PackedVector2Array(outer_hex)
		closed_hex.append(outer_hex[0])
		var crest_fill := PAL_SLATE_EMPTY
		var crest_rim := PAL_SLATE_EDGE
		if delta_state == "matched":
			crest_fill = PAL_VELLUM_GOLD
			crest_rim = PAL_VERDIGRIS
		elif delta_state == "changed":
			crest_fill = PAL_WAX_RED
			crest_rim = PAL_GOLD
		elif delta_state == "error":
			crest_fill = PAL_VELLUM_ALERT
			crest_rim = PAL_CRIMSON_BRIGHT
		draw_colored_polygon(outer_hex, crest_fill)
		draw_polyline(closed_hex, crest_rim, 1.5, false)
		prims += 2
		if delta_state == "matched":
			draw_colored_polygon(_diamond_points(crest_c, 5.2 + pulse * 0.35), PAL_VERDIGRIS)
			prims += 1
		elif delta_state == "changed":
			draw_circle(crest_c, 5.2 + pulse * 0.45, PAL_CRIMSON_BRIGHT)
			draw_arc(crest_c, 7.6, 0.0, TAU, 12, PAL_GLINT, 1.1, false)
			prims += 2
		elif delta_state == "error":
			var crack := PackedVector2Array([
				crest_c + Vector2(-5.0, -5.0), crest_c + Vector2(5.0, 5.0),
				crest_c + Vector2(5.0, -5.0), crest_c + Vector2(-5.0, 5.0),
			])
			draw_multiline(crack, PAL_CRIMSON_BRIGHT, 1.6, false)
			prims += 1

		# Right comparison & delta status cartouche.
		var badge_w := 108.0 if size.x >= 440.0 else 76.0
		var badge_x := size.x - badge_w - 10.0
		var badge_rect := Rect2(badge_x, 7.0, badge_w, size.y - 14.0)
		var badge_bg := PAL_VELLUM_ALERT if delta_state == "error" else (PAL_VELLUM_ACTIVE if delta_state == "changed" else (PAL_VELLUM_GOLD if delta_state == "matched" else PAL_VELLUM))
		var badge_edge := PAL_CRIMSON_BRIGHT if delta_state == "error" else (PAL_GOLD if delta_state == "changed" else (PAL_VERDIGRIS if delta_state == "matched" else PAL_SLATE_EDGE))
		draw_rect(badge_rect, badge_bg, true)
		draw_rect(badge_rect, badge_edge, false, 1.3, false)
		prims += 2

		# Interlocked twin-seal compare glyph inside left side of status cartouche.
		var cmp_c := Vector2(badge_x + 17.0, cy)
		var cmp_tint := PAL_GOLD if can_compare else PAL_SLATE_EDGE
		draw_arc(cmp_c + Vector2(-3.5, 0.0), 4.5, 0.0, TAU, 10, cmp_tint, 1.2, false)
		draw_arc(cmp_c + Vector2(3.5, 0.0), 4.5, 0.0, TAU, 10, cmp_tint, 1.2, false)
		prims += 2

		var status_text := "%d/6" % saved_count
		var status_tint := PAL_IVORY_MUTED
		if delta_state == "matched":
			status_text = "=0 · %d/6" % saved_count if size.x >= 440.0 else "=0"
			status_tint = PAL_VERDIGRIS
		elif delta_state == "changed":
			status_text = "~%d · %d/6" % [delta_count, saved_count] if size.x >= 440.0 else "~%d" % delta_count
			status_tint = PAL_TEXT_GOLD
		elif delta_state == "error":
			status_text = "! · %d/6" % saved_count if size.x >= 440.0 else "!"
			status_tint = PAL_TEXT_CRIMSON
		_draw_centered_text(font, Vector2(badge_x + 30.0 + (badge_w - 34.0) * 0.5, cy), status_text, TYPE.CAPTION, status_tint)
		prims += 1

		# Center carved six-slot wax-signet rack (I..VI).
		var rack_left := 56.0
		var scope_w := 56.0 if size.x >= 480.0 else 0.0
		var rack_right := badge_x - (scope_w + 18.0 if scope_w > 0.0 else 12.0)
		if rack_right - rack_left >= 100.0:
			var tray := Rect2(rack_left, 6.0, rack_right - rack_left, size.y - 12.0)
			draw_rect(tray, PAL_SLATE_WELL, true)
			draw_rect(tray, PAL_BRONZE_DIM, false, 1.0, false)
			prims += 2

			var slot_span := (tray.size.x - 16.0) / float(SLOT_LIMIT)
			var seal_r := minf(11.0, slot_span * 0.36)
			for idx in range(SLOT_LIMIT):
				var sx := tray.position.x + 8.0 + slot_span * (float(idx) + 0.5)
				var sc := Vector2(sx, cy)
				var filled := idx < saved_count
				var is_sel := idx == selected_index
				var seal_fill := PAL_WAX_RED if filled else PAL_SLATE_EMPTY
				var seal_rim := PAL_GLINT if is_sel else (PAL_WAX_RIM if filled else PAL_SLATE_EDGE)
				draw_circle(sc, seal_r, seal_fill)
				draw_arc(sc, seal_r, 0.0, TAU, 14, seal_rim, 1.6 if is_sel else 1.0, false)
				_draw_centered_text(font, sc + Vector2(0.0, 0.5), ROMAN_SIX[idx], TYPE.CAPTION, PAL_GLINT if is_sel else (PAL_BONE_IVORY if filled else PAL_IVORY_MUTED))
				prims += 3
				if is_sel:
					draw_colored_polygon(_diamond_points(Vector2(sx, tray.position.y + 1.5), 3.4 + pulse * 0.35), PAL_CRIMSON_BRIGHT)
					prims += 1

		# Compact four-pip scope selector rail (All / Visual / Controller / Bindings).
		if scope_w > 0.0:
			var sx0 := rack_right + 10.0
			var pip_gap := (scope_w - 8.0) / 4.0
			for idx in range(4):
				var pc := Vector2(sx0 + 4.0 + pip_gap * (float(idx) + 0.5), cy)
				var active := idx == scope_index
				draw_rect(Rect2(pc - Vector2(4.0, 7.0), Vector2(8.0, 14.0)), PAL_GOLD if active else PAL_SLATE_EMPTY, true)
				draw_rect(Rect2(pc - Vector2(4.0, 7.0), Vector2(8.0, 14.0)), PAL_GLINT if active else PAL_SLATE_EDGE, false, 1.0, false)
				prims += 2

		last_primitive_count = prims
