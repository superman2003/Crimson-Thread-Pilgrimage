extends SceneTree
## Real input and ordinary damage at the production Crown lamp and door guard.
const READY := preload("res://scripts/world_ready_validation_helper.gd")
const PATH := "res://data/demo_ch06_silent_crown_core.json"
const ACTIONS := [&"move_right", &"interact"]
var world: Node
var player: CharacterBody2D
var guard: Node2D
var pressed := 0
var replay_file := ""
var out_file := ""
var frames: Array = []
var states: Dictionary = {}


func _initialize() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--out="): out_file = arg.trim_prefix("--out=")
        if arg.begins_with("--replay="): replay_file = arg.trim_prefix("--replay=")
    call_deferred("run")


func run() -> void:
    root.size = Vector2i(1280, 720)
    world = load("res://scenes/World.tscn").instantiate()
    world.config_path = PATH
    world.world_resume = false
    world.world_save_path = "user://crown_runback_quality_probe.json"
    root.add_child(world)
    current_scene = world
    await READY.wait_for(world)
    player = world.player
    if player == null:
        quit(1)
        return
    player.global_position = Vector2(2690, 3076)
    player.velocity = Vector2.ZERO
    world._warm_arrival_cave()
    world._warm_arrival_terrain()
    world._warm_arrival_platforms()
    world.world_gameplay_residency.warm_enemy_arrival(world, player.global_position)
    player.reset_camera_after_arrival()
    for n in get_nodes_in_group("enemy"):
        if n.get("spawn_id") == "E14":
            guard = n
    for i in 18: await tick(0)
    var ready: bool = is_instance_valid(guard) and player.is_on_floor() and not player.debug_invulnerable
    if not ready:
        push_error("Failed to locate physical Crown lamp or live E14")
        quit(1)
        return
    frames.clear()
    var initial_hp: int = player.hp
    var trace: Array = []
    if not replay_file.is_empty():
        var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(replay_file))
        if data is Dictionary and data.get("frames") is Array:
            trace = data.frames
        else:
            quit(1)
            return
    print("CROWN_START frame=%d" % Engine.get_process_frames())
    for i in (trace.size() if not trace.is_empty() else 246):
        var mask := int(trace[i][0]) if not trace.is_empty() else (2 if i == 8 else (1 if i >= 29 and i < 97 else 0))
        await tick(mask)
    var checkpoint := String(world.active_save_point_id) == "save_late_runback"
    var hurt: bool = player.hp < initial_hp
    var ok := checkpoint and hurt and states.has("windup") and states.has("active") and states.has("recover")
    print("CROWN_END frame=%d inputs=%d saved=%s hp=%d states=%s valid=%s" %
        [Engine.get_process_frames(), frames.size(), world.active_save_point_id, player.hp, states.keys(), ok])
    if not out_file.is_empty():
        var file := FileAccess.open(out_file, FileAccess.WRITE)
        if file == null: ok = false
        else: file.store_string(JSON.stringify({"frames": frames}))
    await tick(0)
    world.queue_free()
    for i in 4:
        await physics_frame
        await process_frame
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
    var state := String(guard.state) if is_instance_valid(guard) else ""
    if not state.is_empty(): states[state] = true
    frames.append([mask, coords(player.position), coords(player.velocity), player.is_on_floor(),
        player.hp, player.energy, world.current_room_id, world.active_save_point_id, state])


func coords(point: Vector2) -> Array:
    return [snappedf(point.x, 0.001), snappedf(point.y, 0.001)]
