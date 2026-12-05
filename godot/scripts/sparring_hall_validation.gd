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
    await process_frame
    if DisplayServer.get_name() != "headless":
        await RenderingServer.frame_post_draw
        var capture := root.get_texture().get_image()
        if capture != null:
            var out_path := "/tmp/f03-arena.png" if DirAccess.dir_exists_absolute("/tmp") else ProjectSettings.globalize_path("user://f03-arena.png")
            capture.save_png(out_path)
    arena.player.global_position = arena.ORIGIN + Vector2(240.0, 0.0)
    first.take_hit(999,1);await process_frame
    check(arena.wave==1 and arena.alive.is_empty() and arena.pending_wave_timer > 0.0,"clearing wave 1 enters 0.6s wave preview instead of instant face-spawn")
    arena._process(0.65);await process_frame
    check(arena.wave==2 and arena.alive.size()==2,"wave preview advances cleanly from single to double enemy wave")
    for actor in arena.alive:
        check(absf(actor.position.x - arena.player.position.x) >= 220.0,"wave 2 spawns at least 220px away from player x")
    check(float(arena.player.arrival_guard_timer) > 0.0,"wave 2 grants brief arrival guard against contact damage")
    check(arena.label.text.contains("线技") and arena.label.text.contains("战具") and arena.label.text.contains("契印"),
        "sparring HUD displays active skill, tool charges and seal stacks")
    var lingering_effect: Node2D = arena.alive[0]._effect("pool", arena.ORIGIN + Vector2(180.0, -5.0), Vector2.ZERO, {}, 1.0, 2.0)
    for actor in arena.alive.duplicate():actor.take_hit(999,1)
    await process_frame;await process_frame
    check(arena.finished and arena.record.complete,"last real death finishes the bout")
    check(lingering_effect == null or lingering_effect.cancelled,"finish cancels active arena attack effects")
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
    await _check_all_twelve_bouts(main,bouts)
    check(live.hp==hp and main.story_flags==flags and main.inventory_counts==counts and FileAccess.get_file_as_bytes(main.world_save_path)==disk,"grounding and 12-bout practice checks preserve journey state and save")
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
        arena._process(0.65)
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
            var custom_clearance := 56.0
            larva.ground_clearance = custom_clearance
            larva.spawn_position = Vector2(larva.global_position.x, arena.ORIGIN.y - custom_clearance)
            larva.global_position.y = arena.ORIGIN.y - 12.0
            larva._update_locomotion(1.0 / 60.0, arena.player)
            check(is_equal_approx(larva.global_position.y, arena.ORIGIN.y - custom_clearance),
                "enemy_commands ground locomotion honors actor.ground_clearance instead of hardcoded 40")
        arena.close()
        await process_frame

func _check_all_twelve_bouts(main: Node, bouts: Array) -> void:
    var arena_script := preload("res://scripts/sparring_arena.gd")
    var feel := root.get_node_or_null("FeelKit")
    # 1. Verify difficulty, accessibility and footstep_material inheritance from level.player.
    var saved_bonus: int = int(main.player.get("difficulty_damage_bonus"))
    var saved_mercy: float = float(main.player.get("difficulty_mercy"))
    var saved_mat: String = String(main.player.get("footstep_material"))
    var had_acc: bool = main.player.has_meta("accessibility")
    var saved_acc: Variant = main.player.get_meta("accessibility").duplicate(true) if had_acc else null
    main.player.set("difficulty_damage_bonus", 1)
    main.player.set("difficulty_mercy", 0.9)
    main.player.set("footstep_material", "copper")
    main.player.set_meta("accessibility", {"flash_enabled": false, "camera_shake": 0.25, "hitstop_duration": 0.5})
    var inherit_arena: Node2D = arena_script.new()
    root.add_child(inherit_arena)
    inherit_arena.begin(main, _bout_by_id(bouts, "boss_01"), func(_r): pass)
    await process_frame
    check(int(inherit_arena.player.get("difficulty_damage_bonus")) == 1 and is_equal_approx(float(inherit_arena.player.get("difficulty_mercy")), 0.9),
        "sparring arena inherits difficulty_damage_bonus and difficulty_mercy")
    check(String(inherit_arena.player.get("footstep_material")) == "copper",
        "sparring arena inherits footstep_material")
    var copied_acc: Dictionary = inherit_arena.player.get_meta("accessibility", {})
    check(copied_acc.get("flash_enabled", true) == false and is_equal_approx(float(copied_acc.get("camera_shake", 1.0)), 0.25),
        "sparring arena inherits accessibility metadata as an isolated copy")
    if feel != null and feel.has_method("hitstop"):
        feel.hitstop(120.0)
    inherit_arena.close()
    await process_frame
    if feel != null:
        check(int(feel.get("_hitstop_deadline_usec")) == 0, "sparring arena close cancels active FeelKit hitstop")
    main.player.set("difficulty_damage_bonus", saved_bonus)
    main.player.set("difficulty_mercy", saved_mercy)
    main.player.set("footstep_material", saved_mat)
    if had_acc:
        main.player.set_meta("accessibility", saved_acc)
    else:
        main.player.remove_meta("accessibility")

    # 2. All 6 field bouts (field_01..field_06): 2-wave preview, safe >=220px spawn, elite stats & clean finish.
    var expected_elites := {
        "field_04": "root_cage_hunter",
        "field_05": "pilgrim_chariot",
        "field_06": "echo_waterwheel_knight",
    }
    for bout: Dictionary in bouts:
        if bool(bout.get("boss", false)):
            continue
        var bid := String(bout.id)
        var arena: Node2D = arena_script.new()
        root.add_child(arena)
        arena.begin(main, bout, func(_r): pass)
        await process_frame
        check(arena.wave == 1 and arena.alive.size() == 1 and arena.alive[0].ai_commands.size() > 0,
            bid + " spawns configured wave 1 enemy")
        var saw_elite := false
        for actor in arena.alive:
            if expected_elites.has(bid) and String(actor.kind) == String(expected_elites[bid]) and actor.is_elite:
                saw_elite = true
        arena.player.debug_invulnerable = true
        arena.player.global_position = arena.ORIGIN + Vector2(260.0, 0.0)
        arena.alive[0].take_hit(999, 1)
        await process_frame
        check(arena.pending_wave_timer > 0.0 and arena.wave == 1, bid + " enters 0.6s wave 2 preview")
        arena._process(0.65)
        await process_frame
        check(arena.wave == 2 and arena.alive.size() == 2, bid + " spawns wave 2 pair after preview")
        for actor in arena.alive:
            check(absf(actor.position.x - arena.player.position.x) >= 220.0,
                bid + " wave 2 avoids spawning on top of player")
            if expected_elites.has(bid) and String(actor.kind) == String(expected_elites[bid]) and actor.is_elite:
                saw_elite = true
        if expected_elites.has(bid):
            check(saw_elite, bid + " preserves authored elite attribute for " + String(expected_elites[bid]))
        for actor in arena.alive.duplicate():
            actor.take_hit(999, 1)
        await process_frame
        await process_frame
        check(arena.finished and arena.record.complete, bid + " finishes cleanly after wave 2 clear")
        arena.close()
        await process_frame

    # 3. All 6 boss bouts (boss_01..boss_06): HUD Boss HP/phase, Phase 2 toast + protection + signature opening.
    var expected_openers := {
        "boss_01": "boss_moss_roots",
        "boss_02": "boss_shears_turn",
        "boss_03": "boss_mantis_flurry",
        "boss_04": "boss_bishop_cage",
        "boss_05": "boss_bride_dash",
        "boss_06": "boss_key_gate",
    }
    for bout: Dictionary in bouts:
        if not bool(bout.get("boss", false)):
            continue
        var bid := String(bout.id)
        var arena: Node2D = arena_script.new()
        root.add_child(arena)
        arena.begin(main, bout, func(_r): pass)
        await process_frame
        check(arena.alive.size() == 1 and arena.alive[0].is_boss, bid + " spawns its production Boss")
        var boss: Area2D = arena.alive[0]
        boss.set_physics_process(false)
        arena.player.set_physics_process(false)
        arena.player.debug_invulnerable = true
        arena._refresh_hud()
        check(arena.label.text.contains("HP %d/%d" % [boss.hp, boss.max_hp]) and arena.label.text.contains("阶段 1"),
            bid + " HUD shows Boss HP and Phase 1")
        arena.player.global_position = arena.ORIGIN + Vector2(-40.0, -90.0 if bid == "boss_06" else 0.0)
        arena.player.velocity = Vector2(0.0, -180.0) if bid == "boss_06" else Vector2.ZERO
        var phase_name := String(boss.ai_profile.get("phase_name", "第二阶段"))
        boss.hp = int(floor(float(boss.max_hp) * 0.5))
        boss._physics_process(1.0 / 60.0)
        check(boss.battle_phase == 2 and boss.phase_pause > 0.0, bid + " enters Phase 2 with pause")
        check(arena.toast_text == phase_name and arena.toast_panel.visible,
            bid + " _toast announces Phase 2 name " + phase_name)
        var hp_locked: int = boss.hp
        boss.take_hit(2, 1)
        check(boss.hp == hp_locked, bid + " Phase 2 transition pause shields Boss from free hits")
        arena._refresh_hud()
        check(arena.label.text.contains("阶段 2"), bid + " HUD updates to Phase 2")
        var serial_before: int = boss.attack_execution_serial
        for _step in 260:
            boss._physics_process(1.0 / 60.0)
            if boss.attack_execution_serial != serial_before:
                break
        check(boss.attack_execution_serial == serial_before + 1 and boss.last_attack_id == String(expected_openers[bid]),
            bid + " commits signature Phase 2 opening " + String(expected_openers[bid]) + " (got " + String(boss.last_attack_id) + ")")
        arena.close()
        await process_frame
