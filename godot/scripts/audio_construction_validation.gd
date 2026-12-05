extends SceneTree
## Real audio streams, production preparation jobs and cancellation boundaries.
const DIRECTOR := preload("res://scripts/audio_director.gd")
const AMBIENCE := preload("res://scripts/audio_ambience.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")
const ROUTES := preload("res://scripts/world_routes.gd")
const PLAYER_AUDIO := preload("res://scripts/player_audio.gd")
const TERRAIN := preload("res://scripts/chapter_terrain.gd")
const PLATFORM_BODY := preload("res://scripts/world_platform_body.gd")
const LEVEL_SCENERY := preload("res://scripts/level_scenery.gd")
const AUDIO_JOBS := ["_begin_audio", "_start_audio_explore", "_start_audio_ambience"]
const SIX_REGION_FOOTSTEPS := [
    {"region": "demo_ch01_moss_bell_court", "art_theme": "moss_cavern", "theme": "moss", "fallback": "moss",
        "ground_material": "moss_stone", "bridge_material": "bronze_bridge",
        "ground_surface": "moss_stone", "bridge_surface": "bronze_bridge",
        "ground_key": "moss", "bridge_key": "copper",
        "terrain_ground_kind": "soil", "terrain_bridge_kind": "bridge",
        "terrain_ground_surface": "moss_stone", "terrain_bridge_surface": "bronze_bridge", "terrain_bridge_explicit": ""},
    {"region": "demo_ch02_rain_foundry_canal", "art_theme": "rain_foundry", "theme": "copper", "fallback": "wet",
        "ground_material": "wet_metal", "bridge_material": "sluice_bridge",
        "ground_surface": "wet_metal", "bridge_surface": "sluice_bridge",
        "ground_key": "wet", "bridge_key": "copper",
        "terrain_ground_kind": "bridge", "terrain_bridge_kind": "ruin",
        "terrain_ground_surface": "wet_metal", "terrain_bridge_surface": "rain_stone", "terrain_bridge_explicit": "rain_stone"},
    {"region": "demo_ch03_saltwhite_archive", "art_theme": "salt_archive", "theme": "salt", "fallback": "salt",
        "ground_material": "salt_marble", "bridge_material": "vellum_bridge",
        "ground_surface": "salt_marble", "bridge_surface": "vellum_bridge",
        "ground_key": "salt", "bridge_key": "fiber",
        "terrain_ground_kind": "ruin", "terrain_bridge_kind": "bridge",
        "terrain_ground_surface": "salt_marble", "terrain_bridge_surface": "vellum_bridge", "terrain_bridge_explicit": ""},
    {"region": "demo_ch04_broken_string_greenhouse", "art_theme": "string_greenhouse", "theme": "fiber", "fallback": "glass",
        "ground_material": "greenhouse_loam", "bridge_material": "glassvine_bridge",
        "ground_surface": "greenhouse_loam", "bridge_surface": "glassvine_bridge",
        "ground_key": "fiber", "bridge_key": "glass",
        "terrain_ground_kind": "soil", "terrain_bridge_kind": "bridge",
        "terrain_ground_surface": "greenhouse_loam", "terrain_bridge_surface": "glassvine_bridge", "terrain_bridge_explicit": ""},
    {"region": "demo_ch05_obsidian_pilgrim_road", "art_theme": "obsidian_pilgrim", "theme": "obsidian", "fallback": "obsidian",
        "ground_material": "obsidian_basalt", "bridge_material": "ember_bridge",
        "ground_surface": "obsidian_basalt", "bridge_surface": "ember_bridge",
        "ground_key": "obsidian", "bridge_key": "fiber",
        "terrain_ground_kind": "ruin", "terrain_bridge_kind": "bridge",
        "terrain_ground_surface": "obsidian_basalt", "terrain_bridge_surface": "ember_bridge", "terrain_bridge_explicit": ""},
    {"region": "demo_ch06_silent_crown_core", "art_theme": "silent_crown", "theme": "obsidian", "fallback": "obsidian",
        "ground_material": "crown_bone", "bridge_material": "void_bridge",
        "ground_surface": "crown_bone", "bridge_surface": "void_bridge",
        "ground_key": "obsidian", "bridge_key": "glass",
        "terrain_ground_kind": "ruin", "terrain_bridge_kind": "bridge",
        "terrain_ground_surface": "crown_bone", "terrain_bridge_surface": "void_bridge", "terrain_bridge_explicit": ""},
]
var checks := 0
var failures := 0
var world: Node
var cancel_stage := ""
var exit_stage := ""
var observed := {}
var work: Array = []

class AmbienceChapter:
    extends Node
    var chapter_short_id := ""

class AudibleFootstepPlayer:
    extends "res://scripts/player_controller.gd"
    func _should_play_sfx() -> bool: return true

class SceneryHostStub:
    extends Node2D
    var flat_map_art = null
    var art_theme := "moss_cavern"
    func _art_theme_id() -> String: return art_theme

class AudioHost:
    extends "res://scripts/main_level.gd"
    func _ready() -> void: pass
    func _process(_delta: float) -> void: pass
    func _should_autoplay_audio() -> bool: return true

class ObservedWorld:
    extends "res://scripts/main_level.gd"
    signal audio_stage(stage: String)
    # Exercise the actual audio branch under both GL and headless fixtures.
    func _should_autoplay_audio() -> bool: return true
    func _begin_audio() -> void:
        super._begin_audio()
        audio_stage.emit("begin")
    func _start_audio_explore() -> void:
        super._start_audio_explore()
        audio_stage.emit("explore")
    func _start_audio_ambience() -> void:
        super._start_audio_ambience()
        audio_stage.emit("ambience")

func _initialize() -> void:
    call_deferred("run")

func check(ok: bool, message: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        push_error(message)

func exported_audio_remaps() -> void:
    # Mount a real miniature pack with imported AudioStream resources and
    # .remap entries, deliberately without their raw OGG/WAV files.
    var pack := PCKPacker.new()
    var pack_path := "user://audio_export_contract.pck"
    check(pack.pck_start(ProjectSettings.globalize_path(pack_path)) == OK,"start remap-only audio fixture")
    var sources := ["res://assets/audio/sfx/kenney/impact/footstep_grass_003.ogg","res://assets/audio/seals/ward_prepare.wav"]
    var aliases: Array[String] = []
    var remap_only := "res://assets/audio/ambience/amb_ci_remap_only_os_1.ogg"
    var raw_only := "res://assets/audio/ambience/amb_ci_raw_only_os_1.ogg"
    for index in sources.size():
        var extension: String = String(sources[index]).get_extension()
        var alias := "res://__audio_export_contract/stream_%d.%s" % [index,extension]
        var resource_path := "res://__audio_export_contract/stream_%d.tres" % index
        var saved := "user://audio_export_stream_%d.tres" % index
        var remap := "user://audio_export_stream_%d.remap" % index
        var stream := DIRECTOR._load_stream(sources[index])
        check(stream != null,"fixture starts with a real " + extension + " stream")
        check(ResourceSaver.save(stream,saved) == OK,"save native audio fixture resource")
        var file := FileAccess.open(remap,FileAccess.WRITE)
        file.store_string('[remap]\npath="%s"\n' % resource_path)
        file.close()
        check(pack.add_file(resource_path,ProjectSettings.globalize_path(saved)) == OK,"pack native stream")
        check(pack.add_file(alias+".remap",ProjectSettings.globalize_path(remap)) == OK,"pack the export remap")
        if extension == "ogg":
            check(pack.add_file(remap_only+".remap",ProjectSettings.globalize_path(remap)) == OK,
                "pack remap-only ambience variant at the production naming path")
            check(pack.add_file(raw_only,ProjectSettings.globalize_path(sources[index])) == OK,
                "pack raw ambience variant without an import or remap")
        aliases.append(alias)
    check(pack.flush() == OK,"finish real audio fixture pack")
    pack = null
    check(ProjectSettings.load_resource_pack(ProjectSettings.globalize_path(pack_path)),"mount exported audio fixture")
    check(not FileAccess.file_exists(remap_only) and ResourceLoader.exists(remap_only,"AudioStream"),
        "ambience export fixture has an imported stream but no raw OGG")
    check(FileAccess.file_exists(raw_only) and not ResourceLoader.exists(raw_only,"AudioStream"),
        "ambience source fixture has raw OGG but no imported stream")
    var chapter := AmbienceChapter.new()
    chapter.chapter_short_id = "ci_remap_only"
    check(AMBIENCE.probe_oneshot_variant_count(chapter) == 1,
        "production ambience probe counts the export remap")
    chapter.chapter_short_id = "ci_raw_only"
    check(AMBIENCE.probe_oneshot_variant_count(chapter) == 1,
        "production ambience probe counts the unimported source OGG")
    chapter.free()
    for alias in aliases:
        check(not FileAccess.file_exists(alias) and ResourceLoader.exists(alias,"AudioStream"),"export fixture has a remap and no raw audio file")
        var once := DIRECTOR.load_cached(alias,false)
        var looping := DIRECTOR.load_cached(alias,true)
        check(once != null and looping != null and once.get_length() > 0,"exported audio decodes through production loader")
        check(once != looping and once == DIRECTOR.load_cached(alias,false),"each loop policy owns its stream and retains cache identity")
        if once is AudioStreamOggVorbis:
            check(not once.loop and looping.loop,"OGG loop flag cannot leak across policy keys")
        elif once is AudioStreamWAV:
            check(once.loop_mode == AudioStreamWAV.LOOP_DISABLED and looping.loop_mode == AudioStreamWAV.LOOP_FORWARD,"WAV loop flag cannot leak across policy keys")
    DIRECTOR._stream_cache.clear()

func state(host: Node) -> Dictionary:
    var director: Node = host.audio_director
    var result := {"chapter":director.chapter_short_id,"volumes":director.user_volumes.duplicate(),"players":[],"timers":[]}
    for player in [director.explore_player,director.ambience_bed_player]:
        result.players.append({"name":String(player.name),"bus":String(player.bus),
            "loop":player.stream.loop,"length":player.stream.get_length(),"playing":player.playing})
    for child in director.get_children():
        if child is Timer:
            result.timers.append({"name":String(child.name),"one_shot":child.one_shot,"stopped":child.is_stopped()})
    return result

func retire_host(host: Node) -> void:
    host._release_region_audio()
    var director: Node = host.audio_director
    check(director.region_audio_released and not director.autoplay_enabled,
        "release invalidates the director before budgeted eviction")
    # Late calls model continuations already queued when cancellation was seen.
    # Both public host stages and direct director stages must stay retired.
    host._start_audio_explore()
    host._start_audio_ambience()
    director._play_explore_track(director._explore_track_path())
    director._start_ambience()
    host._release_region_audio()
    check(host.bgm_player == null or host.bgm_player.stream == null,
        "repeated release and late exploration cannot reacquire playback")
    check(director.ambience_bed_player == null or director.ambience_bed_player.stream == null,
        "late ambience cannot reacquire playback")
    for timer in [director.oneshot_timer, director.anvil_timer]:
        if is_instance_valid(timer): check(timer.is_stopped(), "retired ambience timers remain stopped")
    for tween in [director.explore_tween, director.transit_tween]:
        check(tween == null or not tween.is_valid(), "retirement cancels audio envelopes before eviction")
    check(await RETIRE.drain(self), "streams retire while the released director is still alive")
    host.free()
    await process_frame
    check(await RETIRE.drain(self), "all staged streams and playbacks retire")
    check(DIRECTOR.instance == null and DIRECTOR._stream_cache.is_empty(), "retirement releases director and decoded cache")

func chapter_fixture(id: String) -> void:
    var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ROUTES.config_path(id)))
    var host := AudioHost.new()
    host.config = config
    root.add_child(host)
    var plan: Array = host._region_prepare_jobs(config)
    var methods: Array = []
    for job in plan:
        if String(job.method) in AUDIO_JOBS or String(job.method) == "_prepare_audio": methods.append(String(job.method))
    check(methods == AUDIO_JOBS, "production preparation admits three ordered audio jobs")
    var deltas: Array = []
    var maximum := 0
    for method in methods:
        var before := DIRECTOR._stream_cache.size()
        host.call(method)
        var added := DIRECTOR._stream_cache.size() - before
        maximum = maxi(maximum,added)
        deltas.append({"method":method,"decoded_streams":added})
        if method == "_begin_audio":
            check(DIRECTOR._stream_cache.is_empty() and host.bgm_player.stream == null,
                "initialization creates buses and ownership without loading either track")
            check(host.audio_director.chapter_short_id == DIRECTOR._short_chapter_id(id), "chapter identity is ready before track jobs")
        if method == "_start_audio_explore":
            check(host.bgm_player.stream == DIRECTOR._stream_cache.get(host.audio_director._explore_track_path()+"|1")
                and host.audio_director.ambience_bed_player == null, "explore admission loads only the selected looping music")
        await process_frame
    check(maximum <= 1 and DIRECTOR._stream_cache.size() == 2,
        "each admission decodes at most one stream and the completed chapter has both")
    var staged := state(host)
    var bed_path: String = host.audio_director._ambience_bed_path()
    check(host.audio_director.ambience_bed_player.stream == DIRECTOR._stream_cache.get(bed_path+"|1"), "ambience retains the selected looping bed")
    check(staged.players[0].loop and staged.players[1].loop and staged.players[0].playing and staged.players[1].playing,
        "both actual streams loop and have started")
    work.append({"region":id,"jobs":deltas,"maximum_decodes":maximum,"published_audio":staged})
    await retire_host(host)
    var synchronous := AudioHost.new()
    synchronous.config = config
    root.add_child(synchronous)
    synchronous._prepare_audio()
    check(state(synchronous) == staged, "synchronous wrapper preserves players, buses, loop flags, volumes and timers")
    await retire_host(synchronous)

func observe_stage(stage: String) -> void:
    if (stage != cancel_stage and stage != exit_stage) or world.world_loader.phase != "loading": return
    var exiting := stage == exit_stage
    cancel_stage = ""
    exit_stage = ""
    var director: Node = world.audio_director
    var refs: Array[WeakRef] = [weakref(director)]
    if world.world_loader.transition_token != null:
        refs.append(weakref(world.world_loader.transition_token))
    var streams := 0
    for player in [director.explore_player,director.ambience_bed_player]:
        if is_instance_valid(player) and player.stream != null:
            streams += 1
            refs.append(weakref(player.stream))
            if player.has_stream_playback(): refs.append(weakref(player.get_stream_playback()))
    observed = {"stage":stage,"target":String(world.config.id),"stream_count":streams,"refs":refs}
    if exiting: world.queue_free()
    else: world.world_loader.cancel_transition()

func progress() -> String:
    return var_to_str([world.currency_count,world.inventory_counts,world.story_flags,world.build_system.serialize(),world.player.hp,world.player.energy])

func wait_idle() -> void:
    for unused in 4000:
        if world.world_loader.phase == "idle": return
        await process_frame
    check(false,"audio transition returns to idle")

func cancel_audio(stage: String) -> void:
    var source: String = world.config.id
    var position: Vector2 = world.player.global_position
    var before := progress()
    var path := ROUTES.config_path("demo_ch02_rain_foundry_canal")
    var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
    observed = {}
    cancel_stage = stage
    world._request_world_travel(path,Vector2(config.player_start[0],config.player_start[1]))
    await wait_idle()
    check(not observed.is_empty() and String(observed.get("stage","")) == stage,
        "cancellation observes the requested actual audio job")
    check(String(observed.get("target","")) == String(config.id), "the observed partial director belongs to the destination")
    var expected := {"begin":0,"explore":1,"ambience":2}
    check(int(observed.get("stream_count",-1)) == int(expected[stage]), "partial destination owns exactly the completed track admissions")
    check(bool(world.world_loader.last_transition.get("rolled_back",false)) and String(world.config.id) == source,
        "audio cancellation rebuilds the source instead of publishing the target")
    check(world.player.global_position == position and progress() == before,
        "audio cancellation preserves settled position, inventory and progress")
    var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(world.world_save_path))
    check(String(saved.get("current_region","")) == source, "partial audio never publishes the destination save")
    check(DIRECTOR.instance == world.audio_director and world.bgm_player.stream != null
        and world.audio_director.ambience_bed_player.stream != null, "source rollback owns complete exploration and ambience")
    check(await RETIRE.drain(self), "cancelled destination playback releases AudioServer ownership")
    for ref in observed.get("refs",[]): check(ref.get_ref() == null, "cancelled destination director, stream and playback are released")
    work.append({"cancel_stage":stage,"stream_count":observed.get("stream_count",-1),"source_restored":String(world.config.id)})
    observed.clear()


func exit_partial_audio(stage: String) -> void:
    const SAVE := "user://audio_construction_exit_validation.json"
    world = ObservedWorld.new()
    world.world_mode = true
    world.world_resume = false
    world.world_save_path = SAVE
    world.audio_stage.connect(observe_stage)
    root.add_child(world)
    for unused in 4000:
        if world.initial_region_ready: break
        await process_frame
    check(world.initial_region_ready, "exit fixture publishes source before requesting travel")
    if not world.initial_region_ready:
        world.free()
        world = null
        return
    current_scene = world
    var source: String = world.config.id
    var host_ref: WeakRef = weakref(world)
    var loader_ref: WeakRef = weakref(world.world_loader)
    var path := ROUTES.config_path("demo_ch02_rain_foundry_canal")
    var target: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
    observed = {}
    exit_stage = stage
    world._request_world_travel(path,Vector2(target.player_start[0],target.player_start[1]))
    for unused in 4000:
        if host_ref.get_ref() == null: break
        await process_frame
    check(host_ref.get_ref() == null, "actual World exits during " + stage + " preparation")
    check(not observed.is_empty() and String(observed.get("stage","")) == stage,
        "exit reaches the requested production audio stage")
    var expected := {"begin":0,"explore":1,"ambience":2}
    check(int(observed.get("stream_count",-1)) == int(expected[stage]), "exit captures exactly the admitted destination streams")
    world = null
    current_scene = null
    await process_frame
    check(await RETIRE.drain(self), "tree-exit fallback observes and retires partial playback")
    check(loader_ref.get_ref() == null, "host exit releases its suspended region loader")
    for reference in observed.get("refs",[]):
        check(reference.get_ref() == null, "host exit releases partial director, stream and playback")
    check(DIRECTOR.instance == null and DIRECTOR._stream_cache.is_empty(), "partial host exit releases singleton and cache")
    var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
    check(String(saved.get("current_region","")) == source, "host exit never saves a partially prepared destination")
    work.append({"exit_stage":stage,"source_save":source,"stream_count":observed.get("stream_count",-1)})
    observed.clear()
    for suffix in ["", ".bak", ".tmp"]:
        DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE + suffix))

func _settle_footstep_probe(player: Node, at: Vector2, frames: int = 24) -> void:
    player.respawn_at(at)
    for unused in frames:
        await physics_frame
        await process_frame

func _capture_footstep_sample(player: Node, expected_key: String, label: String) -> String:
    RETIRE.retire_tree(player)
    await process_frame
    DIRECTOR._voice_last_ms.erase("player_footstep")
    player._play_footstep()
    var step_node: AudioStreamPlayer2D = null
    for child in player.get_children():
        if child is AudioStreamPlayer2D and String(child.name).begins_with("SfxStep") and not child.is_queued_for_deletion():
            step_node = child
    var resolved_key := String(step_node.get_meta("footstep_material_key", "")) if step_node != null else ""
    var stream_path := String(step_node.get_meta("footstep_stream_path", "")) if step_node != null else ""
    var variants: Array = player.FOOTSTEP_VARIANTS.get(expected_key, [])
    check(step_node != null and step_node.stream != null and step_node.stream.get_length() > 0.0,
        label + " plays a real decoded footstep stream")
    check(resolved_key == expected_key and variants.has(stream_path),
        label + " selects expected variant family (%s -> %s)" % [resolved_key, stream_path])
    RETIRE.retire_tree(player)
    await process_frame
    return stream_path

func _walk_across_zero_gap_seam(player: CharacterBody2D, action: String, target_x: float, seam_x: float,
        from_key: String, to_key: String, label: String) -> void:
    var going_right := action == "move_right"
    var from_frames := 0
    var to_frames := 0
    var seam_frames := 0
    var transitions := 0
    var wrong: Array[String] = []
    var prev_key := ""
    Input.action_press(action)
    for unused in 180:
        await physics_frame
        await process_frame
        if not player.is_on_floor():
            continue
        var x: float = player.global_position.x
        var key := PLAYER_AUDIO.footstep_material_key(player)
        if not prev_key.is_empty() and key != prev_key:
            transitions += 1
        prev_key = key
        if absf(x - seam_x) <= 17.0:
            seam_frames += 1
        var on_from_side: bool = (x < seam_x - 1.0) if going_right else (x > seam_x + 1.0)
        var on_to_side: bool = (x > seam_x + 1.0) if going_right else (x < seam_x - 1.0)
        if on_from_side:
            from_frames += 1
            if key != from_key:
                wrong.append("x=%.1f:%s!=%s" % [x, key, from_key])
        elif on_to_side:
            to_frames += 1
            if key != to_key:
                wrong.append("x=%.1f:%s!=%s" % [x, key, to_key])
        if (going_right and x >= target_x) or (not going_right and x <= target_x):
            break
    Input.action_release(action)
    for unused in 8:
        await physics_frame
        await process_frame
    check(from_frames > 0 and to_frames > 0 and seam_frames > 0,
        "%s traverses 0-gap seam grounded (from=%d seam=%d to=%d)" % [label, from_frames, seam_frames, to_frames])
    check(wrong.is_empty(), "%s resolves exact surface on both sides (%s)" % [label, ", ".join(wrong)])
    check(transitions == 1, "%s transitions monotonically across 0-gap seam once (transitions=%d)" % [label, transitions])


func six_region_footstep_surfaces() -> void:
    var fixture := SceneryHostStub.new()
    fixture.name = "SixRegionFootstepFixture"
    fixture.process_mode = Node.PROCESS_MODE_ALWAYS
    root.add_child(fixture)
    var player_scene: PackedScene = load("res://scenes/Player.tscn")
    var player: Node = player_scene.instantiate()
    player.set_script(AudibleFootstepPlayer)
    fixture.add_child(player)
    player.feel = null

    # Whitelist boundary on PLATFORM_BODY and LEVEL_SCENERY (fresh & warmed adoption).
    var rejected_body := PLATFORM_BODY.create("bogus_platform", Rect2(0, 0, 100, 20), "floor", "unlisted_surface")
    check(not rejected_body.has_meta("footstep_surface"), "unlisted platform material does not attach footstep_surface")
    rejected_body.free()
    var decor_body := PLATFORM_BODY.create("decor_platform", Rect2(0, 0, 100, 20), "decorative", "bronze_bridge")
    check(not decor_body.has_meta("footstep_surface"), "decorative platform does not attach footstep_surface")
    decor_body.free()

    var summary: Array = []
    for entry in SIX_REGION_FOOTSTEPS:
        var region_id := String(entry.region)
        var art_theme := String(entry.art_theme)
        var theme := String(entry.theme)
        var fallback := String(entry.fallback)
        var ground_key := String(entry.ground_key)
        var bridge_key := String(entry.bridge_key)
        var surface_map := PLAYER_AUDIO.footstep_surface_map(theme, art_theme)
        fixture.art_theme = art_theme

        # 1. Authored chapter JSON: every platform material maps into the controlled whitelist,
        #    ChapterTerrain honours linked visual materials over generic kind == "bridge",
        #    and every region exposes both ground and bridge footstep families.
        var authored: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ROUTES.config_path(region_id)))
        var seen_ground := false
        var seen_bridge := false
        var linked_by_terrain: Dictionary = {}
        var region_keys := {}
        for pdata in authored.get("platforms", []):
            var pmat := String(pdata.get("material", ""))
            var mapped := PLATFORM_BODY.footstep_surface_for_material(pmat)
            check(not mapped.is_empty(), "%s platform material %s maps to whitelisted surface" % [region_id, pmat])
            if pdata.has("terrain_id"):
                var tid := String(pdata.get("terrain_id", ""))
                if not linked_by_terrain.has(tid) or PLATFORM_BODY.is_bridge_footstep_surface(mapped):
                    linked_by_terrain[tid] = mapped
            else:
                region_keys[String(surface_map.get(mapped, fallback))] = true
                if mapped == String(entry.ground_surface):
                    seen_ground = true
                elif mapped == String(entry.bridge_surface):
                    seen_bridge = true
        check(seen_ground and seen_bridge, "%s authored standalone platforms include both ground and bridge surfaces" % region_id)
        var authored_terrain := TERRAIN.new()
        fixture.add_child(authored_terrain)
        authored_terrain.configure(authored, art_theme)
        var terrain_by_id: Dictionary = {}
        for tdata in authored.get("terrain", []):
            terrain_by_id[String(tdata.get("id", ""))] = tdata
        var terrain_keys := {}
        for child in authored_terrain.get_children():
            if not child is StaticBody2D:
                continue
            var surf := String(child.get_meta("footstep_surface", ""))
            check(not surf.is_empty(), "%s authored terrain %s carries footstep_surface" % [region_id, String(child.name)])
            var tdata: Dictionary = terrain_by_id.get(String(child.name), {})
            var linked_mat := String(linked_by_terrain.get(String(child.name), ""))
            if String(tdata.get("kind", "")).to_lower() == "bridge" \
                    and String(tdata.get("footstep_surface", "")).is_empty() \
                    and String(tdata.get("material", "")).is_empty() \
                    and not linked_mat.is_empty() \
                    and not PLATFORM_BODY.is_bridge_footstep_surface(linked_mat):
                check(surf == linked_mat, "%s terrain %s preserves linked visual ground surface %s over bridge kind (got %s)" % [region_id, String(child.name), linked_mat, surf])
            var tkey := String(surface_map.get(surf, fallback))
            terrain_keys[tkey] = true
            region_keys[tkey] = true
        check(terrain_keys.has(ground_key), "%s authored terrain includes ground footstep key %s" % [region_id, ground_key])
        if region_id in ["demo_ch01_moss_bell_court", "demo_ch02_rain_foundry_canal"]:
            check(terrain_keys.has(bridge_key), "%s authored terrain includes contrasting bridge/stone footstep key %s" % [region_id, bridge_key])
        check(region_keys.has(ground_key) and region_keys.has(bridge_key),
            "%s authored geometry provides contrasting ground (%s) and bridge (%s) footstep families" % [region_id, ground_key, bridge_key])
        authored_terrain.free()

        # 2. Controlled terrain fixture: propagation, visual-material priority over bridge kind,
        #    whitelist rejection, grounded sampling and SFX switching.
        var terrain := TERRAIN.new()
        fixture.add_child(terrain)
        var ground_form := {"id": "probe_ground", "kind": String(entry.terrain_ground_kind), "depth": 24, "surface": [[80, 260], [320, 260]]}
        var bridge_form := {"id": "probe_bridge", "kind": String(entry.terrain_bridge_kind), "depth": 24, "surface": [[360, 260], [600, 260]]}
        if not String(entry.terrain_bridge_explicit).is_empty():
            bridge_form["footstep_surface"] = String(entry.terrain_bridge_explicit)
        var invalid_form := {"id": "probe_invalid", "kind": "ruin", "footstep_surface": "bogus_tag", "depth": 24, "surface": [[640, 260], [820, 260]]}
        var linked_ground_bridge_form := {"id": "probe_linked_ground_bridge", "kind": "bridge", "depth": 24, "surface": [[860, 260], [1040, 260]]}
        terrain.configure({"terrain": [ground_form, bridge_form, invalid_form, linked_ground_bridge_form], "platforms": [
            {"id": "stub_ground", "terrain_id": "probe_ground", "material": String(entry.ground_material), "rect": [80, 260, 240, 24], "collision_role": "floor"},
            {"id": "stub_linked_ground_bridge", "terrain_id": "probe_linked_ground_bridge", "material": String(entry.ground_material), "rect": [860, 260, 180, 24], "collision_role": "floor"},
        ]}, art_theme)
        var ground_body := terrain.get_node_or_null("probe_ground") as StaticBody2D
        var bridge_body := terrain.get_node_or_null("probe_bridge") as StaticBody2D
        var invalid_body := terrain.get_node_or_null("probe_invalid") as StaticBody2D
        var linked_ground_bridge_body := terrain.get_node_or_null("probe_linked_ground_bridge") as StaticBody2D
        check(ground_body != null and String(ground_body.get_meta("footstep_surface", "")) == String(entry.terrain_ground_surface),
            "%s terrain propagates ground footstep_surface" % region_id)
        check(bridge_body != null and String(bridge_body.get_meta("footstep_surface", "")) == String(entry.terrain_bridge_surface),
            "%s terrain propagates bridge/stone footstep_surface" % region_id)
        check(invalid_body != null and not invalid_body.has_meta("footstep_surface"),
            "%s terrain rejects unlisted explicit footstep_surface" % region_id)
        check(linked_ground_bridge_body != null and String(linked_ground_bridge_body.get_meta("footstep_surface", "")) == String(entry.ground_surface),
            "%s terrain linked to ground visual material is not overridden by kind == bridge" % region_id)

        player.restore_at_save_point()
        player.footstep_material = theme
        await _settle_footstep_probe(player, Vector2(200, 200))
        check(player.is_on_floor() and PLAYER_AUDIO.footstep_material_key(player) == ground_key,
            "%s terrain ground resolves %s" % [region_id, ground_key])
        var terrain_ground_path := await _capture_footstep_sample(player, ground_key, region_id + " terrain ground")

        await _settle_footstep_probe(player, Vector2(480, 200))
        check(player.is_on_floor() and PLAYER_AUDIO.footstep_material_key(player) == bridge_key,
            "%s terrain bridge/stone resolves %s" % [region_id, bridge_key])
        var terrain_bridge_path := await _capture_footstep_sample(player, bridge_key, region_id + " terrain bridge")
        check(not Array(player.FOOTSTEP_VARIANTS[ground_key]).has(terrain_bridge_path) and terrain_ground_path != terrain_bridge_path,
            "%s terrain switches to a distinct footstep asset family (%s vs %s)" % [region_id, ground_key, bridge_key])
        terrain.free()

        # 3. Standalone 0-gap abutting platform fixture: fresh PLATFORM_BODY + warmed body adoption
        #    with continuous horizontal walking across the x=320 seam in both directions.
        var ground_plat := LEVEL_SCENERY.platform(fixture, "plat_ground", Rect2(80, 420, 240, 24), Color.WHITE, String(entry.ground_material), "floor")
        var warmed_bridge := PLATFORM_BODY.create("plat_bridge", Rect2(320, 420, 240, 24), "floor")
        check(not warmed_bridge.has_meta("footstep_surface"), "%s 3-arg warmed body starts without material tag" % region_id)
        var bridge_plat := LEVEL_SCENERY.platform(fixture, "plat_bridge", Rect2(320, 420, 240, 24), Color.WHITE, String(entry.bridge_material), "floor", warmed_bridge)
        check(String(ground_plat.get_meta("footstep_surface", "")) == String(entry.ground_surface),
            "%s fresh platform carries ground footstep_surface" % region_id)
        check(bridge_plat == warmed_bridge and String(bridge_plat.get_meta("footstep_surface", "")) == String(entry.bridge_surface),
            "%s adopted warmed platform receives bridge footstep_surface" % region_id)

        player.footstep_material = theme
        await _settle_footstep_probe(player, Vector2(200, 360))
        check(player.is_on_floor() and PLAYER_AUDIO.footstep_material_key(player) == ground_key,
            "%s ground platform resolves %s" % [region_id, ground_key])
        var plat_ground_path := await _capture_footstep_sample(player, ground_key, region_id + " ground platform")

        await _walk_across_zero_gap_seam(player, "move_right", 460.0, 320.0, ground_key, bridge_key, region_id + " 0-gap right walk")
        check(player.is_on_floor() and PLAYER_AUDIO.footstep_material_key(player) == bridge_key,
            "%s bridge platform resolves %s after 0-gap walk" % [region_id, bridge_key])
        var plat_bridge_path := await _capture_footstep_sample(player, bridge_key, region_id + " bridge platform")
        check(not Array(player.FOOTSTEP_VARIANTS[ground_key]).has(plat_bridge_path) and plat_ground_path != plat_bridge_path,
            "%s platforms switch between distinct ground and bridge audio families (%s vs %s)" % [region_id, ground_key, bridge_key])

        # Cross-chapter isolation: a foreign chapter theme ignores this region's surface tag.
        var foreign_theme := "moss" if theme != "moss" else "salt"
        player.footstep_material = foreign_theme
        check(PLAYER_AUDIO.footstep_material_key(player) == foreign_theme,
            "%s bridge surface tag cannot override foreign theme %s" % [region_id, foreign_theme])
        player.footstep_material = theme

        # Ch5/Ch6 shared-"obsidian" isolation: ember_bridge and void_bridge never cross-contaminate.
        if theme == "obsidian":
            var sibling_art_theme := "silent_crown" if art_theme == "obsidian_pilgrim" else "obsidian_pilgrim"
            fixture.art_theme = sibling_art_theme
            check(PLAYER_AUDIO.footstep_material_key(player) == fallback,
                "%s bridge surface %s does not leak into sibling obsidian chapter %s" % [region_id, String(entry.bridge_surface), sibling_art_theme])
            fixture.art_theme = art_theme
            check(PLAYER_AUDIO.footstep_material_key(player) == bridge_key,
                "%s restores bridge key %s under its own art theme" % [region_id, bridge_key])

        # Continuous return walk left across the 0-gap seam back onto stone/ground.
        await _walk_across_zero_gap_seam(player, "move_left", 180.0, 320.0, bridge_key, ground_key, region_id + " 0-gap left walk")
        check(player.is_on_floor() and PLAYER_AUDIO.footstep_material_key(player) == ground_key,
            "%s ground platform resolves %s after 0-gap return walk" % [region_id, ground_key])

        # Airborne fallback: midair player does not inherit surface geometry underneath.
        player.footstep_material = theme
        player.respawn_at(Vector2(440, 220))
        for unused in 2:
            await physics_frame
            await process_frame
        check(not player.is_on_floor() and PLAYER_AUDIO.footstep_material_key(player) == fallback,
            "%s airborne player falls back to chapter default %s" % [region_id, fallback])

        ground_plat.free()
        bridge_plat.free()
        await process_frame
        summary.append({"region": region_id, "ground_key": ground_key, "bridge_key": bridge_key})

    RETIRE.retire_tree(fixture)
    fixture.free()
    await process_frame
    DIRECTOR._stream_cache.clear()
    DIRECTOR._voice_last_ms.erase("player_footstep")
    check(await RETIRE.drain(self), "six-region footstep fixture releases all audio voices")
    check(DIRECTOR.instance == null and DIRECTOR._stream_cache.is_empty(), "six-region footstep fixture leaves audio cache clean")
    work.append({"six_region_footsteps": summary})

func run() -> void:
    root.process_mode = Node.PROCESS_MODE_DISABLED
    await six_region_footstep_surfaces()
    for id in ROUTES._data().chapters:
        await chapter_fixture(String(id))
    world = ObservedWorld.new()
    world.world_mode = true
    world.world_resume = false
    world.world_save_path = "user://audio_construction_validation.json"
    world.audio_stage.connect(observe_stage)
    root.add_child(world)
    for unused in 4000:
        if world.initial_region_ready: break
        await process_frame
    current_scene = world
    check(world.initial_region_ready, "observed World publishes production startup")
    if world.initial_region_ready:
        for stage in ["begin","explore","ambience"]: await cancel_audio(stage)
    world.free()
    world = null
    current_scene = null
    await process_frame
    check(await RETIRE.drain(self), "final World audio drains")
    check(DIRECTOR.instance == null and DIRECTOR._stream_cache.is_empty(), "final World releases audio owner and stream cache")
    for stage in ["begin","explore","ambience"]: await exit_partial_audio(stage)
    exported_audio_remaps()
    var output := ProjectSettings.globalize_path("res://../artifacts/audio_preparation_retirement_v22")
    DirAccess.make_dir_recursive_absolute(output)
    var file := FileAccess.open(output.path_join("job-contract.json"),FileAccess.WRITE)
    file.store_string(JSON.stringify({"checks":checks,"failures":failures,"work":work},"  "))
    file.close()
    print("AUDIO_CONSTRUCTION checks=%d failures=%d" % [checks,failures])
    quit(1 if failures > 0 else 0)
