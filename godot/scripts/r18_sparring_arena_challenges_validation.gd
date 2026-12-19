extends SceneTree
## R18-5 Craft Validation:
## 1. sparring_arena.gd: Hall of Statues 3-tier heraldry (bronze / silvered_salt / gilded_crimson),
##    6 chapter architectural motifs, colosseum floor & compass-bell rosette, balustrade,
##    boundary pillars/braziers, elevated ledges, pogo bell, wave-preview summoning sigils,
##    0 steady-state redraws, and flash_enabled accessibility gating.
## 2. optional_challenges.gd: 6-region forged bronze-and-stone trial steles, 5 challenge-type
##    relief glyphs (combat_wave / aerial / no_heal / time_trial / precision), taut crimson-silk
##    & brass boundary standard poles, lock seal, radial progress/timer arc ring & intact/warning/
##    failed state cues, ceremonial wax-and-gold victory seal burst, strict DECORATIVE_MOTION
##    0 steady-state redraws + camera-movement visibility safety + reduced-motion burst expiry,
##    and live World optional challenge integration.

const SPARRING_ARENA := preload("res://scripts/sparring_arena.gd")
const SPARRING_POLICY := preload("res://scripts/sparring_policy.gd")
const OPTIONAL_CHALLENGES := preload("res://scripts/optional_challenges.gd")
const DECORATIVE_MOTION := preload("res://scripts/decorative_motion.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")
const AUDIO_DIRECTOR := preload("res://scripts/audio_director.gd")
const ORIGINAL_ART := preload("res://scripts/hand_drawn_assets.gd")
const READY := preload("res://scripts/world_ready_validation_helper.gd")

const SAVE_PATH := "user://r18_sparring_arena_challenges_validation.json"

var checks := 0
var failures := 0


class StubPlayer extends CharacterBody2D:
	var hp := 5
	var max_hp := 5


class StubHost extends Node2D:
	var world_loading := false
	var chapter_transitioning := false
	var active_overlay := ""
	var player: StubPlayer


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		push_error("R18_5_FAIL: " + label)


func _frames(count: int = 2) -> void:
	for _i in count:
		await process_frame


func _sync_draw(real_gl: bool) -> void:
	await process_frame
	if real_gl:
		RenderingServer.force_draw()
	else:
		await process_frame


func _wipe_save() -> void:
	for suffix in ["", ".bak", ".tmp", ".bak.pending"]:
		var abs_p := ProjectSettings.globalize_path(SAVE_PATH + suffix)
		if FileAccess.file_exists(SAVE_PATH + suffix) or FileAccess.file_exists(abs_p):
			DirAccess.remove_absolute(abs_p)


func _retire_static_audio_caches() -> void:
	for cached_stream in AUDIO_DIRECTOR._stream_cache.values():
		if cached_stream is Object:
			RETIRE._track(cached_stream, "stream")
	for cached_voice in AUDIO_DIRECTOR._npc_voice_cache.values():
		if cached_voice is Object:
			RETIRE._track(cached_voice, "stream")
	AUDIO_DIRECTOR._stream_cache.clear()
	AUDIO_DIRECTOR._npc_voice_cache.clear()


func _test_sparring_arena_architecture_and_tiers(real_gl: bool) -> void:
	_check(SPARRING_ARENA.ORIGIN == Vector2(1000000, 1000000), "sparring ORIGIN preserved at (1000000, 1000000)")
	_check(is_equal_approx(SPARRING_ARENA.WAVE_PREVIEW_SECONDS, 0.6), "WAVE_PREVIEW_SECONDS stays 0.6")
	_check(is_equal_approx(SPARRING_ARENA.SAFE_SPAWN_DISTANCE, 220.0), "SAFE_SPAWN_DISTANCE stays 220.0")
	_check(is_equal_approx(SPARRING_ARENA.ARRIVAL_GUARD_SECONDS, 0.35), "ARRIVAL_GUARD_SECONDS stays 0.35")
	_check(is_equal_approx(SPARRING_ARENA.STATUE_BOSS_HP_MULT, 1.35), "STATUE_BOSS_HP_MULT stays 1.35")
	_check(SPARRING_ARENA.STATUE_TIERS == ["attuned", "ascended", "radiant"], "all 3 statue tier IDs preserved")
	_check(SPARRING_ARENA.statue_seal_flag("boss_01", "radiant") == "statue_seal_boss_01_radiant", "statue_seal_flag contract preserved")

	var arena: Node2D = SPARRING_ARENA.new()
	root.add_child(arena)
	arena.set_process(false)
	var p := StubPlayer.new()
	p.position = SPARRING_ARENA.ORIGIN + Vector2(-250.0, 0.0)
	p.set_meta("accessibility", {"flash_enabled": true})
	arena.player = p
	arena.add_child(p)
	var cam := Camera2D.new()
	cam.position = SPARRING_ARENA.ORIGIN + Vector2(0.0, -140.0)
	arena.add_child(cam)
	cam.make_current()

	var bouts := SPARRING_POLICY.bouts()
	_check(bouts.size() == 12, "all 12 sparring bouts load cleanly")
	var expected_themes := {
		"boss_01": "moss", "boss_02": "copper", "boss_03": "salt",
		"boss_04": "fiber", "boss_05": "obsidian", "boss_06": "crown",
		"field_01": "moss", "field_02": "copper", "field_03": "salt",
		"field_04": "fiber", "field_05": "obsidian", "field_06": "crown",
	}
	for b in bouts:
		var bid := String(b.get("id", ""))
		_check(SPARRING_ARENA.resolve_chapter_theme(b) == String(expected_themes[bid]), "%s resolves homeland theme %s" % [bid, expected_themes[bid]])

	# Draw all 6 chapter themes across all 3 tiers + elevated ledges + wave-preview summoning sigils.
	var expected_styles := {"attuned": "bronze", "ascended": "silvered_salt", "radiant": "gilded_crimson"}
	for theme_key in SPARRING_ARENA.CHAPTER_THEMES:
		for tier_id in SPARRING_ARENA.STATUE_TIERS:
			arena.bout = {"id": "test_" + theme_key, "boss": true, "arena_theme": theme_key}
			arena.arena_theme = theme_key
			arena.statue_tier = tier_id
			arena.elevated_platform_rects.clear()
			if tier_id != "attuned":
				arena.elevated_platform_rects.append(Rect2(SPARRING_ARENA.ORIGIN + Vector2(-350.0, -140.0), Vector2(170.0, 18.0)))
			arena.pending_wave_timer = 0.0
			arena.pending_wave_positions.clear()
			arena.queue_redraw()
			await _sync_draw(real_gl)
			if real_gl:
				_check(arena._last_draw_theme == theme_key and arena._last_draw_tier == tier_id and arena._last_draw_tier_style == String(expected_styles[tier_id]),
					"OpenGL3 renders %s / %s (%s) sanctum stage" % [theme_key, tier_id, expected_styles[tier_id]])
				_check(arena._last_draw_primitives >= 70, "OpenGL3 %s/%s renders rich architectural backdrop, rosette, balustrade & braziers (%d)" % [theme_key, tier_id, arena._last_draw_primitives])

	# Wave-preview summoning sigils + flash_enabled accessibility gating + 0 steady-state redraws.
	arena.pending_wave_timer = 0.35
	arena.pending_wave_positions.assign([SPARRING_ARENA.ORIGIN.x + 160.0, SPARRING_ARENA.ORIGIN.x + 340.0])
	p.set_meta("accessibility", {"flash_enabled": true})
	arena.queue_redraw()
	await _sync_draw(real_gl)
	if real_gl:
		_check(arena._last_draw_sigil_count == 2 and not arena._last_draw_reduced_flash, "OpenGL3 draws 2 wave-preview summoning sigil rings with normal flash")
	p.set_meta("accessibility", {"flash_enabled": false})
	arena.queue_redraw()
	await _sync_draw(real_gl)
	if real_gl:
		_check(arena._last_draw_sigil_count == 2 and arena._last_draw_reduced_flash, "OpenGL3 honors flash_enabled=false on arena crest & summoning sigils")
	arena.pending_wave_timer = 0.0
	arena.pending_wave_positions.clear()
	arena.queue_redraw()
	await _sync_draw(real_gl)
	var arena_draws_before: int = arena._draw_count
	await _sync_draw(real_gl)
	_check(arena._draw_count == arena_draws_before, "sparring_arena emits 0 steady-state redraws when idle")

	# SparringPogoNode strike ring + steady-state 0 redraws once pulse expires.
	var pogo := SPARRING_ARENA.SparringPogoNode.new()
	pogo.position = SPARRING_ARENA.ORIGIN + Vector2(0.0, -168.0)
	pogo.reduced_flash = true
	arena.add_child(pogo)
	await _sync_draw(real_gl)
	pogo.on_pogo_struck(p, pogo.global_position)
	_check(pogo.strike_count == 1 and pogo._ring_timer > 0.0, "SparringPogoNode records strike and primes ring timer")
	for _i in 25:
		pogo._process(0.02)
	await _sync_draw(real_gl)
	var pogo_draws_before: int = pogo._draw_count
	for _i in 10:
		pogo._process(0.02)
	await _sync_draw(real_gl)
	_check(pogo._ring_timer == 0.0 and pogo._draw_count == pogo_draws_before, "SparringPogoNode settles to 0 steady-state redraws after pulse expires")

	arena.queue_free()
	await _frames(2)


func _test_optional_challenges_six_regions_glyphs_and_states(real_gl: bool) -> void:
	var host := StubHost.new()
	host.name = "R18OptionalHost"
	root.add_child(host)
	var p := StubPlayer.new()
	p.position = Vector2(320.0, 260.0)
	p.set_meta("accessibility", {"flash_enabled": true})
	host.player = p
	host.add_child(p)
	var region_root := Node2D.new()
	region_root.name = "Region"
	region_root.set_meta(LEVEL_HOST.META, host)
	host.add_child(region_root)

	# Verify 6 region theme mappings & 5 challenge-type relief glyphs.
	var region_ids := [
		"demo_ch01_moss_bell_court", "demo_ch02_rain_foundry_canal", "demo_ch03_saltwhite_archive",
		"demo_ch04_broken_string_greenhouse", "demo_ch05_obsidian_pilgrim_road", "demo_ch06_silent_crown_core",
	]
	for idx in range(region_ids.size()):
		var expected_r := String(OPTIONAL_CHALLENGES.REGION_THEMES[idx])
		_check(OPTIONAL_CHALLENGES.canonical_region_theme(region_ids[idx]) == expected_r, "%s maps to region theme %s" % [region_ids[idx], expected_r])
	_check(OPTIONAL_CHALLENGES.resolve_trial_glyph_type({"kind": "challenge_room"}) == "combat_wave", "challenge_room maps to combat_wave glyph")
	_check(OPTIONAL_CHALLENGES.resolve_trial_glyph_type({"kind": "challenge_room", "airborne_overhead_rooms": ["core_shaft"]}) == "aerial", "overhead room trial maps to aerial glyph")
	_check(OPTIONAL_CHALLENGES.resolve_trial_glyph_type({"kind": "fragile_courier"}) == "no_heal", "fragile_courier maps to no_heal glyph")
	_check(OPTIONAL_CHALLENGES.resolve_trial_glyph_type({"kind": "challenge_room", "time_limit_seconds": 30.0}) == "time_trial", "timed challenge maps to time_trial glyph")
	_check(OPTIONAL_CHALLENGES.resolve_trial_glyph_type({"kind": "optional_boss"}) == "precision", "optional_boss maps to precision glyph")

	var bell := OPTIONAL_CHALLENGES.EchoTrialBellVisual.new()
	bell.name = "ChallengeShrineVisual"
	bell.position = Vector2(320.0, 260.0)
	region_root.add_child(bell)
	bell.set_process(false)

	var banners := OPTIONAL_CHALLENGES.ChallengeBoundaryBannersVisual.new()
	banners.position = Vector2(320.0, 260.0)
	region_root.add_child(banners)
	banners.set_process(false)

	var lock_vis := OPTIONAL_CHALLENGES.ChallengeLockSealVisual.new()
	lock_vis.position = Vector2(520.0, 220.0)
	region_root.add_child(lock_vis)

	# Exercise all 6 region palettes and all 5 glyph reliefs under OpenGL3.
	for i in range(6):
		var rid: String = region_ids[i]
		var gtype: String = String(OPTIONAL_CHALLENGES.TRIAL_GLYPH_TYPES[i % OPTIONAL_CHALLENGES.TRIAL_GLYPH_TYPES.size()])
		bell.configure("ready", "challenge_room", rid, gtype)
		banners.configure(-180.0, 180.0, rid, gtype)
		lock_vis.configure(Vector2(42.0, 220.0), rid)
		await _sync_draw(real_gl)
		if real_gl:
			_check(bell._last_draw_glyph == gtype and bell._last_draw_primitives >= 25, "OpenGL3 stele renders %s / %s relief (%d prims)" % [rid, gtype, bell._last_draw_primitives])
			_check(banners._last_draw_primitives >= 20, "OpenGL3 boundary banners render %s / %s poles (%d prims)" % [rid, gtype, banners._last_draw_primitives])

	# Progress ring + warning grace + failed cue + victory seal burst + flash_enabled gating.
	bell.set_trial_progress(0.5, "intact", 0.0, true)
	banners.set_trial_state(0.5, "intact", 0.0)
	await _sync_draw(real_gl)
	if real_gl:
		_check(bell._last_draw_condition == "intact" and not bell._last_draw_reduced_flash, "OpenGL3 active trial draws intact radial progress ring")

	bell.set_trial_progress(0.5, "warning", 0.65, true)
	banners.set_trial_state(0.5, "warning", 0.65)
	await _sync_draw(real_gl)
	if real_gl:
		_check(bell._last_draw_condition == "warning", "OpenGL3 warning state draws outer timer grace arc")

	bell.trigger_condition_failed()
	await _sync_draw(real_gl)
	if real_gl:
		_check(bell._last_draw_condition == "failed", "OpenGL3 failed state draws fractured crimson fail cue")

	# Reduced-motion discipline: 0 steady-state redraws, camera-movement visibility safe, and clean burst expiry!
	var track_vis := OPTIONAL_CHALLENGES.HuntEmberTrackVisual.new()
	track_vis.position = Vector2(240.0, 260.0)
	region_root.add_child(track_vis)
	track_vis.set_process(false)
	var vessel := OPTIONAL_CHALLENGES.FragileCourierVesselVisual.new()
	p.add_child(vessel)
	vessel.set_process(false)
	var trail := OPTIONAL_CHALLENGES.GrandHuntCrimsonTrailVisual.new()
	trail.position = Vector2(400.0, 260.0)
	region_root.add_child(trail)
	trail.set_process(false)

	var prev_motion := DECORATIVE_MOTION.enabled
	DECORATIVE_MOTION.enabled = false
	# First let failed cue expire cleanly under reduced motion!
	for _f in 10:
		bell._process(0.1)
	_check(bell._fail_cue_timer == 0.0 and bell.condition_state == "idle", "transient fail cue expires cleanly to idle under DECORATIVE_MOTION=false")

	# Trigger ceremonial wax-and-gold victory seal burst under DECORATIVE_MOTION=false AND flash_enabled=false!
	p.set_meta("accessibility", {"flash_enabled": false})
	bell.set_state("cleared")
	bell.trigger_victory_seal()
	banners.queue_redraw()
	var burst := OPTIONAL_CHALLENGES.ChallengeVictorySealBurst.new()
	burst.position = bell.position
	burst.configure("demo_ch06_silent_crown_core", "aerial")
	region_root.add_child(burst)
	burst.set_process(false)
	await _sync_draw(real_gl)
	if real_gl:
		_check(bell._last_victory_burst_active and bell._last_draw_reduced_flash and burst._last_draw_reduced_flash and banners._last_draw_reduced_flash, "OpenGL3 honors flash_enabled=false on victory seal, burst, and boundary banners")
	for _b in 12:
		bell._process(0.1)
		if is_instance_valid(burst) and not burst.is_queued_for_deletion():
			burst._process(0.1)
	await _frames(2)
	_check(bell._victory_burst_timer == 0.0, "EchoTrialBellVisual victory burst expires cleanly under DECORATIVE_MOTION=false")
	_check(not is_instance_valid(burst) or burst.is_queued_for_deletion(), "ChallengeVictorySealBurst frees itself cleanly under DECORATIVE_MOTION=false")

	# Settle once under DECORATIVE_MOTION=false, then assert 0 steady-state redraws across 20 ticks!
	for n in [bell, banners, track_vis, vessel, trail]:
		n._process(0.05)
	await _sync_draw(real_gl)
	var before_draws := [bell._draw_count, banners._draw_count, track_vis._draw_count, vessel._draw_count, trail._draw_count]
	for _step in 20:
		for n in [bell, banners, track_vis, vessel, trail]:
			n._process(0.05)
	await _sync_draw(real_gl)
	var after_draws := [bell._draw_count, banners._draw_count, track_vis._draw_count, vessel._draw_count, trail._draw_count]
	_check(before_draws == after_draws, "all 5 optional challenge visuals emit 0 steady-state redraws under DECORATIVE_MOTION=false (%s vs %s)" % [str(before_draws), str(after_draws)])

	# Camera-movement visibility safety under DECORATIVE_MOTION=false: pan far offscreen and back!
	var saved_xform := root.canvas_transform
	root.canvas_transform = Transform2D(0.0, Vector2(-18000.0, 0.0))
	for n in [bell, banners, track_vis, vessel, trail]:
		n._process(0.05)
	root.canvas_transform = saved_xform
	for n in [bell, banners, track_vis, vessel, trail]:
		n._process(0.05)
		_check(n.visible and n.is_visible_in_tree(), "%s remains camera-movement visibility safe under DECORATIVE_MOTION=false" % n.name)

	DECORATIVE_MOTION.enabled = prev_motion
	host.queue_free()
	await _frames(2)


func _test_live_world_optional_challenge_integration(real_gl: bool) -> void:
	_wipe_save()
	var world: Node = load("res://scenes/World.tscn").instantiate()
	world.world_startup_options_enabled = false
	world.world_resume = false
	world.world_save_path = SAVE_PATH
	root.add_child(world)
	current_scene = world
	await READY.wait_for(world)
	await _frames(3)
	world.player.debug_invulnerable = true
	world.player.global_position = Vector2(1980.0, 720.0)
	world.player.velocity = Vector2.ZERO
	world._warm_arrival_cave()
	world._warm_arrival_terrain()
	world._warm_arrival_platforms()
	if world.world_gameplay_residency != null:
		world.world_gameplay_residency.warm_arrival(world, Vector2(1980.0, 720.0))
	world.player.reset_camera_after_arrival()
	world._update_room_visit()
	await _frames(3)

	var spec: Dictionary = world._optional_challenge("ch01_crown_nook_trial")
	_check(not spec.is_empty(), "live World exposes ch01_crown_nook_trial")
	var shrine: Area2D = LEVEL_HOST.find(world, String(spec.get("shrine", {}).get("id", "")))
	_check(shrine != null, "live ch01 optional challenge shrine exists")
	var bell: OPTIONAL_CHALLENGES.EchoTrialBellVisual = shrine.get_node_or_null("ChallengeShrineVisual") as OPTIONAL_CHALLENGES.EchoTrialBellVisual
	_check(bell != null and bell.region_theme == "moss" and bell.glyph_type == "combat_wave", "live ch01 shrine mounts moss/combat_wave EchoTrialBellVisual")

	world._start_optional_challenge(spec)
	await _frames(2)
	var region_parent := LEVEL_HOST.region_parent(world)
	var live_banners := region_parent.get_node_or_null("ChallengeBoundaryBanners") as OPTIONAL_CHALLENGES.ChallengeBoundaryBannersVisual
	_check(live_banners != null and is_instance_valid(live_banners), "starting live trial mounts ChallengeBoundaryBanners")
	var lock_body: Node = world.challenge_arena_lock_body
	_check(lock_body != null and lock_body.get_node_or_null("ChallengeLockSealVisual") != null, "starting live trial mounts ChallengeLockSealVisual on lock wall")
	_check(bell.trial_active and bell.condition_state == "intact" and is_equal_approx(bell.progress_ratio, 0.0), "starting live trial activates intact radial progress ring at 0.0")
	await _sync_draw(real_gl)

	# Defeat first enemy -> progress_ratio advances to 0.5!
	world._on_challenge_enemy_died("CH01_N1")
	_check(is_equal_approx(bell.progress_ratio, 0.5) and is_equal_approx(live_banners.progress_ratio, 0.5), "defeating 1 of 2 foes advances progress ring to 0.5 on shrine & boundary banners")
	# Defeat second enemy -> clears trial, removes boundary banners, triggers victory seal burst!
	world._on_challenge_enemy_died("CH01_N2")
	await _frames(2)
	_check(world.active_challenge_id.is_empty() and bool(world.story_flags.get("challenge_clear_ch01_crown_nook", false)), "defeating final foe clears trial and sets clear flag")
	_check(region_parent.get_node_or_null("ChallengeBoundaryBanners") == null, "victory retires ChallengeBoundaryBanners cleanly")
	_check(bell.state == "cleared" and bell._victory_burst_timer > 0.0, "victory flips shrine to cleared and triggers ceremonial wax-and-gold victory seal burst")
	var burst := region_parent.get_node_or_null("ChallengeVictorySealBurst")
	_check(burst != null and is_instance_valid(burst), "victory spawns ChallengeVictorySealBurst in region")

	RETIRE.retire_tree(world)
	world.queue_free()
	current_scene = null
	await _frames(4)
	_wipe_save()


func _run() -> void:
	var real_gl := DisplayServer.get_name() != "headless"
	await _test_sparring_arena_architecture_and_tiers(real_gl)
	await _test_optional_challenges_six_regions_glyphs_and_states(real_gl)
	await _test_live_world_optional_challenge_integration(real_gl)

	RETIRE.retire_tree(root)
	_retire_static_audio_caches()
	for child in root.get_children():
		child.queue_free()
	await _frames(3)
	for _i in 2:
		await physics_frame
	RETIRE.retire_tree(root)
	_retire_static_audio_caches()
	ORIGINAL_ART.textures.clear()
	ORIGINAL_ART.frame_cache.clear()
	ORIGINAL_ART.manifest_cache.clear()
	ORIGINAL_ART.recent_region_assets.clear()
	_check(await RETIRE.drain(self, 3000), "all audio streams retired cleanly before exit")

	if failures > 0:
		print("R18_SPARRING_ARENA_CHALLENGES_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures])
		quit(1)
		return
	print("R18_SPARRING_ARENA_CHALLENGES_VALIDATION_PASS checks=%d failures=0 real_gl=%s" % [checks, str(real_gl)])
	quit(0)
