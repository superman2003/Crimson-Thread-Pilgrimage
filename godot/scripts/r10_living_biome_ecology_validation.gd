extends SceneTree
## Validation suite for WP-R10-4 (Living Biome Micro-Critters, Reactive Hanging Props & Blade-Wind Water Splash Dynamics):
##   1. All 6 biome themes mount WorldAmbientCritters & WorldKineticProps via level_scenery.gd
##      with 6 distinct biome species & 6 distinct hanging prop styles, zero collision descendants,
##      zero particle nodes, zero Polygon2D nodes, and strict +-240px viewport frustum culling.
##   2. Soft walking keeps perched critters idling; fast sprinting/dashing (<=165px) or slashing/casting
##      (<=195px) startles critters along cubic Bezier upward flight (0.85..1.35s) and critters stay
##      fled until the player retreats > 680px; directional dash/sprint/jump/slash through 96px wake
##      imparts 2nd-order damped pendulum angular velocity to WorldKineticProps.
##   3. PlanarWaterReflections carves directional blade-wind water wakes (twin ripples + 5..8 droplets)
##      on melee swings/skills and erupts symmetric V-crown splash plumes + dual shock-ripples on
##      heavy landings (prev_vy >= 480) and 43-degree dive-slashes across Ch01, Ch02, and Ch05 water
##      rooms, clearing spray & ripples immediately when DECORATIVE_MOTION.enabled == false and
##      freezing cleanly under ui_input_locked / overlays / death.

const LEVEL_HOST := preload("res://scripts/level_host.gd")
const CRITTERS := preload("res://scripts/world_ambient_critters.gd")
const KINETIC_PROPS := preload("res://scripts/world_kinetic_props.gd")
const PLANAR_WATER := preload("res://scripts/planar_water_reflections.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const VISUAL_POLICY := preload("res://scripts/combat_visual_policy.gd")
const AUDIO_RETIRE := preload("res://scripts/audio_retirement.gd")
const AUDIO_DIRECTOR := preload("res://scripts/audio_director.gd")
const PLAYER_TRAVERSAL := preload("res://scripts/player_traversal.gd")

const CHAPTER_CONFIGS := [
	"res://data/demo_ch01_moss_bell_court.json",
	"res://data/demo_ch02_rain_foundry_canal.json",
	"res://data/demo_ch03_saltwhite_archive.json",
	"res://data/demo_ch04_broken_string_greenhouse.json",
	"res://data/demo_ch05_obsidian_pilgrim_road.json",
	"res://data/demo_ch06_silent_crown_core.json",
]

var checks: int = 0
var failures: Array[String] = []


class SimPlayer extends Node2D:
	var hp: int = 5
	var ui_input_locked: bool = false
	var velocity: Vector2 = Vector2.ZERO
	var dash_timer: float = 0.0
	var hold_sprinting: bool = false
	var swift_stepping: bool = false
	var attack_timer: float = 0.0
	var current_attack: StringName = &"attack_1"
	var current_attack_direction: Vector2 = Vector2.RIGHT
	var active_skill: Dictionary = {}
	var traversal_downstrike_active: bool = false
	var facing: int = 1
	var grounded: bool = true
	var jumped_this_frame: bool = false

	func is_on_floor() -> bool:
		return grounded


class SimHost extends Node2D:
	var world_loading: bool = false
	var chapter_transitioning: bool = false
	var active_overlay: String = ""
	var player: SimPlayer = SimPlayer.new()

	func _ready() -> void:
		add_child(player)


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		push_error("R10_LIVING_BIOME_ECOLOGY_FAIL: " + label)


func _frames(count: int = 2) -> void:
	for _i in count:
		await physics_frame
		await process_frame


func _has_collision_descendant(node: Node) -> bool:
	if node is CollisionObject2D or node is CollisionShape2D or node is CollisionPolygon2D:
		return true
	for child in node.get_children():
		if _has_collision_descendant(child):
			return true
	return false


func _has_particle_or_polygon_descendant(node: Node) -> bool:
	if node is GPUParticles2D or node is CPUParticles2D or node is Polygon2D:
		return true
	for child in node.get_children():
		if _has_particle_or_polygon_descendant(child):
			return true
	return false


func _is_clean_decorative_node(node: Node) -> bool:
	if node == null or not is_instance_valid(node):
		return false
	for grp in ["hazard", "pogo_surface", "enemy", "enemy_dying", "trap", VISUAL_POLICY.SECONDARY_GROUP]:
		if node.is_in_group(grp):
			return false
	return not _has_collision_descendant(node) and not _has_particle_or_polygon_descendant(node)


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	root.size = Vector2i(1280, 720)
	MOTION.enabled = true

	_validate_theme_aliases()
	await _validate_critter_and_pendulum_mechanics()
	await _validate_six_chapter_scenery_and_water_rooms()

	MOTION.enabled = true
	root.canvas_transform = Transform2D.IDENTITY
	await _frames(3)
	AUDIO_DIRECTOR._stream_cache.clear()
	AUDIO_DIRECTOR._npc_voice_cache.clear()
	await AUDIO_RETIRE.drain(self)

	if not failures.is_empty():
		print("R10_LIVING_BIOME_ECOLOGY_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures.size()])
		quit(1)
		return
	print("R10_LIVING_BIOME_ECOLOGY_VALIDATION_PASS checks=%d failures=0" % checks)
	quit(0)


func _validate_theme_aliases() -> void:
	_check(CRITTERS.normalize_theme("moss_cavern") == "moss_cavern" and CRITTERS.normalize_theme("ch01") == "moss_cavern",
		"critters normalize Ch1 moss_cavern theme aliases")
	_check(CRITTERS.normalize_theme("rain_foundry") == "rain_foundry" and CRITTERS.normalize_theme("ch02") == "rain_foundry",
		"critters normalize Ch2 rain_foundry theme aliases")
	_check(CRITTERS.normalize_theme("saltwhite_archive") == "salt_archive" and CRITTERS.normalize_theme("salt_archive") == "salt_archive",
		"critters normalize Ch3 saltwhite_archive / salt_archive theme aliases")
	_check(CRITTERS.normalize_theme("greenhouse") == "string_greenhouse" and CRITTERS.normalize_theme("string_greenhouse") == "string_greenhouse",
		"critters normalize Ch4 greenhouse / string_greenhouse theme aliases")
	_check(CRITTERS.normalize_theme("obsidian_road") == "obsidian_pilgrim" and CRITTERS.normalize_theme("obsidian_pilgrim") == "obsidian_pilgrim",
		"critters normalize Ch5 obsidian_road / obsidian_pilgrim theme aliases")
	_check(CRITTERS.normalize_theme("silent_crown") == "silent_crown" and CRITTERS.normalize_theme("ch06") == "silent_crown",
		"critters normalize Ch6 silent_crown theme aliases")
	_check(KINETIC_PROPS.normalize_theme("saltwhite_archive") == "salt_archive"
		and KINETIC_PROPS.normalize_theme("greenhouse") == "string_greenhouse"
		and KINETIC_PROPS.normalize_theme("obsidian_road") == "obsidian_pilgrim",
		"kinetic props normalize all biome theme aliases identically")


func _validate_critter_and_pendulum_mechanics() -> void:
	var host := SimHost.new()
	root.add_child(host)
	var region := Node2D.new()
	region.name = "Region"
	region.set_meta(LEVEL_HOST.META, host)
	host.add_child(region)

	var fixture_cfg := {
		"id": "r10_ecology_fixture",
		"save_points": [{"id": "shrine_0", "position": [360.0, 420.0]}],
		"platforms": [
			{"id": "sanctuary_floor", "rect": [120.0, 420.0, 980.0, 36.0], "material": "moss_stone", "collision_role": "floor"},
			{"id": "sanctuary_eave_a", "rect": [140.0, 220.0, 420.0, 28.0], "material": "moss_stone", "collision_role": "ceiling"},
			{"id": "sanctuary_eave_b", "rect": [600.0, 220.0, 440.0, 28.0], "material": "moss_stone", "collision_role": "ceiling"},
			{"id": "boss_floor", "rect": [3200.0, 420.0, 800.0, 36.0], "material": "moss_stone", "collision_role": "floor"},
		],
		"boss": {
			"platform_id": "boss_floor",
			"position": [3600.0, 420.0],
			"arena_min_x": 3200.0,
			"arena_max_x": 4000.0,
		},
	}

	var critters := CRITTERS.attach(region, fixture_cfg, "moss_cavern")
	var props := KINETIC_PROPS.attach(region, fixture_cfg, "moss_cavern")
	critters.set_process(false)
	props.set_process(false)
	await _frames(1)

	_check(critters != null and critters.critter_count >= 10 and critters.critter_count <= 18,
		"fixture deterministically spawns 10..18 critters (%d)" % (critters.critter_count if critters != null else -1))
	_check(props != null and props.prop_count >= 6,
		"fixture deterministically mounts ceiling/eave hanging props (%d)" % (props.prop_count if props != null else -1))
	_check(_is_clean_decorative_node(critters) and critters.get_child_count() == 0,
		"WorldAmbientCritters has zero child nodes, zero colliders, zero particles, zero Polygon2D")
	_check(_is_clean_decorative_node(props) and props.get_child_count() == 0 and props.z_index < 0,
		"WorldKineticProps has zero child nodes, zero colliders, zero particles, and background/midground z_index")

	# Verify boss platform exclusion.
	var any_in_boss := false
	for ci in critters.critter_count:
		if critters.critter_perch_position(ci).x >= 3120.0:
			any_in_boss = true
	_check(not any_in_boss, "WorldAmbientCritters avoids boss arena platforms")

	# 1. Viewport culling check (+-240px margin -> 0 drawn items when camera is far offscreen).
	critters.refresh_view(Rect2(-90000.0, -90000.0, 1280.0, 720.0))
	props.refresh_view(Rect2(-90000.0, -90000.0, 1280.0, 720.0))
	await _frames(1)
	if DisplayServer.get_name() != "headless":
		RenderingServer.force_draw(false)
	_check(critters.visible_critter_count() == 0 and critters.last_drawn_count == 0,
		"WorldAmbientCritters culls 100% of critters and draws 0 items when camera is far offscreen")
	_check(props.visible_prop_count() == 0 and props.last_drawn_count == 0,
		"WorldKineticProps culls 100% of hanging props and draws 0 items when camera is far offscreen")

	critters.refresh_view(Rect2(0.0, 0.0, 1280.0, 720.0))
	props.refresh_view(Rect2(0.0, 0.0, 1280.0, 720.0))
	await _frames(1)
	if DisplayServer.get_name() != "headless":
		RenderingServer.force_draw(false)
	_check(critters.visible_critter_count() == critters.critter_count,
		"WorldAmbientCritters populates visible critters inside camera frustum")
	_check(props.visible_prop_count() == props.prop_count,
		"WorldKineticProps populates visible hanging props inside camera frustum")
	if DisplayServer.get_name() != "headless":
		_check(critters.last_drawn_count == critters.critter_count and props.last_drawn_count == props.prop_count,
			"OpenGL3 renderer draws all visible critters and hanging props on screen")

	# 2. Soft walking at distance keeps critters peacefully perched.
	var p0: Vector2 = critters.critter_perch_position(0)
	host.player.global_position = p0 + Vector2(-120.0, 0.0)
	host.player.velocity = Vector2(90.0, 0.0)
	host.player.hold_sprinting = false
	host.player.dash_timer = 0.0
	host.player.attack_timer = 0.0
	for _tick in 4:
		critters._process(0.04)
	_check(critters.should_step(host, 0.04) and critters.elapsed > 0.0,
		"WorldAmbientCritters advances decorative clock when visible and unpaused")
	_check(critters.critter_state(0) == CRITTERS.STATE_PERCHED and critters.flying_count() == 0 and critters.perched_count() == critters.critter_count,
		"walking softly at distance (vx=90 <= 150) keeps perched critters peacefully idling")

	# 3. Fast sprinting within <= 165px startles nearby critters into upward Bezier flight!
	host.player.global_position = p0 + Vector2(-140.0, 0.0)
	host.player.velocity = Vector2(285.0, 0.0)
	host.player.hold_sprinting = true
	critters._process(0.04)
	_check(critters.critter_state(0) == CRITTERS.STATE_FLYING and critters.startle_event_count >= 1,
		"sprinting within <= 165px startles perched critters into upward flight")
	for _tick in 8:
		critters._process(0.04)
	var mid_flight_pos: Vector2 = critters.critter_current_position(0)
	_check(mid_flight_pos.y < p0.y - 18.0 and mid_flight_pos.x > p0.x + 8.0,
		"startled critter ascends away from player along cubic Bezier arc (perch=%s flight=%s)" % [str(p0), str(mid_flight_pos)])

	# Advance past 1.35s flight duration -> critter fades out into STATE_AWAY.
	host.player.velocity = Vector2.ZERO
	host.player.hold_sprinting = false
	for _tick in 32:
		critters._process(0.04)
	_check(critters.critter_state(0) == CRITTERS.STATE_AWAY and critters.away_count() >= 1,
		"fleeing critter fades out cleanly into canopy STATE_AWAY after 0.85..1.35s")

	# 4. Slash / skill within <= 195px startles a remaining perched critter even at zero player velocity.
	var unstartled_idx := -1
	for ci in critters.critter_count:
		if critters.critter_state(ci) == CRITTERS.STATE_PERCHED:
			unstartled_idx = ci
			break
	_check(unstartled_idx >= 0, "distant perched critters outside rush radius remained unstartled")
	if unstartled_idx >= 0:
		var perch_u: Vector2 = critters.critter_perch_position(unstartled_idx)
		host.player.global_position = perch_u + Vector2(-178.0, 0.0)
		host.player.velocity = Vector2.ZERO
		host.player.attack_timer = 0.24
		critters._process(0.04)
		_check(critters.critter_state(unstartled_idx) == CRITTERS.STATE_FLYING,
			"melee slash within <= 195px startles nearby perched critter")
		host.player.attack_timer = 0.0

	# 5. Critter stays fled at 520px (<= 680px), and quietly returns ONLY after player retreats > 680px!
	host.player.global_position = p0 + Vector2(520.0, 0.0)
	critters._process(0.04)
	_check(critters.critter_state(0) == CRITTERS.STATE_AWAY,
		"fled critter stays hidden while player remains within <= 680px (520px)")
	host.player.global_position = p0 + Vector2(740.0, 0.0)
	critters._process(0.04)
	_check(critters.critter_state(0) == CRITTERS.STATE_PERCHED and critters.return_event_count >= 1
		and critters.critter_perch_position(0).is_equal_approx(p0),
		"fled critter quietly returns to exact stone perch after player retreats > 680px (740px)")

	# 6. WorldKineticProps directional 96px wake impulses (dash, sprint, slash, jump).
	var anchor0: Vector2 = props.prop_anchor(0)
	var len0: float = props.prop_length(0)
	_check(len0 >= 30.0 and props.should_step(host, 0.04), "WorldKineticProps configures valid pendulum length and active clock")

	# Rightward dash (+X) under prop 0 -> positive angular velocity & swing angle.
	host.player.global_position = Vector2(anchor0.x - 18.0, anchor0.y + len0 + 36.0)
	host.player.facing = 1
	host.player.velocity = Vector2(760.0, 0.0)
	host.player.dash_timer = 0.14
	props._process(0.04)
	props._process(0.04)
	_check(props.prop_angular_velocity(0) > 0.25 and props.prop_angle(0) > 0.015,
		"rightward dash within 96px wake imparts +X angular velocity (omega=%.3f angle=%.3f)" % [props.prop_angular_velocity(0), props.prop_angle(0)])
	host.player.dash_timer = 0.0
	host.player.velocity = Vector2.ZERO

	# Leftward slash (-X) under last prop -> negative angular velocity & swing angle.
	var last_p: int = int(props.prop_count) - 1
	var anchor_last: Vector2 = props.prop_anchor(last_p)
	var len_last: float = props.prop_length(last_p)
	host.player.global_position = Vector2(anchor_last.x + 16.0, anchor_last.y + len_last + 36.0)
	host.player.facing = -1
	host.player.current_attack_direction = Vector2.LEFT
	host.player.attack_timer = 0.24
	props._process(0.04)
	props._process(0.04)
	_check(props.prop_angular_velocity(last_p) < -0.25 and props.prop_angle(last_p) < -0.015,
		"leftward slash within 96px wake imparts -X angular velocity (omega=%.3f angle=%.3f)" % [props.prop_angular_velocity(last_p), props.prop_angle(last_p)])
	host.player.attack_timer = 0.0

	# Direct wake helper & jump wake verification.
	var mid_idx: int = int(props.prop_count) / 2
	var mid_anchor: Vector2 = props.prop_anchor(mid_idx)
	var hit_props: int = props.apply_wake_impulse(mid_anchor + Vector2(-10.0, 24.0), Vector2(0.0, -560.0), 96.0, false)
	_check(hit_props >= 1 and props.max_abs_omega() > 0.25,
		"upward jump wake within 96px parts hanging prop outward")

	# 7. DECORATIVE_MOTION freeze (overlay, world_loading, chapter_transitioning, ui_input_locked, hp<=0) & reduced-motion zero pose.
	var c_el: float = float(critters.elapsed)
	var p_el: float = float(props.elapsed)
	var p_ang: float = props.prop_angle(0)
	host.active_overlay = "map"
	critters._process(0.08)
	props._process(0.08)
	_check(is_equal_approx(critters.elapsed, c_el) and is_equal_approx(props.elapsed, p_el) and is_equal_approx(props.prop_angle(0), p_ang),
		"map overlay freezes WorldAmbientCritters and WorldKineticProps")

	host.active_overlay = ""
	host.world_loading = true
	critters._process(0.08)
	props._process(0.08)
	_check(is_equal_approx(critters.elapsed, c_el) and is_equal_approx(props.elapsed, p_el),
		"world_loading freezes WorldAmbientCritters and WorldKineticProps")

	host.world_loading = false
	host.chapter_transitioning = true
	critters._process(0.08)
	props._process(0.08)
	_check(is_equal_approx(critters.elapsed, c_el) and is_equal_approx(props.elapsed, p_el),
		"chapter_transitioning freezes WorldAmbientCritters and WorldKineticProps")

	host.chapter_transitioning = false
	host.player.ui_input_locked = true
	critters._process(0.08)
	props._process(0.08)
	_check(is_equal_approx(critters.elapsed, c_el) and is_equal_approx(props.elapsed, p_el),
		"player.ui_input_locked freezes WorldAmbientCritters and WorldKineticProps")

	host.player.ui_input_locked = false
	host.player.hp = 0
	critters._process(0.08)
	props._process(0.08)
	_check(is_equal_approx(critters.elapsed, c_el) and is_equal_approx(props.elapsed, p_el),
		"player death (hp<=0) freezes WorldAmbientCritters and WorldKineticProps")

	host.player.hp = 5
	MOTION.enabled = false
	critters._process(0.08)
	props._process(0.08)
	_check(is_equal_approx(critters.elapsed, c_el) and is_equal_approx(critters.max_residual_motion(), 0.0),
		"DECORATIVE_MOTION.enabled=false freezes critter clock and settles residual motion to 0.0")
	_check(is_equal_approx(props.elapsed, p_el) and is_equal_approx(props.max_abs_angle(), 0.0) and is_equal_approx(props.max_abs_omega(), 0.0),
		"DECORATIVE_MOTION.enabled=false settles hanging pendulums to exact angle=0.0 rest")
	_check(not critters.startle_critter(0, p0.x - 20.0) and props.apply_wake_impulse(anchor0, Vector2(600.0, 0.0), 96.0, true) == 0,
		"DECORATIVE_MOTION.enabled=false suppresses critter startles and pendulum impulses")

	MOTION.enabled = true
	host.free()
	await _frames(2)


func _validate_six_chapter_scenery_and_water_rooms() -> void:
	var seen_species: Dictionary = {}
	var seen_prop_kinds: Dictionary = {}
	var water_chapters_verified: int = 0

	for cfg_path in CHAPTER_CONFIGS:
		var scene: Node = load("res://scenes/Main.tscn").instantiate()
		scene.set("config_path", cfg_path)
		root.add_child(scene)
		await preload("res://scripts/world_ready_validation_helper.gd").wait_for(scene)
		scene.player.set_physics_process(false)
		for enemy in get_nodes_in_group("enemy"):
			enemy.set_physics_process(false)
		await _frames(2)

		var cid := String(scene.config.get("id", ""))
		var region_host := LEVEL_HOST.region_parent(scene)
		var critters := region_host.get_node_or_null(CRITTERS.NODE_NAME) as Node2D
		var props := region_host.get_node_or_null(KINETIC_PROPS.NODE_NAME) as Node2D

		_check(critters != null and critters.critter_count >= 10 and critters.critter_count <= 18,
			"%s mounts WorldAmbientCritters with 10..18 critters (got %d)" % [cid, critters.critter_count if critters != null else -1])
		_check(props != null and props.prop_count >= 8,
			"%s mounts WorldKineticProps under ceiling/eave undersides (got %d)" % [cid, props.prop_count if props != null else -1])
		if critters != null:
			seen_species[String(critters.species_name)] = true
			_check(_is_clean_decorative_node(critters) and critters.get_child_count() == 0,
				"%s WorldAmbientCritters has zero collision/particle/Polygon2D nodes" % cid)
			# Offscreen camera culling check on real chapter region.
			var camera: Camera2D = scene.player.get_node("Camera2D")
			var orig_pos: Vector2 = scene.player.global_position
			scene.player.camera_focus.locks.clear()
			camera.limit_left = -200000
			camera.limit_right = 200000
			camera.limit_top = -200000
			camera.limit_bottom = 200000
			scene.player.global_position = Vector2(-95000.0, -95000.0)
			camera.position = Vector2(0.0, -55.0)
			camera.reset_smoothing()
			await _frames(2)
			camera.force_update_scroll()
			if DisplayServer.get_name() != "headless":
				RenderingServer.force_draw(false)
			critters.refresh_view()
			props.refresh_view()
			await _frames(1)
			if DisplayServer.get_name() != "headless":
				RenderingServer.force_draw(false)
			_check(critters.visible_critter_count() == 0 and critters.last_drawn_count == 0,
				"%s offscreen camera culls WorldAmbientCritters to 0 visible & 0 drawn" % cid)
			_check(props != null and props.visible_prop_count() == 0 and props.last_drawn_count == 0,
				"%s offscreen camera culls WorldKineticProps to 0 visible & 0 drawn" % cid)
			# Move camera onto first critter to confirm on-screen visibility & drawing.
			scene.player.global_position = critters.critter_perch_position(0)
			scene.player.camera_focus.locks.clear()
			camera.limit_left = -200000
			camera.limit_right = 200000
			camera.limit_top = -200000
			camera.limit_bottom = 200000
			camera.position = Vector2(0.0, -55.0)
			camera.reset_smoothing()
			await _frames(2)
			camera.force_update_scroll()
			if DisplayServer.get_name() != "headless":
				RenderingServer.force_draw(false)
			critters.refresh_view()
			await _frames(1)
			if DisplayServer.get_name() != "headless":
				RenderingServer.force_draw(false)
			_check(critters.visible_critter_count() >= 1,
				"%s camera focused on perch marks nearby critters visible" % cid)
			if DisplayServer.get_name() != "headless":
				_check(critters.last_drawn_count >= 1,
					"%s OpenGL3 renders visible biome critters (%s)" % [cid, critters.species_name])
			scene.player.global_position = orig_pos
			PLAYER_TRAVERSAL.update_camera(scene.player, 0.0)
			camera.reset_smoothing()
			await _frames(2)
			camera.force_update_scroll()
		if props != null:
			seen_prop_kinds[String(props.prop_kind_name)] = true
			_check(_is_clean_decorative_node(props) and props.get_child_count() == 0,
				"%s WorldKineticProps has zero collision/particle/Polygon2D nodes" % cid)

		# 3. PlanarWaterReflections blade-wind wakes & V-crown landing/dive plumes in Ch01, Ch02, Ch05!
		if cid in ["demo_ch01_moss_bell_court", "demo_ch02_rain_foundry_canal", "demo_ch05_obsidian_pilgrim_road"]:
			var water := LEVEL_HOST.find(scene, PLANAR_WATER.NODE_NAME) as Node2D
			_check(water != null and water.get_pool_count() >= 4,
				"%s mounts PlanarWaterReflections across shallow basins" % cid)
			if water != null:
				await _verify_water_blade_wake_and_plumes(scene, water, cid)
				water_chapters_verified += 1

		AUDIO_RETIRE.retire_tree(scene)
		scene.queue_free()
		await _frames(4)
		AUDIO_DIRECTOR._stream_cache.clear()
		AUDIO_DIRECTOR._npc_voice_cache.clear()
		await AUDIO_RETIRE.drain(self)

	_check(seen_species.size() == 6,
		"all 6 chapters mount 6 distinct biome micro-critter species (%s)" % str(seen_species.keys()))
	_check(seen_prop_kinds.size() == 6,
		"all 6 chapters mount 6 distinct biome hanging kinetic prop motifs (%s)" % str(seen_prop_kinds.keys()))
	_check(water_chapters_verified == 3,
		"verified PlanarWaterReflections blade-wind wakes and V-crown plumes in Ch01, Ch02, and Ch05")


func _verify_water_blade_wake_and_plumes(scene: Node, water: Node2D, cid: String) -> void:
	water.set_process(false)
	var player: CharacterBody2D = scene.player
	var camera: Camera2D = player.get_node("Camera2D")
	var pool_ids: Array[String] = water.get_pool_ids()
	var pool: Node2D = water.find_pool(pool_ids[0])
	_check(pool != null, "%s exposes valid primary water basin (%s)" % [cid, pool_ids[0]])
	if pool == null:
		return

	var pool_center_x: float = pool.pool_rect.get_center().x
	var surf_y: float = pool.surface_y
	var stand_pos := Vector2(pool_center_x, surf_y)

	player.global_position = stand_pos
	player.velocity = Vector2.ZERO
	player.attack_timer = 0.0
	player.ui_input_locked = false
	camera.reset_smoothing()
	await _frames(2)

	water.clear_ripples()
	water.clear_droplets()
	water._process(1.0 / 30.0)

	# A) Rightward melee swing -> directional +X blade-wind water wake (twin ripples + 5..8 droplets).
	var wakes_before: int = water.blade_wake_count
	player.facing = 1
	player.current_attack = &"attack_1"
	player.current_attack_direction = Vector2.RIGHT
	player.attack_timer = 0.24
	water._process(1.0 / 30.0)
	var drop_n_right: int = water.active_droplet_count()
	var mean_vx_right: float = water.mean_active_droplet_vx()
	_check(water.blade_wake_count == wakes_before + 1 and water.active_ripple_count() >= 2
		and drop_n_right >= 5 and drop_n_right <= 8 and mean_vx_right > 100.0,
		"%s rightward melee swing carves +X blade-wind wake (drops=%d mean_vx=%.1f)" % [cid, drop_n_right, mean_vx_right])

	# Reset swing and test leftward melee swing -> directional -X blade-wind water wake.
	player.attack_timer = 0.0
	water._process(1.0 / 30.0)
	water.clear_ripples()
	water.clear_droplets()
	player.facing = -1
	player.current_attack_direction = Vector2.LEFT
	player.attack_timer = 0.24
	water._process(1.0 / 30.0)
	var drop_n_left: int = water.active_droplet_count()
	var mean_vx_left: float = water.mean_active_droplet_vx()
	_check(drop_n_left >= 5 and drop_n_left <= 8 and mean_vx_left < -100.0,
		"%s leftward melee swing carves -X blade-wind wake (drops=%d mean_vx=%.1f)" % [cid, drop_n_left, mean_vx_left])
	player.attack_timer = 0.0
	water._process(1.0 / 30.0)

	# B) Heavy landing (impact_vy >= 480) -> symmetric V-Crown Splash Plume + dual shock-ripples.
	water.clear_ripples()
	water.clear_droplets()
	var plumes_before: int = water.plume_splash_count
	var spawned_plume: int = water.spawn_plume_splash(stand_pos, 560.0, "heavy_land")
	var vx_bounds: Vector2 = water.active_droplet_vx_bounds()
	_check(spawned_plume == 8 and water.plume_splash_count == plumes_before + 1
		and water.active_crown_count() >= 1 and water.active_ripple_count() >= 2
		and vx_bounds.x < -55.0 and vx_bounds.y > 55.0 and absf(water.mean_active_droplet_vx()) < 10.0,
		"%s heavy landing (vy=560) erupts symmetric V-crown plume & dual shock-ripples (bounds=%s)" % [cid, str(vx_bounds)])

	# C) 43-degree diagonal dive-slash entering shallow water -> dive_plume V-Crown eruption.
	water.clear_ripples()
	water.clear_droplets()
	var dive_before: int = water.plume_splash_count
	player.global_position = stand_pos + Vector2(-24.0, -56.0)
	player.velocity = Vector2(387.0, 361.0)
	player.set_meta(&"_crest_move_id", &"crimson_dive")
	player.current_attack_direction = Vector2(0.731, 0.682)
	player.attack_timer = 0.0
	water._process(1.0 / 30.0)
	player.attack_timer = 0.28
	water._process(1.0 / 30.0)
	player.global_position = stand_pos
	water._process(1.0 / 30.0)
	_check(water.plume_splash_count > dive_before and water.last_splash_event == "dive_plume" and water.active_crown_count() >= 1,
		"%s 43-degree diagonal dive-slash into shallow water erupts V-crown dive_plume" % cid)
	player.remove_meta(&"_crest_move_id")
	player.attack_timer = 0.0
	player.velocity = Vector2.ZERO

	if DisplayServer.get_name() != "headless":
		camera.force_update_scroll()
		RenderingServer.force_draw(false)
		await process_frame

	# D) Freeze governance under ui_input_locked and active_overlay.
	var frozen_time: float = water.elapsed
	var frozen_drops: int = water.active_droplet_count()
	var frozen_crowns: int = water.active_crown_count()
	player.ui_input_locked = true
	water._process(0.08)
	_check(is_equal_approx(water.elapsed, frozen_time)
		and water.active_droplet_count() == frozen_drops
		and water.active_crown_count() == frozen_crowns,
		"%s player.ui_input_locked freezes PlanarWaterReflections droplets, crowns, and clock" % cid)
	player.ui_input_locked = false

	scene.set("active_overlay", "map")
	water._process(0.08)
	_check(is_equal_approx(water.elapsed, frozen_time)
		and water.active_droplet_count() == frozen_drops,
		"%s active_overlay freezes PlanarWaterReflections droplets and clock" % cid)
	scene.set("active_overlay", "")

	# E) Toggling DECORATIVE_MOTION.enabled = false clears droplets, crowns, and ripples immediately while preserving reflection.
	MOTION.enabled = false
	water._process(1.0 / 30.0)
	var rip_u0: Vector4 = pool.sheet_material.get_shader_parameter("ripple_0")
	var refl_snap: Dictionary = water.get_player_reflection_snapshot()
	_check(water.active_droplet_count() == 0 and water.active_crown_count() == 0
		and water.active_ripple_count() == 0 and is_zero_approx(rip_u0.z),
		"%s DECORATIVE_MOTION.enabled=false immediately clears droplet spray, crowns, and ripple uniforms" % cid)
	_check(water.spawn_blade_slash_wake(stand_pos, Vector2.RIGHT, 1.0) == 0
		and water.spawn_plume_splash(stand_pos, 560.0, "heavy_land") == 0,
		"%s DECORATIVE_MOTION.enabled=false rejects new blade wakes and plume splashes" % cid)
	_check(bool(refl_snap.get("active", false)),
		"%s DECORATIVE_MOTION.enabled=false preserves static protagonist reflection on still water" % cid)
	MOTION.enabled = true
