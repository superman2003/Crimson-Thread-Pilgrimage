extends Control
## A quiet room silhouette. Room metadata retains the full survey geometry;
## the overview deliberately omits subpixel platforms and collision edges.
const CARTOGRAPHY_ART_PATH := "res://scripts/ui_cartography_art.gd"
static var _cartography_art_present := -1

static func _art() -> Variant:
	if _cartography_art_present == -1:
		_cartography_art_present = 1 if ResourceLoader.exists(CARTOGRAPHY_ART_PATH) else 0
	if _cartography_art_present == 0:
		return null
	return load(CARTOGRAPHY_ART_PATH)

const PAPER := Color("172321")
const INK := Color("dfcfb0")
const MUTED := Color("8b9c90")
const ACCENT := Color("e7ad7f")
const GOLD := Color("bda176")
## Marker text that carries meaning by colour: danger pins and the remnant knot.
const HAZARD := Color("b44e43")
const REMNANT := Color("e9c276")
## A shortcut or lift not yet opened.
const CLOSED := Color("8d6a5a")
## Player pins by kind, in map_player_pins.KINDS order.
const PIN_KINDS := [Color("b35a38"), Color("9a342f"), Color("486f82")]
## Body text over the old chapter map art when the survey sheet is off.
const LEGACY_INK := Color("dae6d5")

## Hand-inked Shakra-style parchment cartography palette (non-text vector ink).
const DRAFT_FILL := Color("18292a")
const DRAFT_INNER_WASH := Color(0.22, 0.31, 0.30, 0.14)
const DRAFT_HATCH := Color(0.56, 0.66, 0.60, 0.21)
const DRAFT_CROSS_HATCH := Color(0.54, 0.63, 0.58, 0.10)
const DRAFT_BORDER := Color(0.47, 0.56, 0.51, 0.74)
const CHARTED_SHADOW := Color(0.05, 0.08, 0.08, 0.48)
const CHARTED_FILL := Color("283e39")
const CHARTED_VELLUM_GLOW := Color(0.85, 0.74, 0.55, 0.065)
const CHARTED_INNER_RIM := Color(0.83, 0.72, 0.53, 0.35)
const CHARTED_OUTER_HALO := Color(0.06, 0.09, 0.09, 0.44)
const CHARTED_CORNER_TICK := Color(0.91, 0.82, 0.67, 0.86)
const TERRAIN_FILL := Color("1f312a")
const TERRAIN_HATCH := Color(0.09, 0.14, 0.12, 0.45)
const COMPASS_INK := Color(0.87, 0.81, 0.69, 0.22)
const COMPASS_BRASS := Color(0.76, 0.64, 0.45, 0.28)
const COMPASS_NORTH := Color(0.91, 0.68, 0.50, 0.36)

const HATCH_SPACING := 10.0
const CROSS_HATCH_SPACING := 20.0
const DRAFT_DASH_LEN := 5.5
const DRAFT_GAP_LEN := 3.5
const INNER_RIM_INSET := 1.75
const CORNER_TICK_LEN := 3.0
const TERRAIN_MIN_THICKNESS := 7.0
const TERRAIN_HATCH_SPACING := 8.5
const TERRAIN_INSET := 2.4
const COMPASS_MIN_SIZE := Vector2(220.0, 160.0)
const INV_SQRT2 := 0.70710678

var region_id: String = ""
var show_compass_rose: bool = true
var show_scroll_frame: bool = true
var base_rooms: Array[Rect2] = []
var charted_rooms: Array[Rect2] = []
var hidden_rooms: Array[Rect2] = []
var current_room_rect: Rect2 = Rect2()
var terrain: Array[PackedVector2Array] = []
var base_edges: Array[PackedVector2Array] = []
var charted_edges: Array[PackedVector2Array] = []

## Precomputed zero-GC cartography stroke buffers populated in prepare().
var _draft_hatch_lines := PackedVector2Array()
var _draft_cross_lines := PackedVector2Array()
var _draft_dash_lines := PackedVector2Array()
var _charted_inner_hairlines := PackedVector2Array()
var _charted_corner_ticks := PackedVector2Array()
var _charted_corner_points := PackedVector2Array()
var _terrain_hatch_lines := PackedVector2Array()
var draw_pass_count := 0
var last_compass_drawn := false
var last_frame_art_drawn := false
var last_compass_art_drawn := false
var last_tile_art_drawn := false
var last_current_corners_drawn := false

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE

func prepare() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	base_edges = boundaries(base_rooms)
	charted_edges = boundaries(charted_rooms)
	_precompute_draft_hatches()
	_precompute_draft_dashes()
	_precompute_charted_borders_and_corners()
	_precompute_terrain_hatches()
	queue_redraw()

func draft_hatch_segment_count() -> int:
	return (_draft_hatch_lines.size() + _draft_cross_lines.size()) >> 1

func draft_dash_segment_count() -> int:
	return _draft_dash_lines.size() >> 1

func charted_inner_rim_segment_count() -> int:
	return _charted_inner_hairlines.size() >> 1

func charted_corner_tick_count() -> int:
	return _charted_corner_points.size()

func terrain_interior_hatch_count() -> int:
	return _terrain_hatch_lines.size() >> 1

func should_draw_compass_rose() -> bool:
	if not show_compass_rose:
		return false
	if base_rooms.is_empty() and charted_rooms.is_empty():
		return false
	if size.x < COMPASS_MIN_SIZE.x or size.y < COMPASS_MIN_SIZE.y:
		return false
	var parent_node := get_parent()
	if parent_node != null:
		for sibling in parent_node.get_children():
			if sibling == self:
				break
			if sibling is Control and (sibling as Control).visible and sibling.get_script() == get_script():
				var sib_base: Variant = sibling.get("base_rooms")
				var sib_charted: Variant = sibling.get("charted_rooms")
				if (sib_base is Array and not sib_base.is_empty()) or (sib_charted is Array and not sib_charted.is_empty()):
					return false
	return true

static func boundaries(rooms: Array[Rect2]) -> Array[PackedVector2Array]:
	# Subtract covered spans from each rectangle side. This preserves holes
	# and disconnected pockets without outlining internal overlapping walls.
	var spans: Dictionary = {}
	for rect in rooms:
		for side in 4:
			var horizontal := side < 2
			var coordinate := (rect.position.y if side == 0 else rect.end.y) if horizontal else (rect.position.x if side == 2 else rect.end.x)
			var start := rect.position.x if horizontal else rect.position.y
			var finish := rect.end.x if horizontal else rect.end.y
			var outside := coordinate + (-0.001 if side in [0, 2] else 0.001)
			var remaining: Array[Vector2] = [Vector2(start, finish)]
			for other in rooms:
				var low := other.position.y if horizontal else other.position.x
				var high := other.end.y if horizontal else other.end.x
				if outside < low or outside > high: continue
				var cut_start := other.position.x if horizontal else other.position.y
				var cut_end := other.end.x if horizontal else other.end.y
				var next: Array[Vector2] = []
				for interval in remaining:
					if cut_end <= interval.x or cut_start >= interval.y:
						next.append(interval)
					else:
						if cut_start > interval.x: next.append(Vector2(interval.x, cut_start))
						if cut_end < interval.y: next.append(Vector2(cut_end, interval.y))
				remaining = next
			var key := Vector2(1 if horizontal else 0, coordinate)
			if not spans.has(key): spans[key] = []
			spans[key].append_array(remaining)
	var result: Array[PackedVector2Array] = []
	for key: Vector2 in spans:
		var intervals: Array = spans[key]
		intervals.sort_custom(func(a: Vector2, b: Vector2): return a.x < b.x)
		var merged: Array[Vector2] = []
		for interval: Vector2 in intervals:
			if not merged.is_empty() and interval.x <= merged[-1].y + 0.001:
				merged[-1].y = maxf(merged[-1].y, interval.y)
			else:
				merged.append(interval)
		for interval in merged:
			var a := Vector2(interval.x, key.y) if key.x == 1 else Vector2(key.y, interval.x)
			var b := Vector2(interval.y, key.y) if key.x == 1 else Vector2(key.y, interval.y)
			result.append(PackedVector2Array([a, b]))
	return result

static func _subtract_x_interval(intervals: Array[Vector2], cut_low: float, cut_high: float) -> Array[Vector2]:
	if cut_high <= cut_low:
		return intervals
	var next: Array[Vector2] = []
	for span in intervals:
		if cut_high <= span.x or cut_low >= span.y:
			next.append(span)
		else:
			if cut_low > span.x:
				next.append(Vector2(span.x, cut_low))
			if cut_high < span.y:
				next.append(Vector2(cut_high, span.y))
	return next

func _precompute_draft_hatches() -> void:
	_draft_hatch_lines.clear()
	_draft_cross_lines.clear()
	for idx in base_rooms.size():
		var raw_rect := base_rooms[idx]
		if raw_rect.size.x < 3.5 or raw_rect.size.y < 3.5:
			continue
		var rect := raw_rect.grow(-0.75)
		var blockers: Array[Rect2] = []
		for charted in charted_rooms:
			if charted.intersects(rect):
				blockers.append(charted)
		for prev_i in idx:
			var prev := base_rooms[prev_i]
			if prev.intersects(rect):
				blockers.append(prev)

		# Primary +45 deg architect hatch (x + y = c).
		var c_start := ceilf((rect.position.x + rect.position.y) / HATCH_SPACING) * HATCH_SPACING
		var c_end := rect.end.x + rect.end.y
		var c := c_start
		while c <= c_end:
			var x0 := maxf(rect.position.x, c - rect.end.y)
			var x1 := minf(rect.end.x, c - rect.position.y)
			if x1 - x0 >= 2.2:
				var spans: Array[Vector2] = [Vector2(x0, x1)]
				for blk in blockers:
					var bx0 := maxf(blk.position.x, c - blk.end.y)
					var bx1 := minf(blk.end.x, c - blk.position.y)
					spans = _subtract_x_interval(spans, bx0, bx1)
					if spans.is_empty():
						break
				for sp in spans:
					if sp.y - sp.x >= 2.2:
						_draft_hatch_lines.append(Vector2(sp.x, c - sp.x))
						_draft_hatch_lines.append(Vector2(sp.y, c - sp.y))
			c += HATCH_SPACING

		# Faint -45 deg counter cross-hatch (x - y = d).
		var d_start := ceilf((rect.position.x - rect.end.y) / CROSS_HATCH_SPACING) * CROSS_HATCH_SPACING
		var d_end := rect.end.x - rect.position.y
		var d := d_start
		while d <= d_end:
			var x0 := maxf(rect.position.x, d + rect.position.y)
			var x1 := minf(rect.end.x, d + rect.end.y)
			if x1 - x0 >= 2.6:
				var spans: Array[Vector2] = [Vector2(x0, x1)]
				for blk in blockers:
					var bx0 := maxf(blk.position.x, d + blk.position.y)
					var bx1 := minf(blk.end.x, d + blk.end.y)
					spans = _subtract_x_interval(spans, bx0, bx1)
					if spans.is_empty():
						break
				for sp in spans:
					if sp.y - sp.x >= 2.6:
						_draft_cross_lines.append(Vector2(sp.x, sp.x - d))
						_draft_cross_lines.append(Vector2(sp.y, sp.y - d))
			d += CROSS_HATCH_SPACING

func _precompute_draft_dashes() -> void:
	_draft_dash_lines.clear()
	for segment in base_edges:
		if segment.size() < 2:
			continue
		var a := segment[0]
		var b := segment[1]
		var span := a.distance_to(b)
		if span < 0.5:
			continue
		var dir := (b - a) / span
		if span >= 8.0:
			_draft_dash_lines.append(a - dir * 1.4)
			_draft_dash_lines.append(a)
			_draft_dash_lines.append(b)
			_draft_dash_lines.append(b + dir * 1.4)
		var cursor := 0.0
		while cursor < span:
			var seg_end := minf(cursor + DRAFT_DASH_LEN, span)
			if seg_end - cursor >= 0.8:
				_draft_dash_lines.append(a + dir * cursor)
				_draft_dash_lines.append(a + dir * seg_end)
			cursor += DRAFT_DASH_LEN + DRAFT_GAP_LEN

static func _point_in_any_rect(pt: Vector2, rects: Array[Rect2]) -> bool:
	for r in rects:
		if pt.x >= r.position.x - 0.05 and pt.x <= r.end.x + 0.05 and pt.y >= r.position.y - 0.05 and pt.y <= r.end.y + 0.05:
			return true
	return false

static func _corner_key(pt: Vector2) -> Vector2i:
	return Vector2i(int(round(pt.x * 2.0)), int(round(pt.y * 2.0)))

func _precompute_charted_borders_and_corners() -> void:
	_charted_inner_hairlines.clear()
	_charted_corner_ticks.clear()
	_charted_corner_points.clear()
	var horiz_endpoints: Dictionary = {}
	var vert_endpoints: Dictionary = {}
	for segment in charted_edges:
		if segment.size() < 2:
			continue
		var a := segment[0]
		var b := segment[1]
		var span := a.distance_to(b)
		if span < 0.5:
			continue
		var dir := (b - a) / span
		var normal := Vector2(-dir.y, dir.x)
		var mid := (a + b) * 0.5
		var inward := normal if _point_in_any_rect(mid + normal * 0.6, charted_rooms) else -normal
		if span > INNER_RIM_INSET * 2.4:
			var trim := minf(INNER_RIM_INSET, span * 0.25)
			_charted_inner_hairlines.append(a + dir * trim + inward * INNER_RIM_INSET)
			_charted_inner_hairlines.append(b - dir * trim + inward * INNER_RIM_INSET)
		if absf(a.y - b.y) <= 0.25:
			var sx := signf(b.x - a.x)
			if sx != 0.0:
				horiz_endpoints[_corner_key(a)] = [a, sx]
				horiz_endpoints[_corner_key(b)] = [b, -sx]
		elif absf(a.x - b.x) <= 0.25:
			var sy := signf(b.y - a.y)
			if sy != 0.0:
				vert_endpoints[_corner_key(a)] = [a, sy]
				vert_endpoints[_corner_key(b)] = [b, -sy]

	for key in horiz_endpoints:
		if not vert_endpoints.has(key):
			continue
		var h_entry: Array = horiz_endpoints[key]
		var v_entry: Array = vert_endpoints[key]
		var corner: Vector2 = h_entry[0]
		var hx := float(h_entry[1])
		var vy := float(v_entry[1])
		_charted_corner_points.append(corner)
		# 3px architectural corner serif ticks (diagonal corner tick + crisp witness barbs).
		var diag := Vector2(hx, vy).normalized()
		_charted_corner_ticks.append(corner - diag * 1.1)
		_charted_corner_ticks.append(corner + diag * CORNER_TICK_LEN)
		_charted_corner_ticks.append(corner - Vector2(hx * 1.6, 0.0))
		_charted_corner_ticks.append(corner + Vector2(hx * CORNER_TICK_LEN, 0.0))
		_charted_corner_ticks.append(corner - Vector2(0.0, vy * 1.6))
		_charted_corner_ticks.append(corner + Vector2(0.0, vy * CORNER_TICK_LEN))

func _precompute_terrain_hatches() -> void:
	_terrain_hatch_lines.clear()
	for polygon in terrain:
		var count := polygon.size()
		if count < 3:
			continue
		var bounds := Rect2(polygon[0], Vector2.ZERO)
		var u_min := INF
		var u_max := -INF
		for pt in polygon:
			bounds = bounds.expand(pt)
			var u := (pt.x + pt.y) * INV_SQRT2
			u_min = minf(u_min, u)
			u_max = maxf(u_max, u)
		# Thin subpixel platforms stay solid fill only so they never turn into tiny ladders.
		if bounds.size.x < TERRAIN_MIN_THICKNESS or bounds.size.y < TERRAIN_MIN_THICKNESS:
			continue
		var u_cursor := ceilf((u_min + TERRAIN_INSET) / TERRAIN_HATCH_SPACING) * TERRAIN_HATCH_SPACING
		var crossings: Array[float] = []
		while u_cursor <= u_max - TERRAIN_INSET:
			crossings.clear()
			for i in count:
				var p0 := polygon[i]
				var p1 := polygon[(i + 1) % count]
				var u0 := (p0.x + p0.y) * INV_SQRT2
				var u1 := (p1.x + p1.y) * INV_SQRT2
				if (u0 <= u_cursor and u1 > u_cursor) or (u1 <= u_cursor and u0 > u_cursor):
					var t := (u_cursor - u0) / (u1 - u0)
					var v0 := (p0.x - p0.y) * INV_SQRT2
					var v1 := (p1.x - p1.y) * INV_SQRT2
					crossings.append(lerpf(v0, v1, t))
			if crossings.size() >= 2:
				crossings.sort()
				var pair := 0
				while pair + 1 < crossings.size():
					var va := crossings[pair] + TERRAIN_INSET
					var vb := crossings[pair + 1] - TERRAIN_INSET
					if vb - va >= 3.0:
						var seg_v := va
						while seg_v < vb:
							var seg_end := minf(seg_v + 13.0, vb)
							if seg_end - seg_v >= 2.6:
								var a := Vector2((u_cursor + seg_v) * INV_SQRT2, (u_cursor - seg_v) * INV_SQRT2)
								var b := Vector2((u_cursor + seg_end) * INV_SQRT2, (u_cursor - seg_end) * INV_SQRT2)
								if bounds.grow(-1.6).has_point((a + b) * 0.5):
									_terrain_hatch_lines.append(a)
									_terrain_hatch_lines.append(b)
							seg_v += 18.0
					pair += 2
			u_cursor += TERRAIN_HATCH_SPACING

func _draw_segment_pairs(buffer: PackedVector2Array, color: Color, width: float) -> void:
	var n := buffer.size()
	var i := 0
	while i + 1 < n:
		draw_line(buffer[i], buffer[i + 1], color, width, true)
		i += 2

func _resolved_region_id() -> String:
	if not region_id.is_empty():
		return region_id
	var node_name := String(name)
	if node_name.begins_with("WorldSilhouette_"):
		return node_name.trim_prefix("WorldSilhouette_")
	return ""

func _is_hidden_room(rect: Rect2) -> bool:
	if hidden_rooms.is_empty():
		return false
	var mid := rect.get_center()
	for secret_rect in hidden_rooms:
		if secret_rect.grow(0.5).has_point(mid):
			return true
	return false

func _draw() -> void:
	draw_pass_count += 1
	last_frame_art_drawn = false
	last_compass_art_drawn = false
	last_tile_art_drawn = false
	last_current_corners_drawn = false
	var eff_region := _resolved_region_id()
	var art: Variant = _art()
	var has_parchment_tiles: bool = art != null and art.room_parchment_sheet() != null
	var draft_tile_tint: Color = art.chapter_room_tint(eff_region, "draft") if art != null else Color.WHITE
	var explored_tile_tint: Color = art.chapter_room_tint(eff_region, "explored") if art != null else Color.WHITE
	var secret_tile_tint: Color = art.chapter_room_tint(eff_region, "hidden") if art != null else Color.WHITE

	# 1. Uncharted Draft Rooms: slate-parchment wash + gentle C-014 hatched parchment + clipped 45 deg cross-hatching + dashed charcoal borders.
	for rect in base_rooms:
		draw_rect(rect, DRAFT_FILL)
		if has_parchment_tiles and rect.size.x >= 8.0 and rect.size.y >= 8.0:
			if bool(art.draw_room_tile(self, "hatched", rect, draft_tile_tint, 8.0)):
				last_tile_art_drawn = true
		if rect.size.x > 5.0 and rect.size.y > 5.0:
			draw_rect(rect.grow(-1.5), DRAFT_INNER_WASH, false, 1.0)
	_draw_segment_pairs(_draft_cross_lines, DRAFT_CROSS_HATCH, 1.0)
	_draw_segment_pairs(_draft_hatch_lines, DRAFT_HATCH, 1.0)
	_draw_segment_pairs(_draft_dash_lines, DRAFT_BORDER, 1.15)

	# 2. Charted Rooms: exterior drop-shadow relief + warm illuminated vellum ink-wash + 6-chapter C-014 parchment watercolor blend.
	var shadow_offset := Vector2(2.0, 2.2)
	for rect in charted_rooms:
		draw_rect(Rect2(rect.position + shadow_offset, rect.size), CHARTED_SHADOW)
	for rect in charted_rooms:
		draw_rect(rect, CHARTED_FILL)
		if has_parchment_tiles and rect.size.x >= 6.0 and rect.size.y >= 6.0:
			var is_secret := _is_hidden_room(rect)
			var tile_key := "dashed" if is_secret else "explored"
			var tile_tint := secret_tile_tint if is_secret else explored_tile_tint
			if bool(art.draw_room_tile(self, tile_key, rect, tile_tint, 10.0)):
				last_tile_art_drawn = true
		if rect.size.x > 6.0 and rect.size.y > 6.0:
			draw_rect(rect.grow(-2.2), CHARTED_VELLUM_GLOW)

	# 3. Solid Terrain Cutouts: deep mossy-charcoal carved rock + strictly interior rock-cut hatches.
	# No perimeter strokes on terrain: they previously turned every platform
	# into a tiny ladder and doubled shared room boundaries.
	for polygon in terrain:
		if polygon.size() >= 3:
			draw_colored_polygon(polygon, TERRAIN_FILL)
	_draw_segment_pairs(_terrain_hatch_lines, TERRAIN_HATCH, 1.05)

	# 4. Double-stroked calligraphic inked boundaries + 3px architectural corner serif ticks/rivets.
	_draw_segment_pairs(_charted_inner_hairlines, CHARTED_INNER_RIM, 1.0)
	for polygon in charted_edges:
		edge(polygon, CHARTED_OUTER_HALO, 2.8)
	for polygon in charted_edges:
		edge(polygon, INK, 1.6)
	_draw_segment_pairs(_charted_corner_ticks, CHARTED_CORNER_TICK, 1.25)
	for corner in _charted_corner_points:
		draw_circle(corner, 1.35, CHARTED_CORNER_TICK)

	# 4b. Current room gilded corner clasps (C-014 current_nw/ne/sw/se) without dimming room interior.
	if current_room_rect.size.x >= 10.0 and current_room_rect.size.y >= 10.0:
		var current_tint: Color = art.chapter_room_tint(eff_region, "current") if art != null else Color.WHITE
		if has_parchment_tiles and bool(art.draw_current_room_corners(self, current_room_rect, current_tint)):
			last_current_corners_drawn = true
		else:
			_draw_current_room_fallback_brackets(current_room_rect)

	# 5. Cartographer's Scroll Frame (C-013 frame) & 8-point Compass Rose (C-013 compass) + Scale Cartouche in quiet margin.
	last_compass_drawn = should_draw_compass_rose()
	if last_compass_drawn:
		if show_scroll_frame and art != null:
			last_frame_art_drawn = bool(art.draw_scroll_frame(self, Rect2(Vector2.ZERO, size), Color(0.92, 0.87, 0.78, 0.58)))
		_draw_compass_rose_and_cartouche(art)

func _draw_current_room_fallback_brackets(rect: Rect2) -> void:
	var arm := clampf(minf(rect.size.x, rect.size.y) * 0.24, 4.0, 10.0)
	var col := Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.88)
	var tl := rect.position
	var tr := Vector2(rect.end.x, rect.position.y)
	var bl := Vector2(rect.position.x, rect.end.y)
	var br := rect.end
	draw_line(tl, tl + Vector2(arm, 0.0), col, 1.6)
	draw_line(tl, tl + Vector2(0.0, arm), col, 1.6)
	draw_line(tr, tr + Vector2(-arm, 0.0), col, 1.6)
	draw_line(tr, tr + Vector2(0.0, arm), col, 1.6)
	draw_line(bl, bl + Vector2(arm, 0.0), col, 1.6)
	draw_line(bl, bl + Vector2(0.0, -arm), col, 1.6)
	draw_line(br, br + Vector2(-arm, 0.0), col, 1.6)
	draw_line(br, br + Vector2(0.0, -arm), col, 1.6)

func _draw_compass_rose_and_cartouche(art: Variant = null) -> void:
	var roomy := size.x >= 320.0 and size.y >= 220.0
	var r := 17.0 if roomy else 12.5
	var center := Vector2(48.0, size.y - 44.0) if roomy else Vector2(34.0, size.y - 32.0)
	if art != null and bool(art.draw_compass_rose(self, center, r * 1.48, Color(0.96, 0.91, 0.82, 0.56))):
		last_compass_art_drawn = true
	else:
		draw_arc(center, r, 0.0, TAU, 28, COMPASS_INK, 1.05, true)
		draw_arc(center, r * 0.74, 0.0, TAU, 24, COMPASS_BRASS, 0.95, true)
		for tick_i in 16:
			var ang := TAU * float(tick_i) / 16.0
			var dir := Vector2(cos(ang), sin(ang))
			var inner_k := 0.78 if (tick_i % 2 == 0) else 0.86
			draw_line(center + dir * (r * inner_k), center + dir * r, COMPASS_INK, 0.9, true)
		# 4 intercardinal minor points (NE, SE, SW, NW).
		for diag_i in 4:
			var ang := PI * 0.25 + PI * 0.5 * float(diag_i)
			var dir := Vector2(cos(ang), sin(ang))
			var side := Vector2(-dir.y, dir.x) * (r * 0.14)
			draw_colored_polygon(PackedVector2Array([
				center,
				center + dir * (r * 0.30) + side,
				center + dir * (r * 0.90),
			]), COMPASS_BRASS)
			draw_colored_polygon(PackedVector2Array([
				center,
				center + dir * (r * 0.90),
				center + dir * (r * 0.30) - side,
			]), COMPASS_INK)
		# 4 cardinal bevelled points (North elongated fleur tip).
		for card_i in 4:
			var ang := -PI * 0.5 + PI * 0.5 * float(card_i)
			var dir := Vector2(cos(ang), sin(ang))
			var side := Vector2(-dir.y, dir.x) * (r * 0.20)
			var tip_len := r * (1.45 if card_i == 0 else 1.18)
			var lit_col := COMPASS_NORTH if card_i == 0 else COMPASS_BRASS
			draw_colored_polygon(PackedVector2Array([
				center,
				center + dir * (r * 0.26) + side,
				center + dir * tip_len,
			]), lit_col)
			draw_colored_polygon(PackedVector2Array([
				center,
				center + dir * tip_len,
				center + dir * (r * 0.26) - side,
			]), COMPASS_INK)
		draw_circle(center, 2.2, COMPASS_BRASS)
		draw_circle(center, 1.0, COMPASS_NORTH)

	# Scale bar cartouche beside the compass rose (pure vector rule, zero text literals).
	var scale_w := 36.0 if roomy else 24.0
	if center.x + r * 1.65 + scale_w + 12.0 <= size.x:
		var bar_origin := center + Vector2(r * 1.65, r * 0.48)
		var seg_w := scale_w / 3.0
		var bar_h := 3.2 if roomy else 2.6
		for seg_i in 3:
			var seg_rect := Rect2(bar_origin + Vector2(float(seg_i) * seg_w, -bar_h * 0.5), Vector2(seg_w, bar_h))
			if seg_i % 2 == 0:
				draw_rect(seg_rect, COMPASS_BRASS)
			draw_rect(seg_rect, COMPASS_INK, false, 0.95)
		draw_line(bar_origin + Vector2(0.0, -bar_h * 1.3), bar_origin + Vector2(0.0, bar_h * 1.3), COMPASS_INK, 1.0, true)
		draw_line(bar_origin + Vector2(scale_w, -bar_h * 1.3), bar_origin + Vector2(scale_w, bar_h * 1.3), COMPASS_INK, 1.0, true)

func edge(segment: PackedVector2Array, color: Color, width: float) -> void:
	draw_line(segment[0], segment[1], color, width, true)
