extends RefCounted
## Bidirectional active Blade Clash Parry, 4-tier weight knockback tables, and
## species body_material audio/particle decoupling (Wave A R6-1).

const CONTACT_ART := preload("res://scripts/player_contact_art.gd")
const SWEEP := preload("res://scripts/enemy_motion_sweep.gd")
const VISUAL_POLICY := preload("res://scripts/combat_visual_policy.gd")

## Active enemy attack types eligible for blade clash (strictly excludes "guard").
const CLASHABLE_ATTACK_TYPES := ["melee", "lunge", "combo", "vault", "dive", "retreat"]

const CLASH_ENERGY_GAIN := 12
const CLASH_CONTACT_GUARD_SECONDS := 0.18
const CLASH_GROUND_RECOIL_SPEED := 210.0
const CLASH_AIR_RECOIL_X := 165.0
const CLASH_AIR_LIFT_VELOCITY := -420.0
const CLASH_DASH_COOLDOWN_CAP := 0.08
const CLASH_ENEMY_STUN_SECONDS := 0.28
const CLASH_ENEMY_RECOIL_SPEED := 280.0
const CLASH_HEAVY_STAGGER := 0.45
const BOSS_STAGGER_BASIC_HIT := 0.085
const BOSS_STAGGER_BELL_HEAVY := 0.135
const BOSS_STAGGER_DOWNSLASH := 0.14
const BOSS_STAGGER_FINISHER_OR_DASH := 0.15
const BOSS_STAGGER_SKILL_OR_TOOL := 0.22
const CALLER_OWNS_BOSS_STAGGER_META := &"_caller_owns_boss_stagger"
const CLASH_HITSTOP_MS := 80.0
const CLASH_HITSTOP_SCALE := 0.04
const CLASH_TRAUMA := 0.20
const CLASH_CAMERA_KICK_PX := 5.0
const CLASH_CHAIN_WINDOW_USEC := 1800000

const LAST_CLASH_TOKEN_META := &"_last_clashed_token"
const PLAYER_CLASH_LAST_USEC_META := &"_blade_clash_last_usec"
const PLAYER_CLASH_CHAIN_META := &"_blade_clash_chain"
const PLAYER_CLASH_PITCH_META := &"_blade_clash_last_pitch"
const PLAYER_CLASH_CLOCK_OVERRIDE_META := &"_blade_clash_clock_override_usec"

## Four-tier weight knockback speeds (px/s) and 60Hz wall-clock hit-shake amplitudes (px).
const WEIGHT_KNOCKBACK := {
    "light": 390.0,
    "medium": 290.0,
    "heavy": 85.0,
    "colossus": 0.0,
}
const WEIGHT_SHAKE_AMPLITUDE := {
    "light": 6.0,
    "medium": 4.5,
    "heavy": 3.0,
    "colossus": 2.2,
}
const FLIGHT_VERTICAL_IMPULSE := {
    "light": 240.0,
    "medium": 155.0,
    "heavy": 70.0,
    "colossus": 0.0,
}

## Species body_material -> hit SFX tier and particle palette.
const HIT_SFX_BY_BODY_MATERIAL := {
    "flesh": "hit_soft",
    "chitin": "hit_shell",
    "armor": "hit_armor",
    "crystal": "hit_shell",
}
const MATERIAL_CHIP_PALETTES := {
    "flesh": [Color("d44b58"), Color("76945c"), Color("f0dadf")],
    "chitin": [Color("dfbe82"), Color("9e7848"), Color("f3ead8")],
    "armor": [Color("f5d27a"), Color("b8844c"), Color("dce4ea")],
    "crystal": [Color("eef4ff"), Color("b8cbe0"), Color("6e6888")],
}


static func resolve_weight_class(actor: Node) -> String:
    if actor != null and bool(actor.get("is_boss")):
        return "colossus"
    if actor != null:
        var profile: Variant = actor.get("ai_profile")
        if profile is Dictionary:
            var w := String(profile.get("weight_class", ""))
            if WEIGHT_KNOCKBACK.has(w):
                return w
        var direct := String(actor.get("weight_class") if actor.get("weight_class") != null else "")
        if WEIGHT_KNOCKBACK.has(direct):
            return direct
    return "medium"


static func resolve_body_material(actor: Node) -> String:
    if actor != null:
        var profile: Variant = actor.get("ai_profile")
        if profile is Dictionary:
            var m := String(profile.get("body_material", ""))
            if HIT_SFX_BY_BODY_MATERIAL.has(m):
                return m
        var direct := String(actor.get("body_material") if actor.get("body_material") != null else "")
        if HIT_SFX_BY_BODY_MATERIAL.has(direct):
            return direct
    return ""


static func death_sfx_for_material(body_material: String, chapter_fallback: String = "death_moss") -> String:
    match body_material:
        "flesh":
            return "death_fiber" if chapter_fallback == "death_fiber" else "death_moss"
        "chitin":
            return "death_silent" if chapter_fallback == "death_silent" else "death_salt"
        "armor":
            return "death_obsidian" if chapter_fallback == "death_obsidian" else "death_copper"
        "crystal":
            if chapter_fallback in ["death_obsidian", "death_silent"]:
                return chapter_fallback
            return "death_salt"
        _:
            return chapter_fallback if not chapter_fallback.is_empty() else "death_moss"


static func hit_sfx_for_actor(actor: Node) -> String:
    var bmat := resolve_body_material(actor)
    if HIT_SFX_BY_BODY_MATERIAL.has(bmat):
        return String(HIT_SFX_BY_BODY_MATERIAL[bmat])
    if actor != null and bool(actor.get("is_boss")):
        return "hit_armor"
    var death_key := String(actor.get("death_sfx_key") if actor != null and actor.get("death_sfx_key") != null else "")
    var table: Variant = actor.get("HIT_TIER_BY_MATERIAL") if actor != null else null
    if table is Dictionary and table.has(death_key):
        return String(table[death_key])
    return "hit_soft"


static func shake_amplitude_for_actor(actor: Node) -> float:
    var wclass := resolve_weight_class(actor)
    return float(WEIGHT_SHAKE_AMPLITUDE.get(wclass, 4.5))


static func compute_hit_knockback_x(actor: Node, amount: int, hit_direction: int, is_lethal: bool) -> float:
    if actor == null or String(actor.get("locomotion")) == "stationary":
        return 0.0
    var wclass := resolve_weight_class(actor)
    if wclass == "colossus" or bool(actor.get("is_boss")):
        return 0.0
    var base := float(WEIGHT_KNOCKBACK.get(wclass, 290.0))
    var heavy_mult := 1.38 if amount >= 2 else 1.0
    var lethal_mult := 1.4 if is_lethal else 1.0
    var sign_dir := -1.0 if hit_direction < 0 else 1.0
    return sign_dir * base * heavy_mult * lethal_mult


static func compute_flight_hit_knockback_y(actor: Node, _amount: int, is_lethal: bool) -> float:
    if actor == null or is_lethal or String(actor.get("locomotion")) != "flight":
        return 0.0
    var explicit_dir_y := 0.0
    if actor.has_meta(&"_incoming_hit_vertical_dir"):
        explicit_dir_y = float(actor.get_meta(&"_incoming_hit_vertical_dir", 0.0))
        actor.remove_meta(&"_incoming_hit_vertical_dir")
    elif actor.is_inside_tree():
        var player := actor.get_tree().get_first_node_in_group("player")
        if player != null and is_instance_valid(player):
            var atk_t: Variant = player.get("attack_timer")
            var atk_dir: Variant = player.get("current_attack_direction")
            if (atk_t is float or atk_t is int) and float(atk_t) > 0.0 and atk_dir is Vector2 and absf((atk_dir as Vector2).y) > 0.5:
                explicit_dir_y = signf((atk_dir as Vector2).y)
    if absf(explicit_dir_y) <= 0.5:
        return 0.0
    var wclass := resolve_weight_class(actor)
    return signf(explicit_dir_y) * float(FLIGHT_VERTICAL_IMPULSE.get(wclass, 155.0))


static func clash_beat_token(actor: Node) -> String:
    var serial := int(actor.get("attack_execution_serial"))
    var cmd: Variant = actor.get("active_attack")
    if cmd is Dictionary and String(cmd.get("type", "")) == "combo":
        var stage := String(actor.get("combo_visual_stage"))
        if not stage.is_empty():
            return "%d:%s" % [serial, stage]
        var elapsed := float(actor.get("attack_elapsed"))
        return "%d:b%d" % [serial, int(elapsed / 0.20)]
    return str(serial)


static func can_clash_enemy(actor: Node, command: Dictionary) -> bool:
    if actor == null or not is_instance_valid(actor) or actor.is_queued_for_deletion():
        return false
    if bool(actor.get("dying")) or not actor.has_method("world_residency_active") or not actor.world_residency_active():
        return false
    if String(actor.get("state")) != "active" or command.is_empty():
        return false
    if bool(actor.get("is_boss")) and float(actor.get("phase_pause")) > 0.0:
        return false
    if not bool(command.get("blockable", true)):
        return false
    var attack_type := String(command.get("type", ""))
    if not CLASHABLE_ATTACK_TYPES.has(attack_type):
        return false
    if String(actor.get_meta(LAST_CLASH_TOKEN_META, "")) == clash_beat_token(actor):
        return false
    return true


static func can_clash_player(player: Node) -> bool:
    if player == null or not is_instance_valid(player) or player.is_queued_for_deletion() or not (player is Node2D):
        return false
    if player.get("ui_input_locked") == true:
        return false
    var raw_hp: Variant = player.get("hp")
    if (raw_hp is int or raw_hp is float) and float(raw_hp) <= 0.0:
        return false
    var raw_death: Variant = player.get("death_timer")
    if (raw_death is int or raw_death is float) and float(raw_death) > 0.0:
        return false
    var raw_hurt: Variant = player.get("hurt_timer")
    if (raw_hurt is int or raw_hurt is float) and float(raw_hurt) > 0.0:
        return false
    var raw_guard: Variant = player.get("guard_timer")
    if (raw_guard is int or raw_guard is float) and float(raw_guard) > 0.0:
        return false
    if player.get("current_attack") == &"hook_throw":
        return false
    var raw_atk_timer: Variant = player.get("attack_timer")
    if not (raw_atk_timer is float or raw_atk_timer is int) or float(raw_atk_timer) <= 0.0:
        return false
    var atk_shape: CollisionShape2D = player.get("attack_shape") as CollisionShape2D
    if atk_shape == null or atk_shape.disabled:
        return false
    return true


static func player_weapon_rect(player: Node2D) -> Rect2:
    if player.has_method("_attack_size") and player.has_method("_attack_center_offset"):
        var sz: Vector2 = player._attack_size()
        var center: Vector2 = player.global_position + player._attack_center_offset()
        return Rect2(center - sz * 0.5, sz)
    var atk_shape: CollisionShape2D = player.get("attack_shape") as CollisionShape2D
    var atk_hitbox: Node2D = player.get("attack_hitbox") as Node2D
    if atk_shape != null and atk_shape.shape is RectangleShape2D:
        var rect_sz: Vector2 = (atk_shape.shape as RectangleShape2D).size
        var c: Vector2 = atk_hitbox.global_position if atk_hitbox != null else player.global_position
        return Rect2(c - rect_sz * 0.5, rect_sz)
    return Rect2()


static func try_clash_from_take_hit(actor: Node) -> bool:
    if actor == null or not is_instance_valid(actor) or not actor.is_inside_tree():
        return false
    var cmd: Variant = actor.get("active_attack")
    if not (cmd is Dictionary) or not can_clash_enemy(actor, cmd):
        return false
    var player := actor.get_tree().get_first_node_in_group("player")
    if not can_clash_player(player):
        return false
    var player_2d := player as Node2D
    var weapon_rect := player_weapon_rect(player_2d)
    var enemy_rect: Rect2 = actor.contact_attack_rect(cmd)
    if not weapon_rect.has_area() or not enemy_rect.has_area() or not weapon_rect.intersects(enemy_rect):
        return false
    if player.has_method("_attack_line_clear") and not player._attack_line_clear(enemy_rect.get_center()):
        if not (actor.has_method("_has_line_of_sight") and player is CollisionObject2D and actor._has_line_of_sight(player)):
            return false
    return resolve_blade_clash(actor, player_2d, weapon_rect, enemy_rect)


static func try_clash_from_enemy(actor: Node, target: Node, command: Dictionary, enemy_rect: Rect2, previous_position: Vector2 = Vector2.INF) -> bool:
    if not can_clash_enemy(actor, command) or not can_clash_player(target):
        return false
    var player_2d := target as Node2D
    var weapon_rect := player_weapon_rect(player_2d)
    if not weapon_rect.has_area() or not enemy_rect.has_area():
        return false
    var crossed := previous_position.is_finite() and SWEEP.contact(previous_position, (actor as Node2D).global_position, enemy_rect, weapon_rect)
    if not crossed and not weapon_rect.intersects(enemy_rect):
        return false
    if actor.has_method("_has_line_of_sight") and target is CollisionObject2D and not actor._has_line_of_sight(target):
        return false
    return resolve_blade_clash(actor, player_2d, weapon_rect, enemy_rect)


static func resolve_blade_clash(actor: Node, player: Node2D, weapon_rect: Rect2 = Rect2(), enemy_rect: Rect2 = Rect2()) -> bool:
    var cmd: Variant = actor.get("active_attack")
    if not (cmd is Dictionary) or not can_clash_enemy(actor, cmd) or not can_clash_player(player):
        return false
    if not weapon_rect.has_area():
        weapon_rect = player_weapon_rect(player)
    if not enemy_rect.has_area() and actor.has_method("contact_attack_rect"):
        enemy_rect = actor.contact_attack_rect(cmd)

    # 1. Mark swing/beat neutralized on both combatants so neither side loses HP.
    actor.set_meta(LAST_CLASH_TOKEN_META, clash_beat_token(actor))
    actor.attack_has_hit = true
    actor.contact_timer = maxf(float(actor.contact_timer), CLASH_ENEMY_STUN_SECONDS)
    if actor.has_method("shares_body_and_strike_contact") and actor.shares_body_and_strike_contact():
        actor.paid_body_or_strike_serial = actor.attack_execution_serial
    var hit_targets: Variant = player.get("hit_targets")
    if hit_targets is Dictionary:
        hit_targets[actor.get_instance_id()] = true
    if &"attack_hit_confirmed" in player:
        player.set(&"attack_hit_confirmed", true)
    actor.set_meta(&"blade_clash_count", int(actor.get_meta(&"blade_clash_count", 0)) + 1)
    player.set_meta(&"blade_clash_count", int(player.get_meta(&"blade_clash_count", 0)) + 1)

    # 2. Compute horizontal separation direction (player -> actor).
    var actor_2d := actor as Node2D
    var dx := actor_2d.global_position.x - player.global_position.x
    var atk_dir: Vector2 = player.get("current_attack_direction") if player.get("current_attack_direction") is Vector2 else Vector2.ZERO
    var dir := 1.0
    if absf(dx) > 1.0:
        dir = 1.0 if dx > 0.0 else -1.0
    elif absf(atk_dir.x) > 0.1:
        dir = signf(atk_dir.x)
    else:
        var raw_facing: Variant = player.get("facing")
        dir = -1.0 if (raw_facing is int and int(raw_facing) < 0) else 1.0

    # 3. Player contact protection, +12 silk energy, and ground recoil / aerial pogo lift.
    if &"enemy_contact_guard_timer" in player:
        player.set(&"enemy_contact_guard_timer", maxf(float(player.get("enemy_contact_guard_timer")), CLASH_CONTACT_GUARD_SECONDS))
    if player.has_method("gain_energy"):
        player.gain_energy(CLASH_ENERGY_GAIN, false)
    elif &"energy" in player and &"max_energy" in player:
        player.set(&"energy", mini(int(player.get("max_energy")), int(player.get("energy")) + CLASH_ENERGY_GAIN))

    var airborne: bool = (player.has_method("is_on_floor") and not player.is_on_floor()) or atk_dir.y > 0.5
    if &"velocity" in player:
        var vel: Vector2 = player.get("velocity")
        if airborne:
            vel.y = CLASH_AIR_LIFT_VELOCITY
            if atk_dir.y <= 0.5:
                vel.x = -dir * CLASH_AIR_RECOIL_X
            if &"air_jump_available" in player:
                player.set(&"air_jump_available", true)
            if &"dash_cooldown" in player:
                player.set(&"dash_cooldown", minf(float(player.get("dash_cooldown")), CLASH_DASH_COOLDOWN_CAP))
            if &"traversal_downstrike_active" in player:
                player.set(&"traversal_downstrike_active", false)
            if &"attack_pogo_paid" in player:
                player.set(&"attack_pogo_paid", true)
            if &"jump_apex_eligible" in player:
                player.set(&"jump_apex_eligible", true)
        else:
            vel.x = -dir * CLASH_GROUND_RECOIL_SPEED
        player.set(&"velocity", vel)
    if player.has_meta(&"pending_hit_recoil_x"):
        player.remove_meta(&"pending_hit_recoil_x")
    if player.has_meta(&"pending_hit_recoil_gen"):
        player.remove_meta(&"pending_hit_recoil_gen")

    # Sync blade arc to peak cel 2 immediately on clash.
    var blade_arc := player.get_node_or_null("PlayerBladeArc")
    if blade_arc != null and blade_arc.has_method("_sync_visual_state"):
        blade_arc._sync_visual_state()
        blade_arc.queue_redraw()

    # 4. Enemy reaction: light/medium deflect into 0.28s stun at 280 px/s; heavy/Boss poise-accumulate stagger(0.45).
    var wclass := resolve_weight_class(actor)
    var heavy_or_boss: bool = bool(actor.get("is_boss")) or wclass in ["heavy", "colossus"]
    actor.last_hit_direction = int(dir)
    if heavy_or_boss:
        if actor.has_method("apply_stagger"):
            actor.apply_stagger(CLASH_HEAVY_STAGGER)
        if actor.has_method("_start_hit_visuals") and String(actor.get("locomotion")) != "stationary":
            actor._start_hit_visuals(2, true)
    else:
        if String(cmd.get("type", "")) == "vault" and actor.get("ground_body") != null:
            actor.vault_needs_ground_landing = actor_2d.global_position.y < actor.attack_start_position.y - 0.5
        actor._cancel_unarmed_attack_effects()
        actor._clear_telegraph()
        actor.attack_recovery = false
        actor.recovery_velocity_x = 0.0
        actor.active_attack = {}
        actor.windup_elapsed = INF
        actor.pose_loop_animation = ""
        actor.pose_loop_role = ""
        actor.pose_loop_fit = 0.0
        actor.state = "recover"
        actor.state_timer = CLASH_ENEMY_STUN_SECONDS
        if String(actor.get("locomotion")) != "stationary":
            actor.knockback_velocity = dir * CLASH_ENEMY_RECOIL_SPEED
        actor._set_enemy_animation("hurt", true)
        actor._pose_sprite("hurt")
        actor._fit_animation_duration(CLASH_ENEMY_STUN_SECONDS)
        actor._apply_frame_fit()
        if actor.has_method("_start_hit_visuals") and String(actor.get("locomotion")) != "stationary":
            actor._start_hit_visuals(2, false)

    # 5. Audio & VFX: twin-cross gilded clash spark, +2 semitone chain clang, and FeelKit hitstop(80ms, 0.04) + kick.
    var overlap := weapon_rect.intersection(enemy_rect)
    var clash_point := overlap.get_center() if overlap.has_area() else (weapon_rect.get_center() + enemy_rect.get_center()) * 0.5
    CONTACT_ART.spawn_blade_clash(player, clash_point, Vector2(dir, 0.0))

    var now_usec := int(player.get_meta(PLAYER_CLASH_CLOCK_OVERRIDE_META, -1))
    if now_usec < 0:
        now_usec = Time.get_ticks_usec()
    var prev_usec := int(player.get_meta(PLAYER_CLASH_LAST_USEC_META, -1))
    var chain := 0
    if prev_usec >= 0 and now_usec - prev_usec <= CLASH_CHAIN_WINDOW_USEC:
        chain = mini(int(player.get_meta(PLAYER_CLASH_CHAIN_META, 0)) + 1, 6)
    var pitch := pow(2.0, float(chain * 2) / 12.0)
    player.set_meta(PLAYER_CLASH_LAST_USEC_META, now_usec)
    player.set_meta(PLAYER_CLASH_CHAIN_META, chain)
    player.set_meta(PLAYER_CLASH_PITCH_META, pitch)
    if player.has_method("_play_sfx"):
        player._play_sfx("guard_perfect", -4.0, pitch, "blade_clash", 0)

    var feel_node: Variant = player.get("feel")
    if feel_node is Node and is_instance_valid(feel_node):
        if feel_node.has_method("hitstop"):
            feel_node.hitstop(CLASH_HITSTOP_MS, CLASH_HITSTOP_SCALE)
        if player.has_method("_add_trauma"):
            player._add_trauma(CLASH_TRAUMA)
        if feel_node.has_method("add_kick"):
            var shake_scale := 1.0
            if player.has_method("_accessibility"):
                var raw_sc: Variant = player._accessibility().get("camera_shake", 1.0)
                if raw_sc is float or raw_sc is int:
                    shake_scale = clampf(float(raw_sc), 0.0, 1.0)
            if shake_scale > 0.0:
                feel_node.add_kick(Vector2(dir, 0.0), CLASH_CAMERA_KICK_PX * shake_scale, 0.11)
        if feel_node.has_method("melee_rumble"):
            feel_node.melee_rumble(&"attack_2", false, Vector2(dir, 0.0))

    if player.has_signal("combat_observed"):
        player.combat_observed.emit({"kind": "blade_clash", "enemy": String(actor.get("kind")), "heavy": heavy_or_boss, "pitch": pitch})
    return true


static func spawn_material_hit_chips(actor: Node, hit_direction: int = 1) -> Node2D:
    if actor == null or not is_instance_valid(actor) or not actor.is_inside_tree() or actor.is_queued_for_deletion():
        return null
    var dir := -1 if hit_direction < 0 else 1
    var bmat := resolve_body_material(actor)
    if bmat.is_empty():
        bmat = "flesh"
    var chips := MaterialHitChips.new()
    chips.name = "EnemyHitChips"
    chips.z_index = 56
    chips.top_level = true
    chips.material_kind = bmat
    chips.reduced_flash = CONTACT_ART.reduced_for(actor.get_tree())
    chips.palette = MATERIAL_CHIP_PALETTES.get(bmat, MATERIAL_CHIP_PALETTES["flesh"])
    var raw_spawn: Variant = actor.get("spawn_id")
    var seed_val := hash((String(raw_spawn) if raw_spawn is String else "") + ":mat_chip:" + bmat + ":" + str(Engine.get_physics_frames()))
    chips.init_particles(seed_val, dir, 4)
    if not VISUAL_POLICY.attach_secondary(actor, chips, &"motion", actor):
        return null
    var hurtbox: Rect2 = actor.get_hurtbox_rect() if actor.has_method("get_hurtbox_rect") else Rect2((actor as Node2D).global_position - Vector2(28.0, 44.0), Vector2(56.0, 56.0))
    var exit_x := hurtbox.get_center().x + float(dir) * (maxf(28.0, hurtbox.size.x * 0.82) + 8.0)
    chips.global_position = Vector2(exit_x, hurtbox.get_center().y)
    chips.set_meta("body_material", bmat)
    return chips


class MaterialHitChips extends Node2D:
    const INK := Color(0.08, 0.06, 0.08, 0.78)
    var material_kind := "flesh"
    var reduced_flash := false
    var palette: Array = []
    var lifetime := 0.26
    var age := 0.0
    var sampled := false
    var _positions := PackedVector2Array()
    var _velocities := PackedVector2Array()
    var _sizes := PackedFloat32Array()
    var _angles := PackedFloat32Array()
    var _spins := PackedFloat32Array()

    func init_particles(seed_val: int, dir: int, count: int = 4) -> void:
        var rng := RandomNumberGenerator.new()
        rng.seed = seed_val
        _positions.resize(count)
        _velocities.resize(count)
        _sizes.resize(count)
        _angles.resize(count)
        _spins.resize(count)
        for i in range(count):
            _positions[i] = Vector2(rng.randf_range(0.0, 5.0) * float(dir), rng.randf_range(-6.0, 6.0))
            var cone := rng.randf_range(-0.62, 0.38)
            var base_angle := 0.0 if dir > 0 else PI
            var launch := base_angle + (cone if dir > 0 else -cone)
            var speed := rng.randf_range(130.0, 225.0)
            _velocities[i] = Vector2.from_angle(launch) * speed + Vector2(0.0, -rng.randf_range(30.0, 88.0))
            _sizes[i] = rng.randf_range(2.8, 4.6)
            _angles[i] = rng.randf_range(0.0, TAU)
            _spins[i] = rng.randf_range(-10.0, 10.0)

    func _process(delta: float) -> void:
        if is_queued_for_deletion():
            return
        if is_inside_tree():
            var player := get_tree().get_first_node_in_group("player")
            if player != null and (player.get("ui_input_locked") == true):
                return
            reduced_flash = CONTACT_ART.reduced_for(get_tree())
        var step := maxf(0.0, delta) / maxf(Engine.time_scale, 0.001) if is_finite(delta) else 0.0
        if not sampled:
            sampled = true
        else:
            age += step
            var drag := exp(-step * 3.4)
            var grav := 210.0 if material_kind == "flesh" else 430.0
            for i in range(_positions.size()):
                var vel := _velocities[i]
                vel.x *= drag
                vel.y = vel.y * drag + grav * step
                _velocities[i] = vel
                _positions[i] += vel * step
                _angles[i] += _spins[i] * step
        if age >= lifetime:
            visible = false
            queue_free()
            return
        queue_redraw()

    func _draw() -> void:
        var t := clampf(age / maxf(0.001, lifetime), 0.0, 1.0)
        var alpha_fade := clampf((1.0 - t) / 0.38, 0.0, 1.0) * (0.56 if reduced_flash else 0.92)
        if alpha_fade <= 0.01:
            return
        for i in range(_positions.size()):
            var pos := _positions[i]
            var sz := _sizes[i]
            var col: Color = palette[i % maxi(1, palette.size())] if not palette.is_empty() else Color.WHITE
            col.a = alpha_fade
            var ang := _angles[i]
            if material_kind == "flesh":
                if i % 2 == 0:
                    var wisp := Vector2.from_angle(ang) * sz * 1.65
                    draw_line(pos - wisp, pos + wisp, col, 1.7, true)
                else:
                    draw_circle(pos, sz * 0.68, col)
            elif material_kind == "crystal" or material_kind == "armor":
                var ux := Vector2.from_angle(ang) * sz * 1.25
                var uy := Vector2(-ux.y, ux.x) * 0.55
                var quad := PackedVector2Array([pos + ux, pos + uy, pos - ux, pos - uy])
                draw_colored_polygon(quad, col)
                draw_polyline(PackedVector2Array([quad[0], quad[1], quad[2], quad[3], quad[0]]), Color(INK, INK.a * alpha_fade), 1.0, true)
            else:
                var p0 := pos + Vector2(sz, 0.0).rotated(ang)
                var p1 := pos + Vector2(-sz * 0.65, sz * 0.72).rotated(ang)
                var p2 := pos + Vector2(-sz * 0.82, -sz * 0.55).rotated(ang)
                draw_colored_polygon(PackedVector2Array([p0, p1, p2]), col)
                draw_polyline(PackedVector2Array([p0, p1, p2, p0]), Color(INK, INK.a * alpha_fade), 1.0, true)
