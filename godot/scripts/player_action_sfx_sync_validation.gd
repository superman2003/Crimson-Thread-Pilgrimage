extends SceneTree
## S02 action sync: each player action sound starts on the frame its action
## happens (strike, second jump, block, heal settle, heal break, phase entry)
## and the heal channel loop lasts exactly the channel, on a real
## floor with the production Player and real InputMap actions.
class ProbePlayer extends "res://scripts/player_controller.gd":
    var played: Array[Dictionary] = []
    func _should_play_sfx() -> bool:
        return true
    func _play_sfx_voice(audio_key: String, volume_db: float = -5.0, pitch_scale: float = 1.0, voice_key: String = "", voice_priority: int = 1) -> Node:
        var voice := super._play_sfx_voice(audio_key, volume_db, pitch_scale, voice_key, voice_priority)
        played.append({"key": audio_key, "pitch": pitch_scale, "elapsed": attack_duration - attack_timer,
            "attack_timer": attack_timer, "windup": attack_windup, "struck": attack_vfx_started,
            "hp": hp, "heal": heal_timer, "air": not is_on_floor(), "voice": voice})
        return voice

class SwingSelectionProbe extends Node:
    var SFX := {
        "attack_v1": "res://__swing_selection/raw.ogg",
        "attack_v2": "res://__swing_selection/imported.ogg",
        "attack_v3": "res://__swing_selection/missing.ogg",
    }
    var attack_sample_index := 0
    var played: Array[String] = []
    func _play_sfx(key: String, _db: float, _pitch: float, _voice_key: String) -> void:
        played.append(key)

class HookTarget extends Node2D:
    var hp := 10
    func take_hit(amount: int, _hit_direction: int) -> void:
        hp -= amount
    func get_hurtbox_rect() -> Rect2:
        return Rect2(global_position - Vector2(24, 34), Vector2(48, 68))

const INPUT_BUFFER := preload("res://scripts/player_input_buffer.gd")

var checks := 0
var failures: Array[String] = []
var player: ProbePlayer
var fixture: Node2D
var report := {}
const FOOTSTEPS := preload("res://scripts/player_audio.gd")
const TERRAIN := preload("res://scripts/chapter_terrain.gd")
const AUDIO_RETIREMENT := preload("res://scripts/audio_retirement.gd")
const AUDIO_DIRECTOR := preload("res://scripts/audio_director.gd")
const ACTIONS := ["move_left", "move_right", "jump", "attack", "hook", "heal", "bell_guard", "dash", "lantern_phase"]

func _initialize() -> void:
    call_deferred("_run")

func _check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures.append(label)

func _frames(count: int) -> void:
    for index in count:
        await physics_frame
        await process_frame

func _release() -> void:
    for action in ACTIONS:
        Input.action_release(action)

func _tap(action: String, hold := 2) -> void:
    Input.action_press(action)
    await _frames(hold)
    Input.action_release(action)

func _reset() -> void:
    _release()
    player.restore_at_save_point()
    player.respawn_at(Vector2(300, 300))
    player.build_profile.erase("crest_id")
    player.energy = player.max_energy
    player.guard_cooldown = 0.0
    player.heal_cooldown = 0.0
    await _frames(30)
    player.played.clear()

func _sounds(key: String) -> Array:
    return player.played.filter(func(row): return row.key == key)

func _body(center: Vector2, size: Vector2) -> void:
    var body := StaticBody2D.new()
    var collision := CollisionShape2D.new()
    var rectangle := RectangleShape2D.new()
    rectangle.size = size
    collision.shape = rectangle
    body.position = center
    body.add_child(collision)
    fixture.add_child(body)

func _cleanup_swing_fixture_files(paths: Array[String]) -> void:
    for user_path in paths:
        var abs_path := ProjectSettings.globalize_path(user_path)
        if FileAccess.file_exists(user_path) or FileAccess.file_exists(abs_path):
            DirAccess.remove_absolute(abs_path)

func _swing_source_selection() -> void:
    var probe := SwingSelectionProbe.new()
    var raw: String = probe.SFX["attack_v1"]
    var imported: String = probe.SFX["attack_v2"]
    var stream_path := "res://__swing_selection/stream.tres"
    var source := "res://assets/audio/sfx/generated/player_attack_01.ogg"
    var stream := AudioStreamOggVorbis.load_from_file(source)
    var saved := "user://swing_selection.tres"
    var remap := "user://swing_selection.remap"
    var pack_user := "user://swing_selection.pck"
    var pack_path := ProjectSettings.globalize_path(pack_user)
    var temp_files: Array[String] = [saved, remap, pack_user]
    var remap_file := FileAccess.open(remap, FileAccess.WRITE)
    _check(stream != null and remap_file != null, "prepare swing source fixture")
    if stream == null or remap_file == null:
        if remap_file != null:
            remap_file.close()
        _cleanup_swing_fixture_files(temp_files)
        probe.free()
        return
    remap_file.store_string('[remap]\npath="%s"\n' % stream_path)
    remap_file.close()
    var pack := PCKPacker.new()
    var packed := ResourceSaver.save(stream, saved) == OK \
        and pack.pck_start(pack_path) == OK \
        and pack.add_file(raw, ProjectSettings.globalize_path(source)) == OK \
        and pack.add_file(stream_path, ProjectSettings.globalize_path(saved)) == OK \
        and pack.add_file(imported + ".remap", ProjectSettings.globalize_path(remap)) == OK \
        and pack.flush() == OK
    pack = null
    stream = null
    var mounted := packed and ProjectSettings.load_resource_pack(pack_path)
    _check(mounted, "mount raw and remapped swing sources")
    if mounted:
        _check(FileAccess.file_exists(raw) and not ResourceLoader.exists(raw, "AudioStream"),
            "raw swing has no imported counterpart")
        _check(not FileAccess.file_exists(imported) and ResourceLoader.exists(imported, "AudioStream"),
            "imported swing has no raw counterpart")
        for index in 4:
            INPUT_BUFFER.play_attack_swing_sfx(probe)
        _check(probe.played == ["attack_v1", "attack_v2", "attack", "attack_v1"],
            "swing rotates through raw and imported samples, falling back only when absent: %s" % [probe.played])
        var direct_raw := ProbePlayer._load_stream_direct(raw, false) as AudioStreamOggVorbis
        var direct_raw_loop := ProbePlayer._load_stream_direct(raw, true) as AudioStreamOggVorbis
        var direct_imported := ProbePlayer._load_stream_direct(imported, false) as AudioStreamOggVorbis
        var direct_imported_loop := ProbePlayer._load_stream_direct(imported, true) as AudioStreamOggVorbis
        _check(direct_raw != null and not direct_raw.loop and direct_raw_loop != null and direct_raw_loop.loop,
            "direct stream fallback loads raw audio with independent loop flags")
        _check(direct_imported != null and not direct_imported.loop and direct_imported_loop != null and direct_imported_loop.loop,
            "direct stream fallback loads remapped PCK audio without raw file and isolates loop flags")
        _check(ProbePlayer._load_stream_direct(probe.SFX["attack_v3"], false) == null,
            "direct stream fallback returns null for missing audio")
        direct_raw = null
        direct_raw_loop = null
        direct_imported = null
        direct_imported_loop = null
    _cleanup_swing_fixture_files(temp_files)
    for temp_path in temp_files:
        _check(not FileAccess.file_exists(temp_path), "swing source fixture removes temp file: " + temp_path)
    probe.free()

func _run() -> void:
    _swing_source_selection()
    fixture = Node2D.new()
    root.add_child(fixture)
    _body(Vector2(1000, 310), Vector2(5000, 20))
    var instance := (load("res://scenes/Player.tscn") as PackedScene).instantiate()
    instance.set_script(ProbePlayer)
    player = instance
    fixture.add_child(player)
    player.feel = null
    await _reset()
    _check(player.is_on_floor(), "fixture has real floor contact")

    # Bell seal turns the basic strike into the heavy strike (attack_2).
    player.build_profile["crest_id"] = "bell"
    await _tap("attack")
    await _frames(30)
    var heavy := _sounds("skill")
    _check(heavy.size() == 1, "heavy strike plays its impact once (%d)" % heavy.size())
    if heavy.size() == 1:
        _check(heavy[0].struck and heavy[0].elapsed >= heavy[0].windup - 0.001,
            "heavy impact waits for the strike frame (%.3fs after press, windup %.2fs)" % [heavy[0].elapsed, heavy[0].windup])
        report["heavy_impact_after_press"] = snappedf(heavy[0].elapsed, 0.001)

    await _reset()
    await _tap("attack")
    await _frames(30)
    var swing := player.played.filter(func(row): return String(row.key).begins_with("attack"))
    _check(swing.size() == 1 and _sounds("skill").is_empty(), "basic strike keeps one swing and no heavy impact")

    # Combat hook_throw: empty cast plays hook_reel once when the active window closes;
    # a latched cast plays hook_latch once and suppresses hook_reel.
    await _reset()
    player.thread_grapple_unlocked = false
    player.facing = 1
    await _tap("hook", 1)
    await _frames(35)
    var hook_cast := _sounds("hook")
    var hook_reels := _sounds("hook_reel")
    _check(hook_cast.size() == 1 and _sounds("hook_latch").is_empty(),
        "empty combat hook cast plays cast once and no latch")
    _check(hook_reels.size() == 1 and player.hook_reel_played,
        "empty combat hook plays hook_reel once when active window closes (%d)" % hook_reels.size())
    if hook_reels.size() == 1:
        _check(hook_reels[0].elapsed >= player.attack_windup + player.attack_active_time - 0.001,
            "empty combat hook_reel waits for the active hit window to close (%.3fs)" % hook_reels[0].elapsed)

    await _reset()
    player.thread_grapple_unlocked = false
    player.facing = 1
    var hook_target := HookTarget.new()
    fixture.add_child(hook_target)
    hook_target.add_to_group("enemy")
    hook_target.global_position = player.global_position + Vector2(85.0, -40.0)
    await _tap("hook", 1)
    await _frames(35)
    _check(hook_target.hp < 10 and _sounds("hook").size() == 1 and _sounds("hook_latch").size() == 1,
        "latched combat hook plays cast and hook_latch once")
    _check(_sounds("hook_reel").is_empty() and not player.hook_reel_played,
        "latched combat hook does not play empty hook_reel")
    hook_target.free()

    await _reset()
    player.double_jump_unlocked = true
    await _tap("jump", 3)
    await _frames(10)
    _check(not player.is_on_floor(), "first jump leaves the floor")
    await _tap("jump", 2)
    await _frames(2)
    var second := _sounds("double_jump")
    _check(second.size() == 1 and second[0].air, "second jump plays the silk wing snap in the air")
    _check(_sounds("jump").size() == 1, "ground jump keeps its own sound and the second jump does not reuse it")
    var takeoff := player._load_sfx_stream("jump") as AudioStreamOggVorbis
    var wall := player._load_sfx_stream("wall_jump") as AudioStreamOggVorbis
    _check(takeoff != null and not takeoff.loop and absf(takeoff.get_length() - 0.079) < 0.001,
        "normal takeoff uses the selected 79ms one-shot")
    _check(wall != null and absf(wall.get_length() - 0.34) < 0.001,
        "wall jump preserves the previous distinct feedback")
    await _frames(80)

    await _reset()
    player.bell_guard_unlocked = true
    player.facing = 1
    await _tap("bell_guard", 1)
    var front := player.global_position + Vector2(80, 0)
    player.take_damage(1, front)
    _check(_sounds("guard_perfect").size() == 1 and _sounds("guard_block").is_empty(), "perfect guard rings once on the block frame")
    _check(_sounds("ch03_beat_guard_ring").is_empty(), "outside the salt archive a perfect guard has no archive ring")
    await _frames(70)
    player.energy = player.max_energy
    await _tap("bell_guard", 1)
    await _frames(16)
    var hp_before := player.hp
    player.take_damage(1, front)
    _check(player.hp == hp_before and _sounds("guard_block").size() == 1, "late guard still blocks with the clamp sound")
    _check(_sounds("hurt").is_empty(), "blocked hits never play the hurt sound")
    _check(_sounds("ch03_beat_guard_ring").is_empty(), "a late guard never plays the archive ring")

    # Salt archive (salt footsteps): the perfect guard also rings the bell shell.
    await _reset()
    player.footstep_material = "salt"
    await _tap("bell_guard", 1)
    player.take_damage(1, player.global_position + Vector2(80, 0))
    var ring := _sounds("ch03_beat_guard_ring")
    _check(_sounds("guard_perfect").size() == 1 and ring.size() == 1, "salt archive perfect guard layers the bell shell ring once")
    player.footstep_material = "moss"
    await _frames(70)

    # Lantern phase: entering the phase plays the wick intake once per entry.
    await _reset()
    player.lantern_phase_unlocked = true
    Input.action_press("lantern_phase")
    await _frames(2)
    _check(player.is_phasing() and _sounds("phase_enter").size() == 1, "entering the lantern phase plays the wick intake")
    await _frames(20)
    _check(_sounds("phase_enter").size() == 1, "holding the phase does not replay the entry sound")
    Input.action_release("lantern_phase")
    await _frames(4)
    _check(not player.is_phasing(), "releasing ends the phase")
    Input.action_press("lantern_phase")
    await _frames(2)
    _check(_sounds("phase_enter").size() == 2, "entering again plays it again")
    Input.action_release("lantern_phase")
    await _frames(4)

    await _reset()
    player.hp = player.max_hp - 1
    await _tap("heal", 1)
    _check(player.heal_timer > 0.0, "heal channel starts on a real floor")
    var loop: AudioStreamPlayer2D = player.bind_channel_audio
    _check(is_instance_valid(loop) and loop.playing, "the bind channel loop runs under the channel")
    var start_pitch := loop.pitch_scale if is_instance_valid(loop) else 0.0
    await _frames(int(player.heal_duration * 30.0))
    _check(is_instance_valid(loop) and loop.playing and loop.pitch_scale > start_pitch + 0.03, "the loop pitch rises with the channel (%.2f -> %.2f)" % [start_pitch, loop.pitch_scale if is_instance_valid(loop) else 0.0])
    await _frames(int(ceil(player.heal_duration * 30.0)) + 10)
    _check(is_instance_valid(loop) and not loop.playing, "the loop stops when the heal settles")
    var settle := _sounds("bind_tighten")
    _check(player.hp == player.max_hp and settle.size() == 1, "completed heal plays the tighten once")
    if settle.size() == 1:
        _check(settle[0].hp == player.max_hp and settle[0].heal <= 0.0, "tighten sounds on the frame HP returns")
    _check(_sounds("bind_interrupt").is_empty(), "completed heal is not reported as broken")

    await _reset()
    player.hp = player.max_hp - 1
    await _tap("heal", 1)
    await _frames(12)
    var channel := _sounds("heal")
    _check(channel.size() == 1 and is_instance_valid(channel[0].voice), "heal channel sound is playing")
    player.take_damage(1, player.global_position + Vector2(80, 0), false)
    await _frames(2)
    _check(_sounds("bind_interrupt").size() == 1 and _sounds("bind_tighten").is_empty(), "a hit during the channel plays the snap, not the tighten")
    var cut: bool = channel.size() == 1 and (not is_instance_valid(channel[0].voice) or not channel[0].voice.playing)
    _check(cut, "interrupted heal cuts its channel sound instead of ringing on")
    _check(is_instance_valid(player.bind_channel_audio) and not player.bind_channel_audio.playing, "an interrupted heal stops the bind channel loop")

    await _footstep_surfaces()
    await _pitch_jitter_and_pogo_conservation()
    await _three_tier_landing_and_material_layers()
    _release()
    # The fixture is not a World and does not run its audio teardown. Use
    # the same retirement barrier, without keeping either auditioned stream.
    takeoff = null
    wall = null
    player.played.clear()
    AUDIO_RETIREMENT.retire_tree(fixture)
    fixture.queue_free()
    await process_frame
    AUDIO_DIRECTOR._stream_cache.clear()
    AUDIO_DIRECTOR._npc_voice_cache.clear()
    _check(await AUDIO_RETIREMENT.drain(self), "the test fixture releases all action voices")
    print("PLAYER_ACTION_SFX_SYNC_REPORT ", JSON.stringify(report))
    if failures.is_empty():
        print("PLAYER_ACTION_SFX_SYNC_PASS checks=%d" % checks)
    else:
        for label in failures:
            push_error(label)
        print("PLAYER_ACTION_SFX_SYNC_FAIL failures=%d checks=%d" % [failures.size(), checks])
    call_deferred("quit", 0 if failures.is_empty() else 1)

## The two tagged ledges and the untagged middle use actual terrain bodies.
## No style or road/bridge lookups: the body under the feet owns the contrast.
func _footstep_surfaces() -> void:
    var terrain := TERRAIN.new()
    fixture.add_child(terrain)
    var stone := {"kind":"ruin", "footstep_surface":"rain_stone", "depth":20}
    var wet := {"kind":"bridge", "depth":20}
    terrain.configure({"terrain":[
        stone.merged({"id":"test_entry", "surface":[[80,220],[240,220]]}),
        wet.merged({"id":"test_grate", "surface":[[240,220],[410,220]]}),
        stone.merged({"id":"test_deck", "surface":[[410,220],[620,220]]}),
    ]},"rain_foundry")
    player.restore_at_save_point()
    player.footstep_material = "copper"
    player.respawn_at(Vector2(140, 175))
    await _frames(30)
    var heard := [0, 0, 0]
    var wrong: Array[String] = []
    Input.action_press("move_right")
    for i in 94:
        await _frames(1)
        if not player.is_on_floor():
            continue
        var x := player.global_position.x
        # Sample the interior of each real support; during a seam either body
        # may be the anchor as the collision capsule overlaps both.
        var index := 0 if x < 213 else (1 if x > 267 and x < 383 else (2 if x > 437 else -1))
        if index < 0:
            continue
        var key := FOOTSTEPS.footstep_material_key(player)
        heard[index] += 1
        if key != ["copper","wet","copper"][index]:
            wrong.append("%d:%s" % [int(x),key])
    _release()
    _check(heard[0] > 5 and heard[1] > 5 and heard[2] > 5 and wrong.is_empty(),
        "Grounded native traversal resolves stone, wet grate and stone in each body interior (%s; %s)" % [str(heard),str(wrong)])
    _check(player.is_on_floor(), "Surface cue test ends grounded on the real deck")
    player.footstep_material = "salt"
    _check(FOOTSTEPS.footstep_material_key(player) == "salt", "Surface tags cannot change another chapter's theme")
    player.footstep_material = "copper"
    await _tap("jump",2)
    _check(not player.is_on_floor() and FOOTSTEPS.footstep_material_key(player) == "wet",
        "An airborne body does not acquire a stone cue from geometry underneath")


func _pitch_jitter_and_pogo_conservation() -> void:
    await _reset()
    var jitter_keys := ["wall_jump", "jump", "double_jump", "dash", "land_soft", "land_hard", "hook", "hook_latch", "skill", "guard_block", "hurt"]
    var all_in_range := true
    var jump_pitches: Array[float] = []
    for key in jitter_keys:
        var sample_count := 8 if key in ["jump", "dash"] else 3
        for idx in sample_count:
            var vkey := "jitter_%s_%d" % [key, idx]
            AUDIO_DIRECTOR._voice_last_ms.erase(vkey)
            var voice: AudioStreamPlayer2D = player._play_sfx_voice(key, -6.0, 1.0, vkey) as AudioStreamPlayer2D
            if voice == null or voice.pitch_scale < 0.96 - 0.0001 or voice.pitch_scale > 1.04 + 0.0001:
                all_in_range = false
            elif key == "jump":
                jump_pitches.append(voice.pitch_scale)
            AUDIO_RETIREMENT.retire_tree(player)
            await process_frame
    _check(all_in_range, "all high-frequency player SFX apply natural +-4% micro-pitch jitter at default pitch 1.0")
    var min_jump := 99.0
    var max_jump := -99.0
    for p in jump_pitches:
        min_jump = minf(min_jump, p)
        max_jump = maxf(max_jump, p)
    _check(jump_pitches.size() == 8 and max_jump - min_jump > 0.0001,
        "repeated default-pitch jump calls vary naturally instead of locking to 1.0 (%.4f..%.4f)" % [min_jump, max_jump])
    # Explicit non-default pitch overrides must never be jittered.
    AUDIO_DIRECTOR._voice_last_ms.erase("explicit_land_hard")
    var explicit_land: AudioStreamPlayer2D = player._play_sfx_voice("land_hard", -5.5, 0.86, "explicit_land_hard") as AudioStreamPlayer2D
    _check(explicit_land != null and is_equal_approx(explicit_land.pitch_scale, 0.86),
        "explicit non-1.0 pitch on jitter-enabled key is preserved exactly")
    # Pogo semitone cascade must stay exact at every step including chain 0 (1.0).
    var pogo_exact := true
    for chain in range(6):
        var expected := pow(2.0, float(chain) / 12.0)
        var vkey := "pogo_chain_%d" % chain
        AUDIO_DIRECTOR._voice_last_ms.erase(vkey)
        var pogo_voice: AudioStreamPlayer2D = player._play_sfx_voice("pogo", -6.0, expected, vkey) as AudioStreamPlayer2D
        if pogo_voice == null or not is_equal_approx(pogo_voice.pitch_scale, expected):
            pogo_exact = false
        AUDIO_RETIREMENT.retire_tree(player)
        await process_frame
    _check(pogo_exact, "pogo semitone progression preserves exact explicit pitches (chain 0..5)")


func _find_land_surface_voice() -> AudioStreamPlayer2D:
    for child in player.get_children():
        if child is AudioStreamPlayer2D and String(child.name) == "Sfx_land_surface" and not child.is_queued_for_deletion():
            return child as AudioStreamPlayer2D
    return null


func _three_tier_landing_and_material_layers() -> void:
    await _reset()
    player.footstep_material = "moss"
    # Tier 1 (< 620): continuous soft landing volume (-10.5..-8.5 dB), no surface stomp layer.
    AUDIO_RETIREMENT.retire_tree(player)
    await process_frame
    AUDIO_DIRECTOR._voice_last_ms.erase("player_land")
    AUDIO_DIRECTOR._voice_last_ms.erase("player_land_surface")
    player.played.clear()
    player._play_land_sfx(155.0)
    var soft_low := _sounds("land_soft")
    var soft_low_voice: AudioStreamPlayer2D = soft_low[0].voice as AudioStreamPlayer2D if soft_low.size() == 1 else null
    _check(soft_low_voice != null and soft_low_voice.volume_db >= -10.51 and soft_low_voice.volume_db <= -8.49
        and soft_low_voice.pitch_scale >= 0.96 - 0.0001 and soft_low_voice.pitch_scale <= 1.04 + 0.0001,
        "soft landing maps low fall speed into -10.5..-8.5 dB with micro-pitch jitter")
    _check(_find_land_surface_voice() == null, "soft landing (<620) does not stack a heavy surface stomp layer")
    var soft_low_db := soft_low_voice.volume_db if soft_low_voice != null else -99.0

    AUDIO_RETIREMENT.retire_tree(player)
    await process_frame
    AUDIO_DIRECTOR._voice_last_ms.erase("player_land")
    player.played.clear()
    player._play_land_sfx(560.0)
    var soft_high := _sounds("land_soft")
    var soft_high_voice: AudioStreamPlayer2D = soft_high[0].voice as AudioStreamPlayer2D if soft_high.size() == 1 else null
    _check(soft_high_voice != null and soft_high_voice.volume_db > soft_low_db + 0.5 and soft_high_voice.volume_db <= -8.49,
        "soft landing scales volume continuously with fall speed (%.2f -> %.2f dB)" % [soft_low_db, soft_high_voice.volume_db if soft_high_voice != null else -99.0])

    # Tier 2 (620..1050): continuous hard landing (-8.5..-6.5 dB) + restrained surface layer (-16 dB, pitch 0.90).
    AUDIO_RETIREMENT.retire_tree(player)
    await process_frame
    AUDIO_DIRECTOR._voice_last_ms.erase("player_land")
    AUDIO_DIRECTOR._voice_last_ms.erase("player_land_surface")
    player.played.clear()
    player._play_land_sfx(660.0)
    var mid_hard := _sounds("land_hard")
    var mid_voice: AudioStreamPlayer2D = mid_hard[0].voice as AudioStreamPlayer2D if mid_hard.size() == 1 else null
    var mid_surface := _find_land_surface_voice()
    _check(mid_voice != null and mid_voice.volume_db >= -8.51 and mid_voice.volume_db <= -6.49
        and mid_voice.pitch_scale >= 0.96 - 0.0001 and mid_voice.pitch_scale <= 1.04 + 0.0001,
        "mid hard landing maps fall speed into -8.5..-6.5 dB with micro-pitch jitter")
    _check(mid_surface != null and bool(mid_surface.get_meta("retire_after_playback", false))
        and is_equal_approx(mid_surface.volume_db, -16.0) and is_equal_approx(mid_surface.pitch_scale, 0.90)
        and String(mid_surface.get_meta("land_surface_material_key", "")) == "moss",
        "mid hard landing layers restrained surface foley (-16 dB, pitch 0.90, retire_after_playback=true)")
    var mid_low_db := mid_voice.volume_db if mid_voice != null else -99.0

    AUDIO_RETIREMENT.retire_tree(player)
    await process_frame
    AUDIO_DIRECTOR._voice_last_ms.erase("player_land")
    AUDIO_DIRECTOR._voice_last_ms.erase("player_land_surface")
    player.played.clear()
    player._play_land_sfx(980.0)
    var mid_high := _sounds("land_hard")
    var mid_high_voice: AudioStreamPlayer2D = mid_high[0].voice as AudioStreamPlayer2D if mid_high.size() == 1 else null
    _check(mid_high_voice != null and mid_high_voice.volume_db > mid_low_db + 0.5 and mid_high_voice.volume_db <= -6.49,
        "mid hard landing scales volume continuously with fall speed (%.2f -> %.2f dB)" % [mid_low_db, mid_high_voice.volume_db if mid_high_voice != null else -99.0])

    # Tier 3 (>= 1050): high slam (-5.5 dB, pitch 0.86) + heavy surface stomp (-11.5 dB, pitch 0.78).
    AUDIO_RETIREMENT.retire_tree(player)
    await process_frame
    AUDIO_DIRECTOR._voice_last_ms.erase("player_land")
    AUDIO_DIRECTOR._voice_last_ms.erase("player_land_surface")
    player.played.clear()
    player._play_land_sfx(1180.0)
    var slam_hard := _sounds("land_hard")
    var slam_voice: AudioStreamPlayer2D = slam_hard[0].voice as AudioStreamPlayer2D if slam_hard.size() == 1 else null
    var slam_surface := _find_land_surface_voice()
    _check(slam_voice != null and is_equal_approx(slam_voice.volume_db, -5.5) and is_equal_approx(slam_voice.pitch_scale, 0.86),
        "high slam landing (>=1050) plays heavy land_hard at -5.5 dB and exact pitch 0.86")
    _check(slam_surface != null and bool(slam_surface.get_meta("retire_after_playback", false))
        and is_equal_approx(slam_surface.volume_db, -11.5) and is_equal_approx(slam_surface.pitch_scale, 0.78)
        and String(slam_surface.get_meta("land_surface_material_key", "")) == "moss",
        "high slam landing layers heavy surface stomp (-11.5 dB, pitch 0.78, retire_after_playback=true)")

    # Material base pitch (obsidian 0.82) composes cleanly with heavy landing layer.
    AUDIO_RETIREMENT.retire_tree(player)
    await process_frame
    AUDIO_DIRECTOR._voice_last_ms.erase("player_land")
    AUDIO_DIRECTOR._voice_last_ms.erase("player_land_surface")
    player.footstep_material = "obsidian"
    player._play_land_sfx(1200.0)
    var obsidian_surface := _find_land_surface_voice()
    _check(obsidian_surface != null and String(obsidian_surface.get_meta("land_surface_material_key", "")) == "obsidian"
        and is_equal_approx(obsidian_surface.pitch_scale, 0.82 * 0.78),
        "heavy landing surface stomp respects chapter material base pitch (obsidian 0.82 * 0.78)")
    player.footstep_material = "moss"
    AUDIO_RETIREMENT.retire_tree(player)
    await process_frame
