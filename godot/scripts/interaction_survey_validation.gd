extends SceneTree
## Production World fixtures. Positioning isolates the interaction boundary and
## upper floors. No interaction target or map owner is injected.
const HOST := preload("res://scripts/level_host.gd")
const READY := preload("res://scripts/world_ready_validation_helper.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")
const JOURNAL := preload("res://scripts/pilgrimage_cartography.gd")
const PINS := preload("res://scripts/map_player_pins.gd")
const SURVEY := preload("res://scripts/cartography_runtime.gd")
const WAYFINDING := preload("res://scripts/world_wayfinding.gd")
const HUD_OCCLUSION := preload("res://scripts/hud_occlusion.gd")
const SAVE := preload("res://scripts/world_state.gd")
const WORLD := preload("res://scenes/World.tscn")

var checks := 0
var failures := 0
var captures := ""

func _initialize() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--capture-dir="):
            captures = arg.trim_prefix("--capture-dir=")
    call_deferred("run")

func check(ok: bool, message: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        push_error(message)

func frames(count: int) -> void:
    for i in count:
        await process_frame

func capture(name: String) -> void:
    if captures.is_empty(): return
    await RenderingServer.frame_post_draw
    var image := root.get_texture().get_image()
    check(image.save_png(captures.path_join(name + ".png")) == OK, "capture " + name)

func fixture(region: String, freeze_player := true) -> Node:
    var world: Node = WORLD.instantiate()
    world.config_path = "res://data/" + region + ".json"
    world.world_resume = false
    world.world_save_path = "user://interaction_survey_" + region + ".json"
    root.add_child(world)
    current_scene = world
    await READY.wait_for(world)
    await frames(6)
    if freeze_player: world.player.set_physics_process(false)
    return world

func place(world: Node, point: Vector2) -> void:
    world.player.set_physics_process(false)
    world.player.global_position = point
    world.player.velocity = Vector2.ZERO
    world._warm_arrival_cave()
    world._warm_arrival_terrain()
    world._warm_arrival_platforms()
    world.player.reset_camera_after_arrival()
    world._update_room_visit()
    await frames(4)

func retire(world: Node) -> void:
    var path: String = world.world_save_path
    RETIRE.retire_tree(world)
    world.queue_free()
    await frames(4)
    for suffix in ["", ".bak", ".tmp"]:
        if FileAccess.file_exists(path + suffix):
            DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))

func drawing_layer(item: CanvasItem) -> int:
    var value := 0
    while item != null:
        value += item.z_index
        if not item.z_as_relative: break
        item = item.get_parent() as CanvasItem
    return value


func check_prompt(world: Node, expected: String) -> void:
    var target: Area2D = world.interaction_target()
    check(target != null and target.name == expected, "wrong selected interaction at " + str(world.player.position))
    if target == null: return
    var sign: Node = target.get_node("Wayfinding")
    check(sign.nearby and not sign.interaction_caption.is_empty(), expected + ": visible prompt agrees with input")
    if DisplayServer.get_name() == "headless": return
    var box: Rect2
    if target.has_node("InspectionCaption"):
        var label: Label = target.get_node("InspectionCaption")
        check(Rect2(-130, -108, 260, 180).encloses(label.get_rect()), "relic caption inside original inspection frame")
        box = label.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, label.size)
    else:
        var caption: Node2D = sign.get_node("Caption")
        box = caption.get_global_transform_with_canvas() * caption.pill_rect
    var body: Rect2 = world.player.get_global_transform_with_canvas() * HUD_OCCLUSION.PLAYER_CLEARANCE
    check(box.has_area() and not box.intersects(body), "%s: label %s covers player %s" % [expected, box, body])
    check(world.get_viewport_rect().encloses(box), expected + ": label outside viewport")

func opening() -> void:
    var world: Node = await fixture("demo_ch01_moss_bell_court")
    var ui: Node = world.ui_shell
    var bell := HOST.find(world, "save_first_bell")
    var door := HOST.find(world, "moss_rain_pipe")
    var locked := HOST.find(world, "moss_archive_return")
    check(locked.get_node("BellwayStationRig").scale.x < 1.0, "closed return links are compact")
    var actor_layer := drawing_layer(world.player.sprite)
    check(actor_layer == 0 and actor_layer < WAYFINDING.CAPTION_Z, "keep the actor and prompt reference layers")
    var gate := HOST.find(world, "boss_gate/BossGateVisual") as CanvasItem
    var clapper := HOST.find(world, "PogoBells/bell_eb_clapper") as CanvasItem
    check(is_instance_valid(gate) and drawing_layer(gate) < -10, "boss door clears the far running foot")
    check(is_instance_valid(clapper) and drawing_layer(clapper) < actor_layer, "bouncing bell clears the jumping player")
    var lower := -5
    for piece in ["FirstBellWarmth", "SavePointPedestal", "SavePointHalo", "SavePointSprite"]:
        var art := bell.get_node(piece) as CanvasItem
        var depth := drawing_layer(art)
        check(lower < depth and depth < actor_layer, "shrine layers stay ordered above the floor and behind the player: " + piece)
        lower = depth
    await place(world, Vector2(280, 3400))
    check_prompt(world, "moss_archive_return")
    await capture("entry")
    # First-use teaching may not replace higher-priority notices.
    world._toast("save sentinel")
    world.story_flags.erase("tutorial_interaction_seen_talk")
    await place(world, Vector2(1615, 3752))
    check(ui.toast.text == "save sentinel" and not world.story_flags.get("tutorial_interaction_seen_talk",false), "a save notice must survive approach")
    ui.toast_age = 6.0
    await frames(3)
    check(ui.toast.text.contains("交谈"), "apprentice teaches talk")
    var npc := HOST.find(world, "npc_threadsmith_apprentice/FriendlyFamilySprite") as CanvasItem
    check(is_instance_valid(npc) and drawing_layer(npc) < actor_layer, "player clears the apprentice")
    await place(world, Vector2(1669, 3752))
    check_prompt(world, "History_ch01_moss_bell_court_daily")
    check(drawing_layer(world.interaction_target()) < actor_layer, "player clears the inspection pedestal")
    check(not ui.toast.text.contains("交谈"), "old relic must not promise NPC dialogue")
    await capture("history")
    world.story_flags.erase("tutorial_interaction_seen_save_point")
    ui.toast_age = 6.0
    await place(world, Vector2(1710, 3752))
    check_prompt(world, "save_first_bell")
    check(ui.toast.text.contains("休息"), "first rest teaches saving")
    await place(world, Vector2(1809, 3752))
    check_prompt(world, "moss_rain_pipe")
    check(not ui.toast.text.contains("休息"), "pipe must not promise a save")
    await capture("pipe")
    await place(world, Vector2(1710, 3752))
    check(not ui.toast.text.contains("休息"), "no repeated first-use tutorial on return")
    world.story_flags.erase("tutorial_interaction_seen_save_point")
    ui.toast_age = 6.0
    await frames(3)
    var binding := InputMap.action_get_events("interact")
    var key := InputEventKey.new()
    key.physical_keycode = KEY_E
    InputMap.action_erase_events("interact")
    InputMap.action_add_event("interact", key)
    await frames(3)
    check(not ui.toast.text.contains("按 F") and bell.get_node("Wayfinding").key_hint == "E", "rebind cannot leave an obsolete hint")
    InputMap.action_erase_events("interact")
    for event in binding: InputMap.action_add_event("interact", event)
    Input.action_press("interact")
    await process_frame
    Input.action_release("interact")
    await frames(2)
    check(world.active_save_point_id == "save_first_bell", "rest input uses selected checkpoint")
    var feedback: String = ui.toast.text
    await place(world, Vector2(1809, 3752))
    check(ui.toast.text == feedback and not feedback.is_empty(), "moving cannot clear checkpoint feedback")
    check(world.interaction_target() == door, "after resting the pipe is still available")
    world.story_flags.erase("tutorial_interaction_seen_talk")
    ui.toast_age = 6.0
    await place(world, Vector2(1615, 3752))
    check(ui.toast.text.contains("交谈"), "returning left teaches the current target")
    ui.accessibility["tutorial_hints"] = false
    await frames(3)
    check(not ui.toast.text.contains("交谈"), "disabling hints withdraws the active lesson")
    ui.accessibility["tutorial_hints"] = true
    # Crossing into the pipe must not leave the rest hint behind.
    world.story_flags.erase("tutorial_interaction_seen_save_point")
    ui.toast_age = 6.0
    await place(world, Vector2(1710, 3752))
    check(ui.toast.text.contains("休息"), "rest hint was live before walking away")
    await place(world, Vector2(1809, 3752))
    Input.action_press("interact")
    await process_frame
    Input.action_release("interact")
    await frames(3)
    check(world.world_passage.active and not ui.toast.text.contains("休息"), "passage begins with no false rest hint")
    world.world_passage._return_to_source(true)
    await retire(world)

# Sample after drawing. process_frame alone fires before HUD and signs have
# resolved the new target and would compare two different frames.
func prompt_matches(world: Node, target: Area2D) -> bool:
    var ui: Node = world.ui_shell
    var hint: Dictionary = ui.interaction_lesson
    if not hint.is_empty() and (target == null or target.get_instance_id() != hint.target):
        return false
    var kind := String(target.get_meta("kind", "")) if target != null else ""
    if ui.toast.text.contains("与人物交谈") and kind != "npc": return false
    if ui.toast.text.contains("休息，恢复状态") and kind != "save_point": return false
    if target == null: return true
    var sign: Node = target.get_node_or_null("Wayfinding")
    return sign != null and sign.nearby and not sign.interaction_caption.is_empty() and sign.key_hint == ui._short_binding("interact")


# A key pressed while a caption is on screen is polled after player physics.
# Cross each boundary within that one step and inspect the actual result.
func crossing_inputs() -> void:
    var world := await fixture("demo_ch01_moss_bell_court")
    var player: CharacterBody2D = world.player
    var names := ["npc_threadsmith_apprentice", "History_ch01_moss_bell_court_daily", "save_first_bell", "moss_rain_pipe"]
    # Left endpoints measured on the uninterrupted run from spawn.
    var left_x := [1633.3, 1690.3, 1747.3]
    var stride: float = world.player.speed / Engine.physics_ticks_per_second
    var presses := 0
    for i in left_x.size():
        for step in [1, -1]:
            var start: int = i if step == 1 else i + 1
            var action := "move_right" if step == 1 else "move_left"
            var x: float = left_x[i] if step == 1 else left_x[i] + stride
            # Both directions must write a fresh confirmation.
            if start == 2: world._toast("before rest")
            await place(world, Vector2(x, 3751.92))
            await RenderingServer.frame_post_draw
            var shown: Area2D = world.interaction_target()
            check(shown != null and shown.name == names[start] and prompt_matches(world, shown), "prompt before crossing at " + str(x))
            player.velocity.x = step * world.player.speed
            player.set_physics_process(true)
            Input.action_press(action)
            await physics_frame
            var key := InputEventKey.new()
            key.physical_keycode = KEY_F
            key.keycode = KEY_F
            key.pressed = true
            Input.parse_input_event(key)
            Input.flush_buffered_events()
            await process_frame
            var next: Area2D = world.interaction_target()
            check(next != null and next.name == names[start + step], "must cross the boundary before the key is polled at " + str(x))
            await RenderingServer.frame_post_draw
            key = key.duplicate()
            key.pressed = false
            Input.parse_input_event(key)
            Input.flush_buffered_events()
            Input.action_release(action)
            player.set_physics_process(false)
            if start < 2:
                check(world.active_overlay == "dialogue" and world.ui_shell.dialogue_area == shown, "F opens the displayed speaker or relic")
            elif start == 2:
                check(world.active_save_point_id == "save_first_bell" and not world.world_passage.active and world.ui_shell.toast.text.contains("已记下归途"), "F rests at the displayed shrine")
            else:
                check(world.world_passage.active and world.world_passage.source_portal_id == "moss_rain_pipe", "F enters the displayed passage")
            if world.world_passage.active: world.world_passage._return_to_source(true)
            if not world.active_overlay.is_empty(): world._close_overlays()
            await frames(3)
            presses += 1
    # A disappearing caption must not override current eligibility.
    await place(world, Vector2(1710, 3752))
    var door := HOST.find(world, "moss_rain_pipe") as Area2D
    var bell := HOST.find(world, "save_first_bell") as Area2D
    const ROUTER := preload("res://scripts/level_interaction.gd")
    check(ROUTER.interaction_target(world, null, door) == door, "an eligible previous prompt wins for this press")
    check(ROUTER.cached_interaction_target(world) == bell, "no sticky override in the prompt cache")
    door.hide()
    check(ROUTER.interaction_target(world, null, door) == bell, "a hidden prompt cannot consume the press")
    door.show()
    await place(world, Vector2(1615, 3752))
    check(world.player.global_position.distance_to(door.global_position) > world.INTERACTION_REACH and ROUTER.interaction_target(world, null, door) == world.interaction_target(), "a distant previous prompt cannot extend reach")
    print("CROSSING_INPUTS presses=", presses)
    await retire(world)


func moving_prompts() -> void:
    var world: Node = await fixture("demo_ch01_moss_bell_court", false)
    var seen := {}
    var samples := 0
    var conflicts := 0
    # Held movement from spawn, slow approach, abrupt stop, reversal, and
    # partial left-stick motion through the real action map in both directions.
    for leg in [
        [1560, 1.0, false], [1666, 0.45, false], [1811, 1.0, false], [1570, 1.0, false],
        [1811, 0.58, true], [1615, 0.58, true], [1710, 0.35, false],
    ]:
        var direction := signf(float(leg[0]) - world.player.position.x)
        var action := "move_right" if direction > 0 else "move_left"
        var use_stick: bool = leg[2]
        var stick := InputEventJoypadMotion.new()
        stick.axis = JOY_AXIS_LEFT_X
        var settled := 0
        for _tick in 600:
            var moving: bool = settled == 0 and (leg[0] - world.player.position.x) * direction > 0
            if use_stick:
                stick.axis_value = leg[1] * direction if moving else 0.0
                Input.parse_input_event(stick)
            elif moving:
                Input.action_press(action, leg[1])
            else:
                Input.action_release(action)
            await RenderingServer.frame_post_draw
            if world.player.position.x >= 1500:
                samples += 1
                var target: Area2D = world.interaction_target()
                if target != null: seen[String(target.name)] = true
                if not prompt_matches(world, target):
                    if conflicts == 0: print("PROMPT_MISMATCH x=", world.player.position.x, " target=", target, " toast=", world.ui_shell.toast.text)
                    conflicts += 1
            if not moving:
                settled += 1
                if settled >= 12: break
        Input.action_release(action)
        check(settled == 12 and absf(world.player.position.x - leg[0]) < 34, "approach failed at " + str(leg))
        if settled != 12: break
    check(seen.has_all(["npc_threadsmith_apprentice", "History_ch01_moss_bell_court_daily", "save_first_bell", "moss_rain_pipe"]), "walk sees all four interactions")
    check(samples > 0 and conflicts == 0, "rendered tutorials and prompts must agree with dispatch on every sample")
    print("MOVING_PROMPTS samples=", samples, " conflicts=", conflicts)
    await retire(world)


func high_jump(world: Node, start: Vector2, reward: String, next_zone := "") -> void:
    # A frozen arrival cannot exercise the landing announcement or the
    # Camera2D limits. Keep both active for the whole real double jump.
    var player: CharacterBody2D = world.player
    var ui: Node = world.ui_shell
    var camera: Camera2D = player.get_node("Camera2D")
    var label := reward if next_zone.is_empty() else next_zone
    world.inventory_counts["double_thread_jump"] = 1
    world._sync_player_abilities()
    if not next_zone.is_empty():
        # Exercise the arrival layout even after the original banner expired.
        ui.show_area_banner(String(world.config.chapter_name))
        world._toast("arrival")
    player.set_physics_process(true)
    await frames(16)
    await RenderingServer.frame_post_draw
    check(player.is_on_floor() and absf(player.global_position.y - start.y) < 2.0, "start on platform " + label)
    if next_zone.is_empty():
        check(ui.toast.text == reward and ui.toast.is_visible_in_tree() and ui.toast.modulate.a > 0.0, "landing cannot overwrite " + reward)
        check(ui.area_banner.visible and ui.area_banner.modulate.a > 0.0, "region title before jumping")
    var initial_zone := String(player.room_camera.current.get("id", ""))
    var crossed := false
    var last_y := camera.get_screen_center_position().y
    var max_step := 0.0
    var used_air_jump := false
    var clipped := 0
    var obscured := 0
    Input.action_press("jump")
    for tick in 110:
        if tick == 23 or tick == 55: Input.action_release("jump")
        if tick == 25: Input.action_press("jump")
        await RenderingServer.frame_post_draw
        var y := camera.get_screen_center_position().y
        max_step = maxf(max_step, absf(y - last_y))
        last_y = y
        if player.room_camera.current.get("id") == next_zone: crossed = true
        var body := player.get_global_transform_with_canvas() * HUD_OCCLUSION.PLAYER_CLEARANCE
        if not world.get_viewport_rect().encloses(body): clipped += 1
        for control: Control in [ui.location, ui.location_rule, ui.area_banner, ui.toast]:
            if not control.is_visible_in_tree() or control.modulate.a <= 0.01: continue
            var box := control.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, control.size)
            if box.intersects(body): obscured += 1
        if not player.air_jump_available: used_air_jump = true
        if tick >= 55 and player.is_on_floor(): break
    Input.action_release("jump")
    check(used_air_jump and player.is_on_floor() and absf(player.global_position.y - start.y) < 2.0, "double jump and land at " + label)
    check(clipped == 0 and obscured == 0, "jump clipped=%d obscured=%d at %s" % [clipped, obscured, label])
    if next_zone.is_empty():
        check(ui.location.is_visible_in_tree() and ui.location.modulate.a > 0.99, "floor title returns after landing")
        print("SUMMIT_JUMP reward=", reward, " clipped=", clipped, " obscured=", obscured)
        await place(world, start)
    else:
        check(crossed and initial_zone != next_zone and player.room_camera.current.get("id") == initial_zone, "cross and return from " + next_zone)
        check(max_step <= 26.0, "camera step %.2f entering or leaving %s" % [max_step, next_zone])
        print("HIGH_HANDOFF from=", initial_zone, " to=", next_zone, " max_step=", max_step)


func check_high_handoffs(world: Node) -> void:
    var routes := {
        "ridge_west_boarding_plinth": "upgrade_ch05_wind_ridge_crest",
        "ridge_east_boarding_plinth": "upgrade_ch05_wind_ridge_crest",
        "spire_entry_plinth": "upgrade_ch06_spire_lower_nave",
        "spire_nave_balcony_04": "upgrade_ch06_spire_gear_gallery",
        "spire_gear_balcony_04": "upgrade_ch06_spire_pendulum_vault",
        "spire_pendulum_balcony_04": "upgrade_ch06_high_crown_belfry",
    }
    var count := 0
    for platform in world.config.platforms:
        if not routes.has(platform.id): continue
        var rect: Rect2 = world._rect2(platform.rect)
        var start := Vector2(rect.get_center().x, rect.position.y)
        await place(world, start - Vector2(0, 1))
        await high_jump(world, start, "", routes[platform.id])
        count += 1
    check(count == (2 if String(world.config.id).contains("ch05") else 4), "all upper route handoffs covered")


func high_route(region: String, parent_id: String, summit: Vector2, label: String) -> void:
    var world: Node = await fixture(region)
    var journal := JOURNAL.region(world.story_flags, region)
    journal.owned = true
    JOURNAL.grant_quill(world.story_flags)
    # Simulate an old save with the original small room completely charted.
    journal.charted[parent_id] = true
    var room: Dictionary = world._map_room_by_id(parent_id)
    var bounds := SURVEY.region_bounds(world)
    var base := SURVEY.room_rect(room)
    check(JOURNAL.charted_at(world.story_flags, region, room, base.get_center()), "base floor missing in migrated map")
    check(not JOURNAL.charted_at(world.story_flags, region, room, summit), "legacy whole-room notes cannot reveal the summit")
    await place(world, summit)
    check(world._room_for_position(summit).get("id") == parent_id and world.current_room_id == parent_id, region + ": no room owner at summit")
    check(world.ui_shell.location.text == label, region + ": wrong HUD floor")
    if DisplayServer.get_name() != "headless":
        await RenderingServer.frame_post_draw
        var notice: Label = world.ui_shell.toast
        var box := notice.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, notice.size)
        var body: Rect2 = world.player.get_global_transform_with_canvas() * HUD_OCCLUSION.PLAYER_CLEARANCE
        check(notice.is_visible_in_tree() and notice.modulate.a > 0.0 and not notice.text.is_empty(), "summit pickup feedback remains visible")
        check(not box.intersects(body) and world.get_viewport_rect().encloses(box), region + ": pickup notice obscures the player")
        await capture(region.left(9) + "_reward")
        await high_jump(world, summit, "风脊黑曜残片" if parent_id == "watch_tower" else "观冠残响")
    check(bounds.has_point(summit), region + ": projection must include summit")
    check(not PINS.allowed(world.story_flags, region, world.config, summit), "cannot pin an uncharted floor")
    world.ui_shell.accessibility["navigation_assist"] = false
    world._toggle_map()
    await frames(3)
    check(world.map_draw_root.get_node_or_null("SurveyPlayerMarker") == null, "position requires compass or assist")
    world.world_map_view = true
    world._refresh_map_overlay()
    await frames(3)
    check(world.map_draw_root.has_node("WorldRegion_" + region) and not world.map_draw_root.has_node("WorldSurveyPlayer"), "world position also requires compass or assist")
    world.world_map_view = false
    world.ui_shell.accessibility["navigation_assist"] = true
    world._refresh_map_overlay()
    await frames(3)
    check_marker(world, summit, bounds)
    await capture(region.left(9) + "_pending")
    world._close_overlays()
    var sections := JOURNAL.extension_rects(room)
    for floor_rect in sections:
        check(world._room_for_position(floor_rect.get_center()).get("id") == parent_id, "extension owner mismatch")
        check(not JOURNAL.charted_at(world.story_flags, region, room, floor_rect.get_center()), "no ink before rest")
    JOURNAL.rest(world.story_flags)
    var configs := {region: world.config}
    var pin := PINS.add(world.story_flags, configs, region, summit, "goal")
    check(pin.ok, "charted summit accepts pins")
    if pin.ok: world.story_flags[PINS.KEY] = pin.records
    check(JOURNAL.charted_at(world.story_flags, region, room, base.get_center()), "new note erased lower floor")
    for floor_rect in sections:
        check(JOURNAL.charted_at(world.story_flags, region, room, floor_rect.get_center()) == floor_rect.has_point(summit), "survey reveals only the visited section")
    world.ui_shell.accessibility["navigation_assist"] = false
    world.build_system.unlock_event("charm_compass_found")
    check(world.build_system.equip_family_slot("compass","travel_accessory",0).ok, "equip compass")
    world._toggle_map()
    await frames(3)
    check_marker(world, summit, bounds)
    await capture(region.left(9) + "_charted")
    world._close_overlays()
    var before := JOURNAL.charted_room_count(world.story_flags, region)
    for floor_rect in sections:
        await place(world, floor_rect.get_center())
    await place(world, base.get_center())
    check(world.ui_shell.location.text == room.name, "the original lower name returns on descent")
    JOURNAL.rest(world.story_flags)
    check(JOURNAL.charted_room_count(world.story_flags, region) == before, "new sections must not inflate completion")
    check(JOURNAL.charted_parts(world.story_flags, region, room).size() == sections.size()+1, "full survey cannot collapse back to the lower rectangle")
    check(SURVEY.region_bounds(world) == bounds, "map shifted with charted state")
    world._save_world()
    var save := SAVE.new()
    check(save.read(world.world_save_path) and JOURNAL.charted_at(save.data.story_flags, region, room, summit), "summit note survives disk reload")
    check(PINS.records(save.data.story_flags, configs).size() == 1, "high pin survives disk reload")
    await place(world, summit)
    world._toggle_map()
    await frames(3)
    check_marker(world, summit, bounds)
    await frames(200 if not captures.is_empty() else 0)
    await capture(region.left(9) + "_all")
    world.world_map_view = true
    world._refresh_map_overlay()
    await frames(5)
    var anchor := check_world_marker(world, label)
    var title: Label = world.map_draw_root.get_node("WorldRegion_" + region)
    check(title.get_rect().end.y < anchor.y - 8.0, "world region title clears the summit")
    await capture(region.left(9) + "_atlas")
    world._close_overlays()
    # Measured while stepping off the west perch and double-jumping above
    # the altar. Neither air gap should become a new surveyable room.
    if parent_id == "watch_tower":
        await airborne_position(world, Vector2(1560, 424), Vector2(1457, 471), "西风脊", bounds)
    else:
        await airborne_position(world, summit, Vector2(2890, -2161.5), label, bounds)
    if DisplayServer.get_name() != "headless":
        await check_high_handoffs(world)
    await retire(world)

func airborne_position(world: Node, platform: Vector2, gap: Vector2, label: String, bounds: Rect2) -> void:
    await place(world, platform)
    var region := String(world.config.id)
    var notes := JOURNAL.region(world.story_flags, region).duplicate(true)
    var previous := String(world.current_room_id)
    check(world.ui_shell.location.text == label, "starting floor at " + label)
    await place(world, gap)
    check(world._room_for_position(gap).is_empty() and world.current_room_id == previous, "seam retains the last visited room")
    check(world.ui_shell.location.text == label, "keep the airborne floor name at " + label)
    world.world_map_view = false
    world._toggle_map()
    await frames(3)
    check_marker(world, gap, bounds)
    world.world_map_view = true
    world._refresh_map_overlay()
    await frames(3)
    check_world_marker(world, label + " (airborne)")
    # The last room never substitutes for a navigation aid.
    check(world.build_system.equip_family_slot("", "travel_accessory", 0).ok, "remove compass")
    world._refresh_map_overlay()
    check(not world.map_draw_root.has_node("WorldSurveyPlayer"), "no airborne atlas marker without compass")
    world.world_map_view = false
    world._refresh_map_overlay()
    check(not world.map_draw_root.has_node("SurveyPlayerMarker"), "no airborne regional marker without compass")
    world.ui_shell.accessibility["navigation_assist"] = true
    world._refresh_map_overlay()
    check_marker(world, gap, bounds)
    world._close_overlays()
    check(JOURNAL.region(world.story_flags, region) == notes and not PINS.allowed(world.story_flags, region, world.config, gap), "air gaps cannot grant ink or pins")
    await place(world, platform)
    check(world.ui_shell.location.text == label, "floor after landing at " + label)

func check_world_marker(world: Node, label: String) -> Vector2:
    const ATLAS := preload("res://scripts/world_atlas.gd")
    var anchor := ATLAS.project(world.player_world_position(), ATLAS.frame(world.map_draw_root.size))
    var dot: Label = world.map_draw_root.get_node_or_null("WorldSurveyPlayer")
    check(dot != null and (dot.position + Vector2(6, 9)).is_equal_approx(anchor), "world view follows the player at " + label)
    return anchor

func check_marker(world: Node, point: Vector2, bounds: Rect2) -> void:
    var dot: Label = world.map_draw_root.get_node_or_null("SurveyPlayerMarker")
    # Gusts can nudge the actor horizontally after arrival. Compare to the
    # actual position used by the renderer, not the requested placement.
    check(world.player.global_position.distance_to(point) < 14.0, "left the map test position")
    var expected: Vector2 = world._map_world_to_overlay(world.player.global_position, bounds, world.map_draw_root.size)
    check(dot != null and (dot.position+Vector2(6,9)).is_equal_approx(expected), "position missing or projected to wrong floor: "+str(point))

func run() -> void:
    root.size = Vector2i(1280,720)
    await opening()
    await high_route("demo_ch05_obsidian_pilgrim_road", "watch_tower", Vector2(3250,276), "风脊高台")
    await high_route("demo_ch06_silent_crown_core", "crown_antechamber", Vector2(2890,-1900), "观冠圣坛")
    if DisplayServer.get_name() != "headless":
        await moving_prompts()
        await crossing_inputs()
    check(await RETIRE.drain(self, 3000), "audio retirement")
    print("INTERACTION_SURVEY checks=%d failures=%d" % [checks, failures])
    quit(0 if failures == 0 else 1)
