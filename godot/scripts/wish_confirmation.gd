extends ConfirmationDialog
const CHROME_PATH := "res://scripts/sanctum_transfer_chrome.gd"
const BASE_MIN_SIZE := Vector2i(650, 310)
var owner_ref: WeakRef
var area_ref: WeakRef
var quest: Dictionary = {}
var fingerprint := ""
var description: Label
var pact_banner: Control
var _deliverable := false

static func _chrome() -> GDScript:
    return load(CHROME_PATH) as GDScript if ResourceLoader.exists(CHROME_PATH) else null

func _ready() -> void:
    title="确认心愿交付"
    min_size=BASE_MIN_SIZE
    dialog_hide_on_ok=false
    var column:=VBoxContainer.new()
    column.add_theme_constant_override("separation",10)
    add_child(column)
    var chrome:=_chrome()
    if chrome!=null:
        pact_banner=chrome.WishVotivePactBanner.new()
        column.add_child(pact_banner)
    description=Label.new()
    description.custom_minimum_size=Vector2(590,168 if is_instance_valid(pact_banner) else 210)
    description.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    description.size_flags_vertical=Control.SIZE_EXPAND_FILL
    description.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    column.add_child(description)
    get_ok_button().text="确认交付并记录"
    get_cancel_button().text="暂不交付"
    confirmed.connect(_confirm_delivery)
    visibility_changed.connect(func():
        if not visible:_sync_banner(_deliverable,false,false))
    _sync_banner(false,false,false)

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
    var budget := Vector2i(maxi(320, int(rect.size.x) - 24), maxi(220, int(rect.size.y) - 24))
    min_size = Vector2i(mini(BASE_MIN_SIZE.x, budget.x), mini(BASE_MIN_SIZE.y, budget.y))
    size = Vector2i(mini(maxi(size.x, min_size.x), budget.x), mini(maxi(size.y, min_size.y), budget.y))

func _sync_banner(deliverable: bool, state_changed: bool = false, write_failed: bool = false) -> void:
    _deliverable = deliverable
    if not is_instance_valid(pact_banner):return
    var consumes := bool(quest.get("consume", true))
    pact_banner.sync_state(deliverable, consumes, state_changed, write_failed)

func setup(ui: Node) -> void:owner_ref=weakref(ui)

func open(area: Area2D, request: Dictionary, quote: Dictionary) -> void:
    area_ref=weakref(area);quest=request.duplicate(true)
    _show_quote(quote)
    _clamp_to_viewport()
    popup_centered();get_cancel_button().grab_focus()

func _show_quote(quote: Dictionary) -> void:
    fingerprint=String(quote.get("fingerprint",""))
    description.text=String(quote.get("summary",quote.get("reason","心愿已变化，请重新交谈。")))
    var ok_deliver := bool(quote.get("ok",false)) and bool(quote.get("delivered",false))
    get_ok_button().disabled=not ok_deliver
    _sync_banner(ok_deliver,false,false)

func _confirm_delivery() -> void:
    var ui=owner_ref.get_ref() if owner_ref!=null else null
    var area=area_ref.get_ref() if area_ref!=null else null
    if not is_instance_valid(ui) or not is_instance_valid(area):hide();return
    var fresh: Dictionary=ui.level.quote_wish_topic(quest,area)
    if not fresh.get("ok",false) or not fresh.get("delivered",false):_show_quote(fresh);return
    if String(fresh.fingerprint)!=fingerprint:
        _show_quote(fresh);description.text="状态已变化，请重新核对后再次确认。\n"+description.text
        _sync_banner(true,true,false)
        get_cancel_button().grab_focus();return
    if ui._commit_wish_topic(quest,area):hide()
    else:
        description.text="记录未写入，信物与回礼保持原状。请重试或取消。"
        _sync_banner(_deliverable,false,true)
