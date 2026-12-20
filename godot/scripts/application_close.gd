extends Node
## Own only the final OS close boundary; ordinary region/scene retirement is unchanged.
const RETIREMENT := preload("res://scripts/audio_retirement.gd")
const AUDIO := preload("res://scripts/audio_director.gd")
const HAND_DRAWN_ASSETS := preload("res://scripts/hand_drawn_assets.gd")
const UI_RELIQUARY_ART := preload("res://scripts/ui_reliquary_art.gd")
const WORLD_ATLAS := preload("res://scripts/world_atlas.gd")
const WORLD_ROCK_MATERIAL := preload("res://scripts/world_rock_material.gd")
const OWNER_NAME := "PilgrimageApplicationClose"
var closing := false
var skip_next_save := false

static func install(tree: SceneTree) -> void:
    # The main scene installs from _ready while root is still adding children,
    # so a direct add_child fails and leaks the owner; join on the next idle.
    if tree.root.get_node_or_null(NodePath(OWNER_NAME)) != null or tree.root.has_meta(OWNER_NAME):
        return
    var owner := new()
    owner.name = OWNER_NAME
    tree.root.set_meta(OWNER_NAME, true)
    tree.root.add_child.call_deferred(owner)

func _exit_tree() -> void:
    if get_tree() != null and get_tree().root.has_meta(OWNER_NAME):
        get_tree().root.remove_meta(OWNER_NAME)

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    get_tree().auto_accept_quit = false
    get_tree().root.close_requested.connect(_close_requested)

func request_close(skip_save: bool = false) -> void:
    skip_next_save = skip_save
    _close_requested()

static func _is_player_dying(target_level: Node) -> bool:
    if not is_instance_valid(target_level):
        return false
    var player: Variant = target_level.get("player")
    if player == null or not (player is Object) or not is_instance_valid(player):
        return false
    var hp_val: Variant = player.get("hp")
    var timer_val: Variant = player.get("death_timer")
    return (hp_val != null and int(hp_val) <= 0) or (timer_val != null and float(timer_val) > 0.0)

static func _flush_dying_respawn_snapshot(target_level: Node) -> bool:
    if not is_instance_valid(target_level) or not target_level.has_method("_persist_world_change"):
        return false
    var player: Variant = target_level.get("player")
    if player == null or not (player is Object) or not is_instance_valid(player):
        return false
    var active_spawn: Vector2 = target_level.get("active_spawn") if target_level.get("active_spawn") is Vector2 else Vector2.ZERO
    var max_hp := maxi(1, int(player.get("max_hp")) if player.get("max_hp") != null else 5)
    var patch: Dictionary = {"hp": max_hp, "energy": 0, "entry": active_spawn}
    var charging_death := not bool(target_level.get("death_recorded"))
    if charging_death:
        var currency := int(target_level.get("currency_count"))
        var lost := int(currency / 2)
        var safe_ground: Vector2 = target_level.get("last_safe_ground") if target_level.get("last_safe_ground") is Vector2 else Vector2.ZERO
        var recovery: Vector2 = safe_ground if safe_ground != Vector2.ZERO else active_spawn
        if bool(target_level.get("boss_spawned")):
            recovery = active_spawn
        var config: Variant = target_level.get("config")
        var region_id := String(config.get("id", "")) if config is Dictionary else ""
        patch["currency"] = currency - lost
        # A death that costs nothing must not replace an unclaimed knot.
        if lost > 0 and not region_id.is_empty():
            patch["death_cache"] = {"region_id": region_id, "position": [recovery.x, recovery.y], "currency": lost}
    var result: Dictionary = target_level.call("_persist_world_change", patch)
    if not bool(result.get("ok", false)):
        return false
    if result.has("candidate") and target_level.get("world_state") != null:
        target_level.world_state.data = result.candidate
    if charging_death and result.has("candidate"):
        target_level.set("currency_count", int(result.candidate.currency))
        target_level.set("death_recorded", true)
    var clock: Variant = target_level.get("journey_clock")
    if clock != null and clock.has_method("flush"):
        clock.call("flush")
    return true

static func save_world_for_close(target_level: Node) -> bool:
    if not is_instance_valid(target_level):
        return false
    if not (target_level.has_method("_save_world") and target_level.get("world_mode") == true and target_level.get("initial_region_ready") == true and target_level.get("world_loading") != true and target_level.get("chapter_transitioning") != true):
        return false
    var title_card: Node = target_level.get_node_or_null("TitleCard")
    if title_card != null and not title_card.is_queued_for_deletion():
        return false
    if _is_player_dying(target_level):
        return _flush_dying_respawn_snapshot(target_level)
    return target_level._save_world() == true

func _close_requested() -> void:
    if closing:
        return
    closing = true
    var skip_save := skip_next_save
    skip_next_save = false
    var tree := get_tree()
    # No new gameplay/voice admission while releasing the application owners.
    tree.paused = true
    if not skip_save:
        for child in tree.root.get_children():
            if child != self:
                save_world_for_close(child)
    RETIREMENT.retire_tree(tree.root)
    for child in tree.root.get_children():
        if child != self:
            child.queue_free()
    # Normal _exit_tree hooks cancel and join region/resource workers. Keep the
    # SceneTree and audio backend alive until those owners have actually left.
    await tree.process_frame
    AUDIO._stream_cache.clear()
    AUDIO._npc_voice_cache.clear()
    HAND_DRAWN_ASSETS.clear_caches()
    UI_RELIQUARY_ART.clear_caches()
    WORLD_ATLAS.clear_caches()
    WORLD_ROCK_MATERIAL.clear_caches()
    var drained := await RETIREMENT.drain(tree)
    if OS.is_stdout_verbose():
        print("APPLICATION_CLOSE drained=%s pending=%d" % [str(drained), RETIREMENT.pending.size()])
    tree.quit(0 if drained else 1)
