extends SceneTree
## Validation suite for Wave R17-4:
##   1. PlatformStructuralSupports (z_index = -7, set_process(false)):
##      Six-biome architectural craft + unified RenderingServer.canvas_item_add_triangle_array
##      batching (<= 4 GL draw calls per full region, 0 antialiased=true, off-spawn visibility).
##   2. CaveVerticalWallDressing (z_index = 13, set_process(false)):
##      Six-biome beveled ashlar quoins, riveted plates, archive book-niche pilasters,
##      gnarled root-bark runners, obsidian prism cleats, and bone-silver spire ribs
##      batched into <= 4 GL draw calls per full region (0 viewport culling traps).
##   3. RitualSetpieces:
##      Zero competitor-IP wording, zero antialiased=true, Bell Shrine repose craft
##      (chamber halo, bronze bell-glyph filigree, tallow-gold harmonic rings, memory echo
##      threads, crimson-silk filament motes), exact 1.08x -> 1.0x camera zoom return,
##      DECORATIVE_MOTION.enabled freeze & dirty/transient redraw safety, and flash_enabled gating.

const SUPPORTS := preload("res://scripts/platform_structural_supports.gd")
const WALL_DRESSING := preload("res://scripts/cave_vertical_wall_dressing.gd")
const RITUALS := preload("res://scripts/ritual_setpieces.gd")
const INK_ART := preload("res://scripts/world_structural_ink_art.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const AUDIO_RETIRE := preload("res://scripts/audio_retirement.gd")
const AUDIO_DIRECTOR := preload("res://scripts/audio_director.gd")

const SAVE_PATH := "user://r17_world_supports_walls_ritual_validation.json"

const CHAPTER_FILES := [
	{"path": "res://data/demo_ch01_moss_bell_court.json", "theme": "moss_cavern"},
	{"path": "res://data/demo_ch02_rain_foundry_canal.json", "theme": "rain_foundry"},
	{"path": "res://data/demo_ch03_saltwhite_archive.json", "theme": "salt_archive"},
	{"path": "res://data/demo_ch04_broken_string_greenhouse.json", "theme": "string_greenhouse"},
	{"path": "res://data/demo_ch05_obsidian_pilgrim_road.json", "theme": "obsidian_pilgrim"},
	{"path": "res://data/demo_ch06_silent_crown_core.json", "theme": "silent_crown"},
]

const FORBIDDEN_TERMS := [
	"silk" + "song",
	"hollow " + "knight",
	"hor" + "net",
	"shak" + "ra",
	"bell" + "hart",
	"god" + "home",
	"phar" + "loom",
	"team " + "cherry",
	"丝之" + "歌",
	"空洞" + "骑士",
]

var checks := 0
var failures: Array[String] = []


class FixtureHost extends Node2D:
	var config: Dictionary = {}
	var theme_name := "moss_cavern"
	var world_width := 8192.0

	func _art_theme_id() -> String:
		return theme_name


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		push_error("R17_WORLD_SUPPORTS_FAIL: " + label)


func _frames(count: int = 2) -> void:
	for _i in count:
		await physics_frame
		await process_frame


func _render_wait(count: int = 2) -> void:
	for _i in count:
		await process_frame
		if DisplayServer.get_name() != "headless":
			RenderingServer.force_draw(false)


func _has_collision_or_particle(node: Node) -> bool:
	if node is CollisionObject2D or node is CollisionShape2D or node is CollisionPolygon2D or node is GPUParticles2D or node is CPUParticles2D:
		return true
	for child in node.get_children():
		if _has_collision_or_particle(child):
			return true
	return false


func _cleanup_save_files() -> void:
	for suffix in ["", ".bak", ".tmp"]:
		var global_path := ProjectSettings.globalize_path(SAVE_PATH + suffix)
		if FileAccess.file_exists(global_path):
			DirAccess.remove_absolute(global_path)


func _release_inputs() -> void:
	for act in ["move_left", "move_right", "jump", "dash", "attack", "interact", "close_overlay"]:
		if InputMap.has_action(act) and Input.is_action_pressed(act):
			Input.action_release(act)


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	root.size = Vector2i(1280, 720)
	_cleanup_save_files()

	_validate_source_cleanliness()
	await _validate_six_chapter_batching_and_offspawn_visibility()
	await _validate_six_biome_all_support_kinds_and_real_gl_draw_calls()
	await _validate_rituals_repose_reduced_motion_and_flash_gating()

	_release_inputs()
	_cleanup_save_files()
	await _frames(3)
	AUDIO_DIRECTOR._stream_cache.clear()
	AUDIO_DIRECTOR._npc_voice_cache.clear()
	await AUDIO_RETIRE.drain(self)

	if not failures.is_empty():
		print("R17_WORLD_SUPPORTS_WALLS_RITUAL_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures.size()])
		quit(1)
		return
	print("R17_WORLD_SUPPORTS_WALLS_RITUAL_VALIDATION_PASS checks=%d failures=0" % checks)
	quit(0)


func _validate_source_cleanliness() -> void:
	var owned_scripts := [
		"res://scripts/platform_structural_supports.gd",
		"res://scripts/cave_vertical_wall_dressing.gd",
		"res://scripts/ritual_setpieces.gd",
	]
	var aa_regex := RegEx.new()
	aa_regex.compile(r"draw_(?:line|polyline|arc)\([^\n]*,\s*true\s*\)")

	for spath in owned_scripts:
		var raw := FileAccess.get_file_as_string(spath)
		_check(not raw.is_empty(), "%s readable on disk" % spath)
		var low := raw.to_lower()
		var found_ip := ""
		for term in FORBIDDEN_TERMS:
			if low.contains(term):
				found_ip = term
				break
		_check(found_ip.is_empty(), "%s has zero competitor-IP terms (found='%s')" % [spath, found_ip])
		_check(aa_regex.search(raw) == null and not raw.contains("antialiased = true"),
			"%s has zero antialiased=true draw calls" % spath)

	var sup_src := FileAccess.get_file_as_string("res://scripts/platform_structural_supports.gd")
	var wall_src := FileAccess.get_file_as_string("res://scripts/cave_vertical_wall_dressing.gd")
	_check(sup_src.contains("canvas_item_add_triangle_array"),
		"platform_structural_supports.gd uses RenderingServer.canvas_item_add_triangle_array batcher")
	_check(wall_src.contains("canvas_item_add_triangle_array"),
		"cave_vertical_wall_dressing.gd uses RenderingServer.canvas_item_add_triangle_array batcher")


func _validate_six_chapter_batching_and_offspawn_visibility() -> void:
	var prev_motion := MOTION.enabled
	MOTION.enabled = false

	for ch in CHAPTER_FILES:
		var json_text := FileAccess.get_file_as_string(String(ch.path))
		var parsed: Variant = JSON.parse_string(json_text)
		_check(parsed is Dictionary, "%s parses as valid chapter config" % String(ch.path))
		if not (parsed is Dictionary):
			continue
		var cfg := parsed as Dictionary
		var theme_name := String(ch.theme)

		var host := FixtureHost.new()
		host.theme_name = theme_name
		host.config = cfg
		host.world_width = float(cfg.get("world_width", 8192.0))
		root.add_child(host)

		var cam := Camera2D.new()
		cam.position = Vector2(640.0, 360.0)
		host.add_child(cam)
		cam.make_current()

		var supports := SUPPORTS.new()
		host.add_child(supports)
		supports.configure(host)

		var walls := WALL_DRESSING.new()
		host.add_child(walls)
		walls.configure(host)

		await _render_wait(2)

		_check(supports.z_index == -7 and supports.get_child_count() == 0 and not _has_collision_or_particle(supports),
			"%s PlatformStructuralSupports stays at z=-7 with zero children/colliders" % theme_name)
		_check(not supports.is_processing() and not supports.is_physics_processing(),
			"%s PlatformStructuralSupports keeps set_process(false) after static batch build" % theme_name)
		_check(supports.support_count() > 0 and supports.unanchored_count() == 0,
			"%s PlatformStructuralSupports anchors 100%% of independent platforms (count=%d)" % [theme_name, supports.support_count()])
		_check(supports.last_draw_call_count >= 1 and supports.last_draw_call_count <= 4 and supports.last_triangle_count >= 100,
			"%s PlatformStructuralSupports batches entire region into <= 4 draw calls (calls=%d tris=%d)" % [theme_name, supports.last_draw_call_count, supports.last_triangle_count])

		_check(walls.z_index == 13 and walls.get_child_count() == 0 and not _has_collision_or_particle(walls),
			"%s CaveVerticalWallDressing stays at z=13 with zero children/colliders" % theme_name)
		_check(not walls.is_processing() and not walls.is_physics_processing(),
			"%s CaveVerticalWallDressing keeps set_process(false) after static batch build" % theme_name)
		_check(walls.edge_count() > 0,
			"%s CaveVerticalWallDressing extracts exposed vertical wall cuts (edges=%d)" % [theme_name, walls.edge_count()])
		_check(walls.last_draw_call_count >= 1 and walls.last_draw_call_count <= 4 and walls.last_triangle_count >= 100,
			"%s CaveVerticalWallDressing batches entire region into <= 4 draw calls (calls=%d tris=%d)" % [theme_name, walls.last_draw_call_count, walls.last_triangle_count])

		# Move camera far into off-spawn territory under reduced-motion -> static batch stays intact across full map!
		var far_x := maxf(1800.0, host.world_width * 0.72)
		cam.position = Vector2(far_x, 900.0)
		await _render_wait(1)
		_check(supports.last_draw_call_count >= 1 and supports.last_draw_call_count <= 4
			and walls.last_draw_call_count >= 1 and walls.last_draw_call_count <= 4,
			"%s off-spawn camera jump under reduced-motion preserves full-region batched supports & walls" % theme_name)

		host.queue_free()
		await _frames(1)

	MOTION.enabled = prev_motion


func _validate_six_biome_all_support_kinds_and_real_gl_draw_calls() -> void:
	var real_gl := DisplayServer.get_name() != "headless"
	INK_ART.reset_diagnostics()

	var host := FixtureHost.new()
	host.world_width = 1600.0
	host.config = {
		"id": "r17_4_all_kinds_fixture",
		"cave_world": {
			"solid_rects": [
				[40, 80, 60, 440],     # Left wall for wall_corbel & right-facing vertical edge
				[340, 440, 220, 60],   # Lower floor for floor_pier
				[600, 40, 220, 50],    # Ceiling for ceiling_hanger
				[1260, 80, 60, 440],   # Right wall for left-facing vertical edge (>190px from p_shaft)
			]
		},
		"terrain": [],
		"platforms": [
			{"id": "p_corbel", "rect": [112, 220, 120, 24], "material": "moss_stone", "collision_role": "floor"},
			{"id": "p_pier", "rect": [370, 280, 160, 24], "material": "moss_stone", "collision_role": "floor"},
			{"id": "p_hanger", "rect": [630, 210, 160, 20], "material": "bronze_bridge", "collision_role": "one_way"},
			{"id": "p_shaft", "rect": [860, 340, 120, 20], "material": "bronze_bridge", "collision_role": "floor"},
		],
	}
	root.add_child(host)

	var vp_rid := root.get_viewport_rid()
	for ch in CHAPTER_FILES:
		var biome := String(ch.theme)
		host.theme_name = biome
		host.config["id"] = "r17_4_all_kinds_" + biome

		var supports := SUPPORTS.new()
		host.add_child(supports)
		supports.configure(host)
		await _render_wait(2)

		var kinds := supports.counts_by_kind()
		_check(int(kinds.get(SUPPORTS.KIND_WALL_CORBEL, 0)) >= 1
			and int(kinds.get(SUPPORTS.KIND_FLOOR_PIER, 0)) >= 1
			and int(kinds.get(SUPPORTS.KIND_CEILING_HANGER, 0)) >= 1
			and int(kinds.get(SUPPORTS.KIND_SHAFT_SUSPENSION, 0)) >= 1,
			"%s fixture covers all 4 support kinds (corbel/pier/hanger/shaft)" % biome)
		_check(supports.last_ink_draw_count >= 5
			and int(INK_ART.biome_pass_records.get("corbel:" + biome, 0)) >= 1
			and int(INK_ART.biome_pass_records.get("pier:" + biome, 0)) >= 1
			and int(INK_ART.biome_pass_records.get("hanger:" + biome, 0)) >= 2,
			"%s batched supports preserve INK_ART diagnostic pass parity" % biome)

		if real_gl:
			var gl_calls := RenderingServer.viewport_get_render_info(
				vp_rid,
				RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,
				RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME
			)
			_check(gl_calls <= 4,
				"%s PlatformStructuralSupports native OpenGL3 frame draw calls <= 4 (actual=%d)" % [biome, gl_calls])
			if biome == "rain_foundry" or biome == "silent_crown":
				var img := root.get_texture().get_image()
				var non_bg := 0
				for y in range(90, 450, 4):
					for x in range(80, 1020, 4):
						var px := img.get_pixel(x, y)
						if px.a > 0.5 and (absf(px.r - 0.3) > 0.05 or absf(px.g - 0.3) > 0.05):
							non_bg += 1
				_check(non_bg >= 80, "%s PlatformStructuralSupports renders visible batched structural geometry in OpenGL3 (px=%d)" % [biome, non_bg])

		supports.queue_free()
		await _frames(1)

		var walls := WALL_DRESSING.new()
		host.add_child(walls)
		walls.configure(host)
		await _render_wait(2)
		_check(walls.edge_count() >= 2 and walls.last_draw_call_count == 1 and walls.last_triangle_count >= 40,
			"%s CaveVerticalWallDressing renders left & right wall edges in 1 batched draw call (edges=%d tris=%d)" % [biome, walls.edge_count(), walls.last_triangle_count])

		if real_gl:
			var wall_gl_calls := RenderingServer.viewport_get_render_info(
				vp_rid,
				RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,
				RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME
			)
			_check(wall_gl_calls <= 4,
				"%s CaveVerticalWallDressing native OpenGL3 frame draw calls <= 4 (actual=%d)" % [biome, wall_gl_calls])

		walls.queue_free()
		await _frames(1)

	host.queue_free()
	await _frames(1)


func _validate_rituals_repose_reduced_motion_and_flash_gating() -> void:
	var world: Node = load("res://scenes/World.tscn").instantiate()
	world.set("world_resume", false)
	world.set("world_save_path", SAVE_PATH)
	root.add_child(world)
	await preload("res://scripts/world_ready_validation_helper.gd").wait_for(world)
	current_scene = world
	await _frames(5)

	for enemy in get_nodes_in_group("enemy"):
		enemy.set_physics_process(false)

	var player: CharacterBody2D = world.player
	var camera: Camera2D = player.get_node("Camera2D")
	var base_zoom := camera.zoom

	# Verify live mounted PlatformStructuralSupports & CaveVerticalWallDressing inside World.tscn!
	var live_supports := LEVEL_HOST.find(world, "PlatformStructuralSupports") as Node2D
	var live_walls := LEVEL_HOST.find(world, "CaveVerticalWallDressing") as Node2D
	_check(live_supports != null and live_supports.z_index == -7 and not live_supports.is_processing()
		and live_supports.last_draw_call_count >= 1 and live_supports.last_draw_call_count <= 4,
		"World.tscn Ch01 PlatformStructuralSupports is batched (<= 4 draw calls) and non-processing")
	_check(live_walls != null and live_walls.z_index == 13 and not live_walls.is_processing()
		and live_walls.last_draw_call_count >= 1 and live_walls.last_draw_call_count <= 4,
		"World.tscn Ch01 CaveVerticalWallDressing is batched (<= 4 draw calls) and non-processing")

	# Move to Ch01 save_first_bell shrine and test Bell Shrine repose under both normal and reduced-motion!
	var shrine_pos := Vector2(1710.0, 3752.0)
	player.respawn_at(shrine_pos)
	world._warm_arrival_cave()
	world._warm_arrival_terrain()
	world._warm_arrival_platforms()
	world.world_gameplay_residency.warm_arrival(world, shrine_pos)
	await _frames(6)

	var shrine := LEVEL_HOST.find(world, "save_first_bell") as Area2D
	_check(shrine != null and is_instance_valid(shrine), "save_first_bell shrine resident in World.tscn")
	if shrine != null:
		var prev_motion := MOTION.enabled
		MOTION.enabled = false
		world._activate_save_point(shrine)
		var rituals := RITUALS.find_controller(world)
		_check(rituals != null and rituals.shrine_repose_active and not bool(player.ui_input_locked),
			"Bell Shrine repose activates cleanly under reduced-motion without locking input")
		for _t in 20:
			await _frames(1)
		_check(camera.zoom.x > base_zoom.x * 1.055 and camera.zoom.x <= base_zoom.x * 1.095,
			"Bell Shrine repose still reaches calm ~1.08x zoom under reduced-motion (zoom=%s)" % str(camera.zoom))
		await _render_wait(1)

		# Toggle reduced-motion back on and interrupt via movement -> exact return to baseline zoom & dust decay!
		MOTION.enabled = true
		Input.action_press("move_right")
		await _frames(3)
		Input.action_release("move_right")
		for _t in 26:
			await _frames(1)
		_check(rituals != null and not rituals.shrine_repose_active
			and camera.zoom.is_equal_approx(base_zoom) and is_equal_approx(rituals.shrine_zoom_multiplier, 1.0),
			"Bell Shrine repose returns camera zoom cleanly to exact 1.0x baseline after input")
		MOTION.enabled = prev_motion

	# Verify Weaver awakening respects flash_enabled == false and dismisses early cleanly.
	world.ui_shell.accessibility["flash_enabled"] = false
	player.set_meta("accessibility", {"flash_enabled": false})
	var r_ctrl := RITUALS.play_weaver_awakening(world, "thread_dash", "", "", "ability")
	_check(r_ctrl != null and r_ctrl.weaver_awakening_active and not r_ctrl.last_weaver_used_flash,
		"Weaver awakening respects flash_enabled=false accessibility gating")
	await _render_wait(1)
	Input.action_press("close_overlay")
	await _frames(2)
	Input.action_release("close_overlay")
	for _t in 20:
		await _frames(1)
	_check(r_ctrl != null and not r_ctrl.weaver_awakening_active,
		"Weaver awakening dismisses cleanly via close_overlay")

	# Verify Boss defeat finale respects flash_enabled == false, clears transient beams on completion, and mounts DefeatedBossHusk.
	var snap := {
		"spawn_id": "r17_test_boss",
		"kind": "rust_crown_guardian",
		"boss_name": "苔钟守母",
		"origin": shrine_pos + Vector2(80.0, -40.0),
		"floor_position": shrine_pos + Vector2(80.0, 0.0),
		"visual_scale": 0.72,
		"flip_h": false,
		"texture": null,
	}
	RITUALS.play_boss_defeat_finale(world, snap)
	await _render_wait(1)
	_check(r_ctrl != null and r_ctrl.boss_defeat_active and not r_ctrl.last_defeat_used_inverted_flash and is_equal_approx(r_ctrl.inverted_flash_peak_alpha, 0.0),
		"Boss defeat finale skips inverted white flash when flash_enabled=false")
	for _t in 54:
		await _frames(1)
	_check(r_ctrl != null and not r_ctrl.boss_defeat_active,
		"Boss defeat transient beams finish cleanly with redraw flush")
	var husk := LEVEL_HOST.find(world, RITUALS.HUSK_NODE_NAME) as Node2D
	_check(husk != null and is_instance_valid(husk) and not _has_collision_or_particle(husk) and husk.active_wisp_count() >= 8,
		"DefeatedBossHusk mounts with zero collision and rising soul-glimmer wisps")

	world.ui_shell.accessibility["flash_enabled"] = true
	player.set_meta("accessibility", {"flash_enabled": true})

	AUDIO_RETIRE.retire_tree(world)
	world.queue_free()
	current_scene = null
	await _frames(5)
