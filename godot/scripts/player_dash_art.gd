extends RefCounted
## The delivered ribbon is the existing dash-end burst. Current-pose ghosts stay original.
const POLICY := preload("res://scripts/combat_visual_policy.gd")
const ATLAS := preload("res://assets/vfx/player_dash/player_dash.png")
const MAX_DELTA := 0.032
const DURATION := 0.20
const CREST_PALETTES := {
	"crimson": {
		"primary": Color(0.96, 0.28, 0.35, 0.90),
		"accent": Color(0.99, 0.84, 0.46, 0.94),
		"glow": Color(0.95, 0.34, 0.38, 0.34),
	},
	"bell": {
		"primary": Color(0.88, 0.65, 0.30, 0.88),
		"accent": Color(1.0, 0.88, 0.54, 0.94),
		"glow": Color(0.92, 0.72, 0.34, 0.32),
	},
	"salt": {
		"primary": Color(0.82, 0.91, 0.96, 0.88),
		"accent": Color(0.98, 0.96, 0.90, 0.94),
		"glow": Color(0.76, 0.88, 0.95, 0.32),
	},
}
const MOTE_T := [0.22, 0.52, 0.78]
const MOTE_Y := [-8.5, 7.2, -4.2]
const MOTE_R := [3.4, 2.8, 2.3]

static func resolve_crest(player: Node) -> String:
	if not is_instance_valid(player):
		return "crimson"
	var build_sys: Variant = player.get("build_system")
	if build_sys != null:
		var state: Variant = build_sys.get("state")
		if state is Dictionary:
			var raw := String((state as Dictionary).get("crest", ""))
			if CREST_PALETTES.has(raw):
				return raw
	var profile: Variant = player.get("build_profile")
	if profile is Dictionary:
		var raw_profile := String((profile as Dictionary).get("crest_id", ""))
		if CREST_PALETTES.has(raw_profile):
			return raw_profile
	return "crimson"

static func clear(player: Node) -> void:
	if not player.is_inside_tree():
		return
	for node in player.get_tree().get_nodes_in_group(POLICY.SECONDARY_GROUP):
		if node.has_meta("player_dash_art") and node.owner_ref.get_ref() == player:
			node.visible = false
			node.queue_free()

static func finished(player: Node2D) -> Node2D:
	if not player.dash_unlocked or player.hp <= 0 or player.death_timer > 0:
		return null
	var from: Vector2 = player.dash_start_position + Vector2(0, -34)
	var to: Vector2 = player.global_position + Vector2(0, -34)
	if from.distance_to(to) < 24:
		return null
	clear(player)
	var node := Ribbon.new()
	node.name = "PlayerDashRibbon"
	node.set_meta("player_dash_art", true)
	node.owner_ref = weakref(player)
	node.length = from.distance_to(to)
	node.from = from
	node.to = to
	node.crest_id = resolve_crest(player)
	node.z_index = 56
	node.reduced = not bool(player.get_meta("accessibility", {}).get("flash_enabled", true))
	node.frame = 3 if node.reduced else 0
	node.opacity = 0.35 if node.reduced else 0.8
	if not POLICY.attach_secondary(player.get_parent(), node, &"motion", player):
		return null
	node.global_position = (from + to) / 2.0
	node.global_rotation = (to - from).angle()
	return node

class Ribbon extends Node2D:
	var owner_ref: WeakRef
	var length := 0.0
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	var crest_id := "crimson"
	var age := 0.0
	var sampled := false
	var frame := 0
	var reduced := false
	var opacity := 0.8

	func _process(delta: float) -> void:
		var player: Node = owner_ref.get_ref()
		if not is_instance_valid(player) or player.is_queued_for_deletion() or player.death_timer > 0 or player.hurt_timer > 0 or player.ui_input_locked:
			visible = false
			queue_free()
			return
		if sampled:
			if is_finite(delta):
				age += minf(maxf(0.0, delta), MAX_DELTA)
		else:
			sampled = true
		if age >= DURATION:
			visible = false
			queue_free()
			return
		reduced = not bool(player.get_meta("accessibility", {}).get("flash_enabled", true))
		frame = 3 if reduced else mini(5, int(age * 6.0 / DURATION))
		opacity = (0.35 if reduced else 0.8) * clampf((DURATION - age) / 0.05, 0.0, 1.0)
		queue_redraw()

	func _draw() -> void:
		var progress := clampf(age / DURATION, 0.0, 1.0)
		draw_texture_rect_region(
			ATLAS,
			Rect2(-length * 0.5 + length * progress, -32.0, length * (1.0 - progress), 64.0),
			Rect2(frame * 256, 0, 256, 128),
			Color(1.0, 1.0, 1.0, opacity)
		)
		if length <= 1.0 or opacity <= 0.005:
			return
		var palette: Dictionary = CREST_PALETTES.get(crest_id, CREST_PALETTES["crimson"])
		var primary: Color = palette["primary"]
		var accent: Color = palette["accent"]
		var glow: Color = palette["glow"]
		var half := length * 0.5
		var tail_x := -half + length * progress
		var tip_x := half
		var span := maxf(4.0, tip_x - tail_x)
		if reduced:
			draw_line(
				Vector2(tail_x, 0.0),
				Vector2(tip_x, 0.0),
				Color(primary.r, primary.g, primary.b, opacity * 0.55),
				1.6
			)
			return
		# Crest-tinted aerodynamic slipstream wash tapering toward +length * 0.5.
		var wash_half := 13.5 * (1.0 - progress * 0.35)
		draw_colored_polygon(
			PackedVector2Array([
				Vector2(tail_x, -wash_half),
				Vector2(tip_x, -2.0),
				Vector2(tip_x, 2.0),
				Vector2(tail_x, wash_half),
			]),
			Color(glow.r, glow.g, glow.b, glow.a * opacity * 1.45)
		)
		# Aerodynamic departure V-chevron anchored near -length * 0.5.
		var chev_alpha := clampf(1.0 - progress * 1.25, 0.0, 1.0) * opacity
		if chev_alpha > 0.02:
			var chev_x := lerpf(-half, tail_x, 0.30)
			var wing_x := minf(tip_x - 2.0, chev_x + minf(18.0, length * 0.18))
			var wing_y := 16.5 * (1.0 - progress * 0.35)
			var c_outer := Color(primary.r, primary.g, primary.b, primary.a * chev_alpha)
			var c_inner := Color(accent.r, accent.g, accent.b, accent.a * chev_alpha * 0.92)
			draw_line(Vector2(wing_x, -wing_y), Vector2(chev_x, 0.0), c_outer, 2.4)
			draw_line(Vector2(wing_x, wing_y), Vector2(chev_x, 0.0), c_outer, 2.4)
			draw_line(Vector2(wing_x - 3.0, -wing_y * 0.58), Vector2(chev_x + 3.5, 0.0), c_inner, 1.5)
			draw_line(Vector2(wing_x - 3.0, wing_y * 0.58), Vector2(chev_x + 3.5, 0.0), c_inner, 1.5)
		# Twin tapering needle-wake threads converging toward +length * 0.5.
		var thread_col := Color(primary.r, primary.g, primary.b, primary.a * opacity * 0.92)
		for side in [-1.0, 1.0]:
			var pts := PackedVector2Array()
			for idx in range(5):
				var t := float(idx) / 4.0
				var px := lerpf(tail_x, tip_x, t)
				var taper := pow(1.0 - t, 1.2) * (1.0 - progress * 0.32)
				var wave := sin(t * PI * 1.5 + progress * 4.2) * 1.6 * (1.0 - t)
				pts.append(Vector2(px, float(side) * (12.0 * taper + wave)))
			draw_polyline(pts, thread_col, 2.0)
		draw_line(
			Vector2(lerpf(tail_x, tip_x, 0.10), 0.0),
			Vector2(tip_x, 0.0),
			Color(accent.r, accent.g, accent.b, accent.a * opacity * 0.95),
			1.6
		)
		var dart_len := minf(12.0, span * 0.35)
		var dart_half := 3.2 * (1.0 - progress * 0.40)
		draw_colored_polygon(
			PackedVector2Array([
				Vector2(tip_x + 3.0, 0.0),
				Vector2(tip_x - dart_len, -dart_half),
				Vector2(tip_x - dart_len * 0.55, 0.0),
				Vector2(tip_x - dart_len, dart_half),
			]),
			Color(accent.r, accent.g, accent.b, accent.a * opacity * 0.90)
		)
		# 3 micro silk-ember motes drifting along the slipstream.
		var mote_alpha := clampf(1.0 - progress * 0.85, 0.0, 1.0) * opacity
		if mote_alpha > 0.02:
			var glow_col := Color(glow.r, glow.g, glow.b, glow.a * mote_alpha * 1.35)
			var core_col := Color(accent.r, accent.g, accent.b, accent.a * mote_alpha)
			for i in range(3):
				var mt := clampf(float(MOTE_T[i]) + progress * 0.22, 0.05, 0.96)
				var mx := lerpf(tail_x, tip_x, mt)
				var my := float(MOTE_Y[i]) * (1.0 - mt * 0.55) * (1.0 - progress * 0.25)
				var mr := float(MOTE_R[i]) * (1.0 - progress * 0.45)
				var gx := mr * 1.85
				var gy := mr * 1.15
				draw_colored_polygon(
					PackedVector2Array([
						Vector2(mx + gx, my),
						Vector2(mx, my - gy),
						Vector2(mx - gx, my),
						Vector2(mx, my + gy),
					]),
					glow_col
				)
				var cx := mr * 1.20
				var cy := mr * 0.65
				draw_colored_polygon(
					PackedVector2Array([
						Vector2(mx + cx, my),
						Vector2(mx, my - cy),
						Vector2(mx - cx, my),
						Vector2(mx, my + cy),
					]),
					core_col
				)
