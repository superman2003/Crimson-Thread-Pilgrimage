extends SceneTree
## Aggregator for enemy attack motion validation sub-modules.
const TRAVEL_CHECKS := preload("res://scripts/enemy_attack_motion_travel_checks.gd")
const VAULT_CHECKS := preload("res://scripts/enemy_attack_motion_vault_checks.gd")
const FLIGHT_BOSS_CHECKS := preload("res://scripts/enemy_attack_motion_flight_boss_checks.gd")
const PHYSICS_REGRESSIONS := preload("res://scripts/enemy_attack_motion_physics_checks.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")

var checks := 0
var failures := 0


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)


func run() -> void:
	await TRAVEL_CHECKS.run(self)
	await VAULT_CHECKS.run(self)
	await FLIGHT_BOSS_CHECKS.run(self)
	await PHYSICS_REGRESSIONS.run(self)
	RETIRE.retire_tree(root)
	preload("res://scripts/audio_director.gd")._stream_cache.clear()
	await process_frame
	await process_frame
	check(await RETIRE.drain(self), "enemy attack motion fixtures retire native audio cleanly")
	print("ENEMY_ATTACK_MOTION checks=%d failures=%d" % [checks, failures])
	quit(0 if failures == 0 else 1)
