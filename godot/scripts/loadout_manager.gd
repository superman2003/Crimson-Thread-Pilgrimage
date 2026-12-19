extends ConfirmationDialog
const NAMED_TEXT := preload("res://scripts/user_named_text.gd")
const SPACING := preload("res://scripts/ui_spacing_scale.gd")
const CHROME_PATH := "res://scripts/sanctum_transfer_chrome.gd"
const BASE_MIN_SIZE := Vector2i(660, 480)
## Naming never edits the active build. The parent supplies durable actions.
var source := ""
var copy_mode := false
var query: Callable
var apply_action: Callable
var quote: Dictionary = {}
var target_input: LineEdit
var mode_buttons: Array[Button] = []
var source_detail: Label
var destination_detail: Label
var pending:=false
var catalogue: Dictionary={}
var source_preview: Dictionary={}
var explanation: Label
var error_label: Label
var signet_banner: Control
var _source_scroll: ScrollContainer

static func _chrome() -> GDScript:
    return load(CHROME_PATH) as GDScript if ResourceLoader.exists(CHROME_PATH) else null

func _ready() -> void:
    title = "管理保存方案"
    dialog_hide_on_ok = false
    min_size=BASE_MIN_SIZE
    var parsed: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://data/build_catalog.json"))
    if parsed is Dictionary:catalogue=parsed
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", SPACING.BLOCK)
    add_child(column)
    var chrome:=_chrome()
    if chrome!=null:
        signet_banner=chrome.LoadoutSignetAnvilBanner.new()
        column.add_child(signet_banner)
    explanation = Label.new()
    explanation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    explanation.custom_minimum_size.x = 580
    column.add_child(explanation)
    var scroll:=ScrollContainer.new();scroll.custom_minimum_size=Vector2(600,122 if is_instance_valid(signet_banner) else 150);scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;_source_scroll=scroll;column.add_child(scroll)
    source_detail=Label.new();source_detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;source_detail.size_flags_horizontal=Control.SIZE_EXPAND_FILL;scroll.add_child(source_detail)
    var modes := HBoxContainer.new()
    column.add_child(modes)
    for duplicate in [false, true]:
        var button := Button.new()
        button.text = "重命名原方案" if not duplicate else "复制保存方案"
        button.toggle_mode = true
        button.custom_minimum_size.x = 280
        modes.add_child(button)
        mode_buttons.append(button)
        button.pressed.connect(func():choose_copy_mode(duplicate))
    target_input = LineEdit.new()
    target_input.placeholder_text = "新名称，最多24个字"
    target_input.max_length = 24
    target_input.custom_minimum_size.y = 38
    target_input.text_changed.connect(func(_text: String):_refresh_quote())
    column.add_child(target_input)
    target_input.text_submitted.connect(func(_text: String):_confirm_action())
    destination_detail=Label.new();destination_detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;destination_detail.custom_minimum_size.x=580;column.add_child(destination_detail)
    error_label = Label.new()
    error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    error_label.custom_minimum_size = Vector2(580, 46 if is_instance_valid(signet_banner) else 55)
    column.add_child(error_label)
    confirmed.connect(_confirm_action)
    visibility_changed.connect(func():
        if not visible:_sync_banner(false))
    get_cancel_button().text = "保留原方案"
    _sync_banner(false)

func _host_viewport() -> Viewport:
    var parent := get_parent()
    if parent != null:
        var vp := parent.get_viewport()
        if vp != null:return vp
    return get_tree().root if is_inside_tree() and get_tree() != null else null

func _clamp_to_viewport() -> void:
    var vp := _host_viewport()
    if vp == null:return
    var rect := vp.get_visible_rect()
    if rect.size.x <= 0.0 or rect.size.y <= 0.0:return
    var budget := Vector2i(maxi(340, int(rect.size.x) - 24), maxi(260, int(rect.size.y) - 24))
    min_size = Vector2i(mini(BASE_MIN_SIZE.x, budget.x), mini(BASE_MIN_SIZE.y, budget.y))
    var compact_y := budget.y < BASE_MIN_SIZE.y
    if is_instance_valid(_source_scroll):
        _source_scroll.custom_minimum_size.y = 92.0 if compact_y else (122.0 if is_instance_valid(signet_banner) else 150.0)
    size = Vector2i(mini(maxi(size.x, min_size.x), budget.x), mini(maxi(size.y, min_size.y), budget.y))

func _sync_banner(force_error: bool = false) -> void:
    if not is_instance_valid(signet_banner):return
    var ok_ready := is_instance_valid(get_ok_button()) and not get_ok_button().disabled
    var has_err := force_error or (not ok_ready and not pending)
    var trimmed_len := target_input.text.strip_edges().length() if is_instance_valid(target_input) else 0
    signet_banner.sync_state(copy_mode, ok_ready, has_err, pending, not source_preview.is_empty(), trimmed_len, target_input.max_length if is_instance_valid(target_input) else 24)

func open(name: String, quote_action: Callable, action: Callable) -> void:
    pending=false
    source = name
    query = quote_action
    apply_action=action
    source_preview.clear()
    if query.is_valid():
        for index in 10:
            var preview: Variant=query.call(source.left(16)+"·审阅"+str(index),false)
            if preview is Dictionary and preview.get("source_snapshot") is Dictionary:
                source_preview=preview.source_snapshot.duplicate(true);break
    target_input.text = source
    NAMED_TEXT.bind(explanation, "原方案「%s」。重命名保留原位置；复制保留两份，最多8份。当前装备、材料、生命和战具次数均不会变化。", [source])
    choose_copy_mode(false)
    _clamp_to_viewport()
    popup_centered()
    get_cancel_button().grab_focus()

func choose_copy_mode(value: bool) -> void:
    copy_mode = value
    for index in mode_buttons.size():mode_buttons[index].set_pressed_no_signal((index == 1) == copy_mode)
    get_ok_button().text = "确认复制" if copy_mode else "确认重命名"
    _refresh_quote()

func _refresh_quote() -> void:
    var result: Variant = query.call(target_input.text, copy_mode) if query.is_valid() else {}
    quote = result.duplicate(true) if result is Dictionary else {}
    get_ok_button().disabled = pending or not bool(quote.get("ok", false)) or not bool(quote.get("can_apply", false))
    if quote.get("source_snapshot") is Dictionary:source_preview=quote.source_snapshot.duplicate(true)
    source_detail.text=describe_source(source_preview)
    NAMED_TEXT.bind(destination_detail, "「%s」 → 「%s」 · %s",
        [source, String(quote.get("target",target_input.text.strip_edges())), "保留原方案并新增副本" if copy_mode else "保留原排序并更名"], [2])
    error_label.text = String(quote.get("reason", "操作不可用"))
    if not get_ok_button().disabled:error_label.text = "新名称可用。确认后仅%s保存方案。" % ("复制" if copy_mode else "重命名")
    _sync_banner(false)

func _confirm_action() -> void:
    if pending or not visible:return
    var previous := quote.duplicate(true)
    _refresh_quote()
    if get_ok_button().disabled:return
    if previous.get("source_snapshot", {}) != quote.get("source_snapshot", {}) or previous.get("target","")!=quote.get("target","") or previous.get("copy",false)!=quote.get("copy",false):
        error_label.text = "原方案在窗口打开后发生变化，请复核并再次确认。"
        _sync_banner(true)
        return
    if not apply_action.is_valid():return
    pending=true;get_ok_button().disabled=true;_sync_banner(false)
    var result: Variant = apply_action.call(String(quote.target), copy_mode)
    pending=false
    if result is Dictionary and bool(result.get("ok", false)):_sync_banner(false);hide()
    else:
        _refresh_quote()
        error_label.text = String(result.get("reason", "操作未完成")) if result is Dictionary else "操作未完成"
        _sync_banner(true)

func describe_source(snapshot: Dictionary) -> String:
    if snapshot.is_empty():return "原方案暂不可预览。"
    var crest:=String(snapshot.get("crest",""))
    var lines: Array[String]=["保存的契印："+String(catalogue.get("crests",{}).get(crest,{}).get("name",crest))]
    var families: Variant=snapshot.get("equipped_families",{})
    if families is Dictionary:
        for pair in [["tool","战具","tools"],["combat_accessory","战斗铭饰","passives"],["travel_accessory","行旅铭饰","passives"],["thread_skill","线术","skills"]]:
            var slots: Variant=families.get(pair[0],[])
            if not slots is Array:continue
            var names: Array[String]=[]
            for id in slots:
                var key:=String(id)
                names.append("空" if key.is_empty() else String(catalogue.get(pair[2],{}).get(key,{}).get("name",key)))
            lines.append(pair[1]+"："+" / ".join(names))
    lines.append("这是保存方案的槽位内容；管理名称不会应用装备或补充次数。")
    return "\n".join(lines)
