extends SceneTree
## R10-5 validation: 3-tier velocity-scaled surface landing resonance across contrasting
## biome surfaces, anti-machine-gun cycled footstep pitch steps, silk-mantle movement
## foley, Crest finisher harmonics, forged-metal UI micro-acoustics, and viewport pan.

const AUDIO_DIRECTOR := preload("res://scripts/audio_director.gd")
const AUDIO_RETIREMENT := preload("res://scripts/audio_retirement.gd")
const PLAYER_AUDIO := preload("res://scripts/player_audio.gd")
const STREAM_SOURCE := preload("res://scripts/audio_stream_source.gd")
const PLATFORM_BODY := preload("res://scripts/world_platform_body.gd")
const LEVEL_SCENERY := preload("res://scripts/level_scenery.gd")
const PILGRIMAGE_BUTTON := preload("res://scripts/pilgrimage_button.gd")

const SETTINGS_TEMP_PATH := "user://r10_tactile_foley_acoustics_validation.cfg"

class AudiblePlayer extends "res://scripts/player_controller.gd":
	func _should_play_sfx() -> bool:
		return true

class ArtThemeFixture extends Node2D:
	var flat_map_art = null
	var art_theme := "moss_cavern"
	func _art_theme_id() -> String:
		return art_theme

var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("R10_TACTILE_AUDIO_FAIL: " + message)

func _frames(count: int = 1) -> void:
	for _i in count:
		await physics_frame
		await process_frame

func _clear_voice_throttles() -> void:
	AUDIO_DIRECTOR._voice_last_ms.clear()
	AUDIO_DIRECTOR._voice_last_ticket.clear()

func _find_child_audio(parent: Node, node_name: String) -> AudioStreamPlayer2D:
	for child in parent.get_children():
		if child is AudioStreamPlayer2D and String(child.name) == node_name and not child.is_queued_for_deletion():
			return child as AudioStreamPlayer2D
	return null

func _find_ui_cues(director: Node, kind: String = "") -> Array[AudioStreamPlayer]:
	var out: Array[AudioStreamPlayer] = []
	for child in director.get_children():
		if child is AudioStreamPlayer and child.has_meta("ui_cue_kind") and not child.is_queued_for_deletion():
			if kind.is_empty() or String(child.get_meta("ui_cue_kind", "")) == kind:
				out.append(child as AudioStreamPlayer)
	return out

func _click_button(btn: BaseButton) -> void:
	var center := btn.get_global_rect().get_center()
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = center
	down.global_position = center
	root.push_input(down, true)
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = center
	up.global_position = center
	root.push_input(up, true)

func _collect_retired_manifest_paths(node: Variant, out: Dictionary) -> void:
	if node is Dictionary:
		var d := node as Dictionary
		if String(d.get("status", "")) == "retired" and d.has("path"):
			out[String(d["path"])] = true
		for v in d.values():
			_collect_retired_manifest_paths(v, out)
	elif node is Array:
		for item in node as Array:
			_collect_retired_manifest_paths(item, out)

func _verify_manifest_and_stream_integrity(player: Node) -> void:
	var retired_paths := {}
	if FileAccess.file_exists("res://data/audio_visual_manifest.json"):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/audio_visual_manifest.json"))
		_collect_retired_manifest_paths(parsed, retired_paths)
	_check(not retired_paths.is_empty(), "manifest exposes retired audio guard list")

	var all_referenced: Array[String] = [PLAYER_AUDIO.SILK_CLOTH_STREAM_PATH]
	for profile in PLAYER_AUDIO.CREST_HARMONIC_PROFILES.values():
		all_referenced.append(String((profile as Dictionary).get("path", "")))
		if (profile as Dictionary).has("windup_path"):
			all_referenced.append(String((profile as Dictionary).get("windup_path", "")))
	for ui_profile in AUDIO_DIRECTOR.UI_CUE_PROFILES.values():
		for p in (ui_profile as Dictionary).get("paths", []):
			all_referenced.append(String(p))
	for variants in player.FOOTSTEP_VARIANTS.values():
		for p in variants:
			all_referenced.append(String(p))

	var all_valid := true
	var none_retired := true
	for path in all_referenced:
		if retired_paths.has(path):
			none_retired = false
		var stream := AUDIO_DIRECTOR.load_cached(path, false)
		if not STREAM_SOURCE.exists(path) or stream == null or stream.get_length() <= 0.0:
			all_valid = false
	_check(none_retired, "tactile foley, crest harmonics, and UI cues reference zero retired manifest assets")
	_check(all_valid, "every referenced foley, crest harmonic, and UI micro-cue stream exists and decodes cleanly")
	AUDIO_DIRECTOR._stream_cache.clear()

func _verify_three_tier_surface_landings_and_footstep_cycle(fixture: ArtThemeFixture, player: AudiblePlayer) -> void:
	var surfaces := [
		{"art_theme": "moss_cavern", "theme": "moss", "material": "moss_stone", "surface": "moss_stone", "key": "moss"},
		{"art_theme": "moss_cavern", "theme": "moss", "material": "bronze_bridge", "surface": "bronze_bridge", "key": "copper"},
		{"art_theme": "rain_foundry", "theme": "copper", "material": "wet_metal", "surface": "wet_metal", "key": "wet"},
		{"art_theme": "salt_archive", "theme": "salt", "material": "salt_marble", "surface": "salt_marble", "key": "salt"},
		{"art_theme": "silent_crown", "theme": "obsidian", "material": "crown_bone", "surface": "crown_bone", "key": "obsidian"},
	]
	var tier1_pitches_by_surface := {}
	var tier3_pitches_by_surface := {}
	var material_keys_seen := {}

	for idx in surfaces.size():
		var spec: Dictionary = surfaces[idx]
		fixture.art_theme = String(spec["art_theme"])
		player.footstep_material = String(spec["theme"])
		var plat := LEVEL_SCENERY.platform(
			fixture,
			"r10_surface_%d" % idx,
			Rect2(120, 360, 320, 28),
			Color.WHITE,
			String(spec["material"]),
			"floor"
		)
		player.restore_at_save_point()
		player.respawn_at(Vector2(260, 300))
		await _frames(24)
		_check(player.is_on_floor(), "%s fixture settles player on floor" % String(spec["surface"]))
		var resolved_key := PLAYER_AUDIO.footstep_material_key(player)
		var resolved_tag := PLAYER_AUDIO.contacted_surface_tag(player)
		_check(resolved_key == String(spec["key"]) and resolved_tag == String(spec["surface"]),
			"%s resolves material key %s and surface tag %s" % [String(spec["surface"]), resolved_key, resolved_tag])
		material_keys_seen[resolved_key] = true

		# Tier 1 (< 620): light tap + subtle surface material whisper (-20..-17 dB), no heavy stomp.
		AUDIO_RETIREMENT.retire_tree(player)
		await process_frame
		_clear_voice_throttles()
		player._play_land_sfx(240.0)
		var t1_tap := _find_child_audio(player, "Sfx_land_soft")
		var t1_stomp := _find_child_audio(player, "Sfx_land_surface")
		var t1_whisper := _find_child_audio(player, "Sfx_land_surface_whisper")
		_check(t1_tap != null and t1_stomp == null and t1_whisper != null,
			"%s Tier 1 (<620) plays land_soft + subtle surface whisper without heavy stomp" % String(spec["surface"]))
		if t1_whisper != null:
			_check(t1_whisper.volume_db >= -20.01 and t1_whisper.volume_db <= -16.99
				and int(t1_whisper.get_meta("land_surface_tier", 0)) == 1
				and String(t1_whisper.get_meta("land_surface_material_key", "")) == resolved_key
				and String(t1_whisper.get_meta("land_surface_tag", "")) == String(spec["surface"]),
				"%s Tier 1 whisper stays within -20..-17 dB (actual=%.2f dB)" % [String(spec["surface"]), t1_whisper.volume_db])
			tier1_pitches_by_surface[String(spec["surface"])] = t1_whisper.pitch_scale
		var t1_res_db := t1_whisper.volume_db if t1_whisper != null else -99.0

		# Tier 2 (620..1050): medium thud + crisp surface material resonance (-16..-13.5 dB).
		AUDIO_RETIREMENT.retire_tree(player)
		await process_frame
		_clear_voice_throttles()
		player._play_land_sfx(820.0)
		var t2_thud := _find_child_audio(player, "Sfx_land_hard")
		var t2_stomp := _find_child_audio(player, "Sfx_land_surface")
		var t2_res := _find_child_audio(player, "Sfx_land_surface_resonance")
		_check(t2_thud != null and t2_stomp != null and t2_res != null,
			"%s Tier 2 (620..1050) plays land_hard + surface body + crisp resonance layer" % String(spec["surface"]))
		var t2_res_db := t2_res.volume_db if t2_res != null else -99.0
		if t2_res != null:
			_check(t2_res_db >= -16.01 and t2_res_db <= -13.49 and t2_res_db > t1_res_db + 0.8
				and int(t2_res.get_meta("land_surface_tier", 0)) == 2
				and String(t2_res.get_meta("land_surface_material_key", "")) == resolved_key,
				"%s Tier 2 resonance stays within -16..-13.5 dB and louder than Tier 1 (%.2f > %.2f)" % [String(spec["surface"]), t2_res_db, t1_res_db])

		# Tier 3 (>= 1050): heavy slam + resonant low-end body & bright surface tail (-13..-10.5 dB).
		AUDIO_RETIREMENT.retire_tree(player)
		await process_frame
		_clear_voice_throttles()
		player._play_land_sfx(1220.0)
		var t3_slam := _find_child_audio(player, "Sfx_land_hard")
		var t3_stomp := _find_child_audio(player, "Sfx_land_surface")
		var t3_res := _find_child_audio(player, "Sfx_land_surface_resonance")
		_check(t3_slam != null and t3_stomp != null and t3_res != null,
			"%s Tier 3 (>=1050) plays heavy slam + low-end stomp + bright surface tail" % String(spec["surface"]))
		if t3_res != null:
			_check(t3_res.volume_db >= -13.01 and t3_res.volume_db <= -10.49 and t3_res.volume_db > t2_res_db + 0.8
				and int(t3_res.get_meta("land_surface_tier", 0)) == 3
				and String(t3_res.get_meta("land_surface_stream_path", "")) != String(t3_stomp.get_meta("land_surface_stream_path", "")),
				"%s Tier 3 tail stays within -13..-10.5 dB, exceeds Tier 2, and avoids phase-comb duplicate sample" % String(spec["surface"]))
			tier3_pitches_by_surface[String(spec["surface"])] = t3_res.pitch_scale

		AUDIO_RETIREMENT.retire_tree(player)
		plat.free()
		await process_frame

	_check(material_keys_seen.size() == 5, "five contrasting biome surfaces exercise five distinct material families")
	_check(not is_equal_approx(float(tier1_pitches_by_surface.get("moss_stone", 0.0)), float(tier1_pitches_by_surface.get("bronze_bridge", 0.0)))
		and not is_equal_approx(float(tier3_pitches_by_surface.get("bronze_bridge", 0.0)), float(tier3_pitches_by_surface.get("crown_bone", 0.0))),
		"contrasting surfaces shape distinct resonance pitch profiles across soft and heavy landings")

	# Also verify active thorn_downstrike (attack_timer > 0) promotes sub-1050 fall speed into Tier 3 heavy slam resonance.
	fixture.art_theme = "moss_cavern"
	player.footstep_material = "moss"
	var slam_plat := LEVEL_SCENERY.platform(fixture, "r10_downstrike_plat", Rect2(120, 360, 320, 28), Color.WHITE, "bronze_bridge", "floor")
	player.respawn_at(Vector2(260, 300))
	await _frames(20)
	_clear_voice_throttles()
	player.traversal_downstrike_active = true
	player.attack_timer = 0.18
	player._play_land_sfx(760.0)
	player.attack_timer = 0.0
	var ds_res := _find_child_audio(player, "Sfx_land_surface_resonance")
	_check(ds_res != null and int(ds_res.get_meta("land_surface_tier", 0)) == 3 and ds_res.volume_db >= -13.01 and ds_res.volume_db <= -10.49,
		"active thorn_downstrike landing (attack_timer > 0) promotes sub-1050 fall speed into Tier 3 heavy slam resonance")
	AUDIO_RETIREMENT.retire_tree(player)
	await process_frame

	# Expired aerial thorn_downstrike (traversal_downstrike_active == true, attack_timer == 0.0) MUST stay Tier 1 on low-speed landing.
	_clear_voice_throttles()
	player.traversal_downstrike_active = true
	player.attack_timer = 0.0
	player._play_land_sfx(240.0)
	var exp_tap := _find_child_audio(player, "Sfx_land_soft")
	var exp_stomp := _find_child_audio(player, "Sfx_land_surface")
	var exp_whisper := _find_child_audio(player, "Sfx_land_surface_whisper")
	var exp_heavy_res := _find_child_audio(player, "Sfx_land_surface_resonance")
	_check(exp_tap != null and exp_stomp == null and exp_heavy_res == null
		and exp_whisper != null and int(exp_whisper.get_meta("land_surface_tier", 0)) == 1
		and exp_whisper.volume_db >= -20.01 and exp_whisper.volume_db <= -16.99,
		"expired thorn_downstrike (attack_timer == 0) keeps normal low-speed landing at Tier 1 light tap")
	player.traversal_downstrike_active = false
	AUDIO_RETIREMENT.retire_tree(player)
	await process_frame

	# Consecutive footsteps: non-repeating variants + deterministic ±3.5% cycled pitch steps without machine-gunning.
	var step_pitches: Array[float] = []
	var step_paths: Array[String] = []
	var consecutive_unique := true
	var in_jitter_bounds := true
	for _step in 8:
		_clear_voice_throttles()
		player._play_footstep()
		var step_voice := _find_child_audio(player, "SfxStep")
		if step_voice == null:
			consecutive_unique = false
			break
		var p := step_voice.pitch_scale
		var sp := String(step_voice.get_meta("footstep_stream_path", ""))
		if p < 0.965 - 0.0001 or p > 1.035 + 0.0001:
			in_jitter_bounds = false
		if not step_pitches.is_empty() and (absf(p - step_pitches.back()) < 0.015 or sp == step_paths.back()):
			consecutive_unique = false
		step_pitches.append(p)
		step_paths.append(sp)
		AUDIO_RETIREMENT.retire_tree(player)
		await process_frame
	_check(step_pitches.size() == 8 and in_jitter_bounds and consecutive_unique,
		"consecutive footsteps cycle ±3.5%% non-identical pitch steps and non-repeating variants (%s)" % [str(step_pitches)])
	slam_plat.free()
	await process_frame

func _verify_silk_cloth_foley_and_crest_harmonics(fixture: ArtThemeFixture, player: AudiblePlayer) -> void:
	fixture.art_theme = "moss_cavern"
	player.footstep_material = "moss"
	var floor_plat := LEVEL_SCENERY.platform(fixture, "r10_combat_floor", Rect2(60, 360, 900, 28), Color.WHITE, "moss_stone", "floor")
	player.restore_at_save_point()
	player.respawn_at(Vector2(280, 300))
	await _frames(24)

	# 1. Silk-mantle & cloth rustle across hold_sprinting, turn-skid, ledge_mantle, and wall_sliding.
	_clear_voice_throttles()
	player.hold_sprinting = true
	player.ground_motion_speed = player.speed * 1.26
	player.velocity.x = player.speed * 1.26
	player.footstep_contacts = 1
	PLAYER_AUDIO.update_footsteps(player, 1.0 / 60.0)
	var sprint_cloth := _find_child_audio(player, "Sfx_silk_cloth")
	_check(sprint_cloth != null and String(sprint_cloth.get_meta("silk_foley_kind", "")) == "sprint"
		and sprint_cloth.volume_db >= -22.51 and sprint_cloth.volume_db <= -19.49,
		"hold_sprinting layers velocity-scaled silk-mantle sprint rustle")
	player.hold_sprinting = false
	AUDIO_RETIREMENT.retire_tree(player)
	await process_frame

	_clear_voice_throttles()
	player.set_meta(&"_silk_was_skidding", false)
	player.sprint_skid_timer = 0.12
	player.velocity.x = player.speed * 1.22
	PLAYER_AUDIO.update_footsteps(player, 1.0 / 60.0)
	var skid_cloth := _find_child_audio(player, "Sfx_silk_cloth")
	_check(skid_cloth != null and String(skid_cloth.get_meta("silk_foley_kind", "")) == "turn_skid",
		"sprint_skid_timer > 0 edge triggers crisp turn-skid silk flare")
	player.sprint_skid_timer = 0.0
	PLAYER_AUDIO.update_footsteps(player, 1.0 / 60.0)
	AUDIO_RETIREMENT.retire_tree(player)
	await process_frame

	_clear_voice_throttles()
	player.ledge_mantle_timer = 0.08
	player._play_sfx("land_soft", -11.0, 1.18, "player_land")
	var mantle_cloth := _find_child_audio(player, "Sfx_silk_cloth")
	_check(mantle_cloth != null and String(mantle_cloth.get_meta("silk_foley_kind", "")) == "ledge_mantle",
		"ledge_mantle triggers upward cloak rustle accent")
	player.ledge_mantle_timer = 0.0
	AUDIO_RETIREMENT.retire_tree(player)
	await process_frame

	_clear_voice_throttles()
	player.wall_sliding = true
	player.was_wall_sliding = false
	player.velocity.y = 78.0
	PLAYER_AUDIO.update_wall_slide_audio(player)
	var wall_cloth := _find_child_audio(player, "Sfx_silk_cloth")
	_check(wall_cloth != null and String(wall_cloth.get_meta("silk_foley_kind", "")) == "wall_slide",
		"wall_sliding friction layers velocity-scaled cloth scrape accent")
	player.wall_sliding = false
	PLAYER_AUDIO.update_wall_slide_audio(player)
	AUDIO_RETIREMENT.retire_tree(player)
	await process_frame

	# 2. Crest-differentiated swing & finisher harmonics (crimson / bell / salt).
	var crest_cases := [
		{"crest": "crimson", "mode": "finisher", "expected_move": "crimson_finisher"},
		{"crest": "crimson", "mode": "dash", "expected_move": "crimson_dash_slash"},
		{"crest": "bell", "mode": "downsmash", "expected_move": "bell_reaper_downsmash"},
		{"crest": "bell", "mode": "dash", "expected_move": "bell_dash_rising_slash"},
		{"crest": "salt", "mode": "finisher", "expected_move": "salt_beam_finisher"},
		{"crest": "salt", "mode": "dash", "expected_move": "salt_dash_flash_jab"},
	]
	var crest_paths_by_crest := {}
	for ccase in crest_cases:
		var crest_name := String(ccase["crest"])
		var mode := String(ccase["mode"])
		var expected_move := String(ccase["expected_move"])
		player.restore_at_save_point()
		player.respawn_at(Vector2(280, 300))
		await _frames(16)
		AUDIO_RETIREMENT.retire_tree(player)
		await process_frame
		_clear_voice_throttles()
		player.build_profile["crest_id"] = crest_name
		var queued_dir := Vector2.RIGHT
		if mode == "finisher":
			player.combo_step = 1
			player.combo_window_timer = 0.40
		elif mode == "dash":
			player.hold_sprinting = true
			player.facing = 1
		elif mode == "downsmash":
			player.respawn_at(Vector2(280, 210))
			await _frames(2)
			queued_dir = Vector2.DOWN
		player._start_attack(&"attack_1", true, queued_dir)
		var harmonic := _find_child_audio(player, "Sfx_crest_harmonic")
		_check(harmonic != null
			and String(harmonic.get_meta("crest_id", "")) == crest_name
			and String(harmonic.get_meta("crest_move_id", "")) == expected_move,
			"%s (%s) fires frame-0 Crest harmonic layer (%s)" % [crest_name, mode, expected_move])
		if harmonic != null:
			crest_paths_by_crest[crest_name] = String(harmonic.get_meta("crest_stream_path", ""))
		if crest_name == "bell":
			# Advance through heavy windup into active strike frame and verify strike overtone also rings.
			AUDIO_RETIREMENT.retire_tree(player)
			await process_frame
			_clear_voice_throttles()
			await _frames(10)
			var strike_harmonic := _find_child_audio(player, "Sfx_crest_harmonic")
			_check(strike_harmonic != null and String(strike_harmonic.get_meta("crest_harmonic_phase", "")) == "strike",
				"bell (%s) blooms warm bronze strike overtone on active frame" % expected_move)
		AUDIO_RETIREMENT.retire_tree(player)
		await process_frame

	_check(crest_paths_by_crest.get("crimson", "") != crest_paths_by_crest.get("bell", "")
		and crest_paths_by_crest.get("bell", "") != crest_paths_by_crest.get("salt", "")
		and crest_paths_by_crest.get("crimson", "") != crest_paths_by_crest.get("salt", ""),
		"crimson, bell, and salt Crest harmonics resolve distinct acoustic stream signatures")

	# 3. Voice-budget protection: when all 24 global voices are occupied by P0/P1 combat/warning sounds,
	#    priority-2 silk rustle & Crest harmonics yield without stealing a single combat/warning voice.
	_clear_voice_throttles()
	var budget_host := Node.new()
	root.add_child(budget_host)
	var loop_wav := AudioStreamWAV.new()
	loop_wav.format = AudioStreamWAV.FORMAT_16_BITS
	loop_wav.mix_rate = 16000
	var pcm := PackedByteArray()
	pcm.resize(3200)
	loop_wav.data = pcm
	loop_wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop_wav.loop_end = 1600
	var combat_guards: Array[AudioStreamPlayer] = []
	for i in AUDIO_DIRECTOR.MAX_GLOBAL_VOICES:
		var guard := AudioStreamPlayer.new()
		guard.stream = loop_wav
		budget_host.add_child(guard)
		var ticket := AUDIO_DIRECTOR.reserve_voice("combat_guard_%d" % i, 1, 0, 1)
		AUDIO_DIRECTOR.start_reserved_voice(ticket, guard)
		combat_guards.append(guard)
	_check(AUDIO_DIRECTOR.active_voice_count() == AUDIO_DIRECTOR.MAX_GLOBAL_VOICES, "24 priority-1 combat voices fill global budget")
	var blocked_cloth := PLAYER_AUDIO.play_silk_cloth_foley(player, "sprint", 1.0)
	var blocked_harmonic := PLAYER_AUDIO.play_crest_attack_harmonic(player, &"crimson_finisher")
	var surviving := 0
	for guard in combat_guards:
		if is_instance_valid(guard) and guard.playing:
			surviving += 1
	_check(blocked_cloth == null and blocked_harmonic == null and surviving == AUDIO_DIRECTOR.MAX_GLOBAL_VOICES
		and AUDIO_DIRECTOR.active_voice_count() == AUDIO_DIRECTOR.MAX_GLOBAL_VOICES,
		"silk-cloth foley and Crest harmonics never evict active P0/P1 combat voices at 24-voice ceiling")
	combat_guards.clear()
	loop_wav = null
	AUDIO_RETIREMENT.retire_tree(budget_host)
	budget_host.queue_free()
	floor_plat.free()
	await process_frame

func _verify_ui_micro_acoustics_and_viewport_pan() -> void:
	var buses := ["Master", "BGM", "SFX", "Ambience", "SFXDry", "UI"]
	AUDIO_DIRECTOR.ensure_sub_buses()
	var saved_bus_state := {}
	for bname in buses:
		var bidx := AudioServer.get_bus_index(bname)
		if bidx >= 0:
			saved_bus_state[bname] = [AudioServer.get_bus_volume_db(bidx), AudioServer.is_bus_mute(bidx)]
	if FileAccess.file_exists(SETTINGS_TEMP_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS_TEMP_PATH))

	var director := AUDIO_DIRECTOR.new()
	director.settings_path = SETTINGS_TEMP_PATH
	director.autoplay_enabled = true
	root.add_child(director)
	director.set_process(false)
	_clear_voice_throttles()

	# 1. Programmatic build/mount silence on PilgrimageButton.
	var panel := Control.new()
	panel.size = Vector2(640, 360)
	root.add_child(panel)
	var btn_a: Button = PILGRIMAGE_BUTTON.new()
	btn_a.text = "继续旅途"
	btn_a.size = Vector2(180, 36)
	btn_a.focus_mode = Control.FOCUS_ALL
	var btn_b: Button = PILGRIMAGE_BUTTON.new()
	btn_b.text = "设置与无障碍"
	btn_b.position = Vector2(0, 48)
	btn_b.size = Vector2(180, 36)
	btn_b.focus_mode = Control.FOCUS_ALL
	var btn_medallion: Button = PILGRIMAGE_BUTTON.new()
	btn_medallion.text = "地图"
	btn_medallion.position = Vector2(0, 96)
	btn_medallion.size = Vector2(120, 28)
	btn_medallion.focus_mode = Control.FOCUS_ALL
	btn_medallion.set_meta("hud_medallion", true)
	btn_medallion.set_meta("medallion_slot", 2)
	panel.add_child(btn_a)
	panel.add_child(btn_b)
	panel.add_child(btn_medallion)
	# Same-frame initial programmatic focus & press during page build MUST stay 100% silent.
	btn_a.grab_focus()
	_click_button(btn_a)
	btn_a.pressed.emit()
	_check(_find_ui_cues(director).is_empty(),
		"PilgrimageButton stays silent during same-frame programmatic build/mount grab_focus() and setup")

	# Opening a hidden menu panel and grabbing initial focus on the visibility frame MUST also stay silent.
	await process_frame
	await process_frame
	panel.visible = false
	await process_frame
	panel.visible = true
	btn_b.grab_focus()
	_check(_find_ui_cues(director).is_empty(),
		"PilgrimageButton stays silent on initial grab_focus() when an overlay panel first becomes visible")

	# 2. Interactive focus transition after panel is settled plays -19 dB forged-needle tick with >= 45ms throttle.
	await process_frame
	await process_frame
	_clear_voice_throttles()
	director._ui_focus_last_ms = -1000
	btn_a.grab_focus()
	var focus_cues := _find_ui_cues(director, "focus")
	_check(focus_cues.size() == 1 and is_equal_approx(focus_cues[0].volume_db, -19.0),
		"interactive focus transition plays -19 dB forged-needle focus tick")
	# Immediate rapid focus bounce (< 45ms) is throttled.
	btn_b.grab_focus()
	_check(_find_ui_cues(director, "focus").size() == 1,
		"rapid <45ms focus sweep is throttled without stacking duplicate focus ticks")
	AUDIO_RETIREMENT.retire_tree(director)
	await process_frame
	OS.delay_msec(56)
	btn_a.grab_focus()
	_check(_find_ui_cues(director, "focus").size() == 1,
		"focus tick re-arms cleanly after >=45ms cooldown window")
	AUDIO_RETIREMENT.retire_tree(director)
	await process_frame

	# 3. Interactive button press (-13.5 dB brass latch), hud_medallion chime, cancel cue,
	#    and panel-closing Return button whose external action was connected BEFORE add_child().
	_clear_voice_throttles()
	_click_button(btn_a)
	var press_cues := _find_ui_cues(director, "press")
	_check(press_cues.size() == 1 and is_equal_approx(press_cues[0].volume_db, -13.5),
		"standard PilgrimageButton press emits -13.5 dB forged brass latch cue")
	_click_button(btn_medallion)
	var med_cues := _find_ui_cues(director, "medallion")
	_check(med_cues.size() == 1 and String(med_cues[0].get_meta("ui_cue_stream_path", "")) != String(press_cues[0].get_meta("ui_cue_stream_path", "")),
		"hud_medallion PilgrimageButton emits distinct warm medallion chime")
	var cancel_cue := director.play_ui_cue("cancel")
	_check(cancel_cue != null and String(cancel_cue.get_meta("ui_cue_kind", "")) == "cancel",
		"play_ui_cue supports soft cancel release cue")

	var tracked_stream_refs: Array[WeakRef] = []
	var tracked_playback_refs: Array[WeakRef] = []
	for active_cue in _find_ui_cues(director):
		if active_cue.stream != null:
			tracked_stream_refs.append(weakref(active_cue.stream))
		if active_cue.has_stream_playback():
			tracked_playback_refs.append(weakref(active_cue.get_stream_playback()))
	cancel_cue = null
	press_cues.clear()
	med_cues.clear()
	focus_cues.clear()
	AUDIO_RETIREMENT.retire_tree(director)
	await process_frame

	# Regression: interface_theme.gd:button() connects action BEFORE add_child(button); clicking a Return
	# button that synchronously hides its parent panel (and disables self) MUST still play its press cue first.
	var close_panel := Control.new()
	close_panel.position = Vector2(220, 0)
	close_panel.size = Vector2(240, 120)
	root.add_child(close_panel)
	var btn_return: Button = PILGRIMAGE_BUTTON.new()
	btn_return.text = "返回"
	btn_return.position = Vector2(16, 16)
	btn_return.size = Vector2(120, 36)
	btn_return.focus_mode = Control.FOCUS_ALL
	var return_state := {"ran": false, "cue_before_hide": false}
	btn_return.pressed.connect(func():
		return_state["ran"] = true
		return_state["cue_before_hide"] = not _find_ui_cues(director, "press").is_empty()
		close_panel.visible = false
		btn_return.disabled = true
	)
	close_panel.add_child(btn_return)
	await process_frame
	await process_frame
	_clear_voice_throttles()
	_click_button(btn_return)
	var return_press_cues := _find_ui_cues(director, "press")
	_check(bool(return_state["ran"]) and not close_panel.visible and btn_return.disabled
		and bool(return_state["cue_before_hide"]) and return_press_cues.size() == 1
		and is_equal_approx(return_press_cues[0].volume_db, -13.5),
		"panel-closing PilgrimageButton wired before add_child() emits press cue before action hides/disables it")
	return_press_cues.clear()
	close_panel.free()
	AUDIO_RETIREMENT.retire_tree(director)
	await process_frame

	# 4. Obeys user SFX = 0 and Master = 0 mute settings 100%.
	_clear_voice_throttles()
	director.set_user_volume("sfx", 0.0)
	_click_button(btn_a)
	_click_button(btn_medallion)
	_check(director.play_ui_cue("press") == null and _find_ui_cues(director).is_empty(),
		"user sfx volume = 0 mutes PilgrimageButton and play_ui_cue completely")
	director.set_user_volume("sfx", 85.0)
	director.set_user_volume("master", 0.0)
	_clear_voice_throttles()
	_click_button(btn_a)
	_check(director.play_ui_cue("press") == null and _find_ui_cues(director).is_empty(),
		"user master volume = 0 mutes PilgrimageButton and play_ui_cue completely")
	director.set_user_volume("master", 100.0)

	# 5. Stereo viewport pan helper clamps cleanly within [-0.55, +0.55].
	var world_probe := Node2D.new()
	root.add_child(world_probe)
	var cam := Camera2D.new()
	cam.position = Vector2(640, 360)
	world_probe.add_child(cam)
	cam.make_current()
	await process_frame
	var pan_center := AUDIO_DIRECTOR.compute_viewport_pan(world_probe, Vector2(640, 360))
	var pan_mid_left := AUDIO_DIRECTOR.compute_viewport_pan(world_probe, Vector2(320, 360))
	var pan_mid_right := AUDIO_DIRECTOR.compute_viewport_pan(world_probe, Vector2(960, 360))
	var pan_far_left := AUDIO_DIRECTOR.compute_viewport_pan(world_probe, Vector2(-6000, 360))
	var pan_far_right := AUDIO_DIRECTOR.compute_viewport_pan(world_probe, Vector2(8000, 360))
	var pan_nan := AUDIO_DIRECTOR.compute_viewport_pan(world_probe, Vector2(NAN, 360))
	_check(is_zero_approx(pan_center) and is_zero_approx(pan_nan),
		"compute_viewport_pan centers on camera focus and guards non-finite coordinates")
	_check(pan_mid_left < -0.10 and pan_mid_left > -0.55 and pan_mid_right > 0.10 and pan_mid_right < 0.55,
		"compute_viewport_pan scales smoothly across left/right viewport offsets (%.3f / %.3f)" % [pan_mid_left, pan_mid_right])
	_check(is_equal_approx(pan_far_left, -0.55) and is_equal_approx(pan_far_right, 0.55),
		"compute_viewport_pan clamps hard offscreen positions cleanly to [-0.55, +0.55]")

	# 6. Retirement via release_region_audio() + audio_retirement.gd drains with 0 leaks.
	_clear_voice_throttles()
	var retiring_cue := director.play_ui_cue("press")
	_check(retiring_cue != null and retiring_cue.playing, "active UI cue starts before director retirement check")
	var retiring_cue_ref: WeakRef = weakref(retiring_cue)
	retiring_cue = null
	director.release_region_audio()
	panel.free()
	world_probe.free()
	director.free()
	await process_frame
	await process_frame
	AUDIO_DIRECTOR._stream_cache.clear()
	AUDIO_DIRECTOR._npc_voice_cache.clear()
	_check(await AUDIO_RETIREMENT.drain(self, 1500), "UI micro-acoustics playbacks drain with zero pending resources")
	_check(retiring_cue_ref.get_ref() == null and AUDIO_DIRECTOR.instance == null,
		"director retirement frees active UI cue player and clears singleton")
	var leaked_refs := 0
	for sref in tracked_stream_refs + tracked_playback_refs:
		if sref.get_ref() != null:
			leaked_refs += 1
	_check(leaked_refs == 0, "all decoded UI cue streams and playbacks release after cache clear and drain")

	for bname in saved_bus_state:
		var bidx := AudioServer.get_bus_index(bname)
		if bidx >= 0:
			AudioServer.set_bus_volume_db(bidx, float(saved_bus_state[bname][0]))
			AudioServer.set_bus_mute(bidx, bool(saved_bus_state[bname][1]))
	for suffix in ["", ".tmp", ".bak"]:
		var p := ProjectSettings.globalize_path(SETTINGS_TEMP_PATH + suffix)
		if FileAccess.file_exists(SETTINGS_TEMP_PATH + suffix) or FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)

func _run() -> void:
	var fixture := ArtThemeFixture.new()
	fixture.name = "R10TactileAudioFixture"
	root.add_child(fixture)
	var raw_player: Node = (load("res://scenes/Player.tscn") as PackedScene).instantiate()
	raw_player.set_script(AudiblePlayer)
	var player: AudiblePlayer = raw_player as AudiblePlayer
	raw_player = null
	fixture.add_child(player)
	player.feel = null
	await _frames(4)

	_verify_manifest_and_stream_integrity(player)
	await _verify_three_tier_surface_landings_and_footstep_cycle(fixture, player)
	await _verify_silk_cloth_foley_and_crest_harmonics(fixture, player)

	AUDIO_RETIREMENT.retire_tree(fixture)
	fixture.free()
	player = null
	fixture = null
	await process_frame
	await process_frame
	AUDIO_DIRECTOR._stream_cache.clear()
	AUDIO_DIRECTOR._npc_voice_cache.clear()
	_clear_voice_throttles()
	_check(await AUDIO_RETIREMENT.drain(self, 1500), "player foley & Crest harmonic fixture drains all voices cleanly")

	await _verify_ui_micro_acoustics_and_viewport_pan()

	AUDIO_DIRECTOR._stream_cache.clear()
	AUDIO_DIRECTOR._npc_voice_cache.clear()
	AUDIO_DIRECTOR._voice_entries.clear()
	_clear_voice_throttles()
	await process_frame
	_check(await AUDIO_RETIREMENT.drain(self, 1500) and AUDIO_DIRECTOR.active_voice_count() == 0,
		"final audio retirement barrier completes with zero active or pending voices")
	if failures == 0:
		print("R10_TACTILE_FOLEY_ACOUSTICS_VALIDATION_PASS checks=%d failures=0" % checks)
	else:
		print("R10_TACTILE_FOLEY_ACOUSTICS_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures])
	quit(0 if failures == 0 else 1)
