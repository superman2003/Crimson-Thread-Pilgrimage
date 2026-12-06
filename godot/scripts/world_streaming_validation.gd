extends SceneTree
const LEVEL_HOST := preload("res://scripts/level_host.gd")
## Graphics/configuration fixtures. Collisions stay fully resident by contract.
const TERRAIN := preload("res://scripts/chapter_terrain.gd")
const ROUTES := preload("res://scripts/world_routes.gd")
const COORDINATES := preload("res://scripts/world_coordinates.gd")
const STATE := preload("res://scripts/world_state.gd")
const PATH := "user://world_streaming_validation.json"
const PREFETCH_READY_MSEC := 8000
const EXPECTED_NEIGHBOR_TEXTURES := 6 # Two neighbors, three live textures each.
var checks := 0
var failures: Array[String] = []
var metrics: Array = []
var scene: Node

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    root.process_mode = Node.PROCESS_MODE_DISABLED
    for region_id in COORDINATES.manifest().regions:
        _terrain_checks(region_id)
    await _prefetch_checks()
    for suffix in ["", ".bak", ".tmp"]:
        DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH + suffix))
    if failures.is_empty():
        print("WORLD STREAMING PASS: %d checks; six-region visual coverage, unchanged collisions, bounded prefetch and stale-job retirement" % checks)
        quit(0)
    else:
        for failure in failures:
            push_error(failure)
        quit(1)

func _terrain_checks(region_id: String) -> void:
    var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ROUTES.config_path(region_id)))
    var config := ROUTES.apply_to(raw)
    var theme := String(config.art_theme)
    var reference := TERRAIN.new()
    root.add_child(reference)
    reference.configure(config, theme)
    var streamed := TERRAIN.new()
    root.add_child(streamed)
    var entry: Array = config.player_start
    var focus := Vector2(entry[0], entry[1])
    streamed.configure(config, theme, true, focus)
    _check(streamed.collision_regions == reference.collision_regions, region_id + " collision polygons identical")
    var collision_count := _collision_count(streamed)
    _check(collision_count == _collision_count(reference), region_id + " collision shape count identical")
    _check(streamed.walk_distance == reference.walk_distance and streamed.ramp_count == reference.ramp_count, region_id + " walkable statistics unchanged")
    var native_faces: Dictionary = {}
    var native_count := 0
    for body in reference.get_children():
        for face in body.get_children():
            if face is Polygon2D and not face.has_meta("independent_edge_art"):
                var signature := _signature(face.polygon)
                native_faces[signature] = int(native_faces.get(signature, 0)) + 1
                native_count += 1
    var described_faces := 0
    for record in streamed.visual_chunks.values():
        for points in record.faces:
            described_faces += 1
            # The authored floor rim covers the first strip of the stratum.
            # Compare the actual stone plane; rims are checked separately below.
            var stone: PackedVector2Array = points.duplicate()
            var inset := minf(12, (points[3].y - points[0].y) * 0.25)
            stone[0] += Vector2(0, inset)
            stone[1] += Vector2(0, inset)
            var signature := _signature(stone)
            _check(int(native_faces.get(signature, 0)) > 0, region_id + " chunk preserves native face geometry")
            native_faces[signature] = int(native_faces.get(signature, 0)) - 1
    _check(described_faces == native_count and native_faces.values().all(func(count): return count == 0), region_id + " no missing or duplicated source faces")
    var initial: Dictionary = streamed.streaming_snapshot()
    _check(initial.resident_faces < initial.faces, region_id + " arrival avoids building distant faces")
    var first_resident: int = initial.resident_faces
    var checked_chunks: Dictionary = {}
    # Sweep every real chunk, including edge/corner crossings and return trips.
    for key in streamed.visual_chunks:
        var center: Vector2 = streamed.visual_chunks[key].bounds.get_center()
        var view := Rect2(center - Vector2(640, 360), Vector2(1280, 720))
        streamed.refresh_visual_chunks(view, true)
        for resident in streamed.resident_chunks:
            if checked_chunks.has(resident): continue
            checked_chunks[resident] = true
            var chunk: Node = streamed.resident_chunks[resident]
            var stone_count := 0
            var rim_count := 0
            for face in chunk.get_children():
                if not face is Polygon2D: continue
                if face.has_meta("independent_edge_art"):
                    rim_count += 1
                    _check(String(face.get_meta("independent_edge_art")) == "floor", region_id + " streamed face retains floor rim")
                else:
                    stone_count += 1
            _check(stone_count == streamed.visual_chunks[resident].faces.size() and rim_count == stone_count, region_id + " each streamed stratum retains one independent rim")
        for candidate in streamed.visual_chunks:
            var record: Dictionary = streamed.visual_chunks[candidate]
            if view.intersects(record.bounds):
                _check(streamed.resident_chunks.has(candidate), region_id + " viewport coverage " + candidate)
        for resident in streamed.resident_chunks:
            _check(view.grow(streamed.KEEP_MARGIN).intersects(streamed.visual_chunks[resident].bounds), region_id + " residency respects hysteresis bounds")
        _check(_collision_count(streamed) == collision_count, region_id + " camera sweep cannot unload collision")
    _check(checked_chunks.size() == streamed.visual_chunks.size(), region_id + " every authored chunk examined")
    var view_offworld := Rect2(Vector2(-50000, -50000), Vector2(1280, 720))
    streamed.refresh_visual_chunks(view_offworld, true)
    _check(streamed.resident_chunks.is_empty(), region_id + " distant visuals released")
    _check(_collision_count(streamed) == collision_count, region_id + " offscreen terrain remains solid")
    var load_before: int = streamed.streamed_loads
    streamed.refresh_visual_chunks(Rect2(focus - Vector2(640, 360), Vector2(1280, 720)))
    _check(streamed.streamed_loads - load_before <= 2, region_id + " frame admits at most two new chunks")
    streamed.warm_focus(focus)
    _check(not streamed.resident_chunks.is_empty(), region_id + " respawn rewarms arrival geometry")
    metrics.append({"region": region_id, "faces": initial.faces, "arrival_faces": first_resident,
        "chunks": initial.chunks, "collision_shapes": collision_count, "released": streamed.streamed_releases})
    print("WORLD STREAMING REGION " + JSON.stringify(metrics[-1]))
    reference.free()
    streamed.free()

func _prefetch_checks() -> void:
    scene = load("res://scenes/World.tscn").instantiate()
    scene.world_resume = false
    scene.world_save_path = PATH
    root.add_child(scene)
    await preload("res://scripts/world_ready_validation_helper.gd").wait_for(scene)
    current_scene = scene
    await process_frame
    var host_id := scene.get_instance_id()
    var player_id: int = scene.player.get_instance_id()
    var prefetch_id: int = scene.world_prefetch.get_instance_id()
    var source := String(scene.config.id)
    var rain: Node2D = LEVEL_HOST.find(scene, "moss_rain_pipe")
    var archive: Node2D = LEVEL_HOST.find(scene, "moss_archive_return")
    scene.player.global_position = (rain.global_position + archive.global_position) * 0.5
    var journal: Dictionary = scene.story_flags.duplicate(true)
    var inventory: Dictionary = scene.inventory_counts.duplicate(true)
    var nodes := LEVEL_HOST.children(scene).size()
    var max_reads := 0
    var deadline := Time.get_ticks_msec() + PREFETCH_READY_MSEC
    while Time.get_ticks_msec() < deadline:
        var before: int = scene.world_prefetch.config_reads
        scene.world_prefetch.step(scene, 1.0 / 60)
        max_reads = maxi(max_reads, scene.world_prefetch.config_reads - before)
        var status: Dictionary = scene.world_prefetch.snapshot()
        if status.regions == 2 and status.jobs == 0 and status.queued == 0 and status.textures == EXPECTED_NEIGHBOR_TEXTURES:
            break
        await process_frame
    var status: Dictionary = scene.world_prefetch.snapshot()
    _check(status.regions == 2 and status.textures == EXPECTED_NEIGHBOR_TEXTURES and status.jobs == 0 and status.queued == 0 and status.failures == 0, "two neighboring themes warmed successfully")
    for region_id in scene.world_prefetch.configs:
        var cached: Dictionary = scene.world_prefetch.retained.get(region_id, {})
        var names: Array[String] = []
        for path in cached:
            if cached[path] is Texture2D:
                names.append(String(path).get_file())
        names.sort()
        _check(names == ["background.png", "decor_atlas.png", "platform_atlas.png"], String(region_id) + " retains exactly its live regional art")
    _check(status.jobs <= 2 and status.max_jobs <= 2 and max_reads <= 1, "bounded worker jobs and config reads")
    _check(LEVEL_HOST.children(scene).size() == nodes and String(scene.config.id) == source, "prefetch does not attach neighbor nodes to active tree")
    _check(scene.story_flags == journal and scene.inventory_counts == inventory, "prefetch cannot grant maps, journals or abilities")
    var original_portals: Array = scene.config.interactives.duplicate(true)
    scene.config.interactives.append({"kind": "world_portal", "target_config_id": "unknown_prefetch_region", "position": [scene.player.position.x, scene.player.position.y]})
    scene.world_prefetch.step(scene, 0.25)
    _check(not scene.world_prefetch.desired.has("unknown_prefetch_region"), "unknown portal target cannot displace valid warm regions")
    _check(scene.world_prefetch.failures == 0, "unknown target cannot start invalid file/resource loads")
    scene.config.interactives = original_portals
    var target := "demo_ch03_saltwhite_archive"
    var path := ROUTES.config_path(target)
    var detached: Dictionary = scene.world_prefetch.cached_raw(path)
    _check(not detached.is_empty(), "nearby archive has cached raw configuration")
    if not detached.is_empty():
        detached.map_rooms.clear()
        var intact: Dictionary = scene.world_prefetch.cached_raw(path)
        _check(not intact.map_rooms.is_empty(), "configuration cache is detached from callers")
    var hits: int = scene.world_prefetch.cache_hits
    var data: Dictionary = archive.get_meta("world_portal_data")
    var point: Array = data.target_spawn
    var cached_result: Dictionary = await scene.world_loader._preflight_async(path, Vector2(point[0], point[1]), scene.world_prefetch, scene)
    _check(not cached_result.is_empty(), "entry validation consumes cached config")
    var copy_metrics: Dictionary = scene.world_loader.last_transition
    _check(int(copy_metrics.get("preflight_copy_edges", 0)) > 0 and int(copy_metrics.get("preflight_copy_batches", 0)) > 1, "cached raw deep copy yields across measured batches")
    var batch_steps: Array = copy_metrics.get("preflight_copy_batch_steps", [])
    var batch_edges: Array = copy_metrics.get("preflight_copy_batch_edges", [])
    var batch_work: Array = copy_metrics.get("preflight_copy_batch_work_usec", [])
    var batch_wall: Array = copy_metrics.get("preflight_copy_batch_wall_usec", [])
    var copy_steps_sum := 0
    var copy_edges_sum := 0
    var copy_work_sum := 0
    for value in batch_steps: copy_steps_sum += int(value)
    for value in batch_edges: copy_edges_sum += int(value)
    for value in batch_work: copy_work_sum += int(value)
    _check(batch_steps.size() == int(copy_metrics.get("preflight_copy_batches", -1)) and batch_steps.all(func(value): return int(value) <= 8), "cached raw copy records bounded steps per frame")
    _check(batch_edges.size() == batch_steps.size() and batch_edges.all(func(value): return int(value) <= 8 * 512) and int(copy_metrics.get("preflight_copy_max_step_edges", 999)) <= 512, "cached raw copy records bounded edges per step and frame")
    _check(copy_steps_sum == int(copy_metrics.get("preflight_copy_steps", -1)) and copy_edges_sum == int(copy_metrics.get("preflight_copy_edges", -1)), "cached raw copy step and edge counters reconcile")
    _check(copy_work_sum == int(copy_metrics.get("preflight_copy_work_usec", -1)) and batch_wall.size() == batch_steps.size() and batch_wall.all(func(value): return int(value) >= 0) and int(copy_metrics.get("preflight_copy_wall_usec", 0)) >= int(copy_metrics.get("preflight_copy_work_usec", 0)), "cached raw copy work and elapsed frame timing reconcile")
    _check(scene.world_prefetch.cache_hits > hits, "preflight is a real warm-cache hit")
    scene._activate_world_portal(archive)
    _check(String(scene.config.id) == source and not scene.chapter_transitioning, "warm cache cannot bypass missing jump ability")
    scene._travel_world(path, Vector2(point[0], point[1]))
    await process_frame
    await process_frame
    _check(scene.get_instance_id() == host_id and scene.player.get_instance_id() == player_id and scene.world_prefetch.get_instance_id() == prefetch_id, "prefetch survives ordinary region handoff")
    _check(scene.config.map_rooms.size() == ROUTES.apply_to(JSON.parse_string(FileAccess.get_file_as_string(path))).map_rooms.size(), "cached raw config is not overlaid twice")
    var char_art := preload("res://scripts/hand_drawn_assets.gd")
    _assert_depth_layers_and_texture_budget(char_art, String(scene.config.id))
    scene.world_prefetch.step(scene, 1.0 / 60)
    _check(scene.world_prefetch.generation == scene.world_loader.generation and not scene.world_prefetch.configs.has(target), "arrival invalidates old source-generation cache")
    # A texture request is admitted only after the background read and bounded
    # configuration validation. Use the same preparation allowance as the first
    # warmup; the old 2s assumed synchronous validation and raced CI frame rate.
    # Stop as soon as a real request is admitted, before stepping can drain it.
    var preparation_started := Time.get_ticks_msec()
    deadline = preparation_started + PREFETCH_READY_MSEC
    var stale_request_queued := false
    while scene.world_prefetch.jobs.is_empty() and Time.get_ticks_msec() < deadline:
        # A fully warmed neighbor may have no natural texture work left. Queue
        # one normal prefetch descriptor for a currently selected, validated
        # neighbor so the fixture observes an actual ResourceLoader request.
        if not stale_request_queued:
            for region_id in scene.world_prefetch.desired:
                if not scene.world_prefetch.configs.has(region_id):
                    continue
                var record: Dictionary = scene.world_prefetch.configs[region_id]
                var theme := String(record.raw.get("art_theme", ""))
                if theme == "moss_bell":
                    theme = "moss_cavern"
                var texture_path := "res://assets/sprites/flat_maps/%s/background.png" % theme
                scene.world_prefetch.queue.append({"region": region_id, "path": texture_path,
                    "generation": scene.world_prefetch.generation, "stamp": record.stamp})
                stale_request_queued = true
                break
        scene.world_prefetch.step(scene, 1.0 / 60)
        if scene.world_prefetch.jobs.is_empty():
            await process_frame
    _check(not scene.world_prefetch.jobs.is_empty(), "stale-completion fixture has an outstanding request")
    var pending: Array = scene.world_prefetch.jobs.duplicate(true)
    var stale_before: int = scene.world_prefetch.stale_results
    var departed_generation: int = scene.world_prefetch.generation
    for job in pending:
        _check(job.generation == departed_generation and scene.world_prefetch.configs.has(job.region), "outstanding request belongs to validated departing generation")
    print("WORLD STREAMING STALE SETUP " + JSON.stringify({"elapsed_msec": Time.get_ticks_msec() - preparation_started,
        "pending": pending.size(), "config_phase": scene.world_prefetch.snapshot().config_phase}))
    scene._travel_world(ROUTES.config_path(source), Vector2(280, 3360))
    await process_frame
    scene.world_prefetch.step(scene, 1.0 / 60)
    # The engine can complete a request after the handoff. Poll without blocking
    # load_threaded_get, and require every captured request to be discarded.
    deadline = Time.get_ticks_msec() + 2000
    while pending.any(func(job): return scene.world_prefetch.jobs.has(job)) and Time.get_ticks_msec() < deadline:
        await process_frame
        scene.world_prefetch.step(scene, 1.0 / 60)
    _check(scene.world_prefetch.generation > departed_generation, "return advances beyond departing request generation")
    _check(pending.all(func(job): return not scene.world_prefetch.jobs.has(job)), "all departed-generation requests drained after return")
    _check(scene.world_prefetch.snapshot().regions <= 2 and scene.world_prefetch.snapshot().textures <= 10, "retained warm cache bounded after return")
    _check(not pending.is_empty() and scene.world_prefetch.stale_results >= stale_before + pending.size(), "every departed-generation texture completion discarded")
    _check(scene.world_prefetch.retained.is_empty(), "departed-generation textures cannot publish into arrival cache")
    scene.player.global_position = Vector2(8000, 6000)
    for unused in range(80):
        scene.world_prefetch.step(scene, 1.0 / 60)
        await process_frame
    _check(scene.world_prefetch.configs.is_empty() and scene.world_prefetch.retained.is_empty() and scene.world_prefetch.queue.is_empty(), "leaving portal neighborhood releases cache ownership")
    scene.world_prefetch.shutdown()
    _check(scene.world_prefetch.jobs.is_empty(), "journey shutdown drains worker requests")
    _assert_depth_layers_and_texture_budget(char_art, String(scene.config.id))
    print("WORLD PREFETCH METRICS " + JSON.stringify(scene.world_prefetch.snapshot()))
    scene.queue_free()
    await process_frame
    await process_frame

func _assert_depth_layers_and_texture_budget(char_art: Script, label: String) -> void:
    var art: Node2D = scene.flat_map_art
    _check(is_instance_valid(art), label + " mounts FlatMapArt")
    if not is_instance_valid(art):
        return
    var parallax_children := 0
    for child in art.get_children():
        if child is Parallax2D:
            parallax_children += 1
    _check(parallax_children == 3, label + " keeps exactly three direct Parallax2D layers")
    var diorama: Node2D = art.get_node_or_null("WorldSanctuaryDiorama")
    var occluders: Node2D = art.get_node_or_null("WorldForegroundOccluders")
    var expected_sites: int = scene.config.get("save_points", []).size() + scene.config.get("npcs", []).size()
    _check(diorama != null and not (diorama is Parallax2D) and diorama.diorama_count() == expected_sites,
        label + " builds hand-drawn sanctuary dioramas for every shrine and NPC")
    _check(occluders != null and not (occluders is Parallax2D) and occluders.occluder_count() > 0,
        label + " builds 1.36x/1.52x foreground occluder descriptors as plain Node2D")
    var regional_paths: Array = scene.world_loader.region_texture_paths(String(scene._art_theme_id()))
    var regional_names: Array[String] = []
    for p in regional_paths:
        regional_names.append(String(p).get_file())
    regional_names.sort()
    _check(regional_names == ["background.png", "decor_atlas.png", "platform_atlas.png"],
        label + " warms only the three regional flat-map textures")
    for cached_key in art.texture_cache.keys():
        var fname := String(cached_key).get_file()
        _check(fname != "terrain_atlas.png" and fname != "rock_mass_large.png",
            label + " FlatMapArt never loads forbidden heavy atlas " + fname)
    for held_key in char_art.textures.keys():
        var held_path := String(held_key)
        if held_path.begins_with("res://assets/sprites/flat_maps/") and not held_path.begins_with("res://assets/sprites/flat_maps/shared_ink/"):
            var held_file := held_path.get_file()
            _check(held_file in ["background.png", "decor_atlas.png", "platform_atlas.png"],
                label + " ART.textures holds only the three regional flat-map textures (" + held_file + ")")

func _signature(points: PackedVector2Array) -> String:
    return str(points)

func _collision_count(terrain: Node) -> int:
    var count := 0
    for body in terrain.get_children():
        for child in body.get_children():
            if child is CollisionPolygon2D:
                count += 1
    return count

func _check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures.append(label)
        print("WORLD STREAMING FAILED: " + label)
