extends SceneTree
const LIFT=preload("res://scripts/cave_lift.gd")
const PROMPTS=preload("res://scripts/input_prompt_bindings.gd")
var checks:=0
var failures:=0
class Host extends Node2D:
    var player: CharacterBody2D
    var active_overlay:=""
    var world_loading:=false
    var sfx_played: Array[String]=[]
    func _play_sfx(key: String, _db: float = -7.0) -> void:
        sfx_played.append(key)
class Rider extends CharacterBody2D:
    var hp:=5
func _initialize() -> void:call_deferred("run")
func check(ok: bool,label: String) -> void:
    checks+=1;print("CHECK %s %s" % ["PASS" if ok else "FAIL",label])
    if not ok:failures+=1
func run() -> void:
    var existed:=InputMap.has_action("interact")
    if not existed:InputMap.add_action("interact")
    var bindings: Array=InputMap.action_get_events("interact").duplicate()
    InputMap.action_erase_events("interact")
    var key:=InputEventKey.new();key.keycode=KEY_E;InputMap.action_add_event("interact",key)
    PROMPTS.controller_device=-1
    var host:=Host.new();root.add_child(host)
    var rider:=Rider.new();rider.collision_layer=2;rider.collision_mask=1
    var body:=CollisionShape2D.new();var shape:=RectangleShape2D.new();shape.size=Vector2(34,80);body.shape=shape;body.position=Vector2(0,-40);rider.add_child(body)
    host.player=rider;host.add_child(rider);rider.position=Vector2(300,500)
    var lift:=LIFT.new();host.add_child(lift);lift.configure({"id":"lift_service_fixture","x":300,"top_y":100,"bottom_y":500,"speed":200},host);lift.set_physics_process(false)
    await physics_frame;await physics_frame
    check(lift.prompt.text.begins_with("E") and lift.landing_prompts[1].visible,"actual basket and landing prompts read remapped interaction key")
    var joy:=InputEventJoypadButton.new();joy.button_index=JOY_BUTTON_X;joy.device=-1;InputMap.action_add_event("interact",joy);PROMPTS.controller_device=7;lift._refresh_prompts()
    check(lift.prompt.text.contains("手柄 X"),"physical facility prompt follows active controller binding")
    PROMPTS.controller_device=-1
    check(not lift.request(Vector2.ZERO) and not lift.moving,"remote caller cannot activate physical facility")
    check(not lift.request(Vector2(NAN,500)) and not lift.request(Vector2(INF,500)),"non-finite caller coordinates rejected")
    check(lift.request(rider.position) and lift.moving and is_equal_approx(lift.travel_seconds(),2),"rider requests upper landing with actual distance divided by speed")
    check(host.sfx_played.has("lever"),"starting lift plays mechanical start SFX")
    var target:=lift.target_y
    check(lift.request(Vector2(300,100)) and lift.target_y==target and lift.last_request_text.contains("不会"),"repeated nearby call reports progress without reversing occupied basket")
    var start:=rider.position
    host.active_overlay="map";lift._physics_process(0.2)
    check(lift.basket.position.y==500 and rider.position==start and lift.prompt.text.contains("暂停"),"map/menu pauses actual basket and rider together")
    host.active_overlay="";host.world_loading=true;lift._physics_process(0.2)
    check(lift.basket.position.y==500,"region loading pauses physical transit")
    host.world_loading=false;rider.hp=0;lift._physics_process(0.2)
    check(lift.basket.position.y==500 and not lift.request(rider.position),"dead rider cannot start or advance service")
    rider.hp=5;lift._physics_process(NAN);lift._physics_process(-1)
    check(lift.basket.position.y==500,"invalid timing cannot corrupt physical coordinates")
    lift._physics_process(0.1)
    check(lift.basket.position.y==480 and rider.position.y==480 and lift.travel_seconds()<2,"actual basket and rider advance together and ETA falls")
    rider.velocity.y=-100;var jump_y:=rider.position.y;lift._physics_process(0.1)
    check(rider.position.y==jump_y and lift.basket.position.y==460,"jumping rider freely leaves moving basket")
    await _check_descent_obstruction()
    # Reset only this isolated mechanical fixture for a real collision sweep.
    lift.moving=false;lift.recall_trip=false;lift.basket.position.y=500;rider.position=Vector2(300,500);rider.velocity=Vector2.ZERO
    var ceiling:=StaticBody2D.new();ceiling.position=Vector2(300,340)
    var obstacle:=CollisionShape2D.new();var block:=RectangleShape2D.new();block.size=Vector2(200,20);obstacle.shape=block;ceiling.add_child(obstacle);host.add_child(ceiling)
    await physics_frame;await physics_frame
    host.sfx_played.clear()
    lift.request(rider.position)
    for unused in 20:lift._physics_process(0.05)
    check(lift.obstructed and not lift.moving and rider.position.y>=430 and lift.basket.position.y>=430,"actual rider-body sweep prevents carrying through a low ceiling")
    check(host.sfx_played.has("ui_menu_cancel"),"obstructed lift plays cancellation SFX")
    check(not rider.get_collision_exceptions().has(lift.basket) and lift.prompt.text.contains("清空笼顶"),"obstruction restores physical basket collision and explains retry")
    # Edge-riding rider (within 82px of center on 132px basket) still gets ceiling sweep.
    lift.moving=false;lift.obstructed=false;lift.basket.position.y=500;rider.position=Vector2(380,500);rider.velocity=Vector2.ZERO
    lift.request(rider.position)
    for unused in 20:lift._physics_process(0.05)
    check(lift.obstructed and not lift.moving and rider.position.y>=430,"edge rider on outer basket margin still triggers ceiling obstruction sweep")
    ceiling.free();await physics_frame;await physics_frame
    host.sfx_played.clear()
    check(lift.request(rider.position) and lift.target_y==100,"clearing obstruction resumes original requested destination")
    for unused in 50:lift._physics_process(0.05)
    check(not lift.moving and not lift.obstructed and rider.position.y==100 and lift.basket.position.y==100,"unblocked edge rider reaches exact physical upper landing")
    check(host.sfx_played.has("lever_latch"),"arriving lift plays landing latch SFX")
    check(lift.request(Vector2(300,500)) and lift.target_y==500 and not lift.recall_trip,"lower landing can call basket back while edge rider remains on board at normal speed")
    for unused in 50:lift._physics_process(0.05)
    check(rider.position.y==500 and not lift.moving,"physical descent retains edge rider without floor-loss jitter")
    rider.position=Vector2(450,100)
    check(lift.request(rider.position) and lift.target_y==100 and lift.recall_trip and is_equal_approx(lift.travel_seconds(),1.25),"unoccupied basket recalls faster from landing without changing boarded ETA")
    var unboarded:=rider.position
    for unused in 26:lift._physics_process(0.05)
    check(rider.position==unboarded and lift.basket.position.y==100 and not lift.moving,"faster empty recall arrives promptly without teleporting waiting player")
    var prompt_state_before: Array = lift._last_prompt_state.duplicate()
    for unused in 10:lift._physics_process(0.016)
    check(lift._last_prompt_state == prompt_state_before,"idle lift prompt state remains dirty-checked without redundant rewrites")
    # The moss shaft has a solid overhang on its west side. A caller can
    # still recall an empty basket, but must step in before being carried.
    var moss: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/demo_ch01_moss_bell_court.json"))
    var guided := LIFT.new();host.add_child(guided);guided.configure(moss.cave_lifts[0],host);guided.set_physics_process(false)
    rider.position = Vector2(guided.x - 62.0, guided.bottom_y)
    check(guided.request(rider.position) and not guided.moving and guided.last_request_text.contains("向右")
        and guided.prompt.text.contains("向右"),"C1 west overhang supplies a usable cue without starting a blocked trip")
    rider.position.x = guided.x - 66.0
    check(guided.request(rider.position) and not guided.moving,"C1 cell-floor overlap cannot start a squeezed trip")
    rider.position.x = guided.x - 42.0
    check(guided.request(rider.position) and not guided.moving, "C1 west safety margin stays outside the boarding lane")
    rider.position.x = guided.x - 41.0
    check(guided.request(rider.position) and guided.moving, "C1 keeps the previously usable x4259 boarding position")
    rider.position.x = guided.x - 66.0
    var overhang := StaticBody2D.new()
    var ledge := CollisionShape2D.new()
    var solid := RectangleShape2D.new()
    solid.size = Vector2(260, 36)
    ledge.shape = solid
    overhang.position = Vector2(4090, 1228)
    overhang.add_child(ledge)
    host.add_child(overhang)
    await physics_frame
    await physics_frame
    for unused in 250:
        guided._physics_process(1.0/60.0)
        if not guided.moving:
            break
    check(guided.obstructed and guided.prompt.text.contains("向右") and rider.position.y - 80.0 >= 1246.0 + 14.0,
        "moving left during ascent leaves enough space to step away from the overhang")
    rider.position.x = guided.x
    check(guided.request(rider.position) and guided.moving and not guided.recall_trip
        and not guided.prompt.text.contains("向右"),"C1 stepping into the open lane starts normal service")
    for unused in 250:guided._physics_process(1.0/60.0)
    check(is_equal_approx(guided.basket.position.y,guided.top_y),"C1 guide preserves centered ascent")
    check(guided.request(rider.position) and guided.target_y == guided.bottom_y, "centered descent starts at the upper landing")
    for unused in 250:
        guided._physics_process(1.0/60.0)
    check(is_equal_approx(rider.position.y, guided.bottom_y) and not guided.obstructed, "centered rider returns to the lower station")
    check(guided.request(rider.position), "centered ascent remains available")
    for unused in 250:
        guided._physics_process(1.0/60.0)
    rider.position = Vector2(guided.x - 63.0, guided.bottom_y)
    check(guided.request(rider.position) and guided.recall_trip and guided.moving,"C1 remote west landing still recalls an empty basket")
    host.free();await process_frame
    InputMap.action_erase_events("interact")
    for event in bindings:InputMap.action_add_event("interact",event)
    if not existed:InputMap.erase_action("interact")
    PROMPTS.controller_device=-1
    print("LIFT_SERVICE checks=%d failures=%d" % [checks,failures]);quit(1 if failures else 0)


func _check_descent_obstruction() -> void:
    # Same edge overlap as the Crown rib. A one-way floor catches the rider on descent.
    var host := Host.new()
    root.add_child(host)
    var rider := Rider.new()
    host.player = rider
    rider.collision_layer = 2
    var body := CollisionShape2D.new()
    var shape := RectangleShape2D.new()
    shape.size = Vector2(34, 84)
    body.shape = shape
    body.position.y = -42.0
    rider.add_child(body)
    host.add_child(rider)
    var lift := LIFT.new()
    host.add_child(lift)
    lift.configure({"id":"crown_edge", "x":2124, "top_y":700, "bottom_y":1496, "speed":300}, host)
    lift.set_physics_process(false)
    var ledge := StaticBody2D.new()
    var platform := CollisionShape2D.new()
    var box := RectangleShape2D.new()
    box.size = Vector2(40, 68)
    platform.shape = box
    platform.one_way_collision = true
    ledge.position = Vector2(2226, 1096)
    ledge.add_child(platform)
    host.add_child(ledge)
    lift.basket.position.y = lift.top_y
    rider.position = Vector2(2200, lift.top_y)
    await physics_frame
    await physics_frame
    check(lift.request(rider.position), "Crown edge rider starts a descent")
    for tick in 180:
        lift._physics_process(1.0 / 60.0)
        if not lift.moving:
            break
    check(lift.obstructed and not lift.moving and absf(rider.position.y - 1062) < 6
        and lift.prompt.text.contains("下行受阻") and lift.last_request_text.contains("移到笼中央再试"),
        "a one-way landing directs the rider to the middle on both notices")
    rider.position.x = lift.x
    check(lift.request(rider.position) and lift.target_y == lift.bottom_y, "a centered rider resumes descent")
    for tick in 180:
        lift._physics_process(1.0 / 60.0)
        if not lift.moving:
            break
    check(is_equal_approx(rider.position.y, lift.bottom_y) and not lift.obstructed
        and not lift.prompt.text.contains("受阻"), "descent reaches the lower landing and clears the cue")
    host.free()
    await physics_frame
