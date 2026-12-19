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

const VISUAL_STYLES := ["silk_starburst", "bell_ripple", "salt_prism", "needle_lance", "unblockable_warning"]
const SEAL_HERALDRY := {
    "unblockable": {"style": "silk_starburst", "primary": Color("e03040"), "accent": Color("f2c76b"), "dark": Color("5c0d17"), "spurs": 4, "stitches": 3},
    "crimson": {"style": "silk_starburst", "primary": Color("d62d3d"), "accent": Color("f0be6a"), "dark": Color("4e0b14"), "spurs": 4, "stitches": 3},
    "cleave": {"style": "silk_starburst", "primary": Color("cc2636"), "accent": Color("e8b25c"), "dark": Color("470a12"), "spurs": 6, "stitches": 4},
    "crosscut": {"style": "silk_starburst", "primary": Color("e33b4a"), "accent": Color("f5cf78"), "dark": Color("520e18"), "spurs": 8, "stitches": 3},
    "mender": {"style": "silk_starburst", "primary": Color("c94252"), "accent": Color("f5dca0"), "dark": Color("4a141d"), "spurs": 4, "stitches": 4},
    "bell": {"style": "bell_ripple", "primary": Color("cfa153"), "accent": Color("8fb89d"), "dark": Color("453118"), "spurs": 3, "stitches": 2},
    "ward": {"style": "bell_ripple", "primary": Color("d9b26a"), "accent": Color("a6c9b2"), "dark": Color("4a381e"), "spurs": 4, "stitches": 2},
    "shockwave": {"style": "bell_ripple", "primary": Color("bf8b40"), "accent": Color("f0cf7d"), "dark": Color("3d2912"), "spurs": 6, "stitches": 3},
    "lure": {"style": "bell_ripple", "primary": Color("dfc078"), "accent": Color("c87654"), "dark": Color("4f3b1e"), "spurs": 2, "stitches": 3},
    "shell": {"style": "bell_ripple", "primary": Color("b59b6d"), "accent": Color("84a694"), "dark": Color("393022"), "spurs": 5, "stitches": 2},
    "salt": {"style": "salt_prism", "primary": Color("cfdce3"), "accent": Color("82aab8"), "dark": Color("2a3c47"), "spurs": 4, "stitches": 2},
    "snare": {"style": "salt_prism", "primary": Color("b5ccd6"), "accent": Color("d45b63"), "dark": Color("293840"), "spurs": 6, "stitches": 4},
    "fog": {"style": "salt_prism", "primary": Color("b8c4c9"), "accent": Color("93adb8"), "dark": Color("2b353b"), "spurs": 3, "stitches": 3},
    "reflux": {"style": "salt_prism", "primary": Color("9bc0cf"), "accent": Color("e0bc72"), "dark": Color("223540"), "spurs": 5, "stitches": 3},
    "mine": {"style": "salt_prism", "primary": Color("d9c7a3"), "accent": Color("d9594c"), "dark": Color("403121"), "spurs": 6, "stitches": 2},
    "needle": {"style": "needle_lance", "primary": Color("e6dec8"), "accent": Color("d63242"), "dark": Color("3b312a"), "spurs": 2, "stitches": 4},
    "shard": {"style": "needle_lance", "primary": Color("dec8a4"), "accent": Color("e3654b"), "dark": Color("422c20"), "spurs": 4, "stitches": 3},
    "spur": {"style": "needle_lance", "primary": Color("d6cab2"), "accent": Color("e8b25c"), "dark": Color("3a3026"), "spurs": 3, "stitches": 4},
    "stride": {"style": "needle_lance", "primary": Color("ebe2cc"), "accent": Color("c94957"), "dark": Color("362d27"), "spurs": 2, "stitches": 5},
    "needlecase": {"style": "needle_lance", "primary": Color("d9cfb8"), "accent": Color("cfa153"), "dark": Color("382e24"), "spurs": 5, "stitches": 4},
}

static func style_for_action(id: String) -> String:
    var entry: Dictionary = SEAL_HERALDRY.get(id, {})
    return String(entry.get("style", "silk_starburst"))

static func heraldry_for_action(id: String) -> Dictionary:
    var entry: Dictionary = SEAL_HERALDRY.get(id, SEAL_HERALDRY["unblockable"])
    return entry.duplicate()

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

    func resolve_style() -> String:
        if visual_style != "silk_starburst" and VISUAL_STYLES.has(visual_style):
            return visual_style
        var spec: Dictionary = SEAL_HERALDRY.get(action_id, {})
        return String(spec.get("style", "silk_starburst"))

    func _process(delta: float) -> void:
        age += delta
        if age >= lifetime:
            queue_free()
            return
        var u := clampf(age / maxf(0.001, lifetime), 0.0, 1.0)
        modulate.a = (0.58 if subtle else 0.90) * (1.0 - pow(u, 1.6))
        queue_redraw()

    func _draw() -> void:
        if action_id != "unblockable" and not SEAL_HERALDRY.has(action_id):
            return
        var spec: Dictionary = SEAL_HERALDRY.get(action_id, SEAL_HERALDRY["unblockable"])
        var u := clampf(age / maxf(0.001, lifetime), 0.0, 1.0)
        var pulse := 1.0 if subtle else (1.0 + 0.10 * sin(u * PI * 3.0))
        var s := (1.16 if lethal else 1.0) * pulse * lerpf(0.86, 1.06, sin(minf(1.0, u * 2.2) * PI * 0.5))
        var dir_f := 1.0 if direction >= 0 else -1.0
        var tilt := dir_f * 0.14
        var fwd := Vector2.from_angle(tilt)
        var up := Vector2(-fwd.y, fwd.x)
        var dark: Color = spec["dark"]
        var primary: Color = (spec["primary"] as Color).darkened(0.14) if subtle else spec["primary"]
        var accent: Color = (spec["accent"] as Color).darkened(0.22) if subtle else spec["accent"]
        var ivory := Color(0.84, 0.78, 0.68, 0.78) if subtle else Color(1.0, 0.94, 0.80, 0.98)
        var spurs := int(spec["spurs"])
        var stitches := int(spec["stitches"])
        match resolve_style():
            "bell_ripple":
                _draw_bell_ripple(fwd, up, dir_f, tilt, s, u, primary, accent, dark, spurs)
            "salt_prism":
                _draw_salt_prism(fwd, up, dir_f, tilt, s, u, primary, accent, dark, spurs)
            "needle_lance":
                _draw_needle_lance(fwd, up, dir_f, s, u, primary, accent, dark, spurs)
            "unblockable_warning":
                _draw_unblockable_warning(fwd, up, dir_f, tilt, s, u, primary, accent, dark, spurs)
            _:
                _draw_silk_starburst(fwd, up, dir_f, tilt, s, primary, accent, dark, spurs)
        _draw_eyelet_and_tail(fwd, up, dir_f, s, u, primary, accent, dark, ivory, stitches)

    func _draw_silk_starburst(fwd: Vector2, up: Vector2, dir_f: float, tilt: float, s: float, primary: Color, accent: Color, dark: Color, spurs: int) -> void:
        draw_arc(Vector2.ZERO, 13.5 * s, 0.0, TAU, 24, Color(dark, 0.48), 2.2)
        draw_arc(Vector2.ZERO, 16.8 * s, tilt - 0.86, tilt + 0.86, 14, Color(accent, 0.72), 1.6)
        draw_arc(Vector2.ZERO, 16.8 * s, PI + tilt - 0.76, PI + tilt + 0.76, 14, Color(primary, 0.66), 1.4)
        var rf := 27.5 * s * dir_f
        var rb := -20.5 * s * dir_f
        var rv := 20.8 * s
        var w := 3.8 * s
        draw_colored_polygon(PackedVector2Array([fwd * (rf * 1.09), up * (w * 1.34), fwd * (rb * 1.09), -up * (w * 1.34)]), Color(dark, 0.88))
        draw_colored_polygon(PackedVector2Array([up * (rv * 1.09), fwd * (w * 1.28), -up * (rv * 1.09), -fwd * (w * 1.28)]), Color(dark, 0.88))
        draw_colored_polygon(PackedVector2Array([fwd * rf, up * w, fwd * rb, -up * w]), primary)
        draw_colored_polygon(PackedVector2Array([up * rv, fwd * (w * 0.92), -up * rv, -fwd * (w * 0.92)]), primary)
        var count := maxi(4, spurs)
        for i in range(count):
            var ang := tilt + PI * 0.25 + float(i) * (TAU / float(count))
            var axis := Vector2.from_angle(ang)
            var perp := Vector2(-axis.y, axis.x) * (1.75 * s)
            var d_len := (14.5 if (i % 2 == 0) else 11.8) * s
            draw_colored_polygon(PackedVector2Array([axis * d_len, perp, axis * 2.4, -perp]), accent)
        if lethal:
            var tip := fwd * (rf * 1.16)
            draw_colored_polygon(PackedVector2Array([tip, tip - fwd * (7.0 * s * dir_f) + up * (5.2 * s), tip - fwd * (4.2 * s * dir_f), tip - fwd * (7.0 * s * dir_f) - up * (5.2 * s)]), accent)

    func _draw_bell_ripple(fwd: Vector2, up: Vector2, dir_f: float, tilt: float, s: float, u: float, primary: Color, accent: Color, dark: Color, spurs: int) -> void:
        var expand := lerpf(0.82, 1.18, u)
        for ring in range(3):
            var r := (10.5 + float(ring) * 5.8) * s * expand
            var span_arc := 1.05 - float(ring) * 0.14
            var col := primary if ring == 1 else (accent if ring == 2 else Color(dark, 0.72))
            draw_arc(Vector2.ZERO, r, tilt - span_arc, tilt + span_arc, 14, col, 2.2 - float(ring) * 0.35)
            draw_arc(Vector2.ZERO, r, PI + tilt - span_arc, PI + tilt + span_arc, 14, Color(col, 0.74), 1.8 - float(ring) * 0.30)
        draw_colored_polygon(PackedVector2Array([fwd * (18.5 * s * dir_f), up * (9.5 * s), -fwd * (15.0 * s * dir_f), -up * (9.5 * s)]), Color(dark, 0.80))
        draw_colored_polygon(PackedVector2Array([fwd * (15.5 * s * dir_f), up * (7.2 * s), -fwd * (12.0 * s * dir_f), -up * (7.2 * s)]), primary)
        var notches := maxi(2, spurs)
        for i in range(notches):
            var ang := tilt + float(i) * (TAU / float(notches))
            var dir_v := Vector2.from_angle(ang)
            var perp := Vector2(-dir_v.y, dir_v.x) * (1.8 * s)
            draw_colored_polygon(PackedVector2Array([dir_v * (22.0 * s * expand), dir_v * (15.5 * s * expand) + perp, dir_v * (15.5 * s * expand) - perp]), accent)

    func _draw_salt_prism(fwd: Vector2, up: Vector2, dir_f: float, tilt: float, s: float, u: float, primary: Color, accent: Color, dark: Color, spurs: int) -> void:
        var hex := PackedVector2Array()
        var outer_r := 18.5 * s
        for i in range(6):
            var ang := tilt + float(i) * (TAU / 6.0)
            var stretch := 1.18 if (i % 3 == 0) else 0.90
            hex.append(Vector2.from_angle(ang) * (outer_r * stretch))
        draw_colored_polygon(hex, Color(dark, 0.76))
        draw_colored_polygon(PackedVector2Array([fwd * (21.0 * s * dir_f), up * (9.2 * s), -fwd * (17.5 * s * dir_f), -up * (9.2 * s)]), primary)
        draw_colored_polygon(PackedVector2Array([fwd * (15.0 * s * dir_f), up * (13.8 * s), -fwd * (11.0 * s * dir_f), -up * (13.8 * s)]), Color(accent, 0.82))
        var shards := maxi(3, spurs)
        var drift := lerpf(15.5, 23.0, u) * s
        for i in range(shards):
            var ang := tilt + 0.35 + float(i) * (TAU / float(shards))
            var axis := Vector2.from_angle(ang)
            var perp := Vector2(-axis.y, axis.x) * (2.0 * s)
            var base := axis * drift
            draw_colored_polygon(PackedVector2Array([base + axis * (5.5 * s), base + perp, base - axis * (3.0 * s), base - perp]), primary if (i % 2 == 0) else accent)

    func _draw_needle_lance(fwd: Vector2, up: Vector2, dir_f: float, s: float, u: float, primary: Color, accent: Color, dark: Color, spurs: int) -> void:
        var tip_x := lerpf(28.0, 34.0, u) * s * dir_f
        var tail_x := -22.0 * s * dir_f
        draw_colored_polygon(PackedVector2Array([fwd * (tip_x * 1.07), up * (4.8 * s), fwd * (tail_x * 1.05), -up * (4.8 * s)]), Color(dark, 0.88))
        draw_colored_polygon(PackedVector2Array([fwd * tip_x, up * (3.1 * s), fwd * tail_x, -up * (3.1 * s)]), primary)
        draw_colored_polygon(PackedVector2Array([fwd * (tip_x * 0.96), up * (1.2 * s), fwd * (tail_x * 0.4), Vector2.ZERO]), Color(1.0, 0.98, 0.92, 0.65 if not subtle else 0.36))
        var barb_count := mini(5, maxi(2, spurs))
        for i in range(barb_count):
            var bx := (-6.0 + float(i) * 4.2) * s * dir_f
            var spread := (7.5 + float(i % 2) * 3.0) * s
            draw_colored_polygon(PackedVector2Array([fwd * (bx + 4.5 * s * dir_f), fwd * bx + up * spread, fwd * (bx - 2.0 * s * dir_f), fwd * bx - up * spread]), Color(accent, 0.88))

    func _draw_unblockable_warning(fwd: Vector2, up: Vector2, dir_f: float, tilt: float, s: float, u: float, primary: Color, accent: Color, dark: Color, spurs: int) -> void:
        _draw_silk_starburst(fwd, up, dir_f, tilt, s * 1.06, primary, accent, dark, maxi(6, spurs))
        var halo_r := lerpf(19.5, 23.0, u) * s
        for q in range(4):
            var start_a := tilt + float(q) * (PI * 0.5) - 0.34
            draw_arc(Vector2.ZERO, halo_r, start_a, start_a + 0.68, 10, accent if (q % 2 == 0) else primary, 2.0)
        var fang := fwd * (24.0 * s * dir_f)
        draw_colored_polygon(PackedVector2Array([fang + fwd * (8.5 * s * dir_f), fang + up * (6.8 * s), fang + fwd * (3.2 * s * dir_f), fang - up * (6.8 * s)]), accent)

    func _draw_eyelet_and_tail(fwd: Vector2, up: Vector2, dir_f: float, s: float, u: float, primary: Color, accent: Color, dark: Color, ivory: Color, stitches: int) -> void:
        var tail_dir := -fwd * dir_f
        var tail_len := lerpf(16.0, 26.0, u) * s
        var wave := (0.0 if subtle else sin(u * PI * 4.0) * 2.2 * s)
        var p0 := tail_dir * (5.5 * s)
        var p1 := tail_dir * (tail_len * 0.55) + up * wave
        var p2 := tail_dir * tail_len - up * (wave * 0.6)
        draw_polyline(PackedVector2Array([p0, p1, p2]), Color(dark, 0.72), 2.8 * s)
        draw_polyline(PackedVector2Array([p0, p1, p2]), accent, 1.4 * s)
        var stitch_count := clampi(stitches, 2, 5)
        for i in range(stitch_count):
            var t := float(i + 1) / float(stitch_count + 1)
            var pt := p0.lerp(p2, t) + up * (wave * sin(t * PI))
            var tick := up * ((3.0 - t * 1.4) * s)
            draw_line(pt - tick, pt + tick, primary, 1.3 * s)
        var core_r := 4.8 * s
        draw_colored_polygon(PackedVector2Array([fwd * (core_r * 1.35), up * (core_r * 1.12), -fwd * (core_r * 1.18), -up * (core_r * 1.12)]), Color(dark, 0.90))
        draw_colored_polygon(PackedVector2Array([fwd * (core_r * 1.18), up * (core_r * 0.92), -fwd * (core_r * 1.02), -up * (core_r * 0.92)]), ivory)
        draw_colored_polygon(PackedVector2Array([fwd * (core_r * 0.62), up * (core_r * 0.28), -fwd * (core_r * 0.58), -up * (core_r * 0.28)]), Color(dark, 0.94))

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
