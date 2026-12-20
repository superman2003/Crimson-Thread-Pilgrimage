extends RefCounted
## Procedural Silksong-grade Bellhart Wish Board parchment frame & Pilgrim
## Apothecary brass balance / wax-cord resin strand chrome (WP-R13-2).
##
## Hard invariants:
## - All text colors come from top-level PAL_* constants (test_ui_text_colors.py).
## - All font sizes come from ui_type_scale.gd (test_ui_type_scale.py).
## - All BoxContainer separations come from ui_spacing_scale.gd (test_ui_spacing_scale.py).
## - Zero particle nodes (audit_particle_budget.py).
## - Zero antialiased=true draw calls (GLES3 godot#117602 safety) and < 65 primitives/control.
## - Decorative motion strictly honors decorative_motion.gd (MOTION.enabled).

const TYPE_SCALE := preload("res://scripts/ui_type_scale.gd")
const SPACING := preload("res://scripts/ui_spacing_scale.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const RITUAL_ART_PATH := "res://scripts/ui_pantheon_ritual_art.gd"

const PAL_BOARD_SHADOW := Color("0c1215")
const PAL_VELLUM_DARK := Color("171e20")
const PAL_VELLUM_MUTED := Color("13181a")
const PAL_HEADER_WASH := Color("1f2625")
const PAL_HEADER_MUTED_WASH := Color("181e20")
const PAL_VIGNETTE_EDGE := Color(0.04, 0.07, 0.08, 0.44)
const PAL_RULE_OUTER := Color(0.698, 0.569, 0.408, 0.74)
const PAL_RULE_INNER := Color(0.737, 0.627, 0.478, 0.34)
const PAL_RULE_MUTED := Color(0.463, 0.525, 0.565, 0.34)
const PAL_NAIL_SHADOW := Color(0.03, 0.05, 0.06, 0.74)
const PAL_NAIL_IRON := Color("2b2318")
const PAL_NAIL_BRASS := Color("c59c5b")
const PAL_NAIL_GLINT := Color("f2e0ba")
const PAL_PARCHMENT_INK := Color("ebe0c8")
const PAL_HEADER_TITLE := Color("e4cb99")
const PAL_HEADER_MUTED := Color("8c9591")
const PAL_COPPER_TEXT := Color("bca07a")
const PAL_GOLD_TEXT := Color("eac675")
const PAL_CRIMSON_TEXT := Color("e0736b")
const PAL_AMBER_TEXT := Color("ecb659")
const PAL_IVORY_TEXT := Color("e8d7b8")
const PAL_WATERMARK_MOSS := Color(0.55, 0.70, 0.55, 0.14)
const PAL_WATERMARK_RAIN := Color(0.49, 0.68, 0.79, 0.14)
const PAL_WATERMARK_SALT := Color(0.84, 0.86, 0.89, 0.13)
const PAL_WATERMARK_GREENHOUSE := Color(0.76, 0.69, 0.45, 0.14)
const PAL_WATERMARK_OBSIDIAN := Color(0.79, 0.52, 0.48, 0.14)
const PAL_WATERMARK_CROWN := Color(0.87, 0.74, 0.48, 0.15)
const PAL_WATERMARK_EMPTY := Color(0.54, 0.58, 0.59, 0.10)
const PAL_SILK_THREAD := Color("c85450")
const PAL_SILK_DARK := Color("692528")
const PAL_WAX_CRIMSON := Color("9e3232")
const PAL_WAX_CRIMSON_HI := Color("d45c53")
const PAL_WAX_GOLD := Color("d7a74a")
const PAL_WAX_GOLD_HI := Color("f8e19f")
const PAL_WAX_GOLD_HALO := Color(0.95, 0.78, 0.36, 0.32)
const PAL_WAX_BEAD_DONE := Color("d89d43")
const PAL_WAX_BEAD_PEND := Color("1f2a2d")
const PAL_BRASS_RING := Color("b69058")
const PAL_TRAY_BG := Color("12191c")
const PAL_TRAY_WELL := Color("182226")
const PAL_IRON_PILLAR := Color("334046")
const PAL_BRASS_BEAM := Color("c59c5b")
const PAL_BRASS_HIGHLIGHT := Color("ebd4a0")
const PAL_CHAIN := Color(0.70, 0.58, 0.40, 0.82)
const PAL_PAN_BRASS := Color("7d6238")
const PAL_CRUCIBLE := Color("3a4d54")
const PAL_CRUCIBLE_GLOW := Color("80c7b4")
const PAL_INGOT := Color("988160")
const PAL_AMBER := Color("dca03c")
const PAL_AMBER_HI := Color("fae09e")
const PAL_AMBER_HOLLOW := Color("242b2d")
const PAL_CORD := Color("7d4c3e")
const PAL_CORD_GOLD := Color("d8b263")
const PAL_UNSEAL_MINT := Color("88c2a6")

const REGION_META := {
	"demo_ch01_moss_bell_court": {"index": 1, "roman": "I", "label": "苔钟庭"},
	"demo_ch02_rain_foundry_canal": {"index": 2, "roman": "II", "label": "铸雨渠"},
	"demo_ch03_saltwhite_archive": {"index": 3, "roman": "III", "label": "盐白书库"},
	"demo_ch04_broken_string_greenhouse": {"index": 4, "roman": "IV", "label": "断弦温室"},
	"demo_ch05_obsidian_pilgrim_road": {"index": 5, "roman": "V", "label": "黑曜巡礼道"},
	"demo_ch06_silent_crown_core": {"index": 6, "roman": "VI", "label": "无声王冠"},
}

const REGION_WATERMARK_COLORS := {
	1: PAL_WATERMARK_MOSS,
	2: PAL_WATERMARK_RAIN,
	3: PAL_WATERMARK_SALT,
	4: PAL_WATERMARK_GREENHOUSE,
	5: PAL_WATERMARK_OBSIDIAN,
	6: PAL_WATERMARK_CROWN,
}

const MOTION_CADENCE := 1.0 / 30.0
const MAX_PRIMITIVES := 65


static func resolve_seal_state(row: Dictionary) -> String:
	if row.is_empty():
		return "empty"
	if bool(row.get("claimed", false)):
		return "claimed"
	var accepted := bool(row.get("accepted", false))
	var ready := bool(row.get("ready", false))
	if accepted and ready:
		return "ready"
	if accepted:
		return "accepted"
	return "available"


static func resolve_region_index(region_id: String) -> int:
	var info: Dictionary = REGION_META.get(region_id, {})
	return int(info.get("index", 0))


static func _make_empty_style() -> StyleBoxEmpty:
	var style := StyleBoxEmpty.new()
	style.content_margin_left = 4.0
	style.content_margin_right = 4.0
	style.content_margin_top = 2.0
	style.content_margin_bottom = 2.0
	return style


static func wrap_contract_detail(columns: HBoxContainer, detail: RichTextLabel) -> Dictionary:
	var frame := Control.new()
	frame.name = "WishNoticeFrame"
	frame.custom_minimum_size = Vector2(575, 275)
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.clip_contents = true
	columns.add_child(frame)

	var backdrop := WishNoticeBackdrop.new()
	backdrop.name = "WishNoticeBackdrop"
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.add_child(backdrop)

	var margin := MarginContainer.new()
	margin.name = "WishNoticeMargin"
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 12)
	frame.add_child(margin)

	var stack := VBoxContainer.new()
	stack.name = "WishNoticeStack"
	stack.add_theme_constant_override("separation", SPACING.TIGHT)
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(stack)

	var header := WishParchmentHeader.new()
	header.name = "WishParchmentHeader"
	header.custom_minimum_size = Vector2(0, 36)
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_child(header)

	detail.custom_minimum_size = Vector2(0, 198)
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var transparent := _make_empty_style()
	detail.add_theme_stylebox_override("normal", transparent)
	detail.add_theme_stylebox_override("focus", transparent)
	detail.add_theme_color_override("default_color", PAL_PARCHMENT_INK)
	stack.add_child(detail)

	backdrop.header = header
	return {"frame": frame, "backdrop": backdrop, "header": header}


static func create_alchemy_balance_tray(parent: Control) -> AlchemyBalanceTray:
	var tray := AlchemyBalanceTray.new()
	tray.name = "AlchemyBalanceTray"
	tray.custom_minimum_size = Vector2(880, 96)
	tray.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(tray)
	return tray


class WishParchmentHeader extends Control:
	var region_id := ""
	var region_index := 0
	var region_roman := ""
	var region_label := ""
	var seal_state := "empty"
	var step_states: Array[bool] = []
	var completed_steps := 0
	var total_steps := 0
	var last_draw_primitives := 0
	var last_used_hand_drawn := false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		resized.connect(queue_redraw)

	func sync_contract(row: Dictionary) -> void:
		var next_state := WishboardAlchemyChromeHelper.seal_state_for(row)
		var next_region := String(row.get("region", "")) if not row.is_empty() else ""
		var meta: Dictionary = REGION_META.get(next_region, {})
		var next_index := int(meta.get("index", 0))
		var next_roman := String(meta.get("roman", ""))
		var next_label := String(meta.get("label", ""))
		var next_steps: Array[bool] = []
		var done := 0
		if not row.is_empty():
			var raw_steps: Variant = row.get("steps", [])
			if raw_steps is Array:
				for item in raw_steps:
					var ok := item is Dictionary and bool(item.get("complete", false))
					next_steps.append(ok)
					if ok:
						done += 1
		var changed := (
			seal_state != next_state
			or region_id != next_region
			or region_index != next_index
			or step_states != next_steps
		)
		seal_state = next_state
		region_id = next_region
		region_index = next_index
		region_roman = next_roman
		region_label = next_label
		step_states = next_steps
		completed_steps = done
		total_steps = next_steps.size()
		if changed:
			queue_redraw()

	func _draw_nail(center: Vector2) -> int:
		draw_circle(center + Vector2(1.5, 2.0), 5.0, PAL_NAIL_SHADOW)
		draw_circle(center, 4.8, PAL_NAIL_IRON)
		draw_circle(center, 3.3, PAL_NAIL_BRASS)
		draw_circle(center + Vector2(-1.0, -1.0), 1.1, PAL_NAIL_GLINT)
		return 4

	func _draw() -> void:
		last_draw_primitives = 0
		last_used_hand_drawn = false
		if size.x < 40.0 or size.y < 16.0:
			return
		var prim := 0
		var is_empty := seal_state == "empty"
		var art: Variant = WishboardAlchemyChromeHelper.ritual_art()
		var seal_sheet: Texture2D = art.wishboard_seals_sheet() as Texture2D if art != null else null
		# Subtle parchment header wash & engraved divider
		draw_rect(Rect2(Vector2.ZERO, size), PAL_HEADER_MUTED_WASH if is_empty else PAL_HEADER_WASH)
		prim += 1
		var rule_color := PAL_RULE_MUTED if is_empty else PAL_RULE_OUTER
		draw_line(Vector2(6.0, size.y - 1.5), Vector2(size.x - 6.0, size.y - 1.5), rule_color, 1.0, false)
		prim += 1
		# Forged brass nail pins at upper corners
		var pin_y := minf(12.0, size.y * 0.36)
		prim += _draw_nail(Vector2(10.0, pin_y))
		prim += _draw_nail(Vector2(size.x - 10.0, pin_y))
		# Optional C-025 miniature regional wax seal beside header title
		var title_x := 26.0
		if not is_empty and region_index > 0 and seal_sheet != null and art != null:
			var mini_rect: Rect2 = art.wish_seal_rect(region_index)
			if mini_rect.size.x > 0.0 and bool(art.draw_slice_fit(self, seal_sheet, mini_rect, Rect2(22.0, 4.0, 24.0, size.y - 8.0), Color(1.0, 0.97, 0.92, 0.94), 0.5, 0.5)):
				prim += 1
				title_x = 50.0
				last_used_hand_drawn = true
		# Region heraldic title
		var font: Font = get_theme_default_font()
		var header_text := tr("契约") if is_empty else (
			("%s · %s" % [region_roman, tr(region_label)]) if not region_label.is_empty() else tr("契约")
		)
		var text_color := PAL_HEADER_MUTED if is_empty else (
			PAL_GOLD_TEXT if seal_state == "ready" else PAL_HEADER_TITLE
		)
		var baseline := size.y * 0.64
		if font != null:
			draw_string(font, Vector2(title_x, baseline), header_text, HORIZONTAL_ALIGNMENT_LEFT, maxf(60.0, size.x * 0.56 - (title_x - 26.0)), TYPE_SCALE.CONTROL, text_color)
			prim += 1
		# Visual step-completion wax beads stitched on crimson silk
		var count := mini(step_states.size(), 6)
		if count > 0:
			var ratio_text := "%d/%d" % [completed_steps, total_steps]
			var ratio_color := PAL_GOLD_TEXT if completed_steps == total_steps else PAL_COPPER_TEXT
			if font != null:
				draw_string(font, Vector2(size.x - 74.0, baseline), ratio_text, HORIZONTAL_ALIGNMENT_RIGHT, 50.0, TYPE_SCALE.CAPTION, ratio_color)
				prim += 1
			var step_gap := 18.0
			var right_x := size.x - 84.0
			var left_x := right_x - float(count - 1) * step_gap
			var bead_y := size.y * 0.50
			if count > 1:
				var thread_col := PAL_WAX_GOLD if seal_state == "ready" else PAL_SILK_THREAD
				draw_line(Vector2(left_x, bead_y), Vector2(right_x, bead_y), thread_col, 1.4, false)
				prim += 1
			for i in range(count):
				var bx := left_x + float(i) * step_gap
				var c := Vector2(bx, bead_y)
				var done := step_states[i]
				draw_circle(c, 5.2, PAL_BRASS_RING if done else PAL_RULE_OUTER)
				prim += 1
				if done:
					draw_circle(c, 3.6, PAL_WAX_BEAD_DONE)
					draw_circle(c + Vector2(-1.1, -1.1), 1.0, PAL_WAX_GOLD_HI)
					prim += 2
				else:
					draw_circle(c, 3.4, PAL_WAX_BEAD_PEND)
					prim += 1
		last_draw_primitives = prim


class WishNoticeBackdrop extends Control:
	var header: WishParchmentHeader
	var seal_state := "empty"
	var region_id := ""
	var region_index := 0
	var step_states: Array[bool] = []
	var completed_steps := 0
	var total_steps := 0
	var pulse_phase := 0.0
	var motion_ticks := 0
	var last_draw_primitives := 0
	var last_used_hand_drawn := false
	var _redraw_clock := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		resized.connect(queue_redraw)
		set_process(true)

	func sync_contract(row: Dictionary) -> void:
		var next_state := WishboardAlchemyChromeHelper.seal_state_for(row)
		var next_region := String(row.get("region", "")) if not row.is_empty() else ""
		var next_index := WishboardAlchemyChromeHelper.region_index_for(next_region)
		var next_steps: Array[bool] = []
		var done := 0
		if not row.is_empty():
			var raw_steps: Variant = row.get("steps", [])
			if raw_steps is Array:
				for item in raw_steps:
					var ok := item is Dictionary and bool(item.get("complete", false))
					next_steps.append(ok)
					if ok:
						done += 1
		var changed := (
			seal_state != next_state
			or region_id != next_region
			or region_index != next_index
			or step_states != next_steps
		)
		seal_state = next_state
		region_id = next_region
		region_index = next_index
		step_states = next_steps
		completed_steps = done
		total_steps = next_steps.size()
		if seal_state != "ready" or not MOTION.enabled:
			_redraw_clock = 0.0
		if is_instance_valid(header):
			header.sync_contract(row)
		if changed:
			queue_redraw()

	func step_motion(delta: float) -> bool:
		if not MOTION.enabled:
			_redraw_clock = 0.0
			return false
		if not is_finite(delta) or delta <= 0.0 or seal_state != "ready":
			return false
		if not is_inside_tree() or not is_visible_in_tree():
			return false
		var advance := minf(delta, 0.1)
		pulse_phase = fmod(pulse_phase + advance * 3.1, TAU)
		_redraw_clock += advance
		if _redraw_clock < MOTION_CADENCE:
			return false
		_redraw_clock = fmod(_redraw_clock, MOTION_CADENCE)
		motion_ticks += 1
		queue_redraw()
		return true

	func _process(delta: float) -> void:
		step_motion(delta)

	func _scalloped_poly(center: Vector2, radius: float, lobes: int = 12) -> PackedVector2Array:
		var pts := PackedVector2Array()
		var steps := lobes * 2
		pts.resize(steps)
		for i in range(steps):
			var angle := TAU * float(i) / float(steps)
			var r := radius if (i % 2 == 0) else radius * 0.87
			pts[i] = center + Vector2(cos(angle), sin(angle)) * r
		return pts

	func _diamond_poly(center: Vector2, rx: float, ry: float) -> PackedVector2Array:
		return PackedVector2Array([
			center + Vector2(0.0, -ry),
			center + Vector2(rx, 0.0),
			center + Vector2(0.0, ry),
			center + Vector2(-rx, 0.0),
		])

	func _draw_region_watermark(center: Vector2, radius: float) -> int:
		var ink: Color = REGION_WATERMARK_COLORS.get(region_index, PAL_WATERMARK_EMPTY)
		var prim := 0
		match region_index:
			1:
				# Moss Bell Court: sanctuary bell crown, clapper & twin moss arcs
				draw_arc(center + Vector2(0.0, -radius * 0.34), radius * 0.36, PI, TAU, 16, ink, 2.0, false)
				var bell := PackedVector2Array([
					center + Vector2(-radius * 0.36, -radius * 0.34),
					center + Vector2(-radius * 0.52, radius * 0.38),
					center + Vector2(-radius * 0.68, radius * 0.52),
					center + Vector2(radius * 0.68, radius * 0.52),
					center + Vector2(radius * 0.52, radius * 0.38),
					center + Vector2(radius * 0.36, -radius * 0.34),
				])
				draw_polyline(bell, ink, 2.0, false)
				draw_circle(center + Vector2(0.0, radius * 0.64), 4.0, ink)
				draw_arc(center + Vector2(-radius * 0.42, radius * 0.44), radius * 0.34, 0.6, 2.5, 10, ink, 1.5, false)
				draw_arc(center + Vector2(radius * 0.42, radius * 0.44), radius * 0.34, 0.65, 2.55, 10, ink, 1.5, false)
				draw_line(center + Vector2(0.0, -radius * 0.82), center + Vector2(0.0, -radius * 0.70), ink, 1.8, false)
				prim = 6
			2:
				# Rain Foundry Canal: sluice arch, waterwheel & slanted rain strokes
				draw_arc(center, radius * 0.54, 0.0, TAU, 20, ink, 1.8, false)
				draw_arc(center, radius * 0.24, 0.0, TAU, 14, ink, 1.5, false)
				for i in range(4):
					var a := float(i) * PI * 0.25
					var dir := Vector2(cos(a), sin(a))
					draw_line(center - dir * radius * 0.62, center + dir * radius * 0.62, ink, 1.4, false)
				for j in range(-1, 2):
					var ox := float(j) * radius * 0.34
					draw_line(center + Vector2(ox + 6.0, -radius * 0.84), center + Vector2(ox - 4.0, -radius * 0.58), ink, 1.5, false)
				prim = 9
			3:
				# Saltwhite Archive: open codex folio & salt-crystal spire
				var crystal := _diamond_poly(center + Vector2(0.0, -radius * 0.34), radius * 0.26, radius * 0.46)
				draw_colored_polygon(crystal, ink)
				var left_page := PackedVector2Array([
					center + Vector2(0.0, radius * 0.58),
					center + Vector2(-radius * 0.72, radius * 0.46),
					center + Vector2(-radius * 0.66, -radius * 0.08),
					center + Vector2(0.0, radius * 0.06),
				])
				var right_page := PackedVector2Array([
					center + Vector2(0.0, radius * 0.58),
					center + Vector2(radius * 0.72, radius * 0.46),
					center + Vector2(radius * 0.66, -radius * 0.08),
					center + Vector2(0.0, radius * 0.06),
				])
				draw_polyline(left_page, ink, 1.8, false)
				draw_polyline(right_page, ink, 1.8, false)
				draw_line(center + Vector2(0.0, radius * 0.06), center + Vector2(0.0, radius * 0.64), ink, 1.6, false)
				draw_line(center + Vector2(-radius * 0.52, radius * 0.20), center + Vector2(-radius * 0.14, radius * 0.28), ink, 1.2, false)
				draw_line(center + Vector2(radius * 0.14, radius * 0.28), center + Vector2(radius * 0.52, radius * 0.20), ink, 1.2, false)
				prim = 6
			4:
				# Broken String Greenhouse: conservatory arch, snapped harp strings & vine
				draw_arc(center + Vector2(0.0, -radius * 0.12), radius * 0.60, PI, TAU, 18, ink, 2.0, false)
				draw_line(center + Vector2(-radius * 0.60, -radius * 0.12), center + Vector2(-radius * 0.60, radius * 0.60), ink, 1.8, false)
				draw_line(center + Vector2(radius * 0.60, -radius * 0.12), center + Vector2(radius * 0.60, radius * 0.60), ink, 1.8, false)
				draw_line(center + Vector2(-radius * 0.68, radius * 0.60), center + Vector2(radius * 0.68, radius * 0.60), ink, 1.8, false)
				draw_line(center + Vector2(-radius * 0.26, -radius * 0.64), center + Vector2(-radius * 0.26, radius * 0.58), ink, 1.3, false)
				draw_line(center + Vector2(radius * 0.26, -radius * 0.64), center + Vector2(radius * 0.26, radius * 0.58), ink, 1.3, false)
				# Snapped center string
				draw_line(center + Vector2(0.0, -radius * 0.72), center + Vector2(0.0, -radius * 0.12), ink, 1.4, false)
				draw_line(center + Vector2(0.0, 0.14 * radius), center + Vector2(radius * 0.12, radius * 0.58), ink, 1.4, false)
				prim = 8
			5:
				# Obsidian Pilgrim Road: faceted basalt obelisk & waystone chevrons
				var obelisk := PackedVector2Array([
					center + Vector2(0.0, -radius * 0.80),
					center + Vector2(radius * 0.30, -radius * 0.42),
					center + Vector2(radius * 0.38, radius * 0.62),
					center + Vector2(-radius * 0.38, radius * 0.62),
					center + Vector2(-radius * 0.30, -radius * 0.42),
					center + Vector2(0.0, -radius * 0.80),
				])
				draw_polyline(obelisk, ink, 2.0, false)
				draw_line(center + Vector2(0.0, -radius * 0.80), center + Vector2(0.0, radius * 0.62), ink, 1.4, false)
				var chev_l := PackedVector2Array([
					center + Vector2(-radius * 0.66, radius * 0.26),
					center + Vector2(-radius * 0.46, radius * 0.04),
					center + Vector2(-radius * 0.66, -radius * 0.18),
				])
				var chev_r := PackedVector2Array([
					center + Vector2(radius * 0.66, radius * 0.26),
					center + Vector2(radius * 0.46, radius * 0.04),
					center + Vector2(radius * 0.66, -radius * 0.18),
				])
				draw_polyline(chev_l, ink, 1.5, false)
				draw_polyline(chev_r, ink, 1.5, false)
				draw_colored_polygon(_diamond_poly(center + Vector2(0.0, -radius * 0.10), radius * 0.15, radius * 0.20), ink)
				prim = 5
			6:
				# Silent Crown: tri-spire hollow crown inside concentric echo rings
				draw_arc(center, radius * 0.70, 0.35, PI - 0.35, 16, ink, 1.5, false)
				draw_arc(center, radius * 0.70, PI + 0.35, TAU - 0.35, 16, ink, 1.5, false)
				draw_arc(center, radius * 0.46, 0.0, TAU, 18, ink, 1.2, false)
				var crown := PackedVector2Array([
					center + Vector2(-radius * 0.48, radius * 0.34),
					center + Vector2(-radius * 0.54, -radius * 0.26),
					center + Vector2(-radius * 0.20, 0.02 * radius),
					center + Vector2(0.0, -radius * 0.56),
					center + Vector2(radius * 0.20, 0.02 * radius),
					center + Vector2(radius * 0.54, -radius * 0.26),
					center + Vector2(radius * 0.48, radius * 0.34),
					center + Vector2(-radius * 0.48, radius * 0.34),
				])
				draw_polyline(crown, ink, 2.0, false)
				draw_circle(center + Vector2(0.0, radius * 0.14), 3.6, ink)
				prim = 5
			_:
				# Empty muted scroll compass
				draw_arc(center, radius * 0.48, 0.0, TAU, 18, ink, 1.4, false)
				draw_line(center + Vector2(-radius * 0.62, 0.0), center + Vector2(radius * 0.62, 0.0), ink, 1.0, false)
				draw_line(center + Vector2(0.0, -radius * 0.62), center + Vector2(0.0, radius * 0.62), ink, 1.0, false)
				prim = 3
		return prim

	func _draw_seal_stamp(center: Vector2, art: Variant = null, seal_sheet: Texture2D = null) -> int:
		var prim := 0
		var seal_src: Rect2 = art.wish_seal_rect(region_index) if (art != null and seal_sheet != null and region_index > 0) else Rect2()
		var has_seal_art := seal_sheet != null and seal_src.size.x > 0.0 and seal_src.size.y > 0.0
		var seal_box := Rect2(center - Vector2(26.0, 28.0), Vector2(52.0, 56.0))
		match seal_state:
			"claimed":
				# Impressed crimson-gold pilgrimage wax seal with ribbon tails
				var left_tail := PackedVector2Array([
					center + Vector2(-10.0, 10.0),
					center + Vector2(-15.0, 27.0),
					center + Vector2(-7.0, 23.0),
					center + Vector2(-2.0, 13.0),
				])
				var right_tail := PackedVector2Array([
					center + Vector2(2.0, 13.0),
					center + Vector2(7.0, 25.0),
					center + Vector2(15.0, 28.0),
					center + Vector2(11.0, 10.0),
				])
				draw_colored_polygon(left_tail, PAL_SILK_DARK)
				draw_colored_polygon(right_tail, PAL_WAX_CRIMSON)
				prim += 2
				if has_seal_art and bool(art.draw_slice_fit(self, seal_sheet, seal_src, seal_box, Color(1.0, 0.96, 0.90, 0.96), 0.5, 0.5)):
					draw_arc(center, 22.0, 0.0, TAU, 20, PAL_WAX_GOLD, 1.4, false)
					prim += 2
					last_used_hand_drawn = true
				else:
					draw_colored_polygon(_scalloped_poly(center, 19.0, 10), PAL_WAX_CRIMSON)
					draw_circle(center, 14.5, PAL_WAX_CRIMSON_HI)
					draw_arc(center, 11.5, 0.0, TAU, 18, PAL_WAX_GOLD, 1.6, false)
					draw_colored_polygon(_diamond_poly(center, 5.2, 7.2), PAL_WAX_GOLD_HI)
					draw_line(center + Vector2(-8.0, 0.0), center + Vector2(8.0, 0.0), PAL_WAX_GOLD, 1.3, false)
					prim += 5
			"ready":
				# Radiant pulsing gold wax seal ready to claim
				var pulse := 0.5 + 0.5 * sin(pulse_phase) if MOTION.enabled else 0.75
				var halo_radius := 23.0 + pulse * 4.5
				var halo_col := Color(PAL_WAX_GOLD_HALO.r, PAL_WAX_GOLD_HALO.g, PAL_WAX_GOLD_HALO.b, 0.22 + pulse * 0.28)
				draw_arc(center, halo_radius, 0.0, TAU, 20, halo_col, 2.2, false)
				prim += 1
				if has_seal_art and bool(art.draw_slice_fit(self, seal_sheet, seal_src, seal_box, Color(1.0, 0.98, 0.88, 1.0), 0.5, 0.5)):
					draw_arc(center, 20.5, 0.0, TAU, 20, PAL_WAX_GOLD_HI, 1.8, false)
					prim += 2
					last_used_hand_drawn = true
				else:
					draw_colored_polygon(_scalloped_poly(center, 19.5, 12), PAL_WAX_GOLD)
					draw_circle(center, 14.0, PAL_WAX_GOLD_HI)
					draw_arc(center, 11.0, 0.0, TAU, 18, PAL_WAX_CRIMSON, 1.4, false)
					draw_colored_polygon(_diamond_poly(center, 6.8, 3.0), PAL_WAX_CRIMSON)
					draw_colored_polygon(_diamond_poly(center, 3.0, 6.8), PAL_WAX_CRIMSON)
					draw_circle(center, 2.2, PAL_WAX_GOLD_HI)
					prim += 6
			"accepted":
				# Taut crimson silk pin-thread anchored to regional seal or brass eyelet
				draw_line(center + Vector2(-18.0, -14.0), center, PAL_SILK_THREAD, 1.8, false)
				draw_line(center + Vector2(14.0, -18.0), center, PAL_SILK_THREAD, 1.4, false)
				var tail := PackedVector2Array([
					center,
					center + Vector2(5.0, 14.0),
					center + Vector2(1.0, 26.0),
				])
				draw_polyline(tail, PAL_SILK_THREAD, 1.8, false)
				prim += 3
				if has_seal_art and bool(art.draw_slice_fit(self, seal_sheet, seal_src, Rect2(center - Vector2(21.0, 23.0), Vector2(42.0, 46.0)), Color(0.92, 0.86, 0.84, 0.90), 0.5, 0.5)):
					draw_circle(center, 4.4, PAL_BRASS_RING)
					draw_circle(center, 2.0, PAL_SILK_THREAD)
					prim += 3
					last_used_hand_drawn = true
				else:
					draw_circle(center, 7.5, PAL_NAIL_IRON)
					draw_circle(center, 5.2, PAL_BRASS_RING)
					draw_circle(center, 2.4, PAL_SILK_THREAD)
					prim += 3
			"available":
				# Unsealed forged brass ring awaiting a pilgrim's wax seal
				if has_seal_art and bool(art.draw_slice_fit(self, seal_sheet, seal_src, Rect2(center - Vector2(20.0, 22.0), Vector2(40.0, 44.0)), Color(0.76, 0.74, 0.70, 0.44), 0.5, 0.5)):
					draw_arc(center, 18.0, 0.0, TAU, 20, PAL_BRASS_RING, 1.8, false)
					prim += 2
					last_used_hand_drawn = true
				else:
					draw_arc(center, 15.0, 0.0, TAU, 20, PAL_BRASS_RING, 2.0, false)
					draw_arc(center, 10.5, 0.0, TAU, 18, PAL_RULE_INNER, 1.1, false)
					draw_line(center + Vector2(0.0, -17.0), center + Vector2(0.0, -13.0), PAL_BRASS_RING, 1.5, false)
					draw_line(center + Vector2(0.0, 13.0), center + Vector2(0.0, 17.0), PAL_BRASS_RING, 1.5, false)
					draw_line(center + Vector2(-17.0, 0.0), center + Vector2(-13.0, 0.0), PAL_BRASS_RING, 1.5, false)
					draw_line(center + Vector2(13.0, 0.0), center + Vector2(17.0, 0.0), PAL_BRASS_RING, 1.5, false)
					prim += 6
			_:
				# Empty muted scroll emblem
				draw_rect(Rect2(center + Vector2(-12.0, -9.0), Vector2(24.0, 18.0)), PAL_RULE_MUTED, false, 1.4)
				draw_arc(center + Vector2(-12.0, 0.0), 4.5, PI * 0.5, PI * 1.5, 10, PAL_RULE_MUTED, 1.4, false)
				draw_arc(center + Vector2(12.0, 0.0), 4.5, -PI * 0.5, PI * 0.5, 10, PAL_RULE_MUTED, 1.4, false)
				draw_line(center + Vector2(-7.0, -3.0), center + Vector2(7.0, -3.0), PAL_RULE_MUTED, 1.0, false)
				draw_line(center + Vector2(-7.0, 3.0), center + Vector2(5.0, 3.0), PAL_RULE_MUTED, 1.0, false)
				prim = 5
		return prim

	func _draw() -> void:
		last_draw_primitives = 0
		last_used_hand_drawn = false
		if size.x < 32.0 or size.y < 32.0:
			return
		var prim := 0
		var is_empty := seal_state == "empty"
		var art: Variant = WishboardAlchemyChromeHelper.ritual_art()
		var sheet: Texture2D = art.wishboard_seals_sheet() as Texture2D if art != null else null
		# Dark wood board shadow + inset dark-vellum notice sheet (preserves PAL_PARCHMENT_INK readability)
		draw_rect(Rect2(Vector2.ZERO, size), PAL_BOARD_SHADOW)
		draw_rect(Rect2(Vector2(3.0, 3.0), size - Vector2(6.0, 6.0)), PAL_VELLUM_MUTED if is_empty else PAL_VELLUM_DARK)
		draw_rect(Rect2(Vector2(4.0, size.y - 26.0), Vector2(size.x - 8.0, 22.0)), PAL_VIGNETTE_EDGE)
		prim += 3
		# Hand-drawn C-025 9-patch nailed parchment frame (subtle interior grain so text contrast stays high)
		if sheet != null and art != null:
			var frame_tint := Color(0.68, 0.68, 0.70, 0.72) if is_empty else (Color(1.0, 0.96, 0.84, 0.96) if seal_state == "ready" else Color(0.95, 0.90, 0.82, 0.90))
			var drawn_patches: int = int(art.draw_nine_patch(
				self,
				sheet,
				art.WISHBOARD_NOTICE_RECT,
				Rect2(Vector2(1.0, 1.0), size - Vector2(2.0, 2.0)),
				46.0, 68.0, 46.0, 48.0,
				18.0, 24.0, 18.0, 18.0,
				frame_tint,
				0.14
			))
			if drawn_patches > 0:
				prim += drawn_patches
				last_used_hand_drawn = true
		else:
			# Procedural double-inked parchment rule border fallback
			var outer_col := PAL_RULE_MUTED if is_empty else (PAL_WAX_GOLD if seal_state == "ready" else PAL_RULE_OUTER)
			var inner_col := PAL_RULE_MUTED if is_empty else PAL_RULE_INNER
			draw_rect(Rect2(Vector2(4.0, 4.0), size - Vector2(8.0, 8.0)), outer_col, false, 1.5)
			draw_rect(Rect2(Vector2(8.0, 8.0), size - Vector2(16.0, 16.0)), inner_col, false, 1.0)
			prim += 2
			draw_line(Vector2(4.0, 16.0), Vector2(16.0, 4.0), outer_col, 1.0, false)
			draw_line(Vector2(size.x - 16.0, 4.0), Vector2(size.x - 4.0, 16.0), outer_col, 1.0, false)
			draw_line(Vector2(4.0, size.y - 16.0), Vector2(16.0, size.y - 4.0), outer_col, 1.0, false)
			draw_line(Vector2(size.x - 16.0, size.y - 4.0), Vector2(size.x - 4.0, size.y - 16.0), outer_col, 1.0, false)
			prim += 4
		# 6-region heraldic emblem watermark in lower-center-right field
		var wm_radius := clampf(minf(size.x, size.y) * 0.25, 32.0, 64.0)
		var wm_center := Vector2(size.x * 0.68, size.y * 0.56)
		prim += _draw_region_watermark(wm_center, wm_radius)
		# Status / Regional Wax Seal Stamp in bottom-right corner (inset cleanly clear of RichTextLabel scrollbar)
		var seal_center := Vector2(size.x - 58.0, size.y - 38.0)
		prim += _draw_seal_stamp(seal_center, art, sheet)
		last_draw_primitives = prim


class AlchemyBalanceTray extends Control:
	var balance_state := "empty"
	var has_selection := false
	var quote_ok := false
	var batch_amount := 1
	var input_total := 3
	var resin_total := 8
	var output_total := 1
	var held_strands := 0
	var resin_balance := 0
	var can_seal_strand := false
	var can_unseal_strand := false
	var strand_batches := 1
	var lit_bead_count := 0
	var target_tilt := 0.0
	var current_tilt := 0.0
	var motion_ticks := 0
	var last_draw_primitives := 0
	var last_used_hand_drawn := false
	var _initialized := false
	var _redraw_clock := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		clip_contents = true
		resized.connect(queue_redraw)
		set_process(true)

	func sync_exchange(
		next_has_selection: bool,
		next_quote_ok: bool,
		next_batch: int,
		input_per_batch: int,
		resin_per_batch: int,
		output_per_batch: int,
		next_held_strands: int,
		next_resin_balance: int,
		next_can_seal: bool,
		next_can_unseal: bool,
		next_strand_batches: int = 1
	) -> void:
		var clamped_batch := clampi(next_batch, 1, 10)
		var next_state := "empty"
		var next_tilt := 0.0
		if next_has_selection:
			if next_quote_ok:
				next_state = "affordable"
				next_tilt = -0.014 - 0.005 * float(clamped_batch - 1)
			else:
				next_state = "deficit"
				next_tilt = 0.105 + 0.005 * float(clamped_batch - 1)
		var next_in := maxi(0, input_per_batch) * clamped_batch
		var next_res := maxi(0, resin_per_batch) * clamped_batch
		var next_out := maxi(0, output_per_batch) * clamped_batch
		var clamped_strands := maxi(0, next_held_strands)
		var clamped_money := maxi(0, next_resin_balance)
		var clamped_sb := clampi(next_strand_batches, 1, 10)
		var changed := (
			not _initialized
			or balance_state != next_state
			or has_selection != next_has_selection
			or quote_ok != next_quote_ok
			or batch_amount != clamped_batch
			or input_total != next_in
			or resin_total != next_res
			or output_total != next_out
			or held_strands != clamped_strands
			or resin_balance != clamped_money
			or can_seal_strand != next_can_seal
			or can_unseal_strand != next_can_unseal
			or strand_batches != clamped_sb
			or not is_equal_approx(target_tilt, next_tilt)
		)
		balance_state = next_state
		has_selection = next_has_selection
		quote_ok = next_quote_ok
		batch_amount = clamped_batch
		input_total = next_in
		resin_total = next_res
		output_total = next_out
		held_strands = clamped_strands
		resin_balance = clamped_money
		can_seal_strand = next_can_seal
		can_unseal_strand = next_can_unseal
		strand_batches = clamped_sb
		lit_bead_count = clampi(clamped_strands, 0, 5)
		target_tilt = next_tilt
		if not _initialized or not MOTION.enabled:
			current_tilt = target_tilt
		_initialized = true
		if changed:
			queue_redraw()

	func step_motion(delta: float) -> bool:
		if not MOTION.enabled:
			_redraw_clock = 0.0
			if not is_equal_approx(current_tilt, target_tilt):
				current_tilt = target_tilt
				queue_redraw()
			return false
		if not is_finite(delta) or delta <= 0.0:
			return false
		if not is_inside_tree() or not is_visible_in_tree():
			return false
		if absf(target_tilt - current_tilt) < 0.0008:
			current_tilt = target_tilt
			_redraw_clock = 0.0
			return false
		var advance := minf(delta, 0.1)
		var alpha := 1.0 - exp(-advance * 14.0)
		current_tilt = lerpf(current_tilt, target_tilt, alpha)
		if absf(target_tilt - current_tilt) < 0.0008:
			current_tilt = target_tilt
		_redraw_clock += advance
		if _redraw_clock < MOTION_CADENCE and not is_equal_approx(current_tilt, target_tilt):
			return false
		_redraw_clock = fmod(_redraw_clock, MOTION_CADENCE)
		motion_ticks += 1
		queue_redraw()
		return true

	func _process(delta: float) -> void:
		step_motion(delta)

	func _diamond(center: Vector2, rx: float, ry: float) -> PackedVector2Array:
		return PackedVector2Array([
			center + Vector2(0.0, -ry),
			center + Vector2(rx, 0.0),
			center + Vector2(0.0, ry),
			center + Vector2(-rx, 0.0),
		])

	func _draw() -> void:
		last_draw_primitives = 0
		last_used_hand_drawn = false
		if size.x < 160.0 or size.y < 52.0:
			return
		var prim := 0
		var font: Font = get_theme_default_font()
		var art: Variant = WishboardAlchemyChromeHelper.ritual_art()
		var alchemy_sheet: Texture2D = art.alchemy_balance_tray_sheet() as Texture2D if art != null else null
		# Outer apothecary tray frame & recessed chamber
		draw_rect(Rect2(Vector2.ZERO, size), PAL_TRAY_BG)
		draw_rect(Rect2(Vector2(4.0, 4.0), size - Vector2(8.0, 8.0)), PAL_TRAY_WELL)
		var border_col := PAL_WAX_GOLD if balance_state == "affordable" else (PAL_SILK_THREAD if balance_state == "deficit" else PAL_RULE_OUTER)
		draw_rect(Rect2(Vector2(2.0, 2.0), size - Vector2(4.0, 4.0)), border_col, false, 1.4)
		draw_rect(Rect2(Vector2(6.0, 6.0), size - Vector2(12.0, 12.0)), PAL_RULE_INNER, false, 1.0)
		var split_x := size.x * 0.58
		draw_line(Vector2(split_x, 8.0), Vector2(split_x, size.y - 8.0), PAL_RULE_OUTER, 1.2, false)
		prim += 5

		# === LEFT CHAMBER: Forged Brass Apothecary Balance Beam (C-026 + dynamic tilt) ===
		var fulcrum_x := split_x * 0.50
		var base_y := size.y - 11.0
		var pivot := Vector2(fulcrum_x, 33.0)
		var gem_col := PAL_WAX_GOLD_HI if balance_state == "affordable" else (PAL_SILK_THREAD if balance_state == "deficit" else PAL_RULE_MUTED)
		var beam_half := clampf(split_x * 0.27, 64.0, 126.0)
		var dir := Vector2(cos(current_tilt), sin(current_tilt))
		var left_tip := pivot - dir * beam_half
		var right_tip := pivot + dir * beam_half
		var drew_balance_art := false

		if alchemy_sheet != null and art != null:
			var bal_src: Rect2 = art.ALCHEMY_TRAY_RECTS["balance"]
			var bal_h := clampf(size.y - 18.0, 44.0, 76.0)
			var bal_w := bal_h * (bal_src.size.x / maxf(1.0, bal_src.size.y))
			var bal_tint := Color(1.0, 0.96, 0.86, 1.0) if balance_state == "affordable" else (Color(0.98, 0.84, 0.80, 0.98) if balance_state == "deficit" else Color(0.78, 0.76, 0.76, 0.90))
			# Centerpiece C-026 brass balance subtly tilts around the apothecary fulcrum.
			var scale_pivot := Vector2(fulcrum_x, size.y * 0.44)
			draw_set_transform(scale_pivot, current_tilt * 0.85, Vector2.ONE)
			draw_texture_rect_region(
				alchemy_sheet,
				Rect2(Vector2(-bal_w * 0.5, -bal_h * 0.46), Vector2(bal_w, bal_h)),
				bal_src,
				bal_tint
			)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			draw_colored_polygon(_diamond(Vector2(fulcrum_x, 12.0), 3.8, 4.8), gem_col)
			# Extended dynamic brass balance arms flanking the C-026 centerpiece.
			var inner_arm := minf(beam_half * 0.46, bal_w * 0.54)
			draw_line(pivot - dir * inner_arm, left_tip, PAL_BRASS_BEAM, 2.8, false)
			draw_line(pivot + dir * inner_arm, right_tip, PAL_BRASS_BEAM, 2.8, false)
			draw_circle(left_tip, 3.0, PAL_NAIL_BRASS)
			draw_circle(right_tip, 3.0, PAL_NAIL_BRASS)
			prim += 6
			drew_balance_art = true
			last_used_hand_drawn = true

		if not drew_balance_art:
			var pedestal := PackedVector2Array([
				Vector2(fulcrum_x - 24.0, base_y),
				Vector2(fulcrum_x + 24.0, base_y),
				Vector2(fulcrum_x + 7.0, base_y - 12.0),
				Vector2(fulcrum_x - 7.0, base_y - 12.0),
			])
			draw_colored_polygon(pedestal, PAL_IRON_PILLAR)
			draw_line(Vector2(fulcrum_x, base_y - 12.0), pivot, PAL_BRASS_BEAM, 3.2, false)
			draw_circle(pivot, 5.2, PAL_NAIL_IRON)
			draw_colored_polygon(_diamond(pivot + Vector2(0.0, -11.0), 4.2, 5.4), gem_col)
			draw_line(left_tip, right_tip, PAL_BRASS_BEAM, 3.6, false)
			draw_line(left_tip + Vector2(0.0, -1.5), right_tip + Vector2(0.0, -1.5), PAL_BRASS_HIGHLIGHT, 1.0, false)
			draw_circle(left_tip, 3.2, PAL_NAIL_BRASS)
			draw_circle(right_tip, 3.2, PAL_NAIL_BRASS)
			prim += 8

		# Left Pan: 3 x input + 8 resin tribute weights
		var drop := clampf(size.y * 0.27, 18.0, 25.0)
		var left_pan := left_tip + Vector2(0.0, drop)
		draw_line(left_tip, left_pan + Vector2(-18.0, 0.0), PAL_CHAIN, 1.1, false)
		draw_line(left_tip, left_pan + Vector2(18.0, 0.0), PAL_CHAIN, 1.1, false)
		var l_bowl := PackedVector2Array([
			left_pan + Vector2(-22.0, 0.0),
			left_pan + Vector2(22.0, 0.0),
			left_pan + Vector2(15.0, 7.5),
			left_pan + Vector2(-15.0, 7.5),
		])
		draw_colored_polygon(l_bowl, PAL_PAN_BRASS)
		prim += 3
		if has_selection:
			var ingots := 1 if batch_amount <= 2 else (2 if batch_amount <= 5 else 3)
			for idx in range(ingots):
				var ix := -13.0 + float(idx) * 8.0
				draw_rect(Rect2(left_pan + Vector2(ix, -6.5), Vector2(6.5, 6.0)), PAL_INGOT)
				prim += 1
			draw_circle(left_pan + Vector2(12.5, -4.0), 3.6, PAL_AMBER if quote_ok else PAL_SILK_THREAD)
			prim += 1

		# Right Pan: 1 x output relic crucible
		var right_pan := right_tip + Vector2(0.0, drop)
		draw_line(right_tip, right_pan + Vector2(-15.0, 0.0), PAL_CHAIN, 1.1, false)
		draw_line(right_tip, right_pan + Vector2(15.0, 0.0), PAL_CHAIN, 1.1, false)
		var r_crucible := PackedVector2Array([
			right_pan + Vector2(-17.0, -2.0),
			right_pan + Vector2(17.0, -2.0),
			right_pan + Vector2(11.0, 9.0),
			right_pan + Vector2(-11.0, 9.0),
		])
		draw_colored_polygon(r_crucible, PAL_CRUCIBLE)
		prim += 3
		if has_selection:
			draw_colored_polygon(
				_diamond(right_pan + Vector2(0.0, -5.5), 5.0, 5.5),
				PAL_CRUCIBLE_GLOW if quote_ok else PAL_RULE_MUTED
			)
			prim += 1

		# Numeric balance readouts (pure ASCII/digits, zero untranslated Han strings)
		var left_label := "%d× + %d" % [input_total, resin_total] if has_selection else "3× + 8"
		var right_label := "%d×" % output_total if has_selection else "1×"
		var batch_tag := "×%d" % batch_amount if has_selection else "3:1"
		var left_text_col := PAL_GOLD_TEXT if balance_state == "affordable" else (PAL_CRIMSON_TEXT if balance_state == "deficit" else PAL_HEADER_MUTED)
		var right_text_col := PAL_IVORY_TEXT if has_selection else PAL_HEADER_MUTED
		if font != null:
			draw_string(font, Vector2(14.0, size.y - 12.0), left_label, HORIZONTAL_ALIGNMENT_LEFT, 110.0, TYPE_SCALE.CAPTION, left_text_col)
			draw_string(font, Vector2(split_x - 84.0, size.y - 12.0), right_label, HORIZONTAL_ALIGNMENT_RIGHT, 70.0, TYPE_SCALE.CAPTION, right_text_col)
			draw_string(font, Vector2(fulcrum_x - 24.0, base_y - 2.0), batch_tag, HORIZONTAL_ALIGNMENT_CENTER, 48.0, TYPE_SCALE.BREADCRUMB, PAL_COPPER_TEXT)
			prim += 3

		# === RIGHT CHAMBER: Sealed Amber 松脂串 (120 -> 1 -> 100) C-026 Tray + Wax-Cord Emblem ===
		var rx0 := split_x + 12.0
		var rw := size.x - rx0 - 12.0
		var tx0 := rx0
		var tw := rw
		if alchemy_sheet != null and art != null and rw >= 220.0:
			var tray_src: Rect2 = art.ALCHEMY_TRAY_RECTS["tray"]
			var tray_box := Rect2(rx0, 10.0, 84.0, maxf(44.0, size.y - 20.0))
			var tray_tint := Color(1.0, 0.96, 0.88, 1.0) if (held_strands > 0 or can_seal_strand) else Color(0.76, 0.74, 0.74, 0.88)
			if bool(art.draw_slice_fit(self, alchemy_sheet, tray_src, tray_box, tray_tint, 0.5, 0.5)):
				prim += 1
				tx0 = rx0 + 90.0
				tw = maxf(120.0, size.x - tx0 - 12.0)
				last_used_hand_drawn = true

		var count_col := PAL_AMBER_TEXT if held_strands > 0 else PAL_HEADER_MUTED
		if font != null:
			draw_string(font, Vector2(tx0, 23.0), tr("封蜡松脂串"), HORIZONTAL_ALIGNMENT_LEFT, maxf(70.0, tw - 62.0), TYPE_SCALE.CAPTION, PAL_HEADER_TITLE)
			draw_string(font, Vector2(tx0 + tw - 64.0, 23.0), "×%d" % held_strands, HORIZONTAL_ALIGNMENT_RIGHT, 64.0, TYPE_SCALE.CONTROL, count_col)
			prim += 2

		# Draped braided wax-cord between brass end-knots
		var cord_y := size.y * 0.50
		var cord_left := tx0 + 10.0
		var cord_right := tx0 + tw - 10.0
		var cord_pts := PackedVector2Array()
		cord_pts.resize(7)
		for idx in range(7):
			var t := float(idx) / 6.0
			var sag := sin(t * PI) * 8.0
			cord_pts[idx] = Vector2(lerpf(cord_left, cord_right, t), cord_y + sag)
		draw_polyline(cord_pts, PAL_CORD, 2.2, false)
		draw_circle(Vector2(cord_left, cord_y), 3.2, PAL_NAIL_BRASS)
		draw_circle(Vector2(cord_right, cord_y), 3.2, PAL_NAIL_BRASS)
		prim += 3

		# Five amber resin beads along the wax cord
		for b in range(5):
			var bt := (float(b) + 1.0) / 6.0
			var bx := lerpf(cord_left, cord_right, bt)
			var by := cord_y + sin(bt * PI) * 8.0
			var bead_pos := Vector2(bx, by)
			var is_lit := b < lit_bead_count
			draw_circle(bead_pos, 5.4, PAL_AMBER if is_lit else PAL_BRASS_RING)
			prim += 1
			if is_lit:
				draw_circle(bead_pos + Vector2(-1.4, -1.4), 1.6, PAL_AMBER_HI)
				prim += 1
			else:
				draw_circle(bead_pos, 3.3, PAL_AMBER_HOLLOW)
				prim += 1

		# Center hanging wax seal knot (signals seal / unseal / overflow > 5 readiness)
		var mid_x := (cord_left + cord_right) * 0.5
		var tag_center := Vector2(mid_x, cord_y + 18.0)
		draw_line(Vector2(mid_x, cord_y + 8.0), tag_center + Vector2(0.0, -4.0), PAL_CORD, 1.3, false)
		var tag_col := PAL_CORD_GOLD if held_strands > 5 else (PAL_AMBER if can_seal_strand else (PAL_UNSEAL_MINT if can_unseal_strand else PAL_IRON_PILLAR))
		draw_colored_polygon(_diamond(tag_center, 5.2, 5.2), tag_col)
		prim += 2

		# Bottom engraving: 120 -> 1 -> 100 rate & live resin balance droplet
		var drop_pos := Vector2(tx0 + tw - 62.0, size.y - 16.0)
		draw_colored_polygon(_diamond(drop_pos, 3.6, 4.8), PAL_AMBER if can_seal_strand else PAL_RULE_MUTED)
		prim += 1
		var money_col := PAL_AMBER_TEXT if can_seal_strand else PAL_HEADER_MUTED
		if font != null:
			draw_string(font, Vector2(tx0, size.y - 12.0), "120→1→100", HORIZONTAL_ALIGNMENT_LEFT, 106.0, TYPE_SCALE.BREADCRUMB, PAL_COPPER_TEXT)
			draw_string(font, Vector2(tx0 + tw - 56.0, size.y - 12.0), "%d" % resin_balance, HORIZONTAL_ALIGNMENT_RIGHT, 56.0, TYPE_SCALE.CAPTION, money_col)
			prim += 2
		last_draw_primitives = prim


class WishboardAlchemyChromeHelper extends RefCounted:
	static var _ritual_art_present := -1

	static func ritual_art() -> Variant:
		if _ritual_art_present == -1:
			_ritual_art_present = 1 if ResourceLoader.exists(RITUAL_ART_PATH) else 0
		if _ritual_art_present == 0:
			return null
		return load(RITUAL_ART_PATH)

	static func seal_state_for(row: Dictionary) -> String:
		if row.is_empty():
			return "empty"
		if bool(row.get("claimed", false)):
			return "claimed"
		var accepted := bool(row.get("accepted", false))
		var ready := bool(row.get("ready", false))
		if accepted and ready:
			return "ready"
		if accepted:
			return "accepted"
		return "available"

	static func region_index_for(region_id: String) -> int:
		var info: Dictionary = REGION_META.get(region_id, {})
		return int(info.get("index", 0))
