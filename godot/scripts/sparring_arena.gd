extends Node2D
## A disposable copy of the fighter and build. The real journey is suspended.
const ORIGIN := Vector2(1000000,1000000)
const WAVE_PREVIEW_SECONDS := 0.6
const SAFE_SPAWN_DISTANCE := 220.0
const ARRIVAL_GUARD_SECONDS := 0.35
const UI_LANGUAGE := preload("res://scripts/ui_language.gd")

class SparringTerrain extends Node:
    var floor_y := 0.0
    func _init(surface_y: float = 0.0) -> void:
        floor_y = surface_y
    func floor_height(_x: float, _reference_y: float = 0.0, _tolerance: float = 180.0) -> float:
        return floor_y

var chapter_terrain: Node
var level: Node
var bout: Dictionary
var source: Dictionary
var player: CharacterBody2D
var build: RefCounted
var wave:=0
var pending_wave_timer:=0.0
var pending_wave_positions: Array[float]=[]
var boss_display_name:=""
var alive: Array[Area2D]=[]
var actors: Array[Area2D]=[]
var paused_groups: Dictionary={}
var layers: Array=[]
var old_mode: int
var old_visible: bool
var label: Label
var leave_button: Button
var toast_panel: PanelContainer
var toast_label: Label
var toast_text:=""
var toast_timer:=0.0
var finished:=false
var closing:=false
var elapsed:=0.0
var hits:=0
var last_hp:=0
var record: Dictionary={}
var on_return: Callable

func begin(real_level: Node,plan: Dictionary,callback: Callable) -> void:
    level=real_level;bout=plan.duplicate(true);source=preload("res://scripts/sparring_policy.gd").sources(bout);on_return=callback
    old_mode=level.process_mode;old_visible=level.visible
    for group in ["enemy","player"]:
        paused_groups[group]=[]
        for node in get_tree().get_nodes_in_group(group):
            paused_groups[group].append(weakref(node));node.remove_from_group(group)
    for layer in level.find_children("*","CanvasLayer",true,false):
        layers.append({"node":weakref(layer),"visible":layer.visible});layer.hide()
    level.process_mode=Node.PROCESS_MODE_DISABLED;level.hide()
    chapter_terrain=SparringTerrain.new(ORIGIN.y);add_child(chapter_terrain)
    _floor(Vector2(0,20),Vector2(1200,40))
    _floor(Vector2(-610,-220),Vector2(20,520));_floor(Vector2(610,-220),Vector2(20,520))
    player=load("res://scenes/Player.tscn").instantiate();player.position=ORIGIN+Vector2(-250,0);add_child(player)
    build=preload("res://scripts/build_system.gd").new();build.restore(level.build_system.serialize())
    player.build_system=build;player.apply_build_stats(build.profile());player.selected_skill=build.selected_skill()
    for property in ["dash_unlocked","wall_grip_unlocked","double_jump_unlocked","thread_grapple_unlocked","bell_guard_unlocked","thorn_downstrike_unlocked","lantern_phase_unlocked","crown_resonance_unlocked","difficulty_damage_bonus","difficulty_mercy","footstep_material"]:
        player.set(property,level.player.get(property))
    if level.player.has_meta("accessibility"):
        var accessibility: Variant = level.player.get_meta("accessibility", {})
        if accessibility is Dictionary:
            player.set_meta("accessibility", accessibility.duplicate(true))
    player.hp=player.max_hp;player.energy=player.max_energy;player.set_spawn(player.position)
    last_hp=int(player.hp)
    player.hp_changed.connect(_on_player_hp_changed)
    player.player_respawned.connect(func():finish(false,"练习角色倒下"))
    var camera: Camera2D=player.get_node("Camera2D");camera.position_smoothing_enabled=false;camera.make_current()
    var feel := get_node_or_null("/root/FeelKit")
    if feel != null and feel.has_method("register_camera"):
        feel.register_camera(camera)
    var canvas:=CanvasLayer.new();canvas.layer=100;add_child(canvas)
    var panel:=PanelContainer.new();panel.theme=level.ui_shell.theme;panel.position=Vector2(18,18);canvas.add_child(panel)
    var column:=VBoxContainer.new();panel.add_child(column)
    label=Label.new();label.custom_minimum_size=Vector2(680,96);column.add_child(label)
    leave_button=Button.new();leave_button.text="结束并返回原旅途（Esc）";leave_button.focus_mode=Control.FOCUS_NONE;leave_button.pressed.connect(close);column.add_child(leave_button)
    toast_panel=PanelContainer.new();toast_panel.theme=level.ui_shell.theme;toast_panel.position=Vector2(360,152);toast_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE;toast_panel.visible=false;canvas.add_child(toast_panel)
    toast_label=Label.new();toast_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;toast_label.custom_minimum_size=Vector2(320,28);toast_panel.add_child(toast_label)
    boss_display_name=""
    _next_wave();_refresh_hud();queue_redraw()

func _toast(message: String) -> void:
    if message.is_empty():
        return
    toast_text = message
    toast_timer = 2.6
    if is_instance_valid(toast_label):
        toast_label.text = UI_LANGUAGE.text(message)
    if is_instance_valid(toast_panel):
        toast_panel.visible = true

func _draw() -> void:
    draw_rect(Rect2(ORIGIN-Vector2(680,520),Vector2(1360,1200)),Color("191e26"))
    draw_rect(Rect2(ORIGIN+Vector2(-600,0),Vector2(1200,20)),Color("846b66"))
    for x in range(-560,600,80):draw_line(ORIGIN+Vector2(x,0),ORIGIN+Vector2(x,20),Color("b99d7e"),2)
    if pending_wave_timer > 0.0:
        var ratio := clampf(1.0 - pending_wave_timer / WAVE_PREVIEW_SECONDS, 0.0, 1.0)
        var marker_color := Color(0.95, 0.72, 0.36, 0.45 + 0.45 * ratio)
        for spawn_x: float in pending_wave_positions:
            draw_line(Vector2(spawn_x - 28.0, ORIGIN.y - 2.0), Vector2(spawn_x + 28.0, ORIGIN.y - 2.0), marker_color, 4.0)
            draw_line(Vector2(spawn_x, ORIGIN.y - 4.0), Vector2(spawn_x, ORIGIN.y - 42.0 - 24.0 * ratio), marker_color, 2.0)

func _floor(offset: Vector2,extent: Vector2) -> void:
    var body:=StaticBody2D.new();body.position=ORIGIN+offset;body.collision_layer=1
    var shape:=CollisionShape2D.new();var rect:=RectangleShape2D.new();rect.size=extent;shape.shape=rect;body.add_child(shape);add_child(body)

func _plan_wave_xs(count: int) -> Array[float]:
    var result: Array[float] = []
    if count <= 0:
        return result
    var min_x := ORIGIN.x - 520.0
    var max_x := ORIGIN.x + 520.0
    var player_x := player.position.x if is_instance_valid(player) else ORIGIN.x - 250.0
    var spawn_right := player_x <= ORIGIN.x
    var step := 180.0
    if spawn_right:
        var start_x := maxf(ORIGIN.x + 140.0, player_x + maxf(SAFE_SPAWN_DISTANCE, 240.0))
        if count > 1 and start_x + step * float(count - 1) > max_x:
            step = 160.0
            start_x = minf(start_x, max_x - step * float(count - 1))
            start_x = maxf(start_x, player_x + SAFE_SPAWN_DISTANCE)
        for index in count:
            var x := clampf(start_x + step * float(index), maxf(min_x, player_x + SAFE_SPAWN_DISTANCE), max_x)
            result.append(x)
    else:
        var start_x := minf(ORIGIN.x - 140.0, player_x - maxf(SAFE_SPAWN_DISTANCE, 240.0))
        if count > 1 and start_x - step * float(count - 1) < min_x:
            step = 160.0
            start_x = maxf(start_x, min_x + step * float(count - 1))
            start_x = minf(start_x, player_x - SAFE_SPAWN_DISTANCE)
        for index in count:
            var x := clampf(start_x - step * float(index), min_x, minf(max_x, player_x - SAFE_SPAWN_DISTANCE))
            result.append(x)
    return result

func _next_wave() -> void:
    if finished:return
    pending_wave_timer = 0.0
    pending_wave_positions.clear()
    if wave>=bout.waves.size():finish(true,"全部轮次完成");return
    var ids: Array=bout.waves[wave];wave+=1
    var spawn_xs := _plan_wave_xs(ids.size())
    if wave > 1 and is_instance_valid(player):
        player.arrival_guard_timer = maxf(float(player.arrival_guard_timer), ARRIVAL_GUARD_SECONDS)
    for index in ids.size():
        var data: Dictionary=source.actors[String(ids[index])].duplicate(true)
        if bool(bout.boss) and boss_display_name.is_empty():
            boss_display_name = String(data.get("name", bout.title))
        data.id="sparring_"+String(bout.id)+"_"+str(wave)+"_"+str(index)
        data.position=[0,0];data.patrol=100;data.leash_radius=1100;data.arena_min_x=ORIGIN.x-560;data.arena_max_x=ORIGIN.x+560
        var actor:=Area2D.new();actor.set_script(preload("res://scripts/enemy_actor.gd"))
        actor.configure(data,level.SPRITES.get(String(data.kind),level.SPRITES.moss_larva),bool(bout.boss),source.profiles.get(String(data.kind),{}))
        var spawn_x: float = spawn_xs[index] if index < spawn_xs.size() else ORIGIN.x + 140.0 + float(index) * 180.0
        actor.position=Vector2(spawn_x, ORIGIN.y - actor.ground_clearance);actor.set_meta("sparring_actor",true);add_child(actor)
        alive.append(actor);actors.append(actor)
        actor.died.connect(func(_id: String,_boss: bool,_kind: String):_defeated(actor))
    queue_redraw()

func _on_player_hp_changed(new_hp: int) -> void:
    if new_hp<last_hp:hits+=1
    last_hp=new_hp

func _defeated(actor: Area2D) -> void:
    if finished or not alive.has(actor):return
    alive.erase(actor)
    if alive.is_empty():
        if wave >= bout.waves.size():
            call_deferred("_next_wave")
        elif pending_wave_timer <= 0.0:
            pending_wave_timer = WAVE_PREVIEW_SECONDS
            pending_wave_positions = _plan_wave_xs(bout.waves[wave].size())
            queue_redraw()

func _process(delta: float) -> void:
    if not is_instance_valid(level):close();return
    if toast_timer > 0.0:
        toast_timer = maxf(0.0, toast_timer - delta)
        if toast_timer <= 0.0 and is_instance_valid(toast_panel):
            toast_panel.visible = false
    if finished:return
    elapsed+=delta
    if player.hp<=0 or player.global_position.y>ORIGIN.y+120:finish(false,"练习角色倒下");return
    if elapsed>=300:finish(false,"五分钟练习时限已到");return
    if pending_wave_timer > 0.0:
        pending_wave_timer = maxf(0.0, pending_wave_timer - delta)
        queue_redraw()
        if pending_wave_timer <= 0.0:
            _next_wave()
            if finished:
                return
    if Input.is_action_just_pressed("tool_cast"):
        _use_tool()
    elif Input.is_action_just_pressed("tool_cycle"):build.cycle_tool()
    elif Input.is_action_just_pressed("skill_cycle"):build.cycle_skill();player.selected_skill=build.selected_skill()
    _refresh_hud()

func _refresh_hud() -> void:
    if not is_instance_valid(label) or not is_instance_valid(player):
        return
    var text := UI_LANGUAGE.text("%s · 第 %d/%d 轮 · 余敌 %d · %.1f 秒\n生命 %d/%d · 绯线 %d · 本场零掉落，旅途资源不变") % [UI_LANGUAGE.text(String(bout.title)),wave,bout.waves.size(),alive.size(),elapsed,player.hp,player.max_hp,player.energy]
    if bool(bout.get("boss", false)):
        var boss: Area2D = null
        for actor in alive:
            if is_instance_valid(actor) and actor.is_boss:
                boss = actor
                break
        if boss != null:
            var name_text := boss_display_name if not boss_display_name.is_empty() else String(bout.title)
            text += "\n%s · HP %d/%d · %s %d" % [UI_LANGUAGE.text(name_text), maxi(0, int(boss.hp)), int(boss.max_hp), UI_LANGUAGE.text("阶段"), int(boss.battle_phase)]
    if build != null:
        var none_text := UI_LANGUAGE.text("无")
        var skill_id := String(build.state.get("skill", ""))
        var skill_name := UI_LANGUAGE.text(String(build.catalog.skills.get(skill_id, {}).get("name", ""))) if not skill_id.is_empty() else none_text
        if skill_name.is_empty():
            skill_name = none_text
        var tool_id := String(build.state.get("tool", ""))
        var tool_name := UI_LANGUAGE.text(String(build.catalog.tools.get(tool_id, {}).get("name", ""))) if not tool_id.is_empty() else none_text
        if tool_name.is_empty():
            tool_name = none_text
        var tool_count := int(build.state.get("tool_counts", {}).get(tool_id, 0)) if not tool_id.is_empty() else 0
        var tool_cap := int(build.tool_capacity(tool_id)) if not tool_id.is_empty() else 0
        var crest_id := String(build.state.get("crest", "crimson"))
        var crest_name := UI_LANGUAGE.text(String(build.catalog.crests.get(crest_id, {}).get("name", crest_id)))
        var seal_status := crest_name
        if crest_id == "crimson":
            seal_status = "%s %d/3" % [crest_name, int(player.line_stacks)]
        elif crest_id == "bell":
            seal_status = "%s %d/2" % [crest_name, int(player.bell_pressure)]
        else:
            var marked := 0
            for actor in alive:
                if is_instance_valid(actor) and float(actor.salt_mark_timer) > 0.0:
                    marked += 1
            seal_status = "%s %d" % [crest_name, marked]
        text += "\n%s %s [C] · %s %s %d/%d [G/T] · %s %s" % [UI_LANGUAGE.text("线技"), skill_name, UI_LANGUAGE.text("战具"), tool_name, tool_count, tool_cap, UI_LANGUAGE.text("契印"), seal_status]
    if pending_wave_timer > 0.0:
        text += "\n... %d/%d (%.1fs)" % [wave + 1, bout.waves.size(), pending_wave_timer]
    label.text = text

func _use_tool() -> bool:
    var result: Dictionary = build.use_tool()
    if not result.ok:
        return false
    if player.cast_tool(result):
        return true
    build.refund_tool(String(result.get("id", "")))
    return false

func _input(event: InputEvent) -> void:
    if closing:return
    var cancel_key: bool = event is InputEventKey and event.pressed and not event.echo and (event.keycode==KEY_ESCAPE or event.physical_keycode==KEY_ESCAPE)
    var cancel_pad: bool = event is InputEventJoypadButton and event.pressed and (event.button_index==JOY_BUTTON_START or event.button_index==JOY_BUTTON_BACK or (finished and event.button_index==JOY_BUTTON_B))
    if cancel_key or cancel_pad:
        get_viewport().set_input_as_handled()
        close()

func _clear_combat_effects() -> void:
    for actor in actors:
        if is_instance_valid(actor):
            if actor.has_method("_cancel_attack_effects"):
                actor._cancel_attack_effects()
            if actor.has_method("_clear_telegraph"):
                actor._clear_telegraph()
            actor.set_physics_process(false)
    for child in get_children():
        if not is_instance_valid(child) or child.is_queued_for_deletion():
            continue
        if child.is_in_group("hostile_attack") or child.is_in_group("player_combat_effect") or child.is_in_group("player_trap") or child.is_in_group("player_snare_field"):
            if child.has_method("cancel"):
                child.cancel()
            else:
                child.queue_free()
    if is_inside_tree():
        for group_name in ["hostile_attack", "player_combat_effect", "player_trap", "player_snare_field"]:
            for node in get_tree().get_nodes_in_group(group_name):
                if not is_instance_valid(node) or node.is_queued_for_deletion():
                    continue
                var owner_actor: Variant = node.get("owner_actor")
                var owned_here: bool = node.get_parent() == self \
                    or (is_instance_valid(player) and node.get("owner_player") == player) \
                    or (owner_actor is Area2D and is_instance_valid(owner_actor) and actors.has(owner_actor))
                if owned_here:
                    if node.has_method("cancel"):
                        node.cancel()
                    else:
                        node.queue_free()

func _clear_feel() -> void:
    var feel := get_node_or_null("/root/FeelKit")
    if feel != null:
        if feel.has_method("cancel_hitstop"):
            feel.cancel_hitstop()
        if feel.has_method("cancel_rumble"):
            feel.cancel_rumble()

func finish(complete: bool,reason: String) -> void:
    if finished:return
    finished=true;pending_wave_timer=0.0;pending_wave_positions.clear();queue_redraw()
    record={"bout":String(bout.id),"title":String(bout.title),"complete":complete,"seconds":elapsed,"hits":hits,"reason":reason}
    if is_instance_valid(player):
        player.ui_input_locked=true
    _clear_combat_effects()
    _clear_feel()
    if is_instance_valid(label):
        label.text=UI_LANGUAGE.text("%s · %.1f 秒 · %s\n练习记录只供复盘；点击返回原旅途。") % [UI_LANGUAGE.text(String(bout.title)),elapsed,UI_LANGUAGE.text(reason)]
    if is_instance_valid(leave_button):
        leave_button.focus_mode=Control.FOCUS_ALL
        leave_button.call_deferred("grab_focus")

func close() -> void:
    if closing:return
    closing=true
    if not finished:finish(false,"主动结束")
    _clear_combat_effects()
    _clear_feel()
    if is_instance_valid(level):
        level.set_meta("pause_suppress_frame", Engine.get_process_frames())
    if InputMap.has_action("close_overlay"):
        Input.action_release("close_overlay")
    _restore_journey()
    if on_return.is_valid():on_return.call(record.duplicate(true))
    preload("res://scripts/audio_retirement.gd").retire_tree(self);queue_free()

func _restore_journey() -> void:
    if is_instance_valid(level):
        level.process_mode=old_mode;level.visible=old_visible
        for layer in layers:
            var node: Variant=layer.node.get_ref()
            if is_instance_valid(node):node.visible=layer.visible
        if is_instance_valid(level.player):
            var cam: Camera2D = level.player.get_node("Camera2D")
            cam.make_current()
            var feel := get_node_or_null("/root/FeelKit")
            if feel != null and feel.has_method("register_camera"):
                feel.register_camera(cam)
    for group in paused_groups:
        for reference in paused_groups[group]:
            var node: Variant=reference.get_ref()
            if is_instance_valid(node):node.add_to_group(group)
    paused_groups={};layers=[]

func _exit_tree() -> void:
    if not paused_groups.is_empty():_restore_journey()
