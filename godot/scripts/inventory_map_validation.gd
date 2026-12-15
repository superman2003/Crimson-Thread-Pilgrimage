extends SceneTree

const MAIN_SCENE := "res://scenes/Main.tscn"
const CHAPTER_DATA_PATHS := [
    "res://data/demo_ch01_moss_bell_court.json",
    "res://data/demo_ch02_rain_foundry_canal.json",
    "res://data/demo_ch03_saltwhite_archive.json",
    "res://data/demo_ch04_broken_string_greenhouse.json",
    "res://data/demo_ch05_obsidian_pilgrim_road.json",
    "res://data/demo_ch06_silent_crown_core.json",
]
const MAX_FIRST_SCREEN_CHARS := 40
var failures := 0


func _initialize() -> void:
    call_deferred("_run")


func _run() -> void:
    if root.size.x < 1280 or root.size.y < 720:
        root.size = Vector2i(1280, 720)
    var scene: Node = load(MAIN_SCENE).instantiate()
    root.add_child(scene)
    await preload("res://scripts/world_ready_validation_helper.gd").wait_for(scene)
    await process_frame
    await process_frame

    var state: Dictionary = scene.get_demo_state()
    _assert(bool(state.get("backpack_overlay_ready", false)), "backpack overlay exists")
    _assert(bool(state.get("map_overlay_ready", false)), "map overlay exists")
    _assert(int(scene.inventory_counts.get("thread_burst", 0)) == 1, "starting skill tool is in backpack")
    _assert(int(scene.inventory_counts.get("menders_right", 0)) == 1, "healing tool is in backpack")
    _assert(int(scene.inventory_counts.get("moss_lens", 0)) == 1, "map relic is in backpack")
    _assert(String(state.get("progression_mode", "")) == "combat_clear", "combat-clear progression is active")
    _assert(String(state.get("current_room_id", "")) == "entry_bell", "player starts in entry map room")

    scene._toggle_backpack()
    _assert(scene.backpack_panel.visible, "Tab/I backpack opens overlay")
    _assert(String(scene.backpack_text.text).contains("绯线爆裂"), "backpack lists skill tool")
    _assert(String(scene.backpack_text.text).contains("苔光镜"), "backpack lists map relic")
    await _bag_focus_flow(scene)
    await _bag_vertical_grid_flow(scene)
    _compact_bag_copy_and_full_catalog_gate(scene)

    scene._toggle_map()
    _assert(not scene.backpack_panel.visible, "map hides backpack overlay")
    _assert(scene.map_panel.visible, "M map opens overlay")
    _assert(scene.map_draw_root.get_child_count() > 0, "map draws room geometry")

    scene.player.global_position = _room_center(scene.config, "hub_gallery")
    await process_frame
    scene._toggle_map()
    scene._toggle_map()
    state = scene.get_demo_state()
    _assert(String(state.get("current_room_id", "")) == "hub_gallery", "map tracks current room after travel")
    _assert(int(state.get("visited_room_total", 0)) >= 2, "map records visited rooms")
    _assert(String(scene.map_text.text).contains(_room_name(scene.config, "hub_gallery")), "map text names current room")
    _assert(String(scene.map_text.text).contains("目标"), "map text shows route objective")

    var currency_before := int(scene.currency_count)
    scene._on_enemy_died("T", false, "moss_larva")
    _assert(scene.currency_count > currency_before, "normal melee enemy drops currency")
    _assert(int(scene.inventory_materials.get("moss_chitin", 0)) >= 1, "normal melee enemy drops material")
    scene._debug_clear_combat_route()
    state = scene.get_demo_state()
    _assert(bool(state.get("boss_unlocked", false)), "combat clear unlocks boss route")

    scene._on_enemy_died("B", true, "rust_crown_guardian")
    _assert(int(scene.inventory_materials.get("crown_splinter", 0)) >= 1, "boss drops unique material")

    scene._close_overlays()
    _assert(not scene.backpack_panel.visible and not scene.map_panel.visible, "Esc closes overlays")

    if failures > 0:
        push_error("INVENTORY_MAP_VALIDATION_FAIL failures=%d" % failures)
        quit(1)
        return
    print("INVENTORY_MAP_VALIDATION_PASS backpack=true map=true visited=%d currency=%d" % [scene.visited_rooms.size(), scene.currency_count])
    quit(0)


func _bag_focus_flow(scene: Node) -> void:
    await process_frame
    await process_frame
    var ui: Node = scene.ui_shell
    _assert(_focused_item() == "currency", "first inventory open focuses its displayed item")
    var first: Control = ui.bag_grid.get_child(0)
    var second: Control = ui.bag_grid.get_child(1)
    var second_id: String = second.get_meta("item_id")
    await _bag_arrow(KEY_RIGHT)
    _assert(root.gui_get_focus_owner() == second and ui.inventory_build_selection == second_id and ui.bag_name.text == scene._item_display_name(second_id), "Right updates the focused tile detail without rebuilding the grid")
    await _bag_arrow(KEY_LEFT)
    _assert(root.gui_get_focus_owner() == first and ui.inventory_build_selection == "currency" and ui.bag_name.text == scene._item_display_name("currency"), "Left restores the first tile and its detail on one key press")
    # UI-02: joypad D-pad left/right also updates the right-hand item preview immediately,
    # and KEY_DOWN from top category tabs is not hijacked by bag_grid stepping.
    await _bag_joy(JOY_BUTTON_DPAD_RIGHT)
    _assert(root.gui_get_focus_owner() == second and ui.inventory_build_selection == second_id and ui.bag_name.text == scene._item_display_name(second_id), "Joypad D-pad Right syncs bag tile preview immediately")
    await _bag_joy(JOY_BUTTON_DPAD_LEFT)
    _assert(root.gui_get_focus_owner() == first and ui.inventory_build_selection == "currency", "Joypad D-pad Left restores first tile preview")
    # Move down from a category whose native neighbor is not currency.
    var category_tab: Control = ui.bag_tabs[2]
    category_tab.grab_focus()
    await process_frame
    var sel_before_tab_down: String = ui.inventory_build_selection
    await _bag_arrow(KEY_DOWN)
    var landed_id := _focused_item()
    _assert(not landed_id.is_empty() and landed_id != sel_before_tab_down,
        "category Down keeps the native grid neighbor instead of stepping the old selection")
    _assert(ui.inventory_build_selection == landed_id and ui.bag_name.text == scene._item_display_name(landed_id),
        "category Down immediately previews the item that received focus")
    first.grab_focus()
    await process_frame
    await process_frame
    var row: Control = ui.bag_grid.get_child(1)
    var selected: String = row.get_meta("item_id")
    var click_at := root.get_final_transform() * (row.get_global_transform_with_canvas() * (row.size * 0.5))
    for held in [true, false]:
        var event := InputEventMouseButton.new()
        event.position = click_at
        event.global_position = click_at
        event.button_index = MOUSE_BUTTON_LEFT
        event.pressed = held
        Input.parse_input_event(event)
        await process_frame
        await process_frame
    _assert(ui.inventory_build_selection == selected and _focused_item() == selected, "activating a tile retains GUI focus on the item whose details are displayed")
    scene._move_backpack_selection(1)
    await process_frame
    _assert(ui.inventory_build_selection != selected and _focused_item() == ui.inventory_build_selection, "moving the item selection retains focus on its rebuilt tile")
    selected = ui.inventory_build_selection
    scene._close_overlays()
    await process_frame
    scene._toggle_backpack()
    await process_frame
    await process_frame
    _assert(_focused_item() == selected, "closing and reopening the bag remembers the item, not a released control")
    var next: Control = ui.bag_grid.get_child(ui.bag_grid.get_child_count() - 1)
    var next_id: String = next.get_meta("item_id")
    next.grab_focus()
    ui.refresh_inventory()
    await process_frame
    _assert(_focused_item() == next_id and ui.inventory_build_selection == selected, "passive refresh preserves a browsed item without selecting it")
    if _focused_item() == next_id:
        for held in [true, false]:
            var accept := InputEventJoypadButton.new()
            accept.button_index = JOY_BUTTON_A
            accept.pressed = held
            Input.parse_input_event(accept)
            await process_frame
            await process_frame
        _assert(_focused_item() == next_id and ui.inventory_build_selection == next_id, "joypad confirm updates details once and keeps its focus")
    await _bag_tab()
    _assert(scene.active_overlay.is_empty(), "real Tab closes the bag from its last item")
    await _bag_tab()
    _assert(scene.active_overlay == "backpack" and _focused_item() == next_id, "real Tab reopening restores last tile, not the next GUI control")

    var bindings := InputMap.action_get_events("inventory")
    var last_tile: Control = root.gui_get_focus_owner()
    var rebound_settings: Button = ui.bag.get_node("BagSettingsButton")
    last_tile.focus_neighbor_bottom = last_tile.get_path_to(rebound_settings)
    var leaked: Array[int] = []
    last_tile.gui_input.connect(func(event: InputEvent):
        if event is InputEventJoypadButton and event.pressed:
            leaked.append(event.button_index))
    _replace_inventory_joy_binding(JOY_BUTTON_DPAD_DOWN)
    _assert(InputMap.action_has_event("ui_down", _joy_event(JOY_BUTTON_DPAD_DOWN, true)), "D-pad down also maps to GUI navigation")
    await _bag_joy(JOY_BUTTON_DPAD_DOWN)
    _assert(scene.active_overlay.is_empty(), "rebound D-pad Down closes the bag from the last tile")
    await _bag_joy(JOY_BUTTON_DPAD_DOWN)
    _assert(scene.active_overlay == "backpack" and _focused_item() == next_id, "D-pad reopening restores the tile, not its downward GUI neighbor")
    rebound_settings.grab_focus()
    rebound_settings.gui_input.connect(func(event: InputEvent):
        if event is InputEventJoypadButton and event.pressed:
            leaked.append(event.button_index))
    var former_mode := rebound_settings.action_mode
    rebound_settings.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
    _replace_inventory_joy_binding(JOY_BUTTON_A)
    _assert(InputMap.action_has_event("ui_accept", _joy_event(JOY_BUTTON_A, true)), "A also maps to GUI confirmation")
    await _bag_joy(JOY_BUTTON_A)
    _assert(scene.active_overlay.is_empty() and not ui.settings.visible, "rebound A closes the bag rather than activating Settings")
    _assert(leaked.is_empty(), "inventory joypad presses never reach the focused GUI controls")
    rebound_settings.action_mode = former_mode
    InputMap.action_erase_events("inventory")
    for binding in bindings:
        InputMap.action_add_event("inventory", binding)
    if scene.active_overlay != "backpack":
        scene._toggle_backpack()
        await process_frame
    for item in ui.bag_grid.get_children():
        if item.get_meta("item_id", "") == next_id:
            item.grab_focus()
            break

    var inspected: Control = root.gui_get_focus_owner()
    _assert(is_instance_valid(inspected) and inspected.has_meta("item_id"), "modal refresh starts with a focused real item")
    if is_instance_valid(inspected) and inspected.has_meta("item_id"):
        var memory: Variant = ui.overlay_focus_memory.get("backpack")
        var modal := Window.new()
        modal.name = "InventoryRefreshTestModal"
        modal.size = Vector2i(160, 100)
        ui.bag.add_child(modal)
        ui.register_text_entry_window(modal)
        modal.popup_centered()
        _assert(ui.has_modal_window(), "a visible bag modal guards the refresh")
        ui.refresh_inventory()
        _assert(ui.overlay_focus_memory.get("backpack") == memory, "refresh under a modal does not replace the saved focus with Return")
        modal.hide()
        modal.queue_free()

    var settings: Button = ui.bag.get_node("BagSettingsButton")
    settings.grab_focus()
    await process_frame
    scene._close_overlays()
    await process_frame
    scene._toggle_backpack()
    await process_frame
    await process_frame
    _assert(root.gui_get_focus_owner() == settings, "reopening still restores a deliberately focused bag command")
    # UI-04: deliverable wish item gets gold highlight & ★ badge.
    var had_fragment: bool = scene.inventory_counts.has("map_fragment")
    var prev_fragment_count := int(scene.inventory_counts.get("map_fragment", 0))
    var prev_returned: Variant = scene.story_flags.get("item_map_fragment_returned", null)
    scene.inventory_counts["map_fragment"] = 1
    scene.story_flags["item_map_fragment_returned"] = false
    scene._refresh_backpack_overlay()
    await process_frame
    await process_frame
    var found_wish_badge := false
    for tile in ui.bag_grid.get_children():
        if String(tile.get_meta("item_id", "")) == "map_fragment":
            found_wish_badge = bool(tile.get_meta("wish_deliverable", false)) and tile.get_node_or_null("WishDeliverableBadge") != null
            break
    _assert(found_wish_badge, "deliverable wish item shows highlight and star badge in backpack")
    if had_fragment:
        scene.inventory_counts["map_fragment"] = prev_fragment_count
    else:
        scene.inventory_counts.erase("map_fragment")
    if prev_returned == null:
        scene.story_flags.erase("item_map_fragment_returned")
    else:
        scene.story_flags["item_map_fragment_returned"] = prev_returned
    scene._refresh_backpack_overlay()
    await process_frame
    await process_frame




func _bag_vertical_grid_flow(scene: Node) -> void:
    var ui: Node = scene.ui_shell
    var counts: Dictionary = scene.inventory_counts.duplicate(true)
    for id: String in ["moss_chitin", "crown_splinter", "thread_dash", "quiet_sole", "energy_spindle", "map_fragment", "heart_knot"]:
        scene.inventory_counts[id] = 1
    scene._refresh_backpack_overlay()
    await process_frame
    await process_frame
    var columns: int = ui.bag_grid.columns
    _assert(ui.bag_grid.get_child_count() > columns, "vertical focus fixture has a second row")
    if ui.bag_grid.get_child_count() > columns:
        var first_id: String = ui.bag_grid.get_child(0).get_meta("item_id")
        scene.backpack_selection = scene.backpack_entry_ids.find(first_id)
        scene._refresh_backpack_overlay()
        await process_frame
        await process_frame
        var first: Control = ui.bag_grid.get_child(0)
        var below: Control = ui.bag_grid.get_child(columns)
        var below_id: String = below.get_meta("item_id")
        first.grab_focus()
        await process_frame
        await _bag_arrow(KEY_DOWN)
        _assert(root.gui_get_focus_owner() == below and ui.inventory_build_selection == below_id and ui.bag_name.text == scene._item_display_name(below_id),
            "Down moves one row in the same column and previews the focused item")
        await _bag_arrow(KEY_UP)
        _assert(root.gui_get_focus_owner() == first and ui.inventory_build_selection == first_id and ui.bag_name.text == scene._item_display_name(first_id),
            "Up moves back to the same column in the previous row")
        await _bag_arrow(KEY_DOWN, KEY_KP_ENTER)
        _assert(root.gui_get_focus_owner() == below and ui.inventory_build_selection == below_id
            and ui.bag_name.text == scene._item_display_name(below_id), "logical Down previews its row even with a mismatched physical code")
        await _bag_arrow(KEY_UP, 0)
        _assert(root.gui_get_focus_owner() == first and ui.inventory_build_selection == first_id, "logical-only Up restores the first row")
        var second_id: String = ui.bag_grid.get_child(1).get_meta("item_id")
        await _bag_arrow(KEY_S)
        _assert(_focused_item() == second_id and ui.inventory_build_selection == second_id,
            "S still browses the next item sequentially")
        await _bag_key(KEY_DOWN, true)
        await _bag_tab()
        _assert(not ui.bag.visible, "Tab closes the bag while Down is held")
        await _bag_key(KEY_DOWN, false)
        await _bag_tab()
        var current_index: int = scene.backpack_entry_ids.find(ui.inventory_build_selection)
        var expected: String = scene.backpack_entry_ids[wrapi(current_index + 1, 0, scene.backpack_entry_ids.size())]
        await _bag_arrow(KEY_S)
        _assert(current_index >= 0 and ui.inventory_build_selection == expected and _focused_item() == expected,
            "S still works after releasing Down while the bag is closed")
        await _bag_arrow(KEY_W)
        _assert(_focused_item() == scene.backpack_entry_ids[current_index], "W reverses the sequential move after reopening")
    scene.inventory_counts.clear()
    scene.inventory_counts.merge(counts)
    scene._refresh_backpack_overlay()
    await process_frame


func _verify_expandable_card(scene: Node, ui: Node, bag: Variant, details: Button, english: Dictionary,
        item_id: String, expected_short: String = "") -> void:
    bag.show_inventory_detail(ui, item_id)
    var resolved_short: String = bag.short_item_use(ui, item_id)
    var full: String = scene._item_display_description(item_id)
    var shown: String = ui.bag_description.text
    if not expected_short.is_empty():
        _assert(details.visible and shown == expected_short, item_id + " opens with the expected short item use")
    else:
        _assert(not resolved_short.is_empty() and details.visible and shown == resolved_short,
            item_id + " opens with its short summary")
    _assert(not shown.begins_with("【功能】"), item_id + " short summary uses unified prefix-free style")
    _assert(not shown.contains("\n") and shown.length() <= MAX_FIRST_SCREEN_CHARS,
        "%s short summary stays single-line within %d chars (len=%d)" % [item_id, MAX_FIRST_SCREEN_CHARS, shown.length()])
    _assert(not full.is_empty() and full != shown, item_id + " keeps distinct full text")
    _assert(not String(english.get(shown, "")).strip_edges().is_empty(), item_id + " short summary has an English translation")
    details.pressed.emit()
    _assert(ui.bag_description.text == _expected_details(scene, item_id, shown, full) and bool(details.get_meta("expanded")),
        item_id + " Details keeps authored text and material use without duplicating the function")
    details.pressed.emit()
    _assert(ui.bag_description.text == shown and not bool(details.get_meta("expanded")), item_id + " Collapse returns to the short text")


func _expected_details(scene: Node, item_id: String, summary: String, full: String) -> String:
    var entry: Dictionary = scene._item_data(item_id)
    if item_id != "currency" and (entry.get("category", "") not in ["Materials", "Currency"] or entry.get("description", "") == ""):
        return full
    var suffix := "\n【功能】" + summary
    return summary + "\n" + full.trim_suffix(suffix)


func _compact_bag_copy_and_full_catalog_gate(scene: Node) -> void:
    var bag = preload("res://scripts/interface_bag.gd")
    var lang = preload("res://scripts/ui_language.gd")
    var english: Dictionary = lang.catalogue().get("messages", {})
    var ui: Node = scene.ui_shell
    var details: Button = ui.bag.get_node("BagItemDetails")
    var catalog: Dictionary = scene.config["inventory"]["catalog"]
    var lore_items: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/item_lore.json")).get("items", {})
    var summary_items: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/item_use_summaries.json")).get("items", {})
    _assert(not lore_items.is_empty(), "item_lore catalogue loads all long-form items")

    var chapters_by_path: Dictionary = {}
    var saved_entries := {}
    for chapter_path: String in CHAPTER_DATA_PATHS:
        var chapter: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(chapter_path))
        var ch_catalog: Dictionary = chapter.get("inventory", {}).get("catalog", {})
        chapters_by_path[chapter_path] = ch_catalog
        for key: String in ch_catalog:
            if not saved_entries.has(key):
                saved_entries[key] = catalog.get(key)
            catalog[key] = ch_catalog[key]

    var expected := {
        "shell_shards": "安坐钟龛时自动补给战具。",
        "testimony_01": "井喉壁后封存的第一份证词。",
        "testimony_02": "沉没档案舱里的第二份证词。",
        "testimony_03": "封存书堆木匣里的第三份证词。",
        "testimony_04": "大树之心根系里的第四份证词。",
        "testimony_05": "巡礼军墓白纱里的第五份证词。",
        "testimony_06": "跪行小门后的第六份证词。",
        "evidence_crown_echo": "找织线学徒改制「铜铃投罐」，证据不消耗。",
        "evidence_counterweight_echo": "找雨铸匠改制「绊线钉」，证据不消耗。",
        "evidence_canal_track": "找雨铸匠制作「逆潮线轴」或找织线学徒制作「战斗承力扣」，证据不消耗。",
        "evidence_salt_ledger": "找蜂蜡商人改制「盐雾瓶」，证据不消耗。",
        "evidence_beeswax_echo": "找蜂蜡商人制作「蜂蜡缝托」与「线技绕轴」，证据不消耗。",
        "evidence_root_track": "找雨铸匠改制「回响诱铃」，证据不消耗。",
        "evidence_lantern_graves_echo": "找雨铸匠制作「行旅承力扣」，证据不消耗。",
        "evidence_ash_track": "找织线学徒制作「灰旗收针环」，证据不消耗。",
        "evidence_bell_tongue_echo": "找雨铸匠制作「冠舌调线坠」，证据不消耗。",
        "silent_mark_moss": "苔钟庭的第一枚失声印记。",
        "silent_mark_rainforge": "铸雨渠的第二枚失声印记。",
        "silent_mark_saltwhite": "盐白书库的第三枚失声印记，击败灰冠螳将取得。",
        "silent_mark_greenhouse": "断弦温室的第四枚失声印记，击败铜根主教取得。",
        "silent_mark_obsidian": "黑曜巡礼道的第五枚失声印记，击败镜池新娘取得。",
        "silent_mark_crown": "无声王冠的第六枚失声印记，击败百钥守门人取得。",
        "moss_chitin": "用于补给与改制「铜铃投罐」、校习线技分支及材料互换。",
        "wet_chitin": "用于补给与改制「绊线钉」、制作饰件、校习线技分支及材料互换。",
        "salt_crystal_shard": "用于补给与改制「盐雾瓶」、校习线技分支及材料互换。",
        "pollen_wax": "用于补给与改制「回响诱铃」、制作「蜂蜡缝托」与「线技绕轴」及材料互换。",
        "obsidian_splinter": "用于制作「行旅承力扣」「灰旗收针环」「巡礼缀带」及材料互换。",
        "crown_echo_shard": "用于制作「冠舌调线坠」「守路结扣」及材料互换。",
        "crown_splinter": "击败苔钟守母取得的王冠残片，留有被凿断的刻字线索。",
        "pollen_filter": "蜜岚所制的断弦温室蜂蜡滤网，滤芯粘着碎掉的求声帖残纸。",
        "burned_banner_ash": "黑曜巡礼道焚毁复活旗留下的余灰信物，记着拒令者的名册。",
        "final_charm_crimson_loop": "相传由缮首尾相接织成的绯线护符，见证无声王冠之行的纪念信物。",
        "contract_original_fragment": "盐白书库契约原件残片，可向逃亡书记与盐页管理员叶核对旧案。",
        "salt_page_1_3": "盐白书库留下的三张结晶档案页，封存着禁写之字的笔迹线索。",
        "living_cover_vein": "断弦温室留下的书封根脉信物，记录着一个名字的后半段线索。",
        "greenhouse_song_page": "断弦温室留下的无词指法歌页，记录着断弦歌者的残谱线索。",
        "worker_badge": "可出示给失聪铁匠柳核认工名并获赠「防潮线结」，不消耗。",
        "silent_order": "巡礼军墓旧军令，可出示给逃旗手与灯影修女核实，不消耗。",
        "seventh_name_parts": "五件信物拼出的第七签署者真名偏旁，记录无声王冠旧约线索。",
        "redline_gate_token": "走完无声王冠巡礼留存的红线门凭记，象征已行遍全路的见证。",
        "quiet_sole": "地面移动速度提高5%；不增加跳高。",
        "heart_knot": "每个完整心结永久增加1格生命上限；拾取时不回复生命。",
        "energy_spindle": "每只完整纺锤永久增加20点绯线上限；拾取时不补充绯线。",
        "map_fragment": "预先揭示一个区域的房间轮廓。",
        "moss_lens": "自动记录已探索的房间，写入路线图。",
        "smith_oath_plate": "可作为进入盐白书库的凭证。",
    }
    for item_id: String in expected:
        _verify_expandable_card(scene, ui, bag, details, english, item_id, expected[item_id])
    var translator := preload("res://scripts/game_translation.gd").new()
    translator.configure(english)
    for material in ["crown_echo_shard", "currency", "smith_oath_plate", "shell_shards"]:
        bag.show_inventory_detail(ui, material)
        var use_line: String = ui.bag_description.text
        details.pressed.emit()
        var translated := translator.resolve(ui.bag_description.text)
        _assert(translated.begins_with(translator.resolve(use_line) + "\n") and not translator.contains_han(translated),
            material + " English details start with use and retain translated description")
        details.pressed.emit()
    for uses in [["", "source"], ["use", ""], ["use", "use"], ["use", "【功能】use"]]:
        catalog["bag_material_check"] = {"category":"Materials", "short_use":uses[0], "description":uses[1]}
        bag.show_inventory_detail(ui, "bag_material_check")
        var only: String = uses[1] if uses[0] == "" else uses[0]
        _assert(not details.visible and ui.bag_description.text == only, "material with only one distinct line has no empty or redundant expansion")
    catalog.erase("bag_material_check")
    var canal_en := String(english.get(expected["evidence_canal_track"], "")).strip_edges()
    _assert(canal_en.begins_with("The Rain Foundry Smith "),
        "evidence_canal_track English translation starts with an explicit grammatical subject")

    # Switching cards resets expanded state instead of leaking full lore across selections.
    bag.show_inventory_detail(ui, "testimony_01")
    details.pressed.emit()
    _assert(bool(details.get_meta("expanded")), "testimony_01 expands before switching cards")
    bag.show_inventory_detail(ui, "moss_chitin")
    _assert(ui.bag_description.text == expected["moss_chitin"] and not bool(details.get_meta("expanded")),
        "changing item cards resets expanded state cleanly")

    # Every multi-line item_lore entry stays collapsed on a prefix-free short summary with EN copy.
    for lore_id: String in lore_items:
        var lore_entry: Dictionary = lore_items[lore_id]
        if (lore_entry.get("lore", []) as Array).is_empty():
            continue
        var summary_source: String = String(summary_items.get(lore_id, {}).get("short_use", "")).strip_edges()
        var function_source: String = String(lore_entry.get("function", "")).strip_edges()
        _assert(not summary_source.is_empty() or not function_source.is_empty(),
            lore_id + " lore item has short_use or item_lore.function")
        _verify_expandable_card(scene, ui, bag, details, english, lore_id)

    # Full-catalog gate: every real item across all six demo_ch0*.json chapters must obey
    # the first-screen length budget, unified prefix style, and non-empty EN translation rule.
    var catalog_pairs_checked := 0
    for chapter_path: String in CHAPTER_DATA_PATHS:
        var chapter_slug: String = chapter_path.get_file().get_basename()
        var ch_catalog: Dictionary = chapters_by_path[chapter_path]
        for item_id: String in ch_catalog:
            catalog_pairs_checked += 1
            catalog[item_id] = ch_catalog[item_id]
            bag.show_inventory_detail(ui, item_id)
            var first_screen: String = ui.bag_description.text.strip_edges()
            var full: String = scene._item_display_description(item_id).strip_edges()
            var label := "%s/%s" % [chapter_slug, item_id]
            _assert(not first_screen.is_empty(), label + " first-screen bag copy is non-empty")
            _assert(not first_screen.contains("\n") and first_screen.length() <= MAX_FIRST_SCREEN_CHARS,
                "%s first-screen bag copy stays single-line within %d chars (len=%d)" % [label, MAX_FIRST_SCREEN_CHARS, first_screen.length()])
            _assert(not first_screen.begins_with("【功能】"), label + " first-screen bag copy omits legacy prefix")
            _assert(not String(english.get(first_screen, "")).strip_edges().is_empty(),
                label + " first-screen bag copy has non-empty English translation")
            if not full.is_empty() and full != first_screen:
                _assert(details.visible, label + " exposes Details toggle when full copy differs")
                details.pressed.emit()
                _assert(ui.bag_description.text.strip_edges() == _expected_details(scene, item_id, first_screen, full) and bool(details.get_meta("expanded")),
                    label + " Details expands to full copy")
                details.pressed.emit()
                _assert(ui.bag_description.text.strip_edges() == first_screen and not bool(details.get_meta("expanded")),
                    label + " Details collapses back to first-screen copy")
    _assert(catalog_pairs_checked >= 60, "full-catalog gate inspected all six chapter catalogs (%d entries)" % catalog_pairs_checked)

    for key: String in saved_entries:
        if saved_entries[key] == null:
            catalog.erase(key)
        else:
            catalog[key] = saved_entries[key]
    ui.refresh_inventory()


func _focused_item() -> String:
    var focused := root.gui_get_focus_owner()
    return String(focused.get_meta("item_id", "")) if is_instance_valid(focused) else ""


func _room_center(config: Dictionary, room_id: String) -> Vector2:
    for room in config.get("map_rooms", []):
        if not (room is Dictionary):
            continue
        var room_data: Dictionary = room
        if String(room_data.get("id", "")) != room_id:
            continue
        var rect_value: Array = room_data.get("layout_rect", [])
        if rect_value.size() >= 4:
            return Vector2(float(rect_value[0]) + float(rect_value[2]) * 0.5, float(rect_value[1]) + float(rect_value[3]) * 0.5)
    return Vector2.ZERO


func _room_name(config: Dictionary, room_id: String) -> String:
    for room in config.get("map_rooms", []):
        if not (room is Dictionary):
            continue
        var room_data: Dictionary = room
        if String(room_data.get("id", "")) == room_id:
            return String(room_data.get("name", room_id))
    return room_id


func _assert(condition: bool, label: String) -> void:
    if condition:
        print("PASS: " + label)
        return
    push_error("FAIL: " + label)
    failures += 1


func _bag_tab() -> void:
    await _bag_arrow(KEY_TAB)


func _bag_arrow(key: Key, physical: int = -1) -> void:
    for held in [true, false]:
        await _bag_key(key, held, physical)


func _bag_key(key: Key, held: bool, physical: int = -1) -> void:
    var event := InputEventKey.new()
    event.keycode = key
    event.physical_keycode = key if physical < 0 else physical
    event.pressed = held
    Input.parse_input_event(event)
    await process_frame
    await process_frame

func _replace_inventory_joy_binding(button: JoyButton) -> void:
    for event in InputMap.action_get_events("inventory"):
        if event is InputEventJoypadButton:
            InputMap.action_erase_event("inventory", event)
    InputMap.action_add_event("inventory", _joy_event(button, false))


func _joy_event(button: JoyButton, held: bool) -> InputEventJoypadButton:
    var event := InputEventJoypadButton.new()
    event.button_index = button
    event.pressed = held
    return event


func _bag_joy(button: JoyButton) -> void:
    for held in [true, false]:
        Input.parse_input_event(_joy_event(button, held))
        await process_frame
        await process_frame
