extends RefCounted
const LEVEL_HOST := preload("res://scripts/level_host.gd")
## Choosing what the interact key acts on: nearby interactables, locked gates and sealed rooms.
## Moved out of main_level.gd unchanged in behaviour; it keeps one-line
## methods of the same names, so callers and validations are unaffected.
const CARTOGRAPHY_UI := preload("res://scripts/cartography_runtime.gd")
const INTERACTABLE_KINDS := {
    "lever": true, "boss_gate": true, "npc": true, "save_point": true,
    "chapter_exit": true, "ending_exit": true, "ending_gate": true,
    "world_portal": true, "item": true, "death_cache": true,
    "history": true, "challenge_shrine": true, "hunt_track": true,
}
const AUTO_PICKUP_KINDS := {"item": true, "currency": true, "bell_key": true}
const EXIT_KINDS := {"chapter_exit": true, "ending_exit": true}

static var _cache_frame := -1
static var _cache_level_id := 0
static var _cache_radius := -1.0
static var _cache_player_pos := Vector2.ZERO
static var _cache_child_count := -1
static var _cache_state: Array = []
static var _cache_result: WeakRef = null
static var _cache_result_pos := Vector2.ZERO
static var _cache_has_result := false

static func on_interactable_entered(level: Node, body: Node, area: Area2D) -> void:
    if level.world_loading:
        return
    if body != level.player:
        return
    level.nearby_interactable = area
    var exit_kind := String(area.get_meta("kind", ""))
    if (exit_kind == "chapter_exit" or exit_kind == "ending_exit") and level._chapter_exit_can_open(area):
        level._defer_region_call("_activate_chapter_exit", [area])


static func on_interactable_exited(level: Node, body: Node, area: Area2D) -> void:
    if level.world_loading:
        return
    if body != level.player:
        return
    if level.nearby_interactable == area:
        level.nearby_interactable = null
    if is_instance_valid(level.ui_shell) and level.ui_shell.dialogue_area == area and level.dialogue_panel.visible:
        level._close_overlays()


static func can_interact_with_world(level: Node, allow_dialogue: bool = false) -> bool:
    if level.player == null or not is_instance_valid(level.player) or level.chapter_transitioning or level.world_loading:
        return false
    if level.player.hp <= 0 or level.player.death_timer > 0.0:
        return false
    return level.active_overlay.is_empty() or (allow_dialogue and level.active_overlay == "dialogue")


static func try_interact(level: Node, pressed_target: Area2D = null) -> void:
    if not level._can_interact_with_world(true):
        return
    # Continue the visible speaker only while it is valid and in range.
    if level.active_overlay == "dialogue":
        if level.world_mode and level.dialogue_text_label != null and level.dialogue_text_label.visible_characters >= 0 and level.dialogue_text_label.visible_characters < level.dialogue_text_label.get_total_character_count():
            level.subtitle_elapsed = level.subtitle_seconds
            level.dialogue_text_label.visible_characters = -1
            return
        level._commit_world_dialogue()
        var speaker: Area2D = null
        if level.ui_shell != null and is_instance_valid(level.ui_shell.dialogue_area):
            speaker = level.ui_shell.dialogue_area
        if speaker != null and not speaker.is_queued_for_deletion() and level.player.global_position.distance_to(speaker.global_position) <= level.INTERACTION_REACH:
            level.nearby_interactable = speaker
        else:
            level._close_overlays()
    # Overlapping Areas cannot choose the target through body-enter order.
    if level.active_overlay != "dialogue":
        level.nearby_interactable = interaction_target(level, null, pressed_target)
    if level.nearby_interactable == null or not is_instance_valid(level.nearby_interactable):
        var priority_lift := preferred_lift(level, null)
        if priority_lift != null and priority_lift.request(level.player.global_position):
            level._toast(priority_lift.last_request_text)
            return
        for lift in level.cave_lifts:
            if lift == priority_lift or not is_instance_valid(lift):
                continue
            if lift.request(level.player.global_position):
                level._toast(lift.last_request_text)
                return
        # Presses on the retired arena gate should neither restart the
        # encounter nor replace its notice with an empty-interaction toast.
        if not sealed_fight(level):
            level._toast("附近没有可交互的人物或机关。")
        return
    if bool(level.nearby_interactable.get_meta("manual_pickup", false)):
        level._on_collectible_body_entered(level.player, level.nearby_interactable)
        level.nearby_interactable = null
        return
    var kind := String(level.nearby_interactable.get_meta("kind", ""))
    if kind == "lever":
        level._activate_lever(level.nearby_interactable)
    elif kind == "boss_gate":
        level._activate_boss_gate()
    elif kind == "npc":
        if level.world_mode and level.nearby_interactable.has_meta("map_seller_region") and level.active_overlay != "dialogue":
            CARTOGRAPHY_UI.open_shop(level, level.nearby_interactable)
        else:
            level._talk_to_npc(level.nearby_interactable)
    elif kind == "history":
        level._read_history_prop(level.nearby_interactable)
    elif kind == "save_point":
        level._activate_save_point(level.nearby_interactable)
    elif kind == "chapter_exit" or kind == "ending_exit":
        level._activate_chapter_exit(level.nearby_interactable, true)
    elif kind == "world_portal":
        level._activate_world_portal(level.nearby_interactable)
    elif kind == "ending_gate":
        preload("res://scripts/ending_story_desk.gd").open(level, level.nearby_interactable)
    elif kind == "challenge_shrine":
        level._activate_challenge_shrine(level.nearby_interactable)
    elif kind == "hunt_track":
        level._activate_hunt_track(level.nearby_interactable)


static func preferred_lift(level: Node, candidate_area: Area2D) -> Node2D:
    if level.cave_lifts.is_empty() or level.player == null or not is_instance_valid(level.player) or not level.player.global_position.is_finite():
        return null
    var pos: Vector2 = level.player.global_position
    var best_lift: Node2D = null
    var best_dist_sq := INF
    for lift in level.cave_lifts:
        if not is_instance_valid(lift):
            continue
        if lift.has_method("is_player_riding") and lift.is_player_riding(level.player):
            return lift
        if not lift.has_method("interaction_distance_sq"):
            continue
        var dist_sq: float = lift.interaction_distance_sq(pos)
        if dist_sq < best_dist_sq:
            best_dist_sq = dist_sq
            best_lift = lift
    if best_lift == null:
        return null
    if candidate_area == null or not is_instance_valid(candidate_area):
        return best_lift
    var kind := String(candidate_area.get_meta("kind", ""))
    if EXIT_KINDS.has(kind) and level._chapter_exit_can_open(candidate_area):
        return null
    var area_dist_sq := pos.distance_squared_to(candidate_area.global_position)
    return best_lift if best_dist_sq < area_dist_sq else null


static func cached_interaction_target(level: Node) -> Area2D:
    if not level._can_interact_with_world():
        return null
    var target: Area2D = nearest_interactable(level, level.INTERACTION_REACH, true)
    if preferred_lift(level, target) != null:
        return null
    return target


static func interaction_target(level: Node, prompt_candidate: Area2D = null, pressed_target: Area2D = null) -> Area2D:
    # Both the prompt and the actual interaction use this availability/range.
    if not level._can_interact_with_world():
        return null
    # Distant markers reject themselves before the shared candidate scan.
    # Actual dispatch omits this optional hint and queries the complete range.
    if prompt_candidate != null:
        if prompt_candidate.is_queued_for_deletion() or not prompt_candidate.is_visible_in_tree():
            return null
        if level.player.global_position.distance_squared_to(prompt_candidate.global_position) > level.INTERACTION_REACH * level.INTERACTION_REACH:
            return null
    var target: Area2D = nearest_interactable(level, level.INTERACTION_REACH, prompt_candidate != null, pressed_target)
    if preferred_lift(level, target) != null:
        return null
    return target


static func sealed_fight(level: Node) -> bool:
    return level.boss_spawned and not level.demo_complete and is_instance_valid(level.boss_arena_lock_body)


static func nearest_interactable(level: Node, radius: float, use_cache: bool = false, pressed_target: Area2D = null) -> Area2D:
    if level.player == null or not is_instance_valid(level.player) or not level.player.global_position.is_finite() or not is_finite(radius) or radius < 0.0:
        return null
    var frame := Engine.get_process_frames()
    var level_id := level.get_instance_id()
    var player_pos: Vector2 = level.player.global_position
    var children := LEVEL_HOST.children(level)
    var bell_tongue_trial: bool = level.get("active_challenge_id") == "ch06_bell_tongue_trial"
    var state := [level.demo_complete, sealed_fight(level), level.locked_gate_bodies.size(), bell_tongue_trial]
    if use_cache and pressed_target == null and frame == _cache_frame and level_id == _cache_level_id and radius == _cache_radius \
            and player_pos == _cache_player_pos and children.size() == _cache_child_count and state == _cache_state:
        if not _cache_has_result:
            return null
        var cached: Area2D = _cache_result.get_ref() as Area2D if _cache_result != null else null
        if is_instance_valid(cached) and not cached.is_queued_for_deletion() and cached.is_visible_in_tree() \
                and cached.global_position == _cache_result_pos:
            return cached
    var prompt_eligible := false
    var best: Area2D = null
    var best_distance := radius * radius
    var preferred_best: Area2D = null
    var preferred_distance := best_distance
    for child in children:
        var area := child as Area2D
        if area == null or not is_instance_valid(area) or area.is_queued_for_deletion() or not area.is_visible_in_tree():
            continue
        var kind := String(area.get_meta("kind", ""))
        var manual_pickup:=bool(area.get_meta("manual_pickup",false))
        if not INTERACTABLE_KINDS.has(kind) and not manual_pickup:
            continue
        if AUTO_PICKUP_KINDS.has(kind) and not manual_pickup:
            continue
        # The closed combat gate is scenery until this encounter has ended.
        # Actual dispatch and the world-space prompt share this decision.
        if kind == "boss_gate" and sealed_fight(level):
            continue
        # The adjacent speaker must not interrupt the active Bell Tongue trial.
        if bell_tongue_trial and kind == "npc" and area.name == &"npc_crown_tongue":
            continue
        var distance: float = player_pos.distance_squared_to(area.global_position)
        if not is_finite(distance) or distance > radius * radius:
            continue
        if kind=="history" and not area.accessible_from(level.player):
            continue
        if kind=="world_portal" and behind_locked_gate(level, area):
            continue
        if area == pressed_target:
            prompt_eligible = true
        if EXIT_KINDS.has(kind) and level._chapter_exit_can_open(area) and better_interaction_target(level, area, distance, preferred_best, preferred_distance):
            preferred_best = area
            preferred_distance = distance
        if better_interaction_target(level, area, distance, best, best_distance):
            best = area
            best_distance = distance
    var chosen := preferred_best if preferred_best != null else best
    _cache_frame = frame
    _cache_level_id = level_id
    _cache_radius = radius
    _cache_player_pos = player_pos
    _cache_child_count = children.size()
    _cache_state = state
    _cache_has_result = chosen != null
    _cache_result = weakref(chosen) if chosen != null else null
    _cache_result_pos = chosen.global_position if chosen != null else Vector2.ZERO
    # Keep the geometric cache independent of the one input edge. The sign
    # must still pass every filter above, including reach, gates and visibility.
    if prompt_eligible and chosen != pressed_target and preferred_best == null and preferred_lift(level, pressed_target) == null:
        return pressed_target
    return chosen


static func behind_locked_gate(level: Node, portal: Area2D) -> bool:
    if level.locked_gate_bodies.is_empty() or not level.player.is_inside_tree():
        return false
    var data: Dictionary = portal.get_meta("world_portal_data", {})
    if String(data.get("target_config_id", "")) == String(level.config.get("id", "")):
        var spawn: Variant = data.get("target_spawn", [])
        if spawn is Array and spawn.size() == 2:
            var destination := String(level._room_for_position(Vector2(float(spawn[0]), float(spawn[1]))).get("id", ""))
            if level._room_sealed_by_gates(destination):
                return true
    var room_id := String(data.get("room_id", ""))
    if room_id.is_empty() or not room_has_standing_gate(level, room_id):
        return false
    var query = PhysicsRayQueryParameters2D.create(level.player.global_position - Vector2(0, 42), portal.global_position, 1, [level.player.get_rid()])
    return not level.player.get_world_2d().direct_space_state.intersect_ray(query).is_empty()


static func room_has_standing_gate(level: Node, room_id: String) -> bool:
    for gate in level.config.get("locked_gates", []):
        if level.locked_gate_bodies.has(String(gate.get("id", ""))) and (String(gate.get("from", "")) == room_id or String(gate.get("to", "")) == room_id):
            return true
    return false


static func room_sealed_by_gates(level: Node, room_id: String) -> bool:
    if room_id.is_empty():
        return false
    for connection in level.config.get("connections", []):
        if String(connection.get("from", "")) != room_id and String(connection.get("to", "")) != room_id:
            continue
        if String(connection.get("type", "")) != "ability_gate":
            return false
    for gate in level.config.get("locked_gates", []):
        var from := String(gate.get("from", ""))
        var to := String(gate.get("to", ""))
        if from != to and (from == room_id or to == room_id) and level.locked_gate_bodies.has(String(gate.get("id", ""))):
            return true
    return false


static func better_interaction_target(level: Node, area: Area2D, distance: float, current: Area2D, current_distance: float) -> bool:
    # Authored IDs are sibling node names; identical distances must not depend
    # on body-enter callbacks, cached actor adoption or child insertion order.
    return current == null or distance < current_distance or (distance == current_distance and String(area.name) < String(current.name))
