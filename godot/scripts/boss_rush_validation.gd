extends SceneTree
const RUSH:=preload("res://scripts/boss_rush.gd")
const CARD:=preload("res://scripts/title_card.gd")
const ACHIEVEMENTS:=preload("res://scripts/achievements.gd")
const RETIRE:=preload("res://scripts/audio_retirement.gd")
var checks:=0
var failures:=0
var made: Array[Node]=[]
var result:={}
class Stage extends Node:
    var boss_actor: Node
    var demo_complete:=false
    var path:=""
class World extends Node:
    var audio_director:=Node.new()
    var new_journey_dialog:=ConfirmationDialog.new()
    var active_overlay:=""
    func _ready() -> void:add_child(audio_director);add_child(new_journey_dialog)
    func _sync_ui_input_lock() -> void:pass
func _initialize() -> void:call_deferred("run")
func check(ok: bool,label: String) -> void:
    checks+=1
    if not ok:failures+=1;push_error(label)
func frames(count: int=3) -> void:
    for index in count:await process_frame
func physics_ticks(count: int=1) -> void:
    for index in count:
        await physics_frame
        await process_frame
func rush(world: Node,count: int) -> Node:
    var controller:=RUSH.new()
    var paths: Array[String]=[]
    for index in count:paths.append("stage_%d" % index)
    controller.stages=paths
    controller.make_stage=func(path: String):
        var stage:=Stage.new();stage.path=path;made.append(stage);return stage
    controller.make_world=func():return World.new()
    controller.begin(world)
    return controller
func best() -> float:
    var probe:=RUSH.new();var value: float=probe.best();probe.free();return value
func clear(feature: String) -> void:
    var store:=preload("res://scripts/journey_desk_store.gd").new();store.configure(feature,"installation")
    if FileAccess.file_exists(store.path):DirAccess.remove_absolute(ProjectSettings.globalize_path(store.path))
func wait_stage_swap(controller: Node, cleared_stage: Node, max_ms: int=3000) -> void:
    var deadline := Time.get_ticks_msec() + max_ms
    while Time.get_ticks_msec() < deadline and (current_scene == cleared_stage and not controller.done):
        await process_frame
    await frames(2)
func beat(controller: Node, stage: Node) -> void:
    stage.boss_actor=Node.new();stage.add_child(stage.boss_actor)
    await frames(6)
    stage.demo_complete=true
    await frames(1)
    if controller.stage_clear_delay > 0.0:
        var split_count: int = controller.splits.size()
        var stopped_elapsed: float = controller.elapsed
        check(current_scene == stage and controller.clear_wait > 0.0, "defeat holds stage for victory beat instead of same-frame swap")
        await frames(3)
        check(is_equal_approx(controller.elapsed, stopped_elapsed) and controller.splits.size() == split_count, "clock stays stopped during victory beat")
    await wait_stage_swap(controller, stage)
func verify_cumulative_kit_helper() -> void:
    var expected := [
        ["thread_dash"],
        ["thread_dash", "silk_wall_grip"],
        ["thread_dash", "silk_wall_grip", "bell_guard"],
        ["thread_dash", "silk_wall_grip", "bell_guard", "thorn_downstrike", "double_thread_jump"],
        ["thread_dash", "silk_wall_grip", "bell_guard", "thorn_downstrike", "double_thread_jump", "lantern_phase", "echo_hook"],
        ["thread_dash", "silk_wall_grip", "bell_guard", "thorn_downstrike", "double_thread_jump", "lantern_phase", "echo_hook", "crown_resonance"],
    ]
    for idx in range(RUSH.STAGES.size()):
        check(RUSH.cumulative_abilities_for_stage(RUSH.STAGES[idx], idx) == expected[idx],
            "stage %d cumulative permanent kit matches specification" % (idx + 1))
func verify_real_six_stages() -> void:
    var level_boss_script: Variant = load("res://scripts/level_boss.gd")
    var audio_director_script: Variant = load("res://scripts/audio_director.gd")
    var starter := World.new()
    root.add_child(starter)
    current_scene = starter
    await frames(2)
    var controller := RUSH.new()
    controller.make_world = func(): return World.new()
    controller.begin(starter)
    var real_result := {}
    controller.finished.connect(func(value: Dictionary): real_result.merge(value, true))
    for idx in range(RUSH.STAGES.size()):
        # Keep the production 0.8s victory beat on every stage: _process caps
        # delta at 0.25s, so 0.8s guarantees two 2-frame probes never race swap.
        controller.stage_clear_delay = RUSH.VICTORY_HOLD_SECONDS
        var wait_frames := 0
        while (not controller.fighting or not is_instance_valid(controller.scene) or not is_instance_valid(controller.scene.get("boss_actor"))) and wait_frames < 240:
            await physics_ticks(1)
            wait_frames += 1
        var stage: Node = controller.scene
        var boss: Area2D = stage.get("boss_actor") as Area2D if is_instance_valid(stage) else null
        var player: CharacterBody2D = stage.get("player") as CharacterBody2D if is_instance_valid(stage) else null
        var stage_label := "real stage %d (%s)" % [idx + 1, RUSH.STAGES[idx].get_file()]
        check(is_instance_valid(stage) and is_instance_valid(boss) and is_instance_valid(player) and controller.fighting,
            stage_label + " boots Main.tscn and spawns real boss")
        if not (is_instance_valid(stage) and is_instance_valid(boss) and is_instance_valid(player)):
            break
        player.debug_invulnerable = true
        var lock_rect: Rect2 = level_boss_script.boss_arena_lock_rect(stage)
        var min_safe_x := lock_rect.position.x + lock_rect.size.x + 50.0
        check(is_instance_valid(stage.boss_arena_lock_body) and player.camera_focus.locks.has("boss_arena"),
            stage_label + " locks boss arena wall and camera")
        check(player.global_position.x >= min_safe_x,
            stage_label + " places player inside arena safe x (%.1f >= %.1f)" % [player.global_position.x, min_safe_x])
        check(player.dash_unlocked, stage_label + " unlocks thread_dash")
        check(player.wall_grip_unlocked == (idx >= 1), stage_label + " silk_wall_grip cumulative state")
        check(player.bell_guard_unlocked == (idx >= 2), stage_label + " bell_guard cumulative state")
        check(player.thorn_downstrike_unlocked == (idx >= 3) and player.double_jump_unlocked == (idx >= 3),
            stage_label + " thorn_downstrike and double_thread_jump cumulative state")
        check(player.lantern_phase_unlocked == (idx >= 4) and player.thread_grapple_unlocked == (idx >= 4),
            stage_label + " lantern_phase and echo_hook cumulative state")
        check(player.crown_resonance_unlocked == (idx >= 5), stage_label + " crown_resonance cumulative state")
        # 55% phase-2 transition check on real boss.
        var max_hp := int(boss.get("max_hp"))
        var target_p2_hp := maxi(1, int(floor(float(max_hp) * 0.50)))
        var phase_dmg := maxi(1, int(boss.get("hp")) - target_p2_hp)
        var back_dir := int(boss.get("direction")) if int(boss.get("direction")) != 0 else 1
        boss.take_hit(phase_dmg, back_dir)
        await physics_ticks(4)
        check(int(boss.get("battle_phase")) == 2, stage_label + " transitions to phase 2 at <=55% HP")
        # Trial death reset check: arena locks before camera reset and respawns fresh boss.
        var old_boss := boss
        stage._reset_encounters_after_player_death()
        var respawn_frames := 0
        while (not is_instance_valid(stage.get("boss_actor")) or stage.get("boss_actor") == old_boss) and respawn_frames < 60:
            await physics_ticks(1)
            respawn_frames += 1
        var fresh_boss: Area2D = stage.get("boss_actor") as Area2D
        check(is_instance_valid(fresh_boss) and fresh_boss != old_boss and int(fresh_boss.get("battle_phase")) == 1,
            stage_label + " death reset respawns fresh phase-1 boss")
        check(is_instance_valid(stage.boss_arena_lock_body) and player.camera_focus.locks.has("boss_arena") and player.global_position.x >= min_safe_x,
            stage_label + " death reset locks arena and positions player safely before camera reset")
        check(player.dash_unlocked and player.crown_resonance_unlocked == (idx >= 5),
            stage_label + " death reset retains cumulative abilities")
        # Defeat fresh boss and verify victory beat + no ending gates in boss_trial_mode.
        fresh_boss.set("phase_pause", 0.0)
        var kill_dir := int(fresh_boss.get("direction")) if int(fresh_boss.get("direction")) != 0 else 1
        fresh_boss.take_hit(99999, kill_dir)
        await frames(2)
        check(bool(stage.demo_complete), stage_label + " boss defeat sets demo_complete")
        if idx == 5:
            check(not bool(stage.ending_gates_spawned), stage_label + " skips ending gates in boss_trial_mode")
        var frozen_split_count := controller.splits.size()
        var frozen_elapsed := controller.elapsed
        check(frozen_split_count == idx + 1 and current_scene == stage and controller.clear_wait > 0.0,
            stage_label + " records split, freezes clock, and holds stage for victory beat")
        await frames(2)
        check(is_equal_approx(controller.elapsed, frozen_elapsed), stage_label + " clock stays frozen during victory beat")
        await wait_stage_swap(controller, stage, 4000)
    var win_dialog := controller.get_node_or_null("Result") as AcceptDialog
    check(controller.done and win_dialog != null and win_dialog.visible, "real 6-stage boss rush completes with result dialog")
    if win_dialog != null:
        win_dialog.confirmed.emit()
        await frames(2)
    check(real_result.get("cleared") == true and real_result.get("splits", []).size() == 6,
        "real 6-stage boss rush reports clear and 6 splits")
    if is_instance_valid(current_scene):
        RETIRE.retire_tree(current_scene)
        current_scene.queue_free()
    await frames(4)
    if audio_director_script != null:
        audio_director_script._stream_cache.clear()
        audio_director_script._npc_voice_cache.clear()
    await RETIRE.drain(self)
func run() -> void:
    check(RUSH.STAGES.size()==6,"six gatekeepers")
    verify_cumulative_kit_helper()
    for path in RUSH.STAGES:
        var file:=FileAccess.open(path,FileAccess.READ)
        var config: Variant=JSON.parse_string(file.get_as_text()) if file!=null else null
        check(config is Dictionary and config.get("boss") is Dictionary and config.has("boss_checkpoint"),"stage has a gatekeeper and a checkpoint: "+path.get_file())
    check(RUSH.clock_text(0.0)=="0:00.0" and RUSH.clock_text(75.26)=="1:15.2" and RUSH.clock_text(-3.0)=="0:00.0","clock shows minutes, seconds, tenths")
    clear("achievements");clear("boss_rush")
    check(not RUSH.available(),"locked until every gatekeeper has been beaten")
    var record:=ACHIEVEMENTS.new();record.load();record.unlocked["all_gatekeepers"]=1;record.store.write(record.unlocked)
    check(RUSH.available(),"unlocked by the six-gatekeeper achievement")
    # Title card entry.
    var level:=World.new();root.add_child(level);current_scene=level;await frames()
    var card: Node=CARD.open(level,true);await frames()
    check(card.buttons.has("rush") and card.buttons["rush"].text=="首领连战","title card offers the mode once unlocked")
    card.choose("continue");await frames();CARD.shown=false
    # A full clear over three stand-in stages (first stage verifies full 0.8s victory beat).
    made.clear()
    var controller:=rush(level,3);await frames()
    check(is_equal_approx(controller.stage_clear_delay, RUSH.VICTORY_HOLD_SECONDS) and is_equal_approx(RUSH.VICTORY_HOLD_SECONDS, 0.8),
        "default boss rush victory hold is 0.8s")
    check(not is_instance_valid(level) or level.is_queued_for_deletion(),"the journey scene leaves")
    check(made.size()==1 and current_scene==made[0] and made[0].path=="stage_0","the first stage becomes the running scene")
    check(controller.label.text=="1 / 3 · 0:00.0" and not controller.fighting,"clock waits while the stage loads")
    await frames(10)
    check(controller.elapsed==0.0,"no time passes before the gatekeeper stands")
    await beat(controller, made[0])
    check(controller.splits.size()==1 and controller.splits[0]>0.0 and made.size()==2 and current_scene==made[1],"a defeat records a split and loads the next stage")
    var first: float=controller.elapsed
    await frames(6)
    check(controller.elapsed==first,"loading the next stage is off the clock")
    paused=true;made[1].boss_actor=Node.new();made[1].add_child(made[1].boss_actor);await frames(6)
    check(controller.elapsed==first,"a paused game is off the clock")
    controller.stage_clear_delay=0.05
    paused=false;await frames(4);made[1].demo_complete=true;await wait_stage_swap(controller, made[1])
    controller.stage_clear_delay=RUSH.VICTORY_HOLD_SECONDS
    await beat(controller, made[2])
    controller.finished.connect(func(value: Dictionary):result=value)
    var window:=controller.get_node_or_null("Result") as AcceptDialog
    check(controller.done and window!=null and window.visible and window.dialog_text.begins_with("用时 ") and window.dialog_text.ends_with("新纪录"),"the result shows the time and marks a first record")
    check(current_scene is World and current_scene!=level,"the journey scene is back behind the result")
    var total: float=controller.elapsed
    window.confirmed.emit();await frames()
    check(result.get("cleared")==true and result.splits.size()==3 and is_equal_approx(result.seconds,total) and result.record,"result reports the clear, three splits and the record")
    check(is_equal_approx(best(),total),"the best time is kept")
    # A slower clear keeps the record; quitting records nothing.
    made.clear();var again:=rush(current_scene,1);again.stage_clear_delay=0.05;await frames()
    made[0].boss_actor=Node.new();made[0].add_child(made[0].boss_actor);again.elapsed=total+50.0;await frames(3)
    made[0].demo_complete=true;await wait_stage_swap(again, made[0])
    check(not again.get_node("Result").dialog_text.contains("新纪录") and again.get_node("Result").dialog_text.contains("最佳 "+RUSH.clock_text(total)),"a slower clear shows the standing best")
    again.get_node("Result").confirmed.emit();await frames()
    check(is_equal_approx(best(),total),"…and does not replace it")
    made.clear();var unsaved:=rush(current_scene,1);await frames()
    unsaved.store.writer=func(_data: Dictionary):return ERR_FILE_CANT_WRITE
    unsaved.elapsed=total*0.5 if total>0.0 else 0.001;unsaved._finish(true);await frames()
    check(not unsaved.get_node("Result").dialog_text.contains("新纪录"),"a failed record write must not announce a stored new record")
    check(unsaved.get_node("Result").dialog_text.contains("未能保存") and is_equal_approx(best(),total),"a failed record write reports the failure and retains the previous best")
    unsaved.get_node("Result").confirmed.emit();await frames()
    made.clear();var quitter:=rush(current_scene,2);await frames()
    paused=true
    quitter.quit_held=RUSH.QUIT_HOLD;quitter._finish(false);await frames()
    check(not paused and quitter.get_node("Result").has_meta("dialog_focus_bridge"),"quitting boss rush clears paused state and bridges result dialog for gamepad")
    check(quitter.get_node("Result").dialog_text=="已退出连战。" and is_equal_approx(best(),total) and current_scene is World,"quitting returns to the journey and records nothing")
    quitter.get_node("Result").canceled.emit();await frames()
    var store:=preload("res://scripts/journey_desk_store.gd").new();store.configure("boss_rush","installation")
    var file:=FileAccess.open(store.path,FileAccess.WRITE);file.store_string('{"version":1,"payload":{"best_seconds":-1}}');file.close()
    check(best()==0.0,"an invalid record reads as no record")
    current_scene.queue_free();await frames(4)
    if ResourceLoader.exists("res://scenes/Main.tscn"):
        clear("boss_rush")
        await verify_real_six_stages()
    clear("achievements");clear("boss_rush")
    print("BOSS_RUSH checks=%d failures=%d" % [checks,failures])
    call_deferred("quit",1 if failures else 0)
