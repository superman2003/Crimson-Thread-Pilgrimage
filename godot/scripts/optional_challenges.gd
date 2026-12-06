extends RefCounted
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const DECORATIVE_MOTION := preload("res://scripts/decorative_motion.gd")
const FIELD_CONTRACTS := preload("res://scripts/field_contracts.gd")
const DEFAULT_SPAWN_CONTACT_GRACE_SECONDS := 0.2
const OVERHEAD_DODGE_MAX_SECONDS := 2.0
const OVERHEAD_HORIZONTAL_MARGIN := 32.0


class EchoTrialBellVisual extends Node2D:
    var state := "ready" # "ready", "pending", "cleared"
    var challenge_kind := "arena"
    var motion := DECORATIVE_MOTION.new()
    var _strike_amp := 0.0
    var _sway_angle := 0.0
    var _static_settled := false

    func configure(initial_state: String, kind_value: String = "arena") -> void:
        state = initial_state
        challenge_kind = kind_value
        queue_redraw()

    func set_state(new_state: String) -> void:
        state = new_state
        if state == "cleared":
            _strike_amp = 0.0
            _sway_angle = 0.0
        queue_redraw()

    func strike() -> void:
        if DECORATIVE_MOTION.enabled:
            _strike_amp = 1.0
        queue_redraw()

    func _process(delta: float) -> void:
        if not DECORATIVE_MOTION.enabled:
            if not _static_settled or not is_zero_approx(_sway_angle) or not is_zero_approx(_strike_amp):
                _static_settled = true
                _sway_angle = 0.0
                _strike_amp = 0.0
                queue_redraw()
            return
        _static_settled = false
        if not motion.step(self, delta):
            return
        var next_angle := 0.0
        if _strike_amp > 0.01:
            _strike_amp = maxf(0.0, _strike_amp - 0.032)
            next_angle = sin(motion.elapsed * 14.0) * 0.16 * _strike_amp
        elif state != "cleared":
            next_angle = sin(motion.elapsed * 1.6) * 0.028
        if absf(next_angle - _sway_angle) > 0.001 or state != "cleared":
            _sway_angle = next_angle
            queue_redraw()

    func _draw() -> void:
        var iron := Color("#232528")
        var iron_hi := Color("#4e5359")
        var stone := Color("#2b2d2b")
        var bronze_dark := Color("#4c3c27") if state != "cleared" else Color("#35403b")
        var bronze_mid := Color("#8a6a3c") if state != "cleared" else Color("#54665c")
        var bronze_hi := Color("#d8b66c") if state != "cleared" else Color("#879c8f")
        var cord_col := Color("#b83c48") if state != "cleared" else Color("#6e4348")
        var glow_col := Color("#e8c872") if state == "pending" else Color("#d29b54")

        # Stone plinth & wrought-iron hanging gallows arch
        draw_rect(Rect2(-24.0, 28.0, 48.0, 10.0), stone)
        draw_line(Vector2(-24.0, 28.0), Vector2(24.0, 28.0), iron_hi, 1.8)
        draw_polyline(PackedVector2Array([
            Vector2(-19.0, 28.0), Vector2(-19.0, -34.0), Vector2(-11.0, -44.0),
            Vector2(11.0, -44.0), Vector2(19.0, -34.0), Vector2(19.0, 28.0)
        ]), iron, 4.5, true)
        draw_polyline(PackedVector2Array([
            Vector2(-18.0, 26.0), Vector2(-18.0, -33.0), Vector2(-10.0, -43.0),
            Vector2(10.0, -43.0), Vector2(18.0, -33.0), Vector2(18.0, 26.0)
        ]), iron_hi, 1.3, true)
        # Decorative upper finial crossbeam
        draw_line(Vector2(-15.0, -36.0), Vector2(15.0, -36.0), iron, 3.0)

        # Acoustic resonance ring behind ready/pending bell
        if state != "cleared":
            var pulse := 0.55 if not DECORATIVE_MOTION.enabled else 0.55 + 0.30 * sin(motion.elapsed * 2.6)
            var ring_r := 22.0 if state == "ready" else 25.0
            draw_arc(Vector2(0.0, -10.0), ring_r, 0.0, TAU, 28, Color(glow_col.r, glow_col.g, glow_col.b, 0.32 * pulse), 2.0, true)

        # Hanging bell pivoted at top crossbeam
        var pivot := Vector2(0.0, -36.0)
        draw_set_transform(pivot, _sway_angle, Vector2.ONE)
        # Crimson suspension cord & crown loop
        draw_line(Vector2(0.0, 0.0), Vector2(0.0, 10.0), cord_col, 2.5)
        draw_arc(Vector2(0.0, 11.0), 4.2, PI, TAU, 10, bronze_hi, 2.0, true)
        # Flared bronze bell silhouette
        var bell_body := PackedVector2Array([
            Vector2(-7.0, 13.0), Vector2(7.0, 13.0),
            Vector2(11.0, 28.0), Vector2(16.0, 39.0),
            Vector2(-16.0, 39.0), Vector2(-11.0, 28.0)
        ])
        draw_colored_polygon(bell_body, bronze_mid)
        # Left bevel highlight & right shade
        draw_colored_polygon(PackedVector2Array([
            Vector2(-6.0, 14.0), Vector2(-1.5, 14.0),
            Vector2(-4.5, 38.0), Vector2(-13.0, 38.0)
        ]), bronze_hi)
        draw_colored_polygon(PackedVector2Array([
            Vector2(3.0, 14.0), Vector2(6.5, 14.0),
            Vector2(14.5, 38.0), Vector2(7.0, 38.0)
        ]), bronze_dark)
        # Acoustic waist bands & rim lip
        draw_line(Vector2(-10.0, 25.0), Vector2(10.0, 25.0), bronze_dark, 2.0)
        draw_line(Vector2(-15.5, 38.5), Vector2(15.5, 38.5), bronze_hi, 2.2)
        draw_polyline(bell_body, bronze_dark, 1.6, true)
        # Clapper + braided crimson trial tassel
        draw_line(Vector2(0.0, 38.0), Vector2(0.0, 45.0), iron, 2.2)
        draw_circle(Vector2(0.0, 46.0), 3.4, bronze_hi if state != "cleared" else iron_hi)
        if challenge_kind == "tracking_hunt" or challenge_kind == "optional_boss":
            draw_line(Vector2(0.0, 49.0), Vector2(0.0, 56.0), cord_col, 2.0)
        draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

        # Cleared seal mark on plinth
        if state == "cleared":
            draw_rect(Rect2(-12.0, 31.0, 24.0, 3.0), Color("#7d9b89"))


class HuntEmberTrackVisual extends Node2D:
    var traced := false
    var motion := DECORATIVE_MOTION.new()
    var _static_settled := false

    func configure(found_value: bool) -> void:
        traced = found_value
        queue_redraw()

    func set_traced(found_value: bool) -> void:
        traced = found_value
        queue_redraw()

    func _process(delta: float) -> void:
        if traced:
            return
        if not DECORATIVE_MOTION.enabled:
            if not _static_settled:
                _static_settled = true
                queue_redraw()
            return
        _static_settled = false
        if motion.step(self, delta):
            queue_redraw()

    func _draw() -> void:
        var scorch := Color("#1c1718")
        var ash := Color("#4c4544")
        var ember_core := Color("#e87a42") if not traced else Color("#6e534a")
        var ember_hi := Color("#f5c26b") if not traced else Color("#9e8074")
        var thread_col := Color("#c44552") if not traced else Color("#8a4650")
        var breath := 0.72 if (traced or not DECORATIVE_MOTION.enabled) else 0.70 + 0.30 * sin(motion.elapsed * 2.8)

        # Grounded scorch crater & claw drag marks
        draw_colored_polygon(PackedVector2Array([
            Vector2(-24.0, 22.0), Vector2(-14.0, 12.0), Vector2(12.0, 11.0),
            Vector2(24.0, 21.0), Vector2(16.0, 28.0), Vector2(-18.0, 28.0)
        ]), scorch)
        for offset: float in [-10.0, -2.0, 7.0]:
            draw_line(Vector2(offset - 5.0, 24.0), Vector2(offset + 5.0, 14.0), ash, 2.0)

        # Charred hunter ember core & torn crimson thread remnants
        draw_circle(Vector2(0.0, 17.0), 8.5, Color(ember_core.r, ember_core.g, ember_core.b, 0.42 * breath))
        draw_colored_polygon(PackedVector2Array([
            Vector2(-7.0, 20.0), Vector2(-2.0, 12.0), Vector2(5.0, 14.0), Vector2(8.0, 21.0), Vector2(0.0, 23.0)
        ]), ember_core)
        draw_circle(Vector2(-1.0, 17.0), 3.0, Color(ember_hi.r, ember_hi.g, ember_hi.b, breath))
        draw_polyline(PackedVector2Array([
            Vector2(-14.0, 19.0), Vector2(-4.0, 14.0), Vector2(6.0, 18.0), Vector2(15.0, 13.0)
        ]), thread_col, 2.0, true)

        if not traced:
            # Floating ember flecks above uninspected trail
            var lift := 0.0 if not DECORATIVE_MOTION.enabled else sin(motion.elapsed * 2.2) * 3.5
            draw_circle(Vector2(-9.0, 3.0 - lift), 2.0, Color(ember_hi.r, ember_hi.g, ember_hi.b, 0.82 * breath))
            draw_circle(Vector2(7.0, -3.0 + lift * 0.7), 1.8, Color(ember_core.r, ember_core.g, ember_core.b, 0.78 * breath))
            draw_circle(Vector2(1.0, -10.0 - lift * 0.5), 1.5, Color(ember_hi.r, ember_hi.g, ember_hi.b, 0.65 * breath))
        else:
            # Small tied crimson knot marking traced clue
            draw_arc(Vector2(0.0, 6.0), 4.5, 0.0, TAU, 12, thread_col, 1.8, true)


class FragileCourierVesselVisual extends Node2D:
    var motion := DECORATIVE_MOTION.new()

    func _ready() -> void:
        name = "FragileCourierVessel"
        position = Vector2(-22.0, -56.0)
        z_index = 14
        queue_redraw()

    func _process(delta: float) -> void:
        if DECORATIVE_MOTION.enabled and motion.step(self, delta):
            queue_redraw()

    func _draw() -> void:
        var bob := sin(motion.elapsed * 3.2) * 2.5 if DECORATIVE_MOTION.enabled else 0.0
        var center := Vector2(0.0, bob)
        draw_circle(center, 11.0, Color(0.72, 0.94, 0.88, 0.22))
        draw_colored_polygon(PackedVector2Array([
            center + Vector2(0.0, -10.0), center + Vector2(7.0, -2.0),
            center + Vector2(4.0, 8.0), center + Vector2(-4.0, 8.0), center + Vector2(-7.0, -2.0)
        ]), Color(0.86, 0.97, 0.94, 0.92))
        draw_polyline(PackedVector2Array([
            center + Vector2(-5.0, -2.0), center + Vector2(0.0, -6.0), center + Vector2(5.0, -2.0)
        ]), Color("#c44552"), 1.6, true)


class GrandHuntCrimsonTrailVisual extends Node2D:
    var lair_direction := 1
    var motion := DECORATIVE_MOTION.new()

    func configure(dir_value: int) -> void:
        lair_direction = -1 if dir_value < 0 else 1
        queue_redraw()

    func _process(delta: float) -> void:
        if DECORATIVE_MOTION.enabled and motion.step(self, delta):
            queue_redraw()

    func _draw() -> void:
        var dir_f := float(lair_direction)
        var pulse := 0.78 if not DECORATIVE_MOTION.enabled else 0.72 + 0.26 * sin(motion.elapsed * 3.4)
        var crimson := Color(0.86, 0.18, 0.26, pulse)
        var bright := Color(1.0, 0.44, 0.48, pulse)
        draw_colored_polygon(PackedVector2Array([
            Vector2(-22.0, 22.0), Vector2(22.0, 22.0), Vector2(18.0, 27.0), Vector2(-18.0, 27.0)
        ]), Color(0.18, 0.06, 0.08, 0.76))
        draw_polyline(PackedVector2Array([
            Vector2(-18.0 * dir_f, 22.0), Vector2(-4.0 * dir_f, 17.0),
            Vector2(10.0 * dir_f, 19.0), Vector2(24.0 * dir_f, 14.0)
        ]), crimson, 2.8, true)
        draw_polyline(PackedVector2Array([
            Vector2(14.0 * dir_f, 10.0), Vector2(25.0 * dir_f, 14.0), Vector2(15.0 * dir_f, 20.0)
        ]), bright, 2.2, true)
        draw_circle(Vector2(-8.0 * dir_f, 20.0), 3.0, bright)
        draw_circle(Vector2(6.0 * dir_f, 18.0), 2.4, crimson)
## Optional challenges: shrines, hunt tracks, the locked arena, and first-clear rewards.
## Moved out of main_level.gd unchanged in behaviour; the level keeps one-line
## methods of the same names, so callers and validations are unaffected.

static func optional_challenge(level: Node, challenge_id: String) -> Dictionary:
    for entry in level.config.get("optional_challenges", []):
        if entry is Dictionary and String(entry.get("id", "")) == challenge_id:
            return entry
    return {}


static func challenge_shrine_from_interactive(level: Node, data: Dictionary) -> void:
    # Allow authored interactives of kind challenge_shrine to reuse the same path.
    var challenge: Dictionary = level._optional_challenge(String(data.get("challenge_id", "")))
    if challenge.is_empty():
        challenge = {"id": String(data.get("challenge_id", data.get("id", ""))), "shrine": data, "clear_flag": String(data.get("clear_flag", "")), "name": String(data.get("label", "可选挑战"))}
    level._challenge_shrine(challenge)


static func challenge_shrine(level: Node, challenge: Dictionary) -> void:
    var shrine: Dictionary = challenge.get("shrine", {})
    if shrine.is_empty():
        return
    var area := Area2D.new()
    var shrine_id := String(shrine.get("id", "challenge_shrine_%s" % String(challenge.get("id", "trial"))))
    area.name = shrine_id
    area.position = level._vec2(shrine.get("position", [0, 0]))
    area.set_meta("kind", "challenge_shrine")
    area.set_meta("challenge_id", String(challenge.get("id", "")))
    area.set_meta("object_id", "interactable/" + shrine_id)
    var cleared := bool(level.story_flags.get(String(challenge.get("clear_flag", "")), false))
    var label := String(shrine.get("label", String(challenge.get("name", "可选挑战"))))
    var claim_pending:=bool(level.story_flags.get(level._challenge_pending_flag(challenge),false)) and not cleared
    if claim_pending:label="%s · 胜利待记录" % String(challenge.get("name","可选挑战"))
    if cleared:
        label = "%s · 已清" % String(challenge.get("name", "可选挑战"))
    area.set_meta("label", label)
    area.set_meta("interaction_label", label + (" · 回访" if cleared else " · 领取首清" if claim_pending else " · F 敲响"))
    var shape := CollisionShape2D.new()
    var rectangle := RectangleShape2D.new()
    rectangle.size = Vector2(54, 78)
    shape.shape = rectangle
    area.add_child(shape)
    var visual := EchoTrialBellVisual.new()
    visual.name = "ChallengeShrineVisual"
    visual.configure("cleared" if cleared else ("pending" if claim_pending else "ready"), String(challenge.get("kind", "arena")))
    visual.z_index = 6
    area.add_child(visual)
    level._add_wayfinding(area)
    area.body_entered.connect(level._on_interactable_entered.bind(area))
    area.body_exited.connect(level._on_interactable_exited.bind(area))
    LEVEL_HOST.region_parent(level).add_child(area)
    if level.metsys_bridge != null:
        var room: Dictionary = level._room_for_position(area.global_position)
        level.metsys_bridge.register_object(area, String(area.get_meta("object_id")), String(room.get("id", "")))


static func challenge_kind_label(level: Node, challenge: Dictionary) -> String:
    var kind := String(challenge.get("kind", ""))
    if kind == "optional_boss":
        return "可选首领"
    if kind == "tracking_hunt":
        return "追踪狩猎"
    return "挑战房"


static func challenge_tracks_ready(level: Node, challenge: Dictionary) -> bool:
    var tracks = challenge.get("tracks", [])
    if not (tracks is Array) or tracks.is_empty():
        return true
    for track in tracks:
        if not (track is Dictionary):
            continue
        var flag := String(track.get("flag", ""))
        if flag.is_empty() or not bool(level.story_flags.get(flag, false)):
            return false
    return true


static func hunt_track(level: Node, challenge: Dictionary, track: Dictionary) -> void:
    if track.is_empty():
        return
    var track_id := String(track.get("id", ""))
    if track_id.is_empty():
        return
    var area := Area2D.new()
    area.name = track_id
    area.position = level._vec2(track.get("position", [0, 0]))
    area.set_meta("kind", "hunt_track")
    area.set_meta("challenge_id", String(challenge.get("id", "")))
    area.set_meta("track_flag", String(track.get("flag", "")))
    area.set_meta("track_hint", String(track.get("hint", "")))
    area.set_meta("object_id", "interactable/" + track_id)
    var found := bool(level.story_flags.get(String(track.get("flag", "")), false))
    var label := String(track.get("label", "渠影残迹"))
    if found:
        label = "%s · 已循" % label
    area.set_meta("label", label)
    area.set_meta("interaction_label", label + (" · 回看" if found else " · F 辨认"))
    var shape := CollisionShape2D.new()
    var rectangle := RectangleShape2D.new()
    rectangle.size = Vector2(48, 56)
    shape.shape = rectangle
    area.add_child(shape)
    var visual := HuntEmberTrackVisual.new()
    visual.name = "HuntTrackVisual"
    visual.configure(found)
    visual.z_index = 6
    area.add_child(visual)
    level._add_wayfinding(area)
    area.body_entered.connect(level._on_interactable_entered.bind(area))
    area.body_exited.connect(level._on_interactable_exited.bind(area))
    LEVEL_HOST.region_parent(level).add_child(area)
    if level.metsys_bridge != null:
        var room: Dictionary = level._room_for_position(area.global_position)
        level.metsys_bridge.register_object(area, String(area.get_meta("object_id")), String(room.get("id", "")))


static func activate_hunt_track(level: Node, area: Area2D) -> void:
    if area == null or not is_instance_valid(area):
        return
    if area.has_meta("grand_hunt_id"):
        var dir_word := "东侧" if int(area.get_meta("lair_direction", 1)) >= 0 else "西侧"
        level._toast("地面绯红血丝尚温，正指向%s巢穴深处！" % dir_word)
        return
    var flag := String(area.get_meta("track_flag", ""))
    var hint := String(area.get_meta("track_hint", ""))
    var challenge_id := String(area.get_meta("challenge_id", ""))
    var challenge: Dictionary = level._optional_challenge(challenge_id)
    if flag.is_empty():
        level._toast("这道残迹已经模糊了。")
        return
    var already := bool(level.story_flags.get(flag, false))
    if not already:
        level.story_flags[flag] = true
        level._save_world()
    var base_label := String(area.get_meta("label", "渠影残迹")).replace(" · 已循", "")
    area.set_meta("label", "%s · 已循" % base_label)
    area.set_meta("interaction_label", String(area.get_meta("label")) + " · 回看")
    var visual := area.get_node_or_null("HuntTrackVisual") as HuntEmberTrackVisual
    if visual != null:
        visual.set_traced(true)
    if already:
        level._toast(hint if not hint.is_empty() else "残迹已循过。")
    else:
        var ready: bool = level._challenge_tracks_ready(challenge)
        if ready and not challenge.is_empty():
            level._toast("%s · 残迹已齐 · 去敲余响钟" % String(challenge.get("name", "追踪狩猎")))
        elif not hint.is_empty():
            level._toast(hint)
        else:
            level._toast("循着残迹，猎物还在前方。")


static func activate_challenge_shrine(level: Node, area: Area2D) -> void:
    if area == null or not is_instance_valid(area):
        return
    var challenge_id := String(area.get_meta("challenge_id", ""))
    var challenge: Dictionary = level._optional_challenge(challenge_id)
    if challenge.is_empty():
        level._toast("这座余响钟已经哑了。")
        return
    var clear_flag := String(challenge.get("clear_flag", ""))
    if not clear_flag.is_empty() and bool(level.story_flags.get(clear_flag, false)):
        level._toast("%s已清·可回访，奖励不会再发。" % String(challenge.get("name", "可选挑战")))
        return
    if bool(level.story_flags.get(level._challenge_pending_flag(challenge),false)):
        level._grant_optional_challenge_reward(challenge)
        return
    if String(challenge.get("kind", "")) == "tracking_hunt" and not level._challenge_tracks_ready(challenge):
        level._toast("%s · 猎物未显形 · 先找残迹" % String(challenge.get("name", "追踪狩猎")))
        return
    if not level.active_challenge_id.is_empty():
        level._toast("先了结当前的可选挑战。")
        return
    level._start_optional_challenge(challenge)


static func challenge_lock_inside_x(level: Node, challenge: Dictionary, lock_rect: Rect2) -> float:
    # Prefer shrine / enemy centroid so the push side matches the trial chamber,
    # not a hard-coded "always right of the wall".
    var anchor_x := lock_rect.get_center().x
    var shrine: Dictionary = challenge.get("shrine", {})
    if shrine is Dictionary and shrine.has("position"):
        anchor_x = level._vec2(shrine.get("position", [anchor_x, 0])).x
    else:
        var sum_x := 0.0
        var count := 0
        for spawn in challenge.get("enemies", []):
            if spawn is Dictionary and spawn.has("position"):
                sum_x += level._vec2(spawn.get("position", [anchor_x, 0])).x
                count += 1
        if count > 0:
            anchor_x = sum_x / float(count)
    var authored := String(challenge.get("lock_inside", "")).strip_edges().to_lower()
    if authored == "left" or authored == "right":
        if authored == "left":
            return lock_rect.position.x - 54.0
        return lock_rect.position.x + lock_rect.size.x + 54.0
    if anchor_x < lock_rect.position.x:
        return lock_rect.position.x - 54.0
    return lock_rect.position.x + lock_rect.size.x + 54.0


static func is_optional_challenge_spawn(level: Node, spawn_id: String) -> bool:
    if level.challenge_alive_ids.has(spawn_id):
        return true
    if is_grand_hunt_spawn_id(level, spawn_id):
        return true
    for entry in level.config.get("optional_challenges", []):
        if not (entry is Dictionary):
            continue
        for spawn in entry.get("enemies", []):
            if spawn is Dictionary and String(spawn.get("id", "")) == spawn_id:
                return true
    return false


static func start_optional_challenge(level: Node, challenge: Dictionary) -> void:
    var challenge_id := String(challenge.get("id", ""))
    if challenge_id.is_empty():
        return
    if bool(level.story_flags.get(level._challenge_pending_flag(challenge),false)):
        level._grant_optional_challenge_reward(challenge)
        return
    level.active_challenge_id = challenge_id
    level.challenge_exit_grace_remaining = 0.0
    level.challenge_overhead_dodge.clear()
    level.challenge_alive_ids.clear()
    var shrine_data: Dictionary = challenge.get("shrine", {})
    var shrine_node := LEVEL_HOST.find(level, NodePath(String(shrine_data.get("id", ""))))
    if shrine_node != null and is_instance_valid(shrine_node):
        var bell := shrine_node.get_node_or_null("ChallengeShrineVisual") as EchoTrialBellVisual
        if bell != null:
            bell.strike()
    var lock_rect_value = challenge.get("lock_rect", [])
    if lock_rect_value is Array and lock_rect_value.size() >= 4:
        var lock_rect: Rect2 = level._rect2(lock_rect_value)
        set_challenge_arena_locked(level, true, lock_rect, level._challenge_lock_inside_x(challenge, lock_rect))
    var kind_label := challenge_kind_label(level, challenge)
    level._toast("%s · %s" % [kind_label, String(challenge.get("name", "余响试炼"))])
    var spawn_contact_grace := clampf(float(challenge.get("spawn_contact_grace_seconds", DEFAULT_SPAWN_CONTACT_GRACE_SECONDS)), 0.0, 0.5)
    var skipped_spawns := 0
    for spawn in challenge.get("enemies", []):
        if not (spawn is Dictionary):
            continue
        var spawn_data: Dictionary = spawn.duplicate(true)
        var spawn_id := String(spawn_data.get("id", ""))
        if spawn_id.is_empty():
            continue
        spawn_data["challenge_id"] = challenge_id
        # Register only after a live actor exists. A null / invalid spawn must
        # not stick in the alive set, or the trial can never clear by kills.
        var enemy: Area2D = null
        if not level.challenge_spawn_null_ids_for_validation.has(spawn_id):
            enemy = level._enemy(spawn_data)
        if enemy != null and is_instance_valid(enemy):
            # Only the newly spawned body's contact signal is delayed.
            # Authored attack windups and the player's other damage are unchanged.
            if spawn_contact_grace > 0.0:
                enemy.contact_timer = maxf(enemy.contact_timer, spawn_contact_grace)
            level.challenge_alive_ids[spawn_id] = true
            enemy.set_meta("optional_challenge_id", challenge_id)
        else:
            skipped_spawns += 1
            push_warning("Optional challenge spawn failed, skipping %s" % spawn_id)
    if level.challenge_alive_ids.is_empty():
        level._clear_active_challenge(false)
        level._toast("试炼钟空响了一声。")
    elif skipped_spawns > 0:
        level._toast("有试炼之敌没有显形。")


static func set_challenge_arena_locked(level: Node, locked: bool, lock_rect: Rect2 = Rect2(), inside_x: float = NAN) -> void:
    if locked:
        if level.challenge_arena_lock_body != null and is_instance_valid(level.challenge_arena_lock_body):
            return
        if lock_rect.size == Vector2.ZERO:
            return
        level.challenge_arena_lock_body = level._platform("challenge_arena_lock_wall", lock_rect, level._color("2a1715"), level._theme_boss_material())
        level.challenge_arena_lock_body.set_meta("temporary_challenge_lock", true)
        if level.player != null and is_instance_valid(level.player):
            var safe_x := inside_x
            if is_nan(safe_x):
                safe_x = lock_rect.position.x + lock_rect.size.x + 54.0
            var wall_left := lock_rect.position.x
            var wall_right := lock_rect.position.x + lock_rect.size.x
            var near_wall := absf(level.player.global_position.x - lock_rect.get_center().x) < lock_rect.size.x + 80.0
            var inside_is_left := safe_x < wall_left
            var outside: bool = (inside_is_left and level.player.global_position.x >= wall_left - 8.0) or ((not inside_is_left) and level.player.global_position.x <= wall_right + 8.0)
            if near_wall and outside:
                level.player.global_position = Vector2(safe_x, level.player.global_position.y)
                level.player.set("velocity", Vector2.ZERO)
        return
    if level.challenge_arena_lock_body != null and is_instance_valid(level.challenge_arena_lock_body):
        level._spawn_route_open_effect(level.challenge_arena_lock_body.global_position)
        level.challenge_arena_lock_body.queue_free()
    level.challenge_arena_lock_body = null


static func clear_active_challenge(level: Node, grant_if_empty: bool) -> void:
    if grant_if_empty and not level.active_challenge_id.is_empty() and level.challenge_alive_ids.is_empty():
        level._grant_optional_challenge_reward(level._optional_challenge(level.active_challenge_id))
    set_challenge_arena_locked(level, false)
    level.active_challenge_id = ""
    level.challenge_exit_grace_remaining = 0.0
    level.challenge_overhead_dodge.clear()
    level.challenge_alive_ids.clear()


static func _is_airborne_overhead_room(challenge: Dictionary, candidate_room_id: String) -> bool:
    if candidate_room_id.is_empty():
        return false
    var rooms: Variant = challenge.get("airborne_overhead_rooms", [])
    if rooms is Array:
        for entry in rooms:
            if entry is String and String(entry) == candidate_room_id:
                return true
    return false


static func _trial_room_x_bounds(level: Node, room_id: String) -> Vector2:
    var room: Dictionary = level._map_room_by_id(room_id) if level.has_method("_map_room_by_id") else {}
    if room.is_empty():
        return Vector2(-INF, INF)
    var rects: Array = []
    var visit_rects: Variant = room.get("visit_rects", [])
    if visit_rects is Array and not visit_rects.is_empty():
        rects = visit_rects
    elif room.get("layout_rect", []) is Array and room.get("layout_rect", []).size() >= 4:
        rects = [room.get("layout_rect")]
    if rects.is_empty():
        var span: Variant = room.get("range", [])
        if span is Array and span.size() >= 2:
            return Vector2(float(span[0]), float(span[1]))
        return Vector2(-INF, INF)
    var min_x := INF
    var max_x := -INF
    for raw in rects:
        if raw is Array and raw.size() >= 4:
            var left := float(raw[0])
            var right := left + float(raw[2])
            min_x = minf(min_x, left)
            max_x = maxf(max_x, right)
    if not is_finite(min_x) or not is_finite(max_x):
        return Vector2(-INF, INF)
    return Vector2(min_x, max_x)


static func _within_overhead_horizontal_bounds(level: Node, challenge: Dictionary, x: float) -> bool:
    var room_id := String(challenge.get("room_id", ""))
    var bounds := _trial_room_x_bounds(level, room_id)
    if not is_finite(bounds.x) or not is_finite(bounds.y):
        return true
    var margin := maxf(0.0, float(challenge.get("overhead_horizontal_margin", OVERHEAD_HORIZONTAL_MARGIN)))
    return x >= bounds.x - margin and x <= bounds.y + margin


static func _is_knockback_protected(challenge: Dictionary, player: Node) -> bool:
    var return_window := float(challenge.get("knockback_return_seconds", 0.0))
    if return_window <= 0.0 or not is_instance_valid(player) or player.hp <= 0:
        return false
    # A real damage reaction locks movement. A successful guard also sets
    # hurt_timer, but does not give this exception to voluntary exits.
    if bool(player.guard_contact_grace):
        return false
    var forced_drift: bool = bool(challenge.get("knockback_drift_return", false)) and player.has_damage_knockback_drift()
    return player.hurt_timer > 0.0 or forced_drift


static func _overhead_knockback_active(state: Dictionary, challenge: Dictionary, player: Node) -> bool:
    if _is_knockback_protected(challenge, player):
        return true
    if not bool(state.get("knockback", false)):
        return false
    var return_window := float(challenge.get("knockback_return_seconds", 0.0))
    if return_window <= 0.0:
        return false
    var elapsed := float(state.get("elapsed", 0.0))
    var kb_at := float(state.get("knockback_at", -INF))
    return is_finite(kb_at) and (elapsed - kb_at) <= return_window


static func _try_begin_knockback_return(level: Node, challenge: Dictionary, player: Node, entered_via_knockback: bool = false) -> bool:
    if level.challenge_exit_grace_remaining > 0.0:
        return true
    var return_window := float(challenge.get("knockback_return_seconds", 0.0))
    if return_window <= 0.0 or not is_instance_valid(player) or player.hp <= 0:
        return false
    if _is_knockback_protected(challenge, player):
        level.challenge_exit_grace_remaining = player.hurt_timer + return_window
        return true
    if entered_via_knockback:
        level.challenge_exit_grace_remaining = return_window
        return true
    return false


static func abort_challenge_if_left_room(level: Node) -> void:
    if level.active_challenge_id.is_empty():
        return
    var challenge: Dictionary = level._optional_challenge(level.active_challenge_id)
    var room_id := String(challenge.get("room_id", ""))
    if room_id.is_empty():
        return
    if level.current_room_id == room_id:
        level.challenge_exit_grace_remaining = 0.0
        level.challenge_overhead_dodge.clear()
        return
    if level.challenge_exit_grace_remaining > 0.0:
        return
    var player: Node = level.player
    var knockback_now := _is_knockback_protected(challenge, player)
    if _is_airborne_overhead_room(challenge, level.current_room_id) and is_instance_valid(player) and player.hp > 0 and not player.is_on_floor() and _within_overhead_horizontal_bounds(level, challenge, player.global_position.x):
        # Crossing a ceiling room within the chamber's horizontal well in a jump
        # is not an exit. Landing, leaving the well horizontally, or clinging
        # past timeout resolves the departure (honoring knockback grace if hit).
        var prev: Dictionary = level.challenge_overhead_dodge
        var elapsed := float(prev.get("elapsed", 0.0)) if not prev.is_empty() else 0.0
        var kb_active := knockback_now or bool(prev.get("knockback", false))
        var kb_at := elapsed if knockback_now else float(prev.get("knockback_at", -INF))
        level.challenge_overhead_dodge = {
            "room_id": level.current_room_id,
            "elapsed": elapsed,
            "knockback": kb_active,
            "knockback_at": kb_at,
        }
        return
    var was_kb := _overhead_knockback_active(level.challenge_overhead_dodge, challenge, player)
    level.challenge_overhead_dodge.clear()
    if _try_begin_knockback_return(level, challenge, player, was_kb):
        return
    _abort_outside_challenge(level)


static func tick_knockback_exit(level: Node, delta: float) -> void:
    tick_dynamic_wishes(level, delta)
    if level.active_challenge_id.is_empty():
        if not level.challenge_overhead_dodge.is_empty():
            level.challenge_overhead_dodge.clear()
        level.challenge_exit_grace_remaining = 0.0
        return
    var player: Node = level.player
    if not is_instance_valid(player) or player.hp <= 0:
        return
    var challenge: Dictionary = level._optional_challenge(level.active_challenge_id)
    var room_id := String(challenge.get("room_id", ""))
    if not level.challenge_overhead_dodge.is_empty():
        if not room_id.is_empty() and level.current_room_id == room_id:
            level.challenge_overhead_dodge.clear()
            level.challenge_exit_grace_remaining = 0.0
            return
        if not _is_airborne_overhead_room(challenge, level.current_room_id):
            var was_kb_room := _overhead_knockback_active(level.challenge_overhead_dodge, challenge, player)
            level.challenge_overhead_dodge.clear()
            if not _try_begin_knockback_return(level, challenge, player, was_kb_room):
                _abort_outside_challenge(level)
            return
        var elapsed := float(level.challenge_overhead_dodge.get("elapsed", 0.0)) + maxf(delta, 0.0)
        level.challenge_overhead_dodge["elapsed"] = elapsed
        if _is_knockback_protected(challenge, player):
            level.challenge_overhead_dodge["knockback"] = true
            level.challenge_overhead_dodge["knockback_at"] = elapsed
        var landed: bool = player.is_on_floor()
        var horizontal_out: bool = not _within_overhead_horizontal_bounds(level, challenge, player.global_position.x)
        var max_airborne := maxf(0.1, float(challenge.get("overhead_dodge_max_seconds", OVERHEAD_DODGE_MAX_SECONDS)))
        var timed_out: bool = elapsed >= max_airborne
        if landed or horizontal_out or timed_out:
            var was_kb := _overhead_knockback_active(level.challenge_overhead_dodge, challenge, player)
            level.challenge_overhead_dodge.clear()
            if not _try_begin_knockback_return(level, challenge, player, was_kb):
                _abort_outside_challenge(level)
            return
    if level.challenge_exit_grace_remaining <= 0.0:
        return
    # Room-visit callbacks don't repeat if the player stays in the same
    # outside room. Expire the original deadline without extending it on hits.
    level.challenge_exit_grace_remaining = maxf(0.0, level.challenge_exit_grace_remaining - delta)
    if level.challenge_exit_grace_remaining <= 0.0:
        _abort_outside_challenge(level)


static func _abort_outside_challenge(level: Node) -> void:
    # Never match an empty trial ID against ordinary enemies.
    if level.active_challenge_id.is_empty():
        level.challenge_overhead_dodge.clear()
        return
    for enemy_node in level.get_tree().get_nodes_in_group("enemy"):
        if String(enemy_node.get_meta("optional_challenge_id", "")) != level.active_challenge_id:
            continue
        if enemy_node.has_method("_cancel_attack_effects"):
            enemy_node._cancel_attack_effects()
        enemy_node.queue_free()
    level._clear_active_challenge(false)
    level._toast("离开试炼")


static func on_challenge_enemy_died(level: Node, spawn_id: String) -> void:
    if _on_grand_hunt_spawn_died(level, spawn_id):
        return
    if not level.challenge_alive_ids.has(spawn_id):
        return
    level.challenge_alive_ids.erase(spawn_id)
    if level.challenge_alive_ids.is_empty() and not level.active_challenge_id.is_empty():
        var challenge: Dictionary = level._optional_challenge(level.active_challenge_id)
        set_challenge_arena_locked(level, false)
        level._grant_optional_challenge_reward(challenge)
        level.active_challenge_id = ""
        level.challenge_exit_grace_remaining = 0.0
        level.challenge_overhead_dodge.clear()


static func challenge_pending_flag(level: Node, challenge: Dictionary) -> String:
    return "challenge_reward_pending_"+String(challenge.get("id",""))


static func refresh_challenge_claim_label(level: Node, challenge: Dictionary, pending: bool) -> void:
    var shrine: Dictionary=challenge.get("shrine",{})
    var area:=LEVEL_HOST.find(level, NodePath(String(shrine.get("id",""))))
    if area==null:return
    var label:="%s · %s" % [String(challenge.get("name","可选挑战")),"胜利待记录" if pending else "已清"]
    area.set_meta("label",label);area.set_meta("interaction_label",label+(" · 领取首清" if pending else " · 回访"))
    var visual := area.get_node_or_null("ChallengeShrineVisual") as EchoTrialBellVisual
    if visual != null:
        visual.set_state("pending" if pending else "cleared")


static func grant_optional_challenge_reward(level: Node, challenge: Dictionary) -> void:
    if not level.world_mode:grant_optional_challenge_reward_legacy(level, challenge);return
    if challenge.is_empty() or level.world_loading or level.build_system==null:return
    var id:=String(challenge.get("id",""))
    if id.is_empty() or level._optional_challenge(id)!=challenge:return
    var clear_flag:=String(challenge.get("clear_flag",""))
    var pending_flag: String = level._challenge_pending_flag(challenge)
    if clear_flag.is_empty() or bool(level.story_flags.get(clear_flag,false)):return
    var earned: bool=bool(level.story_flags.get(pending_flag,false)) or (level.active_challenge_id==id and level.challenge_alive_ids.is_empty())
    if not earned:return
    var reward: Dictionary=challenge.get("reward",{})
    var flags: Dictionary=level.story_flags.duplicate(true);flags.erase(pending_flag);flags[clear_flag]=true
    var event:=String(reward.get("unlock_event",""))
    if not event.is_empty():flags[event]=true
    var items: Dictionary={}
    var material:=String(level.config.get("enemy_drop_item","moss_chitin"))
    if int(reward.get("material_amount",0))>0:items[material]=int(reward.material_amount)
    var item:=String(reward.get("item_id",""))
    if not item.is_empty():items[item]=int(items.get(item,0))+int(reward.get("item_amount",1))
    var plan: Dictionary=level._prepare_inventory_progress(items,flags,level.currency_count+maxi(0,int(reward.get("currency",0))))
    var result: Dictionary={"ok":false}
    if plan.ok:result=level._persist_world_change({"inventory_counts":plan.counts,"story_flags":plan.flags,"currency":plan.currency,"build_state":plan.build})
    if not result.ok:
        # This is proof of an earned victory, not a paid reward/clear. A later
        # ordinary save carries it across restart; the shrine retries the claim.
        level.story_flags[pending_flag]=true
        refresh_challenge_claim_label(level, challenge,true)
        level._toast("已赢得这次挑战，首清奖励尚未记录；回到这座余响钟可重试领取。")
        return
    level._publish_inventory_progress(plan,result.candidate)
    refresh_challenge_claim_label(level, challenge,false)
    if not item.is_empty():level._announce_lore_pickup(item)
    level._toast(String(reward.get("toast","%s首清。" % String(challenge.get("name","可选挑战")))))
    level._refresh_hud()


static func grant_optional_challenge_reward_legacy(level: Node, challenge: Dictionary) -> void:
    if challenge.is_empty():
        return
    var clear_flag := String(challenge.get("clear_flag", ""))
    if clear_flag.is_empty():
        return
    if bool(level.story_flags.get(clear_flag, false)):
        return
    level.story_flags[clear_flag] = true
    var reward: Dictionary = challenge.get("reward", {})
    var currency := int(reward.get("currency", 0))
    if currency > 0:
        level._add_currency(currency)
    var material_amount := int(reward.get("material_amount", 0))
    if material_amount > 0:
        level._add_inventory_item(String(level.config.get("enemy_drop_item", "moss_chitin")), material_amount, false)
    var item_id := String(reward.get("item_id", ""))
    if not item_id.is_empty():
        level._add_inventory_item(item_id, int(reward.get("item_amount", 1)), false)
        level._announce_lore_pickup(item_id)
    var unlock_event := String(reward.get("unlock_event", ""))
    if not unlock_event.is_empty():
        level.story_flags[unlock_event] = true
        if level.build_system != null:
            level.build_system.unlock_event(unlock_event)
            level._sync_player_build()
    var message := String(reward.get("toast", "%s首清。" % String(challenge.get("name", "可选挑战"))))
    level._toast(message)
    var shrine: Dictionary = challenge.get("shrine", {})
    var shrine_id := String(shrine.get("id", "challenge_shrine_%s" % String(challenge.get("id", ""))))
    var area: Node = LEVEL_HOST.find(level, NodePath(shrine_id))
    if area != null and is_instance_valid(area):
        area.set_meta("label", "%s · 已清" % String(challenge.get("name", "可选挑战")))
        area.set_meta("interaction_label", String(area.get_meta("label")) + " · 回访")
        var visual := area.get_node_or_null("ChallengeShrineVisual") as EchoTrialBellVisual
        if visual != null:
            visual.set_state("cleared")
    level._save_world()


static func is_grand_hunt_spawn_id(level: Node, spawn_id: String) -> bool:
    if spawn_id.is_empty():
        return false
    if level != null and level.has_meta("_grand_hunt_spawns"):
        var table: Variant = level.get_meta("_grand_hunt_spawns")
        if table is Dictionary and table.has(spawn_id):
            return true
    for item in FIELD_CONTRACTS.dynamic_wishes():
        if String(item.get("kind", "")) != "grand_hunt":
            continue
        var q: Variant = item.get("quarry", {})
        if q is Dictionary and (String(q.get("id", "")) == spawn_id or String(q.get("lair_id", "")) == spawn_id):
            return true
    return false


static func start_fragile_courier(level: Node, courier_id: String) -> bool:
    var contract := FIELD_CONTRACTS.dynamic_contract(courier_id)
    if contract.is_empty() or String(contract.get("kind", "")) != "fragile_courier":
        return false
    if level == null or not (level.get("story_flags") is Dictionary):
        return false
    level.story_flags[FIELD_CONTRACTS.flag(courier_id, "accepted")] = true
    level.story_flags[FIELD_CONTRACTS.flag(courier_id, "shattered")] = false
    level.story_flags[FIELD_CONTRACTS.flag(courier_id, "delivered")] = false
    level.story_flags["courier_active"] = true
    level.story_flags["courier_active_id"] = courier_id
    level.story_flags["dynamic_wishes_unlocked"] = true
    sync_dynamic_wishes(level)
    if level.has_method("_toast"):
        level._toast("易碎信物已起运：严禁受击扣血或跨区快速传送！")
    if level.has_method("_refresh_wish_board_overlay"):
        level._refresh_wish_board_overlay()
    if level.has_method("_save_world") and not bool(level.get("world_loading")):
        level._save_world()
    return true


static func notify_courier_fast_travel(level: Node) -> bool:
    if level == null or not (level.get("story_flags") is Dictionary):
        return false
    if not FIELD_CONTRACTS.marked(level.story_flags, "courier_active"):
        return false
    var cid := String(level.story_flags.get("courier_active_id", ""))
    shatter_fragile_courier(level, cid, "fast_travel")
    return true


static func _clear_courier_visual(level: Node) -> void:
    if level == null:
        return
    var p: Variant = level.get("player")
    if p is Node and is_instance_valid(p):
        var vis := (p as Node).get_node_or_null("FragileCourierVessel")
        if vis != null and is_instance_valid(vis):
            vis.queue_free()


static func _on_courier_player_hp_changed(new_hp: int, level_ref: WeakRef) -> void:
    var level: Variant = level_ref.get_ref()
    if not (level is Node) or not is_instance_valid(level):
        return
    if not (level.get("story_flags") is Dictionary) or not FIELD_CONTRACTS.marked(level.story_flags, "courier_active"):
        return
    var state: Dictionary = level.get_meta("_courier_runtime", {}) if level.has_meta("_courier_runtime") else {}
    if not bool(state.get("armed", false)):
        return
    var prev_hp := int(state.get("hp", new_hp))
    if new_hp < prev_hp or new_hp <= 0:
        shatter_fragile_courier(level, String(level.story_flags.get("courier_active_id", "")), "damage")
    elif new_hp > prev_hp:
        state["hp"] = new_hp
        level.set_meta("_courier_runtime", state)


static func shatter_fragile_courier(level: Node, courier_id: String, cause: String = "damage") -> void:
    if level == null or not (level.get("story_flags") is Dictionary):
        return
    var cid := courier_id if not courier_id.is_empty() else String(level.story_flags.get("courier_active_id", ""))
    level.story_flags["courier_active"] = false
    level.story_flags["courier_active_id"] = ""
    if not cid.is_empty():
        level.story_flags[FIELD_CONTRACTS.flag(cid, "shattered")] = true
        level.story_flags[FIELD_CONTRACTS.flag(cid, "accepted")] = false
    if level.has_meta("_courier_runtime"):
        level.remove_meta("_courier_runtime")
    _clear_courier_visual(level)
    if level.has_method("_toast"):
        if cause == "fast_travel":
            level._toast("跨区快速传送震碎了易碎信物！需返回重新接取。")
        else:
            level._toast("途中受击，易碎信物已碎裂！需返回重新接取。")
    if level.has_method("_refresh_wish_board_overlay"):
        level._refresh_wish_board_overlay()
    if level.has_method("_refresh_hud"):
        level._refresh_hud()
    if level.has_method("_save_world") and not bool(level.get("world_loading")):
        level._save_world()


static func deliver_fragile_courier(level: Node, contract: Dictionary) -> void:
    if level == null or contract.is_empty() or not (level.get("story_flags") is Dictionary):
        return
    var cid := String(contract.get("id", ""))
    level.story_flags["courier_active"] = false
    level.story_flags["courier_active_id"] = ""
    level.story_flags[FIELD_CONTRACTS.flag(cid, "shattered")] = false
    level.story_flags[FIELD_CONTRACTS.flag(cid, "delivered")] = true
    if level.has_meta("_courier_runtime"):
        level.remove_meta("_courier_runtime")
    _clear_courier_visual(level)
    var bonus := maxi(0, int(contract.get("reward_currency", 0)))
    var paid_key := FIELD_CONTRACTS.flag(cid, "bounty_paid")
    if bonus > 0 and not FIELD_CONTRACTS.marked(level.story_flags, paid_key):
        level.story_flags[paid_key] = true
        if level.has_method("_add_currency"):
            level._add_currency(bonus)
    if level.has_method("_toast"):
        level._toast("易碎信物无伤送达！已获速递赏金，回钟龛可领巡礼印。")
    if level.has_method("_refresh_wish_board_overlay"):
        level._refresh_wish_board_overlay()
    if level.has_method("_refresh_hud"):
        level._refresh_hud()
    if level.has_method("_save_world") and not bool(level.get("world_loading")):
        level._save_world()


static func _tick_fragile_courier(level: Node, flags: Dictionary) -> void:
    if not FIELD_CONTRACTS.marked(flags, "courier_active"):
        if level.has_meta("_courier_runtime"):
            level.remove_meta("_courier_runtime")
            _clear_courier_visual(level)
        return
    var cid := String(flags.get("courier_active_id", ""))
    var contract := FIELD_CONTRACTS.dynamic_contract(cid)
    if contract.is_empty():
        flags["courier_active"] = false
        flags["courier_active_id"] = ""
        return
    var loader: Variant = level.get("world_loader")
    var shrine_tp := level.has_meta("shrine_return_request") \
        or String(level.get("active_overlay")) == "shrine_return" \
        or (loader != null and loader.get("shrine_return_request") is Dictionary and not (loader.get("shrine_return_request") as Dictionary).is_empty())
    if shrine_tp:
        shatter_fragile_courier(level, cid, "fast_travel")
        return
    var p: Node = level.get("player")
    if not is_instance_valid(p):
        return
    if p.get_node_or_null("FragileCourierVessel") == null:
        p.add_child(FragileCourierVesselVisual.new())
    if not p.has_meta("_courier_hp_hook_installed") and p.has_signal("hp_changed"):
        p.set_meta("_courier_hp_hook_installed", true)
        p.connect("hp_changed", _on_courier_player_hp_changed.bind(weakref(level)))
    var state: Dictionary = level.get_meta("_courier_runtime", {}) if level.has_meta("_courier_runtime") else {}
    var cur_region := String(level.config.get("id", "")) if level.get("config") is Dictionary else ""
    if String(state.get("id", "")) != cid or not bool(state.get("armed", false)):
        state = {"id": cid, "hp": int(p.hp), "armed": true, "region": cur_region}
        level.set_meta("_courier_runtime", state)
    else:
        var prev_hp := int(state.get("hp", p.hp))
        if int(p.hp) <= 0 or int(p.hp) < prev_hp:
            shatter_fragile_courier(level, cid, "damage")
            return
        if int(p.hp) > prev_hp:
            state["hp"] = int(p.hp)
            level.set_meta("_courier_runtime", state)
    var target_region := String(contract.get("target_region", contract.get("region", "")))
    var target_room := String(contract.get("target_room", ""))
    if not target_room.is_empty() and cur_region == target_region and String(level.get("current_room_id")) == target_room and int(p.hp) > 0:
        deliver_fragile_courier(level, contract)


static func start_grand_hunt(level: Node, hunt_id: String) -> bool:
    var hunt := FIELD_CONTRACTS.dynamic_contract(hunt_id)
    if hunt.is_empty() or String(hunt.get("kind", "")) != "grand_hunt":
        return false
    if level == null or not (level.get("story_flags") is Dictionary):
        return false
    level.story_flags[FIELD_CONTRACTS.flag(hunt_id, "accepted")] = true
    level.story_flags["dynamic_wishes_unlocked"] = true
    sync_dynamic_wishes(level)
    if level.has_method("_refresh_wish_board_overlay"):
        level._refresh_wish_board_overlay()
    if level.has_method("_save_world") and not bool(level.get("world_loading")):
        level._save_world()
    return true


static func _ensure_grand_hunt_trails(level: Node, hunt: Dictionary) -> void:
    var hunt_id := String(hunt.get("id", ""))
    var parent := LEVEL_HOST.region_parent(level)
    if parent == null or not is_instance_valid(parent):
        return
    var dir_val := int(hunt.get("lair_direction", 1))
    var lair_room := String(hunt.get("lair_room", ""))
    var points: Array = hunt.get("trail_points", [])
    for idx in points.size():
        var node_name := "grand_hunt_trail_%s_%d" % [hunt_id, idx]
        if parent.get_node_or_null(NodePath(node_name)) != null:
            continue
        var pt: Variant = points[idx]
        if not (pt is Array and pt.size() >= 2):
            continue
        var area := Area2D.new()
        area.name = node_name
        area.position = Vector2(float(pt[0]), float(pt[1]))
        area.add_to_group("grand_hunt_trail")
        area.set_meta("kind", "hunt_track")
        area.set_meta("grand_hunt_id", hunt_id)
        area.set_meta("lair_room", lair_room)
        area.set_meta("lair_direction", dir_val)
        area.set_meta("label", "绯红血丝踪迹")
        area.set_meta("interaction_label", "绯红血丝踪迹 · F 循迹")
        var shape := CollisionShape2D.new()
        var rect := RectangleShape2D.new()
        rect.size = Vector2(52.0, 48.0)
        shape.shape = rect
        area.add_child(shape)
        var vis := GrandHuntCrimsonTrailVisual.new()
        vis.name = "CrimsonTrailVisual"
        vis.configure(dir_val)
        vis.z_index = 6
        area.add_child(vis)
        if level.has_method("_on_interactable_entered"):
            area.body_entered.connect(level._on_interactable_entered.bind(area))
        if level.has_method("_on_interactable_exited"):
            area.body_exited.connect(level._on_interactable_exited.bind(area))
        parent.add_child(area)


static func _clear_grand_hunt_trails(level: Node, hunt_id: String) -> void:
    if level == null or not level.is_inside_tree():
        return
    for node in level.get_tree().get_nodes_in_group("grand_hunt_trail"):
        if is_instance_valid(node) and String(node.get_meta("grand_hunt_id", "")) == hunt_id:
            node.queue_free()


static func _register_grand_hunt_spawn(level: Node, spawn_id: String, hunt_id: String, phase: int) -> void:
    var table: Dictionary = level.get_meta("_grand_hunt_spawns", {}) if level.has_meta("_grand_hunt_spawns") else {}
    table[spawn_id] = {"hunt_id": hunt_id, "phase": phase}
    level.set_meta("_grand_hunt_spawns", table)


static func trigger_grand_hunt_retreat(level: Node, hunt: Dictionary, quarry: Area2D) -> void:
    var hunt_id := String(hunt.get("id", ""))
    if hunt_id.is_empty() or level == null or not (level.get("story_flags") is Dictionary):
        return
    var retreat_key := "grand_hunt_" + hunt_id + "_retreated"
    if FIELD_CONTRACTS.marked(level.story_flags, retreat_key):
        return
    level.story_flags[retreat_key] = true
    if is_instance_valid(quarry):
        if quarry.has_method("_cancel_attack_effects"):
            quarry._cancel_attack_effects()
        if quarry.has_method("_clear_telegraph"):
            quarry._clear_telegraph()
        quarry.remove_from_group("enemy")
        quarry.queue_free()
    _ensure_grand_hunt_trails(level, hunt)
    if level.has_method("_toast"):
        level._toast("精英猎物生命跌破半数，留下地面绯红血丝向巢穴撤离！")
    if level.has_method("_refresh_wish_board_overlay"):
        level._refresh_wish_board_overlay()
    if level.has_method("_save_world") and not bool(level.get("world_loading")):
        level._save_world()


static func complete_grand_hunt(level: Node, hunt: Dictionary) -> void:
    var hunt_id := String(hunt.get("id", ""))
    if hunt_id.is_empty() or level == null or not (level.get("story_flags") is Dictionary):
        return
    var hunted_key := "grand_hunt_" + hunt_id + "_hunted"
    if FIELD_CONTRACTS.marked(level.story_flags, hunted_key):
        return
    level.story_flags[hunted_key] = true
    level.story_flags["grand_hunt_" + hunt_id + "_retreated"] = true
    level.story_flags[FIELD_CONTRACTS.flag(hunt_id, "hunted")] = true
    var bonus := maxi(0, int(hunt.get("reward_currency", 0)))
    var paid_key := FIELD_CONTRACTS.flag(hunt_id, "bounty_paid")
    if bonus > 0 and not FIELD_CONTRACTS.marked(level.story_flags, paid_key):
        level.story_flags[paid_key] = true
        if level.has_method("_add_currency"):
            level._add_currency(bonus)
    _clear_grand_hunt_trails(level, hunt_id)
    if level.has_method("_toast"):
        level._toast("跨房大狩猎完结！二阶段狂暴猎物已伏诛，回钟龛可领巡礼印。")
    if level.has_method("_refresh_wish_board_overlay"):
        level._refresh_wish_board_overlay()
    if level.has_method("_refresh_hud"):
        level._refresh_hud()
    if level.has_method("_save_world") and not bool(level.get("world_loading")):
        level._save_world()


static func _on_grand_hunt_spawn_died(level: Node, spawn_id: String) -> bool:
    if level == null or not is_grand_hunt_spawn_id(level, spawn_id):
        return false
    for hunt in FIELD_CONTRACTS.dynamic_wishes():
        if String(hunt.get("kind", "")) != "grand_hunt":
            continue
        var q: Dictionary = hunt.get("quarry", {})
        var hid := String(hunt.get("id", ""))
        if String(q.get("id", "")) == spawn_id:
            trigger_grand_hunt_retreat(level, hunt, null)
            return true
        if String(q.get("lair_id", "")) == spawn_id:
            complete_grand_hunt(level, hunt)
            return true
    return false


static func _find_live_grand_hunt_actor(level: Node, hunt_id: String, phase: int) -> Area2D:
    if level == null or not level.is_inside_tree():
        return null
    for node in level.get_tree().get_nodes_in_group("enemy"):
        if is_instance_valid(node) and String(node.get_meta("grand_hunt_id", "")) == hunt_id and int(node.get_meta("grand_hunt_phase", 0)) == phase:
            return node as Area2D
    return null


static func _spawn_grand_hunt_quarry(level: Node, hunt: Dictionary, phase: int) -> Area2D:
    var hunt_id := String(hunt.get("id", ""))
    var existing := _find_live_grand_hunt_actor(level, hunt_id, phase)
    if existing != null:
        return existing
    var q: Dictionary = hunt.get("quarry", {}).duplicate(true)
    if q.is_empty() or not level.has_method("_enemy"):
        return null
    var spawn_id := String(q.get("id", "")) if phase == 1 else String(q.get("lair_id", ""))
    if spawn_id.is_empty():
        return null
    var spawn_data := q.duplicate(true)
    spawn_data["id"] = spawn_id
    if phase == 2:
        spawn_data["position"] = q.get("lair_position", q.get("position", [0, 0]))
        spawn_data["hp"] = maxi(2, int(q.get("lair_hp", q.get("hp", 12))))
        spawn_data["damage"] = maxi(2, int(q.get("lair_damage", 2)))
    else:
        spawn_data["hp"] = maxi(4, int(q.get("hp", 16)))
        spawn_data["damage"] = maxi(1, int(q.get("damage", 1)))
    _register_grand_hunt_spawn(level, spawn_id, hunt_id, phase)
    var actor: Area2D = level._enemy(spawn_data)
    if actor == null or not is_instance_valid(actor):
        return null
    actor.contact_timer = maxf(float(actor.contact_timer), DEFAULT_SPAWN_CONTACT_GRACE_SECONDS)
    var exact_hp := maxi(2, int(q.get("lair_hp", q.get("hp", 12)))) if phase == 2 else maxi(4, int(q.get("hp", 16)))
    actor.max_hp = exact_hp
    actor.hp = exact_hp
    actor.set_meta("grand_hunt_id", hunt_id)
    actor.set_meta("grand_hunt_phase", phase)
    if phase == 2:
        actor.set_meta("grand_hunt_berserk", true)
        actor.speed = float(actor.speed) * 1.35
        actor.damage = maxi(2, int(q.get("lair_damage", 2)))
        actor.visual_modulate = Color(1.0, 0.48, 0.52)
        if "attack_desire" in actor:
            actor.set("attack_desire", 2.0)
        if actor.get("ai_commands") is Array:
            var tuned: Array = []
            for raw_cmd in actor.ai_commands:
                if raw_cmd is Dictionary:
                    var cmd: Dictionary = raw_cmd.duplicate(true)
                    if cmd.has("cooldown"):
                        cmd["cooldown"] = maxf(0.25, float(cmd["cooldown"]) * 0.72)
                    cmd["damage"] = maxi(2, int(cmd.get("damage", 1)))
                    tuned.append(cmd)
                else:
                    tuned.append(raw_cmd)
            actor.ai_commands = tuned
        if level.has_method("_toast"):
            level._toast("追入巢穴！负伤精英进入二阶段狂暴姿态！")
    return actor


static func _tick_grand_hunts(level: Node, flags: Dictionary) -> void:
    var cur_region := String(level.config.get("id", "")) if level.get("config") is Dictionary else ""
    if cur_region.is_empty():
        return
    var cur_room := String(level.get("current_room_id"))
    for hunt in FIELD_CONTRACTS.dynamic_wishes():
        if String(hunt.get("kind", "")) != "grand_hunt" or String(hunt.get("region", "")) != cur_region:
            continue
        var hid := String(hunt.get("id", ""))
        if not FIELD_CONTRACTS.marked(flags, FIELD_CONTRACTS.flag(hid, "accepted")):
            continue
        if FIELD_CONTRACTS.marked(flags, "grand_hunt_" + hid + "_hunted") or FIELD_CONTRACTS.marked(flags, FIELD_CONTRACTS.flag(hid, "hunted")):
            continue
        var retreated := FIELD_CONTRACTS.marked(flags, "grand_hunt_" + hid + "_retreated")
        if not retreated:
            var p1 := _find_live_grand_hunt_actor(level, hid, 1)
            if p1 == null and cur_room == String(hunt.get("encounter_room", "")):
                p1 = _spawn_grand_hunt_quarry(level, hunt, 1)
            if p1 != null and is_instance_valid(p1):
                var threshold := maxi(1, int(floor(float(p1.max_hp) * 0.50)))
                if int(p1.hp) <= threshold:
                    trigger_grand_hunt_retreat(level, hunt, p1)
        else:
            _ensure_grand_hunt_trails(level, hunt)
            if cur_room == String(hunt.get("lair_room", "")):
                _spawn_grand_hunt_quarry(level, hunt, 2)


static func sync_dynamic_wishes(level: Node) -> void:
    tick_dynamic_wishes(level, 0.0)


static func tick_dynamic_wishes(level: Node, _delta: float) -> void:
    if level == null or not is_instance_valid(level):
        return
    if not bool(level.get("world_mode")) or bool(level.get("world_loading")):
        return
    var flags: Variant = level.get("story_flags")
    if not (flags is Dictionary):
        return
    _tick_fragile_courier(level, flags)
    _tick_grand_hunts(level, flags)
