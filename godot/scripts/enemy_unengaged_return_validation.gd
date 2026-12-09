extends SceneTree

const ENGAGE := preload("res://scripts/enemy_engagement.gd")
const CHOICE := preload("res://scripts/enemy_attack_choice.gd")
var failures := 0
var checks := 0

class TerritoryActor extends Node2D:
    const TARGET_MEMORY_SECONDS := 2.4
    var is_boss := false
    var locomotion := "ground"
    var waiting_for_turn := true
    var alarm_search := true
    var last_seen_position := Vector2.ZERO
    var ground_body: CharacterBody2D
    var pressure_updated_as_engaged := true
    var walk_speed := 0.0
    var walk_goal := 0.0
    var faced := 0
    func movement_limits() -> Vector2:
        return Vector2(992.0, 1100.0)
    func _update_attack_desire(_delta: float, _target: Node, engaged: bool) -> void:
        pressure_updated_as_engaged = engaged
    func _movement_speed() -> float:
        return 62.0
    func walk_horizontally(speed: float, _delta: float, goal: float) -> void:
        walk_speed = speed
        walk_goal = goal
    func _face_target(target: Node2D) -> void:
        faced = 1 if target.global_position.x >= global_position.x else -1

    var leash_radius := 220.0
    var spawn_position := Vector2.ZERO
    var memory_timer := 0.0
    var last_ai_decision := ""
    var ai_profile := {"aggro_vertical_tolerance": 220.0}
    var ai_commands := [{"range": 430.0}]
    var battle_phase := 1
    var cooldowns := {}
    func _target_inside_leash(target: CharacterBody2D) -> bool:
        return CHOICE.target_inside_leash(self, target)
    func _target_in_engage_window(target: CharacterBody2D, radius: float) -> bool:
        return CHOICE.target_in_engage_window(self, target, radius)
    func _attack_can_reach_target(command: Dictionary, target: CharacterBody2D, ignore_cooldown := false) -> bool:
        return CHOICE.attack_can_reach_target(self, command, target, ignore_cooldown)
    func _command_vertical_tolerance(_command: Dictionary) -> float:
        return 190.0

func _initialize() -> void:
    call_deferred("run")

func check(value: bool, label: String) -> void:
    checks += 1
    if not value:
        failures += 1
        push_error(label)

func run() -> void:
    var enemy := TerritoryActor.new()
    root.add_child(enemy)
    var player := CharacterBody2D.new()
    root.add_child(player)
    for side in [-1.0, 1.0]:
        player.position.x = 320.0 * side
        enemy.position.x = 20.25 * side
        enemy.memory_timer = 0.0
        enemy.last_ai_decision = ""
        check(not CHOICE.should_return_to_spawn(enemy, player, 300.0), "idle outside target must not interrupt patrol")
        enemy.position.x = 19.75 * side
        check(not CHOICE.should_return_to_spawn(enemy, player, 300.0), "idle remains patrol outside aggro")
        enemy.position.x = 20.25 * side
        enemy.memory_timer = 1.2
        check(CHOICE.should_return_to_spawn(enemy, player, 300.0), "a recent pursuit still returns on leaving the leash")
        enemy.last_ai_decision = "return"
        enemy.position.x = 19.75 * side
        check(CHOICE.should_return_to_spawn(enemy, player, 300.0), "crossing out of aggro must not interrupt an active return")
        enemy.position.x = 0.0
        check(CHOICE.should_return_to_spawn(enemy, player, 300.0), "an out-of-leash target must not restart investigation at home")
        enemy.memory_timer = 0.0
        check(not CHOICE.should_return_to_spawn(enemy, player, 300.0), "expired memory releases the return")
        enemy.memory_timer = 1.2
        player.position.x = 200.0 * side
        check(not CHOICE.should_return_to_spawn(enemy, player, 300.0), "a target re-entering the leash can re-engage")
        enemy.last_ai_decision = ""
        enemy.position.x = 20.25 * side
        player.position.x = 261.0 * side
        check(CHOICE.target_inside_leash(enemy, player), "the existing reachable attack margin remains open")
        check(not CHOICE.should_return_to_spawn(enemy, player, 300.0), "a reachable in-margin target still permits engagement")
        player.position.y = 200.0
        check(not CHOICE.target_inside_leash(enemy, player), "the margin is unavailable outside attack height")
        check(CHOICE.should_return_to_spawn(enemy, player, 300.0), "a recently sighted but unreachable out-of-leash target still disengages")
        player.position.y = 0.0
        enemy.memory_timer = 0.0
        enemy.position.x = 221.0 * side
        check(CHOICE.should_return_to_spawn(enemy, null, 300.0), "physical spill beyond the leash still returns even without memory")
    bank_watch(enemy, player)
    print("UNENGAGED_RETURN checks=%d failures=%d" % [checks, failures])
    quit(1 if failures else 0)



func bank_watch(enemy: TerritoryActor, player: CharacterBody2D) -> void:
    player.position = Vector2(1264, 836)
    enemy.position = Vector2(1100, 840)
    check(not ENGAGE._watch_across_bank(enemy, 1.0 / 60.0, player), "ordinary same-species placement never enters bank guard")
    enemy.ai_profile.merge({"bank_watch_x": 1025.0, "bank_edge_x": 1160.0}, true)
    check(ENGAGE._watch_across_bank(enemy, 1.0 / 60.0, player), "authored patrol yields interior ground when the player is across the bank")
    check(enemy.last_ai_decision == "bank:retreat" and enemy.walk_goal == 1025.0 and enemy.walk_speed == -62.0, "retreat uses the existing motor rather than warping or jumping")
    enemy.position.x = 1055
    check(ENGAGE._watch_across_bank(enemy, 1.0 / 60.0, player) and enemy.last_ai_decision == "bank:retreat" and not enemy.pressure_updated_as_engaged, "crossing an otherwise-eligible vault start keeps retreat priority")
    enemy.position.x = 1025
    check(ENGAGE._watch_across_bank(enemy, 1.0 / 60.0, player) and enemy.last_ai_decision == "bank:watch" and enemy.walk_speed == 0.0 and enemy.faced == 1, "lookout plants once and faces across the gap")
    check(is_equal_approx(enemy.memory_timer, enemy.TARGET_MEMORY_SECONDS) and not enemy.waiting_for_turn and not enemy.alarm_search, "lookout tracks without claiming an attack slot")
    enemy.memory_timer = 0.7
    player.position.y = 690
    check(ENGAGE._watch_across_bank(enemy, 1.0 / 60.0, player, false) and is_equal_approx(enemy.memory_timer, 0.7), "temporary sight loss keeps the lookout without extending memory")
    player.position.y = 836
    player.position.x = 1085
    check(not ENGAGE._watch_across_bank(enemy, 1.0 / 60.0, player), "reachable near bank immediately restores ordinary attack selection")
    player.position.x = 1264
    enemy.ai_profile.bank_watch_x = 1120.0
    check(not ENGAGE._watch_across_bank(enemy, 1.0 / 60.0, player), "an unreachable lookout cannot replace ordinary behavior")
