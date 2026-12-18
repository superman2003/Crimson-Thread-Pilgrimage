extends Node2D
## Dynamic world-space ground contact shadows (z=-1) for Player, Enemies, Bosses, and NPCs.
## Renders platform-ledge-clipped dual-umbra grounding shadows (soft outer penumbra wash +
## tighter dark inner contact umbra when drop_distance < 18px) while keeping Player.tscn
## and EnemyActor node trees 100% untouched.

const LEVEL_HOST := preload("res://scripts/level_host.gd")

const CONTACT_SHADOW_Z := -1
const PLAYER_BASE_SIZE := Vector2(44.0, 11.0)
const PLAYER_MAX_DROP := 220.0
const ENEMY_MAX_DROP := 180.0
const FLYING_MAX_DROP := 240.0
const VIEW_CULL_MARGIN := 160.0
const SHADOW_INK := Color(0.0196, 0.0314, 0.0431, 1.0) # #05080b
const SHADOW_PEAK_ALPHA := 0.60
const UMBRA_INK := Color(0.0118, 0.0196, 0.0314, 1.0) # #030508
const UMBRA_PEAK_ALPHA := 0.72
const UMBRA_MAX_DROP := 18.0
const UMBRA_WIDTH_RATIO := 0.56
const UMBRA_HEIGHT_RATIO := 0.58
const PENUMBRA_SPREAD_DROP := 56.0
const ENEMY_PENUMBRA_MAX_SCALE := 1.14
const EDGE_PROBE_UP := 14.0
const EDGE_PROBE_DOWN := 18.0
const EDGE_CONTINUITY_TOL := 15.0
const EDGE_MIN_FLOOR_NORMAL_Y := -0.45
const EDGE_TRIM_INSET := 1.0
const MIN_SHADOW_WIDTH := 5.0
const LEDGE_BINARY_STEPS := 4

static var _shadow_tex: Texture2D
static var _umbra_tex: Texture2D

var theme_id := "moss_cavern"
var region_id := ""
var last_player_shadow_alpha := 0.0
var last_player_shadow_size := Vector2.ZERO
var last_player_shadow_pos := Vector2.ZERO
var last_player_umbra_alpha := 0.0
var last_player_umbra_size := Vector2.ZERO
var last_player_ledge_clipped := false
var last_player_drop_distance := 0.0

var _centers := PackedVector2Array()
var _sizes := PackedVector2Array()
var _angles := PackedFloat32Array()
var _alphas := PackedFloat32Array()
var _umbra_sizes := PackedVector2Array()
var _umbra_alphas := PackedFloat32Array()
var _shadow_count := 0
var _ray_cache: Dictionary = {}
var _frame_counter := 0


static func shadow_texture() -> Texture2D:
	if _shadow_tex != null:
		return _shadow_tex
	var w := 64
	var h := 32
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var hw := float(w) * 0.5
	var hh := float(h) * 0.5
	for y in h:
		var ny := (float(y) + 0.5 - hh) / (hh - 0.5)
		for x in w:
			var nx := (float(x) + 0.5 - hw) / (hw - 0.5)
			var r := sqrt(nx * nx + ny * ny)
			var falloff := pow(maxf(0.0, 1.0 - smoothstep(0.06, 1.0, r)), 1.65)
			img.set_pixel(x, y, Color(SHADOW_INK.r, SHADOW_INK.g, SHADOW_INK.b, SHADOW_PEAK_ALPHA * falloff))
	_shadow_tex = ImageTexture.create_from_image(img)
	return _shadow_tex


static func umbra_texture() -> Texture2D:
	if _umbra_tex != null:
		return _umbra_tex
	var w := 48
	var h := 24
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var hw := float(w) * 0.5
	var hh := float(h) * 0.5
	for y in h:
		var ny := (float(y) + 0.5 - hh) / (hh - 0.5)
		for x in w:
			var nx := (float(x) + 0.5 - hw) / (hw - 0.5)
			var r := sqrt(nx * nx + ny * ny)
			var falloff := pow(maxf(0.0, 1.0 - smoothstep(0.22, 1.0, r)), 2.1)
			img.set_pixel(x, y, Color(UMBRA_INK.r, UMBRA_INK.g, UMBRA_INK.b, UMBRA_PEAK_ALPHA * falloff))
	_umbra_tex = ImageTexture.create_from_image(img)
	return _umbra_tex


func configure(theme: String, chapter: Dictionary) -> void:
	name = "WorldContactShadows"
	z_as_relative = false
	z_index = CONTACT_SHADOW_Z
	theme_id = theme
	region_id = String(chapter.get("id", ""))
	_shadow_count = 0
	_ray_cache.clear()
	last_player_shadow_alpha = 0.0
	last_player_shadow_size = Vector2.ZERO
	last_player_shadow_pos = Vector2.ZERO
	last_player_umbra_alpha = 0.0
	last_player_umbra_size = Vector2.ZERO
	last_player_ledge_clipped = false
	last_player_drop_distance = 0.0
	shadow_texture()
	umbra_texture()


func _ready() -> void:
	z_as_relative = false
	z_index = CONTACT_SHADOW_Z


func active_shadow_count() -> int:
	return _shadow_count


func _process(_delta: float) -> void:
	sync_shadows()


func sync_shadows() -> void:
	if not is_inside_tree() or not is_visible_in_tree():
		return
	var host := LEVEL_HOST.of(self)
	if is_instance_valid(host) and not LEVEL_HOST.owns(host, self):
		return
	_shadow_count = 0
	last_player_shadow_alpha = 0.0
	last_player_shadow_size = Vector2.ZERO
	last_player_umbra_alpha = 0.0
	last_player_umbra_size = Vector2.ZERO
	last_player_ledge_clipped = false
	last_player_drop_distance = 0.0
	_frame_counter += 1
	if _ray_cache.size() > 128 and (_frame_counter % 60) == 0:
		_prune_ray_cache()
	var world_2d := get_world_2d()
	var space := world_2d.direct_space_state if world_2d != null else null
	var cull_rect := _compute_world_cull_rect()
	_collect_player_shadow(host, space)
	_collect_enemy_shadows(host, space, cull_rect)
	_collect_npc_shadows(host, space, cull_rect)
	queue_redraw()


func _collect_player_shadow(host: Node, space: PhysicsDirectSpaceState2D) -> void:
	if not is_instance_valid(host):
		return
	var p_var: Variant = host.get("player")
	if not is_instance_valid(p_var) or not (p_var is Node2D):
		return
	var player := p_var as Node2D
	if player.is_queued_for_deletion() or not player.is_visible_in_tree():
		return
	var hp_val: Variant = player.get("hp")
	if (hp_val is int or hp_val is float) and float(hp_val) <= 0.0:
		return
	var grounded: bool = player.has_method("is_on_floor") and (player.call("is_on_floor") == true)
	var feet_world := player.global_position
	var exclude_rids: Array[RID] = []
	if player is CollisionObject2D:
		exclude_rids.append((player as CollisionObject2D).get_rid())
	var squash_w := 1.0
	var squash_h := 1.0
	var land_frac := 0.0
	var land_val: Variant = player.get("land_timer")
	if (land_val is float or land_val is int) and float(land_val) > 0.0:
		land_frac = clampf(float(land_val) / 0.12, 0.0, 1.0)
		squash_w = 1.0 + land_frac * 0.12
		squash_h = 1.0 - land_frac * 0.08
	if grounded:
		var normal := Vector2.UP
		if player.has_method("get_floor_normal"):
			var fn: Variant = player.call("get_floor_normal")
			if fn is Vector2 and (fn as Vector2).length_squared() > 0.01:
				normal = fn as Vector2
		var angle := clampf(atan2(normal.x, -normal.y), -0.65, 0.65)
		var desired_w := PLAYER_BASE_SIZE.x * squash_w
		var desired_h := PLAYER_BASE_SIZE.y * squash_h
		var clip := _clip_shadow_to_ledge(host, space, feet_world, angle, desired_w, exclude_rids)
		if clip.y < MIN_SHADOW_WIDTH:
			return
		var tangent := Vector2(cos(angle), sin(angle))
		var local_pos := to_local(feet_world + tangent * clip.x + Vector2(0.0, 1.0))
		var sz := Vector2(clip.y, desired_h)
		var umbra_w := minf(clip.y * 0.92, desired_w * UMBRA_WIDTH_RATIO)
		var umbra_sz := Vector2(umbra_w, desired_h * UMBRA_HEIGHT_RATIO)
		var umbra_mult := clampf(0.88 + land_frac * 0.12, 0.0, 1.0)
		last_player_shadow_alpha = SHADOW_PEAK_ALPHA
		last_player_shadow_size = sz
		last_player_shadow_pos = local_pos
		last_player_umbra_alpha = UMBRA_PEAK_ALPHA * umbra_mult
		last_player_umbra_size = umbra_sz
		last_player_ledge_clipped = clip.z > 0.5
		last_player_drop_distance = 0.0
		_push_shadow(local_pos, sz, angle, 1.0, umbra_sz, umbra_mult)
		return
	var hit := _cast_ground_ray(host, space, feet_world + Vector2(0.0, -4.0), feet_world + Vector2(0.0, PLAYER_MAX_DROP), exclude_rids)
	if hit.is_empty():
		return
	var hit_pos: Vector2 = hit.position
	var h := maxf(0.0, hit_pos.y - feet_world.y)
	if h >= PLAYER_MAX_DROP:
		return
	var t := 1.0 - smoothstep(0.0, PLAYER_MAX_DROP, h)
	var mult := t * t
	if mult <= 0.02:
		return
	var hit_normal: Vector2 = hit.get("normal", Vector2.UP)
	var air_angle := clampf(atan2(hit_normal.x, -hit_normal.y), -0.65, 0.65)
	var lift_t := smoothstep(0.0, PENUMBRA_SPREAD_DROP, h)
	var high_t := smoothstep(PENUMBRA_SPREAD_DROP, PLAYER_MAX_DROP, h)
	var spread_w := lerpf(1.0, 1.18, lift_t) * lerpf(1.0, 0.58, high_t)
	var spread_h := lerpf(1.0, 1.24, lift_t) * lerpf(1.0, 0.62, high_t)
	var desired_air_w := PLAYER_BASE_SIZE.x * spread_w
	var desired_air_h := PLAYER_BASE_SIZE.y * spread_h
	var clip := _clip_shadow_to_ledge(host, space, hit_pos, air_angle, desired_air_w, exclude_rids)
	if clip.y < MIN_SHADOW_WIDTH:
		return
	var tangent := Vector2(cos(air_angle), sin(air_angle))
	var air_local := to_local(hit_pos + tangent * clip.x + Vector2(0.0, 1.0))
	var air_size := Vector2(clip.y, desired_air_h)
	var umbra_sz := Vector2.ZERO
	var umbra_mult := 0.0
	if h < UMBRA_MAX_DROP:
		var contact_t := 1.0 - smoothstep(0.0, UMBRA_MAX_DROP, h)
		umbra_mult = 0.88 * contact_t * contact_t
		var u_w := minf(clip.y * 0.92, PLAYER_BASE_SIZE.x * UMBRA_WIDTH_RATIO * lerpf(1.16, 1.0, contact_t))
		var u_h := PLAYER_BASE_SIZE.y * UMBRA_HEIGHT_RATIO * lerpf(1.14, 1.0, contact_t)
		umbra_sz = Vector2(u_w, u_h)
	last_player_shadow_alpha = SHADOW_PEAK_ALPHA * mult
	last_player_shadow_size = air_size
	last_player_shadow_pos = air_local
	last_player_umbra_alpha = UMBRA_PEAK_ALPHA * umbra_mult
	last_player_umbra_size = umbra_sz
	last_player_ledge_clipped = clip.z > 0.5
	last_player_drop_distance = h
	_push_shadow(air_local, air_size, air_angle, mult, umbra_sz, umbra_mult)


func _collect_enemy_shadows(host: Node, space: PhysicsDirectSpaceState2D, cull_rect: Rect2) -> void:
	var tree := get_tree()
	if tree == null:
		return
	var has_host := is_instance_valid(host)
	var has_cull := cull_rect.size.x > 1.0
	for node in tree.get_nodes_in_group("enemy"):
		if not is_instance_valid(node) or not (node is Node2D):
			continue
		var actor := node as Node2D
		if actor.is_queued_for_deletion() or not actor.is_visible_in_tree():
			continue
		if has_host and not LEVEL_HOST.owns(host, actor):
			continue
		if actor.has_meta("world_residency_active") and actor.get_meta("world_residency_active") == false:
			continue
		# Safe Variant equality checks: non-EnemyActor members (e.g. BellTongueTarget) may lack properties.
		if actor.get("dying") == true:
			continue
		var gpos := actor.global_position
		if has_cull and not cull_rect.has_point(gpos):
			continue
		var is_boss: bool = (actor.get("is_boss") == true)
		var clearance_val: Variant = actor.get("ground_clearance")
		var clearance := float(clearance_val) if (clearance_val is float or clearance_val is int) else 36.0
		var bsize_val: Variant = actor.get("body_size")
		var bwidth := (bsize_val as Vector2).x if (bsize_val is Vector2 and (bsize_val as Vector2).x > 4.0) else (128.0 if is_boss else 48.0)
		var loco_val: Variant = actor.get("locomotion")
		var is_flying := (loco_val is String and String(loco_val) != "ground")
		var foot_probe := gpos + Vector2(0.0, clearance)
		var max_drop := FLYING_MAX_DROP if (is_flying or is_boss) else ENEMY_MAX_DROP
		var base_w := clampf(bwidth * 1.16, 120.0, 156.0) if is_boss else clampf(bwidth * 0.96, 34.0, 76.0)
		var base_h := 22.0 if is_boss else 10.5
		var cached := _cached_actor_ground(host, space, actor, foot_probe, max_drop, is_flying, base_w * ENEMY_PENUMBRA_MAX_SCALE)
		var hit: Dictionary = cached.hit
		if hit.is_empty():
			continue
		var ground_pos: Vector2 = hit.position
		var h := maxf(0.0, ground_pos.y - foot_probe.y)
		if h >= max_drop:
			continue
		var t := 1.0 - smoothstep(0.0, max_drop, h)
		var base_mult := 0.58 if is_flying else (0.95 if is_boss else 0.86)
		var mult := base_mult * t * t
		if mult <= 0.02:
			continue
		var normal: Vector2 = hit.get("normal", Vector2.UP)
		var angle := clampf(atan2(normal.x, -normal.y), -0.60, 0.60)
		var lift_t := smoothstep(0.0, PENUMBRA_SPREAD_DROP, h)
		var high_t := smoothstep(PENUMBRA_SPREAD_DROP, max_drop, h)
		var desired_w := base_w * lerpf(1.0, ENEMY_PENUMBRA_MAX_SCALE, lift_t) * lerpf(1.0, 0.54, high_t)
		var desired_h := base_h * lerpf(1.0, 1.18, lift_t) * lerpf(1.0, 0.58, high_t)
		var support_bounds: Vector2 = cached.support_bounds
		var clip := _clip_width_to_support_bounds(support_bounds, desired_w)
		var clipped_w := clip.y
		if clipped_w < MIN_SHADOW_WIDTH:
			continue
		var tangent := Vector2(cos(angle), sin(angle))
		var center_offset := clip.x
		var umbra_sz := Vector2.ZERO
		var umbra_mult := 0.0
		if h < UMBRA_MAX_DROP and not is_flying:
			var contact_t := 1.0 - smoothstep(0.0, UMBRA_MAX_DROP, h)
			umbra_mult = base_mult * contact_t * contact_t
			var u_w := minf(clipped_w * 0.92, base_w * UMBRA_WIDTH_RATIO * lerpf(1.14, 1.0, contact_t))
			var u_h := base_h * UMBRA_HEIGHT_RATIO * lerpf(1.12, 1.0, contact_t)
			umbra_sz = Vector2(u_w, u_h)
		_push_shadow(to_local(ground_pos + tangent * center_offset + Vector2(0.0, 1.0)), Vector2(clipped_w, desired_h), angle, mult, umbra_sz, umbra_mult)


func _collect_npc_shadows(host: Node, space: PhysicsDirectSpaceState2D, cull_rect: Rect2) -> void:
	var tree := get_tree()
	if tree == null:
		return
	var has_host := is_instance_valid(host)
	var has_cull := cull_rect.size.x > 1.0
	for node in tree.get_nodes_in_group("npc_sound_landmark"):
		if not is_instance_valid(node) or not (node is Node2D):
			continue
		var npc := node as Node2D
		if npc.is_queued_for_deletion() or not npc.is_visible_in_tree():
			continue
		if has_host and not LEVEL_HOST.owns(host, npc):
			continue
		var gpos := npc.global_position
		if has_cull and not cull_rect.has_point(gpos):
			continue
		var npc_w := 46.0
		var npc_h := 11.5
		var cached := _cached_actor_ground(host, space, npc, gpos, 96.0, false, npc_w)
		var hit: Dictionary = cached.hit
		var shadow_world := gpos + Vector2(0.0, 1.0)
		var angle := 0.0
		var final_w := npc_w
		var h := 0.0
		if not hit.is_empty():
			var hit_pos: Vector2 = hit.position
			h = maxf(0.0, hit_pos.y - gpos.y)
			var normal: Vector2 = hit.get("normal", Vector2.UP)
			angle = clampf(atan2(normal.x, -normal.y), -0.55, 0.55)
			var support_bounds: Vector2 = cached.support_bounds
			var clip := _clip_width_to_support_bounds(support_bounds, npc_w)
			if clip.y < MIN_SHADOW_WIDTH:
				continue
			final_w = clip.y
			var tangent := Vector2(cos(angle), sin(angle))
			shadow_world = hit_pos + tangent * clip.x + Vector2(0.0, 1.0)
		var umbra_sz := Vector2.ZERO
		var umbra_mult := 0.0
		if h < UMBRA_MAX_DROP:
			var contact_t := 1.0 - smoothstep(0.0, UMBRA_MAX_DROP, h)
			umbra_mult = 0.84 * contact_t * contact_t
			umbra_sz = Vector2(minf(final_w * 0.92, npc_w * UMBRA_WIDTH_RATIO), npc_h * UMBRA_HEIGHT_RATIO)
		_push_shadow(to_local(shadow_world), Vector2(final_w, npc_h), angle, 0.84, umbra_sz, umbra_mult)


func _cached_actor_ground(host: Node, space: PhysicsDirectSpaceState2D, actor: Node2D, foot_probe: Vector2, max_drop: float, is_flying: bool, probe_w: float) -> Dictionary:
	var iid := actor.get_instance_id()
	if _ray_cache.has(iid):
		var cached: Dictionary = _ray_cache[iid]
		var prev_probe: Vector2 = cached.probe
		var age_frames := _frame_counter - int(cached.frame)
		if prev_probe.distance_squared_to(foot_probe) <= 4.0 and absf(float(cached.probe_w) - probe_w) <= 0.5 and (not is_flying or age_frames < 6):
			return cached
	var exclude_rids: Array[RID] = []
	if actor is CollisionObject2D:
		exclude_rids.append((actor as CollisionObject2D).get_rid())
	var hit := _cast_ground_ray(host, space, foot_probe + Vector2(0.0, -14.0), foot_probe + Vector2(0.0, max_drop), exclude_rids)
	var support_bounds := Vector2(-probe_w * 0.5, probe_w * 0.5)
	if not hit.is_empty():
		var hit_pos: Vector2 = hit.position
		var normal: Vector2 = hit.get("normal", Vector2.UP)
		var angle := clampf(atan2(normal.x, -normal.y), -0.60, 0.60)
		support_bounds = _probe_ledge_support_bounds(host, space, hit_pos, angle, probe_w, exclude_rids)
	var entry := {"probe": foot_probe, "probe_w": probe_w, "frame": _frame_counter, "hit": hit, "support_bounds": support_bounds}
	_ray_cache[iid] = entry
	return entry


func _has_rock_ray(host: Node) -> bool:
	if not is_instance_valid(host):
		return false
	var cw: Variant = host.get("cave_world")
	return is_instance_valid(cw) and cw is Node and (cw as Node).has_method("rock_ray_hit")


func _has_floor_support(host: Node, space: PhysicsDirectSpaceState2D, surface_world: Vector2, tangent: Vector2, offset: float, exclude: Array[RID]) -> bool:
	var pt := surface_world + tangent * offset
	var hit := _cast_ground_ray(host, space, pt + Vector2(0.0, -EDGE_PROBE_UP), pt + Vector2(0.0, EDGE_PROBE_DOWN), exclude)
	if hit.is_empty():
		return false
	var hit_pos: Vector2 = hit.position
	if absf(hit_pos.y - pt.y) > EDGE_CONTINUITY_TOL:
		return false
	var hit_normal: Vector2 = hit.get("normal", Vector2.UP)
	return hit_normal.y <= EDGE_MIN_FLOOR_NORMAL_Y


func _search_ledge_edge(host: Node, space: PhysicsDirectSpaceState2D, surface_world: Vector2, tangent: Vector2, solid_off: float, empty_off: float, exclude: Array[RID]) -> float:
	var lo := solid_off
	var hi := empty_off
	for _step in LEDGE_BINARY_STEPS:
		var mid := (lo + hi) * 0.5
		if _has_floor_support(host, space, surface_world, tangent, mid, exclude):
			lo = mid
		else:
			hi = mid
	return lo


func _probe_ledge_support_bounds(host: Node, space: PhysicsDirectSpaceState2D, surface_world: Vector2, angle: float, probe_w: float, exclude: Array[RID]) -> Vector2:
	var half_w := probe_w * 0.5
	if half_w <= 1.0:
		return Vector2(-half_w, half_w)
	if space == null and not _has_rock_ray(host):
		return Vector2(-half_w, half_w)
	var tangent := Vector2(cos(angle), sin(angle))
	var left_ok := _has_floor_support(host, space, surface_world, tangent, -half_w, exclude)
	var right_ok := _has_floor_support(host, space, surface_world, tangent, half_w, exclude)
	if left_ok and right_ok:
		return Vector2(-half_w, half_w)
	var center_ok := _has_floor_support(host, space, surface_world, tangent, 0.0, exclude)
	var left_bound := -half_w
	var right_bound := half_w
	if center_ok:
		if not left_ok:
			left_bound = _search_ledge_edge(host, space, surface_world, tangent, 0.0, -half_w, exclude) + EDGE_TRIM_INSET
		if not right_ok:
			right_bound = _search_ledge_edge(host, space, surface_world, tangent, 0.0, half_w, exclude) - EDGE_TRIM_INSET
	elif left_ok:
		right_bound = _search_ledge_edge(host, space, surface_world, tangent, -half_w, 0.0, exclude) - EDGE_TRIM_INSET
	elif right_ok:
		left_bound = _search_ledge_edge(host, space, surface_world, tangent, half_w, 0.0, exclude) + EDGE_TRIM_INSET
	else:
		var inner_off := half_w * 0.45
		var inner_l := _has_floor_support(host, space, surface_world, tangent, -inner_off, exclude)
		var inner_r := _has_floor_support(host, space, surface_world, tangent, inner_off, exclude)
		if not inner_l and not inner_r:
			return Vector2(-half_w, half_w)
		var anchor := -inner_off if inner_l else inner_off
		left_bound = _search_ledge_edge(host, space, surface_world, tangent, anchor, -half_w, exclude) + EDGE_TRIM_INSET
		right_bound = _search_ledge_edge(host, space, surface_world, tangent, anchor, half_w, exclude) - EDGE_TRIM_INSET
	left_bound = maxf(left_bound, -half_w)
	right_bound = minf(right_bound, half_w)
	return Vector2(left_bound, right_bound)


func _clip_width_to_support_bounds(support_bounds: Vector2, desired_w: float) -> Vector3:
	var half_w := desired_w * 0.5
	if half_w <= 1.0:
		return Vector3(0.0, desired_w, 0.0)
	var clamp_left := maxf(-half_w, support_bounds.x)
	var clamp_right := minf(half_w, support_bounds.y)
	var clipped_w := clamp_right - clamp_left
	if clipped_w < MIN_SHADOW_WIDTH:
		return Vector3(0.0, 0.0, 1.0)
	var center_off := (clamp_left + clamp_right) * 0.5
	var was_clipped := 1.0 if clipped_w < desired_w - 0.5 else 0.0
	return Vector3(center_off, clipped_w, was_clipped)


func _clip_shadow_to_ledge(host: Node, space: PhysicsDirectSpaceState2D, surface_world: Vector2, angle: float, desired_w: float, exclude: Array[RID]) -> Vector3:
	var bounds := _probe_ledge_support_bounds(host, space, surface_world, angle, desired_w, exclude)
	return _clip_width_to_support_bounds(bounds, desired_w)


func _cast_ground_ray(host: Node, space: PhysicsDirectSpaceState2D, from_world: Vector2, to_world: Vector2, exclude: Array[RID]) -> Dictionary:
	var best_hit := {}
	if space != null:
		var query := PhysicsRayQueryParameters2D.create(from_world, to_world, 1, exclude)
		query.hit_from_inside = false
		best_hit = space.intersect_ray(query)
	if best_hit.is_empty() and is_instance_valid(host):
		var cw: Variant = host.get("cave_world")
		if is_instance_valid(cw) and cw is Node and (cw as Node).has_method("rock_ray_hit"):
			var rock_hit: Dictionary = (cw as Node).call("rock_ray_hit", from_world, to_world)
			if not rock_hit.is_empty():
				best_hit = {"position": rock_hit.position, "normal": Vector2.UP}
	return best_hit


func _compute_world_cull_rect() -> Rect2:
	var vp := get_viewport()
	if vp == null:
		return Rect2()
	var screen_rect := vp.get_visible_rect()
	var canvas_xform := vp.get_canvas_transform()
	if screen_rect.size.x <= 1.0 or screen_rect.size.y <= 1.0 or absf(canvas_xform.determinant()) <= 0.0001:
		return Rect2()
	var inv := canvas_xform.affine_inverse()
	var tl := inv * screen_rect.position
	var br := inv * screen_rect.end
	return Rect2(tl, Vector2.ZERO).expand(br).grow(VIEW_CULL_MARGIN)


func _prune_ray_cache() -> void:
	var stale: Array[int] = []
	for iid in _ray_cache:
		var obj := instance_from_id(int(iid))
		if obj == null or not is_instance_valid(obj):
			stale.append(int(iid))
	for iid in stale:
		_ray_cache.erase(iid)


func _push_shadow(center_local: Vector2, size_px: Vector2, angle_rad: float, alpha_mult: float, umbra_size_px: Vector2, umbra_alpha_mult: float) -> void:
	var idx := _shadow_count
	if idx >= _centers.size():
		var cap := maxi(16, _centers.size() * 2)
		_centers.resize(cap)
		_sizes.resize(cap)
		_angles.resize(cap)
		_alphas.resize(cap)
		_umbra_sizes.resize(cap)
		_umbra_alphas.resize(cap)
	_centers[idx] = center_local
	_sizes[idx] = size_px
	_angles[idx] = angle_rad
	_alphas[idx] = clampf(alpha_mult, 0.0, 1.0)
	_umbra_sizes[idx] = umbra_size_px
	_umbra_alphas[idx] = clampf(umbra_alpha_mult, 0.0, 1.0)
	_shadow_count = idx + 1


func _draw() -> void:
	if _shadow_count <= 0:
		return
	var tex := shadow_texture()
	if tex == null:
		return
	var u_tex := umbra_texture()
	for i in _shadow_count:
		var sz := _sizes[i]
		draw_set_transform(_centers[i], _angles[i], Vector2.ONE)
		draw_texture_rect(tex, Rect2(-sz * 0.5, sz), false, Color(1.0, 1.0, 1.0, _alphas[i]))
		if u_tex != null and _umbra_alphas[i] > 0.01 and _umbra_sizes[i].x > 1.0 and _umbra_sizes[i].y > 1.0:
			var usz := _umbra_sizes[i]
			draw_texture_rect(u_tex, Rect2(-usz * 0.5, usz), false, Color(1.0, 1.0, 1.0, _umbra_alphas[i]))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
