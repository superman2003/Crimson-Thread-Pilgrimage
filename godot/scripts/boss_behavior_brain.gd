extends Node
## Beehave owns tactical sequences. EnemyActor retains movement/hit execution.
const TREE = preload("res://scripts/boss_behavior_tree.gd")
const ACTION = preload("res://scripts/boss_behavior_action.gd")
const CONDITION = preload("res://scripts/boss_behavior_condition.gd")
const SELECTOR = preload("res://addons/beehave/nodes/composites/selector.gd")
const SEQUENCE = preload("res://addons/beehave/nodes/composites/sequence.gd")
const SWEEP = preload("res://scripts/enemy_motion_sweep.gd")
const CATALOG_PATH = "res://data/boss_behavior_trees.json"
const PHASE_TWO_REACTION_BOSSES := ["broken_string_gardener", "silent_crown_core"]
const PHASE_TWO_REACTION_MULT := 0.85
static var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CATALOG_PATH))
var actor: Area2D
var target: CharacterBody2D
var tree: BeehaveTree
var kit: Dictionary
var clock := 0.0
var samples: Array[Dictionary] = []
var sensed: Dictionary = {}
var history: Array[String] = []
var neglected: Dictionary = {}
var intent := "observe"
var branch_count := 0
var attack_count := 0
# Encounter history survives tactical resets (losing sight, distance, phase transition).
var committed_phases: Dictionary = {}
var last_branch := ""

func setup(owner_actor: Area2D) -> void:
    committed_phases.clear()
    actor = owner_actor
    kit = catalog.bosses[actor.kind]
    tree = TREE.new()
    tree.name = "BeehaveBossDecision"
    tree.actor = actor
    tree.process_thread = BeehaveTree.ProcessThread.MANUAL
    var root := SELECTOR.new()
    root.name = "ChooseTacticalSequence"
    for branch: Dictionary in kit.branches:
        var sequence := SEQUENCE.new()
        sequence.name = String(branch.id).to_pascal_case()
        var gate := CONDITION.new()
        gate.name = "Observe" + sequence.name
        gate.intent = branch.id
        gate.when_gate = String(branch.get("when", "always"))
        gate.required_phase = int(branch.get("phase", 1))
        sequence.add_child(gate)
        for index in branch.steps.size():
            var step: Dictionary = branch.steps[index]
            var action := ACTION.new()
            action.task = step.get("task", "attack")
            action.specification = step
            action.name = str(index + 1) + action.task.to_pascal_case()
            sequence.add_child(action)
        root.add_child(sequence)
    tree.add_child(root)
    add_child(tree)

var _tick_los_frame := -1
var _tick_has_los := false
var _tick_eval_frame := -1
var _tick_eval_phase := -1
var _tick_eval_target_id := 0
var _tick_eligible: Array[Dictionary] = []
var _tick_overdue := ""

func _player_is_air_healing(player: CharacterBody2D) -> bool:
    if player == null or not is_instance_valid(player):
        return false
    var raw_heal: Variant = player.get("heal_timer")
    var healing: bool = ((raw_heal is float or raw_heal is int) and float(raw_heal) > 0.0) or actor.last_player_command in ["heal", "air_heal"]
    if not healing:
        return false
    if player.global_position.y < actor.global_position.y - 24.0:
        return true
    if player.has_method("_heal_airborne") and player.has_method("is_on_floor") and not player.is_on_floor():
        return true
    return false

func observe(delta: float, player: CharacterBody2D) -> void:
    target = player
    clock += delta
    var frame := Engine.get_physics_frames()
    var has_los: bool = player != null and bool(actor._has_line_of_sight(player))
    _tick_los_frame = frame
    _tick_has_los = has_los
    _tick_eval_frame = -1
    if not has_los:
        samples.clear()
        sensed.clear()
        return
    # Only public, visible character actions; no pending inputs or future paths.
    samples.append({"at": clock, "position": player.global_position,
        "action": actor.last_player_command,
        "air_heal": _player_is_air_healing(player)})
    var latency := effective_reaction_seconds()
    while not samples.is_empty() and clock - float(samples[0].at) >= latency:
        sensed = samples.pop_front()
    tree.blackboard.set_value("observation", sensed.duplicate())


func effective_reaction_seconds() -> float:
    var base := float(kit.get("reaction_seconds", .18))
    if actor != null and actor.is_boss and actor.battle_phase >= 2 and actor.kind in PHASE_TWO_REACTION_BOSSES:
        return base * PHASE_TWO_REACTION_MULT
    return base

func step(delta: float, player: CharacterBody2D) -> void:
    target = player
    if actor.ai_commands.is_empty():
        reset_plan(false)
        return
    if sensed.is_empty():
        actor._set_enemy_animation("ready_guard")
        return
    if tree.status != BeehaveNode.RUNNING and _needs_approach_for_phase_opener():
        if delta <= 0.0:
            actor._face_target(target)
            return
        var before_x: float = actor.global_position.x
        perform_stance("approach", delta)
        if absf(actor.global_position.x - before_x) > 0.01:
            return
    tree.blackboard.set_value("delta", delta)
    tree.blackboard.set_value("phase", actor.battle_phase)
    tree.blackboard.set_value("intent", intent)
    tree.tick()

func reset_encounter() -> void:
    committed_phases.clear()
    reset_plan()

func reset_plan(clear_memory: bool = true) -> void:
    if tree != null:
        tree.interrupt()
        tree.status = -1
        tree.last_tick = -1
    intent = "observe"
    _tick_los_frame = -1
    _tick_eval_frame = -1
    if clear_memory:
        samples.clear()
        sensed.clear()
        history.clear()
        neglected.clear()
        clock = 0.0
        attack_count = 0
        branch_count = 0
        last_branch = ""

func distance_seen() -> float:
    return absf(Vector2(sensed.get("position", actor.global_position)).x - actor.global_position.x)

func _sensed_air_heal() -> bool:
    if sensed.is_empty():
        return false
    var action := String(sensed.get("action", "none"))
    if action == "air_heal" or bool(sensed.get("air_heal", false)):
        return true
    if action == "heal" and actor != null:
        var seen_pos := Vector2(sensed.get("position", actor.global_position))
        if seen_pos.y < actor.global_position.y - 24.0:
            return true
    return false

func can_chain_cancel_recover() -> bool:
    if tree == null or actor == null or actor.ai_commands.is_empty() or sensed.is_empty():
        return false
    if actor.state != "recover" or not bool(actor.attack_recovery) or float(actor.trip_timer) > 0.0:
        return false
    var running_leaf: Variant = tree.blackboard.get_value("running_action", null, str(actor.get_instance_id()))
    if not (running_leaf is Node) or not is_instance_valid(running_leaf):
        return false
    if String(running_leaf.get("task")) != "attack" or not bool(running_leaf.get("started")):
        return false
    if int(running_leaf.get("serial")) != int(actor.attack_execution_serial):
        return false
    var spec: Variant = running_leaf.get("specification")
    if not (spec is Dictionary):
        return false
    var ratio := float((spec as Dictionary).get("chain_cancel_ratio", 0.0))
    if not is_finite(ratio) or ratio <= 0.0 or ratio >= 1.0:
        return false
    var full_recover := maxf(0.001, float(actor.active_attack.get("recover", 0.42)))
    var recover_elapsed := full_recover - float(actor.state_timer)
    return recover_elapsed + 0.0001 >= full_recover * ratio

func response_matches(response: String) -> bool:
    var action := String(sensed.get("action", "none"))
    var air_heal_now := _sensed_air_heal()
    match response:
        "approach": return distance_seen() < float(kit.get("close_range", 220))
        "retreat": return distance_seen() > float(kit.get("close_range", 220))
        "air_heal": return air_heal_now
        "airborne": return air_heal_now or action in ["jump", "fall", "slash_up", "slash_down", "falling_attack", "air_heal"]
        "committed": return air_heal_now or action in ["slash_forward", "slash_up", "slash_down", "skill", "hook", "heal", "air_heal"]
        "grounded": return not air_heal_now and action not in ["jump", "fall", "slash_up", "slash_down", "falling_attack", "air_heal"]
    return false

func _phase_opener_moves(phase: int) -> Array[String]:
    var moves: Array[String] = []
    for item: Dictionary in kit.branches:
        if bool(item.get("first_attack_in_phase", false)) and int(item.get("phase", 1)) == phase:
            for move_id in item.get("opening", []):
                moves.append(String(move_id))
    return moves

func _is_phase_opener_branch(branch_id: String) -> bool:
    for item: Dictionary in kit.branches:
        if String(item.get("id", "")) == branch_id:
            return bool(item.get("first_attack_in_phase", false)) and int(item.get("phase", 1)) == actor.battle_phase
    return false

func _needs_approach_for_phase_opener() -> bool:
    if target == null or sensed.is_empty() or committed_phases.has(actor.battle_phase):
        return false
    var opener_moves := _phase_opener_moves(actor.battle_phase)
    if opener_moves.is_empty():
        return false
    var eligible := eligible_commands()
    for command: Dictionary in eligible:
        var cid := String(command.get("id", ""))
        if cid in opener_moves:
            return false
        if String(command.get("type", "")) in ["lunge", "blink", "vault"]:
            return false
    var seen: Vector2 = sensed.position
    var dx := maxf(absf(seen.x - actor.global_position.x), absf(target.global_position.x - actor.global_position.x))
    var dy := absf(target.global_position.y - actor.global_position.y)
    var has_los: bool = _tick_has_los if _tick_los_frame == Engine.get_physics_frames() else bool(actor._has_line_of_sight(target))
    if not has_los:
        return false
    for command: Dictionary in actor.ai_commands:
        var cid := String(command.get("id", ""))
        if cid not in opener_moves:
            continue
        if int(command.get("phase", 1)) > actor.battle_phase:
            continue
        if float(actor.cooldowns.get(cid, 0.0)) > 0.0:
            continue
        if dy <= actor._command_vertical_tolerance(command) and dx > float(command.get("range", 70.0)):
            return true
    return false

func intent_allowed(id: String) -> bool:
    if sensed.is_empty() or target == null:
        return false
    var branch: Dictionary = {}
    for item: Dictionary in kit.branches:
        if item.id == id:
            branch = item
            break
    var gate := String(branch.get("when", "always"))
    var branch_phase := int(branch.get("phase", 1))
    if branch_phase > actor.battle_phase:
        return false
    # Authored phase openers use ordinary reach/cooldown checks, but stay
    # unconsumed until the signature opening move actually executes.
    var phase_opener := bool(branch.get("first_attack_in_phase", false))
    if phase_opener and (branch_phase != actor.battle_phase or committed_phases.has(branch_phase)):
        return false
    var allowed := gate == "always" or response_matches(gate)
    # A neglected *eligible* action takes precedence over ordinary branches,
    # without delaying an uncommitted phase-opening signature move.
    var overdue := overdue_command()
    if not overdue.is_empty() and not phase_opener:
        allowed = overdue in branch.get("opening", [])
    if not allowed:
        return false
    var available := select_command(branch.get("opening", []), phase_opener)
    if available.is_empty() and (gate != "always" or phase_opener):
        return false
    intent = id
    last_branch = id
    branch_count += 1
    actor.boss_tactic = id
    tree.blackboard.set_value("intent", id)
    return true

func _ensure_tick_cache() -> void:
    var frame := Engine.get_physics_frames()
    var target_id := target.get_instance_id() if target != null and is_instance_valid(target) else 0
    if _tick_eval_frame == frame and _tick_eval_phase == actor.battle_phase and _tick_eval_target_id == target_id:
        return
    _tick_eval_frame = frame
    _tick_eval_phase = actor.battle_phase
    _tick_eval_target_id = target_id
    var result: Array[Dictionary] = []
    var has_los: bool = _tick_has_los if _tick_los_frame == frame else (target != null and bool(actor._has_line_of_sight(target)))
    if target != null and not sensed.is_empty() and has_los:
        var seen: Vector2 = sensed.position
        var dx := absf(seen.x - actor.global_position.x)
        var dy := absf(seen.y - actor.global_position.y)
        for command: Dictionary in actor.ai_commands:
            if int(command.get("phase", 1)) > actor.battle_phase:
                continue
            if float(actor.cooldowns.get(command.id, 0.0)) > 0.0:
                continue
            if dx < float(command.get("min_range", 0)) or dx > float(command.get("range", 70)) or dy > actor._command_vertical_tolerance(command):
                continue
            # Revalidate current geometry too; delayed memory cannot force a whiff
            # from outside the move's authored targeting envelope.
            if actor._attack_can_reach_target(command, target):
                result.append(command)
        if history.size() >= 2 and history[-1] == history[-2] and result.size() > 1:
            result = result.filter(func(c: Dictionary) -> bool: return c.id != history[-1])
    _tick_eligible = result
    var best := ""
    var age := 3
    for command: Dictionary in result:
        var count := int(neglected.get(command.id, 0))
        if count > age:
            age = count
            best = command.id
    _tick_overdue = best

func eligible_commands() -> Array[Dictionary]:
    _ensure_tick_cache()
    return _tick_eligible

func overdue_command() -> String:
    _ensure_tick_cache()
    return _tick_overdue

func select_command(preferences: Array, ignore_overdue: bool = false) -> Dictionary:
    _ensure_tick_cache()
    var eligible := _tick_eligible
    var overdue := _tick_overdue
    var bypass_overdue := ignore_overdue or (_is_phase_opener_branch(intent) and not committed_phases.has(actor.battle_phase))
    if not bypass_overdue and not overdue.is_empty() and overdue not in preferences:
        return {}
    if not bypass_overdue and not overdue.is_empty():
        for command: Dictionary in eligible:
            if command.id == overdue:
                return command
    for id in preferences:
        for command: Dictionary in eligible:
            if command.id == id:
                return command
    return {}

func record_attack(command: Dictionary) -> void:
    var eligible := eligible_commands()
    for other: Dictionary in eligible:
        neglected[other.id] = 0 if other.id == command.id else int(neglected.get(other.id, 0)) + 1
    history.append(command.id)
    while history.size() > 12:
        history.pop_front()
    var opener_moves := _phase_opener_moves(actor.battle_phase)
    if opener_moves.is_empty() or String(command.get("id", "")) in opener_moves:
        committed_phases[actor.battle_phase] = true
    attack_count += 1
    _tick_eval_frame = -1
    tree.blackboard.set_value("attack_history", history.duplicate())
    tree.blackboard.set_value("neglected", neglected.duplicate())

func perform_stance(task: String, delta: float) -> void:
    actor.last_ai_decision = "beehave:" + intent + ":" + task
    if target == null:
        return
    actor._face_target(target)
    var seen_x := Vector2(sensed.get("position", target.global_position)).x
    var dx := seen_x - actor.global_position.x
    var movement := 0.0
    if task == "backstep" and absf(dx) < float(kit.get("close_range", 220)) * 1.3:
        movement = -signf(dx)
    elif task == "approach" and absf(dx) > float(kit.get("approach_range", 165)):
        movement = signf(dx)
    var previous := actor.global_position
    var desired := previous + Vector2(movement * actor._movement_speed() * delta, 0)
    # Face the opponent during backsteps. At walls hold guard rather than
    # flipping every tick or teleporting to the opposite side of the player.
    actor.global_position = SWEEP.constrain(actor, previous, desired)
    actor._clamp_movement_bounds()
    var moved := absf(actor.global_position.x - previous.x) > .01
    var animation := "backstep" if task == "backstep" and moved else "walk" if moved else "ready_settle" if task == "settle" else "ready_guard"
    actor._set_enemy_animation(animation)

func debug_state() -> Dictionary:
    return {"framework": "Beehave 2.9.3", "intent": intent, "reaction_seconds": kit.get("reaction_seconds", .18),
        "observation": sensed.duplicate(), "history": history.duplicate(), "neglected": neglected.duplicate(),
        "branch_count": branch_count, "attack_count": attack_count}
