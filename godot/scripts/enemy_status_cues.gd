extends Node2D
## Persistent zero-allocation on-body status cues for EnemyActor.
## Draws zero pixels and hides itself whenever no status timer is active or the actor is dying.
const CONTACT_ART := preload("res://scripts/player_contact_art.gd")
const VISUAL_POLICY := preload("res://scripts/combat_visual_policy.gd")

const CUE_Z_INDEX := 74
const VIEWPORT_CULL_MARGIN := 110.0
const BOSS_VIEWPORT_CULL_MARGIN := 160.0
const INK_OUTLINE := Color(0.08, 0.07, 0.09, 0.88)
const SALT_PALE := Color(0.92, 0.95, 0.98, 0.94)
const SALT_FACET := Color(0.99, 0.99, 1.0, 0.96)
const SALT_EXTENDED_GOLD := Color(0.97, 0.87, 0.56, 0.95)
const SALT_EXTENDED_FACET := Color(1.0, 0.96, 0.82, 0.96)
const SNARE_CRIMSON := Color(0.86, 0.28, 0.25, 0.92)
const SNARE_GOLD := Color(0.94, 0.76, 0.42, 0.90)
const TRIP_IRON := Color(0.42, 0.36, 0.34, 0.94)
const TRIP_BRONZE := Color(0.82, 0.52, 0.30, 0.92)
const TRIP_CORD := Color(0.76, 0.26, 0.24, 0.90)
const INTERFERENCE_BRONZE := Color(0.78, 0.58, 0.34, 0.84)
const FOG_MIST := Color(0.84, 0.89, 0.91, 0.74)
const LURE_GOLD := Color(0.96, 0.81, 0.44, 0.90)
const LURE_BRONZE := Color(0.76, 0.54, 0.26, 0.92)
const POISE_BASE := Color(0.32, 0.23, 0.16, 0.78)
const POISE_GOLD := Color(0.94, 0.76, 0.38, 0.92)
const POISE_HOT := Color(1.0, 0.94, 0.72, 0.98)

var actor_ref: WeakRef
var _clock := 0.0
var _salt_burst_timer := 0.0
var _salt_extend_flash := 0.0
var _last_active := false
var _last_primitive_count := 0
var _culled_last_draw := false
var _last_drawn_families: Array[StringName] = []

var _tri := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
var _quad := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
var _closed4 := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
var _poly3 := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])


func _ready() -> void:
	z_as_relative = false
	z_index = mini(CUE_Z_INDEX, VISUAL_POLICY.SECONDARY_MAX_Z)
	visible = false
	set_process(false)


func setup(actor: Node) -> void:
	actor_ref = weakref(actor)
	reset()


func reset() -> void:
	_clock = 0.0
	_salt_burst_timer = 0.0
	_salt_extend_flash = 0.0
	_last_active = false
	_last_primitive_count = 0
	_culled_last_draw = false
	_last_drawn_families.clear()
	visible = false
	set_process(false)
	queue_redraw()


func wake() -> void:
	_sync_visibility()


func notify_salt_extended() -> void:
	_salt_extend_flash = 0.35
	_sync_visibility()


func notify_salt_consumed() -> void:
	_salt_burst_timer = 0.24
	_sync_visibility()


func _actor() -> Node:
	if actor_ref == null:
		return null
	var node: Variant = actor_ref.get_ref()
	if node == null or not is_instance_valid(node) or (node as Node).is_queued_for_deletion():
		return null
	return node as Node


static func _prop_float(obj: Object, prop: StringName) -> float:
	var val: Variant = obj.get(prop)
	return float(val) if (val is float or val is int) else 0.0


static func _prop_int(obj: Object, prop: StringName) -> int:
	var val: Variant = obj.get(prop)
	return int(val) if (val is int or val is float) else 0


func has_active_cues() -> bool:
	var actor := _actor()
	if actor == null or actor.get("dying") == true:
		return false
	if actor.has_method("world_residency_active") and not actor.world_residency_active():
		return false
	return _prop_float(actor, &"salt_mark_timer") > 0.0 \
		or _prop_float(actor, &"snare_timer") > 0.0 \
		or _prop_float(actor, &"trip_timer") > 0.0 \
		or _prop_float(actor, &"interference_timer") > 0.0 \
		or _prop_float(actor, &"lure_timer") > 0.0 \
		or _prop_float(actor, &"poise_timer") > 0.0 \
		or _salt_burst_timer > 0.0


func is_within_viewport(margin: float = VIEWPORT_CULL_MARGIN) -> bool:
	if not is_inside_tree():
		return true
	var vp := get_viewport()
	if vp == null:
		return true
	var vp_rect := vp.get_visible_rect()
	if vp_rect.size.x <= 1.0 or vp_rect.size.y <= 1.0:
		return true
	var screen_pos := get_global_transform_with_canvas().origin
	return vp_rect.grow(margin).has_point(screen_pos)


func _sync_visibility() -> void:
	var active := has_active_cues()
	visible = active
	_last_active = active
	set_process(active)
	if active:
		queue_redraw()


func _process(delta: float) -> void:
	var actor := _actor()
	if actor == null or actor.get("dying") == true or (actor.has_method("world_residency_active") and not actor.world_residency_active()):
		if visible or _last_active:
			visible = false
			_last_active = false
			queue_redraw()
		set_process(false)
		return
	if actor.get("combat_visuals_paused") == true:
		return
	var step := maxf(0.0, delta)
	if _salt_burst_timer > 0.0:
		_salt_burst_timer = maxf(0.0, _salt_burst_timer - step)
	if _salt_extend_flash > 0.0:
		_salt_extend_flash = maxf(0.0, _salt_extend_flash - step)
	var active := has_active_cues()
	if not active:
		if visible or _last_active:
			visible = false
			_last_active = false
			queue_redraw()
		set_process(false)
		return
	visible = true
	_last_active = true
	_clock += step
	queue_redraw()


func _draw_diamond(center: Vector2, rx: float, ry: float, angle: float, fill: Color) -> void:
	_quad[0] = center + Vector2(0.0, -ry).rotated(angle)
	_quad[1] = center + Vector2(rx, 0.0).rotated(angle)
	_quad[2] = center + Vector2(0.0, ry).rotated(angle)
	_quad[3] = center + Vector2(-rx, 0.0).rotated(angle)
	draw_colored_polygon(_quad, fill)
	_last_primitive_count += 1


func _draw() -> void:
	_last_primitive_count = 0
	_culled_last_draw = false
	_last_drawn_families.clear()
	if not has_active_cues():
		return
	var actor := _actor()
	if actor == null:
		return
	var is_boss: bool = actor.get("is_boss") == true
	var cull_margin := BOSS_VIEWPORT_CULL_MARGIN if is_boss else VIEWPORT_CULL_MARGIN
	if not is_within_viewport(cull_margin):
		_culled_last_draw = true
		return
	var reduced := is_inside_tree() and CONTACT_ART.reduced_for(get_tree())
	var alpha_scale := 0.68 if reduced else 1.0
	var box_size: Vector2 = actor.get("hurtbox_size") if actor.get("hurtbox_size") is Vector2 else Vector2.ZERO
	var box_offset: Vector2 = actor.get("hurtbox_offset") if actor.get("hurtbox_offset") is Vector2 else Vector2.ZERO
	if box_size == Vector2.ZERO:
		box_size = Vector2(142.0, 144.0) if is_boss else Vector2(58.0, 56.0)
	if box_offset == Vector2.ZERO:
		box_offset = Vector2(0.0, -40.0) if is_boss else Vector2(0.0, -18.0)
	var half_w := maxf(18.0, box_size.x * 0.48)
	var half_h := maxf(20.0, box_size.y * 0.48)
	var top_anchor := Vector2(box_offset.x, box_offset.y - half_h - 12.0)
	var ink := Color(INK_OUTLINE, INK_OUTLINE.a * alpha_scale)

	# 1. Salt Oath Crown: multi-faceted crystalline diamond crown overhead with refractive inner facet.
	var salt_timer := _prop_float(actor, &"salt_mark_timer")
	if salt_timer > 0.0:
		_last_drawn_families.append(&"salt_mark")
		var extended: bool = actor.get("salt_mark_extended") == true
		var angle := 0.0 if reduced else sin(_clock * 2.4) * 0.18
		var pulse := 1.0 if reduced else (1.0 + 0.08 * sin(_clock * 6.0))
		var radius := (10.5 if is_boss else 8.2) * pulse
		var fade := alpha_scale * clampf(salt_timer / 0.35, 0.38, 1.0)
		var fill := SALT_EXTENDED_GOLD if extended else SALT_PALE
		fill.a *= fade
		var facet := SALT_EXTENDED_FACET if extended else SALT_FACET
		facet.a *= fade
		_draw_diamond(top_anchor, radius * 0.72, radius, angle, fill)
		_closed4[0] = _quad[0]
		_closed4[1] = _quad[1]
		_closed4[2] = _quad[2]
		_closed4[3] = _quad[3]
		_closed4[4] = _quad[0]
		draw_polyline(_closed4, ink, 1.3, false)
		_last_primitive_count += 1
		# Inner refractive crystal facet shifted slightly upper-left.
		var inner_center := top_anchor + Vector2(-radius * 0.10, -radius * 0.14).rotated(angle)
		_draw_diamond(inner_center, radius * 0.34, radius * 0.50, angle, facet)
		# Diadem crown side-prongs flanking the diamond base.
		var prong_span := radius * 1.15
		_poly3[0] = top_anchor + Vector2(-prong_span, radius * 0.18).rotated(angle)
		_poly3[1] = top_anchor + Vector2(0.0, radius * 0.72).rotated(angle)
		_poly3[2] = top_anchor + Vector2(prong_span, radius * 0.18).rotated(angle)
		draw_polyline(_poly3, Color(fill.r, fill.g, fill.b, fill.a * 0.92), 1.5, false)
		_last_primitive_count += 1
		if extended and _salt_extend_flash > 0.0 and not reduced:
			var ring_t := 1.0 - _salt_extend_flash / 0.35
			draw_arc(top_anchor, radius + ring_t * 11.0, 0.0, TAU, 16, Color(SALT_EXTENDED_GOLD, (1.0 - ring_t) * 0.88), 1.7, false)
			_last_primitive_count += 1

	# 1b. Salt Oath Shatter Burst: radially shattering faceted crystal splinters on consume.
	if _salt_burst_timer > 0.0:
		_last_drawn_families.append(&"salt_burst")
		var burst_t := 1.0 - _salt_burst_timer / 0.24
		var burst_alpha := (1.0 - burst_t) * 0.92 * alpha_scale
		var spread := 5.5 + burst_t * 18.0
		var shard_col := Color(SALT_EXTENDED_FACET, burst_alpha)
		for i in range(4):
			var dir_ang := PI * 0.25 + float(i) * PI * 0.5 + (0.0 if reduced else burst_t * 0.45)
			var dir := Vector2.from_angle(dir_ang)
			var p := top_anchor + dir * spread
			var sz := lerpf(4.2, 1.8, burst_t)
			_draw_diamond(p, sz * 0.52, sz * 1.35, dir_ang + PI * 0.5, shard_col)

	# 2. Snare: taut cross-woven crimson-gold binding threads & tension knots around mid-body.
	var snare_timer := _prop_float(actor, &"snare_timer")
	if snare_timer > 0.0:
		_last_drawn_families.append(&"snare")
		var bind_center := Vector2(box_offset.x, box_offset.y + half_h * 0.12)
		var span_x := minf(half_w * 0.92, 36.0 if is_boss else 25.0)
		var span_y := 10.0 if is_boss else 7.5
		var jitter := 0.0 if reduced else sin(_clock * 16.0) * 0.9
		var crimson := Color(SNARE_CRIMSON, SNARE_CRIMSON.a * alpha_scale)
		var gold := Color(SNARE_GOLD, SNARE_GOLD.a * alpha_scale)
		draw_line(bind_center + Vector2(-span_x, -span_y + jitter), bind_center + Vector2(span_x, span_y - jitter), crimson, 2.3, false)
		draw_line(bind_center + Vector2(-span_x, span_y - jitter), bind_center + Vector2(span_x, -span_y + jitter), crimson, 2.3, false)
		draw_line(bind_center + Vector2(-span_x * 0.78, -span_y * 0.68), bind_center + Vector2(span_x * 0.78, span_y * 0.68), gold, 1.1, false)
		draw_line(bind_center + Vector2(-span_x * 0.78, span_y * 0.68), bind_center + Vector2(span_x * 0.78, -span_y * 0.68), gold, 1.1, false)
		_last_primitive_count += 4
		_draw_diamond(bind_center, 4.2, 3.6, 0.0, gold)
		_closed4[0] = _quad[0]
		_closed4[1] = _quad[1]
		_closed4[2] = _quad[2]
		_closed4[3] = _quad[3]
		_closed4[4] = _quad[0]
		draw_polyline(_closed4, ink, 1.1, false)
		_last_primitive_count += 1

	# 3. Trip: low forged ankle-snare barbs & grounding thread pins near feet.
	var trip_timer := _prop_float(actor, &"trip_timer")
	if trip_timer > 0.0:
		_last_drawn_families.append(&"trip")
		var ankle_y := box_offset.y + half_h * 0.76
		var ankle_span := minf(half_w * 0.88, 34.0 if is_boss else 22.0)
		var barb_col := Color(TRIP_BRONZE, TRIP_BRONZE.a * alpha_scale)
		var pin_col := Color(TRIP_IRON, TRIP_IRON.a * alpha_scale)
		var cord_col := Color(TRIP_CORD, TRIP_CORD.a * alpha_scale)
		draw_line(Vector2(box_offset.x - ankle_span, ankle_y), Vector2(box_offset.x + ankle_span, ankle_y), cord_col, 2.0, false)
		_last_primitive_count += 1
		for side: float in [-1.0, 1.0]:
			var ax: float = box_offset.x + side * (ankle_span * 0.84)
			# Inward-biting forged ankle barb wedge.
			_tri[0] = Vector2(ax - side * 5.8, ankle_y - 3.6)
			_tri[1] = Vector2(ax + side * 2.4, ankle_y - 6.8)
			_tri[2] = Vector2(ax + side * 1.4, ankle_y + 1.2)
			draw_colored_polygon(_tri, barb_col)
			# Grounding pin stake driven into floor.
			draw_line(Vector2(ax + side * 2.2, ankle_y - 4.5), Vector2(ax + side * 4.0, ankle_y + 5.8), pin_col, 2.0, false)
			_last_primitive_count += 2

	# 4. Interference: disrupted bronze bell-wave static crescents around upper head.
	var fog_timer := _prop_float(actor, &"interference_timer")
	if fog_timer > 0.0:
		_last_drawn_families.append(&"interference")
		var head_center := Vector2(box_offset.x, box_offset.y - half_h * 0.44)
		var fog_r := minf(half_w * 0.82, 24.0)
		var drift := 0.0 if reduced else _clock * 2.4
		var fade := alpha_scale * clampf(fog_timer / 0.4, 0.38, 1.0)
		var bronze_wave := Color(INTERFERENCE_BRONZE, INTERFERENCE_BRONZE.a * fade)
		var mist := Color(FOG_MIST, FOG_MIST.a * fade)
		draw_arc(head_center, fog_r, drift, drift + PI * 0.74, 12, bronze_wave, 1.9, false)
		draw_arc(head_center, fog_r + 3.6, drift + PI * 1.08, drift + PI * 1.76, 12, mist, 1.5, false)
		_last_primitive_count += 2
		for tick_i in range(3):
			var tick_ang := drift + float(tick_i) * (TAU / 3.0) + (0.0 if reduced else sin(_clock * 12.0 + float(tick_i)) * 0.14)
			var radial := Vector2.from_angle(tick_ang)
			var tangent := Vector2(-radial.y, radial.x)
			var p_in := head_center + radial * (fog_r - 2.6) - tangent * 1.4
			var p_out := head_center + radial * (fog_r + 5.4) + tangent * 1.8
			draw_line(p_in, p_out, bronze_wave, 1.4, false)
			_last_primitive_count += 1

	# 5. Lure: swaying golden chime pendulum & concentric acoustic lure ripples.
	var lure_timer := _prop_float(actor, &"lure_timer")
	if lure_timer > 0.0:
		_last_drawn_families.append(&"lure")
		var lure_pos: Vector2 = actor.get("lure_position") if actor.get("lure_position") is Vector2 else Vector2.ZERO
		var to_lure := signf(lure_pos.x - (actor as Node2D).global_position.x)
		if to_lure == 0.0:
			var actor_dir := _prop_int(actor, &"direction")
			to_lure = float(actor_dir) if actor_dir != 0 else 1.0
		var pivot := Vector2(box_offset.x + to_lure * (half_w * 0.42), top_anchor.y - 6.0)
		var sway := 0.0 if reduced else sin(_clock * 5.2) * 0.34
		var pend_len := 10.5
		var bob := pivot + Vector2(sin(sway) * pend_len, cos(sway) * pend_len)
		draw_line(pivot, bob, Color(LURE_BRONZE, LURE_BRONZE.a * alpha_scale), 1.4, false)
		_last_primitive_count += 1
		_draw_diamond(bob, 3.6, 4.4, -sway, Color(LURE_GOLD, LURE_GOLD.a * alpha_scale))
		var base_angle := 0.0 if to_lure > 0.0 else PI
		var wave_phase := 0.0 if reduced else fposmod(_clock * 2.4, 1.0)
		for ring_i in range(3):
			var phase := fposmod(wave_phase + float(ring_i) / 3.0, 1.0)
			var r := 6.5 + phase * 13.5
			var c := Color(LURE_GOLD, LURE_GOLD.a * (1.0 - phase * 0.68) * alpha_scale)
			draw_arc(bob, r, base_angle - 0.62, base_angle + 0.62, 10, c, 1.6, false)
			_last_primitive_count += 1

	# 6. Poise: notched crown-poise stress arc around shoulders brightening toward stagger threshold.
	var poise_timer := _prop_float(actor, &"poise_timer")
	if poise_timer > 0.0:
		_last_drawn_families.append(&"poise")
		var stress := clampf(_prop_float(actor, &"boss_stagger_meter"), 0.0, 1.0)
		var shimmer := 1.0 if reduced else (0.80 + 0.20 * sin(_clock * (9.0 + stress * 8.0)))
		var poise_col := POISE_GOLD.lerp(POISE_HOT, stress)
		poise_col.a *= shimmer * alpha_scale
		var crown_center := Vector2(box_offset.x, box_offset.y - half_h * 0.10)
		var crown_r := minf(half_w + 8.0, 44.0 if is_boss else 28.0)
		var arc_half := 0.88
		draw_arc(crown_center, crown_r, -PI * 0.5 - arc_half, -PI * 0.5 + arc_half, 14, Color(POISE_BASE, POISE_BASE.a * alpha_scale), 3.0, false)
		var fill_half := lerpf(0.28, arc_half, clampf(0.25 + stress * 0.75, 0.0, 1.0))
		draw_arc(crown_center, crown_r, -PI * 0.5 - fill_half, -PI * 0.5 + fill_half, 14, poise_col, lerpf(1.8, 2.9, stress), false)
		_last_primitive_count += 2
		# Apex crown notch diamond brightening with stagger buildup.
		var apex := crown_center + Vector2(0.0, -crown_r)
		_draw_diamond(apex, 3.0 + stress * 1.4, 4.2 + stress * 1.4, 0.0, poise_col)
		# Notched shoulder stress chevrons flanking outer shoulders.
		var shoulder_x := half_w + 5.5
		var shoulder_y := box_offset.y - half_h * 0.14
		for side: float in [-1.0, 1.0]:
			var sx: float = box_offset.x + side * shoulder_x
			_poly3[0] = Vector2(sx - side * 4.2, shoulder_y - 6.8)
			_poly3[1] = Vector2(sx + side * 3.6, shoulder_y)
			_poly3[2] = Vector2(sx - side * 4.2, shoulder_y + 6.8)
			draw_polyline(_poly3, poise_col, lerpf(1.8, 2.6, stress), false)
			_last_primitive_count += 1
