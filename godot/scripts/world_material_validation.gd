extends SceneTree
const LEVEL_HOST := preload("res://scripts/level_host.gd")
## Verify every region uses one continuous stone material, without touching collision.
const ROCK := preload("res://scripts/world_rock_material.gd")
const MAP_ART := preload("res://scripts/flat_map_art.gd")
const PLATFORM_BODY := preload("res://scripts/world_platform_body.gd")
var failures := 0
var checks := 0
var one_way_verified := 0
var truss_openwork_styles := {}
func _initialize() -> void: call_deferred("run")
func check(ok: bool, message: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        push_error(message)
func _has_any_polygon2d(node: Node) -> bool:
    for child in node.get_children():
        if child is Polygon2D or _has_any_polygon2d(child):
            return true
    return false
func run() -> void:
    # Rims blend into the rock body with the body's own sampling; the shared
    # block must stay byte-identical or a seam appears where they join.
    var blocks: Array = []
    for path in ["res://shaders/world_rock.gdshader","res://shaders/ink_cave_edge.gdshader","res://shaders/passage_support.gdshader"]:
        var code: String = (load(path) as Shader).code
        var begin := code.find("// ROCK_SAMPLE_BEGIN")
        var end := code.find("// ROCK_SAMPLE_END")
        check(begin>=0 and end>begin,path+" carries the shared rock sampling block")
        blocks.append(code.substr(begin,end-begin))
    check(blocks.size()==3 and blocks[0]==blocks[1],"rock body and rim join use identical sampling")
    check(blocks.size()==3 and blocks[0]==blocks[2],"passage pilasters use the rear wall's rock sampling")
    for bridge in ["bronze_bridge", "sluice_bridge", "vellum_bridge", "glassvine_bridge", "ember_bridge", "void_bridge"]:
        check(MAP_ART.material_variant_for(bridge) in [6,7],bridge+" selects bridge rather than fractured rock")
    var craft_shader: Shader = MAP_ART.PLATFORM_CRAFT_SHADER
    check(craft_shader != null and not craft_shader.code.contains("hint_screen_texture"), "platform_craft.gdshader compiles under GL Compatibility without screen texture")
    for id in ["demo_ch01_moss_bell_court","demo_ch02_rain_foundry_canal","demo_ch03_saltwhite_archive","demo_ch04_broken_string_greenhouse","demo_ch05_obsidian_pilgrim_road","demo_ch06_silent_crown_core"]:
        var scene: Node = load("res://scenes/Main.tscn").instantiate()
        scene.config_path="res://data/"+id+".json"
        root.add_child(scene)
        await preload("res://scripts/world_ready_validation_helper.gd").wait_for(scene)
        scene.player.set_physics_process(false)
        for actor in get_nodes_in_group("enemy"): actor.set_physics_process(false)
        await process_frame
        var theme: String = scene._art_theme_id()
        check(MAP_ART.LEDGE_FAMILIES[theme].size() >= 8, id + " unlocks full hand-inked ledge slice repertoire")
        var craft_mat: ShaderMaterial = MAP_ART.platform_craft_material_for(theme)
        check(craft_mat != null and craft_mat.shader == craft_shader and is_same(craft_mat, MAP_ART.platform_craft_material_for(theme)), id + " reuses static platform craft ShaderMaterial")
        var material: ShaderMaterial = ROCK.for_theme(theme)
        check(material!=null and material.get_shader_parameter("stone_atlas")!=null,id+" stone texture loaded")
        var texture: Texture2D = material.get_shader_parameter("stone_atlas")
        check(texture.resource_path==ROCK.INK_ROCK,id+" shares hand-inked rock family")
        check(material.get_shader_parameter("stone_tint")==ROCK.TINTS[theme],id+" keeps region palette")
        check(material.get_shader_parameter("tile_size")==Vector2(texture.get_size()),id+" mural uses native density")
        var mass: Node = scene.cave_world.get_node("PaintedRockMass")
        check(mass.material==material,id+" visible rock uses regional material")
        check(scene.cave_world.get_node("SolidCaveMass").get_child_count()==scene.config.cave_world.solid_rects.size(),id+" rock collision count preserved")
        var collision_count: int = scene.cave_world.get_node("SolidCaveMass").get_child_count()
        # Visit real camera positions; renderer culling must not remove collision.
        var camera: Camera2D = scene.player.get_node("Camera2D")
        for sample in [Vector2(400,700),Vector2(scene.world_width*0.5,scene.world_height*0.5),Vector2(scene.world_width-400,scene.world_height-400)]:
            scene.player.position=sample
            camera.reset_smoothing()
            await process_frame
            await process_frame
            mass._refresh_view()
            for solid in scene.cave_world.solid_rects:
                var visible: Rect2 = solid.intersection(mass.view_bounds)
                if visible.has_area():
                    check(mass.painted_rects.has(visible),id+" visible collision has opaque rock coverage")
            for painted in mass.painted_rects:
                check(mass.view_bounds.encloses(painted),id+" distant rock is culled")
            check(scene.cave_world.get_node("SolidCaveMass").get_child_count()==collision_count,id+" distant collisions survive camera travel")
        for form in scene.chapter_terrain.get_children():
            for face in form.get_children():
                if face is Polygon2D and not face.has_meta("independent_edge_art"):
                    check(face.material==material,id+" entire ground stratum shares cave material")
        var ledge_counts := {}
        var ledge_total := 0
        var flips := {}
        for data in scene.config.platforms:
            if data.has("terrain_id"): continue
            var platform: Node = LEVEL_HOST.find(scene, String(data.id))
            var chosen := int(platform.get_meta("platform_art_variant",-1))
            var art: Dictionary = data.get("art",{})
            var again: Dictionary = MAP_ART.platform_choice(theme,String(data.id),String(data.get("material","moss_stone")),art)
            check(int(again.variant)==chosen and bool(again.flip)==bool(platform.get_meta("platform_art_flip",false)),id+" platform slice and orientation are stable across rebuilds: "+String(data.id))
            if int(again.family)==2 and art.get("flip_h") is bool and not art.has("material_flip_h"):
                check(bool(platform.get_meta("platform_art_flip",false))==bool(art.flip_h),id+" authored whole-platform flip_h is honoured: "+String(data.id))
            if int(again.family)!=2 and not art.has("material_flip_h"):
                check(not bool(platform.get_meta("platform_art_flip",false)),id+" bridges and boss floors keep their unflipped art: "+String(data.id))
            if int(again.family)==2 and not art.has("material_variant"):
                check(chosen in MAP_ART.LEDGE_FAMILIES[theme],id+" ordinary ledge stays inside the theme ledge family: "+String(data.id))
                ledge_counts[chosen]=int(ledge_counts.get(chosen,0))+1
                ledge_total+=1
                flips[bool(platform.get_meta("platform_art_flip",false))]=true
            var selected: Array = platform.get_meta("platform_art_body_variants",[])
            check(selected.size()==1 and int(selected[0])==int(platform.get_meta("platform_art_variant",-1)),id+" platform caps/body never mix variants: "+String(data.id))
            var sprites: Array = []
            for child in platform.get_children():
                if child is Sprite2D and child.has_meta("original_map_asset"): sprites.append(child)
            check(not sprites.is_empty(), id + " platform mounts hand-inked atlas Sprite2D: " + String(data.id))
            if sprites.size()>1:
                for sprite in sprites: check(sprite.flip_h==sprites[0].flip_h,id+" platform segments keep one orientation")
            for sprite: Sprite2D in sprites:
                var aspect: float = sprite.scale.x / maxf(sprite.scale.y, 0.001)
                check(sprite.z_index == -2 and sprite.material == craft_mat, id + " platform slice uses unburied z=-2 and static craft shader: " + String(data.id))
                check(sprite.scale.x >= 0.499 and aspect >= 0.845 and aspect <= 1.185, id + " platform slice avoids <0.50x squash and stays in natural aspect (" + str(sprite.scale) + "): " + String(data.id))
            var is_one_way := String(data.get("collision_role", "")).to_lower() == "one_way"
            var rect_arr: Array = data.get("rect", [])
            var expected_size := Vector2(float(rect_arr[2]), float(rect_arr[3]))
            var mat_name := String(data.get("material", "moss_stone"))
            var grammar := platform.get_node_or_null("OneWayLedgeGrammar") as Node2D
            var walkable := platform.get_node_or_null("WalkableEdge") as Line2D
            var craft := platform.get_node_or_null("PlatformArchitecturalCraft") as Node2D
            check(craft != null and not (craft is Polygon2D) and craft.z_index == -1 and craft.get_child_count() == 0 and craft.theme_id == theme, id + " platform attaches zero-Polygon2D PlatformArchitecturalCraft: " + String(data.id))
            if is_one_way:
                one_way_verified += 1
                var expected_dialect: String = MAP_ART.one_way_dialect_for(mat_name)
                check(bool(platform.get_meta("platform_one_way_visual", false)), id + " one-way platform marks visual grammar: " + String(data.id))
                check(grammar != null and grammar.z_index < 0 and grammar.get_child_count() == 0 and grammar.dimensions == expected_size, id + " one-way grammar matches platform bounds without adding collision: " + String(data.id))
                check(walkable != null and walkable.width >= 2.0 and walkable.default_color.a >= 0.85, id + " one-way platform raises walkable top edge contrast: " + String(data.id))
                check(grammar != null and walkable != null and walkable.z_index == -1 and grammar.z_index < walkable.z_index and not grammar.draws_top_rim(), id + " one-way ledge uses single WalkableEdge top rim without 0.8px duplicate: " + String(data.id))
                check(grammar != null and grammar.resolved_dialect() == expected_dialect and String(platform.get_meta("platform_one_way_dialect", "")) == expected_dialect, id + " one-way grammar selects material dialect (" + expected_dialect + "): " + String(data.id))
                if mat_name == "glassvine_bridge":
                    check(grammar != null and not grammar.uses_industrial_truss() and grammar.underside_depth() < expected_size.y * 0.55, id + " glassvine_bridge uses lightweight organic underside clear of TreeCrownBranchFlex: " + String(data.id))
                var has_rock_polygon := _has_any_polygon2d(platform)
                var shape_matches := false
                for child in platform.get_children():
                    if child is CollisionShape2D and child.shape is RectangleShape2D and child.one_way_collision and (child.shape as RectangleShape2D).size == expected_size:
                        shape_matches = true
                check(not has_rock_polygon and craft != null and is_equal_approx(craft.max_pendant_drop(), 0.0), id + " one-way platform omits direct or indirect Polygon2D and hanging pendants: " + String(data.id))
                check(shape_matches, id + " one-way visual grammar preserves exact collision box size: " + String(data.id))
            else:
                check(not bool(platform.get_meta("platform_one_way_visual", false)) and grammar == null, id + " solid platform does not wear one-way ledge grammar: " + String(data.id))
                var is_barrier := mat_name.contains("wall") or mat_name.contains("gate")
                if int(again.family) == 2 and not is_barrier:
                    var stone_face := platform.get_node_or_null("RegionalStoneFace") as Polygon2D
                    var floor_rim := platform.get_node_or_null("AuthoredFloor") as Polygon2D
                    var ceil_rim := platform.get_node_or_null("AuthoredCeiling") as Polygon2D
                    check(stone_face != null and floor_rim != null and ceil_rim != null, id + " solid stone ledge keeps inner stone face and both rims: " + String(data.id))
                    if stone_face != null and floor_rim != null and ceil_rim != null and not sprites.is_empty():
                        var min_sprite_z: int = (sprites[0] as Sprite2D).z_index
                        check(stone_face.z_index == -5 and floor_rim.z_index == -4 and ceil_rim.z_index == -4 and min_sprite_z > floor_rim.z_index and min_sprite_z > ceil_rim.z_index, id + " hand-inked atlas Sprite2D renders in front of recessed stone core and rims: " + String(data.id))
                        check(stone_face.polygon.size() >= 6, id + " recessed stone core chamfers sides instead of 90-degree tofu box: " + String(data.id))
                if craft != null and not craft.is_vertical_barrier() and expected_size.x >= 76.0 and expected_size.y >= 14.0:
                    check(craft.max_pendant_drop() > 0.0 and craft.max_pendant_drop() <= 30.0, id + " solid platform pendants stay compact above lower corridors: " + String(data.id))
        # V03: a region's ordinary ledges no longer repeat one silhouette.
        var most := 0
        for count in ledge_counts.values(): most=maxi(most,int(count))
        check(ledge_total>=10 and ledge_counts.size()>=3,id+" ordinary ledges use at least three slices (%d ledges, %d slices)" % [ledge_total,ledge_counts.size()])
        check(most*2<=ledge_total,id+" no single slice covers more than half the ordinary ledges (%d/%d)" % [most,ledge_total])
        check(flips.size()==2,id+" ordinary ledges appear in both orientations")
        _check_synthetic_one_way_grammar(scene.flat_map_art, theme, id)
        scene.queue_free()
        for i in 3: await process_frame
    check(one_way_verified >= 6, "verified authored one-way canopy shelves across regions (%d)" % one_way_verified)
    check(MAP_ART.platform_craft_materials.size() == 6, "statically cached exactly 6 regional platform craft ShaderMaterials")
    check(truss_openwork_styles.size() == 6, "six chapters expose six distinct one-way openwork craft styles (%d)" % truss_openwork_styles.size())
    print("WORLD_MATERIAL_VALIDATION regions=6 checks=%d failures=%d" % [checks,failures])
    quit(0 if failures==0 else 1)


func _check_synthetic_one_way_grammar(art: Node2D, theme: String, id: String) -> void:
    var rect := Rect2(0, 0, 160, 22)
    var one_way_body: StaticBody2D = PLATFORM_BODY.create("synthetic_one_way_" + theme, rect, "one_way")
    var solid_body: StaticBody2D = PLATFORM_BODY.create("synthetic_solid_" + theme, rect, "floor")
    check(art.add_platform_visual(one_way_body, rect.size, "moss_stone"), id + " synthetic one-way visual builds")
    check(art.add_platform_visual(solid_body, rect.size, "moss_stone"), id + " synthetic solid visual builds")
    var ow_grammar := one_way_body.get_node_or_null("OneWayLedgeGrammar") as Node2D
    var ow_edge := one_way_body.get_node_or_null("WalkableEdge") as Line2D
    var solid_edge := solid_body.get_node_or_null("WalkableEdge") as Line2D
    var ow_has_polygon := false
    var solid_has_polygon := false
    var ow_shape_ok := false
    for child in one_way_body.get_children():
        if child is Polygon2D: ow_has_polygon = true
        if child is CollisionShape2D and child.shape is RectangleShape2D and child.one_way_collision and (child.shape as RectangleShape2D).size == rect.size:
            ow_shape_ok = true
    for child in solid_body.get_children():
        if child is Polygon2D: solid_has_polygon = true
    check(ow_grammar != null and ow_grammar.theme_id == theme and ow_grammar.get_child_count() == 0, id + " theme auto-attaches one-way visual grammar")
    if ow_grammar != null:
        truss_openwork_styles[ow_grammar.openwork_style()] = true
    check(ow_grammar != null and ow_grammar.resolved_dialect() == MAP_ART.ONE_WAY_DIALECT_TRUSS and ow_grammar.uses_industrial_truss() and not ow_grammar.draws_top_rim(), id + " stone one-way ledge keeps truss dialect and avoids duplicate top line")
    check(ow_edge != null and ow_grammar != null and ow_edge.z_index == -1 and ow_grammar.z_index < ow_edge.z_index, id + " WalkableEdge renders cleanly above one-way grammar")
    check(not ow_has_polygon and solid_has_polygon, id + " one-way ordinary ledge omits solid rock underside while solid ledge keeps it")
    check(ow_edge != null and solid_edge != null and ow_edge.width > solid_edge.width and ow_edge.default_color.a > solid_edge.default_color.a, id + " one-way walkable rim is visually distinct from solid ledge")
    check(ow_shape_ok and solid_body.get_node_or_null("OneWayLedgeGrammar") == null, id + " collision size untouched and solid counterpart stays clean")
    # Synthetic organic glassvine_bridge one-way shelf uses organic underside without industrial V-truss.
    var vine_body: StaticBody2D = PLATFORM_BODY.create("synthetic_vine_one_way_" + theme, rect, "one_way", "glassvine_bridge")
    check(art.add_platform_visual(vine_body, rect.size, "glassvine_bridge"), id + " synthetic organic glassvine_bridge visual builds")
    var vine_grammar := vine_body.get_node_or_null("OneWayLedgeGrammar") as Node2D
    var vine_edge := vine_body.get_node_or_null("WalkableEdge") as Line2D
    check(vine_grammar != null and vine_grammar.resolved_dialect() == MAP_ART.ONE_WAY_DIALECT_ORGANIC and not vine_grammar.uses_industrial_truss(), id + " glassvine_bridge suppresses industrial V-truss")
    check(vine_grammar != null and not vine_grammar.draws_top_rim() and vine_grammar.underside_depth() < rect.size.y * 0.55, id + " glassvine_bridge keeps single top rim and shallow organic underside")
    check(vine_edge != null and vine_grammar != null and vine_edge.z_index == -1 and vine_grammar.z_index < vine_edge.z_index, id + " glassvine_bridge layers WalkableEdge above organic grammar")
    # CollisionPolygon2D one-way detection (active recognized; disabled or solid ignored).
    var poly_one_way := StaticBody2D.new()
    poly_one_way.name = "synthetic_poly_one_way_" + theme
    var poly_shape := CollisionPolygon2D.new()
    poly_shape.polygon = PackedVector2Array([Vector2(-80, -11), Vector2(80, -11), Vector2(80, 11), Vector2(-80, 11)])
    poly_shape.one_way_collision = true
    poly_one_way.add_child(poly_shape)
    check(MAP_ART.is_one_way_platform(poly_one_way), id + " is_one_way_platform detects active CollisionPolygon2D")
    check(art.add_platform_visual(poly_one_way, rect.size, "glassvine_bridge"), id + " CollisionPolygon2D one-way visual builds")
    var poly_grammar := poly_one_way.get_node_or_null("OneWayLedgeGrammar") as Node2D
    check(bool(poly_one_way.get_meta("platform_one_way_visual", false)) and poly_grammar != null and not poly_grammar.uses_industrial_truss(), id + " CollisionPolygon2D one-way attaches organic grammar")
    poly_shape.disabled = true
    check(not MAP_ART.is_one_way_platform(poly_one_way), id + " is_one_way_platform ignores disabled CollisionPolygon2D")
    poly_shape.disabled = false
    poly_shape.one_way_collision = false
    check(not MAP_ART.is_one_way_platform(poly_one_way), id + " is_one_way_platform ignores non-one-way CollisionPolygon2D")
    # R4 synthetic narrow Split-Cap anti-squash & >=64px thick pier deep rock core checks.
    var narrow_body: StaticBody2D = PLATFORM_BODY.create("synthetic_narrow_" + theme, Rect2(0, 0, 72, 24), "floor")
    check(art.add_platform_visual(narrow_body, Vector2(72, 24), "moss_stone"), id + " synthetic narrow Split-Cap ledge builds")
    var narrow_sprites: Array[Sprite2D] = []
    for child in narrow_body.get_children():
        if child is Sprite2D and child.has_meta("original_map_asset"):
            narrow_sprites.append(child as Sprite2D)
    check(narrow_sprites.size() == 2 and narrow_sprites[0].scale.x >= 0.50 and is_equal_approx(narrow_sprites[0].scale.x, narrow_sprites[0].scale.y), id + " 72px narrow ledge uses Split-Cap 1:1 scaling instead of barcode squash")
    var pier_body: StaticBody2D = PLATFORM_BODY.create("synthetic_thick_pier_" + theme, Rect2(0, 0, 180, 72), "floor", "bronze_bridge")
    check(art.add_platform_visual(pier_body, Vector2(180, 72), "bronze_bridge"), id + " synthetic >=64px thick pier builds")
    var pier_core := pier_body.get_node_or_null("RegionalStoneFace") as Polygon2D
    check(pier_core != null and pier_core.z_index == -5 and pier_core.polygon.size() == 8, id + " >=64px thick pier attaches beveled z=-5 deep rock belly")
    pier_body.free()
    narrow_body.free()
    poly_one_way.free()
    vine_body.free()
    one_way_body.free()
    solid_body.free()
