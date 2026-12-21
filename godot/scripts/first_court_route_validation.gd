extends SceneTree
## New journeys through the production World. Only input moves the player.
## No grants, position writes, damage suppression or combat clock changes.
const READY := preload("res://scripts/world_ready_validation_helper.gd")
const HOST := preload("res://scripts/level_host.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")
const HISTORY := preload("res://scripts/scene_history.gd")
const THREAD := preload("res://scripts/first_court_thread.gd")
const LANGUAGE := preload("res://scripts/ui_language.gd")
const FIRST_BELL := "save_first_bell"
const MOLD := "ch01_moss_bell_court_daily"
const WORLD := preload("res://scenes/World.tscn")
var checks := 0
var failures := 0
var world: Node
var player: CharacterBody2D
var guide: Node
var file := ""
var captures := ""
var returned: Array[int] = []
var strikes := 0
var wounds := 0
var unsafe := false

func _initialize() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--capture-dir="):
            captures = arg.trim_prefix("--capture-dir=")
    call_deferred("run")

func check(ok: bool, message: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        push_error("First court: " + message)

func snap(tag: String) -> void:
    if captures.is_empty() or DisplayServer.get_name() == "headless":
        return
    await RenderingServer.frame_post_draw
    check(root.get_texture().get_image().save_png(captures.path_join(tag + ".png")) == OK, "capture " + tag)
    # Return to the normal input phase before the next key press. World
    # polls F in _process, which has already run at frame_post_draw.
    await process_frame

func key(code: Key, down: bool) -> void:
    var event := InputEventKey.new()
    event.keycode = code
    event.physical_keycode = code
    event.pressed = down
    Input.parse_input_event(event)
    Input.flush_buffered_events()

func frames(count: int) -> void:
    for i in count:
        await physics_frame
        await process_frame
        if is_instance_valid(player) and (player.debug_invulnerable or player.hp <= 0):
            unsafe = true

func tap(code: Key, settle := 4) -> void:
    key(code, true)
    await frames(1)
    key(code, false)
    await frames(settle)

func pad_button(button: JoyButton, settle := 4) -> void:
    for down in [true, false]:
        var event := InputEventJoypadButton.new()
        event.device = 7
        event.button_index = button
        event.pressed = down
        Input.parse_input_event(event)
        Input.flush_buffered_events()
        await frames(1 if down else settle)

func walk_to(x: float, settle := 12) -> void:
    key(KEY_D, true)
    for i in 480:
        if player.position.x >= x:
            break
        await frames(1)
    key(KEY_D, false)
    await frames(settle)
    check(absf(player.position.x - x) < 30.0, "walk to %d stopped at %s" % [x, player.position])

func observe(event: Dictionary) -> void:
    if event.kind == "strike":
        strikes += 1
    if event.kind == "hurt":
        wounds += 1

func start(resume := false) -> void:
    if not resume:
        file = "user://first_thread_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
    returned.clear()
    strikes = 0
    wounds = 0
    unsafe = false
    world = WORLD.instantiate()
    world.world_resume = resume
    world.world_save_path = file
    root.add_child(world)
    current_scene = world
    await READY.wait_for(world)
    player = world.player
    player.combat_observed.connect(observe)
    player.melee_thread_returned.connect(func(amount: int): returned.append(amount))
    await frames(30)
    guide = world.flat_map_art.get_node_or_null("FirstThread")
    check(is_instance_valid(guide), "opening lamp pair is present")
    if not resume:
        check(player.energy == player.max_energy and world.currency_count == 0 and world.active_save_point_id == "start", "new journey")
        check(not guide.lit and guide.start.lantern_sheet != null and guide.end.brightness == 0.0, "dormant painted lamps")
        check(guide.threshold.is_equal_approx(Vector2(1120, 3612)), "first challenge threshold follows the placement")

func retire(keep := false) -> void:
    check(not unsafe, "live player throughout, damage enabled")
    RETIRE.retire_tree(world)
    world.queue_free()
    await frames(5)
    if not keep:
        for suffix in ["", ".tmp", ".bak"]:
            if FileAccess.file_exists(file + suffix):
                DirAccess.remove_absolute(ProjectSettings.globalize_path(file + suffix))

func focus(id: String) -> bool:
    var area: Area2D = world.interaction_target()
    return area != null and String(area.name) == id and area.get_node("Wayfinding").nearby

func behind_mold(sprite: Node2D, mold: Area2D) -> bool:
    if not is_instance_valid(sprite):
        return false
    var prop := sprite.get_parent() as Area2D
    if prop == null or prop.get_parent() != mold.get_parent():
        return false
    var z := prop.z_index + sprite.z_index
    return z < mold.z_index or (z == mold.z_index and prop.get_index() < mold.get_index())

func check_bindings() -> void:
    var ui: Node = world.ui_shell
    var original := InputMap.action_get_events("skill_1")
    var remap := InputEventKey.new()
    remap.physical_keycode = KEY_F7
    InputMap.action_erase_events("skill_1")
    InputMap.action_add_event("skill_1", remap)
    await frames(3)
    check(ui.toast.text.contains("F7") and not ui.toast.text.contains(" L "), "remap updates the live lamp lesson")
    await tap(KEY_L)
    check(player.energy == player.max_energy and not guide.lit, "old key cannot spend or light the wick")
    InputMap.action_erase_events("skill_1")
    for event in original:
        InputMap.action_add_event("skill_1", event)
    var pad := InputEventJoypadMotion.new()
    pad.device = 7
    pad.axis = JOY_AXIS_RIGHT_X
    pad.axis_value = 0.9
    Input.parse_input_event(pad)
    Input.flush_buffered_events()
    await frames(3)
    check(ui.toast.text.contains("手柄 Y"), "controller names the actual skill button: " + ui.toast.text)
    var axis := InputEventJoypadMotion.new()
    axis.device = pad.device
    axis.axis_value = 1.0
    for pair in [["move_right", JOY_AXIS_LEFT_X], ["tool_cycle", JOY_AXIS_TRIGGER_RIGHT]]:
        axis.axis = pair[1]
        check(InputMap.event_is_action(axis, pair[0]), pair[0] + " accepts a reconnected controller")
    pad.axis_value = 0.0
    Input.parse_input_event(pad)
    await tap(KEY_9)
    check(ui.toast.text.contains(" L "), "keyboard restores the live letter")
    check(LANGUAGE.apply("en") and ui.toast.atr(ui.toast.text).contains("Crimson Thrust"), "skill and cost translate together")
    LANGUAGE.apply("zh_CN")

func learn() -> void:
    await start()
    await walk_to(580)
    var ui: Node = world.ui_shell
    var cost := int(world.build_system.selected_skill().energy_cost)
    check(ui.toast.text.contains("绯线穿刺") and ui.toast.text.contains(str(cost)), "offer quotes the selected skill")
    await check_bindings()
    await snap("01-offer")
    await tap(KEY_L, 45)
    var spent: int = player.max_energy - player.energy
    check(guide.lit and world.story_flags.get(THREAD.LIT_FLAG, false) and spent == cost and guide.spent == cost, "accepted skill is the only payment")
    check(guide.start.brightness == 1.0 and guide.end.brightness == 1.0, "thread reaches both lamp housings")
    check(ui.toast.text.contains("苔灯亮了"), "payment feedback on the steps")
    await snap("02-kindled")
    await walk_to(1048, 100)
    check(wounds == 0 and player.is_on_floor() and world.current_room_id == "moss_descent", "land and wait outside the duel")
    check(ui.toast.text.contains("J") and ui.toast.text.contains("鼠标左键"), "both default attack bindings are readable")
    await snap("03-approach")
    await walk_to(1110, 3)
    for i in 3:
        await tap(KEY_J, 25)
        if i == 0:
            check(not returned.is_empty() and ui.toast.text.contains("挥刃已收回"), "first successful strike teaches recovery")
            await snap("04-recover")
    check(strikes == 3 and wounds == 0 and world.enemy_defeated == 1, "three accepted basic strikes defeat the first larva")
    check(returned.size() == 2 and returned[0] == player.energy_per_hit and returned[1] == spent - returned[0], "cap reports only the remaining deficit")
    check(player.energy == player.max_energy and guide.recovered == spent, "no recovery credit for the full-spool finisher")
    check(ui.toast.text == "拾得碎钱与材料", "full spool reward never promises more thread")
    print("FIRST_THREAD_EXCHANGE spent=", spent, " credited=", returned, " strikes=", strikes, " wounds=", wounds)
    await walk_to(1650)
    check(focus("History_" + MOLD), "inspect the old mold")
    var mold := HOST.find(world, NodePath("History_" + MOLD)) as Area2D
    var actor := HOST.find(world, "npc_threadsmith_apprentice/FriendlyFamilySprite") as Node2D
    var shrine := HOST.find(world, "save_first_bell/SavePointSprite") as Node2D
    check(mold.z_index < player.z_index and behind_mold(actor, mold) and behind_mold(shrine, mold),
        "both halves of the mold draw after the two adjacent props and behind the player")
    check(mold.scale == Vector2.ONE and mold.inspection_caption.scale == Vector2.ONE and mold.get_child(1).shape.size == Vector2(100,80),
        "only the painted pedestal shrinks")
    await snap("05-object")
    await tap(KEY_F)
    check(world.active_overlay == "dialogue" and ui.dialogue_area == HOST.find(world, NodePath("History_" + MOLD)), "F reads the mold")
    check(world.active_save_point_id == "start" and not world.world_passage.active, "reading cannot activate a neighbour")
    await tap(KEY_F)
    await snap("06-reader")
    await tap(KEY_F)
    check(world.active_overlay.is_empty() and HISTORY.discovered(world.story_flags, MOLD), "finish reading without skipping the journal")
    await walk_to(1698)
    check(focus(FIRST_BELL), "rest prompt")
    await tap(KEY_F, 15)
    check(world.active_save_point_id == FIRST_BELL and not world.world_passage.active, "rest records this checkpoint")
    await snap("07-shrine")
    var wallet: int = world.currency_count
    await retire(true)
    await start(true)
    check(world.active_save_point_id == FIRST_BELL and world.currency_count == wallet, "another World restores the earned save")
    check(guide.lit and guide.spent == 0 and guide.end.brightness == 1.0 and HISTORY.discovered(world.story_flags, MOLD), "load restores both lamps and the reading without charging")
    print("FIRST_THREAD_REST checkpoint=", world.active_save_point_id, " lit=", guide.lit, " wallet=", world.currency_count)
    await walk_to(1782)
    check(focus("moss_rain_pipe"), "the drain is available independently of rest")
    var mouth := HOST.find(world, "moss_rain_pipe/BellDrainpipe") as Node2D
    check(mouth != null and mouth.visible and mouth.z_index < 0, "painted pipe sits behind the character")
    await snap("08-pipe")
    await tap(KEY_F)
    check(world.world_passage.active, "F enters the marked pipe")
    await retire()

func alternate_routes() -> void:
    await start()
    world.ui_shell.accessibility.tutorial_hints = false
    await walk_to(1698)
    check(not guide.lit and player.energy == player.max_energy and strikes == 0 and wounds == 0, "simply walk past both lamps and enemy")
    check(not world.story_flags.has("tutorial_action_seen_lamp") and not world.story_flags.has("tutorial_action_seen_attack"), "no hints consumed on a quiet run")
    check(focus(FIRST_BELL), "rest is still offered with teaching off")
    await pad_button(JOY_BUTTON_BACK)
    check(world.active_save_point_id == FIRST_BELL, "bypass still reaches the checkpoint")
    print("FIRST_THREAD_BYPASS lit=", guide.lit, " strikes=", strikes, " wounds=", wounds, " checkpoint=", world.active_save_point_id)
    await retire()

    await start()
    await walk_to(960)
    await frames(22)
    check(world.current_room_id == "overgrowth_gate" and player.position.y > 3778 and wounds == 0, "intentional drop remains open")
    print("FIRST_THREAD_DROP room=", world.current_room_id, " y=", player.position.y)
    await retire()

    await start()
    await walk_to(580)
    world.ui_shell.accessibility.flash_enabled = false
    await pad_button(JOY_BUTTON_Y, 50)
    var after_skill: int = player.energy
    check(guide.lit and guide.end.brightness == 1.0 and not guide.is_processing() and after_skill < player.max_energy, "Y lights both lamps without flashing")
    await walk_to(1120)
    for i in 180:
        if wounds > 0:
            break
        await frames(1)
    await frames(50)
    check(wounds == 1 and player.hp == player.max_hp - 1, "committing still draws a damaging attack")
    check(player.is_on_floor() and world.current_room_id == "moss_descent", "one grounded mistake leaves a chance to act")
    check(player.energy > after_skill and returned.is_empty() and guide.recovered == 0, "hurt gain is not a strike")
    check(world.ui_shell.opening_lesson_stage == "heal" and world.ui_shell.toast.text.contains(str(player.heal_energy_cost)), "offer actual mending cost on the safe landing")
    await snap("09-retry")
    var before: int = player.energy
    await tap(KEY_H, 60)
    check(player.hp == player.max_hp and player.energy == before - player.heal_energy_cost, "earned thread can mend the wound")
    check(not world.ui_shell.toast.text.contains("缝补"), "recovered player no longer sees a heal offer")
    print("FIRST_THREAD_RETRY wounds=", wounds, " healed=", player.hp == player.max_hp, " room=", world.current_room_id)
    await retire()

func run() -> void:
    root.size = Vector2i(1280, 720)
    await learn()
    await alternate_routes()
    check(await RETIRE.drain(self, 3000), "audio retirement")
    print("FIRST_COURT_ROUTE checks=", checks, " failures=", failures)
    quit(0 if failures == 0 else 1)
