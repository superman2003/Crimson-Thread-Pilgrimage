extends SceneTree
const RETIRE := preload("res://scripts/audio_retirement.gd")
const AUDIO := preload("res://scripts/audio_director.gd")
const PROBE := preload("res://scripts/trap_free_validation_helper.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const POGO_BELL := preload("res://scripts/pogo_bell.gd")
const CHAPTERS := ["moss_bell_court","rain_foundry_canal","saltwhite_archive","broken_string_greenhouse","obsidian_pilgrim_road","silent_crown_core"]
var checks := 0
var failures := 0

func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
    checks+=1
    if not ok: failures+=1;push_error("TRAP_FREE_WORLD "+label)
func frames(n: int) -> void:
    for i in n:
        await physics_frame
        await process_frame
func visible_player(scene: Node2D) -> bool:
    return scene.player.is_visible_in_tree() and root.get_visible_rect().has_point(scene.player.get_global_transform_with_canvas().origin)
func retired_nodes(node: Node) -> int:
    var total := int(node.has_meta("hazard_authored_size") or String(node.name).begins_with("HazardMotif"))
    for child in node.get_children(): total+=retired_nodes(child)
    return total
func has_collision_descendant(node: Node) -> bool:
    if node is CollisionObject2D or node is CollisionShape2D or node is CollisionPolygon2D:
        return true
    for child in node.get_children():
        if has_collision_descendant(child):
            return true
    return false
func probe_pogo_bells(scene: Node2D, label_prefix: String) -> void:
    var authored: Array = scene.config.get("pogo_bells", [])
    check(not authored.is_empty(), label_prefix + " authors harmless pogo_bells")
    var container := LEVEL_HOST.find(scene, "PogoBells")
    check(container != null, label_prefix + " mounts PogoBells container")
    var owned_bells: Array[Node2D] = []
    for node in get_nodes_in_group(POGO_BELL.GROUP):
        if node is Node2D and is_instance_valid(node) and LEVEL_HOST.of(node) == scene:
            owned_bells.append(node as Node2D)
    check(owned_bells.size() == authored.size(), label_prefix + " instantiates every authored pogo_bell")
    for bell in owned_bells:
        check(not bell.is_in_group("hazard") and not bell.is_in_group("pogo_surface"),
            label_prefix + " " + String(bell.name) + " stays out of hazard and pogo_surface groups")
        check(not has_collision_descendant(bell),
            label_prefix + " " + String(bell.name) + " has zero trap or solid colliders")
    if not bool(scene.get("world_mode")):
        var probe_body := scene.player as CharacterBody2D
        for candidate in owned_bells:
            var blocked_upward: bool = probe_body.test_move(Transform2D(0.0, candidate.global_position), Vector2.UP * 60.0)
            check(not blocked_upward,
                label_prefix + " " + String(candidate.name) + " has unobstructed upward pogo headroom")
    if owned_bells.is_empty():
        return
    # Pause and hide enemies so nearby patrol hurtboxes cannot intercept the isolated pogo_bell strike probe.
    var hidden_enemies: Array[CanvasItem] = []
    for enemy in get_nodes_in_group("enemy"):
        enemy.set_physics_process(false)
        if enemy is Area2D:
            (enemy as Area2D).monitoring = false
        if enemy is CanvasItem and (enemy as CanvasItem).visible:
            (enemy as CanvasItem).visible = false
            hidden_enemies.append(enemy as CanvasItem)
    var player: CharacterBody2D = scene.player
    var bell: Node2D = owned_bells[0]
    player.arrival_guard_timer = 0.0
    player.hurt_timer = 0.0
    player.enemy_contact_guard_timer = 0.0
    player.hp = player.max_hp
    player.energy = 0
    player.practice_energy = 0
    player.global_position = bell.global_position + Vector2(0.0, 20.0)
    player.velocity = Vector2.ZERO
    await frames(4)
    check(player.hp == player.max_hp, label_prefix + " overlapping pogo_bell deals zero contact damage")
    player.global_position = bell.global_position + Vector2(0.0, -28.0)
    player.velocity = Vector2(0.0, 120.0)
    player.attack_timer = 0.0
    player.attack_cancel_lock = 0.0
    player.air_jump_available = false
    Input.action_press("aim_down")
    player._start_attack(&"attack_1", false, Vector2.DOWN)
    var bounced := false
    for tick in 8:
        await frames(1)
        if player.attack_pogo_paid and player.velocity.y < -300.0:
            bounced = true
            break
    Input.action_release("aim_down")
    var min_bounce_y := player.global_position.y
    for tick in 10:
        await frames(1)
        min_bounce_y = minf(min_bounce_y, player.global_position.y)
    check(bounced and player.air_jump_available and min_bounce_y < bell.global_position.y - 60.0,
        label_prefix + " downslash on pogo_bell bounces upward cleanly and refreshes air jump")
    check(player.hp == player.max_hp and player.energy == 0 and player.practice_energy == 0,
        label_prefix + " pogo_bell bounce deals zero damage and awards zero farmable thread energy")
    check(int(bell.get("strike_count")) >= 1, label_prefix + " pogo_bell records strike for visual pendulum response")
    for enemy in hidden_enemies:
        if is_instance_valid(enemy):
            enemy.visible = true
    await frames(3)
func run() -> void:
    AudioServer.set_bus_mute(0,true)
    var output:=ProjectSettings.globalize_path("res://../artifacts/trap_free_world_v1/native")
    DirAccess.make_dir_recursive_absolute(output)
    for index in CHAPTERS.size():
        var path: String="res://data/demo_ch%02d_%s.json"%[index+1,CHAPTERS[index]]
        var scene=load("res://scenes/Main.tscn").instantiate()
        scene.config_path=path;root.add_child(scene)
        await preload("res://scripts/world_ready_validation_helper.gd").wait_for(scene)
        await frames(30)
        check(scene.config.get("hazards",[]).is_empty(),path+" contains no level traps")
        check(scene.config.get("traps",[]).is_empty(),path+" contains no legacy traps array")
        check(scene.hazard_total==0,path+" reports zero trap instances")
        check(retired_nodes(scene)==0,path+" has no trap art, collision owners or invisible triggers")
        check(get_nodes_in_group("pogo_surface").is_empty(),path+" has no environmental pogo surfaces")
        for result in PROBE.probe(scene,scene.player): check(bool(result[0]),path+" "+String(result[1]))
        if DisplayServer.get_name()!="headless":
            check(visible_player(scene),path+" camera has settled on the visible Player before capture")
            await RenderingServer.frame_post_draw
            check(root.get_texture().get_image().save_jpg(output.path_join("ch%02d-clear.jpg"%[index+1]),.88)==OK,"save actual chapter capture")
        await probe_pogo_bells(scene, path)
        RETIRE.retire_tree(scene);scene.queue_free();await frames(4)
        AUDIO._stream_cache.clear();AUDIO._npc_voice_cache.clear()
        check(await RETIRE.drain(self),path+" audio ownership retires")
    var world=load("res://scenes/World.tscn").instantiate()
    root.add_child(world)
    await preload("res://scripts/world_ready_validation_helper.gd").wait_for(world)
    await frames(30)
    check(world.initial_region_ready and world.world_mode,"actual World entry finishes loading")
    check(world.hazard_total==0 and retired_nodes(world)==0,"actual World entry has no trap graphics or triggers")
    check(get_nodes_in_group("pogo_surface").is_empty(),"actual World entry has no environmental pogo surfaces")
    for result in PROBE.probe(world,world.player):check(bool(result[0]),"actual World "+String(result[1]))
    if DisplayServer.get_name()!="headless":
        check(visible_player(world),"actual World camera has settled on the visible Player before capture")
        await RenderingServer.frame_post_draw
        check(root.get_texture().get_image().save_jpg(output.path_join("world-clear.jpg"),.88)==OK,"save actual World entry capture")
    await probe_pogo_bells(world, "actual World")
    RETIRE.retire_tree(world);world.queue_free();await frames(4)
    AUDIO._stream_cache.clear();AUDIO._npc_voice_cache.clear()
    check(await RETIRE.drain(self),"actual World audio ownership retires")
    print("TRAP_FREE_WORLD checks=%d failures=%d chapters=6"%[checks,failures])
    quit(0 if failures==0 else 1)
