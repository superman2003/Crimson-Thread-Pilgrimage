extends SceneTree
## Local A/B probe through the production World, no teleport/input unlock.
const READY := preload("res://scripts/world_ready_validation_helper.gd")
const ACTIONS := [&"move_right", &"move_left", &"jump", &"attack", &"interact"]
const SUPPORT_JUMPS := [892.0, 1200.0, 1442.0]
var output := ""
var replay_path := ""
var reloading := false
var history: Array = []
var motions: Array = []
var rooms: Array = []

func _initialize() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--probe-out="):
            output = arg.trim_prefix("--probe-out=")
        elif arg.begins_with("--probe-replay="):
            replay_path = arg.trim_prefix("--probe-replay=")
        elif arg == "--probe-load":
            reloading = true
    call_deferred("run")

func frame() -> void:
    await physics_frame
    await process_frame

func run() -> void:
    root.size = Vector2i(1280, 720)
    var world: Node = load("res://scenes/World.tscn").instantiate()
    world.world_resume = reloading
    world.world_save_path = "user://opening_quality_probe.json"
    root.add_child(world)
    current_scene = world
    await READY.wait_for(world)
    for i in 16: await frame()
    var player = world.player
    if reloading:
        var restored: bool = String(world.active_save_point_id) == "save_first_bell" and player.hp == player.max_hp
        print("OPENING_RELOAD saved=%s health=%d point=%s success=%s" % [
            world.active_save_point_id, player.hp, player.global_position, restored])
        world.queue_free()
        for i in 4: await frame()
        quit(0 if restored else 1)
        return
    var ts: Array = []
    var replay := not replay_path.is_empty()
    if replay:
        var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(replay_path))
        if not data is Dictionary or not data.get("inputs") is Array or data.inputs.is_empty() or data.inputs.size() > 660:
            push_error("Invalid first-court replay")
            quit(1)
            return
        ts = data.inputs
    var jump_age := 0
    var jump_index := 0
    var last_attack := -100
    var rest_age := 0
    var active_mask := 0
    for i in (ts.size() if replay else 660):
        var x: float = player.global_position.x
        var y: float = player.global_position.y
        var mask := 0
        if replay:
            mask = int(ts[i])
        else:
            var acceptable := y > 3650 and y < 3800 and x >= 1710 and x < 1756
            if acceptable and player.is_on_floor():
                mask = 16 if rest_age == 0 else 0
                rest_age += 1
            else:
                mask = 1 if x < 1736 else (2 if not acceptable else 0)
                if jump_index < SUPPORT_JUMPS.size() and x >= SUPPORT_JUMPS[jump_index] and player.is_on_floor():
                    jump_index += 1
                    jump_age = 8
                if jump_age > 0:
                    mask |= 4
                    jump_age -= 1
                if i - last_attack > 22 and x > 1015 and x < 1210 and y > 3430:
                    mask |= 8
                    last_attack = i
        for bit in ACTIONS.size():
            if bool(mask & (1 << bit)) == bool(active_mask & (1 << bit)):
                continue
            if mask & (1 << bit): Input.action_press(ACTIONS[bit])
            else: Input.action_release(ACTIONS[bit])
        active_mask = mask
        history.append(mask)
        await frame()
        var room := String(world.current_room_id)
        if rooms.is_empty() or rooms.back() != room:
            rooms.append(room)
            print("OPENING_TRACE_ROOM frame=%d room=%s point=%s" % [i, room, player.global_position])
        motions.append([snappedf(player.global_position.x, 0.01), snappedf(player.global_position.y, 0.01), player.hp,
            player.energy, player.is_on_floor(), room, String(world.active_save_point_id)])
        if not replay and rest_age > 22:
            break
    for action in ACTIONS: Input.action_release(action)
    var visited := rooms.has("entry_bell") and rooms.has("moss_descent") and rooms.has("first_bell_shrine")
    var checkpoint := String(world.active_save_point_id)
    var success: bool = visited and checkpoint == "save_first_bell" and player.hp == player.max_hp
    if not output.is_empty():
        var f := FileAccess.open(output, FileAccess.WRITE)
        if f == null:
            push_error("Cannot write first-court trace")
            quit(1)
            return
        f.store_string(JSON.stringify({"success":success,"rooms":rooms,"checkpoint":checkpoint,"inputs":history,"frames":motions}))
        f.close()
    print("OPENING_ROUTE frames=%d rooms=%s saved=%s success=%s final=%s" % [
        history.size(), rooms, checkpoint, success, player.global_position])
    world.queue_free()
    for i in 4: await frame()
    quit(0 if success else 1)
