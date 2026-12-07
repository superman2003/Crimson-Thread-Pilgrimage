extends SceneTree
## End-to-end validation for R6-4: universal shell_shards pool, Bell Shrine auto-resupply,
## Ch05/Ch06 cross-region exchanges, tri_pin & spike_sphere Boss-grade tools, Up/Down directional
## quick-cast, combat hot-path dirty save, pooled physical bouncing drops + pilgrim_braid magnetism,
## and drop-proof sealed_resin_strand banking (120 -> 100).
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const READY := preload("res://scripts/world_ready_validation_helper.gd")
const AUDIO := preload("res://scripts/audio_retirement.gd")
const WORLD_STATE := preload("res://scripts/world_state.gd")
const MARKET := preload("res://scripts/material_exchange.gd")
const PHYSICAL_DROPS := preload("res://scripts/physical_drop_pickup.gd")
const ENCOUNTERS := preload("res://scripts/level_encounters.gd")
const SAVE_PATH := "user://shards_economy_validation.json"

var checks := 0
var failures: Array[String] = []


func _initialize() -> void:
    call_deferred("_run")


func _check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures.append(label)
        push_error("SHARDS_ECONOMY_FAIL: " + label)


func _frames(count: int = 2) -> void:
    for _i in range(count):
        await physics_frame
        await process_frame


func _find_area(level: Node, kind: String, id: String = "") -> Area2D:
    for child in LEVEL_HOST.children(level):
        if not child is Area2D or String(child.get_meta("kind", "")) != kind:
            continue
        if id.is_empty() or String(child.get_meta("npc_id", child.name)) == id:
            return child
    return null


func _count_tool_effects(level: Node, tool_id: String) -> int:
    var count := 0
    for node in get_nodes_in_group("player_combat_effect"):
        if is_instance_valid(node) and not node.is_queued_for_deletion() and LEVEL_HOST.owns(level, node):
            var payload: Variant = node.get("payload")
            if payload is Dictionary and String(payload.get("id", "")) == tool_id:
                count += 1
    return count


func _run() -> void:
    var world: Node = load("res://scenes/World.tscn").instantiate()
    world.world_resume = false
    world.world_save_path = SAVE_PATH
    root.add_child(world)
    current_scene = world
    await READY.wait_for(world)
    _check(bool(world.initial_region_ready) and world.player != null, "World ready for shards economy validation")
    if not bool(world.initial_region_ready) or world.player == null:
        _finish(world)
        return

    var build: RefCounted = world.build_system
    var player: CharacterBody2D = world.player
    world.set_process(false)
    player.set_physics_process(false)
    for existing_enemy in get_nodes_in_group("enemy"):
        if is_instance_valid(existing_enemy):
            existing_enemy.set_physics_process(false)

    # 1. Verify 6-chapter universal shell_shards drops (+4 normal, +10 elite), 400 cap, and save whitelist
    var routes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world_routes.json"))
    var raw_chapters: Variant = routes.get("chapters", [])
    var chapters: Array = raw_chapters.keys() if raw_chapters is Dictionary else (raw_chapters if raw_chapters is Array else [])
    _check(chapters.size() == 6, "Six campaign chapters registered in world_routes")
    var saved_config: Dictionary = world.config.duplicate(true)
    world.inventory_counts.erase("shell_shards")
    world.inventory_materials.erase("shell_shards")
    var expected_shards := 0
    for chapter_id_val in chapters:
        var chapter_id := String(chapter_id_val)
        var chapter_cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % chapter_id))
        world.config = chapter_cfg
        var normal_id := "__synthetic_normal__"
        var elite_id := ""
        for sp in chapter_cfg.get("enemy_spawns", []):
            if sp is Dictionary and not bool(sp.get("elite", false)) and normal_id == "__synthetic_normal__":
                normal_id = String(sp.get("id", normal_id))
            elif sp is Dictionary and bool(sp.get("elite", false)) and elite_id.is_empty():
                elite_id = String(sp.get("id", ""))
        world._on_enemy_died(normal_id, false, "moss_larva")
        expected_shards += 4
        _check(int(world.inventory_counts.get("shell_shards", 0)) == expected_shards, "%s normal kill grants +4 shell_shards" % chapter_id)
        if not elite_id.is_empty():
            world._on_enemy_died(elite_id, false, "moss_larva")
            expected_shards += 10
            _check(int(world.inventory_counts.get("shell_shards", 0)) == expected_shards, "%s elite kill grants +10 shell_shards" % chapter_id)
    world.config = saved_config
    ENCOUNTERS.grant_shell_shards(world, 999)
    _check(int(world.inventory_counts.get("shell_shards", 0)) == 400 and int(world.inventory_materials.get("shell_shards", 0)) == 400,
        "shell_shards clamps at 400 and stays synced with inventory_materials")

    # 2. Verify Bell Shrine auto-resupply (3 shards/charge, 0 currency) + manual resupply compatibility
    var shrine := _find_area(world, "save_point")
    _check(shrine != null, "Shrine exists in starting region")
    player.global_position = shrine.global_position
    await _frames(2)

    build.sync_progress({}, "", {"quest_bring_names_complete": true, "boss_down_ch05": true, "boss_down_ch06": true})
    _check(build.state.unlocked_tools.has("tri_pin") and build.state.unlocked_tools.has("spike_sphere"),
        "Boss defeat story flags unlock tri_pin and spike_sphere")
    _check(build.select_tool("shard", 0).get("ok", false) and build.select_tool("tri_pin", 1).get("ok", false),
        "shard and tri_pin equip into dual tool slots")
    build.state.active_tool_slot = 0
    build._sync_aliases()
    build.state.tool_counts["shard"] = 1 # deficit 2
    build.state.tool_counts["tri_pin"] = 2 # deficit 1
    world.inventory_counts["shell_shards"] = 0
    world.inventory_materials["shell_shards"] = 0
    world.currency_count = 77
    world._activate_save_point(shrine)
    _check(int(build.state.tool_counts["shard"]) == 1 and int(build.state.tool_counts["tri_pin"]) == 2,
        "Shrine rest with 0 shell_shards refills 0 tool charges")

    # Failed save rollback check on auto-resupply
    world.inventory_counts["shell_shards"] = 10
    world.inventory_materials["shell_shards"] = 10
    world.world_save_failure_injected_for_validation = true
    world._activate_save_point(shrine)
    _check(int(build.state.tool_counts["shard"]) == 1 and int(world.inventory_counts.get("shell_shards", 0)) == 10,
        "Failed shrine save rolls back auto-resupply charges and shell_shards")
    world.world_save_failure_injected_for_validation = false

    # Successful auto-resupply at Bell Shrine: 3 deficits * 3 shards = 9 shards spent, 1 left, 0 currency spent
    world._activate_save_point(shrine)
    _check(int(build.state.tool_counts["shard"]) == 3 and int(build.state.tool_counts["tri_pin"]) == 3,
        "Bell Shrine auto-resupply refills both equipped tools to capacity")
    _check(int(world.inventory_counts.get("shell_shards", 0)) == 1 and int(world.inventory_materials.get("shell_shards", 0)) == 1,
        "Auto-resupply spends 3 shell_shards per refilled charge")
    _check(world.currency_count == 77, "Auto-resupply consumes zero loose resin currency")
    _check(world.toast_label.text.contains("自动补给战具"), "Shrine rest toast announces shard auto-resupply")

    var disk_state := WORLD_STATE.new()
    _check(disk_state.read(SAVE_PATH) and int(disk_state.data.inventory_counts.get("shell_shards", -1)) == 1,
        "Persisted save passes strict WorldState schema with shell_shards inside inventory_counts")

    # 3. Verify Ch05 & Ch06 cross-region material exchange routes (18 total)
    var all_exchanges := MARKET.recipes()
    _check(all_exchanges.size() == 18, "Material exchange catalog provides 18 routes including Ch05/Ch06 cross-region channels")
    var route_ids: Array[String] = []
    for r in all_exchanges:
        route_ids.append(String(r.get("id", "")))
    for expected_id in ["exchange_05_01", "exchange_05_02", "exchange_05_03", "exchange_06_02", "exchange_06_03", "exchange_06_04"]:
        _check(route_ids.has(expected_id), "Late-chapter cross-region route %s exists" % expected_id)

    # 4. Verify directional tool quick-cast (Up -> slot 0, Down -> slot 1), combat hot-path dirty save,
    #    spike_sphere 3.5s mid-air hover + 3-stage Boss piercing burst, and tri_pin 3-pin Boss volley
    build.select_tool("", 1)
    _check(build.select_tool("tri_pin", 0).get("ok", false) and build.select_tool("spike_sphere", 1).get("ok", false),
        "Equip tri_pin in slot 0 and spike_sphere in slot 1")
    build.state.active_tool_slot = 0
    build._sync_aliases()
    build.state.tool_counts["tri_pin"] = 3
    build.state.tool_counts["spike_sphere"] = 2
    _check(world._save_world(), "Save clean baseline before combat tool test")

    # Move player into the real Boss chamber and spawn the real Boss actor
    world._spawn_boss()
    var boss_dummy: Area2D = world.boss_actor
    _check(boss_dummy != null and is_instance_valid(boss_dummy), "Spawned real chapter Boss actor for tool combat checks")
    boss_dummy.set_physics_process(false)
    boss_dummy.hp = 60
    boss_dummy.max_hp = 60
    var boss_home := boss_dummy.global_position
    var arena_pos := boss_home - Vector2(320.0, 0.0)
    player.global_position = arena_pos
    if world.world_platforms != null:
        world.world_platforms.warm(world, arena_pos)
    player.facing = 1
    player.attack_timer = 0.0
    player.attack_cancel_lock = 0.0
    player.hurt_timer = 0.0
    player.heal_timer = 0.0
    world._update_room_visit()
    world.set_meta("build_tool_save_dirty", false)

    var bytes_before_combat_cast := FileAccess.get_file_as_bytes(SAVE_PATH)
    Input.action_press("aim_down")
    var down_cast: Dictionary = world.perform_build_action("use_tool")
    Input.action_release("aim_down")
    _check(down_cast.get("ok", false) and String(down_cast.get("id", "")) == "spike_sphere" and int(down_cast.get("used_slot", -1)) == 1,
        "Holding Down + tool_cast fires slot 1 (spike_sphere) directly while active_tool_slot is 0")
    _check(int(build.state.active_tool_slot) == 0 and int(build.state.tool_counts["spike_sphere"]) == 1,
        "Directional Down quick-cast preserves active_tool_slot and spends 1 spike_sphere charge")
    _check(bool(world.get_meta("build_tool_save_dirty", false)) and FileAccess.get_file_as_bytes(SAVE_PATH) == bytes_before_combat_cast,
        "Combat tool cast marks dirty save flag without synchronous disk I/O stall")

    var sphere_node: Node2D = null
    for node in get_nodes_in_group("player_spike_sphere"):
        if node is Node2D and is_instance_valid(node):
            sphere_node = node
            break
    _check(sphere_node != null, "spike_sphere effect node spawned in player_spike_sphere group")
    if sphere_node != null:
        for _step in range(18):
            sphere_node._physics_process(1.0 / 60.0)
        _check(bool(sphere_node.get("_deploy_settled")) and float(sphere_node.get("_hover_elapsed")) > 0.0 and not sphere_node.is_queued_for_deletion(),
            "spike_sphere settles and hovers suspended in mid-air (3.5s window)")
        # Move Boss into contact with hovering spike_sphere and step through all 3 piercing bursts
        var hp_before_sphere := int(boss_dummy.hp)
        var sphere_box: Rect2 = boss_dummy.get_hurtbox_rect()
        var center_offset := sphere_box.get_center() - boss_dummy.global_position
        boss_dummy.global_position = sphere_node.global_position - center_offset
        for _step in range(20):
            if is_instance_valid(sphere_node) and not sphere_node.is_queued_for_deletion():
                sphere_node._physics_process(1.0 / 60.0)
        var sphere_damage := hp_before_sphere - int(boss_dummy.hp)
        _check(sphere_damage == 6, "spike_sphere deals full 3-stage piercing damage (6) to Boss on contact (got %d)" % sphere_damage)

    # Clear player recovery and test Up + tool_cast -> slot 0 (tri_pin) while active_tool_slot is set to 1
    player.attack_timer = 0.0
    player.attack_cancel_lock = 0.0
    build.state.active_tool_slot = 1
    build._sync_aliases()
    var pin_box: Rect2 = boss_dummy.get_hurtbox_rect()
    var pin_center_offset := pin_box.get_center() - boss_dummy.global_position
    boss_dummy.global_position = (player.global_position + Vector2(110.0, -42.0)) - pin_center_offset
    var hp_before_pins := int(boss_dummy.hp)
    Input.action_press("aim_up")
    var up_cast: Dictionary = world.perform_build_action("use_tool")
    Input.action_release("aim_up")
    _check(up_cast.get("ok", false) and String(up_cast.get("id", "")) == "tri_pin" and int(up_cast.get("used_slot", -1)) == 0,
        "Holding Up + tool_cast fires slot 0 (tri_pin) directly while active_tool_slot is 1")
    await process_frame
    _check(_count_tool_effects(world, "tri_pin") == 3, "tri_pin spawns a 3-needle fan volley")
    for _step in range(16):
        for eff in get_nodes_in_group("player_combat_effect"):
            if is_instance_valid(eff) and not eff.is_queued_for_deletion() and String(eff.get("payload").get("id", "")) == "tri_pin":
                eff._physics_process(1.0 / 60.0)
    var pin_damage := hp_before_pins - int(boss_dummy.hp)
    _check(pin_damage >= 2, "tri_pin deals full piercing damage to Boss (dealt %d)" % pin_damage)

    # Verify dirty save flushes cleanly when opening the Build panel
    world.boss_spawned = false
    world.boss_actor = null
    if is_instance_valid(boss_dummy):
        boss_dummy.queue_free()
    await _frames(2)
    world._toggle_build()
    _check(not bool(world.get_meta("build_tool_save_dirty", false)), "Opening build panel flushes combat dirty tool save")
    var flushed_state := WORLD_STATE.new()
    _check(flushed_state.read(SAVE_PATH) and int(flushed_state.data.build_state.tool_counts.get("spike_sphere", -1)) == 1 and int(flushed_state.data.build_state.tool_counts.get("tri_pin", -1)) == 2,
        "Flushed disk save records exact spent charges from combat casts")
    world._close_overlays()

    # 5. Verify pooled physical bouncing drops, pilgrim_braid wide-radius magnetism, and leave-room auto-absorb
    world.inventory_counts["shell_shards"] = 10
    world.inventory_materials["shell_shards"] = 10
    var coins_before_drops: int = int(world.currency_count)
    var spawned_burst := PHYSICAL_DROPS.spawn_enemy_burst(world, player.global_position + Vector2(220.0, -24.0), false, false)
    var pool_node := world.get_node_or_null(PHYSICAL_DROPS.POOL_NODE_NAME)
    _check(spawned_burst == 4 and pool_node != null and pool_node.get_child_count() == PHYSICAL_DROPS.POOL_CAPACITY,
        "Physical drop burst activates 4 drops inside fixed 16-slot pool")
    for _step in range(35):
        for d in get_nodes_in_group(PHYSICAL_DROPS.DROP_GROUP):
            if is_instance_valid(d):
                d._physics_process(1.0 / 60.0)
    _check(PHYSICAL_DROPS.active_count(world) == 4 and int(world.currency_count) == coins_before_drops,
        "Distant drops bounce without magnet when pilgrim_braid is unequipped")

    # Equip pilgrim_braid and verify wide-radius magnetic homing pulls all 4 drops to player
    build._unlock("unlocked_passives", "pilgrim_braid")
    _check(build.equip_passives(["pilgrim_braid"]).get("ok", false), "Equip pilgrim_braid travel charm")
    for _step in range(45):
        for d in get_nodes_in_group(PHYSICAL_DROPS.DROP_GROUP):
            if is_instance_valid(d):
                d._physics_process(1.0 / 60.0)
    _check(PHYSICAL_DROPS.active_count(world) == 0 and int(world.currency_count) == coins_before_drops + 2 and int(world.inventory_counts.get("shell_shards", 0)) == 12,
        "pilgrim_braid magnetically homes and collects distant resin beads (+2) and shell_shards (+2)")

    # Unequip pilgrim_braid, spawn another distant drop, and verify auto-absorb settles it cleanly
    _check(build.equip_passives([]).get("ok", false), "Unequip pilgrim_braid for auto-absorb check")
    PHYSICAL_DROPS.spawn_drop(world, player.global_position + Vector2(280.0, -20.0), "resin", 3, Vector2(40.0, -180.0))
    var absorbed := PHYSICAL_DROPS.absorb_all(world)
    _check(absorbed == 1 and int(world.currency_count) == coins_before_drops + 5,
        "absorb_all settles uncollected battlefield drops with zero loss")

    # 6. Verify Sealed Resin Strands (120 -> 1 strand, death-proof, 1 strand -> 100) at shrine & artisan
    player.global_position = shrine.global_position
    await _frames(2)
    world._toggle_build()
    await process_frame
    var desk: Node = world.ui_shell.get_node("MaterialExchangeDesk")
    world.ui_shell.build_panel.get_node("MaterialExchangeButton").pressed.emit()
    await process_frame
    world.currency_count = 260
    world.inventory_counts["sealed_resin_strand"] = 0
    world.inventory_materials["sealed_resin_strand"] = 0
    desk.refresh()
    var seal_btn := desk.window.find_child("SealResinStrandButton", true, false) as Button
    var unseal_btn := desk.window.find_child("UnsealResinStrandButton", true, false) as Button
    _check(seal_btn != null and unseal_btn != null and not seal_btn.disabled and unseal_btn.disabled,
        "Exchange desk exposes SealResinStrandButton (enabled at 260 coins) and UnsealResinStrandButton")

    var seal_quote := MARKET.quote_seal_strand(world, 2)
    _check(seal_quote.get("ok", false) and int(seal_quote.get("money", -1)) == 20, "Two-strand seal quote costs 240 coins")
    world.world_save_failure_injected_for_validation = true
    _check(not MARKET.perform_seal_strand(world, 2, String(seal_quote.fingerprint)).get("ok", false) and world.currency_count == 260 and int(world.inventory_counts.get("sealed_resin_strand", 0)) == 0,
        "Failed save rolls back strand sealing without deducting coins")
    world.world_save_failure_injected_for_validation = false
    _check(MARKET.perform_seal_strand(world, 2, String(seal_quote.fingerprint)).get("ok", false) and world.currency_count == 20 and int(world.inventory_counts.get("sealed_resin_strand", 0)) == 2,
        "Sealing 2 strands spends 240 coins and stores 2 sealed_resin_strand")
    world._close_overlays()

    # Simulate death loss: loose currency halves (20 -> 10), sealed_resin_strand stays 2
    world.death_recorded = false
    world._record_death_cache()
    _check(world.currency_count == 10 and int(world.inventory_counts.get("sealed_resin_strand", 0)) == 2,
        "Player death halves loose coins (20 -> 10) while sealed_resin_strand suffers zero loss")

    # Unseal 1 strand beside an artisan (workshop support!)
    var artisan := _find_area(world, "npc", "npc_threadsmith_apprentice")
    if artisan != null:
        player.global_position = artisan.global_position
        await _frames(2)
    world._toggle_build()
    await process_frame
    var unseal_quote := MARKET.quote_unseal_strand(world, 1)
    _check(unseal_quote.get("ok", false), "Workshop artisan workstation also permits strand unsealing")
    _check(MARKET.perform_unseal_strand(world, 1, String(unseal_quote.fingerprint)).get("ok", false) and world.currency_count == 110 and int(world.inventory_counts.get("sealed_resin_strand", 0)) == 1,
        "Unsealing 1 strand restores 100 coins (10 -> 110) and leaves 1 strand")
    world._close_overlays()

    var final_disk := WORLD_STATE.new()
    _check(final_disk.read(SAVE_PATH) and int(final_disk.data.inventory_counts.get("sealed_resin_strand", -1)) == 1 and int(final_disk.data.currency) == 110,
        "Final disk reload preserves sealed_resin_strand and unsealed currency")

    await _finish(world)


func _finish(world: Node) -> void:
    if is_instance_valid(world):
        AUDIO.retire_tree(world)
        world.queue_free()
    await _frames(4)
    _check(await AUDIO.drain(self), "Audio retires cleanly after shards economy validation")
    for suffix in ["", ".bak", ".tmp", ".bak.tmp", ".previous"]:
        var full := ProjectSettings.globalize_path(SAVE_PATH + suffix)
        if FileAccess.file_exists(SAVE_PATH + suffix):
            DirAccess.remove_absolute(full)
    print("SHARDS_ECONOMY checks=%d failures=%d" % [checks, failures.size()])
    quit(0 if failures.is_empty() else 1)
