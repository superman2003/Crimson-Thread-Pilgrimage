extends "res://addons/beehave/nodes/leaves/action.gd"
## Owns a complete authored action, including its punishable recovery.
var task := "attack"
var specification: Dictionary = {}
var started := false
var serial := -1
var elapsed := 0.0

func before_run(_actor: Node, _blackboard: Blackboard) -> void:
    started = false
    serial = -1
    elapsed = 0.0

func tick(actor: Node, blackboard: Blackboard) -> int:
    var brain: Node = actor.boss_brain
    if task == "attack":
        if started:
            if actor.attack_execution_serial != serial:
                return FAILURE
            if actor.attack_completed_serial == serial:
                return SUCCESS
            var raw_cancel_ratio := float(specification.get("chain_cancel_ratio", 0.0))
            if is_finite(raw_cancel_ratio) and raw_cancel_ratio > 0.0 and raw_cancel_ratio < 1.0 \
                    and actor.state == "recover" and bool(actor.attack_recovery) and float(actor.trip_timer) <= 0.0:
                var full_recover := maxf(0.001, float(actor.active_attack.get("recover", 0.42)))
                var recover_elapsed := full_recover - float(actor.state_timer)
                if recover_elapsed + 0.0001 >= full_recover * raw_cancel_ratio:
                    actor.completed_attack_count += 1
                    actor.attack_completed_serial = serial
                    actor.attack_recovery = false
                    actor.recovery_velocity_x = 0.0
                    actor.active_attack = {}
                    actor.pose_loop_role = ""
                    actor.windup_elapsed = INF
                    actor.state = "patrol"
                    actor.state_timer = 0.0
                    return SUCCESS
            return RUNNING if actor._is_attack_state() else FAILURE
        if specification.has("response") and not brain.response_matches(specification.response):
            return SUCCESS # Optional follow-up; the opponent did not take the bait.
        var is_chain_followup: bool = get_parent() != null and get_index() > 1
        var command: Dictionary = brain.select_command(specification.get("moves", []), is_chain_followup)
        if command.is_empty():
            return SUCCESS if specification.get("optional", false) else FAILURE
        brain.record_attack(command)
        actor._face_target(brain.target)
        actor._begin_attack(command)
        serial = actor.attack_execution_serial
        started = actor.state == "windup"
        return RUNNING if started else FAILURE
    elapsed += float(blackboard.get_value("delta", 0.0))
    brain.perform_stance(task, float(blackboard.get_value("delta", 0.0)))
    var stance_duration := float(specification.get("duration", .3))
    if actor.is_boss and actor.battle_phase >= 2 and task in ["guard", "approach", "backstep", "settle"]:
        stance_duration *= 0.78
    if not started:
        started = true
        var animation := String(actor.animated_sprite.animation) if actor.animated_sprite != null else ""
        if animation in ["backstep", "ready_guard", "ready_settle"]:
            actor._set_enemy_animation(animation, true)
            actor._fit_animation_duration(stance_duration)
    return SUCCESS if elapsed >= stance_duration else RUNNING

func interrupt(_actor: Node, _blackboard: Blackboard) -> void:
    started = false
    serial = -1
