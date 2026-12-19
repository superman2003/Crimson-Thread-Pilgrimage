extends RefCounted
## The HUD: building it, combat status, HUD occlusion, thread thresholds, skill readiness and tactical cards.
## Moved out of pilgrimage_interface.gd unchanged in behaviour; it keeps one-line
## methods of the same names, so callers and validations are unaffected.
const ART := preload("res://scripts/hand_drawn_assets.gd")
const RELIQUARY_ART := preload("res://scripts/ui_reliquary_art.gd")
const CHROME := preload("res://scripts/pilgrimage_chrome.gd")
const SPOOL_CHROME := preload("res://scripts/hud_spool_chrome.gd")
const HEAL_READOUT := preload("res://scripts/heal_resource_readout.gd")
const HUD_OCCLUSION := preload("res://scripts/hud_occlusion.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const TYPE := preload("res://scripts/ui_type_scale.gd")
const QUICK_ACTION_DIM_ALPHA := 0.70
const QUICK_ACTION_RECENT_SECONDS := 2.0
const MEDALLION_COMBAT_ALPHA := 0.26
const MEDALLION_IDLE_ALPHA := 0.46
const MEDALLION_SMALL_COMBAT_ALPHA := 0.70
const MEDALLION_SMALL_IDLE_ALPHA := 0.76
const MEDALLION_FULL_SCALE := 0.75 # 960×540 on the authored 1280×720 canvas.
const MEDALLION_SMALL_SCALE := 0.50 # 640×360.
const MEDALLION_REST_ALPHA := 0.88
const TUTORIAL_MOVING_ALPHA := 0.12
const TUTORIAL_REST_ALPHA := 0.48
const OVERLAY_QUICK_ACTION := {"build": 0, "backpack": 1, "map": 2, "settings": 3}
static var _seal_icon_cache: Dictionary = {}
static var _seal_icon_loads := 0

static func _medallion_style() -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = Color(0, 0, 0, 0)
    s.border_color = Color(0, 0, 0, 0)
    s.set_border_width_all(0)
    s.set_corner_radius_all(0)
    s.content_margin_left = 18
    s.content_margin_right = 6
    s.content_margin_top = 2
    s.content_margin_bottom = 2
    return s

static func seal_icon_texture(icon_id: String) -> Texture2D:
    if icon_id.is_empty():
        return null
    if _seal_icon_cache.has(icon_id):
        return _seal_icon_cache[icon_id] as Texture2D
    var texture: Texture2D = RELIQUARY_ART.tool_patch_icon_texture(icon_id)
    if texture == null:
        var fallback_id := "needle" if icon_id == "tri_pin" else ("mine" if icon_id == "spike_sphere" else icon_id)
        var path := "res://assets/ui/seals/%s.svg" % fallback_id
        texture = load(path) as Texture2D if ResourceLoader.exists(path) else null
    _seal_icon_cache[icon_id] = texture
    if texture != null:
        _seal_icon_loads += 1
    return texture

static func build_hud(ui: Node) -> void:
    ui.healing_payment=HEAL_READOUT.create_label(ui,ui.display_font(),ui.GOLD)
    ui.healing_payment_track=preload("res://scripts/heal_reservation_track.gd").new()
    ui.add_child(ui.healing_payment_track)
    ui.hud_card=Control.new()
    ui.hud_card.position=Vector2(26,24)
    ui.hud_card.size=Vector2(330,106)
    ui.hud_card.mouse_filter=Control.MOUSE_FILTER_IGNORE
    ui.add_child(ui.hud_card)
    var backing = CHROME.new()
    backing.kind="hud"
    backing.size=ui.hud_card.size
    backing.mouse_filter=Control.MOUSE_FILTER_IGNORE
    ui.hud_card.add_child(backing)
    ui.hud_backing=backing
    ui.hud_crest=ui._icon(ui.hud_card,seal_icon_texture("crimson"),Vector2(14,18),Vector2(47,47))
    ui.hud_crest.set_meta("crest_id","crimson")
    ui.health_glyphs=CHROME.new()
    ui.health_glyphs.kind="health"
    ui.health_glyphs.position=Vector2(77,7)
    ui.health_glyphs.size=Vector2(205,46)
    ui.hud_card.add_child(ui.health_glyphs)
    ui.hearts=ui._label(ui.hud_card,"",Vector2(266,17),Vector2(55,27),TYPE.ACTION,ui.IVORY)
    ui.hearts.add_theme_font_override("font",ui.display_font())
    ui.hearts.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
    var thread_title: Label = ui._label(ui.hud_card,"绯线",Vector2(79,58),Vector2(120,22),TYPE.CONTROL,ui.GOLD)
    thread_title.add_theme_font_override("font",ui.display_font())
    thread_title.clip_text=true
    thread_title.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
    ui.energy_status=ui._label(ui.hud_card,"",Vector2(205,58),Vector2(112,22),TYPE.CONTROL,ui.IVORY)
    ui.energy_status.add_theme_font_override("font",ui.display_font())
    ui.energy_status.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
    ui.thread_bar=ProgressBar.new()
    ui.thread_bar.position=Vector2(80,85)
    ui.thread_bar.size=Vector2(224,5)
    ui.thread_bar.custom_minimum_size=Vector2(0,5)
    ui.thread_bar.show_percentage=false
    ui.thread_bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
    ui.thread_bar.add_theme_font_size_override("font_size",1)
    ui.thread_bar.add_theme_constant_override("outline_size",0)
    ui.thread_bar.add_theme_stylebox_override("background",ui._meter_style(Color(0,0,0,0)))
    ui.thread_bar.add_theme_stylebox_override("fill",ui._meter_style(ui.RED))
    ui.thread_bar.size=Vector2(224,5)
    ui.hud_card.add_child(ui.thread_bar)
    ui.thread_bar.update_minimum_size()
    ui.thread_bar.size=Vector2(224,5)
    ui.thread_thresholds=CHROME.new()
    ui.thread_thresholds.kind="thresholds"
    ui.thread_thresholds.position=Vector2(80,81)
    ui.thread_thresholds.size=Vector2(224,13)
    ui.hud_card.add_child(ui.thread_thresholds)
    SPOOL_CHROME.mount_hud_filigree(ui)
    ui.currency_emblem=ui._icon(ui,ART.item("currency"),Vector2(1130,31),Vector2(28,28))
    ui.currency=ui._label(ui,"0",Vector2(1168,30),Vector2(88,30),TYPE.READING,ui.GOLD)
    ui.location_rule=CHROME.new()
    ui.location_rule.kind="location"
    ui.location_rule.position=Vector2(443,24)
    ui.location_rule.size=Vector2(394,51)
    ui.add_child(ui.location_rule)
    ui.location=ui._label(ui,"",Vector2(478,27),Vector2(324,38),TYPE.HUD_PLACE,ui.IVORY)
    ui.location.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    ui.toast=ui._label(ui,"",Vector2(395,102),Vector2(490,60),TYPE.BODY,ui.IVORY)
    ui.toast.add_theme_stylebox_override("normal",ui._style(Color(0.04,0.07,0.08,0.94),Color("514e3e")))
    ui.toast.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    ui.toast.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    ui.prompt=ui._label(ui,"",Vector2(370,549),Vector2(540,42),TYPE.TITLE,ui.IVORY)
    ui.prompt.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    ui.prompt.clip_text=true
    ui.prompt.add_theme_stylebox_override("normal",ui._style(Color(0.04,0.07,0.08,0.94),ui.GOLD))
    ui.combat_status=ui._label(ui,"",Vector2(28,144),Vector2(360,76),TYPE.CONTROL,ui.IVORY)
    ui.combat_status.visible=false
    ui.mechanism_status=ui._label(ui,"",Vector2(30,141),Vector2(360,26),TYPE.CONTROL,ui.GOLD)
    ui.healing_status=ui._label(ui,"",Vector2(30,169),Vector2(360,24),TYPE.CONTROL,ui.MUTED)
    ui.healing_status.mouse_filter=Control.MOUSE_FILTER_PASS
    ui.healing_status.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
    ui.healing_bar=ProgressBar.new()
    ui.healing_bar.position=Vector2(30,197)
    ui.healing_bar.size=Vector2(300,6)
    ui.healing_bar.show_percentage=false
    ui.healing_bar.add_theme_font_size_override("font_size",1)
    ui.healing_bar.add_theme_constant_override("outline_size",0)
    ui.healing_bar.max_value=1.0
    ui.healing_bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
    ui.healing_bar.add_theme_stylebox_override("background",ui._meter_style(Color(0.08,0.11,0.13,0.55)))
    ui.healing_bar.add_theme_stylebox_override("fill",ui._meter_style(ui.IVORY))
    ui.healing_bar.visible=false
    ui.healing_bar.size=Vector2(300,6)
    ui.add_child(ui.healing_bar)
    ui.healing_bar.update_minimum_size()
    ui.healing_bar.size=Vector2(300,6)
    ui.pinned=ui._label(ui,"",Vector2(30,212),Vector2(300,45),TYPE.CONTROL,ui.MUTED)
    ui.pinned.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    var empty_panel := StyleBoxEmpty.new()
    for index in 4:
        var card:=Panel.new()
        card.hide()
        card.position=Vector2(28+index*105,610)
        card.size=Vector2(96,78)
        card.mouse_filter=Control.MOUSE_FILTER_IGNORE
        card.set_meta("tactical_slot",index)
        card.set_meta("slot_ready",false)
        card.add_theme_stylebox_override("panel",empty_panel)
        ui.add_child(card)
        ui.tactical_cards.append(card)
        var card_frame = CHROME.new()
        card_frame.kind="tactical"
        card_frame.size=card.size
        card.add_child(card_frame)
        ui.tactical_icons.append(ui._icon(card,null,Vector2(17,9),Vector2(34,34)))
        var val_lbl: Label = ui._label(card,"",Vector2(28,36),Vector2(66,17),TYPE.CAPTION,ui.GOLD)
        val_lbl.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        val_lbl.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
        val_lbl.clip_text=true
        ui.tactical_values.append(val_lbl)
        var name_lbl: Label = ui._label(card,"",Vector2(2,55),Vector2(92,20),TYPE.CAPTION,ui.IVORY)
        name_lbl.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        name_lbl.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
        ui.tactical_names.append(name_lbl)
        SPOOL_CHROME.mount_tactical_filigree(card,index)
    ui.tutorial_hint=ui._label(ui,"",Vector2(28,687),Vector2(620,23),TYPE.CAPTION,ui.MUTED)
    ui.tutorial_hint.modulate.a=TUTORIAL_REST_ALPHA
    var quick_entries := [["B  构筑",ui._request_build_toggle],["Tab  行囊",func():ui.level._toggle_backpack()],
        ["M  地图",func():ui.level._toggle_map()],["V  设置",func():ui.level._toggle_audio_settings()]]
    var med_style := _medallion_style()
    for index in quick_entries.size():
        var entry: Array = quick_entries[index]
        # Minimalist 12px filigree medallions: zero opaque grey box, ample width for English "V Settings".
        var width := 110.0 if index == quick_entries.size() - 1 else 100.0
        var action: Callable = entry[1]
        var btn: Button = ui._button(ui,entry[0],Vector2(840+index*104,683),Vector2(width,24),func():
            mark_quick_action_recent(ui, index)
            action.call())
        btn.set_meta("hud_medallion",true)
        btn.set_meta("medallion_slot",index)
        btn.add_theme_font_size_override("font_size",TYPE.CAPTION)
        btn.alignment=HORIZONTAL_ALIGNMENT_LEFT
        for st in ["normal","hover","pressed","focus","disabled"]:
            btn.add_theme_stylebox_override(st,med_style)
        btn.modulate.a=MEDALLION_IDLE_ALPHA
        ui.quick_actions.append(btn)
    ui.area_banner=Control.new()
    ui.area_banner.name="AreaBanner"
    ui.area_banner.position=Vector2(260,112)
    ui.area_banner.size=Vector2(760,84)
    ui.area_banner.mouse_filter=Control.MOUSE_FILTER_IGNORE
    ui.area_banner.visible=false
    ui.add_child(ui.area_banner)
    ui.area_banner_chrome=CHROME.new()
    ui.area_banner_chrome.kind="area_banner"
    ui.area_banner_chrome.banner_accent=CHROME.COPPER
    ui.area_banner_chrome.size=ui.area_banner.size
    ui.area_banner.add_child(ui.area_banner_chrome)
    ui.area_banner_title=ui._label(ui.area_banner,"",Vector2(20,4),Vector2(720,44),TYPE.BANNER,ui.IVORY)
    ui.area_banner_title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    ui.area_banner_subtitle=ui._label(ui.area_banner,"",Vector2(20,56),Vector2(720,22),TYPE.CAPTION,ui.GOLD)
    ui.area_banner_subtitle.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    ui.boss_intro_banner=Control.new()
    ui.boss_intro_banner.name="BossIntroBanner"
    ui.boss_intro_banner.position=Vector2(300,198)
    ui.boss_intro_banner.size=Vector2(680,78)
    ui.boss_intro_banner.mouse_filter=Control.MOUSE_FILTER_IGNORE
    ui.boss_intro_banner.visible=false
    ui.add_child(ui.boss_intro_banner)
    ui.boss_intro_chrome=CHROME.new()
    ui.boss_intro_chrome.kind="area_banner"
    ui.boss_intro_chrome.banner_accent=ui.RED
    ui.boss_intro_chrome.size=ui.boss_intro_banner.size
    ui.boss_intro_banner.add_child(ui.boss_intro_chrome)
    ui.boss_intro_title=ui._label(ui.boss_intro_banner,"",Vector2(20,6),Vector2(640,38),TYPE.DISPLAY,ui.IVORY)
    ui.boss_intro_title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    ui.boss_intro_subtitle=ui._label(ui.boss_intro_banner,"",Vector2(20,50),Vector2(640,22),TYPE.CAPTION,ui.GOLD)
    ui.boss_intro_subtitle.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    ui.boss_name=ui._label(ui,"",Vector2(395,593),Vector2(490,27),TYPE.ACTION,ui.GOLD)
    ui.boss_name.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    ui.boss_bar_trail=CHROME.new()
    ui.boss_bar_trail.kind="boss_trail"
    ui.boss_bar_trail.position=Vector2(468,628)
    ui.boss_bar_trail.size=Vector2(344,7)
    ui.boss_bar_trail.visible=false
    ui.add_child(ui.boss_bar_trail)
    ui.boss_bar=ProgressBar.new()
    ui.boss_bar.position=Vector2(468,628)
    ui.boss_bar.size=Vector2(344,7)
    ui.boss_bar.show_percentage=false
    ui.boss_bar.add_theme_font_size_override("font_size",1)
    ui.boss_bar.add_theme_constant_override("outline_size",0)
    ui.boss_bar.add_theme_stylebox_override("background",ui._meter_style(Color(0,0,0,0)))
    ui.boss_bar.add_theme_stylebox_override("fill",ui._meter_style(ui.RED))
    ui.boss_bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
    ui.boss_bar.size=Vector2(344,7)
    ui.add_child(ui.boss_bar)
    ui.boss_bar.update_minimum_size()
    ui.boss_bar.size=Vector2(344,7)
    ui.boss_bar_chrome=CHROME.new()
    ui.boss_bar_chrome.kind="boss_frame"
    ui.boss_bar_chrome.position=Vector2(456,621)
    ui.boss_bar_chrome.size=Vector2(368,21)
    ui.boss_bar_chrome.visible=false
    ui.add_child(ui.boss_bar_chrome)


static func refresh_combat_status(ui: Node, player: Node) -> void:
    var state: Dictionary={}
    if player.has_method("get_combat_ui_state"):state=player.call("get_combat_ui_state")
    var snapshot: Dictionary = ui._combat_snapshot()
    var skill_lines: Array[String]=[]
    var tool_lines: Array[String]=[]
    var system: Variant=ui.level.call("get_build_system") if ui.level.has_method("get_build_system") else null
    var build_state: Dictionary=system.state if system!=null else {}
    var equipped_skills: Array=build_state.get("skills",[build_state.get("skill","cleave")])
    var equipped_tools: Array=build_state.get("tools",[build_state.get("tool","shard")])
    for slot in equipped_skills.size():
        var id:=String(equipped_skills[slot])
        if id.is_empty():skill_lines.append("○%d 未装备技能" % (slot+1));continue
        for skill in snapshot.get("skills",[]):
            if String(skill.get("id",""))!=id:continue
            var remaining:=float(system.cooldowns.get(id,0)) if system!=null else float(state.get("skill_cooldown",0))
            var dormant_reason: String = ui._family_slot_dormancy_reason(snapshot,"thread_skill",slot,id)
            var status = ("休眠："+dormant_reason) if not dormant_reason.is_empty() else "%.1fs" % remaining if remaining>0 else "就绪"
            skill_lines.append("%s%d %s %s" % ["▶" if slot==int(build_state.get("active_skill_slot",0)) and dormant_reason.is_empty() else "○",slot+1,String(skill.get("name",id)),status])
    for slot in equipped_tools.size():
        var id:=String(equipped_tools[slot])
        if id.is_empty():tool_lines.append("○%d 未携带战具" % (slot+1));continue
        for tool in snapshot.get("tools",[]):
            if String(tool.get("id",""))==id:
                var dormant_reason: String = ui._family_slot_dormancy_reason(snapshot,"tool",slot,id)
                var status = "休眠："+dormant_reason if not dormant_reason.is_empty() else "%d次" % int(tool.get("count",0))
                tool_lines.append("%s%d %s %s" % ["▶" if slot==int(build_state.get("active_tool_slot",0)) and dormant_reason.is_empty() else "○",slot+1,String(tool.get("name",id)),status])
    ui.combat_status.text=" · ".join(skill_lines)+"\n"+" · ".join(tool_lines)
    if player.has_method("get_seal_mechanism_snapshot"):
        var mechanism: Dictionary=player.call("get_seal_mechanism_snapshot")
        var unlocked := bool(mechanism.get("unlocked",true))
        if ui.mechanism_status != null:
            ui.mechanism_status.set_meta("mechanism_unlocked", unlocked)
        var maximum:=int(mechanism.get("max_stacks",mechanism.get("max",3)))
        var amount:=int(mechanism.get("stacks",mechanism.get("value",0)))
        ui.mechanism_status.text=String(mechanism.get("label",mechanism.get("name","契印")))+"  "+("%d / %d" % [amount,maximum] if maximum>0 else "%d 个目标" % amount)
        if not unlocked:
            ui.mechanism_status.text=String(mechanism.get("label","契印"))+" · 尚未修复"
        elif float(mechanism.get("remaining",0.0))>0.0 and amount>0:
            ui.mechanism_status.text+=" · %.1fs" % float(mechanism.remaining)
        if float(mechanism.get("heal_remaining",0.0))>0.0:
            ui.mechanism_status.text+=" · %s %.1fs" % [String(mechanism.get("heal_effect","治疗效果")),float(mechanism.heal_remaining)]
        ui.combat_status.text+="\n"+ui.mechanism_status.text
    var heal: Dictionary=state.get("heal",{})
    var paid = HEAL_READOUT.apply(ui.healing_payment,heal,int(player.energy),int(player.max_energy),ui.level.active_overlay!="")
    if is_instance_valid(ui.healing_payment_track):ui.healing_payment_track.update_snapshot(paid,ui.level.active_overlay!="")
    if is_instance_valid(ui.pinned):ui.pinned.position.y=248.0 if bool(paid.active) else 212.0
    # Full health leaves nothing to do: keep the corner quiet (U01 less text).
    ui.healing_status.visible=not heal.is_empty() and ui.level.active_overlay=="" and String(heal.get("reason",""))!="full_health"
    if not heal.is_empty():
        var reason := String(heal.get("reason","busy"))
        var status: String = {"ready":"可用 +%d" % int(heal.get("amount",1)),"channeling":"治疗中 %.1fs" % float(heal.get("remaining",0.0)),
            "dead":"等待复生","busy":"动作中","full_health":"生命已满","energy":"缺 %d 绯线" % int(heal.get("missing_energy",0)),
            "airborne":"落地后可用","moving":"停稳后可用","cooldown":"冷却 %.1fs" % float(heal.get("cooldown",0.0))}.get(reason,"动作中")
        var heal_text := "[%s] 治疗 %d · %s" % [ui._short_binding("heal"),int(heal.get("cost",0)),status]
        if ui.healing_status.text != heal_text:
            ui.healing_status.text = heal_text
        var heal_tip := "消耗 %d 绯线 · 恢复 %d 生命 · %.2f秒\n中断损失 %d 绯线；移动、跳跃、冲刺或受击会中断。" % [int(heal.get("cost",0)),int(heal.get("amount",0)),float(heal.get("duration",0.0)),int(heal.get("interrupt_loss",0))]
        if ui.healing_status.tooltip_text != heal_tip:
            ui.healing_status.tooltip_text = heal_tip
        var heal_color: Color = ui.GOLD if bool(heal.get("available",false)) else ui.IVORY if reason=="channeling" else ui.MUTED
        if ui.healing_status.get_theme_color("font_color") != heal_color:
            ui.healing_status.add_theme_color_override("font_color", heal_color)
    ui.healing_bar.visible=bool(state.get("heal_active",false)) and ui.level.active_overlay==""
    ui.healing_bar.value=clampf(float(state.get("heal_progress",0)),0,1)
    if ui.healing_bar.visible:ui.combat_status.text+=" · 治疗中"
    ui.combat_status.visible=false
    ui._refresh_tactical_cards(snapshot,build_state,system)
    layout_populated_tactical_cards(ui)


static func ending_status_label(ui: Node, entry: Dictionary) -> String:
    if bool(entry.get("chosen",false)):return "已选择"
    if bool(entry.get("available",false)):return "可以选择"
    if String(entry.get("status",""))=="closed":return "已关闭"
    return "准备中"


static func compact_hud_enabled(ui: Node) -> bool:
    return bool(ui.accessibility.get("compact_hud", true))


static func mark_quick_action_recent(ui: Node, index: int) -> void:
    if index < 0 or index >= ui.quick_action_recent_timers.size():
        return
    ui.quick_action_recent_timers[index] = QUICK_ACTION_RECENT_SECONDS


static func mark_overlay_quick_action_recent(ui: Node, overlay: String) -> void:
    if OVERLAY_QUICK_ACTION.has(overlay):
        mark_quick_action_recent(ui, int(OVERLAY_QUICK_ACTION[overlay]))


static func _mechanism_unlocked(ui: Node, player: Node) -> bool:
    if player != null and is_instance_valid(player):
        if player.has_method("_seal_mechanism_ready"):
            var unlocked := bool(player.call("_seal_mechanism_ready"))
            if ui.mechanism_status != null:
                ui.mechanism_status.set_meta("mechanism_unlocked", unlocked)
            return unlocked
        if ui.mechanism_status != null and ui.mechanism_status.has_meta("mechanism_unlocked"):
            return bool(ui.mechanism_status.get_meta("mechanism_unlocked", true))
        if player.has_method("get_seal_mechanism_snapshot"):
            var mechanism: Dictionary = player.call("get_seal_mechanism_snapshot")
            var unlocked := bool(mechanism.get("unlocked", true))
            if ui.mechanism_status != null:
                ui.mechanism_status.set_meta("mechanism_unlocked", unlocked)
            return unlocked
    if ui.mechanism_status != null and ui.mechanism_status.has_meta("mechanism_unlocked"):
        return bool(ui.mechanism_status.get_meta("mechanism_unlocked", true))
    return true


static func is_player_engaged_or_moving(ui: Node, player: Node) -> bool:
    if player != null and is_instance_valid(player):
        if "velocity" in player:
            var vel: Variant = player.get("velocity")
            if vel is Vector2 and (absf(vel.x) > 22.0 or absf(vel.y) > 22.0):
                return true
        for timer_prop in ["attack_timer", "dash_timer", "heal_timer", "hurt_timer", "guard_timer", "grapple_timer"]:
            if timer_prop in player and float(player.get(timer_prop)) > 0.001:
                return true
        if "phase_active" in player and player.get("phase_active") == true:
            return true
    if ui != null and ui.level != null and is_instance_valid(ui.level):
        if "boss_actor" in ui.level and is_instance_valid(ui.level.boss_actor) and not (ui.level.get("demo_complete") == true):
            return true
        if float(ui.hud_group_alpha.get("top", 1.0)) < 0.98 or float(ui.hud_group_alpha.get("tactical", 1.0)) < 0.98:
            return true
        if player is Node2D and ui.level.is_inside_tree():
            var p_pos: Vector2 = (player as Node2D).global_position
            for node in ui.level.get_tree().get_nodes_in_group("enemy"):
                if not (node is Node2D and is_instance_valid(node)):
                    continue
                if node.has_method("world_residency_active") and not bool(node.world_residency_active()):
                    continue
                if node.get("dying") == true or not (node as Node2D).is_visible_in_tree():
                    continue
                if (node as Node2D).global_position.distance_squared_to(p_pos) <= 340.0 * 340.0:
                    return true
    return false


static func is_near_sanctuary_rest(ui: Node) -> bool:
    if ui == null or ui.level == null or not is_instance_valid(ui.level):
        return false
    if ui.level.has_method("is_near_shrine") and bool(ui.level.call("is_near_shrine")):
        return true
    if ui.level.has_method("near_artisan_id") and not String(ui.level.call("near_artisan_id")).is_empty():
        return true
    return false


static func refresh_tutorial_hint_fade(ui: Node, delta: float) -> void:
    if ui == null or ui.tutorial_hint == null or not is_instance_valid(ui.tutorial_hint):
        return
    if not ui.tutorial_hint.visible:
        return
    var player: Node = ui.level.get("player") as Node if ui.level != null and "player" in ui.level else null
    var in_opening := false
    if ui.level != null and "config" in ui.level and "current_room_id" in ui.level and ui.level.config is Dictionary:
        var cfg: Dictionary = ui.level.config
        var room_id := String(ui.level.current_room_id)
        in_opening = ui.FIRST_COURT.applies(String(cfg.get("id", "")), room_id) or (bool(cfg.get("first_journey_teaching", false)) and room_id in ui.FIRST_COURT.ROOMS)
    var target_alpha := TUTORIAL_REST_ALPHA
    if in_opening:
        target_alpha = 0.92
    elif not compact_hud_enabled(ui):
        target_alpha = 0.86
    elif is_player_engaged_or_moving(ui, player):
        target_alpha = TUTORIAL_MOVING_ALPHA
    var step := maxf(delta, 0.0) if is_finite(delta) else 0.0
    if step > 0.0 and MOTION.enabled:
        ui.tutorial_hint.modulate.a = move_toward(ui.tutorial_hint.modulate.a, target_alpha, step * 3.4)
    else:
        ui.tutorial_hint.modulate.a = target_alpha


## Keep all equipped slots and shortcuts, but stop spending canvas on empty
## placeholders, duplicate full-resource numbers, and the idle crest message.
static func apply_compact_hud(ui: Node, compact: bool, delta: float = 0.0) -> void:
    var active_overlay := String(ui.level.get("active_overlay")) if ui.level != null and "active_overlay" in ui.level else ""
    var visible_gameplay: bool = active_overlay.is_empty()
    var player: Node = ui.level.get("player") as Node if ui.level != null and "player" in ui.level else null
    if player != null and is_instance_valid(player):
        if ui.hearts != null:
            ui.hearts.visible = not compact or int(player.hp) < int(player.max_hp)
        if ui.energy_status != null:
            ui.energy_status.visible = not compact or int(player.energy) < int(player.max_energy)
    if ui.mechanism_status != null:
        ui.mechanism_status.visible = visible_gameplay and (not compact or _mechanism_unlocked(ui, player))
    var step := maxf(delta, 0.0) if is_finite(delta) else 0.0
    var engaged := is_player_engaged_or_moving(ui, player)
    var near_sanctuary := is_near_sanctuary_rest(ui) and not engaged
    # The shortcuts are only six display pixels tall at 640×360. At that
    # scale, multiplying the normal running fade by the compact dim makes the
    # labels nearly disappear. Lift the two background states without changing
    # hit boxes, highlight/rest priority, or the opacity at normal HUD sizes.
    # Canvas-items stretch can keep the logical viewport at 1280×720 even
    # when the operating-system window is half that size.
    var display_scale: float = ui.scale.x
    var window: Window = ui.get_window()
    if is_instance_valid(window) and window.size.x > 0 and window.size.y > 0:
        display_scale = minf(display_scale, minf(window.size.x / 1280.0, window.size.y / 720.0))
    var small_window := clampf(inverse_lerp(MEDALLION_FULL_SCALE, MEDALLION_SMALL_SCALE, display_scale), 0.0, 1.0)
    for index in ui.quick_actions.size():
        var recent := false
        if index < ui.quick_action_recent_timers.size():
            if step > 0.0 and visible_gameplay:
                ui.quick_action_recent_timers[index] = maxf(0.0, float(ui.quick_action_recent_timers[index]) - step)
            recent = float(ui.quick_action_recent_timers[index]) > 0.0
        var button: Button = ui.quick_actions[index]
        var highlighted := button.is_hovered() or button.has_focus() or recent
        button.self_modulate.a = QUICK_ACTION_DIM_ALPHA if compact and not highlighted else 1.0
        var target_mod_alpha := 1.0
        if compact:
            if highlighted or not visible_gameplay or near_sanctuary:
                target_mod_alpha = MEDALLION_REST_ALPHA
            elif engaged:
                target_mod_alpha = lerpf(MEDALLION_COMBAT_ALPHA, MEDALLION_SMALL_COMBAT_ALPHA, small_window)
            else:
                target_mod_alpha = lerpf(MEDALLION_IDLE_ALPHA, MEDALLION_SMALL_IDLE_ALPHA, small_window)
        if step > 0.0 and MOTION.enabled:
            button.modulate.a = move_toward(button.modulate.a, target_mod_alpha, step * 3.2)
        else:
            button.modulate.a = target_mod_alpha
    if ui != null and is_instance_valid(ui.hud_card) and ui.hud_card.visible:
        SPOOL_CHROME.tick_hud_filigree(ui, step)


static func hud_groups(ui: Node) -> Dictionary:
    return {"top":[ui.hud_card,ui.mechanism_status,ui.healing_status,ui.healing_bar,ui.healing_payment,ui.healing_payment_track,ui.pinned],"tactical":ui.tactical_cards}


static func refresh_hud_occlusion(ui: Node, delta: float) -> void:
    var occupants = HUD_OCCLUSION.occupant_rects(ui.level) if ui.level.active_overlay=="" else ([] as Array[Rect2])
    var groups: Dictionary = ui._hud_groups()
    for key in groups:
        var faded = HUD_OCCLUSION.covered(HUD_OCCLUSION.group_rect(groups[key]),occupants)
        var alpha = HUD_OCCLUSION.step_alpha(float(ui.hud_group_alpha.get(key,1.0)),faded,delta)
        ui.hud_group_alpha[key]=alpha
        for item in groups[key]:
            if is_instance_valid(item):(item as CanvasItem).modulate.a=alpha


static func refresh_thread_thresholds(ui: Node, player: Node) -> void:
    # UI fixtures drive the HUD with lightweight players that have no heal cost.
    var heal_cost:=int(player.get("heal_energy_cost")) if "heal_energy_cost" in player else 0
    var skill_cost:=0
    var system: Variant=ui.level.call("get_build_system") if ui.level.has_method("get_build_system") else null
    if system!=null and system.has_method("selected_skill"):
        var skill: Dictionary=system.selected_skill()
        if not skill.is_empty():skill_cost=maxi(0,int(skill.get("energy_cost",0)))
    var energy:=int(player.energy)
    var maximum:=maxi(1,int(player.max_energy))
    var is_hurt := "hp" in player and "max_hp" in player and int(player.hp) > 0 and int(player.hp) < int(player.max_hp)
    if ui.thread_thresholds.has_method("sync_thresholds"):
        ui.thread_thresholds.sync_thresholds(energy, heal_cost, skill_cost, maximum, is_hurt)
    elif ui.thread_thresholds.energy!=energy or ui.thread_thresholds.heal_cost!=heal_cost or ui.thread_thresholds.skill_cost!=skill_cost or ui.thread_thresholds.maximum!=maximum:
        ui.thread_thresholds.energy=energy
        ui.thread_thresholds.heal_cost=heal_cost
        ui.thread_thresholds.skill_cost=skill_cost
        ui.thread_thresholds.maximum=maximum
        ui.thread_thresholds.queue_redraw()
    var crest_id := String(ui.hud_crest.get_meta("crest_id", "crimson")) if is_instance_valid(ui.hud_crest) else "crimson"
    if system != null and "state" in system and system.state is Dictionary:
        var sys_crest := String(system.state.get("crest", ""))
        if not sys_crest.is_empty():
            crest_id = sys_crest
    SPOOL_CHROME.sync_hud_filigree(ui, energy, maximum, heal_cost, crest_id, is_hurt)


static func skill_readiness(ui: Node, item: Dictionary, remaining: float, active: bool) -> Dictionary:
    var cost := maxi(0, int(item.get("energy_cost", 0)))
    var energy := int(ui.level.player.energy) if ui.level != null and is_instance_valid(ui.level.player) else 0
    var detail := "需要 %d 绯线；当前 %d。" % [cost, energy]
    if remaining > 0.0:
        return {"text":"%.1fs" % remaining, "available":false, "detail":"冷却中。" + detail}
    if ui.level != null and is_instance_valid(ui.level.player) and ui.level.player.has_method("get_cast_readiness"):
        var action: Dictionary = ui.level.player.get_cast_readiness(String(item.get("id","")))
        if not bool(action.available):return {"text":action.text,"available":false,"detail":String(action.detail)+detail}
    if energy < cost:
        return {"text":"缺%d" % (cost - energy), "available":false, "detail":"绯线不足。" + detail}
    return {"text":ui._short_binding("skill_1") if active else "待切换", "available":true, "detail":detail}


static func refresh_tactical_cards(ui: Node, snapshot: Dictionary, build_state: Dictionary, system: Variant) -> void:
    var crest_id:=String(build_state.get("crest","crimson"))
    if ui.hud_crest.get_meta("crest_id","")!=crest_id:
        ui.hud_crest.set_meta("crest_id",crest_id)
        ui.hud_crest.texture=seal_icon_texture(crest_id)
    SPOOL_CHROME.sync_hud_crest(ui, crest_id)
    for index in ui.tactical_cards.size():
        var is_skill: bool=index<2
        var slot: int=index%2
        var equipped: Array=build_state.get("skills" if is_skill else "tools",[])
        var id:=String(equipped[slot]) if slot<equipped.size() else ""
        var family_id:="thread_skill" if is_skill else "tool"
        var dormant_reason: String = ui._family_slot_dormancy_reason(snapshot,family_id,slot,id)
        if ui.tactical_icons[index].get_meta("asset_id","")!=id:
            ui.tactical_icons[index].set_meta("asset_id",id)
            ui.tactical_icons[index].texture=seal_icon_texture(id)
        var next_name := "未装备" if is_skill else "未携带"
        var next_value := "—"
        var next_tooltip: String = String(ui.tactical_cards[index].tooltip_text)
        var next_modulate: Color = ui.tactical_icons[index].modulate
        var active = slot==int(build_state.get("active_skill_slot" if is_skill else "active_tool_slot",0)) and dormant_reason.is_empty()
        var slot_ready := false
        var slot_state_kind := "exhausted"
        for item in snapshot.get("skills" if is_skill else "tools",[]):
            if String(item.get("id",""))!=id:continue
            var item_name:=String(item.get("name",id))
            next_name=("休眠 · "+item_name) if not dormant_reason.is_empty() else item_name
            next_tooltip="未激活："+dormant_reason if not dormant_reason.is_empty() else item_name
            if not dormant_reason.is_empty():
                next_value=dormant_reason
                next_modulate=Color(0.45,0.45,0.45)
                slot_state_kind="dormant"
                break
            if is_skill:
                var remaining:=float(system.cooldowns.get(id,0)) if system!=null else 0.0
                var readiness: Dictionary = ui._skill_readiness(item,remaining,active)
                slot_ready = bool(readiness.available)
                next_value=String(readiness.text)
                next_tooltip=item_name+" · "+String(readiness.detail)
                next_modulate=Color.WHITE if readiness.available else Color(0.45,0.45,0.45)
                slot_state_kind = "ready" if slot_ready else ("cooldown" if remaining > 0.0 or next_value.ends_with("s") else "insufficient")
            else:
                var count := int(item.get("count",0))
                var readiness: Dictionary = ui.level.get_tool_readiness(id) if ui.level.has_method("get_tool_readiness") else {"available":count>0,"text":"" if count>0 else "已用尽","detail":""}
                slot_ready = bool(readiness.available)
                next_value=String(readiness.text) if not String(readiness.text).is_empty() else "× %d" % count
                next_tooltip=item_name+" · 剩余 %d / %d 次。" % [count,int(item.get("capacity",count))]+String(readiness.detail)
                next_modulate=Color.WHITE if bool(readiness.available) else Color(0.45,0.45,0.45)
                slot_state_kind = "ready" if slot_ready else ("exhausted" if count <= 0 else "cooldown")
        SPOOL_CHROME.sync_tactical_filigree(ui.tactical_cards[index], active, slot_ready, slot_state_kind, crest_id)
        var signature := "%s|%s|%s|%s" % [id, str(active), dormant_reason, str(slot_ready)]
        if ui.tactical_signatures[index]!=signature:
            ui.tactical_signatures[index]=signature
            ui.tactical_cards[index].set_meta("inscription_active",active)
            ui.tactical_cards[index].set_meta("slot_ready",slot_ready)
            ui.tactical_cards[index].get_child(0).queue_redraw()
        if ui.tactical_names[index].text != next_name:
            ui.tactical_names[index].text = next_name
        if ui.tactical_values[index].text != next_value:
            ui.tactical_values[index].text = next_value
        if ui.tactical_cards[index].tooltip_text != next_tooltip:
            ui.tactical_cards[index].tooltip_text = next_tooltip
        if ui.tactical_icons[index].modulate != next_modulate:
            ui.tactical_icons[index].modulate = next_modulate


## Layout only, after card contents and before occlusion. Occupancy is not
## readiness: keep equipped dormant/exhausted tools and do not renumber slots.
static func layout_populated_tactical_cards(ui: Node) -> void:
    var gameplay := String(ui.level.active_overlay).is_empty()
    var next_card := 0
    for index in ui.tactical_cards.size():
        var card: Control = ui.tactical_cards[index]
        var populated := not String(ui.tactical_icons[index].get_meta("asset_id", "")).is_empty()
        card.visible = gameplay and populated
        if populated:
            card.position.x = 28 + next_card * 105
            next_card += 1
