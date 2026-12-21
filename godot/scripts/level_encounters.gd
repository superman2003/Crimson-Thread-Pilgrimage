extends RefCounted
const LEVEL_HOST := preload("res://scripts/level_host.gd")
## Enemy deaths and elite rewards, resetting encounters after the player dies, and opening the route after a boss.
## Moved out of main_level.gd unchanged in behaviour; it keeps one-line
## methods of the same names, so callers and validations are unaffected.
const VISUAL_POLICY := preload("res://scripts/combat_visual_policy.gd")
const PHYSICAL_DROPS := preload("res://scripts/physical_drop_pickup.gd")
const BOSS_DEFEAT_BREATH_SECONDS := 1.8
const SHELL_SHARDS_ITEM := "shell_shards"
const SHELL_SHARDS_CAP := 400
const NORMAL_SHARD_DROP := 4
const ELITE_SHARD_DROP := 10


static func grant_shell_shards(level: Node, amount: int) -> int:
    if not is_instance_valid(level) or amount <= 0:
        return 0
    var current := maxi(0, int(level.inventory_counts.get(SHELL_SHARDS_ITEM, 0)))
    var added := clampi(amount, 0, maxi(0, SHELL_SHARDS_CAP - current))
    if added > 0:
        level._add_inventory_item(SHELL_SHARDS_ITEM, added, false)
    return added


static func _find_dying_enemy_origin(level: Node, spawn_id: String, is_boss: bool) -> Variant:
    if is_boss and is_instance_valid(level.boss_actor):
        return level.boss_actor.global_position
    for child in LEVEL_HOST.children(level):
        if child is Node2D and is_instance_valid(child):
            var sid: Variant = child.get("spawn_id")
            if sid is String and sid == spawn_id and (child.get("dying") == true or (child.get("hp") is int and int(child.get("hp")) <= 0)):
                return (child as Node2D).global_position
    return null


static func stop_boss_music_on_defeat(level: Node) -> void:
    var director: Node = level.audio_director
    if not is_instance_valid(director):
        return
    var breath_delay := 0.0 if level.boss_trial_mode or not level.is_inside_tree() else BOSS_DEFEAT_BREATH_SECONDS
    director.stop_boss_music(breath_delay)


static func _ensure_post_respawn_explore_music(director: Node) -> void:
    if not is_instance_valid(director) or not bool(director.autoplay_enabled):
        return
    if bool(director.boss_active) or bool(director.combat_active) or bool(director.lullaby_active):
        return
    if bool(director.in_transit_room):
        if not is_instance_valid(director.transit_player) or not director.transit_player.playing:
            director._update_transit_loop(true)
    elif is_instance_valid(director.explore_player) and bool(director.explore_player.stream_paused):
        director._fade_explore_resume(director.BOSS_EXIT_EXPLORE_FADE_S)

static func on_enemy_died(level: Node, spawn_id: String, is_boss: bool, kind: String) -> void:
    # Defeat is a production encounter, unlike offscreen residency/prewarming.
    # The existing final save persists this flag with rewards, no extra write.
    if level.world_mode:
        var journal_flag := preload("res://scripts/enemy_journal.gd").flag_for(kind)
        if not journal_flag.is_empty():level.story_flags[journal_flag]=true
    if is_boss:
        if level.demo_complete:
            return
        var boss_data: Dictionary = level.config.get("boss", {})
        var boss_name: String = level._boss_display_name(boss_data)
        var reward_item := String(boss_data.get("reward_item", "crown_splinter"))
        level.demo_complete = true
        level._set_story_flag("boss_down_%s" % level._chapter_story_id())
        level._set_boss_arena_locked(false)
        # Boss 战收尾：非 boss_trial 模式下先停 Boss 曲，留 1.8s 屏息余韵再平滑恢复探索曲。
        stop_boss_music_on_defeat(level)
        level.win_label.text = String(level.config.get("completion_message", boss_name + "已被击败"))
        level.win_label.visible = true
        level._add_currency(30)
        level._add_inventory_item(reward_item, 1, false)
        var boss_origin: Variant = _find_dying_enemy_origin(level, spawn_id, true)
        if boss_origin is Vector2:
            PHYSICAL_DROPS.spawn_enemy_burst(level, boss_origin, true, true)
        level._announce_lore_pickup(reward_item)
        if level.metsys_bridge != null and level.boss_actor != null:
            if not level.boss_actor.has_meta("object_id"):
                level.boss_actor.set_meta("object_id", "boss/" + spawn_id)
                var boss_room: Dictionary = level._room_for_position(level.boss_actor.global_position)
                level.metsys_bridge.register_object(level.boss_actor, String(level.boss_actor.get_meta("object_id")), String(boss_room.get("id", "boss_chamber")))
            level.metsys_bridge.store_object(level.boss_actor)
        if level.player != null:
            level.player.gain_energy(30)
        level._open_post_boss_route()
        if not level.boss_trial_mode:
            level._spawn_ending_gates(true)
        var transition: Dictionary = level.config.get("chapter_transition", {})
        var route_hint := String(transition.get("entry_hint", ""))
        level._toast(route_hint if not route_hint.is_empty() else String(level.config.get("completion_toast", level.win_label.text)))
    else:
        var drop_item := String(level.config.get("enemy_drop_item", "moss_chitin"))
        var challenge_spawn: bool = level._is_optional_challenge_spawn(spawn_id)
        var reward_notice := "试炼之敌倒下"
        # Challenge foes pay only through the one-time clear reward: they are not
        # in the region's combat-clear tally, and a failed attempt cannot be farmed
        # for currency, materials, or energy (ring the bell, kill one, leave).
        if not challenge_spawn:
            var is_elite := spawn_is_elite(level, spawn_id)
            level.enemy_defeated += 1
            level._add_currency(8)
            level._add_inventory_item(drop_item, 1, false)
            grant_shell_shards(level, ELITE_SHARD_DROP if is_elite else NORMAL_SHARD_DROP)
            reward_notice = "拾得碎钱与材料"
            if level.player != null:
                var before: int = level.player.energy
                level.player.gain_energy(20)
                if level.player.energy > before:
                    reward_notice = "拾得碎钱与材料 · 绯线回充"
            var drop_origin: Variant = _find_dying_enemy_origin(level, spawn_id, false)
            if drop_origin is Vector2:
                PHYSICAL_DROPS.spawn_enemy_burst(level, drop_origin, is_elite, false)
        level._toast(reward_notice)
        var elite_message = "" if challenge_spawn else grant_elite_first_defeat(level, spawn_id, drop_item)
        if challenge_spawn:
            level._on_challenge_enemy_died(spawn_id)
        elif level._combat_progression_enabled() and level._combat_goal_met():
            level._open_combat_clear_route()
            level._play_sfx("door_open", -9.0)
            # One toast label: keep the elite reward visible alongside the clear.
            level._toast("本区敌群已清 · 钟门道路开启" + ("" if elite_message.is_empty() else " " + elite_message))
    level._refresh_hud()
    level._save_world()


static func spawn_is_elite(level: Node, spawn_id: String) -> bool:
    for spawn in level.config.get("enemy_spawns", []):
        if spawn is Dictionary and String(spawn.get("id", "")) == spawn_id:
            return bool(spawn.get("elite", false))
    return false


static func grant_elite_first_defeat(level: Node, spawn_id: String, drop_item: String) -> String:
    if not level.world_mode or not spawn_is_elite(level, spawn_id):
        return ""
    var flag = "elite_first_%s_%s" % [String(level.config.get("id", "")), spawn_id]
    if bool(level.story_flags.get(flag, false)):
        return ""
    level.story_flags[flag] = true
    level._add_currency(level.ELITE_FIRST_CURRENCY)
    level._add_inventory_item(drop_item, level.ELITE_FIRST_MATERIALS, false)
    var message = "精英首胜：额外 %d 枚碎钱与 %d 份材料。" % [level.ELITE_FIRST_CURRENCY, level.ELITE_FIRST_MATERIALS]
    level._toast(message)
    return message


static func on_player_respawned(level: Node) -> void:
    if level.world_gameplay_residency != null and is_instance_valid(level.player):
        level.world_gameplay_residency.warm_arrival(level, level.player.global_position)
    if level.world_platforms != null and is_instance_valid(level.player):
        level.world_platforms.warm(level, level.player.global_position)
    if is_instance_valid(level.cave_world) and is_instance_valid(level.player):
        level.cave_world.warm_collision_focus(level.player.global_position)
    if level.chapter_terrain != null and is_instance_valid(level.player):
        level.chapter_terrain.warm_focus(level.player.global_position)
    level.death_recorded = false
    level._reset_encounters_after_player_death()
    # Respawn first removes the old Boss event lock. Recompute the visible
    # center after that release, before the next rendered frame.
    level.player.reset_camera_after_arrival()
    level._save_world()


static func reset_encounters_after_player_death(level: Node) -> void:
    if level.demo_complete and not level.world_mode:
        level._refresh_hud()
        return
    level._set_boss_arena_locked(false)
    level._clear_active_challenge(false)
    PHYSICAL_DROPS.clear_all(level)
    if level.world_gameplay_residency != null:
        level.world_gameplay_residency.clear_enemy_actors()
    for enemy_node in level.get_tree().get_nodes_in_group("enemy"):
        var enemy_area := enemy_node as Area2D
        if enemy_area == null or not is_instance_valid(enemy_area):
            continue
        # Practice racks and puppets are built once per region and never respawn.
        if enemy_area.has_meta("seal_training_target") or enemy_area.has_meta("tool_training_target"):
            continue
        if enemy_area.has_method("_cancel_attack_effects"):
            enemy_area._cancel_attack_effects()
        enemy_area.queue_free()
    level.boss_actor = null
    level.boss_spawned = false
    level.enemy_defeated = 0
    if level.boss_trial_mode:
        level._open_all_shortcuts(false)
        level.pending_enemy_respawn = false
        if level.player != null and is_instance_valid(level.player):
            level.player.global_position = level.active_spawn
            if level.player.has_method("restore_at_save_point"):
                level.player.restore_at_save_point()
        level._set_boss_arena_locked(true)
        if level.player != null and is_instance_valid(level.player) and level.player.has_method("reset_camera_after_arrival"):
            level.player.reset_camera_after_arrival()
        if level.audio_director != null:
            level.audio_director.stop_boss_music()
            _ensure_post_respawn_explore_music(level.audio_director)
        level._defer_region_call("_respawn_boss_trial_boss")
        level._toast("试炼重置 · 守门者已经归位。")
    else:
        level.pending_enemy_respawn = true
        # 死亡重置：停 Boss 曲与普通战乐，回到本章探索循环（避免战乐滞留阻塞钟龛安魂曲，
        # 且若玩家在 Boss 击杀后 1.8s 屏息窗内死亡重生，立即解除探索曲暂停）。
        if level.audio_director != null:
            level.audio_director.stop_boss_music()
            level.audio_director.exit_combat()
            _ensure_post_respawn_explore_music(level.audio_director)
        else:
            level._switch_bgm("bgm_ch01")
        level._toast("重新开始 · 敌群已归位")
    level._refresh_hud()


static func respawn_boss_trial_boss(level: Node) -> void:
    if level.demo_complete or not level.boss_trial_mode:
        return
    level._spawn_boss()


static func open_post_boss_route(level: Node) -> void:
    if level.post_boss_route_open:
        return
    level.post_boss_route_open = true
    var opened_any := false
    for platform in level.config.get("platforms", []):
        if not (platform is Dictionary):
            continue
        var platform_data: Dictionary = platform
        var platform_id := String(platform_data.get("id", ""))
        if not level._is_post_boss_blocker(platform_id):
            continue
        var blocker = LEVEL_HOST.find(level, platform_id)
        if blocker != null:
            level._spawn_route_open_effect(blocker.global_position)
            blocker.queue_free()
            opened_any = true
    if opened_any:
        level._play_sfx("door_open", -9.0)


static func is_post_boss_blocker(level: Node, platform_id: String) -> bool:
    var lowered := platform_id.to_lower()
    return lowered == "boss_back_wall" or lowered.ends_with("_boss_back_wall") or lowered.contains("post_boss_wall") or lowered.contains("chapter_exit_wall")


static func spawn_route_open_effect(level: Node, position_value: Vector2) -> void:
    for index in range(3):
        var ring := Line2D.new()
        ring.name = "PostBossRouteOpenRing"
        ring.closed = true
        ring.width = 3.0
        ring.default_color = Color(0.44, 1.0, 0.86, 0.72)
        ring.points = PackedVector2Array([
            Vector2(-34, -46),
            Vector2(34, -46),
            Vector2(54, 0),
            Vector2(34, 46),
            Vector2(-34, 46),
            Vector2(-54, 0)
        ])
        ring.position = position_value
        ring.z_index = 12
        if not VISUAL_POLICY.attach_secondary(level, ring, &"environment", level): continue
        var tween: Tween = level._region_tween()
        tween.tween_interval(float(index) * 0.08)
        tween.tween_property(ring, "scale", Vector2(1.65, 1.65), 0.42)
        tween.parallel().tween_property(ring, "modulate:a", 0.0, 0.42)
        tween.tween_callback(ring.queue_free)
