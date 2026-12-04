extends SceneTree
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const POLICY := preload("res://scripts/sparring_policy.gd")
var checks:=0
var failures: Array[String]=[]
func _initialize() -> void:call_deferred("run")
func check(ok: bool,label: String) -> void:
    checks+=1
    if not ok:failures.append(label)
func run() -> void:
    var bouts:=POLICY.bouts()
    check(bouts.size()==12,"six regional wave bouts and six boss rematches")
    for bout in bouts:
        var source:=POLICY.sources(bout)
        for wave in bout.waves:
            check(wave.size() in [1,2],"bounded wave actor budget")
            for id in wave:check(source.actors.has(id),"every opponent resolves to actual production data")
    var main: Node=load("res://scenes/World.tscn").instantiate();main.world_resume=false;main.world_save_path="user://sparring_hall_world.json";root.add_child(main)
    await preload("res://scripts/world_ready_validation_helper.gd").wait_for(main)
    main.set_process(false);main.player.set_physics_process(false)
    check(POLICY.available(main).is_empty(),"unmet enemies and bosses are hidden")
    var bout: Dictionary=bouts[0];var source:=POLICY.sources(bout)
    for wave in bout.waves:
        for id in wave:main.story_flags["journal_enemy_"+String(source.actors[id].kind)]=true
    for child in LEVEL_HOST.children(main):
        if child is Area2D and child.get_meta("kind","")=="save_point":main.player.global_position=child.global_position;break
    await physics_frame;await physics_frame;await process_frame
    main._toggle_build();await process_frame
    var desk: Node=main.ui_shell.get_node("SparringDesk")
    main.ui_shell.build_panel.get_node("SparringButton").pressed.emit();await process_frame
    check(desk.window.visible and desk.rows.size()==1,"real selector exposes only a known regional bout")
    desk.ask();check(not desk.pending.is_empty() and desk.confirm.visible,"native confirmation prepares an explicit bout")
    var counts: Dictionary=main.inventory_counts.duplicate(true);var flags: Dictionary=main.story_flags.duplicate(true);var build: Dictionary=main.build_system.serialize();var disk:=FileAccess.get_file_as_bytes(main.world_save_path)
    var hp: int=main.player.hp;var energy: int=main.player.energy;var live: CharacterBody2D=main.player
    desk.start();await process_frame
    var arena: Node=desk.arena
    check(is_instance_valid(arena) and arena.wave==1 and arena.alive.size()==1,"actual arena starts a live configured enemy")
    check(main.process_mode==Node.PROCESS_MODE_DISABLED and not main.visible and not live.is_in_group("player"),"journey is suspended and its actor excluded from practice combat")
    check(arena.player!=live and arena.player.build_system!=main.build_system,"practice fighter and build share no mutable journey model")
    check(arena.alive[0].get_script()==preload("res://scripts/enemy_actor.gd") and arena.alive[0].ai_commands.size()>0,"opponent uses real production AI and move data")
    var first: Area2D=arena.alive[0]
    arena.player.debug_invulnerable=true;arena.player.global_position=arena.ORIGIN+Vector2(50,0)
    var attack_seen:=false
    for tick in range(150):
        await physics_frame
        if first.state in ["windup","active"]:attack_seen=true
    check(attack_seen,"production AI actually begins attacks against the cloned fighter")
    await process_frame;await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png("/tmp/f03-arena.png")
    first.take_hit(999,1);await process_frame;await process_frame
    check(arena.wave==2 and arena.alive.size()==2,"real death signal advances from single to double enemy wave")
    for actor in arena.alive.duplicate():actor.take_hit(999,1)
    await process_frame;await process_frame
    check(arena.finished and arena.record.complete,"last real death finishes the bout")
    check(FileAccess.get_file_as_bytes(main.world_save_path)==disk and main.story_flags==flags,"active practice writes no checkpoint or objective")
    arena.close();await process_frame
    check(main.process_mode!=Node.PROCESS_MODE_DISABLED and main.visible and live.is_in_group("player"),"return restores processing visibility and player membership")
    check(main.inventory_counts==counts and main.story_flags==flags and main.build_system.serialize()==build and live.hp==hp and live.energy==energy,"success unchanged counts=%s flags=%s build=%s hp=%d/%d energy=%d/%d" % [main.inventory_counts==counts,main.story_flags==flags,main.build_system.serialize()==build,live.hp,hp,live.energy,energy])
    check(FileAccess.get_file_as_bytes(main.world_save_path)==disk,"practice disk exact before=%d after=%d" % [disk.size(),FileAccess.get_file_as_bytes(main.world_save_path).size()])
    check(desk.history[0].complete,"separate bounded review history records the result")
    main._toggle_build();await process_frame;desk.open();desk.ask();desk.start();await process_frame
    arena=desk.arena;arena.player.hp=0;arena._process(0.1)
    check(arena.finished and not arena.record.complete,"defeat ends practice without a real-world death")
    arena.close();await process_frame
    check(live.hp==hp and main.story_flags==flags and main.inventory_counts==counts,"failed practice preserves original resources and objectives")
    await _check_sparring_grounding(main,bouts)
    check(live.hp==hp and main.story_flags==flags and main.inventory_counts==counts and FileAccess.get_file_as_bytes(main.world_save_path)==disk,"grounding practice checks preserve journey state and save")
    main._close_overlays();var audio:=preload("res://scripts/audio_retirement.gd");audio.retire_tree(main);main.free();await process_frame
    check(await audio.drain(self),"all arena and journey audio retires")
    for failure in failures:push_error(failure)
    print("SPARRING_HALL checks=%d failures=%d" % [checks,failures.size()]);quit(0 if failures.is_empty() else 1)

func _bout_by_id(bouts: Array, id: String) -> Dictionary:
    for item: Dictionary in bouts:
        if String(item.get("id",""))==id:return item
    return {}

func _move_by_id(actor: Area2D, id: String) -> Dictionary:
    for item: Dictionary in actor.ai_commands:
        if String(item.get("id",""))==id:return item
    return {}

func _check_sparring_grounding(main: Node, bouts: Array) -> void:
    var arena_script := preload("res://scripts/sparring_arena.gd")
    var feel := root.get_node_or_null("FeelKit")

    # 1. boss_06: lightweight chapter_terrain + boss_key_gate reaches and wounds a standing player.
    var boss06 := _bout_by_id(bouts,"boss_06")
    check(not boss06.is_empty(),"sparring catalog exposes boss_06")
    if not boss06.is_empty():
        var arena: Node2D = arena_script.new()
        root.add_child(arena)
        arena.begin(main,boss06,func(_r): pass)
        await process_frame
        check(arena.chapter_terrain!=null and is_equal_approx(arena.chapter_terrain.floor_height(arena.ORIGIN.x,arena.ORIGIN.y-240.0,210.0),arena.ORIGIN.y),
            "sparring arena mounts chapter_terrain returning ORIGIN.y")
        var boss: Area2D = arena.alive[0]
        var gate_move := _move_by_id(boss,"boss_key_gate")
        check(not gate_move.is_empty(),"boss_06 exposes boss_key_gate")
        if not gate_move.is_empty():
            boss.ai_commands = []
            boss.battle_phase = 2
            boss.contact_timer = 999.0
            arena.player.debug_invulnerable = false
            arena.player.global_position = arena.ORIGIN + Vector2(-120.0,0.0)
            arena.player.velocity = Vector2.ZERO
            for _settle in 6:
                boss.contact_timer = 999.0
                await physics_frame
            check(arena.player.is_on_floor() and absf(arena.player.global_position.y - arena.ORIGIN.y) <= 2.0,
                "boss_06 practice player stands cleanly on arena floor")
            var hp_before: int = arena.player.hp
            boss._begin_attack(gate_move)
            var beams: Array = boss.owned_attack_effects.filter(func(e): return is_instance_valid(e) and e.effect_kind == "beam")
            check(beams.size()==2,"boss_06 boss_key_gate spawns two corridor beams")
            if beams.size()==2:
                var target_beam: Node2D = beams[0]
                for candidate: Node2D in beams:
                    if absf(candidate.global_position.x - arena.ORIGIN.x) < absf(target_beam.global_position.x - arena.ORIGIN.x):
                        target_beam = candidate
                var end_y: float = target_beam.global_position.y + target_beam.beam_max_length
                check(absf(end_y - (arena.ORIGIN.y - 5.0)) <= 1.0,
                    "boss_06 boss_key_gate reaches the sparring arena floor")
                arena.player.global_position = Vector2(target_beam.global_position.x, arena.ORIGIN.y)
                arena.player.velocity = Vector2.ZERO
                for _tick in 150:
                    boss.contact_timer = 999.0
                    if feel != null and feel.has_method("cancel_hitstop"):
                        feel.cancel_hitstop()
                    await physics_frame
                    if arena.player.hp < hp_before:
                        break
                check(arena.player.hp < hp_before,
                    "boss_06 boss_key_gate wounds a standing player in the sparring arena")
        arena.close()
        await process_frame

    # 2. boss_04 airborne player: boss_bishop_roots and boss_bishop_cage remain grounded on ORIGIN.y - 5.
    var boss04 := _bout_by_id(bouts,"boss_04")
    if not boss04.is_empty():
        var arena: Node2D = arena_script.new()
        root.add_child(arena)
        arena.begin(main,boss04,func(_r): pass)
        await process_frame
        var boss: Area2D = arena.alive[0]
        boss.set_physics_process(false)
        arena.player.set_physics_process(false)
        arena.player.global_position = arena.ORIGIN + Vector2(-100.0,-180.0)
        boss.attack_target = arena.player.global_position - Vector2(0.0,42.0)
        boss.attack_direction = -1
        for move_id: String in ["boss_bishop_roots","boss_bishop_cage"]:
            var move := _move_by_id(boss,move_id)
            boss._cancel_attack_effects()
            boss._spawn_command_effects(move,true)
            var grounded: bool = boss.owned_attack_effects.size() == 4
            for effect: Node2D in boss.owned_attack_effects:
                grounded = grounded and absf(effect.global_position.y - (arena.ORIGIN.y - 5.0)) <= 1.0
            check(grounded,"boss_04 " + move_id + " spawns on sparring floor even when player is airborne")
        arena.close()
        await process_frame

    # 3. boss_05 airborne player: boss_bride_pools remains grounded on ORIGIN.y - 5.
    var boss05 := _bout_by_id(bouts,"boss_05")
    if not boss05.is_empty():
        var arena: Node2D = arena_script.new()
        root.add_child(arena)
        arena.begin(main,boss05,func(_r): pass)
        await process_frame
        var boss: Area2D = arena.alive[0]
        boss.set_physics_process(false)
        arena.player.set_physics_process(false)
        arena.player.global_position = arena.ORIGIN + Vector2(-90.0,-180.0)
        var air_center: Vector2 = arena.player.global_position - Vector2(0.0,42.0)
        boss.attack_target = air_center
        boss.boss_attack_history.assign([air_center, air_center + Vector2(36.0,-18.0), air_center + Vector2(72.0,-28.0)])
        var pools_move := _move_by_id(boss,"boss_bride_pools")
        boss._spawn_command_effects(pools_move,true)
        var grounded: bool = boss.owned_attack_effects.size() == 3
        for effect: Node2D in boss.owned_attack_effects:
            grounded = grounded and absf(effect.global_position.y - (arena.ORIGIN.y - 5.0)) <= 1.0
        check(grounded,"boss_05 boss_bride_pools spawns on sparring floor even when player is airborne")
        arena.close()
        await process_frame

    # 4. field_06 minor enemy airborne player: echo_larva_mark remains grounded via chapter_terrain.
    var field06 := _bout_by_id(bouts,"field_06")
    if not field06.is_empty():
        var arena: Node2D = arena_script.new()
        root.add_child(arena)
        arena.begin(main,field06,func(_r): pass)
        await process_frame
        arena.alive[0].take_hit(999,1)
        await process_frame
        await process_frame
        var larva: Area2D = null
        for actor: Area2D in arena.alive:
            if actor.kind == "echo_moss_larva":
                larva = actor
                break
        check(larva != null,"field_06 wave 2 spawns echo_moss_larva")
        if larva != null:
            larva.set_physics_process(false)
            arena.player.set_physics_process(false)
            arena.player.global_position = arena.ORIGIN + Vector2(-80.0,-180.0)
            larva.attack_target = arena.player.global_position - Vector2(0.0,42.0)
            var mark_move := _move_by_id(larva,"echo_larva_mark")
            larva._spawn_command_effects(mark_move,true)
            var grounded: bool = not larva.owned_attack_effects.is_empty()
            for effect: Node2D in larva.owned_attack_effects:
                grounded = grounded and absf(effect.global_position.y - (arena.ORIGIN.y - 5.0)) <= 1.0
            check(grounded,"field_06 echo_larva_mark spawns on sparring floor even when player is airborne")
        arena.close()
        await process_frame
