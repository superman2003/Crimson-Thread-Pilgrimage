extends SceneTree
const LEVEL_HOST := preload("res://scripts/level_host.gd")
## Real Player input along the full connector, with fixture endpoint placement.
## The tube has no encounters; this is not six-region combat acceptance.
const SAVE := "user://world_passage_validation.json"
const PASSAGE := preload("res://scripts/world_passage.gd")
const ROUTES := preload("res://scripts/world_routes.gd")
const COORD := preload("res://scripts/world_coordinates.gd")
const STATE := preload("res://scripts/world_state.gd")
const UI_LANGUAGE := preload("res://scripts/ui_language.gd")
const WAYFINDING := preload("res://scripts/world_wayfinding.gd")
var scene: Node
var checks := 0
var failures: Array[String] = []

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    scene = load("res://scenes/World.tscn").instantiate()
    scene.world_resume = false
    scene.world_save_path = SAVE
    root.add_child(scene)
    await preload("res://scripts/world_ready_validation_helper.gd").wait_for(scene)
    current_scene = scene
    await _frames(4)
    scene.process_mode = Node.PROCESS_MODE_DISABLED
    var passage: Node = scene.world_passage
    var host_id := scene.get_instance_id()
    var player_id: int = scene.player.get_instance_id()
    var build_id: int = scene.build_system.get_instance_id()
    var origin_id: String = scene.config.id
    var portal: Node = LEVEL_HOST.find(scene, "moss_rain_pipe")
    if not await _jump_past_mouth(portal, passage):
        scene.free()
        await _frames(3)
        quit(1)
        return
    scene.player.hp = 3
    scene.player.energy = 41
    scene.currency_count = 97
    scene.player.dash_cooldown = 1.1
    scene.player.global_position = portal.global_position
    var checkpoint_bytes := FileAccess.get_file_as_bytes(SAVE)
    var clock: RefCounted = scene.journey_clock
    scene.world_write_error_shown = true # An earlier autosave already warned the player.
    scene.world_save_failure_injected_for_validation = true
    var entered: bool = passage.begin("moss_rain_pipe")
    _check(not entered and not passage.active and not scene.world_loading and scene.world_loader.phase == "idle",
        "failed departure checkpoint leaves the player at the mouth")
    _check(scene.currency_count == 97 and FileAccess.get_file_as_bytes(SAVE) == checkpoint_bytes,
        "failed departure retains earned currency and the last durable checkpoint")
    _check(scene.toast_label.text == scene.world_loader.last_error and not scene.toast_label.text.is_empty(),
        "a deliberate failed entry explains how to retry even after an earlier write error")
    if entered:
        scene.free()
        quit(1)
        return
    scene.world_save_failure_injected_for_validation = false
    var enemy_visibility_before := {}
    for enemy in get_nodes_in_group("enemy"):
        if LEVEL_HOST.owns(scene, enemy): enemy_visibility_before[enemy.get_instance_id()] = enemy.visible
    var mouth_wayfinding: Node2D = portal.get_node("Wayfinding")
    mouth_wayfinding._process(0)
    var zh_caption: String = mouth_wayfinding.interaction_caption
    var mouth_caption: Node2D = mouth_wayfinding._caption_layer()
    _check(mouth_caption.visible and zh_caption.begins_with("F · 通行："), "mouth caption starts locally available")
    _check(passage.begin("moss_rain_pipe"), "physical pipe enters at authored endpoint")
    _check(scene.player_world_position() == COORD.to_world(origin_id, portal.global_position), "entry does not teleport")
    _check(not passage.begin("moss_rain_pipe"), "double entry rejected")
    _check(scene.player.hp == 3 and scene.player.energy == 41 and scene.player.dash_cooldown == 1.1, "entry preserves resources and cooldown")
    _check(not scene.player._can_start_action(), "source actors cannot be attacked while frozen")
    _check(not scene.ui_canvas.visible, "source UI hidden in pipe")
    _check(not mouth_caption.visible, "frozen mouth F caption is explicitly hidden")
    _check(not mouth_wayfinding.nearby and mouth_wayfinding.interaction_caption.is_empty()
        and is_equal_approx(mouth_wayfinding.self_modulate.a, WAYFINDING.DISTANT_SIGN_ALPHA),
        "frozen source plaque clears nearby state and dims to distant alpha during transit")
    _check(passage.passage_cue != null and passage.passage_cue.visible
        and passage.passage_cue.direction == Vector2.RIGHT and passage.passage_cue.symbol == "forge"
        and PASSAGE.is_text_free_cue(passage.passage_cue),
        "stationary player sees one in-world forward sign without a text HUD")
    # W00 stage 6: the room stays on screen at the mouth; it only stops.
    _check(scene.chapter_terrain.visible and scene.cave_world.visible and scene.chapter_terrain.process_mode == Node.PROCESS_MODE_DISABLED and scene.cave_world.process_mode == Node.PROCESS_MODE_DISABLED, "source terrain stays visible but stopped in the pipe")
    var shown_enemies := 0
    var region_enemies := 0
    for enemy in get_nodes_in_group("enemy"):
        if LEVEL_HOST.owns(scene, enemy):
            region_enemies += 1
            if enemy.is_visible_in_tree(): shown_enemies += 1
    _check(region_enemies > 0 and shown_enemies == 0, "frozen source enemies are hidden in the pipe (%d of %d shown)" % [shown_enemies, region_enemies])
    _check(passage.get_index() > scene.region_root.get_index() and passage.get_index() < scene.player.get_index(), "tube draws above the frozen room and below the player")
    var before := FileAccess.get_file_as_string(SAVE)
    scene._save_world()
    _check(FileAccess.get_file_as_string(SAVE) == before, "pipe position is not written as checkpoint")
    var journal: Dictionary = scene.world_state.data.duplicate(true)
    var trap := Area2D.new()
    trap.set_meta("damage", 99)
    trap.set_meta("kind", "currency")
    trap.set_meta("amount", 999)
    scene._on_hazard_body_entered(scene.player, trap)
    scene._on_collectible_body_entered(scene.player, trap)
    trap.free()
    _check(scene.player.hp == 3 and scene.currency_count == 97, "frozen source signals cannot hurt or reward")
    _check(scene.world_state.data == journal, "unwalked destination stays unexplored")
    var flags_before: Dictionary = scene.story_flags.duplicate(true)
    scene._on_ability_action("thread_dash", scene.player.global_position, Vector2.RIGHT)
    scene._defer_region_call("_record_death_cache")
    await _frames(2)
    _check(passage.passage_cue != null and passage.passage_cue.visible and not passage.passage_cue.is_processing(),
        "entry sign persists while idle without a live interaction area")
    _check(scene.story_flags == flags_before and scene.world_state.data.death_cache.is_empty(), "tube actions/deferred callbacks cannot mutate source progression")
    # Explicit cancellation is allowed to return to the entry, not the far end.
    # Let staged background build run for a few frames, then verify cancel
    # returns loader.phase to idle on the same frame so immediate re-entry succeeds.
    await _frames(4)
    passage._return_to_source(true)
    _check(not passage.active and not scene.world_loading and scene.world_loader.phase == "idle",
        "cancel from staged passage immediately returns loader phase to idle")
    _check(passage.begin("moss_rain_pipe"), "immediate same-frame re-entry after staged cancel is accepted")
    passage._return_to_source(true)
    await _frames(3)
    _check(not passage.active and scene.player.global_position == portal.global_position, "cancel returns to source endpoint")
    _check(scene.ui_canvas.visible and scene.player.collision_layer == 1, "cancel restores UI and collision")
    _check(mouth_caption.visible and passage.passage_cue == null and not passage.has_node("PassageEntryCue"),
        "cancel retires the passage cue and restores the source caption")
    mouth_wayfinding._process(0)
    _check(mouth_wayfinding.interaction_caption == zh_caption, "cancel keeps Chinese source portal caption intact")
    # English locale: hide frozen English caption in transit, show pure-icon cue,
    # and restore the translated caption cleanly on cancel.
    _check(UI_LANGUAGE.apply("en"), "English translation applies for passage cue check")
    mouth_wayfinding._process(0)
    var en_caption: String = mouth_wayfinding.interaction_caption
    _check(en_caption.begins_with("F · Travel:") and en_caption != zh_caption,
        "English locale translates source portal caption before entry")
    _check(passage.begin("moss_rain_pipe"), "English locale enters physical pipe at authored endpoint")
    _check(not mouth_caption.visible, "English locale hides frozen mouth caption during transit")
    _check(passage.passage_cue != null and passage.passage_cue.visible
        and passage.passage_cue.direction == Vector2.RIGHT and passage.passage_cue.symbol == "forge"
        and PASSAGE.is_text_free_cue(passage.passage_cue),
        "English locale shows the same text-free direction cue")
    passage._return_to_source(true)
    await _frames(3)
    mouth_wayfinding._process(0)
    _check(mouth_caption.visible and mouth_wayfinding.interaction_caption == en_caption
        and passage.passage_cue == null and not passage.has_node("PassageEntryCue"),
        "English cancel restores translated source caption and clears the cue")
    UI_LANGUAGE.apply("zh_CN")
    mouth_wayfinding._process(0)
    _check(mouth_wayfinding.interaction_caption == zh_caption, "restoring Chinese returns original source caption")
    # Disabling compact_hud keeps the frozen source plaque at full opacity while still clearing nearby/caption.
    var saved_compact_pref: bool = bool(scene.ui_shell.accessibility.get("compact_hud", true))
    scene.ui_shell.accessibility["compact_hud"] = false
    mouth_wayfinding._process(0)
    _check(passage.begin("moss_rain_pipe"), "full-HUD entry admits physical pipe")
    _check(not mouth_caption.visible and not mouth_wayfinding.nearby and is_equal_approx(mouth_wayfinding.self_modulate.a, 1.0),
        "frozen source plaque respects compact_hud=false by keeping full opacity while clearing nearby")
    passage._return_to_source(true)
    await _frames(2)
    scene.ui_shell.accessibility["compact_hud"] = saved_compact_pref
    mouth_wayfinding._process(0)
    _check_cardinal_direction_cues(passage)
    _check_near_vertical_tube_and_landing_material(passage)

    var changed_after := 0
    for enemy in get_nodes_in_group("enemy"):
        if LEVEL_HOST.owns(scene, enemy) and enemy_visibility_before.get(enemy.get_instance_id(), enemy.visible) != enemy.visible: changed_after += 1
    _check(changed_after == 0 and scene.chapter_terrain.process_mode != Node.PROCESS_MODE_DISABLED and scene.cave_world.process_mode != Node.PROCESS_MODE_DISABLED, "cancel restores every enemy's visibility and resumes the room (%d changed)" % changed_after)
    _check(scene.player._can_start_action(), "cancel restores combat input")
    # Walk back over the mouth rather than teleporting: real collision/input.
    _check(passage.begin("moss_rain_pipe"), "reenter for physical reversal")
    _check(not mouth_caption.visible and passage.passage_cue != null and passage.passage_cue.visible,
        "reentry hides source caption and shows entry cue before reversal")
    await _walk(-1, false)
    _check(String(scene.config.id) == origin_id and not passage.active, "walking backwards exits into source")
    _check(mouth_caption.visible and not mouth_wayfinding.nearby and mouth_wayfinding.interaction_caption.is_empty()
        and passage.passage_cue == null and not passage.has_node("PassageEntryCue"),
        "walking backwards restores caption layer without a stale 1-frame nearby flash")
    for portal_id in ["moss_rain_pipe", "rain_moss_pipe"]:
        portal = LEVEL_HOST.find(scene, portal_id)
        if portal == null:
            _check(false, "expected portal exists " + portal_id)
            quit(1)
            return
        scene.player.global_position = portal.global_position # fixture placement
        var start: Vector2 = scene.player_world_position()
        # Use the authored entry action at each side.
        scene.world_platforms.warm(scene, scene.player.global_position)
        scene.cave_world.warm_collision_focus(scene.player.global_position)
        scene.chapter_terrain.warm_focus(scene.player.global_position)
        scene.player.process_mode = Node.PROCESS_MODE_ALWAYS
        await _frames(12)
        var direction := 1 if portal_id == "moss_rain_pipe" else -1
        var loop_wayfinding: Node2D = portal.get_node("Wayfinding")
        loop_wayfinding._process(0)
        var loop_caption: Node2D = loop_wayfinding._caption_layer()
        _check(loop_caption.visible, portal_id + ": source caption starts visible before entry")
        if bool(portal.get_meta("world_portal_data", {}).get("interact_to_enter", false)):
            scene._try_interact()
        else:
            Input.action_press("move_right" if direction > 0 else "move_left")
            for frame in range(30):
                passage.try_walk_entry()
                if passage.active:
                    break
                await _frames()
        _check(passage.active, "authored entry admits " + portal_id)
        _check(not loop_caption.visible, portal_id + ": frozen source caption is hidden in transit")
        _check(passage.passage_cue != null and passage.passage_cue.visible
            and passage.passage_cue.direction == Vector2(direction, 0)
            and passage.passage_cue.symbol == ("forge" if direction > 0 else "bell")
            and PASSAGE.is_text_free_cue(passage.passage_cue),
            "each authored mouth points to the correct destination")
        scene.player.process_mode = Node.PROCESS_MODE_INHERIT
        # Invalidate after admission while ordinary prefetch is suspended.
        var route_generation := ROUTES._cache_generation
        ROUTES._cached_stamp = -1
        ROUTES.sync_manifest_parses = 0
        _check(ROUTES.cached_config_path(passage.destination_id).is_empty(), "stale terminal destination cannot be resolved from cache")
        await _walk(direction, true)
        _check(ROUTES.cache_is_current() and ROUTES.cached_generation() > route_generation, "terminal refreshes routes without abandoning the connector")
        _check(ROUTES.sync_manifest_parses == 0 and not bool(scene.world_loader.last_transition.get("route_manifest_worker_is_main", true)), "terminal route refresh stays on the sole worker")
        var target := "demo_ch02_rain_foundry_canal" if direction > 0 else origin_id
        _check(String(scene.config.id) == target, "full walk reaches " + target)
        _check(passage.passage_cue == null and not passage.has_node("PassageEntryCue"),
            "arrival leaves no connector cue on the destination")

        _check(bool(passage.last_result.get("arrived", false)) and float(passage.last_result.get("distance", 0)) >= 8500, "full 8540px connector traversed by physics")
        # This walk invalidates the route manifest after admission, so the hidden
        # build cannot validate its destination: the terminal falls back to the
        # ordinary budgeted load. (world_passage_network covers the hidden build.)
        _check(not bool(passage.last_result.get("staged", false)) and walk_loading_frames > 0, "stale-manifest hidden build falls back to the terminal load")
        print("PASSAGE_STAGED_FALLBACK direction=%d terminal_wait_frames=%d staging_wall_ms=%.1f handover_switch_ms=%.1f" % [direction, int(passage.last_result.get("terminal_wait_frames", -1)), float(scene.world_loader.last_transition.get("staging_wall_usec", 0)) / 1000.0, float(scene.world_loader.last_transition.get("handover_switch_usec", 0)) / 1000.0])
        _check(scene.get_instance_id() == host_id and scene.player.get_instance_id() == player_id and scene.build_system.get_instance_id() == build_id, "host player build identities survive terminal loading")
        _check(clock != null and scene.journey_clock == clock, "the same journey keeps counting play time after staged arrival")
        _check(scene.player.hp == 3 and scene.player.energy == 41 and scene.currency_count == 97, "full walk preserves HP energy currency")
        _check(scene.player.collision_layer == 1 and scene.player.collision_mask != 64 and passage.get_child_count() == 0, "arrival clears tube physics and restores mask")
        _check(scene.player_world_position().distance_to(passage.last_result.get("world_position", Vector2.INF)) < 0.1, "terminal rebase preserves world position")
        # W00 stage 1c: the region container is persistent. Arrival must leave it
        # live and visible, with the destination's nodes inside it and unfrozen.
        var region: Node2D = scene.region_root
        _check(region != null and region.get_parent() == scene and region.visible and region.process_mode == Node.PROCESS_MODE_INHERIT, "region container stays live and visible after arrival")
        # Only enemies suspended by distance may be disabled; a node left over from
        # the passage freeze would be a disabled non-enemy.
        var frozen_after: Array[String] = []
        for node in region.get_children():
            if node.process_mode == Node.PROCESS_MODE_DISABLED and not node.is_in_group("enemy"): frozen_after.append(String(node.name))
        _check(region.get_child_count() > 20 and frozen_after.is_empty(), "destination nodes live in the container and none stays frozen (%s of %d)" % [",".join(frozen_after), region.get_child_count()])
        var saved := STATE.new()
        _check(saved.read(SAVE) and saved.data.current_region == target, "completed target is restartable")
        _check(scene.player_world_position().distance_to(start) > 8500, "world distance is traversed rather than paired teleport")
    # Gate fixtures exercise the live source descriptor, not just the registry.
    portal = LEVEL_HOST.find(scene, "moss_rain_pipe")
    scene.player.global_position = portal.global_position
    for descriptor in scene.config.interactives:
        if String(descriptor.get("id", "")) != "moss_rain_pipe":
            continue
        descriptor["required_ability"] = "lantern_phase"
        _check(not passage.begin("moss_rain_pipe") and not passage.active, "physical entry respects missing ability")
        descriptor.erase("required_ability")
        descriptor["requires_shortcut"] = "passage_fixture_latch"
        _check(not passage.begin("moss_rain_pipe") and not passage.active, "physical entry respects far-side latch")
        descriptor.erase("requires_shortcut")
    var source_checkpoint: Vector2 = scene.active_spawn
    var source_explore_path: String = String(scene.audio_director._explore_path)
    var source_audio_was_playing: bool = is_instance_valid(scene.bgm_player) and scene.bgm_player.playing
    # The terminal fallback load (used when no hidden build is available).
    passage.staging_enabled = false
    _check(passage.begin("moss_rain_pipe"), "enter for terminal cancellation fixture")
    var source_world_state: Dictionary = scene.world_state.data.duplicate(true)
    # Fixture positioning at the terminal only tests rollback; not travel evidence.
    scene.player.global_position = passage.destination_point + Vector2(0, 40)
    passage.step()
    for frame in range(2000):
        if scene.world_loader.phase == "loading":
            break
        await process_frame
    _check(scene.world_loader.phase == "loading" and passage.settling, "terminal uses cancellable budgeted loader")
    scene.world_loader.cancel_transition()
    for frame in range(2000):
        if not passage.settling:
            break
        await process_frame
    _check(passage.active and passage.retry_blocked and String(scene.config.id) == origin_id, "cancelled load restores source and arms explicit retry")
    _check(String(scene.audio_director._explore_path) == source_explore_path
        and (not source_audio_was_playing or scene.bgm_player.playing),
        "cancelled load resumes the source exploration audio")
    var cancelled := STATE.new()
    _check(cancelled.read(SAVE) and cancelled.data.current_region == origin_id, "cancelled terminal never commits destination")
    _check(cancelled.resume_local_position() == source_checkpoint and COORD.region_bounds(origin_id).has_point(COORD.to_world(origin_id, cancelled.resume_local_position())), "rollback retains original in-region checkpoint instead of far terminal")
    _check(scene.world_state.data == source_world_state, "rollback preserves the complete source journal snapshot")
    _check(scene.player.collision_mask == 64 and not scene.ui_canvas.visible, "cancelled terminal resumes tube isolation")
    passage._return_to_source(true)
    _check(not passage.active and scene.ui_canvas.visible and scene.player.collision_layer == 1, "Esc after rollback restores rebuilt source UI and physics")
    var rebuilt_portal: Node = LEVEL_HOST.find(scene, "moss_rain_pipe")
    var rebuilt_caption: Node2D = rebuilt_portal.get_node("Wayfinding")._caption_layer() if rebuilt_portal != null else null
    _check(rebuilt_caption != null and rebuilt_caption.visible and passage.passage_cue == null and not passage.has_node("PassageEntryCue"),
        "Esc after rollback clears the passage cue and leaves rebuilt source caption visible")
    _check(String(scene.audio_director._explore_path) == source_explore_path
        and (not source_audio_was_playing or scene.bgm_player.playing),
        "cancelled segmented transition resumes source exploration audio")
    _check(scene.player.hp == 3 and scene.player.energy == 41 and scene.currency_count == 97, "terminal rollback preserves resources")
    _check(passage.begin("moss_rain_pipe"), "enter for physical Escape fixture")
    # A physical Escape is observed by both physics and idle input. Run the
    # two real paths on the same edge and release it before the next press.
    var escape := InputEventKey.new()
    escape.physical_keycode = KEY_ESCAPE
    escape.pressed = true
    Input.parse_input_event(escape)
    Input.flush_buffered_events()
    passage.step()
    scene._poll_overlay_and_action_shortcuts()
    _check(not passage.active and not paused, "one Escape cancels the tube without opening Pause")
    escape = InputEventKey.new()
    escape.physical_keycode = KEY_ESCAPE
    escape.pressed = false
    Input.parse_input_event(escape)
    Input.flush_buffered_events()
    await _frames(3)
    scene._poll_overlay_and_action_shortcuts()
    escape = InputEventKey.new()
    escape.physical_keycode = KEY_ESCAPE
    escape.pressed = true
    Input.parse_input_event(escape)
    Input.flush_buffered_events()
    scene._poll_overlay_and_action_shortcuts()
    _check(paused, "a fresh Escape after release still opens Pause")
    escape = InputEventKey.new()
    escape.physical_keycode = KEY_ESCAPE
    escape.pressed = false
    Input.parse_input_event(escape)
    Input.flush_buffered_events()
    if paused:
        var menu := scene.get_node_or_null("PauseMenu")
        if menu != null:
            menu.choose("resume")
        else:
            paused = false
    await _frames(3)
    _check(passage.begin("moss_rain_pipe"), "active-passage teardown fixture")
    UI_LANGUAGE.apply("zh_CN")
    scene.free()
    current_scene = null
    await _frames(3)
    for suffix in ["", ".bak", ".tmp"]:
        DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE + suffix))
    if failures.is_empty():
        print("WORLD PASSAGE PASS: %d checks; physical input roundtrip, reversal, save isolation and terminal continuity" % checks)
        call_deferred("quit", 0)
    else:
        for label in failures:
            push_error(label)
        call_deferred("quit", 1)

func _jump_past_mouth(portal: Node2D, passage: Node) -> bool:
    # Endpoint fixture only. The admission/jump itself uses ordinary parent and
    # Player physics in their production order, with no manual entry dispatch.
    scene.player.global_position = portal.global_position
    scene.player.velocity = Vector2.ZERO
    scene.world_platforms.warm(scene, portal.global_position)
    scene.cave_world.warm_collision_focus(portal.global_position)
    scene.chapter_terrain.warm_focus(portal.global_position)
    scene.player.process_mode = Node.PROCESS_MODE_ALWAYS
    await _frames(15)
    _check(scene.player.is_on_floor(), "jump mouth fixture settles on real support")
    var grounded_y: float = scene.player.global_position.y
    Input.action_press("jump")
    Input.action_press("move_right")
    scene.process_mode = Node.PROCESS_MODE_INHERIT
    scene.player.process_mode = Node.PROCESS_MODE_INHERIT
    await _frames(3)
    _check(not passage.active and not scene.world_loading, "jump plus forward input does not auto-enter the passage")
    _check(not scene.player.is_on_floor() and scene.player.global_position.y < grounded_y and scene.player.velocity.y < 0, "normal Player jump remains in the source region")
    Input.action_release("jump")
    Input.action_release("move_right")
    scene.process_mode = Node.PROCESS_MODE_DISABLED
    return failures.is_empty()

var walk_loading_frames := 0

func _walk(direction: int, arrival: bool) -> void:
    Input.action_release("move_left")
    Input.action_release("move_right")
    Input.action_press("move_right" if direction > 0 else "move_left")
    # Source controller is disabled: player and tube physics remain live.
    scene.player.process_mode = Node.PROCESS_MODE_ALWAYS
    var previous: Vector2 = scene.player_world_position()
    var mouth_x: float = scene.player.global_position.x
    var cue_hidden_during_walk := false
    var max_step := 0.0
    walk_loading_frames = 0
    for frame in range(3600):
        await _frames()
        if scene.world_loader.loading_canvas != null:
            walk_loading_frames += 1
        if not scene.world_passage.settling:
            scene.world_passage.step()
        if scene.world_passage.settling:
            scene.player.process_mode = Node.PROCESS_MODE_INHERIT
        var position: Vector2 = scene.player_world_position()
        max_step = maxf(max_step, position.distance_to(previous))
        previous = position
        var cue: Node2D = scene.world_passage.passage_cue
        if cue != null and not cue.visible and (scene.player.global_position.x - mouth_x) * direction >= 80.0:
            cue_hidden_during_walk = true
        if not scene.world_passage.active:
            break
    Input.action_release("move_left")
    Input.action_release("move_right")
    scene.player.process_mode = Node.PROCESS_MODE_INHERIT
    _check(not scene.world_passage.active, "connector finishes within frame budget")
    _check(max_step < 35, "no world-coordinate teleport during walking or terminal loading")
    if arrival:
        _check(cue_hidden_during_walk, "forward movement dismisses the cue before reaching the terminal")
        _check(scene.world_loader.phase == "idle", "terminal loader finishes")

func _frames(count: int = 1) -> void:
    for i in range(count):
        await physics_frame
        await process_frame

func _check_near_vertical_tube_and_landing_material(passage: Node) -> void:
    var saved_source_id: String = passage.source_id
    var saved_dest_id: String = passage.destination_id
    var saved_source_pt: Vector2 = passage.source_point
    var saved_dest_pt: Vector2 = passage.destination_point
    var saved_route: Dictionary = passage.route.duplicate(true)
    var saved_pref: RefCounted = scene.world_prefetch
    # Guard against division by zero when absf(dx) < 1.0 in _build_tube.
    passage.source_id = String(scene.config.id)
    passage.destination_id = String(scene.config.id)
    passage.source_point = Vector2(500.0, 600.0)
    passage.destination_point = Vector2(500.25, 220.0)
    passage.route = {"id": "vertical_guard_fixture", "material": "moss_cavern"}
    scene.world_prefetch = null
    passage._build_tube()
    var polygons_finite := true
    var polygon_count := 0
    for child in passage.get_children():
        if child is StaticBody2D:
            for shape in child.get_children():
                if shape is CollisionPolygon2D:
                    polygon_count += 1
                    for pt in shape.polygon:
                        if not pt.is_finite():
                            polygons_finite = false
    _check(polygon_count >= 2 and polygons_finite, "_build_tube produces finite collision polygons when absf(dx) < 1.0")
    passage._clear()
    # Verify PassageLanding passes authored platform material through to footstep_surface.
    var pref := preload("res://scripts/world_prefetch.gd").new()
    var region_id := String(scene.config.id)
    var cfg_path := ROUTES.config_path(region_id)
    var stamp := FileAccess.get_modified_time(cfg_path)
    var entry := Vector2(1200.0, 700.0)
    pref.configs[region_id] = {"prepared": {"id": region_id}, "stamp": stamp}
    pref.desired[region_id] = {"path": cfg_path, "entry": entry}
    pref.entities[region_id] = {
        "entry": entry,
        "collisions": {},
        "bodies": {
            "crown_dock": {
                "body": null,
                "data": {
                    "id": "crown_dock",
                    "rect": [1080.0, 720.0, 240.0, 48.0],
                    "collision_role": "floor",
                    "material": "crown_bone",
                }
            }
        }
    }
    passage.source_id = region_id
    passage.destination_id = region_id
    passage.destination_point = entry
    scene.world_prefetch = pref
    passage._build_landing_support()
    var landing := passage.get_node_or_null("PassageLanding") as StaticBody2D
    _check(landing != null and String(landing.get_meta("footstep_surface", "")) == "crown_bone",
        "PassageLanding forwards platform material to PLATFORM_BODY footstep_surface")
    passage._clear()
    pref.shutdown()
    scene.world_prefetch = saved_pref
    passage.source_id = saved_source_id
    passage.destination_id = saved_dest_id
    passage.source_point = saved_source_pt
    passage.destination_point = saved_dest_pt
    passage.route = saved_route

func _check_cardinal_direction_cues(passage: Node) -> void:
    var saved_source: Vector2 = passage.source_point
    var saved_dest: Vector2 = passage.destination_point
    var saved_dest_id: String = passage.destination_id
    var saved_player_pos: Vector2 = scene.player.global_position
    passage.destination_id = "demo_ch03_saltwhite_archive"
    for case_data in [
        {"delta": Vector2(400.0, 20.0), "dir": Vector2.RIGHT},
        {"delta": Vector2(-400.0, -20.0), "dir": Vector2.LEFT},
        {"delta": Vector2(20.0, -400.0), "dir": Vector2.UP},
        {"delta": Vector2(-20.0, 400.0), "dir": Vector2.DOWN},
    ]:
        var expected_dir: Vector2 = case_data.dir
        passage.source_point = saved_player_pos
        passage.destination_point = saved_player_pos + case_data.delta
        passage._show_direction_cue()
        var cue: Node2D = passage.passage_cue
        _check(cue != null and cue.visible and cue.direction == expected_dir
            and cue.symbol == WAYFINDING.region_symbol(passage.destination_id)
            and PASSAGE.is_text_free_cue(cue),
            "cardinal entry cue matches direction %s" % str(expected_dir))
        passage._update_direction_cue(saved_player_pos + expected_dir * (passage.CUE_CLEAR_DISTANCE - 8.0))
        _check(cue != null and cue.visible, "entry cue stays visible before CUE_CLEAR_DISTANCE for %s" % str(expected_dir))
        passage._update_direction_cue(saved_player_pos + expected_dir * passage.CUE_CLEAR_DISTANCE)
        _check(cue != null and not cue.visible, "entry cue hides at CUE_CLEAR_DISTANCE for %s" % str(expected_dir))
        passage._clear()
        _check(passage.passage_cue == null and not passage.has_node("PassageEntryCue"),
            "cardinal cue clears cleanly for %s" % str(expected_dir))
    passage.source_point = saved_source
    passage.destination_point = saved_dest
    passage.destination_id = saved_dest_id

func _check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures.append(label)
        print("FAIL ", label)
