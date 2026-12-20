extends RefCounted
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const LEVEL_AUDIO := preload("res://scripts/level_audio.gd")
const RITUAL_SETPIECES := preload("res://scripts/ritual_setpieces.gd")
const BOSS_CLIMAX_THEATER := preload("res://scripts/boss_climax_theater.gd")
const BOSS_GATE_ROAR_ANNOUNCED_META := &"_boss_gate_roar_announced"
const BOSS_ROAR_CHAPTER := {
    "rust_crown_guardian": "ch01",
    "sunken_hammer_smith": "ch02",
    "saltwhite_contract_judge": "ch03",
    "broken_string_gardener": "ch04",
    "silent_pilgrim_commander": "ch05",
    "silent_crown_core": "ch06",
}
## Spawning the boss and boss trials, locking the arena and its camera, and where the boss gate stands.
## Moved out of main_level.gd unchanged in behaviour; it keeps one-line
## methods of the same names, so callers and validations are unaffected.

static func spawn_boss(level: Node) -> void:
    if level.boss_spawned or level.demo_complete:
        return
    var boss_data: Dictionary = level.config.get("boss", {})
    level.boss_actor = Area2D.new()
    var clearance := float(boss_data.get("clearance", 40.0))
    level.boss_actor.position = level._resolve_enemy_spawn_position(boss_data)
    level.boss_actor.set_script(level.ENEMY_ACTOR_SCRIPT)
    var kind := String(boss_data.get("kind", "rust_crown_guardian"))
    var profiles: Dictionary = level.config.get("ai_profiles", {})
    var profile: Dictionary = profiles.get(kind, {})
    if profile.is_empty():
        push_warning("Missing boss AI profile: " + kind)
    level.boss_actor.configure(boss_data, level.SPRITES.get(kind, level.SPRITES["rust_crown_guardian"]), true, profile)
    level.boss_actor.set("death_sfx_key", level._enemy_death_sfx_key())
    var floor_platform_id: String = level._platform_under_position(level.boss_actor.position, clearance)
    if level.world_platforms != null:
        level._hold_actor_support(floor_platform_id)
    var bounds: Array = level._enemy_platform_movement_bounds(floor_platform_id, level.boss_actor.position, boss_data)
    if bounds.size() >= 2 and level.boss_actor.has_method("set_platform_movement_bounds"):
        level.boss_actor.set_platform_movement_bounds(float(bounds[0]), float(bounds[1]))
    level.boss_actor.died.connect(level._on_enemy_died)
    level.boss_actor.set_meta("platform_id", floor_platform_id)
    level.boss_actor.set_meta("spawn_half_width", float(boss_data.get("spawn_half_width", 84.0)))
    level.boss_actor.set_meta("spawn_visual_height", float(boss_data.get("spawn_visual_height", level._enemy_spawn_visual_height(boss_data))))
    LEVEL_HOST.region_parent(level).add_child(level.boss_actor)
    if bool(level.get_meta(BOSS_GATE_ROAR_ANNOUNCED_META, false)):
        level.set_meta(BOSS_GATE_ROAR_ANNOUNCED_META, false)
        if is_instance_valid(level.boss_arena_lock_body) and level.boss_actor.get("engage_announced") != null:
            level.boss_actor.set("engage_announced", true)
    level.boss_spawned = true
    BOSS_CLIMAX_THEATER.attach_to_boss(LEVEL_HOST.region_parent(level), level.boss_actor, level)
    # Boss 曲按章 boss kind 选曲（终 Boss silent_crown_core 三乐章由血量轮询驱动）。
    # 直接走 AudioDirector 双轨切换，不再对 BGM 父总线调用 duck_bgm 避免刚起的 Boss 曲被自闷 1.5s。
    if level.audio_director != null:
        level.audio_director.start_boss_music(kind)
    else:
        level._switch_bgm("bgm_boss")
    level._toast("钟门深处 · " + level._boss_display_name(boss_data))
    level._refresh_hud()


static func start_boss_trial(level: Node) -> void:
    if level.world_gameplay_residency != null:
        level.world_gameplay_residency.clear_enemy_actors()
    for enemy_node in level.get_tree().get_nodes_in_group("enemy"):
        var enemy_area := enemy_node as Area2D
        if enemy_area == null or not is_instance_valid(enemy_area):
            continue
        if bool(enemy_area.get("is_boss")):
            continue
        if enemy_area.has_method("_cancel_attack_effects"):
            enemy_area._cancel_attack_effects()
        enemy_area.queue_free()
    level.enemy_defeated = level.enemy_total
    level._open_all_shortcuts(false)
    var boss_data: Dictionary = level.config.get("boss", {})
    var boss_position: Vector2 = level._vec2(boss_data.get("position", level.config.get("boss_checkpoint", level.active_spawn)))
    var trial_spawn: Vector2 = level._vec2(level.config.get("boss_checkpoint", boss_position + Vector2(-520.0, 0.0)))
    if trial_spawn == Vector2.ZERO:
        trial_spawn = boss_position + Vector2(-520.0, 0.0)
    level.active_spawn = trial_spawn
    level.active_save_point_id = "boss_trial"
    if level.player != null and is_instance_valid(level.player):
        level.player.global_position = trial_spawn
        if level.player.has_method("set_spawn"):
            level.player.set_spawn(trial_spawn)
        if level.player.has_method("restore_at_save_point"):
            level.player.restore_at_save_point()
        if level.player.has_method("reset_camera_after_arrival"):
            level.player.reset_camera_after_arrival()
    level._spawn_boss()
    if level.boss_spawned and not level.demo_complete:
        if level.boss_trial_mode or not level.config.get("interactives", []).is_empty():
            level._set_boss_arena_locked(true)
    level._update_room_visit()
    var boss_name: String = level._boss_display_name(level.config.get("boss", {})) if level.config.get("boss") is Dictionary else "苔钟守母"
    level._toast("试炼开始 · %s已苏醒。" % boss_name)
    level._refresh_hud()


static func set_boss_arena_locked(level: Node, locked: bool) -> void:
    # Recess only the painted entrance while it is sealed. Keep the lock wall,
    # hazards and the exit effect at full contrast, including on a retry.
    for item in level.config.get("interactives", []):
        if not item is Dictionary or item.get("kind") != "boss_gate": continue
        var path := NodePath(String(item.get("id", "boss_gate")) + "/BossGateVisual")
        var gate := LEVEL_HOST.find(level, path) as CanvasItem
        if is_instance_valid(gate):
            gate.self_modulate = Color(0.55, 0.60, 0.63, 0.68) if locked else Color.WHITE
    if locked:
        level._lock_boss_camera()
        if level.boss_arena_lock_body != null and is_instance_valid(level.boss_arena_lock_body):
            return
        var lock_rect: Rect2 = boss_arena_lock_rect(level)
        var locked_rects: Array[Rect2] = [lock_rect]
        var material: String = level._theme_boss_material()
        level.boss_arena_lock_body = level._platform("boss_arena_lock_wall", lock_rect, level._color("2a1715"), material)
        level.boss_arena_lock_body.set_meta("temporary_boss_lock", true)
        level.boss_arena_lock_body.set_meta("boss_gate_rect", lock_rect)
        # The boss floor can border a lower exit route. Fence only authored
        # exits during combat so knockback can't put the player off-camera.
        var boss_data: Dictionary = level.config.get("boss", {})
        if boss_data.has("exit_lock_rect"):
            var exit_rect: Rect2 = level._rect2(boss_data.get("exit_lock_rect", []))
            if exit_rect.has_area():
                level.boss_arena_exit_lock_body = level._platform("boss_arena_exit_lock_wall", exit_rect, level._color("2a1715"), material)
                level.boss_arena_exit_lock_body.set_meta("temporary_boss_lock", true)
                level.boss_arena_exit_lock_body.set_meta("boss_gate_rect", exit_rect)
                locked_rects.append(exit_rect)
        if level.player != null and is_instance_valid(level.player):
            var safe_x = lock_rect.position.x + lock_rect.size.x + 54.0
            if level.player.global_position.x < safe_x:
                level.player.global_position = Vector2(safe_x, level.player.global_position.y)
                level.player.set("velocity", Vector2.ZERO)
        # Boss 战封门落闸：复用机械闸门与金属锁舌音（SFXWorld 总线），并同步触发本章首领开战咆哮。
        level._play_sfx("lever", -6.0)
        level._play_sfx("lever_latch", -7.0)
        _play_boss_gate_roar(level)
        level._toast("钟门已合，战斗开始。")
        RITUAL_SETPIECES.play_boss_calligraphy_intro(level)
        BOSS_CLIMAX_THEATER.notify_arena_gate_transition(level, true, locked_rects)
        return

    RITUAL_SETPIECES.dismiss_boss_calligraphy_intro(level)
    level.set_meta(BOSS_GATE_ROAR_ANNOUNCED_META, false)
    var unsealed_rects: Array[Rect2] = []
    if level.boss_arena_lock_body != null and is_instance_valid(level.boss_arena_lock_body):
        var saved_lock_rect: Variant = level.boss_arena_lock_body.get_meta("boss_gate_rect", Rect2())
        unsealed_rects.append(saved_lock_rect as Rect2 if (saved_lock_rect is Rect2 and (saved_lock_rect as Rect2).has_area()) else boss_arena_lock_rect(level))
        level._spawn_route_open_effect(level.boss_arena_lock_body.global_position)
        level.boss_arena_lock_body.queue_free()
    level.boss_arena_lock_body = null
    if is_instance_valid(level.boss_arena_exit_lock_body):
        var saved_exit_rect: Variant = level.boss_arena_exit_lock_body.get_meta("boss_gate_rect", Rect2())
        if saved_exit_rect is Rect2 and (saved_exit_rect as Rect2).has_area():
            unsealed_rects.append(saved_exit_rect as Rect2)
        level._spawn_route_open_effect(level.boss_arena_exit_lock_body.global_position)
        level.boss_arena_exit_lock_body.queue_free()
    level.boss_arena_exit_lock_body = null
    if not unsealed_rects.is_empty():
        BOSS_CLIMAX_THEATER.notify_arena_gate_transition(level, false, unsealed_rects)
    if is_instance_valid(level.player):
        level.player.remove_camera_lock("boss_arena")


static func boss_roar_sfx_key(boss_kind: String) -> String:
    return "boss_%s_roar" % String(BOSS_ROAR_CHAPTER.get(boss_kind, "ch01"))


static func _play_boss_gate_roar(level: Node) -> String:
    var boss: Node = level.boss_actor if is_instance_valid(level.boss_actor) else null
    if boss != null and bool(boss.get("engage_announced")):
        return ""
    var boss_kind := ""
    if boss != null:
        var actor_kind: Variant = boss.get("kind")
        if actor_kind != null:
            boss_kind = String(actor_kind)
    if boss_kind.is_empty():
        var boss_data: Dictionary = level.config.get("boss", {}) if level.config is Dictionary else {}
        boss_kind = String(boss_data.get("kind", "rust_crown_guardian"))
    var roar_key := boss_roar_sfx_key(boss_kind)
    var roar_path := "res://assets/audio/sfx/generated/%s.ogg" % roar_key
    LEVEL_AUDIO.play_sfx(level, roar_key, -4.0, roar_path, 1.0, 0)
    if boss != null:
        if boss.get("engage_announced") != null:
            boss.set("engage_announced", true)
        level.set_meta(BOSS_GATE_ROAR_ANNOUNCED_META, false)
    else:
        # boss_trial_mode 死亡重置先锁门后延迟重生首领，记一次标记防首帧重复吼叫。
        level.set_meta(BOSS_GATE_ROAR_ANNOUNCED_META, true)
    return roar_key


static func lock_boss_camera(level: Node) -> void:
    if not is_instance_valid(level.player):
        return
    var boss_data: Dictionary = level.config.get("boss", {})
    var point: Vector2 = level._vec2(boss_data.get("position", level.active_spawn))
    var left := float(boss_data.get("arena_min_x", point.x - 360.0))
    var right := float(boss_data.get("arena_max_x", point.x + 360.0))
    var floor_y = point.y + 40.0
    # Floor/jump/telegraph framing comes from the real arena, not map rectangles.
    level.player.push_camera_lock("boss_arena", Rect2(left - 100.0, floor_y - 520.0, right - left + 200.0, 620.0), 100, true, true)


static func boss_arena_lock_rect(level: Node) -> Rect2:
    var boss_data: Dictionary = level.config.get("boss", {})
    if boss_data.has("lock_rect"):
        return level._rect2(boss_data.get("lock_rect", []))
    var gate_position: Vector2 = level._boss_gate_position()
    var floor_top: float = floor_top_near_x(level, gate_position.x)
    var height := float(boss_data.get("lock_height", 315.0))
    var width := float(boss_data.get("lock_width", 46.0))
    var lock_x := float(boss_data.get("lock_x", gate_position.x - 172.0))
    return Rect2(lock_x, floor_top - height, width, height + 44.0)


static func boss_gate_position(level: Node) -> Vector2:
    for interactive in level.config.get("interactives", []):
        if not (interactive is Dictionary):
            continue
        var data: Dictionary = interactive
        if String(data.get("kind", "")) == "boss_gate":
            return level._vec2(data.get("position", level.config.get("boss_checkpoint", level.active_spawn)))
    return level._vec2(level.config.get("boss_checkpoint", level.active_spawn))


static func floor_top_near_x(level: Node, world_x: float) -> float:
    var best_y := 540.0
    var best_score := INF
    for platform in level.config.get("platforms", []):
        if not (platform is Dictionary):
            continue
        var data: Dictionary = platform
        var rect: Rect2 = level._rect2(data.get("rect", []))
        if rect.size.x <= 0.0 or rect.size.y <= 0.0:
            continue
        if world_x < rect.position.x - 8.0 or world_x > rect.position.x + rect.size.x + 8.0:
            continue
        if rect.size.y > 90.0:
            continue
        var score = rect.position.y
        if score < best_score:
            best_score = score
            best_y = rect.position.y
    return best_y
