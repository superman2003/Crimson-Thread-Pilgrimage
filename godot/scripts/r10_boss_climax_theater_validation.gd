extends SceneTree
## Wave D — R10-3 Validation Suite:
##   1. BossClimaxTheater triggers Poise-Break Stagger Rupture on apply_stagger(1.0)
##      without altering trip_timer, state_timer, hp, knockback_velocity, hurtbox, or
##      boss_blink_wound_receipt, nudges player.feel trauma (respecting camera_shake &
##      flash_enabled), and cleans up kneel indicators on trip_timer expiry & Boss reset.
##   2. All 6 Boss kinds emit distinct chapter-themed Phase 2 (and silent_crown_core
##      Phase 3 crimson-gold triad) Awakening Surges on battle_phase transitions,
##      zero collision/particle nodes, flash_enabled=false / reduced-motion <=0.38
##      alpha clamping, and clean timer freezing under overlays / reduced motion.
##   3. level_boss.gd automatically mounts BossClimaxTheater in real World & Boss Trial,
##      stages gate lock & unseal flourishes without interfering with RitualSetpieces
##      single-nameplate (#936) or DefeatedBossHusk (#926), and frees cleanly on unload.
##   4. pilgrimage_chrome.gd boss_frame & boss_trail render phase lockets (sealed vs
##      fractured across phase_marks) and wound-burn afterglow trail while keeping
##      has_active_motion() == false and 0 idle redraws at steady state.

const PLAYER_SCENE := preload("res://scenes/Player.tscn")
const ENEMY_SCRIPT := preload("res://scripts/enemy_actor.gd")
const THEATER := preload("res://scripts/boss_climax_theater.gd")
const CHROME := preload("res://scripts/pilgrimage_chrome.gd")
const RITUALS := preload("res://scripts/ritual_setpieces.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const ORIGINAL_ART := preload("res://scripts/hand_drawn_assets.gd")
const BLADE_ARC := preload("res://scripts/player_blade_arc.gd")
const CONTACT_ART := preload("res://scripts/player_contact_art.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")
const AUDIO_DIRECTOR := preload("res://scripts/audio_director.gd")

const SAVE_PATH := "user://r10_boss_climax_theater_validation.json"
const ALL_BOSS_KINDS := [
	"rust_crown_guardian",
	"sunken_hammer_smith",
	"saltwhite_contract_judge",
	"broken_string_gardener",
	"silent_pilgrim_commander",
	"silent_crown_core",
]

var checks := 0
var failures := 0


class FlatTerrain extends Node:
	var floor_y := 340.0

	func floor_height(_x: float, _y: float, _depth: float) -> float:
		return floor_y


class ArenaHost extends Node2D:
	var chapter_terrain: Node = null
	var active_overlay: String = ""
	var world_loading: bool = false
	var chapter_transitioning: bool = false
	var demo_complete: bool = false
	var pending_enemy_respawn: bool = false
	var boss_spawned: bool = true
	var player: Node = null
	var boss_actor: Node = null
	var toasts: Array[String] = []

	func _toast(message: String) -> void:
		toasts.append(message)


class RecordingFeel extends Node:
	var traumas: Array[float] = []
	var hitstops: Array[float] = []

	func add_trauma(amount: float) -> void:
		traumas.append(amount)

	func hitstop(duration_ms: float, _scale: float = 0.05) -> void:
		hitstops.append(duration_ms)


class LockPlayerStub extends Node2D:
	var hp: int = 5
	var ui_input_locked: bool = false


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		push_error("R10_3_FAIL: " + label)


func _frames(count: int = 2) -> void:
	for _i in count:
		await physics_frame
		await process_frame


func _render_canvas_items() -> void:
	await process_frame
	if DisplayServer.get_name() != "headless":
		RenderingServer.force_draw(false)


func _has_forbidden_descendant(node: Node) -> bool:
	if node is CollisionObject2D or node is CollisionShape2D or node is CollisionPolygon2D:
		return true
	if node is GPUParticles2D or node is CPUParticles2D:
		return true
	for child in node.get_children():
		if _has_forbidden_descendant(child):
			return true
	return false


func _static_floor(pos: Vector2, size_val: Vector2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = pos
	body.collision_layer = 17
	body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size_val
	shape.shape = rect
	body.add_child(shape)
	return body


func _spawn_boss(host: Node, profiles: Dictionary, kind: String, pos: Vector2, hp_val: int = 120, extra_profile: Dictionary = {}) -> Area2D:
	var profile: Dictionary = profiles.get(kind, {}).duplicate(true)
	profile.merge(extra_profile, true)
	var boss := Area2D.new()
	boss.position = pos
	boss.set_script(ENEMY_SCRIPT)
	var cfg := {"id": "r10_" + kind + "_" + str(checks), "kind": kind, "hp": hp_val, "damage": 1}
	if not extra_profile.is_empty():
		cfg["encounter_profile"] = extra_profile.duplicate(true)
	boss.configure(cfg, "", true, profile)
	if not extra_profile.is_empty():
		boss.ai_profile.merge(extra_profile, true)
	host.add_child(boss)
	boss.set_physics_process(false)
	boss.arena_min_x = 80.0
	boss.arena_max_x = 1200.0
	return boss


func _cleanup_save_files() -> void:
	for suffix in ["", ".bak", ".tmp"]:
		var global_path := ProjectSettings.globalize_path(SAVE_PATH + suffix)
		if FileAccess.file_exists(global_path):
			DirAccess.remove_absolute(global_path)


func _retire_static_audio_caches() -> void:
	for cached_stream in AUDIO_DIRECTOR._stream_cache.values():
		if cached_stream is Object:
			RETIRE._track(cached_stream, "stream")
	for cached_voice in AUDIO_DIRECTOR._npc_voice_cache.values():
		if cached_voice is Object:
			RETIRE._track(cached_voice, "stream")
	AUDIO_DIRECTOR._stream_cache.clear()
	AUDIO_DIRECTOR._npc_voice_cache.clear()


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	root.size = Vector2i(1280, 720)
	_cleanup_save_files()
	var saved_motion := MOTION.enabled
	MOTION.enabled = true

	await _test_stagger_rupture_readonly_and_cleanup()
	await _test_six_boss_phase_surges_accessibility_and_freeze()
	await _test_gothic_filigree_boss_chrome_lockets_and_trail()
	await _test_boss_trial_and_world_gate_integration()

	MOTION.enabled = saved_motion
	Engine.time_scale = 1.0
	_cleanup_save_files()
	RETIRE.retire_tree(root)
	_retire_static_audio_caches()
	await _frames(3)
	RETIRE.retire_tree(root)
	_retire_static_audio_caches()
	ORIGINAL_ART.textures.clear()
	ORIGINAL_ART.frame_cache.clear()
	ORIGINAL_ART.manifest_cache.clear()
	ORIGINAL_ART.recent_region_assets.clear()
	BLADE_ARC._material_cache.clear()
	CONTACT_ART._add_material = null
	_check(await RETIRE.drain(self, 3000), "all audio streams and playbacks retired cleanly")

	if failures > 0:
		print("R10_BOSS_CLIMAX_THEATER_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures])
		quit(1)
		return
	print("R10_BOSS_CLIMAX_THEATER_VALIDATION_PASS checks=%d failures=0" % checks)
	quit(0)


func _test_stagger_rupture_readonly_and_cleanup() -> void:
	var profiles: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/original_creature_combat.json"))
	var host := ArenaHost.new()
	host.name = "R10StaggerStage"
	var terrain := FlatTerrain.new()
	terrain.floor_y = 340.0
	host.chapter_terrain = terrain
	host.add_child(terrain)
	root.add_child(host)

	var floor_body := _static_floor(Vector2(640.0, 362.0), Vector2(1600.0, 44.0))
	host.add_child(floor_body)

	var player: CharacterBody2D = PLAYER_SCENE.instantiate()
	host.add_child(player)
	host.player = player
	player.global_position = Vector2(360.0, 340.0)
	player.velocity = Vector2.ZERO
	await _frames(3)
	player.set_physics_process(false)

	var feel_probe := RecordingFeel.new()
	host.add_child(feel_probe)
	player.feel = feel_probe
	player.set_meta("accessibility", {"camera_shake": 0.5, "flash_enabled": true})

	# Compare control Boss (no theater) vs observed Boss (with BossClimaxTheater) on apply_stagger(1.0).
	var control_boss := _spawn_boss(host, profiles, "rust_crown_guardian", Vector2(540.0, 300.0), 140)
	var observed_boss := _spawn_boss(host, profiles, "rust_crown_guardian", Vector2(540.0, 300.0), 140)
	var receipt_seed: Array[bool] = [true, false, true]
	control_boss.boss_blink_wound_receipt = receipt_seed.duplicate()
	observed_boss.boss_blink_wound_receipt = receipt_seed.duplicate()
	host.boss_actor = observed_boss

	var theater := THEATER.attach_to_boss(host, observed_boss, host)
	var theater_again := THEATER.attach_to_boss(host, observed_boss, host)
	var theater_nodes := 0
	for child in host.get_children():
		if child.name == THEATER.CONTROLLER_NAME:
			theater_nodes += 1
	_check(theater != null and theater == theater_again and theater_nodes == 1,
		"attach_to_boss mounts BossClimaxTheater idempotently on host")
	_check(not _has_forbidden_descendant(theater) and not theater.is_in_group("enemy") and not theater.is_in_group("hazard"),
		"BossClimaxTheater has zero collision/particle descendants and zero combat groups")

	# Non-poise-break partial stagger (+0.40 < 1.0) must NOT trigger Poise-Break Stagger Rupture.
	observed_boss.apply_stagger(0.40)
	control_boss.apply_stagger(0.40)
	theater._process(1.0 / 60.0)
	_check(not theater.stagger_rupture_active and not theater.stagger_kneel_active and theater.stagger_rupture_count == 0,
		"partial stagger buildup (< 1.0) does not falsely trigger poise-break rupture")

	# Cross 1.0 threshold -> exact frame poise-break kneel transition!
	observed_boss.apply_stagger(0.65)
	control_boss.apply_stagger(0.65)
	theater._process(1.0 / 60.0)
	await _frames(1)

	_check(theater.stagger_rupture_active and theater.stagger_kneel_active and theater.stagger_rupture_count == 1,
		"crossing poise threshold activates Beat A Poise-Break Stagger Rupture and kneel aura")
	_check(is_equal_approx(observed_boss.trip_timer, control_boss.trip_timer)
		and is_equal_approx(observed_boss.trip_timer, 1.85)
		and is_equal_approx(observed_boss.state_timer, control_boss.state_timer)
		and observed_boss.hp == control_boss.hp
		and is_equal_approx(observed_boss.knockback_velocity, control_boss.knockback_velocity)
		and is_equal_approx(observed_boss.boss_stagger_cooldown, control_boss.boss_stagger_cooldown)
		and observed_boss.global_position.is_equal_approx(control_boss.global_position)
		and observed_boss.hurtbox_size.is_equal_approx(control_boss.hurtbox_size)
		and observed_boss.boss_blink_wound_receipt == control_boss.boss_blink_wound_receipt,
		"BossClimaxTheater is 100% read-only on trip_timer, state_timer, hp, knockback_velocity, hurtbox, and wound_receipt")
	_check(theater.last_rupture_nudged_camera and feel_probe.traumas.size() == 1
		and is_equal_approx(feel_probe.traumas[0], THEATER.STAGGER_CAMERA_TRAUMA * 0.5)
		and feel_probe.hitstops.is_empty(),
		"stagger rupture nudges player.feel camera trauma scaled by camera_shake without injecting hitstop")

	# Render frame & mid-kneel persistence (burst finishes at 0.62s while kneel ring persists across 1.85s!).
	theater.queue_redraw()
	await _render_canvas_items()
	for _step in 16:
		theater._process(0.05)
	_check(not theater.stagger_rupture_active and theater.stagger_kneel_active,
		"rupture burst retires after 0.62s while golden-ivory kneel indicator persists across 1.85s punish window")

	# Expiry of 1.85s trip_timer immediately cleans up kneel aura & wisps!
	observed_boss._tick_timers(1.90)
	observed_boss._update_recover(1.90)
	theater._process(1.0 / 60.0)
	_check(observed_boss.trip_timer <= 0.0 and not theater.stagger_kneel_active and not theater.has_any_active_effect(),
		"expiring trip_timer cleanly retires kneel ring and rising breath wisps")

	# Verify camera_shake == 0.0 and Boss reset_for_respawn() immediate cleanup!
	feel_probe.traumas.clear()
	player.set_meta("accessibility", {"camera_shake": 0.0, "flash_enabled": true})
	observed_boss.boss_stagger_cooldown = 0.0
	observed_boss.boss_stagger_meter = 0.0
	observed_boss.hp = observed_boss.max_hp - 10
	observed_boss.apply_stagger(1.0)
	theater._process(1.0 / 60.0)
	_check(theater.stagger_kneel_active and not theater.last_rupture_nudged_camera and feel_probe.traumas.is_empty(),
		"camera_shake == 0.0 suppresses player.feel camera nudge cleanly")
	var resets_before: int = int(theater.reset_count)
	observed_boss.reset_for_respawn()
	theater._process(1.0 / 60.0)
	_check(theater.reset_count == resets_before + 1 and not theater.stagger_kneel_active and not theater.stagger_rupture_active,
		"Boss reset_for_respawn() immediately cleans up active stagger rupture and kneel visuals")

	player.feel = null
	RETIRE.retire_tree(host)
	host.queue_free()
	await _frames(3)


func _test_six_boss_phase_surges_accessibility_and_freeze() -> void:
	var profiles: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/original_creature_combat.json"))
	var host := ArenaHost.new()
	host.name = "R10PhaseSurgeStage"
	var terrain := FlatTerrain.new()
	terrain.floor_y = 340.0
	host.chapter_terrain = terrain
	host.add_child(terrain)
	root.add_child(host)

	var seen_themes := {}
	for kind in ALL_BOSS_KINDS:
		var extra := {}
		if kind == "silent_crown_core":
			extra = {
				"phase_threshold": 0.66,
				"phase_name": "第二乐章 · 百钥齐鸣",
				"phase_three_threshold": 0.33,
				"phase_three_name": "第三乐章 · 寂冠崩解",
			}
		var boss := _spawn_boss(host, profiles, kind, Vector2(620.0, 300.0), 120, extra)
		host.boss_actor = boss
		var theater := THEATER.attach_to_boss(host, boss, host)

		# Transition 1 -> 2
		boss.hp = 54
		boss._check_boss_phase_transition()
		theater._process(1.0 / 60.0)
		theater.queue_redraw()
		await _render_canvas_items()
		await _frames(1)

		_check(boss.battle_phase == 2 and theater.phase_surge_active and theater.last_surge_boss_kind == kind and theater.last_surge_phase == 2,
			kind + " battle_phase 1->2 triggers Phase 2 Awakening Surge")
		_check(not theater.last_surge_theme_id.is_empty() and not seen_themes.has(theater.last_surge_theme_id),
			kind + " emits a distinct chapter-themed Phase 2 Awakening Surge (" + theater.last_surge_theme_id + ")")
		seen_themes[theater.last_surge_theme_id] = kind
		_check(not _has_forbidden_descendant(theater), kind + " surge maintains zero collision and zero particle nodes")

		if kind == "silent_crown_core":
			# Test silent_crown_core Phase 3 transition (2 -> 3) crimson-gold harmonic triad!
			boss.hp = 34
			boss._check_boss_phase_transition()
			theater._process(1.0 / 60.0)
			theater.queue_redraw()
			await _render_canvas_items()
			await _frames(1)
			_check(boss.battle_phase == 3 and theater.phase_surge_active
				and theater.last_surge_phase == 3
				and theater.last_surge_theme_id == "ch06_crown_triad_p3"
				and is_equal_approx(theater.surge_duration, THEATER.SURGE_PHASE3_DURATION),
				"silent_crown_core 2->3 emits intensified Phase 3 crimson-gold harmonic triad surge")
			seen_themes[theater.last_surge_theme_id] = "silent_crown_core_p3"

			# Freeze discipline under modal UI overlay (active_overlay != "") AND reduced motion!
			var frozen_at: float = float(theater.surge_elapsed)
			host.active_overlay = "build"
			theater._process(0.16)
			_check(not theater.should_step_motion() and is_equal_approx(theater.surge_elapsed, frozen_at),
				"modal UI overlay (active_overlay='build') freezes BossClimaxTheater elapsed timers cleanly")
			host.active_overlay = ""
			MOTION.enabled = false
			theater._process(0.16)
			theater.queue_redraw()
			await _render_canvas_items()
			_check(not theater.should_step_motion() and is_equal_approx(theater.surge_elapsed, frozen_at)
				and theater.last_drawn_peak_alpha <= THEATER.MAX_REDUCED_ALPHA + 0.0001,
				"DECORATIVE_MOTION.enabled=false freezes elapsed timers and clamps drawn alpha <= 0.38")
			MOTION.enabled = true

		host.boss_actor = null
		RETIRE.retire_tree(boss)
		boss.queue_free()
		await _frames(1)

	_check(seen_themes.size() == 7, "all 6 Boss Phase 2 themes + silent_crown_core Phase 3 triad are mutually distinct (7/7)")

	# Verify flash_enabled == false alpha clamping (<= 0.38) and flash skip across stagger, surge, and gate flourish!
	host.set_meta("accessibility", {"flash_enabled": false, "camera_shake": 1.0})
	var safe_boss := _spawn_boss(host, profiles, "sunken_hammer_smith", Vector2(620.0, 300.0), 120)
	host.boss_actor = safe_boss
	var safe_theater := THEATER.attach_to_boss(host, safe_boss, host)
	safe_boss.apply_stagger(1.0)
	safe_theater._process(1.0 / 60.0)
	safe_theater.queue_redraw()
	await _render_canvas_items()
	var drawn_ok_a: bool = (DisplayServer.get_name() == "headless") or (float(safe_theater.last_drawn_peak_alpha) > 0.0 and float(safe_theater.last_drawn_peak_alpha) <= THEATER.MAX_REDUCED_ALPHA + 0.0001)
	_check(not safe_theater.last_rupture_used_flash
		and safe_theater.last_rupture_peak_alpha <= THEATER.MAX_REDUCED_ALPHA + 0.0001
		and drawn_ok_a,
		"flash_enabled=false skips rupture flash and clamps Beat A drawn peak alpha <= 0.38")

	safe_boss.hp = 48
	safe_boss._check_boss_phase_transition()
	safe_theater.stage_gate_flourish(true, [Rect2(300.0, 40.0, 46.0, 300.0)])
	safe_theater._process(1.0 / 60.0)
	safe_theater.queue_redraw()
	await _render_canvas_items()
	await _frames(1)
	var drawn_ok_bc: bool = (DisplayServer.get_name() == "headless") or (float(safe_theater.last_drawn_peak_alpha) > 0.0 and float(safe_theater.last_drawn_peak_alpha) <= THEATER.MAX_REDUCED_ALPHA + 0.0001)
	_check(not safe_theater.last_surge_used_flash
		and safe_theater.last_surge_peak_alpha <= THEATER.MAX_REDUCED_ALPHA + 0.0001
		and safe_theater.last_gate_peak_alpha <= THEATER.MAX_REDUCED_ALPHA + 0.0001
		and drawn_ok_bc,
		"flash_enabled=false skips phase surge flash and clamps Beat B & Beat C drawn peak alpha <= 0.38")

	# Reduced-motion (DECORATIVE_MOTION.enabled == false) transient gate flourish expiration regression:
	# both "lock" and post-defeat "unseal" flourishes must stay static (0 intermediate redraws),
	# respect pause/overlay/UI-lock freeze, and expire cleanly with 1 cleanup redraw and 0 lingering effects.
	safe_theater.set_process(false)
	safe_theater.reset_all()
	var lock_player := LockPlayerStub.new()
	host.add_child(lock_player)
	host.player = lock_player
	MOTION.enabled = false
	safe_theater.stage_gate_flourish(true, [Rect2(300.0, 40.0, 46.0, 300.0)])
	await _render_canvas_items()
	var lock_redraws_initial: int = int(safe_theater.redraw_request_count)
	_check(safe_theater.has_active_gate_flourish("lock") and safe_theater.active_gate_flourish_count() == 1
		and not safe_theater.should_step_motion(),
		"reduced-motion gate lock stages static flourish while should_step_motion() remains false")

	# Pause, modal overlay, and ui_input_locked freeze reduced-motion gate timer without redrawing or expiring.
	host.active_overlay = "map"
	for _i in 12:
		safe_theater._process(0.1)
	_check(safe_theater.active_gate_flourish_count() == 1 and int(safe_theater.redraw_request_count) == lock_redraws_initial,
		"modal overlay freezes reduced-motion gate lock expiration timer with 0 extra redraws")
	host.active_overlay = ""

	lock_player.ui_input_locked = true
	for _i in 12:
		safe_theater._process(0.1)
	_check(safe_theater.active_gate_flourish_count() == 1 and int(safe_theater.redraw_request_count) == lock_redraws_initial,
		"player.ui_input_locked freezes reduced-motion gate lock expiration timer with 0 extra redraws")
	lock_player.ui_input_locked = false

	paused = true
	for _i in 12:
		safe_theater._process(0.1)
	paused = false
	_check(safe_theater.active_gate_flourish_count() == 1 and int(safe_theater.redraw_request_count) == lock_redraws_initial,
		"SceneTree.paused freezes reduced-motion gate lock expiration timer with 0 extra redraws")

	# Unpaused intermediate frames (< 0.88s) advance expiration silently with 0 intermediate redraws.
	for _i in 8:
		safe_theater._process(0.1)
	_check(safe_theater.has_active_gate_flourish("lock") and int(safe_theater.redraw_request_count) == lock_redraws_initial,
		"reduced-motion gate lock stays static with 0 intermediate redraws prior to 0.88s expiry")

	# Crossing 0.88s removes the lock flourish and triggers exactly 1 cleanup redraw.
	safe_theater._process(0.1)
	await _render_canvas_items()
	var lock_cleared_draw: bool = (DisplayServer.get_name() == "headless") or is_zero_approx(float(safe_theater.last_drawn_peak_alpha))
	_check(not safe_theater.has_active_gate_flourish("lock") and safe_theater.active_gate_flourish_count() == 0
		and not safe_theater.has_any_active_effect()
		and int(safe_theater.redraw_request_count) == lock_redraws_initial + 1
		and lock_cleared_draw,
		"reduced-motion gate lock expires cleanly at >=0.88s with 1 cleanup redraw and 0 lingering effects")

	# Post-defeat doorway unseal flourish under reduced motion (boss defeated / cleared):
	safe_boss.hp = 0
	safe_boss.dying = true
	host.boss_actor = null
	safe_theater.stage_gate_flourish(false, [Rect2(300.0, 40.0, 46.0, 300.0), Rect2(940.0, 40.0, 46.0, 300.0)])
	await _render_canvas_items()
	var unseal_redraws_initial: int = int(safe_theater.redraw_request_count)
	_check(safe_theater.has_active_gate_flourish("unseal") and safe_theater.active_gate_flourish_count() == 2
		and not safe_theater.should_step_motion(),
		"reduced-motion post-defeat gate unseal stages static doorway cues while should_step_motion() remains false")
	for _i in 9:
		safe_theater._process(0.1)
	_check(safe_theater.active_gate_flourish_count() == 2 and int(safe_theater.redraw_request_count) == unseal_redraws_initial,
		"reduced-motion gate unseal keeps doorway cues static with 0 intermediate redraws before 0.96s expiry")
	safe_theater._process(0.1)
	await _render_canvas_items()
	var unseal_cleared_draw: bool = (DisplayServer.get_name() == "headless") or is_zero_approx(float(safe_theater.last_drawn_peak_alpha))
	_check(not safe_theater.has_active_gate_flourish("unseal") and safe_theater.active_gate_flourish_count() == 0
		and not safe_theater.has_any_active_effect()
		and int(safe_theater.redraw_request_count) == unseal_redraws_initial + 1
		and unseal_cleared_draw,
		"reduced-motion post-defeat gate unseal expires cleanly at >=0.96s with 1 cleanup redraw and 0 lingering effects")
	for _i in 4:
		safe_theater._process(0.1)
	_check(int(safe_theater.redraw_request_count) == unseal_redraws_initial + 1,
		"reduced-motion theater stays completely idle (0 extra redraws) after gate unseal expires")
	MOTION.enabled = true
	safe_theater.set_process(true)

	RETIRE.retire_tree(host)
	host.queue_free()
	await _frames(2)


func _test_gothic_filigree_boss_chrome_lockets_and_trail() -> void:
	var hud_stage := Control.new()
	hud_stage.name = "R10BossChromeStage"
	hud_stage.size = Vector2(1280.0, 720.0)
	root.add_child(hud_stage)

	var trail := CHROME.new()
	trail.kind = "boss_trail"
	trail.position = Vector2(468.0, 628.0)
	trail.size = Vector2(344.0, 7.0)
	hud_stage.add_child(trail)

	var frame := CHROME.new()
	frame.kind = "boss_frame"
	frame.position = Vector2(456.0, 621.0)
	frame.size = Vector2(368.0, 21.0)
	frame.phase_marks = PackedFloat32Array([0.33, 0.66])
	hud_stage.add_child(frame)

	# 1. Steady state at full HP (hp_ratio = 1.0, trail_ratio = 1.0): 0 active motion, 0 redraws, both lockets sealed.
	trail.hp_ratio = 1.0
	trail.trail_ratio = 1.0
	frame.hp_ratio = 1.0
	trail.queue_redraw()
	frame.queue_redraw()
	await _render_canvas_items()
	await _frames(1)

	var lockets_full: Array[Dictionary] = frame.boss_phase_locket_states()
	_check(lockets_full.size() == 2 and bool(lockets_full[0].sealed) and bool(lockets_full[1].sealed),
		"boss_frame at 100% HP renders both 0.33 and 0.66 phase lockets in sealed gold/bone state")
	_check(not bool(trail.boss_trail_state().active),
		"boss_trail at trail_ratio == hp_ratio keeps wound-burn afterglow inactive")
	var frame_redraws_0: int = int(frame._motion_redraws)
	var trail_redraws_0: int = int(trail._motion_redraws)
	for _i in 6:
		frame.tick_motion(0.08)
		trail.tick_motion(0.08)
	_check(not frame.has_active_motion() and not trail.has_active_motion()
		and frame._motion_redraws == frame_redraws_0 and trail._motion_redraws == trail_redraws_0,
		"steady-state boss_frame and boss_trail report has_active_motion() == false with 0 idle redraws")

	# 2. Mid-fight strike drops hp_ratio to 0.50 while trail_ratio lags at 0.82 -> 0.66 fractures, wound-burn sears!
	trail.hp_ratio = 0.50
	trail.trail_ratio = 0.82
	frame.hp_ratio = 0.50
	trail.queue_redraw()
	frame.queue_redraw()
	await _render_canvas_items()
	await _frames(1)

	var lockets_mid: Array[Dictionary] = frame.boss_phase_locket_states()
	var burn_st: Dictionary = trail.boss_trail_state()
	_check(bool(lockets_mid[0].sealed) and bool(lockets_mid[1].fractured) and String(lockets_mid[1].state) == "fractured",
		"crossing 0.66 threshold fractures 0.66 locket into split-diamond copper crest while 0.33 stays sealed")
	_check(bool(burn_st.active) and float(burn_st.width) > 105.0 and trail.has_active_motion() and not frame.has_active_motion(),
		"lagging trail_ratio > hp_ratio activates luminous wound-burn gradient while boss_frame stays motion-free")

	# 3. Trail catches up & Boss crosses Phase 3 (hp_ratio = 0.24, trail_ratio = 0.24) -> both fractured, steady state!
	trail.hp_ratio = 0.24
	trail.trail_ratio = 0.24
	frame.hp_ratio = 0.24
	trail.tick_motion(0.05)
	trail.queue_redraw()
	frame.queue_redraw()
	await _render_canvas_items()
	await _frames(1)

	var lockets_low: Array[Dictionary] = frame.boss_phase_locket_states()
	_check(bool(lockets_low[0].fractured) and bool(lockets_low[1].fractured),
		"crossing 0.33 threshold fractures both phase lockets")
	var settled_redraws: int = int(trail._motion_redraws)
	for _i in 5:
		trail.tick_motion(0.08)
	_check(not bool(trail.boss_trail_state().active) and not trail.has_active_motion() and trail._motion_redraws == settled_redraws,
		"settled boss_trail returns to has_active_motion() == false with 0 extra redraws")

	hud_stage.queue_free()
	await _frames(1)


func _test_boss_trial_and_world_gate_integration() -> void:
	# 1. Real Boss Trial scene (Main.tscn + demo_ch01_boss_trial.json): auto-mount, lock flourish, single-nameplate, defeat unseal & husk!
	var trial: Node = load("res://scenes/Main.tscn").instantiate()
	trial.set("config_path", "res://data/demo_ch01_boss_trial.json")
	trial.set("boss_trial_mode", true)
	root.add_child(trial)
	await preload("res://scripts/world_ready_validation_helper.gd").wait_for(trial)
	await _frames(3)

	var t_theater := THEATER.find_controller(trial)
	var t_rituals := RITUALS.find_controller(trial)
	_check(t_theater != null and is_instance_valid(t_theater),
		"level_boss.gd automatically mounts BossClimaxTheater in real Boss Trial")
	_check(t_theater != null and t_theater.gate_lock_count >= 1 and t_theater.has_active_gate_flourish("lock"),
		"Boss Trial arena lock stages Beat C metallic dust & crimson seal glyph flourish")
	_check(t_rituals != null and t_rituals.boss_calligraphy_active and not trial.ui_shell.boss_intro_banner.visible,
		"BossClimaxTheater preserves RitualSetpieces single-nameplate (#936) without waking fallback BossIntroBanner")

	if is_instance_valid(trial.boss_actor):
		trial.boss_actor.set_physics_process(false)
		trial.boss_actor.apply_stagger(1.0)
		await _frames(2)
		_check(t_theater != null and t_theater.stagger_rupture_count == 1 and t_theater.stagger_kneel_active,
			"live Boss Trial Boss stagger triggers BossClimaxTheater Poise-Break Rupture")

	trial._debug_kill_boss()
	await _frames(2)
	var husk := LEVEL_HOST.find(trial, RITUALS.HUSK_NODE_NAME) as Node2D
	_check(trial.demo_complete and t_theater != null and t_theater.gate_unseal_count >= 1
		and t_theater.last_gate_mode == "unseal" and t_theater.has_active_gate_flourish("unseal"),
		"Boss defeat unlocks arena gate and stages Beat C ceremonial unsealing brass/crimson sparks")
	_check(t_theater != null and not t_theater.stagger_kneel_active and not t_theater.stagger_rupture_active,
		"Boss defeat immediately clears active stagger/kneel overlays on dying Boss")
	_check(husk != null and is_instance_valid(husk) and not _has_forbidden_descendant(husk),
		"BossClimaxTheater coexists cleanly with persistent zero-collision DefeatedBossHusk (#926)")

	RETIRE.retire_tree(trial)
	trial.queue_free()
	await _frames(4)

	# 2. Real interconnected World.tscn: spawn Boss, lock/unseal gate, and verify clean region unload with zero leak!
	var world: Node = load("res://scenes/World.tscn").instantiate()
	world.set("world_resume", false)
	world.set("world_save_path", SAVE_PATH)
	root.add_child(world)
	await preload("res://scripts/world_ready_validation_helper.gd").wait_for(world)
	current_scene = world
	await _frames(3)
	for enemy in get_nodes_in_group("enemy"):
		enemy.set_physics_process(false)

	world.boss_unlocked = true
	world._spawn_boss()
	if is_instance_valid(world.boss_actor):
		world.boss_actor.set_physics_process(false)
	world._set_boss_arena_locked(true)
	if is_instance_valid(world.ui_shell):
		world.ui_shell._process(0.016)
	await _frames(2)

	var w_theater := THEATER.find_controller(world)
	var w_rituals := RITUALS.find_controller(world)
	_check(w_theater != null and w_theater.get_parent() == LEVEL_HOST.region_parent(world) and w_theater.gate_lock_count == 1,
		"real World mounts BossClimaxTheater inside region_parent and stages arena lock flourish")
	_check(w_rituals != null and w_rituals.boss_calligraphy_active and not world.ui_shell.boss_intro_banner.visible,
		"real World Boss gate lock shows single calligraphy nameplate with zero duplicate banner")

	world._set_boss_arena_locked(false)
	await _frames(1)
	_check(w_theater != null and w_theater.gate_unseal_count == 1 and w_theater.has_active_gate_flourish("unseal"),
		"real World set_boss_arena_locked(false) stages doorway unseal flourish")

	var w_theater_ref: WeakRef = weakref(w_theater)
	world._travel_world("res://data/demo_ch02_rain_foundry_canal.json", Vector2(3010.0, 1238.0))
	await _frames(6)
	_check(w_theater_ref.get_ref() == null and THEATER.find_controller(world) == null,
		"region unload cleanly frees previous region's BossClimaxTheater with zero leak")

	RETIRE.retire_tree(world)
	world.queue_free()
	current_scene = null
	await _frames(4)
