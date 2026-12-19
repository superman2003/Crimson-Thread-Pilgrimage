extends Node
const TYPE := preload("res://scripts/ui_type_scale.gd")
const SENSORY_CHROME_PATH := "res://scripts/sanctum_sensory_chrome.gd"
## One settings-owned dialog. Closing it discards confirmation, never changes route.
var ui: Control
var model:=preload("res://scripts/audio_output_preferences.gd").new()
var window: AcceptDialog
var options: OptionButton
var status: Label
var route_banner: Control
var confirm: ConfirmationDialog
var pending: Dictionary={}
var elapsed:=0.0
var shown: Array[String]=[]

static func _sensory_chrome() -> GDScript:
    return load(SENSORY_CHROME_PATH) as GDScript if ResourceLoader.exists(SENSORY_CHROME_PATH) else null

static func install(shell: Control) -> void:
    if shell.has_node("AudioOutputDesk"):return
    var desk:=new();desk.name="AudioOutputDesk";shell.add_child(desk);desk.setup(shell)

func setup(shell: Control) -> void:
    ui=shell;model.initialize()
    # Row 332 already holds the comfort and danger-caption launchers; use the
    # free header space left of the journey workbench entry.
    var launcher: Button=ui._button(ui.settings,"声音输出设备",Vector2(420,60),Vector2(210,30),open)
    launcher.name="AudioOutputDeviceButton";launcher.add_theme_font_size_override("font_size",TYPE.CONTROL)
    ui.settings.visibility_changed.connect(func():
        if is_instance_valid(window) and not ui.settings.is_visible_in_tree():window.hide())

## T03: settings are rebuilt on every region arrival; this window's layout cost
## ~20 ms of that frame although it is rarely opened. Build it on first open.
func ensure_window() -> void:
    if is_instance_valid(window):return
    window=AcceptDialog.new();window.title="声音输出设备";window.min_size=Vector2i(660,360)
    ui.settings.add_child(window);ui.register_text_entry_window(window)
    var column:=VBoxContainer.new();column.add_theme_constant_override("separation",16);window.add_child(column)
    var explanation:=Label.new();explanation.custom_minimum_size=Vector2(610,90)
    explanation.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    explanation.text="选择此电脑的耳机、扬声器或系统默认输出。切换可能有短暂停顿；不会重开曲目、改音量或修改旅途存档。系统默认会跟随操作系统设置。设备偏好独立保存，不随设置方案或分享码转移。"
    column.add_child(explanation)
    var chrome:=_sensory_chrome()
    if chrome!=null:
        route_banner=chrome.AudioHornRouteBanner.new()
        route_banner.custom_minimum_size=Vector2(610,42)
        column.add_child(route_banner)
        column.add_theme_constant_override("separation",12)
        explanation.custom_minimum_size=Vector2(610,74)
    options=OptionButton.new();options.custom_minimum_size=Vector2(610,38)
    options.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;column.add_child(options)
    options.item_selected.connect(func(_index: int):_clear_failed_quote();_sync_route_banner())
    var actions:=HBoxContainer.new();column.add_child(actions)
    for entry in [["核对并切换",ask],["刷新设备",refresh],["重试保存",retry_save]]:
        var button:=Button.new();button.text=entry[0];button.custom_minimum_size=Vector2(190,36)
        button.pressed.connect(entry[1]);actions.add_child(button)
    status=Label.new();status.custom_minimum_size=Vector2(610,74 if route_banner!=null else 90)
    status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;column.add_child(status)
    preload("res://scripts/settings_dialog_layout.gd").install(window,column,Vector2i(660,460))
    confirm=ConfirmationDialog.new();confirm.title="核对声音输出";confirm.min_size=Vector2i(600,220)
    window.add_child(confirm);ui.register_text_entry_window(confirm)
    confirm.confirmed.connect(commit)
    confirm.visibility_changed.connect(_sync_route_banner)
    window.visibility_changed.connect(func():
        if not window.visible:pending={};confirm.hide()
        _sync_route_banner())

func open() -> void:
    if not ui.settings.is_visible_in_tree():return
    ensure_window()
    pending={};confirm.hide();refresh();window.popup_centered();options.grab_focus()

func _process(delta: float) -> void:
    elapsed+=delta
    if elapsed<1.0:return
    elapsed=0.0
    # Hot-unplug fallback remains active while gameplay continues.
    var view:=model.refresh()
    if is_instance_valid(window) and window.visible:
        if shown!=view.devices:refresh()
        else:_status(view)

func refresh() -> void:
    if not is_instance_valid(window):return
    var previous: String=String(options.get_item_metadata(options.selected)) if options.item_count>0 and options.selected>=0 else model.active()
    var view:=model.refresh();shown.assign(view.devices);options.clear()
    for name in shown:
        options.add_item("系统默认" if name==model.DEFAULT else name)
        options.set_item_metadata(options.item_count-1,name)
    var index:=shown.find(previous)
    if index<0:index=shown.find(String(view.active))
    _clear_failed_quote()
    options.select(maxi(index,0));_status(view)

func _clear_failed_quote() -> void:
    if not pending.is_empty() and not bool(pending.get("ok",true)):pending={}

func _status(view: Dictionary) -> void:
    status.text="当前输出：%s\n%s" % ["系统默认" if view.active==model.DEFAULT else view.active,view.notice]
    if not String(view.save_error).is_empty() and not status.text.contains(String(view.save_error)):
        status.text+="\n"+String(view.save_error)
    _sync_route_banner(view)

func _sync_route_banner(view: Dictionary={}) -> void:
    if not is_instance_valid(route_banner) or not route_banner.has_method("sync_state"):return
    var active_name: String=String(view.get("active",model.active()))
    var candidate_name: String=active_name
    var chosen_idx: int=0
    if is_instance_valid(options) and options.item_count>0 and options.selected>=0:
        candidate_name=String(options.get_item_metadata(options.selected))
        chosen_idx=options.selected
    var total_devices: int=shown.size() if not shown.is_empty() else (options.item_count if is_instance_valid(options) else 1)
    var is_confirming: bool=is_instance_valid(confirm) and confirm.visible and not pending.is_empty()
    var is_dirty_save: bool=bool(view.get("dirty",model.dirty))
    var err_text: String=String(view.get("save_error",model.store.error))
    var is_error: bool=not err_text.is_empty() or (not pending.is_empty() and not bool(pending.get("ok",true)))
    route_banner.sync_state(active_name,candidate_name,total_devices,chosen_idx,is_confirming,is_dirty_save,is_error)

func ask() -> void:
    if not is_instance_valid(window) or not window.visible or not ui.settings.is_visible_in_tree() or options.selected<0:return
    pending=model.quote(String(options.get_item_metadata(options.selected)))
    if not pending.get("ok",false):status.text=String(pending.get("reason","设备不可用"));_sync_route_banner();return
    confirm.dialog_text="当前：%s\n切换到：%s\n确认后立即切换；取消保持当前输出。" % [pending.before,pending.device]
    confirm.popup_centered();confirm.get_cancel_button().grab_focus()
    _sync_route_banner()

func commit() -> void:
    if not is_instance_valid(window) or not window.visible or not ui.settings.is_visible_in_tree() or pending.is_empty():return
    var request:=pending.duplicate(true);pending={}
    var result:=model.apply(String(request.device),String(request.fingerprint))
    refresh();status.text=String(result.reason)
    _sync_route_banner()

func retry_save() -> void:
    if not is_instance_valid(window) or not window.visible or not ui.settings.is_visible_in_tree():return
    var result:=model.save();status.text=String(result.reason)
    _sync_route_banner()
