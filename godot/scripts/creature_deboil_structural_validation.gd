extends SceneTree
## R9-2 comprehensive validation (>= 55 assertions; Headless + OpenGL3 --verbose zero-leak):
## 1) 46-species `CreatureKeyframeDeboiler` (`creature_keyframe_deboiler.gd` + `enemy_actor.gd`):
##    - Preserves immutable SpriteFrames counts, weights, loop modes, and character_loop_entries.json.
##    - Respects paused sprites and manual `set_frame_and_progress(...)` calls.
##    - 12.0–15.0 Hz 2s/3s stepped quantization across all 46 species in patrol/idle/walk,
##      eliminating 36–72 Hz subpixel AI interpolation boiling.
##    - Windup extreme key-pose Anticipation Hold (`is_anticipation_hold() == true` in late windup),
##      Active first-beat instant strike burst snap (`is_active_burst_snap() == true`),
##      and Recover 12.5 Hz damped stepped settle.
## 2) Six-chapter hand-drawn black-ink load-bearing architecture & 1.48x–1.58x parallax swaying foreground
##    (`world_structural_ink_art.gd` + `platform_structural_supports.gd` + `cave_lift.gd` +
##     `level_props.gd` + `world_foreground_frame.gd`):
##    - Six-biome `wall_corbel`, `floor_pier`, and `ceiling_hanger` calligraphic ink edges,
##      riveted gussets, stone fracture seams, and biome patinas.
##    - Six-biome `CaveLift` (`LiftCabArt`) crown sheaves, cast-iron counterweight, Gothic lancet
##      guardrails & warm wind-lantern while strictly preserving the 132x22 physical deck collider.
##    - Six-biome `ChapterBossGateVisual` (`boss_door`) cast-bronze portal frame, crimson silk seal
##      knot, and flanking twin guardian stone beasts & bell-pestle reliefs.
##    - Six-biome `WorldForegroundFrame` 1.48x–1.58x (1.55x mid) parallax swaying hanging pendants
##      driven by `DECORATIVE_MOTION` & player rush airflow, zero collision/particles, and 100%
##      stationary when `DECORATIVE_MOTION.enabled == false`.

const ART := preload("res://scripts/hand_drawn_assets.gd")
const ENEMY := preload("res://scripts/enemy_actor.gd")
const DEBOILER := preload("res://scripts/creature_keyframe_deboiler.gd")
const INK_ART := preload("res://scripts/world_structural_ink_art.gd")
const SUPPORTS := preload("res://scripts/platform_structural_supports.gd")
const CAVE_LIFT := preload("res://scripts/cave_lift.gd")
const LEVEL_PROPS := preload("res://scripts/level_props.gd")
const FOREGROUND := preload("res://scripts/world_foreground_frame.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")
const AUDIO := preload("res://scripts/audio_director.gd")

const BIOMES := [
	"moss_cavern",
	"rain_foundry",
	"salt_archive",
	"string_greenhouse",
	"obsidian_pilgrim",
	"silent_crown",
]

const EXPECTED_PENDANT_MOTIFS := {
	"moss_cavern": "ancient_bell_rope_chain",
	"rain_foundry": "dripping_copper_lantern",
	"salt_archive": "parchment_scroll_basket",
	"string_greenhouse": "trailing_vine_cocoon",
	"obsidian_pilgrim": "obsidian_ember_censer",
	"silent_crown": "crown_silver_pendulum",
}

var checks := 0
var failures := 0


class CreatureStage extends Node2D:
	var chapter_terrain: Node = null


class StructuralPlayerStub extends CharacterBody2D:
	var hp := 5
	var ui_input_locked := false


class StructuralHostStub extends Node2D:
	var theme := "moss_cavern"
	var config: Dictionary = {}
	var world_loading := false
	var chapter_transitioning := false
	var active_overlay := ""
	var max_bells := 3
	var region_root: Node = null
	var player: StructuralPlayerStub

	func _init() -> void:
		player = StructuralPlayerStub.new()
		player.name = "Player"
		player.add_to_group("player")
		add_child(player)

	func _art_theme_id() -> String:
		return theme

	func _vec2(val: Variant) -> Vector2:
		if val is Array and val.size() >= 2:
			return Vector2(float(val[0]), float(val[1]))
		if val is Vector2:
			return val
		return Vector2.ZERO

	func _is_post_boss_blocker(_pid: String) -> bool:
		return false


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("R9_2_FAIL: " + label)
	else:
		print("PASS " + label)


func _draw_frames(count: int = 2) -> void:
	var real_gl := DisplayServer.get_name() != "headless"
	for _i in count:
		await process_frame
		if real_gl:
			await RenderingServer.frame_post_draw


func _has_collider_or_particle(node: Node) -> bool:
	if node is CollisionObject2D or node is CollisionShape2D or node is CollisionPolygon2D:
		return true
	if node is GPUParticles2D or node is CPUParticles2D:
		return true
	for child in node.get_children():
		if _has_collider_or_particle(child):
			return true
	return false


func run() -> void:
	AudioServer.set_bus_mute(0, true)
	root.size = Vector2i(960, 540)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	RenderingServer.set_default_clear_color(Color(0.24, 0.26, 0.28, 1.0))

	await _verify_46_species_keyframe_deboiler()
	await _verify_six_biome_structural_supports()
	await _verify_six_biome_cave_lift_ink_and_collider()
	await _verify_six_biome_boss_gate_ink_and_seal()
	await _verify_six_biome_foreground_parallax_pendants()

	# Deterministic cleanup for `--verbose` zero ObjectDB/Resource leak check.
	MOTION.enabled = true
	RETIRE.retire_tree(root)
	await process_frame
	await process_frame
	ART.clear_caches()
	SUPPORTS._support_cache.clear()
	CAVE_LIFT._cached_global_font = null
	FOREGROUND._vignette_materials.clear()
	FOREGROUND._quad_white_tex = null
	INK_ART.reset_diagnostics()
	AUDIO._stream_cache.clear()
	AUDIO._npc_voice_cache.clear()
	check(await RETIRE.drain(self), "all audio streams and voices retire cleanly with zero leaks")
	check(checks >= 55, "executed >= 55 comprehensive R9-2 assertions (actual=%d)" % checks)

	if failures > 0:
		push_error("CREATURE_DEBOIL_STRUCTURAL_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures])
		quit(1)
		return
	print("CREATURE_DEBOIL_STRUCTURAL_VALIDATION_PASS checks=%d failures=%d" % [checks, failures])
	quit(0)


func _verify_46_species_keyframe_deboiler() -> void:
	var stage := CreatureStage.new()
	root.add_child(stage)
	var roster: Dictionary = ART.manifest("res://data/original_creature_designs.json")
	var designs: Array = roster.get("designs", [])
	check(designs.size() == 46, "roster lists all 46 creature species (40 regular + 6 bosses)")

	var all_frames_immutable := true
	var all_patrol_hz_in_range := true
	var all_walk_deboiled := true
	var all_windup_holds := true
	var all_active_snaps := true
	var all_recover_settles := true
	var visited_species := 0
	var boss_species := 0

	for design: Dictionary in designs:
		var kind := String(design.get("kind", ""))
		var is_boss := bool(design.get("boss", false))
		if is_boss:
			boss_species += 1
		var path := ART.character_manifest("original_creatures", kind)
		var manifest := ART.manifest(path)
		var expected_counts := {}
		for anim_entry: Dictionary in manifest.get("animations", []):
			expected_counts[String(anim_entry.get("name", ""))] = (anim_entry.get("frames", []) as Array).size()

		var actor := ENEMY.new()
		actor.configure({"id": "deboil_" + kind, "kind": kind, "hp": 80}, "", is_boss)
		actor.position = Vector2(480.0, 320.0)
		stage.add_child(actor)
		actor.set_physics_process(false)

		var sprite: AnimatedSprite2D = actor.animated_sprite
		var frames: SpriteFrames = sprite.sprite_frames
		for anim_name: String in expected_counts:
			if not frames.has_animation(anim_name) or frames.get_frame_count(anim_name) != int(expected_counts[anim_name]):
				all_frames_immutable = false
			for f_i in frames.get_frame_count(anim_name):
				if not is_equal_approx(frames.get_frame_duration(anim_name, f_i), 1.0):
					all_frames_immutable = false

		# 1. Idle & Walk 12–15 Hz quantization across 30 physics ticks (0.50s @ 60 Hz).
		actor.state = "patrol"
		actor._set_enemy_animation("idle", true)
		actor.keyframe_deboiler.step(actor, 1.0 / 60.0)
		if actor.deboil_step_hz < 12.0 or actor.deboil_step_hz > 15.0:
			all_patrol_hz_in_range = false

		actor._set_enemy_animation("walk", true)
		var walk_count := frames.get_frame_count(sprite.animation)
		var walk_stride := DEBOILER.keyframe_stride_for_count(walk_count)
		var walk_transitions := 0
		var prev_walk_frame := -1
		var only_key_indices := true
		for tick_i in 30:
			actor.keyframe_deboiler.step(actor, 1.0 / 60.0)
			if actor.deboil_step_hz < 12.0 or actor.deboil_step_hz > 15.0:
				all_patrol_hz_in_range = false
			if prev_walk_frame >= 0 and sprite.frame != prev_walk_frame:
				walk_transitions += 1
			prev_walk_frame = sprite.frame
			if walk_stride > 1 and (sprite.frame % walk_stride) != 0:
				only_key_indices = false
		# Without deboiler, 36–72 fps changes 18–36 times in 0.5s; 12–15 Hz changes <= 9 times.
		if not only_key_indices or walk_transitions > 9 or walk_transitions < 2:
			all_walk_deboiled = false

		# 2. Windup extreme key-pose Anticipation Hold -> Active instant burst snap -> Recover settle.
		var cmd: Dictionary = actor.ai_commands[0].duplicate(true) if not actor.ai_commands.is_empty() else {"id": "probe", "animation": "attack", "windup": 0.45, "active": 0.28, "recover": 0.48}
		cmd["windup"] = maxf(0.36, float(cmd.get("windup", 0.40)))
		cmd["active"] = maxf(0.24, float(cmd.get("active", 0.24)))
		cmd["recover"] = maxf(0.36, float(cmd.get("recover", 0.42)))
		actor.active_attack = cmd
		actor.state = "windup"
		var w_dur := float(cmd["windup"])
		actor.state_timer = w_dur
		actor._pose_sprite("windup", cmd)

		# Early windup (20% elapsed): coiling, not yet holding peak.
		actor.state_timer = w_dur * 0.80
		actor.keyframe_deboiler.step(actor, 1.0 / 60.0)
		var early_not_holding := not actor.is_anticipation_hold()

		# Late windup (72% -> 95% elapsed): locked onto extreme anticipation key pose!
		var hold_frames_seen := {}
		for frac: float in [0.72, 0.80, 0.88, 0.96]:
			actor.state_timer = w_dur * (1.0 - frac)
			actor.keyframe_deboiler.step(actor, 1.0 / 60.0)
			if not actor.is_anticipation_hold():
				all_windup_holds = false
			hold_frames_seen[sprite.frame] = true
		var w_count := frames.get_frame_count(sprite.animation)
		var expected_hold := DEBOILER.snap_to_key_index(w_count - 1, w_count, DEBOILER.keyframe_stride_for_count(w_count))
		if not early_not_holding or hold_frames_seen.size() != 1 or not hold_frames_seen.has(expected_hold):
			all_windup_holds = false

		# Active release: instant first-beat snap to strike burst frame 0!
		var a_dur := float(cmd["active"])
		actor.state = "active"
		actor.state_timer = a_dur
		actor._pose_sprite("active", cmd)
		actor.state_timer = a_dur * 0.92
		actor.keyframe_deboiler.step(actor, 1.0 / 60.0)
		if actor.is_anticipation_hold() or not actor.is_active_burst_snap() or sprite.frame != 0:
			all_active_snaps = false
		# Late active follow-through advances past burst frame 0.
		actor.state_timer = a_dur * 0.12
		actor.keyframe_deboiler.step(actor, 1.0 / 60.0)
		if actor.is_active_burst_snap() or sprite.frame <= 0:
			all_active_snaps = false

		# Recover damped stepped settle.
		var r_dur := float(cmd["recover"])
		actor.state = "recover"
		actor.state_timer = r_dur
		actor._pose_sprite("recover", cmd)
		actor.state_timer = r_dur * 0.50
		actor.keyframe_deboiler.step(actor, 1.0 / 60.0)
		if not is_equal_approx(actor.deboil_step_hz, DEBOILER.RECOVER_SETTLE_HZ) or actor.is_anticipation_hold():
			all_recover_settles = false

		visited_species += 1
		RETIRE.retire_tree(actor)
		actor.queue_free()
		await process_frame
		ART.frame_cache.clear()
		ART.textures.clear()

	check(visited_species == 46 and boss_species == 6, "verified deboiler across all 40 regular creatures and 6 bosses")
	check(all_frames_immutable, "all 46 species retain 100% immutable SpriteFrames frame counts and durations")
	check(all_patrol_hz_in_range, "all 46 species patrol/idle deboil_step_hz stays strictly in [12.0, 15.0] Hz")
	check(all_walk_deboiled, "all 46 species quantize high-rate walk loops onto crisp 2s/3s key-pose indices")
	check(all_windup_holds, "all 46 species coil in early windup and lock extreme key pose during Anticipation Hold")
	check(all_active_snaps, "all 46 species snap instantaneously to burst frame 0 on active release then follow through")
	check(all_recover_settles, "all 46 species settle smoothly at 12.5 Hz during recover")

	# Direct pause + manual set_frame_and_progress non-interference & loop_entries check.
	var probe := ENEMY.new()
	probe.configure({"id": "deboil_pause_probe", "kind": "moss_larva", "hp": 30}, "", false)
	stage.add_child(probe)
	probe.set_physics_process(false)
	probe._set_enemy_animation("walk", true)
	probe.animated_sprite.pause()
	probe.animated_sprite.set_frame_and_progress(5, 0.42)
	probe.keyframe_deboiler.step(probe, 1.0 / 60.0)
	check(probe.animated_sprite.frame == 5 and is_equal_approx(probe.animated_sprite.frame_progress, 0.42),
		"paused AnimatedSprite2D and manual set_frame_and_progress(5, 0.42) remain completely untouched")
	var loop_meta: Dictionary = probe.animated_sprite.sprite_frames.get_meta(&"character_loop_entries", {})
	check(not loop_meta.is_empty() and loop_meta.has("idle") and loop_meta.has("walk"),
		"character_loop_entries metadata remains intact on shared SpriteFrames")
	RETIRE.retire_tree(probe)
	probe.queue_free()
	stage.queue_free()
	await process_frame
	await process_frame


func _verify_six_biome_structural_supports() -> void:
	INK_ART.reset_diagnostics()
	var real_gl := DisplayServer.get_name() != "headless"
	var host := StructuralHostStub.new()
	root.add_child(host)
	host.config = {
		"id": "structural_ink_fixture",
		"cave_world": {
			"solid_rects": [
				[40, 80, 60, 400],    # Left solid wall for wall_corbel (end.x = 100)
				[350, 420, 220, 60],  # Lower solid floor for floor_pier (>190px from wall)
				[620, 40, 220, 50],   # Upper solid ceiling for ceiling_hanger (>190px from wall)
			]
		},
		"terrain": [],
		"platforms": [
			{"id": "plat_corbel", "rect": [112, 220, 110, 24], "material": "moss_stone", "collision_role": "floor"},
			{"id": "plat_pier", "rect": [380, 280, 150, 24], "material": "moss_stone", "collision_role": "floor"},
			{"id": "plat_hanger", "rect": [650, 210, 160, 20], "material": "bronze_bridge", "collision_role": "one_way"},
		],
	}

	for biome: String in BIOMES:
		host.theme = biome
		host.config["id"] = "structural_ink_" + biome
		var supports := SUPPORTS.new()
		host.add_child(supports)
		supports.configure(host)
		var counts := supports.counts_by_kind()
		check(supports.unanchored_count() == 0 and int(counts.get(SUPPORTS.KIND_WALL_CORBEL, 0)) >= 1
			and int(counts.get(SUPPORTS.KIND_FLOOR_PIER, 0)) >= 1
			and int(counts.get(SUPPORTS.KIND_CEILING_HANGER, 0)) >= 1,
			biome + " PlatformStructuralSupports classifies wall_corbel, floor_pier, and ceiling_hanger")
		check(supports.z_index == -7 and supports.get_child_count() == 0 and not _has_collider_or_particle(supports),
			biome + " PlatformStructuralSupports stays at z=-7 with zero children, colliders, or particles")
		await _draw_frames(2)
		check(supports.last_ink_draw_count >= 4
			and int(INK_ART.biome_pass_records.get("corbel:" + biome, 0)) >= 1
			and int(INK_ART.biome_pass_records.get("pier:" + biome, 0)) >= 1
			and int(INK_ART.biome_pass_records.get("hanger:" + biome, 0)) >= 2,
			biome + " renders calligraphic ink passes for corbels, piers, and ceiling hangers")
		if real_gl and biome == "rain_foundry":
			var img := root.get_texture().get_image()
			var dark_ink_pixels := 0
			for y in range(90, 440, 3):
				for x in range(80, 760, 3):
					var px := img.get_pixel(x, y)
					if px.r < 0.08 and px.g < 0.09 and px.b < 0.10:
						dark_ink_pixels += 1
			check(dark_ink_pixels >= 25, "OpenGL3 viewport renders visible hand-inked dark structural contours (%d sampled)" % dark_ink_pixels)
		supports.queue_free()
		await process_frame

	host.queue_free()
	await process_frame


func _verify_six_biome_cave_lift_ink_and_collider() -> void:
	INK_ART.reset_diagnostics()
	var host := StructuralHostStub.new()
	root.add_child(host)
	host.player.global_position = Vector2(460.0, 380.0)

	for biome: String in BIOMES:
		host.theme = biome
		var lift := CAVE_LIFT.new()
		host.add_child(lift)
		lift.configure({"id": "lift_" + biome, "x": 460.0, "top_y": 180.0, "bottom_y": 380.0, "speed": 300.0}, host)
		var basket := lift.basket
		var col: CollisionShape2D = null
		for child in basket.get_children():
			if child is CollisionShape2D:
				col = child as CollisionShape2D
		var rect_shape := col.shape as RectangleShape2D if col != null else null
		check(rect_shape != null and rect_shape.size == Vector2(132.0, 22.0) and col.position == Vector2(0.0, 11.0),
			biome + " CaveLift strictly preserves exact 132x22 physical deck collider at (0, 11)")
		var cab_art := basket.get_node_or_null("LiftCabArt") as Node2D
		var cw_bottom := lift.counterweight_y()
		basket.position.y = lift.top_y
		var cw_top := lift.counterweight_y()
		basket.position.y = lift.bottom_y
		check(cab_art != null and cab_art.get_child_count() == 0 and cw_top > cw_bottom,
			biome + " LiftCabArt keeps zero child nodes and inverse counterweight travel")
		await _draw_frames(2)
		check(int(INK_ART.biome_pass_records.get("lift_cab:" + biome, 0)) >= 1
			and int(INK_ART.biome_pass_records.get("lift_shaft:" + biome, 0)) >= 1,
			biome + " CaveLift renders crown sheaves, Gothic guardrails, wind-lantern & counterweight ink art")
		lift.queue_free()
		await process_frame

	host.queue_free()
	await process_frame


func _verify_six_biome_boss_gate_ink_and_seal() -> void:
	INK_ART.reset_diagnostics()
	var host := StructuralHostStub.new()
	root.add_child(host)
	var saved_motion := MOTION.enabled
	MOTION.enabled = true

	for biome: String in BIOMES:
		host.theme = biome
		var door := LEVEL_PROPS.make_boss_door(host, {"id": "boss_gate_" + biome, "position": [480, 300]})
		host.add_child(door)
		var shape_node := door.get_child(0) as CollisionShape2D
		var box := shape_node.shape as RectangleShape2D if shape_node != null else null
		var vis := door.get_node_or_null("BossGateVisual") as Node2D
		check(vis != null and vis is LEVEL_PROPS.ChapterBossGateVisual and box != null and box.size == Vector2(96.0, 126.0),
			biome + " boss_door mounts ChapterBossGateVisual with intact 96x126 interaction collider")
		await _draw_frames(2)
		check(int(INK_ART.biome_pass_records.get("boss_gate:" + biome, 0)) >= 1,
			biome + " boss_door draws cast-bronze Gothic frame, crimson silk seal knot & twin guardian beasts/pestles")
		if biome == "silent_crown":
			MOTION.enabled = false
			vis._process(0.05)
			check(bool(vis.get("_static_settled")), "ChapterBossGateVisual settles cleanly when DECORATIVE_MOTION is disabled")
			MOTION.enabled = true
		door.queue_free()
		await process_frame

	MOTION.enabled = saved_motion
	host.queue_free()
	await process_frame


func _verify_six_biome_foreground_parallax_pendants() -> void:
	INK_ART.reset_diagnostics()
	var host := StructuralHostStub.new()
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

	for biome: String in BIOMES:
		MOTION.enabled = true
		host.active_overlay = ""
		host.player.ui_input_locked = false
		host.player.global_position = Vector2(960.0, 300.0)
		host.player.velocity = Vector2.ZERO

		var frame := FOREGROUND.new()
		frame.configure(biome, {"id": "fg_" + biome, "world": {"width": 4096.0, "height": 720.0}})
		region_root.add_child(frame)
		var frame_node: Node = frame
		check(not (frame_node is Parallax2D) and not frame.z_as_relative and frame.z_index == 18 and not _has_collider_or_particle(frame),
			biome + " WorldForegroundFrame sits at z=18 with zero colliders and zero particle budget nodes")
		check(frame.pendant_motif_kind() == String(EXPECTED_PENDANT_MOTIFS[biome]),
			biome + " selects chapter-specific foreground pendant motif " + frame.pendant_motif_kind())
		var p_range: Vector2 = frame.pendant_parallax_range()
		check(is_equal_approx(p_range.x, 1.48) and is_equal_approx(p_range.y, 1.58) and is_equal_approx(frame.pendant_parallax_ratio(), 1.55),
			biome + " foreground hanging pendants configure 1.48x–1.58x (1.55x mid) parallax band")

		# Step ambient decorative motion & trigger draw.
		cam.global_position = Vector2(960.0, 270.0)
		cam.force_update_scroll()
		await process_frame
		frame.sync_camera_frame(0.06)
		await _draw_frames(2)
		var p0 := frame.pendant_parallax_offset_x
		var top0 := frame.top_parallax_offset_x
		var ambient_sway := frame.max_pendant_sway_rad()
		check(frame.visible_pendant_count() >= 3 and ambient_sway > 0.005 and int(INK_ART.biome_pass_records.get("pendant:" + biome, 0)) >= 3,
			biome + " draws swaying foreground pendants across viewport (%d visible, sway=%.4f rad)" % [frame.visible_pendant_count(), ambient_sway])

		# Verify 1.55x parallax shift when camera pans +120px right (and 1.28x top preserved).
		cam.global_position = Vector2(1080.0, 270.0)
		cam.force_update_scroll()
		await process_frame
		frame.sync_camera_frame(0.0)
		var dx_cam := (frame.top_parallax_offset_x - top0) / 1.28
		check(dx_cam > 50.0 and is_equal_approx((frame.pendant_parallax_offset_x - p0) / dx_cam, 1.55),
			biome + " pendant parallax offset tracks exact 1.55x camera travel alongside 1.28x top frame")

		# Player high-speed rush airflow amplifies pendant sway!
		host.player.global_position = Vector2(1080.0, 260.0)
		host.player.velocity = Vector2(560.0, 0.0)
		for _rush_i in 3:
			frame.sync_camera_frame(0.04)
		await _draw_frames(1)
		var rush_sway := frame.max_pendant_sway_rad()
		check(rush_sway > ambient_sway + 0.01,
			biome + " dashing player airflow amplifies foreground pendant sway (%.4f -> %.4f rad)" % [ambient_sway, rush_sway])
		host.player.velocity = Vector2.ZERO

		# Overlay & UI lock freeze check.
		var t_before_freeze := frame.pendant_elapsed()
		host.active_overlay = "map"
		frame.sync_camera_frame(0.08)
		check(is_equal_approx(frame.pendant_elapsed(), t_before_freeze),
			biome + " active overlay freezes foreground pendant decorative clock")
		host.active_overlay = ""

		# Static reduced-motion contract: DECORATIVE_MOTION.enabled == false zeroes sway completely!
		MOTION.enabled = false
		frame.sync_camera_frame(0.05)
		await _draw_frames(1)
		check(is_zero_approx(frame.max_pendant_sway_rad()) and is_equal_approx(frame.pendant_elapsed(), t_before_freeze),
			biome + " DECORATIVE_MOTION.enabled == false holds pendants completely stationary at 0.0 rad")

		frame.queue_free()
		await process_frame

	MOTION.enabled = true
	host.queue_free()
	await process_frame
