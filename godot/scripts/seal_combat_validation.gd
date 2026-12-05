extends SceneTree
var checks := 0
var failures := 0
func _initialize() -> void:
    call_deferred("_run")
func check(value: bool, label: String) -> void:
    checks += 1
    if not value:
        failures += 1
        push_error(label)
func frames(count: int) -> void:
    for i in count:
        await physics_frame
## Earlier hits start a wall-clock FeelKit hitstop; left active it scales
## Engine.time_scale to 0.05 and slows frame-counted physics checks on slow hosts.
func _end_hitstop() -> void:
    var feel := root.get_node_or_null("FeelKit")
    if feel != null and feel.has_method("cancel_hitstop"):
        feel.cancel_hitstop()
func _run() -> void:
    var floor := StaticBody2D.new()
    var shape := CollisionShape2D.new()
    var rectangle := RectangleShape2D.new()
    rectangle.size = Vector2(1800,20)
    shape.shape = rectangle
    floor.position = Vector2(0,10)
    floor.add_child(shape)
    root.add_child(floor)
    var player = load("res://scenes/Player.tscn").instantiate()
    root.add_child(player)
    await frames(8)
    player.set_physics_process(false)
    player.build_system = null
    player.apply_build_stats({"crest_id":"crimson", "crimson_repaired":true})
    player._basic_seal_hit()
    player._basic_seal_hit()
    player._basic_seal_hit()
    player._basic_seal_hit()
    check(player.line_stacks == 3, "line stack cap is three")
    player.energy = 100
    player.configure_selected_skill({"id":"cleave", "kind":"melee", "range":100, "energy_cost":25, "damage":2, "windup":0.12, "active":0.14, "recovery":0.2})
    check(player.cast_selected_skill(), "empowered thrust begins")
    check(not player.can_ignore_enemy_contact(Vector2(50,0)), "thrust grants no enemy contact immunity")
    check(player.energy == 75 and player.line_stacks == 0 and player.attack_range == 135, "thrust spends once and extends attack reach only")
    check(not player.cast_selected_skill(), "recovery cannot recast")
    check(player.velocity.x == 0, "empowerment never increases displacement")
    player._reset_traversal_state()
    player.skill_cooldown = 0
    player._basic_seal_hit()
    player._seal_tick(4)
    check(player.line_stacks == 0, "line expires without hits")
    player.apply_build_stats({"crest_id":"bell"})
    player.bell_guard_unlocked = true
    player.energy = 100
    for i in 3:
        player.guard_cooldown = 0
        player.hurt_timer = 0
        check(player._try_guard(), "guard starts with prepaid cost")
        player.take_damage(1, Vector2(100,0), true)
    check(player.bell_pressure == 2 and player.energy == 88, "precise guard caps pressure and cannot generate free energy")
    player.hurt_timer = 0
    player.guard_cooldown = 0
    player._try_guard()
    var before: int = player.hp
    player.take_damage(1, Vector2(100,0), false)
    check(player.hp == before - 1, "unblockable attack bypasses guard")
    player.hurt_timer = 0
    player.heal_stability_timer = 3
    before = player.hp
    player.take_damage(1, Vector2(100,0))
    check(player.hp == before - 1 and player.velocity == Vector2.ZERO and player.heal_stability_timer == 0, "healing stability prevents one knockback without preventing damage")
    player.apply_build_stats({"crest_id":"salt"})
    var enemy = load("res://scripts/enemy_actor.gd").new()
    enemy.configure({"id":"test", "hp":100, "kind":"moss_larva"}, "", false, {})
    enemy.position = Vector2(90,-20)
    root.add_child(enemy)
    enemy.set_physics_process(false)
    enemy.apply_salt_mark(5)
    enemy.extend_salt_mark_once(2)
    enemy.extend_salt_mark_once(2)
    check(enemy.salt_mark_timer == 7, "heal extends salt mark once only")
    check(enemy.consume_salt_mark() and not enemy.consume_salt_mark(), "salt mark consumed exactly once")
    enemy.apply_salt_mark(5)
    player._seal_heal_completed()
    check(enemy.salt_mark_timer == 7, "salt healing extends existing nearby mark")
    enemy.apply_trip(0.7)
    check(enemy.trip_timer > 0, "ordinary enemy trips")
    enemy.is_boss = true
    enemy.combat_resistance = {"trip_immune":true,"lure_immune":true,"snare_mult":0.35}
    enemy.trip_timer = 0
    enemy.apply_trip(1)
    enemy.investigate_lure(Vector2(100,0),2)
    enemy.apply_snare(2)
    check(enemy.trip_timer == 0 and enemy.lure_timer == 0 and is_equal_approx(enemy.snare_timer,0.7), "boss resists trip lure and receives weaker snare from explicit data")
    enemy.is_boss = false
    enemy.combat_resistance = {"trip_immune":false,"lure_immune":false,"snare_mult":1}
    enemy.apply_target_interference(2)
    enemy.investigate_lure(Vector2(150,-42),1)
    check(enemy.interference_timer == 2 and enemy.lure_timer == 1, "fog and lure have bounded enemy state")
    # Luring an enemy past the Player: the Player's own body between them must
    # not hide the lure (terrain still does, as for sight).
    var player_spot: Vector2 = player.global_position
    player.add_to_group("player")
    player.global_position = Vector2(170, 0)
    await frames(2)
    enemy.lure_timer = 0
    enemy.investigate_lure(Vector2(260,-42),1)
    var lured_past: bool = enemy.lure_timer == 1
    enemy.lure_position = Vector2(260,-42)
    var start_x: float = enemy.global_position.x
    enemy.position.x = 140
    enemy._update_patrol_or_aggro(0.1, null)
    check(lured_past and enemy.global_position.x > 140, "a Player between an enemy and its lure neither hides the lure nor stops the walk")
    enemy.position.x = start_x
    player.global_position = player_spot
    await frames(2)
    player.hp = 2
    player.energy = 53
    player.line_stacks = 3
    player.bell_pressure = 2
    player.dash_unlocked = true
    player.double_jump_unlocked = true
    player.apply_build_stats({"crest_id":"crimson"})
    check(player.hp == 2 and player.energy == 53, "switch does not refresh health or energy")
    check(player.line_stacks == 0 and player.bell_pressure == 0 and enemy.salt_mark_timer == 0, "switch clears temporary mechanisms and marks")
    check(player.dash_unlocked and player.double_jump_unlocked, "switch preserves permanent exploration abilities")
    var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/build_catalog.json"))
    for id in catalog.skills:
        catalog.skills[id]["id"] = id
    for id in catalog.tools:
        catalog.tools[id]["id"] = id
    enemy.reset_for_respawn()
    enemy.set_physics_process(false)
    enemy.hp = 100
    enemy.max_hp = 100
    enemy.position = Vector2(100,-20)
    player.global_position = Vector2.ZERO
    player.velocity = Vector2.ZERO
    player.hurt_timer = 0
    player._reset_traversal_state()
    player.skill_cooldown = 0
    player.energy = 100
    player.configure_selected_skill(catalog.skills.cleave)
    check(player.cast_selected_skill(), "actual catalog thrust starts")
    var enemy_before: int = enemy.hp
    player._update_attack(0.1)
    check(enemy.hp == enemy_before, "thrust preparation cannot hit")
    player._update_attack(0.12)
    check(enemy.hp < enemy_before and player.global_position.x > 0, "thrust active frame hits with real swept movement")
    _end_hitstop()
    player._reset_traversal_state()
    player.skill_cooldown = 0
    player.global_position = Vector2.ZERO
    player.velocity = Vector2.ZERO
    player.apply_build_stats({"crest_id":"salt"})
    enemy.global_position = Vector2(100,-20)
    enemy.clear_salt_mark()
    player.energy = 100
    player.configure_selected_skill(catalog.skills.needle)
    check(player.cast_selected_skill(), "actual needle starts")
    player._update_attack(float(catalog.skills.needle.windup) + 0.01)
    await frames(14)
    check(enemy.salt_mark_timer > 0 and player.energy == 80, "single target needle marks without self refund")
    player._reset_traversal_state()
    player.skill_cooldown = 0
    player.configure_selected_skill(catalog.skills.snare)
    check(player.cast_selected_skill(), "actual snare starts")
    player._update_attack(float(catalog.skills.snare.windup) + 0.01)
    await frames(2)
    check(enemy.salt_mark_timer == 0 and enemy.snare_timer > float(catalog.skills.snare.duration), "placed snare consumes salt mark for bounded extended control")
    player._reset_traversal_state()
    player.skill_cooldown = 0
    player.configure_selected_skill(catalog.skills.ward)
    check(player.cast_selected_skill(), "actual ward starts")
    player._update_attack(float(catalog.skills.ward.windup) + 0.01)
    check(player.guard_timer > 0, "ward guard begins only in active stage")
    player.hurt_timer = 0
    player.take_damage(1, Vector2(100,0))
    check(player.guard_timer == 0 and player.energy == 30, "ward blocks a prescribed forward hit without energy refund")
    player._reset_traversal_state()
    player.hurt_timer = 0
    player.skill_cooldown = 0
    player.apply_build_stats({"crest_id":"crimson", "crimson_repaired":true})
    player._basic_seal_hit()
    player._basic_seal_hit()
    player._basic_seal_hit()
    player.energy = 100
    player.configure_selected_skill(catalog.skills.crosscut)
    enemy.global_position = Vector2(-45,-20)
    enemy_before = enemy.hp
    check(player.cast_selected_skill(), "actual crosscut starts")
    var original_position: Vector2 = player.global_position
    player._update_attack(float(catalog.skills.crosscut.windup) + 0.01)
    check(enemy.hp < enemy_before and player.global_position == original_position and player.energy == 80, "crosscut covers rear with no displacement and refund below cost")
    _end_hitstop()
    player._reset_traversal_state()
    player.skill_cooldown = 0
    player.global_position = Vector2.ZERO
    player.velocity = Vector2.ZERO
    player.set_physics_process(true)
    await frames(3)
    player.set_physics_process(false)
    player.apply_build_stats({"crest_id":"bell"})
    player.bell_pressure = 2
    player.energy = 100
    player.configure_selected_skill(catalog.skills.shockwave)
    enemy.global_position = Vector2(100,-20)
    enemy_before = enemy.hp
    check(player.cast_selected_skill(), "grounded catalog shockwave starts")
    player._update_attack(float(catalog.skills.shockwave.windup) + 0.01)
    await frames(14)
    check(enemy.hp < enemy_before and player.bell_pressure == 0 and player.energy == 65, "shockwave consumes bell pressure and only paid energy")
    for field in get_nodes_in_group("player_snare_field"):
        field.queue_free()
    player._reset_traversal_state()
    player.hurt_timer = 0
    player.skill_cooldown = 0
    player.energy = 100
    enemy.global_position = Vector2(600,-20)
    check(player.cast_tool(catalog.tools.mine), "first finite groundtrap placed")
    player._reset_traversal_state()
    check(player.cast_tool(catalog.tools.mine), "second finite groundtrap placed")
    player._reset_traversal_state()
    check(not player.cast_tool(catalog.tools.mine), "third trap denied at instance cap")
    for trap in get_nodes_in_group("player_trap"):
        trap.queue_free()
    await frames(2)
    player._reset_traversal_state()
    check(player.cast_tool(catalog.tools.shard), "ballistic pot starts")
    var pot = root.get_child(root.get_child_count()-1)
    check(pot.ballistic_velocity.y < 0, "pot launches upward on an arc")
    pot.set_physics_process(false)
    pot.landed = true
    pot.global_position = Vector2(100,-5)
    pot.warning_timer = 0.35
    enemy.global_position = Vector2(100,-20)
    enemy_before = enemy.hp
    pot._physics_process(0.1)
    check(enemy.hp == enemy_before, "landed pot warns before explosion")
    pot._physics_process(0.26)
    check(enemy.hp < enemy_before and player.energy == 100, "warned pot explodes without energy return")
    pot.queue_free()
    player._reset_traversal_state()
    enemy.ai_commands = [{"type":"projectile"}]
    enemy.interference_timer = 0
    enemy.lure_timer = 0
    enemy.state = "patrol"
    check(player.cast_tool(catalog.tools.fog), "fog tool starts")
    await frames(2)
    check(enemy.interference_timer > 0 and enemy._target_player() == null, "fog denies ordinary ranged acquisition")
    player._reset_traversal_state()
    enemy.interference_timer = 0
    check(player.cast_tool(catalog.tools.lure), "lure tool starts")
    await frames(2)
    check(enemy.lure_timer > 0 and enemy._target_player() == null, "lure prompts bounded investigation")
    enemy._tick_timers(3.0)
    check(enemy._target_player() == player, "enemy can reacquire player after investigation")
    player._reset_traversal_state()
    player.guard_cooldown = 0
    player.hurt_timer = 0
    player.energy = 100
    player._try_guard()
    var practice_hp: int = player.hp
    check(player.practice_guard_contact(Vector2(100,0)) and player.hp == practice_hp and player.energy == 96, "practice precise guard cannot create health or energy")
    check(not player.practice_guard_contact(Vector2(100,0)), "practice without active guard is harmless")
    player.hurt_timer = 0
    player.guard_cooldown = 0
    player._try_guard()
    var effect = load("res://scripts/enemy_attack_effect.gd").new()
    effect.effect_kind = "wave"
    effect.position = player.global_position - Vector2(0,42)
    effect.set_meta("blockable", false)
    root.add_child(effect)
    effect.set_physics_process(false)
    effect._physics_process(0.01)
    check(player.hp == practice_hp - 1, "unblockable spawned effect bypasses guard consistently")
    effect.queue_free()
    player._reset_traversal_state()
    player.hp = 5
    player.death_timer = 0
    player.hurt_timer = 0
    player.skill_cooldown = 0
    player.energy = 100
    player.global_position = Vector2.ZERO
    player.velocity = Vector2.ZERO
    player.configure_selected_skill(catalog.skills.ward)
    check(player.cast_selected_skill(), "ward audit starts")
    check(is_equal_approx(player.attack_active_time, float(catalog.skills.ward.duration)), "guard effectiveness is represented by its active phase")
    var prepaid: int = player.energy
    player.take_damage(1,Vector2(100,0),false)
    check(player.attack_timer == 0 and player.guard_timer == 0 and player.energy == prepaid + player.energy_on_damage, "preparation interruption stops guard without refunding skill payment")
    player._reset_traversal_state()
    player.hurt_timer = 0
    player.skill_cooldown = 0
    var wall := StaticBody2D.new()
    var wall_shape := CollisionShape2D.new()
    var wall_rectangle := RectangleShape2D.new()
    wall_rectangle.size = Vector2(10,160)
    wall_shape.shape = wall_rectangle
    wall.position = Vector2(45,-80)
    wall.add_child(wall_shape)
    root.add_child(wall)
    await frames(2)
    enemy.global_position = Vector2(100,-20)
    enemy.lure_timer = 0
    enemy.state = "patrol"
    enemy.investigate_lure(Vector2(0,-42),1)
    check(enemy.lure_timer == 0, "lure cannot draw investigation through a solid wall")
    enemy.ai_profile["lure_eligible"] = false
    enemy.investigate_lure(Vector2(120,-42),1)
    check(enemy.lure_timer == 0, "explicitly ineligible enemies ignore lure")
    player.energy = 100
    player.configure_selected_skill(catalog.skills.cleave)
    enemy_before = enemy.hp
    check(player.cast_selected_skill(), "thrust against wall starts")
    player._update_attack(float(catalog.skills.cleave.windup) + 0.08)
    check(player.global_position.x < 35 and enemy.hp == enemy_before, "thrust displacement and damage stop at solid terrain")
    player._reset_traversal_state()
    player.skill_cooldown = 0
    player.global_position = Vector2.ZERO
    player.energy = 100
    player.configure_selected_skill(catalog.skills.snare)
    check(player.cast_selected_skill(), "field against wall starts")
    player._update_attack(float(catalog.skills.snare.windup) + 0.01)
    var newest_field: Node2D = null
    for field in get_nodes_in_group("player_snare_field"):
        if not field.is_queued_for_deletion():
            newest_field = field
    check(newest_field != null and newest_field.global_position.x < 45, "field placement clamps to near side of terrain")
    await frames(2)
    check(enemy.hp == enemy_before, "placed field cannot damage through its blocking wall")
    if newest_field != null:
        newest_field.queue_free()
    player._reset_traversal_state()
    player.snare_timer = 2
    player.apply_build_stats({"crest_id":"crimson","status_buildup_mult":0.8})
    player._seal_heal_completed()
    check(player.snare_timer == 2, "completed healing does not cleanse existing negative status")
    player.snare_timer = 0
    player.apply_snare(2)
    check(is_equal_approx(player.snare_timer,1.6), "status fragment reduces only new buildup in postheal window")
    wall.queue_free()
    await frames(2)
    player.snare_timer = 0
    player.apply_build_stats({"crest_id":"bell"})
    player.hurt_timer = 0
    player.energy = 100
    player.skill_cooldown = 0
    player.configure_selected_skill(catalog.skills.ward)
    check(player.cast_selected_skill() and not player.can_deflect_projectile(), "ward preparation cannot reflect a projectile")
    player._update_attack(float(catalog.skills.ward.windup) + 0.01)
    check(not player.can_deflect_projectile(), "ward active frame remains defense rather than slash reflection")
    var ward_hp: int = player.hp
    var guard_projectile = load("res://scripts/enemy_attack_effect.gd").new()
    guard_projectile.effect_kind = "projectile"
    guard_projectile.position = player.global_position + Vector2(10,-42)
    guard_projectile.set_meta("blockable",true)
    root.add_child(guard_projectile)
    guard_projectile.set_physics_process(false)
    guard_projectile._physics_process(0.01)
    check(player.hp == ward_hp and player.bell_pressure == 1 and not guard_projectile.reflected, "eligible projectile is physically guarded and builds pressure without reflection")
    guard_projectile.queue_free()
    player._reset_traversal_state()
    player.hurt_timer = 0
    player._start_attack(&"attack_1")
    check(not player.can_deflect_projectile(), "ordinary slash preparation cannot reflect")
    player._update_attack(player.attack_windup + 0.01)
    check(player.can_deflect_projectile(), "ordinary slash can deflect only during actual active frame")
    var unblockable_projectile = load("res://scripts/enemy_attack_effect.gd").new()
    unblockable_projectile.effect_kind = "projectile"
    unblockable_projectile.position = player.global_position + Vector2(10,-42)
    unblockable_projectile.set_meta("blockable",false)
    root.add_child(unblockable_projectile)
    unblockable_projectile.set_physics_process(false)
    unblockable_projectile._physics_process(0.01)
    check(player.hp == ward_hp - 1 and not unblockable_projectile.reflected, "unblockable projectile cannot be reflected even by active slash")
    unblockable_projectile.queue_free()
    player._reset_traversal_state()
    player.hurt_timer = 0
    player.skill_cooldown = 0
    player.global_position = Vector2(0,-200)
    player.configure_selected_skill({"id":"shockwave","kind":"wave","energy_cost":35})
    player.set_physics_process(true)
    await frames(1)
    player.set_physics_process(false)
    player.energy = 100
    check(not player.cast_selected_skill() and player.energy == 100, "airborne grounded-wave denied without resource spend")
    await verify_r2_reach_cleave_pressure_and_seals(player, enemy, catalog)
    await verify_r3_bind_aura_crosscut_and_shard(player, catalog)
    await thread_skill_limits(player)
    enemy.queue_free()
    player.queue_free()
    floor.queue_free()
    await frames(100)
    await natural_pot_landings(catalog)
    failures += await preload("res://scripts/player_skill_art_validation.gd").new().run(self)
    print("SEAL_COMBAT_VALIDATION %s checks=%d failures=%d" % ["PASS" if failures == 0 else "FAIL",checks,failures])
    quit(0 if failures == 0 else 1)


func verify_r2_reach_cleave_pressure_and_seals(player, enemy, catalog: Dictionary) -> void:
    var saved_enemy_pos: Vector2 = enemy.global_position
    # 1. Vertical up/down slash scales size and center offset with attack_reach_mult.
    player._reset_traversal_state()
    player.global_position = Vector2(0, -2)
    player.velocity = Vector2.ZERO
    player.facing = 1
    player.apply_build_stats({"crest_id": "crimson", "attack_reach_mult": 0.8})
    player._start_attack(&"attack_1", false, Vector2.UP)
    var crimson_up_size: Vector2 = player._attack_size()
    var crimson_up_off: Vector2 = player._attack_center_offset()
    player.apply_build_stats({"crest_id": "salt", "attack_reach_mult": 1.5})
    player._start_attack(&"attack_1", false, Vector2.UP)
    var salt_up_size: Vector2 = player._attack_size()
    var salt_up_off: Vector2 = player._attack_center_offset()
    check(crimson_up_size.is_equal_approx(Vector2(82.0, 120.0) * 0.8) and salt_up_size.is_equal_approx(Vector2(82.0, 120.0) * 1.5),
        "upslash size scales with attack_reach_mult")
    check(is_equal_approx(crimson_up_off.y, -42.0 - 60.0 * 0.8) and is_equal_approx(salt_up_off.y, -42.0 - 60.0 * 1.5),
        "upslash center offset scales relative to body center without blind spot")
    player._start_attack(&"attack_1", false, Vector2.DOWN)
    check(is_equal_approx(player._attack_center_offset().y, -42.0 + 60.0 * 1.5),
        "downslash center offset scales with attack_reach_mult")

    # 2. cleave recomputes attack_forward_offset = attack_range * 0.5 across crests,
    #    and fallback thread_burst locks horizontal direction.
    player._reset_traversal_state()
    player.apply_build_stats({"crest_id": "crimson", "attack_reach_mult": 0.8, "crimson_repaired": true})
    player.line_stacks = 3
    player.line_expiry = 3.5
    player.energy = 100
    player.skill_cooldown = 0.0
    player.configure_selected_skill(catalog.skills.cleave)
    check(player.cast_selected_skill() and is_equal_approx(player.attack_forward_offset, player.attack_range * 0.5),
        "empowered crimson cleave centers hitbox cleanly forward without back-bleed")
    player._reset_traversal_state()
    player.apply_build_stats({"crest_id": "salt", "attack_reach_mult": 1.5})
    player.energy = 100
    player.skill_cooldown = 0.0
    player.configure_selected_skill(catalog.skills.cleave)
    check(player.cast_selected_skill() and is_equal_approx(player.attack_forward_offset, player.attack_range * 0.5),
        "salt cleave centers hitbox cleanly forward without point-blank blind spot")
    player._reset_traversal_state()
    player.selected_skill.clear()
    player.energy = 100
    player.skill_cooldown = 0.0
    player.facing = -1
    Input.action_press("aim_up")
    check(player.cast_selected_skill() and player.current_attack_direction == Vector2(-1, 0) and is_equal_approx(player.attack_forward_offset, player.attack_range * 0.5),
        "fallback thread_burst locks horizontal direction and aligns forward offset")
    Input.action_release("aim_up")

    # 3. bell_pressure staggers every target hit in a single swing and resets when the swing finishes.
    player._reset_traversal_state()
    player.apply_build_stats({"crest_id": "bell", "mechanism_unlocked": true})
    player.facing = 1
    player.global_position = Vector2(0, -2)
    player.bell_pressure = 2
    var foe_a = load("res://scripts/enemy_actor.gd").new()
    var foe_b = load("res://scripts/enemy_actor.gd").new()
    foe_a.configure({"id": "bp_a", "hp": 50, "kind": "moss_larva"}, "", false, {})
    foe_b.configure({"id": "bp_b", "hp": 50, "kind": "moss_larva"}, "", false, {})
    foe_a.position = Vector2(55, -20)
    foe_b.position = Vector2(90, -20)
    root.add_child(foe_a)
    root.add_child(foe_b)
    foe_a.set_physics_process(false)
    foe_b.set_physics_process(false)
    enemy.global_position = Vector2(900, -20)
    player._start_attack(&"attack_1", false, Vector2.RIGHT)
    player._update_attack(player.attack_windup + 0.01)
    check(foe_a.trip_timer > 0.0 and foe_b.trip_timer > 0.0,
        "bell_pressure staggers both targets in a multi-target heavy swing")
    player._update_attack(player.attack_duration)
    check(player.bell_pressure == 0, "bell_pressure clears uniformly at the end of the swing")

    # 4. seal_presentation.play_hit activates on melee/skill/ward hits; hidden ghost enemies are ignored.
    check(player.seal_presentation != null and player.seal_presentation.hit_play_count > 0 and player.seal_presentation.last_hit_id == "bell",
        "basic seal hit invokes seal_presentation.play_hit with active crest id")
    var hits_before: int = player.seal_presentation.hit_play_count
    foe_a.visible = false
    var hidden_hp: int = foe_a.hp
    foe_b.position = Vector2(900, -20)
    player._start_attack(&"attack_1", false, Vector2.RIGHT)
    player._update_attack(player.attack_windup + 0.01)
    check(foe_a.hp == hidden_hp, "invisible retiring enemy is ignored by player melee")
    foe_a.visible = true
    foe_a.position = Vector2(70, -20)
    player._reset_traversal_state()
    player.energy = 100
    player.skill_cooldown = 0.0
    player.configure_selected_skill(catalog.skills.cleave)
    player.cast_selected_skill()
    player._update_attack(float(catalog.skills.cleave.windup) + 0.02)
    check(player.seal_presentation.hit_play_count > hits_before and player.seal_presentation.last_hit_id == "cleave",
        "cleave hit invokes seal_presentation.play_hit with cleave id")
    hits_before = player.seal_presentation.hit_play_count
    player._reset_traversal_state()
    player.energy = 100
    player.skill_cooldown = 0.0
    player.configure_selected_skill(catalog.skills.ward)
    player.cast_selected_skill()
    player._update_attack(float(catalog.skills.ward.windup) + 0.01)
    player.take_damage(1, player.global_position + Vector2(60, 0), true)
    check(player.seal_presentation.hit_play_count > hits_before and player.seal_presentation.last_hit_id == "ward",
        "ward block invokes seal_presentation.play_hit with ward id")
    foe_a.queue_free()
    foe_b.queue_free()
    enemy.global_position = saved_enemy_pos
    player._reset_traversal_state()
    player.hurt_timer = 0.0
    player.skill_cooldown = 0.0
    player.attack_cancel_lock = 0.0
    await frames(2)


func verify_r3_bind_aura_crosscut_and_shard(player, catalog: Dictionary) -> void:
    var policy := preload("res://scripts/combat_visual_policy.gd")
    _end_hitstop()
    if player.feel != null and player.feel.has_method("cancel_hitstop"):
        player.feel.cancel_hitstop()
    check(is_equal_approx(Engine.time_scale, 1.0), "FeelKit hitstop cleared to 1.0x time_scale before R3 physics checks")
    # 1. Aerial Silk Bind (crimson): clamps fall velocity during channel with zero upward lift, and never freezes post-heal gravity.
    player._reset_traversal_state()
    player.apply_build_stats({"crest_id": "crimson", "crimson_repaired": true, "heal_airborne": true, "heal_duration": 0.55, "heal_cost": 60, "heal_amount": 1, "heal_move_duration": 2.0})
    player.restore_at_save_point()
    player.hp = player.max_hp - 1
    player.energy = 100
    player.heal_cooldown = 0.0
    player.global_position = Vector2(0.0, -600.0)
    player.velocity = Vector2(0.0, 420.0)
    player.set_physics_process(true)
    await frames(1)
    var start_y: float = player.global_position.y
    check(not player.is_on_floor() and player._try_heal(), "aerial silk bind begins mid-fall on crimson crest")
    check(player.velocity.y >= 0.0 and player.velocity.y <= 28.0,
        "aerial bind startup damps falling velocity cleanly with zero upward lift")
    var min_channel_vy := INF
    var max_channel_vy := -INF
    var bind_ticks := 0
    var max_bind_ticks := int(ceil(player.heal_duration * float(Engine.physics_ticks_per_second))) + 6
    while player.heal_timer > 0.0 and bind_ticks < max_bind_ticks:
        await frames(1)
        bind_ticks += 1
        if player.heal_timer > 0.0:
            min_channel_vy = minf(min_channel_vy, player.velocity.y)
            max_channel_vy = maxf(max_channel_vy, player.velocity.y)
    var drop_distance: float = player.global_position.y - start_y
    check(player.hp == player.max_hp and not player.is_on_floor(), "aerial silk bind completes while airborne")
    check(is_equal_approx(Engine.time_scale, 1.0), "heal completion keeps 1.0x Engine.time_scale without hitstop freeze")
    check(bind_ticks >= 30 and min_channel_vy >= 0.0 and max_channel_vy <= 36.5 and drop_distance >= 0.0 and drop_distance < 48.0,
        "aerial silk bind hovers during channel with zero upward lift (min_vy=%.1f max_vy=%.1f drop=%.1fpx)" % [min_channel_vy, max_channel_vy, drop_distance])
    await frames(6)
    check(player.velocity.y > 120.0, "normal gravity resumes immediately once aerial bind finishes")

    # 1b. Upward jump ascent (vy = -710) aerial bind: strictly zero negative vy (no super-jump climb).
    player.hp = player.max_hp - 1
    player.energy = 100
    player.heal_cooldown = 0.0
    player.global_position = Vector2(0.0, -600.0)
    player.velocity = Vector2(0.0, -710.0)
    var jump_bind_start_y: float = player.global_position.y
    check(not player.is_on_floor() and player._try_heal(), "aerial silk bind starts during upward jump ascent")
    check(player.velocity.y >= 0.0 and is_equal_approx(player.velocity.y, 0.0),
        "upward jump vy=-710 clamps to >= 0.0 immediately when aerial bind starts")
    var ascent_min_vy: float = float(player.velocity.y)
    var highest_y: float = float(player.global_position.y)
    for _tick in range(8):
        await frames(1)
        ascent_min_vy = minf(ascent_min_vy, player.velocity.y)
        highest_y = minf(highest_y, player.global_position.y)
    check(ascent_min_vy >= 0.0 and highest_y >= jump_bind_start_y - 0.05,
        "aerial bind from jump ascent never produces upward velocity or climb (min_vy=%.2f dy=%.2f)" % [ascent_min_vy, highest_y - jump_bind_start_y])
    player._interrupt_heal()
    _end_hitstop()
    player.set_physics_process(false)

    # 2. PlayerSealAura: directly on player (never sprite), relative z=1, cached ref, phase/reveal alpha, ui_input_locked freeze.
    player._reset_traversal_state()
    player.global_position = Vector2(0.0, -2.0)
    player.velocity = Vector2.ZERO
    player.ui_input_locked = false
    player.phase_active = false
    player.respawn_reveal_timer = 0.0
    player.set_meta("accessibility", {"flash_enabled": true, "camera_shake": 1.0})
    player.apply_build_stats({"crest_id": "crimson", "crimson_repaired": true, "heal_move_duration": 2.0})
    player.restore_at_save_point()
    player._seal_tick(0.016)
    var aura: Node2D = player.get_node_or_null("PlayerSealAura")
    check(aura != null and aura.get_parent() == player and player.sprite.get_child_count() == 0,
        "PlayerSealAura attaches directly to player without adding children under AnimatedSprite2D")
    check(aura != null and player.has_meta(&"_seal_aura_node") and player.get_meta(&"_seal_aura_node") == aura,
        "PlayerSealAura reference is cached on player to avoid per-tick NodePath lookups")
    check(aura != null and aura.z_as_relative and aura.z_index == 1 and aura.z_index < 12 and not aura.is_in_group(policy.SECONDARY_GROUP) and not aura.is_in_group(policy.ACTION_TRACE_GROUP),
        "PlayerSealAura uses relative z=1 below passage/rock foregrounds and outside secondary/action-trace budgets")
    check(aura != null and not aura.visible and not aura.has_active_aura() and not aura.is_processing(),
        "PlayerSealAura stays hidden and asleep with zero draw when stacks and heal buffs are zero")
    var chimes_before: int = aura.ready_chime_count if aura != null else 0
    player._basic_seal_hit()
    player._basic_seal_hit()
    check(aura != null and aura.visible and aura.line_stacks == 2 and aura.ready_chime_count == chimes_before,
        "Crimson stacks 1..2 display aura beads without premature full-stack chime")
    player._basic_seal_hit()
    check(aura != null and aura.visible and aura.line_stacks == 3 and aura.ready_chime_count == chimes_before + 1,
        "Crimson stack 2->3 closes aura ring and fires ready chime once")
    check(player.seal_presentation == null or player.seal_presentation.active_effect_count() == 0,
        "PlayerSealAura keeps seal_presentation pure audio with active_effect_count == 0")
    # Lantern Phase & respawn reveal alpha guards:
    player.phase_active = true
    player._seal_tick(0.016)
    check(aura.visible and aura.phase_active and aura.visibility_alpha > 0.0 and aura.visibility_alpha <= 0.30,
        "PlayerSealAura dims opacity during Lantern Phase semi-transparent gate pass")
    player.phase_active = false
    player._seal_tick(0.016)
    check(aura.visible and not aura.phase_active and is_equal_approx(aura.visibility_alpha, 1.0),
        "PlayerSealAura restores full opacity once Lantern Phase ends")
    player.respawn_reveal_timer = player.RESPAWN_REVEAL_SECONDS
    player._seal_tick(0.016)
    check(not aura.visible and is_equal_approx(aura.visibility_alpha, 0.0),
        "PlayerSealAura hides completely at frame 0 of respawn reveal")
    player.respawn_reveal_timer = player.RESPAWN_REVEAL_SECONDS * 0.5
    player._seal_tick(0.016)
    check(aura.visible and is_equal_approx(aura.visibility_alpha, 0.5),
        "PlayerSealAura scales opacity with respawn reveal progress")
    player.respawn_reveal_timer = 0.0
    player._seal_tick(0.016)
    # UI overlay lock freezes clock rotation and stops queue_redraw():
    var clock_before_run: float = aura.clock
    aura._process(0.05)
    check(aura.clock > clock_before_run, "PlayerSealAura advances orbit clock while active and unlocked")
    player.ui_input_locked = true
    var frozen_clock: float = aura.clock
    var frozen_redraws: int = aura.redraw_serial
    aura._process(0.05)
    await frames(2)
    check(aura.ui_locked and not aura.is_processing() and is_equal_approx(aura.clock, frozen_clock) and aura.redraw_serial == frozen_redraws,
        "PlayerSealAura freezes clock rotation and stops per-frame redraws while ui_input_locked")
    player.ui_input_locked = false
    check(not aura.ui_locked and aura.is_processing(),
        "PlayerSealAura resumes processing cleanly when ui_input_locked clears")
    player.set_meta("accessibility", {"flash_enabled": false, "camera_shake": 1.0})
    aura.sync_state(player, false)
    check(aura.reduced_flash and is_equal_approx(aura.full_pulse, 0.0) and not aura.is_processing(),
        "PlayerSealAura obeys flash_enabled=false without pulse flashing or per-frame redraw loop")
    player.set_meta("accessibility", {"flash_enabled": true, "camera_shake": 1.0})
    player.death_timer = 0.5
    aura.sync_state(player, false)
    check(not aura.visible and not aura.has_active_aura(), "PlayerSealAura hides immediately on player death")
    player.death_timer = 0.0
    player.restore_at_save_point()
    aura.sync_state(player, false)
    check(not aura.visible and aura.line_stacks == 0 and aura.bell_pressure == 0,
        "PlayerSealAura clears cleanly on respawn/restore")
    player.apply_build_stats({"crest_id": "bell", "mechanism_unlocked": true, "heal_knockback_duration": 3.0})
    player.bell_pressure = 1
    aura.sync_state(player, true)
    var bell_chimes: int = aura.ready_chime_count
    player.bell_pressure = 2
    aura.sync_state(player, true)
    check(aura.visible and aura.bell_pressure == 2 and aura.ready_chime_count == bell_chimes + 1,
        "Bell pressure 1->2 illuminates full bronze arcs and triggers ready chime once")
    player._seal_heal_completed()
    check(aura.heal_stability_timer > 0.0 and aura.visible, "Bell heal stability buff activates underfoot aura")
    player.apply_build_stats({"crest_id": "salt"})
    check(not aura.visible and aura.bell_pressure == 0 and aura.heal_stability_timer == 0.0,
        "Crest swap clears previous aura state immediately")

    # 3. SkillSlash empowered cleave / bell-pressure scaling + crosscut symmetric rear mirror (single node, 2 secondary units).
    player._reset_traversal_state()
    player.apply_build_stats({"crest_id": "crimson", "crimson_repaired": true})
    player.line_stacks = 3
    player.line_expiry = 3.5
    player.energy = 100
    player.skill_cooldown = 0.0
    player.configure_selected_skill(catalog.skills.cleave)
    check(player.cast_selected_skill(), "empowered cleave visual fixture starts")
    player._update_attack(float(catalog.skills.cleave.windup) + 0.01)
    var slashes: Array = get_nodes_in_group(policy.SECONDARY_GROUP).filter(func(n): return n.has_meta("delivered_skill_art") and not n.is_queued_for_deletion())
    check(slashes.size() == 1 and slashes[0].empowered and slashes[0].slash_scale > 1.15 and slashes[0].slash_scale <= 1.221 and slashes[0].art.modulate.b < 0.75 and int(slashes[0].get_meta("secondary_units", 0)) == 2,
        "empowered cleave scales SkillSlash up to 1.22x with crimson-gold tint and 2 secondary units")
    player._reset_traversal_state()
    player.energy = 100
    player.skill_cooldown = 0.0
    player.configure_selected_skill(catalog.skills.crosscut)
    check(player.cast_selected_skill(), "crosscut visual fixture starts")
    player._update_attack(float(catalog.skills.crosscut.windup) + 0.01)
    slashes = get_nodes_in_group(policy.SECONDARY_GROUP).filter(func(n): return n.has_meta("delivered_skill_art") and not n.is_queued_for_deletion())
    check(slashes.size() == 1 and slashes[0].mirror_rear and slashes[0].get_child_count() == 1 and int(slashes[0].get_meta("secondary_units", 0)) == 2 and slashes[0].z_index == 60,
        "crosscut renders symmetric rear mirror inside single SkillSlash._draw with unchanged 2-unit budget")
    player._reset_traversal_state()
    player.apply_build_stats({"crest_id": "bell", "mechanism_unlocked": true})
    player.bell_pressure = 2
    player._start_attack(&"attack_1", false, Vector2.RIGHT)
    player._update_attack(player.attack_windup + 0.01)
    slashes = get_nodes_in_group(policy.SECONDARY_GROUP).filter(func(n): return n.has_meta("delivered_skill_art") and not n.is_queued_for_deletion())
    check(slashes.size() == 1 and slashes[0].empowered and is_equal_approx(slashes[0].slash_scale, 1.22),
        "full bell-pressure attack_2 scales SkillSlash to 1.22x")
    player._reset_traversal_state()

    # 4. Shard empty detonation (no targets): fires shard _seal_hit + 0.10 trauma without generating energy.
    var empty_feel := Node.new()
    empty_feel.set_script(preload("res://scripts/feel_kit.gd"))
    root.add_child(empty_feel)
    empty_feel.set_process(false)
    var saved_feel: Variant = player.feel
    player.feel = empty_feel
    player.energy = 40
    var hits_before_empty: int = player.seal_presentation.hit_play_count if player.seal_presentation != null else 0
    var empty_pot: Node2D = preload("res://scripts/player_tool_effect.gd").new()
    var shard_payload: Dictionary = catalog.tools.shard.duplicate(true)
    shard_payload["id"] = "shard"
    empty_pot.payload = shard_payload
    empty_pot.owner_player = player
    empty_pot.direction = 1
    empty_pot.global_position = Vector2(-900.0, -5.0)
    root.add_child(empty_pot)
    empty_pot.set_physics_process(false)
    empty_pot.landed = true
    empty_pot.warning_timer = 0.05
    empty_pot._physics_process(0.06)
    check(empty_pot.is_queued_for_deletion() and player.energy == 40,
        "empty shard detonation retires cleanly without granting energy")
    check(player.seal_presentation != null and player.seal_presentation.last_hit_id == "shard" and player.seal_presentation.hit_play_count > hits_before_empty,
        "empty shard detonation triggers shard audio cue")
    check(is_equal_approx(empty_feel._trauma, 0.10), "empty shard detonation emits 0.10 trauma")
    player.feel = saved_feel
    empty_feel.free()
    for mark in get_nodes_in_group(policy.CONTACT_GROUP):
        mark.queue_free()
    player._reset_traversal_state()
    player.hurt_timer = 0.0
    player.death_timer = 0.0
    player.skill_cooldown = 0.0
    player.attack_cancel_lock = 0.0
    player.apply_build_stats({"crest_id": "crimson"})
    _end_hitstop()
    await frames(2)

## Real ballistic flight and terrain contact; the older pot test above starts
## with an already-landed fixture and cannot detect expiry during its fuse.
func natural_pot_landings(catalog: Dictionary) -> void:
    for direction in [-1, 1]:
        for lower_floor in [0.0, 20.0]:
            await natural_pot_case(catalog, direction, lower_floor, false)
    # A floor below the original flight lifetime remains out of reach. Waiting
    # for a fuse must not turn a missed throw into an unbounded falling object.
    await natural_pot_case(catalog, 1, 180.0, true)
    await natural_pot_case(catalog, 1, 0.0, true, {"range":80.0, "duration":5.0})
    await natural_pot_case(catalog, 1, 0.0, false, {}, true)

func natural_pot_case(catalog: Dictionary, direction: int, lower_floor: float, expires_in_air: bool, limits: Dictionary = {}, blocked: bool = false) -> void:
    _end_hitstop()
    var label := "natural pot direction=%d lower_floor=%d range_limited=%s blocked=%s" % [direction, int(lower_floor), not limits.is_empty(), blocked]
    var stage := Node2D.new()
    stage.position = Vector2(2000, 700)
    root.add_child(stage)
    var ground := StaticBody2D.new()
    var floor_shape := CollisionShape2D.new()
    var floor_rect := RectangleShape2D.new()
    floor_rect.size = Vector2(1200, 20)
    floor_shape.shape = floor_rect
    ground.position.y = lower_floor + 10
    ground.add_child(floor_shape)
    stage.add_child(ground)
    if lower_floor > 0:
        var ledge := StaticBody2D.new()
        var ledge_shape := CollisionShape2D.new()
        var ledge_rect := RectangleShape2D.new()
        ledge_rect.size = Vector2(120, 20)
        ledge_shape.shape = ledge_rect
        ledge.position = Vector2(-direction * 320, 10)
        ledge.add_child(ledge_shape)
        stage.add_child(ledge)
    var caster = load("res://scenes/Player.tscn").instantiate()
    caster.position = Vector2(-direction * 300, 0)
    stage.add_child(caster)
    await frames(8)
    check(caster.is_on_floor(), label + " begins on a real launch floor")
    caster.set_physics_process(false)
    caster.facing = direction
    var target = load("res://scripts/enemy_actor.gd").new()
    target.configure({"id":"pot_fuse_target", "hp":10, "kind":"moss_larva", "hurtbox_size":[40,40], "hurtbox_offset":[0,0]}, "", false, {})
    target.position = Vector2(0, lower_floor - 20)
    stage.add_child(target)
    target.set_physics_process(false)
    if blocked:
        var wall := StaticBody2D.new()
        var wall_shape := CollisionShape2D.new()
        var wall_rect := RectangleShape2D.new()
        wall_rect.size = Vector2(20, 160)
        wall_shape.shape = wall_rect
        wall.position = Vector2(-60, -80)
        wall.add_child(wall_shape)
        stage.add_child(wall)
        await frames(2)
    var hp_before: int = target.hp
    var energy_before: int = caster.energy
    var payload: Dictionary = catalog.tools.shard.duplicate(true)
    payload.merge(limits, true)
    check(caster.cast_tool(payload), label + " launches the production pot")
    var pot: Node2D
    for child in stage.get_children():
        if child.get_script() == preload("res://scripts/player_tool_effect.gd"):
            pot = child
    check(pot != null, label + " creates one physical effect")
    var observed_landing := false
    var warned_past_flight_limit := false
    var damaged_during_warning := false
    var landed_frame := -1
    var damage_frame := -1
    for frame in 100:
        await frames(1)
        if target.hp != hp_before and damage_frame < 0:
            damage_frame = frame
        if is_instance_valid(pot) and not pot.is_queued_for_deletion() and pot.landed:
            observed_landing = true
            if landed_frame < 0:
                landed_frame = frame
            if pot.warning_timer > 0:
                damaged_during_warning = damaged_during_warning or target.hp != hp_before
                warned_past_flight_limit = warned_past_flight_limit or pot.elapsed >= float(payload.duration)
    if expires_in_air:
        check(not observed_landing and target.hp == hp_before, label + " preserves airborne expiry without damage")
    else:
        check(observed_landing, label + " reaches the floor without forcing landed state")
        check(warned_past_flight_limit and not damaged_during_warning, label + " finishes its full landed warning beyond the flight limit")
        if blocked:
            check(target.hp == hp_before, label + " cannot damage through its landing wall")
        else:
            var warning_seconds := float(damage_frame - landed_frame) / float(Engine.physics_ticks_per_second)
            check(damage_frame > landed_frame and absf(warning_seconds - 0.35) <= 2.0 / Engine.physics_ticks_per_second, label + " measures the actual 0.35-second fuse")
            check(target.hp == hp_before - int(catalog.tools.shard.damage), label + " explodes once for catalog damage")
    check(not is_instance_valid(pot) or pot.is_queued_for_deletion(), label + " retires its gameplay effect")
    check(caster.energy == energy_before, label + " never generates combat energy")
    print("POT_FLIGHT_CASE direction=%d drop=%d range_limited=%s blocked=%s landed=%s warned_after_limit=%s damage=%d" % [direction, int(lower_floor), not limits.is_empty(), blocked, observed_landing, warned_past_flight_limit, hp_before - target.hp])
    stage.queue_free()
    _end_hitstop()
    await frames(8)

## C03: thread cost and the action's own timing limit every skill; the
## catalog cooldown is only a short recovery lock, never the main gate.
func thread_skill_limits(player) -> void:
    var build = preload("res://scripts/build_system.gd").new()
    build.state.unlocked_crests = build.catalog.crests.keys()
    build.state.unlocked_skills = build.catalog.skills.keys()
    build.state.mechanisms = ["crimson", "bell", "salt"]
    build.state.crafted.append_array(["clasp_combat", "spindle_skill"])
    player.build_system = build
    player.global_position = Vector2(0, -2)
    player.velocity = Vector2.ZERO
    player.set_physics_process(true)
    await frames(6)
    for id in build.catalog.skills:
        var row: Dictionary = build.catalog.skills[id]
        var crest := ""
        var slot := -1
        for candidate in build.catalog.crests:
            for index in 2:
                if crest.is_empty() and build._slot_accepts("thread_skill", index, id, candidate):
                    crest = candidate
                    slot = index
        check(not crest.is_empty(), id + ": some seal can equip it in a thread slot")
        if crest.is_empty(): continue
        build.state.crest = crest
        build.state.equipped_families.thread_skill = [id, ""] if slot == 0 else ["", id]
        build._normalize_active_slots()
        build.cooldowns.clear()
        player.apply_build_stats(build.profile())
        player.global_position = Vector2(0, -2)
        player.velocity = Vector2.ZERO
        await frames(4)
        _end_hitstop()
        var action: float = float(row.windup) + float(row.active) + float(row.recovery) + (float(row.get("duration", 0.0)) if String(row.kind) == "defense" else 0.0)
        check(float(row.cooldown) <= maxf(action + 0.4, 2.0), id + ": cooldown is a short recovery lock, not a multi-second gate")
        player.energy = player.max_energy
        var cost := int(build.selected_skill(slot).energy_cost)
        var casts := 0
        for attempt in 12:
            var before: int = player.energy
            if not player.cast_selected_skill(slot):
                check(player.energy == before, id + ": a refused cast spends nothing")
                break
            casts += 1
            check(player.energy == before - cost, id + ": each cast pays its listed thread")
            var spent: int = player.energy
            check(not player.cast_selected_skill(slot) and player.energy == spent, id + ": the running action cannot be recast or paid twice")
            for tick in 240:
                await frames(1)
                if player.attack_timer <= 0.0 and float(build.cooldowns.get(id, 0.0)) <= 0.0: break
            player.global_position = Vector2(0, -2)
            player.velocity = Vector2.ZERO
        check(casts == int(player.max_energy / cost), id + ": a full meter pays for exactly %d casts (got %d)" % [int(player.max_energy / cost), casts])
    player.set_physics_process(false)
    player.build_system = null

