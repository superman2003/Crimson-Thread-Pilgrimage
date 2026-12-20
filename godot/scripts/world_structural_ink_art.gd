extends RefCounted
## Hand-drawn calligraphic black-ink structural detail renderer for all six chapters:
## - Platform load-bearing corbels, stone piers, and ceiling hangers
## - Six-biome CaveLift pulley crown, cast-iron counterweight, Gothic guardrails & lantern
## - Sealed Boss Bell-Gate cast-bronze arch, crimson silk seal knot & twin guardian beasts/pestles
## - 1.48x–1.58x parallax swaying foreground hanging pendants across all six biomes

const RELIC_ART := preload("res://scripts/world_relic_wayfinding_art.gd")
const INK_BLACK := Color(0.018, 0.024, 0.035, 0.94)
const INK_DEEP := Color(0.032, 0.042, 0.058, 0.86)
const CRIMSON_SILK := Color(0.76, 0.17, 0.24, 0.94)
const CRIMSON_SILK_HI := Color(0.95, 0.42, 0.46, 0.90)
const CRIMSON_SILK_DARK := Color(0.32, 0.06, 0.11, 0.95)
const BRONZE_CAST := Color(0.47, 0.35, 0.22, 0.94)
const BRONZE_SPECULAR := Color(0.88, 0.75, 0.49, 0.88)

const BIOME_PENDANT_MOTIFS := {
	"moss_cavern": "ancient_bell_rope_chain",
	"rain_foundry": "dripping_copper_lantern",
	"salt_archive": "parchment_scroll_basket",
	"string_greenhouse": "trailing_vine_cocoon",
	"obsidian_pilgrim": "obsidian_ember_censer",
	"silent_crown": "crown_silver_pendulum",
}

const PENDANT_PALETTES := {
	"moss_cavern": {
		"ink": Color(0.016, 0.026, 0.024, 1.0),
		"body": Color(0.055, 0.088, 0.074, 1.0),
		"rim": Color(0.32, 0.41, 0.27, 0.82),
		"accent": Color(0.62, 0.54, 0.31, 0.76),
	},
	"rain_foundry": {
		"ink": Color(0.014, 0.024, 0.036, 1.0),
		"body": Color(0.052, 0.085, 0.105, 1.0),
		"rim": Color(0.35, 0.54, 0.56, 0.84),
		"accent": Color(0.78, 0.86, 0.84, 0.80),
	},
	"salt_archive": {
		"ink": Color(0.026, 0.022, 0.036, 1.0),
		"body": Color(0.110, 0.098, 0.116, 1.0),
		"rim": Color(0.62, 0.57, 0.46, 0.82),
		"accent": Color(0.76, 0.28, 0.30, 0.82),
	},
	"string_greenhouse": {
		"ink": Color(0.016, 0.028, 0.020, 1.0),
		"body": Color(0.068, 0.086, 0.054, 1.0),
		"rim": Color(0.39, 0.52, 0.29, 0.84),
		"accent": Color(0.74, 0.66, 0.36, 0.78),
	},
	"obsidian_pilgrim": {
		"ink": Color(0.022, 0.016, 0.026, 1.0),
		"body": Color(0.075, 0.062, 0.088, 1.0),
		"rim": Color(0.36, 0.31, 0.42, 0.82),
		"accent": Color(0.88, 0.44, 0.24, 0.84),
	},
	"silent_crown": {
		"ink": Color(0.016, 0.020, 0.036, 1.0),
		"body": Color(0.082, 0.092, 0.128, 1.0),
		"rim": Color(0.66, 0.70, 0.80, 0.84),
		"accent": Color(0.82, 0.28, 0.38, 0.84),
	},
}

static var draw_counters := {
	"corbel": 0,
	"pier": 0,
	"hanger": 0,
	"lift_cab": 0,
	"lift_shaft": 0,
	"boss_gate": 0,
	"pendant": 0,
}

static var biome_pass_records: Dictionary = {}


static func reset_diagnostics() -> void:
	for k in draw_counters.keys():
		draw_counters[k] = 0
	biome_pass_records.clear()


static func _record_pass(category: String, biome: String) -> void:
	draw_counters[category] = int(draw_counters.get(category, 0)) + 1
	var key := category + ":" + biome
	biome_pass_records[key] = int(biome_pass_records.get(key, 0)) + 1


static func canonical_biome(theme_value: String) -> String:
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


static func pendant_motif_for(theme_value: String) -> String:
	return String(BIOME_PENDANT_MOTIFS.get(canonical_biome(theme_value), "ancient_bell_rope_chain"))


static func _safe_colored_poly(canvas: CanvasItem, pts: PackedVector2Array, col: Color) -> void:
	if canvas == null or pts.size() < 3 or col.a <= 0.005:
		return
	var area2 := 0.0
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		if not a.is_finite() or a.distance_squared_to(b) <= 0.02:
			return
		area2 += a.x * b.y - b.x * a.y
	if absf(area2) <= 0.25:
		return
	if Geometry2D.triangulate_polygon(pts).is_empty():
		return
	canvas.draw_colored_polygon(pts, col)


## Hand-drawn calligraphic stroke with variable pressure (start, belly, tip widths).
static func draw_tapered_ink_stroke(
	canvas: CanvasItem,
	p0: Vector2,
	p1: Vector2,
	w_start: float,
	w_mid: float,
	w_end: float,
	col: Color
) -> void:
	if canvas == null or col.a <= 0.005:
		return
	var d := p1 - p0
	var length := d.length()
	if length <= 1.2 or not p0.is_finite() or not p1.is_finite():
		return
	var n := Vector2(-d.y, d.x) / length
	var pm := p0.lerp(p1, 0.48)
	var hs := maxf(0.35, w_start * 0.5)
	var hm := maxf(0.45, w_mid * 0.5)
	var he := maxf(0.25, w_end * 0.5)
	var poly := PackedVector2Array([
		p0 - n * hs,
		pm - n * hm,
		p1 - n * he,
		p1 + n * he,
		pm + n * hm,
		p0 + n * hs,
	])
	_safe_colored_poly(canvas, poly, col)


## Multi-point hand-inked curve with modulated pressure swell along the middle.
static func draw_calligraphic_curve(
	canvas: CanvasItem,
	pts: PackedVector2Array,
	base_width: float,
	col: Color,
	taper_ends: bool = true
) -> void:
	var n := pts.size()
	if canvas == null or n < 2 or col.a <= 0.005:
		return
	for i in range(n - 1):
		var t0 := float(i) / float(maxi(1, n - 1))
		var t1 := float(i + 1) / float(maxi(1, n - 1))
		var tm := (t0 + t1) * 0.5
		var s0 := lerpf(0.48, 1.18, sin(t0 * PI)) if taper_ends else lerpf(0.88, 1.14, sin(t0 * PI))
		var sm := lerpf(0.58, 1.24, sin(tm * PI)) if taper_ends else 1.08
		var s1 := lerpf(0.42, 1.18, sin(t1 * PI)) if taper_ends else lerpf(0.88, 1.14, sin(t1 * PI))
		draw_tapered_ink_stroke(canvas, pts[i], pts[i + 1], base_width * s0, base_width * sm, base_width * s1, col)


## Forged rivet head with dark ink seat, metallic dome, and crisp upper-left specular crescent.
static func draw_forged_rivet(canvas: CanvasItem, pos: Vector2, radius: float, metal: Color, highlight: Color, ink_alpha: float = 0.92) -> void:
	if canvas == null or radius <= 0.4:
		return
	var ink := Color(INK_BLACK.r, INK_BLACK.g, INK_BLACK.b, ink_alpha)
	canvas.draw_circle(pos + Vector2(0.4, 0.6), radius + 0.9, ink)
	canvas.draw_circle(pos, radius, metal)
	canvas.draw_arc(pos, maxf(0.6, radius * 0.72), -PI * 0.88, -PI * 0.16, 6, highlight, 1.15, true)


## Weathered stone ashlar seam & branching micro-crack drawn in modulated ink.
static func draw_stone_fracture_seam(canvas: CanvasItem, origin: Vector2, dir: Vector2, length: float, ink_col: Color, hi_col: Color) -> void:
	if canvas == null or length <= 3.0:
		return
	var u := dir.normalized()
	var perp := Vector2(-u.y, u.x)
	var p1 := origin + u * (length * 0.44) + perp * 1.9
	var p2 := origin + u * length - perp * 0.8
	draw_tapered_ink_stroke(canvas, origin, p1, 2.0, 1.5, 1.1, ink_col)
	draw_tapered_ink_stroke(canvas, p1, p2, 1.2, 0.9, 0.45, ink_col)
	canvas.draw_line(origin + perp * 1.1, p1 + perp * 1.1, Color(hi_col.r, hi_col.g, hi_col.b, hi_col.a * 0.48), 1.0, true)


# ==============================================================================
# 1. PLATFORM STRUCTURAL SUPPORTS (wall_corbel / floor_pier / ceiling_hanger)
# ==============================================================================

static func draw_corbel_ink_details(
	canvas: CanvasItem,
	theme_value: String,
	rect: Rect2,
	wall_x: float,
	side: float,
	seed_val: int,
	pal: Dictionary
) -> void:
	var biome := canonical_biome(theme_value)
	_record_pass("corbel", biome)
	var reach_dir := -side
	var under_y := rect.end.y - 2.0
	var tip_x := rect.position.x + minf(rect.size.x * 0.62, 74.0) if side < 0.0 else rect.end.x - minf(rect.size.x * 0.62, 74.0)
	var span := maxf(26.0, absf(tip_x - wall_x))
	var drop := clampf(span * 0.88, 30.0, 128.0)
	var foot_y := under_y + drop
	var trim: Color = pal.trim
	var accent: Color = pal.accent
	var body: Color = pal.body
	var ink := Color(INK_BLACK.r, INK_BLACK.g, INK_BLACK.b, 0.90)
	var spec := trim.lightened(0.26)

	# Calligraphic black ink contour framing the wall anchor plate & ledger arm
	draw_tapered_ink_stroke(canvas, Vector2(wall_x, rect.position.y + 2.0), Vector2(wall_x, foot_y + 6.0), 2.2, 3.4, 1.8, ink)
	draw_tapered_ink_stroke(canvas, Vector2(wall_x, under_y + 2.2), Vector2(tip_x + reach_dir * 3.0, under_y + 2.2), 3.2, 2.5, 1.3, ink)
	# Metallic / carved specular lip along top bearing shelf
	canvas.draw_line(Vector2(wall_x + reach_dir * 4.0, under_y + 0.4), Vector2(tip_x - reach_dir * 2.0, under_y + 0.4), Color(spec.r, spec.g, spec.b, 0.72), 1.3, true)

	# Carved stone shoulder / riveted gusset collar at wall-ledger corner
	var gusset_w := minf(22.0, span * 0.36)
	var gusset_h := minf(22.0, drop * 0.36)
	var corner_poly := PackedVector2Array([
		Vector2(wall_x + reach_dir * 2.0, under_y + 3.0),
		Vector2(wall_x + reach_dir * gusset_w, under_y + 3.0),
		Vector2(wall_x + reach_dir * (gusset_w * 0.58), under_y + gusset_h * 0.58),
		Vector2(wall_x + reach_dir * 2.0, under_y + gusset_h),
	])
	_safe_colored_poly(canvas, corner_poly, body.darkened(0.16))
	draw_calligraphic_curve(canvas, PackedVector2Array([corner_poly[1], corner_poly[2], corner_poly[3]]), 2.2, ink)
	draw_forged_rivet(canvas, Vector2(wall_x + reach_dir * 6.5, under_y + 8.0), 2.0, accent, spec)
	draw_forged_rivet(canvas, Vector2(wall_x + reach_dir * (gusset_w * 0.68), under_y + 6.5), 1.7, accent, spec)
	draw_forged_rivet(canvas, Vector2(wall_x + reach_dir * 6.0, under_y + gusset_h * 0.72), 1.7, accent, spec)

	# Diagonal brace calligraphic ink spine & end-shoe rivet plate
	var brace_mid := Vector2(wall_x + reach_dir * span * 0.42, under_y + drop * 0.44)
	draw_calligraphic_curve(
		canvas,
		PackedVector2Array([Vector2(wall_x + reach_dir * 1.5, foot_y), brace_mid, Vector2(tip_x, under_y + 2.5)]),
		2.8,
		ink
	)
	draw_forged_rivet(canvas, Vector2(tip_x - reach_dir * 3.5, under_y + 3.0), 2.1, accent, spec)

	# Biome-specific weathered patina & hand-inked surface texture
	match biome:
		"moss_cavern":
			draw_stone_fracture_seam(canvas, brace_mid + Vector2(-reach_dir * 4.0, -5.0), Vector2(reach_dir * 0.5, 1.0), 14.0, ink, trim)
			# Hanging moss tufts & tiny bronze verdigris droplets
			for m_i in 2:
				var mx := wall_x + reach_dir * span * (0.34 + float(m_i) * 0.28 + float(seed_val % 3) * 0.03)
				var my := under_y + drop * (0.48 - float(m_i) * 0.16)
				var m_len := 9.0 + float((seed_val + m_i * 5) % 8)
				draw_tapered_ink_stroke(canvas, Vector2(mx, my), Vector2(mx + reach_dir * 1.5, my + m_len), 3.2, 2.1, 0.6, trim.darkened(0.18))
				draw_tapered_ink_stroke(canvas, Vector2(mx - 1.0, my), Vector2(mx, my + m_len + 1.5), 1.5, 1.1, 0.4, ink)
		"rain_foundry":
			# Verdigris copper-rust streaks & double-riveted splice strap
			var sp := Vector2(wall_x, foot_y).lerp(Vector2(tip_x, under_y + 2.0), 0.50)
			canvas.draw_line(sp + Vector2(-3.0, -3.0), sp + Vector2(3.0, 3.0), ink, 2.2, true)
			draw_forged_rivet(canvas, sp + Vector2(-reach_dir * 4.0, 3.5), 1.8, accent, spec)
			draw_forged_rivet(canvas, sp + Vector2(reach_dir * 4.0, -3.5), 1.8, accent, spec)
			var rust_col := Color(0.28, 0.58, 0.54, 0.62)
			draw_tapered_ink_stroke(canvas, sp + Vector2(0.0, 2.0), sp + Vector2(0.0, 14.0), 2.4, 1.4, 0.5, rust_col)
		"salt_archive":
			# Carved scroll volute curl & crystalline salt encrustation shards
			var volute_c := Vector2(wall_x + reach_dir * minf(16.0, span * 0.24), under_y + minf(16.0, drop * 0.24))
			canvas.draw_arc(volute_c, 5.2, 0.0, PI * 1.45, 12, ink, 1.7, true)
			var crystal_base := Vector2(wall_x + reach_dir * span * 0.48, under_y + drop * 0.34)
			var crystal := PackedVector2Array([
				crystal_base,
				crystal_base + Vector2(reach_dir * 4.5, -5.5),
				crystal_base + Vector2(reach_dir * 7.5, 1.5),
				crystal_base + Vector2(reach_dir * 2.0, 4.0),
			])
			_safe_colored_poly(canvas, crystal, Color(0.92, 0.90, 0.84, 0.78))
			draw_calligraphic_curve(canvas, crystal, 1.4, ink, false)
		"string_greenhouse":
			# Inked bark ridges & curled tendril shoot
			var tendril_p0 := brace_mid + Vector2(reach_dir * 3.0, 2.0)
			var tendril_pts := PackedVector2Array([
				tendril_p0,
				tendril_p0 + Vector2(reach_dir * 8.0, 6.0),
				tendril_p0 + Vector2(reach_dir * 5.0, 13.0),
				tendril_p0 + Vector2(reach_dir * 1.0, 10.5),
			])
			draw_calligraphic_curve(canvas, tendril_pts, 2.0, ink)
			canvas.draw_circle(tendril_pts[3], 2.0, accent)
		"obsidian_pilgrim":
			# Basalt fracture seam + smoldering ember inlay highlight
			draw_stone_fracture_seam(canvas, Vector2(wall_x + reach_dir * 7.0, under_y + 12.0), Vector2(reach_dir * 0.7, 0.7), 16.0, ink, accent)
			canvas.draw_line(brace_mid + Vector2(-2.0, 2.0), brace_mid + Vector2(reach_dir * 2.5, 12.0), Color(accent.r, accent.g, accent.b, 0.76), 1.4, true)
		"silent_crown":
			# Pale-bone filigree cusp & crimson-thread binding knot
			var bind_p := Vector2(wall_x + reach_dir * span * 0.38, under_y + drop * 0.34)
			canvas.draw_line(bind_p + Vector2(-3.5, -2.5), bind_p + Vector2(3.5, 2.5), CRIMSON_SILK, 2.2, true)
			canvas.draw_arc(bind_p, 4.2, 0.0, TAU, 10, ink, 1.4, true)


static func draw_pier_ink_details(
	canvas: CanvasItem,
	theme_value: String,
	rect: Rect2,
	leg_l: float,
	leg_r: float,
	floor_y_l: float,
	floor_y_r: float,
	is_trestle: bool,
	seed_val: int,
	pal: Dictionary
) -> void:
	var biome := canonical_biome(theme_value)
	_record_pass("pier", biome)
	var alpha_k := 0.70 if is_trestle else 0.94
	var ink := Color(INK_BLACK.r, INK_BLACK.g, INK_BLACK.b, 0.90 * alpha_k)
	var trim := Color(pal.trim.r, pal.trim.g, pal.trim.b, pal.trim.a * alpha_k)
	var accent := Color(pal.accent.r, pal.accent.g, pal.accent.b, pal.accent.a * alpha_k)
	var spec := trim.lightened(0.24)
	var top_y := rect.end.y - 2.0
	var col_half := 4.5 if is_trestle else 7.0
	var legs := [[leg_l, floor_y_l], [leg_r, floor_y_r]]
	if absf(leg_r - leg_l) < 18.0:
		legs = [[(leg_l + leg_r) * 0.5, minf(floor_y_l, floor_y_r)]]

	for idx in legs.size():
		var lx := float(legs[idx][0])
		var by := maxf(top_y + 8.0, float(legs[idx][1]))
		var h := by - top_y
		var cap_w := col_half + 5.5
		var base_w := col_half + 6.5
		# Calligraphic ink verticals along column shaft & carved capital shoulders
		draw_tapered_ink_stroke(canvas, Vector2(lx - col_half - 1.5, top_y + 2.0), Vector2(lx - col_half - 1.5, by - 2.0), 2.4, 2.0, 2.5, ink)
		draw_tapered_ink_stroke(canvas, Vector2(lx + col_half + 1.5, top_y + 2.0), Vector2(lx + col_half + 1.5, by - 2.0), 2.0, 1.6, 2.2, ink)
		# Carved capital necking ring & rivets
		var neck_y := top_y + minf(11.0, h * 0.35)
		draw_tapered_ink_stroke(canvas, Vector2(lx - cap_w, top_y + 0.5), Vector2(lx + cap_w, top_y + 0.5), 1.8, 2.6, 1.8, ink)
		canvas.draw_line(Vector2(lx - col_half - 2.2, neck_y), Vector2(lx + col_half + 2.2, neck_y), ink, 2.0, true)
		draw_forged_rivet(canvas, Vector2(lx, top_y + minf(5.5, h * 0.18)), 1.8, accent, spec, 0.85 * alpha_k)
		# Plinth base ink grounding line
		var base_y := by - minf(10.0, h * 0.35)
		canvas.draw_line(Vector2(lx - col_half - 2.2, base_y), Vector2(lx + col_half + 2.2, base_y), ink, 1.8, true)
		draw_tapered_ink_stroke(canvas, Vector2(lx - base_w - 1.0, by), Vector2(lx + base_w + 1.0, by), 1.6, 2.8, 1.6, ink)

		# Ashlar stone drum joints & weathered cracks along tall shafts
		if h >= 36.0:
			var course_step := 26.0
			var cy := top_y + 22.0
			var c_idx := 0
			while cy < by - 14.0:
				canvas.draw_line(Vector2(lx - col_half, cy), Vector2(lx + col_half, cy), ink, 1.5, true)
				canvas.draw_line(Vector2(lx - col_half + 1.0, cy + 1.2), Vector2(lx + col_half * 0.5, cy + 1.2), Color(spec.r, spec.g, spec.b, 0.42), 1.0, true)
				if (seed_val + idx + c_idx) % 2 == 0:
					draw_stone_fracture_seam(canvas, Vector2(lx - 1.5, cy), Vector2(0.25, 1.0), minf(11.0, by - cy - 4.0), ink, trim)
				if biome == "salt_archive" and c_idx == 0:
					var sc := PackedVector2Array([
						Vector2(lx + col_half, cy),
						Vector2(lx + col_half + 4.5, cy - 3.5),
						Vector2(lx + col_half + 3.0, cy + 3.5),
					])
					_safe_colored_poly(canvas, sc, Color(0.92, 0.90, 0.84, 0.72 * alpha_k))
				elif biome == "rain_foundry" and c_idx == 0:
					draw_forged_rivet(canvas, Vector2(lx - col_half + 2.5, cy - 4.0), 1.5, accent, spec, 0.8 * alpha_k)
					draw_forged_rivet(canvas, Vector2(lx + col_half - 2.5, cy - 4.0), 1.5, accent, spec, 0.8 * alpha_k)
				elif biome == "moss_cavern" and c_idx == 0:
					draw_tapered_ink_stroke(canvas, Vector2(lx - col_half, cy), Vector2(lx - col_half - 2.0, cy + 8.0), 2.5, 1.6, 0.5, trim)
				cy += course_step
				c_idx += 1

	# X-brace center gusset plate when twin tall piers have cross-bracing
	var min_h := minf(floor_y_l, floor_y_r) - top_y
	if legs.size() == 2 and min_h >= 54.0 and absf(leg_r - leg_l) >= 34.0:
		var mid_x := (leg_l + leg_r) * 0.5
		var mid_y := top_y + (12.0 + minf(min_h - 12.0, 136.0)) * 0.5
		if biome in ["rain_foundry", "obsidian_pilgrim"] or is_trestle:
			var plate := PackedVector2Array([
				Vector2(mid_x - 6.5, mid_y),
				Vector2(mid_x, mid_y - 6.5),
				Vector2(mid_x + 6.5, mid_y),
				Vector2(mid_x, mid_y + 6.5),
			])
			_safe_colored_poly(canvas, plate, pal.body.darkened(0.12))
			draw_calligraphic_curve(canvas, PackedVector2Array([plate[0], plate[1], plate[2], plate[3], plate[0]]), 1.6, ink, false)
			draw_forged_rivet(canvas, Vector2(mid_x, mid_y), 2.1, accent, spec, 0.88 * alpha_k)


static func draw_hanger_ink_details(
	canvas: CanvasItem,
	theme_value: String,
	hx: float,
	top_y: float,
	bot_y: float,
	seed_val: int,
	pal: Dictionary,
	fade_top: bool
) -> void:
	var span := bot_y - top_y
	if span <= 6.0:
		return
	var biome := canonical_biome(theme_value)
	_record_pass("hanger", biome)
	var ink := Color(INK_BLACK.r, INK_BLACK.g, INK_BLACK.b, 0.90)
	var trim: Color = pal.trim
	var accent: Color = pal.accent
	var spec := trim.lightened(0.28)

	# Forged clevis shackle & double-rivet shoulder plate on platform deck
	var lug := PackedVector2Array([
		Vector2(hx - 6.5, bot_y + 1.0),
		Vector2(hx - 4.8, bot_y - 4.5),
		Vector2(hx + 4.8, bot_y - 4.5),
		Vector2(hx + 6.5, bot_y + 1.0),
	])
	_safe_colored_poly(canvas, lug, pal.body.darkened(0.15))
	draw_calligraphic_curve(canvas, PackedVector2Array([lug[0], lug[1], lug[2], lug[3]]), 1.8, ink, false)
	draw_forged_rivet(canvas, Vector2(hx - 3.6, bot_y - 1.5), 1.5, accent, spec)
	draw_forged_rivet(canvas, Vector2(hx + 3.6, bot_y - 1.5), 1.5, accent, spec)
	canvas.draw_arc(Vector2(hx, bot_y - 5.2), 4.6, 0.0, TAU, 12, ink, 1.4, true)

	if not fade_top:
		# Ceiling forged anchor collar & pin
		canvas.draw_arc(Vector2(hx, top_y + 8.5), 4.8, 0.0, TAU, 12, ink, 1.5, true)
		draw_forged_rivet(canvas, Vector2(hx - 5.2, top_y + 2.8), 1.5, accent, spec)
		draw_forged_rivet(canvas, Vector2(hx + 5.2, top_y + 2.8), 1.5, accent, spec)

	# Biome-specific mid-span turnbuckle / clasp / patina detail
	if span >= 46.0:
		var mid_y := lerpf(bot_y - 14.0, top_y + 18.0, 0.42 if fade_top else 0.50)
		var mid_a := 0.52 if fade_top else 0.90
		var mid_ink := Color(ink.r, ink.g, ink.b, mid_a)
		match biome:
			"rain_foundry", "obsidian_pilgrim":
				var buckle := PackedVector2Array([
					Vector2(hx - 4.2, mid_y - 6.0),
					Vector2(hx + 4.2, mid_y - 6.0),
					Vector2(hx + 3.2, mid_y + 6.0),
					Vector2(hx - 3.2, mid_y + 6.0),
				])
				_safe_colored_poly(canvas, buckle, Color(pal.body.r, pal.body.g, pal.body.b, mid_a))
				draw_calligraphic_curve(canvas, PackedVector2Array([buckle[0], buckle[1], buckle[2], buckle[3], buckle[0]]), 1.6, mid_ink, false)
				draw_forged_rivet(canvas, Vector2(hx, mid_y), 1.8, accent, spec, mid_a)
			"salt_archive":
				canvas.draw_arc(Vector2(hx, mid_y), 4.2, 0.0, TAU, 10, mid_ink, 1.8, true)
				canvas.draw_line(Vector2(hx - 1.2, mid_y - 7.0), Vector2(hx - 1.2, mid_y + 7.0), Color(spec.r, spec.g, spec.b, mid_a * 0.8), 1.2, true)
			"silent_crown":
				canvas.draw_circle(Vector2(hx, mid_y), 3.4, Color(CRIMSON_SILK.r, CRIMSON_SILK.g, CRIMSON_SILK.b, mid_a))
				canvas.draw_arc(Vector2(hx, mid_y), 3.8, 0.0, TAU, 10, mid_ink, 1.4, true)
			_:
				if (seed_val % 2) == 0:
					draw_tapered_ink_stroke(canvas, Vector2(hx + 1.5, mid_y), Vector2(hx + 4.0, mid_y + 10.0), 2.4, 1.5, 0.5, Color(trim.r, trim.g, trim.b, mid_a))


# ==============================================================================
# 2. CAVE LIFT (LiftCabArt crown pulley, Gothic guardrails, lantern & counterweight)
# ==============================================================================

static func draw_lift_cab_ink_details(canvas: CanvasItem, theme_value: String, pal: Dictionary) -> void:
	var biome := canonical_biome(theme_value)
	_record_pass("lift_cab", biome)
	var ink := INK_BLACK
	var metal: Color = pal.metal
	var trim: Color = pal.trim
	var lamp: Color = pal.lamp
	var spec := trim.lightened(0.28)

	# 1. Crown arch calligraphic black ink outline & twin clevis pulley shackles
	var crown_pts := PackedVector2Array([
		Vector2(-60.0, -54.0),
		Vector2(-44.0, -68.0),
		Vector2(0.0, -75.5),
		Vector2(44.0, -68.0),
		Vector2(60.0, -54.0),
	])
	draw_calligraphic_curve(canvas, crown_pts, 2.8, ink, false)
	# Finial crest spike atop crown apex
	var finial := PackedVector2Array([
		Vector2(-4.5, -74.0),
		Vector2(0.0, -83.5),
		Vector2(4.5, -74.0),
	])
	_safe_colored_poly(canvas, finial, metal)
	draw_calligraphic_curve(canvas, PackedVector2Array([finial[0], finial[1], finial[2]]), 1.8, ink, false)
	draw_forged_rivet(canvas, Vector2(0.0, -73.5), 2.1, trim, spec)

	# Twin cab-top auxiliary clevis pulley sheaves at (-42, -71) and (42, -71)
	for hx: float in [-42.0, 42.0]:
		var c := Vector2(hx, -71.0)
		canvas.draw_circle(c, 6.4, ink)
		canvas.draw_circle(c, 4.9, metal.darkened(0.15))
		canvas.draw_arc(c, 3.8, 0.0, TAU, 12, trim, 1.4, true)
		draw_forged_rivet(canvas, c, 1.7, trim, spec)

	# 2. Hand-inked warm wind-lantern cage, pagoda chimney cap & warm filament glow
	var lc := Vector2(0.0, -57.5)
	canvas.draw_circle(lc, 15.0, Color(lamp.r, lamp.g, lamp.b, 0.14))
	canvas.draw_circle(lc, 8.2, Color(lamp.r, lamp.g, lamp.b, 0.28))
	var cap_poly := PackedVector2Array([
		Vector2(-7.2, -62.2),
		Vector2(0.0, -66.8),
		Vector2(7.2, -62.2),
	])
	_safe_colored_poly(canvas, cap_poly, metal.darkened(0.22))
	draw_calligraphic_curve(canvas, PackedVector2Array([cap_poly[0], cap_poly[1], cap_poly[2], cap_poly[0]]), 1.6, ink, false)
	# Glass lantern ribs & bottom finial drop
	for rx: float in [-3.8, 0.0, 3.8]:
		canvas.draw_line(Vector2(rx, -62.0), Vector2(rx * 0.78, -53.2), ink, 1.35, true)
	canvas.draw_line(Vector2(-3.4, -53.2), Vector2(3.4, -53.2), ink, 1.8, true)
	canvas.draw_circle(Vector2(0.0, -57.8), 2.4, Color(1.0, 0.97, 0.84, 0.96))

	# 3. Gothic pointed-arch filigree guardrails inside side panels (open center doorway!)
	for side: float in [-1.0, 1.0]:
		var post_x := side * 60.0
		var inner_x := side * 32.0
		# Calligraphic ink verticals on main corner stanchions & doorway jambs
		draw_tapered_ink_stroke(canvas, Vector2(post_x + side * 2.2, -56.0), Vector2(post_x + side * 2.2, 0.0), 2.2, 2.8, 2.4, ink)
		draw_tapered_ink_stroke(canvas, Vector2(inner_x, -27.0), Vector2(inner_x, 0.0), 2.0, 2.4, 2.0, ink)
		# Pointed Gothic lancet arches inside the waist-high balustrade [inner_x .. post_x]
		for a_i in 2:
			var ax0 := lerpf(inner_x, post_x, float(a_i) * 0.5 + 0.04)
			var ax1 := lerpf(inner_x, post_x, float(a_i + 1) * 0.5 - 0.04)
			var axm := (ax0 + ax1) * 0.5
			var lancet := PackedVector2Array([
				Vector2(ax0, -2.0),
				Vector2(ax0, -16.5),
				Vector2(axm, -24.8),
				Vector2(ax1, -16.5),
				Vector2(ax1, -2.0),
			])
			draw_calligraphic_curve(canvas, lancet, 1.75, ink, false)
			canvas.draw_line(Vector2(axm, -24.2), Vector2(axm, -19.5), Color(spec.r, spec.g, spec.b, 0.72), 1.1, true)
		# Upper Gothic spandrel tracery arch under corner gusset
		var spandrel_arch := PackedVector2Array([
			Vector2(post_x - side * 1.5, -38.0),
			Vector2(side * 52.0, -49.0),
			Vector2(side * 43.0, -66.5),
		])
		draw_calligraphic_curve(canvas, spandrel_arch, 2.0, ink, false)
		draw_forged_rivet(canvas, Vector2(post_x, -26.5), 2.0, trim, spec)
		draw_forged_rivet(canvas, Vector2(inner_x, -26.5), 1.8, trim, spec)

	# 4. Crisp hand-inked border & forged rivets on the 132x22 physical deck fascia
	draw_tapered_ink_stroke(canvas, Vector2(-66.0, 0.4), Vector2(66.0, 0.4), 2.2, 2.8, 2.2, ink)
	draw_tapered_ink_stroke(canvas, Vector2(-66.0, 21.6), Vector2(66.0, 21.6), 2.2, 2.8, 2.2, ink)
	canvas.draw_line(Vector2(-64.5, 2.2), Vector2(64.5, 2.2), Color(spec.r, spec.g, spec.b, 0.68), 1.2, true)
	for rx: float in [-55.0, -33.0, -11.0, 11.0, 33.0, 55.0]:
		draw_forged_rivet(canvas, Vector2(rx, 11.0), 2.0, trim, spec)


static func draw_lift_shaft_ink_details(
	canvas: CanvasItem,
	theme_value: String,
	x: float,
	head_y: float,
	cw_x: float,
	cw_y: float,
	wheel_angle: float,
	pal: Dictionary
) -> void:
	var biome := canonical_biome(theme_value)
	_record_pass("lift_shaft", biome)
	var ink := INK_BLACK
	var metal: Color = pal.metal
	var trim: Color = pal.trim
	var spec := trim.lightened(0.28)

	# 1. Headframe girder ink outline & forged bearing pillow-blocks
	draw_tapered_ink_stroke(canvas, Vector2(x - 78.0, head_y - 10.0), Vector2(x + 90.0, head_y - 10.0), 2.0, 2.8, 2.0, ink)
	draw_tapered_ink_stroke(canvas, Vector2(x - 78.0, head_y + 4.0), Vector2(x + 90.0, head_y + 4.0), 2.0, 2.6, 2.0, ink)
	for sx: float in [x - 42.0, x + 42.0, cw_x]:
		var r := 15.0 if sx != cw_x else 11.5
		var wc := Vector2(sx, head_y + 4.0)
		canvas.draw_arc(wc, r + 1.8, 0.0, TAU, 24, ink, 1.9, true)
		canvas.draw_arc(wc, r - 0.8, -PI * 0.82 + wheel_angle * 0.2, -PI * 0.20 + wheel_angle * 0.2, 10, Color(spec.r, spec.g, spec.b, 0.78), 1.4, true)
		draw_forged_rivet(canvas, wc, 2.3, trim, spec)

	# 2. Cast-iron counterweight block hand-inked bevels, clevis eye-bolt & weight ribs
	var cw_rect := Rect2(cw_x - 9.5, cw_y - 17.0, 19.0, 34.0)
	var cw_border := PackedVector2Array([
		cw_rect.position,
		Vector2(cw_rect.end.x, cw_rect.position.y),
		cw_rect.end,
		Vector2(cw_rect.position.x, cw_rect.end.y),
		cw_rect.position,
	])
	draw_calligraphic_curve(canvas, cw_border, 2.1, ink, false)
	# Forged eye-bolt shackle crown
	canvas.draw_arc(Vector2(cw_x, cw_y - 20.5), 4.2, 0.0, TAU, 12, ink, 1.6, true)
	draw_forged_rivet(canvas, Vector2(cw_x - 5.2, cw_y - 12.0), 1.5, metal.lightened(0.15), spec)
	draw_forged_rivet(canvas, Vector2(cw_x + 5.2, cw_y - 12.0), 1.5, metal.lightened(0.15), spec)
	draw_forged_rivet(canvas, Vector2(cw_x - 5.2, cw_y + 12.0), 1.5, metal.lightened(0.15), spec)
	draw_forged_rivet(canvas, Vector2(cw_x + 5.2, cw_y + 12.0), 1.5, metal.lightened(0.15), spec)
	# Specular vertical iron bevel
	canvas.draw_line(Vector2(cw_x - 7.2, cw_y - 14.5), Vector2(cw_x - 7.2, cw_y + 14.5), Color(spec.r, spec.g, spec.b, 0.65), 1.2, true)


# ==============================================================================
# 3. BOSS BELL-GATE (Cast-bronze arch frame, crimson seal knot & twin guardian beasts)
# ==============================================================================

static func draw_boss_gate_ink_details(
	canvas: CanvasItem,
	canonical_theme: String,
	is_exit: bool,
	is_ending: bool,
	w: float,
	top_y: float,
	bot_y: float,
	shimmer: float,
	pal: Dictionary
) -> void:
	var biome := canonical_biome(canonical_theme)
	_record_pass("boss_gate", biome)
	var ink := INK_BLACK
	var crest: Color = pal.crest
	var accent: Color = pal.accent
	var stone_hi: Color = pal.stone_hi
	var bronze := BRONZE_CAST.lerp(crest, 0.34)
	var bronze_hi := BRONZE_SPECULAR.lerp(crest.lightened(0.24), 0.45)

	# Hand-drawn Boss Seal Bell-Gate (A-056: 0=sealed, 1=open) anchored flush on threshold.
	var gate_frame := 1 if is_exit else 0
	var target_h := maxf(80.0, (bot_y + 4.0) - (top_y - 18.0))
	var gate_scale := target_h / 216.0
	var gate_tint := Color.WHITE.lerp(crest.lightened(0.28), 0.14)
	gate_tint.a = 1.0
	if RELIC_ART.draw_anchored(canvas, "A-056", gate_frame, Vector2(0.0, bot_y + 4.0), Vector2(gate_scale, gate_scale), gate_tint, true):
		if not is_exit:
			var knot_c := Vector2(0.0, lerpf(top_y + 38.0, bot_y, 0.56))
			canvas.draw_arc(knot_c, 13.5, 0.0, TAU, 18, Color(CRIMSON_SILK_HI.r, CRIMSON_SILK_HI.g, CRIMSON_SILK_HI.b, 0.24 + 0.16 * shimmer), 1.4)
		else:
			var beam_col := Color(0.92, 0.56, 0.86, 0.22 * shimmer) if is_ending else Color(accent.r, accent.g, accent.b, 0.20 * shimmer)
			canvas.draw_line(Vector2(-w * 0.48, bot_y + 2.0), Vector2(w * 0.48, bot_y + 2.0), beam_col, 2.2)
		return

	# Procedural fallback when texture is unavailable.
	# 1. Cast-bronze Gothic portal frame plates, voussoir joints & calligraphic ink contours
	var outer_frame := PackedVector2Array([
		Vector2(-w - 8.5, bot_y),
		Vector2(-w - 6.5, top_y + 34.0),
		Vector2(-w * 0.62, top_y + 5.5),
		Vector2(0.0, top_y - 11.0),
		Vector2(w * 0.62, top_y + 5.5),
		Vector2(w + 6.5, top_y + 34.0),
		Vector2(w + 8.5, bot_y),
	])
	draw_calligraphic_curve(canvas, outer_frame, 3.2, ink, false)

	var inner_bronze := PackedVector2Array([
		Vector2(-w + 7.5, bot_y - 2.0),
		Vector2(-w + 7.5, top_y + 40.0),
		Vector2(-w * 0.45, top_y + 17.5),
		Vector2(0.0, top_y + 5.5),
		Vector2(w * 0.45, top_y + 17.5),
		Vector2(w - 7.5, top_y + 40.0),
		Vector2(w - 7.5, bot_y - 2.0),
	])
	draw_calligraphic_curve(canvas, inner_bronze, 4.4, bronze, false)
	draw_calligraphic_curve(canvas, inner_bronze, 2.0, ink, false)
	# Metallic specular arc along upper cast-bronze arch molding
	canvas.draw_polyline(
		PackedVector2Array([inner_bronze[1], inner_bronze[2], inner_bronze[3], inner_bronze[4], inner_bronze[5]]),
		Color(bronze_hi.r, bronze_hi.g, bronze_hi.b, 0.72),
		1.25
	)

	# Voussoir stone arch joints & forged corner bronze rivets
	for side: float in [-1.0, 1.0]:
		var j1 := Vector2(side * (w + 1.0), top_y + 22.0)
		var j2 := Vector2(side * (w - 8.0), top_y + 28.0)
		canvas.draw_line(j1, j2, ink, 1.6)
		var k1 := Vector2(side * (w * 0.46), top_y + 3.0)
		var k2 := Vector2(side * (w * 0.36), top_y + 13.0)
		canvas.draw_line(k1, k2, ink, 1.6)
		draw_forged_rivet(canvas, Vector2(side * (w - 2.0), top_y + 36.0), 2.3, bronze, bronze_hi)
		draw_forged_rivet(canvas, Vector2(side * (w - 2.0), bot_y - 18.0), 2.3, bronze, bronze_hi)

	# Apex cast-bronze bell-crown finial above lintel
	var apex := PackedVector2Array([
		Vector2(-6.5, top_y - 9.0),
		Vector2(0.0, top_y - 22.0),
		Vector2(6.5, top_y - 9.0),
	])
	_safe_colored_poly(canvas, apex, bronze)
	draw_calligraphic_curve(canvas, PackedVector2Array([apex[0], apex[1], apex[2]]), 2.0, ink, false)
	draw_forged_rivet(canvas, Vector2(0.0, top_y - 10.5), 2.1, crest, bronze_hi)

	# 2. Twin flanking guardian stone beasts & bell-pestle heraldic reliefs on pilasters
	for side: float in [-1.0, 1.0]:
		var px := side * (w + 1.5)
		var py := -8.0
		_draw_guardian_beast_and_pestle(canvas, biome, Vector2(px, py), side, stone_hi, bronze, bronze_hi, accent, ink)

	# 3. Ceremonial Crimson-Silk Seal Knot across sealed Boss Gate portcullis
	if not is_exit:
		_draw_crimson_seal_knot(canvas, w, top_y, bot_y, shimmer, crest, bronze_hi, ink)
	else:
		# Parted crimson silk ribbons draped cleanly along open doorway jambs
		for side: float in [-1.0, 1.0]:
			var rx := side * (w - 11.0)
			var ribbon := PackedVector2Array([
				Vector2(rx, top_y + 44.0),
				Vector2(rx - side * 3.0, -4.0),
				Vector2(rx - side * 1.0, 26.0),
			])
			draw_calligraphic_curve(canvas, ribbon, 2.8, CRIMSON_SILK)
			draw_calligraphic_curve(canvas, ribbon, 1.2, ink)

	# Lintel medallion hand-inked double bezel & cardinal rivets
	var cy := top_y + 28.0
	canvas.draw_arc(Vector2(0.0, cy), 18.2, 0.0, TAU, 24, ink, 2.0)
	for ang_i in 4:
		var ang := float(ang_i) * PI * 0.5 + PI * 0.25
		draw_forged_rivet(canvas, Vector2(0.0, cy) + Vector2.from_angle(ang) * 17.0, 1.7, bronze, bronze_hi)

	# Threshold step stone hand-inked grounding outline & mortar divisions
	var step_rect := Rect2(-w - 10.0, bot_y - 4.0, (w + 10.0) * 2.0, 8.0)
	var step_outline := PackedVector2Array([
		step_rect.position,
		Vector2(step_rect.end.x, step_rect.position.y),
		step_rect.end,
		Vector2(step_rect.position.x, step_rect.end.y),
	])
	draw_calligraphic_curve(canvas, step_outline, 2.0, ink, false)
	for sx: float in [-26.0, 0.0, 26.0]:
		canvas.draw_line(Vector2(sx, bot_y - 3.5), Vector2(sx, bot_y + 3.5), ink, 1.4)


static func _draw_guardian_beast_and_pestle(
	canvas: CanvasItem,
	biome: String,
	origin: Vector2,
	side: float,
	stone_hi: Color,
	bronze: Color,
	bronze_hi: Color,
	accent: Color,
	ink: Color
) -> void:
	# Facing inward (-side) toward the threshold
	var inward := -side
	# Carved corbel pedestal under the guardian relief
	var plinth := PackedVector2Array([
		origin + Vector2(-side * 5.0, 22.0),
		origin + Vector2(side * 10.0, 22.0),
		origin + Vector2(side * 6.5, 31.0),
		origin + Vector2(-side * 4.0, 31.0),
	])
	_safe_colored_poly(canvas, plinth, stone_hi.darkened(0.18))
	draw_calligraphic_curve(canvas, PackedVector2Array([plinth[0], plinth[1], plinth[2], plinth[3]]), 1.7, ink, false)

	# Vertical ceremonial Bell-Pestle (钟杵) clasped by the guardian beast
	var pestle_x := origin.x + inward * 3.2
	draw_tapered_ink_stroke(canvas, Vector2(pestle_x, origin.y - 16.0), Vector2(pestle_x, origin.y + 21.0), 2.8, 4.8, 6.2, bronze)
	draw_tapered_ink_stroke(canvas, Vector2(pestle_x + inward * 1.4, origin.y - 15.0), Vector2(pestle_x + inward * 1.6, origin.y + 20.0), 1.4, 1.8, 2.0, ink)
	canvas.draw_circle(Vector2(pestle_x, origin.y + 20.0), 3.6, bronze)
	canvas.draw_arc(Vector2(pestle_x, origin.y + 20.0), 3.8, 0.0, TAU, 10, ink, 1.3)
	canvas.draw_line(Vector2(pestle_x - side * 0.8, origin.y - 12.0), Vector2(pestle_x - side * 0.8, origin.y + 16.0), Color(bronze_hi.r, bronze_hi.g, bronze_hi.b, 0.72), 1.1)

	# Sculpted Guardian Stone Beast bust (horned / winged / beetle-lion gargoyle profile)
	var horn_tip := origin + Vector2(side * 10.5, -24.0 if biome in ["obsidian_pilgrim", "silent_crown"] else -19.5)
	var beast_poly := PackedVector2Array([
		origin + Vector2(-side * 3.0, -14.0),
		horn_tip,
		origin + Vector2(side * 11.5, -7.0),
		origin + Vector2(inward * 4.5, -3.5), # snout / mandible facing portal
		origin + Vector2(side * 8.5, 8.0),
		origin + Vector2(side * 7.5, 21.5),
		origin + Vector2(-side * 3.0, 21.5),
	])
	_safe_colored_poly(canvas, beast_poly, stone_hi.darkened(0.06))
	draw_calligraphic_curve(
		canvas,
		PackedVector2Array([beast_poly[0], beast_poly[1], beast_poly[2], beast_poly[3], beast_poly[4], beast_poly[5]]),
		2.0,
		ink,
		false
	)
	# Glowing carved eye slit & brow ridge
	var eye_pos := origin + Vector2(side * 2.5, -8.5)
	canvas.draw_circle(eye_pos, 2.2, ink)
	canvas.draw_circle(eye_pos, 1.3, accent.lightened(0.18))


static func _draw_crimson_seal_knot(
	canvas: CanvasItem,
	w: float,
	top_y: float,
	_bot_y: float,
	shimmer: float,
	crest: Color,
	bronze_hi: Color,
	ink: Color
) -> void:
	var knot_c := Vector2(0.0, -2.0)
	var left_anchor := Vector2(-w + 8.0, top_y + 52.0)
	var right_anchor := Vector2(w - 8.0, top_y + 52.0)
	var low_left := Vector2(-w + 8.0, 28.0)
	var low_right := Vector2(w - 8.0, 28.0)

	# Crossed tensioned crimson silk cords binding the iron portcullis bars
	for pair in [[left_anchor, knot_c], [right_anchor, knot_c], [low_left, knot_c], [low_right, knot_c]]:
		var p_a: Vector2 = pair[0]
		var p_b: Vector2 = pair[1]
		var sag := Vector2(0.0, 3.2)
		var curve := PackedVector2Array([p_a, p_a.lerp(p_b, 0.5) + sag, p_b])
		draw_calligraphic_curve(canvas, curve, 4.4, CRIMSON_SILK_DARK, false)
		draw_calligraphic_curve(canvas, curve, 2.6, CRIMSON_SILK, false)
		canvas.draw_polyline(curve, Color(CRIMSON_SILK_HI.r, CRIMSON_SILK_HI.g, CRIMSON_SILK_HI.b, 0.55 + 0.25 * shimmer), 1.0)

	# Quad-loop traditional ceremonial knot (盘长绯丝封印结) around center seal
	for diag in [Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(-1.0, 1.0), Vector2(1.0, 1.0)]:
		var loop_c := knot_c + Vector2(diag.x * 8.2, diag.y * 6.5)
		canvas.draw_arc(loop_c, 5.2, 0.0, TAU, 14, ink, 3.4)
		canvas.draw_arc(loop_c, 5.2, 0.0, TAU, 14, CRIMSON_SILK, 2.0)

	# Dangling twin crimson silk tassels with gentle breath sway
	var sway_x := (shimmer - 0.55) * 6.0
	for side: float in [-1.0, 1.0]:
		var t_top := knot_c + Vector2(side * 3.8, 7.0)
		var t_mid := knot_c + Vector2(side * 5.6 + sway_x * 0.5, 22.0)
		var t_tip := knot_c + Vector2(side * 6.8 + sway_x, 38.0)
		var tassel := PackedVector2Array([t_top, t_mid, t_tip])
		draw_calligraphic_curve(canvas, tassel, 3.4, ink)
		draw_calligraphic_curve(canvas, tassel, 2.1, CRIMSON_SILK)
		draw_forged_rivet(canvas, t_mid, 1.7, crest, bronze_hi)

	# Central stamped bronze/wax seal medallion locking the knot
	canvas.draw_circle(knot_c, 8.8, ink)
	canvas.draw_circle(knot_c, 7.2, CRIMSON_SILK_DARK.lerp(crest, 0.28))
	canvas.draw_arc(knot_c, 6.2, 0.0, TAU, 16, crest, 1.8)
	# Embossed bell-thread glyph inside seal
	canvas.draw_line(knot_c + Vector2(0.0, -4.2), knot_c + Vector2(0.0, 4.2), bronze_hi, 1.6)
	canvas.draw_line(knot_c + Vector2(-3.6, 0.0), knot_c + Vector2(3.6, 0.0), CRIMSON_SILK_HI, 1.4)


# ==============================================================================
# 4. 1.48x–1.58x PARALLAX SWAYING FOREGROUND PENDANTS (6 Chapters)
# ==============================================================================

static func draw_foreground_pendant(
	canvas: CanvasItem,
	theme_value: String,
	anchor: Vector2,
	length: float,
	sway_angle: float,
	h0: float,
	h1: float,
	core_alpha: float
) -> void:
	if canvas == null or length <= 16.0 or core_alpha <= 0.02:
		return
	var biome := canonical_biome(theme_value)
	_record_pass("pendant", biome)
	var pal: Dictionary = PENDANT_PALETTES.get(biome, PENDANT_PALETTES["moss_cavern"])
	var ink := Color(pal.ink.r, pal.ink.g, pal.ink.b, core_alpha * 0.96)
	var body := Color(pal.body.r, pal.body.g, pal.body.b, core_alpha * 0.92)
	var rim := Color(pal.rim.r, pal.rim.g, pal.rim.b, core_alpha * 0.56)
	var acc := Color(pal.accent.r, pal.accent.g, pal.accent.b, core_alpha * 0.62)

	var clamped_angle := clampf(sway_angle, -0.34, 0.34)
	var dir_mid := Vector2(sin(clamped_angle * 0.58), cos(clamped_angle * 0.58))
	var dir_tip := Vector2(sin(clamped_angle), cos(clamped_angle))
	var perp_tip := Vector2(-dir_tip.y, dir_tip.x)
	var mid_pt := anchor + dir_mid * (length * 0.48)
	var end_pt := mid_pt + dir_tip * (length * 0.52)

	# Upper proscenium mounting ring
	canvas.draw_circle(anchor + Vector2(0.0, 3.0), 4.8, ink)
	canvas.draw_arc(anchor + Vector2(0.0, 4.5), 3.6, 0.0, TAU, 10, rim, 1.3, true)

	match biome:
		"moss_cavern":
			# 苔庭古钟绳与断链: thick braided bell-hemp rope + broken bronze chain links & moss wisps
			draw_calligraphic_curve(canvas, PackedVector2Array([anchor, mid_pt, end_pt]), 5.8, ink)
			canvas.draw_polyline(PackedVector2Array([anchor, mid_pt, end_pt]), rim, 1.4, true)
			# Rope knot & broken bronze ring shackle at tip
			canvas.draw_circle(mid_pt, 4.6, ink)
			canvas.draw_arc(mid_pt, 3.4, -0.4, 2.5, 8, rim, 1.3, true)
			canvas.draw_arc(end_pt + dir_tip * 6.0, 6.2, 0.25, PI * 1.65, 12, ink, 3.6, true)
			canvas.draw_arc(end_pt + dir_tip * 6.0, 6.2, 0.35, PI * 1.55, 10, acc, 1.3, true)
			# Trailing moss strand off mid-knot
			var moss_tip := mid_pt + dir_tip * 18.0 + perp_tip * (4.0 if h0 > 0.5 else -4.0)
			draw_tapered_ink_stroke(canvas, mid_pt, moss_tip, 2.8, 1.8, 0.5, rim)

		"rain_foundry":
			# 雨渠滴水铜灯笼: articulated iron link chain + verdigris hexagonal storm lantern & drip bead
			_draw_articulated_chain(canvas, anchor, end_pt, 5, ink, rim)
			var lc := end_pt + dir_tip * 14.0
			var roof := PackedVector2Array([
				lc - dir_tip * 12.0 - perp_tip * 11.0,
				lc - dir_tip * 17.5,
				lc - dir_tip * 12.0 + perp_tip * 11.0,
			])
			_safe_colored_poly(canvas, roof, ink)
			var cage := PackedVector2Array([
				lc - dir_tip * 11.5 - perp_tip * 8.2,
				lc - dir_tip * 11.5 + perp_tip * 8.2,
				lc + dir_tip * 9.5 + perp_tip * 6.2,
				lc + dir_tip * 13.0,
				lc + dir_tip * 9.5 - perp_tip * 6.2,
			])
			_safe_colored_poly(canvas, cage, body)
			draw_calligraphic_curve(canvas, PackedVector2Array([cage[0], cage[1], cage[2], cage[3], cage[4], cage[0]]), 2.2, ink, false)
			canvas.draw_line(cage[1], cage[2], rim, 1.2, true)
			canvas.draw_circle(lc - dir_tip * 1.0, 5.2, Color(acc.r, acc.g, acc.b, acc.a * 0.34))
			canvas.draw_circle(lc - dir_tip * 1.0, 2.3, acc)
			# Hanging water droplet at lantern bottom cusp
			var drop_c := lc + dir_tip * (16.5 + h1 * 2.5)
			canvas.draw_circle(drop_c, 2.0, acc)

		"salt_archive":
			# 书库悬垂羊皮卷轴吊篮: twin brass chains + wrought cradle holding rolled parchment scrolls & wax tag
			draw_calligraphic_curve(canvas, PackedVector2Array([anchor, mid_pt, end_pt]), 3.2, ink, false)
			canvas.draw_line(anchor, end_pt, rim, 1.1, true)
			var bc := end_pt + dir_tip * 11.0
			# Yoke arms
			canvas.draw_line(end_pt, bc - perp_tip * 12.0 - dir_tip * 2.0, ink, 2.0, true)
			canvas.draw_line(end_pt, bc + perp_tip * 12.0 - dir_tip * 2.0, ink, 2.0, true)
			var basket := PackedVector2Array([
				bc - perp_tip * 13.0 - dir_tip * 2.0,
				bc + perp_tip * 13.0 - dir_tip * 2.0,
				bc + perp_tip * 9.5 + dir_tip * 10.0,
				bc - perp_tip * 9.5 + dir_tip * 10.0,
			])
			_safe_colored_poly(canvas, basket, body)
			draw_calligraphic_curve(canvas, PackedVector2Array([basket[0], basket[1], basket[2], basket[3], basket[0]]), 2.2, ink, false)
			# Rolled scroll cylinder tops peeking from cradle
			for s_off: float in [-6.5, 0.0, 6.5]:
				var sc := bc + perp_tip * s_off - dir_tip * 3.2
				canvas.draw_circle(sc, 3.6, ink)
				canvas.draw_circle(sc, 2.3, rim.lightened(0.18))
			# Hanging crimson wax seal tag
			var tag_end := bc + dir_tip * 21.0 + perp_tip * 2.0
			canvas.draw_line(bc + dir_tip * 10.0, tag_end, ink, 1.4, true)
			canvas.draw_circle(tag_end, 3.2, acc)
			canvas.draw_arc(tag_end, 3.4, 0.0, TAU, 8, ink, 1.1, true)

		"string_greenhouse":
			# 温室垂藤花茧: sinuous woody vine + thorns + silk-veined botanical flower cocoon pod
			var vine_pts := PackedVector2Array([
				anchor,
				anchor.lerp(mid_pt, 0.5) + perp_tip * 3.5,
				mid_pt - perp_tip * 2.5,
				end_pt,
			])
			draw_calligraphic_curve(canvas, vine_pts, 4.2, ink)
			canvas.draw_polyline(vine_pts, rim, 1.2, true)
			# Small leaf bract on stem
			var leaf := PackedVector2Array([
				mid_pt,
				mid_pt + perp_tip * 9.5 + dir_tip * 2.0,
				mid_pt + perp_tip * 4.0 + dir_tip * 8.0,
			])
			_safe_colored_poly(canvas, leaf, body)
			draw_calligraphic_curve(canvas, PackedVector2Array([leaf[0], leaf[1], leaf[2]]), 1.5, ink, false)
			# Tapered flower cocoon pod at tip
			var pod_c := end_pt + dir_tip * 14.0
			var pod := PackedVector2Array([
				end_pt,
				pod_c - dir_tip * 3.0 + perp_tip * 8.5,
				pod_c + dir_tip * 7.0 + perp_tip * 5.5,
				pod_c + dir_tip * 17.0,
				pod_c + dir_tip * 7.0 - perp_tip * 5.5,
				pod_c - dir_tip * 3.0 - perp_tip * 8.5,
			])
			_safe_colored_poly(canvas, pod, body)
			draw_calligraphic_curve(canvas, PackedVector2Array([pod[0], pod[1], pod[2], pod[3], pod[4], pod[5], pod[0]]), 2.2, ink, false)
			canvas.draw_line(end_pt + dir_tip * 3.0, pod_c + dir_tip * 13.0, acc, 1.4, true)

		"obsidian_pilgrim":
			# 黑曜余烬香炉吊链: spiked black-iron chain + angular basalt thurible censer with ember slits
			_draw_articulated_chain(canvas, anchor, end_pt, 5, ink, rim)
			var cc := end_pt + dir_tip * 14.0
			var censer := PackedVector2Array([
				end_pt,
				cc - dir_tip * 3.0 + perp_tip * 11.5,
				cc + dir_tip * 4.0 + perp_tip * 8.5,
				cc + dir_tip * 18.0,
				cc + dir_tip * 4.0 - perp_tip * 8.5,
				cc - dir_tip * 3.0 - perp_tip * 11.5,
			])
			_safe_colored_poly(canvas, censer, body)
			draw_calligraphic_curve(canvas, PackedVector2Array([censer[0], censer[1], censer[2], censer[3], censer[4], censer[5], censer[0]]), 2.4, ink, false)
			# Glowing ember vents inside obsidian censer belly
			for v_off: float in [-3.8, 0.0, 3.8]:
				var vp := cc + perp_tip * v_off
				canvas.draw_line(vp - dir_tip * 2.5, vp + dir_tip * 4.5, acc, 1.6, true)

		"silent_crown":
			# 王冠银丝钟摆: taut silver-thread suspension + pale-bone & crimson-core chronometer pendulum bob
			canvas.draw_line(anchor - Vector2(2.2, 0.0), end_pt - perp_tip * 1.4, ink, 2.2, true)
			canvas.draw_line(anchor + Vector2(2.2, 0.0), end_pt + perp_tip * 1.4, ink, 2.2, true)
			canvas.draw_line(anchor, end_pt, rim, 1.2, true)
			var pc := end_pt + dir_tip * 13.0
			canvas.draw_circle(pc, 9.8, ink)
			canvas.draw_circle(pc, 7.6, body)
			canvas.draw_arc(pc, 7.6, -PI * 0.75, PI * 0.35, 14, rim, 1.5, true)
			# Long needle spear below pendulum bob
			draw_tapered_ink_stroke(canvas, pc + dir_tip * 8.0, pc + dir_tip * 25.0, 4.2, 2.2, 0.6, ink)
			canvas.draw_line(pc + dir_tip * 8.0, pc + dir_tip * 22.0, rim, 1.1, true)
			canvas.draw_circle(pc, 2.8, acc)


static func _draw_articulated_chain(
	canvas: CanvasItem,
	p0: Vector2,
	p1: Vector2,
	links: int,
	ink: Color,
	rim: Color
) -> void:
	var n := maxi(3, links)
	for i in n:
		var a := p0.lerp(p1, float(i) / float(n))
		var b := p0.lerp(p1, float(i + 1) / float(n))
		var w := 4.4 if (i % 2 == 0) else 2.6
		draw_tapered_ink_stroke(canvas, a, b, w * 0.85, w, w * 0.85, ink)
		if i % 2 == 0:
			canvas.draw_line(a.lerp(b, 0.22), a.lerp(b, 0.78), rim, 1.1, true)
