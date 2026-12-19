extends AcceptDialog
const HISTORY := preload("res://scripts/journey_history.gd")
const DETAIL := preload("res://scripts/journey_archive_detail.gd")
const VIEW := preload("res://scripts/archive_page_view.gd")
const CHROME_PATH := "res://scripts/sanctum_transfer_chrome.gd"
const BASE_MIN_SIZE := Vector2i(900, 620)
const PAGE_SIZE := 12
var generation := 0
var page_query: Callable
var detail_query: Callable
var offset := 0
var page: Dictionary={}
var rows: Array=[]
var entries: ItemList
var summary_text: RichTextLabel
var detail_text: RichTextLabel
var previous: Button
var next: Button
var refresh_button: Button
var page_label: Label
var loading := false
var compare_query: Callable
var compare_button: Button
var selected_index:=-1
var selection_generation:=0
var folio_banner: Control
var _header_label: Label
var _panes: HSplitContainer

static func _chrome() -> GDScript:
    return load(CHROME_PATH) as GDScript if ResourceLoader.exists(CHROME_PATH) else null

func _ready() -> void:
    title="当前存档槽 · 旧旅途"
    ok_button_text="返回设置"
    min_size=BASE_MIN_SIZE
    var root:=VBoxContainer.new()
    root.add_theme_constant_override("separation",10)
    add_child(root)
    var chrome:=_chrome()
    if chrome!=null:
        folio_banner=chrome.JourneyChronicleFolioBanner.new()
        root.add_child(folio_banner)
    var header:=Label.new()
    header.text="只读浏览；关闭后继续当前旅途。选中归档查看当时已知的记录。"
    header.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    # Without a width an autowrapped label reports one glyph per line as its
    # minimum and stretched this dialog to ~1400px, off a 720px screen.
    header.custom_minimum_size.x=840
    _header_label=header
    root.add_child(header)
    var navigation:=HBoxContainer.new()
    root.add_child(navigation)
    previous=_button(navigation,"上一页",func():request_page(maxi(0,offset-PAGE_SIZE)))
    page_label=Label.new()
    page_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    page_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    navigation.add_child(page_label)
    next=_button(navigation,"下一页",func():request_page(offset+PAGE_SIZE))
    refresh_button=_button(navigation,"刷新记录",func():request_page(offset))
    compare_button=_button(navigation,"核对当前已存进度",compare_selected)
    compare_button.disabled=true
    visibility_changed.connect(func():
        if not visible:
            selection_generation+=1
            loading=false
            compare_button.disabled=true
            _sync_banner(false))
    var panes:=HSplitContainer.new()
    panes.custom_minimum_size=Vector2(840,360 if is_instance_valid(folio_banner) else 410)
    panes.size_flags_vertical=Control.SIZE_EXPAND_FILL
    _panes=panes
    root.add_child(panes)
    var left:=VBoxContainer.new()
    left.custom_minimum_size.x=320
    panes.add_child(left)
    entries=ItemList.new()
    entries.custom_minimum_size=Vector2(310,184 if is_instance_valid(folio_banner) else 210)
    entries.size_flags_vertical=Control.SIZE_EXPAND_FILL
    entries.item_selected.connect(select_entry)
    left.add_child(entries)
    summary_text=reader(Vector2(310,156 if is_instance_valid(folio_banner) else 180))
    left.add_child(summary_text)
    detail_text=reader(Vector2(480,350 if is_instance_valid(folio_banner) else 400))
    panes.add_child(detail_text)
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
    var budget := Vector2i(maxi(360, int(rect.size.x) - 24), maxi(240, int(rect.size.y) - 52))
    min_size = Vector2i(mini(BASE_MIN_SIZE.x, budget.x), mini(BASE_MIN_SIZE.y, budget.y))
    var compact_y := budget.y < BASE_MIN_SIZE.y
    var max_w := float(maxi(320, budget.x - 40))
    if is_instance_valid(_header_label):_header_label.custom_minimum_size.x = minf(840.0, max_w)
    if is_instance_valid(_panes):
        _panes.custom_minimum_size = Vector2(minf(840.0, max_w), 240.0 if compact_y else (360.0 if is_instance_valid(folio_banner) else 410.0))
    if is_instance_valid(entries):
        entries.custom_minimum_size.y = 120.0 if compact_y else (184.0 if is_instance_valid(folio_banner) else 210.0)
    if is_instance_valid(summary_text):
        summary_text.custom_minimum_size.y = 104.0 if compact_y else (156.0 if is_instance_valid(folio_banner) else 180.0)
    if is_instance_valid(detail_text):
        detail_text.custom_minimum_size.y = 232.0 if compact_y else (350.0 if is_instance_valid(folio_banner) else 400.0)
    size = Vector2i(mini(maxi(size.x, min_size.x), budget.x), mini(maxi(size.y, min_size.y), budget.y))

func _sync_banner(comparing: bool = false) -> void:
    if not is_instance_valid(folio_banner):return
    var total := int(page.get("total", 0))
    var page_idx := offset / PAGE_SIZE + 1
    var page_cnt := maxi(1, int(ceil(float(total) / float(PAGE_SIZE))))
    var sel_valid := selected_index >= 0 and selected_index < rows.size() and bool(rows[selected_index].get("valid", false))
    var has_err := not String(page.get("error", "")).is_empty()
    var can_compare := is_instance_valid(compare_button) and not compare_button.disabled
    folio_banner.sync_state(page_idx, page_cnt, rows.size(), total, selected_index, sel_valid, loading, has_err, can_compare, comparing)

func reader(minimum: Vector2) -> RichTextLabel:
    var label:=RichTextLabel.new()
    label.custom_minimum_size=minimum
    label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    label.size_flags_vertical=Control.SIZE_EXPAND_FILL
    label.bbcode_enabled=false
    label.scroll_active=true
    label.focus_mode=Control.FOCUS_ALL
    label.add_theme_font_size_override("normal_font_size",17)
    return label

func _button(parent: Node, caption: String, action: Callable) -> Button:
    var button:=Button.new()
    button.text=caption
    button.custom_minimum_size=Vector2(100,36)
    button.pressed.connect(action)
    parent.add_child(button)
    return button

func open(query: Callable, inspect: Callable, compare: Callable=Callable()) -> void:
    generation+=1
    loading=false
    page_query=query
    detail_query=inspect
    compare_query=compare
    request_page(0)
    _clamp_to_viewport()
    popup_centered()
    get_ok_button().grab_focus()

func request_page(requested: int) -> void:
    if loading:return
    selection_generation+=1
    selected_index=-1
    compare_button.disabled=true
    loading=true
    _sync_banner(false)
    var request_generation:=generation
    requested=clampi(requested,0,HISTORY.MAX_OFFSET)
    requested=requested/PAGE_SIZE*PAGE_SIZE
    var result: Variant=page_query.call(clampi(requested,0,HISTORY.MAX_OFFSET),PAGE_SIZE) if page_query.is_valid() else {}
    if not is_instance_valid(self) or is_queued_for_deletion() or request_generation!=generation:return
    page=VIEW.page(result,requested,PAGE_SIZE,HISTORY.MAX_OFFSET)
    offset=int(page.get("offset",0))
    var values: Variant=page.get("entries",[])
    rows=values.duplicate(true) if values is Array else []
    entries.clear()
    detail_text.text="选择左侧归档查看已知记录。浏览不会恢复或覆盖存档。"
    for row in rows:
        var date:=Time.get_datetime_string_from_unix_time(int(row.get("modified",0))).replace("T"," ")+" UTC"
        var caption:=date+" · "+String(row.get("region_name","不可读取"))
        if not row.get("valid",false):caption=date+" · 记录不可读"
        entries.add_item(caption)
        entries.set_item_tooltip(entries.item_count-1,String(row.get("file","")))
    var total:=int(page.get("total",0))
    var shown:=rows.size()
    previous.disabled=offset<=0
    next.disabled=not bool(page.get("has_more",offset+shown<total)) or offset+PAGE_SIZE>HISTORY.MAX_OFFSET or shown==0
    page_label.text="第 %d 页 · 本页 %d / 共 %d 份" % [offset/PAGE_SIZE+1,shown,total]
    var lines: Array[String]=["只读浏览；关闭后继续当前旅途。",""]
    for row in rows:
        lines.append(String(row.get("file","")))
        if row.get("valid",false):
            lines.append("停留：%s · %d 区 / %d 房间 · 守门者 %d · 碎钱 %d" % [String(row.get("region_name","旧旅途区域")),int(row.get("regions",0)),int(row.get("rooms",0)),int(row.get("bosses",0)),int(row.get("currency",0))])
        else:lines.append("无法读取此记录："+String(row.get("error","记录不可读"))+"；文件仍保留。")
        lines.append("")
    if total==0:lines.append("还没有旧旅途。另起新旅途时，旧进度会另存保留。")
    if page.has("error"):lines.append(String(page.error))
    if offset+PAGE_SIZE>HISTORY.MAX_OFFSET and offset+shown<total:lines.append("已到浏览上限；更早记录仍保留在存档目录。")
    summary_text.text="\n".join(lines)
    summary_text.scroll_to_line(0)
    detail_text.scroll_to_line(0)
    loading=false
    _sync_banner(false)

func select_entry(index: int) -> void:
    if loading or index<0 or index>=rows.size():return
    selected_index=index
    selection_generation+=1
    var row: Dictionary=rows[index]
    compare_button.disabled=not row.get("valid",false) or not compare_query.is_valid()
    var request_generation:=generation
    if not row.get("valid",false):
        detail_text.text="无法读取此记录："+String(row.get("error","记录不可读"))+"；文件仍保留。"
        _sync_banner(false)
        return
    var result: Variant=detail_query.call(String(row.get("file","")),String(row.get("sha256",""))) if detail_query.is_valid() else {}
    if not is_instance_valid(self) or is_queued_for_deletion() or request_generation!=generation:return
    detail_text.text=DETAIL.text(VIEW.detail(result))
    detail_text.scroll_to_line(0)
    _sync_banner(false)

func compare_selected() -> void:
    if loading or not visible or selected_index<0 or selected_index>=rows.size():return
    var row: Dictionary=rows[selected_index]
    if not row.get("valid",false) or not compare_query.is_valid():return
    var request_generation:=generation
    var request_selection:=selection_generation
    loading=true
    compare_button.disabled=true
    _sync_banner(true)
    var result: Variant=compare_query.call(String(row.file),String(row.sha256))
    if not is_instance_valid(self) or is_queued_for_deletion() or not visible or request_generation!=generation or request_selection!=selection_generation:return
    loading=false
    compare_button.disabled=false
    detail_text.text=DETAIL.text(VIEW.detail(result))
    detail_text.scroll_to_line(0)
    _sync_banner(true)
