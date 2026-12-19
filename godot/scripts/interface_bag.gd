extends RefCounted
## The bag page: building it, filtering and refreshing inventory, item details, pins and selection.
## Moved out of pilgrimage_interface.gd unchanged in behaviour; it keeps one-line
## methods of the same names, so callers and validations are unaffected.
const ART := preload("res://scripts/hand_drawn_assets.gd")
const BAG_CHROME := preload("res://scripts/bag_journal_chrome.gd")
const SPACING := preload("res://scripts/ui_spacing_scale.gd")
const CONTROLS := preload("res://scripts/authored_control_hints.gd")
const ABILITY_ROLES := preload("res://scripts/permanent_ability_roles.gd")
const ITEM_USE_PATH := "res://data/item_use_summaries.json"

const TYPE := preload("res://scripts/ui_type_scale.gd")
const TOOL_LAUNCHERS := ["ResourcePurposeButton","GoalDeskButton","CombatDeskButton","JournalMarkButton"]
const WISH_COMPLETE_FLAGS := {
    "map_fragment": "item_map_fragment_returned",
    "worker_badge": "item_worker_badge_returned",
    "pollen_wax": "item_pollen_wax_returned",
    "silent_order": "item_silent_order_returned",
}

static func build_bag(ui: Node) -> void:
    build_bag_frame(ui)
    build_bag_list(ui)
    build_bag_journal_tools(ui)
    build_bag_detail(ui)


## Panel, wells and category tabs.
static func build_bag_frame(ui: Node) -> void:
    ui.bag=ui._panel(ui,"巡礼行囊",Vector2(85,54),Vector2(1110,600))
    ui.bag.name="BackpackOverlay"
    var more: Button=ui._button(ui.bag,"更多",Vector2(34,98),Vector2(118,32),func():refresh_tool_launchers(ui))
    more.name="BagMoreButton"
    more.toggle_mode=true
    more.add_theme_font_size_override("font_size",TYPE.CONTROL)
    ui.bag.visibility_changed.connect(func():
        if not ui.bag.visible:
            more.set_pressed_no_signal(false)
            refresh_tool_launchers(ui))
    ui._well(ui.bag,Vector2(724,136),Vector2(356,444))
    ui._well(ui.bag,Vector2(26,186),Vector2(665,354))
    ui._icon(ui.bag,ART.item("currency"),Vector2(848,31),Vector2(28,28))
    ui.bag_currency=ui._label(ui.bag,"",Vector2(883,32),Vector2(120,30),20,ui.GOLD)
    var bag_settings: Button = ui._button(ui.bag,"设置",Vector2(604,24),Vector2(104,34),func():
        if ui.level!=null and is_instance_valid(ui.level):ui.level._toggle_audio_settings())
    bag_settings.name="BagSettingsButton";bag_settings.add_theme_font_size_override("font_size",TYPE.CONTROL)
    var bag_pause: Button = ui._button(ui.bag,"暂停菜单",Vector2(718,24),Vector2(116,34),func():
        if ui.level!=null and is_instance_valid(ui.level) and ui.level.has_method("_open_pause_menu"):
            ui.level._close_overlays()
            ui.level._open_pause_menu())
    bag_pause.name="BagPauseMenuButton";bag_pause.add_theme_font_size_override("font_size",TYPE.CONTROL)
    var categories:= ["全部","织具","遗物","材料","要物","旅记"]
    var tab_widths := [65.0, 82.0, 83.0, 116.0, 121.0, 144.0]
    var tab_x := 34.0
    for i in categories.size():
        var category: String=categories[i]
        var width: float = tab_widths[i]
        var button = ui._button(ui.bag,category,Vector2(tab_x,136),Vector2(width,38),func():
            if ui.level!=null and ui.level.has_method("_play_sfx"):ui.level.call("_play_sfx","ui_menu_move_1",-6.0)
            ui.bag_category=category
            ui.refresh_inventory())
        tab_x += width + 7.0
        ui.bag_tabs.append(button)
        button.set_meta("bag_category",category)
        button.set_meta("inscription_tab",true)
        button.clip_text=true
        button.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
        button.add_theme_font_size_override("font_size",20)
    BAG_CHROME.mount(ui)



## List scroll and the journal filter row.
static func build_bag_list(ui: Node) -> void:
    var scroll:=ScrollContainer.new()
    scroll.position=Vector2(34,194)
    scroll.size=Vector2(645,337)
    scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
    ui.bag.add_child(scroll)
    ui.bag_scroll=scroll
    ui.journal_filters=HBoxContainer.new()
    ui.journal_filters.position=Vector2(34,189)
    ui.journal_filters.size.x=645
    ui.journal_filters.add_theme_constant_override("separation",SPACING.TIGHT)
    ui.journal_filters.visible=false
    ui.bag.add_child(ui.journal_filters)
    var filters:=[["all","全部"],["main","主线"],["quest","委托"],["evidence","证词"],["enemy","敌人"],["ending","结局"],["guide","手册"],["ability","能力"],["people","人物"],["voice","自述"]]
    for pair in filters:
        var filter_id:=String(pair[0])
        var filter_label:=String(pair[1])
        var filter_button = ui._button(ui.journal_filters,filter_label,Vector2.ZERO,Vector2(0,28),func():
            if ui.level!=null and ui.level.has_method("_play_sfx"):ui.level.call("_play_sfx","ui_menu_move_2",-6.0)
            ui.journal_filter=filter_id
            ui.journal_selection=0
            ui.bag_scroll.scroll_vertical=0
            ui.refresh_inventory())
        filter_button.set_meta("filter_label",filter_label)
        filter_button.custom_minimum_size.y=28
        filter_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
        for state in ["normal","hover","focus","pressed","disabled"]:
            var frame: StyleBox = filter_button.get_theme_stylebox(state)
            frame.set_content_margin(SIDE_LEFT,4)
            frame.set_content_margin(SIDE_RIGHT,4)
        filter_button.add_theme_font_size_override("font_size",TYPE.CAPTION)
        ui.journal_filter_buttons[filter_id]=filter_button


## Journal search, toggles and sort, the find dialog and the item grid.
static func build_bag_journal_tools(ui: Node) -> void:
    ui.journal_tools=HBoxContainer.new()
    ui.journal_tools.position=Vector2(34,222)
    ui.journal_tools.size=Vector2(645,30)
    ui.journal_tools.add_theme_constant_override("separation",SPACING.TIGHT)
    ui.bag.add_child(ui.journal_tools)
    # Enter the tree before setting text: shaping text on a detached control
    # costs several ms each (see the 10-21 UI rebuild report).
    ui.journal_search=LineEdit.new()
    ui.journal_search.custom_minimum_size=Vector2(88,30)
    ui.journal_search.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    ui.journal_search.add_theme_font_size_override("font_size",TYPE.CONTROL)
    ui.journal_tools.add_child(ui.journal_search)
    ui.journal_search.placeholder_text="搜索旅记"
    ui.journal_search.tooltip_text="只搜索已知标题和正文。空格分词；双引号或中文引号查短语；-词语 排除匹配。"
    ui.journal_search.max_length=80
    ui.journal_search.text_changed.connect(func(_value: String):ui.journal_selection=0;ui.refresh_inventory())
    ui.journal_unread=CheckButton.new()
    ui.journal_unread.add_theme_font_size_override("font_size",TYPE.CONTROL)
    ui.journal_tools.add_child(ui.journal_unread)
    ui.journal_unread.text="仅未读"
    ui.journal_unread.toggled.connect(func(_value: bool):ui.journal_selection=0;ui.refresh_inventory())
    ui.journal_stars=CheckButton.new()
    ui.journal_stars.add_theme_font_size_override("font_size",TYPE.CONTROL)
    ui.journal_tools.add_child(ui.journal_stars)
    ui.journal_stars.text="仅收藏"
    ui.journal_stars.toggled.connect(func(_value: bool):ui.journal_selection=0;ui.refresh_inventory())
    ui.journal_sort=OptionButton.new()
    ui.journal_sort.add_theme_font_size_override("font_size",TYPE.CONTROL)
    ui.journal_sort.custom_minimum_size=Vector2(127,30)
    ui.journal_tools.add_child(ui.journal_sort)
    ui.journal_sort.add_item("旅途顺序")
    ui.journal_sort.add_item("按标题")
    ui.journal_sort.add_item("未读优先")
    preload("res://scripts/journal_find_dialog.gd").install(ui)
    ui.journal_sort.item_selected.connect(func(_index: int):ui.journal_selection=0;ui.refresh_inventory())
    ui.journal_count=ui._label(ui.bag,"",Vector2(34,255),Vector2(645,20),12,ui.MUTED)
    ui.bag_grid=GridContainer.new()
    ui.bag_grid.columns=6
    ui.bag_grid.add_theme_constant_override("h_separation",SPACING.ROW)
    ui.bag_grid.add_theme_constant_override("v_separation",10)
    ui.bag_scroll.add_child(ui.bag_grid)


## Detail pane, its buttons and the bag's dialogs.
static func build_bag_detail(ui: Node) -> void:
    var divider:=ColorRect.new()
    divider.position=Vector2(704,178)
    divider.size=Vector2(1,357)
    divider.color=Color(.52,.46,.35,.45)
    divider.mouse_filter=Control.MOUSE_FILTER_IGNORE
    ui.bag.add_child(divider)
    ui.bag_icon=ui._icon(ui.bag,null,Vector2(834,166),Vector2(95,95))
    ui.bag_name=ui._label(ui.bag,"",Vector2(734,273),Vector2(342,34),23)
    ui.bag_name.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    ui.bag_name.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
    ui.bag_category_label=ui._label(ui.bag,"",Vector2(734,314),Vector2(342,26),TYPE.BODY,ui.GOLD)
    ui.bag_category_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    ui.bag_description=RichTextLabel.new()
    ui.bag_description.position=Vector2(738,354)
    ui.bag_description.size=Vector2(330,160)
    ui.bag_description.add_theme_font_size_override("normal_font_size",TYPE.ACTION)
    ui.bag_description.add_theme_color_override("default_color",ui.IVORY)
    ui.bag_description.scroll_active=true
    ui.bag.add_child(ui.bag_description)
    var details: Button=ui._button(ui.bag,"详情",Vector2(738,533),Vector2(118,35),func():
        var button: Button=ui.bag.get_node("BagItemDetails")
        var selected: String=String(button.get_meta("item_id",""))
        if not selected.is_empty():
            button.set_meta("expanded",not bool(button.get_meta("expanded",false)))
            show_inventory_detail(ui,selected)
            ui.bag_description.get_v_scroll_bar().value=0)
    details.name="BagItemDetails"
    details.visible=false
    ui.bag.visibility_changed.connect(func():
        if not ui.bag.visible:
            reset_item_detail_layout(ui))
    ui.bag.visibility_changed.connect(ui._journal_bag_visibility_changed)
    ui.bag_pin=ui._button(ui.bag,"钉在旅记",Vector2(738,533),Vector2(330,35),ui._pin_item)
    ui.journal_mark_button=ui._button(ui.bag,"标为已读",Vector2(738,571),Vector2(160,27),ui._toggle_journal_read)
    ui.journal_star_button=ui._button(ui.bag,"收藏记录",Vector2(908,571),Vector2(160,27),ui._toggle_journal_star)
    ui.journal_mark_button.add_theme_font_size_override("font_size",TYPE.CONTROL)
    ui.journal_star_button.add_theme_font_size_override("font_size",TYPE.CONTROL)
    ui.journal_batch_button=ui._button(ui.bag,"筛选结果标已读",Vector2(562,571),Vector2(166,27),ui._open_journal_batch)
    ui.journal_batch_button.add_theme_font_size_override("font_size",TYPE.CONTROL)
    ui.journal_batch_button.tooltip_text="确认后，将当前筛选中最多256条已知记录标为已读；不推进任务。"
    ui.bag_footer_hint=ui._label(ui.bag,"",Vector2(34,552),Vector2(520,30),TYPE.CAPTION,ui.MUTED)
    ui._refresh_bag_footer_hint()
    ui.legacy_bag_text=ui._label(ui.bag,"",Vector2.ZERO,Vector2.ZERO)
    preload("res://scripts/resource_purpose_dialog.gd").setup(ui)
    preload("res://scripts/journal_mark_desk.gd").install(ui)
    ui.legacy_bag_detail=ui._label(ui.bag,"",Vector2.ZERO,Vector2.ZERO)
    ui.legacy_bag_text.visible=false
    ui.legacy_bag_detail.visible=false
    BAG_CHROME.sync_bag(ui,"","",false)


static func matches(ui: Node, category: String) -> bool:
    match ui.bag_category:
        "织具":return category in ["Tools","Abilities","Charms","Upgrades"]
        "遗物":return category=="Relics"
        "材料":return category=="Materials"
        "要物":return category in ["Quest","Combat"]
    return true


static func refresh_tool_launchers(ui: Node) -> void:
    var more := ui.bag.get_node_or_null("BagMoreButton") as Button
    if more==null:return
    more.text="收起工具" if more.button_pressed else "更多"
    for node_name in TOOL_LAUNCHERS:
        var launcher := ui.bag.get_node_or_null(node_name) as Button
        if launcher!=null:
            launcher.visible=more.button_pressed and (node_name!="JournalMarkButton" or ui.bag_category=="旅记")


static func refresh_inventory(ui: Node) -> void:
    if ui.bag_grid==null:return
    refresh_tool_launchers(ui)
    if ui.has_node("JournalMarkDesk"):ui.get_node("JournalMarkDesk").refresh_launcher()
    if ui.bag_category=="旅记":
        reset_item_detail_layout(ui)
        var sources = preload("res://scripts/journal_sources.gd").links(String(ui.journal_current_document.get("key","")),ui.level.inventory_counts,ui.level.story_flags)
        ui.bag_pin.disabled=sources.is_empty()
        ui.bag_pin.text="回看来源 · %d条" % sources.size() if not sources.is_empty() else "PgUp/PgDn · LB/RB 翻页"
        ui.bag_pin.tooltip_text="回看本条引用的已知原始记录；关闭后回到原文。" if not sources.is_empty() else "Home 到开头，End 到末尾；切换记录后保留本次阅读位置。"
    if is_instance_valid(ui.journal_source_dialog):ui.journal_source_dialog.refresh_binding()
    if ui.journal_filters!=null:
        ui.journal_filters.visible=ui.bag_category=="旅记"
        ui.bag_scroll.position.y=279 if ui.journal_filters.visible else 194
        ui.bag_scroll.size.y=252 if ui.journal_filters.visible else 337
        for control in [ui.journal_tools,ui.journal_count,ui.journal_mark_button,ui.journal_star_button,ui.journal_batch_button]:control.visible=ui.journal_filters.visible
    var selected_before: String = ui.inventory_build_selection
    var focused_before := item_focus_id(ui)
    ui.begin_inventory_refresh()
    if ui.bag_category=="旅记":
        ui._refresh_journal()
        return
    for item_id in ui._visible_inventory_ids():
        ui.append_inventory_item(item_id)
    ui.finish_inventory_refresh()
    if not focused_before.is_empty() and is_instance_valid(ui.level) and ui.level.active_overlay == "backpack" and not ui.has_modal_window():
        # An explicit selection moves its GUI focus. Passive rebuilding keeps
        # the tile the player is browsing even before they activate it.
        var preferred: String = focused_before if ui.inventory_build_selection == selected_before else ui.inventory_build_selection
        if not focus_item(ui, preferred):
            ui._focus_overlay("backpack", false)


static func item_focus_id(ui: Node) -> String:
    var viewport: Viewport = ui.get_viewport()
    var control: Control = viewport.gui_get_focus_owner() if viewport != null else null
    if is_instance_valid(control) and control.get_parent() == ui.bag_grid:
        return String(control.get_meta("item_id", ""))
    return ""


static func select_after_native_focus(ui: Node, before: String) -> void:
    if not is_instance_valid(ui.level) or not ui.bag.visible or ui.level.active_overlay != "backpack" or ui.bag_category == "旅记" or ui.has_modal_window():
        return
    var item_id := item_focus_id(ui)
    if item_id.is_empty() or item_id == before or item_id == ui.inventory_build_selection:
        return
    var index: int = ui.level.backpack_entry_ids.find(item_id)
    if index < 0:
        return
    var selected_before: String = ui.inventory_build_selection
    ui.level.backpack_selection = index
    ui.inventory_build_selection = item_id
    ui.level._refresh_backpack_detail()
    # Update only the two styles and the preview. Keep tile identity,
    # scroll position and the native focus selected by the GUI.
    for tile in ui.bag_grid.get_children():
        var tile_id: String = tile.get_meta("item_id", "")
        if tile_id == selected_before:
            tile.add_theme_stylebox_override("normal", tile.get_meta("inventory_normal_style"))
        elif tile_id == item_id:
            tile.add_theme_stylebox_override("normal", ui._style(Color(.2,.065,.055,.2),ui.RED,2))
    show_inventory_detail(ui, item_id)


static func focus_selected_item(ui: Node) -> bool:
    return focus_item(ui, ui.inventory_build_selection)


static func focus_item(ui: Node, item_id: String) -> bool:
    if not is_instance_valid(ui.level) or item_id.is_empty() or ui.bag_grid == null or ui.bag_category == "旅记" or ui.level.active_overlay != "backpack" or ui.has_modal_window():
        return false
    for control in ui.bag_grid.get_children():
        if String(control.get_meta("item_id", "")) == item_id and ui._is_navigable_focus(control):
            control.grab_focus()
            # PilgrimageButton reveals the focus in its scroll container.
            return true
    return false


static func begin_inventory_refresh(ui: Node) -> void:
    if is_instance_valid(ui.journal_source_dialog):ui.journal_source_dialog.refresh_binding()
    ui._remember_journal_scroll()
    if ui.bag_category!="旅记":
        ui.journal_reading_key=""
        ui.journal_restore_pending=false
    if ui.bag_pin!=null:
        ui.bag_pin.text="PgUp/PgDn · LB/RB 翻页" if ui.bag_category=="旅记" else "钉在旅记"
        ui.bag_pin.tooltip_text="Home 到开头，End 到末尾；切换记录后保留本次阅读位置。" if ui.bag_category=="旅记" else ""
    (ui.bag.get_node("InscribedTitle") as TextureRect).texture=ui.inscription_mark("journal" if ui.bag_category=="旅记" else "inventory")
    (ui.bag.get_node("InscriptionSubtitle") as Label).text="证词与心愿" if ui.bag_category=="旅记" else "器物与旧物"
    for node in ui.bag_grid.get_children():
        ui.bag_grid.remove_child(node)
        node.queue_free()
    ui.bag_currency.text=str(ui.level.currency_count)
    ui.bag_grid.columns=6
    ui.inventory_build_selection=ui._reconcile_inventory_selection()


static func is_deliverable_wish_item(ui: Node, item_id: String) -> bool:
    if ui.level == null or item_id.is_empty():
        return false
    var counts: Variant = ui.level.get("inventory_counts")
    var flags: Variant = ui.level.get("story_flags")
    if not counts is Dictionary or int(counts.get(item_id, 0)) <= 0:
        return false
    if not flags is Dictionary:
        return false
    if WISH_COMPLETE_FLAGS.has(item_id):
        return not bool(flags.get(WISH_COMPLETE_FLAGS[item_id], false))
    var cfg: Variant = ui.level.get("config")
    if cfg is Dictionary:
        for npc in cfg.get("npcs", []):
            if not npc is Dictionary:
                continue
            var quest: Variant = npc.get("dialogue_topics", {}).get("quest", {})
            if quest is Dictionary and String(quest.get("item", "")) == item_id:
                var done_flag := String(quest.get("complete_flag", ""))
                return done_flag.is_empty() or not bool(flags.get(done_flag, false))
    return false


static func _all_known_journal_records(ui: Node) -> Array:
    if ui.level == null or not bool(ui.level.get("world_mode")):
        return []
    var narrative: Variant = ui.level.get("world_narrative")
    if narrative == null:
        return []
    var guide_bindings: Dictionary = {}
    for action in ui.REMAPPABLE_ACTIONS:
        guide_bindings[action] = ui._short_binding(action)
    var heal: Dictionary = {}
    if is_instance_valid(ui.level.player) and ui.level.player.has_method("get_combat_ui_state"):
        heal = ui.level.player.get_combat_ui_state().get("heal", {})
    var recall := preload("res://scripts/death_recall.gd")
    var records: Array = preload("res://scripts/field_guide.gd").records(heal, guide_bindings, recall.bosses_defeated(ui.level.story_flags) >= recall.REQUIRED_BOSSES, ui.level.inventory_counts)
    records.append_array(preload("res://scripts/scene_history.gd").records(ui.level.story_flags))
    records.append_array(preload("res://scripts/hidden_clue_notes.gd").journal(preload("res://scripts/world_routes.gd").cached_hidden_clues(), ui.level.story_flags))
    records.append_array(preload("res://scripts/protagonist_voice.gd").records(ui.level.inventory_counts, ui.level.story_flags))
    records.append_array(preload("res://scripts/npc_recollections.gd").records(ui.level.story_flags))
    records.append_array(preload("res://scripts/narrative_inquiries.gd").records(ui.level.story_flags))
    records.append_array(preload("res://scripts/ending_return_journal.gd").records(ui.level.inventory_counts, ui.level.story_flags))
    records.append_array(preload("res://scripts/known_world_terms.gd").records(ui.level.inventory_counts))
    records.append_array(preload("res://scripts/guardian_identities.gd").records(ui.level.story_flags))
    records.append_array(preload("res://scripts/known_inquiry_contacts.gd").records(ui.level.inventory_counts, ui.level.story_flags))
    var progress: Dictionary = {}
    if narrative.has_method("evaluate_progress"):
        progress = narrative.call("evaluate_progress", ui.level.inventory_counts, ui.level.story_flags)
    if not progress.is_empty():
        if progress.get("main_line") is Dictionary and not progress.main_line.is_empty():
            var main_entry: Dictionary = progress.main_line.duplicate(true)
            main_entry["record_kind"] = "main"
            records.push_front(main_entry)
        for value in progress.get("quests", []):
            var entry: Dictionary = value.duplicate(true)
            entry["record_kind"] = "quest"
            records.append(entry)
        for value in progress.get("known_entries", progress.get("entries", [])):
            var entry: Dictionary = value.duplicate(true)
            entry["record_kind"] = "evidence"
            records.append(entry)
        for value in progress.get("endings", []):
            var entry: Dictionary = value.duplicate(true)
            entry["record_kind"] = "ending"
            records.append(entry)
    else:
        if narrative.has_method("quest_journal"):
            for value in narrative.call("quest_journal", ui.level.inventory_counts, ui.level.story_flags):
                var entry: Dictionary = value.duplicate(true)
                entry["record_kind"] = "quest"
                records.append(entry)
        if narrative.has_method("evaluate_evidence"):
            var evidence: Dictionary = narrative.call("evaluate_evidence", ui.level.inventory_counts, ui.level.story_flags)
            for value in evidence.get("entries", []):
                var entry: Dictionary = value.duplicate(true)
                entry["record_kind"] = "evidence"
                records.append(entry)
    records.append_array(preload("res://scripts/enemy_journal.gd").records(ui.level.story_flags))
    return records


static func refresh_journal_badges(ui: Node) -> void:
    var counts := {"all": 0}
    var records := _all_known_journal_records(ui)
    if not records.is_empty():
        ui.journal_catalog.path = ui.journal_preferences_path
        var scope_value: Variant = ui.level.get("world_save_path")
        ui.journal_catalog.configure(scope_value if scope_value is String else "session")
        var read_map: Dictionary = ui.journal_catalog.profiles.get(ui.journal_catalog.scope, {}).get("read", {})
        for entry in records:
            if not entry is Dictionary:
                continue
            var key := String(entry.get("record_kind", "")) + ":" + String(entry.get("id", ""))
            var is_read_entry := false
            if read_map.has(key):
                var presentation: Dictionary = ui._journal_presentation(entry)
                var title := String(entry.get("title", entry.get("id", "")))
                var fp: String = ui.journal_catalog.fingerprint(title,String(presentation.category),String(presentation.text),presentation.get("identity_text"))
                is_read_entry = String(read_map[key]) == fp
            if is_read_entry:
                continue
            counts["all"] = int(counts.get("all", 0)) + 1
            var kind := String(entry.get("record_kind", ""))
            if not kind.is_empty():
                counts[kind] = int(counts.get(kind, 0)) + 1
            if ABILITY_ROLES.is_ability(entry):
                counts["ability"] = int(counts.get("ability", 0)) + 1
    var total := int(counts.get("all", 0))
    for tab in ui.bag_tabs:
        var cat := String(tab.get_meta("bag_category", tab.text))
        if cat == "旅记":
            var next_tab_text := "旅记" + ("(%d)" % total) if total > 0 else "旅记"
            if tab.text != next_tab_text:
                tab.text = next_tab_text
        tab.add_theme_stylebox_override("normal", ui._tab_style(cat == ui.bag_category))
    for filter_id in ui.journal_filter_buttons:
        var btn: Button = ui.journal_filter_buttons[filter_id]
        var base := String(btn.get_meta("filter_label", btn.text))
        var n := int(counts.get(filter_id, 0))
        # Keep category names legible; the journal tab still shows the total
        # and the category's unread count is available without squeezing its label.
        var count_hint := ("%s · %d 条未读" % [base, n]) if n > 0 else ""
        if btn.tooltip_text != count_hint:
            btn.tooltip_text = count_hint


static func append_inventory_item(ui: Node, item_id: String) -> void:
    var button = ui._button(ui.bag_grid,"",Vector2.ZERO,Vector2(94,98),func():
        ui.level.backpack_selection=ui.level.backpack_entry_ids.find(item_id)
        ui.level._refresh_backpack_detail()
        ui.refresh_inventory())
    button.set_meta("item_id",item_id)
    var wish_ready := is_deliverable_wish_item(ui, item_id)
    var normal_style: StyleBox = ui._style(Color(0.22, 0.17, 0.08, 0.78), ui.GOLD, 2) if wish_ready else button.get_theme_stylebox("normal")
    button.set_meta("inventory_normal_style", normal_style)
    if wish_ready:
        button.set_meta("wish_deliverable", true)
        button.add_theme_stylebox_override("normal", normal_style)
    button.custom_minimum_size=Vector2(94,98)
    if item_id==ui.inventory_build_selection:
        button.add_theme_stylebox_override("normal",ui._style(Color(.2,.065,.055,.2),ui.RED,2))
    ui._icon(button,ART.item(item_id),Vector2(15,8),Vector2(64,58))
    if wish_ready:
        var wish_badge: Label = ui._label(button,"★",Vector2(4,2),Vector2(20,20),TYPE.CAPTION,ui.GOLD)
        wish_badge.name="WishDeliverableBadge"
        wish_badge.mouse_filter=Control.MOUSE_FILTER_IGNORE
    var count: int=ui.level.currency_count if item_id=="currency" else int(ui.level.inventory_counts.get(item_id,0))
    var name_label: Label = ui._label(button,ui.level._item_display_name(item_id),Vector2(4,70),Vector2(87,22),12)
    name_label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
    ui._label(button,str(count),Vector2(59,48),Vector2(30,23),TYPE.CAPTION,ui.GOLD)


static func reset_item_detail_layout(ui: Node) -> void:
    var details: Button=ui.bag.get_node("BagItemDetails")
    details.hide()
    details.set_meta("item_id","")
    details.set_meta("expanded",false)
    ui.bag_pin.position.x=738
    ui.bag_pin.size.x=330


static func finish_inventory_refresh(ui: Node) -> void:
    var selected = ui.inventory_build_selection
    for tab in ui.bag_tabs:
        tab.add_theme_stylebox_override("normal",ui._tab_style(String(tab.get_meta("bag_category",tab.text))==ui.bag_category))
    ui.bag_pin.disabled=selected.is_empty()
    if selected.is_empty():
        reset_item_detail_layout(ui)
        ui.bag_icon.texture=null
        ui.bag_name.text="这一分类暂无物品"
        ui.bag_category_label.text=ui.bag_category
        ui.bag_description.text=""
        ui.bag_pin.text="钉在旅记"
        BAG_CHROME.sync_bag(ui,"","",false)
    else:
        show_inventory_detail(ui, selected)
    refresh_journal_badges(ui)


static func show_inventory_detail(ui: Node, selected: String) -> void:
    ui.bag_icon.texture=ART.item(selected)
    ui.bag_name.text=ui.level._item_display_name(selected)
    var item: Dictionary=ui.level._item_data(selected)
    var category:=String(item.get("category","Currency"))
    ui.bag_category_label.text=category_name(ui, category)+"  ·  "+str(ui.level.currency_count if selected=="currency" else ui.level.inventory_counts.get(selected,0))
    var summary: String=short_item_use(ui,selected)
    var full: String=ui.level._item_display_description(selected)
    var details: Button=ui.bag.get_node("BagItemDetails")
    if String(details.get_meta("item_id",""))!=selected:
        details.set_meta("item_id",selected)
        details.set_meta("expanded",false)
        ui.bag_description.get_v_scroll_bar().value=0
    # Item data also uses Materials as a fallback for uncatalogued lore.
    if selected=="currency" or (category in ["Materials","Currency"] and not String(item.get("description","")).is_empty()):
        full=_material_details(summary,full)
    details.visible=not summary.is_empty() and not full.is_empty() and summary!=full
    var expanded: bool=details.visible and bool(details.get_meta("expanded",false))
    details.text="收起" if expanded else "详情"
    ui.bag_description.text=full if expanded or summary.is_empty() else summary
    ui.bag_pin.position.x=868 if details.visible else 738
    ui.bag_pin.size.x=200 if details.visible else 330
    ui.bag_pin.text="取消旅记标记" if bool(ui.level.story_flags.get("ui_pin_"+selected,false)) else "钉在旅记"
    for i in ui.bag_tabs.size():
        ui.bag_tabs[i].add_theme_stylebox_override("normal",ui._tab_style(String(ui.bag_tabs[i].get_meta("bag_category",ui.bag_tabs[i].text))==ui.bag_category))
    BAG_CHROME.sync_bag(ui,selected,category,expanded)


static func _material_details(summary: String, full: String) -> String:
    if summary.is_empty() or full.is_empty():
        return full
    # The catalogue may append the same functional line after the lore.
    var lines:=PackedStringArray([summary])
    for line: String in full.split("\n"):
        if line.trim_prefix("【功能】").strip_edges()!=summary:
            lines.append(line)
    return "\n".join(lines)


static func short_item_use(ui: Node, item_id: String) -> String:
    # Chapter inventory rows may supply a contextual first line. Shared
    # display data handles campaign-wide items, including pseudo-items.
    var item: Dictionary=ui.level._item_data(item_id)
    var purpose:=String(item.get("short_use","")).strip_edges()
    if purpose.is_empty():
        var items: Dictionary=ART.manifest(ITEM_USE_PATH).get("items",{})
        purpose=String(items.get(item_id,{}).get("short_use","")).strip_edges()
    if purpose.is_empty():
        var catalog: Variant=ui.level.get("item_lore")
        if catalog is Dictionary:
            purpose=String(catalog.get(item_id,{}).get("function","")).strip_edges()
    if purpose.is_empty() and item_id in ABILITY_ROLES.IDS:
        var abilities: Dictionary=ABILITY_ROLES.catalog().get("abilities",{})
        purpose=String(abilities.get(item_id,{}).get("role","")).strip_edges()
    if purpose.begins_with("【功能】"):
        purpose=purpose.trim_prefix("【功能】").strip_edges()
    return CONTROLS.render(purpose)

static func category_name(ui: Node, category: String) -> String:
    return {"Tools":"织具","Abilities":"能力","Charms":"铭饰","Upgrades":"强化","Relics":"遗物","Quest":"要物","Materials":"材料","Combat":"印记","Currency":"碎钱"}.get(category,category)


static func pin_item(ui: Node) -> void:
    if ui.bag_category=="旅记":
        ui._open_journal_sources()
        return
    var id: String = ui._reconcile_inventory_selection()
    if id.is_empty():return
    var was_pinned:=bool(ui.level.story_flags.get("ui_pin_"+id,false))
    for key in ui.level.story_flags.keys():
        if String(key).begins_with("ui_pin_"):ui.level.story_flags[key]=false
    ui.level.story_flags["ui_pin_"+id]=not was_pinned
    if "_pinned_dirty" in ui:ui._pinned_dirty=true
    ui.refresh_inventory()


static func visible_inventory_ids(ui: Node) -> Array[String]:
    var ids: Array[String] = []
    for value in ui.level.backpack_entry_ids:
        var id := String(value)
        if id=="currency":
            if ui.bag_category=="全部":ids.append(id)
            continue
        if ui._matches(String(ui.level._item_data(id).get("category",""))):
            ids.append(id)
    return ids


static func reconcile_inventory_selection(ui: Node) -> String:
    var visible_ids: Array[String] = ui._visible_inventory_ids()
    if visible_ids.is_empty():
        ui.level.backpack_selection=-1
        return ""
    var index: int = ui.level._backpack_selection_clamped()
    var selected := String(ui.level.backpack_entry_ids[index]) if index >= 0 else ""
    if not visible_ids.has(selected):
        selected=visible_ids[0]
        ui.level.backpack_selection=ui.level.backpack_entry_ids.find(selected)
        ui.level._refresh_backpack_detail()
    return selected


static func move_inventory_selection(ui: Node, delta: int) -> void:
    if ui.bag_category=="旅记":
        if ui.bag_grid.get_child_count()>0:
            ui.journal_selection=wrapi(ui.journal_selection+delta,0,ui.bag_grid.get_child_count())
            ui.journal_memory[ui.journal_filter]=String(ui.bag_grid.get_child(ui.journal_selection).get_meta("journal_key",""))
        return
    var selected: String = ui._reconcile_inventory_selection()
    var visible_ids: Array[String] = ui._visible_inventory_ids()
    if visible_ids.is_empty():return
    var next_id = visible_ids[wrapi(visible_ids.find(selected)+delta,0,visible_ids.size())]
    ui.level.backpack_selection=ui.level.backpack_entry_ids.find(next_id)
