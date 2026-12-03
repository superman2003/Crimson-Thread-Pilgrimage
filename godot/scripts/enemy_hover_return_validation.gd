extends SceneTree
const CHOICE := preload("res://scripts/enemy_attack_choice.gd")
var checks := 0
var failures := 0
class ReturnActor extends Node2D:
    var kind := "isotope_lumen"
    var locomotion := "flight"
    var spawn_position := Vector2(2100.0, 2190.0)
    var ground_motion_planning := false
    var direction := -1
    var flip_writes := 0
    var animation := ""
    func _set_enemy_animation(value: String) -> void: animation = value
    func _set_sprite_flip(_value: bool) -> void: flip_writes += 1
    func _movement_speed() -> float: return 62.0
    func _clamp_movement_bounds() -> void: pass
    func walk_horizontally(speed: float, delay: float, _goal: float) -> void: position.x += speed * delay
func _initialize() -> void: call_deferred("run")
func check(ok: bool, message: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        push_error(message)
func check_greenhouse_mote_runtime_hover() -> void:
    const ENEMY := preload("res://scripts/enemy_actor.gd")
    const CHAPTER := "res://data/demo_ch04_broken_string_greenhouse.json"
    const DT := 1.0 / 60.0
    var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CHAPTER))
    var placement: Dictionary = {}
    for spawn: Dictionary in data.get("enemy_spawns", []):
        if spawn.get("id") == "E05" and spawn.get("kind") == "thorn_bloom_mote":
            placement = spawn
            break
    check(not placement.is_empty(), "greenhouse E05 uses the authored flight profile")
    if placement.is_empty():
        return
    var host := Node2D.new()
    root.add_child(host)
    var enemy := ENEMY.new()
    enemy.configure(placement, "")
    enemy.position = Vector2(float(placement.position[0]), float(placement.position[1]))
    host.add_child(enemy)
    enemy.set_physics_process(false)
    for side in [-1, 1]:
        enemy.direction = -side
        enemy.global_position = enemy.spawn_position + Vector2(4.8 * side, 18.0)
        var min_y := INF
        var max_y := -INF
        var max_vertical_step := 0.0
        for frame in 100:
            var before_y := enemy.global_position.y
            enemy._return_to_spawn(DT)
            enemy._update_locomotion(DT, null)
            max_vertical_step = maxf(max_vertical_step, absf(enemy.global_position.y - before_y))
            if frame >= 12:
                min_y = minf(min_y, enemy.global_position.y)
                max_y = maxf(max_y, enemy.global_position.y)
        check(is_equal_approx(enemy.global_position.x, enemy.spawn_position.x) and enemy.direction == -side,
            "greenhouse E05 reaches home while retaining its arrival direction (%d)" % side)
        check(max_vertical_step <= 85.0 * DT + 0.002 and max_y - min_y >= 8.0,
            "greenhouse E05 still floats smoothly after settling at home (%d)" % side)
    host.free()


func run() -> void:
    var actor := ReturnActor.new()
    root.add_child(actor)
    const STEP := 1.0/60.0
    var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/original_creature_combat.json"))
    var tested := 0
    for kind: String in catalog:
        if catalog[kind].get("locomotion", "") != "flight":
            continue
        tested += 1
        actor.kind = kind
        for side in [-1, 1]:
            actor.position = actor.spawn_position + Vector2(float(side) * 4.8, 18.0)
            actor.direction = -side
            actor.flip_writes = 0
            var before := actor.position
            CHOICE.return_to_spawn(actor, STEP)
            check(absf(actor.position.x - before.x) <= 62.0 * STEP + 0.001, "arrival travels at most one normal movement step")
            check(is_equal_approx(actor.position.y, before.y), "arrival leaves altitude alone")
            check(actor.direction == -side and actor.flip_writes == 0, "arrival preserves facing")
            for frame in 12:
                CHOICE.return_to_spawn(actor, STEP)
            check(is_equal_approx(actor.position.x, actor.spawn_position.x), "arrival reaches home without overshoot")
            check(is_equal_approx(actor.position.y, before.y) and actor.flip_writes == 0 and actor.animation == "idle", "repeated arrivals preserve hover state")
    check(tested > 1, "return arrival covers the authored flying catalog")
    actor.position = actor.spawn_position + Vector2(20.0, -13.0)
    var outside := actor.position
    CHOICE.return_to_spawn(actor, STEP)
    check(is_equal_approx(actor.position.x, outside.x - 62.0 * STEP) and is_equal_approx(actor.position.y, outside.y), "outside arrival band still moves normally")
    actor.locomotion = "ground"
    actor.kind = "page_duelist"
    actor.position = actor.spawn_position + Vector2(3.0, 2.0)
    CHOICE.return_to_spawn(actor, STEP)
    check(actor.position == actor.spawn_position and actor.direction == 1, "unrelated ground return stays unchanged")
    check_greenhouse_mote_runtime_hover()
    print("HOVER_RETURN checks=%d failures=%d" % [checks, failures])
    quit(1 if failures else 0)
