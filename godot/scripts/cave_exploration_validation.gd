extends SceneTree
const LEVEL_HOST := preload("res://scripts/level_host.gd")

var failures := 0
var checks := 0
var capture := false

func _initialize() -> void:
    capture="--capture" in OS.get_cmdline_user_args()
    call_deferred("_run")

func check(condition: bool, message: String) -> void:
    checks+=1
    if not condition:
        failures+=1
        push_error(message)

func snap(scene: Node, label: String) -> void:
    if not capture:return
    var camera: Camera2D=scene.player.get_node("Camera2D")
    camera.reset_smoothing();camera.force_update_scroll()
    await process_frame
    await RenderingServer.frame_post_draw
    DirAccess.make_dir_recursive_absolute("res://../artifacts/cave_exploration")
    root.get_texture().get_image().save_png("res://../artifacts/cave_exploration/"+label+".png")

func _run() -> void:
    var ids: Array=["demo_ch01_moss_bell_court","demo_ch02_rain_foundry_canal","demo_ch03_saltwhite_archive","demo_ch04_broken_string_greenhouse","demo_ch05_obsidian_pilgrim_road","demo_ch06_silent_crown_core"]
    for id in ids:
        var scene: Node=load("res://scenes/Main.tscn").instantiate()
        scene.config_path="res://data/"+String(id)+".json"
        root.add_child(scene)
        await preload("res://scripts/world_ready_validation_helper.gd").wait_for(scene)
        for i in range(15):await physics_frame
        check(scene.cave_world!=null,String(id)+" cave installed")
        check(scene.cave_world.solid_rects.size()>80,String(id)+" solid rock envelope")
        check(not scene.cave_world.intersects_rect(Rect2(scene.player.global_position+Vector2(-17,-84),Vector2(34,84))),String(id)+" spawn not buried")
        check(scene.cave_lifts.size()>=1 and scene.cave_lifts.size()==scene.config.get("cave_lifts",[]).size(),String(id)+" every authored lift installed")
        check(not scene.cave_world.fog.visible,String(id)+" chapter entrance has normal visibility")
        await snap(scene,String(id)+"_entry")
        # Clear incidental combat while traversing geometry.
        for actor in get_nodes_in_group("enemy"):
            if LEVEL_HOST.owns(scene, actor):actor.set_physics_process(false)
        scene.player.set_physics_process(false)
        scene.player.debug_invulnerable=true
        for interactive in scene.config.interactives:
            if String(interactive.kind)=="lever":
                scene._activate_lever(LEVEL_HOST.find(scene, String(interactive.id)))
                break
        check(scene.boss_unlocked and scene.enemy_defeated==0,String(id)+" exploration lever opens boss route without a kill quota")
        scene.player.velocity=Vector2.ZERO
        for terrain in scene.chapter_terrain.landforms:
            if String(terrain.kind)=="tunnel":
                var p: Array=terrain.surface[0]
                scene.player.global_position=Vector2(float(p[0])+90,float(p[1]))
                await snap(scene,String(id)+"_cave")
                break
        # Every lift, including those that replace former jump ladders (W02).
        for lift: Node in scene.cave_lifts:
            scene.player.global_position=Vector2(lift.x,lift.bottom_y)
            scene.player.velocity=Vector2.ZERO
            scene.player.set_physics_process(true)
            for i in range(10):await physics_frame
            check(scene.player.is_on_floor(),String(id)+" live player settles on basket before ascent")
            check(lift.request(scene.player.global_position),String(id)+" lift accepts rider")
            var rock_clear:=true
            for i in range(ceili((lift.bottom_y-lift.top_y)/lift.speed*60)+8):
                await physics_frame
                rock_clear=rock_clear and not scene.cave_world.intersects_rect(Rect2(scene.player.global_position+Vector2(-17,-84),Vector2(34,83)))
            check(not lift.moving,String(id)+" lift reaches upper landing")
            check(absf(scene.player.global_position.y-lift.top_y)<4,String(id)+" rider reaches upper landing without teleport")
            check(rock_clear,String(id)+" lift shaft keeps rider outside rock")
            await snap(scene,String(id)+"_lift")
            if String(lift.name)=="ch01_cave_lift":
                var platform_edge := 4240.0
                var landing_grounded := true
                Input.action_press("move_left")
                for i in range(28):
                    await physics_frame
                    landing_grounded=landing_grounded and scene.player.is_on_floor()
                Input.action_release("move_left")
                check(landing_grounded and scene.player.global_position.x<platform_edge-24.0, String(id)+" upper basket exits west onto solid belfry without a jump")
                Input.action_press("move_right")
                for i in range(30):
                    await physics_frame
                    landing_grounded=landing_grounded and scene.player.is_on_floor()
                Input.action_release("move_right")
                for i in range(8):await physics_frame
                check(landing_grounded and absf(scene.player.global_position.x-lift.x)<45.0, String(id)+" belfry walks back to the upper basket without a jump")
            scene.player.set_physics_process(true)
            check(lift.request(Vector2(lift.x,lift.bottom_y)),String(id)+" lower landing can call basket back")
            for i in range(ceili((lift.bottom_y-lift.top_y)/lift.speed*60)+8):await physics_frame
            check(absf(lift.basket.position.y-lift.bottom_y)<1,String(id)+" basket returns to lower landing")
            check(absf(scene.player.global_position.y-lift.bottom_y)<12,String(id)+" live player physics rides down to the lower landing")
            if String(lift.name) in ["ch02_pendulum_lift", "ch04_cave_lift"]:
                # Check close to both deck edges, not only near the middle. A
                # rider's body is wider than the remaining deck at these offsets.
                if String(lift.name) == "ch02_pendulum_lift":
                    check(scene.locked_gate_bodies.has("gate_hook_chain"),
                        "The chain gate is still locked for the first pendulum ride")
                var travel_frames := ceili((lift.bottom_y-lift.top_y)/lift.speed*60)+8
                for offset: float in [-60.0, 60.0]:
                    var edge := "%s %s edge" % [lift.name, "left" if offset < 0.0 else "right"]
                    scene.player.global_position = Vector2(lift.x + offset, lift.bottom_y)
                    scene.player.velocity = Vector2.ZERO
                    for i in range(8): await physics_frame
                    check(scene.player.is_on_floor(), edge + ": rider stands on the lower deck")
                    check(lift.request(scene.player.global_position), edge + ": cage accepts the rider")
                    for i in range(travel_frames): await physics_frame
                    var reached_top: bool = not lift.obstructed and absf(lift.basket.position.y-lift.top_y)<1 \
                        and absf(scene.player.global_position.y-lift.top_y)<4
                    check(reached_top, edge + ": rider can ascend the entire shaft")
                    if not reached_top:
                        break
                    check(lift.request(scene.player.global_position), edge + ": rider can request descent")
                    for i in range(travel_frames): await physics_frame
                    check(not lift.obstructed and absf(lift.basket.position.y-lift.bottom_y)<1
                        and absf(scene.player.global_position.y-lift.bottom_y)<4,
                        edge + ": rider can descend the entire shaft")
        scene.player.set_physics_process(false)
        var lift: Node=scene.cave_lifts[0]
        check(not lift.request(Vector2.ZERO),String(id)+" remote lift activation rejected")
        # Exercise a newly joined route in both directions without jump input.
        var links: Array=[]
        for t in scene.chapter_terrain.landforms:
            if bool(t.get("cave_walk_link",false)):links.append(t)
        check(not links.is_empty(),String(id)+" walking route added")
        var surface: Array=links[0].surface
        var a:=Vector2(float(surface[0][0]),float(surface[0][1]))
        var b:=Vector2(float(surface[-1][0]),float(surface[-1][1]))
        var probe:=CharacterBody2D.new()
        probe.collision_layer=0;probe.collision_mask=1;probe.floor_snap_length=18;probe.floor_constant_speed=true
        var collider:=CollisionShape2D.new()
        var shape:=RectangleShape2D.new();shape.size=Vector2(30,80)
        collider.shape=shape;collider.position=Vector2(0,-40)
        probe.add_child(collider);scene.add_child(probe)
        for direction in [1,-1]:
            probe.global_position=Vector2(a.x+4,a.y-2) if direction==1 else Vector2(b.x-4,b.y-2)
            probe.velocity=Vector2.ZERO
            for i in range(ceili((b.x-a.x)/4)+6):
                await physics_frame
                probe.velocity=Vector2(direction*240,probe.velocity.y+1850.0/60)
                probe.move_and_slide()
            check(probe.global_position.x>b.x-5 if direction==1 else probe.global_position.x<a.x+5,String(id)+" new ground crosses without jump "+str(direction)+" at "+str(probe.global_position)+" target "+str(a)+" -> "+str(b))
            check(probe.is_on_floor(),String(id)+" remains grounded "+str(direction))
        probe.queue_free()
        # Real physics sight rays terminate in opaque cave mass.
        var rock: Rect2=scene.cave_world.solid_rects[0]
        var center:=rock.get_center()
        var query:=PhysicsRayQueryParameters2D.create(center-Vector2(rock.size.x+50,0),center,16)
        check(not scene.get_world_2d().direct_space_state.intersect_ray(query).is_empty(),String(id)+" rock blocks sight ray")
        check(scene.cave_world.shader_material!=null,String(id)+" sight material installed")

        # Ordinary rooms are readable; darkness requires an explicit room/chapter setting.
        var original_room_id: String=scene.current_room_id
        var original_visibility: String=scene.cave_world.default_visibility
        for authored_room in scene.config.map_rooms:
            if String(authored_room.get("visibility","normal"))!="dark":continue
            scene.player.global_position=scene._room_layout_rect(authored_room).get_center()
            scene._update_room_visit()
            scene.cave_world._process(0.0)
            check(scene.current_room_id==String(authored_room.id),String(id)+" authored dark cave is detected from player position")
            check(scene.cave_world.fog.visible,String(id)+" authored dark cave enables limited visibility")

        scene.current_room_id="unconfigured_vault_grotto"
        scene.cave_world._process(0.0)
        check(not scene.cave_world.fog.visible,String(id)+" unconfigured room names never enable darkness")
        var normal_room: Dictionary={"id":"visibility_test_normal","visibility":"normal"}
        var dark_room: Dictionary={"id":"visibility_test_dark","visibility":"dark","vision_radius":280}
        scene.config.map_rooms.append(normal_room)
        scene.config.map_rooms.append(dark_room)
        scene.current_room_id=String(dark_room.id)
        scene.cave_world._process(0.0)
        check(scene.cave_world.fog.visible,String(id)+" explicit dark room enables sight mask")
        check(is_equal_approx(float(scene.cave_world.shader_material.get_shader_parameter("radius")),280.0),String(id)+" dark room uses configured radius")
        scene.current_room_id=String(normal_room.id)
        scene.cave_world._process(0.0)
        check(not scene.cave_world.fog.visible,String(id)+" leaving dark room restores full visibility")
        scene.cave_world.default_visibility="dark"
        scene.current_room_id="unconfigured_room"
        scene.cave_world._process(0.0)
        check(scene.cave_world.fog.visible,String(id)+" chapter can explicitly opt into darkness")
        scene.current_room_id=String(normal_room.id)
        scene.cave_world._process(0.0)
        check(not scene.cave_world.fog.visible,String(id)+" normal room overrides dark chapter")
        scene.config.map_rooms.erase(normal_room)
        scene.config.map_rooms.erase(dark_room)
        scene.cave_world.default_visibility=original_visibility
        scene.current_room_id=original_room_id
        scene.cave_world._process(0.0)

        scene.queue_free()
        for i in range(3):await process_frame
    print("CAVE_EXPLORATION_VALIDATION chapters=6 checks=%d failures=%d"%[checks,failures])
    quit(0 if failures==0 else 1)
