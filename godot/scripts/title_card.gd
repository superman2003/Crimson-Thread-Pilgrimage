extends CanvasLayer
## Launch title shown over the loaded world: continue, start over, or quit.
## Only a player launching the game sees it. Validations instantiate World
## themselves, and a headless run has nobody to press a button.
const TYPE := preload("res://scripts/ui_type_scale.gd")
const PROGRESS := preload("res://scripts/journey_progress.gd")
const TITLE_MENU_ART_PATH := "res://scripts/ui_title_menu_art.gd"
const CLOSE_OWNER_NAME := "PilgrimageApplicationClose"
const WARNING_IVORY := Color("e8d7b8")
const HEADING_IVORY := Color("f0e2c8")
const HEADING_OUTLINE := Color("120c10")
const SHADE_VEIL := Color(0.03, 0.02, 0.03, 0.72)
const SHADE_SOLID := Color(0.03, 0.02, 0.03, 1.0)
static var shown := false
signal chosen(action: String)
var level: Node
var buttons := {}
var slot_buttons := {}
var utility_buttons := {}
var kept_audio_mode := Node.PROCESS_MODE_INHERIT
var kept_bgm_mode := Node.PROCESS_MODE_INHERIT
var holding_pause := false
var launch_card := false
var held_hud: Control
var kept_hud_visible := true
var has_journey_state := false
var language_cue_label: Label
var locale_override := ""
var warning_panel: PanelContainer
var warning_label: Label
var theater_backdrop: TitleTheaterBackdrop
var crest_emblem: TitleCrestEmblem
var divider_rule: TitleDividerRule
var focus_cursor: TitleFocusCursor

class TitleTheaterBackdrop extends Control:
	const MOTE_COUNT := 22
	const THREAD_COUNT := 8
	const VIGNETTE_HALF_STEPS := 20
	const FRAME_SECONDS := 1.0 / 30.0
	const VELVET_DARK := Color(0.02, 0.014, 0.024, 1.0)
	const CENTER_VEIL := Color(0.03, 0.02, 0.03, 0.34)
	const ARCH_SHADOW := Color(0.045, 0.035, 0.05, 0.76)
	const ARCH_IRON := Color(0.09, 0.075, 0.10, 0.64)
	const ARCH_BRASS := Color(0.76, 0.62, 0.42, 0.18)
	const SILK_THREAD := Color(0.72, 0.17, 0.22, 0.28)
	const SILK_DEW := Color(0.94, 0.38, 0.40, 0.44)
	const DUST_HALO := Color(0.90, 0.75, 0.45, 0.14)
	const DUST_CORE := Color(0.96, 0.87, 0.66, 0.48)
	const EMBER_HALO := Color(0.82, 0.19, 0.24, 0.17)
	const EMBER_CORE := Color(0.96, 0.42, 0.38, 0.54)

	var motion_elapsed := 0.0
	var redraw_accumulator := 0.0
	var motion_step_count := 0
	var draw_pass_count := 0
	var last_draw_used_art := false
	var _art_present := -1
	var _motion_script: Variant = null
	var _last_motion_on := true
	var _cached_size := Vector2(-1.0, -1.0)
	var _mote_u := PackedFloat32Array()
	var _mote_v := PackedFloat32Array()
	var _mote_speed := PackedFloat32Array()
	var _mote_sway_amp := PackedFloat32Array()
	var _mote_sway_freq := PackedFloat32Array()
	var _mote_phase := PackedFloat32Array()
	var _mote_radius := PackedFloat32Array()
	var _mote_is_crimson := PackedByteArray()
	var _thread_u := PackedFloat32Array()
	var _thread_len_v := PackedFloat32Array()
	var _thread_phase := PackedFloat32Array()
	var _vignette_top_rings: Array[PackedVector2Array] = []
	var _vignette_bottom_rings: Array[PackedVector2Array] = []
	var _vignette_alphas := PackedFloat32Array([0.14, 0.18, 0.22, 0.28])
	var _center_veil_poly := PackedVector2Array()
	var _arch_left_outer := PackedVector2Array()
	var _arch_right_outer := PackedVector2Array()
	var _arch_left_rib := PackedVector2Array()
	var _arch_right_rib := PackedVector2Array()
	var _arch_left_tracery := PackedVector2Array()
	var _arch_right_tracery := PackedVector2Array()
	var _ember_diamond := PackedVector2Array()

	func _init() -> void:
		name = "TitleTheaterBackdrop"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		process_mode = Node.PROCESS_MODE_ALWAYS
		if ResourceLoader.exists("res://scripts/decorative_motion.gd", "Script"):
			_motion_script = load("res://scripts/decorative_motion.gd")
		_last_motion_on = is_motion_enabled()
		_ember_diamond.resize(4)
		_init_motes_and_threads()

	func _art() -> Variant:
		if _art_present == -1:
			_art_present = 1 if ResourceLoader.exists(TITLE_MENU_ART_PATH, "Script") else 0
		if _art_present == 0:
			return null
		return load(TITLE_MENU_ART_PATH)

	func _ready() -> void:
		resized.connect(_on_resized)
		_ensure_geometry()

	func _on_resized() -> void:
		_cached_size = Vector2(-1.0, -1.0)
		queue_redraw()

	func is_motion_enabled() -> bool:
		if _motion_script != null:
			return _motion_script.get("enabled") != false
		return true

	func mote_count() -> int:
		return MOTE_COUNT

	func thread_count() -> int:
		return THREAD_COUNT

	func _init_motes_and_threads() -> void:
		_mote_u.resize(MOTE_COUNT)
		_mote_v.resize(MOTE_COUNT)
		_mote_speed.resize(MOTE_COUNT)
		_mote_sway_amp.resize(MOTE_COUNT)
		_mote_sway_freq.resize(MOTE_COUNT)
		_mote_phase.resize(MOTE_COUNT)
		_mote_radius.resize(MOTE_COUNT)
		_mote_is_crimson.resize(MOTE_COUNT)
		for i in MOTE_COUNT:
			var fi := float(i)
			# Keep ambient motes concentrated in the flanking sanctuary aisles so menu text stays spotless.
			var side_u := fmod(0.07 + fi * 0.137, 0.34)
			_mote_u[i] = side_u if (i % 2 == 0) else (1.0 - side_u)
			_mote_v[i] = fmod(0.11 + fi * 0.193, 0.86) + 0.07
			_mote_speed[i] = 0.014 + float(i % 5) * 0.0045
			_mote_sway_amp[i] = 6.0 + float(i % 4) * 3.5
			_mote_sway_freq[i] = 0.45 + float(i % 6) * 0.11
			_mote_phase[i] = fi * 0.83
			_mote_radius[i] = 1.35 + float(i % 4) * 0.42
			_mote_is_crimson[i] = 1 if (i % 3 == 0) else 0
		_thread_u.resize(THREAD_COUNT)
		_thread_len_v.resize(THREAD_COUNT)
		_thread_phase.resize(THREAD_COUNT)
		var anchors := [0.075, 0.125, 0.185, 0.245, 0.755, 0.815, 0.875, 0.925]
		var lengths := [0.34, 0.26, 0.21, 0.16, 0.16, 0.21, 0.26, 0.34]
		for t in THREAD_COUNT:
			_thread_u[t] = float(anchors[t])
			_thread_len_v[t] = float(lengths[t])
			_thread_phase[t] = float(t) * 0.91

	func mote_position(index: int, canvas_size: Vector2 = Vector2.ZERO) -> Vector2:
		var idx := clampi(index, 0, MOTE_COUNT - 1)
		var extent := canvas_size if (canvas_size.x > 2.0 and canvas_size.y > 2.0) else _effective_size()
		var t := motion_elapsed
		var v := fposmod(_mote_v[idx] - t * _mote_speed[idx], 1.0)
		var sway := sin(t * _mote_sway_freq[idx] + _mote_phase[idx]) * _mote_sway_amp[idx]
		return Vector2(_mote_u[idx] * extent.x + sway, (0.04 + v * 0.92) * extent.y)

	func _effective_size() -> Vector2:
		if size.x > 2.0 and size.y > 2.0:
			return size
		var vp := get_viewport_rect().size
		return vp if (vp.x > 2.0 and vp.y > 2.0) else Vector2(1280.0, 720.0)

	func _process(delta: float) -> void:
		step_motion(delta)

	func step_motion(delta: float) -> bool:
		var motion_on := is_motion_enabled()
		if motion_on != _last_motion_on:
			_last_motion_on = motion_on
			redraw_accumulator = 0.0
			queue_redraw()
		if not motion_on or not is_finite(delta) or delta <= 0.0 or not is_visible_in_tree():
			redraw_accumulator = 0.0
			return false
		var advance := minf(delta, 0.1)
		redraw_accumulator += advance
		if redraw_accumulator < FRAME_SECONDS:
			return false
		var steps := int(floor(redraw_accumulator / FRAME_SECONDS))
		redraw_accumulator = fmod(redraw_accumulator, FRAME_SECONDS)
		motion_elapsed = fposmod(motion_elapsed + float(steps) * FRAME_SECONDS, 3600.0)
		motion_step_count += steps
		queue_redraw()
		return true

	func _ensure_geometry() -> Vector2:
		var extent := _effective_size()
		if extent.is_equal_approx(_cached_size):
			return extent
		_cached_size = extent
		var w := extent.x
		var h := extent.y
		var cx := w * 0.5
		var cy := h * 0.48
		_vignette_top_rings.clear()
		_vignette_bottom_rings.clear()
		var ring_factors := [
			Vector2(0.47, 0.45),
			Vector2(0.58, 0.56),
			Vector2(0.70, 0.68),
			Vector2(0.84, 0.82),
		]
		var max_ry := maxf(4.0, minf(cy - 1.0, h - cy - 1.0))
		var max_rx := maxf(4.0, cx - 1.0)
		for rf in ring_factors:
			var rx := clampf(w * rf.x, 4.0, max_rx)
			var ry := clampf(h * rf.y, 4.0, max_ry)
			var top_poly := PackedVector2Array()
			top_poly.resize(VIGNETTE_HALF_STEPS + 5)
			top_poly[0] = Vector2(0.0, 0.0)
			top_poly[1] = Vector2(w, 0.0)
			top_poly[2] = Vector2(w, cy)
			for s in range(VIGNETTE_HALF_STEPS + 1):
				var theta := PI * float(s) / float(VIGNETTE_HALF_STEPS)
				top_poly[3 + s] = Vector2(cx + cos(theta) * rx, cy - sin(theta) * ry)
			top_poly[VIGNETTE_HALF_STEPS + 4] = Vector2(0.0, cy)
			_vignette_top_rings.append(top_poly)

			var bot_poly := PackedVector2Array()
			bot_poly.resize(VIGNETTE_HALF_STEPS + 5)
			bot_poly[0] = Vector2(w, h)
			bot_poly[1] = Vector2(0.0, h)
			bot_poly[2] = Vector2(0.0, cy)
			for s in range(VIGNETTE_HALF_STEPS + 1):
				var theta := PI * (1.0 - float(s) / float(VIGNETTE_HALF_STEPS))
				bot_poly[3 + s] = Vector2(cx + cos(theta) * rx, cy + sin(theta) * ry)
			bot_poly[VIGNETTE_HALF_STEPS + 4] = Vector2(w, cy)
			_vignette_bottom_rings.append(bot_poly)

		var veil_half_w := minf(w * 0.27, 340.0)
		_center_veil_poly = PackedVector2Array([
			Vector2(cx - veil_half_w * 0.72, h * 0.06),
			Vector2(cx + veil_half_w * 0.72, h * 0.06),
			Vector2(cx + veil_half_w, cy),
			Vector2(cx + veil_half_w * 0.80, h * 0.95),
			Vector2(cx - veil_half_w * 0.80, h * 0.95),
			Vector2(cx - veil_half_w, cy),
		])

		# Left and right pointed Gothic sanctuary archway silhouettes & ribs.
		var pier_w := clampf(w * 0.048, 36.0, 74.0)
		var arch_reach := clampf(w * 0.30, 210.0, 420.0)
		_arch_left_outer = PackedVector2Array([
			Vector2(0.0, 0.0),
			Vector2(arch_reach, 0.0),
			Vector2(arch_reach * 0.68, h * 0.09),
			Vector2(pier_w * 1.95, h * 0.24),
			Vector2(pier_w * 1.22, h * 0.46),
			Vector2(pier_w * 1.05, h),
			Vector2(0.0, h),
		])
		_arch_right_outer = PackedVector2Array()
		_arch_right_outer.resize(_arch_left_outer.size())
		for i in _arch_left_outer.size():
			var p := _arch_left_outer[i]
			_arch_right_outer[i] = Vector2(w - p.x, p.y)

		_arch_left_rib = PackedVector2Array([
			Vector2(pier_w * 1.02, h * 0.96),
			Vector2(pier_w * 1.18, h * 0.46),
			Vector2(pier_w * 1.88, h * 0.24),
			Vector2(arch_reach * 0.66, h * 0.09),
			Vector2(arch_reach * 0.98, h * 0.015),
		])
		_arch_right_rib = PackedVector2Array()
		_arch_right_rib.resize(_arch_left_rib.size())
		for i in _arch_left_rib.size():
			var p := _arch_left_rib[i]
			_arch_right_rib[i] = Vector2(w - p.x, p.y)

		_arch_left_tracery = PackedVector2Array([
			Vector2(pier_w * 0.58, h * 0.88),
			Vector2(pier_w * 0.72, h * 0.38),
			Vector2(pier_w * 1.32, h * 0.18),
			Vector2(arch_reach * 0.48, h * 0.055),
		])
		_arch_right_tracery = PackedVector2Array()
		_arch_right_tracery.resize(_arch_left_tracery.size())
		for i in _arch_left_tracery.size():
			var p := _arch_left_tracery[i]
			_arch_right_tracery[i] = Vector2(w - p.x, p.y)
		return extent

	func _draw() -> void:
		var extent := _ensure_geometry()
		if extent.x <= 4.0 or extent.y <= 4.0:
			return
		draw_pass_count += 1
		var motion_on := is_motion_enabled()
		var t := motion_elapsed if motion_on else 0.0

		# 1. Soft radial velvet vignette rings around the screen edges.
		for r_idx in _vignette_top_rings.size():
			var ring_col := Color(VELVET_DARK.r, VELVET_DARK.g, VELVET_DARK.b, _vignette_alphas[r_idx])
			draw_colored_polygon(_vignette_top_rings[r_idx], ring_col)
			draw_colored_polygon(_vignette_bottom_rings[r_idx], ring_col)

		# 2. Hanging crimson silk threads in the upper gothic alcoves (behind arch ribs).
		for th in THREAD_COUNT:
			var top_x := _thread_u[th] * extent.x
			var len_px := _thread_len_v[th] * extent.y
			var sway := (sin(t * 0.85 + _thread_phase[th]) * 2.2) if motion_on else 0.0
			var mid_pt := Vector2(top_x + sway * 0.55, len_px * 0.55)
			var tip_pt := Vector2(top_x + sway, len_px)
			draw_line(Vector2(top_x, 0.0), mid_pt, SILK_THREAD, 1.15)
			draw_line(mid_pt, tip_pt, SILK_THREAD, 1.0)
			draw_circle(mid_pt, 1.7, SILK_DEW)
			draw_circle(tip_pt, 2.2, SILK_DEW)

		# 3. C-001 hand-drawn Gothic sanctuary proscenium frame (or procedural arch fallback).
		var art: Variant = _art()
		var theater_tex: Texture2D = art.title_theater_sheet() as Texture2D if art != null else null
		if theater_tex != null:
			last_draw_used_art = true
			var src: Rect2 = art.TITLE_THEATER_RECTS["frame"] as Rect2
			var pad_x := extent.x * 0.02
			var pad_y := extent.y * 0.035
			var dst := Rect2(-pad_x, -pad_y, extent.x + pad_x * 2.0, extent.y + pad_y * 2.0)
			draw_texture_rect_region(theater_tex, dst, src, Color(0.95, 0.91, 0.87, 0.94))
			draw_colored_polygon(_center_veil_poly, Color(CENTER_VEIL.r, CENTER_VEIL.g, CENTER_VEIL.b, 0.30))
		else:
			last_draw_used_art = false
			draw_colored_polygon(_center_veil_poly, CENTER_VEIL)
			draw_colored_polygon(_arch_left_outer, ARCH_SHADOW)
			draw_colored_polygon(_arch_right_outer, ARCH_SHADOW)
			draw_polyline(_arch_left_rib, ARCH_IRON, 5.0)
			draw_polyline(_arch_right_rib, ARCH_IRON, 5.0)
			draw_polyline(_arch_left_rib, ARCH_BRASS, 1.5)
			draw_polyline(_arch_right_rib, ARCH_BRASS, 1.5)
			draw_polyline(_arch_left_tracery, ARCH_BRASS, 1.1)
			draw_polyline(_arch_right_tracery, ARCH_BRASS, 1.1)

		# 4. Zero-GC fixed 22-mote sanctuary bell-dust & crimson silk embers.
		for i in MOTE_COUNT:
			var pos := mote_position(i, extent)
			var rad := _mote_radius[i]
			var pulse := (0.82 + 0.18 * sin(t * 1.7 + _mote_phase[i])) if motion_on else 0.88
			if _mote_is_crimson[i] == 1:
				draw_circle(pos, rad * 2.7, Color(EMBER_HALO.r, EMBER_HALO.g, EMBER_HALO.b, EMBER_HALO.a * pulse))
				var dr := rad * 1.35
				_ember_diamond[0] = Vector2(pos.x, pos.y - dr * 1.3)
				_ember_diamond[1] = Vector2(pos.x + dr, pos.y)
				_ember_diamond[2] = Vector2(pos.x, pos.y + dr * 1.3)
				_ember_diamond[3] = Vector2(pos.x - dr, pos.y)
				draw_colored_polygon(_ember_diamond, Color(EMBER_CORE.r, EMBER_CORE.g, EMBER_CORE.b, EMBER_CORE.a * pulse))
			else:
				draw_circle(pos, rad * 2.5, Color(DUST_HALO.r, DUST_HALO.g, DUST_HALO.b, DUST_HALO.a * pulse))
				draw_circle(pos, rad, Color(DUST_CORE.r, DUST_CORE.g, DUST_CORE.b, DUST_CORE.a * pulse))


class TitleCrestEmblem extends Control:
	const COLD_IRON := Color("262129")
	const IRON_RIM := Color("887d86")
	const BONE_IVORY := Color("efe3cb")
	const BRASS := Color("c9a46c")
	const BRASS_BRIGHT := Color("ebd09d")
	const BRASS_DIM := Color(0.79, 0.64, 0.42, 0.42)
	const SILK_DEEP := Color("8e1d27")
	const SILK_CRIMSON := Color("c8323b")
	const SILK_GLINT := Color("f06c6e")
	const GLOW_AMBER := Color(0.84, 0.66, 0.38, 0.10)
	const GLOW_CRIMSON := Color(0.72, 0.18, 0.22, 0.13)

	var draw_pass_count := 0
	var last_draw_used_art := false
	var _art_present := -1

	func _init() -> void:
		name = "TitleCrestEmblem"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size = Vector2(360.0, 64.0)

	func _art() -> Variant:
		if _art_present == -1:
			_art_present = 1 if ResourceLoader.exists(TITLE_MENU_ART_PATH, "Script") else 0
		if _art_present == 0:
			return null
		return load(TITLE_MENU_ART_PATH)

	func _draw() -> void:
		draw_pass_count += 1
		var c := Vector2(size.x * 0.5, size.y * 0.5 + 1.0)
		draw_circle(c, 28.0, GLOW_CRIMSON)
		draw_circle(c, 19.0, GLOW_AMBER)

		var art: Variant = _art()
		var crest_sheet: Texture2D = art.title_crest_sheet() as Texture2D if art != null else null
		if crest_sheet != null:
			last_draw_used_art = true
			var src: Rect2 = art.TITLE_CREST_RECTS["crest"] as Rect2
			for side in [-1.0, 1.0]:
				var s := float(side)
				draw_line(c + Vector2(s * 34.0, 0.0), c + Vector2(s * 162.0, 0.0), BRASS_DIM, 1.05)
				_draw_diamond(c + Vector2(s * 116.0, 0.0), 4.0, 2.8, BRASS, COLD_IRON)
				_draw_diamond(c + Vector2(s * 156.0, 0.0), 3.0, 2.1, SILK_CRIMSON, BRASS_BRIGHT)
			var dst_h := minf(size.y, 64.0)
			var dst_w := dst_h * (src.size.x / maxf(1.0, src.size.y))
			draw_texture_rect_region(
				crest_sheet,
				Rect2(c.x - dst_w * 0.5, c.y - dst_h * 0.5 - 1.0, dst_w, dst_h),
				src,
				Color.WHITE
			)
			return
		last_draw_used_art = false

		# Twin forged filigree Gothic wings & diamond finials.
		for side in [-1.0, 1.0]:
			var s := float(side)
			var upper_wing := PackedVector2Array([
				c + Vector2(s * 18.0, -3.0),
				c + Vector2(s * 54.0, -15.0),
				c + Vector2(s * 104.0, -9.0),
				c + Vector2(s * 148.0, -2.0),
				c + Vector2(s * 98.0, -4.5),
				c + Vector2(s * 50.0, -8.5),
			])
			draw_colored_polygon(upper_wing, COLD_IRON)
			draw_polyline(upper_wing, BRASS, 1.25, true)

			var lower_wing := PackedVector2Array([
				c + Vector2(s * 20.0, 3.5),
				c + Vector2(s * 52.0, 12.5),
				c + Vector2(s * 94.0, 7.0),
				c + Vector2(s * 60.0, 6.0),
			])
			draw_colored_polygon(lower_wing, COLD_IRON)
			draw_polyline(lower_wing, BRASS_DIM, 1.1, true)

			# Horizontal hairline & twin diamond finials.
			draw_line(c + Vector2(s * 24.0, 0.0), c + Vector2(s * 164.0, 0.0), BRASS_DIM, 1.05, true)
			_draw_diamond(c + Vector2(s * 116.0, 0.0), 4.5, 3.0, BRASS, COLD_IRON)
			_draw_diamond(c + Vector2(s * 156.0, 0.0), 3.2, 2.2, SILK_CRIMSON, BRASS_BRIGHT)

		# Central Crimson Silk Spool & Gothic Mandorla frame.
		var mandorla := PackedVector2Array([
			c + Vector2(0.0, -22.0),
			c + Vector2(15.0, -8.0),
			c + Vector2(18.0, 0.0),
			c + Vector2(15.0, 8.0),
			c + Vector2(0.0, 22.0),
			c + Vector2(-15.0, 8.0),
			c + Vector2(-18.0, 0.0),
			c + Vector2(-15.0, -8.0),
			c + Vector2(0.0, -22.0),
		])
		draw_colored_polygon(mandorla.slice(0, 8), COLD_IRON)
		draw_polyline(mandorla, BRASS, 1.55, true)
		draw_arc(c, 11.5, 0.0, TAU, 24, BRASS_DIM, 1.2, true)

		# Crimson silk spool threads wound across the bobbin core.
		for row in [-5.5, -2.0, 1.5, 5.0]:
			var r_y := float(row)
			draw_line(c + Vector2(-9.5, r_y - 1.8), c + Vector2(9.5, r_y + 1.8), SILK_DEEP, 2.2, true)
			draw_line(c + Vector2(-9.0, r_y + 1.5), c + Vector2(9.0, r_y - 1.5), SILK_CRIMSON, 1.35, true)
		draw_arc(c + Vector2(-12.0, -4.0), 9.5, PI * 0.65, PI * 1.62, 14, SILK_CRIMSON, 1.3, true)
		draw_arc(c + Vector2(12.0, 4.0), 9.5, -PI * 0.35, PI * 0.62, 14, SILK_GLINT, 1.15, true)

		# Vertical Forged Cold-Iron & Bone-Needle piercing the spool.
		var needle := PackedVector2Array([
			c + Vector2(0.0, -30.0),
			c + Vector2(3.4, -14.0),
			c + Vector2(2.2, 4.0),
			c + Vector2(0.0, 29.0),
			c + Vector2(-2.2, 4.0),
			c + Vector2(-3.4, -14.0),
		])
		draw_colored_polygon(needle, BONE_IVORY)
		var needle_outline := needle.duplicate()
		needle_outline.append(needle[0])
		draw_polyline(needle_outline, IRON_RIM, 1.15, true)
		# Pierced needle eye threaded with crimson silk knot.
		var eye_center := c + Vector2(0.0, -14.0)
		draw_line(eye_center + Vector2(0.0, -4.5), eye_center + Vector2(0.0, 4.0), COLD_IRON, 1.8, true)
		draw_circle(eye_center + Vector2(0.0, -0.5), 1.5, SILK_GLINT)

	func _draw_diamond(center: Vector2, rx: float, ry: float, fill: Color, rim: Color) -> void:
		var pts := PackedVector2Array([
			center + Vector2(0.0, -ry),
			center + Vector2(rx, 0.0),
			center + Vector2(0.0, ry),
			center + Vector2(-rx, 0.0),
		])
		draw_colored_polygon(pts, fill)
		pts.append(pts[0])
		draw_polyline(pts, rim, 1.0)


class TitleDividerRule extends Control:
	const BRASS := Color("c9a46c")
	const BRASS_SOFT := Color(0.79, 0.64, 0.42, 0.46)
	const COLD_IRON := Color("241e26")
	const SILK_CRIMSON := Color("cf3740")

	var draw_pass_count := 0
	var last_draw_used_art := false
	var _art_present := -1

	func _init() -> void:
		name = "TitleDividerRule"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size = Vector2(340.0, 14.0)

	func _art() -> Variant:
		if _art_present == -1:
			_art_present = 1 if ResourceLoader.exists(TITLE_MENU_ART_PATH, "Script") else 0
		if _art_present == 0:
			return null
		return load(TITLE_MENU_ART_PATH)

	func _draw() -> void:
		draw_pass_count += 1
		var c := size * 0.5
		var art: Variant = _art()
		var crest_sheet: Texture2D = art.title_crest_sheet() as Texture2D if art != null else null
		if crest_sheet != null:
			last_draw_used_art = true
			var src: Rect2 = art.TITLE_CREST_RECTS["divider"] as Rect2
			var dw := minf(size.x, 340.0)
			var dh := 22.0
			var sc := dh / maxf(1.0, src.size.y)
			art.draw_five_patch_h(
				self,
				crest_sheet,
				src,
				Rect2(c.x - dw * 0.5, c.y - dh * 0.5, dw, dh),
				64.0, 110.0, 64.0,
				64.0 * sc, 110.0 * sc, 64.0 * sc,
				Color.WHITE
			)
			return
		last_draw_used_art = false
		var span := minf(size.x * 0.47, 162.0)
		for side in [-1.0, 1.0]:
			var s := float(side)
			draw_line(c + Vector2(s * 12.0, 0.0), c + Vector2(s * span, 0.0), BRASS, 1.35, true)
			draw_line(c + Vector2(s * 20.0, -2.5), c + Vector2(s * (span * 0.58), -2.5), BRASS_SOFT, 0.95, true)
			draw_line(c + Vector2(s * 20.0, 2.5), c + Vector2(s * (span * 0.58), 2.5), BRASS_SOFT, 0.95, true)
			# Lancet barb & terminal pip.
			var barb := c + Vector2(s * 54.0, 0.0)
			draw_line(barb, barb + Vector2(s * 6.0, -3.5), BRASS, 1.1, true)
			draw_line(barb, barb + Vector2(s * 6.0, 3.5), BRASS, 1.1, true)
			draw_circle(c + Vector2(s * span, 0.0), 1.8, BRASS)
		var center_gem := PackedVector2Array([
			c + Vector2(0.0, -5.5),
			c + Vector2(8.5, 0.0),
			c + Vector2(0.0, 5.5),
			c + Vector2(-8.5, 0.0),
			c + Vector2(0.0, -5.5),
		])
		draw_colored_polygon(center_gem.slice(0, 4), COLD_IRON)
		draw_polyline(center_gem, BRASS, 1.3, true)
		draw_circle(c, 2.1, SILK_CRIMSON)


class TitleFocusCursor extends Control:
	const FRAME_SECONDS := 1.0 / 30.0
	const BONE_IVORY := Color("f0e4cc")
	const COLD_IRON := Color("28222b")
	const BRASS := Color("cfa86e")
	const SILK_CRIMSON := Color("cf353f")
	const SILK_GLINT := Color("f26d6f")

	var target_action := ""
	var target_button_ref: WeakRef
	var target_rect := Rect2()
	var motion_elapsed := 0.0
	var redraw_accumulator := 0.0
	var motion_step_count := 0
	var draw_pass_count := 0
	var last_draw_used_art := false
	var _art_present := -1
	var _motion_script: Variant = null
	var _last_motion_on := true

	func _init() -> void:
		name = "TitleFocusCursor"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		process_mode = Node.PROCESS_MODE_ALWAYS
		if ResourceLoader.exists("res://scripts/decorative_motion.gd", "Script"):
			_motion_script = load("res://scripts/decorative_motion.gd")
		_last_motion_on = is_motion_enabled()

	func _art() -> Variant:
		if _art_present == -1:
			_art_present = 1 if ResourceLoader.exists(TITLE_MENU_ART_PATH, "Script") else 0
		if _art_present == 0:
			return null
		return load(TITLE_MENU_ART_PATH)

	func is_motion_enabled() -> bool:
		if _motion_script != null:
			return _motion_script.get("enabled") != false
		return true

	func set_target(action: String, button: Control) -> void:
		target_action = action
		target_button_ref = weakref(button) if is_instance_valid(button) else null
		sync_target_rect(true)

	func sync_target_rect(force_redraw: bool = false) -> Rect2:
		var btn: Control = target_button_ref.get_ref() as Control if target_button_ref != null else null
		var vp := get_viewport()
		var owner_ctrl: Control = vp.gui_get_focus_owner() if vp != null else null
		if owner_ctrl != null and owner_ctrl != btn:
			var card_root := get_parent()
			if owner_ctrl is BaseButton and owner_ctrl.is_visible_in_tree() and card_root != null and card_root.is_ancestor_of(owner_ctrl):
				btn = owner_ctrl
				target_button_ref = weakref(owner_ctrl)
				var meta_action := String(owner_ctrl.get_meta("title_cursor_action", ""))
				target_action = meta_action if not meta_action.is_empty() else String(owner_ctrl.name)
				force_redraw = true
			else:
				target_action = ""
				target_button_ref = null
				if target_rect.size != Vector2.ZERO:
					target_rect = Rect2()
					queue_redraw()
				return target_rect
		if not is_instance_valid(btn) or not btn.is_visible_in_tree():
			if target_rect.size != Vector2.ZERO:
				target_rect = Rect2()
				queue_redraw()
			return target_rect
		var next_rect := btn.get_global_rect()
		if force_redraw or not next_rect.is_equal_approx(target_rect):
			target_rect = next_rect
			queue_redraw()
		return target_rect

	func _process(delta: float) -> void:
		sync_target_rect(false)
		var motion_on := is_motion_enabled()
		if motion_on != _last_motion_on:
			_last_motion_on = motion_on
			redraw_accumulator = 0.0
			queue_redraw()
		if not motion_on or target_rect.size == Vector2.ZERO or not is_finite(delta) or delta <= 0.0:
			redraw_accumulator = 0.0
			return
		var advance := minf(delta, 0.1)
		redraw_accumulator += advance
		if redraw_accumulator < FRAME_SECONDS:
			return
		var steps := int(floor(redraw_accumulator / FRAME_SECONDS))
		redraw_accumulator = fmod(redraw_accumulator, FRAME_SECONDS)
		motion_elapsed = fposmod(motion_elapsed + float(steps) * FRAME_SECONDS, 3600.0)
		motion_step_count += steps
		queue_redraw()

	func _draw() -> void:
		if target_rect.size.x <= 4.0 or target_rect.size.y <= 4.0:
			return
		draw_pass_count += 1
		var motion_on := is_motion_enabled()
		var poise := (sin(motion_elapsed * 3.2) * 2.0) if motion_on else 0.0
		var mid_y := target_rect.get_center().y

		# Subtle burnished-brass corner micro-clasps hugging the focused menu button.
		var clasp := 6.0
		var r := target_rect.grow(2.0)
		for corner in [
			[r.position, Vector2(1.0, 1.0)],
			[Vector2(r.end.x, r.position.y), Vector2(-1.0, 1.0)],
			[r.end, Vector2(-1.0, -1.0)],
			[Vector2(r.position.x, r.end.y), Vector2(1.0, -1.0)],
		]:
			var pt: Vector2 = corner[0]
			var dir: Vector2 = corner[1]
			draw_line(pt, pt + Vector2(dir.x * clasp, 0.0), BRASS, 1.25)
			draw_line(pt, pt + Vector2(0.0, dir.y * clasp), BRASS, 1.25)

		# Twin inward-pointing forged bone-needles & crimson silk knots (C-002:cursor or procedural fallback).
		var art: Variant = _art()
		var crest_sheet: Texture2D = art.title_crest_sheet() as Texture2D if art != null else null
		if crest_sheet != null:
			last_draw_used_art = true
			var src: Rect2 = art.TITLE_CREST_RECTS["cursor"] as Rect2
			var needle_scale := 0.38
			var dst_w := src.size.x * needle_scale
			var dst_h := src.size.y * needle_scale
			# C-002:cursor has tip at (0,0) and shaft angled +0.723 rad toward tail (85,75);
			# rotating right needle by -0.723 rad points tip straight LEFT with bow hanging down,
			# and mirroring left needle with scale (-1, 1) + rot +0.723 rad points straight RIGHT.
			var left_tip := Vector2(target_rect.position.x - 6.0 - poise, mid_y)
			draw_set_transform(left_tip, 0.723, Vector2(-1.0, 1.0))
			draw_texture_rect_region(crest_sheet, Rect2(0.0, 0.0, dst_w, dst_h), src, Color.WHITE)
			var right_tip := Vector2(target_rect.end.x + 6.0 + poise, mid_y)
			draw_set_transform(right_tip, -0.723, Vector2(1.0, 1.0))
			draw_texture_rect_region(crest_sheet, Rect2(0.0, 0.0, dst_w, dst_h), src, Color.WHITE)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			return
		last_draw_used_art = false

		for side in [-1.0, 1.0]:
			var s := float(side)
			var tip_x := (target_rect.position.x - 8.0 - poise) if s < 0.0 else (target_rect.end.x + 8.0 + poise)
			var tip := Vector2(tip_x, mid_y)
			var dir_out := s
			var shaft := PackedVector2Array([
				tip,
				tip + Vector2(dir_out * 13.0, -3.2),
				tip + Vector2(dir_out * 27.0, 0.0),
				tip + Vector2(dir_out * 13.0, 3.2),
			])
			draw_colored_polygon(shaft, BONE_IVORY)
			var rim := shaft.duplicate()
			rim.append(shaft[0])
			draw_polyline(rim, BRASS, 1.1, true)

			# Needle eye & crimson silk knot with twin trailing silk threads.
			var knot := tip + Vector2(dir_out * 16.5, 0.0)
			draw_line(tip + Vector2(dir_out * 11.5, 0.0), tip + Vector2(dir_out * 19.0, 0.0), COLD_IRON, 1.7, true)
			draw_circle(knot, 2.6, SILK_CRIMSON)
			draw_circle(knot, 1.2, SILK_GLINT)
			draw_line(knot, knot + Vector2(dir_out * 12.0, -5.0), SILK_CRIMSON, 1.2, true)
			draw_line(knot, knot + Vector2(dir_out * 14.0, 4.5), SILK_CRIMSON, 1.1, true)


class SettingsReturnWatcher extends Node:
	var level_ref: WeakRef
	var settings_ref: WeakRef
	var return_kind := ""
	var has_journey := false
	var launch_card := false
	var focus_action := ""
	var fired := false

	func arm(target_level: Node, settings_panel: Control, kind: String, journey: bool, launch: bool, focus: String) -> void:
		name = "SettingsReturnWatcher"
		process_mode = Node.PROCESS_MODE_ALWAYS
		level_ref = weakref(target_level)
		settings_ref = weakref(settings_panel)
		return_kind = kind
		has_journey = journey
		launch_card = launch
		focus_action = focus
		for existing in target_level.get_children():
			if existing.name.begins_with("SettingsReturnWatcher"):
				existing.queue_free()
		target_level.add_child(self)
		settings_panel.visibility_changed.connect(_on_settings_visibility_changed)

	func watch_credits(desk: Node) -> void:
		if not is_instance_valid(desk):
			return
		desk.call_deferred("open")
		call_deferred("_attach_credits_window", weakref(desk))

	func _attach_credits_window(desk_ref: WeakRef) -> void:
		if fired or is_queued_for_deletion():
			return
		var desk: Variant = desk_ref.get_ref()
		if desk == null or not is_instance_valid(desk):
			return
		var window: Variant = desk.get("window")
		if window is Window and is_instance_valid(window) and (window as Window).visible:
			(window as Window).visibility_changed.connect(_on_credits_visibility_changed.bind(weakref(window)))

	func _on_credits_visibility_changed(window_ref: WeakRef) -> void:
		if fired or is_queued_for_deletion():
			return
		var window: Variant = window_ref.get_ref()
		if window is Window and is_instance_valid(window) and (window as Window).visible:
			return
		var target_level: Variant = level_ref.get_ref()
		if target_level is Node and is_instance_valid(target_level) and String(target_level.get("active_overlay")) == "settings" and target_level.has_method("_close_overlays"):
			target_level.call("_close_overlays")

	func _on_settings_visibility_changed() -> void:
		if fired or is_queued_for_deletion():
			return
		var panel: Variant = settings_ref.get_ref()
		if not (panel is Control) or not is_instance_valid(panel):
			queue_free()
			return
		if not (panel as Control).visible:
			fired = true
			call_deferred("_try_return")

	func _try_return() -> void:
		var target_level: Variant = level_ref.get_ref()
		var panel: Variant = settings_ref.get_ref()
		queue_free()
		if not (target_level is Node) or not is_instance_valid(target_level) or target_level.is_queued_for_deletion() or not target_level.is_inside_tree():
			return
		if panel is Control and is_instance_valid(panel) and (panel as Control).visible:
			return
		if not String(target_level.get("active_overlay")).is_empty():
			return
		if target_level.get("world_loading") == true or target_level.get("chapter_transitioning") == true:
			return
		if target_level.get_node_or_null("PauseMenu") != null or target_level.get_node_or_null("TitleCard") != null:
			return
		if return_kind == "title":
			if ResourceLoader.exists("res://scripts/title_card.gd", "Script"):
				var card_script: Variant = load("res://scripts/title_card.gd")
				if card_script != null:
					var card: Node = card_script.open(target_level, has_journey)
					if card != null:
						card.launch_card = launch_card
						if not focus_action.is_empty() and card.utility_buttons.has(focus_action):
							var target_util: Control = card.utility_buttons[focus_action]
							card._on_menu_button_focused(focus_action, target_util)
							target_util.call_deferred("grab_focus")
		elif return_kind == "pause":
			if ResourceLoader.exists("res://scripts/pause_menu.gd", "Script"):
				var pause_script: Variant = load("res://scripts/pause_menu.gd")
				if pause_script != null:
					var menu: Node = pause_script.open(target_level)
					if menu != null and not focus_action.is_empty() and menu.buttons.has(focus_action):
						menu.buttons[focus_action].call_deferred("grab_focus")

static func _settings_panel_for(target_level: Node) -> Control:
	if not is_instance_valid(target_level):
		return null
	var direct: Variant = target_level.get("settings_panel")
	if direct is Control and is_instance_valid(direct):
		return direct as Control
	var shell: Variant = target_level.get("ui_shell")
	if shell is Control and is_instance_valid(shell):
		var panel: Variant = shell.get("settings")
		if panel is Control and is_instance_valid(panel):
			return panel as Control
	return null

static func arm_settings_return(target_level: Node, return_kind: String, has_journey: bool = false, launch: bool = false, focus_action: String = "") -> SettingsReturnWatcher:
	var panel := _settings_panel_for(target_level)
	if panel == null or not panel.visible:
		return null
	var watcher := SettingsReturnWatcher.new()
	watcher.arm(target_level, panel, return_kind, has_journey, launch, focus_action)
	return watcher

static func _has_live_sanctuary_canvas(world: Node) -> bool:
	if not is_instance_valid(world):
		return false
	if world is Node2D or world is Control:
		return true
	return world.get("sanctuary_backdrop") == true

static func wanted(world: Node, display: String, arguments: PackedStringArray) -> bool:
	if shown or display=="headless":return false
	for argument in arguments:
		if argument in ["--skip-title","--new-game","--script","-s"] or argument.begins_with("--save-slot=") or argument.begins_with("--quit-after"):
			return false
	return world.is_inside_tree() and world.get_tree().current_scene==world

## Called by World once its first region is published.
static func present(world: Node, has_journey: bool) -> Node:
	var arguments:=OS.get_cmdline_args();arguments.append_array(OS.get_cmdline_user_args())
	if not wanted(world,DisplayServer.get_name(),arguments):return null
	var card := open(world,has_journey)
	if card != null:
		card.launch_card = true
	return card

static func open(world: Node, has_journey: bool) -> Node:
	shown=true
	var card:=new();card.setup(world,has_journey);world.add_child(card)
	card.hold()
	return card

func setup(world: Node, has_journey: bool) -> void:
	level=world;has_journey_state=has_journey;name="TitleCard";layer=60;process_mode=Node.PROCESS_MODE_ALWAYS
	var shade:=ColorRect.new();shade.name="Shade"
	shade.color = SHADE_VEIL if _has_live_sanctuary_canvas(world) else SHADE_SOLID
	shade.set_anchors_preset(Control.PRESET_FULL_RECT);shade.mouse_filter=Control.MOUSE_FILTER_STOP;add_child(shade)
	theater_backdrop = TitleTheaterBackdrop.new()
	theater_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(theater_backdrop)
	var centre:=CenterContainer.new();centre.set_anchors_preset(Control.PRESET_FULL_RECT);add_child(centre)
	# Same frame and typeface as the in-game pages.
	var shell: Variant=world.get("ui_shell")
	if shell is Control and is_instance_valid(shell) and shell.theme!=null:centre.theme=shell.theme
	var column:=VBoxContainer.new();column.add_theme_constant_override("separation",10);centre.add_child(column)
	crest_emblem = TitleCrestEmblem.new()
	column.add_child(crest_emblem)
	var heading:=Label.new();heading.name="Heading";heading.text="绯线巡礼";heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size",TYPE.BANNER)
	heading.add_theme_color_override("font_color", HEADING_IVORY)
	heading.add_theme_color_override("font_outline_color", HEADING_OUTLINE)
	heading.add_theme_constant_override("outline_size", 3)
	column.add_child(heading)
	divider_rule = TitleDividerRule.new()
	column.add_child(divider_rule)
	var initial_error_val: Variant=world.get("world_initial_error")
	var initial_error:=String(initial_error_val).strip_edges() if initial_error_val!=null else ""
	if not initial_error.is_empty():
		column.add_theme_constant_override("separation",8)
		warning_panel=PanelContainer.new();warning_panel.name="InitialErrorBanner"
		warning_panel.custom_minimum_size=Vector2(560,0)
		var warn_box:=StyleBoxFlat.new()
		warn_box.bg_color=Color(0.22,0.06,0.06,0.96)
		warn_box.border_color=Color(0.86,0.36,0.32,1.0)
		warn_box.set_border_width_all(2)
		warn_box.set_corner_radius_all(4)
		warn_box.content_margin_left=16
		warn_box.content_margin_right=16
		warn_box.content_margin_top=10
		warn_box.content_margin_bottom=10
		warning_panel.add_theme_stylebox_override("panel",warn_box)
		warning_label=Label.new();warning_label.name="InitialErrorLabel"
		warning_label.text=initial_error
		warning_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		warning_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		warning_label.custom_minimum_size=Vector2(520,0)
		warning_label.add_theme_font_size_override("font_size",TYPE.CONTROL)
		var warn_color: Variant = shell.get("IVORY") if shell is Control and is_instance_valid(shell) else null
		warning_label.add_theme_color_override("font_color", warn_color if warn_color is Color else WARNING_IVORY)
		warning_panel.add_child(warning_label)
		column.add_child(warning_panel)
	focus_cursor = TitleFocusCursor.new()
	focus_cursor.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(focus_cursor)
	for entry in [["continue","继续旅途" if has_journey else "开始旅途"],["new","新旅途"],["rush","首领连战"],["achievements","成就"],["quit","退出"]]:
		# A first launch has nothing to replace.
		if entry[0]=="new" and not has_journey:continue
		if entry[0]=="rush" and not preload("res://scripts/boss_rush.gd").available():continue
		var action:=String(entry[0])
		var button:=Button.new();button.text=entry[1];button.custom_minimum_size=Vector2(280,44)
		button.add_theme_font_size_override("font_size",TYPE.TITLE)
		button.set_meta("title_cursor_action", action)
		button.pressed.connect(func():choose(action))
		button.focus_entered.connect(_on_menu_button_focused.bind(action, button))
		column.add_child(button);buttons[action]=button
	if world.has_method("get_save_slots"):
		var slots_heading:=Label.new();slots_heading.text="存档槽"
		slots_heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		slots_heading.add_theme_font_size_override("font_size",TYPE.CAPTION)
		column.add_child(slots_heading)
		var slots_row:=HBoxContainer.new();slots_row.alignment=BoxContainer.ALIGNMENT_CENTER
		slots_row.add_theme_constant_override("separation",10);column.add_child(slots_row)
		var active_slot:=int(world.get("world_slot")) if world.get("world_slot")!=null else 1
		for row_val in world.call("get_save_slots"):
			var row: Dictionary=row_val
			var slot_idx:=int(row.get("slot",1))
			var summary:=_slot_summary(row,slot_idx==active_slot)
			var slot_btn:=Button.new();slot_btn.text=summary;slot_btn.custom_minimum_size=Vector2(210,56)
			slot_btn.add_theme_font_size_override("font_size",TYPE.CAPTION)
			slot_btn.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
			var slot_action := "slot_%d" % slot_idx
			slot_btn.set_meta("title_cursor_action", slot_action)
			slot_btn.pressed.connect(func():select_slot(slot_idx))
			slot_btn.focus_entered.connect(_on_menu_button_focused.bind(slot_action, slot_btn))
			slots_row.add_child(slot_btn);slot_buttons[slot_idx]=slot_btn
	if shell is Control and is_instance_valid(shell):
		var util_row:=HBoxContainer.new();util_row.alignment=BoxContainer.ALIGNMENT_CENTER
		util_row.add_theme_constant_override("separation",10);column.add_child(util_row)
		for util in [["settings","设置"],["language",_language_button_label()],["credits","来源与许可"]]:
			var uid:=String(util[0])
			var ubtn:=Button.new();ubtn.text=String(util[1]);ubtn.custom_minimum_size=Vector2(132,34)
			ubtn.add_theme_font_size_override("font_size",TYPE.CONTROL)
			if uid == "language":
				ubtn.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			ubtn.set_meta("title_cursor_action", uid)
			ubtn.pressed.connect(func():_choose_utility(uid))
			ubtn.focus_entered.connect(_on_menu_button_focused.bind(uid, ubtn))
			util_row.add_child(ubtn);utility_buttons[uid]=ubtn
		language_cue_label = Label.new()
		language_cue_label.name = "LanguageCue"
		language_cue_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		language_cue_label.text = "English UI available — select English (EN)"
		language_cue_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		language_cue_label.add_theme_font_size_override("font_size", TYPE.CAPTION)
		var cue_color: Variant = shell.get("GOLD")
		if cue_color is Color:
			language_cue_label.add_theme_color_override("font_color", cue_color)
		column.add_child(language_cue_label)
		_refresh_language_cue()
	if buttons.has("continue") and is_instance_valid(focus_cursor):
		focus_cursor.set_target("continue", buttons["continue"])
	buttons["continue"].call_deferred("grab_focus")

func _on_menu_button_focused(action: String, button: Control) -> void:
	if is_instance_valid(focus_cursor) and is_instance_valid(button):
		focus_cursor.set_target(action, button)

func _slot_summary(row: Dictionary, is_current: bool) -> String:
	var slot_idx:=int(row.get("slot",1))
	var prefix:="▶ 槽位 %d" % slot_idx if is_current else "槽位 %d" % slot_idx
	if not bool(row.get("exists",false)):
		return prefix + "\n尚无记录"
	if not bool(row.get("valid",false)):
		return prefix + "\n记录需恢复"
	var region_id:=String(row.get("region_id",row.get("current_region","")))
	var region:="旧旅途区域"
	if ResourceLoader.exists("res://scripts/save_inspector.gd", "Script"):
		var inspector_script: Variant=load("res://scripts/save_inspector.gd")
		if inspector_script!=null:
			region=String(inspector_script.REGION_NAMES.get(region_id,"旧旅途区域"))
	var pct:=int(row.get("completion",0))
	var secs:=int(row.get("play_seconds",0))
	if secs<=0 and not String(row.get("path","")).is_empty():
		secs=PROGRESS.recorded(String(row.get("path","")))
	return "%s\n%s · %d%% · %s" % [prefix,region,pct,PROGRESS.clock_text(secs)]

func _game_language_settings() -> Node:
	var tree: SceneTree = get_tree() if is_inside_tree() else (Engine.get_main_loop() as SceneTree)
	return tree.root.get_node_or_null("GameLanguageSettings") if tree != null and tree.root != null else null

static func _is_non_chinese_locale(code: String) -> bool:
	var clean := code.strip_edges().to_lower()
	return not clean.is_empty() and not clean.begins_with("zh")

func _system_locale() -> String:
	return locale_override if not locale_override.is_empty() else OS.get_locale()

func _language_preferences() -> Variant:
	var startup := _game_language_settings()
	var prefs: Variant = startup.preferences if startup != null else null
	if prefs == null and ResourceLoader.exists("res://scripts/display_dialog.gd", "Script"):
		var display_script: Variant = load("res://scripts/display_dialog.gd")
		if display_script != null:
			prefs = display_script.language
	return prefs

func _has_saved_language_choice() -> bool:
	var prefs: Variant = _language_preferences()
	if prefs != null and prefs.get("store") != null:
		var store_path := String(prefs.store.get("path"))
		if not store_path.is_empty():
			return FileAccess.file_exists(store_path)
	if ResourceLoader.exists("res://scripts/journey_desk_store.gd", "Script"):
		var store_script: Variant = load("res://scripts/journey_desk_store.gd")
		if store_script != null:
			var store: RefCounted = store_script.new()
			store.configure("language", "installation")
			return FileAccess.file_exists(store.path)
	return false

func _needs_language_cue() -> bool:
	var prefs: Variant = _language_preferences()
	if prefs != null and String(prefs.locale) == "en":
		return false
	if _has_saved_language_choice():
		return false
	return _is_non_chinese_locale(_system_locale())

func _language_button_label() -> String:
	var prefs: Variant = _language_preferences()
	if prefs != null and String(prefs.locale) == "en":
		return "Language: EN"
	if _needs_language_cue():
		return "English (EN)"
	return "语言：中文 / EN"

func _refresh_language_cue() -> void:
	var cue := _needs_language_cue()
	if is_instance_valid(language_cue_label):
		language_cue_label.visible = cue
	if utility_buttons.has("language") and is_instance_valid(utility_buttons["language"]):
		var btn: Button = utility_buttons["language"]
		btn.text = _language_button_label()
		if cue:
			var style := StyleBoxFlat.new()
			style.bg_color = Color("262217")
			style.border_color = Color("e9c276")
			style.set_border_width_all(2)
			style.set_corner_radius_all(4)
			style.set_content_margin_all(6)
			btn.add_theme_stylebox_override("normal", style)
			var hover := style.duplicate() as StyleBoxFlat
			hover.bg_color = Color("362d1e")
			btn.add_theme_stylebox_override("hover", hover)
			btn.tooltip_text = "Switch interface language to English"
		else:
			btn.remove_theme_stylebox_override("normal")
			btn.remove_theme_stylebox_override("hover")
			btn.tooltip_text = ""

func _choose_utility(action: String) -> void:
	if is_queued_for_deletion():return
	if action=="language":
		var prefs: Variant = _language_preferences()
		if prefs == null and ResourceLoader.exists("res://scripts/ui_language.gd", "Script"):
			var lang_script: Variant = load("res://scripts/ui_language.gd")
			if lang_script != null:
				prefs = lang_script.new()
				prefs.initialize()
		if prefs == null:
			return
		var next_locale := "en" if String(prefs.locale) != "en" else "zh_CN"
		prefs.choose(next_locale)
		_refresh_language_cue()
		return
	if action=="settings":
		var target_level := level
		var had_journey := has_journey_state
		var was_launch := launch_card
		var opens_settings := is_instance_valid(target_level) and target_level.has_method("_toggle_audio_settings")
		release(opens_settings)
		if opens_settings:
			target_level._toggle_audio_settings()
			_sync_shell_overlay_state(target_level.get("ui_shell"))
			arm_settings_return(target_level, "title", had_journey, was_launch, "settings")
		chosen.emit("settings");queue_free()
		return
	if action=="credits":
		var target_level := level
		var had_journey := has_journey_state
		var was_launch := launch_card
		var opens_settings := is_instance_valid(target_level) and target_level.has_method("_toggle_audio_settings")
		release(opens_settings)
		if opens_settings:
			target_level._toggle_audio_settings()
			_sync_shell_overlay_state(target_level.get("ui_shell"))
			var watcher := arm_settings_return(target_level, "title", had_journey, was_launch, "credits")
			var shell: Variant = target_level.get("ui_shell")
			if shell is Control and is_instance_valid(shell):
				var desk: Node = (shell as Control).get_node_or_null("CreditsReader")
				if desk != null and desk.has_method("open"):
					if watcher != null:
						watcher.watch_credits(desk)
					else:
						desk.call_deferred("open")
		chosen.emit("credits");queue_free()

func select_slot(slot_idx: int) -> void:
	if is_queued_for_deletion():return
	var active_slot:=int(level.get("world_slot")) if is_instance_valid(level) and level.get("world_slot")!=null else 1
	if slot_idx == active_slot:
		choose("continue");return
	release()
	if is_instance_valid(level) and level.has_method("select_save_slot"):
		var skip_save: bool = launch_card or level.get("world_save_blocked") == true
		var switched := false
		if skip_save:
			switched = bool(level.call("select_save_slot", slot_idx, true))
		else:
			switched = bool(level.select_save_slot(slot_idx))
		if not switched:
			# Target slot damaged or blocked; open Settings so player sees recovery UI.
			if level.has_method("_toggle_audio_settings"):
				_suppress_gameplay_hud(level.get("ui_shell"))
				level._toggle_audio_settings()
				_sync_shell_overlay_state(level.get("ui_shell"))
	chosen.emit("slot_%d" % slot_idx);queue_free()

## The world waits behind the card: enemies cannot reach a player who has not
## pressed anything yet. Music keeps playing.
func hold() -> void:
	if holding_pause:return
	if is_instance_valid(level):
		# Keep the world backdrop, not the gameplay bars and entry toast.
		# Restore the exact HUD state before opening any title utility.
		var shell := level.get("ui_shell") as Control
		if is_instance_valid(shell):
			held_hud = shell
			kept_hud_visible = shell.visible
			shell.hide()
		var director: Variant=level.get("audio_director")
		if director is Node and is_instance_valid(director):
			kept_audio_mode=director.process_mode;director.process_mode=Node.PROCESS_MODE_ALWAYS
		var bgm: Variant=level.get("bgm_player")
		if bgm is Node and is_instance_valid(bgm):
			kept_bgm_mode=bgm.process_mode;bgm.process_mode=Node.PROCESS_MODE_ALWAYS
	holding_pause=true
	if get_tree()!=null:
		get_tree().paused=true

func _suppress_gameplay_hud(shell: Variant) -> void:
	if not (shell is Control and is_instance_valid(shell)):
		return
	var shell_ctrl := shell as Control
	for prop in ["hud_card", "location_rule", "location", "currency", "currency_emblem", "mechanism_status", "tutorial_hint", "healing_status", "healing_bar", "boss_name", "boss_bar"]:
		var item: Variant = shell_ctrl.get(prop)
		if item is CanvasItem and is_instance_valid(item):
			(item as CanvasItem).visible = false
	for list_prop in ["tactical_cards", "quick_actions"]:
		var items: Variant = shell_ctrl.get(list_prop)
		if items is Array:
			for entry in items:
				if entry is CanvasItem and is_instance_valid(entry):
					(entry as CanvasItem).visible = false
	var modal_shade: Variant = shell_ctrl.get("modal_shade")
	if modal_shade is CanvasItem and is_instance_valid(modal_shade):
		(modal_shade as CanvasItem).visible = true
	for child_name in ["hud_card", "HudCard"]:
		var child := shell_ctrl.get_node_or_null(child_name)
		if child is CanvasItem and is_instance_valid(child):
			(child as CanvasItem).visible = false

func _sync_shell_overlay_state(shell: Variant) -> void:
	if not (shell is Control and is_instance_valid(shell)):
		return
	if shell.has_method("_sync_overlay_visibility_and_focus") and shell.get("construction_complete") == true and is_instance_valid(shell.get("level")):
		shell.call("_sync_overlay_visibility_and_focus", 0.0)
	if is_instance_valid(level):
		var overlay: Variant = level.get("active_overlay")
		if overlay != null and not String(overlay).is_empty():
			_suppress_gameplay_hud(shell)

func release(suppress_gameplay_hud: bool = false) -> void:
	if not holding_pause:return
	holding_pause=false
	if is_instance_valid(held_hud):
		if suppress_gameplay_hud:
			_suppress_gameplay_hud(held_hud)
		held_hud.visible = kept_hud_visible
	held_hud = null
	if get_tree()!=null:
		get_tree().paused=false
	if is_instance_valid(level):
		level.set_meta("pause_resume_physics_frame", Engine.get_physics_frames())
		var director: Variant=level.get("audio_director")
		if director is Node and is_instance_valid(director):director.process_mode=kept_audio_mode
		var bgm: Variant=level.get("bgm_player")
		if bgm is Node and is_instance_valid(bgm):bgm.process_mode=kept_bgm_mode
	for action_name in ["jump", "dash"]:
		if InputMap.has_action(action_name):
			Input.action_release(action_name)

func _exit_tree() -> void:
	if holding_pause:
		release()

func choose(action: String) -> void:
	if is_queued_for_deletion():return
	if action=="quit":
		chosen.emit(action)
		var tree:=get_tree()
		if tree!=null:
			var owner:=tree.root.get_node_or_null(NodePath(CLOSE_OWNER_NAME))
			if owner!=null:
				if owner.has_method("request_close"):
					owner.call("request_close", true)
				else:
					tree.root.close_requested.emit()
			else:
				tree.quit()
		return
	if action=="achievements":
		show_achievements();return
	if action=="new":
		# Same confirmation and backup as F9; cancelling returns to the journey.
		var dialog: Variant=level.get("new_journey_dialog") if is_instance_valid(level) else null
		var opens_dialog := dialog is ConfirmationDialog and is_instance_valid(dialog)
		if opens_dialog:
			level.set("active_overlay","new_journey")
		release(opens_dialog)
		if opens_dialog:
			dialog.popup_centered()
			if level.has_method("_sync_ui_input_lock"):level.call("_sync_ui_input_lock")
			_sync_shell_overlay_state(level.get("ui_shell"))
		chosen.emit(action);queue_free()
		return
	release()
	if action=="rush":
		chosen.emit(action);queue_free()
		preload("res://scripts/boss_rush.gd").new().begin(level)
		return
	chosen.emit(action);queue_free()

## Earned and unearned alike; the world stays held behind the card.
func show_achievements() -> void:
	var window:=get_node_or_null("Achievements") as AcceptDialog
	if window==null:
		window=AcceptDialog.new();window.name="Achievements";window.title="成就";window.min_size=Vector2i(460,420)
		window.process_mode=Node.PROCESS_MODE_ALWAYS
		var shell: Variant=level.get("ui_shell") if is_instance_valid(level) else null
		if shell is Control and is_instance_valid(shell) and shell.theme!=null:
			window.theme=shell.theme
		add_child(window)
		var column:=VBoxContainer.new();window.add_child(column)
		preload("res://scripts/achievements.gd").add_browser(column)
		if ResourceLoader.exists("res://scripts/settings_dialog_layout.gd", "Script"):
			var layout_script: Variant=load("res://scripts/settings_dialog_layout.gd")
			if layout_script!=null:
				layout_script.install(window,column,Vector2i(460,420))
		window.visibility_changed.connect(func():
			if not window.visible and buttons.has("achievements"):buttons["achievements"].grab_focus())
	var list:=window.find_child("List",true,false) as ItemList
	preload("res://scripts/achievements.gd").fill(list)
	window.popup_centered();list.grab_focus()
