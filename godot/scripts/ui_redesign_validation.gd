extends SceneTree
var failures := 0
var checks := 0
func _initialize() -> void:call_deferred("run")
func check(value: bool, message: String) -> void:
    checks+=1
    if not value:
        failures+=1
        push_error(message)
func run() -> void:
    var world: Node=load("res://scenes/World.tscn").instantiate()
    world.world_resume=false
    world.world_save_path="user://ui_redesign_validation.json"
    root.add_child(world)
    await preload("res://scripts/world_ready_validation_helper.gd").wait_for(world)
    await process_frame
    world.set_process(false)
    world.player.set_physics_process(false)
    var ui: Control=world.ui_shell
    for dimensions in [Vector2i(1280,720),Vector2i(1600,720),Vector2i(1024,768),Vector2i(960,540)]:
        root.size=dimensions
        await process_frame
        ui._fit_viewport()
        for panel in [ui.bag,ui.build_panel,ui.dialogue,ui.settings,world.map_panel]:
            var bounds: Rect2=panel.get_global_rect()
            check(Rect2(Vector2.ZERO,ui.get_viewport_rect().size).encloses(bounds),"Overlay remains inside viewport at %s: %s" % [dimensions,panel.name])
        check(is_equal_approx(ui.scale.x,ui.scale.y),"UI preserves icon proportions")
    world.player.hp=1
    ui._process(0.0)
    check(ui.health_glyphs.hp==1 and ui.health_glyphs.maximum==world.player.max_hp,"Low health follows player state")
    check(ui.thread_bar.size.y<=8,"Energy meter keeps a thin profile: size=%s minimum=%s" % [ui.thread_bar.size,ui.thread_bar.get_combined_minimum_size()])
    world._toggle_backpack()
    ui._process(0.0)
    check(ui.modal_shade.visible and not ui.hud_card.visible and not ui.tactical_cards[0].visible,"Inventory dims the world and removes competing combat HUD")
    check(world.player.ui_input_locked,"Modal menu prevents accidental combat input")
    world._close_overlays()
    ui._process(0.0)
    check(not ui.modal_shade.visible and ui.hud_card.visible and ui.tactical_cards[0].visible,"Closing restores combat HUD")
    check(not world.player.ui_input_locked,"Closing returns player controls")
    await _quick_action_labels(ui)
    await _dialog_theme(world,ui)
    await _reading_resume(world,ui)
    preload("res://scripts/audio_retirement.gd").retire_tree(world)
    world.free()
    await process_frame;await process_frame
    check(await preload("res://scripts/audio_retirement.gd").drain(self),"UI fixture releases actual dialogue playback")
    for suffix in ["",".tmp",".bak"]:DirAccess.remove_absolute(ProjectSettings.globalize_path("user://ui_redesign_validation.json"+suffix))
    print("UI_REDESIGN_VALIDATION_%s checks=%d failures=%d" % ["PASS" if failures==0 else "FAIL",checks,failures])
    quit(1 if failures else 0)

func _quick_action_labels(ui: Control) -> void:
    const LANGUAGE := preload("res://scripts/ui_language.gd")
    var previous_locale := TranslationServer.get_locale()
    var previous_catalogue: Translation = LANGUAGE.installed
    var previous_continue := TranslationServer.translate("继续旅途")
    var previous_window_size := root.size
    var previous_window_title := root.title
    root.size = Vector2i(960, 600)
    await process_frame
    ui._fit_viewport()
    for locale in ["zh_CN", "en"]:
        check(LANGUAGE.apply(locale), "Switch the production HUD to "+locale)
        ui._refresh_quick_action_bindings()
        await process_frame
        var previous_right := 0.0
        for button: Button in ui.quick_actions:
            var style: StyleBox = button.get_theme_stylebox("normal")
            var label := String(button.tr(button.text))
            var width: float = button.get_theme_font("font").get_string_size(label,
                HORIZONTAL_ALIGNMENT_LEFT, -1, button.get_theme_font_size("font_size")).x
            var inner_width: float = button.size.x - style.get_margin(SIDE_LEFT) - style.get_margin(SIDE_RIGHT)
            check(width <= inner_width, "Default %s quick action shows its full label: %s needs %.1f px, has %.1f" %
                [locale, label, width, inner_width])
            var bounds := button.get_global_rect()
            check(bounds.position.x >= previous_right and Rect2(Vector2.ZERO, ui.get_viewport_rect().size).encloses(bounds),
                "Quick actions stay separate and inside the viewport: "+label)
            previous_right = bounds.end.x
    # The engine locale is not the game's saved language. For example an
    # English OS plus a fresh profile can have no installed game catalogue.
    LANGUAGE.uninstall()
    LANGUAGE.installed = previous_catalogue
    if previous_catalogue != null:
        TranslationServer.add_translation(previous_catalogue)
    if TranslationServer.get_locale() == previous_locale:
        notification(MainLoop.NOTIFICATION_TRANSLATION_CHANGED)
    else:
        TranslationServer.set_locale(previous_locale)
    root.title = previous_window_title
    root.size = previous_window_size
    await process_frame
    ui._fit_viewport()
    ui._refresh_quick_action_bindings()
    check(TranslationServer.get_locale() == previous_locale and LANGUAGE.installed == previous_catalogue
        and TranslationServer.translate("继续旅途") == previous_continue,
        "HUD language check leaves the previous game translation state unchanged")
    check(root.size == previous_window_size and root.title == previous_window_title,
        "HUD language check leaves the next dialog fixture's window unchanged")

func _dialog_theme(world: Node,ui: Control) -> void:
    world._close_overlays()
    world.new_journey_dialog.popup_centered()
    await process_frame
    var confirm: Button = world.new_journey_dialog.get_ok_button()
    var cancel: Button = world.new_journey_dialog.get_cancel_button()
    check(world.new_journey_dialog.get_theme_stylebox("embedded_border").bg_color == Color("101f20"),"Native dialog title frame uses shell ink")
    for button in [confirm,cancel]:
        check(button.get_theme_color("font_color") == ui.IVORY,"Native dialog uses shell body color")
        check(button.get_theme_font_size("font_size") == 17,"Native dialog uses shell button scale")
        var focus: StyleBox = button.get_theme_stylebox("focus")
        check(focus is StyleBoxFlat and focus.border_color == ui.GOLD and focus.border_width_top >= 2,"Native confirmation has a visible copper keyboard focus")
        check(button.get_theme_stylebox("hover") is StyleBoxFlat and button.get_theme_stylebox("pressed") is StyleBoxFlat,"Native confirmation uses ink hover and pressed styles")
    cancel.grab_focus()
    check(cancel.has_focus(),"Native cancel remains keyboard reachable")
    var toggles: Array=ui.settings.find_children("*","CheckButton",true,false)
    check(not toggles.is_empty(),"Settings page has accessibility toggles")
    for toggle in toggles:
        for state in ["normal","hover","pressed","focus"]:
            check(toggle.get_theme_stylebox(state) == ThemeDB.get_default_theme().get_stylebox(state,"CheckButton"),"Native dialog chrome does not box settings toggle "+state)
    await _capture_dialog(world.new_journey_dialog,"new_journey")
    world.new_journey_dialog.hide()
    ui._show_journey_history()
    await process_frame
    check(ui.journey_history_text.get_theme_color("default_color") == ui.IVORY,"Old journey body uses shell ivory")
    for argument in OS.get_cmdline_user_args():
        if argument.begins_with("--u01-capture="):
            ui.journey_history_text.text = "旧旅途阅读展示：记录只供浏览，返回后继续当前旅途。\n停留：盐白书库 · 已访房间与碎钱仍保留。\n".repeat(24)
    await _capture_dialog(ui.journey_history_dialog,"old_journey")
    ui.journey_history_dialog.hide()
    ui._journey_history_closed()

func _capture_dialog(dialog: Window,stem: String) -> void:
    for argument in OS.get_cmdline_user_args():
        if not argument.begins_with("--u01-capture="):continue
        var destination: String = argument.trim_prefix("--u01-capture=")
        DirAccess.make_dir_recursive_absolute(destination)
        for dimensions in [Vector2i(1280,720),Vector2i(960,540)]:
            root.size = dimensions
            dialog.popup_centered()
            for frame in 4:await process_frame
            await RenderingServer.frame_post_draw
            var path: String = destination.path_join("%s_%dx%d.webp" % [stem,dimensions.x,dimensions.y])
            check(root.get_texture().get_image().save_webp(path) == OK,"Save actual dialog capture")

func _reading_resume(world: Node,ui: Control) -> void:
    var speaker:=Area2D.new()
    speaker.name="ReadingResumeFixture"
    speaker.set_meta("npc_id","reading_resume_fixture")
    speaker.set_meta("dialogue_state","first_meet")
    speaker.set_meta("world_displayed_index",0)
    speaker.set_meta("world_displayed_total",1)
    speaker.set_meta("world_line_committed",false)
    world.add_child(speaker)
    var line:="钟声仍记得每一位走过这里的人。".repeat(100)
    var flags: Dictionary=world.story_flags.duplicate(true)
    var money: int=world.currency_count
    world._show_dialogue(speaker,line)
    check(ui.dialogue_continue_button.has_focus(),"Opening dialogue focuses the first conversation action")
    check(ui.dialogue_body.visible_characters==0,"New line starts from its own beginning")
    ui.dialogue_body.visible_characters=800
    world.subtitle_elapsed=world.subtitle_seconds*800.0/line.length()
    await process_frame;await process_frame
    ui.dialogue_scroll.scroll_vertical=120
    await process_frame
    var scroll: int=ui.dialogue_scroll.scroll_vertical
    world._toggle_backpack()
    check(world.story_flags==flags and world.currency_count==money,"Partial subtitle interruption commits no story progress or rewards")
    check(not bool(speaker.get_meta("world_line_committed")),"Unread line remains uncommitted")
    ui.accessibility.subtitle_speed=2.0
    world._show_dialogue(speaker,line)
    await process_frame;await process_frame
    check(ui.dialogue_body.visible_characters==800 and is_equal_approx(world.subtitle_elapsed/world.subtitle_seconds,800.0/line.length()),"Reopen resumes visible characters even after subtitle speed changes")
    check(scroll>0 and ui.dialogue_scroll.scroll_vertical==scroll,"Long paragraph resumes its actual scroll position: saved=%d restored=%d max=%f" % [scroll,ui.dialogue_scroll.scroll_vertical,ui.dialogue_scroll.get_v_scroll_bar().max_value])
    ui.dialogue_route_button.grab_focus()
    world._show_dialogue(speaker,"一条新的短句。")
    check(ui.dialogue_route_button.has_focus(),"Updating an open speaker's line preserves topic focus")
    check(ui.dialogue_body.visible_characters==0,"Changed text never inherits another paragraph's progress")
    world._show_dialogue(speaker,line)
    ui.dialogue_body.visible_characters=-1
    world._commit_world_dialogue()
    check(bool(speaker.get_meta("world_line_committed")) and ui.dialogue_reading_state(speaker,line).is_empty(),"Successful real story commit clears the completed bookmark")
    world._close_overlays()
    check(world.currency_count==money,"Resume and completion cannot create duplicate rewards")
    var memory:=preload("res://scripts/dialogue_reading_memory.gd").new()
    for index in range(100):memory.capture(str(index),10,4,20,false)
    check(memory._entries.size()==64 and memory.restore("0").is_empty(),"Reading history evicts old numeric bookmarks at sixty-four entries")
    var copy:=memory.restore("99");copy.scroll=999
    check(memory.restore("99").scroll==20,"Returned bookmark cannot mutate stored progress")
    memory.capture("99",10,4,20,true)
    check(memory.restore("99").is_empty(),"Committed lines retain no reading bookmark")
    speaker.queue_free()
