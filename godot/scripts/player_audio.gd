extends RefCounted
## Player sound: one-shots and voices, 3-tier velocity-scaled surface landings,
## silk-mantle movement foley, crest finisher harmonics, wall-slide/bind loops, and footsteps.
## Moved out of player_controller.gd unchanged in external signature; it keeps one-line
## methods of the same names, so callers and validations are unaffected.

const CREST_MOVESETS := preload("res://scripts/player_crest_movesets.gd")

const WALL_JUMP_MIX_RATE := 16000
const WALL_JUMP_DURATION_S := 0.135
## Natural ±3.5% deterministic/cycled pitch steps applied to high-frequency player actions
## and footsteps when the caller passes the default pitch (1.0), preserving explicit pitches
## (e.g. pogo semitone cascade) while preventing robotic machine-gun repetition.
const PITCH_JITTER_RANGE := Vector2(0.965, 1.035)
const FOLEY_PITCH_CYCLE := [0.965, 1.012, 0.982, 1.035, 0.994, 1.024, 0.973, 1.005]
const PITCH_JITTER_KEYS := {
	"wall_jump": true,
	"jump": true,
	"double_jump": true,
	"dash": true,
	"land_soft": true,
	"land_hard": true,
	"hook": true,
	"hook_latch": true,
	"skill": true,
	"guard_block": true,
	"hurt": true,
}
const LAND_HARD_SPEED := 620.0
const LAND_SLAM_SPEED := 1050.0

## Delicate silk-mantle / cloth rustle stream (wired CC0 RPG cloth foley).
const SILK_CLOTH_STREAM_PATH := "res://assets/audio/sfx/kenney/rpg/cloth1.ogg"
const SILK_FOLEY_PROFILES := {
	"sprint": {
		"voice_key": "player_silk_sprint",
		"min_interval_ms": 170,
		"db_min": -22.5,
		"db_max": -19.5,
		"pitch_min": 1.04,
		"pitch_max": 1.16,
	},
	"turn_skid": {
		"voice_key": "player_silk_skid",
		"min_interval_ms": 110,
		"db_min": -19.5,
		"db_max": -17.0,
		"pitch_min": 1.20,
		"pitch_max": 1.28,
	},
	"ledge_mantle": {
		"voice_key": "player_silk_mantle",
		"min_interval_ms": 120,
		"db_min": -19.0,
		"db_max": -18.0,
		"pitch_min": 1.12,
		"pitch_max": 1.18,
	},
	"wall_slide": {
		"voice_key": "player_silk_wall",
		"min_interval_ms": 260,
		"db_min": -23.0,
		"db_max": -19.5,
		"pitch_min": 0.95,
		"pitch_max": 1.15,
	},
}

## Crest-differentiated swing & finisher harmonic layers (existing seal WAV cues).
const CREST_HARMONIC_PROFILES := {
	"crimson_finisher": {
		"crest": "crimson",
		"path": "res://assets/audio/seals/needle_active.wav",
		"volume_db": -14.5,
		"pitch": 1.24,
	},
	"crimson_dash_slash": {
		"crest": "crimson",
		"path": "res://assets/audio/seals/crimson_active.wav",
		"volume_db": -14.0,
		"pitch": 1.30,
	},
	"crimson_dive": {
		"crest": "crimson",
		"path": "res://assets/audio/seals/needle_active.wav",
		"volume_db": -16.0,
		"pitch": 1.18,
	},
	"bell_reaper_downsmash": {
		"crest": "bell",
		"path": "res://assets/audio/seals/bell_active.wav",
		"windup_path": "res://assets/audio/seals/bell_prepare.wav",
		"volume_db": -14.0,
		"windup_volume_db": -16.5,
		"pitch": 0.88,
		"windup_pitch": 0.92,
	},
	"bell_dash_rising_slash": {
		"crest": "bell",
		"path": "res://assets/audio/seals/bell_active.wav",
		"windup_path": "res://assets/audio/seals/bell_prepare.wav",
		"volume_db": -14.5,
		"windup_volume_db": -16.5,
		"pitch": 1.06,
		"windup_pitch": 1.04,
	},
	"salt_beam_finisher": {
		"crest": "salt",
		"path": "res://assets/audio/seals/salt_active.wav",
		"volume_db": -14.5,
		"pitch": 1.28,
	},
	"salt_dash_flash_jab": {
		"crest": "salt",
		"path": "res://assets/audio/seals/salt_hit.wav",
		"volume_db": -14.0,
		"pitch": 1.36,
	},
	"salt_precision_downthrust": {
		"crest": "salt",
		"path": "res://assets/audio/seals/salt_prepare.wav",
		"volume_db": -16.0,
		"pitch": 1.22,
	},
}

## Fine surface-tag & material resonance shaping for 3-tier landings.
const SURFACE_RESONANCE_PROFILES := {
	"moss_stone": {"pitch": 0.94, "db_trim": -0.4, "timbre": "moss_stone"},
	"bronze_bridge": {"pitch": 1.16, "db_trim": 0.4, "timbre": "bronze_bridge"},
	"wet_metal": {"pitch": 1.06, "db_trim": 0.3, "timbre": "wet_metal"},
	"rain_stone": {"pitch": 0.98, "db_trim": 0.1, "timbre": "rain_stone"},
	"sluice_bridge": {"pitch": 1.10, "db_trim": 0.35, "timbre": "sluice_bridge"},
	"salt_marble": {"pitch": 1.14, "db_trim": 0.3, "timbre": "salt_marble"},
	"vellum_bridge": {"pitch": 1.02, "db_trim": -0.25, "timbre": "vellum_bridge"},
	"greenhouse_loam": {"pitch": 0.92, "db_trim": -0.45, "timbre": "greenhouse_loam"},
	"glassvine_bridge": {"pitch": 1.20, "db_trim": 0.4, "timbre": "glassvine_bridge"},
	"obsidian_basalt": {"pitch": 0.92, "db_trim": 0.0, "timbre": "obsidian_basalt"},
	"ember_bridge": {"pitch": 1.05, "db_trim": 0.1, "timbre": "ember_bridge"},
	"crown_bone": {"pitch": 1.18, "db_trim": 0.45, "timbre": "crown_bone"},
	"void_bridge": {"pitch": 1.26, "db_trim": 0.45, "timbre": "void_bridge"},
}
const MATERIAL_RESONANCE_FALLBACK := {
	"moss": {"pitch": 0.94, "db_trim": -0.4, "timbre": "moss"},
	"copper": {"pitch": 1.14, "db_trim": 0.35, "timbre": "copper"},
	"wet": {"pitch": 1.06, "db_trim": 0.25, "timbre": "wet"},
	"salt": {"pitch": 1.14, "db_trim": 0.3, "timbre": "salt"},
	"fiber": {"pitch": 1.00, "db_trim": -0.3, "timbre": "fiber"},
	"glass": {"pitch": 1.20, "db_trim": 0.4, "timbre": "glass"},
	"obsidian": {"pitch": 0.95, "db_trim": 0.1, "timbre": "obsidian"},
}

## Pure PCM bytes (not an AudioStream Resource), so each one-shot wraps a fresh
## AudioStreamWAV that retires immediately with its player node.
static var _wall_jump_pcm: PackedByteArray = PackedByteArray()
static var _fallback_pitch_cursor := 0


static func next_foley_pitch_step(player: Node, cursor_meta: StringName = &"_foley_step_cursor") -> float:
	var count := FOLEY_PITCH_CYCLE.size()
	var idx := 0
	if player != null and is_instance_valid(player):
		idx = posmod(int(player.get_meta(cursor_meta, 0)), count)
		player.set_meta(cursor_meta, (idx + 1) % count)
	else:
		idx = posmod(_fallback_pitch_cursor, count)
		_fallback_pitch_cursor = (idx + 1) % count
	return float(FOLEY_PITCH_CYCLE[idx])


static func play_sfx(player: Node, audio_key: String, volume_db: float = -5.0, pitch_scale: float = 1.0, voice_key: String = "", voice_priority: int = 1) -> void:
	player._play_sfx_voice(audio_key, volume_db, pitch_scale, voice_key, voice_priority)


static func _build_wall_jump_stream() -> AudioStreamWAV:
	if _wall_jump_pcm.is_empty():
		var count := int(round(WALL_JUMP_MIX_RATE * WALL_JUMP_DURATION_S))
		var pcm := PackedByteArray()
		pcm.resize(count * 2)
		var noise_state := 0x51a7c3d9
		var body_phase := 0.0
		var click_phase := 0.0
		for i in count:
			var t := float(i) / float(WALL_JUMP_MIX_RATE)
			var u := float(i) / float(maxi(count - 1, 1))
			var attack := minf(1.0, t / 0.0025)
			var tail := 1.0 if u < 0.92 else maxf(0.0, (1.0 - u) / 0.08)
			var body_freq := lerpf(230.0, 520.0, 1.0 - exp(-t * 28.0))
			body_phase += TAU * body_freq / float(WALL_JUMP_MIX_RATE)
			var body := sin(body_phase) * exp(-t * 24.0) * 0.55
			var click_freq := lerpf(1180.0, 1850.0, minf(1.0, t / 0.035))
			click_phase += TAU * click_freq / float(WALL_JUMP_MIX_RATE)
			var click := sin(click_phase) * exp(-t * 58.0) * 0.35
			noise_state = int((noise_state * 1664525 + 1013904223) & 0x7fffffff)
			var white := (float(noise_state) / 1073741824.0) - 1.0
			var scrape := white * exp(-t * 68.0) * 0.28
			var sample := clampf((body + click + scrape) * attack * tail * 0.82, -1.0, 1.0)
			pcm.encode_s16(i * 2, int(round(sample * 32767.0)))
		_wall_jump_pcm = pcm
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = WALL_JUMP_MIX_RATE
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
	wav.data = _wall_jump_pcm
	return wav


static func play_sfx_voice(player: Node, audio_key: String, volume_db: float = -5.0, pitch_scale: float = 1.0, voice_key: String = "", voice_priority: int = 1) -> Node:
	if not player._should_play_sfx():
		return null
	# 声部准入（AudioDirector 契约）：同 key 最小间隔/并发上限/全局 24 声部抢占。
	var resolved_voice_key := voice_key if not voice_key.is_empty() else "player_" + audio_key
	var voice_ticket = player._request_voice(resolved_voice_key, voice_priority)
	if voice_ticket == 0:
		return null
	var stream: AudioStream = _build_wall_jump_stream() if audio_key == "wall_jump" else player._load_sfx_stream(audio_key)
	if stream == null:
		# 声部回滚（AudioDirector 契约）：流缺失/解码失败时释放已占用的声部。
		player._release_voice(voice_ticket)
		return null
	var resolved_pitch := pitch_scale
	if PITCH_JITTER_KEYS.has(audio_key) and is_equal_approx(pitch_scale, 1.0):
		resolved_pitch = clampf(next_foley_pitch_step(player, &"_foley_action_pitch_cursor"), PITCH_JITTER_RANGE.x, PITCH_JITTER_RANGE.y)
	var player_node := AudioStreamPlayer2D.new()
	player_node.name = "Sfx_" + audio_key
	player_node.set_meta("retire_after_playback", true)
	# 总线归位（音频规格 §5.1）：玩家动作音走 SFXPlayer 子总线，缺席时回落 SFX/Master。
	player_node.bus = player._sfx_bus_name()
	player_node.stream = stream
	player_node.volume_db = volume_db
	player_node.pitch_scale = resolved_pitch
	player_node.max_distance = 900.0
	player.add_child(player_node)
	player_node.finished.connect(Callable(player_node, "queue_free"))
	player._start_voice(voice_ticket, player_node)
	_trigger_contextual_acoustics(player, audio_key, resolved_voice_key)
	return player_node


static func _trigger_contextual_acoustics(player: Node, audio_key: String, resolved_voice_key: String) -> void:
	if player == null or not is_instance_valid(player):
		return
	if audio_key == "land_soft":
		var raw_mantle: Variant = player.get("ledge_mantle_timer")
		if (raw_mantle is float or raw_mantle is int) and float(raw_mantle) > 0.0:
			play_silk_cloth_foley(player, "ledge_mantle", 1.0)
	if resolved_voice_key == "player_attack":
		play_crest_attack_harmonic(player, &"", false)
	elif resolved_voice_key == "player_heavy_windup":
		var move_id := CREST_MOVESETS.current_move_id(player)
		if move_id in [&"bell_reaper_downsmash", &"bell_dash_rising_slash"]:
			play_crest_attack_harmonic(player, move_id, true)


static func play_crest_attack_harmonic(player: Node, explicit_move_id: StringName = &"", is_windup_phase: bool = false) -> Node:
	if player == null or not is_instance_valid(player) or not player._should_play_sfx():
		return null
	var active_skill: Variant = player.get("active_skill")
	if active_skill is Dictionary and not (active_skill as Dictionary).is_empty():
		return null
	var move_id := explicit_move_id if explicit_move_id != &"" else CREST_MOVESETS.current_move_id(player)
	var move_key := String(move_id)
	if not CREST_HARMONIC_PROFILES.has(move_key):
		return null
	var profile: Dictionary = CREST_HARMONIC_PROFILES[move_key]
	var voice_key := "player_crest_windup" if is_windup_phase else "player_crest_harmonic"
	# Strictly priority 2 (foley/harmonic sweetening) so combat impacts and P0 warnings always win.
	var voice_ticket = player._request_voice(voice_key, 2, 42, 2)
	if voice_ticket == 0:
		return null
	var path := String(profile.get("windup_path", profile.get("path", ""))) if is_windup_phase else String(profile.get("path", ""))
	var stream: AudioStream = player._load_stream_for_path(path)
	if stream == null:
		player._release_voice(voice_ticket)
		return null
	var base_db := float(profile.get("windup_volume_db", profile.get("volume_db", -15.0))) if is_windup_phase else float(profile.get("volume_db", -15.0))
	var base_pitch := float(profile.get("windup_pitch", profile.get("pitch", 1.0))) if is_windup_phase else float(profile.get("pitch", 1.0))
	var step_mult := lerpf(1.0, next_foley_pitch_step(player, &"_foley_crest_pitch_cursor"), 0.65)
	var crest_name := String(profile.get("crest", CREST_MOVESETS.crest_id(player)))
	var harmonic_node := AudioStreamPlayer2D.new()
	harmonic_node.name = "Sfx_crest_harmonic"
	harmonic_node.set_meta("retire_after_playback", true)
	harmonic_node.set_meta("crest_id", crest_name)
	harmonic_node.set_meta("crest_move_id", move_key)
	harmonic_node.set_meta("crest_harmonic_phase", "windup" if is_windup_phase else "strike")
	harmonic_node.set_meta("crest_stream_path", path)
	harmonic_node.bus = player._sfx_bus_name()
	harmonic_node.stream = stream
	harmonic_node.volume_db = base_db
	harmonic_node.pitch_scale = base_pitch * step_mult
	harmonic_node.max_distance = 900.0
	player.add_child(harmonic_node)
	harmonic_node.finished.connect(Callable(harmonic_node, "queue_free"))
	player._start_voice(voice_ticket, harmonic_node)
	return harmonic_node


static func play_silk_cloth_foley(player: Node, motion_kind: String, intensity: float = 1.0) -> Node:
	if player == null or not is_instance_valid(player) or not player._should_play_sfx():
		return null
	if not SILK_FOLEY_PROFILES.has(motion_kind):
		return null
	var profile: Dictionary = SILK_FOLEY_PROFILES[motion_kind]
	var clamped := clampf(intensity, 0.0, 1.0)
	# Priority 2 + max_voices 1 per motion family guarantees silk rustle never steals combat/warning voices.
	var voice_ticket = player._request_voice(String(profile["voice_key"]), 2, int(profile["min_interval_ms"]), 1)
	if voice_ticket == 0:
		return null
	var stream: AudioStream = player._load_stream_for_path(SILK_CLOTH_STREAM_PATH)
	if stream == null:
		player._release_voice(voice_ticket)
		return null
	var pitch_step := next_foley_pitch_step(player, &"_foley_cloth_pitch_cursor")
	var cloth_node := AudioStreamPlayer2D.new()
	cloth_node.name = "Sfx_silk_cloth"
	cloth_node.set_meta("retire_after_playback", true)
	cloth_node.set_meta("silk_foley_kind", motion_kind)
	cloth_node.set_meta("silk_stream_path", SILK_CLOTH_STREAM_PATH)
	cloth_node.bus = player._sfx_bus_name()
	cloth_node.stream = stream
	cloth_node.volume_db = lerpf(float(profile["db_min"]), float(profile["db_max"]), clamped)
	cloth_node.pitch_scale = lerpf(float(profile["pitch_min"]), float(profile["pitch_max"]), clamped) * pitch_step
	cloth_node.max_distance = 900.0
	player.add_child(cloth_node)
	cloth_node.finished.connect(Callable(cloth_node, "queue_free"))
	player._start_voice(voice_ticket, cloth_node)
	return cloth_node


static func play_land_sfx(player: Node, fall_speed: float) -> void:
	var speed := maxf(fall_speed, 0.0)
	var raw_atk_t: Variant = player.get("attack_timer") if (player != null and is_instance_valid(player)) else null
	var downstrike_attack_live: bool = (raw_atk_t is float or raw_atk_t is int) and float(raw_atk_t) > 0.0
	var is_downstrike_slam: bool = player != null and is_instance_valid(player) and bool(player.get("traversal_downstrike_active")) and downstrike_attack_live
	if speed >= LAND_SLAM_SPEED or is_downstrike_slam:
		var slam_t := 1.0 if (is_downstrike_slam and speed < LAND_SLAM_SPEED) else clampf((speed - LAND_SLAM_SPEED) / 450.0, 0.0, 1.0)
		player._play_sfx("land_hard", -5.5, 0.86, "player_land")
		_play_land_material_layer(player, -11.5, 0.78)
		_play_land_surface_resonance(player, 3, slam_t, -13.0, -10.5, 1.04)
	elif speed >= LAND_HARD_SPEED:
		var t := clampf((speed - LAND_HARD_SPEED) / (LAND_SLAM_SPEED - LAND_HARD_SPEED), 0.0, 1.0)
		player._play_sfx("land_hard", lerpf(-8.5, -6.5, t), 1.0, "player_land")
		_play_land_material_layer(player, -16.0, 0.90)
		_play_land_surface_resonance(player, 2, t, -16.0, -13.5, 0.98)
	else:
		var t := clampf(speed / LAND_HARD_SPEED, 0.0, 1.0)
		player._play_sfx("land_soft", lerpf(-10.5, -8.5, t), 1.0, "player_land")
		_play_land_surface_resonance(player, 1, t, -20.0, -17.0, 1.05)


static func _resolve_material_and_surface(player: Node) -> Dictionary:
	var material_key := footstep_material_key(player as CharacterBody2D) if player is CharacterBody2D else String(player.FOOTSTEP_MATERIAL_REMAP.get(player.footstep_material, player.footstep_material))
	var surface_tag := contacted_surface_tag(player as CharacterBody2D) if player is CharacterBody2D else ""
	var profile: Dictionary = SURFACE_RESONANCE_PROFILES.get(
		surface_tag,
		MATERIAL_RESONANCE_FALLBACK.get(material_key, MATERIAL_RESONANCE_FALLBACK["moss"])
	)
	return {
		"material_key": material_key,
		"surface_tag": surface_tag if not surface_tag.is_empty() else material_key,
		"profile": profile,
	}


static func _play_land_material_layer(player: Node, volume_db: float, pitch_mult: float) -> Node:
	if not player._should_play_sfx():
		return null
	var voice_ticket = player._request_voice("player_land_surface", 1, 40, 2)
	if voice_ticket == 0:
		return null
	var resolved := _resolve_material_and_surface(player)
	var material_key := String(resolved["material_key"])
	var variants: Array = player.FOOTSTEP_VARIANTS.get(material_key, player.FOOTSTEP_VARIANTS["moss"])
	if variants.is_empty():
		player._release_voice(voice_ticket)
		return null
	var cursor := posmod(int(player.get_meta(&"_foley_land_variant_cursor", 0)), variants.size())
	player.set_meta(&"_foley_land_variant_cursor", (cursor + 1) % variants.size())
	player.set_meta(&"_last_land_stomp_variant_idx", cursor)
	var path := String(variants[cursor])
	var stream = player._load_stream_for_path(path)
	if stream == null:
		player._release_voice(voice_ticket)
		return null
	var player_node := AudioStreamPlayer2D.new()
	player_node.name = "Sfx_land_surface"
	player_node.set_meta("retire_after_playback", true)
	player_node.set_meta("land_surface_material_key", material_key)
	player_node.set_meta("land_surface_tag", String(resolved["surface_tag"]))
	player_node.set_meta("land_surface_stream_path", path)
	player_node.bus = player._sfx_bus_name()
	player_node.stream = stream
	player_node.volume_db = volume_db
	player_node.pitch_scale = float(player.FOOTSTEP_BASE_PITCH.get(material_key, 1.0)) * pitch_mult
	player_node.max_distance = 900.0
	player.add_child(player_node)
	player_node.finished.connect(Callable(player_node, "queue_free"))
	player._start_voice(voice_ticket, player_node)
	return player_node


static func _play_land_surface_resonance(player: Node, tier: int, weight_t: float, min_db: float, max_db: float, tier_pitch: float) -> Node:
	if player == null or not is_instance_valid(player) or not player._should_play_sfx():
		return null
	var voice_key := "player_land_surface_whisper" if tier == 1 else "player_land_surface_resonance"
	var voice_ticket = player._request_voice(voice_key, 2, 35, 2)
	if voice_ticket == 0:
		return null
	var resolved := _resolve_material_and_surface(player)
	var material_key := String(resolved["material_key"])
	var surface_tag := String(resolved["surface_tag"])
	var profile: Dictionary = resolved["profile"]
	var variants: Array = player.FOOTSTEP_VARIANTS.get(material_key, player.FOOTSTEP_VARIANTS["moss"])
	if variants.is_empty():
		player._release_voice(voice_ticket)
		return null
	var base_cursor := posmod(int(player.get_meta(&"_foley_land_res_cursor", 0)), variants.size())
	player.set_meta(&"_foley_land_res_cursor", (base_cursor + 2) % variants.size())
	# Offset from primary stomp cursor so simultaneous stomp + resonance never phase-comb on the same file.
	var variant_idx := (base_cursor + 2) % variants.size()
	var last_stomp_idx := int(player.get_meta(&"_last_land_stomp_variant_idx", -1))
	if tier >= 2 and variant_idx == last_stomp_idx and variants.size() > 1:
		variant_idx = (variant_idx + 1) % variants.size()
	var path := String(variants[variant_idx])
	var stream = player._load_stream_for_path(path)
	if stream == null:
		player._release_voice(voice_ticket)
		return null
	var raw_db := lerpf(min_db + 0.45, max_db - 0.45, clampf(weight_t, 0.0, 1.0)) + float(profile.get("db_trim", 0.0))
	var resolved_db := clampf(raw_db, min_db, max_db)
	var base_mat_pitch := float(player.FOOTSTEP_BASE_PITCH.get(material_key, 1.0))
	var profile_pitch := float(profile.get("pitch", 1.0))
	var pitch_step := next_foley_pitch_step(player, &"_foley_land_pitch_cursor")
	var res_node := AudioStreamPlayer2D.new()
	res_node.name = "Sfx_land_surface_whisper" if tier == 1 else "Sfx_land_surface_resonance"
	res_node.set_meta("retire_after_playback", true)
	res_node.set_meta("land_surface_tier", tier)
	res_node.set_meta("land_surface_material_key", material_key)
	res_node.set_meta("land_surface_tag", surface_tag)
	res_node.set_meta("land_surface_timbre", String(profile.get("timbre", material_key)))
	res_node.set_meta("land_surface_stream_path", path)
	res_node.bus = player._sfx_bus_name()
	res_node.stream = stream
	res_node.volume_db = resolved_db
	res_node.pitch_scale = base_mat_pitch * profile_pitch * tier_pitch * pitch_step
	res_node.max_distance = 900.0
	player.add_child(res_node)
	res_node.finished.connect(Callable(res_node, "queue_free"))
	player._start_voice(voice_ticket, res_node)
	return res_node


static func sfx_bus_name(player: Node) -> String:
	if AudioServer.get_bus_index("SFXPlayer") != -1:
		return "SFXPlayer"
	return "SFX" if AudioServer.get_bus_index("SFX") != -1 else "Master"


static func should_play_sfx(player: Node) -> bool:
	if DisplayServer.get_name() != "headless":
		return true
	for arg in OS.get_cmdline_args():
		if String(arg).contains("audio_visual_validation.gd"):
			return true
	return false


static func load_sfx_stream(player: Node, audio_key: String, looped: bool = false) -> AudioStream:
	return player._load_stream_for_path(String(player.SFX.get(audio_key, "")), looped)


static func update_wall_slide_audio(player: Node) -> void:
	var max_slide := maxf(float(player.wall_slide_max_speed), 1.0)
	var slide_ratio := clampf(float(player.velocity.y) / max_slide, 0.0, 1.0)
	if player.wall_sliding and not player.was_wall_sliding:
		player._play_sfx("wall_grip_attach", -7.0)
		play_silk_cloth_foley(player, "wall_slide", maxf(0.35, slide_ratio))
		# ch2 beat `wall_grip`（manifest ch02_beat_01）：雨铸运河（copper 主题）贴墙时
		# 吸附音 0.15s 后叠一层水滴尾音。
		if player.footstep_material == "copper" and player.is_inside_tree():
			player.get_tree().create_timer(0.15, false).timeout.connect(func() -> void:
				if is_instance_valid(player) and player.is_inside_tree() and not player.is_queued_for_deletion() and player.footstep_material == "copper":
					player._play_sfx("ch02_beat_wall_grip_drip", -12.0))
		player._start_wall_slide_loop()
	elif not player.wall_sliding and player.was_wall_sliding:
		player._stop_wall_slide_loop()
	if player.wall_sliding:
		if player.wall_slide_audio != null and is_instance_valid(player.wall_slide_audio):
			player.wall_slide_audio.pitch_scale = clampf(0.85 + slide_ratio * 0.35, 0.8, 1.35)
		if float(player.velocity.y) > 35.0:
			play_silk_cloth_foley(player, "wall_slide", slide_ratio)
	player.was_wall_sliding = player.wall_sliding


static func start_wall_slide_loop(player: Node) -> void:
	if is_instance_valid(player.wall_slide_audio) and player.wall_slide_audio.playing:
		return
	if not player._should_play_sfx():
		return
	var voice_ticket = player._request_voice("player_wall_slide_loop", 1, 40, 1)
	if voice_ticket == 0:
		return
	if player.wall_slide_audio == null or not is_instance_valid(player.wall_slide_audio):
		player.wall_slide_audio = AudioStreamPlayer2D.new()
		player.wall_slide_audio.name = "SfxLoop_wall_slide"
		player.wall_slide_audio.bus = player._sfx_bus_name()
		player.wall_slide_audio.volume_db = -13.0
		player.wall_slide_audio.max_distance = 900.0
		player.add_child(player.wall_slide_audio)
	if player.wall_slide_audio.stream == null:
		# Region retirement releases streams while the persistent player survives.
		var stream: AudioStream = player._load_sfx_stream("wall_slide_loop", true)
		if stream == null:
			player._release_voice(voice_ticket)
			return
		player.wall_slide_audio.stream = stream
	if not player.wall_slide_audio.playing:
		player._start_voice(voice_ticket, player.wall_slide_audio, true)


static func start_bind_channel(player: Node) -> void:
	if not player._should_play_sfx():
		return
	var voice_ticket = player._request_voice("player_bind_channel", 1, 40, 1)
	if voice_ticket == 0:
		return
	if player.bind_channel_audio == null or not is_instance_valid(player.bind_channel_audio):
		player.bind_channel_audio = AudioStreamPlayer2D.new()
		player.bind_channel_audio.name = "SfxLoop_bind_channel"
		player.bind_channel_audio.bus = player._sfx_bus_name()
		player.bind_channel_audio.volume_db = -12.0
		player.bind_channel_audio.max_distance = 900.0
		player.add_child(player.bind_channel_audio)
	if player.bind_channel_audio.stream == null:
		# Region retirement releases streams while the persistent player survives.
		var stream: AudioStream = player._load_sfx_stream("bind_channel", true)
		if stream == null:
			player._release_voice(voice_ticket)
			return
		player.bind_channel_audio.stream = stream
	player.bind_channel_audio.pitch_scale = player.BIND_CHANNEL_PITCH.x
	if player.bind_channel_audio.playing:
		player._release_voice(voice_ticket)
		return
	player._start_voice(voice_ticket, player.bind_channel_audio, true)


static func stop_bind_channel(player: Node) -> void:
	if player.bind_channel_audio != null and is_instance_valid(player.bind_channel_audio) and player.bind_channel_audio.playing:
		player.bind_channel_audio.stop()


static func stop_wall_slide_loop(player: Node) -> void:
	if player.wall_slide_audio != null and is_instance_valid(player.wall_slide_audio) and player.wall_slide_audio.playing:
		player.wall_slide_audio.stop()


static func _update_silk_movement_state(player: Node) -> void:
	if player == null or not is_instance_valid(player):
		return
	var raw_skid: Variant = player.get("sprint_skid_timer")
	var skidding := (raw_skid is float or raw_skid is int) and float(raw_skid) > 0.0
	var was_skidding := bool(player.get_meta(&"_silk_was_skidding", false))
	player.set_meta(&"_silk_was_skidding", skidding)
	if skidding and not was_skidding:
		var base_spd := maxf(float(player.speed), 1.0)
		var skid_ratio := clampf(absf(float(player.velocity.x)) / (base_spd * 1.28), 0.35, 1.0)
		play_silk_cloth_foley(player, "turn_skid", skid_ratio)

	var raw_mantle: Variant = player.get("ledge_mantle_timer")
	var mantling := (raw_mantle is float or raw_mantle is int) and float(raw_mantle) > 0.0
	var was_mantling := bool(player.get_meta(&"_silk_was_mantling", false))
	player.set_meta(&"_silk_was_mantling", mantling)
	if mantling and not was_mantling:
		play_silk_cloth_foley(player, "ledge_mantle", 1.0)

	if player.get("hold_sprinting") == true and player.is_on_floor() and float(player.dash_timer) <= 0.0 and float(player.attack_timer) <= 0.0:
		var base_speed := maxf(float(player.speed), 1.0)
		var motion_speed := maxf(float(player.ground_motion_speed), absf(float(player.velocity.x)))
		if motion_speed >= base_speed * 1.04:
			var sprint_ratio := clampf((motion_speed - base_speed) / (base_speed * 0.32), 0.25, 1.0)
			play_silk_cloth_foley(player, "sprint", sprint_ratio)


static func update_footsteps(player: Node, _delta: float) -> void:
	var contacts = player.footstep_contacts
	player.footstep_contacts = 0
	_update_silk_movement_state(player)
	if contacts <= 0 or not player.is_on_floor() or player.dash_timer > 0.0 or player.attack_timer > 0.0 or player.ground_motion_speed < 60.0:
		return
	player._play_footstep()


static func play_footstep(player: Node) -> void:
	if not player._should_play_sfx():
		return
	var voice_ticket = player._request_voice("player_footstep", 2, 90, 2)
	if voice_ticket == 0:
		return
	var material_key := footstep_material_key(player)
	var variants: Array = player.FOOTSTEP_VARIANTS.get(material_key, player.FOOTSTEP_VARIANTS["moss"])
	if variants.is_empty():
		player._release_voice(voice_ticket)
		return
	# 互质步进变体轮换 + 8 阶低差异 ±3.5% 微音高循环（40 步不重样，彻底消除机关枪重复感）。
	var step_cursor := posmod(int(player.get_meta(&"_foley_step_variant_cursor", 0)), maxi(variants.size(), 1))
	var stride := 2 if variants.size() % 2 != 0 else 1
	player.set_meta(&"_foley_step_variant_cursor", (step_cursor + stride) % variants.size())
	var path := String(variants[step_cursor])
	var stream = player._load_stream_for_path(path)
	if stream == null:
		player._release_voice(voice_ticket)
		return
	var pitch_step := next_foley_pitch_step(player, &"_foley_step_cursor")
	var player_node := AudioStreamPlayer2D.new()
	player_node.name = "SfxStep"
	player_node.set_meta("retire_after_playback", true)
	player_node.set_meta("footstep_material_key", material_key)
	player_node.set_meta("footstep_surface_tag", contacted_surface_tag(player) if player is CharacterBody2D else "")
	player_node.set_meta("footstep_stream_path", path)
	player_node.set_meta("footstep_pitch_step", pitch_step)
	player_node.bus = player._sfx_bus_name()
	player_node.stream = stream
	player_node.volume_db = player.FOOTSTEP_VOLUME_DB
	player_node.pitch_scale = float(player.FOOTSTEP_BASE_PITCH.get(material_key, 1.0)) * pitch_step
	player_node.max_distance = 900.0
	player.add_child(player_node)
	player_node.finished.connect(Callable(player_node, "queue_free"))
	player._start_voice(voice_ticket, player_node)
	if player.get("hold_sprinting") == true:
		var base_speed := maxf(float(player.speed), 1.0)
		var motion_speed := maxf(float(player.ground_motion_speed), absf(float(player.velocity.x)))
		var sprint_ratio := clampf((motion_speed - base_speed) / (base_speed * 0.32), 0.35, 1.0)
		play_silk_cloth_foley(player, "sprint", sprint_ratio)


## Controlled per-chapter footstep_surface whitelist mapped onto the six existing
## footstep audio families (reusing player.FOOTSTEP_VARIANTS with zero new audio).
## Scoping by art theme keeps Ch5 (obsidian_pilgrim) and Ch6 (silent_crown) strictly
## isolated even though both share the "obsidian" base footstep material.
const FOOTSTEP_SURFACE_BY_ART_THEME := {
	"moss_cavern": {
		"moss_stone": "moss",
		"bronze_bridge": "copper",
	},
	"rain_foundry": {
		"wet_metal": "wet",
		"rain_stone": "copper",
		"sluice_bridge": "copper",
	},
	"salt_archive": {
		"salt_marble": "salt",
		"vellum_bridge": "fiber",
	},
	"string_greenhouse": {
		"greenhouse_loam": "fiber",
		"glassvine_bridge": "glass",
	},
	"obsidian_pilgrim": {
		"obsidian_basalt": "obsidian",
		"ember_bridge": "fiber",
	},
	"silent_crown": {
		"crown_bone": "obsidian",
		"void_bridge": "glass",
	},
}

const FOOTSTEP_THEME_BY_ART_THEME := {
	"moss_cavern": "moss",
	"rain_foundry": "copper",
	"salt_archive": "salt",
	"string_greenhouse": "fiber",
	"obsidian_pilgrim": "obsidian",
	"silent_crown": "obsidian",
}

## Legacy fallback map when no ancestor provides _art_theme_id() (e.g. minimal
## isolated fixtures). Deliberately excludes Ch5/Ch6 bridge overrides so shared
## "obsidian" cannot leak ember_bridge or void_bridge across chapters.
const FOOTSTEP_SURFACE_BY_THEME := {
	"moss": {
		"moss_stone": "moss",
		"bronze_bridge": "copper",
	},
	"copper": {
		"wet_metal": "wet",
		"rain_stone": "copper",
		"sluice_bridge": "copper",
	},
	"salt": {
		"salt_marble": "salt",
		"vellum_bridge": "fiber",
	},
	"fiber": {
		"greenhouse_loam": "fiber",
		"glassvine_bridge": "glass",
	},
	"obsidian": {
		"obsidian_basalt": "obsidian",
		"crown_bone": "obsidian",
	},
}


static func _player_art_theme(player: Node) -> String:
	var node: Node = player.get_parent()
	while is_instance_valid(node):
		if node.has_method("_art_theme_id"):
			return String(node._art_theme_id())
		node = node.get_parent()
	return ""


static func footstep_surface_map(theme: String, art_theme: String = "") -> Dictionary:
	if not art_theme.is_empty() and FOOTSTEP_THEME_BY_ART_THEME.get(art_theme, "") == theme:
		return FOOTSTEP_SURFACE_BY_ART_THEME.get(art_theme, {})
	return FOOTSTEP_SURFACE_BY_THEME.get(theme, {})


static func _foot_center_floor_collider(player: CharacterBody2D, floor_dot: float, max_depth: float) -> Object:
	if not player.is_inside_tree() or max_depth <= 0.0:
		return null
	var world := player.get_world_2d()
	if world == null or world.direct_space_state == null:
		return null
	var up := player.up_direction
	var query := PhysicsRayQueryParameters2D.create(
		player.global_position + up * 2.0,
		player.global_position - up * max_depth,
		player.collision_mask,
		[player.get_rid()]
	)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	var hit := world.direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return null
	if Vector2(hit.get("normal", Vector2.ZERO)).dot(up) < floor_dot:
		return null
	var collider: Object = hit.get("collider")
	return collider if is_instance_valid(collider) else null


static func _admitted_floor_collider(player: CharacterBody2D) -> Object:
	if player == null or not is_instance_valid(player) or not player.is_on_floor():
		return null
	var floor_dot := cos(player.floor_max_angle)
	var foot_x := player.global_position.x
	var best_collider: Object = null
	var best_distance := INF
	for i in range(player.get_slide_collision_count()):
		var contact := player.get_slide_collision(i)
		if contact.get_normal().dot(player.up_direction) < floor_dot:
			continue
		var collider := contact.get_collider()
		if not is_instance_valid(collider):
			continue
		var distance := absf(contact.get_position().x - foot_x)
		if best_collider == null or distance < best_distance:
			best_distance = distance
			best_collider = collider
	if best_collider != null:
		if best_distance > 1.0:
			var center_collider := _foot_center_floor_collider(player, floor_dot, 4.0)
			if center_collider != null:
				return center_collider
		return best_collider
	if player.floor_snap_length <= 0.0:
		return null
	var snap_center := _foot_center_floor_collider(player, floor_dot, player.floor_snap_length)
	if snap_center != null:
		return snap_center
	var snap := KinematicCollision2D.new()
	if player.test_move(player.global_transform, -player.up_direction * player.floor_snap_length, snap, player.safe_margin) \
			and snap.get_normal().dot(player.up_direction) >= floor_dot:
		return snap.get_collider()
	return null


static func contacted_surface_tag(player: CharacterBody2D) -> String:
	if player == null or not is_instance_valid(player):
		return ""
	var theme: String = player.footstep_material
	var theme_surfaces: Dictionary = footstep_surface_map(theme, _player_art_theme(player))
	if theme_surfaces.is_empty() or not player.is_on_floor():
		return ""
	var body := _admitted_floor_collider(player)
	if not is_instance_valid(body):
		return ""
	var surface := String(body.get_meta("footstep_surface", ""))
	return surface if theme_surfaces.has(surface) else ""


## Read the ground on the admitted contact only. Sounds, cadence, and movement
## do not depend on terrain names or map visits; only whitelisted physical
## footstep_surface metadata on the contacted floor body overrides the chapter fallback.
static func footstep_material_key(player: CharacterBody2D) -> String:
	var theme: String = player.footstep_material
	var fallback := String(player.FOOTSTEP_MATERIAL_REMAP.get(theme, theme))
	var theme_surfaces: Dictionary = footstep_surface_map(theme, _player_art_theme(player))
	if theme_surfaces.is_empty() or not player.is_on_floor():
		return fallback
	var body := _admitted_floor_collider(player)
	if body != null:
		return _footstep_support_key(body, theme_surfaces, fallback)
	return fallback


static func _footstep_support_key(body: Object, theme_surfaces: Dictionary, fallback: String) -> String:
	if not is_instance_valid(body):
		return fallback
	var surface := String(body.get_meta("footstep_surface", ""))
	return String(theme_surfaces.get(surface, fallback))
