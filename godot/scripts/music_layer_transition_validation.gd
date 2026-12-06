extends SceneTree
## Production AudioDirector + real mixer clocks. No simulated music state machine.
const DIRECTOR = preload("res://scripts/audio_director.gd")
const PHASE = preload("res://scripts/music_layer_phase.gd")
const RETIREMENT = preload("res://scripts/audio_retirement.gd")
const LEVEL_AUDIO = preload("res://scripts/level_audio.gd")
const LEVEL_PICKUPS = preload("res://scripts/level_pickups.gd")
const LEVEL_GROUND = preload("res://scripts/level_ground.gd")
const LEVEL_BOSS = preload("res://scripts/level_boss.gd")
const LEVEL_ENCOUNTERS = preload("res://scripts/level_encounters.gd")
const WORLD_STATE = preload("res://scripts/world_state.gd")
const STREAM_SOURCE = preload("res://scripts/audio_stream_source.gd")
const SANDBOX_FALLBACK_WAV = "res://assets/audio/seals/ward_prepare.wav"
var checks := 0
var failures := 0

class MinimalBossStub extends Area2D:
    var kind := "rust_crown_guardian"
    var is_boss := true
    var engage_announced := false


class AudibleLevelHost extends "res://scripts/main_level.gd":
    func _ready() -> void:
        pass
    func _process(_delta: float) -> void:
        pass
    func _physics_process(_delta: float) -> void:
        pass
    func _should_autoplay_audio() -> bool:
        return true
    func _persist_world_change(patch: Dictionary, _region_patch: Dictionary = {}) -> Dictionary:
        var next: Dictionary = world_state.data.duplicate(true) if world_state != null else {}
        for key in patch.keys():
            next[key] = patch[key]
        return {"ok": true, "candidate": next}
    func _save_world() -> bool:
        return true
    func _refresh_hud() -> void:
        pass
    func _toast(_text: String) -> void:
        pass
    func _set_story_flag(_flag: String) -> void:
        pass
    func _open_post_boss_route() -> void:
        pass
    func _spawn_ending_gates(_announce: bool = false) -> void:
        pass
    func _announce_lore_pickup(_item_id: String) -> void:
        pass
    func _add_currency(amount: int) -> void:
        currency_count += amount
    func _add_inventory_item(_item_id: String, _amount: int = 1, _announce: bool = true) -> void:
        pass
    func _trigger_whispers(_trigger: String, _key: String) -> void:
        pass


class ProbeSfxOverrideHost extends AudibleLevelHost:
    var recorded_sfx: Array[String] = []
    func _play_sfx(audio_key: String, _volume_db: float = -7.0) -> void:
        recorded_sfx.append(audio_key)

class Encounter extends Node2D:
    var is_boss := false
    var kind := "fixture"
    var last_ai_decision := "attack"
    var resident := true
    func world_residency_active() -> bool:
        return resident
    func combat_engaged() -> bool:
        return last_ai_decision == "attack"

func check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        print("FAIL MUSIC_LAYER: " + label)

func _initialize() -> void:
    call_deferred("run")

func director(chapter: String = "ch01") -> Node:
    var audio := DIRECTOR.new()
    audio.settings_path = "user://music_layer_fixture.cfg"
    root.add_child(audio)
    audio.set_process(false)
    audio.npc_landmarks_enabled = false
    audio.chapter_short_id = chapter
    return audio

func release(audio: Node) -> void:
    RETIREMENT.retire_tree(audio)
    audio.queue_free()
    DIRECTOR._stream_cache.clear()
    await process_frame
    await process_frame
    check(await RETIREMENT.drain(self), "native streams and playback retire")
    DIRECTOR.clear_exploration_resume()

func gap(source: AudioStreamPlayer, stem: AudioStreamPlayer) -> float:
    var length := stem.stream.get_length()
    var distance := fposmod(absf(source.get_playback_position() - stem.get_playback_position()), length)
    return minf(distance, length - distance)

func arithmetic() -> void:
    check(is_equal_approx(PHASE.phase(7.0, .01, .02, 1.0, 30.0), 7.03), "next mixer boundary")
    check(is_equal_approx(PHASE.phase(29.99, .01, .02, 1.0, 30.0), .02), "loop boundary wraps")
    check(is_equal_approx(PHASE.phase(7.0, .01, .02, 2.0, 30.0), 7.06), "pitch and global speed")
    check(is_equal_approx(PHASE.phase(7.0, -.01, -.02, 1.0, 30.0), 7.0), "negative driver jitter clamps")
    check(is_equal_approx(PHASE.phase(65.0, 0, 0, 1.0, 30.0), 5.0), "shorter target wraps independently")
    for invalid in [NAN, INF, -INF]:
        check(PHASE.phase(invalid, 0, 0, 1, 30) == 0, "invalid position")
        check(PHASE.phase(7, invalid, 0, 1, 30) == 0, "invalid last mix")
        check(PHASE.phase(7, 0, invalid, 1, 30) == 0, "invalid next mix")
        check(PHASE.phase(7, 0, 0, invalid, 30) == 0, "invalid speed")
        check(PHASE.phase(7, 0, 0, 1, invalid) == 0, "invalid duration")
    check(PHASE.phase(-1, 0, 0, 1, 30) == 0, "negative source position")
    for value in [0, -1]:
        check(PHASE.phase(7, 0, 0, value, 30) == 0, "nonpositive speed")
        check(PHASE.phase(7, 0, 0, 1, value) == 0, "nonpositive duration")

func clock_guards() -> void:
    var voice := AudioStreamPlayer.new()
    var stream := DIRECTOR.load_cached(DIRECTOR.LEGACY_EXPLORE_CH01, true)
    check(PHASE.start_position(null, stream) == 0, "no source")
    # The temporary wrong-type node belongs to this fixture, not production.
    var other := Node.new()
    check(PHASE.start_position(other, stream) == 0, "non-player source")
    other.free()
    check(PHASE.start_position(voice, stream) == 0, "detached source")
    root.add_child(voice)
    check(PHASE.start_position(voice, stream) == 0, "source without stream")
    voice.stream = stream
    check(PHASE.start_position(voice, stream) == 0, "stopped source")
    voice.play(7.0)
    await create_timer(.08).timeout
    check(PHASE.start_position(voice, stream) >= 7.0, "live native source clock")
    check(PHASE.start_position(voice, null) == 0, "target unavailable")
    voice.stream_paused = true
    check(PHASE.start_position(voice, stream) == 0, "paused source")
    voice.stream_paused = false
    RETIREMENT.retire_tree(voice)
    voice.queue_free()
    check(PHASE.start_position(voice, stream) == 0, "queued source")
    await process_frame
    check(PHASE.start_position(voice, stream) == 0, "freed source")
    stream = null
    DIRECTOR._stream_cache.clear()
    check(await RETIREMENT.drain(self), "clock fixture releases playback")

func region_stems() -> void:
    for chapter in DIRECTOR.CHAPTER_SLUGS:
        var audio := director(chapter)
        audio._play_explore_track(audio._explore_track_path())
        var source: AudioStreamPlayer = audio.explore_player
        check(source.stream is AudioStreamOggVorbis, chapter + " actual exploration Ogg")
        source.seek(4.0)
        await create_timer(.08).timeout
        var phrase := source.get_playback_position()
        var source_id := source.get_instance_id()
        audio.enter_combat()
        await create_timer(.9).timeout
        check(source.stream_paused, chapter + " encounter pauses independent exploration mix")
        check(source.get_instance_id() == source_id, chapter + " exploration player retained")
        check(source.get_playback_position() >= phrase, chapter + " exploration never rewinds")
        audio._play_explore_track(audio._explore_track_path())
        check(source.stream_paused, chapter + " room reapply preserves combat ownership")
        if chapter == "ch06":
            check(audio.combat_player == null, "silent city creates no ordinary combat music")
        else:
            var stem: AudioStreamPlayer = audio.combat_player
            check(stem != null and stem.playing, chapter + " independent encounter cue plays")
            check(stem.stream == DIRECTOR.load_cached(audio._combat_layer_path(), true), chapter + " native cue selected")
            check(stem.bus == &"MusicCombat", chapter + " original combat bus")
            var playback := stem.get_stream_playback()
            audio.exit_combat()
            await create_timer(.18).timeout
            var exit_phrase := stem.get_playback_position()
            var faded_db := stem.volume_db
            check(faded_db < DIRECTOR.COMBAT_LAYER_DB - 0.5, chapter + " combat fade attenuates smoothly before reengage")
            audio.enter_combat()
            check(stem.get_stream_playback() == playback, chapter + " reengage keeps native playback")
            check(stem.get_playback_position() >= exit_phrase, chapter + " reengage cancels fade without seeking")
            check(stem.volume_db < DIRECTOR.COMBAT_LAYER_DB - 0.5 and audio.combat_tween != null and audio.combat_tween.is_valid(), chapter + " reengage ramps volume smoothly instead of snapping")
            await create_timer(.42).timeout
            check(absf(stem.volume_db - DIRECTOR.COMBAT_LAYER_DB) < 0.25, chapter + " reengage completes ramp to combat target")
            playback = null
        audio.exit_combat()
        check(not source.stream_paused, chapter + " calm resumes saved exploration phrase")
        source = null
        await release(audio)

func calm_and_shrine() -> void:
    var audio := director()
    audio._play_explore_track(audio._explore_track_path())
    audio.enter_combat()
    audio.start_lullaby()
    check(not audio.lullaby_active, "shrine waits while encounter active")
    for poll in range(15):
        audio._tick_combat_layer(.25, [])
    check(audio.combat_active, "3.75 seconds retains combat")
    check(audio.combat_player.playing, "stem stays live through calm window")
    audio._tick_combat_layer(.25, [])
    check(not audio.combat_active, "full four-second calm exits combat")
    audio.start_lullaby()
    check(audio.lullaby_active and audio.lullaby_player.playing, "shrine can enter after calm")
    await create_timer(.4).timeout
    check(not audio.combat_player.playing, "shrine retires fading combat promptly")
    await create_timer(.5).timeout
    check(audio.explore_player.stream_paused, "lullaby pauses exploration at phrase")
    audio.enter_combat()
    check(not audio.lullaby_active, "fresh threat removes shrine state")
    await create_timer(.9).timeout
    check(audio.explore_player.stream_paused, "fresh threat replaces shrine with independent combat music")
    check(audio.combat_player.playing, "fresh threat starts combat")
    for poll in range(12):
        audio.start_lullaby()
    check(not audio.lullaby_active, "shrine polling cannot pump music during combat")
    audio.exit_combat()
    audio.start_lullaby()
    check(audio.lullaby_active, "next calm shrine remains available")
    await release(audio)

func bosses() -> void:
    var bosses: Array = ["rust_crown_guardian"] + DIRECTOR.BOSS_CHAPTER_SLUG.keys() + [DIRECTOR.FINAL_BOSS_ID]
    for boss_id in bosses:
        var audio := director()
        audio._play_explore_track(audio._explore_track_path())
        audio.enter_combat()
        audio.start_boss_music(boss_id)
        check(audio.boss_active, boss_id + " boss state active")
        check(not audio.combat_active, boss_id + " ordinary encounter flag cleared")
        check(audio.boss_player.playing, boss_id + " delivered boss theme plays")
        var boss_playback: AudioStreamPlayback = audio.boss_player.get_stream_playback()
        audio.start_boss_music(boss_id)
        check(audio.boss_player.get_stream_playback() == boss_playback, boss_id + " repeated trigger keeps phrase")
        audio.enter_combat()
        check(not audio.combat_active, boss_id + " ordinary enemy cannot reserve dormant layer")
        audio.start_lullaby()
        check(not audio.lullaby_active, boss_id + " shrine cannot replace boss theme")
        await create_timer(.4).timeout
        check(not audio.combat_player.playing, boss_id + " original short combat fade finishes")
        if boss_id == DIRECTOR.FINAL_BOSS_ID:
            audio.process_mode = Node.PROCESS_MODE_ALWAYS
            paused = true
            await create_timer(.08).timeout
            check(audio.boss_player.stream == DIRECTOR.load_cached(DIRECTOR.CROWN_ENTRANCE, true), "paused SceneTree freezes crown entrance timer even when director runs ALWAYS")
            paused = false
            audio.process_mode = Node.PROCESS_MODE_INHERIT
            for movement in [2, 3]:
                audio.set_boss_phase(movement)
                check(audio.boss_player.stream == DIRECTOR.load_cached(DIRECTOR.FINAL_BOSS_MOVEMENTS[movement - 1], true), "final boss movement %d" % movement)
                check(audio.boss_player.volume_db < DIRECTOR.BOSS_DB - 1.0 and audio.boss_tween != null and audio.boss_tween.is_valid(), "final boss movement %d crossfades in without hard cut" % movement)
                var position: float = audio.boss_player.get_playback_position()
                audio.set_boss_phase(movement)
                check(audio.boss_player.get_playback_position() >= position, "same movement does not restart")
            await create_timer(.52).timeout
            check(absf(audio.boss_player.volume_db - DIRECTOR.BOSS_DB) < 0.25, "final boss crossfade finishes at full boss level")
            check(audio.get_node_or_null("MusicBossFadeOut") == null, "outgoing crossfade voice retires after fade")
            # Restarting a trial from phase 3 must reset cleanly back to phase 1 entrance.
            audio.start_boss_music(DIRECTOR.FINAL_BOSS_ID)
            check(audio.boss_phase == 1 and audio.boss_player.stream == DIRECTOR.load_cached(DIRECTOR.CROWN_ENTRANCE, true), "boss trial restart resets phase 3 back to phase 1 entrance")
            audio.set_boss_phase(2)
            audio.on_player_death()
            check(not audio.boss_active and audio.boss_phase == 0, "player death resets active boss music state")
            audio.process_mode = Node.PROCESS_MODE_ALWAYS
            paused = true
            await create_timer(.08).timeout
            var master_index := AudioServer.get_bus_index("Master")
            check(audio._find_bus_effect(master_index, "AudioEffectLowPassFilter") != -1 and audio.death_tween != null and audio.death_tween.is_valid(), "death lowpass timer stops during pause")
            paused = false
            audio.process_mode = Node.PROCESS_MODE_INHERIT
            audio._clear_death_lowpass()
            if audio.death_tween != null and audio.death_tween.is_valid():
                audio.death_tween.kill()
        audio.stop_boss_music()
        audio.enter_combat()
        check(audio.combat_active and audio.combat_player.playing, boss_id + " next ordinary encounter recovers")
        check(not audio.explore_player.stream_paused, boss_id + " exploration resumed")
        boss_playback = null
        await release(audio)

func muted_mode() -> void:
    var audio := director()
    audio.autoplay_enabled = false
    audio.enter_combat()
    check(audio.combat_active and audio.combat_player == null, "non-playing mode tracks encounter without creating voice")
    audio.exit_combat()
    audio.start_lullaby()
    check(audio.lullaby_active and audio.lullaby_player == null, "non-playing mode shrine has no voice")
    audio.enter_combat()
    check(not audio.lullaby_active, "non-playing threat still clears shrine ownership")
    check(audio.combat_player == null, "no playback accidentally enabled")
    audio.start_boss_music("rust_crown_guardian")
    check(not audio.combat_active, "non-playing boss also releases ordinary encounter state")
    audio.enter_combat()
    check(not audio.combat_active, "non-playing boss rejects ordinary encounter reservation")
    audio.stop_boss_music()
    audio.enter_combat()
    check(audio.combat_active and audio.combat_player == null, "non-playing boss exit permits next encounter without voice")
    await release(audio)

func runtime_polling() -> void:
    var audio := director()
    var player := Node2D.new()
    var enemy := Encounter.new()
    root.add_child(player)
    root.add_child(enemy)
    audio.bind_runtime(player, func(): return [enemy])
    audio._play_explore_track(audio._explore_track_path())
    audio.enter_combat()
    audio.engage_shrine(Vector2.ZERO)
    check(audio.shrine_engaged and not audio.lullaby_active, "actual shrine request remains pending during threat")
    for poll in range(20):
        audio._process(.25)
    check(audio.combat_active, "runtime enemy source refreshes encounter")
    check(audio.combat_calm_time == 0, "engaged enemy resets calm timer")
    check(not audio.lullaby_active, "shrine-before-enemy polling cannot replace combat")
    enemy.resident = false
    for poll in range(16):
        audio._process(.25)
    check(not audio.combat_active, "nonresident enemies do not extend encounter")
    audio._process(.25)
    check(audio.lullaby_active, "pending shrine enters on next calm frame")
    player.position = Vector2(151, 0)
    audio._process(.25)
    check(not audio.shrine_engaged and not audio.lullaby_active, "walking outside radius releases pending shrine")
    enemy.resident = true
    audio.enter_combat()
    audio.start_boss_music("rust_crown_guardian")
    for poll in range(20):
        audio._process(.25)
    check(not audio.combat_active, "runtime ordinary enemy cannot reserve layer during boss")
    check(audio.combat_calm_time == 0, "boss poll never accumulates stale calm time")
    audio.stop_boss_music()
    # Resume through the same public encounter method used by polling, without
    # playing an unrelated spatial alert whose art is outside this music fixture.
    audio.enter_combat()
    audio._process(.25)
    check(audio.combat_active and audio.combat_player.playing, "runtime recovers after boss even with nearby old enemy")
    enemy.last_ai_decision = "return"
    for poll in range(16):
        audio._process(.25)
    check(not audio.combat_active, "returning enemy permits normal calm exit")
    player.queue_free()
    enemy.queue_free()
    await release(audio)

func preferences_and_ownership() -> void:
    var first := director()
    first.set_user_volume("music", 35.0)
    var bus := AudioServer.get_bus_index("BGM")
    var saved_db := AudioServer.get_bus_volume_db(bus)
    var saved_preferences: Dictionary = first.user_volumes.duplicate()
    var saved_file := FileAccess.get_file_as_string(first.settings_path)
    first._play_explore_track(first._explore_track_path())
    first.explore_player.seek(8.0)
    await create_timer(.08).timeout
    first.enter_combat()
    first.exit_combat()
    first.start_lullaby()
    first.stop_lullaby()
    first.start_boss_music("rust_crown_guardian")
    first.stop_boss_music()
    first.enter_combat()
    check(is_equal_approx(AudioServer.get_bus_volume_db(bus), saved_db), "transition envelopes retain user music gain")
    check(first.user_volumes == saved_preferences, "transitions retain all four saved sliders")
    check(FileAccess.get_file_as_string(first.settings_path) == saved_file, "music transitions never rewrite preferences")
    var second := director()
    second._play_explore_track(second._explore_track_path())
    var transferred: float = second.explore_player.get_playback_position()
    check(transferred >= 7.9, "replacement director inherits phrase during active fades")
    second.enter_combat()
    await create_timer(.9).timeout
    check(second.explore_player.stream_paused and second.combat_player.playing, "replacement encounter owns music without layering inherited phrase")
    RETIREMENT.retire_tree(first)
    first.queue_free()
    await process_frame
    check(DIRECTOR.instance == second, "old director teardown keeps current owner")
    check((second.explore_player.playing or second.explore_player.stream_paused) and second.combat_player.playing, "old teardown preserves paused exploration and live encounter cue")
    check(is_equal_approx(AudioServer.get_bus_volume_db(bus), saved_db), "old teardown leaves shared music gain intact")
    second.set_user_volume("music", 0.0)
    second.exit_combat()
    second.start_lullaby()
    second.start_boss_music("rust_crown_guardian")
    check(AudioServer.is_bus_mute(bus), "mute survives all music-state transitions")
    second.set_user_volume("music", 35.0)
    check(not AudioServer.is_bus_mute(bus), "saved positive gain restores actual bus")
    check(is_equal_approx(AudioServer.get_bus_volume_db(bus), saved_db), "restoring gain applies once")
    await release(second)
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://music_layer_fixture.cfg"))

func _make_audible_host(chapter_id: String = "demo_ch01_moss_bell_court") -> AudibleLevelHost:
    var host := AudibleLevelHost.new()
    host.config = {
        "id": chapter_id,
        "boss": {"kind": "rust_crown_guardian", "position": [680, 500], "hp": 20, "damage": 1},
        "boss_checkpoint": [320, 500],
        "platforms": [{"id": "boss_floor", "rect": [0, 540, 1280, 40], "material": "moss_stone"}],
        "ai_profiles": {"rust_crown_guardian": {"aggro_range": 460, "attacks": []}},
    }
    host.region_root = Node2D.new()
    host.region_root.name = "Region"
    host.add_child(host.region_root)
    root.add_child(host)
    host._begin_audio()
    return host


func _release_host(host: Node) -> void:
    if is_instance_valid(host):
        host._release_region_audio()
        host.queue_free()
    await process_frame
    await process_frame
    DIRECTOR._stream_cache.clear()
    DIRECTOR._npc_voice_cache.clear()
    check(await RETIREMENT.drain(self), "audible level fixture releases all audio streams and playbacks")
    DIRECTOR.clear_exploration_resume()


func _find_sfx_players(parent: Node, name_prefix: String) -> Array[AudioStreamPlayer]:
    var found: Array[AudioStreamPlayer] = []
    for child in parent.get_children():
        if child is AudioStreamPlayer and String(child.name).begins_with(name_prefix) and not child.is_queued_for_deletion():
            found.append(child as AudioStreamPlayer)
    return found


func coin_pickup_cascade_and_cue_cache() -> void:
    var host := _make_audible_host()
    var full_sfx := STREAM_SOURCE.exists("res://assets/audio/sfx/pickup.ogg")
    # 1. Default cache loading for cues + explicit pitch_scale on LEVEL_AUDIO.play_sfx / play_sfx_random.
    DIRECTOR._voice_last_ms.erase("shrine_rest_ch01")
    var cue_path := "res://assets/audio/sfx/first_rest_seat.tres" if ResourceLoader.exists("res://assets/audio/sfx/first_rest_seat.tres", "AudioStream") else SANDBOX_FALLBACK_WAV
    LEVEL_AUDIO.play_sfx(host, "shrine_rest_ch01", -13.0, cue_path, 1.15)
    await process_frame
    var cue_players := _find_sfx_players(host.region_root, "Sfx_shrine_rest_ch01")
    check(cue_players.size() == 1 and cue_players[0].stream != null and is_equal_approx(cue_players[0].pitch_scale, 1.15),
        "level_audio cue_path loads via default cache mode and honours pitch_scale")
    RETIREMENT.retire_tree(host.region_root)
    await process_frame

    # 2. Pure semitone cascade math: 0..6 semitones within 1.2s, capped at +6, resets after >1.2s.
    var expected_chains := [0, 1, 2, 3, 4, 5, 6, 6, 0]
    var timestamps := [1000, 1200, 1500, 1900, 2300, 2800, 3400, 4100, 5301]
    var cascade_ok := true
    for i in timestamps.size():
        var pitch := LEVEL_PICKUPS.advance_coin_pickup_pitch(host, timestamps[i])
        var expected := pow(2.0, float(expected_chains[i]) / 12.0)
        if int(host.get_meta("coin_pickup_chain", -1)) != expected_chains[i] or not is_equal_approx(pitch, expected):
            cascade_ok = false
    check(cascade_ok, "coin pickup cascade ascends by semitone within 1.2s, caps at +6, and resets after timeout")

    # 2b. Sub-40ms throttle window does not silently advance semitone chain.
    host.remove_meta("coin_pickup_chain")
    host.remove_meta("coin_pickup_last_ms")
    var p0 := LEVEL_PICKUPS.advance_coin_pickup_pitch(host, 2000)
    var p_throttled := LEVEL_PICKUPS.advance_coin_pickup_pitch(host, 2018)
    var chain_throttled := int(host.get_meta("coin_pickup_chain", -1))
    var p_after_window := LEVEL_PICKUPS.advance_coin_pickup_pitch(host, 2055)
    check(is_equal_approx(p0, 1.0) and is_equal_approx(p_throttled, 1.0) and chain_throttled == 0
        and int(host.get_meta("coin_pickup_chain", -1)) == 1 and is_equal_approx(p_after_window, pow(2.0, 1.0 / 12.0)),
        "sub-40ms coin burst holds chain until next unthrottled pickup")

    # 3. Real pickup path uses level metadata (no main_level member) and applies ascending pitch_scale to coin SFX.
    host.remove_meta("coin_pickup_chain")
    host.remove_meta("coin_pickup_last_ms")
    host.world_loading = false
    host.world_mode = false
    var dummy_player := CharacterBody2D.new()
    host.add_child(dummy_player)
    host.player = dummy_player
    var coin_pitches: Array[float] = []
    for idx in 3:
        DIRECTOR._voice_last_ms.erase("pickup")
        DIRECTOR._voice_last_ms.erase("pickup_coins_1")
        DIRECTOR._voice_last_ms.erase("pickup_coins_2")
        var coin := Area2D.new()
        coin.set_meta("kind", "currency")
        coin.set_meta("amount", 1)
        host.region_root.add_child(coin)
        LEVEL_PICKUPS.on_collectible_body_entered_legacy(host, dummy_player, coin)
        await process_frame
        var pickup_nodes := _find_sfx_players(host.region_root, "Sfx_pickup")
        var coin_layer_pitch := -1.0
        for pnode in pickup_nodes:
            if String(pnode.name).begins_with("Sfx_pickup_coins"):
                coin_layer_pitch = pnode.pitch_scale
        coin_pitches.append(coin_layer_pitch)
        RETIREMENT.retire_tree(host.region_root)
        await process_frame
    check(int(host.get_meta("coin_pickup_chain", -1)) == 2, "three consecutive coin pickups advance level metadata chain to 2")
    if full_sfx:
        check(coin_pitches.size() == 3 and is_equal_approx(coin_pitches[0], 1.0)
            and is_equal_approx(coin_pitches[1], pow(2.0, 1.0 / 12.0))
            and is_equal_approx(coin_pitches[2], pow(2.0, 2.0 / 12.0)),
            "consecutive coin pickups play ascending semitone clink cascade (%s)" % [str(coin_pitches)])

    # 4. Same-frame / <40ms voice-throttled coin pickup does not advance semitone chain when rejected.
    host.remove_meta("coin_pickup_chain")
    host.remove_meta("coin_pickup_last_ms")
    DIRECTOR._voice_last_ms.erase("pickup")
    DIRECTOR._voice_last_ms.erase("pickup_coins_1")
    DIRECTOR._voice_last_ms.erase("pickup_coins_2")
    for burst_idx in 2:
        var burst_coin := Area2D.new()
        burst_coin.set_meta("kind", "currency")
        burst_coin.set_meta("amount", 1)
        host.region_root.add_child(burst_coin)
        LEVEL_PICKUPS.on_collectible_body_entered_legacy(host, dummy_player, burst_coin)
    await process_frame
    check(int(host.get_meta("coin_pickup_chain", -1)) == 0,
        "back-to-back <40ms throttled coin pickup keeps chain at 0 instead of silently advancing")
    RETIREMENT.retire_tree(host.region_root)
    await process_frame

    # 5. Subclass overriding level._play_sfx remains compatible on currency pickup.
    DIRECTOR._voice_last_ms.erase("pickup")
    DIRECTOR._voice_last_ms.erase("pickup_coins_1")
    DIRECTOR._voice_last_ms.erase("pickup_coins_2")
    var probe_host := ProbeSfxOverrideHost.new()
    probe_host.world_loading = false
    probe_host.world_mode = false
    probe_host.region_root = Node2D.new()
    probe_host.add_child(probe_host.region_root)
    root.add_child(probe_host)
    var probe_player := CharacterBody2D.new()
    probe_host.add_child(probe_player)
    probe_host.player = probe_player
    var probe_coin := Area2D.new()
    probe_coin.set_meta("kind", "currency")
    probe_coin.set_meta("amount", 1)
    probe_host.region_root.add_child(probe_coin)
    LEVEL_PICKUPS.on_collectible_body_entered_legacy(probe_host, probe_player, probe_coin)
    check(probe_host.recorded_sfx.has("pickup") and (probe_host.recorded_sfx.has("pickup_coins_1") or probe_host.recorded_sfx.has("pickup_coins_2")),
        "currency pickup preserves level._play_sfx subclass override compatibility")
    probe_host.queue_free()
    await process_frame
    await _release_host(host)


func death_cache_recovery_ritual() -> void:
    var host := _make_audible_host()
    var full_sfx := STREAM_SOURCE.exists("res://assets/audio/sfx/generated/ui_pickup_key_item.ogg")
    host.world_mode = true
    host.world_loading = false
    host.world_save_blocked = false
    host.world_state = WORLD_STATE.new()
    var player_node: CharacterBody2D = (load("res://scenes/Player.tscn") as PackedScene).instantiate()
    player_node.set_physics_process(false)
    player_node.set_process(false)
    host.add_child(player_node)
    host.player = player_node
    player_node.feel = null
    player_node.hp = player_node.max_hp
    player_node.position = Vector2(240, 480)
    player_node.set_meta("accessibility", {"flash_enabled": true})
    host.currency_count = 50
    host.world_state.data = {
        "currency": 50,
        "death_cache": {"region_id": "demo_ch01_moss_bell_court", "position": [240.0, 480.0], "currency": 40},
    }
    host._spawn_death_cache()
    var knot := host.death_cache_area
    DIRECTOR._voice_last_ms.erase("ui_pickup_key_item")
    DIRECTOR._voice_last_ms.erase("pickup_coins_2")
    LEVEL_GROUND.recover_death_cache(host, knot)
    await process_frame
    var key_sfx := _find_sfx_players(host.region_root, "Sfx_ui_pickup_key_item")
    var coin_sfx := _find_sfx_players(host.region_root, "Sfx_pickup_coins_2")
    var halo := host.region_root.get_node_or_null("DeathCacheRecoveryHalo") as Node2D
    var ring := host.get_node_or_null("PickupEffectRing")
    check(host.currency_count == 90 and host.death_cache_area == null, "death cache recovery restores currency and clears knot")
    if full_sfx:
        check(key_sfx.size() == 1 and is_equal_approx(key_sfx[0].volume_db, -7.5) and String(key_sfx[0].bus) == "UI",
            "death cache recovery plays ui_pickup_key_item resonance layer at -7.5 dB")
        check(coin_sfx.size() == 1 and is_equal_approx(coin_sfx[0].volume_db, -9.0) and is_equal_approx(coin_sfx[0].pitch_scale, 1.12),
            "death cache recovery plays pitched pickup_coins_2 layer at -9.0 dB, pitch 1.12")
    check(ring != null and halo != null and not bool(halo.get_meta("reduced_flash", true)),
        "death cache recovery spawns pickup burst and crimson-gold gathering halo")
    var halo_ref: WeakRef = weakref(halo)
    await create_timer(0.48).timeout
    await process_frame
    check(halo_ref.get_ref() == null, "death cache recovery halo self-destructs after 0.42s")
    # Reduced-flash accessibility mode is respected on halo spawn.
    player_node.set_meta("accessibility", {"flash_enabled": false})
    var calm_halo := LEVEL_GROUND.spawn_death_cache_recovery_halo(host, Vector2(240, 480))
    check(calm_halo != null and bool(calm_halo.get_meta("reduced_flash", false)),
        "death cache recovery halo respects flash_enabled=false accessibility setting")
    if is_instance_valid(calm_halo):
        calm_halo.queue_free()
    await _release_host(host)


func boss_mix_entrance_roar_and_defeat_breath() -> void:
    var host := _make_audible_host()
    var full_sfx := STREAM_SOURCE.exists("res://assets/audio/sfx/generated/boss_ch01_roar.ogg")
    var player_node: CharacterBody2D = (load("res://scenes/Player.tscn") as PackedScene).instantiate()
    player_node.set_physics_process(false)
    player_node.set_process(false)
    host.add_child(player_node)
    host.player = player_node
    player_node.feel = null
    player_node.global_position = Vector2(360, 500)
    host._start_audio_explore()
    await create_timer(0.08).timeout
    var bgm_bus := AudioServer.get_bus_index("BGM")
    var bgm_db_before := AudioServer.get_bus_volume_db(bgm_bus)
    if FileAccess.file_exists(String(host.SPRITES.get("rust_crown_guardian", ""))):
        LEVEL_BOSS.spawn_boss(host)
        if is_instance_valid(host.boss_actor):
            host.boss_actor.set_physics_process(false)
    else:
        var stub := MinimalBossStub.new()
        stub.position = Vector2(680, 500)
        host.region_root.add_child(stub)
        host.boss_actor = stub
        host.boss_spawned = true
        host.audio_director.start_boss_music("rust_crown_guardian")
    check(is_instance_valid(host.boss_actor) and not bool(host.boss_actor.get("engage_announced")),
        "boss actor waits for gate slam before marking engage_announced")
    # Arena gate lock synchronizes chapter boss roar and marks engage_announced to avoid AI double-roar.
    DIRECTOR._voice_last_ms.erase("boss_ch01_roar")
    DIRECTOR._voice_last_ms.erase("lever")
    DIRECTOR._voice_last_ms.erase("lever_latch")
    LEVEL_BOSS.set_boss_arena_locked(host, true)
    await create_timer(0.08).timeout
    check(host.audio_director.boss_active and is_instance_valid(host.audio_director.boss_player) and host.audio_director.boss_player.playing,
        "boss spawn starts boss music via AudioDirector dual-track transition")
    check(host.audio_director.duck_layers.is_empty() and host.bgm_duck_tween == null and is_equal_approx(AudioServer.get_bus_volume_db(bgm_bus), bgm_db_before),
        "boss entrance does not self-duck BGM parent bus for 1.5s")
    var roar_players := _find_sfx_players(host.region_root, "Sfx_boss_ch01_roar")
    if full_sfx:
        check(roar_players.size() == 1 and String(roar_players[0].bus) == "SFXEnemy" and is_equal_approx(roar_players[0].volume_db, -4.0),
            "boss arena gate slam triggers synchronized chapter boss_ch01_roar on SFXEnemy bus")
    check(bool(host.boss_actor.get("engage_announced")), "boss arena gate slam marks boss.engage_announced = true")
    check(LEVEL_BOSS._play_boss_gate_roar(host).is_empty(), "subsequent roar trigger is suppressed once engage_announced is true")
    if roar_players.size() == 1:
        RETIREMENT.retire_tree(roar_players[0])
        roar_players[0].queue_free()
        await process_frame

    # P0 voice priority: Boss gate roar preempts saturated P1 voice pool instead of dropping.
    var filler_tickets: Array[int] = []
    for slot_idx in DIRECTOR.MAX_GLOBAL_VOICES:
        var filler_key := "p1_filler_%d" % slot_idx
        DIRECTOR._voice_last_ms.erase(filler_key)
        var t := DIRECTOR.reserve_voice(filler_key, 1)
        if t != 0:
            filler_tickets.append(t)
    DIRECTOR._voice_last_ms.erase("p1_rejected_probe")
    check(not LEVEL_AUDIO.play_sfx(host, "p1_rejected_probe", -6.0, SANDBOX_FALLBACK_WAV, 1.0, 1),
        "P1 LEVEL_AUDIO.play_sfx is rejected when all 24 global voices are P1-saturated")
    if full_sfx:
        host.boss_actor.set("engage_announced", false)
        DIRECTOR._voice_last_ms.erase("boss_ch01_roar")
        LEVEL_BOSS._play_boss_gate_roar(host)
        await process_frame
        var saturated_roar := _find_sfx_players(host.region_root, "Sfx_boss_ch01_roar")
        check(saturated_roar.size() == 1, "boss gate roar (P0) preempts P1-saturated voice pool and never drops")
        for node in saturated_roar:
            RETIREMENT.retire_tree(node)
            node.queue_free()
    else:
        DIRECTOR._voice_last_ms.erase("p0_roar_probe")
        check(LEVEL_AUDIO.play_sfx(host, "p0_roar_probe", -4.0, SANDBOX_FALLBACK_WAV, 1.0, 0),
            "P0 LEVEL_AUDIO.play_sfx preempts P1-saturated voice pool in isolated sandbox")
        await process_frame
        for node in _find_sfx_players(host.region_root, "Sfx_p0_roar_probe"):
            RETIREMENT.retire_tree(node)
            node.queue_free()
    for t in filler_tickets:
        DIRECTOR.release_ticket(t)
    await process_frame

    # Boss defeat in campaign/world mode holds 1.8s silence breath before smoothly resuming exploration music,
    # and <0.6s fast-kill cleanly aligns explore_player volume to EXPLORE_DB without flipping autoplay_enabled.
    host.boss_trial_mode = false
    host.audio_director.start_boss_music("rust_crown_guardian")
    await create_timer(0.12).timeout
    LEVEL_ENCOUNTERS.stop_boss_music_on_defeat(host)
    check(host.audio_director.autoplay_enabled and not host.audio_director.boss_active
        and host.audio_director.explore_player.stream_paused
        and is_equal_approx(host.audio_director.explore_player.volume_db, DIRECTOR.EXPLORE_DB),
        "boss defeat (<0.6s fast kill) stops boss state, aligns EXPLORE_DB, and holds explore paused for 1.8s breath")
    await create_timer(0.95).timeout
    check(not host.audio_director.boss_player.playing and host.audio_director.explore_player.stream_paused,
        "after 0.95s boss track finished fading while explore stays paused inside 1.8s breath window")
    # Pausing SceneTree must freeze the breath timer (TWEEN_PAUSE_STOP).
    paused = true
    await create_timer(0.12).timeout
    check(host.audio_director.explore_player.stream_paused, "paused SceneTree freezes boss defeat breath timer")
    paused = false
    await create_timer(1.05).timeout
    check(not host.audio_director.explore_player.stream_paused and host.audio_director.explore_player.playing,
        "after 1.8s breath hold exploration music resumes smoothly")

    # Regression 1: Player dying to lingering projectile and respawning inside 1.8s breath window in world_mode
    # must immediately unpause and resume exploration BGM instead of permanently muting the region.
    host.world_mode = true
    host.demo_complete = true
    host.boss_trial_mode = false
    host.audio_director.start_boss_music("rust_crown_guardian")
    await create_timer(0.10).timeout
    LEVEL_ENCOUNTERS.stop_boss_music_on_defeat(host)
    check(host.audio_director.explore_player.stream_paused, "breath hold pauses explore before lingering-hazard death")
    await create_timer(0.25).timeout
    host.audio_director.on_player_death()
    LEVEL_ENCOUNTERS.reset_encounters_after_player_death(host)
    check(not host.audio_director.explore_player.stream_paused and host.audio_director.explore_player.playing,
        "player death & respawn inside 1.8s post-boss breath window immediately restores exploration BGM")
    host.audio_director._clear_death_lowpass()
    if host.audio_director.death_tween != null and host.audio_director.death_tween.is_valid():
        host.audio_director.death_tween.kill()
    host.audio_director._clear_duck_layers()
    host.demo_complete = false
    host.world_mode = false

    # Regression 2: Changing music/room state inside 1.8s breath window cancels pending breath tween via
    # kill_explore_tween so the expired 1.8s deadline never slams full-volume explore back down to -30 dB.
    host.audio_director.start_boss_music("rust_crown_guardian")
    await create_timer(0.10).timeout
    LEVEL_ENCOUNTERS.stop_boss_music_on_defeat(host)
    await create_timer(0.15).timeout
    host.audio_director.on_room_changed("transit")
    await create_timer(0.10).timeout
    host.audio_director.on_room_changed("hub")
    check(not host.audio_director.explore_player.stream_paused, "leaving transit room inside breath window resumes explore")
    await create_timer(1.15).timeout
    check(absf(host.audio_director.explore_player.volume_db - DIRECTOR.EXPLORE_DB) < 0.25,
        "explore music reaches full EXPLORE_DB (-18 dB) after leaving transit room")
    await create_timer(0.55).timeout
    check(absf(host.audio_director.explore_player.volume_db - DIRECTOR.EXPLORE_DB) < 0.25,
        "crossing 1.8s post-boss breath deadline never pumps/drops already-resumed explore music")

    # Boss defeat in boss_trial_mode skips the 1.8s breath hold so boss rush keeps its 0.8s cadence.
    host.boss_trial_mode = true
    host.audio_director.start_boss_music("rust_crown_guardian")
    await create_timer(0.1).timeout
    LEVEL_ENCOUNTERS.stop_boss_music_on_defeat(host)
    check(not host.audio_director.explore_player.stream_paused,
        "boss_trial_mode skips 1.8s defeat breath hold to preserve boss_rush cadence")

    # Cancelling/freeing host mid-breath causes zero dangling callbacks or audio leaks.
    host.boss_trial_mode = false
    host.audio_director.start_boss_music("rust_crown_guardian")
    await create_timer(0.08).timeout
    LEVEL_ENCOUNTERS.stop_boss_music_on_defeat(host)
    check(host.audio_director.explore_player.stream_paused and host.audio_director.explore_tween != null and host.audio_director.explore_tween.is_valid(),
        "native explore_tween registers 1.8s breath delay before teardown test")
    await _release_host(host)


func low_hp_heartbeat_smooth_fade() -> void:
    var host := _make_audible_host()
    if not STREAM_SOURCE.exists(String(host.AUDIO.get("low_hp_heartbeat", ""))):
        # Isolated music-contract sandbox copies bgm/seals without sfx/generated.
        var fallback_stream := DIRECTOR.load_cached(SANDBOX_FALLBACK_WAV, true)
        if fallback_stream != null:
            host.low_hp_heartbeat_player = AudioStreamPlayer.new()
            host.low_hp_heartbeat_player.name = "LowHpHeartbeat"
            host.low_hp_heartbeat_player.bus = LEVEL_AUDIO.first_existing_bus(host, ["SFXDry", "SFX", "Master"])
            host.low_hp_heartbeat_player.stream = fallback_stream
            host.low_hp_heartbeat_player.volume_db = LEVEL_AUDIO.LOW_HP_HEARTBEAT_DB
            host.region_root.add_child(host.low_hp_heartbeat_player)
    host._set_low_hp_audio(true)
    var hb: AudioStreamPlayer = host.low_hp_heartbeat_player
    check(is_instance_valid(hb) and hb.playing and is_equal_approx(hb.volume_db, LEVEL_AUDIO.LOW_HP_HEARTBEAT_DB),
        "low HP starts LowHpHeartbeat at -10 dB")
    host._set_low_hp_audio(false)
    check(hb.playing and host.has_meta(LEVEL_AUDIO.LOW_HP_HEARTBEAT_TWEEN_META),
        "leaving low HP fades LowHpHeartbeat over 0.25s instead of hard-stopping on frame 0")
    await create_timer(0.10).timeout
    check(hb.playing and hb.volume_db < LEVEL_AUDIO.LOW_HP_HEARTBEAT_DB - 3.0,
        "LowHpHeartbeat attenuates smoothly mid-fade (%.1f dB)" % hb.volume_db)
    # Re-entering low HP mid-fade kills fade tween and restores full volume immediately.
    host._set_low_hp_audio(true)
    check(hb.playing and is_equal_approx(hb.volume_db, LEVEL_AUDIO.LOW_HP_HEARTBEAT_DB)
        and not host.has_meta(LEVEL_AUDIO.LOW_HP_HEARTBEAT_TWEEN_META),
        "re-entering low HP kills fade tween and restores heartbeat immediately")
    # Leaving low HP completely finishes the 0.25s fade and stops playback.
    host._set_low_hp_audio(false)
    await create_timer(0.32).timeout
    check(not hb.playing and is_equal_approx(hb.volume_db, LEVEL_AUDIO.LOW_HP_HEARTBEAT_DB),
        "LowHpHeartbeat stops cleanly after 0.25s fade-out and resets base volume")
    # Calling _release_region_audio mid-fade explicitly kills the 0.25s heartbeat tween.
    host._set_low_hp_audio(true)
    host._set_low_hp_audio(false)
    var mid_fade_ref: Variant = host.get_meta(LEVEL_AUDIO.LOW_HP_HEARTBEAT_TWEEN_META, null)
    var mid_fade_tween: Tween = mid_fade_ref.get_ref() as Tween if mid_fade_ref is WeakRef else null
    check(mid_fade_tween != null and mid_fade_tween.is_valid(), "heartbeat fade tween active before region release")
    host._release_region_audio()
    check(not host.has_meta(LEVEL_AUDIO.LOW_HP_HEARTBEAT_TWEEN_META) and (mid_fade_tween == null or not mid_fade_tween.is_valid()),
        "release_region_audio explicitly kills in-flight LowHpHeartbeat fade tween")
    await _release_host(host)


func existing_audio_contracts() -> void:
    await preload("res://scripts/audio_user_volume_validation.gd").new().run(self, check)
    await preload("res://scripts/audio_voice_budget_validation.gd").new().run(self, check)
    await preload("res://scripts/audio_bus_topology_validation.gd").new().run(self, check)

func run() -> void:
    var layout := AudioServer.generate_bus_layout()
    DIRECTOR.clear_exploration_resume()
    arithmetic()
    await clock_guards()
    await region_stems()
    await calm_and_shrine()
    await bosses()
    await muted_mode()
    await runtime_polling()
    await preferences_and_ownership()
    await coin_pickup_cascade_and_cue_cache()
    await death_cache_recovery_ritual()
    await boss_mix_entrance_roar_and_defeat_breath()
    await low_hp_heartbeat_smooth_fade()
    await existing_audio_contracts()
    AudioServer.set_bus_layout(layout)
    print("MUSIC_LAYER_TRANSITIONS checks=%d failures=%d" % [checks, failures])
    quit(0 if failures == 0 else 1)
