extends CanvasLayer
## Six gatekeepers back to back, on the clock. Each stage is the existing boss
## trial (a region loaded straight at its gatekeeper with that region's fixed
## kit), so every run fights under the same conditions and times compare.
const TYPE := preload("res://scripts/ui_type_scale.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")
const DIALOG_FOCUS := preload("res://scripts/dialog_focus_bridge.gd")
const STAGES: Array[String] = [
    "res://data/demo_ch01_moss_bell_court.json", "res://data/demo_ch02_rain_foundry_canal.json",
    "res://data/demo_ch03_saltwhite_archive.json", "res://data/demo_ch04_broken_string_greenhouse.json",
    "res://data/demo_ch05_obsidian_pilgrim_road.json", "res://data/demo_ch06_silent_crown_core.json",
]
const QUIT_HOLD := 1.2
const VICTORY_HOLD_SECONDS := 0.8
const STAGE_ABILITY_GRANTS: Array = [
    ["thread_dash"],
    ["silk_wall_grip"],
    ["bell_guard"],
    ["thorn_downstrike", "double_thread_jump"],
    ["lantern_phase", "echo_hook"],
    ["crown_resonance"],
]
signal finished(result: Dictionary)
var stages: Array[String] = STAGES
var store := preload("res://scripts/journey_desk_store.gd").new()
var label: Label
var quit_hint: Label
var stage := -1
var scene: Node
var fighting := false
var elapsed := 0.0
var splits: Array[float] = []
var quit_held := 0.0
var done := false
var stage_clear_delay := VICTORY_HOLD_SECONDS
var clear_wait := -1.0
## Validation hooks: production loads the real scenes.
var make_stage: Callable
var make_world: Callable

static func cumulative_abilities_for_stage(stage_path: String, stage_index: int = -1) -> Array[String]:
    var resolved := STAGES.find(stage_path)
    if resolved < 0:
        resolved = stage_index
    if resolved < 0:
        return []
    var limit := mini(resolved, STAGE_ABILITY_GRANTS.size() - 1)
    var abilities: Array[String] = []
    for idx in range(limit + 1):
        for ability_id in STAGE_ABILITY_GRANTS[idx]:
            var id := String(ability_id)
            if not abilities.has(id):
                abilities.append(id)
    return abilities

## Offered once every gatekeeper has been beaten in some journey.
static func available() -> bool:
    var record:=preload("res://scripts/achievements.gd").new()
    record.load()
    return record.unlocked.has("all_gatekeepers")

static func clock_text(seconds: float) -> String:
    var tenths:=int(floor(maxf(seconds,0.0)*10.0))
    return "%d:%02d.%d" % [tenths/600,(tenths/10)%60,tenths%10]

func best() -> float:
    store.configure("boss_rush","installation")
    var saved:=store.read()
    var value: Variant=saved.get("best_seconds")
    if saved.size()==1 and typeof(value) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(value)) and float(value)>0.0:return float(value)
    if not saved.is_empty():store.writable=false
    return 0.0

## Replace `world` with the first stage. The journey was saved by the caller.
func begin(world: Node) -> void:
    name="BossRush";layer=58;process_mode=Node.PROCESS_MODE_ALWAYS
    if not make_stage.is_valid():
        make_stage=func(path: String):
            var level: Node=load("res://scenes/Main.tscn").instantiate()
            level.config_path=path;level.world_mode=false;level.boss_trial_mode=true
            return level
    var return_slot := int(world.get("world_slot")) if world.get("world_slot") != null and int(world.get("world_slot")) >= 1 and int(world.get("world_slot")) <= 3 else 1
    var return_path := String(world.get("world_save_path")) if world.get("world_save_path") != null else ""
    if not make_world.is_valid():
        make_world=func():
            var level: Node=load("res://scenes/World.tscn").instantiate()
            level.world_startup_options_enabled=false
            level.world_slot=return_slot
            if not return_path.is_empty():
                level.world_save_path=return_path
            return level
    label=Label.new();label.name="Clock";label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
    label.offset_left=-220;label.offset_right=220;label.offset_top=96;label.offset_bottom=124
    label.add_theme_font_size_override("font_size",TYPE.TITLE);label.mouse_filter=Control.MOUSE_FILTER_IGNORE
    add_child(label)
    quit_hint=Label.new();quit_hint.name="QuitHint";quit_hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    quit_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
    quit_hint.offset_left=-220;quit_hint.offset_right=220;quit_hint.offset_top=126;quit_hint.offset_bottom=148
    quit_hint.add_theme_font_size_override("font_size",TYPE.CAPTION);quit_hint.mouse_filter=Control.MOUSE_FILTER_IGNORE
    quit_hint.text="长按 Esc / Back 退出连战"
    add_child(quit_hint)
    var host:=world.get_parent()
    host.add_child(self)
    _swap(world,null)
    _next()

func _clear_feel_kit() -> void:
    var feel := get_node_or_null("/root/FeelKit")
    if feel == null:
        return
    if feel.has_method("cancel_hitstop"):
        feel.cancel_hitstop()
    if feel.has_method("cancel_rumble"):
        feel.cancel_rumble()
    if feel.has_method("_clear_camera_shake"):
        feel._clear_camera_shake()
    if feel.has_method("_clear_screen_effect"):
        feel._clear_screen_effect()
    if feel.get("_trauma") != null:
        feel.set("_trauma", 0.0)

func _apply_stage_abilities(level: Node, stage_path: String, stage_index: int) -> void:
    if not is_instance_valid(level) or level.get("boss_trial_mode") != true:
        return
    var counts: Variant = level.get("inventory_counts")
    if not (counts is Dictionary):
        return
    var abilities := cumulative_abilities_for_stage(stage_path, stage_index)
    if abilities.is_empty():
        return
    var unlocked: Variant = level.get("unlocked_abilities")
    for ability_id in abilities:
        if int(counts.get(ability_id, 0)) <= 0:
            if level.has_method("_add_inventory_item"):
                level._add_inventory_item(ability_id, 1, false)
            else:
                counts[ability_id] = 1
        if unlocked is Dictionary and not unlocked.has(ability_id):
            unlocked[ability_id] = ability_id
    if level.has_method("_sync_player_abilities"):
        level._sync_player_abilities()
    if level.has_method("_refresh_hud"):
        level._refresh_hud()

func _swap(old: Node, new: Node) -> void:
    _clear_feel_kit()
    var tree:=get_tree()
    if is_instance_valid(old):
        RETIRE.retire_tree(old)
        old.get_parent().remove_child(old);old.queue_free()
    scene=new
    if new!=null and tree!=null:
        # Main publishes synchronously; the returning World may publish later
        # than this dialog and controller. Let the new scene own its eviction.
        new.set_meta("boss_rush_cache_boundary", true)
        get_parent().add_child(new);tree.current_scene=new

func _next() -> void:
    fighting=false;clear_wait=-1.0;stage+=1
    if stage>=stages.size():
        _finish(true);return
    var stage_path := stages[stage]
    _swap(scene,make_stage.call(stage_path))
    _apply_stage_abilities(scene, stage_path, stage)
    _refresh()

func _any_joy_back_pressed() -> bool:
    for device in Input.get_connected_joypads():
        if Input.is_joy_button_pressed(device,JOY_BUTTON_BACK):
            return true
    return false

func _process(delta: float) -> void:
    if done:return
    var esc:=Input.is_physical_key_pressed(KEY_ESCAPE) or _any_joy_back_pressed()
    quit_held=quit_held+delta if esc else 0.0
    if quit_held>=QUIT_HOLD:
        _finish(false);return
    if not is_instance_valid(scene):return
    if clear_wait >= 0.0:
        if not get_tree().paused:
            clear_wait -= minf(delta, 0.25)
        if clear_wait <= 0.0:
            clear_wait = -1.0
            _next()
            return
        _refresh()
        return
    if not fighting:
        # The clock starts when the gatekeeper stands in the arena, not while loading.
        var boss: Variant=scene.get("boss_actor")
        if boss is Node and is_instance_valid(boss):
            fighting=true
            var player_node: Variant = scene.get("player")
            if player_node is Node and is_instance_valid(player_node) and player_node.has_method("reset_camera_after_arrival"):
                player_node.reset_camera_after_arrival()
        _refresh();return
    if scene.get("demo_complete") == true:
        splits.append(elapsed)
        if stage_clear_delay <= 0.0:
            _next()
            return
        clear_wait = stage_clear_delay
        _refresh()
        return
    if not get_tree().paused:elapsed+=minf(delta,0.25)
    _refresh()

func _refresh() -> void:
    if label==null:return
    label.text="%d / %d · %s" % [mini(stage+1,stages.size()),stages.size(),clock_text(elapsed)]
    if quit_hint!=null:
        if quit_held>0.05:
            var pct:=clampi(int(round(quit_held/QUIT_HOLD*100.0)),1,100)
            quit_hint.text="继续按住退出连战… %d%%" % pct
        else:
            quit_hint.text="长按 Esc / Back 退出连战"

func _finish(cleared: bool) -> void:
    done=true;fighting=false
    if get_tree()!=null:
        get_tree().paused=false
    var previous:=best()
    var improved:=cleared and (previous<=0.0 or elapsed<previous)
    var record:=improved and store.writable and store.write({"best_seconds":elapsed})
    var unsaved:=improved and not record
    var result:={"cleared":cleared,"seconds":elapsed,"splits":splits.duplicate(),"best":elapsed if record else previous,"record":record}
    _swap(scene,make_world.call())
    label.visible=false
    if quit_hint!=null:quit_hint.visible=false
    var window:=AcceptDialog.new();window.name="Result";window.title="首领连战"
    window.process_mode=Node.PROCESS_MODE_ALWAYS
    window.dialog_text=("用时 %s%s" % [clock_text(elapsed),"　新纪录" if record else ("　未能保存纪录。"+store.error if unsaved else ("　最佳 "+clock_text(previous) if previous>0.0 else ""))]) if cleared else "已退出连战。"
    add_child(window)
    DIALOG_FOCUS.install(window)
    var close:=func():
        finished.emit(result);queue_free()
    window.confirmed.connect(close);window.canceled.connect(close)
    window.popup_centered()
    window.get_ok_button().call_deferred("grab_focus")
