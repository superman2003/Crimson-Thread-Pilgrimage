extends SceneTree
## R15-5 validation: Six-region volumetric bokeh shaft glints & 8-slot combat
## hit-flash corona, plain-Node2D parallax foreground silhouette pendant craft,
## and four-layer platform architectural corbels (GLES3 line-AA safety).

const ATMOS := preload("res://scripts/world_lighting_atmosphere.gd")
const FOREGROUND := preload("res://scripts/world_foreground_frame.gd")
const PLATFORM_CRAFT := preload("res://scripts/platform_architectural_craft.gd")
const DECORATIVE_MOTION := preload("res://scripts/decorative_motion.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const INK_ART := preload("res://scripts/world_structural_ink_art.gd")
const AUDIO_RETIREMENT := preload("res://scripts/audio_retirement.gd")
const AUDIO_DIRECTOR := preload("res://scripts/audio_director.gd")

const ALL_THEMES := [
	"moss_cavern",
	"rain_foundry",
	"salt_archive",
	"string_greenhouse",
	"obsidian_pilgrim",
	"silent_crown",
]

const EXPECTED_GLINT_STYLES := {
	"moss_cavern": "bell_pollen_ring",
	"rain_foundry": "steam_glint",
	"salt_archive": "salt_crystal_facet",
	"string_greenhouse": "biolum_double_halo",
	"obsidian_pilgrim": "ember_ash_spark",
	"silent_crown": "silver_needle_star",
}

const EXPECTED_CRAFT_STYLES := {
	"moss_cavern": "moss_stone_teeth",
	"rain_foundry": "foundry_riveted_lip",
	"salt_archive": "archive_gilded_spine",
	"string_greenhouse": "greenhouse_root_shoots",
	"obsidian_pilgrim": "obsidian_shattered_edge",
	"silent_crown": "crown_bone_filigree",
}

const EXPECTED_CRAFT_SIGNATURES := {
	"moss_cavern": "mycena_caps_and_bell_notches",
	"rain_foundry": "gusset_plates_and_hex_bolts",
	"salt_archive": "embossed_book_clasps",
	"string_greenhouse": "knotted_amber_buds",
	"obsidian_pilgrim": "prism_cleats",
	"silent_crown": "inlaid_gold_lancet_ribs",
}

const OWNED_SCRIPTS := [
	"res://scripts/world_lighting_atmosphere.gd",
	"res://scripts/world_foreground_frame.gd",
	"res://scripts/platform_architectural_craft.gd",
]

var checks := 0
var failures := 0


class StubFog extends Node2D:
	pass


class StubCaveWorld extends Node2D:
	var fog: StubFog = StubFog.new()

	func _init() -> void:
		fog.visible = false
		add_child(fog)


class StubPlayer extends Node2D:
	var hp := 4
	var velocity := Vector2.ZERO
	var ui_input_locked := false


class StubHost extends Node2D:
	var world_loading := false
	var chapter_transitioning := false
	var active_overlay := ""
	var player: StubPlayer = StubPlayer.new()
	var cave_world: StubCaveWorld = StubCaveWorld.new()
	var region_root: Node2D

	func _init() -> void:
		add_child(player)
		add_child(cave_world)


func _initialize() -> void:
	call_deferred("run")


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("R15_LIGHTING_FOREGROUND_ARCH_CRAFT " + label)


func _flush_draw() -> void:
	await process_frame
	if DisplayServer.get_name() != "headless":
		RenderingServer.force_draw(false)
		await process_frame


func _has_collider_or_particle(node: Node) -> bool:
	if node is CollisionObject2D or node is CollisionShape2D or node is CollisionPolygon2D:
		return true
	if node is CPUParticles2D or node is GPUParticles2D:
		return true
	for child in node.get_children():
		if _has_collider_or_particle(child):
			return true
	return false


func run() -> void:
	_verify_gles3_source_safety()
	_verify_pendant_polygon_winding()
	await _verify_six_biome_lighting_glints_and_corona()
	await _verify_six_biome_foreground_frame_and_pendants()
	await _verify_six_biome_platform_architectural_craft()
	await _verify_live_first_court_integration()

	if failures > 0:
		push_error("R15_LIGHTING_FOREGROUND_ARCH_CRAFT_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures])
		quit(1)
		return
	print("R15_LIGHTING_FOREGROUND_ARCH_CRAFT_VALIDATION_PASS checks=%d failures=0" % checks)
	quit(0)


func _verify_gles3_source_safety() -> void:
	var rx := RegEx.new()
	rx.compile("draw_(line|polyline|arc|multiline)\\s*\\([^\\n]*,\\s*true\\s*\\)")
	for script_path: String in OWNED_SCRIPTS:
		var src := FileAccess.get_file_as_string(script_path)
		_check(not src.is_empty(), "source readable: " + script_path)
		var m := rx.search(src)
		_check(m == null, "zero GLES3 AA-line calls in " + script_path)
		var aa_assign := RegEx.new()
		aa_assign.compile("antialiased\\s*=\\s*true")
		_check(aa_assign.search(src) == null, "zero explicit AA-enabled assignments in " + script_path)


static func _tri_area2(a: Vector2, b: Vector2, c: Vector2) -> float:
	return (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)


static func _segments_cross(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> bool:
	var ab := b - a
	var cd := d - c
	var denom := ab.x * cd.y - ab.y * cd.x
	if absf(denom) <= 0.00001:
		return false
	var ac := c - a
	var t := (ac.x * cd.y - ac.y * cd.x) / denom
	var u := (ac.x * ab.y - ac.y * ab.x) / denom
	return t > 0.001 and t < 0.999 and u > 0.001 and u < 0.999


static func _is_simple_consistent_polygon(pts: PackedVector2Array, tri_indices: PackedInt32Array) -> bool:
	var n := pts.size()
	if n < 3 or tri_indices.size() < 3 or tri_indices.size() % 3 != 0:
		return false
	var expected_sign := 0.0
	for k in range(0, tri_indices.size(), 3):
		var a2 := _tri_area2(pts[tri_indices[k]], pts[tri_indices[k + 1]], pts[tri_indices[k + 2]])
		if not is_finite(a2) or absf(a2) <= 0.5:
			return false
		var s := signf(a2)
		if expected_sign == 0.0:
			expected_sign = s
		elif s != expected_sign:
			return false
	for i in n:
		var a := pts[i]
		var b := pts[(i + 1) % n]
		for j in range(i + 2, n):
			if i == 0 and j == n - 1:
				continue
			if _segments_cross(a, b, pts[j], pts[(j + 1) % n]):
				return false
	return not Geometry2D.triangulate_polygon(pts).is_empty()


func _verify_pendant_polygon_winding() -> void:
	# Verify salt_archive Gothic cusp pentagon (first 5 vertices / 3 triangles emitted by
	# _draw_pendant_craft_finial) and swallowtail ribbon maintain strictly same-sign triangle
	# signed areas with zero self-intersection across the entire [-0.34, +0.34] sway sweep.
	var frame := FOREGROUND.new()
	frame.theme_id = "salt_archive"
	var prof: Dictionary = frame.silhouette_craft_profile("salt_archive")
	var cusp_ok := true
	var swallowtail_ok := true
	for step in 17:
		var sway := lerpf(-0.34, 0.34, float(step) / 16.0)
		FOREGROUND._b_clear()
		frame._draw_pendant_craft_finial(Vector2(120.0, 40.0), 84.0, sway, 0.5, 0.5, 0.9, prof)
		if FOREGROUND._b_pts.size() < 5 or FOREGROUND._b_idx.size() < 9:
			cusp_ok = false
			break
		var cusp_pts := PackedVector2Array([
			FOREGROUND._b_pts[0],
			FOREGROUND._b_pts[1],
			FOREGROUND._b_pts[2],
			FOREGROUND._b_pts[3],
			FOREGROUND._b_pts[4],
		])
		var cusp_idx := PackedInt32Array()
		for k in 9:
			cusp_idx.append(FOREGROUND._b_idx[k])
		if not _is_simple_consistent_polygon(cusp_pts, cusp_idx):
			cusp_ok = false
			break
		# Locate the 5-vertex swallowtail fan emitted at the end_pt (index pattern base, base+1, base+3, base+1, base+2, base+3, base, base+3, base+4).
		var found_swallowtail := false
		var idx := FOREGROUND._b_idx
		var pts := FOREGROUND._b_pts
		for k in range(0, idx.size() - 8, 3):
			var b := idx[k]
			if idx[k + 1] == b + 1 and idx[k + 2] == b + 3 \
				and idx[k + 3] == b + 1 and idx[k + 4] == b + 2 and idx[k + 5] == b + 3 \
				and idx[k + 6] == b and idx[k + 7] == b + 3 and idx[k + 8] == b + 4:
				var sw_pts := PackedVector2Array([pts[b], pts[b + 1], pts[b + 2], pts[b + 3], pts[b + 4]])
				var sw_idx := PackedInt32Array([0, 1, 3, 1, 2, 3, 0, 3, 4])
				found_swallowtail = true
				if not _is_simple_consistent_polygon(sw_pts, sw_idx):
					swallowtail_ok = false
				break
		if not found_swallowtail or not swallowtail_ok:
			swallowtail_ok = false
			break
	FOREGROUND._b_clear()
	_check(cusp_ok, "salt_archive pendant Gothic cusp pentagon keeps same-sign non-self-intersecting winding across [-0.34, +0.34] sway")
	_check(swallowtail_ok, "salt_archive pendant swallowtail ribbon keeps same-sign non-self-intersecting winding across [-0.34, +0.34] sway")

	# Also audit every _b_pent fan emitted across all 6 biome finials over full sway sweep.
	var all_pents_ok := true
	for theme_id: String in ALL_THEMES:
		frame.theme_id = theme_id
		var tprof: Dictionary = frame.silhouette_craft_profile(theme_id)
		for sway: float in [-0.34, -0.17, 0.0, 0.17, 0.34]:
			FOREGROUND._b_clear()
			frame._draw_pendant_craft_finial(Vector2(120.0, 40.0), 84.0, sway, 0.5, 0.5, 0.9, tprof)
			var idx := FOREGROUND._b_idx
			var pts := FOREGROUND._b_pts
			for k in range(0, idx.size() - 8, 3):
				var b := idx[k]
				if idx[k + 1] == b + 1 and idx[k + 2] == b + 2 \
					and idx[k + 3] == b and idx[k + 4] == b + 2 and idx[k + 5] == b + 3 \
					and idx[k + 6] == b and idx[k + 7] == b + 3 and idx[k + 8] == b + 4:
					var p_pts := PackedVector2Array([pts[b], pts[b + 1], pts[b + 2], pts[b + 3], pts[b + 4]])
					var p_idx := PackedInt32Array([0, 1, 2, 0, 2, 3, 0, 3, 4])
					if not _is_simple_consistent_polygon(p_pts, p_idx):
						all_pents_ok = false
						break
			if not all_pents_ok:
				break
		if not all_pents_ok:
			break
	FOREGROUND._b_clear()
	frame.free()
	_check(all_pents_ok, "all 6 biome pendant finials emit strictly same-sign non-self-intersecting pentagons across full sway range")


func _verify_six_biome_lighting_glints_and_corona() -> void:
	_check(ATMOS.FAR_MOTES_Z == -81 and ATMOS.MID_RAYS_Z == -6 and ATMOS.FORE_GLOW_Z == 14,
		"WorldLightingAtmosphere preserves exact z-layer constants (-81, -6, 14)")
	_check(is_equal_approx(ATMOS.FORE_KISS_RATIO, 0.22)
		and ATMOS.HIT_FLASH_SLOTS == 8
		and is_equal_approx(ATMOS.HIT_FLASH_DURATION, 0.09)
		and is_equal_approx(ATMOS.HIT_FLASH_RADIUS, 96.0),
		"WorldLightingAtmosphere preserves FORE_KISS_RATIO=0.22 and 8-slot 90ms/96px hit-flash constants")

	var host := StubHost.new()
	root.add_child(host)
	var region_root := Node2D.new()
	region_root.name = "RegionRoot"
	region_root.set_meta(LEVEL_HOST.META, host)
	host.region_root = region_root
	host.add_child(region_root)

	var cam := Camera2D.new()
	cam.enabled = true
	cam.position_smoothing_enabled = false
	cam.global_position = Vector2(640.0, 320.0)
	host.add_child(cam)
	cam.make_current()
	cam.force_update_scroll()
	await process_frame

	var seen_glints: Dictionary = {}
	for theme_id: String in ALL_THEMES:
		DECORATIVE_MOTION.enabled = true
		host.active_overlay = ""
		host.cave_world.fog.visible = false
		host.player.set_meta("accessibility", {"flash_enabled": true})

		var atmos := ATMOS.new()
		var chapter := {
			"id": "r15_lit_" + theme_id,
			"map_rooms": [
				{"id": "hall_west", "layout_rect": [0.0, 0.0, 1600.0, 640.0], "visibility": "normal"},
				{"id": "hall_dark", "layout_rect": [1800.0, 0.0, 900.0, 640.0], "visibility": "dark"},
			],
			"save_points": [
				{"id": "sp_a", "position": [420.0, 460.0], "hidden": false},
			],
		}
		atmos.configure(theme_id, chapter)
		region_root.add_child(atmos)

		_check(atmos.theme_id == theme_id, theme_id + " configures WorldLightingAtmosphere theme_id")
		_check(atmos.mote_glint_style() == String(EXPECTED_GLINT_STYLES[theme_id]),
			theme_id + " resolves expected biome mote glint style " + atmos.mote_glint_style())
		seen_glints[atmos.mote_glint_style()] = true

		_check(atmos.far_motes_node != null and not atmos.far_motes_node.z_as_relative and atmos.far_motes_node.z_index == -81,
			theme_id + " AtmosphereMotesFar z=-81")
		_check(atmos.mid_rays_node != null and not atmos.mid_rays_node.z_as_relative and atmos.mid_rays_node.z_index == -6,
			theme_id + " GodRaysMid z=-6")
		_check(atmos.fore_glow_node != null and not atmos.fore_glow_node.z_as_relative and atmos.fore_glow_node.z_index == 14,
			theme_id + " AtmosphereGlowFore z=14")
		_check(atmos.shafts.size() >= 3, theme_id + " builds deterministic shafts only for non-dark rooms")

		var s0: Dictionary = atmos.shafts[0]
		var shaft_mid: Vector2 = (s0.top_center as Vector2).lerp(s0.bot_center as Vector2, 0.5)
		_check(atmos.shaft_illumination_at(shaft_mid) > 0.35,
			theme_id + " shaft_illumination_at inside shaft center > 0.35")
		_check(is_zero_approx(atmos.shaft_illumination_at(Vector2(-8000.0, -8000.0))),
			theme_id + " shaft_illumination_at far outside shafts == 0.0")

		# Step decorative motion & flush draw so bokeh shaft glints execute.
		atmos._process(0.05)
		await _flush_draw()
		_check(atmos.last_mote_glint_count() > 0,
			theme_id + " draws biome-signature shaft glints for motes crossing God-Rays (count=%d)" % atmos.last_mote_glint_count())

		# Verify 8-slot combat hit-flash ring buffer + ivory-gold corona & cross-axis lens gleam.
		var p0: Dictionary = atmos.hit_flash_corona_profile(0.0)
		var p_mid: Dictionary = atmos.hit_flash_corona_profile(0.045)
		_check(float(p0.outer_radius) > 60.0 and float(p0.core_radius) > 12.0 and float(p0.core_radius) < float(p0.outer_radius)
			and float(p0.core_alpha) > 0.50 and float(p0.gleam_half_len) > 30.0 and float(p0.gleam_alpha) > 0.30,
			theme_id + " hit-flash corona profile includes ivory-gold core and cross-axis gleam")
		_check(float(p_mid.core_alpha) < float(p0.core_alpha) and float(p_mid.gleam_alpha) < float(p0.gleam_alpha),
			theme_id + " hit-flash corona decays cleanly over 90ms window")

		for k in 10:
			atmos.emit_hit_light(Vector2(360.0 + float(k) * 42.0, 280.0))
		_check(atmos.active_hit_light_count() == 8, theme_id + " ring buffer caps active hit flashes at 8 slots")
		atmos._process(0.016)
		await _flush_draw()
		_check(atmos.last_hit_corona_count() == 8, theme_id + " renders all 8 visible hit-flash coronas")

		# Expire flashes naturally after 90ms.
		for _step in 4:
			atmos._process(0.03)
		await _flush_draw()
		_check(atmos.active_hit_light_count() == 0 and atmos.last_hit_corona_count() == 0,
			theme_id + " expires hit-flash coronas to 0 after 90ms")

		# Viewport culling skips offscreen hit-flash coronas.
		atmos.emit_hit_light(Vector2(9000.0, 9000.0))
		atmos._process(0.016)
		await _flush_draw()
		_check(atmos.active_hit_light_count() == 1 and atmos.last_hit_corona_count() == 0,
			theme_id + " viewport culling skips offscreen hit-flash coronas")

		# Reduced-flash gating suppresses hit flashes & cross-axis lens gleam immediately.
		atmos.emit_hit_light(Vector2(640.0, 300.0))
		host.player.set_meta("accessibility", {"flash_enabled": false})
		atmos._process(0.016)
		await _flush_draw()
		var p_red: Dictionary = atmos.hit_flash_corona_profile(0.0)
		_check(atmos.active_hit_light_count() == 0 and atmos.last_hit_corona_count() == 0
			and is_zero_approx(float(p_red.core_alpha)) and is_zero_approx(float(p_red.gleam_alpha)),
			theme_id + " flash_enabled=false suppresses hit-flash coronas and cross-axis gleam")
		host.player.set_meta("accessibility", {"flash_enabled": true})

		# CaveSight dark-room suppression suppresses God-Rays, far motes, and shaft glints.
		host.cave_world.fog.visible = true
		atmos._process(0.03)
		await _flush_draw()
		_check(atmos.dark_room_suppressed and is_zero_approx(atmos.shaft_illumination_at(shaft_mid))
			and atmos.last_far_glint_count() == 0 and atmos.last_near_glint_count() == 0,
			theme_id + " CaveSight dark-room fog suppresses shafts and bokeh shaft glints")
		host.cave_world.fog.visible = false

		# DECORATIVE_MOTION freeze contract holds elapsed constant.
		atmos._process(0.04)
		var frozen_t := atmos.elapsed
		DECORATIVE_MOTION.enabled = false
		atmos._process(0.08)
		_check(is_equal_approx(atmos.elapsed, frozen_t),
			theme_id + " DECORATIVE_MOTION=false freezes WorldLightingAtmosphere clock")
		DECORATIVE_MOTION.enabled = true

		region_root.remove_child(atmos)
		atmos.free()

	_check(seen_glints.size() == 6, "all 6 biomes define distinct volumetric bokeh glint styles")
	host.queue_free()
	await process_frame


func _verify_six_biome_foreground_frame_and_pendants() -> void:
	_check(FOREGROUND.FOREGROUND_Z == 18 and FOREGROUND.VIGNETTE_Z == 24,
		"WorldForegroundFrame preserves FOREGROUND_Z=18 and VIGNETTE_Z=24")
	_check(is_equal_approx(FOREGROUND.EDGE_RETREAT_DISTANCE_PX, 135.0)
		and is_equal_approx(FOREGROUND.CORE_BASE_ALPHA, 0.90)
		and is_equal_approx(FOREGROUND.CORE_RETREAT_ALPHA, 0.20),
		"WorldForegroundFrame preserves 135px retreat distance and 0.90/0.20 alphas")
	_check(FOREGROUND.PENDANT_PARALLAX_BANDS.size() == 4
		and is_equal_approx(float(FOREGROUND.PENDANT_PARALLAX_BANDS[0]), 1.48)
		and is_equal_approx(float(FOREGROUND.PENDANT_PARALLAX_BANDS[3]), 1.58),
		"WorldForegroundFrame preserves 4-band PENDANT_PARALLAX_BANDS 1.48x-1.58x")

	var host := StubHost.new()
	root.add_child(host)
	var region_root := Node2D.new()
	region_root.name = "RegionRoot"
	region_root.set_meta(LEVEL_HOST.META, host)
	host.region_root = region_root
	host.add_child(region_root)

	var cam := Camera2D.new()
	cam.enabled = true
	cam.position_smoothing_enabled = false
	cam.global_position = Vector2(960.0, 270.0)
	host.add_child(cam)
	cam.make_current()
	cam.force_update_scroll()
	await process_frame

	var seen_top: Dictionary = {}
	var seen_bot: Dictionary = {}
	var seen_pend: Dictionary = {}
	for theme_id: String in ALL_THEMES:
		INK_ART.reset_diagnostics()
		DECORATIVE_MOTION.enabled = true
		host.active_overlay = ""
		host.player.ui_input_locked = false
		host.player.velocity = Vector2.ZERO
		cam.global_position = Vector2(960.0, 270.0)
		cam.force_update_scroll()
		await process_frame

		var inv := root.get_canvas_transform().affine_inverse()
		var vis := root.get_visible_rect()
		host.player.global_position = inv * (vis.position + vis.size * 0.5)

		var frame := FOREGROUND.new()
		frame.configure(theme_id, {"id": "r15_fg_" + theme_id, "world": {"width": 4096.0, "height": 720.0}})
		region_root.add_child(frame)

		var frame_node: Node = frame
		_check((frame_node is Node2D) and not (frame_node is Parallax2D) and not (frame_node is CanvasLayer),
			theme_id + " WorldForegroundFrame stays plain Node2D (never CanvasLayer or Parallax2D)")
		_check(not frame.z_as_relative and frame.z_index == 18
			and frame.vignette_node != null and not frame.vignette_node.z_as_relative and frame.vignette_node.z_index == 24
			and not _has_collider_or_particle(frame),
			theme_id + " WorldForegroundFrame keeps z=18, StageVignette z=24, zero colliders/particles")

		var prof: Dictionary = frame.silhouette_craft_profile()
		seen_top[String(prof.get("top", ""))] = true
		seen_bot[String(prof.get("bottom", ""))] = true
		seen_pend[String(prof.get("pendant", ""))] = true

		frame.sync_camera_frame(0.06)
		await _flush_draw()
		_check(frame.visible_top_motif_count() >= 4 and frame.visible_bottom_motif_count() >= 4,
			theme_id + " draws biome top and bottom architectural silhouettes across viewport")
		_check(frame.visible_pendant_count() >= 3
			and frame.visible_pendant_craft_count() == frame.visible_pendant_count()
			and frame.max_pendant_sway_rad() > 0.005
			and int(INK_ART.biome_pass_records.get("pendant:" + theme_id, 0)) >= 3,
			theme_id + " draws swaying pendants with biome craft finials and INK_ART pass records")
		_check(is_equal_approx(frame.top_edge_alpha, 0.90) and is_equal_approx(frame.bottom_edge_alpha, 0.90),
			theme_id + " centered player preserves 0.90 foreground alpha")

		# Edge retreat (<135px top / bottom).
		host.player.global_position = inv * (vis.position + Vector2(vis.size.x * 0.5, 20.0)) + Vector2(0.0, 56.0)
		frame.sync_camera_frame(0.0)
		_check(is_equal_approx(frame.top_edge_alpha, 0.20) and is_equal_approx(frame.bottom_edge_alpha, 0.90),
			theme_id + " player near top edge retreats top alpha to 0.20")
		host.player.global_position = inv * (vis.position + Vector2(vis.size.x * 0.5, vis.size.y - 16.0))
		frame.sync_camera_frame(0.0)
		_check(is_equal_approx(frame.bottom_edge_alpha, 0.20) and is_equal_approx(frame.top_edge_alpha, 0.90),
			theme_id + " player near bottom edge retreats bottom alpha to 0.20")

		# DECORATIVE_MOTION freeze holds pendant elapsed and zeroes sway.
		var t_before := frame.pendant_elapsed()
		DECORATIVE_MOTION.enabled = false
		frame.sync_camera_frame(0.06)
		await _flush_draw()
		_check(is_equal_approx(frame.pendant_elapsed(), t_before) and is_zero_approx(frame.max_pendant_sway_rad()),
			theme_id + " DECORATIVE_MOTION=false freezes pendant clock and zeroes sway")
		DECORATIVE_MOTION.enabled = true

		# Float32 large-coordinate local transform safety.
		cam.global_position = Vector2(260000.0, 270.0)
		cam.force_update_scroll()
		await process_frame
		frame.sync_camera_frame(0.04)
		await _flush_draw()
		_check(frame.visible_pendant_count() >= 2,
			theme_id + " renders cleanly at large world X without polygon triangulation failures")

		region_root.remove_child(frame)
		frame.free()

	_check(seen_top.size() == 6 and seen_bot.size() == 6 and seen_pend.size() == 6,
		"all 6 biomes define distinct top, bottom, and pendant foreground silhouette profiles")
	host.queue_free()
	await process_frame


func _verify_six_biome_platform_architectural_craft() -> void:
	_check(PLATFORM_CRAFT.CRAFT_STYLES.size() == 6 and PLATFORM_CRAFT.PALETTES.size() == 6,
		"PlatformArchitecturalCraft preserves exact 6 CRAFT_STYLES and PALETTES keys")
	for theme_id: String in ALL_THEMES:
		_check(String(PLATFORM_CRAFT.CRAFT_STYLES.get(theme_id, "")) == String(EXPECTED_CRAFT_STYLES[theme_id]),
			theme_id + " preserves exact CRAFT_STYLES value")
		var pal: Dictionary = PLATFORM_CRAFT.PALETTES.get(theme_id, {})
		_check(pal.has("ink") and pal.has("lip") and pal.has("highlight")
			and pal.has("trim") and pal.has("trim_hi") and pal.has("pendant") and pal.has("accent"),
			theme_id + " preserves all 7 PALETTES color keys")

	var stage := Node2D.new()
	stage.position = Vector2(480.0, 280.0)
	root.add_child(stage)

	var seen_sigs: Dictionary = {}
	for idx in ALL_THEMES.size():
		var theme_id: String = ALL_THEMES[idx]
		var solid_host := Node2D.new()
		solid_host.position = Vector2(0.0, float(idx) * 28.0 - 80.0)
		stage.add_child(solid_host)
		var solid := PLATFORM_CRAFT.attach(
			solid_host, theme_id, "plat_solid_" + theme_id, Vector2(280.0, 64.0),
			"stone_floor", false, PackedFloat32Array([-72.0, 0.0, 72.0]), 32.0
		)
		var solid_node: Node = solid
		_check((solid_node is Node2D) and not (solid_node is Polygon2D)
			and solid.get_child_count() == 0 and solid.z_index == -1,
			theme_id + " solid PlatformArchitecturalCraft has zero children, zero Polygon2D, z=-1")
		_check(solid.craft_style() == String(EXPECTED_CRAFT_STYLES[theme_id])
			and solid.craft_detail_signature() == String(EXPECTED_CRAFT_SIGNATURES[theme_id])
			and solid.has_double_bevel_keystones()
			and solid.under_lip_molding_depth() > 6.0,
			theme_id + " exposes R15 double-bevel keystones, deeper under-lip molding, and biome detail signature")
		seen_sigs[solid.craft_detail_signature()] = true

		# Strict vertical clearance bound under corbel haunches (<= minf(h * 0.66, 17.0) + 10.5 == 27.5).
		var drop_bound: float = solid.max_pendant_drop()
		_check(drop_bound > 0.0 and drop_bound <= 27.5 + 0.001,
			theme_id + " solid platform corbel pendant clearance stays strictly <= 27.5px (%.2f)" % drop_bound)

		# Narrow solid, one-way deck, and vertical barrier must have 0 pendant drop.
		var narrow_host := Node2D.new()
		stage.add_child(narrow_host)
		var narrow := PLATFORM_CRAFT.attach(
			narrow_host, theme_id, "plat_narrow_" + theme_id, Vector2(60.0, 24.0),
			"stone_floor", false, PackedFloat32Array(), 12.0
		)
		var one_way_host := Node2D.new()
		stage.add_child(one_way_host)
		var one_way_craft := PLATFORM_CRAFT.attach(
			one_way_host, theme_id, "plat_ow_" + theme_id, Vector2(210.0, 18.0),
			"wood_plank", true, PackedFloat32Array([-32.0, 32.0]), 9.0
		)
		var wall_host := Node2D.new()
		stage.add_child(wall_host)
		var wall_craft := PLATFORM_CRAFT.attach(
			wall_host, theme_id, "plat_wall_" + theme_id, Vector2(44.0, 160.0),
			"stone_wall", false, PackedFloat32Array(), 80.0
		)
		_check(is_zero_approx(narrow.max_pendant_drop())
			and is_zero_approx(one_way_craft.max_pendant_drop())
			and is_zero_approx(wall_craft.max_pendant_drop())
			and wall_craft.is_vertical_barrier()
			and is_zero_approx(one_way_craft.under_lip_molding_depth())
			and is_zero_approx(wall_craft.under_lip_molding_depth()),
			theme_id + " narrow, one-way, and vertical barrier platforms preserve zero corbel drop")

		await _flush_draw()
		solid_host.queue_free()
		narrow_host.queue_free()
		one_way_host.queue_free()
		wall_host.queue_free()
		await process_frame

	_check(seen_sigs.size() == 6, "all 6 biomes define distinct PlatformArchitecturalCraft detail signatures")
	stage.queue_free()
	await process_frame


func _verify_live_first_court_integration() -> void:
	var scene: Node = load("res://scenes/Main.tscn").instantiate()
	scene.config_path = "res://data/demo_ch01_moss_bell_court.json"
	root.add_child(scene)
	await preload("res://scripts/world_ready_validation_helper.gd").wait_for(scene)
	if is_instance_valid(scene.player):
		scene.player.set_physics_process(false)
	for enemy in get_nodes_in_group("enemy"):
		if is_instance_valid(enemy):
			enemy.set_physics_process(false)
	await process_frame

	var region_host := LEVEL_HOST.region_parent(scene)
	var atmos := region_host.get_node_or_null("WorldLightingAtmosphere") as Node2D if is_instance_valid(region_host) else null
	var frame_raw: Node = region_host.get_node_or_null("WorldForegroundFrame") if is_instance_valid(region_host) else null
	var frame := frame_raw as Node2D
	_check(atmos != null and atmos.mote_glint_style() == "bell_pollen_ring" and atmos.shafts.size() > 0,
		"live ch01 mounts WorldLightingAtmosphere with bell_pollen_ring glint style and shafts")
	_check(frame_raw != null and (frame_raw is Node2D) and not (frame_raw is Parallax2D) and not (frame_raw is CanvasLayer) and frame.z_index == 18,
		"live ch01 mounts plain-Node2D WorldForegroundFrame at z=18")

	if atmos != null and frame != null:
		DECORATIVE_MOTION.enabled = true
		if is_instance_valid(scene.player):
			var acc_copy: Dictionary = {}
			if scene.player.has_meta("accessibility") and scene.player.get_meta("accessibility") is Dictionary:
				acc_copy = (scene.player.get_meta("accessibility") as Dictionary).duplicate()
			acc_copy["flash_enabled"] = true
			scene.player.set_meta("accessibility", acc_copy)
		await process_frame
		atmos._process(0.016)
		var p_local: Vector2 = atmos._view_rect.get_center() if atmos._has_view else Vector2(400.0, 300.0)
		atmos.emit_hit_light(p_local)
		atmos.set_process(false)
		atmos.fore_glow_node.queue_redraw()
		frame.sync_camera_frame(0.05)
		await _flush_draw()
		atmos.set_process(true)
		_check(atmos.last_hit_corona_count() >= 1,
			"live ch01 draws combat hit-flash corona cleanly (count=%d active=%d reduced=%s)" % [
				atmos.last_hit_corona_count(), atmos.active_hit_light_count(), str(atmos._reduced_flash)
			])
		_check(frame.visible_top_motif_count() > 0 and frame.visible_pendant_craft_count() >= 2,
			"live ch01 draws foreground architectural silhouettes and swaying pendant finials")

	var craft_count := 0
	var craft_ok := true
	if is_instance_valid(region_host):
		var stack: Array[Node] = [region_host]
		while not stack.is_empty():
			var cur: Node = stack.pop_back()
			if String(cur.name) == "PlatformArchitecturalCraft":
				craft_count += 1
				if cur.get_child_count() != 0 or (cur is Polygon2D) or not cur.has_double_bevel_keystones():
					craft_ok = false
			for ch in cur.get_children():
				stack.append(ch)
	_check(craft_count > 0 and craft_ok,
		"live ch01 mounts zero-child, zero-Polygon2D PlatformArchitecturalCraft nodes (%d checked)" % craft_count)

	# Leak-free audio & scene teardown required under OpenGL3 --verbose.
	if scene.has_method("_release_region_audio"):
		scene._release_region_audio()
	AUDIO_RETIREMENT.retire_tree(scene)
	if "_stream_cache" in AUDIO_DIRECTOR:
		AUDIO_DIRECTOR._stream_cache.clear()
	if "_npc_voice_cache" in AUDIO_DIRECTOR:
		AUDIO_DIRECTOR._npc_voice_cache.clear()
	scene.queue_free()
	for _f in 4:
		await process_frame
	var drained: bool = await AUDIO_RETIREMENT.drain(self, 1500)
	_check(drained, "live Main scene audio retires cleanly with zero leaks")
