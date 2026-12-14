extends SceneTree
const LEVEL_HOST := preload("res://scripts/level_host.gd")
var failures:=0
func _initialize() -> void:call_deferred("run")
func check(value: bool,message: String) -> void:
    if not value:
        failures+=1
        push_error(message)
func click_id(ui: Control,id: String) -> bool:
    for child in ui.build_grid.get_children():
        if child is Button and String(child.get_meta("build_id",""))==id:
            child.pressed.emit()
            return true
    return false
func run() -> void:
    var main: Node=load("res://scenes/World.tscn").instantiate()
    main.world_save_path="user://ui_world_integration_validation.json"
    main.world_resume=false
    root.add_child(main)
    await preload("res://scripts/world_ready_validation_helper.gd").wait_for(main)
    await process_frame
    main._toggle_build()
    main.ui_shell._open_resupply_planner()
    var remembered: ConfirmationDialog=main.ui_shell.resupply_planner
    check(remembered.memory.journey_key==main.world_save_path and not remembered.save_plan_button.disabled and not remembered.load_plan_button.disabled,"real World resupply dialog scopes its remember/load controls to this journey")
    remembered.hide();main._close_overlays()
    main.set_process(false)
    main.player.set_physics_process(false)
    for enemy in get_nodes_in_group("enemy"):enemy.set_physics_process(false)
    var ui: Control=main.ui_shell
    var shrine: Area2D
    for child in LEVEL_HOST.children(main):
        if child is Area2D and String(child.get_meta("kind",""))=="save_point":
            shrine=child
            break
    check(shrine!=null,"Live fixture locates an actual world save point for workstation-only build actions")
    if shrine!=null:main.player.global_position=shrine.global_position
    check(main.is_near_shrine(),"Production shrine proximity adapter enables workstation editing")
    main._toggle_build()
    check(main.active_overlay=="build" and ui.build_panel.visible,"B runtime adapter opens exclusive live build panel")
    check(main.player.ui_input_locked,"Live build overlay locks gameplay input")
    var rev_before: int = main.build_system.state_revision
    var sig_before: Array = main.build_system.hud_state_signature()
    main.story_flags["tool_mine_found"]=true
    main.inventory_counts["relic_tool_mine"]=1
    main.build_system.sync_progress(main.inventory_counts,String(main.config.get("id","")),main.story_flags)
    ui.build_category="战具"
    ui.build_assign_slot=0
    ui.refresh_build()
    check(click_id(ui,"mine"),"Tool button is accessible by real build ID")
    check(main.build_system.state.tool=="mine","Click changes actual selected tool")
    check(main.build_system.state_revision > rev_before and main.build_system.hud_state_signature() != sig_before,"BuildSystem increments state_revision and updates O(1) HUD signature on mutations")
    ui.build_category="构筑"
    ui.refresh_build()
    (ui.build_grid.get_child(1) as Button).pressed.emit()
    check(main.build_system.state.loadouts.has("巡礼方案 1"),"Visible save action records real build plan")
    check(main.world_state.last_error.is_empty(),"Build UI writes valid world state: "+main.world_state.last_error)
    var saved: RefCounted=load("res://scripts/world_state.gd").new()
    check(saved.read(main.world_save_path),"Build buttons save readable world state to disk")
    check(saved.data.build_state.tool=="mine" and saved.data.build_state.loadouts.has("巡礼方案 1"),"Disk world state restores selected tool and saved loadout")
    main._close_overlays()
    check(not ui.build_panel.visible and not main.player.ui_input_locked,"Closing build releases overlay and gameplay lock")
    main._toggle_backpack()
    ui.bag_category="旅记"
    main.story_flags["quest_bring_names_started"]=true
    main.story_flags["evidence_known_testimony_01"]=true
    ui.refresh_inventory()
    var journal_text:=""
    for record in ui.bag_grid.get_children():journal_text+=String((record as Button).text)+"\n"
    journal_text+="\n"+ui.bag_description.text
    # N05 adds the main line as the first record.
    check(ui.bag_grid.get_child_count()==7 and String((ui.bag_grid.get_child(0) as Button).text).contains("主线") and journal_text.contains("把名字带回来") and journal_text.contains("苔钟庭的自愿抵押"),"Live journal shows main line, four teaching notes, encountered quest and known evidence")
    check(not journal_text.contains("雨铸渠的工匠名字") and not journal_text.contains("雨泵侧室的锤语"),"Live journal withholds unencountered evidence titles and location hints")
    check(ui.bag_description.text.length()>0,"Journal selection supplies readable clue or task phase")
    # UI-02: layered Esc from focused journal_search exits search first before closing backpack.
    ui.journal_search.grab_focus()
    await process_frame
    check(ui.is_text_entry_focused(),"journal_search holds text-entry focus")
    var esc_press := InputEventKey.new()
    esc_press.keycode = KEY_ESCAPE
    esc_press.physical_keycode = KEY_ESCAPE
    esc_press.pressed = true
    ui._input(esc_press)
    await process_frame
    check(not ui.is_text_entry_focused() and main.active_overlay == "backpack" and ui.bag.visible,"first Esc exits journal_search focus without closing backpack")
    main._close_overlays()
    await preload("res://scripts/journal_records_validation.gd").new().run(main,self,check)
    await preload("res://scripts/protagonist_voice_validation.gd").new().run(main,self,check)
    preload("res://scripts/combat_hud_readiness_validation.gd").new().run(main,check)
    preload("res://scripts/hud_occlusion_checks.gd").new().run(main,check)
    await compact_hud_and_settings_layout(main)
    await r3_hud_vitality_and_banners(main)
    await r5_filigree_spool_sockets_and_medallions(main)
    await boss_hud_retirement(main)
    main._toggle_audio_settings()
    await process_frame
    ui._process(0.0)
    check(ui.settings.visible and ui.save_slot_buttons.size()==3,"Live settings expose all save slots")
    check(ui.dialogue_body.get_parent()==ui.dialogue_scroll,"Long dialogue lives in scrollable viewport")
    var reader: HBoxContainer=ui.dialogue.get_node("DialogueReader")
    ui.dialogue_body.text="长文本无障碍验证。".repeat(60)
    ui.dialogue_body.visible_characters=2
    reader.reveal_button.pressed.emit()
    check(ui.dialogue_body.visible_characters==2,"hidden reader cannot reveal a stale speaker")
    var reader_speaker:=Area2D.new()
    main.add_child(reader_speaker)
    main.active_overlay="dialogue"
    ui.settings.hide();ui.dialogue.show();ui.dialogue_area=reader_speaker
    var mark:=ui.dialogue.get_node_or_null("DialogueReadingFocus") as ColorRect
    ui.dialogue_scroll.grab_focus()
    check(mark!=null and mark.is_visible_in_tree() and mark.mouse_filter==Control.MOUSE_FILTER_IGNORE and not mark.get_rect().intersects(ui.dialogue_scroll.get_rect()),"Reading focus is visible outside dialogue text without taking pointer input")
    ui.dialogue_continue_button.grab_focus()
    check(mark!=null and not mark.visible and ui.dialogue_continue_button.has_focus(),"Leaving the text hides its reading focus")
    var reader_flags: Dictionary=main.story_flags.duplicate(true)
    var reader_inventory: Dictionary=main.inventory_counts.duplicate(true)
    var reader_wallet: int=main.currency_count
    ui.dialogue_body.visible_characters=2
    reader.refresh()
    reader.reveal_button.pressed.emit()
    check(ui.dialogue_body.visible_characters==-1 and main.subtitle_elapsed==main.subtitle_seconds,"reader reveal completes only the current subtitle")
    check(main.story_flags==reader_flags and main.inventory_counts==reader_inventory and main.currency_count==reader_wallet,"reader reveal cannot commit dialogue progress or rewards")
    reader.refresh()
    check(reader.reveal_button.disabled and reader.progress.text.contains("逐字 100%"),"completed text disables redundant reveal and shows reading progress")
    await process_frame
    check(ui.dialogue_body.get_minimum_size().y>ui.dialogue_scroll.size.y,"Oversize dialogue expands within scrollable container")
    reader.turn(1)
    check(ui.dialogue_scroll.scroll_vertical>0,"reader page button scrolls actual oversized dialogue")
    reader.turn(-1)
    check(ui.dialogue_scroll.scroll_vertical==0,"reader page up returns to the top within bounds")
    reader.refresh()
    check(reader.previous_button.disabled and Rect2(Vector2.ZERO,ui.dialogue.size).encloses(reader.get_rect()),"reader controls fit the dialogue panel and disable the top boundary")
    ui.dialogue.hide();ui.dialogue_area=null;reader_speaker.free()
    main.active_overlay="settings";ui.settings.show()
    var saved_bytes := FileAccess.get_file_as_bytes(main.world_save_path)
    check(DirAccess.copy_absolute(ProjectSettings.globalize_path(main.world_save_path),ProjectSettings.globalize_path(main.world_save_path+".previous"))==OK,"history UI fixture preserves a journey")
    ui.journey_history_button.pressed.emit()
    await process_frame
    check(ui.journey_history_dialog.visible and ui.is_browsing_journey_history(),"settings history button opens an input-isolated browser")
    check(ui.journey_history_text.text.contains("只读浏览") and ui.journey_history_text.text.contains("苔钟庭"),"browser displays the archived progress in Chinese")
    check(FileAccess.get_file_as_bytes(main.world_save_path)==saved_bytes and not main.chapter_transitioning,"browsing never replaces or reloads the active journey")
    ui.journey_history_dialog.hide()
    ui.journey_history_dialog.canceled.emit()
    check(ui.is_browsing_journey_history(),"closing browser blocks the same-frame Escape from closing settings")
    await process_frame
    check(not ui.is_browsing_journey_history() and main.active_overlay=="settings","browser returns to settings after its capture frame")
    DirAccess.remove_absolute(ProjectSettings.globalize_path(main.world_save_path+".previous"))
    main.free()
    await process_frame
    for suffix in ["",".tmp",".bak"]:DirAccess.remove_absolute(ProjectSettings.globalize_path("user://ui_world_integration_validation.json"+suffix))
    print("UI_WORLD_INTEGRATION_VALIDATION_%s failures=%d" % ["PASS" if failures==0 else "FAIL",failures])
    quit(1 if failures else 0)

## Component fixture: production Boss death and its normal dissolve, not a
## natural boss clear. Keep the freed reference until the HUD has used it.
func boss_hud_retirement(main: Node) -> void:
    const MOTION := preload("res://scripts/decorative_motion.gd")
    var saved_motion := MOTION.enabled
    MOTION.enabled = true
    main._close_overlays()
    main._spawn_boss()
    var actor: Node=main.boss_actor
    actor.set_physics_process(false)
    var ui: Control=main.ui_shell
    ui._process(0.05)
    check(ui.boss_bar.visible and ui.boss_name.visible and ui.boss_bar.value==actor.hp,"Boss HUD reads the actual live actor")
    check(ui.boss_bar_chrome.visible and ui.boss_bar_trail.visible,"Boss HUD mounts engraved copper frame and delayed trail bar")
    check(ui.boss_intro_banner.visible and ui.boss_intro_banner.mouse_filter == Control.MOUSE_FILTER_IGNORE,"Boss entry triggers non-blocking carved nameplate")
    main._toast("试炼开始 · 守门者已苏醒。")
    ui._process(0.016)
    check(ui.toast.visible and not ui.toast.get_rect().intersects(ui.boss_intro_banner.get_rect()) and ui.toast.position.y >= ui.boss_intro_banner.position.y + ui.boss_intro_banner.size.y,
        "toast dynamically clears BossIntroBanner without overlapping it (toast_y=%.1f intro_end=%.1f)" % [ui.toast.position.y, ui.boss_intro_banner.position.y + ui.boss_intro_banner.size.y])
    const RITUAL_SETPIECES := preload("res://scripts/ritual_setpieces.gd")
    var ritual := RITUAL_SETPIECES.play_boss_calligraphy_intro(main)
    ui._process(0.016)
    check(is_instance_valid(ritual) and ritual.boss_calligraphy_active and not ui.boss_intro_banner.visible,
        "Boss calligraphy replaces the fallback entry nameplate")
    check(ui.boss_bar.visible and ui.boss_name.visible and ui.boss_bar.value == actor.hp,
        "Boss calligraphy never hides health or movement information")
    RITUAL_SETPIECES.dismiss_boss_calligraphy_intro(main)
    ui._process(0.016)
    check(not ui.boss_intro_banner.visible, "the same boss does not reintroduce itself after calligraphy dismisses")
    var had_phase_thresh: bool = actor.ai_profile.has("phase_threshold")
    var saved_phase_thresh: Variant = actor.ai_profile.get("phase_threshold", 0.55)
    actor.ai_profile["phase_threshold"] = 0.65
    ui._process(0.016)
    check(ui.boss_bar_chrome.phase_marks.size() == 1 and is_equal_approx(ui.boss_bar_chrome.phase_marks[0], 0.65),
        "regular Boss bar notch reads actor.ai_profile.phase_threshold dynamically")
    if had_phase_thresh:
        actor.ai_profile["phase_threshold"] = saved_phase_thresh
    else:
        actor.ai_profile.erase("phase_threshold")
    # Delayed gold damage trail catches up smoothly over ~350ms.
    var saved_hp: int = int(actor.hp)
    actor.hp = maxi(1, saved_hp - maxi(2, int(actor.max_hp / 5)))
    ui._process(0.05)
    check(ui.boss_bar_trail.trail_ratio > ui.boss_bar_trail.hp_ratio + 0.01,"Boss damage leaves a lagging gold trail behind the health bar")
    ui._process(0.40)
    check(is_equal_approx(ui.boss_bar_trail.trail_ratio, ui.boss_bar_trail.hp_ratio),"Boss damage trail settles to current health after 350ms")
    # Isolated display fixture: physics is paused, so explicitly publish the
    # same committed phase and marks as the real 125-HP Crown encounter.
    # The separate Crown overhaul suite exercises the actor's transitions.
    var saved_kind: String = String(actor.kind)
    var saved_max_hp: int = int(actor.max_hp)
    var saved_phase: int = int(actor.battle_phase)
    var saved_profile: Dictionary = actor.ai_profile
    actor.kind = "silent_crown_core"
    actor.ai_profile = {"phase_threshold": 0.66, "phase_three_threshold": 0.33}
    actor.max_hp = 125
    actor.hp = 125
    actor.battle_phase = 1
    ui._process(0.016)
    var marks: PackedFloat32Array = ui.boss_bar_chrome.phase_marks
    check(ui.boss_name.text.contains("第一乐章") and marks.size() == 2
        and is_equal_approx(marks[0], 0.33) and is_equal_approx(marks[1], 0.66),
        "Crown full HP shows First Movement and the two authored phase marks")
    actor.hp = 83
    ui._process(0.016)
    check(ui.boss_name.text.contains("第一乐章"), "Crown HUD stays on the actual First Movement at 83 HP")
    actor.hp = 82
    ui._process(0.016)
    check(ui.boss_name.text.contains("第一乐章"), "HP alone cannot move the Crown HUD before combat commits Phase II")
    actor.battle_phase = 2
    ui._process(0.016)
    check(ui.boss_name.text.contains("第二乐章"), "Crown HUD shows Second Movement once combat commits Phase II")
    actor.hp = 42
    ui._process(0.016)
    check(ui.boss_name.text.contains("第二乐章"), "Crown HUD holds Second Movement across 42 HP")
    actor.hp = 41
    actor.battle_phase = 3
    ui._process(0.016)
    check(ui.boss_name.text.contains("第三乐章"), "Crown HUD shows Third Movement once combat commits Phase III")
    actor.kind = saved_kind
    actor.ai_profile = saved_profile
    actor.max_hp = saved_max_hp
    actor.battle_phase = saved_phase
    actor.hp = saved_hp
    ui._process(2.5)
    check(not ui.boss_intro_banner.visible,"Boss intro nameplate fades away automatically after 2.2s")
    actor.take_hit(actor.hp,1)
    ui._process(0.0)
    check(main.demo_complete and not ui.boss_bar.visible and not ui.boss_name.visible and not ui.boss_bar_chrome.visible and not ui.boss_bar_trail.visible,"Boss defeat hides its HUD during the original dissolve")
    for frame in 120:
        await physics_frame
        await process_frame
        if not is_instance_valid(actor):break
    check(not is_instance_valid(main.boss_actor),"Production dissolve leaves the actual freed Boss reference in the fixture")
    var reward: String=String(main.config.boss.get("reward_item","crown_splinter"))
    main.story_flags["ui_pin_"+reward]=true
    ui.pinned.text="before retired Boss refresh"
    ui._process(0.0)
    check(not ui.boss_bar.visible and not ui.boss_name.visible,"Boss HUD remains hidden after its actor is freed")
    check(ui.pinned.text=="旅记 · "+main._item_display_name(reward),"HUD continues to refresh the journal after Boss retirement")
    MOTION.enabled = saved_motion


func r3_hud_vitality_and_banners(main: Node) -> void:
    const MOTION := preload("res://scripts/decorative_motion.gd")
    const LANGUAGE := preload("res://scripts/ui_language.gd")
    var ui: Control = main.ui_shell
    var player: Node = main.player
    var saved_motion := MOTION.enabled
    var saved_hp: int = int(player.hp)
    var saved_energy: int = int(player.energy)
    var saved_currency: int = int(main.currency_count)
    var saved_build: Dictionary = main.build_system.serialize()
    var saved_locale := TranslationServer.get_locale()
    var saved_catalogue: Translation = LANGUAGE.installed
    var saved_window_size := root.size
    var saved_window_title := root.title
    main._close_overlays()
    MOTION.enabled = true
    # 1. Bone-needle health micro-motion & zero idle redraws.
    player.hp = player.max_hp
    player.energy = 0
    for step in 6:
        ui._process(0.08)
    var idle_redraws: int = ui.health_glyphs._motion_redraws
    ui._process(0.05)
    check(not ui.health_glyphs.has_active_motion() and ui.health_glyphs._motion_redraws == idle_redraws,
        "steady full HP incurs zero extra bone-needle redraws")
    player.hp = maxi(1, player.max_hp - 1)
    ui._process(0.016)
    check(ui.health_glyphs.damage_flash_active(),"losing HP activates 0.28s bone-needle damage crack flash")
    for step in 5:
        ui._process(0.08)
    check(not ui.health_glyphs.damage_flash_active(),"damage crack flash settles cleanly after 0.28s")
    player.hp = player.max_hp
    ui._process(0.016)
    check(ui.health_glyphs.heal_flash_active(),"healing HP activates 0.35s BONE->GOLD ripple on restored needle")
    for step in 6:
        ui._process(0.08)
    check(not ui.health_glyphs.heal_flash_active(),"heal ripple settles cleanly after 0.35s")
    player.hp = 1
    ui._process(0.016)
    check(ui.health_glyphs.has_active_motion(),"HP==1 activates gentle 1.3Hz last-needle pulse")
    var before_pulse_redraws: int = ui.health_glyphs._motion_redraws
    ui._process(0.05)
    check(ui.health_glyphs._motion_redraws > before_pulse_redraws,"HP==1 pulse redraws under 30Hz throttle")
    MOTION.enabled = false
    ui._process(0.05)
    check(not ui.health_glyphs.has_active_motion(),"reduced motion freezes bone-needle micro-motion cleanly")
    # 2. Thread threshold starburst, zero redraw at full HP + full thread, & injured ready-to-heal glow.
    MOTION.enabled = true
    player.hp = player.max_hp
    player.energy = 0
    ui._process(0.016)
    player.energy = player.heal_energy_cost
    ui._process(0.016)
    check(ui.thread_thresholds.threshold_flash_active() and ui.thread_thresholds.has_active_motion(),
        "crossing heal threshold triggers 0.4s starburst")
    player.energy = player.max_energy
    ui._process(0.016)
    for step in 7:
        ui._process(0.08)
    check(not ui.thread_thresholds.threshold_flash_active() and not ui.thread_thresholds.has_active_motion(),
        "at full HP and full thread, thread_thresholds settles to idle once starburst completes")
    var steady_thread_redraws: int = ui.thread_thresholds._motion_redraws
    for step in 6:
        ui._process(0.08)
    check(ui.thread_thresholds._motion_redraws == steady_thread_redraws,
        "full HP + full thread exploration state incurs strictly zero extra thread_thresholds redraws")
    player.hp = maxi(1, player.max_hp - 1)
    player.energy = player.heal_energy_cost
    ui._process(0.016)
    check(ui.thread_thresholds.has_active_motion(),
        "injured player with enough thread to heal activates gentle ready-to-heal breathing glow")
    player.hp = player.max_hp
    ui._process(0.016)
    check(not ui.thread_thresholds.has_active_motion(),
        "returning to full HP silences ready-to-heal breathing glow immediately")
    # 3. Currency rolling counter & settled text format.
    main.currency_count = saved_currency
    ui._process(0.0)
    main.currency_count = saved_currency + 120
    ui._process(0.05)
    var mid_val := int(ui.currency.text)
    check(mid_val >= saved_currency and mid_val < saved_currency + 120,
        "currency change rolls smoothly during the 0.22s transition (mid=%d)" % mid_val)
    ui._process(0.25)
    check(ui.currency.text == str(saved_currency + 120) and ui.currency.get_theme_color("font_color") == ui.GOLD,
        "currency counter settles to exact integer string and GOLD palette")
    # 4. Seal/skill HUD icon dictionary cache eliminates repeated mid-combat load().
    main.build_system.state.crest = "bell"
    main.build_system.state.skills = ["needle", "cleave"]
    ui._process(0.0)
    main.build_system.state.crest = "crimson"
    main.build_system.state.skills = ["cleave", "needle"]
    ui._process(0.0)
    var loads_after_warm: int = ui.INTERFACE_HUD._seal_icon_loads
    main.build_system.state.crest = "bell"
    main.build_system.state.skills = ["needle", "cleave"]
    ui._process(0.0)
    main.build_system.state.crest = "crimson"
    main.build_system.state.skills = ["cleave", "needle"]
    ui._process(0.0)
    check(ui.INTERFACE_HUD._seal_icon_loads == loads_after_warm and ui.hud_crest.texture != null,
        "switching cached crest/skills performs zero extra synchronous load() calls")
    # 5. Unobstructed Area Title Banner: waits behind TitleCard, obeys DecorativeMotion, never touches win_label, fits 960x600 English.
    var mock_title := Node.new()
    mock_title.name = "TitleCard"
    main.add_child(mock_title)
    ui.show_area_banner("断弦温室", "第四巡礼域  ·  断弦花穹")
    ui._process(0.5)
    check(ui.area_banner_phase() == "pending" and not ui.area_banner.visible and not main.win_label.visible,
        "AreaBanner defers while TitleCard is active and never occupies win_label")
    mock_title.free()
    ui._process(0.15)
    check(ui.area_banner.visible and ui.area_banner_phase() == "fade_in" and ui.area_banner.mouse_filter == Control.MOUSE_FILTER_IGNORE,
        "AreaBanner begins unobstructed fade-in as soon as TitleCard closes")
    check(ui.area_banner.position.y > ui.AREA_BANNER_BASE_Y,"AreaBanner eases into place when DecorativeMotion is enabled")
    MOTION.enabled = false
    ui._process(0.05)
    check(is_equal_approx(ui.area_banner.position.y, ui.AREA_BANNER_BASE_Y),"AreaBanner uses pure fade with zero vertical offset under reduced motion")
    MOTION.enabled = true
    ui._process(0.45)
    check(ui.area_banner_phase() == "hold" and is_equal_approx(ui.area_banner.modulate.a, 1.0),"AreaBanner holds at full opacity")
    # Check 960x600 English zero-clipping.
    root.size = Vector2i(960, 600)
    check(LANGUAGE.apply("en"),"AreaBanner switches cleanly to English for compact viewport fit check")
    await process_frame
    ui._fit_viewport()
    var banner_title_en := String(ui.area_banner_title.atr(ui.area_banner_title.text))
    var banner_sub_en := String(ui.area_banner_subtitle.atr(ui.area_banner_subtitle.text))
    var title_w: float = ui.area_banner_title.get_theme_font("font").get_string_size(banner_title_en, HORIZONTAL_ALIGNMENT_LEFT, -1, ui.area_banner_title.get_theme_font_size("font_size")).x
    var sub_w: float = ui.area_banner_subtitle.get_theme_font("font").get_string_size(banner_sub_en, HORIZONTAL_ALIGNMENT_LEFT, -1, ui.area_banner_subtitle.get_theme_font_size("font_size")).x
    var vp_rect := Rect2(Vector2.ZERO, ui.get_viewport_rect().size)
    check(title_w <= ui.area_banner_title.size.x and sub_w <= ui.area_banner_subtitle.size.x and vp_rect.encloses(ui.area_banner.get_global_rect()),
        "AreaBanner fits 960x600 viewport in English with zero clipping (title_w=%.1f sub_w=%.1f)" % [title_w, sub_w])
    ui._process(2.5)
    check(ui.area_banner_phase() == "fade_out" and ui.area_banner.modulate.a < 1.0 and ui.area_banner.modulate.a > 0.0,"AreaBanner enters graceful fade-out")
    ui._process(1.0)
    check(ui.area_banner_phase() == "idle" and not ui.area_banner.visible,"AreaBanner hides cleanly after fade-out completes")
    # 6. Top-center banner collision avoidance: boss_trial_mode skips AreaBanner; DangerCaptionPanel yields AreaBanner; toast avoids win_label.
    const CATALOGUE := preload("res://scripts/level_catalogue.gd")
    var saved_trial: bool = bool(main.boss_trial_mode)
    main.boss_trial_mode = true
    CATALOGUE.show_chapter_entry_message(main)
    ui._process(0.1)
    check(not ui.area_banner.visible and ui.area_banner_phase() == "idle",
        "boss_trial_mode / BossRush skips AreaBanner so BossRush.Clock stays unobstructed")
    main.boss_trial_mode = saved_trial
    ui.show_area_banner("苔钟庭", "第一巡礼域  ·  静默钟庭")
    ui._process(0.2)
    check(ui.area_banner.visible, "AreaBanner shows normally outside boss_trial_mode")
    var danger_panel := ui.get_node_or_null("DangerCaptionPanel") as Control
    if danger_panel != null:
        danger_panel.visible = true
        main._toast("前方强敌蓄力")
        ui._process(0.05)
        check(not ui.area_banner.visible and ui.toast.position.y >= danger_panel.position.y + maxf(danger_panel.size.y, danger_panel.get_combined_minimum_size().y),
            "DangerCaptionPanel visibility yields AreaBanner and pushes toast clear")
        danger_panel.visible = false
    ui._dismiss_area_banner()
    main.win_label.text = "守门者已败"
    main.win_label.visible = true
    preload("res://scripts/level_hud.gd").tick_win_label(main, 0.0)
    main._toast("旧路已开")
    ui._process(0.016)
    var win_backing := main.win_label.get_meta("win_backing") as Control
    check(ui.toast.position.y >= win_backing.position.y + win_backing.size.y,
        "toast dynamically clears WinLabelBacking when win_label is visible")
    main.win_label.visible = false
    preload("res://scripts/level_hud.gd").tick_win_label(main, 0.0)
    main.toast_label.text = ""
    ui._process(0.016)
    # Restore fixture state.
    LANGUAGE.uninstall()
    LANGUAGE.installed = saved_catalogue
    if saved_catalogue != null:
        TranslationServer.add_translation(saved_catalogue)
    if TranslationServer.get_locale() == saved_locale:
        notification(MainLoop.NOTIFICATION_TRANSLATION_CHANGED)
    else:
        TranslationServer.set_locale(saved_locale)
    root.title = saved_window_title
    root.size = saved_window_size
    await process_frame
    ui._fit_viewport()
    MOTION.enabled = saved_motion
    main.build_system.restore(saved_build)
    main.currency_count = saved_currency
    player.hp = saved_hp
    player.energy = saved_energy
    ui._process(0.0)


func compact_hud_and_settings_layout(main: Node) -> void:
    const LANGUAGE := preload("res://scripts/ui_language.gd")
    const UI := preload("res://scripts/pilgrimage_interface.gd")
    var ui: Control = main.ui_shell
    var player: Node = main.player
    var saved_room: String = main.current_room_id
    var saved_pos: Vector2 = player.global_position
    var saved_hp: int = player.hp
    var saved_energy: int = player.energy
    var saved_unlocked: bool = bool(player.build_profile.get("mechanism_unlocked", false))
    var saved_prefs_path: String = ui.accessibility_path
    var saved_compact: bool = bool(ui.accessibility.get("compact_hud", true))
    var saved_subtitle: int = int(ui.accessibility.get("subtitle_size", 21))
    var saved_locale := TranslationServer.get_locale()
    var saved_catalogue: Translation = LANGUAGE.installed
    var saved_window_size := root.size
    var saved_window_title := root.title
    var test_prefs := "user://ui_world_compact_hud_prefs.cfg"
    for suffix in ["", ".bak", ".tmp", ".pending.tmp"]:
        DirAccess.remove_absolute(ProjectSettings.globalize_path(test_prefs + suffix))
    ui.accessibility_path = test_prefs
    main._close_overlays()
    # Global compact HUD applies outside opening rooms (e.g. court_hub and later regions).
    main.current_room_id = "court_hub"
    player.hp = player.max_hp
    player.energy = player.max_energy
    player.build_profile["mechanism_unlocked"] = false
    ui.accessibility["compact_hud"] = true
    ui.quick_action_recent_timers.assign([0.0, 0.0, 0.0, 0.0])
    ui._apply_accessibility()
    ui._process(0.0)
    check(not ui.hearts.visible and not ui.energy_status.visible and not ui.mechanism_status.visible,
        "global compact HUD hides full HP/thread numbers and unrepaired crest outside opening rooms")
    # Visibility must follow real mechanism state rather than Chinese text suffix matching.
    var saved_mech_text: String = ui.mechanism_status.text
    var saved_crimson_repaired: bool = bool(player.build_profile.get("crimson_repaired", false))
    ui.mechanism_status.text = "Line · Unrepaired"
    ui.INTERFACE_HUD.apply_compact_hud(ui, true, 0.0)
    check(not ui.mechanism_status.visible, "compact HUD hides unrepaired crest from boolean state even when label text is non-Chinese")
    player.build_profile["mechanism_unlocked"] = true
    player.build_profile["crimson_repaired"] = true
    ui.mechanism_status.text = "线势 · 尚未修复"
    ui.INTERFACE_HUD.apply_compact_hud(ui, true, 0.0)
    check(ui.mechanism_status.visible, "compact HUD shows repaired crest from boolean state regardless of label suffix")
    player.build_profile["mechanism_unlocked"] = false
    player.build_profile["crimson_repaired"] = saved_crimson_repaired
    ui.mechanism_status.text = saved_mech_text
    ui._process(0.0)
    var hud_methods: Array = ui.INTERFACE_HUD.get_script_method_list().map(func(method): return String(method.name))
    check(not hud_methods.has("apply_opening_hud"), "dead apply_opening_hud wrapper is removed")
    for button: Button in ui.quick_actions:
        check(is_equal_approx(button.self_modulate.a, 0.70), "idle quick action dims to 0.70 under compact HUD")
    # Taking damage or spending thread surfaces the corresponding numeric readout at once.
    player.hp = player.max_hp - 1
    ui._process(0.0)
    check(ui.hearts.visible and not ui.energy_status.visible, "damage reveals HP readout while full thread stays compact")
    player.energy = player.max_energy - 15
    ui._process(0.0)
    check(ui.energy_status.visible, "spending thread reveals energy readout immediately")
    player.hp = player.max_hp
    player.energy = player.max_energy
    ui._process(0.0)
    check(not ui.hearts.visible and not ui.energy_status.visible, "restored vitals return to compact numeric silence")
    # Recently used quick action stays opaque briefly, then returns to 0.70.
    main._toggle_map()
    ui._process(0.0)
    main._close_overlays()
    ui._process(0.0)
    check(is_equal_approx(ui.quick_actions[2].self_modulate.a, 1.0) and is_equal_approx(ui.quick_actions[0].self_modulate.a, 0.70),
        "recently used map shortcut stays opaque while unused shortcuts remain dimmed")
    ui._process(2.5)
    check(is_equal_approx(ui.quick_actions[2].self_modulate.a, 0.70),
        "recently used shortcut returns to dimmed opacity after cooldown")
    # Toggling compact_hud off in settings persists via settings_persistence and restores full HUD.
    main._toggle_audio_settings()
    ui._process(0.0)
    check(ui.accessibility_toggles.has("compact_hud") and ui.accessibility_toggles.compact_hud.button_pressed,
        "settings exposes compact HUD toggle enabled by default")
    ui.accessibility_toggles.compact_hud.button_pressed = false
    check(not bool(ui.accessibility.compact_hud) and not ui.settings_persistence.pending,
        "toggling compact HUD off persists through settings_persistence")
    main._close_overlays()
    ui._process(0.0)
    check(ui.hearts.visible and ui.energy_status.visible and ui.mechanism_status.visible,
        "disabling compact HUD restores full numbers and unrepaired crest status")
    for button: Button in ui.quick_actions:
        check(is_equal_approx(button.self_modulate.a, 1.0), "disabling compact HUD restores full shortcut opacity")
    var restored := UI.new()
    restored.accessibility_path = test_prefs
    restored._load_accessibility()
    check(not bool(restored.accessibility.compact_hud), "compact_hud=false survives ConfigFile reload")
    var corrupt := ConfigFile.new()
    corrupt.set_value("accessibility", "compact_hud", "invalid")
    corrupt.save(test_prefs)
    var guarded := UI.new()
    guarded.accessibility_path = test_prefs
    guarded._load_accessibility()
    check(bool(guarded.accessibility.compact_hud), "malformed compact_hud keeps default true")
    restored.free()
    guarded.free()
    # Settings profiles and visual_default preset both preserve/reset compact_hud cleanly.
    const COMFORT := preload("res://scripts/controller_preferences.gd")
    const PROFILES := preload("res://scripts/settings_profiles.gd")
    const COMPARE := preload("res://scripts/settings_profile_comparison.gd")
    var preset_reset := COMFORT.preset({"compact_hud": false, "controller_deadzone": 0.45}, "visual_default")
    check(bool(preset_reset.get("compact_hud", false)) and is_equal_approx(float(preset_reset.get("controller_deadzone", 0.0)), 0.45),
        "visual_default preset restores compact_hud=true without altering controller deadzone")
    var profile_scope := "ui_world_compact_hud_profile_" + str(OS.get_process_id())
    var profiles := PROFILES.new()
    profiles.configure(profile_scope)
    ui.accessibility["compact_hud"] = false
    var full_hud_snapshot := profiles.capture(ui)
    check(not bool(full_hud_snapshot.values.get("compact_hud", true)), "profile capture records compact_hud=false")
    check(profiles.manage("save", "", "全量界面", full_hud_snapshot).ok, "profile store saves compact_hud=false")
    ui.accessibility["compact_hud"] = true
    var compact_snapshot := profiles.capture(ui)
    check(bool(compact_snapshot.values.get("compact_hud", false)), "profile capture records compact_hud=true")
    var reloaded_profiles := PROFILES.new()
    reloaded_profiles.configure(profile_scope)
    check(reloaded_profiles.profiles.has("全量界面") and not bool(reloaded_profiles.profiles["全量界面"].values.get("compact_hud", true)),
        "reloaded profile preserves compact_hud=false from disk")
    var diff_report := COMPARE.compare(compact_snapshot, reloaded_profiles.profiles["全量界面"], ui.REMAPPABLE_ACTIONS, 1)
    var compact_diff_found := false
    for entry in diff_report.get("rows", []):
        if String(entry.get("id", "")) == "compact_hud" and bool(entry.get("changed", false)) and String(entry.get("label", "")) == "紧凑 HUD":
            compact_diff_found = true
    check(diff_report.ok and compact_diff_found, "profile comparison exposes compact_hud differences with its label")
    var visual_quote := reloaded_profiles.quote("全量界面", ui, 1)
    check(visual_quote.ok and not bool(visual_quote.values.get("compact_hud", true)) and String("\n".join(visual_quote.lines)).contains("紧凑 HUD"),
        "visual profile quote previews compact_hud change")
    check(reloaded_profiles.apply("全量界面", ui, 1, visual_quote.snapshot).ok and not bool(ui.accessibility.get("compact_hud", true)),
        "applying visual profile restores compact_hud=false live and to ConfigFile")
    for suffix in ["", ".bak", ".tmp"]:
        DirAccess.remove_absolute(ProjectSettings.globalize_path(profiles.store.path + suffix))
    # Distant physical portal sign dimming respects compact_hud preference globally.
    var portal: Area2D = LEVEL_HOST.find(main, "moss_rain_pipe") as Area2D
    check(is_instance_valid(portal), "physical portal exists for global wayfinding dimming check")
    if is_instance_valid(portal):
        var sign: Node2D = portal.get_node("Wayfinding")
        player.global_position = portal.global_position + Vector2(600, 0)
        ui.accessibility["compact_hud"] = false
        sign._process(0.0)
        check(sign.physical_sign and not sign.nearby and is_equal_approx(sign.self_modulate.a, 1.0),
            "distant physical sign stays full 1.0 opacity when compact_hud is disabled")
        ui.accessibility["compact_hud"] = true
        sign._process(0.0)
        check(sign.physical_sign and not sign.nearby and is_equal_approx(sign.self_modulate.a, 0.63),
            "distant physical sign dims to 0.63 globally when compact_hud is enabled")
        player.global_position = portal.global_position
        sign._process(0.0)
        check(sign.nearby and is_equal_approx(sign.self_modulate.a, 1.0),
            "approaching physical sign restores full 1.0 opacity globally")
    # Settings toggle layout at 960x600 / English / 32px reading preference: no truncation or overlap.
    root.size = Vector2i(960, 600)
    await process_frame
    ui._fit_viewport()
    main._toggle_audio_settings()
    ui.accessibility["subtitle_size"] = 32
    ui._apply_accessibility()
    var panel_bounds := Rect2(Vector2.ZERO, ui.settings.size)
    var viewport_bounds := Rect2(Vector2.ZERO, ui.get_viewport_rect().size)
    for locale in ["zh_CN", "en"]:
        check(LANGUAGE.apply(locale), "apply locale for compact HUD settings check: " + locale)
        await process_frame
        var compact_toggle: CheckButton = ui.accessibility_toggles["compact_hud"]
        var shown_label := String(compact_toggle.atr(compact_toggle.text))
        var shown_tip := String(compact_toggle.atr(compact_toggle.tooltip_text))
        if locale == "en":
            check(shown_label == "Compact HUD" and not shown_tip.is_empty() and shown_tip != compact_toggle.tooltip_text,
                "compact HUD label and tooltip localize cleanly to English")
        var rects: Array[Rect2] = []
        for toggle_key in ["flash_enabled", "compact_hud", "tutorial_hints", "vibration_enabled", "navigation_assist", "npc_landmarks"]:
            var toggle: CheckButton = ui.accessibility_toggles[toggle_key]
            var minimum := toggle.get_combined_minimum_size()
            check(minimum.x <= toggle.size.x + 1.0 and minimum.y <= toggle.size.y + 1.0,
                "%s toggle '%s' fits at 960x600/32px (min=%s size=%s)" % [locale, String(toggle.atr(toggle.text)), minimum, toggle.size])
            var local_rect := Rect2(toggle.position, toggle.size)
            check(panel_bounds.encloses(local_rect) and viewport_bounds.encloses(toggle.get_global_rect()),
                "%s toggle '%s' stays within settings panel and 960x600 viewport" % [locale, toggle_key])
            for other in rects:
                check(not other.intersects(local_rect), "%s toggle '%s' does not overlap sibling toggles" % [locale, toggle_key])
            rects.append(local_rect)
        var comfort_button: Control = ui.settings.get_node("ControllerComfortButton")
        var npc_landmark_toggle: CheckButton = ui.accessibility_toggles["npc_landmarks"]
        check(not Rect2(npc_landmark_toggle.position, npc_landmark_toggle.size).intersects(Rect2(comfort_button.position, comfort_button.size)),
            "%s npc_landmarks clears ControllerComfortButton with zero vertical overlap" % locale)
    # Restore locale, window, preferences and player fixture state cleanly.
    LANGUAGE.uninstall()
    LANGUAGE.installed = saved_catalogue
    if saved_catalogue != null:
        TranslationServer.add_translation(saved_catalogue)
    if TranslationServer.get_locale() == saved_locale:
        notification(MainLoop.NOTIFICATION_TRANSLATION_CHANGED)
    else:
        TranslationServer.set_locale(saved_locale)
    root.title = saved_window_title
    root.size = saved_window_size
    await process_frame
    ui._fit_viewport()
    main._close_overlays()
    ui.accessibility_path = saved_prefs_path
    ui.accessibility["compact_hud"] = saved_compact
    ui.accessibility["subtitle_size"] = saved_subtitle
    ui.quick_action_recent_timers.assign([0.0, 0.0, 0.0, 0.0])
    ui._apply_accessibility()
    main.current_room_id = saved_room
    player.global_position = saved_pos
    player.hp = saved_hp
    player.energy = saved_energy
    player.build_profile["mechanism_unlocked"] = saved_unlocked
    ui._process(0.0)
    for suffix in ["", ".bak", ".tmp", ".pending.tmp"]:
        DirAccess.remove_absolute(ProjectSettings.globalize_path(test_prefs + suffix))


func r5_filigree_spool_sockets_and_medallions(main: Node) -> void:
    const MOTION := preload("res://scripts/decorative_motion.gd")
    var ui: Control = main.ui_shell
    var player: Node = main.player
    var saved_motion := MOTION.enabled
    var saved_window_size := root.size
    root.size = Vector2i(1280, 720)
    await process_frame
    var saved_room: String = main.current_room_id
    var saved_pos: Vector2 = player.global_position
    var saved_vel: Vector2 = player.velocity
    var saved_attack: float = player.attack_timer
    var saved_hp: int = int(player.hp)
    var saved_energy: int = int(player.energy)
    var saved_compact: bool = bool(ui.accessibility.get("compact_hud", true))
    main._close_overlays()
    MOTION.enabled = true
    ui.accessibility["compact_hud"] = true
    ui.quick_action_recent_timers.assign([0.0, 0.0, 0.0, 0.0])
    # 1. Top-left Silk Spool drum coils, wind transient, borderless heal readout & zero steady-state redraws.
    check(ui.hud_backing != null and ui.hud_backing.kind == "hud", "top-left HUD mounts cold-iron crest & silk spool chrome")
    check(ui.healing_status.get_theme_stylebox("normal") is StyleBoxEmpty, "healing_status removes dark grey StyleBoxFlat backing")
    var thread_bg := ui.thread_bar.get_theme_stylebox("background") as StyleBoxFlat
    check(thread_bg != null and is_equal_approx(thread_bg.bg_color.a, 0.0) and ui.thread_bar.size.y <= 8.0,
        "thread_bar core uses transparent backing inside silver-iron conduit")
    player.hp = player.max_hp
    player.energy = 0
    ui._process(0.016)
    check(ui.hud_backing.spool_coils == 0, "empty thread unwinds silk spool to 0 coils")
    for step in 6:
        ui._process(0.08)
    var angle_before: float = ui.hud_backing.spool_angle
    player.energy = player.max_energy
    ui._process(0.016)
    check(ui.hud_backing.spool_coils == 6 and ui.hud_backing.spool_spin_active() and ui.hud_backing.has_active_motion(),
        "filling thread winds 6 crimson silk coils and triggers brief drum rotation")
    for step in 6:
        ui._process(0.08)
    check(ui.hud_backing.spool_angle > angle_before and not ui.hud_backing.spool_spin_active() and not ui.hud_backing.has_active_motion(),
        "silk spool rotation settles cleanly to idle once wound")
    var steady_spool_redraws: int = ui.hud_backing._motion_redraws
    for step in 6:
        ui._process(0.08)
    check(ui.hud_backing._motion_redraws == steady_spool_redraws,
        "full HP + full thread steady state incurs strictly zero extra silk spool redraws")
    MOTION.enabled = false
    player.energy = maxi(0, player.max_energy - 20)
    ui._process(0.05)
    check(not ui.hud_backing.has_active_motion() and not ui.hud_backing.spool_spin_active(),
        "reduced motion freezes silk spool spin immediately")
    MOTION.enabled = true
    player.energy = player.max_energy
    for step in 6:
        ui._process(0.08)
    # 2. Bottom-left Gothic arch & 45-degree brass rhombus sockets eradicate opaque grey StyleBoxFlat.
    for index in ui.tactical_cards.size():
        var card: Panel = ui.tactical_cards[index]
        check(card.get_theme_stylebox("panel") is StyleBoxEmpty,
            "tactical socket %d replaces dark grey StyleBoxFlat with transparent StyleBoxEmpty" % index)
        check(int(card.get_meta("tactical_slot", -1)) == index,
            "tactical socket %d carries slot metadata for Gothic arch vs brass rhombus filigree" % index)
    check(bool(ui.tactical_cards[0].get_meta("slot_ready", false)),
        "ready skill socket lights double gilded filigree state")
    player.energy = 0
    ui._process(0.0)
    check(not bool(ui.tactical_cards[0].get_meta("slot_ready", true)),
        "depleted thread dims gilded ready state on skill socket without adding a grey box")
    check(ui.tactical_cards[0].get_theme_stylebox("panel") is StyleBoxEmpty,
        "refresh_tactical_cards preserves StyleBoxEmpty across state transitions")
    player.energy = player.max_energy
    # 3. Tutorial hint & bottom-right minimalist medallions breathe down in motion/combat and surface at shrine rest.
    main.current_room_id = "court_hub"
    player.global_position = Vector2(-20000, -20000)
    player.velocity = Vector2.ZERO
    player.attack_timer = 0.0
    ui._process(0.0)
    check(ui.tutorial_hint.visible and is_equal_approx(ui.tutorial_hint.modulate.a, 0.48),
        "outside opening rooms, tutorial_hint rests at gentle 0.48 opacity while standing still")
    for index in ui.quick_actions.size():
        var btn: Button = ui.quick_actions[index]
        var normal_sb := btn.get_theme_stylebox("normal") as StyleBoxFlat
        check(bool(btn.get_meta("hud_medallion", false)) and btn.get_theme_font_size("font_size") == 12 and normal_sb != null and is_equal_approx(normal_sb.bg_color.a, 0.0),
            "quick_action %d uses 12px borderless hud_medallion filigree mode" % index)
        check(is_equal_approx(btn.self_modulate.a, 0.70),
            "quick_action %d preserves compact self_modulate.a == 0.70 contract" % index)
    player.velocity = Vector2(210.0, 0.0)
    for step in 8:
        ui._process(0.1)
    check(ui.tutorial_hint.visible and is_equal_approx(ui.tutorial_hint.modulate.a, 0.12),
        "running smoothly converges tutorial_hint.modulate.a to 0.12 without hiding control")
    for btn: Button in ui.quick_actions:
        check(is_equal_approx(btn.modulate.a, 0.26) and is_equal_approx(btn.self_modulate.a, 0.70),
            "running/combat converges quick_actions.modulate.a to 0.26 while preserving self_modulate.a")
    # Test actual window sizes with canvas-items stretching still enabled.
    root.size = Vector2i(960, 540)
    await process_frame
    ui._process(0.0)
    check(is_equal_approx(ui.quick_actions[0].modulate.a, 0.26), "960px-equivalent HUD preserves the running fade")
    root.size = Vector2i(800, 450)
    await process_frame
    ui._process(0.0)
    check(is_equal_approx(ui.quick_actions[0].modulate.a, 0.48), "800px-equivalent HUD interpolates the running fade")
    root.size = Vector2i(640, 360)
    await process_frame
    for step in 8:
        ui._process(0.1)
    for btn: Button in ui.quick_actions:
        check(is_equal_approx(btn.modulate.a * btn.self_modulate.a, 0.49) and btn.get_theme_font_size("font_size") == 12,
            "640px-equivalent running shortcut holds effective 0.49 opacity without resizing")
    player.velocity = Vector2.ZERO
    ui._process(0.0)
    check(is_equal_approx(ui.quick_actions[0].modulate.a, 0.76), "640px-equivalent idle shortcut remains below rest opacity")
    MOTION.enabled = false
    player.velocity = Vector2(210.0, 0.0)
    ui._process(0.1)
    check(is_equal_approx(ui.quick_actions[0].modulate.a, 0.70), "reduced motion applies the small-window opacity without fading")
    MOTION.enabled = true
    player.velocity = Vector2.ZERO
    var shrine: Area2D = null
    for child in LEVEL_HOST.children(main):
        if child is Area2D and String(child.get_meta("kind", "")) == "save_point":
            shrine = child
            break
    if shrine != null:
        player.global_position = shrine.global_position
        for step in 8:
            ui._process(0.1)
        check(main.is_near_shrine() and is_equal_approx(ui.quick_actions[0].modulate.a, 0.88),
            "resting near Bell Shrine smoothly surfaces quick_actions medallions to 0.88")
    # Restore fixture state cleanly.
    MOTION.enabled = saved_motion
    root.size = saved_window_size
    await process_frame
    main.current_room_id = saved_room
    player.global_position = saved_pos
    player.velocity = saved_vel
    player.attack_timer = saved_attack
    player.hp = saved_hp
    player.energy = saved_energy
    ui.accessibility["compact_hud"] = saved_compact
    ui.quick_action_recent_timers.assign([0.0, 0.0, 0.0, 0.0])
    ui._process(0.0)
