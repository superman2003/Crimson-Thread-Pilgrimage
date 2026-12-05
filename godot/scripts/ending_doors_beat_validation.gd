extends SceneTree
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
## S02 ending-doors beat: the final Boss defeat raises the three ending doors
## with the generated ending-doors chord once; reloading a completed region
## restores the doors silently. Production ch06 level with a probe that records
## the level's sound requests instead of playing them.
class ProbeLevel extends "res://scripts/main_level.gd":
    var played: Array[String] = []
    func _play_sfx(audio_key: String, volume_db: float = -7.0) -> void:
        played.append(audio_key)

const CROWN := "res://data/demo_ch06_silent_crown_core.json"
const KEY := "ch06_beat_ending_doors"
const ECHO_KEY := "ch06_beat_echo_room"
var checks := 0
var failures: Array[String] = []

func _initialize() -> void:
    call_deferred("_run")

func _check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures.append(label)

func _gates(level: Node) -> Array:
    return LEVEL_HOST.children(level).filter(func(child): return child is Area2D and String(child.get_meta("kind", "")) == "ending_gate")

func _level() -> Node:
    var level := (load("res://scenes/Main.tscn") as PackedScene).instantiate()
    level.set_script(ProbeLevel)
    level.set("config_path", CROWN)
    root.add_child(level)
    await preload("res://scripts/world_ready_validation_helper.gd").wait_for(level)
    await process_frame
    return level

## Echo-room beat (manifest ch06_beat_01): the first visit to each of the five
## echo rooms answers with the low bell phrase; other rooms and revisits do not.
func _echo_rooms(level: Node) -> void:
    _check(level.AUDIO.has(ECHO_KEY) and ResourceLoader.exists(String(level.AUDIO[ECHO_KEY])), "the echo-room beat is the generated ch06 bell phrase")
    level.set_process(false)
    level.set_physics_process(false)
    level.player.set_physics_process(false)
    level.visited_rooms.clear()
    level.current_room_id = ""
    var echo_rooms := 0
    var other_rooms := 0
    for room in level.config.get("map_rooms", []):
        var rect: Array = room.get("layout_rect", [])
        if rect.size() != 4:
            continue
        var id := String(room.get("id", ""))
        var before: int = level.played.count(ECHO_KEY)
        level.player.global_position = Vector2(float(rect[0]) + float(rect[2]) * 0.5, float(rect[1]) + float(rect[3]) * 0.5)
        level._update_room_visit()
        if String(level.current_room_id) != id:
            continue
        var rang: bool = level.played.count(ECHO_KEY) == before + 1
        if id.begins_with("echo_"):
            echo_rooms += 1
            _check(rang, "first visit to %s rings the bell phrase once" % id)
        else:
            other_rooms += 1
            _check(level.played.count(ECHO_KEY) == before, "%s is not an echo room and stays quiet" % id)
    _check(echo_rooms == 5 and other_rooms >= 5, "all five echo rooms and the other rooms were walked (%d, %d)" % [echo_rooms, other_rooms])
    var total: int = level.played.count(ECHO_KEY)
    for room in level.config.get("map_rooms", []):
        var rect: Array = room.get("layout_rect", [])
        if rect.size() != 4 or not String(room.get("id", "")).begins_with("echo_"):
            continue
        level.player.global_position = Vector2(float(rect[0]) + float(rect[2]) * 0.5, float(rect[1]) + float(rect[3]) * 0.5)
        level._update_room_visit()
    _check(level.played.count(ECHO_KEY) == total, "revisiting the echo rooms does not ring again")
    level.config["id"] = "demo_ch01_moss_bell_court"
    _check(not level._play_echo_room_beat({"id": "echo_moss"}), "a room named echo_* in another region stays quiet")
    level.config["id"] = "demo_ch06_silent_crown_core"

func _ending_banner(level: Node) -> void:
    var label: Label = level.win_label
    var copy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world_narrative.json")).endings
    for ending: String in ["ending_a", "ending_b", "ending_c"]:
        label.text = String(copy[ending].message)
        label.show()
        await process_frame
        await process_frame
        var bounds := label.get_rect()
        var hud: Control = level.ui_shell
        _check(label.get_line_count() >= 2 and label.get_visible_line_count() == label.get_line_count(),
            "%s conclusion wraps and shows every line" % ending)
        _check(is_equal_approx(bounds.get_center().x, hud.size.x * .5) and bounds.position.x >= 32
            and bounds.end.x <= hud.size.x - 32,
            "%s conclusion remains centered inside the logical HUD" % ending)
        _check(label.text == String(copy[ending].message), "%s keeps the authored conclusion unchanged" % ending)
    label.hide()


func _effective_z(node: CanvasItem) -> int:
    var total := 0
    var cur: Node = node
    while cur is CanvasItem:
        var item := cur as CanvasItem
        total += item.z_index
        if not item.z_as_relative:
            break
        cur = cur.get_parent()
    return total


func _ending_gate_craft(level: Node) -> void:
    var by_ending: Dictionary = {}
    for gate in _gates(level):
        by_ending[String(gate.get_meta("ending", ""))] = gate
    var expected_kinds := {
        "ending_a": "sealed_bell_crown",
        "ending_b": "severed_crown_arch",
        "ending_c": "woven_loom_crown"
    }
    var player_sprite := level.player.get_node_or_null("AnimatedSprite2D") as CanvasItem
    var player_idle_z := _effective_z(player_sprite) if player_sprite != null else 0
    var player_run_min_z := -10
    if is_instance_valid(level.player.grounded_run):
        for leg in level.player.grounded_run.legs:
            var foot := leg.get("foot") as CanvasItem
            if foot != null:
                player_run_min_z = mini(player_run_min_z, _effective_z(foot))
    var backdrop_max_z := -82
    if is_instance_valid(level.flat_map_art):
        for bg_name in ["CrownRunbackLandmarks", "Landmark_silent_throne"]:
            var bg_node := level.flat_map_art.get_node_or_null(bg_name) as CanvasItem
            if bg_node != null:
                backdrop_max_z = maxi(backdrop_max_z, _effective_z(bg_node))
    _check(player_idle_z == 0 and player_run_min_z <= -10,
        "player reference z layers remain idle=%d run_min=%d" % [player_idle_z, player_run_min_z])
    var seen_kinds: Dictionary = {}
    var seen_silhouettes: Dictionary = {}
    var seen_crowns: Dictionary = {}
    var seen_glows: Dictionary = {}
    var seen_crests: Dictionary = {}
    var top_y_by_ending: Dictionary = {}
    var span_x_by_ending: Dictionary = {}
    var crown_span_by_ending: Dictionary = {}
    var saved_player_pos: Vector2 = level.player.global_position
    for ending in ["ending_a", "ending_b", "ending_c"]:
        var gate: Area2D = by_ending.get(ending) as Area2D
        _check(gate != null, "%s ending gate exists for craft inspection" % ending)
        if gate == null:
            continue
        var shape_node: CollisionShape2D = null
        for child in gate.get_children():
            if child is CollisionShape2D:
                shape_node = child
                break
        var rect_shape := shape_node.shape as RectangleShape2D if shape_node != null else null
        _check(rect_shape != null and rect_shape.size == Vector2(150, 150),
            "%s ending gate keeps original 150x150 interaction box" % ending)
        var sprite := gate.get_node_or_null("EndingGateSprite") as Sprite2D
        var atlas_path := (sprite.texture as AtlasTexture).atlas.resource_path if sprite != null and sprite.texture is AtlasTexture and (sprite.texture as AtlasTexture).atlas != null else ""
        _check(atlas_path.contains("original_interactables"), "%s retains original archway sprite base" % ending)
        var craft := gate.get_node_or_null("EndingGateCraft") as Node2D
        var glow := gate.get_node_or_null("EndingGateGlow") as Line2D
        var crest := gate.get_node_or_null("EndingGateCrest") as Line2D
        _check(craft != null and craft.get_child_count() == 0,
            "%s attaches a non-colliding bespoke crown craft silhouette node" % ending)
        _check(glow != null and glow.points.size() >= 8 and crest != null and crest.points.size() >= 6,
            "%s keeps distinct glow and crest contours" % ending)
        # All door visual children must stay strictly behind Player stationary (0) and running far foot (-10),
        # and strictly in front of throne room backdrops (-82..-120).
        var visual_count := 0
        var all_behind_player := true
        var all_in_front_of_backdrop := true
        for child in gate.get_children():
            if not (child is CanvasItem) or child is CollisionShape2D or String(child.name) == "Wayfinding":
                continue
            visual_count += 1
            var eff_z := _effective_z(child as CanvasItem)
            if eff_z >= player_idle_z or eff_z >= player_run_min_z:
                all_behind_player = false
            if eff_z <= backdrop_max_z:
                all_in_front_of_backdrop = false
        _check(visual_count == 4 and all_behind_player and all_in_front_of_backdrop,
            "%s all four door visual layers stay strictly behind Player (0/-10) and in front of backdrop (%d)" % [ending, backdrop_max_z])
        if sprite != null and craft != null and glow != null and crest != null:
            var sz := _effective_z(sprite)
            var cz := _effective_z(craft)
            var gz := _effective_z(glow)
            var rz := _effective_z(crest)
            _check(sz < cz and cz < gz and gz < rz and rz < player_run_min_z,
                "%s internal door layer order (%d < %d < %d < %d < %d)" % [ending, sz, cz, gz, rz, player_run_min_z])
        var wayfinding := gate.get_node_or_null("Wayfinding") as CanvasItem
        _check(wayfinding != null and _effective_z(wayfinding) > player_idle_z,
            "%s proximity wayfinding prompt remains readable above the player" % ending)
        if craft == null or glow == null or crest == null:
            continue
        _check(not ("emblem_segments" in craft),
            "%s removes unused test-only emblem_segments property" % ending)
        _check(LEVEL_HOST.of(craft) == level,
            "%s EndingGateCraft resolves real level host through ancestor chain" % ending)
        var craft_kind := String(craft.get("craft_kind"))
        var silhouette: PackedVector2Array = craft.get("silhouette_polygon")
        var crown: PackedVector2Array = craft.get("crown_points")
        _check(craft_kind == expected_kinds[ending] and String(craft.get_meta("craft_kind", "")) == craft_kind,
            "%s uses dedicated crown craft kind %s" % [ending, expected_kinds[ending]])
        _check(silhouette.size() >= 10 and crown.size() >= 7,
            "%s authors real rendered crown silhouette geometry (%d/%d)" % [ending, silhouette.size(), crown.size()])
        seen_kinds[craft_kind] = true
        seen_silhouettes[str(silhouette)] = true
        seen_crowns[str(crown)] = true
        seen_glows[str(glow.points)] = true
        seen_crests[str(crest.points)] = true
        var min_x := INF
        var max_x := -INF
        var min_y := INF
        for pt in silhouette:
            min_x = minf(min_x, pt.x)
            max_x = maxf(max_x, pt.x)
            min_y = minf(min_y, pt.y)
        top_y_by_ending[ending] = min_y
        span_x_by_ending[ending] = max_x - min_x
        var crown_min_x := INF
        var crown_max_x := -INF
        for pt in crown:
            crown_min_x = minf(crown_min_x, pt.x)
            crown_max_x = maxf(crown_max_x, pt.x)
        crown_span_by_ending[ending] = crown_max_x - crown_min_x
        if ending == "ending_a":
            _check(glow.closed and is_equal_approx(absf(min_x), max_x) and min_y <= -80.0,
                "ending_a sealed bell-crown keeps a closed symmetric cupola contour")
        elif ending == "ending_b":
            var cleft_y := -INF
            for pt in silhouette:
                if absf(pt.x) <= 2.0:
                    cleft_y = maxf(cleft_y, pt.y)
            _check(not glow.closed and cleft_y > min_y + 30.0 and crown_min_x < -40.0 and crown_max_x > 40.0,
                "ending_b severed crown splits open cleanly below its fractured wing tips")
        else:
            _check(glow.closed and crest.closed, "ending_c woven loom crown closes both loom halo and diamond crest")
        # Move camera onto this gate so DecorativeMotion viewport check sees it on-screen.
        level.player.global_position = gate.global_position
        if level.player.has_method("reset_camera_after_arrival"):
            level.player.reset_camera_after_arrival()
        var cam := level.player.get_node_or_null("Camera2D") as Camera2D
        if cam != null:
            cam.force_update_scroll()
        await process_frame
        var prev_enabled := MOTION.enabled
        var prev_overlay := String(level.active_overlay)
        MOTION.enabled = true
        level.active_overlay = ""
        var start_elapsed := float(craft.get("elapsed"))
        craft._process(0.05)
        var live_elapsed := float(craft.get("elapsed"))
        _check(live_elapsed > start_elapsed,
            "%s crown craft advances glow pulse when visible and unpaused" % ending)
        level.active_overlay = "map"
        craft._process(0.08)
        _check(is_equal_approx(float(craft.get("elapsed")), live_elapsed),
            "%s crown craft freezes glow pulse while map overlay is open" % ending)
        level.active_overlay = ""
        # Reduced motion must freeze the decorative glow pulse without altering silhouette or box.
        MOTION.enabled = false
        craft._process(1.0)
        _check(is_equal_approx(float(craft.get("elapsed")), live_elapsed),
            "%s crown craft freezes glow pulse under reduced motion" % ending)
        MOTION.enabled = prev_enabled
        level.active_overlay = prev_overlay
    level.player.global_position = saved_player_pos
    _check(seen_kinds.size() == 3 and seen_silhouettes.size() == 3 and seen_crowns.size() == 3,
        "all three ending doors have pairwise distinct crown craft silhouettes")
    _check(seen_glows.size() == 3 and seen_crests.size() == 3,
        "all three ending doors have pairwise distinct glow and crest contours")
    _check(float(top_y_by_ending.get("ending_c", 0.0)) < float(top_y_by_ending.get("ending_a", 0.0))
        and float(span_x_by_ending.get("ending_c", 0.0)) > float(span_x_by_ending.get("ending_a", 0.0))
        and float(crown_span_by_ending.get("ending_c", 0.0)) > float(crown_span_by_ending.get("ending_a", 0.0)),
        "ending_c loom shuttle crown rises taller and spans wider than ending_a sealed bell crown")


func _run() -> void:
    var level := await _level()
    _check(level.AUDIO.has(KEY) and ResourceLoader.exists(String(level.AUDIO[KEY])), "the beat is the generated ch06 ending-doors chord")
    _check(not level.played.has(KEY) and _gates(level).is_empty(), "no doors and no chord before the final defeat")
    level._on_enemy_died("validation_final_boss", true, "silent_crown_core")
    await process_frame
    _check(_gates(level).size() == 3, "the final defeat raises the three ending doors (%d)" % _gates(level).size())
    await _ending_gate_craft(level)
    _check(level.played.count(KEY) == 1, "the doors appear with the ending-doors chord once (%d)" % level.played.count(KEY))
    level._on_enemy_died("validation_final_boss", true, "silent_crown_core")
    level._spawn_ending_gates()
    _check(level.played.count(KEY) == 1, "a repeated defeat call or spawn request does not replay it")
    preload("res://scripts/audio_retirement.gd").retire_tree(level)
    level.queue_free()
    await process_frame
    await process_frame
    # A revisit of the completed region restores the doors without the chord
    # (the region publish path), in a fresh level.
    var revisit := await _level()
    revisit.demo_complete = true
    revisit._spawn_ending_gates()
    _check(_gates(revisit).size() == 3 and not revisit.played.has(KEY), "restored doors on a revisit stay silent")
    await _ending_banner(revisit)
    await _echo_rooms(revisit)
    preload("res://scripts/audio_retirement.gd").retire_tree(revisit)
    revisit.queue_free()
    await process_frame
    await process_frame
    _check(await preload("res://scripts/audio_retirement.gd").drain(self, 3000), "level audio is released before exit")
    if failures.is_empty():
        print("ENDING_DOORS_BEAT_PASS checks=%d" % checks)
    else:
        for label in failures:
            push_error(label)
        print("ENDING_DOORS_BEAT_FAIL failures=%d checks=%d" % [failures.size(), checks])
    call_deferred("quit", 0 if failures.is_empty() else 1)
