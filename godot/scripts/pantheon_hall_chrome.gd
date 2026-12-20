extends RefCounted
## R13-1: Hall of Statues 3-Tier Altars & Pantheon Binding/Intermission Theater.
## Reusable procedural gothic/Godhome controls built strictly without particles
## or antialiased line/arc batches (GLES3-safe, < 70 draw calls per control).

const TYPE := preload("res://scripts/ui_type_scale.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const ARENA := preload("res://scripts/sparring_arena.gd")
const UI_LANGUAGE := preload("res://scripts/ui_language.gd")
const RITUAL_ART_PATH := "res://scripts/ui_pantheon_ritual_art.gd"

static var _ritual_art_present := -1


class PantheonRitualArtRef extends RefCounted:
	static var _present := -1

	static func art() -> Variant:
		if _present == -1:
			_present = 1 if ResourceLoader.exists(RITUAL_ART_PATH) else 0
		if _present == 0:
			return null
		return load(RITUAL_ART_PATH)


static func _ritual_art() -> Variant:
	if _ritual_art_present == -1:
		_ritual_art_present = 1 if ResourceLoader.exists(RITUAL_ART_PATH) else 0
	if _ritual_art_present == 0:
		return null
	return load(RITUAL_ART_PATH)

const ANIM_FRAME_SECONDS := 1.0 / 30.0
const BINDING_IDS: Array[String] = ["needle", "shell", "silk", "craft"]
const BINDING_LABELS := {
	"needle": "针锋",
	"shell": "甲壳",
	"silk": "绯线",
	"craft": "器物",
}
const BINDING_FLAGS := {
	"needle": "pantheon_binding_needle",
	"shell": "pantheon_binding_shell",
	"silk": "pantheon_binding_silk",
	"craft": "pantheon_binding_craft",
}
const PANTHEON_CLEAR_FLAG := "pantheon_clear"
const PANTHEON_ALL_BINDINGS_FLAG := "pantheon_all_bindings"
const TIER_ORDER: Array[String] = ["attuned", "ascended", "radiant"]
const TIER_LABELS := {
	"attuned": "标准",
	"ascended": "进阶",
	"radiant": "无瑕",
}

# Top-level named palette constants (required by tools/test_ui_text_colors.py).
const PAL_ALTAR_BG := Color("111016")
const PAL_ALTAR_INNER := Color("191620")
const PAL_ALTAR_RECESS := Color("0d0c11")
const PAL_BANNER_BG := Color(0.07, 0.06, 0.09, 0.80)
const PAL_STONE_DARK := Color("26232c")
const PAL_STONE_MID := Color("3b3642")
const PAL_STONE_LIGHT := Color("595262")
const PAL_BRONZE_DARK := Color("4c3926")
const PAL_BRONZE := Color("a27c4e")
const PAL_BRONZE_BRIGHT := Color("d2a66e")
const PAL_SILVER_DARK := Color("4b5463")
const PAL_SILVER := Color("b8c5d6")
const PAL_SILVER_BRIGHT := Color("e8f0fa")
const PAL_GOLD_DARK := Color("735828")
const PAL_GOLD := Color("e8c872")
const PAL_GOLD_BRIGHT := Color("fff1bd")
const PAL_GOLD_HALO := Color(0.91, 0.78, 0.45, 0.14)
const PAL_CANDLE_HALO := Color(0.95, 0.78, 0.42, 0.20)
const PAL_CANDLE_CORE := Color(1.0, 0.91, 0.68, 0.26)
const PAL_MOTE_GOLD := Color(0.96, 0.85, 0.54, 0.70)
const PAL_IRON_DARK := Color("1c2028")
const PAL_IRON := Color("525c6a")
const PAL_IRON_EDGE := Color("7d8999")
const PAL_BIND_GLOW := Color(0.92, 0.46, 0.28, 0.30)
const PAL_BIND_FLAME := Color("e67f48")
const PAL_BIND_CORE := Color("ffd49c")
const PAL_CRIMSON := Color("c85450")
const PAL_TEXT_IVORY := Color("e8d7b8")
const PAL_TEXT_GOLD := Color("e8c872")
const PAL_TEXT_RADIANT := Color("fff1bd")
const PAL_TEXT_SILVER := Color("d6e2f0")
const PAL_TEXT_BRONZE := Color("cea16a")
const PAL_TEXT_MUTED := Color("8c847a")
const PAL_TEXT_ACTIVE := Color("f5b971")

const THEME_ACCENTS := {
	"moss": Color("88b37a"),
	"copper": Color("cf8d59"),
	"salt": Color("cdd7e6"),
	"fiber": Color("c7748b"),
	"obsidian": Color("c46854"),
	"crown": Color("e8c872"),
	"bronze": Color("a27c4e"),
}

const SANCTUARY_MOTE_SEEDS: Array[Vector4] = [
	Vector4(-0.34, 0.18, 0.42, 2.2),
	Vector4(-0.24, 0.62, 0.55, 1.8),
	Vector4(-0.14, 0.34, 0.38, 2.5),
	Vector4(-0.05, 0.76, 0.48, 2.0),
	Vector4(0.07, 0.25, 0.52, 2.4),
	Vector4(0.16, 0.68, 0.40, 1.9),
	Vector4(0.26, 0.38, 0.46, 2.3),
	Vector4(0.35, 0.72, 0.36, 2.1),
]


static func format_stopwatch(seconds: float) -> String:
	if not is_finite(seconds) or seconds < 0.0:
		return "--:--.-"
	var tenths := int(floor(seconds * 10.0))
	return "%d:%02d.%d" % [tenths / 600, (tenths / 10) % 60, tenths % 10]


static func infer_theme_from_region(region_id: String) -> String:
	var low := region_id.to_lower()
	if low.contains("ch01") or low.contains("moss"):
		return "moss"
	if low.contains("ch02") or low.contains("rain") or low.contains("foundry"):
		return "copper"
	if low.contains("ch03") or low.contains("salt"):
		return "salt"
	if low.contains("ch04") or low.contains("greenhouse") or low.contains("broken_string"):
		return "fiber"
	if low.contains("ch05") or low.contains("obsidian"):
		return "obsidian"
	if low.contains("ch06") or low.contains("crown"):
		return "crown"
	return "bronze"


static func normalize_binding_list(raw: Variant) -> Array[String]:
	var clean: Array[String] = []
	if raw is Array:
		for item in raw:
			var bid := String(item).strip_edges().to_lower()
			if BINDING_IDS.has(bid) and not clean.has(bid):
				clean.append(bid)
	elif raw is Dictionary:
		for bid in BINDING_IDS:
			if bool(raw.get(bid, false)) and not clean.has(bid):
				clean.append(bid)
	return clean


static func _diamond_points(center: Vector2, rx: float, ry: float) -> PackedVector2Array:
	return PackedVector2Array([
		center + Vector2(0.0, -ry),
		center + Vector2(rx, 0.0),
		center + Vector2(0.0, ry),
		center + Vector2(-rx, 0.0),
	])


class StatueAltarShowcase extends Control:
	var has_selection := false
	var bout_id := ""
	var bout_title := ""
	var is_boss := false
	var arena_theme := "bronze"
	var selected_tier := "attuned"
	var wave_count := 0
	var tier_seals: Dictionary = {"attuned": false, "ascended": false, "radiant": false}
	var seals_earned_count := 0
	var best_seconds := -1.0
	var best_tier := ""
	var clear_count := 0
	var motion_phase := 0.0
	var _redraw_clock := 0.0
	var _motion_redraws := 0
	var last_draw_primitives := 0
	var last_used_hand_drawn := false

	func _init() -> void:
		name = "StatueAltarShowcase"

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		if custom_minimum_size == Vector2.ZERO:
			custom_minimum_size = Vector2(880, 114)
		resized.connect(queue_redraw)
		queue_redraw()

	func configure(row: Dictionary, flags: Dictionary, tier: String, history_records: Array) -> void:
		has_selection = not row.is_empty()
		bout_id = String(row.get("id", ""))
		bout_title = String(row.get("title", ""))
		is_boss = bool(row.get("boss", false))
		var raw_theme := String(row.get("arena_theme", ""))
		arena_theme = raw_theme if THEME_ACCENTS.has(raw_theme) else _infer_theme(String(row.get("region", "")))
		selected_tier = ARENA.normalize_tier(tier, is_boss)
		var waves_val: Variant = row.get("waves", [])
		wave_count = (waves_val as Array).size() if waves_val is Array else 0
		seals_earned_count = 0
		for t in TIER_ORDER:
			var earned := is_boss and has_selection and bool(flags.get(ARENA.statue_seal_flag(bout_id, t), false))
			tier_seals[t] = earned
			if earned:
				seals_earned_count += 1
		best_seconds = -1.0
		best_tier = ""
		clear_count = 0
		if has_selection:
			for rec in history_records:
				if not (rec is Dictionary) or not bool(rec.get("complete", false)):
					continue
				var rec_bout := String(rec.get("bout", ""))
				var rec_title := String(rec.get("title", ""))
				var matched := (not rec_bout.is_empty() and rec_bout == bout_id) or (rec_bout.is_empty() and not bout_title.is_empty() and rec_title == bout_title)
				if not matched:
					continue
				var sec_val: Variant = rec.get("seconds", -1.0)
				if not (typeof(sec_val) in [TYPE_INT, TYPE_FLOAT]):
					continue
				var sec := float(sec_val)
				if not is_finite(sec) or sec < 0.0:
					continue
				clear_count += 1
				if best_seconds < 0.0 or sec < best_seconds:
					best_seconds = sec
					best_tier = String(rec.get("tier", rec.get("statue_tier", "")))
		queue_redraw()

	func _has_active_motion() -> bool:
		return has_selection and is_boss and (selected_tier == "radiant" or bool(tier_seals.get("radiant", false)))

	func _process(delta: float) -> void:
		if not MOTION.enabled or not is_visible_in_tree() or not _has_active_motion():
			_redraw_clock = 0.0
			return
		var step := minf(maxf(delta, 0.0), 0.1)
		if step <= 0.0:
			return
		motion_phase += step
		_redraw_clock += step
		if _redraw_clock >= ANIM_FRAME_SECONDS:
			_redraw_clock = fmod(_redraw_clock, ANIM_FRAME_SECONDS)
			_motion_redraws += 1
			queue_redraw()

	func _draw() -> void:
		last_draw_primitives = 0
		last_used_hand_drawn = false
		if size.x < 32.0 or size.y < 32.0:
			return
		var art: Variant = PantheonRitualArtRef.art()
		var statue_sheet: Texture2D = art.boss_statues_sheet() as Texture2D if art != null else null
		var medal_sheet: Texture2D = art.trial_medals_bindings_sheet() as Texture2D if art != null else null
		var pulse := 0.5 + 0.5 * sin(motion_phase * 2.6) if (MOTION.enabled and _has_active_motion()) else 0.0
		var accent: Color = THEME_ACCENTS.get(arena_theme, PAL_BRONZE)
		var font: Font = get_theme_default_font()
		if font == null and ResourceLoader.exists("res://assets/fonts/GlobalTypeface.otf"):
			font = load("res://assets/fonts/GlobalTypeface.otf") as Font

		# 1) Altar obsidian slab & gilded double gothic border (4 primitives).
		draw_rect(Rect2(Vector2.ZERO, size), PAL_ALTAR_BG)
		draw_rect(Rect2(Vector2(5.0, 5.0), size - Vector2(10.0, 10.0)), PAL_ALTAR_INNER)
		draw_rect(Rect2(Vector2(1.0, 1.0), size - Vector2(2.0, 2.0)), PAL_BRONZE, false, 1.5, false)
		draw_rect(Rect2(Vector2(5.0, 5.0), size - Vector2(10.0, 10.0)), PAL_BRONZE_DARK, false, 1.0, false)
		last_draw_primitives += 4

		var ped_w := clampf(size.x * 0.21, 136.0, 196.0)
		var watch_w := clampf(size.x * 0.22, 148.0, 206.0)
		var mid_x0 := ped_w + 10.0
		var mid_x1 := maxf(mid_x0 + 180.0, size.x - watch_w - 8.0)
		var ped_cx := ped_w * 0.5 + 4.0
		var ped_base_y := size.y - 12.0

		# Sanctuary alcove glow behind statue pedestal.
		var halo_col := Color(PAL_GOLD.r, PAL_GOLD.g, PAL_GOLD.b, 0.16 + 0.06 * pulse) if (is_boss and (selected_tier == "radiant" or bool(tier_seals.get("radiant", false)))) else Color(accent.r, accent.g, accent.b, 0.13)
		draw_circle(Vector2(ped_cx, size.y * 0.44), minf(size.y * 0.39, 44.0), halo_col)
		# Gothic arch framing the pedestal alcove.
		var arch_left := 16.0
		var arch_right := ped_w - 8.0
		draw_polyline(PackedVector2Array([
			Vector2(arch_left, ped_base_y),
			Vector2(arch_left, 28.0),
			Vector2(ped_cx, 11.0),
			Vector2(arch_right, 28.0),
			Vector2(arch_right, ped_base_y),
		]), PAL_BRONZE_DARK, 1.5, false)
		last_draw_primitives += 2

		# 2) Sculpted Boss Statue Altar (C-022 hand-drawn sheet or procedural plinth fallback).
		var drew_boss_art := false
		if has_selection and is_boss and statue_sheet != null and art != null:
			var statue_rect: Rect2 = art.boss_statue_rect(bout_id, arena_theme)
			if statue_rect.size.x > 0.0 and statue_rect.size.y > 0.0:
				var alcove_box := Rect2(arch_left + 4.0, 9.0, maxf(24.0, arch_right - arch_left - 8.0), maxf(24.0, ped_base_y - 7.0))
				var statue_tint := Color(1.0, 0.96, 0.84, 1.0) if bool(tier_seals.get("radiant", false)) else (Color(0.95, 0.98, 1.0, 1.0) if bool(tier_seals.get("ascended", false)) else (Color(0.96, 0.92, 0.86, 1.0) if bool(tier_seals.get("attuned", false)) else Color(0.84, 0.83, 0.86, 0.96)))
				if bool(art.draw_slice_fit(self, statue_sheet, statue_rect, alcove_box, statue_tint, 0.5, 1.0)):
					draw_line(Vector2(ped_cx - 46.0, ped_base_y), Vector2(ped_cx + 46.0, ped_base_y), PAL_GOLD if bool(tier_seals.get("radiant", false)) else PAL_BRONZE_DARK, 1.6, false)
					last_draw_primitives += 2
					drew_boss_art = true
					last_used_hand_drawn = true

		if not drew_boss_art:
			draw_rect(Rect2(ped_cx - 52.0, ped_base_y - 9.0, 104.0, 9.0), PAL_STONE_DARK)
			draw_rect(Rect2(ped_cx - 42.0, ped_base_y - 18.0, 84.0, 10.0), PAL_STONE_MID)
			draw_line(Vector2(ped_cx - 42.0, ped_base_y - 18.0), Vector2(ped_cx + 42.0, ped_base_y - 18.0), PAL_STONE_LIGHT, 1.5, false)
			draw_line(Vector2(ped_cx - 24.0, ped_base_y - 13.0), Vector2(ped_cx + 24.0, ped_base_y - 13.0), PAL_BRONZE_BRIGHT if has_selection else PAL_IRON, 2.0, false)
			last_draw_primitives += 4

			var statue_y := ped_base_y - 18.0
			if not has_selection:
				draw_arc(Vector2(ped_cx, statue_y - 34.0), 18.0, 0.0, TAU, 20, PAL_IRON, 1.5, false)
				draw_line(Vector2(ped_cx - 10.0, statue_y - 34.0), Vector2(ped_cx + 10.0, statue_y - 34.0), PAL_IRON_EDGE, 1.2, false)
				last_draw_primitives += 2
			elif is_boss:
				var body_col := PAL_GOLD_DARK if bool(tier_seals.get("radiant", false)) else (PAL_STONE_LIGHT if bool(tier_seals.get("ascended", false)) else PAL_STONE_MID)
				var trim_col := PAL_GOLD_BRIGHT if selected_tier == "radiant" else (PAL_SILVER_BRIGHT if selected_tier == "ascended" else PAL_BRONZE_BRIGHT)
				draw_colored_polygon(PackedVector2Array([
					Vector2(ped_cx - 24.0, statue_y),
					Vector2(ped_cx - 18.0, statue_y - 32.0),
					Vector2(ped_cx - 9.0, statue_y - 46.0),
					Vector2(ped_cx + 9.0, statue_y - 46.0),
					Vector2(ped_cx + 18.0, statue_y - 32.0),
					Vector2(ped_cx + 24.0, statue_y),
				]), body_col)
				var crown_pts := _boss_crown_polygon(Vector2(ped_cx, statue_y - 46.0), arena_theme)
				draw_colored_polygon(crown_pts, trim_col)
				draw_polyline(PackedVector2Array([
					Vector2(ped_cx - 20.0, statue_y - 14.0),
					Vector2(ped_cx, statue_y - 26.0),
					Vector2(ped_cx + 20.0, statue_y - 14.0),
				]), trim_col, 1.6, false)
				var core_col := PAL_GOLD_BRIGHT if bool(tier_seals.get("radiant", false)) else (PAL_SILVER_BRIGHT if bool(tier_seals.get("ascended", false)) else (PAL_BRONZE_BRIGHT if bool(tier_seals.get("attuned", false)) else accent))
				draw_colored_polygon(_diamond(Vector2(ped_cx, statue_y - 28.0), 5.5, 8.0), core_col)
				last_draw_primitives += 4
			else:
				draw_line(Vector2(ped_cx - 22.0, statue_y - 6.0), Vector2(ped_cx + 22.0, statue_y - 54.0), PAL_IRON_EDGE, 2.2, false)
				draw_line(Vector2(ped_cx + 22.0, statue_y - 6.0), Vector2(ped_cx - 22.0, statue_y - 54.0), PAL_IRON_EDGE, 2.2, false)
				draw_circle(Vector2(ped_cx, statue_y - 30.0), 14.0, PAL_BRONZE_DARK)
				draw_arc(Vector2(ped_cx, statue_y - 30.0), 14.0, 0.0, TAU, 20, PAL_BRONZE_BRIGHT, 1.8, false)
				draw_colored_polygon(_diamond(Vector2(ped_cx, statue_y - 30.0), 5.0, 6.0), accent)
				last_draw_primitives += 5

		# 3) Center Sanctuary Bay: Title header & 3-Tier Godhome Seal Medallions (~22 primitives).
		var bay_w := mid_x1 - mid_x0
		draw_line(Vector2(mid_x0, 32.0), Vector2(mid_x1, 32.0), PAL_BRONZE_DARK, 1.2, false)
		last_draw_primitives += 1
		if font != null:
			var heading := UI_LANGUAGE.text(bout_title) if has_selection else UI_LANGUAGE.text("实战陪练场")
			var sub := (UI_LANGUAGE.text(" 雕像印章：").strip_edges() + " %d/3" % seals_earned_count) if (has_selection and is_boss) else (("%d %s" % [maxi(1, wave_count), UI_LANGUAGE.text("轮")]) if has_selection else UI_LANGUAGE.text("未解锁"))
			draw_string(font, Vector2(mid_x0, 24.0), heading, HORIZONTAL_ALIGNMENT_LEFT, bay_w * 0.56, TYPE.CONTROL, PAL_TEXT_GOLD if is_boss else PAL_TEXT_IVORY)
			draw_string(font, Vector2(mid_x0 + bay_w * 0.54, 24.0), sub, HORIZONTAL_ALIGNMENT_RIGHT, bay_w * 0.46, TYPE.CAPTION, PAL_TEXT_IVORY if has_selection else PAL_TEXT_MUTED)
			last_draw_primitives += 2

		var rail_y := size.y * 0.57
		var slot_step := bay_w / 3.0
		var c0 := Vector2(mid_x0 + slot_step * 0.5, rail_y)
		var c2 := Vector2(mid_x0 + slot_step * 2.5, rail_y)
		draw_line(Vector2(c0.x + 20.0, rail_y), Vector2(c2.x - 20.0, rail_y), PAL_BRONZE_DARK if is_boss else PAL_IRON_DARK, 2.0, false)
		last_draw_primitives += 1

		for idx in TIER_ORDER.size():
			var tier_id := TIER_ORDER[idx]
			var center := Vector2(mid_x0 + slot_step * (float(idx) + 0.5), rail_y)
			var earned := bool(tier_seals.get(tier_id, false))
			var selected := has_selection and is_boss and selected_tier == tier_id
			var r := 16.0
			# Selection halo & top gothic chevron marker.
			if selected:
				var sel_col := PAL_GOLD_BRIGHT if tier_id == "radiant" else (PAL_SILVER_BRIGHT if tier_id == "ascended" else PAL_BRONZE_BRIGHT)
				draw_arc(center, r + 5.0 + pulse * 1.5, 0.0, TAU, 24, sel_col, 1.8, false)
				draw_colored_polygon(PackedVector2Array([
					center + Vector2(-5.0, -r - 10.0),
					center + Vector2(5.0, -r - 10.0),
					center + Vector2(0.0, -r - 5.0),
				]), sel_col)
				last_draw_primitives += 2

			var drew_medal_art := false
			if medal_sheet != null and art != null:
				if tier_id == "radiant" and (earned or selected):
					var ray_len := r + 6.5 + pulse * 2.0
					var ray_col := PAL_GOLD_BRIGHT if earned else PAL_GOLD_DARK
					draw_line(center + Vector2(-ray_len, 0.0), center + Vector2(ray_len, 0.0), ray_col, 1.4, false)
					draw_line(center + Vector2(0.0, -ray_len), center + Vector2(0.0, ray_len), ray_col, 1.4, false)
					last_draw_primitives += 2
				var medal_src: Rect2 = art.trial_medal_rect(tier_id, is_boss and earned)
				var medal_box := Rect2(center.x - 20.0, center.y - 21.0, 40.0, 42.0)
				var medal_tint := Color.WHITE if (is_boss and earned) else (Color(0.95, 0.92, 0.88, 0.95) if selected else (Color(0.76, 0.74, 0.74, 0.84) if is_boss else Color(0.60, 0.60, 0.64, 0.68)))
				if bool(art.draw_slice_fit(self, medal_sheet, medal_src, medal_box, medal_tint, 0.5, 0.5)):
					last_draw_primitives += 1
					drew_medal_art = true
					last_used_hand_drawn = true

			if not drew_medal_art:
				if tier_id == "attuned":
					draw_circle(center, r, PAL_BRONZE if earned else PAL_ALTAR_RECESS)
					draw_arc(center, r, 0.0, TAU, 20, PAL_BRONZE_BRIGHT if (earned or selected) else PAL_BRONZE_DARK, 1.8, false)
					draw_colored_polygon(_diamond(center, 6.0, 8.0), PAL_GOLD if earned else PAL_IRON)
					last_draw_primitives += 3
				elif tier_id == "ascended":
					draw_circle(center, r, PAL_SILVER_DARK if earned else PAL_ALTAR_RECESS)
					draw_arc(center, r, 0.0, TAU, 22, PAL_SILVER_BRIGHT if (earned or selected) else PAL_SILVER_DARK, 1.8, false)
					draw_arc(center, r - 4.5, 0.0, TAU, 18, PAL_SILVER if earned else PAL_IRON, 1.2, false)
					draw_colored_polygon(_diamond(center, 5.5, 9.0), PAL_SILVER_BRIGHT if earned else PAL_IRON)
					last_draw_primitives += 4
				else:
					if earned or selected:
						var ray_len := r + 6.5 + pulse * 2.0
						var ray_col := PAL_GOLD_BRIGHT if earned else PAL_GOLD_DARK
						draw_line(center + Vector2(-ray_len, 0.0), center + Vector2(ray_len, 0.0), ray_col, 1.4, false)
						draw_line(center + Vector2(0.0, -ray_len), center + Vector2(0.0, ray_len), ray_col, 1.4, false)
						var diag := ray_len * 0.68
						draw_line(center + Vector2(-diag, -diag), center + Vector2(diag, diag), ray_col, 1.2, false)
						draw_line(center + Vector2(-diag, diag), center + Vector2(diag, -diag), ray_col, 1.2, false)
						last_draw_primitives += 4
					draw_circle(center, r, PAL_GOLD if earned else PAL_ALTAR_RECESS)
					draw_arc(center, r, 0.0, TAU, 22, PAL_GOLD_BRIGHT if (earned or selected) else PAL_GOLD_DARK, 2.0, false)
					draw_colored_polygon(PackedVector2Array([
						center + Vector2(-8.0, 5.0),
						center + Vector2(-9.0, -4.0),
						center + Vector2(-3.0, 0.0),
						center + Vector2(0.0, -9.0),
						center + Vector2(3.0, 0.0),
						center + Vector2(9.0, -4.0),
						center + Vector2(8.0, 5.0),
					]), PAL_GOLD_BRIGHT if earned else PAL_GOLD_DARK)
					last_draw_primitives += 3

			if font != null:
				var tier_text := UI_LANGUAGE.text(String(TIER_LABELS[tier_id]))
				var label_x := center.x - slot_step * 0.45
				var label_w := slot_step * 0.90
				if not is_boss:
					draw_string(font, Vector2(label_x, size.y - 12.0), tier_text, HORIZONTAL_ALIGNMENT_CENTER, label_w, TYPE.CAPTION, PAL_TEXT_MUTED)
				elif tier_id == "radiant":
					draw_string(font, Vector2(label_x, size.y - 12.0), tier_text, HORIZONTAL_ALIGNMENT_CENTER, label_w, TYPE.CAPTION, PAL_TEXT_RADIANT if (earned or selected) else PAL_TEXT_MUTED)
				elif tier_id == "ascended":
					draw_string(font, Vector2(label_x, size.y - 12.0), tier_text, HORIZONTAL_ALIGNMENT_CENTER, label_w, TYPE.CAPTION, PAL_TEXT_SILVER if (earned or selected) else PAL_TEXT_MUTED)
				else:
					draw_string(font, Vector2(label_x, size.y - 12.0), tier_text, HORIZONTAL_ALIGNMENT_CENTER, label_w, TYPE.CAPTION, PAL_TEXT_BRONZE if (earned or selected) else PAL_TEXT_MUTED)
				last_draw_primitives += 1

		# 4) Right Bay: Engraved Stopwatch Best-Time Crest (~10 primitives).
		var div_x := mid_x1 + 8.0
		draw_line(Vector2(div_x, 14.0), Vector2(div_x, size.y - 14.0), PAL_BRONZE_DARK, 1.2, false)
		var dial_c := Vector2(div_x + 34.0, size.y * 0.52)
		var dial_r := 20.0
		var has_best := best_seconds >= 0.0
		# Stopwatch winding stem & outer bezel.
		draw_rect(Rect2(dial_c.x - 4.0, dial_c.y - dial_r - 6.0, 8.0, 6.0), PAL_GOLD if has_best else PAL_IRON)
		draw_circle(dial_c, dial_r, PAL_ALTAR_RECESS)
		draw_arc(dial_c, dial_r, 0.0, TAU, 22, PAL_GOLD if has_best else PAL_BRONZE_DARK, 1.8, false)
		# Dial 12-6 tick and chronometer hand pointing from best_seconds.
		draw_line(dial_c + Vector2(0.0, -dial_r + 2.0), dial_c + Vector2(0.0, -dial_r + 6.0), PAL_BRONZE_BRIGHT, 1.4, false)
		var hand_ang := -PI * 0.5 + (fmod(best_seconds, 60.0) / 60.0) * TAU if has_best else -PI * 0.5
		draw_line(dial_c, dial_c + Vector2(cos(hand_ang), sin(hand_ang)) * (dial_r - 5.0), PAL_GOLD_BRIGHT if has_best else PAL_IRON_EDGE, 1.8, false)
		draw_circle(dial_c, 2.5, PAL_GOLD if has_best else PAL_IRON)
		last_draw_primitives += 7

		if font != null:
			var text_x := dial_c.x + dial_r + 12.0
			var text_w := maxf(48.0, size.x - text_x - 10.0)
			var time_str := _format_stopwatch(best_seconds)
			var meta_str := ("%s · %d" % [UI_LANGUAGE.text("　最佳 ").strip_edges(), clear_count]) if has_best else UI_LANGUAGE.text("尚无记录")
			draw_string(font, Vector2(text_x, size.y * 0.44), meta_str, HORIZONTAL_ALIGNMENT_LEFT, text_w, TYPE.CAPTION, PAL_TEXT_GOLD if has_best else PAL_TEXT_MUTED)
			draw_string(font, Vector2(text_x, size.y * 0.69), time_str, HORIZONTAL_ALIGNMENT_LEFT, text_w, TYPE.BODY, PAL_TEXT_RADIANT if has_best else PAL_TEXT_MUTED)
			last_draw_primitives += 2

	static func _diamond(center: Vector2, rx: float, ry: float) -> PackedVector2Array:
		return PackedVector2Array([
			center + Vector2(0.0, -ry),
			center + Vector2(rx, 0.0),
			center + Vector2(0.0, ry),
			center + Vector2(-rx, 0.0),
		])

	static func _format_stopwatch(seconds: float) -> String:
		if not is_finite(seconds) or seconds < 0.0:
			return "--:--.-"
		var tenths := int(floor(seconds * 10.0))
		return "%d:%02d.%d" % [tenths / 600, (tenths / 10) % 60, tenths % 10]

	static func _infer_theme(region_id: String) -> String:
		var low := region_id.to_lower()
		if low.contains("ch01") or low.contains("moss"):
			return "moss"
		if low.contains("ch02") or low.contains("rain") or low.contains("foundry"):
			return "copper"
		if low.contains("ch03") or low.contains("salt"):
			return "salt"
		if low.contains("ch04") or low.contains("greenhouse") or low.contains("broken_string"):
			return "fiber"
		if low.contains("ch05") or low.contains("obsidian"):
			return "obsidian"
		if low.contains("ch06") or low.contains("crown"):
			return "crown"
		return "bronze"

	static func _boss_crown_polygon(apex: Vector2, theme_id: String) -> PackedVector2Array:
		match theme_id:
			"moss":
				return PackedVector2Array([
					apex + Vector2(-14.0, 2.0), apex + Vector2(-18.0, -14.0), apex + Vector2(-6.0, -6.0),
					apex + Vector2(0.0, -17.0), apex + Vector2(6.0, -6.0), apex + Vector2(18.0, -14.0), apex + Vector2(14.0, 2.0),
				])
			"copper":
				return PackedVector2Array([
					apex + Vector2(-12.0, 2.0), apex + Vector2(-16.0, -16.0), apex + Vector2(-3.0, -4.0),
					apex + Vector2(3.0, -4.0), apex + Vector2(16.0, -16.0), apex + Vector2(12.0, 2.0),
				])
			"salt":
				return PackedVector2Array([
					apex + Vector2(-15.0, 2.0), apex + Vector2(-11.0, -12.0), apex + Vector2(0.0, -19.0),
					apex + Vector2(11.0, -12.0), apex + Vector2(15.0, 2.0),
				])
			"fiber":
				return PackedVector2Array([
					apex + Vector2(-14.0, 2.0), apex + Vector2(-12.0, -15.0), apex + Vector2(-4.0, -10.0),
					apex + Vector2(0.0, -18.0), apex + Vector2(4.0, -10.0), apex + Vector2(12.0, -15.0), apex + Vector2(14.0, 2.0),
				])
			"obsidian":
				return PackedVector2Array([
					apex + Vector2(-13.0, 2.0), apex + Vector2(-15.0, -9.0), apex + Vector2(0.0, -21.0),
					apex + Vector2(15.0, -9.0), apex + Vector2(13.0, 2.0),
				])
			_:
				return PackedVector2Array([
					apex + Vector2(-16.0, 2.0), apex + Vector2(-18.0, -13.0), apex + Vector2(-8.0, -6.0),
					apex + Vector2(0.0, -20.0), apex + Vector2(8.0, -6.0), apex + Vector2(18.0, -13.0), apex + Vector2(16.0, 2.0),
				])


class PantheonBindingPlaque extends Control:
	var active_bindings: Array[String] = []
	var cleared_bindings: Dictionary = {"needle": false, "shell": false, "silk": false, "craft": false}
	var pantheon_cleared := false
	var all_bindings_cleared := false
	var motion_phase := 0.0
	var _redraw_clock := 0.0
	var _motion_redraws := 0
	var last_draw_primitives := 0
	var last_used_hand_drawn := false

	func _init() -> void:
		name = "PantheonBindingPlaque"

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		if custom_minimum_size == Vector2.ZERO:
			custom_minimum_size = Vector2(500, 108)
		resized.connect(queue_redraw)
		queue_redraw()

	func configure(flags: Dictionary, active: Array = []) -> void:
		pantheon_cleared = bool(flags.get(PANTHEON_CLEAR_FLAG, false))
		all_bindings_cleared = bool(flags.get(PANTHEON_ALL_BINDINGS_FLAG, false))
		for bid in BINDING_IDS:
			var fkey := String(BINDING_FLAGS[bid])
			cleared_bindings[bid] = bool(flags.get(fkey, false))
		active_bindings = _normalize_bindings(active)
		queue_redraw()

	func set_active_bindings(active: Array) -> void:
		active_bindings = _normalize_bindings(active)
		queue_redraw()

	static func _normalize_bindings(raw: Variant) -> Array[String]:
		var clean: Array[String] = []
		if raw is Array:
			for item in raw:
				var bid := String(item).strip_edges().to_lower()
				if BINDING_IDS.has(bid) and not clean.has(bid):
					clean.append(bid)
		elif raw is Dictionary:
			for bid in BINDING_IDS:
				if bool(raw.get(bid, false)) and not clean.has(bid):
					clean.append(bid)
		return clean

	static func _diamond(center: Vector2, rx: float, ry: float) -> PackedVector2Array:
		return PackedVector2Array([
			center + Vector2(0.0, -ry),
			center + Vector2(rx, 0.0),
			center + Vector2(0.0, ry),
			center + Vector2(-rx, 0.0),
		])

	func _has_active_motion() -> bool:
		return not active_bindings.is_empty() or all_bindings_cleared

	func _process(delta: float) -> void:
		if not MOTION.enabled or not is_visible_in_tree() or not _has_active_motion():
			_redraw_clock = 0.0
			return
		var step := minf(maxf(delta, 0.0), 0.1)
		if step <= 0.0:
			return
		motion_phase += step
		_redraw_clock += step
		if _redraw_clock >= ANIM_FRAME_SECONDS:
			_redraw_clock = fmod(_redraw_clock, ANIM_FRAME_SECONDS)
			_motion_redraws += 1
			queue_redraw()

	func _draw() -> void:
		last_draw_primitives = 0
		last_used_hand_drawn = false
		if size.x < 32.0 or size.y < 32.0:
			return
		var art: Variant = PantheonRitualArtRef.art()
		var binding_sheet: Texture2D = art.trial_medals_bindings_sheet() as Texture2D if art != null else null
		var pulse := 0.5 + 0.5 * sin(motion_phase * 2.8) if (MOTION.enabled and _has_active_motion()) else 0.0
		var font: Font = get_theme_default_font()
		if font == null and ResourceLoader.exists("res://assets/fonts/GlobalTypeface.otf"):
			font = load("res://assets/fonts/GlobalTypeface.otf") as Font

		# 1) Forged dark temple plaque & linking chain rail (6 primitives).
		draw_rect(Rect2(Vector2.ZERO, size), PAL_ALTAR_BG)
		draw_rect(Rect2(Vector2(1.0, 1.0), size - Vector2(2.0, 2.0)), PAL_GOLD if all_bindings_cleared else PAL_BRONZE, false, 1.5, false)
		draw_rect(Rect2(Vector2(5.0, 5.0), size - Vector2(10.0, 10.0)), PAL_BRONZE_DARK, false, 1.0, false)
		var row_y := size.y * 0.44
		var rail_col := PAL_BIND_FLAME if active_bindings.size() == BINDING_IDS.size() else (PAL_GOLD if all_bindings_cleared else PAL_IRON)
		draw_line(Vector2(28.0, row_y), Vector2(size.x - 28.0, row_y), rail_col, 2.2, false)
		draw_colored_polygon(_diamond(Vector2(20.0, row_y), 5.0, 5.0), PAL_BRONZE_BRIGHT)
		draw_colored_polygon(_diamond(Vector2(size.x - 20.0, row_y), 5.0, 5.0), PAL_BRONZE_BRIGHT)
		last_draw_primitives += 6

		# 2) 4 Forged Chain-Shackle Sigils arranged symmetrically around central crest:
		# Slots: [0]=needle, [1]=shell, [2]=CENTER CREST, [3]=silk, [4]=craft.
		var span := maxf(240.0, size.x - 64.0)
		var left_x := (size.x - span) * 0.5
		var slot_x: Array[float] = [
			left_x + span * 0.10,
			left_x + span * 0.29,
			left_x + span * 0.50,
			left_x + span * 0.71,
			left_x + span * 0.90,
		]
		var bind_slots := [0, 1, 3, 4]
		for i in BINDING_IDS.size():
			var bid := BINDING_IDS[i]
			var cx: float = slot_x[bind_slots[i]]
			var c := Vector2(cx, row_y)
			var is_active := active_bindings.has(bid)
			var is_cleared := bool(cleared_bindings.get(bid, false))
			var r := 18.0
			if is_active:
				draw_circle(c, r + 5.0 + pulse * 2.0, PAL_BIND_GLOW)
				last_draw_primitives += 1

			var drew_binding_art := false
			if binding_sheet != null and art != null:
				var bind_src: Rect2 = art.oath_binding_rect(bid)
				var bind_box := Rect2(c.x - 21.0, c.y - 22.0, 42.0, 44.0)
				var bind_tint := Color(1.0, 0.94, 0.84, 1.0) if is_active else (Color(0.96, 0.91, 0.78, 0.96) if is_cleared else Color(0.56, 0.55, 0.60, 0.86))
				if bool(art.draw_slice_fit(self, binding_sheet, bind_src, bind_box, bind_tint, 0.5, 0.5)):
					if is_active:
						draw_arc(c, r + 2.0, 0.0, TAU, 20, PAL_BIND_FLAME, 1.8, false)
						last_draw_primitives += 1
					elif is_cleared:
						draw_arc(c, r + 1.5, 0.0, TAU, 20, PAL_GOLD, 1.4, false)
						last_draw_primitives += 1
					last_draw_primitives += 1
					drew_binding_art = true
					last_used_hand_drawn = true

			if not drew_binding_art:
				var fill_col := PAL_BRONZE_DARK if is_active else (PAL_STONE_MID if is_cleared else PAL_IRON_DARK)
				var rim_col := PAL_BIND_FLAME if is_active else (PAL_GOLD if is_cleared else PAL_IRON_EDGE)
				draw_circle(c, r, fill_col)
				draw_arc(c, r, 0.0, TAU, 20, rim_col, 2.0, false)
				var collar_col := PAL_BIND_CORE if is_active else (PAL_GOLD_BRIGHT if is_cleared else PAL_IRON)
				draw_line(c + Vector2(-9.0, -r - 3.0), c + Vector2(9.0, -r - 3.0), collar_col, 2.2, false)
				draw_line(c + Vector2(-9.0, r + 3.0), c + Vector2(9.0, r + 3.0), collar_col, 2.2, false)
				last_draw_primitives += 4

				var sig_col := PAL_BIND_CORE if is_active else (PAL_GOLD if is_cleared else PAL_IRON_EDGE)
				match bid:
					"needle":
						draw_colored_polygon(PackedVector2Array([
							c + Vector2(0.0, -11.0), c + Vector2(3.5, 4.0), c + Vector2(0.0, 11.0), c + Vector2(-3.5, 4.0),
						]), sig_col)
						draw_line(c + Vector2(-8.0, 4.0), c + Vector2(8.0, -4.0), PAL_CRIMSON if is_active else rim_col, 1.6, false)
					"shell":
						draw_colored_polygon(PackedVector2Array([
							c + Vector2(-9.0, -6.0), c + Vector2(0.0, -10.0), c + Vector2(9.0, -6.0),
							c + Vector2(7.0, 6.0), c + Vector2(0.0, 10.0), c + Vector2(-7.0, 6.0),
						]), sig_col)
						draw_line(c + Vector2(0.0, -8.0), c + Vector2(0.0, 8.0), PAL_ALTAR_BG, 1.5, false)
					"silk":
						draw_arc(c + Vector2(0.0, -4.5), 5.5, 0.0, TAU, 14, sig_col, 1.8, false)
						draw_arc(c + Vector2(0.0, 4.5), 5.5, 0.0, TAU, 14, sig_col, 1.8, false)
					_:
						draw_colored_polygon(_diamond(c, 8.5, 8.5), sig_col)
						draw_line(c + Vector2(-9.0, -9.0), c + Vector2(9.0, 9.0), PAL_ALTAR_BG, 1.6, false)
				last_draw_primitives += 2

			# Persistent cleared seal crown pip above shackle.
			if is_cleared:
				draw_colored_polygon(_diamond(c + Vector2(0.0, -r - 8.5), 3.5, 4.0), PAL_GOLD_BRIGHT)
				last_draw_primitives += 1

			if font != null:
				var lbl := UI_LANGUAGE.text(String(BINDING_LABELS[bid]))
				draw_string(font, Vector2(cx - 38.0, size.y - 13.0), lbl, HORIZONTAL_ALIGNMENT_CENTER, 76.0, TYPE.CAPTION, PAL_TEXT_ACTIVE if is_active else (PAL_TEXT_GOLD if is_cleared else PAL_TEXT_MUTED))
				last_draw_primitives += 1

		# 3) Central Auric Pantheon Crest (~6 primitives).
		var mid_c := Vector2(slot_x[2], row_y)
		var all_active := active_bindings.size() == BINDING_IDS.size()
		var crest_r := 23.0
		if all_bindings_cleared or all_active:
			var ray_r := crest_r + 7.5 + pulse * 2.5
			var ray_col := PAL_GOLD_BRIGHT if all_bindings_cleared else PAL_BIND_FLAME
			draw_line(mid_c + Vector2(-ray_r, 0.0), mid_c + Vector2(ray_r, 0.0), ray_col, 1.6, false)
			draw_line(mid_c + Vector2(0.0, -ray_r), mid_c + Vector2(0.0, ray_r), ray_col, 1.6, false)
			last_draw_primitives += 2

		var drew_crest_art := false
		if binding_sheet != null and art != null:
			var crest_key := "gold" if all_bindings_cleared else ("silver" if (pantheon_cleared and all_active) else ("bronze" if pantheon_cleared else "socket"))
			var crest_src: Rect2 = art.trial_medal_rect(crest_key, crest_key != "socket")
			var crest_box := Rect2(mid_c.x - 25.0, mid_c.y - 26.0, 50.0, 52.0)
			var crest_tint := Color.WHITE if all_bindings_cleared else (Color(1.0, 0.92, 0.80, 0.98) if (pantheon_cleared or all_active) else Color(0.76, 0.74, 0.76, 0.88))
			if bool(art.draw_slice_fit(self, binding_sheet, crest_src, crest_box, crest_tint, 0.5, 0.5)):
				if all_active and not all_bindings_cleared:
					draw_arc(mid_c, crest_r + 1.0, 0.0, TAU, 24, PAL_BIND_FLAME, 1.8, false)
					last_draw_primitives += 1
				last_draw_primitives += 1
				drew_crest_art = true
				last_used_hand_drawn = true

		if not drew_crest_art:
			var crest_fill := PAL_GOLD_DARK if all_bindings_cleared else (PAL_BRONZE_DARK if (pantheon_cleared or all_active) else PAL_ALTAR_RECESS)
			var crest_rim := PAL_GOLD_BRIGHT if all_bindings_cleared else (PAL_GOLD if pantheon_cleared else (PAL_BIND_FLAME if all_active else PAL_IRON_EDGE))
			draw_circle(mid_c, crest_r, crest_fill)
			draw_arc(mid_c, crest_r, 0.0, TAU, 24, crest_rim, 2.2, false)
			draw_arc(mid_c, crest_r - 5.0, 0.0, TAU, 20, PAL_GOLD if (all_bindings_cleared or pantheon_cleared) else PAL_IRON, 1.2, false)
			draw_colored_polygon(PackedVector2Array([
				mid_c + Vector2(-5.0, -8.0), mid_c + Vector2(5.0, -8.0),
				mid_c + Vector2(10.0, 7.0), mid_c + Vector2(-10.0, 7.0),
			]), PAL_GOLD_BRIGHT if all_bindings_cleared else (PAL_GOLD if pantheon_cleared else (PAL_BIND_CORE if all_active else PAL_IRON_EDGE)))
			last_draw_primitives += 4

		if font != null:
			var crest_lbl := (UI_LANGUAGE.text("%s 全束缚") % "★") if all_bindings_cleared else ((UI_LANGUAGE.text("%s 全束缚") % "☆") if all_active else (UI_LANGUAGE.text("已完成") if pantheon_cleared else UI_LANGUAGE.text("首领连战")))
			draw_string(font, Vector2(mid_c.x - 52.0, size.y - 13.0), crest_lbl, HORIZONTAL_ALIGNMENT_CENTER, 104.0, TYPE.CAPTION, PAL_TEXT_RADIANT if all_bindings_cleared else (PAL_TEXT_ACTIVE if all_active else (PAL_TEXT_GOLD if pantheon_cleared else PAL_TEXT_MUTED)))
			last_draw_primitives += 1


class MidRushSanctuaryBackdrop extends Control:
	var mode := "sanctuary" # "sanctuary" (MidRushShrineRoom) or "banner" (in-rush stage bar)
	var completed_gates := 3
	var total_gates := 6
	var current_gate := 0
	var is_mid_rest := false
	var active_bindings: Array[String] = []
	var motion_phase := 0.0
	var _redraw_clock := 0.0
	var _motion_redraws := 0
	var last_draw_primitives := 0
	var last_used_hand_drawn := false

	func _init() -> void:
		name = "MidRushSanctuaryBackdrop"

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		resized.connect(queue_redraw)
		queue_redraw()

	func configure_sanctuary(done_gates: int = 3, gate_total: int = 6, bindings: Array = []) -> void:
		mode = "sanctuary"
		total_gates = clampi(gate_total, 2, 6)
		completed_gates = clampi(done_gates, 0, total_gates)
		is_mid_rest = true
		active_bindings = _normalize_bindings(bindings)
		queue_redraw()

	func configure_banner(stage_idx: int, gate_total: int, mid_rest: bool, bindings: Array = []) -> void:
		var next_total := clampi(gate_total, 1, 6)
		var next_gate := clampi(stage_idx, 0, next_total)
		var next_bindings := _normalize_bindings(bindings)
		if mode == "banner" and total_gates == next_total and current_gate == next_gate and completed_gates == next_gate and is_mid_rest == mid_rest and active_bindings == next_bindings:
			return
		mode = "banner"
		total_gates = next_total
		current_gate = next_gate
		completed_gates = next_gate
		is_mid_rest = mid_rest
		active_bindings = next_bindings
		queue_redraw()

	static func _normalize_bindings(raw: Variant) -> Array[String]:
		var clean: Array[String] = []
		if raw is Array:
			for item in raw:
				var bid := String(item).strip_edges().to_lower()
				if BINDING_IDS.has(bid) and not clean.has(bid):
					clean.append(bid)
		elif raw is Dictionary:
			for bid in BINDING_IDS:
				if bool(raw.get(bid, false)) and not clean.has(bid):
					clean.append(bid)
		return clean

	static func _diamond(center: Vector2, rx: float, ry: float) -> PackedVector2Array:
		return PackedVector2Array([
			center + Vector2(0.0, -ry),
			center + Vector2(rx, 0.0),
			center + Vector2(0.0, ry),
			center + Vector2(-rx, 0.0),
		])

	func _process(delta: float) -> void:
		if not MOTION.enabled or not is_visible_in_tree():
			_redraw_clock = 0.0
			return
		var step := minf(maxf(delta, 0.0), 0.1)
		if step <= 0.0:
			return
		motion_phase += step
		_redraw_clock += step
		if _redraw_clock >= ANIM_FRAME_SECONDS:
			_redraw_clock = fmod(_redraw_clock, ANIM_FRAME_SECONDS)
			_motion_redraws += 1
			queue_redraw()

	func _draw() -> void:
		last_draw_primitives = 0
		last_used_hand_drawn = false
		if size.x < 32.0 or size.y < 24.0:
			return
		if mode == "banner":
			_draw_banner()
		else:
			_draw_sanctuary()

	func _draw_sanctuary() -> void:
		var art: Variant = PantheonRitualArtRef.art()
		var arch_sheet: Texture2D = art.sanctuary_arena_arch_sheet() as Texture2D if art != null else null
		var binding_sheet: Texture2D = art.trial_medals_bindings_sheet() as Texture2D if art != null else null
		var anim := motion_phase if MOTION.enabled else 0.0
		var breath := sin(anim * 1.9)
		var sway := sin(anim * 1.35) * 3.2
		var cx := size.x * 0.5
		var cy := size.y * 0.5
		var arch_hw := clampf(size.x * 0.21, 185.0, 268.0)
		var top_y := maxf(28.0, cy - 238.0)
		var beam_y := cy - 166.0
		var bell_y := cy - 118.0
		var floor_y := minf(size.y - 38.0, cy + 196.0)
		var chain_y := minf(size.y - 68.0, cy + 136.0)

		# 1) Warm layered candlelight sanctuary halo behind bell (3 primitives).
		draw_circle(Vector2(cx, bell_y), 118.0 + breath * 5.0, PAL_GOLD_HALO)
		draw_circle(Vector2(cx, bell_y), 74.0 + breath * 3.0, PAL_CANDLE_HALO)
		draw_circle(Vector2(cx, bell_y + 8.0), 36.0 + breath * 2.0, PAL_CANDLE_CORE)
		last_draw_primitives += 3

		# 2) Hand-drawn C-024 Gothic Sanctuary Arch (or procedural gothic arch + bell fallback).
		var drew_arch_art := false
		if arch_sheet != null and art != null:
			var sanc_src: Rect2 = art.SANCTUARY_ARENA_RECTS["sanctuary"]
			var arch_box := Rect2(cx - arch_hw - 36.0, top_y - 24.0, (arch_hw + 36.0) * 2.0, maxf(180.0, floor_y - top_y + 34.0))
			if bool(art.draw_slice_fit(self, arch_sheet, sanc_src, arch_box, Color(1.0, 0.97, 0.92, 0.96), 0.5, 1.0)):
				var scrim_w := minf(arch_hw * 1.62, 430.0)
				draw_rect(Rect2(cx - scrim_w * 0.5, cy - 72.0, scrim_w, 148.0), Color(0.05, 0.04, 0.07, 0.62))
				draw_line(Vector2(cx - scrim_w * 0.45, cy - 72.0), Vector2(cx + scrim_w * 0.45, cy - 72.0), PAL_BRONZE_DARK, 1.2, false)
				draw_line(Vector2(cx - scrim_w * 0.45, cy + 76.0), Vector2(cx + scrim_w * 0.45, cy + 76.0), PAL_BRONZE_DARK, 1.2, false)
				draw_line(Vector2(cx - arch_hw - 20.0, floor_y), Vector2(cx + arch_hw + 20.0, floor_y), PAL_STONE_MID, 2.0, false)
				last_draw_primitives += 5
				drew_arch_art = true
				last_used_hand_drawn = true

		if not drew_arch_art:
			draw_rect(Rect2(cx - arch_hw - 16.0, beam_y - 10.0, 16.0, floor_y - (beam_y - 10.0)), PAL_STONE_DARK)
			draw_rect(Rect2(cx + arch_hw, beam_y - 10.0, 16.0, floor_y - (beam_y - 10.0)), PAL_STONE_DARK)
			draw_line(Vector2(cx - arch_hw, beam_y - 10.0), Vector2(cx - arch_hw, floor_y), PAL_BRONZE_DARK, 1.8, false)
			draw_line(Vector2(cx + arch_hw, beam_y - 10.0), Vector2(cx + arch_hw, floor_y), PAL_BRONZE_DARK, 1.8, false)
			draw_polyline(PackedVector2Array([
				Vector2(cx - arch_hw, beam_y - 10.0),
				Vector2(cx - arch_hw * 0.72, top_y + 34.0),
				Vector2(cx, top_y),
				Vector2(cx + arch_hw * 0.72, top_y + 34.0),
				Vector2(cx + arch_hw, beam_y - 10.0),
			]), PAL_BRONZE, 2.4, false)
			draw_polyline(PackedVector2Array([
				Vector2(cx - arch_hw + 14.0, beam_y - 4.0),
				Vector2(cx - arch_hw * 0.65, top_y + 44.0),
				Vector2(cx, top_y + 14.0),
				Vector2(cx + arch_hw * 0.65, top_y + 44.0),
				Vector2(cx + arch_hw - 14.0, beam_y - 4.0),
			]), PAL_BRONZE_DARK, 1.4, false)
			draw_line(Vector2(cx - arch_hw - 6.0, beam_y), Vector2(cx + arch_hw + 6.0, beam_y), PAL_BRONZE_BRIGHT, 3.0, false)
			draw_line(Vector2(cx - arch_hw - 20.0, floor_y), Vector2(cx + arch_hw + 20.0, floor_y), PAL_STONE_MID, 2.0, false)
			last_draw_primitives += 8

			draw_line(Vector2(cx, beam_y), Vector2(cx, bell_y - 26.0), PAL_BRONZE_BRIGHT, 2.4, false)
			draw_rect(Rect2(cx - 28.0, beam_y - 5.0, 56.0, 10.0), PAL_BRONZE_DARK)
			draw_arc(Vector2(cx, bell_y - 24.0), 8.0, PI, TAU, 12, PAL_GOLD, 2.0, false)
			draw_colored_polygon(PackedVector2Array([
				Vector2(cx - 12.0, bell_y - 22.0),
				Vector2(cx + 12.0, bell_y - 22.0),
				Vector2(cx + 22.0, bell_y + 12.0),
				Vector2(cx + 28.0, bell_y + 20.0),
				Vector2(cx - 28.0, bell_y + 20.0),
				Vector2(cx - 22.0, bell_y + 12.0),
			]), PAL_GOLD)
			draw_line(Vector2(cx - 10.0, bell_y - 16.0), Vector2(cx - 18.0, bell_y + 12.0), PAL_GOLD_BRIGHT, 1.6, false)
			draw_line(Vector2(cx - 28.0, bell_y + 20.0), Vector2(cx + 28.0, bell_y + 20.0), PAL_GOLD_BRIGHT, 2.4, false)
			draw_line(Vector2(cx, bell_y + 16.0), Vector2(cx + sway, bell_y + 30.0), PAL_BRONZE_DARK, 2.0, false)
			draw_circle(Vector2(cx + sway, bell_y + 31.0), 4.5, PAL_GOLD_BRIGHT)
			last_draw_primitives += 8

		# 4) Floating golden dust motes honoring decorative_motion.gd (8 primitives).
		var drift_h := maxf(160.0, floor_y - top_y - 40.0)
		for seed in SANCTUARY_MOTE_SEEDS:
			var mx := cx + seed.x * (arch_hw * 2.15) + sin(anim * seed.z + seed.y * 9.0) * 9.0
			var norm_y := fposmod(seed.y - anim * (0.045 * seed.z), 1.0)
			var my := top_y + 30.0 + norm_y * drift_h
			draw_circle(Vector2(mx, my), seed.w, PAL_MOTE_GOLD)
		last_draw_primitives += SANCTUARY_MOTE_SEEDS.size()

		# 5) 6-Gate progress chain: 3 conquered gates gold -> center bell shrine -> 3 upcoming iron (~25 primitives).
		var half_chain := minf(arch_hw - 12.0, 224.0)
		draw_line(Vector2(cx - half_chain, chain_y), Vector2(cx - 24.0, chain_y), PAL_GOLD, 2.5, false)
		draw_line(Vector2(cx + 24.0, chain_y), Vector2(cx + half_chain, chain_y), PAL_IRON, 2.5, false)
		last_draw_primitives += 2

		# Center Bell Shrine emblem at (cx, chain_y).
		draw_circle(Vector2(cx, chain_y), 19.0, PAL_BRONZE_DARK)
		draw_arc(Vector2(cx, chain_y), 19.0, 0.0, TAU, 20, PAL_GOLD_BRIGHT, 2.0, false)
		draw_colored_polygon(PackedVector2Array([
			Vector2(cx - 5.0, chain_y - 7.0), Vector2(cx + 5.0, chain_y - 7.0),
			Vector2(cx + 9.0, chain_y + 6.0), Vector2(cx - 9.0, chain_y + 6.0),
		]), PAL_GOLD_BRIGHT)
		last_draw_primitives += 3

		var left_xs: Array[float] = [cx - half_chain, cx - half_chain * 0.66, cx - half_chain * 0.32]
		var right_xs: Array[float] = [cx + half_chain * 0.32, cx + half_chain * 0.66, cx + half_chain]
		var gate_xs: Array[float] = []
		gate_xs.append_array(left_xs)
		gate_xs.append_array(right_xs)
		for g in range(mini(total_gates, 6)):
			var gc := Vector2(gate_xs[g], chain_y)
			var conquered := g < completed_gates
			if conquered:
				draw_colored_polygon(_diamond(gc, 12.0, 14.0), PAL_GOLD)
				draw_polyline(PackedVector2Array([
					gc + Vector2(0.0, -14.0), gc + Vector2(12.0, 0.0),
					gc + Vector2(0.0, 14.0), gc + Vector2(-12.0, 0.0), gc + Vector2(0.0, -14.0),
				]), PAL_GOLD_BRIGHT, 1.4, false)
				draw_colored_polygon(_diamond(gc, 4.5, 5.5), PAL_GOLD_BRIGHT)
			else:
				draw_colored_polygon(_diamond(gc, 11.0, 13.0), PAL_IRON_DARK)
				draw_polyline(PackedVector2Array([
					gc + Vector2(0.0, -13.0), gc + Vector2(11.0, 0.0),
					gc + Vector2(0.0, 13.0), gc + Vector2(-11.0, 0.0), gc + Vector2(0.0, -13.0),
				]), PAL_IRON_EDGE, 1.4, false)
				draw_line(gc + Vector2(-4.0, 0.0), gc + Vector2(4.0, 0.0), PAL_IRON, 1.6, false)
			last_draw_primitives += 3

		# 6) Optional active binding shackle sigils along upper crossbeam (up to 4 primitives).
		if not active_bindings.is_empty():
			var count := active_bindings.size()
			var start_bx := cx - float(count - 1) * 18.0
			for b_idx in count:
				var bc := Vector2(start_bx + float(b_idx) * 36.0, beam_y - 18.0)
				var bid := active_bindings[b_idx]
				if binding_sheet != null and art != null:
					var bsrc: Rect2 = art.oath_binding_rect(bid)
					if bool(art.draw_slice_fit(self, binding_sheet, bsrc, Rect2(bc.x - 13.0, bc.y - 13.0, 26.0, 26.0), Color(1.0, 0.94, 0.84, 0.96), 0.5, 0.5)):
						last_draw_primitives += 1
						last_used_hand_drawn = true
						continue
				draw_colored_polygon(_diamond(bc, 5.0, 6.0), PAL_BIND_FLAME)
				last_draw_primitives += 1

	func _draw_banner() -> void:
		var art: Variant = PantheonRitualArtRef.art()
		var arch_sheet: Texture2D = art.sanctuary_arena_arch_sheet() as Texture2D if art != null else null
		var binding_sheet: Texture2D = art.trial_medals_bindings_sheet() as Texture2D if art != null else null
		var anim := motion_phase if MOTION.enabled else 0.0
		var pulse := 0.5 + 0.5 * sin(anim * 3.0) if MOTION.enabled else 0.0
		var cx := size.x * 0.5
		var top_y := 8.0
		var bot_y := size.y - 4.0
		var half_w := minf(size.x * 0.46, 224.0)

		# Sleek dark gothic ribbon behind Clock / QuitHint / BindingHint (5-6 primitives).
		draw_rect(Rect2(cx - half_w, top_y, half_w * 2.0, bot_y - top_y), PAL_BANNER_BG)
		if arch_sheet != null and art != null:
			var sanc_src: Rect2 = art.SANCTUARY_ARENA_RECTS["sanctuary"]
			if bool(art.draw_slice_fit(self, arch_sheet, sanc_src, Rect2(cx - half_w + 6.0, top_y + 2.0, (half_w - 6.0) * 2.0, maxf(14.0, bot_y - top_y - 4.0)), Color(1.0, 0.96, 0.88, 0.16 if is_mid_rest else 0.10), 0.5, 0.5)):
				last_draw_primitives += 1
				last_used_hand_drawn = true
		draw_line(Vector2(cx - half_w, top_y), Vector2(cx + half_w, top_y), PAL_BRONZE, 1.4, false)
		draw_line(Vector2(cx - half_w * 0.84, bot_y), Vector2(cx + half_w * 0.84, bot_y), PAL_BRONZE_DARK, 1.2, false)
		draw_colored_polygon(_diamond(Vector2(cx - half_w, top_y), 4.0, 4.0), PAL_GOLD)
		draw_colored_polygon(_diamond(Vector2(cx + half_w, top_y), 4.0, 4.0), PAL_GOLD)
		last_draw_primitives += 5

		# Compact 6-gate progress pips along the upper gilded rule (~9 primitives).
		var pip_y := top_y
		var pip_span := minf(half_w * 0.62, 132.0)
		draw_line(Vector2(cx - pip_span, pip_y), Vector2(cx + pip_span, pip_y), PAL_GOLD_DARK, 1.8, false)
		last_draw_primitives += 1
		var slots := clampi(total_gates, 1, 6)
		for g in range(slots):
			var frac := (float(g) / float(maxi(1, slots - 1))) * 2.0 - 1.0 if slots > 1 else 0.0
			var px := cx + frac * pip_span
			# Subtle center gap for the bell shrine emblem when showing all 6 gates.
			if slots == 6:
				px += -10.0 if g < 3 else 10.0
			var conquered := g < completed_gates
			var active_now := (not is_mid_rest) and g == current_gate
			var col := PAL_GOLD_BRIGHT if active_now else (PAL_GOLD if conquered else PAL_IRON)
			var sz := (5.2 + pulse * 1.0) if active_now else 4.2
			draw_colored_polygon(_diamond(Vector2(px, pip_y), sz, sz), col)
			last_draw_primitives += 1
		if slots == 6:
			draw_circle(Vector2(cx, pip_y), 4.5 if is_mid_rest else 3.2, PAL_GOLD_BRIGHT if is_mid_rest else PAL_BRONZE_BRIGHT)
			last_draw_primitives += 1

		# Active binding sigils / ember pips flanking bottom rule (up to 4 primitives).
		if not active_bindings.is_empty():
			var bcount := active_bindings.size()
			var bx0 := cx - float(bcount - 1) * 12.0
			for i in bcount:
				var bc := Vector2(bx0 + float(i) * 24.0, bot_y)
				if binding_sheet != null and art != null:
					var bsrc: Rect2 = art.oath_binding_rect(active_bindings[i])
					if bool(art.draw_slice_fit(self, binding_sheet, bsrc, Rect2(bc.x - 6.0, bc.y - 6.0, 12.0, 12.0), Color(1.0, 0.94, 0.86, 0.94), 0.5, 0.5)):
						last_draw_primitives += 1
						last_used_hand_drawn = true
						continue
				draw_circle(bc, 2.8, PAL_BIND_FLAME)
				last_draw_primitives += 1
