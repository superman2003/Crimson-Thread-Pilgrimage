extends SceneTree
const CARD:=preload("res://scripts/title_card.gd")
var checks:=0
var failures:=0
class World extends Node:
    var audio_director:=Node.new()
    var ui_shell:=Control.new()
    var settings_panel:=Control.new()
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
    func _ready() -> void:
        settings_panel.visible=false
        ui_shell.add_child(settings_panel)
        add_child(audio_director);add_child(new_journey_dialog);add_child(ui_shell)
    func _sync_ui_input_lock() -> void:locks+=1
    func _toggle_audio_settings() -> void:
        if active_overlay=="settings":
            _close_overlays()
            return
        active_overlay="settings"
        settings_panel.visible=true
        _sync_ui_input_lock()
    func _close_overlays() -> void:
        active_overlay=""
        settings_panel.visible=false
        _sync_ui_input_lock()
    func _save_world() -> bool:
        save_calls+=1
        return save_ok
class MockCreditsReader extends Node:
    var window: AcceptDialog
    func _ready() -> void:
        name="CreditsReader"
        window=AcceptDialog.new()
        add_child(window)
    func open() -> void:
        window.popup_centered()
class MockPhotoWorld extends Node2D:
    var initial_region_ready:=true
    var active_overlay:="settings"
    var world_loading:=false
    var chapter_transitioning:=false
    var player: CharacterBody2D
    var ui_shell: Control
    func _ready() -> void:
        player=CharacterBody2D.new()
        add_child(player)
        var cam:=Camera2D.new()
        cam.name="Camera2D"
        player.add_child(cam)
        cam.make_current()
        ui_shell=Control.new()
        ui_shell.theme=Theme.new()
        add_child(ui_shell)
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
    var expected_region := "铸雨渠" if ResourceLoader.exists("res://scripts/save_inspector.gd") else "旧旅途区域"
    check(slot_text.count("\n")==1 and slot_text.contains(expected_region) and slot_text.contains("45%") and slot_text.contains("1:02"),"slot summary renders compact 2-line region, completion, and real playtime")
    check(probe_card._language_button_label().contains("EN"),"title card language button exposes EN cue for non-Chinese players")
    probe_card.free()
    # Static PCK (.gdc) compatibility guard: title_card.gd must never probe res://scripts/*.gd with FileAccess.file_exists.
    var card_source := FileAccess.get_file_as_string("res://scripts/title_card.gd")
    var forbidden_script_probe := false
    for line in card_source.split("\n"):
        if line.contains("FileAccess.file_exists") and (line.contains("res://scripts/") or line.contains(".gd")):
            forbidden_script_probe = true
    check(not forbidden_script_probe,"title_card.gd never uses FileAccess.file_exists for res://scripts/*.gd")
    check(card_source.contains('ResourceLoader.exists("res://scripts/save_inspector.gd")')
        and card_source.contains('ResourceLoader.exists("res://scripts/display_dialog.gd")')
        and card_source.contains('ResourceLoader.exists("res://scripts/ui_language.gd")')
        and card_source.contains('ResourceLoader.exists("res://scripts/settings_dialog_layout.gd")'),
        "title_card.gd gates dynamic script loads through ResourceLoader.exists for exported PCK compatibility")
    # Returning from Settings / Credits to TitleCard or PauseMenu instead of dropping into unpaused world.
    var credits_desk := MockCreditsReader.new()
    level.ui_shell.add_child(credits_desk)
    var locks_before_settings := level.locks
    card=CARD.open(level,true);card.launch_card=true;await process_frame
    card._choose_utility("settings");await process_frame
    check(not is_instance_valid(card) and not paused and level.settings_panel.visible and level.active_overlay=="settings","opening settings from title card releases title and shows settings")
    level._close_overlays();await process_frame;await process_frame
    var returned_title: Node = level.get_node_or_null("TitleCard")
    check(returned_title!=null and paused and returned_title.launch_card and not level.ui_shell.visible,"closing settings opened from title card smoothly returns to title card and re-pauses")
    if returned_title!=null:
        returned_title._choose_utility("credits");await process_frame;await process_frame
        check(credits_desk.window.visible and level.settings_panel.visible,"opening credits from title card opens credits reader")
        credits_desk.window.hide();await process_frame;await process_frame;await process_frame
        var after_credits: Node = level.get_node_or_null("TitleCard")
        check(after_credits!=null and paused and not level.settings_panel.visible,"closing credits opened from title card returns cleanly to title card")
        if after_credits!=null:
            after_credits._choose_utility("settings");await process_frame
            # Switching directly to another overlay cancels the return-to-title watcher.
            level.active_overlay="backpack";level.settings_panel.visible=false;await process_frame;await process_frame
            check(level.get_node_or_null("TitleCard")==null and not paused,"switching from settings to another overlay does not falsely reopen title card")
            level._close_overlays();await process_frame
    if ResourceLoader.exists("res://scripts/pause_menu.gd"):
        var pause_script: Variant=load("res://scripts/pause_menu.gd")
        var pm: Node=pause_script.open(level);await process_frame
        pm.choose("settings");await process_frame
        check(not pause_script.is_open(level) and not paused and level.settings_panel.visible and level.active_overlay=="settings","opening settings from pause menu opens settings cleanly")
        level._close_overlays();await process_frame;await process_frame
        check(pause_script.is_open(level) and paused,"closing settings opened from pause menu smoothly returns to pause menu")
        var returned_pause: Node = level.get_node_or_null("PauseMenu")
        if returned_pause!=null:
            returned_pause.choose("resume");await process_frame
    check(level.locks > locks_before_settings,"settings return checks exercised real overlay lock synchronization")
    # Non-Chinese OS first-launch visual language cue without writing any saved preference.
    var lang_store := preload("res://scripts/journey_desk_store.gd").new()
    lang_store.configure("language","installation")
    var had_lang_file := FileAccess.file_exists(lang_store.path)
    var saved_lang_bytes := FileAccess.get_file_as_bytes(lang_store.path) if had_lang_file else PackedByteArray()
    if had_lang_file:
        DirAccess.remove_absolute(ProjectSettings.globalize_path(lang_store.path))
    var en_card: Node = CARD.new()
    en_card.locale_override = "en_US"
    en_card.setup(level,false);level.add_child(en_card);await process_frame
    check(en_card._needs_language_cue() and en_card.utility_buttons["language"].text == "English (EN)" and en_card.language_cue_label.visible and en_card.utility_buttons["language"].has_theme_stylebox_override("normal"),
        "non-Chinese OS first launch highlights the English switch cue on title card")
    check(not FileAccess.file_exists(lang_store.path),"first-launch visual language cue does not alter or persist saved language")
    en_card.queue_free();await process_frame
    var zh_card: Node = CARD.new()
    zh_card.locale_override = "zh_CN"
    zh_card.setup(level,false);level.add_child(zh_card);await process_frame
    check(not zh_card._needs_language_cue() and zh_card.utility_buttons["language"].text == "语言：中文 / EN" and not zh_card.language_cue_label.visible,
        "Chinese OS launch keeps default bilingual button without extra cue")
    zh_card.queue_free();await process_frame
    if had_lang_file:
        var restore_lang := FileAccess.open(lang_store.path,FileAccess.WRITE)
        if restore_lang!=null:
            restore_lang.store_buffer(saved_lang_bytes);restore_lang.close()
    # Photo session native Window mounts the game's UI theme from ui_shell.
    if ResourceLoader.exists("res://journey/photo/session.gd"):
        var photo_world := MockPhotoWorld.new();root.add_child(photo_world);await process_frame
        var photo_session: Node = load("res://journey/photo/session.gd").new();root.add_child(photo_session)
        var photo_outcome: Dictionary = photo_session.begin(photo_world,{})
        check(bool(photo_outcome.get("ok",false)) and photo_session.controls!=null and photo_session.controls.theme==photo_world.ui_shell.theme,
            "photo mode control Window mounts the game UI theme")
        photo_session.end();photo_session.queue_free();photo_world.queue_free();await process_frame
    CARD.shown=false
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
