extends Control
## Procedural forged-brass filigree, acoustic tuning-fork hallmark, and vernier
## calibration scales behind the Dual-Well Settings Sanctum.
const MOTION := preload("res://scripts/decorative_motion.gd")
const DESK_ART_PATH := "res://scripts/ui_sanctum_desk_art.gd"
static var _desk_art_present := -1

static func _desk_art() -> Variant:
	if _desk_art_present == -1:
		_desk_art_present = 1 if ResourceLoader.exists(DESK_ART_PATH) else 0
	if _desk_art_present == 0:
		return null
	return load(DESK_ART_PATH)

const PANEL_SIZE := Vector2(1010.0, 618.0)
const AUDIO_WELL := Rect2(22.0, 98.0, 458.0, 280.0)
const ACCESS_WELL := Rect2(500.0, 98.0, 487.0, 280.0)
const SPINE_X := 490.0
const DIVIDER_Y := 380.0

const AUDIO_SLIDER_X := 190.0
const AUDIO_SLIDER_W := 257.0
const AUDIO_ROW_Y0 := 142.0
const AUDIO_ROW_STEP := 40.0
const AUDIO_SLIDER_H := 22.0

const ACCESS_SLIDER_X := 693.0
const ACCESS_SLIDER_W := 253.0
const ACCESS_ROW_YS := [136.0, 170.0, 204.0, 238.0, 272.0]
const ACCESS_SLIDER_Y_OFFSET := 7.0
const ACCESS_SLIDER_H := 22.0

const AUDIO_KEYS := ["master", "music", "sfx", "ambience"]
const ACCESS_SPECS := [
	["subtitle_size", 17.0, 26.0],
	["subtitle_speed", 0.5, 2.0],
	["camera_shake", 0.0, 1.0],
	["camera_lookahead", 0.0, 1.0],
	["vibration_strength", 0.0, 1.0],
]

const ANIM_FRAME_SECONDS := 1.0 / 30.0
const CLASP_LEN := 13.0
const RES_BAY_X := 453.0
const RES_BAY_W := 21.0
const VERNIER_PIP_X0 := 954.0
const VERNIER_PIP_W := 22.0

const PAL_WELL_OUTER := Color(0.698, 0.569, 0.408, 0.58)
const PAL_WELL_INNER := Color(0.460, 0.372, 0.258, 0.34)
const PAL_BRASS := Color("c59c5b")
const PAL_BRASS_BRIGHT := Color(0.865, 0.722, 0.455, 0.92)
const PAL_BRASS_DIM := Color(0.610, 0.495, 0.335, 0.52)
const PAL_COPPER := Color("b29168")
const PAL_GOLD := Color("bca07a")
const PAL_AURIC_BRIGHT := Color(0.945, 0.805, 0.485, 0.96)
const PAL_IVORY := Color("e8d7b8")
const PAL_THREAD := Color("c85450")
const PAL_IRON_WELL := Color(0.038, 0.068, 0.078, 0.74)
const PAL_TICK_DIM := Color(0.545, 0.455, 0.325, 0.36)
const PAL_RES_DIM := Color(0.320, 0.285, 0.220, 0.42)
const PAL_SELECT_WASH := Color(0.760, 0.585, 0.325, 0.11)
const PAL_SELECT_RAIL := Color(0.840, 0.675, 0.395, 0.55)
const PAL_FORK_IDLE := Color(0.698, 0.569, 0.408, 0.78)
const PAL_FORK_LIT := Color(0.885, 0.465, 0.365, 0.94)
const PAL_ART_RAIL_WASH := Color(0.920, 0.850, 0.740, 0.16)
const PAL_ART_FORK_IDLE := Color(0.860, 0.790, 0.680, 0.88)
const PAL_ART_FORK_LIT := Color(1.0, 0.940, 0.840, 1.0)
const PAL_ART_STICK_HALLMARK := Color(0.920, 0.840, 0.720, 0.86)

var active_audio_row := 0
var audio_volumes := PackedFloat32Array([100.0, 100.0, 100.0, 100.0])
var accessibility_ratios := PackedFloat32Array([4.0 / 9.0, 1.0 / 3.0, 1.0, 1.0, 1.0])
var pulse_elapsed := 0.0
var redraw_serial := 0
var last_primitive_count := 0
var used_hand_drawn_art := false

var _ui_ref: WeakRef
var _motion_clock := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	if size.x <= 0.0 or size.y <= 0.0:
		size = PANEL_SIZE
	resized.connect(queue_redraw)


func bind_ui(ui: Node) -> void:
	_ui_ref = weakref(ui) if is_instance_valid(ui) else null
	sync_from_ui(ui)


func set_audio_state(row: int, volumes: Array) -> void:
	var next_row := clampi(row, 0, AUDIO_KEYS.size() - 1)
	var changed := next_row != active_audio_row
	active_audio_row = next_row
	for index in AUDIO_KEYS.size():
		var next_vol := audio_volumes[index]
		if index < volumes.size() and (volumes[index] is int or volumes[index] is float):
			var raw := float(volumes[index])
			if is_finite(raw):
				next_vol = clampf(raw, 0.0, 100.0)
		if not is_equal_approx(audio_volumes[index], next_vol):
			audio_volumes[index] = next_vol
			changed = true
	if changed:
		queue_redraw()


func set_accessibility_ratios(ratios: Array) -> void:
	var changed := false
	for index in ACCESS_SPECS.size():
		if index < ratios.size() and (ratios[index] is int or ratios[index] is float):
			var raw := float(ratios[index])
			if is_finite(raw):
				var clamped := clampf(raw, 0.0, 1.0)
				if not is_equal_approx(accessibility_ratios[index], clamped):
					accessibility_ratios[index] = clamped
					changed = true
	if changed:
		queue_redraw()


func sync_from_ui(ui: Node = null) -> bool:
	var shell := ui
	if not is_instance_valid(shell) and _ui_ref != null:
		shell = _ui_ref.get_ref() as Node
	if not is_instance_valid(shell):
		return false
	var changed := false
	var level: Variant = shell.get("level")
	if is_instance_valid(level):
		var next_row := active_audio_row
		if level.has_method("_settings_selection_clamped"):
			next_row = clampi(int(level._settings_selection_clamped()), 0, AUDIO_KEYS.size() - 1)
		else:
			var raw_sel: Variant = level.get("settings_selection")
			if raw_sel is int or raw_sel is float:
				next_row = clampi(int(raw_sel), 0, AUDIO_KEYS.size() - 1)
		if next_row != active_audio_row:
			active_audio_row = next_row
			changed = true
	var sliders: Variant = shell.get("settings_sliders")
	var director: Variant = level.get("audio_director") if is_instance_valid(level) else null
	for index in AUDIO_KEYS.size():
		var key := String(AUDIO_KEYS[index])
		var next_vol := audio_volumes[index]
		if sliders is Dictionary and sliders.has(key) and is_instance_valid(sliders[key]):
			var raw := float(sliders[key].value)
			if is_finite(raw):
				next_vol = clampf(raw, 0.0, 100.0)
		elif is_instance_valid(director) and director.has_method("get_user_volume"):
			var raw := float(director.get_user_volume(key))
			if is_finite(raw):
				next_vol = clampf(raw, 0.0, 100.0)
		if not is_equal_approx(audio_volumes[index], next_vol):
			audio_volumes[index] = next_vol
			changed = true
	var acc_controls: Variant = shell.get("accessibility_controls")
	var acc_dict: Variant = shell.get("accessibility")
	for index in ACCESS_SPECS.size():
		var spec: Array = ACCESS_SPECS[index]
		var key := String(spec[0])
		var min_v := float(spec[1])
		var max_v := float(spec[2])
		var ratio := accessibility_ratios[index]
		var resolved := false
		if acc_controls is Dictionary and acc_controls.has(key):
			var row_dict: Variant = acc_controls[key]
			if row_dict is Dictionary and row_dict.has("slider") and is_instance_valid(row_dict.slider):
				var slider_node: Range = row_dict.slider
				var span := maxf(0.0001, float(slider_node.max_value - slider_node.min_value))
				var raw_r := (float(slider_node.value) - float(slider_node.min_value)) / span
				if is_finite(raw_r):
					ratio = clampf(raw_r, 0.0, 1.0)
					resolved = true
		if not resolved and acc_dict is Dictionary and acc_dict.has(key):
			var raw_val: Variant = acc_dict[key]
			if raw_val is int or raw_val is float:
				var fv := float(raw_val)
				if is_finite(fv):
					ratio = clampf((fv - min_v) / maxf(0.0001, max_v - min_v), 0.0, 1.0)
		if not is_equal_approx(accessibility_ratios[index], ratio):
			accessibility_ratios[index] = ratio
			changed = true
	if changed:
		queue_redraw()
	return changed


func step_motion(delta: float) -> bool:
	if not is_finite(delta) or delta <= 0.0:
		return false
	if not is_visible_in_tree():
		_motion_clock = 0.0
		return false
	var synced := sync_from_ui()
	if not MOTION.enabled:
		_motion_clock = 0.0
		return synced
	var advance := minf(delta, 0.1)
	pulse_elapsed += advance
	_motion_clock += advance
	if _motion_clock >= ANIM_FRAME_SECONDS:
		_motion_clock = fmod(_motion_clock, ANIM_FRAME_SECONDS)
		queue_redraw()
		return true
	return synced


func _process(delta: float) -> void:
	step_motion(delta)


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


static func _append_well_clasps(outer_buf: PackedVector2Array, inner_buf: PackedVector2Array, rect: Rect2) -> void:
	var x0 := rect.position.x
	var y0 := rect.position.y
	var x1 := rect.position.x + rect.size.x
	var y1 := rect.position.y + rect.size.y
	var c := CLASP_LEN
	# Four forged bronze corner clasps (L-brackets + inner miter bevels).
	_append_segment(outer_buf, Vector2(x0, y0 + c), Vector2(x0, y0))
	_append_segment(outer_buf, Vector2(x0, y0), Vector2(x0 + c, y0))
	_append_segment(outer_buf, Vector2(x1 - c, y0), Vector2(x1, y0))
	_append_segment(outer_buf, Vector2(x1, y0), Vector2(x1, y0 + c))
	_append_segment(outer_buf, Vector2(x0, y1 - c), Vector2(x0, y1))
	_append_segment(outer_buf, Vector2(x0, y1), Vector2(x0 + c, y1))
	_append_segment(outer_buf, Vector2(x1 - c, y1), Vector2(x1, y1))
	_append_segment(outer_buf, Vector2(x1, y1), Vector2(x1, y1 - c))
	# Inner corner bevel braces + subtle header separator rule.
	_append_segment(inner_buf, Vector2(x0 + 4.0, y0 + 8.0), Vector2(x0 + 8.0, y0 + 4.0))
	_append_segment(inner_buf, Vector2(x1 - 8.0, y0 + 4.0), Vector2(x1 - 4.0, y0 + 8.0))
	_append_segment(inner_buf, Vector2(x0 + 4.0, y1 - 8.0), Vector2(x0 + 8.0, y1 - 4.0))
	_append_segment(inner_buf, Vector2(x1 - 8.0, y1 - 4.0), Vector2(x1 - 4.0, y1 - 8.0))
	_append_segment(inner_buf, Vector2(x0 + 12.0, y0 + 32.0), Vector2(x1 - 12.0, y0 + 32.0))


func _draw() -> void:
	if size.x < 16.0 or size.y < 16.0:
		used_hand_drawn_art = false
		return
	redraw_serial += 1
	var primitives := 0
	var pulse := 0.5 + 0.5 * sin(pulse_elapsed * 3.2) if MOTION.enabled else 0.0
	var art: Variant = _desk_art()
	var calib_sheet: Texture2D = art.settings_calibrator_sheet() as Texture2D if art != null else null
	used_hand_drawn_art = calib_sheet != null

	# 1. Dual-well double-line architectural frames & subtle hand-drawn brass rail underlay.
	if calib_sheet != null:
		var rail_src: Rect2 = art.SETTINGS_CALIBRATOR_RECTS["rail"] as Rect2
		var audio_rail_dst := Rect2(AUDIO_WELL.position.x + 8.0, AUDIO_ROW_Y0 - 10.0, AUDIO_WELL.size.x - 16.0, 152.0)
		var access_rail_dst := Rect2(ACCESS_WELL.position.x + 8.0, 130.0, ACCESS_WELL.size.x - 16.0, 168.0)
		primitives += int(art.draw_slice_direct(self, calib_sheet, rail_src, audio_rail_dst, PAL_ART_RAIL_WASH))
		primitives += int(art.draw_slice_direct(self, calib_sheet, rail_src, access_rail_dst, PAL_ART_RAIL_WASH))
	draw_rect(AUDIO_WELL, PAL_WELL_OUTER, false, 1.4)
	draw_rect(AUDIO_WELL.grow(-3.0), PAL_WELL_INNER, false, 1.0)
	draw_rect(ACCESS_WELL, PAL_WELL_OUTER, false, 1.4)
	draw_rect(ACCESS_WELL.grow(-3.0), PAL_WELL_INNER, false, 1.0)
	primitives += 4

	# 2. Forged bronze corner clasps, central vertical spine, and y = 380 divider rule.
	var clasp_outer := PackedVector2Array()
	var clasp_inner := PackedVector2Array()
	_append_well_clasps(clasp_outer, clasp_inner, AUDIO_WELL)
	_append_well_clasps(clasp_outer, clasp_inner, ACCESS_WELL)
	# Vertical central architectural spine between the two wells.
	_append_segment(clasp_inner, Vector2(SPINE_X, AUDIO_WELL.position.y + 6.0), Vector2(SPINE_X, DIVIDER_Y - 6.0))
	_append_segment(clasp_inner, Vector2(SPINE_X - 4.0, AUDIO_WELL.position.y + 6.0), Vector2(SPINE_X + 4.0, AUDIO_WELL.position.y + 6.0))
	_append_segment(clasp_inner, Vector2(SPINE_X - 3.0, 238.0), Vector2(SPINE_X + 3.0, 238.0))
	# Under-rail shadow for forged divider at y = 380.
	_append_segment(clasp_inner, Vector2(AUDIO_WELL.position.x + 8.0, DIVIDER_Y + 1.5), Vector2(ACCESS_WELL.position.x + ACCESS_WELL.size.x - 8.0, DIVIDER_Y + 1.5))

	var divider_bright := PackedVector2Array()
	var div_left := AUDIO_WELL.position.x + 4.0
	var div_right := ACCESS_WELL.position.x + ACCESS_WELL.size.x - 4.0
	_append_segment(divider_bright, Vector2(div_left, DIVIDER_Y), Vector2(SPINE_X - 8.0, DIVIDER_Y))
	_append_segment(divider_bright, Vector2(SPINE_X + 8.0, DIVIDER_Y), Vector2(div_right, DIVIDER_Y))
	_append_segment(divider_bright, Vector2(div_left, DIVIDER_Y - 2.5), Vector2(div_left, DIVIDER_Y + 2.5))
	_append_segment(divider_bright, Vector2(div_right, DIVIDER_Y - 2.5), Vector2(div_right, DIVIDER_Y + 2.5))

	draw_multiline(clasp_outer, PAL_BRASS_BRIGHT, 2.0)
	draw_multiline(clasp_inner, PAL_BRASS_DIM, 1.0)
	draw_multiline(divider_bright, PAL_BRASS, 1.3)
	draw_colored_polygon(_diamond_points(Vector2(SPINE_X, DIVIDER_Y), 5.0, 3.6), PAL_BRASS_BRIGHT)
	draw_colored_polygon(_diamond_points(Vector2(SPINE_X, DIVIDER_Y), 2.2, 1.6), PAL_THREAD)
	draw_colored_polygon(_diamond_points(Vector2(div_left + 3.0, DIVIDER_Y), 2.8, 2.2), PAL_COPPER)
	draw_colored_polygon(_diamond_points(Vector2(div_right - 3.0, DIVIDER_Y), 2.8, 2.2), PAL_COPPER)
	primitives += 7

	# 3. Engraved acoustic tuning-fork hallmark in the Audio Well header (x = 121..238, y = 113).
	var fork_y := 113.0
	var active_ratio := clampf(audio_volumes[active_audio_row] / 100.0, 0.0, 1.0)
	var wave_spread := 0.8 * pulse * active_ratio
	var fork_details := PackedVector2Array()
	_append_segment(fork_details, Vector2(161.0, fork_y - 4.2 - wave_spread), Vector2(163.0, fork_y - 1.8))
	_append_segment(fork_details, Vector2(163.0, fork_y - 1.8), Vector2(163.0, fork_y + 1.8))
	_append_segment(fork_details, Vector2(163.0, fork_y + 1.8), Vector2(161.0, fork_y + 4.2 + wave_spread))
	_append_segment(fork_details, Vector2(166.0, fork_y - 6.0 - wave_spread), Vector2(168.5, fork_y - 2.5))
	_append_segment(fork_details, Vector2(168.5, fork_y - 2.5), Vector2(168.5, fork_y + 2.5))
	_append_segment(fork_details, Vector2(168.5, fork_y + 2.5), Vector2(166.0, fork_y + 6.0 + wave_spread))
	# Horizontal engraved fillet rule stopping safely left of settings_save_notice (x = 250).
	_append_segment(fork_details, Vector2(174.0, fork_y), Vector2(236.0, fork_y))
	_append_segment(fork_details, Vector2(236.0, fork_y - 2.2), Vector2(236.0, fork_y + 2.2))

	if calib_sheet != null:
		var fork_src: Rect2 = art.SETTINGS_CALIBRATOR_RECTS["tuning_fork"] as Rect2
		var fork_tint := PAL_ART_FORK_IDLE.lerp(PAL_ART_FORK_LIT, clampf(active_ratio * (0.65 + 0.35 * pulse), 0.0, 1.0))
		primitives += int(art.draw_slice_fit(self, calib_sheet, fork_src, Rect2(118.0, 99.0, 28.0, 28.0), fork_tint))
		var stick_src: Rect2 = art.SETTINGS_CALIBRATOR_RECTS["stick"] as Rect2
		var stick_box := Rect2(ACCESS_WELL.position.x + ACCESS_WELL.size.x - 36.0, 100.0, 26.0, 26.0)
		primitives += int(art.draw_slice_fit(self, calib_sheet, stick_src, stick_box, PAL_ART_STICK_HALLMARK))
		draw_multiline(fork_details, PAL_COPPER, 1.1)
		var jewel_tint := PAL_FORK_IDLE.lerp(PAL_FORK_LIT, clampf(active_ratio * (0.65 + 0.35 * pulse), 0.0, 1.0))
		draw_colored_polygon(_diamond_points(Vector2(152.0, fork_y), 2.5, 2.5), jewel_tint)
		primitives += 2
	else:
		var fork_tines := PackedVector2Array([
			Vector2(157.0, fork_y - 4.8),
			Vector2(141.0, fork_y - 4.8),
			Vector2(136.5, fork_y - 2.8),
			Vector2(134.8, fork_y),
			Vector2(136.5, fork_y + 2.8),
			Vector2(141.0, fork_y + 4.8),
			Vector2(157.0, fork_y + 4.8),
		])
		_append_segment(fork_details, Vector2(123.0, fork_y), Vector2(134.8, fork_y))
		_append_segment(fork_details, Vector2(131.5, fork_y - 3.2), Vector2(131.5, fork_y + 3.2))
		draw_polyline(fork_tines, PAL_BRASS_BRIGHT, 1.6)
		draw_multiline(fork_details, PAL_COPPER, 1.1)
		var jewel_tint := PAL_FORK_IDLE.lerp(PAL_FORK_LIT, clampf(active_ratio * (0.65 + 0.35 * pulse), 0.0, 1.0))
		draw_colored_polygon(_diamond_points(Vector2(152.0, fork_y), 2.7, 2.7), jewel_tint)
		draw_colored_polygon(_diamond_points(Vector2(121.0, fork_y), 2.2, 2.2), PAL_BRASS)
		primitives += 4

	# 4. Active audio row selection band + sculpted auric needle cursor pip.
	var sel_y := AUDIO_ROW_Y0 + float(active_audio_row) * AUDIO_ROW_STEP
	var sel_band := Rect2(AUDIO_WELL.position.x + 5.0, sel_y - 7.0, AUDIO_WELL.size.x - 10.0, 35.0)
	var sel_rails := PackedVector2Array()
	_append_segment(sel_rails, Vector2(sel_band.position.x, sel_band.position.y), Vector2(sel_band.position.x + sel_band.size.x, sel_band.position.y))
	_append_segment(sel_rails, Vector2(sel_band.position.x, sel_band.position.y + sel_band.size.y), Vector2(sel_band.position.x + sel_band.size.x, sel_band.position.y + sel_band.size.y))
	_append_segment(sel_rails, Vector2(sel_band.position.x, sel_band.position.y), Vector2(sel_band.position.x, sel_band.position.y + sel_band.size.y))
	var pip_center := Vector2(AUDIO_WELL.position.x + 6.5, sel_y + AUDIO_SLIDER_H * 0.5)
	var pip_outer := PackedVector2Array([
		pip_center + Vector2(-2.2, -5.2),
		pip_center + Vector2(5.4, 0.0),
		pip_center + Vector2(-2.2, 5.2),
		pip_center + Vector2(-4.2, 0.0),
	])
	var pip_core := PackedVector2Array([
		pip_center + Vector2(-0.8, -2.4),
		pip_center + Vector2(2.6, 0.0),
		pip_center + Vector2(-0.8, 2.4),
		pip_center + Vector2(-1.8, 0.0),
	])
	draw_rect(sel_band, PAL_SELECT_WASH, true)
	draw_multiline(sel_rails, PAL_SELECT_RAIL, 1.1)
	draw_colored_polygon(pip_outer, PAL_AURIC_BRIGHT)
	draw_colored_polygon(pip_core, PAL_IVORY)
	primitives += 4

	# 5. Graduated brass decibel tick marks + live 3-bar resonance bays for the 4 audio sliders.
	var audio_minor := PackedVector2Array()
	var audio_major := PackedVector2Array()
	var audio_lit := PackedVector2Array()
	var audio_active_lit := PackedVector2Array()
	var res_dim := PackedVector2Array()
	var res_lit := PackedVector2Array()
	var res_active := PackedVector2Array()

	for index in AUDIO_KEYS.size():
		var row_y := AUDIO_ROW_Y0 + float(index) * AUDIO_ROW_STEP
		var top_y := row_y - 3.5
		var bot_y := row_y + AUDIO_SLIDER_H + 3.5
		var vol_ratio := clampf(audio_volumes[index] / 100.0, 0.0, 1.0)
		var is_active := index == active_audio_row
		# Subtle horizontal baseline rules framing the slider.
		_append_segment(audio_minor, Vector2(AUDIO_SLIDER_X, top_y + 2.5), Vector2(AUDIO_SLIDER_X + AUDIO_SLIDER_W, top_y + 2.5))
		_append_segment(audio_minor, Vector2(AUDIO_SLIDER_X, bot_y - 2.5), Vector2(AUDIO_SLIDER_X + AUDIO_SLIDER_W, bot_y - 2.5))
		for step_i in 9:
			var frac := float(step_i) / 8.0
			var tx := AUDIO_SLIDER_X + frac * AUDIO_SLIDER_W
			var is_major := (step_i % 2) == 0
			var len_h := 4.0 if is_major else 2.2
			var lit := vol_ratio > 0.005 and frac <= vol_ratio + 0.015
			if lit:
				if is_active:
					_append_segment(audio_active_lit, Vector2(tx, top_y + 2.5 - len_h), Vector2(tx, top_y + 2.5))
					_append_segment(audio_active_lit, Vector2(tx, bot_y - 2.5), Vector2(tx, bot_y - 2.5 + len_h))
				else:
					_append_segment(audio_lit, Vector2(tx, top_y + 2.5 - len_h), Vector2(tx, top_y + 2.5))
					_append_segment(audio_lit, Vector2(tx, bot_y - 2.5), Vector2(tx, bot_y - 2.5 + len_h))
			elif is_major:
				_append_segment(audio_major, Vector2(tx, top_y + 2.5 - len_h), Vector2(tx, top_y + 2.5))
				_append_segment(audio_major, Vector2(tx, bot_y - 2.5), Vector2(tx, bot_y - 2.5 + len_h))
			else:
				_append_segment(audio_minor, Vector2(tx, top_y + 2.5 - len_h), Vector2(tx, top_y + 2.5))
				_append_segment(audio_minor, Vector2(tx, bot_y - 2.5), Vector2(tx, bot_y - 2.5 + len_h))

		# Live 3-bar stepped resonance bay to the right of each audio slider (x = 453..474).
		var bay_rect := Rect2(RES_BAY_X, row_y + 1.0, RES_BAY_W, AUDIO_SLIDER_H - 2.0)
		draw_rect(bay_rect, PAL_IRON_WELL, true)
		primitives += 1
		var base_y := bay_rect.position.y + bay_rect.size.y - 2.0
		var max_bar_h := bay_rect.size.y - 4.0
		for bar_i in 3:
			var bx := bay_rect.position.x + 4.5 + float(bar_i) * 6.0
			var slot_h := max_bar_h * (0.45 + float(bar_i) * 0.275)
			_append_segment(res_dim, Vector2(bx, base_y), Vector2(bx, base_y - slot_h))
			var threshold_v := float(bar_i) * 0.30 + 0.04
			if vol_ratio >= threshold_v:
				var fill_frac := clampf((vol_ratio - float(bar_i) * 0.24) / 0.52, 0.28, 1.0)
				var shimmer := 1.0
				if is_active and MOTION.enabled:
					shimmer = 0.88 + 0.12 * sin(pulse_elapsed * 4.2 + float(bar_i) * 1.15)
				var lit_h := clampf(slot_h * fill_frac * shimmer, 2.5, slot_h)
				if is_active:
					_append_segment(res_active, Vector2(bx, base_y), Vector2(bx, base_y - lit_h))
				else:
					_append_segment(res_lit, Vector2(bx, base_y), Vector2(bx, base_y - lit_h))

	draw_multiline(audio_minor, PAL_TICK_DIM, 1.0)
	primitives += 1
	if not audio_major.is_empty():
		draw_multiline(audio_major, PAL_BRASS_DIM, 1.2)
		primitives += 1
	if not audio_lit.is_empty():
		draw_multiline(audio_lit, PAL_BRASS, 1.3)
		primitives += 1
	if not audio_active_lit.is_empty():
		draw_multiline(audio_active_lit, PAL_AURIC_BRIGHT, 1.5)
		primitives += 1
	draw_multiline(res_dim, PAL_RES_DIM, 3.0)
	primitives += 1
	if not res_lit.is_empty():
		draw_multiline(res_lit, PAL_BRASS, 3.0)
		primitives += 1
	if not res_active.is_empty():
		draw_multiline(res_active, PAL_AURIC_BRIGHT, 3.0)
		primitives += 1

	# 6. Graduated brass vernier tick marks behind the 5 right-well accessibility sliders.
	var acc_minor := PackedVector2Array()
	var acc_major := PackedVector2Array()
	var acc_lit := PackedVector2Array()
	var acc_guides := PackedVector2Array()

	for index in ACCESS_ROW_YS.size():
		var base_row_y := float(ACCESS_ROW_YS[index])
		var slider_y := base_row_y + ACCESS_SLIDER_Y_OFFSET
		var top_y := slider_y - 2.0
		var bot_y := slider_y + ACCESS_SLIDER_H + 2.0
		var ratio := clampf(accessibility_ratios[index], 0.0, 1.0)
		var subdivisions := 8
		if index == 0:
			subdivisions = 9
		elif index == 1:
			subdivisions = 6
		else:
			subdivisions = 4
		_append_segment(acc_minor, Vector2(ACCESS_SLIDER_X, top_y + 1.5), Vector2(ACCESS_SLIDER_X + ACCESS_SLIDER_W, top_y + 1.5))
		_append_segment(acc_minor, Vector2(ACCESS_SLIDER_X, bot_y - 1.5), Vector2(ACCESS_SLIDER_X + ACCESS_SLIDER_W, bot_y - 1.5))
		for step_i in subdivisions + 1:
			var frac := float(step_i) / float(subdivisions)
			var tx := ACCESS_SLIDER_X + frac * ACCESS_SLIDER_W
			var is_major := step_i == 0 or step_i == subdivisions or (subdivisions % 2 == 0 and step_i == subdivisions / 2)
			var tick_h := 3.4 if is_major else 2.0
			var lit := ratio > 0.005 and frac <= ratio + 0.015
			if lit:
				_append_segment(acc_lit, Vector2(tx, top_y + 1.5 - tick_h), Vector2(tx, top_y + 1.5))
				_append_segment(acc_lit, Vector2(tx, bot_y - 1.5), Vector2(tx, bot_y - 1.5 + tick_h))
			elif is_major:
				_append_segment(acc_major, Vector2(tx, top_y + 1.5 - tick_h), Vector2(tx, top_y + 1.5))
				_append_segment(acc_major, Vector2(tx, bot_y - 1.5), Vector2(tx, bot_y - 1.5 + tick_h))
			else:
				_append_segment(acc_minor, Vector2(tx, top_y + 1.5 - tick_h), Vector2(tx, top_y + 1.5))
				_append_segment(acc_minor, Vector2(tx, bot_y - 1.5), Vector2(tx, bot_y - 1.5 + tick_h))
		# Miniature right-margin brass vernier scale rail (x = 954..976).
		var mid_y := slider_y + ACCESS_SLIDER_H * 0.5
		_append_segment(acc_guides, Vector2(VERNIER_PIP_X0, mid_y), Vector2(VERNIER_PIP_X0 + VERNIER_PIP_W, mid_y))
		_append_segment(acc_guides, Vector2(VERNIER_PIP_X0, mid_y - 3.0), Vector2(VERNIER_PIP_X0, mid_y + 3.0))
		_append_segment(acc_guides, Vector2(VERNIER_PIP_X0 + VERNIER_PIP_W, mid_y - 3.0), Vector2(VERNIER_PIP_X0 + VERNIER_PIP_W, mid_y + 3.0))

	draw_multiline(acc_minor, PAL_TICK_DIM, 1.0)
	primitives += 1
	if not acc_major.is_empty():
		draw_multiline(acc_major, PAL_BRASS_DIM, 1.2)
		primitives += 1
	if not acc_lit.is_empty():
		draw_multiline(acc_lit, PAL_BRASS, 1.3)
		primitives += 1
	draw_multiline(acc_guides, PAL_COPPER, 1.0)
	primitives += 1

	for index in ACCESS_ROW_YS.size():
		var mid_y := float(ACCESS_ROW_YS[index]) + ACCESS_SLIDER_Y_OFFSET + ACCESS_SLIDER_H * 0.5
		var ratio := clampf(accessibility_ratios[index], 0.0, 1.0)
		var pip_x := VERNIER_PIP_X0 + 2.0 + ratio * (VERNIER_PIP_W - 4.0)
		draw_colored_polygon(_diamond_points(Vector2(pip_x, mid_y), 3.0, 3.0), PAL_BRASS_BRIGHT if ratio > 0.01 else PAL_BRASS_DIM)
		primitives += 1

	# 7. Four outer sanctum corner rivet diamonds.
	for corner in [
		AUDIO_WELL.position + Vector2(3.0, 3.0),
		Vector2(AUDIO_WELL.position.x + AUDIO_WELL.size.x - 3.0, AUDIO_WELL.position.y + 3.0),
		ACCESS_WELL.position + Vector2(3.0, 3.0),
		Vector2(ACCESS_WELL.position.x + ACCESS_WELL.size.x - 3.0, ACCESS_WELL.position.y + 3.0),
	]:
		draw_colored_polygon(_diamond_points(corner, 2.3, 2.3), PAL_GOLD)
		primitives += 1

	last_primitive_count = primitives
