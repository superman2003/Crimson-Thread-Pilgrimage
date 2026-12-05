extends SceneTree
## Actual controller state logic with presentation disabled. Not a World/playthrough test.
class TestPlayer extends "res://scripts/player_controller.gd":
    func _ready() -> void:
        _ensure_input_actions()
        set_physics_process(false)
    func _play(_name: StringName, _restart: bool = false) -> void:
        pass
    func _spawn_thread_snap_vfx(_source_position: Vector2) -> void:
        pass

var failures := 0
var checks := 0

func _initialize() -> void:
    call_deferred("_run")

func _check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        push_error(label)

func _run() -> void:
    var player := TestPlayer.new()
    var sprite := AnimatedSprite2D.new()
    sprite.name = "AnimatedSprite2D"
    player.add_child(sprite)
    var hitbox := Area2D.new()
    hitbox.name = "AttackHitbox"
    player.add_child(hitbox)
    var shape := CollisionShape2D.new()
    shape.name = "CollisionShape2D"
    shape.shape = RectangleShape2D.new()
    hitbox.add_child(shape)
    root.add_child(player)
    player.dash_timer = 0.1
    player.velocity = Vector2(player.dash_speed, 0)
    _check(player.can_ignore_enemy_contact(Vector2.ZERO), "Dash still ignores ordinary enemy body contact")
    player.take_damage(1, player.global_position + Vector2(50, 0))
    _check(player.hp == player.max_hp - 1, "Direct hazard damage lands during dash")
    _check(player.dash_timer == 0.0, "Damage cancels active dash")
    _check(player.velocity.x < 0 and player.velocity.y < 0, "Damage applies knockback")
    player._physics_process(0.01)
    _check(player.velocity.x < 0 and player.velocity.y < 0, "Next tick preserves knockback instead of resuming dash")
    player.hurt_timer = 0.0
    player.dash_timer = 0.1
    player.arrival_guard_timer = 0.5
    player.take_damage(1, player.global_position + Vector2(50, 0))
    _check(player.dash_timer == 0.1, "Ignored damage does not cancel dash")
    player.arrival_guard_timer = 0.0
    var wall_loop := AudioStreamPlayer2D.new()
    wall_loop.stream = AudioStreamGenerator.new()
    player.add_child(wall_loop)
    wall_loop.play()
    player.wall_sliding = true
    player.was_wall_sliding = true
    player.wall_slide_audio = wall_loop
    player.ui_input_locked = true
    player._physics_process(0.016)
    _check(not player.wall_sliding and not player.was_wall_sliding and not wall_loop.playing,
        "opening a UI surface stops and retires the wall-slide audio loop")
    player.ui_input_locked = false
    player.wall_slide_audio = null
    player.apply_snare(5.0)
    player.respawn_at(Vector2.ZERO)
    _check(player.snare_timer == 5.0, "Generic relocation preserves status effects")
    player.guard_contact_grace = true
    player.hurt_timer = 0.01
    player._tick_movement_timers_and_gravity(0.02)
    _check(player.hurt_timer == 0.0 and not player.guard_contact_grace, "Guard grace clears when the recovery timer expires")
    player.guard_contact_grace = true
    player.hurt_timer = 0.12
    player.build_system = preload("res://scripts/build_system.gd").new()
    player.mercy_timer = 0.5
    player.skill_cooldown = 1.2
    player.heal_cooldown = 0.6
    player.resonance_cooldown = 1.1
    player.pogo_chain = 3
    player.line_stacks = 3
    player.line_expiry = 2.5
    player.bell_pressure = 2
    player.heal_speed_timer = 1.8
    player.heal_stability_timer = 2.4
    player.status_resist_timer = 2.0
    player.enemy_contact_guard_timer = 0.2
    player.self_flash_timer = 0.05
    player.build_system.cooldowns["cleave"] = 1.5
    player.restore_at_save_point()
    _check(player.snare_timer == 0.0 and player.hp == player.max_hp and player.energy == player.max_energy, "Full save-point restoration clears snare")
    _check(player.hurt_timer == 0.0 and player.mercy_timer == 0.0 and player.skill_cooldown == 0.0 and player.heal_cooldown == 0.0 and player.resonance_cooldown == 0.0, "Save point clears all combat cooldown and invulnerability timers")
    _check(player.pogo_chain == 0 and player.line_stacks == 0 and player.line_expiry == 0.0 and player.bell_pressure == 0, "Save point clears pogo chain and temporary seal stacks")
    _check(player.heal_speed_timer == 0.0 and player.heal_stability_timer == 0.0 and player.status_resist_timer == 0.0 and player.enemy_contact_guard_timer == 0.0 and player.self_flash_timer == 0.0 and is_equal_approx(float(player.build_system.cooldowns.get("cleave", 0.0)), 1.5), "Save point clears post-heal buffs, flash and contact guard while preserving build cooldowns")
    player.apply_snare(5.0)
    _check(not player.guard_contact_grace, "Save point clears guard grace")
    player.guard_contact_grace = true
    player.hurt_timer = 0.12
    player.mercy_timer = 0.4
    player.skill_cooldown = 0.9
    player.heal_cooldown = 0.5
    player.resonance_cooldown = 1.3
    player.pogo_chain = 4
    player.line_stacks = 2
    player.line_expiry = 1.9
    player.bell_pressure = 2
    player.heal_speed_timer = 1.2
    player.heal_stability_timer = 1.5
    player.status_resist_timer = 1.7
    player.enemy_contact_guard_timer = 0.2
    player.self_flash_timer = 0.04
    player.build_system.cooldowns["needle"] = 0.8
    player._hard_respawn()
    _check(not player.guard_contact_grace, "Death respawn clears guard grace")
    _check(player.snare_timer == 0.0 and player.hp == player.max_hp and player.energy == 0, "Death respawn clears snare and retains normal restoration rules")
    _check(player.hurt_timer == 0.0 and player.mercy_timer == 0.0 and player.skill_cooldown == 0.0 and player.heal_cooldown == 0.0 and player.resonance_cooldown == 0.0, "Death respawn clears all combat cooldown and invulnerability timers")
    _check(player.pogo_chain == 0 and player.line_stacks == 0 and player.line_expiry == 0.0 and player.bell_pressure == 0 and player.heal_speed_timer == 0.0 and player.heal_stability_timer == 0.0 and player.status_resist_timer == 0.0 and player.enemy_contact_guard_timer == 0.0 and player.self_flash_timer == 0.0 and player.build_system.cooldowns.is_empty(), "Death respawn clears pogo, seal stacks, buffs, flash and build cooldowns")
    player.build_system = null
    player.queue_free()
    await process_frame
    print("PLAYER_STATE_CLEANUP_%s checks=%d failures=%d" % ["PASS" if failures == 0 else "FAIL", checks, failures])
    quit(0 if failures == 0 else 1)
