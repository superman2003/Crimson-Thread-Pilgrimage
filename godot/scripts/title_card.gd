extends CanvasLayer
## Launch title shown over the loaded world: continue, start over, or quit.
## Only a player launching the game sees it. Validations instantiate World
## themselves, and a headless run has nobody to press a button.
const TYPE := preload("res://scripts/ui_type_scale.gd")
const PROGRESS := preload("res://scripts/journey_progress.gd")
const CLOSE_OWNER_NAME := "PilgrimageApplicationClose"
const WARNING_IVORY := Color("e8d7b8")
static var shown := false
signal chosen(action: String)
var level: Node
var buttons := {}
var slot_buttons := {}
var utility_buttons := {}
var kept_audio_mode := Node.PROCESS_MODE_INHERIT
var kept_bgm_mode := Node.PROCESS_MODE_INHERIT
var holding_pause := false
var launch_card := false
var held_hud: Control
var kept_hud_visible := true
var has_journey_state := false
var language_cue_label: Label
var locale_override := ""
var warning_panel: PanelContainer
var warning_label: Label

class SettingsReturnWatcher extends Node:
    var level_ref: WeakRef
    var settings_ref: WeakRef
    var return_kind := ""
    var has_journey := false
    var launch_card := false
    var focus_action := ""
    var fired := false

    func arm(target_level: Node, settings_panel: Control, kind: String, journey: bool, launch: bool, focus: String) -> void:
        name = "SettingsReturnWatcher"
        process_mode = Node.PROCESS_MODE_ALWAYS
        level_ref = weakref(target_level)
        settings_ref = weakref(settings_panel)
        return_kind = kind
        has_journey = journey
        launch_card = launch
        focus_action = focus
        for existing in target_level.get_children():
            if existing.name.begins_with("SettingsReturnWatcher"):
                existing.queue_free()
        target_level.add_child(self)
        settings_panel.visibility_changed.connect(_on_settings_visibility_changed)

    func watch_credits(desk: Node) -> void:
        if not is_instance_valid(desk):
            return
        desk.call_deferred("open")
        call_deferred("_attach_credits_window", weakref(desk))

    func _attach_credits_window(desk_ref: WeakRef) -> void:
        if fired or is_queued_for_deletion():
            return
        var desk: Variant = desk_ref.get_ref()
        if desk == null or not is_instance_valid(desk):
            return
        var window: Variant = desk.get("window")
        if window is Window and is_instance_valid(window) and (window as Window).visible:
            (window as Window).visibility_changed.connect(_on_credits_visibility_changed.bind(weakref(window)))

    func _on_credits_visibility_changed(window_ref: WeakRef) -> void:
        if fired or is_queued_for_deletion():
            return
        var window: Variant = window_ref.get_ref()
        if window is Window and is_instance_valid(window) and (window as Window).visible:
            return
        var target_level: Variant = level_ref.get_ref()
        if target_level is Node and is_instance_valid(target_level) and String(target_level.get("active_overlay")) == "settings" and target_level.has_method("_close_overlays"):
            target_level.call("_close_overlays")

    func _on_settings_visibility_changed() -> void:
        if fired or is_queued_for_deletion():
            return
        var panel: Variant = settings_ref.get_ref()
        if not (panel is Control) or not is_instance_valid(panel):
            queue_free()
            return
        if not (panel as Control).visible:
            fired = true
            call_deferred("_try_return")

    func _try_return() -> void:
        var target_level: Variant = level_ref.get_ref()
        var panel: Variant = settings_ref.get_ref()
        queue_free()
        if not (target_level is Node) or not is_instance_valid(target_level) or target_level.is_queued_for_deletion() or not target_level.is_inside_tree():
            return
        if panel is Control and is_instance_valid(panel) and (panel as Control).visible:
            return
        if not String(target_level.get("active_overlay")).is_empty():
            return
        if target_level.get("world_loading") == true or target_level.get("chapter_transitioning") == true:
            return
        if target_level.get_node_or_null("PauseMenu") != null or target_level.get_node_or_null("TitleCard") != null:
            return
        if return_kind == "title":
            if ResourceLoader.exists("res://scripts/title_card.gd", "Script"):
                var card_script: Variant = load("res://scripts/title_card.gd")
                if card_script != null:
                    var card: Node = card_script.open(target_level, has_journey)
                    if card != null:
                        card.launch_card = launch_card
                        if not focus_action.is_empty() and card.utility_buttons.has(focus_action):
                            card.utility_buttons[focus_action].call_deferred("grab_focus")
        elif return_kind == "pause":
            if ResourceLoader.exists("res://scripts/pause_menu.gd", "Script"):
                var pause_script: Variant = load("res://scripts/pause_menu.gd")
                if pause_script != null:
                    var menu: Node = pause_script.open(target_level)
                    if menu != null and not focus_action.is_empty() and menu.buttons.has(focus_action):
                        menu.buttons[focus_action].call_deferred("grab_focus")

static func _settings_panel_for(target_level: Node) -> Control:
    if not is_instance_valid(target_level):
        return null
    var direct: Variant = target_level.get("settings_panel")
    if direct is Control and is_instance_valid(direct):
        return direct as Control
    var shell: Variant = target_level.get("ui_shell")
    if shell is Control and is_instance_valid(shell):
        var panel: Variant = shell.get("settings")
        if panel is Control and is_instance_valid(panel):
            return panel as Control
    return null

static func arm_settings_return(target_level: Node, return_kind: String, has_journey: bool = false, launch: bool = false, focus_action: String = "") -> SettingsReturnWatcher:
    var panel := _settings_panel_for(target_level)
    if panel == null or not panel.visible:
        return null
    var watcher := SettingsReturnWatcher.new()
    watcher.arm(target_level, panel, return_kind, has_journey, launch, focus_action)
    return watcher

static func wanted(world: Node, display: String, arguments: PackedStringArray) -> bool:
    if shown or display=="headless":return false
    for argument in arguments:
        if argument in ["--skip-title","--new-game","--script","-s"] or argument.begins_with("--save-slot=") or argument.begins_with("--quit-after"):
            return false
    return world.is_inside_tree() and world.get_tree().current_scene==world

## Called by World once its first region is published.
static func present(world: Node, has_journey: bool) -> Node:
    var arguments:=OS.get_cmdline_args();arguments.append_array(OS.get_cmdline_user_args())
    if not wanted(world,DisplayServer.get_name(),arguments):return null
    var card := open(world,has_journey)
    if card != null:
        card.launch_card = true
    return card

static func open(world: Node, has_journey: bool) -> Node:
    shown=true
    var card:=new();card.setup(world,has_journey);world.add_child(card)
    card.hold()
    return card

func setup(world: Node, has_journey: bool) -> void:
    level=world;has_journey_state=has_journey;name="TitleCard";layer=60;process_mode=Node.PROCESS_MODE_ALWAYS
    var shade:=ColorRect.new();shade.name="Shade";shade.color=Color(0.03,0.02,0.03,1.0)
    shade.set_anchors_preset(Control.PRESET_FULL_RECT);shade.mouse_filter=Control.MOUSE_FILTER_STOP;add_child(shade)
    var centre:=CenterContainer.new();centre.set_anchors_preset(Control.PRESET_FULL_RECT);add_child(centre)
    # Same frame and typeface as the in-game pages.
    var shell: Variant=world.get("ui_shell")
    if shell is Control and is_instance_valid(shell) and shell.theme!=null:centre.theme=shell.theme
    var column:=VBoxContainer.new();column.add_theme_constant_override("separation",16);centre.add_child(column)
    var heading:=Label.new();heading.name="Heading";heading.text="绯线巡礼";heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    heading.add_theme_font_size_override("font_size",TYPE.BANNER);column.add_child(heading)
    var initial_error_val: Variant=world.get("world_initial_error")
    var initial_error:=String(initial_error_val).strip_edges() if initial_error_val!=null else ""
    if not initial_error.is_empty():
        column.add_theme_constant_override("separation",12)
        warning_panel=PanelContainer.new();warning_panel.name="InitialErrorBanner"
        warning_panel.custom_minimum_size=Vector2(560,0)
        var warn_box:=StyleBoxFlat.new()
        warn_box.bg_color=Color(0.22,0.06,0.06,0.96)
        warn_box.border_color=Color(0.86,0.36,0.32,1.0)
        warn_box.set_border_width_all(2)
        warn_box.set_corner_radius_all(4)
        warn_box.content_margin_left=16
        warn_box.content_margin_right=16
        warn_box.content_margin_top=10
        warn_box.content_margin_bottom=10
        warning_panel.add_theme_stylebox_override("panel",warn_box)
        warning_label=Label.new();warning_label.name="InitialErrorLabel"
        warning_label.text=initial_error
        warning_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
        warning_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        warning_label.custom_minimum_size=Vector2(520,0)
        warning_label.add_theme_font_size_override("font_size",TYPE.CONTROL)
        var warn_color: Variant = shell.get("IVORY") if shell is Control and is_instance_valid(shell) else null
        warning_label.add_theme_color_override("font_color", warn_color if warn_color is Color else WARNING_IVORY)
        warning_panel.add_child(warning_label)
        column.add_child(warning_panel)
    var gap:=Control.new();gap.custom_minimum_size=Vector2(0,8 if warning_panel!=null else 16);column.add_child(gap)
    for entry in [["continue","继续旅途" if has_journey else "开始旅途"],["new","新旅途"],["rush","首领连战"],["achievements","成就"],["quit","退出"]]:
        # A first launch has nothing to replace.
        if entry[0]=="new" and not has_journey:continue
        if entry[0]=="rush" and not preload("res://scripts/boss_rush.gd").available():continue
        var action:=String(entry[0])
        var button:=Button.new();button.text=entry[1];button.custom_minimum_size=Vector2(280,44)
        button.add_theme_font_size_override("font_size",TYPE.TITLE)
        button.pressed.connect(func():choose(action))
        column.add_child(button);buttons[action]=button
    if world.has_method("get_save_slots"):
        var slots_heading:=Label.new();slots_heading.text="存档槽"
        slots_heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        slots_heading.add_theme_font_size_override("font_size",TYPE.CAPTION)
        column.add_child(slots_heading)
        var slots_row:=HBoxContainer.new();slots_row.alignment=BoxContainer.ALIGNMENT_CENTER
        slots_row.add_theme_constant_override("separation",10);column.add_child(slots_row)
        var active_slot:=int(world.get("world_slot")) if world.get("world_slot")!=null else 1
        for row_val in world.call("get_save_slots"):
            var row: Dictionary=row_val
            var slot_idx:=int(row.get("slot",1))
            var summary:=_slot_summary(row,slot_idx==active_slot)
            var slot_btn:=Button.new();slot_btn.text=summary;slot_btn.custom_minimum_size=Vector2(210,56)
            slot_btn.add_theme_font_size_override("font_size",TYPE.CAPTION)
            slot_btn.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
            slot_btn.pressed.connect(func():select_slot(slot_idx))
            slots_row.add_child(slot_btn);slot_buttons[slot_idx]=slot_btn
    if shell is Control and is_instance_valid(shell):
        var util_row:=HBoxContainer.new();util_row.alignment=BoxContainer.ALIGNMENT_CENTER
        util_row.add_theme_constant_override("separation",10);column.add_child(util_row)
        for util in [["settings","设置"],["language",_language_button_label()],["credits","来源与许可"]]:
            var uid:=String(util[0])
            var ubtn:=Button.new();ubtn.text=String(util[1]);ubtn.custom_minimum_size=Vector2(132,34)
            ubtn.add_theme_font_size_override("font_size",TYPE.CONTROL)
            if uid == "language":
                ubtn.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
            ubtn.pressed.connect(func():_choose_utility(uid))
            util_row.add_child(ubtn);utility_buttons[uid]=ubtn
        language_cue_label = Label.new()
        language_cue_label.name = "LanguageCue"
        language_cue_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
        language_cue_label.text = "English UI available — select English (EN)"
        language_cue_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        language_cue_label.add_theme_font_size_override("font_size", TYPE.CAPTION)
        var cue_color: Variant = shell.get("GOLD")
        if cue_color is Color:
            language_cue_label.add_theme_color_override("font_color", cue_color)
        column.add_child(language_cue_label)
        _refresh_language_cue()
    buttons["continue"].call_deferred("grab_focus")

func _slot_summary(row: Dictionary, is_current: bool) -> String:
    var slot_idx:=int(row.get("slot",1))
    var prefix:="▶ 槽位 %d" % slot_idx if is_current else "槽位 %d" % slot_idx
    if not bool(row.get("exists",false)):
        return prefix + "\n尚无记录"
    if not bool(row.get("valid",false)):
        return prefix + "\n记录需恢复"
    var region_id:=String(row.get("region_id",row.get("current_region","")))
    var region:="旧旅途区域"
    if ResourceLoader.exists("res://scripts/save_inspector.gd", "Script"):
        var inspector_script: Variant=load("res://scripts/save_inspector.gd")
        if inspector_script!=null:
            region=String(inspector_script.REGION_NAMES.get(region_id,"旧旅途区域"))
    var pct:=int(row.get("completion",0))
    var secs:=int(row.get("play_seconds",0))
    if secs<=0 and not String(row.get("path","")).is_empty():
        secs=PROGRESS.recorded(String(row.get("path","")))
    return "%s\n%s · %d%% · %s" % [prefix,region,pct,PROGRESS.clock_text(secs)]

func _game_language_settings() -> Node:
    var tree: SceneTree = get_tree() if is_inside_tree() else (Engine.get_main_loop() as SceneTree)
    return tree.root.get_node_or_null("GameLanguageSettings") if tree != null and tree.root != null else null

static func _is_non_chinese_locale(code: String) -> bool:
    var clean := code.strip_edges().to_lower()
    return not clean.is_empty() and not clean.begins_with("zh")

func _system_locale() -> String:
    return locale_override if not locale_override.is_empty() else OS.get_locale()

func _language_preferences() -> Variant:
    var startup := _game_language_settings()
    var prefs: Variant = startup.preferences if startup != null else null
    if prefs == null and ResourceLoader.exists("res://scripts/display_dialog.gd", "Script"):
        var display_script: Variant = load("res://scripts/display_dialog.gd")
        if display_script != null:
            prefs = display_script.language
    return prefs

func _has_saved_language_choice() -> bool:
    var prefs: Variant = _language_preferences()
    if prefs != null and prefs.get("store") != null:
        var store_path := String(prefs.store.get("path"))
        if not store_path.is_empty():
            return FileAccess.file_exists(store_path)
    if ResourceLoader.exists("res://scripts/journey_desk_store.gd", "Script"):
        var store_script: Variant = load("res://scripts/journey_desk_store.gd")
        if store_script != null:
            var store: RefCounted = store_script.new()
            store.configure("language", "installation")
            return FileAccess.file_exists(store.path)
    return false

func _needs_language_cue() -> bool:
    var prefs: Variant = _language_preferences()
    if prefs != null and String(prefs.locale) == "en":
        return false
    if _has_saved_language_choice():
        return false
    return _is_non_chinese_locale(_system_locale())

func _language_button_label() -> String:
    var prefs: Variant = _language_preferences()
    if prefs != null and String(prefs.locale) == "en":
        return "Language: EN"
    if _needs_language_cue():
        return "English (EN)"
    return "语言：中文 / EN"

func _refresh_language_cue() -> void:
    var cue := _needs_language_cue()
    if is_instance_valid(language_cue_label):
        language_cue_label.visible = cue
    if utility_buttons.has("language") and is_instance_valid(utility_buttons["language"]):
        var btn: Button = utility_buttons["language"]
        btn.text = _language_button_label()
        if cue:
            var style := StyleBoxFlat.new()
            style.bg_color = Color("262217")
            style.border_color = Color("e9c276")
            style.set_border_width_all(2)
            style.set_corner_radius_all(4)
            style.set_content_margin_all(6)
            btn.add_theme_stylebox_override("normal", style)
            var hover := style.duplicate() as StyleBoxFlat
            hover.bg_color = Color("362d1e")
            btn.add_theme_stylebox_override("hover", hover)
            btn.tooltip_text = "Switch interface language to English"
        else:
            btn.remove_theme_stylebox_override("normal")
            btn.remove_theme_stylebox_override("hover")
            btn.tooltip_text = ""

func _choose_utility(action: String) -> void:
    if is_queued_for_deletion():return
    if action=="language":
        var prefs: Variant = _language_preferences()
        if prefs == null and ResourceLoader.exists("res://scripts/ui_language.gd", "Script"):
            var lang_script: Variant = load("res://scripts/ui_language.gd")
            if lang_script != null:
                prefs = lang_script.new()
                prefs.initialize()
        if prefs == null:
            return
        var next_locale := "en" if String(prefs.locale) != "en" else "zh_CN"
        prefs.choose(next_locale)
        _refresh_language_cue()
        return
    if action=="settings":
        var target_level := level
        var had_journey := has_journey_state
        var was_launch := launch_card
        var opens_settings := is_instance_valid(target_level) and target_level.has_method("_toggle_audio_settings")
        release(opens_settings)
        if opens_settings:
            target_level._toggle_audio_settings()
            _sync_shell_overlay_state(target_level.get("ui_shell"))
            arm_settings_return(target_level, "title", had_journey, was_launch, "settings")
        chosen.emit("settings");queue_free()
        return
    if action=="credits":
        var target_level := level
        var had_journey := has_journey_state
        var was_launch := launch_card
        var opens_settings := is_instance_valid(target_level) and target_level.has_method("_toggle_audio_settings")
        release(opens_settings)
        if opens_settings:
            target_level._toggle_audio_settings()
            _sync_shell_overlay_state(target_level.get("ui_shell"))
            var watcher := arm_settings_return(target_level, "title", had_journey, was_launch, "credits")
            var shell: Variant = target_level.get("ui_shell")
            if shell is Control and is_instance_valid(shell):
                var desk: Node = (shell as Control).get_node_or_null("CreditsReader")
                if desk != null and desk.has_method("open"):
                    if watcher != null:
                        watcher.watch_credits(desk)
                    else:
                        desk.call_deferred("open")
        chosen.emit("credits");queue_free()

func select_slot(slot_idx: int) -> void:
    if is_queued_for_deletion():return
    var active_slot:=int(level.get("world_slot")) if is_instance_valid(level) and level.get("world_slot")!=null else 1
    if slot_idx == active_slot:
        choose("continue");return
    release()
    if is_instance_valid(level) and level.has_method("select_save_slot"):
        var skip_save: bool = launch_card or level.get("world_save_blocked") == true
        var switched := false
        if skip_save:
            switched = bool(level.call("select_save_slot", slot_idx, true))
        else:
            switched = bool(level.select_save_slot(slot_idx))
        if not switched:
            # Target slot damaged or blocked; open Settings so player sees recovery UI.
            if level.has_method("_toggle_audio_settings"):
                _suppress_gameplay_hud(level.get("ui_shell"))
                level._toggle_audio_settings()
                _sync_shell_overlay_state(level.get("ui_shell"))
    chosen.emit("slot_%d" % slot_idx);queue_free()

## The world waits behind the card: enemies cannot reach a player who has not
## pressed anything yet. Music keeps playing.
func hold() -> void:
    if holding_pause:return
    if is_instance_valid(level):
        # Keep the world backdrop, not the gameplay bars and entry toast.
        # Restore the exact HUD state before opening any title utility.
        var shell := level.get("ui_shell") as Control
        if is_instance_valid(shell):
            held_hud = shell
            kept_hud_visible = shell.visible
            shell.hide()
        var director: Variant=level.get("audio_director")
        if director is Node and is_instance_valid(director):
            kept_audio_mode=director.process_mode;director.process_mode=Node.PROCESS_MODE_ALWAYS
        var bgm: Variant=level.get("bgm_player")
        if bgm is Node and is_instance_valid(bgm):
            kept_bgm_mode=bgm.process_mode;bgm.process_mode=Node.PROCESS_MODE_ALWAYS
    holding_pause=true
    if get_tree()!=null:
        get_tree().paused=true

func _suppress_gameplay_hud(shell: Variant) -> void:
    if not (shell is Control and is_instance_valid(shell)):
        return
    var shell_ctrl := shell as Control
    for prop in ["hud_card", "location_rule", "location", "currency", "currency_emblem", "mechanism_status", "tutorial_hint", "healing_status", "healing_bar", "boss_name", "boss_bar"]:
        var item: Variant = shell_ctrl.get(prop)
        if item is CanvasItem and is_instance_valid(item):
            (item as CanvasItem).visible = false
    for list_prop in ["tactical_cards", "quick_actions"]:
        var items: Variant = shell_ctrl.get(list_prop)
        if items is Array:
            for entry in items:
                if entry is CanvasItem and is_instance_valid(entry):
                    (entry as CanvasItem).visible = false
    var modal_shade: Variant = shell_ctrl.get("modal_shade")
    if modal_shade is CanvasItem and is_instance_valid(modal_shade):
        (modal_shade as CanvasItem).visible = true
    for child_name in ["hud_card", "HudCard"]:
        var child := shell_ctrl.get_node_or_null(child_name)
        if child is CanvasItem and is_instance_valid(child):
            (child as CanvasItem).visible = false

func _sync_shell_overlay_state(shell: Variant) -> void:
    if not (shell is Control and is_instance_valid(shell)):
        return
    if shell.has_method("_sync_overlay_visibility_and_focus") and shell.get("construction_complete") == true and is_instance_valid(shell.get("level")):
        shell.call("_sync_overlay_visibility_and_focus", 0.0)
    if is_instance_valid(level):
        var overlay: Variant = level.get("active_overlay")
        if overlay != null and not String(overlay).is_empty():
            _suppress_gameplay_hud(shell)

func release(suppress_gameplay_hud: bool = false) -> void:
    if not holding_pause:return
    holding_pause=false
    if is_instance_valid(held_hud):
        if suppress_gameplay_hud:
            _suppress_gameplay_hud(held_hud)
        held_hud.visible = kept_hud_visible
    held_hud = null
    if get_tree()!=null:
        get_tree().paused=false
    if is_instance_valid(level):
        level.set_meta("pause_resume_physics_frame", Engine.get_physics_frames())
        var director: Variant=level.get("audio_director")
        if director is Node and is_instance_valid(director):director.process_mode=kept_audio_mode
        var bgm: Variant=level.get("bgm_player")
        if bgm is Node and is_instance_valid(bgm):bgm.process_mode=kept_bgm_mode
    for action_name in ["jump", "dash"]:
        if InputMap.has_action(action_name):
            Input.action_release(action_name)

func _exit_tree() -> void:
    if holding_pause:
        release()

func choose(action: String) -> void:
    if is_queued_for_deletion():return
    if action=="quit":
        chosen.emit(action)
        var tree:=get_tree()
        if tree!=null:
            var owner:=tree.root.get_node_or_null(NodePath(CLOSE_OWNER_NAME))
            if owner!=null:
                if owner.has_method("request_close"):
                    owner.call("request_close", true)
                else:
                    tree.root.close_requested.emit()
            else:
                tree.quit()
        return
    if action=="achievements":
        show_achievements();return
    if action=="new":
        # Same confirmation and backup as F9; cancelling returns to the journey.
        var dialog: Variant=level.get("new_journey_dialog") if is_instance_valid(level) else null
        var opens_dialog := dialog is ConfirmationDialog and is_instance_valid(dialog)
        if opens_dialog:
            level.set("active_overlay","new_journey")
        release(opens_dialog)
        if opens_dialog:
            dialog.popup_centered()
            if level.has_method("_sync_ui_input_lock"):level.call("_sync_ui_input_lock")
            _sync_shell_overlay_state(level.get("ui_shell"))
        chosen.emit(action);queue_free()
        return
    release()
    if action=="rush":
        chosen.emit(action);queue_free()
        preload("res://scripts/boss_rush.gd").new().begin(level)
        return
    chosen.emit(action);queue_free()

## Earned and unearned alike; the world stays held behind the card.
func show_achievements() -> void:
    var window:=get_node_or_null("Achievements") as AcceptDialog
    if window==null:
        window=AcceptDialog.new();window.name="Achievements";window.title="成就";window.min_size=Vector2i(460,420)
        window.process_mode=Node.PROCESS_MODE_ALWAYS
        var shell: Variant=level.get("ui_shell") if is_instance_valid(level) else null
        if shell is Control and is_instance_valid(shell) and shell.theme!=null:
            window.theme=shell.theme
        add_child(window)
        var column:=VBoxContainer.new();window.add_child(column)
        var list:=ItemList.new();list.name="List";list.custom_minimum_size=Vector2(420,340);column.add_child(list)
        if ResourceLoader.exists("res://scripts/settings_dialog_layout.gd", "Script"):
            var layout_script: Variant=load("res://scripts/settings_dialog_layout.gd")
            if layout_script!=null:
                layout_script.install(window,column,Vector2i(460,420))
        window.visibility_changed.connect(func():
            if not window.visible and buttons.has("achievements"):buttons["achievements"].grab_focus())
    var list:=window.find_child("List",true,false) as ItemList
    preload("res://scripts/achievements.gd").fill(list)
    window.popup_centered();list.grab_focus()
