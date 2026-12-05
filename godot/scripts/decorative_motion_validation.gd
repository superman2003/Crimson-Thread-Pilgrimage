extends SceneTree
const LEVEL_HOST:=preload("res://scripts/level_host.gd")
const MOTION:=preload("res://scripts/decorative_motion.gd")
const SETTINGS:=preload("res://scripts/decorative_motion_settings.gd")
const ENDING:=preload("res://scripts/ending_aftermath_scene.gd")
const PROP:=preload("res://scripts/scene_history_prop.gd")
var checks:=0
var failures:=0
class Player extends Node2D:
    var hp:=4
    var grounded:=false
    var ui_input_locked:=false
    func is_on_floor() -> bool:return grounded
class Host extends Node2D:
    var world_loading:=false
    var chapter_transitioning:=false
    var active_overlay:=""
    var current_room_id:="room_a"
    var player:=Player.new()
    func _ready() -> void:add_child(player)
    func interaction_target(actor: Node) -> Node:return actor
class Shell extends Control:
    var settings:=Control.new()
    func _ready() -> void:add_child(settings)
    func _button(parent: Node,text: String,point: Vector2,dimensions: Vector2,callback: Callable) -> Button:
        var button:=Button.new();button.text=text;button.position=point;button.size=dimensions
        parent.add_child(button);button.pressed.connect(callback);return button
    func _label(parent: Node,text: String,point: Vector2,dimensions: Vector2,font_size: int) -> Label:
        var label:=Label.new();label.text=text;label.position=point;label.size=dimensions
        label.add_theme_font_size_override("font_size",font_size);parent.add_child(label);return label
func _initialize() -> void:call_deferred("run")
func check(ok: bool,label: String) -> void:
    checks+=1
    if not ok:failures+=1;push_error(label)
func run() -> void:
    var host:=Host.new();root.add_child(host)
    var actor:=Node2D.new();host.add_child(actor);actor.position=Vector2(100,180)
    var clock:=MOTION.new()
    for delta in [0.0,-1.0,INF,NAN]:check(not clock.step(actor,delta) and clock.elapsed==0,"invalid cosmetic delta cannot advance clock")
    check(clock.step(actor,0.04) and is_equal_approx(clock.elapsed,0.04),"visible decoration advances normal time")
    var time:=clock.elapsed
    for overlay in ["bag","map","dialogue","settings","ending_story"]:
        host.active_overlay=overlay
        check(not clock.step(actor,1.0) and clock.elapsed==time,"each real overlay freezes cosmetic time")
    host.active_overlay="";host.world_loading=true
    check(not clock.step(actor,0.04),"region load suspends decoration")
    host.world_loading=false;host.chapter_transitioning=true
    check(not clock.step(actor,0.04),"chapter transition suspends decoration")
    host.chapter_transitioning=false;host.player.hp=0
    check(not clock.step(actor,0.04),"death freezes cosmetic time")
    host.player.hp=4;host.hide()
    check(not clock.step(actor,0.04),"hidden ancestor blocks decoration")
    host.show();actor.hide()
    check(not clock.step(actor,0.04),"hidden decoration blocks time")
    actor.show();actor.position=Vector2(90000,90000)
    check(not clock.step(actor,0.04),"offscreen prop consumes no decorative time")
    actor.position=Vector2(100,180);MOTION.enabled=false
    check(not clock.step(actor,0.04) and clock.elapsed==time,"reduced motion freezes current pose")
    MOTION.enabled=true;clock.redraw_clock=0
    for index in 3:check(not clock.step(actor,1.0/120.0),"cosmetic redraw budget skips subframes")
    check(clock.step(actor,1.0/120.0),"thirtieth-second boundary redraws once")
    time=clock.elapsed;clock.step(actor,100.0)
    check(is_equal_approx(clock.elapsed-time,0.1),"long frame has bounded cosmetic advance")
    var plain:=Node2D.new();root.add_child(plain);host.remove_child(actor);plain.add_child(actor)
    check(LEVEL_HOST.of(actor)==plain and LEVEL_HOST.of(null)==null,"plain stub parent fallback and null guard preserved")
    check(clock.step(actor,0.04),"reparenting safely invalidates host property cache")
    plain.remove_child(actor);host.add_child(actor)
    check(clock.step(actor,0.04),"returning to world host resumes")
    # ISS-01: deeply nested region children must resolve the level host through region_root META.
    var region_root:=Node2D.new();region_root.name="Region";region_root.set_meta(LEVEL_HOST.META,host);host.add_child(region_root)
    var nested_layer:=Node2D.new();nested_layer.name="NestedLayer";region_root.add_child(nested_layer)
    var nested_actor:=Node2D.new();nested_layer.add_child(nested_actor);nested_actor.position=Vector2(140,180)
    var nested_clock:=MOTION.new()
    check(LEVEL_HOST.of(nested_actor)==host,"LEVEL_HOST.of walks ancestor chain to region_root host")
    check(nested_clock.step(nested_actor,0.04) and nested_clock.elapsed>0.0,"nested region decoration advances normally")
    var nested_time:=nested_clock.elapsed
    host.active_overlay="map"
    check(not nested_clock.step(nested_actor,0.08) and is_equal_approx(nested_clock.elapsed,nested_time),"map overlay freezes deeply nested region decoration")
    host.active_overlay="";host.world_loading=true
    check(not nested_clock.step(nested_actor,0.08) and is_equal_approx(nested_clock.elapsed,nested_time),"world load freezes deeply nested region decoration")
    host.world_loading=false;host.chapter_transitioning=true
    check(not nested_clock.step(nested_actor,0.08) and is_equal_approx(nested_clock.elapsed,nested_time),"chapter transition freezes deeply nested region decoration")
    host.chapter_transitioning=false;host.player.hp=0
    check(not nested_clock.step(nested_actor,0.08) and is_equal_approx(nested_clock.elapsed,nested_time),"player death freezes deeply nested region decoration")
    host.player.hp=4
    check(nested_clock.step(nested_actor,0.04) and nested_clock.elapsed>nested_time,"nested region decoration resumes once clear")
    # In the full project (outside the 8-file isolated contract), verify all three nested production decorations directly.
    if ResourceLoader.exists("res://scripts/greenhouse_rootrun_art.gd") and ResourceLoader.exists("res://scripts/ending_gates.gd") and ResourceLoader.exists("res://scripts/rain_foundry_service_art.gd"):
        var greenhouse_script=load("res://scripts/greenhouse_rootrun_art.gd")
        var ending_gates_script=load("res://scripts/ending_gates.gd")
        var foundry_script=load("res://scripts/rain_foundry_service_art.gd")
        var terrain_stub:=Node2D.new();terrain_stub.name="ChapterTerrain";region_root.add_child(terrain_stub)
        var branch_flex: Node2D=greenhouse_script.TreeCrownBranchFlex.new()
        branch_flex.set_process(false)
        branch_flex.configure(&"crown_up_a",Rect2(100,180,184,22))
        terrain_stub.add_child(branch_flex)
        var gate_area:=Area2D.new();gate_area.position=Vector2(260,180);region_root.add_child(gate_area)
        var gate_glow:=Line2D.new();gate_area.add_child(gate_glow)
        var gate_craft: Node2D=ending_gates_script.EndingGateCraft.new()
        gate_craft.set_process(false)
        gate_craft.configure("ending_a",Color(1.0,0.84,0.38,0.92),gate_glow)
        gate_area.add_child(gate_craft)
        var flat_stub:=Node2D.new();flat_stub.name="FlatMapArt";region_root.add_child(flat_stub)
        var wheel_ref: Node2D=foundry_script.WheelAxleReference.new()
        wheel_ref.name="FoundryWheelAxleRef";wheel_ref.position=Vector2(380,180);wheel_ref.set_process(false)
        flat_stub.add_child(wheel_ref)
        check(LEVEL_HOST.of(branch_flex)==host and LEVEL_HOST.of(gate_craft)==host and LEVEL_HOST.of(wheel_ref)==host,"all three nested production decorations resolve host through region_root")
        host.player.global_position=Vector2(192,180);host.player.grounded=true
        branch_flex._process(0.05);gate_craft._process(0.05);wheel_ref._process(0.05)
        check(float(branch_flex.get("elapsed"))>0.0 and float(branch_flex.get("flex"))>0.0,"nested TreeCrownBranchFlex advances and bends under grounded player")
        check(float(gate_craft.get("elapsed"))>0.0 and float(wheel_ref.get("elapsed"))>0.0,"nested EndingGateCraft and FoundryWheelAxleRef advance normally")
        var b_el:=float(branch_flex.get("elapsed"));var b_fx:=float(branch_flex.get("flex"))
        var g_el:=float(gate_craft.get("elapsed"));var w_el:=float(wheel_ref.get("elapsed"))
        host.active_overlay="map"
        branch_flex._process(0.08);gate_craft._process(0.08);wheel_ref._process(0.08)
        check(is_equal_approx(float(branch_flex.get("elapsed")),b_el) and is_equal_approx(float(branch_flex.get("flex")),b_fx),"map overlay freezes nested TreeCrownBranchFlex")
        check(is_equal_approx(float(gate_craft.get("elapsed")),g_el),"map overlay freezes nested EndingGateCraft")
        check(is_equal_approx(float(wheel_ref.get("elapsed")),w_el),"map overlay freezes nested FoundryWheelAxleRef")
        host.active_overlay="";host.world_loading=true
        branch_flex._process(0.08);gate_craft._process(0.08);wheel_ref._process(0.08)
        check(is_equal_approx(float(branch_flex.get("elapsed")),b_el) and is_equal_approx(float(gate_craft.get("elapsed")),g_el) and is_equal_approx(float(wheel_ref.get("elapsed")),w_el),"world_loading freezes all three nested decorations")
        host.world_loading=false;host.player.hp=0
        branch_flex._process(0.08);gate_craft._process(0.08);wheel_ref._process(0.08)
        check(is_equal_approx(float(branch_flex.get("elapsed")),b_el) and is_equal_approx(float(gate_craft.get("elapsed")),g_el) and is_equal_approx(float(wheel_ref.get("elapsed")),w_el),"player death freezes all three nested decorations")
        host.player.hp=4;host.player.grounded=false
        # R3 living-world modules: hidden_route_clue, reactive flora, surface VFX, atmosphere motes, and wind-reactive lamps/braziers.
        if ResourceLoader.exists("res://scripts/hidden_route_clue.gd") and ResourceLoader.exists("res://scripts/world_reactive_flora.gd") and ResourceLoader.exists("res://scripts/world_surface_vfx.gd") and ResourceLoader.exists("res://scripts/world_atmosphere_motes.gd"):
            var clue_script=load("res://scripts/hidden_route_clue.gd")
            var flora_script=load("res://scripts/world_reactive_flora.gd")
            var surface_script=load("res://scripts/world_surface_vfx.gd")
            var motes_script=load("res://scripts/world_atmosphere_motes.gd")
            var clue: Node2D=clue_script.new()
            clue.clue_id="validation_clue";clue.position=Vector2(220,180)
            region_root.add_child(clue);clue.set_process(false)
            check(LEVEL_HOST.of(clue)==host and clue.crack.size()==6,"hidden route clue resolves host and keeps static crack geometry")
            clue._process(0.05)
            check(clue.elapsed>0.0,"hidden route clue advances decorative clock when clear")
            var c_el: float=clue.elapsed
            host.active_overlay="map";clue._process(0.08)
            check(is_equal_approx(clue.elapsed,c_el),"map overlay freezes hidden route clue")
            host.active_overlay="";host.world_loading=true;clue._process(0.08)
            check(is_equal_approx(clue.elapsed,c_el),"world_loading freezes hidden route clue")
            host.world_loading=false;host.player.hp=0;clue._process(0.08)
            check(is_equal_approx(clue.elapsed,c_el),"player death freezes hidden route clue")
            host.player.hp=4;MOTION.enabled=false;clue._process(0.08)
            check(is_equal_approx(clue.elapsed,c_el) and clue.crack.size()==6,"reduced motion freezes hidden route clue while preserving static crack")
            MOTION.enabled=true;clue._process(0.05)
            check(clue.elapsed>c_el,"hidden route clue resumes cleanly when clear")
            var sample_chapter: Dictionary={
                "id":"demo_ch01_moss_bell_court",
                "boss":{"room_id":"boss_chamber"},
                "terrain":[{"id":"t0","surface":[[0,200],[420,200]]}],
                "platforms":[{"id":"p0","rect":[80,140,240,28],"material":"moss_stone","collision_role":"floor"}],
                "map_rooms":[{"id":"room_a"},{"id":"boss_chamber"}],
            }
            var surface_vfx: Node2D=surface_script.new()
            surface_vfx.configure("rain_foundry",sample_chapter)
            region_root.add_child(surface_vfx);surface_vfx.set_process(false)
            check(surface_vfx.emit_contact("land_heavy",Vector2(180,200),"wet_metal",1.0,1.0,false)>=7 and surface_vfx.active_particle_count()>=7,"WorldSurfaceVfx emits wet splash droplets and ripple into ring buffer")
            surface_vfx._process(0.05)
            check(surface_vfx.elapsed>0.0,"WorldSurfaceVfx advances active particles when clear")
            var sv_el: float=surface_vfx.elapsed
            host.active_overlay="map";surface_vfx._process(0.08)
            check(is_equal_approx(surface_vfx.elapsed,sv_el),"map overlay freezes WorldSurfaceVfx")
            host.active_overlay=""
            check(surface_vfx.emit_contact("footstep",Vector2(180,200),"wet_metal",1.0,1.0,true)==0,"reduced flash suppresses rapid continuous footstep spray")
            check(surface_vfx.emit_contact("land_heavy",Vector2(180,200),"wet_metal",1.0,1.0,true)==1,"reduced flash downgrades heavy landing into a restrained contact mark")
            var flora: Node2D=flora_script.new()
            flora.configure("moss_cavern",sample_chapter)
            region_root.add_child(flora);flora.set_process(false)
            var motes: Node2D=motes_script.new()
            motes.configure("rain_foundry",sample_chapter)
            flat_stub.add_child(motes);motes.set_process(false)
            flora.bind_peers(surface_vfx,motes,flat_stub)
            check(flora.cluster_count>0,"WorldReactiveFoliage deterministically generates spring flora from terrain/platforms")
            surface_vfx.clear_particles()
            motes._process(0.05)
            check(motes.elapsed>0.0 and motes.active_mote_count==48,"WorldAtmosphereMotes steps 48 motes in normal rooms")
            var target_pt: Vector2=flora.cluster_position(0)
            var affected: int=flora.apply_wind_impulse(target_pt,Vector2(720,0),120.0,true)
            flora._process(0.05)
            check(affected>0 and flora.max_abs_angle()>0.04 and flora.cluster_cut_ratio(0)<1.0,"blade wind sweeps reactive flora and trims struck stalks")
            check(surface_vfx.active_particle_count()>=2,"blade wind injects cut foliage debris into WorldSurfaceVfx")
            check(motes.apply_wind_impulse(Vector2(180,180),Vector2(720,0),600.0,true)>0 and motes.swirl_energy()>0.0,"blade wind perturbs atmospheric motes with vortex swirl")
            host.current_room_id="boss_chamber";motes._process(0.05)
            check(motes.active_mote_count==24,"boss room reduces atmospheric mote density by 50%")
            host.current_room_id="room_a"
            var f_el: float=flora.elapsed;var m_el: float=motes.elapsed
            host.active_overlay="map";flora._process(0.08);motes._process(0.08)
            check(is_equal_approx(flora.elapsed,f_el) and is_equal_approx(motes.elapsed,m_el),"map overlay freezes reactive flora and atmospheric motes")
            host.active_overlay="";host.world_loading=true;flora._process(0.08);motes._process(0.08)
            check(is_equal_approx(flora.elapsed,f_el) and is_equal_approx(motes.elapsed,m_el),"world_loading freezes reactive flora and atmospheric motes")
            host.world_loading=false;host.player.hp=0;flora._process(0.08);motes._process(0.08)
            check(is_equal_approx(flora.elapsed,f_el) and is_equal_approx(motes.elapsed,m_el),"player death freezes reactive flora and atmospheric motes")
            host.player.hp=4;MOTION.enabled=false;flora._process(0.08);motes._process(0.08)
            check(is_equal_approx(flora.elapsed,f_el) and is_equal_approx(flora.max_abs_angle(),0.0) and is_equal_approx(motes.elapsed,m_el),"reduced motion settles reactive flora to rest and freezes motes")
            check(not motes.visible and not (motes.get_node("NearAtmosphereMotes") as Node2D).visible,"reduced motion explicitly hides atmospheric mote drawers including z=11 foreground")
            MOTION.enabled=true;flora._process(0.05);motes._process(0.05)
            check(motes.visible and (motes.get_node("NearAtmosphereMotes") as Node2D).visible,"re-enabling decorative motion restores atmospheric mote drawers")
            var ui_lock_f_el: float=flora.elapsed;var ui_lock_m_el: float=motes.elapsed;var ui_lock_sv_el: float=surface_vfx.elapsed
            host.player.ui_input_locked=true;flora._process(0.08);surface_vfx._process(0.08);motes._process(0.08)
            check(is_equal_approx(flora.elapsed,ui_lock_f_el) and is_equal_approx(surface_vfx.elapsed,ui_lock_sv_el) and is_equal_approx(motes.elapsed,ui_lock_m_el),"player.ui_input_locked freezes flora, surface VFX, and motes even without active_overlay")
            host.player.ui_input_locked=false
            # Mid-run DECORATIVE_MOTION toggle + room/viewport pan + offscreen spring sleep regression.
            var wide_chapter: Dictionary={
                "id":"demo_ch05_obsidian_pilgrim_road",
                "boss":{"room_id":"boss_chamber"},
                "terrain":[{"id":"t_wide","surface":[[0,200],[12800,200]]}],
                "platforms":[
                    {"id":"p_near","rect":[120,140,360,32],"material":"obsidian_basalt","collision_role":"floor"},
                    {"id":"p_far","rect":[11800,140,720,32],"material":"obsidian_basalt","collision_role":"floor"},
                ],
                "map_rooms":[{"id":"room_a"},{"id":"room_b"},{"id":"boss_chamber"}],
            }
            var saved_xform: Transform2D=root.canvas_transform
            MOTION.enabled=false
            root.canvas_transform=Transform2D(0.0,Vector2(-11600.0,0.0))
            var flora_wide: Node2D=flora_script.new()
            flora_wide.configure("obsidian_pilgrim",wide_chapter)
            region_root.add_child(flora_wide);flora_wide.set_process(false)
            var motes_wide: Node2D=motes_script.new()
            motes_wide.configure("obsidian_pilgrim",wide_chapter)
            flat_stub.add_child(motes_wide);motes_wide.set_process(false)
            flora_wide._process(0.05)
            check(flora_wide.cluster_count>90 and flora_wide.visible_cluster_count()>0 and is_equal_approx(flora_wide.max_abs_angle(),0.0),"entering far room with DECORATIVE_MOTION off still populates viewport clusters at zero angle")
            check(not motes_wide.visible and not (motes_wide.get_node("NearAtmosphereMotes") as Node2D).visible,"entering region with DECORATIVE_MOTION off starts with motes hidden")
            MOTION.enabled=true
            root.canvas_transform=Transform2D.IDENTITY
            flora_wide._process(0.05);motes_wide._process(0.05)
            check(motes_wide.visible and (motes_wide.get_node("NearAtmosphereMotes") as Node2D).visible and flora_wide.max_abs_angle()>0.002,"enabling DECORATIVE_MOTION animates visible Room A flora and reveals motes")
            # Pan viewport far right: previously-animated Room A clusters must damp to 0 without wind_bias/sin forcing and sleep.
            root.canvas_transform=Transform2D(0.0,Vector2(-11600.0,0.0))
            for _step_i in 45:
                flora_wide._process(0.04)
            check(flora_wide.active_spring_count==flora_wide.visible_cluster_count() and flora_wide.active_spring_count<flora_wide.cluster_count/2,"offscreen flora clusters skip breeze forcing and enter damped zero-velocity sleep")
            # Emit flying droplets + 1 static mark, then disable DECORATIVE_MOTION mid-run and pan viewport to another room.
            surface_vfx.clear_particles()
            check(surface_vfx.emit_contact("land_heavy",Vector2(180,200),"wet_metal",1.0,1.0,false)>=7,"setup in-flight droplets before mid-run reduced-motion toggle")
            check(surface_vfx.emit_contact("land_light",Vector2(180,200),"wet_metal",1.0,1.0,true)==1,"setup static contact mark alongside in-flight droplets")
            MOTION.enabled=false
            root.canvas_transform=Transform2D.IDENTITY
            surface_vfx._process(0.05);flora_wide._process(0.05);motes_wide._process(0.05)
            check(surface_vfx.active_particle_count()==1,"disabling DECORATIVE_MOTION immediately purges non-mark mid-air droplets while keeping static mark")
            for _fade_i in 3:
                surface_vfx._process(0.1)
            check(surface_vfx.active_particle_count()==0,"remaining static contact mark expires cleanly to zero")
            var first_vis_x: float=flora_wide.cluster_position(flora_wide._visible_ids[0]).x if flora_wide.visible_cluster_count()>0 else INF
            check(flora_wide.visible_cluster_count()>0 and first_vis_x<1600.0 and is_equal_approx(flora_wide.max_abs_angle(),0.0),"changing rooms while DECORATIVE_MOTION is off updates visible static flora to the new room")
            check(not motes_wide.visible and not (motes_wide.get_node("NearAtmosphereMotes") as Node2D).visible,"mid-run DECORATIVE_MOTION off hides foreground and midground motes across room travel")
            root.canvas_transform=saved_xform
            MOTION.enabled=true
            flora_wide.free();motes_wide.free()
        if ResourceLoader.exists("res://scripts/first_court_presentation.gd") and ResourceLoader.exists("res://scripts/obsidian_switchback_art.gd"):
            var fc_script=load("res://scripts/first_court_presentation.gd")
            var ob_script=load("res://scripts/obsidian_switchback_art.gd")
            var lamp: Node2D=fc_script.PathLamp.new()
            lamp.position=Vector2(180,180);flat_stub.add_child(lamp);lamp.set_process(false)
            lamp.apply_wind_impulse(1.0,1.2);lamp._process(0.05)
            check(lamp.get_child_count()==1 and absf(float(lamp.get("flame_lean")))>0.01,"PathLamp flame leans under blade wind without changing child count")
            MOTION.enabled=false;lamp._process(0.05)
            check(is_equal_approx(float(lamp.get("flame_lean")),0.0),"reduced motion zeroes PathLamp flame lean")
            MOTION.enabled=true
            var brazier: Node2D=ob_script.SwitchbackBrazierBack.new()
            var brazier_items: Array[Dictionary]=[{"room":"upper_switchback","base":Vector2(200,220),"target_a":Vector2(300,180),"target_b":Vector2(380,180)}]
            brazier.set("items",brazier_items)
            flat_stub.add_child(brazier);brazier.set_process(false)
            brazier.apply_wind_impulse(Vector2(200,186),1.0,120.0,1.3);brazier._process(0.05)
            check(brazier.get_child_count()==0 and brazier.max_flame_lean()>0.01,"SwitchbackBrazierBack flame leans under blade wind with zero children")
            MOTION.enabled=false;brazier._process(0.05)
            check(is_equal_approx(brazier.max_flame_lean(),0.0),"reduced motion zeroes SwitchbackBrazierBack flame lean")
            MOTION.enabled=true
    region_root.free()
    var ending:=ENDING.new();host.add_child(ending);ending.set_process(false);ending.position=Vector2(100,180)
    var prop:=PROP.new();prop.entry={"look":"pump_manifold","role":"artifact","title":"泵渠旧物"}
    host.add_child(prop);prop.set_process(false);prop.position=Vector2(200,180)
    ending._process(0.04);prop._process(0.04)
    check(ending.elapsed>0 and prop.elapsed>0,"both real production decorations use active clock")
    var ending_time:=ending.elapsed;var prop_time:=prop.elapsed
    var transform:=prop.transform;var layer:=prop.collision_layer;var mask:=prop.collision_mask
    var shape: CollisionShape2D=prop.get_child(1)
    var size: Vector2=shape.shape.size
    MOTION.enabled=false;ending._process(2);prop._process(2)
    check(ending.elapsed==ending_time and prop.elapsed==prop_time,"actual production poses freeze without rewinding")
    check(prop.transform==transform and prop.collision_layer==layer and prop.collision_mask==mask and shape.shape.size==size,"motion preference cannot move interaction geometry")
    check(prop.inspection_focused and prop.inspection_caption.visible,"stationary artifact remains inspectable")
    prop.mark_seen()
    check(prop.seen and prop.inspection_text().begins_with("已记下"),"stationary artifact can still record discovery")
    MOTION.enabled=true;host.active_overlay="bag";ending._process(2);prop._process(2)
    check(ending.elapsed==ending_time and prop.elapsed==prop_time and not prop.inspection_caption.visible,"overlay freeze retains interaction hiding policy")
    host.active_overlay="";prop.entry={"look":"pump_manifold","role":"witness","room_id":"room_b"}
    prop._process(0.04)
    check(not prop.visible and prop.elapsed==prop_time,"hidden witness cannot animate or reveal itself")
    host.current_room_id="room_b";prop._process(0.04)
    check(prop.visible and prop.elapsed>prop_time,"known-room witness resumes normally")
    var shell:=Shell.new();root.add_child(shell);SETTINGS.install(shell);SETTINGS.install(shell)
    check(shell.get_child_count()==2,"settings reinstallation does not duplicate controls")
    var settings=shell.get_node("DecorativeMotionSettings")
    settings.store.path="user://motion_fixture.json"
    settings.store.writer=func(_data: Dictionary):return ERR_CANT_CREATE
    settings.toggle()
    check(not MOTION.enabled and settings.dirty and settings.notice.contains("未保存"),"runtime toggle and failed persistence are distinguished")
    settings.store.writer=func(_data: Dictionary):return OK
    settings.save()
    check(not settings.dirty and settings.retry.disabled,"explicit save retry preserves chosen motion state")
    shell.settings.hide();settings.toggle()
    check(not MOTION.enabled,"hidden settings callback cannot toggle global preference")
    settings.store.writable=false;shell.settings.show();settings.toggle()
    check(MOTION.enabled and settings.dirty,"quarantined settings remain runtime adjustable without overwriting")
    check(settings.button.position.x>=600 and settings.retry.get_rect().end.x<919,"controls stay between title and back button")
    var durable:=preload("res://scripts/journey_desk_store.gd").new();durable.configure("decorative_motion","installation")
    check(durable.write({"enabled":false}),"real preference stored atomically")
    shell.free();await process_frame
    shell=Shell.new();root.add_child(shell);SETTINGS.install(shell)
    check(not MOTION.enabled,"new UI restores exact disabled preference")
    shell.free();await process_frame
    var file:=FileAccess.open(durable.path,FileAccess.WRITE);file.store_string("broken");file.close()
    var bytes:=FileAccess.get_file_as_bytes(durable.path)
    shell=Shell.new();root.add_child(shell);SETTINGS.install(shell)
    settings=shell.get_node("DecorativeMotionSettings")
    check(not settings.store.writable and settings.notice.contains("损坏"),"damaged motion record remains visible and quarantined")
    check(FileAccess.get_file_as_bytes(durable.path)==bytes,"bad motion file bytes preserved")
    shell.free();await process_frame
    DirAccess.remove_absolute(ProjectSettings.globalize_path(durable.path))
    actor.queue_free();check(not clock.step(actor,0.04),"queued actor cannot advance cosmetic clock")
    plain.free();host.free();await process_frame;MOTION.enabled=true
    print("DECORATIVE_MOTION checks=%d failures=%d" % [checks,failures])
    quit(0 if failures==0 else 1)
