extends Node2D
## Dynamic world-space ground contact shadows (z=-1) for Player, Enemies, Bosses, and NPCs.
## Keeps Player.tscn and EnemyActor node trees 100% untouched (preserving 160x160 idle pixel
## lock and isolated enemy hit-flash pixel stages).

const LEVEL_HOST := preload("res://scripts/level_host.gd")

const CONTACT_SHADOW_Z := -1
const PLAYER_BASE_SIZE := Vector2(44.0, 11.0)
const PLAYER_MAX_DROP := 220.0
const ENEMY_MAX_DROP := 180.0
const FLYING_MAX_DROP := 240.0
const VIEW_CULL_MARGIN := 160.0
const SHADOW_INK := Color(0.0196, 0.0314, 0.0431, 1.0) # #05080b
const SHADOW_PEAK_ALPHA := 0.60

static var _shadow_tex: Texture2D

var theme_id := "moss_cavern"
var region_id := ""
var last_player_shadow_alpha := 0.0
var last_player_shadow_size := Vector2.ZERO
var last_player_shadow_pos := Vector2.ZERO

var _centers := PackedVector2Array()
var _sizes := PackedVector2Array()
var _angles := PackedFloat32Array()
var _alphas := PackedFloat32Array()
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
	shadow_texture()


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
	if not (p_var is Node2D):
		return
	var player := p_var as Node2D
	if not is_instance_valid(player) or player.is_queued_for_deletion() or not player.is_visible_in_tree():
		return
	var hp_val: Variant = player.get("hp")
	if (hp_val is int or hp_val is float) and float(hp_val) <= 0.0:
		return
	var grounded: bool = player.has_method("is_on_floor") and (player.call("is_on_floor") == true)
	var feet_world := player.global_position
	var squash_w := 1.0
	var land_val: Variant = player.get("land_timer")
	if (land_val is float or land_val is int) and float(land_val) > 0.0:
		squash_w = 1.0 + clampf(float(land_val) / 0.12, 0.0, 1.0) * 0.10
	if grounded:
		var normal := Vector2.UP
		if player.has_method("get_floor_normal"):
			var fn: Variant = player.call("get_floor_normal")
			if fn is Vector2 and (fn as Vector2).length_squared() > 0.01:
				normal = fn as Vector2
		var angle := clampf(atan2(normal.x, -normal.y), -0.65, 0.65)
		var sz := Vector2(PLAYER_BASE_SIZE.x * squash_w, PLAYER_BASE_SIZE.y)
		var local_pos := to_local(feet_world + Vector2(0.0, 1.0))
		last_player_shadow_alpha = SHADOW_PEAK_ALPHA
		last_player_shadow_size = sz
		last_player_shadow_pos = local_pos
		_push_shadow(local_pos, sz, angle, 1.0)
		return
	var exclude_rids: Array[RID] = []
	if player is CollisionObject2D:
		exclude_rids.append((player as CollisionObject2D).get_rid())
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
	var air_size := Vector2(PLAYER_BASE_SIZE.x * lerpf(0.40, 1.0, t), PLAYER_BASE_SIZE.y * lerpf(0.48, 1.0, t))
	var air_local := to_local(hit_pos + Vector2(0.0, 1.0))
	last_player_shadow_alpha = SHADOW_PEAK_ALPHA * mult
	last_player_shadow_size = air_size
	last_player_shadow_pos = air_local
	_push_shadow(air_local, air_size, air_angle, mult)


func _collect_enemy_shadows(host: Node, space: PhysicsDirectSpaceState2D, cull_rect: Rect2) -> void:
	var tree := get_tree()
	if tree == null:
		return
	var has_host := is_instance_valid(host)
	var has_cull := cull_rect.size.x > 1.0
	for node in tree.get_nodes_in_group("enemy"):
		if not (node is Node2D):
			continue
		var actor := node as Node2D
		if not is_instance_valid(actor) or actor.is_queued_for_deletion() or not actor.is_visible_in_tree():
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
		var hit := _cached_actor_ray(host, space, actor, foot_probe, max_drop, is_flying)
		if hit.is_empty():
			continue
		var ground_pos: Vector2 = hit.position
		var h := maxf(0.0, ground_pos.y - foot_probe.y)
		if h >= max_drop:
			continue
		var t := 1.0 - smoothstep(0.0, max_drop, h)
		var base_w := clampf(bwidth * 1.16, 120.0, 156.0) if is_boss else clampf(bwidth * 0.96, 34.0, 76.0)
		var base_h := 22.0 if is_boss else 10.5
		var base_mult := 0.58 if is_flying else (0.95 if is_boss else 0.86)
		var mult := base_mult * t * t
		if mult <= 0.02:
			continue
		var normal: Vector2 = hit.get("normal", Vector2.UP)
		var angle := clampf(atan2(normal.x, -normal.y), -0.60, 0.60)
		var sz := Vector2(base_w * lerpf(0.45, 1.0, t), base_h * lerpf(0.52, 1.0, t))
		_push_shadow(to_local(ground_pos + Vector2(0.0, 1.0)), sz, angle, mult)


func _collect_npc_shadows(host: Node, space: PhysicsDirectSpaceState2D, cull_rect: Rect2) -> void:
	var tree := get_tree()
	if tree == null:
		return
	var has_host := is_instance_valid(host)
	var has_cull := cull_rect.size.x > 1.0
	for node in tree.get_nodes_in_group("npc_sound_landmark"):
		if not (node is Node2D):
			continue
		var npc := node as Node2D
		if not is_instance_valid(npc) or npc.is_queued_for_deletion() or not npc.is_visible_in_tree():
			continue
		if has_host and not LEVEL_HOST.owns(host, npc):
			continue
		var gpos := npc.global_position
		if has_cull and not cull_rect.has_point(gpos):
			continue
		var hit := _cached_actor_ray(host, space, npc, gpos, 96.0, false)
		var shadow_world := gpos + Vector2(0.0, 1.0)
		var angle := 0.0
		if not hit.is_empty():
			shadow_world = (hit.position as Vector2) + Vector2(0.0, 1.0)
			var normal: Vector2 = hit.get("normal", Vector2.UP)
			angle = clampf(atan2(normal.x, -normal.y), -0.55, 0.55)
		_push_shadow(to_local(shadow_world), Vector2(46.0, 11.5), angle, 0.84)


func _cached_actor_ray(host: Node, space: PhysicsDirectSpaceState2D, actor: Node2D, foot_probe: Vector2, max_drop: float, is_flying: bool) -> Dictionary:
	var iid := actor.get_instance_id()
	if _ray_cache.has(iid):
		var cached: Dictionary = _ray_cache[iid]
		var prev_probe: Vector2 = cached.probe
		var age_frames := _frame_counter - int(cached.frame)
		if prev_probe.distance_squared_to(foot_probe) <= 4.0 and (not is_flying or age_frames < 6):
			return cached.hit
	var exclude_rids: Array[RID] = []
	if actor is CollisionObject2D:
		exclude_rids.append((actor as CollisionObject2D).get_rid())
	var hit := _cast_ground_ray(host, space, foot_probe + Vector2(0.0, -14.0), foot_probe + Vector2(0.0, max_drop), exclude_rids)
	_ray_cache[iid] = {"probe": foot_probe, "frame": _frame_counter, "hit": hit}
	return hit


func _cast_ground_ray(host: Node, space: PhysicsDirectSpaceState2D, from_world: Vector2, to_world: Vector2, exclude: Array[RID]) -> Dictionary:
	var best_hit := {}
	if space != null:
		var query := PhysicsRayQueryParameters2D.create(from_world, to_world, 1, exclude)
		query.hit_from_inside = false
		best_hit = space.intersect_ray(query)
	if best_hit.is_empty() and is_instance_valid(host):
		var cw: Variant = host.get("cave_world")
		if cw is Node and is_instance_valid(cw) and cw.has_method("rock_ray_hit"):
			var rock_hit: Dictionary = cw.rock_ray_hit(from_world, to_world)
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


func _push_shadow(center_local: Vector2, size_px: Vector2, angle_rad: float, alpha_mult: float) -> void:
	var idx := _shadow_count
	if idx >= _centers.size():
		var cap := maxi(16, _centers.size() * 2)
		_centers.resize(cap)
		_sizes.resize(cap)
		_angles.resize(cap)
		_alphas.resize(cap)
	_centers[idx] = center_local
	_sizes[idx] = size_px
	_angles[idx] = angle_rad
	_alphas[idx] = clampf(alpha_mult, 0.0, 1.0)
	_shadow_count = idx + 1


func _draw() -> void:
	if _shadow_count <= 0:
		return
	var tex := shadow_texture()
	if tex == null:
		return
	for i in _shadow_count:
		var sz := _sizes[i]
		draw_set_transform(_centers[i], _angles[i], Vector2.ONE)
		draw_texture_rect(tex, Rect2(-sz * 0.5, sz), false, Color(1.0, 1.0, 1.0, _alphas[i]))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
