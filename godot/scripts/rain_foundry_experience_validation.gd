extends SceneTree
## Real production camera/actors with positioned fixtures; not a natural chapter clear.
const MOTION := preload("res://scripts/decorative_motion.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const PATH := "res://data/demo_ch02_rain_foundry_canal.json"
const SAVE_PATH := "user://rain_foundry_experience.json"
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
    await aqueduct_route()
    for action in ["attack", "move_left", "move_right", "heal"]:
        Input.action_release(action)
    await frames()
    for failure in failures: push_error(failure)
    print("RAIN_FOUNDRY_EXPERIENCE checks=%d failures=%d fixture_scope=positioned_camera_and_live_local_combat" % [checks, failures.size()])
    call_deferred("quit", 0 if failures.is_empty() else 1)

func encounters() -> void:
    var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH))
    var stage := Node2D.new()
    root.add_child(stage)
    var floor_body := StaticBody2D.new()
    var collision := CollisionShape2D.new()
    var rectangle := RectangleShape2D.new()
    rectangle.size = Vector2(2500, 20)
    collision.shape = rectangle
    floor_body.position = Vector2(1600, 3670)
    floor_body.add_child(collision)
    stage.add_child(floor_body)
    var player = load("res://scenes/Player.tscn").instantiate()
    stage.add_child(player)
    player.feel = null
    player.global_position = Vector2(1830, 3660)
    await frames(15)
    check(player.is_on_floor(), "Encounter fixture has physical floor contact")
    # Same configure contract as direct spawn and tree-out residency prefabs.
    for eid in ["E02", "E13", "E14"]:
        player.respawn_at(Vector2(1640 if eid == "E02" else 1830, 3660))
        await frames(4)
        var spawn: Dictionary = {}
        for record in data.enemy_spawns:
            if record.id == eid: spawn = record
        var enemy := Area2D.new()
        enemy.set_script(load("res://scripts/enemy_actor.gd"))
        enemy.configure(spawn, String(spawn.sprite), false, data.ai_profiles[spawn.kind])
        enemy.position = Vector2(spawn.position[0], 3620)
        stage.add_child(enemy)
        enemy.set_physics_process(false)
        check(enemy.ai_commands.size() == 2, eid + " retains both species attacks")
        check(int(enemy.ai_commands[0].damage) > 0 and int(enemy.ai_commands[1].damage) > 0, eid + " keeps damage enabled")
        if eid != "E14":
            player.global_position = Vector2(1640 if eid == "E02" else 1830, 3660)
            player.velocity = Vector2.ZERO
            var hp_before: int = player.hp
            enemy.set_physics_process(true)
            await frames(180)
            check(not enemy.engage_announced and player.hp == hp_before, eid + " does not initiate combat at the NPC's horizontal position: player=%s enemy=%s spawn=%s leash=%s engaged=%s hp=%d->%d" % [player.global_position, enemy.global_position, enemy.spawn_position, enemy.leash_radius, enemy.engage_announced, hp_before, player.hp])
            check(absf(enemy.global_position.x - enemy.spawn_position.x) <= enemy.leash_radius + 1, eid + " patrol stays in its authored territory")
        else:
            check(minf(enemy.ai_commands[0].recover, enemy.ai_commands[1].recover) > player.heal_duration + 0.15, "Trial knight offers recovery after both attacks")
            player.global_position = Vector2(enemy.global_position.x + 65, 3660)
            player.hurt_timer = 0
            var hp_before: int = player.hp
            enemy.set_physics_process(true)
            var windup := false
            for tick in 180:
                await frames(1)
                if enemy.state == "windup":
                    windup = true
                    break
            check(windup, "Trial knight naturally starts its attack when approached")
            await frames(80)
            check(player.hp < hp_before, "Retained trial attack actually damages the production Player")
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
    world._travel_world(PATH, Vector2(200, 720))
    pause_world(world)
    await frames(4)
    check(world.config.id == "demo_ch02_rain_foundry_canal", "Production World loads the foundry")
    check_service_art(world)
    check(not world.win_label.visible, "Region arrival never occupies the persistent ending banner")
    world._show_chapter_entry_message() # Inspect the actual adapter before nearby signs replace the toast.
    check(world.toast_label.text == "铸雨渠", "Foundry arrival uses its player-facing region name")
    check(world.player.get_instance_id() == player_id and camera.get_instance_id() == camera_id, "Arrival preserves Player and Camera instances")
    check(preload("res://scripts/world_ready_validation_helper.gd").original_camera_zones(world) == 38, "All 38 original foundry rooms have authored camera ranges")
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
    for shaft in [["standpipe_shaft", Vector2(1170, 1700), Vector2(1170, 3400)], ["pendulum_gantry", Vector2(6370, 2050), Vector2(6370, 3450)]]:
        world.player.global_position = shaft[1]
        world.player.reset_camera_after_arrival()
        var top := camera.get_screen_center_position().y
        world.player.global_position = shaft[2]
        world.player.reset_camera_after_arrival()
        check(camera.get_screen_center_position().y - top > 900, String(shaft[0]) + " follows the shaft instead of fixing its full-height center")
    for sample in [["entry", Vector2(350, 760)], ["rain_deck", Vector2(1620, 920)], ["pump_atrium", Vector2(2850, 3320)], ["wall_trial", Vector2(1300, 3660)], ["forge_shrine", Vector2(4920, 3760)]]:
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
            DirAccess.make_dir_recursive_absolute("res://../artifacts/rain_foundry")
            root.get_texture().get_image().save_png("res://../artifacts/rain_foundry/" + String(sample[0]) + ".png")
    world.player.global_position = Vector2(5650, 3820)
    world.player.reset_camera_after_arrival()
    world._set_boss_arena_locked(true)
    check(world.player.camera_focus.active_lock == "boss_arena", "Foundry Boss seal overrides exploration framing")
    world._set_boss_arena_locked(false)
    check(world.player.camera_focus.active_lock == "exploration_room", "Seal release restores foundry room framing")
    world._set_boss_arena_locked(true)
    world.player.respawn_at(Vector2(4920, 3760))
    check(world.player.camera_focus.active_lock == "exploration_room" and world.player.room_camera.current.id == "forge_shrine", "Actual respawn signal restores the forge shrine before rendering")
    check(camera.get_screen_center_position().distance_to(world.player.global_position) < 250, "Respawn visible center is immediately near the shrine")
    archive_descent(world)
    await spillway_crossing(world)
    await wheel_state(world)
    world._travel_world("res://data/demo_ch03_saltwhite_archive.json", Vector2(300, 2580))
    pause_world(world)
    check(preload("res://scripts/world_ready_validation_helper.gd").original_camera_zones(world) == 15 and world.player.room_camera.current.id == "salt_gatehouse" and not world.player.camera_focus.locks.has("boss_arena"), "Leaving foundry replaces its room limits with archive framing")
    world._travel_world(PATH, Vector2(200, 720))
    pause_world(world)
    check(preload("res://scripts/world_ready_validation_helper.gd").original_camera_zones(world) == 38 and world.player.room_camera.current.id == "upper_sluice", "Returning rebuilds foundry framing without stale locks")
    world.queue_free()
    await frames(6)
    for suffix in ["", ".bak", ".tmp"]:
        DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH + suffix))

func archive_descent(world: Node) -> void:
    var step := Rect2()
    var lip := Rect2()
    for platform in world.config.platforms:
        if platform.id == "dp_step":
            step = world._rect2(platform.rect)
        elif platform.id == "dap_lip":
            lip = world._rect2(platform.rect)
    check(step.position == Vector2(3681, 4688) and step.size == Vector2(90, 24), "Archive descent has its lower landing step")
    # The production body extends 84 px up from the feet. Keep 0.5 px
    # clearance from the support surface to exclude valid floor contact.
    for feet in [Vector2(3842, 4636), Vector2(3786, 4660), Vector2(3712, 4688), Vector2(3662, 4704)]:
        var body := Rect2(feet - Vector2(16.5, 83.5), Vector2(33, 83))
        var contact := false
        for row in world.config.cave_world.solid_rects:
            if body.intersects(world._rect2(row)):
                contact = true
                break
        check(not contact, "Archive descent rock clears the player near " + str(feet))
    check(step.position.y - lip.end.y > 84.0, "Player can move under the upper archive lip")
    var gate: Node = LEVEL_HOST.find(world, "gate_dash_archive")
    check(is_instance_valid(gate) and String(gate.get_meta("required_ability", "")) == "thread_dash", "The lower archive route still has its physical Dash gate")
    if is_instance_valid(gate):
        for config in world.config.locked_gates:
            if config.id == "gate_dash_archive":
                var gate_rect: Rect2 = world._rect2(config.rect)
                check(gate_rect == Rect2(3820, 4300, 42, 340) and 4704.0 - 84.0 < gate_rect.end.y, "Even the new lowest gate-side footing cannot pass below the locked gate")
                break


func wheel_state(world: Node) -> void:
    var p: Vector2 = Vector2(5050, 4569)
    world.player.global_position = p
    world._warm_arrival_cave()
    world._warm_arrival_terrain()
    world._warm_arrival_platforms()
    world.world_gameplay_residency.warm_arrival(world, p)
    await frames(3)
    var lever: Node = LEVEL_HOST.find(world, "waterwheel_shortcut_lever")
    var clutch: Node = lever.get_node_or_null("WaterwheelControl") if is_instance_valid(lever) else null
    check(is_instance_valid(clutch) and not clutch.engaged and not clutch.is_processing(), "authored wheel control has a distinct static blocked clutch before use")
    if clutch == null:
        return
    var motion_before := MOTION.enabled
    MOTION.enabled = false
    world._try_interact()
    check(world.opened_shortcuts.get("ch02_wheel_hub_shortcut", false) and clutch.engaged and clutch.travel == 1.0 and not clutch.is_processing(), "real interaction opens and settles immediately when decorative motion is off")
    var data: Dictionary = {}
    for item in world.config.get("interactives", []):
        if item.get("id", "") == "waterwheel_shortcut_lever":
            data = item
            break
    lever.free()
    world._lever(data)
    var rebuilt: Node = LEVEL_HOST.find(world, "waterwheel_shortcut_lever")
    var restored: Node = rebuilt.get_node_or_null("WaterwheelControl") if is_instance_valid(rebuilt) else null
    check(is_instance_valid(restored) and restored.engaged and restored.travel == 1.0 and not restored.is_processing(), "resident rebuild renders the existing opened shortcut with no animation")
    if is_instance_valid(restored):
        world.opened_shortcuts.erase("ch02_wheel_hub_shortcut")
        restored.set_engaged(false)
        world._open_all_shortcuts(false)
        check(world.opened_shortcuts.get("ch02_wheel_hub_shortcut", false) and restored.engaged and restored.travel == 1.0 and not restored.is_processing(),
            "silent bulk opening also settles an already resident clutch")
    MOTION.enabled = motion_before


## Positioned production-World fixture; the full earned-checkpoint circuit is
## recorded separately. This return must also work without the later air jump.
func spillway_crossing(world: Node) -> void:
    var player: CharacterBody2D = world.player
    check(not player.double_jump_unlocked and not player.wall_grip_unlocked, "Spillway fixture has no extra climbing abilities")
    player.global_position = Vector2(4628, 4110)
    player.velocity = Vector2.ZERO
    world._warm_arrival_cave()
    world._warm_arrival_terrain()
    world._warm_arrival_platforms()
    world.set_physics_process(true)
    player.set_physics_process(true)
    await frames(12)
    check(player.is_on_floor(), "Spillway fixture starts on its actual lower return step")
    var hp: int = player.hp
    if not await jump_to(world, Vector2(4680, 4018), "spillway east tread") \
        or not await walk_to(world, Vector2(4664, 4018), "open end of the east tread", 90, 6) \
        or not await jump_to(world, Vector2(4618, 3926), "spillway west tread") \
        or not await walk_to(world, Vector2(4632, 3926), "open end of the west tread", 90, 6) \
        or not await jump_to(world, Vector2(4687, 3834), "spillway crossing"):
        pause_world(world)
        return
    await spillway_capture(world, "below_bridge")
    if not await walk_to(world, Vector2(4802, 3834), "forge takeoff", 90, 6) \
        or not await jump_to(world, Vector2(4860, 3760), "forge landing") \
        or not await walk_to(world, Vector2(4666, 3834), "forge back to the spillway", 120, 6) \
        or not await jump_to(world, Vector2(4609, 3742), "spillway west exit") \
        or not await walk_to(world, Vector2(4496, 3742), "smithy takeoff", 90, 6) \
        or not await jump_to(world, Vector2(4380, 3760), "smithy bank"):
        pause_world(world)
        return
    await spillway_capture(world, "bridge_walk")
    check(player.hp == hp, "Ordinary spillway jumps and crossings avoid the traps")
    pause_world(world)

func jump_to(world: Node, target: Vector2, location: String) -> bool:
    Input.action_release("jump")
    Input.action_release("move_left")
    Input.action_release("move_right")
    await frames(3)
    Input.action_press("jump")
    for frame in 100:
        var player: CharacterBody2D = world.player
        var dx: float = target.x-player.position.x
        Input.action_release("move_left")
        Input.action_release("move_right")
        if absf(dx)>4:
            Input.action_press("move_right" if dx>0 else "move_left")
        await frames(1)
        if frame>5 and player.is_on_floor() and absf(player.position.x-target.x)<16 and absf(player.position.y-target.y)<8:
            Input.action_release("jump")
            Input.action_release("move_left")
            Input.action_release("move_right")
            check(true, "Production single jump reaches %s at %s" % [location, target])
            return true
    Input.action_release("jump")
    Input.action_release("move_left")
    Input.action_release("move_right")
    check(false, "Production single jump to %s blocked at %s toward %s" % [location, world.player.position, target])
    return false


func check_service_art(world: Node) -> void:
    var flat: Node2D = world.flat_map_art
    var depth := flat.get_node_or_null("FoundryServiceBackground") as Node2D
    var trim := flat.get_node_or_null("FoundryServiceTreads") as Node2D
    check(depth != null and trim != null, "Foundry service art is attached to the production backdrop")
    if depth == null or trim == null:
        return
    check(depth.z_index < -60 and trim.z_index < 0, "Dial is in the depth plane; foot trim is below the player")
    check(depth.get_child_count() == 0 and trim.get_child_count() == 0,
        "Depth decoration and foot trim do not add any colliders or interaction nodes")
    var authored: Array[PackedVector2Array] = []
    for terrain_id in ["terrain_pipe_tunnel_0_0", "terrain_flume_return",
            "terrain_pump_west_bank_0_0", "terrain_pump_east_bank_0_0"]:
        for terrain in world.config.terrain:
            if terrain.id == terrain_id:
                var points := PackedVector2Array()
                for point in terrain.surface:
                    points.append(Vector2(point[0], point[1]))
                authored.append(points)
                break
    check(authored.size() == 4 and trim.surfaces == authored,
        "Rim lines track the four authored support records and don't bridge the pump opening")
    var neighbour_art := Node2D.new()
    preload("res://scripts/rain_foundry_service_art.gd").attach(neighbour_art,
        {"id": "demo_ch03_saltwhite_archive"})
    check(neighbour_art.get_child_count() == 0, "Service art doesn't attach to neighboring chapters")
    neighbour_art.free()


func spillway_capture(world: Node, label: String) -> void:
    if not "--spillway-capture" in OS.get_cmdline_user_args(): return
    world.player.reset_camera_after_arrival()
    await RenderingServer.frame_post_draw
    DirAccess.make_dir_recursive_absolute("res://../artifacts/w02_spillway")
    root.get_texture().get_image().save_png("res://../artifacts/w02_spillway/" + label + ".png")


## Practice the first aqueduct loop from the real chapter arrival. The player
## keeps the starting move set until collecting the authored wall grip.
func aqueduct_route() -> void:
    var world: Node = load("res://scenes/World.tscn").instantiate()
    world.world_resume = false
    world.world_save_path = SAVE_PATH
    world.config_path = PATH
    root.add_child(world)
    current_scene = world
    await preload("res://scripts/world_ready_validation_helper.gd").wait_for(world)
    var player: CharacterBody2D = world.player
    player.debug_invulnerable = true
    await frames(12)
    check(player.is_on_floor() and absf(player.position.x - 200.0) < 5.0, "Aqueduct route begins on the normal arrival bank")
    check(not player.dash_unlocked and not player.double_jump_unlocked and not player.wall_grip_unlocked,
        "Aqueduct bank and tower lookout use the starting move set")
    check(world.locked_gate_bodies.has("gate_wall_tower"), "The tower service door is closed on initial arrival")
    await walk_aqueduct(world)
    await pump_gallery_drop(world)
    var retirement := preload("res://scripts/audio_retirement.gd")
    retirement.retire_tree(world)
    world.queue_free()
    await frames(5)
    check(await retirement.drain(self), "Aqueduct World releases its playback")
    for suffix in ["", ".bak", ".tmp"]:
        DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH + suffix))


# The upper service ladder is a physical drop route, not a jump puzzle
# after landing. On the old tread, an 84 px standing body hit the Wish
# Board floor on the west and cave rock on the east before it could drop.
func pump_gallery_drop(world: Node) -> void:
    var player: CharacterBody2D = world.player
    for direction in ["move_left", "move_right"]:
        player.respawn_at(Vector2(3375, 1804))
        world._warm_arrival_cave()
        world._warm_arrival_terrain()
        world._warm_arrival_platforms()
        await frames(20)
        check(player.is_on_floor() and player.position.y > 1800 and player.position.y < 1890,
            "The intermediate pump tread catches an actual falling player")
        Input.action_press(direction)
        var escaped := false
        for tick in 72:
            await frames(1)
            escaped = player.position.y > 1900 and (player.position.x < 3310 if direction == "move_left" else player.position.x > 3460)
            if escaped:
                break
        Input.action_release(direction)
        check(escaped, "Walking %s off the pump tread drops instead of wedging: %s" % [direction, player.position])

    player.respawn_at(Vector2(3240, 1890))
    await frames(16)
    check(player.is_on_floor(), "The lower west tread physically supports the return")
    # Take off near the lower tread edge to clear the Wish Board overhang.
    if not await walk_to(world, Vector2(3300, 1908), "lower west tread takeoff", 45, 7):
        return
    if await jump_to(world, Vector2(3375, 1866), "return from the lower west tread"):
        await jump_to(world, Vector2(3278, 1740), "return to the Wish Board landing")


func walk_aqueduct(world: Node) -> bool:
    if not await walk_to(world, Vector2(910, 871), "canal-grate takeoff", 300, 8):
        return false
    if not await jump_to(world, Vector2(1100, 880), "aqueduct deck"):
        return false
    if not await walk_to(world, Vector2(1148, 880), "east edge of the aqueduct deck", 60, 8):
        return false
    if not await jump_to(world, Vector2(1315, 836), "aqueduct overlook lip"):
        return false
    if not await walk_to(world, Vector2(1412, 853), "aqueduct lip takeoff"):
        return false
    if not await jump_to(world, Vector2(1560, 780), "tower side step"):
        return false
    if not await jump_to(world, Vector2(1750, 740), "high water tower overlook"):
        return false
    if not await walk_to(world, Vector2(1790, 740), "the dry gutter work badge", 90, 8):
        return false
    await frames(3)
    check(int(world.inventory_counts.get("worker_badge", 0)) == 1,
        "The aqueduct side tread leads to the dry gutter and its original work badge")
    var gate: StaticBody2D = world.locked_gate_bodies.get("gate_wall_tower")
    check(is_instance_valid(gate), "The tower service door is present on the overlook")
    if not is_instance_valid(gate):
        return false
    Input.action_press("move_right")
    await frames(55)
    Input.action_release("move_right")
    check(world.player.is_on_floor() and world.player.position.x < gate.position.x
        and int(world.inventory_counts.get("heart_knot", 0)) == 0,
        "The closed service door physically blocks the heart-knot approach")
    if not await walk_to(world, Vector2(1560, 780), "return to the tower side step"):
        return false
    if not await walk_to(world, Vector2(1480, 881), "walk down the aqueduct recovery ramp"):
        return false
    var camera: Camera2D = world.player.get_node("Camera2D")
    var half_view := Vector2(root.size) / camera.zoom * 0.5
    var view := Rect2(camera.get_screen_center_position() - half_view, half_view * 2)
    check(view.has_point(Vector2(1542, 920)), "The rain deck is visible from the return ramp")

    if not await walk_to(world, Vector2(1569, 920), "recovery to rain deck"):
        return false
    if not await walk_to(world, Vector2(1480, 881), "return to the recovery ramp"):
        return false
    if not await walk_to(world, Vector2(1360, 836), "return route reaches the aqueduct lip"):
        return false
    if not await walk_to(world, Vector2(1725, 920), "wall-grip shelf", 90, 24):
        return false
    check(world.player.wall_grip_unlocked, "Arrival to the rain deck picks up the actual wall-grip ability")
    check(not world.locked_gate_bodies.has("gate_wall_tower"), "The earned ability opens the tower service door")
    if not await walk_to(world, Vector2(1480, 881), "return on the aqueduct ramp"):
        return false
    if not await walk_to(world, Vector2(1380, 836), "return to the aqueduct lip"):
        return false
    if not await walk_to(world, Vector2(1412, 853), "tower side-tread approach", 90, 8):
        return false
    check(not world.world_passage.active and String(world.config.id) == "demo_ch02_rain_foundry_canal",
        "Walking past the unlocked archive entrance keeps the player on the aqueduct")
    if not await jump_to(world, Vector2(1560, 780), "open tower side step"):
        return false
    if not await walk_to(world, Vector2(1570, 780), "tower tread takeoff", 90, 8):
        return false
    if not await jump_to(world, Vector2(1750, 740), "open tower overlook"):
        return false
    if not await walk_to(world, Vector2(1800, 740), "west side of the open gate", 90, 8):
        return false
    if not await walk_to(world, Vector2(1890, 740), "cross the open tower gate", 90, 8):
        return false
    check(int(world.inventory_counts.get("heart_knot", 0)) == 1,
        "silk wall grip opens the heart-knot return ledge")
    if not await walk_to(world, Vector2(1750, 740), "return to the aqueduct overlook"):
        return false
    if not await walk_to(world, Vector2(1560, 780), "step down to the tower side tread"):
        return false
    if not await walk_to(world, Vector2(1480, 881), "drop onto the return ramp"):
        return false
    if not await walk_to(world, Vector2(1569, 920), "leave the overlook for the rain deck", 90, 8):
        return false
    if not await walk_to(world, Vector2(2988, 1240), "bell shrine", 330):
        return false
    Input.action_press("interact")
    await frames(3)
    Input.action_release("interact")
    check(world.active_save_point_id == "save_ch02_aqueduct", "Walking to the bell shrine allows a normal rest")
    if not await walk_to(world, Vector2(1838, 920), "return up the lock terraces", 330, 8):
        return false
    return true


func walk_to(world: Node, target: Vector2, location: String, budget: int = 90, margin: float = 18.0) -> bool:
    var player: CharacterBody2D = world.player
    for frame in budget:
        var dx := target.x - player.position.x
        Input.action_release("move_left")
        Input.action_release("move_right")
        if absf(dx) > minf(10.0, margin * 0.5):
            Input.action_press("move_right" if dx > 0.0 else "move_left")
        await frames(1)
        if absf(player.position.x - target.x) < margin and absf(player.position.y - target.y) < 9 and player.is_on_floor():
            Input.action_release("move_left")
            Input.action_release("move_right")
            check(true, "Walking reaches %s" % location)
            return true
    Input.action_release("move_left")
    Input.action_release("move_right")
    check(false, "Walking to %s blocked at %s toward %s" % [location, player.position, target])
    return false
