extends SceneTree
## Production World with two explicit spawn fixtures; every intervening action
## is real Input. A baseline route can be replayed as exact per-frame masks.
const READY := preload("res://scripts/world_ready_validation_helper.gd")
const PATH := "res://data/demo_ch02_rain_foundry_canal.json"
const ACTIONS := [&"move_right", &"move_left", &"jump", &"attack"]
const WALK := 0
const WALK_GROUNDED := 1
const STEPS := [[WALK_GROUNDED, Vector2(3440, 1320)], [WALK_GROUNDED, Vector2(3725, 1378)],
            [WALK, Vector2(3845, 1490)], [WALK_GROUNDED, Vector2(3490, 1700)]]
var world: Node
var player: CharacterBody2D
var knight: Node2D
var trace: Array = []
var encounter: Array = []
var rooms: Array = []
var trace_file := ""
var replay_file := ""
var active := 0
var sampling := false

func _initialize() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--out="): trace_file = arg.trim_prefix("--out=")
        if arg.begins_with("--replay="): replay_file = arg.trim_prefix("--replay=")
    call_deferred("run")


func run() -> void:
    root.size = Vector2i(1280, 720)
    world = load("res://scenes/World.tscn").instantiate()
    world.config_path = PATH
    world.world_resume = false
    world.world_save_path = "user://foundry_presentation_probe.json"
    root.add_child(world)
    current_scene = world
    await READY.wait_for(world)
    player = world.player
    var pump_landing := Vector2.INF
    for platform in world.config.get("platforms", []):
        if platform.get("id") == "pt01":
            var rect: Array = platform.get("rect", [])
            if rect.size() == 4:
                pump_landing = Vector2(3375, float(rect[1]))
            break
    if not pump_landing.is_finite():
        push_error("Foundry probe needs the authored pt01 landing")
        quit(1)
        return
    var steps := STEPS.duplicate()
    steps.append([WALK, pump_landing])
    var valid := await place(Vector2(2986, 1240))
    valid = valid and not player.dash_unlocked and not player.double_jump_unlocked and not player.wall_grip_unlocked
    var input: Dictionary = {}
    if not replay_file.is_empty():
        var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(replay_file))
        if parsed is Dictionary and parsed.get("route") is Array and parsed.get("encounter") is Array:
            input = parsed
        else:
            push_error("Invalid Foundry replay")
            quit(1)
            return
    print("FOUNDRY_ROUTE_START frame=%d" % Engine.get_process_frames())
    sampling = true
    if replay_file.is_empty():
        for step in steps:
            if not await reach(step[0], step[1], true):
                push_error("Foundry route failed at %s toward %s" % [player.position, step[1]])
                valid = false
                break
    else:
        for row in input.route:
            await tick(int(row[0]))
        valid = valid and landed(pump_landing)
    sampling = false
    release_input()
    valid = valid and rooms.has("flume_crawl") and rooms.has("pump_atrium")
    print("FOUNDRY_ROUTE_END frame=%d states=%d rooms=%s" % [Engine.get_process_frames(), trace.size(), rooms])

    # Deliberately separate from the upper pump route. Do not spawn a test actor
    # or invoke enemy attack methods. Let live production E06 react to Input.
    var fight_ok := await place(Vector2(4095, 3760))
    for actor in get_nodes_in_group("enemy"):
        if actor.get("spawn_id") == "E06":
            knight = actor
    fight_ok = fight_ok and is_instance_valid(knight)
    print("FOUNDRY_KNIGHT_START frame=%d actor=%s position=%s" % [Engine.get_process_frames(), knight, player.position])
    var states: Dictionary = {}
    var move_values: Dictionary = {}
    if fight_ok:
        var sequence: Array = input.get("encounter", [])
        for i in (sequence.size() if not replay_file.is_empty() else 306):
            var mask := int(sequence[i][0]) if not replay_file.is_empty() else encounter_input(i)
            await tick(mask)
            var state := String(knight.state)
            states[state] = true
            var move := String(knight.active_attack.get("type", ""))
            # A cancelled windup does not prove that the attack fired.
            if state == "active" and not move.is_empty(): move_values[move] = true
            encounter.append([mask, snapshot(), state, move, coords(knight.global_position)])
    release_input()
    fight_ok = fight_ok and states.has("windup") and states.has("active") and states.has("recover") \
        and move_values.has("lunge") and move_values.has("projectile")
    print("FOUNDRY_CHECKS route=%s live_combat=%s" % [valid, fight_ok])
    valid = valid and fight_ok
    print("FOUNDRY_KNIGHT_END frame=%d states=%s moves=%s HP=%d" % [Engine.get_process_frames(), states.keys(), move_values.keys(), player.hp])
    var data := {"route": trace, "rooms": rooms, "encounter": encounter}
    if not trace_file.is_empty():
        var file := FileAccess.open(trace_file, FileAccess.WRITE)
        if file == null:
            valid = false
        else:
            file.store_string(JSON.stringify(data))
    print("FOUNDRY_QUALITY valid=%s" % valid)
    world.queue_free()
    await frames(4)
    quit(0 if valid else 1)


func encounter_input(frame: int) -> int:
    # Commit the charge at close range, cross the knight on the same floor,
    # then hold beyond the return blade's minimum range. Step back before
    # impact so knockback doesn't carry the player off the eastern ledge.
    if frame < 12 or (frame >= 32 and frame < 98): return 1
    if frame >= 143 and frame < 155: return 2
    return 0


func coords(point: Vector2) -> Array:
    return [snappedf(point.x, 0.001), snappedf(point.y, 0.001)]


func snapshot() -> Array:
    return [coords(player.position), coords(player.velocity), player.is_on_floor(),
        player.is_on_ceiling(), player.hp, player.energy, world.current_room_id, world.active_save_point_id]


func tick(mask: int) -> void:
    for i in ACTIONS.size():
        var bit := 1 << i
        if bool(mask & bit) == bool(active & bit): continue
        if mask & bit: Input.action_press(ACTIONS[i])
        else: Input.action_release(ACTIONS[i])
    active = mask
    await physics_frame
    await process_frame
    if sampling:
        trace.append([mask, snapshot()])
        var room := String(world.current_room_id)
        if rooms.is_empty() or rooms.back() != room: rooms.append(room)


func release_input() -> void:
    for action in ACTIONS:
        Input.action_release(action)
    active = 0


func frames(count: int) -> void:
    for i in count: await tick(active)


func place(landing: Vector2) -> bool:
    release_input()
    player.global_position = landing - Vector2(0, 8)
    player.velocity = Vector2.ZERO
    world._warm_arrival_cave()
    world._warm_arrival_terrain()
    world._warm_arrival_platforms()
    player.reset_camera_after_arrival()
    await frames(10)
    return landed(landing)


func reach(kind: int, landing: Vector2, require_headroom: bool) -> bool:
    release_input()
    await frames(3)
    var budget := 90 + ceili(absf(landing.x - player.position.x) / 3.0)
    var airborne := 0
    for tick in budget:
        var dx := landing.x - player.position.x
        var direction := signf(dx) if absf(dx) > 8.0 else 0.0
        var mask := 1 if direction > 0 else (2 if direction < 0 else 0)
        await tick(mask)
        if require_headroom and player.is_on_ceiling():
            print("ROUTE_CEILING_CONTACT at=%s target=%s" % [player.position, landing])
            break
        if kind == WALK_GROUNDED:
            if world.world_passage.active:
                break
            airborne = 0 if can_snap_to_route_floor() else airborne + 1
            if airborne > 3:
                print("ROUTE_LOST_FLOOR at=%s target=%s" % [player.position, landing])
                break
        if landed(landing):
            release_input()
            return true
    release_input()
    return false


func can_snap_to_route_floor() -> bool:
    if player.is_on_floor():
        return true
    # At a slope-to-flat join, Godot can clear the floor flag before the next snap.
    var contact := KinematicCollision2D.new()
    var snap := -player.up_direction * player.floor_snap_length
    return player.test_move(player.global_transform, snap, contact) \
        and contact.get_normal().dot(player.up_direction) >= cos(player.floor_max_angle)


func landed(point: Vector2, x_margin: float = 19.0) -> bool:
    return player.is_on_floor() and absf(player.position.x - point.x) < x_margin and absf(player.position.y - point.y) < 9.0


