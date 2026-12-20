extends RefCounted
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const JOURNAL := preload("res://scripts/pilgrimage_cartography.gd")
const SURFACE := preload("res://scripts/survey_map_surface.gd")
const INK := preload("res://scripts/hand_drawn_map_room.gd")
const CARTOGRAPHY_ART_PATH := "res://scripts/ui_cartography_art.gd"
const KNOWLEDGE := preload("res://scripts/survey_map_knowledge.gd")
const STATE := preload("res://scripts/world_state.gd")
const DECORATIVE_MOTION := preload("res://scripts/decorative_motion.gd")
const COMPASS_PRICE := 15
const CHANT_BEACON_RANGE := KNOWLEDGE.CHANT_BEACON_RANGE


class CartographerPaperTrail extends Node2D:
    const GROUP := "cartographer_paper_trail"
    const VELLUM := Color("efe3c6")
    const VELLUM_SHADOW := Color("cbb792")
    const SALT_INK := Color("2b231c")
    const RULE_INK := Color("6e5943")
    const GOLD_DUST := Color("f2d580")

    var region_id: String = ""
    var seller_pos: Vector2 = Vector2.ZERO
    var seller_room_id: String = ""
    var trail_items: Array[Dictionary] = []
    var elapsed: float = 0.0
    var _motion := DECORATIVE_MOTION.new()
    var _last_owned: bool = false

    func _ready() -> void:
        add_to_group(GROUP)
        z_index = 2
        sync_ownership()

    func configure(level: Node, merchant: Area2D, reg_id: String, seller_data: Dictionary = {}) -> void:
        region_id = reg_id
        seller_pos = merchant.position
        seller_room_id = ""
        if level != null and level.has_method("_room_for_position"):
            seller_room_id = String(level._room_for_position(seller_pos).get("id", ""))
        _build_trail(level.config if (level != null and "config" in level and level.config is Dictionary) else {}, seller_data.get("paper_route", []))
        sync_ownership(level)
        queue_redraw()

    func trail_count() -> int:
        return trail_items.size()

    func max_trail_distance() -> float:
        var best := 0.0
        for item in trail_items:
            best = maxf(best, float(item.distance))
        return best

    func min_trail_distance() -> float:
        if trail_items.is_empty():
            return 0.0
        var best := INF
        for item in trail_items:
            best = minf(best, float(item.distance))
        return best if is_finite(best) else 0.0

    func sync_ownership(explicit_host: Node = null) -> bool:
        var host := explicit_host if is_instance_valid(explicit_host) else LEVEL_HOST.of(self)
        var owned := false
        if is_instance_valid(host) and "story_flags" in host and host.story_flags is Dictionary and not region_id.is_empty():
            owned = JOURNAL.owned(host.story_flags, region_id)
        _last_owned = owned
        visible = not owned
        if is_inside_tree():
            set_process(not owned and is_visible_in_tree())
        return not owned

    func _build_trail(config: Dictionary, paper_route: Variant = []) -> void:
        trail_items.clear()
        var authored := _authored_trail(config, paper_route)
        if not authored.is_empty():
            _emit_trail(authored, true)
            return
        var preferred_rooms := {}
        if not seller_room_id.is_empty():
            preferred_rooms[seller_room_id] = true
            for conn in config.get("connections", []):
                if not (conn is Dictionary):
                    continue
                var a := String(conn.get("from", ""))
                var b := String(conn.get("to", ""))
                if a == seller_room_id and not b.is_empty():
                    preferred_rooms[b] = true
                elif b == seller_room_id and not a.is_empty():
                    preferred_rooms[a] = true
        var candidates: Array[Vector2] = []
        var secondary: Array[Vector2] = []
        for plat in config.get("platforms", []):
            if not (plat is Dictionary):
                continue
            if String(plat.get("collision_role", "")) == "no_collision":
                continue
            var raw: Variant = plat.get("rect", [])
            if not (raw is Array) or raw.size() < 4:
                continue
            var rx := float(raw[0])
            var ry := float(raw[1])
            var rw := float(raw[2])
            if rw < 36.0:
                continue
            var x := rx + 26.0
            while x <= rx + rw - 26.0:
                var pt := Vector2(x, ry - 4.0)
                var d := pt.distance_to(seller_pos)
                if d >= 72.0 and d <= CHANT_BEACON_RANGE - 24.0:
                    var room_id := _owner_room_id(config, pt)
                    if preferred_rooms.is_empty() or preferred_rooms.has(room_id):
                        candidates.append(pt)
                    else:
                        secondary.append(pt)
                x += 120.0
        for terr in config.get("terrain", []):
            if not (terr is Dictionary):
                continue
            var surf: Variant = terr.get("surface", [])
            if not (surf is Array) or surf.size() < 2:
                continue
            for idx in range(surf.size() - 1):
                var p0_raw: Variant = surf[idx]
                var p1_raw: Variant = surf[idx + 1]
                if not (p0_raw is Array and p1_raw is Array and p0_raw.size() >= 2 and p1_raw.size() >= 2):
                    continue
                var p0 := Vector2(float(p0_raw[0]), float(p0_raw[1]))
                var p1 := Vector2(float(p1_raw[0]), float(p1_raw[1]))
                var seg_len := p0.distance_to(p1)
                if seg_len < 40.0 or absf(p1.y - p0.y) > absf(p1.x - p0.x) * 0.85:
                    continue
                var steps := maxi(1, int(seg_len / 135.0))
                for s in range(steps + 1):
                    var pt := p0.lerp(p1, float(s) / float(maxi(1, steps))) + Vector2(0.0, -4.0)
                    var d := pt.distance_to(seller_pos)
                    if d >= 72.0 and d <= CHANT_BEACON_RANGE - 24.0:
                        var room_id := _owner_room_id(config, pt)
                        if preferred_rooms.is_empty() or preferred_rooms.has(room_id):
                            candidates.append(pt)
                        else:
                            secondary.append(pt)
        candidates.append_array(secondary)
        candidates.sort_custom(func(a: Vector2, b: Vector2) -> bool:
            return a.distance_squared_to(seller_pos) > b.distance_squared_to(seller_pos))
        var chosen: Array[Vector2] = []
        for pt in candidates:
            var too_close := false
            for existing in chosen:
                if existing.distance_to(pt) < 96.0:
                    too_close = true
                    break
            if not too_close:
                chosen.append(pt)
                if chosen.size() >= 10:
                    break
        if chosen.size() < 6:
            var fallback_dir := -1.0 if seller_pos.x > 900.0 else 1.0
            for idx in range(chosen.size(), 8):
                var dist := 120.0 + float(idx) * 95.0
                chosen.append(seller_pos + Vector2(fallback_dir * dist, sin(float(idx) * 0.8) * 10.0))
        chosen.sort_custom(func(a: Vector2, b: Vector2) -> bool:
            return a.distance_squared_to(seller_pos) > b.distance_squared_to(seller_pos))
        _emit_trail(chosen, false)

    # The seller can author a sequence on existing public floor supports.
    # Resolve x against the live support so edits to its height stay in sync.
    func _authored_trail(config: Dictionary, route: Variant) -> Array[Vector2]:
        var points: Array[Vector2] = []
        if not route is Array or route.size() < 6 or route.size() > 10:
            return points
        var platforms := {}
        for platform in config.get("platforms", []):
            if platform is Dictionary and String(platform.get("collision_role", "")) == "floor":
                platforms[String(platform.get("id", ""))] = platform
        var public_rooms := {}
        for room in config.get("map_rooms", []):
            if room is Dictionary and KNOWLEDGE.public_room(room):
                public_rooms[String(room.get("id", ""))] = true
        for waypoint in route:
            if not waypoint is Dictionary or not (waypoint.get("x") is int or waypoint.get("x") is float):
                return []
            var support: Dictionary = platforms.get(String(waypoint.get("support", "")), {})
            var rect: Variant = support.get("rect", [])
            if not rect is Array or rect.size() < 4:
                return []
            var x := float(waypoint.x)
            if not is_finite(x) or x < float(rect[0]) + 4.0 or x > float(rect[0]) + float(rect[2]) - 4.0:
                return []
            var pt := Vector2(x, float(rect[1]) - 4.0)
            var dist := pt.distance_to(seller_pos)
            if not pt.is_finite() or dist < 72.0 or dist > CHANT_BEACON_RANGE - 24.0 or not public_rooms.has(_owner_room_id(config, pt)):
                return []
            for prior in points:
                if prior.distance_to(pt) < 96.0:
                    return []
            points.append(pt)
        return points

    func _emit_trail(chosen: Array[Vector2], follow_route: bool) -> void:
        var rng := RandomNumberGenerator.new()
        rng.seed = hash("paper_trail:" + region_id)
        for i in chosen.size():
            var wp: Vector2 = chosen[i]
            var to_seller := seller_pos - wp
            var dist := to_seller.length()
            var dir := to_seller / maxf(0.001, dist)
            if follow_route and i + 1 < chosen.size():
                dir = (chosen[i + 1] - wp).normalized()
            trail_items.append({
                "offset": wp - position,
                "world_pos": wp,
                "distance": dist,
                "dir": dir,
                "tilt": rng.randf_range(-0.28, 0.28),
                "phase": float(i) * 0.63,
            })

    func _owner_room_id(config: Dictionary, pt: Vector2) -> String:
        for room in config.get("map_rooms", []):
            if not (room is Dictionary):
                continue
            var raw: Variant = room.get("layout_rect", room.get("play_rect", []))
            if raw is Array and raw.size() >= 4:
                if Rect2(float(raw[0]), float(raw[1]), float(raw[2]), float(raw[3])).has_point(pt):
                    return String(room.get("id", ""))
        return ""

    func _process(delta: float) -> void:
        var host := LEVEL_HOST.of(self)
        if is_instance_valid(host) and "story_flags" in host and host.story_flags is Dictionary:
            var owned := JOURNAL.owned(host.story_flags, region_id)
            if owned != _last_owned:
                sync_ownership(host)
                if owned:
                    return
        if not _motion.step(self, delta):
            return
        elapsed = fposmod(_motion.elapsed, 3600.0)
        queue_redraw()

    static var _trail_art_present := -1

    static func _trail_art() -> Variant:
        if _trail_art_present == -1:
            _trail_art_present = 1 if ResourceLoader.exists(CARTOGRAPHY_ART_PATH) else 0
        if _trail_art_present == 0:
            return null
        return load(CARTOGRAPHY_ART_PATH)

    func _draw() -> void:
        if _last_owned or trail_items.is_empty():
            return
        var motion_on := DECORATIVE_MOTION.enabled
        var art: Variant = _trail_art()
        var parchment_tex: Texture2D = art.room_parchment_sheet() if art != null else null
        var parchment_src: Rect2 = art.ROOM_TILE_RECTS["parchment"] if art != null else Rect2()
        var paper_tint: Color = art.chapter_room_tint(region_id, "light_vellum_explored") if art != null else Color.WHITE
        var scrap_tint := Color(lerpf(0.92, paper_tint.r + 0.14, 0.35), lerpf(0.88, paper_tint.g + 0.12, 0.35), lerpf(0.80, paper_tint.b + 0.10, 0.35), 0.94)
        for item in trail_items:
            var center: Vector2 = item.offset
            var dir: Vector2 = item.dir
            var tilt := float(item.tilt)
            var pulse := 0.82 + 0.18 * sin(elapsed * 2.3 + float(item.phase)) if motion_on else 0.86
            if parchment_tex != null:
                draw_set_transform(center + Vector2(0.0, 1.2), tilt, Vector2.ONE)
                draw_texture_rect_region(parchment_tex, Rect2(-10.5, -7.0, 21.0, 14.0), parchment_src, Color(0.10, 0.08, 0.06, 0.42))
                draw_set_transform(center + Vector2(0.0, -1.0), tilt, Vector2.ONE)
                draw_texture_rect_region(parchment_tex, Rect2(-10.5, -7.0, 21.0, 14.0), parchment_src, scrap_tint)
                draw_line(Vector2(-5.5, -1.8), Vector2(5.2, -2.0), Color(RULE_INK, 0.65), 1.0)
                draw_line(Vector2(-4.5, 1.5), Vector2(3.5, 1.2), Color(RULE_INK, 0.56), 1.0)
                draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
            else:
                draw_set_transform(center, tilt, Vector2.ONE)
                var sheet := PackedVector2Array([
                    Vector2(-9.5, -6.0),
                    Vector2(8.5, -6.5),
                    Vector2(10.0, 4.5),
                    Vector2(-8.0, 6.0),
                ])
                draw_colored_polygon(sheet, Color(VELLUM_SHADOW, 0.45))
                draw_set_transform(center + Vector2(0.0, -1.2), tilt, Vector2.ONE)
                draw_colored_polygon(sheet, Color(VELLUM, 0.92))
                draw_polyline(PackedVector2Array([sheet[0], sheet[1], sheet[2], sheet[3], sheet[0]]), Color(SALT_INK, 0.78), 1.3, true)
                draw_line(Vector2(-5.5, -2.0), Vector2(5.5, -2.2), Color(RULE_INK, 0.72), 1.1, true)
                draw_line(Vector2(-4.5, 1.5), Vector2(3.5, 1.2), Color(RULE_INK, 0.62), 1.0, true)
                draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
            var normal := Vector2(-dir.y, dir.x)
            for step_i in 3:
                var step_pos := center + dir * (13.0 + float(step_i) * 9.5) + normal * (2.6 if step_i % 2 == 0 else -2.6)
                draw_circle(step_pos, 1.9, Color(GOLD_DUST, 0.66 * pulse))
            if motion_on:
                var lift := fmod(elapsed * 0.45 + float(item.phase), 1.0)
                var speck := center + dir * (8.0 + lift * 16.0) + Vector2(0.0, -4.0 - lift * 14.0)
                draw_circle(speck, 1.5, Color(GOLD_DUST, 0.72 * (1.0 - lift)))


class CartographerChantBeacon extends Node2D:
    const GROUP := "cartographer_chant_beacon"
    const SAMPLE_RATE := 22050
    const DURATION_S := 0.42
    const CHANT_INTERVAL_S := 3.6
    const RING_GOLD := Color("f3d88b")
    const RING_IVORY := Color("f7eed7")
    const INK_ACCENT := Color("cfa65c")

    static var _chant_pcm: PackedByteArray = PackedByteArray()

    var region_id: String = ""
    var seller_room_id: String = ""
    var chant_pitch: float = 1.0
    var merchant_ref: WeakRef
    var is_singing_active: bool = false
    var current_distance: float = INF
    var current_strength: float = 0.0
    var current_band: String = "silent"
    var listener_offset: Vector2 = Vector2.ZERO
    var chant_pulse_count: int = 0
    var chant_cooldown: float = 0.20
    var elapsed: float = 0.0
    var _motion := DECORATIVE_MOTION.new()
    var _voice: AudioStreamPlayer2D

    static func _ensure_chant_pcm() -> PackedByteArray:
        if not _chant_pcm.is_empty():
            return _chant_pcm
        var frames := int(round(SAMPLE_RATE * DURATION_S))
        var pcm := PackedByteArray()
        pcm.resize(frames * 2)
        for i in frames:
            var t := float(i) / float(SAMPLE_RATE)
            var u := float(i) / float(maxi(1, frames - 1))
            var note_freq := 392.0 if u < 0.34 else (493.88 if u < 0.68 else 587.33)
            var local_u := fmod(u * 3.0, 1.0) if u < 0.999 else 1.0
            var note_env := sin(PI * clampf(local_u, 0.0, 1.0))
            var phrase_env := sin(PI * u)
            var vibrato := 1.0 + 0.008 * sin(TAU * 6.2 * t)
            var phase := TAU * note_freq * vibrato * t
            var tone := sin(phase) * 0.64 + sin(phase * 2.0) * 0.24 + sin(phase * 3.0) * 0.09
            var sample := clampf(tone * (0.35 + 0.65 * note_env) * phrase_env * 0.36, -1.0, 1.0)
            pcm.encode_s16(i * 2, int(round(sample * 32767.0)))
        _chant_pcm = pcm
        return _chant_pcm

    static func build_chant_stream() -> AudioStreamWAV:
        var wav := AudioStreamWAV.new()
        wav.format = AudioStreamWAV.FORMAT_16_BITS
        wav.mix_rate = SAMPLE_RATE
        wav.data = _ensure_chant_pcm()
        return wav

    func _ready() -> void:
        add_to_group(GROUP)
        z_index = 9
        _ensure_voice()
        refresh_beacon_state()

    func _exit_tree() -> void:
        _silence_voice()

    func configure(level: Node, merchant: Area2D, reg_id: String, seller_data: Dictionary) -> void:
        region_id = reg_id
        merchant_ref = weakref(merchant) if is_instance_valid(merchant) else null
        position = merchant.position if is_instance_valid(merchant) else position
        chant_pitch = clampf(float(seller_data.get("chant_pitch", 1.0)), 0.75, 1.45)
        seller_room_id = ""
        if level != null and level.has_method("_room_for_position"):
            seller_room_id = String(level._room_for_position(position).get("id", ""))
        _ensure_voice()
        refresh_beacon_state(level)
        queue_redraw()

    func _ensure_voice() -> void:
        if _voice == null or not is_instance_valid(_voice):
            _voice = get_node_or_null("CartographerChantVoice") as AudioStreamPlayer2D
        if _voice == null:
            _voice = AudioStreamPlayer2D.new()
            _voice.name = "CartographerChantVoice"
            _voice.max_distance = CHANT_BEACON_RANGE
            _voice.attenuation = 1.35
            _voice.bus = "SFXWorld" if AudioServer.get_bus_index("SFXWorld") != -1 else "SFX"
            add_child(_voice)

    func _silence_voice() -> void:
        if is_instance_valid(_voice):
            if ResourceLoader.exists("res://scripts/audio_retirement.gd"):
                var audio_ret: Variant = load("res://scripts/audio_retirement.gd")
                if audio_ret != null:
                    audio_ret.watch_player(_voice)
            _voice.stop()
            _voice.stream = null

    func refresh_beacon_state(explicit_host: Node = null) -> Dictionary:
        var host := explicit_host if is_instance_valid(explicit_host) else LEVEL_HOST.of(self)
        if not is_instance_valid(host):
            is_singing_active = false
            current_distance = INF
            current_strength = 0.0
            current_band = "silent"
            _silence_voice()
            return {"active": false, "owned": false, "distance": INF, "max_range": CHANT_BEACON_RANGE, "in_range": false, "in_seller_room": false, "strength": 0.0, "direction": Vector2.ZERO, "band": "silent"}
        var merchant: Area2D = merchant_ref.get_ref() as Area2D if merchant_ref != null else null
        if is_instance_valid(merchant):
            position = merchant.position
        var flags: Dictionary = host.story_flags if ("story_flags" in host and host.story_flags is Dictionary) else {}
        var player_node: Node2D = host.get("player") as Node2D
        var player_pos := player_node.global_position if is_instance_valid(player_node) else Vector2.INF
        var seller_world := global_position if is_inside_tree() else position
        var current_room := String(host.get("current_room_id")) if host.get("current_room_id") != null else ""
        if current_room.is_empty() and is_instance_valid(player_node) and host.has_method("_room_for_position"):
            current_room = String(host._room_for_position(player_node.position).get("id", ""))
        var in_room := not seller_room_id.is_empty() and current_room == seller_room_id
        var status := KNOWLEDGE.chant_proximity(player_pos, seller_world, flags, region_id, in_room, CHANT_BEACON_RANGE)
        var was_active := is_singing_active
        is_singing_active = bool(status.active)
        current_distance = float(status.distance)
        current_strength = float(status.strength)
        current_band = String(status.band)
        listener_offset = (player_pos - seller_world) if (player_pos.is_finite() and seller_world.is_finite()) else Vector2.ZERO
        if not is_singing_active:
            _silence_voice()
        if was_active != is_singing_active:
            queue_redraw()
        return status

    func step_beacon(delta: float, allow_audio: bool = true) -> void:
        if not is_finite(delta) or delta <= 0.0:
            return
        var host := LEVEL_HOST.of(self)
        refresh_beacon_state(host)
        if not is_singing_active:
            chant_cooldown = minf(chant_cooldown, 0.35)
            return
        var overlay_open := false
        var player_locked := false
        var player_dead := false
        if is_instance_valid(host):
            var ov: Variant = host.get("active_overlay")
            overlay_open = (ov is String and not ov.is_empty()) or host.get("world_loading") == true or host.get("chapter_transitioning") == true
            var p: Variant = host.get("player")
            if is_instance_valid(p):
                player_locked = p.get("ui_input_locked") == true
                player_dead = p.get("hp") is int and int(p.get("hp")) <= 0
        if overlay_open or player_locked or player_dead:
            _silence_voice()
            return
        if DECORATIVE_MOTION.enabled:
            elapsed = fposmod(elapsed + minf(delta, 0.1), 3600.0)
            queue_redraw()
        chant_cooldown -= minf(delta, 0.25)
        if chant_cooldown <= 0.0:
            chant_cooldown = CHANT_INTERVAL_S
            chant_pulse_count += 1
            if allow_audio:
                _play_spatial_chant(host)

    func _play_spatial_chant(host: Node) -> void:
        if not is_inside_tree() or not is_instance_valid(_voice):
            return
        if is_instance_valid(host) and not host.is_processing():
            return
        var master_idx := AudioServer.get_bus_index("Master")
        if master_idx >= 0 and AudioServer.is_bus_mute(master_idx):
            return
        _voice.bus = "SFXWorld" if AudioServer.get_bus_index("SFXWorld") != -1 else "SFX"
        _voice.pitch_scale = chant_pitch
        _voice.volume_db = lerpf(-23.5, -11.5, clampf(current_strength, 0.0, 1.0))
        _voice.stream = build_chant_stream()
        var audio_dir: Variant = load("res://scripts/audio_director.gd") if ResourceLoader.exists("res://scripts/audio_director.gd") else null
        var director: Variant = audio_dir.instance if audio_dir != null else null
        if is_instance_valid(director):
            if director.get_user_volume("master") <= 0.0 or director.get_user_volume("sfx") <= 0.0:
                _voice.stream = null
                return
            var ticket: int = int(audio_dir.reserve_voice("cartographer_chant_" + region_id, 2, 1800, 1))
            if ticket == 0:
                _voice.stream = null
                return
            if not bool(audio_dir.start_reserved_voice(ticket, _voice, true)):
                _voice.stream = null
                return
        else:
            _voice.play()

    func _process(delta: float) -> void:
        var host := LEVEL_HOST.of(self)
        var allow_audio := is_instance_valid(host) and host.is_processing()
        step_beacon(delta, allow_audio)

    func _draw() -> void:
        if not is_singing_active:
            return
        var motion_on := DECORATIVE_MOTION.enabled
        var base_alpha := clampf(0.28 + current_strength * 0.56, 0.24, 0.86)
        var center := Vector2(0.0, -34.0)
        if not motion_on:
            draw_arc(center, 28.0, -PI * 0.82, -PI * 0.18, 20, Color(RING_GOLD, base_alpha * 0.72), 1.8, true)
            draw_arc(center, 42.0, -PI * 0.72, -PI * 0.28, 20, Color(RING_IVORY, base_alpha * 0.45), 1.3, true)
            return
        for ring_i in 3:
            var phase := fmod(elapsed * 0.52 + float(ring_i) * 0.333, 1.0)
            var radius := lerpf(18.0, 96.0, phase)
            var ring_alpha := sin(PI * phase) * base_alpha
            draw_arc(center, radius, -PI * 0.88, -PI * 0.12, 24, Color(RING_GOLD, ring_alpha), lerpf(2.4, 1.0, phase), true)
            draw_arc(center, radius * 0.92, PI * 0.18, PI * 0.82, 18, Color(RING_IVORY, ring_alpha * 0.55), 1.1, true)
        for note_i in 3:
            var np := fmod(elapsed * 0.42 + float(note_i) * 0.33, 1.0)
            var note_pos := center + Vector2(sin(elapsed * 1.6 + float(note_i) * 2.1) * (16.0 + np * 24.0), -10.0 - np * 42.0)
            var na := sin(PI * np) * base_alpha * 0.88
            draw_circle(note_pos, 2.4, Color(RING_GOLD, na))
            draw_line(note_pos + Vector2(2.0, 0.0), note_pos + Vector2(2.0, -8.5), Color(RING_IVORY, na), 1.3, true)
            draw_line(note_pos + Vector2(2.0, -8.5), note_pos + Vector2(6.0, -6.5), Color(RING_GOLD, na), 1.3, true)
        var dist := listener_offset.length()
        if dist > 140.0 and dist <= CHANT_BEACON_RANGE:
            var toward_seller := (-listener_offset / dist)
            var guide_origin := listener_offset + Vector2(0.0, -38.0) + toward_seller * 64.0
            var angle := toward_seller.angle()
            var pulse := 0.55 + 0.45 * sin(elapsed * 3.1)
            draw_arc(guide_origin, 18.0, angle - 0.62, angle + 0.62, 16, Color(RING_GOLD, base_alpha * 0.72 * pulse), 2.0, true)
            draw_arc(guide_origin, 26.0, angle - 0.45, angle + 0.45, 14, Color(INK_ACCENT, base_alpha * 0.48 * pulse), 1.3, true)


class SurveyDraftLinks extends Control:
    static var _links_art_present := -1
    var links: Array[Dictionary] = []

    static func _links_art() -> Variant:
        if _links_art_present == -1:
            _links_art_present = 1 if ResourceLoader.exists(CARTOGRAPHY_ART_PATH) else 0
        if _links_art_present == 0:
            return null
        return load(CARTOGRAPHY_ART_PATH)

    func _init() -> void:
        mouse_filter = Control.MOUSE_FILTER_IGNORE

    func _draw() -> void:
        var sep := Color(SURFACE.INK, 0.34)
        var gold_faint := Color(SURFACE.GOLD, 0.32)
        for link in links:
            var a: Vector2 = link.from_point
            var b: Vector2 = link.to_point
            var span := a.distance_to(b)
            if span < 2.0:
                continue
            var dir := (b - a) / span
            var steps := maxi(1, int(span / 10.0))
            for s in steps:
                if s % 2 == 1 and bool(link.get("is_shortcut", false)):
                    continue
                var t0 := float(s) / float(steps)
                var t1 := minf(1.0, (float(s) + 0.62) / float(steps))
                draw_line(a.lerp(b, t0), a.lerp(b, t1), gold_faint if bool(link.get("is_shortcut", false)) else sep, 1.6, true)
            var normal := Vector2(-dir.y, dir.x) * 3.2
            draw_line(a - normal, a + normal, sep, 1.4, true)
            draw_line(b - normal, b + normal, sep, 1.4, true)
        if size.x > 180.0 and size.y > 140.0:
            var rose := Vector2(size.x - 54.0, 48.0)
            var art: Variant = _links_art()
            if art == null or not bool(art.draw_compass_rose(self, rose, 18.0, Color(0.95, 0.90, 0.80, 0.30))):
                draw_arc(rose, 14.0, 0.0, TAU, 24, Color(SURFACE.INK, 0.22), 1.2, true)
                draw_line(rose + Vector2(0.0, -19.0), rose + Vector2(0.0, 19.0), Color(SURFACE.INK, 0.26), 1.2, true)
                draw_line(rose + Vector2(-17.0, 0.0), rose + Vector2(17.0, 0.0), Color(SURFACE.INK, 0.22), 1.1, true)
                draw_colored_polygon(PackedVector2Array([
                    rose + Vector2(0.0, -19.0),
                    rose + Vector2(-3.5, -9.0),
                    rose + Vector2(3.5, -9.0),
                ]), Color(SURFACE.GOLD, 0.38))
static func setup(level: Node) -> void:
    var sellers: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/cartography_sellers.json"))
    var seller: Dictionary=sellers.get(String(level.config.id),{})
    var area:=LEVEL_HOST.find(level, NodePath(String(seller.get("npc_id","")))) as Area2D
    if area==null:push_error("Missing authored map NPC for "+String(level.config.id));return
    area.set_meta("map_seller_region",String(level.config.id));area.set_meta("map_seller_data",seller.duplicate(true))
    area.set_meta("interaction_label",String(area.get_meta("label","地图NPC"))+" · 交谈 / 购买本区地图")
    var dialog:=ConfirmationDialog.new();dialog.name="MapPurchaseDialog"
    dialog.theme=level.ui_shell.theme.duplicate()
    dialog.theme.set_font("title_font","Window",preload("res://assets/fonts/GlobalTypeface.otf"))
    var frame:=StyleBoxFlat.new();frame.bg_color=Color("18252c");frame.border_color=Color("bda176");frame.set_border_width_all(2)
    dialog.theme.set_stylebox("panel","AcceptDialog",frame)
    dialog.get_label().autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;dialog.get_label().custom_minimum_size=Vector2(450,160)
    LEVEL_HOST.region_parent(level).add_child(dialog);dialog.dialog_hide_on_ok=false
    dialog.title=String(area.get_meta("label","地图NPC"))+" · 地图与工具"
    # Assign the resting text in-tree (shaping outside it costs ~4 ms per string);
    # opening the shop replaces it with the live quote.
    dialog.dialog_text=String(seller.get("note",""))+"\n\n本区地图：%d枚松脂碎钱" % seller_price(seller)
    dialog.cancel_button_text="暂不购买"
    var talk:=dialog.add_button("交谈",true,"talk");talk.name="MapSellerTalk"
    var quill:=dialog.add_button("盐墨绘针",false,"quill");quill.name="MapSellerQuill"
    var compass:=dialog.add_button("钟骨罗盘",false,"compass");compass.name="MapSellerCompass"
    var host: WeakRef=weakref(level);var merchant: WeakRef=weakref(area)
    dialog.custom_action.connect(_shop_custom_action.bind(host,merchant))
    dialog.confirmed.connect(_shop_confirm.bind(host,merchant))
    dialog.canceled.connect(func():
        var owner=host.get_ref()
        if is_instance_valid(owner):owner._close_overlays())
    if level.ui_shell.has_method("register_text_entry_window"):level.ui_shell.register_text_entry_window(dialog)
    var region_parent := LEVEL_HOST.region_parent(level)
    var trail := region_parent.get_node_or_null("CartographerPaperTrail") as CartographerPaperTrail
    if trail == null:
        trail = CartographerPaperTrail.new()
        trail.name = "CartographerPaperTrail"
        region_parent.add_child(trail)
    trail.configure(level, area, String(level.config.id), seller)
    var beacon := region_parent.get_node_or_null("CartographerChantBeacon") as CartographerChantBeacon
    if beacon == null:
        beacon = CartographerChantBeacon.new()
        beacon.name = "CartographerChantBeacon"
        region_parent.add_child(beacon)
    beacon.configure(level, area, String(level.config.id), seller)

static func _merchant_valid(level: Node, area: Area2D) -> bool:
    if not is_instance_valid(level) or not is_instance_valid(area) or not level.world_mode or level.world_loading or level.chapter_transitioning or level.player==null:return false
    if not area.is_inside_tree() or area.is_queued_for_deletion() or not area.is_visible_in_tree() or not LEVEL_HOST.owns(level, area):return false
    if level.player.hp<=0 or level.player.death_timer>0 or area.global_position.distance_to(level.player.global_position)>150:return false
    var seller: Dictionary=area.get_meta("map_seller_data",{})
    return String(area.get_meta("map_seller_region",""))==String(level.config.id) and String(seller.get("npc_id",""))==String(area.name) and LEVEL_HOST.find(level, NodePath(String(area.name)))==area

static func tool_price(kind: String) -> int:
    return JOURNAL.QUILL_PRICE if kind=="quill" else COMPASS_PRICE
static func owns_tool(level: Node, kind: String) -> bool:
    if kind=="quill":return JOURNAL.has_quill(level.story_flags)
    return level.build_system!=null and level.build_system.state.unlocked_passives.has("compass")

static func quote_purchase(level: Node, area: Area2D, kind: String="map") -> Dictionary:
    var failure: Dictionary={"ok":false,"reason":"请靠近本区地图NPC购买。"}
    if not _merchant_valid(level,area):return failure
    if level.world_save_blocked:return {"ok":false,"reason":"归途记录暂不可写，尚不能购买。"}
    if kind not in ["map","quill","compass"]:return {"ok":false,"reason":"没有这件商品。"}
    var flags: Dictionary=level.story_flags.duplicate(true)
    var region:=String(level.config.id)
    var owned:=JOURNAL.owned(flags,region) if kind=="map" else owns_tool(level,kind)
    if owned:return {"ok":false,"reason":"已经有了这件商品。"}
    var value: Variant=area.get_meta("map_seller_data",{}).get("price",JOURNAL.PRICE) if kind=="map" else tool_price(kind)
    if not STATE._whole(value) or int(value)<=0:return {"ok":false,"reason":"这件商品价格无效，暂不出售。"}
    var price:=int(value)
    if level.currency_count<price:return {"ok":false,"reason":"需要%d枚松脂碎钱。" % price,"price":price}
    if kind=="map":
        var result:=JOURNAL.purchase(flags,region,level.currency_count,price)
        if not result.ok:return result
    elif kind=="quill":JOURNAL.grant_quill(flags)
    else:flags["charm_compass_found"]=true
    var plan: Dictionary=level._prepare_inventory_progress({},flags,level.currency_count-price)
    if not plan.ok:return plan
    var title: String={"map":"本区底图","quill":"盐墨绘针","compass":"钟骨罗盘"}[kind]
    var hint: String={"map":"底图不会揭开秘密或自动补绘。","quill":"安坐钟龛时补绘途中笔记。","compass":"装入行旅铭饰槽后显示位置；购买不会自动装备。"}[kind]
    var trunk := seller_trunk_hint(area.get_meta("map_seller_data", {}), level.config) if kind == "map" else ""
    var fingerprint:=var_to_str([kind,price,level.currency_count,owned,JOURNAL.has_quill(level.story_flags),level.build_system.state.unlocked_passives.has("compass"),region,area.get_instance_id()]).sha256_text()
    return {"ok":true,"kind":kind,"price":price,"plan":plan,"fingerprint":fingerprint,"title":title,"trunk_hint":trunk,"reason":"收好"+title+"。"+hint,"summary":"%s：%d枚松脂碎钱\n当前%d枚 → 购买后%d枚\n%s\n确认后记录；保存失败不扣钱、不授予。" % [title,price,level.currency_count,level.currency_count-price,hint]}

static func open_shop(level: Node, area: Area2D, kind: String="map") -> void:
    if not _merchant_valid(level,area):return
    level._close_overlays();level.active_overlay="cartographer";level._sync_ui_input_lock()
    var dialog: ConfirmationDialog=LEVEL_HOST.find(level, "MapPurchaseDialog")
    var quote:=quote_purchase(level,area,kind)
    dialog.set_meta("purchase_kind",kind);dialog.set_meta("purchase_fingerprint",String(quote.get("fingerprint","")))
    var seller_meta: Dictionary=area.get_meta("map_seller_data",{})
    var note:=String(seller_meta.get("note",""))
    var trunk:=seller_trunk_hint(seller_meta,level.config) if kind=="map" else ""
    var header:=note+("\n"+trunk if not trunk.is_empty() else "")
    dialog.dialog_text=header+"\n\n"+String(quote.get("summary",quote.get("reason","暂不可购买。")))
    dialog.ok_button_text="确认购买"+String({"map":"底图","quill":"绘针","compass":"罗盘"}.get(kind,""))
    dialog.get_ok_button().disabled=not quote.get("ok",false)
    for tool in ["quill","compass"]:
        var button:=dialog.find_child("MapSeller"+tool.capitalize(),true,false) as Button
        button.visible=not owns_tool(level,tool)
        button.text=("盐墨绘针" if tool=="quill" else "钟骨罗盘")+" · %d枚" % tool_price(tool)
        button.disabled=not quote_purchase(level,area,tool).get("ok",false)
        button.tooltip_text="先查看报价，再确认购买。"
    dialog.popup_centered(Vector2i(560,300));dialog.get_cancel_button().grab_focus()

static func _shop_custom_action(action: String, host: WeakRef, merchant: WeakRef) -> void:
    var level=host.get_ref();var area=merchant.get_ref()
    if not is_instance_valid(level) or not is_instance_valid(area):return
    if action=="talk":level._close_overlays();level._talk_to_npc(area)
    elif action in ["quill","compass"]:open_shop(level,area,action)

static func _shop_confirm(host: WeakRef, merchant: WeakRef) -> void:
    var level=host.get_ref();var area=merchant.get_ref()
    if not is_instance_valid(level) or not is_instance_valid(area):return
    var dialog:=LEVEL_HOST.find(level, "MapPurchaseDialog") as ConfirmationDialog
    if dialog==null or not dialog.visible:return
    var kind:=String(dialog.get_meta("purchase_kind","map"))
    var fresh:=quote_purchase(level,area,kind)
    if not fresh.get("ok",false):dialog.dialog_text=String(fresh.get("reason","暂不可购买。"));dialog.get_ok_button().disabled=true;return
    if String(fresh.fingerprint)!=String(dialog.get_meta("purchase_fingerprint","")):
        open_shop(level,area,kind);dialog.dialog_text="条件或价格已变化，请重新核对后再次确认。\n"+dialog.dialog_text;return
    var result:=purchase(level,area) if kind=="map" else purchase_tool(level,area,kind)
    if result.get("ok",false):
        if kind=="map":level._close_overlays()
        else:open_shop(level,area)
    else:dialog.dialog_text=String(result.get("reason","记录尚未写入，请重试。"))

static func _commit_purchase(level: Node, area: Area2D, kind: String) -> Dictionary:
    var quote:=quote_purchase(level,area,kind)
    if not quote.get("ok",false):level._toast(String(quote.reason));return quote
    var plan: Dictionary=quote.plan
    var result: Dictionary=level._persist_world_change({"inventory_counts":plan.counts,"story_flags":plan.flags,"currency":plan.currency,"build_state":plan.build})
    if not result.ok:
        var failed: Dictionary={"ok":false,"reason":"购买记录未写入；碎钱与商品保持原状，可直接重试。"}
        level._toast(String(failed.reason));return failed
    level._publish_inventory_progress(plan,result.candidate)
    if kind=="map":
        area.set_meta("interaction_label",String(area.get_meta("label","地图NPC"))+" · 交谈 / 已购地图")
        sync_beacon_state(level)
    level._refresh_hud();level._toast(String(quote.reason))
    return {"ok":true,"reason":quote.reason,"price":quote.price}
static func purchase(level: Node, area: Area2D) -> Dictionary:return _commit_purchase(level,area,"map")
static func purchase_tool(level: Node, area: Area2D, kind: String) -> Dictionary:
    if kind not in ["quill","compass"]:return {"ok":false,"reason":"没有这件工具。"}
    return _commit_purchase(level,area,kind)
## Position on the map comes from an equipped compass, or the navigation-assist
## accessibility setting. Outside the world (single demos) it always shows.
static func shows_position(level: Node) -> bool:
    if not level.world_mode: return true
    if level.ui_shell!=null and bool(level.ui_shell.get_accessibility("navigation_assist",false)): return true
    return level.build_system!=null and level.build_system.state.passives.has("compass")
static func seller_price(seller: Dictionary) -> int:
    return int(seller.get("price", JOURNAL.PRICE))
static func seller_trunk_hint(seller: Dictionary, config: Dictionary = {}) -> String:
    return KNOWLEDGE.trunk_hint(seller, config)
static func sync_beacon_state(level: Node) -> void:
    if not is_instance_valid(level):
        return
    var trail := LEVEL_HOST.find(level, "CartographerPaperTrail") as CartographerPaperTrail
    if is_instance_valid(trail):
        trail.sync_ownership(level)
    var beacon := LEVEL_HOST.find(level, "CartographerChantBeacon") as CartographerChantBeacon
    if is_instance_valid(beacon):
        beacon.refresh_beacon_state(level)
static func sense_cartographer_chant(level: Node) -> Dictionary:
    if not is_instance_valid(level) or not ("config" in level) or not (level.config is Dictionary):
        return KNOWLEDGE.chant_proximity(Vector2.INF, Vector2.INF, {}, "", false, CHANT_BEACON_RANGE)
    var reg_id := String(level.config.get("id", ""))
    var flags: Dictionary = level.story_flags if ("story_flags" in level and level.story_flags is Dictionary) else {}
    var beacon := LEVEL_HOST.find(level, "CartographerChantBeacon") as CartographerChantBeacon
    var trail := LEVEL_HOST.find(level, "CartographerPaperTrail") as CartographerPaperTrail
    var seller_area: Area2D = null
    for child in LEVEL_HOST.children(level):
        if child is Area2D and String(child.get_meta("map_seller_region", "")) == reg_id:
            seller_area = child
            break
    var seller_data: Dictionary = seller_area.get_meta("map_seller_data", {}) if is_instance_valid(seller_area) else {}
    var status: Dictionary
    if is_instance_valid(beacon):
        status = beacon.refresh_beacon_state(level)
    else:
        var player_node: Node2D = level.get("player") as Node2D
        var player_pos := player_node.global_position if is_instance_valid(player_node) else Vector2.INF
        var seller_pos := seller_area.global_position if is_instance_valid(seller_area) else Vector2.INF
        var in_room := false
        if is_instance_valid(player_node) and is_instance_valid(seller_area) and level.has_method("_room_for_position"):
            var pr := String(level._room_for_position(player_node.position).get("id", ""))
            var sr := String(level._room_for_position(seller_area.position).get("id", ""))
            in_room = not sr.is_empty() and pr == sr
        status = KNOWLEDGE.chant_proximity(player_pos, seller_pos, flags, reg_id, in_room, CHANT_BEACON_RANGE)
    status["npc_id"] = String(seller_data.get("npc_id", seller_area.name if is_instance_valid(seller_area) else ""))
    status["seller_position"] = seller_area.global_position if is_instance_valid(seller_area) else Vector2.INF
    status["trunk_hint"] = seller_trunk_hint(seller_data, level.config)
    status["trail_count"] = trail.trail_count() if is_instance_valid(trail) else 0
    return status
static func public_room(room: Dictionary) -> bool:
    return KNOWLEDGE.public_room(room)
static func region_bounds(level: Node) -> Rect2:
    # Visibility never changes the coordinate frame. Reserve space for every
    # authored room without emitting its outline, label or connections.
    var bounds := Rect2()
    for room in level.config.get("map_rooms", []):
        var rect := room_rect(room)
        if rect.size.x <= 0 or rect.size.y <= 0: continue
        bounds = rect if bounds.size == Vector2.ZERO else bounds.merge(rect)
    return bounds.grow(180)

static func terrain_polygons(level: Node) -> Array[PackedVector2Array]:
    var polygons: Array[PackedVector2Array]=[]
    if level.chapter_terrain!=null:
        for region in level.chapter_terrain.collision_regions:
            polygons.append(region.polygon)
    for platform in level.config.get("platforms",[]):
        if not String(platform.get("terrain_id","")).is_empty(): continue
        var rect: Rect2=level._rect2(platform.rect)
        polygons.append(rect_polygon(rect))
    return polygons
## Charted sections of a partly explored large room, in overlay coordinates.
static func map_parts(level: Node, id: String, room: Dictionary, bounds: Rect2, draw_size: Vector2) -> Array[Rect2]:
    var result: Array[Rect2]=[]
    for part in JOURNAL.charted_parts(level.story_flags,id,room):
        var top_left: Vector2=level._map_world_to_overlay(part.position,bounds,draw_size)
        result.append(Rect2(top_left,level._map_world_to_overlay(part.end,bounds,draw_size)-top_left))
    return result
static func rect_polygon(rect: Rect2) -> PackedVector2Array:
    return PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)])
static func map_position(level: Node, room: Dictionary, point: Vector2, bounds: Rect2, draw_size: Vector2) -> Vector2:
    return level._map_world_to_overlay(point, bounds, draw_size)

static func room_terrain(level: Node, room: Dictionary, polygons: Array[PackedVector2Array]) -> Array[PackedVector2Array]:
    return room_terrain_config(level.config, room, polygons)
static func room_terrain_config(config: Dictionary, room: Dictionary, polygons: Array[PackedVector2Array]) -> Array[PackedVector2Array]:
    var physical := room_rect(room)
    var contours: Array[PackedVector2Array]=[]
    if physical.size.x<=0 or physical.size.y<=0: return contours
    for polygon in polygons:
        var fragments: Array[PackedVector2Array]=Geometry2D.intersect_polygons(polygon,rect_polygon(physical))
        # Nested pockets belong to their own exploration record. Charting the
        # enclosing hall must not disclose their terrain before resting.
        for other in config.get("map_rooms",[]):
            if String(other.id)==String(room.id): continue
            var pocket := room_rect(other)
            if pocket.get_area()>=physical.get_area() or not physical.intersects(pocket): continue
            var remaining: Array[PackedVector2Array]=[]
            for fragment in fragments:
                remaining.append_array(exclude_pocket(fragment,pocket))
            fragments=remaining
        for fragment in fragments:
            var normalized:=PackedVector2Array()
            for point in fragment:
                normalized.append((point-physical.position)/physical.size)
            contours.append(normalized)
    return contours
static func room_rect(room: Dictionary) -> Rect2:
    var value: Array = room.get("layout_rect", room.get("play_rect", []))
    return Rect2(value[0], value[1], value[2], value[3]) if value.size() >= 4 else Rect2()
static func exclude_pocket(polygon: PackedVector2Array, pocket: Rect2) -> Array[PackedVector2Array]:
    var bounds:=Rect2(polygon[0],Vector2.ZERO)
    for point in polygon: bounds=bounds.expand(point)
    if not bounds.intersects(pocket): return [polygon]
    var cut:=bounds.intersection(pocket)
    var result: Array[PackedVector2Array]=[]
    # Four disjoint slabs avoid hole loops (which draw_colored_polygon would
    # otherwise fill back in and disclose an uncharted nested pocket).
    var slabs: Array[Rect2]=[
        Rect2(bounds.position,Vector2(cut.position.x-bounds.position.x,bounds.size.y)),
        Rect2(Vector2(cut.end.x,bounds.position.y),Vector2(bounds.end.x-cut.end.x,bounds.size.y)),
        Rect2(Vector2(cut.position.x,bounds.position.y),Vector2(cut.size.x,cut.position.y-bounds.position.y)),
        Rect2(Vector2(cut.position.x,cut.end.y),Vector2(cut.size.x,bounds.end.y-cut.end.y))]
    for slab in slabs:
        if slab.size.x>0 and slab.size.y>0:
            result.append_array(Geometry2D.intersect_polygons(polygon,rect_polygon(slab)))
    return result
static func paper(level: Node, enabled: bool) -> void:
    if enabled:preload("res://scripts/map_room_context.gd").setup(level)
    var art: TextureRect=level.map_panel.get_node("MapBackgroundArt")
    art.texture=load("res://assets/ui/cartography/survey_paper.svg") if enabled else level._load_texture_resource(level._theme_map_background_texture())
    art.modulate=Color.WHITE if enabled else Color(1,1,1,0.07)
    level.map_text.add_theme_color_override("font_color",SURFACE.INK if enabled else SURFACE.LEGACY_INK)
    for child in level.map_panel.get_children():
        if child is Label:
            child.add_theme_color_override("font_color",SURFACE.INK if enabled else SURFACE.GOLD)
static func render(level: Node) -> void:
    paper(level,true)
    # An unpurchased region must not retain the previous map's explanations.
    level.map_text.tooltip_text=""
    if level.wish_panel!=null: level.wish_panel.visible=false
    var id := String(level.config.id)
    var journal := JOURNAL.region(level.story_flags,id)
    var host: Control=level.map_draw_root
    if not bool(journal.owned):
        var notice := Label.new()
        notice.name="MapNotPurchased"
        notice.position=Vector2(100,100)
        notice.size=Vector2(870,180)
        notice.add_theme_color_override("font_color",SURFACE.INK)
        notice.add_theme_font_size_override("font_size",21)
        host.add_child(notice)
        notice.text="还未获得此区域地图"
        var chant_info := sense_cartographer_chant(level)
        if bool(chant_info.get("active", false)):
            var chant_hint := Label.new()
            chant_hint.name = "MapChantHint"
            chant_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
            chant_hint.position = Vector2(100, 146)
            chant_hint.size = Vector2(870, 64)
            chant_hint.add_theme_color_override("font_color", SURFACE.INK)
            chant_hint.add_theme_font_size_override("font_size", 17)
            host.add_child(chant_hint)
            chant_hint.text = "附近传来制图师的吟唱声；循着歌声与散落的盐墨纸页即可寻获本区底图。"
        level.map_text.text="%s / %s 返回" % [level.ui_shell._short_binding("map"),level.ui_shell._short_binding("close_overlay")]
        return
    var rooms: Array=[]
    var ids := {}
    for value in level.config.get("map_rooms",[]):
        if public_room(value) or JOURNAL.charted(level.story_flags,id,String(value.id)):
            rooms.append(value)
            ids[String(value.id)]=true
    var bounds: Rect2=region_bounds(level)
    var draw_size: Vector2=host.size
    var terrain: Array[PackedVector2Array]=terrain_polygons(level)
    var surface := SURFACE.new()
    surface.name = "SurveySilhouette"
    surface.region_id = id
    surface.size = host.size
    host.add_child(surface)
    var current: Dictionary=level._room_for_position(level.player.global_position)
    var positioned := shows_position(level)
    var current_room_id := String(current.get("id","")) if positioned else ""
    var draft_links := SurveyDraftLinks.new()
    draft_links.name = "SurveyDraftLinks"
    draft_links.size = host.size
    var projected_links: Array[Dictionary] = []
    for raw_link in KNOWLEDGE.draft_trunk_links(level.config, level.story_flags, id):
        projected_links.append({
            "from": raw_link.from,
            "to": raw_link.to,
            "from_point": level._map_world_to_overlay(raw_link.from_point, bounds, draw_size),
            "to_point": level._map_world_to_overlay(raw_link.to_point, bounds, draw_size),
            "is_shortcut": raw_link.is_shortcut,
        })
    draft_links.links = projected_links
    host.add_child(draft_links)
    for room in rooms:
        var room_id:=String(room.id)
        var detailed:=JOURNAL.charted(level.story_flags,id,room_id)
        var map_rect: Rect2=room_rect(room)
        var top_left: Vector2=level._map_world_to_overlay(map_rect.position,bounds,draw_size)
        var rect:=Rect2(top_left,level._map_world_to_overlay(map_rect.end,bounds,draw_size)-top_left)
        if rect.size.x<=0 or rect.size.y<=0: continue
        var outline: Control=INK.new()
        outline.name="SurveyRoom_"+room_id
        outline.position=rect.position
        outline.size=rect.size
        outline.draw_ink=false
        outline.detailed=detailed
        outline.region_id=id
        outline.is_current_room=(not current_room_id.is_empty() and room_id==current_room_id)
        outline.room_state="hidden" if (detailed and not public_room(room)) else ("explored" if detailed else "draft")
        # A large room explored only in part shows just its charted sections.
        var parts: Array[Rect2]=[]
        if detailed and not JOURNAL.charted_whole(level.story_flags,id,room): parts=map_parts(level,id,room,bounds,draw_size)
        if not detailed: surface.base_rooms.append(rect)
        elif parts.is_empty():
            surface.charted_rooms.append(rect)
            if not public_room(room): surface.hidden_rooms.append(rect)
        else:
            if public_room(room): surface.base_rooms.append(rect)
            surface.charted_rooms.append_array(parts)
            if not public_room(room): surface.hidden_rooms.append_array(parts)
        if outline.is_current_room:
            surface.current_room_rect=rect
        outline.seed_value=room_id.hash()
        if detailed:
            outline.contours=room_terrain(level,room,terrain)
            for contour in outline.contours:
                var points := PackedVector2Array()
                for point in contour: points.append(rect.position + point * rect.size)
                if parts.is_empty():
                    surface.terrain.append(points)
                    continue
                for part in parts:
                    surface.terrain.append_array(Geometry2D.intersect_polygons(points,rect_polygon(part)))
        outline.set_meta("charted_sections",parts.size())
        outline.mouse_filter=Control.MOUSE_FILTER_PASS
        preload("res://scripts/map_room_context.gd").bind_room(level,outline,level.config,id,room_id)
        outline.set_meta("charted",detailed)
        host.add_child(outline)
    surface.prepare()
    for data in level.config.get("interactives",[])+level.config.get("save_points",[]):
        var point: Vector2=level._vec2(data.get("position",[0,0]))
        var room: Dictionary=level._room_for_position(point)
        if not JOURNAL.charted_at(level.story_flags,id,room,point): continue
        var kind:=String(data.get("kind","save_point"))
        if kind not in ["save_point","world_portal","boss_gate"]: continue
        var marker:=Label.new()
        marker.mouse_filter=Control.MOUSE_FILTER_PASS
        marker.tooltip_text=String(data.get("name",data.get("label","钟龛" if kind=="save_point" else "旧路")))
        marker.name="SurveyPin_"+String(data.get("id","pin"))
        marker.position=map_position(level,room,point,bounds,draw_size)-Vector2(6,9)
        marker.text="◇" if kind=="world_portal" else "◎" if kind=="save_point" else "×"
        marker.add_theme_color_override("font_color",SURFACE.GOLD)
        host.add_child(marker)
    for record in KNOWLEDGE.marker_records(level.config, level.story_flags, id, level.inventory_counts):
        var room: Dictionary = KNOWLEDGE.owner_room(level.config, record.rect)
        var marker := Label.new()
        marker.name = ("SurveyHazard_" if record.kind == "hazard" else "SurveyGate_") + String(record.id)
        marker.mouse_filter = Control.MOUSE_FILTER_PASS
        marker.tooltip_text = String(record.tooltip) # Legend and conditions stay in hover text.
        marker.text = String(record.text)
        marker.position = map_position(level, room, record.rect.get_center(), bounds, draw_size) - Vector2(7, 10)
        marker.add_theme_color_override("font_color", SURFACE.HAZARD if record.kind == "hazard" else SURFACE.GOLD)
        host.add_child(marker)
    for record in KNOWLEDGE.shortcut_records(level.config, level.story_flags, id, level.opened_shortcuts):
        var room: Dictionary = KNOWLEDGE.owner_room(level.config, record.rect)
        var marker := Label.new()
        marker.name = "SurveyShortcut_" + String(record.id)
        marker.mouse_filter = Control.MOUSE_FILTER_PASS
        marker.tooltip_text = String(record.tooltip)
        marker.text = String(record.text)
        marker.position = map_position(level, room, record.rect.get_center(), bounds, draw_size) - Vector2(7, 10)
        marker.add_theme_color_override("font_color", SURFACE.GOLD if record.open else SURFACE.CLOSED)
        host.add_child(marker)
    # Position is a navigation aid, not a newly inked room outline.
    if positioned and ids.has(String(current.get("id",""))):
        var dot:=Label.new()
        dot.mouse_filter=Control.MOUSE_FILTER_IGNORE
        dot.name="SurveyPlayerMarker"
        dot.position=map_position(level,current,level.player.global_position,bounds,draw_size)-Vector2(6,9)
        dot.text="◆"
        dot.add_theme_color_override("font_color",SURFACE.ACCENT)
        host.add_child(dot)
    # One quiet legend line; movement keys and charting rules live in the tooltip.
    level.map_text.text=("◆ 位置" if positioned else "无罗盘")+"   ◎ 钟龛   ◇ 旧路   ⇆ 捷径   %s 世界图 · %s 返回" % [level.ui_shell._short_binding("inventory"),level.ui_shell._short_binding("close_overlay")]
    level.map_text.tooltip_text="已补绘 %d 室，待补绘 %d 笔。安坐钟龛可补绘途中笔记；大厅与长井按走过的段落补绘；悬停查看房间名称。\n%s：看地标定位。WASD / 摇杆平移；PgUp/PgDn / 肩键缩放；%s / %s 返回。" % [JOURNAL.charted_room_count(level.story_flags,id),journal.pending.size(),"◆ 当前位置" if positioned else "没有罗盘",level.ui_shell._short_binding("map"),level.ui_shell._short_binding("close_overlay")]
