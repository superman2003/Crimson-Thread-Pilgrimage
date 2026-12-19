extends RefCounted
## Forged 3-Crest Heraldic Bezel, miniature brass Silk Spool bobbin & taut wound-thread
## cap for the HUD, plus subtle forged corner filigree for tactical slots.
## Presentation overlay only: mounts inside ui.hud_card and ui.tactical_cards with
## MOUSE_FILTER_IGNORE so HUD occlusion bounds and alpha fades stay 100% identical.
const MOTION := preload("res://scripts/decorative_motion.gd")
const RELIQUARY_ART := preload("res://scripts/ui_reliquary_art.gd")

const HUD_NODE_NAME := "HudSpoolFiligree"
const TACTICAL_NODE_NAME := "TacticalSlotFiligree"

# Top-level named palette constants (passes tools/test_ui_text_colors.py).
const PAL_INK := Color("091719")
const PAL_DARK_IRON := Color("10191d")
const PAL_FORGED_SLATE := Color("1e2c32")
const PAL_COLD_IRON := Color("768690")
const PAL_SILVER_EDGE := Color("ccd7dd")
const PAL_BRASS_DARK := Color("4a3820")
const PAL_BRASS := Color("c59c5b")
const PAL_GOLD := Color("e6c882")
const PAL_BONE := Color("f0e2c6")
const PAL_CRIMSON_DEEP := Color("5e1a22")
const PAL_CRIMSON := Color("d44c50")
const PAL_CRIMSON_GLINT := Color("f7c0b0")
const PAL_BELL_DEEP := Color("593f1c")
const PAL_BELL := Color("dba956")
const PAL_BELL_GLINT := Color("fae7b4")
const PAL_SALT_DEEP := Color("1d4a57")
const PAL_SALT := Color("7edbe6")
const PAL_SALT_GLINT := Color("e4fbff")
const PAL_COOLDOWN_STEEL := Color("6f8fa0")
const PAL_EXHAUSTED_IRON := Color("495259")
const PAL_EXHAUSTED_RUST := Color("8d4246")


static func _crest_palette(crest_id: String) -> Dictionary:
	if crest_id == "bell":
		return {"deep": PAL_BELL_DEEP, "main": PAL_BELL, "glint": PAL_BELL_GLINT}
	if crest_id == "salt":
		return {"deep": PAL_SALT_DEEP, "main": PAL_SALT, "glint": PAL_SALT_GLINT}
	return {"deep": PAL_CRIMSON_DEEP, "main": PAL_CRIMSON, "glint": PAL_CRIMSON_GLINT}


static func mount_hud_filigree(ui: Node) -> Control:
	if ui == null or not is_instance_valid(ui) or not ("hud_card" in ui):
		return null
	var hud_card: Control = ui.get("hud_card") as Control
	if not is_instance_valid(hud_card):
		return null
	var existing := hud_card.get_node_or_null(HUD_NODE_NAME) as Control
	if is_instance_valid(existing):
		return existing
	var overlay := HudSpoolFiligree.new()
	overlay.name = HUD_NODE_NAME
	overlay.position = Vector2.ZERO
	overlay.size = hud_card.size
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.set_meta("hud_spool_filigree", true)
	hud_card.add_child(overlay)
	hud_card.set_meta("hud_spool_filigree", overlay)
	return overlay


static func get_hud_filigree(ui: Node) -> Control:
	if ui == null or not is_instance_valid(ui) or not ("hud_card" in ui):
		return null
	var hud_card: Control = ui.get("hud_card") as Control
	if not is_instance_valid(hud_card):
		return null
	var node := hud_card.get_node_or_null(HUD_NODE_NAME) as Control
	return node if is_instance_valid(node) else null


static func sync_hud_filigree(ui: Node, energy: int, maximum: int, heal_cost: int, crest_id: String, hurt: bool = false) -> void:
	var overlay := get_hud_filigree(ui)
	if overlay != null and overlay.has_method("sync_state"):
		overlay.call("sync_state", energy, maximum, heal_cost, crest_id, hurt)


static func sync_hud_crest(ui: Node, crest_id: String) -> void:
	var overlay := get_hud_filigree(ui)
	if overlay != null and overlay.has_method("set_crest"):
		overlay.call("set_crest", crest_id)


static func tick_hud_filigree(ui: Node, delta: float) -> bool:
	var overlay := get_hud_filigree(ui)
	if overlay != null and overlay.has_method("tick_motion"):
		return bool(overlay.call("tick_motion", delta))
	return false


static func mount_tactical_filigree(card: Control, slot_index: int) -> Control:
	if not is_instance_valid(card):
		return null
	var existing := card.get_node_or_null(TACTICAL_NODE_NAME) as Control
	if is_instance_valid(existing):
		return existing
	var overlay := TacticalSlotFiligree.new()
	overlay.name = TACTICAL_NODE_NAME
	overlay.slot_index = slot_index
	overlay.position = Vector2.ZERO
	overlay.size = card.size
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.set_meta("tactical_slot_filigree", true)
	card.add_child(overlay)
	card.set_meta("tactical_slot_filigree", overlay)
	return overlay


static func get_tactical_filigree(card: Control) -> Control:
	if not is_instance_valid(card):
		return null
	var node := card.get_node_or_null(TACTICAL_NODE_NAME) as Control
	return node if is_instance_valid(node) else null


static func sync_tactical_filigree(card: Control, is_active: bool, is_ready: bool, state_kind: String, crest_id: String = "crimson") -> void:
	var overlay := get_tactical_filigree(card)
	if overlay != null and overlay.has_method("sync_slot"):
		overlay.call("sync_slot", is_active, is_ready, state_kind, crest_id)


class HudSpoolFiligree extends Control:
	const ANIM_FRAME_SECONDS := 1.0 / 30.0
	const WIND_SECONDS := 0.28
	const CREST_CENTER := Vector2(37.5, 41.5)
	const BAR_LEFT_X := 80.0
	const BAR_RIGHT_X := 304.0
	const BAR_MID_Y := 87.5
	const BOBBIN_CENTER := Vector2(313.0, 87.5)

	var crest_id := "crimson"
	var energy := 0
	var maximum := 100
	var heal_cost := 0
	var bind_ready := false
	var hurt := false
	var bobbin_angle := 0.0
	var pulse_phase := 0.0
	var winding_timer := 0.0
	var motion_redraws := 0

	var _initialized := false
	var _bobbin_from := 0.0
	var _bobbin_target := 0.0
	var _motion_clock := 0.0
	var _last_drawn_active := false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func _normalize_crest(value: String) -> String:
		return value if value in ["crimson", "bell", "salt"] else "crimson"

	func _crest_palette(id: String) -> Dictionary:
		if id == "bell":
			return {"deep": PAL_BELL_DEEP, "main": PAL_BELL, "glint": PAL_BELL_GLINT}
		if id == "salt":
			return {"deep": PAL_SALT_DEEP, "main": PAL_SALT, "glint": PAL_SALT_GLINT}
		return {"deep": PAL_CRIMSON_DEEP, "main": PAL_CRIMSON, "glint": PAL_CRIMSON_GLINT}

	func set_crest(next_crest_id: String) -> void:
		var normalized := _normalize_crest(next_crest_id)
		if crest_id != normalized:
			crest_id = normalized
			queue_redraw()

	func sync_state(next_energy: int, next_maximum: int, next_heal_cost: int, next_crest_id: String = "", next_hurt: bool = false) -> void:
		var clamped_max := maxi(1, next_maximum)
		var clamped_energy := clampi(next_energy, 0, clamped_max)
		var clamped_heal := maxi(0, next_heal_cost)
		var normalized_crest := crest_id if next_crest_id.is_empty() else _normalize_crest(next_crest_id)
		var next_ready := clamped_heal > 0 and clamped_energy >= clamped_heal
		var target_angle := float(clamped_energy) * 0.11

		if not _initialized:
			_initialized = true
			energy = clamped_energy
			maximum = clamped_max
			heal_cost = clamped_heal
			crest_id = normalized_crest
			bind_ready = next_ready
			hurt = next_hurt
			bobbin_angle = target_angle
			_bobbin_from = target_angle
			_bobbin_target = target_angle
			winding_timer = 0.0
			queue_redraw()
			return

		var energy_changed := clamped_energy != energy
		var changed := energy_changed or clamped_max != maximum or clamped_heal != heal_cost or normalized_crest != crest_id or next_ready != bind_ready or next_hurt != hurt
		if MOTION.enabled and energy_changed:
			_bobbin_from = bobbin_angle
			_bobbin_target = target_angle
			winding_timer = WIND_SECONDS
		elif not MOTION.enabled:
			winding_timer = 0.0
			if energy_changed:
				bobbin_angle = target_angle
				_bobbin_from = target_angle
				_bobbin_target = target_angle
		elif changed and winding_timer <= 0.0:
			bobbin_angle = target_angle

		energy = clamped_energy
		maximum = clamped_max
		heal_cost = clamped_heal
		crest_id = normalized_crest
		bind_ready = next_ready
		hurt = next_hurt
		if changed:
			queue_redraw()

	func has_active_motion() -> bool:
		return MOTION.enabled and (winding_timer > 0.0 or bind_ready)

	func tick_motion(delta: float) -> bool:
		if not MOTION.enabled:
			var had_transient := winding_timer > 0.0 or _last_drawn_active
			if winding_timer > 0.0:
				winding_timer = 0.0
				bobbin_angle = _bobbin_target
			_motion_clock = 0.0
			_last_drawn_active = false
			if had_transient:
				queue_redraw()
				return true
			return false

		var active := has_active_motion() and (not is_inside_tree() or is_visible_in_tree())
		if not active:
			_motion_clock = 0.0
			if _last_drawn_active:
				_last_drawn_active = false
				queue_redraw()
				return true
			return false

		if not is_finite(delta) or delta <= 0.0:
			return false

		var step := minf(delta, 0.1)
		_last_drawn_active = true
		var finished_any := false
		if winding_timer > 0.0:
			winding_timer = maxf(0.0, winding_timer - step)
			var prog := clampf(1.0 - winding_timer / WIND_SECONDS, 0.0, 1.0)
			var eased := 1.0 - pow(1.0 - prog, 3.0)
			bobbin_angle = lerpf(_bobbin_from, _bobbin_target, eased)
			if winding_timer <= 0.0:
				bobbin_angle = _bobbin_target
				finished_any = true
		if bind_ready:
			pulse_phase = fmod(pulse_phase + step * TAU * 1.05, TAU)

		_motion_clock += step
		if finished_any or _motion_clock >= ANIM_FRAME_SECONDS:
			if _motion_clock >= ANIM_FRAME_SECONDS:
				_motion_clock = fmod(_motion_clock, ANIM_FRAME_SECONDS)
			motion_redraws += 1
			queue_redraw()
			return true
		return false

	func _draw_diamond(center: Vector2, radius: float, fill: Color, rim: Color) -> void:
		var pts := PackedVector2Array([
			center + Vector2(0.0, -radius),
			center + Vector2(radius * 0.72, 0.0),
			center + Vector2(0.0, radius),
			center + Vector2(-radius * 0.72, 0.0),
		])
		draw_colored_polygon(pts, fill)
		pts.append(pts[0])
		draw_polyline(pts, rim, 0.9)

	func _draw_crest_bezel(pal: Dictionary, pulse: float) -> void:
		var c := CREST_CENTER
		var main_tint: Color = pal["main"]
		var glint_tint: Color = pal["glint"]
		var deep_tint: Color = pal["deep"]

		# Bind Ready soft heraldic resonance glow framing ui.hud_crest.
		if bind_ready:
			var glow_a := 0.24 + 0.28 * pulse
			draw_arc(c, 23.8, 0.0, TAU, 28, Color(glint_tint, glow_a), 1.6)
			draw_arc(c, 30.6, 0.0, TAU, 32, Color(PAL_GOLD, 0.16 + 0.24 * pulse), 1.2)
			for i in 4:
				var a := float(i) * (PI * 0.5)
				var pt := c + Vector2(cos(a), sin(a)) * 30.8
				_draw_diamond(pt, 2.0 + 0.6 * pulse, Color(PAL_BONE, 0.45 + 0.45 * pulse), Color(main_tint, 0.7))

		if crest_id == "crimson":
			# Forged crimson woven needle crown framing the crest bezel.
			var crown := PackedVector2Array([
				c + Vector2(-4.2, -26.2),
				c + Vector2(0.0, -36.5),
				c + Vector2(4.2, -26.2),
				c + Vector2(0.0, -23.0),
			])
			draw_colored_polygon(crown, deep_tint)
			var crown_rim := PackedVector2Array([crown[0], crown[1], crown[2], crown[3], crown[0]])
			draw_polyline(crown_rim, PAL_GOLD if bind_ready else PAL_SILVER_EDGE, 1.0)
			draw_line(c + Vector2(0.0, -34.2), c + Vector2(0.0, -25.2), glint_tint if bind_ready else main_tint, 1.1)
			for side: float in [-1.0, 1.0]:
				var prong := PackedVector2Array([
					c + Vector2(side * 10.5, -25.0),
					c + Vector2(side * 18.5, -29.8),
					c + Vector2(side * 16.5, -21.2),
				])
				draw_colored_polygon(prong, PAL_FORGED_SLATE)
				draw_polyline(PackedVector2Array([prong[0], prong[1], prong[2]]), main_tint if bind_ready else PAL_COLD_IRON, 1.0)
			# Woven crimson silk shoulder fillets hugging the lower collar.
			draw_arc(c, 24.4, PI * 0.14, PI * 0.44, 10, Color(main_tint, 0.88 if bind_ready else 0.68), 1.4)
			draw_arc(c, 24.4, PI * 0.56, PI * 0.86, 10, Color(main_tint, 0.88 if bind_ready else 0.68), 1.4)
			draw_arc(c, 23.0, PI * 0.18, PI * 0.42, 8, Color(glint_tint, 0.55 if bind_ready else 0.30), 0.8)
			draw_arc(c, 23.0, PI * 0.58, PI * 0.82, 8, Color(glint_tint, 0.55 if bind_ready else 0.30), 0.8)
			_draw_diamond(c + Vector2(0.0, 24.6), 2.8, main_tint if bind_ready else PAL_BRASS, PAL_BONE if bind_ready else PAL_GOLD)
		elif crest_id == "bell":
			# Forged bronze resonance yoke crowning the bezel with twin lugs and acoustic arcs.
			draw_arc(c, 29.2, PI * 1.16, PI * 1.84, 16, deep_tint, 3.0)
			draw_arc(c, 29.2, PI * 1.18, PI * 1.82, 16, PAL_GOLD if bind_ready else main_tint, 1.4)
			draw_arc(c + Vector2(0.0, -31.8), 3.2, PI, TAU, 10, PAL_BONE if bind_ready else PAL_BRASS, 1.2)
			for side: float in [-1.0, 1.0]:
				var lug := PackedVector2Array([
					c + Vector2(side * 16.0, -24.5),
					c + Vector2(side * 22.8, -22.0),
					c + Vector2(side * 25.0, -15.5),
					c + Vector2(side * 18.8, -17.8),
				])
				draw_colored_polygon(lug, deep_tint)
				draw_polyline(PackedVector2Array([lug[0], lug[1], lug[2]]), main_tint, 1.1)
				# Side bronze acoustic resonance brackets.
				var base_a := 0.0 if side > 0.0 else PI
				draw_arc(c, 29.8, base_a - 0.34, base_a + 0.34, 8, Color(glint_tint if bind_ready else main_tint, 0.78), 1.2)
				draw_arc(c, 32.8, base_a - 0.24, base_a + 0.24, 6, Color(PAL_GOLD, 0.52 if bind_ready else 0.26), 0.9)
			draw_arc(c, 24.5, PI * 0.22, PI * 0.78, 12, Color(main_tint, 0.72 if bind_ready else 0.48), 1.1)
			draw_circle(c + Vector2(0.0, 25.6), 2.7, deep_tint)
			draw_circle(c + Vector2(0.0, 25.6), 1.8, PAL_BONE if bind_ready else main_tint)
		else:
			# Salt crest: faceted crystalline oath diamond crown framing the bezel.
			var top_facet := PackedVector2Array([
				c + Vector2(-4.4, -25.8),
				c + Vector2(0.0, -36.2),
				c + Vector2(4.4, -25.8),
				c + Vector2(0.0, -21.8),
			])
			draw_colored_polygon(top_facet, deep_tint)
			var top_lit := PackedVector2Array([c + Vector2(0.0, -36.2), c + Vector2(-4.4, -25.8), c + Vector2(0.0, -21.8)])
			draw_colored_polygon(top_lit, Color(glint_tint, 0.55 if bind_ready else 0.35))
			draw_polyline(PackedVector2Array([top_facet[0], top_facet[1], top_facet[2], top_facet[3], top_facet[0]]), glint_tint if bind_ready else main_tint, 1.0)
			for side: float in [-1.0, 1.0]:
				var shard := PackedVector2Array([
					c + Vector2(side * 25.2, -4.0),
					c + Vector2(side * 33.4, 0.0),
					c + Vector2(side * 25.2, 4.0),
					c + Vector2(side * 22.6, 0.0),
				])
				draw_colored_polygon(shard, deep_tint)
				draw_polyline(PackedVector2Array([shard[0], shard[1], shard[2], shard[3], shard[0]]), glint_tint if bind_ready else main_tint, 0.95)
			# Four diagonal oath-diamond chevrons hugging the octagonal bevels.
			for k in 4:
				var da := PI * 0.25 + float(k) * (PI * 0.5)
				var dir := Vector2(cos(da), sin(da))
				var perp := Vector2(-dir.y, dir.x)
				var tip := c + dir * 28.4
				draw_polyline(PackedVector2Array([tip - dir * 3.8 + perp * 4.2, tip, tip - dir * 3.8 - perp * 4.2]), Color(glint_tint if bind_ready else main_tint, 0.85 if bind_ready else 0.62), 1.1)
			_draw_diamond(c + Vector2(0.0, 25.4), 3.0, glint_tint if bind_ready else main_tint, PAL_BONE)

	func _draw_spool_bobbin_and_cap(pal: Dictionary, pulse: float) -> void:
		var fill_ratio := clampf(float(energy) / float(maxi(1, maximum)), 0.0, 1.0)
		var main_tint: Color = pal["main"]
		var glint_tint: Color = pal["glint"]
		var deep_tint: Color = pal["deep"]
		var has_silk := energy > 0
		var winding_boost := clampf(winding_timer / WIND_SECONDS, 0.0, 1.0) if MOTION.enabled else 0.0

		# Left entry brass guide sleeve at start of thread_bar (x = 80, y = 87.5).
		var entry_x := BAR_LEFT_X
		draw_rect(Rect2(entry_x - 3.5, BAR_MID_Y - 4.6, 5.0, 9.2), PAL_BRASS_DARK)
		draw_line(Vector2(entry_x - 3.5, BAR_MID_Y - 4.6), Vector2(entry_x + 1.5, BAR_MID_Y - 4.6), PAL_GOLD if bind_ready else PAL_BRASS, 1.1)
		draw_line(Vector2(entry_x - 3.5, BAR_MID_Y + 4.6), Vector2(entry_x + 1.5, BAR_MID_Y + 4.6), PAL_BRASS, 0.9)
		draw_line(Vector2(entry_x - 1.2, BAR_MID_Y - 3.2), Vector2(entry_x - 1.2, BAR_MID_Y + 3.2), PAL_BONE if has_silk else PAL_COLD_IRON, 0.9)

		# Live taut wound-thread cap hugging the active silk fill head.
		if has_silk:
			var tip_x := clampf(BAR_LEFT_X + (BAR_RIGHT_X - BAR_LEFT_X) * fill_ratio, BAR_LEFT_X + 3.0, BAR_RIGHT_X - 1.0)
			var cap_c := Vector2(tip_x, BAR_MID_Y)
			# Twin taut helical tension ticks right behind the leading silk cap.
			var trail := minf(8.0, tip_x - BAR_LEFT_X)
			if trail > 2.5:
				draw_line(cap_c + Vector2(-trail, -2.0), cap_c + Vector2(-trail * 0.4, 2.0), Color(glint_tint, 0.65), 1.0)
				draw_line(cap_c + Vector2(-trail * 0.55, 2.0), cap_c + Vector2(-1.0, -2.0), Color(PAL_BONE, 0.58), 0.9)
			_draw_diamond(cap_c, 3.0 if bind_ready else 2.4, PAL_GOLD if bind_ready else PAL_BRASS, PAL_BONE if bind_ready else PAL_SILVER_EDGE)
			if bind_ready:
				var spark_r := 4.4 + 1.8 * pulse
				var spark_a := 0.38 + 0.42 * pulse
				draw_line(cap_c + Vector2(0.0, -spark_r), cap_c + Vector2(0.0, spark_r), Color(PAL_BONE, spark_a), 1.1)
				draw_line(cap_c + Vector2(-spark_r * 0.7, 0.0), cap_c + Vector2(spark_r * 0.7, 0.0), Color(glint_tint, spark_a), 1.0)

		# Miniature turned brass Silk Spool bobbin at the right head of thread_bar (x = 304..322).
		var bc := BOBBIN_CENTER
		# Connector bridge from bar end (304) into bobbin left flange (307).
		draw_line(Vector2(BAR_RIGHT_X, BAR_MID_Y), Vector2(bc.x - 5.5, BAR_MID_Y), PAL_GOLD if bind_ready else PAL_BRASS, 1.5)
		if bind_ready:
			draw_arc(bc, 8.6 + 0.9 * pulse, 0.0, TAU, 20, Color(PAL_GOLD, 0.24 + 0.30 * pulse), 1.2)
		var spool_sheet: Texture2D = RELIQUARY_ART.silk_spool_sheet()
		if spool_sheet != null:
			var bobbin_tint := Color(1.06, 1.02, 0.96, 1.0) if bind_ready else (Color(0.96, 0.94, 0.92, 0.96) if has_silk else Color(0.68, 0.68, 0.72, 0.88))
			draw_texture_rect_region(
				spool_sheet,
				Rect2(bc.x - 6.5, bc.y - 10.5, 13.0, 21.0),
				RELIQUARY_ART.SILK_SPOOL_RECTS["spool"] as Rect2,
				bobbin_tint
			)
			if has_silk:
				var shimmer := 0.36 + 0.32 * winding_boost + (0.20 * pulse if bind_ready else 0.0)
				var twist := sin(bobbin_angle) * 1.4
				draw_line(Vector2(bc.x - 2.6 + twist, bc.y - 3.6), Vector2(bc.x + 2.6 - twist, bc.y + 3.6), Color(glint_tint, shimmer), 1.0)
		else:
			# Drop shadow & recessed iron core.
			draw_rect(Rect2(bc.x - 5.2, bc.y - 5.8, 10.4, 12.2), Color(PAL_INK, 0.58))
			draw_rect(Rect2(bc.x - 4.4, bc.y - 4.6, 8.8, 9.2), PAL_DARK_IRON)
			# Wound silk coils wrapped around the brass bobbin barrel.
			if has_silk:
				var coil_half_h := lerpf(2.2, 4.3, fill_ratio)
				draw_rect(Rect2(bc.x - 4.0, bc.y - coil_half_h, 8.0, coil_half_h * 2.0), deep_tint)
				var wrap_count := clampi(int(ceil(fill_ratio * 4.0)), 1, 4)
				for i in wrap_count:
					var wx := lerpf(bc.x - 3.0, bc.x + 3.0, float(i) / float(maxi(1, wrap_count - 1))) if wrap_count > 1 else bc.x
					var twist := sin(bobbin_angle + float(i) * 1.05) * 0.8
					draw_line(Vector2(wx + twist, bc.y - coil_half_h), Vector2(wx - twist, bc.y + coil_half_h), main_tint, 1.2)
					draw_line(Vector2(wx + twist * 0.5, bc.y - coil_half_h * 0.7), Vector2(wx + twist * 0.5, bc.y - 0.3), Color(glint_tint, 0.62 + 0.28 * winding_boost), 0.85)
			# Turned left & right brass bobbin flanges.
			for fx: float in [bc.x - 5.2, bc.x + 4.0]:
				draw_rect(Rect2(fx, bc.y - 6.6, 2.0, 13.2), PAL_BRASS_DARK)
				draw_line(Vector2(fx + 0.8, bc.y - 6.6), Vector2(fx + 0.8, bc.y + 6.6), PAL_GOLD if bind_ready else PAL_BRASS, 1.2)
				draw_line(Vector2(fx + 0.4, bc.y - 6.2), Vector2(fx + 0.4, bc.y - 1.5), PAL_BONE, 0.8)
		# Right-side brass winding-crank finial pin.
		var pin_c := Vector2(bc.x + 8.0, bc.y)
		draw_line(Vector2(bc.x + 5.8, bc.y), pin_c, PAL_BRASS, 1.4)
		draw_circle(pin_c, 2.2, PAL_BRASS_DARK)
		draw_circle(pin_c, 1.5, PAL_GOLD if bind_ready else PAL_BRASS)
		var crank_dir := Vector2(cos(bobbin_angle), sin(bobbin_angle)) * 1.4
		draw_line(pin_c - crank_dir, pin_c + crank_dir, PAL_BONE, 0.85)

	func _draw() -> void:
		if size.x < 4.0 or size.y < 4.0:
			return
		var pal := _crest_palette(crest_id)
		var pulse := (0.5 + 0.5 * sin(pulse_phase)) if MOTION.enabled else 0.45
		_draw_crest_bezel(pal, pulse)
		_draw_spool_bobbin_and_cap(pal, pulse)


class TacticalSlotFiligree extends Control:
	var slot_index := 0
	var is_active := false
	var is_ready := false
	var state_kind := "exhausted"
	var crest_id := "crimson"

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func sync_slot(next_active: bool, next_ready: bool, next_state_kind: String, next_crest_id: String = "crimson") -> void:
		var normalized_crest := next_crest_id if next_crest_id in ["crimson", "bell", "salt"] else "crimson"
		if is_active == next_active and is_ready == next_ready and state_kind == next_state_kind and crest_id == normalized_crest:
			return
		is_active = next_active
		is_ready = next_ready
		state_kind = next_state_kind
		crest_id = normalized_crest
		queue_redraw()

	func _draw_corner_bracket(corner: Vector2, sx: float, sy: float, arm: float, tint: Color, highlight: Color, width: float) -> void:
		var pts := PackedVector2Array([
			corner + Vector2(sx * arm, 0.0),
			corner,
			corner + Vector2(0.0, sy * arm),
		])
		draw_polyline(pts, tint, width)
		draw_line(corner + Vector2(sx * 1.5, sy * 1.5), corner + Vector2(sx * 4.2, sy * 1.5), highlight, 0.8)

	func _draw() -> void:
		if size.x < 12.0 or size.y < 12.0:
			return
		var pad := 2.5
		var tl := Vector2(pad, pad)
		var tr := Vector2(size.x - pad, pad)
		var bl := Vector2(pad, size.y - pad)
		var br := Vector2(size.x - pad, size.y - pad)

		if state_kind == "ready":
			var main_tint := PAL_GOLD if is_active else PAL_BRASS
			var hi_tint := PAL_BONE if is_active else Color(PAL_GOLD, 0.72)
			var arm := 9.0 if is_active else 7.5
			var width := 1.4 if is_active else 1.05
			_draw_corner_bracket(tl, 1.0, 1.0, arm, main_tint, hi_tint, width)
			_draw_corner_bracket(tr, -1.0, 1.0, arm, main_tint, hi_tint, width)
			_draw_corner_bracket(bl, 1.0, -1.0, arm * 0.85, Color(main_tint, 0.85), Color(hi_tint, 0.65), width * 0.9)
			_draw_corner_bracket(br, -1.0, -1.0, arm * 0.85, Color(main_tint, 0.85), Color(hi_tint, 0.65), width * 0.9)
			# Twin miniature forged corner diamonds signifying ready readiness.
			for pt: Vector2 in [tl + Vector2(1.8, 1.8), tr + Vector2(-1.8, 1.8)]:
				var d := PackedVector2Array([pt + Vector2(0, -2.1), pt + Vector2(1.6, 0), pt + Vector2(0, 2.1), pt + Vector2(-1.6, 0)])
				draw_colored_polygon(d, PAL_BONE if is_active else PAL_GOLD)
		elif state_kind == "cooldown":
			var steel := Color(PAL_COOLDOWN_STEEL, 0.86 if is_active else 0.62)
			var edge := Color(PAL_SILVER_EDGE, 0.45)
			_draw_corner_bracket(tl, 1.0, 1.0, 7.0, steel, edge, 1.0)
			_draw_corner_bracket(tr, -1.0, 1.0, 7.0, steel, edge, 1.0)
			_draw_corner_bracket(bl, 1.0, -1.0, 6.0, Color(steel, 0.72), edge, 0.9)
			_draw_corner_bracket(br, -1.0, -1.0, 6.0, Color(steel, 0.72), edge, 0.9)
			# Subtle frosted-steel cooldown divider tick beneath socket.
			var ry := 52.5
			draw_line(Vector2(18.0, ry), Vector2(size.x - 18.0, ry), Color(PAL_COOLDOWN_STEEL, 0.58), 1.0)
			var mid := Vector2(size.x * 0.5, ry)
			draw_polyline(PackedVector2Array([mid + Vector2(0, -2.2), mid + Vector2(2.2, 0), mid + Vector2(0, 2.2), mid + Vector2(-2.2, 0), mid + Vector2(0, -2.2)]), PAL_SILVER_EDGE, 0.9)
		else:
			# Exhausted / insufficient / dormant: dimmed oxidized iron corner spurs + spent mark.
			var dim := Color(PAL_EXHAUSTED_IRON, 0.62)
			var edge := Color(PAL_COLD_IRON, 0.25)
			_draw_corner_bracket(tl, 1.0, 1.0, 6.0, dim, edge, 0.9)
			_draw_corner_bracket(tr, -1.0, 1.0, 6.0, dim, edge, 0.9)
			_draw_corner_bracket(bl, 1.0, -1.0, 5.5, dim, edge, 0.85)
			_draw_corner_bracket(br, -1.0, -1.0, 5.5, dim, edge, 0.85)
			var mark_c := Vector2(size.x - 9.0, 9.0)
			var mark_tint := PAL_EXHAUSTED_RUST if state_kind == "exhausted" else Color(PAL_COLD_IRON, 0.55)
			draw_polyline(PackedVector2Array([mark_c + Vector2(0, -2.5), mark_c + Vector2(2.2, 0), mark_c + Vector2(0, 2.5), mark_c + Vector2(-2.2, 0), mark_c + Vector2(0, -2.5)]), mark_tint, 0.9)
			if state_kind == "exhausted" or state_kind == "dormant":
				draw_line(mark_c + Vector2(-3.0, 3.0), mark_c + Vector2(3.0, -3.0), mark_tint, 0.9)
