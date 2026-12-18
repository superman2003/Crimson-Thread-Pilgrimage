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
const WALL_CLOCK_MAX_STEP := 0.032
const CLASH_FLARE_META := &"blade_clash_flare"
const MATERIAL_CHIP_SILHOUETTES := {
    "flesh": "droplet_arc",
    "chitin": "curved_splinter",
    "armor": "forged_spark",
    "crystal": "prismatic_rhomboid",
}


static func chip_silhouette_for_material(body_material: String) -> String:
    return String(MATERIAL_CHIP_SILHOUETTES.get(body_material, "droplet_arc"))


static func clash_chain_tier(chain_count: int) -> int:
    return clampi(chain_count, 1, 3)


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

    # 5. Audio & VFX: harmonic forged X-cross clash flare, twin-cross gilded spark, +2 semitone chain clang, and FeelKit hitstop(80ms, 0.04) + kick.
    var overlap := weapon_rect.intersection(enemy_rect)
    var clash_point := overlap.get_center() if overlap.has_area() else (weapon_rect.get_center() + enemy_rect.get_center()) * 0.5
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
    CONTACT_ART.spawn_blade_clash(player, clash_point, Vector2(dir, 0.0))
    spawn_blade_clash_flare(player, clash_point, Vector2(dir, 0.0), chain + 1, resolve_body_material(actor))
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


static func spawn_blade_clash_flare(host: Node2D, world_point: Vector2, direction: Vector2, chain_count: int = 1, body_material: String = "") -> Node2D:
    if not is_instance_valid(host) or not host.is_inside_tree() or host.is_queued_for_deletion():
        return null
    var safe_dir := direction.normalized() if (direction.is_finite() and not direction.is_zero_approx()) else Vector2.RIGHT
    var count := maxi(1, chain_count)
    var tier := clash_chain_tier(count)
    var flare := BladeClashFlare.new()
    flare.name = "BladeClashFlare"
    flare.z_index = VISUAL_POLICY.SECONDARY_MAX_Z
    flare.top_level = true
    flare.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
    flare.owner_ref = weakref(host)
    flare.clash_direction = safe_dir
    flare.chain_count = count
    flare.chain_tier = tier
    flare.body_material = body_material
    flare.lifetime = 0.22 + float(tier - 1) * 0.04
    flare.reduced_flash = CONTACT_ART.reduced_for(host.get_tree())
    flare.sync_blend_material()
    var seed_val := hash("clash_flare:" + str(host.get_instance_id()) + ":" + str(count) + ":" + str(Engine.get_physics_frames()))
    flare.init_flare(seed_val)
    if not VISUAL_POLICY.attach_secondary(host, flare, &"motion", host):
        return null
    flare.global_position = world_point
    flare.set_meta(CLASH_FLARE_META, true)
    flare.set_meta(&"clash_chain_count", count)
    flare.set_meta(&"clash_chain_tier", tier)
    flare.set_meta(&"body_material", body_material)
    return flare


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
    chips.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
    chips.material_kind = bmat
    chips.silhouette_kind = chip_silhouette_for_material(bmat)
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
    chips.set_meta("chip_silhouette", chips.silhouette_kind)
    return chips


class BladeClashFlare extends Node2D:
    const NEEDLE_CRIMSON := Color("e25444")
    const NEEDLE_IVORY := Color("fff7e6")
    const STEEL_BRONZE := Color("d49844")
    const STEEL_EDGE := Color("e6eff7")
    const OVERTONE_BRONZE := Color("c9853b")
    const OVERTONE_GOLD := Color("f7d478")
    const OVERTONE_CREST := Color("fff2cf")
    const INK_NODE := Color(0.08, 0.06, 0.09, 0.84)

    var owner_ref: WeakRef
    var clash_direction := Vector2.RIGHT
    var chain_count := 1
    var chain_tier := 1
    var body_material := ""
    var reduced_flash := false
    var lifetime := 0.22
    var age := 0.0
    var sampled := false
    var _add_mat: CanvasItemMaterial
    var _spark_angles := PackedFloat32Array()
    var _spark_speeds := PackedFloat32Array()
    var _spark_lengths := PackedFloat32Array()
    var _quad := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
    var _last_ring_count := 0
    var _last_spark_count := 0
    var _last_primitive_count := 0
    var _last_draw_reduced := false

    func sync_blend_material() -> void:
        if reduced_flash:
            if material != null:
                material = null
            return
        if _add_mat == null:
            _add_mat = CanvasItemMaterial.new()
            _add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
        if material != _add_mat:
            material = _add_mat

    func init_flare(seed_val: int) -> void:
        var spark_count := 4 + (clampi(chain_tier, 1, 3) - 1) * 2
        _spark_angles.resize(spark_count)
        _spark_speeds.resize(spark_count)
        _spark_lengths.resize(spark_count)
        var rng := RandomNumberGenerator.new()
        rng.seed = seed_val
        var base_angle := clash_direction.angle()
        for i in range(spark_count):
            var band := float(i) / float(maxi(1, spark_count)) * TAU
            var jitter := rng.randf_range(-0.18, 0.18)
            _spark_angles[i] = base_angle + band + 0.34 + jitter
            _spark_speeds[i] = rng.randf_range(0.88, 1.24) + float(chain_tier - 1) * 0.14
            _spark_lengths[i] = rng.randf_range(12.0, 20.0) + float(chain_tier - 1) * 3.5

    func _draw_taper(x0: float, x1: float, half_w: float, col: Color) -> void:
        var mid := (x0 + x1) * 0.5
        _quad[0] = Vector2(x1, 0.0)
        _quad[1] = Vector2(mid, half_w)
        _quad[2] = Vector2(x0, 0.0)
        _quad[3] = Vector2(mid, -half_w)
        draw_colored_polygon(_quad, col)
        _last_primitive_count += 1

    func _process(delta: float) -> void:
        if is_queued_for_deletion():
            return
        var host: Variant = owner_ref.get_ref() if owner_ref != null else null
        if not is_instance_valid(host) or (host as Node).is_queued_for_deletion():
            visible = false
            queue_free()
            return
        if host.get("ui_input_locked") == true or host.get("combat_visuals_paused") == true:
            return
        if is_inside_tree():
            reduced_flash = CONTACT_ART.reduced_for(get_tree())
            sync_blend_material()
        var raw_wall := maxf(0.0, delta) / maxf(Engine.time_scale, 0.001) if is_finite(delta) else 0.0
        var step := minf(raw_wall, WALL_CLOCK_MAX_STEP)
        if not sampled:
            sampled = true
        else:
            age += step
        if age >= lifetime:
            visible = false
            queue_free()
            return
        queue_redraw()

    func _draw() -> void:
        _last_ring_count = 0
        _last_spark_count = 0
        _last_primitive_count = 0
        _last_draw_reduced = reduced_flash
        var t := clampf(age / maxf(0.001, lifetime), 0.0, 1.0)
        var alpha_fade := clampf((1.0 - t) / 0.42, 0.0, 1.0)
        if alpha_fade <= 0.01:
            return
        var tier := clampi(chain_tier, 1, 3)
        var base_angle := clash_direction.angle()
        var intensity := 0.44 if reduced_flash else 1.0

        # 1. Chain-escalating bronze-gold acoustic overtone rings (1, 2, or 3 concentric waves).
        var ring_colors := [OVERTONE_BRONZE, OVERTONE_GOLD, OVERTONE_CREST]
        draw_set_transform(Vector2.ZERO, base_angle, Vector2(0.80, 1.16))
        for r_i in range(tier):
            var delay := float(r_i) * 0.07
            var rt := clampf((t - delay) / maxf(0.12, 0.90 - delay), 0.0, 1.0)
            var ease_r := 1.0 - pow(1.0 - rt, 2.35)
            var r_min := 11.0 + float(r_i) * 3.0
            var r_max := 48.0 + float(tier - 1) * 10.0 + float(r_i) * 14.0
            var radius := lerpf(r_min, r_max, ease_r)
            var ring_alpha := pow(1.0 - rt, 1.45) * (0.38 if reduced_flash else (0.72 - float(r_i) * 0.10))
            if ring_alpha > 0.01:
                var rc: Color = ring_colors[mini(r_i, ring_colors.size() - 1)]
                var stroke_w := lerpf(2.5 - float(r_i) * 0.35, 0.65, rt) * (0.72 if reduced_flash else 1.0)
                draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, Color(rc.r, rc.g, rc.b, ring_alpha), stroke_w, false)
                _last_ring_count += 1
                _last_primitive_count += 1
        if tier >= 3 and not reduced_flash and t < 0.68:
            var chime_alpha := (1.0 - t / 0.68) * 0.74
            var chime_r := lerpf(24.0, 56.0, 1.0 - pow(1.0 - t, 2.0))
            for c_i in range(4):
                var c_dir := Vector2.from_angle(PI * 0.25 + float(c_i) * PI * 0.5)
                draw_line(c_dir * (chime_r - 5.0), c_dir * (chime_r + 6.5), Color(OVERTONE_CREST.r, OVERTONE_CREST.g, OVERTONE_CREST.b, chime_alpha), 1.4, false)
                _last_primitive_count += 1

        # 2. Asymmetric forged X-cross needle-vs-steel parry flare at clash midpoint.
        var flare_win := 0.62
        if t < flare_win:
            var ft := clampf(1.0 - t / flare_win, 0.0, 1.0)
            var scale_boost := 1.0 + float(tier - 1) * 0.14
            # Axis A: Slender crimson-thread pilgrimage needle (-0.56 rad, asymmetric forward reach).
            var needle_fwd := 56.0 * scale_boost * (0.76 + 0.24 * ft)
            var needle_back := 32.0 * scale_boost * (0.74 + 0.26 * ft)
            var needle_w := maxf(1.5, 4.2 * ft * (0.72 if reduced_flash else 1.0))
            draw_set_transform(Vector2.ZERO, base_angle - 0.56, Vector2.ONE)
            _draw_taper(-needle_back, needle_fwd, needle_w, Color(NEEDLE_CRIMSON.r, NEEDLE_CRIMSON.g, NEEDLE_CRIMSON.b, 0.86 * ft * intensity))
            _draw_taper(-needle_back * 0.82, needle_fwd * 0.94, needle_w * 0.44, Color(NEEDLE_IVORY.r, NEEDLE_IVORY.g, NEEDLE_IVORY.b, 0.96 * ft * intensity))
            # Axis B: Broader tempered steel enemy blade (+0.68 rad, heavier counter-bevel).
            var steel_fwd := 42.0 * scale_boost * (0.76 + 0.24 * ft)
            var steel_back := 36.0 * scale_boost * (0.76 + 0.24 * ft)
            var steel_w := maxf(2.0, 5.6 * ft * (0.72 if reduced_flash else 1.0))
            draw_set_transform(Vector2.ZERO, base_angle + 0.68, Vector2.ONE)
            _draw_taper(-steel_back, steel_fwd, steel_w, Color(STEEL_BRONZE.r, STEEL_BRONZE.g, STEEL_BRONZE.b, 0.84 * ft * intensity))
            _draw_taper(-steel_back * 0.78, steel_fwd * 0.88, steel_w * 0.46, Color(STEEL_EDGE.r, STEEL_EDGE.g, STEEL_EDGE.b, 0.92 * ft * intensity))
            # Center parry knot diamond.
            draw_set_transform(Vector2.ZERO, base_angle, Vector2.ONE)
            var knot_r := (6.4 + float(tier - 1) * 1.2) * ft
            if reduced_flash:
                _draw_taper(-knot_r * 1.15, knot_r * 1.15, knot_r * 0.72, Color(INK_NODE.r, INK_NODE.g, INK_NODE.b, 0.62 * ft))
            _draw_taper(-knot_r, knot_r, knot_r * 0.62, Color(OVERTONE_CREST.r, OVERTONE_CREST.g, OVERTONE_CREST.b, 0.94 * ft * intensity))

        # 3. Escalating directional spark vectors (4 / 6 / 8 forged spark needles).
        var spark_fade := (1.0 - t) * (1.0 - t) * intensity
        if spark_fade > 0.01:
            var sp := 1.0 - pow(1.0 - t, 2.2)
            for i in range(_spark_angles.size()):
                var ang := _spark_angles[i]
                var dist := lerpf(9.0, 62.0 * _spark_speeds[i], sp)
                var slen := _spark_lengths[i] * lerpf(1.0, 0.28, t)
                var sw := lerpf(1.9, 0.5, t)
                draw_set_transform(Vector2.ZERO, ang, Vector2.ONE)
                _draw_taper(dist - slen * 0.55, dist + slen * 0.45, sw * 1.35, Color(OVERTONE_BRONZE.r, OVERTONE_BRONZE.g, OVERTONE_BRONZE.b, 0.82 * spark_fade))
                if not reduced_flash:
                    _draw_taper(dist - slen * 0.30, dist + slen * 0.55, sw * 0.68, Color(NEEDLE_IVORY.r, NEEDLE_IVORY.g, NEEDLE_IVORY.b, 0.95 * spark_fade))
                _last_spark_count += 1

        draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


class MaterialHitChips extends Node2D:
    const INK := Color(0.08, 0.06, 0.08, 0.80)
    const ARMOR_CORE := Color("fff6db")
    var material_kind := "flesh"
    var silhouette_kind := "droplet_arc"
    var reduced_flash := false
    var palette: Array = []
    var lifetime := 0.26
    var age := 0.0
    var sampled := false
    var _positions := PackedVector2Array()
    var _prev_positions := PackedVector2Array()
    var _velocities := PackedVector2Array()
    var _sizes := PackedFloat32Array()
    var _angles := PackedFloat32Array()
    var _spins := PackedFloat32Array()
    var _last_primitive_count := 0

    func init_particles(seed_val: int, dir: int, count: int = 4) -> void:
        var rng := RandomNumberGenerator.new()
        rng.seed = seed_val
        _positions.resize(count)
        _prev_positions.resize(count)
        _velocities.resize(count)
        _sizes.resize(count)
        _angles.resize(count)
        _spins.resize(count)
        for i in range(count):
            var start_pos := Vector2(rng.randf_range(0.0, 5.0) * float(dir), rng.randf_range(-6.0, 6.0))
            _positions[i] = start_pos
            _prev_positions[i] = start_pos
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
        var raw_wall := maxf(0.0, delta) / maxf(Engine.time_scale, 0.001) if is_finite(delta) else 0.0
        var step := minf(raw_wall, WALL_CLOCK_MAX_STEP)
        if not sampled:
            sampled = true
        else:
            age += step
            var drag := exp(-step * 3.4)
            var grav := 210.0 if material_kind == "flesh" else 430.0
            for i in range(_positions.size()):
                _prev_positions[i] = _positions[i]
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
        _last_primitive_count = 0
        silhouette_kind = String(MATERIAL_CHIP_SILHOUETTES.get(material_kind, "droplet_arc"))
        var t := clampf(age / maxf(0.001, lifetime), 0.0, 1.0)
        var alpha_fade := clampf((1.0 - t) / 0.38, 0.0, 1.0) * (0.56 if reduced_flash else 0.92)
        if alpha_fade <= 0.01:
            return
        var ink := Color(INK, INK.a * alpha_fade)
        for i in range(_positions.size()):
            var pos := _positions[i]
            var vel := _velocities[i]
            var sz := _sizes[i]
            var col: Color = palette[i % maxi(1, palette.size())] if not palette.is_empty() else Color.WHITE
            col.a = alpha_fade
            var ang := _angles[i]
            var vel_dir := vel.normalized() if vel.length_squared() > 1.0 else Vector2.from_angle(ang)
            var vel_perp := Vector2(-vel_dir.y, vel_dir.x)
            if material_kind == "flesh":
                # Crimson droplet arcs: velocity-aligned tapered teardrop + curved trailing wisp arc.
                var tail := pos - vel_dir * (sz * 2.1)
                var head := pos + vel_dir * (sz * 0.95)
                var drop := PackedVector2Array([
                    head,
                    pos + vel_dir * (sz * 0.15) + vel_perp * (sz * 0.62),
                    tail,
                    pos + vel_dir * (sz * 0.15) - vel_perp * (sz * 0.62),
                ])
                draw_colored_polygon(drop, col)
                _last_primitive_count += 1
                var prev_p := _prev_positions[i] if i < _prev_positions.size() else tail
                var arc_start := prev_p.lerp(tail, 0.35)
                draw_line(arc_start, pos, Color(col.r, col.g, col.b, alpha_fade * 0.72), 1.35, false)
                _last_primitive_count += 1
            elif material_kind == "chitin":
                # Curved amber shell splinters: bowed crescent carapace shard + warm inner bevel + ink edge.
                var c0 := pos + Vector2(sz * 1.25, -sz * 0.18).rotated(ang)
                var c1 := pos + Vector2(sz * 0.18, sz * 0.78).rotated(ang)
                var c2 := pos + Vector2(-sz * 1.15, sz * 0.32).rotated(ang)
                var c3 := pos + Vector2(-sz * 0.20, -sz * 0.12).rotated(ang)
                var splinter := PackedVector2Array([c0, c1, c2, c3])
                draw_colored_polygon(splinter, col)
                draw_polyline(PackedVector2Array([c0, c1, c2, c3, c0]), ink, 1.0, false)
                _last_primitive_count += 2
            elif material_kind == "armor":
                # Hot-forged steel sparks: velocity-stretched blazing needle + ivory filament core.
                var stretch := clampf(vel.length() / 135.0, 0.9, 2.2)
                var tip := pos + vel_dir * (sz * 1.55 * stretch)
                var tail := pos - vel_dir * (sz * 1.35 * stretch)
                var mid := pos
                var spark_w := sz * 0.36
                var needle := PackedVector2Array([tip, mid + vel_perp * spark_w, tail, mid - vel_perp * spark_w])
                draw_colored_polygon(needle, col)
                _last_primitive_count += 1
                if not reduced_flash:
                    draw_line(tail.lerp(mid, 0.35), tip, Color(ARMOR_CORE.r, ARMOR_CORE.g, ARMOR_CORE.b, alpha_fade * 0.95), 1.1, false)
                    _last_primitive_count += 1
            else:
                # Crystal: prismatic rhomboid shards with split dual-tone refraction facets + crisp ink rim.
                var ux := Vector2.from_angle(ang) * sz * 1.45
                var uy := Vector2(-ux.y, ux.x) * 0.52
                var p_top := pos + ux
                var p_right := pos + uy
                var p_bot := pos - ux
                var p_left := pos - uy
                var alt_col: Color = palette[(i + 1) % maxi(1, palette.size())] if palette.size() > 1 else Color("b8cbe0")
                alt_col.a = alpha_fade
                draw_colored_polygon(PackedVector2Array([p_top, p_right, p_bot]), col)
                draw_colored_polygon(PackedVector2Array([p_top, p_bot, p_left]), alt_col)
                draw_polyline(PackedVector2Array([p_top, p_right, p_bot, p_left, p_top]), ink, 1.0, false)
                _last_primitive_count += 3
