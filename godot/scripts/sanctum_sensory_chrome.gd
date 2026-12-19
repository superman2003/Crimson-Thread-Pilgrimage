extends RefCounted
## Original procedural forged-brass, antique-bronze, obsidian-velvet, and
## crimson-silk craft banners for the four Settings Sanctum sensory and
## accessibility sub-dialogs:
##   1. ControllerComfortBanner  (controller_comfort_dialog.gd)
##   2. CameraViewfinderBanner   (camera_observation_dialog.gd)
##   3. AudioHornRouteBanner     (audio_output_dialog.gd)
##   4. DangerHeraldicBanner     (danger_caption_desk.gd)
##
## All geometry uses GLES3-safe non-antialiased primitives (< 60 per control),
## top-level PAL_* palette constants, shared ui_type_scale sizes, non-interactive
## mouse/focus isolation, default Control names assigned in _init(), and strict
## decorative_motion.gd reduced-motion freeze semantics (1 dirty redraw on state
## change, 0 steady-state redraws while frozen).

const MOTION := preload("res://scripts/decorative_motion.gd")
const TYPE := preload("res://scripts/ui_type_scale.gd")
const GLOBAL_FONT_PATH := "res://assets/fonts/GlobalTypeface.otf"

# Shared forged-iron, antique-brass, crimson-silk, and obsidian-heraldry palette.
const PAL_BACKPLATE := Color(0.055, 0.086, 0.102, 0.96)
const PAL_RECESS := Color(0.036, 0.058, 0.070, 0.96)
const PAL_SLATE_EMPTY := Color(0.082, 0.114, 0.129, 0.92)
const PAL_SLATE_EDGE := Color(0.245, 0.302, 0.329, 0.86)
const PAL_BRONZE := Color(0.698, 0.569, 0.408, 0.94)
const PAL_BRONZE_DIM := Color(0.425, 0.352, 0.265, 0.78)
const PAL_BRONZE_HAIRLINE := Color(0.698, 0.569, 0.408, 0.38)
const PAL_GOLD := Color(0.855, 0.710, 0.458, 0.98)
const PAL_GOLD_SOFT := Color(0.750, 0.620, 0.420, 0.52)
const PAL_COMPLETE_GLINT := Color(0.955, 0.848, 0.625, 1.0)
const PAL_ACOUSTIC := Color(0.898, 0.758, 0.474, 0.96)
const PAL_ACOUSTIC_SOFT := Color(0.784, 0.635, 0.376, 0.46)
const PAL_DEADZONE_FILL := Color(0.510, 0.355, 0.175, 0.40)
const PAL_DEADZONE_CHANGED := Color(0.620, 0.245, 0.220, 0.42)
const PAL_CRIMSON := Color(0.820, 0.330, 0.295, 0.96)
const PAL_CRIMSON_SOFT := Color(0.784, 0.329, 0.314, 0.42)
const PAL_WAX_RED := Color(0.560, 0.180, 0.192, 0.96)
const PAL_WAX_BACKUP := Color(0.510, 0.360, 0.205, 0.96)
const PAL_WAX_BACKUP_RIM := Color(0.825, 0.655, 0.405, 0.96)
const PAL_IRON_FRACTURE := Color(0.625, 0.270, 0.245, 0.96)
const PAL_OBSIDIAN_HIGH := Color(0.035, 0.024, 0.038, 0.96)
const PAL_OBSIDIAN_SOFT := Color(0.048, 0.038, 0.056, 0.62)
const PAL_OBSIDIAN_GRID := Color(0.280, 0.310, 0.340, 0.36)
const PAL_IVORY := Color(0.910, 0.843, 0.722, 1.0)
const PAL_IVORY_MUTED := Color(0.610, 0.630, 0.615, 0.90)
const PAL_TEXT_GOLD := Color(0.945, 0.820, 0.575, 1.0)
const PAL_TEXT_CRIMSON := Color(0.905, 0.515, 0.460, 1.0)

const ROMAN_SLOTS: Array[String] = ["I", "II", "III", "IV"]
const MODE_GLYPHS: Array[String] = ["I", "II", "0"]


class _SensoryBanner extends Control:
	var last_primitive_count: int = 0
	var motion_redraws: int = 0
	var state_redraws: int = 0
	var pulse_phase: float = 0.0
	var _anim_clock: float = 0.0
	var _initialized_state: bool = false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(320.0, 42.0)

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

	func _draw_left_text(font: Font, origin: Vector2, text: String, font_size: int, tint: Color) -> int:
		if font == null or text.is_empty():
			return 0
		var ascent := font.get_ascent(font_size)
		var descent := font.get_descent(font_size)
		var baseline_y := origin.y + (ascent - descent) * 0.5
		draw_string(font, Vector2(origin.x, baseline_y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, tint)
		return 1

	static func _diamond(center: Vector2, rx: float, ry: float) -> PackedVector2Array:
		return PackedVector2Array([
			center + Vector2(0.0, -ry),
			center + Vector2(rx, 0.0),
			center + Vector2(0.0, ry),
			center + Vector2(-rx, 0.0),
		])

	static func _append_seg(buf: PackedVector2Array, a: Vector2, b: Vector2) -> void:
		buf.append(a)
		buf.append(b)

	func _draw_forged_housing(bg: Color, border: Color, clasp: Color, dividers: Array) -> int:
		var w := size.x
		var h := size.y
		var rect := Rect2(Vector2.ZERO, size)
		draw_rect(rect, bg, true)
		draw_rect(rect.grow(-0.5), border, false, 1.0)
		var lines := PackedVector2Array()
		var cl := 6.5
		_append_seg(lines, Vector2(1.5, 1.5 + cl), Vector2(1.5, 1.5))
		_append_seg(lines, Vector2(1.5, 1.5), Vector2(1.5 + cl, 1.5))
		_append_seg(lines, Vector2(w - 1.5 - cl, 1.5), Vector2(w - 1.5, 1.5))
		_append_seg(lines, Vector2(w - 1.5, 1.5), Vector2(w - 1.5, 1.5 + cl))
		_append_seg(lines, Vector2(1.5, h - 1.5 - cl), Vector2(1.5, h - 1.5))
		_append_seg(lines, Vector2(1.5, h - 1.5), Vector2(1.5 + cl, h - 1.5))
		_append_seg(lines, Vector2(w - 1.5 - cl, h - 1.5), Vector2(w - 1.5, h - 1.5))
		_append_seg(lines, Vector2(w - 1.5, h - 1.5), Vector2(w - 1.5, h - 1.5 - cl))
		draw_multiline(lines, clasp, 1.2)
		var count := 3
		if not dividers.is_empty():
			var divs := PackedVector2Array()
			for dx in dividers:
				_append_seg(divs, Vector2(dx, 6.0), Vector2(dx, h - 6.0))
			draw_multiline(divs, PAL_BRONZE_HAIRLINE, 1.0)
			count += 1
		return count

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

	func _commit_state_dirty(changed: bool) -> void:
		if not changed and _initialized_state:
			return
		_initialized_state = true
		state_redraws += 1
		queue_redraw()

	static func _safe_float(source: Dictionary, key: String, fallback: float, lo: float, hi: float) -> float:
		var raw: Variant = source.get(key, fallback)
		if (raw is int or raw is float) and is_finite(float(raw)):
			return clampf(float(raw), lo, hi)
		return fallback

	static func _safe_bool(source: Dictionary, key: String, fallback: bool) -> bool:
		var raw: Variant = source.get(key, fallback)
		return raw if raw is bool else fallback


class ControllerComfortBanner extends _SensoryBanner:
	const PULSE_SPEED := 2.4
	var baseline_deadzone: float = 0.2
	var candidate_deadzone: float = 0.2
	var baseline_vibration: float = 1.0
	var candidate_vibration: float = 1.0
	var baseline_hitstop: float = 0.5
	var candidate_hitstop: float = 0.5
	var connected_devices: int = 0
	var measuring: bool = false
	var has_staged_delta: bool = false

	func _init() -> void:
		super()
		name = "ControllerComfortBanner"

	func sync_state(baseline: Dictionary, candidate: Dictionary, device_count: int = 0, is_measuring: bool = false) -> void:
		var next_b_dz := _safe_float(baseline, "controller_deadzone", 0.2, 0.1, 0.6)
		var next_c_dz := _safe_float(candidate, "controller_deadzone", next_b_dz, 0.1, 0.6)
		var b_vib_on := _safe_bool(baseline, "vibration_enabled", true)
		var c_vib_on := _safe_bool(candidate, "vibration_enabled", b_vib_on)
		var next_b_vib := _safe_float(baseline, "vibration_strength", 1.0, 0.0, 1.0) if b_vib_on else 0.0
		var next_c_vib := _safe_float(candidate, "vibration_strength", 1.0, 0.0, 1.0) if c_vib_on else 0.0
		var next_b_hit := _safe_float(baseline, "hitstop_duration", 0.5, 0.0, 1.0)
		var next_c_hit := _safe_float(candidate, "hitstop_duration", next_b_hit, 0.0, 1.0)
		var next_devices := clampi(device_count, 0, 8)
		var next_dirty := baseline != candidate
		var changed := (
			not is_equal_approx(baseline_deadzone, next_b_dz)
			or not is_equal_approx(candidate_deadzone, next_c_dz)
			or not is_equal_approx(baseline_vibration, next_b_vib)
			or not is_equal_approx(candidate_vibration, next_c_vib)
			or not is_equal_approx(baseline_hitstop, next_b_hit)
			or not is_equal_approx(candidate_hitstop, next_c_hit)
			or connected_devices != next_devices
			or measuring != is_measuring
			or has_staged_delta != next_dirty
		)
		baseline_deadzone = next_b_dz
		candidate_deadzone = next_c_dz
		baseline_vibration = next_b_vib
		candidate_vibration = next_c_vib
		baseline_hitstop = next_b_hit
		candidate_hitstop = next_c_hit
		connected_devices = next_devices
		measuring = is_measuring
		has_staged_delta = next_dirty
		_commit_state_dirty(changed)

	func _process(delta: float) -> void:
		var live := measuring or has_staged_delta or candidate_vibration > 0.01 or candidate_hitstop > 0.01
		_step_motion(delta, live, PULSE_SPEED)

	func _draw() -> void:
		if size.x < 120.0 or size.y < 24.0:
			last_primitive_count = 0
			return
		var w := size.x
		var h := size.y
		var cy := h * 0.5
		var d1 := w * 0.34
		var d2 := w * 0.67
		var primitives := _draw_forged_housing(
			PAL_BACKPLATE,
			PAL_CRIMSON if has_staged_delta else PAL_BRONZE,
			PAL_COMPLETE_GLINT if has_staged_delta else PAL_GOLD,
			[d1, d2]
		)
		var font := _resolve_font()
		var sway := sin(pulse_phase) if MOTION.enabled else 0.0

		# Bay 1: Forged brass thumbstick deadzone ring (baseline ghost vs candidate fill).
		var ring_c := Vector2(28.0, cy)
		var outer_r := minf(14.5, cy - 5.0)
		draw_circle(ring_c, outer_r, PAL_RECESS)
		draw_arc(ring_c, outer_r, 0.0, TAU, 24, PAL_BRONZE, 1.3)
		var cross := PackedVector2Array([
			ring_c + Vector2(-outer_r + 2.0, 0.0), ring_c + Vector2(outer_r - 2.0, 0.0),
			ring_c + Vector2(0.0, -outer_r + 2.0), ring_c + Vector2(0.0, outer_r - 2.0),
		])
		draw_multiline(cross, PAL_BRONZE_HAIRLINE, 1.0)
		var dz_changed := not is_equal_approx(baseline_deadzone, candidate_deadzone)
		var base_r := maxf(2.5, outer_r * baseline_deadzone)
		var cand_r := maxf(2.5, outer_r * candidate_deadzone)
		draw_circle(ring_c, cand_r, PAL_DEADZONE_CHANGED if dz_changed else PAL_DEADZONE_FILL)
		draw_arc(ring_c, base_r, 0.0, TAU, 20, PAL_BRONZE_DIM, 1.0)
		draw_arc(ring_c, cand_r, 0.0, TAU, 24, PAL_CRIMSON if dz_changed else PAL_GOLD, 1.5)
		var pivot_r := 2.4 + (0.6 * absf(sway) if measuring else 0.0)
		draw_circle(ring_c, pivot_r, PAL_COMPLETE_GLINT if measuring else PAL_IVORY)
		primitives += 7
		var dz_text := "%d%%" % roundi(candidate_deadzone * 100.0)
		if dz_changed:
			dz_text = "%d>%d%%" % [roundi(baseline_deadzone * 100.0), roundi(candidate_deadzone * 100.0)]
		primitives += _draw_left_text(font, Vector2(ring_c.x + outer_r + 9.0, cy - 5.0), dz_text, TYPE.CAPTION, PAL_TEXT_CRIMSON if dz_changed else PAL_TEXT_GOLD)
		# Hardware connection pips (up to 4 small bronze jewels under the deadzone readout).
		var pip_x0 := ring_c.x + outer_r + 12.0
		var pip_y := cy + 8.0
		for idx in 4:
			var lit := idx < connected_devices
			draw_circle(Vector2(pip_x0 + float(idx) * 8.0, pip_y), 2.1, PAL_GOLD if lit else PAL_SLATE_EDGE)
			primitives += 1

		# Bay 2: Vibration counterweight wheel and symmetric haptic wave arcs.
		var vib_c := Vector2(d1 + 48.0, cy)
		var vib_changed := not is_equal_approx(baseline_vibration, candidate_vibration)
		draw_circle(vib_c, 6.2, PAL_RECESS)
		draw_arc(vib_c, 6.2, 0.0, TAU, 16, PAL_CRIMSON if vib_changed else PAL_BRONZE, 1.3)
		var lobe_a := sway * 0.35 if candidate_vibration > 0.01 else 0.0
		draw_arc(vib_c, 3.8, -0.7 + lobe_a, 0.9 + lobe_a, 8, PAL_GOLD if candidate_vibration > 0.01 else PAL_SLATE_EDGE, 2.2)
		primitives += 3
		if candidate_vibration <= 0.01:
			draw_line(vib_c + Vector2(-9.0, 8.0), vib_c + Vector2(9.0, -8.0), PAL_SLATE_EDGE, 1.4)
			primitives += 1
		else:
			var active_waves := clampi(int(ceil(candidate_vibration * 3.0)), 1, 3)
			var base_waves := 0 if baseline_vibration <= 0.01 else clampi(int(ceil(baseline_vibration * 3.0)), 1, 3)
			for wave in 3:
				var wr := 10.5 + float(wave) * 4.5 + (0.6 * sway if wave == active_waves - 1 else 0.0)
				var is_cand := wave < active_waves
				var is_base := wave < base_waves
				var arc_col := PAL_SLATE_EDGE
				if is_cand:
					arc_col = PAL_CRIMSON if vib_changed else PAL_ACOUSTIC
				elif is_base:
					arc_col = PAL_BRONZE_DIM
				var thickness := 1.5 if is_cand else 1.0
				draw_arc(vib_c, wr, -0.72, 0.72, 10, arc_col, thickness)
				draw_arc(vib_c, wr, PI - 0.72, PI + 0.72, 10, arc_col, thickness)
				primitives += 2
		var vib_text := "%d%%" % roundi(candidate_vibration * 100.0)
		if vib_changed:
			vib_text = "%d>%d%%" % [roundi(baseline_vibration * 100.0), roundi(candidate_vibration * 100.0)]
		primitives += _draw_left_text(font, Vector2(vib_c.x + 28.0, cy), vib_text, TYPE.CAPTION, PAL_TEXT_CRIMSON if vib_changed else PAL_TEXT_GOLD)

		# Bay 3: Hitstop pendulum escapement arc (5 notched detents + baseline shadow + live bob).
		var pend_pivot := Vector2(d2 + 40.0, cy + 9.0)
		var pend_r := 18.0
		var hit_changed := not is_equal_approx(baseline_hitstop, candidate_hitstop)
		draw_arc(pend_pivot, pend_r, PI + 0.25, TAU - 0.25, 20, PAL_BRONZE, 1.3)
		var detents := PackedVector2Array()
		for step in 5:
			var t := float(step) / 4.0
			var ang := lerpf(PI + 0.30, TAU - 0.30, t)
			var dir := Vector2(cos(ang), sin(ang))
			_append_seg(detents, pend_pivot + dir * (pend_r - 2.6), pend_pivot + dir * (pend_r + 1.8))
		draw_multiline(detents, PAL_BRONZE_DIM, 1.0)
		var base_ang := lerpf(PI + 0.30, TAU - 0.30, baseline_hitstop)
		var cand_ang := lerpf(PI + 0.30, TAU - 0.30, candidate_hitstop)
		if candidate_hitstop > 0.01:
			cand_ang += sway * 0.045
		var base_tip := pend_pivot + Vector2(cos(base_ang), sin(base_ang)) * (pend_r - 3.5)
		var cand_tip := pend_pivot + Vector2(cos(cand_ang), sin(cand_ang)) * (pend_r - 2.5)
		draw_line(pend_pivot, base_tip, PAL_BRONZE_DIM, 1.1)
		draw_line(pend_pivot, cand_tip, PAL_CRIMSON if hit_changed else PAL_GOLD, 1.6)
		draw_circle(pend_pivot, 2.2, PAL_BRONZE)
		draw_circle(cand_tip, 3.1, PAL_CRIMSON if hit_changed else PAL_COMPLETE_GLINT)
		primitives += 6
		var hit_text := "%d%%" % roundi(candidate_hitstop * 100.0)
		if hit_changed:
			hit_text = "%d>%d%%" % [roundi(baseline_hitstop * 100.0), roundi(candidate_hitstop * 100.0)]
		primitives += _draw_left_text(font, Vector2(pend_pivot.x + pend_r + 10.0, cy), hit_text, TYPE.CAPTION, PAL_TEXT_CRIMSON if hit_changed else PAL_TEXT_GOLD)

		# Right-end delta crest diamond.
		var crest := Vector2(w - 14.0, cy)
		draw_colored_polygon(_diamond(crest, 4.5, 5.5), PAL_CRIMSON if has_staged_delta else PAL_BRONZE_DIM)
		primitives += 1
		last_primitive_count = primitives


class CameraViewfinderBanner extends _SensoryBanner:
	const PULSE_SPEED := 2.0
	var observation_mode: int = 0
	var observation_delay: float = 0.35
	var observation_distance: float = 1.0
	var camera_lookahead: float = 1.0
	var camera_shake: float = 1.0
	var has_staged_delta: bool = false

	func _init() -> void:
		super()
		name = "CameraViewfinderBanner"

	func effective_strength() -> float:
		if observation_mode == 2:
			return 0.0
		var factor := clampf(camera_lookahead, 0.0, 1.0)
		return clampf(observation_distance, 0.25, 1.0) * (1.0 if observation_mode == 1 else factor)

	func sync_state(mode: int, delay: float, distance: float, lookahead: float, shake: float, dirty: bool = false) -> void:
		var next_mode := clampi(mode, 0, 2)
		var next_delay := clampf(delay, 0.15, 1.0) if is_finite(delay) else 0.35
		var next_dist := clampf(distance, 0.25, 1.0) if is_finite(distance) else 1.0
		var next_ahead := clampf(lookahead, 0.0, 1.0) if is_finite(lookahead) else 1.0
		var next_shake := clampf(shake, 0.0, 1.0) if is_finite(shake) else 1.0
		var changed := (
			observation_mode != next_mode
			or not is_equal_approx(observation_delay, next_delay)
			or not is_equal_approx(observation_distance, next_dist)
			or not is_equal_approx(camera_lookahead, next_ahead)
			or not is_equal_approx(camera_shake, next_shake)
			or has_staged_delta != dirty
		)
		observation_mode = next_mode
		observation_delay = next_delay
		observation_distance = next_dist
		camera_lookahead = next_ahead
		camera_shake = next_shake
		has_staged_delta = dirty
		_commit_state_dirty(changed)

	func _process(delta: float) -> void:
		var live := effective_strength() > 0.01 or camera_shake > 0.01
		_step_motion(delta, live, PULSE_SPEED)

	func _draw() -> void:
		if size.x < 120.0 or size.y < 24.0:
			last_primitive_count = 0
			return
		var w := size.x
		var h := size.y
		var cy := h * 0.5
		var d1 := w * 0.38
		var d2 := w * 0.70
		var primitives := _draw_forged_housing(
			PAL_BACKPLATE,
			PAL_CRIMSON if has_staged_delta else PAL_BRONZE,
			PAL_COMPLETE_GLINT if has_staged_delta else PAL_GOLD,
			[d1, d2]
		)
		var font := _resolve_font()
		var pulse := sin(pulse_phase) if MOTION.enabled else 0.0
		var reach := effective_strength()
		var enabled_obs := observation_mode != 2 and reach > 0.001

		# Bay 1: Brass rangefinder reticle + room observation framing brackets.
		var frame := Rect2(14.0, 6.0, 56.0, h - 12.0)
		var fc := frame.get_center()
		draw_rect(frame, PAL_RECESS, true)
		var brackets := PackedVector2Array()
		var bl := 7.0
		_append_seg(brackets, frame.position + Vector2(0.0, bl), frame.position)
		_append_seg(brackets, frame.position, frame.position + Vector2(bl, 0.0))
		_append_seg(brackets, Vector2(frame.end.x - bl, frame.position.y), Vector2(frame.end.x, frame.position.y))
		_append_seg(brackets, Vector2(frame.end.x, frame.position.y), Vector2(frame.end.x, frame.position.y + bl))
		_append_seg(brackets, Vector2(frame.position.x, frame.end.y - bl), Vector2(frame.position.x, frame.end.y))
		_append_seg(brackets, Vector2(frame.position.x, frame.end.y), Vector2(frame.position.x + bl, frame.end.y))
		_append_seg(brackets, Vector2(frame.end.x - bl, frame.end.y), frame.end)
		_append_seg(brackets, frame.end, Vector2(frame.end.x, frame.end.y - bl))
		var reticle_col := PAL_SLATE_EDGE
		if enabled_obs:
			reticle_col = PAL_CRIMSON if observation_mode == 1 else PAL_GOLD
		draw_multiline(brackets, reticle_col, 1.4)
		draw_arc(fc, 6.5 + (0.4 * pulse if enabled_obs else 0.0), 0.0, TAU, 18, reticle_col, 1.2)
		primitives += 3
		if enabled_obs:
			var span := clampf(reach * 11.5, 3.0, 11.5)
			var rays := PackedVector2Array([
				fc + Vector2(0.0, -3.0), fc + Vector2(0.0, -span),
				fc + Vector2(0.0, 3.0), fc + Vector2(0.0, span),
				fc + Vector2(-3.0, -span + 2.5), fc + Vector2(0.0, -span),
				fc + Vector2(3.0, -span + 2.5), fc + Vector2(0.0, -span),
				fc + Vector2(-3.0, span - 2.5), fc + Vector2(0.0, span),
				fc + Vector2(3.0, span - 2.5), fc + Vector2(0.0, span),
			])
			draw_multiline(rays, PAL_COMPLETE_GLINT if observation_mode == 1 else PAL_ACOUSTIC, 1.2)
			primitives += 1
		else:
			draw_line(fc + Vector2(-6.0, 6.0), fc + Vector2(6.0, -6.0), PAL_SLATE_EDGE, 1.3)
			primitives += 1
		# Mode numeral medallion + pixel reach readout.
		var badge_c := Vector2(frame.end.x + 15.0, cy)
		draw_colored_polygon(_diamond(badge_c, 8.5, 9.5), PAL_WAX_RED if observation_mode == 1 else (PAL_SLATE_EMPTY if observation_mode == 2 else PAL_RECESS))
		var badge_outline := _diamond(badge_c, 8.5, 9.5)
		badge_outline.append(badge_outline[0])
		draw_polyline(badge_outline, reticle_col, 1.1)
		primitives += 2
		primitives += _draw_centered_text(font, badge_c, MODE_GLYPHS[observation_mode], TYPE.BREADCRUMB, PAL_IVORY if enabled_obs else PAL_IVORY_MUTED)
		var px_text := "%dpx" % roundi(150.0 * reach)
		primitives += _draw_left_text(font, Vector2(badge_c.x + 14.0, cy), px_text, TYPE.CAPTION, PAL_TEXT_GOLD if enabled_obs else PAL_IVORY_MUTED)

		# Bay 2: Lookahead offset vector & hold-delay escapement rail.
		var rail_x0 := d1 + 14.0
		var rail_w := maxf(60.0, (d2 - d1) - 74.0)
		var ahead_y := cy - 7.0
		var delay_y := cy + 8.0
		draw_line(Vector2(rail_x0, ahead_y), Vector2(rail_x0 + rail_w, ahead_y), PAL_BRONZE_DIM, 1.2)
		var ahead_mid := rail_x0 + rail_w * 0.25
		var vec_len := (rail_w * 0.72) * camera_lookahead
		var ahead_tip := Vector2(ahead_mid + vec_len, ahead_y)
		if vec_len > 2.0:
			draw_line(Vector2(ahead_mid, ahead_y), ahead_tip, PAL_ACOUSTIC, 2.0)
			var head := PackedVector2Array([
				ahead_tip + Vector2(-4.5, -3.2), ahead_tip,
				ahead_tip + Vector2(-4.5, 3.2), ahead_tip,
			])
			draw_multiline(head, PAL_COMPLETE_GLINT, 1.3)
			primitives += 2
		draw_colored_polygon(_diamond(Vector2(ahead_mid, ahead_y), 3.2, 3.2), PAL_IVORY)
		primitives += 2
		# Hold-delay vernier track (0.15s..1.00s).
		var delay_ratio := clampf((observation_delay - 0.15) / 0.85, 0.0, 1.0)
		draw_line(Vector2(rail_x0, delay_y), Vector2(rail_x0 + rail_w, delay_y), PAL_BRONZE_HAIRLINE, 1.2)
		var delay_x := rail_x0 + rail_w * delay_ratio
		draw_line(Vector2(rail_x0, delay_y), Vector2(delay_x, delay_y), PAL_GOLD if enabled_obs else PAL_SLATE_EDGE, 2.0)
		draw_circle(Vector2(delay_x, delay_y), 2.8, PAL_COMPLETE_GLINT if enabled_obs else PAL_SLATE_EDGE)
		primitives += 3
		primitives += _draw_left_text(font, Vector2(rail_x0 + rail_w + 8.0, ahead_y), "%d%%" % roundi(camera_lookahead * 100.0), TYPE.BREADCRUMB, PAL_TEXT_GOLD)
		primitives += _draw_left_text(font, Vector2(rail_x0 + rail_w + 8.0, delay_y), "%.2fs" % observation_delay, TYPE.BREADCRUMB, PAL_IVORY if enabled_obs else PAL_IVORY_MUTED)

		# Bay 3: Twin bronze shake-damping coil springs bracketing a central stabilizer prism.
		var sp_x0 := d2 + 16.0
		var sp_w := maxf(54.0, (w - d2) - 72.0)
		var sp_mid := sp_x0 + sp_w * 0.5
		var amp := 2.4 + camera_shake * 5.2
		var wobble := pulse * camera_shake * 2.2
		var spring_pts := PackedVector2Array()
		var segs := 6
		var left_span := sp_w * 0.5 - 7.0
		for idx in segs + 1:
			var t := float(idx) / float(segs)
			var sx := sp_x0 + left_span * t
			var sy := cy + (0.0 if idx == 0 or idx == segs else (amp if idx % 2 == 1 else -amp)) + wobble * t
			spring_pts.append(Vector2(sx, sy))
		var right_pts := PackedVector2Array()
		for idx in segs + 1:
			var t := float(idx) / float(segs)
			var sx := sp_x0 + sp_w - left_span * (1.0 - t)
			var sy := cy + (0.0 if idx == 0 or idx == segs else (-amp if idx % 2 == 1 else amp)) + wobble * (1.0 - t)
			right_pts.append(Vector2(sx, sy))
		var spring_col := PAL_CRIMSON if camera_shake > 0.75 else (PAL_GOLD if camera_shake > 0.05 else PAL_BRONZE_DIM)
		draw_polyline(spring_pts, spring_col, 1.3)
		draw_polyline(right_pts, spring_col, 1.3)
		draw_colored_polygon(_diamond(Vector2(sp_mid, cy + wobble), 5.0, 6.5), PAL_RECESS)
		var prism := _diamond(Vector2(sp_mid, cy + wobble), 5.0, 6.5)
		prism.append(prism[0])
		draw_polyline(prism, PAL_COMPLETE_GLINT if camera_shake <= 0.25 else spring_col, 1.3)
		primitives += 4
		primitives += _draw_left_text(font, Vector2(sp_x0 + sp_w + 8.0, cy), "%d%%" % roundi(camera_shake * 100.0), TYPE.CAPTION, PAL_TEXT_GOLD if camera_shake > 0.05 else PAL_IVORY_MUTED)
		last_primitive_count = primitives


class AudioHornRouteBanner extends _SensoryBanner:
	const PULSE_SPEED := 2.2
	const DEFAULT_ROUTE := "Default"
	var active_device: String = DEFAULT_ROUTE
	var candidate_device: String = DEFAULT_ROUTE
	var device_count: int = 1
	var selected_index: int = 0
	var confirm_pending: bool = false
	var dirty_save: bool = false
	var has_error: bool = false

	func _init() -> void:
		super()
		name = "AudioHornRouteBanner"

	func route_status() -> String:
		if confirm_pending:
			return "confirming"
		if has_error:
			return "error"
		if dirty_save:
			return "unsaved"
		if candidate_device != active_device:
			return "staged"
		return "synced"

	func sync_state(
		active_name: String,
		candidate_name: String,
		total_devices: int,
		chosen_index: int,
		is_confirming: bool,
		is_dirty_save: bool,
		is_error: bool
	) -> void:
		var next_active := active_name if not active_name.is_empty() else DEFAULT_ROUTE
		var next_cand := candidate_name if not candidate_name.is_empty() else next_active
		var next_total := maxi(1, total_devices)
		var next_idx := clampi(chosen_index, 0, next_total - 1)
		var changed := (
			active_device != next_active
			or candidate_device != next_cand
			or device_count != next_total
			or selected_index != next_idx
			or confirm_pending != is_confirming
			or dirty_save != is_dirty_save
			or has_error != is_error
		)
		active_device = next_active
		candidate_device = next_cand
		device_count = next_total
		selected_index = next_idx
		confirm_pending = is_confirming
		dirty_save = is_dirty_save
		has_error = is_error
		_commit_state_dirty(changed)

	func _process(delta: float) -> void:
		var state := route_status()
		var live := state != "error"
		_step_motion(delta, live, PULSE_SPEED)

	func _draw() -> void:
		if size.x < 120.0 or size.y < 24.0:
			last_primitive_count = 0
			return
		var w := size.x
		var h := size.y
		var cy := h * 0.5
		var state := route_status()
		var d1 := w * 0.30
		var d2 := w * 0.76
		var border_col := PAL_BRONZE
		if state == "confirming" or state == "staged":
			border_col = PAL_CRIMSON
		elif state == "error":
			border_col = PAL_IRON_FRACTURE
		elif state == "unsaved":
			border_col = PAL_WAX_BACKUP_RIM
		var primitives := _draw_forged_housing(PAL_BACKPLATE, border_col, PAL_GOLD, [d1, d2])
		var font := _resolve_font()
		var pulse := sin(pulse_phase) if MOTION.enabled else 0.0

		# Bay 1: Engraved antique bronze acoustic horn & 3-arc resonance meter.
		var hx := 18.0
		var horn_poly := PackedVector2Array([
			Vector2(hx, cy - 3.5),
			Vector2(hx + 11.0, cy - 4.5),
			Vector2(hx + 24.0, cy - 12.0),
			Vector2(hx + 24.0, cy + 12.0),
			Vector2(hx + 11.0, cy + 4.5),
			Vector2(hx, cy + 3.5),
		])
		draw_colored_polygon(horn_poly, PAL_WAX_BACKUP if state != "error" else PAL_SLATE_EMPTY)
		var horn_rim := horn_poly.duplicate()
		horn_rim.append(horn_poly[0])
		draw_polyline(horn_rim, PAL_GOLD if state != "error" else PAL_IRON_FRACTURE, 1.3)
		draw_line(Vector2(hx + 10.0, cy - 5.5), Vector2(hx + 10.0, cy + 5.5), PAL_COMPLETE_GLINT, 1.4)
		var mouth := Vector2(hx + 25.0, cy)
		primitives += 3
		for arc_idx in 3:
			var ar := 6.5 + float(arc_idx) * 5.2 + (0.7 * pulse if arc_idx == 2 and state != "error" else 0.0)
			var col := PAL_ACOUSTIC
			if state == "error":
				col = PAL_IRON_FRACTURE if arc_idx == 0 else PAL_SLATE_EDGE
			elif state == "confirming" or state == "staged":
				col = PAL_CRIMSON if arc_idx == 2 else PAL_ACOUSTIC
			elif state == "unsaved":
				col = PAL_WAX_BACKUP_RIM if arc_idx < 2 else PAL_BRONZE_DIM
			draw_arc(mouth, ar, -0.78, 0.78, 12, col, 1.5 if arc_idx < 2 else 1.2)
			primitives += 1
		# Acoustic level bars flanking right side of Bay 1.
		var meter_x := mouth.x + 25.0
		for bar in 4:
			var bh := 6.0 + float(bar) * 3.5
			var lit := state != "error" and (bar < 3 or state == "synced" or state == "confirming")
			draw_line(
				Vector2(meter_x + float(bar) * 5.0, cy + 8.0),
				Vector2(meter_x + float(bar) * 5.0, cy + 8.0 - bh),
				PAL_GOLD if lit else PAL_SLATE_EDGE,
				2.2
			)
			primitives += 1

		# Bay 2: Active vs Candidate audio route bridge + device count pips.
		var left_node := Vector2(d1 + 26.0, cy - 4.0)
		var right_node := Vector2(d2 - 26.0, cy - 4.0)
		var is_custom_active := active_device != DEFAULT_ROUTE
		var is_diff := candidate_device != active_device
		draw_line(left_node + Vector2(9.0, 0.0), right_node - Vector2(9.0, 0.0), PAL_CRIMSON if is_diff else PAL_BRONZE_DIM, 1.5)
		var mid_x := (left_node.x + right_node.x) * 0.5
		if is_diff:
			var shift := pulse * 2.5
			var arrow := PackedVector2Array([
				Vector2(mid_x - 4.0 + shift, left_node.y - 3.5), Vector2(mid_x + 3.0 + shift, left_node.y),
				Vector2(mid_x - 4.0 + shift, left_node.y + 3.5), Vector2(mid_x + 3.0 + shift, left_node.y),
			])
			draw_multiline(arrow, PAL_COMPLETE_GLINT, 1.4)
			primitives += 1
		else:
			draw_colored_polygon(_diamond(Vector2(mid_x, left_node.y), 3.0, 3.0), PAL_GOLD)
			primitives += 1
		# Active medallion (left).
		draw_circle(left_node, 7.5, PAL_RECESS)
		draw_arc(left_node, 7.5, 0.0, TAU, 18, PAL_GOLD if is_custom_active else PAL_BRONZE, 1.5)
		draw_circle(left_node, 3.2, PAL_COMPLETE_GLINT if state != "error" else PAL_IRON_FRACTURE)
		# Candidate medallion (right).
		draw_circle(right_node, 7.5, PAL_WAX_RED if confirm_pending else PAL_RECESS)
		draw_arc(right_node, 7.5, 0.0, TAU, 18, PAL_CRIMSON if (is_diff or confirm_pending) else PAL_GOLD, 1.5)
		draw_circle(right_node, 3.0, PAL_COMPLETE_GLINT if confirm_pending else (PAL_CRIMSON if is_diff else PAL_GOLD_SOFT))
		primitives += 7
		# Device slot pips along bottom of Bay 2.
		var shown_pips := mini(device_count, 6)
		var pips_w := float(maxi(0, shown_pips - 1)) * 10.0
		var px0 := mid_x - pips_w * 0.5
		for idx in shown_pips:
			var chosen := idx == selected_index
			draw_circle(Vector2(px0 + float(idx) * 10.0, cy + 11.5), 2.4 if chosen else 1.8, PAL_COMPLETE_GLINT if chosen else PAL_BRONZE_DIM)
			primitives += 1

		# Bay 3: Confirmation & persistence status crest + route index ratio.
		var seal_c := Vector2(d2 + 24.0, cy)
		var seal_fill := PAL_RECESS
		var seal_rim := PAL_GOLD
		if state == "confirming":
			seal_fill = PAL_WAX_RED
			seal_rim = PAL_COMPLETE_GLINT
		elif state == "staged":
			seal_fill = PAL_RECESS
			seal_rim = PAL_CRIMSON
		elif state == "unsaved":
			seal_fill = PAL_WAX_BACKUP
			seal_rim = PAL_WAX_BACKUP_RIM
		elif state == "error":
			seal_fill = PAL_SLATE_EMPTY
			seal_rim = PAL_IRON_FRACTURE
		draw_colored_polygon(_diamond(seal_c, 9.5, 10.5), seal_fill)
		var seal_ring := _diamond(seal_c, 9.5, 10.5)
		seal_ring.append(seal_ring[0])
		draw_polyline(seal_ring, seal_rim, 1.4)
		primitives += 2
		if state == "synced":
			var chk := PackedVector2Array([
				seal_c + Vector2(-4.0, 0.5),
				seal_c + Vector2(-1.0, 3.5),
				seal_c + Vector2(4.5, -3.5),
			])
			draw_polyline(chk, PAL_COMPLETE_GLINT, 1.5)
			primitives += 1
		elif state == "error" or state == "unsaved":
			draw_line(seal_c + Vector2(0.0, -4.5), seal_c + Vector2(0.0, 1.5), PAL_COMPLETE_GLINT, 1.6)
			draw_circle(seal_c + Vector2(0.0, 4.5), 1.2, PAL_COMPLETE_GLINT)
			primitives += 2
		else:
			draw_circle(seal_c, 3.0 + 0.5 * absf(pulse), PAL_COMPLETE_GLINT if confirm_pending else PAL_CRIMSON)
			primitives += 1
		var ratio_text := "%d/%d" % [selected_index + 1, device_count]
		primitives += _draw_left_text(font, Vector2(seal_c.x + 16.0, cy), ratio_text, TYPE.CAPTION, PAL_TEXT_GOLD if state != "error" else PAL_TEXT_CRIMSON)
		last_primitive_count = primitives


class DangerHeraldicBanner extends _SensoryBanner:
	const PULSE_SPEED := 2.6
	const MAX_SLOTS := 4
	var captions_enabled: bool = false
	var caption_limit: int = 2
	var high_contrast: bool = true
	var has_staged_delta: bool = false

	func _init() -> void:
		super()
		name = "DangerHeraldicBanner"

	func sync_state(is_enabled: bool, limit_count: int, is_high_contrast: bool, dirty: bool = false) -> void:
		var next_limit := clampi(limit_count, 1, MAX_SLOTS)
		var changed := (
			captions_enabled != is_enabled
			or caption_limit != next_limit
			or high_contrast != is_high_contrast
			or has_staged_delta != dirty
		)
		captions_enabled = is_enabled
		caption_limit = next_limit
		high_contrast = is_high_contrast
		has_staged_delta = dirty
		_commit_state_dirty(changed)

	func _process(delta: float) -> void:
		_step_motion(delta, captions_enabled, PULSE_SPEED)

	func _draw() -> void:
		if size.x < 120.0 or size.y < 24.0:
			last_primitive_count = 0
			return
		var w := size.x
		var h := size.y
		var cy := h * 0.5
		var d1 := w * 0.24
		var d2 := w * 0.62
		var bg := PAL_OBSIDIAN_HIGH if high_contrast else PAL_OBSIDIAN_SOFT
		var border := PAL_CRIMSON if captions_enabled else PAL_BRONZE_DIM
		var clasp := PAL_COMPLETE_GLINT if captions_enabled else PAL_BRONZE
		var primitives := _draw_forged_housing(bg, border, clasp, [d1, d2])
		var font := _resolve_font()
		var pulse := sin(pulse_phase) if MOTION.enabled else 0.0

		# Bay 1: Obsidian-and-gilt warning heraldry enablement crest.
		var crest_c := Vector2(30.0, cy)
		var shield := PackedVector2Array([
			crest_c + Vector2(0.0, -13.0),
			crest_c + Vector2(10.5, -6.5),
			crest_c + Vector2(8.5, 6.5),
			crest_c + Vector2(0.0, 13.0),
			crest_c + Vector2(-8.5, 6.5),
			crest_c + Vector2(-10.5, -6.5),
		])
		draw_colored_polygon(shield, PAL_WAX_RED if captions_enabled else PAL_SLATE_EMPTY)
		var shield_rim := shield.duplicate()
		shield_rim.append(shield[0])
		draw_polyline(shield_rim, PAL_COMPLETE_GLINT if captions_enabled else PAL_BRONZE_DIM, 1.3)
		primitives += 2
		if captions_enabled:
			var needle_h := 6.5 + 0.8 * absf(pulse)
			draw_line(crest_c + Vector2(0.0, -needle_h), crest_c + Vector2(0.0, 2.5), PAL_COMPLETE_GLINT, 1.8)
			draw_circle(crest_c + Vector2(0.0, 6.5), 1.6, PAL_COMPLETE_GLINT)
			var chevrons := PackedVector2Array([
				crest_c + Vector2(-15.5, -4.5), crest_c + Vector2(-19.5, 0.0),
				crest_c + Vector2(-19.5, 0.0), crest_c + Vector2(-15.5, 4.5),
				crest_c + Vector2(15.5, -4.5), crest_c + Vector2(19.5, 0.0),
				crest_c + Vector2(19.5, 0.0), crest_c + Vector2(15.5, 4.5),
			])
			draw_multiline(chevrons, PAL_CRIMSON, 1.4)
			primitives += 3
		else:
			draw_line(crest_c + Vector2(-5.5, 0.0), crest_c + Vector2(5.5, 0.0), PAL_SLATE_EDGE, 1.5)
			primitives += 1
		var limit_badge := "%d/%d" % [caption_limit, MAX_SLOTS]
		primitives += _draw_left_text(font, Vector2(crest_c.x + 26.0, cy), limit_badge, TYPE.CAPTION, PAL_TEXT_GOLD if captions_enabled else PAL_IVORY_MUTED)

		# Bay 2: 1-4 stacked caption slot pips (danger_caption_limit).
		var slot_x0 := d1 + 16.0
		var avail_w := maxf(80.0, (d2 - d1) - 32.0)
		var gap := 6.0
		var pip_w := (avail_w - gap * float(MAX_SLOTS - 1)) / float(MAX_SLOTS)
		var pip_h := 22.0
		for idx in MAX_SLOTS:
			var active := idx < caption_limit
			var rect := Rect2(slot_x0 + float(idx) * (pip_w + gap), cy - pip_h * 0.5, pip_w, pip_h)
			var fill := PAL_SLATE_EMPTY
			var rim := PAL_SLATE_EDGE
			var num_tint := PAL_IVORY_MUTED
			if active and captions_enabled:
				fill = PAL_WAX_RED if idx == 0 else PAL_RECESS
				rim = PAL_CRIMSON if idx == 0 else PAL_GOLD
				num_tint = PAL_COMPLETE_GLINT if idx == 0 else PAL_TEXT_GOLD
			elif active:
				fill = PAL_RECESS
				rim = PAL_BRONZE
				num_tint = PAL_BRONZE
			draw_rect(rect, fill, true)
			draw_rect(rect, rim, false, 1.3 if active else 1.0)
			primitives += 2
			primitives += _draw_centered_text(font, rect.get_center(), ROMAN_SLOTS[idx], TYPE.BREADCRUMB, num_tint)
			if idx == 0 and active:
				draw_colored_polygon(_diamond(Vector2(rect.position.x + 5.5, rect.position.y + 5.5), 2.4, 2.4), PAL_COMPLETE_GLINT if captions_enabled else PAL_BRONZE_DIM)
				primitives += 1

		# Bay 3: Live high-contrast backing plate preview (danger_caption_contrast).
		var prev_rect := Rect2(d2 + 16.0, 6.0, maxf(68.0, (w - d2) - 32.0), h - 12.0)
		if not high_contrast:
			# Subtle translucent hatch backdrop proving lower plate opacity.
			var hatch := PackedVector2Array()
			var steps := 5
			for s in steps:
				var hx := prev_rect.position.x + prev_rect.size.x * (float(s + 1) / float(steps + 1))
				_append_seg(hatch, Vector2(hx - 6.0, prev_rect.end.y - 1.0), Vector2(hx + 6.0, prev_rect.position.y + 1.0))
			draw_multiline(hatch, PAL_OBSIDIAN_GRID, 1.0)
			primitives += 1
		draw_rect(prev_rect, PAL_OBSIDIAN_HIGH if high_contrast else PAL_OBSIDIAN_SOFT, true)
		draw_rect(prev_rect, PAL_CRIMSON if high_contrast else PAL_BRONZE_DIM, false, 1.8 if high_contrast else 1.0)
		var rules := PackedVector2Array([
			prev_rect.position + Vector2(6.0, 3.5), Vector2(prev_rect.end.x - 6.0, prev_rect.position.y + 3.5),
			Vector2(prev_rect.position.x + 6.0, prev_rect.end.y - 3.5), prev_rect.end + Vector2(-6.0, -3.5),
		])
		draw_multiline(rules, PAL_GOLD if high_contrast else PAL_GOLD_SOFT, 1.0)
		# Simulated stacked caption lines reflecting caption_limit & contrast legibility.
		var sample_lines := PackedVector2Array()
		var line_count := mini(caption_limit, 3)
		var inner_x0 := prev_rect.position.x + 14.0
		var inner_w := prev_rect.size.x - 28.0
		for row in line_count:
			var ly := prev_rect.position.y + 9.5 + float(row) * 5.2
			var lw := inner_w * (0.95 if row == 0 else (0.76 if row == 1 else 0.58))
			_append_seg(sample_lines, Vector2(inner_x0, ly), Vector2(inner_x0 + lw, ly))
		var sample_col := PAL_IVORY if high_contrast else PAL_IVORY_MUTED
		if not captions_enabled:
			sample_col = PAL_SLATE_EDGE
		draw_multiline(sample_lines, sample_col, 2.0 if high_contrast else 1.4)
		primitives += 4
		last_primitive_count = primitives
