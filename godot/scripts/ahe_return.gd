extends "res://scripts/ahe_return_art.gd"
## Environmental consequences of Bring Their Names Home. These sites never
## award testimony, spend inventory, or complete a conversation for the player.
const HOST := preload("res://scripts/level_host.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const AUDIO := preload("res://scripts/level_audio.gd")
const COURT := "demo_ch01_moss_bell_court"
const CANAL := "demo_ch02_rain_foundry_canal"
const ARCHIVE := "demo_ch03_saltwhite_archive"
const DRAIN := "action_gate_upgrade_thread_dash_1_action_gate"
const PUMP := "action_gate_upgrade_silk_wall_grip_2_action_gate"
const KNOT := "ahe_knotted_thread"
const HEARD := "quest_bring_names_canal_heard"
const COPY := "quest_bring_names_archive_heard"
const HOME := "quest_bring_names_complete"
const RUBBING := "ahe_archive_rubbing"
const COUNTERPRINT := "ahe_archive_counterprint"
const GUTTER_BADGE := "col_worker_badge_1"
const CALL_VOICE := "res://assets/audio/npc_insect_language_v1/npc_threadsmith_apprentice/reassure.wav"
const PAGE_SECONDS := 5.0

var working := false
var knotted := false
var heard := false
var copied := false
var returned := false
var badge := false
var rubbing := false
var counterprint := false
var boat := Vector2.ZERO
var call_line := ""
var call_age := 0.0
var page_left := 0.0
var _last_strike := 0
var _pan_down := false
var _pan_point := Vector2.ZERO
var _called := 0
var _tick := 0.0
var _time := 0.0
var _moving := true
var _bookcase: Node2D
var _shelf_exposed := false
var _scale: Node2D

static func attach(level: Node, parent: Node) -> void:
    if not level.world_mode:
        return
    match String(level.config.get("id", "")):
        COURT:
            _place(parent, "AheMuster", Vector2(1528, 3528))
            _place(parent, "AheWheel", Vector2(8481, 337))
        CANAL:
            _place(parent, "AheBoat", Vector2(1460, 816))
            _place(parent, "AhePiston", Vector2(7982, 1036))
            _place(parent, "AheOutlet", Vector2(2980, 3263))
        ARCHIVE:
            var shelf := parent.get_node_or_null("ArchiveGreenhouseGimmicks/bookcase_tier1_gate") as Node2D
            if is_instance_valid(shelf):
                var leaf = _place(parent, "AhePage", shelf.position)
                leaf._bookcase = shelf
                leaf._scale = shelf.get_node_or_null("../scale_tier1_central")
            _place(parent, "AheDesk", Vector2(1634, 1308))
        _:
            return
    _place(parent, "AheWrist", Vector2.ZERO, 2)

static func _place(parent: Node, id: String, point: Vector2, depth: int = -2):
    var site = new()
    site.name = id
    site.position = point
    site.z_index = depth
    parent.add_child(site)
    return site

func _process(delta: float) -> void:
    # A region can remove the gimmick container one frame before this sibling.
    # Its final queued draw must not follow a reference into that old tree.
    if name == &"AhePage" and not is_instance_valid(_bookcase):
        hide()
        set_process(false)
        return
    var level := HOST.of(self)
    if not is_instance_valid(level) or not HOST.owns(level, self) or level.world_loading \
            or level.chapter_transitioning or not is_instance_valid(level.player) or not is_visible_in_tree():
        return
    if name == &"AheWrist":
        _follow_wrist(level, level.story_flags)
        return
    if not level._can_interact_with_world() or level._walking_world_passage():
        return
    var near: Vector2 = level.player.position - position
    if absf(near.x) > 1100.0 or absf(near.y) > 800.0:
        _called = 0
        call_line = ""
        return
    # Reduced motion still receives every state, sound and physical consequence.
    # The clock throttles drawing only. An accepted strike must never be missed.
    var elapsed := minf(delta, 0.1)
    if name == &"AhePage":
        _check_press(level, elapsed)
    _tick += elapsed
    if _tick < MOTION.FRAME_SECONDS:
        return
    elapsed = _tick - fmod(_tick, MOTION.FRAME_SECONDS)
    _tick -= elapsed
    _moving = MOTION.enabled and (not is_instance_valid(level.ui_shell) or level.ui_shell.accessibility.get("flash_enabled", true))
    if _moving:
        _time += elapsed
    var flags: Dictionary = level.story_flags
    var was_heard := heard
    returned = flags.get(HOME, false)
    heard = flags.get(HEARD, false)
    copied = flags.get(COPY, false)
    knotted = flags.get(KNOT, false)
    rubbing = flags.get(RUBBING, false)
    counterprint = flags.get(COUNTERPRINT, false)
    match name:
        &"AheMuster", &"AheWheel":
            working = flags.get(DRAIN, false)
            if name == &"AheMuster":
                var canal: Dictionary = level.world_state.data.regions.get(CANAL, {})
                badge = canal.get("collected_ids", {}).get(GUTTER_BADGE, false)
                _roll_call(level, elapsed)
        &"AhePiston", &"AheOutlet", &"AheBoat":
            var started: bool = flags.get(PUMP, false)
            if started != working:
                _time = 0.0
                working = started
            if name == &"AheBoat":
                badge = level.world_collected_ids.get(GUTTER_BADGE, false)
                if heard and not was_heard:
                    _time = 0.0
                boat = boat_position(_time, working, _moving, badge)
    queue_redraw()

func _follow_wrist(level: Node, flags: Dictionary) -> void:
    var tied: bool = flags.get(KNOT, false) and not flags.get(HOME, false) and level.player.hp > 0 and level.player.visible
    if tied:
        position = level.player.position + Vector2(13 * level.player.facing, -33)
        scale.x = level.player.facing
    if knotted != tied:
        knotted = tied
        queue_redraw()

func _roll_call(level: Node, elapsed: float) -> void:
    if level.current_room_id != "first_bell_shrine":
        call_line = ""
        if absf(level.player.position.x - 1620.0) > 310.0:
            _called = 0
        return
    call_age += elapsed
    var verse := 2 if returned else 1 if working else 0
    if verse <= _called:
        if call_age > 3.6:
            call_line = ""
        return
    # The one-time seal celebration occupies the centre of the screen and
    # has its own sound. Let it finish or be dismissed before the local reply.
    var ritual := preload("res://scripts/ritual_setpieces.gd").find_controller(level)
    if is_instance_valid(ritual) and ritual.weaver_awakening_active:
        call_line = ""
        return
    _called = verse
    call_age = 0.0
    call_line = "阿禾、时岚、舟九。" if returned else "阿禾？"
    # A local answer, not a rewrite of the ending. With the network severed
    # the apprentice can still speak. The old bell itself stays silent.
    if not level._should_autoplay_audio() or not is_instance_valid(level.audio_director):
        return
    if not level.audio_director.npc_landmarks_enabled:
        return
    if returned and not level.story_flags.get("ending_b_done", false):
        AUDIO.play_sfx(level, "ahe_muster", -10.0, level.AUDIO.shrine_rest_ch01, 0.82)
    AUDIO.play_sfx(level, "ahe_answer", -7.0 if returned else -11.0, CALL_VOICE, 1.0 if returned else 0.92)

func _check_press(level: Node, elapsed: float) -> void:
    page_left = maxf(0.0, page_left - elapsed)
    _shelf_exposed = _bookcase.slid and not _bookcase.moving
    # Only the production bookcase's completed travel and actual loaded pan
    # count. A second strike shows the row again and can retry a failed write.
    if _shelf_exposed and _last_strike != _bookcase.strike_count:
        _last_strike = _bookcase.strike_count
        page_left = PAGE_SECONDS
        _remember(level, RUBBING)
    # A previously saved rubbing still fits the scale on a later visit.
    if not is_instance_valid(_scale) or not is_instance_valid(_scale.left_pan) or not is_instance_valid(_scale.right_pan):
        _pan_down = false
        return
    var down: bool = absf(_scale.offset) >= _scale.max_travel * 0.5
    var raised: Node2D = _scale.right_pan if _scale.offset > 0.0 else _scale.left_pan
    _pan_point = to_local(raised.global_position) + Vector2(0, -46)
    if down and not _pan_down and level.story_flags.get(RUBBING, false):
        page_left = PAGE_SECONDS
        _remember(level, COUNTERPRINT)
    _pan_down = down

func _remember(level: Node, key: String) -> void:
    if level.story_flags.get(key, false):
        return
    var next: Dictionary = level.story_flags.duplicate()
    next[key] = true
    var write: Dictionary = level._persist_world_change({"story_flags": next})
    if write.ok:
        level.world_state.data = write.candidate
        level.story_flags = next
        level._play_sfx("pickup_cloth", -8.0)
    else:
        level._toast("拓纸还没收好。再敲一次书架或踩下秤盘。")

func _draw() -> void:
    match name:
        &"AheWrist":
            if knotted:
                draw_knot(Vector2.ZERO, 0.62)
        &"AheMuster":
            draw_muster(working, knotted, heard, copied, returned, badge, rubbing, call_line, _time)
        &"AheWheel":
            draw_wheel(Vector2.ZERO, working, _time)
        &"AheBoat":
            draw_canal(boat, working, badge, heard, _time)
        &"AhePiston", &"AheOutlet":
            draw_pump(working, name == &"AheOutlet", _time)
        &"AhePage":
            draw_archive(_shelf_exposed, page_left, rubbing, counterprint, _pan_down, _pan_point, _time)
        &"AheDesk":
            if rubbing or copied:
                for x in [-24, 24]:
                    _chain(x, -146, -36)
                draw_leaf(Vector2.ZERO, copied, counterprint)
