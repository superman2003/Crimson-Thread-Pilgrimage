extends "res://scripts/first_court_route_validation.gd"
## Real World scenes, isolated checkpoints. Workshop entrances, key items
## and the archive landing are fixtures. No enemy removal or gate callbacks.
const AHE := preload("res://scripts/ahe_return.gd")
const ROUTES := preload("res://scripts/world_routes.gd")
const NARRATIVE := preload("res://scripts/world_narrative.gd")
const APPRENTICE := "npc_threadsmith_apprentice"
const CHILD := "npc_canal_child"
const SCRIBE := "npc_fugitive_scribe"
const WHEEL := "upgrade_thread_dash_1_wheel"
const BOOK := "ArchiveGreenhouseGimmicks/bookcase_tier1_gate"

func check(ok: bool, message: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        push_error("Name return — " + message)

func fixture(region: String, spawn: Vector2, resume := false) -> void:
    if not resume:
        file = "user://name_return_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
    world = WORLD.instantiate()
    world.world_resume = resume
    world.world_save_path = file
    world.config_path = ROUTES.config_path(region)
    world.entry_spawn_override_enabled = not resume
    world.entry_spawn_override = spawn
    root.add_child(world)
    current_scene = world
    await READY.wait_for(world)
    player = world.player
    await frames(30)

func settle() -> void:
    for i in 3600:
        await process_frame
        if not world.world_loading and not world.chapter_transitioning and not world.world_portal_request_pending and world.world_loader.phase == "idle":
            break
    player = world.player
    await frames(24)
    check(not world.world_loading and player.is_on_floor(), "transition settles on a real floor")

func location(id: String) -> Node:
    return HOST.find(world, NodePath(id))

func walk(x: float) -> void:
    for i in 180:
        var dx := x - player.position.x
        if absf(dx) < 5.0 and absf(player.velocity.x) < 80.0:
            break
        var steer := dx - player.velocity.x * 0.05
        axis(steer, clampf(absf(steer) / 36.0, 0.24, 1.0))
        await frames(1)
    Input.action_release("move_right")
    Input.action_release("move_left")
    await frames(12)
    check(absf(player.position.x - x) < 16, "walk to %d ended at %s" % [x, player.position])

func axis(dx: float, strength := 1.0) -> void:
    Input.action_release("move_left")
    Input.action_release("move_right")
    if absf(dx) > 3:
        Input.action_press("move_right" if dx > 0 else "move_left", strength)

func leap(goal: Vector2, wall := false, hold := 18) -> void:
    await frames(4)
    key(KEY_SPACE, true)
    var release_frame := 24 if wall else hold
    var kicked := false
    for i in 160:
        axis(10.0 if wall and not kicked else goal.x - player.position.x)
        if i == release_frame:
            key(KEY_SPACE, false)
        if wall and not kicked and player.wall_sliding and i > release_frame:
            key(KEY_SPACE, true)
            kicked = true
            release_frame = i + 22
        await frames(1)
        if i > 6 and player.is_on_floor() and player.position.distance_to(goal) < 18:
            break
    axis(0)
    key(KEY_SPACE, false)
    await frames(6)
    check(player.position.distance_to(goal) < 20, "reach %s ended at %s" % [goal, player.position])

func talk_state(expected: String, fail_final := false) -> void:
    await tap(KEY_F)
    var speaker: Area2D = world.ui_shell.dialogue_area
    check(is_instance_valid(speaker) and speaker.get_meta("dialogue_state") == expected, "F opens " + expected)
    if not is_instance_valid(speaker):
        return
    var count := int(speaker.get_meta("world_displayed_total", 0))
    for i in count:
        var body: Label = world.dialogue_text_label
        if body.visible_characters >= 0 and body.visible_characters < body.get_total_character_count():
            await tap(KEY_F)
        check(speaker.get_meta("world_displayed_index") == i, "read the actual line in order")
        if fail_final and i == count - 1:
            world.world_save_failure_injected_for_validation = true
        await tap(KEY_ESCAPE if i == count - 1 else KEY_F)
    check(world.active_overlay.is_empty(), "close conversation")

func court() -> void:
    await fixture(AHE.COURT, Vector2(1618, 3712))
    check(focus(APPRENTICE) and not location("AheMuster").knotted and not location("AheWrist").knotted, "empty hook before speaking")
    await snap("01-missing")
    await tap(KEY_F)
    await tap(KEY_ESCAPE)
    check(not world.story_flags.has(AHE.KNOT), "interrupted request gives no knot")
    await talk_state("names_first_knot")
    check(world.story_flags.get(AHE.KNOT, false) and location("AheWrist").knotted, "the apprentice ties the thread")
    await snap("02-knot")
    await walk(1575)
    check(focus("upgrade_thread_dash_1_access_a"), "nearby door is selectable separately")
    await tap(KEY_F)
    await settle()
    var wheel := location(WHEEL) as Area2D
    check(is_instance_valid(wheel) and not wheel.visible and not location("AheWheel").working, "wheel idle on the closed side")
    world._add_inventory_item("thread_dash", 1, false)
    world._refresh_ability_gates()
    await walk(8132)
    check(not wheel.visible and not world.story_flags.has(AHE.DRAIN), "holding dash is insufficient")
    key(KEY_D, true)
    await tap(KEY_SHIFT, 4)
    key(KEY_D, false)
    await frames(40)
    check(world.story_flags.get(AHE.DRAIN, false) and wheel.visible and location("AheWheel").working, "dash turns the wheel and opens its stop")
    await walk(8300)
    await leap(Vector2(8350, 505))
    await leap(Vector2(8415, 450))
    check(not world.world_collected_ids.has("upgrade_thread_dash_1_resin"), "the gallery no longer pays the return cache")
    await walk(8504)
    await frames(18)
    check(focus(WHEEL) and world.world_collected_ids.get("upgrade_thread_dash_1_resin", false), "wheel has its own landing and resin")
    await snap("03-wheel")
    await tap(KEY_F)
    await settle()
    check(player.position.x > 1620 and player.position.x < 1644 and focus(APPRENTICE), "wheel arrives on the other side facing the correct interaction")
    check(location("AheMuster").call_line == "阿禾？" and not world.story_flags.has(AHE.HEARD), "an echo is not a child's testimony")
    await snap("04-echo")
    await retire(true)
    await fixture(AHE.COURT, Vector2.ZERO, true)
    check(location(WHEEL).visible and world.story_flags.get(AHE.DRAIN, false) and location("AheWrist").knotted, "a new World restores the earned latch and knot")
    await retire()

func pump() -> void:
    await fixture(AHE.CANAL, Vector2(2866, 3280))
    check(focus("upgrade_silk_wall_grip_2_access_a") and not location("AheOutlet").working, "arrive at silent pump")
    world._add_inventory_item("silk_wall_grip", 1, false)
    world._refresh_ability_gates()
    await tap(KEY_F)
    await settle()
    var resin := location("upgrade_silk_wall_grip_2_resin") as Area2D
    var before: int = world.currency_count
    await walk(7682)
    check(not resin.visible and not resin.monitoring and world.currency_count == before, "no payment before the record")
    key(KEY_D, true)
    await frames(20)
    key(KEY_SPACE, true)
    await frames(8)
    key(KEY_SPACE, false)
    await frames(14)
    await tap(KEY_SPACE, 4)
    key(KEY_D, false)
    await frames(44)
    check(world.story_flags.get(AHE.PUMP, false) and location("AhePiston").working, "kick against the wall restores pump pressure")
    check(not resin.visible, "opening the latch does not pay for the record")
    await walk(7790)
    await leap(Vector2(7785, 1010), true)
    await leap(Vector2(7845, 960))
    await leap(Vector2(7950, 910))
    check(resin.visible and resin.monitoring and world.currency_count == before, "cache delivered to the old approach")
    await snap("05-pump")
    await walk(7654)
    check(world.currency_count == before + 55 and world.world_collected_ids.get("upgrade_silk_wall_grip_2_resin", false), "pay once on contact on the way out")
    await walk(7550)
    await tap(KEY_F)
    await settle()
    check(location("AheOutlet").working and world.current_room_id == "pump_atrium", "outlet running at the original return door")
    await snap("06-outlet")
    await retire(true)
    await fixture(AHE.CANAL, Vector2.ZERO, true)
    check(location("AheOutlet").working and not is_instance_valid(location("upgrade_silk_wall_grip_2_resin")), "reload restores the outlet and spent cache")
    await retire()

func tilt(amount: float, hold: int) -> void:
    for value in [amount, 0.0]:
        var motion := InputEventJoypadMotion.new()
        motion.device = 7
        motion.axis = JOY_AXIS_LEFT_X
        motion.axis_value = value
        Input.parse_input_event(motion)
        Input.flush_buffered_events()
        await frames(hold if value != 0.0 else 8)
    check(player.facing == int(signf(amount)) and player._read_attack_direction().x == signf(amount),
        "releasing a partially tilted stick retains horizontal needle reach")

func archive() -> void:
    await fixture(AHE.ARCHIVE, Vector2(4096, 1080))
    var leaf := location("AhePage")
    var case := location(BOOK)
    var money: int = world.currency_count
    var before: Dictionary = world.inventory_counts.duplicate(true)
    check(not case.slid and not leaf.rubbing, "the resting case hides the roll")
    await tilt(-0.55, 5)
    await tilt(0.62, 12)
    await snap("07-shelf")
    world.world_save_failure_injected_for_validation = true
    await pad_button(JOY_BUTTON_X, 48)
    check(case.slid and not case.moving and leaf.page_left > 0, "the actual shelf reveals the line after travel")
    check(not world.story_flags.has(AHE.RUBBING) and not leaf.rubbing, "failed save cannot publish the paper")
    await snap("08-exposed")
    world.world_save_failure_injected_for_validation = false
    await tap(KEY_J, 35)
    check(leaf.rubbing and not leaf.counterprint, "another real hit records the front only")
    await frames(320)
    check(leaf.page_left == 0 and leaf.rubbing, "the brief reveal leaves a physical copy below")
    await snap("09-copy")
    await leap(Vector2(3830, 1042), false, 11)
    await leap(Vector2(3800, 946))
    await frames(38)
    check(leaf.counterprint and leaf.page_left > 0, "a real counterweight reveals the reverse")
    await snap("10-counterprint")
    # Reproduce the order of a budgeted handoff with a redraw already queued.
    var saved := FileAccess.get_sha256(file)
    leaf.queue_redraw()
    location("ArchiveGreenhouseGimmicks").free()
    check(not is_instance_valid(case) and is_instance_valid(leaf), "the shelf can leave before the page")
    await frames(4)
    check(not leaf.visible and not leaf.is_processing(), "a retired shelf leaves no live drawing or polling")
    check(FileAccess.get_sha256(file) == saved, "teardown cannot write another observation")
    await retire(true)
    await fixture(AHE.ARCHIVE, Vector2.ZERO, true)
    check(world.story_flags.get(AHE.RUBBING, false) and not world.story_flags.has(AHE.COPY), "copy survives a fresh World without certifying evidence")
    check(world.currency_count == money and world.inventory_counts == before, "paper grants no new inventory or money")
    check(not is_instance_valid(leaf) and world.story_flags.get(AHE.COUNTERPRINT, false), "reverse survives the new scene")
    await retire()

func river() -> void:
    await fixture(AHE.CANAL, Vector2(1636, 880))
    var boat := location("AheBoat")
    var actor := location(CHILD) as Area2D
    check(focus(CHILD) and not boat.working and boat.boat.y > -3, "paper boat idles below the badge before pressure")
    check(actor.get_node("Wayfinding").interaction_caption.contains("交谈"), "the shop sign also offers conversation")
    await snap("11-skiff")
    # Only supply the preceding visit, never the child's testimony.
    world.story_flags[AHE.KNOT] = true
    world.story_flags["quest_bring_names_started"] = true
    await tap(KEY_F)
    var menu := location("MapPurchaseDialog") as ConfirmationDialog
    var talk := menu.find_child("MapSellerTalk", true, false) as Button
    check(menu.visible and talk.text.contains("线结") and menu.get_cancel_button().has_focus(), "merchant retains opt-in purchasing")
    for i in 8:
        if talk.has_focus():
            break
        await tap(KEY_TAB)
    check(talk.has_focus(), "keyboard can select conversation without buying")
    await tap(KEY_ENTER)
    check(world.active_overlay == "dialogue" and actor.get_meta("dialogue_state") == "names_child_knot", "child recognises the actual knot state")
    if world.active_overlay == "dialogue":
        for i in 3:
            await tap(KEY_F)
            check(not world.story_flags.get(AHE.HEARD, false), "showing a line never commits the round")
            if i == 0:
                await snap("12-recognised")
            await tap(KEY_ESCAPE if i == 2 else KEY_F)
        check(world.story_flags.get(AHE.HEARD, false) and world.currency_count == 0, "full round grants only testimony")
    world.story_flags[AHE.PUMP] = true
    await frames(252)
    check(boat.boat.x > 180.0 and boat.boat.y < -90 and not boat.badge, "the restored jet carries the boat up without claiming the badge")
    await snap("13-backflow")
    world.ui_shell.accessibility.flash_enabled = false
    await frames(6)
    var dock: Vector2 = boat.boat
    await frames(10)
    check(dock == boat.boat and dock.x > 260 and dock.y < -100, "static presentation still points at the upper badge")
    await retire()

func variations() -> void:
    var story := NARRATIVE.new()
    const MEMORY := preload("res://scripts/npc_recollections.gd")
    var chapter: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ROUTES.config_path(AHE.COURT)))
    var person: Dictionary = chapter.npcs.filter(func(npc): return npc.id == APPRENTICE).front()
    var old_round := {"id": MEMORY.local_state(AHE.COURT, "true_ending_branch"), "lines": person.story_dialogue.true_ending_branch}
    var old_key := MEMORY.identity(APPRENTICE, old_round, AHE.COURT)
    var memories := MEMORY.records({old_key: true})
    check(memories.size() == 1 and memories.front().description.contains(old_round.lines.front()),
        "added World rounds cannot evict the last legacy chapter memory")
    var collected := {"testimony_03": 1}
    var half := {AHE.RUBBING: true, AHE.COUNTERPRINT: true, AHE.PUMP: true, AHE.DRAIN: true}
    var search: Dictionary = story.resolve(SCRIBE, [], [], half)
    check(search.state == "names_scribe_rubbing" and search.grant_flags.is_empty(), "rubbing alone cannot certify a name")
    check(story.evaluate_evidence({}, half).acquired_count == 0, "no ending credit from environmental objects")
    var legacy: Dictionary = story.resolve(APPRENTICE, [], [], {"quest_bring_names_started": true})
    check(legacy.state == "names_first_knot", "an earlier waiting save can still earn a knot")
    for order in [[CHILD, SCRIBE], [SCRIBE, CHILD]]:
        var flags := half.duplicate()
        for npc in order:
            var round: Dictionary = story.resolve(npc, [], [], flags, collected)
            if npc == SCRIBE:
                check(round.state == "names_scribe_counterprint", "a real original and the imprint are acknowledged together")
            elif npc == order.back():
                check(round.state == "names_child_copy", "the child recognises the scribe's copy in the other order")
            check(NARRATIVE.completion_flags(round, 0, flags).is_empty(), "no partial credit")
            for flag in NARRATIVE.completion_flags(round, round.lines.size() - 1, flags):
                flags[flag] = true
        check(not flags.has(AHE.KNOT) and not flags.has(AHE.HOME), "no fabricated handoff or completion")
        var result: Dictionary = story.resolve(APPRENTICE, [], [], flags, collected)
        var grant := NARRATIVE.completion_outcome(result, result.lines.size() - 1, flags)
        check(result.state == "names_homecoming" and grant.rewards.get("currency") == 40, "both discovery orders permit one homecoming")
        for flag in grant.flags:
            flags[flag] = true
        check(NARRATIVE.completion_rewards(result, result.lines.size() - 1, flags).is_empty(), "no repeat payment")
        check(story.resolve(CHILD, [], [], flags).state == "names_child_home", "the waiting child hears the news")
        flags["ending_b_done"] = true
        check(story.resolve(CHILD, [], [], flags).state == "aftermath_severed", "an ending keeps its own aftermath")

func homecoming() -> void:
    await fixture(AHE.COURT, Vector2(1618, 3712))
    world.story_flags[AHE.HEARD] = true
    world.story_flags[AHE.COPY] = true
    world.story_flags[AHE.KNOT] = true
    var wallet: int = world.currency_count
    var board := location("AheMuster")
    await frames(4)
    check(board.knotted and not board.returned, "before confirmation the hook is still unfilled")
    await talk_state("names_homecoming", true)
    check(not world.story_flags.get(AHE.HOME, false) and world.currency_count == wallet and not board.returned, "save failure rolls back ink, flags and payment")
    world.world_save_failure_injected_for_validation = false
    await tap(KEY_F)
    check(world.ui_shell.dialogue_area.get_meta("world_displayed_index") == 3, "retry the unpaid last line")
    if world.dialogue_text_label.visible_characters >= 0 and world.dialogue_text_label.visible_characters < world.dialogue_text_label.get_total_character_count():
        await tap(KEY_F)
    await tap(KEY_ESCAPE)
    await frames(12)
    var ritual := preload("res://scripts/ritual_setpieces.gd").find_controller(world)
    if is_instance_valid(ritual) and ritual.weaver_awakening_active:
        check(board.call_line.is_empty(), "the seal presentation cannot cover the roll call")
    await frames(96)
    check(board.returned and not location("AheWrist").knotted and board.call_line.contains("舟九"), "successful retry replaces the wrist knot with a named call")
    check(world.currency_count == wallet + 40 and world.story_flags.get("reward_returned_names_claimed", false), "successful retry pays forty once")
    await snap("14-home")
    await retire(true)
    await fixture(AHE.COURT, Vector2.ZERO, true)
    check(world.currency_count == wallet + 40 and world.story_flags.get(AHE.HOME, false), "homecoming survives a fresh World")
    await retire()

func run() -> void:
    root.size = Vector2i(1280, 720)
    variations()
    await court()
    await pump()
    await river()
    await archive()
    await homecoming()
    check(await RETIRE.drain(self, 3000), "all playback retired")
    print("AHE_RETURN checks=", checks, " failures=", failures)
    quit(0 if failures == 0 else 1)
