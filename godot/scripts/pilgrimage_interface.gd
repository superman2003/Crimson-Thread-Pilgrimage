extends Control
const FIRST_COURT := preload("res://scripts/first_court_presentation.gd")
const SPACING := preload("res://scripts/ui_spacing_scale.gd")

const TYPE := preload("res://scripts/ui_type_scale.gd")
const PROMPT_BINDINGS := preload("res://scripts/input_prompt_bindings.gd")
const ART := preload("res://scripts/hand_drawn_assets.gd")
const DIALOG_FOCUS := preload("res://scripts/dialog_focus_bridge.gd")
const READING_SCROLL := preload("res://scripts/reading_scroll.gd")
const FONT := preload("res://assets/fonts/GlobalTypeface.otf")
const INSCRIBED_BUTTON := preload("res://scripts/pilgrimage_button.gd")
static var _survey_font: FontFile
const CHROME := preload("res://scripts/pilgrimage_chrome.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const HUD_OCCLUSION := preload("res://scripts/hud_occlusion.gd")
const HEAL_READOUT := preload("res://scripts/heal_resource_readout.gd")
const DIALOG_READING := preload("res://scripts/dialog_reading_adapter.gd")
const LEVEL_HUD := preload("res://scripts/level_hud.gd")
const RITUAL_SETPIECES := preload("res://scripts/ritual_setpieces.gd")
var dialog_reading: Node
var healing_payment: Label
var healing_payment_track: Control
const IVORY := Color("e8d7b8")
const GOLD := Color("bca07a")
const MUTED := Color("a2b3aa")
const RED := Color("c85450")
const LOCKED_CONTROL_TINT := Color(1,1,1,0.72)
const NORMAL_CONTROL_TINT := Color.WHITE
var level: Node
var hud_card: Control
var hud_backing: Control
var location_rule: Control
var hearts: Label
var hud_crest: TextureRect
var health_glyphs: Control
var modal_shade: ColorRect
var tactical_cards: Array[Panel]=[]
## U03: per-group HUD alpha while the fight is behind it ("top" / "tactical").
var hud_group_alpha := {"top":1.0,"tactical":1.0}
var tactical_icons: Array[TextureRect]=[]
var tactical_names: Array[Label]=[]
var tactical_values: Array[Label]=[]
var mechanism_status: Label
var quick_actions: Array[Button]=[]
var quick_action_recent_timers: Array[float]=[0.0,0.0,0.0,0.0]
var build_heading: Label
var build_emblem: TextureRect
var build_art: Control
var build_art_caption: Label
var build_footer_hint: Label
var tactical_signatures: Array[String]=["","","",""]
var thread_bar: ProgressBar
var thread_thresholds: Control
var currency: Label
var currency_emblem: TextureRect
var location: Label
var prompt: Label
var boss_name: Label
var boss_bar: ProgressBar
var boss_bar_trail: Control
var boss_bar_chrome: Control
var boss_intro_banner: Control
var boss_intro_chrome: Control
var boss_intro_title: Label
var boss_intro_subtitle: Label
var area_banner: Control
var area_banner_chrome: Control
var area_banner_title: Label
var area_banner_subtitle: Label
var pinned: Label
var bag: ColorRect
var bag_grid: GridContainer
var bag_tabs: Array[Button]=[]
var bag_category := "全部"
var bag_icon: TextureRect
var bag_name: Label
var bag_category_label: Label
var bag_description: RichTextLabel
var bag_pin: Button
var bag_currency: Label
var bag_footer_hint: Label
var legacy_bag_text: Label
var legacy_bag_detail: Label
var dialogue: ColorRect
var dialogue_name: Label
var dialogue_identity: Label
var dialogue_body: Label
var dialogue_scroll: ScrollContainer
var dialogue_hint: Label
var dialogue_portrait: TextureRect
var dialogue_area: Area2D
var dialogue_quest_button: Button
var dialogue_inquiry_button: Button
var narrative_inquiry_desk: AcceptDialog
var dialogue_continue_button: Button
var dialogue_route_button: Button
const READING_SESSION := preload("res://scripts/world_reading_session.gd")
var reading_session_scope := ""
var reading_session_host: WeakRef
var reading_session_generation := 0
var pending_journal_restore: Callable
var pending_dialogue_restore: Callable
var dialogue_reading := preload("res://scripts/dialogue_reading_memory.gd").new()
var dialogue_reading_key := ""
var settings: ColorRect
var legacy_settings: Label
var toast: Label
var toast_age := 0.0
var opening_lesson_stage := ""
var opening_lesson_text := ""
# A first-use hint belongs to one interaction, not to the whole toast lifetime.
var interaction_lesson: Dictionary = {}
# Kept on this region's HUD so a handover also switches the visible prompt.
var _prompted_interactable: Area2D
var _interaction_prompt_frame := -2
var last_toast := ""
var audio_save_toast := ""
var settings_sliders: Dictionary={}
var settings_labels: Dictionary={}
var build_panel: ColorRect
var build_grid: VBoxContainer
var build_detail: RichTextLabel
var build_summary: Label
var build_tabs: Array[Button]=[]
var build_category := "契印"
var equipment_filter:=preload("res://scripts/equipment_catalog_filter.gd").new()
var equipment_search: LineEdit
var equipment_compatible: CheckBox
var equipment_scroll: ScrollContainer
var build_selection := ""
var loadout_dialog: ConfirmationDialog
var loadout_manager: ConfirmationDialog
var loadout_restore_dialog: ConfirmationDialog
var pending_loadout_action := ""
var pending_loadout_name := ""
var build_assign_slot := 0
var build_slot_buttons: Array[Button]=[]
var build_family := "combat_accessory"
var family_selector_buttons: Array[Button]=[]
var clear_family_slot_button: Button
var resupply_preview_button: Button
var resupply_confirm_button: Button
var resupply_quote: Dictionary={}
var resupply_planner_button: Button
var resupply_planner: ConfirmationDialog
var combat_status: Label
var energy_status: Label
var healing_bar: ProgressBar
var healing_status: Label
var tutorial_hint: Label
var accessibility_path := "user://pilgrimage_accessibility.cfg"
var controller_comfort_dialog: ConfirmationDialog
var accessibility_controls: Dictionary={}
var settings_persistence:=preload("res://scripts/settings_persistence.gd").new()
var settings_save_notice: Label
var settings_save_retry: Button
var accessibility_toggles: Dictionary={}
var accessibility: Dictionary={"hitstop_duration":preload("res://scripts/controller_preferences.gd").DEFAULT_HITSTOP_DURATION,"danger_captions":false,"danger_caption_limit":2,"danger_caption_contrast":true,"npc_landmarks":true,"controller_deadzone":0.2,"subtitle_speed":1.0,"subtitle_size":21,"flash_enabled":true,"vibration_enabled":true,"vibration_strength":1.0,"camera_shake":1.0,"camera_lookahead":1.0,"observation_mode":0,"observation_delay":0.35,"observation_distance":1.0,"tutorial_hints":true,"navigation_assist":false,"compact_hud":true}
## Fixture hook for the reading stick; NAN reads real connected pads.
var reading_axis_override := NAN
var remap_target := ""
# Polling Input ignores handled events; keep captured input out of the level loop.
var remap_capture_frame := -1
var remap_buttons: Dictionary={}
var remap_status: Label
var reset_bindings_button: Button
var last_overlay := ""
var overlay_focus_memory: Dictionary = {}
var build_refresh_elapsed := 0.0
var last_build_signature := ""
## The HUD build line reads names, stock and slot dormancy, all derived from
## build state; a full snapshot costs ~5ms, so it is rebuilt only on change.
var combat_snapshot: Dictionary = {}
var combat_snapshot_key := 0
var combat_snapshot_sig: Array = []
var _binding_revision := 0
var _binding_refresh_elapsed := 0.0
var _binding_refresh_device := -2
var _binding_refresh_revision := -1
var _last_hud_hp := -999999
var _last_hud_max_hp := -999999
var _last_hud_energy := -999999
var _last_hud_max_energy := -999999
var _last_hud_currency := -999999
var _currency_initialized := false
var _currency_from := 0
var _currency_to := 0
var _currency_roll_elapsed := 0.22
var _area_banner_pending := false
var _area_banner_active := false
var _area_banner_elapsed := 0.0
var _area_banner_title_text := ""
var _area_banner_subtitle_text := ""
var _boss_intro_actor_id := 0
var _boss_intro_active := false
var _boss_intro_elapsed := 0.0
var _boss_trail_actor_id := 0
var _boss_trail_from := 1.0
var _boss_trail_target := 1.0
var _boss_trail_ratio := 1.0
var _boss_trail_timer := 0.0
var _boss_trail_clock := 0.0
const CURRENCY_ROLL_SECONDS := 0.22
const AREA_BANNER_FADE_IN := 0.45
const AREA_BANNER_HOLD := 2.40
const AREA_BANNER_FADE_OUT := 0.80
const AREA_BANNER_BASE_Y := 112.0
const BOSS_INTRO_FADE_IN := 0.35
const BOSS_INTRO_HOLD := 1.35
const BOSS_INTRO_FADE_OUT := 0.50
const BOSS_INTRO_BASE_Y := 198.0
const BOSS_TRAIL_SECONDS := 0.35
const BOSS_TRAIL_FRAME_SECONDS := 1.0 / 30.0
const TOAST_BASE_Y := 102.0
const TOAST_UNDER_BANNER_Y := 204.0
const TOAST_LOWER_Y := 456.0
var _last_boss_sig: Array = []
var _pinned_dirty := true
var _last_pinned_key := ""
var _last_pinned_text := ""
var _last_story_flags_size := -1
var _pinned_scan_elapsed := 0.0
var applied_player: Node
var save_slot_buttons: Dictionary={}
var journey_history_button: Button
var journey_history_dialog: AcceptDialog
var journey_history_text: RichTextLabel
var journey_history_close_frame := -1
var journal_selection := 0
var journal_filter := "all"
var journal_filter_buttons: Dictionary = {}
var journal_filters: HBoxContainer
var journal_memory: Dictionary = {}
var journal_catalog := preload("res://scripts/journal_catalog.gd").new()
var journal_tools: HBoxContainer
var journal_search: LineEdit
var journal_unread: CheckButton
var journal_stars: CheckButton
var journal_sort: OptionButton
var journal_count: Label
var journal_mark_button: Button
var journal_star_button: Button
var journal_batch_button: Button
var journal_batch_dialog: ConfirmationDialog
var journal_source_dialog: AcceptDialog
var journal_current_document: Dictionary={}
var journal_documents: Array=[]
var text_entry_windows: Array[WeakRef]=[]
var modal_closed_frame := -1
var wish_confirmation: ConfirmationDialog
var craft_cart: ConfirmationDialog
var craft_cart_button: Button
var save_desk: ConfirmationDialog
var journal_preferences_path:="user://journal_reading_preferences.json"
var journal_reading := preload("res://scripts/journal_reading.gd").new()
var journal_reading_key := ""
var journal_reading_text := ""
var journal_restore_pending := false
var bag_scroll: ScrollContainer
var construction_complete := false
var inventory_build_selection := ""

const BINDING_POLICY = preload("res://scripts/input_binding_policy.gd")
const INTERFACE_SETTINGS := preload("res://scripts/interface_settings.gd")
const INTERFACE_BUILD_PANEL := preload("res://scripts/interface_build_panel.gd")
const INTERFACE_BUILD_REFRESH := preload("res://scripts/interface_build_refresh.gd")
const INTERFACE_JOURNAL := preload("res://scripts/interface_journal.gd")
const INTERFACE_DIALOGUE := preload("res://scripts/interface_dialogue.gd")
const INTERFACE_HUD := preload("res://scripts/interface_hud.gd")
const INTERFACE_BAG := preload("res://scripts/interface_bag.gd")
const INTERFACE_THEME := preload("res://scripts/interface_theme.gd")
var binding_recovery_notice := ""
var build_shortcut: Node
var remap_scroll: ScrollContainer

const REMAPPABLE_ACTIONS := {"jump":"跳跃","attack":"普攻","heal":"治疗","skill_1":"施放技能","skill_cycle":"切换技能","tool_cast":"使用战具","tool_cycle":"切换战具","dash":"冲刺","interact":"互动",
    # U06: movement and the four permanent abilities are remappable too.
    "move_left":"左移","move_right":"右移","aim_up":"向上","aim_down":"向下",
    "hook":"回声钩索","bell_guard":"钟壳格挡","lantern_phase":"灯影相位","crown_resonance":"王冠共鸣",
    "inventory":"行囊","map":"地图","audio_settings":"设置","build_menu":"构筑"}
const REMAP_COLUMNS := 4
## Bindings as the game ships them, recorded once per run before saved ones apply.
static var default_bindings: Dictionary = {}

func bind(runtime: Node) -> void:
    begin_bind(runtime)
    for method in build_steps():
        call(method)
    finish_bind()

static func build_steps() -> Array[String]:
    return ["_build_hud", "_build_bag_frame", "_build_bag_list", "_build_bag_journal_tools", "_build_bag_detail", "_build_dialogue", "_begin_settings",
        "_build_settings_audio", "_build_settings_accessibility", "_build_settings_accessibility_tail",
        "_build_settings_controls", "_build_settings_controls_tail",
        "_finish_settings", "_install_settings_dialogs_a", "_install_settings_dialogs_b", "_finish_settings_refresh",
        "_build_build_panel"]

## Inscribed title artwork is 1-2 MB per image. Each region rebuilds the UI
## shell, and freeing the old one released these textures, so every transition
## decoded them from disk again (~30 ms each; T03). Keep one shared copy.
static var _inscription_marks: Dictionary = {}

static func inscription_mark(id: String) -> Texture2D:
    if not _inscription_marks.has(id):
        _inscription_marks[id] = load("res://assets/ui/inscription/v2/%s.png" % id)
    return _inscription_marks[id]

static func survey_font() -> FontFile:
    # Keep the zoomable map's glyph cache across region-owned HUD lifetimes.
    # The shared font retains no level, node or signal references.
    if _survey_font==null:
        _survey_font=FONT.duplicate()
        _survey_font.multichannel_signed_distance_field=true
    return _survey_font

static func display_font() -> FontFile:
    # A duplicate with this same font as its own fallback produced different
    # glyph-cache pixels before/after opening the map. Share the primary font.
    return FONT

func begin_bind(runtime: Node) -> void:
    construction_complete=false
    set_process(false)
    set_process_input(false)
    level=runtime
    _sync_reading_session()
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter=Control.MOUSE_FILTER_IGNORE
    var ui_theme := Theme.new()
    ui_theme.default_font=FONT
    ui_theme.default_font_size=18
    ui_theme.set_font("font","Button",display_font())
    theme=ui_theme
    _install_theme(ui_theme)
    modal_shade=ColorRect.new()
    modal_shade.color=Color(0.015,0.025,0.03,0.78)
    modal_shade.size=Vector2(1280,720)
    modal_shade.z_index=5
    modal_shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
    modal_shade.visible=false
    add_child(modal_shade)
    # Install navigation defaults first; saved bindings then replace them.
    _bind_ui_navigation()
    _load_accessibility()

const DESKS := ["res://scripts/goal_desk.gd", "res://scripts/expedition_desk.gd", "res://scripts/practice_desk.gd",
    "res://scripts/settings_profiles_desk.gd", "res://scripts/combat_desk.gd", "res://scripts/field_contract_desk.gd",
    "res://scripts/sparring_desk.gd", "res://scripts/material_exchange_desk.gd", "res://scripts/danger_caption_desk.gd",
    "res://scripts/credits_reader.gd"]


## The region build installs the desks as separate jobs (install_desk) after
## this; direct callers get them here as before (T03: together with the scan
## below they were one 14-40 ms job).
func finish_bind(defer_desks: bool = false) -> void:
    if settings!=null and not settings.visibility_changed.is_connected(_remap_visibility_changed):
        settings.visibility_changed.connect(_remap_visibility_changed)
    if not get_viewport().size_changed.is_connected(_fit_viewport):
        get_viewport().size_changed.connect(_fit_viewport)
    if not get_viewport().gui_focus_changed.is_connected(_remember_gui_focus):
        get_viewport().gui_focus_changed.connect(_remember_gui_focus)
    if not Input.joy_connection_changed.is_connected(_on_joy_connection_changed):
        Input.joy_connection_changed.connect(_on_joy_connection_changed)
    # Every dialog under this shell, including ones desks create later, gets
    # its button row and content joined for d-pad navigation.
    if not get_tree().node_added.is_connected(_bridge_dialog_focus):
        get_tree().node_added.connect(_bridge_dialog_focus)
    # This region's nodes and the host's own children; never a second region
    # resident beside it (a destination built hidden, or the one it replaces).
    var scopes: Array[Node] = [self]
    if level is Node:
        scopes = []
        for child in preload("res://scripts/level_host.gd").children(level):
            if not child.has_meta(preload("res://scripts/level_host.gd").META):
                scopes.append(child)
    for scope in scopes:
        if scope is AcceptDialog: _bridge_dialog_focus(scope)
        for dialog in scope.find_children("*","AcceptDialog",true,false):_bridge_dialog_focus(dialog)
        # Dropdown popups are internal children that find_children does not list.
        for menu in scope.find_children("*","OptionButton",true,false)+scope.find_children("*","MenuButton",true,false):_bridge_dialog_focus(menu.get_popup())
    _fit_viewport()
    for field in [equipment_search, journal_search]:
        if is_instance_valid(field):
            _bind_virtual_keyboard_control(field)
    if is_instance_valid(dialog_reading) and dialog_reading.has_method("scan"):
        dialog_reading.scan()
    if not defer_desks:
        complete_bind()
        for index in range(DESKS.size()):
            install_desk(index)


## The interface accepts input and frames only from here on.
func complete_bind() -> void:
    construction_complete=true
    set_process(true)
    set_process_input(true)


func install_desk(index: int) -> void:
    load(DESKS[index]).install(self)

## Styles and geometry are set while the control is outside the tree (cheap:
## no text to shape yet); text is assigned only after it joins the tree. Text
## shaped outside the tree costs ~4 ms per control, which made each region's UI
## rebuild stall for 100+ ms in one loading step (T03).
func _label(parent: Node, text: String, position_value: Vector2, size_value: Vector2, font_size: int=18, tint: Color=IVORY) -> Label:
    return INTERFACE_THEME.label(self, parent, text, position_value, size_value, font_size, tint)

func _style(tint: Color, border: Color, width: int=1) -> StyleBoxFlat:
    return INTERFACE_THEME.style(self, tint, border, width)

func _meter_style(tint: Color) -> StyleBoxFlat:
    return INTERFACE_THEME.meter_style(self, tint)

func _tab_style(selected: bool) -> StyleBoxFlat:
    return INTERFACE_THEME.tab_style(self, selected)

func _button(parent: Node, text: String, position_value: Vector2, size_value: Vector2, action: Callable) -> Button:
    return INTERFACE_THEME.button(self, parent, text, position_value, size_value, action)

func _panel(parent: Node, title: String, position_value: Vector2, size_value: Vector2) -> ColorRect:
    return INTERFACE_THEME.panel(self, parent, title, position_value, size_value)

func frame(control: Control) -> void:
    INTERFACE_THEME.frame(self, control)

func _well(parent: Control, point: Vector2, dimensions: Vector2) -> void:
    INTERFACE_THEME.well(self, parent, point, dimensions)

func _fit_viewport() -> void:
    INTERFACE_THEME.fit_viewport(self)

func _install_theme(target: Theme) -> void:
    INTERFACE_THEME.install_theme(self, target)

func _icon(parent: Node, asset: Texture2D, position_value: Vector2, size_value: Vector2) -> TextureRect:
    return INTERFACE_THEME.icon(self, parent, asset, position_value, size_value)

func _build_hud() -> void:
    INTERFACE_HUD.build_hud(self)

## Whole bag for direct callers; the region build runs its three parts as
## separate jobs (T03: the bag was one 19-28 ms job).
func _build_bag() -> void:
    INTERFACE_BAG.build_bag(self)

func _build_bag_frame() -> void:
    INTERFACE_BAG.build_bag_frame(self)

func _build_bag_list() -> void:
    INTERFACE_BAG.build_bag_list(self)

func _build_bag_journal_tools() -> void:
    INTERFACE_BAG.build_bag_journal_tools(self)

func _build_bag_detail() -> void:
    INTERFACE_BAG.build_bag_detail(self)

func _matches(category: String) -> bool:
    return INTERFACE_BAG.matches(self, category)

func refresh_inventory() -> void:
    INTERFACE_BAG.refresh_inventory(self)

func begin_inventory_refresh() -> void:
    INTERFACE_BAG.begin_inventory_refresh(self)

func append_inventory_item(item_id: String) -> void:
    INTERFACE_BAG.append_inventory_item(self, item_id)

func finish_inventory_refresh() -> void:
    INTERFACE_BAG.finish_inventory_refresh(self)


func _pin_item() -> void:
    INTERFACE_BAG.pin_item(self)

func _build_dialogue() -> void:
    INTERFACE_DIALOGUE.build_dialogue(self)

func show_speaker(area: Area2D) -> void:
    INTERFACE_DIALOGUE.show_speaker(self, area)


func _open_narrative_inquiries() -> void:
    INTERFACE_DIALOGUE.open_narrative_inquiries(self)

func _topic(key: String) -> void:
    INTERFACE_DIALOGUE.topic(self, key)

func _commit_wish_topic(quest: Dictionary, area: Area2D) -> bool:
    return INTERFACE_DIALOGUE.commit_wish_topic(self, quest, area)


func dialogue_reading_state(area: Area2D,line: String) -> Dictionary:
    return INTERFACE_DIALOGUE.dialogue_reading_state(self, area, line)

func forget_dialogue_reading() -> void:
    INTERFACE_DIALOGUE.forget_dialogue_reading(self)

func _restore_dialogue_scroll(key: String,value: int) -> void:
    INTERFACE_DIALOGUE.restore_dialogue_scroll(self, key, value)

func _apply_dialogue_scroll(key: String,value: int,request_generation: int) -> void:
    INTERFACE_DIALOGUE.apply_dialogue_scroll(self, key, value, request_generation)


func close_dialogue() -> void:
    INTERFACE_DIALOGUE.close_dialogue(self)

func _build_settings() -> void:
    INTERFACE_SETTINGS.build_settings(self)

func _begin_settings() -> void:
    INTERFACE_SETTINGS.begin_settings(self)

func _build_settings_audio() -> void:
    INTERFACE_SETTINGS.build_settings_audio(self)

func _build_settings_accessibility() -> void:
    INTERFACE_SETTINGS.build_settings_accessibility(self)

func _build_settings_accessibility_tail() -> void:
    INTERFACE_SETTINGS.build_settings_accessibility_tail(self)

func _build_settings_controls() -> void:
    var remap_title:=_label(settings,"按键重映射",Vector2(34,384),Vector2(130,28),17,GOLD)
    remap_title.tooltip_text="选择动作后按键、鼠标按钮或推动扳机；方向键 / 手柄十字键选择。"
    remap_title.mouse_filter=Control.MOUSE_FILTER_PASS
    reset_bindings_button=_button(settings,"恢复默认按键",Vector2(800,381),Vector2(172,28),_reset_bindings)
    reset_bindings_button.add_theme_font_size_override("font_size",TYPE.CONTROL)
    remap_scroll=ScrollContainer.new()
    remap_scroll.name="RemapScroll"
    remap_scroll.position=Vector2(34,414)
    remap_scroll.size=Vector2(938,130)
    remap_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
    remap_scroll.follow_focus=true
    settings.add_child(remap_scroll)
    var remap_grid:=GridContainer.new()
    remap_grid.columns=REMAP_COLUMNS
    remap_grid.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    remap_grid.add_theme_constant_override("h_separation",6)
    remap_grid.add_theme_constant_override("v_separation",1)
    remap_scroll.add_child(remap_grid)
    _remap_grid=remap_grid
    _add_remap_buttons(0, int(REMAPPABLE_ACTIONS.size() / 2.0))

## Second half of the remap buttons and the status line (T03: one job each).
func _build_settings_controls_tail() -> void:
    _add_remap_buttons(int(REMAPPABLE_ACTIONS.size() / 2.0), REMAPPABLE_ACTIONS.size())
    remap_status=_label(settings,"确认键改键  ·  Esc／手柄 B 取消",Vector2(34,549),Vector2(938,24),TYPE.CAPTION,MUTED)
    if not binding_recovery_notice.is_empty():remap_status.text=binding_recovery_notice
    remap_status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART

var _remap_grid: GridContainer

func _add_remap_buttons(from: int, to: int) -> void:
    var actions: Array = REMAPPABLE_ACTIONS.keys()
    for index in range(from, to):
        var action_id:=String(actions[index])
        var button:=_button(_remap_grid,"",Vector2.ZERO,Vector2(224,26),func():_begin_remap(action_id))
        button.custom_minimum_size=Vector2(224,26)
        button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
        button.add_theme_font_size_override("font_size",12)
        remap_buttons[action_id]=button

func _finish_settings() -> void:
    INTERFACE_SETTINGS.finish_settings(self)

func _install_settings_dialogs_a() -> void:
    INTERFACE_SETTINGS.install_settings_dialogs(self, 0)

func _install_settings_dialogs_b() -> void:
    INTERFACE_SETTINGS.install_settings_dialogs(self, 1)

func _finish_settings_refresh() -> void:
    INTERFACE_SETTINGS.finish_settings_refresh(self)


func _accessibility_toggle(key: String, title: String, point: Vector2, size_value: Vector2 = Vector2(206, 35), font_size: int = 0) -> void:
    INTERFACE_SETTINGS.accessibility_toggle(self, key, title, point, size_value, font_size)

func get_accessibility(key: String, fallback: Variant=null) -> Variant:
    return INTERFACE_SETTINGS.get_accessibility(self, key, fallback)

func _load_accessibility() -> void:
    INTERFACE_SETTINGS.load_accessibility(self)

func _finite_setting(config: ConfigFile, key: String, minimum: float, maximum: float) -> float:
    return INTERFACE_SETTINGS.finite_setting(self, config, key, minimum, maximum)

func _normalized_binding(value: Variant) -> InputEvent:
    return BINDING_POLICY.normalize(value)

func is_remapping_input() -> bool:
    return INTERFACE_SETTINGS.is_remapping_input(self)

func _remember_gui_focus(_focused: Control) -> void:
    INTERFACE_SETTINGS.remember_gui_focus(self, _focused)

func _is_navigable_focus(control: Control) -> bool:
    return INTERFACE_SETTINGS.is_navigable_focus(self, control)


func _focus_overlay(overlay: String, restore: bool=true) -> void:
    INTERFACE_SETTINGS.focus_overlay(self, overlay, restore)

func _on_joy_connection_changed(_device: int, connected: bool) -> void:
    INTERFACE_SETTINGS.on_joy_connection_changed(self, _device, connected)

func _accessibility_config() -> ConfigFile:
    return INTERFACE_SETTINGS.accessibility_config(self)

func _save_accessibility() -> Error:
    return INTERFACE_SETTINGS.save_accessibility(self)

func _refresh_settings_save_notice() -> void:
    INTERFACE_SETTINGS.refresh_settings_save_notice(self)

func _retry_accessibility_save() -> void:
    INTERFACE_SETTINGS.retry_accessibility_save(self)


func _open_controller_comfort() -> void:
    INTERFACE_SETTINGS.open_controller_comfort(self)

func _ready() -> void:
    dialog_reading=DIALOG_READING.new()
    dialog_reading.name="DialogReadingAdapter"
    add_child(dialog_reading)

func _apply_accessibility() -> void:
    INTERFACE_SETTINGS.apply_accessibility(self)


## U06: one press puts every remappable action back to the shipped bindings.
func _reset_bindings() -> void:
    INTERFACE_SETTINGS.reset_bindings(self)

func _begin_remap(action: String) -> void:
    INTERFACE_SETTINGS.begin_remap(self, action)


func _remap_visibility_changed() -> void:
    INTERFACE_SETTINGS.remap_visibility_changed(self)

func _notification(what: int) -> void:
    if what==NOTIFICATION_TRANSLATION_CHANGED and bag_category=="旅记" and is_instance_valid(bag_description) and bag.is_visible_in_tree():
        call_deferred("refresh_inventory")
    if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
        INTERFACE_SETTINGS.cancel_remap(self, "窗口已失去焦点，重映射已取消；原绑定保留。")
        if is_instance_valid(build_shortcut):build_shortcut.clear()

func _refresh_remap_labels() -> void:
    INTERFACE_SETTINGS.refresh_remap_labels(self)

func _input(event: InputEvent) -> void:
    INTERFACE_SETTINGS.input(self, event)

func _bind_ui_navigation() -> void:
    INTERFACE_SETTINGS.bind_ui_navigation(self)

func _build_build_panel() -> void:
    INTERFACE_BUILD_PANEL.build_build_panel(self)

func _request_build_toggle() -> void:
    INTERFACE_BUILD_PANEL.request_build_toggle(self)

func _wire_equipment_result_focus() -> void:
    INTERFACE_BUILD_PANEL.wire_equipment_result_focus(self)


func _sync_equipment_filter(at_workstation: bool) -> void:
    INTERFACE_BUILD_PANEL.sync_equipment_filter(self, at_workstation)

func toggle_build() -> void:
    INTERFACE_BUILD_PANEL.toggle_build(self)

func close_build() -> void:
    INTERFACE_BUILD_PANEL.close_build(self)

func _build_snapshot() -> Dictionary:
    return INTERFACE_BUILD_PANEL.build_snapshot(self)

func _is_at_build_workstation(snapshot: Dictionary) -> bool:
    return INTERFACE_BUILD_PANEL.is_at_build_workstation(self, snapshot)

func _skill_practiced(skill_id: String) -> bool:
    return INTERFACE_BUILD_PANEL.skill_practiced(self, skill_id)

func _has_patterns(recipe: Dictionary) -> bool:
    return INTERFACE_BUILD_PANEL.has_patterns(self, recipe)

## E04: who makes it, what pattern it needs, and what it changes, before any spending.
func _craft_lines(entry: Dictionary, snapshot: Dictionary) -> Array:
    return INTERFACE_BUILD_PANEL.craft_lines(self, entry, snapshot)

## C04: compare one 校习 direction with the untrained skill and the other direction.
func _skill_branch_lines(skill: Dictionary, recipe: Dictionary) -> Array:
    return INTERFACE_BUILD_PANEL.skill_branch_lines(self, skill, recipe)

func _family_row(snapshot: Dictionary, family_id: String) -> Dictionary:
    return INTERFACE_BUILD_PANEL.family_row(self, snapshot, family_id)

func _family_slots(snapshot: Dictionary, family_id: String) -> Array:
    return INTERFACE_BUILD_PANEL.family_slots(self, snapshot, family_id)

## U02: what still opens a locked slot — the crest's own mechanism (its seal
## quest) and/or an artisan-made part — so a locked slot never reads as final.
func _slot_unlock_hints(snapshot: Dictionary, slot: Dictionary) -> Array[String]:
    return INTERFACE_BUILD_PANEL.slot_unlock_hints(self, snapshot, slot)

func _slot_dormancy_reason(slot: Dictionary, item_id: String) -> String:
    return INTERFACE_BUILD_PANEL.slot_dormancy_reason(self, slot, item_id)

func _family_slot_dormancy_reason(snapshot: Dictionary,family_id: String,slot_index: int,item_id: String) -> String:
    return INTERFACE_BUILD_PANEL.family_slot_dormancy_reason(self, snapshot, family_id, slot_index, item_id)

func _family_options(snapshot: Dictionary, family_id: String) -> Array:
    return INTERFACE_BUILD_PANEL.family_options(self, snapshot, family_id)

func _build_family_for_page() -> String:
    return INTERFACE_BUILD_PANEL.build_family_for_page(self)

func _family_entry(snapshot: Dictionary, family_id: String, id: String) -> Dictionary:
    return INTERFACE_BUILD_PANEL.family_entry(self, snapshot, family_id, id)

func _family_option_names(snapshot: Dictionary,family_id: String,ids: Array) -> Array[String]:
    return INTERFACE_BUILD_PANEL.family_option_names(self, snapshot, family_id, ids)

func _ensure_family_slot_buttons(snapshot: Dictionary, family_id: String, slots: Array) -> void:
    INTERFACE_BUILD_PANEL.ensure_family_slot_buttons(self, snapshot, family_id, slots)

func _family_count_summary(snapshot: Dictionary, family_id: String, slots: Array) -> String:
    return INTERFACE_BUILD_PANEL.family_count_summary(self, snapshot, family_id, slots)

func _all_family_count_summary(snapshot: Dictionary) -> String:
    return INTERFACE_BUILD_PANEL.all_family_count_summary(self, snapshot)

func _open_resupply_planner() -> void:
    INTERFACE_BUILD_PANEL.open_resupply_planner(self)

func _preview_tool_resupply() -> void:
    INTERFACE_BUILD_PANEL.preview_tool_resupply(self)


func _confirm_tool_resupply() -> void:
    INTERFACE_BUILD_PANEL.confirm_tool_resupply(self)

func refresh_build() -> void:
    INTERFACE_BUILD_REFRESH.refresh_build(self)

func _open_loadout_restore(name: String) -> void:
    INTERFACE_BUILD_REFRESH.open_loadout_restore(self, name)

func _open_loadout_manager(source: String) -> void:
    INTERFACE_BUILD_REFRESH.open_loadout_manager(self, source)

func _loadout_difference_text(preview: Dictionary, system: RefCounted) -> Array[String]:
    return INTERFACE_BUILD_REFRESH.loadout_difference_text(self, preview, system)

func _loadout_names(snapshot: Dictionary) -> Array[String]:
    return INTERFACE_BUILD_REFRESH.loadout_names(self, snapshot)

func _request_loadout_change(action: String, name: String) -> void:
    INTERFACE_BUILD_REFRESH.request_loadout_change(self, action, name)

func _confirm_loadout_change() -> void:
    INTERFACE_BUILD_REFRESH.confirm_loadout_change(self)

## The snapshot stores catalog ids; players only ever see the authored name.


func _show_build_detail(entry: Dictionary) -> void:
    INTERFACE_BUILD_REFRESH.show_build_detail(self, entry)

func _open_craft_cart() -> void:
    INTERFACE_BUILD_REFRESH.open_craft_cart(self)

func _perform_build_action(action: String, id: String, extra: Variant = -1) -> void:
    INTERFACE_BUILD_REFRESH.perform_build_action(self, action, id, extra)


func _select_save_slot(slot: int) -> void:
    INTERFACE_BUILD_REFRESH.select_save_slot(self, slot)

func _restore_save_backup() -> void:
    INTERFACE_BUILD_REFRESH.restore_save_backup(self)

func _show_journey_history() -> void:
    INTERFACE_BUILD_REFRESH.show_journey_history(self)

func _journey_history_closed() -> void:
    INTERFACE_BUILD_REFRESH.journey_history_closed(self)

func is_browsing_journey_history() -> bool:
    return INTERFACE_BUILD_REFRESH.is_browsing_journey_history(self)


func _process(delta: float) -> void:
    if level == null or not construction_complete:
        return
    _sync_reading_session()
    if not String(level.active_overlay).is_empty() or has_modal_window():
        var reading_axis: float = reading_axis_override if is_finite(reading_axis_override) else READING_SCROLL.stick_axis(float(accessibility.get("controller_deadzone", 0.2)))
        if reading_axis != 0.0:
            READING_SCROLL.scroll(self, reading_axis * READING_SCROLL.SPEED * delta)
    _binding_refresh_elapsed += maxf(delta, 0.0)
    var current_device := PROMPT_BINDINGS.controller_device
    var need_bindings := delta <= 0.0 or _binding_refresh_revision != _binding_revision or _binding_refresh_device != current_device or _binding_refresh_elapsed >= 0.25
    if need_bindings:
        _binding_refresh_elapsed = 0.0
        _binding_refresh_revision = _binding_revision
        _binding_refresh_device = current_device
        _refresh_quick_action_bindings()
        if dialogue.visible:
            var next_dialogue_hint := _dialogue_binding_hint()
            if dialogue_hint.text != next_dialogue_hint:
                dialogue_hint.text = next_dialogue_hint
                dialogue_hint.tooltip_text = next_dialogue_hint
    _sync_overlay_visibility_and_focus(delta)
    _refresh_player_vitals_hud(delta)
    _refresh_boss_and_pinned_hud(delta)
    _refresh_location_and_toast(delta, need_bindings)


func _sync_overlay_visibility_and_focus(delta: float) -> void:
    modal_shade.visible = not String(level.active_overlay).is_empty()
    var hud_visible := not modal_shade.visible
    hud_card.visible = hud_visible
    location_rule.visible = hud_visible
    location.visible = hud_visible
    currency.visible = hud_visible
    currency_emblem.visible = hud_visible
    mechanism_status.visible = hud_visible
    if not hud_visible:
        if is_instance_valid(area_banner):
            area_banner.visible = false
        if is_instance_valid(boss_intro_banner):
            boss_intro_banner.visible = false
        if is_instance_valid(boss_bar_trail):
            boss_bar_trail.visible = false
        if is_instance_valid(boss_bar_chrome):
            boss_bar_chrome.visible = false
    INTERFACE_HUD.layout_populated_tactical_cards(self)
    for button in quick_actions:
        button.visible = hud_visible
    if applied_player != level.player:
        _apply_accessibility()
    if last_overlay != String(level.active_overlay):
        var previous_overlay := last_overlay
        last_overlay = String(level.active_overlay)
        LEVEL_HUD.tick_win_label(level, 0.0)
        if last_overlay == "build":
            if level.has_method("_play_sfx"):
                level._play_sfx("ui_inventory_open", -3.0)
            refresh_build()
            _focus_overlay(last_overlay)
        elif last_overlay == "settings":
            INTERFACE_BUILD_REFRESH.refresh_save_slots(self)
            _focus_overlay(last_overlay)
        elif last_overlay in ["backpack", "map", "dialogue"]:
            _focus_overlay(last_overlay)
        elif last_overlay == "":
            INTERFACE_HUD.mark_overlay_quick_action_recent(self, previous_overlay)
            var focused := get_viewport().gui_get_focus_owner()
            if focused != null:
                focused.release_focus()
    if build_panel.visible and last_overlay != "build":
        build_panel.visible = false
    build_refresh_elapsed += delta
    if build_panel.visible and build_refresh_elapsed >= 0.4:
        build_refresh_elapsed = 0.0
        if _build_panel_signature() != last_build_signature:
            refresh_build()
    if settings.visible:
        refresh_settings_selection()
    if settings.visible and level.audio_director != null:
        for key in settings_sliders:
            settings_sliders[key].set_value_no_signal(level.audio_director.get_user_volume(key))


func _refresh_player_vitals_hud(delta: float) -> void:
    var player: Node = level.player
    if player == null:
        return
    var hp: int = int(player.hp)
    var max_hp: int = int(player.max_hp)
    if hp != _last_hud_hp or max_hp != _last_hud_max_hp:
        _last_hud_hp = hp
        _last_hud_max_hp = max_hp
        hearts.text = "%d / %d" % [hp, max_hp]
        hearts.modulate = RED if hp <= 1 else IVORY
    if health_glyphs.has_method("sync_health"):
        health_glyphs.sync_health(hp, max_hp)
    elif health_glyphs.hp != maxi(0, hp) or health_glyphs.maximum != maxi(1, max_hp):
        health_glyphs.hp = maxi(0, hp)
        health_glyphs.maximum = maxi(1, max_hp)
        health_glyphs.queue_redraw()
    if health_glyphs.has_method("tick_motion") and hud_card.visible:
        health_glyphs.tick_motion(delta)
    var energy: int = int(player.energy)
    var max_energy: int = int(player.max_energy)
    if energy != _last_hud_energy or max_energy != _last_hud_max_energy:
        _last_hud_energy = energy
        _last_hud_max_energy = max_energy
        thread_bar.max_value = max_energy
        thread_bar.value = energy
        energy_status.text = "%d / %d" % [energy, max_energy]
    INTERFACE_HUD.refresh_thread_thresholds(self, player)
    if thread_thresholds.has_method("tick_motion") and hud_card.visible:
        thread_thresholds.tick_motion(delta)
    _refresh_combat_status(player)
    var crest_id := String(hud_crest.get_meta("crest_id", "crimson")) if is_instance_valid(hud_crest) else "crimson"
    if is_instance_valid(hud_backing) and hud_backing.has_method("sync_spool"):
        hud_backing.sync_spool(energy, max_energy, crest_id)
    if is_instance_valid(hud_backing) and hud_backing.has_method("tick_motion") and hud_card.visible:
        hud_backing.tick_motion(delta)
    INTERFACE_HUD.apply_compact_hud(self, INTERFACE_HUD.compact_hud_enabled(self), delta)
    INTERFACE_HUD.refresh_hud_occlusion(self, delta)


func _danger_caption_panel() -> Control:
    var node := get_node_or_null("DangerCaptionPanel")
    return node as Control if node is Control and is_instance_valid(node) else null


func _is_boss_trial_active() -> bool:
    if level != null and is_instance_valid(level) and "boss_trial_mode" in level and bool(level.boss_trial_mode):
        return true
    var tree := get_tree()
    return tree != null and tree.root != null and tree.root.get_node_or_null("BossRush") != null


func _dismiss_area_banner() -> void:
    if is_instance_valid(toast) and not _area_banner_title_text.is_empty() and toast.text == _area_banner_title_text:
        toast_age = maxf(toast_age, 5.5)
    _area_banner_pending = false
    _area_banner_active = false
    _area_banner_elapsed = 0.0
    if is_instance_valid(area_banner):
        area_banner.visible = false
        area_banner.modulate.a = 1.0
        area_banner.position.y = AREA_BANNER_BASE_Y


func show_area_banner(title_text: String, subtitle_text: String = "") -> void:
    var clean_title := title_text.strip_edges()
    if clean_title.is_empty() or not is_instance_valid(area_banner) or _is_boss_trial_active():
        _dismiss_area_banner()
        return
    _area_banner_title_text = clean_title
    _area_banner_subtitle_text = subtitle_text.strip_edges()
    if is_instance_valid(area_banner_title):
        area_banner_title.text = _area_banner_title_text
    if is_instance_valid(area_banner_subtitle):
        area_banner_subtitle.text = _area_banner_subtitle_text
    _area_banner_pending = true
    _area_banner_active = false
    _area_banner_elapsed = 0.0
    if _area_banner_can_run() and not _boss_intro_active and not (is_instance_valid(boss_intro_banner) and boss_intro_banner.visible):
        _area_banner_pending = false
        _area_banner_active = true
        var danger_panel := _danger_caption_panel()
        var danger_visible := danger_panel != null and danger_panel.visible
        area_banner.visible = not danger_visible
        area_banner.modulate.a = 0.0
        area_banner.position.y = AREA_BANNER_BASE_Y + (8.0 if MOTION.enabled else 0.0)
    else:
        area_banner.visible = false


func area_banner_phase() -> String:
    if _area_banner_pending:
        return "pending"
    if not _area_banner_active:
        return "idle"
    if _area_banner_elapsed < AREA_BANNER_FADE_IN:
        return "fade_in"
    if _area_banner_elapsed < AREA_BANNER_FADE_IN + AREA_BANNER_HOLD:
        return "hold"
    return "fade_out"


func _area_banner_can_run() -> bool:
    if not visible or level == null or not is_instance_valid(level):
        return false
    if _is_boss_trial_active():
        return false
    if level.get_node_or_null("TitleCard") != null:
        return false
    if "world_loading" in level and bool(level.world_loading):
        return false
    if not String(level.active_overlay).is_empty():
        return false
    return true


func _refresh_area_banner(delta: float) -> void:
    if area_banner == null or not is_instance_valid(area_banner):
        return
    if _is_boss_trial_active() or _boss_intro_active or (is_instance_valid(boss_intro_banner) and boss_intro_banner.visible):
        _dismiss_area_banner()
        return
    if not _area_banner_can_run():
        area_banner.visible = false
        return
    if _area_banner_pending:
        _area_banner_pending = false
        _area_banner_active = true
        _area_banner_elapsed = 0.0
    if not _area_banner_active:
        area_banner.visible = false
        return
    var step := maxf(delta, 0.0) if is_finite(delta) else 0.0
    _area_banner_elapsed += step
    var total := AREA_BANNER_FADE_IN + AREA_BANNER_HOLD + AREA_BANNER_FADE_OUT
    if _area_banner_elapsed >= total:
        _area_banner_active = false
        area_banner.visible = false
        area_banner.modulate.a = 1.0
        area_banner.position.y = AREA_BANNER_BASE_Y
        if is_instance_valid(toast) and toast.text == _area_banner_title_text:
            toast_age = maxf(toast_age, 5.5)
        return
    var danger_panel := _danger_caption_panel()
    var danger_visible := danger_panel != null and danger_panel.visible
    var win_lbl: Label = level.get("win_label") as Label if level != null and "win_label" in level else null
    var win_visible := is_instance_valid(win_lbl) and win_lbl.visible and win_lbl.modulate.a > 0.01
    if danger_visible or win_visible:
        area_banner.visible = false
        return
    area_banner.visible = true
    var alpha := 1.0
    var y_offset := 0.0
    if _area_banner_elapsed < AREA_BANNER_FADE_IN:
        var t := clampf(_area_banner_elapsed / AREA_BANNER_FADE_IN, 0.0, 1.0)
        var ease_out := 1.0 - pow(1.0 - t, 3.0)
        alpha = ease_out
        if MOTION.enabled:
            y_offset = (1.0 - ease_out) * 8.0
    elif _area_banner_elapsed > AREA_BANNER_FADE_IN + AREA_BANNER_HOLD:
        var t := clampf((_area_banner_elapsed - AREA_BANNER_FADE_IN - AREA_BANNER_HOLD) / AREA_BANNER_FADE_OUT, 0.0, 1.0)
        alpha = 1.0 - t
        if MOTION.enabled:
            y_offset = -4.0 * t
    area_banner.modulate.a = alpha
    area_banner.position.y = AREA_BANNER_BASE_Y + y_offset


func _refresh_currency_hud(delta: float) -> void:
    var current_currency := int(level.currency_count)
    if not _currency_initialized:
        _currency_initialized = true
        _last_hud_currency = current_currency
        _currency_from = current_currency
        _currency_to = current_currency
        _currency_roll_elapsed = CURRENCY_ROLL_SECONDS
        currency.text = str(current_currency)
        currency.add_theme_color_override("font_color", GOLD)
        return
    var step := maxf(delta, 0.0) if is_finite(delta) else 0.0
    if current_currency != _last_hud_currency:
        var displayed := _currency_to
        if _currency_roll_elapsed < CURRENCY_ROLL_SECONDS:
            var prev_t := clampf(_currency_roll_elapsed / CURRENCY_ROLL_SECONDS, 0.0, 1.0)
            displayed = int(round(lerpf(float(_currency_from), float(_currency_to), prev_t)))
        _last_hud_currency = current_currency
        if MOTION.enabled and step > 0.0:
            _currency_from = displayed
            _currency_to = current_currency
            _currency_roll_elapsed = 0.0
        else:
            _currency_from = current_currency
            _currency_to = current_currency
            _currency_roll_elapsed = CURRENCY_ROLL_SECONDS
            currency.text = str(current_currency)
            currency.add_theme_color_override("font_color", GOLD)
            return
    if _currency_roll_elapsed < CURRENCY_ROLL_SECONDS:
        if not MOTION.enabled:
            _currency_roll_elapsed = CURRENCY_ROLL_SECONDS
            currency.text = str(_currency_to)
            currency.add_theme_color_override("font_color", GOLD)
            return
        _currency_roll_elapsed = minf(CURRENCY_ROLL_SECONDS, _currency_roll_elapsed + step)
        var t := clampf(_currency_roll_elapsed / CURRENCY_ROLL_SECONDS, 0.0, 1.0)
        var shown := _currency_to if t >= 1.0 else int(round(lerpf(float(_currency_from), float(_currency_to), t)))
        var next_text := str(shown)
        if currency.text != next_text:
            currency.text = next_text
        var flash_target := IVORY if _currency_to >= _currency_from else RED
        var tint := GOLD if t >= 1.0 else GOLD.lerp(flash_target, (1.0 - t) * (1.0 if _currency_to >= _currency_from else 0.55))
        if currency.get_theme_color("font_color") != tint:
            currency.add_theme_color_override("font_color", tint)


func _player_hud_rect() -> Rect2:
    if level.active_overlay != "":
        return Rect2()
    var actor := level.get("player") as Node2D
    if not is_instance_valid(actor) or not actor.is_inside_tree():
        return Rect2()
    var local := get_global_transform_with_canvas().affine_inverse() * actor.get_global_transform_with_canvas()
    return local * HUD_OCCLUSION.PLAYER_CLEARANCE


func _compute_toast_y(body: Rect2) -> float:
    var next_y := TOAST_BASE_Y
    var tree := get_tree()
    if tree != null and tree.root != null:
        var rush := tree.root.get_node_or_null("BossRush")
        if rush != null:
            var rush_clock: Control = rush.get("label") as Control if "label" in rush else null
            var rush_quit: Control = rush.get("quit_hint") as Control if "quit_hint" in rush else null
            var screen_bottom := 0.0
            if is_instance_valid(rush_clock) and rush_clock.visible:
                screen_bottom = maxf(screen_bottom, rush_clock.offset_bottom)
            if is_instance_valid(rush_quit) and rush_quit.visible:
                screen_bottom = maxf(screen_bottom, rush_quit.offset_bottom)
            if screen_bottom > 0.0:
                var inv_scale := 1.0 / maxf(scale.y, 0.001)
                next_y = maxf(next_y, (screen_bottom - position.y) * inv_scale + 8.0)
    var danger_panel := _danger_caption_panel()
    if danger_panel != null and danger_panel.visible:
        var danger_h := maxf(danger_panel.size.y, danger_panel.get_combined_minimum_size().y)
        next_y = maxf(next_y, danger_panel.position.y + danger_h + 8.0)
    if is_instance_valid(area_banner) and area_banner.visible:
        var area_bottom := maxf(AREA_BANNER_BASE_Y, area_banner.position.y) + area_banner.size.y
        next_y = maxf(next_y, maxf(TOAST_UNDER_BANNER_Y, area_bottom + 8.0))
    if level != null and is_instance_valid(level) and "win_label" in level:
        var win_lbl := level.win_label as Label
        if is_instance_valid(win_lbl) and win_lbl.visible and win_lbl.modulate.a > 0.01:
            var backing := win_lbl.get_meta("win_backing") as Control if win_lbl.has_meta("win_backing") else null
            var win_bottom := win_lbl.position.y + maxf(win_lbl.size.y, win_lbl.get_combined_minimum_size().y)
            if is_instance_valid(backing) and backing.visible:
                win_bottom = maxf(win_bottom, backing.position.y + backing.size.y)
            next_y = maxf(next_y, win_bottom + 8.0)
    if is_instance_valid(boss_intro_banner) and boss_intro_banner.visible:
        var intro_bottom := maxf(BOSS_INTRO_BASE_Y, boss_intro_banner.position.y) + boss_intro_banner.size.y
        next_y = maxf(next_y, intro_bottom + 8.0)
    # A rising camera can put the hood behind a reward under the region
    # banner. Use a fixed lower row so the text never tracks a jump.
    if toast.visible and toast_age < 5.5 and next_y < TOAST_LOWER_Y and body.has_area():
        # Keep the lower row through the apex. Moving the text back under
        # the feet while the camera catches up makes it cross the player twice.
        var upper_band := Rect2(toast.position.x, 0.0, toast.size.x, next_y + toast.size.y)
        var lower := Rect2(Vector2(toast.position.x, TOAST_LOWER_Y), toast.size)
        # Leave a little extra space before switching back at the edge.
        var margin := 22.0 if toast.position.y == TOAST_LOWER_Y else 6.0
        if upper_band.intersects(body.grow(margin)) and not lower.intersects(body.grow(6.0)):
            return TOAST_LOWER_Y
    return next_y


func remember_interaction_prompt(area: Area2D) -> void:
    _prompted_interactable = area
    _interaction_prompt_frame = Engine.get_process_frames()


func previous_interaction_prompt() -> Area2D:
    if _interaction_prompt_frame == Engine.get_process_frames() - 1 and is_instance_valid(_prompted_interactable):
        return _prompted_interactable
    return null


func has_active_feedback() -> bool:
    return toast_age < 5.5 and not toast.text.is_empty() and toast.text != opening_lesson_text \
        and toast.text != interaction_lesson.get("text", "")


func _retire_stale_interaction_lesson() -> void:
    if interaction_lesson.is_empty():
        return
    if toast.text != interaction_lesson.text or toast_age >= 5.5:
        interaction_lesson.clear()
        return
    if bool(accessibility.get("tutorial_hints", true)) and not (is_instance_valid(level.world_passage) and level.world_passage.active):
        var target: Area2D = level.LEVEL_INTERACTION.cached_interaction_target(level)
        if target != null and target.get_instance_id() == interaction_lesson.target and _short_binding("interact") == interaction_lesson.binding:
            return
    interaction_lesson.clear()
    toast.text = ""
    last_toast = ""
    toast_age = 5.5


func _refresh_location_and_toast(delta: float, bindings_changed: bool = true) -> void:
    _retire_stale_interaction_lesson()
    var is_world: bool = "world_mode" in level and level.world_mode
    var teaching_room: bool = FIRST_COURT.hud_active(level) if is_world \
        else bool(level.config.get("first_journey_teaching", false)) and level.current_room_id in FIRST_COURT.ROOMS
    tutorial_hint.visible = bool(accessibility.get("tutorial_hints", true)) and level.active_overlay == "" and not teaching_room
    if tutorial_hint.visible and (bindings_changed or tutorial_hint.text.is_empty()):
        var next_tutorial := "%s 跳跃   /   %s 普攻   /   %s 治疗" % [_short_binding("jump"), _short_binding("attack"), _short_binding("heal")]
        if tutorial_hint.text != next_tutorial:
            tutorial_hint.text = next_tutorial
    INTERFACE_HUD.refresh_tutorial_hint_fade(self, delta)
    _refresh_currency_hud(delta)
    var room: Dictionary = level._map_room_by_id(level.current_room_id)
    var next_loc := String(room.get("name", room.get("label", level.config.get("chapter_name", "绯线巡礼"))))
    if room.has("survey_extensions") and is_instance_valid(level.player):
        var section := preload("res://scripts/pilgrimage_cartography.gd").segment_index(room, level.player.global_position)
        if section >= 0:
            next_loc = String(room.survey_extensions[section])
        elif room.survey_extensions.has(location.text) and not level._room_contains_position(room, level.player.global_position):
            # A jump beyond the visit rectangles is not a return downstairs.
            next_loc = location.text
    if location.text != next_loc:
        location.text = next_loc
    _refresh_area_banner(delta)
    var body := _player_hud_rect()
    var title_alpha := HUD_OCCLUSION.title_alpha(location_rule.get_rect(), body)
    location.modulate.a = title_alpha
    location_rule.modulate.a = title_alpha
    if is_instance_valid(area_banner) and area_banner.visible:
        # Combine with the banner's own entrance/exit without resetting it.
        area_banner.modulate.a *= HUD_OCCLUSION.title_alpha(area_banner.get_rect(), body)
    toast_age += delta
    if toast.text != last_toast:
        last_toast = toast.text
        toast_age = 0
    var suppress_arrival_toast := (_area_banner_active or _area_banner_pending) and not _area_banner_title_text.is_empty() and toast.text == _area_banner_title_text
    toast.visible = not toast.text.is_empty() and not suppress_arrival_toast
    toast.position.y = _compute_toast_y(body)
    toast.modulate.a = clampf(5.5 - toast_age, 0, 1)
    # Interaction is shown at the object by WorldWayfinding.
    prompt.visible = false
    if not prompt.text.is_empty():
        prompt.text = ""


func _boss_movement_label(actor: Node) -> String:
    var kind := String(actor.get("kind")) if "kind" in actor else ""
    if kind == "silent_crown_core":
        match int(actor.battle_phase):
            3: return "第三乐章"
            2: return "第二乐章"
            _: return "第一乐章"
    return "第二乐章" if int(actor.battle_phase) == 2 else "第一乐章"


func _boss_phase_threshold(actor: Node) -> float:
    if actor != null and "ai_profile" in actor and actor.ai_profile is Dictionary:
        var raw: Variant = actor.ai_profile.get("phase_threshold", 0.55)
        if typeof(raw) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(raw)):
            return clampf(float(raw), 0.05, 0.95)
    return 0.55


func _boss_phase_marks(actor: Node) -> PackedFloat32Array:
    var second := _boss_phase_threshold(actor)
    var kind: Variant = actor.get("kind")
    if kind == "silent_crown_core" and "ai_profile" in actor and actor.ai_profile is Dictionary:
        var third: Variant = actor.ai_profile.get("phase_three_threshold", 0.0)
        if (third is int or third is float) and is_finite(float(third)) and float(third) > 0.0 and float(third) < second:
            return PackedFloat32Array([float(third), second])
    return PackedFloat32Array([second])


func _refresh_boss_intro(delta: float, show_boss: bool, actor: Node, movement: String) -> void:
    if not is_instance_valid(boss_intro_banner):
        return
    if not show_boss:
        boss_intro_banner.visible = false
        if actor == null or not is_instance_valid(actor) or level.demo_complete:
            _boss_intro_active = false
            _boss_intro_actor_id = 0
        return
    var actor_id := actor.get_instance_id()
    if actor_id == _boss_intro_actor_id and not _boss_intro_active:
        boss_intro_banner.visible = false
        return
    var ritual := RITUAL_SETPIECES.find_controller(level)
    if is_instance_valid(ritual) and ritual.is_visible_in_tree() and ritual.boss_calligraphy_active:
        # The ritual already introduces this actor; do not stack or replay the fallback.
        _boss_intro_actor_id = actor_id
        _boss_intro_active = false
        _dismiss_area_banner()
        boss_intro_banner.visible = false
        return
    if actor_id != _boss_intro_actor_id:
        _boss_intro_actor_id = actor_id
        _boss_intro_active = true
        _boss_intro_elapsed = 0.0
        _dismiss_area_banner()
        if is_instance_valid(boss_intro_title):
            boss_intro_title.text = String(level._boss_display_name(level.config.get("boss", {})))
        if is_instance_valid(boss_intro_subtitle):
            boss_intro_subtitle.text = "守门者" + "  ·  " + movement
    var step := maxf(delta, 0.0) if is_finite(delta) else 0.0
    _boss_intro_elapsed += step
    var total := BOSS_INTRO_FADE_IN + BOSS_INTRO_HOLD + BOSS_INTRO_FADE_OUT
    if _boss_intro_elapsed >= total:
        _boss_intro_active = false
        boss_intro_banner.visible = false
        boss_intro_banner.modulate.a = 1.0
        boss_intro_banner.position.y = BOSS_INTRO_BASE_Y
        return
    boss_intro_banner.visible = true
    var alpha := 1.0
    var y_offset := 0.0
    if _boss_intro_elapsed < BOSS_INTRO_FADE_IN:
        var t := clampf(_boss_intro_elapsed / BOSS_INTRO_FADE_IN, 0.0, 1.0)
        var ease_out := 1.0 - pow(1.0 - t, 3.0)
        alpha = ease_out
        if MOTION.enabled:
            y_offset = (1.0 - ease_out) * -8.0
    elif _boss_intro_elapsed > BOSS_INTRO_FADE_IN + BOSS_INTRO_HOLD:
        var t := clampf((_boss_intro_elapsed - BOSS_INTRO_FADE_IN - BOSS_INTRO_HOLD) / BOSS_INTRO_FADE_OUT, 0.0, 1.0)
        alpha = 1.0 - t
        if MOTION.enabled:
            y_offset = 14.0 * t
    var intro_base_y := BOSS_INTRO_BASE_Y
    var danger_panel := _danger_caption_panel()
    if danger_panel != null and danger_panel.visible:
        var danger_h := maxf(danger_panel.size.y, danger_panel.get_combined_minimum_size().y)
        intro_base_y = maxf(intro_base_y, danger_panel.position.y + danger_h + 8.0)
    boss_intro_banner.modulate.a = alpha
    boss_intro_banner.position.y = intro_base_y + y_offset


func _refresh_boss_and_pinned_hud(delta: float = 0.0) -> void:
    var actor: Node = level.boss_actor if is_instance_valid(level.boss_actor) else null
    var show_boss: bool = actor != null and is_instance_valid(actor) and not level.demo_complete and level.active_overlay == ""
    boss_name.visible = show_boss
    boss_bar.visible = show_boss
    if is_instance_valid(boss_bar_trail):
        boss_bar_trail.visible = show_boss
    if is_instance_valid(boss_bar_chrome):
        boss_bar_chrome.visible = show_boss
    if show_boss:
        var actor_id := actor.get_instance_id()
        var actor_kind := String(actor.get("kind")) if "kind" in actor else ""
        var hp_ratio := clampf(float(actor.hp) / maxf(1.0, float(actor.max_hp)), 0.0, 1.0)
        var movement := _boss_movement_label(actor)
        var phase_marks := _boss_phase_marks(actor)
        _refresh_boss_intro(delta, true, actor, movement)
        var boss_sig := [actor_id, actor_kind, int(actor.battle_phase), int(actor.hp), int(actor.max_hp), phase_marks]
        if boss_sig != _last_boss_sig:
            _last_boss_sig = boss_sig
            var next_boss: String = String(level._boss_display_name(level.config.get("boss", {}))) + "  ·  " + movement
            if boss_name.text != next_boss:
                boss_name.text = next_boss
            boss_bar.max_value = actor.max_hp
            boss_bar.value = actor.hp
            if is_instance_valid(boss_bar_chrome):
                boss_bar_chrome.phase_marks = phase_marks
                boss_bar_chrome.hp_ratio = hp_ratio
                boss_bar_chrome.queue_redraw()
        if actor_id != _boss_trail_actor_id:
            _boss_trail_actor_id = actor_id
            _boss_trail_from = hp_ratio
            _boss_trail_target = hp_ratio
            _boss_trail_ratio = hp_ratio
            _boss_trail_timer = 0.0
            _boss_trail_clock = 0.0
            if is_instance_valid(boss_bar_trail):
                boss_bar_trail.hp_ratio = hp_ratio
                boss_bar_trail.trail_ratio = hp_ratio
                boss_bar_trail.queue_redraw()
        elif hp_ratio < _boss_trail_target - 0.0001:
            if MOTION.enabled:
                _boss_trail_from = maxf(_boss_trail_ratio, _boss_trail_target)
                _boss_trail_target = hp_ratio
                _boss_trail_timer = BOSS_TRAIL_SECONDS
                _boss_trail_clock = 0.0
            else:
                _boss_trail_from = hp_ratio
                _boss_trail_target = hp_ratio
                _boss_trail_ratio = hp_ratio
                _boss_trail_timer = 0.0
            if is_instance_valid(boss_bar_trail):
                boss_bar_trail.hp_ratio = hp_ratio
                boss_bar_trail.trail_ratio = _boss_trail_ratio
                boss_bar_trail.queue_redraw()
        elif hp_ratio > _boss_trail_target + 0.0001:
            _boss_trail_from = hp_ratio
            _boss_trail_target = hp_ratio
            _boss_trail_ratio = hp_ratio
            _boss_trail_timer = 0.0
            if is_instance_valid(boss_bar_trail):
                boss_bar_trail.hp_ratio = hp_ratio
                boss_bar_trail.trail_ratio = hp_ratio
                boss_bar_trail.queue_redraw()
        if _boss_trail_timer > 0.0 and is_finite(delta) and delta > 0.0:
            if not MOTION.enabled:
                _boss_trail_ratio = _boss_trail_target
                _boss_trail_timer = 0.0
                if is_instance_valid(boss_bar_trail):
                    boss_bar_trail.hp_ratio = hp_ratio
                    boss_bar_trail.trail_ratio = _boss_trail_ratio
                    boss_bar_trail.queue_redraw()
            else:
                _boss_trail_timer = maxf(0.0, _boss_trail_timer - delta)
                var prog := clampf(1.0 - _boss_trail_timer / BOSS_TRAIL_SECONDS, 0.0, 1.0)
                _boss_trail_ratio = lerpf(_boss_trail_from, _boss_trail_target, prog * prog)
                _boss_trail_clock += delta
                if _boss_trail_timer <= 0.0 or _boss_trail_clock >= BOSS_TRAIL_FRAME_SECONDS:
                    _boss_trail_clock = 0.0
                    if is_instance_valid(boss_bar_trail):
                        boss_bar_trail.hp_ratio = hp_ratio
                        boss_bar_trail.trail_ratio = _boss_trail_ratio
                        boss_bar_trail.queue_redraw()
    else:
        _refresh_boss_intro(delta, false, actor, "")
        if actor == null or not is_instance_valid(actor) or level.demo_complete:
            _boss_trail_actor_id = 0
            _boss_trail_timer = 0.0
    _pinned_scan_elapsed += maxf(delta, 0.0)
    var flags_size: int = level.story_flags.size()
    var pinned_still_active := not _last_pinned_key.is_empty() and bool(level.story_flags.get(_last_pinned_key, false))
    if _pinned_dirty or delta <= 0.0 or flags_size != _last_story_flags_size or not pinned_still_active or _pinned_scan_elapsed >= 0.5:
        _pinned_dirty = false
        _pinned_scan_elapsed = 0.0
        _last_story_flags_size = flags_size
        _last_pinned_key = ""
        _last_pinned_text = ""
        for key in level.story_flags:
            if String(key).begins_with("ui_pin_") and bool(level.story_flags[key]):
                _last_pinned_key = String(key)
                _last_pinned_text = "旅记 · " + level._item_display_name(_last_pinned_key.trim_prefix("ui_pin_"))
                break
    if pinned.text != _last_pinned_text:
        pinned.text = _last_pinned_text

func _visible_inventory_ids() -> Array[String]:
    return INTERFACE_BAG.visible_inventory_ids(self)

func _reconcile_inventory_selection() -> String:
    return INTERFACE_BAG.reconcile_inventory_selection(self)

func move_inventory_selection(delta: int) -> void:
    INTERFACE_BAG.move_inventory_selection(self, delta)

func _audio_save_feedback(saved: Dictionary) -> void:
    if not is_instance_valid(toast):return
    if not saved.get("persisted",true):
        audio_save_toast=String(saved.get("reason","音量尚未保存。"))
        toast.text=audio_save_toast
    elif not audio_save_toast.is_empty():
        if toast.text!=audio_save_toast:
            audio_save_toast=""
            return
        toast.text="音量已保存。"
        audio_save_toast=""
    else:return
    last_toast=toast.text
    toast_age=0.0
    toast.modulate.a=1.0

func refresh_settings_selection() -> void:
    var rows: Array=level.AUDIO_SETTINGS_ROWS
    var saved: Dictionary={"persisted":true,"reason":""}
    if level.audio_director!=null and level.audio_director.has_method("user_volume_save_status"):
        saved=level.audio_director.user_volume_save_status()
    for i in rows.size():
        var key := String(rows[i][0])
        if not settings_labels.has(key):continue
        var selected: bool = i==level._settings_selection_clamped()
        var label_node: Label = settings_labels[key]
        var next_label := ("▶ " if selected else "  ")+String(rows[i][1]).split(" ")[0]+(" *" if not saved.get("persisted",true) else "")
        if label_node.text != next_label:
            label_node.text = next_label
        var next_tip := String(saved.get("reason",""))
        if label_node.tooltip_text != next_tip:
            label_node.tooltip_text = next_tip
        var next_color: Color = GOLD if selected else IVORY
        if label_node.get_theme_color("font_color") != next_color:
            label_node.add_theme_color_override("font_color", next_color)

func _binding_name(event: InputEvent) -> String:
    return PROMPT_BINDINGS.binding_label(event)

func _short_binding(action: String) -> String:
    return PROMPT_BINDINGS.action_label(action)

func invalidate_binding_cache() -> void:
    _binding_revision += 1
    _binding_refresh_elapsed = 1.0

## The list is walked with the remappable up/down actions, so the footer names
## whatever they are bound to now instead of the default keys.
func _refresh_bag_footer_hint() -> void:
    if bag_footer_hint==null:return
    var next_text := "%s/%s 查看  ·  %s 返回" % [_short_binding("aim_up"),_short_binding("aim_down"),_short_binding("close_overlay")]
    if bag_footer_hint.text != next_text:
        bag_footer_hint.text = next_text

func _refresh_build_footer_hint() -> void:
    if build_footer_hint==null:return
    var next_text := "%s %s  ·  %s %s" % [_short_binding("ui_accept"),"操作",_short_binding("close_overlay"),"返回"]
    if build_footer_hint.text != next_text:
        build_footer_hint.text = next_text

func _refresh_quick_action_bindings() -> void:
    _refresh_bag_footer_hint()
    _refresh_build_footer_hint()
    var actions := ["build_menu", "inventory", "map", "audio_settings"]
    var titles := ["构筑", "行囊", "地图", "设置"]
    for index in mini(quick_actions.size(), actions.size()):
        var hint := _short_binding(actions[index])
        var next_label := ""
        if actions[index] == "audio_settings" and hint.begins_with("键盘 "):
            hint = _short_binding("inventory") + "→"
            next_label = hint + titles[index]
        else:
            next_label = hint + " " + titles[index]
        if quick_actions[index].text != next_label:
            quick_actions[index].text = next_label
        quick_actions[index].text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
        if quick_actions[index].tooltip_text != next_label:
            quick_actions[index].tooltip_text = next_label

func _dialogue_binding_hint() -> String:
    var action := "继续查看 / 记入旅记" if is_instance_valid(dialogue_area) and String(dialogue_area.get_meta("kind",""))=="history" else "继续"
    return "%s %s\n%s 离开" % [_short_binding("interact"),action,_short_binding("close_overlay")]

func _build_panel_signature() -> String:
    if level == null: return ""
    var system: Variant = level.call("get_build_system") if level.has_method("get_build_system") else null
    var sys_sig: Variant = system.call("hud_state_signature") if system is Object and system.has_method("hud_state_signature") else hash(system.get("state")) if system is Object else 0
    var at_shrine := bool(level.call("is_near_shrine")) if level.has_method("is_near_shrine") else false
    var artisan := String(level.call("near_artisan_id")) if level.has_method("near_artisan_id") else ""
    var flags: Variant = level.get("story_flags")
    var counts: Variant = level.get("inventory_counts")
    var practiced := 0
    if flags is Dictionary:
        for key in flags:
            if String(key).begins_with("skill_practiced_") and bool(flags[key]): practiced += 1
    var counts_sig := hash(counts) if counts is Dictionary else 0
    var wallet := int(level.get("currency_count")) if "currency_count" in level else 0
    return "%s|%s|%s|%d|%d|%d|%s|%s|%d" % [str(sys_sig), str(at_shrine), artisan, wallet, practiced, counts_sig, build_category, build_family, build_assign_slot]

func _combat_snapshot() -> Dictionary:
    var system: Variant=level.call("get_build_system") if level!=null and level.has_method("get_build_system") else null
    if system is Object and system.has_method("hud_state_signature"):
        var sig: Array = system.call("hud_state_signature")
        sig.push_front(system.get_instance_id())
        if combat_snapshot.is_empty() or sig != combat_snapshot_sig:
            combat_snapshot = _build_snapshot()
            combat_snapshot_sig = sig
        return combat_snapshot
    var source: Variant=system.get("state") if system is Object else null
    if not source is Dictionary:return _build_snapshot()
    var key:=hash([system.get_instance_id(),source])
    if combat_snapshot.is_empty() or key!=combat_snapshot_key:
        combat_snapshot=_build_snapshot()
        combat_snapshot_key=key
    return combat_snapshot

func _refresh_combat_status(player: Node) -> void:
    INTERFACE_HUD.refresh_combat_status(self, player)


func _refresh_journal() -> void:
    INTERFACE_JOURNAL.refresh_journal(self)
    INTERFACE_BAG.refresh_journal_badges(self)

func _journal_presentation(entry: Dictionary) -> Dictionary:
    return INTERFACE_JOURNAL.journal_presentation(self, entry)

func _show_journal_record(entry: Dictionary) -> void:
    INTERFACE_JOURNAL.show_journal_record(self, entry)

func _bind_virtual_keyboard_tree(node: Node) -> void:
    if not is_instance_valid(node):
        return
    if node is LineEdit or node is TextEdit:
        _bind_virtual_keyboard_control(node)
    if not node.child_entered_tree.is_connected(_bind_virtual_keyboard_tree):
        node.child_entered_tree.connect(_bind_virtual_keyboard_tree)
    for child in node.get_children():
        _bind_virtual_keyboard_tree(child)

func _bind_virtual_keyboard_control(control: Control) -> void:
    if control.has_meta("virtual_keyboard_bound"):
        return
    control.set_meta("virtual_keyboard_bound", true)
    var ref: WeakRef = weakref(control)
    control.focus_entered.connect(func():
        if not DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
            return
        var target := ref.get_ref() as Control
        if not is_instance_valid(target):
            return
        if target is LineEdit:
            DisplayServer.virtual_keyboard_show(target.text, Rect2(), DisplayServer.KEYBOARD_TYPE_DEFAULT, target.max_length, target.caret_column, target.caret_column)
        elif target is TextEdit:
            DisplayServer.virtual_keyboard_show(target.text, Rect2(), DisplayServer.KEYBOARD_TYPE_MULTILINE))
    control.focus_exited.connect(func():
        if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
            DisplayServer.virtual_keyboard_hide())

func exit_text_entry_focus() -> bool:
    var vp := get_viewport()
    var focused := vp.gui_get_focus_owner() if vp != null else null
    if focused is LineEdit or focused is TextEdit:
        focused.release_focus()
        if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
            DisplayServer.virtual_keyboard_hide()
        var active := String(level.active_overlay) if is_instance_valid(level) and "active_overlay" in level else ""
        if active == "build" and is_instance_valid(build_panel):
            var first: Control = equipment_filter.first_enabled(build_grid) if build_grid != null else null
            if is_instance_valid(first) and _is_navigable_focus(first):
                first.grab_focus()
                return true
            for tab in build_tabs:
                if _is_navigable_focus(tab):
                    tab.grab_focus()
                    return true
        elif active == "backpack" and is_instance_valid(bag):
            if bag_grid != null and bag_grid.get_child_count() > 0:
                var idx := clampi(journal_selection, 0, bag_grid.get_child_count() - 1) if bag_category == "旅记" else 0
                var target := bag_grid.get_child(idx) as Control
                if is_instance_valid(target) and _is_navigable_focus(target):
                    target.grab_focus()
                    return true
            for tab in bag_tabs:
                if _is_navigable_focus(tab):
                    tab.grab_focus()
                    return true
        if not active.is_empty():
            for ctrl in INTERFACE_SETTINGS.overlay_controls(self, active):
                if not (ctrl is LineEdit or ctrl is TextEdit):
                    ctrl.grab_focus()
                    return true
        return true
    for reference in text_entry_windows.duplicate():
        var window := reference.get_ref() as Window
        if not is_instance_valid(window):
            text_entry_windows.erase(reference)
            continue
        if not window.visible:
            continue
        var win_focus := window.gui_get_focus_owner()
        if win_focus is LineEdit or win_focus is TextEdit:
            win_focus.release_focus()
            if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
                DisplayServer.virtual_keyboard_hide()
            if window is AcceptDialog:
                var ok_btn: Button = window.get_ok_button()
                if is_instance_valid(ok_btn) and ok_btn.is_visible_in_tree():
                    ok_btn.grab_focus()
            return true
    return false

func register_text_entry_window(window: Window) -> void:
    INTERFACE_JOURNAL.register_text_entry_window(self, window)
    if not is_instance_valid(window):
        return
    _bind_virtual_keyboard_tree(window)

func _registered_window_visibility(reference: WeakRef) -> void:
    INTERFACE_JOURNAL.registered_window_visibility(self, reference)
    var window := reference.get_ref() as Window
    if (not is_instance_valid(window) or not window.visible) and DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
        DisplayServer.virtual_keyboard_hide()

func has_modal_window() -> bool:
    return INTERFACE_JOURNAL.has_modal_window(self)

func is_text_entry_focused() -> bool:
    return INTERFACE_JOURNAL.is_text_entry_focused(self)


func _journal_preference_result(result: Dictionary) -> void:
    INTERFACE_JOURNAL.journal_preference_result(self, result)

func _toggle_journal_read() -> void:
    INTERFACE_JOURNAL.toggle_journal_read(self)

func _toggle_journal_star() -> void:
    INTERFACE_JOURNAL.toggle_journal_star(self)

func _journal_batch_available() -> bool:
    return INTERFACE_JOURNAL.journal_batch_available(self)

func _journal_batch_documents() -> Array:
    return INTERFACE_JOURNAL.journal_batch_documents(self)

func _open_journal_sources() -> void:
    INTERFACE_JOURNAL.open_journal_sources(self)

func _open_journal_batch() -> void:
    INTERFACE_JOURNAL.open_journal_batch(self)

func _remember_journal_scroll(force: bool=false) -> void:
    INTERFACE_JOURNAL.remember_journal_scroll(self, force)

func _journal_bag_visibility_changed() -> void:
    INTERFACE_JOURNAL.journal_bag_visibility_changed(self)

func _restore_journal_scroll(key: String, text: String, offset: float, generation: int = -1) -> void:
    INTERFACE_JOURNAL.restore_journal_scroll(self, key, text, offset, generation)

func _apply_journal_scroll(key: String, text: String, offset: float, request_generation: int) -> void:
    INTERFACE_JOURNAL.apply_journal_scroll(self, key, text, offset, request_generation)

func _scroll_journal(step: int) -> void:
    INTERFACE_JOURNAL.scroll_journal(self, step)

func _ending_status_label(entry: Dictionary) -> String:
    return INTERFACE_HUD.ending_status_label(self, entry)

func _hud_groups() -> Dictionary:
    return INTERFACE_HUD.hud_groups(self)

## The player, enemies and their attacks take priority over HUD chrome: a group
## with any of them behind it on screen fades until the space is clear again.

## U03: the thread meter itself says whether a heal and the active thread art
## are affordable. Dormant or empty active skill slots draw no cost mark.


func _skill_readiness(item: Dictionary, remaining: float, active: bool) -> Dictionary:
    return INTERFACE_HUD.skill_readiness(self, item, remaining, active)

func _refresh_tactical_cards(snapshot: Dictionary, build_state: Dictionary, system: Variant) -> void:
    INTERFACE_HUD.refresh_tactical_cards(self, snapshot, build_state, system)

func _sync_reading_session() -> void:
    if not is_instance_valid(level):
        return
    var path: Variant = level.get("world_save_path")
    var save_path := String(path) if path is String else "session"
    var expected := READING_SESSION.scope(save_path)
    if reading_session_scope == expected and reading_session_host != null and reading_session_host.get_ref() == level:
        return
    var memory := READING_SESSION.acquire(level, save_path)
    journal_reading = memory.journal
    dialogue_reading = memory.dialogue
    reading_session_scope = expected
    reading_session_host = weakref(level)
    reading_session_generation += 1
    # Deferred restores from a former slot must not apply to its replacement.
    journal_reading_key = ""
    journal_reading_text = ""
    journal_restore_pending = false
    dialogue_reading_key = ""

func _bridge_dialog_focus(node: Node) -> void:
    # Map, recall and new-journey dialogs live under the level, not this shell.
    if node is AcceptDialog and (is_ancestor_of(node) or (level is Node and is_instance_valid(level) and level.is_ancestor_of(node))):
        DIALOG_FOCUS.install(node)
        # Every dialog is modal for polled page shortcuts, including the frame
        # it closes in, so joypad B (back) cancels only the dialog.
        register_text_entry_window(node)
    elif node is PopupMenu and (is_ancestor_of(node) or (level is Node and is_instance_valid(level) and level.is_ancestor_of(node))):
        # B/Escape closing a dropdown must not also close the page behind it.
        register_text_entry_window(node)

func _exit_tree() -> void:
    if get_tree().node_added.is_connected(_bridge_dialog_focus):get_tree().node_added.disconnect(_bridge_dialog_focus)
    # Snapshot reading numbers only; never commit a conversation or grant rewards.
    _remember_journal_scroll(true)
    INTERFACE_DIALOGUE.remember_dialogue_reading(self)
