extends SceneTree
## Same-input route through production World, from one explicit start placement.
const READY := preload("res://scripts/world_ready_validation_helper.gd")
const PATH := "res://data/demo_ch04_broken_string_greenhouse.json"
const ACTIONS := [&"move_right", &"move_left", &"jump"]
const WALK := 0
const JUMP := 1
const WALK_GROUNDED := 2
const LINE_UP := 3
const STEPS := [[WALK, Vector2(1560, 2474)], [WALK, Vector2(2360, 2458)],
    [WALK, Vector2(2800, 2422)], [WALK, Vector2(3400, 2484)],
    [WALK, Vector2(3800, 2452)], [WALK, Vector2(4450, 2432)]]
var world: Node
var player: CharacterBody2D
var pressed := 0
var tracing := false
var trace: Array = []
var reached: Array = []
var out_file := ""
var replay_file := ""
var compact := false


func _initialize() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--out="): out_file = arg.trim_prefix("--out=")
        if arg.begins_with("--replay="): replay_file = arg.trim_prefix("--replay=")
        if arg == "--compact": compact = true
    call_deferred("run")


func run() -> void:
    root.size = Vector2i(960, 720) if compact else Vector2i(1280, 720)
    world = load("res://scenes/World.tscn").instantiate()
    world.config_path = PATH
    world.world_resume = false
    world.world_save_path = "user://greenhouse_south_root_probe.json"
    root.add_child(world)
    current_scene = world
    await READY.wait_for(world)
    player = world.player
    # The existing six-region route isolates traversal from live enemy damage.
    player.debug_invulnerable = true
    var ok := await place(Vector2(990, 2420))
    ok = ok and not player.dash_unlocked and not player.double_jump_unlocked and not player.wall_grip_unlocked
    print("GREENHOUSE_START frame=%d" % Engine.get_process_frames())
    tracing = true
    if replay_file.is_empty():
        for step in STEPS:
            if not await reach(step[0], step[1]):
                push_error("Greenhouse sample reached %s rather than %s" % [player.position, step[1]])
                ok = false
                break
            reached.append(trace.size() - 1)
    else:
        var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(replay_file))
        if not data is Dictionary or not data.get("frames") is Array:
            push_error("Invalid Greenhouse replay")
            quit(1)
            return
        for i in data.frames.size():
            var row: Variant = data.frames[i]
            if not row is Array or row.size() != 10 or not row[0] is float or row[0] != int(row[0]) or int(row[0]) < 0 or int(row[0]) >= (1 << ACTIONS.size()):
                push_error("Invalid replay row %d" % i)
                ok = false
                break
            await tick(int(row[0]))
            # Fields 0–8 are input and gameplay state. Field 9 is viewport
            # visibility, checked at the landings for each viewport separately.
            if not same_gameplay_frame(trace[i], row):
                push_error("Replay diverged at frame %d: expected %s; got %s" % [i, row, trace[i]])
                ok = false
                break
        var baseline_landings: Variant = data.get("landings")
        if ok and baseline_landings is Array:
            for sample in baseline_landings:
                if not sample is float or sample != int(sample) or int(sample) < 0 or int(sample) >= trace.size():
                    push_error("Invalid replay landing index")
                    ok = false
                    break
                reached.append(int(sample))
    tracing = false
    var unclipped := 0
    for i in reached:
        if trace[i][9]:
            unclipped += 1
    ok = ok and landed(Vector2(4450, 2432)) and reached.size() == STEPS.size() and unclipped == reached.size()
    print("GREENHOUSE_END frame=%d inputs=%d camera_landings=%d viewport=%s room=%s HP=%d valid=%s" % [
        Engine.get_process_frames(), trace.size(), unclipped, root.size, world.current_room_id, player.hp, ok])
    if not out_file.is_empty():
        var file := FileAccess.open(out_file, FileAccess.WRITE)
        if file == null: ok = false
        else: file.store_string(JSON.stringify({"frames": trace, "landings": reached}))
    release_input()
    world.queue_free()
    await frames(4)
    quit(0 if ok else 1)


func tick(mask: int) -> void:
    for i in ACTIONS.size():
        var bit := 1 << i
        if (pressed & bit) == (mask & bit): continue
        if mask & bit: Input.action_press(ACTIONS[i])
        else: Input.action_release(ACTIONS[i])
    pressed = mask
    await physics_frame
    await process_frame
    if tracing:
        var screen := root.get_visible_rect()
        var transform := player.get_global_transform_with_canvas()
        trace.append([mask, coords(player.position), coords(player.velocity), player.is_on_floor(),
            player.is_on_ceiling(), player.hp, player.energy, world.current_room_id, world.active_save_point_id,
            screen.has_point(transform * Vector2(0, -60)) and screen.has_point(transform * Vector2(0, 5))])


func same_gameplay_frame(actual: Array, expected: Array) -> bool:
    # Sloped support resolution jitters by hundredths of a game pixel across
    # launches. Allow 0.05 px in coordinates only, never in gameplay state.
    var position: Variant = expected[1]
    if not position is Array or position.size() != 2 or not position[0] is float or not position[1] is float:
        return false
    if Vector2(actual[1][0], actual[1][1]).distance_to(Vector2(position[0], position[1])) > 0.05:
        return false
    return int(actual[0]) == int(expected[0]) and JSON.parse_string(JSON.stringify(actual.slice(2, 9))) == expected.slice(2, 9)


func coords(point: Vector2) -> Array:
    return [snappedf(point.x, 0.001), snappedf(point.y, 0.001)]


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


func reach(kind: int, landing: Vector2, require_headroom: bool = false) -> bool:
    release_input()
    await frames(3)
    var budget := 90 + ceili(absf(landing.x - player.position.x) / 3.0)
    var airborne := 0
    for tick in budget:
        var dx := landing.x - player.position.x
        var direction := signf(dx) if absf(dx) > 8.0 else 0.0
        await tick((1 if direction > 0.0 else (2 if direction < 0 else 0)) | (4 if kind == JUMP else 0))
        if require_headroom and player.is_on_ceiling():
            print("ROUTE_CEILING_CONTACT at=%s target=%s" % [player.position, landing])
            break
        if kind == WALK_GROUNDED or kind == LINE_UP:
            if world.world_passage.active:
                break
            airborne = 0 if can_snap_to_route_floor() else airborne + 1
            if airborne > 3:
                print("ROUTE_LOST_FLOOR at=%s target=%s" % [player.position, landing])
                break
        var x_margin := 9.0 if kind == LINE_UP else 19.0
        if (kind != JUMP or tick >= 8) and landed(landing, x_margin):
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


func release_input() -> void:
    for action in ACTIONS:
        Input.action_release(action)
    pressed = 0


func frames(count: int) -> void:
    for i in count:
        await tick(pressed)
