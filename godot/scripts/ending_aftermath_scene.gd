extends Node2D
## N05 / R13-5: what the chosen ending left at a region's shrine. Drawn beside
## the lamp the player rests at, so the change is seen in the world, not only
## read in the journal. Colours follow the ending gates.
## Compact non-AA polygons and lines (< 50 primitives per memorial) for GLES3 safety.
const LOOKS := {"bells": Color("f6d27a"), "barrier": Color("e8746f"), "names": Color("84e8f2")}
const PAL_INK := Color("091216")
const PAL_STONE_DARK := Color("121b20")
const PAL_STONE_MID := Color("1e2c33")
const PAL_STONE_EDGE := Color("3b4d56")
const PAL_IRON_DARK := Color("182229")
const PAL_IRON_MID := Color("364650")
const PAL_IRON_HIGHLIGHT := Color("8ca1ab")
const PAL_BRASS_DARK := Color("594326")
const PAL_BRASS_MID := Color("a88551")
const PAL_CRIMSON_CHAIN := Color("8f2d32")
const PAL_TIDE_DEEP := Color("0d1c24")
const PAL_TIDE_MID := Color("1b3540")
const PAL_SLATE_DARK := Color("0d181c")
const PAL_IVORY_GLOW := Color("f5ead2")

var look := "bells"
var elapsed := 0.0
var motion := preload("res://scripts/decorative_motion.gd").new()


func _ready() -> void:
	# Behind wayfinding signs (portal signs draw at -1): a decoration never hides a route.
	z_index = -2


func _process(delta: float) -> void:
	if motion.step(self, delta):
		elapsed = motion.elapsed
		queue_redraw()


func _rotate_points(origin: Vector2, points: Array[Vector2], angle: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for pt in points:
		out.append(origin + pt.rotated(angle))
	return out


func _diamond(center: Vector2, rx: float, ry: float) -> PackedVector2Array:
	return PackedVector2Array([
		center + Vector2(0.0, -ry),
		center + Vector2(rx, 0.0),
		center + Vector2(0.0, ry),
		center + Vector2(-rx, 0.0)
	])


func _draw() -> void:
	var tint: Color = LOOKS.get(look, LOOKS.bells)
	match look:
		"bells":
			_draw_bells(tint)
		"barrier":
			_draw_barrier(tint)
		"names":
			_draw_names(tint)
		_:
			_draw_bells(tint)


## ending_a (auric gold): carved gothic belfry arch & crossbeam yoke, forged
## bronze bell with crown loop, lower lip rim & swinging clapper, stone plinth
## base, layered fading golden acoustic overtone arcs & rising chime dust motes.
func _draw_bells(tint: Color) -> void:
	var swing := sin(elapsed * 2.4) * 0.20
	var clapper_swing := sin(elapsed * 2.4 - 0.34) * 0.27
	var hang := Vector2(0.0, -104.0)

	# Stepped carved stone plinth anchored cleanly to floor y = 0.
	var plinth_low := PackedVector2Array([
		Vector2(-42.0, 0.0), Vector2(-39.0, -10.0), Vector2(39.0, -10.0), Vector2(42.0, 0.0)
	])
	var plinth_high := PackedVector2Array([
		Vector2(-34.0, -10.0), Vector2(-31.0, -18.0), Vector2(31.0, -18.0), Vector2(34.0, -10.0)
	])
	draw_colored_polygon(plinth_low, PAL_STONE_DARK)
	draw_colored_polygon(plinth_high, PAL_STONE_MID)
	draw_line(Vector2(-31.0, -18.0), Vector2(31.0, -18.0), Color(tint, 0.56), 1.6)
	draw_polyline(PackedVector2Array([
		Vector2(-42.0, 0.0), Vector2(-39.0, -10.0), Vector2(-34.0, -10.0), Vector2(-31.0, -18.0),
		Vector2(31.0, -18.0), Vector2(34.0, -10.0), Vector2(39.0, -10.0), Vector2(42.0, 0.0)
	]), PAL_STONE_EDGE, 1.4)

	# Carved gothic pointed belfry arch & recessed lancet niche.
	var belfry_outer := PackedVector2Array([
		Vector2(-31.0, -18.0), Vector2(-31.0, -102.0), Vector2(-35.0, -106.0),
		Vector2(-30.0, -115.0), Vector2(-18.0, -128.0), Vector2(0.0, -138.0),
		Vector2(18.0, -128.0), Vector2(30.0, -115.0), Vector2(35.0, -106.0),
		Vector2(31.0, -102.0), Vector2(31.0, -18.0)
	])
	var belfry_niche := PackedVector2Array([
		Vector2(-22.0, -18.0), Vector2(-22.0, -98.0), Vector2(-17.0, -112.0),
		Vector2(0.0, -124.0), Vector2(17.0, -112.0), Vector2(22.0, -98.0), Vector2(22.0, -18.0)
	])
	draw_colored_polygon(belfry_outer, PAL_STONE_DARK)
	draw_colored_polygon(belfry_niche, Color(PAL_INK, 0.88))
	draw_polyline(PackedVector2Array([
		Vector2(-27.0, -18.0), Vector2(-27.0, -100.0), Vector2(-23.0, -110.0)
	]), PAL_STONE_MID, 2.2)
	draw_polyline(PackedVector2Array([
		Vector2(27.0, -18.0), Vector2(27.0, -100.0), Vector2(23.0, -110.0)
	]), PAL_STONE_MID, 2.2)
	draw_polyline(belfry_outer, Color(tint, 0.72), 1.8)
	draw_polyline(belfry_niche, PAL_STONE_EDGE, 1.5)
	draw_colored_polygon(_diamond(Vector2(0.0, -142.0), 4.0, 6.5), Color(tint, 0.88))

	# Crossbeam yoke & twin mounting pins.
	draw_rect(Rect2(Vector2(-27.0, -108.0), Vector2(54.0, 7.0)), PAL_IRON_DARK)
	draw_line(Vector2(-27.0, -107.0), Vector2(27.0, -107.0), PAL_BRASS_MID, 1.6)
	draw_circle(Vector2(-21.0, -104.5), 2.2, PAL_BRASS_MID)
	draw_circle(Vector2(21.0, -104.5), 2.2, PAL_BRASS_MID)

	# Forged bronze bell with crown loop, lower lip rim & swinging clapper.
	var crown_pts: Array[Vector2] = [
		Vector2(-4.5, -2.0), Vector2(-6.0, 5.0), Vector2(6.0, 5.0), Vector2(4.5, -2.0)
	]
	var bell_pts: Array[Vector2] = [
		Vector2(-7.0, 4.0), Vector2(-12.0, 14.0), Vector2(-15.0, 27.0), Vector2(-20.0, 35.0),
		Vector2(20.0, 35.0), Vector2(15.0, 27.0), Vector2(12.0, 14.0), Vector2(7.0, 4.0)
	]
	var sheen_pts: Array[Vector2] = [
		Vector2(-5.5, 6.0), Vector2(-10.5, 16.0), Vector2(-15.5, 32.5),
		Vector2(-7.5, 32.5), Vector2(-4.5, 16.0), Vector2(-1.5, 6.0)
	]
	var bell_poly := _rotate_points(hang, bell_pts, swing)
	var bell_shadow := _rotate_points(hang + Vector2(1.5, 2.0), bell_pts, swing)
	draw_colored_polygon(_rotate_points(hang, crown_pts, swing), PAL_BRASS_MID)
	draw_colored_polygon(bell_shadow, Color(PAL_BRASS_DARK, 0.82))
	draw_colored_polygon(bell_poly, Color(tint.darkened(0.14), 0.94))
	draw_colored_polygon(_rotate_points(hang, sheen_pts, swing), Color(PAL_IVORY_GLOW, 0.34))
	var bell_outline := bell_poly.duplicate()
	bell_outline.append(bell_poly[0])
	draw_polyline(bell_outline, Color(tint, 0.94), 1.6)
	draw_line(
		hang + Vector2(-18.5, 33.0).rotated(swing),
		hang + Vector2(18.5, 33.0).rotated(swing),
		Color(PAL_IVORY_GLOW, 0.82), 2.2
	)
	draw_line(
		hang + Vector2(-13.0, 21.0).rotated(swing),
		hang + Vector2(13.0, 21.0).rotated(swing),
		Color(PAL_BRASS_DARK, 0.78), 1.6
	)
	var clapper_tip := hang + Vector2(0.0, 40.5).rotated(clapper_swing)
	draw_line(hang + Vector2(0.0, 22.0).rotated(swing), clapper_tip, PAL_BRASS_DARK, 2.2)
	draw_circle(clapper_tip, 3.6, Color(tint, 0.95))
	draw_circle(clapper_tip + Vector2(-1.0, -1.0), 1.3, Color(PAL_IVORY_GLOW, 0.9))

	# Layered fading golden acoustic overtone arcs (non-AA, GLES3-safe).
	var mouth := hang + Vector2(0.0, 30.0)
	for ring in 3:
		var t := fmod(elapsed * 0.48 + float(ring) / 3.0, 1.0)
		var radius := 24.0 + t * 66.0
		var alpha := 0.54 * (1.0 - t)
		draw_arc(mouth, radius, PI * 1.12, PI * 1.88, 18, Color(tint, alpha), 2.0)
	for echo in 2:
		var et := fmod(elapsed * 0.48 + float(echo) * 0.5 + 0.16, 1.0)
		draw_arc(mouth, 18.0 + et * 50.0, PI * 1.22, PI * 1.78, 14, Color(PAL_IVORY_GLOW, 0.30 * (1.0 - et)), 1.2)

	# Rising golden chime dust motes anchored to elapsed.
	for idx in 5:
		var phase := fmod(elapsed * (0.22 + float(idx % 3) * 0.05) + float(idx) * 0.21, 1.0)
		var mx := -26.0 + float(idx) * 13.0 + sin(elapsed * 1.4 + float(idx) * 1.7) * 5.0
		var my := -24.0 - phase * 102.0
		var ma := sin(phase * PI) * 0.74
		draw_circle(Vector2(mx, my), 1.5 + float(idx % 2) * 0.6, Color(tint, ma))


## ending_b (crimson-coral): arrested iron bell bound in crimson suture chains
## with glowing fracture seam, chiseled stepped ashlar seawall masonry with
## mortar bevels & iron tie-clamps, and layered dark-tide crest + crimson foam.
func _draw_barrier(tint: Color) -> void:
	var hang := Vector2(-46.0, -110.0)
	var pulse := 0.5 + 0.5 * sin(elapsed * 2.2)

	# Forged iron gallows post & overhanging yoke holding the arrested bell.
	var post := PackedVector2Array([
		Vector2(-75.0, 0.0), Vector2(-73.0, -114.0), Vector2(-65.0, -114.0), Vector2(-63.0, 0.0)
	])
	draw_colored_polygon(post, PAL_IRON_DARK)
	draw_rect(Rect2(Vector2(-75.0, -116.0), Vector2(54.0, 7.0)), PAL_IRON_DARK)
	draw_line(Vector2(-65.0, -86.0), Vector2(-46.0, -109.0), PAL_IRON_MID, 2.6)
	draw_line(Vector2(-72.0, -2.0), Vector2(-72.0, -114.0), Color(PAL_IRON_HIGHLIGHT, 0.52), 1.4)

	# Arrested iron bell (stationary) with glowing crimson fracture seam.
	var bell := PackedVector2Array([
		hang + Vector2(-6.0, 4.0), hang + Vector2(-12.0, 16.0), hang + Vector2(-15.0, 28.0),
		hang + Vector2(-19.0, 36.0), hang + Vector2(19.0, 36.0), hang + Vector2(15.0, 28.0),
		hang + Vector2(12.0, 16.0), hang + Vector2(6.0, 4.0)
	])
	var bell_flank := PackedVector2Array([
		hang + Vector2(-6.0, 5.0), hang + Vector2(-14.0, 28.0), hang + Vector2(-17.5, 34.5),
		hang + Vector2(-5.0, 34.5), hang + Vector2(-3.0, 17.0)
	])
	draw_colored_polygon(bell, PAL_IRON_DARK)
	draw_colored_polygon(bell_flank, Color(tint.darkened(0.54), 0.72))
	var bell_rim := bell.duplicate()
	bell_rim.append(bell[0])
	draw_polyline(bell_rim, PAL_IRON_MID, 1.7)
	draw_circle(hang + Vector2(0.0, 38.0), 3.4, PAL_IRON_MID)

	var crack := PackedVector2Array([
		hang + Vector2(2.0, 7.0), hang + Vector2(-4.0, 16.0),
		hang + Vector2(4.0, 24.0), hang + Vector2(-2.0, 34.5)
	])
	draw_polyline(crack, Color(tint, 0.44 + 0.24 * pulse), 4.0)
	draw_polyline(crack, Color(PAL_IVORY_GLOW, 0.72 + 0.20 * pulse), 1.5)

	# Crimson suture chains binding the arrested bell tightly to the post & foot.
	var chain_a := PackedVector2Array([Vector2(-69.0, -90.0), hang + Vector2(-13.0, 19.0), hang + Vector2(14.0, 26.0), Vector2(-22.0, -78.0)])
	var chain_b := PackedVector2Array([Vector2(-68.0, -68.0), hang + Vector2(-16.0, 33.0), hang + Vector2(17.0, 31.0), Vector2(-12.0, -40.0)])
	draw_polyline(chain_a, PAL_CRIMSON_CHAIN, 2.8)
	draw_polyline(chain_b, PAL_CRIMSON_CHAIN, 2.6)
	draw_line(hang + Vector2(-13.0, 19.0), hang + Vector2(14.0, 26.0), Color(tint, 0.86), 1.3)
	draw_line(hang + Vector2(-16.0, 33.0), hang + Vector2(17.0, 31.0), Color(tint, 0.86), 1.3)
	for link_pos: Vector2 in [Vector2(-62.0, -88.0), hang + Vector2(-1.0, 22.0), Vector2(-26.0, -58.0)]:
		draw_rect(Rect2(link_pos - Vector2(3.5, 4.0), Vector2(7.0, 8.0)), Color(tint, 0.82), false, 1.5)

	# Chiseled stepped ashlar seawall masonry with mortar bevels & iron tie-clamps.
	var wall_shadow := PackedVector2Array([
		Vector2(8.0, 0.0), Vector2(8.0, -16.0), Vector2(14.0, -16.0), Vector2(14.0, -32.0),
		Vector2(24.0, -32.0), Vector2(24.0, -48.0), Vector2(38.0, -48.0), Vector2(38.0, -64.0),
		Vector2(66.0, -64.0), Vector2(66.0, -48.0), Vector2(82.0, -48.0), Vector2(82.0, -32.0),
		Vector2(92.0, -32.0), Vector2(92.0, -16.0), Vector2(98.0, -16.0), Vector2(98.0, 0.0)
	])
	draw_colored_polygon(wall_shadow, PAL_INK)

	var block_rects: Array[Rect2] = [
		Rect2(10.0, -15.0, 27.0, 14.0), Rect2(39.0, -15.0, 27.0, 14.0), Rect2(68.0, -15.0, 28.0, 14.0),
		Rect2(16.0, -31.0, 24.0, 14.0), Rect2(42.0, -31.0, 24.0, 14.0), Rect2(68.0, -31.0, 22.0, 14.0),
		Rect2(26.0, -47.0, 25.0, 14.0), Rect2(53.0, -47.0, 27.0, 14.0),
		Rect2(40.0, -63.0, 24.0, 14.0)
	]
	for idx in block_rects.size():
		var tone := PAL_STONE_MID if idx % 2 == 0 else PAL_STONE_DARK
		draw_rect(block_rects[idx], tone.lerp(tint.darkened(0.55), 0.24))

	# Course mortar top-edge bevel highlights + stepped masonry chisel outline.
	draw_line(Vector2(10.0, -15.0), Vector2(96.0, -15.0), Color(tint, 0.44), 1.3)
	draw_line(Vector2(16.0, -31.0), Vector2(90.0, -31.0), Color(tint, 0.50), 1.3)
	draw_line(Vector2(26.0, -47.0), Vector2(80.0, -47.0), Color(tint, 0.58), 1.3)
	draw_line(Vector2(40.0, -63.0), Vector2(64.0, -63.0), Color(tint, 0.72), 1.5)
	draw_polyline(wall_shadow, Color(PAL_STONE_EDGE, 0.82), 1.4)

	# Forged iron tie-clamps bridging masonry joints.
	for clamp_pos: Vector2 in [Vector2(38.0, -23.0), Vector2(67.0, -23.0), Vector2(52.0, -39.0)]:
		draw_rect(Rect2(clamp_pos - Vector2(6.0, 2.5), Vector2(12.0, 5.0)), PAL_IRON_DARK)
		draw_circle(clamp_pos, 1.8, Color(tint, 0.85))

	# Layered dark-tide crest & specular crimson-lit foam shimmer breathing at the seawall foot.
	# Clamp crest vertices strictly above bottom baseline y = 3.0 so polygons never self-intersect.
	var level := -5.0 + sin(elapsed * 1.6) * 2.4
	var crest_pts := PackedVector2Array()
	var deep_poly := PackedVector2Array([Vector2(-8.0, 3.0)])
	var mid_poly := PackedVector2Array([Vector2(-8.0, 3.0)])
	for step in 7:
		var wx := -8.0 + float(step) * 19.0
		var wy := minf(-1.2, level + sin(elapsed * 2.3 + float(step) * 1.15) * 1.9)
		var mid_y := minf(1.2, wy + 2.0 + cos(elapsed * 1.9 + float(step)) * 0.6)
		crest_pts.append(Vector2(wx, wy))
		deep_poly.append(Vector2(wx, wy))
		mid_poly.append(Vector2(wx, mid_y))
	deep_poly.append(Vector2(106.0, 3.0))
	mid_poly.append(Vector2(106.0, 3.0))
	draw_colored_polygon(deep_poly, Color(PAL_TIDE_DEEP, 0.92))
	draw_colored_polygon(mid_poly, Color(PAL_TIDE_MID, 0.78))
	draw_polyline(crest_pts, Color(tint, 0.66 + 0.22 * pulse), 2.0)
	for foam_i in 3:
		var fx := 6.0 + float(foam_i) * 32.0 + sin(elapsed * 1.8 + float(foam_i) * 2.1) * 4.5
		var fy := minf(0.4, level + 0.8 + sin(elapsed * 2.3 + float(foam_i) * 1.6) * 1.2)
		draw_line(Vector2(fx, fy), Vector2(fx + 14.0, fy), Color(PAL_IVORY_GLOW, 0.42 + 0.26 * pulse), 1.4)


## ending_c (cyan-ice): wrought-iron watch-lectern & gothic gable hood, hanging
## watch-lantern casting a soft cyan-ivory halo, engraved slate rota tablet with
## brass corner rivets, and 6 inscribed nameplate bars with a lit cursor pip.
func _draw_names(tint: Color) -> void:
	var board := Rect2(Vector2(20.0, -110.0), Vector2(62.0, 84.0))
	var mid_x := board.position.x + board.size.x * 0.5
	var lantern_sway := sin(elapsed * 1.8) * 1.8
	var lantern_pulse := 0.5 + 0.5 * sin(elapsed * 2.6)

	# Stepped stone pedestal base resting firmly at y = 0.
	draw_rect(Rect2(Vector2(14.0, -8.0), Vector2(74.0, 8.0)), PAL_STONE_DARK)
	draw_rect(Rect2(Vector2(20.0, -14.0), Vector2(62.0, 6.0)), PAL_STONE_MID)

	# Wrought-iron watch-lectern scrolled legs & arched gothic cross-brace.
	draw_polyline(PackedVector2Array([
		Vector2(30.0, -14.0), Vector2(34.0, -21.0), Vector2(34.0, -28.0)
	]), PAL_IRON_MID, 3.0)
	draw_polyline(PackedVector2Array([
		Vector2(72.0, -14.0), Vector2(68.0, -21.0), Vector2(68.0, -28.0)
	]), PAL_IRON_MID, 3.0)
	draw_polyline(PackedVector2Array([
		Vector2(34.0, -22.0), Vector2(mid_x, -16.0), Vector2(68.0, -22.0)
	]), Color(PAL_IRON_HIGHLIGHT, 0.72), 1.8)
	draw_colored_polygon(_diamond(Vector2(mid_x, -19.0), 3.6, 3.6), PAL_BRASS_MID)

	# Gothic pointed gable hood sheltering the watch-rota tablet.
	var hood_outer := PackedVector2Array([
		Vector2(12.0, -108.0), Vector2(18.0, -120.0), Vector2(mid_x, -142.0),
		Vector2(84.0, -120.0), Vector2(90.0, -108.0), Vector2(82.0, -112.0),
		Vector2(mid_x, -132.0), Vector2(20.0, -112.0)
	])
	var hood_shadow := PackedVector2Array([
		Vector2(20.0, -110.0), Vector2(mid_x, -132.0), Vector2(82.0, -110.0)
	])
	draw_colored_polygon(hood_outer, PAL_IRON_DARK)
	draw_colored_polygon(hood_shadow, Color(PAL_INK, 0.82))
	draw_polyline(PackedVector2Array([
		Vector2(12.0, -108.0), Vector2(18.0, -120.0), Vector2(mid_x, -142.0),
		Vector2(84.0, -120.0), Vector2(90.0, -108.0)
	]), Color(tint, 0.80), 1.8)
	draw_colored_polygon(_diamond(Vector2(mid_x, -146.0), 3.5, 5.5), Color(tint, 0.88))

	# Hanging watch-lantern casting a soft cyan-ivory halo beneath the gable peak.
	var lantern_c := Vector2(mid_x + lantern_sway, -120.0)
	draw_circle(lantern_c, 22.0 + lantern_pulse * 3.0, Color(tint, 0.08 + 0.04 * lantern_pulse))
	draw_circle(lantern_c, 13.0 + lantern_pulse * 1.5, Color(tint, 0.14 + 0.05 * lantern_pulse))
	draw_circle(lantern_c, 7.0, Color(PAL_IVORY_GLOW, 0.24 + 0.08 * lantern_pulse))
	draw_line(Vector2(mid_x, -132.0), lantern_c + Vector2(0.0, -5.0), PAL_IRON_HIGHLIGHT, 1.4)
	draw_colored_polygon(PackedVector2Array([
		lantern_c + Vector2(-4.5, -5.0), lantern_c + Vector2(4.5, -5.0),
		lantern_c + Vector2(3.5, 5.5), lantern_c + Vector2(-3.5, 5.5)
	]), PAL_IRON_DARK)
	draw_colored_polygon(_diamond(lantern_c, 3.2, 4.4), Color(PAL_IVORY_GLOW, 0.92))
	draw_polyline(PackedVector2Array([
		lantern_c + Vector2(0.0, -4.4), lantern_c + Vector2(3.2, 0.0),
		lantern_c + Vector2(0.0, 4.4), lantern_c + Vector2(-3.2, 0.0), lantern_c + Vector2(0.0, -4.4)
	]), Color(tint, 0.90), 1.2)

	# Engraved slate rota tablet with brass corner rivets.
	draw_rect(board, Color(PAL_SLATE_DARK, 0.94))
	draw_rect(board.grow(-3.0), Color(PAL_IRON_MID, 0.65), false, 1.2)
	draw_rect(board, Color(tint, 0.84), false, 1.8)
	draw_line(Vector2(board.position.x + 8.0, board.position.y + 11.0), Vector2(board.end.x - 8.0, board.position.y + 11.0), Color(PAL_BRASS_MID, 0.70), 1.2)
	draw_colored_polygon(_diamond(Vector2(mid_x, board.position.y + 11.0), 3.0, 2.5), Color(tint, 0.86))
	for rivet_pos: Vector2 in [
		board.position + Vector2(5.0, 5.0),
		Vector2(board.end.x - 5.0, board.position.y + 5.0),
		Vector2(board.position.x + 5.0, board.end.y - 5.0),
		board.end - Vector2(5.0, 5.0)
	]:
		draw_circle(rivet_pos, 2.0, PAL_BRASS_MID)

	# 6 inscribed nameplate bars where the active watch line gleams with a lit lantern cursor pip.
	var lit := int(elapsed * 0.5) % 6
	var lit_y := board.position.y + 21.0 + float(lit) * 10.5
	draw_rect(Rect2(Vector2(board.position.x + 6.0, lit_y - 4.0), Vector2(board.size.x - 12.0, 8.0)), Color(tint, 0.16 + 0.06 * lantern_pulse))
	for line in 6:
		var y := board.position.y + 21.0 + float(line) * 10.5
		var width := 24.0 + float((line * 37) % 15)
		var is_lit := line == lit
		var bar_color := Color(PAL_IVORY_GLOW, 0.96) if is_lit else Color(tint, 0.42)
		draw_line(Vector2(board.position.x + 15.0, y), Vector2(board.position.x + 15.0 + width, y), bar_color, 2.3 if is_lit else 1.7)
		if is_lit:
			var pip_c := Vector2(board.position.x + 9.5, y)
			draw_circle(pip_c, 4.6, Color(tint, 0.34 + 0.14 * lantern_pulse))
			draw_colored_polygon(_diamond(pip_c, 2.6, 2.6), Color(PAL_IVORY_GLOW, 0.96))
		else:
			draw_circle(Vector2(board.position.x + 9.5, y), 1.4, Color(PAL_IRON_HIGHLIGHT, 0.58))
