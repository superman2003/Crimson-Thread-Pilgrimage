extends Node2D
## Original 《绯线巡礼》 vertical & ecological traversal mechanisms for Ch03 Saltwhite Archive
## and Ch04 Broken-String Greenhouse.
##
## Strictly non-damaging kinetic & botanical traversal mechanics:
##   - "sliding_bookcase" (Ch03): Brass-railed grand archive bookcase (AnimatableBody2D)
##     that glides smoothly along its toothed rack-rail when struck sideways by the player's
##     needle, emitting pulley friction SFX and salt-crystal sparks to expose vertical shafts
##     and stepped folio ledges.
##   - "counterweight_scale" (Ch03): Twin-pan brass counterweight balance lift where
##     standing on one pan depresses it while taut linked chains simultaneously elevate the
##     opposite pan for vertical climbing puzzles.
##   - "bloom_bud_platform" (Ch04): Closed crimson-silk bud that unfurls 0.15s after
##     taking a player slash / downslash / flying needle hit into a 110px-wide petal
##     standing platform for 3.5s, with a clear pre-wilt tremor petal-curl cue and active
##     CollisionShape2D support (never enters "pogo_surface" or "hazard").
##   - "silk_catapult" (Ch04): Taut giant harp-string catapult cord anchored by carved
##     bone-and-bronze tuning pegs that rings with harmonic overtones on contact or slash
##     pluck and launches the player skyward.

const CONTAINER_NAME := "ArchiveGreenhouseGimmicks"
const GROUP_ALL := "archive_greenhouse_gimmick"
const GROUP_BOOKCASE := "sliding_bookcase"
const GROUP_SCALE := "counterweight_scale"
const GROUP_BLOOM_BUD := "bloom_bud_platform"
const GROUP_CATAPULT := "silk_catapult"
const DRAW_CULL_MARGIN := 260.0

const LEVEL_HOST := preload("res://scripts/level_host.gd")
const LEVEL_AUDIO := preload("res://scripts/level_audio.gd")
const PLATFORM_BODY := preload("res://scripts/world_platform_body.gd")
const DECORATIVE_MOTION := preload("res://scripts/decorative_motion.gd")
const GIMMICK_ART := preload("res://scripts/world_gimmick_art.gd")

const ALLOWED_THEMES := {
	"salt_archive": true,
	"string_greenhouse": true,
}

# Palette constants — Saltwhite Archive (brass, ash-wood, vellum, salt crystal)
const ARCHIVE_INK := Color(0.12, 0.10, 0.15, 0.97)
const ARCHIVE_WOOD_DARK := Color(0.24, 0.19, 0.20, 0.96)
const ARCHIVE_WOOD_MID := Color(0.39, 0.32, 0.30, 0.95)
const ARCHIVE_WOOD_LIGHT := Color(0.54, 0.45, 0.40, 0.94)
const ARCHIVE_VELLUM := Color(0.86, 0.82, 0.72, 0.94)
const ARCHIVE_SALT := Color(0.95, 0.94, 0.90, 0.92)
const ARCHIVE_CRIMSON := Color(0.74, 0.23, 0.29, 0.94)
const ARCHIVE_WAX_BRIGHT := Color(0.90, 0.34, 0.38, 0.95)
const BRASS_DARK := Color(0.40, 0.32, 0.19, 0.96)
const BRASS_MID := Color(0.72, 0.58, 0.32, 0.96)
const BRASS_SPEC := Color(0.96, 0.85, 0.56, 0.94)
const ARCHIVE_SPARK := Color(0.99, 0.92, 0.72, 0.95)

# Palette constants — Broken-String Greenhouse (bark, bone, moss-bronze, crimson silk, amber vein)
const GREEN_INK := Color(0.08, 0.13, 0.10, 0.97)
const BARK_DARK := Color(0.23, 0.19, 0.13, 0.96)
const BARK_MID := Color(0.39, 0.33, 0.21, 0.95)
const BONE_IVORY := Color(0.90, 0.86, 0.77, 0.95)
const BONE_SHADE := Color(0.68, 0.62, 0.53, 0.94)
const CALYX_DEEP := Color(0.18, 0.33, 0.21, 0.95)
const STEM_GREEN := Color(0.30, 0.48, 0.31, 0.95)
const LEAF_HIGHLIGHT := Color(0.56, 0.74, 0.45, 0.90)
const SILK_DEEP := Color(0.56, 0.14, 0.23, 0.96)
const SILK_PETAL := Color(0.86, 0.28, 0.39, 0.96)
const SILK_BLUSH := Color(0.97, 0.71, 0.75, 0.94)
const SILK_WILT := Color(0.54, 0.34, 0.28, 0.92)
const AMBER_VEIN := Color(0.95, 0.74, 0.36, 0.86)
const POLLEN_GOLD := Color(0.98, 0.86, 0.48, 0.94)
const DEWDROP_CORE := Color(1.0, 0.97, 0.84, 0.96)
const HARP_CORD := Color(0.95, 0.52, 0.56, 0.96)
const HARP_GLOW := Color(0.98, 0.88, 0.62, 0.48)

var theme_id: String = ""
var _prev_attack_timer: float = 0.0
var _prev_attack_name: StringName = &""
var _swing_serial: int = 0
var _prev_grapple_anchor_id: int = 0
var _standalone_anchors: Array[Node2D] = []


static func attach(region_parent: Node2D, config: Dictionary, region_theme_id: String) -> Node2D:
	if not is_instance_valid(region_parent):
		return null
	var resolved_theme := region_theme_id
	if resolved_theme.is_empty():
		var cid := String(config.get("id", ""))
		if cid.contains("saltwhite_archive"):
			resolved_theme = "salt_archive"
		elif cid.contains("broken_string_greenhouse"):
			resolved_theme = "string_greenhouse"
	if not ALLOWED_THEMES.has(resolved_theme):
		return null
	var existing := region_parent.get_node_or_null(CONTAINER_NAME) as Node2D
	if existing != null:
		return existing
	var raw_gimmicks: Variant = config.get("archive_greenhouse_gimmicks", [])
	var raw_anchors: Variant = config.get("grapple_anchors", [])
	var has_gimmicks := raw_gimmicks is Array and not (raw_gimmicks as Array).is_empty()
	var has_anchors := raw_anchors is Array and not (raw_anchors as Array).is_empty()
	if not has_gimmicks and not has_anchors:
		return null
	var container := new()
	container.name = CONTAINER_NAME
	container.theme_id = resolved_theme
	region_parent.add_child(container)
	container.configure(region_parent, config, resolved_theme)
	return container


func _ready() -> void:
	set_process(true)
	set_physics_process(true)
	process_physics_priority = 12


func _process(_delta: float) -> void:
	# Always track camera viewport entry/exit BEFORE any decorative-motion or pause early exit
	# so off-spawn rooms never remain invisible under reduced motion.
	for child in get_children():
		if is_instance_valid(child) and child.has_method("sync_viewport_visibility"):
			child.call("sync_viewport_visibility")


func configure(region_parent: Node2D, config: Dictionary, region_theme_id: String) -> void:
	theme_id = region_theme_id
	var host := LEVEL_HOST.of(region_parent)
	# Ensure authored grapple_anchors also spawn cleanly in standalone Main.tscn mode
	# (World mode already spawns them via level_region_build.gd:_world_grapple_anchor).
	if host == null or not bool(host.get("world_mode")):
		var anchors_data: Variant = config.get("grapple_anchors", [])
		if anchors_data is Array:
			for entry in anchors_data:
				if not (entry is Dictionary):
					continue
				var aid := String(entry.get("id", ""))
				if aid.is_empty() or region_parent.get_node_or_null(aid) != null:
					continue
				var pos := _vec2(entry.get("position", []), Vector2(NAN, NAN))
				if not pos.is_finite():
					continue
				var anchor := _build_standalone_grapple_anchor(aid, pos, String(entry.get("required_ability", "echo_hook")))
				region_parent.add_child(anchor)
				_standalone_anchors.append(anchor)

	var gimmicks_data: Variant = config.get("archive_greenhouse_gimmicks", [])
	if not (gimmicks_data is Array):
		return
	for idx in (gimmicks_data as Array).size():
		var item: Variant = gimmicks_data[idx]
		if not (item is Dictionary):
			continue
		var data := item as Dictionary
		var kind := String(data.get("kind", ""))
		var gid := String(data.get("id", "%s_%d" % [kind, idx]))
		var node: Node2D = null
		match kind:
			"sliding_bookcase":
				var bc := SlidingBookcase.new()
				bc.configure(gid, data)
				node = bc
			"counterweight_scale":
				var sc := CounterweightScale.new()
				sc.configure(gid, data)
				node = sc
			"bloom_bud_platform":
				var bud := BloomBudPlatform.new()
				bud.configure(gid, data)
				node = bud
			"silk_catapult":
				var cat := SilkCatapult.new()
				cat.configure(gid, data)
				node = cat
		if node != null:
			node.name = gid
			add_child(node)


static func _build_standalone_grapple_anchor(anchor_id: String, pos: Vector2, required_ability: String) -> Node2D:
	var anchor := Node2D.new()
	anchor.name = anchor_id
	anchor.position = pos
	anchor.set_meta("required_ability", required_ability)
	anchor.set_meta("grapple_enabled", false)
	anchor.add_to_group("grapple_anchor")
	var ring := Line2D.new()
	ring.name = "CopperGrappleRing"
	ring.width = 3.0
	ring.default_color = Color(0.80, 0.62, 0.30)
	for index in range(25):
		ring.add_point(Vector2.from_angle(TAU * float(index) / 24.0) * 13.0)
	anchor.add_child(ring)
	var chain := Line2D.new()
	chain.width = 2.0
	chain.default_color = Color(0.48, 0.43, 0.28)
	chain.add_point(Vector2(0.0, -45.0))
	chain.add_point(Vector2(0.0, -13.0))
	anchor.add_child(chain)
	return anchor


static func _vec2(raw: Variant, fallback: Vector2 = Vector2.ZERO) -> Vector2:
	if raw is Vector2:
		return raw
	if raw is Array and raw.size() >= 2:
		var v := Vector2(float(raw[0]), float(raw[1]))
		if v.is_finite():
			return v
	return fallback


static func _rect2(raw: Variant, fallback: Rect2 = Rect2()) -> Rect2:
	if raw is Rect2:
		return raw
	if raw is Array and raw.size() >= 4:
		var r := Rect2(float(raw[0]), float(raw[1]), float(raw[2]), float(raw[3]))
		if r.position.is_finite() and r.size.is_finite() and r.size.x > 0.0 and r.size.y > 0.0:
			return r
	return fallback


static func _is_bounds_onscreen(node: Node2D, local_bounds: Rect2, margin: float = DRAW_CULL_MARGIN) -> bool:
	if not is_instance_valid(node) or not node.is_inside_tree():
		return true
	var vp := node.get_viewport_rect()
	if not vp.has_area():
		return true
	var canvas := node.get_global_transform_with_canvas()
	if not canvas.is_finite():
		return true
	return vp.grow(margin).intersects(canvas * local_bounds)


static func _is_reduced_flash(node: Node) -> bool:
	if not is_instance_valid(node) or not node.is_inside_tree():
		return false
	var host := LEVEL_HOST.of(node)
	var player: Variant = host.get("player") if is_instance_valid(host) else null
	if player is Node and is_instance_valid(player):
		var acc: Variant = (player as Node).get_meta("accessibility", {})
		if acc is Dictionary:
			return not bool((acc as Dictionary).get("flash_enabled", true))
	for candidate in node.get_tree().get_nodes_in_group("player"):
		if is_instance_valid(candidate):
			var acc: Variant = candidate.get_meta("accessibility", {})
			if acc is Dictionary:
				return not bool((acc as Dictionary).get("flash_enabled", true))
			break
	return false


static func _draw_chain_links(canvas: CanvasItem, from_pt: Vector2, to_pt: Vector2, ink: Color, metal: Color, spec: Color, link_len: float = 13.0) -> void:
	var span := to_pt - from_pt
	var total := span.length()
	if total < 2.0:
		return
	var dir := span / total
	var count := maxi(2, int(round(total / maxf(7.0, link_len))))
	var step := total / float(count)
	for i in count:
		var a := from_pt + dir * (float(i) * step + 0.9)
		var b := from_pt + dir * (float(i + 1) * step - 0.9)
		canvas.draw_line(a, b, ink, 5.4 if (i % 2 == 0) else 3.6, false)
	for i in count:
		var a := from_pt + dir * (float(i) * step + 0.9)
		var b := from_pt + dir * (float(i + 1) * step - 0.9)
		if i % 2 == 0:
			canvas.draw_line(a, b, metal, 3.2, false)
			if step > 7.5:
				canvas.draw_line(a + dir * 2.2, b - dir * 2.2, ink, 1.4, false)
		else:
			canvas.draw_line(a, b, metal, 1.8, false)
	for i in count:
		var a := from_pt + dir * (float(i) * step + 1.2)
		canvas.draw_rect(Rect2(a - Vector2(0.9, 0.9), Vector2(1.8, 1.8)), spec)


static func _draw_flanged_wheel(canvas: CanvasItem, center: Vector2, radius: float, angle: float, ink: Color, brass_dark: Color, brass_mid: Color, brass_spec: Color) -> void:
	canvas.draw_circle(center, radius + 1.6, ink)
	canvas.draw_circle(center, radius, brass_dark)
	canvas.draw_arc(center, radius - 1.1, 0.0, TAU, 16, brass_mid, 2.0, false)
	canvas.draw_arc(center, radius - 1.3, -PI * 0.85, -PI * 0.15, 8, brass_spec, 1.3, false)
	canvas.draw_circle(center, radius * 0.62, ink)
	canvas.draw_circle(center, radius * 0.54, brass_dark.darkened(0.18))
	for s_i in 2:
		var dv := Vector2.from_angle(angle + float(s_i) * PI * 0.5) * (radius * 0.60)
		canvas.draw_line(center - dv, center + dv, brass_mid, 1.7, false)
	var hi := Vector2.from_angle(angle) * (radius * 0.52)
	canvas.draw_line(center - hi, center + hi, brass_spec, 1.0, false)
	canvas.draw_circle(center, maxf(2.0, radius * 0.25), ink)
	canvas.draw_circle(center, maxf(1.2, radius * 0.15), brass_spec)


static func play_gimmick_sfx(node: Node, audio_key: String, volume_db: float = -9.0, pitch_scale: float = 1.0) -> void:
	if not is_instance_valid(node) or not node.is_inside_tree():
		return
	var host := LEVEL_HOST.of(node)
	if not is_instance_valid(host) or not host.has_method("_should_autoplay_audio"):
		return
	if not bool(host._should_autoplay_audio()):
		return
	LEVEL_AUDIO.play_sfx(host, audio_key, volume_db, "", pitch_scale, 1)


func _resolve_player(host: Node) -> CharacterBody2D:
	if is_instance_valid(host):
		var p: Variant = host.get("player")
		if p is CharacterBody2D and is_instance_valid(p):
			return p as CharacterBody2D
	if is_inside_tree():
		for candidate in get_tree().get_nodes_in_group("player"):
			if candidate is CharacterBody2D and is_instance_valid(candidate):
				return candidate as CharacterBody2D
		var parent := get_parent()
		if is_instance_valid(parent):
			var sibling := parent.get_node_or_null("Player")
			if sibling is CharacterBody2D:
				return sibling as CharacterBody2D
	return null


func _is_paused_context(host: Node) -> bool:
	if not is_instance_valid(host):
		return false
	if host.get("world_loading") == true or host.get("chapter_transitioning") == true:
		return true
	var overlay: Variant = host.get("active_overlay")
	if overlay is String and not (overlay as String).is_empty():
		return true
	return false


func _sync_standalone_anchors(host: Node, player: CharacterBody2D) -> void:
	if _standalone_anchors.is_empty():
		return
	if is_instance_valid(host) and bool(host.get("world_mode")):
		return
	var hook_ready := false
	if is_instance_valid(player) and bool(player.get("thread_grapple_unlocked")):
		hook_ready = true
	elif is_instance_valid(host) and host.get("inventory_counts") is Dictionary:
		hook_ready = int((host.get("inventory_counts") as Dictionary).get("echo_hook", 0)) > 0
	for anchor in _standalone_anchors:
		if not is_instance_valid(anchor):
			continue
		anchor.set_meta("grapple_enabled", hook_ready)
		anchor.modulate = Color.WHITE if hook_ready else Color(0.50, 0.50, 0.50)


func _compute_player_attack_rect(player: CharacterBody2D) -> Rect2:
	var attack_shape := player.get("attack_shape") as CollisionShape2D
	if attack_shape == null or attack_shape.disabled:
		return Rect2()
	var rect := Rect2()
	if player.has_method("_attack_size") and player.has_method("_attack_center_offset"):
		var sz: Vector2 = player.call("_attack_size")
		var off: Vector2 = player.call("_attack_center_offset")
		if sz.x > 0.0 and sz.y > 0.0:
			rect = Rect2(player.global_position + off - sz * 0.5, sz)
	if attack_shape.shape is RectangleShape2D:
		var rsz: Vector2 = (attack_shape.shape as RectangleShape2D).size * attack_shape.global_scale.abs()
		if rsz.x > 0.0 and rsz.y > 0.0:
			var srect := Rect2(attack_shape.global_position - rsz * 0.5, rsz)
			rect = srect if not rect.has_area() else rect.merge(srect)
	return rect


func _poll_attacks(player: CharacterBody2D) -> void:
	# 1. Player melee / downslash / hook_throw active hitbox
	if is_instance_valid(player) and player.is_inside_tree():
		var atk_timer := float(player.get("attack_timer")) if player.get("attack_timer") != null else 0.0
		var raw_atk_name: Variant = player.get("current_attack")
		var atk_name: StringName = raw_atk_name if raw_atk_name is StringName else StringName(String(raw_atk_name) if raw_atk_name != null else "")
		if atk_timer > _prev_attack_timer + 0.001 or (atk_timer > 0.0 and atk_name != _prev_attack_name):
			_swing_serial += 1
		_prev_attack_timer = atk_timer
		_prev_attack_name = atk_name
		if atk_timer > 0.0:
			var attack_rect := _compute_player_attack_rect(player)
			if attack_rect.has_area():
				var raw_dir: Variant = player.get("current_attack_direction")
				var slash_dir: Vector2 = raw_dir if raw_dir is Vector2 else Vector2.ZERO
				if slash_dir.length_squared() < 0.01:
					var facing_val := float(player.get("facing")) if player.get("facing") != null else 1.0
					slash_dir = Vector2(signf(facing_val) if absf(facing_val) > 0.01 else 1.0, 0.0)
				var source_tag: StringName = &"flying_needle" if atk_name == &"hook_throw" else (&"downslash" if slash_dir.y > 0.5 else &"slash")
				for child in get_children():
					if not is_instance_valid(child) or not child.has_method("get_slash_rect") or not child.has_method("on_player_slash"):
						continue
					if int(child.get("_last_swing_serial")) == _swing_serial:
						continue
					var target_rect: Rect2 = child.call("get_slash_rect")
					if target_rect.has_area() and attack_rect.intersects(target_rect):
						child.set("_last_swing_serial", _swing_serial)
						child.call("on_player_slash", player, slash_dir, source_tag)

		# 2. Active grapple cord / flying needle tether passing through bud or harp string
		var grapple_t := float(player.get("grapple_timer")) if player.get("grapple_timer") != null else 0.0
		var anchor_obj: Variant = player.get("grapple_anchor")
		if grapple_t > 0.0 and anchor_obj is Node2D and is_instance_valid(anchor_obj):
			var aid := (anchor_obj as Node2D).get_instance_id()
			if aid != _prev_grapple_anchor_id:
				_prev_grapple_anchor_id = aid
				var seg_a := player.global_position + Vector2(0.0, -42.0)
				var seg_b := (anchor_obj as Node2D).global_position
				var dir_ab := (seg_b - seg_a).normalized()
				for child in get_children():
					if not is_instance_valid(child) or not child.has_method("get_slash_rect") or not child.has_method("on_player_slash"):
						continue
					var target_rect: Rect2 = child.call("get_slash_rect")
					if target_rect.has_area() and _segment_intersects_rect(seg_a, seg_b, target_rect):
						child.call("on_player_slash", player, dir_ab, &"flying_needle")
		else:
			_prev_grapple_anchor_id = 0

	# 3. Flying needle tools & thread projectiles ("player_combat_effect" group: tri_pin, pin, spear, thread_burst, etc.)
	if not is_inside_tree():
		return
	for eff in get_tree().get_nodes_in_group("player_combat_effect"):
		if not is_instance_valid(eff) or not (eff is Node2D) or eff.is_queued_for_deletion():
			continue
		if eff.get("cancelled") == true or not (eff as Node2D).is_visible_in_tree():
			continue
		var eff_node := eff as Node2D
		var eff_rect := Rect2(eff_node.global_position - Vector2(28.0, 22.0), Vector2(56.0, 44.0))
		var eff_dir_x := float(eff_node.get("direction")) if eff_node.get("direction") != null else 1.0
		var eff_dir := Vector2(signf(eff_dir_x) if absf(eff_dir_x) > 0.01 else 1.0, 0.0)
		var owner_p: Node = eff_node.get("owner_player") if eff_node.get("owner_player") is Node else player
		var hits: Dictionary = eff_node.get_meta(&"_archive_gimmick_hits", {}) if eff_node.has_meta(&"_archive_gimmick_hits") else {}
		var dirty := false
		for child in get_children():
			if not is_instance_valid(child) or not child.has_method("get_slash_rect") or not child.has_method("on_player_slash"):
				continue
			var cid := child.get_instance_id()
			if hits.has(cid):
				continue
			var target_rect: Rect2 = child.call("get_slash_rect")
			if target_rect.has_area() and eff_rect.intersects(target_rect):
				hits[cid] = true
				dirty = true
				child.call("on_player_slash", owner_p, eff_dir, &"flying_needle")
		if dirty:
			eff_node.set_meta(&"_archive_gimmick_hits", hits)


static func _segment_intersects_rect(a: Vector2, b: Vector2, rect: Rect2) -> bool:
	if rect.has_point(a) or rect.has_point(b):
		return true
	var tl := rect.position
	var tr := Vector2(rect.end.x, rect.position.y)
	var br := rect.end
	var bl := Vector2(rect.position.x, rect.end.y)
	return Geometry2D.segment_intersects_segment(a, b, tl, tr) != null \
		or Geometry2D.segment_intersects_segment(a, b, tr, br) != null \
		or Geometry2D.segment_intersects_segment(a, b, br, bl) != null \
		or Geometry2D.segment_intersects_segment(a, b, bl, tl) != null


func _physics_process(delta: float) -> void:
	if not is_finite(delta) or delta <= 0.0:
		return
	var host := LEVEL_HOST.of(self)
	if is_instance_valid(host) and not LEVEL_HOST.owns(host, self):
		return
	for child in get_children():
		if is_instance_valid(child) and child.has_method("sync_viewport_visibility"):
			child.call("sync_viewport_visibility")
	var player := _resolve_player(host)
	_sync_standalone_anchors(host, player)
	if _is_paused_context(host):
		return
	_poll_attacks(player)
	for child in get_children():
		if is_instance_valid(child) and child.has_method("step_gimmick"):
			child.call("step_gimmick", delta, player)


# ==============================================================================
# 1. Ch03 Saltwhite Archive — Brass-Railed Sliding Bookcase ("sliding_bookcase")
# ==============================================================================
class SlidingBookcase extends Node2D:
	const HOST_SCRIPT := preload("res://scripts/kinetic_archive_greenhouse.gd")

	var gimmick_id: String = ""
	var base_size: Vector2 = Vector2(124.0, 116.0)
	var slide_dx: float = -168.0
	var slide_speed: float = 285.0
	var step_side: int = 0
	var reversible: bool = false

	var current_dx: float = 0.0
	var target_dx: float = 0.0
	var slid: bool = false
	var moving: bool = false
	var strike_count: int = 0
	var shudder_timer: float = 0.0
	var _last_swing_serial: int = -1

	var body: AnimatableBody2D
	var main_shape: CollisionShape2D
	var step_shape: CollisionShape2D
	var salt_motes: Array[Dictionary] = []
	var last_draw_culled: bool = false
	var _last_onscreen: bool = false
	var _last_primitive_count: int = 0
	var last_art_draws: int = 0

	func _local_draw_bounds() -> Rect2:
		var track_left := minf(0.0, slide_dx) - 66.0
		var track_right := maxf(0.0, slide_dx) + base_size.x + 66.0
		return Rect2(track_left, -36.0, track_right - track_left, base_size.y + 56.0)

	func sync_viewport_visibility() -> void:
		var onscreen := HOST_SCRIPT._is_bounds_onscreen(self, _local_draw_bounds())
		if onscreen != _last_onscreen or (onscreen and last_draw_culled):
			_last_onscreen = onscreen
			queue_redraw()

	func configure(id_value: String, data: Dictionary) -> void:
		gimmick_id = id_value
		var rect := HOST_SCRIPT._rect2(data.get("rect", []), Rect2(0.0, 0.0, 124.0, 116.0))
		position = rect.position
		base_size = rect.size
		slide_dx = float(data.get("slide_dx", -168.0))
		slide_speed = maxf(60.0, float(data.get("slide_speed", 285.0)))
		step_side = clampi(int(data.get("step_side", 0)), -1, 1)
		reversible = bool(data.get("reversible", false))
		z_index = -1

	func _ready() -> void:
		add_to_group(HOST_SCRIPT.GROUP_ALL)
		add_to_group(HOST_SCRIPT.GROUP_BOOKCASE)
		body = AnimatableBody2D.new()
		body.name = "BookcaseBody"
		body.collision_layer = 1
		body.collision_mask = 0
		body.sync_to_physics = false
		body.position = base_size * 0.5
		body.set_meta("footstep_surface", "vellum_bridge")

		main_shape = CollisionShape2D.new()
		main_shape.name = "MainCollider"
		var rect_shape := RectangleShape2D.new()
		rect_shape.size = base_size
		main_shape.shape = rect_shape
		body.add_child(main_shape)

		if step_side != 0:
			step_shape = CollisionShape2D.new()
			step_shape.name = "BookStepCollider"
			var shelf := RectangleShape2D.new()
			shelf.size = Vector2(52.0, 14.0)
			step_shape.shape = shelf
			step_shape.one_way_collision = true
			step_shape.one_way_collision_margin = 3.0
			step_shape.position = Vector2(float(step_side) * (base_size.x * 0.5 + 24.0), 6.0)
			body.add_child(step_shape)

		add_child(body)
		queue_redraw()

	func get_slash_rect() -> Rect2:
		return Rect2(global_position + Vector2(current_dx, 0.0), base_size).grow(16.0)

	func current_world_rect() -> Rect2:
		return Rect2(global_position + Vector2(current_dx, 0.0), base_size)

	func on_player_slash(player: Node, slash_dir: Vector2, source: StringName = &"slash") -> bool:
		if absf(slash_dir.x) < 0.25 and source != &"flying_needle":
			return false
		strike_count += 1
		if not slid:
			slid = true
			target_dx = slide_dx
			moving = not is_equal_approx(current_dx, target_dx)
			_spawn_salt_motes(14, signf(slide_dx))
			HOST_SCRIPT.play_gimmick_sfx(self, "lever_latch", -9.0, 0.86)
			HOST_SCRIPT.play_gimmick_sfx(self, "door_open", -10.5, 0.80)
			queue_redraw()
			return true
		if reversible and absf(current_dx - slide_dx) < 2.0:
			slid = false
			target_dx = 0.0
			moving = true
			_spawn_salt_motes(10, -signf(slide_dx))
			HOST_SCRIPT.play_gimmick_sfx(self, "door_open", -10.5, 0.84)
			queue_redraw()
			return true
		shudder_timer = 0.16
		_spawn_salt_motes(6, signf(slash_dir.x) if absf(slash_dir.x) > 0.1 else 1.0)
		HOST_SCRIPT.play_gimmick_sfx(self, "lever_latch", -12.0, 1.15)
		if is_instance_valid(player):
			queue_redraw()
		return true

	func _spawn_salt_motes(count: int, dir_sign: float) -> void:
		for i in count:
			var u := float(i + 1) / float(maxi(1, count))
			var from_top := (i % 3) == 0
			var is_spark := (i % 3) == 1
			var spawn_pos := Vector2(
				current_dx + lerpf(10.0, base_size.x - 10.0, fmod(u * 1.73, 1.0)),
				-10.0 if from_top else base_size.y - 3.0
			)
			var vel := Vector2(
				dir_sign * ((38.0 if is_spark else 22.0) + float((i * 17) % 38)) + (float(i % 5) - 2.0) * 9.0,
				(18.0 + float((i * 11) % 24)) if from_top else -((24.0 if is_spark else 16.0) + float((i * 13) % 34))
			)
			salt_motes.append({
				"pos": spawn_pos,
				"vel": vel,
				"age": 0.0,
				"life": (0.28 if is_spark else 0.44) + float(i % 4) * 0.09,
				"r": (1.8 if is_spark else 1.6) + float(i % 3) * 0.7,
				"spark": is_spark,
			})
		if salt_motes.size() > 32:
			salt_motes = salt_motes.slice(salt_motes.size() - 32)

	func _is_rider_on_top(player: CharacterBody2D) -> bool:
		if not is_instance_valid(player):
			return false
		var top_rect := current_world_rect()
		if absf(player.global_position.y - top_rect.position.y) <= 9.0 \
				and player.global_position.x >= top_rect.position.x - 14.0 \
				and player.global_position.x <= top_rect.end.x + 14.0 \
				and player.velocity.y >= -6.0:
			return true
		if step_shape != null:
			var step_top_y := step_shape.global_position.y - 7.0
			if absf(player.global_position.y - step_top_y) <= 9.0 \
					and absf(player.global_position.x - step_shape.global_position.x) <= 36.0 \
					and player.velocity.y >= -6.0:
				return true
		return false

	func step_gimmick(delta: float, player: CharacterBody2D) -> void:
		var redraw := false
		if shudder_timer > 0.0:
			shudder_timer = maxf(0.0, shudder_timer - delta)
			redraw = true
		if moving and is_instance_valid(body):
			var next_dx := move_toward(current_dx, target_dx, slide_speed * delta)
			var step_x := next_dx - current_dx
			var riding := _is_rider_on_top(player)
			current_dx = next_dx
			body.position = base_size * 0.5 + Vector2(current_dx, 0.0)
			if is_instance_valid(player) and absf(step_x) > 0.0001:
				var motion := Vector2(step_x, 0.0)
				if riding:
					var already := body in player.get_collision_exceptions()
					if not already:
						player.add_collision_exception_with(body)
					var blocked := player.test_move(player.global_transform, motion)
					if not already:
						player.remove_collision_exception_with(body)
					if not blocked:
						player.global_position += motion
				else:
					# Prevent horizontal overlap if player stands right in front of the sliding case
					var p_box := Rect2(player.global_position - Vector2(17.0, 82.0), Vector2(34.0, 80.0))
					if p_box.intersects(current_world_rect()):
						var already := body in player.get_collision_exceptions()
						if not already:
							player.add_collision_exception_with(body)
						if not player.test_move(player.global_transform, motion):
							player.global_position += motion
						if not already:
							player.remove_collision_exception_with(body)
			if int(absf(current_dx) / 24.0) != int(absf(current_dx - step_x) / 24.0):
				_spawn_salt_motes(3, signf(step_x))
			if is_equal_approx(current_dx, target_dx):
				current_dx = target_dx
				body.position = base_size * 0.5 + Vector2(current_dx, 0.0)
				moving = false
				_spawn_salt_motes(8, signf(slide_dx))
				HOST_SCRIPT.play_gimmick_sfx(self, "lever_latch", -8.0, 1.12)
			redraw = true
		if not salt_motes.is_empty():
			var alive: Array[Dictionary] = []
			for m in salt_motes:
				var age := float(m.age) + delta
				if age < float(m.life):
					m.age = age
					m.pos = (m.pos as Vector2) + (m.vel as Vector2) * delta
					m.vel = (m.vel as Vector2) * exp(-2.4 * delta) + Vector2(0.0, 28.0 * delta)
					alive.append(m)
			salt_motes = alive
			redraw = true
		if redraw:
			queue_redraw()

	func _draw() -> void:
		var onscreen := HOST_SCRIPT._is_bounds_onscreen(self, _local_draw_bounds())
		_last_onscreen = onscreen
		if not onscreen:
			last_draw_culled = true
			_last_primitive_count = 0
			last_art_draws = 0
			return
		last_draw_culled = false
		last_art_draws = 0
		var prims := 0
		var reduced_flash := HOST_SCRIPT._is_reduced_flash(self)
		var track_left := minf(0.0, slide_dx) - 14.0
		var track_right := maxf(0.0, slide_dx) + base_size.x + 14.0
		var track_w := track_right - track_left

		# 1. Overhead brass pulley track, toothed rack-rail & stepped end-stops
		draw_rect(Rect2(track_left, -20.0, track_w, 12.0), HOST_SCRIPT.ARCHIVE_INK)
		draw_rect(Rect2(track_left + 2.0, -18.0, track_w - 4.0, 6.5), HOST_SCRIPT.BRASS_DARK)
		draw_line(Vector2(track_left + 3.0, -17.5), Vector2(track_right - 3.0, -17.5), HOST_SCRIPT.BRASS_SPEC, 1.6, false)
		prims += 3
		# Machined toothed rack-rail underside engaging carriage wheels
		var rack_x := track_left + 12.0
		while rack_x < track_right - 14.0:
			draw_rect(Rect2(rack_x, -11.5, 4.5, 3.8), HOST_SCRIPT.BRASS_MID)
			draw_rect(Rect2(rack_x + 4.5, -11.5, 4.5, 3.2), HOST_SCRIPT.ARCHIVE_INK)
			rack_x += 9.0
			prims += 2
		# Heavy brass pulley track end-stops with anchor brackets & bumper cushions
		for stop_idx in 2:
			var stop_x := (track_left + 5.0) if stop_idx == 0 else (track_right - 5.0)
			var inward := 1.0 if stop_idx == 0 else -1.0
			draw_rect(Rect2(stop_x - 6.0, -25.0, 12.0, 22.0), HOST_SCRIPT.ARCHIVE_INK)
			draw_rect(Rect2(stop_x - 4.0, -23.0, 8.0, 18.0), HOST_SCRIPT.BRASS_MID)
			draw_line(Vector2(stop_x - 3.0, -22.0), Vector2(stop_x + 3.0, -22.0), HOST_SCRIPT.BRASS_SPEC, 1.4, false)
			draw_rect(Rect2(stop_x + inward * 3.5 - 1.5, -18.0, 3.0, 10.0), HOST_SCRIPT.ARCHIVE_CRIMSON)
			draw_circle(Vector2(stop_x, -14.0), 1.6, HOST_SCRIPT.ARCHIVE_INK)
			prims += 5

		# 2. Floor brass runner channel & sleeper plates
		draw_rect(Rect2(track_left, base_size.y - 4.5, track_w, 7.5), HOST_SCRIPT.ARCHIVE_INK)
		draw_rect(Rect2(track_left + 2.0, base_size.y - 3.0, track_w - 4.0, 4.0), HOST_SCRIPT.BRASS_DARK)
		draw_line(Vector2(track_left + 3.0, base_size.y - 2.6), Vector2(track_right - 3.0, base_size.y - 2.6), HOST_SCRIPT.BRASS_SPEC, 1.6, false)
		var tie_x := track_left + 16.0
		while tie_x < track_right - 14.0:
			draw_rect(Rect2(tie_x - 2.5, base_size.y - 1.0, 5.0, 4.0), HOST_SCRIPT.BRASS_MID)
			tie_x += 28.0
			prims += 1

		# 3. Bookcase carriage, rotating flanged brass wheels & gothic carved frame
		var jitter_x := sin(shudder_timer * 58.0) * 2.2 if shudder_timer > 0.0 else 0.0
		var ox := current_dx + jitter_x
		var wheel_angle := current_dx * 0.085
		for wx: float in [ox + 22.0, ox + base_size.x - 22.0]:
			var wc := Vector2(wx, -11.0)
			# Forged C-clamp yoke mounting down to cornice
			draw_rect(Rect2(wx - 5.0, -11.0, 10.0, 13.0), HOST_SCRIPT.ARCHIVE_INK)
			draw_rect(Rect2(wx - 3.2, -9.5, 6.4, 10.5), HOST_SCRIPT.BRASS_MID)
			HOST_SCRIPT._draw_flanged_wheel(self, wc, 7.8, wheel_angle, HOST_SCRIPT.ARCHIVE_INK, HOST_SCRIPT.BRASS_DARK, HOST_SCRIPT.BRASS_MID, HOST_SCRIPT.BRASS_SPEC)
			# Lower runner caster roller
			HOST_SCRIPT._draw_flanged_wheel(self, Vector2(wx, base_size.y - 2.0), 4.6, -wheel_angle * 1.4, HOST_SCRIPT.ARCHIVE_INK, HOST_SCRIPT.BRASS_DARK, HOST_SCRIPT.BRASS_MID, HOST_SCRIPT.BRASS_SPEC)
			prims += 6

		# Protruding side folio step with carved scroll console bracket (if configured)
		if step_side != 0:
			var sx := ox + (base_size.x if step_side > 0 else -50.0)
			var sy := base_size.y * 0.5 - 1.0
			var bracket_x := ox + base_size.x if step_side > 0 else ox
			var brace := PackedVector2Array([
				Vector2(bracket_x, sy + 12.0),
				Vector2(bracket_x + float(step_side) * 34.0, sy + 12.0),
				Vector2(bracket_x, sy + 30.0),
			])
			draw_colored_polygon(brace, HOST_SCRIPT.ARCHIVE_INK)
			draw_line(Vector2(bracket_x, sy + 27.0), Vector2(bracket_x + float(step_side) * 30.0, sy + 13.0), HOST_SCRIPT.BRASS_MID, 2.2, false)
			draw_rect(Rect2(sx, sy, 50.0, 14.0), HOST_SCRIPT.ARCHIVE_INK)
			draw_rect(Rect2(sx + 2.0, sy + 2.0, 46.0, 10.0), HOST_SCRIPT.BRASS_MID)
			draw_rect(Rect2(sx + 4.0, sy + 5.0, 42.0, 5.0), HOST_SCRIPT.ARCHIVE_WOOD_MID)
			draw_line(Vector2(sx + 2.0, sy + 2.2), Vector2(sx + 48.0, sy + 2.2), HOST_SCRIPT.ARCHIVE_SALT, 1.8, false)
			prims += 6

		# Hand-Drawn Saltwhite Archive Sliding Bookcase (A-018) with safe procedural fallback
		var cabinet_rect := Rect2(ox - 6.0, -4.0, base_size.x + 12.0, base_size.y + 6.0)
		if HOST_SCRIPT.GIMMICK_ART.draw_slice(self, "archive_sliding_bookcase", "main", cabinet_rect, Color.WHITE):
			last_art_draws += 1
			prims += 24
		else:
			# Main tall ash-wood cabinet frame with pilasters & inlaid brass corner brackets
			draw_rect(Rect2(ox, 0.0, base_size.x, base_size.y), HOST_SCRIPT.ARCHIVE_INK)
			draw_rect(Rect2(ox + 3.0, 3.0, base_size.x - 6.0, base_size.y - 6.0), HOST_SCRIPT.ARCHIVE_WOOD_MID)
			draw_rect(Rect2(ox + 8.0, 15.0, base_size.x - 16.0, base_size.y - 23.0), HOST_SCRIPT.ARCHIVE_WOOD_DARK)
			for side_x: float in [ox + 4.0, ox + base_size.x - 7.0]:
				draw_rect(Rect2(side_x, 12.0, 3.0, base_size.y - 18.0), HOST_SCRIPT.ARCHIVE_WOOD_LIGHT)
			# Gothic carved ash-wood cornice & blind trefoil frieze along top
			draw_rect(Rect2(ox - 4.0, -1.0, base_size.x + 8.0, 11.0), HOST_SCRIPT.ARCHIVE_INK)
			draw_rect(Rect2(ox - 2.0, 0.5, base_size.x + 4.0, 8.0), HOST_SCRIPT.BRASS_MID)
			draw_rect(Rect2(ox + 3.0, 8.5, base_size.x - 6.0, 6.5), HOST_SCRIPT.ARCHIVE_WOOD_MID)
			draw_line(Vector2(ox - 1.0, 1.6), Vector2(ox + base_size.x + 1.0, 1.6), HOST_SCRIPT.ARCHIVE_SALT, 2.2, false)
			var arch_x := ox + 12.0
			while arch_x < ox + base_size.x - 16.0:
				var gothic_rib := PackedVector2Array([
					Vector2(arch_x, 15.0),
					Vector2(arch_x + 6.5, 9.2),
					Vector2(arch_x + 13.0, 15.0),
				])
				draw_polyline(gothic_rib, HOST_SCRIPT.BRASS_SPEC, 1.3, false)
				arch_x += 15.0
				prims += 1
			# Brass corner finials & lower plinth rivets
			for corner_x: float in [ox - 2.0, ox + base_size.x + 2.0]:
				draw_circle(Vector2(corner_x, 4.0), 3.0, HOST_SCRIPT.BRASS_SPEC)
				draw_circle(Vector2(corner_x, base_size.y - 6.0), 2.4, HOST_SCRIPT.BRASS_MID)
			prims += 12

			# 3 shelves of bound vellum tomes & crimson-wax sealed folio spines
			var shelf_count := 3
			var inner_h := base_size.y - 26.0
			var row_h := inner_h / float(shelf_count)
			for s_i in shelf_count:
				var shelf_y := 16.0 + float(s_i + 1) * row_h
				draw_rect(Rect2(ox + 7.0, shelf_y - 3.5, base_size.x - 14.0, 4.0), HOST_SCRIPT.ARCHIVE_WOOD_LIGHT)
				draw_line(Vector2(ox + 8.0, shelf_y - 3.2), Vector2(ox + base_size.x - 8.0, shelf_y - 3.2), HOST_SCRIPT.BRASS_DARK, 1.1, false)
				var bx := ox + 10.0
				var b_idx := 0
				while bx < ox + base_size.x - 18.0:
					var bw := 7.0 + float(((s_i * 5 + b_idx * 3) % 4)) * 2.1
					var bh := row_h - 6.5 - float(((s_i + b_idx) % 3)) * 2.6
					var is_crimson := ((s_i * 2 + b_idx) % 4) == 0
					var tome_col := HOST_SCRIPT.ARCHIVE_CRIMSON if is_crimson else (HOST_SCRIPT.ARCHIVE_VELLUM if (b_idx % 2 == 0) else HOST_SCRIPT.BRASS_MID.darkened(0.20))
					var top_y := shelf_y - 3.5 - bh
					draw_rect(Rect2(bx, top_y, bw - 1.2, bh), tome_col)
					draw_line(Vector2(bx + 0.5, top_y + 3.0), Vector2(bx + bw - 1.8, top_y + 3.0), HOST_SCRIPT.BRASS_SPEC, 1.1, false)
					draw_line(Vector2(bx + 0.5, shelf_y - 6.5), Vector2(bx + bw - 1.8, shelf_y - 6.5), HOST_SCRIPT.BRASS_DARK, 1.0, false)
					if is_crimson and bw >= 7.5:
						var seal_c := Vector2(bx + (bw - 1.2) * 0.5, top_y + bh * 0.52)
						draw_circle(seal_c, 2.2, HOST_SCRIPT.ARCHIVE_WAX_BRIGHT)
						draw_line(seal_c + Vector2(0.0, 2.0), seal_c + Vector2(0.0, 6.0), HOST_SCRIPT.ARCHIVE_WAX_BRIGHT, 1.2, false)
					bx += bw
					b_idx += 1
					prims += 3

		# Forged bronze strike-plate escutcheons on sides (signaling slash interactivity)
		var mid_y := base_size.y * 0.52
		var dir_hint := signf(slide_dx) if not slid else (-signf(slide_dx) if reversible else 0.0)
		for side_x: float in [ox + 4.5, ox + base_size.x - 4.5]:
			var plate := PackedVector2Array([
				Vector2(side_x, mid_y - 8.5),
				Vector2(side_x + 5.5, mid_y),
				Vector2(side_x, mid_y + 8.5),
				Vector2(side_x - 5.5, mid_y),
			])
			draw_colored_polygon(plate, HOST_SCRIPT.ARCHIVE_INK)
			draw_circle(Vector2(side_x, mid_y), 4.2, HOST_SCRIPT.BRASS_SPEC if (not slid or reversible) else HOST_SCRIPT.BRASS_DARK)
			if absf(dir_hint) > 0.1:
				draw_circle(Vector2(side_x + dir_hint * 1.2, mid_y), 1.6, HOST_SCRIPT.ARCHIVE_CRIMSON)
			prims += 3

		# 4. Crisp salt-crystal dust shards & brass friction sparks during glide
		for m in salt_motes:
			var t := clampf(1.0 - float(m.age) / maxf(0.01, float(m.life)), 0.0, 1.0)
			var mp := m.pos as Vector2
			var mr := float(m.r) * (0.65 + 0.55 * t)
			if bool(m.get("spark", false)) and not reduced_flash:
				var mv := (m.vel as Vector2)
				var tail := mp - mv.normalized() * clampf(mv.length() * 0.09, 3.0, 9.0) if mv.length_squared() > 1.0 else mp + Vector2(-4.0, 0.0)
				draw_line(mp, tail, Color(HOST_SCRIPT.ARCHIVE_SPARK.r, HOST_SCRIPT.ARCHIVE_SPARK.g, HOST_SCRIPT.ARCHIVE_SPARK.b, 0.88 * t), 1.6, false)
				draw_circle(mp, maxf(1.1, mr * 0.55), Color(HOST_SCRIPT.BRASS_SPEC.r, HOST_SCRIPT.BRASS_SPEC.g, HOST_SCRIPT.BRASS_SPEC.b, 0.92 * t))
			else:
				var shard := PackedVector2Array([
					mp + Vector2(0.0, -mr * 1.15),
					mp + Vector2(mr * 0.9, 0.0),
					mp + Vector2(0.0, mr * 1.15),
					mp + Vector2(-mr * 0.9, 0.0),
				])
				draw_colored_polygon(shard, Color(HOST_SCRIPT.ARCHIVE_SALT.r, HOST_SCRIPT.ARCHIVE_SALT.g, HOST_SCRIPT.ARCHIVE_SALT.b, (0.62 if reduced_flash else 0.82) * t))
			prims += 2
		_last_primitive_count = prims


# ==============================================================================
# 2. Ch03 Saltwhite Archive — Twin-Pan Counterweight Scale ("counterweight_scale")
# ==============================================================================
class CounterweightScale extends Node2D:
	const HOST_SCRIPT := preload("res://scripts/kinetic_archive_greenhouse.gd")

	var gimmick_id: String = ""
	var arm_half_span: float = 136.0
	var hang_length: float = 140.0
	var max_travel: float = 92.0
	var pan_width: float = 118.0
	var pan_height: float = 18.0
	var sink_speed: float = 108.0
	var return_speed: float = 34.0
	var hold_time: float = 0.80

	var offset: float = 0.0
	var hold_timer: float = 0.0
	var _sfx_cooldown: float = 0.0

	var left_pan: AnimatableBody2D
	var right_pan: AnimatableBody2D
	var last_draw_culled: bool = false
	var _last_onscreen: bool = false
	var _last_primitive_count: int = 0
	var last_art_draws: int = 0

	func _local_draw_bounds() -> Rect2:
		var half_x := arm_half_span + pan_width * 0.5 + 32.0
		return Rect2(-half_x, -76.0, half_x * 2.0, hang_length + max_travel + pan_height + 116.0)

	func sync_viewport_visibility() -> void:
		var onscreen := HOST_SCRIPT._is_bounds_onscreen(self, _local_draw_bounds())
		if onscreen != _last_onscreen or (onscreen and last_draw_culled):
			_last_onscreen = onscreen
			queue_redraw()

	func configure(id_value: String, data: Dictionary) -> void:
		gimmick_id = id_value
		position = HOST_SCRIPT._vec2(data.get("position", []), Vector2.ZERO)
		arm_half_span = maxf(64.0, float(data.get("arm_half_span", 136.0)))
		hang_length = maxf(60.0, float(data.get("hang_length", 140.0)))
		max_travel = maxf(24.0, float(data.get("max_travel", 92.0)))
		pan_width = maxf(64.0, float(data.get("pan_width", 118.0)))
		sink_speed = maxf(30.0, float(data.get("sink_speed", 108.0)))
		return_speed = maxf(12.0, float(data.get("return_speed", 34.0)))
		hold_time = maxf(0.1, float(data.get("hold_time", 0.80)))
		z_index = -1

	func _ready() -> void:
		add_to_group(HOST_SCRIPT.GROUP_ALL)
		add_to_group(HOST_SCRIPT.GROUP_SCALE)
		left_pan = _make_pan("LeftPan", Vector2(-arm_half_span, hang_length))
		right_pan = _make_pan("RightPan", Vector2(arm_half_span, hang_length))
		add_child(left_pan)
		add_child(right_pan)
		queue_redraw()

	func _make_pan(node_name: String, initial_pos: Vector2) -> AnimatableBody2D:
		var pan := AnimatableBody2D.new()
		pan.name = node_name
		pan.collision_layer = 1
		pan.collision_mask = 0
		pan.sync_to_physics = false
		pan.position = initial_pos
		pan.set_meta("footstep_surface", "vellum_bridge")
		var cshape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(pan_width, pan_height)
		cshape.shape = rect
		cshape.position = Vector2(0.0, pan_height * 0.5)
		cshape.one_way_collision = true
		cshape.one_way_collision_margin = 3.0
		pan.add_child(cshape)
		return pan

	func left_pan_world_y() -> float:
		return left_pan.global_position.y if is_instance_valid(left_pan) else global_position.y + hang_length + offset

	func right_pan_world_y() -> float:
		return right_pan.global_position.y if is_instance_valid(right_pan) else global_position.y + hang_length - offset

	func balance_offset() -> float:
		return offset

	func _is_rider_on_pan(player: CharacterBody2D, pan: AnimatableBody2D, step_tol: float) -> bool:
		if not is_instance_valid(player) or not is_instance_valid(pan):
			return false
		var half_w := pan_width * 0.5 + 12.0
		var tol_y := maxf(9.0, step_tol + 6.0)
		return absf(player.global_position.x - pan.global_position.x) <= half_w \
			and absf(player.global_position.y - pan.global_position.y) <= tol_y \
			and player.velocity.y >= -8.0

	func step_gimmick(delta: float, player: CharacterBody2D) -> void:
		if _sfx_cooldown > 0.0:
			_sfx_cooldown = maxf(0.0, _sfx_cooldown - delta)
		var max_step := sink_speed * delta
		var on_left := _is_rider_on_pan(player, left_pan, max_step)
		var on_right := (not on_left) and _is_rider_on_pan(player, right_pan, max_step)
		var next_offset := offset
		if on_left:
			hold_timer = hold_time
			next_offset = move_toward(offset, max_travel, max_step)
		elif on_right:
			hold_timer = hold_time
			next_offset = move_toward(offset, -max_travel, max_step)
		else:
			if hold_timer > 0.0:
				hold_timer = maxf(0.0, hold_timer - delta)
			else:
				next_offset = move_toward(offset, 0.0, return_speed * delta)

		var d_off := next_offset - offset
		if absf(d_off) > 0.0001:
			if (on_left or on_right) and _sfx_cooldown <= 0.0 and absf(offset) < 4.0:
				_sfx_cooldown = 0.65
				HOST_SCRIPT.play_gimmick_sfx(self, "ui_menu_move_1", -15.0, 0.76)
			offset = next_offset
			left_pan.position = Vector2(-arm_half_span, hang_length + offset)
			right_pan.position = Vector2(arm_half_span, hang_length - offset)
			if is_instance_valid(player):
				var active_pan := left_pan if on_left else (right_pan if on_right else null)
				var motion_y := d_off if on_left else (-d_off if on_right else 0.0)
				if active_pan != null and absf(motion_y) > 0.0001:
					var motion := Vector2(0.0, motion_y)
					var already := active_pan in player.get_collision_exceptions()
					if not already:
						player.add_collision_exception_with(active_pan)
					var blocked := player.test_move(player.global_transform, motion)
					if not already:
						player.remove_collision_exception_with(active_pan)
					if not blocked:
						player.global_position += motion
			queue_redraw()

	func _draw() -> void:
		var onscreen := HOST_SCRIPT._is_bounds_onscreen(self, _local_draw_bounds())
		_last_onscreen = onscreen
		if not onscreen:
			last_draw_culled = true
			_last_primitive_count = 0
			last_art_draws = 0
			return
		last_draw_culled = false
		last_art_draws = 0
		var prims := 0

		# 1. Ceiling wrought-bronze rosette & suspension stanchion
		draw_rect(Rect2(-16.0, -52.0, 32.0, 9.0), HOST_SCRIPT.ARCHIVE_INK)
		draw_rect(Rect2(-13.0, -50.0, 26.0, 5.0), HOST_SCRIPT.BRASS_MID)
		draw_line(Vector2(0.0, -44.0), Vector2(0.0, 0.0), HOST_SCRIPT.ARCHIVE_INK, 7.6, false)
		draw_line(Vector2(0.0, -44.0), Vector2(0.0, 0.0), HOST_SCRIPT.BRASS_DARK, 4.4, false)
		draw_line(Vector2(-1.2, -44.0), Vector2(-1.2, 0.0), HOST_SCRIPT.BRASS_SPEC, 1.4, false)
		draw_rect(Rect2(-6.0, -24.0, 12.0, 5.0), HOST_SCRIPT.BRASS_MID)
		prims += 6

		var diff_ratio := clampf(offset / maxf(1.0, max_travel), -1.0, 1.0)
		var tilt := atan2(offset * 0.28, arm_half_span)
		var dial_angle := clampf(tilt * 1.65, -0.78, 0.78)
		var left_tip := Vector2(-arm_half_span, offset * 0.28)
		var right_tip := Vector2(arm_half_span, -offset * 0.28)
		var beam_dir := (right_tip - left_tip).normalized()
		var beam_perp := Vector2(-beam_dir.y, beam_dir.x)

		# Tapered overhead wrought-bronze balance beam truss
		var beam_outer := PackedVector2Array([
			left_tip - beam_perp * 4.6,
			-beam_perp * 9.5,
			right_tip - beam_perp * 4.6,
			right_tip + beam_perp * 4.6,
			beam_perp * 9.5,
			left_tip + beam_perp * 4.6,
		])
		var beam_inner := PackedVector2Array([
			left_tip - beam_perp * 2.6,
			-beam_perp * 6.4,
			right_tip - beam_perp * 2.6,
			right_tip + beam_perp * 2.6,
			beam_perp * 6.4,
			left_tip + beam_perp * 2.6,
		])
		draw_colored_polygon(beam_outer, HOST_SCRIPT.ARCHIVE_INK)
		draw_colored_polygon(beam_inner, HOST_SCRIPT.BRASS_MID)
		draw_line(left_tip - beam_perp * 2.0, -beam_perp * 5.2, HOST_SCRIPT.BRASS_SPEC, 1.4, false)
		draw_line(-beam_perp * 5.2, right_tip - beam_perp * 2.0, HOST_SCRIPT.BRASS_SPEC, 1.4, false)
		# Filigree truss rivets & collar bands along both balance arms
		for frac: float in [-0.72, -0.44, 0.44, 0.72]:
			var pt := beam_dir * (arm_half_span * frac)
			draw_line(pt - beam_perp * 5.0, pt + beam_perp * 5.0, HOST_SCRIPT.ARCHIVE_INK, 2.8, false)
			draw_circle(pt, 2.0, HOST_SCRIPT.BRASS_SPEC)
			prims += 2
		prims += 4

		# Hand-Drawn Central Pulley Housing (A-019) overlaid with live tilting fulcrum needle
		var pulley_drawn := HOST_SCRIPT.GIMMICK_ART.draw_rotated_slice(
			self,
			"archive_counterweight_scale",
			"pulley",
			Vector2.ZERO,
			tilt * 0.35,
			Rect2(-58.0, -54.0, 116.0, 101.0),
			Color.WHITE
		)
		if pulley_drawn:
			last_art_draws += 1
			prims += 12
		else:
			# Graduated calibration arc & central fulcrum medallion housing
			draw_arc(Vector2.ZERO, 28.0, -PI * 0.80, -PI * 0.20, 16, HOST_SCRIPT.ARCHIVE_INK, 5.2, false)
			draw_arc(Vector2.ZERO, 28.0, -PI * 0.80, -PI * 0.20, 16, HOST_SCRIPT.BRASS_MID, 2.4, false)
			for tick_i in range(-3, 4):
				var ta := -PI * 0.5 + float(tick_i) * 0.24
				var tv := Vector2.from_angle(ta)
				var tick_col := HOST_SCRIPT.ARCHIVE_WAX_BRIGHT if tick_i == 0 else HOST_SCRIPT.BRASS_SPEC
				draw_line(tv * 23.0, tv * 30.5, tick_col, 2.0 if tick_i == 0 else 1.3, false)
				prims += 1
			draw_circle(Vector2.ZERO, 14.5, HOST_SCRIPT.ARCHIVE_INK)
			draw_circle(Vector2.ZERO, 11.8, HOST_SCRIPT.BRASS_DARK)
			draw_arc(Vector2.ZERO, 10.6, 0.0, TAU, 20, HOST_SCRIPT.BRASS_MID, 2.2, false)
			draw_circle(Vector2.ZERO, 7.6, HOST_SCRIPT.ARCHIVE_VELLUM.darkened(0.18))
			prims += 6
		# Dynamic tilting fulcrum needle & crimson counterweight tail overlaid over dial center
		var needle_dir := Vector2(sin(dial_angle), -cos(dial_angle))
		draw_line(-needle_dir * 8.0, needle_dir * 24.0, HOST_SCRIPT.ARCHIVE_INK, 4.0, false)
		draw_line(-needle_dir * 7.0, needle_dir * 22.5, HOST_SCRIPT.ARCHIVE_WAX_BRIGHT if absf(diff_ratio) > 0.12 else HOST_SCRIPT.BRASS_SPEC, 2.0, false)
		draw_circle(needle_dir * 21.5, 2.4, HOST_SCRIPT.BRASS_SPEC)
		draw_circle(Vector2.ZERO, 4.0, HOST_SCRIPT.ARCHIVE_INK)
		draw_circle(Vector2.ZERO, 2.4, HOST_SCRIPT.ARCHIVE_SALT)
		prims += 5

		# 2. Rotating end sheaves, taut linked chain segments & hand-drawn twin scale pans (A-019)
		var sheave_angle := offset * 0.06
		var has_pan_art := HOST_SCRIPT.GIMMICK_ART.texture("archive_counterweight_scale") != null
		for side in [-1, 1]:
			var tip := left_tip if side < 0 else right_tip
			var pan_y := (hang_length + offset) if side < 0 else (hang_length - offset)
			var px := float(side) * arm_half_span
			var half_w := pan_width * 0.5
			var pan_load := diff_ratio * float(-side)
			HOST_SCRIPT._draw_flanged_wheel(self, tip, 8.2, sheave_angle * float(side), HOST_SCRIPT.ARCHIVE_INK, HOST_SCRIPT.BRASS_DARK, HOST_SCRIPT.BRASS_MID, HOST_SCRIPT.BRASS_SPEC)
			if has_pan_art:
				var pw := pan_width + 18.0
				var ph := clampf(pw * (214.0 / 210.0) * 0.58, 72.0, 112.0)
				var pan_art_rect := Rect2(px - pw * 0.5, pan_y - ph * 0.752, pw, ph)
				var bridle_top := Vector2(px, pan_art_rect.position.y + 4.0)
				if bridle_top.y > tip.y + 8.0:
					HOST_SCRIPT._draw_chain_links(self, tip + Vector2(0.0, 6.0), bridle_top, HOST_SCRIPT.ARCHIVE_INK, HOST_SCRIPT.BRASS_MID, HOST_SCRIPT.BRASS_SPEC, 12.0)
				var pan_tint := Color(1.08, 1.05, 0.98, 1.0) if pan_load < -0.15 else Color.WHITE
				if HOST_SCRIPT.GIMMICK_ART.draw_slice(self, "archive_counterweight_scale", "platform", pan_art_rect, pan_tint):
					last_art_draws += 1
				draw_line(Vector2(px - half_w + 4.0, pan_y + 1.2), Vector2(px + half_w - 4.0, pan_y + 1.2), HOST_SCRIPT.ARCHIVE_SALT, 1.5, false)
				prims += 14
			else:
				# Primary taut linked suspension chain from sheave down to bronze bridle yoke
				var yoke := Vector2(px, pan_y - 36.0)
				HOST_SCRIPT._draw_chain_links(self, tip + Vector2(0.0, 6.0), yoke, HOST_SCRIPT.ARCHIVE_INK, HOST_SCRIPT.BRASS_MID, HOST_SCRIPT.BRASS_SPEC, 12.0)
				# Forged triangular bridle yoke collar
				var yoke_poly := PackedVector2Array([
					yoke + Vector2(0.0, -6.0),
					yoke + Vector2(9.0, 3.0),
					yoke + Vector2(-9.0, 3.0),
				])
				draw_colored_polygon(yoke_poly, HOST_SCRIPT.ARCHIVE_INK)
				draw_circle(yoke, 4.0, HOST_SCRIPT.BRASS_MID)
				draw_circle(yoke, 1.8, HOST_SCRIPT.BRASS_SPEC)
				# Three taut bridle link chains anchoring pan rim lugs
				for spread: float in [-half_w + 10.0, 0.0, half_w - 10.0]:
					var lug := Vector2(px + spread, pan_y + 2.0)
					HOST_SCRIPT._draw_chain_links(self, yoke + Vector2(0.0, 2.0), lug, HOST_SCRIPT.ARCHIVE_INK, HOST_SCRIPT.BRASS_DARK, HOST_SCRIPT.BRASS_SPEC, 13.0)
					draw_circle(lug, 3.0, HOST_SCRIPT.ARCHIVE_INK)
					draw_circle(lug, 1.6, HOST_SCRIPT.BRASS_SPEC)
				# Beveled twin brass pan tray & tapered under-bowl keel
				var under_bowl := PackedVector2Array([
					Vector2(px - half_w + 2.0, pan_y + pan_height - 2.0),
					Vector2(px + half_w - 2.0, pan_y + pan_height - 2.0),
					Vector2(px + half_w * 0.68, pan_y + pan_height + 11.0),
					Vector2(px - half_w * 0.68, pan_y + pan_height + 11.0),
				])
				draw_colored_polygon(under_bowl, HOST_SCRIPT.ARCHIVE_INK)
				var bowl_in := PackedVector2Array([
					Vector2(px - half_w + 6.0, pan_y + pan_height - 2.0),
					Vector2(px + half_w - 6.0, pan_y + pan_height - 2.0),
					Vector2(px + half_w * 0.62, pan_y + pan_height + 8.5),
					Vector2(px - half_w * 0.62, pan_y + pan_height + 8.5),
				])
				draw_colored_polygon(bowl_in, HOST_SCRIPT.BRASS_DARK)
				draw_circle(Vector2(px, pan_y + pan_height + 12.0), 3.2, HOST_SCRIPT.BRASS_MID)
				# Main walkable beveled brass pan deck
				var tray_rect := Rect2(px - half_w, pan_y, pan_width, pan_height)
				draw_rect(tray_rect, HOST_SCRIPT.ARCHIVE_INK)
				draw_rect(tray_rect.grow(-2.0), HOST_SCRIPT.BRASS_MID)
				draw_rect(Rect2(px - half_w + 6.0, pan_y + 5.0, pan_width - 12.0, pan_height - 8.5), HOST_SCRIPT.ARCHIVE_VELLUM.darkened(0.14))
				draw_rect(Rect2(px - half_w + 1.5, pan_y + 0.5, pan_width - 3.0, 4.5), HOST_SCRIPT.BRASS_SPEC if pan_load < -0.15 else HOST_SCRIPT.BRASS_MID)
				draw_line(Vector2(px - half_w + 2.0, pan_y + 1.4), Vector2(px + half_w - 2.0, pan_y + 1.4), HOST_SCRIPT.ARCHIVE_SALT, 2.0, false)
				# Relief rim rivets across beveled brass apron
				var rivet_count := maxi(5, int(round(pan_width / 22.0)))
				for r_i in rivet_count:
					var rx := lerpf(px - half_w + 9.0, px + half_w - 9.0, float(r_i) / float(maxi(1, rivet_count - 1)))
					var ry := pan_y + pan_height - 4.5
					draw_circle(Vector2(rx, ry), 2.1, HOST_SCRIPT.ARCHIVE_INK)
					draw_circle(Vector2(rx - 0.3, ry - 0.3), 1.2, HOST_SCRIPT.BRASS_SPEC)
					prims += 2
				prims += 18
		_last_primitive_count = prims


# ==============================================================================
# 3. Ch04 Broken-String Greenhouse — Crimson Silk Bloom Bud ("bloom_bud_platform")
# ==============================================================================
class BloomBudPlatform extends Node2D:
	const HOST_SCRIPT := preload("res://scripts/kinetic_archive_greenhouse.gd")

	const UNFURL_DELAY := 0.15
	const BLOOM_DURATION := 3.5
	const WILT_TREMOR_LEAD := 0.85
	const BLOOM_DIAMETER := 110.0
	const PLATFORM_HEIGHT := 20.0

	var gimmick_id: String = ""
	var stem_length: float = 54.0
	var state: String = "closed"
	var state_timer: float = 0.0
	var tremor_active: bool = false
	var strike_count: int = 0
	var last_trigger_source: StringName = &""
	var _phase_clock: float = 0.0
	var _last_swing_serial: int = -1

	var platform_body: StaticBody2D
	var collision_shape: CollisionShape2D
	var pollen_motes: Array[Dictionary] = []
	var last_draw_culled: bool = false
	var _last_onscreen: bool = false
	var _last_primitive_count: int = 0
	var last_art_draws: int = 0

	func _local_draw_bounds() -> Rect2:
		return Rect2(-BLOOM_DIAMETER * 0.65, -48.0, BLOOM_DIAMETER * 1.3, stem_length + 76.0)

	func sync_viewport_visibility() -> void:
		var onscreen := HOST_SCRIPT._is_bounds_onscreen(self, _local_draw_bounds())
		if onscreen != _last_onscreen or (onscreen and last_draw_culled):
			_last_onscreen = onscreen
			queue_redraw()

	func configure(id_value: String, data: Dictionary) -> void:
		gimmick_id = id_value
		position = HOST_SCRIPT._vec2(data.get("position", []), Vector2.ZERO)
		stem_length = clampf(float(data.get("stem_length", 54.0)), 24.0, 140.0)
		z_index = 1

	func _ready() -> void:
		# Strictly never enters "pogo_surface" or "hazard"!
		add_to_group(HOST_SCRIPT.GROUP_ALL)
		add_to_group(HOST_SCRIPT.GROUP_BLOOM_BUD)
		platform_body = StaticBody2D.new()
		platform_body.name = "BloomPetalBody"
		platform_body.collision_layer = 1
		platform_body.collision_mask = 0
		platform_body.set_meta("footstep_surface", "glassvine_bridge")

		collision_shape = CollisionShape2D.new()
		collision_shape.name = "BloomCollisionShape"
		var rect := RectangleShape2D.new()
		rect.size = Vector2(BLOOM_DIAMETER, PLATFORM_HEIGHT)
		collision_shape.shape = rect
		collision_shape.position = Vector2(0.0, PLATFORM_HEIGHT * 0.5)
		collision_shape.one_way_collision = true
		collision_shape.one_way_collision_margin = 3.0
		collision_shape.disabled = true
		platform_body.add_child(collision_shape)
		add_child(platform_body)
		queue_redraw()

	func is_bloomed() -> bool:
		return state == "bloomed" and is_instance_valid(collision_shape) and not collision_shape.disabled

	func bloom_diameter() -> float:
		if is_instance_valid(collision_shape) and collision_shape.shape is RectangleShape2D:
			return (collision_shape.shape as RectangleShape2D).size.x
		return BLOOM_DIAMETER

	func get_slash_rect() -> Rect2:
		if state == "bloomed":
			return Rect2(global_position - Vector2(62.0, 32.0), Vector2(124.0, 66.0))
		return Rect2(global_position - Vector2(44.0, 38.0), Vector2(88.0, 76.0))

	func on_player_slash(player: Node, slash_dir: Vector2 = Vector2.RIGHT, source: StringName = &"slash") -> bool:
		strike_count += 1
		last_trigger_source = source
		# Aerial downslash on the bud gives a gentle harmless upward hop so an airborne
		# player stays aloft during the 0.15s unfurl and can land right on the 110px petals.
		if is_instance_valid(player) and player is CharacterBody2D:
			var body := player as CharacterBody2D
			if slash_dir.y > 0.5 and not body.is_on_floor() and not bool(body.get("attack_pogo_paid")):
				body.velocity.y = minf(body.velocity.y, -560.0)
				body.set("air_jump_available", true)
				body.set("attack_pogo_paid", true)
		if state == "closed":
			state = "unfurling"
			state_timer = UNFURL_DELAY
			tremor_active = false
			if is_instance_valid(collision_shape):
				collision_shape.disabled = true
		elif state == "bloomed":
			state_timer = BLOOM_DURATION
			tremor_active = false
		_spawn_pollen(10)
		HOST_SCRIPT.play_gimmick_sfx(self, "ui_toast", -11.0, 1.18)
		queue_redraw()
		return true

	func _spawn_pollen(count: int) -> void:
		for i in count:
			var ang := -PI * 0.12 - float(i) / float(maxi(1, count - 1)) * PI * 0.76
			var spd := 26.0 + float((i * 19) % 34)
			pollen_motes.append({
				"pos": Vector2((float(i % 5) - 2.0) * 10.0, -4.0),
				"vel": Vector2.from_angle(ang) * spd,
				"age": 0.0,
				"life": 0.48 + float(i % 4) * 0.10,
				"r": 1.8 + float(i % 3) * 0.6,
			})
		if pollen_motes.size() > 28:
			pollen_motes = pollen_motes.slice(pollen_motes.size() - 28)

	func step_gimmick(delta: float, _player: CharacterBody2D) -> void:
		_phase_clock += delta
		var changed := false
		if state == "unfurling":
			state_timer = maxf(0.0, state_timer - delta)
			if state_timer <= 0.0001:
				state = "bloomed"
				state_timer = BLOOM_DURATION
				tremor_active = false
				if is_instance_valid(collision_shape):
					collision_shape.disabled = false
				_spawn_pollen(12)
				HOST_SCRIPT.play_gimmick_sfx(self, "shrine_wrap", -14.0, 1.35)
			changed = true
		elif state == "bloomed":
			state_timer = maxf(0.0, state_timer - delta)
			var next_tremor := state_timer > 0.0 and state_timer <= WILT_TREMOR_LEAD
			if next_tremor != tremor_active:
				tremor_active = next_tremor
				if tremor_active:
					_spawn_pollen(6)
			if tremor_active:
				changed = true
			if state_timer <= 0.0001:
				state = "closed"
				state_timer = 0.0
				tremor_active = false
				if is_instance_valid(collision_shape):
					collision_shape.disabled = true
				changed = true

		if not pollen_motes.is_empty():
			var alive: Array[Dictionary] = []
			for m in pollen_motes:
				var age := float(m.age) + delta
				if age < float(m.life):
					m.age = age
					m.pos = (m.pos as Vector2) + (m.vel as Vector2) * delta
					m.vel = (m.vel as Vector2) * exp(-2.2 * delta) + Vector2(0.0, -10.0 * delta)
					alive.append(m)
			pollen_motes = alive
			changed = true

		if changed:
			queue_redraw()

	func _draw() -> void:
		var onscreen := HOST_SCRIPT._is_bounds_onscreen(self, _local_draw_bounds())
		_last_onscreen = onscreen
		if not onscreen:
			last_draw_culled = true
			_last_primitive_count = 0
			last_art_draws = 0
			return
		last_draw_culled = false
		last_art_draws = 0
		var prims := 0
		var reduced_flash := HOST_SCRIPT._is_reduced_flash(self)
		var tremor_x := sin(_phase_clock * 48.0) * 2.8 if tremor_active else 0.0
		var tremor_y := cos(_phase_clock * 37.0) * 1.2 if tremor_active else 0.0
		var head := Vector2(tremor_x, tremor_y)

		# 1. Curved conservatory vine stem, joint nodes & stipule leaves
		var stem_mid := Vector2(-5.5, stem_length * 0.56)
		var stem := PackedVector2Array([
			Vector2(0.0, stem_length),
			Vector2(-4.0, stem_length * 0.78),
			stem_mid,
			head + Vector2(-2.0, 22.0),
			head + Vector2(0.0, 14.0),
		])
		draw_polyline(stem, HOST_SCRIPT.GREEN_INK, 7.2, false)
		draw_polyline(stem, HOST_SCRIPT.CALYX_DEEP, 4.4, false)
		draw_polyline(stem, HOST_SCRIPT.STEM_GREEN, 2.2, false)
		for leaf_side: float in [-1.0, 1.0]:
			var lbase := stem_mid + Vector2(leaf_side * 1.5, leaf_side * 6.0)
			var stipule := PackedVector2Array([
				lbase,
				lbase + Vector2(leaf_side * 12.0, -5.0),
				lbase + Vector2(leaf_side * 16.0, 2.0),
				lbase + Vector2(leaf_side * 6.0, 4.0),
			])
			draw_colored_polygon(stipule, HOST_SCRIPT.STEM_GREEN)
			draw_polyline(stipule, HOST_SCRIPT.GREEN_INK, 1.4, false)
			draw_line(lbase, lbase + Vector2(leaf_side * 13.0, -1.0), HOST_SCRIPT.LEAF_HIGHLIGHT, 1.1, false)
		prims += 9

		var open_ratio := 0.0
		var wilt_progress := 0.0
		if state == "unfurling":
			open_ratio = clampf(1.0 - state_timer / UNFURL_DELAY, 0.0, 1.0)
		elif state == "bloomed":
			wilt_progress = clampf(1.0 - state_timer / WILT_TREMOR_LEAD, 0.0, 1.0) if tremor_active else 0.0
			open_ratio = 1.0 - 0.16 * wilt_progress

		# Hand-Drawn 4-State Greenhouse Bloom Platform (A-020) with safe procedural fallback
		var bud_slice := "bud" if state == "closed" else ("opening" if state == "unfurling" else ("folding" if tremor_active else "bloom"))
		var src_bud := HOST_SCRIPT.GIMMICK_ART.slice_rect("greenhouse_bloom_platform", bud_slice, true)
		var cell_bud := HOST_SCRIPT.GIMMICK_ART.slice_rect("greenhouse_bloom_platform", bud_slice, false)
		var px_scale := BLOOM_DIAMETER / 106.0
		var bud_cx := cell_bud.position.x + 64.0
		var bud_dest := Rect2(
			head.x + (src_bud.position.x - bud_cx) * px_scale,
			head.y + (src_bud.position.y - 108.0) * px_scale,
			src_bud.size.x * px_scale,
			src_bud.size.y * px_scale
		)
		var bud_tint := Color(1.0, 0.90, 0.84, 1.0) if tremor_active else Color.WHITE
		if HOST_SCRIPT.GIMMICK_ART.draw_slice(self, "greenhouse_bloom_platform", bud_slice, bud_dest, bud_tint):
			last_art_draws += 1
			prims += 16 if bud_slice == "bud" else 20
			if bud_slice == "bud":
				if not reduced_flash:
					draw_circle(head + Vector2(0.0, -28.0), 2.4, HOST_SCRIPT.POLLEN_GOLD)
					draw_circle(head + Vector2(-0.6, -28.8), 1.1, HOST_SCRIPT.DEWDROP_CORE)
					prims += 2
			else:
				var half_span := lerpf(24.0, BLOOM_DIAMETER * 0.5, open_ratio)
				draw_line(head + Vector2(-half_span + 6.0, 0.0), head + Vector2(half_span - 6.0, 0.0), Color(HOST_SCRIPT.POLLEN_GOLD.r, HOST_SCRIPT.POLLEN_GOLD.g, HOST_SCRIPT.POLLEN_GOLD.b, 0.65), 1.8, false)
				if not reduced_flash:
					for s_i in [-1, 0, 1]:
						var tip_pt := head + Vector2(float(s_i) * half_span * 0.28, -5.0 + wilt_progress * 2.5)
						draw_circle(tip_pt, 1.8, HOST_SCRIPT.DEWDROP_CORE)
						prims += 1
				prims += 1
		elif open_ratio <= 0.02:
			# Closed crimson-silk bud with layered calyx sepals, amber veins & tip dewdrop
			for side: float in [-1.0, 1.0]:
				var outer_sepal := PackedVector2Array([
					head + Vector2(0.0, 18.0),
					head + Vector2(side * 19.0, 6.0),
					head + Vector2(side * 13.0, -12.0),
					head + Vector2(side * 5.0, 2.0),
				])
				draw_colored_polygon(outer_sepal, HOST_SCRIPT.CALYX_DEEP)
				draw_polyline(outer_sepal, HOST_SCRIPT.GREEN_INK, 1.8, false)
				var inner_sepal := PackedVector2Array([
					head + Vector2(0.0, 16.0),
					head + Vector2(side * 14.0, 3.0),
					head + Vector2(side * 8.0, -15.0),
				])
				draw_colored_polygon(inner_sepal, HOST_SCRIPT.STEM_GREEN)
				draw_line(head + Vector2(side * 2.0, 13.0), head + Vector2(side * 9.0, -9.0), HOST_SCRIPT.LEAF_HIGHLIGHT, 1.1, false)
			var bud_poly := PackedVector2Array([
				head + Vector2(0.0, -26.0),
				head + Vector2(15.5, -7.0),
				head + Vector2(13.0, 13.0),
				head + Vector2(0.0, 17.5),
				head + Vector2(-13.0, 13.0),
				head + Vector2(-15.5, -7.0),
			])
			draw_colored_polygon(bud_poly, HOST_SCRIPT.SILK_DEEP)
			var inner_fold := PackedVector2Array([
				head + Vector2(0.0, -24.0),
				head + Vector2(10.5, -5.0),
				head + Vector2(7.0, 14.0),
				head + Vector2(-7.0, 14.0),
				head + Vector2(-10.5, -5.0),
			])
			draw_colored_polygon(inner_fold, HOST_SCRIPT.SILK_PETAL)
			draw_polyline(bud_poly, HOST_SCRIPT.GREEN_INK, 2.2, false)
			# Amber-veined botanical fold ribs & golden apical dewdrop
			for v_side: float in [-1.0, 1.0]:
				draw_line(head + Vector2(0.0, 12.0), head + Vector2(v_side * 9.5, -6.0), HOST_SCRIPT.AMBER_VEIN, 1.5, false)
				draw_line(head + Vector2(v_side * 2.0, -2.0), head + Vector2(v_side * 12.0, -4.0), HOST_SCRIPT.SILK_BLUSH, 1.2, false)
			draw_circle(head + Vector2(0.0, -22.0), 4.2, HOST_SCRIPT.POLLEN_GOLD)
			draw_circle(head + Vector2(-0.8, -23.0), 1.8, HOST_SCRIPT.DEWDROP_CORE)
			prims += 16
		else:
			# Unfurling / Full 110px-wide layered crimson-silk & amber-veined corolla platform
			var half_span := lerpf(16.0, BLOOM_DIAMETER * 0.5, open_ratio)
			var curl_lift := wilt_progress * 13.5
			var curl_in := wilt_progress * 7.5
			var outer_col := HOST_SCRIPT.SILK_DEEP.lerp(HOST_SCRIPT.SILK_WILT.darkened(0.22), wilt_progress * 0.72)
			var mid_col := HOST_SCRIPT.SILK_PETAL.lerp(HOST_SCRIPT.SILK_WILT, wilt_progress * 0.68)
			var blush_col := HOST_SCRIPT.SILK_BLUSH.lerp(HOST_SCRIPT.AMBER_VEIN, wilt_progress * 0.55)
			var vein_col := HOST_SCRIPT.AMBER_VEIN.lerp(HOST_SCRIPT.POLLEN_GOLD, wilt_progress * 0.35)

			# Layered lower calyx sepals cradling the bloom receptacle
			for side: float in [-1.0, 1.0]:
				var calyx_leaf := PackedVector2Array([
					head + Vector2(0.0, 21.0),
					head + Vector2(side * half_span * 0.42, 18.0),
					head + Vector2(side * half_span * 0.80, 9.0 + wilt_progress * 3.0),
					head + Vector2(side * half_span * 0.56, 7.0),
					head + Vector2(0.0, 12.0),
				])
				draw_colored_polygon(calyx_leaf, HOST_SCRIPT.CALYX_DEEP)
				draw_polyline(calyx_leaf, HOST_SCRIPT.GREEN_INK, 1.8, false)
				draw_line(head + Vector2(0.0, 17.0), head + Vector2(side * half_span * 0.68, 10.5), HOST_SCRIPT.LEAF_HIGHLIGHT, 1.2, false)
			prims += 6

			# Outer & mid crimson-silk petals with amber veins and pre-wilt upward tip curl
			for side: float in [-1.0, 1.0]:
				var tip_x := side * (half_span - curl_in * 0.45)
				var outer_petal := PackedVector2Array([
					head + Vector2(0.0, 14.0),
					head + Vector2(side * half_span * 0.56, 15.5 - curl_lift * 0.2),
					head + Vector2(tip_x, 3.0 - curl_lift),
					head + Vector2(side * (half_span * 0.84 - curl_in * 0.7), -2.5 - curl_lift * 0.85),
					head + Vector2(0.0, 1.5),
				])
				draw_colored_polygon(outer_petal, outer_col)
				draw_polyline(outer_petal, HOST_SCRIPT.GREEN_INK, 2.0, false)

				var mid_tip_x := side * (half_span * 0.90 - curl_in * 0.6)
				var mid_petal := PackedVector2Array([
					head + Vector2(0.0, 10.0),
					head + Vector2(side * half_span * 0.62, 9.0 - curl_lift * 0.15),
					head + Vector2(mid_tip_x, 0.5 - curl_lift * 0.78),
					head + Vector2(side * half_span * 0.48, -3.0 - curl_lift * 0.25),
					head + Vector2(0.0, 0.0),
				])
				draw_colored_polygon(mid_petal, mid_col)
				draw_polyline(mid_petal, HOST_SCRIPT.GREEN_INK, 1.3, false)
				draw_line(head + Vector2(0.0, 6.0), head + Vector2(mid_tip_x * 0.92, 1.0 - curl_lift * 0.68), vein_col, 1.5, false)
				draw_line(head + Vector2(side * half_span * 0.34, 4.5), head + Vector2(side * half_span * 0.68, -0.5 - curl_lift * 0.42), vein_col, 1.1, false)
				draw_line(head + Vector2(side * half_span * 0.26, 7.5), head + Vector2(side * half_span * 0.62, 9.5 - curl_lift * 0.20), vein_col, 1.1, false)
				prims += 7

			# Walkable inner blush-silk landing cushion (y = 0 plane)
			var cushion_half := maxf(10.0, half_span - 5.0 - curl_in * 0.35)
			draw_rect(Rect2(head.x - cushion_half, head.y - 1.5, cushion_half * 2.0, 5.2), blush_col)
			draw_line(head + Vector2(-cushion_half + 1.0, 0.0), head + Vector2(cushion_half - 1.0, 0.0), HOST_SCRIPT.POLLEN_GOLD, 2.2, false)
			# Golden stamen dewdrop crown (droops inward cleanly during pre-wilt warning)
			for s_i in [-2, -1, 0, 1, 2]:
				var u := float(s_i) * 0.5
				var root_pt := head + Vector2(u * half_span * 0.42, 1.0)
				var arch_h := (9.5 - absf(float(s_i)) * 1.4) * (1.0 - wilt_progress * 0.52)
				var tip_pt := head + Vector2(u * half_span * (0.58 - wilt_progress * 0.18), -arch_h)
				draw_line(root_pt, tip_pt, HOST_SCRIPT.AMBER_VEIN, 1.4, false)
				var drop_r := (2.6 if s_i == 0 else 2.1) * (1.0 - wilt_progress * 0.25)
				draw_circle(tip_pt, drop_r, HOST_SCRIPT.POLLEN_GOLD)
				if not reduced_flash:
					draw_circle(tip_pt + Vector2(-0.5, -0.6), maxf(0.9, drop_r * 0.44), HOST_SCRIPT.DEWDROP_CORE)
				prims += 3
			prims += 2

		# Pollen motes
		for m in pollen_motes:
			var t := clampf(1.0 - float(m.age) / maxf(0.01, float(m.life)), 0.0, 1.0)
			var alpha := (0.62 if reduced_flash else 0.86) * t
			draw_circle(m.pos as Vector2, float(m.r) * t, Color(HOST_SCRIPT.POLLEN_GOLD.r, HOST_SCRIPT.POLLEN_GOLD.g, HOST_SCRIPT.POLLEN_GOLD.b, alpha))
			prims += 1
		_last_primitive_count = prims


# ==============================================================================
# 4. Ch04 Broken-String Greenhouse — Giant Harp-String Catapult ("silk_catapult")
# ==============================================================================
class SilkCatapult extends Node2D:
	const HOST_SCRIPT := preload("res://scripts/kinetic_archive_greenhouse.gd")

	var gimmick_id: String = ""
	var span_width: float = 136.0
	var launch_velocity_y: float = -1040.0
	var launch_velocity_x: float = 0.0
	var cooldown: float = 0.26

	var cooldown_timer: float = 0.0
	var launch_count: int = 0
	var last_trigger_source: StringName = &""
	var pluck_amplitude: float = 0.0
	var harmonic_timer: float = 0.0
	var _osc_clock: float = 0.0
	var _last_swing_serial: int = -1
	var harmonic_motes: Array[Dictionary] = []
	var last_draw_culled: bool = false
	var _last_onscreen: bool = false
	var _last_primitive_count: int = 0
	var last_art_draws: int = 0

	func _local_draw_bounds() -> Rect2:
		var half := span_width * 0.5 + 32.0
		return Rect2(-half, -82.0, half * 2.0, 128.0)

	func sync_viewport_visibility() -> void:
		var onscreen := HOST_SCRIPT._is_bounds_onscreen(self, _local_draw_bounds())
		if onscreen != _last_onscreen or (onscreen and last_draw_culled):
			_last_onscreen = onscreen
			queue_redraw()

	func configure(id_value: String, data: Dictionary) -> void:
		gimmick_id = id_value
		position = HOST_SCRIPT._vec2(data.get("position", []), Vector2.ZERO)
		span_width = maxf(64.0, float(data.get("span_width", 136.0)))
		launch_velocity_y = minf(-520.0, float(data.get("launch_velocity_y", -1040.0)))
		launch_velocity_x = float(data.get("launch_velocity_x", 0.0))
		cooldown = maxf(0.12, float(data.get("cooldown", 0.26)))
		z_index = 1

	func _ready() -> void:
		add_to_group(HOST_SCRIPT.GROUP_ALL)
		add_to_group(HOST_SCRIPT.GROUP_CATAPULT)
		queue_redraw()

	func get_slash_rect() -> Rect2:
		return Rect2(global_position - Vector2(span_width * 0.5 + 18.0, 42.0), Vector2(span_width + 36.0, 84.0))

	func on_player_slash(player: Node, _slash_dir: Vector2 = Vector2.UP, source: StringName = &"slash") -> bool:
		if cooldown_timer <= 0.0 and is_instance_valid(player) and player is CharacterBody2D:
			var body := player as CharacterBody2D
			if body.global_position.distance_to(global_position) <= span_width * 0.5 + 78.0:
				_launch_player(body, source)
				return true
		pluck_amplitude = maxf(pluck_amplitude, 15.0)
		harmonic_timer = maxf(harmonic_timer, 0.68)
		_spawn_harmonic_motes(8)
		HOST_SCRIPT.play_gimmick_sfx(self, "gate_hookring", -8.5, 1.22)
		queue_redraw()
		return true

	func _launch_player(body: CharacterBody2D, trigger: StringName) -> void:
		cooldown_timer = cooldown
		launch_count += 1
		last_trigger_source = trigger
		body.velocity.y = minf(body.velocity.y, launch_velocity_y)
		if absf(launch_velocity_x) > 1.0:
			body.velocity.x = launch_velocity_x
		body.set("air_jump_available", true)
		body.set("coyote_timer", 0.0)
		body.set("min_air_feet_y", body.global_position.y)
		if body.get("dash_cooldown") != null:
			body.set("dash_cooldown", 0.0)
		pluck_amplitude = 20.0
		harmonic_timer = 0.82
		_spawn_harmonic_motes(14)
		HOST_SCRIPT.play_gimmick_sfx(self, "gate_hookring", -8.0, 1.24)
		HOST_SCRIPT.play_gimmick_sfx(self, "ui_toast", -10.5, 1.48)
		queue_redraw()

	func _spawn_harmonic_motes(count: int) -> void:
		var half := span_width * 0.5 - 10.0
		for i in count:
			var x_off := lerpf(-half, half, float(i) / float(maxi(1, count - 1)))
			harmonic_motes.append({
				"pos": Vector2(x_off, 0.0),
				"vel": Vector2((float(i % 5) - 2.0) * 14.0, -(54.0 + float((i * 23) % 62))),
				"age": 0.0,
				"life": 0.52 + float(i % 4) * 0.11,
				"r": 2.0 + float(i % 3) * 0.6,
			})
		if harmonic_motes.size() > 30:
			harmonic_motes = harmonic_motes.slice(harmonic_motes.size() - 30)

	func step_gimmick(delta: float, player: CharacterBody2D) -> void:
		_osc_clock += delta
		var redraw := false
		if cooldown_timer > 0.0:
			cooldown_timer = maxf(0.0, cooldown_timer - delta)
		if cooldown_timer <= 0.0 and is_instance_valid(player):
			var grapple_t := float(player.get("grapple_timer")) if player.get("grapple_timer") != null else 0.0
			var death_t := float(player.get("death_timer")) if player.get("death_timer") != null else 0.0
			if grapple_t <= 0.0 and death_t <= 0.0:
				var p_rect := Rect2(player.global_position - Vector2(17.0, 80.0), Vector2(34.0, 82.0))
				var cord_rect := Rect2(global_position - Vector2(span_width * 0.5, 18.0), Vector2(span_width, 36.0))
				if p_rect.intersects(cord_rect):
					_launch_player(player, &"contact")
					redraw = true

		if pluck_amplitude > 0.1:
			pluck_amplitude *= exp(-5.2 * delta)
			if pluck_amplitude <= 0.1:
				pluck_amplitude = 0.0
			redraw = true
		if harmonic_timer > 0.0:
			harmonic_timer = maxf(0.0, harmonic_timer - delta)
			redraw = true
		if not harmonic_motes.is_empty():
			var alive: Array[Dictionary] = []
			for m in harmonic_motes:
				var age := float(m.age) + delta
				if age < float(m.life):
					m.age = age
					m.pos = (m.pos as Vector2) + (m.vel as Vector2) * delta
					m.vel = (m.vel as Vector2) * exp(-1.8 * delta)
					alive.append(m)
			harmonic_motes = alive
			redraw = true
		if redraw:
			queue_redraw()

	func _draw() -> void:
		var onscreen := HOST_SCRIPT._is_bounds_onscreen(self, _local_draw_bounds())
		_last_onscreen = onscreen
		if not onscreen:
			last_draw_culled = true
			_last_primitive_count = 0
			last_art_draws = 0
			return
		last_draw_culled = false
		last_art_draws = 0
		var prims := 0
		var reduced_flash := HOST_SCRIPT._is_reduced_flash(self)
		var half := span_width * 0.5

		# 1. Hand-Drawn 3-State Greenhouse Silk Catapult Frame (A-021) with safe procedural fallback
		var cat_slice := "tension" if (pluck_amplitude > 4.0 and sin(_osc_clock * 46.0) > 0.15) else ("rebound" if (pluck_amplitude > 0.35 or harmonic_timer > 0.0) else "ready")
		var cat_w := span_width + 38.0
		var cat_h := clampf(cat_w * (72.0 / 106.0) * 0.68, 56.0, 88.0)
		var cat_rect := Rect2(-cat_w * 0.5, -cat_h * 0.361, cat_w, cat_h)
		var cat_art_drawn := HOST_SCRIPT.GIMMICK_ART.draw_slice(self, "greenhouse_silk_catapult", cat_slice, cat_rect, Color.WHITE)
		if cat_art_drawn:
			last_art_draws += 1
			prims += 24
		else:
			# Carved bone-and-bronze tuning-peg anchor posts on both ends
			for side: float in [-1.0, 1.0]:
				var ax := side * half
				# Forged bronze mounting collar foot & living greenhouse vine wrap
				var foot := PackedVector2Array([
					Vector2(ax + side * 18.0, 22.0),
					Vector2(ax + side * 13.0, 8.0),
					Vector2(ax - side * 5.0, 8.0),
					Vector2(ax - side * 6.0, 22.0),
				])
				draw_colored_polygon(foot, HOST_SCRIPT.BRASS_DARK)
				draw_polyline(foot, HOST_SCRIPT.GREEN_INK, 2.0, false)
				draw_line(Vector2(ax - side * 4.0, 15.0), Vector2(ax + side * 14.0, 18.0), HOST_SCRIPT.STEM_GREEN, 2.4, false)
				# Carved bone-ivory scrolled harp stanchion post
				var bone_post := PackedVector2Array([
					Vector2(ax + side * 13.0, 12.0),
					Vector2(ax + side * 10.0, -18.0),
					Vector2(ax + side * 3.0, -24.0),
					Vector2(ax - side * 4.0, -12.0),
					Vector2(ax - side * 3.0, 12.0),
				])
				draw_colored_polygon(bone_post, HOST_SCRIPT.BONE_IVORY)
				draw_polyline(bone_post, HOST_SCRIPT.GREEN_INK, 2.2, false)
				draw_line(Vector2(ax + side * 5.0, -18.0), Vector2(ax + side * 7.0, 9.0), HOST_SCRIPT.BONE_SHADE, 1.8, false)
				# Bronze tuning-peg winged turn-key jutting outward
				var peg_root := Vector2(ax + side * 10.0, -8.0)
				var peg_tip := Vector2(ax + side * 22.0, -14.0)
				draw_line(peg_root, peg_tip, HOST_SCRIPT.GREEN_INK, 5.0, false)
				draw_line(peg_root, peg_tip, HOST_SCRIPT.BRASS_MID, 2.6, false)
				draw_circle(peg_tip, 4.2, HOST_SCRIPT.GREEN_INK)
				draw_circle(peg_tip, 2.8, HOST_SCRIPT.BRASS_SPEC)
				# Wound crimson-silk spool drum seated on bronze axle
				draw_circle(Vector2(ax, 0.0), 8.2, HOST_SCRIPT.GREEN_INK)
				draw_circle(Vector2(ax, 0.0), 6.2, HOST_SCRIPT.SILK_DEEP)
				draw_arc(Vector2(ax, 0.0), 6.2, 0.0, TAU, 16, HOST_SCRIPT.BRASS_MID, 2.0, false)
				draw_circle(Vector2(ax, 0.0), 2.8, HOST_SCRIPT.POLLEN_GOLD)
				prims += 14

		# 2. Transient golden resonance ripple arcs above & echoing below on pluck
		if harmonic_timer > 0.0:
			var p := clampf(1.0 - harmonic_timer / 0.82, 0.0, 1.0)
			var flash_mult := 0.55 if reduced_flash else 1.0
			for ring_i in 3:
				var rp := fmod(p + float(ring_i) * 0.30, 1.0)
				var arc_y := -10.0 - rp * 54.0
				var arc_w := half * (0.48 + rp * 0.44)
				var alpha := (1.0 - rp) * 0.62 * flash_mult
				var ripple_col := Color(HOST_SCRIPT.POLLEN_GOLD.r, HOST_SCRIPT.POLLEN_GOLD.g, HOST_SCRIPT.POLLEN_GOLD.b, alpha)
				var wave := PackedVector2Array()
				for w_i in 9:
					var wu := float(w_i) / 8.0
					var wx := lerpf(-arc_w, arc_w, wu)
					var wy := arc_y - sin(wu * PI) * (10.0 + rp * 8.0)
					wave.append(Vector2(wx, wy))
				draw_polyline(wave, ripple_col, 2.2 - rp * 0.9, false)
				if ring_i < 2:
					var echo := PackedVector2Array()
					for e_i in 7:
						var eu := float(e_i) / 6.0
						var ex := lerpf(-arc_w * 0.72, arc_w * 0.72, eu)
						var ey := 8.0 + rp * 22.0 + sin(eu * PI) * (5.0 + rp * 4.0)
						echo.append(Vector2(ex, ey))
					draw_polyline(echo, Color(HOST_SCRIPT.HARP_CORD.r, HOST_SCRIPT.HARP_CORD.g, HOST_SCRIPT.HARP_CORD.b, alpha * 0.55), 1.4, false)
				prims += 2

		# 3. Multi-strand wound crimson harp cord with standing-wave harmonic nodes
		var segments := 18
		var cord_pts := PackedVector2Array()
		var overtone_pts := PackedVector2Array()
		var sub_pts := PackedVector2Array()
		var wave_phase := sin(_osc_clock * 46.0) * pluck_amplitude
		var overtone_phase := sin(_osc_clock * 92.0) * pluck_amplitude * 0.46
		var third_phase := sin(_osc_clock * 138.0) * pluck_amplitude * 0.22
		for i in range(segments + 1):
			var u := float(i) / float(segments)
			var cx := lerpf(-half, half, u)
			var fund := sin(u * PI) * wave_phase
			var over2 := sin(u * PI * 2.0) * overtone_phase
			var over3 := sin(u * PI * 3.0) * third_phase
			var cy := fund + over3 * 0.4
			cord_pts.append(Vector2(cx, cy))
			overtone_pts.append(Vector2(cx, -fund * 0.35 + over2 - 2.2))
			sub_pts.append(Vector2(cx, cy + 4.5 - sin(u * PI) * wave_phase * 0.45))
		if not cat_art_drawn:
			draw_polyline(sub_pts, HOST_SCRIPT.BRASS_DARK, 2.2, false)
			draw_polyline(sub_pts, HOST_SCRIPT.BRASS_MID, 1.0, false)
			draw_polyline(cord_pts, HOST_SCRIPT.GREEN_INK, 5.8, false)
			draw_polyline(cord_pts, HOST_SCRIPT.SILK_DEEP, 3.8, false)
			draw_polyline(cord_pts, HOST_SCRIPT.HARP_CORD, 2.2, false)
			# Helical brass wire-winding wrap ticks along the crimson cord
			for wrap_i in range(1, segments):
				var pt := cord_pts[wrap_i]
				draw_line(pt + Vector2(-1.4, -2.0), pt + Vector2(1.4, 2.0), HOST_SCRIPT.BRASS_SPEC, 1.1, false)
				if wrap_i % 3 == 0:
					draw_circle(pt, 1.2, HOST_SCRIPT.POLLEN_GOLD)
			prims += 24
		else:
			if pluck_amplitude > 0.35:
				draw_polyline(cord_pts, Color(HOST_SCRIPT.HARP_CORD.r, HOST_SCRIPT.HARP_CORD.g, HOST_SCRIPT.HARP_CORD.b, 0.85), 2.0, false)
			prims += 6
		# Standing-wave overtone harmonic filament & nodal beads on pluck
		if pluck_amplitude > 0.35 or harmonic_timer > 0.0:
			var node_alpha := clampf(maxf(pluck_amplitude / 16.0, harmonic_timer / 0.82), 0.25, 1.0) * (0.65 if reduced_flash else 1.0)
			draw_polyline(overtone_pts, Color(HOST_SCRIPT.POLLEN_GOLD.r, HOST_SCRIPT.POLLEN_GOLD.g, HOST_SCRIPT.POLLEN_GOLD.b, 0.85 * node_alpha), 1.6, false)
			for node_u: float in [0.25, 0.5, 0.75]:
				var nx := lerpf(-half, half, node_u)
				var ny := sin(node_u * PI) * wave_phase * 0.35
				draw_circle(Vector2(nx, ny), 3.6, Color(HOST_SCRIPT.POLLEN_GOLD.r, HOST_SCRIPT.POLLEN_GOLD.g, HOST_SCRIPT.POLLEN_GOLD.b, 0.78 * node_alpha))
				draw_circle(Vector2(nx, ny), 1.6, Color(HOST_SCRIPT.DEWDROP_CORE.r, HOST_SCRIPT.DEWDROP_CORE.g, HOST_SCRIPT.DEWDROP_CORE.b, 0.90 * node_alpha))
			prims += 7

		# Center carved bone-and-gold harmonic bridge bead + upward launch chevron
		var mid_y := wave_phase
		draw_circle(Vector2(0.0, mid_y), 4.6, HOST_SCRIPT.GREEN_INK)
		draw_circle(Vector2(0.0, mid_y), 3.0, HOST_SCRIPT.BONE_IVORY)
		draw_circle(Vector2(0.0, mid_y), 1.5, HOST_SCRIPT.POLLEN_GOLD)
		var chevron := PackedVector2Array([
			Vector2(-8.0, mid_y - 6.0),
			Vector2(0.0, mid_y - 14.0),
			Vector2(8.0, mid_y - 6.0),
		])
		draw_polyline(chevron, HOST_SCRIPT.HARP_GLOW, 2.2, false)
		prims += 4

		# 4. Harmonic pollen motes
		for m in harmonic_motes:
			var t := clampf(1.0 - float(m.age) / maxf(0.01, float(m.life)), 0.0, 1.0)
			var ma := (0.58 if reduced_flash else 0.84) * t
			draw_circle(m.pos as Vector2, float(m.r) * t, Color(HOST_SCRIPT.POLLEN_GOLD.r, HOST_SCRIPT.POLLEN_GOLD.g, HOST_SCRIPT.POLLEN_GOLD.b, ma))
			prims += 1
		_last_primitive_count = prims
