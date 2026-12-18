extends Node2D
## R15 four-layer 《绯线巡礼》 architectural platform craft:
##   1. Walkable tread micro-relief (mycena caps & carved bell-notches, gusset plates
##      & hex-bolt heads, embossed book-clasps, knotted amber buds, prism cleats,
##      inlaid gold lancet ribs);
##   2. End-cap corner corbels & carved double-bevel slice-join keystones with sunken
##      relief pips (eliminates hard vertical cuts);
##   3. Deeper two-tier under-lip shadow molding & recessed belly AO wash;
##   4. Compact biome-signature pendants tucked under the corbel haunches (strictly
##      bounded so they never intrude into passages below or TreeCrownBranchFlex).
## Pure custom _draw() Node2D with zero Polygon2D, zero child nodes, and zero
## GLES3 line-AA draw calls.

const CRAFT_STYLES := {
	"moss_cavern": "moss_stone_teeth",
	"rain_foundry": "foundry_riveted_lip",
	"salt_archive": "archive_gilded_spine",
	"string_greenhouse": "greenhouse_root_shoots",
	"obsidian_pilgrim": "obsidian_shattered_edge",
	"silent_crown": "crown_bone_filigree",
}

const CRAFT_DETAIL_SIGNATURES := {
	"moss_cavern": "mycena_caps_and_bell_notches",
	"rain_foundry": "gusset_plates_and_hex_bolts",
	"salt_archive": "embossed_book_clasps",
	"string_greenhouse": "knotted_amber_buds",
	"obsidian_pilgrim": "prism_cleats",
	"silent_crown": "inlaid_gold_lancet_ribs",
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


func craft_detail_signature(theme: String = "") -> String:
	var resolved := theme_id if theme.is_empty() else theme
	return String(CRAFT_DETAIL_SIGNATURES.get(resolved, "mycena_caps_and_bell_notches"))


func has_double_bevel_keystones() -> bool:
	return true


func under_lip_molding_depth() -> float:
	if one_way or is_vertical_barrier() or dimensions.y < 6.0:
		return 0.0
	return minf(10.5, dimensions.y * 0.44)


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

	# 1. Deeper two-tier under-lip shadow molding & subtle lower belly depth band.
	_draw_lip_and_belly_shadow(left, right, top, half, ink, trim_hi)

	# 2. Carved double-bevel masonry / metalwork keystones over any split-cap or body joins.
	for jx in join_xs:
		if absf(jx) < half.x - 10.0:
			_draw_join_keystone(jx, top, dimensions.y, ink, lip, hi, trim, trim_hi, pendant, accent)

	# 3. End-cap corner corbels wrapping both left and right cuts.
	_draw_end_corbels(left, right, top, half, ink, lip, hi, trim, trim_hi, pendant, accent)

	# 4. Walkable top tread micro-relief (6-biome carved stone, rivets, clasps, buds, cleats, filigree).
	_draw_top_tread_relief(left, right, top, rng, ink, lip, hi, trim, trim_hi, pendant, accent)

	# 5. Compact biome-signature pendants tucked under the corbel haunches (strictly bounded).
	if dimensions.x >= 76.0 and dimensions.y >= 14.0:
		_draw_corbel_pendants(left, right, top, rng, ink, trim, trim_hi, pendant, accent)


func _draw_sunken_pip(center: Vector2, radius: float, ink: Color, hi: Color, fill: Color) -> void:
	draw_circle(center, radius + 0.65, Color(ink, 0.90))
	draw_circle(center, radius, Color(fill, 0.86))
	draw_circle(center + Vector2(-radius * 0.32, -radius * 0.32), maxf(0.55, radius * 0.42), Color(hi, 0.86))


func _draw_hex_bolt(center: Vector2, radius: float, ink: Color, body: Color, hi: Color) -> void:
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	outer.resize(6)
	inner.resize(6)
	for k in 6:
		var ang := float(k) * (TAU / 6.0) + PI / 6.0
		var d := Vector2(cos(ang), sin(ang))
		outer[k] = center + d * (radius + 0.65)
		inner[k] = center + d * radius
	draw_colored_polygon(outer, Color(ink, 0.90))
	draw_colored_polygon(inner, Color(body, 0.90))
	draw_line(inner[4], inner[5], Color(hi, 0.88), 1.0)
	draw_line(inner[5], inner[0], Color(hi, 0.72), 1.0)


func _draw_mycena_cap(base: Vector2, scale_k: float, ink: Color, cap_col: Color, hi: Color) -> void:
	var stem_h := 2.4 * scale_k
	var cap_w := 2.6 * scale_k
	var cap_h := 1.8 * scale_k
	draw_line(base, base + Vector2(0.0, -stem_h), Color(hi, 0.82), 1.0)
	var cap := PackedVector2Array([
		base + Vector2(-cap_w, -stem_h + 0.3),
		base + Vector2(-cap_w * 0.55, -stem_h - cap_h * 0.85),
		base + Vector2(0.0, -stem_h - cap_h),
		base + Vector2(cap_w * 0.55, -stem_h - cap_h * 0.85),
		base + Vector2(cap_w, -stem_h + 0.3),
	])
	draw_colored_polygon(cap, Color(ink, 0.86))
	var inner_cap := PackedVector2Array([
		base + Vector2(-cap_w * 0.72, -stem_h + 0.1),
		base + Vector2(0.0, -stem_h - cap_h * 0.78),
		base + Vector2(cap_w * 0.72, -stem_h + 0.1),
	])
	draw_colored_polygon(inner_cap, Color(cap_col, 0.90))
	draw_circle(base + Vector2(-cap_w * 0.22, -stem_h - cap_h * 0.45), 0.55 * scale_k, Color(hi, 0.90))


func _draw_vertical_clasps(left: float, right: float, top: float, bottom: float, ink: Color, trim: Color, trim_hi: Color) -> void:
	var cap_h := minf(10.0, (bottom - top) * 0.12)
	for y_anchor: float in [top + 2.0, bottom - cap_h - 2.0]:
		draw_rect(Rect2(left + 1.0, y_anchor, right - left - 2.0, cap_h), Color(ink, 0.76))
		draw_rect(Rect2(left + 2.0, y_anchor + 1.2, maxf(2.0, right - left - 4.0), maxf(1.6, cap_h - 2.4)), Color(trim.darkened(0.28), 0.65))
		draw_line(Vector2(left + 2.0, y_anchor + 1.2), Vector2(right - 2.0, y_anchor + 1.2), Color(trim_hi, 0.66), 1.3)
		_draw_sunken_pip(Vector2(left + 6.0, y_anchor + cap_h * 0.5), 1.3, ink, trim_hi, trim)
		_draw_sunken_pip(Vector2(right - 6.0, y_anchor + cap_h * 0.5), 1.3, ink, trim_hi, trim)


func _draw_one_way_accents(left: float, right: float, top: float, ink: Color, lip: Color, hi: Color, trim: Color, trim_hi: Color) -> void:
	# Never draw a continuous line at top (WalkableEdge owns the single top rim);
	# only wrap the raw left/right tips and any slice join with double-bevel inked clasps.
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
		draw_colored_polygon(poly, Color(ink, 0.80))
		_draw_sunken_pip(Vector2(outer - side * (cap_w * 0.45), top + cap_h * 0.48), 1.05, ink, hi, trim_hi)
	for jx in join_xs:
		if absf(jx) < dimensions.x * 0.5 - 10.0:
			var jh := minf(4.8, dimensions.y * 0.26)
			draw_rect(Rect2(jx - 2.4, top + 0.8, 4.8, jh), Color(ink, 0.78))
			draw_rect(Rect2(jx - 1.4, top + 1.2, 2.8, maxf(1.4, jh - 1.2)), Color(trim, 0.70))
			draw_line(Vector2(jx, top + 1.0), Vector2(jx, top + minf(4.4, dimensions.y * 0.24)), Color(trim_hi, 0.72), 1.1)
	# Subtle spaced pinheads right along the deck without forming a second rim line.
	if dimensions.x >= 96.0:
		var count := mini(4, maxi(2, int(floor(dimensions.x / 68.0))))
		var span := dimensions.x - cap_w * 2.8
		for i in count:
			var px := left + cap_w * 1.4 + span * ((float(i) + 0.5) / float(count))
			if theme_id == "rain_foundry":
				_draw_hex_bolt(Vector2(px, top + 2.5), 1.2, ink, trim_hi, hi)
			else:
				_draw_sunken_pip(Vector2(px, top + 2.4), 1.0, ink, hi, lip if theme_id == "string_greenhouse" else trim_hi)


func _draw_lip_and_belly_shadow(left: float, right: float, top: float, half: Vector2, ink: Color, trim_hi: Color) -> void:
	var inset := minf(5.5, half.x * 0.11)
	# Tier 1: crisp recessed cavetto under-lip shadow groove right beneath the tread overhang.
	var groove_h := minf(2.8, dimensions.y * 0.16)
	var g0 := Vector2(left + inset, top + 1.8)
	var g1 := Vector2(right - inset, top + 1.8)
	var g2 := Vector2(right - inset - 1.8, top + 1.8 + groove_h)
	var g3 := Vector2(left + inset + 1.8, top + 1.8 + groove_h)
	draw_polygon(
		PackedVector2Array([g0, g1, g2, g3]),
		PackedColorArray([Color(ink, 0.62), Color(ink, 0.62), Color(ink, 0.34), Color(ink, 0.34)])
	)
	# Subtle recessed catch-light molding bevel beneath the cavetto groove.
	if dimensions.x >= 44.0 and dimensions.y >= 12.0:
		draw_line(
			Vector2(left + inset + 3.0, top + 2.0 + groove_h),
			Vector2(right - inset - 3.0, top + 2.0 + groove_h),
			Color(trim_hi, 0.22),
			1.0
		)
	# Tier 2: deeper feathered under-lip overhang AO apron.
	var shadow_h := minf(8.2, dimensions.y * 0.34)
	var p0 := g3
	var p1 := g2
	var p2 := Vector2(right - inset - 4.4, top + 1.8 + groove_h + shadow_h)
	var p3 := Vector2(left + inset + 4.4, top + 1.8 + groove_h + shadow_h)
	draw_polygon(
		PackedVector2Array([p0, p1, p2, p3]),
		PackedColorArray([Color(ink, 0.34), Color(ink, 0.34), Color(ink, 0.0), Color(ink, 0.0)])
	)
	if dimensions.y >= 56.0:
		# Deep stone piers receive a soft grounded belly gradient & plinth score near their lower chamfer.
		var belly_top := half.y - minf(24.0, dimensions.y * 0.30)
		var b_in := minf(12.0, half.x * 0.16)
		var bp0 := Vector2(left + b_in, belly_top)
		var bp1 := Vector2(right - b_in, belly_top)
		var bp2 := Vector2(right - b_in - 4.0, half.y - 2.0)
		var bp3 := Vector2(left + b_in + 4.0, half.y - 2.0)
		draw_polygon(
			PackedVector2Array([bp0, bp1, bp2, bp3]),
			PackedColorArray([Color(ink, 0.0), Color(ink, 0.0), Color(ink, 0.38), Color(ink, 0.38)])
		)
		draw_line(
			Vector2(left + b_in + 3.0, half.y - 4.5),
			Vector2(right - b_in - 3.0, half.y - 4.5),
			Color(trim_hi, 0.18),
			1.0
		)


func _draw_join_keystone(jx: float, top: float, height: float, ink: Color, lip: Color, hi: Color, trim: Color, trim_hi: Color, pendant: Color, accent: Color) -> void:
	var kh := minf(16.0, height * 0.62)
	# Universal carved outer shadow collar for crisp double-bevel depth.
	match theme_id:
		"rain_foundry":
			# Double-bevel riveted steel gusset plate + hex-bolt heads + sunken drain pip.
			draw_rect(Rect2(jx - 4.0, top + 0.4, 8.0, kh + 0.4), Color(ink, 0.88))
			draw_rect(Rect2(jx - 3.0, top + 1.0, 6.0, maxf(2.0, kh - 1.0)), Color(trim, 0.86))
			draw_rect(Rect2(jx - 2.0, top + 2.0, 4.0, maxf(1.4, kh - 3.0)), Color(trim.darkened(0.24), 0.82))
			draw_line(Vector2(jx - 2.8, top + 1.2), Vector2(jx + 2.8, top + 1.2), Color(hi, 0.88), 1.2)
			draw_line(Vector2(jx - 1.8, top + 2.1), Vector2(jx + 1.8, top + 2.1), Color(trim_hi, 0.72), 1.0)
			_draw_hex_bolt(Vector2(jx, top + 4.4), 1.45, ink, trim_hi, hi)
			if kh >= 10.5:
				_draw_hex_bolt(Vector2(jx, top + kh - 3.0), 1.35, ink, trim_hi, hi)
			if kh >= 14.0:
				_draw_sunken_pip(Vector2(jx, top + kh * 0.54), 1.0, ink, hi, accent)
		"salt_archive":
			# Double-bevel gilded embossed book-clasp keystone with central sunken wax-ruby pip.
			var kp := PackedVector2Array([
				Vector2(jx - 4.6, top + 0.4),
				Vector2(jx + 4.6, top + 0.4),
				Vector2(jx + 3.0, top + kh),
				Vector2(jx, top + kh + 2.2),
				Vector2(jx - 3.0, top + kh),
			])
			draw_colored_polygon(kp, Color(ink, 0.86))
			var inner_kp := PackedVector2Array([
				Vector2(jx - 3.4, top + 1.2),
				Vector2(jx + 3.4, top + 1.2),
				Vector2(jx + 2.0, top + kh - 0.8),
				Vector2(jx, top + kh + 0.8),
				Vector2(jx - 2.0, top + kh - 0.8),
			])
			draw_colored_polygon(inner_kp, Color(trim, 0.82))
			draw_polyline(PackedVector2Array([inner_kp[0], inner_kp[1], inner_kp[2], inner_kp[3], inner_kp[4], inner_kp[0]]), Color(trim_hi, 0.88), 1.1)
			draw_line(Vector2(jx - 3.0, top + 1.2), Vector2(jx + 3.0, top + 1.2), Color(hi, 0.90), 1.1)
			_draw_sunken_pip(Vector2(jx, top + kh * 0.48), 1.45, ink, hi, pendant)
		"string_greenhouse":
			# Double-bevel woody clasp collar with braided vines & knotted amber-bud relief pip.
			var gp := PackedVector2Array([
				Vector2(jx - 4.2, top + 0.4),
				Vector2(jx + 4.2, top + 0.4),
				Vector2(jx + 2.8, top + kh),
				Vector2(jx - 2.8, top + kh),
			])
			draw_colored_polygon(gp, Color(ink, 0.82))
			draw_colored_polygon(PackedVector2Array([
				Vector2(jx - 3.0, top + 1.2),
				Vector2(jx + 3.0, top + 1.2),
				Vector2(jx + 1.8, top + kh - 1.2),
				Vector2(jx - 1.8, top + kh - 1.2),
			]), Color(trim, 0.78))
			draw_polyline(PackedVector2Array([
				Vector2(jx - 3.2, top + 0.8),
				Vector2(jx + 1.6, top + kh * 0.48),
				Vector2(jx - 1.6, top + kh - 0.6),
			]), Color(accent, 0.86), 1.5)
			draw_line(Vector2(jx - 2.8, top + 1.2), Vector2(jx + 2.8, top + 1.2), Color(hi, 0.84), 1.1)
			_draw_sunken_pip(Vector2(jx, top + kh * 0.46), 1.5, ink, hi, pendant)
		"obsidian_pilgrim":
			# Double-bevel knapped obsidian prism cleat keystone + ember seam + sunken relief pip.
			var op := PackedVector2Array([
				Vector2(jx - 4.4, top + 0.4),
				Vector2(jx + 4.4, top + 0.4),
				Vector2(jx + 2.2, top + kh),
				Vector2(jx, top + kh + 1.6),
				Vector2(jx - 2.6, top + kh * 0.88),
			])
			draw_colored_polygon(op, Color(ink, 0.90))
			var op_in := PackedVector2Array([
				Vector2(jx - 3.2, top + 1.2),
				Vector2(jx + 3.2, top + 1.2),
				Vector2(jx + 1.4, top + kh - 1.2),
				Vector2(jx - 1.6, top + kh * 0.78),
			])
			draw_colored_polygon(op_in, Color(trim, 0.84))
			draw_line(Vector2(jx - 3.2, top + 1.2), Vector2(jx + 3.2, top + 1.2), Color(hi, 0.84), 1.2)
			draw_line(Vector2(jx - 0.4, top + 2.8), Vector2(jx + 0.6, top + kh * 0.78), Color(pendant, 0.84), 1.2)
			_draw_sunken_pip(Vector2(jx, top + kh * 0.42), 1.25, ink, hi, pendant)
		"silent_crown":
			# Double-bevel pointed bone-lancet keystone with inlaid gold rib & twin sunken pips.
			var cp := PackedVector2Array([
				Vector2(jx - 4.0, top + 0.4),
				Vector2(jx + 4.0, top + 0.4),
				Vector2(jx + 1.8, top + kh),
				Vector2(jx, top + kh + 2.6),
				Vector2(jx - 1.8, top + kh),
			])
			draw_colored_polygon(cp, Color(ink, 0.88))
			var cp_in := PackedVector2Array([
				Vector2(jx - 2.8, top + 1.2),
				Vector2(jx + 2.8, top + 1.2),
				Vector2(jx + 1.1, top + kh - 1.0),
				Vector2(jx, top + kh + 1.0),
				Vector2(jx - 1.1, top + kh - 1.0),
			])
			draw_colored_polygon(cp_in, Color(lip, 0.74))
			draw_line(Vector2(jx, top + 1.0), Vector2(jx, top + kh + 1.4), Color(trim_hi, 0.92), 1.3)
			draw_line(Vector2(jx - 2.6, top + 4.6), Vector2(jx + 2.6, top + 4.6), Color(accent, 0.86), 1.1)
			_draw_sunken_pip(Vector2(jx, top + 4.6), 1.25, ink, hi, pendant)
			if kh >= 12.0:
				_draw_sunken_pip(Vector2(jx, top + kh - 2.8), 1.0, ink, hi, trim_hi)
		_:
			# moss_cavern: Double-bevel carved ashlar bell-keystone with recessed bell-notch & twin sunken pips.
			var mp := PackedVector2Array([
				Vector2(jx - 4.8, top + 0.4),
				Vector2(jx + 4.8, top + 0.4),
				Vector2(jx + 3.2, top + kh),
				Vector2(jx - 3.2, top + kh),
			])
			draw_colored_polygon(mp, Color(ink, 0.86))
			var mp_mid := PackedVector2Array([
				Vector2(jx - 3.6, top + 1.2),
				Vector2(jx + 3.6, top + 1.2),
				Vector2(jx + 2.4, top + kh - 1.0),
				Vector2(jx - 2.4, top + kh - 1.0),
			])
			draw_colored_polygon(mp_mid, Color(trim, 0.82))
			var mp_in := PackedVector2Array([
				Vector2(jx - 2.4, top + 2.2),
				Vector2(jx + 2.4, top + 2.2),
				Vector2(jx + 1.5, top + kh - 2.2),
				Vector2(jx - 1.5, top + kh - 2.2),
			])
			draw_colored_polygon(mp_in, Color(trim.darkened(0.22), 0.78))
			draw_line(Vector2(jx - 3.4, top + 1.2), Vector2(jx + 3.4, top + 1.2), Color(hi, 0.88), 1.3)
			# Carved bell-notch vertical slit & sunken bronze relief pips.
			draw_line(Vector2(jx, top + 2.2), Vector2(jx, top + minf(6.2, kh * 0.46)), Color(ink, 0.85), 1.3)
			_draw_sunken_pip(Vector2(jx, top + kh * 0.56), 1.25, ink, hi, trim_hi)
			if kh >= 12.0:
				_draw_sunken_pip(Vector2(jx, top + kh - 2.8), 0.95, ink, hi, lip)


func _draw_end_corbels(left: float, right: float, top: float, half: Vector2, ink: Color, lip: Color, hi: Color, trim: Color, trim_hi: Color, pendant: Color, accent: Color) -> void:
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
		draw_colored_polygon(corbel, Color(ink, 0.88))
		var inner_corbel := PackedVector2Array([
			Vector2(outer - side * 1.0, top + 1.5),
			Vector2(inner + side * 1.2, top + 1.5),
			Vector2(mid_x, top + cap_h - 1.8),
			Vector2(outer - side * 1.6, top + cap_h * 0.54),
		])
		draw_colored_polygon(inner_corbel, Color(trim.darkened(0.24), 0.80))
		# Second carved step bevel along upper haunch.
		draw_line(Vector2(inner + side * 1.2, top + 1.1), Vector2(outer - side * 1.0, top + 1.1), Color(hi, 0.58), 1.2)
		draw_line(Vector2(inner + side * 2.0, top + 2.8), Vector2(outer - side * 1.6, top + 2.8), Color(ink, 0.65), 1.0)
		match theme_id:
			"rain_foundry":
				# Steel gusset flange rib + paired hexagonal bolt heads.
				draw_line(Vector2(inner + side * 1.8, top + 2.2), Vector2(mid_x, top + cap_h - 2.4), Color(trim_hi, 0.72), 1.2)
				_draw_hex_bolt(Vector2(outer - side * 3.6, top + 4.5), 1.45, ink, trim_hi, hi)
				_draw_hex_bolt(Vector2(outer - side * 3.6, top + cap_h * 0.56), 1.3, ink, trim_hi, hi)
			"salt_archive":
				# Embossed brass book-clasp corner bracket + sunken hinge stud.
				draw_line(Vector2(inner + side * 1.5, top + 3.4), Vector2(outer - side * 1.6, top + 3.4), Color(trim_hi, 0.86), 1.2)
				draw_line(Vector2(inner + side * 2.2, top + 5.6), Vector2(outer - side * 2.2, top + 5.6), Color(accent, 0.74), 1.0)
				_draw_sunken_pip(Vector2(mid_x, top + 6.8), 1.3, ink, hi, pendant)
			"string_greenhouse":
				# Root-bracket corbel + knotted amber bud & curling shoot.
				draw_polyline(PackedVector2Array([
					Vector2(outer - side * 1.6, top + 0.6),
					Vector2(outer + side * 1.2, top - 1.8),
					Vector2(outer - side * 3.8, top - 1.0),
				]), Color(accent, 0.86), 1.35)
				_draw_sunken_pip(Vector2(mid_x, top + 5.4), 1.45, ink, hi, pendant)
			"obsidian_pilgrim":
				# Faceted prism cleat corbel with cleavage ridge & ember fissure.
				draw_line(Vector2(outer - side * 2.0, top + 2.0), Vector2(mid_x, top + cap_h - 2.0), Color(hi, 0.66), 1.15)
				draw_line(Vector2(outer - side * 3.2, top + 3.4), Vector2(mid_x + side * 0.6, top + cap_h - 3.0), Color(pendant, 0.76), 1.1)
			"silent_crown":
				# Carved ivory arch corbel with inlaid gold lancet rib & twin finials.
				draw_polyline(PackedVector2Array([
					Vector2(inner + side * 1.6, top + 4.8),
					Vector2(mid_x, top + 2.2),
					Vector2(outer - side * 1.8, top + 4.8),
				]), Color(trim_hi, 0.88), 1.2)
				_draw_sunken_pip(Vector2(mid_x, top + 6.4), 1.25, ink, hi, pendant)
			_:
				# moss_cavern: Carved stone bell-notch recess + bronze stud + upper shoulder mycena cap.
				draw_line(Vector2(inner + side * 1.4, top + 3.6), Vector2(outer - side * 1.6, top + 3.6), Color(trim_hi, 0.76), 1.2)
				draw_line(Vector2(mid_x, top + 3.6), Vector2(mid_x, top + 6.4), Color(ink, 0.84), 1.3)
				_draw_sunken_pip(Vector2(outer - side * 3.4, top + 6.4), 1.2, ink, hi, lip)
				_draw_mycena_cap(Vector2(outer - side * 2.2, top + 0.4), 0.92, ink, lip, hi)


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
				# Chiseled moss stone teeth + carved bell-notches + clustered tiny mycena caps.
				var tooth_h := rng.randf_range(1.8, 3.0)
				draw_rect(Rect2(sx0, top - 0.8, sx1 - sx0, tooth_h + 1.2), Color(ink, 0.66))
				draw_line(Vector2(sx0 + 0.8, top - 0.3), Vector2(sx1 - 0.8, top - 0.3), Color(lip, 0.88), 2.0)
				draw_line(Vector2(sx0 + 1.5, top - 1.0), Vector2(sx0 + (sx1 - sx0) * 0.62, top - 1.0), Color(hi, 0.80), 1.1)
				# Carved bell-notch V-cut on alternating stone teeth.
				if i % 2 == 0 and (sx1 - sx0) >= 12.0:
					var nx := xm + rng.randf_range(-2.5, 2.5)
					draw_colored_polygon(PackedVector2Array([
						Vector2(nx - 2.0, top - 0.8),
						Vector2(nx + 2.0, top - 0.8),
						Vector2(nx, top + 2.4),
					]), Color(ink, 0.88))
					draw_line(Vector2(nx - 1.6, top - 0.6), Vector2(nx, top + 1.8), Color(trim_hi, 0.62), 0.9)
				if rng.randf() < 0.48:
					var bx := xm + rng.randf_range(-4.0, 4.0)
					if i % 2 == 1:
						_draw_mycena_cap(Vector2(bx, top - 0.5), 1.0, ink, accent, hi)
						_draw_mycena_cap(Vector2(bx + 3.2, top - 0.4), 0.72, ink, lip, hi)
					else:
						draw_line(Vector2(bx, top - 0.5), Vector2(bx - 2.2, top - 2.8), Color(accent, 0.88), 1.3)
						draw_line(Vector2(bx, top - 0.5), Vector2(bx + 2.0, top - 2.4), Color(hi, 0.82), 1.1)

			"rain_foundry":
				# Beveled wet-steel tread plate + corner gusset plates + hexagonal bolt heads.
				draw_rect(Rect2(sx0, top - 0.5, sx1 - sx0, 3.2), Color(ink, 0.72))
				draw_line(Vector2(sx0 + 0.6, top + 0.1), Vector2(sx1 - 0.6, top + 0.1), Color(lip, 0.86), 1.8)
				draw_line(Vector2(sx0 + 1.4, top - 0.6), Vector2(xm + 3.0, top - 0.6), Color(hi, 0.88), 1.2)
				# Triangular riveted steel gusset plate tucked under alternating plate corners.
				if i % 2 == 0:
					draw_colored_polygon(PackedVector2Array([
						Vector2(sx0 + 0.6, top + 2.2),
						Vector2(sx0 + 6.4, top + 2.2),
						Vector2(sx0 + 0.6, top + 6.2),
					]), Color(ink, 0.76))
					draw_line(Vector2(sx0 + 1.2, top + 2.6), Vector2(sx0 + 5.2, top + 2.6), Color(trim_hi, 0.72), 1.0)
				_draw_hex_bolt(Vector2(xm, top + 2.8), 1.5, ink, trim_hi, hi)

			"salt_archive":
				# Chamfered salt-marble slab + gilded spine inlay + embossed brass book-clasps.
				draw_line(Vector2(sx0, top + 0.2), Vector2(sx1, top + 0.2), Color(lip, 0.90), 2.1)
				draw_line(Vector2(sx0 + 1.0, top - 0.7), Vector2(sx1 - 2.0, top - 0.7), Color(hi, 0.92), 1.1)
				draw_line(Vector2(sx0 + 2.0, top + 2.6), Vector2(sx1 - 2.0, top + 2.6), Color(trim_hi, 0.78), 1.2)
				if i % 2 == 0:
					# Embossed book-clasp strap + hinge barrel + sunken diamond latch.
					draw_rect(Rect2(xm - 4.4, top + 0.8, 8.8, 3.6), Color(ink, 0.82))
					draw_rect(Rect2(xm - 3.4, top + 1.4, 6.8, 2.4), Color(trim, 0.84))
					draw_colored_polygon(PackedVector2Array([
						Vector2(xm, top + 0.7),
						Vector2(xm + 2.2, top + 2.6),
						Vector2(xm, top + 4.5),
						Vector2(xm - 2.2, top + 2.6),
					]), Color(trim_hi, 0.92))
					draw_circle(Vector2(xm, top + 2.6), 0.75, Color(pendant, 0.90))

			"string_greenhouse":
				# Braided root/moss cushion + knotted amber buds & tender leaf shoots.
				draw_polyline(PackedVector2Array([
					Vector2(sx0, top + 0.4),
					Vector2(xm, top - 0.9),
					Vector2(sx1, top + 0.3),
				]), Color(lip, 0.88), 2.2)
				draw_line(Vector2(sx0 + 2.0, top - 0.6), Vector2(xm + 2.0, top - 1.2), Color(hi, 0.84), 1.1)
				if rng.randf() < 0.56:
					var lx := xm + rng.randf_range(-4.5, 4.5)
					# Woody root knot collar cradling an amber-rose bud.
					draw_circle(Vector2(lx, top + 0.2), 2.2, Color(ink, 0.84))
					draw_arc(Vector2(lx, top + 0.2), 1.8, 0.0, TAU, 8, Color(trim_hi, 0.82), 1.0)
					draw_line(Vector2(lx, top - 0.4), Vector2(lx - 2.8, top - 3.0), Color(accent, 0.90), 1.35)
					draw_line(Vector2(lx, top - 0.4), Vector2(lx + 2.6, top - 2.5), Color(hi, 0.84), 1.15)
					if rng.randf() < 0.62:
						draw_circle(Vector2(lx, top - 2.2), 1.55, Color(ink, 0.82))
						draw_circle(Vector2(lx, top - 2.2), 1.15, Color(pendant, 0.94))
						draw_circle(Vector2(lx - 0.3, top - 2.5), 0.5, Color(hi, 0.90))

			"obsidian_pilgrim":
				# Knapped obsidian shard bevel + faceted prism cleats + ember fissure.
				var peak_x := lerpf(sx0 + 2.5, sx1 - 2.5, rng.randf_range(0.32, 0.68))
				draw_colored_polygon(PackedVector2Array([
					Vector2(sx0, top + 1.8),
					Vector2(peak_x, top - 1.2),
					Vector2(sx1, top + 1.6),
					Vector2(sx1 - 1.5, top + 3.4),
					Vector2(sx0 + 1.5, top + 3.4),
				]), Color(ink, 0.86))
				# Faceted trapezoidal prism cleat highlight plane.
				draw_colored_polygon(PackedVector2Array([
					Vector2(peak_x - 3.2, top + 1.4),
					Vector2(peak_x, top - 1.0),
					Vector2(peak_x + 2.2, top + 1.4),
					Vector2(peak_x - 0.6, top + 2.8),
				]), Color(lip, 0.64))
				draw_polyline(PackedVector2Array([
					Vector2(sx0 + 0.5, top + 0.8),
					Vector2(peak_x, top - 0.9),
					Vector2(sx1 - 0.5, top + 0.7),
				]), Color(hi, 0.84), 1.25)
				if rng.randf() < 0.44:
					draw_line(Vector2(peak_x, top + 0.8), Vector2(peak_x + rng.randf_range(-2.4, 2.4), top + 4.4), Color(pendant, 0.82), 1.15)

			"silent_crown":
				# Carved ivory crown-lip + inlaid gold lancet ribs & crimson silk stitch knots.
				draw_line(Vector2(sx0, top + 0.1), Vector2(sx1, top + 0.1), Color(lip, 0.92), 2.0)
				draw_line(Vector2(sx0 + 1.2, top - 0.7), Vector2(sx1 - 1.2, top - 0.7), Color(hi, 0.92), 1.1)
				draw_line(Vector2(sx0 + 2.2, top + 2.6), Vector2(sx1 - 2.2, top + 2.6), Color(trim_hi, 0.84), 1.15)
				# Pointed inlaid gold lancet arch rib along slab face.
				if (sx1 - sx0) >= 12.0:
					draw_polyline(PackedVector2Array([
						Vector2(xm - 3.6, top + 4.6),
						Vector2(xm, top + 0.9),
						Vector2(xm + 3.6, top + 4.6),
					]), Color(trim_hi, 0.88), 1.15)
				if i % 2 == 1 or count <= 2:
					draw_line(Vector2(xm - 1.5, top + 1.0), Vector2(xm + 1.5, top + 3.6), Color(pendant, 0.88), 1.2)
					draw_circle(Vector2(xm, top - 0.9), 1.15, Color(trim_hi, 0.92))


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
				# Miniature bronze bell-lug with carved bell-notch & clapper ring.
				draw_line(Vector2(ax, haunch_y), Vector2(ax, haunch_y + 3.2), Color(ink, 0.86), 1.6)
				var bell := PackedVector2Array([
					Vector2(ax - 2.2, haunch_y + 3.0),
					Vector2(ax + 2.2, haunch_y + 3.0),
					Vector2(ax + 3.5, haunch_y + drop - 1.4),
					Vector2(ax - 3.5, haunch_y + drop - 1.4),
				])
				draw_colored_polygon(bell, Color(ink, 0.88))
				draw_colored_polygon(PackedVector2Array([
					Vector2(ax - 1.5, haunch_y + 3.6),
					Vector2(ax + 1.5, haunch_y + 3.6),
					Vector2(ax + 2.5, haunch_y + drop - 2.0),
					Vector2(ax - 2.5, haunch_y + drop - 2.0),
				]), Color(pendant, 0.90))
				draw_line(Vector2(ax - 2.6, haunch_y + drop - 1.8), Vector2(ax + 2.6, haunch_y + drop - 1.8), Color(trim_hi, 0.82), 1.0)
				draw_circle(Vector2(ax, haunch_y + drop - 0.6), 1.15, Color(trim_hi, 0.92))

			"rain_foundry":
				# Brass drip-valve cock with hex-bolt collar & glistening water bead.
				draw_rect(Rect2(ax - 2.2, haunch_y, 4.4, 4.2), Color(ink, 0.88))
				draw_line(Vector2(ax - 3.4, haunch_y + 2.0), Vector2(ax + 3.4, haunch_y + 2.0), Color(accent, 0.90), 1.6)
				_draw_hex_bolt(Vector2(ax, haunch_y + 2.0), 1.25, ink, trim_hi, pendant)
				draw_line(Vector2(ax, haunch_y + 4.0), Vector2(ax, haunch_y + drop - 2.4), Color(trim_hi, 0.84), 1.4)
				draw_circle(Vector2(ax, haunch_y + drop - 0.8), 1.55, Color(pendant, 0.90))

			"salt_archive":
				# Crimson swallowtail bookmark ribbon with embossed clasp head & wax seal dot.
				var rib := PackedVector2Array([
					Vector2(ax - 2.5, haunch_y),
					Vector2(ax + 2.5, haunch_y),
					Vector2(ax + 2.7, haunch_y + drop),
					Vector2(ax, haunch_y + drop - 2.4),
					Vector2(ax - 2.7, haunch_y + drop),
				])
				draw_colored_polygon(rib, Color(pendant, 0.90))
				draw_polyline(PackedVector2Array([rib[0], rib[4], rib[3], rib[2], rib[1]]), Color(ink, 0.74), 1.0)
				draw_rect(Rect2(ax - 2.6, haunch_y, 5.2, 2.2), Color(trim, 0.88))
				draw_circle(Vector2(ax, haunch_y + 2.6), 1.5, Color(trim_hi, 0.94))

			"string_greenhouse":
				# Curling vine tendril & knotted amber blossom bud.
				var sway := -side * 2.2
				draw_polyline(PackedVector2Array([
					Vector2(ax, haunch_y),
					Vector2(ax + sway, haunch_y + drop * 0.52),
					Vector2(ax + sway * 0.4, haunch_y + drop - 1.6),
				]), Color(accent, 0.88), 1.5)
				draw_circle(Vector2(ax + sway * 0.4, haunch_y + drop - 0.8), 2.0, Color(ink, 0.82))
				draw_circle(Vector2(ax + sway * 0.4, haunch_y + drop - 0.8), 1.55, Color(pendant, 0.92))

			"obsidian_pilgrim":
				# Blackened forged-iron prism mooring ring & iron staple (GLES3-safe non-AA arcs).
				draw_line(Vector2(ax, haunch_y), Vector2(ax, haunch_y + 3.0), Color(ink, 0.90), 2.0)
				draw_arc(Vector2(ax, haunch_y + 5.8), 2.9, 0.0, TAU, 12, Color(ink, 0.92), 2.2)
				draw_arc(Vector2(ax, haunch_y + 5.8), 2.9, -PI * 0.8, -PI * 0.15, 8, Color(trim_hi, 0.84), 1.2)

			"silent_crown":
				# Crimson silk short tassel & inlaid gold lancet bead.
				draw_line(Vector2(ax, haunch_y), Vector2(ax, haunch_y + 3.0), Color(trim_hi, 0.90), 1.3)
				draw_colored_polygon(PackedVector2Array([
					Vector2(ax, haunch_y + 1.8),
					Vector2(ax + 1.8, haunch_y + 3.5),
					Vector2(ax, haunch_y + 5.2),
					Vector2(ax - 1.8, haunch_y + 3.5),
				]), Color(trim_hi, 0.94))
				var tassel := PackedVector2Array([
					Vector2(ax - 1.2, haunch_y + 4.8),
					Vector2(ax + 1.2, haunch_y + 4.8),
					Vector2(ax + 2.4, haunch_y + drop),
					Vector2(ax, haunch_y + drop - 1.2),
					Vector2(ax - 2.4, haunch_y + drop),
				])
				draw_colored_polygon(tassel, Color(pendant, 0.90))
