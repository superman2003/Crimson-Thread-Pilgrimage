extends Node2D
## Original needle/thread/copper action cues. Visual only: never mutates combat stats.
## Add as player child. Effects are world anchored and expire even if the player moves.
const RETIREMENT := preload("res://scripts/audio_retirement.gd")
const POLICY := preload("res://scripts/combat_visual_policy.gd")
const IDS := ["crimson", "bell", "salt", "cleave", "needle", "snare", "ward", "shockwave", "crosscut", "shard", "mine", "fog", "lure", "reflux", "spur", "shell", "stride", "mender", "needlecase"]
const MAX_EFFECTS := 8
const MAX_VOICES := 4
const AUDIO := preload("res://scripts/audio_director.gd")
const STREAM_SOURCE := preload("res://scripts/audio_stream_source.gd")
var muted := false
var reduced_flash := false
var _effects: Array[Node2D] = []
var _voices: Array[AudioStreamPlayer2D] = []
var _streams: Dictionary = {}
var last_hit_id := ""
var hit_play_count := 0

class ActionTrace extends Node2D:
    var action_id := "needle"
    var stage := "active"
    var direction := 1
    var span := 80.0
    var age := 0.0
    var lifetime := 0.24
    var subtle := false
    var lethal := false
    var visual_style := "silk_starburst"
    func _process(delta: float) -> void:
        age += delta
        if age >= lifetime:
            queue_free()
            return
        var u := clampf(age / maxf(0.001, lifetime), 0.0, 1.0)
        modulate.a = (0.58 if subtle else 0.90) * (1.0 - pow(u, 1.6))
        queue_redraw()
    func _draw() -> void:
        # Dedicated enemy warning remains visible; player attacks emit no lines.
        if action_id != "unblockable": return
        var u := clampf(age / maxf(0.001, lifetime), 0.0, 1.0)
        var pulse := 1.0 if subtle else (1.0 + 0.10 * sin(u * PI * 3.0))
        var scale_mult := (1.16 if lethal else 1.0) * pulse * lerpf(0.86, 1.06, sin(minf(1.0, u * 2.2) * PI * 0.5))
        var dir_f := 1.0 if direction >= 0 else -1.0
        var tilt := dir_f * 0.14
        var dark_crimson := Color(0.36, 0.05, 0.09, 0.86)
        var silk_crimson := Color(0.88, 0.19, 0.25, 0.96)
        var gilded := Color(0.95, 0.78, 0.42, 0.95)
        var core_ivory := Color(1.0, 0.94, 0.80, 0.98)
        draw_arc(Vector2.ZERO, 13.5 * scale_mult, 0.0, TAU, 24, Color(dark_crimson, 0.42), 2.2, true)
        draw_arc(Vector2.ZERO, 16.8 * scale_mult, tilt - 0.82, tilt + 0.82, 14, Color(gilded, 0.68), 1.5, true)
        draw_arc(Vector2.ZERO, 16.8 * scale_mult, PI + tilt - 0.72, PI + tilt + 0.72, 14, Color(silk_crimson, 0.62), 1.4, true)
        var fwd := Vector2.from_angle(tilt)
        var up := Vector2(-fwd.y, fwd.x)
        var reach_f := 27.0 * scale_mult * dir_f
        var reach_b := -20.0 * scale_mult * dir_f
        var reach_v := 20.5 * scale_mult
        var waist := 3.8 * scale_mult
        draw_colored_polygon(PackedVector2Array([
            fwd * (reach_f * 1.08),
            up * (waist * 1.32),
            fwd * (reach_b * 1.08),
            -up * (waist * 1.32),
        ]), dark_crimson)
        draw_colored_polygon(PackedVector2Array([
            up * (reach_v * 1.08),
            fwd * (waist * 1.28),
            -up * (reach_v * 1.08),
            -fwd * (waist * 1.28),
        ]), dark_crimson)
        draw_colored_polygon(PackedVector2Array([
            fwd * reach_f,
            up * waist,
            fwd * reach_b,
            -up * waist,
        ]), silk_crimson)
        draw_colored_polygon(PackedVector2Array([
            up * reach_v,
            fwd * (waist * 0.92),
            -up * reach_v,
            -fwd * (waist * 0.92),
        ]), silk_crimson)
        for diag_idx in range(4):
            var ang := tilt + PI * 0.25 + float(diag_idx) * PI * 0.5
            var d_axis := Vector2.from_angle(ang)
            var d_perp := Vector2(-d_axis.y, d_axis.x) * (1.85 * scale_mult)
            var d_len := 13.5 * scale_mult
            draw_colored_polygon(PackedVector2Array([
                d_axis * d_len,
                d_perp,
                d_axis * 2.2,
                -d_perp,
            ]), gilded)
        var core_r := 4.6 * scale_mult
        draw_colored_polygon(PackedVector2Array([
            fwd * (core_r * 1.25),
            up * core_r,
            -fwd * (core_r * 1.1),
            -up * core_r,
        ]), core_ivory)

func play_action(action_id: String, stage: String, _direction: int = 1, _details: Dictionary = {}) -> void:
    if not IDS.has(action_id) or not ["prepare", "active", "recovery"].has(stage):
        return
    if stage != "recovery":
        _sound(action_id + "_" + stage, global_position)

func play_hit(action_id: String, world_position: Vector2) -> void:
    if not IDS.has(action_id):
        return
    last_hit_id = action_id
    hit_play_count += 1
    _sound(action_id + "_hit", world_position)

func cue_unblockable(world_position: Vector2, direction: int = 1, lethal: bool = false) -> void:
    var trace := _trace("unblockable", "active", world_position, direction)
    if trace != null:
        trace.lifetime = 0.35
        trace.lethal = lethal
    _sound("unblockable", world_position)

func _trace(action_id: String, stage: String, world_position: Vector2, direction: int) -> ActionTrace:
    if action_id != "unblockable": return null
    _effects = _effects.filter(func(effect): return is_instance_valid(effect) and not effect.is_queued_for_deletion())
    if _effects.size() >= MAX_EFFECTS:
        var oldest_decoration := -1
        for index in range(_effects.size()):
            if _effects[index].action_id != "unblockable":
                oldest_decoration = index
                break
        if oldest_decoration >= 0:
            _effects[oldest_decoration].queue_free()
            _effects.remove_at(oldest_decoration)
        elif action_id == "unblockable":
            _effects.pop_front().queue_free()
        else:
            return null
    var trace := ActionTrace.new()
    trace.action_id = action_id
    trace.stage = stage
    trace.direction = 1 if direction >= 0 else -1
    trace.subtle = reduced_flash
    if not POLICY.attach_action_trace(self, trace, action_id == "unblockable"):
        return null
    trace.top_level = true
    trace.global_position = world_position
    _effects.append(trace)
    return trace

func _sound(cue: String, world_position: Vector2) -> void:
    if muted:
        return
    var path := "res://assets/audio/seals/" + cue + ".wav"
    if not _streams.has(cue):
        var loaded := STREAM_SOURCE.load_stream(path)
        if loaded == null:
            return
        _streams[cue] = loaded
    _voices = _voices.filter(func(voice): return is_instance_valid(voice) and not voice.is_queued_for_deletion())
    var priority := 0 if cue == "unblockable" else 2
    if _voices.size() >= MAX_VOICES:
        var victim := -1
        var victim_priority := priority-1
        for index in _voices.size():
            var candidate_priority := int(_voices[index].get_meta("voice_priority",2))
            if candidate_priority >= priority and candidate_priority > victim_priority:
                victim=index
                victim_priority=candidate_priority
        if victim < 0:return
        var oldest := _voices.pop_at(victim) as AudioStreamPlayer2D
        _retire_voice(oldest)
        oldest.queue_free()
    var ticket := AUDIO.reserve_voice("seal_"+cue,priority,0,AUDIO.MAX_GLOBAL_VOICES)
    if ticket == 0:return
    var voice := AudioStreamPlayer2D.new()
    voice.set_meta("voice_priority",priority)
    voice.stream = _streams[cue]
    voice.volume_db = -6
    voice.max_distance = 1200
    if AudioServer.get_bus_index("SFX") >= 0:
        voice.bus = "SFX"
    add_child(voice)
    voice.top_level = true
    voice.global_position = world_position
    voice.finished.connect(voice.queue_free)
    voice.tree_exiting.connect(_retire_voice.bind(voice))
    _voices.append(voice)
    AUDIO.start_reserved_voice(ticket,voice)
    RETIREMENT.watch(voice)

func active_effect_count() -> int:
    return _effects.filter(func(effect): return is_instance_valid(effect) and not effect.is_queued_for_deletion()).size()


func _retire_voice(voice: AudioStreamPlayer2D) -> void:
    # Node deletion alone can leave the AudioServer playback holding its WAV
    # until a later mix tick, especially with accelerated headless physics.
    voice.stop()
    voice.stream = null


func _exit_tree() -> void:
    for voice in _voices:
        if is_instance_valid(voice):
            _retire_voice(voice)
    _voices.clear()
    _streams.clear()
