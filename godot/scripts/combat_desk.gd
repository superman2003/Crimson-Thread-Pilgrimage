extends Node
const CHROME_PATH:="res://scripts/archive_tactics_chrome.gd"
var ui: Control
var ledger:=preload("res://scripts/combat_ledger.gd").new()
var window: AcceptDialog
var tally_banner: Control
var list: ItemList
var query: LineEdit
var mode: OptionButton
var detail: RichTextLabel
var live: Label
var hud: Label
var visible_records: Array=[]
var selected:=0
var compare:=false
var player: Node
var energy_before:=0
var elapsed:=0.0
var analysis_scope: OptionButton
var analysis: RichTextLabel
var comparison: OptionButton
var analysis_window: AcceptDialog
var comparison_anchor: Dictionary={}
var comparison_baseline: Dictionary={}

static func install(shell: Control) -> void:
    var world: Variant=shell.level.get("world_mode")
    if not world is bool or not world:return
    var desk:=new();desk.name="CombatDesk";shell.add_child(desk);desk.setup(shell)

func setup(shell: Control) -> void:
    ui=shell;ledger.configure(String(ui.level.world_save_path))
    var button: Button=ui._button(ui.bag,"战斗观察与复盘",Vector2(910,99),Vector2(170,30),open)
    button.name="CombatDeskButton";button.add_theme_font_size_override("font_size",14)
    hud=ui._label(ui,"",Vector2(895,345),Vector2(355,42),13,ui.MUTED)
    hud.clip_text=true

static func _chrome() -> GDScript:
    return load(CHROME_PATH) as GDScript if ResourceLoader.exists(CHROME_PATH) else null

func _build() -> void:
    window=preload("res://scripts/journey_desk_window.gd").new();window.name="CombatDeskWindow"
    ui.bag.add_child(window);window.title="战斗观察与复盘";window.bind_overlay(ui,ui.bag)
    var chrome:=_chrome()
    if chrome!=null:
        tally_banner=chrome.CombatTallyPlaqueBanner.new()
        window.column.add_child(tally_banner)
    window.text(window.column,"手动开始一次观察，记录真实命中、承伤、格挡、疗伤与资源流动。倒下或界面退场结束，最多保留20次。",42)
    var filters: HBoxContainer=window.row(window.column)
    query=window.search(filters,"搜索已记录地区、日期或结束原因",func(_text: String):refresh())
    mode=OptionButton.new();filters.add_child(mode)
    for title_text in ["全部记录","倒下","主动结束","界面退场"]:mode.add_item(title_text)
    mode.item_selected.connect(func(_index: int):selected=0;refresh())
    var columns: HBoxContainer=window.row(window.column)
    var body_height:=224 if tally_banner!=null else 270
    list=ItemList.new();list.custom_minimum_size=Vector2(285,body_height);columns.add_child(list)
    detail=RichTextLabel.new();detail.custom_minimum_size=Vector2(605,body_height);columns.add_child(detail)
    list.item_selected.connect(func(index: int):selected=index;_selection())
    live=window.text(window.column,"",42)
    var actions: HBoxContainer=window.row(window.column)
    window.button(actions,"开始观察",start_observation)
    window.button(actions,"结束并保存",func():ledger.finish("主动结束");refresh())
    window.button(actions,"重试保存",func():ledger.retry();refresh())
    window.button(actions,"比较较早一条",func():comparison_baseline={};compare=not compare;_selection())
    window.button(actions,"导出所选复盘",export_selected)
    var review: HBoxContainer=window.row(window.column)
    window.button(review,"查看观察汇总",func():_analysis();analysis_window.popup_centered();analysis.grab_focus())
    analysis_window=AcceptDialog.new();analysis_window.title="已保存观察汇总";analysis_window.min_size=Vector2i(760,540)
    window.add_child(analysis_window);ui.register_text_entry_window(analysis_window)
    var analysis_column:=VBoxContainer.new();analysis_column.add_theme_constant_override("separation",12);analysis_window.add_child(analysis_column)
    analysis_scope=OptionButton.new();analysis_column.add_child(analysis_scope)
    for label in preload("res://scripts/combat_review_analysis.gd").SCOPES:analysis_scope.add_item(label)
    analysis_scope.item_selected.connect(func(_index: int):_analysis())
    comparison=OptionButton.new();review.add_child(comparison)
    comparison.item_selected.connect(func(_index: int):_comparison())
    analysis=RichTextLabel.new();analysis.custom_minimum_size=Vector2(700,440)
    analysis.bbcode_enabled=false;analysis.focus_mode=Control.FOCUS_ALL
    analysis_column.add_child(analysis)
    window.visibility_changed.connect(func():
        if not window.visible:analysis_window.hide())
    window.footer()

func open() -> void:
    if not ui.bag.is_visible_in_tree():return
    if not is_instance_valid(window):_build()
    refresh();window._fit_window();window.popup_centered(window.size);query.grab_focus()

func refresh() -> void:
    visible_records=[]
    var token:=query.text.to_lower().strip_edges()
    for record in ledger.history:
        if mode.selected>0 and record.reason!=["","倒下","主动结束","界面退场"][mode.selected]:continue
        var public_text: String=String(record.title)+" "+String(record.date)+" "+String(record.reason)
        if not token.is_empty() and not public_text.to_lower().contains(token):continue
        visible_records.append(record)
    list.clear()
    for record in visible_records:list.add_item("%s · %.0f秒 · %s" % [String(record.title),float(record.seconds),String(record.reason)])
    selected=clampi(selected,0,maxi(0,list.item_count-1))
    if list.item_count>0:list.select(selected)
    _selection()
    live.text="观察中：%.1f秒，针击%d，承伤%d。" % [float(ledger.active.seconds),int(ledger.active.hits),int(ledger.active.incoming)] if not ledger.active.is_empty() else "有待保存复盘，请重试。" if not ledger.pending.is_empty() else "没有正在进行的观察。"
    window.status.text="历史 %d/20 · %s" % [ledger.history.size(),ledger.store.error]
    _sync_banner()

func _sync_banner() -> void:
    if not is_instance_valid(tally_banner) or not tally_banner.has_method("sync_ledger"):return
    var record: Dictionary=visible_records[selected] if (not visible_records.is_empty() and selected>=0 and selected<visible_records.size()) else (ledger.active if not ledger.active.is_empty() else {})
    var mode_idx: int=mode.selected if is_instance_valid(mode) else 0
    var comparing: bool=not visible_records.is_empty() and ((compare and selected+1<visible_records.size()) or (not comparison_baseline.is_empty() and ledger.history.has(comparison_baseline)))
    tally_banner.sync_ledger(ledger.history.size(),visible_records.size(),mode_idx,record,not ledger.active.is_empty(),not ledger.pending.is_empty(),comparing)

func _selection() -> void:
    if visible_records.is_empty():
        detail.text="没有符合条件的复盘。开始观察后照常游玩，结束时保存。"
        comparison_anchor={};comparison_baseline={}
        _analysis();_sync_banner();return
    if comparison_anchor!=visible_records[selected]:comparison_anchor=visible_records[selected].duplicate(true);comparison_baseline={}
    var previous: Dictionary=visible_records[selected+1] if compare and selected+1<visible_records.size() else {}
    if not comparison_baseline.is_empty() and ledger.history.has(comparison_baseline):previous=comparison_baseline
    detail.text=ledger.report(visible_records[selected],previous)
    if not comparison_baseline.is_empty():detail.text=detail.text.replace("与较早所选记录比较","与指定同地区同契印记录比较")
    _analysis();_sync_banner()

func _analysis() -> void:
    var anchor: Dictionary=visible_records[selected] if not visible_records.is_empty() else {}
    analysis.text=preload("res://scripts/combat_review_analysis.gd").report(ledger.history,anchor,analysis_scope.selected)
    comparison.clear();comparison.add_item("选择同地区同契印的比较记录")
    for row in preload("res://scripts/combat_review_analysis.gd").comparable(ledger.history,anchor) if not anchor.is_empty() else []:
        comparison.add_item("%s · %.1f秒 · %s" % [row.date,row.seconds,row.reason])
        comparison.set_item_metadata(comparison.item_count-1,row)
        if row==comparison_baseline:comparison.select(comparison.item_count-1)
    comparison.disabled=comparison.item_count<=1

func _comparison() -> void:
    if visible_records.is_empty():return
    if comparison.selected<=0:comparison_baseline={};_selection();return
    var baseline: Variant=comparison.get_selected_metadata()
    if not baseline is Dictionary:return
    compare=false
    comparison_baseline=baseline.duplicate(true)
    detail.text=ledger.report(visible_records[selected],baseline).replace("与较早所选记录比较","与指定同地区同契印记录比较")
    _sync_banner()

func start_observation() -> void:
    if ui.level.world_loading or not is_instance_valid(ui.level.player) or ui.level.player.hp<=0:window.status.text="等待角色与地区就绪。";return
    var training: Node=ui.get_node_or_null("PracticeDesk")
    if training!=null and not training.curriculum.active.is_empty():window.status.text="先结束训练课程，再开始战斗观察。";return
    var crest: Dictionary=ui.level.build_system.catalog.crests.get(String(ui.level.build_system.state.get("crest","")),{})
    var result: Dictionary=ledger.start(String(ui.level.config.id),String(ui.level.config.get("chapter_name","当前地区")),String(crest.get("name","当前契印")))
    if result.ok:
        _bind_player();window.hide();ui.level._close_overlays()
    else:window.status.text=String(result.reason)

func export_selected() -> void:
    if visible_records.is_empty():window.status.text="请选择一条已有复盘。";return
    var path: String=ledger.store.path.get_basename()+"_report.txt"
    var file:=FileAccess.open(path,FileAccess.WRITE)
    if file==null:window.status.text="复盘导出失败。";return
    file.store_string(ledger.report(visible_records[selected]));file.flush()
    var result:=file.get_error();file.close()
    window.status.text="已导出："+ProjectSettings.globalize_path(path) if result==OK else "复盘导出失败。"

func _bind_player() -> void:
    if player==ui.level.player:return
    if is_instance_valid(player):
        for pair in [["combat_observed",_contact],["energy_changed",_energy],["heal_state_changed",_heal],["skill_cast",_cast],["player_respawned",_respawn]]:
            if player.is_connected(pair[0],pair[1]):player.disconnect(pair[0],pair[1])
    player=ui.level.player
    if is_instance_valid(player):
        energy_before=int(player.energy)
        player.combat_observed.connect(_contact);player.energy_changed.connect(_energy);player.heal_state_changed.connect(_heal);player.skill_cast.connect(_cast);player.player_respawned.connect(_respawn)

func _collecting() -> bool:
    if ledger.active.is_empty() or not is_instance_valid(player) or ui.level.world_loading:return false
    var training: Node=ui.get_node_or_null("PracticeDesk")
    return training==null or training.curriculum.active.is_empty()

func _contact(data: Dictionary) -> void:
    if _collecting():ledger.contact(data)
func _energy(value: int,_maximum: int) -> void:
    if _collecting():ledger.energy(energy_before,value)
    energy_before=value
func _heal(state: String) -> void:
    if _collecting():ledger.heal(state)
func _cast(id: String) -> void:
    if _collecting():
        var skill: Dictionary=ui.level.build_system.catalog.skills.get(id,{})
        ledger.cast(String(skill.get("name","当前线术")))
func _respawn() -> void:
    if not ledger.active.is_empty():ledger.finish("复生")

func _process(delta: float) -> void:
    if not is_instance_valid(ui) or not ui.construction_complete:return
    _bind_player()
    if _collecting() and String(ui.level.active_overlay).is_empty():ledger.tick(delta)
    hud.visible=not ledger.active.is_empty() and String(ui.level.active_overlay).is_empty()
    if hud.visible:hud.text="观察中 %.0fs · 针击%d · 承伤%d" % [float(ledger.active.seconds),int(ledger.active.hits),int(ledger.active.incoming)]
    elapsed+=delta
    if elapsed>=0.5:
        elapsed=0.0
        if is_instance_valid(window) and window.visible:refresh()

func _exit_tree() -> void:
    if not ledger.active.is_empty():ledger.finish("界面退场")
