extends SceneTree
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
## S02 ending-doors beat: the final Boss defeat raises the three ending doors
## with the generated ending-doors chord once; reloading a completed region
## restores the doors silently. Production ch06 level with a probe that records
## the level's sound requests instead of playing them.
class ProbeLevel extends "res://scripts/main_level.gd":
    var played: Array[String] = []
    func _play_sfx(audio_key: String, volume_db: float = -7.0) -> void:
        played.append(audio_key)

const CROWN := "res://data/demo_ch06_silent_crown_core.json"
const KEY := "ch06_beat_ending_doors"
const ECHO_KEY := "ch06_beat_echo_room"
var checks := 0
var failures: Array[String] = []

func _initialize() -> void:
    call_deferred("_run")

func _check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures.append(label)

func _gates(level: Node) -> Array:
    return LEVEL_HOST.children(level).filter(func(child): return child is Area2D and String(child.get_meta("kind", "")) == "ending_gate")

func _level() -> Node:
    var level := (load("res://scenes/Main.tscn") as PackedScene).instantiate()
    level.set_script(ProbeLevel)
    level.set("config_path", CROWN)
    root.add_child(level)
    await preload("res://scripts/world_ready_validation_helper.gd").wait_for(level)
    await process_frame
    return level

## Echo-room beat (manifest ch06_beat_01): the first visit to each of the five
## echo rooms answers with the low bell phrase; other rooms and revisits do not.
func _echo_rooms(level: Node) -> void:
    _check(level.AUDIO.has(ECHO_KEY) and ResourceLoader.exists(String(level.AUDIO[ECHO_KEY])), "the echo-room beat is the generated ch06 bell phrase")
    level.set_process(false)
    level.set_physics_process(false)
    level.player.set_physics_process(false)
    level.visited_rooms.clear()
    level.current_room_id = ""
    var echo_rooms := 0
    var other_rooms := 0
    for room in level.config.get("map_rooms", []):
        var rect: Array = room.get("layout_rect", [])
        if rect.size() != 4:
            continue
        var id := String(room.get("id", ""))
        var before: int = level.played.count(ECHO_KEY)
        level.player.global_position = Vector2(float(rect[0]) + float(rect[2]) * 0.5, float(rect[1]) + float(rect[3]) * 0.5)
        level._update_room_visit()
        if String(level.current_room_id) != id:
            continue
        var rang: bool = level.played.count(ECHO_KEY) == before + 1
        if id.begins_with("echo_"):
            echo_rooms += 1
            _check(rang, "first visit to %s rings the bell phrase once" % id)
        else:
            other_rooms += 1
            _check(level.played.count(ECHO_KEY) == before, "%s is not an echo room and stays quiet" % id)
    _check(echo_rooms == 5 and other_rooms >= 5, "all five echo rooms and the other rooms were walked (%d, %d)" % [echo_rooms, other_rooms])
    var total: int = level.played.count(ECHO_KEY)
    for room in level.config.get("map_rooms", []):
        var rect: Array = room.get("layout_rect", [])
        if rect.size() != 4 or not String(room.get("id", "")).begins_with("echo_"):
            continue
        level.player.global_position = Vector2(float(rect[0]) + float(rect[2]) * 0.5, float(rect[1]) + float(rect[3]) * 0.5)
        level._update_room_visit()
    _check(level.played.count(ECHO_KEY) == total, "revisiting the echo rooms does not ring again")
    level.config["id"] = "demo_ch01_moss_bell_court"
    _check(not level._play_echo_room_beat({"id": "echo_moss"}), "a room named echo_* in another region stays quiet")
    level.config["id"] = "demo_ch06_silent_crown_core"

func _ending_banner(level: Node) -> void:
    var label: Label = level.win_label
    var copy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world_narrative.json")).endings
    for ending: String in ["ending_a", "ending_b", "ending_c"]:
        label.text = String(copy[ending].message)
        label.show()
        await process_frame
        await process_frame
        var bounds := label.get_rect()
        var hud: Control = level.ui_shell
        _check(label.get_line_count() >= 2 and label.get_visible_line_count() == label.get_line_count(),
            "%s conclusion wraps and shows every line" % ending)
        _check(is_equal_approx(bounds.get_center().x, hud.size.x * .5) and bounds.position.x >= 32
            and bounds.end.x <= hud.size.x - 32,
            "%s conclusion remains centered inside the logical HUD" % ending)
        _check(label.text == String(copy[ending].message), "%s keeps the authored conclusion unchanged" % ending)
    # R3: win_label keeps a soft dark copper backing without altering its rect,
    # and freezes win_display_age while a modal overlay (e.g. EndingStoryDesk) is open.
    const HUD := preload("res://scripts/level_hud.gd")
    var backing: Control = label.get_meta("win_backing") as Control if label.has_meta("win_backing") else null
    _check(backing != null and backing.name == "WinLabelBacking" and backing.mouse_filter == Control.MOUSE_FILTER_IGNORE,
        "win_label pairs with a non-blocking engraved copper dark backing")
    label.text = String(copy["ending_b"].message)
    label.show()
    level.active_overlay = "ending_story"
    HUD.tick_win_label(level, 0.0)
    HUD.tick_win_label(level, 10.0)
    _check(label.visible and is_equal_approx(float(label.get_meta("win_display_age", -1.0)), 0.0) and is_equal_approx(label.modulate.a, 0.0),
        "win_label freezes win_display_age and suppresses text alpha while ending_story overlay is open")
    _check(backing != null and not backing.visible,
        "win_label backing stays hidden while a modal overlay covers the HUD")
    level.active_overlay = ""
    HUD.tick_win_label(level, 0.2)
    _check(label.visible and backing != null and backing.visible and is_equal_approx(label.modulate.a, 1.0),
        "closing the overlay reveals win_label with its full reading window intact")
    HUD.tick_win_label(level, 5.55)
    _check(label.visible and label.modulate.a < 0.75 and label.modulate.a > 0.25,
        "win_label fades smoothly after returning to the world")
    HUD.tick_win_label(level, 1.0)
    _check(not label.visible and (backing == null or not backing.visible),
        "win_label and its backing hide cleanly once fade completes")
    label.hide()


func _ending_theater_and_revisit() -> void:
    const DESK := preload("res://scripts/ending_story_desk.gd")
    const ENDING_GATES := preload("res://scripts/ending_gates.gd")
    const HUD := preload("res://scripts/level_hud.gd")
    const READY := preload("res://scripts/world_ready_validation_helper.gd")
    const SAVE := "user://ending_doors_theater_val.json"
    for suffix in ["", ".bak", ".tmp", ".previous"]:
        DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE + suffix))
    var world := (load("res://scenes/World.tscn") as PackedScene).instantiate()
    world.world_resume = false
    world.world_save_path = SAVE
    root.add_child(world)
    await READY.wait_for(world)
    await process_frame
    world.set_process(false)
    world.player.set_physics_process(false)
    for enemy in get_nodes_in_group("enemy"):
        enemy.set_physics_process(false)
    var crown_data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CROWN))
    world._travel_world(CROWN, Vector2(crown_data.player_start[0], crown_data.player_start[1]))
    world.set_process(false)
    world.player.set_physics_process(false)
    await process_frame
    world.story_flags["boss_down_ch06"] = true
    world._spawn_ending_gates()
    await process_frame
    var gates := {}
    for gate in _gates(world):
        gates[String(gate.get_meta("ending", ""))] = gate
    var gate_a: Area2D = gates.get("ending_a") as Area2D
    var gate_b: Area2D = gates.get("ending_b") as Area2D
    var gate_c: Area2D = gates.get("ending_c") as Area2D
    _check(gate_a != null and gate_b != null and gate_c != null, "theater fixture spawns all three crown gates in World mode")
    if gate_a != null and gate_b != null and gate_c != null:
        # Commit ending_b through the full-screen EndingStoryDesk theater.
        world.player.global_position = gate_b.global_position
        DESK.open(world, gate_b)
        await process_frame
        var desk = LEVEL_HOST.find(world, DESK.NAME)
        _check(is_instance_valid(desk) and desk.visible and desk.backdrop_layer != null and desk.backdrop_layer.visible,
            "EndingStoryDesk raises its full-screen theater backdrop layer")
        _check(desk.backdrop_layer.get_viewport() != desk.get_viewport() and desk.backdrop_layer.get_viewport() == world.get_viewport() and not desk.is_ancestor_of(desk.backdrop_layer),
            "EndingTheaterBackdrop mounts on the main viewport behind EndingStoryDesk rather than blinding its subwindow")
        _check(desk.backdrop_curtain != null and desk.backdrop_curtain.visible and desk.backdrop_curtain.size == world.get_viewport_rect().size,
            "EndingTheaterCurtain spans the entire main viewport (%s vs %s)" % [desk.backdrop_curtain.size if desk.backdrop_curtain != null else Vector2.ZERO, world.get_viewport_rect().size])
        var prev_curtain_motion := MOTION.enabled
        MOTION.enabled = true
        desk._process(0.016)
        var curtain_open_redraws: int = desk.backdrop_curtain._motion_redraws
        desk.backdrop_curtain._process(0.05)
        _check(desk.backdrop_curtain._motion_redraws > curtain_open_redraws,
            "EndingTheaterCurtain advances 30Hz pulse while theater is open and DecorativeMotion is enabled")
        MOTION.enabled = prev_curtain_motion
        desk._confirm()
        await process_frame
        _check(String(world.story_flags.get("ending_chosen", "")) == "ending_b" and desk.phase == "epilogue",
            "confirming inside EndingStoryDesk commits ending_b and enters the epilogue theater")
        # win_label must not expire or ghost through modal shade while player reads epilogue + credits.
        HUD.tick_win_label(world, 0.0)
        HUD.tick_win_label(world, 12.0)
        _check(world.win_label.visible and is_equal_approx(world.win_label.modulate.a, 0.0) and is_equal_approx(float(world.win_label.get_meta("win_display_age", -1.0)), 0.0),
            "win_label stays frozen with zero ghosting alpha while EndingStoryDesk epilogue is open")
        while desk.page + 1 < desk.pages.size():
            desk._confirm()
        await process_frame
        _check(desk.summary_panel.visible and not desk.reader.text.contains("──────────") and desk.credits_button.visible,
            "final epilogue page displays structured summary panel without ASCII divider and offers credits roll")
        # Launch in-theater rolling credits without leaving ending_story or opening Settings.
        desk._custom_action(&"credits")
        await process_frame
        await process_frame
        _check(desk.phase == "credits_roll" and desk.visible and world.active_overlay == "ending_story" and not world.ui_shell.settings.visible,
            "credits roll stays inside the ending theater without kicking to Settings")
        _check(desk.credits_scroll.visible and desk.credits_scroll.focus_mode == Control.FOCUS_NONE and desk.credits_content.get_child_count() >= 10,
            "in-theater credits roll populates acknowledgements without trapping gamepad focus on the scroll container")
        var prev_motion := MOTION.enabled
        MOTION.enabled = true
        desk._process(1.0)
        var auto_pos: int = desk.credits_scroll.scroll_vertical
        _check(auto_pos > 12,
            "in-theater credits roll auto-scrolls smoothly when DecorativeMotion is enabled")
        # Small manual wheel/stick back-scroll (<24px) must never snap back and pauses auto-scroll for 1.5s.
        var manual_target := maxi(0, auto_pos - 10)
        desk.credits_scroll.scroll_vertical = manual_target
        desk._process(0.05)
        _check(desk.credits_scroll.scroll_vertical == manual_target,
            "small 10px manual back-scroll is preserved without >24px deadzone snapback")
        desk._process(0.8)
        _check(desk.credits_scroll.scroll_vertical == manual_target,
            "manual scroll pauses auto-scroll during the 1.5s reading hold")
        desk._process(0.8)
        _check(desk.credits_scroll.scroll_vertical > manual_target,
            "auto-scroll resumes smoothly from the manual position after 1.5s")
        # D-pad / ui_down step-scroll works cleanly while buttons keep focus.
        var before_step: int = desk.credits_scroll.scroll_vertical
        var down_event := InputEventAction.new()
        down_event.action = &"ui_down"
        down_event.pressed = true
        desk._on_window_input(down_event)
        _check(desk.credits_scroll.scroll_vertical > before_step,
            "ui_down step-scrolls credits roll cleanly for controller users")
        # Reduced motion still switches OK button to '回到六城' when scrolled to the bottom.
        MOTION.enabled = false
        desk.get_ok_button().text = "跳过致谢"
        var vbar: VScrollBar = desk.credits_scroll.get_v_scroll_bar()
        desk.credits_scroll.scroll_vertical = int(ceil(maxf(0.0, vbar.max_value - vbar.page)))
        desk._process(0.016)
        _check(desk.get_ok_button().text == "回到六城",
            "scrolling to the end of credits switches button to Return to Six Cities even under reduced motion")
        var credits_position: int = desk.credits_scroll.scroll_vertical
        var flags_before_licenses: Dictionary = world.story_flags.duplicate(true)
        desk._custom_action(&"licenses")
        await process_frame
        await process_frame
        var credits_reader: Node = world.ui_shell.get_node_or_null("CreditsReader")
        var license_window: AcceptDialog = null
        if is_instance_valid(credits_reader):
            license_window = credits_reader.get("window") as AcceptDialog
        _check(is_instance_valid(license_window) and license_window.visible,
            "full credits licenses open the real catalog reader")
        if is_instance_valid(license_window):
            license_window.hide()
        await process_frame
        await process_frame
        await process_frame
        _check(desk.visible and desk.phase == "credits_roll" and world.active_overlay == "ending_story"
            and not world.ui_shell.settings.visible and world.player.ui_input_locked,
            "closing the catalog returns to the same locked ending theater, not Settings")
        _check(desk.credits_scroll.scroll_vertical == credits_position and world.story_flags == flags_before_licenses,
            "returning from licenses preserves credits scroll and the ending record")
        if world.active_overlay == "settings":
            world._close_overlays()
            world.active_overlay = "ending_story"
            world._sync_ui_input_lock()
            desk.popup_centered()
        MOTION.enabled = prev_motion
        desk._custom_action(&"back_epilogue")
        await process_frame
        _check(desk.phase == "epilogue" and desk.visible and desk.summary_panel.visible,
            "returning from credits roll restores the final epilogue page cleanly")
        desk.hide()
        await process_frame
        _check(not desk.backdrop_layer.visible and not desk.backdrop_curtain.visible and not desk.backdrop_curtain.is_processing(),
            "closing EndingStoryDesk hides backdrop curtain and stops its process loop")
        var prev_closed_motion := MOTION.enabled
        MOTION.enabled = true
        var closed_redraws: int = desk.backdrop_curtain._motion_redraws
        desk.backdrop_curtain._process(0.25)
        await process_frame
        _check(desk.backdrop_curtain._motion_redraws == closed_redraws,
            "EndingTheaterCurtain performs strictly zero redraws while EndingStoryDesk is hidden")
        MOTION.enabled = prev_closed_motion
        _check(world.active_overlay == "" and world.win_label.visible and is_equal_approx(world.win_label.modulate.a, 1.0),
            "closing the ending theater returns to the world with the ending inscription still fully visible")
        # Same-save alternate ending revisit: unlocked gate_a opens revisit theater without changing canon ending_b.
        var saved_flags: Dictionary = world.story_flags.duplicate(true)
        world.player.global_position = gate_a.global_position
        DESK.open(world, gate_a)
        await process_frame
        _check(desk.visible and desk.revisit_mode and desk.phase == "preview",
            "same-save unlocked alternate crown gate opens in non-destructive revisit preview")
        desk._confirm()
        await process_frame
        _check(desk.phase == "epilogue" and desk.ending == "ending_a" and desk.pages.size() >= 2,
            "confirming revisit enters the alternate ending epilogue theater")
        _check(world.story_flags == saved_flags and String(world.story_flags.get("ending_chosen", "")) == "ending_b",
            "revisiting an alternate ending never mutates canon ending_chosen or story flags")
        desk.hide()
        await process_frame
        # Locked ending_c without all 6 testimonies stays ineligible for revisit until unlocked.
        _check(not bool(ENDING_GATES.can_revisit_alternate_ending(world, "ending_c").get("eligible", false)),
            "ending_c remains locked for revisit until all 6 testimonies are collected")
        world.player.global_position = gate_c.global_position
        DESK.open(world, gate_c)
        await process_frame
        _check(not desk.visible and String(world.story_flags.get("ending_chosen", "")) == "ending_b",
            "ineligible ending_c gate refuses revisit while keeping canon record intact")
        for idx in range(1, 7):
            world.inventory_counts["testimony_%02d" % idx] = 1
        _check(bool(ENDING_GATES.can_revisit_alternate_ending(world, "ending_c").get("eligible", false)),
            "collecting all 6 testimonies unlocks ending_c for same-save revisit")
        DESK.open(world, gate_c)
        await process_frame
        _check(desk.visible and desk.revisit_mode and desk.ending == "ending_c",
            "newly unlocked ending_c opens in revisit theater on the same save")
        desk._confirm()
        await process_frame
        _check(desk.phase == "epilogue" and String(world.story_flags.get("ending_chosen", "")) == "ending_b",
            "experiencing ending_c epilogue preserves canon ending_b intact")
        desk.hide()
        await process_frame
        # 960x600 + English + subtitle_size=26 zero-overflow across preview, final epilogue summary, and credits_roll,
        # plus single non-duplicated English game title in credits.
        const LANGUAGE := preload("res://scripts/ui_language.gd")
        var saved_win_size := root.size
        var saved_win_title := root.title
        var saved_locale := TranslationServer.get_locale()
        var saved_cat: Translation = LANGUAGE.installed
        var saved_sub_size: int = int(world.ui_shell.accessibility.get("subtitle_size", 21))
        root.size = Vector2i(960, 600)
        _check(LANGUAGE.apply("en"), "960x600 EndingStoryDesk check switches to English")
        world.ui_shell.accessibility["subtitle_size"] = 26
        world.ui_shell._apply_accessibility()
        world.ui_shell._fit_viewport()
        await process_frame
        await process_frame
        var vp_screen := root.get_visible_rect()
        DESK.open(world, gate_c)
        await process_frame
        await process_frame
        var preview_rect := Rect2(Vector2(desk.position), Vector2(desk.size))
        _check(vp_screen.encloses(preview_rect),
            "960x600 en +26px EndingStoryDesk preview fits inside viewport (%s in %s)" % [preview_rect, vp_screen])
        desk._confirm()
        while desk.page + 1 < desk.pages.size():
            desk._confirm()
        await process_frame
        await process_frame
        var summary_rect := Rect2(Vector2(desk.position), Vector2(desk.size))
        var summary_inside := Rect2(Vector2.ZERO, Vector2(desk.size))
        var summary_btns_fit := true
        for btn in desk.get_ok_button().get_parent().get_children(true):
            if btn is BaseButton and btn.is_visible_in_tree() and not summary_inside.encloses(btn.get_global_rect()):
                summary_btns_fit = false
        _check(desk.summary_panel.visible and vp_screen.encloses(summary_rect) and summary_btns_fit,
            "960x600 en +26px EndingStoryDesk final summary page fits viewport and keeps buttons inside (%s in %s)" % [summary_rect, vp_screen])
        desk._custom_action(&"credits")
        await process_frame
        await process_frame
        var credits_rect := Rect2(Vector2(desk.position), Vector2(desk.size))
        var credits_inside := Rect2(Vector2.ZERO, Vector2(desk.size))
        var credits_btns_fit := true
        for btn in desk.get_ok_button().get_parent().get_children(true):
            if btn is BaseButton and btn.is_visible_in_tree() and not credits_inside.encloses(btn.get_global_rect()):
                credits_btns_fit = false
        var en_title_count := 0
        for item in desk.credits_content.get_children():
            if item is Label and item.visible and String(item.atr(item.text)) == "Crimson Thread Pilgrimage":
                en_title_count += 1
        _check(vp_screen.encloses(credits_rect) and credits_btns_fit,
            "960x600 en +26px EndingStoryDesk credits roll fits viewport and keeps buttons inside (%s in %s)" % [credits_rect, vp_screen])
        _check(en_title_count == 1,
            "English credits roll displays 'Crimson Thread Pilgrimage' once without duplicate subtitle (count=%d)" % en_title_count)
        desk.hide()
        LANGUAGE.uninstall()
        LANGUAGE.installed = saved_cat
        if saved_cat != null:
            TranslationServer.add_translation(saved_cat)
        if TranslationServer.get_locale() == saved_locale:
            notification(MainLoop.NOTIFICATION_TRANSLATION_CHANGED)
        else:
            TranslationServer.set_locale(saved_locale)
        world.ui_shell.accessibility["subtitle_size"] = saved_sub_size
        world.ui_shell._apply_accessibility()
        root.title = saved_win_title
        root.size = saved_win_size
        await process_frame
        world.ui_shell._fit_viewport()
    preload("res://scripts/audio_retirement.gd").retire_tree(world)
    world.queue_free()
    await process_frame
    await process_frame
    for suffix in ["", ".bak", ".tmp", ".previous"]:
        DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE + suffix))


func _effective_z(node: CanvasItem) -> int:
    var total := 0
    var cur: Node = node
    while cur is CanvasItem:
        var item := cur as CanvasItem
        total += item.z_index
        if not item.z_as_relative:
            break
        cur = cur.get_parent()
    return total


func _ending_gate_craft(level: Node) -> void:
    var by_ending: Dictionary = {}
    for gate in _gates(level):
        by_ending[String(gate.get_meta("ending", ""))] = gate
    var expected_kinds := {
        "ending_a": "sealed_bell_crown",
        "ending_b": "severed_crown_arch",
        "ending_c": "woven_loom_crown"
    }
    var player_sprite := level.player.get_node_or_null("AnimatedSprite2D") as CanvasItem
    var player_idle_z := _effective_z(player_sprite) if player_sprite != null else 0
    var player_run_min_z := -10
    if is_instance_valid(level.player.grounded_run):
        for leg in level.player.grounded_run.legs:
            var foot := leg.get("foot") as CanvasItem
            if foot != null:
                player_run_min_z = mini(player_run_min_z, _effective_z(foot))
    var backdrop_max_z := -82
    if is_instance_valid(level.flat_map_art):
        for bg_name in ["CrownRunbackLandmarks", "Landmark_silent_throne"]:
            var bg_node := level.flat_map_art.get_node_or_null(bg_name) as CanvasItem
            if bg_node != null:
                backdrop_max_z = maxi(backdrop_max_z, _effective_z(bg_node))
    _check(player_idle_z == 0 and player_run_min_z <= -10,
        "player reference z layers remain idle=%d run_min=%d" % [player_idle_z, player_run_min_z])
    var seen_kinds: Dictionary = {}
    var seen_silhouettes: Dictionary = {}
    var seen_crowns: Dictionary = {}
    var seen_glows: Dictionary = {}
    var seen_crests: Dictionary = {}
    var top_y_by_ending: Dictionary = {}
    var span_x_by_ending: Dictionary = {}
    var crown_span_by_ending: Dictionary = {}
    var saved_player_pos: Vector2 = level.player.global_position
    for ending in ["ending_a", "ending_b", "ending_c"]:
        var gate: Area2D = by_ending.get(ending) as Area2D
        _check(gate != null, "%s ending gate exists for craft inspection" % ending)
        if gate == null:
            continue
        var shape_node: CollisionShape2D = null
        for child in gate.get_children():
            if child is CollisionShape2D:
                shape_node = child
                break
        var rect_shape := shape_node.shape as RectangleShape2D if shape_node != null else null
        _check(rect_shape != null and rect_shape.size == Vector2(150, 150),
            "%s ending gate keeps original 150x150 interaction box" % ending)
        var sprite := gate.get_node_or_null("EndingGateSprite") as Sprite2D
        var atlas_path := (sprite.texture as AtlasTexture).atlas.resource_path if sprite != null and sprite.texture is AtlasTexture and (sprite.texture as AtlasTexture).atlas != null else ""
        _check(atlas_path.contains("original_interactables"), "%s retains original archway sprite base" % ending)
        var craft := gate.get_node_or_null("EndingGateCraft") as Node2D
        var glow := gate.get_node_or_null("EndingGateGlow") as Line2D
        var crest := gate.get_node_or_null("EndingGateCrest") as Line2D
        _check(craft != null and craft.get_child_count() == 0,
            "%s attaches a non-colliding bespoke crown craft silhouette node" % ending)
        _check(glow != null and glow.points.size() >= 8 and crest != null and crest.points.size() >= 6,
            "%s keeps distinct glow and crest contours" % ending)
        # All door visual children must stay strictly behind Player stationary (0) and running far foot (-10),
        # and strictly in front of throne room backdrops (-82..-120).
        var visual_count := 0
        var all_behind_player := true
        var all_in_front_of_backdrop := true
        for child in gate.get_children():
            if not (child is CanvasItem) or child is CollisionShape2D or String(child.name) == "Wayfinding":
                continue
            visual_count += 1
            var eff_z := _effective_z(child as CanvasItem)
            if eff_z >= player_idle_z or eff_z >= player_run_min_z:
                all_behind_player = false
            if eff_z <= backdrop_max_z:
                all_in_front_of_backdrop = false
        _check(visual_count == 4 and all_behind_player and all_in_front_of_backdrop,
            "%s all four door visual layers stay strictly behind Player (0/-10) and in front of backdrop (%d)" % [ending, backdrop_max_z])
        if sprite != null and craft != null and glow != null and crest != null:
            var sz := _effective_z(sprite)
            var cz := _effective_z(craft)
            var gz := _effective_z(glow)
            var rz := _effective_z(crest)
            _check(sz < cz and cz < gz and gz < rz and rz < player_run_min_z,
                "%s internal door layer order (%d < %d < %d < %d < %d)" % [ending, sz, cz, gz, rz, player_run_min_z])
        var wayfinding := gate.get_node_or_null("Wayfinding") as CanvasItem
        _check(wayfinding != null and _effective_z(wayfinding) > player_idle_z,
            "%s proximity wayfinding prompt remains readable above the player" % ending)
        if craft == null or glow == null or crest == null:
            continue
        _check(not ("emblem_segments" in craft),
            "%s removes unused test-only emblem_segments property" % ending)
        _check(LEVEL_HOST.of(craft) == level,
            "%s EndingGateCraft resolves real level host through ancestor chain" % ending)
        var craft_kind := String(craft.get("craft_kind"))
        var silhouette: PackedVector2Array = craft.get("silhouette_polygon")
        var crown: PackedVector2Array = craft.get("crown_points")
        _check(craft_kind == expected_kinds[ending] and String(craft.get_meta("craft_kind", "")) == craft_kind,
            "%s uses dedicated crown craft kind %s" % [ending, expected_kinds[ending]])
        _check(silhouette.size() >= 10 and crown.size() >= 7,
            "%s authors real rendered crown silhouette geometry (%d/%d)" % [ending, silhouette.size(), crown.size()])
        seen_kinds[craft_kind] = true
        seen_silhouettes[str(silhouette)] = true
        seen_crowns[str(crown)] = true
        seen_glows[str(glow.points)] = true
        seen_crests[str(crest.points)] = true
        var min_x := INF
        var max_x := -INF
        var min_y := INF
        for pt in silhouette:
            min_x = minf(min_x, pt.x)
            max_x = maxf(max_x, pt.x)
            min_y = minf(min_y, pt.y)
        top_y_by_ending[ending] = min_y
        span_x_by_ending[ending] = max_x - min_x
        var crown_min_x := INF
        var crown_max_x := -INF
        for pt in crown:
            crown_min_x = minf(crown_min_x, pt.x)
            crown_max_x = maxf(crown_max_x, pt.x)
        crown_span_by_ending[ending] = crown_max_x - crown_min_x
        if ending == "ending_a":
            _check(glow.closed and is_equal_approx(absf(min_x), max_x) and min_y <= -80.0,
                "ending_a sealed bell-crown keeps a closed symmetric cupola contour")
        elif ending == "ending_b":
            var cleft_y := -INF
            for pt in silhouette:
                if absf(pt.x) <= 2.0:
                    cleft_y = maxf(cleft_y, pt.y)
            _check(not glow.closed and cleft_y > min_y + 30.0 and crown_min_x < -40.0 and crown_max_x > 40.0,
                "ending_b severed crown splits open cleanly below its fractured wing tips")
        else:
            _check(glow.closed and crest.closed, "ending_c woven loom crown closes both loom halo and diamond crest")
        # Move camera onto this gate so DecorativeMotion viewport check sees it on-screen.
        level.player.global_position = gate.global_position
        if level.player.has_method("reset_camera_after_arrival"):
            level.player.reset_camera_after_arrival()
        var cam := level.player.get_node_or_null("Camera2D") as Camera2D
        if cam != null:
            cam.force_update_scroll()
        await process_frame
        var prev_enabled := MOTION.enabled
        var prev_overlay := String(level.active_overlay)
        MOTION.enabled = true
        level.active_overlay = ""
        var start_elapsed := float(craft.get("elapsed"))
        craft._process(0.05)
        var live_elapsed := float(craft.get("elapsed"))
        _check(live_elapsed > start_elapsed,
            "%s crown craft advances glow pulse when visible and unpaused" % ending)
        level.active_overlay = "map"
        craft._process(0.08)
        _check(is_equal_approx(float(craft.get("elapsed")), live_elapsed),
            "%s crown craft freezes glow pulse while map overlay is open" % ending)
        level.active_overlay = ""
        # Reduced motion must freeze the decorative glow pulse without altering silhouette or box.
        MOTION.enabled = false
        craft._process(1.0)
        _check(is_equal_approx(float(craft.get("elapsed")), live_elapsed),
            "%s crown craft freezes glow pulse under reduced motion" % ending)
        MOTION.enabled = prev_enabled
        level.active_overlay = prev_overlay
    level.player.global_position = saved_player_pos
    _check(seen_kinds.size() == 3 and seen_silhouettes.size() == 3 and seen_crowns.size() == 3,
        "all three ending doors have pairwise distinct crown craft silhouettes")
    _check(seen_glows.size() == 3 and seen_crests.size() == 3,
        "all three ending doors have pairwise distinct glow and crest contours")
    _check(float(top_y_by_ending.get("ending_c", 0.0)) < float(top_y_by_ending.get("ending_a", 0.0))
        and float(span_x_by_ending.get("ending_c", 0.0)) > float(span_x_by_ending.get("ending_a", 0.0))
        and float(crown_span_by_ending.get("ending_c", 0.0)) > float(crown_span_by_ending.get("ending_a", 0.0)),
        "ending_c loom shuttle crown rises taller and spans wider than ending_a sealed bell crown")


func _run() -> void:
    var level := await _level()
    _check(level.AUDIO.has(KEY) and ResourceLoader.exists(String(level.AUDIO[KEY])), "the beat is the generated ch06 ending-doors chord")
    _check(not level.played.has(KEY) and _gates(level).is_empty(), "no doors and no chord before the final defeat")
    level._on_enemy_died("validation_final_boss", true, "silent_crown_core")
    await process_frame
    _check(_gates(level).size() == 3, "the final defeat raises the three ending doors (%d)" % _gates(level).size())
    await _ending_gate_craft(level)
    _check(level.played.count(KEY) == 1, "the doors appear with the ending-doors chord once (%d)" % level.played.count(KEY))
    level._on_enemy_died("validation_final_boss", true, "silent_crown_core")
    level._spawn_ending_gates()
    _check(level.played.count(KEY) == 1, "a repeated defeat call or spawn request does not replay it")
    preload("res://scripts/audio_retirement.gd").retire_tree(level)
    level.queue_free()
    await process_frame
    await process_frame
    # A revisit of the completed region restores the doors without the chord
    # (the region publish path), in a fresh level.
    var revisit := await _level()
    revisit.demo_complete = true
    revisit._spawn_ending_gates()
    _check(_gates(revisit).size() == 3 and not revisit.played.has(KEY), "restored doors on a revisit stay silent")
    await _ending_banner(revisit)
    await _echo_rooms(revisit)
    preload("res://scripts/audio_retirement.gd").retire_tree(revisit)
    revisit.queue_free()
    await process_frame
    await process_frame
    await _ending_theater_and_revisit()
    _check(await preload("res://scripts/audio_retirement.gd").drain(self, 3000), "level audio is released before exit")
    if failures.is_empty():
        print("ENDING_DOORS_BEAT_PASS checks=%d" % checks)
    else:
        for label in failures:
            push_error(label)
        print("ENDING_DOORS_BEAT_FAIL failures=%d checks=%d" % [failures.size(), checks])
    call_deferred("quit", 0 if failures.is_empty() else 1)
