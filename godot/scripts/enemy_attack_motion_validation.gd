extends SceneTree
var checks := 0
var failures := 0
class PaidTarget extends CharacterBody2D:
    var hp := 20
    var ui_input_locked := false
    var reject_next := false
    func take_damage(amount: int, _point: Vector2, _blockable: bool) -> bool:
        if reject_next:
            reject_next = false
            return false
        hp -= amount
        return true

class Target extends CharacterBody2D:
    var hits := 0
    var ui_input_locked := false
    func take_damage(_amount: int, _point: Vector2, _blockable: bool) -> void: hits += 1
class MotionStage extends Node2D:
    var chapter_terrain: Node = null
class Enemy extends "res://scripts/enemy_actor.gd":
    func _ready() -> void: set_physics_process(false)
    func _pose_sprite(_pose: String, _command: Dictionary = {}) -> void: pass
    func _advance_pose_loop() -> void: pass
    func _clear_telegraph() -> void: pass
func _initialize() -> void: call_deferred("run")
func check(ok: bool, label: String) -> void:
    checks += 1
    if not ok: failures += 1; push_error(label)
func enemy(stage: Node, kind: String) -> Enemy:
    var node := Enemy.new(); stage.add_child(node)
    node.state = "active"; node.state_timer = 1.0; node.hurtbox_size = Vector2(20, 40); node.hurtbox_offset = Vector2(0, -20)
    node.active_attack = {"type": kind, "active": 1.0, "damage": 1, "lunge_speed": 1000, "hit_width": 40, "hit_height": 60, "offset": 0}
    node.attack_target = Vector2(300, 0)
    return node
func run() -> void:
    var stage := Node2D.new(); root.add_child(stage)
    var target := Target.new(); stage.add_child(target); target.position = Vector2(150, 0); target.add_to_group("player")
    var player_shape := CollisionShape2D.new()
    var player_box := RectangleShape2D.new(); player_box.size = Vector2(28, 64)
    player_shape.shape = player_box; target.add_child(player_shape)
    for kind in ["lunge", "dive", "combo"]:
        var node := enemy(stage, kind); target.hits = 0; node._update_active(0.7)
        check(target.hits == 1, kind + " sweeps target between endpoints")
        node._update_active(0.1)
        check(target.hits == 1, kind + " retains single accepted contact")
        node.free()
    target.position = Vector2(45, 0)
    target.hits = 0
    var through_player := enemy(stage, "lunge"); through_player._update_active(0.7)
    check(through_player.position.x > 80 and target.hits == 1,
        "the player is a valid attack target, not a terrain obstacle to enemy movement")
    through_player.free()
    target.position = Vector2(150, 0)
    var node := enemy(stage, "lunge"); node.state_timer = 0.1; node._update_active(1)
    check(is_equal_approx(node.position.x, 100), "movement cannot borrow recovery duration")
    node.free()
    var wall := StaticBody2D.new(); wall.position = Vector2(100, -60)
    var collider := CollisionShape2D.new(); var shape := RectangleShape2D.new(); shape.size = Vector2(10, 240)
    collider.shape = shape; wall.add_child(collider); stage.add_child(wall)
    await physics_frame; await process_frame
    for kind in ["lunge", "dive", "combo"]:
        node = enemy(stage, kind); target.hits = 0; node._update_active(0.7)
        check(node.position.x < 86 and node.position.x > 80, kind + " body stops before actual wall")
        check(target.hits == 0, kind + " wall shields target behind it")
        node.free()
    target.position.x = 45; node = enemy(stage, "lunge"); node._update_active(0.7)
    check(target.hits == 1, "target before obstruction remains hittable")
    node.free()
    node = enemy(stage, "lunge"); node._update_active(NAN); node._update_active(-1)
    check(node.position == Vector2.ZERO and node.state_timer == 1, "invalid motion leaves attack state intact")
    node.free(); stage.free()
    _check_diver_landing_facing()
    _check_moth_dust_facing()
    _check_bell_mote_dive_facing()
    _check_wheel_contact_shares_one_accepted_wound()
    _check_wax_dive_release()
    _check_wax_dive_underside_exit()
    _check_authored_ray_edges()
    _check_elite_quake_trailing_wave()
    _check_combo_manifests()
    _check_reflected_projectile_keeps_its_heading()
    print("ENEMY_ATTACK_MOTION checks=%d failures=%d" % [checks, failures])
    quit(0 if failures == 0 else 1)

func _check_diver_landing_facing() -> void:
    var stage := MotionStage.new()
    root.add_child(stage)
    var target := Target.new()
    stage.add_child(target)
    target.add_to_group("player")
    var node := Enemy.new()
    node.configure({"id":"diver_landing_probe","kind":"rust_diver","hp":10},"")
    stage.add_child(node)
    var vault: Dictionary = node.ai_commands[0]
    check(vault.id == "diver_vault" and is_equal_approx(float(vault.recover),.85),
        "rust diver uses its authored vault and original full punish window")
    node.state="recover"; node.attack_recovery=true
    node.active_attack=vault
    node.direction=1; node.attack_direction=1
    node.state_timer=float(vault.recover)
    target.position=Vector2(-18,40)
    for i in 14: node._update_recover(1.0/60.0)
    check(node.direction==1, "rust diver keeps its landing plant")
    target.position.x=-13.0
    for i in 4: node._update_recover(1.0/60.0)
    check(node.direction==1, "rust diver does not flip in the centre-line dead zone")
    target.position.x=18.0
    node._update_recover(1.0/60.0)
    check(node.direction==1, "rust diver does not flip for a player already in front")
    target.position.x=-18.0
    node._update_recover(1.0/60.0)
    check(node.state=="recover" and node.direction==-1 and node.attack_direction==1,
        "rust diver visually turns toward the crossed player without retargeting its committed swing")
    target.position.x=25.0
    for i in 30: node._update_recover(1.0/60.0)
    check(node.direction==-1 and node.state=="recover" and target.hits==0,
        "no flip spam, damage or premature follow-up inside the punish window")
    node._update_recover(1.0/60.0)
    check(node.state!="recover" and node.completed_attack_count==1 and target.hits==0,
        "original recovery ends once without adding a hit")
    stage.free()

func _check_moth_dust_facing() -> void:
    var stage := MotionStage.new()
    root.add_child(stage)
    var target := Target.new()
    stage.add_child(target)
    target.add_to_group("player")
    target.position=Vector2(-110, 65)
    var moth := Enemy.new()
    moth.configure({"id":"moth_recovery_facing","kind":"bronze_moth","hp":4},"")
    stage.add_child(moth)
    var command: Dictionary = moth.ai_commands[1]
    check(command.id=="moth_dust" and is_equal_approx(float(command.recover),.5),
        "bronze moth retains its full half-second powder recovery")
    moth.active_attack=command
    moth.attack_direction=1; moth.direction=1
    moth.state="recover"; moth.attack_recovery=true; moth.state_timer=.5
    for i in range(13): moth._update_recover(1.0/60.0)
    check(moth.direction==1, "the wing follow-through is not cut short")
    for i in range(3): moth._update_recover(1.0/60.0)
    check(moth.state=="recover" and moth.direction==-1 and moth.attack_direction==1,
        "the moth tracks visually after dust release without changing committed aim")
    target.position.x=110.0
    for i in range(12): moth._update_recover(1.0/60.0)
    check(moth.direction==-1 and moth.state=="recover" and target.hits==0,
        "one visual turn cannot add a hit or end the punish window early")
    stage.free()


func _check_reflected_projectile_keeps_its_heading() -> void:
    var arena := Node2D.new()
    root.add_child(arena)
    var player := CharacterBody2D.new()
    player.add_to_group("player")
    player.position = Vector2(0, 420)
    arena.add_child(player)
    var projectile := preload("res://scripts/enemy_attack_effect.gd").new()
    projectile.effect_kind = "projectile"
    projectile.velocity = Vector2(240, 0)
    projectile.steering = 900.0
    projectile.reflected = true
    projectile.duration = 2.0
    projectile.add_to_group("hostile_attack")
    arena.add_child(projectile)
    projectile.set_physics_process(false)
    projectile._physics_process(0.1)
    check(projectile.velocity.x > 239.0 and is_zero_approx(projectile.velocity.y),
        "a reflected homing projectile no longer turns back toward the player")
    projectile.free()
    arena.free()

func _check_authored_ray_edges() -> void:
    var host := Node2D.new()
    host.position = Vector2(80, -40)
    root.add_child(host)
    var rect := Rect2(10, 20, 32, 40)
    var cave := preload("res://scripts/cave_world.gd").new()
    host.add_child(cave)
    cave.collision_streaming = true
    cave.solid_rects.append(rect)
    var terrain := preload("res://scripts/chapter_terrain.gd").new()
    host.add_child(terrain)
    terrain.collision_streaming = true
    terrain.collision_regions.append({"bounds": rect, "polygon": PackedVector2Array([
        rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])})
    var platforms := preload("res://scripts/world_platform_residency.gd").new()
    platforms.records["fixture"] = {"bounds": rect, "data": {}}
    var platform_ray := func(a: Vector2, b: Vector2) -> Dictionary: return platforms.ray_hit(host, a, b)
    for ray: Callable in [cave.rock_ray_hit, terrain.terrain_ray_hit, platform_ray]:
        # The end of a short, axis-aligned strike can land exactly on a wall.
        for segment in [[Vector2(-10, 30), Vector2(10, 30)], [Vector2(20, 75), Vector2(20, 60)]]:
            var end := host.to_global(segment[1])
            var hit: Dictionary = ray.call(host.to_global(segment[0]), end)
            check(not hit.is_empty() and end.is_equal_approx(hit.position), "sweep endpoint touches authored collision")
        check(ray.call(host.to_global(Vector2(-10, 19)), host.to_global(Vector2(60, 19))).is_empty(),
              "short sweep outside the authored bounds stays clear")
    host.free()

func _check_combo_manifests() -> void:
    var stage := MotionStage.new()
    root.add_child(stage)
    for original in [true,false]:
        var actor = load("res://scripts/enemy_actor.gd").new()
        actor.configure({"id":"combo_manifest_probe","kind":"page_duelist","hp":20},"")
        if original:
            actor.asset_path = "res://assets/sprites/original_creatures/page_duelist/manifest.json"
        stage.add_child(actor)
        actor.set_physics_process(false)
        var command: Dictionary = {}
        for candidate: Dictionary in actor.ai_commands:
            if String(candidate.get("type","")) == "combo":
                command = candidate.duplicate(true)
                break
        check(not command.is_empty(),"production duelist exposes its real combo command")
        actor._begin_attack(command)
        if original:
            check(actor.authored_combat_sequences.is_empty(),"selected original manifest clears expanded choreography capabilities")
            check(actor.active_attack == command and not actor.active_attack.has("combo_beats"),"original drawing set retains its authored combo clock and motion")
        else:
            check(not actor.authored_combat_sequences.is_empty(),"production expanded manifest retains its choreography")
            check(actor.active_attack.has("combo_beats") and not command.has("combo_beats"),"expanded combo uses authored beats without mutating the catalog command")
        actor.free()
    stage.free()

func _check_bell_mote_dive_facing() -> void:
    var stage := MotionStage.new()
    root.add_child(stage)
    var target := Target.new()
    stage.add_child(target)
    target.add_to_group("player")
    target.position=Vector2(-38,65)
    var mote := Enemy.new()
    mote.configure({"id":"bell_mote_recovery_facing","kind":"bell_mote","hp":3},"")
    stage.add_child(mote)
    var command: Dictionary = mote.ai_commands[1]
    check(command.id=="mote_peck" and is_equal_approx(float(command.active),.50) and is_equal_approx(float(command.recover),.70),
        "bell mote keeps its original dive and recovery lengths")
    check(not mote.ai_profile.get("recovery_face_moves",{}).has("mote_seek"),"the independent seeking cast is not re-aimed")
    mote.active_attack=command
    mote.attack_direction=1; mote.direction=1
    mote.state="recover"; mote.attack_recovery=true; mote.state_timer=.70
    for i in range(17): mote._update_recover(1.0/60.0)
    check(mote.direction==1,"the committed dive keeps its full follow-through")
    target.position.x=-25.0
    for i in range(2): mote._update_recover(1.0/60.0)
    check(mote.direction==1,"mote dive does not flip for a near-centre crossing")
    target.position.x=-39.0
    mote.recovery_velocity_x=29.0
    mote._update_recover(1.0/60.0)
    check(mote.direction==1,"mote dive does not flip against a significant late glide")
    mote._update_recover(1.0/60.0)
    mote._update_recover(1.0/60.0)
    check(mote.state=="recover" and mote.direction==-1 and mote.attack_direction==1,
        "the mote faces the crossed player once settled, without changing the committed direction")
    target.position.x=95.0
    for i in range(19): mote._update_recover(1.0/60.0)
    check(mote.direction==-1 and mote.state=="recover" and target.hits==0,"a second crossing cannot add a hit or shorten recovery")
    mote._update_recover(1.0/60.0)
    check(mote.state!="recover" and mote.completed_attack_count==1 and target.hits==0,"full dive recovery still ends on the original frame")
    stage.free()

func _check_elite_quake_trailing_wave() -> void:
    var arena := Node2D.new()
    root.add_child(arena)
    var actor := enemy(arena, "wave")
    var profiles: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/original_creature_combat.json"))
    var quake: Dictionary = {}
    for move: Dictionary in profiles.get("corridor_heavy", {}).get("elite", {}).get("attacks", []):
        if move.get("id") == "heavy_elite_quake":
            quake = move
            break
    check(not quake.is_empty(), "real elite corridor quake command")
    if quake.is_empty():
        arena.free()
        return
    actor._spawn_command_effects(quake, false)
    var waves: Array[Node] = []
    for effect in get_nodes_in_group("hostile_attack"):
        if effect.owner_actor == actor:
            waves.append(effect)
    check(waves.size() == 3, "the elite quake retains three physical waves")
    if waves.size() == 3:
        check(waves[0].velocity == Vector2(-210, 0) and waves[1].velocity == Vector2(210, 0),
            "original left and right fronts retain speed and direction")
        check(waves[2].velocity == Vector2(-150, 0), "the trailing wave follows at its authored slower speed rather than overlapping")
        check(waves[0].position == waves[2].position and waves[0].arm_delay == waves[2].arm_delay,
            "the wave origin and release timing remain shared")
        check(waves[0].damage == 2 and waves[1].damage == 2 and waves[2].damage == 2,
            "per-wave damage remains unchanged")
    arena.free()


func _check_wheel_contact_shares_one_accepted_wound() -> void:
    var arena := Node2D.new()
    root.add_child(arena)
    var target := PaidTarget.new()
    arena.add_child(target)
    target.add_to_group("player")
    target.position.x = 60
    var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/original_creature_combat.json"))
    var authored: Dictionary = {}
    for move: Dictionary in data.get("waterwheel_knight", {}).get("elite", {}).get("attacks", []):
        if move.get("id") == "wheel_elite_ride":
            authored = move
            break
    check(not authored.is_empty(), "real elite wheel lunge is available")
    if authored.is_empty():
        arena.free()
        return
    var wheel := enemy(arena, "lunge")
    wheel.active_attack = authored
    wheel.damage = 2
    wheel._try_damage_player(authored)
    check(target.hp == 18, "wheel strike still wounds for two")
    wheel._on_body_entered(target)
    check(target.hp == 18, "body cannot add a second wound after this strike")
    target.hp = 20
    wheel.attack_execution_serial += 1
    wheel.attack_has_hit = false
    wheel.contact_timer = 0.0
    wheel._on_body_entered(target)
    check(target.hp == 18, "new cast can wound through body first")
    wheel._try_damage_player(authored)
    check(target.hp == 18, "strike cannot add a second wound after the body")
    target.hp = 20
    wheel.attack_execution_serial += 1
    wheel.attack_has_hit = false
    wheel.contact_timer = 0.0
    target.reject_next = true
    wheel._on_body_entered(target)
    wheel._try_damage_player(authored)
    check(target.hp == 18, "a rejected body contact does not consume the real strike")
    target.hp = 20
    wheel.attack_execution_serial += 1
    wheel.attack_has_hit = false
    wheel.contact_timer = 0.0
    target.reject_next = true
    wheel._try_damage_player(authored)
    wheel._on_body_entered(target)
    check(target.hp == 18, "a rejected strike does not consume the real body contact")
    target.hp = 20
    wheel.contact_timer = 0.0
    wheel.state = "recover"
    wheel._on_body_entered(target)
    check(target.hp == 18, "ordinary body contact still applies outside active")
    arena.free()


func _check_wax_dive_release() -> void:
    var stage := MotionStage.new()
    root.add_child(stage)
    var bee := Enemy.new()
    bee.configure({"id":"wax_bee_dive_release_probe","kind":"wax_bee","hp":3},"")
    stage.add_child(bee)
    check(bee.locomotion == "flight", "wax bee fixture uses its authored flight style")
    var command: Dictionary = {}
    for entry: Dictionary in bee.ai_commands:
        if String(entry.get("type","")) == "dive":
            command = entry.duplicate(true)
    check(not command.is_empty(), "wax bee fixture has its authored dive")
    if command.is_empty():
        stage.free()
        return
    bee.active_attack = command
    bee.state = "windup"
    bee.state_timer = .005
    bee.attack_elapsed = 0.0
    bee.position = Vector2.ZERO
    bee.attack_start_position = Vector2(0,35)
    var committed := Vector2(-160,140)
    bee.attack_target = committed
    var dt := 1.0/60.0
    bee._update_windup(dt)
    check(bee.state == "active" and is_equal_approx(bee.state_timer,float(command.active)),
        "wax bee dive opens on the normal authored active clock")
    check(bee.attack_target == committed, "following the hover origin does not retarget the committed dive")
    bee._update_active(dt)
    check(bee.position.distance_to(committed * dt/float(command.active)) < .1,
        "wax bee first dive step follows its release position without a windup snap")
    stage.free()


func _check_wax_dive_underside_exit() -> void:
    var stage := MotionStage.new()
    root.add_child(stage)
    var platforms := preload("res://scripts/world_platform_residency.gd").new()
    var shelf := Rect2(5428,1796,181,24)
    platforms.records["vine_v5"] = {"data":{"collision_role":"floor"}, "bounds":shelf}
    var from := Vector2(5483.785,1808.633)
    var to := from + Vector2(-10.478,2.373)
    var dive_end := from + Vector2(-10.478,2.373) * 24.0
    check(platforms.ray_hit(stage,from,to).get("position") == from, "ordinary rays preserve the inside-platform collision")
    check(platforms.ray_hit(stage,from,to,dive_end).is_empty(), "downward movement can clear an existing underside overlap")
    check(not platforms.ray_hit(stage,from,from+Vector2(-1,-3),dive_end).is_empty(), "movement back into a shelf remains blocked")
    check(not platforms.ray_hit(stage,Vector2(5483,1792),Vector2(5483,1828),dive_end).is_empty(), "crossing a new shelf from above remains blocked")
    check(not platforms.ray_hit(stage,from,from+Vector2(8,.14),Vector2(5590,1810)).is_empty(),
        "a shallow dive that ends within the shelf is still blocked")
    check(not platforms.ray_hit(stage,Vector2(5431,1809),Vector2(5436,1809.2),Vector2(5731,1827)).is_empty(),
        "a long sideways traversal through an underside is not an escape")
    check(not platforms.ray_hit(stage,Vector2(5430,1809),Vector2(5426,1810),Vector2(5300,1870)).is_empty(),
        "a shallow lateral exit is not a downward escape")
    platforms.records["lower"] = {"data":{"collision_role":"floor"}, "bounds":Rect2(5428,1824,181,12)}
    check(is_equal_approx(float(platforms.ray_hit(stage,from,Vector2(5473,1838),Vector2(5460,1870)).position.y),1824.0),
        "leaving one shelf never ignores a further obstacle")
    stage.free()
