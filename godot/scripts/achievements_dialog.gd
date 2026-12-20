extends Node
const TYPE := preload("res://scripts/ui_type_scale.gd")
const RECORD := preload("res://scripts/achievements.gd")
const CHROME_PATH := "res://scripts/journey_reliquary_chrome.gd"
const DESK_ART_PATH := "res://scripts/ui_sanctum_desk_art.gd"
static var _desk_art_present := -1
## In-game entry to the achievement list, beside the difficulty launcher.
## Read-only: earning happens when the journey is saved.
var ui: Control
var window: AcceptDialog
var tally_banner: Control
var list: ItemList

static func _chrome() -> GDScript:
    return load(CHROME_PATH) as GDScript if ResourceLoader.exists(CHROME_PATH) else null

static func _desk_art() -> Variant:
    if _desk_art_present == -1:
        _desk_art_present = 1 if ResourceLoader.exists(DESK_ART_PATH) else 0
    if _desk_art_present == 0:
        return null
    return load(DESK_ART_PATH)

static func install(shell: Control) -> void:
    if shell.has_node("AchievementsDesk"):return
    var desk:=new();desk.name="AchievementsDesk";shell.add_child(desk);desk.setup(shell)

func setup(shell: Control) -> void:
    ui=shell
    var launcher: Button=ui._button(ui.settings,"成就",Vector2(464,381),Vector2(104,28),open)
    launcher.name="AchievementsButton";launcher.add_theme_font_size_override("font_size",TYPE.CONTROL)
    # Join the explicit d-pad chain the difficulty launcher starts.
    var next:=ui.settings.get_node_or_null("DifficultyButton") as Control
    if next!=null:
        launcher.focus_neighbor_right=launcher.get_path_to(next)
        next.focus_neighbor_left=next.get_path_to(launcher)
    ui.settings.visibility_changed.connect(func():
        if is_instance_valid(window) and not ui.settings.is_visible_in_tree():window.hide())

func ensure_window() -> void:
    if is_instance_valid(window):return
    window=AcceptDialog.new();window.title="成就";window.min_size=Vector2i(460,420)
    ui.settings.add_child(window);ui.register_text_entry_window(window)
    var column:=VBoxContainer.new();window.add_child(column)
    var chrome:=_chrome()
    if chrome!=null:
        tally_banner=chrome.AchievementTallyBanner.new()
        tally_banner.name="AchievementTallyBanner"
        tally_banner.custom_minimum_size=Vector2(300,46)
        column.add_child(tally_banner)
    list=RECORD.add_browser(column)
    if is_instance_valid(tally_banner):
        list.custom_minimum_size=Vector2(300,194)
    preload("res://scripts/settings_dialog_layout.gd").install(window,column,Vector2i(460,420))

func _apply_row_icons() -> void:
    if not is_instance_valid(list):return
    var art: Variant=_desk_art()
    var earned_icon: Texture2D=art.achievement_seal_icon(true) as Texture2D if art!=null else null
    var locked_icon: Texture2D=art.achievement_seal_icon(false) as Texture2D if art!=null else null
    if earned_icon!=null and locked_icon!=null:
        list.fixed_icon_size=Vector2i(20,20)
        for index in range(list.item_count):
            var earned:=String(list.get_item_text(index)).begins_with("● ")
            list.set_item_icon(index,earned_icon if earned else locked_icon)
    else:
        list.fixed_icon_size=Vector2i.ZERO
        for index in range(list.item_count):
            list.set_item_icon(index,null)

func open() -> void:
    if not ui.settings.is_visible_in_tree():return
    ensure_window();RECORD.fill(list);_apply_row_icons()
    if is_instance_valid(tally_banner):tally_banner.sync_from_list(list)
    window.popup_centered();list.grab_focus()
