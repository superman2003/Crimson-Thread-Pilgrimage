extends "res://scripts/world_second_order_playback.gd"
## Current first lamp -> canal -> archive -> obsidian camp route.
## The historical second-order driver and runner are byte-checked against
## archived Crown proofs. Keep their checkpoint/PID and input guards intact.
## Only the two affected legs use the new terrain and melee timings here.

func canal_aqueduct() -> void:
    await _walk(Vector2(1790, 3752), "normal first-lamp departure to rain pipe")
    if failures > 0: return
    await _interact("moss_rain_pipe", "demo_ch02_rain_foundry_canal", Vector2(330, 720))
    if failures > 0: return
    for point in [Vector2(620, 812), Vector2(960, 880), Vector2(1350, 836), Vector2(1700, 920)]:
        await _walk(point, "second-order C2 normal repair route")
        if failures > 0: return
    _check(int(scene.inventory_counts.get("silk_wall_grip", 0)) == 1, "wall grip comes from actual authored pickup")
    print("SECOND_ORDER_MISSED_MAP_SELLER ", JSON.stringify({
        "wallet": scene.currency_count, "map_owned": JOURNAL.owned(scene.story_flags, String(scene.config.id)),
        "quill_owned": SHOP_RUNTIME.owns_tool(scene, "quill"), "reason": "skip optional map on the first pass"
    }))
    for point in [
        Vector2(2040, 1000), Vector2(2320, 1080), _canal_sluice_ramp(), Vector2(2730, 1160),
        Vector2(2990, 1240),
    ]:
        await _walk(point, "second-order C2 to actual aqueduct shrine", false, point.x == 2730.0)
        if failures > 0: return
    await _world_interact()
    _check(
        scene.active_save_point_id == "save_ch02_aqueduct"
        and scene.player.hp == scene.player.max_hp
        and scene.player.energy == scene.player.max_energy,
        "actual aqueduct F rest preserves natural income and refills by shrine only")
    _check(
        int(scene.inventory_counts.get("double_thread_jump", 0)) == 0
        and int(scene.inventory_counts.get("lantern_phase", 0)) == 0,
        "later-region abilities remain unearned at the first canal shrine")
    if failures == 0:
        export_checkpoint("actual C1 lamp bytes -> original rain passage -> authored wall-grip pickup -> actual aqueduct shrine")


func archive_obsidian_camp() -> void:
    await _reach_archive()
    if failures > 0: return
    await _cross_to_obsidian()
    if failures > 0: return
    await _climb_to_camp()


func _reach_archive() -> void:
    # Return along previously reached C2 platforms; no positioning or transport shortcut.
    for point in [
        Vector2(2730, 1160), _canal_sluice_ramp(), Vector2(2320, 1080), Vector2(2040, 1000),
        Vector2(1700, 920), Vector2(1350, 836),
    ]:
        if point.x == 1700.0:
            if not await order_walk_only(point): return # Stay under the actual overhead clapper on the connecting slope.
        else:
            await _walk(point, "actual aqueduct return to archive riser", false, point.x in [2730.0, 2540.0])
        if failures > 0: return
    await _interact("rain_archive_riser", "demo_ch03_saltwhite_archive", Vector2(430, 2580))
    if failures > 0: return
    for point in [
        Vector2(700, 2570), Vector2(1050, 2620), Vector2(1430, 2556), Vector2(1760, 2612),
        Vector2(2090, 2548), Vector2(1930, 2442), Vector2(1740, 2350), Vector2(1640, 2240),
        Vector2(1440, 2240),
    ]:
        await _walk(point, "natural archive candle climb to double thread jump", false, point.x in [1640.0, 1440.0])
        if failures > 0: return
    _check(
        int(scene.inventory_counts.get("double_thread_jump", 0)) == 1
        and scene.player.double_jump_unlocked,
        "second permanent movement ability is obtained at the actual archive source")
    _check(
        scene.world_state.data.regions.get("demo_ch04_broken_string_greenhouse", {}).get("visited_rooms", {}).is_empty(),
        "fresh route has not entered C4 before its military branch")
    var supports_ok := true
    for probe in [["candle_east_walk", 2000.0, 2184.0], ["candle_gap_stand", 2317.0, 2158.0]]:
        var query := PhysicsRayQueryParameters2D.create(
            Vector2(probe[1], probe[2] - 6), Vector2(probe[1], probe[2] + 34), 1, [scene.player.get_rid()])
        var hit: Dictionary = scene.get_world_2d().direct_space_state.intersect_ray(query)
        var correct: bool = not hit.is_empty() and absf(hit.position.y - float(probe[2])) < 3 and hit.normal.y < -0.9
        if not correct: supports_ok = false
        print("SECOND_ORDER_AUTHORED_SUPPORT ", JSON.stringify({
            "id": probe[0], "x": probe[1], "expected_floor": probe[2], "hit": str(hit),
            "correct": correct, "collision_ready": scene._world_collision_ready()
        }))
    _check(supports_ok, "both original candle shipping supports exist as actual collision floors")


func _cross_to_obsidian() -> void:
    # The candle is a narrow ledge. A stationary thrust from its left lip
    # can recoil into the shaft. Stay inside the floor and follow the mite.
    if not await order_melee_duel("E03", Vector2(1460, 1610)): return
    if not await order_leap(Vector2(1640, 2240), 999, "single jump to candle east edge"): return
    if not await order_candle_opening(): return
    # Attack on landing. Waiting for the next periodic attack tick lets the
    # duelist feint and knock the player off the west lip in headless runs.
    if not await order_melee_duel("E04", Vector2(1930, 2070)): return
    if not await order_walk_only(Vector2(2090, 2184)): return
    if not await order_walk_only(Vector2(2340, 2158)): return
    await _interact("upgrade_archive_obsidian_branch_a", "demo_ch05_obsidian_pilgrim_road", Vector2(710, 2672))
    if failures > 0: return
    print("SECOND_ORDER_REGION_ORDER C1>C2>C3>C5; C4 not yet entered")
    _check(
        int(scene.inventory_counts.get("thorn_downstrike", 0)) == 0
        and not bool(scene.story_flags.get("boss_down_ch04", false)),
        "C5 military branch is actually reached before greenhouse downstrike or Boss")


func _climb_to_camp() -> void:
    # Use the continuous street below the new trestles. Jumping at the
    # former ground targets lands on br_trestle_b/c above the intended duel.
    if not await order_leap(Vector2(1100, 2764), 35, "original lower pilgrimage road"): return
    if not await order_melee_duel("E01", Vector2(995, 1290)): return
    if not await order_walk_only(Vector2(1650, 2708)): return
    if not await order_melee_duel("E02", Vector2(1775, 2070)): return
    if not await order_walk_only(Vector2(2298, 2716)): return
    if not await order_melee_duel("E03", Vector2(2535, 2830)): return
    if not await order_walk_only(Vector2(3030, 2830)): return
    if not await order_leap(Vector2(3330, 2760), 999, "service shaft entrance"): return
    # Land towards the right end of f3. The thick f5 deck over its left
    # end otherwise stops the first jump and consumes the second at the lip.
    for point in [
        Vector2(3470, 2652), Vector2(3330, 2544), Vector2(3470, 2436), Vector2(3280, 2328),
        Vector2(3470, 2220), Vector2(3280, 2112), Vector2(3460, 2004),
    ]:
        var second := 999 if point.y == 2004.0 else (16 if point.y == 2436.0 else 20)
        if not await order_leap(point, second, "original free shaft ascent"): return
    if not await order_leap(Vector2(3220, 1868), 999, "free shaft upper dock"): return
    if not await order_walk_only(Vector2(2800, 1868)): return
    if not await order_walk_only(Vector2(2510, 2608)): return
    for point in [
        Vector2(2150, 2496), Vector2(1800, 2390), Vector2(1510, 2286), Vector2(1300, 2178),
        Vector2(900, 2072), Vector2(640, 1978), Vector2(300, 1910),
    ]:
        order_air_down_target = "E05" if point.x == 1800.0 else ""
        order_spear_approach = point.x == 1300.0
        order_spear_cast = false
        order_camp_guard_approach = point.x == 900.0
        order_camp_guard_cast = false
        var landed := await order_leap(point, 20, "original western camp approach")
        order_air_down_target = ""
        order_spear_approach = false
        order_camp_guard_approach = false
        Input.action_release("aim_down")
        Input.action_release("attack")
        Input.action_release("skill_1")
        if not landed: return
        if point.x == 1300.0:
            if not await order_melee_duel("E06", Vector2(1200, 1290), true): return
        elif point.x != 2150.0 and not await order_clear(): return
    if not await order_walk_only(Vector2(190, 1910)): return
    await _world_interact()
    _check(scene.active_save_point_id == "save_ch05_lower_loop", "normal F rests at C5 camp before first C4 visit")
    _check(
        int(scene.inventory_counts.get("lantern_phase", 0)) == 1,
        "lantern phase is actually obtained at its original camp pickup")
    if failures == 0:
        export_checkpoint("actual aqueduct -> archive double jump -> original military branch -> C5 free shaft and camp, before C4")


# The spear can backstep outside a stationary thrust. Follow it with real
# basic attacks, staying on the safe span of the current ledge. A missing
# streamed actor is not a kill: require the selected actor's actual signal.
func order_melee_duel(spawn_id: String, limits: Vector2, from_right := false) -> bool:
    _release()
    combat_enabled = false
    var foe: Node2D
    for candidate in get_nodes_in_group("enemy"):
        if candidate.get("spawn_id") != spawn_id or candidate.hp <= 0: continue
        if candidate.global_position.distance_to(scene.player.global_position) < 600.0:
            foe = candidate
            break
    if not is_instance_valid(foe):
        _check(false, "missing live route opponent: " + spawn_id)
        return false
    var defeated: Array[String] = []
    foe.died.connect(func(id: String, _boss: bool, _kind: String): defeated.append(id), CONNECT_ONE_SHOT)
    for _frame in 480:
        if defeated.has(spawn_id):
            _release()
            print("SECOND_ORDER_DUEL_WON ", spawn_id, " hp=", scene.player.hp, " position=", scene.player.position)
            await _recover()
            return true
        if not is_instance_valid(foe) or scene.player.hp <= 0: break
        var enemy_dx: float = foe.position.x - scene.player.position.x
        var aim := clampf(foe.position.x + (48.0 if from_right else -48.0), limits.x, limits.y)
        var dx: float = aim - scene.player.position.x
        var face := signf(enemy_dx) if scene.player.facing != signi(enemy_dx) else 0.0
        _axis(signf(dx) if absf(dx) > 3 else face)
        if absf(enemy_dx) < 85.0 and scene.player._can_start_action() and not Input.is_action_pressed("attack"):
            Input.action_press("attack")
            attack_pressed_frame = frames
        await _tick()
    _release()
    _check(false, "melee duel did not finish: " + spawn_id)
    return false
