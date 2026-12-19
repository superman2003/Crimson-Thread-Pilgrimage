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


const HEX_DIRS: Array[Vector2] = [
	Vector2(0.8660254, 0.5),
	Vector2(0.0, 1.0),
	Vector2(-0.8660254, 0.5),
	Vector2(-0.8660254, -0.5),
	Vector2(0.0, -1.0),
	Vector2(0.8660254, -0.5),
]

const OCT_DIRS: Array[Vector2] = [
	Vector2(1.0, 0.0),
	Vector2(0.70710678, 0.70710678),
	Vector2(0.0, 1.0),
	Vector2(-0.70710678, 0.70710678),
	Vector2(-1.0, 0.0),
	Vector2(-0.70710678, -0.70710678),
	Vector2(0.0, -1.0),
	Vector2(0.70710678, -0.70710678),
]

static var _b_pts := PackedVector2Array()
static var _b_cols := PackedColorArray()
static var _b_idx := PackedInt32Array()


static func _b_clear() -> void:
	_b_pts.clear()
	_b_cols.clear()
	_b_idx.clear()


static func _b_flush(ci: RID) -> void:
	if not _b_idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(ci, _b_idx, _b_pts, _b_cols)
	_b_pts.clear()
	_b_cols.clear()
	_b_idx.clear()


static func _b_tri(p0: Vector2, p1: Vector2, p2: Vector2, col: Color) -> void:
	var base := _b_pts.size()
	_b_pts.append(p0)
	_b_pts.append(p1)
	_b_pts.append(p2)
	_b_cols.append(col)
	_b_cols.append(col)
	_b_cols.append(col)
	_b_idx.append(base)
	_b_idx.append(base + 1)
	_b_idx.append(base + 2)


static func _b_quad(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, col: Color) -> void:
	var base := _b_pts.size()
	_b_pts.append(p0)
	_b_pts.append(p1)
	_b_pts.append(p2)
	_b_pts.append(p3)
	_b_cols.append(col)
	_b_cols.append(col)
	_b_cols.append(col)
	_b_cols.append(col)
	_b_idx.append(base)
	_b_idx.append(base + 1)
	_b_idx.append(base + 2)
	_b_idx.append(base)
	_b_idx.append(base + 2)
	_b_idx.append(base + 3)


static func _b_quad_cols(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, c0: Color, c1: Color, c2: Color, c3: Color) -> void:
	var base := _b_pts.size()
	_b_pts.append(p0)
	_b_pts.append(p1)
	_b_pts.append(p2)
	_b_pts.append(p3)
	_b_cols.append(c0)
	_b_cols.append(c1)
	_b_cols.append(c2)
	_b_cols.append(c3)
	_b_idx.append(base)
	_b_idx.append(base + 1)
	_b_idx.append(base + 2)
	_b_idx.append(base)
	_b_idx.append(base + 2)
	_b_idx.append(base + 3)


static func _b_rect(x: float, y: float, w: float, h: float, col: Color) -> void:
	if w <= 0.0 or h <= 0.0:
		return
	_b_quad(Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h), col)


static func _b_pent(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, p4: Vector2, col: Color) -> void:
	var base := _b_pts.size()
	_b_pts.append(p0)
	_b_pts.append(p1)
	_b_pts.append(p2)
	_b_pts.append(p3)
	_b_pts.append(p4)
	_b_cols.append(col)
	_b_cols.append(col)
	_b_cols.append(col)
	_b_cols.append(col)
	_b_cols.append(col)
	_b_idx.append(base)
	_b_idx.append(base + 1)
	_b_idx.append(base + 2)
	_b_idx.append(base)
	_b_idx.append(base + 2)
	_b_idx.append(base + 3)
	_b_idx.append(base)
	_b_idx.append(base + 3)
	_b_idx.append(base + 4)


static func _b_swallowtail(p0: Vector2, p1: Vector2, p2: Vector2, notch: Vector2, p4: Vector2, col: Color) -> void:
	# Concave notch at vertex 3 (notch); fan around notch keeps all 3 triangles strictly inside silhouette.
	var base := _b_pts.size()
	_b_pts.append(p0)
	_b_pts.append(p1)
	_b_pts.append(p2)
	_b_pts.append(notch)
	_b_pts.append(p4)
	_b_cols.append(col)
	_b_cols.append(col)
	_b_cols.append(col)
	_b_cols.append(col)
	_b_cols.append(col)
	_b_idx.append(base)
	_b_idx.append(base + 1)
	_b_idx.append(base + 3)
	_b_idx.append(base + 1)
	_b_idx.append(base + 2)
	_b_idx.append(base + 3)
	_b_idx.append(base)
	_b_idx.append(base + 3)
	_b_idx.append(base + 4)


static func _b_line(a: Vector2, b: Vector2, col: Color, width: float) -> void:
	var d := b - a
	var lsq := d.length_squared()
	if lsq <= 0.0001:
		return
	var hw := maxf(0.5, width * 0.5)
	var n := Vector2(-d.y, d.x) * (hw / sqrt(lsq))
	_b_quad(a - n, b - n, b + n, a + n, col)


static func _b_hex(center: Vector2, radius: float, col: Color) -> void:
	if radius <= 0.05:
		return
	var base := _b_pts.size()
	_b_pts.append(center)
	_b_cols.append(col)
	for k in 6:
		_b_pts.append(center + HEX_DIRS[k] * radius)
		_b_cols.append(col)
	for k in 6:
		_b_idx.append(base)
		_b_idx.append(base + 1 + k)
		_b_idx.append(base + 1 + ((k + 1) % 6))


static func _b_disc(center: Vector2, radius: float, col: Color) -> void:
	if radius <= 0.05:
		return
	if radius <= 1.35:
		_b_hex(center, radius, col)
		return
	var base := _b_pts.size()
	_b_pts.append(center)
	_b_cols.append(col)
	for k in 8:
		_b_pts.append(center + OCT_DIRS[k] * radius)
		_b_cols.append(col)
	for k in 8:
		_b_idx.append(base)
		_b_idx.append(base + 1 + k)
		_b_idx.append(base + 1 + ((k + 1) % 8))


static func _b_ring(center: Vector2, radius: float, a0: float, a1: float, segments: int, col: Color, width: float) -> void:
	if radius <= 0.2 or segments < 2:
		return
	var step := (a1 - a0) / float(segments)
	var prev := center + Vector2(cos(a0), sin(a0)) * radius
	for i in range(1, segments + 1):
		var ang := a0 + float(i) * step
		var cur := center + Vector2(cos(ang), sin(ang)) * radius
		_b_line(prev, cur, col, width)
		prev = cur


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

	_b_clear()
	if is_vertical_barrier():
		_draw_vertical_clasps(left, right, top, half.y, ink, trim, trim_hi)
		_b_flush(get_canvas_item())
		return

	if one_way:
		_draw_one_way_accents(left, right, top, ink, lip, hi, trim, trim_hi)
		_b_flush(get_canvas_item())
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

	_b_flush(get_canvas_item())


func _draw_sunken_pip(center: Vector2, radius: float, ink: Color, hi: Color, fill: Color) -> void:
	_b_disc(center, radius + 0.65, Color(ink, 0.90))
	_b_disc(center, radius, Color(fill, 0.86))
	_b_hex(center + Vector2(-radius * 0.32, -radius * 0.32), maxf(0.55, radius * 0.42), Color(hi, 0.86))


func _draw_hex_bolt(center: Vector2, radius: float, ink: Color, body: Color, hi: Color) -> void:
	_b_hex(center, radius + 0.65, Color(ink, 0.90))
	_b_hex(center, radius, Color(body, 0.90))
	var i4 := center + HEX_DIRS[4] * radius
	var i5 := center + HEX_DIRS[5] * radius
	var i0 := center + HEX_DIRS[0] * radius
	_b_line(i4, i5, Color(hi, 0.88), 1.0)
	_b_line(i5, i0, Color(hi, 0.72), 1.0)


func _draw_mycena_cap(base: Vector2, scale_k: float, ink: Color, cap_col: Color, hi: Color) -> void:
	var stem_h := 2.4 * scale_k
	var cap_w := 2.6 * scale_k
	var cap_h := 1.8 * scale_k
	_b_line(base, base + Vector2(0.0, -stem_h), Color(hi, 0.82), 1.0)
	_b_pent(
		base + Vector2(-cap_w, -stem_h + 0.3),
		base + Vector2(-cap_w * 0.55, -stem_h - cap_h * 0.85),
		base + Vector2(0.0, -stem_h - cap_h),
		base + Vector2(cap_w * 0.55, -stem_h - cap_h * 0.85),
		base + Vector2(cap_w, -stem_h + 0.3),
		Color(ink, 0.86)
	)
	_b_tri(
		base + Vector2(-cap_w * 0.72, -stem_h + 0.1),
		base + Vector2(0.0, -stem_h - cap_h * 0.78),
		base + Vector2(cap_w * 0.72, -stem_h + 0.1),
		Color(cap_col, 0.90)
	)
	_b_hex(base + Vector2(-cap_w * 0.22, -stem_h - cap_h * 0.45), 0.55 * scale_k, Color(hi, 0.90))


func _draw_vertical_clasps(left: float, right: float, top: float, bottom: float, ink: Color, trim: Color, trim_hi: Color) -> void:
	var cap_h := minf(10.0, (bottom - top) * 0.12)
	var c_ink := Color(ink, 0.76)
	var c_trim := Color(trim.darkened(0.28), 0.65)
	var c_hi := Color(trim_hi, 0.66)
	for y_anchor: float in [top + 2.0, bottom - cap_h - 2.0]:
		_b_rect(left + 1.0, y_anchor, right - left - 2.0, cap_h, c_ink)
		_b_rect(left + 2.0, y_anchor + 1.2, maxf(2.0, right - left - 4.0), maxf(1.6, cap_h - 2.4), c_trim)
		_b_line(Vector2(left + 2.0, y_anchor + 1.2), Vector2(right - 2.0, y_anchor + 1.2), c_hi, 1.3)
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
		_b_quad(
			Vector2(outer, top + 0.6),
			Vector2(inner, top + 0.6),
			Vector2(inner + side * minf(1.8, cap_w * 0.24), top + cap_h),
			Vector2(outer - side * minf(1.0, cap_w * 0.14), top + cap_h * 0.72),
			Color(ink, 0.80)
		)
		_draw_sunken_pip(Vector2(outer - side * (cap_w * 0.45), top + cap_h * 0.48), 1.05, ink, hi, trim_hi)
	for jx in join_xs:
		if absf(jx) < dimensions.x * 0.5 - 10.0:
			var jh := minf(4.8, dimensions.y * 0.26)
			_b_rect(jx - 2.4, top + 0.8, 4.8, jh, Color(ink, 0.78))
			_b_rect(jx - 1.4, top + 1.2, 2.8, maxf(1.4, jh - 1.2), Color(trim, 0.70))
			_b_line(Vector2(jx, top + 1.0), Vector2(jx, top + minf(4.4, dimensions.y * 0.24)), Color(trim_hi, 0.72), 1.1)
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
	var c_ink62 := Color(ink, 0.62)
	var c_ink34 := Color(ink, 0.34)
	var c_ink00 := Color(ink, 0.0)
	_b_quad_cols(g0, g1, g2, g3, c_ink62, c_ink62, c_ink34, c_ink34)
	# Subtle recessed catch-light molding bevel beneath the cavetto groove.
	if dimensions.x >= 44.0 and dimensions.y >= 12.0:
		_b_line(
			Vector2(left + inset + 3.0, top + 2.0 + groove_h),
			Vector2(right - inset - 3.0, top + 2.0 + groove_h),
			Color(trim_hi, 0.22),
			1.0
		)
	# Tier 2: deeper feathered under-lip overhang AO apron.
	var shadow_h := minf(8.2, dimensions.y * 0.34)
	var p2 := Vector2(right - inset - 4.4, top + 1.8 + groove_h + shadow_h)
	var p3 := Vector2(left + inset + 4.4, top + 1.8 + groove_h + shadow_h)
	_b_quad_cols(g3, g2, p2, p3, c_ink34, c_ink34, c_ink00, c_ink00)
	if dimensions.y >= 56.0:
		# Deep stone piers receive a soft grounded belly gradient & plinth score near their lower chamfer.
		var belly_top := half.y - minf(24.0, dimensions.y * 0.30)
		var b_in := minf(12.0, half.x * 0.16)
		var bp0 := Vector2(left + b_in, belly_top)
		var bp1 := Vector2(right - b_in, belly_top)
		var bp2 := Vector2(right - b_in - 4.0, half.y - 2.0)
		var bp3 := Vector2(left + b_in + 4.0, half.y - 2.0)
		var c_ink38 := Color(ink, 0.38)
		_b_quad_cols(bp0, bp1, bp2, bp3, c_ink00, c_ink00, c_ink38, c_ink38)
		_b_line(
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
			_b_rect(jx - 4.0, top + 0.4, 8.0, kh + 0.4, Color(ink, 0.88))
			_b_rect(jx - 3.0, top + 1.0, 6.0, maxf(2.0, kh - 1.0), Color(trim, 0.86))
			_b_rect(jx - 2.0, top + 2.0, 4.0, maxf(1.4, kh - 3.0), Color(trim.darkened(0.24), 0.82))
			_b_line(Vector2(jx - 2.8, top + 1.2), Vector2(jx + 2.8, top + 1.2), Color(hi, 0.88), 1.2)
			_b_line(Vector2(jx - 1.8, top + 2.1), Vector2(jx + 1.8, top + 2.1), Color(trim_hi, 0.72), 1.0)
			_draw_hex_bolt(Vector2(jx, top + 4.4), 1.45, ink, trim_hi, hi)
			if kh >= 10.5:
				_draw_hex_bolt(Vector2(jx, top + kh - 3.0), 1.35, ink, trim_hi, hi)
			if kh >= 14.0:
				_draw_sunken_pip(Vector2(jx, top + kh * 0.54), 1.0, ink, hi, accent)
		"salt_archive":
			# Double-bevel gilded embossed book-clasp keystone with central sunken wax-ruby pip.
			_b_pent(
				Vector2(jx - 4.6, top + 0.4),
				Vector2(jx + 4.6, top + 0.4),
				Vector2(jx + 3.0, top + kh),
				Vector2(jx, top + kh + 2.2),
				Vector2(jx - 3.0, top + kh),
				Color(ink, 0.86)
			)
			var ik0 := Vector2(jx - 3.4, top + 1.2)
			var ik1 := Vector2(jx + 3.4, top + 1.2)
			var ik2 := Vector2(jx + 2.0, top + kh - 0.8)
			var ik3 := Vector2(jx, top + kh + 0.8)
			var ik4 := Vector2(jx - 2.0, top + kh - 0.8)
			_b_pent(ik0, ik1, ik2, ik3, ik4, Color(trim, 0.82))
			var c_thi := Color(trim_hi, 0.88)
			_b_line(ik0, ik1, c_thi, 1.1)
			_b_line(ik1, ik2, c_thi, 1.1)
			_b_line(ik2, ik3, c_thi, 1.1)
			_b_line(ik3, ik4, c_thi, 1.1)
			_b_line(ik4, ik0, c_thi, 1.1)
			_b_line(Vector2(jx - 3.0, top + 1.2), Vector2(jx + 3.0, top + 1.2), Color(hi, 0.90), 1.1)
			_draw_sunken_pip(Vector2(jx, top + kh * 0.48), 1.45, ink, hi, pendant)
		"string_greenhouse":
			# Double-bevel woody clasp collar with braided vines & knotted amber-bud relief pip.
			_b_quad(
				Vector2(jx - 4.2, top + 0.4),
				Vector2(jx + 4.2, top + 0.4),
				Vector2(jx + 2.8, top + kh),
				Vector2(jx - 2.8, top + kh),
				Color(ink, 0.82)
			)
			_b_quad(
				Vector2(jx - 3.0, top + 1.2),
				Vector2(jx + 3.0, top + 1.2),
				Vector2(jx + 1.8, top + kh - 1.2),
				Vector2(jx - 1.8, top + kh - 1.2),
				Color(trim, 0.78)
			)
			var v0 := Vector2(jx - 3.2, top + 0.8)
			var v1 := Vector2(jx + 1.6, top + kh * 0.48)
			var v2 := Vector2(jx - 1.6, top + kh - 0.6)
			var c_acc := Color(accent, 0.86)
			_b_line(v0, v1, c_acc, 1.5)
			_b_line(v1, v2, c_acc, 1.5)
			_b_line(Vector2(jx - 2.8, top + 1.2), Vector2(jx + 2.8, top + 1.2), Color(hi, 0.84), 1.1)
			_draw_sunken_pip(Vector2(jx, top + kh * 0.46), 1.5, ink, hi, pendant)
		"obsidian_pilgrim":
			# Double-bevel knapped obsidian prism cleat keystone + ember seam + sunken relief pip.
			_b_pent(
				Vector2(jx - 4.4, top + 0.4),
				Vector2(jx + 4.4, top + 0.4),
				Vector2(jx + 2.2, top + kh),
				Vector2(jx, top + kh + 1.6),
				Vector2(jx - 2.6, top + kh * 0.88),
				Color(ink, 0.90)
			)
			_b_quad(
				Vector2(jx - 3.2, top + 1.2),
				Vector2(jx + 3.2, top + 1.2),
				Vector2(jx + 1.4, top + kh - 1.2),
				Vector2(jx - 1.6, top + kh * 0.78),
				Color(trim, 0.84)
			)
			_b_line(Vector2(jx - 3.2, top + 1.2), Vector2(jx + 3.2, top + 1.2), Color(hi, 0.84), 1.2)
			_b_line(Vector2(jx - 0.4, top + 2.8), Vector2(jx + 0.6, top + kh * 0.78), Color(pendant, 0.84), 1.2)
			_draw_sunken_pip(Vector2(jx, top + kh * 0.42), 1.25, ink, hi, pendant)
		"silent_crown":
			# Double-bevel pointed bone-lancet keystone with inlaid gold rib & twin sunken pips.
			_b_pent(
				Vector2(jx - 4.0, top + 0.4),
				Vector2(jx + 4.0, top + 0.4),
				Vector2(jx + 1.8, top + kh),
				Vector2(jx, top + kh + 2.6),
				Vector2(jx - 1.8, top + kh),
				Color(ink, 0.88)
			)
			_b_pent(
				Vector2(jx - 2.8, top + 1.2),
				Vector2(jx + 2.8, top + 1.2),
				Vector2(jx + 1.1, top + kh - 1.0),
				Vector2(jx, top + kh + 1.0),
				Vector2(jx - 1.1, top + kh - 1.0),
				Color(lip, 0.74)
			)
			_b_line(Vector2(jx, top + 1.0), Vector2(jx, top + kh + 1.4), Color(trim_hi, 0.92), 1.3)
			_b_line(Vector2(jx - 2.6, top + 4.6), Vector2(jx + 2.6, top + 4.6), Color(accent, 0.86), 1.1)
			_draw_sunken_pip(Vector2(jx, top + 4.6), 1.25, ink, hi, pendant)
			if kh >= 12.0:
				_draw_sunken_pip(Vector2(jx, top + kh - 2.8), 1.0, ink, hi, trim_hi)
		_:
			# moss_cavern: Double-bevel carved ashlar bell-keystone with recessed bell-notch & twin sunken pips.
			_b_quad(
				Vector2(jx - 4.8, top + 0.4),
				Vector2(jx + 4.8, top + 0.4),
				Vector2(jx + 3.2, top + kh),
				Vector2(jx - 3.2, top + kh),
				Color(ink, 0.86)
			)
			_b_quad(
				Vector2(jx - 3.6, top + 1.2),
				Vector2(jx + 3.6, top + 1.2),
				Vector2(jx + 2.4, top + kh - 1.0),
				Vector2(jx - 2.4, top + kh - 1.0),
				Color(trim, 0.82)
			)
			_b_quad(
				Vector2(jx - 2.4, top + 2.2),
				Vector2(jx + 2.4, top + 2.2),
				Vector2(jx + 1.5, top + kh - 2.2),
				Vector2(jx - 1.5, top + kh - 2.2),
				Color(trim.darkened(0.22), 0.78)
			)
			_b_line(Vector2(jx - 3.4, top + 1.2), Vector2(jx + 3.4, top + 1.2), Color(hi, 0.88), 1.3)
			# Carved bell-notch vertical slit & sunken bronze relief pips.
			_b_line(Vector2(jx, top + 2.2), Vector2(jx, top + minf(6.2, kh * 0.46)), Color(ink, 0.85), 1.3)
			_draw_sunken_pip(Vector2(jx, top + kh * 0.56), 1.25, ink, hi, trim_hi)
			if kh >= 12.0:
				_draw_sunken_pip(Vector2(jx, top + kh - 2.8), 0.95, ink, hi, lip)


func _draw_end_corbels(left: float, right: float, top: float, half: Vector2, ink: Color, lip: Color, hi: Color, trim: Color, trim_hi: Color, pendant: Color, accent: Color) -> void:
	var pad := minf(4.5, half.x * 0.08)
	var cap_w := clampf(dimensions.x * 0.085, 6.5, 12.0)
	var cap_h := clampf(dimensions.y * 0.66, 11.0, 20.0)
	var c_ink88 := Color(ink, 0.88)
	var c_trim_dark := Color(trim.darkened(0.24), 0.80)
	var c_hi58 := Color(hi, 0.58)
	var c_ink65 := Color(ink, 0.65)
	for side: float in [-1.0, 1.0]:
		var outer := side * (half.x - pad)
		var inner := outer - side * cap_w
		var mid_x := outer - side * (cap_w * 0.48)
		_b_pent(
			Vector2(outer, top + 0.5),
			Vector2(inner, top + 0.5),
			Vector2(inner + side * (cap_w * 0.22), top + 4.8),
			Vector2(mid_x, top + cap_h),
			Vector2(outer - side * 1.4, top + cap_h * 0.60),
			c_ink88
		)
		_b_quad(
			Vector2(outer - side * 1.0, top + 1.5),
			Vector2(inner + side * 1.2, top + 1.5),
			Vector2(mid_x, top + cap_h - 1.8),
			Vector2(outer - side * 1.6, top + cap_h * 0.54),
			c_trim_dark
		)
		# Second carved step bevel along upper haunch.
		_b_line(Vector2(inner + side * 1.2, top + 1.1), Vector2(outer - side * 1.0, top + 1.1), c_hi58, 1.2)
		_b_line(Vector2(inner + side * 2.0, top + 2.8), Vector2(outer - side * 1.6, top + 2.8), c_ink65, 1.0)
		match theme_id:
			"rain_foundry":
				# Steel gusset flange rib + paired hexagonal bolt heads.
				_b_line(Vector2(inner + side * 1.8, top + 2.2), Vector2(mid_x, top + cap_h - 2.4), Color(trim_hi, 0.72), 1.2)
				_draw_hex_bolt(Vector2(outer - side * 3.6, top + 4.5), 1.45, ink, trim_hi, hi)
				_draw_hex_bolt(Vector2(outer - side * 3.6, top + cap_h * 0.56), 1.3, ink, trim_hi, hi)
			"salt_archive":
				# Embossed brass book-clasp corner bracket + sunken hinge stud.
				_b_line(Vector2(inner + side * 1.5, top + 3.4), Vector2(outer - side * 1.6, top + 3.4), Color(trim_hi, 0.86), 1.2)
				_b_line(Vector2(inner + side * 2.2, top + 5.6), Vector2(outer - side * 2.2, top + 5.6), Color(accent, 0.74), 1.0)
				_draw_sunken_pip(Vector2(mid_x, top + 6.8), 1.3, ink, hi, pendant)
			"string_greenhouse":
				# Root-bracket corbel + knotted amber bud & curling shoot.
				var s0 := Vector2(outer - side * 1.6, top + 0.6)
				var s1 := Vector2(outer + side * 1.2, top - 1.8)
				var s2 := Vector2(outer - side * 3.8, top - 1.0)
				var c_acc := Color(accent, 0.86)
				_b_line(s0, s1, c_acc, 1.35)
				_b_line(s1, s2, c_acc, 1.35)
				_draw_sunken_pip(Vector2(mid_x, top + 5.4), 1.45, ink, hi, pendant)
			"obsidian_pilgrim":
				# Faceted prism cleat corbel with cleavage ridge & ember fissure.
				_b_line(Vector2(outer - side * 2.0, top + 2.0), Vector2(mid_x, top + cap_h - 2.0), Color(hi, 0.66), 1.15)
				_b_line(Vector2(outer - side * 3.2, top + 3.4), Vector2(mid_x + side * 0.6, top + cap_h - 3.0), Color(pendant, 0.76), 1.1)
			"silent_crown":
				# Carved ivory arch corbel with inlaid gold lancet rib & twin finials.
				var a0 := Vector2(inner + side * 1.6, top + 4.8)
				var a1 := Vector2(mid_x, top + 2.2)
				var a2 := Vector2(outer - side * 1.8, top + 4.8)
				var c_thi := Color(trim_hi, 0.88)
				_b_line(a0, a1, c_thi, 1.2)
				_b_line(a1, a2, c_thi, 1.2)
				_draw_sunken_pip(Vector2(mid_x, top + 6.4), 1.25, ink, hi, pendant)
			_:
				# moss_cavern: Carved stone bell-notch recess + bronze stud + upper shoulder mycena cap.
				_b_line(Vector2(inner + side * 1.4, top + 3.6), Vector2(outer - side * 1.6, top + 3.6), Color(trim_hi, 0.76), 1.2)
				_b_line(Vector2(mid_x, top + 3.6), Vector2(mid_x, top + 6.4), Color(ink, 0.84), 1.3)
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
				_b_rect(sx0, top - 0.8, sx1 - sx0, tooth_h + 1.2, Color(ink, 0.66))
				_b_line(Vector2(sx0 + 0.8, top - 0.3), Vector2(sx1 - 0.8, top - 0.3), Color(lip, 0.88), 2.0)
				_b_line(Vector2(sx0 + 1.5, top - 1.0), Vector2(sx0 + (sx1 - sx0) * 0.62, top - 1.0), Color(hi, 0.80), 1.1)
				# Carved bell-notch V-cut on alternating stone teeth.
				if i % 2 == 0 and (sx1 - sx0) >= 12.0:
					var nx := xm + rng.randf_range(-2.5, 2.5)
					_b_tri(
						Vector2(nx - 2.0, top - 0.8),
						Vector2(nx + 2.0, top - 0.8),
						Vector2(nx, top + 2.4),
						Color(ink, 0.88)
					)
					_b_line(Vector2(nx - 1.6, top - 0.6), Vector2(nx, top + 1.8), Color(trim_hi, 0.62), 0.9)
				if rng.randf() < 0.48:
					var bx := xm + rng.randf_range(-4.0, 4.0)
					if i % 2 == 1:
						_draw_mycena_cap(Vector2(bx, top - 0.5), 1.0, ink, accent, hi)
						_draw_mycena_cap(Vector2(bx + 3.2, top - 0.4), 0.72, ink, lip, hi)
					else:
						_b_line(Vector2(bx, top - 0.5), Vector2(bx - 2.2, top - 2.8), Color(accent, 0.88), 1.3)
						_b_line(Vector2(bx, top - 0.5), Vector2(bx + 2.0, top - 2.4), Color(hi, 0.82), 1.1)

			"rain_foundry":
				# Beveled wet-steel tread plate + corner gusset plates + hexagonal bolt heads.
				_b_rect(sx0, top - 0.5, sx1 - sx0, 3.2, Color(ink, 0.72))
				_b_line(Vector2(sx0 + 0.6, top + 0.1), Vector2(sx1 - 0.6, top + 0.1), Color(lip, 0.86), 1.8)
				_b_line(Vector2(sx0 + 1.4, top - 0.6), Vector2(xm + 3.0, top - 0.6), Color(hi, 0.88), 1.2)
				# Triangular riveted steel gusset plate tucked under alternating plate corners.
				if i % 2 == 0:
					_b_tri(
						Vector2(sx0 + 0.6, top + 2.2),
						Vector2(sx0 + 6.4, top + 2.2),
						Vector2(sx0 + 0.6, top + 6.2),
						Color(ink, 0.76)
					)
					_b_line(Vector2(sx0 + 1.2, top + 2.6), Vector2(sx0 + 5.2, top + 2.6), Color(trim_hi, 0.72), 1.0)
				_draw_hex_bolt(Vector2(xm, top + 2.8), 1.5, ink, trim_hi, hi)

			"salt_archive":
				# Chamfered salt-marble slab + gilded spine inlay + embossed brass book-clasps.
				_b_line(Vector2(sx0, top + 0.2), Vector2(sx1, top + 0.2), Color(lip, 0.90), 2.1)
				_b_line(Vector2(sx0 + 1.0, top - 0.7), Vector2(sx1 - 2.0, top - 0.7), Color(hi, 0.92), 1.1)
				_b_line(Vector2(sx0 + 2.0, top + 2.6), Vector2(sx1 - 2.0, top + 2.6), Color(trim_hi, 0.78), 1.2)
				if i % 2 == 0:
					# Embossed book-clasp strap + hinge barrel + sunken diamond latch.
					_b_rect(xm - 4.4, top + 0.8, 8.8, 3.6, Color(ink, 0.82))
					_b_rect(xm - 3.4, top + 1.4, 6.8, 2.4, Color(trim, 0.84))
					_b_quad(
						Vector2(xm, top + 0.7),
						Vector2(xm + 2.2, top + 2.6),
						Vector2(xm, top + 4.5),
						Vector2(xm - 2.2, top + 2.6),
						Color(trim_hi, 0.92)
					)
					_b_hex(Vector2(xm, top + 2.6), 0.75, Color(pendant, 0.90))

			"string_greenhouse":
				# Braided root/moss cushion + knotted amber buds & tender leaf shoots.
				var c_lip := Color(lip, 0.88)
				_b_line(Vector2(sx0, top + 0.4), Vector2(xm, top - 0.9), c_lip, 2.2)
				_b_line(Vector2(xm, top - 0.9), Vector2(sx1, top + 0.3), c_lip, 2.2)
				_b_line(Vector2(sx0 + 2.0, top - 0.6), Vector2(xm + 2.0, top - 1.2), Color(hi, 0.84), 1.1)
				if rng.randf() < 0.56:
					var lx := xm + rng.randf_range(-4.5, 4.5)
					# Woody root knot collar cradling an amber-rose bud.
					_b_disc(Vector2(lx, top + 0.2), 2.2, Color(ink, 0.84))
					_b_ring(Vector2(lx, top + 0.2), 1.8, 0.0, TAU, 6, Color(trim_hi, 0.82), 1.0)
					_b_line(Vector2(lx, top - 0.4), Vector2(lx - 2.8, top - 3.0), Color(accent, 0.90), 1.35)
					_b_line(Vector2(lx, top - 0.4), Vector2(lx + 2.6, top - 2.5), Color(hi, 0.84), 1.15)
					if rng.randf() < 0.62:
						_b_disc(Vector2(lx, top - 2.2), 1.55, Color(ink, 0.82))
						_b_hex(Vector2(lx, top - 2.2), 1.15, Color(pendant, 0.94))
						_b_hex(Vector2(lx - 0.3, top - 2.5), 0.5, Color(hi, 0.90))

			"obsidian_pilgrim":
				# Knapped obsidian shard bevel + faceted prism cleats + ember fissure.
				var peak_x := lerpf(sx0 + 2.5, sx1 - 2.5, rng.randf_range(0.32, 0.68))
				_b_pent(
					Vector2(sx0, top + 1.8),
					Vector2(peak_x, top - 1.2),
					Vector2(sx1, top + 1.6),
					Vector2(sx1 - 1.5, top + 3.4),
					Vector2(sx0 + 1.5, top + 3.4),
					Color(ink, 0.86)
				)
				# Faceted trapezoidal prism cleat highlight plane.
				_b_quad(
					Vector2(peak_x - 3.2, top + 1.4),
					Vector2(peak_x, top - 1.0),
					Vector2(peak_x + 2.2, top + 1.4),
					Vector2(peak_x - 0.6, top + 2.8),
					Color(lip, 0.64)
				)
				var c_hi84 := Color(hi, 0.84)
				_b_line(Vector2(sx0 + 0.5, top + 0.8), Vector2(peak_x, top - 0.9), c_hi84, 1.25)
				_b_line(Vector2(peak_x, top - 0.9), Vector2(sx1 - 0.5, top + 0.7), c_hi84, 1.25)
				if rng.randf() < 0.44:
					_b_line(Vector2(peak_x, top + 0.8), Vector2(peak_x + rng.randf_range(-2.4, 2.4), top + 4.4), Color(pendant, 0.82), 1.15)

			"silent_crown":
				# Carved ivory crown-lip + inlaid gold lancet ribs & crimson silk stitch knots.
				_b_line(Vector2(sx0, top + 0.1), Vector2(sx1, top + 0.1), Color(lip, 0.92), 2.0)
				_b_line(Vector2(sx0 + 1.2, top - 0.7), Vector2(sx1 - 1.2, top - 0.7), Color(hi, 0.92), 1.1)
				_b_line(Vector2(sx0 + 2.2, top + 2.6), Vector2(sx1 - 2.2, top + 2.6), Color(trim_hi, 0.84), 1.15)
				# Pointed inlaid gold lancet arch rib along slab face.
				if (sx1 - sx0) >= 12.0:
					var c_thi88 := Color(trim_hi, 0.88)
					_b_line(Vector2(xm - 3.6, top + 4.6), Vector2(xm, top + 0.9), c_thi88, 1.15)
					_b_line(Vector2(xm, top + 0.9), Vector2(xm + 3.6, top + 4.6), c_thi88, 1.15)
				if i % 2 == 1 or count <= 2:
					_b_line(Vector2(xm - 1.5, top + 1.0), Vector2(xm + 1.5, top + 3.6), Color(pendant, 0.88), 1.2)
					_b_hex(Vector2(xm, top - 0.9), 1.15, Color(trim_hi, 0.92))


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
				_b_line(Vector2(ax, haunch_y), Vector2(ax, haunch_y + 3.2), Color(ink, 0.86), 1.6)
				_b_quad(
					Vector2(ax - 2.2, haunch_y + 3.0),
					Vector2(ax + 2.2, haunch_y + 3.0),
					Vector2(ax + 3.5, haunch_y + drop - 1.4),
					Vector2(ax - 3.5, haunch_y + drop - 1.4),
					Color(ink, 0.88)
				)
				_b_quad(
					Vector2(ax - 1.5, haunch_y + 3.6),
					Vector2(ax + 1.5, haunch_y + 3.6),
					Vector2(ax + 2.5, haunch_y + drop - 2.0),
					Vector2(ax - 2.5, haunch_y + drop - 2.0),
					Color(pendant, 0.90)
				)
				_b_line(Vector2(ax - 2.6, haunch_y + drop - 1.8), Vector2(ax + 2.6, haunch_y + drop - 1.8), Color(trim_hi, 0.82), 1.0)
				_b_hex(Vector2(ax, haunch_y + drop - 0.6), 1.15, Color(trim_hi, 0.92))

			"rain_foundry":
				# Brass drip-valve cock with hex-bolt collar & glistening water bead.
				_b_rect(ax - 2.2, haunch_y, 4.4, 4.2, Color(ink, 0.88))
				_b_line(Vector2(ax - 3.4, haunch_y + 2.0), Vector2(ax + 3.4, haunch_y + 2.0), Color(accent, 0.90), 1.6)
				_draw_hex_bolt(Vector2(ax, haunch_y + 2.0), 1.25, ink, trim_hi, pendant)
				_b_line(Vector2(ax, haunch_y + 4.0), Vector2(ax, haunch_y + drop - 2.4), Color(trim_hi, 0.84), 1.4)
				_b_disc(Vector2(ax, haunch_y + drop - 0.8), 1.55, Color(pendant, 0.90))

			"salt_archive":
				# Crimson swallowtail bookmark ribbon with embossed clasp head & wax seal dot.
				var r0 := Vector2(ax - 2.5, haunch_y)
				var r1 := Vector2(ax + 2.5, haunch_y)
				var r2 := Vector2(ax + 2.7, haunch_y + drop)
				var r3 := Vector2(ax, haunch_y + drop - 2.4)
				var r4 := Vector2(ax - 2.7, haunch_y + drop)
				_b_swallowtail(r0, r1, r2, r3, r4, Color(pendant, 0.90))
				var c_ink74 := Color(ink, 0.74)
				_b_line(r0, r4, c_ink74, 1.0)
				_b_line(r4, r3, c_ink74, 1.0)
				_b_line(r3, r2, c_ink74, 1.0)
				_b_line(r2, r1, c_ink74, 1.0)
				_b_rect(ax - 2.6, haunch_y, 5.2, 2.2, Color(trim, 0.88))
				_b_disc(Vector2(ax, haunch_y + 2.6), 1.5, Color(trim_hi, 0.94))

			"string_greenhouse":
				# Curling vine tendril & knotted amber blossom bud.
				var sway := -side * 2.2
				var g0 := Vector2(ax, haunch_y)
				var g1 := Vector2(ax + sway, haunch_y + drop * 0.52)
				var g2 := Vector2(ax + sway * 0.4, haunch_y + drop - 1.6)
				var c_acc88 := Color(accent, 0.88)
				_b_line(g0, g1, c_acc88, 1.5)
				_b_line(g1, g2, c_acc88, 1.5)
				_b_disc(Vector2(ax + sway * 0.4, haunch_y + drop - 0.8), 2.0, Color(ink, 0.82))
				_b_disc(Vector2(ax + sway * 0.4, haunch_y + drop - 0.8), 1.55, Color(pendant, 0.92))

			"obsidian_pilgrim":
				# Blackened forged-iron prism mooring ring & iron staple (GLES3-safe non-AA arcs).
				_b_line(Vector2(ax, haunch_y), Vector2(ax, haunch_y + 3.0), Color(ink, 0.90), 2.0)
				_b_ring(Vector2(ax, haunch_y + 5.8), 2.9, 0.0, TAU, 8, Color(ink, 0.92), 2.2)
				_b_ring(Vector2(ax, haunch_y + 5.8), 2.9, -PI * 0.8, -PI * 0.15, 5, Color(trim_hi, 0.84), 1.2)

			"silent_crown":
				# Crimson silk short tassel & inlaid gold lancet bead.
				_b_line(Vector2(ax, haunch_y), Vector2(ax, haunch_y + 3.0), Color(trim_hi, 0.90), 1.3)
				_b_quad(
					Vector2(ax, haunch_y + 1.8),
					Vector2(ax + 1.8, haunch_y + 3.5),
					Vector2(ax, haunch_y + 5.2),
					Vector2(ax - 1.8, haunch_y + 3.5),
					Color(trim_hi, 0.94)
				)
				_b_swallowtail(
					Vector2(ax - 1.2, haunch_y + 4.8),
					Vector2(ax + 1.2, haunch_y + 4.8),
					Vector2(ax + 2.4, haunch_y + drop),
					Vector2(ax, haunch_y + drop - 1.2),
					Vector2(ax - 2.4, haunch_y + drop),
					Color(pendant, 0.90)
				)
