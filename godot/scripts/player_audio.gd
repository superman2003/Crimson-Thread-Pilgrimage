extends RefCounted
## Player sound: one-shots and voices, landing, wall-slide and bind loops, and footsteps.
## Moved out of player_controller.gd unchanged in behaviour; it keeps one-line
## methods of the same names, so callers and validations are unaffected.

const WALL_JUMP_MIX_RATE := 16000
const WALL_JUMP_DURATION_S := 0.135
## Natural ±4% pitch jitter applied to high-frequency player actions when the
## caller passes the default pitch (1.0), preserving explicit pitches (e.g. pogo).
const PITCH_JITTER_RANGE := Vector2(0.96, 1.04)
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
## Pure PCM bytes (not an AudioStream Resource), so each one-shot wraps a fresh
## AudioStreamWAV that retires immediately with its player node.
static var _wall_jump_pcm: PackedByteArray = PackedByteArray()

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
        resolved_pitch = randf_range(PITCH_JITTER_RANGE.x, PITCH_JITTER_RANGE.y)
    var player_node := AudioStreamPlayer2D.new()
    player_node.name = "Sfx_" + audio_key
    player_node.set_meta("retire_after_playback",true)
    # 总线归位（音频规格 §5.1）：玩家动作音走 SFXPlayer 子总线，缺席时回落 SFX/Master。
    player_node.bus = player._sfx_bus_name()
    player_node.stream = stream
    player_node.volume_db = volume_db
    player_node.pitch_scale = resolved_pitch
    player_node.max_distance = 900.0
    player.add_child(player_node)
    player_node.finished.connect(Callable(player_node, "queue_free"))
    player._start_voice(voice_ticket,player_node)
    return player_node


static func play_land_sfx(player: Node, fall_speed: float) -> void:
    var speed := maxf(fall_speed, 0.0)
    if speed >= LAND_SLAM_SPEED:
        player._play_sfx("land_hard", -5.5, 0.86, "player_land")
        _play_land_material_layer(player, -11.5, 0.78)
    elif speed >= LAND_HARD_SPEED:
        var t := clampf((speed - LAND_HARD_SPEED) / (LAND_SLAM_SPEED - LAND_HARD_SPEED), 0.0, 1.0)
        player._play_sfx("land_hard", lerpf(-8.5, -6.5, t), 1.0, "player_land")
        _play_land_material_layer(player, -16.0, 0.90)
    else:
        var t := clampf(speed / LAND_HARD_SPEED, 0.0, 1.0)
        player._play_sfx("land_soft", lerpf(-10.5, -8.5, t), 1.0, "player_land")


static func _play_land_material_layer(player: Node, volume_db: float, pitch_mult: float) -> Node:
    if not player._should_play_sfx():
        return null
    var voice_ticket = player._request_voice("player_land_surface", 1, 40, 2)
    if voice_ticket == 0:
        return null
    var material_key := footstep_material_key(player as CharacterBody2D) if player is CharacterBody2D else String(player.FOOTSTEP_MATERIAL_REMAP.get(player.footstep_material, player.footstep_material))
    var variants: Array = player.FOOTSTEP_VARIANTS.get(material_key, player.FOOTSTEP_VARIANTS["moss"])
    if variants.is_empty():
        player._release_voice(voice_ticket)
        return null
    var path := String(variants[randi() % variants.size()])
    var stream = player._load_stream_for_path(path)
    if stream == null:
        player._release_voice(voice_ticket)
        return null
    var player_node := AudioStreamPlayer2D.new()
    player_node.name = "Sfx_land_surface"
    player_node.set_meta("retire_after_playback", true)
    player_node.set_meta("land_surface_material_key", material_key)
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
    if player.wall_sliding and not player.was_wall_sliding:
        player._play_sfx("wall_grip_attach", -7.0)
        # ch2 beat `wall_grip`（manifest ch02_beat_01）：雨铸运河（copper 主题）贴墙时
        # 吸附音 0.15s 后叠一层水滴尾音。
        if player.footstep_material == "copper" and player.is_inside_tree():
            player.get_tree().create_timer(0.15, false).timeout.connect(func() -> void:
                if is_instance_valid(player) and player.is_inside_tree() and not player.is_queued_for_deletion() and player.footstep_material == "copper":
                    player._play_sfx("ch02_beat_wall_grip_drip", -12.0))
        player._start_wall_slide_loop()
    elif not player.wall_sliding and player.was_wall_sliding:
        player._stop_wall_slide_loop()
    if player.wall_sliding and player.wall_slide_audio != null and is_instance_valid(player.wall_slide_audio):
        player.wall_slide_audio.pitch_scale = clampf(0.85 + player.velocity.y / maxf(player.wall_slide_max_speed, 1.0) * 0.35, 0.8, 1.35)
    player.was_wall_sliding = player.wall_sliding


static func start_wall_slide_loop(player: Node) -> void:
    if is_instance_valid(player.wall_slide_audio) and player.wall_slide_audio.playing:return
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
        player._start_voice(voice_ticket,player.wall_slide_audio,true)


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
    player._start_voice(voice_ticket,player.bind_channel_audio,true)


static func stop_bind_channel(player: Node) -> void:
    if player.bind_channel_audio != null and is_instance_valid(player.bind_channel_audio) and player.bind_channel_audio.playing:
        player.bind_channel_audio.stop()


static func stop_wall_slide_loop(player: Node) -> void:
    if player.wall_slide_audio != null and is_instance_valid(player.wall_slide_audio) and player.wall_slide_audio.playing:
        player.wall_slide_audio.stop()


static func update_footsteps(player: Node, _delta: float) -> void:
    var contacts = player.footstep_contacts
    player.footstep_contacts = 0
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
    var path := String(variants[randi() % variants.size()])
    var stream = player._load_stream_for_path(path)
    if stream == null:
        player._release_voice(voice_ticket)
        return
    var player_node := AudioStreamPlayer2D.new()
    player_node.name = "SfxStep"
    player_node.set_meta("retire_after_playback",true)
    player_node.set_meta("footstep_material_key", material_key)
    player_node.set_meta("footstep_stream_path", path)
    player_node.bus = player._sfx_bus_name()
    player_node.stream = stream
    player_node.volume_db = player.FOOTSTEP_VOLUME_DB
    # 变体随机轮播 + ±4% 随机变调（丝之歌式"连打不重样"的最低成本实现）。
    player_node.pitch_scale = float(player.FOOTSTEP_BASE_PITCH.get(material_key, 1.0)) * randf_range(0.96, 1.04)
    player_node.max_distance = 900.0
    player.add_child(player_node)
    player_node.finished.connect(Callable(player_node, "queue_free"))
    player._start_voice(voice_ticket,player_node)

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


## Read the ground on the admitted contact only. Sounds, cadence, and movement
## do not depend on terrain names or map visits; only whitelisted physical
## footstep_surface metadata on the contacted floor body overrides the chapter fallback.
static func footstep_material_key(player: CharacterBody2D) -> String:
    var theme: String = player.footstep_material
    var fallback := String(player.FOOTSTEP_MATERIAL_REMAP.get(theme, theme))
    var theme_surfaces: Dictionary = footstep_surface_map(theme, _player_art_theme(player))
    if theme_surfaces.is_empty() or not player.is_on_floor():
        return fallback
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
            # A wide box collider can report a corner contact on one side of a
            # 0-gap seam while the player's foot center sits directly over the
            # neighbouring surface; prefer a tight center-foot ray hit when present.
            var center_collider := _foot_center_floor_collider(player, floor_dot, 4.0)
            if center_collider != null:
                return _footstep_support_key(center_collider, theme_surfaces, fallback)
        return _footstep_support_key(best_collider, theme_surfaces, fallback)
    # Godot can retain is_on_floor via floor snap without reporting a slide
    # collision. Probe directly beneath the foot center first so a 0-gap seam
    # between two abutting supports does not flicker with broadphase order,
    # then fall back to test_move for overhanging ledge edges.
    if player.floor_snap_length <= 0.0:
        return fallback
    var snap_center := _foot_center_floor_collider(player, floor_dot, player.floor_snap_length)
    if snap_center != null:
        return _footstep_support_key(snap_center, theme_surfaces, fallback)
    var snap := KinematicCollision2D.new()
    if player.test_move(player.global_transform, -player.up_direction * player.floor_snap_length, snap, player.safe_margin) \
            and snap.get_normal().dot(player.up_direction) >= floor_dot:
        return _footstep_support_key(snap.get_collider(), theme_surfaces, fallback)
    return fallback


static func _footstep_support_key(body: Object, theme_surfaces: Dictionary, fallback: String) -> String:
    if not is_instance_valid(body):
        return fallback
    var surface := String(body.get_meta("footstep_surface", ""))
    return String(theme_surfaces.get(surface, fallback))
