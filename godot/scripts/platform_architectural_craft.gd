extends Node2D
## R4 four-layer Silksong-style architectural platform craft:
##   1. Walkable tread micro-relief (broken mossy teeth, rivets, gilded book-edges,
##      sprouting root-buds, knapped obsidian shards, bone-and-gold filigree);
##   2. End-cap corner corbels & slice-join keystones (eliminates hard vertical cuts);
##   3. Under-lip overhang shadow & recessed belly AO wash;
##   4. Compact biome-signature pendants tucked under the corbel haunches (strictly
##      bounded so they never intrude into passages below or TreeCrownBranchFlex).
## Pure custom _draw() Node2D with zero Polygon2D or child nodes.

const CRAFT_STYLES := {
	"moss_cavern": "moss_stone_teeth",
	"rain_foundry": "foundry_riveted_lip",
	"salt_archive": "archive_gilded_spine",
	"string_greenhouse": "greenhouse_root_shoots",
	"obsidian_pilgrim": "obsidian_shattered_edge",
	"silent_crown": "crown_bone_filigree",
}

const PALETTES := {
	"moss_cavern": {
		"ink": Color("0d2224"),
		"lip": Color("93b578"),
		"highlight": Color("cde3af"),
		"trim": Color("8e7448"),
		"trim_hi": Color("c7aa70"),
		"pendant": Color("9b8252"),
		"accent": Color("7da65d"),
	},
	"rain_foundry": {
		"ink": Color("0d1f28"),
		"lip": Color("7d9898"),
		"highlight": Color("baded9"),
		"trim": Color("5f7378"),
		"trim_hi": Color("a5bfbe"),
		"pendant": Color("83c7cf"),
		"accent": Color("9e7854"),
	},
	"salt_archive": {
		"ink": Color("241d2b"),
		"lip": Color("dfd4c3"),
		"highlight": Color("f7f1e3"),
		"trim": Color("a88952"),
		"trim_hi": Color("dec48c"),
		"pendant": Color("9e3544"),
		"accent": Color("cbb382"),
	},
	"string_greenhouse": {
		"ink": Color("11281e"),
		"lip": Color("88b36c"),
		"highlight": Color("cce8a7"),
		"trim": Color("6e593e"),
		"trim_hi": Color("a88c64"),
		"pendant": Color("de8b95"),
		"accent": Color("9fc977"),
	},
	"obsidian_pilgrim": {
		"ink": Color("181321"),
		"lip": Color("6b5975"),
		"highlight": Color("c8aeb8"),
		"trim": Color("3f3647"),
		"trim_hi": Color("8d7a94"),
		"pendant": Color("e27438"),
		"accent": Color("b85d43"),
	},
	"silent_crown": {
		"ink": Color("171c2b"),
		"lip": Color("cfd6e6"),
		"highlight": Color("f2f5fc"),
		"trim": Color("b89e67"),
		"trim_hi": Color("e6d29e"),
		"pendant": Color("b83348"),
		"accent": Color("d8c089"),
	},
}

var dimensions := Vector2.ZERO
var theme_id := "moss_cavern"
var platform_id := ""
var material_name := ""
var one_way := false
var visual_bottom := 0.0
var join_xs: PackedFloat32Array = PackedFloat32Array()


static func attach(
	parent: Node2D,
	theme: String,
	platform_name: String,
	size_value: Vector2,
	mat_name: String,
	is_one_way: bool,
	joins: PackedFloat32Array,
	vis_bottom: float
) -> Node2D:
	var craft := new()
	craft.name = "PlatformArchitecturalCraft"
	craft.dimensions = size_value
	craft.theme_id = theme
	craft.platform_id = platform_name
	craft.material_name = mat_name
	craft.one_way = is_one_way
	craft.join_xs = joins
	craft.visual_bottom = vis_bottom
	craft.z_index = -1
	parent.add_child(craft)
	return craft


func craft_style() -> String:
	return String(CRAFT_STYLES.get(theme_id, "moss_stone_teeth"))


func is_vertical_barrier() -> bool:
	var lower := material_name.to_lower()
	if lower.contains("wall"):
		return true
	return dimensions.y > dimensions.x * 1.4 and dimensions.x <= 72.0


func max_pendant_drop() -> float:
	if one_way or is_vertical_barrier() or dimensions.x < 76.0 or dimensions.y < 14.0:
		return 0.0
	var haunch_y := minf(dimensions.y * 0.66, 17.0)
	return haunch_y + 10.5


func _draw() -> void:
	if dimensions.x < 18.0 or dimensions.y < 6.0:
		return
	var pal: Dictionary = PALETTES.get(theme_id, PALETTES["moss_cavern"])
	var ink: Color = pal["ink"]
	var lip: Color = pal["lip"]
	var hi: Color = pal["highlight"]
	var trim: Color = pal["trim"]
	var trim_hi: Color = pal["trim_hi"]
	var pendant: Color = pal["pendant"]
	var accent: Color = pal["accent"]

	var half := dimensions * 0.5
	var left := -half.x
	var right := half.x
	var top := -half.y

	if is_vertical_barrier():
		_draw_vertical_clasps(left, right, top, half.y, ink, trim, trim_hi)
		return

	if one_way:
		_draw_one_way_accents(left, right, top, ink, lip, hi, trim, trim_hi)
		return

	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s|%s|%s|r4_craft" % [theme_id, platform_id, material_name])

	# 1. Soft under-lip overhang shadow & subtle lower belly depth band.
	_draw_lip_and_belly_shadow(left, right, top, half, ink)

	# 2. Masonry / metalwork splice clasps over any split-cap or body joins.
	for jx in join_xs:
		if absf(jx) < half.x - 10.0:
			_draw_join_keystone(jx, top, dimensions.y, ink, lip, hi, trim, trim_hi, accent)

	# 3. End-cap corner corbels wrapping both left and right cuts.
	_draw_end_corbels(left, right, top, half, ink, lip, hi, trim, trim_hi, accent)

	# 4. Walkable top tread micro-relief (broken stones, rivets, spines, buds, shards, bone).
	_draw_top_tread_relief(left, right, top, rng, ink, lip, hi, trim, trim_hi, pendant, accent)

	# 5. Compact biome-signature pendants tucked under the corbel haunches.
	if dimensions.x >= 76.0 and dimensions.y >= 14.0:
		_draw_corbel_pendants(left, right, top, rng, ink, trim, trim_hi, pendant, accent)


func _draw_vertical_clasps(left: float, right: float, top: float, bottom: float, ink: Color, trim: Color, trim_hi: Color) -> void:
	var cap_h := minf(10.0, (bottom - top) * 0.12)
	for y_anchor: float in [top + 2.0, bottom - cap_h - 2.0]:
		draw_rect(Rect2(left + 1.0, y_anchor, right - left - 2.0, cap_h), Color(ink, 0.72))
		draw_line(Vector2(left + 2.0, y_anchor + 1.2), Vector2(right - 2.0, y_anchor + 1.2), Color(trim_hi, 0.62), 1.4, true)
		draw_circle(Vector2(left + 6.0, y_anchor + cap_h * 0.5), 1.5, Color(trim, 0.85))
		draw_circle(Vector2(right - 6.0, y_anchor + cap_h * 0.5), 1.5, Color(trim, 0.85))


func _draw_one_way_accents(left: float, right: float, top: float, ink: Color, lip: Color, hi: Color, trim: Color, trim_hi: Color) -> void:
	# Never draw a continuous line at top (WalkableEdge owns the single top rim);
	# only wrap the raw left/right tips and any slice join with inked clasps.
	var inset := minf(2.5, dimensions.x * 0.04)
	var cap_w := minf(7.5, dimensions.x * 0.12)
	var cap_h := minf(5.4, dimensions.y * 0.30)
	for side: float in [-1.0, 1.0]:
		var outer := side * (dimensions.x * 0.5 - inset)
		var inner := outer - side * cap_w
		var poly := PackedVector2Array([
			Vector2(outer, top + 0.6),
			Vector2(inner, top + 0.6),
			Vector2(inner + side * 1.8, top + cap_h),
			Vector2(outer - side * 1.0, top + cap_h * 0.72),
		])
		draw_colored_polygon(poly, Color(ink, 0.78))
		draw_circle(Vector2(outer - side * (cap_w * 0.45), top + cap_h * 0.48), 1.15, Color(trim_hi, 0.72))
	for jx in join_xs:
		if absf(jx) < dimensions.x * 0.5 - 10.0:
			draw_rect(Rect2(jx - 2.0, top + 0.8, 4.0, minf(4.8, dimensions.y * 0.26)), Color(ink, 0.72))
			draw_line(Vector2(jx, top + 1.0), Vector2(jx, top + minf(4.4, dimensions.y * 0.24)), Color(trim_hi, 0.68), 1.2, true)
	# Subtle spaced pinheads right along the deck without forming a second rim line.
	if dimensions.x >= 96.0:
		var count := mini(4, maxi(2, int(floor(dimensions.x / 68.0))))
		var span := dimensions.x - cap_w * 2.8
		for i in count:
			var px := left + cap_w * 1.4 + span * ((float(i) + 0.5) / float(count))
			draw_circle(Vector2(px, top + 2.4), 1.1, Color(lip if theme_id == "string_greenhouse" else trim_hi, 0.68))


func _draw_lip_and_belly_shadow(left: float, right: float, top: float, half: Vector2, ink: Color) -> void:
	var inset := minf(6.0, half.x * 0.12)
	var shadow_h := minf(7.5, dimensions.y * 0.36)
	var p0 := Vector2(left + inset, top + 2.2)
	var p1 := Vector2(right - inset, top + 2.2)
	var p2 := Vector2(right - inset - 3.0, top + 2.2 + shadow_h)
	var p3 := Vector2(left + inset + 3.0, top + 2.2 + shadow_h)
	var top_col := Color(ink, 0.40)
	var bot_col := Color(ink, 0.0)
	draw_polygon(PackedVector2Array([p0, p1, p2, p3]), PackedColorArray([top_col, top_col, bot_col, bot_col]))
	if dimensions.y >= 56.0:
		# Deep stone piers receive a soft grounded belly gradient near their lower chamfer.
		var belly_top := half.y - minf(22.0, dimensions.y * 0.28)
		var b_in := minf(12.0, half.x * 0.16)
		var bp0 := Vector2(left + b_in, belly_top)
		var bp1 := Vector2(right - b_in, belly_top)
		var bp2 := Vector2(right - b_in - 4.0, half.y - 2.0)
		var bp3 := Vector2(left + b_in + 4.0, half.y - 2.0)
		draw_polygon(
			PackedVector2Array([bp0, bp1, bp2, bp3]),
			PackedColorArray([Color(ink, 0.0), Color(ink, 0.0), Color(ink, 0.34), Color(ink, 0.34)]
		))


func _draw_join_keystone(jx: float, top: float, height: float, ink: Color, lip: Color, hi: Color, trim: Color, trim_hi: Color, accent: Color) -> void:
	var kh := minf(16.0, height * 0.62)
	match theme_id:
		"rain_foundry":
			draw_rect(Rect2(jx - 3.2, top + 0.6, 6.4, kh), Color(ink, 0.84))
			draw_rect(Rect2(jx - 2.2, top + 1.2, 4.4, kh - 1.4), Color(trim, 0.82))
			draw_line(Vector2(jx - 2.0, top + 1.4), Vector2(jx + 2.0, top + 1.4), Color(hi, 0.85), 1.3, true)
			draw_circle(Vector2(jx, top + 4.2), 1.2, Color(trim_hi, 0.90))
			if kh >= 10.0:
				draw_circle(Vector2(jx, top + kh - 3.0), 1.2, Color(trim_hi, 0.85))
		"salt_archive":
			var kp := PackedVector2Array([
				Vector2(jx - 4.2, top + 0.4),
				Vector2(jx + 4.2, top + 0.4),
				Vector2(jx + 2.6, top + kh),
				Vector2(jx, top + kh + 2.2),
				Vector2(jx - 2.6, top + kh),
			])
			draw_colored_polygon(kp, Color(ink, 0.82))
			draw_polyline(PackedVector2Array([kp[0], kp[1], kp[2], kp[3], kp[4], kp[0]]), Color(trim_hi, 0.84), 1.2, true)
			draw_circle(Vector2(jx, top + kh * 0.48), 1.4, Color(hi, 0.88))
		"string_greenhouse":
			draw_polyline(PackedVector2Array([
				Vector2(jx - 3.5, top + 0.6),
				Vector2(jx + 1.8, top + kh * 0.45),
				Vector2(jx - 1.6, top + kh),
			]), Color(ink, 0.78), 2.8, true)
			draw_polyline(PackedVector2Array([
				Vector2(jx + 3.0, top + 0.8),
				Vector2(jx - 1.5, top + kh * 0.52),
				Vector2(jx + 1.8, top + kh * 0.92),
			]), Color(trim_hi, 0.78), 1.5, true)
			draw_circle(Vector2(jx - 1.0, top + 1.2), 1.8, Color(accent, 0.88))
		"obsidian_pilgrim":
			var op := PackedVector2Array([
				Vector2(jx - 4.0, top + 0.5),
				Vector2(jx + 4.0, top + 0.5),
				Vector2(jx + 1.8, top + kh),
				Vector2(jx - 2.4, top + kh * 0.86),
			])
			draw_colored_polygon(op, Color(ink, 0.88))
			draw_line(Vector2(jx - 3.2, top + 1.2), Vector2(jx + 3.2, top + 1.2), Color(hi, 0.78), 1.3, true)
			draw_line(Vector2(jx - 0.5, top + 3.0), Vector2(jx + 0.6, top + kh * 0.75), Color(accent, 0.72), 1.2, true)
		"silent_crown":
			var cp := PackedVector2Array([
				Vector2(jx - 3.6, top + 0.4),
				Vector2(jx + 3.6, top + 0.4),
				Vector2(jx + 1.4, top + kh),
				Vector2(jx, top + kh + 2.6),
				Vector2(jx - 1.4, top + kh),
			])
			draw_colored_polygon(cp, Color(ink, 0.84))
			draw_line(Vector2(jx, top + 1.0), Vector2(jx, top + kh + 1.4), Color(trim_hi, 0.88), 1.4, true)
			draw_line(Vector2(jx - 2.6, top + 4.5), Vector2(jx + 2.6, top + 6.2), Color(accent, 0.85), 1.2, true)
		_:
			var mp := PackedVector2Array([
				Vector2(jx - 4.4, top + 0.5),
				Vector2(jx + 4.4, top + 0.5),
				Vector2(jx + 2.8, top + kh),
				Vector2(jx - 2.8, top + kh),
			])
			draw_colored_polygon(mp, Color(ink, 0.80))
			draw_colored_polygon(PackedVector2Array([
				Vector2(jx - 3.2, top + 1.2),
				Vector2(jx + 3.2, top + 1.2),
				Vector2(jx + 2.0, top + kh - 1.2),
				Vector2(jx - 2.0, top + kh - 1.2),
			]), Color(trim, 0.74))
			draw_line(Vector2(jx - 3.2, top + 1.2), Vector2(jx + 3.2, top + 1.2), Color(hi, 0.85), 1.4, true)


func _draw_end_corbels(left: float, right: float, top: float, half: Vector2, ink: Color, lip: Color, hi: Color, trim: Color, trim_hi: Color, accent: Color) -> void:
	var pad := minf(4.5, half.x * 0.08)
	var cap_w := clampf(dimensions.x * 0.085, 6.5, 12.0)
	var cap_h := clampf(dimensions.y * 0.66, 11.0, 20.0)
	for side: float in [-1.0, 1.0]:
		var outer := side * (half.x - pad)
		var inner := outer - side * cap_w
		var mid_x := outer - side * (cap_w * 0.48)
		var corbel := PackedVector2Array([
			Vector2(outer, top + 0.5),
			Vector2(inner, top + 0.5),
			Vector2(inner + side * (cap_w * 0.22), top + 4.8),
			Vector2(mid_x, top + cap_h),
			Vector2(outer - side * 1.4, top + cap_h * 0.60),
		])
		draw_colored_polygon(corbel, Color(ink, 0.86))
		var inner_corbel := PackedVector2Array([
			Vector2(outer - side * 1.0, top + 1.5),
			Vector2(inner + side * 1.2, top + 1.5),
			Vector2(mid_x, top + cap_h - 1.8),
			Vector2(outer - side * 1.6, top + cap_h * 0.54),
		])
		draw_colored_polygon(inner_corbel, Color(trim.darkened(0.24), 0.76))
		draw_line(Vector2(inner + side * 1.2, top + 1.1), Vector2(outer - side * 1.0, top + 1.1), Color(hi, 0.54), 1.25, true)
		match theme_id:
			"rain_foundry":
				draw_circle(Vector2(outer - side * 3.6, top + 4.4), 1.3, Color(trim_hi, 0.84))
				draw_circle(Vector2(outer - side * 3.6, top + cap_h * 0.52), 1.2, Color(trim_hi, 0.76))
			"salt_archive":
				draw_line(Vector2(inner + side * 1.5, top + 3.4), Vector2(outer - side * 1.8, top + 3.4), Color(trim_hi, 0.80), 1.2, true)
				draw_circle(Vector2(mid_x, top + 6.2), 1.25, Color(hi, 0.80))
			"string_greenhouse":
				draw_polyline(PackedVector2Array([
					Vector2(outer - side * 1.6, top + 0.6),
					Vector2(outer + side * 1.2, top - 1.8),
					Vector2(outer - side * 3.8, top - 1.0),
				]), Color(accent, 0.84), 1.4, true)
			"obsidian_pilgrim":
				draw_line(Vector2(outer - side * 2.0, top + 2.2), Vector2(mid_x, top + cap_h - 2.0), Color(accent, 0.68), 1.2, true)
			"silent_crown":
				draw_line(Vector2(outer - side * 1.5, top + 3.8), Vector2(inner + side * 2.0, top + 5.0), Color(accent, 0.82), 1.2, true)
				draw_circle(Vector2(outer - side * 3.0, top + 2.6), 1.2, Color(trim_hi, 0.84))
			_:
				draw_line(Vector2(inner + side * 1.4, top + 3.6), Vector2(outer - side * 1.6, top + 3.6), Color(trim_hi, 0.72), 1.2, true)
				draw_circle(Vector2(outer - side * 3.4, top + 6.0), 1.2, Color(lip, 0.76))


func _draw_top_tread_relief(
	left: float,
	right: float,
	top: float,
	rng: RandomNumberGenerator,
	ink: Color,
	lip: Color,
	hi: Color,
	trim: Color,
	trim_hi: Color,
	pendant: Color,
	accent: Color
) -> void:
	var margin := minf(12.0, dimensions.x * 0.14)
	var span := (right - margin) - (left + margin)
	if span <= 8.0:
		return
	var step := 30.0
	var count := maxi(2, int(round(span / step)))
	var seg_w := span / float(count)

	for i in count:
		var x0 := left + margin + float(i) * seg_w
		var x1 := x0 + seg_w
		var gap := rng.randf_range(1.6, 3.6)
		var sx0 := x0 + gap * 0.5
		var sx1 := x1 - gap * 0.5
		if sx1 - sx0 < 4.0:
			continue
		var xm := (sx0 + sx1) * 0.5

		match theme_id:
			"moss_cavern":
				# Chiseled stone tooth + soft moss crest & occasional tiny clover sprout.
				var tooth_h := rng.randf_range(1.8, 3.0)
				draw_rect(Rect2(sx0, top - 0.8, sx1 - sx0, tooth_h + 1.2), Color(ink, 0.62))
				draw_line(Vector2(sx0 + 0.8, top - 0.3), Vector2(sx1 - 0.8, top - 0.3), Color(lip, 0.86), 2.0, true)
				draw_line(Vector2(sx0 + 1.5, top - 1.0), Vector2(sx0 + (sx1 - sx0) * 0.62, top - 1.0), Color(hi, 0.78), 1.1, true)
				if rng.randf() < 0.42:
					var bx := xm + rng.randf_range(-4.0, 4.0)
					draw_line(Vector2(bx, top - 0.5), Vector2(bx - 2.2, top - 2.8), Color(accent, 0.88), 1.3, true)
					draw_line(Vector2(bx, top - 0.5), Vector2(bx + 2.0, top - 2.4), Color(hi, 0.82), 1.1, true)

			"rain_foundry":
				# Beveled wet-steel tread plate + specular water film + dome rivets.
				draw_rect(Rect2(sx0, top - 0.5, sx1 - sx0, 3.0), Color(ink, 0.68))
				draw_line(Vector2(sx0 + 0.6, top + 0.1), Vector2(sx1 - 0.6, top + 0.1), Color(lip, 0.84), 1.8, true)
				draw_line(Vector2(sx0 + 1.4, top - 0.6), Vector2(xm + 3.0, top - 0.6), Color(hi, 0.88), 1.2, true)
				var rpos := Vector2(xm, top + 2.8)
				draw_circle(rpos, 1.7, Color(ink, 0.85))
				draw_circle(rpos + Vector2(-0.2, -0.2), 1.1, Color(trim_hi, 0.90))

			"salt_archive":
				# Chamfered salt-marble slab + gilded book-spine inlay rule & diamond stud.
				draw_line(Vector2(sx0, top + 0.2), Vector2(sx1, top + 0.2), Color(lip, 0.88), 2.1, true)
				draw_line(Vector2(sx0 + 1.0, top - 0.7), Vector2(sx1 - 2.0, top - 0.7), Color(hi, 0.90), 1.1, true)
				draw_line(Vector2(sx0 + 2.0, top + 2.5), Vector2(sx1 - 2.0, top + 2.5), Color(trim_hi, 0.76), 1.2, true)
				if i % 2 == 0:
					draw_colored_polygon(PackedVector2Array([
						Vector2(xm, top + 0.8),
						Vector2(xm + 2.0, top + 2.5),
						Vector2(xm, top + 4.2),
						Vector2(xm - 2.0, top + 2.5),
					]), Color(trim_hi, 0.88))

			"string_greenhouse":
				# Braided root/moss cushion + twin tender leaf shoots & blossom speck.
				draw_polyline(PackedVector2Array([
					Vector2(sx0, top + 0.4),
					Vector2(xm, top - 0.9),
					Vector2(sx1, top + 0.3),
				]), Color(lip, 0.88), 2.2, true)
				draw_line(Vector2(sx0 + 2.0, top - 0.6), Vector2(xm + 2.0, top - 1.2), Color(hi, 0.82), 1.1, true)
				if rng.randf() < 0.50:
					var lx := xm + rng.randf_range(-5.0, 5.0)
					draw_line(Vector2(lx, top - 0.4), Vector2(lx - 2.6, top - 3.0), Color(accent, 0.90), 1.4, true)
					draw_line(Vector2(lx, top - 0.4), Vector2(lx + 2.4, top - 2.5), Color(hi, 0.84), 1.2, true)
					if rng.randf() < 0.45:
						draw_circle(Vector2(lx + 0.4, top - 2.6), 1.35, Color(pendant, 0.90))

			"obsidian_pilgrim":
				# Knapped obsidian shard bevel + razor edge glint + subtle ember fissure.
				var peak_x := lerpf(sx0 + 2.0, sx1 - 2.0, rng.randf_range(0.3, 0.7))
				draw_colored_polygon(PackedVector2Array([
					Vector2(sx0, top + 1.8),
					Vector2(peak_x, top - 1.1),
					Vector2(sx1, top + 1.6),
					Vector2(sx1 - 1.5, top + 3.2),
					Vector2(sx0 + 1.5, top + 3.2),
				]), Color(ink, 0.82))
				draw_polyline(PackedVector2Array([
					Vector2(sx0 + 0.5, top + 0.8),
					Vector2(peak_x, top - 0.8),
					Vector2(sx1 - 0.5, top + 0.7),
				]), Color(hi, 0.80), 1.3, true)
				if rng.randf() < 0.38:
					draw_line(Vector2(peak_x, top + 0.8), Vector2(peak_x + rng.randf_range(-2.5, 2.5), top + 4.4), Color(pendant, 0.78), 1.15, true)

			"silent_crown":
				# Carved ivory crown-lip + fine gold filigree & crimson silk stitch knot.
				draw_line(Vector2(sx0, top + 0.1), Vector2(sx1, top + 0.1), Color(lip, 0.90), 2.0, true)
				draw_line(Vector2(sx0 + 1.2, top - 0.7), Vector2(sx1 - 1.2, top - 0.7), Color(hi, 0.92), 1.15, true)
				draw_line(Vector2(sx0 + 2.2, top + 2.4), Vector2(sx1 - 2.2, top + 2.4), Color(trim_hi, 0.80), 1.15, true)
				if i % 2 == 1 or count <= 2:
					draw_line(Vector2(xm - 1.6, top + 0.6), Vector2(xm + 1.6, top + 3.4), Color(pendant, 0.88), 1.25, true)
					draw_circle(Vector2(xm, top - 0.9), 1.15, Color(trim_hi, 0.90))


func _draw_corbel_pendants(
	left: float,
	right: float,
	top: float,
	rng: RandomNumberGenerator,
	ink: Color,
	trim: Color,
	trim_hi: Color,
	pendant: Color,
	accent: Color
) -> void:
	var anchor_inset := clampf(dimensions.x * 0.11, 9.0, 18.0)
	var haunch_y := top + minf(dimensions.y * 0.66, 17.0)
	var sides := PackedFloat32Array([-1.0, 1.0]) if dimensions.x >= 132.0 else (PackedFloat32Array([-1.0]) if rng.randf() < 0.5 else PackedFloat32Array([1.0]))

	for side: float in sides:
		var ax := (side * dimensions.x * 0.5) - side * anchor_inset
		var drop := rng.randf_range(7.2, 10.2)
		match theme_id:
			"moss_cavern":
				# Miniature bronze bell-lug & clapper ring.
				draw_line(Vector2(ax, haunch_y), Vector2(ax, haunch_y + 3.2), Color(ink, 0.85), 1.6, true)
				var bell := PackedVector2Array([
					Vector2(ax - 2.2, haunch_y + 3.0),
					Vector2(ax + 2.2, haunch_y + 3.0),
					Vector2(ax + 3.4, haunch_y + drop - 1.4),
					Vector2(ax - 3.4, haunch_y + drop - 1.4),
				])
				draw_colored_polygon(bell, Color(ink, 0.88))
				draw_colored_polygon(PackedVector2Array([
					Vector2(ax - 1.5, haunch_y + 3.6),
					Vector2(ax + 1.5, haunch_y + 3.6),
					Vector2(ax + 2.5, haunch_y + drop - 2.0),
					Vector2(ax - 2.5, haunch_y + drop - 2.0),
				]), Color(pendant, 0.88))
				draw_circle(Vector2(ax, haunch_y + drop - 0.6), 1.15, Color(trim_hi, 0.90))

			"rain_foundry":
				# Brass drip-valve cock & glistening water bead.
				draw_rect(Rect2(ax - 2.0, haunch_y, 4.0, 4.2), Color(ink, 0.88))
				draw_line(Vector2(ax - 3.2, haunch_y + 2.0), Vector2(ax + 3.2, haunch_y + 2.0), Color(accent, 0.88), 1.6, true)
				draw_line(Vector2(ax, haunch_y + 4.0), Vector2(ax, haunch_y + drop - 2.4), Color(trim_hi, 0.82), 1.4, true)
				draw_circle(Vector2(ax, haunch_y + drop - 0.8), 1.55, Color(pendant, 0.88))

			"salt_archive":
				# Crimson swallowtail bookmark ribbon & wax seal dot.
				var rib := PackedVector2Array([
					Vector2(ax - 2.4, haunch_y),
					Vector2(ax + 2.4, haunch_y),
					Vector2(ax + 2.6, haunch_y + drop),
					Vector2(ax, haunch_y + drop - 2.4),
					Vector2(ax - 2.6, haunch_y + drop),
				])
				draw_colored_polygon(rib, Color(pendant, 0.90))
				draw_polyline(PackedVector2Array([rib[0], rib[4], rib[3], rib[2], rib[1]]), Color(ink, 0.72), 1.0, true)
				draw_circle(Vector2(ax, haunch_y + 2.4), 1.5, Color(trim_hi, 0.92))

			"string_greenhouse":
				# Curling vine tendril & unopened blossom bud.
				var sway := -side * 2.2
				draw_polyline(PackedVector2Array([
					Vector2(ax, haunch_y),
					Vector2(ax + sway, haunch_y + drop * 0.52),
					Vector2(ax + sway * 0.4, haunch_y + drop - 1.6),
				]), Color(accent, 0.86), 1.5, true)
				draw_circle(Vector2(ax + sway * 0.4, haunch_y + drop - 0.8), 1.75, Color(pendant, 0.90))

			"obsidian_pilgrim":
				# Blackened forged-iron mooring ring & iron staple.
				draw_line(Vector2(ax, haunch_y), Vector2(ax, haunch_y + 3.0), Color(ink, 0.90), 2.0, true)
				draw_arc(Vector2(ax, haunch_y + 5.8), 2.9, 0.0, TAU, 12, Color(ink, 0.92), 2.2, true)
				draw_arc(Vector2(ax, haunch_y + 5.8), 2.9, -PI * 0.8, -PI * 0.15, 8, Color(trim_hi, 0.82), 1.2, true)

			"silent_crown":
				# Crimson silk short tassel & carved bone bead.
				draw_line(Vector2(ax, haunch_y), Vector2(ax, haunch_y + 3.0), Color(trim_hi, 0.88), 1.3, true)
				draw_circle(Vector2(ax, haunch_y + 3.4), 1.55, Color(trim_hi, 0.94))
				var tassel := PackedVector2Array([
					Vector2(ax - 1.2, haunch_y + 4.6),
					Vector2(ax + 1.2, haunch_y + 4.6),
					Vector2(ax + 2.4, haunch_y + drop),
					Vector2(ax, haunch_y + drop - 1.2),
					Vector2(ax - 2.4, haunch_y + drop),
				])
				draw_colored_polygon(tassel, Color(pendant, 0.90))
