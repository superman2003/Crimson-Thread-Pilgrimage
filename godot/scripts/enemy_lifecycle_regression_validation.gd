extends SceneTree
## Asset-independent adversarial lifecycle probes against the production scripts.
const ENEMY = preload("res://scripts/enemy_actor.gd")
const EFFECT = preload("res://scripts/enemy_attack_effect.gd")
const DUMMY = preload("res://scripts/enemy_dummy.gd")
const LIFECYCLE = preload("res://scripts/enemy_lifecycle.gd")
const ENGAGEMENT = preload("res://scripts/enemy_engagement.gd")
const POLICY = preload("res://scripts/combat_visual_policy.gd")
const ART = preload("res://scripts/hand_drawn_assets.gd")
const RETIRE = preload("res://scripts/audio_retirement.gd")
var failures := 0
var checks := 0
var deaths := 0

class PitchProbeEnemy extends "res://scripts/enemy_actor.gd":
    var sfx_calls: Array = []
    func _play_sfx(audio_key: String, volume_db: float = -6.0, pitch_scale: float = 1.0, voice_priority: int = 1) -> void:
        sfx_calls.append({"key": audio_key, "volume": volume_db, "pitch": pitch_scale, "priority": voice_priority})

class Target extends CharacterBody2D:
    var ui_input_locked := false
    var hits := 0
    var snares := 0
    var callback := Callable()
    func take_damage(_amount: int, _point: Vector2, _blockable: bool = true) -> bool:
        hits += 1
        if callback.is_valid():
            var action := callback
            callback = Callable()
            action.call()
        return true
    func apply_snare(_seconds: float) -> void:
        snares += 1

class OptionalTarget extends CharacterBody2D:
    # Minimal valid combat target: UI-lock state is intentionally absent.
    var hits := 0
    func take_damage(_amount: int, _point: Vector2, _blockable: bool = true) -> bool:
        hits += 1
        return true

class OptionalVictim extends Node2D:
    # Minimal enemy target: dying state is intentionally absent.
    var hits := 0
    func take_hit(_amount: int, _direction: int) -> void:
        hits += 1

class Victim extends Node2D:
    var dying := false
    var hits := 0
    var callback := Callable()
    func take_hit(_amount: int, _direction: int) -> void:
        hits += 1
        if callback.is_valid():
            var action := callback
            callback = Callable()
            action.call()

class Owner extends Node2D:
    var dying := false
    var resident := true
    func world_residency_active() -> bool:
        return resident

func _initialize() -> void:
    call_deferred("_run")

func _check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        push_error("FAIL: " + label)
    else:
        print("PASS: " + label)

func _new_effect(stage: Node, owner_node: Node2D = null):
    var effect = EFFECT.new()
    effect.owner_actor = owner_node
    effect.effect_kind = "pool"
    stage.add_child(effect)
    effect.set_physics_process(false)
    return effect

func _run() -> void:
    var stage := Node2D.new()
    root.add_child(stage)
    var target := Target.new()
    stage.add_child(target)
    target.add_to_group("player")
    target.position = Vector2(0, 42)
    var effect = _new_effect(stage)
    effect.snare = 1
    target.callback = func(): effect._physics_process(0.01)
    effect._physics_process(0.01)
    effect._physics_process(0.01)
    _check(target.hits == 1 and target.snares == 1, "hazard consumes damage before reentrant callback and never repeats")
    effect.cancel()
    effect.cancel()
    effect._physics_process(0.01)
    _check(target.hits == 1 and not effect.is_in_group("hostile_attack") and not effect.visible, "cancel is immediate, idempotent and terminal")
    effect = _new_effect(stage)
    effect.snare = 1
    target.callback = func(): effect.cancel()
    effect._physics_process(0.01)
    _check(target.snares == 1, "damage-triggered cancellation prevents a late snare")
    effect = _new_effect(stage)
    effect.queue_free()
    effect._physics_process(0.01)
    _check(target.hits == 2, "queued effect cannot damage before deferred free")
    var owner_node := Owner.new()
    stage.add_child(owner_node)
    effect = _new_effect(stage, owner_node)
    owner_node.free()
    effect._physics_process(0.01)
    _check(effect.cancelled and target.hits == 2, "freed owner cancels hazard")
    owner_node = Owner.new()
    stage.add_child(owner_node)
    effect = _new_effect(stage, owner_node)
    stage.remove_child(owner_node)
    effect._physics_process(0.01)
    _check(effect.cancelled, "detached owner cancels hazard")
    owner_node.free()
    owner_node = Owner.new()
    stage.add_child(owner_node)
    effect = _new_effect(stage, owner_node)
    owner_node.resident = false
    effect._physics_process(0.01)
    _check(effect.cancelled, "nonresident owner cannot retain offscreen hazard")
    effect = _new_effect(stage)
    effect.arm_delay = 0.1
    target.ui_input_locked = true
    effect._physics_process(1.0)
    _check(effect.age == 0 and target.hits == 2, "UI pause freezes warning clock and damage")
    target.ui_input_locked = false
    effect._physics_process(0.05)
    _check(target.hits == 2, "warning remains safe after resume")
    effect._physics_process(0.06)
    _check(target.hits == 3, "warning resumes and arms once")
    effect.cancel()
    effect = _new_effect(stage)
    effect.duration = 0.01
    effect._physics_process(0.02)
    _check(effect.cancelled and not effect.is_in_group("hostile_attack"), "natural expiry uses same terminal path")
    var enemy = ENEMY.new()
    stage.add_child(enemy)
    enemy.set_physics_process(false)
    enemy.ai_commands = [{"id": "test", "start_cooldown": 0.75}]
    enemy.cooldowns = {"test": 8.0, "stale": 99.0}
    enemy.battle_phase = 2
    enemy.phase_pause = 0.9
    enemy.attack_elapsed = 1
    enemy.trail_clock = 1
    var pending = enemy._effect("pool", Vector2.ZERO, Vector2.ZERO, {}, 3, 3)
    var tween: Tween = enemy._combat_tween()
    tween.tween_interval(5)
    enemy.reset_for_respawn()
    _check(pending.cancelled and enemy.owned_attack_effects.is_empty(), "respawn cancels previous encounter hazards")
    _check(enemy.battle_phase == 1 and enemy.phase_pause == 0 and enemy.attack_elapsed == 0 and enemy.trail_clock == 0, "respawn resets phase and attack clocks")
    _check(enemy.cooldowns == {"test": 0.75}, "respawn rebuilds configured initial cooldowns")
    _check(not tween.is_valid(), "respawn kills old pose and warning tweens")
    enemy.lure_timer = 2
    target.ui_input_locked = true
    enemy._physics_process(0.5)
    _check(enemy.lure_timer == 2 and enemy.combat_visuals_paused, "lured enemy still honors UI pause")
    enemy._on_body_entered(target)
    _check(target.hits == 3, "UI lock rejects contact callback")
    target.ui_input_locked = false
    enemy.died.connect(func(_id, _boss, _kind):
        deaths += 1
        if deaths == 1:
            enemy._begin_death_dissolve()
        enemy._on_body_entered(target))
    enemy.take_hit(999, 1)
    enemy.take_hit(999, 1)
    enemy._begin_death_dissolve()
    _check(deaths == 1 and target.hits == 3, "death is idempotent even when reward callback re-enters death/contact")
    _check(not enemy.is_in_group("enemy") and enemy.state == "dead" and enemy.active_attack.is_empty(), "dead enemy leaves targeting and attack state immediately")
    var dummy = DUMMY.new()
    stage.add_child(dummy)
    dummy.take_hit(999, 1)
    var dead_hp: int = dummy.hp
    dummy.take_hit(1, 1)
    dummy._on_body_entered(target)
    _check(dummy.hp == dead_hp and target.hits == 3 and not dummy.is_in_group("enemy"), "dummy death blocks late hit and contact callbacks")
    await process_frame
    _check(not enemy.monitoring and not enemy.monitorable, "deferred death disables both collision roles")
    _check(enemy._effect("pool", Vector2.ZERO, Vector2.ZERO, {}, 0, 1) == null, "dead owner cannot spawn a new trail hazard")
    var collision_enemy = ENEMY.new()
    collision_enemy.position = target.position
    stage.add_child(collision_enemy)
    collision_enemy.set_physics_process(false)
    var target_shape := CollisionShape2D.new()
    var rectangle := RectangleShape2D.new()
    rectangle.size = Vector2(20, 20)
    target_shape.shape = rectangle
    target.add_child(target_shape)
    target.callback = func(): collision_enemy.take_hit(999, 1)
    for index in range(4):
        await physics_frame
        await process_frame
    _check(collision_enemy.dying and not collision_enemy.monitoring, "lethal hit inside real physics contact callback defers collision changes safely")
    var snares_before := target.snares
    effect = _new_effect(stage)
    effect.position = target.position - Vector2(0, 42)
    effect.snare = 1
    target.callback = func(): effect.queue_free()
    effect._physics_process(0.01)
    _check(target.snares == snares_before, "damage-triggered queued removal also suppresses late snare")
    var victim := Victim.new()
    stage.add_child(victim)
    victim.add_to_group("enemy")
    effect = _new_effect(stage)
    effect.reflected = true
    victim.callback = func(): effect._physics_process(0.01)
    effect._physics_process(0.01)
    _check(victim.hits == 1 and effect.cancelled, "reflected hit is consumed before reentrant enemy callback")
    var melee_enemy = ENEMY.new()
    stage.add_child(melee_enemy)
    melee_enemy.set_physics_process(false)
    var hits_before := target.hits
    var command := {"type": "melee", "hit_width": 200, "hit_height": 200}
    target.callback = func(): melee_enemy._try_damage_player(command)
    melee_enemy._try_damage_player(command)
    _check(target.hits == hits_before + 1, "melee hit is consumed before reentrant damage callback")
    target.remove_from_group("player")
    var optional := OptionalTarget.new()
    optional.position = Vector2(0, 42)
    stage.add_child(optional)
    optional.add_to_group("player")
    melee_enemy.attack_has_hit = false
    melee_enemy._try_damage_player(command)
    _check(optional.hits == 1, "melee accepts target without optional UI-lock property")
    melee_enemy.contact_timer = 0
    melee_enemy._on_body_entered(optional)
    _check(optional.hits == 2, "contact accepts target without optional UI-lock property")
    var live_dummy = DUMMY.new()
    stage.add_child(live_dummy)
    live_dummy.set_physics_process(false)
    live_dummy._on_body_entered(optional)
    live_dummy._physics_process(0.01)
    _check(optional.hits == 3, "dummy movement and contact accept absent optional UI-lock property")
    var optional_owner := Node2D.new()
    stage.add_child(optional_owner)
    effect = _new_effect(stage, optional_owner)
    effect._physics_process(0.01)
    _check(optional.hits == 4, "effect accepts absent UI-lock and owner dying properties")
    effect.cancel()
    for enemy_node in get_nodes_in_group("enemy"):
        enemy_node.remove_from_group("enemy")
    var optional_victim := OptionalVictim.new()
    stage.add_child(optional_victim)
    optional_victim.add_to_group("enemy")
    effect = _new_effect(stage)
    effect.reflected = true
    effect._physics_process(0.01)
    _check(optional_victim.hits == 1, "reflected hit accepts absent optional dying property")
    optional_victim.remove_from_group("enemy")
    await _check_dissolve_slide_cues_stagger_and_plant(stage)
    RETIRE.retire_tree(stage)
    stage.queue_free()
    ART.frame_cache.clear()
    ART.textures.clear()
    preload("res://scripts/audio_director.gd")._stream_cache.clear()
    await process_frame
    await process_frame
    print("ENEMY_LIFECYCLE_REGRESSION checks=%d failures=%d" % [checks, failures])
    quit(0 if failures == 0 else 1)


func _check_dissolve_slide_cues_stagger_and_plant(stage: Node2D) -> void:
    # 1. Shader presentation_alpha: book_burrow 0.24, respawn restores 1.0, lethal dissolve fades smoothly after 4-frame hold.
    var mite = ENEMY.new()
    mite.configure({"id": "r3_burrow_alpha", "kind": "salt_bookmite", "hp": 10}, "")
    mite.position = Vector2(300, 300)
    stage.add_child(mite)
    mite.set_physics_process(false)
    var burrow_cmd := {}
    for cmd: Dictionary in mite.ai_commands:
        if cmd.get("id") == "book_burrow":
            burrow_cmd = cmd
    _check(not burrow_cmd.is_empty(), "salt_bookmite exposes book_burrow command")
    mite._pose_sprite("windup", burrow_cmd)
    var burrow_alpha_ok: bool = is_equal_approx(float(mite.sprite.modulate.a), 0.24) and not mite.flash_materials.is_empty()
    for mat in mite.flash_materials:
        burrow_alpha_ok = burrow_alpha_ok and is_equal_approx(float(mat.get_shader_parameter("presentation_alpha")), 0.24)
    _check(burrow_alpha_ok, "book_burrow windup drives shader presentation_alpha to 0.24")
    mite.reset_for_respawn()
    var restored_alpha_ok: bool = is_equal_approx(float(mite.sprite.modulate.a), 1.0)
    for mat in mite.flash_materials:
        restored_alpha_ok = restored_alpha_ok and is_equal_approx(float(mat.get_shader_parameter("presentation_alpha")), 1.0)
    _check(restored_alpha_ok, "reset_for_respawn restores shader presentation_alpha to 1.0")

    var before_scale: Vector2 = mite.sprite.scale
    var before_x: float = mite.global_position.x
    var contacts_before := get_nodes_in_group(POLICY.CONTACT_GROUP).size()
    mite.take_hit(999, 1)
    _check(is_equal_approx(float(mite.global_position.x), before_x) and float(mite.knockback_velocity) > 600.0,
        "lethal hit preserves 1.4x knockback velocity without same-frame teleport")
    var burst: Node = mite.get_node_or_null("EnemyDeathBurst")
    _check(burst != null and burst.is_in_group(POLICY.SECONDARY_GROUP) and not burst.is_in_group(POLICY.CONTACT_GROUP),
        "EnemyDeathBurst registers in SECONDARY_GROUP and never enters CONTACT_GROUP")
    _check(get_nodes_in_group(POLICY.CONTACT_GROUP).size() <= contacts_before + 1,
        "lethal hit adds at most one contact spark")
    var held_alpha_ok := true
    for _frame in range(4):
        await physics_frame
        var pa := float(mite.flash_materials[0].get_shader_parameter("presentation_alpha"))
        held_alpha_ok = held_alpha_ok and pa >= 0.92 and mite.sprite.scale == before_scale
    _check(held_alpha_ok, "death dissolve holds presentation_alpha >= 0.92 and constant scale across first 4 physics frames")
    await create_timer(0.32).timeout
    if is_instance_valid(mite) and not mite.is_queued_for_deletion():
        var mid_alpha := float(mite.flash_materials[0].get_shader_parameter("presentation_alpha"))
        _check(mid_alpha < 0.85 and mite.sprite.scale == before_scale,
            "death dissolve smoothly lowers shader presentation_alpha while keeping sprite scale constant")
        mite.queue_free()
    else:
        _check(true, "death dissolve completed and retired actor")

    # 2. 1.4x fatal knockback slide constrained by solid terrain + stationary hit chips without displacement.
    var wall := StaticBody2D.new()
    wall.collision_layer = 1
    wall.position = Vector2(380, 300)
    var wshape := CollisionShape2D.new()
    var wbox := RectangleShape2D.new()
    wbox.size = Vector2(20, 220)
    wshape.shape = wbox
    wall.add_child(wshape)
    stage.add_child(wall)
    var slider = ENEMY.new()
    slider.configure({"id": "r3_fatal_slide", "kind": "moss_larva", "hp": 2}, "")
    slider.leash_radius = 0.0
    slider.position = Vector2(300, 300)
    stage.add_child(slider)
    slider.set_physics_process(false)
    await physics_frame
    await physics_frame
    slider.take_hit(999, 1)
    for _step in range(25):
        slider._step_enemy(1.0 / 60.0)
    var motion_rect: Rect2 = slider.get_motion_rect()
    _check(slider.global_position.x > 320.0 and motion_rect.end.x <= wall.position.x - 10.0 + 0.6,
        "fatal knockback slides smoothly during dissolve and stops before solid terrain")
    slider.queue_free()
    wall.queue_free()
    await process_frame

    var turret = ENEMY.new()
    turret.configure({"id": "r3_stationary_chips", "kind": "spore_bellmaker", "hp": 10}, "")
    turret.position = Vector2(260, 300)
    stage.add_child(turret)
    turret.set_physics_process(false)
    var t_sprite_pos: Vector2 = turret.sprite.position
    var t_sprite_scale: Vector2 = turret.sprite.scale
    turret.take_hit(1, 1)
    var chips: Node = turret.get_node_or_null("EnemyHitChips")
    _check(chips != null and chips.is_in_group(POLICY.SECONDARY_GROUP) and not chips.is_in_group(POLICY.CONTACT_GROUP),
        "stationary enemy nonlethal hit spawns EnemyHitChips in SECONDARY_GROUP")
    _check(turret.sprite.position == t_sprite_pos and turret.sprite.scale == t_sprite_scale,
        "stationary enemy hit chips never alter sprite position or scale")
    turret.take_hit(999, 1)
    _check(is_zero_approx(turret.knockback_velocity), "stationary enemy fatal hit does not slide off its perch")
    turret.queue_free()

    # 3. EnemyStatusCues: zero-pixel hidden when idle, visible per status, pauses on UI lock, clears on death/respawn.
    var cued = ENEMY.new()
    cued.configure({"id": "r3_status_cues", "kind": "moss_larva", "hp": 10}, "")
    cued.position = Vector2(260, 300)
    stage.add_child(cued)
    cued.set_physics_process(false)
    var cues: Node2D = cued.status_cues
    _check(cues != null and cues.z_index == 74 and cues.z_index < POLICY.CONTACT_Z and not cues.has_active_cues() and not cues.visible,
        "EnemyStatusCues starts hidden with zero active cues below CONTACT_Z")
    cued.apply_salt_mark(3.0)
    cues._process(0.05)
    _check(cues.has_active_cues() and cues.visible, "EnemyStatusCues activates for salt_mark_timer")
    cued.extend_salt_mark_once(1.5)
    cued.apply_snare(2.0)
    cued.apply_target_interference(2.0)
    cued.lure_timer = 1.5
    cued.poise_timer = 1.2
    cues._process(0.05)
    var clock_before: float = cues._clock
    cued._set_combat_visuals_paused(true)
    cues._process(0.25)
    _check(is_equal_approx(cues._clock, clock_before), "EnemyStatusCues freezes clock when combat_visuals_paused")
    cued._set_combat_visuals_paused(false)
    cued.reset_for_respawn()
    _check(not cues.has_active_cues() and not cues.visible, "reset_for_respawn clears and hides EnemyStatusCues")
    cued.apply_salt_mark(3.0)
    cued.consume_salt_mark()
    _check(cues.has_active_cues() and cues.visible, "consume_salt_mark triggers brief salt burst cue")
    cued.take_hit(999, 1)
    _check(not cues.has_active_cues() and not cues.visible, "death immediately clears and hides EnemyStatusCues")
    cued.queue_free()

    # 4. Multi-enemy 0.28s stagger gate, duo-elite stagger, single-elite cut-in, flight spacing, and off-screen ranged gate.
    for old_player in get_nodes_in_group("player"):
        old_player.remove_from_group("player")
    var probe_player := Target.new()
    probe_player.position = Vector2(400, 300)
    stage.add_child(probe_player)
    probe_player.add_to_group("player")
    var g1 = ENEMY.new()
    g1.configure({"id": "r3_stagger_1", "kind": "gear_sentinel", "hp": 10}, "")
    g1.position = Vector2(350, 300)
    stage.add_child(g1)
    g1.set_physics_process(false)
    var g2 = ENEMY.new()
    g2.configure({"id": "r3_stagger_2", "kind": "gear_sentinel", "hp": 10}, "")
    g2.position = Vector2(450, 300)
    stage.add_child(g2)
    g2.set_physics_process(false)
    g1.attack_desire = 5.0
    g2.attack_desire = 5.0
    _check(g1._try_start_attack(probe_player) and g1.state == "windup" and is_zero_approx(g1.windup_elapsed),
        "first ordinary attacker starts windup with windup_elapsed = 0")
    _check(not g2._try_start_attack(probe_player) and g2.waiting_for_turn and g2.last_ai_decision == "wait_turn",
        "second ordinary attacker defers during 0.28s stagger window")
    g1._update_windup(0.30)
    _check(g2._try_start_attack(probe_player) and g2.state == "windup",
        "second ordinary attacker starts cleanly once 0.28s stagger window elapses")
    var e1 = ENEMY.new()
    e1.configure({"id": "r3_duo_e1", "kind": "gear_sentinel", "hp": 10, "elite": true}, "")
    e1.position = Vector2(360, 300)
    stage.add_child(e1)
    e1.set_physics_process(false)
    e1.attack_desire = 5.0
    _check(e1._try_start_attack(probe_player) and e1.state == "windup",
        "single elite cuts ahead even while two ordinary allies are mid-attack")
    var e2 = ENEMY.new()
    e2.configure({"id": "r3_duo_e2", "kind": "gear_sentinel", "hp": 10, "elite": true}, "")
    e2.position = Vector2(440, 300)
    stage.add_child(e2)
    e2.set_physics_process(false)
    e2.attack_desire = 5.0
    _check(not e2._try_start_attack(probe_player) and e2.waiting_for_turn,
        "second elite in duo defers during 0.28s stagger after first elite windup")
    e1._update_windup(0.30)
    _check(e2._try_start_attack(probe_player) and e2.state == "windup",
        "second elite in duo starts cleanly after 0.28s stagger elapses")
    for n in [g1, g2, e1, e2]:
        n.remove_from_group("enemy")
        n.queue_free()

    var f1 = ENEMY.new()
    f1.configure({"id": "r3_fly_1", "kind": "bronze_moth", "hp": 6}, "")
    f1.position = Vector2(480, 260)
    stage.add_child(f1)
    f1.set_physics_process(false)
    var f2 = ENEMY.new()
    f2.configure({"id": "r3_fly_2", "kind": "bronze_moth", "hp": 6}, "")
    f2.position = Vector2(510, 260)
    stage.add_child(f2)
    f2.set_physics_process(false)
    _check(ENGAGEMENT.ally_queue_offset(f2, probe_player) > 0.0 and is_zero_approx(ENGAGEMENT.ally_queue_offset(f1, probe_player)),
        "ally_queue_offset separates stacked flyers on the same side")
    f1.remove_from_group("enemy"); f2.remove_from_group("enemy")
    f1.queue_free(); f2.queue_free()

    var sniper = ENEMY.new()
    sniper.configure({"id": "r3_offscreen_sniper", "kind": "kneeling_crossbowman", "hp": 6}, "")
    sniper.position = Vector2(960, 300)
    stage.add_child(sniper)
    sniper.set_physics_process(false)
    sniper.attack_desire = 5.0
    probe_player.position = Vector2(400, 300)
    var cam := Camera2D.new()
    cam.zoom = Vector2(1.25, 1.25)
    cam.position = Vector2(120, 300)
    stage.add_child(cam)
    cam.make_current()
    await process_frame
    _check(not sniper._try_start_attack(probe_player) and sniper.last_ai_decision == "offscreen_hold",
        "off-screen ranged non-Boss holds fire beyond active Camera2D viewport + 64px margin")
    sniper.position = Vector2(560, 300)
    _check(sniper._try_start_attack(probe_player) and sniper.state == "windup",
        "ranged enemy fires normally once inside active Camera2D viewport + 64px margin")
    sniper.reset_for_respawn()
    sniper.position = Vector2(960, 300)
    sniper.attack_desire = 5.0
    cam.enabled = false
    cam.queue_free()
    await process_frame
    _check(sniper._try_start_attack(probe_player) and sniper.state == "windup",
        "ranged attack defaults to allowed when no active Camera2D exists")
    sniper.remove_from_group("enemy")
    sniper.queue_free()

    # 5. face_after_plant inheritance, 10 authored minor/elite moves, wheel_charge unchanged, and hit SFX pitch variation.
    var inherited: Array = LIFECYCLE.inherit_species_motion_policy(
        [{"id": "chariot_charge", "type": "lunge", "recover": 1.15}],
        [{"id": "chariot_charge", "type": "lunge", "face_after_plant": 0.36}]
    )
    _check(is_equal_approx(float(inherited[0].get("face_after_plant", -1.0)), 0.36),
        "inherit_species_motion_policy copies face_after_plant for matching move")
    var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/original_creature_combat.json"))
    var expected_plant_ids := ["chariot_charge", "heavy_roll", "chariot_elite_drift", "wax_charge", "minor_lances", "wheel_elite_ride", "book_burrow", "larva_curl", "gear_elite_spin", "page_elite_flurry"]
    var found_plant := 0
    for kind_key in catalog:
        var entry: Dictionary = catalog[kind_key]
        var list: Array = entry.get("attacks", []).duplicate()
        list.append_array(entry.get("elite", {}).get("attacks", []))
        for cmd: Dictionary in list:
            var cid := String(cmd.get("id", ""))
            if cid in expected_plant_ids:
                found_plant += 1
                var plant := float(cmd.get("face_after_plant", -1.0))
                var rec := float(cmd.get("recover", 0.0))
                _check(plant >= 0.30 and plant <= 0.36 and rec - plant >= 0.45,
                    cid + " authors face_after_plant in [0.30, 0.36] with >= 0.45s punish window")
            elif cid == "wheel_charge":
                _check(not cmd.has("face_after_plant"), "wheel_charge remains without face_after_plant")
    _check(found_plant == 10, "all 10 long-recovery minor/elite moves author face_after_plant")

    var chariot = ENEMY.new()
    chariot.configure({"id": "r3_chariot_plant", "kind": "pilgrim_chariot", "hp": 10}, "")
    chariot.position = Vector2(500, 300)
    stage.add_child(chariot)
    chariot.set_physics_process(false)
    var charge_cmd := {}
    for cmd: Dictionary in chariot.ai_commands:
        if cmd.get("id") == "chariot_charge":
            charge_cmd = cmd
    chariot.direction = -1
    chariot.attack_direction = -1
    chariot.state = "recover"
    chariot.attack_recovery = true
    chariot.active_attack = charge_cmd
    chariot.state_timer = float(charge_cmd.get("recover", 1.15))
    probe_player.position = Vector2(640, 300)
    var turned_at := -1
    var rec_ticks := 0
    while chariot.state == "recover" and rec_ticks < 90:
        chariot._update_recover(1.0 / 60.0)
        rec_ticks += 1
        if chariot.state == "recover" and chariot.direction == 1 and turned_at < 0:
            turned_at = rec_ticks
            _check(chariot.attack_direction == -1, "chariot_charge plant reface preserves committed attack_direction")
    _check(turned_at >= 21 and turned_at <= 24 and rec_ticks >= 69 and rec_ticks <= 70,
        "chariot_charge refaces once after 0.36s plant while keeping full 1.15s recovery")
    chariot.remove_from_group("enemy")
    chariot.queue_free()

    var pitch_probe := PitchProbeEnemy.new()
    pitch_probe.configure({"id": "r3_pitch_probe", "kind": "moss_larva", "hp": 12}, "")
    pitch_probe.position = Vector2(300, 300)
    stage.add_child(pitch_probe)
    pitch_probe.set_physics_process(false)
    var seen_pitches := {}
    var range_ok := true
    for _hit in range(8):
        pitch_probe.sfx_calls.clear()
        pitch_probe.take_hit(1, 1)
        if not pitch_probe.sfx_calls.is_empty():
            var p := float(pitch_probe.sfx_calls[0].pitch)
            range_ok = range_ok and p >= 0.94 and p <= 1.06
            seen_pitches[snappedf(p, 0.001)] = true
    _check(range_ok and seen_pitches.size() >= 3, "nonlethal hit SFX varies pitch inside [0.94, 1.06]")
    pitch_probe.sfx_calls.clear()
    pitch_probe.take_hit(999, 1)
    _check(not pitch_probe.sfx_calls.is_empty() and pitch_probe.sfx_calls[0].key == "hit_kill" and is_equal_approx(float(pitch_probe.sfx_calls[0].pitch), 0.95),
        "lethal hit_kill SFX uses weighty 0.95 pitch")
    pitch_probe.queue_free()
    probe_player.queue_free()
