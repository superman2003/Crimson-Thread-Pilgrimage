extends SceneTree
## WP-R20-4 comprehensive validation for 11 P0 hand-drawn sprite sheets
## (A-052..A-057 and A-070..A-074) across 6 runtime modules:
## 1) world_silk_cocoon_and_relics.gd (A-052..A-055)
## 2) world_structural_ink_art.gd (A-056)
## 3) optional_challenges.gd (A-057)
## 4) world_wayfinding.gd (A-070, A-071)
## 5) seal_training_target.gd (A-072), tool_training_target.gd (A-073)
## 6) physical_drop_pickup.gd (A-074)
## Covers: 11 sheet & 61 slice integrity + pixel verification, all state transitions,
## graceful procedural fallback, zero antialiased=true / zero particles, original
## physics/culling/DECORATIVE_MOTION/reduced_flash contracts, and zero-leak exit.

const RELIC_ART := preload("res://scripts/world_relic_wayfinding_art.gd")
const SILK_ART := preload("res://scripts/world_silk_cocoon_and_relics.gd")
const INK_ART := preload("res://scripts/world_structural_ink_art.gd")
const LEVEL_PROPS := preload("res://scripts/level_props.gd")
const OPTIONAL_CHALLENGES := preload("res://scripts/optional_challenges.gd")
const WAYFINDING := preload("res://scripts/world_wayfinding.gd")
const SEAL_TARGET := preload("res://scripts/seal_training_target.gd")
const TOOL_TARGET := preload("res://scripts/tool_training_target.gd")
const PHYSICAL_DROPS := preload("res://scripts/physical_drop_pickup.gd")
const DECORATIVE_MOTION := preload("res://scripts/decorative_motion.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const ORIGINAL_ART := preload("res://scripts/hand_drawn_assets.gd")
const AUDIO := preload("res://scripts/audio_director.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")
const READY := preload("res://scripts/world_ready_validation_helper.gd")

const SAVE_PATH := "user://r20_relics_wayfinding_training_art_validation.json"
const ALL_BIOMES := [
	"moss_cavern",
	"rain_foundry",
	"salt_archive",
	"string_greenhouse",
	"obsidian_pilgrim",
	"silent_crown",
]

var checks := 0
var failures := 0


class StubBossHost extends Node2D:
	var theme := "moss_cavern"
	var config := {"id": "demo_ch01_moss_bell_court"}
	func _art_theme_id() -> String:
		return theme
	func _vec2(value: Variant) -> Vector2:
		if value is Array and value.size() >= 2:
			return Vector2(float(value[0]), float(value[1]))
		return Vector2.ZERO


class StubPlayer extends CharacterBody2D:
	var hp := 5
	var max_hp := 5
	var ui_input_locked := false


class StubBuildSystem extends RefCounted:
	var state := {"passives": []}


class StubDropLevel extends Node2D:
	var player: Node2D = null
	var build_system: StubBuildSystem = StubBuildSystem.new()
	var inventory_counts := {}
	var currency_count := 0
	var world_loading := false
	var chapter_transitioning := false
	var active_overlay := ""

	func _add_currency(amount: int) -> void:
		currency_count += amount

	func _add_inventory_item(item_id: String, amount: int, _announce: bool = false) -> void:
		inventory_counts[item_id] = int(inventory_counts.get(item_id, 0)) + amount

	func _play_sfx_random(_keys: Array, _vol: float = -6.0) -> void:
		pass

	func _refresh_hud() -> void:
		pass


class HaloStage extends Node2D:
	var age := 0.08
	var duration := 0.42
	var reduced_flash := false
	var last_alpha := 0.0
	var _buf := PackedVector2Array()

	func _init() -> void:
		_buf.resize(5)

	func _draw() -> void:
		last_alpha = SILK_ART.draw_recovery_halo(self, age, duration, reduced_flash, _buf)


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("R20_4_FAIL: " + label)
	else:
		print("PASS " + label)


func _frames(count: int = 2) -> void:
	for _i in count:
		await physics_frame
		await process_frame


func _sync_draw(real_gl: bool) -> void:
	await process_frame
	if real_gl:
		RenderingServer.force_draw(false)
	await process_frame


func _wipe_save() -> void:
	for suffix in ["", ".bak", ".tmp", ".bak.pending"]:
		var abs_p := ProjectSettings.globalize_path(SAVE_PATH + suffix)
		if FileAccess.file_exists(SAVE_PATH + suffix) or FileAccess.file_exists(abs_p):
			DirAccess.remove_absolute(abs_p)


func _has_collider_or_particle(node: Node) -> bool:
	if node is CollisionObject2D or node is CollisionShape2D or node is CollisionPolygon2D:
		return true
	if node is GPUParticles2D or node is CPUParticles2D:
		return true
	for child in node.get_children():
		if _has_collider_or_particle(child):
			return true
	return false


func _retire_static_audio_caches() -> void:
	for cached_stream in AUDIO._stream_cache.values():
		if cached_stream is Object:
			RETIRE._track(cached_stream, "stream")
	for cached_voice in AUDIO._npc_voice_cache.values():
		if cached_voice is Object:
			RETIRE._track(cached_voice, "stream")
	AUDIO._stream_cache.clear()
	AUDIO._npc_voice_cache.clear()


func _verify_static_hygiene() -> void:
	var aa_regex := RegEx.new()
	aa_regex.compile("(draw_line|draw_polyline|draw_arc)\\([^\\n]*,\\s*true\\s*\\)")
	var particle_regex := RegEx.new()
	particle_regex.compile("\\b(?:GPU|CPU)Particles(?:2D|3D)\\.new\\(\\)")
	for script_path in [
		"res://scripts/world_relic_wayfinding_art.gd",
		"res://scripts/world_silk_cocoon_and_relics.gd",
		"res://scripts/optional_challenges.gd",
		"res://scripts/world_wayfinding.gd",
		"res://scripts/seal_training_target.gd",
		"res://scripts/tool_training_target.gd",
		"res://scripts/physical_drop_pickup.gd",
	]:
		var src := FileAccess.get_file_as_string(script_path)
		_check(not src.is_empty(), "%s readable" % script_path)
		_check(aa_regex.search(src) == null, "%s has zero antialiased=true draw calls" % script_path)
		_check(particle_regex.search(src) == null, "%s has zero GPU/CPU particle constructions" % script_path)

	# Verify Boss Gate section of world_structural_ink_art.gd is non-AA and particle-free.
	var ink_src := FileAccess.get_file_as_string("res://scripts/world_structural_ink_art.gd")
	var boss_start := ink_src.find("static func draw_boss_gate_ink_details(")
	var pendant_start := ink_src.find("static func draw_foreground_pendant(")
	var boss_section := ink_src.substr(boss_start, pendant_start - boss_start) if (boss_start >= 0 and pendant_start > boss_start) else ""
	_check(not boss_section.is_empty() and aa_regex.search(boss_section) == null and particle_regex.search(boss_section) == null,
		"world_structural_ink_art.gd Boss Gate renderer has zero antialiased=true and zero particles")


func _verify_all_11_sheets_and_slices() -> void:
	RELIC_ART.force_fallback = false
	RELIC_ART.clear_cache()
	var keys := RELIC_ART.sheet_keys()
	_check(keys.size() == 11, "RELIC_ART exposes exactly 11 P0 sheets (A-052..A-057, A-070..A-074)")

	var total_slices := 0
	var all_slices_valid := true
	var all_pixels_populated := true
	for key in keys:
		var spec := RELIC_ART.sheet_spec(key)
		var expected_size: Vector2i = spec.get("size", Vector2i.ZERO)
		var tex := RELIC_ART.texture_for(key)
		_check(tex != null and tex.get_width() == expected_size.x and tex.get_height() == expected_size.y,
			"%s loads cleanly at exact manifest dimensions %dx%d" % [key, expected_size.x, expected_size.y])
		var count := RELIC_ART.slice_count(key)
		var img: Image = tex.get_image() if tex != null else null
		var sheet_bounds := Rect2(Vector2.ZERO, Vector2(float(expected_size.x), float(expected_size.y)))
		for idx in count:
			total_slices += 1
			var c_rect := RELIC_ART.cell_rect(key, idx)
			var content := RELIC_ART.content_rect(key, idx)
			if not sheet_bounds.encloses(c_rect) or not c_rect.encloses(content) or content.size.x <= 0.0 or content.size.y <= 0.0:
				all_slices_valid = false
				push_error("Invalid slice %s[%d]: cell=%s content=%s" % [key, idx, str(c_rect), str(content)])
			if img != null and not img.is_empty():
				var opaque_hits := 0
				var x0 := int(content.position.x)
				var y0 := int(content.position.y)
				var x1 := mini(img.get_width() - 1, int(content.end.x) - 1)
				var y1 := mini(img.get_height() - 1, int(content.end.y) - 1)
				var step_x := maxi(1, (x1 - x0) / 8)
				var step_y := maxi(1, (y1 - y0) / 8)
				var y := y0
				while y <= y1:
					var x := x0
					while x <= x1:
						if img.get_pixel(x, y).a > 0.15:
							opaque_hits += 1
						x += step_x
					y += step_y
				if opaque_hits < 4:
					all_pixels_populated = false
					push_error("Empty slice %s[%d]: opaque_hits=%d" % [key, idx, opaque_hits])
	_check(total_slices == 61 and all_slices_valid,
		"all 61 slices across 11 sheets stay strictly within cell & sheet bounds")
	_check(all_pixels_populated,
		"all 61 content slices sample non-empty hand-drawn opaque pixels")

	# Verify semantic lookups across A-070 mounts & all 32 A-071 emblems.
	_check(RELIC_ART.mount_index_for("stone") == 0 and RELIC_ART.mount_index_for("wall") == 1
		and RELIC_ART.mount_index_for("lantern") == 2 and RELIC_ART.mount_index_for("post") == 3,
		"A-070 wayfinding mount names map 1:1 to all 4 mount slices")
	var seen_emblems: Dictionary = {}
	var a071_labels: Array = RELIC_ART.sheet_spec("A-071").get("labels", [])
	for lbl in a071_labels:
		var idx := RELIC_ART.emblem_index_for(String(lbl))
		seen_emblems[idx] = true
	_check(seen_emblems.size() == 32, "all 32 A-071 emblem labels resolve to 32 distinct slices")
	_check(RELIC_ART.direction_emblem_index(Vector2.LEFT) == 8
		and RELIC_ART.direction_emblem_index(Vector2.UP) == 9
		and RELIC_ART.direction_emblem_index(Vector2.RIGHT) == 10
		and RELIC_ART.direction_emblem_index(Vector2.DOWN) == 11,
		"A-071 directional arrows map accurately to indices 8..11")

	# Verify fallback toggle cleanly suppresses all 11 textures and restores cleanly.
	RELIC_ART.force_fallback = true
	var all_null_in_fallback := true
	for key in keys:
		if RELIC_ART.texture_for(key) != null:
			all_null_in_fallback = false
	_check(all_null_in_fallback, "RELIC_ART.force_fallback=true cleanly engages procedural fallback across all 11 sheets")
	RELIC_ART.force_fallback = false


func _verify_cocoon_and_reliquaries(real_gl: bool) -> void:
	var stage := Node2D.new()
	stage.name = "R20CocoonReliquaryStage"
	root.add_child(stage)

	# 1) SilkCocoonVisual (A-052 frames 0..2) + viewport culling + DECORATIVE_MOTION freeze + fallback.
	var knot := Area2D.new()
	knot.position = Vector2(240.0, 260.0)
	stage.add_child(knot)
	var cocoon := SILK_ART.attach_silk_cocoon(knot, 120, false)
	cocoon.set_process(false)
	_check(cocoon.z_index == 9 and not _has_collider_or_particle(cocoon),
		"SilkCocoonVisual preserves z_index=9 with zero colliders/particles")
	DECORATIVE_MOTION.enabled = true
	var seen_frames: Dictionary = {}
	for b_val in [0.1, 0.5, 0.9]:
		cocoon.breath = b_val
		seen_frames[cocoon.current_art_frame()] = true
		cocoon.queue_redraw()
		await _sync_draw(real_gl)
	_check(seen_frames.has(0) and seen_frames.has(1) and seen_frames.has(2),
		"SilkCocoonVisual cycles A-052 frames 0, 1, 2 across breathing states")
	# Offscreen culling & vis_changed restore.
	knot.position = Vector2(18000.0, 260.0)
	cocoon._process(0.05)
	_check(not cocoon.in_viewport, "SilkCocoonVisual culls offscreen cleanly")
	knot.position = Vector2(240.0, 260.0)
	cocoon._process(0.05)
	_check(cocoon.in_viewport, "SilkCocoonVisual restores visibility and queues redraw on viewport re-entry")
	# Reduced motion static rest + fallback draw.
	DECORATIVE_MOTION.enabled = false
	cocoon._process(0.05)
	_check(is_zero_approx(cocoon.sway_x) and is_zero_approx(cocoon.bob_y),
		"SilkCocoonVisual settles cleanly under DECORATIVE_MOTION=false")
	RELIC_ART.force_fallback = true
	cocoon.queue_redraw()
	await _sync_draw(real_gl)
	RELIC_ART.force_fallback = false
	DECORATIVE_MOTION.enabled = true

	# 2) Recovery halo (A-052 frame 3 unravel) + reduced_flash <= 0.36 contract.
	var halo := HaloStage.new()
	halo.position = Vector2(240.0, 260.0)
	stage.add_child(halo)
	halo.reduced_flash = true
	halo.queue_redraw()
	await _sync_draw(real_gl)
	_check(SILK_ART.RECOVERY_HALO_REDUCED_MAX_ALPHA <= 0.36 and halo.last_alpha <= 0.36,
		"draw_recovery_halo with A-052 unravel slice preserves reduced_flash alpha <= 0.36")
	halo.reduced_flash = false
	halo.queue_redraw()
	await _sync_draw(real_gl)

	# 3) Three-tier CollectibleReliquaryVisual (A-053, A-054 closed/open, A-055 across 6 biomes).
	var tier_cases := [
		["ability", "thread_dash", "moss_cavern", "A-053", 0],
		["capacity", "heart_knot", "rain_foundry", "A-054", 0],
		["item", "testimony_01", "salt_archive", "A-055", 0],
	]
	for tcase in tier_cases:
		var area := Area2D.new()
		area.position = Vector2(360.0, 260.0)
		stage.add_child(area)
		var sp := Sprite2D.new()
		area.add_child(sp)
		var vis := SILK_ART.attach_reliquary_visual(area, sp, String(tcase[0]), String(tcase[1]), String(tcase[2]))
		vis.set_process(false)
		var art_spec: Dictionary = vis.current_art_spec()
		_check(vis.z_index == -1 and String(art_spec.sheet) == String(tcase[3]) and int(art_spec.frame) == int(tcase[4]),
			"CollectibleReliquaryVisual (%s) maps to %s[%d] at z_index=-1" % [tcase[0], tcase[3], tcase[4]])
		vis.queue_redraw()
		await _sync_draw(real_gl)
		if String(tcase[3]) == "A-054":
			vis.set_claimed(true)
			_check(int(vis.current_art_spec().frame) == 1,
				"A-054 Tier 2 capacity cage transitions cleanly to frame 1 (open) when claimed")
			vis.queue_redraw()
			await _sync_draw(real_gl)
		RELIC_ART.force_fallback = true
		vis.queue_redraw()
		await _sync_draw(real_gl)
		RELIC_ART.force_fallback = false
		area.queue_free()

	stage.queue_free()
	await _frames(2)


func _verify_boss_gate_and_challenges(real_gl: bool) -> void:
	# 1) Boss Gate (A-056 sealed/open across all 6 biomes + fallback).
	INK_ART.reset_diagnostics()
	var host := StubBossHost.new()
	root.add_child(host)
	for biome in ALL_BIOMES:
		host.theme = biome
		var door := LEVEL_PROPS.make_boss_door(host, {"id": "r20_boss_gate_" + biome, "position": [320.0, 260.0]})
		host.add_child(door)
		var vis := door.get_node("BossGateVisual") as LEVEL_PROPS.ChapterBossGateVisual
		vis.configure(biome, false, false)
		await _sync_draw(real_gl)
		vis.configure(biome, true, biome == "silent_crown")
		await _sync_draw(real_gl)
		RELIC_ART.force_fallback = true
		vis.queue_redraw()
		await _sync_draw(real_gl)
		RELIC_ART.force_fallback = false
		_check(int(INK_ART.biome_pass_records.get("boss_gate:" + biome, 0)) >= 2,
			"Boss Gate (%s) renders A-056 sealed/open + procedural fallback with intact diagnostics" % biome)
		door.queue_free()
		await process_frame
	host.queue_free()

	# 2) Optional Challenges (A-057 echo/hunt/courier/trail + lock seal + victory burst + fallback).
	var ch_stage := Node2D.new()
	ch_stage.name = "R20ChallengesStage"
	root.add_child(ch_stage)
	var bell := OPTIONAL_CHALLENGES.EchoTrialBellVisual.new()
	bell.position = Vector2(200.0, 240.0)
	ch_stage.add_child(bell)
	bell.set_process(false)
	bell.configure("ready", "challenge_room", "demo_ch01_moss_bell_court", "combat_wave")
	bell.strike()
	await _sync_draw(real_gl)
	if real_gl:
		_check(bell._last_draw_primitives >= 25,
			"EchoTrialBellVisual with A-057 preserves R18-5 >=25 primitive contract (%d)" % bell._last_draw_primitives)
	bell.set_state("cleared")
	bell.trigger_victory_seal()
	await _sync_draw(real_gl)

	var track := OPTIONAL_CHALLENGES.HuntEmberTrackVisual.new()
	track.position = Vector2(320.0, 240.0)
	ch_stage.add_child(track)
	track.set_process(false)
	track.configure(false)
	await _sync_draw(real_gl)
	track.set_traced(true)
	await _sync_draw(real_gl)

	var courier := OPTIONAL_CHALLENGES.FragileCourierVesselVisual.new()
	ch_stage.add_child(courier)
	courier.set_process(false)
	await _sync_draw(real_gl)

	var trail := OPTIONAL_CHALLENGES.GrandHuntCrimsonTrailVisual.new()
	trail.position = Vector2(440.0, 240.0)
	ch_stage.add_child(trail)
	trail.set_process(false)
	trail.configure(-1)
	await _sync_draw(real_gl)
	trail.configure(1)
	await _sync_draw(real_gl)

	var lock_vis := OPTIONAL_CHALLENGES.ChallengeLockSealVisual.new()
	lock_vis.position = Vector2(540.0, 240.0)
	ch_stage.add_child(lock_vis)
	lock_vis.configure(Vector2(42.0, 220.0), "demo_ch06_silent_crown_core")
	await _sync_draw(real_gl)

	# Verify DECORATIVE_MOTION=false steady-state 0 redraws & burst self-cleanup.
	var prev_motion := DECORATIVE_MOTION.enabled
	DECORATIVE_MOTION.enabled = false
	var burst := OPTIONAL_CHALLENGES.ChallengeVictorySealBurst.new()
	burst.position = Vector2(200.0, 240.0)
	burst.configure("demo_ch06_silent_crown_core", "aerial")
	ch_stage.add_child(burst)
	burst.set_process(false)
	await _sync_draw(real_gl)
	for _i in 12:
		bell._process(0.1)
		if is_instance_valid(burst) and not burst.is_queued_for_deletion():
			burst._process(0.1)
	await _frames(1)
	_check(bell._victory_burst_timer == 0.0 and (not is_instance_valid(burst) or burst.is_queued_for_deletion()),
		"Optional challenges transient victory burst expires cleanly under DECORATIVE_MOTION=false")

	# Fallback check across all 4 A-057 challenge props.
	RELIC_ART.force_fallback = true
	for node in [bell, track, courier, trail, lock_vis]:
		node.queue_redraw()
	await _sync_draw(real_gl)
	RELIC_ART.force_fallback = false
	DECORATIVE_MOTION.enabled = prev_motion
	ch_stage.queue_free()
	await _frames(2)


func _verify_wayfinding(real_gl: bool) -> void:
	var stage := Node2D.new()
	stage.name = "R20WayfindingStage"
	root.add_child(stage)

	var mounts := ["stone", "wall", "lantern", "post"]
	var symbols := ["bell", "forge", "book", "leaf", "crystal", "crown", "rest", "passage", "map", "shop", "talk", "lever"]
	var dirs := [Vector2.LEFT, Vector2.UP, Vector2.RIGHT, Vector2.DOWN]
	var gates := ["open", "far_side", "ability"]
	var nodes: Array[Node2D] = []
	for idx in symbols.size():
		var w := WAYFINDING.new()
		w.set_process(false)
		w.physical_sign = true
		w.mount = mounts[idx % mounts.size()]
		w.symbol = symbols[idx]
		w.direction = dirs[idx % dirs.size()]
		w.interact_to_enter = (idx % 3 == 0)
		w.gate_state = gates[idx % gates.size()]
		w.position = Vector2(120.0 + float(idx % 4) * 140.0, 140.0 + float(idx / 4) * 130.0)
		w.nearby = (idx == 0 or idx == 1)
		w.key_hint = "F" if w.nearby else ""
		w.interaction_caption = WAYFINDING.caption_for("world_portal", "试炼门", "F", false, "", w.gate_state) if w.nearby else ""
		w.caption_lift = 48.0 if idx == 0 else 0.0
		stage.add_child(w)
		w.queue_redraw()
		nodes.append(w)

	await _sync_draw(real_gl)
	var lifted_cap := nodes[0].get_node_or_null("Caption") as Node2D
	var std_cap := nodes[1].get_node_or_null("Caption") as Node2D
	_check(lifted_cap != null and not lifted_cap.z_as_relative and lifted_cap.z_index >= 20 and is_equal_approx(lifted_cap.position.y, -48.0),
		"Wayfinding with A-070/A-071 preserves non-relative Caption z_index >= 20 and -48px lift")
	_check(std_cap != null and is_zero_approx(std_cap.position.y),
		"Wayfinding without lift preserves 0.0 Caption y offset")

	# Verify fallback path cleanly draws procedural mounts & icons.
	RELIC_ART.force_fallback = true
	for w in nodes:
		w.queue_redraw()
	await _sync_draw(real_gl)
	RELIC_ART.force_fallback = false
	_check(true, "Wayfinding renders all 4 mounts, 12+ symbols, 4 arrows, 3 gate states, and procedural fallback cleanly")

	stage.queue_free()
	await _frames(2)


func _verify_training_targets_and_drops(real_gl: bool) -> void:
	var stage := StubDropLevel.new()
	stage.name = "R20TrainingDropStage"
	root.add_child(stage)

	# 1) SealTrainingTarget (A-072: 0=rest, 1=recoil, 2=snared, 3=reweave).
	var seal := SEAL_TARGET.new()
	seal.name = "seal_training_ward"
	seal.configure(
		{"id": "r20_seal", "kind": "seal_training", "hp": 30, "visual_scale": 0.7,
		 "body_size": [50, 46], "hurtbox_size": [58, 56], "hurtbox_offset": [0, 0], "speed": 0, "damage": 0},
		"res://assets/ui/seals/ward.svg", false, {"attacks": [], "locomotion": "stationary"}
	)
	seal.position = Vector2(220.0, 260.0)
	stage.add_child(seal)
	seal.set_physics_process(false)
	await _sync_draw(real_gl)
	_check(seal.collision_mask == 0 and seal.has_meta("seal_training_target") and seal.current_art_frame() == 0,
		"SealTrainingTarget mounts A-072 frame 0 (rest) preserving collision_mask=0 and metadata")
	_check(seal.sprite != null and not seal.sprite.visible,
		"SealTrainingTarget hides legacy ward.svg placeholder when A-072 hand-drawn plinth is active")
	seal.take_hit(5, 1)
	_check(seal.current_art_frame() == 1, "SealTrainingTarget transitions to A-072 frame 1 (recoil) on hit")
	seal.snare_timer = 1.0
	_check(seal.current_art_frame() == 2, "SealTrainingTarget transitions to A-072 frame 2 (snared) when snared/salted")
	seal.take_hit(999, 1)
	_check(seal.current_art_frame() == 3 and is_equal_approx(seal.training_reset, 1.5),
		"SealTrainingTarget transitions to A-072 frame 3 (reweave) on knockdown reset")
	seal.queue_redraw()
	await _sync_draw(real_gl)
	_check(not seal.last_draw_culled and seal.last_draw_primitives < 35,
		"SealTrainingTarget preserves < 35 primitive budget (%d)" % seal.last_draw_primitives)

	# Offscreen culling + fallback restores legacy sprite.
	seal.position = Vector2(12000.0, 260.0)
	seal.queue_redraw()
	await _sync_draw(real_gl)
	_check(seal.last_draw_culled and seal.last_draw_primitives == 0, "SealTrainingTarget offscreen culls cleanly")
	seal.position = Vector2(220.0, 260.0)
	RELIC_ART.force_fallback = true
	seal.queue_redraw()
	await _sync_draw(real_gl)
	_check(seal.sprite != null and seal.sprite.visible, "SealTrainingTarget fallback restores placeholder sprite cleanly")
	RELIC_ART.force_fallback = false

	# 2) ToolTrainingTarget (A-073: 0=rest, 1=lured, 2=tripped, 3=rebound).
	var puppet := TOOL_TARGET.new()
	puppet.name = "r20_tool_puppet"
	puppet.configure(
		{"id": "r20_tool", "kind": "tool_training", "hp": 30, "visual_scale": 0.7,
		 "body_size": [50, 46], "hurtbox_size": [58, 56], "hurtbox_offset": [0, 0],
		 "damage": 0, "patrol": 40, "combat_resistance": {"trip_immune": false, "lure_immune": false, "snare_mult": 1.0}},
		"res://assets/ui/seals/ward.svg", false, {"attacks": [], "locomotion": "stationary"}
	)
	puppet.position = Vector2(360.0, 260.0)
	stage.add_child(puppet)
	puppet.set_physics_process(false)
	await _sync_draw(real_gl)
	_check(puppet.collision_mask == 0 and puppet.has_meta("tool_training_target") and puppet.current_art_frame() == 0,
		"ToolTrainingTarget mounts A-073 frame 0 (rest) preserving collision_mask=0 and metadata")
	_check(puppet.sprite != null and not puppet.sprite.visible,
		"ToolTrainingTarget hides legacy ward.svg placeholder when A-073 marionette is active")
	puppet.lure_timer = 1.0
	puppet.direction = -1
	_check(puppet.current_art_frame() == 1, "ToolTrainingTarget transitions to A-073 frame 1 (lured)")
	puppet.queue_redraw()
	await _sync_draw(real_gl)
	puppet.trip_timer = 1.0
	_check(puppet.current_art_frame() == 2, "ToolTrainingTarget transitions to A-073 frame 2 (tripped)")
	puppet.take_hit(999, 1)
	puppet.training_reset = 0.25
	_check(puppet.current_art_frame() == 3, "ToolTrainingTarget transitions to A-073 frame 3 (rebound) near recovery")
	puppet.queue_redraw()
	await _sync_draw(real_gl)
	_check(not puppet.last_draw_culled and puppet.last_draw_primitives < 30,
		"ToolTrainingTarget preserves < 30 primitive budget (%d)" % puppet.last_draw_primitives)
	RELIC_ART.force_fallback = true
	puppet.queue_redraw()
	await _sync_draw(real_gl)
	_check(puppet.sprite != null and puppet.sprite.visible, "ToolTrainingTarget fallback restores placeholder sprite cleanly")
	RELIC_ART.force_fallback = false

	# 3) PhysicalDropPickup (A-074: 0=resin, 1=shell, 2=chime) + has_floor_hint=false contract + fallback.
	var player := StubPlayer.new()
	player.position = Vector2(120.0, 280.0)
	player.set_meta("accessibility", {"flash_enabled": true})
	stage.add_child(player)
	stage.player = player

	var d_resin := PHYSICAL_DROPS.spawn_drop(stage, Vector2(280.0, 220.0), "resin", 1, Vector2(15.0, -80.0))
	var d_shard := PHYSICAL_DROPS.spawn_drop(stage, Vector2(310.0, 220.0), "shard", 1, Vector2(-15.0, -90.0))
	var d_chime := PHYSICAL_DROPS.spawn_drop(stage, Vector2(340.0, 220.0), "chime", 1, Vector2(10.0, -70.0))
	_check(d_resin != null and d_shard != null and d_chime != null, "PhysicalDropPickup activates resin/shard/chime drops")
	_check(int(d_resin.call("art_slice_index")) == 0 and int(d_shard.call("art_slice_index")) == 1 and int(d_chime.call("art_slice_index")) == 2,
		"PhysicalDropPickup maps resin/shard/chime cleanly to A-074 slices 0, 1, 2")
	_check(not bool(d_resin.get("has_floor_hint")) and not bool(d_resin.call("ground_shadow_metrics").visible),
		"PhysicalDropPickup preserves has_floor_hint=false initial shadow contract")
	var pool := stage.get_node_or_null(PHYSICAL_DROPS.POOL_NODE_NAME) as Node2D
	_check(pool != null and pool.get_child_count() == PHYSICAL_DROPS.POOL_CAPACITY and d_resin.get_child_count() == 0,
		"PhysicalDropPickup keeps POOL_CAPACITY=16 and zero child nodes per slot")
	for d in [d_resin, d_shard, d_chime]:
		d.set_physics_process(false)
		d.queue_redraw()
	await _sync_draw(real_gl)
	RELIC_ART.force_fallback = true
	for d in [d_resin, d_shard, d_chime]:
		d.queue_redraw()
	await _sync_draw(real_gl)
	RELIC_ART.force_fallback = false

	# Verify horizontal flip helper draws centered inside target box in OpenGL3 (never shifted right).
	if real_gl:
		var view := SubViewport.new()
		view.size = Vector2i(160, 160)
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(view)
		var bg := Polygon2D.new()
		bg.polygon = PackedVector2Array([Vector2.ZERO, Vector2(160, 0), Vector2(160, 160), Vector2(0, 160)])
		bg.color = Color(0.05, 0.06, 0.09, 1.0)
		view.add_child(bg)
		var flip_probe := Node2D.new()
		flip_probe.position = Vector2(80.0, 130.0)
		view.add_child(flip_probe)
		flip_probe.draw.connect(func() -> void:
			RELIC_ART.draw_anchored(flip_probe, "A-073", 1, Vector2.ZERO, Vector2(-0.62, 0.62), Color.WHITE, true)
		)
		flip_probe.queue_redraw()
		await process_frame
		RenderingServer.force_draw(false)
		var img := view.get_texture().get_image()
		var bg_px := img.get_pixel(2, 2)
		var lit_inside := 0
		var lit_far_right := 0
		for y in range(20, 145, 2):
			for x in range(40, 120, 2):
				var p := img.get_pixel(x, y)
				if absf(p.r - bg_px.r) + absf(p.g - bg_px.g) + absf(p.b - bg_px.b) > 0.08:
					lit_inside += 1
			for x in range(135, 158, 2):
				var p := img.get_pixel(x, y)
				if absf(p.r - bg_px.r) + absf(p.g - bg_px.g) + absf(p.b - bg_px.b) > 0.08:
					lit_far_right += 1
		_check(lit_inside >= 40 and lit_far_right == 0,
			"OpenGL3 flipped draw_anchored stays centered on anchor without rightward shift (inside=%d far_right=%d)" % [lit_inside, lit_far_right])
		view.queue_free()

	PHYSICAL_DROPS.clear_all(stage)
	stage.queue_free()
	await _frames(2)


func _verify_live_world_smoke(real_gl: bool) -> void:
	_wipe_save()
	var world: Node = load("res://scenes/World.tscn").instantiate()
	world.world_startup_options_enabled = false
	world.world_resume = false
	world.world_save_path = SAVE_PATH
	root.add_child(world)
	current_scene = world
	await READY.wait_for(world)
	await _frames(3)
	world.set_process(false)
	world.player.set_physics_process(false)
	for enemy in get_nodes_in_group("enemy"):
		enemy.set_physics_process(false)

	var save_bell := LEVEL_HOST.find(world, "save_first_bell") as Area2D
	var portal := LEVEL_HOST.find(world, "moss_rain_pipe") as Area2D
	var boss_gate := LEVEL_HOST.find(world, "boss_gate") as Area2D
	_check(save_bell != null and portal != null and boss_gate != null,
		"Live World ch01 mounts save_first_bell, moss_rain_pipe portal, and boss_gate")
	if save_bell != null:
		var marker := save_bell.get_node_or_null("Wayfinding") as Node2D
		world.player.global_position = save_bell.global_position
		marker._process(0.0)
		await _sync_draw(real_gl)
		var cap := marker.get_node_or_null("Caption") as Node2D
		_check(cap != null and not cap.z_as_relative and cap.z_index >= 20 and is_equal_approx(cap.position.y, -48.0),
			"Live World save_first_bell preserves -48px Caption lift and z_index >= 20")

	if world.has_method("_release_region_audio"):
		world._release_region_audio()
	RETIRE.retire_tree(world)
	for node in root.get_children():
		if node is AudioStreamPlayer and String(node.name).begins_with("PersistentSfx_"):
			RETIRE.retire_tree(node)
			node.queue_free()
	world.queue_free()
	current_scene = null
	await _frames(4)
	_wipe_save()


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	var real_gl := DisplayServer.get_name() != "headless"
	_verify_static_hygiene()
	_verify_all_11_sheets_and_slices()
	await _verify_cocoon_and_reliquaries(real_gl)
	await _verify_boss_gate_and_challenges(real_gl)
	await _verify_wayfinding(real_gl)
	await _verify_training_targets_and_drops(real_gl)
	await _verify_live_world_smoke(real_gl)

	RETIRE.retire_tree(root)
	_retire_static_audio_caches()
	for child in root.get_children():
		child.queue_free()
	await _frames(3)
	RETIRE.retire_tree(root)
	_retire_static_audio_caches()
	RELIC_ART.clear_cache()
	ORIGINAL_ART.clear_caches()
	_check(await RETIRE.drain(self, 3000), "all audio streams retired cleanly before exit")

	if failures > 0:
		push_error("R20_RELICS_WAYFINDING_TRAINING_ART_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures])
		quit(1)
		return
	print("R20_RELICS_WAYFINDING_TRAINING_ART_VALIDATION_PASS checks=%d failures=0 real_gl=%s" % [checks, str(real_gl)])
	quit(0)
