extends SceneTree
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const GEOMETRY := preload("res://scripts/cave_rim_geometry.gd")
const ROUTES := preload("res://scripts/world_routes.gd")
const COORD := preload("res://scripts/world_coordinates.gd")
const VISIBLE_ROCK := preload("res://scripts/visible_rock_mass.gd")
const TERRAIN := preload("res://scripts/chapter_terrain.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const FOLIAGE := preload("res://scripts/world_surface_foliage.gd")

class FoliageMotionPlayer extends Node2D:
    var hp := 4
    var velocity := Vector2.ZERO

class FoliageMotionHost extends Node2D:
    var world_loading := false
    var chapter_transitioning := false
    var active_overlay := ""
    var player := FoliageMotionPlayer.new()
    func _ready() -> void: add_child(player)
var checks := 0
var failures := 0
var metrics: Array = []
func _initialize() -> void: call_deferred("run")
func check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        push_error(label)
## The original full-scan rim and body-trim algorithms, kept as the reference
## the indexed versions must reproduce exactly (same pieces, same order).
func reference_exposed(rects: Array[Rect2]) -> Array[Dictionary]:
    var edges: Array[Dictionary] = []
    for index in range(rects.size()):
        var rect := rects[index]
        for ceiling in [false,true]:
            var y := rect.end.y if ceiling else rect.position.y
            var probe := y + (0.05 if ceiling else -0.05)
            var spans: Array = [Vector2(rect.position.x,rect.end.x)]
            for other_index in range(rects.size()):
                if other_index == index: continue
                var other := rects[other_index]
                var other_y := other.end.y if ceiling else other.position.y
                if (probe > other.position.y and probe < other.end.y) or (other_index < index and is_equal_approx(other_y,y)):
                    spans = GEOMETRY.subtract_span(spans,Vector2(other.position.x,other.end.x))
                if spans.is_empty(): break
            for span in spans:
                if span.y-span.x > 0.1:
                    edges.append({"left":Vector2(span.x,y),"right":Vector2(span.y,y),"ceiling":ceiling,"depth":minf(96,rect.size.y*0.5)})
    edges.sort_custom(func(a,b):
        if a.ceiling != b.ceiling: return not a.ceiling
        if a.left.y != b.left.y: return a.left.y < b.left.y
        return a.left.x < b.left.x)
    var merged: Array[Dictionary] = []
    for edge in edges:
        if not merged.is_empty():
            var previous: Dictionary = merged[-1]
            if previous.ceiling == edge.ceiling and is_equal_approx(previous.left.y,edge.left.y) and is_equal_approx(previous.right.x,edge.left.x):
                previous.right = edge.right
                previous.depth = minf(previous.depth,edge.depth)
                continue
        merged.append(edge.duplicate())
    return merged

func reference_body(rects: Array[Rect2], edges: Array[Dictionary]) -> Array[Rect2]:
    var body: Array[Rect2] = rects.duplicate()
    for edge in edges:
        var inset := minf(12,float(edge.depth)*0.25)
        var cut := Rect2(edge.left-Vector2(0,inset if edge.ceiling else 0),Vector2(edge.right.x-edge.left.x,inset))
        var remaining: Array[Rect2] = []
        for rect in body: remaining.append_array(GEOMETRY.subtract_rect(rect,cut))
        body = remaining
    return body

func same_geometry(rects: Array[Rect2], label: String) -> void:
    var expected_edges := reference_exposed(rects)
    var mass := VISIBLE_ROCK.new()
    root.add_child(mass)
    mass.configure(rects, null)
    check(str(mass.rim_descriptors) == str(expected_edges), label + " indexed rims equal the full scan (%d edges)" % expected_edges.size())
    check(str(mass.body_rects) == str(reference_body(rects, expected_edges)), label + " indexed body trim equals the full scan (%d pieces)" % mass.body_rects.size())
    # W00: the geometry is split over two build jobs and kept for revisits.
    var again := VISIBLE_ROCK.new()
    root.add_child(again)
    again.prepare(rects, null)
    check(again.geometry_ready() == rects.is_empty(), label + " prepare leaves a second build job only for nonempty rocks")
    var reused: bool = is_same(again.rim_descriptors, mass.rim_descriptors) and is_same(again.body_rects, mass.body_rects) and is_same(again.rim_chunks, mass.rim_chunks)
    check(reused or rects.is_empty(), label + " a second build of the same rects reuses the stored geometry")
    again.finish()
    check(again.geometry_ready() and str(again.rim_descriptors) == str(expected_edges) and str(again.body_rects) == str(mass.body_rects) and again.rim_chunks.size() == mass.rim_chunks.size(), label + " reused geometry equals the first build")
    var moved: Array[Rect2] = []
    for rect in rects: moved.append(Rect2(rect.position + Vector2(64, 0), rect.size))
    var other := VISIBLE_ROCK.new()
    root.add_child(other)
    other.configure(moved, null)
    check(rects.is_empty() or not is_same(other.body_rects, mass.body_rects), label + " different rects never share stored geometry")
    check(str(other.rim_descriptors) == str(reference_exposed(moved)), label + " shifted rects still equal the full scan")
    other.free()
    again.free()
    mass.free()

func _verify_stochastic_rock_shaders() -> void:
    var blocks: Array[String] = []
    for path in ["res://shaders/world_rock.gdshader", "res://shaders/ink_cave_edge.gdshader", "res://shaders/passage_support.gdshader"]:
        var code: String = (load(path) as Shader).code
        var begin := code.find("// ROCK_SAMPLE_BEGIN")
        var end := code.find("// ROCK_SAMPLE_END")
        check(begin >= 0 and end > begin, path + " carries shared stochastic rock sampling block")
        check(not code.contains("sin(") and not code.contains("cos("), path + " eliminates fragment trig functions for llvmpipe software GL")
        blocks.append(code.substr(begin, end - begin))
    check(blocks.size() == 3 and blocks[0] == blocks[1] and blocks[0] == blocks[2], "shared rock sampling block stays byte-identical across all three shaders")
    var stone_fn_idx := blocks[0].find("vec3 rock_stone(")
    var stone_fn := blocks[0].substr(stone_fn_idx) if stone_fn_idx >= 0 else ""
    check(not stone_fn.is_empty() and not stone_fn.contains("rock_mirrored("), "production rock_stone retires the 2-tile Rorschach mirror fold")
    check(stone_fn.contains("rock_cell_sample(") and stone_fn.contains("crevice_ao") and stone_fn.contains("dark_vein"), "rock_stone applies non-mirrored algebraic cell sampling, crevice AO and oblique slate veins")
    var edge_code: String = (load("res://shaders/ink_cave_edge.gdshader") as Shader).code
    var edge_frag := edge_code.substr(edge_code.find("// ROCK_SAMPLE_END"))
    check(not edge_frag.contains("abs(mod(") and edge_frag.contains("rock_hash2("), "ink_cave_edge retires horizontal 1536px mirror folding via trig-free stochastic cell blend")

func _count_polygons_recursive(node: Node) -> int:
    var total := 1 if node is Polygon2D else 0
    for child in node.get_children():
        total += _count_polygons_recursive(child)
    return total

func _count_colliders_recursive(node: Node) -> int:
    var total := 1 if (node is CollisionShape2D or node is CollisionPolygon2D) else 0
    for child in node.get_children():
        total += _count_colliders_recursive(child)
    return total

func _verify_surface_foliage_motion() -> void:
    var host := FoliageMotionHost.new()
    root.add_child(host)
    var sample_cfg := {
        "player_start": [260, 260],
        "terrain": [
            {"id": "flat_test", "kind": "ground", "depth": 80, "surface": [[80, 280], [420, 280], [680, 220]]}
        ],
        "platforms": [
            {"id": "stone_shelf", "rect": [120, 180, 180, 28], "material": "moss_stone", "collision_role": "floor"}
        ],
    }
    var terrain := TERRAIN.new()
    host.add_child(terrain)
    terrain.configure(sample_cfg, "moss_cavern")
    var terrain_only_bodies := true
    for child in terrain.get_children():
        if not (child is StaticBody2D):
            terrain_only_bodies = false
    check(terrain_only_bodies, "ChapterTerrain keeps exclusively StaticBody2D direct children")
    FOLIAGE.attach(host, sample_cfg, "moss_cavern")
    var back := host.get_node_or_null("SurfaceFoliageBack") as Node2D
    var front := host.get_node_or_null("SurfaceFoliageFront") as Node2D
    check(back != null and front != null, "WorldSurfaceFoliage attaches SurfaceFoliageBack and SurfaceFoliageFront on region host")
    if back != null and front != null:
        check(back.get_index() > terrain.get_index() and back.z_index == -1 and front.z_index == 13 and not front.z_as_relative, "surface foliage layers occupy z=-1 after ChapterTerrain and world z=13")
        check(back.get_child_count() == 0 and front.get_child_count() == 0, "surface foliage batch renderers spawn zero child nodes")
        check(_count_polygons_recursive(back) == 0 and _count_polygons_recursive(front) == 0, "surface foliage introduces zero Polygon2D nodes")
        check(_count_colliders_recursive(back) == 0 and _count_colliders_recursive(front) == 0, "surface foliage introduces zero collision shapes")
        check(back.sloped_cluster_count() > 0, "surface foliage aligns clusters along sloped landform normals")
        # Cover both render paths even when the CI machine has only software GL.
        var original_aa: bool = back._use_aa
        for aa in [false, true]:
            back._use_aa = aa
            var view := Rect2(1198, 3440, 1024, 576)
            back.refresh_view(view)
            var cached: Rect2 = back._cull_bounds
            check(cached.encloses(view.grow(36)), "camera edges keep a full plant of overscan")
            check(view.grow(256).encloses(cached), "foliage does not cache distant rooms around the first shrine")
            back.refresh_view(Rect2(view.position + Vector2.ONE, view.size))
            check(back._cull_bounds == cached, "sub-cell camera motion reuses the cached foliage")
            var next_view := Rect2(view.position + Vector2(1024, -720), view.size)
            back.refresh_view(next_view)
            check(back._cull_bounds.encloses(next_view.grow(36)), "a room change refreshes the cached foliage")
        back._use_aa = original_aa
        back.refresh_view()
        var reactive_pos := Vector2(240, 280)
        for c in back.clusters:
            if bool(c.reactive):
                reactive_pos = c.pos
                break
        host.player.global_position = Vector2(-4000, -4000)
        host.player.velocity = Vector2.ZERO
        back._process(0.04)
        check(back.elapsed > 0.0 and is_zero_approx(back.max_active_bend()), "distant stationary player causes zero foliage rush bend")
        host.player.global_position = reactive_pos + Vector2(-12.0, 0.0)
        host.player.velocity = Vector2(720.0, 0.0)
        back._process(0.04)
        var peak_bend: float = back.max_active_bend()
        check(peak_bend > 0.02, "dashing within 56px bends reactive surface foliage along movement direction")
        var frozen_elapsed: float = back.elapsed
        host.active_overlay = "map"
        back._process(0.08)
        check(is_equal_approx(back.elapsed, frozen_elapsed) and is_equal_approx(back.max_active_bend(), peak_bend), "overlay immediately freezes surface foliage clock and bend")
        host.active_overlay = ""
        MOTION.enabled = false
        back._process(0.08)
        check(is_equal_approx(back.elapsed, frozen_elapsed) and is_equal_approx(back.max_active_bend(), peak_bend), "reduced motion preference freezes surface foliage pose")
        MOTION.enabled = true
        host.player.global_position = Vector2(-4000, -4000)
        host.player.velocity = Vector2.ZERO
        for step in 50:
            back._process(0.04)
        check(is_zero_approx(back.max_active_bend()), "bent foliage springs elastically back to rest once clear")
    host.free()

func run() -> void:
    _verify_stochastic_rock_shaders()
    _verify_surface_foliage_motion()
    # These different rock lists collide under the pinned Godot 4.6 hash, and
    # have the same length and first rect: neither check proves cache identity.
    var collision_a: Array[Rect2] = [Rect2(0, 0, 80, 80), Rect2(15328, 12636, 32, 32)]
    var collision_b: Array[Rect2] = [Rect2(0, 0, 80, 80), Rect2(7445, 17780, 32, 32)]
    check(hash(collision_a) == hash(collision_b), "fixture exercises a complete-list hash collision")
    same_geometry(collision_a, "hash collision first")
    same_geometry(collision_b, "hash collision second")
    same_geometry(collision_a, "hash collision return")
    same_geometry([], "empty rock list")
    var cave_timing := {}
    var loader = preload("res://scripts/world_region_loader.gd")
    loader._record_background_job(cave_timing, "_background_cave", 110)
    loader._record_background_job(cave_timing, "_background_cave_surface", 170)
    check(cave_timing.background_cave_usec == 280 and cave_timing.background_cave_edges_usec == 110 and cave_timing.background_cave_surface_usec == 170, "cave timing preserves the combined cost and both split jobs")
    loader._record_background_job(cave_timing, "_background_art", 50)
    check(cave_timing.background_cave_usec == 280 and cave_timing.background_art_usec == 50, "other background work does not change the cave total")
    # T03: rim/body geometry is indexed; it must match the original algorithm on
    # every authored region and on overlapping/touching/duplicate/oversized rects.
    for id in COORD.manifest().regions:
        var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ROUTES.config_path(id)))
        var authored: Array[Rect2] = []
        for value in raw.get("cave_world", {}).get("solid_rects", []):
            authored.append(Rect2(float(value[0]), float(value[1]), float(value[2]), float(value[3])))
        same_geometry(authored, id)
    var random := RandomNumberGenerator.new()
    random.seed = 20261102
    for trial in 6:
        var fuzz: Array[Rect2] = []
        for index in 90:
            var position := Vector2(random.randi_range(-12, 12) * 128.0, random.randi_range(-8, 8) * 96.0) + Vector2(random.randi_range(0, 3) * 16.0, 0)
            var size := Vector2(random.randi_range(1, 14) * 64.0, random.randi_range(1, 6) * 48.0)
            if index % 17 == 0 and not fuzz.is_empty(): fuzz.append(fuzz[random.randi_range(0, fuzz.size() - 1)])
            elif index % 23 == 0: fuzz.append(Rect2(position, Vector2(4096, 40)))
            else: fuzz.append(Rect2(position, size))
        same_geometry(fuzz, "fuzz %d" % trial)
    var stack: Array[Rect2] = [Rect2(0,0,100,40),Rect2(0,40,100,40)]
    var edges := GEOMETRY.exposed(stack)
    check(edges.size()==2,"stacked rocks have only two exterior horizontal rims")
    var adjacent: Array[Rect2] = [Rect2(0,0,100,40),Rect2(100,0,100,40)]
    edges = GEOMETRY.exposed(adjacent)
    check(edges.size()==2 and edges[0].right.x-edges[0].left.x==200,"adjacent rock edges merge without internal joins")
    var duplicate: Array[Rect2] = [Rect2(0,0,100,40),Rect2(0,0,100,40)]
    check(GEOMETRY.exposed(duplicate).size()==2,"overlapping duplicate rectangles do not duplicate rims")
    root.process_mode = Node.PROCESS_MODE_DISABLED
    for id in COORD.manifest().regions:
        var scene: Node = load("res://scenes/World.tscn").instantiate()
        scene.world_resume = false
        scene.world_save_path = "user://world_rim_fixture.json"
        root.add_child(scene)
        await preload("res://scripts/world_ready_validation_helper.gd").wait_for(scene)
        if String(scene.config.id)!=id:
            var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ROUTES.config_path(id)))
            scene._travel_world(ROUTES.config_path(id),Vector2(config.player_start[0],config.player_start[1]))
        scene.set_process(false)
        scene.player.set_physics_process(false)
        for enemy in get_nodes_in_group("enemy"): enemy.set_physics_process(false)
        var mass: Node = scene.cave_world.get_node("PaintedRockMass")
        var job_names: Array = []
        for job in scene._region_build_jobs(): job_names.append(String(job.method))
        var cave_job := job_names.find("_background_cave")
        check(cave_job >= 0 and cave_job + 1 < job_names.size() and job_names[cave_job + 1] == "_background_cave_surface", id+" the painted rock's second half is the build job right after the cave")
        check(mass.geometry_ready(), id+" arrives with the painted rock finished")
        var count: int = scene.cave_world.get_node("SolidCaveMass").get_child_count()
        check(not mass.rim_chunks.is_empty(),id+" exposed floor/ceiling descriptors installed")
        var ceiling_count := 0
        for edge in mass.rim_descriptors:
            ceiling_count += int(edge.ceiling)
            var mid: Vector2 = edge.left.lerp(edge.right,0.5)
            var outside := mid+Vector2(0,0.05 if edge.ceiling else -0.05)
            var inside := mid-Vector2(0,0.05 if edge.ceiling else -0.05)
            check(not scene.cave_world.intersects_rect(Rect2(outside-Vector2(0.001,0.001),Vector2(0.002,0.002))),id+" rim faces air rather than another solid")
            check(scene.cave_world.intersects_rect(Rect2(inside-Vector2(0.001,0.001),Vector2(0.002,0.002))),id+" rim has authoritative rock support")
        check(ceiling_count>0 and ceiling_count<mass.rim_descriptors.size(),id+" independent top and bottom art present")
        var covered_rooms := 0
        var peak := 0
        var terrain_rims := 0
        for room in scene.config.map_rooms:
            var r: Array = room.get("layout_rect",[])
            if r.size()!=4: continue
            scene.player.position = Vector2(r[0]+r[2]*0.5,r[1]+r[3]*0.5)
            # The fixture teleports with processing disabled. Use the arrival
            # path so room bounds and interpolation describe this room's view.
            scene.player.reset_camera_after_arrival()
            await process_frame
            await process_frame
            mass._refresh_view()
            scene.chapter_terrain.refresh_visual_chunks(mass.view_bounds,true)
            scene.world_platforms.warm(scene,scene.player.global_position)
            for key in scene.chapter_terrain.resident_chunks:
                var chunk: Node = scene.chapter_terrain.resident_chunks[key]
                var authored := 0
                for face in chunk.get_children():
                    if face.has_meta("independent_edge_art"): authored += 1
                check(authored==scene.chapter_terrain.visual_chunks[key].faces.size(),id+" resident slope chunk has every independent rim")
                terrain_rims += authored
            var expected := 0
            for key in mass.rim_chunks:
                if mass.rim_chunks[key].bounds.intersects(mass.view_bounds):
                    expected += 1
                    check(mass.resident_rims.has(key),id+":"+String(room.id)+" visible authored rim resident")
            if expected>0: covered_rooms += 1
            peak = maxi(peak,mass.resident_rims.size())
            for key in mass.resident_rims:
                check(mass.rim_chunks[key].bounds.intersects(mass.view_bounds.grow(384)),id+" distant edge nodes retire")
        check(scene.cave_world.get_node("SolidCaveMass").get_child_count()==count,id+" visual room sweep preserves collision")
        check(terrain_rims>0,id+" authored slope/terrain floor edges installed")
        var platform_count := 0
        for data in scene.config.platforms:
            if data.has("terrain_id"): continue
            var platform: Node = LEVEL_HOST.find(scene, String(data.id))
            if platform==null: continue
            if platform.has_node("AuthoredFloor"):
                platform_count += 1
                check(platform.has_node("AuthoredCeiling"),id+" stone ledge also has independent underside")
        check(platform_count>0,id+" stone platform rims installed")
        var region_host := LEVEL_HOST.region_parent(scene)
        var foliage_back := region_host.get_node_or_null("SurfaceFoliageBack") as Node2D
        var foliage_front := region_host.get_node_or_null("SurfaceFoliageFront") as Node2D
        check(foliage_back != null and foliage_front != null, id + " surface foliage back and front layers attached")
        if foliage_back != null and foliage_front != null:
            var detached_from_terrain := scene.chapter_terrain.get_node_or_null("SurfaceFoliageBack") == null and scene.chapter_terrain.get_node_or_null("SurfaceFoliageFront") == null
            check(detached_from_terrain and foliage_back.get_index() > scene.chapter_terrain.get_index() and foliage_back.z_index == -1 and foliage_front.z_index == 13 and not foliage_front.z_as_relative,
                id + " SurfaceFoliageBack overlays WalkableContour at z=-1 on region container after ChapterTerrain while SurfaceFoliageFront skims ankles at z=13")
            check(_count_polygons_recursive(foliage_back) == 0 and _count_polygons_recursive(foliage_front) == 0 and _count_colliders_recursive(foliage_back) == 0 and _count_colliders_recursive(foliage_front) == 0,
                id + " surface foliage keeps zero Polygon2D and zero collision nodes")
            var expected_min_kinds := 3 if String(scene._art_theme_id()) == "silent_crown" else 4
            check(foliage_back.theme_id == String(scene._art_theme_id()) and foliage_back.distinct_motif_kinds().size() >= expected_min_kinds,
                id + " surface foliage populates chapter-exclusive biome motifs")
            check(foliage_back.layer_cluster_count(0) > 0 and foliage_back.layer_cluster_count(1) > 0 and foliage_back.sloped_cluster_count() > 0,
                id + " surface foliage covers back, front and sloped terrain segments")
        metrics.append({"region":id,"room_views":scene.config.map_rooms.size(),"views_with_cave_rims":covered_rooms,"cave_edges":mass.rim_descriptors.size(),"rim_chunks":mass.rim_chunks.size(),"peak_resident_rims":peak,"terrain_rims":terrain_rims,"stone_platforms":platform_count})
        scene.free()
        await process_frame
    print("WORLD_RIM_METRICS ",JSON.stringify(metrics))
    print("WORLD_RIMS checks=%d failures=%d" % [checks,failures])
    quit(1 if failures else 0)
