extends "res://addons/beehave/nodes/leaves/condition.gd"
## Conditions are evaluated at branch entry, never in the middle of a strike.
var intent := ""
var when_gate := "always"
var required_phase := 1

func tick(actor: Node, _blackboard: Blackboard) -> int:
    if int(actor.battle_phase) < required_phase:
        return FAILURE
    return SUCCESS if actor.boss_brain.intent_allowed(intent) else FAILURE
