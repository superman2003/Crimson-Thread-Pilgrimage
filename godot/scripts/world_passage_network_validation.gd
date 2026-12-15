extends SceneTree
const LEVEL_HOST := preload("res://scripts/level_host.gd")
## All registered connectors: real player physics, fixture placement only at mouths.
const PASSAGE := preload("res://scripts/world_passage.gd")
const ROUTES := preload("res://scripts/world_routes.gd")
const STATE := preload("res://scripts/world_state.gd")
const WAYFINDING := preload("res://scripts/world_wayfinding.gd")
const UI_LANGUAGE := preload("res://scripts/ui_language.gd")
const SAVE := "user://passage_network_validation.json"
const EXPECTED_INTERACT_MOUTHS := [
    "moss_rain_pipe",
    "rain_archive_riser",
    "upgrade_archive_obsidian_branch_a",
    "upgrade_archive_obsidian_branch_b",
    "upgrade_greenhouse_crown_branch_b",
    "upgrade_obsidian_rain_return_a",
    "upgrade_obsidian_rain_return_b",
]
var scene: Node
var checks := 0
var failures: Array[String] = []
var roundtrips := 0

func _initialize() -> void: call_deferred("_run")
func check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures.append(label)
        push_error(label)
func frames(count: int = 1) -> void:
    for tick in count:
        await physics_frame
        await process_frame
func release() -> void:
    for action in ["move_left","move_right","close_overlay"]:
        if InputMap.has_action(action): Input.action_release(action)
func clean() -> void:
    for suffix in ["",".bak",".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE+suffix))
func spawn_region(region: String, point: Vector2) -> void:
    release()
    if is_instance_valid(scene):
        scene.free()
        await frames(3)
    clean()
    scene=load("res://scenes/World.tscn").instantiate()
    scene.world_resume=false
    scene.world_save_path=SAVE
    scene.config_path=ROUTES.config_path(region)
    scene.entry_spawn_override_enabled=true
    scene.entry_spawn_override=point
    root.add_child(scene)
    await preload("res://scripts/world_ready_validation_helper.gd").wait_for(scene)
    current_scene=scene
    scene.process_mode=Node.PROCESS_MODE_DISABLED

var walk_loading_frames := 0
var walk_cue_hidden := false

func walk(direction: int) -> bool:
    release()
    Input.action_press("move_right" if direction>0 else "move_left")
    scene.player.process_mode=Node.PROCESS_MODE_ALWAYS
    var previous: Vector2=scene.player_world_position()
    var max_step := 0.0
    var movement_frames := 0
    var loading_deadline := 0
    walk_loading_frames = 0
    walk_cue_hidden = false
    while movement_frames < 5400:
        await frames()
        if scene.world_loader.loading_canvas != null: walk_loading_frames += 1
        if not scene.world_passage.settling:
            movement_frames += 1
            scene.world_passage.step()
        if scene.world_passage.settling:
            scene.player.process_mode=Node.PROCESS_MODE_INHERIT
            # Simulation frames can outpace cold texture workers. Preserve
            # the physics budget and give terminal IO its own wall deadline.
            if loading_deadline == 0: loading_deadline = Time.get_ticks_msec() + 15000
            if Time.get_ticks_msec() >= loading_deadline: break
        var point: Vector2=scene.player_world_position()
        max_step=maxf(max_step,point.distance_to(previous))
        previous=point
        var cue: Node2D = scene.world_passage.passage_cue
        if cue != null and not cue.visible and (scene.player.global_position - scene.world_passage.cue_entry_point).dot(Vector2(direction, 0)) >= PASSAGE.CUE_CLEAR_DISTANCE:
            walk_cue_hidden = true
        if not scene.world_passage.active: break
    release()
    scene.player.process_mode=Node.PROCESS_MODE_INHERIT
    check(max_step<35,"World position stays continuous during physical walk/terminal rebase")
    if scene.world_passage.active:
        print("PASSAGE_STUCK route=",scene.world_passage.route.id," player=",scene.player.global_position," target=",scene.world_passage.destination_point," floor=",scene.player.is_on_floor()," settling=",scene.world_passage.settling," loader=",scene.world_loader.phase)
    return not scene.world_passage.active

func _run() -> void:
    var definitions := PASSAGE.routes()
    check(definitions.size()==6,"Six physical links connect the six-region network")
    var interact_mouths_checked: Array[String] = []
    for route in definitions:
        var portal: Dictionary=ROUTES.portal(String(route.a.region),String(route.a.portal))
        await spawn_region(String(route.a.region),Vector2(portal.position[0],portal.position[1]))
        var passage: Node=scene.world_passage
        var host_id: int=scene.get_instance_id()
        var player_id: int=scene.player.get_instance_id()
        var build_id: int=scene.build_system.get_instance_id()
        var required := String(portal.get("required_ability",""))
        if not required.is_empty():
            check(not passage.begin(String(portal.id)),String(route.id)+": missing ability blocks physical entry")
        for ability in ["silk_wall_grip","double_thread_jump","lantern_phase"]:
            scene._add_inventory_item(ability,1,false)
        scene._sync_player_abilities()
        scene._refresh_world_portals()
        scene.player.hp=3
        scene.player.energy=41
        scene.currency_count=97
        for side in ["a","b"]:
            var mouth: Dictionary=route[side]
            var other: Dictionary=route["b" if side=="a" else "a"]
            var area: Node=LEVEL_HOST.find(scene, String(mouth.portal))
            scene.player.global_position=area.global_position
            scene.player.velocity=Vector2.ZERO
            scene.world_platforms.warm(scene,area.global_position)
            scene.cave_world.warm_collision_focus(area.global_position)
            scene.chapter_terrain.warm_focus(area.global_position)
            scene.player.process_mode=Node.PROCESS_MODE_ALWAYS
            await frames(12)
            var glyph: String=PASSAGE.glyph(String(mouth.region),String(mouth.portal))
            var direction := 1 if glyph=="→" else -1
            var expected_dir := Vector2(direction, 0)
            var expected_symbol := WAYFINDING.region_symbol(String(other.region))
            var is_interact_mouth := bool(area.get_meta("world_portal_data", {}).get("interact_to_enter", false))
            var wayfinding: Node2D = area.get_node("Wayfinding")
            wayfinding._process(0)
            var zh_caption: String = wayfinding.interaction_caption
            var mouth_caption: Node2D = wayfinding._caption_layer()
            var wall := LEVEL_HOST.find(scene, "CaveVerticalWallDressing") as Node2D
            var rock_z: int = scene.cave_world.z_index
            var trim_z := wall.z_index
            check(mouth_caption.visible and not zh_caption.is_empty(),
                String(mouth.portal)+": source portal caption is visible before entry")
            if String(mouth.portal)=="upgrade_archive_obsidian_branch_a":
                # The bookway mouth overlaps the route to the Archive atrium.
                Input.action_press("move_right" if direction>0 else "move_left")
                passage.try_walk_entry()
                check(not passage.active and scene.ui_canvas.visible,"Archive main route keeps the HUD and stays outside the Obsidian branch until interact")
                release()
            if String(mouth.portal)=="upgrade_archive_obsidian_branch_b":
                # This mouth shares the walk to the outpost guide: walking
                # toward the pass must not hide the HUD or start a crossing.
                Input.action_press("move_right" if direction>0 else "move_left")
                passage.try_walk_entry()
                check(not passage.active and scene.ui_canvas.visible,"Obsidian outpost return stays closed to walking; guide and HUD remain available")
                release()
            if String(mouth.portal)=="upgrade_greenhouse_crown_branch_b":
                Input.action_press("move_right" if direction>0 else "move_left")
                passage.try_walk_entry()
                check(not passage.active and scene.ui_canvas.visible,"Crown entrance stays in the chapter when walking left from the return sign")
                release()
            if String(mouth.portal)=="upgrade_obsidian_rain_return_a":
                Input.action_press("move_right" if direction>0 else "move_left")
                passage.try_walk_entry()
                check(not passage.active and scene.ui_canvas.visible,"Obsidian camp shrine walk stays in the chapter until deliberate F entry")
                release()
            if is_interact_mouth:
                scene._try_interact()
            else:
                Input.action_press("move_right" if direction>0 else "move_left")
                for tick in 30:
                    passage.try_walk_entry()
                    if passage.active: break
                    await frames()
            check(passage.active,String(route.id)+" "+side+": the authored entry action enters the correct mouth")
            if not passage.active:
                UI_LANGUAGE.apply("zh_CN")
                quit(1)
                return
            check(passage.route.id==route.id,"Selected connector descriptor matches mouth")
            var lane := passage.get_node("AuthoredFloor") as Polygon2D
            var lane_z: int = passage.z_index + lane.z_index
            check(scene.cave_world.visible and wall.visible and scene.cave_world.z_index < lane_z
                and wall.z_index < lane_z and lane_z < scene.player.z_index,
                String(mouth.portal)+": frozen rock and wall trim stay behind the walkable lane and player")
            check(not mouth_caption.visible and not wayfinding.nearby
                and is_equal_approx(wayfinding.self_modulate.a, WAYFINDING.DISTANT_SIGN_ALPHA),
                String(mouth.portal)+": frozen source portal caption is hidden and plaque dims during transit")
            check(passage.passage_cue!=null and passage.passage_cue.visible
                and passage.passage_cue.direction==expected_dir
                and passage.passage_cue.symbol==expected_symbol
                and PASSAGE.is_text_free_cue(passage.passage_cue),
                String(mouth.portal)+": text-free entry cue matches real walking direction and destination emblem")
            if side=="a" or is_interact_mouth:
                Input.action_press("close_overlay")
                passage.step()
                release()
                check(not passage.active and not scene.world_loading and scene.player.collision_layer==1,"Esc restores source region and ordinary collision")
                check(scene.cave_world.z_index == rock_z and wall.z_index == trim_z,
                    String(mouth.portal)+": cancellation restores both source rock layers")
                check(mouth_caption.visible and passage.passage_cue==null and not passage.has_node("PassageEntryCue"),
                    String(mouth.portal)+": Esc restores source caption and clears entry cue")
                wayfinding._process(0)
                check(wayfinding.interaction_caption==zh_caption,
                    String(mouth.portal)+": Esc preserves Chinese source portal caption")
                var cancelled := STATE.new()
                check(cancelled.read(SAVE) and cancelled.data.current_region==mouth.region,"Cancellation retains the source saved region")
                scene.player.process_mode=Node.PROCESS_MODE_INHERIT
                await frames(2)
                if is_interact_mouth:
                    check(UI_LANGUAGE.apply("en"), String(mouth.portal)+": English translation applies")
                    wayfinding._process(0)
                    var en_caption: String = wayfinding.interaction_caption
                    check(en_caption.begins_with("F · Travel:") and en_caption!=zh_caption,
                        String(mouth.portal)+": English source portal caption translates before entry")
                    scene._try_interact()
                    check(passage.active, String(mouth.portal)+": English interact_to_enter mouth enters via interact")
                    check(not mouth_caption.visible, String(mouth.portal)+": English frozen source caption is hidden in transit")
                    check(passage.passage_cue!=null and passage.passage_cue.visible
                        and passage.passage_cue.direction==expected_dir
                        and passage.passage_cue.symbol==expected_symbol
                        and PASSAGE.is_text_free_cue(passage.passage_cue),
                        String(mouth.portal)+": English entry keeps the text-free direction cue")
                    Input.action_press("close_overlay")
                    passage.step()
                    release()
                    check(not passage.active and mouth_caption.visible
                        and passage.passage_cue==null and not passage.has_node("PassageEntryCue"),
                        String(mouth.portal)+": English cancel restores source caption and clears cue")
                    wayfinding._process(0)
                    check(wayfinding.interaction_caption==en_caption,
                        String(mouth.portal)+": English cancel restores translated source portal caption")
                    UI_LANGUAGE.apply("zh_CN")
                    wayfinding._process(0)
                    check(wayfinding.interaction_caption==zh_caption,
                        String(mouth.portal)+": restoring Chinese returns source portal caption")
                    await frames(2)
                    interact_mouths_checked.append(String(mouth.portal))
                check(passage.begin(String(mouth.portal)),"Cancelled connector can be entered again")
                check(not mouth_caption.visible and passage.passage_cue!=null and passage.passage_cue.visible
                    and passage.passage_cue.direction==expected_dir
                    and passage.passage_cue.symbol==expected_symbol,
                    String(mouth.portal)+": reentry hides source caption and shows entry cue")

            var world_span: float=passage.source_point.distance_to(passage.destination_point)
            var save_before := FileAccess.get_file_as_string(SAVE)
            scene._save_world()
            check(FileAccess.get_file_as_string(SAVE)==save_before,"Transit cannot overwrite the source checkpoint")
            var arrived := await walk(direction)
            check(arrived,String(route.id)+" "+side+": physical traversal reaches terminal")
            if not arrived:
                UI_LANGUAGE.apply("zh_CN")
                quit(1)
                return
            check(walk_cue_hidden,String(mouth.portal)+": walking past CUE_CLEAR_DISTANCE dismisses the entry cue")
            check(passage.passage_cue==null and not passage.has_node("PassageEntryCue"),
                String(mouth.portal)+": arrival clears the entry cue")
            check(String(scene.config.id)==String(other.region),String(route.id)+" "+side+": terminal commits expected region")
            var destination_wall := LEVEL_HOST.find(scene, "CaveVerticalWallDressing") as Node2D
            check(scene.cave_world.z_index == rock_z and destination_wall.z_index == trim_z,
                String(mouth.portal)+": arrival keeps destination rock in the foreground")
            if String(scene.config.id)!=String(other.region):
                UI_LANGUAGE.apply("zh_CN")
                quit(1)
                return
            check(passage.last_result.get("arrived",false) and float(passage.last_result.distance)>=world_span-65,"Authored world span is traversed by physics")
            check(scene.get_instance_id()==host_id and scene.player.get_instance_id()==player_id and scene.build_system.get_instance_id()==build_id,"Host/player/build identities survive arrival")
            check(scene.player.hp==3 and scene.player.energy==41 and scene.currency_count==97,"Walking preserves HP, energy and wallet")
            check(scene.player.collision_layer==1 and scene.player.collision_mask!=64 and passage.get_child_count()==0,"Arrival retires passage physics and restores collision")
            var state := STATE.new()
            check(state.read(SAVE) and state.data.current_region==other.region,"Completed destination is persisted")
            check(scene.player_world_position().distance_to(passage.last_result.world_position)<0.1,"Terminal coordinate rebase stays continuous")
            # W00 stages 4-5: every passage builds its destination during the walk
            # and hands over at the terminal with no loading screen.
            if String(route.id) in passage.STAGED_PASSAGES:
                check(bool(passage.last_result.get("staged",false)),String(route.id)+" "+side+": destination built during the walk and handed over")
                check(walk_loading_frames==0,String(route.id)+" "+side+": no loading screen at any frame (%d)" % walk_loading_frames)
            print("PASSAGE_NETWORK route=",route.id," side=",side," distance=",passage.last_result.distance," staged=",passage.last_result.get("staged",false)," loading_frames=",walk_loading_frames," terminal_wait_frames=",passage.last_result.get("terminal_wait_frames",-1))
        roundtrips+=1
    for expected_portal in EXPECTED_INTERACT_MOUTHS:
        check(expected_portal in interact_mouths_checked, "interact_to_enter mouth covered: " + expected_portal)
    UI_LANGUAGE.apply("zh_CN")
    scene.free()
    scene=null
    current_scene=null
    await frames(4)
    clean()
    print("WORLD_PASSAGE_NETWORK checks=%d failures=%d physical_roundtrips=%d" % [checks,failures.size(),roundtrips])
    quit(0 if failures.is_empty() else 1)
