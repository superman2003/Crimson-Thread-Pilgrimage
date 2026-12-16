extends SceneTree
const LEVEL_HOST := preload("res://scripts/level_host.gd")
## Isolated input/combat and real first-court views. Not a natural campaign clear.
const FOCUS := preload("res://scripts/camera_focus.gd")
const ROOMS := preload("res://scripts/room_camera.gd")
const PRESENTATION := preload("res://scripts/first_court_presentation.gd")
const MOVEMENT_ART := preload("res://scripts/player_movement_art.gd")
const SAVE := preload("res://scripts/world_state.gd")
var checks := 0
var failures: Array[String] = []
var healing_events: Array[String] = []
var capture := false

func _initialize() -> void:
    capture = "--capture" in OS.get_cmdline_user_args()
    call_deferred("run")

func check(ok: bool, label: String) -> void:
    checks += 1
    if not ok: failures.append(label)

func frames(count: int = 3) -> void:
    for i in count:
        await physics_frame
        await process_frame

func release() -> void:
    for action in ["heal", "move_left", "move_right", "jump", "dash", "attack"]:
        Input.action_release(action)

func run() -> void:
    root.size = Vector2i(1280,720)
    _opening_presentation_math()
    _zone_rules()
    preload("res://scripts/room_camera_doorway_validation.gd").new().run(check)
    await _healing_and_duel()
    await _first_court()
    release()
    await frames()
    for label in failures: push_error(label)
    print("FIRST_COURT_EXPERIENCE checks=%d failures=%d fixture_scope=local_damage_and_room_views" % [checks,failures.size()])
    call_deferred("quit", 0 if failures.is_empty() else 1)

func _opening_presentation_math() -> void:
    check(PRESENTATION.applies(PRESENTATION.REGION, "entry_bell"), "Opening mode applies at its safe arrival")
    check(not PRESENTATION.applies(PRESENTATION.REGION, "court_hub"), "Central court retains original presentation")
    check(not PRESENTATION.applies("demo_ch02_rain_foundry_canal", "entry_bell"), "Other regions cannot accidentally enter the pilot")
    check(PRESENTATION.edge_color(PRESENTATION.REGION, "terrain_root_road_0_1").a > PRESENTATION.BASE_EDGE.a, "Existing opening support edge gains contrast")
    check(PRESENTATION.edge_color(PRESENTATION.REGION, "terrain_root_road_0_4") == PRESENTATION.BASE_EDGE, "Nearby unrelated surface retains old rim")


func _zone_rules() -> void:
    var focus = FOCUS.new()
    focus.region_bounds = Rect2(0,0,5000,3000)
    var rooms = ROOMS.new()
    rooms.configure([
        {"id":"hall", "layout_rect":[0,0,2000,2000], "camera_bounds":[0,0,2100,2100]},
        {"id":"pocket", "layout_rect":[600,400,400,300], "camera_bounds":[400,200,1000,600]},
        {"id":"bad", "layout_rect":[0,0,100,100], "camera_bounds":[0,0,-1,600]}
    ],focus)
    check(rooms.zones.size()==2,"Invalid authored bounds do not create a zone")
    rooms.update(focus,Vector2(500,500))
    check(rooms.current.id=="hall","Outer hall is selected")
    rooms.update(focus,Vector2(605,500),1.0/60)
    check(rooms.current.id=="hall","Doorway edge does not oscillate into nested pocket")
    rooms.update(focus,Vector2(650,500),1.0/60)
    check(rooms.current.id=="pocket","Entering nested pocket selects its smaller view")
    check(rooms.display_bounds.position.x > 0 and rooms.display_bounds.position.x < 400,"Room transition blends instead of snapping the full limit")
    for i in 60: rooms.update(focus,Vector2(650,500),1.0/60)
    check(rooms.display_bounds.position.distance_to(Vector2(400,200))<1,"Room transition reaches authored framing")
    rooms.update(focus,Vector2(1008,500),1.0/60)
    check(rooms.current.id=="pocket","Return doorway retains the room within hysteresis")
    rooms.update(focus,Vector2(1050,500),1.0/60)
    check(rooms.current.id=="hall","Leaving beyond doorway margin restores the hall")
    focus.push_lock("boss_arena",Rect2(500,300,1400,800),100,true,true)
    rooms.update(focus,Vector2(650,500))
    check(focus._select_lock().priority==100,"Boss event overrides exploration bounds")
    focus.remove_lock("boss_arena")
    check(focus._select_lock().priority==10,"Releasing event restores exploration framing")
    rooms.update(focus,Vector2(4000,2500))
    check(not focus.locks.has(ROOMS.LOCK_ID),"Outside authored rooms returns to regional follow")
    rooms.configure([],focus)
    check(rooms.zones.is_empty() and rooms.current.is_empty(),"Region/passage reconfiguration clears all room state")

func _healing_and_duel() -> void:
    var stage := Node2D.new()
    root.add_child(stage)
    var floor_body := StaticBody2D.new()
    floor_body.position = Vector2(1100,3617)
    var collision := CollisionShape2D.new()
    var shape := RectangleShape2D.new()
    shape.size = Vector2(2000,10)
    collision.shape = shape
    floor_body.add_child(collision)
    stage.add_child(floor_body)
    var player = load("res://scenes/Player.tscn").instantiate()
    stage.add_child(player)
    player.feel = null
    player.global_position = Vector2(1000,3612)
    player.heal_state_changed.connect(func(state: String): healing_events.append(state))
    await frames(15)
    check(player.is_on_floor(),"Healing fixture uses actual floor contact")
    player.hp = player.max_hp - 2
    player.energy = player.max_energy
    Input.action_press("move_right")
    Input.action_press("heal")
    await frames(1)
    check(player.energy == player.max_energy and player.heal_timer == 0,"Heal with existing movement input spends no resource")
    check(healing_events.is_empty(),"Rejected heal emits no started/interrupted event")
    release()
    await frames(15)
    var hp_before: int = player.hp
    Input.action_press("heal")
    await frames(1)
    Input.action_release("heal")
    check(player.energy == player.max_energy-player.heal_energy_cost and player.hp==hp_before,"Accepted heal reserves cost before restoring health")
    await frames(58)
    check(player.hp==hp_before+1 and healing_events==["started","completed"],"One press completes exactly one heal after its real input window")
    var energy_after: int = player.energy
    await frames(40)
    check(player.energy==energy_after and player.hp==hp_before+1,"Idle frames do not repeat healing or refund payment")
    player.energy=player.max_energy
    player.heal_cooldown=0
    healing_events.clear()
    Input.action_press("heal")
    await frames(2)
    Input.action_release("heal")
    Input.action_press("move_left")
    await frames(2)
    release()
    check(player.hp==hp_before+1 and player.energy==player.max_energy-player.heal_energy_cost,"Moving after accepted heal interrupts with its configured full loss")
    check(healing_events==["started","interrupted"],"Movement cancellation settles exactly once")
    await frames(45)
    # The actual authored first enemy and species profile, on a simple real floor.
    var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/demo_ch01_moss_bell_court.json"))
    var spawn: Dictionary = config.enemy_spawns[0]
    var enemy := Area2D.new()
    enemy.set_script(load("res://scripts/enemy_actor.gd"))
    enemy.configure(spawn,String(spawn.sprite),false,config.ai_profiles.moss_larva)
    enemy.position=Vector2(spawn.position[0],spawn.position[1])
    stage.add_child(enemy)
    check(enemy.ai_commands.size()==2 and enemy.ai_commands[0].type=="melee" and enemy.ai_commands[1].type=="lunge" and enemy.ai_commands[0].windup>=0.5 and enemy.ai_commands[1].windup>=0.5,"First duel retains two distinct, readable species attacks")
    check(minf(enemy.ai_commands[0].recover,enemy.ai_commands[1].recover) > player.heal_duration+0.2,"Both first-duel attacks have a genuine recovery window long enough to heal")
    player.global_position=Vector2(1140,3612)
    player.velocity=Vector2.ZERO
    player.hp=player.max_hp-1
    player.energy=player.max_energy
    player.heal_cooldown=0
    player.hurt_timer=0
    await frames(3)
    var reached_windup := false
    for i in 150:
        await frames(1)
        if enemy.state=="windup":
            reached_windup=true
            break
    check(reached_windup,"Damage-enabled first enemy naturally starts an attack")
    hp_before=player.hp
    healing_events.clear()
    Input.action_press("heal")
    await frames(1)
    Input.action_release("heal")
    await frames(38)
    check(player.hp < hp_before and player.heal_timer==0,"Actual enemy hit interrupts a greedy heal before completion")
    check(healing_events==["started","interrupted"],"Enemy interrupt settles once without a completion")
    # Withdraw while the previous attack finishes; approach a fresh windup,
    # rather than placing the player into a partially elapsed attack.
    player.global_position=Vector2(950,3612)
    player.velocity=Vector2.ZERO
    await frames(90)
    player.global_position=enemy.global_position+Vector2(-50,40)
    player.velocity=Vector2.ZERO
    player.hurt_timer=0
    player.energy=player.max_energy
    player.heal_cooldown=0
    reached_windup=false
    for i in 180:
        await frames(1)
        if enemy.state=="windup":
            reached_windup=true
            break
    check(reached_windup,"First enemy offers another readable attack without resetting its AI")
    Input.action_press("move_left")
    # The curl advances about 25 pixels and needs a longer retreat than a bite.
    await frames(24)
    release()
    var reached_recovery := false
    for i in 40:
        await frames(1)
        if enemy.state=="recover":
            reached_recovery=true
            break
    check(reached_recovery,"Retreating from windup reaches a genuine enemy recovery state")
    hp_before=player.hp
    healing_events.clear()
    Input.action_press("heal")
    await frames(1)
    Input.action_release("heal")
    await frames(54)
    check(player.hp==hp_before+1 and healing_events==["started","completed"],"Retreat then heal completes in actual recovery: hp=%d->%d events=%s enemy=%s player=%s" % [hp_before,player.hp,healing_events,enemy.state,player.global_position])
    enemy.queue_free()
    await frames(4)
    player.respawn_at(Vector2(1000,3612))
    player.hp=player.max_hp-1
    player.energy=player.max_energy
    player.heal_cooldown=0
    await frames(15)
    healing_events.clear()
    Input.action_press("heal")
    await frames(2)
    Input.action_release("heal")
    var frozen_timer: float = player.heal_timer
    var reserved_energy: int = player.energy
    player.ui_input_locked=true
    await frames(6)
    check(is_equal_approx(player.heal_timer, frozen_timer) and player.heal_reserved_cost > 0 and player.energy == reserved_energy and healing_events == ["started"], "Menu lock freezes healing without forfeiting reserved thread")
    player.ui_input_locked=false
    await frames(56)
    check(player.heal_timer==0 and player.hp==player.max_hp and player.energy==reserved_energy and healing_events==["started","completed"],"Closing menu resumes the frozen heal to completion")
    stage.queue_free()
    await frames(4)

func _crown_walk_drop(world: Node) -> void:
    var rooms := ROOMS.new()
    var focus := FOCUS.new()
    rooms.configure(world.config.map_rooms, focus)
    # Keep the live lock from the low walkway. An instant reset at the
    # landing would hide a missing handoff between the two rooms.
    rooms.update(focus, Vector2(3011, 780))
    var ledge := Vector2(3406, 1408)
    for point in [Vector2(3129, 781), Vector2(3214, 893), Vector2(3243, 975),
            Vector2(3300, 1208), Vector2(3328, 1344), ledge]:
        rooms.update(focus, point, 0.1)
    check(world._room_for_position(ledge).get("id") == "bell_ascent",
        "The west rock steps below the belfry belong to the bell shaft")
    check(rooms.current.get("id") == "bell_ascent" and rooms.display_bounds.end.y >= ledge.y + 48.0,
        "Walking off the crown keeps the landing inside the camera limits")
    # Stepping a little farther east can keep the shaft's edge margin
    # active on the court floor even when the room label already changed.
    for x in [3508, 3550, 3600, 3680]:
        rooms.update(focus, Vector2(3496, 1504))
        for tick in range(1, 41):
            rooms.update(focus, Vector2(3496, 1504).lerp(Vector2(x, 2126), tick / 40.0), 1.0 / 60.0)
        check(rooms.current.get("id") == "court_hub",
            "The next drop hands off to the upper court at x=%d" % x)


func _first_court() -> void:
    var world = load("res://scenes/World.tscn").instantiate()
    world.world_resume=false
    world.world_save_path="user://first_court_experience.json"
    root.add_child(world)
    await preload("res://scripts/world_ready_validation_helper.gd").wait_for(world)
    current_scene=world
    await frames(8)
    _crown_walk_drop(world)
    world.set_process(false)
    world.player.set_physics_process(false)
    for enemy in get_nodes_in_group("enemy"): enemy.set_physics_process(false)
    check(preload("res://scripts/world_ready_validation_helper.gd").original_camera_zones(world)==42,"All 42 authored first-court rooms have dedicated framing")
    _cistern_west_return(world)
    var camera: Camera2D = world.player.get_node("Camera2D")
    for zone in world.player.room_camera.zones:
        world.player.global_position=zone.triggers[0].get_center()
        world.player.reset_camera_after_arrival()
        var half := Vector2(root.size)/camera.zoom*0.5
        var center := camera.get_screen_center_position()
        var screen := Rect2(center-half,half*2)
        check(screen.has_point(world.player.global_position+Vector2(0,-40)),String(zone.id)+" camera contains player body at authored room center")
        check(camera.limit_left<camera.limit_right and camera.limit_top<camera.limit_bottom,String(zone.id)+" camera limits stay ordered")
    for view in [["entry",Vector2(350,3400)],["first_duel",Vector2(1050,3612)],["shrine",Vector2(1810,3752)],["hub",Vector2(2580,3892)],["pre_boss",Vector2(5420,3920)]]:
        world.player.global_position=view[1]
        world.player.reset_camera_after_arrival()
        world._update_room_visit()
        await frames(25)
        var expected_opening: bool = String(view[0]) in ["entry", "first_duel", "shrine"]
        check(bool(world.player.get_meta(PRESENTATION.PLAYER_META, false)) == expected_opening, String(view[0])+" sets or clears the scoped feedback")
        var layer := world.flat_map_art.get_node_or_null("PaintedBackdrop") as CanvasItem
        check(layer != null and (layer.modulate.r < 0.8 if expected_opening else is_equal_approx(layer.modulate.r, 1.0)), String(view[0])+" sets or restores only the distant backdrop")
        if expected_opening:
            for i in world.ui_shell.tactical_cards.size():
                var occupied := not String(world.ui_shell.tactical_icons[i].get_meta("asset_id", "")).is_empty()
                check(world.ui_shell.tactical_cards[i].visible == occupied, String(view[0])+" keeps occupied slot and omits empty placeholder "+str(i))
            check(not world.ui_shell.tutorial_hint.visible, "Opening leaves room for the contextual lesson")
        else:
            check(not world.ui_shell.tactical_cards[3].visible, "Empty slots stay hidden beyond the pilot")
            check(world.ui_shell.tutorial_hint.visible, String(view[0])+" restores the standard tutorial hint outside the opening rooms")
            check(not world.ui_shell.hearts.visible and not world.ui_shell.energy_status.visible, String(view[0])+" keeps full-resource numbers hidden under default compact HUD")
            check(not world.ui_shell.mechanism_status.visible, String(view[0])+" keeps unrepaired crest slot silent under default compact HUD")
            for button: Button in world.ui_shell.quick_actions:
                check(is_equal_approx(button.self_modulate.a, 0.70), String(view[0])+" dims idle shortcut button under default compact HUD")
        check(absf(camera.get_screen_center_position().y-world.player.global_position.y)<270,String(view[0])+" player footing stays in view")
        if String(view[0]) == "entry":
            for child in LEVEL_HOST.children(world):
                if child.has_node("WorldPortalArch"):
                    check(not child.get_node("WorldPortalArch").visible,"Legacy route has no luminous doorway overlay")
                    check(child.get_node("Wayfinding").scale.x < 0.8,"Route sign remains compact beside the first landing")
        if capture:
            world.ui_shell.toast.text=""
            await RenderingServer.frame_post_draw
            DirAccess.make_dir_recursive_absolute("res://../artifacts/first_court")
            root.get_texture().get_image().save_png("res://../artifacts/first_court/"+String(view[0])+".png")
    var player: Node = world.player
    player.global_position = Vector2(1810, 3752)
    world._update_room_visit()
    await frames(25)
    var gap_backdrop: CanvasItem = world.flat_map_art.get_node("PaintedBackdrop")
    var dimmed: Color = gap_backdrop.modulate
    for point in [Vector2(1910, 3752), Vector2(1500, 3410)]:
        player.global_position = point
        check(world._room_for_position(point).is_empty(), "Authored seam or jump apex is outside a room")
        world._update_room_visit()
        await frames(25)
        check(world.current_room_id == "first_bell_shrine" and PRESENTATION.hud_active(world) and bool(player.get_meta(PRESENTATION.PLAYER_META, false)),
            "HUD and camera presentation retain the last valid room across a seam")
        check(gap_backdrop.modulate.is_equal_approx(dimmed), "Backdrop does not flash brighter across a seam")
    player.prepare_region_handoff()
    check(not player.has_meta(PRESENTATION.PLAYER_META), "Region handoff clears opening presentation metadata")
    var ui: Node = world.ui_shell
    world.player = null
    world.active_overlay = "map"
    ui.mechanism_status.show()
    for card in ui.tactical_cards:
        card.show()
    ui._sync_overlay_visibility_and_focus(0.0)
    ui._refresh_player_vitals_hud(0.0)
    check(not ui.mechanism_status.visible and ui.tactical_cards.all(func(card): return not card.visible),
        "Overlay hides mechanism and tactical cards even if no player is attached")
    world.player = player
    world.active_overlay = ""
    # Verify global compact HUD transitions (injury/spend/full-HUD toggle) and
    # distant physical portal sign dimming outside the opening three rooms.
    player.global_position = Vector2(2580, 3892)
    world._update_room_visit()
    await frames(4)
    check(not PRESENTATION.hud_active(world), "Hub view sits outside the opening three rooms")
    player.hp = player.max_hp - 1
    player.energy = player.max_energy - 10
    ui._process(0.0)
    check(ui.hearts.visible and ui.energy_status.visible, "Injury and thread spend immediately surface numeric HUD readouts")
    player.hp = player.max_hp
    player.energy = player.max_energy
    ui._process(0.0)
    check(not ui.hearts.visible and not ui.energy_status.visible, "Full health and thread return to compact numeric silence")
    ui.accessibility["compact_hud"] = false
    ui._apply_accessibility()
    ui._process(0.0)
    check(ui.hearts.visible and ui.energy_status.visible and ui.mechanism_status.visible, "Turning compact HUD off restores full persistent readouts outside the opening")
    for button: Button in ui.quick_actions:
        check(is_equal_approx(button.self_modulate.a, 1.0), "Turning compact HUD off restores full shortcut opacity")
    player.global_position = Vector2(350, 3400)
    world._update_room_visit()
    ui._process(0.0)
    check(PRESENTATION.hud_active(world) and ui.hearts.visible and ui.energy_status.visible and ui.mechanism_status.visible and not ui.tutorial_hint.visible,
        "Turning compact HUD off restores full readouts in opening rooms while preserving opening tutorial_hint rhythm")
    ui.accessibility["compact_hud"] = true
    ui._apply_accessibility()
    var hub_portal: Area2D = LEVEL_HOST.find(world, "moss_rain_pipe") as Area2D
    check(is_instance_valid(hub_portal), "Hub-adjacent physical portal exists for wayfinding dimming check")
    if is_instance_valid(hub_portal):
        var hub_sign: Node2D = hub_portal.get_node("Wayfinding")
        player.global_position = Vector2(2580, 3892)
        world._update_room_visit()
        hub_sign._process(0.0)
        check(not PRESENTATION.hud_active(world) and hub_sign.physical_sign and not hub_sign.nearby and is_equal_approx(hub_sign.self_modulate.a, 0.63),
            "Distant physical portal sign dims to 0.63 outside the opening rooms")
        player.global_position = hub_portal.global_position
        hub_sign._process(0.0)
        check(hub_sign.nearby and is_equal_approx(hub_sign.self_modulate.a, 1.0),
            "Approaching physical portal sign restores full opacity outside the opening rooms")
    var route_art: Node = world.flat_map_art.get_node_or_null("OpeningRouteLamps")
    check(route_art != null and route_art.get_child_count() == 4, "Four non-colliding lamps mark the designed main route")
    var shrine: Area2D = LEVEL_HOST.find(world, "save_first_bell") as Area2D
    if shrine == null:
        var shrine_data: Dictionary = world.config.get("save_points", [])[0]
        shrine = world._make_save_point(shrine_data)
    var light := shrine.get_node_or_null("FirstBellWarmth") as Sprite2D
    check(light != null, "First bell has its distinct steady visual beacon")
    if light != null:
        var stillness := shrine.modulate.a
        var brightness := light.modulate.a
        world._play_save_point_activation(shrine)
        check(light.modulate.a > brightness and bool(shrine.get_meta("activated", false)), "Activation establishes a brighter persisted state")
        check(shrine.modulate.a == stillness, "Activation does not strobe the shrine or the prompt")
    if not shrine.is_inside_tree():
        shrine.free()
    # Positioning below is a fixture: the normal route is exercised separately.
    # Real movement and grounded tutorial adapter, with actors paused in this view fixture.
    world.player.respawn_at(Vector2(350,3400))
    world.player.set_physics_process(true)
    world._warm_arrival_cave()
    world._warm_arrival_terrain()
    world._warm_arrival_platforms()
    await frames(15)
    world.current_room_id="entry_bell"
    world.story_flags.erase("tutorial_action_seen_jump")
    world.ui_shell.toast_age=6
    world._update_first_journey_hint()
    check(bool(world.story_flags.get("tutorial_action_seen_jump",false)),"Safe first jump encounter teaches exactly once")
    world.toast_label.text="sentinel"
    world.ui_shell.toast_age=6
    world._update_first_journey_hint()
    check(world.toast_label.text=="sentinel","Returning to entry does not repeat jump instructions")
    world.player.respawn_at(Vector2(1710,3752))
    world._warm_arrival_cave()
    world._warm_arrival_terrain()
    world._warm_arrival_platforms()
    await frames(15)
    world.current_room_id="first_bell_shrine"
    world.player.hp=world.player.max_hp-1
    world.player.energy=world.player.max_energy
    world.story_flags.erase("tutorial_action_seen_heal")
    world.ui_shell.toast_age=6
    world.active_overlay="map"
    world._update_first_journey_hint()
    check(not world.story_flags.has("tutorial_action_seen_heal"),"Menu does not consume unseen healing lesson")
    world.active_overlay=""
    world.ui_shell.toast_age=6
    world._update_first_journey_hint()
    check(bool(world.story_flags.get("tutorial_action_seen_heal",false)),"Injured player with energy receives first healing lesson in safe shrine")
    check(world.toast_label.text.contains(world.ui_shell._short_binding("heal")),"Lesson uses current input binding")
    var saved = SAVE.new()
    check(saved.read(world.world_save_path) and bool(saved.data.story_flags.get("tutorial_action_seen_heal",false)),"First lesson persists through the actual save adapter")
    world.player.hp=world.player.max_hp
    world.story_flags.erase("tutorial_action_seen_tool")
    world.ui_shell.toast_age=6
    world._update_first_journey_hint()
    check(bool(world.story_flags.get("tutorial_action_seen_tool",false)),"Safe shrine introduces the equipped tool once")
    var lesson: String = world.toast_label.text
    check(lesson.contains(world.ui_shell._short_binding("tool_cast")),"Tool lesson follows current remapping")
    check(lesson.contains(world.ui_shell._short_binding("build_menu")) and lesson.contains("付费补给") and not lesson.contains("休息可补"),"First tool lesson directs players to paid Build resupply instead of promising free charges")
    var language := preload("res://scripts/ui_language.gd")
    var previous_locale := TranslationServer.get_locale()
    check(language.apply("en") and String(world.toast_label.atr(lesson)).contains("open Build and buy charges"),"English tool lesson also distinguishes rest from buying charges")
    language.apply("en" if previous_locale == "en" else "zh_CN")
    world.toast_label.text="sentinel"
    world.ui_shell.toast_age=6
    world._update_first_journey_hint()
    check(world.toast_label.text=="sentinel","Second shrine stop does not repeat tool instruction")
    world.player.respawn_at(Vector2(250,3400))
    world._warm_arrival_cave()
    world._warm_arrival_terrain()
    world._warm_arrival_platforms()
    await frames(15)
    world.current_room_id="entry_bell"
    world.story_flags.erase("tutorial_action_seen_move")
    world.ui_shell.toast_age=6
    world._update_first_journey_hint()
    check(bool(world.story_flags.get("tutorial_action_seen_move",false)),"Entry teaches movement before its jump obstacle")
    world.story_flags.erase("tutorial_action_seen_jump")
    world.story_flags.erase("tutorial_action_seen_attack")
    world.player.global_position.x = 350
    world._update_first_journey_hint()
    check(world.toast_label.text.contains("跳跃"),"Crossing the approach replaces stale movement text without waiting for its toast clock")
    world.current_room_id = "moss_descent"
    world._update_first_journey_hint()
    check(world.toast_label.text.contains("挥刃"),"Entering the enemy room replaces the stale jump lesson")
    world.ui_shell._audio_save_feedback({"persisted":false,"reason":"volume save failure"})
    world.current_room_id = "first_bell_shrine"
    world._update_first_journey_hint()
    check(world.toast_label.text == "volume save failure","Leaving a lesson does not erase newer settings feedback")
    world.ui_shell.accessibility["tutorial_hints"] = false
    world.ui_shell.toast_age = 6
    world.story_flags.erase("tutorial_action_seen_heal")
    world.player.hp = world.player.max_hp - 1
    world.player.energy = world.player.max_energy
    world._update_first_journey_hint()
    check(not world.story_flags.has("tutorial_action_seen_heal"),"Turning exploration hints off does not consume unseen action lessons")
    # Emulate a cleared descent after the attack lesson, with real jump input.
    world.story_flags["tutorial_action_seen_attack"] = true
    Input.action_press("jump")
    await frames(5)
    Input.action_release("jump")
    world.current_room_id = "moss_descent"
    world.ui_shell.accessibility["tutorial_hints"] = true
    world.ui_shell.toast_age = 6
    check(not world.player.is_on_floor() and world.player.velocity.y < 0.0, "Descent teaching fixture begins during a real jump")
    check(preload("res://scripts/level_world_start.gd").first_journey_heal_safe(world), "Descent healing fixture has no active threat nearby")
    world._update_first_journey_hint()
    check(not world.story_flags.has("tutorial_action_seen_heal"), "An already seen attack lesson cannot bypass the airborne guard for healing")
    world.ui_shell.accessibility["tutorial_hints"] = false
    await frames(60)
    world.current_room_id = "moss_descent"
    world.ui_shell.accessibility["tutorial_hints"] = true
    world.ui_shell.toast_age = 6
    check(world.player.is_on_floor() and world.player._can_start_action() and world.player.land_timer <= 0.0, "Healing fixture is grounded and action-ready again")
    var former_timer: float = world.player.land_timer
    world.player.land_timer = 0.1
    world._update_first_journey_hint()
    check(not world.story_flags.has("tutorial_action_seen_heal"), "Healing guidance also waits for landing recovery")
    world.player.land_timer = former_timer
    world._update_first_journey_hint()
    check(bool(world.story_flags.get("tutorial_action_seen_heal", false)), "Safe grounded player in the descent receives healing guidance")
    world.player.hp = world.player.max_hp
    world.player.global_position=Vector2(5800,3980)
    world.player.reset_camera_after_arrival()
    world._set_boss_arena_locked(true)
    world.player.room_camera.update(world.player.camera_focus,world.player.global_position)
    world.player.camera_focus.apply_limits(camera)
    check(world.player.camera_focus.active_lock=="boss_arena","Production Boss seal overrides first-court room view")
    world._set_boss_arena_locked(false)
    check(world.player.camera_focus.active_lock=="exploration_room","Production seal release restores first-court room view")
    world._set_boss_arena_locked(true)
    world.player.respawn_at(Vector2(350,3400))
    check(world.player.camera_focus.active_lock=="exploration_room" and world.player.room_camera.current.id=="entry_bell","Actual respawn signal clears Boss event and selects the recovery room")
    check(camera.get_screen_center_position().distance_to(world.player.global_position)<240,"Respawn visible center is correct immediately, before a render tick")
    await _gear_terrace_road_clearance(world)
    await _boss_gate_prompt(world)
    world.queue_free()
    await frames(4)


## Positioned collision fixture for an otherwise continuous no-jump route.
func _cistern_west_return(world: Node) -> void:
    var rooms := ROOMS.new()
    var focus := FOCUS.new()
    rooms.configure(world.config.map_rooms, focus)
    var shaft := Vector2(2880, 4400)
    # Follow the drop with the previous lock still active. A fresh arrival
    # would discard that lock and could hide the missing room handoff.
    for x in [2651, 2706, 2769]:
        var landing := Vector2(x, 4926)
        rooms.update(focus, shaft)
        check(rooms.current.get("id") == "cistern_shaft", "West drop begins in the shaft")
        for tick in range(1, 37):
            rooms.update(focus, shaft.lerp(landing, tick / 36.0), 1.0 / 60.0)
        check(world._room_for_position(landing).get("id") == "cistern_ring",
            "West return tread at x=%d belongs to the cistern ring" % x)
        check(rooms.current.get("id") == "cistern_ring" and rooms.display_bounds.end.y >= landing.y + 48.0,
            "West return tread at x=%d remains in frame after the drop" % x)


func _gear_terrace_road_clearance(world: Node) -> void:
    var player: CharacterBody2D = world.player
    player.set_physics_process(false)
    player.global_position=Vector2(4975,3878)
    world._warm_arrival_cave()
    world._warm_arrival_terrain()
    world._warm_arrival_platforms()
    await frames(3)
    var body := player.get_node("CollisionShape2D") as CollisionShape2D
    var path := PhysicsShapeQueryParameters2D.new()
    path.shape=body.shape
    path.collision_mask=player.collision_mask
    path.exclude=[player.get_rid()]
    path.collide_with_areas=false
    var road_clear := true
    for x in range(4870,5141,5):
        path.transform=Transform2D(0.0,Vector2(x,3878)+body.position)
        if not player.get_world_2d().direct_space_state.intersect_shape(path,1).is_empty():
            road_clear=false
            break
    check(road_clear,"Gear Terrace continuous stone road fits the full player body under the optional upper shelf")


func _boss_gate_prompt(world: Node) -> void:
    var approach := Vector2(5740, 3980)
    world.player.global_position = approach
    world.player.set_physics_process(false)
    world._warm_arrival_cave()
    world._warm_arrival_terrain()
    world._warm_arrival_platforms()
    world.world_gameplay_residency.warm_arrival(world, approach)
    await frames(3)
    var gate: Area2D = LEVEL_HOST.find(world, "boss_gate")
    check(is_instance_valid(gate), "production first-court bell gate exists")
    if gate == null:
        return
    var marker: Node = gate.get_node("Wayfinding")
    marker._process(0)
    check(world.interaction_target() == gate and marker.nearby and not marker.interaction_caption.is_empty(), "first boss entry still exposes its real nearby gate prompt")
    world.boss_unlocked = true
    world._try_interact()
    check(world.boss_spawned and is_instance_valid(world.boss_arena_lock_body), "normal gate dispatch still starts the encounter and seals the real arena")
    if not world.boss_spawned:
        return
    marker._process(0)
    check(world.interaction_target() != gate and not marker.nearby and marker.interaction_caption.is_empty(), "sealed gate retires its misleading entry prompt during the boss fight")
    var actor: Node = world.boss_actor
    var lock: Node = world.boss_arena_lock_body
    world.toast_label.text = "keep live encounter notice"
    world._try_interact()
    world._activate_boss_gate()
    check(world.boss_actor == actor and world.boss_arena_lock_body == lock and world.toast_label.text == "keep live encounter notice", "neither repeated dispatch nor the direct gate callback restarts a sealed encounter")
    world._set_boss_arena_locked(false)
    await frames(2)
    world._activate_boss_gate()
    check(world.boss_actor == actor and is_instance_valid(world.boss_arena_lock_body),
        "an existing but unsealed retry actor is sealed without spawning a duplicate")
