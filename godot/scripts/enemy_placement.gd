extends RefCounted
## Where an enemy stands: a safe spot on its platform, a fallback when the authored one is blocked, and how far it may patrol.
## Moved out of main_level.gd unchanged in behaviour; the level keeps one-line
## methods of the same names, so callers and validations are unaffected.
const ORIGINAL_ART := preload("res://scripts/hand_drawn_assets.gd")

## T03: every placement query used to re-read each platform dictionary and
## re-parse its rect through the level (ch01/ch02 have 145/174 platforms and a
## spawn runs up to a dozen such scans). Parse them once per platform list:
## [id, rect, may hold an enemy, replaced by terrain]. A different or grown
## list (validations append blockers) rebuilds the cache.
const PLATFORM_ID := 0
const PLATFORM_RECT := 1
const PLATFORM_ALLOWED := 2
const PLATFORM_TERRAIN := 3

## Runtime Sanctuary Patrol Fence: field enemies stop before entering a same-tier
## Bell Shrine (260px) or resident NPC (220px) zone, with safe non-inverting
## degradation when a small test fixture spawns inside <220px.
const SHRINE_SANCTUARY_RADIUS := 260.0
const NPC_SANCTUARY_RADIUS := 220.0
const SANCTUARY_SAME_TIER_DY := 110.0
const FLIGHT_BOUNDS_PAD := 100.0
const MIN_CLOSE_FIXTURE_X := 96.0


static func platform_entries(level: Node) -> Array:
    var platforms: Variant = level.config.get("platforms", [])
    if not platforms is Array:
        return []
    var cached: Dictionary = level.get_meta(&"spawn_platform_cache", {})
    if not cached.is_empty() and is_same(cached.source, platforms) and int(cached.size) == platforms.size():
        return cached.entries
    var entries: Array = []
    for platform in platforms:
        if not (platform is Dictionary):
            continue
        var platform_data: Dictionary = platform
        var platform_id := String(platform_data.get("id", ""))
        var rect: Rect2 = level._rect2(platform_data.get("rect", []))
        entries.append([platform_id, rect, level._enemy_spawn_platform_allowed(platform_id, rect), not String(platform_data.get("terrain_id", "")).is_empty()])
    level.set_meta(&"spawn_platform_cache", {"source": platforms, "size": platforms.size(), "entries": entries})
    return entries


static func _sanctuary_fence_active(level: Node, data: Dictionary) -> bool:
    if level == null or not is_instance_valid(level) or not level.is_inside_tree():
        return false
    var kind := String(data.get("kind", ""))
    if kind in ["tool_training", "seal_training"]:
        return false
    if bool(data.get("is_boss", false)) or data.has("optional_challenge_id") or String(data.get("encounter_role", "")) == "challenge":
        return false
    var boss_cfg: Variant = level.config.get("boss")
    if boss_cfg is Dictionary:
        if is_same(data, boss_cfg):
            return false
        var bid := String(boss_cfg.get("id", ""))
        if not bid.is_empty() and String(data.get("id", "")) == bid:
            return false
    return true


static func _enemy_is_flight(level: Node, data: Dictionary) -> bool:
    var kind := String(data.get("kind", ""))
    var locomotion := String(data.get("locomotion", ""))
    var profiles: Variant = level.config.get("ai_profiles", {})
    if profiles is Dictionary and profiles.get(kind) is Dictionary:
        locomotion = String(profiles[kind].get("locomotion", locomotion))
    if not kind.is_empty():
        var original_profile: Dictionary = ORIGINAL_ART.manifest("res://data/original_creature_combat.json").get(kind, {})
        if original_profile.has("locomotion"):
            locomotion = String(original_profile.get("locomotion", locomotion))
    var encounter_profile: Variant = data.get("encounter_profile", {})
    if encounter_profile is Dictionary and encounter_profile.has("locomotion"):
        locomotion = String(encounter_profile.get("locomotion", locomotion))
    return locomotion == "flight"


static func _resolve_npc_region_position(level: Node, npc_data: Dictionary, out_active: Array) -> Vector2:
    var fallback: Vector2 = level._vec2(npc_data.get("position", [0, 0]))
    out_active[0] = true
    if level.get("world_mode") != true:
        return fallback
    var narrative: Variant = level.get("world_narrative")
    if narrative == null or not (narrative.get("entries") is Dictionary):
        return fallback
    var npc_id := String(npc_data.get("id", ""))
    var entry: Variant = narrative.entries.get(npc_id)
    if not (entry is Dictionary):
        return fallback
    var states: Variant = entry.get("world_states")
    if not (states is Array) or states.is_empty():
        return fallback
    var state: Dictionary = narrative.npc_world_state(npc_id, level.story_flags)
    if state.is_empty():
        return fallback
    var state_region := String(state.get("region", ""))
    if not state_region.is_empty() and "demo_" + state_region != String(level.config.get("id", "")):
        out_active[0] = false
        return fallback
    if state.has("position"):
        return level._vec2(state.position)
    return fallback


static func collect_sanctuary_anchors(level: Node) -> Array:
    var anchors: Array = []
    if level == null or not is_instance_valid(level):
        return anchors
    var saves: Variant = level.config.get("save_points", [])
    if saves is Array:
        for point in saves:
            if point is Dictionary and point.get("position") is Array and point.position.size() >= 2:
                anchors.append([level._vec2(point.position), SHRINE_SANCTUARY_RADIUS])
    var seen_npcs := {}
    var npcs: Variant = level.config.get("npcs", [])
    if npcs is Array:
        for npc in npcs:
            if not (npc is Dictionary) or not (npc.get("position") is Array) or npc.position.size() < 2:
                continue
            var active_flag := [true]
            var npc_pos := _resolve_npc_region_position(level, npc, active_flag)
            var npc_id := String(npc.get("id", ""))
            if not npc_id.is_empty():
                seen_npcs[npc_id] = true
            if active_flag[0]:
                anchors.append([npc_pos, NPC_SANCTUARY_RADIUS])
    if level.get("world_mode") == true:
        var narrative: Variant = level.get("world_narrative")
        var region_id := String(level.config.get("id", ""))
        if narrative != null and narrative.get("entries") is Dictionary and not region_id.is_empty():
            for npc_id_key in narrative.entries:
                var npc_id := String(npc_id_key)
                if seen_npcs.has(npc_id):
                    continue
                var entry: Variant = narrative.entries[npc_id_key]
                if not (entry is Dictionary) or not (entry.get("world_states") is Array) or entry.world_states.is_empty():
                    continue
                var state: Dictionary = narrative.npc_world_state(npc_id, level.story_flags)
                if "demo_" + String(state.get("region", "")) == region_id and state.get("position") is Array and state.position.size() >= 2:
                    anchors.append([level._vec2(state.position), NPC_SANCTUARY_RADIUS])
    return anchors


static func _inside_sanctuary_fence(anchors: Array, candidate: Vector2) -> bool:
    for anchor in anchors:
        var anchor_pos: Vector2 = anchor[0]
        var radius: float = float(anchor[1])
        if absf(candidate.y - anchor_pos.y) < SANCTUARY_SAME_TIER_DY and absf(candidate.x - anchor_pos.x) < radius:
            return true
    return false


static func clip_patrol_bounds_to_sanctuary(level: Node, left: float, right: float, center_x: float, spawn_y: float, is_flight: bool = false) -> Vector2:
    for anchor in collect_sanctuary_anchors(level):
        var anchor_pos: Vector2 = anchor[0]
        var radius: float = float(anchor[1])
        if absf(anchor_pos.y - spawn_y) >= SANCTUARY_SAME_TIER_DY:
            continue
        var dx := center_x - anchor_pos.x
        var dist_x := absf(dx)
        if dist_x >= radius:
            var pad := minf(radius + FLIGHT_BOUNDS_PAD, dist_x) if is_flight else radius
            if dx >= 0.0:
                left = maxf(left, anchor_pos.x + pad)
            else:
                right = minf(right, anchor_pos.x - pad)
        elif not is_flight and dist_x >= MIN_CLOSE_FIXTURE_X:
            var soft_pad := dist_x - 16.0
            if dx >= 0.0:
                left = maxf(left, anchor_pos.x + soft_pad)
            else:
                right = minf(right, anchor_pos.x - soft_pad)
    return Vector2(left, right)


static func resolve_enemy_spawn_position(level: Node, data: Dictionary) -> Vector2:
    var requested: Vector2 = level._vec2(data.get("position", [0, 0]))
    var clearance := float(data.get("clearance", 40.0))
    var requested_top: float = requested.y + clearance
    var explicit_platform := String(data.get("platform_id", ""))
    var best_platform_id := ""
    var best_rect := Rect2()
    var best_score := INF

    for entry in platform_entries(level):
        var platform_id: String = entry[PLATFORM_ID]
        var rect: Rect2 = entry[PLATFORM_RECT]
        if not entry[PLATFORM_ALLOWED]:
            continue
        if not explicit_platform.is_empty() and platform_id != explicit_platform:
            continue

        var margin := minf(38.0, rect.size.x * 0.22)
        var clamped_x := clampf(requested.x, rect.position.x + margin, rect.position.x + rect.size.x - margin)
        if explicit_platform.is_empty() and absf(clamped_x - requested.x) > 2.0:
            continue

        var score := absf(rect.position.y - requested_top) + absf(clamped_x - requested.x) * 0.25
        if score < best_score:
            best_score = score
            best_rect = rect
            best_platform_id = platform_id

    if best_score < INF:
        return level._safe_enemy_spawn_on_platform(data, requested, best_platform_id, best_rect, clearance)
    return level._fallback_enemy_spawn_position(data, requested, clearance)


static func safe_enemy_spawn_on_platform(level: Node, data: Dictionary, requested: Vector2, platform_id: String, rect: Rect2, clearance: float) -> Vector2:
    var half_width := float(data.get("spawn_half_width", 36.0))
    var visual_height := float(data.get("spawn_visual_height", level._enemy_spawn_visual_height(data)))
    var margin := maxf(half_width + 12.0, minf(54.0, rect.size.x * 0.24))
    var min_x := rect.position.x + margin
    var max_x := rect.position.x + rect.size.x - margin
    if min_x > max_x:
        var center_x := rect.position.x + rect.size.x * 0.5
        var center_position := Vector2(center_x, rect.position.y - clearance)
        if level._enemy_spawn_rect_clear(center_position, half_width, visual_height, platform_id):
            return center_position
        return level._fallback_enemy_spawn_position(data, requested, clearance, platform_id)

    var requested_x := clampf(requested.x, min_x, max_x)
    var candidate_xs: Array = [
        requested_x,
        requested_x - 70.0,
        requested_x + 70.0,
        requested_x - 140.0,
        requested_x + 140.0,
        min_x,
        max_x,
        rect.position.x + rect.size.x * 0.5
    ]
    var anchors: Array = collect_sanctuary_anchors(level) if _sanctuary_fence_active(level, data) else []
    var best_position := Vector2(requested_x, rect.position.y - clearance)
    var best_score := INF
    for candidate_value in candidate_xs:
        var x := clampf(float(candidate_value), min_x, max_x)
        var position_value := Vector2(x, rect.position.y - clearance)
        var score := absf(x - requested.x)
        if not anchors.is_empty() and score >= 1.0 and _inside_sanctuary_fence(anchors, position_value):
            score += 600.0
        # Clearance is pure geometry. A tied/worse candidate cannot replace
        # the first winner, so do not spend collision queries on that candidate.
        if score >= best_score:
            continue
        if not level._enemy_spawn_rect_clear(position_value, half_width, visual_height, platform_id):
            continue
        if score < best_score:
            best_score = score
            best_position = position_value
    if best_score < INF:
        return best_position
    return level._fallback_enemy_spawn_position(data, requested, clearance, platform_id)


static func fallback_enemy_spawn_position(level: Node, data: Dictionary, requested: Vector2, clearance: float, preferred_platform_id: String = "") -> Vector2:
    var half_width := float(data.get("spawn_half_width", 36.0))
    var visual_height := float(data.get("spawn_visual_height", level._enemy_spawn_visual_height(data)))
    var requested_top := requested.y + clearance
    var anchors: Array = collect_sanctuary_anchors(level) if _sanctuary_fence_active(level, data) else []
    var requested_inside := not anchors.is_empty() and _inside_sanctuary_fence(anchors, requested)
    var best_position := requested
    var best_score := INF
    for entry in platform_entries(level):
        var platform_id: String = entry[PLATFORM_ID]
        var rect: Rect2 = entry[PLATFORM_RECT]
        if not entry[PLATFORM_ALLOWED]:
            continue
        var margin := maxf(half_width + 12.0, minf(54.0, rect.size.x * 0.24))
        var min_x: float = rect.position.x + margin
        var max_x: float = rect.position.x + rect.size.x - margin
        if min_x > max_x:
            continue
        var candidate_xs: Array = [
            clampf(requested.x, min_x, max_x),
            rect.position.x + rect.size.x * 0.5,
            min_x,
            max_x
        ]
        var step := maxf(44.0, half_width * 1.5)
        var scan_x: float = min_x
        while scan_x <= max_x + 0.5:
            candidate_xs.append(scan_x)
            scan_x += step
        for candidate_value in candidate_xs:
            var x := clampf(float(candidate_value), min_x, max_x)
            var position_value := Vector2(x, rect.position.y - clearance)
            var platform_bias := 0.0 if platform_id == preferred_platform_id else 220.0
            var score := absf(rect.position.y - requested_top) * 1.8 + absf(x - requested.x) * 0.35 + platform_bias
            if not anchors.is_empty() and not requested_inside and _inside_sanctuary_fence(anchors, position_value):
                score += 600.0
            if score >= best_score:
                continue
            if not level._enemy_spawn_rect_clear(position_value, half_width, visual_height, platform_id):
                continue
            if score < best_score:
                best_score = score
                best_position = position_value
    if best_score >= INF:
        push_warning("No clear enemy spawn found for " + String(data.get("id", "enemy")) + "; check platform geometry.")
    return best_position


static func enemy_spawn_visual_height(level: Node, data: Dictionary) -> float:
    var original_path := String(data.get("sprite",""))
    if original_path.contains("original_creatures"):
        return maxf(20,float(ORIGINAL_ART.manifest(original_path).get("display_height",90))-40)
    var region: Array = data.get("sprite_region", [])
    var region_height := 72.0
    if region.size() >= 4:
        region_height = float(region[3])
    var scale_value := float(data.get("visual_scale", 1.0))
    var offset: Vector2 = level._vec2(data.get("visual_offset", [0, 0]))
    var sprite_center_above_origin: float = 18.0 - offset.y
    return clampf(sprite_center_above_origin + region_height * scale_value * 0.5 + 12.0, 48.0, 116.0)


static func enemy_spawn_rect_clear(level: Node, position_value: Vector2, half_width: float = 36.0, visual_height: float = 104.0, floor_platform_id: String = "") -> bool:
    var actor_rect := Rect2(position_value + Vector2(-half_width, -visual_height), Vector2(half_width * 2.0, visual_height + 8.0))
    if level.chapter_terrain != null and level.chapter_terrain.intersects_rect(actor_rect):
        return false
    if level.cave_world != null and level.cave_world.intersects_rect(actor_rect):
        return false
    for entry in platform_entries(level):
        if entry[PLATFORM_TERRAIN]:
            continue # The anchor rectangle was replaced by a continuous terrain polygon.
        if entry[PLATFORM_ID] == floor_platform_id:
            continue
        var rect: Rect2 = entry[PLATFORM_RECT]
        if rect.size.x <= 0.0 or rect.size.y <= 0.0:
            continue
        if rect.position.y >= position_value.y + 10.0:
            continue
        if actor_rect.intersects(rect):
            return false
    return true


static func enemy_spawn_platform_allowed(level: Node, platform_id: String, rect: Rect2) -> bool:
    if rect.size.x <= 0.0 or rect.size.y <= 0.0:
        return false
    var lowered := platform_id.to_lower()
    if lowered.contains("wall") or lowered.contains("gate") or lowered.contains("locked"):
        return false
    if rect.size.x < 86.0 or rect.size.y > 90.0:
        return false
    return true


static func enemy_platform_movement_bounds(level: Node, platform_id: String, spawn_position: Vector2, data: Dictionary) -> Array:
    if platform_id.is_empty():
        return []
    var floor_rect := Rect2()
    for entry in platform_entries(level):
        if entry[PLATFORM_ID] == platform_id:
            floor_rect = entry[PLATFORM_RECT]
            break
    if floor_rect.size.x <= 0.0:
        return []

    var half_width := float(data.get("spawn_half_width", 36.0))
    var visual_height := float(data.get("spawn_visual_height", level._enemy_spawn_visual_height(data)))
    var margin := maxf(half_width + 12.0, minf(54.0, floor_rect.size.x * 0.24))
    var min_x := floor_rect.position.x + margin
    var max_x := floor_rect.position.x + floor_rect.size.x - margin
    if min_x >= max_x:
        return []

    var center_x := clampf(spawn_position.x, min_x, max_x)
    var step := maxf(8.0, minf(18.0, half_width * 0.45))
    var left := center_x
    var right := center_x
    # T03: the walk tests up to ~100 positions; each full clearance query
    # scanned every platform and rock rect (10–60 ms per enemy in one build
    # frame). Collect once what can touch this floor's swept band, then test
    # the same positions against only those (same results, same order).
    var obstacles: Dictionary = level._enemy_walk_obstacles(Rect2(min_x - step - half_width, spawn_position.y - visual_height, max_x - min_x + 2.0 * (step + half_width), visual_height + 8.0).grow(1.0), spawn_position.y, platform_id)
    while left - step >= min_x and level._enemy_walk_clear(Vector2(left - step, spawn_position.y), half_width, visual_height, obstacles):
        left -= step
    while right + step <= max_x and level._enemy_walk_clear(Vector2(right + step, spawn_position.y), half_width, visual_height, obstacles):
        right += step
    if _sanctuary_fence_active(level, data):
        var fenced := clip_patrol_bounds_to_sanctuary(level, left, right, center_x, spawn_position.y, _enemy_is_flight(level, data))
        left = fenced.x
        right = fenced.y
    if right - left < half_width:
        return [left-0.05, right+0.05]
    return [left, right]
