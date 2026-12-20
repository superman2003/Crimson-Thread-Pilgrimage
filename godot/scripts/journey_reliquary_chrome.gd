extends RefCounted
## Original procedural forged-bronze, dark-parchment, crimson-silk, and sealing-wax
## header banners for the three-slot save reliquary, the six-region bell-road return
## compass, and the gilded achievement tally folio.
## All geometry uses GLES3-safe non-antialiased primitives (< 60 per control), named
## top-level palette constants, shared ui_type_scale sizes, and decorative_motion gating.

const MOTION := preload("res://scripts/decorative_motion.gd")
const TYPE := preload("res://scripts/ui_type_scale.gd")
const GLOBAL_FONT_PATH := "res://assets/fonts/GlobalTypeface.otf"
const DESK_ART_PATH := "res://scripts/ui_sanctum_desk_art.gd"

# Forged bronze, dark slate parchment, crimson silk, and sealing wax palette.
const PAL_BACKPLATE := Color(0.067, 0.098, 0.114, 0.96)
const PAL_PARCHMENT := Color(0.114, 0.145, 0.161, 0.96)
const PAL_PARCHMENT_ACTIVE := Color(0.165, 0.122, 0.133, 0.98)
const PAL_PARCHMENT_SELECTED := Color(0.145, 0.165, 0.173, 0.98)
const PAL_SLATE_EMPTY := Color(0.082, 0.114, 0.129, 0.92)
const PAL_SLATE_EDGE := Color(0.220, 0.275, 0.302, 0.85)
const PAL_BRONZE := Color(0.698, 0.569, 0.408, 0.95)
const PAL_BRONZE_DIM := Color(0.412, 0.341, 0.259, 0.80)
const PAL_BRONZE_HAIRLINE := Color(0.698, 0.569, 0.408, 0.42)
const PAL_GOLD := Color(0.847, 0.706, 0.471, 0.98)
const PAL_GOLD_SOFT := Color(0.737, 0.627, 0.478, 0.62)
const PAL_COMPLETE_GLINT := Color(0.953, 0.843, 0.620, 1.0)
const PAL_CRIMSON := Color(0.784, 0.329, 0.314, 0.96)
const PAL_CRIMSON_SOFT := Color(0.784, 0.329, 0.314, 0.45)
const PAL_WAX_RED := Color(0.588, 0.188, 0.196, 0.98)
const PAL_WAX_RIM := Color(0.855, 0.467, 0.427, 0.95)
const PAL_WAX_BACKUP := Color(0.506, 0.357, 0.204, 0.96)
const PAL_WAX_BACKUP_RIM := Color(0.796, 0.635, 0.396, 0.95)
const PAL_IRON_FRACTURE := Color(0.580, 0.267, 0.239, 0.96)
const PAL_IRON_DARK := Color(0.176, 0.204, 0.224, 0.96)
const PAL_IRON_BAND := Color(0.380, 0.435, 0.467, 0.88)
const PAL_ACOUSTIC := Color(0.894, 0.753, 0.471, 0.96)
const PAL_ACOUSTIC_SOFT := Color(0.784, 0.635, 0.376, 0.50)
const PAL_IVORY := Color(0.910, 0.843, 0.722, 1.0)
const PAL_IVORY_MUTED := Color(0.569, 0.600, 0.588, 0.90)
const PAL_TEXT_GOLD := Color(0.941, 0.816, 0.569, 1.0)
const PAL_TEXT_FRACTURE := Color(0.835, 0.471, 0.424, 1.0)
const PAL_ART_WHITE := Color(1.0, 1.0, 1.0, 1.0)
const PAL_ART_DIM := Color(0.720, 0.730, 0.760, 0.76)
const PAL_ART_CORRUPT := Color(0.840, 0.520, 0.500, 0.86)
const PAL_ART_BACKUP := Color(0.940, 0.820, 0.640, 0.90)
const PAL_ART_ARCH := Color(0.960, 0.910, 0.840, 0.84)
const PAL_ART_BANNER := Color(0.920, 0.860, 0.780, 0.34)

const ROMAN_SLOTS: Array[String] = ["I", "II", "III"]
const ROMAN_REGIONS: Array[String] = ["I", "II", "III", "IV", "V", "VI"]
const REGION_ORDER: Array[String] = [
	"demo_ch01_moss_bell_court",
	"demo_ch02_rain_foundry_canal",
	"demo_ch03_saltwhite_archive",
	"demo_ch04_broken_string_greenhouse",
	"demo_ch05_obsidian_pilgrim_road",
	"demo_ch06_silent_crown_core",
]


class _ReliquaryBanner extends Control:
	static var _desk_art_present: int = -1
	var last_primitive_count: int = 0
	var motion_redraws: int = 0
	var pulse_phase: float = 0.0
	var used_hand_drawn_art: bool = false
	var _anim_clock: float = 0.0

	func _load_desk_art() -> Variant:
		if _desk_art_present == -1:
			_desk_art_present = 1 if ResourceLoader.exists(DESK_ART_PATH) else 0
		if _desk_art_present == 0:
			return null
		return load(DESK_ART_PATH)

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

	func _draw_centered_text(font: Font, center: Vector2, text: String, font_size: int, tint: Color) -> void:
		if font == null or text.is_empty():
			return
		var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		var ascent := font.get_ascent(font_size)
		var descent := font.get_descent(font_size)
		var baseline_y := center.y + (ascent - descent) * 0.5
		draw_string(font, Vector2(center.x - text_size.x * 0.5, baseline_y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, tint)

	static func _diamond_points(center: Vector2, radius: float) -> PackedVector2Array:
		return PackedVector2Array([
			center + Vector2(0.0, -radius),
			center + Vector2(radius, 0.0),
			center + Vector2(0.0, radius),
			center + Vector2(-radius, 0.0),
		])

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


class SaveSlotSealBanner extends _ReliquaryBanner:
	const PULSE_SPEED := 2.2
	var slots_data: Array = []
	var active_slot: int = 1
	var selected_slot: int = 1
	var operation: String = "switch"
	var quote_ok: bool = false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(320, 52)
		slots_data = _default_slots()

	static func _default_slots() -> Array:
		var out: Array = []
		for index in range(1, 4):
			out.append({
				"slot": index,
				"primary_exists": false,
				"primary_valid": false,
				"backup_exists": false,
				"backup_valid": false,
				"state": "empty",
			})
		return out

	func sync_state(raw_slots: Array, current_world_slot: int, chosen_slot: int, next_action: String, next_quote_ok: bool) -> void:
		var normalized := _default_slots()
		for item in raw_slots:
			if not item is Dictionary:
				continue
			var slot_idx := int(item.get("slot", 0))
			if slot_idx < 1 or slot_idx > 3:
				continue
			var primary: Dictionary = item.get("primary", item) if item.get("primary") is Dictionary else item
			var backup: Dictionary = item.get("backup", {}) if item.get("backup") is Dictionary else {}
			var p_exists := bool(primary.get("exists", false))
			var p_valid := p_exists and bool(primary.get("valid", false))
			var b_exists := bool(backup.get("exists", false))
			var b_valid := b_exists and bool(backup.get("valid", false))
			var state := "empty"
			if p_valid:
				state = "valid"
			elif p_exists:
				state = "corrupt"
			elif b_valid:
				state = "backup_only"
			elif b_exists:
				state = "backup_corrupt"
			normalized[slot_idx - 1] = {
				"slot": slot_idx,
				"primary_exists": p_exists,
				"primary_valid": p_valid,
				"backup_exists": b_exists,
				"backup_valid": b_valid,
				"state": state,
			}
		slots_data = normalized
		active_slot = clampi(current_world_slot, 1, 3)
		selected_slot = clampi(chosen_slot, 1, 3)
		operation = "recover" if next_action == "recover" else "switch"
		quote_ok = next_quote_ok
		queue_redraw()

	func slot_state(slot_idx: int) -> String:
		if slot_idx < 1 or slot_idx > slots_data.size():
			return "empty"
		return String(slots_data[slot_idx - 1].get("state", "empty"))

	func _process(delta: float) -> void:
		_step_motion(delta, true, PULSE_SPEED)

	func _draw() -> void:
		var prims := 0
		if size.x < 48.0 or size.y < 24.0:
			last_primitive_count = 0
			used_hand_drawn_art = false
			return
		var font := _resolve_font()
		var pulse := 0.5 + 0.5 * sin(pulse_phase) if MOTION.enabled else 0.5
		var art: Variant = _load_desk_art()
		var locket_sheet: Texture2D = art.save_bellroad_sheet() as Texture2D if art != null else null
		used_hand_drawn_art = locket_sheet != null
		# Recessed reliquary tray and bronze frame.
		draw_rect(Rect2(Vector2.ZERO, size), PAL_BACKPLATE, true)
		draw_rect(Rect2(Vector2(0.5, 0.5), size - Vector2.ONE), PAL_BRONZE_DIM, false, 1.0, false)
		prims += 2
		# Fine filigree thread running horizontally behind the three lockets.
		var rail_y := size.y * 0.5
		draw_line(Vector2(10.0, rail_y), Vector2(size.x - 10.0, rail_y), PAL_BRONZE_HAIRLINE, 1.0, false)
		prims += 1

		var pad_x := 14.0
		var gap_x := 14.0
		var card_w := maxf(68.0, (size.x - pad_x * 2.0 - gap_x * 2.0) / 3.0)
		var card_h := maxf(26.0, size.y - 12.0)
		var card_y := (size.y - card_h) * 0.5 + 2.0

		for idx in range(3):
			var info: Dictionary = slots_data[idx] if idx < slots_data.size() else {}
			var slot_num := idx + 1
			var is_active := slot_num == active_slot
			var is_selected := slot_num == selected_slot
			var p_exists := bool(info.get("primary_exists", false))
			var p_valid := bool(info.get("primary_valid", false))
			var b_exists := bool(info.get("backup_exists", false))
			var b_valid := bool(info.get("backup_valid", false))

			var card_x := pad_x + float(idx) * (card_w + gap_x)
			var card_rect := Rect2(card_x, card_y, card_w, card_h)

			# Locket recess fill and hammered bronze/iron border.
			var fill_tint := PAL_SLATE_EMPTY
			if p_valid:
				fill_tint = PAL_PARCHMENT_ACTIVE if is_active else (PAL_PARCHMENT_SELECTED if is_selected else PAL_PARCHMENT)
			elif p_exists:
				fill_tint = PAL_IRON_DARK
			elif b_valid:
				fill_tint = PAL_PARCHMENT
			var edge_tint := PAL_SLATE_EDGE
			if is_selected:
				edge_tint = PAL_GOLD if (quote_ok or operation == "switch") else PAL_IRON_FRACTURE
			elif is_active:
				edge_tint = PAL_CRIMSON
			elif p_exists and not p_valid:
				edge_tint = PAL_IRON_FRACTURE
			elif p_valid:
				edge_tint = PAL_BRONZE
			draw_rect(card_rect, fill_tint, true)
			draw_rect(card_rect, edge_tint, false, 1.5 if is_selected else 1.0, false)
			prims += 2

			# Active journey crimson-gold woven crown seated along the locket's top edge.
			if is_active:
				var cx := card_x + card_w * 0.5
				var top_y := card_y
				var crown_pts := PackedVector2Array([
					Vector2(cx - 18.0, top_y),
					Vector2(cx - 11.0, top_y - 5.0),
					Vector2(cx - 4.0, top_y - 1.5),
					Vector2(cx, top_y - 6.0),
					Vector2(cx + 4.0, top_y - 1.5),
					Vector2(cx + 11.0, top_y - 5.0),
					Vector2(cx + 18.0, top_y),
				])
				draw_polyline(crown_pts, PAL_GOLD, 1.5, false)
				draw_circle(Vector2(cx, top_y - 2.0), 2.4 + pulse * 0.4, PAL_CRIMSON)
				prims += 2

			# Primary wax seal medallion (left-center) and backup satellite seal (right-center).
			var primary_center := Vector2(card_x + card_w * 0.34, card_y + card_h * 0.52)
			var backup_center := Vector2(card_x + card_w * 0.72, card_y + card_h * 0.52)
			var primary_r := minf(12.5, card_h * 0.35)
			var backup_r := minf(8.0, card_h * 0.24)

			if locket_sheet != null:
				var locket_key := "empty"
				var locket_tint := PAL_ART_DIM
				if is_selected and p_valid:
					locket_key = "selected"
					locket_tint = PAL_ART_WHITE
				elif is_active or p_valid:
					locket_key = "active"
					locket_tint = PAL_ART_WHITE
				elif p_exists and not p_valid:
					locket_key = "empty"
					locket_tint = PAL_ART_CORRUPT
				var locket_src: Rect2 = art.SAVE_BELLROAD_RECTS[locket_key] as Rect2
				var locket_box := Rect2(card_x + 6.0, card_y - 2.0, minf(34.0, card_w * 0.24), card_h + 4.0)
				prims += int(art.draw_slice_fit(self, locket_sheet, locket_src, locket_box, locket_tint))
				if p_exists and not p_valid:
					var lc := locket_box.get_center()
					draw_line(lc + Vector2(-8.0, -7.0), lc + Vector2(8.0, 7.0), PAL_IRON_FRACTURE, 1.6, false)
					prims += 1
				var roman_center := Vector2(card_x + card_w * 0.44, card_y + card_h * 0.52)
				var roman_tint := PAL_TEXT_GOLD if (is_selected and p_valid) else (PAL_IVORY if p_valid else (PAL_TEXT_FRACTURE if p_exists else PAL_IVORY_MUTED))
				_draw_centered_text(font, roman_center, ROMAN_SLOTS[idx], TYPE.CAPTION, roman_tint)
				prims += 1
				var bak_key := "selected" if b_valid else "empty"
				var bak_tint := PAL_ART_BACKUP if b_valid else (PAL_ART_CORRUPT if b_exists else PAL_ART_DIM)
				var bak_src: Rect2 = art.SAVE_BELLROAD_RECTS[bak_key] as Rect2
				var bak_box := Rect2(backup_center - Vector2(11.0, card_h * 0.44), Vector2(22.0, card_h * 0.88))
				prims += int(art.draw_slice_fit(self, locket_sheet, bak_src, bak_box, bak_tint))
				if b_exists and not b_valid:
					draw_line(backup_center + Vector2(-6.0, -6.0), backup_center + Vector2(6.0, 6.0), PAL_IRON_FRACTURE, 1.4, false)
					prims += 1
			else:
				if p_valid:
					draw_circle(primary_center, primary_r, PAL_WAX_RED)
					draw_arc(primary_center, primary_r, 0.0, TAU, 20, PAL_GOLD if is_active else PAL_WAX_RIM, 1.3, false)
					prims += 2
				elif p_exists:
					# Fractured iron band across damaged/corrupt primary slot.
					draw_circle(primary_center, primary_r, PAL_IRON_DARK)
					draw_arc(primary_center, primary_r, 0.0, TAU, 16, PAL_IRON_FRACTURE, 1.4, false)
					draw_line(primary_center + Vector2(-primary_r * 0.85, -primary_r * 0.55), primary_center + Vector2(primary_r * 0.85, primary_r * 0.55), PAL_IRON_FRACTURE, 1.6, false)
					prims += 3
				else:
					draw_circle(primary_center, primary_r, PAL_SLATE_EMPTY)
					draw_arc(primary_center, primary_r, 0.0, TAU, 16, PAL_SLATE_EDGE, 1.0, false)
					prims += 2

				# Roman numeral etched inside the primary medallion.
				var roman_tint := PAL_IVORY if p_valid else (PAL_TEXT_FRACTURE if p_exists else PAL_IVORY_MUTED)
				_draw_centered_text(font, primary_center, ROMAN_SLOTS[idx], TYPE.CAPTION, roman_tint)
				prims += 1

				# Backup wax satellite medallion.
				if b_valid:
					draw_circle(backup_center, backup_r, PAL_WAX_BACKUP)
					draw_arc(backup_center, backup_r, 0.0, TAU, 16, PAL_WAX_BACKUP_RIM, 1.2, false)
					prims += 2
				elif b_exists:
					draw_circle(backup_center, backup_r, PAL_IRON_DARK)
					draw_line(backup_center + Vector2(-backup_r * 0.7, -backup_r * 0.7), backup_center + Vector2(backup_r * 0.7, backup_r * 0.7), PAL_IRON_FRACTURE, 1.3, false)
					prims += 2
				else:
					draw_arc(backup_center, backup_r, 0.0, TAU, 14, PAL_SLATE_EDGE, 1.0, false)
					prims += 1

			# Visual backup -> primary recovery bridge arc when action == "recover" on selected slot.
			if is_selected and operation == "recover":
				var bridge_tint := PAL_ACOUSTIC if quote_ok else PAL_IRON_BAND
				var mid := (primary_center + backup_center) * 0.5
				var span := maxf(10.0, (backup_center.x - primary_center.x) * 0.5)
				var lift := 7.0 + (pulse * 1.4 if quote_ok else 0.0)
				var arc_pts := PackedVector2Array([
					Vector2(backup_center.x - backup_r * 0.4, backup_center.y - backup_r * 0.7),
					Vector2(mid.x + span * 0.35, mid.y - lift),
					Vector2(mid.x - span * 0.35, mid.y - lift),
					Vector2(primary_center.x + primary_r * 0.75, primary_center.y - primary_r * 0.55),
				])
				draw_polyline(arc_pts, bridge_tint, 1.6, false)
				var tip := arc_pts[3]
				var arrow_pts := PackedVector2Array([
					tip + Vector2(5.5, -2.5),
					tip,
					tip + Vector2(4.0, 4.5),
				])
				draw_polyline(arrow_pts, bridge_tint, 1.5, false)
				prims += 2
			elif is_selected:
				# Crisp selection underline bracket inside the locket.
				var bar_tint := PAL_GOLD if quote_ok else PAL_BRONZE_DIM
				draw_line(Vector2(card_x + 12.0, card_y + card_h - 3.0), Vector2(card_x + card_w - 12.0, card_y + card_h - 3.0), bar_tint, 1.6, false)
				prims += 1

		last_primitive_count = prims


class BellRoadNetworkBanner extends _ReliquaryBanner:
	const PULSE_SPEED := 2.6
	var source_region: String = ""
	var target_region: String = ""
	var station_regions: Array[String] = []
	var known_regions: Array[String] = []
	var route_path: Array[String] = []
	var route_ok: bool = false
	var has_stations: bool = false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(360, 50)

	func sync_network(next_source: String, next_target: String, next_stations: Array, next_known: Array, next_path: Array, next_ok: bool) -> void:
		source_region = next_source
		target_region = next_target
		station_regions.clear()
		for entry in next_stations:
			var region := String(entry)
			if not region.is_empty() and not station_regions.has(region):
				station_regions.append(region)
		known_regions.clear()
		for entry in next_known:
			var region := String(entry)
			if not region.is_empty() and not known_regions.has(region):
				known_regions.append(region)
		route_path.clear()
		for entry in next_path:
			var region := String(entry)
			if not region.is_empty():
				route_path.append(region)
		route_ok = next_ok and not route_path.is_empty()
		has_stations = not station_regions.is_empty()
		queue_redraw()

	func _process(delta: float) -> void:
		_step_motion(delta, route_ok, PULSE_SPEED)

	func _node_position(index: int) -> Vector2:
		var margin_x := clampf(size.x * 0.085, 28.0, 56.0)
		var span_x := maxf(60.0, size.x - margin_x * 2.0)
		var t := float(index) / 5.0
		var x := margin_x + span_x * t
		var arch_lift := sin(t * PI) * 5.5
		var base_y := size.y * 0.62
		return Vector2(x, base_y - arch_lift)

	func _draw() -> void:
		var prims := 0
		if size.x < 64.0 or size.y < 24.0:
			last_primitive_count = 0
			used_hand_drawn_art = false
			return
		var font := _resolve_font()
		var pulse := 0.5 + 0.5 * sin(pulse_phase) if MOTION.enabled else 0.5
		var art: Variant = _load_desk_art()
		var arch_sheet: Texture2D = art.save_bellroad_sheet() as Texture2D if art != null else null
		used_hand_drawn_art = arch_sheet != null
		# Dark slate compass chamber and hammered bronze frame.
		draw_rect(Rect2(Vector2.ZERO, size), PAL_BACKPLATE, true)
		draw_rect(Rect2(Vector2(0.5, 0.5), size - Vector2.ONE), PAL_BRONZE_DIM, false, 1.0, false)
		prims += 2
		if arch_sheet != null:
			var arch_src: Rect2 = art.SAVE_BELLROAD_RECTS["arch"] as Rect2
			var arch_h := maxf(20.0, size.y - 4.0)
			var arch_w := minf(size.x - 28.0, clampf(arch_h * 4.4, 150.0, 260.0))
			var arch_rect := Rect2((size.x - arch_w) * 0.5, 2.0, arch_w, arch_h)
			prims += int(art.draw_slice_direct(self, arch_sheet, arch_src, arch_rect, PAL_ART_ARCH))

		# Compute the 6 Bell-Road sanctuary node positions along the forged arch.
		var nodes := PackedVector2Array()
		for idx in range(6):
			nodes.append(_node_position(idx))
		# Base Bell-Road spine rail.
		draw_polyline(nodes, PAL_BRONZE_HAIRLINE, 1.5, false)
		prims += 1

		# Compass end-cap bronze diamonds.
		draw_colored_polygon(_diamond_points(Vector2(12.0, size.y * 0.5), 3.2), PAL_BRONZE_DIM)
		draw_colored_polygon(_diamond_points(Vector2(size.x - 12.0, size.y * 0.5), 3.2), PAL_BRONZE_DIM)
		prims += 2

		var src_idx := REGION_ORDER.find(source_region)
		var dst_idx := REGION_ORDER.find(target_region)

		# Active auric acoustic bridge OR muted iron lock bar between source and target.
		if src_idx >= 0 and dst_idx >= 0 and src_idx != dst_idx:
			var a := nodes[src_idx]
			var b := nodes[dst_idx]
			if route_ok:
				var wave_pts := PackedVector2Array()
				var halo_pts := PackedVector2Array()
				var steps := 12
				var arc_height := clampf(absf(b.x - a.x) * 0.08 + 8.0, 10.0, 17.0)
				for step in range(steps + 1):
					var u := float(step) / float(steps)
					var base := a.lerp(b, u)
					var lift := sin(u * PI) * arc_height
					var ripple := sin(u * PI * 3.0 - pulse_phase) * 1.4 if MOTION.enabled else 0.0
					wave_pts.append(Vector2(base.x, base.y - lift + ripple))
					halo_pts.append(Vector2(base.x, base.y - lift * 0.72 - ripple * 0.6))
				draw_polyline(halo_pts, PAL_ACOUSTIC_SOFT, 1.2, false)
				draw_polyline(wave_pts, PAL_ACOUSTIC, 1.8, false)
				var bead_u := fmod(pulse_phase / TAU, 1.0) if MOTION.enabled else 0.5
				var bead_pos := a.lerp(b, bead_u)
				bead_pos.y -= sin(bead_u * PI) * arc_height
				draw_circle(bead_pos, 2.8, PAL_COMPLETE_GLINT)
				prims += 3
			else:
				var mid := (a + b) * 0.5
				draw_line(a, b, PAL_IRON_BAND, 2.0, false)
				draw_colored_polygon(_diamond_points(mid, 5.2), PAL_IRON_DARK)
				draw_line(mid + Vector2(-4.0, -4.0), mid + Vector2(4.0, 4.0), PAL_IRON_FRACTURE, 1.6, false)
				prims += 3
		elif not has_stations:
			# Quiet central iron clasp indicating no seated shrine stations yet.
			var center := Vector2(size.x * 0.5, size.y * 0.34)
			draw_colored_polygon(_diamond_points(center, 4.2), PAL_SLATE_EDGE)
			prims += 1

		# Six Bell-Road chapter nodes (I..VI).
		for idx in range(6):
			var region_id := REGION_ORDER[idx]
			var pos := nodes[idx]
			var is_source := region_id == source_region
			var is_target := region_id == target_region
			var on_path := route_ok and route_path.has(region_id)
			var is_station := station_regions.has(region_id)
			var is_known := known_regions.has(region_id)
			var radius := 10.5 if (is_source or is_target) else 8.8

			var core_tint := PAL_SLATE_EMPTY
			var rim_tint := PAL_SLATE_EDGE
			var text_tint := PAL_IVORY_MUTED
			if is_source:
				core_tint = PAL_WAX_RED
				rim_tint = PAL_GOLD
				text_tint = PAL_IVORY
			elif is_target:
				core_tint = PAL_PARCHMENT_ACTIVE if route_ok else PAL_IRON_DARK
				rim_tint = PAL_ACOUSTIC if route_ok else PAL_IRON_FRACTURE
				text_tint = PAL_TEXT_GOLD if route_ok else PAL_TEXT_FRACTURE
			elif on_path:
				core_tint = PAL_PARCHMENT_SELECTED
				rim_tint = PAL_GOLD
				text_tint = PAL_IVORY
			elif is_station:
				core_tint = PAL_PARCHMENT
				rim_tint = PAL_BRONZE
				text_tint = PAL_IVORY
			elif is_known:
				core_tint = PAL_PARCHMENT
				rim_tint = PAL_BRONZE_DIM
				text_tint = PAL_IVORY_MUTED

			draw_circle(pos, radius, core_tint)
			draw_arc(pos, radius, 0.0, TAU, 16, rim_tint, 1.5 if (is_source or is_target) else 1.1, false)
			prims += 2
			if is_source or (is_target and route_ok):
				var crown_r := radius + 2.5 + (pulse * 0.6 if route_ok else 0.0)
				draw_arc(pos, crown_r, PI, TAU, 10, PAL_GOLD if is_source else PAL_ACOUSTIC_SOFT, 1.1, false)
				prims += 1
			_draw_centered_text(font, pos, ROMAN_REGIONS[idx], TYPE.BREADCRUMB, text_tint)
			prims += 1

		last_primitive_count = prims


class AchievementTallyBanner extends _ReliquaryBanner:
	const PULSE_SPEED := 2.0
	const MAX_SEGMENTS := 12
	var earned_count: int = 0
	var total_count: int = 0
	var ratio: float = 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(280, 46)

	func sync_tally(earned: int, total: int) -> void:
		total_count = maxi(0, total)
		earned_count = clampi(earned, 0, total_count) if total_count > 0 else 0
		ratio = float(earned_count) / float(total_count) if total_count > 0 else 0.0
		queue_redraw()

	func sync_from_list(list: ItemList) -> void:
		if not is_instance_valid(list):
			sync_tally(0, 0)
			return
		var total := list.item_count
		var earned := 0
		for index in range(total):
			if String(list.get_item_text(index)).begins_with("● "):
				earned += 1
		sync_tally(earned, total)

	func _process(delta: float) -> void:
		_step_motion(delta, earned_count > 0, PULSE_SPEED)

	func _draw() -> void:
		var prims := 0
		if size.x < 80.0 or size.y < 24.0:
			last_primitive_count = 0
			used_hand_drawn_art = false
			return
		var font := _resolve_font()
		var complete := total_count > 0 and earned_count >= total_count
		var pulse := 0.5 + 0.5 * sin(pulse_phase) if MOTION.enabled else 0.5
		var art: Variant = _load_desk_art()
		var ach_sheet: Texture2D = art.achievement_sheet() as Texture2D if art != null else null
		used_hand_drawn_art = ach_sheet != null

		# Forged slate plaque and antique bronze frame.
		draw_rect(Rect2(Vector2.ZERO, size), PAL_BACKPLATE, true)
		draw_rect(Rect2(Vector2(0.5, 0.5), size - Vector2.ONE), PAL_GOLD if complete else PAL_BRONZE_DIM, false, 1.2 if complete else 1.0, false)
		prims += 2

		# Left gilded pilgrimage wax-seal tally crest.
		var crest_center := Vector2(24.0, size.y * 0.5)
		var crest_r := minf(14.0, size.y * 0.34)
		if ach_sheet != null:
			var banner_src: Rect2 = art.ACHIEVEMENT_RECTS["banner"] as Rect2
			prims += int(art.draw_three_patch_h(self, ach_sheet, banner_src, Rect2(2.0, 2.0, size.x - 4.0, size.y - 4.0), 113.0, 68.0, 48.0, 32.0, PAL_ART_BANNER))
			var seal_key := "earned" if earned_count > 0 else "locked"
			var seal_src: Rect2 = art.ACHIEVEMENT_RECTS[seal_key] as Rect2
			var seal_d := minf(36.0, size.y - 6.0)
			var seal_box := Rect2(crest_center - Vector2(seal_d * 0.5, seal_d * 0.5), Vector2(seal_d, seal_d))
			prims += int(art.draw_slice_fit(self, ach_sheet, seal_src, seal_box, PAL_ART_WHITE if earned_count > 0 else PAL_ART_DIM))
			if complete:
				draw_arc(crest_center, crest_r + 1.5 + pulse * 0.6, 0.0, TAU, 18, PAL_COMPLETE_GLINT, 1.3, false)
				prims += 1
		else:
			var wax_fill := PAL_WAX_RED if earned_count > 0 else PAL_SLATE_EMPTY
			var crest_rim := PAL_COMPLETE_GLINT if complete else (PAL_GOLD if earned_count > 0 else PAL_SLATE_EDGE)
			draw_circle(crest_center, crest_r, wax_fill)
			draw_arc(crest_center, crest_r, 0.0, TAU, 20, crest_rim, 1.5 if complete else 1.2, false)
			prims += 2
			var inner_r := 3.8 + (pulse * 0.6 if complete else 0.0)
			draw_colored_polygon(_diamond_points(crest_center, inner_r), PAL_COMPLETE_GLINT if complete else (PAL_GOLD if earned_count > 0 else PAL_SLATE_EDGE))
			prims += 1

		# Numeric tally "earned/total" next to the wax crest and percentage at right.
		var ratio_text := "%d/%d" % [earned_count, total_count]
		var pct_text := "%d%%" % int(round(ratio * 100.0))
		var num_tint := PAL_TEXT_GOLD if complete else (PAL_IVORY if earned_count > 0 else PAL_IVORY_MUTED)
		_draw_centered_text(font, Vector2(66.0, size.y * 0.5), ratio_text, TYPE.CONTROL, num_tint)
		_draw_centered_text(font, Vector2(size.x - 28.0, size.y * 0.5), pct_text, TYPE.CAPTION, num_tint)
		prims += 2

		# Segmented gilded progress filigree bar spanning between the two numeric readouts.
		var bar_left := 96.0
		var bar_right := maxf(bar_left + 48.0, size.x - 54.0)
		var bar_w := bar_right - bar_left
		var bar_h := 12.0
		var bar_y := size.y * 0.5 - bar_h * 0.5 + 3.0

		# Filigree header hairline and center diamond finial above the bar.
		var rule_y := bar_y - 6.0
		var bar_mid := (bar_left + bar_right) * 0.5
		draw_line(Vector2(bar_left, rule_y), Vector2(bar_right, rule_y), PAL_GOLD_SOFT if earned_count > 0 else PAL_BRONZE_HAIRLINE, 1.0, false)
		draw_colored_polygon(_diamond_points(Vector2(bar_mid, rule_y), 2.8), PAL_COMPLETE_GLINT if complete else (PAL_GOLD if earned_count > 0 else PAL_BRONZE_DIM))
		prims += 2

		# Progress track recess and bronze rim.
		var track_rect := Rect2(bar_left, bar_y, bar_w, bar_h)
		draw_rect(track_rect, PAL_PARCHMENT, true)
		draw_rect(track_rect, PAL_GOLD if complete else PAL_BRONZE, false, 1.0, false)
		prims += 2

		# Segmented cells (capped to MAX_SEGMENTS so total primitives always stay < 60).
		var seg_count := clampi(total_count if total_count > 0 else 1, 1, MAX_SEGMENTS)
		var lit_segments := earned_count if total_count <= MAX_SEGMENTS else int(floor(ratio * float(seg_count) + 0.0001))
		if complete:
			lit_segments = seg_count
		var seg_gap := 2.0
		var inner_x := bar_left + 2.0
		var inner_w := maxf(8.0, bar_w - 4.0)
		var seg_w := maxf(2.0, (inner_w - seg_gap * float(seg_count - 1)) / float(seg_count))
		for idx in range(seg_count):
			var sx := inner_x + float(idx) * (seg_w + seg_gap)
			var seg_rect := Rect2(sx, bar_y + 2.0, seg_w, bar_h - 4.0)
			if idx < lit_segments:
				draw_rect(seg_rect, PAL_GOLD if complete else PAL_CRIMSON, true)
				draw_line(Vector2(sx, bar_y + 2.5), Vector2(sx + seg_w, bar_y + 2.5), PAL_COMPLETE_GLINT if complete else PAL_GOLD, 1.2, false)
				prims += 2
			else:
				draw_rect(seg_rect, PAL_SLATE_EMPTY, true)
				prims += 1

		last_primitive_count = prims
