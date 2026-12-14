class_name BreakableSecretWall
extends Area2D
## R8-5: Silksong-style three-hit breakable disguised secret wall & foreground curtain.
## Uses Area2D (never StaticBody2D, never in `hazard` or `pogo_surface`) so automated
## walk-in regressions pass unobstructed with a semi-transparent yield, while striking
## with melee / flying needle / thread skill delivers 3-stage crack, shake, debris,
## muffled echo, full collapse SFX, smooth curtain reveal, and persistent story_flags.

signal wall_hit(stage: int, source_kind: String)
signal wall_broken(clue_id: String)

const GROUP := "breakable_secret_wall"
const FLAG_PREFIX := "secret_wall_broken_"
const MAX_HITS := 3
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const DECORATIVE_MOTION := preload("res://scripts/decorative_motion.gd")
const SWEEP := preload("res://scripts/attack_sweep.gd")

const MATERIAL_PROFILES := {
	"ch01": {
		"kind": "moss_stone",
		"base": Color("3d4942"),
		"mid": Color("5b6e60"),
		"accent": Color("9ec186"),
		"mortar": Color("1f2622"),
		"seep": Color("e6d7a2"),
		"debris": Color("778c76"),
		"curtain": Color("17201b"),
		"pitch": 0.92,
	},
	"ch02": {
		"kind": "rusted_iron",
		"base": Color("4a342c"),
		"mid": Color("764c39"),
		"accent": Color("7bb0a0"),
		"mortar": Color("211816"),
		"seep": Color("eab98b"),
		"debris": Color("996145"),
		"curtain": Color("1b1615"),
		"pitch": 1.14,
	},
	"ch03": {
		"kind": "bookshelf_seam",
		"base": Color("4e443b"),
		"mid": Color("7a6b59"),
		"accent": Color("e2d6b7"),
		"mortar": Color("25201b"),
		"seep": Color("f0e2be"),
		"debris": Color("cbbd9c"),
		"curtain": Color("1f1c18"),
		"pitch": 1.06,
	},
	"ch04": {
		"kind": "gnarled_bark",
		"base": Color("3b3426"),
		"mid": Color("615139"),
		"accent": Color("9ac082"),
		"mortar": Color("1d1913"),
		"seep": Color("ebd08e"),
		"debris": Color("7d6847"),
		"curtain": Color("191711"),
		"pitch": 0.96,
	},
	"ch05": {
		"kind": "obsidian_brick",
		"base": Color("252734"),
		"mid": Color("404459"),
		"accent": Color("9da5ca"),
		"mortar": Color("12131b"),
		"seep": Color("cacce8"),
		"debris": Color("595e78"),
		"curtain": Color("10121a"),
		"pitch": 0.84,
	},
	"ch06": {
		"kind": "crown_filigree",
		"base": Color("433f4d"),
		"mid": Color("6a6378"),
		"accent": Color("e5c87e"),
		"mortar": Color("1e1b26"),
		"seep": Color("f4e0b2"),
		"debris": Color("d8ba73"),
		"curtain": Color("181620"),
		"pitch": 1.20,
	},
}

const DEFAULT_PROFILE := {
	"kind": "moss_stone",
	"base": Color("3d4942"),
	"mid": Color("5b6e60"),
	"accent": Color("9ec186"),
	"mortar": Color("1f2622"),
	"seep": Color("e6d7a2"),
	"debris": Color("778c76"),
	"curtain": Color("17201b"),
	"pitch": 0.95,
}

var clue_id: String = ""
var region_id: String = ""
var entrance_room_id: String = ""
var hidden_room_id: String = ""
var hidden_rect: Rect2 = Rect2()
var wall_orientation: String = "wall_seam"
var hidden_sign_x: float = 1.0
var material_kind: String = "moss_stone"

var hits_taken: int = 0
var is_broken: bool = false
var yielding_to_player: bool = false
var yield_alpha: float = 1.0
var curtain_reveal_alpha: float = 1.0
var curtain_alpha: float = 0.92
var shake_timer: float = 0.0
var shake_duration: float = 0.18
var shake_amplitude: float = 0.0
var shake_offset: Vector2 = Vector2.ZERO
var last_hit_source: String = ""
var sfx_event_count: int = 0
var last_sfx_stage: int = 0
var total_debris_spawned: int = 0

class ForegroundVeil extends Node2D:
	var owner_wall: Area2D

	func _draw() -> void:
		if not is_instance_valid(owner_wall):
			return
		var alpha := float(owner_wall.curtain_alpha)
		if alpha <= 0.01:
			return
		var profile: Dictionary = owner_wall.material_profile()
		owner_wall._draw_foreground_curtain_on(self, profile, alpha)


var _hit_shape: CollisionShape2D
var _veil_node: ForegroundVeil
var _facade_half: Vector2 = Vector2(28.0, 48.0)
var _hit_half: Vector2 = Vector2(52.0, 58.0)
var _curtain_rect: Rect2 = Rect2(-24.0, -54.0, 108.0, 108.0)
var _crack_stage_1: PackedVector2Array = PackedVector2Array()
var _crack_stage_2a: PackedVector2Array = PackedVector2Array()
var _crack_stage_2b: PackedVector2Array = PackedVector2Array()
var _debris: Array[Dictionary] = []
var _motion := DECORATIVE_MOTION.new()
var _player_swing_armed: bool = true
var _last_attack_timer: float = 0.0
var _last_skill_serial: int = -1
var _last_grapple_active: bool = false
var _struck_effect_ids: Dictionary = {}
var _struck_area_ids: Dictionary = {}


func configure(entry: Dictionary, host_level: Node = null) -> void:
	set_meta("hidden_route", entry.duplicate(true))
	clue_id = String(entry.get("id", clue_id))
	region_id = String(entry.get("region_id", region_id))
	entrance_room_id = String(entry.get("entrance_room_id", ""))
	hidden_room_id = String(entry.get("hidden_room_id", ""))
	if host_level != null and region_id.is_empty() and "config" in host_level and host_level.config is Dictionary:
		region_id = String(host_level.config.get("id", ""))
	var profile := material_profile()
	material_kind = String(profile.kind)
	_resolve_geometry(entry, host_level)
	_build_crack_geometry()
	if host_level != null and "story_flags" in host_level and host_level.story_flags is Dictionary:
		if bool(host_level.story_flags.get(broken_flag_key(), false)):
			_apply_instant_broken_state()


func _ready() -> void:
	add_to_group(GROUP)
	collision_layer = 0
	collision_mask = 1
	monitoring = true
	monitorable = false
	z_index = 2
	process_physics_priority = 12
	var profile := material_profile()
	material_kind = String(profile.kind)
	if _crack_stage_1.is_empty():
		_build_crack_geometry()
	_ensure_collision_shape()
	_ensure_veil_node()
	if not area_entered.is_connected(_on_area_entered):
		area_entered.connect(_on_area_entered)
	var host := LEVEL_HOST.of(self)
	if not is_broken and host != null and "story_flags" in host and host.story_flags is Dictionary:
		if bool(host.story_flags.get(broken_flag_key(), false)):
			_apply_instant_broken_state()
	_sync_curtain_alpha()
	set_physics_process(not is_broken)
	set_process(true)
	queue_redraw()


func broken_flag_key() -> String:
	return FLAG_PREFIX + clue_id


func material_profile() -> Dictionary:
	var reg := region_id
	if reg.is_empty():
		var meta_entry: Variant = get_meta("hidden_route", {})
		if meta_entry is Dictionary:
			reg = String(meta_entry.get("region_id", ""))
	for key in MATERIAL_PROFILES:
		if reg.contains(key):
			return MATERIAL_PROFILES[key]
	return DEFAULT_PROFILE


func get_hit_rect() -> Rect2:
	return Rect2(global_position - _hit_half, _hit_half * 2.0)


func active_debris_count() -> int:
	return _debris.size()


func is_yielding_to_player() -> bool:
	return yielding_to_player and not is_broken


func _apply_instant_broken_state() -> void:
	hits_taken = MAX_HITS
	is_broken = true
	yielding_to_player = false
	yield_alpha = 1.0
	curtain_reveal_alpha = 0.0
	curtain_alpha = 0.0
	shake_timer = 0.0
	shake_offset = Vector2.ZERO
	_debris.clear()
	if is_inside_tree():
		set_physics_process(false)
		queue_redraw()


func _resolve_geometry(entry: Dictionary, host_level: Node) -> void:
	var clue_pos := position
	var raw_pos: Variant = entry.get("clue", {}).get("position", [])
	if raw_pos is Array and raw_pos.size() >= 2:
		clue_pos = Vector2(float(raw_pos[0]), float(raw_pos[1]))
	hidden_rect = Rect2()
	if host_level != null and "config" in host_level and host_level.config is Dictionary:
		for room in host_level.config.get("map_rooms", []):
			if room is Dictionary and String(room.get("id", "")) == hidden_room_id:
				var r: Variant = room.get("layout_rect", room.get("play_rect", []))
				if r is Array and r.size() >= 4:
					hidden_rect = Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3]))
				break
	if hidden_rect.size != Vector2.ZERO:
		var delta_to_hidden := hidden_rect.get_center() - clue_pos
		if delta_to_hidden.y > absf(delta_to_hidden.x) * 0.62 and hidden_rect.position.y >= clue_pos.y - 44.0:
			wall_orientation = "floor_seam"
			hidden_sign_x = signf(delta_to_hidden.x) if absf(delta_to_hidden.x) > 4.0 else 1.0
		else:
			wall_orientation = "wall_seam"
			hidden_sign_x = -1.0 if delta_to_hidden.x < 0.0 else 1.0
	else:
		if clue_id in ["ch01_fake_moss_grotto", "ch02_tide_listening_cell", "ch06_bell_tongue_vault"]:
			wall_orientation = "floor_seam"
		else:
			wall_orientation = "wall_seam"
			hidden_sign_x = -1.0 if clue_id in ["ch03_secret_nook", "ch05_war_graves"] else 1.0
	if wall_orientation == "floor_seam":
		_facade_half = Vector2(46.0, 20.0)
		_hit_half = Vector2(62.0, 48.0)
		_curtain_rect = Rect2(Vector2(-64.0, 12.0), Vector2(128.0, 82.0))
	else:
		_facade_half = Vector2(26.0, 46.0)
		_hit_half = Vector2(52.0, 58.0)
		if hidden_sign_x > 0.0:
			_curtain_rect = Rect2(Vector2(14.0, -54.0), Vector2(98.0, 108.0))
		else:
			_curtain_rect = Rect2(Vector2(-112.0, -54.0), Vector2(98.0, 108.0))
	if is_instance_valid(_hit_shape) and _hit_shape.shape is RectangleShape2D:
		(_hit_shape.shape as RectangleShape2D).size = _hit_half * 2.0


func _ensure_collision_shape() -> void:
	if _hit_shape == null or not is_instance_valid(_hit_shape):
		_hit_shape = get_node_or_null("WallHitAreaShape") as CollisionShape2D
	if _hit_shape == null:
		_hit_shape = CollisionShape2D.new()
		_hit_shape.name = "WallHitAreaShape"
		var rect := RectangleShape2D.new()
		rect.size = _hit_half * 2.0
		_hit_shape.shape = rect
		add_child(_hit_shape)
	elif _hit_shape.shape is RectangleShape2D:
		(_hit_shape.shape as RectangleShape2D).size = _hit_half * 2.0


func _ensure_veil_node() -> void:
	if _veil_node == null or not is_instance_valid(_veil_node):
		_veil_node = get_node_or_null("ForegroundCurtain") as ForegroundVeil
	if _veil_node == null:
		_veil_node = ForegroundVeil.new()
		_veil_node.name = "ForegroundCurtain"
		_veil_node.z_index = 12
		_veil_node.owner_wall = self
		add_child(_veil_node)
	else:
		_veil_node.owner_wall = self


func _build_crack_geometry() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(clue_id + ":" + material_kind)
	_crack_stage_1 = PackedVector2Array()
	_crack_stage_2a = PackedVector2Array()
	_crack_stage_2b = PackedVector2Array()
	if wall_orientation == "floor_seam":
		for i in 6:
			var t := float(i) / 5.0
			_crack_stage_1.append(Vector2(lerpf(-36.0, 36.0, t), rng.randf_range(-6.0, 6.0)))
		var mid := _crack_stage_1[2]
		_crack_stage_2a = PackedVector2Array([
			mid,
			mid + Vector2(-12.0, -11.0 + rng.randf_range(-2.0, 2.0)),
			mid + Vector2(-24.0, -16.0),
		])
		var mid2 := _crack_stage_1[3]
		_crack_stage_2b = PackedVector2Array([
			mid2,
			mid2 + Vector2(11.0, 10.0 + rng.randf_range(-2.0, 2.0)),
			mid2 + Vector2(22.0, 16.0),
		])
	else:
		for i in 6:
			var t := float(i) / 5.0
			_crack_stage_1.append(Vector2(rng.randf_range(-7.5, 7.5), lerpf(-38.0, 38.0, t)))
		var mid := _crack_stage_1[2]
		_crack_stage_2a = PackedVector2Array([
			mid,
			mid + Vector2(-11.0, -9.0 + rng.randf_range(-3.0, 3.0)),
			mid + Vector2(-20.0, -17.0),
		])
		var mid2 := _crack_stage_1[3]
		_crack_stage_2b = PackedVector2Array([
			mid2,
			mid2 + Vector2(12.0, 8.0 + rng.randf_range(-3.0, 3.0)),
			mid2 + Vector2(21.0, 18.0),
		])


func _on_area_entered(area: Area2D) -> void:
	if is_broken or not is_instance_valid(area):
		return
	var host := LEVEL_HOST.of(self)
	var player: Node = host.get("player") if is_instance_valid(host) else null
	if is_instance_valid(player) and (area == player.get("attack_hitbox") or area == player.get("attack_area")):
		if not _is_area_disabled(area):
			_try_consume_player_melee(player)
		return
	if _is_weapon_area(area):
		var aid := area.get_instance_id()
		if _struck_area_ids.has(aid):
			return
		_struck_area_ids[aid] = true
		var kind := "flying_needle" if (area.is_in_group("flying_needle") or bool(area.get_meta("flying_needle", false)) or String(area.name).to_lower().contains("needle")) else "projectile"
		var dir_x := signf(global_position.x - area.global_position.x)
		if is_zero_approx(dir_x):
			dir_x = hidden_sign_x
		register_weapon_hit(kind, Vector2(dir_x, 0.0), player)


func _is_weapon_area(area: Area2D) -> bool:
	if _is_area_disabled(area):
		return false
	if area.is_in_group("player_projectile") or area.is_in_group("flying_needle") or area.is_in_group("player_attack"):
		return true
	if bool(area.get_meta("player_weapon", false)) or bool(area.get_meta("flying_needle", false)) or bool(area.get_meta("player_projectile", false)):
		return true
	var lower := String(area.name).to_lower()
	return lower.contains("attackhitbox") or lower.contains("flyingneedle") or lower.contains("playerprojectile")


func _is_area_disabled(area: Area2D) -> bool:
	var has_shape := false
	for child in area.get_children():
		if child is CollisionShape2D:
			has_shape = true
			if not (child as CollisionShape2D).disabled:
				return false
	return has_shape


func _physics_process(_delta: float) -> void:
	if is_broken:
		set_physics_process(false)
		return
	var host := LEVEL_HOST.of(self)
	if not is_instance_valid(host) or host.get("world_loading") == true or host.get("chapter_transitioning") == true:
		return
	var player: Node = host.get("player")
	if is_instance_valid(player) and player is Node2D and player.is_inside_tree():
		_poll_player_squeeze(host, player as Node2D)
		_poll_player_attacks(player)
	_poll_overlapping_weapon_areas(player)
	_poll_combat_effects(player)


func _poll_player_squeeze(host: Node, player: Node2D) -> void:
	var in_hidden := false
	if hidden_rect.size != Vector2.ZERO:
		in_hidden = hidden_rect.has_point(player.global_position)
	elif not hidden_room_id.is_empty():
		if host.has_method("_room_for_position"):
			in_hidden = String(host._room_for_position(player.global_position).get("id", "")) == hidden_room_id
		elif host.get("current_room_id") != null:
			in_hidden = String(host.get("current_room_id")) == hidden_room_id
	var squeeze_box := Rect2(global_position + _curtain_rect.position, _curtain_rect.size).grow(6.0)
	var player_center := player.global_position + Vector2(0.0, -36.0)
	var in_curtain := squeeze_box.has_point(player_center) or squeeze_box.has_point(player.global_position)
	# The low south-rootrun floor puts the head under this veil while both probes miss.
	if clue_id == "ch04_beeswax_nook" and not in_hidden and not in_curtain:
		var body := player.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if body != null and body.shape != null:
			var bounds: Rect2 = body.global_transform * body.shape.get_rect()
			in_curtain = bounds.intersects(global_transform * _curtain_rect)
	yielding_to_player = in_hidden or in_curtain


func _poll_player_attacks(player: Node) -> void:
	var atk_timer := float(player.get("attack_timer")) if player.get("attack_timer") != null else 0.0
	var serial := int(player.get("last_skill_cast_serial")) if player.get("last_skill_cast_serial") != null else 0
	var atk_shape := player.get("attack_shape") as CollisionShape2D
	var shape_disabled := atk_shape != null and atk_shape.disabled
	if atk_timer <= 0.0 or atk_timer > _last_attack_timer + 0.005 or serial != _last_skill_serial:
		_player_swing_armed = true
	_last_attack_timer = atk_timer
	_last_skill_serial = serial
	if _player_swing_armed and atk_timer > 0.0:
		var active_skill: Variant = player.get("active_skill")
		var is_shockwave := active_skill is Dictionary and (String(active_skill.get("id", "")) == "shockwave" or String(active_skill.get("kind", "")) == "shockwave")
		if is_shockwave and bool(player.get("attack_vfx_started")):
			var wave_range := float(active_skill.get("range", 180.0))
			if (player as Node2D).global_position.distance_to(global_position) <= wave_range + 48.0:
				_player_swing_armed = false
				var sdir := signf(global_position.x - (player as Node2D).global_position.x)
				register_weapon_hit("thread_skill", Vector2(sdir if not is_zero_approx(sdir) else hidden_sign_x, 0.0), player)
				return
		elif not shape_disabled:
			_try_consume_player_melee(player)
			if is_broken:
				return
	var custom_area := player.get("attack_area") as Area2D
	if is_instance_valid(custom_area) and custom_area != player.get("attack_hitbox") and not _is_area_disabled(custom_area):
		if overlaps_area(custom_area) or _area_world_rect(custom_area).intersects(get_hit_rect()):
			var cid := custom_area.get_instance_id()
			if not _struck_area_ids.has(cid):
				_struck_area_ids[cid] = true
				var fdir := float(player.get("facing")) if player.get("facing") != null else hidden_sign_x
				register_weapon_hit("melee", Vector2(fdir, 0.0), player)
				return
	var grappling := float(player.get("grapple_timer")) > 0.0 if player.get("grapple_timer") != null else false
	if grappling and not _last_grapple_active:
		var anchor := player.get("grapple_anchor") as Node2D
		if is_instance_valid(anchor):
			var p0 := (player as Node2D).global_position + Vector2(0.0, -42.0)
			var p1 := anchor.global_position
			var closest := Geometry2D.get_closest_point_to_segment(global_position, p0, p1)
			if get_hit_rect().has_point(closest):
				_last_grapple_active = true
				register_weapon_hit("flying_needle", (p1 - p0).normalized(), player)
				return
	_last_grapple_active = grappling


func _try_consume_player_melee(player: Node) -> void:
	if not _player_swing_armed or is_broken or not (player is Node2D):
		return
	var p2d := player as Node2D
	var hit_box := get_hit_rect()
	var matched := false
	var atk_hb := player.get("attack_hitbox") as Area2D
	if is_instance_valid(atk_hb) and overlaps_area(atk_hb):
		matched = true
	elif player.has_method("_attack_size") and player.has_method("_attack_center_offset"):
		var sz: Vector2 = player._attack_size()
		var center: Vector2 = p2d.global_position + player._attack_center_offset()
		matched = Rect2(center - sz * 0.5, sz).intersects(hit_box)
	elif is_instance_valid(atk_hb):
		matched = _area_world_rect(atk_hb).intersects(hit_box)
	if not matched:
		return
	_player_swing_armed = false
	var active_skill: Variant = player.get("active_skill")
	var current_attack: StringName = player.get("current_attack") if player.get("current_attack") != null else &"attack_1"
	var source_kind := "melee"
	if active_skill is Dictionary and not active_skill.is_empty():
		source_kind = "thread_skill"
	elif current_attack == &"hook_throw":
		source_kind = "flying_needle"
	var strike_dir := Vector2.ZERO
	if player.get("current_attack_direction") is Vector2:
		strike_dir = player.get("current_attack_direction")
	if strike_dir.is_zero_approx():
		var f := float(player.get("facing")) if player.get("facing") != null else hidden_sign_x
		strike_dir = Vector2(f, 0.0)
	register_weapon_hit(source_kind, strike_dir, player)


func _area_world_rect(area: Area2D) -> Rect2:
	for child in area.get_children():
		if child is CollisionShape2D and not (child as CollisionShape2D).disabled and (child as CollisionShape2D).shape is RectangleShape2D:
			var sz := ((child as CollisionShape2D).shape as RectangleShape2D).size
			var c := (child as CollisionShape2D).global_position
			return Rect2(c - sz * 0.5, sz)
	return Rect2(area.global_position - Vector2(28.0, 28.0), Vector2(56.0, 56.0))


func _poll_overlapping_weapon_areas(player: Node) -> void:
	if is_broken or not monitoring:
		return
	for area in get_overlapping_areas():
		if not is_instance_valid(area):
			continue
		if is_instance_valid(player) and (area == player.get("attack_hitbox") or area == player.get("attack_area")):
			continue
		if _is_weapon_area(area):
			_on_area_entered(area)
			if is_broken:
				return


func _poll_combat_effects(player: Node) -> void:
	if is_broken or not is_inside_tree():
		return
	var box := get_hit_rect().grow(14.0)
	for effect in get_tree().get_nodes_in_group("player_combat_effect"):
		if not is_instance_valid(effect) or not (effect is Node2D) or effect.is_queued_for_deletion():
			continue
		if bool(effect.get("cancelled")):
			continue
		var eid := effect.get_instance_id()
		if _struck_effect_ids.has(eid):
			continue
		var payload: Variant = effect.get("payload")
		var pid := String(payload.get("id", "")) if payload is Dictionary else ""
		# Tri-pins report the actual travelled path themselves, even on retirement.
		if pid in ["fog", "lure", "tri_pin"]:
			continue
		var epos := (effect as Node2D).global_position
		if not box.grow(18.0).has_point(epos):
			continue
		_struck_effect_ids[eid] = true
		var kind := "thread_skill" if not String(effect.get("art_family")).is_empty() else "projectile"
		var d := float(effect.get("direction")) if effect.get("direction") != null else hidden_sign_x
		register_weapon_hit(kind, Vector2(d, 0.0), player)
		if is_broken:
			return


## Use the existing hit rectangle, never a radius around a live effect.
## A needle spawned inside the generous wall volume must move inward and
## actually reach the seam. Merely moving away from the seam is not a hit.
func accept_tri_pin_travel(start: Vector2, finish: Vector2, blocked_end: bool, player: Node) -> bool:
	if is_broken or not start.is_finite() or not finish.is_finite() or start.is_equal_approx(finish):
		return false
	var box := get_hit_rect()
	var step := finish - start
	var time := SWEEP.rect_time(start, finish, box)
	if start.x >= box.position.x and start.x <= box.end.x and start.y >= box.position.y and start.y <= box.end.y:
		var axis := 1 if wall_orientation == "floor_seam" else 0
		var offset := box.get_center()[axis] - start[axis]
		if is_zero_approx(offset) or offset * step[axis] <= 0.0:
			return false
		time = offset / step[axis]
		if time > 1.0 or not box.has_point(start.lerp(finish, time)):
			return false
	if not is_finite(time) or (blocked_end and is_equal_approx(time, 1.0)):
		return false
	return register_weapon_hit("flying_needle", step.normalized(), player)


func register_weapon_hit(source_kind: String = "melee", strike_dir: Vector2 = Vector2.RIGHT, player: Node = null) -> bool:
	if is_broken:
		return false
	hits_taken = mini(MAX_HITS, hits_taken + 1)
	last_hit_source = source_kind
	var norm_dir := strike_dir.normalized() if not strike_dir.is_zero_approx() else Vector2(hidden_sign_x, 0.0)
	var motion_ok := DECORATIVE_MOTION.enabled
	if hits_taken < MAX_HITS:
		shake_duration = 0.16 if hits_taken == 1 else 0.22
		shake_timer = shake_duration if motion_ok else 0.0
		shake_amplitude = 4.6 if hits_taken == 1 else 7.8
		_spawn_debris(8 if hits_taken == 1 else 12, norm_dir, false)
		_play_wall_sfx(hits_taken, player)
		_apply_player_hit_feel(player, hits_taken)
		_sync_curtain_alpha()
		wall_hit.emit(hits_taken, source_kind)
	else:
		is_broken = true
		yielding_to_player = false
		shake_duration = 0.26
		shake_timer = shake_duration if motion_ok else 0.0
		shake_amplitude = 10.5
		if not motion_ok:
			curtain_reveal_alpha = 0.0
		_spawn_debris(22, norm_dir, true)
		_play_wall_sfx(MAX_HITS, player)
		_apply_player_hit_feel(player, MAX_HITS)
		_persist_broken_state()
		_sync_curtain_alpha()
		if is_inside_tree():
			set_physics_process(false)
		wall_hit.emit(MAX_HITS, source_kind)
		wall_broken.emit(clue_id)
	if is_inside_tree():
		set_process(true)
		queue_redraw()
	return true


func _persist_broken_state() -> void:
	var host := LEVEL_HOST.of(self)
	if not is_instance_valid(host) or not ("story_flags" in host) or not (host.story_flags is Dictionary):
		return
	var key := broken_flag_key()
	if key == FLAG_PREFIX:
		return
	var next_flags: Dictionary = host.story_flags.duplicate(true)
	next_flags[key] = true
	if bool(host.get("world_mode")) and not bool(host.get("world_loading")) and not bool(host.get("world_save_blocked")) and host.get("world_state") != null and host.has_method("_persist_world_change"):
		var saved: Dictionary = host._persist_world_change({"story_flags": next_flags})
		if bool(saved.get("ok", false)):
			host.world_state.data = saved.candidate
			host.story_flags = next_flags
			return
	host.story_flags[key] = true


func _play_wall_sfx(stage: int, player: Node) -> void:
	sfx_event_count += 1
	last_sfx_stage = stage
	var actor := player
	if not is_instance_valid(actor):
		var host := LEVEL_HOST.of(self)
		if is_instance_valid(host):
			actor = host.get("player")
	if not is_instance_valid(actor) or not actor.has_method("_play_sfx"):
		return
	var pitch := float(material_profile().get("pitch", 1.0))
	if stage == 1:
		actor._play_sfx("downstrike_crack", -8.0, pitch * 0.96, "secret_wall_crack")
		actor._play_sfx("land_hard", -12.5, 0.72, "secret_wall_hollow")
	elif stage == 2:
		actor._play_sfx("downstrike_crack", -6.0, pitch * 1.06, "secret_wall_crack")
		actor._play_sfx("land_hard", -10.5, 0.64, "secret_wall_hollow")
	else:
		actor._play_sfx("skill", -5.2, pitch * 0.86, "secret_wall_shatter")
		actor._play_sfx("downstrike_crack", -4.8, pitch * 0.78, "secret_wall_collapse")


func _apply_player_hit_feel(player: Node, stage: int) -> void:
	if not is_instance_valid(player):
		return
	var feel_node: Variant = player.get("feel")
	if feel_node != null and is_instance_valid(feel_node) and feel_node.has_method("hitstop"):
		feel_node.hitstop(26.0 if stage == 1 else (38.0 if stage == 2 else 64.0))
	if player.has_method("_add_trauma"):
		player._add_trauma(0.07 if stage == 1 else (0.12 if stage == 2 else 0.22))


func _spawn_debris(count: int, strike_dir: Vector2, collapse: bool) -> void:
	total_debris_spawned += count
	if not DECORATIVE_MOTION.enabled:
		return
	var profile := material_profile()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s:%d:%d" % [clue_id, hits_taken, total_debris_spawned])
	for i in count:
		var spread := Vector2(
			strike_dir.x * rng.randf_range(55.0, 210.0 if collapse else 145.0) + rng.randf_range(-85.0, 85.0),
			rng.randf_range(-215.0 if collapse else -150.0, -35.0)
		)
		var origin := Vector2(
			rng.randf_range(-_facade_half.x * 0.8, _facade_half.x * 0.8),
			rng.randf_range(-_facade_half.y * 0.8, _facade_half.y * 0.8)
		)
		var col: Color = profile.debris if i % 3 != 0 else (profile.accent if i % 2 == 0 else profile.mid)
		_debris.append({
			"pos": origin,
			"vel": spread,
			"rot": rng.randf_range(0.0, TAU),
			"spin": rng.randf_range(-9.5, 9.5),
			"size": rng.randf_range(4.2, 9.5 if collapse else 6.8),
			"age": 0.0,
			"life": rng.randf_range(0.36, 0.74 if collapse else 0.52),
			"color": col,
			"sheet": material_kind == "bookshelf_seam" and i % 2 == 0,
		})


func _sync_curtain_alpha() -> void:
	if is_broken:
		curtain_alpha = clampf(curtain_reveal_alpha * 0.92, 0.0, 0.92)
	else:
		var stage_base := 0.92 if hits_taken == 0 else (0.86 if hits_taken == 1 else 0.76)
		curtain_alpha = clampf(stage_base * yield_alpha, 0.24, 0.94)
	if is_instance_valid(_veil_node):
		_veil_node.queue_redraw()


func _process(delta: float) -> void:
	if not is_finite(delta) or delta <= 0.0:
		return
	if not DECORATIVE_MOTION.enabled:
		var dirty := shake_timer > 0.0 or not _debris.is_empty() or (is_broken and curtain_reveal_alpha > 0.0)
		shake_timer = 0.0
		shake_offset = Vector2.ZERO
		_debris.clear()
		if is_broken:
			curtain_reveal_alpha = 0.0
		var target_yield := 0.36 if (yielding_to_player and not is_broken) else 1.0
		if not is_equal_approx(yield_alpha, target_yield):
			yield_alpha = target_yield
			dirty = true
		_sync_curtain_alpha()
		if dirty:
			queue_redraw()
		if is_broken and curtain_reveal_alpha <= 0.0:
			set_process(false)
		return
	var host := LEVEL_HOST.of(self)
	if is_instance_valid(host):
		var ov: Variant = host.get("active_overlay")
		if (ov is String and not ov.is_empty()) or host.get("world_loading") == true or host.get("chapter_transitioning") == true:
			return
		var p: Variant = host.get("player")
		if is_instance_valid(p) and p.get("hp") is int and int(p.get("hp")) <= 0:
			return
	var dt := minf(delta, 0.05)
	var needs_redraw := false
	var target_yield := 0.36 if (yielding_to_player and not is_broken) else 1.0
	if not is_equal_approx(yield_alpha, target_yield):
		yield_alpha = move_toward(yield_alpha, target_yield, dt * 3.6)
		needs_redraw = true
	if is_broken and curtain_reveal_alpha > 0.0:
		curtain_reveal_alpha = move_toward(curtain_reveal_alpha, 0.0, dt * 2.4)
		needs_redraw = true
	if shake_timer > 0.0:
		shake_timer = maxf(0.0, shake_timer - dt)
		var ratio := shake_timer / maxf(0.01, shake_duration)
		var phase := (1.0 - ratio) * 54.0
		shake_offset = Vector2(sin(phase) * shake_amplitude * ratio, cos(phase * 1.35) * shake_amplitude * 0.42 * ratio)
		if shake_timer <= 0.0:
			shake_offset = Vector2.ZERO
		needs_redraw = true
	if not _debris.is_empty():
		for idx in range(_debris.size() - 1, -1, -1):
			var d: Dictionary = _debris[idx]
			var age := float(d.age) + dt
			if age >= float(d.life):
				_debris.remove_at(idx)
				continue
			var vel: Vector2 = d.vel
			vel.y += (240.0 if bool(d.sheet) else 680.0) * dt
			if bool(d.sheet):
				vel.x += sin(age * 11.0) * 45.0 * dt
			d.vel = vel
			d.pos = (d.pos as Vector2) + vel * dt
			d.rot = float(d.rot) + float(d.spin) * dt
			d.age = age
			_debris[idx] = d
		needs_redraw = true
	_sync_curtain_alpha()
	if needs_redraw:
		queue_redraw()
	if is_broken and curtain_reveal_alpha <= 0.001 and shake_timer <= 0.0 and _debris.is_empty():
		curtain_reveal_alpha = 0.0
		_sync_curtain_alpha()
		set_process(false)
		queue_redraw()


func _draw() -> void:
	var profile := material_profile()
	if is_instance_valid(_veil_node):
		_veil_node.queue_redraw()
	if not is_broken or curtain_reveal_alpha > 0.02:
		var facade_alpha := curtain_reveal_alpha if is_broken else yield_alpha
		draw_set_transform(shake_offset, 0.0, Vector2.ONE)
		_draw_disguised_facade(profile, facade_alpha)
		if hits_taken >= 1:
			_draw_fractures(profile, facade_alpha)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		_draw_shattered_remnant(profile)
	if not _debris.is_empty():
		_draw_debris()


func _draw_foreground_curtain_on(canvas: CanvasItem, profile: Dictionary, alpha: float) -> void:
	var veil: Color = profile.curtain
	var mid: Color = profile.base
	canvas.draw_rect(_curtain_rect, Color(veil.r, veil.g, veil.b, alpha * 0.88), true)
	var inner := _curtain_rect.grow(-8.0)
	if inner.size.x > 4.0 and inner.size.y > 4.0:
		canvas.draw_rect(inner, Color(mid.r, mid.g, mid.b, alpha * 0.42), true)


func _draw_disguised_facade(profile: Dictionary, alpha: float) -> void:
	var base := Color(profile.base, 0.96 * alpha)
	var mid := Color(profile.mid, 0.92 * alpha)
	var accent := Color(profile.accent, 0.84 * alpha)
	var mortar := Color(profile.mortar, 0.96 * alpha)
	var rect := Rect2(-_facade_half, _facade_half * 2.0)
	draw_rect(rect.grow(2.0), mortar, true)
	draw_rect(rect, base, true)
	match material_kind:
		"rusted_iron":
			var cols := 3 if wall_orientation == "floor_seam" else 2
			var rows := 2 if wall_orientation == "floor_seam" else 3
			var cw := rect.size.x / float(cols)
			var rh := rect.size.y / float(rows)
			for r in rows:
				for c in cols:
					var panel := Rect2(rect.position + Vector2(c * cw + 2.0, r * rh + 2.0), Vector2(cw - 4.0, rh - 4.0))
					draw_rect(panel, mid, true)
					for rx: float in [panel.position.x + 4.0, panel.end.x - 4.0]:
						draw_circle(Vector2(rx, panel.position.y + 4.0), 1.8, accent)
						draw_circle(Vector2(rx, panel.end.y - 4.0), 1.8, accent)
			draw_line(Vector2(rect.position.x + 6.0, 0.0), Vector2(rect.end.x - 6.0, 3.0), accent, 2.0, true)
		"bookshelf_seam":
			var shelves := 2 if wall_orientation == "floor_seam" else 3
			var sh := rect.size.y / float(shelves)
			for s in shelves:
				var sy := rect.position.y + s * sh
				draw_rect(Rect2(Vector2(rect.position.x, sy), Vector2(rect.size.x, 4.0)), mortar, true)
				var bx := rect.position.x + 4.0
				var idx := 0
				while bx < rect.end.x - 8.0:
					var bw := 6.0 + float((idx + s) % 3) * 2.5
					var bh := sh - 7.0 - float(idx % 2) * 3.0
					var spine_col := accent if (idx + s) % 3 == 0 else mid
					draw_rect(Rect2(Vector2(bx, sy + sh - bh - 1.0), Vector2(bw, bh)), spine_col, true)
					bx += bw + 2.0
					idx += 1
		"gnarled_bark":
			for rib: float in [-0.62, -0.18, 0.24, 0.65]:
				if wall_orientation == "floor_seam":
					var y: float = rib * _facade_half.y
					draw_polyline(PackedVector2Array([
						Vector2(-_facade_half.x + 2.0, y - 2.0),
						Vector2(-8.0, y + 3.5),
						Vector2(12.0, y - 3.0),
						Vector2(_facade_half.x - 2.0, y + 2.0),
					]), mid, 4.2, true)
				else:
					var x: float = rib * _facade_half.x
					draw_polyline(PackedVector2Array([
						Vector2(x - 2.0, -_facade_half.y + 2.0),
						Vector2(x + 3.5, -10.0),
						Vector2(x - 3.0, 12.0),
						Vector2(x + 2.0, _facade_half.y - 2.0),
					]), mid, 4.2, true)
			draw_circle(Vector2(-6.0, 4.0), 5.0, mortar)
			draw_arc(Vector2(-6.0, 4.0), 6.5, 0.0, TAU, 14, accent, 1.6, true)
		"obsidian_brick":
			var rows := 2 if wall_orientation == "floor_seam" else 4
			var rh := rect.size.y / float(rows)
			for r in rows:
				var y := rect.position.y + r * rh
				var stagger := 8.0 if r % 2 == 1 else 0.0
				draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), mortar, 2.2)
				var x := rect.position.x + 14.0 + stagger
				while x < rect.end.x - 6.0:
					draw_line(Vector2(x, y + 1.0), Vector2(x - 3.0, y + rh - 1.0), mortar, 2.0)
					draw_line(Vector2(x + 2.0, y + 3.0), Vector2(x + 9.0, y + 3.0), accent, 1.3)
					x += 22.0
		"crown_filigree":
			draw_rect(rect.grow(-4.0), mid, false, 2.0)
			draw_arc(Vector2.ZERO, minf(_facade_half.x, _facade_half.y) * 0.68, -PI * 0.85, -PI * 0.15, 16, accent, 2.2, true)
			draw_arc(Vector2.ZERO, minf(_facade_half.x, _facade_half.y) * 0.68, PI * 0.15, PI * 0.85, 16, accent, 2.2, true)
			draw_line(Vector2(-_facade_half.x + 6.0, 0.0), Vector2(_facade_half.x - 6.0, 0.0), accent, 1.6)
			draw_circle(Vector2.ZERO, 4.2, accent)
			draw_circle(Vector2.ZERO, 2.0, mortar)
		_:
			# moss_stone
			var rows := 2 if wall_orientation == "floor_seam" else 4
			var rh := rect.size.y / float(rows)
			for r in rows:
				var y := rect.position.y + r * rh
				draw_rect(Rect2(Vector2(rect.position.x + 2.0, y + 2.0), Vector2(rect.size.x - 4.0, rh - 4.0)), mid, true)
				var joint_x := rect.position.x + (18.0 if r % 2 == 0 else 30.0)
				if joint_x < rect.end.x - 8.0:
					draw_line(Vector2(joint_x, y), Vector2(joint_x, y + rh), mortar, 2.4)
			for tuft: float in [-14.0, 3.0, 16.0]:
				draw_line(Vector2(tuft, rect.position.y + 3.0), Vector2(tuft + 4.0, rect.position.y + 10.0), accent, 2.6, true)


func _draw_fractures(profile: Dictionary, alpha: float) -> void:
	var mortar := Color(profile.mortar, 0.98 * alpha)
	var seep := Color(profile.seep, (0.38 if hits_taken == 1 else 0.78) * alpha)
	var w_shadow := 3.6 if hits_taken == 1 else 5.4
	var w_light := 1.4 if hits_taken == 1 else 2.4
	draw_polyline(_crack_stage_1, mortar, w_shadow, true)
	draw_polyline(_crack_stage_1, seep, w_light, true)
	if hits_taken >= 2:
		draw_polyline(_crack_stage_2a, mortar, 3.8, true)
		draw_polyline(_crack_stage_2a, seep, 1.6, true)
		draw_polyline(_crack_stage_2b, mortar, 3.8, true)
		draw_polyline(_crack_stage_2b, seep, 1.6, true)


func _draw_shattered_remnant(profile: Dictionary) -> void:
	var edge := Color(profile.mid, 0.62)
	var mortar := Color(profile.mortar, 0.72)
	if wall_orientation == "floor_seam":
		for side: float in [-1.0, 1.0]:
			var sx: float = side * (_facade_half.x - 6.0)
			var jag := PackedVector2Array([
				Vector2(sx, -12.0),
				Vector2(sx - side * 9.0, -3.0),
				Vector2(sx - side * 4.0, 8.0),
				Vector2(sx, 12.0),
			])
			draw_colored_polygon(jag, mortar)
			draw_polyline(jag, edge, 1.8, true)
	else:
		for vside: float in [-1.0, 1.0]:
			var sy: float = vside * (_facade_half.y - 7.0)
			var jag := PackedVector2Array([
				Vector2(-16.0, sy),
				Vector2(-4.0, sy - vside * 9.0),
				Vector2(9.0, sy - vside * 5.0),
				Vector2(16.0, sy),
			])
			draw_colored_polygon(jag, mortar)
			draw_polyline(jag, edge, 1.8, true)


func _draw_debris() -> void:
	for d in _debris:
		var life_t := clampf(float(d.age) / maxf(0.01, float(d.life)), 0.0, 1.0)
		var alpha := 1.0 - pow(life_t, 1.6)
		var col := Color(d.color, alpha)
		var s := float(d.size)
		draw_set_transform(d.pos, float(d.rot), Vector2.ONE)
		if bool(d.sheet):
			draw_rect(Rect2(Vector2(-s, -s * 0.65), Vector2(s * 2.0, s * 1.3)), col, true)
		else:
			var shard := PackedVector2Array([
				Vector2(-s, -s * 0.5),
				Vector2(s * 0.7, -s * 0.8),
				Vector2(s, s * 0.4),
				Vector2(-s * 0.4, s * 0.85),
			])
			draw_colored_polygon(shard, col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
