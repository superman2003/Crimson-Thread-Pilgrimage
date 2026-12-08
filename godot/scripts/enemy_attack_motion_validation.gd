extends SceneTree
## Aggregator for enemy attack motion validation sub-modules.
const TRAVEL_CHECKS := preload("res://scripts/enemy_attack_motion_travel_checks.gd")
const VAULT_CHECKS := preload("res://scripts/enemy_attack_motion_vault_checks.gd")
const FLIGHT_BOSS_CHECKS := preload("res://scripts/enemy_attack_motion_flight_boss_checks.gd")
const PHYSICS_REGRESSIONS := preload("res://scripts/enemy_attack_motion_physics_checks.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")
const FIXTURES := preload("res://scripts/enemy_attack_motion_fixture.gd")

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
	_check_phase_censor_fan_receipt()
	RETIRE.retire_tree(root)
	preload("res://scripts/audio_director.gd")._stream_cache.clear()
	await process_frame
	await process_frame
	check(await RETIRE.drain(self), "enemy attack motion fixtures retire native audio cleanly")
	print("ENEMY_ATTACK_MOTION checks=%d failures=%d" % [checks, failures])
	quit(0 if failures == 0 else 1)

func _check_phase_censor_fan_receipt() -> void:
	var stage := FIXTURES.MotionStage.new()
	root.add_child(stage)
	var target := FIXTURES.PaidTarget.new()
	stage.add_child(target)
	var censor := FIXTURES.Enemy.new()
	censor.configure({"id": "censor_fan_receipt", "kind": "phase_censor", "hp": 10}, "")
	stage.add_child(censor)
	censor.attack_direction = 1
	censor.attack_target = Vector2(215, -48)
	var fan_cmd: Dictionary = {}
	var blink_cmd: Dictionary = {}
	for command: Dictionary in censor.ai_commands:
		if command.id == "censor_fan":fan_cmd = command
		if command.id == "censor_blink":blink_cmd = command
	censor._spawn_command_effects(fan_cmd, false)
	var first := censor.owned_attack_effects.duplicate()
	check(first.size() == 3, "phase censor keeps all three shots")
	if first.size() == 3:
		check(first[0].velocity != first[1].velocity, "phase censor retains the aimed spread")
		target.reject_next = true
		first[0]._apply_player_contact(target, first[0].position)
		first[1]._apply_player_contact(target, first[1].position)
		check(target.hp == 19, "a rejected shot does not spend the phase censor wound")
		first[2]._apply_player_contact(target, first[2].position)
		check(target.hp == 19 and not first[2].hit_player, "a phase censor fan sibling cannot deal a second wound")
		censor._spawn_command_effects(fan_cmd, false)
		var second := censor.owned_attack_effects.slice(first.size())
		check(second.size() == 3, "a separate phase censor cast emits another spread")
		if second.size() == 3:
			var hp_before_second := target.hp
			second[0]._apply_player_contact(target, second[0].position)
			check(target.hp == hp_before_second - 1, "a new phase censor fan pays a new wound")
		var before_blink := target.hp
		var prior_count := censor.owned_attack_effects.size()
		censor._spawn_command_effects(blink_cmd, false)
		var after_blink := censor.owned_attack_effects.slice(prior_count)
		check(after_blink.size() == 1, "independent phase censor blink still emits one shot")
		if after_blink.size() == 1:
			after_blink[0]._apply_player_contact(target, after_blink[0].position)
			check(target.hp == before_blink - 1, "the independent blink still deals damage")
	stage.queue_free()
