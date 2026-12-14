extends CanvasLayer
## System pause menu opened by Escape during active exploration or from UI
## shortcuts. Pauses the SceneTree without toggling `ui_input_locked`, so an
## active heal channel freezes cleanly instead of cancelling and wasting energy.
const TYPE := preload("res://scripts/ui_type_scale.gd")
const SPACING := preload("res://scripts/ui_spacing_scale.gd")
const PROMPT_BINDINGS := preload("res://scripts/input_prompt_bindings.gd")
const TITLE_CARD := preload("res://scripts/title_card.gd")
const ACHIEVEMENT_NOTICE := preload("res://scripts/achievement_notice.gd")
const CLOSE_OWNER_NAME := "PilgrimageApplicationClose"
const NODE_NAME := "PauseMenu"
static var closed_frame := -1
static var closed_physics_frame := -1
signal closed(action: String)
var level: Node
var buttons: Dictionary = {}
var audio_sliders: Dictionary = {}
var status_label: Label
var pending_discard_action := ""
var kept_audio_mode := Node.PROCESS_MODE_INHERIT
var kept_bgm_mode := Node.PROCESS_MODE_INHERIT
var holding_pause := false
var opened_frame := -1

static func is_open(world: Node) -> bool:
    if not is_instance_valid(world):
        return false
    var existing := world.get_node_or_null(NODE_NAME)
    return existing != null and not existing.is_queued_for_deletion()

static func toggle(world: Node) -> Node:
    if not is_instance_valid(world):
        return null
    var existing := world.get_node_or_null(NODE_NAME)
    if existing != null and not existing.is_queued_for_deletion():
        existing.choose("resume")
        return null
    return open(world)

static func open(world: Node) -> Node:
    if not is_instance_valid(world) or not world.is_inside_tree():
        return null
    if is_open(world):
        return world.get_node(NODE_NAME)
    var menu := new()
    menu.setup(world)
    world.add_child(menu)
    menu.hold()
    return menu

func setup(world: Node) -> void:
    level = world
    name = NODE_NAME
    layer = 59
    process_mode = Node.PROCESS_MODE_ALWAYS
    opened_frame = Engine.get_process_frames()
    var shade := ColorRect.new()
    shade.name = "Shade"
    shade.color = Color(0.02, 0.025, 0.03, 0.84)
    shade.set_anchors_preset(Control.PRESET_FULL_RECT)
    shade.mouse_filter = Control.MOUSE_FILTER_STOP
    add_child(shade)
    var centre := CenterContainer.new()
    centre.set_anchors_preset(Control.PRESET_FULL_RECT)
    add_child(centre)
    var shell: Variant = world.get("ui_shell")
    if shell is Control and is_instance_valid(shell) and shell.theme != null:
        centre.theme = shell.theme
    var panel := PanelContainer.new()
    panel.name = "PausePanel"
    panel.custom_minimum_size = Vector2(540, 0)
    centre.add_child(panel)
    var margin := MarginContainer.new()
    margin.add_theme_constant_override("margin_left", 20)
    margin.add_theme_constant_override("margin_right", 20)
    margin.add_theme_constant_override("margin_top", 12)
    margin.add_theme_constant_override("margin_bottom", 12)
    panel.add_child(margin)
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", SPACING.TIGHT)
    margin.add_child(column)
    var heading := Label.new()
    heading.name = "Heading"
    heading.text = "暂停"
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.add_theme_font_size_override("font_size", TYPE.BANNER)
    column.add_child(heading)
    var entries := [
        ["resume", "继续旅途"],
        ["settings", "设置与无障碍"],
        ["new_journey", "新旅途"],
        ["title", "保存并返回标题"],
        ["quit", "保存并退出"],
    ]
    var world_mode: bool = world.get("world_mode") == true
    var has_new_dialog: bool = world.get("new_journey_dialog") is ConfirmationDialog and is_instance_valid(world.get("new_journey_dialog"))
    for entry in entries:
        var action := String(entry[0])
        if action == "new_journey" and (not world_mode or not has_new_dialog):
            continue
        if action == "title" and not world_mode:
            continue
        var button := Button.new()
        button.text = String(entry[1])
        button.custom_minimum_size = Vector2(300, 32)
        button.add_theme_font_size_override("font_size", TYPE.ACTION)
        button.pressed.connect(func(): choose(action))
        column.add_child(button)
        buttons[action] = button
    var quick_entries: Array = []
    if world.has_method("_toggle_backpack"):
        quick_entries.append(["backpack", "行囊"])
    if world.has_method("_toggle_map"):
        quick_entries.append(["map", "地图"])
    if world.has_method("_toggle_build"):
        quick_entries.append(["build", "构筑"])
    if not quick_entries.is_empty():
        var quick_row := HBoxContainer.new()
        quick_row.name = "QuickJumpRow"
        quick_row.add_theme_constant_override("separation", SPACING.TIGHT)
        for quick in quick_entries:
            var q_action := String(quick[0])
            var q_btn := Button.new()
            q_btn.name = "QuickJump_" + q_action
            q_btn.text = String(quick[1])
            q_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            q_btn.custom_minimum_size = Vector2(0, 30)
            q_btn.add_theme_font_size_override("font_size", TYPE.CONTROL)
            q_btn.pressed.connect(func(): choose(q_action))
            quick_row.add_child(q_btn)
            buttons[q_action] = q_btn
        column.add_child(quick_row)
    var director: Variant = world.get("audio_director")
    var audio_rows: Variant = world.get("AUDIO_SETTINGS_ROWS")
    var ordered_sliders: Array[HSlider] = []
    if director is Object and is_instance_valid(director) and director.has_method("get_user_volume") and director.has_method("set_user_volume") and audio_rows is Array and not (audio_rows as Array).is_empty():
        var audio_title := Label.new()
        audio_title.name = "PauseAudioHeading"
        audio_title.text = "声音"
        audio_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
        audio_title.add_theme_font_size_override("font_size", TYPE.CAPTION)
        if shell is Control and is_instance_valid(shell) and shell.get("GOLD") is Color:
            audio_title.add_theme_color_override("font_color", shell.get("GOLD"))
        column.add_child(audio_title)
        var audio_box := GridContainer.new()
        audio_box.name = "PauseAudioBox"
        audio_box.columns = 2
        audio_box.add_theme_constant_override("h_separation", SPACING.BLOCK)
        audio_box.add_theme_constant_override("v_separation", SPACING.TIGHT)
        for row_entry in audio_rows:
            if not (row_entry is Array) or (row_entry as Array).size() < 2:
                continue
            var key := String(row_entry[0])
            var row_hbox := HBoxContainer.new()
            row_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            row_hbox.add_theme_constant_override("separation", SPACING.TIGHT)
            var name_label := Label.new()
            name_label.text = String(row_entry[1]).split(" ")[0]
            name_label.custom_minimum_size = Vector2(60, 20)
            name_label.add_theme_font_size_override("font_size", TYPE.CAPTION)
            row_hbox.add_child(name_label)
            var slider := HSlider.new()
            slider.name = "PauseVolume_" + key
            slider.min_value = 0
            slider.max_value = 100
            slider.step = 5
            slider.custom_minimum_size = Vector2(88, 20)
            slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            var current_val := float(director.call("get_user_volume", key))
            slider.value = current_val
            var pct_label := Label.new()
            pct_label.text = "%d%%" % int(round(current_val))
            pct_label.custom_minimum_size = Vector2(40, 20)
            pct_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
            pct_label.add_theme_font_size_override("font_size", TYPE.CAPTION)
            slider.value_changed.connect(func(value: float):
                pct_label.text = "%d%%" % int(round(value))
                if is_instance_valid(director) and director.has_method("set_user_volume"):
                    director.call("set_user_volume", key, value)
                if shell is Control and is_instance_valid(shell):
                    var shell_sliders: Variant = shell.get("settings_sliders")
                    if shell_sliders is Dictionary and shell_sliders.has(key) and is_instance_valid(shell_sliders[key]):
                        shell_sliders[key].set_value_no_signal(value))
            row_hbox.add_child(slider)
            row_hbox.add_child(pct_label)
            audio_box.add_child(row_hbox)
            audio_sliders[key] = slider
            ordered_sliders.append(slider)
        column.add_child(audio_box)
    status_label = Label.new()
    status_label.name = "SaveStatus"
    status_label.visible = false
    status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    status_label.add_theme_font_size_override("font_size", TYPE.CAPTION)
    if shell is Control and is_instance_valid(shell) and shell.get("RED") is Color:
        status_label.add_theme_color_override("font_color", shell.get("RED"))
    column.add_child(status_label)
    var discard_btn := Button.new()
    discard_btn.name = "DiscardLeaveButton"
    discard_btn.visible = false
    discard_btn.custom_minimum_size = Vector2(300, 32)
    discard_btn.add_theme_font_size_override("font_size", TYPE.CONTROL)
    discard_btn.pressed.connect(func(): choose("discard_leave"))
    column.add_child(discard_btn)
    buttons["discard_leave"] = discard_btn
    var hint := Label.new()
    hint.text = "Esc / 手柄 B 继续"
    hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hint.add_theme_font_size_override("font_size", TYPE.CAPTION)
    column.add_child(hint)
    var chord_hint := Label.new()
    chord_hint.name = "GamepadChordHint"
    chord_hint.text = "手柄 L3+Start 暂停 · R3+Start 声音"
    chord_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    chord_hint.add_theme_font_size_override("font_size", TYPE.CAPTION)
    if shell is Control and is_instance_valid(shell) and shell.get("MUTED") is Color:
        chord_hint.add_theme_color_override("font_color", shell.get("MUTED"))
    column.add_child(chord_hint)
    call_deferred("_wire_slider_focus", ordered_sliders)
    buttons["resume"].call_deferred("grab_focus")

func _wire_slider_focus(ordered_sliders: Array[HSlider]) -> void:
    if ordered_sliders.is_empty():
        return
    for idx in ordered_sliders.size():
        var cur := ordered_sliders[idx]
        if not is_instance_valid(cur) or not cur.is_inside_tree():
            continue
        if idx > 0 and is_instance_valid(ordered_sliders[idx - 1]):
            cur.focus_neighbor_top = cur.get_path_to(ordered_sliders[idx - 1])
        if idx + 1 < ordered_sliders.size() and is_instance_valid(ordered_sliders[idx + 1]):
            cur.focus_neighbor_bottom = cur.get_path_to(ordered_sliders[idx + 1])

func hold() -> void:
    if holding_pause:
        return
    PROMPT_BINDINGS.clear_held_joy_buttons()
    if is_instance_valid(level):
        var director: Variant = level.get("audio_director")
        if director is Node and is_instance_valid(director):
            kept_audio_mode = director.process_mode
            director.process_mode = Node.PROCESS_MODE_ALWAYS
        var bgm: Variant = level.get("bgm_player")
        if bgm is Node and is_instance_valid(bgm):
            kept_bgm_mode = bgm.process_mode
            bgm.process_mode = Node.PROCESS_MODE_ALWAYS
    holding_pause = true
    if get_tree() != null:
        get_tree().paused = true

func release() -> void:
    if not holding_pause:
        return
    holding_pause = false
    PROMPT_BINDINGS.clear_held_joy_buttons()
    if get_tree() != null:
        get_tree().paused = false
    if is_instance_valid(level):
        var director: Variant = level.get("audio_director")
        if director is Node and is_instance_valid(director):
            director.process_mode = kept_audio_mode
        var bgm: Variant = level.get("bgm_player")
        if bgm is Node and is_instance_valid(bgm):
            bgm.process_mode = kept_bgm_mode

func _exit_tree() -> void:
    if holding_pause:
        release()

func _mark_closed(resume_input: InputEvent = null) -> void:
    PROMPT_BINDINGS.clear_held_joy_buttons()
    closed_frame = Engine.get_process_frames()
    closed_physics_frame = Engine.get_physics_frames()
    if is_instance_valid(level):
        level.set_meta("pause_suppress_frame", closed_frame)
        level.set_meta("pause_resume_physics_frame", closed_physics_frame)
        if resume_input != null:
            level.set_meta(&"pause_resume_input_event", resume_input)
        elif level.has_meta(&"pause_resume_input_event"):
            level.remove_meta(&"pause_resume_input_event")
        level.set_meta("gamepad_chord_frame", closed_frame)
    for action_name in ["close_overlay", "dash", "jump", "inventory", "map", "build_menu"]:
        if InputMap.has_action(action_name):
            Input.action_release(action_name)
    # Release only a Heal press that actually closed this menu, so a separate
    # Heal input can register even before the next physics tick.
    if resume_input != null and InputMap.has_action(&"heal") and resume_input.is_action_pressed(&"heal"):
        Input.action_release(&"heal")
    if name == NODE_NAME:
        name = "PauseMenuClosing"

func _input(event: InputEvent) -> void:
    if event is InputEventJoypadButton and not event.pressed:
        PROMPT_BINDINGS.observe(event)
    if is_queued_for_deletion() or Engine.get_process_frames() == opened_frame:
        return
    var cancel_key: bool = event is InputEventKey and event.pressed and not event.echo and (event.physical_keycode == KEY_ESCAPE or event.keycode == KEY_ESCAPE)
    var cancel_pad: bool = event is InputEventJoypadButton and event.pressed and (event.button_index == JOY_BUTTON_B or event.button_index == JOY_BUTTON_START)
    if cancel_key or cancel_pad:
        get_viewport().set_input_as_handled()
        choose("resume", event)

static func _is_player_dying(target_level: Node) -> bool:
    if not is_instance_valid(target_level):
        return false
    var player: Variant = target_level.get("player")
    if player == null or not (player is Object) or not is_instance_valid(player):
        return false
    var hp_val: Variant = player.get("hp")
    var timer_val: Variant = player.get("death_timer")
    return (hp_val != null and int(hp_val) <= 0) or (timer_val != null and float(timer_val) > 0.0)

static func _flush_dying_respawn_snapshot(target_level: Node) -> bool:
    if not is_instance_valid(target_level):
        return true
    if not target_level.has_method("_persist_world_change"):
        return true
    var player: Variant = target_level.get("player")
    if player == null or not (player is Object) or not is_instance_valid(player):
        return true
    var active_spawn: Vector2 = target_level.get("active_spawn") if target_level.get("active_spawn") is Vector2 else Vector2.ZERO
    var max_hp := maxi(1, int(player.get("max_hp")) if player.get("max_hp") != null else 5)
    var patch: Dictionary = {"hp": max_hp, "energy": 0, "entry": active_spawn}
    var charging_death := not bool(target_level.get("death_recorded"))
    if charging_death:
        var currency := int(target_level.get("currency_count"))
        var lost := int(currency / 2)
        var safe_ground: Vector2 = target_level.get("last_safe_ground") if target_level.get("last_safe_ground") is Vector2 else Vector2.ZERO
        var recovery: Vector2 = safe_ground if safe_ground != Vector2.ZERO else active_spawn
        if bool(target_level.get("boss_spawned")):
            recovery = active_spawn
        var config: Variant = target_level.get("config")
        var region_id := String(config.get("id", "")) if config is Dictionary else ""
        patch["currency"] = currency - lost
        # A death that costs nothing must not replace an unclaimed knot.
        if lost > 0 and not region_id.is_empty():
            patch["death_cache"] = {"region_id": region_id, "position": [recovery.x, recovery.y], "currency": lost}
    var result: Dictionary = target_level.call("_persist_world_change", patch)
    if not bool(result.get("ok", false)):
        return false
    if result.has("candidate") and target_level.get("world_state") != null:
        target_level.world_state.data = result.candidate
    if charging_death and result.has("candidate"):
        target_level.set("currency_count", int(result.candidate.currency))
        target_level.set("death_recorded", true)
        if target_level.has_method("_spawn_death_cache"):
            target_level.call("_spawn_death_cache")
    var clock: Variant = target_level.get("journey_clock")
    if clock != null and clock.has_method("flush"):
        clock.call("flush")
    return true

func _save_if_ready() -> bool:
    if not is_instance_valid(level):
        return true
    if level.has_method("_save_world") and level.get("world_mode") == true and level.get("initial_region_ready") == true and level.get("world_loading") != true and level.get("chapter_transitioning") != true:
        if _is_player_dying(level):
            return _flush_dying_respawn_snapshot(level)
        return level._save_world() == true
    return true

func _show_save_failure(action: String) -> void:
    pending_discard_action = action
    if is_instance_valid(status_label):
        status_label.text = "保存失败，未退出。请检查磁盘空间或权限后重试。" if action == "quit" else "保存失败，未返回标题。请检查磁盘空间或权限后重试。"
        status_label.visible = true
    if buttons.has("discard_leave") and is_instance_valid(buttons["discard_leave"]):
        var btn: Button = buttons["discard_leave"]
        btn.text = "不保存直接退出" if action == "quit" else "不保存返回标题"
        btn.visible = true
        btn.grab_focus()

func _leave_world(action: String, discarded: bool = false, fresh_notice: CanvasLayer = null) -> void:
    if action == "quit":
        _mark_closed()
        release()
        closed.emit(action)
        queue_free()
        var tree := get_tree()
        if tree != null:
            var owner := tree.root.get_node_or_null(NodePath(CLOSE_OWNER_NAME))
            if owner != null:
                if owner.has_method("request_close"):
                    owner.call("request_close", true)
                else:
                    tree.root.close_requested.emit()
            else:
                tree.quit()
        return
    if action == "title":
        _mark_closed()
        release()
        closed.emit(action)
        queue_free()
        if is_instance_valid(level):
            var has_journey := true
            if discarded:
                var save_path := String(level.get("world_save_path")) if level.get("world_save_path") != null else ""
                if not save_path.is_empty():
                    has_journey = FileAccess.file_exists(save_path)
            var notice := level.get_node_or_null("AchievementNotice")
            if notice != null and notice != fresh_notice:
                notice.queue_free()
            var card := TITLE_CARD.open(level, has_journey)
            # A first unlock during the save belongs to the title. Its timer
            # runs there while gameplay is paused and it cannot return on resume.
            if is_instance_valid(fresh_notice) and fresh_notice == notice:
                fresh_notice.reparent(card, false)
                fresh_notice.layer = card.layer + 1

func choose(action: String, resume_input: InputEvent = null) -> void:
    if is_queued_for_deletion():
        return
    if action == "discard_leave":
        if pending_discard_action == "quit" or pending_discard_action == "title":
            _leave_world(pending_discard_action, true)
        return
    if action == "quit" or action == "title":
        var previous: ACHIEVEMENT_NOTICE
        if action == "title" and is_instance_valid(level):
            previous = level.get_node_or_null("AchievementNotice") as ACHIEVEMENT_NOTICE
        var serial := previous.presentation_serial if previous != null else 0
        if not _save_if_ready():
            _show_save_failure(action)
            return
        var fresh: ACHIEVEMENT_NOTICE
        if action == "title" and is_instance_valid(level):
            var current := level.get_node_or_null("AchievementNotice") as ACHIEVEMENT_NOTICE
            if current != null and (current != previous or current.presentation_serial != serial):
                fresh = current
        _leave_world(action, false, fresh)
        return
    var target_level := level
    _mark_closed(resume_input if action == "resume" else null)
    release()
    if action == "settings" and is_instance_valid(target_level) and target_level.has_method("_toggle_audio_settings"):
        target_level._toggle_audio_settings()
        TITLE_CARD.arm_settings_return(target_level, "pause", false, false, "settings")
    elif action == "backpack" and is_instance_valid(target_level) and target_level.has_method("_toggle_backpack"):
        target_level._toggle_backpack()
    elif action == "map" and is_instance_valid(target_level) and target_level.has_method("_toggle_map"):
        target_level._toggle_map()
    elif action == "build" and is_instance_valid(target_level) and target_level.has_method("_toggle_build"):
        target_level._toggle_build()
    elif action == "new_journey" and is_instance_valid(target_level):
        var dialog: Variant = target_level.get("new_journey_dialog")
        if dialog is ConfirmationDialog and is_instance_valid(dialog):
            dialog.popup_centered()
            target_level.set("active_overlay", "new_journey")
            if target_level.has_method("_sync_ui_input_lock"):
                target_level.call("_sync_ui_input_lock")
    closed.emit(action)
    queue_free()
