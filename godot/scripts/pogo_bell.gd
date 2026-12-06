extends Node2D
## Harmless Silksong-style aerial downslash bounce targets (clappers, valve lanterns,
## archive censers, resilient thorn buds, ember braziers and crown chimes).
## Strictly trap-free: deals zero contact damage, never enters `hazards` or
## `pogo_surface`, and awards zero thread energy so players cannot farm healing.

const GROUP := "pogo_bell"
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")

const SURFACE_HALF := Vector2(28.0, 28.0)
const RING_DURATION := 0.34
const SWAY_FREQ := 15.0
const SWAY_DAMP := 4.8

var bell_id: String = ""
var kind: String = "bell_clapper"
var chain_length: float = 64.0
var anchored_to_ceiling: bool = false
var managed_by_container: bool = false

var clock := MOTION.new()
var sway_angle: float = 0.0
var sway_velocity: float = 0.0
var rebound_y: float = 0.0
var ring_timer: float = 0.0
var ring_flash_allowed: bool = true
var strike_dir_x: float = 1.0
var strike_count: int = 0


class PogoBellContainer extends Node2D:
	const HOST_HELPER := preload("res://scripts/level_host.gd")
	const BELL_SCRIPT := preload("res://scripts/pogo_bell.gd")

	func _ready() -> void:
		# Run right after Player._physics_process (priority 0) so active hitbox
		# transitions are caught on the exact same physics tick without 1-frame lag,
		# while deferring cleanly if Player's own attack pass already paid pogo.
		process_physics_priority = 10

	func _physics_process(_delta: float) -> void:
		var host := HOST_HELPER.of(self)
		if not is_instance_valid(host) or not HOST_HELPER.owns(host, self):
			return
		if host.get("world_loading") == true or host.get("chapter_transitioning") == true:
			return
		var player: Node = host.get("player")
		if not is_instance_valid(player):
			return
		BELL_SCRIPT.try_trigger_player_pogo(player, get_children())


static func default_kind_for_region(region_id: String) -> String:
	if region_id.contains("ch02"):
		return "valve_lantern"
	if region_id.contains("ch03"):
		return "archive_censer"
	if region_id.contains("ch04"):
		return "thorn_bud"
	if region_id.contains("ch05"):
		return "ember_brazier"
	if region_id.contains("ch06"):
		return "crown_chime"
	return "bell_clapper"


static func _compute_suspension(config: Dictionary, pos: Vector2) -> Dictionary:
	var best_bottom := -INF
	var cave: Variant = config.get("cave_world", {})
	if cave is Dictionary:
		for raw in cave.get("solid_rects", []):
			if raw is Array and raw.size() == 4:
				var rx := float(raw[0])
				var ry := float(raw[1])
				var rw := float(raw[2])
				var rh := float(raw[3])
				var bottom := ry + rh
				if pos.x >= rx + 4.0 and pos.x <= rx + rw - 4.0 and bottom <= pos.y - 20.0:
					best_bottom = maxf(best_bottom, bottom)
	for plat in config.get("platforms", []):
		if not (plat is Dictionary):
			continue
		var role := String(plat.get("collision_role", ""))
		if role in ["one_way", "decorative", "no_collision"]:
			continue
		var raw: Variant = plat.get("rect", [])
		if raw is Array and raw.size() == 4:
			var rx := float(raw[0])
			var ry := float(raw[1])
			var rw := float(raw[2])
			var rh := float(raw[3])
			var bottom := ry + rh
			if pos.x >= rx + 4.0 and pos.x <= rx + rw - 4.0 and bottom <= pos.y - 20.0:
				best_bottom = maxf(best_bottom, bottom)
	var dist := pos.y - best_bottom
	if best_bottom > -INF and dist <= 185.0:
		return {"length": clampf(dist, 26.0, 185.0), "anchored": true}
	return {"length": 78.0, "anchored": false}


static func ensure_region_pogo_bells(level: Node) -> void:
	if not is_instance_valid(level) or not ("config" in level) or not (level.config is Dictionary):
		return
	var config: Dictionary = level.config
	var bells_data: Variant = config.get("pogo_bells", [])
	if not (bells_data is Array) or bells_data.is_empty():
		return
	var region_parent := LEVEL_HOST.region_parent(level)
	if not is_instance_valid(region_parent) or region_parent.get_node_or_null("PogoBells") != null:
		return
	var container := PogoBellContainer.new()
	container.name = "PogoBells"
	var fallback_kind := default_kind_for_region(String(config.get("id", "")))
	for index in bells_data.size():
		var item: Variant = bells_data[index]
		if not (item is Dictionary):
			continue
		var raw_pos: Variant = item.get("position", [])
		if not (raw_pos is Array) or raw_pos.size() < 2:
			continue
		var pos := Vector2(float(raw_pos[0]), float(raw_pos[1]))
		if not pos.is_finite():
			continue
		var bell: Node2D = PogoBellContainer.BELL_SCRIPT.new()
		bell.name = String(item.get("id", "pogo_bell_%d" % index))
		bell.bell_id = bell.name
		bell.kind = String(item.get("kind", fallback_kind))
		bell.position = pos
		bell.z_index = 2
		bell.managed_by_container = true
		var susp := _compute_suspension(config, pos)
		bell.chain_length = float(susp.length)
		bell.anchored_to_ceiling = bool(susp.anchored)
		container.add_child(bell)
	region_parent.add_child(container)


static func try_trigger_player_pogo(player: Node, bells: Array) -> Node2D:
	if not is_instance_valid(player) or not player.is_inside_tree():
		return null
	if float(player.get("attack_timer")) <= 0.0:
		return null
	var attack_shape := player.get("attack_shape") as CollisionShape2D
	if attack_shape == null or attack_shape.disabled:
		return null
	if bool(player.get("attack_pogo_paid")):
		return null
	var current_attack: StringName = player.get("current_attack")
	if current_attack == &"hook_throw":
		return null
	var attack_dir: Vector2 = player.get("current_attack_direction")
	if attack_dir.y <= 0.5:
		return null
	var attack_size: Vector2 = player._attack_size()
	var attack_rect := Rect2(player.global_position + player._attack_center_offset() - attack_size * 0.5, attack_size)
	for candidate in bells:
		if not is_instance_valid(candidate) or not (candidate is Node2D):
			continue
		var bell := candidate as Node2D
		if not bell.is_inside_tree() or not bell.is_visible_in_tree() or not bell.has_method("get_pogo_surface_rect"):
			continue
		var surface: Rect2 = bell.get_pogo_surface_rect()
		if surface.size == Vector2.ZERO or not attack_rect.intersects(surface):
			continue
		var contact := Vector2(
			clampf(player.global_position.x, surface.position.x, surface.end.x),
			clampf(attack_rect.get_center().y, surface.position.y, surface.end.y)
		)
		if not player._attack_line_clear(contact):
			continue
		player._apply_downslash_bounce(contact)
		player.attack_pogo_paid = true
		player._spawn_hit_confirm_vfx(contact, current_attack)
		if bell.has_method("on_pogo_struck"):
			bell.on_pogo_struck(player, contact)
		return bell
	return null


func _ready() -> void:
	add_to_group(GROUP)
	set_process(false)
	set_physics_process(not managed_by_container)
	if not managed_by_container:
		process_physics_priority = 10


func _physics_process(_delta: float) -> void:
	if managed_by_container:
		set_physics_process(false)
		return
	var host := LEVEL_HOST.of(self)
	if not is_instance_valid(host):
		return
	var player: Node = host.get("player")
	if is_instance_valid(player):
		try_trigger_player_pogo(player, [self])


func get_pogo_surface_rect() -> Rect2:
	return Rect2(global_position - SURFACE_HALF, SURFACE_HALF * 2.0)


func on_pogo_struck(player: Node, contact: Vector2) -> void:
	strike_count += 1
	var dir := 1.0
	if is_instance_valid(player) and player is Node2D:
		var dx := global_position.x - (player as Node2D).global_position.x
		if absf(dx) > 2.0:
			dir = signf(dx)
		elif player.get("facing") != null:
			dir = float(player.get("facing"))
	elif absf(global_position.x - contact.x) > 1.0:
		dir = signf(global_position.x - contact.x)
	strike_dir_x = dir
	ring_flash_allowed = true
	if is_instance_valid(player) and player.has_method("_accessibility"):
		var acc: Dictionary = player._accessibility()
		ring_flash_allowed = bool(acc.get("flash_enabled", true))
	if clock.active(self):
		sway_velocity = clampf(sway_velocity + dir * 7.2, -11.0, 11.0)
		sway_angle = clampf(sway_angle + dir * 0.14, -0.58, 0.58)
		rebound_y = 6.5
		ring_timer = RING_DURATION
		set_process(true)
	else:
		sway_angle = 0.0
		sway_velocity = 0.0
		rebound_y = 0.0
		ring_timer = 0.0
		set_process(false)
	queue_redraw()


func _process(delta: float) -> void:
	if not is_finite(delta) or delta <= 0.0 or not clock.active(self):
		return
	var dt := minf(delta, 0.05)
	var accel := -SWAY_FREQ * SWAY_FREQ * sway_angle - 2.0 * SWAY_DAMP * sway_velocity
	sway_velocity += accel * dt
	sway_angle += sway_velocity * dt
	rebound_y = move_toward(rebound_y, 0.0, dt * 32.0)
	ring_timer = maxf(0.0, ring_timer - dt)
	if ring_timer <= 0.0 and absf(sway_angle) < 0.003 and absf(sway_velocity) < 0.02 and rebound_y <= 0.05:
		sway_angle = 0.0
		sway_velocity = 0.0
		rebound_y = 0.0
		set_process(false)
	queue_redraw()


func _draw() -> void:
	var top := Vector2(0.0, -chain_length)
	var tip := Vector2(sin(sway_angle) * 20.0, rebound_y)
	_draw_suspension(top, tip * 0.35)
	draw_set_transform(tip * 0.35, sway_angle, Vector2.ONE)
	match kind:
		"valve_lantern":
			_draw_valve_lantern()
		"archive_censer":
			_draw_archive_censer()
		"thorn_bud":
			_draw_thorn_bud()
		"ember_brazier":
			_draw_ember_brazier()
		"crown_chime":
			_draw_crown_chime()
		_:
			_draw_bell_clapper()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if ring_timer > 0.0 and ring_flash_allowed:
		_draw_strike_resonance(tip * 0.5)


func _draw_suspension(top: Vector2, head: Vector2) -> void:
	var is_organic := kind == "thorn_bud"
	var dark_col := Color("#16231b") if is_organic else Color("#141920")
	var mid_col := Color("#3d6142") if is_organic else (Color("#8f7850") if kind in ["bell_clapper", "archive_censer"] else Color("#6e7889"))
	var segments := maxi(3, int(chain_length / 14.0))
	for i in segments:
		var t0 := float(i) / float(segments)
		var t1 := float(i + 1) / float(segments)
		var alpha := 0.92 if anchored_to_ceiling else smoothstep(0.0, 0.52, t0) * 0.90
		if alpha <= 0.02:
			continue
		var p0 := top.lerp(head + Vector2(0.0, -20.0), t0)
		var p1 := top.lerp(head + Vector2(0.0, -20.0), t1)
		if is_organic:
			var sway_x := sin(t0 * PI * 2.0) * 2.2
			p0.x += sway_x
			p1.x -= sway_x * 0.5
			draw_line(p0, p1, Color(dark_col.r, dark_col.g, dark_col.b, alpha), 5.0, true)
			draw_line(p0, p1, Color(mid_col.r, mid_col.g, mid_col.b, alpha), 2.4, true)
		else:
			draw_line(p0, p1, Color(dark_col.r, dark_col.g, dark_col.b, alpha), 4.6, true)
			if i % 2 == 0:
				draw_line(p0, p1, Color(mid_col.r, mid_col.g, mid_col.b, alpha), 2.0, true)
	if anchored_to_ceiling:
		draw_circle(top + Vector2(0.0, 2.0), 5.5, dark_col)
		draw_arc(top + Vector2(0.0, 3.0), 4.5, 0.0, TAU, 16, mid_col, 1.8, true)


func _draw_bell_clapper() -> void:
	const INK := Color("#16191d")
	const BRONZE_DARK := Color("#463925")
	const BRONZE := Color("#9e8250")
	const GOLD_RIM := Color("#f0d898")
	const PATINA := Color("#6ca38c")
	# Subtle top strike-readiness halo arc
	draw_arc(Vector2(0.0, -2.0), 22.0, -PI * 0.84, -PI * 0.16, 20, Color(0.96, 0.88, 0.64, 0.42), 2.0, true)
	# Fractured bell crown hood
	var hood := PackedVector2Array([
		Vector2(-15.0, -8.0), Vector2(-11.0, -19.0), Vector2(0.0, -22.0),
		Vector2(11.0, -19.0), Vector2(16.0, -6.0), Vector2(8.0, -3.0),
		Vector2(2.0, -9.0), Vector2(-5.0, -4.0)
	])
	draw_colored_polygon(hood, INK)
	var hood_inner := PackedVector2Array([
		Vector2(-12.0, -8.0), Vector2(-9.0, -17.0), Vector2(0.0, -19.5),
		Vector2(9.0, -17.0), Vector2(13.0, -7.0), Vector2(6.0, -5.0),
		Vector2(1.0, -10.0), Vector2(-5.0, -6.0)
	])
	draw_colored_polygon(hood_inner, BRONZE_DARK)
	draw_polyline(PackedVector2Array([Vector2(-10.0, -17.0), Vector2(0.0, -19.5), Vector2(9.0, -17.0)]), GOLD_RIM, 2.0, true)
	# Heavy clapper shaft & striking pear
	draw_line(Vector2(0.0, -10.0), Vector2(0.0, 14.0), INK, 8.0, true)
	draw_line(Vector2(0.0, -9.0), Vector2(0.0, 13.0), BRONZE, 4.2, true)
	draw_circle(Vector2(0.0, 13.0), 11.5, INK)
	draw_circle(Vector2(0.0, 13.0), 9.0, BRONZE)
	draw_circle(Vector2(-2.5, 10.5), 4.0, GOLD_RIM)
	draw_arc(Vector2(0.0, 13.0), 8.5, 0.4, 2.5, 12, BRONZE_DARK, 2.4, true)
	draw_circle(Vector2(4.0, -13.0), 2.2, PATINA)
	draw_line(Vector2(0.0, 22.0), Vector2(0.0, 27.0), INK, 4.0, true)


func _draw_valve_lantern() -> void:
	const INK := Color("#131d21")
	const COPPER := Color("#b56f45")
	const BRASS := Color("#e8b878")
	const TEAL_GLOW := Color("#88f0df")
	draw_arc(Vector2(0.0, -2.0), 22.0, -PI * 0.84, -PI * 0.16, 20, Color(0.62, 0.95, 0.88, 0.44), 2.0, true)
	# Top valve handwheel
	draw_line(Vector2(-15.0, -16.0), Vector2(15.0, -16.0), INK, 6.0, true)
	draw_line(Vector2(-13.0, -16.0), Vector2(13.0, -16.0), COPPER, 3.2, true)
	draw_line(Vector2(-13.0, -17.5), Vector2(13.0, -17.5), BRASS, 1.4, true)
	# Pressure cage body
	var body := PackedVector2Array([
		Vector2(-12.0, -12.0), Vector2(12.0, -12.0), Vector2(14.0, 4.0),
		Vector2(9.0, 18.0), Vector2(-9.0, 18.0), Vector2(-14.0, 4.0)
	])
	draw_colored_polygon(body, INK)
	draw_circle(Vector2(0.0, 3.0), 9.2, Color("#245e5b"))
	draw_circle(Vector2(0.0, 2.5), 6.2, TEAL_GLOW)
	draw_circle(Vector2(-2.0, 0.5), 2.6, Color("#ecfffa"))
	# Iron cage ribs
	draw_line(Vector2(-10.0, -11.0), Vector2(-8.0, 16.0), COPPER, 2.0, true)
	draw_line(Vector2(10.0, -11.0), Vector2(8.0, 16.0), COPPER, 2.0, true)
	draw_line(Vector2(-12.0, -11.0), Vector2(12.0, -11.0), BRASS, 2.0, true)
	draw_line(Vector2(-9.0, 17.0), Vector2(9.0, 17.0), COPPER, 2.4, true)
	draw_circle(Vector2(0.0, 22.0), 3.2, INK)


func _draw_archive_censer() -> void:
	const INK := Color("#191d28")
	const GILT := Color("#cfa962")
	const VELLUM := Color("#efe9da")
	const WAX := Color("#c8374d")
	draw_arc(Vector2(0.0, -2.0), 22.0, -PI * 0.84, -PI * 0.16, 20, Color(0.96, 0.92, 0.78, 0.45), 2.0, true)
	var frame := PackedVector2Array([
		Vector2(0.0, -22.0), Vector2(14.0, -8.0), Vector2(11.0, 13.0),
		Vector2(0.0, 20.0), Vector2(-11.0, 13.0), Vector2(-14.0, -8.0)
	])
	draw_colored_polygon(frame, INK)
	var pane := PackedVector2Array([
		Vector2(0.0, -17.0), Vector2(10.0, -6.0), Vector2(8.0, 10.0),
		Vector2(0.0, 15.0), Vector2(-8.0, 10.0), Vector2(-10.0, -6.0)
	])
	draw_colored_polygon(pane, VELLUM)
	draw_polyline( PackedVector2Array([Vector2(-11.0, -8.0), Vector2(0.0, -19.0), Vector2(11.0, -8.0)]), GILT, 2.4, true)
	draw_line(Vector2(0.0, -17.0), Vector2(0.0, 15.0), GILT, 2.0, true)
	draw_line(Vector2(-10.0, 2.0), Vector2(10.0, 2.0), GILT, 1.8, true)
	# Crimson wax seal & tassel
	draw_line(Vector2(0.0, 20.0), Vector2(0.0, 28.0), WAX, 2.6, true)
	draw_circle(Vector2(0.0, 21.0), 3.6, WAX)


func _draw_thorn_bud() -> void:
	const INK := Color("#172119")
	const SEPAL := Color("#355c3d")
	const PETAL_DEEP := Color("#b82946")
	const PETAL := Color("#e84867")
	const PETAL_RIM := Color("#ffd6df")
	# Crisp organic bounce-readiness arc
	draw_arc(Vector2(0.0, -1.0), 23.0, -PI * 0.85, -PI * 0.15, 20, Color(1.0, 0.72, 0.80, 0.48), 2.2, true)
	# Plump resilient Silksong pogo bud
	draw_circle(Vector2(0.0, 2.0), 16.5, INK)
	draw_circle(Vector2(0.0, 2.0), 14.0, PETAL_DEEP)
	draw_circle(Vector2(-2.0, -0.5), 10.5, PETAL)
	# Luminous upper cushion petal
	var crown := PackedVector2Array([
		Vector2(-10.0, -3.0), Vector2(-5.0, -12.0), Vector2(0.0, -14.0),
		Vector2(6.0, -11.0), Vector2(10.0, -3.0), Vector2(0.0, 2.0)
	])
	draw_colored_polygon(crown, PETAL)
	draw_polyline(PackedVector2Array([Vector2(-9.0, -4.0), Vector2(0.0, -13.0), Vector2(9.0, -4.0)]), PETAL_RIM, 2.4, true)
	# Green calyx sepals clasping top & base
	var top_calyx := PackedVector2Array([
		Vector2(-9.0, -14.0), Vector2(0.0, -21.0), Vector2(9.0, -14.0), Vector2(0.0, -10.0)
	])
	draw_colored_polygon(top_calyx, SEPAL)
	var bottom_thorn := PackedVector2Array([
		Vector2(-6.0, 14.0), Vector2(0.0, 24.0), Vector2(6.0, 14.0)
	])
	draw_colored_polygon(bottom_thorn, INK)
	draw_circle(Vector2(-4.0, -5.0), 2.4, PETAL_RIM)


func _draw_ember_brazier() -> void:
	const INK := Color("#12131a")
	const BASALT := Color("#313546")
	const RIM := Color("#6c738f")
	const EMBER := Color("#ff6b35")
	const CORE := Color("#ffd285")
	draw_arc(Vector2(0.0, -2.0), 22.0, -PI * 0.84, -PI * 0.16, 20, Color(1.0, 0.64, 0.36, 0.46), 2.0, true)
	# Spreader chains to rim
	draw_line(Vector2(0.0, -20.0), Vector2(-14.0, -4.0), BASALT, 2.2, true)
	draw_line(Vector2(0.0, -20.0), Vector2(14.0, -4.0), BASALT, 2.2, true)
	# Glowing coals heaped in bowl
	draw_circle(Vector2(0.0, -4.0), 10.5, EMBER)
	draw_circle(Vector2(0.0, -5.0), 6.5, CORE)
	# Faceted obsidian brazier bowl
	var bowl := PackedVector2Array([
		Vector2(-17.0, -4.0), Vector2(17.0, -4.0), Vector2(11.0, 12.0),
		Vector2(0.0, 24.0), Vector2(-11.0, 12.0)
	])
	draw_colored_polygon(bowl, INK)
	var facet := PackedVector2Array([
		Vector2(-14.0, -2.0), Vector2(14.0, -2.0), Vector2(9.0, 10.0),
		Vector2(0.0, 19.0), Vector2(-9.0, 10.0)
	])
	draw_colored_polygon(facet, BASALT)
	draw_line(Vector2(-16.0, -4.0), Vector2(16.0, -4.0), RIM, 2.4, true)


func _draw_crown_chime() -> void:
	const INK := Color("#151824")
	const BONE := Color("#e7ebf5")
	const SILVER := Color("#9aa8c7")
	const CRIMSON := Color("#e03b57")
	draw_arc(Vector2(0.0, -2.0), 22.0, -PI * 0.84, -PI * 0.16, 20, Color(0.90, 0.94, 1.0, 0.48), 2.0, true)
	# Pale bone crown arch
	var arch := PackedVector2Array([
		Vector2(-16.0, -6.0), Vector2(-12.0, -18.0), Vector2(-5.0, -13.0),
		Vector2(0.0, -22.0), Vector2(5.0, -13.0), Vector2(12.0, -18.0),
		Vector2(16.0, -6.0)
	])
	draw_colored_polygon(arch, INK)
	var arch_inner := PackedVector2Array([
		Vector2(-13.0, -7.0), Vector2(-10.0, -15.0), Vector2(-4.0, -11.0),
		Vector2(0.0, -19.0), Vector2(4.0, -11.0), Vector2(10.0, -15.0),
		Vector2(13.0, -7.0)
	])
	draw_colored_polygon(arch_inner, BONE)
	# Three suspended bone-silver chime tines
	for x_off in [-8.0, 0.0, 8.0]:
		var len_y := 22.0 if is_zero_approx(x_off) else 15.0
		draw_line(Vector2(x_off, -5.0), Vector2(x_off, len_y), INK, 5.2, true)
		draw_line(Vector2(x_off, -5.0), Vector2(x_off, len_y - 1.0), BONE if is_zero_approx(x_off) else SILVER, 2.6, true)
	draw_circle(Vector2(0.0, -6.0), 4.0, CRIMSON)


func _draw_strike_resonance(center: Vector2) -> void:
	var progress := 1.0 - clampf(ring_timer / RING_DURATION, 0.0, 1.0)
	var alpha := (1.0 - progress) * 0.82
	var accent := Color("#ffd9e2") if kind == "thorn_bud" else (Color("#9ef7e8") if kind == "valve_lantern" else Color("#fff0c2"))
	var radius := lerpf(12.0, 38.0, 1.0 - pow(1.0 - progress, 2.0))
	draw_arc(center, radius, 0.0, TAU, 24, Color(accent.r, accent.g, accent.b, alpha), lerpf(3.0, 0.8, progress), true)
	for i in 6:
		var angle := -PI * 0.5 + (float(i) - 2.5) * 0.48 + strike_dir_x * 0.18
		var dir := Vector2.from_angle(angle)
		var r0 := lerpf(8.0, 26.0, progress)
		var r1 := r0 + lerpf(9.0, 2.5, progress)
		draw_line(center + dir * r0, center + dir * r1, Color(accent.r, accent.g, accent.b, alpha * 0.9), 2.0, true)
