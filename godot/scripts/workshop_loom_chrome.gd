extends RefCounted
## Original procedural forged-bronze, dark-parchment, crimson-silk, and sealing-wax
## artisan header banners for the four workshop & receipt dialogs (WP-R17-1):
## - LoadoutReliquaryBanner (loadout_restore_dialog.gd)
## - ConversionBlueprintBanner (material_conversion_plan_dialog.gd)
## - ThreadBobbinGaugeBanner (thread_budget_dialog.gd)
## - BuildReceiptWaxBanner (build_receipt_dialog.gd)
##
## Hard invariants:
## - Non-interactive Controls (MOUSE_FILTER_IGNORE, FOCUS_NONE), default name set in _init() only.
## - Strictly < 42 non-antialiased GLES3-safe primitives per banner across every state.
## - Top-level const PAL_* palette colors only (test_ui_text_colors.py).
## - Shared ui_type_scale.gd font sizes and GlobalTypeface.otf resolution only.
## - Pure geometric / numeric / Roman glyphs only (zero untranslated Chinese strings).
## - Strict decorative_motion.gd gating (0 steady-state redraws when disabled, 1 redraw on state change).

const MOTION := preload("res://scripts/decorative_motion.gd")
const TYPE := preload("res://scripts/ui_type_scale.gd")
const GLOBAL_FONT_PATH := "res://assets/fonts/GlobalTypeface.otf"
const MAX_PRIMITIVES := 42
const LOADOUT_SLOT_CAPS := 8
const CONVERSION_MAX_STEPS := 4
const THREAD_MAX_SLOTS := 8
const RECEIPT_MAX_PIPS := 8

# Forged bronze, obsidian slate, crimson silk, apothecary brass, and sealing-wax palette.
const PAL_BACKPLATE := Color(0.067, 0.098, 0.114, 0.96)
const PAL_WELL := Color(0.106, 0.141, 0.157, 0.96)
const PAL_SLATE_EMPTY := Color(0.082, 0.114, 0.129, 0.94)
const PAL_SLATE_EDGE := Color(0.220, 0.275, 0.302, 0.88)
const PAL_BRONZE := Color(0.698, 0.569, 0.408, 0.96)
const PAL_BRONZE_DIM := Color(0.412, 0.341, 0.259, 0.82)
const PAL_BRONZE_HAIRLINE := Color(0.698, 0.569, 0.408, 0.40)
const PAL_BRASS := Color(0.773, 0.612, 0.357, 0.96)
const PAL_BRASS_HI := Color(0.922, 0.831, 0.627, 0.98)
const PAL_GOLD := Color(0.847, 0.706, 0.471, 0.98)
const PAL_GOLD_SOFT := Color(0.737, 0.627, 0.478, 0.52)
const PAL_GLINT := Color(0.953, 0.843, 0.620, 1.0)
const PAL_CRIMSON := Color(0.784, 0.329, 0.314, 0.96)
const PAL_CRIMSON_BRIGHT := Color(0.894, 0.427, 0.388, 0.98)
const PAL_CRIMSON_SOFT := Color(0.784, 0.329, 0.314, 0.42)
const PAL_CRIMSON_DARK := Color(0.443, 0.157, 0.169, 0.96)
const PAL_WAX_RED := Color(0.588, 0.188, 0.196, 0.98)
const PAL_WAX_RIM := Color(0.855, 0.467, 0.427, 0.95)
const PAL_AMBER := Color(0.863, 0.627, 0.235, 0.96)
const PAL_AMBER_SOFT := Color(0.863, 0.627, 0.235, 0.48)
const PAL_MINT := Color(0.502, 0.780, 0.706, 0.96)
const PAL_MINT_DARK := Color(0.188, 0.341, 0.322, 0.94)
const PAL_IRON_DARK := Color(0.176, 0.204, 0.224, 0.96)
const PAL_IRON_FRACTURE := Color(0.659, 0.282, 0.251, 0.98)
const PAL_IVORY := Color(0.910, 0.843, 0.722, 1.0)
const PAL_IVORY_MUTED := Color(0.569, 0.600, 0.588, 0.90)
const PAL_TEXT_GOLD := Color(0.941, 0.816, 0.569, 1.0)
const PAL_TEXT_MINT := Color(0.631, 0.867, 0.796, 1.0)
const PAL_TEXT_FRACTURE := Color(0.859, 0.478, 0.431, 1.0)

const ROMAN_STEPS: Array[String] = ["I", "II", "III", "IV"]


class _LoomBanner extends Control:
	var last_primitive_count: int = 0
	var motion_redraws: int = 0
	var state_redraws: int = 0
	var pulse_phase: float = 0.0
	var _anim_clock: float = 0.0
	var _state_signature: String = ""

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		clip_contents = true
		custom_minimum_size = Vector2(320, 42)

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		resized.connect(queue_redraw)

	func _resolve_font() -> Font:
		var font: Font = get_theme_default_font()
		if font != null:
			return font
		if ResourceLoader.exists(GLOBAL_FONT_PATH):
			return load(GLOBAL_FONT_PATH) as Font
		return null

	func _draw_centered_text(font: Font, center: Vector2, text: String, font_size: int, tint: Color) -> int:
		if font == null or text.is_empty():
			return 0
		var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		var ascent := font.get_ascent(font_size)
		var descent := font.get_descent(font_size)
		var baseline_y := center.y + (ascent - descent) * 0.5
		draw_string(font, Vector2(center.x - text_size.x * 0.5, baseline_y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, tint)
		return 1

	func _draw_right_text(font: Font, right_x: float, center_y: float, text: String, font_size: int, tint: Color) -> int:
		if font == null or text.is_empty():
			return 0
		var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		var ascent := font.get_ascent(font_size)
		var descent := font.get_descent(font_size)
		var baseline_y := center_y + (ascent - descent) * 0.5
		draw_string(font, Vector2(right_x - text_size.x, baseline_y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, tint)
		return 1

	static func _diamond_points(center: Vector2, rx: float, ry: float) -> PackedVector2Array:
		return PackedVector2Array([
			center + Vector2(0.0, -ry),
			center + Vector2(rx, 0.0),
			center + Vector2(0.0, ry),
			center + Vector2(-rx, 0.0),
		])

	func _commit_state(next_signature: String) -> bool:
		if next_signature == _state_signature:
			return false
		_state_signature = next_signature
		state_redraws += 1
		queue_redraw()
		return true

	func _step_motion(delta: float, active: bool, speed: float) -> void:
		if not MOTION.enabled or not active or not visible or not is_visible_in_tree():
			_anim_clock = 0.0
			return
		if not is_finite(delta) or delta <= 0.0:
			return
		var advance := minf(delta, 0.1)
		_anim_clock += advance
		if _anim_clock < MOTION.FRAME_SECONDS:
			return
		pulse_phase = fmod(pulse_phase + _anim_clock * speed, TAU)
		_anim_clock = fmod(_anim_clock, MOTION.FRAME_SECONDS)
		motion_redraws += 1
		queue_redraw()


class LoadoutReliquaryBanner extends _LoomBanner:
	const PULSE_SPEED := 2.4
	var actionable: bool = false
	var crest_swapped: bool = false
	var swapped_count: int = 0
	var preserved_count: int = 0
	var clamped_resources: bool = false
	var currency_cost: int = 0
	var slot_states: Array[String] = []

	func _init() -> void:
		super._init()
		name = "LoadoutReliquaryBanner"
		custom_minimum_size = Vector2(320, 42)
		slot_states = _empty_slots()

	static func _empty_slots() -> Array[String]:
		var out: Array[String] = []
		for _i in range(LOADOUT_SLOT_CAPS):
			out.append("unavailable")
		return out

	func sync_quote(quote: Dictionary, is_pending: bool = false) -> void:
		var ok := bool(quote.get("ok", false)) and bool(quote.get("can_restore", false)) and not String(quote.get("fingerprint", "")).is_empty() and not is_pending
		var next_crest_swapped := false
		var next_swapped_count := 0
		var next_preserved := 0
		var next_clamped := false
		var next_cost := maxi(0, int(quote.get("currency_cost", 0)))
		var next_slots: Array[String] = []

		if not ok:
			next_slots = _empty_slots()
		else:
			var swapped_map: Dictionary = {}
			var raw_changes: Variant = quote.get("changes", [])
			if raw_changes is Array:
				for item in raw_changes:
					if not item is Dictionary:
						continue
					next_swapped_count += 1
					var kind := String(item.get("kind", ""))
					if kind == "crest":
						next_crest_swapped = true
					elif kind == "slot":
						var fam := String(item.get("family", ""))
						var idx := int(item.get("slot", 0))
						var key := "%s:%d" % [fam, mini(idx, 1)]
						swapped_map[key] = true
					elif kind == "active":
						var field := String(item.get("field", ""))
						if field == "active_skill_slot":
							swapped_map["thread_skill:0"] = true
						elif field == "active_tool_slot":
							swapped_map["tool:0"] = true

			var families: Dictionary = quote.get("equipped_families", {}) if quote.get("equipped_families") is Dictionary else {}
			var layout: Array = [
				["thread_skill", 0], ["thread_skill", 1],
				["tool", 0], ["tool", 1],
				["combat_accessory", 0], ["combat_accessory", 1],
				["travel_accessory", 0], ["travel_accessory", 1],
			]
			for entry in layout:
				var fam := String(entry[0])
				var idx := int(entry[1])
				var key := "%s:%d" % [fam, idx]
				var arr: Array = families.get(fam, []) if families.get(fam) is Array else []
				var occupied := idx < arr.size() and not String(arr[idx]).is_empty()
				if not occupied and idx == 1 and arr.size() > 2 and not String(arr[2]).is_empty():
					occupied = true
				if swapped_map.has(key):
					next_slots.append("swapped")
				elif occupied:
					next_slots.append("preserved")
					next_preserved += 1
				else:
					next_slots.append("empty")

			var res: Dictionary = quote.get("resources", {}) if quote.get("resources") is Dictionary else {}
			if int(res.get("hp_after", 0)) < int(res.get("hp_before", 0)) or int(res.get("energy_after", 0)) < int(res.get("energy_before", 0)):
				next_clamped = true

		actionable = ok
		crest_swapped = next_crest_swapped
		swapped_count = next_swapped_count
		preserved_count = next_preserved
		clamped_resources = next_clamped
		currency_cost = next_cost
		slot_states = next_slots
		_commit_state("%s|%s|%d|%d|%s|%d|%s" % [
			str(actionable), str(crest_swapped), swapped_count, preserved_count,
			str(clamped_resources), currency_cost, ",".join(slot_states)
		])

	func _process(delta: float) -> void:
		_step_motion(delta, actionable and (swapped_count > 0 or crest_swapped), PULSE_SPEED)

	func _draw() -> void:
		var prims := 0
		if size.x < 120.0 or size.y < 24.0:
			last_primitive_count = 0
			return
		var font := _resolve_font()
		var pulse := 0.5 + 0.5 * sin(pulse_phase) if MOTION.enabled else 0.5
		var mid_y := size.y * 0.5

		# Forged obsidian-slate plate and bronze frame.
		var border_col := PAL_CRIMSON if clamped_resources else (PAL_GOLD if (actionable and swapped_count > 0) else (PAL_BRONZE if actionable else PAL_SLATE_EDGE))
		draw_rect(Rect2(Vector2.ZERO, size), PAL_BACKPLATE, true)
		draw_rect(Rect2(Vector2(0.5, 0.5), size - Vector2.ONE), border_col, false, 1.0, false)
		prims += 2

		# Left forged bronze Crest Medallion.
		var crest_center := Vector2(24.0, mid_y)
		var crest_r := minf(12.5, size.y * 0.31)
		var crest_fill := PAL_WAX_RED if crest_swapped else (PAL_WELL if actionable else PAL_IRON_DARK)
		var crest_rim := PAL_GLINT if crest_swapped else (PAL_BRONZE if actionable else PAL_IRON_FRACTURE)
		draw_circle(crest_center, crest_r, crest_fill)
		draw_arc(crest_center, crest_r, 0.0, TAU, 16, crest_rim, 1.4 if crest_swapped else 1.1, false)
		var inner_r := (4.8 + pulse * 0.7) if crest_swapped else 4.2
		var inner_col := PAL_GLINT if crest_swapped else (PAL_GOLD if actionable else PAL_IRON_FRACTURE)
		draw_colored_polygon(_diamond_points(crest_center, inner_r, inner_r * 1.15), inner_col)
		prims += 3

		# Loom corridor spans between crest medallion and right delta block.
		var left_x := 52.0
		var right_div_x := maxf(left_x + 120.0, size.x - 84.0)
		var rail_col := PAL_CRIMSON_SOFT if (actionable and swapped_count > 0) else PAL_BRONZE_HAIRLINE
		draw_line(Vector2(left_x - 8.0, mid_y), Vector2(right_div_x - 10.0, mid_y), rail_col, 1.2, false)
		prims += 1

		var span := maxf(64.0, (right_div_x - 22.0) - left_x)
		var step_x := span / float(LOADOUT_SLOT_CAPS - 1)
		var swapped_pts := PackedVector2Array()
		for idx in range(LOADOUT_SLOT_CAPS):
			var state := slot_states[idx] if idx < slot_states.size() else "unavailable"
			var cx := left_x + float(idx) * step_x
			var center := Vector2(cx, mid_y)
			if state == "swapped":
				swapped_pts.append(center)
				var r := 6.0 + pulse * 0.6
				draw_colored_polygon(_diamond_points(center, r, r), PAL_CRIMSON)
				draw_arc(center, r + 1.4, 0.0, TAU, 12, PAL_GOLD, 1.2, false)
				draw_line(Vector2(cx, mid_y - r - 4.0), Vector2(cx, mid_y - r - 1.0), PAL_GLINT, 1.4, false)
				prims += 3
			elif state == "preserved":
				draw_colored_polygon(_diamond_points(center, 5.2, 5.2), PAL_WELL)
				draw_arc(center, 5.6, 0.0, TAU, 12, PAL_BRONZE, 1.1, false)
				prims += 2
			elif state == "empty":
				draw_circle(center, 4.2, PAL_SLATE_EMPTY)
				draw_arc(center, 4.4, 0.0, TAU, 10, PAL_SLATE_EDGE, 1.0, false)
				prims += 2
			else:
				draw_rect(Rect2(center - Vector2(4.0, 4.0), Vector2(8.0, 8.0)), PAL_IRON_DARK, true)
				draw_line(center + Vector2(-4.0, -4.0), center + Vector2(4.0, 4.0), PAL_IRON_FRACTURE, 1.2, false)
				prims += 2

		# Crimson thread linkage across swapped slot pins.
		if swapped_pts.size() >= 2:
			var thread_pts := PackedVector2Array()
			for pt in swapped_pts:
				thread_pts.append(pt + Vector2(0.0, 8.5))
			draw_polyline(thread_pts, PAL_CRIMSON_BRIGHT, 1.3, false)
			prims += 1

		# Right divider, numeric delta readout, and HP/Thread clamp bar.
		draw_line(Vector2(right_div_x, 6.0), Vector2(right_div_x, size.y - 6.0), PAL_BRONZE_HAIRLINE, 1.0, false)
		prims += 1

		var badge_text := "--"
		var badge_tint := PAL_IVORY_MUTED
		if actionable:
			badge_text = ("+%d" % swapped_count) if swapped_count > 0 else "=0"
			badge_tint = PAL_TEXT_FRACTURE if clamped_resources else (PAL_TEXT_GOLD if swapped_count > 0 else PAL_IVORY)
		prims += _draw_right_text(font, size.x - 10.0, mid_y - 5.0, badge_text, TYPE.CONTROL, badge_tint)

		# Resource clamp indicator notch at bottom right.
		var bar_rect := Rect2(right_div_x + 10.0, size.y - 11.0, maxf(24.0, size.x - right_div_x - 20.0), 4.0)
		var bar_col := PAL_IRON_FRACTURE if clamped_resources else (PAL_BRONZE if actionable else PAL_SLATE_EDGE)
		draw_rect(bar_rect, bar_col, true)
		prims += 1
		if clamped_resources:
			var tip := Vector2(right_div_x + 16.0, mid_y - 5.0)
			var chev := PackedVector2Array([tip + Vector2(-4.0, -2.5), tip + Vector2(0.0, 2.5), tip + Vector2(4.0, -2.5)])
			draw_polyline(chev, PAL_CRIMSON_BRIGHT, 1.6, false)
			prims += 1

		last_primitive_count = prims


class ConversionBlueprintBanner extends _LoomBanner:
	const PULSE_SPEED := 3.0
	var mode: String = "empty"
	var held_stock: int = 0
	var required_stock: int = 0
	var yield_stock: int = 0
	var step_count: int = 0
	var plan_cost: int = 0
	var recipe_count: int = 0
	var search_progress: float = 0.0

	func _init() -> void:
		super._init()
		name = "ConversionBlueprintBanner"
		custom_minimum_size = Vector2(320, 42)

	func sync_plan(
		next_mode: String,
		next_held: int,
		next_required: int,
		next_yield: int,
		next_steps: int,
		next_cost: int,
		next_recipes: int,
		next_progress: float = 0.0
	) -> void:
		var clamped_mode := next_mode if next_mode in ["empty", "ready", "searching", "solved", "failed"] else "empty"
		mode = clamped_mode
		held_stock = maxi(0, next_held)
		required_stock = maxi(0, next_required)
		yield_stock = maxi(0, next_yield)
		step_count = clampi(next_steps, 0, CONVERSION_MAX_STEPS)
		plan_cost = maxi(0, next_cost)
		recipe_count = maxi(0, next_recipes)
		search_progress = clampf(next_progress if is_finite(next_progress) else 0.0, 0.0, 1.0)
		_commit_state("%s|%d|%d|%d|%d|%d|%d|%.2f" % [
			mode, held_stock, required_stock, yield_stock, step_count, plan_cost, recipe_count, search_progress
		])

	func _process(delta: float) -> void:
		_step_motion(delta, mode == "searching" or (mode == "solved" and step_count > 0), PULSE_SPEED)

	func _draw() -> void:
		var prims := 0
		if size.x < 140.0 or size.y < 24.0:
			last_primitive_count = 0
			return
		var font := _resolve_font()
		var pulse := 0.5 + 0.5 * sin(pulse_phase) if MOTION.enabled else 0.5
		var mid_y := size.y * 0.5

		# Apothecary slate chamber and brass rim.
		var rim_col := PAL_MINT if mode == "solved" else (PAL_AMBER if mode == "searching" else (PAL_IRON_FRACTURE if mode == "failed" else (PAL_BRASS if mode == "ready" else PAL_SLATE_EDGE)))
		draw_rect(Rect2(Vector2.ZERO, size), PAL_BACKPLATE, true)
		draw_rect(Rect2(Vector2(0.5, 0.5), size - Vector2.ONE), rim_col, false, 1.0, false)
		prims += 2

		# Left Apothecary Brass Crucible Vessel.
		var cx := 26.0
		var cauldron := PackedVector2Array([
			Vector2(cx - 12.0, mid_y - 7.0),
			Vector2(cx + 12.0, mid_y - 7.0),
			Vector2(cx + 8.0, mid_y + 10.0),
			Vector2(cx - 8.0, mid_y + 10.0),
		])
		draw_colored_polygon(cauldron, PAL_WELL if mode != "empty" else PAL_IRON_DARK)
		draw_line(Vector2(cx - 14.0, mid_y - 7.0), Vector2(cx + 14.0, mid_y - 7.0), PAL_BRASS if mode != "empty" else PAL_SLATE_EDGE, 2.0, false)
		var stock_ratio := clampf(float(held_stock) / float(maxi(1, required_stock)), 0.0, 1.0) if mode != "empty" else 0.0
		var fill_h := maxf(2.0, 12.0 * stock_ratio) if stock_ratio > 0.0 else 0.0
		if fill_h > 0.0:
			var meniscus_col := PAL_MINT if (mode == "solved" or held_stock >= required_stock) else PAL_AMBER
			draw_rect(Rect2(cx - 6.5, mid_y + 9.0 - fill_h, 13.0, fill_h), meniscus_col, true)
			prims += 1
		draw_arc(Vector2(cx, mid_y - 9.0), 5.0, PI, TAU, 10, PAL_BRASS_HI if mode == "solved" else PAL_BRONZE_DIM, 1.1, false)
		prims += 3

		# Step-chain schematic across 4 alchemical chambers (I .. IV).
		var chain_left := 60.0
		var right_div_x := maxf(chain_left + 130.0, size.x - 112.0)
		draw_line(Vector2(chain_left - 14.0, mid_y), Vector2(right_div_x - 10.0, mid_y), PAL_BRONZE_HAIRLINE, 1.2, false)
		prims += 1

		var span := maxf(72.0, (right_div_x - 24.0) - chain_left)
		var step_x := span / float(CONVERSION_MAX_STEPS - 1)
		var active_pts := PackedVector2Array()

		for idx in range(CONVERSION_MAX_STEPS):
			var pos := Vector2(chain_left + float(idx) * step_x, mid_y)
			var lit := mode == "solved" and idx < step_count
			var scanning := mode == "searching" and float(idx) / float(CONVERSION_MAX_STEPS) <= search_progress + 0.15
			var broken := mode == "failed" and idx == 0
			var core := PAL_SLATE_EMPTY
			var ring := PAL_SLATE_EDGE
			var label_col := PAL_IVORY_MUTED
			if lit:
				core = PAL_MINT_DARK
				ring = PAL_MINT
				label_col = PAL_TEXT_MINT
				active_pts.append(pos)
			elif scanning:
				core = PAL_WELL
				ring = PAL_AMBER
				label_col = PAL_TEXT_GOLD
			elif broken:
				core = PAL_IRON_DARK
				ring = PAL_IRON_FRACTURE
				label_col = PAL_TEXT_FRACTURE
			elif mode == "ready" and idx < mini(recipe_count, CONVERSION_MAX_STEPS):
				core = PAL_WELL
				ring = PAL_BRONZE
				label_col = PAL_IVORY
			draw_circle(pos, 10.0, core)
			draw_arc(pos, 10.0, 0.0, TAU, 14, ring, 1.4 if (lit or scanning) else 1.0, false)
			prims += 2
			prims += _draw_centered_text(font, pos, ROMAN_STEPS[idx], TYPE.BREADCRUMB, label_col)

		# Conduit highlight, search pulse bead, or failure iron break.
		if mode == "solved":
			if active_pts.size() >= 2:
				draw_polyline(active_pts, PAL_MINT, 1.8, false)
				prims += 1
			elif step_count == 0:
				draw_line(Vector2(chain_left - 12.0, mid_y - 12.0), Vector2(right_div_x - 14.0, mid_y - 12.0), PAL_MINT, 1.5, false)
				prims += 1
			var bead_t := fmod(pulse_phase / TAU, 1.0) if (MOTION.enabled and step_count > 0) else 0.5
			var bead_x := lerpf(chain_left, chain_left + float(maxi(0, step_count - 1)) * step_x, bead_t)
			draw_circle(Vector2(bead_x, mid_y - 12.0), 2.4, PAL_GLINT)
			prims += 1
		elif mode == "searching":
			var sweep_u := fmod(pulse_phase / TAU, 1.0) if MOTION.enabled else search_progress
			var bead_x := lerpf(chain_left, chain_left + span, sweep_u)
			draw_line(Vector2(chain_left, mid_y - 12.0), Vector2(bead_x, mid_y - 12.0), PAL_AMBER, 1.6, false)
			draw_circle(Vector2(bead_x, mid_y - 12.0), 2.6 + pulse * 0.5, PAL_GLINT)
			prims += 2
		elif mode == "failed":
			var fx := (chain_left + right_div_x - 14.0) * 0.5
			draw_line(Vector2(fx - 7.0, mid_y - 7.0), Vector2(fx + 7.0, mid_y + 7.0), PAL_IRON_FRACTURE, 1.8, false)
			draw_line(Vector2(fx + 7.0, mid_y - 7.0), Vector2(fx - 7.0, mid_y + 7.0), PAL_IRON_FRACTURE, 1.8, false)
			prims += 2

		# Right divider + Target Yield/Deficit ratio gauge.
		draw_line(Vector2(right_div_x, 6.0), Vector2(right_div_x, size.y - 6.0), PAL_BRONZE_HAIRLINE, 1.0, false)
		prims += 1

		var display_yield := yield_stock if mode == "solved" else held_stock
		var ratio_text := "--/--" if mode == "empty" else ("%d/%d" % [display_yield, required_stock])
		var ratio_tint := PAL_IVORY_MUTED
		if mode == "solved":
			ratio_tint = PAL_TEXT_MINT
		elif mode == "failed":
			ratio_tint = PAL_TEXT_FRACTURE
		elif mode == "searching":
			ratio_tint = PAL_TEXT_GOLD
		elif mode == "ready":
			ratio_tint = PAL_TEXT_MINT if held_stock >= required_stock else PAL_IVORY
		prims += _draw_right_text(font, size.x - 10.0, mid_y - 6.0, ratio_text, TYPE.CONTROL, ratio_tint)

		# Compact yield-vs-target fill bar beneath the numeric readout.
		var gauge_x := right_div_x + 10.0
		var gauge_w := maxf(36.0, size.x - gauge_x - 10.0)
		var gauge_rect := Rect2(gauge_x, size.y - 12.0, gauge_w, 6.0)
		draw_rect(gauge_rect, PAL_SLATE_EMPTY, true)
		var ratio := clampf(float(display_yield) / float(maxi(1, required_stock)), 0.0, 1.0) if mode != "empty" else 0.0
		if ratio > 0.0:
			var fill_col := PAL_MINT if (mode == "solved" or display_yield >= required_stock) else (PAL_IRON_FRACTURE if mode == "failed" else PAL_AMBER)
			draw_rect(Rect2(gauge_x + 1.0, size.y - 11.0, maxf(2.0, (gauge_w - 2.0) * ratio), 4.0), fill_col, true)
			prims += 1
		draw_rect(gauge_rect, PAL_BRONZE_DIM, false, 1.0, false)
		prims += 2

		last_primitive_count = prims


class ThreadBobbinGaugeBanner extends _LoomBanner:
	const PULSE_SPEED := 2.6
	var valid: bool = false
	var held: int = 0
	var maximum: int = 1
	var reserve_cost: int = 0
	var remaining: int = 0
	var required: int = 0
	var deficit: int = 0
	var supported: bool = true
	var reservation_short: bool = false
	var first_short: int = -1
	var action_costs: Array[int] = []

	func _init() -> void:
		super._init()
		name = "ThreadBobbinGaugeBanner"
		custom_minimum_size = Vector2(320, 42)

	func sync_preview(preview: Dictionary) -> void:
		var ok := bool(preview.get("ok", false))
		var next_held := maxi(0, int(preview.get("held", 0))) if ok else 0
		var next_max := maxi(1, int(preview.get("maximum", 1))) if ok else 1
		var next_reserve := maxi(0, int(preview.get("reserve", 0))) if ok else 0
		var next_remaining := maxi(0, int(preview.get("remaining", 0))) if ok else 0
		var next_required := maxi(0, int(preview.get("required", 0))) if ok else 0
		var next_deficit := maxi(0, int(preview.get("deficit", 0))) if ok else 0
		var next_supported := bool(preview.get("supported", true)) if ok else false
		var next_res_short := bool(preview.get("reservation_short", false)) if ok else false
		var next_first_short := int(preview.get("first_short", -1)) if ok else -1
		var next_costs: Array[int] = []
		if ok:
			var raw_rows: Variant = preview.get("rows", [])
			if raw_rows is Array:
				for idx in range(mini(raw_rows.size(), THREAD_MAX_SLOTS)):
					var row: Variant = raw_rows[idx]
					if row is Dictionary:
						next_costs.append(maxi(0, int(row.get("cost", 0))))

		valid = ok
		held = next_held
		maximum = next_max
		reserve_cost = next_reserve
		remaining = next_remaining
		required = next_required
		deficit = next_deficit
		supported = next_supported
		reservation_short = next_res_short
		first_short = next_first_short
		action_costs = next_costs
		_commit_state("%s|%d|%d|%d|%d|%d|%d|%s|%s|%d|%s" % [
			str(valid), held, maximum, reserve_cost, remaining, required, deficit,
			str(supported), str(reservation_short), first_short, str(action_costs)
		])

	func _process(delta: float) -> void:
		_step_motion(delta, valid and (not action_costs.is_empty() or reserve_cost > 0), PULSE_SPEED)

	func _draw() -> void:
		var prims := 0
		if size.x < 140.0 or size.y < 24.0:
			last_primitive_count = 0
			return
		var font := _resolve_font()
		var pulse := 0.5 + 0.5 * sin(pulse_phase) if MOTION.enabled else 0.5
		var mid_y := size.y * 0.5

		# Forged slate plate and silk/bronze border.
		var frame_col := PAL_IRON_FRACTURE if (valid and not supported) else (PAL_CRIMSON if (valid and not action_costs.is_empty()) else (PAL_BRONZE if valid else PAL_SLATE_EDGE))
		draw_rect(Rect2(Vector2.ZERO, size), PAL_BACKPLATE, true)
		draw_rect(Rect2(Vector2(0.5, 0.5), size - Vector2.ONE), frame_col, false, 1.0, false)
		prims += 2

		# Left Carved Bronze Spool Bobbin (2 flanges + spindle + silk wrap + highlight).
		var bx := 24.0
		var flange_col := PAL_BRONZE if valid else PAL_SLATE_EDGE
		draw_rect(Rect2(bx - 12.0, 6.0, 24.0, 4.0), flange_col, true)
		draw_rect(Rect2(bx - 12.0, size.y - 10.0, 24.0, 4.0), flange_col, true)
		draw_rect(Rect2(bx - 4.0, 10.0, 8.0, size.y - 20.0), PAL_IRON_DARK, true)
		var fill_frac := clampf(float(held) / float(maxi(1, maximum)), 0.0, 1.0) if valid else 0.0
		var wrap_w := 4.0 + 14.0 * fill_frac
		var silk_col := PAL_CRIMSON_BRIGHT if (valid and supported) else (PAL_IRON_FRACTURE if valid else PAL_SLATE_EMPTY)
		draw_rect(Rect2(bx - wrap_w * 0.5, 11.0, wrap_w, size.y - 22.0), silk_col, true)
		draw_line(Vector2(bx - wrap_w * 0.5 + 1.0, 13.0), Vector2(bx - wrap_w * 0.5 + 1.0, size.y - 13.0), PAL_GLINT if (valid and fill_frac > 0.05) else PAL_BRONZE_DIM, 1.0, false)
		prims += 5

		# Center reservation gauge corridor.
		var bar_left := 52.0
		var right_div_x := maxf(bar_left + 120.0, size.x - 102.0)
		var bar_w := maxf(64.0, (right_div_x - 12.0) - bar_left)

		# Upper row: 8 sequence slot pips stitched on a silk guide hairline.
		var pip_y := 10.0
		draw_line(Vector2(bar_left, pip_y), Vector2(bar_left + bar_w, pip_y), PAL_BRONZE_HAIRLINE, 1.0, false)
		prims += 1
		var pip_step := bar_w / float(THREAD_MAX_SLOTS)
		for idx in range(THREAD_MAX_SLOTS):
			var px := bar_left + (float(idx) + 0.5) * pip_step
			var pip_col := PAL_SLATE_EDGE
			if valid and idx < action_costs.size():
				var is_short := reservation_short or (first_short >= 0 and idx >= first_short)
				pip_col = PAL_IRON_FRACTURE if is_short else PAL_CRIMSON_BRIGHT
			draw_circle(Vector2(px, pip_y), 3.0 if idx < action_costs.size() else 2.2, pip_col)
			prims += 1

		# Lower row: Segmented crimson-silk reservation gauge bar.
		var bar_y := 20.0
		var bar_h := 14.0
		var track_rect := Rect2(bar_left, bar_y, bar_w, bar_h)
		draw_rect(track_rect, PAL_WELL, true)
		prims += 1
		var span := maxf(1.0, float(maxi(maximum, maxi(held, required))))
		var inner_x := bar_left + 2.0
		var inner_w := maxf(8.0, bar_w - 4.0)
		var cursor_x := inner_x

		if valid:
			# 1. Heal-threshold reservation block at left edge.
			if reserve_cost > 0:
				var res_w := maxf(3.0, inner_w * (float(reserve_cost) / span))
				var res_col := PAL_IRON_FRACTURE if reservation_short else PAL_AMBER
				draw_rect(Rect2(cursor_x, bar_y + 2.0, minf(res_w, inner_w), bar_h - 4.0), res_col, true)
				cursor_x = minf(inner_x + inner_w, cursor_x + res_w)
				draw_line(Vector2(cursor_x, bar_y - 1.0), Vector2(cursor_x, bar_y + bar_h + 1.0), PAL_GLINT, 1.4, false)
				prims += 2

			# 2. Planned action segments (up to 8 actions).
			for idx in range(action_costs.size()):
				var seg_cost := action_costs[idx]
				var seg_w := maxf(2.0, inner_w * (float(seg_cost) / span) - 1.5)
				var avail_w := (inner_x + inner_w) - cursor_x
				if avail_w <= 1.0:
					break
				var is_short := reservation_short or (first_short >= 0 and idx >= first_short)
				var seg_col := PAL_IRON_FRACTURE if is_short else (PAL_CRIMSON_BRIGHT if (idx % 2 == 0) else PAL_CRIMSON)
				draw_rect(Rect2(cursor_x, bar_y + 2.0, minf(seg_w, avail_w), bar_h - 4.0), seg_col, true)
				cursor_x = minf(inner_x + inner_w, cursor_x + seg_w + 1.5)
				prims += 1

			# 3. Remaining usable thread sheen up to held needle.
			var held_x := inner_x + inner_w * clampf(float(held) / span, 0.0, 1.0)
			if supported and remaining > 0 and held_x > cursor_x + 1.0:
				draw_rect(Rect2(cursor_x, bar_y + 4.0, held_x - cursor_x, bar_h - 8.0), PAL_CRIMSON_SOFT, true)
				prims += 1
			var needle_col := PAL_GLINT if supported else PAL_TEXT_FRACTURE
			draw_line(Vector2(held_x, bar_y - 2.0), Vector2(held_x, bar_y + bar_h + 2.0), needle_col, 1.6 + (pulse * 0.3 if not supported else 0.0), false)
			prims += 1

		draw_rect(track_rect, PAL_BRONZE if valid else PAL_SLATE_EDGE, false, 1.0, false)
		prims += 1

		# Right divider + numeric remaining / deficit & reserve readout.
		draw_line(Vector2(right_div_x, 6.0), Vector2(right_div_x, size.y - 6.0), PAL_BRONZE_HAIRLINE, 1.0, false)
		prims += 1
		var primary_text := "--"
		var primary_tint := PAL_IVORY_MUTED
		var secondary_text := "--/--"
		if valid:
			if deficit > 0:
				primary_text = "-%d" % deficit
				primary_tint = PAL_TEXT_FRACTURE
			else:
				primary_text = "%d/%d" % [remaining, held]
				primary_tint = PAL_TEXT_GOLD if (not action_costs.is_empty() or reserve_cost > 0) else PAL_IVORY
			secondary_text = ("R%d · %d" % [reserve_cost, maximum]) if reserve_cost > 0 else ("%d/%d" % [held, maximum])
		prims += _draw_right_text(font, size.x - 10.0, 13.0, primary_text, TYPE.CONTROL, primary_tint)
		prims += _draw_right_text(font, size.x - 10.0, 30.0, secondary_text, TYPE.BREADCRUMB, PAL_IVORY_MUTED)

		last_primitive_count = prims


class BuildReceiptWaxBanner extends _LoomBanner:
	const PULSE_SPEED := 2.8
	var seal_state: String = "empty"
	var matches: int = 0
	var total: int = 0
	var mismatch_count: int = 0
	var bytes_read: int = 0
	var total_bytes: int = 0
	var source_dirty: bool = false
	var commit_tag: String = "---"
	var pip_states: Array[String] = []

	func _init() -> void:
		super._init()
		name = "BuildReceiptWaxBanner"
		custom_minimum_size = Vector2(320, 42)

	func sync_report(report: Dictionary) -> void:
		var meta: Dictionary = report.get("metadata", {}) if report.get("metadata") is Dictionary else {}
		var files: Array = report.get("files", []) if report.get("files") is Array else []
		var err := String(report.get("error", ""))
		var is_working := bool(report.get("working", false))
		var is_cancelled := bool(report.get("cancelled", false))
		var is_passed := bool(report.get("passed", false))
		var next_matches := maxi(0, int(report.get("matches", 0)))
		var next_total := maxi(0, int(report.get("total", files.size())))
		var next_bytes_read := maxi(0, int(report.get("bytes_read", 0)))
		var next_total_bytes := 0
		var next_mismatches := 0
		var raw_pips: Array[String] = []

		for row in files:
			if not row is Dictionary:
				continue
			next_total_bytes += maxi(0, int(row.get("bytes", 0)))
			var st := String(row.get("status", ""))
			if st == "一致":
				raw_pips.append("ok")
			elif st == "核对中":
				raw_pips.append("scanning")
			elif st in ["待核对", "未完成", ""]:
				raw_pips.append("pending")
			else:
				raw_pips.append("mismatch")
				next_mismatches += 1

		# Fold file statuses into at most RECEIPT_MAX_PIPS (8) buckets so primitives stay < 42.
		var next_pips: Array[String] = []
		if raw_pips.size() <= RECEIPT_MAX_PIPS:
			next_pips = raw_pips
		else:
			for bucket in range(RECEIPT_MAX_PIPS):
				var start_i := int(floor(float(bucket) * float(raw_pips.size()) / float(RECEIPT_MAX_PIPS)))
				var end_i := maxi(start_i + 1, int(floor(float(bucket + 1) * float(raw_pips.size()) / float(RECEIPT_MAX_PIPS))))
				var agg := "ok"
				for k in range(start_i, mini(end_i, raw_pips.size())):
					var s := raw_pips[k]
					if s == "mismatch":
						agg = "mismatch"
						break
					elif s == "scanning":
						agg = "scanning"
					elif s == "pending" and agg == "ok":
						agg = "pending"
				next_pips.append(agg)

		var next_state := "empty"
		if meta.is_empty():
			next_state = "error" if not err.is_empty() else "empty"
		elif not err.is_empty():
			next_state = "error"
		elif is_working:
			next_state = "working"
		elif is_passed:
			next_state = "passed"
		elif next_mismatches > 0:
			next_state = "mismatch"
		elif is_cancelled:
			next_state = "cancelled"
		else:
			next_state = "pending"

		var raw_commit := String(meta.get("source_commit", ""))
		var next_commit := ("#" + raw_commit.left(7)) if raw_commit.length() >= 7 else "---"
		var next_dirty := bool(meta.get("source_dirty", false))

		seal_state = next_state
		matches = next_matches
		total = next_total
		mismatch_count = next_mismatches
		bytes_read = next_bytes_read
		total_bytes = next_total_bytes
		source_dirty = next_dirty
		commit_tag = next_commit
		pip_states = next_pips
		_commit_state("%s|%d|%d|%d|%d|%d|%s|%s|%s" % [
			seal_state, matches, total, mismatch_count, bytes_read, total_bytes,
			str(source_dirty), commit_tag, ",".join(pip_states)
		])

	func _process(delta: float) -> void:
		_step_motion(delta, seal_state == "working" or seal_state == "passed", PULSE_SPEED)

	func _draw() -> void:
		var prims := 0
		if size.x < 140.0 or size.y < 24.0:
			last_primitive_count = 0
			return
		var font := _resolve_font()
		var pulse := 0.5 + 0.5 * sin(pulse_phase) if MOTION.enabled else 0.5
		var mid_y := size.y * 0.5

		# Forged slate receipt plate and wax/gold border.
		var border_col := PAL_GOLD if seal_state == "passed" else (PAL_AMBER if seal_state == "working" else (PAL_IRON_FRACTURE if seal_state in ["mismatch", "error"] else (PAL_BRONZE if seal_state in ["pending", "cancelled"] else PAL_SLATE_EDGE)))
		draw_rect(Rect2(Vector2.ZERO, size), PAL_BACKPLATE, true)
		draw_rect(Rect2(Vector2(0.5, 0.5), size - Vector2.ONE), border_col, false, 1.0, false)
		prims += 2

		# Left Crimson Sealing-Wax Medallion.
		var wax_center := Vector2(24.0, mid_y)
		var wax_r := minf(12.5, size.y * 0.31)
		if seal_state == "passed":
			draw_circle(wax_center, wax_r, PAL_WAX_RED)
			draw_arc(wax_center, wax_r, 0.0, TAU, 16, PAL_GLINT, 1.4, false)
			draw_colored_polygon(_diamond_points(wax_center, 4.4 + pulse * 0.5, 5.2 + pulse * 0.5), PAL_GLINT)
			prims += 3
		elif seal_state == "working":
			draw_circle(wax_center, wax_r, PAL_WAX_RED)
			draw_arc(wax_center, wax_r + 2.0, pulse_phase, pulse_phase + PI * 1.35, 14, PAL_AMBER, 1.5, false)
			draw_colored_polygon(_diamond_points(wax_center, 4.2, 4.2), PAL_AMBER)
			prims += 3
		elif seal_state in ["mismatch", "error"]:
			draw_circle(wax_center, wax_r, PAL_IRON_DARK)
			draw_arc(wax_center, wax_r, 0.0, TAU, 16, PAL_IRON_FRACTURE, 1.4, false)
			draw_line(wax_center + Vector2(-7.0, -7.0), wax_center + Vector2(7.0, 7.0), PAL_IRON_FRACTURE, 1.8, false)
			draw_line(wax_center + Vector2(7.0, -7.0), wax_center + Vector2(-7.0, 7.0), PAL_IRON_FRACTURE, 1.8, false)
			prims += 4
		elif seal_state in ["pending", "cancelled"]:
			draw_circle(wax_center, wax_r, PAL_WELL)
			draw_arc(wax_center, wax_r, 0.0, TAU, 16, PAL_BRONZE, 1.3, false)
			draw_colored_polygon(_diamond_points(wax_center, 3.8, 3.8), PAL_BRONZE_DIM)
			prims += 3
		else:
			draw_circle(wax_center, wax_r, PAL_SLATE_EMPTY)
			draw_arc(wax_center, wax_r, 0.0, TAU, 14, PAL_SLATE_EDGE, 1.0, false)
			prims += 2

		# Center manifest audit pips + byte verification rail.
		var rail_left := 52.0
		var right_div_x := maxf(rail_left + 120.0, size.x - 108.0)
		var rail_w := maxf(64.0, (right_div_x - 14.0) - rail_left)

		var pip_y := 13.0
		draw_line(Vector2(rail_left, pip_y), Vector2(rail_left + rail_w, pip_y), PAL_BRONZE_HAIRLINE, 1.0, false)
		prims += 1

		var count := pip_states.size()
		if count > 0:
			var step_x := rail_w / float(maxi(1, count))
			for idx in range(count):
				var px := rail_left + (float(idx) + 0.5) * step_x
				var pos := Vector2(px, pip_y)
				var st := pip_states[idx]
				if st == "ok":
					draw_circle(pos, 4.6, PAL_WAX_RED)
					draw_arc(pos, 4.6, 0.0, TAU, 10, PAL_GOLD, 1.1, false)
					prims += 2
				elif st == "scanning":
					draw_colored_polygon(_diamond_points(pos, 4.8, 4.8), PAL_AMBER)
					draw_arc(pos, 5.4, 0.0, TAU, 10, PAL_GLINT, 1.0, false)
					prims += 2
				elif st == "mismatch":
					draw_circle(pos, 4.6, PAL_IRON_DARK)
					draw_line(pos + Vector2(-4.5, -4.5), pos + Vector2(4.5, 4.5), PAL_IRON_FRACTURE, 1.5, false)
					prims += 2
				else:
					draw_circle(pos, 4.0, PAL_SLATE_EMPTY)
					draw_arc(pos, 4.2, 0.0, TAU, 10, PAL_BRONZE_DIM, 1.0, false)
					prims += 2

		# Byte-verification progress bar + clean/dirty indicator diamond.
		var bar_y := 26.0
		var bar_h := 8.0
		var bar_w := maxf(44.0, rail_w - 18.0)
		var bar_rect := Rect2(rail_left, bar_y, bar_w, bar_h)
		draw_rect(bar_rect, PAL_WELL, true)
		var byte_ratio := 0.0
		if total_bytes > 0:
			byte_ratio = clampf(float(bytes_read) / float(total_bytes), 0.0, 1.0)
		elif seal_state == "passed":
			byte_ratio = 1.0
		if byte_ratio > 0.0:
			var fill_col := PAL_GOLD if seal_state == "passed" else (PAL_IRON_FRACTURE if seal_state in ["mismatch", "error"] else PAL_CRIMSON)
			draw_rect(Rect2(rail_left + 1.0, bar_y + 1.0, maxf(2.0, (bar_w - 2.0) * byte_ratio), bar_h - 2.0), fill_col, true)
			prims += 1
		draw_rect(bar_rect, PAL_BRONZE_DIM, false, 1.0, false)
		prims += 2

		# Source-dirty wax pip next to byte bar (amber if dirty, bronze if clean, slate if empty).
		var dirty_center := Vector2(rail_left + bar_w + 10.0, bar_y + bar_h * 0.5)
		var dirty_col := PAL_SLATE_EDGE if seal_state == "empty" else (PAL_AMBER if source_dirty else PAL_BRONZE)
		draw_colored_polygon(_diamond_points(dirty_center, 4.0, 4.0), dirty_col)
		prims += 1

		# Right divider + commit stamp + match ratio readout.
		draw_line(Vector2(right_div_x, 6.0), Vector2(right_div_x, size.y - 6.0), PAL_BRONZE_HAIRLINE, 1.0, false)
		prims += 1
		var tally_text := "%d/%d" % [matches, total] if total > 0 else "--"
		var tally_tint := PAL_TEXT_GOLD if seal_state == "passed" else (PAL_TEXT_FRACTURE if seal_state in ["mismatch", "error"] else (PAL_IVORY if total > 0 else PAL_IVORY_MUTED))
		prims += _draw_right_text(font, size.x - 10.0, 13.0, tally_text, TYPE.CONTROL, tally_tint)
		prims += _draw_right_text(font, size.x - 10.0, 30.0, commit_tag, TYPE.BREADCRUMB, PAL_TEXT_GOLD if source_dirty else PAL_IVORY_MUTED)

		last_primitive_count = prims
