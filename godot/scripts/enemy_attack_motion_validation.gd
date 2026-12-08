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
	_check_kneeling_crossbow_release_wound()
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


func _check_kneeling_crossbow_release_wound() -> void:
	var stage := FIXTURES.MotionStage.new()
	root.add_child(stage)
	var target := FIXTURES.PaidTarget.new()
	stage.add_child(target)
	var crossbow := FIXTURES.Enemy.new()
	crossbow.configure({"id": "E08", "kind": "kneeling_crossbowman"}, "")
	stage.add_child(crossbow)
	crossbow.attack_direction = 1
	crossbow.attack_target = Vector2(215, -48)
	var burst: Dictionary = {}
	var low: Dictionary = {}
	for command: Dictionary in crossbow.ai_commands:
		if command.id == "crossbow_burst": burst = command
		if command.id == "crossbow_low": low = command

	crossbow._spawn_command_effects(burst, false)
	var bolts := crossbow.owned_attack_effects.duplicate()
	check(bolts.size() == 3, "lock-on burst still launches three bolts")
	if bolts.size() == 3:
		check(bolts[0].velocity != bolts[1].velocity, "lock-on burst preserves its narrow spread")
		target.reject_next = true
		bolts[0]._apply_player_contact(target, bolts[0].position)
		bolts[1]._apply_player_contact(target, bolts[1].position)
		check(target.hp == 19, "initial rejected bolt does not consume lock-on burst's wound")
		bolts[2]._apply_player_contact(target, bolts[2].position)
		check(target.hp == 19 and not bolts[2].hit_player, "E08 sibling bolt does not re-wound after the first accepted hit")

	crossbow._spawn_command_effects(burst, false)
	var later := crossbow.owned_attack_effects.slice(bolts.size())
	check(later.size() == 3, "a later lock-on burst still launches three bolts")
	if later.size() == 3:
		var hp_before := target.hp
		later[0]._apply_player_contact(target, later[0].position)
		check(target.hp == hp_before - 1, "a later lock-on burst can deal its own wound")

	var count_before := crossbow.owned_attack_effects.size()
	crossbow._spawn_command_effects(low, false)
	var heavy := crossbow.owned_attack_effects.slice(count_before)
	check(heavy.size() == 1, "independent floor-level heavy bolt is unchanged")
	if heavy.size() == 1:
		var hp_before := target.hp
		heavy[0]._apply_player_contact(target, heavy[0].position)
		check(target.hp == hp_before - 1, "floor-level heavy bolt can still deal its own wound")
	stage.queue_free()
