extends RefCounted
## R13-5: Gothic manuscript theater chrome for EndingStoryDesk.
## Provides multi-ring stained-glass crown rosettes, drifting epilogue curtain
## motes, double-ruled manuscript corner flourishes, page-progress wax pips,
## engraved brass/wax summary medallions, and gilded credits chapter dividers.
## Strictly honors DecorativeMotion, uses zero Particle2D nodes, and avoids
## antialiased=true lines/arcs for GLES3 safety.
const MOTION := preload("res://scripts/decorative_motion.gd")
const RITUAL_ART_PATH := "res://scripts/ui_pantheon_ritual_art.gd"

const PAL_INK := Color("071014")
const PAL_FOLIO_DARK := Color("0d181b")
const PAL_IRON_DARK := Color("162228")
const PAL_IRON_MID := Color("394b54")
const PAL_COPPER := Color("b29168")
const PAL_BRASS := Color("c59c5b")
const PAL_BRASS_DARK := Color("4e3b21")
const PAL_GOLD := Color("bca07a")
const PAL_IVORY := Color("e8d7b8")
const PAL_GLOW_IVORY := Color("f7ecd6")
const PAL_WAX_RED := Color("9e3438")
const PAL_WAX_BRIGHT := Color("d45a56")
const PAL_CRIMSON_CHAIN := Color("8f2d32")
const PAL_TIDE_DEEP := Color("0d1c24")
const PAL_STAIN_GOLD_BG := Color("2b2314")
const PAL_STAIN_CRIMSON_BG := Color("2b1216")
const PAL_STAIN_CYAN_BG := Color("10262d")
const PAL_REVISIT_CYAN := Color("84e8f2")


static func _diamond_poly(center: Vector2, rx: float, ry: float) -> PackedVector2Array:
	return PackedVector2Array([
		center + Vector2(0.0, -ry),
		center + Vector2(rx, 0.0),
		center + Vector2(0.0, ry),
		center + Vector2(-rx, 0.0)
	])


static func _draw_diamond_outline(canvas: CanvasItem, center: Vector2, rx: float, ry: float, tint: Color, width: float = 1.1) -> void:
	canvas.draw_polyline(PackedVector2Array([
		center + Vector2(0.0, -ry),
		center + Vector2(rx, 0.0),
		center + Vector2(0.0, ry),
		center + Vector2(-rx, 0.0),
		center + Vector2(0.0, -ry)
	]), tint, width)


## Multi-ring gothic stained-glass & filigree medallion for the three endings:
## - ending_a: Resonant Belfry Rosette (C-027 resound)
## - ending_b: Crimson Suture Tide Seal (C-027 sever)
## - ending_c: Starlit Watch Rota Astrolabe (C-027 rewrite)
static func draw_crown_medallion(canvas: CanvasItem, rect_size: Vector2, ending_id: String, accent: Color) -> void:
	if rect_size.x < 8.0 or rect_size.y < 8.0:
		return
	var c := rect_size * 0.5
	var r := minf(rect_size.x, rect_size.y) * 0.44
	var art: Variant = EndingTheaterChromeRef.ritual_art()
	var sheet: Texture2D = art.ending_rosettes_folio_sheet() as Texture2D if art != null else null
	if sheet != null and art != null:
		var src: Rect2 = art.ending_rosette_rect(ending_id)
		canvas.draw_circle(c + Vector2(0.8, 1.2), r + 1.4, Color(PAL_INK, 0.72))
		canvas.draw_circle(c, r + 0.6, Color(accent, 0.16))
		if bool(art.draw_slice_fit(canvas, sheet, src, Rect2(Vector2.ZERO, rect_size), Color.WHITE, 0.5, 0.5)):
			return
	var stain_bg := PAL_STAIN_GOLD_BG
	if ending_id == "ending_b":
		stain_bg = PAL_STAIN_CRIMSON_BG
	elif ending_id == "ending_c":
		stain_bg = PAL_STAIN_CYAN_BG

	# Layered dark sanctuary shadow, cathedral glass backing & triple filigree bezel.
	canvas.draw_circle(c + Vector2(0.8, 1.2), r + 1.4, Color(PAL_INK, 0.72))
	canvas.draw_circle(c, r, stain_bg)
	canvas.draw_circle(c, r * 0.74, Color(PAL_INK, 0.76))
	canvas.draw_arc(c, r, 0.0, TAU, 28, Color(PAL_COPPER, 0.88), 1.6)
	canvas.draw_arc(c, r * 0.84, 0.0, TAU, 24, Color(accent, 0.62), 1.1)
	canvas.draw_arc(c, r * 0.66, 0.0, TAU, 20, Color(PAL_BRASS, 0.42), 0.9)

	# Four cardinal gothic filigree diamond spurs & four diagonal brass rivets.
	for idx in 4:
		var card_angle := float(idx) * (PI * 0.5)
		var dir := Vector2(cos(card_angle), sin(card_angle))
		canvas.draw_colored_polygon(_diamond_poly(c + dir * (r + 0.4), 2.1, 2.1), Color(PAL_BRASS, 0.92))
		var diag_angle := card_angle + PI * 0.25
		var ddir := Vector2(cos(diag_angle), sin(diag_angle))
		canvas.draw_circle(c + ddir * (r * 0.92), 1.1, Color(accent, 0.78))

	if ending_id == "ending_a":
		# Resonant Belfry Rosette: stained-glass lancet petals + forged bronze bell.
		for idx in 4:
			var angle := float(idx) * (PI * 0.5) + PI * 0.25
			var dir := Vector2(cos(angle), sin(angle))
			canvas.draw_line(c + dir * (r * 0.66), c + dir * (r * 0.84), Color(accent, 0.55), 1.0)
			var card := float(idx) * (PI * 0.5)
			var cdir := Vector2(cos(card), sin(card))
			canvas.draw_colored_polygon(_diamond_poly(c + cdir * (r * 0.75), 2.0, 2.0), Color(accent, 0.34))
		var bell := PackedVector2Array([
			c + Vector2(0.0, -r * 0.56),
			c + Vector2(r * 0.28, -r * 0.26),
			c + Vector2(r * 0.38, r * 0.14),
			c + Vector2(r * 0.46, r * 0.32),
			c + Vector2(-r * 0.46, r * 0.32),
			c + Vector2(-r * 0.38, r * 0.14),
			c + Vector2(-r * 0.28, -r * 0.26)
		])
		canvas.draw_colored_polygon(bell, Color(accent.darkened(0.28), 0.86))
		var bell_rim := bell.duplicate()
		bell_rim.append(bell[0])
		canvas.draw_polyline(bell_rim, accent, 1.5)
		canvas.draw_line(c + Vector2(-r * 0.40, r * 0.28), c + Vector2(r * 0.40, r * 0.28), Color(PAL_GLOW_IVORY, 0.86), 1.5)
		canvas.draw_circle(c + Vector2(0.0, r * 0.44), 2.3, accent)
		canvas.draw_arc(c + Vector2(0.0, r * 0.14), r * 0.54, PI * 0.22, PI * 0.78, 12, Color(PAL_GLOW_IVORY, 0.52), 1.0)
	elif ending_id == "ending_b":
		# Crimson Suture Tide Seal: split fractured crown wings, crimson suture chords & tide crest.
		var left_wing := PackedVector2Array([
			c + Vector2(-r * 0.52, r * 0.28),
			c + Vector2(-r * 0.46, -r * 0.44),
			c + Vector2(-r * 0.12, -r * 0.10),
			c + Vector2(-r * 0.18, r * 0.28)
		])
		var right_wing := PackedVector2Array([
			c + Vector2(r * 0.52, r * 0.28),
			c + Vector2(r * 0.46, -r * 0.46),
			c + Vector2(r * 0.12, -r * 0.14),
			c + Vector2(r * 0.18, r * 0.28)
		])
		canvas.draw_colored_polygon(left_wing, Color(PAL_IRON_DARK, 0.92))
		canvas.draw_colored_polygon(right_wing, Color(PAL_IRON_DARK, 0.92))
		canvas.draw_polyline(PackedVector2Array([left_wing[0], left_wing[1], left_wing[2]]), accent, 1.7)
		canvas.draw_polyline(PackedVector2Array([right_wing[2], right_wing[1], right_wing[0]]), accent, 1.7)
		# Jagged fracture & crimson suture binding chords across the rift.
		canvas.draw_polyline(PackedVector2Array([
			c + Vector2(0.0, -r * 0.48), c + Vector2(-r * 0.08, -r * 0.16),
			c + Vector2(r * 0.07, r * 0.06), c + Vector2(-r * 0.04, r * 0.28)
		]), Color(PAL_GLOW_IVORY, 0.82), 1.2)
		canvas.draw_line(c + Vector2(-r * 0.34, -r * 0.18), c + Vector2(r * 0.34, -r * 0.04), PAL_CRIMSON_CHAIN, 1.5)
		canvas.draw_line(c + Vector2(-r * 0.32, r * 0.10), c + Vector2(r * 0.32, r * 0.02), Color(accent, 0.88), 1.3)
		# Dark tide crest cradling the lower arch.
		canvas.draw_polyline(PackedVector2Array([
			c + Vector2(-r * 0.52, r * 0.38), c + Vector2(-r * 0.22, r * 0.30),
			c + Vector2(0.0, r * 0.40), c + Vector2(r * 0.24, r * 0.30),
			c + Vector2(r * 0.52, r * 0.38)
		]), Color(accent, 0.84), 1.4)
	else:
		# Starlit Watch Rota Astrolabe: tilted ecliptic ring, 8-ray compass & watch-lantern pivot.
		var orbit := PackedVector2Array()
		for step in 13:
			var a := float(step) * (TAU / 12.0)
			var pt := Vector2(cos(a) * r * 0.58, sin(a) * r * 0.28).rotated(-0.42)
			orbit.append(c + pt)
		canvas.draw_polyline(orbit, Color(PAL_BRASS, 0.72), 1.1)
		canvas.draw_polyline(PackedVector2Array([
			c + Vector2(0.0, -r * 0.62), c + Vector2(r * 0.56, 0.0),
			c + Vector2(0.0, r * 0.62), c + Vector2(-r * 0.56, 0.0),
			c + Vector2(0.0, -r * 0.62)
		]), accent, 1.5)
		canvas.draw_line(c + Vector2(-r * 0.54, 0.0), c + Vector2(r * 0.54, 0.0), Color(accent, 0.78), 1.2)
		canvas.draw_line(c + Vector2(0.0, -r * 0.60), c + Vector2(0.0, r * 0.60), Color(accent, 0.78), 1.2)
		for star_i in 6:
			var sa := -PI * 0.5 + float(star_i) * (TAU / 6.0)
			var sp := c + Vector2(cos(sa), sin(sa)) * (r * 0.74)
			canvas.draw_circle(sp, 1.25, Color(PAL_GLOW_IVORY, 0.82))
		canvas.draw_circle(c, 3.6, PAL_WAX_RED)
		canvas.draw_circle(c, 1.7, PAL_GLOW_IVORY)


## Softly drifting destiny-tinted embers/motes layered onto EndingTheaterCurtain.
## Driven by EndingTheaterCurtain's 30Hz pulse so it performs zero redraws when
## EndingStoryDesk is hidden or DecorativeMotion is disabled.
class EpilogueCurtainMotes extends Control:
	const MOTE_COUNT := 24
	var ending_id := "ending_a"
	var accent: Color = PAL_GOLD
	var theater_phase := "preview"
	var pulse := 0.0
	var _mote_redraws := 0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		set_process(false)
		resized.connect(queue_redraw)

	func configure(next_ending: String, next_accent: Color, next_phase: String) -> void:
		ending_id = next_ending
		accent = next_accent
		theater_phase = next_phase
		queue_redraw()

	func sync_pulse(next_pulse: float) -> void:
		pulse = next_pulse
		_mote_redraws += 1
		queue_redraw()

	func _draw() -> void:
		if size.x < 32.0 or size.y < 32.0:
			return
		var phase_scale := 0.58 if theater_phase == "preview" else 1.0
		var active_pulse := pulse if MOTION.enabled else 0.0

		# Subtle cathedral flank pillars framing the epilogue theater outside the folio.
		var flank_x := minf(size.x * 0.08, 72.0)
		if size.x >= 420.0:
			draw_line(Vector2(flank_x, 36.0), Vector2(flank_x, size.y - 36.0), Color(PAL_COPPER, 0.16 * phase_scale), 1.0)
			draw_line(Vector2(size.x - flank_x, 36.0), Vector2(size.x - flank_x, size.y - 36.0), Color(PAL_COPPER, 0.16 * phase_scale), 1.0)

		# Deterministic drifting destiny embers/motes biased toward side wings & upper canopy.
		for idx in MOTE_COUNT:
			var fi := float(idx)
			var side_band := fmod(fi * 0.381966 + 0.07, 1.0)
			var norm_x := side_band
			# Keep 2/3 of motes framing the left/right flanks so center text stays serene.
			if idx % 3 != 0:
				norm_x = (0.04 + side_band * 0.22) if idx % 2 == 0 else (0.74 + side_band * 0.22)
			var speed := 0.022 + float(idx % 5) * 0.008
			var y_seed := fmod(fi * 0.618033 + 0.13, 1.0)
			var norm_y := fposmod(y_seed - active_pulse * speed, 1.0)
			var sway_amp := 10.0 + float(idx % 4) * 5.0
			var sway_freq := 0.55 + float(idx % 3) * 0.22
			var px := clampf(norm_x * size.x + sin(active_pulse * sway_freq + fi * 1.9) * sway_amp, 12.0, size.x - 12.0)
			var py := 26.0 + norm_y * maxf(16.0, size.y - 52.0)
			var fade := sin(norm_y * PI)
			var twinkle := 0.72 + 0.28 * sin(active_pulse * 1.7 + fi * 2.3)
			var alpha := clampf(fade * twinkle * 0.44 * phase_scale, 0.0, 0.55)
			if alpha <= 0.02:
				continue
			var pos := Vector2(px, py)
			var radius := 1.4 + float(idx % 3) * 0.75
			if ending_id == "ending_b" and idx % 4 == 0:
				# Rising crimson ember streak for Severed Crown.
				draw_line(pos, pos + Vector2(0.0, 5.5), Color(accent, alpha * 0.85), 1.2)
			elif ending_id == "ending_c" and idx % 3 == 0:
				# Crisp diamond starlight speck for Woven Watch Rota.
				draw_colored_polygon(
					EndingTheaterChromeRef.diamond_poly(pos, radius * 1.15, radius * 1.35),
					Color(PAL_GLOW_IVORY, alpha * 0.92)
				)
			else:
				draw_circle(pos, radius, Color(accent, alpha))
				if idx % 5 == 0:
					draw_circle(pos, radius * 0.48, Color(PAL_GLOW_IVORY, alpha * 0.85))


## Shared static helper alias for inner classes (GDScript inner classes cannot
## directly call outer static methods by unqualified name in all 4.x builds).
class EndingTheaterChromeRef:
	static var _ritual_art_present := -1

	static func ritual_art() -> Variant:
		if _ritual_art_present == -1:
			_ritual_art_present = 1 if ResourceLoader.exists(RITUAL_ART_PATH) else 0
		if _ritual_art_present == 0:
			return null
		return load(RITUAL_ART_PATH)

	static func diamond_poly(center: Vector2, rx: float, ry: float) -> PackedVector2Array:
		return PackedVector2Array([
			center + Vector2(0.0, -ry),
			center + Vector2(rx, 0.0),
			center + Vector2(0.0, ry),
			center + Vector2(-rx, 0.0)
		])

	static func draw_diamond_outline(canvas: CanvasItem, center: Vector2, rx: float, ry: float, tint: Color, width: float = 1.1) -> void:
		canvas.draw_polyline(PackedVector2Array([
			center + Vector2(0.0, -ry),
			center + Vector2(rx, 0.0),
			center + Vector2(0.0, ry),
			center + Vector2(-rx, 0.0),
			center + Vector2(0.0, -ry)
		]), tint, width)


## Gothic manuscript filigree & wax-seal overlays (MOUSE_FILTER_IGNORE):
## - kind == "folio_frame": double-ruled corner flourishes around theater_frame
## - kind == "page_pips": illuminated reader divider with page-progress wax pips
## - kind == "summary_medallions": engraved brass/wax medallions framing summary_panel
class ManuscriptFolioFiligree extends Control:
	var kind := "folio_frame"
	var ending_id := "ending_a"
	var accent: Color = PAL_GOLD
	var theater_phase := "preview"
	var current_page := 0
	var total_pages := 1
	var revisit_mode := false
	var has_revisit_hint := false
	var last_used_hand_drawn := false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		resized.connect(queue_redraw)

	func configure(
		next_ending: String,
		next_accent: Color,
		next_phase: String,
		page_idx: int = 0,
		page_count: int = 1,
		is_revisit: bool = false,
		show_hint: bool = false
	) -> void:
		ending_id = next_ending
		accent = next_accent
		theater_phase = next_phase
		current_page = maxi(0, page_idx)
		total_pages = maxi(1, page_count)
		revisit_mode = is_revisit
		has_revisit_hint = show_hint
		queue_redraw()

	func _draw() -> void:
		last_used_hand_drawn = false
		if size.x < 16.0 or size.y < 6.0:
			return
		match kind:
			"folio_frame":
				_draw_folio_frame()
			"page_pips":
				_draw_page_pips()
			"summary_medallions":
				_draw_summary_medallions()

	func _draw_folio_frame() -> void:
		# Draws cleanly inside theater_frame's 16px margin without touching inner content.
		var outer := Rect2(Vector2(-11.0, -11.0), size + Vector2(22.0, 22.0))
		var inner := outer.grow(-4.0)
		var trim := Color(accent, 0.72) if theater_phase != "preview" else Color(PAL_COPPER, 0.70)
		var sub := Color(PAL_BRASS, 0.44)
		var arm := 16.0
		var inner_arm := 10.0

		var corners := [
			[outer.position, Vector2(1.0, 0.0), Vector2(0.0, 1.0)],
			[Vector2(outer.end.x, outer.position.y), Vector2(-1.0, 0.0), Vector2(0.0, 1.0)],
			[outer.end, Vector2(-1.0, 0.0), Vector2(0.0, -1.0)],
			[Vector2(outer.position.x, outer.end.y), Vector2(1.0, 0.0), Vector2(0.0, -1.0)]
		]
		var inner_corners := [
			inner.position,
			Vector2(inner.end.x, inner.position.y),
			inner.end,
			Vector2(inner.position.x, inner.end.y)
		]
		for idx in 4:
			var pt: Vector2 = corners[idx][0]
			var dx: Vector2 = corners[idx][1]
			var dy: Vector2 = corners[idx][2]
			var ipt: Vector2 = inner_corners[idx]
			draw_polyline(PackedVector2Array([pt + dx * arm, pt, pt + dy * arm]), trim, 1.5)
			draw_polyline(PackedVector2Array([ipt + dx * inner_arm, ipt, ipt + dy * inner_arm]), sub, 1.0)
			draw_colored_polygon(EndingTheaterChromeRef.diamond_poly(pt + (dx + dy) * 3.0, 2.2, 2.2), trim)
			draw_circle(pt + dx * (arm + 3.0), 1.1, sub)
			draw_circle(pt + dy * (arm + 3.0), 1.1, sub)

		# Subtle top-center and bottom-center gilded manuscript clasps (C-027 divider or procedural).
		var mid_x := size.x * 0.5
		var art: Variant = EndingTheaterChromeRef.ritual_art()
		var sheet: Texture2D = art.ending_rosettes_folio_sheet() as Texture2D if art != null else null
		if sheet != null and art != null:
			var top_w := minf(size.x * 0.38, 220.0)
			var bot_w := minf(size.x * 0.28, 170.0)
			var top_drawn: int = int(art.draw_ending_divider(self, sheet, Rect2(mid_x - top_w * 0.5, outer.position.y - 6.0, top_w, 12.0), Color(1.0, 0.96, 0.90, 0.86)))
			var bot_drawn: int = int(art.draw_ending_divider(self, sheet, Rect2(mid_x - bot_w * 0.5, outer.end.y - 5.0, bot_w, 10.0), Color(1.0, 0.94, 0.86, 0.62)))
			if top_drawn > 0 or bot_drawn > 0:
				last_used_hand_drawn = true
				return
		draw_colored_polygon(EndingTheaterChromeRef.diamond_poly(Vector2(mid_x, outer.position.y), 4.6, 2.8), trim)
		draw_colored_polygon(EndingTheaterChromeRef.diamond_poly(Vector2(mid_x, outer.end.y), 4.0, 2.4), sub)
		draw_line(Vector2(mid_x - 36.0, outer.position.y), Vector2(mid_x - 8.0, outer.position.y), sub, 1.0)
		draw_line(Vector2(mid_x + 8.0, outer.position.y), Vector2(mid_x + 36.0, outer.position.y), sub, 1.0)

	func _draw_page_pips() -> void:
		var mid_x := size.x * 0.5
		var mid_y := size.y * 0.5
		var rule_tint := Color(accent, 0.62) if theater_phase != "preview" else Color(PAL_COPPER, 0.58)
		var sub_tint := Color(PAL_COPPER, 0.34)
		var margin_x := 8.0
		var art: Variant = EndingTheaterChromeRef.ritual_art()
		var sheet: Texture2D = art.ending_rosettes_folio_sheet() as Texture2D if art != null else null
		var bar_h := clampf(size.y, 10.0, 14.0)

		if theater_phase == "epilogue":
			var count := clampi(total_pages, 1, 8)
			var step_x := 20.0
			var span := float(count - 1) * step_x
			var cluster_half := span * 0.5 + 18.0
			var left_end := maxf(margin_x + 12.0, mid_x - cluster_half)
			var right_start := minf(size.x - margin_x - 12.0, mid_x + cluster_half)
			if sheet != null and art != null:
				var lw: int = int(art.draw_ending_divider_wing(self, sheet, Rect2(margin_x, mid_y - bar_h * 0.5, left_end - margin_x, bar_h), false, Color(1.0, 0.96, 0.90, 0.88)))
				var rw: int = int(art.draw_ending_divider_wing(self, sheet, Rect2(right_start, mid_y - bar_h * 0.5, (size.x - margin_x) - right_start, bar_h), not false, Color(1.0, 0.96, 0.90, 0.88)))
				if lw > 0 or rw > 0:
					last_used_hand_drawn = true
			else:
				draw_line(Vector2(margin_x, mid_y - 1.5), Vector2(left_end, mid_y - 1.5), rule_tint, 1.1)
				draw_line(Vector2(margin_x + 14.0, mid_y + 1.5), Vector2(left_end - 6.0, mid_y + 1.5), sub_tint, 0.9)
				draw_line(Vector2(right_start, mid_y - 1.5), Vector2(size.x - margin_x, mid_y - 1.5), rule_tint, 1.1)
				draw_line(Vector2(right_start + 6.0, mid_y + 1.5), Vector2(size.x - margin_x - 14.0, mid_y + 1.5), sub_tint, 0.9)
				draw_colored_polygon(EndingTheaterChromeRef.diamond_poly(Vector2(margin_x, mid_y - 1.5), 2.5, 2.5), rule_tint)
				draw_colored_polygon(EndingTheaterChromeRef.diamond_poly(Vector2(size.x - margin_x, mid_y - 1.5), 2.5, 2.5), rule_tint)

			var start_x := mid_x - span * 0.5
			for idx in count:
				var px := start_x + float(idx) * step_x
				var pc := Vector2(px, mid_y)
				if idx == current_page:
					# Stamped active page wax seal medallion.
					draw_circle(pc, 5.4, Color(PAL_INK, 0.82))
					draw_circle(pc, 4.4, PAL_WAX_RED if ending_id == "ending_b" else accent.darkened(0.22))
					draw_arc(pc, 5.2, 0.0, TAU, 16, accent, 1.1)
					draw_circle(pc + Vector2(-1.1, -1.1), 1.4, PAL_GLOW_IVORY)
				elif idx < current_page:
					# Completed page brass-wax seal pip.
					draw_colored_polygon(EndingTheaterChromeRef.diamond_poly(pc, 3.2, 3.2), Color(accent, 0.78))
				else:
					# Unread page hollow copper eyelet.
					EndingTheaterChromeRef.draw_diamond_outline(self, pc, 3.0, 3.0, Color(PAL_COPPER, 0.64), 1.0)
			if revisit_mode:
				draw_colored_polygon(EndingTheaterChromeRef.diamond_poly(Vector2(left_end + 6.0, mid_y), 2.2, 3.0), PAL_REVISIT_CYAN)
				draw_colored_polygon(EndingTheaterChromeRef.diamond_poly(Vector2(right_start - 6.0, mid_y), 2.2, 3.0), PAL_REVISIT_CYAN)
		elif theater_phase == "credits_roll":
			if sheet != null and art != null:
				var cd: int = int(art.draw_ending_divider(self, sheet, Rect2(margin_x, mid_y - bar_h * 0.5, maxf(24.0, size.x - margin_x * 2.0), bar_h), Color(1.0, 0.96, 0.90, 0.94)))
				if cd > 0:
					last_used_hand_drawn = true
					return
			var left_end := maxf(margin_x + 12.0, mid_x - 24.0)
			var right_start := minf(size.x - margin_x - 12.0, mid_x + 24.0)
			draw_line(Vector2(margin_x, mid_y - 1.5), Vector2(left_end, mid_y - 1.5), rule_tint, 1.2)
			draw_line(Vector2(margin_x + 20.0, mid_y + 1.5), Vector2(left_end - 4.0, mid_y + 1.5), sub_tint, 0.9)
			draw_line(Vector2(right_start, mid_y - 1.5), Vector2(size.x - margin_x, mid_y - 1.5), rule_tint, 1.2)
			draw_line(Vector2(right_start + 4.0, mid_y + 1.5), Vector2(size.x - margin_x - 20.0, mid_y + 1.5), sub_tint, 0.9)
			draw_colored_polygon(EndingTheaterChromeRef.diamond_poly(Vector2(mid_x, mid_y), 5.0, 4.4), accent)
			draw_colored_polygon(EndingTheaterChromeRef.diamond_poly(Vector2(mid_x - 12.0, mid_y), 2.8, 2.4), PAL_BRASS)
			draw_colored_polygon(EndingTheaterChromeRef.diamond_poly(Vector2(mid_x + 12.0, mid_y), 2.8, 2.4), PAL_BRASS)
		else:
			if sheet != null and art != null:
				var pd: int = int(art.draw_ending_divider(self, sheet, Rect2(margin_x, mid_y - bar_h * 0.5, maxf(24.0, size.x - margin_x * 2.0), bar_h), Color(0.96, 0.92, 0.86, 0.82)))
				if pd > 0:
					last_used_hand_drawn = true
					return
			var left_end := maxf(margin_x + 10.0, mid_x - 14.0)
			var right_start := minf(size.x - margin_x - 10.0, mid_x + 14.0)
			draw_line(Vector2(margin_x, mid_y), Vector2(left_end, mid_y), rule_tint, 1.1)
			draw_line(Vector2(right_start, mid_y), Vector2(size.x - margin_x, mid_y), rule_tint, 1.1)
			EndingTheaterChromeRef.draw_diamond_outline(self, Vector2(mid_x, mid_y), 5.2, 4.2, rule_tint, 1.2)
			draw_colored_polygon(EndingTheaterChromeRef.diamond_poly(Vector2(mid_x, mid_y), 2.2, 2.2), accent)

	func _draw_summary_medallions() -> void:
		# Draws behind summary_box inside summary_panel (12px margin).
		var outer := Rect2(Vector2(-8.0, -8.0), size + Vector2(16.0, 16.0))
		var brass := Color(PAL_BRASS, 0.62)
		var wax := PAL_WAX_RED if ending_id == "ending_b" else accent.darkened(0.28)
		var arm := 11.0
		var corners := [
			[outer.position, Vector2(1.0, 0.0), Vector2(0.0, 1.0)],
			[Vector2(outer.end.x, outer.position.y), Vector2(-1.0, 0.0), Vector2(0.0, 1.0)],
			[outer.end, Vector2(-1.0, 0.0), Vector2(0.0, -1.0)],
			[Vector2(outer.position.x, outer.end.y), Vector2(1.0, 0.0), Vector2(0.0, -1.0)]
		]
		for idx in 4:
			var pt: Vector2 = corners[idx][0]
			var dx: Vector2 = corners[idx][1]
			var dy: Vector2 = corners[idx][2]
			draw_polyline(PackedVector2Array([pt + dx * arm, pt, pt + dy * arm]), brass, 1.3)
			draw_circle(pt + (dx + dy) * 3.0, 1.4, Color(accent, 0.72))

		var row_h := minf(size.y * 0.66, 62.0) if has_revisit_hint else size.y
		var col_w := size.x / 3.0
		var art: Variant = EndingTheaterChromeRef.ritual_art()
		var sheet: Texture2D = art.ending_rosettes_folio_sheet() as Texture2D if art != null else null
		if sheet != null and art != null:
			var ros_src: Rect2 = art.ending_rosette_rect(ending_id)
			var wm_s := minf(col_w * 0.62, maxf(36.0, row_h * 0.92))
			if bool(art.draw_slice_fit(self, sheet, ros_src, Rect2(size.x * 0.5 - wm_s * 0.5, maxf(0.0, (row_h - wm_s) * 0.5), wm_s, wm_s), Color(1.0, 0.98, 0.94, 0.13), 0.5, 0.5)):
				last_used_hand_drawn = true
		# Subtle vertical engraved brass dividers between the 3 completion cards.
		for div_i in [1, 2]:
			var dx_pos := col_w * float(div_i)
			draw_line(Vector2(dx_pos, 4.0), Vector2(dx_pos, maxf(8.0, row_h - 4.0)), Color(PAL_COPPER, 0.30), 1.0)
			draw_colored_polygon(EndingTheaterChromeRef.diamond_poly(Vector2(dx_pos, 4.0), 2.2, 2.2), Color(PAL_BRASS, 0.56))

		# Three engraved brass/wax medallions framing completion %, clock, and gatekeepers.
		for col_i in 3:
			var mc := Vector2(col_w * (float(col_i) + 0.5), clampf(row_h * 0.50, 18.0, 32.0))
			var mr := minf(col_w * 0.30, maxf(14.0, row_h * 0.42))
			draw_arc(mc, mr, 0.0, TAU, 20, Color(PAL_BRASS, 0.22), 1.1)
			draw_arc(mc, mr * 0.74, 0.0, TAU, 16, Color(accent, 0.16), 0.9)
			draw_colored_polygon(EndingTheaterChromeRef.diamond_poly(mc, mr * 0.42, mr * 0.42), Color(wax, 0.14))
			# Top mini stamped wax seal pip crowning each ledger column.
			var crown_pt := Vector2(mc.x, outer.position.y)
			draw_circle(crown_pt, 3.2, Color(PAL_INK, 0.85))
			draw_circle(crown_pt, 2.3, Color(wax, 0.92))
			draw_circle(crown_pt + Vector2(-0.6, -0.6), 0.8, Color(PAL_GLOW_IVORY, 0.85))

		if has_revisit_hint and size.y > row_h + 6.0:
			var sep_y := row_h + 2.0
			if sheet != null and art != null:
				var sd: int = int(art.draw_ending_divider(self, sheet, Rect2(18.0, sep_y - 5.0, maxf(40.0, size.x - 36.0), 10.0), Color(1.0, 0.96, 0.90, 0.68)))
				if sd > 0:
					last_used_hand_drawn = true
					return
			draw_line(Vector2(18.0, sep_y), Vector2(size.x - 18.0, sep_y), Color(PAL_COPPER, 0.32), 1.0)
			draw_colored_polygon(EndingTheaterChromeRef.diamond_poly(Vector2(size.x * 0.5, sep_y), 3.0, 2.2), Color(accent, 0.65))


## Gilded filigree chapter dividers placed inside EndingStoryDesk's credits_content.
class CreditsChapterDivider extends Control:
	var accent: Color = PAL_GOLD
	var major := true
	var last_used_hand_drawn := false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(0.0, 18.0 if major else 12.0)
		resized.connect(queue_redraw)

	func _draw() -> void:
		last_used_hand_drawn = false
		if size.x < 40.0 or size.y < 6.0:
			return
		var mid_x := size.x * 0.5
		var mid_y := size.y * 0.5
		var art: Variant = EndingTheaterChromeRef.ritual_art()
		var sheet: Texture2D = art.ending_rosettes_folio_sheet() as Texture2D if art != null else null
		if sheet != null and art != null:
			var span_w := minf(size.x * 0.80, 440.0) if major else minf(size.x * 0.48, 240.0)
			var bar_h := minf(size.y, 18.0) if major else minf(size.y, 12.0)
			var tint := Color(1.0, 0.97, 0.92, 0.94) if major else Color(0.95, 0.90, 0.84, 0.72)
			var drawn: int = int(art.draw_ending_divider(self, sheet, Rect2(mid_x - span_w * 0.5, mid_y - bar_h * 0.5, span_w, bar_h), tint))
			if drawn > 0:
				last_used_hand_drawn = true
				return
		if major:
			var half_span := minf(size.x * 0.38, 210.0)
			var inner_gap := 20.0
			var main_tint := Color(accent, 0.74)
			var brass_tint := Color(PAL_BRASS, 0.46)
			draw_line(Vector2(mid_x - half_span, mid_y - 1.5), Vector2(mid_x - inner_gap, mid_y - 1.5), main_tint, 1.2)
			draw_line(Vector2(mid_x + inner_gap, mid_y - 1.5), Vector2(mid_x + half_span, mid_y - 1.5), main_tint, 1.2)
			draw_line(Vector2(mid_x - half_span * 0.72, mid_y + 1.5), Vector2(mid_x - inner_gap + 4.0, mid_y + 1.5), brass_tint, 0.9)
			draw_line(Vector2(mid_x + inner_gap - 4.0, mid_y + 1.5), Vector2(mid_x + half_span * 0.72, mid_y + 1.5), brass_tint, 0.9)
			draw_colored_polygon(EndingTheaterChromeRef.diamond_poly(Vector2(mid_x - half_span, mid_y - 1.5), 3.0, 2.4), main_tint)
			draw_colored_polygon(EndingTheaterChromeRef.diamond_poly(Vector2(mid_x + half_span, mid_y - 1.5), 3.0, 2.4), main_tint)
			EndingTheaterChromeRef.draw_diamond_outline(self, Vector2(mid_x, mid_y), 6.2, 5.2, main_tint, 1.2)
			draw_colored_polygon(EndingTheaterChromeRef.diamond_poly(Vector2(mid_x, mid_y), 3.0, 3.0), PAL_GLOW_IVORY)
			draw_colored_polygon(EndingTheaterChromeRef.diamond_poly(Vector2(mid_x - 11.0, mid_y), 2.4, 2.0), brass_tint)
			draw_colored_polygon(EndingTheaterChromeRef.diamond_poly(Vector2(mid_x + 11.0, mid_y), 2.4, 2.0), brass_tint)
		else:
			var half_span := minf(size.x * 0.20, 100.0)
			var copper_tint := Color(PAL_COPPER, 0.48)
			draw_line(Vector2(mid_x - half_span, mid_y), Vector2(mid_x - 10.0, mid_y), copper_tint, 1.0)
			draw_line(Vector2(mid_x + 10.0, mid_y), Vector2(mid_x + half_span, mid_y), copper_tint, 1.0)
			draw_colored_polygon(EndingTheaterChromeRef.diamond_poly(Vector2(mid_x, mid_y), 3.4, 2.8), Color(accent, 0.62))
			draw_circle(Vector2(mid_x - half_span, mid_y), 1.3, copper_tint)
			draw_circle(Vector2(mid_x + half_span, mid_y), 1.3, copper_tint)
