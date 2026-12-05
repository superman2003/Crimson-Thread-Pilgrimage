extends SceneTree
const EFFECT := preload("res://scripts/player_tool_effect.gd")
const SWEEP := preload("res://scripts/attack_sweep.gd")
var checks := 0
var failures := 0
var stage: Node2D
var shooter: CharacterBody2D
class Target extends Node2D:
    var hits := 0
    var active := true
    var dying := false
    var hp := 100
    var skill_reports: Array[Dictionary] = []
    func get_hurtbox_rect() -> Rect2: return Rect2(global_position - Vector2(10, 10), Vector2(20, 20))
    func world_residency_active() -> bool: return active
    func take_hit(amount: int, _direction: int) -> void:
        hits += 1
        hp -= amount
        if hp <= 0:
            dying = true
    func report_skill_contact(attacker: Node, skill_id: String, cast_serial: int) -> void:
        skill_reports.append({"attacker": attacker, "skill_id": skill_id, "serial": cast_serial})

class TallBossTarget extends Node2D:
    var hits := 0
    var hp := 20
    var dying := false
    func get_hurtbox_rect() -> Rect2:
        # Tall Boss torso centered well above feet (matches boss hurtbox offset ~ -52, h ~ 172).
        return Rect2(global_position + Vector2(-42, -138), Vector2(84, 172))
    func take_hit(amount: int, _direction: int) -> void:
        hits += 1
        hp -= amount
func _initialize() -> void: call_deferred("run")
func check(ok: bool, label: String) -> void:
    checks += 1
    if not ok: failures += 1; push_error(label)
func target(id: String, x: float) -> Target:
    var actor := Target.new(); actor.name = id; actor.position.x = x
    stage.add_child(actor); actor.add_to_group("enemy")
    return actor
func shot(kind: String = "projectile", reach: float = 420.0) -> Node2D:
    var effect := EFFECT.new()
    effect.payload = {"kind": kind, "damage": 2, "duration": 2.0, "range": reach}
    effect.owner_player = shooter
    stage.add_child(effect); effect.set_physics_process(false)
    return effect
func clear() -> void:
    for child in stage.get_children():
        if child != shooter: child.free()
func run() -> void:
    var box := Rect2(90, -10, 20, 20)
    for distance in [120.0, 300.0, 1000.0]:
        check(is_equal_approx(SWEEP.rect_time(Vector2.ZERO, Vector2(distance, 0), box), 90.0 / distance), "exact rectangle entry")
        check(is_equal_approx(SWEEP.rect_time(Vector2(distance, 0), Vector2.ZERO, box), (distance - 110) / distance), "reverse entry")
        check(is_inf(SWEEP.rect_time(Vector2(0, 20), Vector2(distance, 20), box)), "parallel miss")
    check(SWEEP.rect_time(Vector2(100, 0), Vector2(100, 0), box) == 0, "stationary overlap")
    check(is_inf(SWEEP.rect_time(Vector2.ZERO, Vector2.ZERO, box)), "stationary miss")
    check(is_inf(SWEEP.rect_time(Vector2.INF, Vector2.ZERO, box)), "invalid input")
    stage = Node2D.new(); root.add_child(stage)
    shooter = CharacterBody2D.new(); stage.add_child(shooter)
    var far := target("far", 150)
    var near := target("near", 70)
    var effect := shot(); effect._physics_process(0.4)
    check(near.hits == 1 and far.hits == 0, "nearest target wins reverse group order")
    check(is_equal_approx(effect.position.x, 52), "projectile stops at first box entry")
    effect._physics_process(0.4)
    check(near.hits == 1, "retired effect cannot repeat")
    clear()
    near = target("near", 70); far = target("far", 150)
    effect = shot("wave"); effect._physics_process(0.4)
    check(near.hits == 1 and far.hits == 1, "piercing wave crosses both targets once")
    effect._physics_process(0.1)
    check(near.hits == 1 and far.hits == 1, "piercing ledger remains once per target")
    clear()
    near = target("near", 70); far = target("far", 180)
    var wall := StaticBody2D.new(); wall.position.x = 120
    var collider := CollisionShape2D.new(); var shape := RectangleShape2D.new(); shape.size = Vector2(10, 300)
    collider.shape = shape; wall.add_child(collider); stage.add_child(wall)
    await physics_frame; await process_frame
    effect = shot(); effect._physics_process(0.4)
    check(near.hits == 1 and far.hits == 0, "enemy before wall receives single shot")
    effect = shot("wave"); effect._physics_process(0.4)
    check(near.hits == 2 and far.hits == 0 and is_equal_approx(effect.position.x, 115), "piercing wave stops at real terrain")
    clear(); await physics_frame; await process_frame
    far = target("beyond_range", 150)
    effect = shot("projectile", 100); effect._physics_process(1)
    check(far.hits == 0 and is_equal_approx(effect.position.x, 100), "long step cannot hit beyond authored range")
    check(effect.is_queued_for_deletion(), "range exhaustion retires on boundary")
    clear()
    near = target("inactive", 70); near.active = false
    far = target("active", 150)
    effect = shot(); effect._physics_process(0.4)
    check(near.hits == 0 and far.hits == 1, "inactive resident cannot consume a shot")
    clear()
    near = target("dying", 70); near.dying = true
    far = target("active", 150)
    effect = shot(); effect._physics_process(0.4)
    check(near.hits == 0 and far.hits == 1, "dying actor cannot consume a shot")
    clear()
    near = target("above_path", 70); near.position.y = 35
    far = target("on_path", 150)
    effect = shot(); effect._physics_process(0.4)
    check(near.hits == 0 and far.hits == 1, "hurtbox slab rejects off-axis target")
    clear()
    # Hidden/retiring target (is_visible_in_tree == false) cannot consume a shot.
    near = target("hidden_ghost", 70); near.visible = false
    far = target("visible_foe", 150)
    effect = shot(); effect._physics_process(0.4)
    check(near.hits == 0 and far.hits == 1, "invisible staging/retiring enemy cannot consume a shot")
    clear()
    # Lethal skill contact still reports report_skill_contact instead of returning early on dying==true.
    near = target("lethal_target", 70); near.hp = 2
    effect = EFFECT.new()
    effect.payload = {"kind": "projectile", "damage": 2, "duration": 2.0, "range": 420.0, "skill_effect": true, "practice_skill_id": "needle", "practice_cast_serial": 9}
    effect.owner_player = shooter
    stage.add_child(effect); effect.set_physics_process(false)
    effect._physics_process(0.4)
    check(near.dying and near.hp <= 0 and near.skill_reports.size() == 1 and near.skill_reports[0].skill_id == "needle" and near.skill_reports[0].serial == 9,
        "lethal tool/skill hit still invokes report_skill_contact")
    clear()
    # Enemy projectile directional parry (upslash & downslash), lifetime extension (+1.2s),
    # feedback/VFX on real Player, and reflected shot hitting Boss torso via get_hurtbox_rect().
    var real_player: CharacterBody2D = load("res://scenes/Player.tscn").instantiate()
    stage.add_child(real_player)
    real_player.set_physics_process(false)
    real_player.feel = null
    real_player.global_position = Vector2(300, 300)
    real_player.facing = 1
    real_player._start_attack(&"attack_1", false, Vector2.UP)
    real_player._update_attack(real_player.attack_windup + 0.01)
    var spore: Node2D = preload("res://scripts/enemy_attack_effect.gd").new()
    spore.effect_kind = "projectile"
    spore.position = real_player.global_position + Vector2(0, -105)
    spore.velocity = Vector2(0, 220)
    spore.gravity = 400.0
    spore.age = 2.4
    spore.duration = 2.5
    spore.set_meta("blockable", true)
    stage.add_child(spore)
    spore.set_physics_process(false)
    spore._physics_process(0.01)
    check(spore.reflected and spore.velocity.y <= -250.0 and spore.duration >= spore.age + 1.19 and spore.gravity == 0.0,
        "upslash deflects overhead spore upward and extends lifetime by 1.2s")
    check(stage.get_node_or_null("HitConfirmVfx") != null, "projectile deflection spawns flash contact VFX")
    spore.cancel()
    real_player._start_attack(&"attack_1", false, Vector2.DOWN)
    real_player._update_attack(real_player.attack_windup + 0.01)
    var lower_seed: Node2D = preload("res://scripts/enemy_attack_effect.gd").new()
    lower_seed.effect_kind = "projectile"
    lower_seed.position = real_player.global_position + Vector2(0, 5)
    lower_seed.velocity = Vector2(0, -200)
    lower_seed.duration = 0.5
    lower_seed.age = 0.45
    lower_seed.set_meta("blockable", true)
    stage.add_child(lower_seed)
    lower_seed.set_physics_process(false)
    lower_seed._physics_process(0.01)
    check(lower_seed.reflected and lower_seed.velocity.y >= 250.0 and lower_seed.duration >= lower_seed.age + 1.19,
        "downslash deflects lower seed downward and extends lifetime by 1.2s")
    lower_seed.cancel()
    var boss_target := TallBossTarget.new()
    boss_target.position = Vector2(520, 300)
    stage.add_child(boss_target)
    boss_target.add_to_group("enemy")
    var returned: Node2D = preload("res://scripts/enemy_attack_effect.gd").new()
    returned.effect_kind = "projectile"
    returned.position = Vector2(460, 200)
    returned.velocity = Vector2(400, 0)
    returned.reflected = true
    stage.add_child(returned)
    returned.set_physics_process(false)
    returned._physics_process(0.2)
    check(boss_target.hits == 1 and returned.cancelled,
        "reflected projectile hits tall Boss torso via get_hurtbox_rect instead of missing above feet")
    preload("res://scripts/audio_retirement.gd").retire_tree(stage)
    clear(); stage.free()
    await process_frame
    preload("res://scripts/audio_director.gd")._stream_cache.clear()
    print("PLAYER_PROJECTILE_CONTACT checks=%d failures=%d" % [checks, failures])
    quit(0 if failures == 0 else 1)
