extends SceneTree

const PROFILE := "res://data/original_creature_combat.json"
var failures := 0
var checks := 0
var reacquired_attacks := 0

class MotionTarget extends CharacterBody2D:
    var ui_input_locked := false
    var death_timer := 0.0
    var dash_timer := 0.0
    var attack_timer := 0.0
    var heal_timer := 0.0
    var facing := 1
    var current_attack := ""
    var current_attack_direction := Vector2.RIGHT
    var hp := 6
    func take_damage(_amount: int, _origin: Vector2, _blockable := true) -> void:
        pass

class FacingProbe extends "res://scripts/enemy_actor.gd":
    signal sampled
    var sampled_target: CharacterBody2D
    var sight := false
    var armed := false
    var flip_writes: Array[bool] = []
    var facing_before_decision := 0
    func _target_player() -> CharacterBody2D:
        return sampled_target
    func _has_line_of_sight(_target: CollisionObject2D) -> bool:
        return sight
    func _set_sprite_flip(value: bool) -> void:
        flip_writes.append(value)
        super._set_sprite_flip(value)
    func _update_attack_desire(delta: float, target: CharacterBody2D, engaged: bool) -> void:
        if engaged:
            facing_before_decision = direction
        super._update_attack_desire(delta, target, engaged)
    func _physics_process(delta: float) -> void:
        if not armed:
            return
        armed = false
        super._physics_process(delta)
        sampled.emit()

func _initialize() -> void:
    call_deferred("run")

func check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        push_error(label)

func probe(species: Dictionary, kind: String, side: int, dash: bool, toward: bool, seen: bool) -> void:
    var arena := Node2D.new()
    root.add_child(arena)
    var floor := StaticBody2D.new()
    floor.collision_layer = 1
    floor.position.y = 620.0
    var shape := CollisionShape2D.new()
    var slab := RectangleShape2D.new()
    slab.size = Vector2(1000.0, 40.0)
    shape.shape = slab
    floor.add_child(shape)
    arena.add_child(floor)
    var player := MotionTarget.new()
    player.position = Vector2(104.0 * side, 600.0)
    player.facing = -side if toward else side
    player.velocity.x = float(player.facing) * (640.0 if dash else 205.0)
    player.dash_timer = 0.16 if dash else 0.0
    player.add_to_group("player")
    arena.add_child(player)
    var enemy := FacingProbe.new()
    enemy.configure({"id": "facing_regression", "kind": kind, "hp": 6, "damage": 1, "patrol": 80.0, "leash_radius": 220.0}, "", false, species[kind])
    enemy.position.y = 600.0
    enemy.sampled_target = player
    enemy.sight = seen
    arena.add_child(enemy)
    enemy.memory_timer = 1.1
    enemy.last_seen_position = enemy.global_position
    enemy.state = "patrol"
    enemy.ai_clock = 0.3
    enemy.attack_desire = 0.82
    enemy.direction = -side
    enemy._set_sprite_flip(side > 0)
    enemy.flip_writes.clear()
    var reads := enemy.command_read_count
    enemy.armed = true
    await enemy.sampled
    var expected := ("dash" if dash else "run") + ("_toward" if toward else "_away")
    var label := "%s/%d/%s/%s" % [kind,side,expected,seen]
    check(enemy.command_read_count == reads + 1, label + " one command sample")
    check(enemy.last_player_command == expected, label + " motion classification")
    if seen:
        check(enemy.last_ai_decision != "investigate", label + " actually engages")
        check(enemy.facing_before_decision == side, label + " reacquires direction before attack selection")
        check(not enemy.flip_writes.is_empty() and enemy.flip_writes[0] == (side < 0),
            label + " immediately faces the reacquired player before footwork")
        if enemy.last_ai_decision != "space" or enemy.locomotion != "ground":
            check(enemy.direction == side, label + " holds the correct target facing")
        if enemy.state == "windup":
            reacquired_attacks += 1
            check(enemy.attack_direction == side, label + " commits the first strike facing the reacquired player")
    else:
        check(enemy.last_ai_decision == "investigate", label + " actually searches")
        check(enemy.direction == -side and enemy.flip_writes.is_empty(), label + " no live-target flip during idle search")
    arena.queue_free()
    await process_frame

func probe_outside_territory(species: Dictionary, side: int, tracking: bool) -> void:
    var arena := Node2D.new()
    root.add_child(arena)
    var player := MotionTarget.new()
    player.position = Vector2(268.0 * side, 600.0)
    player.facing = -side
    player.velocity.x = 205.0 * player.facing
    player.add_to_group("player")
    arena.add_child(player)
    var scribe := FacingProbe.new()
    var kind := "echo_contract_scribe"
    scribe.configure({"id":"territory_facing_probe", "kind":kind, "hp":6, "patrol":80.0, "leash_radius":220.0},
        "", false, species[kind])
    scribe.position = Vector2(0.0, 600.0)
    scribe.sampled_target = player
    scribe.sight = true
    arena.add_child(scribe)
    if tracking:
        scribe.global_position.x = 16.0 * side
        scribe.memory_timer = 1.2
    scribe.patrol_direction = -side
    scribe.direction = -side
    var before := scribe.global_position.x
    var own_flip := side > 0
    scribe._set_sprite_flip(own_flip)
    scribe.flip_writes.clear()
    var label := "scribe territory edge side=%d tracking=%s" % [side, tracking]
    check(not scribe._target_inside_leash(player) and scribe._target_in_engage_window(player, 300.0),
        label + " must see a nearby but out-of-territory target")
    scribe.armed = true
    await scribe.sampled
    check(scribe.last_ai_decision == ("return" if tracking else "patrol")
        and (scribe.global_position.x - before) * side < 0.0,
        label + " keeps its authored patrol/return travel")
    check(scribe.direction == -side and scribe.flip_writes == [own_flip],
        label + " never briefly faces the remote player instead of its travel")
    check(scribe.last_player_command == "run_toward",
        label + " still classifies input relative to the actual player")
    arena.queue_free()
    await process_frame


func probe_short_post(region_id: String, spawn_id: String, side: int) -> void:
    var arena := Node2D.new()
    root.add_child(arena)
    var player := MotionTarget.new()
    player.position = Vector2(71.0 * side, 118.0) if spawn_id == "E10" else Vector2(54.0 * side, 0.0)
    arena.add_child(player)
    var region: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/" + region_id + ".json"))
    var enemy := FacingProbe.new()
    for entry in region.enemy_spawns:
        if entry.id == spawn_id:
            enemy.configure(entry, entry.sprite, false, region.ai_profiles.get(entry.kind, {}))
            break
    enemy.sampled_target = player
    arena.add_child(enemy)
    enemy.memory_timer = 0.001
    enemy.last_ai_decision = "investigate"
    enemy.patrol_direction = side
    enemy.direction = side
    enemy._set_sprite_flip(side < 0)
    enemy.armed = true
    await enemy.sampled
    var label := "%s short post %d " % [enemy.kind, side]
    check(enemy.last_ai_decision == "patrol" and enemy.direction == -side and enemy.patrol_pause_timer > 0.0,
        label + "starts an authored glance after search expires")
    enemy.flip_writes.clear()
    for tick in 4:
        enemy.armed = true
        await enemy.sampled
    check(enemy.direction == -side and enemy.animated_sprite.flip_h == (side > 0) and enemy.flip_writes.is_empty(),
        label + "an unseen target cannot reverse the idle glance")
    check(is_zero_approx(enemy.global_position.x), label + "no horizontal travel during the glance")
    player.position = Vector2(54.0 * side, 0.0)
    enemy.sight = true
    enemy.attack_desire = 1.0
    enemy.armed = true
    await enemy.sampled
    check(enemy.facing_before_decision == side, label + "sight immediately restores aim before combat")
    if spawn_id == "E10":
        check(enemy.state == "windup" and enemy.attack_direction == side and enemy.active_attack.id == "leech_drain",
            label + "commits the bite toward the newly visible player")
    arena.queue_free()
    await process_frame


func run() -> void:
    var species: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PROFILE))
    for kind in ["page_duelist", "vine_crawler", "rust_diver", "bronze_moth", "waterwheel_knight", "wax_bee", "falling_clapper"]:
        for side in [-1,1]:
            for dash in [false,true]:
                for toward in [false,true]:
                    for seen in [false,true]:
                        await probe(species,kind,side,dash,toward,seen)
    for side in [-1, 1]:
        await probe_short_post("demo_ch02_rain_foundry_canal", "E10", side)
        await probe_short_post("demo_ch04_broken_string_greenhouse", "E12", side)
        await probe_short_post("demo_ch05_obsidian_pilgrim_road", "E07", side)
        await probe_short_post("demo_ch05_obsidian_pilgrim_road", "E13", side)
        for tracking in [false, true]:
            await probe_outside_territory(species, side, tracking)
    check(reacquired_attacks > 0, "reacquisition includes real authored attack start")
    print("SEARCH_FACING checks=%d failures=%d" % [checks,failures])
    quit(1 if failures else 0)
