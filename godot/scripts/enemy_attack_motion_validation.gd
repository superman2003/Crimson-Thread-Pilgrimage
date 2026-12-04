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
class SweepLevel extends "res://scripts/main_level.gd":
    func _ready() -> void:
        set_process(false)
        set_physics_process(false)

class Enemy extends "res://scripts/enemy_actor.gd":
    func _ready() -> void: set_physics_process(false)
    func _pose_sprite(_pose: String, _command: Dictionary = {}) -> void: pass
    func _advance_pose_loop() -> void: pass
    func _clear_telegraph() -> void: pass
func _check_room_attack_inheritance() -> void:
    var life := preload("res://scripts/enemy_lifecycle.gd")
    var source := [{"id":"charge","type":"lunge","recover_on_travel_block":true,"recover":.42}]
    var local := [{"id":"charge","type":"lunge","recover":1.15},
        {"id":"charge","type":"lunge","recover_on_travel_block":false},
        {"id":"charge","type":"pool"}, {"id":"different","type":"lunge"}]
    var result: Array = life.inherit_species_motion_policy(local,source)
    check(result[0].get("recover_on_travel_block",false) == true and result[0].recover == 1.15,
        "matching room attack keep species collision policy and room pacing")
    check(result[1].get("recover_on_travel_block",true) == false and not result[2].has("recover_on_travel_block") and not result[3].has("recover_on_travel_block"),
        "explicit opt-outs or differing move identities never inherit the collision policy")
    check(not local[0].has("recover_on_travel_block") and source[0].recover == .42,
        "command inheritance does not mutate authoring dictionaries")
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
    _check_room_attack_inheritance()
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
    var through_player := enemy(stage, "vault"); through_player._update_active(0.7)
    check(through_player.position.x > 80 and target.hits == 1,
        "a vault crosses the player as an attack target rather than terrain")
    through_player.free()
    target.position = Vector2(150, 0)
    var node := enemy(stage, "lunge"); node.state_timer = 0.1; node._update_active(1)
    check(is_equal_approx(node.position.x, 100), "movement cannot borrow recovery duration")
    node.free()
    _check_attack_travel_block(stage, target)
    _check_wax_trail_travel(stage, target)
    _check_page_combo_travel(stage, target)
    target.position = Vector2(150, 0)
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
    _check_room_vault_motion_policy()
    await _check_ceiling_clipped_vault()
    await _check_vault_wall_descent()
    await _check_physical_vault_recovery()
    _check_diver_landing_facing()
    _check_vault_min_runway()
    _check_moth_dust_facing()
    _check_bell_mote_dive_facing()
    _check_wheel_contact_shares_one_accepted_wound()
    _check_authored_ray_edges()
    _check_ordinary_travel_profile_controls()
    await _check_shallow_flight_exit()
    await _check_vault_sweep_passes_real_player_body()
    _check_flight_dive_release()
    _check_elite_quake_trailing_wave()
    _check_combo_manifests()
    _check_authored_returning_projectile_spread()
    _check_reflected_projectile_keeps_its_heading()
    _check_corridor_heavy_roll_bounds()
    _check_tongue_larva_edge_burrow()
    _check_crown_nook_roll_recovery()
    print("ENEMY_ATTACK_MOTION checks=%d failures=%d" % [checks, failures])
    quit(0 if failures == 0 else 1)

func _check_attack_travel_block(stage: Node2D, target: Target) -> void:
    for profile in [
        ["gear_sentinel", true, "gear_elite_spin"],
        ["pilgrim_chariot", true, "chariot_elite_drift"],
        ["pilgrim_chariot", false, "chariot_charge"],
        ["waterwheel_knight", false, "wheel_charge"],
        ["waterwheel_knight", true, "wheel_elite_ride"],
        ["corridor_heavy", false, "heavy_roll"],
        ["echo_moss_larva", false, "echo_larva_burrow"],
    ]:
        var actor := Enemy.new()
        actor.configure({"id":"travel_stop_catalog", "kind":profile[0], "elite":profile[1], "hp":6}, "")
        var loaded := false
        for action: Dictionary in actor.ai_commands:
            if action.get("id") == profile[2]:
                loaded = action.get("recover_on_travel_block", false) == true
        check(loaded, "production command, not encounter, authors its blocked-travel rule: " + String(profile[2]))
        actor.free()
    for kind in ["lunge", "combo"]:
        for side in [-1, 1]:
            for start_at_edge in [false, true]:
                var actor := enemy(stage, kind)
                actor.active_attack["recover_on_travel_block"] = true
                actor.active_attack["recover"] = .82
                actor.set_platform_movement_bounds(-80.0, 80.0)
                actor.attack_direction = side
                actor.combo_origin_direction = side
                actor.position.x = side * (80.0 if start_at_edge else 70.0)
                target.position.x = side * 84.0
                target.hits = 0
                actor._update_active(.02)
                if not start_at_edge:
                    check(actor.state == "active" and actor.position.x == side * 80.0
                        and target.hits == 1, "partial movement retains its real swept contact")
                    actor._update_active(.02)
                check(actor.state == "recover" and actor.state_timer == .82 and actor.recovery_velocity_x == 0.0,
                    "travel stop enters the unchanged recover window on either edge")
                check(target.hits == 1, "a charge that starts on an edge hits once, not zero or twice")
                actor.free()
    var spin := enemy(stage, "combo")
    spin.active_attack.merge({"recover_on_travel_block":true,"combo_beats":[0.0, 0.5],
        "combo_beat_width":.43,"combo_alternate_sides":true}, true)
    spin.set_platform_movement_bounds(-80.0, 80.0)
    spin.position.x = 80.0
    spin._update_active(.02)
    check(spin.state == "active", "alternating combo is still permitted to complete its authored beats")
    spin.free()
    var short_tick := enemy(stage, "lunge")
    short_tick.active_attack["recover_on_travel_block"] = true
    short_tick.set_platform_movement_bounds(-80.0, 80.0)
    short_tick.position.x = 80.0
    short_tick._update_active(0.0)
    check(short_tick.state == "active", "a zero-duration contact sample does not cancel movement")
    short_tick._update_active(.00001)
    check(short_tick.state == "recover", "blocked positive request is recognized on a short tick")
    short_tick.free()
    for invalid in [[], "true", 1]:
        var actor := enemy(stage, "lunge")
        actor.active_attack["recover_on_travel_block"] = invalid
        actor.set_platform_movement_bounds(-80.0, 80.0)
        actor.position.x = 80.0
        actor._update_active(.02)
        check(actor.state == "active", "malformed opt-in cannot stop an attack")
        actor.free()


func _check_wax_trail_travel(stage: Node2D, target: Target) -> void:
    var catalog := Enemy.new()
    catalog.configure({"id": "wax_trail_profile", "kind": "wax_lancer", "hp": 6}, "")
    var charge: Dictionary = {}
    var high: Dictionary = {}
    for command: Dictionary in catalog.ai_commands:
        if command.get("id") == "wax_charge":
            charge = command
        elif command.get("id") == "wax_high":
            high = command
    check(charge.get("recover_on_travel_block", false) == true and charge.get("trail", false) == true,
        "wax charge opts into shared travel recovery without removing its moving trail")
    check(not high.is_empty() and not high.has("recover_on_travel_block") and not high.get("trail", false),
        "wax high does not adopt charge movement or trail policy")
    catalog.free()
    if charge.is_empty():
        return
    for side in [-1, 1]:
        var actor := enemy(stage, "lunge")
        actor.active_attack = charge.duplicate(true)
        actor.state_timer = float(charge.active)
        actor.set_platform_movement_bounds(-80.0, 80.0)
        actor.position.x = float(side) * 78.0
        actor.attack_direction = side
        target.position.x = float(side) * 87.0
        target.hits = 0
        actor.trail_clock = 0.15
        actor._update_active(1.0 / 60.0)
        check(actor.state == "active" and is_equal_approx(actor.position.x, side * 80.0)
            and actor.owned_attack_effects.size() == 1,
            "partial final motion still places one trail pool at either edge")
        if actor.owned_attack_effects.size() == 1:
            var pool = actor.owned_attack_effects[0]
            check(pool.effect_kind == "pool" and is_equal_approx(pool.position.x, actor.global_position.x),
                "the valid last wax pool is placed at the travelled position")
            pool.free()
        actor.owned_attack_effects.clear()
        # Prime the same cadence on the next, fully blocked movement sample.
        actor.trail_clock = 0.15
        actor._update_active(1.0 / 60.0)
        check(actor.state == "recover" and is_equal_approx(actor.state_timer, 0.95)
            and actor.owned_attack_effects.is_empty() and target.hits == 1,
            "a cadence-aligned blocked tick adds no pool, preserves recovery and does not hit again")
        for pool in actor.owned_attack_effects:
            if is_instance_valid(pool):
                pool.free()
        actor.free()


func _check_ordinary_travel_profile_controls() -> void:
    const ART = preload("res://scripts/hand_drawn_assets.gd")
    for sample in [
        ["demo_ch01_moss_bell_court", "E11", "larva_curl", "larva_snap", .65, .32, .8, 260.0],
        ["demo_ch01_moss_bell_court", "E01", "larva_curl", "larva_snap", .75, .18, 1.25, 140.0],
        ["demo_ch05_obsidian_pilgrim_road", "E06", "obsidian_thrust", "obsidian_raise", .6, .3, .5, 230.0],
    ]:
        var region: Dictionary = ART.manifest("res://data/%s.json" % sample[0])
        var placement: Dictionary = {}
        for spawn: Dictionary in region.get("enemy_spawns", []):
            if spawn.get("id") == sample[1]:
                placement = spawn
                break
        var actor := Enemy.new()
        actor.configure(placement, "")
        var cmd: Dictionary = {}
        var companion: Dictionary = {}
        for attack: Dictionary in actor.ai_commands:
            if attack.get("id") == sample[2]:
                cmd = attack
            elif attack.get("id") == sample[3]:
                companion = attack
        var label := String(sample[1]) + " " + String(sample[2])
        check(cmd.get("recover_on_travel_block") == true, label + " inherits/uses shared blocked travel")
        check(cmd.get("windup") == sample[4] and cmd.get("active") == sample[5] and cmd.get("recover") == sample[6]
            and float(cmd.get("lunge_speed", -1)) == sample[7], label + " keeps authored warning, travel, recovery and speed")
        check(not companion.is_empty() and not companion.has("recover_on_travel_block"), label + " does not alter the companion attack")
        if sample[1] == "E01":
            check(cmd.get("blockable") == true and cmd.get("start_cooldown") == 2.0, "tutorial remains blockable and keeps opening delay")
        actor.free()


func _check_room_vault_motion_policy() -> void:
    const ART = preload("res://scripts/hand_drawn_assets.gd")
    const LIFECYCLE = preload("res://scripts/enemy_lifecycle.gd")
    var chapter = ART.manifest("res://data/demo_ch04_broken_string_greenhouse.json")
    var placed: Dictionary = {}
    for spawn in chapter.get("enemy_spawns", []):
        if spawn.get("id") == "E11":
            placed = spawn
            break
    check(placed.get("kind") == "root_cage_hunter", "loads authored E11 room override")
    var actor := Enemy.new()
    actor.configure(placed, "", false)
    var local_attack: Dictionary = {}
    for command in actor.ai_commands:
        if command.get("id") == "cage_pounce":
            local_attack = command
            break
    check(local_attack.get("land_on_rise_block") == true and is_equal_approx(float(local_attack.get("min_runway", 0.0)), 40.0),
        "E11 cage pounce inherits vault landing and minimum runway while keeping room override")
    var authored: Array = placed.get("encounter_profile", {}).get("attacks", [])
    for command in authored:
        if command.get("id") == "cage_pounce":
            var inherited := local_attack.duplicate(true)
            inherited.erase("land_on_rise_block")
            inherited.erase("min_runway")
            check(inherited == command, "E11 retains its authored timing and attack fields without mutating the room")
    var overrides := [{"id":"cage_pounce","type":"vault","land_on_rise_block":false,"min_runway":0},
        {"id":"cage_pounce","type":"lunge"}, {"id":"another_vault","type":"vault"}]
    var result := LIFECYCLE.inherit_species_motion_policy(overrides, [{"id":"cage_pounce","type":"vault","land_on_rise_block":true,"min_runway":40}])
    check(result == overrides, "explicit opt-out and unrelated moves are unaffected")
    actor.vault_rise_blocked = true
    actor.vault_needs_ground_landing = true
    actor.reset_for_respawn()
    check(not actor.vault_rise_blocked and not actor.vault_needs_ground_landing, "respawn resets both vault landing flags")
    actor.free()

func _check_ceiling_clipped_vault() -> void:
    var stage := MotionStage.new()
    root.add_child(stage)
    var target := Target.new()
    stage.add_child(target)
    target.position = Vector2(48,300)
    target.add_to_group("player")
    var node := enemy(stage, "vault")
    node.global_position = Vector2(0,300)
    node.attack_start_position = node.global_position
    node.platform_min_x = -200
    node.platform_max_x = 0
    node.active_attack.merge({"land_on_rise_block":true,"lunge_speed":290,"offset":48,"jump_height":100},true)
    var roof := StaticBody2D.new()
    var collider := CollisionShape2D.new()
    var roof_shape := RectangleShape2D.new()
    roof_shape.size = Vector2(240,12)
    collider.shape = roof_shape
    roof.add_child(collider)
    roof.position = Vector2(0,node.get_motion_rect().position.y-12)
    stage.add_child(roof)
    await physics_frame
    await process_frame
    for step in range(9):node._update_active(1.0/60.0)
    check(node.vault_rise_blocked and node.state=="active" and is_equal_approx(node.position.y,300.0),
        "an obstructed rise settles to its launch level early without ending the active phase")
    check(target.hits==0,"a ceiling cannot move vault damage before its authored contact window")
    for step in range(52):node._update_active(1.0/60.0)
    check(target.hits==1 and node.state=="recover","a landed vault still delivers one allowed hit and enters recovery")
    node.free()
    roof.free()
    target.remove_from_group("player")
    var open := enemy(stage, "vault")
    open.global_position=Vector2(0,300)
    open.attack_start_position=open.global_position
    open.platform_min_x=-200
    open.platform_max_x=0
    open.active_attack.merge({"land_on_rise_block":true,"lunge_speed":290,"jump_height":100},true)
    for step in range(15):open._update_active(1.0/60.0)
    check(not open.vault_rise_blocked and open.position.y<250.0 and is_zero_approx(open.position.x),
        "a horizontal patrol limit alone still preserves the authored arc")
    stage.free()


func _check_vault_wall_descent() -> void:
    for side: int in [-1, 1]:
        for has_floor: bool in [false, true]:
            var stage := MotionStage.new()
            root.add_child(stage)
            var wall := StaticBody2D.new()
            var collider := CollisionShape2D.new()
            var box := RectangleShape2D.new()
            box.size = Vector2(8, 160)
            collider.shape = box
            wall.add_child(collider); stage.add_child(wall)
            wall.position = Vector2(side * 39, 240)
            if has_floor:
                var floor := StaticBody2D.new()
                var floor_shape := CollisionShape2D.new()
                var slab := RectangleShape2D.new()
                slab.size = Vector2(110, 12); floor_shape.shape = slab
                floor.add_child(floor_shape); stage.add_child(floor)
                floor.position = Vector2(0, 266)
            await physics_frame
            await process_frame
            var node := enemy(stage, "vault")
            node.position = Vector2(0, 200)
            node.attack_start_position = Vector2(0, 300)
            node.platform_min_x = -200
            node.platform_max_x = 200
            node.attack_direction = side
            node.attack_elapsed = .5
            node.state_timer = .5
            node.active_attack.merge({"land_on_rise_block":true,"lunge_speed":290,"jump_height":100},true)
            var max_drop := 0.0
            for step in range(31):
                var old_y := node.position.y
                node._update_active(1.0 / 60.0)
                max_drop = maxf(max_drop, node.position.y - old_y)
                if node.state != "active": break
            check(absf(node.position.x) < 37, "descending vault remains behind both rock sides")
            check(max_drop < 6.0, "descending vault has no recovery-frame snap")
            if has_floor:
                check(node.position.y > 250 and node.position.y <= 261, "descending vault settles onto a real floor without tunneling")
            else:
                check(is_equal_approx(node.position.y, 300.0) and node.state == "recover", "wall alone cannot hold an opt-in vault in the air")
            stage.free()


func _check_physical_vault_recovery() -> void:
    for interrupted: bool in [false, true]:
        for upper_floor: bool in [false, true]:
            var stage := MotionStage.new()
            root.add_child(stage)
            var floor := StaticBody2D.new()
            var floor_shape := CollisionShape2D.new()
            var slab := RectangleShape2D.new()
            slab.size = Vector2(320, 12); floor_shape.shape = slab
            floor.add_child(floor_shape); stage.add_child(floor)
            var floor_y := 268.0 if upper_floor else 340.0
            floor.position = Vector2(0, floor_y + 6)
            var node := enemy(stage, "vault")
            node.locomotion = "ground"
            node.position = Vector2(0, 200)
            node.attack_start_position = Vector2(0, 300)
            node.attack_elapsed = .5
            node.state_timer = .5
            node.active_attack.merge({"land_on_rise_block":true,"lunge_speed":0,"jump_height":100,
                "active":1.0,"recover":.50},true)
            node.ground_body = preload("res://scripts/enemy_ground_body.gd").new()
            node.ground_body.setup(Vector2(28,40),40.0)
            node.motion_box_size = Vector2(28,40)
            node.motion_box_offset = Vector2(0,20)
            node.add_child(node.ground_body)
            node.ground_body.global_position = node.global_position + node.ground_body.feet_offset
            await physics_frame
            await process_frame
            node._update_active(1.0/60.0)
            check(node.vault_needs_ground_landing,"vault remembers it is physically airborne")
            if interrupted:
                node.take_hit(1, 1)
                check(node.active_attack.is_empty() and node.vault_needs_ground_landing,
                    "an interruption clears the attack, not the landing")
            else:
                for step in range(31):
                    if node.state != "active": break
                    node._update_active(1.0 / 60.0)
                check(node.state == "recover" and is_equal_approx(node.state_timer,.50),
                    "vault landing does not delay or restart the recovery timer")
            var max_drop := 0.0
            for step in range(42):
                await physics_frame
                var old := node.global_position
                node._apply_step_locomotion(1.0/60.0,null,null,old,true,false)
                max_drop = maxf(max_drop,node.position.y-old.y)
                if node.ground_body.is_on_floor(): break
            check(max_drop <= 8.2, "vault recovery vertical motion is bounded")
            check(node.ground_body.is_on_floor() and absf(node.position.y - (floor_y - 40)) < .25,
                "actual ground body settles on the first real support")
            stage.free()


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

func _check_vault_min_runway() -> void:
    var stage := MotionStage.new()
    root.add_child(stage)
    var target := Target.new()
    stage.add_child(target)
    var ch02: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/demo_ch02_rain_foundry_canal.json"))
    var ch04: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/demo_ch04_broken_string_greenhouse.json"))
    var e01: Dictionary = ch02.enemy_spawns.filter(func(row: Dictionary) -> bool: return row.id == "E01")[0]
    var e10: Dictionary = ch02.enemy_spawns.filter(func(row: Dictionary) -> bool: return row.id == "E10")[0]
    var e12: Dictionary = ch04.enemy_spawns.filter(func(row: Dictionary) -> bool: return row.id == "E12")[0]

    var leech := Enemy.new()
    leech.configure(e01, "")
    stage.add_child(leech)
    var leap: Dictionary = leech.ai_commands.filter(func(row: Dictionary) -> bool: return row.id == "leech_leap")[0]
    var bite: Dictionary = leech.ai_commands.filter(func(row: Dictionary) -> bool: return row.id == "leech_drain")[0]
    leech.set_platform_movement_bounds(992.0, 1100.0)
    leech.position = Vector2(1100.0, 840.0)
    leech.spawn_position = leech.position
    leech.direction = -1
    target.position = Vector2(1137.0, 880.0)
    check(not leech._attack_can_reach_target(leap, target, true)
        and leech._attack_can_reach_target(bite, target, true),
        "aqueduct east edge rejects stationary vault while preserving close bite")
    check(leech._target_inside_leash(target), "in-leash edge target stays engaged for melee")
    target.position.x = 1245.0
    leech.leash_radius = 120.0
    check(not leech._target_inside_leash(target),
        "out-of-leash margin disengages when blocked edge leaves no reachable attack")
    leech.position.x = 1040.0
    check(leech._target_inside_leash(target) and leech._attack_can_reach_target(leap, target, true),
        "interior deck runway re-opens both east vault and reachable leash margin")
    leech.leash_radius = 220.0
    leech.position.x = 1100.0
    target.position.x = 1015.0
    check(leech._attack_can_reach_target(leap, target, true),
        "aqueduct leech still vaults west where runway exists")

    var second_leech := Enemy.new()
    second_leech.configure(e10, "")
    stage.add_child(second_leech)
    var second_leap: Dictionary = second_leech.ai_commands.filter(func(row: Dictionary) -> bool: return row.id == "leech_leap")[0]
    second_leech.set_platform_movement_bounds(4394.0, 4646.0)
    second_leech.position = Vector2(4394.0, 4490.0)
    second_leech.spawn_position = Vector2(4424.0, 4490.0)
    target.position = Vector2(4260.0, 4490.0)
    check(not second_leech._attack_can_reach_target(second_leap, target, true),
        "shared species policy also stops E10 from vaulting stationary into its west lip")

    var hunter := Enemy.new()
    hunter.configure(e12, "")
    stage.add_child(hunter)
    var pounce: Dictionary = hunter.ai_commands.filter(func(row: Dictionary) -> bool: return row.id == "cage_pounce")[0]
    hunter.set_platform_movement_bounds(2384.0, 2676.0)
    hunter.position = Vector2(2660.0, 1942.0)
    hunter.spawn_position = Vector2(2650.0, 1942.0)
    target.position = Vector2(2760.0, 1942.0)
    check(not hunter._attack_can_reach_target(pounce, target, true),
        "shared vault runway policy also protects narrow east ledges on root_cage_hunter")
    var opt_out := pounce.duplicate(true)
    opt_out["min_runway"] = 0
    check(hunter._attack_can_reach_target(opt_out, target, true),
        "explicit zero min_runway opt-out restores edge vault eligibility")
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

func _check_shallow_flight_exit() -> void:
    var host := SweepLevel.new()
    root.add_child(host)
    host.world_platforms = preload("res://scripts/world_platform_residency.gd").new()
    host.world_platforms.register(host, {"id":"thick_shelf", "rect":[0, 0, 240, 160]}, Vector2(90, 160))
    host.world_platforms.register(host, {"id":"second_wall", "rect":[165, 152, 14, 70]}, Vector2(90, 160))
    await physics_frame
    await process_frame
    var body: StaticBody2D = host.world_platforms.resident.get("thick_shelf")
    check(is_instance_valid(body) and body.get_child_count() > 0, "fixture uses the actual resident platform body")
    var node := enemy(host, "dive")
    var sweep := preload("res://scripts/enemy_motion_sweep.gd")
    var shallow := Vector2(100, 193) # Swept top at 153: 7px inside the underside.
    node.position = shallow
    var down := Vector2(2, 5)
    check(sweep.constrain(node, shallow, shallow + down) == shallow, "ordinary solid ray policy stays closed")
    var first: Vector2 = sweep.constrain(node, shallow, shallow + down, true)
    var second: Vector2 = sweep.constrain(node, first, first + down, true)
    check(first.is_equal_approx(shallow + down) and second.is_equal_approx(shallow + 2.0 * down),
        "full level and body sweep permits two downward steps out of a pre-existing shallow overlap")
    var diagonal := Vector2(60, 25)
    var blocked: Vector2 = sweep.constrain(node, shallow, shallow + diagonal, true)
    check(blocked.x > shallow.x + 1 and blocked.x < 156,
        "a separate solid body still blocks a dive made during the same release")
    for rejected in [Vector2(45, 1), Vector2(3, -2), Vector2(10, 0)]:
        check(sweep.constrain(node, shallow, shallow + rejected, true) == shallow,
            "shallow escape must follow the real step and leave downwards instead of sliding or turning into the shelf")
    var deep := Vector2(100, 172)
    node.position = deep
    check(sweep.constrain(node, deep, deep + Vector2(3, 30), true) == deep,
        "thickness does not increase allowable initial overlap")
    var below := Vector2(100, 212)
    node.position = below
    var into: Vector2 = sweep.constrain(node, below, below + Vector2(0, -100), true)
    check(into.y >= 199 and into.y < below.y, "shallow release does not enable entry from outside")
    # Drive the production active phase and the real catalog flag, rather
    # than testing only the sweep parameter in isolation.
    var live := Enemy.new()
    live.configure({"id":"shallow_release_fixture", "kind":"wax_bee", "hp":5}, "")
    host.add_child(live)
    live.hurtbox_size = Vector2(20, 40)
    live.hurtbox_offset = Vector2(0, -20)
    live.state = "active"
    live.attack_start_position = shallow
    live.attack_target = shallow + Vector2(8, 20)
    live.state_timer = 1.0
    live.active_attack = live.ai_commands[0].duplicate(true)
    live.active_attack["active"] = 1.0
    live.position = shallow
    live._update_active(.25)
    check(live.position.is_equal_approx(shallow + down),
        "authored opt-in travels through active phase, collision sweep, level and resident body")
    live.free()
    host.free()


func _check_vault_sweep_passes_real_player_body() -> void:
    var stage := MotionStage.new()
    root.add_child(stage)
    var target := Target.new()
    stage.add_child(target)
    target.add_to_group("player")
    target.collision_layer = 1
    var collider := CollisionShape2D.new()
    var player_shape := RectangleShape2D.new()
    player_shape.size = Vector2(34, 84)
    collider.shape = player_shape
    collider.position.y = -42
    target.add_child(collider)
    target.position = Vector2(24, 0)
    await physics_frame
    await physics_frame

    # 1. Ordinary ground vault ascent across a close/jumping player body: no stall, no fake ceiling.
    var rising := enemy(stage, "vault")
    rising.position = Vector2(0, 0)
    rising.attack_start_position = Vector2(0, 0)
    rising.active_attack.merge({"land_on_rise_block": true, "lunge_speed": 300.0, "jump_height": 110.0, "active": 0.6}, true)
    rising.state_timer = 0.6
    for step in range(8):
        rising._update_active(1.0 / 60.0)
    check(rising.position.x > 36.0 and rising.position.y < -50.0 and not rising.vault_rise_blocked,
        "vault ascent crosses a real player collider without stalling or faking a ceiling hit")
    rising.free()

    # 2. Ordinary ground vault descent + recovery landing directly through the player body.
    target.position = Vector2(0, 0)
    var falling := enemy(stage, "vault")
    falling.position = Vector2(0, -140)
    falling.attack_start_position = Vector2(0, 0)
    falling.attack_elapsed = 0.35
    falling.state_timer = 0.25
    falling.active_attack.merge({"lunge_speed": 0.0, "jump_height": 140.0, "active": 0.6}, true)
    target.hits = 0
    for step in range(16):
        if falling.state != "active":
            break
        falling._update_active(1.0 / 60.0)
    check(falling.state == "recover" and is_zero_approx(falling.position.y) and target.hits == 1,
        "ordinary vault descent and recovery snap land cleanly through the player body")
    falling.free()

    # 3. Boss vault descent and mid-vault Phase 2 transition both pass through the player body.
    var boss_vault := enemy(stage, "vault")
    boss_vault.is_boss = true
    boss_vault.max_hp = 100
    boss_vault.hp = 40
    boss_vault.battle_phase = 1
    boss_vault.position = Vector2(0, -140)
    boss_vault.attack_start_position = Vector2(0, 0)
    boss_vault.attack_elapsed = 0.45
    boss_vault.state_timer = 0.25
    boss_vault.active_attack.merge({"lunge_speed": 0.0, "jump_height": 140.0, "active": 0.6}, true)
    boss_vault._update_active(1.0 / 60.0)
    check(boss_vault.position.y > -105.0, "Boss vault active descent passes into player collider space without stalling")
    boss_vault.position = Vector2(0, -150)
    boss_vault._check_boss_phase_transition()
    check(boss_vault.battle_phase == 2 and is_zero_approx(boss_vault.position.y),
        "Boss mid-vault phase transition lands on the floor instead of hovering on the player")
    boss_vault.free()

    # 4. Non-vault lunge still stops at the player body (preserving directional guard), and non-player bodies still block vaults.
    var sweep := preload("res://scripts/enemy_motion_sweep.gd")
    var probe := enemy(stage, "lunge")
    probe.position = Vector2(0, -150)
    var landing := Vector2(0, -2)
    check(sweep.constrain(probe, probe.global_position, landing).y < -80.0,
        "non-vault movement still stops at the registered player collider")
    check(sweep.constrain(probe, probe.global_position, landing, false, true).is_equal_approx(landing),
        "vault opt-in crosses the registered player collider")
    target.remove_from_group("player")
    check(sweep.constrain(probe, probe.global_position, landing, false, true).y < -80.0,
        "the same physical body blocks a vault once it is not in the player group")
    probe.free()
    stage.free()


func _check_flight_dive_release() -> void:
    var host := MotionStage.new()
    root.add_child(host)
    for species in ["bronze_moth", "bell_mote", "summoned_page", "wax_bee", "falling_clapper"]:
        var node := Enemy.new()
        node.configure({"id":"hover_release_fixture", "kind":species, "hp":5}, "")
        host.add_child(node)
        var dive: Dictionary = {}
        for candidate: Dictionary in node.ai_commands:
            if candidate.get("type") == "dive":
                dive = candidate
                break
        _check_release_fixture(node, dive, species)
    host.free()


func _check_release_fixture(node: Enemy, dive: Dictionary, species: String) -> void:
    check(not dive.is_empty() and node.locomotion == "flight", "real flight dive: " + species)
    if dive.is_empty():
        return
    node.state = "windup"
    node.state_timer = .01
    node.active_attack = dive
    node.attack_start_position = Vector2(9, 0)
    node.attack_target = Vector2(100, 90)
    node.attack_direction = 1
    node.position = Vector2(30, 17)
    node._update_windup(.02)
    check(node.state == "active" and node.attack_start_position == Vector2(30, 17)
        and node.attack_target == Vector2(100, 90) and node.attack_direction == 1,
        "first dive starts from the current hover while keeping aim and direction: " + species)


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


func _check_authored_returning_projectile_spread() -> void:
    var arena := Node2D.new()
    root.add_child(arena)
    var wheel := enemy(arena, "projectile")
    var profiles: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/original_creature_combat.json"))
    var authored: Dictionary = {}
    for move: Dictionary in profiles.get("echo_waterwheel_knight", {}).get("elite", {}).get("attacks", []):
        if move.get("id") == "echo_wheel_elite":
            authored = move
            break
    check(not authored.is_empty(), "real returning twin-wheel command is available")
    if authored.is_empty():
        arena.free()
        return
    for side in [-1, 1]:
        wheel.attack_direction = side
        wheel.attack_target = Vector2(250 * side, -50)
        var origin := wheel.global_position + Vector2(side * 18, -22)
        var aim := (wheel.attack_target - origin).normalized()
        wheel._spawn_command_effects(authored, false)
        var shots: Array[Node] = []
        for shot in get_nodes_in_group("hostile_attack"):
            if shot.owner_actor == wheel:
                shots.append(shot)
        check(shots.size() == 2, "twin wheels release exactly two actual projectiles")
        if shots.size() == 2:
            var left: Vector2 = shots[0].velocity
            var right: Vector2 = shots[1].velocity
            var half := float(authored.get("spread")) * .5
            var speed := float(authored.get("projectile_speed"))
            check(left.normalized().is_equal_approx(aim.rotated(-half)) and right.normalized().is_equal_approx(aim.rotated(half)),
                "both headings match the authored spread about the locked aim, facing %d" % side)
            check(is_equal_approx(left.length(), speed) and is_equal_approx(right.length(), speed),
                "authored angular spread preserves projectile speed")
            check(shots[0].returning and shots[1].returning, "both departing projectiles still return")
        for shot in shots:
            shot.free()
    arena.free()


func _check_corridor_heavy_roll_bounds() -> void:
    var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/demo_ch01_moss_bell_court.json"))
    var e09: Dictionary = {}
    for spec: Dictionary in data.get("enemy_spawns", []):
        if spec.get("id") == "E09":
            e09 = spec
            break
    check(e09.get("kind") == "corridor_heavy",
        "E09 still resolves to the corridor heavy species")
    var profiles: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/original_creature_combat.json"))
    var roll: Dictionary = {}
    for command: Dictionary in profiles.get("corridor_heavy", {}).get("attacks", []):
        if command.get("id") == "heavy_roll":
            roll = command
            break
    check(roll.get("recover_on_travel_block", false) and roll.get("type") == "lunge" and is_equal_approx(float(roll.get("recover", 0.0)), 1.1),
        "E09 uses the authored heavy roll and its full recovery")
    if roll.is_empty():
        return
    var arena := Node2D.new()
    root.add_child(arena)
    var target := Target.new()
    arena.add_child(target)
    target.add_to_group("player")
    for sign_value: int in [-1, 1]:
        var bound := 3350.0 if sign_value < 0 else 3627.2
        for move_id: String in ["heavy_roll", "other_lunge"]:
            var actor := enemy(arena, "lunge")
            actor.active_attack = roll.duplicate(true)
            actor.active_attack.id = move_id
            if move_id == "other_lunge":
                actor.active_attack.erase("recover_on_travel_block")
            actor.direction = sign_value
            actor.attack_direction = sign_value
            actor.spawn_position = Vector2(3530, 0)
            actor.leash_radius = 180.0
            actor.position.x = bound - 3.41 * sign_value
            actor.state_timer = .2116666667
            actor.set_platform_movement_bounds(3350.0, 3627.2)
            target.position = Vector2(bound + 48.0 * sign_value, 0)
            target.hits = 0
            actor._update_active(1.0 / 60.0)
            check(is_equal_approx(actor.position.x, bound) and actor.state == "active" and target.hits == 1,
                "E09 last partial roll step at either bank retains its swept hit")
            actor._update_active(1.0 / 60.0)
            if move_id == "heavy_roll":
                check(actor.state == "recover" and is_equal_approx(actor.state_timer, 1.1) and target.hits == 1,
                    "E09 roll first blocked step starts full recovery without a duplicate wound")
            else:
                check(actor.state == "active", "an unrelated lunge at the same bank is not canceled")
            actor.free()
    arena.free()


func _check_tongue_larva_edge_burrow() -> void:
    var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/demo_ch06_silent_crown_core.json"))
    var larva: Dictionary = {}
    for trial: Dictionary in data.get("optional_challenges", []):
        if trial.get("id") != "ch06_bell_tongue_trial":
            continue
        for foe: Dictionary in trial.get("enemies", []):
            if foe.get("id") == "CH06_N2":
                larva = foe
                break
    var profiles: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/original_creature_combat.json"))
    var burrow: Dictionary = {}
    for attack: Dictionary in profiles.get("echo_moss_larva", {}).get("attacks", []):
        if attack.get("id") == "echo_larva_burrow":
            burrow = attack
            break
    check(larva.get("kind") == "echo_moss_larva" and burrow.get("type") == "lunge" and burrow.get("recover_on_travel_block", false),
        "tongue trial keeps its real larva and authored burrow")
    if larva.is_empty() or burrow.is_empty():
        return
    var stage := Node2D.new()
    root.add_child(stage)
    var target := Target.new()
    stage.add_child(target)
    target.add_to_group("player")
    target.position = Vector2(2905.2, 0)
    var cap := 2857.2
    for move_id: String in ["echo_larva_burrow", "other_lunge"]:
        var actor := enemy(stage, "lunge")
        actor.active_attack = burrow.duplicate(true)
        actor.active_attack.id = move_id
        if move_id == "other_lunge":
            actor.active_attack.erase("recover_on_travel_block")
        actor.direction = 1
        actor.attack_direction = 1
        actor.position.x = cap - 2.59
        actor.spawn_position = Vector2(2760, 0)
        actor.leash_radius = 200.0
        actor.state_timer = .15
        actor.set_platform_movement_bounds(2540.0, cap)
        target.hits = 0
        actor._update_active(1.0 / 60.0)
        check(is_equal_approx(actor.position.x, cap) and actor.state == "active" and target.hits == 1,
            "tongue larva can still hit on the last real swept step")
        actor._update_active(1.0 / 60.0)
        if move_id == "echo_larva_burrow":
            check(actor.state == "recover" and is_equal_approx(actor.state_timer, float(burrow.recover)) and target.hits == 1,
                "tongue larva recovers on its first blocked burrow step without a duplicate wound")
        else:
            check(actor.state == "active", "the same barrier does not end unrelated attacks")
        actor.free()
    stage.free()


func _check_crown_nook_roll_recovery() -> void:
    var chapter: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/demo_ch01_moss_bell_court.json"))
    var spec: Dictionary = {}
    for trial: Dictionary in chapter.get("optional_challenges", []):
        if trial.get("id") != "ch01_crown_nook_trial":
            continue
        for entry: Dictionary in trial.get("enemies", []):
            if entry.get("id") == "CH01_N1":
                spec = entry
                break
    check(bool(spec.get("elite", false)) and spec.get("kind") == "corridor_heavy",
        "the Crown Nook elite still resolves to the corridor heavy species")
    var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/original_creature_combat.json"))
    var roll: Dictionary = {}
    for entry: Dictionary in catalog.get("corridor_heavy", {}).get("attacks", []):
        if entry.get("id") == "heavy_roll":
            roll = entry
            break
    if roll.is_empty() or not roll.get("recover_on_travel_block", false):
        check(false, "the trial retains its authored heavy roll")
        return
    var arena := Node2D.new()
    root.add_child(arena)
    var target := Target.new()
    arena.add_child(target)
    target.add_to_group("player")
    for sign_value: int in [-1, 1]:
        var actor := enemy(arena, "lunge")
        actor.active_attack=roll.duplicate(true)
        actor.attack_direction=sign_value
        actor.direction=sign_value
        actor.state_timer=.38
        actor.set_platform_movement_bounds(0.0, 80.0)
        var bound := 0.0 if sign_value<0 else 80.0
        actor.position.x=bound-1.43*sign_value
        target.position=Vector2(bound+48.0*sign_value, 0.0)
        target.hits=0
        actor._update_active(1.0/60.0)
        check(is_equal_approx(actor.position.x, bound) and actor.state=="active" and target.hits==1,
            "the trial heavy's last moving step still makes one real contact")
        actor._update_active(1.0/60.0)
        check(actor.state=="recover" and is_equal_approx(actor.state_timer, 1.1) and actor.recovery_velocity_x==0.0 and target.hits==1,
            "the trial heavy recovers at its first blocked roll tick without a duplicate wound")
        actor.free()
    arena.free()

func _check_page_combo_travel(stage: Node2D, target: Target) -> void:
    var chapter: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/demo_ch03_saltwhite_archive.json"))
    for id: String in ["E04", "E07", "E14"]:
        var spawn: Dictionary = {}
        for entry: Dictionary in chapter.get("enemy_spawns", []):
            if entry.get("id") == id:
                spawn = entry
                break
        var configured := Enemy.new()
        configured.configure(spawn, "")
        var combo: Dictionary = {}
        var feint: Dictionary = {}
        var flurry: Dictionary = {}
        for attack: Dictionary in configured.ai_commands:
            match attack.get("id"):
                "page_combo": combo = attack
                "page_feint": feint = attack
                "page_elite_flurry": flurry = attack
        var recover := 1.15 if id == "E04" else 0.7
        check(combo.get("recover_on_travel_block") == true and combo.get("recover") == recover, id + " inherits shared travel policy without changing recovery")
        check(not feint.is_empty() and not feint.has("recover_on_travel_block"), id + " short feint unchanged")
        if id == "E04":
            check(combo.get("start_cooldown") == 1.6, "opening cooldown remains authored")
        if id == "E14":
            check(not flurry.is_empty() and not flurry.has("recover_on_travel_block"), "elite flurry unchanged")
        configured.free()
        if combo.is_empty():
            continue
        for side: int in [-1, 1]:
            for at_edge: bool in [false, true]:
                var actor := enemy(stage, "combo")
                actor.active_attack = combo.duplicate(true)
                actor.attack_direction = side
                actor.direction = side
                actor.state_timer = float(combo.active)
                actor.set_platform_movement_bounds(-80.0, 80.0)
                actor.position.x = side * (80.0 if at_edge else 79.0)
                target.position = Vector2(side * 155.0, 0)
                target.hits = 0
                actor._update_active(1.0 / 60.0)
                if not at_edge:
                    check(actor.state == "active" and is_equal_approx(actor.position.x, side * 80.0) and target.hits == 1,
                        id + " final moving step keeps real contact")
                    actor._update_active(1.0 / 60.0)
                check(actor.state == "recover" and is_equal_approx(actor.state_timer, recover) and actor.recovery_velocity_x == 0.0 and target.hits == 1,
                    id + " first blocked step keeps valid contact once and enters original recovery")
                actor.free()
        if id != "E04":
            continue
        var open := enemy(stage, "combo")
        open.active_attack = combo.duplicate(true)
        open.attack_direction = 1
        open.state_timer = float(combo.active)
        target.hits = 0
        for tick: int in range(34):
            target.position = open.position + Vector2(75.0, 0.0)
            if open.state == "active":
                open._update_active(1.0 / 60.0)
        check(open.state == "recover" and is_equal_approx(open.position.x, 96.25) and target.hits > 1,
            "clear terrain preserves full combo distance and successive valid beats")
        open.free()
