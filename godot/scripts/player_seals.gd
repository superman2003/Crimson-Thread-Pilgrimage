extends RefCounted
## Seal state and mechanisms: readiness snapshots, practice energy, crest and the seal effects applied when a heal completes.
## Moved out of player_controller.gd unchanged in behaviour; it keeps one-line
## methods of the same names, so callers and validations are unaffected.
const SEAL_AURA := preload("res://scripts/player_seal_aura.gd")
const CREST_MOVESETS := preload("res://scripts/player_crest_movesets.gd")
const BLADE_CLASH := preload("res://scripts/combat_blade_clash.gd")
const AURA_NODE_NAME := &"PlayerSealAura"
const AURA_META := &"_seal_aura_node"


static func get_cached_aura(player: Node) -> Node2D:
    if not is_instance_valid(player) or player.is_queued_for_deletion():
        return null
    if player.has_meta(AURA_META):
        var cached: Variant = player.get_meta(AURA_META)
        if cached is Node2D and is_instance_valid(cached) and not cached.is_queued_for_deletion() and cached.get_parent() == player:
            return cached as Node2D
    return null


static func ensure_aura(player: Node) -> Node2D:
    if not is_instance_valid(player) or not player.is_inside_tree() or player.is_queued_for_deletion():
        return null
    var cached := get_cached_aura(player)
    if cached != null:
        return cached
    var existing := player.get_node_or_null(NodePath(AURA_NODE_NAME)) as Node2D
    if is_instance_valid(existing) and not existing.is_queued_for_deletion():
        player.set_meta(AURA_META, existing)
        return existing
    var aura := SEAL_AURA.new() as Node2D
    aura.name = AURA_NODE_NAME
    aura.owner_ref = weakref(player)
    player.add_child(aura)
    player.set_meta(AURA_META, aura)
    return aura


static func set_aura_paused(player: Node, paused: bool) -> void:
    if not is_instance_valid(player) or player.is_queued_for_deletion():
        return
    var aura := get_cached_aura(player)
    if aura == null and player.is_inside_tree():
        aura = player.get_node_or_null(NodePath(AURA_NODE_NAME)) as Node2D
        if is_instance_valid(aura) and not aura.is_queued_for_deletion():
            player.set_meta(AURA_META, aura)
    if aura != null and aura.has_method("set_paused"):
        aura.set_paused(player, paused)


static func sync_aura(player: Node, allow_chime: bool = true, force_ready: bool = false) -> void:
    var aura := ensure_aura(player)
    if aura != null:
        aura.sync_state(player, allow_chime, force_ready)

static func seal_present(player: Node, id: String, stage: String) -> void:
    if player.seal_presentation == null and ResourceLoader.exists("res://scripts/seal_presentation.gd"):
        player.seal_presentation = Node2D.new()
        player.seal_presentation.set_script(load("res://scripts/seal_presentation.gd"))
        player.add_child(player.seal_presentation)
    if player.seal_presentation != null:
        player.seal_presentation.set("muted", float(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("SFX"))) <= -70.0 if AudioServer.get_bus_index("SFX") >= 0 else false)
        player.seal_presentation.set("reduced_flash", not bool(player._accessibility().get("flash_enabled", true)))
        player.seal_presentation.play_action(id, stage, player.facing, {"range":player.attack_range})


static func seal_mechanism_ready(player: Node) -> bool:
    return bool(player.build_profile.get("mechanism_unlocked", true)) and (player._crest() != "crimson" or bool(player.build_profile.get("crimson_repaired", true)))


static func get_seal_mechanism_snapshot(player: Node) -> Dictionary:
    var state = {"label":"线势", "stacks":player.line_stacks, "max_stacks":3, "remaining":player.line_expiry}
    if player._crest() == "bell":
        state = {"label":"钟压", "stacks":player.bell_pressure, "max_stacks":2, "remaining":0.0}
    elif player._crest() == "salt":
        var count := 0
        for enemy in player.get_tree().get_nodes_in_group("enemy"):
            if enemy.has_method("world_residency_active") and not enemy.world_residency_active():
                continue
            if enemy.get("salt_mark_timer") != null and float(enemy.get("salt_mark_timer")) > 0.0:
                count += 1
        state = {"label":"盐记", "stacks":count, "max_stacks":0, "remaining":0.0}
    var reaper_rem := CREST_MOVESETS.bell_reaper_thread_remaining(player)
    state["unlocked"] = player._seal_mechanism_ready()
    state["heal_effect"] = "疾行" if player.heal_speed_timer > 0.0 else ("抗击退" if player.heal_stability_timer > 0.0 else ("回丝" if reaper_rem > 0.0 else ""))
    state["heal_remaining"] = maxf(maxf(player.heal_speed_timer, player.heal_stability_timer), reaper_rem)
    return state


static func get_seal_combat_state(player: Node) -> Dictionary:
    return {
        "crest": String(player.build_profile.get("crest_id", "crimson")),
        "line_stacks": player.line_stacks,
        "bell_pressure": player.bell_pressure,
        "bell_reaper_thread": CREST_MOVESETS.bell_reaper_thread_remaining(player),
        "line_expiry": player.line_expiry,
        "heal_speed": player.heal_speed_timer,
        "heal_stability": player.heal_stability_timer,
    }


static func seal_tick(player: Node, delta: float) -> void:
    player.line_expiry = maxf(0.0, player.line_expiry - delta)
    if player.line_expiry <= 0.0:
        player.line_stacks = 0
    player.heal_speed_timer = maxf(0.0, player.heal_speed_timer - delta)
    player.heal_stability_timer = maxf(0.0, player.heal_stability_timer - delta)
    player.status_resist_timer = maxf(0.0, player.status_resist_timer - delta)
    CREST_MOVESETS.tick_seal_effects(player, delta)
    player._settle_practice_energy()
    sync_aura(player, true, false)


static func settle_practice_energy(player: Node) -> void:
    player.practice_energy = mini(player.practice_energy, player.energy)
    if player.practice_energy <= 0:
        player.practice_energy = 0
        return
    for node in player.get_tree().get_nodes_in_group("enemy"):
        if node is Node2D and (node.has_meta("seal_training_target") or node.has_meta("tool_training_target")) and node.global_position.distance_to(player.global_position) <= player.PRACTICE_ENERGY_RADIUS:
            return
    var unspent = player.practice_energy
    player.practice_energy = 0
    player.gain_energy(-unspent)


static func heal_airborne(player: Node) -> bool:
    return bool(player.build_profile.get("heal_airborne", false))


static func crest(player: Node) -> String:
    return String(player.build_profile.get("crest_id", "crimson"))


static func basic_seal_hit(player: Node) -> void:
    if player._crest() == "crimson" and player._seal_mechanism_ready():
        var before: int = player.line_stacks
        player.line_stacks = mini(3, player.line_stacks + 1)
        player.line_expiry = 3.5
        sync_aura(player, true, before < 3 and player.line_stacks >= 3)


static func seal_heal_completed(player: Node) -> void:
    if player._crest() == "crimson":
        player.heal_speed_timer = maxf(0.0, float(player.build_profile.get("heal_move_duration", 2.5)))
    elif player._crest() == "bell":
        player.heal_stability_timer = maxf(0.0, float(player.build_profile.get("heal_knockback_duration", 4.0)))
        CREST_MOVESETS.activate_bell_reaper_afterglow(player)
    elif player._crest() == "salt":
        var marked_bosses: Array[Dictionary] = []
        for enemy in player.get_tree().get_nodes_in_group("enemy"):
            if enemy.has_method("world_residency_active") and not enemy.world_residency_active():
                continue
            if enemy is Node2D and enemy.global_position.distance_to(player.global_position) <= 240.0:
                if enemy.has_method("extend_salt_mark_once"):
                    enemy.extend_salt_mark_once(maxf(0.0, float(player.build_profile.get("heal_mark_extension", 2.0))))
                var raw_mark: Variant = enemy.get("salt_mark_timer")
                if enemy.get("is_boss") == true and (raw_mark is float or raw_mark is int) and float(raw_mark) > 0.0:
                    marked_bosses.append({"node": enemy, "hp": int(enemy.get("hp"))})
                    enemy.set_meta(BLADE_CLASH.CALLER_OWNS_BOSS_STAGGER_META, true)
        CREST_MOVESETS.detonate_salt_marks_on_heal(player)
        for entry: Dictionary in marked_bosses:
            var boss_node: Node = entry.get("node")
            if is_instance_valid(boss_node):
                if boss_node.has_meta(BLADE_CLASH.CALLER_OWNS_BOSS_STAGGER_META):
                    boss_node.remove_meta(BLADE_CLASH.CALLER_OWNS_BOSS_STAGGER_META)
                if not boss_node.is_queued_for_deletion() and boss_node.get("dying") != true and int(boss_node.get("hp")) < int(entry.get("hp")) and int(boss_node.get("hp")) > 0 and boss_node.has_method("apply_stagger"):
                    boss_node.apply_stagger(BLADE_CLASH.BOSS_STAGGER_SKILL_OR_TOOL)
    if float(player.build_profile.get("status_buildup_mult", 1.0)) < 1.0:
        player.status_resist_timer = 3.0
    sync_aura(player, false, false)
