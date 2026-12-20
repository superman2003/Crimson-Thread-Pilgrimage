extends "res://scripts/world_damage_route_playback.gd"
## Fresh second-order campaign: only production Input, no grants/position writes.
## Parent _run/old seeds are never called. Initial probe has no gameplay input.
const RETIREMENT = preload("res://scripts/audio_retirement.gd")
const AUDIO = preload("res://scripts/audio_director.gd")
var order_stage := "probe"
var order_output := ""
var order_save := ""
var order_input := ""
var order_input_sha := ""
var order_input_proof := ""
var parent_proof: Dictionary = {}
var order_air_down_target := ""
var order_conversations := 0
var order_thorn_actions := 0
var order_vault_hits := 0
var order_spear_approach := false
var order_spear_cast := false
var order_spear_cast_frame := -100
var order_camp_guard_approach := false
var order_crown_defeats: Array[String] = []
var order_camp_guard_cast := false
func _run() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--order-stage="):order_stage = arg.trim_prefix("--order-stage=")
        if arg.begins_with("--output="):order_output = arg.trim_prefix("--output=")
        if arg.begins_with("--input-checkpoint="):order_input = arg.trim_prefix("--input-checkpoint=")
        if arg.begins_with("--input-sha="):order_input_sha = arg.trim_prefix("--input-sha=")
        if arg.begins_with("--input-proof="):order_input_proof = arg.trim_prefix("--input-proof=")
    order_save = "user://second_order_%d.json" % OS.get_process_id()
    _check(order_stage in ["probe","first_lamp","canal_aqueduct","archive_obsidian_camp","camp_restore","camp_prepare","greenhouse_entry","earned_restore","greenhouse_heart","root_crown_lower","crown_map","crown_west","crown_upper"],"explicit bounded fresh-start stage")
    _check(not FileAccess.file_exists(order_save),"private new-game save does not exist")
    var continuing := order_stage in ["canal_aqueduct","archive_obsidian_camp","camp_restore","camp_prepare","greenhouse_entry","earned_restore","greenhouse_heart","root_crown_lower","crown_map","crown_west","crown_upper"]
    if continuing:
        var raw := FileAccess.get_file_as_bytes(order_input)
        var hash := HashingContext.new();hash.start(HashingContext.HASH_SHA256);hash.update(raw)
        _check(not raw.is_empty() and hash.finish().hex_encode()==order_input_sha,"continuation uses exact preceding earned checkpoint bytes")
        parent_proof = JSON.parse_string(FileAccess.get_file_as_string(order_input_proof))
        _check(String(parent_proof.get("save_sha256",""))==order_input_sha and int(parent_proof.get("pid",-1))!=OS.get_process_id(),"source proof and independent PID match the real preceding stage")
        if failures>0:await finish_order();return
        var file := FileAccess.open(order_save,FileAccess.WRITE);file.store_buffer(raw);file.close()
    scene = load("res://scenes/World.tscn").instantiate()
    scene.world_resume = continuing
    scene.world_save_path = order_save
    root.add_child(scene)
    await preload("res://scripts/world_ready_validation_helper.gd").wait_for(scene)
    current_scene = scene
    scene.player.ability_action.connect(order_ability_observed)
    if order_stage.begins_with("crown_"):
        for actor in get_nodes_in_group("enemy"):actor.died.connect(order_crown_defeated)
    await _tick(15)
    var initial := snapshot()
    print("SECOND_ORDER_INITIAL "+JSON.stringify(initial))
    if not order_output.is_empty():write_json("initial.json",initial)
    if continuing:
        _check(scene.initial_region_ready and String(scene.config.id)==String(parent_proof.region) and scene.active_save_point_id==String(parent_proof.checkpoint),"new PID restores actual source region and normal shrine")
        _check(scene.currency_count==int(parent_proof.wallet) and same_json(scene.inventory_counts,parent_proof.inventory) and same_json(scene.build_system.serialize(),parent_proof.build),"new PID restores earned wallet inventory and complete build without grants")
        _check(scene.player.hp==int(parent_proof.hp) and scene.player.energy==int(parent_proof.energy) and not scene.player.debug_invulnerable,"source HP and thread restore with damage enabled")
        if failures>0:await finish_order();return
        if order_stage == "canal_aqueduct":await canal_aqueduct()
        elif order_stage == "archive_obsidian_camp":await archive_obsidian_camp()
        elif order_stage == "camp_prepare":await camp_prepare()
        elif order_stage == "greenhouse_entry":await greenhouse_entry()
        elif order_stage == "greenhouse_heart":await greenhouse_heart()
        elif order_stage == "root_crown_lower":await root_crown_lower()
        elif order_stage == "crown_map":await crown_map()
        elif order_stage == "crown_west":await crown_west()
        elif order_stage == "crown_upper":await crown_upper()
        elif order_stage=="earned_restore":
            _check(same_json(scene.story_flags,parent_proof.flags) and scene.player.max_hp==int(parent_proof.max_hp) and scene.player.max_energy==int(parent_proof.max_energy),"independent production World restores exact earned flags and resource limits")
        else:
            _check(scene.active_save_point_id=="save_ch05_lower_loop" and int(scene.inventory_counts.get("lantern_phase",0))==1,"independent production World restores naturally earned camp and phase")
            _check(scene.world_state.data.regions.get("demo_ch04_broken_string_greenhouse",{}).get("visited_rooms",{}).is_empty(),"independent disk restore still records C5 before first C4")
        await finish_order()
        return
    _check(scene.initial_region_ready and String(scene.config.id)=="demo_ch01_moss_bell_court","new game starts in original C1")
    _check(scene.currency_count==0 and scene.player.hp==5 and scene.player.max_hp==5 and scene.player.energy==100 and scene.player.max_energy==100,"unmodified fresh HP thread limits and zero wallet")
    _check(scene.inventory_counts=={"thread_burst":1,"menders_right":1,"moss_lens":1},"exact original starting tools and relic only")
    _check(not scene.player.debug_invulnerable and not SHOP_RUNTIME.shows_position(scene) and not SHOP_RUNTIME.owns_tool(scene,"compass"),"damage enabled with no navigation position or compass")
    for ability in scene.WORLD_ABILITIES:_check(int(scene.inventory_counts.get(ability,0))==0,"no pre-granted permanent ability "+String(ability))
    if failures>0 or order_stage=="probe":await finish_order();return
    for point in [Vector2(410,3400),Vector2(640,3452),Vector2(870,3532),Vector2(1130,3612),Vector2(1420,3692),Vector2(1710,3752)]:
        await _walk(point,"fresh C1 drainage to first authored lamp")
        if failures>0:await finish_order();return
    await _world_interact()
    _check(scene.active_save_point_id=="save_first_bell","real F rests at original first bell lamp")
    _check(FileAccess.file_exists(order_save),"normal shrine produced actual save bytes")
    if failures==0:export_checkpoint("fresh new game, actual input to first C1 lamp")
    await finish_order()
func canal_aqueduct() -> void:
    await _walk(Vector2(1790,3752),"normal first-lamp departure to rain pipe")
    if failures>0:return
    await _interact("moss_rain_pipe","demo_ch02_rain_foundry_canal",Vector2(330,720))
    if failures>0:return
    for point in [Vector2(620,812),Vector2(960,880),Vector2(1350,836),Vector2(1700,920)]:
        await _walk(point,"second-order C2 normal repair route")
        if failures>0:return
    _check(int(scene.inventory_counts.get("silk_wall_grip",0))==1,"wall grip comes from actual authored pickup")
    print("SECOND_ORDER_MISSED_MAP_SELLER "+JSON.stringify({"wallet":scene.currency_count,"map_owned":JOURNAL.owned(scene.story_flags,String(scene.config.id)),"quill_owned":SHOP_RUNTIME.owns_tool(scene,"quill"),"reason":"continue the original route without buying the optional map on the first pass"}))
    for point in [Vector2(2040,1000),Vector2(2320,1080),_canal_sluice_ramp(),Vector2(2730,1160),Vector2(2990,1240)]:
        await _walk(point,"second-order C2 to actual aqueduct shrine",false,point.x==2730.0)
        if failures>0:return
    await _world_interact()
    _check(scene.active_save_point_id=="save_ch02_aqueduct" and scene.player.hp==scene.player.max_hp and scene.player.energy==scene.player.max_energy,"actual aqueduct F rest preserves natural income and refills by shrine only")
    _check(not int(scene.inventory_counts.get("double_thread_jump",0))>0 and not int(scene.inventory_counts.get("lantern_phase",0))>0,"later-region abilities remain unearned at the first canal shrine")
    if failures==0:export_checkpoint("actual C1 lamp bytes -> original rain passage -> authored wall-grip pickup -> actual aqueduct shrine")
func archive_obsidian_camp() -> void:
    # Return along previously reached C2 platforms; no positioning or transport shortcut.
    for point in [Vector2(2730,1160),_canal_sluice_ramp(),Vector2(2320,1080),Vector2(2040,1000),Vector2(1700,920),Vector2(1350,836)]:
        if point.x==1700.0:
            if not await order_walk_only(point):return # Stay under the actual overhead clapper on the connecting slope.
        else:await _walk(point,"actual aqueduct return to archive riser",false,point.x in [2730.0,2540.0])
        if failures>0:return
    await _interact("rain_archive_riser","demo_ch03_saltwhite_archive",Vector2(430,2580))
    if failures>0:return
    for point in [Vector2(700,2570),Vector2(1050,2620),Vector2(1430,2556),Vector2(1760,2612),Vector2(2090,2548),Vector2(1930,2442),Vector2(1740,2350),Vector2(1640,2240),Vector2(1440,2240)]:
        await _walk(point,"natural archive candle climb to double thread jump",false,point.x in [1640.0,1440.0])
        if failures>0:return
    _check(int(scene.inventory_counts.get("double_thread_jump",0))==1 and scene.player.double_jump_unlocked,"second permanent movement ability is obtained at the actual archive source")
    _check(scene.world_state.data.regions.get("demo_ch04_broken_string_greenhouse",{}).get("visited_rooms",{}).is_empty(),"fresh route has not entered C4 before its military branch")
    var supports_ok := true
    for probe in [["candle_east_walk",2000.0,2184.0],["candle_gap_stand",2317.0,2158.0]]:
        var query := PhysicsRayQueryParameters2D.create(Vector2(probe[1],probe[2]-6),Vector2(probe[1],probe[2]+34),1,[scene.player.get_rid()])
        var hit: Dictionary = scene.get_world_2d().direct_space_state.intersect_ray(query)
        var correct: bool = not hit.is_empty() and absf(hit.position.y-float(probe[2]))<3 and hit.normal.y<-.9
        if not correct:supports_ok = false
        print("SECOND_ORDER_AUTHORED_SUPPORT "+JSON.stringify({"id":probe[0],"x":probe[1],"expected_floor":probe[2],"hit":str(hit),"correct":correct,"collision_ready":scene._world_collision_ready()}))
    _check(supports_ok,"both original candle shipping supports exist as actual collision floors")
    if not supports_ok:return
    # The candle is a narrow ledge. A stationary thrust from its left lip
    # can recoil into the shaft. Stay inside the floor and follow the mite.
    if not await order_melee_duel("E03", Vector2(1460, 1610)):return
    if not await order_leap(Vector2(1640,2240),999,"single jump to candle east edge"):return
    if not await order_candle_opening():return
    if not await order_clear():return
    if not await order_walk_only(Vector2(2090,2184)):return
    if not await order_walk_only(Vector2(2340,2158)):return
    await _interact("upgrade_archive_obsidian_branch_a","demo_ch05_obsidian_pilgrim_road",Vector2(710,2672))
    if failures>0:return
    print("SECOND_ORDER_REGION_ORDER C1>C2>C3>C5; C4 not yet entered")
    _check(not int(scene.inventory_counts.get("thorn_downstrike",0))>0 and not bool(scene.story_flags.get("boss_down_ch04",false)),"C5 military branch is actually reached before greenhouse downstrike or Boss")
    # Use the continuous street below the new trestles. Jumping at the
    # former ground targets lands on br_trestle_b/c above the intended duel.
    if not await order_leap(Vector2(1100,2764),35,"original lower pilgrimage road"):return
    if not await order_melee_duel("E01", Vector2(995, 1290)):return
    if not await order_walk_only(Vector2(1650,2708)):return
    if not await order_melee_duel("E02", Vector2(1775, 2070)):return
    if not await order_walk_only(Vector2(2298,2716)):return
    if not await order_melee_duel("E03", Vector2(2535, 2830)):return
    if not await order_walk_only(Vector2(3030,2830)):return
    if not await order_leap(Vector2(3330,2760),999,"service shaft entrance"):return
    # Land towards the right end of f3. The thick f5 deck over its left
    # end otherwise stops the first jump and consumes the second at the lip.
    for point in [Vector2(3470,2652),Vector2(3330,2544),Vector2(3470,2436),Vector2(3280,2328),Vector2(3470,2220),Vector2(3280,2112),Vector2(3460,2004)]:
        var second := 999 if point.y == 2004.0 else (16 if point.y == 2436.0 else 20)
        if not await order_leap(point,second,"original free shaft ascent"):return
    if not await order_leap(Vector2(3220,1868),999,"free shaft upper dock"):return
    if not await order_walk_only(Vector2(2800,1868)):return
    if not await order_walk_only(Vector2(2510,2608)):return
    for point in [Vector2(2150,2496),Vector2(1800,2390),Vector2(1510,2286),Vector2(1300,2178),Vector2(900,2072),Vector2(640,1978),Vector2(300,1910)]:
        order_air_down_target = "E05" if point.x==1800.0 else ""
        order_spear_approach = point.x==1300.0;order_spear_cast=false
        order_camp_guard_approach = point.x==900.0;order_camp_guard_cast=false
        var landed := await order_leap(point,20,"original western camp approach")
        order_air_down_target = "";order_spear_approach=false;order_camp_guard_approach=false
        Input.action_release("aim_down");Input.action_release("attack");Input.action_release("skill_1")
        if not landed:return
        if point.x == 1300.0:
            if not await order_melee_duel("E06", Vector2(1200, 1290), true): return
        elif point.x != 2150.0 and not await order_clear(): return
    if not await order_walk_only(Vector2(190,1910)):return
    await _world_interact()
    _check(scene.active_save_point_id=="save_ch05_lower_loop","normal F rests at C5 camp before first C4 visit")
    _check(int(scene.inventory_counts.get("lantern_phase",0))==1,"lantern phase is actually obtained at its original camp pickup")
    if failures==0:export_checkpoint("actual aqueduct -> archive double jump -> original military branch -> C5 free shaft and camp, before C4")
func order_candle_opening() -> bool:
    steps+=1;_release();await _tick(3)
    for settle in 90:
        if scene.player._can_start_action() and scene.player.is_on_floor():break
        await _tick()
    Input.action_press("jump");await process_frame
    var second_fired := false
    var second_at := -100
    for frame in 240:
        var p: CharacterBody2D = scene.player
        _axis(1.0 if p.position.x<1898 else 0.0)
        if frame==30:Input.action_release("jump");await process_frame
        # Keep the genuine air jump until the body passes below the original rock lip.
        if not second_fired and p.position.x>=1830 and p.position.y>2184 and not p.is_on_wall() and p.air_jump_available and p._can_start_action():
            Input.action_press("jump");second_fired=true;second_at=frame
            print("SECOND_ORDER_CANDLE_LOW_SECOND ",p.position," velocity=",p.velocity)
            await process_frame
        if second_fired and frame-second_at==30:Input.action_release("jump")
        await _tick()
        if second_fired and absf(p.position.x-1905)<16 and absf(p.position.y-2184)<8 and p.is_on_floor():
            _release();print("SECOND_ORDER_CANDLE_OPENING reached ",p.position);return true
        if frame%20==19:print("SECOND_ORDER_CANDLE_OPENING pending ",p.position," velocity=",p.velocity," wall=",p.is_on_wall()," second=",second_fired)
        if p.hp<=0:break
    _release();_check(false,"actual delayed second jump did not reach candle east floor");return false
# The spear can backstep outside a stationary thrust. Follow it with real
# basic attacks, staying on the safe span of the current ledge. A missing
# streamed actor is not a kill: require the selected actor's actual signal.
func order_melee_duel(spawn_id: String, limits: Vector2, from_right := false) -> bool:
    _release()
    combat_enabled = false
    var foe: Node2D
    for candidate in get_nodes_in_group("enemy"):
        if candidate.get("spawn_id") == spawn_id and candidate.hp > 0 and candidate.global_position.distance_to(scene.player.global_position) < 600.0:
            foe = candidate
            break
    if not is_instance_valid(foe):
        _check(false, "missing live route opponent: " + spawn_id)
        return false
    var defeated: Array[String] = []
    foe.died.connect(func(id: String, _boss: bool, _kind: String): defeated.append(id), CONNECT_ONE_SHOT)
    for frame in 480:
        if defeated.has(spawn_id):
            _release()
            print("SECOND_ORDER_DUEL_WON ", spawn_id, " hp=", scene.player.hp, " position=", scene.player.position)
            await _recover()
            return true
        if not is_instance_valid(foe) or scene.player.hp <= 0: break
        var enemy_dx: float = foe.position.x - scene.player.position.x
        var aim := clampf(foe.position.x + (48.0 if from_right else -48.0), limits.x, limits.y)
        var dx: float = aim - scene.player.position.x
        var face := signf(enemy_dx) if scene.player.facing != signi(enemy_dx) else 0.0
        _axis(signf(dx) if absf(dx) > 3 else face)
        if absf(enemy_dx) < 85.0 and scene.player._can_start_action() and not Input.is_action_pressed("attack"):
            Input.action_press("attack")
            attack_pressed_frame = frames
        await _tick()
    _release()
    _check(false, "melee duel did not finish: " + spawn_id)
    return false

func order_hold_duel(spawn_id: String,hold_x: float) -> bool:
    _release();combat_enabled=false
    var skill_at := -100
    for frame in 480:
        var foe: Node2D
        for candidate in get_nodes_in_group("enemy"):
            if is_instance_valid(candidate) and candidate.get("spawn_id")==spawn_id and candidate.get("hp")!=null and candidate.hp>0 and candidate.global_position.distance_to(scene.player.global_position)<600:foe=candidate
        if foe==null:
            _release();Input.action_release("skill_1");await _recover();return true
        var dx: float=hold_x-scene.player.position.x
        var enemy_dx: float=foe.position.x-scene.player.position.x
        _axis(signf(dx) if absf(dx)>3 else (signf(enemy_dx) if scene.player.facing!=signi(enemy_dx) else 0))
        if frame-skill_at>=2:Input.action_release("skill_1")
        if absf(enemy_dx)<180 and absf(scene.player.position.y-foe.position.y)<80 and scene.player._can_start_action() and scene.player.energy>=25 and frame-skill_at>=45:
            Input.action_press("skill_1");skill_at=frame
            print("SECOND_ORDER_REAL_SKILL ",scene.player.position," target=",spawn_id," energy_before=",scene.player.energy)
            await process_frame
        elif absf(enemy_dx)<85 and scene.player._can_start_action() and frame%24==0:
            Input.action_press("attack");attack_pressed_frame=frames
        await _tick()
        if scene.player.hp<=0:break
    _release();Input.action_release("skill_1");_check(false,"safe-side actual duel did not finish: "+spawn_id);return false
func order_clear() -> bool:
    _release()
    for frame in 360:
        var foe := _near_foe()
        if foe==null:
            combat_enabled=false;_release()
            for settle in 90:
                if scene.player._can_start_action() and scene.player.is_on_floor():break
                await _tick()
            await _recover();return true
        var dx: float=foe.position.x-scene.player.position.x
        _axis(signf(dx) if absf(dx)>95 or scene.player.facing!=signi(dx) else 0)
        combat_enabled=true;await _tick()
        if scene.player.hp<=0:break
    combat_enabled=false;_release();_check(false,"actual route duel did not finish");return false
func order_walk_only(target: Vector2, actual_surface: bool=false) -> bool:
    steps+=1;_release();await _tick(3)
    for frame in 480:
        var delta: Vector2=target-scene.player.position
        if absf(delta.x)<16 and (actual_surface or absf(delta.y)<8) and scene.player.is_on_floor():
            _release();print("SECOND_ORDER_WALK reached ",scene.player.position);return true
        _axis(signf(delta.x) if absf(delta.x)>8 else 0);await _tick()
        if frame%90==89:print("SECOND_ORDER_WALK pending ",scene.player.position," target=",target)
    _release();_check(false,"normal walk blocked at "+str(scene.player.position));return false
func order_leap(target: Vector2,second_frame: int,label: String) -> bool:
    steps+=1;_release();await process_frame;await process_frame;await _tick(3)
    for settle in 90:
        if scene.player.hurt_timer<=0 and scene.player.attack_timer<=0 and scene.player.heal_timer<=0:break
        await _tick()
    Input.action_press("jump");await process_frame
    var max_frames := 600 if not order_air_down_target.is_empty() else 220
    for frame in max_frames:
        var delta_x: float=target.x-scene.player.position.x
        _axis(signf(delta_x) if absf(delta_x)>8 else 0)
        if frame==second_frame-3 or frame==second_frame+30:
            Input.action_release("jump");await process_frame;await process_frame
        if frame==second_frame:Input.action_press("jump");await process_frame
        await _tick()
        if frame>10 and absf(target.x-scene.player.position.x)<16 and absf(target.y-scene.player.position.y)<8 and scene.player.is_on_floor():
            _release();print("SECOND_ORDER_LEAP reached ",label," ",scene.player.position);return true
        if label.contains("candle gap") and frame%10==9:
            var contacts: Array = []
            for ci in scene.player.get_slide_collision_count():
                var collision: KinematicCollision2D = scene.player.get_slide_collision(ci)
                contacts.append({"body":str(collision.get_collider().get_path()),"point":str(collision.get_position()),"normal":str(collision.get_normal())})
            print("SECOND_ORDER_GAP_CONTACT "+JSON.stringify({"frame":frame,"position":str(scene.player.position),"velocity":str(scene.player.velocity),"jump":Input.is_action_pressed("jump"),"wall":scene.player.is_on_wall(),"floor":scene.player.is_on_floor(),"air_available":scene.player.air_jump_available,"contacts":contacts}))
        if frame%50==49:print("SECOND_ORDER_LEAP pending ",label," ",scene.player.position," velocity=",scene.player.velocity," hp=",scene.player.hp)
        if label=="authored obsidian banner foothold" and frame%10==0:
            var contacts: Array=[]
            for index in scene.player.get_slide_collision_count():
                var hit: KinematicCollision2D=scene.player.get_slide_collision(index)
                contacts.append({"body":str(hit.get_collider().get_path()),"normal":str(hit.get_normal())})
            print("SECOND_ORDER_CROWN_BANNER "+JSON.stringify({"frame":frame,"position":str(scene.player.position),"velocity":str(scene.player.velocity),"attack":scene.player.attack_timer,"floor":scene.player.is_on_floor(),"wall":scene.player.is_on_wall(),"air_jump":scene.player.air_jump_available,"jump":Input.is_action_pressed("jump"),"contacts":contacts}))
        if scene.player.hp<=0:break
    _release();_check(false,"actual jump blocked: "+label+" at "+str(scene.player.position));return false
func export_checkpoint(origin: String) -> void:
    var raw:=FileAccess.get_file_as_bytes(order_save)
    var hash:=HashingContext.new();hash.start(HashingContext.HASH_SHA256);hash.update(raw)
    var proof:=snapshot();proof["save_sha256"]=hash.finish().hex_encode();proof["save_bytes"]=raw.size();proof["origin"]=origin
    if order_stage.begins_with("crown_"):proof["observed_enemy_defeats"]=order_crown_defeats.duplicate()
    proof["source_save_sha256"]=order_input_sha
    proof["source_pid"]=int(parent_proof.get("pid",-1))
    print("SECOND_ORDER_EARNED "+JSON.stringify(proof))
    if not order_output.is_empty():
        var file:=FileAccess.open(order_output.path_join("earned_checkpoint.json"),FileAccess.WRITE);file.store_buffer(raw);file.close()
        write_json("checkpoint_proof.json",proof)
func same_json(actual: Variant,expected: Variant) -> bool:
    if (actual is int or actual is float) and (expected is int or expected is float):return float(actual)==float(expected)
    if typeof(actual)!=typeof(expected):return false
    if actual is Dictionary:
        if actual.size()!=expected.size():return false
        for key in actual:
            if not expected.has(key) or not same_json(actual[key],expected[key]):return false
        return true
    if actual is Array:
        if actual.size()!=expected.size():return false
        for index in actual.size():
            if not same_json(actual[index],expected[index]):return false
        return true
    return actual==expected
func order_ability_observed(id: String,origin: Vector2,direction: Vector2) -> void:
    if id=="thorn_downstrike":order_thorn_actions+=1
    print("SECOND_ORDER_ABILITY_EVENT "+JSON.stringify({"id":id,"frame":frames,"origin":str(origin),"direction":str(direction)}))
func _tick(count: int=1) -> void:
    for unused in count:
        if order_camp_guard_approach and is_instance_valid(scene) and is_instance_valid(scene.player):
            if frames-order_spear_cast_frame>=3:Input.action_release("skill_1")
            for foe in get_nodes_in_group("enemy"):
                if not is_instance_valid(foe) or foe.get("spawn_id")!="E07" or foe.get("hp")==null or foe.hp<=0:continue
                if not order_camp_guard_cast and absf(foe.position.x-scene.player.position.x)<180 and absf(foe.position.y-scene.player.position.y)<120 and scene.player._can_start_action() and scene.player.energy>=25:
                    _axis(signf(foe.position.x-scene.player.position.x));await process_frame
                    Input.action_press("skill_1");order_camp_guard_cast=true;order_spear_cast_frame=frames
                    print("SECOND_ORDER_CAMP_GUARD_REAL_CLEAVE ",scene.player.position," enemy=",foe.position," energy_before=",scene.player.energy)
                    await process_frame
        if order_spear_approach and is_instance_valid(scene) and is_instance_valid(scene.player):
            if frames-order_spear_cast_frame>=3:Input.action_release("skill_1")
            if not order_spear_cast and scene.player.position.x<1400 and scene.player.position.y>2070 and scene.player.position.y<2180 and scene.player._can_start_action() and scene.player.energy>=25:
                Input.action_press("skill_1");order_spear_cast=true;order_spear_cast_frame=frames
                print("SECOND_ORDER_REAL_AIR_CLEAVE ",scene.player.position," energy_before=",scene.player.energy)
                await process_frame
        if not order_air_down_target.is_empty() and is_instance_valid(scene) and is_instance_valid(scene.player):
            for foe in get_nodes_in_group("enemy"):
                if not is_instance_valid(foe) or foe.get("spawn_id")!=order_air_down_target or foe.get("hp")==null or foe.hp<=0:continue
                if absf(foe.position.x-scene.player.position.x)<85 and scene.player.position.y<foe.position.y and foe.position.y-scene.player.position.y<120 and not scene.player.is_on_floor() and scene.player.attack_timer<=0 and scene.player.hurt_timer<=0 and not Input.is_action_pressed("attack"):
                    Input.action_press("aim_down");Input.action_press("attack");attack_pressed_frame=frames
                    print("SECOND_ORDER_BASIC_AIR_DOWN_INPUT ",scene.player.position," enemy=",foe.position," enemy_hp=",foe.hp," thorn_permanent_unlocked=",scene.player.thorn_downstrike_unlocked)
                    await process_frame
        var was_alive: bool = is_instance_valid(scene) and is_instance_valid(scene.player) and scene.player.hp>0
        var previous_deaths := deaths
        await super._tick(1)
        var died_now: bool = was_alive and is_instance_valid(scene) and is_instance_valid(scene.player) and scene.player.hp<=0
        # Diagnostic edge count only: a later wallet update at HP0 is not a second death.
        deaths = previous_deaths + (1 if died_now else 0)
        if died_now:print("SECOND_ORDER_DEATH_EVENT "+JSON.stringify({"frame":frames,"number":deaths,"region":String(scene.config.id),"position":[scene.player.position.x,scene.player.position.y],"wallet":scene.currency_count}))
func snapshot() -> Dictionary:
    return {"pid":OS.get_process_id(),"stage":order_stage,"region":String(scene.config.get("id","")),"position":[scene.player.position.x,scene.player.position.y],
        "authored_start":scene.config.get("player_start",[]),"hp":scene.player.hp,"max_hp":scene.player.max_hp,"energy":scene.player.energy,"max_energy":scene.player.max_energy,
        "wallet":scene.currency_count,"inventory":scene.inventory_counts.duplicate(true),"flags":scene.story_flags.duplicate(true),"build":scene.build_system.serialize(),
        "checkpoint":scene.active_save_point_id,"damage_enabled":not scene.player.debug_invulnerable,"deaths":deaths,"damage_events":damage_events,"heals":heals,
        "private_user_dir":OS.get_user_data_dir(),"appdata":OS.get_environment("APPDATA")}
func write_json(name: String,data: Dictionary) -> void:
    var file:=FileAccess.open(order_output.path_join(name),FileAccess.WRITE);file.store_string(JSON.stringify(data,"  "));file.close()
func finish_order() -> void:
    _release()
    if order_stage.begins_with("crown_"):_check(deaths==0,"bounded crown continuation survives its own attempt")
    if is_instance_valid(scene):
        if not order_output.is_empty():write_json("terminal.json",snapshot())
        RETIREMENT.retire_tree(root)
        scene.queue_free()
        for i in 5:await physics_frame;await process_frame
    AUDIO._stream_cache.clear();AUDIO._npc_voice_cache.clear()
    _check(await RETIREMENT.drain(self),"owned audio playback retires after stage")
    print("SECOND_ORDER_STAGE stage=%s steps=%d physics_frames=%d damage_events=%d heals=%d deaths=%d failures=%d" % [order_stage,steps,frames,damage_events,heals,deaths,failures])
    quit(1 if failures else 0)

func order_click(control: Control) -> void:
    _check(is_instance_valid(control) and control.is_visible_in_tree(),"actual visible control is available")
    if failures>0:return
    var point: Vector2=root.get_final_transform() * (control.get_global_transform_with_canvas() * (control.size*.5))
    print("SECOND_ORDER_UI_INPUT ",control.name," ",control.get_global_rect()," window=",root.get_window_id()," viewport=",root.get_visible_rect()," size=",root.size," transform=",root.get_final_transform()," point=",point)
    var motion:=InputEventMouseMotion.new();motion.window_id=root.get_window_id();motion.position=point;motion.global_position=point
    Input.parse_input_event(motion);Input.flush_buffered_events();await process_frame
    var event:=InputEventMouseButton.new();event.window_id=root.get_window_id();event.position=point;event.global_position=point;event.button_index=MOUSE_BUTTON_LEFT;event.pressed=true
    Input.parse_input_event(event);Input.flush_buffered_events();await process_frame
    event=event.duplicate();event.pressed=false;Input.parse_input_event(event);Input.flush_buffered_events()
    await process_frame;await process_frame;await _tick(4)
func order_build_entry(id: String,save_button: bool=false) -> Button:
    for node in scene.ui_shell.build_grid.get_children():
        if node is Button and String(node.get_meta("build_id",""))==id and String(node.text).begins_with("保存为")==save_button:return node
    return null
func order_capture(label: String,window: Window=null) -> void:
    if DisplayServer.get_name()=="headless" or order_output.is_empty():return
    await process_frame;await process_frame
    var image:=window.get_texture().get_image() if window!=null and window.visible and not window.is_embedded() else root.get_texture().get_image()
    _check(image!=null and image.save_png(order_output.path_join(label+".png"))==OK,"native visible UI screenshot "+label)
func order_record_build(label: String) -> void:
    var entries: Array=[]
    for child in scene.ui_shell.build_grid.get_children():
        if child is Button:entries.append({"id":child.get_meta("build_id",""),"text":child.text,"disabled":child.disabled,"tooltip":child.tooltip_text})
    print("SECOND_ORDER_BUILD_UI "+JSON.stringify({"label":label,"category":scene.ui_shell.build_category,"family":scene.ui_shell.build_family,"summary":scene.ui_shell.build_summary.text,"detail":scene.ui_shell.build_detail.text,"entries":entries,"build":scene.build_system.serialize(),"wallet":scene.currency_count,"inventory":scene.inventory_counts}))
func camp_prepare() -> void:
    var before:=snapshot()
    await _key(KEY_B,root)
    _check(scene.ui_shell.build_panel.visible,"physical B opens build UI at the actually earned camp shrine")
    if failures>0:return
    order_record_build("original camp crest restrictions")
    await order_capture("camp_crest_restrictions")
    await order_click(scene.ui_shell.build_tabs[5])
    order_record_build("original empty loadout restrictions")
    await order_click(order_build_entry("巡礼方案 1",true))
    _check(scene.build_system.serialize().loadouts.has("巡礼方案 1"),"actual UI saves the original earned build")
    await order_click(scene.ui_shell.build_tabs[3])
    await order_click(scene.ui_shell.family_selector_buttons[1])
    order_record_build("real inventory travel options before selection")
    var stride:=order_build_entry("stride")
    _check(stride!=null and not stride.disabled,"original default-unlocked stride is a legal alternative; no new reward claim")
    if failures>0:return
    await order_click(stride)
    order_record_build("legally equipped default stride")
    await order_capture("camp_equipped_stride")
    _check(scene.build_system.serialize().passives.has("stride"),"actual travel slot UI equips stride at the real shrine")
    _check(same_json(scene.inventory_counts,before.inventory) and scene.currency_count==before.wallet and scene.player.hp==before.hp and scene.player.energy==before.energy,"free legal equip does not grant inventory currency or resource refill")
    await order_click(scene.ui_shell.build_tabs[5])
    await order_click(order_build_entry("巡礼方案 2",true))
    _check(scene.build_system.serialize().loadouts.has("巡礼方案 2"),"actual UI saves the distinct stride scheme")
    await order_capture("camp_two_schemes")
    await _key(KEY_B,root)
    _check(not scene.ui_shell.build_panel.visible,"physical B closes build UI")
    if failures>0:return
    if not await order_walk_only(Vector2(500,1910)):return
    await _world_interact()
    _check(scene.active_overlay=="dialogue" and scene.dialogue_name_label.text=="盲钟骑士","real F starts actual camp NPC dialogue")
    if failures>0:return
    print("SECOND_ORDER_REAL_DIALOGUE "+JSON.stringify({"speaker":scene.dialogue_name_label.text,"line":scene.dialogue_text_label.text}))
    for i in 3:await _world_interact()
    print("SECOND_ORDER_REAL_DIALOGUE "+JSON.stringify({"speaker":scene.dialogue_name_label.text,"line":scene.dialogue_text_label.text}))
    await _key(KEY_ESCAPE,root)
    await _tick(6)
    _check(String(scene.active_overlay).is_empty(),"actual Escape closes read camp dialogue")
    if not await order_walk_only(Vector2(190,1910)):return
    await _world_interact()
    _check(scene.active_save_point_id=="save_ch05_lower_loop" and scene.player.hp==scene.player.max_hp,"real camp rest commits normal UI build and dialogue progress")
    if failures==0:export_checkpoint("actual earned camp -> physical B legal default stride UI/loadout -> actual blind knight F conversation -> normal F rest")

func greenhouse_entry() -> void:
    _check(scene.build_system.serialize().passives.has("stride") and not scene.player.dash_unlocked,"continues the actual equipped stride scheme without permanent dash")
    for point in [Vector2(640,1978),Vector2(900,2072),Vector2(710,2712)]:
        if not await order_walk_only(point):return
    if not await order_leap(Vector2(530,2760),999,"normal jump past the archive walk mouth to the ravine guide"):return
    var candidates: Array=[]
    for child in scene.get_children():
        if child is Area2D and scene.player.position.distance_to(child.position)<260:candidates.append({"id":str(child.name),"position":str(child.position),"kind":child.get_meta("kind",""),"visible":child.is_visible_in_tree(),"global":str(child.global_position),"distance":scene.player.global_position.distance_to(child.global_position)})
    print("SECOND_ORDER_GUIDE_NEARBY "+JSON.stringify({"player":str(scene.player.position),"global_player":str(scene.player.global_position),"can_interact":scene._can_interact_with_world(),"loading":scene.world_loading,"passage_route":scene.world_passage.route,"transitioning":scene.chapter_transitioning,"death_timer":scene.player.death_timer,"overlay":scene.active_overlay,"target":str(scene.interaction_target()),"candidates":candidates}))
    await _world_interact()
    print("SECOND_ORDER_GUIDE_F_RESULT ",scene.config.id," overlay=",scene.active_overlay," target=",scene.interaction_target())
    var dialog: ConfirmationDialog=scene.get_node("MapPurchaseDialog")
    _check(dialog.visible and not dialog.get_ok_button().disabled,"F opens the original C5 guide shop with earned funds")
    if failures>0:return
    var expression:=RegEx.new();expression.compile("本区地图：([0-9]+)枚")
    var price_match:=expression.search(dialog.dialog_text)
    _check(price_match!=null,"actual visible local map quote includes its price")
    if failures>0:return
    var map_price:=int(price_match.get_string(1))
    var wallet:int=scene.currency_count
    print("SECOND_ORDER_ACTUAL_SHOP_QUOTE "+JSON.stringify({"dialog":dialog.dialog_text,"wallet":wallet,"map_price":map_price}))
    await order_capture("obsidian_actual_map_quote",dialog)
    await _key(KEY_ENTER,dialog);await _tick(4)
    _check(JOURNAL.owned(scene.story_flags,String(scene.config.id)) and scene.currency_count==wallet-map_price,"actual Enter buys this guide map at its visible quote")
    if failures>0:return
    await _world_interact()
    var quill: Button=dialog.find_child("MapSellerQuill",true,false)
    expression.compile("· ([0-9]+)枚")
    price_match=expression.search(quill.text)
    _check(quill.visible and not quill.disabled and price_match!=null,"visible affordable quill has its actual own quote")
    if failures>0:return
    var quill_price:=int(price_match.get_string(1))
    print("SECOND_ORDER_ACTUAL_QUILL_QUOTE "+JSON.stringify({"text":quill.text,"price":quill_price,"wallet":scene.currency_count}))
    for attempt in 16:
        if quill.has_focus():break
        await _key(KEY_TAB,dialog)
    _check(quill.has_focus(),"actual modal Tab reaches quoted quill")
    if failures>0:return
    await _key(KEY_ENTER,dialog);await _tick(4)
    _check(JOURNAL.has_quill(scene.story_flags) and scene.currency_count==wallet-map_price-quill_price,"actual Enter pays quoted quill cost from earned wallet")
    _check(not SHOP_RUNTIME.owns_tool(scene,"compass") and not SHOP_RUNTIME.shows_position(scene),"no compass or player-position aid is granted with the purchases")
    await _key(KEY_ESCAPE,dialog);await _tick(6)
    await _walk(Vector2(440,2760),"normal approach to actual eastern slag walk mouth")
    if failures>0:return
    await _interact("world_5_4_back","demo_ch04_broken_string_greenhouse",Vector2(7140,752))
    if failures>0:return
    _check(int(scene.inventory_counts.get("lantern_phase",0))==1 and not scene.world_state.data.regions.get("demo_ch05_obsidian_pilgrim_road",{}).get("visited_rooms",{}).is_empty(),"first C4 entry follows the same new game's earned C5 phase and exploration")
    for point in [Vector2(7070,792),Vector2(6740,744),Vector2(6450,788),Vector2(6170,832),Vector2(5710,832),Vector2(5490,794),Vector2(5380,794),Vector2(5110,762)]:
        if not await order_leap(point,35,"real first C4 entry from original eastern slag passage"):return
        if point.x==5490.0:
            if not await order_hold_duel("E14",5490):return
            if not await order_clear():return
    await _world_interact()
    _check(scene.active_save_point_id=="save_late_runback" and scene.player.hp==scene.player.max_hp,"normal dome shrine rest after first C4 entry")
    _check(scene.build_system.serialize().passives.has("stride") and not scene.player.dash_unlocked,"alternate legal equipment persists across the real region change")
    if failures==0:export_checkpoint("actual stride camp -> C5 original guide quoted map/quill purchases -> original C5-C4 slag portal -> first C4 dome shrine")

func order_flying_duel(spawn_id: String="E06",hold_x: float=5340,direction: int=1) -> bool:
    steps+=1
    _release()
    await _tick(3)
    if not await order_walk_only(Vector2(hold_x+10,2098 if spawn_id=="E06" else 928)):return false
    var before_wallet: int=scene.currency_count
    var before_pollen: int=scene.inventory_counts.get("pollen_wax",0)
    var cost: int=int(scene.build_system.selected_skill().get("energy_cost",999))
    scene.player.skill_cast.connect(func(id: String):print("GREENHOUSE_BEE_SKILL ",JSON.stringify({"id":id,"position":str(scene.player.position),"energy":scene.player.energy})))
    var jump_at := -100
    var skill_at := -100
    for frame in 600:
        var bee: Node2D
        for candidate in get_nodes_in_group("enemy"):
            if is_instance_valid(candidate) and candidate.get("spawn_id")==spawn_id and candidate.get("hp")!=null and candidate.hp>0:bee=candidate
        if bee==null:
            _release()
            Input.action_release("skill_1")
            for settle in 120:
                await _tick()
                if scene.player.is_on_floor() and scene.player.attack_timer<=0 and scene.player.hurt_timer<=0:break
            await _recover()
            _check(scene.currency_count==before_wallet+8 and scene.inventory_counts.get("pollen_wax",0)==before_pollen+1,"actual vine bee awards its normal income and material")
            print("GREENHOUSE_VINE_BEE_CLEARED ",scene.player.position)
            return failures==0
        var player: CharacterBody2D=scene.player
        var dx: float=hold_x-player.position.x
        _axis(signf(dx) if absf(dx)>10 else (float(direction) if player.facing!=direction else 0.0))
        if frame-jump_at>=35 and Input.is_action_pressed("jump"):Input.action_release("jump")
        if absf(player.position.y-bee.position.y)>90 and player.is_on_floor() and player.attack_timer<=0 and player.hurt_timer<=0 and not Input.is_action_pressed("jump"):
            Input.action_press("jump")
            jump_at=frame
            await process_frame
        if frame-skill_at>=2 and Input.is_action_pressed("skill_1"):Input.action_release("skill_1")
        if absf(player.position.y-bee.position.y)<80 and absf(player.position.x-bee.position.x)<120 and player.attack_timer<=0 and player.hurt_timer<=0 and player.skill_cooldown<=0 and player.energy>=cost and frames%20>=5:
            Input.action_press("skill_1")
            skill_at=frame
            await process_frame
        await _tick()
        if frame%90==89:print("GREENHOUSE_BEE_DUEL ",JSON.stringify({"player":str(player.position),"bee":str(bee.position),"bee_hp":bee.hp,"hp":player.hp}))
        if deaths>0:break
    _release()
    Input.action_release("skill_1")
    _check(false,"actual vine bee duel did not finish")
    return false

func order_precise_interact(id: String, x: float) -> bool:
    steps+=1
    _release()
    for frame in 240:
        var dx: float=x-scene.player.position.x
        Input.action_release("move_left")
        Input.action_release("move_right")
        if absf(dx)>1:
            Input.action_press("move_right" if dx>0 else "move_left",clampf(absf(dx)/60.0,0.08,1.0))
        await _tick()
        if absf(dx)<2 and absf(scene.player.velocity.x)<8:
            _release()
            await _tick(15)
            var target: Area2D=scene.interaction_target()
            if target!=null and String(target.name)==id:
                print("GREENHOUSE_INTERACTION ",JSON.stringify({"id":id,"position":str(scene.player.position)}))
                await _world_interact()
                _check(not _transition_busy(),"tree heart interaction does not enter the adjacent workshop")
                return failures==0
            print("GREENHOUSE_INTERACTION_PENDING ",str(scene.player.position)," target=",target.name if target!=null else "none")
    _release()
    _check(false,"cannot aim the normal tree heart interaction at "+id)
    return false


func greenhouse_heart() -> void:
    _check(scene.active_save_point_id=="save_late_runback" and not scene.player.thorn_downstrike_unlocked,"continues actual first greenhouse shrine before its original thorn pickup")
    for point in [Vector2(4820,806),Vector2(4590,892),Vector2(4280,928)]:
        if not await order_leap(point,35,"normal dome return into original tree canopy"):return
    if not await order_flying_duel("E08",4280,-1):return
    if not await order_walk_only(Vector2(4060,928)):return
    if not await order_leap(Vector2(3770,882),35,"original canopy western takeoff"):return
    for point in [Vector2(3605,1054),Vector2(3760,1164),Vector2(3560,1274),Vector2(3750,1384),Vector2(3565,1494),Vector2(3315,1632)]:
        if not await order_walk_only(point):return
    if not await order_leap(Vector2(3150,1602),999,"ordinary original tree heart entrance"):return
    if not await order_walk_only(Vector2(3060,1602)):return
    if not await order_clear():return
    if not await order_walk_only(Vector2(2730,1602)):return
    if not await order_precise_interact("save_ch04_lower_loop",2750):return
    if not await order_walk_only(Vector2(2790,1602)):return
    if not await order_precise_interact("col_testimony_04",2770):return
    _check(int(scene.inventory_counts.get("testimony_04",0))==1,"normal F reads and collects the authored fourth testimony")
    if not await order_walk_only(Vector2(2830,1602)):return
    _check(int(scene.inventory_counts.get("thorn_downstrike",0))==1 and scene.player.thorn_downstrike_unlocked,"original automatic physical pickup earns permanent thorn downstrike after C5")
    if not await order_walk_only(Vector2(2730,1602)):return
    if not await order_precise_interact("save_ch04_lower_loop",2750):return
    _check(scene.player.hp==scene.player.max_hp and scene.player.energy==scene.player.max_energy,"actual tree heart shrine refills by normal rest")
    if failures==0:export_checkpoint("actual second-order C4 dome -> original canopy and tree heart -> real fourth testimony/thorn pickups -> normal tree heart rest")

func order_vault_hunter() -> bool:
    steps+=1
    _release()
    await _tick(3)
    var target: Node2D
    for actor in get_nodes_in_group("enemy"):
        if is_instance_valid(actor) and actor.get("spawn_id")=="E12":target=actor
    _check(target!=null,"actual root vault hunter is present")
    if target==null:return false
    var wallet: int=scene.currency_count
    var pollen: int=scene.inventory_counts.get("pollen_wax",0)
    var prior_hp: int=target.hp
    Input.action_press("jump")
    for frame in 600:
        var player: CharacterBody2D=scene.player
        if not is_instance_valid(target) or target.hp<=0:
            _release()
            Input.action_release("aim_down")
            _check(order_vault_hits>0 and order_thorn_actions>0,"actual downstrike damages the root vault hunter")
            _check(scene.currency_count==wallet+8 and scene.inventory_counts.get("pollen_wax",0)==pollen+1,"root vault hunter awards normal income and material")
            await order_settled_recover()
            return failures==0
        var dx: float=target.position.x-player.position.x
        _axis(signf(dx) if absf(dx)>12 else 0)
        if frame>34 and Input.is_action_pressed("jump"):Input.action_release("jump")
        Input.action_press("aim_down")
        if not player.is_on_floor() and player.position.y>target.position.y-125 and player.position.y<target.position.y and player.attack_timer<=0 and player.hurt_timer<=0 and absf(dx)<70:
            Input.action_press("attack")
            attack_pressed_frame=frames
            await process_frame
        await _tick()
        if is_instance_valid(target) and target.hp<prior_hp:
            if order_thorn_actions>0 and player.current_attack_direction.y>0.5:order_vault_hits+=prior_hp-target.hp
            prior_hp=target.hp
            print("GREENHOUSE_VAULT_HUNTER ",JSON.stringify({"hp":target.hp,"player":str(player.position),"direction":str(player.current_attack_direction),"order_thorn_actions":order_thorn_actions,"downstrike_damage":order_vault_hits}))
        if player.is_on_floor() and player.attack_timer<=0 and player.hurt_timer<=0 and frame%45==0:
            Input.action_press("jump")
            await process_frame
        if deaths>0:break
    _release()
    Input.action_release("aim_down")
    _check(false,"actual downstrike vault duel did not finish")
    return false

func order_crown_flyer(spawn_id: String,hold_x: float=NAN) -> bool:
    steps+=1
    _release()
    combat_enabled=false
    var jumped_at: int=-1000
    var doubled:=false
    for frame in 900:
        var foe: Node2D=null
        for actor in get_nodes_in_group("enemy"):
            if is_instance_valid(actor) and actor.spawn_id==spawn_id and actor.hp>0:foe=actor;break
        if foe==null:
            _release();Input.action_release("aim_up");await order_settled_recover();print("CROWN_FLYER_DEFEATED ",spawn_id);return true
        var p: CharacterBody2D=scene.player
        var dx: float=foe.position.x-p.position.x
        if is_finite(hold_x):
            var hold_dx: float=hold_x-p.position.x
            _axis(signf(hold_dx) if absf(hold_dx)>8 else (signf(dx) if p.facing!=signi(dx) else 0))
        else:
            _axis(signf(dx) if absf(dx)>80 or p.facing!=signi(dx) else 0)
        if foe.position.y<p.position.y-75 and p.is_on_floor() and p.hurt_timer<=0 and p.attack_timer<=0 and frame-jumped_at>80:
            Input.action_press("jump");jumped_at=frame;doubled=false;await process_frame
        if frame-jumped_at==17:Input.action_release("jump");await process_frame
        if frame-jumped_at>=20 and frame-jumped_at<40 and not doubled and p.air_jump_available and p.hurt_timer<=0 and p.attack_timer<=0:
            Input.action_press("jump");doubled=true;await process_frame
        if frame-jumped_at==55:Input.action_release("jump")
        var normal_floor_attack: bool=p.is_on_floor() and foe.position.y>=p.position.y-75
        if (normal_floor_attack or frame-jumped_at>=22) and absf(dx)<110 and absf(foe.position.y-p.position.y)<110 and p.hurt_timer<=0 and p.attack_timer<=0:
            _axis(signf(dx))
            if foe.position.y<p.position.y-40:Input.action_press("aim_up")
            else:Input.action_release("aim_up")
            Input.action_press("attack");attack_pressed_frame=frames
            print("SECOND_ORDER_CROWN_REAL_ATTACK ",spawn_id," player=",p.position," foe=",foe.position," up=",Input.is_action_pressed("aim_up"))
        await _tick()
        if frame%90==89:print("SECOND_ORDER_CROWN_FLYER ",JSON.stringify({"id":spawn_id,"player":str(p.position),"velocity":str(p.velocity),"floor":p.is_on_floor(),"wall":p.is_on_wall(),"air_available":p.air_jump_available,"foe":str(foe.position),"foe_hp":foe.hp,"attack":p.attack_timer,"jump":Input.is_action_pressed("jump")}))
        if p.hp<=0:break
    _release();Input.action_release("aim_up");_check(false,"actual crown flyer "+spawn_id+" falls to existing normal double-jump attacks");return false

func order_settled_recover() -> void:
    _release()
    for frame in 90:
        if scene.player.is_on_floor() and scene.player._can_start_action():break
        await _tick()
    await _recover()
func root_crown_lower() -> void:
    _check(scene.active_save_point_id=="save_ch04_lower_loop" and scene.player.thorn_downstrike_unlocked and int(scene.inventory_counts.get("lantern_phase",0))==1,"continues its own earned thorn and earlier C5 phase at the real heart shrine")
    if not await order_walk_only(Vector2(2560,1732)):return
    if not await order_walk_only(Vector2(2730,1856)):return
    if not await order_vault_hunter():return
    if not await order_walk_only(Vector2(2600,1982)):return
    await _world_interact()
    _check(bool(scene.opened_shortcuts.get("ch04_west_spoke_shortcut",false)) and scene.boss_unlocked,"actual F opens original root vault lever after normal combat")
    if failures>0:return
    if not await order_walk_only(Vector2(2400,1982)):return
    await _interact("upgrade_greenhouse_crown_branch_a","demo_ch06_silent_crown_core",Vector2(4615,1540))
    if failures>0:return
    _check(not int(scene.inventory_counts.get("crown_resonance",0))>0,"alternate root-pipe entry has not falsely granted the forecourt resonance")
    order_air_down_target="E03"
    if not await order_leap(Vector2(4400,1580),35,"original root-pipe string shelf beyond the spore chest"):return
    order_air_down_target="";Input.action_release("aim_down")
    if not await order_hold_duel("E03",4400):return
    await order_settled_recover()
    for point in [Vector2(4130,1712)]:
        if not await order_leap(point,20,"normal crown eastern ring from its alternate branch"):return
    if not await order_crown_flyer("E05"):return
    if not await order_walk_only(Vector2(3730,1810)):return
    if not await order_leap(Vector2(3450,1876),20,"normal eastern ring scribe platform"):return
    if not await order_crown_flyer("E06"):return
    if not await order_walk_only(Vector2(3355,1876)):return
    if not await order_leap(Vector2(3130,1930),20,"real jump beyond original ring bell gap"):return
    for point in [Vector2(2850,2080),Vector2(3010,2360),Vector2(2850,2640),Vector2(2700,2900)]:
        if not await order_walk_only(point):return
    if not await order_precise_interact("ch06_silent_crown_core_shortcut_lever",2830):return
    if not await order_precise_interact("save_ch06_lower_loop",2570):return
    _check(scene.active_save_point_id=="save_ch06_lower_loop" and scene.player.hp==scene.player.max_hp,"first actual second-order C6 lower-loop shrine rest")
    if failures==0:export_checkpoint("own fresh C1-C2-C3-C5-C4 thorn -> original phase prerequisite root pipe -> actual C6 lower ring and lever -> normal lower-loop rest")

func crown_map() -> void:
    var original := snapshot()
    _check(String(scene.config.id)=="demo_ch06_silent_crown_core" and scene.active_save_point_id=="save_ch06_lower_loop", "own second-order G resumes at the actual lower-loop shrine")
    _check(scene.currency_count==154 and not JOURNAL.owned(scene.story_flags,String(scene.config.id)), "G keeps earned 154 wallet and has not bought C6 map")
    _check(not scene.player.debug_invulnerable and not SHOP_RUNTIME.shows_position(scene) and not SHOP_RUNTIME.owns_tool(scene,"compass"), "second-order survey retains damage and no position aid")
    if failures>0:return
    if not await order_leap(Vector2(2220,3040),999,"normal drop across the authored clapper to the map keeper"):return
    if not await order_walk_only(Vector2(2220,3040)):return
    await _world_interact()
    var dialog: ConfirmationDialog=scene.get_node("MapPurchaseDialog")
    _check(dialog.visible and not dialog.get_ok_button().disabled,"actual F opens affordable C6 map quote")
    if failures>0:return
    print("SECOND_ORDER_CROWN_DIALOG "+JSON.stringify({"dialog":dialog.dialog_text,"title":dialog.title}))
    await order_capture("second_order_crown_quote_observed",dialog)
    var expression:=RegEx.new();expression.compile("本区底图：([0-9]+)枚")
    var matched:=expression.search(dialog.dialog_text)
    _check(matched!=null,"real sixth-map dialog exposes its price")
    if failures>0:return
    var price:=int(matched.get_string(1))
    _check(price==55,"existing authored sixth map costs 55")
    expression.compile("当前([0-9]+)枚 → 购买后([0-9]+)枚")
    matched=expression.search(dialog.dialog_text)
    _check(matched!=null and int(matched.get_string(1))==int(original.wallet) and int(matched.get_string(2))==int(original.wallet)-price,"visible transaction shows the actual before and after wallet")
    if failures>0:return
    print("SECOND_ORDER_CROWN_MAP_QUOTE "+JSON.stringify({"wallet":scene.currency_count,"price":price,"dialog":dialog.dialog_text}))
    await order_capture("second_order_crown_map_quote",dialog)
    for attempt in 16:
        if dialog.get_ok_button().has_focus():break
        await _key(KEY_TAB,dialog)
    _check(dialog.get_ok_button().has_focus(),"actual Tab moves from default cancel to explicit map confirmation")
    if failures>0:return
    await _key(KEY_ENTER,dialog);await _tick(4)
    _check(JOURNAL.owned(scene.story_flags,String(scene.config.id)) and scene.currency_count==int(original.wallet)-price,"actual Enter pays exactly the visible C6 quote from its own wallet")
    _check(same_json(scene.inventory_counts,original.inventory) and same_json(scene.build_system.serialize(),original.build),"map purchase grants no inventory, ability or build change")
    if dialog.visible:await _key(KEY_ESCAPE,dialog);await _tick(4)
    if failures>0:return
    if not await order_walk_only(Vector2(2270,3040)):return
    if not await order_leap(Vector2(2570,2900),35,"real return jump to the lower-loop shrine after payment"):return
    if not await order_precise_interact("save_ch06_lower_loop",2570):return
    var chart: Dictionary=JOURNAL.region(scene.story_flags,String(scene.config.id))
    _check(scene.active_save_point_id=="save_ch06_lower_loop" and chart.pending.is_empty() and not chart.charted.is_empty(),"normal F rest charts the genuinely purchased C6 map")
    _check(scene.player.hp==scene.player.max_hp and scene.player.energy==scene.player.max_energy and not scene.player.debug_invulnerable,"only the original shrine restores HP and thread")
    _check(not int(scene.inventory_counts.get("crown_resonance",0))>0 and not int(scene.inventory_counts.get("testimony_06",0))>0,"map purchase does not forge resonance or upper testimony")
    print("SECOND_ORDER_CROWN_MAP_CHART "+JSON.stringify({"wallet":scene.currency_count,"charted":chart.charted,"pending":chart.pending}))
    if failures==0:export_checkpoint("own second-order G -> normal clapper crossing -> real keeper F quote and Enter pays 55 -> original lower-loop F rest")

func order_crown_defeated(id: String,_boss: bool,kind: String) -> void:
    order_crown_defeats.append(id)
    print("SECOND_ORDER_CROWN_ENEMY_DEFEATED "+JSON.stringify({"id":id,"kind":kind,"frame":frames,"wallet":scene.currency_count}))

func crown_west() -> void:
    _check(scene.active_save_point_id=="save_ch06_lower_loop" and JOURNAL.owned(scene.story_flags,String(scene.config.id)),"continues its own paid C6 map at the lower shrine")
    _check(not scene.player.bell_guard_unlocked and not scene.player.dash_unlocked,"alternate path has no pre-granted guard or dash")
    if failures>0:return
    if not await order_walk_only(Vector2(2490,2900)):return
    if not await order_leap(Vector2(2260,2794),24,"original first west stair below the overhead slab"):return
    if not await order_walk_only(Vector2(2150,2794)):return
    if not await order_crown_side_up(Vector2(2290,2578),2115):return
    if not await order_clear():return
    if not await order_leap(Vector2(2500,2470),20,"original western stair to the right upper step"):return
    if not await order_walk_only(Vector2(2455,2470)):return
    if not await order_leap(Vector2(2160,2360),20,"original western high walk"):return
    if not await order_clear():return
    if not await order_crown_flyer("E13",2160):return
    if not await order_walk_only(Vector2(2005,2360)):return
    if not await order_leap(Vector2(1750,2252),20,"actual ascent into the obsidian echo"):return
    if not await order_clear():return
    if not await order_walk_only(Vector2(1585,2252)):return
    if not await order_crown_combat_leap(Vector2(1390,2140),"authored obsidian banner foothold","E12"):return
    if not await order_clear():return
    if not await order_walk_only(Vector2(1430,2140)):return
    if not await order_crown_narrow_step():return
    if not await order_walk_only(Vector2(1540,2030)):return
    await order_settled_recover()
    if not await order_leap(Vector2(1260,1916),20,"actual jump over the salt false floor before fighting"):return
    if not await order_crown_salt_punish():return
    if not await order_clear():return
    if not await order_crown_vertical(Vector2(1430,1700)):return
    if not await order_crown_flyer("E10"):return
    if not await order_walk_only(Vector2(1495,1700)):return
    if not await order_leap(Vector2(1770,1590),20,"original salt-to-moss echo ascent"):return
    if not await order_clear():return
    if not await order_leap(Vector2(1965,1400),20,"actual jump to the hidden moss light"):return
    if not await order_precise_interact("save_hidden_upper_respite",1965):return
    _check(scene.world_collected_ids.get("col_branch_echo_moss",false) and scene.player.hp==scene.player.max_hp,"hidden moss reward and shrine are earned by actual movement and F")
    _check(not scene.player.debug_invulnerable and not SHOP_RUNTIME.shows_position(scene),"damage and no position aid remain enabled throughout the west ring")
    var expected: Dictionary=parent_proof.inventory.duplicate(true)
    expected.crown_echo_shard=int(expected.crown_echo_shard)+11
    _check(scene.currency_count==int(parent_proof.wallet)+78 and same_json(scene.inventory_counts,expected),"six actual west kills, original elite bonus and hidden reward reconcile with the paid source")
    _check(order_crown_defeats==["E07","E13","E08","E12","E09","E10"],"the independent west PID observes each actual enemy death once")
    if failures==0:export_checkpoint("own paid H checkpoint -> actual west stair, fights, double jumps and hidden upper moss shrine")

func crown_upper() -> void:
    _check(scene.active_save_point_id=="save_hidden_upper_respite" and int(scene.inventory_counts.get("testimony_06",0))==0,"own western route restores at the hidden moss shrine before the sixth testimony")
    _check(not scene.player.bell_guard_unlocked and not scene.player.dash_unlocked and not int(scene.inventory_counts.get("crown_resonance",0))>0,"upper route inherits only the abilities actually earned on this alternate order")
    if failures>0:return
    if not await order_leap(Vector2(2124,1496),999,"normal descent onto the authored free crown cage"):return
    if not await order_crown_cage():return
    if not await order_walk_only(Vector2(2508,700)):return
    if not await order_precise_interact("col_testimony_06",2508):return
    _check(scene.inventory_counts.get("testimony_06",0)==1,"actual F collects the sixth testimony on the original crown summit")
    if failures>0:return
    if not await order_walk_only(Vector2(2124,700)):return
    if not await order_crown_cage(false):return
    for point in [Vector2(2280,1496),Vector2(2350,2578)]:
        if not await order_walk_only(point):return
    # Production restore resets the ordinary guards. Fight the actual returning
    # shadow rather than assuming the previous PID's death list persists.
    if not await order_crown_flyer("E07",2350):return
    for point in [Vector2(2098,2784),Vector2(2250,2794),Vector2(2375,3040),Vector2(2270,3040)]:
        if not await order_walk_only(point):return
    if not await order_leap(Vector2(2575,2900),35,"actual return jump after earning the summit testimony"):return
    if not await order_precise_interact("save_ch06_lower_loop",2570):return
    if not await order_walk_only(Vector2(3000,3060)):return
    if not await order_clear():return
    if not await order_walk_only(Vector2(2690,3106)):return
    if not await order_precise_interact("save_late_runback",2690):return
    var expected: Dictionary=parent_proof.inventory.duplicate(true)
    expected.testimony_06=1;expected.crown_echo_shard=int(expected.crown_echo_shard)+2
    _check(scene.active_save_point_id=="save_late_runback" and scene.player.hp==scene.player.max_hp and scene.player.energy==scene.player.max_energy,"normal front shrine rest is earned outside the full Boss fight")
    _check(scene.currency_count==int(parent_proof.wallet)+16 and same_json(scene.inventory_counts,expected) and same_json(scene.build_system.serialize(),parent_proof.build),"upper testimony and two actual returning guards are the only earned inventory and wallet changes")
    _check(order_crown_defeats==["E07","E14"] and not scene.boss_spawned and not int(scene.inventory_counts.get("crown_resonance",0))>0,"returning shadow and front guard are defeated; resonance and final Boss remain unearned")
    _check(not scene.player.debug_invulnerable and not SHOP_RUNTIME.shows_position(scene),"damage and absence of position aid remain unchanged at the front shrine")
    if failures==0:export_checkpoint("own west-ring shrine -> normal F cage both directions -> actual summit testimony F -> real lower and front shrine rests after the front guard")

func order_crown_cage(up: bool=true) -> bool:
    steps+=1;_release();await _tick(5)
    var lift: Node2D=null
    for candidate in scene.cave_lifts:
        if String(candidate.name)=="ch06_cave_lift":lift=candidate
    _check(lift!=null and absf(scene.player.position.x-lift.x)<61 and absf(scene.player.position.y-(lift.bottom_y if up else lift.top_y))<8,"normal input stands on the authored crown cage")
    if lift==null or failures>0:return false
    _check(scene.interaction_target()==null,"actual F is available for the original cage fallback")
    if failures>0:return false
    print("SECOND_ORDER_CROWN_CAGE_BEFORE ",JSON.stringify({"up":up,"player":str(scene.player.position),"basket":str(lift.basket.position),"moving":lift.moving}))
    await _world_interact()
    for frame in 240:
        await _tick()
        if not lift.moving and absf(lift.basket.position.y-(lift.top_y if up else lift.bottom_y))<1:
            _check(absf(scene.player.position.y-(lift.top_y if up else lift.bottom_y))<8,"normal F carries the actual rider to the original opposite dock")
            print("SECOND_ORDER_CROWN_CAGE_AFTER ",JSON.stringify({"up":up,"player":str(scene.player.position),"basket":str(lift.basket.position),"moving":lift.moving}))
            return failures==0
    _check(false,"normal F crown cage did not reach the opposite dock");return false

func order_crown_side_up(target: Vector2, outside: float) -> bool:
    steps+=1;_release();await process_frame;await process_frame;_axis(-1)
    Input.action_press("jump");await process_frame
    for frame in 100:
        _axis(-1)
        await _tick()
        if scene.player.position.x<outside:break
    _axis(0)
    for rise in 40:
        if scene.player.velocity.y>-70:break
        await _tick()
    Input.action_release("jump");await _tick(3)
    _check(scene.player.air_jump_available,"earned side ascent still has its real second jump")
    Input.action_press("jump");await process_frame
    var cleared:=false
    var cast_at:=-100
    for frame in 200:
        if scene.player.position.y<target.y-5:cleared=true
        _axis(1 if cleared and scene.player.position.x<target.x-8 else 0)
        if frames-cast_at>=2:Input.action_release("skill_1")
        for foe in get_nodes_in_group("enemy"):
            if not is_instance_valid(foe) or foe.spawn_id!="E07" or foe.hp<=0:continue
            if absf(foe.position.x-scene.player.position.x)<170 and absf(foe.position.y-scene.player.position.y)<100 and scene.player._can_start_action() and scene.player.skill_cooldown<=0 and scene.player.energy>=25:
                Input.action_press("skill_1");cast_at=frames
                print("SECOND_ORDER_CROWN_STAIR_REAL_CLEAVE ",scene.player.position," foe=",foe.position," energy=",scene.player.energy)
        await _tick()
        if frame%24==0:print("SECOND_ORDER_CROWN_SIDE ",JSON.stringify({"frame":frame,"position":str(scene.player.position),"floor":scene.player.is_on_floor(),"velocity":str(scene.player.velocity),"hp":scene.player.hp,"cleared":cleared}))
        if frame==24:Input.action_release("jump")
        if scene.player.is_on_floor() and absf(scene.player.position.x-target.x)<20 and absf(scene.player.position.y-target.y)<8:
            _release();Input.action_release("skill_1");print("CROWN_SIDE_ASCENT reached ",scene.player.position);return true
        if scene.player.position.x>target.x-10:_axis(0)
    _release();Input.action_release("skill_1");_check(false,"normal outside second jump blocked at "+str(scene.player.position));return false

func order_crown_narrow_step() -> bool:
    steps+=1;_release();await process_frame;await process_frame
    _axis(1);Input.action_press("jump");await process_frame
    var second:=false
    var first_released:=false
    for frame in 240:
        var p: CharacterBody2D=scene.player
        _axis(1 if p.position.x<1590 else 0)
        if not first_released and p.velocity.y>=0:
            Input.action_release("jump");first_released=true;await process_frame
        if first_released and not second and p.position.x>1497 and p.position.x<1503 and p.air_jump_available and not p.is_on_wall():
            Input.action_press("jump");second=true;print("CROWN_OBSIDIAN_SECOND ",p.position);await process_frame
        if second and p.velocity.y>=0:Input.action_release("jump")
        await _tick()
        if p.is_on_floor() and absf(p.position.x-1600)<20 and absf(p.position.y-2030)<8:
            _release();print("CROWN_OBSIDIAN_STEP reached ",p.position);return true
        if frame%12==0:print("CROWN_OBSIDIAN_STEP ",JSON.stringify({"frame":frame,"p":str(p.position),"v":str(p.velocity),"second":second,"wall":p.is_on_wall()}))
    _release();_check(false,"normal obsidian outflow step blocked at "+str(scene.player.position));return false

func order_crown_vertical(target: Vector2) -> bool:
    steps+=1;_release();var cast_at := -100
    await process_frame;await process_frame
    Input.action_press("jump");await process_frame
    for rise in 45:
        await _tick()
        if scene.player.velocity.y>-70:break
    Input.action_release("jump");await _tick(3)
    Input.action_press("jump");await process_frame
    for frame in 220:
        var p: CharacterBody2D=scene.player
        if frames-cast_at>=2:Input.action_release("skill_1")
        _axis(signf(target.x-p.position.x) if absf(target.x-p.position.x)>8 else 0)
        if frame==35:Input.action_release("jump")
        for foe in get_nodes_in_group("enemy"):
            if not is_instance_valid(foe) or foe.spawn_id!="E10" or foe.hp<=0:continue
            if absf(foe.position.x-p.position.x)<145 and absf(foe.position.y-p.position.y)<115 and p.attack_timer<=0 and p.hurt_timer<=0:
                if p.skill_cooldown<=0 and p.energy>=25:
                    Input.action_press("skill_1");cast_at=frames;print("CROWN_ASCENDING_REAL_CLEAVE ",p.position," foe=",foe.position);await process_frame
                elif frames%12==0:
                    Input.action_press("attack");attack_pressed_frame=frames
        await _tick()
        if p.is_on_floor() and absf(target.x-p.position.x)<20 and absf(target.y-p.position.y)<8:
            _release();Input.action_release("skill_1");print("CROWN_VERTICAL_DOUBLE reached ",p.position);return true
    _release();Input.action_release("skill_1");_check(false,"actual vertical double-up blocked at "+str(scene.player.position));return false

func order_crown_salt_punish() -> bool:
    steps+=1;_release();combat_enabled=false
    var cast_at:=-100
    for frame in 360:
        var foe: Node2D=null
        for actor in get_nodes_in_group("enemy"):
            if is_instance_valid(actor) and actor.spawn_id=="E09" and actor.hp>0:foe=actor;break
        if foe==null:
            _release();Input.action_release("skill_1");print("SECOND_ORDER_CROWN_SALT_DEFEATED");return true
        var p: CharacterBody2D=scene.player
        var kind: String=String(foe.active_attack.get("type",""))
        var punish: bool=(foe.state=="windup" and kind!="guard" and foe.state_timer>0.25) or foe.state=="recover" or foe.state=="patrol"
        var facing:=signi(foe.position.x-p.position.x)
        _axis(facing if p.facing!=facing else 0)
        if frames-cast_at>=2:Input.action_release("skill_1")
        if punish and absf(foe.position.x-p.position.x)<150 and p._can_start_action():
            if p.skill_cooldown<=0 and p.energy>=25:
                Input.action_press("skill_1");cast_at=frames;await process_frame
            elif frames%20==0:
                Input.action_press("attack");attack_pressed_frame=frames
        if frame%20==0:print("SECOND_ORDER_CROWN_SALT ",JSON.stringify({"frame":frame,"player":str(p.position),"hp":p.hp,"energy":p.energy,"foe":str(foe.position),"foe_hp":foe.hp,"state":foe.state,"kind":kind}))
        await _tick()
        if p.hp<=0:break
    _release();Input.action_release("skill_1");_check(false,"actual salt edge punish did not finish");return false

func order_crown_combat_leap(target: Vector2,label: String,foe_id: String) -> bool:
    steps+=1;_release();await _tick(3)
    for settle in 120:
        if scene.player.is_on_floor() and scene.player._can_start_action():break
        await _tick()
    Input.action_press("jump");await process_frame
    var cast_at:=-100
    var defeated:=false
    for frame in 180:
        var p: CharacterBody2D=scene.player
        var foe: Node2D=null
        for candidate in get_nodes_in_group("enemy"):
            if is_instance_valid(candidate) and candidate.spawn_id==foe_id and candidate.hp>0:foe=candidate;break
        if foe==null:defeated=true;break
        _axis(signf(target.x-p.position.x) if absf(target.x-p.position.x)>8 and p.attack_timer<=0 else 0)
        if frames-cast_at>=2:Input.action_release("skill_1")
        if foe!=null and absf(foe.position.x-p.position.x)<175 and absf(foe.position.y-p.position.y)<110 and p._can_start_action() and p.skill_cooldown<=0 and p.energy>=25 and frames-cast_at>12:
            Input.action_press("skill_1");cast_at=frames
            print("SECOND_ORDER_CROWN_TRANSIT_CLEAVE ",foe_id," player=",p.position," foe=",foe.position," energy=",p.energy)
        await _tick()
        if p.hp<=0:break
    _release();Input.action_release("skill_1")
    _check(defeated,"real transit cleave defeated "+foe_id)
    if not defeated:return false
    # Air-cleave has its own recovery. Regroup on the actual camp platform
    # before beginning a fresh jump, rather than pressing jump into its wall.
    for settle in 120:
        if scene.player._can_start_action():break
        await _tick()
    if not await order_walk_only(Vector2(1585,2252)):return false
    return await order_leap(target,20,label)
