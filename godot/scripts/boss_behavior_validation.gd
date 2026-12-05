extends SceneTree
const BRAIN = preload("res://scripts/boss_behavior_brain.gd")
const ART = preload("res://scripts/hand_drawn_assets.gd")
const RETIRE = preload("res://scripts/audio_retirement.gd")
const ACTION = preload("res://scripts/boss_behavior_action.gd")
const AUDIO = preload("res://scripts/enemy_combat_audio.gd")
const DIRECTOR = preload("res://scripts/audio_director.gd")
const SKILL = preload("res://scripts/boss_skill_art.gd")
const BOSS_STYLE = preload("res://scripts/boss_combat_style.gd")
const ENEMY_ACTOR = preload("res://scripts/enemy_actor.gd")
var checks := 0
var failures := 0

class NativeSoundBoss extends "res://scripts/enemy_actor.gd":
    # Exercise the same voice/cache ownership with the runner's Dummy audio
    # driver, including when this suite runs without a display server.
    func _should_play_sfx() -> bool:return true

class Terrain extends Node:
    func floor_height(_x: float, _y: float, _depth: float) -> float:return 340.0
class Stage extends Node2D:
    var chapter_terrain: Node
class Target extends CharacterBody2D:
    var ui_input_locked := false
    var attack_timer := 0.0
    var heal_timer := 0.0
    var dash_timer := 0.0
    var current_attack := "attack_1"
    var current_attack_direction := Vector2.LEFT
    var facing := -1
    var probe_hits: Array = []
    func take_damage(amount: int, _from: Vector2, blockable: bool = true) -> bool:
        probe_hits.append([amount, blockable])
        return true

func _initialize() -> void:call_deferred("run")
func check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        push_error("BOSS_BEHAVIOR: " + label)

func run() -> void:
    var stage := Stage.new()
    stage.chapter_terrain = Terrain.new()
    stage.add_child(stage.chapter_terrain)
    root.add_child(stage)
    var target := Target.new()
    target.position = Vector2(620,300)
    target.add_to_group("player")
    stage.add_child(target)
    var signatures := {}
    var report: Array = []
    var debugger: Node = root.get_node("BeehaveGlobalDebugger")
    for kind: String in BRAIN.catalog.bosses:
        target.position=Vector2(620,300)
        target.velocity=Vector2.ZERO
        target.heal_timer=0.0
        target.attack_timer=0.0
        var actor := NativeSoundBoss.new()
        actor.configure({"id":"behavior_"+kind,"kind":kind,"hp":9999},"",true)
        actor.position = Vector2(500,300)
        stage.add_child(actor)
        actor.set_physics_process(false)
        actor.arena_min_x = 100
        actor.arena_max_x = 1100
        var brain: Node = actor.boss_brain
        check(brain != null and brain.tree is BeehaveTree,kind+" uses real Beehave")
        check(not brain.tree.is_physics_processing() and not brain.tree.is_processing(),kind+" has only the actor's gated clock")
        check(debugger._registered_trees.has(brain.tree.get_instance_id()),kind+" debugger registers")
        var branch_names: Array = []
        for branch: Dictionary in brain.kit.branches:branch_names.append(branch.id)
        signatures[JSON.stringify(branch_names)] = true

        # Actual production asset bindings, not just file existence counts.
        var manifest := ART.manifest(actor.asset_path)
        var expanded := String(manifest.get("generation_record","")) == "motion_v8_generation.json"
        check(expanded or actor.asset_path.ends_with("boss_behavior_manifest.json"),kind+" production/prewarm select defensive atlas")
        for name in ["backstep","ready_guard","ready_settle"]:
            check(actor.animated_sprite.sprite_frames.has_animation(name),kind+"/"+name+" is authored")
            var expected: int = 12 if name == "backstep" else 6
            if expanded:expected*=2
            check(actor.animated_sprite.sprite_frames.get_frame_count(name)==expected,kind+"/"+name+" source poses")
        for move: Dictionary in actor.ai_commands:
            check(SKILL.matches(actor,move),kind+"/"+move.id+" has painted warning/execution data")
            var family := AUDIO.release_family(kind,actor.locomotion,move)
            check(ResourceLoader.exists(AUDIO.path(family,1)),kind+"/"+move.id+" has release sound")
            check(ResourceLoader.exists(AUDIO.path(AUDIO.preparation_family(family),1)),kind+"/"+move.id+" has preparation sound")

        # No reaction to a newly exposed action before the configured delay.
        actor.last_player_command = "heal"
        brain.observe(.01,target)
        check(brain.sensed.is_empty(),kind+" cannot instantly read healing")
        brain.observe(float(brain.kit.reaction_seconds)-.02,target)
        check(brain.sensed.is_empty(),kind+" waits full reaction delay")
        brain.observe(.03,target)
        check(brain.sensed.get("action")=="heal",kind+" delayed observation becomes available")
        actor.last_player_command = "jump"
        brain.observe(.01,target)
        check(brain.sensed.get("action")=="heal",kind+" keeps the old observation until the new one matures")

        # Repeats and starvation with every move eligible; phase/range/cooldown
        # restrictions must still win over starvation protection.
        actor.battle_phase = 2
        var ids: Array = []
        for move: Dictionary in actor.ai_commands:ids.append(move.id)
        var tally := {}
        for i in 40:
            actor.cooldowns.clear()
            var move: Dictionary = brain.select_command(ids)
            check(not move.is_empty(),kind+" selection remains live")
            if move.is_empty():break
            brain.record_attack(move)
            tally[move.id] = int(tally.get(move.id,0))+1
            if brain.history.size()>=3:
                check(not (brain.history[-1]==brain.history[-2] and brain.history[-2]==brain.history[-3]),kind+" caps consecutive repeats with alternatives")
        check(tally.size()==4,kind+" gives all eligible moves an opportunity")
        actor.battle_phase=1
        for move: Dictionary in actor.ai_commands:
            actor.cooldowns[move.id]=10.0
            brain.neglected[move.id]=100
        check(brain.select_command(ids).is_empty(),kind+" memory never bypasses cooldowns")
        actor.cooldowns.clear()
        for move: Dictionary in brain.eligible_commands():check(int(move.get("phase",1))==1,kind+" memory respects phase locks")
        target.position.x=1500
        brain.sensed={"position":target.position,"action":"heal"}
        check(brain.select_command(ids).is_empty(),kind+" memory respects range")

        # Backstep faces the target and arena bounds remain authoritative.
        target.position=Vector2(620,300)
        brain.sensed={"position":target.position,"action":"idle"}
        actor.position=Vector2(500,300)
        brain.target=target
        brain.perform_stance("backstep",.1)
        check(actor.position.x<500 and actor.direction==1,kind+" backsteps while facing the player")
        actor.position.x=100
        brain.perform_stance("backstep",.1)
        check(actor.position.x>=100,kind+" cannot backstep through arena wall")

        # The leaf owns all recovery. A hit cannot replace an ongoing Boss pose.
        actor.reset_for_respawn()
        actor.position=Vector2(500,300)
        brain.target=target
        brain.sensed={"position":target.position,"action":"idle"}
        var leaf := ACTION.new()
        leaf.specification={"moves":ids}
        leaf.before_run(actor,brain.tree.blackboard)
        check(leaf.tick(actor,brain.tree.blackboard)==BeehaveNode.RUNNING,kind+" attack leaf starts executor")
        var serial: int=actor.attack_execution_serial
        var pose: String=actor.animated_sprite.animation
        actor.take_hit(1,-1)
        check(String(actor.animated_sprite.animation)==pose,kind+" nonlethal hit keeps committed attack pose")
        actor._update_windup(float(actor.active_attack.windup)+.001)
        actor._update_active(float(actor.active_attack.active)+.001)
        check(actor.state=="recover",kind+" enters real authored recovery")
        check(leaf.tick(actor,brain.tree.blackboard)==BeehaveNode.RUNNING,kind+" no follow-up during recovery")
        actor._update_recover(float(actor.state_timer)-.01)
        check(actor.attack_completed_serial!=serial,kind+" recovery cannot complete early")
        # Disable autonomous branch selection for this exact manual deadline.
        var commands: Array=actor.ai_commands
        actor.ai_commands=[]
        actor._update_recover(.02)
        check(actor.attack_completed_serial==serial,kind+" completion serial follows full recovery")
        check(leaf.tick(actor,brain.tree.blackboard)==BeehaveNode.SUCCESS,kind+" leaf completes only after executor")
        actor.ai_commands=commands
        leaf.before_run(actor,brain.tree.blackboard)
        check(leaf.tick(actor,brain.tree.blackboard)==BeehaveNode.RUNNING,kind+" can begin another action")
        actor.reset_for_respawn()
        check(leaf.tick(actor,brain.tree.blackboard)==BeehaveNode.FAILURE,kind+" stale action cannot continue after respawn")
        leaf.free()

        # Live actor -> tree -> executor, with changing player decisions.
        actor.reset_for_respawn()
        actor.position=Vector2(500,300)
        var used := {}
        var branches := {}
        var starts := 0
        var previous_serial: int=actor.attack_execution_serial
        for frame in 4200:
            var mode := (frame/360)%4
            target.position=Vector2(clampf(actor.position.x+([120,310,420,160][mode]),110,1080),300)
            target.velocity=Vector2(0,-160 if mode==1 else 0)
            target.heal_timer=.8 if mode==2 else 0.0
            target.attack_timer=.2 if mode==3 else 0.0
            if frame==2100:actor.hp=4000
            actor._physics_process(1.0/60)
            if not brain.last_branch.is_empty():branches[brain.last_branch]=true
            if actor.attack_execution_serial!=previous_serial:
                starts+=1
                used[actor.last_attack_id]=true
                previous_serial=actor.attack_execution_serial
                check(float(actor.active_attack.get("windup",0))>=.55,kind+" autonomous attack retains full warning")
            if frame%120==0:await process_frame
        check(starts>=12,kind+" live AI stays active through both phases")
        check(used.size()==4,kind+" live AI reaches all four skills")
        check(branches.size()>=3,kind+" live AI changes tactical branches")
        var clock_before: float=brain.clock
        var serial_before: int=actor.attack_execution_serial
        target.ui_input_locked=true
        actor._physics_process(.5)
        check(brain.clock==clock_before and actor.attack_execution_serial==serial_before,kind+" UI pause freezes the entire decision clock")
        target.ui_input_locked=false
        actor.set_meta("world_residency_active",false)
        actor._physics_process(.5)
        check(brain.clock==clock_before,kind+" unloaded residency freezes sensing")
        actor.remove_meta("world_residency_active")
        actor.reset_for_respawn()
        check(brain.history.is_empty() and brain.sensed.is_empty() and brain.tree.status==-1,kind+" respawn clears plan/memory/tree status")
        # Mid-vault Phase 2 transition must land the boss back on the arena floor.
        actor.battle_phase=1
        actor.max_hp=10000
        actor.hp=4900
        actor.state="active"
        actor.active_attack={"id":"vault_phase_test","type":"vault","active":0.4}
        actor.attack_start_position=Vector2(500,300)
        actor.position=Vector2(500,180)
        actor._physics_process(1.0/60)
        check(actor.battle_phase==2 and actor.state=="patrol" and absf(actor.position.y-300.0)<=1.0,kind+" phase 2 mid-vault lands cleanly on the floor")
        actor.reset_for_respawn()
        report.append({"kind":kind,"attacks":starts,"skills":used.size(),"branches":branches.keys()})
        var tree_id: int=brain.tree.get_instance_id()
        RETIRE.retire_tree(actor)
        actor.queue_free()
        await process_frame
        await process_frame
        check(not debugger._registered_trees.has(tree_id),kind+" removal unregisters debugger references")
    check(signatures.size()==6,"each Boss owns a distinct tactical graph")
    check_shears_landing(stage,target)
    check_moss_pulse_recovery(stage,target)
    check_moss_phase_opening(stage,target)
    check_archive_thrust_settle(stage,target)
    check_crown_cleave_settle(stage,target)
    check_bishop_grounded_settle(stage,target)
    check_bride_low_skim(stage,target)
    check_phase_two_openings(stage,target)
    check_phase_two_openings_airborne_and_far(stage,target)
    check_shears_bounds_and_thread(stage,target)
    check_boss_ground_pattern_bounds(stage,target)
    check_boss_stagger_and_guard_counter(stage,target)
    check_phase_transition_protection(stage,target)
    check_unblockable_presentation_cleanup(stage)
    check_phase_two_tempo_and_cues(stage,target)
    check_bishop_arena_bounds(stage,target)
    check_crown_gate_fallback()
    await check_bride_mirror_blink(stage,target)
    await check_shared_blink_landing(stage,target)
    RETIRE.retire_tree(stage)
    stage.queue_free()
    await process_frame
    await process_frame
    check(RETIRE.observed>0,"Boss actions exercise actual native playback")
    check(not DIRECTOR._stream_cache.is_empty(),"Boss actions exercise decoded stream caching")
    # Session caches deliberately outlive actors. Release this fixture's final
    # strong stream owner before checking AudioServer playback retirement.
    DIRECTOR._stream_cache.clear()
    check(await RETIRE.drain(self),"all test audio retires")
    print("BOSS_BEHAVIOR_REPORT "+JSON.stringify(report))
    print("BOSS_BEHAVIOR checks=%d failures=%d" % [checks,failures])
    quit(0 if failures==0 else 1)

func check_shears_landing(stage: Stage, target: Target) -> void:
    var actor := NativeSoundBoss.new()
    actor.configure({"id":"landing_shears","kind":"sunken_hammer_smith","hp":26},"",true)
    actor.position=Vector2(680,300)
    stage.add_child(actor)
    actor.set_physics_process(false)
    actor.arena_min_x=170
    actor.arena_max_x=1080
    actor.battle_phase=2
    actor.direction=-1
    actor._set_sprite_flip(true)
    target.position=Vector2(830,300)
    target.velocity=Vector2.ZERO
    var move: Dictionary={}
    for command: Dictionary in actor.ai_commands:
        if command.id=="boss_shears_turn":move=command
    check(not move.is_empty(),"Scissor Apostle has its real phase-two vault")
    if move.is_empty():return
    actor._begin_attack(move)
    actor._update_windup(float(move.windup)+.01)
    var active_ticks:=0
    var committed:=true
    while actor.state=="active" and active_ticks<60:
        actor._update_active(1.0/60.0)
        active_ticks+=1
        committed=committed and actor.attack_direction==-1
    check(active_ticks==48 and committed and absf(actor.position.y-300.0)<.05,"vault keeps the committed direction and all 48 active ticks, then actually lands")
    var reface_tick:=-1
    var recovery_ticks:=0
    var ready_settle:=false
    while actor.state=="recover" and recovery_ticks<90:
        actor._update_recover(1.0/60.0)
        recovery_ticks+=1
        if actor.direction==1 and actor.state=="recover" and reface_tick<0:
            reface_tick=recovery_ticks
            ready_settle=actor.animated_sprite.animation==&"ready_settle" and not actor.animated_sprite.flip_h
            check(actor.attack_direction==-1,"grounded reorientation does not retarget the completed attack")
    check(reface_tick>=19 and reface_tick<=22 and ready_settle,"a clearly crossed player gets the grounded ready pose after the plant, not frozen old facing")
    check(recovery_ticks>=47 and recovery_ticks<=51 and recovery_ticks>reface_tick+26,"shorter recovery retains a committed post-landing punish window")
    print("SHEARS_LANDING_TEST ",JSON.stringify({"active_ticks":active_ticks,"reface_tick":reface_tick,"recovery_ticks":recovery_ticks,"ready":ready_settle}))
    RETIRE.retire_tree(actor)
    actor.queue_free()

func check_moss_pulse_recovery(stage: Stage, target: Target) -> void:
    var actor := NativeSoundBoss.new()
    actor.configure({"id":"moss_pulse_recovery","kind":"rust_crown_guardian","hp":22},"",true)
    actor.position=Vector2(610,300)
    stage.add_child(actor)
    actor.set_physics_process(false)
    actor.arena_min_x=100; actor.arena_max_x=1100
    var move: Dictionary={}
    for command: Dictionary in actor.ai_commands:
        if command.id=="boss_moss_stamp":move=command
    check(not move.is_empty() and is_equal_approx(float(move.get("recover",0.0)),.95),"Moss stamp retains its intended punish time")
    if move.is_empty():
        actor.queue_free()
        return
    actor.direction=-1
    target.position=Vector2(760,340)
    actor._begin_attack(move)
    actor._update_windup(float(move.windup)+.01)
    var projectiles: Array=[]
    for wave in get_nodes_in_group("hostile_attack"):
        if is_instance_valid(wave) and wave.get("effect_kind")=="wave" and actor.owned_attack_effects.has(wave):
            projectiles.append(wave)
    check(projectiles.size()==2 and projectiles[0].velocity.x<0.0 and projectiles[1].velocity.x>0.0,
        "both original Moss waves emit east and west")
    var velocities:Array=projectiles.map(func(wave): return wave.velocity)
    for i in 18:actor._update_active(1.0/60.0)
    if actor.state=="active":actor._update_active(1.0/60.0)
    var recovery_ticks:=0
    var turn_tick:=-1
    while actor.state=="recover" and recovery_ticks<60:
        actor._update_recover(1.0/60.0)
        recovery_ticks+=1
        if actor.state=="recover" and turn_tick<0 and actor.direction==1:
            turn_tick=recovery_ticks
            check(actor.attack_direction==-1 and actor.animated_sprite.animation==&"ready_settle",
                "the boss uses authored planted stance without modifying pulse lock")
    check(turn_tick>=19 and turn_tick<=22,"crossed target gets a deliberate facing after the heavy plant")
    check(recovery_ticks>=57 and recovery_ticks<=58 and velocities==projectiles.map(func(wave): return wave.velocity),
        "full Moss recovery and both originally released velocities stay unchanged")
    RETIRE.retire_tree(actor)
    actor.queue_free()

func check_moss_phase_opening(stage: Stage, target: Target) -> void:
    var actor := NativeSoundBoss.new()
    actor.configure({"id":"moss_phase_opener","kind":"rust_crown_guardian","hp":22},"",true)
    actor.position=Vector2(500,300)
    stage.add_child(actor)
    actor.set_physics_process(false)
    actor.arena_min_x=100; actor.arena_max_x=1100
    target.position=Vector2(650,340)
    target.velocity=Vector2.ZERO
    target.attack_timer=0.0
    target.heal_timer=0.0
    var brain: Node = actor.boss_brain
    brain.target=target
    brain.sensed={"position":target.position,"action":"idle"}
    check(not brain.intent_allowed("root_crown_opening"),"Moss root opener remains locked in Phase 1")
    var before: int=actor.attack_execution_serial
    for i in 180:
        actor._physics_process(1.0/60.0)
        if actor.attack_execution_serial!=before:break
    check(actor.battle_phase==1 and actor.attack_execution_serial==before+1 and actor.state=="windup",
        "Moss Matron commits a real Phase 1 attack before crossing the threshold")
    before=actor.attack_execution_serial
    actor.hp=11
    for i in 180:
        actor._physics_process(1.0/60.0)
        if actor.attack_execution_serial!=before:break
    check(actor.battle_phase==2 and actor.attack_execution_serial==before+1 and actor.last_attack_id=="boss_moss_roots",
        "first eligible Phase 2 attack puts actual roots in front of a close grounded player")
    check(actor.state=="windup" and is_equal_approx(float(actor.active_attack.get("warning",0.0)),.55) and not brain.intent_allowed("root_crown_opening"),
        "roots keep the authored warning and the opener does not repeat")
    # Let the active attack finish out of reach, without respawning or altering cooldowns.
    target.position.y=actor.position.y-260
    for i in 480:actor._physics_process(1.0/60.0)
    check(actor.battle_phase==2 and brain.attack_count==0 and actor.attack_execution_serial==before+1,
        "real vertical disengagement clears tactical memory without starting a new encounter")
    target.position=actor.position+Vector2(100,0)
    brain.target=target
    brain.sensed={"position":target.position,"action":"idle"}
    check(not brain.select_command(["boss_moss_roots"]).is_empty() and not brain.intent_allowed("root_crown_opening"),
        "re-entry cannot reserve the forced opener again even when roots are legal")
    for i in 180:
        actor._physics_process(1.0/60.0)
        if actor.attack_execution_serial>before+1:break
    check(actor.attack_execution_serial==before+2 and brain.last_branch!="root_crown_opening",
        "the first actual re-engagement attack comes from the ordinary graph")
    actor.reset_for_respawn()
    actor.battle_phase=2
    actor.cooldowns["boss_moss_roots"]=3.0
    brain.target=target
    brain.sensed={"position":target.position,"action":"idle"}
    check(not brain.intent_allowed("root_crown_opening"),"the Phase 2 opener honors cooldown")
    actor.cooldowns.clear()
    # Refresh evaluation after changing the test clock's cooldown in the same frame.
    brain.reset_plan(false)
    brain.target=target
    brain.sensed={"position":target.position,"action":"idle"}
    check(brain.intent_allowed("root_crown_opening"),"a new encounter can open Phase 2 again")
    RETIRE.retire_tree(actor)
    actor.queue_free()

func check_archive_thrust_settle(stage: Stage, target: Target) -> void:
    var actor := NativeSoundBoss.new()
    actor.configure({"id":"archive_thrust_observation","kind":"saltwhite_contract_judge","hp":22},"",true)
    actor.position=Vector2(630,300)
    stage.add_child(actor)
    actor.set_physics_process(false)
    actor.arena_min_x=100; actor.arena_max_x=1100
    var move:Dictionary={}
    for command:Dictionary in actor.ai_commands:
        if command.id=="boss_mantis_lunge":move=command
    check(not move.is_empty() and is_equal_approx(float(move.get("recover",0.0)),.82),"archive thrust keeps the full authored punish window")
    if move.is_empty():actor.queue_free();return
    target.position=Vector2(815,340)
    actor.direction=-1
    actor._begin_attack(move)
    actor._update_windup(float(move.windup)+.01)
    var active_ticks:=0
    while actor.state=="active" and active_ticks<25:
        actor._update_active(1.0/60.0)
        active_ticks+=1
    check(active_ticks==21 and actor.attack_direction==-1,"archive blade preserves its committed 21 active ticks")
    var turns:=0
    var reface_frame:=-1
    var recover_frames:=0
    while actor.state=="recover" and recover_frames<55:
        actor._update_recover(1.0/60.0)
        recover_frames+=1
        if actor.state=="recover" and actor.direction==1 and reface_frame<0:
            reface_frame=recover_frames
            turns+=1
            check(actor.attack_direction==-1 and actor.animated_sprite.animation==&"ready_settle" and absf(actor.recovery_velocity_x)<3.0,
                "blade stays committed and guard reface happens after deliberate braking")
    check(turns==1 and reface_frame>=17 and reface_frame<=21,"visibly responds exactly once after clearly crossed")
    check(recover_frames>=49 and recover_frames<=51,"thrust does not start another threat before full recovery")
    RETIRE.retire_tree(actor)
    actor.queue_free()

func check_crown_cleave_settle(stage: Stage, target: Target) -> void:
    var actor := NativeSoundBoss.new()
    actor.configure({"id":"crown_cleave_observation","kind":"silent_crown_core","hp":28},"",true)
    actor.position=Vector2(630,300)
    stage.add_child(actor)
    actor.set_physics_process(false)
    actor.arena_min_x=100; actor.arena_max_x=1100
    var move:Dictionary={}
    var returning:Dictionary={}
    for command:Dictionary in actor.ai_commands:
        if command.id=="boss_key_cleave":move=command
        if command.id=="boss_key_return":returning=command
    check(not move.is_empty() and is_equal_approx(float(move.get("recover",0.0)),1.04),"Crown cleave retains its full authored punish window")
    check(bool(returning.get("returning",false)) and not returning.has("face_after_plant"),"returning key cast keeps its original stance")
    if move.is_empty():actor.queue_free();return
    target.position=Vector2(515,340)
    actor.direction=-1
    actor._begin_attack(move)
    actor._update_windup(float(move.windup)+.01)
    target.position=Vector2(754,340)
    var active_ticks:=0
    var kept_lock:=true
    while actor.state=="active" and active_ticks<25:
        actor._update_active(1.0/60.0)
        active_ticks+=1
        kept_lock=kept_lock and actor.attack_direction==-1 and actor.direction==-1
    print("CROWN_CLEAVE_PHASES ",JSON.stringify({"active":active_ticks,"locked":kept_lock}))
    check(active_ticks>=18 and active_ticks<=19 and kept_lock,"Crown cleave holds its original active duration and facing after a real cross")
    var reface_frame:=-1
    var recover_frames:=0
    while actor.state=="recover" and recover_frames<70:
        actor._update_recover(1.0/60.0)
        recover_frames+=1
        if actor.state=="recover" and actor.direction==1 and reface_frame<0:
            reface_frame=recover_frames
            check(actor.attack_direction==-1 and actor.animated_sprite.animation==&"ready_settle","Crown cleave uses a planted pose without re-aiming")
            # A second player crossing must not make a spent attack flap.
            target.position=Vector2(515,340)
        if reface_frame>0 and actor.state=="recover":
            kept_lock=kept_lock and actor.direction==1 and actor.attack_direction==-1
    check(kept_lock and reface_frame>=19 and reface_frame<=22,"Crown cleave refaces once after follow-through")
    check(recover_frames==63,"Crown cleave cannot start another attack before full recovery")
    RETIRE.retire_tree(actor)
    actor.queue_free()

func check_bishop_grounded_settle(stage: Stage, target: Target) -> void:
    for attack_id: String in ["boss_bishop_staff","boss_bishop_roots"]:
        var actor:=NativeSoundBoss.new()
        actor.configure({"id":"bishop_settle_"+attack_id,"kind":"broken_string_gardener","hp":22},"",true)
        actor.position=Vector2(630,300)
        stage.add_child(actor)
        actor.set_physics_process(false)
        actor.arena_min_x=100; actor.arena_max_x=1100
        var move:Dictionary={}
        for command:Dictionary in actor.ai_commands:
            if command.id==attack_id:move=command
            if command.id in ["boss_bishop_seeds","boss_bishop_cage"]:
                check(not command.has("face_after_plant"),String(command.id)+" keeps its original casting settle")
        var staff:=attack_id=="boss_bishop_staff"
        check(not move.is_empty() and is_equal_approx(float(move.get("recover",0.0)),0.96 if staff else 1.16)
            and is_equal_approx(float(move.get("active",0.0)),0.28)
            and is_equal_approx(float(move.get("windup",0.0)),0.88 if staff else 1.0)
            and is_equal_approx(float(move.get("cooldown",0.0)),3.3 if staff else 4.5),attack_id+" keeps authored attack timings")
        if move.is_empty():actor.queue_free();continue
        target.position=Vector2(515,340)
        actor.direction=-1
        actor._begin_attack(move)
        actor._update_windup(float(move.windup)+.01)
        target.position=Vector2(745,340)
        var active_frames:=0
        var lock_preserved:=true
        while actor.state=="active" and active_frames<25:
            actor._update_active(1.0/60.0)
            active_frames+=1
            lock_preserved=lock_preserved and actor.direction==-1 and actor.attack_direction==-1
        check(active_frames>=17 and active_frames<=18 and lock_preserved,attack_id+" cannot turn during the committed hit")
        var original_effects: Dictionary={}
        for effect in get_nodes_in_group("hostile_attack"):
            if is_instance_valid(effect) and effect.owner_actor==actor:
                original_effects[effect]=effect.global_position
        var recover_frames:=0
        var face_tick:=-1
        while actor.state=="recover" and recover_frames<80:
            actor._update_recover(1.0/60.0)
            recover_frames+=1
            if actor.state=="recover" and actor.direction==1 and face_tick<0:
                face_tick=recover_frames
                check(actor.attack_direction==-1 and actor.animated_sprite.animation==&"ready_settle",attack_id+" visibly settles without re-aiming")
                target.position=Vector2(515,340)
            if face_tick>0 and actor.state=="recover":
                lock_preserved=lock_preserved and actor.direction==1 and actor.attack_direction==-1
        check(face_tick>=19 and face_tick<=22 and lock_preserved,attack_id+" refaces once, after the follow-through")
        check(recover_frames==(58 if staff else 70),attack_id+" keeps its full punishable recovery")
        if not staff:check(original_effects.size()==4,"four root lanes exist when Bishop starts recovery")
        var effect_stable:=true
        for effect in original_effects:
            effect_stable=effect_stable and is_instance_valid(effect) and effect.global_position==original_effects[effect]
            if is_instance_valid(effect):effect.queue_free()
        check(effect_stable,attack_id+" does not move or relaunch already committed effects")
        print("BISHOP_GROUNDED_SETTLE ",attack_id," active=",active_frames," reface=",face_tick," recover=",recover_frames)
        RETIRE.retire_tree(actor)
        actor.queue_free()

# A fixed 60 Hz contract for the two versions of the same move. Native
# playthrough separately exercises inputs, collisions and sprites at the arena.
func check_bride_low_skim(stage: Stage, target: Target) -> void:
    var catalog := NativeSoundBoss.new()
    catalog.configure({"id":"bride_low_skim_contract_catalog","kind":"silent_pilgrim_commander","hp":22},"",true)
    catalog.position=Vector2(630,300)
    stage.add_child(catalog)
    catalog.set_physics_process(false)
    var move: Dictionary={}
    var other_scoped:=true
    for command: Dictionary in catalog.ai_commands:
        if command.id=="boss_bride_dash":move=command.duplicate(true)
        else:other_scoped=other_scoped and not command.has("face_after_landing")
    check(not move.is_empty() and other_scoped,"Mirror Bride only opts her low skim into landing refacing")
    RETIRE.retire_tree(catalog)
    catalog.queue_free()
    if move.is_empty():return
    check(is_equal_approx(float(move.get("face_after_landing",-1)),.32),
        "Mirror Bride lands before the single response")
    check(is_equal_approx(float(move.get("windup",0)),.72) and is_equal_approx(float(move.get("active",0)),.66) and is_equal_approx(float(move.get("recover",0)),1.08),
        "Mirror Bride low skim keeps original tell, contact and full punish time")
    check(float(move.get("lunge_speed",0))==460.0 and float(move.get("jump_height",0))==42.0 and int(move.get("damage",0))>0,
        "Mirror Bride low skim keeps original displacement and damage")
    var original:=move.duplicate(true)
    original.erase("face_after_landing")
    var reference:=bride_low_skim_input(stage,target,original,1)
    var revised:=bride_low_skim_input(stage,target,move,1)
    var front:=bride_low_skim_input(stage,target,move,-1)
    var near:=bride_low_skim_input(stage,target,move,0)
    check(reference.active==revised.active and reference.phases==revised.phases and reference.hits==revised.hits,
        "identical inputs preserve every active pose position/aim/contact, durations, and hit receipts")
    check(not reference.hits.is_empty() and reference.hits[0][0]==move.damage,
        "old and new still apply the actual low-skim hit")
    check(reference.landing==revised.landing and reference.settle_positions==revised.settle_positions,
        "turning does not move the Bride's landing or footing")
    check(reference.flip==-1 and revised.flip>=19 and revised.flip<=22 and revised.turns==1 and revised.pose,
        "a clearly crossed player gets one ready-settle pose after the plant")
    check(revised.lock and revised.phases[2]>=64 and revised.phases[2]-revised.flip>=42,
        "the Bride never re-aims the dash and still offers at least 0.70s after the visual turn")
    check(front.flip==-1 and near.flip==-1,"front-side or near-overlap movement cannot trigger the Bride reface")
    print("BRIDE_LOW_SKIM_CONTRACT ",JSON.stringify({"phases":revised.phases,"flip":revised.flip,"front":front.flip,"near":near.flip,"hits":revised.hits,"unchanged_frames":reference.active==revised.active}))

func bride_low_skim_input(stage: Stage, target: Target, move: Dictionary, side: int) -> Dictionary:
    var actor:=NativeSoundBoss.new()
    actor.configure({"id":"bride_fixed_input","kind":"silent_pilgrim_commander","hp":22},"",true)
    actor.position=Vector2(630,300)
    stage.add_child(actor)
    actor.set_physics_process(false)
    actor.arena_min_x=100;actor.arena_max_x=1100
    target.position=Vector2(530,340)
    target.facing=1
    target.velocity=Vector2.ZERO
    target.ui_input_locked=false
    target.probe_hits.clear()
    actor.direction=-1
    actor._begin_attack(move)
    var windup:=0
    while actor.state=="windup" and windup<75:
        actor._update_windup(1.0/60.0)
        windup+=1
    var active:Array=[]
    target.position=Vector2(360,340)
    while actor.state=="active" and active.size()<75:
        actor._update_active(1.0/60.0)
        active.append([actor.position,actor.direction,actor.attack_direction,actor.attack_has_hit])
    var landing:=actor.position
    target.position=Vector2(landing.x+128*side+float(24 if side==0 else 0),340)
    var recover:=0
    var flip:=-1
    var turns:=0
    var face:=-1
    var pose:=false
    var kept_lock:=true
    var settle_positions:Array=[]
    while actor.state=="recover" and recover<80:
        actor._update_recover(1.0/60.0)
        recover+=1
        settle_positions.append(actor.position)
        if actor.state!="recover":continue
        kept_lock=kept_lock and actor.attack_direction==-1
        if actor.direction!=face:
            face=actor.direction
            turns+=1
            if flip<0:
                flip=recover
                pose=actor.animated_sprite.animation==&"ready_settle"
                # A second cross cannot make one spent attack change its pose twice.
                target.position=Vector2(landing.x-128,340)
    RETIRE.retire_tree(actor)
    actor.queue_free()
    return {"active":active,"phases":[windup,active.size(),recover],"hits":target.probe_hits.duplicate(true),"landing":landing,
        "settle_positions":settle_positions,"flip":flip,"turns":turns,"pose":pose,"lock":kept_lock}

func check_phase_two_openings(stage: Stage, target: Target) -> void:
    var cases: Array = [
        {"kind": "sunken_hammer_smith", "branch": "shears_turn_opening", "move": "boss_shears_turn", "hp": 26, "airborne": false},
        {"kind": "saltwhite_contract_judge", "branch": "mantis_flurry_opening", "move": "boss_mantis_flurry", "hp": 22, "airborne": false},
        {"kind": "broken_string_gardener", "branch": "bishop_cage_opening", "move": "boss_bishop_cage", "hp": 22, "airborne": false},
        {"kind": "silent_pilgrim_commander", "branch": "bride_dash_opening", "move": "boss_bride_dash", "hp": 22, "airborne": false},
        {"kind": "silent_crown_core", "branch": "crown_gate_opening", "move": "boss_key_gate", "hp": 28, "airborne": true},
    ]
    for entry: Dictionary in cases:
        var kind: String = entry.kind
        var branch: String = entry.branch
        var move_id: String = entry.move
        var max_hp: int = entry.hp
        var test_airborne: bool = bool(entry.get("airborne", false))
        var actor := NativeSoundBoss.new()
        actor.configure({"id": "phase_opener_" + kind, "kind": kind, "hp": max_hp}, "", true)
        actor.position = Vector2(500, 300)
        stage.add_child(actor)
        actor.set_physics_process(false)
        actor.arena_min_x = 100
        actor.arena_max_x = 1100
        target.position = Vector2(650, 340)
        target.velocity = Vector2.ZERO
        target.attack_timer = 0.0
        target.heal_timer = 0.0
        var brain: Node = actor.boss_brain
        brain.target = target
        brain.sensed = {"position": target.position, "action": "idle"}
        check(not brain.intent_allowed(branch), kind + " phase-two opener remains locked in Phase 1")
        var before: int = actor.attack_execution_serial
        for i in 180:
            actor._physics_process(1.0 / 60.0)
            if actor.attack_execution_serial != before:
                break
        check(actor.battle_phase == 1 and actor.attack_execution_serial == before + 1 and actor.state == "windup",
            kind + " commits a real Phase 1 attack before crossing the threshold")
        before = actor.attack_execution_serial
        if test_airborne:
            target.position = Vector2(650, 220)
            target.velocity = Vector2(0.0, -180.0)
        actor.hp = int(floor(float(max_hp) * 0.5))
        for i in 240:
            actor._physics_process(1.0 / 60.0)
            if actor.attack_execution_serial != before:
                break
        check(actor.battle_phase == 2 and actor.attack_execution_serial == before + 1 and actor.last_attack_id == move_id and brain.last_branch == branch,
            kind + " opens Phase 2 with its signature move " + move_id + (" even against an airborne player" if test_airborne else " against a close grounded player"))
        target.position = Vector2(650, 340)
        target.velocity = Vector2.ZERO
        check(actor.state == "windup" and not brain.intent_allowed(branch),
            kind + " phase-two opener does not repeat after committing")
        target.position.y = actor.position.y - 260
        for i in 480:
            actor._physics_process(1.0 / 60.0)
        check(actor.battle_phase == 2 and brain.attack_count == 0 and actor.attack_execution_serial == before + 1,
            kind + " vertical disengagement clears tactical memory without resetting phase encounter history")
        target.position = Vector2(clampf(actor.position.x + 100.0, 180.0, 1020.0), 340.0)
        brain.target = target
        brain.sensed = {"position": target.position, "action": "idle"}
        check(not brain.select_command([move_id]).is_empty() and not brain.intent_allowed(branch),
            kind + " re-entry cannot reserve the forced phase-two opener again")
        for i in 180:
            actor._physics_process(1.0 / 60.0)
            if actor.attack_execution_serial > before + 1:
                break
        check(actor.attack_execution_serial == before + 2 and brain.last_branch != branch,
            kind + " re-engagement attack uses the ordinary graph")
        actor.reset_for_respawn()
        actor.position = Vector2(500, 300)
        target.position = Vector2(650, 340)
        actor.battle_phase = 2
        actor.cooldowns[move_id] = 3.0
        brain.target = target
        brain.sensed = {"position": target.position, "action": "idle"}
        check(not brain.intent_allowed(branch), kind + " phase-two opener honors cooldown")
        actor.cooldowns.clear()
        brain.reset_plan(false)
        brain.target = target
        brain.sensed = {"position": target.position, "action": "idle"}
        check(brain.intent_allowed(branch), kind + " new encounter can open Phase 2 again")
        actor._cancel_attack_effects()
        RETIRE.retire_tree(actor)
        actor.queue_free()

func check_shears_bounds_and_thread(stage: Stage, target: Target) -> void:
    var actor := NativeSoundBoss.new()
    actor.configure({"id": "shears_bounds_thread", "kind": "sunken_hammer_smith", "hp": 26}, "", true)
    stage.add_child(actor)
    actor.set_physics_process(false)
    var knots_move: Dictionary = {}
    var thread_move: Dictionary = {}
    for command: Dictionary in actor.ai_commands:
        if command.id == "boss_shears_knots": knots_move = command
        if command.id == "boss_shears_thread": thread_move = command
    check(not knots_move.is_empty() and not thread_move.is_empty(), "Scissor Apostle exposes knots and thread moves")
    if knots_move.is_empty() or thread_move.is_empty():
        RETIRE.retire_tree(actor)
        actor.queue_free()
        return
    # Open space preserves exact authored spacing and shared wound receipt.
    actor.arena_min_x = 100.0
    actor.arena_max_x = 1000.0
    actor.position = Vector2(350.0, 300.0)
    actor.attack_direction = 1
    actor.attack_target = Vector2(550.0, 298.0)
    actor._spawn_command_effects(knots_move, true)
    var open_knots: Array = actor.owned_attack_effects.duplicate()
    check(open_knots.size() == 3
        and is_equal_approx(open_knots[0].global_position.x, 450.0)
        and is_equal_approx(open_knots[1].global_position.x, 575.0)
        and is_equal_approx(open_knots[2].global_position.x, 700.0),
        "boss_shears_knots preserves open-space spacing")
    if open_knots.size() == 3:
        open_knots[0].shared_wound_receipt[0] = true
        check(open_knots[1].shared_wound_receipt[0] and open_knots[2].shared_wound_receipt[0],
            "boss_shears_knots preserves shared_wound_receipt across all three knots")
        open_knots[0].shared_wound_receipt[0] = false
    actor._cancel_attack_effects()

    # Authored C2_B01 arena [5290, 5930]: home and near-wall casts stay strictly inside bounds,
    # never push knots behind the Boss, and never compress adjacent hitboxes into a solid wall.
    actor.arena_min_x = 5290.0
    actor.arena_max_x = 5930.0
    var radius := float(knots_move.get("radius", 32.0))
    var low := actor.arena_min_x + radius
    var high := actor.arena_max_x - radius
    var min_gap := (radius + 23.0) * 2.0
    for sample: Array in [
        [5610.0, -1, "home west", 3],
        [5610.0, 1, "home east", 3],
        [5730.0, 1, "mid east", 2],
        [5860.0, 1, "east wall", 1],
        [5340.0, -1, "west wall", 1],
    ]:
        var boss_x := float(sample[0])
        var dir := int(sample[1])
        var expected_count := int(sample[3])
        actor.position = Vector2(boss_x, 300.0)
        actor.attack_direction = dir
        actor.attack_target = actor.position + Vector2(dir * 180.0, -2.0)
        actor._spawn_command_effects(knots_move, true)
        var knots: Array = actor.owned_attack_effects.duplicate()
        var in_bounds := knots.size() == expected_count
        var forward_only := knots.size() == expected_count
        var separated := knots.size() == expected_count
        for i in knots.size():
            var kx: float = knots[i].global_position.x
            in_bounds = in_bounds and kx >= low - 0.01 and kx <= high + 0.01
            forward_only = forward_only and (kx - boss_x) * float(dir) >= -0.01
            if i > 0:
                separated = separated and absf(kx - knots[i - 1].global_position.x) >= min_gap - 0.5
        if knots.size() >= 2:
            knots[0].shared_wound_receipt[0] = true
            var shared_ok := true
            for i in range(1, knots.size()):
                shared_ok = shared_ok and knots[i].shared_wound_receipt[0]
            check(shared_ok, "boss_shears_knots keeps shared_wound_receipt at " + String(sample[2]))
            knots[0].shared_wound_receipt[0] = false
        check(in_bounds, "boss_shears_knots stays inside [arena_min_x+r, arena_max_x-r] at " + String(sample[2]))
        check(forward_only, "boss_shears_knots never pushes knots behind Boss at " + String(sample[2]))
        check(separated, "boss_shears_knots avoids wall-corner dead-wall stacking at " + String(sample[2]))
        actor._cancel_attack_effects()

    # boss_shears_thread threatens standing retreating players across dx > 225 while remaining jumpable.
    actor.arena_min_x = 100.0
    actor.arena_max_x = 1100.0
    actor.position = Vector2(300.0, 300.0)
    actor.attack_direction = 1
    actor.attack_target = Vector2(540.0, 298.0)
    actor._spawn_command_effects(thread_move, true)
    var beams := actor.owned_attack_effects.filter(func(e): return is_instance_valid(e) and e.effect_kind == "beam")
    check(beams.size() == 1, "boss_shears_thread emits one crosscut beam")
    if beams.size() == 1:
        var beam: Node2D = beams[0]
        for dx: float in [110.0, 240.0, 400.0, 560.0]:
            check(beam._hits_player(Vector2(300.0 + dx, 298.0)),
                "boss_shears_thread hits standing player at dx=%.0f" % dx)
        check(not beam._hits_player(Vector2(540.0, 188.0)),
            "boss_shears_thread remains jumpable above the crosscut lane")
    actor._cancel_attack_effects()
    RETIRE.retire_tree(actor)
    actor.queue_free()

func check_boss_ground_pattern_bounds(stage: Stage, _target: Target) -> void:
    # 1. broken_string_gardener: garden_staggered_roots and garden_side_cage inside CH04 arena [5670, 6250].
    var bishop := NativeSoundBoss.new()
    bishop.configure({"id": "bishop_bounds", "kind": "broken_string_gardener", "hp": 22}, "", true)
    stage.add_child(bishop)
    bishop.set_physics_process(false)
    bishop.arena_min_x = 5670.0
    bishop.arena_max_x = 6250.0
    bishop.position = Vector2(6070.0, 300.0)
    var roots_move := {}
    var cage_move := {}
    for cmd: Dictionary in bishop.ai_commands:
        if cmd.id == "boss_bishop_roots": roots_move = cmd
        if cmd.id == "boss_bishop_cage": cage_move = cmd
    var roots_r := float(roots_move.get("radius", 25.0))
    for sample_x: float in [5670.0, 5830.0, 5960.0, 6210.0]:
        bishop.attack_target = Vector2(sample_x, 298.0)
        bishop._spawn_command_effects(roots_move, true)
        var fx := bishop.owned_attack_effects.duplicate()
        var xs: Array[float] = []
        var ok := fx.size() == 4
        for node in fx:
            xs.append(node.global_position.x)
            ok = ok and node.global_position.x >= bishop.arena_min_x + roots_r - 0.05 and node.global_position.x <= bishop.arena_max_x - roots_r + 0.05
        xs.sort()
        for i in range(1, xs.size()):
            ok = ok and (xs[i] - xs[i - 1]) >= roots_r * 2.0 - 0.5
        if fx.size() == 4:
            fx[0].shared_wound_receipt[0] = true
            ok = ok and fx[1].shared_wound_receipt[0] and fx[2].shared_wound_receipt[0] and fx[3].shared_wound_receipt[0]
            fx[0].shared_wound_receipt[0] = false
        check(ok, "garden_staggered_roots stays bounded, separated, and shares wound receipt at x=%.0f" % sample_x)
        bishop._cancel_attack_effects()
    var cage_r := float(cage_move.get("radius", 32.0))
    for sample_x: float in [5670.0, 5830.0, 5960.0, 6210.0]:
        bishop.attack_target = Vector2(sample_x, 298.0)
        bishop._spawn_command_effects(cage_move, true)
        var fx := bishop.owned_attack_effects.duplicate()
        var xs: Array[float] = []
        var ok := fx.size() == 4
        var keeps_exit := true
        for node in fx:
            xs.append(node.global_position.x)
            ok = ok and node.global_position.x >= bishop.arena_min_x + cage_r - 0.05 and node.global_position.x <= bishop.arena_max_x - cage_r + 0.05
            keeps_exit = keeps_exit and absf(node.global_position.x - sample_x) >= 124.5
        xs.sort()
        for i in range(1, xs.size()):
            ok = ok and (xs[i] - xs[i - 1]) >= cage_r * 2.0 - 0.5
        if fx.size() == 4:
            fx[0].shared_wound_receipt[0] = true
            ok = ok and fx[1].shared_wound_receipt[0] and fx[2].shared_wound_receipt[0] and fx[3].shared_wound_receipt[0]
            fx[0].shared_wound_receipt[0] = false
        check(ok and keeps_exit, "garden_side_cage stays bounded, separated, leaves safe exit, and shares wound receipt at x=%.0f" % sample_x)
        bishop._cancel_attack_effects()
    RETIRE.retire_tree(bishop)
    bishop.queue_free()

    # 2. silent_pilgrim_commander: mirror_position_echo inside CH05 arena [4750, 5330] (stationary, short, empty history).
    var bride := NativeSoundBoss.new()
    bride.configure({"id": "bride_echo_bounds", "kind": "silent_pilgrim_commander", "hp": 22}, "", true)
    stage.add_child(bride)
    bride.set_physics_process(false)
    bride.arena_min_x = 4750.0
    bride.arena_max_x = 5330.0
    bride.position = Vector2(5150.0, 300.0)
    var pools_move := {}
    for cmd: Dictionary in bride.ai_commands:
        if cmd.id == "boss_bride_pools": pools_move = cmd
    var pool_r := float(pools_move.get("radius", 31.0))
    var echo_cases: Array = [
        {"label": "stationary_west", "target": Vector2(4760.0, 298.0), "hist": [Vector2(4760.0, 298.0), Vector2(4760.0, 298.0), Vector2(4760.0, 298.0)]},
        {"label": "stationary_center", "target": Vector2(5040.0, 298.0), "hist": [Vector2(5040.0, 298.0)]},
        {"label": "empty_east", "target": Vector2(5320.0, 298.0), "hist": []},
    ]
    for item: Dictionary in echo_cases:
        bride.attack_target = item.target
        bride.boss_attack_history.clear()
        for pt: Vector2 in item.hist:
            bride.boss_attack_history.append(pt)
        bride._spawn_command_effects(pools_move, true)
        var fx := bride.owned_attack_effects.duplicate()
        var xs: Array[float] = []
        var ok := fx.size() == 3
        for node in fx:
            xs.append(node.global_position.x)
            ok = ok and node.global_position.x >= bride.arena_min_x + pool_r - 0.05 and node.global_position.x <= bride.arena_max_x - pool_r + 0.05
        xs.sort()
        for i in range(1, xs.size()):
            ok = ok and (xs[i] - xs[i - 1]) >= pool_r * 2.0 - 0.5
        if fx.size() == 3:
            fx[0].shared_wound_receipt[0] = true
            ok = ok and fx[1].shared_wound_receipt[0] and fx[2].shared_wound_receipt[0]
            fx[0].shared_wound_receipt[0] = false
        check(ok, "mirror_position_echo stays bounded, anti-stacked, and shares wound receipt for " + String(item.label))
        bride._cancel_attack_effects()
    RETIRE.retire_tree(bride)
    bride.queue_free()

func check_boss_stagger_and_guard_counter(stage: Stage, target: Target) -> void:
    var judge := NativeSoundBoss.new()
    judge.configure({"id": "judge_stagger_guard", "kind": "saltwhite_contract_judge", "hp": 22}, "", true)
    judge.position = Vector2(520, 300)
    stage.add_child(judge)
    judge.set_physics_process(false)
    judge.arena_min_x = 100.0
    judge.arena_max_x = 1100.0
    # 1. Cumulative stagger threshold + cooldown prevents stunlock while letting Bell seal stagger Bosses.
    var guard_move := {}
    for cmd: Dictionary in judge.ai_commands:
        if cmd.id == "boss_mantis_guard": guard_move = cmd
    judge._begin_attack(guard_move)
    judge.apply_stagger(0.6)
    check(judge.state == "windup" and judge.trip_timer <= 0.0 and judge.boss_stagger_meter > 0.5,
        "partial boss stagger preserves poise below threshold")
    judge.apply_stagger(0.45)
    check(judge.state == "recover" and judge.trip_timer >= 0.45 and judge.boss_stagger_cooldown >= 5.0 and judge.active_attack.is_empty(),
        "cumulative boss stagger triggers short ~0.5s stagger and enters anti-stunlock cooldown")
    judge.trip_timer = 0.0
    judge.state = "patrol"
    judge.apply_stagger(1.0)
    check(judge.state == "patrol" and judge.trip_timer == 0.0 and judge.boss_stagger_meter == 0.0,
        "boss stagger cooldown prevents immediate repeat stunlock")

    # 2. saltwhite_contract_judge front_guard deflects frontal hit, sparks, and shortens windup into immediate riposte.
    judge.reset_for_respawn()
    judge.position = Vector2(520, 300)
    judge.direction = 1
    judge._begin_attack(guard_move)
    var windup_before: float = judge.state_timer
    var hp_before: int = judge.hp
    judge.take_hit(2, -1)
    check(judge.hp == hp_before and judge.state == "windup" and judge.state_timer <= 0.085 and judge.state_timer < windup_before,
        "saltwhite_contract_judge front_guard deflects frontal attack and shortens windup for counter")
    check(judge.get_node_or_null("GuardDeflectSpark") != null,
        "saltwhite_contract_judge front_guard spawns GuardDeflectSpark feedback")
    judge._update_windup(0.09)
    check(judge.state == "active", "shortened front_guard windup transitions straight into counter-slash")
    judge.reset_for_respawn()
    check(judge.get_node_or_null("GuardDeflectSpark") == null or judge.get_node_or_null("GuardDeflectSpark").is_queued_for_deletion(),
        "respawn cleans up GuardDeflectSpark")
    RETIRE.retire_tree(judge)
    judge.queue_free()

func check_phase_transition_protection(stage: Stage, target: Target) -> void:
    var boss := NativeSoundBoss.new()
    boss.configure({"id": "phase_protect_probe", "kind": "silent_crown_core", "hp": 28}, "", true)
    boss.position = Vector2(500, 300)
    stage.add_child(boss)
    boss.set_physics_process(false)
    boss.arena_min_x = 100.0
    boss.arena_max_x = 1100.0
    boss.vault_needs_ground_landing = true
    boss.knockback_velocity = 220.0
    boss.snare_timer = 3.0
    boss.hp = 14
    boss._check_boss_phase_transition()
    check(boss.battle_phase == 2 and boss.phase_pause > 0.8 and not boss.vault_needs_ground_landing and boss.knockback_velocity == 0.0 and boss.snare_timer == 0.0,
        "phase transition clears residual vault/knockback/snare state")
    var hp_at_shift: int = boss.hp
    boss.take_hit(3, 1)
    check(boss.hp == hp_at_shift, "phase_pause > 0 protects Boss from free damage")
    target.probe_hits.clear()
    boss.contact_timer = 0.0
    boss._on_body_entered(target)
    check(target.probe_hits.is_empty(), "phase_pause > 0 suppresses passive body contact damage")
    boss.phase_pause = 0.0
    boss.take_hit(2, 1)
    check(boss.hp == hp_at_shift - 2, "Boss takes normal damage once phase_pause finishes")
    # world_residency_active rejects hidden or detached nodes (WT-01).
    check(boss.world_residency_active(), "visible in-tree Boss is resident")
    boss.visible = false
    check(not boss.world_residency_active(), "hidden Boss is excluded by world_residency_active")
    boss.visible = true
    stage.remove_child(boss)
    check(not boss.world_residency_active(), "detached Boss is excluded by world_residency_active")
    boss.free()

func check_unblockable_presentation_cleanup(stage: Stage) -> void:
    var boss := NativeSoundBoss.new()
    boss.configure({"id": "unblockable_cleanup_probe", "kind": "rust_crown_guardian", "hp": 22}, "", true)
    boss.position = Vector2(500, 300)
    stage.add_child(boss)
    boss.set_physics_process(false)
    var unblockable := {}
    for cmd: Dictionary in boss.ai_commands:
        if not bool(cmd.get("blockable", true)):
            unblockable = cmd
            break
    check(not unblockable.is_empty(), "boss exposes an unblockable command")
    if not unblockable.is_empty():
        var tweens_before: int = boss.combat_tweens.size()
        boss._begin_attack(unblockable)
        var cue: Node = boss.get_node_or_null("UnblockablePresentation")
        check(cue != null and boss.combat_tweens.size() > tweens_before,
            "unblockable cue mounts named UnblockablePresentation with tracked _combat_tween")
        boss.reset_for_respawn()
        check(cue == null or cue.is_queued_for_deletion(),
            "reset_for_respawn clears UnblockablePresentation cleanly")
        check(boss.combat_tweens.is_empty(), "reset_for_respawn clears tracked unblockable tween")
    RETIRE.retire_tree(boss)
    boss.queue_free()

func check_phase_two_tempo_and_cues(stage: Stage, target: Target) -> void:
    const POLICY = preload("res://scripts/combat_visual_policy.gd")
    # 1. All 6 bosses scale movement speed (1.14x), cooldown decay (1.15x), neutral Beehave stances (0.78x),
    # and Ch4/Ch6 reaction latency (0.85x) strictly in Phase 2 without mutating authored JSON move values.
    for kind: String in BRAIN.catalog.bosses:
        var boss := NativeSoundBoss.new()
        boss.configure({"id": "tempo_p2_" + kind, "kind": kind, "hp": 28}, "", true)
        boss.position = Vector2(500.0, 300.0)
        stage.add_child(boss)
        boss.set_physics_process(false)
        boss.arena_min_x = 100.0
        boss.arena_max_x = 1100.0
        var p1_speed: float = boss._movement_speed()
        boss.battle_phase = 2
        var p2_speed: float = boss._movement_speed()
        check(is_equal_approx(p2_speed, p1_speed * 1.14), kind + " Phase 2 boosts movement speed by 1.14x")
        var move_id := String(boss.ai_commands[0].id)
        boss.battle_phase = 1
        boss.cooldowns[move_id] = 4.0
        boss._tick_timers(1.0)
        var after_p1: float = float(boss.cooldowns[move_id])
        boss.battle_phase = 2
        boss.cooldowns[move_id] = 4.0
        boss._tick_timers(1.0)
        var after_p2: float = float(boss.cooldowns[move_id])
        check(is_equal_approx(after_p1, 3.0) and is_equal_approx(after_p2, 2.85),
            kind + " Phase 2 accelerates cooldown decay by 1.15x while Phase 1 stays 1.0x")
        var brain: Node = boss.boss_brain
        boss.battle_phase = 1
        var r1: float = brain.effective_reaction_seconds()
        boss.battle_phase = 2
        var r2: float = brain.effective_reaction_seconds()
        var tightened: bool = kind in ["broken_string_gardener", "silent_crown_core"]
        check(is_equal_approx(r2, r1 * (0.85 if tightened else 1.0)),
            kind + " Phase 2 reaction latency matches policy (0.85x for Ch4/Ch6)")
        brain.target = target
        brain.sensed = {"position": target.position, "action": "idle"}
        var stance := ACTION.new()
        stance.task = "settle"
        stance.specification = {"task": "settle", "duration": 0.40}
        boss.battle_phase = 1
        stance.before_run(boss, brain.tree.blackboard)
        brain.tree.blackboard.set_value("delta", 0.32)
        var p1_status: int = stance.tick(boss, brain.tree.blackboard)
        boss.battle_phase = 2
        stance.before_run(boss, brain.tree.blackboard)
        brain.tree.blackboard.set_value("delta", 0.32)
        var p2_status: int = stance.tick(boss, brain.tree.blackboard)
        check(p1_status == BeehaveNode.RUNNING and p2_status == BeehaveNode.SUCCESS,
            kind + " Phase 2 scales neutral Beehave stance duration by 0.78x")
        stance.free()
        RETIRE.retire_tree(boss)
        boss.queue_free()

    # 2. Full-windup UnblockablePresentation lifetime == minf(1.25, windup) and cleans up on interrupt & death.
    var crown := NativeSoundBoss.new()
    crown.configure({"id": "tempo_unblockable_crown", "kind": "silent_crown_core", "hp": 28}, "", true)
    crown.position = Vector2(500.0, 300.0)
    stage.add_child(crown)
    crown.set_physics_process(false)
    var gate_cmd := {}
    for cmd: Dictionary in crown.ai_commands:
        if cmd.id == "boss_key_gate":
            gate_cmd = cmd
    check(not gate_cmd.is_empty(), "silent_crown_core exposes boss_key_gate for unblockable duration probe")
    if not gate_cmd.is_empty():
        crown._begin_attack(gate_cmd)
        var cue: Node = crown.get_node_or_null("UnblockablePresentation")
        var expected_life := minf(1.25, float(gate_cmd.get("windup", 0.5)))
        var trace_life := float(cue._effects[0].lifetime) if cue != null and not cue._effects.is_empty() else 0.0
        check(cue != null and is_equal_approx(trace_life, expected_life) and trace_life > 0.35,
            "UnblockablePresentation aligns trace lifetime to minf(1.25, windup)")
        crown.apply_stagger(1.0)
        check(cue == null or cue.is_queued_for_deletion(),
            "Boss stagger interrupt immediately clears UnblockablePresentation")
        crown.boss_stagger_cooldown = 0.0
        crown._begin_attack(gate_cmd)
        var cue2: Node = crown.get_node_or_null("UnblockablePresentation")
        crown.take_hit(999, 1)
        check(cue2 == null or cue2.is_queued_for_deletion(),
            "Boss death immediately clears UnblockablePresentation")
        var boss_burst: Node = crown.get_node_or_null("BossDeathBurst")
        check(boss_burst != null and bool(boss_burst.get("is_boss")) and is_equal_approx(float(boss_burst.get("lifetime")), 0.96) and boss_burst.is_in_group(POLICY.SECONDARY_GROUP) and not boss_burst.is_in_group(POLICY.CONTACT_GROUP),
            "Boss death spawns 0.96s BossDeathBurst in SECONDARY_GROUP outside CONTACT_GROUP")
    RETIRE.retire_tree(crown)
    crown.queue_free()

func check_crown_gate_fallback() -> void:
    var no_terrain := Node2D.new()
    root.add_child(no_terrain)
    var actor := NativeSoundBoss.new()
    actor.configure({"id": "crown_gate_fallback", "kind": "silent_crown_core", "hp": 28}, "", true)
    actor.position = Vector2(500.0, 300.0)
    no_terrain.add_child(actor)
    actor.set_physics_process(false)
    actor.arena_min_x = 100.0
    actor.arena_max_x = 1100.0
    actor.battle_phase = 2
    actor.attack_direction = 1
    actor.attack_target = Vector2(620.0, 298.0)
    var gate_move: Dictionary = {}
    for command: Dictionary in actor.ai_commands:
        if command.id == "boss_key_gate": gate_move = command
    check(not gate_move.is_empty(), "Silent Crown Core exposes boss_key_gate")
    if not gate_move.is_empty():
        actor._spawn_command_effects(gate_move, true)
        var beams := actor.owned_attack_effects.filter(func(e): return is_instance_valid(e) and e.effect_kind == "beam")
        check(beams.size() == 2, "boss_key_gate spawns two gate beams without chapter_terrain")
        for beam: Node2D in beams:
            var end_y: float = beam.global_position.y + beam.beam_max_length
            check(absf(end_y - 335.0) <= 0.5 and beam._hits_player(Vector2(beam.global_position.x, 298.0)),
                "boss_key_gate fallback floor_point reaches standing player without chapter_terrain")
        actor._cancel_attack_effects()
    RETIRE.retire_tree(no_terrain)
    no_terrain.queue_free()

func check_bride_mirror_blink(stage: Stage, target: Target) -> void:
    var col := CollisionShape2D.new()
    var rect := RectangleShape2D.new()
    rect.size = Vector2(30.0, 68.0)
    col.shape = rect
    col.position = Vector2(0.0, -34.0)
    target.add_child(col)
    var actor := NativeSoundBoss.new()
    actor.configure({"id": "bride_blink_probe", "kind": "silent_pilgrim_commander", "hp": 22}, "", true)
    actor.position = Vector2(500.0, 300.0)
    stage.add_child(actor)
    actor.set_physics_process(false)
    actor.arena_min_x = 100.0
    actor.arena_max_x = 1100.0
    var blink_move: Dictionary = {}
    for command: Dictionary in actor.ai_commands:
        if command.id == "boss_bride_mirror": blink_move = command
    check(not blink_move.is_empty(), "Mirror Bride exposes boss_bride_mirror")
    if not blink_move.is_empty():
        # Player body standing along the blink segment must not clip blink_destination.
        actor.attack_direction = 1
        actor.attack_target = Vector2(820.0, 298.0)
        target.position = Vector2(575.0, 340.0)
        await physics_frame
        await physics_frame
        var unclipped: Vector2 = BOSS_STYLE.blink_destination(actor, blink_move)
        check(unclipped.is_equal_approx(Vector2(665.0, 300.0)),
            "Mirror Bride blink_destination ignores player body blocking the path")

        # Player moving into the path during windup cannot stop arrival short of BossCommittedArrival.
        target.position = Vector2(820.0, 340.0)
        await physics_frame
        await physics_frame
        actor.position = Vector2(500.0, 300.0)
        actor.direction = 1
        actor._begin_attack(blink_move)
        var planned: Vector2 = actor.boss_blink_destination
        var arrival := actor.get_node_or_null("BossCommittedArrival")
        check(planned.is_equal_approx(Vector2(665.0, 300.0)) and arrival != null and arrival.global_position.is_equal_approx(planned),
            "Mirror Bride commits arrival at the unclipped point")
        target.position = Vector2(575.0, 340.0)
        await physics_frame
        await physics_frame
        actor._update_windup(float(blink_move.windup) + 0.01)
        check(actor.global_position.is_equal_approx(planned) and actor.direction == 1 and actor.attack_direction == 1,
            "player standing along the blink path does not truncate Mirror Bride arrival")

        # Player standing directly on BossCommittedArrival also cannot truncate the blink.
        actor._cancel_attack_effects()
        actor._clear_telegraph()
        actor.state = "patrol"
        actor.active_attack = {}
        actor.position = Vector2(500.0, 300.0)
        target.position = Vector2(820.0, 340.0)
        await physics_frame
        await physics_frame
        actor._begin_attack(blink_move)
        planned = actor.boss_blink_destination
        target.position = Vector2(planned.x, 340.0)
        await physics_frame
        await physics_frame
        actor._update_windup(float(blink_move.windup) + 0.01)
        check(actor.global_position.is_equal_approx(planned),
            "player standing on BossCommittedArrival does not truncate Mirror Bride arrival")

        # Solid terrain wall still constrains the blink.
        var wall := StaticBody2D.new()
        wall.collision_layer = 1
        wall.position = Vector2(600.0, 300.0)
        var wall_col := CollisionShape2D.new()
        var wall_rect := RectangleShape2D.new()
        wall_rect.size = Vector2(32.0, 200.0)
        wall_col.shape = wall_rect
        wall.add_child(wall_col)
        stage.add_child(wall)
        actor._cancel_attack_effects()
        actor._clear_telegraph()
        actor.state = "patrol"
        actor.active_attack = {}
        actor.position = Vector2(500.0, 300.0)
        target.position = Vector2(820.0, 340.0)
        await physics_frame
        await physics_frame
        actor._begin_attack(blink_move)
        var blocked_dest: Vector2 = actor.boss_blink_destination
        check(blocked_dest.x < 590.0, "solid terrain still constrains Mirror Bride blink_destination")
        actor._update_windup(float(blink_move.windup) + 0.01)
        check(actor.global_position.x < 590.0 and actor.global_position.is_equal_approx(blocked_dest),
            "solid terrain still constrains Mirror Bride actual blink arrival")
        wall.queue_free()
    actor._cancel_attack_effects()
    RETIRE.retire_tree(actor)
    actor.queue_free()
    col.queue_free()
    await physics_frame


func check_phase_two_openings_airborne_and_far(stage: Stage, target: Target) -> void:
    var cases: Array = [
        {"kind": "rust_crown_guardian", "branch": "root_crown_opening", "move": "boss_moss_roots", "hp": 22, "far_dx": 420.0},
        {"kind": "sunken_hammer_smith", "branch": "shears_turn_opening", "move": "boss_shears_turn", "hp": 26, "far_dx": 520.0},
        {"kind": "saltwhite_contract_judge", "branch": "mantis_flurry_opening", "move": "boss_mantis_flurry", "hp": 22, "far_dx": 420.0},
        {"kind": "broken_string_gardener", "branch": "bishop_cage_opening", "move": "boss_bishop_cage", "hp": 22, "far_dx": 420.0},
        {"kind": "silent_pilgrim_commander", "branch": "bride_dash_opening", "move": "boss_bride_dash", "hp": 22, "far_dx": 560.0},
        {"kind": "silent_crown_core", "branch": "crown_gate_opening", "move": "boss_key_gate", "hp": 28, "far_dx": 420.0},
    ]
    for entry: Dictionary in cases:
        var kind: String = entry.kind
        var branch: String = entry.branch
        var move_id: String = entry.move
        var max_hp: int = entry.hp
        var far_dx: float = entry.far_dx
        # 1. Airborne player during Phase 2 entry must still receive the signature opening (including Boss 6).
        var air_actor := NativeSoundBoss.new()
        air_actor.configure({"id": "phase_air_" + kind, "kind": kind, "hp": max_hp}, "", true)
        air_actor.position = Vector2(500.0, 300.0)
        stage.add_child(air_actor)
        air_actor.set_physics_process(false)
        air_actor.arena_min_x = 100.0
        air_actor.arena_max_x = 1100.0
        target.position = Vector2(650.0, 220.0)
        target.velocity = Vector2(0.0, -180.0)
        target.attack_timer = 0.0
        target.heal_timer = 0.0
        air_actor.hp = int(floor(float(max_hp) * 0.5))
        var before: int = air_actor.attack_execution_serial
        for _i in 240:
            air_actor._physics_process(1.0 / 60.0)
            if air_actor.attack_execution_serial != before:
                break
        check(air_actor.battle_phase == 2 and air_actor.last_attack_id == move_id and air_actor.boss_brain.last_branch == branch,
            kind + " triggers Phase 2 signature opener " + move_id + " even against an airborne player")
        check(air_actor.boss_brain.committed_phases.has(2) and not air_actor.boss_brain.intent_allowed(branch),
            kind + " consumes one-shot Phase 2 opener after airborne trigger")
        air_actor._cancel_attack_effects()
        RETIRE.retire_tree(air_actor)
        air_actor.queue_free()

        # 2. Far-range Phase 2 entry (dx = 420px / out-of-opener-range) must never permanently swallow the opener.
        var far_actor := NativeSoundBoss.new()
        far_actor.configure({"id": "phase_far_" + kind, "kind": kind, "hp": max_hp}, "", true)
        far_actor.position = Vector2(260.0, 300.0)
        stage.add_child(far_actor)
        far_actor.set_physics_process(false)
        far_actor.arena_min_x = 100.0
        far_actor.arena_max_x = 1100.0
        target.position = Vector2(260.0 + far_dx, 260.0)
        target.velocity = Vector2(0.0, -180.0)
        far_actor.hp = int(floor(float(max_hp) * 0.5))
        var seen_opener := false
        var preserved_after_gap_closer := true
        var last_serial: int = far_actor.attack_execution_serial
        for _tick in 960:
            far_actor._physics_process(1.0 / 60.0)
            if far_actor.attack_execution_serial != last_serial:
                last_serial = far_actor.attack_execution_serial
                if far_actor.last_attack_id == move_id:
                    seen_opener = true
                    break
                elif far_actor.boss_brain.committed_phases.has(2):
                    preserved_after_gap_closer = false
        check(preserved_after_gap_closer,
            kind + " fallback gap-closer at far range does not prematurely lock committed_phases[2]")
        check(seen_opener and far_actor.boss_brain.committed_phases.has(2),
            kind + " still delivers Phase 2 signature opener " + move_id + " from far range dx=%.0f" % far_dx)
        far_actor._cancel_attack_effects()
        RETIRE.retire_tree(far_actor)
        far_actor.queue_free()
    target.velocity = Vector2.ZERO


func check_bishop_arena_bounds(stage: Stage, target: Target) -> void:
    var actor := NativeSoundBoss.new()
    actor.configure({"id": "bishop_bounds", "kind": "broken_string_gardener", "hp": 22}, "", true)
    actor.position = Vector2(6070.0, 300.0)
    stage.add_child(actor)
    actor.set_physics_process(false)
    actor.arena_min_x = 5670.0
    actor.arena_max_x = 6250.0
    var roots_move: Dictionary = {}
    var cage_move: Dictionary = {}
    for command: Dictionary in actor.ai_commands:
        if command.id == "boss_bishop_roots": roots_move = command
        if command.id == "boss_bishop_cage": cage_move = command
    check(not roots_move.is_empty() and not cage_move.is_empty(), "Bishop exposes roots and cage moves")
    if not roots_move.is_empty() and not cage_move.is_empty():
        var root_margin := float(roots_move.get("radius", 25.0))
        var root_low := actor.arena_min_x + root_margin
        var root_high := actor.arena_max_x - root_margin
        var cage_margin := float(cage_move.get("radius", 32.0))
        var cage_low := actor.arena_min_x + cage_margin
        var cage_high := actor.arena_max_x - cage_margin
        for sample_x: float in [5700.0, 5800.0, 5830.0, 5960.0, 6120.0, 6210.0]:
            actor.attack_target = Vector2(sample_x, 298.0)
            actor.attack_direction = -1 if sample_x < actor.position.x else 1
            actor._spawn_command_effects(roots_move, true)
            var roots: Array = actor.owned_attack_effects.duplicate()
            var roots_ok := roots.size() == 4
            if roots.size() == 4:
                for root_effect in roots:
                    roots_ok = roots_ok and root_effect.global_position.x >= root_low - 0.01 and root_effect.global_position.x <= root_high + 0.01
                roots_ok = roots_ok and roots[0].global_position.x < roots[2].global_position.x and roots[1].global_position.x > roots[3].global_position.x
            check(roots_ok, "boss_bishop_roots stays inside Ch4 arena [%.0f, %.0f] with staggered order at target x=%.0f" % [root_low, root_high, sample_x])
            actor._cancel_attack_effects()

            actor._spawn_command_effects(cage_move, true)
            var pools: Array = actor.owned_attack_effects.duplicate()
            var cage_in_bounds := pools.size() == 4
            var cage_spaced := pools.size() == 4
            var cage_exit_clear := pools.size() == 4
            if pools.size() == 4:
                for i in pools.size():
                    var px: float = pools[i].global_position.x
                    cage_in_bounds = cage_in_bounds and px >= cage_low - 0.01 and px <= cage_high + 0.01
                    cage_exit_clear = cage_exit_clear and absf(px - sample_x) >= 125.0 - 0.5
                    if i > 0:
                        cage_spaced = cage_spaced and absf(px - pools[i - 1].global_position.x) >= cage_margin * 2.0 - 0.5
            check(cage_in_bounds, "boss_bishop_cage stays inside Ch4 arena [%.0f, %.0f] at target x=%.0f" % [cage_low, cage_high, sample_x])
            check(cage_spaced, "boss_bishop_cage avoids stacking near walls at target x=%.0f" % sample_x)
            check(cage_exit_clear, "boss_bishop_cage preserves central exit at target x=%.0f" % sample_x)
            actor._cancel_attack_effects()
    RETIRE.retire_tree(actor)
    actor.queue_free()


func check_shared_blink_landing(stage: Stage, target: Target) -> void:
    var wall := StaticBody2D.new()
    wall.collision_layer = 1
    wall.position = Vector2(250.0, 300.0)
    var wall_col := CollisionShape2D.new()
    var wall_rect := RectangleShape2D.new()
    wall_rect.size = Vector2(24.0, 220.0)
    wall_col.shape = wall_rect
    wall.add_child(wall_col)
    stage.add_child(wall)
    await physics_frame
    await physics_frame

    # 1. Wall standing between actor origin and movement_limits must stop BOTH minor and Boss blinks in front of the wall.
    var minor := ENEMY_ACTOR.new()
    minor.configure({"id": "blink_wall_minor", "kind": "phase_censor", "hp": 6}, "")
    minor.position = Vector2(500.0, 300.0)
    stage.add_child(minor)
    minor.set_physics_process(false)
    minor.hurtbox_size = Vector2(30.0, 44.0)
    minor.hurtbox_offset = Vector2(0.0, -22.0)
    minor.motion_box_size = Vector2(30.0, 44.0)
    minor.motion_box_offset = Vector2(0.0, -22.0)
    minor.spawn_position = Vector2(500.0, 300.0)
    minor.leash_radius = 200.0
    minor.global_position = Vector2(180.0, 300.0)
    minor.attack_direction = 1
    minor.direction = 1
    minor.attack_target = Vector2(500.0, 260.0)
    var minor_blink: Dictionary = {}
    for cmd: Dictionary in minor.ai_commands:
        if cmd.id == "censor_blink": minor_blink = cmd
    await physics_frame
    minor._spawn_command_effects(minor_blink, false)
    check(minor.global_position.x < 238.0, "minor blink stops before solid wall between origin and leash limits without re-clamp tunneling")
    minor._cancel_attack_effects()

    var boss := NativeSoundBoss.new()
    boss.configure({"id": "blink_wall_boss", "kind": "silent_pilgrim_commander", "hp": 22}, "", true)
    boss.position = Vector2(500.0, 300.0)
    stage.add_child(boss)
    boss.set_physics_process(false)
    boss.arena_min_x = 300.0
    boss.arena_max_x = 900.0
    boss.global_position = Vector2(150.0, 300.0)
    boss.direction = 1
    boss.attack_direction = 1
    target.position = Vector2(520.0, 340.0)
    var boss_blink: Dictionary = {}
    for cmd: Dictionary in boss.ai_commands:
        if cmd.id == "boss_bride_mirror": boss_blink = cmd
    await physics_frame
    boss._begin_attack(boss_blink)
    check(boss.boss_blink_destination.x < 238.0, "Boss blink_destination stops before solid wall between origin and arena limits")
    boss._update_windup(float(boss_blink.windup) + 0.01)
    check(boss.global_position.x < 238.0, "Boss mirror_committed_shift stops before solid wall without tunneling into arena limits")
    boss._cancel_attack_effects()
    boss._clear_telegraph()

    wall.queue_free()
    await physics_frame
    await physics_frame

    # 2. Minor enemy with ONLY leash_radius (no platform/arena bounds) clamps blink inside [spawn - leash, spawn + leash].
    minor.arena_min_x = -INF
    minor.arena_max_x = INF
    minor.platform_min_x = -INF
    minor.platform_max_x = INF
    minor.spawn_position = Vector2(500.0, 300.0)
    minor.leash_radius = 240.0
    minor.global_position = Vector2(500.0, 300.0)
    minor.attack_direction = 1
    minor.attack_target = Vector2(1050.0, 260.0)
    minor._spawn_command_effects(minor_blink, false)
    check(is_equal_approx(minor.global_position.x, 740.0), "minor blink honors leash_radius east bound when arena/platform bounds are absent")
    minor._cancel_attack_effects()
    minor.global_position = Vector2(500.0, 300.0)
    minor.attack_direction = -1
    minor.attack_target = Vector2(50.0, 260.0)
    minor._spawn_command_effects(minor_blink, false)
    check(is_equal_approx(minor.global_position.x, 260.0), "minor blink honors leash_radius west bound when arena/platform bounds are absent")
    minor._cancel_attack_effects()

    # 3. Zero-vector shot_dir protection on both minor blink and Boss mirror_committed_shift (origin == attack_target).
    minor.arena_min_x = -INF
    minor.arena_max_x = INF
    minor.platform_min_x = -INF
    minor.platform_max_x = INF
    minor.spawn_position = Vector2(400.0, 300.0)
    minor.leash_radius = 100.0
    minor.global_position = Vector2(500.0, 300.0)
    minor.attack_direction = -1
    minor.direction = -1
    minor.attack_target = Vector2(500.0 - 20.0, 300.0 - 24.0)
    minor._spawn_command_effects(minor_blink, false)
    var minor_shots := minor.owned_attack_effects.filter(func(e): return is_instance_valid(e) and e.effect_kind == "projectile")
    check(is_equal_approx(minor.global_position.x, 500.0) and minor_shots.size() == 1 and minor_shots[0].velocity.length() > 100.0 and signf(minor_shots[0].velocity.x) == -1.0,
        "minor blink falls back to facing unit vector when muzzle coincides with attack_target")
    minor._cancel_attack_effects()

    boss.state = "patrol"
    boss.active_attack = {}
    boss.arena_min_x = 100.0
    boss.arena_max_x = 1100.0
    boss.global_position = Vector2(500.0, 300.0)
    boss.boss_blink_destination = Vector2(500.0, 300.0)
    boss.attack_direction = -1
    boss.direction = -1
    boss.attack_target = Vector2(500.0 - 20.0, 300.0 - 24.0)
    boss._spawn_command_effects(boss_blink, false)
    var boss_shots := boss.owned_attack_effects.filter(func(e): return is_instance_valid(e) and e.effect_kind == "projectile")
    check(boss_shots.size() == 1 and boss_shots[0].velocity.length() > 100.0 and signf(boss_shots[0].velocity.x) == -1.0,
        "Boss mirror_committed_shift falls back to facing unit vector when muzzle coincides with attack_target")
    boss._cancel_attack_effects()

    RETIRE.retire_tree(minor)
    minor.queue_free()
    RETIRE.retire_tree(boss)
    boss.queue_free()
    await physics_frame
