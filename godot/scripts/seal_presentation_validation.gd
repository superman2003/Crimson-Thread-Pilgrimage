extends SceneTree
const PRESENTATION := preload("res://scripts/seal_presentation.gd")
const STREAM_SOURCE := preload("res://scripts/audio_stream_source.gd")
var checks := 0
var failures := 0
func _initialize() -> void:
    call_deferred("_run")
func _check(condition: bool, label: String) -> void:
    checks += 1
    if not condition:
        failures += 1
        print("FAIL: " + label)
func _run() -> void:
    var presentation := PRESENTATION.new()
    root.add_child(presentation)
    presentation.play_action("cleave", "active")
    var evicted_voice: AudioStreamPlayer2D = presentation._voices.back()
    for unused in range(PRESENTATION.MAX_VOICES):
        presentation.play_action("needle", "active")
    _check(evicted_voice.is_queued_for_deletion() and not evicted_voice.playing and evicted_voice.stream == null, "voice cap releases playback before queued deletion")
    for action in PRESENTATION.IDS:
        var icon := load("res://assets/ui/seals/" + action + ".svg") as Texture2D
        _check(icon != null and icon.get_width() == 64 and icon.get_height() == 64, action + " distinct icon imports")
        for stage in ["prepare", "active", "hit"]:
            var cue_path: String = "res://assets/audio/seals/" + String(action) + "_" + String(stage) + ".wav"
            _check(STREAM_SOURCE.exists(cue_path), String(action) + "/" + String(stage) + " exists via AudioStreamSource")
            var stream := STREAM_SOURCE.load_stream(cue_path) as AudioStreamWAV
            _check(stream != null and stream.get_length() >= 0.1 and stream.get_length() <= 0.3, String(action) + "/" + String(stage) + " finite cue")
        presentation.play_action(action, "prepare", -1)
        presentation.play_action(action, "active", 1)
        presentation.play_action(action, "recovery", 1)
        presentation.play_hit(action, Vector2(100, 100))
        _check(presentation.active_effect_count() == 0, "attack prepare/active/recovery/hit never create line cues")
        _check(presentation._voices.size() <= PRESENTATION.MAX_VOICES, "action burst audio cap")
    var unblockable_path := "res://assets/audio/seals/unblockable.wav"
    var unblockable_stream := STREAM_SOURCE.load_stream(unblockable_path) as AudioStreamWAV
    _check(STREAM_SOURCE.exists(unblockable_path) and unblockable_stream != null and unblockable_stream.get_length() >= 0.1 and unblockable_stream.get_length() <= 0.35, "unblockable finite cue loads via AudioStreamSource")
    unblockable_stream = null
    presentation.cue_unblockable(Vector2(150, 100))
    _check(presentation._streams.get("unblockable") is AudioStreamWAV, "cue_unblockable caches AudioStreamWAV via AudioStreamSource")
    _check(presentation.active_effect_count() <= 8, "danger cue shares bounded pool")
    var anchored = presentation._effects.back()
    var before: Vector2 = anchored.global_position
    presentation.position += Vector2(500, 500)
    _check(anchored.global_position.is_equal_approx(before), "effects stay at world origin during movement")
    var count := presentation.active_effect_count()
    presentation.play_action("invalid", "active")
    _check(presentation.active_effect_count() == count, "unknown action rejected")
    await create_timer(0.65).timeout
    _check(presentation.active_effect_count() == 0, "all traces expire")
    presentation.muted = true
    presentation._voices = presentation._voices.filter(func(voice): return is_instance_valid(voice))
    var voice_count := presentation._voices.size()
    presentation.play_action("needle", "active")
    _check(presentation._voices.size() == voice_count, "mute produces no audio player")
    await create_timer(0.4).timeout
    # Retire while the cue is still playing; waiting for completion hid the
    # shutdown race seen by world_upgrade on fast headless CI runners.
    presentation.muted = false
    presentation.play_action("cleave", "active")
    var retiring_voice: AudioStreamPlayer2D = presentation._voices.back()
    _check(retiring_voice.playing, "cleave cue active before retirement")
    root.remove_child(presentation)
    _check(not retiring_voice.playing and retiring_voice.stream == null, "retirement releases live playback and stream")
    _check(presentation._streams.is_empty() and presentation._voices.is_empty(), "retirement clears local audio ownership")
    presentation.free()
    await process_frame
    _verify_wav_audio_stream_source()
    await _global_trace_budget()
    print("SEAL_PRESENTATION_VALIDATION: %d checks, %d failures" % [checks, failures])
    quit(0 if failures == 0 else 1)

func _verify_wav_audio_stream_source() -> void:
    var imported_path := "res://assets/audio/seals/cleave_active.wav"
    var copy_a := STREAM_SOURCE.load_stream(imported_path) as AudioStreamWAV
    var copy_b := STREAM_SOURCE.load_stream(imported_path) as AudioStreamWAV
    _check(copy_a != null and copy_b != null and copy_a != copy_b, "AudioStreamSource duplicates WAV per load")
    if copy_a != null and copy_b != null:
        copy_a.loop_mode = AudioStreamWAV.LOOP_FORWARD
        _check(copy_b.loop_mode == AudioStreamWAV.LOOP_DISABLED, "WAV loop_mode stays isolated across loads")
    copy_a = null
    copy_b = null
    # Unimported raw PCM WAV fallback (no .import counterpart).
    var raw_user_wav := "user://seal_unimported_probe.wav"
    var corrupt_user_wav := "user://seal_corrupt_probe.wav"
    var raw_bytes := FileAccess.get_file_as_bytes("res://assets/audio/seals/unblockable.wav")
    var raw_file := FileAccess.open(raw_user_wav, FileAccess.WRITE)
    if raw_file != null:
        raw_file.store_buffer(raw_bytes)
        raw_file.close()
    _check(not ResourceLoader.exists(raw_user_wav, "AudioStream") and STREAM_SOURCE.exists(raw_user_wav), "unimported raw WAV is detected by AudioStreamSource")
    var raw_wav := STREAM_SOURCE.load_stream(raw_user_wav) as AudioStreamWAV
    _check(raw_wav != null and raw_wav.format == AudioStreamWAV.FORMAT_16_BITS and raw_wav.mix_rate == 22050 and absf(raw_wav.get_length() - 0.3) < 0.01,
        "unimported raw PCM WAV decodes cleanly via AudioStreamSource")
    raw_wav = null
    # 8-bit unsigned PCM WAV conversion and graceful rejection of invalid WAV bytes.
    var pcm8 := PackedByteArray()
    pcm8.append_array("RIFF".to_ascii_buffer())
    var total_riff_size := 36 + 4
    pcm8.append_array(PackedByteArray([total_riff_size & 0xFF, (total_riff_size >> 8) & 0xFF, 0, 0]))
    pcm8.append_array("WAVEfmt ".to_ascii_buffer())
    pcm8.append_array(PackedByteArray([16, 0, 0, 0, 1, 0, 1, 0, 0x40, 0x1F, 0, 0, 0x40, 0x1F, 0, 0, 1, 0, 8, 0]))
    pcm8.append_array("data".to_ascii_buffer())
    pcm8.append_array(PackedByteArray([4, 0, 0, 0, 0x80, 0xFF, 0x00, 0x80]))
    var wav8 := STREAM_SOURCE._parse_pcm_wav_bytes(pcm8)
    _check(wav8 != null and wav8.format == AudioStreamWAV.FORMAT_8_BITS and wav8.mix_rate == 8000 and wav8.data.size() == 4 and wav8.data[0] == 0x00 and wav8.data[1] == 0x7F and wav8.data[2] == 0x80,
        "8-bit unsigned PCM WAV converts cleanly to signed AudioStreamWAV")
    wav8 = null
    var corrupt_file := FileAccess.open(corrupt_user_wav, FileAccess.WRITE)
    if corrupt_file != null:
        corrupt_file.store_string("NOT_A_VALID_WAV")
        corrupt_file.close()
    _check(STREAM_SOURCE.load_stream(corrupt_user_wav) == null, "corrupt WAV falls back to null without engine error")
    # Exported PCK remap-only WAV (no raw .wav file in res://).
    var saved_tres := "user://seal_pck_wav.tres"
    var saved_remap := "user://seal_pck_wav.remap"
    var saved_pck := "user://seal_pck_wav.pck"
    var remapped_alias := "res://__seal_audio_probe/unblockable_remapped.wav"
    var remapped_res := "res://__seal_audio_probe/unblockable_remapped.tres"
    var seed_stream := STREAM_SOURCE.load_stream("res://assets/audio/seals/unblockable.wav")
    var remap_out := FileAccess.open(saved_remap, FileAccess.WRITE)
    if remap_out != null:
        remap_out.store_string('[remap]\npath="%s"\n' % remapped_res)
        remap_out.close()
    var pack := PCKPacker.new()
    var pck_abs := ProjectSettings.globalize_path(saved_pck)
    var packed := seed_stream != null and ResourceSaver.save(seed_stream, saved_tres) == OK \
        and pack.pck_start(pck_abs) == OK \
        and pack.add_file(remapped_res, ProjectSettings.globalize_path(saved_tres)) == OK \
        and pack.add_file(remapped_alias + ".remap", ProjectSettings.globalize_path(saved_remap)) == OK \
        and pack.flush() == OK
    pack = null
    seed_stream = null
    var mounted := packed and ProjectSettings.load_resource_pack(pck_abs)
    _check(mounted and not FileAccess.file_exists(remapped_alias) and ResourceLoader.exists(remapped_alias, "AudioStream"),
        "remap-only PCK WAV has no raw file on disk")
    if mounted:
        var pck_a := STREAM_SOURCE.load_stream(remapped_alias) as AudioStreamWAV
        var pck_b := STREAM_SOURCE.load_stream(remapped_alias) as AudioStreamWAV
        _check(pck_a != null and pck_b != null and pck_a != pck_b and pck_a.get_length() > 0.1,
            "remap-only PCK WAV loads isolated AudioStreamWAV instances via AudioStreamSource")
        if pck_a != null and pck_b != null:
            pck_a.loop_mode = AudioStreamWAV.LOOP_FORWARD
            _check(pck_b.loop_mode == AudioStreamWAV.LOOP_DISABLED, "remap-only PCK WAV isolates loop flags")
        pck_a = null
        pck_b = null
    for temp_path in [raw_user_wav, corrupt_user_wav, saved_tres, saved_remap, saved_pck]:
        var abs_temp := ProjectSettings.globalize_path(temp_path)
        if FileAccess.file_exists(temp_path) or FileAccess.file_exists(abs_temp):
            DirAccess.remove_absolute(abs_temp)
        _check(not FileAccess.file_exists(temp_path), "seal WAV probe cleans up temp file: " + temp_path)

func _global_trace_budget() -> void:
    var policy := preload("res://scripts/combat_visual_policy.gd")
    var stage := Node2D.new(); root.add_child(stage)
    stage.z_index = 200
    var actors: Array[Node2D] = []
    for index in range(20):
        var actor := PRESENTATION.new(); actor.muted = true; stage.add_child(actor); actors.append(actor)
        actor.play_action("needle", "active")
    _check(get_nodes_in_group(policy.ACTION_TRACE_GROUP).is_empty(), "twenty attack owners emit no decorative traces")
    var fixtures: Array[Node2D] = []
    for index in policy.MAX_ACTION_TRACES:
        var node := Node2D.new()
        if policy.attach_action_trace(stage,node): fixtures.append(node)
    var traces := get_nodes_in_group(policy.ACTION_TRACE_GROUP)
    _check(traces.size() == policy.MAX_ACTION_TRACES, "generic trace fixtures saturate the existing pool")
    for trace in traces:
        _check(not trace.z_as_relative and trace.z_index == policy.BLADE_Z, "parent decorative Z cannot raise an action trace over danger")
    for actor in actors: actor.cue_unblockable(Vector2(50, 60))
    for actor in actors:
        var warning = actor._effects.back()
        _check(warning.action_id == "unblockable" and warning.z_index == policy.WARNING_Z and not warning.z_as_relative, "saturated cosmetics cannot reject or lower a real unblockable cue")
        for burst in range(12): actor.play_action("cleave", "active")
        _check(not warning.is_queued_for_deletion(), "ordinary attacks never evict an existing warning")
    _check(get_nodes_in_group(policy.ACTION_TRACE_GROUP).size() == policy.MAX_ACTION_TRACES, "warnings do not consume or expand decorative capacity")
    fixtures[0].queue_free(); await process_frame
    _check(policy.attach_action_trace(stage,Node2D.new()), "retiring a generic trace releases its existing slot")
    actors.back().play_action("needle", "active")
    var active := 0
    for trace in get_nodes_in_group(policy.ACTION_TRACE_GROUP):
        if not trace.is_queued_for_deletion(): active += 1
    _check(active == policy.MAX_ACTION_TRACES, "audio-only attack cannot change a saturated generic trace pool")
    stage.queue_free(); await process_frame; await process_frame
    _check(get_nodes_in_group(policy.ACTION_TRACE_GROUP).is_empty(), "scene retirement releases all global trace membership")
