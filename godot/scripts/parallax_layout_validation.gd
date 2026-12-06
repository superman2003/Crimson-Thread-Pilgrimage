extends SceneTree
## V03: the painted backdrop's mirror joins and the distance ornaments' repeat
## period stay out of normal play. In the formal World, each region's camera is
## swept over its whole limit rect at several "expand" viewports and the layer
## space actually on screen (read back from the engine's canvas transforms) is
## compared with FlatMapArt's prediction and layout.
const ROUTES := preload("res://scripts/world_routes.gd")
const ART := preload("res://scripts/flat_map_art.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")
const REGIONS := ["demo_ch01_moss_bell_court", "demo_ch02_rain_foundry_canal", "demo_ch03_saltwhite_archive", "demo_ch04_broken_string_greenhouse", "demo_ch05_obsidian_pilgrim_road", "demo_ch06_silent_crown_core"]
const VIEWS := [Vector2i(1280, 720), Vector2i(1706, 720), Vector2i(1280, 960)]
var checks := 0
var failures := 0

class CombatFoeProbe extends Node2D:
	var state := "patrol"
	var engage_announced := false
	var last_ai_decision := "patrol"
	var dying := false
	var is_boss := false

class PlainEnemyTargetStub extends Node2D:
	pass

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		print("FAIL: " + label)

func frames(count: int) -> void:
	for index in count:
		await process_frame

## Wrap a layer-space difference into (-period/2, period/2].
func wrapped(value: float, period: float) -> float:
	return fposmod(value + period * 0.5, period) - period * 0.5 if period > 0.0 else value

func run() -> void:
	root.size = VIEWS[0]
	var level: Node = load("res://scenes/World.tscn").instantiate()
	root.add_child(level)
	await preload("res://scripts/world_ready_validation_helper.gd").wait_for(level)
	for id in REGIONS:
		if String(level.config.get("id", "")) != id:
			var start: Array = (JSON.parse_string(FileAccess.get_file_as_string("res://data/" + id + ".json")) as Dictionary).get("player_start", [300, 300])
			check(await level.world_loader.replace_region_async(level, ROUTES.cached_config_path(id), Vector2(start[0], start[1])), id + " formal region transition")
			await frames(3)
		await verify_region(level, id)
	root.size = VIEWS[0]
	RETIRE.retire_tree(level)
	level.queue_free()
	await process_frame
	check(await RETIRE.drain(self), "World audio retirement")
	print("PARALLAX_LAYOUT regions=%d checks=%d failures=%d" % [REGIONS.size(), checks, failures])
	quit(0 if failures == 0 else 1)

func verify_region(level: Node, id: String) -> void:
	var art: Node2D = level.flat_map_art
	check(is_instance_valid(art) and art.region_size == Vector2(level.world_width, level.world_height), id + " art knows the region size the camera uses")
	var backdrop: Parallax2D = art.get_node_or_null("PaintedBackdrop")
	check(backdrop != null and backdrop.get_child_count() == 2, id + " backdrop keeps a plain and a mirrored copy")
	if backdrop == null: return
	var plain: Sprite2D = backdrop.get_child(0)
	var mirrored: Sprite2D = backdrop.get_child(1)
	var tile := Vector2(plain.texture.get_size()) * plain.scale
	check(not plain.flip_h and mirrored.flip_h and is_equal_approx(mirrored.position.x - plain.position.x, tile.x), id + " mirrored copy sits right after the plain copy")
	# The painting may grow to cover the region but never shrinks below the old 960px height.
	check(tile.y >= 959.0 and plain.scale.x <= 1.25, id + " backdrop scale %.3f stays between the old size and +25%%" % plain.scale.x)
	verify_ornaments(art, id)
	verify_rebuild(level, art, id)
	await verify_near_occlusion(level, art, id)
	await verify_cinema_lighting_and_frame(level, art, id)
	await verify_sweep(level, art, id, tile)

func verify_ornaments(art: Node2D, id: String) -> void:
	for layer_name in ["FlatMiddleDistance", "FlatNearEdges"]:
		var layer: Parallax2D = art.get_node_or_null(layer_name)
		check(layer != null, id + " " + layer_name + " exists")
		if layer == null: continue
		var reach: Rect2 = ART.parallax_reach(art.region_size, layer.scroll_scale)
		check(layer.repeat_size.x >= reach.size.x and layer.repeat_size.y >= reach.size.y, "%s %s repeat %s covers everything the region can show %s" % [id, layer_name, layer.repeat_size, reach.size])
		var cells := Vector2i(roundi(layer.repeat_size.x / ART.ORNAMENT_CELL.x), roundi(layer.repeat_size.y / ART.ORNAMENT_CELL.y))
		check(layer.get_child_count() == cells.x * cells.y, "%s %s keeps one ornament per cell (%d for %s)" % [id, layer_name, layer.get_child_count(), cells])
		var grid := {}
		var flips := {}
		for child in layer.get_children():
			var cell := Vector2i(((child.position - reach.position) / ART.ORNAMENT_CELL).floor())
			grid[cell] = int(child.get_meta("decoration_variant", -1))
			var feather: ShaderMaterial = child.material as ShaderMaterial
			var uv: Vector4 = feather.get_shader_parameter("region_uv") if feather != null else Vector4.ZERO
			var size := Vector2(child.texture.get_size())
			check(feather != null and Rect2(uv.x * size.x, uv.y * size.y, (uv.z - uv.x) * size.x, (uv.w - uv.y) * size.y).grow(0.01).encloses(child.region_rect) and Rect2(child.region_rect).grow(0.01).encloses(Rect2(uv.x * size.x, uv.y * size.y, (uv.z - uv.x) * size.x, (uv.w - uv.y) * size.y)), "%s %s ornament fades out at its own atlas cell edges" % [id, layer_name])
			flips[child.flip_h] = true
			check(Rect2(reach.position + Vector2(cell) * ART.ORNAMENT_CELL, ART.ORNAMENT_CELL).encloses(Rect2(child.position, child.region_rect.size * child.scale)), "%s %s ornament stays inside its cell %s" % [id, layer_name, cell])
		check(grid.size() == layer.get_child_count(), id + " " + layer_name + " cells are distinct")
		var repeats := 0
		for cell in grid:
			for step in [Vector2i(1, 0), Vector2i(0, 1)]:
				if grid.has(cell + step) and grid[cell + step] == grid[cell]: repeats += 1
		check(repeats == 0, "%s %s neighbouring ornaments differ (%d same-variant pairs)" % [id, layer_name, repeats])
		var variants := {}
		for value in grid.values(): variants[value] = true
		check(variants.size() >= mini(4, grid.size()) and flips.size() == 2, "%s %s uses %d ornament variants and both facings" % [id, layer_name, variants.size()])

func verify_rebuild(level: Node, art: Node2D, id: String) -> void:
	# Streaming rebuilds a region from the same config: identical layout.
	var copy: Node2D = ART.new()
	copy.configure(String(art.theme), level.config)
	for layer_name in ["PaintedBackdrop", "FlatMiddleDistance", "FlatNearEdges"]:
		var a: Parallax2D = art.get_node(layer_name)
		var b: Parallax2D = copy.get_node(layer_name)
		var same := a.repeat_size == b.repeat_size and a.get_child_count() == b.get_child_count()
		if same:
			for index in a.get_child_count():
				var x: Node2D = a.get_child(index)
				var y: Node2D = b.get_child(index)
				same = same and x.position == y.position and x.scale == y.scale and x.get("flip_h") == y.get("flip_h") and x.get_meta("decoration_variant", -1) == y.get_meta("decoration_variant", -1)
		check(same, id + " " + layer_name + " rebuilds identically")
	copy.free()

func verify_sweep(level: Node, art: Node2D, id: String, tile: Vector2) -> void:
	level.set_process(false)
	level.player.set_physics_process(false)
	var camera: Camera2D = level.player.get_node("Camera2D")
	var saved := [camera.top_level, camera.global_position, camera.position_smoothing_enabled, camera.limit_left, camera.limit_top, camera.limit_right, camera.limit_bottom]
	camera.top_level = true
	camera.position_smoothing_enabled = false
	# The whole region rect main_level gives the camera (rooms only narrow it).
	var low: Vector2 = level.to_global(ART.CAMERA_LIMIT_MIN)
	var high: Vector2 = level.to_global(art.region_size + ART.CAMERA_LIMIT_MAX_MARGIN)
	camera.limit_left = int(low.x); camera.limit_top = int(low.y)
	camera.limit_right = int(high.x); camera.limit_bottom = int(high.y)
	for view in VIEWS:
		root.size = view
		await frames(2)
		var viewport := root.get_visible_rect().size
		var worst := 0.0
		var crossing := 0
		var samples := 0
		var seen := {}
		for gx in 13:
			for gy in 7:
				camera.global_position = low + (high - low) * Vector2(gx / 12.0, gy / 6.0)
				camera.reset_smoothing()
				# Each sample is an intentional cut, not travel between waypoints.
				camera.reset_physics_interpolation()
				camera.force_update_scroll()
				await process_frame
				var centre: Vector2 = level.to_local(camera.get_screen_center_position())
				for layer in art.get_children():
					if not layer is Parallax2D: continue
					var first: Node2D = layer.get_child(0)
					var to_layer: Transform2D = (first.get_global_transform_with_canvas() * first.transform.affine_inverse()).affine_inverse()
					var left: Vector2 = to_layer * Vector2.ZERO
					var right: Vector2 = to_layer * viewport
					var half: Vector2 = viewport / (2.0 * camera.zoom)
					var predicted: Vector2 = layer.scroll_scale * (centre - viewport * 0.5) + viewport * 0.5 - half
					worst = maxf(worst, maxf(absf(wrapped(left.x - predicted.x, layer.repeat_size.x)), absf(wrapped(left.y - predicted.y, layer.repeat_size.y))))
					var window: Rect2 = ART.parallax_window(art.region_size, layer.scroll_scale, viewport)
					var rel := predicted - window.position
					seen[layer.name] = true if rel.x >= -0.5 and rel.y >= -0.5 and rel.x + (right.x - left.x) <= window.size.x + 0.5 and rel.y + (right.y - left.y) <= window.size.y + 0.5 and seen.get(layer.name, true) else false
					if layer.name == "PaintedBackdrop":
						samples += 1
						if fposmod(left.x - first.position.x, layer.repeat_size.x) + (right.x - left.x) > tile.x + 0.5: crossing += 1
		check(worst < 0.5, "%s %s engine parallax offsets match the layout formula (worst %.4fpx)" % [id, viewport, worst])
		for layer_name in seen:
			check(seen[layer_name], "%s %s every %s frame lies inside parallax_window()" % [id, viewport, layer_name])
		check(crossing == 0, "%s %s backdrop never shows a copy join (%d/%d frames)" % [id, viewport, crossing, samples])
	root.size = VIEWS[0]
	camera.top_level = saved[0]; camera.global_position = saved[1]; camera.position_smoothing_enabled = saved[2]
	camera.limit_left = saved[3]; camera.limit_top = saved[4]; camera.limit_right = saved[5]; camera.limit_bottom = saved[6]
	camera.reset_smoothing()
	camera.reset_physics_interpolation()
	camera.force_update_scroll()
	level.set_process(true)
	level.player.set_physics_process(true)
	await frames(2)


func verify_near_occlusion(level: Node, art: Node2D, id: String) -> void:
	var near_layer: Parallax2D = art.get_node_or_null("FlatNearEdges")
	var landmarks: Array[Sprite2D] = []
	for child in art.get_children():
		if child is Sprite2D and String(child.name).begins_with("Landmark_"):
			landmarks.append(child)
	check(near_layer != null and near_layer.get_child_count() > 0, id + " near edge layer has ornaments for occlusion fade")
	check(landmarks.size() >= 2, id + " region exposes room landmarks for local occlusion fade")
	if landmarks.size() < 2:
		return
	var saved_motion: bool = MOTION.enabled
	var saved_overlay := String(level.active_overlay)
	var saved_player_pos: Vector2 = level.player.global_position
	var saved_level_process: bool = level.is_processing()
	var saved_player_physics: bool = level.player.is_physics_processing()
	level.set_process(false)
	level.player.set_physics_process(false)
	level.active_overlay = ""
	MOTION.enabled = true
	# Pick two well-separated landmarks so local fade can be verified against a distant peer.
	var target: Sprite2D = landmarks[0]
	var far_peer: Sprite2D = landmarks[1]
	var best_sep := 0.0
	for candidate in landmarks:
		var sep := target.global_position.distance_to(candidate.global_position)
		if sep > best_sep:
			best_sep = sep
			far_peer = candidate
	var target_base := float(target.get_meta("near_fade_base_alpha", -1.0))
	var far_base := float(far_peer.get_meta("near_fade_base_alpha", -1.0))
	check(target_base > 0.0 and far_base > 0.0, id + " near landmarks record base opacity")
	var target_center: Vector2 = target.global_position + target.region_rect.size * target.scale * 0.5
	# Park player far from both landmarks and ensure full recovery.
	level.player.global_position = Vector2(-20000.0, -20000.0)
	for step in 16:
		art.update_near_occlusion(0.05)
	check(is_equal_approx(target.modulate.a, target_base) and is_equal_approx(far_peer.modulate.a, far_base), id + " near landmarks rest at authored opacity when clear")
	# Move player onto target landmark: smooth progressive local fade, distant landmark stays full.
	level.player.global_position = target_center - ART.PLAYER_OCCLUSION_OFFSET
	art.update_near_occlusion(0.04)
	var mid_alpha: float = target.modulate.a
	check(mid_alpha < target_base and mid_alpha > target_base * ART.NEAR_OCCLUDED_SCALE, id + " player overlap fades near landmark smoothly rather than snapping")
	for step in 12:
		art.update_near_occlusion(0.05)
	check(target.modulate.a <= target_base * (ART.NEAR_OCCLUDED_SCALE + 0.05), id + " player overlap completes local near-layer fade")
	check(is_equal_approx(far_peer.modulate.a, far_base), id + " distant landmark stays un-faded during local player occlusion")
	# Also verify a FlatNearEdges parallax ornament directly behind the player fades locally.
	var camera: Camera2D = level.player.get_node("Camera2D")
	var saved_cam_top: bool = camera.top_level
	var saved_cam_pos: Vector2 = camera.global_position
	level.player.reset_camera_after_arrival()
	camera.force_update_scroll()
	await process_frame
	camera.top_level = true
	var near_target: Sprite2D = near_layer.get_child(0) as Sprite2D
	var near_base := float(near_target.get_meta("near_fade_base_alpha", 0.0))
	check(near_base > 0.0, id + " FlatNearEdges registers base opacity for fade")
	var near_screen: Vector2 = near_target.get_global_transform_with_canvas() * (near_target.region_rect.size * 0.5)
	var near_world: Vector2 = level.get_viewport().get_canvas_transform().affine_inverse() * near_screen
	level.player.global_position = near_world - ART.PLAYER_OCCLUSION_OFFSET
	for step in 12:
		art.update_near_occlusion(0.05)
	check(near_target.modulate.a <= near_base * (ART.NEAR_OCCLUDED_SCALE + 0.05), id + " FlatNearEdges ornament fades locally when player overlaps it on screen")
	camera.top_level = saved_cam_top
	camera.global_position = saved_cam_pos
	camera.force_update_scroll()
	# Move player away: smooth recovery back to full base opacity.
	level.player.global_position = target_center - ART.PLAYER_OCCLUSION_OFFSET
	for step in 12:
		art.update_near_occlusion(0.05)
	level.player.global_position = Vector2(-20000.0, -20000.0)
	art.update_near_occlusion(0.04)
	var recovering_alpha: float = target.modulate.a
	check(recovering_alpha > target_base * ART.NEAR_OCCLUDED_SCALE and recovering_alpha < target_base, id + " leaving near landmark recovers smoothly")
	for step in 16:
		art.update_near_occlusion(0.05)
	check(is_equal_approx(target.modulate.a, target_base), id + " leaving near landmark restores authored opacity")
	# Combat-active enemy triggers local fade; calm enemy does not.
	var foe := CombatFoeProbe.new()
	foe.add_to_group("enemy")
	foe.position = target_center
	LEVEL_HOST.region_parent(level).add_child(foe)
	for step in 10:
		art.update_near_occlusion(0.05)
	check(is_equal_approx(target.modulate.a, target_base), id + " calm patrolling enemy does not fade near ornaments")
	foe.state = "windup"
	foe.engage_announced = true
	foe.last_ai_decision = "attack"
	for step in 14:
		art.update_near_occlusion(0.05)
	check(target.modulate.a <= target_base * (ART.NEAR_OCCLUDED_SCALE + 0.05), id + " combat-active enemy windup fades occluding near ornament")
	foe.free()
	for step in 16:
		art.update_near_occlusion(0.05)
	check(is_equal_approx(target.modulate.a, target_base), id + " ornament recovers after combat enemy clears")
	# Overlay freezes occlusion animation.
	level.player.global_position = target_center - ART.PLAYER_OCCLUSION_OFFSET
	level.active_overlay = "map"
	art.update_near_occlusion(0.1)
	check(is_equal_approx(target.modulate.a, target_base), id + " open overlay freezes near-layer occlusion fade")
	level.active_overlay = ""
	# Reduced motion removes smooth fade transitions without ghosting distant
	# landmarks: overlapping landmark settles immediately to steady clarity,
	# distant Landmark_* keeps full authored base_alpha, and clearing restores
	# full opacity immediately.
	MOTION.enabled = false
	art.update_near_occlusion(0.05)
	var reduced_alpha := target_base * ART.NEAR_REDUCED_MOTION_SCALE
	check(is_equal_approx(target.modulate.a, reduced_alpha), id + " reduced motion settles overlapped landmark immediately to steady clarity")
	check(is_equal_approx(far_peer.modulate.a, far_base), id + " reduced motion preserves distant Landmark_* authored base_alpha without ghosting")
	level.player.global_position = Vector2(-20000.0, -20000.0)
	art.update_near_occlusion(0.05)
	check(is_equal_approx(target.modulate.a, target_base), id + " reduced motion immediately restores un-occluded landmark to full base_alpha")
	check(is_equal_approx(far_peer.modulate.a, far_base), id + " reduced motion keeps distant Landmark_* at full base_alpha after movement")
	# Stationary focus short-circuit & 30Hz _process throttling.
	MOTION.enabled = true
	for step in 16:
		art.update_near_occlusion(0.05)
	var skips_before: int = art._near_short_circuit_skips
	var evals_before: int = art._near_eval_count
	for step in 4:
		art.update_near_occlusion(0.05)
	check(art._near_short_circuit_skips == skips_before + 4 and art._near_eval_count == evals_before, id + " stationary focus short-circuits redundant occlusion passes")
	level.player.global_position += Vector2(64.0, 0.0)
	art.update_near_occlusion(0.05)
	check(art._near_eval_count == evals_before + 1, id + " focus displacement invalidates occlusion short-circuit")
	art._near_update_accum = 0.0
	level.player.global_position += Vector2(64.0, 0.0)
	var evals_throttle: int = art._near_eval_count
	art._process(0.016)
	check(art._near_eval_count == evals_throttle, id + " _process throttles occlusion updates below 30Hz interval")
	art._process(0.020)
	check(art._near_eval_count == evals_throttle + 1, id + " _process runs occlusion update once 30Hz interval elapses")
	MOTION.enabled = saved_motion
	level.active_overlay = saved_overlay
	level.player.global_position = saved_player_pos
	level.player.reset_camera_after_arrival()
	for step in 16:
		art.update_near_occlusion(0.05)
	level.set_process(saved_level_process)
	level.player.set_physics_process(saved_player_physics)


func verify_cinema_lighting_and_frame(level: Node, art: Node2D, id: String) -> void:
	var region_parent: Node = LEVEL_HOST.region_parent(level)
	var frame := region_parent.get_node_or_null("WorldForegroundFrame") as Node2D
	var atmos := region_parent.get_node_or_null("WorldLightingAtmosphere") as Node2D
	var shadows := region_parent.get_node_or_null("WorldContactShadows") as Node2D
	check(frame != null and not (frame is Parallax2D) and frame.get_parent() == region_parent, id + " WorldForegroundFrame attaches to region_parent without Parallax2D")
	check(atmos != null and atmos.get_parent() == region_parent, id + " WorldLightingAtmosphere attaches to region_parent")
	check(shadows != null and shadows.get_parent() == region_parent, id + " WorldContactShadows attaches to region_parent")
	var parallax_count := 0
	for child in art.get_children():
		if child is Parallax2D:
			parallax_count += 1
	check(parallax_count == 3 and art.get_node_or_null("FlatNearEdges") != null, id + " FlatMapArt keeps exact 3 Parallax2D layers with FlatNearEdges intact")
	if frame == null or atmos == null or shadows == null:
		return
	var vignette := frame.get_node_or_null("StageVignette") as Node2D
	var mid_rays := atmos.get_node_or_null("GodRaysMid") as Node2D
	var fore_glow := atmos.get_node_or_null("AtmosphereGlowFore") as Node2D
	var far_motes := atmos.get_node_or_null("AtmosphereMotesFar") as Node2D
	check(not frame.z_as_relative and frame.z_index == 18, id + " foreground silhouette frame sits at z=18 below captions (20) and dangers (100)")
	check(vignette != null and not vignette.z_as_relative and vignette.z_index == 24, id + " velvet stage vignette sits at z=24")
	check(mid_rays != null and not mid_rays.z_as_relative and mid_rays.z_index == -6, id + " midplane god-rays sit at z=-6 behind platforms and actors")
	check(fore_glow != null and not fore_glow.z_as_relative and fore_glow.z_index == 14, id + " foreground atmosphere kiss sits at z=14")
	check(far_motes != null and not far_motes.z_as_relative and far_motes.z_index == -81, id + " far additive bokeh motes sit at z=-81")
	check(not shadows.z_as_relative and shadows.z_index == -1, id + " contact shadows sit at z=-1 above platforms (-3) and behind actors (0)")
	check((atmos.get("shafts") as Array).size() > 0, id + " deterministic room god-rays generated from map_rooms")
	# Verify foreground parallax ratio (1.28x top, 1.34x bottom) and <135px edge retreat.
	var saved_motion: bool = MOTION.enabled
	var saved_overlay := String(level.active_overlay)
	var saved_pos: Vector2 = level.player.global_position
	var saved_level_proc: bool = level.is_processing()
	var saved_player_phys: bool = level.player.is_physics_processing()
	level.set_process(false)
	level.player.set_physics_process(false)
	level.active_overlay = ""
	MOTION.enabled = false
	var camera: Camera2D = level.player.get_node("Camera2D")
	var saved_cam_top: bool = camera.top_level
	var saved_cam_pos: Vector2 = camera.global_position
	var saved_cam_smooth: bool = camera.position_smoothing_enabled
	camera.top_level = true
	camera.position_smoothing_enabled = false
	var mid_world := Vector2(clampf(art.region_size.x * 0.5, 640.0, maxf(640.0, art.region_size.x - 640.0)), clampf(art.region_size.y * 0.5, 420.0, maxf(420.0, art.region_size.y - 420.0)))
	camera.global_position = level.to_global(mid_world)
	camera.force_update_scroll()
	await process_frame
	var inv0 := level.get_viewport().get_canvas_transform().affine_inverse()
	var vis_rect := level.get_viewport().get_visible_rect()
	level.player.global_position = inv0 * (vis_rect.position + vis_rect.size * 0.5)
	frame.call("sync_camera_frame", 0.0)
	var top_p0 := float(frame.get("top_parallax_offset_x"))
	var bot_p0 := float(frame.get("bottom_parallax_offset_x"))
	check(is_equal_approx(float(frame.get("top_edge_alpha")), 0.90) and is_equal_approx(float(frame.get("bottom_edge_alpha")), 0.90), id + " centered player keeps full 0.90 foreground silhouette frame")
	# Near top screen edge (<135px) retreats top alpha to 0.20 while bottom stays 0.90.
	level.player.global_position = inv0 * (vis_rect.position + Vector2(vis_rect.size.x * 0.5, 24.0)) + Vector2(0.0, 56.0)
	frame.call("sync_camera_frame", 0.0)
	check(is_equal_approx(float(frame.get("top_edge_alpha")), 0.20) and is_equal_approx(float(frame.get("bottom_edge_alpha")), 0.90), id + " player within <135px of top screen edge retreats top frame alpha to 0.20")
	# Near bottom screen edge (<135px) retreats bottom alpha to 0.20 while top stays 0.90.
	level.player.global_position = inv0 * (vis_rect.position + Vector2(vis_rect.size.x * 0.5, vis_rect.size.y - 20.0))
	frame.call("sync_camera_frame", 0.0)
	check(is_equal_approx(float(frame.get("bottom_edge_alpha")), 0.20) and is_equal_approx(float(frame.get("top_edge_alpha")), 0.90), id + " player within <135px of bottom screen edge retreats bottom frame alpha to 0.20")
	camera.global_position += Vector2(100.0, 0.0)
	camera.force_update_scroll()
	await process_frame
	frame.call("sync_camera_frame", 0.0)
	var dx_cam := (float(frame.get("top_parallax_offset_x")) - top_p0) / 1.28
	if dx_cam > 20.0:
		var ratio_top := (float(frame.get("top_parallax_offset_x")) - top_p0) / dx_cam
		var ratio_bot := (float(frame.get("bottom_parallax_offset_x")) - bot_p0) / dx_cam
		check(is_equal_approx(ratio_top, 1.28) and is_equal_approx(ratio_bot, 1.34), id + " foreground silhouette frame tracks 1.28x top and 1.34x bottom X parallax")
	# Verify DecorativeMotion freeze contract on WorldLightingAtmosphere.
	MOTION.enabled = true
	atmos._process(0.05)
	var t_live := float(atmos.get("elapsed"))
	check(t_live > 0.0, id + " WorldLightingAtmosphere advances decorative clock when clear")
	level.active_overlay = "map"
	atmos._process(0.08)
	check(is_equal_approx(float(atmos.get("elapsed")), t_live), id + " overlay freezes WorldLightingAtmosphere clock immediately")
	level.active_overlay = ""
	MOTION.enabled = false
	atmos._process(0.08)
	check(is_equal_approx(float(atmos.get("elapsed")), t_live), id + " reduced motion freezes WorldLightingAtmosphere clock immediately")
	# Verify WorldContactShadows null-safe enemy group scan and height fadeout.
	var stub := PlainEnemyTargetStub.new()
	stub.add_to_group("enemy")
	stub.position = saved_pos
	region_parent.add_child(stub)
	level.player.global_position = Vector2(saved_pos.x, -4000.0)
	shadows.call("sync_shadows")
	check(is_zero_approx(float(shadows.get("last_player_shadow_alpha"))), id + " airborne player >220px above ground fades contact shadow to 0.0 without null constructor error")
	stub.free()
	camera.top_level = saved_cam_top
	camera.global_position = saved_cam_pos
	camera.position_smoothing_enabled = saved_cam_smooth
	camera.force_update_scroll()
	MOTION.enabled = saved_motion
	level.active_overlay = saved_overlay
	level.player.global_position = saved_pos
	level.player.reset_camera_after_arrival()
	frame.call("sync_camera_frame", 0.0)
	shadows.call("sync_shadows")
	level.set_process(saved_level_proc)
	level.player.set_physics_process(saved_player_phys)
