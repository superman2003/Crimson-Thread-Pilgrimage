extends SceneTree
## WP-R18-3 validation suite:
##   1. WorldSurfaceFoliage: 6-biome coping rims & 29 surface ecology motifs,
##      batched RenderingServer.canvas_item_add_triangle_array() (<= 1 batch / <= 4 GL draw calls),
##      reduced-motion cross-room visibility refresh & stationary zero-redraw.
##   2. WorldForegroundOccluders: 1.36x (z=16) & 1.52x (z=19) defocused pillars,
##      6-biome architectural silhouettes, bokeh motes, DEFOCUS_SHADER uniforms,
##      155px clarity aperture, reduced-motion camera refresh & stationary zero-redraw.
##   3. WorldSurfaceVfx: 64-slot zero-GC ring buffer across stone/moss/metal/water/
##      salt/wood/ash/bone surfaces, dual-ring ripples, forge spark bounce, delta clamping,
##      single-batch rendering, and clean transient expiry under reduced-motion & flash_enabled=false.

const FOLIAGE := preload("res://scripts/world_surface_foliage.gd")
const OCCLUDERS := preload("res://scripts/world_foreground_occluders.gd")
const SURFACE_VFX := preload("res://scripts/world_surface_vfx.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")

const ALL_BIOMES := [
	"moss_cavern",
	"rain_foundry",
	"salt_archive",
	"string_greenhouse",
	"obsidian_pilgrim",
	"silent_crown",
]

var checks := 0
var failures: Array[String] = []
var is_real_gl := false


class StubPlayer extends Node2D:
	var hp := 4
	var velocity := Vector2.ZERO
	var ui_input_locked := false
	var facing := 1.0


class StubHost extends Node2D:
	var world_loading := false
	var chapter_transitioning := false
	var active_overlay := ""
	var player := StubPlayer.new()

	func _ready() -> void:
		add_child(player)


class StubArt extends Node2D:
	var _cache: Dictionary = {}

	func _texture(path: String) -> Texture2D:
		if _cache.has(path):
			return _cache[path] as Texture2D
		var tex: Texture2D = null
		if ResourceLoader.exists(path):
			tex = load(path) as Texture2D
		if tex == null:
			var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
			img.fill(Color(0.35, 0.45, 0.42, 0.85))
			tex = ImageTexture.create_from_image(img)
		_cache[path] = tex
		return tex


func _initialize() -> void:
	is_real_gl = DisplayServer.get_name() != "headless"
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		push_error("R18_WORLD_FOLIAGE_OCCLUDERS_VFX_FAIL: " + label)


func _count_type_recursive(node: Node, check_poly: bool) -> int:
	var total := 0
	if check_poly and node is Polygon2D:
		total += 1
	elif not check_poly and (node is CollisionShape2D or node is CollisionPolygon2D):
		total += 1
	for child in node.get_children():
		total += _count_type_recursive(child, check_poly)
	return total


func _pump_render_frame() -> void:
	await process_frame
	if is_real_gl:
		RenderingServer.force_draw(false)
		await process_frame


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var saved_motion := MOTION.enabled
	var saved_xform := root.canvas_transform
	MOTION.enabled = true

	await _validate_surface_foliage()
	await _validate_foreground_occluders()
	await _validate_surface_vfx()

	root.canvas_transform = saved_xform
	MOTION.enabled = saved_motion
	await process_frame
	await process_frame

	if not failures.is_empty():
		print("R18_WORLD_FOLIAGE_OCCLUDERS_VFX_VALIDATION_FAIL checks=%d failures=%d real_gl=%s" % [checks, failures.size(), str(is_real_gl)])
		quit(1)
		return
	print("R18_WORLD_FOLIAGE_OCCLUDERS_VFX_VALIDATION_PASS checks=%d failures=0 real_gl=%s" % [checks, str(is_real_gl)])
	quit(0)


func _build_two_room_config(theme_id: String) -> Dictionary:
	return {
		"id": "r18_fixture_" + theme_id,
		"player_start": [320.0, 420.0],
		"terrain": [
			{
				"id": "room_a_floor",
				"kind": "ground",
				"depth": 80,
				"surface": [[40.0, 460.0], [580.0, 460.0], [1160.0, 410.0]],
			},
			{
				"id": "room_b_floor",
				"kind": "ground",
				"depth": 80,
				"surface": [[2440.0, 460.0], [3020.0, 430.0], [3560.0, 460.0]],
			},
		],
		"platforms": [
			{"id": "room_a_ledge", "rect": [180.0, 310.0, 260.0, 28.0], "material": "moss_stone", "collision_role": "floor"},
			{"id": "room_b_ledge", "rect": [2640.0, 300.0, 300.0, 28.0], "material": "moss_stone", "collision_role": "floor"},
		],
		"map_rooms": [
			{"id": "room_a_hall", "layout_rect": [0.0, 0.0, 1280.0, 720.0]},
			{"id": "room_b_hall", "layout_rect": [1280.0, 0.0, 1280.0, 720.0]},
			{"id": "room_c_far", "layout_rect": [2560.0, 0.0, 1280.0, 720.0]},
			{"id": "silent_throne", "layout_rect": [3840.0, 0.0, 1280.0, 720.0]},
		],
		"save_points": [
			{"id": "shrine_a", "position": [620.0, 460.0]},
			{"id": "shrine_c", "position": [3120.0, 460.0]},
		],
		"npcs": [
			{"id": "npc_b", "position": [1900.0, 460.0]},
		],
		"boss": {"position": [4480.0, 460.0]},
	}


func _validate_surface_foliage() -> void:
	var all_seen_kinds: Dictionary = {}
	for biome in ALL_BIOMES:
		var host := StubHost.new()
		root.add_child(host)
		root.canvas_transform = Transform2D.IDENTITY
		var cfg := _build_two_room_config(biome)
		var back: Node2D = FOLIAGE.attach(host, cfg, biome, Vector2(640.0, 360.0), true)
		var static_layer := host.get_node_or_null("SurfaceCopingStatic") as Node2D
		var front_layer := host.get_node_or_null("SurfaceFoliageFront") as Node2D

		_check(back != null and static_layer != null and front_layer != null,
			biome + " attaches SurfaceCopingStatic, SurfaceFoliageBack, and SurfaceFoliageFront")
		_check(static_layer.z_index == -1 and back.z_index == -1 and front_layer.z_index == 13 and not front_layer.z_as_relative,
			biome + " preserves exact z_index layers (-1, -1, absolute 13)")
		_check(static_layer.get_child_count() == 0 and back.get_child_count() == 0 and front_layer.get_child_count() == 0,
			biome + " keeps zero dynamic child nodes across all 3 foliage layers")
		_check(_count_type_recursive(static_layer, true) == 0 and _count_type_recursive(back, true) == 0 and _count_type_recursive(front_layer, true) == 0,
			biome + " introduces zero Polygon2D nodes")
		_check(_count_type_recursive(static_layer, false) == 0 and _count_type_recursive(back, false) == 0 and _count_type_recursive(front_layer, false) == 0,
			biome + " introduces zero collision shapes")

		var kinds: Array[int] = back.distinct_motif_kinds()
		for k in kinds:
			all_seen_kinds[k] = true
		_check(kinds.size() >= 4, biome + " populates >= 4 distinct biome ecology motifs (got %d)" % kinds.size())
		_check(back.coping_pieces.size() > 10 and back.sloped_cluster_count() > 0,
			biome + " populates coping rims and sloped surface clusters")

		# Render Room A and check batched RenderingServer.canvas_item_add_triangle_array() draws.
		await _pump_render_frame()
		if is_real_gl:
			var gl_draws := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			_check(gl_draws <= 4, biome + " real GL draw calls stay <= 4 for all foliage layers (got %d)" % gl_draws)
			_check(back.last_static_draw_batches <= 1 and back.last_back_draw_batches <= 1 and back.last_front_draw_batches <= 1,
				biome + " each foliage layer submits <= 1 batched triangle array")
			_check(back.last_static_tri_count > 0 and back.last_back_tri_count > 0,
				biome + " renders coping rims and foliage triangles in Room A (static=%d back=%d front=%d)" % [back.last_static_tri_count, back.last_back_tri_count, back.last_front_tri_count])

		# CRITICAL: Reduced-motion cross-room exploration + stationary zero-redraw verification.
		if biome == "moss_cavern" or biome == "silent_crown":
			MOTION.enabled = false
			back._process(0.05)
			var static_before: int = back.static_redraw_count
			var back_before: int = back.back_redraw_count
			var front_before: int = back.front_redraw_count
			var frozen_t: float = back.elapsed
			for _idle in 8:
				back._process(0.05)
			_check(back.static_redraw_count == static_before and back.back_redraw_count == back_before and back.front_redraw_count == front_before and is_equal_approx(back.elapsed, frozen_t),
				biome + " reduced-motion stationary camera emits 0 steady-state redraws and freezes clock")

			# Cross-room pan to Room B (x = 2400..3680) while MOTION.enabled == false!
			root.canvas_transform = Transform2D(0.0, Vector2(-2400.0, 0.0))
			back._process(0.05)
			_check(back._cull_bounds.encloses(Rect2(2400.0, 0.0, 1280.0, 720.0)),
				biome + " reduced-motion cross-room pan updates _cull_bounds to Room B")
			_check(back.static_redraw_count == static_before + 1 and back.back_redraw_count == back_before + 1 and back.front_redraw_count == front_before + 1,
				biome + " reduced-motion cross-room pan queues redraw on all 3 layers BEFORE reduced-motion early exit")
			await _pump_render_frame()
			if is_real_gl:
				_check(back.last_static_tri_count > 0 and back.last_back_tri_count > 0,
					biome + " reduced-motion Room B draws non-empty coping rims & foliage (static=%d back=%d)" % [back.last_static_tri_count, back.last_back_tri_count])
			# Stationary in Room B under reduced motion -> 0 steady-state redraws again.
			var sb2: int = back.static_redraw_count
			var bb2: int = back.back_redraw_count
			var fb2: int = back.front_redraw_count
			for _idle2 in 8:
				back._process(0.05)
			_check(back.static_redraw_count == sb2 and back.back_redraw_count == bb2 and back.front_redraw_count == fb2,
				biome + " reduced-motion stationary Room B emits 0 steady-state redraws")
			MOTION.enabled = true

		host.free()
		await process_frame

	_check(all_seen_kinds.size() >= 26, "six biomes expose >= 26 distinct surface ecology motif kinds (got %d)" % all_seen_kinds.size())


func _validate_foreground_occluders() -> void:
	var manifest := {
		"decorations": [
			{"region": [0, 0, 64, 128]},
			{"region": [64, 0, 64, 128]},
			{"region": [128, 0, 64, 128]},
			{"region": [192, 0, 64, 128]},
			{"region": [256, 0, 64, 128]},
			{"region": [320, 0, 64, 128]},
		],
	}
	for biome in ALL_BIOMES:
		var host := StubHost.new()
		root.add_child(host)
		var art := StubArt.new()
		host.add_child(art)
		root.canvas_transform = Transform2D.IDENTITY
		var cfg := _build_two_room_config(biome)
		var occ: Node2D = OCCLUDERS.attach(art, biome, cfg, manifest)

		_check(occ != null and not (occ is Parallax2D) and occ.name == "WorldForegroundOccluders",
			biome + " attaches WorldForegroundOccluders as plain Node2D")
		_check(_count_type_recursive(occ, true) == 0 and _count_type_recursive(occ, false) == 0,
			biome + " foreground occluders keep zero Polygon2D and zero colliders")
		_check(occ.occluder_count() > 0 and occ.arch_silhouette_count() > 0,
			biome + " populates both atlas occluders (%d) and architectural silhouettes (%d)" % [occ.occluder_count(), occ.arch_silhouette_count()])

		var dp := occ.get_node_or_null("ForegroundDoorwayPlane") as Node2D
		var da := occ.get_node_or_null("ForegroundDoorwayArchPlane") as Node2D
		var up := occ.get_node_or_null("ForegroundUltraNearPlane") as Node2D
		var ua := occ.get_node_or_null("ForegroundUltraArchPlane") as Node2D
		var bp := occ.get_node_or_null("ForegroundBokehPlane") as Node2D
		_check(dp != null and da != null and up != null and ua != null and bp != null,
			biome + " mounts all 5 static foreground depth planes")
		_check(dp.z_index == 16 and da.z_index == 16 and up.z_index == 19 and ua.z_index == 19 and bp.z_index == 19,
			biome + " preserves 1.36x z=16 and 1.52x z=19 absolute z_index contract")
		var d_mat := dp.material as ShaderMaterial
		var u_mat := up.material as ShaderMaterial
		_check(d_mat != null and d_mat.shader == OCCLUDERS.DEFOCUS_SHADER and u_mat != null and u_mat.shader == OCCLUDERS.DEFOCUS_SHADER,
			biome + " preserves DEFOCUS_SHADER material on doorway & ultra-near planes")
		_check(is_equal_approx(float(d_mat.get_shader_parameter("clear_radius")), OCCLUDERS.CLEAR_RADIUS_PX)
			and is_equal_approx(float(u_mat.get_shader_parameter("min_occlusion_alpha")), OCCLUDERS.MIN_OCCLUDED_ALPHA),
			biome + " preserves DEFOCUS_SHADER clarity aperture uniforms")

		# Verify architectural silhouette player clarity aperture (retreat to MIN_OCCLUDED_ALPHA near focus).
		var sample_rect := Rect2(400.0, 120.0, 80.0, 420.0)
		da.focus_points = [Vector2(-5000.0, -5000.0)] as Array[Vector2]
		da.reduced_motion = false
		_check(is_equal_approx(da._focus_gain_for(sample_rect), 1.0), biome + " distant player keeps full silhouette framing alpha")
		da.focus_points = [sample_rect.get_center()] as Array[Vector2]
		_check(is_equal_approx(da._focus_gain_for(sample_rect), OCCLUDERS.MIN_OCCLUDED_ALPHA),
			biome + " player overlap retreats architectural silhouette to MIN_OCCLUDED_ALPHA")
		da.reduced_motion = true
		_check(is_equal_approx(da._focus_gain_for(sample_rect), OCCLUDERS.MIN_OCCLUDED_ALPHA),
			biome + " reduced-motion player overlap settles architectural silhouette cleanly to MIN_OCCLUDED_ALPHA")

		var child_count_initial := occ.get_child_count()
		# Center camera on doorway seam (x=1280) to render doorway pillar + arch + bokeh!
		root.canvas_transform = Transform2D(0.0, Vector2(-640.0, 0.0))
		occ._sync_view(0.04, true)
		await _pump_render_frame()
		if is_real_gl:
			var gl_draws := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			_check(gl_draws <= 6, biome + " real GL foreground occluder frame stays <= 6 draw calls (got %d)" % gl_draws)
			_check(dp.last_draw_batches <= 1 and da.last_draw_batches <= 1 and up.last_draw_batches <= 1 and ua.last_draw_batches <= 1 and bp.last_draw_batches <= 1,
				biome + " each foreground plane submits <= 1 batched triangle array")
			_check(da.last_tri_count > 0, biome + " architectural silhouette plane draws batched biome geometry (tris=%d)" % da.last_tri_count)

		# Reduced-motion stationary zero-redraw & camera movement refresh check.
		if biome == "rain_foundry" or biome == "obsidian_pilgrim":
			MOTION.enabled = false
			occ._process(0.05)  # One transition sync to settle reduced_motion=1.0
			var redraws_settled: int = occ.sync_redraw_count
			var frozen_el: float = occ._elapsed
			for _idle in 10:
				occ._process(0.05)
			_check(occ.sync_redraw_count == redraws_settled and is_equal_approx(occ._elapsed, frozen_el),
				biome + " occluders perform 0 steady-state redraws when stationary under reduced-motion")

			# Pan camera to Room C (x=2560..3840) while reduced-motion is OFF.
			root.canvas_transform = Transform2D(0.0, Vector2(-2560.0, 0.0))
			occ._process(0.05)
			_check(occ.sync_redraw_count == redraws_settled + 1 and is_equal_approx(occ._elapsed, frozen_el),
				biome + " occluders refresh viewport-culled planes on camera move under reduced-motion without advancing elapsed")
			_check(da.cam_center.x > 2800.0 and dp.cam_center.x > 2800.0,
				biome + " occluder planes track new Room C camera center (%.1f)" % da.cam_center.x)
			await _pump_render_frame()
			var redraws_after_move: int = occ.sync_redraw_count
			for _idle2 in 8:
				occ._process(0.05)
			_check(occ.sync_redraw_count == redraws_after_move,
				biome + " occluders return to 0 steady-state redraws after arriving in Room C")
			MOTION.enabled = true

		_check(occ.get_child_count() == child_count_initial, biome + " spawns zero dynamic child nodes across frames")
		host.free()
		await process_frame


func _validate_surface_vfx() -> void:
	var host := StubHost.new()
	root.add_child(host)
	root.canvas_transform = Transform2D.IDENTITY
	var vfx: Node2D = SURFACE_VFX.new()
	vfx.configure("rain_foundry", {
		"id": "r18_surface_vfx_fixture",
		"platforms": [{"id": "floor_a", "rect": [0.0, 420.0, 1280.0, 36.0]}],
	})
	host.add_child(vfx)
	vfx.set_process(false)
	vfx.set_physics_process(false)

	_check(vfx.name == "WorldSurfaceVfx" and vfx.z_index == 34 and vfx.get_child_count() == 0,
		"WorldSurfaceVfx preserves name, z_index=34, and zero children")
	_check(_count_type_recursive(vfx, true) == 0 and _count_type_recursive(vfx, false) == 0,
		"WorldSurfaceVfx introduces zero Polygon2D and zero collision nodes")

	# Exercise all 8 core surface material families + slash/footstep/land/slide events.
	var seen_shapes: Dictionary = {}
	var material_cases := [
		["stone", "land_heavy"],
		["moss_stone", "land_light"],
		["metal", "slash"],
		["water", "land_heavy"],
		["salt_marble", "dash"],
		["wood", "turn"],
		["ash", "footstep"],
		["bone", "land_heavy"],
		["greenhouse_loam", "jump"],
		["void_bridge", "slash"],
	]
	for pair in material_cases:
		vfx.clear_particles()
		var mat_name: String = pair[0]
		var evt_name: String = pair[1]
		var emitted: int = vfx.emit_contact(evt_name, Vector2(360.0, 420.0), mat_name, 1.0, 1.15, false)
		_check(emitted >= 1 and vfx.active_particle_count() == emitted,
			"surface VFX emits for %s + %s (emitted=%d)" % [mat_name, evt_name, emitted])
		for slot_i in SURFACE_VFX.CAPACITY:
			var st: Dictionary = vfx.slot_state(slot_i)
			if float(st.get("life", 0.0)) > 0.0:
				seen_shapes[int(st.get("shape", -1))] = true
	_check(seen_shapes.has(SURFACE_VFX.SHAPE_CHIP)
		and seen_shapes.has(SURFACE_VFX.SHAPE_SHARD)
		and seen_shapes.has(SURFACE_VFX.SHAPE_POLLEN)
		and seen_shapes.has(SURFACE_VFX.SHAPE_RIPPLE)
		and seen_shapes.has(SURFACE_VFX.SHAPE_STREAK)
		and seen_shapes.has(SURFACE_VFX.SHAPE_SHRED),
		"material contact VFX populates all enriched micro-craft shapes (chips/shards/pollen/ripples/sparks/shreds)")

	# 64-slot ring buffer wraparound safety + single-batch rendering under real GL.
	vfx.clear_particles()
	for burst in 20:
		vfx.emit_contact("land_heavy", Vector2(200.0 + float(burst) * 28.0, 420.0), "water" if burst % 2 == 0 else "metal", 1.0, 1.2, false)
	_check(vfx.active_particle_count() == SURFACE_VFX.CAPACITY,
		"64-slot zero-GC ring buffer wraps cleanly without exceeding CAPACITY=64")
	await _pump_render_frame()
	if is_real_gl:
		var gl_draws := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		_check(vfx.last_draw_batches == 1 and vfx.last_draw_triangles > 40 and gl_draws <= 2,
			"full 64-slot WorldSurfaceVfx renders in 1 batched triangle array (batches=%d tris=%d gl=%d)" % [vfx.last_draw_batches, vfx.last_draw_triangles, gl_draws])

	# Delta clamping safety (invalid deltas ignored; 5.0s hitch clamped to <= 0.1s).
	var el_before: float = vfx.elapsed
	for bad_dt in [0.0, -0.5, NAN, INF]:
		vfx._process(bad_dt)
	_check(is_equal_approx(vfx.elapsed, el_before), "invalid frame deltas never advance WorldSurfaceVfx clock")
	vfx._process(5.0)
	_check(vfx.elapsed - el_before <= 0.1001 and vfx.elapsed > el_before,
		"huge 5.0s frame hitch is safely clamped to <= 0.1s (delta=%.4f)" % (vfx.elapsed - el_before))

	# Transient particle expiry under DECORATIVE_MOTION.enabled == false (0 lingering frozen splashes!).
	vfx.clear_particles()
	vfx.emit_contact("land_heavy", Vector2(360.0, 420.0), "water", 1.0, 1.2, false)
	vfx.emit_contact("land_heavy", Vector2(360.0, 420.0), "water", 1.0, 1.0, true)
	MOTION.enabled = false
	vfx._process(0.05)
	_check(vfx.active_particle_count() == 1,
		"disabling DECORATIVE_MOTION purges airborne droplets immediately, retaining only the quiet contact mark")
	for _t in 5:
		vfx._process(0.06)
	_check(vfx.active_particle_count() == 0,
		"quiet contact mark expires completely to 0 under DECORATIVE_MOTION=false (0 lingering splashes)")
	MOTION.enabled = true

	# Transient particle expiry under flash_enabled == false (0 lingering frozen splashes!).
	host.player.set_meta("accessibility", {"flash_enabled": false})
	vfx.clear_particles()
	vfx.emit_contact("land_heavy", Vector2(360.0, 420.0), "copper", 1.0, 1.2, false)
	vfx.emit_contact("land_light", Vector2(360.0, 420.0), "copper", 1.0, 1.0, true)
	for _t2 in 30:
		vfx._process(0.04)
	_check(vfx.active_particle_count() == 0,
		"all sparks & contact marks expire completely to 0 under flash_enabled=false (0 lingering splashes)")

	host.free()
	await process_frame
