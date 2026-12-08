extends SceneTree
## Regular-enemy decisions: situational attack choice, non-banned repeats,
## seeded determinism, turn-taking, release lead, poise/backstep, awareness,
## patrol pauses and last-seen investigation. Fixture target, no Player scene.
const ENEMY := preload("res://scripts/enemy_actor.gd")
var checks := 0
var failures := 0
var stage: Node2D
var target: CharacterBody2D

func _initialize() -> void:
    call_deferred("run")

func check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        push_error(label)

func spawn(kind: String, id: String, x: float, elite := false) -> Area2D:
    var enemy: Area2D = ENEMY.new()
    var data := {"id": id, "kind": kind, "hp": 6, "damage": 1, "patrol": 80.0}
    if elite:
        data["elite"] = true
    enemy.configure(data, "")
    enemy.position = Vector2(x, 300)
    stage.add_child(enemy)
    enemy.set_physics_process(false)
    return enemy

func command(enemy: Area2D, attack_id: String) -> Dictionary:
    for item in enemy.ai_commands:
        if String(item.id) == attack_id:
            return item
    return {}

class FacingProbe extends "res://scripts/enemy_actor.gd":
    var flip_requests: Array[bool] = []

    func _set_sprite_flip(flip_value: bool) -> void:
        flip_requests.append(flip_value)
        super._set_sprite_flip(flip_value)


func clip_base(sprite: AnimatedSprite2D) -> String:
    return String(sprite.animation).trim_suffix("_left").trim_suffix("_right")


func check_regular_flight_hover() -> void:
    var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/original_creature_combat.json"))
    var observed: Array[String] = []
    for kind: String in catalog:
        if String(catalog[kind].get("locomotion", "")) != "flight":
            continue
        observed.append(kind)
        var flyer := FacingProbe.new()
        flyer.configure({"id":"hover_"+kind, "kind":kind, "hp":6}, "")
        flyer.position=Vector2(280,230)
        stage.add_child(flyer)
        flyer.set_physics_process(false)
        var sprite: AnimatedSprite2D = flyer.animated_sprite
        check(flyer.locomotion=="flight" and sprite!=null and sprite.sprite_frames.has_animation(&"idle"),kind+" binds its real flight profile and hover art")
        if sprite==null or not sprite.sprite_frames.has_animation(&"idle"):
            flyer.free()
            continue
        var preferred := float(flyer.ai_profile.get("preferred_range",135.0))
        for side: int in [-1,1]:
            flyer.position.x=280.0
            flyer.platform_min_x=230.0;flyer.platform_max_x=330.0
            target.position=flyer.position+Vector2(side*(preferred-40.0),0)
            var old_x: float=flyer.position.x
            flyer.flip_requests.clear()
            flyer._move_in_combat(1.0/60.0,target)
            check(flyer.last_ai_decision=="space" and (flyer.position.x-old_x)*side<0.0,kind+" retreats at its existing preferred range")
            check(clip_base(sprite)=="idle" and flyer.direction==side and bool(sprite.flip_h)==((side<0)!=flyer.sprite_faces_left),kind+" faces the player logically and visually during hover")
            check(flyer.flip_requests==[side<0],kind+" does not request a reverse flip during normal spacing")
            var frame := mini(3,sprite.sprite_frames.get_frame_count(sprite.animation)-1)
            sprite.set_frame_and_progress(frame,.25)
            target.position=flyer.position+Vector2(side*(preferred-10.0),0)
            flyer._move_in_combat(1.0/60.0,target)
            check(flyer.last_ai_decision=="threaten" and clip_base(sprite)=="idle" and sprite.frame==frame
                and is_equal_approx(sprite.frame_progress,.25),kind+" retains the hover clock between spacing and holding range")
            var edge := flyer.platform_max_x if side<0 else flyer.platform_min_x
            flyer.position.x=edge
            target.position=flyer.position+Vector2(side*(preferred-40.0),0)
            flyer.flip_requests.clear()
            flyer._move_in_combat(1.0/60.0,target)
            check(is_equal_approx(flyer.position.x,edge) and flyer.direction==side and clip_base(sprite)=="idle"
                and flyer.flip_requests==[side<0],kind+" retains hover on the territory edge with no intermediary flip")
        flyer.platform_min_x=-INF;flyer.platform_max_x=INF
        target.position=flyer.position+Vector2(-(preferred+45.0),0)
        var before: float=flyer.position.x
        flyer._move_in_combat(1.0/60.0,target)
        check(flyer.position.x<before and flyer.direction==-1 and clip_base(sprite)=="walk",kind+" keeps real approach travel art")
        var attack: Dictionary=flyer.ai_commands[0]
        flyer._begin_attack(attack)
        check(flyer.state=="windup" and flyer.attack_direction==-1 and clip_base(sprite)!="idle"
            and is_equal_approx(flyer.state_timer,float(attack.windup)),kind+" windup leaves hover without changing aim or timing")
        flyer.free()
    check(observed.size()==11,"all eleven authored flight species were exercised: "+str(observed))


func check_patrol_does_not_react_to_unseen_out_of_leash_target() -> void:
    var knight := spawn("waterwheel_knight", "patrol_awareness_edge", 1000.0, true)
    knight.leash_radius = 220.0
    knight.global_position.x = 965.0
    var previous_target := target.global_position
    target.global_position = Vector2(667.0, 300.0)
    check(knight.spawn_position.x == 1000.0 and knight._target_in_engage_window(target, 300.0)
        and not knight._target_inside_leash(target), "fixture: unseen target just inside moving awareness, beyond territory")
    check(not knight._should_return_to_spawn(target, 300.0),
        "unaware patrol does not turn toward home for a player outside its territory")
    knight.memory_timer = 1.0
    check(knight._should_return_to_spawn(target, 300.0), "recently engaged enemy still returns when target leaves territory")
    knight.memory_timer = 0.0
    knight.global_position.x = 775.0
    check(knight._should_return_to_spawn(null, 300.0), "enemy physically outside leash returns even without a target")
    target.global_position = previous_target
    knight.free()


func check_attack_margin_allows_attacks_without_pursuit() -> void:
    var previous_target := target.global_position
    const DT := 1.0 / 60.0
    for side: int in [-1, 1]:
        var leech := spawn("drain_leech", "soft_leash_%d" % side, 1000.0)
        leech.tactical_role = "patrol"
        leech.leash_radius = 220.0
        leech.platform_min_x = 890.0
        leech.platform_max_x = 1110.0
        var start_x := 1000.0 + side * 68.0
        leech.position.x = start_x
        target.position = Vector2(1000.0 + side * 250.0, 300.0)
        var leap := command(leech, "leech_leap")
        check(not leap.is_empty() and leech._target_inside_leash(target),
            "a short-deck leech can reach a target only through the attack margin (%d)" % side)
        leech.cooldowns["leech_leap"] = 1.0
        leech.memory_timer = 1.0
        leech.attack_desire = 1.0
        for frame in 12:
            leech._update_patrol_or_aggro(DT, target)
        check(leech.last_ai_decision == "leash:hold" and is_equal_approx(leech.position.x, start_x),
            "waiting for a leap does not chase out of its takeoff runway (%d)" % side)
        target.position.x = 1000.0 + side * 190.0
        leech._update_patrol_or_aggro(DT, target)
        check(leech.last_ai_decision == "advance" and (leech.position.x-start_x)*side > 0.0,
            "ordinary pursuit resumes inside the original territory (%d)" % side)
        leech.position.x = start_x
        target.position.x = 1000.0 + side * 250.0
        leech.cooldowns["leech_leap"] = 0.0
        leech._update_patrol_or_aggro(DT, target)
        check(leech.state == "windup" and leech.active_attack.get("id") == "leech_leap" and leech.attack_direction == side,
            "the existing attack selector can still commit the margin leap (%d)" % side)
        leech.free()
    target.global_position = previous_target


func check_long_attack_keeps_territory_awareness() -> void:
    var previous_target := target.global_position
    const DT := 1.0 / 60.0
    for side: int in [-1, 1]:
        var heavy := spawn("corridor_heavy", "long_attack_leash_" + str(side), 1000.0)
        heavy.leash_radius = 180.0
        heavy.platform_min_x = 880.0
        heavy.platform_max_x = 1120.0
        heavy.ai_profile["aggro_range"] = 320.0
        heavy.direction = side
        var roll := command(heavy, "heavy_roll")
        check(not roll.is_empty() and float(roll.get("windup", 0)) + float(roll.get("active", 0))
            + float(roll.get("recover", 0)) > heavy.TARGET_MEMORY_SECONDS,
            "territory fixture uses an authored roll longer than memory")
        if roll.is_empty():
            heavy.free()
            continue
        target.position = Vector2(1000.0 + side * 80.0, 300.0)
        heavy.memory_timer = heavy.TARGET_MEMORY_SECONDS
        heavy._begin_attack(roll)
        target.position = Vector2(1000.0 + side * 235.0, 300.0)
        for i in 240:
            if heavy.state == "patrol":
                break
            heavy._step_enemy(DT)
        check(heavy.completed_attack_count == 1 and absf(heavy.position.x - 1000.0) <= heavy.leash_radius
            and not heavy._target_inside_leash(target) and heavy._target_in_engage_window(target, 320.0),
            "long roll finishes with the actor inside and the target nearby outside territory (%d)" % side)
        check(heavy.last_ai_decision == "return",
            "tracked enemy returns home immediately after a long attack (%d)" % side)
        heavy._tick_timers(heavy.TARGET_MEMORY_SECONDS + DT)
        check(heavy.memory_timer == 0.0 and not heavy._should_return_to_spawn(target, 320.0),
            "memory still expires normally outside committed attacks (%d)" % side)
        heavy.free()
    target.global_position = previous_target


func run() -> void:
    stage = Node2D.new()
    root.add_child(stage)
    target = CharacterBody2D.new()
    target.add_to_group("player")
    target.position = Vector2(400, 300)
    stage.add_child(target)
    await process_frame

    check_regular_flight_hover()
    check_patrol_does_not_react_to_unseen_out_of_leash_target()
    check_long_attack_keeps_territory_awareness()
    check_attack_margin_allows_attacks_without_pursuit()

    # Situational scoring.
    var moth := spawn("bronze_moth", "ai_moth", 300)
    var dive := command(moth, "moth_dive")
    var dust := command(moth, "moth_dust")
    moth.last_player_command = "jump"
    target.position = Vector2(420, 180)
    check(moth._attack_candidate_score(dust, target) > moth._attack_candidate_score(dive, target), "airborne player draws the anti-air fan")
    var fan_only := spawn("bronze_moth", "ai_fog_fan", 300)
    fan_only.ai_commands = [command(fan_only, "moth_dust")]
    fan_only.apply_target_interference(1.0)
    check(fan_only._target_player() == null, "salt fog interrupts a fan-only ranged enemy")
    fan_only.interference_timer = 0.0
    check(fan_only._target_player() == target, "fan-only enemy resumes targeting after salt fog ends")
    target.position = Vector2(400, 300)
    var larva := spawn("moss_larva", "ai_larva", 330)
    # Use the production Player's fields: cooldown is recovery after a heal,
    # while heal_timer owns the actual channel, including interrupted heals.
    var healing_player:=preload("res://scripts/player_controller.gd").new()
    healing_player.heal_timer=.8;healing_player.heal_cooldown=0.0
    check(larva._read_player_command(healing_player)=="heal","AI recognises the real healing channel before cooldown begins")
    healing_player.heal_timer=0.0;healing_player.heal_cooldown=.4
    check(larva._read_player_command(healing_player)=="idle","a completed heal's cooldown is not another channel")
    healing_player.heal_cooldown=.3
    check(larva._read_player_command(healing_player)=="idle","an interrupted heal's cooldown is not channeling")
    healing_player.velocity=Vector2(-250,0)
    check(larva._read_player_command(healing_player).begins_with("run_"),"heal cooldown cannot mask the player's actual movement")
    healing_player.free()
    larva.last_player_command = "heal"
    check(larva._attack_candidate_score(command(larva, "larva_curl"), target) > larva._attack_candidate_score(command(larva, "larva_snap"), target), "healing player is punished by the lunge")
    var spearman := spawn("obsidian_spearman", "ai_spear", 300)
    check(spearman._attack_has_role(command(spearman, "obsidian_raise"), "anti_air"), "anti-air melee recognised from its mechanic")

    # Weighted choice: varied, never banned, seeded per spawn.
    var acolyte := spawn("bellroot_acolyte", "ai_acolyte", 330)
    acolyte.last_player_command = "idle"
    var pool: Array = acolyte.ai_commands.duplicate()
    var tally := {}
    var longest := 0
    var streak := 0
    var previous := ""
    for index in 300:
        var picked: Dictionary = acolyte._choose_attack(pool, target)
        var id := String(picked.id)
        tally[id] = int(tally.get(id, 0)) + 1
        acolyte.attack_repeat_count = acolyte.attack_repeat_count + 1 if id == acolyte.last_attack_id else 0
        acolyte.last_attack_id = id
        streak = streak + 1 if id == previous else 1
        longest = maxi(longest, streak)
        previous = id
    check(tally.size() == 2 and int(tally.values().min()) >= 60, "both attacks appear in a long fight: %s" % [tally])
    check(longest <= 4, "repeat penalty keeps streaks short (longest %d)" % longest)
    var twin_a := spawn("bellroot_acolyte", "ai_twin", 330)
    var twin_b := spawn("bellroot_acolyte", "ai_twin", 330)
    var same := true
    for index in 40:
        same = same and String(twin_a._choose_attack(pool, target).id) == String(twin_b._choose_attack(pool, target).id)
    check(same, "same spawn id makes the same choices (prebuilt and live stay in step)")

    # Turn-taking: two others mid-attack near the player.
    var busy_a := spawn("gear_sentinel", "ai_busy_a", 340)
    var busy_b := spawn("gear_sentinel", "ai_busy_b", 460)
    busy_a.state = "windup"
    busy_b.state = "active"
    var third := spawn("gear_sentinel", "ai_third", 350)
    third.attack_desire = 5.0
    check(not third._try_start_attack(target) and third.waiting_for_turn and third.last_ai_decision == "wait_turn", "third attacker waits for a turn")
    var elite := spawn("gear_sentinel", "ai_elite", 350, true)
    elite.attack_desire = 5.0
    check(elite._try_start_attack(target) and elite.state == "windup", "elite does not wait in line")
    busy_b.state = "patrol"
    elite.state = "patrol"
    check(third._try_start_attack(target) and not third.waiting_for_turn, "attacker slot frees for the next enemy")
    for node in [busy_a, busy_b, third, elite]:
        node.queue_free()
    await process_frame

    # Wind-up lead: aimed shot anticipates a running player, capped, then commits.
    var mote := spawn("bell_mote", "ai_mote", 150)
    target.position = Vector2(400, 300)
    target.velocity = Vector2(285, 0)
    mote.attack_target = target.global_position
    mote._aim_attack(command(mote, "mote_seek"), target)
    var lead: float = mote.attack_target.x - target.global_position.x
    check(lead > 20.0 and lead <= 140.0, "projectile leads a running player within the cap (%.1f px)" % lead)
    target.velocity = Vector2.ZERO
    mote._aim_attack(command(mote, "mote_seek"), target)
    check(is_equal_approx(mote.attack_target.x, target.global_position.x), "standing player is aimed at directly")
    var pooled := spawn("bellroot_acolyte", "ai_pool_aim", 300)
    pooled.attack_target = Vector2(10, 10)
    pooled._aim_attack(command(pooled, "root_bell_wave"), target)
    check(pooled.attack_target == Vector2(10, 10), "area attacks keep the spot they telegraph")
    mote.active_attack = command(mote, "mote_seek")
    mote.state = "windup"
    mote.state_timer = 0.01
    var committed: Vector2 = mote.attack_target
    target.position = Vector2(900, 300)
    mote._update_windup(0.02)
    check(mote.attack_target == committed, "release keeps the wind-up aim (dodging during the wind-up works)")
    target.position = Vector2(400, 300)

    # Poise and backstep.
    var fighter := spawn("moss_larva", "ai_fighter", 380)
    target.position = Vector2(440, 300)
    fighter.take_hit(1, 1)
    check(fighter.state == "recover", "first hit interrupts an ordinary enemy")
    fighter.take_hit(1, 1)
    check(absf(fighter.knockback_velocity) >= 559.0 and fighter.backstep_cooldown > 0.0, "second quick hit makes a close fighter hop clear")
    fighter.take_hit(1, 1)
    check(fighter.poise_timer > 0.0 and fighter.attack_desire >= fighter._attack_desire_threshold(), "chained hits grant poise and a retaliation")
    fighter.state = "windup"
    fighter.state_timer = 0.5
    fighter.take_hit(1, 1)
    check(fighter.state == "windup", "poised wind-up is not interrupted")
    var armored := spawn("page_duelist", "ai_armored", 380, true)
    armored.state = "active"
    armored.active_attack = command(armored, "page_elite_flurry")
    armored.take_hit(1, 1)
    check(armored.state == "active", "elite keeps its strike once begun")

    # Awareness-gated facing.
    var watcher := spawn("gear_sentinel", "ai_watch", 300)
    watcher.direction = -1
    target.position = Vector2(1400, 300)
    check(not watcher._is_aware_of(target), "distant player is not noticed")
    target.position = Vector2(420, 300)
    check(watcher._is_aware_of(target), "nearby player is noticed")

    # Patrol: pause at the turn, then reverse.
    var walker := spawn("moss_larva", "ai_walker", 300)
    target.position = Vector2(5000, 300)
    walker.position.x = walker.start_x + 81.0
    walker.patrol_direction = 1
    walker._patrol(0.016)
    check(walker.patrol_direction == -1 and walker.patrol_pause_timer > 0.0, "patrol turns with a pause")
    var paused_x: float = walker.position.x
    walker._patrol(0.016)
    check(is_equal_approx(walker.position.x, paused_x), "patrol stands still while pausing")

    var guard: Area2D = ENEMY.new()
    guard.configure({"id": "ai_guard", "kind": "obsidian_bellwheel", "hp": 4, "patrol": 80.0, "leash_radius": 55.0}, "")
    guard.position = Vector2(300, 300)
    stage.add_child(guard)
    guard.set_physics_process(false)
    var post: float = guard.position.x
    for tick in 120:
        guard._patrol(0.016)
    check(is_equal_approx(guard.position.x, post), "tight-leash guard holds its post instead of pacing")

    # Investigation of the last seen position.
    var hunter := spawn("moss_larva", "ai_hunter", 300)
    hunter.last_seen_position = Vector2(360, 300)
    hunter.memory_timer = 2.0
    var before: float = hunter.position.x
    hunter._update_patrol_or_aggro(0.1, null)
    check(hunter.last_ai_decision == "investigate" and hunter.position.x > before, "lost target is searched for at its last seen spot")
    hunter.memory_timer = 0.0
    hunter._update_patrol_or_aggro(0.1, null)
    check(hunter.last_ai_decision == "patrol", "search gives up after the memory window")

    await preload("res://scripts/spatial_enemy_alert_validation.gd").new().run(self, check)
    var audio := preload("res://scripts/audio_retirement.gd")
    audio.retire_tree(stage)
    stage.queue_free()
    await process_frame
    await process_frame
    check(await audio.drain(self), "enemy AI fixture releases its scene before exit")
    print("ENEMY_AI_BEHAVIOR checks=%d failures=%d" % [checks, failures])
    quit(0 if failures == 0 else 1)
