extends SceneTree
const CARD:=preload("res://scripts/title_card.gd")
var checks:=0
var failures:=0
class World extends Node:
    var audio_director:=Node.new()
    var ui_shell:=Control.new()
    var new_journey_dialog:=ConfirmationDialog.new()
    var win_label: Label = null
    var active_overlay:=""
    var locks:=0
    var world_mode:=true
    var initial_region_ready:=true
    var world_loading:=false
    var chapter_transitioning:=false
    var save_ok:=true
    var save_calls:=0
    func _ready() -> void:add_child(audio_director);add_child(new_journey_dialog);add_child(ui_shell)
    func _sync_ui_input_lock() -> void:locks+=1
    func _save_world() -> bool:
        save_calls+=1
        return save_ok
func _initialize() -> void:call_deferred("run")
func check(ok: bool,label: String) -> void:
    checks+=1
    if not ok:failures+=1;push_error(label)
func world() -> World:
    var node:=World.new();root.add_child(node);return node
func run() -> void:
    var level:=world();await process_frame
    var none:=PackedStringArray()
    check(not CARD.wanted(level,"x11",none),"a World instantiated by a harness is not the launched scene")
    current_scene=level
    check(CARD.wanted(level,"x11",none),"a launched World wants the title")
    check(not CARD.wanted(level,"headless",none),"headless launch has no title")
    for argument in ["--skip-title","--new-game","--save-slot=2","--script","-s","--quit-after","--quit-after=30"]:
        check(not CARD.wanted(level,"x11",PackedStringArray([argument])),"automation argument skips the title: "+argument)
    check(CARD.present(level,true)==null and not paused,"this headless run shows nothing and does not pause")
    # Returning journey: three choices, world held, music node kept alive.
    var card: Node=CARD.open(level,true);await process_frame
    check(paused and level.audio_director.process_mode==Node.PROCESS_MODE_ALWAYS,"world held, music keeps processing")
    check(not level.ui_shell.visible,"title hides gameplay HUD and toasts")
    check(card.process_mode==Node.PROCESS_MODE_ALWAYS and card.buttons.keys()==["continue","new","achievements","quit"],"card stays responsive with its choices")
    check(card.buttons["continue"].text=="继续旅途" and card.buttons["continue"].has_focus(),"continue is focused for keyboard and gamepad")
    check(not CARD.wanted(level,"x11",none),"the title is shown once per run")
    var picked: Array[String]=[]
    card.chosen.connect(func(action: String):picked.append(action))
    card.buttons["continue"].pressed.emit();await process_frame
    check(picked==["continue"] and not paused and not is_instance_valid(card),"continue releases the world and removes the card")
    check(level.audio_director.process_mode==Node.PROCESS_MODE_INHERIT and level.active_overlay=="","continue restores audio processing and opens nothing")
    check(level.ui_shell.visible,"continue restores the visible gameplay HUD")
    level.ui_shell.hide()
    card=CARD.open(level,true);await process_frame
    card.choose("continue");await process_frame
    check(not level.ui_shell.visible,"release preserves an already-hidden gameplay HUD")
    level.ui_shell.show()
    # New journey goes through the existing confirmation.
    card=CARD.open(level,true);await process_frame
    card.buttons["new"].pressed.emit()
    card.choose("new")
    check(level.locks==1,"a card being removed ignores further presses")
    await process_frame
    check(not paused and level.new_journey_dialog.visible and level.active_overlay=="new_journey","new journey opens the existing confirmation with input locked")
    level.new_journey_dialog.hide()
    # First launch: nothing to replace.
    level.active_overlay=""
    card=CARD.open(level,false);await process_frame
    check(card.buttons.keys()==["continue","achievements","quit"] and card.buttons["continue"].text=="开始旅途","first launch has no journey to replace")
    card.buttons["continue"].pressed.emit();await process_frame
    check(not paused,"start releases the world")
    CARD.shown=false
    # Pause menu holds the world without triggering ui_input_locked (preserving active heals) and restores audio mode.
    if FileAccess.file_exists("res://scripts/pause_menu.gd"):
        var pause_script: Variant=load("res://scripts/pause_menu.gd")
        var pause_menu: Node=pause_script.open(level);await process_frame
        check(paused and pause_script.is_open(level) and level.audio_director.process_mode==Node.PROCESS_MODE_ALWAYS,"pause menu holds world while keeping audio processing")
        check(level.locks==1 and level.active_overlay=="","pause menu does not trigger ui_input_locked or cancel active heals")
        # Save failure must abort both return-to-title and quit instead of discarding unsaved progress.
        level.save_ok=false
        var closed_actions: Array[String]=[]
        pause_menu.closed.connect(func(action: String):closed_actions.append(action))
        pause_menu.buttons["title"].pressed.emit();await process_frame
        check(paused and pause_script.is_open(level) and closed_actions.is_empty() and level.get_node_or_null("TitleCard")==null,"save failure aborts return-to-title and keeps pause menu open")
        check(pause_menu.status_label.visible and pause_menu.buttons["discard_leave"].visible,"save failure shows warning and explicit discard escape hatch")
        pause_menu.buttons["quit"].pressed.emit();await process_frame
        check(paused and pause_script.is_open(level) and closed_actions.is_empty(),"save failure aborts quit without losing unsaved progress")
        # Once saving succeeds, returning to title proceeds cleanly.
        level.save_ok=true
        pause_menu.buttons["title"].pressed.emit();await process_frame
        check(not pause_script.is_open(level) and closed_actions==["title"] and level.get_node_or_null("TitleCard")!=null,"successful save closes pause menu and opens title card")
        var reopened_card: Node=level.get_node_or_null("TitleCard")
        if reopened_card!=null:
            reopened_card.buttons["continue"].pressed.emit();await process_frame
        CARD.shown=false
        # Re-open and verify resume still releases pause menu cleanly and sets same-frame suppress guard.
        pause_menu=pause_script.open(level);await process_frame
        pause_menu.buttons["resume"].pressed.emit();await process_frame
        check(not paused and not pause_script.is_open(level) and level.audio_director.process_mode==Node.PROCESS_MODE_INHERIT,"resume releases pause menu cleanly")
        check(int(level.get_meta("pause_suppress_frame",-1))>=0,"closing pause menu records same-frame reopen suppression")
        # Freeing PauseMenu while holding pause (e.g. scene swap) must not leave tree paused.
        pause_menu=pause_script.open(level);await process_frame
        check(paused,"pause menu holds pause before external removal")
        level.remove_child(pause_menu);pause_menu.queue_free();await process_frame
        check(not paused and level.audio_director.process_mode==Node.PROCESS_MODE_INHERIT,"external pause menu exit releases pause cleanly")
    # Title card slot summary uses play_seconds and compact 2-line layout.
    var probe_card: Node=CARD.new()
    var slot_text: String=probe_card._slot_summary({"slot":2,"exists":true,"valid":true,"region_id":"demo_ch02_rain_foundry_canal","completion":45,"play_seconds":3720},false)
    check(slot_text.count("\n")==1 and slot_text.contains("45%") and slot_text.contains("1:02"),"slot summary renders compact 2-line region, completion, and real playtime")
    check(probe_card._language_button_label().contains("EN"),"title card language button exposes EN cue for non-Chinese players")
    probe_card.free()
    # Unchanged duplicate save preserves independent valid .bak predecessor.
    var ws_script: Variant=load("res://scripts/world_state.gd")
    var test_save:="user://title_card_dup_bak_test.json"
    for suffix in ["",".bak",".tmp",".bak.pending"]:
        if FileAccess.file_exists(test_save+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(test_save+suffix))
    var writer: RefCounted=ws_script.new()
    var s0: Dictionary=writer.data.duplicate(true);s0.currency=10
    var s1: Dictionary=writer.data.duplicate(true);s1.currency=25
    check(writer.write_candidate(s0,test_save) and writer.write_candidate(s1,test_save),"two distinct saves install primary and predecessor backup")
    var bak_before:=FileAccess.get_file_as_string(test_save+".bak")
    check(writer.write_candidate(s1,test_save) and FileAccess.get_file_as_string(test_save+".bak")==bak_before,"duplicate unchanged save preserves predecessor .bak intact")
    for suffix in ["",".bak",".tmp",".bak.pending"]:
        if FileAccess.file_exists(test_save+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(test_save+suffix))
    # Win banner auto-fades after 6.5s.
    if FileAccess.file_exists("res://scripts/level_hud.gd"):
        var hud_script: Variant=load("res://scripts/level_hud.gd")
        var win := Label.new()
        win.text = "守门者已败"
        win.visible = true
        level.win_label = win
        hud_script.tick_win_label(level, 0.1)
        check(win.visible and is_equal_approx(win.modulate.a, 1.0), "win banner stays fully visible immediately")
        hud_script.tick_win_label(level, 5.75)
        check(win.visible and win.modulate.a < 0.75 and win.modulate.a > 0.25, "win banner fades smoothly after 5 seconds")
        hud_script.tick_win_label(level, 1.0)
        check(not win.visible and is_equal_approx(win.modulate.a, 1.0), "win banner hides after fade completes")
        level.win_label = null
        win.free()
    level.queue_free();await process_frame
    print("TITLE_CARD checks=%d failures=%d" % [checks,failures])
    call_deferred("quit",1 if failures else 0)
