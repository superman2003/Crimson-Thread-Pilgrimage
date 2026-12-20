extends ConfirmationDialog
## Confirmation is bound to the owner's current public filter and slot.
const CHROME_PATH := "res://scripts/sanctum_transfer_chrome.gd"
const BASE_MIN_SIZE := Vector2i(620, 260)
var owner_ref: WeakRef
var quote: Dictionary={}
var scope := ""
var bookmark_banner: Control
var body_label: Label

static func _chrome() -> GDScript:
    return load(CHROME_PATH) as GDScript if ResourceLoader.exists(CHROME_PATH) else null

func _ready() -> void:
    title="批量标为已读"
    min_size=BASE_MIN_SIZE
    dialog_hide_on_ok=false
    get_label().autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    var chrome:=_chrome()
    if chrome!=null:
        var column:=VBoxContainer.new()
        column.add_theme_constant_override("separation",10)
        add_child(column)
        bookmark_banner=chrome.BatchReadBookmarkClaspBanner.new()
        column.add_child(bookmark_banner)
        body_label=Label.new()
        body_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
        body_label.custom_minimum_size=Vector2(550,96)
        body_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
        body_label.size_flags_vertical=Control.SIZE_EXPAND_FILL
        column.add_child(body_label)
        get_label().custom_minimum_size=Vector2.ZERO
        get_label().hide()
    else:
        get_label().custom_minimum_size=Vector2(550,120)
    get_ok_button().text="确认标为已读"
    get_cancel_button().text="保留阅读状态"
    confirmed.connect(apply)
    visibility_changed.connect(func():
        if not visible:_sync_banner(false))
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
    var budget := Vector2i(maxi(320, int(rect.size.x) - 24), maxi(200, int(rect.size.y) - 24))
    min_size = Vector2i(mini(BASE_MIN_SIZE.x, budget.x), mini(BASE_MIN_SIZE.y, budget.y))
    size = Vector2i(mini(maxi(size.x, min_size.x), budget.x), mini(maxi(size.y, min_size.y), budget.y))

func _set_body_text(text: String) -> void:
    dialog_text=text
    if is_instance_valid(body_label):
        body_label.text=text
        get_label().hide()

func _sync_banner(stale_warning: bool = false) -> void:
    if not is_instance_valid(bookmark_banner):return
    var is_valid := bool(quote.get("ok", false))
    bookmark_banner.sync_state(int(quote.get("count", 0)), is_valid, stale_warning)

func _owner() -> Variant:
    var owner: Variant=owner_ref.get_ref() if owner_ref!=null else null
    return owner if is_instance_valid(owner) and owner.is_inside_tree() and not owner.is_queued_for_deletion() and owner._journal_batch_available() else null

func open_for(owner: Control) -> Dictionary:
    owner_ref=weakref(owner)
    var host: Variant=_owner()
    if host==null:return {"ok":false,"reason":"请在当前旅记中操作。"}
    quote=host.journal_catalog.batch_quote(host._journal_batch_documents())
    if not quote.ok:return quote
    scope=String(host.journal_catalog.scope)
    get_ok_button().disabled=false
    _describe("")
    _clamp_to_viewport()
    popup_centered()
    get_cancel_button().grab_focus()
    return quote

func _describe(prefix: String) -> void:
    _set_body_text(prefix+"将当前筛选结果中的%d条未读记录标为已读。\n只修改本存档的阅读偏好，不推进任务、取得奖励或收藏其它记录。" % int(quote.get("count",0)))
    _sync_banner(not prefix.is_empty())

func apply() -> void:
    if not visible:return
    var host: Variant=_owner()
    if host==null:hide();return
    if String(host.journal_catalog.scope)!=scope:hide();return
    var documents: Array=host._journal_batch_documents()
    var result: Dictionary=host.journal_catalog.mark_read_batch(documents,String(quote.get("fingerprint","")))
    if result.get("ok",false):
        hide()
        host._journal_preference_result(result)
    else:
        quote=host.journal_catalog.batch_quote(documents)
        if quote.get("ok",false):_describe(String(result.get("reason",""))+"\n请重新核对后再确认。\n\n")
        else:
            _set_body_text(String(quote.get("reason","筛选结果已失效。")))
            _sync_banner(true)
        get_ok_button().disabled=not quote.get("ok",false)
        get_cancel_button().grab_focus()
