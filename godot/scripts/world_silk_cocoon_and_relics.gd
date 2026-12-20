extends RefCounted
## Silksong-grade custom-drawn world craft for:
## 1) Suspended Crimson-Gold Silk Cocoon ("归途结" / DeathRecoveryKnot) and
##    unraveling recovery burst halo (DeathCacheRecoveryHalo).
## 2) Three-tier Collectible Reliquary & Weaver Pedestals behind Collectible
##    Sprite2D icons (Tier A: Weaver Loom Altar, Tier B: 45-deg Filigree Cage,
##    Tier C: Carved Biome Stone/Iron Pedestal).
## Zero colliders, zero GPU/CPU particle nodes, zero per-frame allocations.

const DECORATIVE_MOTION := preload("res://scripts/decorative_motion.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const RELIC_ART := preload("res://scripts/world_relic_wayfinding_art.gd")

const VIEWPORT_CULL_MARGIN := 200.0
const HOVER_AMPLITUDE := 2.5
const RECOVERY_HALO_REDUCED_MAX_ALPHA := 0.36
const RECOVERY_HALO_NORMAL_MAX_ALPHA := 0.94
const RECOVERY_HALO_STRANDS := 8
const RECOVERY_HALO_DROPLETS := 10
const COCOON_MOTE_COUNT := 5
const COCOON_CENTER_Y := -34.0

const TIER_ABILITY := "ability"
const TIER_CAPACITY := "capacity"
const TIER_RELIC := "relic"

const CORE_ABILITIES := {
	"thread_dash": true,
	"silk_wall_grip": true,
	"echo_hook": true,
	"double_thread_jump": true,
	"bell_guard": true,
	"thorn_downstrike": true,
	"lantern_phase": true,
	"crown_resonance": true,
}

const PAL_INK := Color(0.022, 0.020, 0.032, 0.96)
const PAL_SHADOW := Color(0.020, 0.016, 0.028, 0.44)
const PAL_CRIMSON_DARK := Color(0.36, 0.07, 0.13, 0.96)
const PAL_CRIMSON_SILK := Color(0.84, 0.18, 0.27, 0.95)
const PAL_CRIMSON_HI := Color(0.97, 0.44, 0.48, 0.92)
const PAL_GOLD_ANTIQUE := Color(0.76, 0.58, 0.26, 0.94)
const PAL_GOLD_BRIGHT := Color(0.96, 0.80, 0.38, 0.96)
const PAL_AMBER_CORE := Color(0.95, 0.66, 0.24, 0.92)
const PAL_IVORY := Color(1.0, 0.96, 0.88, 0.96)
const PAL_SILK_HUSK := Color(0.24, 0.17, 0.22, 0.96)
const PAL_SILK_MID := Color(0.74, 0.64, 0.54, 0.95)
const PAL_SILK_LIGHT := Color(0.92, 0.86, 0.76, 0.95)
const PAL_BRONZE_DARK := Color(0.18, 0.13, 0.11, 0.96)
const PAL_BRONZE_MID := Color(0.45, 0.32, 0.20, 0.96)
const PAL_BRONZE_HI := Color(0.82, 0.65, 0.38, 0.94)
const PAL_SILVER_DARK := Color(0.24, 0.27, 0.33, 0.94)
const PAL_SILVER_COLD := Color(0.68, 0.74, 0.82, 0.92)
const PAL_SILVER_HI := Color(0.91, 0.94, 0.98, 0.95)

const BIOME_RELIC_PALETTES := {
	"moss_cavern": {
		"stone": Color(0.14, 0.20, 0.17, 0.96),
		"stone_hi": Color(0.33, 0.44, 0.34, 0.92),
		"trim": Color(0.64, 0.56, 0.32, 0.90),
		"glint": Color(0.84, 0.90, 0.62, 0.88),
		"accent": Color(0.27, 0.48, 0.31, 0.94),
	},
	"rain_foundry": {
		"stone": Color(0.13, 0.16, 0.20, 0.96),
		"stone_hi": Color(0.28, 0.36, 0.43, 0.92),
		"trim": Color(0.72, 0.47, 0.28, 0.92),
		"glint": Color(0.66, 0.86, 0.92, 0.86),
		"accent": Color(0.35, 0.57, 0.58, 0.92),
	},
	"salt_archive": {
		"stone": Color(0.26, 0.24, 0.27, 0.96),
		"stone_hi": Color(0.60, 0.57, 0.51, 0.92),
		"trim": Color(0.80, 0.68, 0.42, 0.92),
		"glint": Color(0.96, 0.91, 0.76, 0.90),
		"accent": Color(0.78, 0.24, 0.29, 0.92),
	},
	"string_greenhouse": {
		"stone": Color(0.17, 0.21, 0.15, 0.96),
		"stone_hi": Color(0.39, 0.45, 0.30, 0.92),
		"trim": Color(0.80, 0.68, 0.36, 0.92),
		"glint": Color(0.93, 0.86, 0.52, 0.88),
		"accent": Color(0.49, 0.68, 0.38, 0.92),
	},
	"obsidian_pilgrim": {
		"stone": Color(0.14, 0.11, 0.17, 0.96),
		"stone_hi": Color(0.32, 0.25, 0.37, 0.92),
		"trim": Color(0.76, 0.44, 0.30, 0.92),
		"glint": Color(0.95, 0.64, 0.38, 0.90),
		"accent": Color(0.84, 0.31, 0.26, 0.92),
	},
	"silent_crown": {
		"stone": Color(0.15, 0.14, 0.21, 0.96),
		"stone_hi": Color(0.46, 0.44, 0.54, 0.92),
		"trim": Color(0.78, 0.76, 0.84, 0.92),
		"glint": Color(0.94, 0.84, 0.88, 0.90),
		"accent": Color(0.82, 0.24, 0.36, 0.92),
	},
}


class CraftHelpers:
	static func canonical_theme(theme_value: String) -> String:
		var low := theme_value.to_lower()
		if low.contains("rain") or low.contains("foundry") or low.contains("ch02"):
			return "rain_foundry"
		if low.contains("salt") or low.contains("archive") or low.contains("ch03"):
			return "salt_archive"
		if low.contains("greenhouse") or low.contains("string") or low.contains("ch04"):
			return "string_greenhouse"
		if low.contains("obsidian") or low.contains("pilgrim") or low.contains("ch05"):
			return "obsidian_pilgrim"
		if low.contains("crown") or low.contains("ch06"):
			return "silent_crown"
		return "moss_cavern"

	static func classify_tier(collectible_kind: String, item_id: String) -> String:
		var kind_low := collectible_kind.to_lower()
		var item_low := item_id.to_lower()
		if kind_low == "ability" or CORE_ABILITIES.has(item_low) or item_low.contains("_ability_") or item_low.begins_with("relic_skill_"):
			return TIER_ABILITY
		if kind_low in ["capacity", "capacity_shard", "vessel"] or item_low == "heart_knot" or item_low.begins_with("heart_knot_") or item_low.contains("spindle") or item_low.contains("capacity_fragment") or item_low.contains("vessel"):
			return TIER_CAPACITY
		return TIER_RELIC

	static func is_in_viewport(node: Node2D, local_rect: Rect2, margin: float = VIEWPORT_CULL_MARGIN) -> bool:
		if not is_instance_valid(node) or node.is_queued_for_deletion() or not node.is_inside_tree() or not node.is_visible_in_tree():
			return false
		var viewport := node.get_viewport_rect().grow(margin)
		var canvas := node.get_global_transform_with_canvas()
		if not canvas.is_finite():
			return false
		if local_rect.has_area():
			return viewport.intersects(canvas * local_rect)
		return viewport.has_point(canvas.origin)

	static func host_is_frozen(node: Node2D) -> bool:
		if not is_instance_valid(node) or node.is_queued_for_deletion() or not node.is_inside_tree():
			return true
		var host := LEVEL_HOST.of(node)
		if not is_instance_valid(host) or host.is_queued_for_deletion():
			return false
		if &"world_loading" in host and host.get(&"world_loading") == true:
			return true
		if &"chapter_transitioning" in host and host.get(&"chapter_transitioning") == true:
			return true
		if &"active_overlay" in host:
			var overlay: Variant = host.get(&"active_overlay")
			if overlay is String and not (overlay as String).is_empty():
				return true
		if &"player" in host:
			var p: Variant = host.get(&"player")
			if is_instance_valid(p):
				if &"hp" in p:
					var hp_val: Variant = p.get(&"hp")
					if (hp_val is int or hp_val is float) and float(hp_val) <= 0.0:
						return true
				if &"ui_input_locked" in p and bool(p.get(&"ui_input_locked")):
					return true
		return false

	static func host_reduced_flash(node: Node2D, fallback: bool = false) -> bool:
		if not is_instance_valid(node) or not node.is_inside_tree():
			return fallback
		var host := LEVEL_HOST.of(node)
		if not is_instance_valid(host) or not (&"player" in host):
			return fallback
		var p: Variant = host.get(&"player")
		if is_instance_valid(p) and p is Object:
			var acc: Variant = (p as Object).get_meta("accessibility", {})
			if acc is Dictionary:
				return not bool((acc as Dictionary).get("flash_enabled", true))
		return fallback


static func canonical_theme(theme_value: String) -> String:
	return CraftHelpers.canonical_theme(theme_value)


static func classify_tier(collectible_kind: String, item_id: String) -> String:
	return CraftHelpers.classify_tier(collectible_kind, item_id)


static func attach_silk_cocoon(area: Area2D, currency_amount: int, reduced_flash: bool = false) -> SilkCocoonVisual:
	var visual := SilkCocoonVisual.new()
	visual.name = "SilkCocoonVisual"
	visual.z_index = 9
	visual.configure(currency_amount, reduced_flash)
	area.add_child(visual)
	return visual


static func attach_reliquary_visual(area: Area2D, sprite: Sprite2D, collectible_kind: String, item_id: String, theme_id: String) -> CollectibleReliquaryVisual:
	var visual := CollectibleReliquaryVisual.new()
	visual.name = "CollectibleReliquaryVisual"
	visual.z_index = -1
	visual.configure(collectible_kind, item_id, theme_id, sprite)
	area.add_child(visual)
	return visual


static func draw_recovery_halo(
	canvas: CanvasItem,
	age: float,
	duration: float,
	reduced_flash: bool,
	strand_buf: PackedVector2Array,
	gold_col: Color = PAL_GOLD_BRIGHT,
	crimson_col: Color = PAL_CRIMSON_SILK,
	ivory_col: Color = PAL_IVORY
) -> float:
	if canvas == null or not is_instance_valid(canvas):
		return 0.0
	var t := clampf(age / maxf(duration, 0.001), 0.0, 1.0)
	var ease_out := 1.0 - pow(1.0 - t, 3.0)
	var fade_in := clampf(t / 0.14, 0.0, 1.0)
	var fade_out := 1.0 - clampf((t - 0.42) / 0.58, 0.0, 1.0)
	var cap := RECOVERY_HALO_REDUCED_MAX_ALPHA if reduced_flash else RECOVERY_HALO_NORMAL_MAX_ALPHA
	var alpha := minf(fade_in * fade_out * cap, cap)
	if alpha <= 0.005:
		return 0.0

	var center := Vector2(0.0, COCOON_CENTER_Y)
	var unravel_scale := lerpf(0.54, 0.72, ease_out)
	var art_tint := Color(1.0, 0.98, 0.94, alpha)
	RELIC_ART.draw_anchored(canvas, "A-052", 3, center, Vector2(unravel_scale, unravel_scale), art_tint, true)

	var outer_radius := lerpf(50.0, 14.0, ease_out)
	var inner_radius := lerpf(15.0, 38.0, ease_out)
	canvas.draw_arc(center, outer_radius, 0.0, TAU, 32, Color(crimson_col.r, crimson_col.g, crimson_col.b, alpha * 0.88), 1.9 if reduced_flash else 2.8)
	canvas.draw_arc(center, inner_radius, 0.0, TAU, 32, Color(gold_col.r, gold_col.g, gold_col.b, alpha * 0.94), 1.7 if reduced_flash else 2.4)

	# 8 radiating unraveling silk strands curling outward from the broken cocoon.
	var buf := strand_buf
	if buf.size() != 5:
		buf.resize(5)
	var strand_inner := lerpf(8.0, 22.0, ease_out)
	var strand_outer := lerpf(24.0, 62.0, ease_out)
	var curl_amp := lerpf(6.5, 11.0, ease_out)
	for s_idx in RECOVERY_HALO_STRANDS:
		var base_angle := TAU * float(s_idx) / float(RECOVERY_HALO_STRANDS) + ease_out * 0.52
		var dir := Vector2(cos(base_angle), sin(base_angle))
		var perp := Vector2(-dir.y, dir.x)
		var dir_sign := 1.0 if s_idx % 2 == 0 else -1.0
		for seg in 5:
			var u := float(seg) / 4.0
			var dist := lerpf(strand_inner, strand_outer, u)
			var wave := sin(u * PI * 1.45 + t * 5.2 + float(s_idx)) * curl_amp * u * dir_sign
			buf[seg] = center + dir * dist + perp * wave
		var strand_col := gold_col if s_idx % 2 == 0 else crimson_col
		canvas.draw_polyline(buf, Color(strand_col.r, strand_col.g, strand_col.b, alpha * 0.86), 1.5 if reduced_flash else 2.2)

	# 10 golden resin droplets bursting outward with gentle buoyant lift.
	for d_idx in RECOVERY_HALO_DROPLETS:
		var angle := TAU * float(d_idx) / float(RECOVERY_HALO_DROPLETS) + 0.19
		var reach := 42.0 + float(d_idx % 3) * 9.0
		var dist := lerpf(9.0, reach, ease_out)
		var lift := -10.0 * ease_out + 7.0 * t * t
		var pos := center + Vector2(cos(angle) * dist, sin(angle) * dist * 0.82 + lift)
		var drop_r := lerpf(3.1, 1.05, t)
		var drop_col := gold_col if d_idx % 3 != 0 else PAL_AMBER_CORE
		canvas.draw_circle(pos, drop_r, Color(drop_col.r, drop_col.g, drop_col.b, alpha * 0.92))
		if not reduced_flash and drop_r > 1.5:
			canvas.draw_circle(pos + Vector2(-0.5, -0.5), drop_r * 0.42, Color(ivory_col.r, ivory_col.g, ivory_col.b, alpha * 0.82))

	if not reduced_flash and t < 0.36:
		var core_t := t / 0.36
		canvas.draw_circle(center, lerpf(11.5, 2.5, core_t), Color(ivory_col.r, ivory_col.g, ivory_col.b, alpha * (1.0 - core_t) * 0.68))

	return alpha


class SilkCocoonVisual extends Node2D:
	const LOCAL_BOUNDS := Rect2(-72.0, -118.0, 144.0, 128.0)
	const MOORING_XS := [-28.0, -13.0, 13.0, 28.0]
	const BAND_STARTS := [
		Vector2(-9.5, -10.5),
		Vector2(-12.2, -2.0),
		Vector2(-9.8, 7.5),
		Vector2(9.5, -10.5),
		Vector2(12.2, -2.0),
		Vector2(9.8, 7.5),
	]
	const BAND_ENDS := [
		Vector2(10.8, -2.5),
		Vector2(10.0, 7.5),
		Vector2(6.0, 15.0),
		Vector2(-10.8, -2.5),
		Vector2(-10.0, 7.5),
		Vector2(-6.0, 15.0),
	]

	var currency_amount := 1
	var currency_intensity := 0.5
	var reduced_flash := false
	var elapsed := 0.0
	var sway_x := 0.0
	var bob_y := 0.0
	var breath := 0.5
	var in_viewport := true
	var mote_count := COCOON_MOTE_COUNT
	var motion := DECORATIVE_MOTION.new()
	var _was_rest := false

	var _outer_shell := PackedVector2Array()
	var _inner_shell := PackedVector2Array()
	var _core_slit := PackedVector2Array()
	var _strand_pts := PackedVector2Array()
	var _mote_trail := PackedVector2Array()

	func _init() -> void:
		_outer_shell.resize(12)
		_inner_shell.resize(8)
		_core_slit.resize(6)
		_strand_pts.resize(4)
		_mote_trail.resize(3)

	func _ready() -> void:
		queue_redraw()

	func configure(amount: int, reduced_flash_enabled: bool = false) -> void:
		currency_amount = maxi(amount, 1)
		currency_intensity = clampf(log(float(currency_amount) + 1.0) / log(250.0), 0.25, 1.0)
		reduced_flash = reduced_flash_enabled
		sway_x = 0.0
		bob_y = 0.0
		breath = 0.5
		_was_rest = not DECORATIVE_MOTION.enabled
		queue_redraw()

	func _process(delta: float) -> void:
		var visible_now := CraftHelpers.is_in_viewport(self, LOCAL_BOUNDS, VIEWPORT_CULL_MARGIN)
		var vis_changed := visible_now != in_viewport
		in_viewport = visible_now
		reduced_flash = CraftHelpers.host_reduced_flash(self, reduced_flash)

		if not DECORATIVE_MOTION.enabled:
			var needs_reset := (not _was_rest) or vis_changed or not is_zero_approx(sway_x) or not is_zero_approx(bob_y) or not is_equal_approx(breath, 0.5)
			sway_x = 0.0
			bob_y = 0.0
			breath = 0.5
			_was_rest = true
			if needs_reset and visible_now:
				queue_redraw()
			return

		_was_rest = false
		if not visible_now:
			return
		if vis_changed:
			queue_redraw()
		if CraftHelpers.host_is_frozen(self):
			return
		if not motion.step(self, delta):
			return

		elapsed = motion.elapsed
		sway_x = sin(elapsed * 1.45) * 2.2
		bob_y = sin(elapsed * 2.15 + 0.6) * 2.8
		breath = 0.5 + 0.5 * sin(elapsed * 2.4)
		queue_redraw()

	func current_art_frame() -> int:
		if not DECORATIVE_MOTION.enabled:
			return 1 if currency_intensity >= 0.68 else 0
		if breath < 0.33:
			return 0
		if breath < 0.67:
			return 1
		return 2

	func _draw_catenary_strand(p0: Vector2, p1: Vector2, sag: float, col: Color, width: float, draw_ink_backing: bool = true) -> void:
		for i in 4:
			var u := float(i) / 3.0
			var pt := p0.lerp(p1, u)
			pt.y += sin(u * PI) * sag
			_strand_pts[i] = pt
		if draw_ink_backing:
			draw_polyline(_strand_pts, Color(PAL_INK.r, PAL_INK.g, PAL_INK.b, col.a * 0.72), width + 1.5)
		draw_polyline(_strand_pts, col, width)

	func _draw_mote(center: Vector2, index: int, front_pass: bool, rf_scale: float) -> void:
		var phase := float(index) * (TAU / float(COCOON_MOTE_COUNT)) + 0.42
		var speed := 1.02 + float(index % 3) * 0.22
		var motion_time := elapsed if DECORATIVE_MOTION.enabled else 0.0
		var angle := phase + motion_time * speed
		var depth := sin(angle)
		if front_pass and depth < 0.0:
			return
		if (not front_pass) and depth >= 0.0:
			return

		var rx := 23.0 + float(index % 3) * 4.5
		var ry := 9.0 + float(index % 2) * 3.2
		var tilt := -0.22 + float(index) * 0.11
		var y_band := -5.0 + float(index - 2) * 3.4
		var pos := center + Vector2(cos(angle) * rx, sin(angle) * ry).rotated(tilt) + Vector2(0.0, y_band)

		# Zero-GC short trailing silk arc behind each orbiting mote.
		for seg in 3:
			var back_a := angle - float(seg) * 0.22
			_mote_trail[seg] = center + Vector2(cos(back_a) * rx, sin(back_a) * ry).rotated(tilt) + Vector2(0.0, y_band)

		var depth_alpha := (0.52 + 0.44 * depth) if front_pass else (0.36 + 0.16 * (1.0 + depth))
		var alpha := clampf(depth_alpha * (0.72 + 0.28 * currency_intensity) * rf_scale, 0.08, 0.94)
		var trail_col := PAL_GOLD_ANTIQUE if index % 2 == 0 else PAL_CRIMSON_HI
		draw_polyline(_mote_trail, Color(trail_col.r, trail_col.g, trail_col.b, alpha * 0.48), 1.1)
		var mote_r := (2.35 if front_pass else 1.65) + 0.35 * currency_intensity
		var bead_col := PAL_GOLD_BRIGHT if index % 2 == 0 else PAL_AMBER_CORE
		draw_circle(pos, mote_r, Color(bead_col.r, bead_col.g, bead_col.b, alpha))
		if front_pass and not reduced_flash:
			draw_circle(pos + Vector2(-0.4, -0.4), mote_r * 0.45, Color(PAL_IVORY.r, PAL_IVORY.g, PAL_IVORY.b, alpha * 0.90))

	func _draw_upward_filament(p_start: Vector2, p_end: Vector2, col: Color, rf_scale: float) -> void:
		for seg in 3:
			var u0 := float(seg) / 3.0
			var u1 := float(seg + 1) / 3.0
			var seg_a := (0.72 - 0.22 * float(seg)) * rf_scale
			draw_line(p_start.lerp(p_end, u0), p_start.lerp(p_end, u1), Color(col.r, col.g, col.b, seg_a), 1.35 - 0.25 * float(seg))

	func _draw_procedural_cocoon_body(center: Vector2) -> void:
		# Fallback procedural woven spindle-shaped silk cocoon shell.
		_outer_shell[0] = center + Vector2(0.0, -22.0)
		_outer_shell[1] = center + Vector2(7.0, -16.0)
		_outer_shell[2] = center + Vector2(12.0, -7.0)
		_outer_shell[3] = center + Vector2(13.0, 1.0)
		_outer_shell[4] = center + Vector2(10.5, 10.0)
		_outer_shell[5] = center + Vector2(5.5, 17.5)
		_outer_shell[6] = center + Vector2(0.0, 22.0)
		_outer_shell[7] = center + Vector2(-5.5, 17.5)
		_outer_shell[8] = center + Vector2(-10.5, 10.0)
		_outer_shell[9] = center + Vector2(-13.0, 1.0)
		_outer_shell[10] = center + Vector2(-12.0, -7.0)
		_outer_shell[11] = center + Vector2(-7.0, -16.0)
		draw_colored_polygon(_outer_shell, PAL_SILK_HUSK)

		_inner_shell[0] = center + Vector2(0.0, -18.5)
		_inner_shell[1] = center + Vector2(8.2, -9.5)
		_inner_shell[2] = center + Vector2(9.8, 0.5)
		_inner_shell[3] = center + Vector2(6.5, 12.0)
		_inner_shell[4] = center + Vector2(0.0, 17.5)
		_inner_shell[5] = center + Vector2(-7.5, 11.5)
		_inner_shell[6] = center + Vector2(-10.2, 0.0)
		_inner_shell[7] = center + Vector2(-8.6, -10.0)
		draw_colored_polygon(_inner_shell, PAL_SILK_MID)
		draw_line(center + Vector2(-6.8, -10.0), center + Vector2(-8.0, 4.0), PAL_SILK_LIGHT, 2.0)
		draw_line(center + Vector2(-3.8, -14.5), center + Vector2(-4.8, 9.5), Color(PAL_SILK_LIGHT.r, PAL_SILK_LIGHT.g, PAL_SILK_LIGHT.b, 0.68), 1.3)

		_core_slit[0] = center + Vector2(0.0, -11.5)
		_core_slit[1] = center + Vector2(4.2, -3.5)
		_core_slit[2] = center + Vector2(3.6, 5.5)
		_core_slit[3] = center + Vector2(0.0, 11.5)
		_core_slit[4] = center + Vector2(-3.6, 5.5)
		_core_slit[5] = center + Vector2(-4.2, -3.5)
		var core_a := clampf((0.68 + 0.22 * currency_intensity + 0.10 * breath) * (0.65 if reduced_flash else 1.0), 0.22, 0.98)
		draw_colored_polygon(_core_slit, Color(PAL_AMBER_CORE.r, PAL_AMBER_CORE.g, PAL_AMBER_CORE.b, core_a))
		var heart_r := 2.6 + 1.4 * currency_intensity + 0.6 * breath
		draw_circle(center + Vector2(0.0, -0.5), heart_r, Color(PAL_IVORY.r, PAL_IVORY.g, PAL_IVORY.b, core_a * (0.72 if reduced_flash else 0.94)))

		for b_idx in BAND_STARTS.size():
			var b0: Vector2 = center + (BAND_STARTS[b_idx] as Vector2)
			var b1: Vector2 = center + (BAND_ENDS[b_idx] as Vector2)
			draw_line(b0, b1, PAL_CRIMSON_DARK, 3.0)
			draw_line(b0, b1, PAL_CRIMSON_SILK, 1.7)
			draw_line(b0.lerp(b1, 0.22), b0.lerp(b1, 0.68), PAL_CRIMSON_HI, 0.75)

		for idx in 12:
			draw_line(_outer_shell[idx], _outer_shell[(idx + 1) % 12], PAL_INK, 2.0)

		draw_circle(center + Vector2(0.0, -19.5), 3.4, PAL_INK)
		draw_circle(center + Vector2(0.0, -19.5), 2.3, PAL_GOLD_BRIGHT)
		draw_arc(center + Vector2(0.0, -24.5), 3.0, 0.0, TAU, 12, PAL_GOLD_ANTIQUE, 1.5)
		draw_circle(center + Vector2(0.0, 19.5), 3.4, PAL_INK)
		draw_circle(center + Vector2(0.0, 19.5), 2.3, PAL_GOLD_BRIGHT)
		var tail_sway := sin(elapsed * 2.8) * 2.4 if DECORATIVE_MOTION.enabled else 0.0
		draw_line(center + Vector2(-1.2, 21.0), center + Vector2(-4.0 + tail_sway, 30.0), PAL_CRIMSON_SILK, 1.7)
		draw_line(center + Vector2(1.2, 21.0), center + Vector2(3.5 + tail_sway * 0.85, 29.0), PAL_CRIMSON_HI, 1.3)

	func _draw() -> void:
		if is_inside_tree() and not CraftHelpers.is_in_viewport(self, LOCAL_BOUNDS, VIEWPORT_CULL_MARGIN):
			in_viewport = false
			return
		in_viewport = true

		var center := Vector2(sway_x, COCOON_CENTER_Y + bob_y)
		var rf_scale := 0.45 if reduced_flash else 1.0

		# 1) Ground contact shadow and forged silk mooring eyelets at y = 0.
		draw_set_transform(Vector2(0.0, 1.0), 0.0, Vector2(1.0, 0.26))
		draw_circle(Vector2.ZERO, 28.0, PAL_SHADOW)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		for mx: float in MOORING_XS:
			var anchor_pt := Vector2(mx, 0.0)
			draw_circle(anchor_pt, 2.8, PAL_INK)
			draw_circle(anchor_pt, 1.6, PAL_GOLD_ANTIQUE if absf(mx) < 20.0 else PAL_CRIMSON_SILK)

		# 2) Upward suspension tension filaments rising into the shadows.
		_draw_upward_filament(center + Vector2(-4.5, -16.0), Vector2(-19.0 + sway_x * 0.25, -98.0), PAL_CRIMSON_SILK, rf_scale)
		_draw_upward_filament(center + Vector2(0.0, -21.0), Vector2(sway_x * 0.15, -112.0), PAL_GOLD_BRIGHT, rf_scale)
		_draw_upward_filament(center + Vector2(4.5, -16.0), Vector2(19.0 + sway_x * 0.25, -96.0), PAL_CRIMSON_SILK, rf_scale)

		# 3) Taut diagonal crimson & antique-gold ground anchor silk strands (y = -34 -> y = 0).
		_draw_catenary_strand(center + Vector2(-8.5, 11.0), Vector2(-28.0, 0.0), 1.6, PAL_CRIMSON_SILK, 1.8)
		_draw_catenary_strand(center + Vector2(8.5, 11.0), Vector2(28.0, 0.0), 1.6, PAL_CRIMSON_SILK, 1.8)
		_draw_catenary_strand(center + Vector2(-4.0, 17.5), Vector2(-13.0, 0.0), 1.1, PAL_GOLD_ANTIQUE, 1.45)
		_draw_catenary_strand(center + Vector2(4.0, 17.5), Vector2(13.0, 0.0), 1.1, PAL_GOLD_ANTIQUE, 1.45)
		draw_line(Vector2(-19.5, -10.5), Vector2(19.5, -10.5), Color(PAL_GOLD_BRIGHT.r, PAL_GOLD_BRIGHT.g, PAL_GOLD_BRIGHT.b, 0.34 * rf_scale), 0.9)

		# 4) Back-hemisphere orbiting golden resin/silk motes.
		for idx in COCOON_MOTE_COUNT:
			_draw_mote(center, idx, false, rf_scale)

		# 5) Breathing warm amber-resin inner core halo (scaled subtly by currency).
		var glow_r_outer := 27.0 + 5.5 * currency_intensity + 2.5 * breath
		var glow_r_inner := 17.0 + 3.5 * currency_intensity + 1.5 * breath
		var outer_a := (0.11 + 0.07 * currency_intensity + 0.04 * breath) * rf_scale
		var inner_a := (0.20 + 0.11 * currency_intensity + 0.07 * breath) * rf_scale
		draw_circle(center, glow_r_outer, Color(PAL_CRIMSON_SILK.r, PAL_CRIMSON_SILK.g, PAL_CRIMSON_SILK.b, outer_a))
		draw_circle(center, glow_r_inner, Color(PAL_AMBER_CORE.r, PAL_AMBER_CORE.g, PAL_AMBER_CORE.b, inner_a))

		# 6) Hand-drawn crimson-gold silk cocoon sprite (A-052) with procedural fallback.
		var glow_lift := 0.0 if reduced_flash else (0.04 * breath + 0.04 * currency_intensity)
		var cocoon_tint := Color(1.0 + glow_lift, 0.98 + glow_lift * 0.5, 0.95 + glow_lift * 0.3, 1.0)
		if not RELIC_ART.draw_anchored(self, "A-052", current_art_frame(), center, Vector2(0.56, 0.56), cocoon_tint, true):
			_draw_procedural_cocoon_body(center)

		# 7) Front-hemisphere orbiting golden resin/silk motes.
		for idx in COCOON_MOTE_COUNT:
			_draw_mote(center, idx, true, rf_scale)


class CollectibleReliquaryVisual extends Node2D:
	const LOCAL_BOUNDS := Rect2(-46.0, -56.0, 92.0, 104.0)
	const RIBBON_SIDES := [-1.0, 1.0]
	const FOUNDRY_RIVET_XS := [-10.0, 0.0, 10.0]
	const ARCHIVE_FLUTE_XS := [-8.0, 0.0, 8.0]

	var tier := TIER_RELIC
	var collectible_kind := "item"
	var item_id := ""
	var theme_id := "moss_cavern"
	var claimed := false
	var reduced_flash := false
	var elapsed := 0.0
	var hover_offset_y := 0.0
	var in_viewport := true
	var motion := DECORATIVE_MOTION.new()

	var _sprite_ref: WeakRef = null
	var _phase_offset := 0.0
	var _was_rest := false
	var _poly4 := PackedVector2Array()
	var _poly5 := PackedVector2Array()
	var _poly6 := PackedVector2Array()

	func _init() -> void:
		_poly4.resize(4)
		_poly5.resize(5)
		_poly6.resize(6)

	func _ready() -> void:
		queue_redraw()

	func configure(kind_val: String, item_val: String, theme_val: String, sprite: Sprite2D = null) -> void:
		collectible_kind = kind_val
		item_id = item_val
		theme_id = CraftHelpers.canonical_theme(theme_val)
		tier = CraftHelpers.classify_tier(kind_val, item_val)
		_phase_offset = float(posmod((item_val + ":" + kind_val).hash(), 314)) * 0.02
		_sprite_ref = weakref(sprite) if is_instance_valid(sprite) else null
		hover_offset_y = 0.0
		_was_rest = not DECORATIVE_MOTION.enabled
		var target := _target_sprite()
		if target != null:
			target.position.y = 0.0
		queue_redraw()

	func _target_sprite() -> Sprite2D:
		if _sprite_ref == null:
			return null
		var obj: Variant = _sprite_ref.get_ref()
		if is_instance_valid(obj) and obj is Sprite2D:
			return obj as Sprite2D
		return null

	func _process(delta: float) -> void:
		var visible_now := CraftHelpers.is_in_viewport(self, LOCAL_BOUNDS, VIEWPORT_CULL_MARGIN)
		var vis_changed := visible_now != in_viewport
		in_viewport = visible_now
		reduced_flash = CraftHelpers.host_reduced_flash(self, reduced_flash)

		var target := _target_sprite()
		if not DECORATIVE_MOTION.enabled:
			hover_offset_y = 0.0
			if target != null and not is_zero_approx(target.position.y):
				target.position.y = 0.0
			if (not _was_rest) or vis_changed:
				_was_rest = true
				if visible_now:
					queue_redraw()
			return

		_was_rest = false
		if not visible_now:
			return
		if vis_changed:
			queue_redraw()
		if CraftHelpers.host_is_frozen(self):
			return
		if not motion.step(self, delta):
			return

		elapsed = motion.elapsed
		var bob_speed := 2.05 if tier == TIER_ABILITY else (2.35 if tier == TIER_CAPACITY else 1.75)
		hover_offset_y = sin(elapsed * bob_speed + _phase_offset) * HOVER_AMPLITUDE
		if target != null:
			target.position.y = hover_offset_y
		queue_redraw()

	func set_claimed(value: bool) -> void:
		if claimed == value:
			return
		claimed = value
		queue_redraw()

	func current_art_spec() -> Dictionary:
		if tier == TIER_ABILITY:
			return {"sheet": "A-053", "frame": 0}
		if tier == TIER_CAPACITY:
			return {"sheet": "A-054", "frame": 1 if claimed else 0}
		return {"sheet": "A-055", "frame": 0}

	func _draw_star_glint(pos: Vector2, size: float, col: Color) -> void:
		if size <= 0.4 or col.a <= 0.01:
			return
		draw_line(pos + Vector2(-size, 0.0), pos + Vector2(size, 0.0), col, 1.35)
		draw_line(pos + Vector2(0.0, -size), pos + Vector2(0.0, size), col, 1.35)
		draw_circle(pos, maxf(1.0, size * 0.28), Color(PAL_IVORY.r, PAL_IVORY.g, PAL_IVORY.b, col.a))

	func _draw_tier_ability(rf_scale: float) -> void:
		var rot_time := elapsed if DECORATIVE_MOTION.enabled else 0.0
		var breath := 0.5 + 0.5 * sin(rot_time * 2.2 + _phase_offset)
		var halo_center := Vector2(0.0, hover_offset_y * 0.5)

		# Grounded shadow beneath the Weaver Loom Altar plinth (y = 40 floor).
		draw_set_transform(Vector2(0.0, 41.0), 0.0, Vector2(1.0, 0.24))
		draw_circle(Vector2.ZERO, 30.0, PAL_SHADOW)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# Twin vertical silk-light ribbons rising beside the ability relic.
		var ribbon_a := (0.16 + 0.09 * breath) * rf_scale
		for side: float in RIBBON_SIDES:
			var rx: float = side * 14.5
			_poly4[0] = Vector2(rx - 4.0, 21.0)
			_poly4[1] = Vector2(rx + 4.0, 21.0)
			_poly4[2] = Vector2(rx + 1.8, -46.0)
			_poly4[3] = Vector2(rx - 1.8, -46.0)
			draw_colored_polygon(_poly4, Color(PAL_GOLD_BRIGHT.r, PAL_GOLD_BRIGHT.g, PAL_GOLD_BRIGHT.b, ribbon_a))
			draw_line(Vector2(rx, 21.0), Vector2(rx, -44.0), Color(PAL_CRIMSON_HI.r, PAL_CRIMSON_HI.g, PAL_CRIMSON_HI.b, ribbon_a * 1.65), 1.15)

		# Soft glowing backing aura behind the Sprite2D.
		draw_circle(halo_center, 22.0, Color(PAL_CRIMSON_SILK.r, PAL_CRIMSON_SILK.g, PAL_CRIMSON_SILK.b, (0.13 + 0.06 * breath) * rf_scale))
		draw_circle(halo_center, 14.0, Color(PAL_AMBER_CORE.r, PAL_AMBER_CORE.g, PAL_AMBER_CORE.b, (0.18 + 0.07 * breath) * rf_scale))

		# Hand-drawn Tier 1 Weaver Loom Altar (A-053) anchored flush at dy = 40px.
		if RELIC_ART.draw_anchored(self, "A-053", 0, Vector2(0.0, 40.0), Vector2(0.42, 0.42), Color.WHITE, true):
			var outer_rot := rot_time * 0.38
			draw_arc(halo_center, 23.0, outer_rot, outer_rot + PI * 0.72, 16, Color(PAL_GOLD_BRIGHT.r, PAL_GOLD_BRIGHT.g, PAL_GOLD_BRIGHT.b, 0.56 * rf_scale), 1.4)
			draw_arc(halo_center, 23.0, outer_rot + PI, outer_rot + PI * 1.72, 16, Color(PAL_GOLD_BRIGHT.r, PAL_GOLD_BRIGHT.g, PAL_GOLD_BRIGHT.b, 0.56 * rf_scale), 1.4)
			return

		# Procedural fallback when texture is unavailable.
		var outer_rot := rot_time * 0.38
		var inner_rot := -rot_time * 0.56
		draw_arc(halo_center, 27.5, outer_rot, outer_rot + PI * 0.82, 16, Color(PAL_BRONZE_HI.r, PAL_BRONZE_HI.g, PAL_BRONZE_HI.b, 0.84 * rf_scale), 1.9)
		draw_arc(halo_center, 27.5, outer_rot + PI, outer_rot + PI * 1.82, 16, Color(PAL_BRONZE_HI.r, PAL_BRONZE_HI.g, PAL_BRONZE_HI.b, 0.84 * rf_scale), 1.9)
		for idx in 8:
			var a := outer_rot + TAU * float(idx) / 8.0
			var d := Vector2(cos(a), sin(a))
			var inner_r := 23.0 if idx % 2 == 0 else 25.0
			var outer_r := 31.0 if idx % 2 == 0 else 29.0
			draw_line(halo_center + d * inner_r, halo_center + d * outer_r, Color(PAL_GOLD_BRIGHT.r, PAL_GOLD_BRIGHT.g, PAL_GOLD_BRIGHT.b, 0.80 * rf_scale), 1.4)

		for idx in 4:
			var a := inner_rot + float(idx) * (PI * 0.5)
			_poly4[idx] = halo_center + Vector2(cos(a), sin(a)) * 20.5
		for idx in 4:
			var p0 := _poly4[idx]
			var p1 := _poly4[(idx + 1) % 4]
			draw_line(p0, p1, PAL_INK, 2.8)
			draw_line(p0, p1, Color(PAL_CRIMSON_SILK.r, PAL_CRIMSON_SILK.g, PAL_CRIMSON_SILK.b, 0.90), 1.5)
			var tip_dir := (p0 - halo_center).normalized()
			draw_line(p0, p0 + tip_dir * 5.0, PAL_GOLD_BRIGHT, 1.4)

		_poly6[0] = Vector2(-21.0, 20.0)
		_poly6[1] = Vector2(21.0, 20.0)
		_poly6[2] = Vector2(18.0, 31.0)
		_poly6[3] = Vector2(27.0, 40.0)
		_poly6[4] = Vector2(-27.0, 40.0)
		_poly6[5] = Vector2(-18.0, 31.0)
		draw_colored_polygon(_poly6, PAL_BRONZE_DARK)
		_poly4[0] = Vector2(-17.0, 22.0)
		_poly4[1] = Vector2(17.0, 22.0)
		_poly4[2] = Vector2(21.0, 37.0)
		_poly4[3] = Vector2(-21.0, 37.0)
		draw_colored_polygon(_poly4, PAL_BRONZE_MID)
		for idx in 6:
			draw_line(_poly6[idx], _poly6[(idx + 1) % 6], PAL_INK, 1.8)
		draw_line(Vector2(-22.0, 20.0), Vector2(22.0, 20.0), PAL_BRONZE_HI, 2.2)
		draw_line(Vector2(-21.0, 20.0), Vector2(-26.0, 12.0), PAL_BRONZE_HI, 2.2)
		draw_line(Vector2(21.0, 20.0), Vector2(26.0, 12.0), PAL_BRONZE_HI, 2.2)
		draw_circle(Vector2(-26.0, 12.0), 2.1, PAL_GOLD_BRIGHT)
		draw_circle(Vector2(26.0, 12.0), 2.1, PAL_GOLD_BRIGHT)
		_poly5[0] = Vector2(-9.0, 22.0)
		_poly5[1] = Vector2(9.0, 22.0)
		_poly5[2] = Vector2(7.0, 35.5)
		_poly5[3] = Vector2(0.0, 39.0)
		_poly5[4] = Vector2(-7.0, 35.5)
		draw_colored_polygon(_poly5, PAL_CRIMSON_SILK)
		draw_line(Vector2(0.0, 23.0), Vector2(0.0, 37.5), PAL_GOLD_BRIGHT, 1.3)
		draw_circle(Vector2(-13.5, 29.0), 1.6, PAL_GOLD_ANTIQUE)
		draw_circle(Vector2(13.5, 29.0), 1.6, PAL_GOLD_ANTIQUE)

	func _draw_tier_capacity(rf_scale: float) -> void:
		var rot_time := elapsed if DECORATIVE_MOTION.enabled else 0.0
		var cage_center := Vector2(0.0, hover_offset_y * 0.7)
		var is_heart := item_id.to_lower().contains("heart")
		var core_tint := PAL_CRIMSON_HI if is_heart else PAL_SILVER_HI

		# Ground shadow at dy = 40px.
		draw_set_transform(Vector2(0.0, 41.0), 0.0, Vector2(1.0, 0.22))
		draw_circle(Vector2.ZERO, 20.0, PAL_SHADOW)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# Soft interior glow behind the shard/vessel icon.
		draw_circle(cage_center, 18.0, Color(core_tint.r, core_tint.g, core_tint.b, (0.08 if claimed else 0.16) * rf_scale))

		# Hand-drawn Tier 2 Capacity Reliquary Cage (A-054: closed=0, open=1) anchored at y = 40.
		var cage_frame := 1 if claimed else 0
		var cage_tint := Color(1.0, 0.95, 0.95, 1.0) if is_heart else Color(0.95, 0.98, 1.0, 1.0)
		if RELIC_ART.draw_anchored(self, "A-054", cage_frame, Vector2(0.0, 40.0), Vector2(0.44, 0.44), cage_tint, true):
			if not claimed:
				for idx in 4:
					var a := PI * 0.25 + float(idx) * (PI * 0.5)
					var corner := cage_center + Vector2(cos(a) * 17.5, sin(a) * 20.0)
					var twinkle := 0.55 + 0.45 * sin(rot_time * 3.1 + float(idx) * 1.57 + _phase_offset)
					var glint_size := (2.6 + 2.0 * twinkle) if DECORATIVE_MOTION.enabled else 3.2
					var glint_a := (0.42 + 0.40 * twinkle) * rf_scale
					_draw_star_glint(corner, glint_size, Color(PAL_GOLD_BRIGHT.r, PAL_GOLD_BRIGHT.g, PAL_GOLD_BRIGHT.b, glint_a))
			return

		# Procedural fallback when texture is unavailable.
		_poly4[0] = Vector2(-6.0, 30.0)
		_poly4[1] = Vector2(6.0, 30.0)
		_poly4[2] = Vector2(16.0, 40.0)
		_poly4[3] = Vector2(-16.0, 40.0)
		draw_colored_polygon(_poly4, PAL_SILVER_DARK)
		for idx in 4:
			draw_line(_poly4[idx], _poly4[(idx + 1) % 4], PAL_INK, 1.6)
		draw_line(Vector2(-15.0, 39.5), Vector2(15.0, 39.5), PAL_GOLD_ANTIQUE, 2.0)
		draw_line(Vector2(0.0, 30.0), Vector2(0.0, 23.5), PAL_SILVER_COLD, 2.0)
		draw_circle(Vector2(0.0, 23.5), 2.4, PAL_GOLD_BRIGHT)

		var outer_angle := PI * 0.25 + sin(rot_time * 0.95 + _phase_offset) * 0.24
		var inner_angle := PI * 0.25 - rot_time * 0.44
		for idx in 4:
			var a := outer_angle + float(idx) * (PI * 0.5)
			_poly4[idx] = cage_center + Vector2(cos(a), sin(a)) * 24.5
		for idx in 4:
			var p0 := _poly4[idx]
			var p1 := _poly4[(idx + 1) % 4]
			draw_line(p0, p1, PAL_INK, 3.2)
			draw_line(p0, p1, PAL_GOLD_ANTIQUE, 1.9)
			draw_line(p0.lerp(p1, 0.18), p0.lerp(p1, 0.82), PAL_GOLD_BRIGHT, 0.9)

		var prev_pt := Vector2.ZERO
		var first_pt := Vector2.ZERO
		for idx in 4:
			var a := inner_angle + float(idx) * (PI * 0.5)
			var pt := cage_center + Vector2(cos(a), sin(a)) * 18.0
			if idx == 0:
				first_pt = pt
			else:
				draw_line(prev_pt, pt, Color(PAL_SILVER_COLD.r, PAL_SILVER_COLD.g, PAL_SILVER_COLD.b, 0.86), 1.35)
			prev_pt = pt
		draw_line(prev_pt, first_pt, Color(PAL_SILVER_COLD.r, PAL_SILVER_COLD.g, PAL_SILVER_COLD.b, 0.86), 1.35)

		for idx in 4:
			var corner := _poly4[idx]
			draw_circle(corner, 2.8, PAL_INK)
			draw_circle(corner, 1.8, PAL_SILVER_HI)
			var twinkle := 0.55 + 0.45 * sin(rot_time * 3.1 + float(idx) * 1.57 + _phase_offset)
			var glint_size := (3.2 + 2.4 * twinkle) if DECORATIVE_MOTION.enabled else 4.0
			var glint_a := (0.48 + 0.44 * twinkle) * rf_scale
			_draw_star_glint(corner, glint_size, Color(PAL_GOLD_BRIGHT.r, PAL_GOLD_BRIGHT.g, PAL_GOLD_BRIGHT.b, glint_a))

	func _draw_tier_relic(rf_scale: float) -> void:
		var pal: Dictionary = BIOME_RELIC_PALETTES.get(theme_id, BIOME_RELIC_PALETTES["moss_cavern"])
		var stone: Color = pal["stone"]
		var stone_hi: Color = pal["stone_hi"]
		var trim: Color = pal["trim"]
		var glint: Color = pal["glint"]
		var accent: Color = pal["accent"]
		var rot_time := elapsed if DECORATIVE_MOTION.enabled else 0.0

		# Floor contact shadow at y = 41.
		draw_set_transform(Vector2(0.0, 41.0), 0.0, Vector2(1.0, 0.24))
		draw_circle(Vector2.ZERO, 22.0, PAL_SHADOW)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# Subtle seated aura crescent between pedestal cap and floating relic icon.
		draw_circle(Vector2(0.0, 12.0), 14.0, Color(glint.r, glint.g, glint.b, 0.12 * rf_scale))

		# Hand-drawn Tier 3 Carved Relic Plinth (A-055) anchored flush at dy = 40px,
		# subtly harmonized with each chapter's biome stone palette.
		var plinth_tint := Color.WHITE.lerp(stone_hi.lightened(0.32), 0.24)
		plinth_tint.a = 1.0
		if not RELIC_ART.draw_anchored(self, "A-055", 0, Vector2(0.0, 40.0), Vector2(0.34, 0.30), plinth_tint, true):
			# Procedural fallback when texture is unavailable.
			_poly6[0] = Vector2(-17.0, 20.0)
			_poly6[1] = Vector2(17.0, 20.0)
			_poly6[2] = Vector2(14.0, 30.0)
			_poly6[3] = Vector2(20.0, 40.0)
			_poly6[4] = Vector2(-20.0, 40.0)
			_poly6[5] = Vector2(-14.0, 30.0)
			draw_colored_polygon(_poly6, stone)
			for idx in 6:
				draw_line(_poly6[idx], _poly6[(idx + 1) % 6], PAL_INK, 1.7)
			draw_line(Vector2(-16.5, 21.0), Vector2(16.5, 21.0), stone_hi, 2.4)
			draw_line(Vector2(-13.5, 24.5), Vector2(13.5, 24.5), trim, 1.2)

			match theme_id:
				"rain_foundry":
					draw_line(Vector2(-13.0, 32.0), Vector2(13.0, 32.0), trim, 2.2)
					for rx: float in FOUNDRY_RIVET_XS:
						draw_circle(Vector2(rx, 32.0), 1.5, stone_hi)
						draw_circle(Vector2(rx, 37.0), 1.3, accent)
				"salt_archive":
					for fx: float in ARCHIVE_FLUTE_XS:
						draw_line(Vector2(fx, 25.0), Vector2(fx, 38.0), stone_hi, 1.2)
					draw_circle(Vector2(0.0, 31.0), 3.6, PAL_INK)
					draw_circle(Vector2(0.0, 31.0), 2.5, accent)
				"string_greenhouse":
					draw_line(Vector2(-5.0, 25.0), Vector2(-5.0, 38.5), trim, 1.1)
					draw_line(Vector2(0.0, 25.0), Vector2(0.0, 38.5), trim, 1.1)
					draw_line(Vector2(5.0, 25.0), Vector2(5.0, 38.5), trim, 1.1)
					draw_arc(Vector2(0.0, 31.0), 8.0, PI * 0.15, PI * 0.85, 10, accent, 1.8)
				"obsidian_pilgrim":
					draw_line(Vector2(0.0, 25.5), Vector2(0.0, 38.0), accent, 1.9)
					draw_line(Vector2(-5.0, 31.0), Vector2(5.0, 31.0), trim, 1.5)
				"silent_crown":
					draw_arc(Vector2(0.0, 33.5), 6.5, PI, TAU, 10, trim, 1.5)
					draw_circle(Vector2(0.0, 31.0), 2.0, accent)
				_:
					draw_arc(Vector2(0.0, 34.0), 5.5, PI, TAU, 10, trim, 1.4)
					draw_line(Vector2(-15.0, 22.0), Vector2(-13.0, 27.5), accent, 2.0)
					draw_line(Vector2(14.0, 22.0), Vector2(12.0, 26.5), accent, 1.8)

		# 4 subtle rising parchment / biome dust glints drifting up from the pedestal.
		for g_idx in 4:
			var cycle := fposmod(rot_time * (0.28 + float(g_idx) * 0.05) + float(g_idx) * 0.25 + _phase_offset * 0.15, 1.0) if DECORATIVE_MOTION.enabled else (0.22 + float(g_idx) * 0.18)
			var gx := (-12.0 + float(g_idx) * 8.0) + sin(cycle * TAU + float(g_idx)) * 2.4
			var gy := lerpf(18.0, -24.0, cycle)
			var env := sin(cycle * PI)
			var g_alpha := env * 0.72 * rf_scale
			if g_alpha > 0.02:
				var g_size := 1.4 + 0.6 * env
				draw_rect(Rect2(gx - g_size * 0.6, gy - g_size * 0.6, g_size * 1.2, g_size * 1.2), Color(glint.r, glint.g, glint.b, g_alpha))

	func _draw() -> void:
		if is_inside_tree() and not CraftHelpers.is_in_viewport(self, LOCAL_BOUNDS, VIEWPORT_CULL_MARGIN):
			in_viewport = false
			return
		in_viewport = true
		var rf_scale := 0.48 if reduced_flash else 1.0
		if tier == TIER_ABILITY:
			_draw_tier_ability(rf_scale)
		elif tier == TIER_CAPACITY:
			_draw_tier_capacity(rf_scale)
		else:
			_draw_tier_relic(rf_scale)
