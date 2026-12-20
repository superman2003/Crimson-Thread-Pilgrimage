extends Control
## Prospective scalar InputMap response; this control never injects input.
## Self-contained precision forged-brass vernier deadzone calibrator (no external
## script preloads so isolated reliability sandboxes load it standalone).
var axes: Array = []
var threshold := 0.2
var last_primitive_count := 0
var used_hand_drawn_art := false
const NAMES := ["左 X", "左 Y", "右 X", "右 Y"]
const FONT_SIZE := 14
const DESK_ART_PATH := "res://scripts/ui_sanctum_desk_art.gd"
static var _desk_art_present := -1

static func _desk_art() -> Variant:
	if _desk_art_present == -1:
		_desk_art_present = 1 if ResourceLoader.exists(DESK_ART_PATH) else 0
	if _desk_art_present == 0:
		return null
	return load(DESK_ART_PATH)

const PAL_LABEL := Color("e8d7b8")
const PAL_READOUT_IDLE := Color("a2b3aa")
const PAL_READOUT_ACTIVE := Color("e8d7b8")
const PAL_HOUSING_BG := Color(0.052, 0.088, 0.104, 0.88)
const PAL_HOUSING_BORDER := Color(0.698, 0.569, 0.408, 0.56)
const PAL_HOUSING_CLASP := Color(0.845, 0.695, 0.435, 0.86)
const PAL_TRACK_WELL := Color(0.032, 0.056, 0.068, 0.96)
const PAL_TRACK_BEVEL := Color(0.420, 0.348, 0.245, 0.68)
const PAL_TICK_DIM := Color(0.550, 0.455, 0.315, 0.46)
const PAL_DEADZONE_FILL := Color(0.510, 0.355, 0.175, 0.38)
const PAL_DEADZONE_HATCH := Color(0.760, 0.560, 0.295, 0.42)
const PAL_JAW_BRASS := Color(0.845, 0.680, 0.390, 0.92)
const PAL_CROSSHAIR := Color(0.840, 0.765, 0.610, 0.82)
const PAL_IVORY := Color("f0e6d2")
const PAL_AURIC := Color("dbb05c")
const PAL_TENSION := Color(0.840, 0.395, 0.315, 0.92)
const PAL_ART_RAIL_BED := Color(0.920, 0.850, 0.740, 0.16)
const PAL_ART_DIAL_TINT := Color(0.960, 0.910, 0.840, 0.96)
const PAL_DIAL_DEADZONE := Color(0.845, 0.680, 0.390, 0.68)


static func response(value: float, deadzone: float) -> float:
	if not is_finite(value):
		return 0.0
	var boundary := clampf(deadzone, 0.1, 0.6) if is_finite(deadzone) else 0.2
	return signf(value) * clampf((absf(value) - boundary) / (1.0 - boundary), 0.0, 1.0)


func update_sample(values: Array, deadzone: float) -> void:
	axes = values.duplicate()
	threshold = clampf(deadzone, 0.1, 0.6) if is_finite(deadzone) else 0.2
	queue_redraw()


static func _diamond_points(center: Vector2, rx: float, ry: float) -> PackedVector2Array:
	return PackedVector2Array([
		center + Vector2(0.0, -ry),
		center + Vector2(rx, 0.0),
		center + Vector2(0.0, ry),
		center + Vector2(-rx, 0.0),
	])


static func _append_segment(buffer: PackedVector2Array, from_pt: Vector2, to_pt: Vector2) -> void:
	buffer.append(from_pt)
	buffer.append(to_pt)


func _draw() -> void:
	if size.x < 16.0 or size.y < 16.0:
		used_hand_drawn_art = false
		return
	var font := get_theme_default_font()
	var art: Variant = _desk_art()
	var calib_sheet: Texture2D = art.settings_calibrator_sheet() as Texture2D if art != null else null
	used_hand_drawn_art = calib_sheet != null
	var show_dial := calib_sheet != null and size.x >= 560.0 and size.y >= 84.0
	var start := 64.0 if show_dial else 66.0
	var width := maxf(80.0, size.x - (368.0 if show_dial else 285.0))
	var half_w := width * 0.5
	var center := start + half_w
	var safe_threshold := clampf(threshold, 0.1, 0.6) if is_finite(threshold) else 0.2
	var dz_half := half_w * safe_threshold
	var dz_left := center - dz_half
	var dz_right := center + dz_half
	var primitives := 0

	# Recessed dark-iron calibrator housing + forged bronze corner clasps.
	var housing := Rect2(Vector2.ZERO, size)
	draw_rect(housing, PAL_HOUSING_BG, true)
	if calib_sheet != null:
		var rail_src: Rect2 = art.SETTINGS_CALIBRATOR_RECTS["rail"] as Rect2
		primitives += int(art.draw_slice_direct(self, calib_sheet, rail_src, Rect2(start - 4.0, 6.0, width + 8.0, size.y - 12.0), PAL_ART_RAIL_BED))
	draw_rect(housing.grow(-0.5), PAL_HOUSING_BORDER, false, 1.0)
	var clasps := PackedVector2Array()
	var cl := 8.0
	_append_segment(clasps, Vector2(1.0, 1.0 + cl), Vector2(1.0, 1.0))
	_append_segment(clasps, Vector2(1.0, 1.0), Vector2(1.0 + cl, 1.0))
	_append_segment(clasps, Vector2(size.x - 1.0 - cl, 1.0), Vector2(size.x - 1.0, 1.0))
	_append_segment(clasps, Vector2(size.x - 1.0, 1.0), Vector2(size.x - 1.0, 1.0 + cl))
	_append_segment(clasps, Vector2(1.0, size.y - 1.0 - cl), Vector2(1.0, size.y - 1.0))
	_append_segment(clasps, Vector2(1.0, size.y - 1.0), Vector2(1.0 + cl, size.y - 1.0))
	_append_segment(clasps, Vector2(size.x - 1.0 - cl, size.y - 1.0), Vector2(size.x - 1.0, size.y - 1.0))
	_append_segment(clasps, Vector2(size.x - 1.0, size.y - 1.0), Vector2(size.x - 1.0, size.y - 1.0 - cl))
	draw_multiline(clasps, PAL_HOUSING_CLASP, 1.5)
	primitives += 3

	var bevel_and_ticks := PackedVector2Array()
	var minor_ticks := PackedVector2Array()
	var hatch_lines := PackedVector2Array()
	var jaw_and_major := PackedVector2Array()
	var crosshairs := PackedVector2Array()
	var tension_lines := PackedVector2Array()
	var raw_samples := PackedFloat32Array()
	var out_samples := PackedFloat32Array()
	var has_samples := axes.size() == 4

	for index in 4:
		var y := 20.0 + float(index) * 27.0
		var track_rect := Rect2(start, y - 6.0, width, 12.0)
		var dead_rect := Rect2(dz_left, y - 6.0, dz_right - dz_left, 12.0)
		draw_rect(track_rect, PAL_TRACK_WELL, true)
		draw_rect(dead_rect, PAL_DEADZONE_FILL, true)
		primitives += 2

		# Forged track rim bevels and center baseline.
		_append_segment(bevel_and_ticks, Vector2(start, y - 6.0), Vector2(start + width, y - 6.0))
		_append_segment(bevel_and_ticks, Vector2(start, y + 6.0), Vector2(start + width, y + 6.0))
		_append_segment(bevel_and_ticks, Vector2(start, y), Vector2(start + width, y))

		# Graduated vernier tick marks along the scale (-1.0 .. +1.0 in 8 divisions).
		for div in 9:
			var frac := float(div) / 8.0
			var tx := start + frac * width
			if div == 0 or div == 8 or div == 2 or div == 6:
				_append_segment(jaw_and_major, Vector2(tx, y - 8.0), Vector2(tx, y - 5.5))
				_append_segment(jaw_and_major, Vector2(tx, y + 5.5), Vector2(tx, y + 8.0))
			elif div != 4:
				_append_segment(minor_ticks, Vector2(tx, y - 7.0), Vector2(tx, y - 5.5))
				_append_segment(minor_ticks, Vector2(tx, y + 5.5), Vector2(tx, y + 7.0))

		# Amber-bronze diagonal hatching clipped cleanly inside the deadzone clamp window.
		var hatch_step := 9.0
		var hx := dz_left - 8.0
		while hx < dz_right + 2.0:
			var x_top := hx + 10.0
			var x_bot := hx
			var seg_x0 := maxf(x_bot, dz_left)
			var seg_x1 := minf(x_top, dz_right)
			if seg_x1 > seg_x0 + 0.5:
				var t0 := (seg_x0 - x_bot) / 10.0
				var t1 := (seg_x1 - x_bot) / 10.0
				var sy0 := lerpf(y + 5.5, y - 5.5, t0)
				var sy1 := lerpf(y + 5.5, y - 5.5, t1)
				_append_segment(hatch_lines, Vector2(seg_x0, sy0), Vector2(seg_x1, sy1))
			hx += hatch_step

		# Crisp forged brass threshold jaws bracketing the deadzone clamp edges.
		_append_segment(jaw_and_major, Vector2(dz_left, y - 8.5), Vector2(dz_left, y + 8.5))
		_append_segment(jaw_and_major, Vector2(dz_left, y - 8.5), Vector2(dz_left + 3.0, y - 8.5))
		_append_segment(jaw_and_major, Vector2(dz_left, y + 8.5), Vector2(dz_left + 3.0, y + 8.5))
		_append_segment(jaw_and_major, Vector2(dz_right, y - 8.5), Vector2(dz_right, y + 8.5))
		_append_segment(jaw_and_major, Vector2(dz_right - 3.0, y - 8.5), Vector2(dz_right, y - 8.5))
		_append_segment(jaw_and_major, Vector2(dz_right - 3.0, y + 8.5), Vector2(dz_right, y + 8.5))

		# Center zero crosshair.
		_append_segment(crosshairs, Vector2(center, y - 9.0), Vector2(center, y + 9.0))
		_append_segment(crosshairs, Vector2(center - 2.5, y), Vector2(center + 2.5, y))

		if has_samples:
			var raw := float(axes[index]) if typeof(axes[index]) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(axes[index])) else 0.0
			raw = clampf(raw, -1.0, 1.0)
			var output := response(raw, safe_threshold)
			raw_samples.append(raw)
			out_samples.append(output)
			var raw_pt := Vector2(start + (raw + 1.0) * half_w, y - 4.5)
			var out_pt := Vector2(start + (output + 1.0) * half_w, y + 4.5)
			_append_segment(tension_lines, raw_pt, out_pt)

	draw_multiline(bevel_and_ticks, PAL_TRACK_BEVEL, 1.0)
	primitives += 1
	if not minor_ticks.is_empty():
		draw_multiline(minor_ticks, PAL_TICK_DIM, 1.0)
		primitives += 1
	if not hatch_lines.is_empty():
		draw_multiline(hatch_lines, PAL_DEADZONE_HATCH, 1.0)
		primitives += 1
	draw_multiline(jaw_and_major, PAL_JAW_BRASS, 1.4)
	draw_multiline(crosshairs, PAL_CROSSHAIR, 1.2)
	primitives += 2
	if not tension_lines.is_empty():
		draw_multiline(tension_lines, PAL_TENSION, 1.6)
		primitives += 1

	for index in 4:
		var y := 20.0 + float(index) * 27.0
		if font != null:
			draw_string(font, Vector2(8.0, y + 4.0), tr(NAMES[index]), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, PAL_LABEL)
			primitives += 1
		if not has_samples:
			continue
		var raw := raw_samples[index]
		var output := out_samples[index]
		var raw_pt := Vector2(start + (raw + 1.0) * half_w, y - 4.5)
		var out_pt := Vector2(start + (output + 1.0) * half_w, y + 4.5)
		draw_colored_polygon(_diamond_points(raw_pt, 3.8, 3.8), PAL_IVORY)
		draw_colored_polygon(_diamond_points(out_pt, 4.0, 4.0), PAL_AURIC)
		primitives += 2
		if font != null:
			draw_string(
				font,
				Vector2(start + width + 10.0, y + 4.0),
				tr("原始 %+.2f → 预估 %+.2f") % [raw, output],
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				FONT_SIZE,
				PAL_READOUT_ACTIVE if absf(output) > 0.001 else PAL_READOUT_IDLE
			)
			primitives += 1

	if show_dial:
		var dial_d := minf(96.0, size.y - 16.0)
		var dial_rect := Rect2(size.x - dial_d - 10.0, (size.y - dial_d) * 0.5, dial_d, dial_d)
		var stick_src: Rect2 = art.SETTINGS_CALIBRATOR_RECTS["stick"] as Rect2
		primitives += int(art.draw_slice_fit(self, calib_sheet, stick_src, dial_rect, PAL_ART_DIAL_TINT))
		var dial_c := dial_rect.get_center()
		var dial_r := dial_d * 0.34
		draw_arc(dial_c, dial_r * safe_threshold, 0.0, TAU, 20, PAL_DIAL_DEADZONE, 1.2, false)
		primitives += 1
		if has_samples:
			var raw_vec := Vector2(raw_samples[0], raw_samples[1])
			if raw_vec.length() > 1.0:
				raw_vec = raw_vec.normalized()
			var out_vec := Vector2(out_samples[0], out_samples[1])
			if out_vec.length() > 1.0:
				out_vec = out_vec.normalized()
			draw_colored_polygon(_diamond_points(dial_c + raw_vec * dial_r, 3.4, 3.4), PAL_IVORY)
			draw_colored_polygon(_diamond_points(dial_c + out_vec * dial_r, 3.8, 3.8), PAL_AURIC)
			primitives += 2

	last_primitive_count = primitives
