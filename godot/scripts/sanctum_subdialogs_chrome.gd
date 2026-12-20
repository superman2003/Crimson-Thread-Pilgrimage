extends RefCounted
## Original procedural forged-bronze, dark-parchment, crimson-silk, and sealing-wax
## header banners for the four Sanctum sub-dialogs:
## 1. DifficultyOathBanner   (difficulty_dialog.gd)
## 2. DisplayCalibrationBanner (display_dialog.gd)
## 3. InquiryThreadBanner    (narrative_inquiry_desk.gd)
## 4. ReceiptLedgerBanner    (transaction_receipt_dialog.gd)
##
## Hard invariants:
## - GLES3-safe non-antialiased primitives only (< 50 primitives per control).
## - Named top-level PAL_* palette constants only (zero inline Color() literals).
## - Shared ui_type_scale.gd font sizes and GlobalTypeface.otf resolution only.
## - Zero untranslated Chinese strings; decorative_motion.gd gating freezes cleanly when disabled.

const MOTION := preload("res://scripts/decorative_motion.gd")
const TYPE := preload("res://scripts/ui_type_scale.gd")
const GLOBAL_FONT_PATH := "res://assets/fonts/GlobalTypeface.otf"
const DESK_ART_PATH := "res://scripts/ui_sanctum_desk_art.gd"

# Forged bronze, dark slate parchment, bone ivory, crimson silk, optical swatch, and wax palette.
const PAL_BACKPLATE := Color(0.067, 0.098, 0.114, 0.96)
const PAL_PARCHMENT := Color(0.110, 0.141, 0.157, 0.96)
const PAL_PARCHMENT_LIT := Color(0.165, 0.133, 0.125, 0.98)
const PAL_PARCHMENT_HARSH := Color(0.184, 0.106, 0.114, 0.98)
const PAL_PARCHMENT_GENTLE := Color(0.145, 0.145, 0.118, 0.98)
const PAL_OPTICAL_WELL := Color(0.047, 0.071, 0.086, 0.98)
const PAL_SLATE_EMPTY := Color(0.082, 0.114, 0.129, 0.92)
const PAL_SLATE_EDGE := Color(0.243, 0.298, 0.325, 0.86)
const PAL_BRONZE := Color(0.698, 0.569, 0.408, 0.95)
const PAL_BRONZE_DIM := Color(0.412, 0.341, 0.259, 0.80)
const PAL_BRONZE_HAIRLINE := Color(0.698, 0.569, 0.408, 0.40)
const PAL_GOLD := Color(0.867, 0.722, 0.467, 0.98)
const PAL_GOLD_SOFT := Color(0.761, 0.627, 0.435, 0.62)
const PAL_COMPLETE_GLINT := Color(0.961, 0.855, 0.627, 1.0)
const PAL_CRIMSON := Color(0.769, 0.302, 0.294, 0.96)
const PAL_CRIMSON_BRIGHT := Color(0.902, 0.365, 0.341, 0.98)
const PAL_CRIMSON_SOFT := Color(0.769, 0.302, 0.294, 0.46)
const PAL_WAX_RED := Color(0.576, 0.180, 0.188, 0.98)
const PAL_WAX_RIM := Color(0.855, 0.471, 0.427, 0.95)
const PAL_BONE_IVORY := Color(0.898, 0.847, 0.745, 0.98)
const PAL_IRON_FRACTURE := Color(0.635, 0.278, 0.247, 0.96)
const PAL_IRON_BAND := Color(0.392, 0.447, 0.478, 0.88)
const PAL_IVORY := Color(0.910, 0.847, 0.729, 1.0)
const PAL_IVORY_MUTED := Color(0.569, 0.604, 0.596, 0.90)
const PAL_TEXT_GOLD := Color(0.945, 0.824, 0.576, 1.0)
const PAL_TEXT_CRIMSON := Color(0.918, 0.502, 0.451, 1.0)

# High-contrast pilgrimage optical calibration signal swatches (danger / shrine / ward).
const PAL_SWATCH_CRIMSON := Color(0.863, 0.212, 0.220, 1.0)
const PAL_SWATCH_AURIC := Color(0.929, 0.737, 0.243, 1.0)
const PAL_SWATCH_CYAN := Color(0.247, 0.796, 0.843, 1.0)
const PAL_PRISM_OFF := Color(0.235, 0.306, 0.341, 0.92)
const PAL_PRISM_PROTAN := Color(0.345, 0.565, 0.875, 0.96)
const PAL_PRISM_DEUTAN := Color(0.863, 0.635, 0.251, 0.96)
const PAL_RAY_PROTAN := Color(0.494, 0.694, 0.941, 0.72)
const PAL_RAY_DEUTAN := Color(0.922, 0.749, 0.369, 0.72)
const PAL_ART_WHITE := Color(1.0, 1.0, 1.0, 1.0)
const PAL_ART_DIM := Color(0.620, 0.640, 0.670, 0.62)
const PAL_ART_OATH_WASH := Color(0.920, 0.860, 0.780, 0.24)
const PAL_ART_PRISM_OFF := Color(0.760, 0.780, 0.820, 0.72)
const PAL_ART_PRISM_PROTAN := Color(0.840, 0.920, 1.0, 0.94)
const PAL_ART_PRISM_DEUTAN := Color(1.0, 0.930, 0.780, 0.94)
const PAL_ART_FOLIO := Color(0.860, 0.800, 0.720, 0.34)
const PAL_ART_RECEIPT := Color(0.880, 0.820, 0.740, 0.36)

const ROMAN_TIERS: Array[String] = ["I", "II", "III"]
const FPS_SCALE: Array[int] = [0, 30, 60, 120, 144]


class _SanctumBanner extends Control:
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


class DifficultyOathBanner extends _SanctumBanner:
	const PULSE_SPEED := 2.0
	var tier_order: Array[String] = ["gentle", "standard", "harsh"]
	var active_tier: String = "standard"

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(380, 44)

	func sync_tier(next_tier: String, order: Array = []) -> void:
		if not order.is_empty():
			var normalized: Array[String] = []
			for item in order:
				var key := String(item)
				if not key.is_empty():
					normalized.append(key)
			if not normalized.is_empty():
				tier_order = normalized
		active_tier = next_tier if tier_order.has(next_tier) else (tier_order[0] if not tier_order.is_empty() else "standard")
		queue_redraw()

	func active_crest_kind() -> String:
		match active_tier:
			"gentle":
				return "lantern_ring"
			"harsh":
				return "thorny_crown"
			_:
				return "needle_bell"

	func _process(delta: float) -> void:
		_step_motion(delta, true, PULSE_SPEED)

	func _draw() -> void:
		var prims := 0
		if size.x < 64.0 or size.y < 24.0:
			last_primitive_count = 0
			used_hand_drawn_art = false
			return
		var font := _resolve_font()
		var pulse := 0.5 + 0.5 * sin(pulse_phase) if MOTION.enabled else 0.5
		var art: Variant = _load_desk_art()
		var oath_sheet: Texture2D = art.difficulty_prism_sheet() as Texture2D if art != null else null
		used_hand_drawn_art = oath_sheet != null

		# Forged bronze backplate, rim, and horizontal connecting oath thread.
		draw_rect(Rect2(Vector2.ZERO, size), PAL_BACKPLATE, true)
		if oath_sheet != null:
			var oath_src: Rect2 = art.DIFFICULTY_PRISM_RECTS["oath"] as Rect2
			prims += int(art.draw_slice_fit(self, oath_sheet, oath_src, Rect2(6.0, 1.0, size.x - 12.0, size.y - 2.0), PAL_ART_OATH_WASH))
		draw_rect(Rect2(Vector2(0.5, 0.5), size - Vector2.ONE), PAL_BRONZE_DIM, false, 1.0, false)
		draw_line(Vector2(10.0, size.y * 0.5), Vector2(size.x - 10.0, size.y * 0.5), PAL_BRONZE_HAIRLINE, 1.0, false)
		prims += 3

		# Batched corner brass rivets/ticks.
		var corner_pts := PackedVector2Array([
			Vector2(4.0, 4.0), Vector2(9.0, 4.0),
			Vector2(size.x - 9.0, 4.0), Vector2(size.x - 4.0, 4.0),
			Vector2(4.0, size.y - 4.0), Vector2(9.0, size.y - 4.0),
			Vector2(size.x - 9.0, size.y - 4.0), Vector2(size.x - 4.0, size.y - 4.0),
		])
		draw_multiline(corner_pts, PAL_BRONZE, 1.2, false)
		prims += 1

		var count := mini(tier_order.size(), 3)
		if count <= 0:
			last_primitive_count = prims
			return
		var pad_x := 10.0
		var gap_x := 8.0
		var bay_w := maxf(54.0, (size.x - pad_x * 2.0 - gap_x * float(count - 1)) / float(count))
		var bay_h := maxf(24.0, size.y - 10.0)
		var bay_y := (size.y - bay_h) * 0.5

		for idx in range(count):
			var tier_id := tier_order[idx]
			var is_active := tier_id == active_tier
			var bx := pad_x + float(idx) * (bay_w + gap_x)
			var bay_rect := Rect2(bx, bay_y, bay_w, bay_h)

			var fill_tint := PAL_SLATE_EMPTY
			var edge_tint := PAL_SLATE_EDGE
			var crest_tint := PAL_IVORY_MUTED
			var accent_tint := PAL_BRONZE_DIM
			if is_active:
				if tier_id == "gentle":
					fill_tint = PAL_PARCHMENT_GENTLE
					edge_tint = PAL_GOLD
					crest_tint = PAL_COMPLETE_GLINT
					accent_tint = PAL_GOLD
				elif tier_id == "harsh":
					fill_tint = PAL_PARCHMENT_HARSH
					edge_tint = PAL_CRIMSON_BRIGHT
					crest_tint = PAL_CRIMSON_BRIGHT
					accent_tint = PAL_CRIMSON_BRIGHT
				else:
					fill_tint = PAL_PARCHMENT_LIT
					edge_tint = PAL_GOLD
					crest_tint = PAL_GOLD
					accent_tint = PAL_CRIMSON

			draw_rect(bay_rect, fill_tint, true)
			draw_rect(bay_rect, edge_tint, false, 1.6 if is_active else 1.0, false)
			prims += 2

			if is_active:
				# Active forged oath clasp along top edge.
				var clasp_mid := bx + bay_w * 0.5
				draw_line(Vector2(clasp_mid - 16.0, bay_y + 1.0), Vector2(clasp_mid + 16.0, bay_y + 1.0), accent_tint, 2.0, false)
				draw_circle(Vector2(clasp_mid, bay_y + 1.0), 2.1 + pulse * 0.4, PAL_COMPLETE_GLINT if tier_id != "harsh" else PAL_CRIMSON_BRIGHT)
				prims += 2

			var crest_c := Vector2(bx + bay_w * 0.32, bay_y + bay_h * 0.52)
			var crest_r := minf(10.0, bay_h * 0.34)
			if oath_sheet != null:
				var seal_src: Rect2 = art.difficulty_oath_seal_rect(tier_id) as Rect2
				var seal_d := minf(bay_h - 1.0, 32.0)
				var seal_box := Rect2(crest_c - Vector2(seal_d * 0.5, seal_d * 0.5), Vector2(seal_d, seal_d))
				prims += int(art.draw_slice_fit(self, oath_sheet, seal_src, seal_box, PAL_ART_WHITE if is_active else PAL_ART_DIM))
				if is_active:
					var halo_tint := PAL_CRIMSON_SOFT if tier_id == "harsh" else PAL_GOLD_SOFT
					draw_arc(crest_c, crest_r + 2.4 + pulse * 0.6, 0.0, TAU, 16, halo_tint, 1.1, false)
					prims += 1
			elif tier_id == "gentle":
				# Gentle: Sanctuary Lantern Ring (halo ring, warm inner flame diamond, hanging bail).
				draw_arc(crest_c, crest_r, 0.0, TAU, 16, crest_tint, 1.5 if is_active else 1.1, false)
				draw_colored_polygon(_diamond_points(crest_c + Vector2(0.0, 0.5), crest_r * 0.48), PAL_GOLD if is_active else PAL_BRONZE_DIM)
				draw_line(crest_c + Vector2(0.0, -crest_r - 2.5), crest_c + Vector2(0.0, -crest_r + 1.0), crest_tint, 1.3, false)
				prims += 3
				if is_active:
					draw_arc(crest_c, crest_r + 2.2 + pulse * 0.6, 0.0, TAU, 16, PAL_GOLD_SOFT, 1.0, false)
					prims += 1
			elif tier_id == "harsh":
				# Harsh: Austere Thorny Crown (spiked iron-crimson diadem, blood-drop heart, twin thorns).
				var crown_pts := PackedVector2Array([
					crest_c + Vector2(-crest_r, crest_r * 0.48),
					crest_c + Vector2(-crest_r * 0.72, -crest_r * 0.55),
					crest_c + Vector2(-crest_r * 0.32, 0.0),
					crest_c + Vector2(0.0, -crest_r * 0.92),
					crest_c + Vector2(crest_r * 0.32, 0.0),
					crest_c + Vector2(crest_r * 0.72, -crest_r * 0.55),
					crest_c + Vector2(crest_r, crest_r * 0.48),
					crest_c + Vector2(-crest_r, crest_r * 0.48),
				])
				draw_polyline(crown_pts, crest_tint, 1.5 if is_active else 1.1, false)
				draw_colored_polygon(_diamond_points(crest_c + Vector2(0.0, crest_r * 0.12), crest_r * 0.34), PAL_CRIMSON_BRIGHT if is_active else PAL_WAX_RED)
				var thorn_pts := PackedVector2Array([
					crest_c + Vector2(-crest_r * 1.18, -crest_r * 0.15), crest_c + Vector2(-crest_r * 0.78, crest_r * 0.15),
					crest_c + Vector2(crest_r * 1.18, -crest_r * 0.15), crest_c + Vector2(crest_r * 0.78, crest_r * 0.15),
				])
				draw_multiline(thorn_pts, PAL_WAX_RIM if is_active else PAL_SLATE_EDGE, 1.2, false)
				prims += 3
				if is_active:
					draw_arc(crest_c, crest_r + 2.2 + pulse * 0.6, PI * 1.05, PI * 1.95, 14, PAL_CRIMSON_SOFT, 1.2, false)
					prims += 1
			else:
				# Standard: Balanced Crossed Needle-and-Bell crest.
				var bell_pts := PackedVector2Array([
					crest_c + Vector2(-crest_r * 0.68, crest_r * 0.58),
					crest_c + Vector2(-crest_r * 0.48, -crest_r * 0.25),
					crest_c + Vector2(0.0, -crest_r * 0.78),
					crest_c + Vector2(crest_r * 0.48, -crest_r * 0.25),
					crest_c + Vector2(crest_r * 0.68, crest_r * 0.58),
					crest_c + Vector2(-crest_r * 0.68, crest_r * 0.58),
				])
				draw_polyline(bell_pts, crest_tint, 1.5 if is_active else 1.1, false)
				var needle_pts := PackedVector2Array([
					crest_c + Vector2(-crest_r * 0.92, -crest_r * 0.72), crest_c + Vector2(crest_r * 0.92, crest_r * 0.72),
					crest_c + Vector2(crest_r * 0.92, -crest_r * 0.72), crest_c + Vector2(-crest_r * 0.92, crest_r * 0.72),
				])
				draw_multiline(needle_pts, PAL_CRIMSON if is_active else PAL_BRONZE_DIM, 1.3, false)
				draw_circle(crest_c + Vector2(0.0, crest_r * 0.58), 2.1, PAL_COMPLETE_GLINT if is_active else PAL_BRONZE_DIM)
				prims += 3
				if is_active:
					draw_arc(crest_c, crest_r + 2.2 + pulse * 0.5, 0.0, TAU, 16, PAL_GOLD_SOFT, 1.0, false)
					prims += 1

			# Roman numeral and batched oath notch bars on right half of each medallion bay.
			var label_center := Vector2(bx + bay_w * 0.72, bay_y + bay_h * 0.38)
			var roman := ROMAN_TIERS[idx] if idx < ROMAN_TIERS.size() else str(idx + 1)
			var text_tint := PAL_TEXT_CRIMSON if (is_active and tier_id == "harsh") else (PAL_TEXT_GOLD if is_active else PAL_IVORY_MUTED)
			_draw_centered_text(font, label_center, roman, TYPE.CAPTION, text_tint)
			prims += 1

			var notch_count := idx + 1
			var notch_pts := PackedVector2Array()
			var notch_w := 6.0
			var notch_gap := 3.0
			var span := float(notch_count) * notch_w + float(notch_count - 1) * notch_gap
			var start_x := label_center.x - span * 0.5
			var notch_y := bay_y + bay_h * 0.76
			for n in range(notch_count):
				var nx := start_x + float(n) * (notch_w + notch_gap)
				notch_pts.append(Vector2(nx, notch_y))
				notch_pts.append(Vector2(nx + notch_w, notch_y))
			draw_multiline(notch_pts, accent_tint if is_active else PAL_SLATE_EDGE, 2.0, false)
			prims += 1

		last_primitive_count = prims


class DisplayCalibrationBanner extends _SanctumBanner:
	const PULSE_SPEED := 2.8
	var colour_assist: String = "off"
	var fps_cap: int = 0
	var vsync_enabled: bool = true
	var fullscreen_enabled: bool = false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(380, 42)

	func sync_display(next_assist: String, next_fps_cap: int, next_vsync: bool, next_fullscreen: bool = false) -> void:
		colour_assist = next_assist if next_assist in ["off", "protan", "deutan"] else "off"
		fps_cap = next_fps_cap if FPS_SCALE.has(next_fps_cap) else 0
		vsync_enabled = next_vsync
		fullscreen_enabled = next_fullscreen
		queue_redraw()

	func assist_badge() -> String:
		if colour_assist == "protan":
			return "P"
		if colour_assist == "deutan":
			return "D"
		return "0"

	func fps_label() -> String:
		return "∞" if fps_cap <= 0 else str(fps_cap)

	func _process(delta: float) -> void:
		_step_motion(delta, true, PULSE_SPEED)

	func _draw() -> void:
		var prims := 0
		if size.x < 96.0 or size.y < 24.0:
			last_primitive_count = 0
			used_hand_drawn_art = false
			return
		var font := _resolve_font()
		var swing := sin(pulse_phase) if MOTION.enabled else 0.0
		var art: Variant = _load_desk_art()
		var prism_sheet: Texture2D = art.difficulty_prism_sheet() as Texture2D if art != null else null
		used_hand_drawn_art = prism_sheet != null

		# Outer optical instrument frame and central brass divider.
		draw_rect(Rect2(Vector2.ZERO, size), PAL_BACKPLATE, true)
		draw_rect(Rect2(Vector2(0.5, 0.5), size - Vector2.ONE), PAL_BRONZE_DIM, false, 1.0, false)
		var split_x := maxf(184.0, size.x * 0.61)
		draw_line(Vector2(split_x, 5.0), Vector2(split_x, size.y - 5.0), PAL_BRONZE, 1.2, false)
		prims += 3

		# Left section: Forged optical prism chamber + 3 high-contrast pilgrimage signal swatches.
		var chamber := Rect2(8.0, 5.0, split_x - 16.0, size.y - 10.0)
		draw_rect(chamber, PAL_OPTICAL_WELL, true)
		if prism_sheet != null:
			var prism_src: Rect2 = art.DIFFICULTY_PRISM_RECTS["prism"] as Rect2
			var prism_art_tint := PAL_ART_PRISM_OFF
			if colour_assist == "protan":
				prism_art_tint = PAL_ART_PRISM_PROTAN
			elif colour_assist == "deutan":
				prism_art_tint = PAL_ART_PRISM_DEUTAN
			prims += int(art.draw_slice_fit(self, prism_sheet, prism_src, chamber.grow(-1.0), prism_art_tint))
		draw_rect(chamber, PAL_GOLD if colour_assist != "off" else PAL_BRONZE_DIM, false, 1.2, false)
		prims += 2

		# Optical prism facet emblem on the left of the chamber.
		var prism_c := Vector2(chamber.position.x + 17.0, chamber.position.y + chamber.size.y * 0.52)
		var prism_r := minf(11.0, chamber.size.y * 0.36)
		var prism_tri := PackedVector2Array([
			prism_c + Vector2(0.0, -prism_r),
			prism_c + Vector2(prism_r * 0.96, prism_r * 0.78),
			prism_c + Vector2(-prism_r * 0.96, prism_r * 0.78),
		])
		var prism_fill := PAL_PRISM_OFF
		var ray_tint := PAL_BRONZE_HAIRLINE
		if colour_assist == "protan":
			prism_fill = PAL_PRISM_PROTAN
			ray_tint = PAL_RAY_PROTAN
		elif colour_assist == "deutan":
			prism_fill = PAL_PRISM_DEUTAN
			ray_tint = PAL_RAY_DEUTAN
		draw_colored_polygon(prism_tri, prism_fill)
		var prism_outline := PackedVector2Array([prism_tri[0], prism_tri[1], prism_tri[2], prism_tri[0]])
		draw_polyline(prism_outline, PAL_COMPLETE_GLINT if colour_assist != "off" else PAL_BRONZE, 1.2, false)
		_draw_centered_text(font, prism_c + Vector2(0.0, 2.0), assist_badge(), TYPE.BREADCRUMB, PAL_IVORY)
		prims += 3

		# 3 pilgrimage signal swatches: Crimson Danger, Auric Shrine, Salt-Cyan Ward.
		var sw_left := chamber.position.x + 36.0
		var sw_right := chamber.end.x - 6.0
		var sw_gap := 6.0
		var sw_w := maxf(24.0, (sw_right - sw_left - sw_gap * 2.0) / 3.0)
		var sw_h := maxf(18.0, chamber.size.y - 8.0)
		var sw_y := chamber.position.y + (chamber.size.y - sw_h) * 0.5

		if colour_assist != "off":
			var ray_pts := PackedVector2Array([
				prism_c + Vector2(prism_r * 0.65, -2.0), Vector2(sw_left, sw_y + 3.0),
				prism_c + Vector2(prism_r * 0.80, 1.0), Vector2(sw_left, sw_y + sw_h * 0.5),
				prism_c + Vector2(prism_r * 0.65, 4.0), Vector2(sw_left, sw_y + sw_h - 3.0),
			])
			draw_multiline(ray_pts, ray_tint, 1.0, false)
			prims += 1

		var swatch_colors: Array[Color] = [PAL_SWATCH_CRIMSON, PAL_SWATCH_AURIC, PAL_SWATCH_CYAN]
		for idx in range(3):
			var sx := sw_left + float(idx) * (sw_w + sw_gap)
			var srect := Rect2(sx, sw_y, sw_w, sw_h)
			var sc := srect.get_center()
			draw_rect(srect, swatch_colors[idx], true)
			var rim := PAL_GOLD if colour_assist != "off" else PAL_BRONZE_DIM
			draw_rect(srect, rim, false, 1.2, false)
			if idx == 0:
				# Crimson danger chevron (shape redundancy for colour-assist clarity).
				var chev := PackedVector2Array([
					sc + Vector2(-5.0, 3.5),
					sc + Vector2(0.0, -4.0),
					sc + Vector2(5.0, 3.5),
				])
				draw_polyline(chev, PAL_OPTICAL_WELL, 1.8, false)
			elif idx == 1:
				# Auric shrine diamond star.
				draw_colored_polygon(_diamond_points(sc, 4.2), PAL_OPTICAL_WELL)
			else:
				# Salt-cyan ward ring.
				draw_arc(sc, 4.2, 0.0, TAU, 14, PAL_OPTICAL_WELL, 1.6, false)
			prims += 3

		# Right section: Active FPS-Cap stepped scale + VSync metronome ticks + fullscreen glyph.
		var right_x := split_x + 8.0
		var right_w := maxf(80.0, size.x - right_x - 8.0)

		# FPS-Cap 5-step notch scale (0/∞, 30, 60, 120, 144).
		var fps_rail_w := maxf(44.0, right_w * 0.52)
		var fps_y := size.y * 0.66
		var active_cap_idx := maxi(FPS_SCALE.find(fps_cap), 0)
		var tick_pts := PackedVector2Array([
			Vector2(right_x, fps_y), Vector2(right_x + fps_rail_w, fps_y),
		])
		var active_tick_x := right_x
		for idx in range(FPS_SCALE.size()):
			var frac := float(idx) / float(FPS_SCALE.size() - 1)
			var tx := right_x + frac * fps_rail_w
			var half_h := 5.0 if idx == 0 else 4.0
			tick_pts.append(Vector2(tx, fps_y - half_h))
			tick_pts.append(Vector2(tx, fps_y + half_h))
			if idx == active_cap_idx:
				active_tick_x = tx
		draw_multiline(tick_pts, PAL_BRONZE_DIM, 1.1, false)
		draw_line(Vector2(active_tick_x, fps_y - 7.0), Vector2(active_tick_x, fps_y + 6.0), PAL_SWATCH_CYAN if fps_cap > 0 else PAL_GOLD, 2.2, false)
		draw_colored_polygon(_diamond_points(Vector2(active_tick_x, fps_y - 7.5), 2.6), PAL_COMPLETE_GLINT)
		_draw_centered_text(font, Vector2(right_x + fps_rail_w * 0.5, size.y * 0.28), fps_label(), TYPE.CAPTION, PAL_TEXT_GOLD)
		prims += 4

		# VSync metronome ticks & pendulum lock.
		var metro_x := right_x + fps_rail_w + (right_w - fps_rail_w) * 0.44
		var metro_top := 8.0
		var metro_bot := size.y - 8.0
		var rail_pts := PackedVector2Array([
			Vector2(metro_x - 7.0, metro_top + 2.0), Vector2(metro_x - 7.0, metro_bot - 2.0),
			Vector2(metro_x + 7.0, metro_top + 2.0), Vector2(metro_x + 7.0, metro_bot - 2.0),
		])
		draw_multiline(rail_pts, PAL_GOLD if vsync_enabled else PAL_IRON_BAND, 1.4, false)
		var pivot := Vector2(metro_x, metro_bot - 3.0)
		var tip_dx := (swing * 4.2) if vsync_enabled else 6.5
		var tip := Vector2(metro_x + tip_dx, metro_top + 4.0)
		draw_line(pivot, tip, PAL_COMPLETE_GLINT if vsync_enabled else PAL_IRON_FRACTURE, 1.6, false)
		draw_circle(tip, 2.2, PAL_SWATCH_CYAN if vsync_enabled else PAL_IRON_FRACTURE)
		_draw_centered_text(font, Vector2(metro_x + 17.0, size.y * 0.52), "V", TYPE.BREADCRUMB, PAL_TEXT_GOLD if vsync_enabled else PAL_IVORY_MUTED)
		prims += 4

		# Subtle fullscreen frame indicator at far right corner.
		var fs_rect := Rect2(size.x - 16.0, 7.0, 9.0, 7.0)
		if fullscreen_enabled:
			var fs_pts := PackedVector2Array([
				fs_rect.position, fs_rect.position + Vector2(3.0, 0.0),
				fs_rect.position, fs_rect.position + Vector2(0.0, 3.0),
				Vector2(fs_rect.end.x, fs_rect.position.y), Vector2(fs_rect.end.x - 3.0, fs_rect.position.y),
				Vector2(fs_rect.end.x, fs_rect.position.y), Vector2(fs_rect.end.x, fs_rect.position.y + 3.0),
				Vector2(fs_rect.position.x, fs_rect.end.y), Vector2(fs_rect.position.x + 3.0, fs_rect.end.y),
				Vector2(fs_rect.position.x, fs_rect.end.y), Vector2(fs_rect.position.x, fs_rect.end.y - 3.0),
				fs_rect.end, fs_rect.end - Vector2(3.0, 0.0),
				fs_rect.end, fs_rect.end - Vector2(0.0, 3.0),
			])
			draw_multiline(fs_pts, PAL_GOLD, 1.2, false)
		else:
			draw_rect(fs_rect, PAL_SLATE_EDGE, false, 1.0, false)
		prims += 1

		last_primitive_count = prims


class InquiryThreadBanner extends _SanctumBanner:
	const PULSE_SPEED := 2.4
	const MAX_BEADS := 10
	var mode: String = "topics"
	var total_topics: int = 0
	var recorded_topics: int = 0
	var line_number: int = 0
	var total_lines: int = 0
	var is_final_line: bool = false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(650, 42)

	func sync_topics(next_total: int, next_recorded: int) -> void:
		mode = "topics"
		total_topics = maxi(0, next_total)
		recorded_topics = clampi(next_recorded, 0, total_topics)
		line_number = 0
		total_lines = 0
		is_final_line = false
		queue_redraw()

	func sync_thread(next_line_index: int, next_total_lines: int) -> void:
		mode = "thread"
		total_lines = maxi(1, next_total_lines)
		line_number = clampi(next_line_index + 1, 1, total_lines)
		is_final_line = line_number >= total_lines
		queue_redraw()

	func _process(delta: float) -> void:
		_step_motion(delta, true, PULSE_SPEED)

	func _draw() -> void:
		var prims := 0
		if size.x < 120.0 or size.y < 24.0:
			last_primitive_count = 0
			used_hand_drawn_art = false
			return
		var font := _resolve_font()
		var pulse := 0.5 + 0.5 * sin(pulse_phase) if MOTION.enabled else 0.5
		var art: Variant = _load_desk_art()
		var folio_sheet: Texture2D = art.inquiry_receipt_sheet() as Texture2D if art != null else null
		used_hand_drawn_art = folio_sheet != null

		# Illuminated manuscript folio header backplate + double gilt border + corner fleurons.
		draw_rect(Rect2(Vector2.ZERO, size), PAL_BACKPLATE, true)
		if folio_sheet != null:
			var inq_src: Rect2 = art.INQUIRY_RECEIPT_RECTS["inquiry"] as Rect2
			prims += int(art.draw_slice_direct(self, folio_sheet, inq_src, Rect2(4.0, 2.0, size.x - 8.0, size.y - 4.0), PAL_ART_FOLIO))
		draw_rect(Rect2(Vector2(0.5, 0.5), size - Vector2.ONE), PAL_BRONZE, false, 1.2, false)
		draw_rect(Rect2(Vector2(3.5, 3.5), size - Vector2(7.0, 7.0)), PAL_BRONZE_HAIRLINE, false, 1.0, false)
		var fleuron_pts := PackedVector2Array([
			Vector2(6.0, 6.0), Vector2(14.0, 6.0),
			Vector2(6.0, 6.0), Vector2(6.0, 12.0),
			Vector2(size.x - 14.0, 6.0), Vector2(size.x - 6.0, 6.0),
			Vector2(size.x - 6.0, 6.0), Vector2(size.x - 6.0, 12.0),
			Vector2(6.0, size.y - 6.0), Vector2(14.0, size.y - 6.0),
			Vector2(size.x - 14.0, size.y - 6.0), Vector2(size.x - 6.0, size.y - 6.0),
		])
		draw_multiline(fleuron_pts, PAL_GOLD_SOFT, 1.1, false)
		prims += 4

		var mid_y := size.y * 0.5
		if mode == "thread":
			# Testimony Thread Mode: vertical carved bone-needle pin + taut crimson cord + step-by-step wax beads.
			var pin_x := 28.0
			var pin_poly := PackedVector2Array([
				Vector2(pin_x, 8.0),
				Vector2(pin_x + 3.2, mid_y - 4.0),
				Vector2(pin_x + 1.4, size.y - 9.0),
				Vector2(pin_x, size.y - 6.0),
				Vector2(pin_x - 1.4, size.y - 9.0),
				Vector2(pin_x - 3.2, mid_y - 4.0),
			])
			draw_colored_polygon(pin_poly, PAL_BONE_IVORY)
			draw_arc(Vector2(pin_x, 14.0), 2.0, 0.0, TAU, 10, PAL_GOLD, 1.1, false)
			prims += 2

			var cord_left := 44.0
			var cord_right := maxf(cord_left + 80.0, size.x - 74.0)
			var bead_count := clampi(total_lines, 1, MAX_BEADS)
			var current_idx := 0
			if total_lines <= MAX_BEADS:
				current_idx = clampi(line_number - 1, 0, bead_count - 1)
			elif total_lines > 1:
				current_idx = clampi(int(round(float(line_number - 1) / float(total_lines - 1) * float(bead_count - 1))), 0, bead_count - 1)
			var step_x := (cord_right - cord_left) / float(maxi(1, bead_count - 1)) if bead_count > 1 else 0.0
			var active_x := (cord_left + cord_right) * 0.5 if bead_count == 1 else (cord_left + float(current_idx) * step_x)

			# Unlit cord across entire span + taut crimson testimony thread up to active wax bead.
			draw_line(Vector2(cord_left, mid_y), Vector2(cord_right, mid_y), PAL_SLATE_EDGE, 1.5, false)
			draw_line(Vector2(pin_x + 3.0, mid_y), Vector2(active_x, mid_y), PAL_CRIMSON_BRIGHT, 2.2, false)
			prims += 2

			# Terminal wax-clasp finial at right end of cord.
			draw_colored_polygon(_diamond_points(Vector2(cord_right + 10.0, mid_y), 4.2), PAL_COMPLETE_GLINT if is_final_line else PAL_BRONZE_DIM)
			prims += 1

			# Step-by-step wax beads.
			for idx in range(bead_count):
				var bx := (cord_left + cord_right) * 0.5 if bead_count == 1 else (cord_left + float(idx) * step_x)
				var bc := Vector2(bx, mid_y)
				if idx < current_idx:
					draw_circle(bc, 5.2, PAL_WAX_RED)
					draw_circle(bc, 1.9, PAL_GOLD)
					prims += 2
				elif idx == current_idx:
					draw_circle(bc, 6.4, PAL_CRIMSON_BRIGHT)
					draw_arc(bc, 8.2 + pulse * 0.9, 0.0, TAU, 16, PAL_COMPLETE_GLINT if is_final_line else PAL_GOLD, 1.4, false)
					prims += 2
					if is_final_line:
						var seal_pts := _diamond_points(bc, 10.6)
						var seal_loop := PackedVector2Array([seal_pts[0], seal_pts[1], seal_pts[2], seal_pts[3], seal_pts[0]])
						draw_polyline(seal_loop, PAL_COMPLETE_GLINT, 1.2, false)
						prims += 1
				else:
					draw_circle(bc, 4.4, PAL_SLATE_EMPTY)
					draw_arc(bc, 4.4, 0.0, TAU, 12, PAL_BRONZE_DIM, 1.1, false)
					prims += 2

			_draw_centered_text(font, Vector2(size.x - 34.0, mid_y), "%d / %d" % [line_number, total_lines], TYPE.CAPTION, PAL_COMPLETE_GLINT if is_final_line else PAL_TEXT_GOLD)
			prims += 1
		else:
			# Topic-List Mode: Carved Bone-Needle Emblem with trailing crimson thread + folio topic pips.
			var needle_left := 24.0
			var needle_right := minf(164.0, size.x * 0.28)
			var eye_x := needle_left + 16.0
			var needle_poly := PackedVector2Array([
				Vector2(needle_left, mid_y),
				Vector2(eye_x, mid_y - 4.4),
				Vector2(needle_right - 22.0, mid_y - 2.6),
				Vector2(needle_right, mid_y),
				Vector2(needle_right - 22.0, mid_y + 2.6),
				Vector2(eye_x, mid_y + 4.4),
			])
			draw_colored_polygon(needle_poly, PAL_BONE_IVORY)
			draw_line(Vector2(eye_x + 8.0, mid_y), Vector2(needle_right - 12.0, mid_y), PAL_BRONZE_DIM, 1.0, false)
			draw_circle(Vector2(eye_x, mid_y), 2.4, PAL_BACKPLATE)
			draw_arc(Vector2(eye_x, mid_y), 2.6, 0.0, TAU, 12, PAL_GOLD, 1.1, false)
			var wave := (pulse - 0.5) * 3.0
			var ribbon_pts := PackedVector2Array([
				Vector2(eye_x, mid_y),
				Vector2(eye_x + 26.0, mid_y - 7.0 + wave),
				Vector2(eye_x + 56.0, mid_y + 7.0 - wave),
				Vector2(eye_x + 88.0, mid_y - 5.0 + wave),
				Vector2(needle_right + 16.0, mid_y),
			])
			draw_polyline(ribbon_pts, PAL_CRIMSON_BRIGHT, 1.6, false)
			prims += 5

			# Right folio tally strip showing recorded vs available topics.
			var rail_left := needle_right + 30.0
			var rail_right := maxf(rail_left + 60.0, size.x - 76.0)
			draw_line(Vector2(rail_left, mid_y), Vector2(rail_right, mid_y), PAL_BRONZE_HAIRLINE, 1.0, false)
			prims += 1

			var pips := mini(total_topics, MAX_BEADS)
			var lit_pips := recorded_topics if total_topics <= MAX_BEADS else int(floor(float(recorded_topics) / float(maxi(1, total_topics)) * float(pips) + 0.0001))
			if pips > 0:
				var span := rail_right - rail_left
				var step := span / float(maxi(1, pips + 1))
				for idx in range(pips):
					var pc := Vector2(rail_left + step * float(idx + 1), mid_y)
					if idx < lit_pips:
						draw_circle(pc, 4.6, PAL_WAX_RED)
						draw_circle(pc, 1.8, PAL_GOLD)
						prims += 2
					else:
						draw_arc(pc, 4.2, 0.0, TAU, 12, PAL_BRONZE, 1.2, false)
						prims += 1

			_draw_centered_text(font, Vector2(size.x - 36.0, mid_y), "%d / %d" % [recorded_topics, total_topics], TYPE.CAPTION, PAL_TEXT_GOLD if total_topics > 0 else PAL_IVORY_MUTED)
			prims += 1

		last_primitive_count = prims


class ReceiptLedgerBanner extends _SanctumBanner:
	const PULSE_SPEED := 2.2
	const SLOT_LIMIT := 32
	var filled_slots: int = 0
	var filtered_count: int = 0
	var dropped_count: int = 0
	var has_problem: bool = false
	var has_selection: bool = false
	var selected_sequence: int = -1
	var selected_spent: bool = false
	var selected_received: bool = false
	var spent_streams: int = 0
	var income_streams: int = 0
	var currency_delta: int = 0
	var balance_tilt: float = 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(880, 44)

	func sync_ledger(report: Dictionary, filtered_rows: Array, selected_entry: Dictionary = {}) -> void:
		var raw_rows: Variant = report.get("rows", [])
		filled_slots = clampi(raw_rows.size() if raw_rows is Array else 0, 0, SLOT_LIMIT)
		filtered_count = maxi(0, filtered_rows.size())
		dropped_count = maxi(0, int(report.get("dropped", 0)))
		has_problem = not String(report.get("problem", "")).is_empty()

		if selected_entry.is_empty():
			has_selection = false
			selected_sequence = -1
			selected_spent = false
			selected_received = false
			spent_streams = 0
			income_streams = 0
			currency_delta = 0
			balance_tilt = 0.0
		else:
			has_selection = true
			selected_sequence = int(selected_entry.get("sequence", -1))
			currency_delta = int(selected_entry.get("currency_delta", 0))
			selected_spent = bool(selected_entry.get("spent", currency_delta < 0))
			selected_received = bool(selected_entry.get("received", currency_delta > 0))
			spent_streams = 1 if currency_delta < 0 else 0
			income_streams = 1 if currency_delta > 0 else 0
			var items_list: Variant = selected_entry.get("items", [])
			if items_list is Array:
				for item in items_list:
					if item is Dictionary:
						var delta := int(item.get("delta", 0))
						if delta < 0:
							spent_streams += 1
							selected_spent = true
						elif delta > 0:
							income_streams += 1
							selected_received = true
			if selected_spent and not selected_received:
				balance_tilt = -0.85
			elif selected_received and not selected_spent:
				balance_tilt = 0.85
			elif selected_spent and selected_received:
				if income_streams != spent_streams:
					balance_tilt = clampf(float(income_streams - spent_streams) * 0.28, -0.55, 0.55)
				elif currency_delta != 0:
					balance_tilt = 0.22 if currency_delta > 0 else -0.22
				else:
					balance_tilt = 0.0
			else:
				balance_tilt = 0.0
		queue_redraw()

	func _process(delta: float) -> void:
		_step_motion(delta, has_selection or filled_slots > 0, PULSE_SPEED)

	func _draw() -> void:
		var prims := 0
		if size.x < 180.0 or size.y < 24.0:
			last_primitive_count = 0
			used_hand_drawn_art = false
			return
		var font := _resolve_font()
		var pulse := 0.5 + 0.5 * sin(pulse_phase) if MOTION.enabled else 0.5
		var mid_y := size.y * 0.5
		var art: Variant = _load_desk_art()
		var receipt_sheet: Texture2D = art.inquiry_receipt_sheet() as Texture2D if art != null else null
		used_hand_drawn_art = receipt_sheet != null

		# Forged account header plate and rim.
		draw_rect(Rect2(Vector2.ZERO, size), PAL_BACKPLATE, true)
		var divider_x := maxf(260.0, size.x - 216.0)
		if receipt_sheet != null:
			var rec_src: Rect2 = art.INQUIRY_RECEIPT_RECTS["receipt"] as Rect2
			prims += int(art.draw_slice_direct(self, receipt_sheet, rec_src, Rect2(4.0, 2.0, divider_x - 8.0, size.y - 4.0), PAL_ART_RECEIPT))
		draw_rect(Rect2(Vector2(0.5, 0.5), size - Vector2.ONE), PAL_IRON_FRACTURE if has_problem else PAL_BRONZE_DIM, false, 1.2, false)
		prims += 2

		# Left: Bell-Shrine crimson wax seal medallion with etched bell silhouette.
		var seal_c := Vector2(24.0, mid_y)
		var seal_r := minf(14.0, size.y * 0.36)
		draw_circle(seal_c, seal_r, PAL_WAX_RED if not has_problem else PAL_IRON_FRACTURE)
		draw_arc(seal_c, seal_r, 0.0, TAU, 18, PAL_GOLD if filled_slots > 0 else PAL_WAX_RIM, 1.3, false)
		var bell_pts := PackedVector2Array([
			seal_c + Vector2(-5.5, 4.5),
			seal_c + Vector2(-4.0, -2.0),
			seal_c + Vector2(0.0, -6.5),
			seal_c + Vector2(4.0, -2.0),
			seal_c + Vector2(5.5, 4.5),
			seal_c + Vector2(-5.5, 4.5),
		])
		draw_polyline(bell_pts, PAL_COMPLETE_GLINT, 1.3, false)
		prims += 3

		# Center: 32-slot ring-buffer pip strip (batched draw_multiline keeps all 32 slots crisp in <= 6 prims).
		var tray_left := 48.0
		var tray_right := maxf(tray_left + 128.0, divider_x - 64.0)
		var tray_rect := Rect2(tray_left, 8.0, tray_right - tray_left, size.y - 16.0)
		draw_rect(tray_rect, PAL_PARCHMENT, true)
		draw_rect(tray_rect, PAL_BRONZE if filled_slots > 0 else PAL_SLATE_EDGE, false, 1.0, false)
		prims += 2

		var inner_left := tray_rect.position.x + 6.0
		var inner_w := maxf(64.0, tray_rect.size.x - 12.0)
		var pip_step := inner_w / float(SLOT_LIMIT)
		var pip_w := clampf(pip_step * 0.56, 2.0, 6.0)
		var pip_top := tray_rect.position.y + 5.0
		var pip_bot := tray_rect.end.y - 5.0

		var filled_pts := PackedVector2Array()
		var empty_pts := PackedVector2Array()
		for idx in range(SLOT_LIMIT):
			var px := inner_left + (float(idx) + 0.5) * pip_step
			if idx < filled_slots:
				filled_pts.append(Vector2(px, pip_top))
				filled_pts.append(Vector2(px, pip_bot))
			else:
				empty_pts.append(Vector2(px, pip_top + 2.0))
				empty_pts.append(Vector2(px, pip_bot - 2.0))

		if not empty_pts.is_empty():
			draw_multiline(empty_pts, PAL_SLATE_EDGE, pip_w, false)
			prims += 1
		if not filled_pts.is_empty():
			draw_multiline(filled_pts, PAL_GOLD, pip_w, false)
			prims += 1
			var newest_x := inner_left + 0.5 * pip_step
			draw_line(Vector2(newest_x, pip_top - 1.5), Vector2(newest_x, pip_bot + 1.5), PAL_CRIMSON_BRIGHT, clampf(pip_w, 2.0, 5.0), false)
			prims += 1

		# Octet dividers at 8, 16, 24 so 32-slot density reads at a glance.
		var octet_pts := PackedVector2Array()
		for mark in [8, 16, 24]:
			var mx := inner_left + float(mark) * pip_step
			octet_pts.append(Vector2(mx, tray_rect.position.y + 1.5))
			octet_pts.append(Vector2(mx, tray_rect.end.y - 1.5))
		draw_multiline(octet_pts, PAL_BRONZE_HAIRLINE, 1.0, false)
		prims += 1

		if dropped_count > 0:
			draw_colored_polygon(_diamond_points(Vector2(tray_rect.end.x - 3.0, tray_rect.position.y + 3.0), 3.0), PAL_CRIMSON_BRIGHT)
			prims += 1

		# Numeric 32-slot tally readout beside ring buffer.
		_draw_centered_text(font, Vector2(tray_rect.end.x + 30.0, mid_y), "%d/32" % filled_slots, TYPE.CAPTION, PAL_TEXT_GOLD if filled_slots > 0 else PAL_IVORY_MUTED)
		prims += 1

		# Vertical forged rib separating ring buffer and expenditure-vs-income scales.
		draw_line(Vector2(divider_x, 5.0), Vector2(divider_x, size.y - 5.0), PAL_BRONZE_DIM, 1.2, false)
		prims += 1

		# Right: Brass Expenditure (-) vs Income (+) Balance Scales for selected receipt.
		var scale_cx := divider_x + 74.0
		var fulcrum_y := 13.0
		var base_y := size.y - 7.0
		var stand_pts := PackedVector2Array([
			Vector2(scale_cx, fulcrum_y), Vector2(scale_cx, base_y),
			Vector2(scale_cx - 12.0, base_y), Vector2(scale_cx + 12.0, base_y),
		])
		draw_multiline(stand_pts, PAL_BRONZE if has_selection else PAL_SLATE_EDGE, 1.5, false)
		draw_colored_polygon(_diamond_points(Vector2(scale_cx, fulcrum_y - 2.0), 2.8), PAL_COMPLETE_GLINT if has_selection else PAL_BRONZE_DIM)
		prims += 2

		var half_beam := 36.0
		var sway := (pulse - 0.5) * 1.1 if (has_selection and MOTION.enabled) else 0.0
		var dy := clampf(balance_tilt * 5.2 + sway, -6.0, 6.0)
		# Negative tilt = heavier expenditure -> left pan dips lower (+dy on left = -dy since negative tilt).
		var left_tip := Vector2(scale_cx - half_beam, fulcrum_y - dy)
		var right_tip := Vector2(scale_cx + half_beam, fulcrum_y + dy)
		draw_line(left_tip, right_tip, PAL_GOLD if has_selection else PAL_BRONZE_DIM, 1.8, false)
		prims += 1

		var pan_drop := 12.0
		var pan_w := 10.0
		var left_pan := left_tip + Vector2(0.0, pan_drop)
		var right_pan := right_tip + Vector2(0.0, pan_drop)
		var chain_pts := PackedVector2Array([
			left_tip, left_pan + Vector2(-pan_w * 0.72, 0.0),
			left_tip, left_pan + Vector2(pan_w * 0.72, 0.0),
			right_tip, right_pan + Vector2(-pan_w * 0.72, 0.0),
			right_tip, right_pan + Vector2(pan_w * 0.72, 0.0),
		])
		draw_multiline(chain_pts, PAL_BRONZE_HAIRLINE if has_selection else PAL_SLATE_EDGE, 1.0, false)
		prims += 1

		var spent_tint := PAL_CRIMSON_BRIGHT if (has_selection and selected_spent) else PAL_SLATE_EDGE
		var income_tint := PAL_SWATCH_CYAN if (has_selection and selected_received) else PAL_SLATE_EDGE
		var left_dish := PackedVector2Array([
			left_pan + Vector2(-pan_w, 0.0),
			left_pan + Vector2(-pan_w * 0.55, 3.8),
			left_pan + Vector2(pan_w * 0.55, 3.8),
			left_pan + Vector2(pan_w, 0.0),
		])
		var right_dish := PackedVector2Array([
			right_pan + Vector2(-pan_w, 0.0),
			right_pan + Vector2(-pan_w * 0.55, 3.8),
			right_pan + Vector2(pan_w * 0.55, 3.8),
			right_pan + Vector2(pan_w, 0.0),
		])
		draw_polyline(left_dish, spent_tint, 2.0 if (has_selection and selected_spent) else 1.2, false)
		draw_polyline(right_dish, income_tint, 2.0 if (has_selection and selected_received) else 1.2, false)
		_draw_centered_text(font, left_pan + Vector2(0.0, -5.0), "-", TYPE.CAPTION, PAL_TEXT_CRIMSON if (has_selection and selected_spent) else PAL_IVORY_MUTED)
		_draw_centered_text(font, right_pan + Vector2(0.0, -5.0), "+", TYPE.CAPTION, PAL_SWATCH_CYAN if (has_selection and selected_received) else PAL_IVORY_MUTED)
		prims += 4

		var delta_label := "--"
		var delta_tint := PAL_IVORY_MUTED
		if has_selection:
			if currency_delta > 0:
				delta_label = "+%d" % currency_delta
				delta_tint = PAL_SWATCH_CYAN
			elif currency_delta < 0:
				delta_label = "%d" % currency_delta
				delta_tint = PAL_TEXT_CRIMSON
			else:
				delta_label = "0"
				delta_tint = PAL_TEXT_GOLD
		_draw_centered_text(font, Vector2(size.x - 36.0, mid_y), delta_label, TYPE.CAPTION, delta_tint)
		prims += 1

		last_primitive_count = prims
