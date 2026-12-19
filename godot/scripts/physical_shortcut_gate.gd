extends AnimatableBody2D
## World-space physical shortcut gates and drop bridges linked to lever shortcuts.
## Explicit `gate_rect` gates use solid layer 1 (`portcullis` blocks until raised;
## `drop_bridge` drops a solid walkable deck across a gap). Legacy levers without
## `gate_rect` mount an adjacent cast-iron rack-and-counterweight arch on an
## isolated mechanism layer so existing automated route certificates stay clear
## while every chapter lever gains tactile 0.45s mechanical feedback and persistence.

const LEVEL_HOST := preload("res://scripts/level_host.gd")
const LEVEL_AUDIO := preload("res://scripts/level_audio.gd")
const SURVEY_KNOWLEDGE := preload("res://scripts/survey_map_knowledge.gd")
const DECORATIVE_MOTION := preload("res://scripts/decorative_motion.gd")
const MECH_ART := preload("res://scripts/world_mechanism_art.gd")

const GROUP := &"physical_shortcut_gate"
const DURATION := 0.45
const LATCH_SPARK_DURATION := 0.24
const VIEW_CULL_MARGIN := 240.0
const WORLD_SOLID_LAYER := 1
const MECHANISM_LAYER := 512
const CAMERA_NUDGE_TRAUMA := 0.14
const GATE_WALLSHAFT_SFX := "res://assets/audio/sfx/generated/env_gate_wallshaft.ogg"
const GATE_HOOKRING_SFX := "res://assets/audio/sfx/generated/env_gate_hookring.ogg"
const GATE_GUARDBREAK_SFX := "res://assets/audio/sfx/generated/env_gate_guardbreak.ogg"
const LEVER_LATCH_SFX := "res://assets/audio/sfx/kenney/rpg/metalLatch.ogg"
const LATCH_SPARK_COL := Color(1.0, 0.89, 0.58, 1.0)
const LATCH_CORE_COL := Color(1.0, 0.96, 0.84, 1.0)
const ARCH_RECESS_COL := Color(0.04, 0.05, 0.06, 0.88)

var shortcut_id := ""
var lever_id := ""
var gate_kind := "portcullis"
var theme_id := "moss_cavern"
var has_explicit_rect := false
var authored_rect := Rect2()
var gate_size := Vector2(44.0, 108.0)
var closed_origin := Vector2.ZERO
var hinge_side := -1
var one_way_deck := false
var is_open := false
var travel := 0.0
var animating := false
var nudge_count := 0
var last_nudge_strength := 0.0
var sfx_trigger_count := 0
var latch_spark_count := 0
var collision_shape: CollisionShape2D
var mechanism_art: Node2D
var _camera_nudge_timer := 0.0
var _camera_nudge_peak := 0.0
var _camera_nudge_applied := Vector2.ZERO
var _latch_spark_timer := 0.0
var _last_draw_primitives := 0
var _used_hand_drawn_art := false
var _bound_level_ref: WeakRef


class GateMechanismArt extends Node2D:
	var owner_gate: Node2D
	var _culled_offscreen := false
	var _vis_probe := 0.0

	func _init() -> void:
		set_process(false)

	func _process(delta: float) -> void:
		if not _culled_offscreen:
			set_process(false)
			return
		_vis_probe += delta
		if _vis_probe < 0.12:
			return
		_vis_probe = 0.0
		if owner_gate != null and is_instance_valid(owner_gate) and bool(owner_gate.call("_is_mechanism_onscreen", self)):
			_culled_offscreen = false
			set_process(false)
			queue_redraw()

	func _draw() -> void:
		if owner_gate != null and is_instance_valid(owner_gate):
			owner_gate.call("_draw_mechanism", self)


func _init() -> void:
	sync_to_physics = false
	collision_mask = 0
	add_to_group(GROUP)


func _ready() -> void:
	set_physics_process(false)
	_update_processing_state()


func _exit_tree() -> void:
	_clear_fallback_camera_nudge()


static func _resolve_theme(level: Node) -> String:
	if level != null and is_instance_valid(level):
		if level.has_method("_art_theme_id"):
			var art := String(level.call("_art_theme_id"))
			if not art.is_empty():
				return art
		var cfg: Variant = level.get("config")
		if cfg is Dictionary:
			var cfg_id := String(cfg.get("id", ""))
			if not cfg_id.is_empty():
				return cfg_id
	return "moss_cavern"


static func _parse_rect(raw: Variant) -> Rect2:
	if raw is Rect2:
		return raw
	if raw is Array and raw.size() >= 4:
		return Rect2(float(raw[0]), float(raw[1]), float(raw[2]), float(raw[3]))
	return Rect2()


static func _default_side_offset_x(lever_data: Dictionary, theme: String) -> float:
	if lever_data.has("arch_offset_x"):
		return float(lever_data.get("arch_offset_x", -56.0))
	var low := theme.to_lower()
	if low.contains("rain") or low.contains("ch02"):
		# WaterwheelControl occupies +49px on the right of waterwheel_shortcut_lever.
		return -58.0
	if low.contains("greenhouse") or low.contains("ch04"):
		return -54.0
	return 56.0 if int(String(lever_data.get("id", "lever")).hash()) % 2 == 0 else -56.0


static func attach_to_lever_prefab(level: Node, area: Area2D, data: Dictionary) -> AnimatableBody2D:
	if area == null or not is_instance_valid(area):
		return null
	if _parse_rect(data.get("gate_rect", [])).has_area():
		return null
	var existing := area.get_node_or_null("PhysicalShortcutGate") as AnimatableBody2D
	if existing != null:
		return existing
	var gate: AnimatableBody2D = new()
	gate.name = "PhysicalShortcutGate"
	gate.configure_side_arch(level, area, data)
	area.add_child(gate)
	return gate


static func bind_lever_in_region(level: Node, area: Area2D, data: Dictionary, opened: bool) -> AnimatableBody2D:
	if level == null or not is_instance_valid(level):
		return null
	var explicit_rect := _parse_rect(data.get("gate_rect", []))
	if explicit_rect.has_area():
		var region_parent := LEVEL_HOST.region_parent(level)
		if not is_instance_valid(region_parent):
			return null
		var node_name := "ShortcutGate_" + String(data.get("id", area.name if is_instance_valid(area) else "lever"))
		var gate := region_parent.get_node_or_null(node_name) as AnimatableBody2D
		if gate == null:
			gate = new()
			gate.name = node_name
			gate.configure_explicit(level, data, explicit_rect)
			region_parent.add_child(gate)
		else:
			gate._bound_level_ref = weakref(level)
			gate.theme_id = _resolve_theme(level)
		gate.set_open(opened, false, false)
		return gate

	if area == null or not is_instance_valid(area):
		return null
	var side_gate := area.get_node_or_null("PhysicalShortcutGate") as AnimatableBody2D
	if side_gate == null:
		side_gate = attach_to_lever_prefab(level, area, data)
	else:
		side_gate._bound_level_ref = weakref(level)
		side_gate.theme_id = _resolve_theme(level)
		side_gate.shortcut_id = String(data.get("shortcut_id", area.get_meta("shortcut_id", "")))
		side_gate.lever_id = String(data.get("id", area.name))
	if side_gate != null:
		side_gate.set_open(opened, false, false)
	return side_gate


static func gates_in_level(level: Node) -> Array[AnimatableBody2D]:
	var found: Array[AnimatableBody2D] = []
	if level == null or not is_instance_valid(level):
		return found
	var seen := {}
	for child in LEVEL_HOST.children(level):
		if child is AnimatableBody2D and child.is_in_group(GROUP):
			var id := child.get_instance_id()
			if not seen.has(id):
				seen[id] = true
				found.append(child)
		elif child is Area2D and String(child.get_meta("kind", "")) == "lever":
			var sub := child.get_node_or_null("PhysicalShortcutGate") as AnimatableBody2D
			if sub != null and sub.is_in_group(GROUP):
				var sub_id := sub.get_instance_id()
				if not seen.has(sub_id):
					seen[sub_id] = true
					found.append(sub)
	return found


static func sync_shortcut(level: Node, target_shortcut_id: String, opened: bool, animate: bool = true, play_feedback: bool = true) -> int:
	if level == null or not is_instance_valid(level):
		return 0
	var count := 0
	var feedback_sent := false
	for gate in gates_in_level(level):
		var gate_sc := String(gate.get("shortcut_id"))
		if not target_shortcut_id.is_empty() and gate_sc != target_shortcut_id:
			continue
		gate._bound_level_ref = weakref(level)
		if opened and animate and bool(gate.get("is_open")):
			# Allow deterministic replay when a validation suite clears opened_shortcuts
			# in memory and pulls the lever again without rebuilding the scene.
			gate.set_open(false, false, false)
		gate.set_open(opened, animate, play_feedback and not feedback_sent)
		if play_feedback and opened:
			feedback_sent = true
		count += 1
	if opened and level.get("active_overlay") == "map" and level.has_method("_refresh_map_overlay"):
		level.call("_refresh_map_overlay", false)
	return count


static func sync_all(level: Node, animate: bool = false, play_feedback: bool = false) -> int:
	if level == null or not is_instance_valid(level):
		return 0
	var count := 0
	for gate in gates_in_level(level):
		gate._bound_level_ref = weakref(level)
		var gate_sc := String(gate.get("shortcut_id"))
		var should_open := bool(level.call("_is_shortcut_open", gate_sc)) if level.has_method("_is_shortcut_open") and not gate_sc.is_empty() else bool(level.get("shortcut_open"))
		gate.set_open(should_open, animate, play_feedback and count == 0)
		count += 1
	if level.get("active_overlay") == "map" and level.has_method("_refresh_map_overlay"):
		level.call("_refresh_map_overlay", false)
	return count


func configure_explicit(level: Node, data: Dictionary, rect: Rect2) -> void:
	_bound_level_ref = weakref(level) if level != null else null
	has_explicit_rect = true
	authored_rect = rect
	lever_id = String(data.get("id", "shortcut_lever"))
	shortcut_id = String(data.get("shortcut_id", ""))
	theme_id = _resolve_theme(level)
	var default_kind := "drop_bridge" if rect.size.x > rect.size.y * 1.35 else "portcullis"
	gate_kind = String(data.get("gate_kind", default_kind)).to_lower()
	if gate_kind not in ["portcullis", "drop_bridge"]:
		gate_kind = default_kind
	hinge_side = -1 if int(data.get("hinge_side", -1)) <= 0 else 1
	one_way_deck = bool(data.get("one_way", false))
	gate_size = Vector2(maxf(16.0, rect.size.x), maxf(16.0, rect.size.y))
	z_index = 1
	_ensure_nodes()
	if gate_kind == "drop_bridge":
		var pivot_x := rect.position.x if hinge_side < 0 else rect.end.x
		closed_origin = Vector2(pivot_x, rect.position.y + rect.size.y * 0.5)
		collision_shape.position = Vector2(-float(hinge_side) * gate_size.x * 0.5, 0.0)
	else:
		closed_origin = rect.get_center()
		collision_shape.position = Vector2.ZERO
	var shape_rect := RectangleShape2D.new()
	shape_rect.size = gate_size
	collision_shape.shape = shape_rect
	collision_shape.one_way_collision = (gate_kind == "drop_bridge" and one_way_deck)
	_apply_kinematic_pose()


func configure_side_arch(level: Node, area: Area2D, data: Dictionary) -> void:
	_bound_level_ref = weakref(level) if level != null else null
	has_explicit_rect = false
	lever_id = String(data.get("id", area.name))
	shortcut_id = String(data.get("shortcut_id", area.get_meta("shortcut_id", "")))
	theme_id = _resolve_theme(level)
	var requested_kind := String(data.get("gate_kind", "portcullis")).to_lower()
	gate_kind = requested_kind if requested_kind in ["portcullis", "drop_bridge"] else "portcullis"
	hinge_side = -1 if _default_side_offset_x(data, theme_id) < 0.0 else 1
	z_index = -1
	_ensure_nodes()
	var side_x := _default_side_offset_x(data, theme_id)
	if gate_kind == "drop_bridge":
		gate_size = Vector2(76.0, 16.0)
		closed_origin = Vector2(side_x, 32.0)
		collision_shape.position = Vector2(-float(hinge_side) * gate_size.x * 0.5, 0.0)
	else:
		gate_size = Vector2(40.0, 96.0)
		# Lever centers stand 40px above floor top across all six chapters; +40 is exact floor level.
		closed_origin = Vector2(side_x, 40.0 - gate_size.y * 0.5)
		collision_shape.position = Vector2.ZERO
	authored_rect = Rect2(closed_origin - gate_size * 0.5, gate_size)
	var shape_rect := RectangleShape2D.new()
	shape_rect.size = gate_size
	collision_shape.shape = shape_rect
	collision_shape.one_way_collision = false
	_apply_kinematic_pose()


func _ensure_nodes() -> void:
	if collision_shape == null:
		collision_shape = get_node_or_null("GateCollision") as CollisionShape2D
	if collision_shape == null:
		collision_shape = CollisionShape2D.new()
		collision_shape.name = "GateCollision"
		add_child(collision_shape)
	if mechanism_art == null:
		mechanism_art = get_node_or_null("GateMechanismArt") as Node2D
	if mechanism_art == null:
		var art := GateMechanismArt.new()
		art.name = "GateMechanismArt"
		art.owner_gate = self
		mechanism_art = art
		add_child(art)


func set_open(value: bool, animate: bool = false, play_feedback: bool = false) -> void:
	var target := 1.0 if value else 0.0
	var state_changed := (is_open != value)
	is_open = value
	_latch_spark_timer = 0.0
	if animate and state_changed and is_inside_tree():
		animating = true
	else:
		animating = false
		travel = target
	_apply_collision_state()
	_apply_kinematic_pose()
	if state_changed and value and play_feedback:
		_emit_opening_feedback()
	_update_processing_state()
	if is_instance_valid(mechanism_art):
		mechanism_art.queue_redraw()


func _apply_collision_state() -> void:
	if collision_shape == null:
		return
	if has_explicit_rect:
		if gate_kind == "drop_bridge":
			# Drop bridge starts raised (gap unbridged) and becomes a solid walkable deck once lowered.
			var active_deck := is_open
			collision_layer = WORLD_SOLID_LAYER if active_deck else 0
			collision_shape.set_deferred("disabled", not active_deck)
			collision_shape.disabled = not active_deck
		else:
			# Portcullis starts sealed (blocking layer 1) and clears collision when raised.
			var sealed := not is_open
			collision_layer = WORLD_SOLID_LAYER if sealed else 0
			collision_shape.set_deferred("disabled", not sealed)
			collision_shape.disabled = not sealed
	else:
		# Side-arch mechanism uses isolated MECHANISM_LAYER when closed and clears to 0 when open.
		var locked_bolt := not is_open
		collision_layer = MECHANISM_LAYER if locked_bolt else 0
		collision_shape.set_deferred("disabled", not locked_bolt)
		collision_shape.disabled = not locked_bolt


func _eased_travel() -> float:
	var t := clampf(travel, 0.0, 1.0)
	if gate_kind == "drop_bridge":
		# Crisp gravity drop with a subtle damped iron-stop settle at the end.
		var inv := 1.0 - t
		return 1.0 - inv * inv * (1.0 + 0.35 * sin(t * PI))
	# Smooth heavy counterweight lift with slight mechanical lock-in.
	return smoothstep(0.0, 1.0, t)


func _lift_distance() -> float:
	return maxf(28.0, gate_size.y - (12.0 if has_explicit_rect else 22.0))


func ratchet_gear_angle() -> float:
	return clampf(travel, 0.0, 1.0) * TAU * 1.5


func is_latch_spark_active() -> bool:
	return _latch_spark_timer > 0.0


func last_draw_primitive_count() -> int:
	return _last_draw_primitives


func active_art_asset_id() -> String:
	if gate_kind == "drop_bridge":
		return "A-011"
	if not has_explicit_rect:
		return "A-012"
	return "A-010"


func active_art_frame_index() -> int:
	return 1 if (is_open or travel >= 0.5) else 0


func used_hand_drawn_art() -> bool:
	return _used_hand_drawn_art


func _apply_kinematic_pose() -> void:
	var eased := _eased_travel()
	if gate_kind == "drop_bridge":
		position = closed_origin
		var upright_angle := float(hinge_side) * PI * 0.46
		rotation = lerpf(upright_angle, 0.0, eased)
	else:
		rotation = 0.0
		position = closed_origin - Vector2(0.0, _lift_distance() * eased)


func _emit_opening_feedback() -> void:
	var level := _bound_level()
	if level != null:
		if gate_kind == "drop_bridge":
			LEVEL_AUDIO.play_sfx(level, "gate_hookring", -8.0, GATE_HOOKRING_SFX, 0.94)
			LEVEL_AUDIO.play_sfx(level, "gate_guardbreak", -9.5, GATE_GUARDBREAK_SFX, 0.88)
		else:
			LEVEL_AUDIO.play_sfx(level, "gate_wallshaft", -8.0, GATE_WALLSHAFT_SFX, 0.92)
			LEVEL_AUDIO.play_sfx(level, "lever_latch", -9.0, LEVER_LATCH_SFX, 0.86)
		sfx_trigger_count += 1
	_trigger_camera_nudge(level)


func _trigger_camera_nudge(level: Node) -> void:
	var shake_scale := 1.0
	var player: Node = level.get("player") if level != null else null
	if player != null and is_instance_valid(player):
		if player.has_method("_accessibility"):
			var prefs: Variant = player.call("_accessibility")
			if prefs is Dictionary:
				shake_scale = clampf(float(prefs.get("camera_shake", 1.0)), 0.0, 1.0)
		if player.has_method("_add_trauma"):
			player.call("_add_trauma", CAMERA_NUDGE_TRAUMA)
		if shake_scale > 0.0 and player.get("feel") == null:
			_camera_nudge_timer = 0.24
			_camera_nudge_peak = 3.2 * shake_scale
	nudge_count += 1
	last_nudge_strength = CAMERA_NUDGE_TRAUMA * shake_scale


func _clear_fallback_camera_nudge() -> void:
	if _camera_nudge_applied == Vector2.ZERO:
		return
	var level := _bound_level()
	var player: Node = level.get("player") if level != null else null
	if player != null and is_instance_valid(player):
		var cam := player.get_node_or_null("Camera2D") as Camera2D
		if cam != null:
			cam.offset -= _camera_nudge_applied
	_camera_nudge_applied = Vector2.ZERO
	_camera_nudge_timer = 0.0


func _step_fallback_camera_nudge(delta: float) -> void:
	if _camera_nudge_timer <= 0.0:
		_clear_fallback_camera_nudge()
		return
	var level := _bound_level()
	var player: Node = level.get("player") if level != null else null
	var cam := player.get_node_or_null("Camera2D") as Camera2D if player != null and is_instance_valid(player) else null
	if cam == null:
		_camera_nudge_applied = Vector2.ZERO
		_camera_nudge_timer = 0.0
		return
	cam.offset -= _camera_nudge_applied
	_camera_nudge_timer = maxf(0.0, _camera_nudge_timer - delta)
	if _camera_nudge_timer <= 0.0:
		_camera_nudge_applied = Vector2.ZERO
		return
	var decay := _camera_nudge_timer / 0.24
	var wave := sin((1.0 - decay) * TAU * 3.0) * _camera_nudge_peak * decay
	_camera_nudge_applied = Vector2(0.0, wave)
	cam.offset += _camera_nudge_applied


func _bound_level() -> Node:
	if _bound_level_ref != null:
		var host := _bound_level_ref.get_ref() as Node
		if is_instance_valid(host):
			return host
	return LEVEL_HOST.of(self)


func _update_processing_state() -> void:
	set_process(animating or _camera_nudge_timer > 0.0 or _latch_spark_timer > 0.0)


func _process(delta: float) -> void:
	var target := 1.0 if is_open else 0.0
	var redraw_needed := false
	if animating:
		var was_animating := animating
		if DURATION <= 0.001:
			travel = target
			animating = false
		else:
			travel = move_toward(travel, target, maxf(delta, 0.0) / DURATION)
			if is_equal_approx(travel, target):
				travel = target
				animating = false
		if was_animating and not animating and is_open and is_equal_approx(travel, 1.0):
			latch_spark_count += 1
			_latch_spark_timer = LATCH_SPARK_DURATION if DECORATIVE_MOTION.enabled else 0.0
		_apply_kinematic_pose()
		redraw_needed = true
	elif _latch_spark_timer > 0.0:
		if not DECORATIVE_MOTION.enabled:
			_latch_spark_timer = 0.0
		else:
			_latch_spark_timer = maxf(0.0, _latch_spark_timer - maxf(delta, 0.0))
		redraw_needed = true
	if redraw_needed and is_instance_valid(mechanism_art):
		mechanism_art.queue_redraw()
	if _camera_nudge_timer > 0.0 or _camera_nudge_applied != Vector2.ZERO:
		_step_fallback_camera_nudge(delta)
	if not animating and _camera_nudge_timer <= 0.0 and _latch_spark_timer <= 0.0:
		_update_processing_state()


func map_link_snapshot(level: Node = null) -> Dictionary:
	var host := level if level != null and is_instance_valid(level) else _bound_level()
	if host == null:
		return {"shortcut_id": shortcut_id, "open": is_open, "glyph": "⇆" if is_open else "⊣", "from": "", "to": ""}
	var cfg: Dictionary = host.get("config") if host.get("config") is Dictionary else {}
	var opened_dict: Dictionary = host.get("opened_shortcuts") if host.get("opened_shortcuts") is Dictionary else {}
	var flags_dict: Dictionary = host.get("story_flags") if host.get("story_flags") is Dictionary else {}
	var region_id := String(cfg.get("id", ""))
	var from_room := ""
	var to_room := ""
	for conn in cfg.get("connections", []):
		if conn is Dictionary and String(conn.get("shortcut_id", "")) == shortcut_id:
			from_room = String(conn.get("from", ""))
			to_room = String(conn.get("to", ""))
			break
	var charted_records := SURVEY_KNOWLEDGE.shortcut_records(cfg, flags_dict, region_id, opened_dict)
	var survey_glyph := "⇆" if opened_dict.has(shortcut_id) else "⊣"
	for rec in charted_records:
		if String(rec.get("id", "")) == shortcut_id:
			survey_glyph = String(rec.get("text", survey_glyph))
			break
	return {
		"shortcut_id": shortcut_id,
		"open": opened_dict.has(shortcut_id),
		"gate_open": is_open,
		"glyph": survey_glyph,
		"from": from_room,
		"to": to_room,
	}


func _palette() -> Dictionary:
	var low := theme_id.to_lower()
	if low.contains("rain") or low.contains("ch02"):
		return {
			"stone": Color("#1d252d"),
			"stone_hi": Color("#415261"),
			"iron": Color("#13181e"),
			"bar_hi": Color("#63798c"),
			"bronze": Color("#b87c4c"),
			"open_glow": Color("#7ec4cf"),
			"rope": Color("#9c5840"),
		}
	if low.contains("salt") or low.contains("ch03"):
		return {
			"stone": Color("#2b2d34"),
			"stone_hi": Color("#6b707d"),
			"iron": Color("#1a1d24"),
			"bar_hi": Color("#a2a8b4"),
			"bronze": Color("#dfd5bc"),
			"open_glow": Color("#e8c97d"),
			"rope": Color("#b35a52"),
		}
	if low.contains("greenhouse") or low.contains("string") or low.contains("ch04"):
		return {
			"stone": Color("#23291f"),
			"stone_hi": Color("#4c5940"),
			"iron": Color("#171c15"),
			"bar_hi": Color("#7c8f63"),
			"bronze": Color("#cfa95d"),
			"open_glow": Color("#9fd17b"),
			"rope": Color("#bd4a52"),
		}
	if low.contains("obsidian") or low.contains("pilgrim") or low.contains("ch05"):
		return {
			"stone": Color("#1c1721"),
			"stone_hi": Color("#42364c"),
			"iron": Color("#110e15"),
			"bar_hi": Color("#705c7a"),
			"bronze": Color("#d18456"),
			"open_glow": Color("#e6aa68"),
			"rope": Color("#c94c4c"),
		}
	if low.contains("crown") or low.contains("ch06"):
		return {
			"stone": Color("#221b27"),
			"stone_hi": Color("#574860"),
			"iron": Color("#141019"),
			"bar_hi": Color("#947f9c"),
			"bronze": Color("#ebd090"),
			"open_glow": Color("#e05a6d"),
			"rope": Color("#d4485c"),
		}
	return {
		"stone": Color("#212b24"),
		"stone_hi": Color("#415446"),
		"iron": Color("#141b16"),
		"bar_hi": Color("#69826d"),
		"bronze": Color("#c8a461"),
		"open_glow": Color("#88c997"),
		"rope": Color("#b84e4a"),
	}


func _mechanism_local_bounds() -> Rect2:
	var pad := 36.0
	if gate_kind == "drop_bridge":
		var span := maxf(gate_size.x, 96.0)
		return Rect2(-span - pad, -span - pad, (span + pad) * 2.0, (span + pad) * 2.0)
	var half_w := gate_size.x * 0.5 + 26.0
	var lift_span := _lift_distance() + gate_size.y * 0.5 + 34.0
	return Rect2(-half_w, -gate_size.y * 0.5 - 30.0, half_w * 2.0, lift_span + gate_size.y * 0.5 + 34.0)


func _is_mechanism_onscreen(canvas: Node2D) -> bool:
	if canvas == null or not is_instance_valid(canvas) or not canvas.is_inside_tree():
		return true
	var vp := canvas.get_viewport_rect()
	if not vp.has_area():
		return true
	var xform := canvas.get_global_transform_with_canvas()
	if not xform.is_finite():
		return true
	var local := _mechanism_local_bounds()
	var p0 := xform * local.position
	var p1 := xform * Vector2(local.end.x, local.position.y)
	var p2 := xform * local.end
	var p3 := xform * Vector2(local.position.x, local.end.y)
	var bounds := Rect2(p0, Vector2.ZERO).expand(p1).expand(p2).expand(p3)
	return vp.grow(VIEW_CULL_MARGIN).intersects(bounds)


func _draw_mechanism(canvas: Node2D) -> void:
	if not _is_mechanism_onscreen(canvas):
		_last_draw_primitives = 0
		if canvas is GateMechanismArt:
			(canvas as GateMechanismArt)._culled_offscreen = true
			canvas.set_process(true)
		return
	if canvas is GateMechanismArt:
		(canvas as GateMechanismArt)._culled_offscreen = false
		canvas.set_process(false)
	_last_draw_primitives = 0
	var pal := _palette()
	if gate_kind == "drop_bridge":
		_draw_drop_bridge(canvas, pal)
	else:
		_draw_portcullis(canvas, pal)


func _draw_latch_spark_burst(canvas: Node2D, anchor: Vector2, burst_dir: Vector2, dust_col: Color) -> void:
	if _latch_spark_timer <= 0.0:
		return
	var progress := 1.0 - clampf(_latch_spark_timer / LATCH_SPARK_DURATION, 0.0, 1.0)
	var fade := 1.0 - progress
	var base_angle := burst_dir.angle() if not burst_dir.is_zero_approx() else -PI * 0.25
	var rays := PackedVector2Array()
	for idx in 5:
		var spread := (float(idx) - 2.0) * 0.44
		var ray_dir := Vector2.RIGHT.rotated(base_angle + spread)
		var r0 := 2.0 + progress * 5.0
		var r1 := 8.5 + progress * 15.0 + float(idx % 2) * 3.5
		rays.append(anchor + ray_dir * r0)
		rays.append(anchor + ray_dir * r1)
	canvas.draw_multiline(rays, Color(LATCH_SPARK_COL.r, LATCH_SPARK_COL.g, LATCH_SPARK_COL.b, fade * 0.94), 1.8, false)
	canvas.draw_circle(anchor, lerpf(5.8, 1.4, progress), Color(LATCH_CORE_COL.r, LATCH_CORE_COL.g, LATCH_CORE_COL.b, fade * 0.72))
	var dust_alpha := fade * 0.44
	var d1 := anchor + Vector2(-7.0 - progress * 8.0, -3.0 - progress * 7.0)
	var d2 := anchor + Vector2(6.5 + progress * 9.0, -2.0 - progress * 6.0)
	canvas.draw_circle(d1, 2.8 + progress * 3.2, Color(dust_col.r, dust_col.g, dust_col.b, dust_alpha))
	canvas.draw_circle(d2, 2.4 + progress * 2.8, Color(dust_col.r, dust_col.g, dust_col.b, dust_alpha))
	_last_draw_primitives += 4


func _draw_portcullis(canvas: Node2D, pal: Dictionary) -> void:
	var stone_hi: Color = pal.stone_hi
	var bronze: Color = pal.bronze
	var glow: Color = pal.open_glow

	var eased := _eased_travel()
	var lift := _lift_distance() * eased
	var frame_off := Vector2(0.0, lift)
	var half_w := gate_size.x * 0.5
	var half_h := gate_size.y * 0.5
	var arch_bot := half_h + frame_off.y

	if not has_explicit_rect:
		if MECH_ART.asset_texture("A-012") != null:
			_used_hand_drawn_art = true
			var ratchet_scale := Vector2(0.64, 0.64)
			var anchor := Vector2(0.0, arch_bot)
			var tint := Color.WHITE.lerp(bronze, 0.08)
			if travel > 0.02 and travel < 0.98:
				MECH_ART.draw_slice(canvas, "A-012", 0, anchor, ratchet_scale, tint)
				MECH_ART.draw_slice(canvas, "A-012", 1, anchor, ratchet_scale, Color(tint.r, tint.g, tint.b, clampf(travel, 0.0, 1.0)))
				_last_draw_primitives += 2
				var gear_center := Vector2(-4.0, arch_bot - 44.0)
				var gear_angle := ratchet_gear_angle()
				var spoke_dir := Vector2.RIGHT.rotated(gear_angle)
				canvas.draw_line(gear_center - spoke_dir * 12.0, gear_center + spoke_dir * 12.0, Color(bronze.r, bronze.g, bronze.b, 0.65), 1.8, false)
				canvas.draw_circle(gear_center, 2.8, glow if is_open else bronze)
				_last_draw_primitives += 2
			else:
				MECH_ART.draw_slice(canvas, "A-012", active_art_frame_index(), anchor, ratchet_scale, tint)
				_last_draw_primitives += 1
			if is_open:
				canvas.draw_circle(Vector2(-3.0, arch_bot - 22.0), 8.5, Color(glow.r, glow.g, glow.b, 0.22))
				_last_draw_primitives += 1
			if _latch_spark_timer > 0.0:
				_draw_latch_spark_burst(canvas, Vector2(-12.0, arch_bot - 58.0), Vector2(0.45, -0.88), stone_hi)
			return
	else:
		if MECH_ART.asset_texture("A-010") != null:
			_used_hand_drawn_art = true
			var sy := gate_size.y / 191.0
			var sx := maxf(sy * 0.92, (gate_size.x + 18.0) / 90.0)
			var scale_vec := Vector2(sx, sy)
			var anchor := Vector2(0.0, arch_bot)
			var tint := Color.WHITE.lerp(stone_hi, 0.08)
			if eased <= 0.01:
				MECH_ART.draw_slice(canvas, "A-010", 0, anchor, scale_vec, tint)
				_last_draw_primitives += 1
			elif eased >= 0.99:
				var open_tint := Color(glow.r, glow.g, glow.b, 0.13)
				canvas.draw_rect(Rect2(-half_w + 7.0, arch_bot - gate_size.y * 0.72, (half_w - 7.0) * 2.0, gate_size.y * 0.72), open_tint)
				MECH_ART.draw_slice(canvas, "A-010", 1, anchor, scale_vec, tint)
				_last_draw_primitives += 2
			else:
				var open_tint := Color(glow.r, glow.g, glow.b, 0.13 * eased)
				canvas.draw_rect(Rect2(-half_w + 7.0, arch_bot - gate_size.y * 0.72 * eased, (half_w - 7.0) * 2.0, gate_size.y * 0.72 * eased), open_tint)
				MECH_ART.draw_slice(canvas, "A-010", 1, anchor, scale_vec, tint)
				_last_draw_primitives += 2
				var grate_h := 186.0
				var visible_h := maxf(4.0, grate_h * (1.0 - eased))
				var src_grate := Rect2(34.0, 160.0 + grate_h - visible_h, 60.0, visible_h)
				var dest_grate := Rect2(-30.0 * sx, arch_bot - 193.0 * sy, 60.0 * sx, visible_h * sy)
				MECH_ART.draw_subregion(canvas, "A-010", src_grate, dest_grate, tint)
				_last_draw_primitives += 1
				var pinion_center := Vector2(0.0, arch_bot - 224.0 * sy)
				var spoke := Vector2.RIGHT.rotated(ratchet_gear_angle()) * (8.0 * sx)
				canvas.draw_line(pinion_center - spoke, pinion_center + spoke, bronze, 2.0, false)
				canvas.draw_circle(pinion_center, 2.6, glow if is_open else bronze)
				_last_draw_primitives += 2
			if _latch_spark_timer > 0.0:
				_draw_latch_spark_burst(canvas, Vector2(0.0, arch_bot - gate_size.y - 10.0), Vector2(0.45, -0.88), stone_hi)
			return

	_used_hand_drawn_art = false
	var stone: Color = pal.stone
	var iron: Color = pal.iron
	var bar_hi: Color = pal.bar_hi
	# Counter-offset so the masonry archway, chain guide and pinion gear stay anchored in world space
	# while `self` (and the portcullis grate + collider) physically rises by `lift`.
	var arch_top := -half_h - 20.0 + frame_off.y

	# 1. Stationary gothic stone archway & recessed threshold (4-5 prims)
	var outer := PackedVector2Array([
		Vector2(-half_w - 9.0, arch_bot),
		Vector2(-half_w - 8.0, arch_top + 22.0),
		Vector2(-half_w * 0.58, arch_top + 4.0),
		Vector2(0.0, arch_top - 6.0),
		Vector2(half_w * 0.58, arch_top + 4.0),
		Vector2(half_w + 8.0, arch_top + 22.0),
		Vector2(half_w + 9.0, arch_bot),
	])
	canvas.draw_colored_polygon(outer, stone)
	canvas.draw_polyline(outer, stone_hi, 2.0, false)
	canvas.draw_rect(Rect2(-half_w + 4.0, arch_top + 14.0, (half_w - 4.0) * 2.0, arch_bot - (arch_top + 14.0)), ARCH_RECESS_COL)
	canvas.draw_rect(Rect2(-half_w - 11.0, arch_bot - 4.0, (half_w + 11.0) * 2.0, 6.0), stone_hi)
	_last_draw_primitives += 4

	# Open passage beacon ribbon inside arch when lifted
	if eased > 0.08:
		var open_tint := Color(glow.r, glow.g, glow.b, 0.24 * eased)
		canvas.draw_rect(Rect2(-half_w + 7.0, arch_bot - gate_size.y * 0.72 * eased, (half_w - 7.0) * 2.0, gate_size.y * 0.72 * eased), open_tint)
		_last_draw_primitives += 1

	# 2. Stationary counterweight chain & dropping iron weight synced directly to `travel` (6 prims)
	var chain_side := -1.0 if closed_origin.x < 0.0 else 1.0
	var chain_x := chain_side * (half_w + 13.0)
	var pulley_pos := Vector2(chain_x, arch_top + 14.0)
	var weight_y := lerpf(arch_top + 30.0, arch_bot - 22.0, clampf(travel, 0.0, 1.0))
	canvas.draw_line(pulley_pos + Vector2(0.0, 4.0), Vector2(chain_x, weight_y + 2.0), iron, 3.2, false)
	var chain_links := PackedVector2Array()
	var chain_phase := fmod(clampf(travel, 0.0, 1.0) * 44.0, 8.0)
	var link_y := pulley_pos.y + 7.0 + chain_phase
	while link_y < weight_y - 3.0:
		chain_links.append(Vector2(chain_x - 2.3, link_y))
		chain_links.append(Vector2(chain_x + 2.3, link_y))
		link_y += 8.0
	if not chain_links.is_empty():
		canvas.draw_multiline(chain_links, bar_hi, 2.0, false)
		_last_draw_primitives += 1
	canvas.draw_rect(Rect2(chain_x - 6.5, weight_y, 13.0, 20.0), iron)
	canvas.draw_rect(Rect2(chain_x - 5.0, weight_y + 2.0, 10.0, 4.5), bronze)
	canvas.draw_circle(pulley_pos, 6.5, iron)
	canvas.draw_arc(pulley_pos, 5.5, 0.0, TAU, 14, bronze, 1.8, false)
	_last_draw_primitives += 5

	# 3. Moving wrought-iron portcullis grate, forged iron spear-tips & riveted cross-braces (11-12 prims)
	var bar_count := clampi(int(round(gate_size.x / 12.0)), 3, 4)
	var bar_cores := PackedVector2Array()
	var bar_edges := PackedVector2Array()
	var bar_xs: Array[float] = []
	for i in range(bar_count):
		var u := 0.5 if bar_count == 1 else float(i) / float(bar_count - 1)
		var bx := lerpf(-half_w + 6.0, half_w - 6.0, u)
		bar_xs.append(bx)
		bar_cores.append(Vector2(bx, -half_h + 4.0))
		bar_cores.append(Vector2(bx, half_h - 6.0))
		bar_edges.append(Vector2(bx - 1.1, -half_h + 5.0))
		bar_edges.append(Vector2(bx - 1.1, half_h - 8.0))
	canvas.draw_multiline(bar_cores, iron, 4.2, false)
	canvas.draw_multiline(bar_edges, bar_hi, 1.3, false)
	_last_draw_primitives += 2
	for bx in bar_xs:
		# Forged iron spear-tip spikes with faceted bevel at portcullis foot
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(bx - 3.6, half_h - 7.0),
			Vector2(bx, half_h - 10.5),
			Vector2(bx + 3.6, half_h - 7.0),
			Vector2(bx, half_h + 2.5),
		]), bar_hi.darkened(0.14))
		_last_draw_primitives += 1

	# Central forged toothed rack spine engaged by the upper ratchet gear
	var rack_teeth := PackedVector2Array()
	var tooth_y := -half_h + 8.0
	while tooth_y < half_h - 12.0:
		rack_teeth.append(Vector2(-4.5, tooth_y))
		rack_teeth.append(Vector2(4.5, tooth_y))
		tooth_y += 10.0
	if not rack_teeth.is_empty():
		canvas.draw_multiline(rack_teeth, bronze.darkened(0.14), 3.6, false)
		_last_draw_primitives += 1

	# Forged riveted cross-braces
	var brace_highlights := PackedVector2Array()
	var brace_rivets := PackedVector2Array()
	for frac: float in [0.22, 0.54, 0.84]:
		var hy := lerpf(-half_h, half_h, frac)
		canvas.draw_rect(Rect2(-half_w + 3.0, hy - 3.5, (half_w - 3.0) * 2.0, 7.0), iron)
		_last_draw_primitives += 1
		brace_highlights.append(Vector2(-half_w + 4.0, hy - 2.2))
		brace_highlights.append(Vector2(half_w - 4.0, hy - 2.2))
		for bx in bar_xs:
			brace_rivets.append(Vector2(bx - 1.3, hy))
			brace_rivets.append(Vector2(bx + 1.3, hy))
	canvas.draw_multiline(brace_highlights, bar_hi, 1.3, false)
	canvas.draw_multiline(brace_rivets, glow if is_open else bronze, 2.8, false)
	_last_draw_primitives += 2

	# 4. Rotating toothed ratchet gear wheel & spring-loaded locking pawl synced directly to `travel` (6 prims)
	var gear_center := Vector2(0.0, arch_top + 13.0)
	var gear_angle := ratchet_gear_angle()
	canvas.draw_circle(gear_center, 11.5, iron)
	var gear_teeth := PackedVector2Array()
	for tooth in range(8):
		var tooth_dir := Vector2.RIGHT.rotated(gear_angle + TAU * float(tooth) / 8.0)
		gear_teeth.append(gear_center + tooth_dir * 9.0)
		gear_teeth.append(gear_center + tooth_dir * 14.2)
	canvas.draw_multiline(gear_teeth, bronze, 3.0, false)
	canvas.draw_arc(gear_center, 9.5, 0.0, TAU, 16, bronze, 2.0, false)
	canvas.draw_circle(gear_center, 3.2, glow if is_open else bar_hi)
	var pawl_kick := sin(clampf(travel, 0.0, 1.0) * TAU * 8.0) * 2.2 if animating else 0.0
	var pawl_pivot := gear_center + Vector2(15.0, -7.5)
	var pawl_tip := gear_center + Vector2(8.5, -9.5 - pawl_kick)
	canvas.draw_line(pawl_pivot, pawl_tip, bar_hi, 2.4, false)
	canvas.draw_circle(pawl_pivot, 2.2, bronze)
	_last_draw_primitives += 6

	# 5. Deterministic lock-latch metallic spark/dust puff at `travel` completion (4 prims while active)
	if _latch_spark_timer > 0.0:
		_draw_latch_spark_burst(canvas, pawl_tip, Vector2(0.45, -0.88), stone_hi)


func _draw_drop_bridge(canvas: Node2D, pal: Dictionary) -> void:
	var stone_hi: Color = pal.stone_hi
	var iron: Color = pal.iron
	var bronze: Color = pal.bronze

	var dir := -float(hinge_side) # +1 extends right from left hinge; -1 extends left from right hinge
	var span := gate_size.x
	var thick := gate_size.y
	var half_t := thick * 0.5
	var raw_t := clampf(travel, 0.0, 1.0)
	var eased := _eased_travel()

	if MECH_ART.asset_texture("A-011") != null:
		_used_hand_drawn_art = true
		var sx := span / 144.0
		var sy := clampf(sx, 0.65, 1.15)
		var scale_vec := Vector2(sx, sy)
		var anchor := Vector2(0.0, -half_t + 22.0 * sy)
		var tint := Color.WHITE.lerp(bronze, 0.08)
		canvas.draw_set_transform(Vector2.ZERO, -rotation, Vector2(dir, 1.0))
		if eased <= 0.01:
			MECH_ART.draw_slice(canvas, "A-011", 0, anchor, scale_vec, tint)
			_last_draw_primitives += 1
		elif eased >= 0.99:
			MECH_ART.draw_slice(canvas, "A-011", 1, anchor, scale_vec, tint)
			_last_draw_primitives += 1
		else:
			# Stationary carved stone hinge pier + rotating hand-drawn timber-and-iron bridge leaf
			var src_pier := Rect2(277.0, 33.0, 76.0, 202.0)
			var dest_pier := Rect2(anchor + Vector2(-70.0 * sx, -169.0 * sy), Vector2(76.0 * sx, 202.0 * sy))
			MECH_ART.draw_subregion(canvas, "A-011", src_pier, dest_pier, tint)
			_last_draw_primitives += 1
			canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2(dir, 1.0))
			var src_plank := Rect2(347.0, 178.0, 144.0, 28.0)
			var dest_plank := Rect2(0.0, -half_t, span, maxf(thick + 4.0, 28.0 * sy))
			MECH_ART.draw_subregion(canvas, "A-011", src_plank, dest_plank, tint)
			_last_draw_primitives += 1
			canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			var inv_rot := -rotation
			var pier_eye_top := Vector2(-dir * 4.0 * sx, anchor.y - 96.0 * sy).rotated(inv_rot)
			var pier_eye_mid := Vector2(-dir * 4.0 * sx, anchor.y - 72.0 * sy).rotated(inv_rot)
			canvas.draw_line(pier_eye_top, Vector2(dir * span * 0.88, -half_t), iron, 2.2, false)
			canvas.draw_line(pier_eye_mid, Vector2(dir * span * 0.54, -half_t), bronze, 1.8, false)
			_last_draw_primitives += 2
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if _latch_spark_timer > 0.0:
			var tip_local := Vector2(dir * (span - 10.0), half_t)
			_draw_latch_spark_burst(canvas, tip_local, Vector2(-dir * 0.4, -0.9), stone_hi)
		return

	_used_hand_drawn_art = false
	var stone: Color = pal.stone
	var bar_hi: Color = pal.bar_hi
	var rope_col: Color = pal.rope
	var glow: Color = pal.open_glow

	# 1. Stationary world-space stanchion, counterweight & upper winch ratchet gear (11 prims)
	var inv_rot := -rotation
	var post_h := minf(span * 0.82, 92.0)
	var post_top := Vector2(0.0, -post_h).rotated(inv_rot)
	var post_base := Vector2(0.0, half_t + 5.0).rotated(inv_rot)
	canvas.draw_line(post_base, post_top, iron, 6.0, false)
	canvas.draw_line(post_base, post_top, stone_hi, 2.0, false)
	# Counterweight block descending along rear face of stanchion in sync with `travel`
	var cw_local := Vector2(-dir * 8.5, lerpf(-post_h + 18.0, -10.0, raw_t)).rotated(inv_rot)
	canvas.draw_circle(cw_local, 5.2, iron)
	canvas.draw_circle(cw_local, 2.6, bronze)
	# Upper toothed ratchet winch wheel synchronized directly to `travel`
	var winch_angle := ratchet_gear_angle() * dir
	canvas.draw_circle(post_top, 8.8, iron)
	var winch_teeth := PackedVector2Array()
	for tooth in range(8):
		var tdir := Vector2.RIGHT.rotated(winch_angle + TAU * float(tooth) / 8.0)
		winch_teeth.append(post_top + tdir * 7.2)
		winch_teeth.append(post_top + tdir * 11.4)
	canvas.draw_multiline(winch_teeth, bronze, 2.4, false)
	canvas.draw_arc(post_top, 7.2, 0.0, TAU, 14, bronze, 1.7, false)
	canvas.draw_circle(post_top, 2.4, glow if is_open else bar_hi)
	_last_draw_primitives += 8

	# Taut forged suspension chains spanning stanchion winch to bridge eye-rings
	var mid_eye := Vector2(dir * span * 0.54, -half_t)
	var tip_local := Vector2(dir * (span - 10.0), -half_t)
	canvas.draw_line(post_top, tip_local, iron, 2.6, false)
	canvas.draw_line(post_top, mid_eye, rope_col if not is_open else iron.lerp(bar_hi, 0.35), 2.0, false)
	var susp_ticks := PackedVector2Array()
	var chain_vec := tip_local - post_top
	var chain_perp := Vector2(-chain_vec.y, chain_vec.x).normalized() * 2.1
	var tick_shift := fmod(raw_t * 3.0, 1.0) * 0.14
	for step_i in range(1, 7):
		var frac := clampf(float(step_i) / 7.0 + tick_shift * 0.4, 0.08, 0.94)
		var pt := post_top + chain_vec * frac
		susp_ticks.append(pt - chain_perp)
		susp_ticks.append(pt + chain_perp)
	canvas.draw_multiline(susp_ticks, bar_hi, 1.6, false)
	_last_draw_primitives += 3

	# 2. Rotating heavy timber-and-iron bridge leaf with forged iron hinge straps & rivets (10 prims)
	var x0 := 0.0 if dir > 0.0 else -span
	canvas.draw_rect(Rect2(x0, -half_t, span, thick), stone)
	canvas.draw_rect(Rect2(x0 + 2.0, -half_t + 2.0, span - 4.0, maxf(4.0, thick - 5.0)), iron.lerp(bronze, 0.28))
	canvas.draw_line(Vector2(x0, -half_t + 1.0), Vector2(x0 + span, -half_t + 1.0), glow if is_open else bronze, 2.2, false)
	canvas.draw_line(Vector2(x0, half_t - 1.0), Vector2(x0 + span, half_t - 1.0), bar_hi, 1.6, false)
	# Forged iron hinge straps extending from hinge drum across timber deck
	var strap_len := minf(span * 0.42, 46.0)
	var strap_x0 := 0.0 if dir > 0.0 else -strap_len
	canvas.draw_rect(Rect2(strap_x0, -half_t + 1.5, strap_len, 3.8), iron)
	canvas.draw_rect(Rect2(strap_x0, half_t - 5.3, strap_len, 3.8), iron)
	var plank_lines := PackedVector2Array()
	var plank_rivets := PackedVector2Array()
	var plank_count := clampi(int(round(span / 24.0)), 3, 6)
	for i in range(1, plank_count):
		var px := x0 + span * float(i) / float(plank_count)
		plank_lines.append(Vector2(px, -half_t + 2.0))
		plank_lines.append(Vector2(px, half_t - 2.0))
		plank_rivets.append(Vector2(px - 4.5, 0.0))
		plank_rivets.append(Vector2(px - 2.0, 0.0))
	for sr: float in [0.16, 0.30]:
		var rx: float = dir * span * sr
		plank_rivets.append(Vector2(rx - 1.2, -half_t + 3.4))
		plank_rivets.append(Vector2(rx + 1.2, -half_t + 3.4))
		plank_rivets.append(Vector2(rx - 1.2, half_t - 3.4))
		plank_rivets.append(Vector2(rx + 1.2, half_t - 3.4))
	canvas.draw_multiline(plank_lines, iron, 2.0, false)
	canvas.draw_multiline(plank_rivets, bronze, 2.4, false)
	canvas.draw_circle(mid_eye, 2.8, bronze)
	canvas.draw_circle(tip_local, 3.2, bronze)
	_last_draw_primitives += 10

	# 3. Hinge ratchet drum & bronze axle pin at origin (4 prims)
	var drum_r := half_t * 0.78 + 3.2
	canvas.draw_circle(Vector2.ZERO, drum_r, iron)
	var drum_spokes := PackedVector2Array()
	for s_idx in range(6):
		var sdir := Vector2.RIGHT.rotated(winch_angle * 0.65 + TAU * float(s_idx) / 6.0)
		drum_spokes.append(sdir * 3.0)
		drum_spokes.append(sdir * (drum_r + 1.5))
	canvas.draw_multiline(drum_spokes, bronze, 2.0, false)
	canvas.draw_arc(Vector2.ZERO, drum_r - 1.0, 0.0, TAU, 14, bronze, 1.8, false)
	canvas.draw_circle(Vector2.ZERO, 2.6, glow if is_open else bar_hi)
	_last_draw_primitives += 4

	# 4. Deterministic lock-latch metallic spark/dust puff on bridge lock-in (4 prims while active)
	if _latch_spark_timer > 0.0:
		_draw_latch_spark_burst(canvas, tip_local + Vector2(0.0, half_t), Vector2(-dir * 0.4, -0.9), stone_hi)
