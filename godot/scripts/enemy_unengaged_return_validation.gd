extends SceneTree

const CHOICE := preload("res://scripts/enemy_attack_choice.gd")
var failures := 0
var checks := 0

class TerritoryActor extends Node2D:
    var is_boss := false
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
    print("UNENGAGED_RETURN checks=%d failures=%d" % [checks, failures])
    quit(1 if failures else 0)
