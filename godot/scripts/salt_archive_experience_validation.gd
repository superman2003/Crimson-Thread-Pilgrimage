extends SceneTree
const LEVEL_HOST := preload("res://scripts/level_host.gd")
## Real production camera/actors with positioned fixtures; not a natural chapter clear.
const PATH := "res://data/demo_ch03_saltwhite_archive.json"
const SAVE_PATH := "user://salt_archive_experience.json"
var checks := 0
var failures: Array[String] = []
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

func pause_world(world: Node) -> void:
    world.set_process(false)
    world.set_physics_process(false)
    world.player.set_physics_process(false)
    world.player.feel = null
    for enemy in get_nodes_in_group("enemy"):
        enemy.set_physics_process(false)

func run() -> void:
    root.size = Vector2i(1280, 720)
    await encounters()
    await room_views()
    for action in ["attack", "move_left", "move_right", "heal"]:
        Input.action_release(action)
    await frames()
    for failure in failures: push_error(failure)
    print("SALT_ARCHIVE_EXPERIENCE checks=%d failures=%d fixture_scope=positioned_camera_and_live_local_combat" % [checks, failures.size()])
    call_deferred("quit", 0 if failures.is_empty() else 1)

func encounters() -> void:
    var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH))
    var stage := Node2D.new()
    root.add_child(stage)
    var floor_body := StaticBody2D.new()
    var collision := CollisionShape2D.new()
    var rectangle := RectangleShape2D.new()
    rectangle.size = Vector2(9000, 20)
    collision.shape = rectangle
    floor_body.position = Vector2(4000, 2650)
    floor_body.add_child(collision)
    stage.add_child(floor_body)
    var player = load("res://scenes/Player.tscn").instantiate()
    stage.add_child(player)
    player.feel = null
    player.global_position = Vector2(3000, 2640)
    await frames(15)
    check(player.is_on_floor(), "Encounter fixture has physical floor contact")
    # Same configure contract as direct spawn and tree-out residency prefabs.
    for eid in ["E06", "E12", "E04"]:
        player.respawn_at(Vector2(2030 if eid == "E06" else (4795 if eid == "E12" else 3000), 2640))
        await frames(4)
        var spawn: Dictionary = {}
        for record in data.enemy_spawns:
            if record.id == eid: spawn = record
        var enemy := Area2D.new()
        enemy.set_script(load("res://scripts/enemy_actor.gd"))
        enemy.configure(spawn, String(spawn.sprite), false, data.ai_profiles[spawn.kind])
        enemy.position = Vector2(spawn.position[0], 2600)
        stage.add_child(enemy)
        enemy.set_physics_process(false)
        check(enemy.ai_commands.size() == 2, eid + " retains both species attacks")
        check(int(enemy.ai_commands[0].damage) > 0 and int(enemy.ai_commands[1].damage) > 0, eid + " keeps damage enabled")
        if eid != "E04":
            player.global_position = Vector2(2030 if eid == "E06" else (4795 if eid == "E12" else 3000), 2640)
            player.velocity = Vector2.ZERO
            var hp_before: int = player.hp
            enemy.set_physics_process(true)
            await frames(180)
            check(not enemy.engage_announced and player.hp == hp_before, eid + " does not initiate combat at the NPC's horizontal position: player=%s enemy=%s spawn=%s leash=%s engaged=%s hp=%d->%d" % [player.global_position, enemy.global_position, enemy.spawn_position, enemy.leash_radius, enemy.engage_announced, hp_before, player.hp])
            check(absf(enemy.global_position.x - enemy.spawn_position.x) <= enemy.leash_radius + 1, eid + " patrol stays in its authored territory")
            if eid == "E12":
                player.respawn_at(Vector2(5180, 2640))
                await frames(180)
                check(not enemy.engage_announced, "Lancer does not start a new attack at the rest point's horizontal position")
                check(player.hp == player.max_hp, "Waiting at that position receives no new lancer hit")
        else:
            check(minf(enemy.ai_commands[0].recover, enemy.ai_commands[1].recover) > player.heal_duration + 0.15, "Mezzanine duelist offers recovery after feint and combo")
            player.global_position = Vector2(enemy.global_position.x + 65, 2640)
            player.hurt_timer = 0
            var hp_before: int = player.hp
            enemy.set_physics_process(true)
            var windup := false
            for tick in 180:
                await frames(1)
                if enemy.state == "windup":
                    windup = true
                    break
            check(windup, "Mezzanine duelist naturally starts its attack when approached")
            await frames(80)
            check(player.hp < hp_before, "Retained duelist attack actually damages the production Player")
        enemy.queue_free()
        await frames(8)
    stage.queue_free()
    await frames(6)

func room_views() -> void:
    for suffix in ["", ".bak", ".tmp"]:
        DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH + suffix))
    var world = load("res://scenes/World.tscn").instantiate()
    world.world_resume = false
    world.world_save_path = SAVE_PATH
    root.add_child(world)
    await preload("res://scripts/world_ready_validation_helper.gd").wait_for(world)
    current_scene = world
    await frames(8)
    pause_world(world)
    var player_id: int = world.player.get_instance_id()
    var camera: Camera2D = world.player.get_node("Camera2D")
    var camera_id := camera.get_instance_id()
    world._travel_world(PATH, Vector2(300, 2580))
    pause_world(world)
    await frames(4)
    check(world.config.id == "demo_ch03_saltwhite_archive", "Production World loads the archive")
    check_atrium_art(world)
    check(world.config.chapter_name == "盐白书库" and String(world.config.map_title).begins_with("盐白书库"), "HUD and map use the campaign's region name")
    check(not world.win_label.visible, "Region arrival never occupies the persistent ending banner")
    world._show_chapter_entry_message() # Inspect the actual adapter before nearby signs replace the toast.
    check(world.toast_label.text == "盐白书库", "Archive arrival uses its player-facing region name")
    check(world.player.get_instance_id() == player_id and camera.get_instance_id() == camera_id, "Arrival preserves Player and Camera instances")
    check(preload("res://scripts/world_ready_validation_helper.gd").original_camera_zones(world) == 15, "All 15 original archive rooms have authored camera ranges")
    for encounter in [["E06", Vector2(2030, 1752)], ["E12", Vector2(4795, 2640)], ["E12", Vector2(5180, 2606)]]:
        var actor: Area2D = null
        for candidate in get_nodes_in_group("enemy"):
            if LEVEL_HOST.owns(world, candidate) and candidate.spawn_id == encounter[0]:
                actor = candidate
        check(actor != null, String(encounter[0]) + " production actor exists")
        if actor == null: continue
        world.player.global_position = encounter[1]
        world.player.reset_camera_after_arrival()
        world._warm_arrival_cave()
        world._warm_arrival_terrain()
        world._warm_arrival_platforms()
        world.world_gameplay_residency.warm_enemy_arrival(world, world.player.global_position)
        pause_world(world)
        var hp_before: int = world.player.hp
        actor.set_physics_process(true)
        await frames(90)
        check(not actor.engage_announced, String(encounter[0]) + " does not engage at the actual library NPC/rest position")
        check(world.player.hp == hp_before, String(encounter[0]) + " production waiting fixture has no new damage")
        actor.set_physics_process(false)
    var zoom := camera.zoom
    var half := Vector2(root.size) / zoom * 0.5
    for room in world.config.map_rooms:
        if not room.has("camera_bounds"): continue # Upgrade workshops remain a separate task.
        var rect := Rect2(room.layout_rect[0], room.layout_rect[1], room.layout_rect[2], room.layout_rect[3])
        for point in [rect.get_center(), rect.position + Vector2(40, 70), rect.end - Vector2(40, 70)]:
            world.player.global_position = point
            world.player.reset_camera_after_arrival()
            var screen := Rect2(camera.get_screen_center_position() - half, half * 2)
            check(screen.has_point(point + Vector2(0, -40)) and screen.has_point(point + Vector2(0, 15)), String(room.id) + " body and footing visible at " + str(point))
            check(camera.limit_left < camera.limit_right and camera.limit_top < camera.limit_bottom, String(room.id) + " ordered camera limits")
    check(camera.zoom == zoom, "Room framing preserves the player's configured zoom")
    for shaft in [["atrium_shaft", Vector2(2920, 1450), Vector2(2920, 2500)], ["spine_chute", Vector2(5580, 1080), Vector2(5580, 1600)]]:
        world.player.global_position = shaft[1]
        world.player.reset_camera_after_arrival()
        var top := camera.get_screen_center_position().y
        world.player.global_position = shaft[2]
        world.player.reset_camera_after_arrival()
        check(camera.get_screen_center_position().y - top > 350, String(shaft[0]) + " follows the shaft instead of fixing its full-height center")
    for sample in [["entry", Vector2(330, 2620)], ["reading_gallery", Vector2(2150, 1752)], ["atrium", Vector2(2870, 1812)], ["sliding_chute", Vector2(5580, 1618)], ["court_rest", Vector2(5180, 2606)]]:
        world.player.global_position = sample[1]
        world.player.reset_camera_after_arrival()
        world._warm_arrival_cave()
        world._warm_arrival_terrain()
        world._warm_arrival_platforms()
        world.world_gameplay_residency.warm_enemy_arrival(world, world.player.global_position)
        pause_world(world)
        await frames(12)
        if capture:
            world.ui_shell.toast.text = ""
            await RenderingServer.frame_post_draw
            DirAccess.make_dir_recursive_absolute("res://../artifacts/salt_archive")
            root.get_texture().get_image().save_png("res://../artifacts/salt_archive/" + String(sample[0]) + ".png")
    world.player.global_position = Vector2(5930, 2704)
    world.player.reset_camera_after_arrival()
    world._set_boss_arena_locked(true)
    check(world.player.camera_focus.active_lock == "boss_arena", "Archive Boss seal overrides exploration framing")
    world._set_boss_arena_locked(false)
    check(world.player.camera_focus.active_lock == "exploration_room", "Seal release restores archive room framing")
    world._set_boss_arena_locked(true)
    world.player.respawn_at(Vector2(5180, 2606))
    check(world.player.camera_focus.active_lock == "exploration_room" and world.player.room_camera.current.id == "index_passage", "Actual respawn signal restores the index rest before rendering")
    check(camera.get_screen_center_position().distance_to(world.player.global_position) < 250, "Respawn visible center is immediately near the index rest")
    await crest_first_stair(world)
    await crest_climb(world)
    await index_shrine_access(world)
    world._travel_world("res://data/demo_ch04_broken_string_greenhouse.json", Vector2(330, 1740))
    pause_world(world)
    check(preload("res://scripts/world_ready_validation_helper.gd").original_camera_zones(world) == 16 and world.player.room_camera.current.id == "west_gate" and not world.player.camera_focus.locks.has("boss_arena"), "Leaving archive replaces its limits with greenhouse framing")
    world._travel_world(PATH, Vector2(300, 2580))
    pause_world(world)
    check(preload("res://scripts/world_ready_validation_helper.gd").original_camera_zones(world) == 15 and world.player.room_camera.current.id == "salt_gatehouse", "Returning rebuilds archive framing without stale locks")
    world.queue_free()
    await frames(6)
    for suffix in ["", ".bak", ".tmp"]:
        DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH + suffix))

## Start on the real cave lip below stair A; never start above its overhang.
func crest_first_stair(world: Node) -> void:
    pause_world(world)
    var player: CharacterBody2D = world.player
    player.global_position = Vector2(4880, 1214)
    player.velocity = Vector2.ZERO
    world._warm_arrival_cave()
    world._warm_arrival_terrain()
    world._warm_arrival_platforms()
    pause_world(world)
    world.set_physics_process(true)
    player.set_physics_process(true)
    await frames(12)
    check(player.is_on_floor() and absf(player.position.y-1216)<3, "Crest starts on the actual cave lip below stair A")
    check(not player.double_jump_unlocked and not player.wall_grip_unlocked, "Crest lip needs neither a double jump nor a wall ability")
    if await crest_jump(world, Vector2(4930,1194)):
        await crest_jump(world, Vector2(4815,1088))
    pause_world(world)

## Positioned production geometry fixture, actors paused and no extra abilities.
func crest_climb(world: Node) -> void:
    pause_world(world)
    var player: CharacterBody2D=world.player
    check(not player.double_jump_unlocked and not player.wall_grip_unlocked,"Crest fixture has no extra climbing abilities")
    player.global_position=Vector2(4852,1088)
    player.velocity=Vector2.ZERO
    world._warm_arrival_cave()
    world._warm_arrival_terrain()
    world._warm_arrival_platforms()
    pause_world(world)
    world.set_physics_process(true)
    player.set_physics_process(true)
    await frames(12)
    check(player.is_on_floor(),"Crest fixture starts on the actual second stair")
    var hp: int=player.hp
    for point in [Vector2(4973,982),Vector2(4825,880)]:
        if not await crest_jump(world,point):
            pause_world(world)
            return
        if point.y==982:await crest_capture(world,"below_crest")
    for frame in 70:
        if absf(player.position.x-4700)<12:break
        Input.action_press("move_left")
        await frames(1)
    Input.action_release("move_left")
    await frames(3)
    check(player.is_on_floor() and absf(player.position.x-4700)<20 and absf(player.position.y-880)<8,"Solid crest deck leads to the salt lamp shrine")
    check(player.hp==hp,"Normal crest ascent and shrine approach preserve health")
    await crest_capture(world,"crest_shrine")
    pause_world(world)

func crest_jump(world: Node,target: Vector2) -> bool:
    for action in ["jump","move_left","move_right"]:Input.action_release(action)
    await frames(3)
    Input.action_press("jump")
    for frame in 100:
        var player: CharacterBody2D=world.player
        var dx: float=target.x-player.position.x
        Input.action_release("move_left")
        Input.action_release("move_right")
        if absf(dx)>4:Input.action_press("move_right" if dx>0 else "move_left")
        await frames(1)
        if frame>5 and player.is_on_floor() and absf(dx)<16 and absf(player.position.y-target.y)<8:
            for action in ["jump","move_left","move_right"]:Input.action_release(action)
            check(true,"Production single jump reaches crest "+str(target))
            return true
    for action in ["jump","move_left","move_right"]:Input.action_release(action)
    check(false,"Production crest jump blocked at %s toward %s" % [world.player.position,target])
    return false


func check_atrium_art(world: Node) -> void:
    var art: Node2D = world.flat_map_art.get_node_or_null("ArchiveAtriumDepth")
    check(art != null and art.z_index < -65 and art.position == Vector2(2440, 1250)
        and art.get_child_count() == 0, "Archive recesses occupy the authored atrium depth plane only")
    var supports: Dictionary = world.world_platforms.resident
    for id in ["atrium_shelf_a", "atrium_shelf_b", "atrium_shelf_c", "atrium_shelf_d",
            "atrium_shelf_e", "atrium_f2_landing", "atrium_f3_landing", "atrium_mezz_west"]:
        world.world_platforms.hold(world, id)
        var body: StaticBody2D = supports.get(id)
        check(body != null, id + " retains its resident platform")
        if body == null: continue
        var cue: Node2D = body.get_node_or_null("ArchiveAtriumBinding")
        if id == "atrium_mezz_west":
            check(cue == null, "Unauthored atlas platforms retain their original art")
            continue
        var bounds: Rect2 = world.world_platforms.records[id].bounds
        check(cue != null and cue.get_child_count() == 0 and cue.z_index == -1
            and is_equal_approx(cue.floor_y, -bounds.size.y * 0.5)
            and is_equal_approx(cue.width, bounds.size.x), id + " cue matches its actual surface")

func crest_capture(world: Node,label: String) -> void:
    if not "--crest-capture" in OS.get_cmdline_user_args():return
    world.player.reset_camera_after_arrival()
    await RenderingServer.frame_post_draw
    DirAccess.make_dir_recursive_absolute("res://../artifacts/w02_salt_crest")
    root.get_texture().get_image().save_png("res://../artifacts/w02_salt_crest/"+label+".png")

## Positioned geometry check for the shrine step beneath the stacks exit shelf.
func index_shrine_access(world: Node) -> void:
    pause_world(world)
    var player: CharacterBody2D=world.player
    check(not player.double_jump_unlocked and not player.wall_grip_unlocked,"Index shrine fixture needs only an ordinary jump")
    player.global_position=Vector2(5040,2640)
    player.velocity=Vector2.ZERO
    world._warm_arrival_cave()
    world._warm_arrival_terrain()
    world._warm_arrival_platforms()
    pause_world(world)
    world.set_physics_process(true)
    player.set_physics_process(true)
    await frames(12)
    check(player.is_on_floor(),"Index shrine fixture stands on the actual passage floor")
    var hp: int=player.hp
    if await crest_jump(world,Vector2(5180,2606)):
        check(player.hp==hp,"Ordinary index shrine approach preserves health")
    pause_world(world)
