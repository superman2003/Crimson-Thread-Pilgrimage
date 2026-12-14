extends RefCounted
## Running an attack: start, wind-up, aim, active frames, authored combos, recovery and contact damage.
## Moved out of enemy_actor.gd unchanged in behaviour; it keeps one-line
## methods of the same names, so callers and validations are unaffected.
const BOSS_STYLE := preload("res://scripts/boss_combat_style.gd")
const COMBAT_AUDIO := preload("res://scripts/enemy_combat_audio.gd")
const CONTACT_ART := preload("res://scripts/player_contact_art.gd")
const ENEMY_ATTACK_CHOICE := preload("res://scripts/enemy_attack_choice.gd")
const MINOR_SKILL_ART := preload("res://scripts/minor_enemy_skill_art.gd")
const BOSS_SKILL_ART := preload("res://scripts/boss_skill_art.gd")
const SEAL_PRESENTATION := preload("res://scripts/seal_presentation.gd")
const SWEEP := preload("res://scripts/enemy_motion_sweep.gd")
const PLAYER_DAMAGE := preload("res://scripts/player_damage.gd")
const BLADE_CLASH := preload("res://scripts/combat_blade_clash.gd")
const VISUAL_POLICY := preload("res://scripts/combat_visual_policy.gd")
const ENEMY_AUDIO := preload("res://scripts/enemy_audio.gd")
const RANGED_ATTACK_TYPES := ["projectile", "fan", "mortar", "beam", "pool", "rootline", "wave"]
const GLINT_MELEE_TYPES := ["melee", "lunge", "combo", "vault", "dive", "retreat", "feint", "aoe", "shockwave"]
const OFFSCREEN_RANGED_MARGIN := 64.0


class BossWeaponGlint extends Node2D:
    var owner_actor: Node2D = null
    var attack_serial := -1
    var direction := 1
    var windup_duration := 0.55
    var elapsed := 0.0
    var lethal := false
    var reduced_flash := false

    func _process(delta: float) -> void:
        if is_queued_for_deletion():
            return
        if not is_instance_valid(owner_actor) or owner_actor.is_queued_for_deletion() \
                or owner_actor.get("dying") == true or not owner_actor.is_inside_tree() \
                or (owner_actor.has_method("world_residency_active") and not owner_actor.world_residency_active()) \
                or String(owner_actor.get("state")) != "windup" \
                or int(owner_actor.get("attack_execution_serial")) != attack_serial:
            visible = false
            queue_free()
            return
        if is_inside_tree():
            var player := get_tree().get_first_node_in_group("player")
            if player != null and (player.get("ui_input_locked") == true):
                return
            reduced_flash = CONTACT_ART.reduced_for(get_tree())
        if is_finite(delta) and delta > 0.0:
            elapsed += delta
        if elapsed >= windup_duration + 0.05:
            visible = false
            queue_free()
            return
        queue_redraw()

    func _draw() -> void:
        var u := clampf(elapsed / maxf(0.08, windup_duration), 0.0, 1.0)
        var envelope := sin(clampf(u, 0.08, 0.96) * PI)
        var alpha := (0.55 if reduced_flash else 0.95) * envelope
        if alpha <= 0.02:
            return
        var dir_f := 1.0 if direction >= 0 else -1.0
        var blade_angle := -0.58 * dir_f
        var axis := Vector2.from_angle(blade_angle)
        var perp := Vector2(-axis.y, axis.x)
        var reach := (25.0 if lethal else 20.5) * lerpf(0.76, 1.12, envelope)
        var cross_len := (11.5 if lethal else 9.0) * lerpf(0.72, 1.08, envelope)
        var rim_col := Color(0.96, 0.84, 0.62, alpha * 0.72) if lethal else Color(0.70, 0.82, 0.96, alpha * 0.68)
        var core_col := Color(0.97, 0.99, 1.0, alpha)
        draw_colored_polygon(PackedVector2Array([
            axis * (reach * 1.12),
            perp * 3.1,
            -axis * (reach * 0.96),
            -perp * 3.1,
        ]), rim_col)
        draw_colored_polygon(PackedVector2Array([
            axis * reach,
            perp * 1.8,
            -axis * (reach * 0.86),
            -perp * 1.8,
        ]), core_col)
        draw_colored_polygon(PackedVector2Array([
            perp * cross_len,
            axis * 1.6,
            -perp * cross_len,
            -axis * 1.6,
        ]), core_col)
        draw_circle(Vector2.ZERO, 2.8 if not lethal else 3.4, Color(1.0, 1.0, 1.0, alpha))


static func clear_weapon_glint(actor: Node) -> void:
    if actor == null or not is_instance_valid(actor):
        return
    for child in actor.get_children():
        if is_instance_valid(child) and not child.is_queued_for_deletion() and (child.name == "BossWeaponGlint" or bool(child.get_meta("boss_weapon_glint", false))):
            child.visible = false
            child.name = "RetiringBossWeaponGlint"
            actor.remove_child(child)
            child.queue_free()


static func _spawn_weapon_glint(actor: Node, command: Dictionary) -> BossWeaponGlint:
    clear_weapon_glint(actor)
    if actor == null or not is_instance_valid(actor) or not actor.is_inside_tree() or not bool(actor.get("is_boss")):
        return null
    if not bool(command.get("blockable", true)):
        return null
    var attack_type := String(command.get("type", "melee"))
    if attack_type not in GLINT_MELEE_TYPES:
        return null
    var glint := BossWeaponGlint.new()
    glint.name = "BossWeaponGlint"
    glint.z_index = 72
    glint.owner_actor = actor as Node2D
    glint.attack_serial = int(actor.attack_execution_serial)
    var dir_val := int(actor.attack_direction) if int(actor.attack_direction) != 0 else (int(actor.direction) if int(actor.direction) != 0 else 1)
    glint.direction = -1 if dir_val < 0 else 1
    glint.windup_duration = maxf(0.15, float(command.get("windup", 0.55)))
    glint.lethal = ENEMY_AUDIO.command_is_lethal_telegraph(actor, command)
    glint.reduced_flash = CONTACT_ART.reduced_for(actor.get_tree())
    glint.position = Vector2(float(glint.direction) * 34.0, -44.0)
    glint.set_meta("boss_weapon_glint", true)
    if not VISUAL_POLICY.attach_secondary(actor, glint, &"state", actor):
        return null
    return glint


static func _actor_visible_for_ranged(actor: Node) -> bool:
    if actor.is_boss or not actor.is_inside_tree():
        return true
    var viewport: Viewport = actor.get_viewport()
    if viewport == null:
        return true
    var camera: Camera2D = viewport.get_camera_2d()
    if camera == null or not is_instance_valid(camera) or not camera.enabled:
        return true
    var visible_rect: Rect2 = viewport.get_visible_rect()
    if visible_rect.size.x <= 0.0 or visible_rect.size.y <= 0.0:
        return true
    var zoom: Vector2 = camera.zoom
    var safe_zoom := Vector2(maxf(absf(zoom.x), 0.01), maxf(absf(zoom.y), 0.01))
    var world_size := Vector2(visible_rect.size.x / safe_zoom.x, visible_rect.size.y / safe_zoom.y)
    var center: Vector2 = camera.get_screen_center_position()
    var view_world := Rect2(center - world_size * 0.5, world_size).grow(OFFSCREEN_RANGED_MARGIN)
    var actor_rect: Rect2 = actor.get_hurtbox_rect() if actor.has_method("get_hurtbox_rect") else Rect2((actor as Node2D).global_position - Vector2(24.0, 48.0), Vector2(48.0, 48.0))
    return view_world.intersects(actor_rect)

static func try_start_attack(actor: Node, target: CharacterBody2D) -> bool:
    if target == null or actor.ai_commands.is_empty() or not actor._has_line_of_sight(target):
        actor.waiting_for_turn = false
        return false
    # Refresh crowd-circle turn-waiting up front so a freed attacker slot clears
    # waiting_for_turn even when a short-range actor is outside attack reach.
    var over_cap: bool = not actor.is_boss and not actor.is_elite and actor._count_other_attackers(target) >= actor.MAX_SIMULTANEOUS_ATTACKERS
    actor.waiting_for_turn = over_cap
    var desire_threshold: float = actor._attack_desire_threshold()
    if actor._boss_tactical_enabled():
        actor._prepare_boss_tactic(target)
        if ["evade", "reposition", "observe"].has(actor.boss_tactic):
            actor.last_ai_decision = "tactic:" + actor.boss_tactic
            return false
        if actor.boss_tactic == "space" and actor.attack_desire < desire_threshold * 1.12:
            actor.last_ai_decision = "tactic:space"
            return false
    if actor.attack_desire < desire_threshold and actor._player_command_pressure(actor.last_player_command) < 0.85:
        actor.last_ai_decision = "build_desire"
        return false
    var ranged_visible := _actor_visible_for_ranged(actor)
    var candidates: Array = []
    var offscreen_blocked := false
    for command in actor.ai_commands:
        var id := String(command.get("id", "attack"))
        if float(actor.cooldowns.get(id, 0.0)) <= 0.0 and actor._attack_can_reach_target(command, target):
            if not ranged_visible and String(command.get("type", "")) in RANGED_ATTACK_TYPES:
                offscreen_blocked = true
                continue
            candidates.append(command)
    if candidates.is_empty():
        if offscreen_blocked:
            actor.last_ai_decision = "offscreen_hold"
        elif over_cap:
            actor.last_ai_decision = "wait_turn"
        return false
    # Take turns: a crowd circles while two of them press; elites cut ahead of
    # ordinary crowds, while recent wind-ups stagger ordinary/duo-elite starts
    # without pushing short-range attackers out to the 150px waiting ring.
    if over_cap:
        actor.last_ai_decision = "wait_turn"
        return false
    if not actor.is_boss and ENEMY_ATTACK_CHOICE.ally_recently_started_windup(actor, target):
        actor.last_ai_decision = "stagger_hold"
        return false
    var chosen: Dictionary = actor._choose_attack(candidates, target)
    actor.attack_repeat_count = actor.attack_repeat_count + 1 if String(chosen.get("id", "")) == actor.last_attack_id else 0
    actor._face_target(target)
    actor._begin_attack(chosen)
    return true


static func begin_attack(actor: Node, command: Dictionary) -> void:
    if actor.dying or actor.is_queued_for_deletion() or not actor.world_residency_active():
        return
    actor.waiting_for_turn = false
    if not actor.is_boss and String(command.get("type",""))=="combo" and not command.has("combo_beats") and actor._attack_animation_base(command) in actor.authored_combat_sequences and MINOR_SKILL_ART.ready_for(actor,command):
        command=command.duplicate(true)
        var beats:=clampi(ceili(float(command.get("active",.6))/.2),2,4)
        var starts: Array=[]
        for index in beats:starts.append(float(index)/beats)
        command.combo_beats=starts
        command.combo_beat_width=.65/beats
        command.combo_alternate_sides=false
    actor.attack_execution_serial += 1
    actor.active_attack = command
    actor.attack_recovery=false
    actor.recovery_velocity_x=0.0
    actor.attack_elapsed=0
    actor.vault_rise_blocked=false
    actor.vault_rise_landed=false
    actor.vault_needs_ground_landing=false
    if actor.ground_body != null:
        actor.ground_body.reset_vault_landing()
    actor.pose_loop_role=""
    actor.pose_loop_animation=""
    actor.pose_loop_fit=0.0
    actor.trail_clock=0
    actor.attack_start_position=actor.global_position
    var target_node: CharacterBody2D = actor._target_player()
    actor.attack_target=target_node.global_position-Vector2(0,42) if target_node!=null else actor.global_position+Vector2(actor.direction*140,-24)
    actor._aim_attack(command, target_node as CharacterBody2D)
    actor.attack_has_hit = false
    actor.attack_direction = actor.direction
    actor.combo_origin_direction=actor.attack_direction
    actor.combo_visual_stage=""
    actor.boss_attack_history=actor.boss_target_history.duplicate()
    var no_blink_receipt: Array[bool] = []
    actor.boss_blink_wound_receipt = no_blink_receipt
    if String(command.get("boss_pattern",""))=="mirror_committed_shift":actor.boss_blink_destination=BOSS_STYLE.blink_destination(actor,command)
    actor.last_attack_id = String(command.get("id", "attack"))
    actor.last_ai_decision = "attack:" + actor.last_attack_id
    if actor._boss_tactical_enabled():
        actor.boss_tactic = "attack"
        actor.boss_tactic_timer = float(command.get("windup", 0.25)) + float(command.get("active", 0.16))
        actor.boss_press_timer = maxf(0.0, actor.boss_press_timer - float(command.get("desire_cost", 0.72)) * 0.35)
    actor.attack_desire = maxf(0.0, actor.attack_desire - float(command.get("desire_cost", 0.72 if actor.is_boss else 0.86)))
    actor.state = "windup"
    actor.windup_elapsed = 0.0
    actor.state_timer = float(command.get("windup", 0.25))
    actor.cooldowns[String(command.get("id", "attack"))] = float(command.get("cooldown", 1.2))
    if not actor.original_visual:
        actor._set_enemy_animation(String(command.get("animation", "attack")), true)
    actor._pose_sprite("windup", command)
    actor._play_attack_sfx("windup")
    actor._show_telegraph(command)
    actor._spawn_windup_vfx(command)
    if String(command.get("boss_pattern",""))=="mirror_committed_shift":BOSS_SKILL_ART.spawn_arrival(actor,command,actor.boss_blink_destination)
    var is_lethal_cue := ENEMY_AUDIO.command_is_lethal_telegraph(actor, command)
    actor.set_meta(&"_active_lethal_telegraph", is_lethal_cue)
    if not bool(command.get("blockable", true)):
        clear_weapon_glint(actor)
        var cue_duration := minf(1.25, maxf(0.15, float(command.get("windup", 0.5))))
        var presentation := Node2D.new()
        presentation.name = "UnblockablePresentation"
        presentation.set_meta("unblockable_presentation", true)
        presentation.set_meta("unblockable_duration", cue_duration)
        presentation.set_script(SEAL_PRESENTATION)
        if actor.is_inside_tree():
            presentation.reduced_flash = CONTACT_ART.reduced_for(actor.get_tree())
        actor.add_child(presentation)
        var cue_dir := int(actor.attack_direction) if int(actor.attack_direction) != 0 else (int(actor.direction) if int(actor.direction) != 0 else 1)
        var chest_offset := Vector2(float(cue_dir) * (24.0 if actor.is_boss else 14.0), -46.0 if actor.is_boss else -52.0)
        presentation.cue_unblockable(actor.global_position + chest_offset, cue_dir, is_lethal_cue)
        for effect in presentation._effects:
            if is_instance_valid(effect) and not effect.is_queued_for_deletion():
                effect.lifetime = cue_duration
        var cleanup: Tween = presentation.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
        actor.combat_tweens.append(cleanup)
        if actor.combat_visuals_paused:
            cleanup.pause()
        presentation.set_meta("cleanup_tween", cleanup)
        cleanup.tween_interval(cue_duration + 0.15)
        cleanup.tween_callback(Callable(presentation, "queue_free"))
    elif actor.is_boss:
        _spawn_weapon_glint(actor, command)
    if String(command.get("type","")) in ["beam","pool","rootline"]:
        actor._spawn_command_effects(command,true)


static func update_windup(actor: Node, delta: float) -> void:
    if is_finite(delta) and delta > 0.0:
        actor.windup_elapsed = delta if not is_finite(actor.windup_elapsed) else actor.windup_elapsed + delta
    actor.state_timer -= delta
    actor._advance_pose_loop()
    if actor.state_timer <= 0.0:
        clear_weapon_glint(actor)
        actor.state = "active"
        actor.windup_elapsed = INF
        actor._stop_parade_layer()
        actor.state_timer = float(actor.active_attack.get("active", 0.16))
        # Flight wind-ups continue hovering. Start the dive where the actor
        # actually is when released, without changing the committed aim.
        if actor.locomotion == "flight" and String(actor.active_attack.get("type", "")) == "dive":
            actor.attack_start_position = actor.global_position
        if actor.active_attack.has("combo_beats"):
            update_authored_combo(actor, 0.0)
        else:
            actor._pose_sprite("active", actor.active_attack)
            actor._play_attack_sfx("active")
            actor._spawn_attack_burst_vfx(actor.active_attack)
        if String(actor.active_attack.get("type","")) not in ["beam","pool","rootline"]:
            actor._spawn_command_effects(actor.active_attack,false)


static func aim_attack(actor: Node, command: Dictionary, target: CharacterBody2D) -> void:
    # Aimed shots and dives commit at wind-up start to a capped partial lead on
    # the player's current motion; the telegraph and the release then agree, so
    # a player who changes direction during the wind-up still slips the shot.
    # Area attacks keep the spot their warning shows.
    var attack_type := String(command.get("type", ""))
    if target == null or not (attack_type in ["projectile", "fan", "blink", "dive", "vault"]):
        return
    var windup := float(command.get("windup", 0.4))
    var travel := float(command.get("active", 0.3)) * 0.5
    if attack_type in ["projectile", "fan"]:
        travel = actor.global_position.distance_to(target.global_position) / maxf(60.0, float(command.get("projectile_speed", 220.0)))
    actor.attack_target = actor._lead_target(target, windup + travel, 140.0)


static func update_active(actor: Node, delta: float) -> void:
    # A zero step evaluates contact in place; only invalid or negative steps stop.
    if not is_finite(delta) or delta < 0.0: return
    delta = minf(delta, maxf(0.0, actor.state_timer))
    var previous_position = actor.global_position
    var attack_type := String(actor.active_attack.get("type", "melee"))
    actor.attack_elapsed+=delta
    var progress := clampf(actor.attack_elapsed/maxf(.01,float(actor.active_attack.get("active",.24))),0,1)
    var contact_live:=true
    var land_on_ceiling: bool = attack_type == "vault" and not actor.is_boss and actor.locomotion == "ground" and actor.active_attack.get("land_on_rise_block", true) == true
    if attack_type=="combo" and actor.active_attack.has("combo_beats"):contact_live=update_authored_combo(actor, progress)
    if actor.active_attack.has("contact_window"):
        var window: Array=actor.active_attack.contact_window
        contact_live=contact_live and progress>=float(window[0]) and progress<=float(window[1])
    if attack_type == "dive":
        actor.global_position=actor.attack_start_position.lerp(actor.attack_target,progress)
    elif attack_type == "vault":
        var height := float(actor.active_attack.get("jump_height",130))
        if String(actor.active_attack.get("boss_pattern",""))=="scissor_reversal":
            var distance:=float(actor.active_attack.get("lunge_speed",340))*float(actor.active_attack.get("active",.8))
            var x:=lerpf(0,-40,progress/.22) if progress<.22 else lerpf(-40,distance,(progress-.22)/.78)
            actor.global_position.x=actor.attack_start_position.x+actor.attack_direction*x
            actor.global_position.y=actor.attack_start_position.y-sin(progress*PI)*height
        elif land_on_ceiling and actor.vault_rise_blocked:
            if not actor.vault_rise_landed:
                actor.position.x+=actor.attack_direction*float(actor.active_attack.get("lunge_speed",240))*0.25*delta
                var fall_speed := 2.0*height/maxf(.01,float(actor.active_attack.get("active",.24)))
                actor.global_position.y=move_toward(previous_position.y,actor.attack_start_position.y,fall_speed*delta)
        else:
            actor.position.x+=actor.attack_direction*float(actor.active_attack.get("lunge_speed",240))*delta
            actor.global_position.y=actor.attack_start_position.y-sin(progress*PI)*height
    elif attack_type == "combo":
        if not actor.is_boss and actor.active_attack.has("combo_beats"):
            actor.position.x+=actor.combo_origin_direction*float(actor.active_attack.get("lunge_speed",125))*delta*(1.4 if contact_live else .25)
        elif contact_live:actor.position.x+=actor.attack_direction*float(actor.active_attack.get("lunge_speed",125))*delta
        if not actor.active_attack.has("combo_beats") and int(actor.attack_elapsed/.20)!=int((actor.attack_elapsed-delta)/.20):
            actor.attack_has_hit=false
            actor._play_combat_material(COMBAT_AUDIO.release_family(actor.kind,actor.locomotion,actor.active_attack),-12.0 if actor.is_boss else -15.0)
    elif attack_type == "lunge":
        actor.position.x += actor.attack_direction * float(actor.active_attack.get("lunge_speed", 220.0)) * delta
    elif attack_type == "retreat":
        actor.position.x -= actor.attack_direction * float(actor.active_attack.get("retreat_speed", 150.0)) * delta
    elif attack_type == "feint":
        var sway = sin(actor.state_timer * TAU * 8.0) * float(actor.active_attack.get("feint_sway", 78.0)) * delta
        actor.position.x += actor.attack_direction * sway
    var requested: Vector2 = actor.global_position - previous_position
    actor._clamp_movement_bounds()
    var requested_position: Vector2 = actor.global_position
    var allow_shallow_exit: bool = attack_type == "dive" and actor.locomotion == "flight" \
        and bool(actor.active_attack.get("shallow_underside_release", false))
    # Vault arcs and flight dives cross the player as an attack target rather
    # than terrain, while ground lunges/combos keep body stop without triggering
    # wall-block cancellation on player contact.
    var ignore_player_body: bool = attack_type in ["vault", "dive"]
    var use_vault_landing_box: bool = attack_type == "vault" and actor.ground_body != null and requested_position.y > previous_position.y + .05
    if use_vault_landing_box:
        actor.global_position = SWEEP.constrain_box(actor, previous_position, requested_position, _vault_landing_box(actor), allow_shallow_exit, ignore_player_body)
    else:
        actor.global_position = SWEEP.constrain(actor, previous_position, requested_position, allow_shallow_exit, ignore_player_body)
    if land_on_ceiling and (progress >= .5 or actor.vault_rise_blocked) and requested_position.y > previous_position.y + .05 \
            and absf(requested_position.x - actor.global_position.x) > .05 and actor.global_position.y < requested_position.y - .05:
        # A rock side can clip the diagonal without supporting this pounce.
        # Sweep only the remaining downward motion and cap it at the authored
        # arc speed so a missed step can never turn into a recovery-frame snap.
        var height := float(actor.active_attack.get("jump_height", 130))
        var max_descent := PI * height * delta / maxf(.01, float(actor.active_attack.get("active", .24)))
        var vertical_target := minf(requested_position.y, previous_position.y + max_descent)
        if vertical_target > actor.global_position.y:
            actor.global_position = SWEEP.constrain_box(
                actor, actor.global_position, Vector2(actor.global_position.x, vertical_target), _vault_landing_box(actor), false, ignore_player_body)
    if land_on_ceiling and not actor.vault_rise_blocked and progress < .5 and requested_position.y < previous_position.y - .05 and actor.global_position.y > requested_position.y + .05:
        # A diagonal sweep may be stopped by a side wall or an overhanging eave
        # corner ahead of previous_position.x. Confirm whether the upward
        # component is blocked at either the launch X or the reachable forward X.
        var vertical_end := Vector2(previous_position.x, requested_position.y)
        if absf(requested_position.x - previous_position.x) > .05:
            vertical_end = SWEEP.constrain(actor, previous_position, vertical_end, false, ignore_player_body)
            if vertical_end.y <= requested_position.y + .05:
                var horizontal_end: Vector2 = SWEEP.constrain(actor, previous_position, Vector2(requested_position.x, previous_position.y), false, ignore_player_body)
                var probe_x: float = move_toward(horizontal_end.x, previous_position.x, 0.5) if absf(horizontal_end.x - requested_position.x) > .05 else horizontal_end.x
                var envelope_vertical: Vector2 = SWEEP.constrain(actor, Vector2(probe_x, previous_position.y), Vector2(probe_x, requested_position.y), false, ignore_player_body)
                vertical_end.y = maxf(vertical_end.y, envelope_vertical.y)
        else:
            vertical_end.y = actor.global_position.y
        actor.vault_rise_blocked = vertical_end.y > requested_position.y + .05
    if land_on_ceiling and actor.vault_rise_blocked and not actor.vault_rise_landed:
        var reached_launch_floor: bool = actor.global_position.y >= actor.attack_start_position.y - .5
        var stopped_on_floor: bool = requested_position.y > previous_position.y + .05 and actor.global_position.y <= previous_position.y + .05
        if reached_launch_floor or stopped_on_floor:
            actor.vault_rise_landed = true

    if land_on_ceiling and actor.ground_body != null:
        # Retain the real airborne contact point if the terrain rejected
        # the rest of the authored arc. A subsequent hit may clear the
        # attack dictionary, but must not force a floor-height teleport.
        actor.vault_needs_ground_landing = actor.global_position.y < actor.attack_start_position.y - .5
    var travelled: Vector2 = actor.global_position - previous_position
    var blocked_travel := _is_blocked_attack_travel(actor, attack_type, contact_live, requested, travelled, delta)
    if blocked_travel and not ignore_player_body:
        var bounded_request: Vector2 = requested_position - previous_position
        var request_sq := requested.length_squared()
        if bounded_request.dot(requested) > request_sq * 0.0001:
            var terrain_position: Vector2 = SWEEP.constrain(actor, previous_position, requested_position, allow_shallow_exit, true)
            if (terrain_position - previous_position).dot(requested) > request_sq * 0.0001:
                blocked_travel = false

    # A blocked attack still gets its authored damage query at the real
    # position, including on the first active tick. The normal line-of-sight
    # and single-hit checks still reject damage through terrain.
    if contact_live and (attack_type in ["melee","aoe","lunge","retreat","feint","combo","guard","dive"] or (attack_type=="vault" and progress>.6)):
        actor._try_damage_player(actor.active_attack, previous_position)
    if actor.dying or actor.is_queued_for_deletion():
        return
    # Terrain-stopped travel can still hit from its real pose, but leaves no new trail.
    if not blocked_travel and bool(actor.active_attack.get("trail",false)):
        actor.trail_clock+=delta
        if actor.trail_clock>.16:
            actor.trail_clock=0
            actor._effect("pool",actor.global_position+Vector2(0,25),Vector2.ZERO,actor.active_attack,.35,1.1)

    actor.state_timer -= delta
    actor._advance_pose_loop()
    if blocked_travel or actor.state_timer <= 0.0:
        actor.state = "recover"
        actor.attack_recovery=true
        actor.recovery_velocity_x=0.0
        if not blocked_travel and delta>0.0 and attack_type in ["lunge","dive","vault","retreat","combo"]:
            actor.recovery_velocity_x=clampf((actor.global_position.x-previous_position.x)/delta,-110.0 if actor.is_boss else -80.0,110.0 if actor.is_boss else 80.0)
        actor.state_timer = float(actor.active_attack.get("recover", 0.42))
        actor._pose_sprite("recover", actor.active_attack)
        actor._clear_telegraph()
        if attack_type=="vault" and not actor.vault_needs_ground_landing:
            actor.global_position = SWEEP.constrain_box(actor, actor.global_position, Vector2(actor.global_position.x, actor.attack_start_position.y), _vault_landing_box(actor), false, true)
            if actor.kind=="sunken_hammer_smith":actor._play_sfx("ch02_beat_water_hammer",-10.0)


static func _vault_landing_box(actor: Node) -> Rect2:
    var box: Rect2 = actor.get_motion_rect() if actor.has_method("get_motion_rect") else actor.get_hurtbox_rect()
    if actor.ground_body == null:
        return box
    var feet_y: float = actor.global_position.y + actor.ground_body.feet_offset.y
    if feet_y > box.end.y:
        box.size.y += feet_y - box.end.y
    return box


static func _is_blocked_attack_travel(actor: Node, attack_type: String, contact_live: bool,
        requested: Vector2, travelled: Vector2, delta: float) -> bool:
    var policy: Variant = actor.active_attack.get("recover_on_travel_block", false)
    if delta <= 0.0 or actor.is_boss or not (policy is bool) or not policy:
        return false
    if attack_type != "lunge" and (attack_type != "combo" or not contact_live \
            or bool(actor.active_attack.get("combo_alternate_sides", false))):
        return false
    # The sweep does not resolve sub-millipixel requests. For real positive
    # movement, compare forward progress (ratio), not an absolute per-tick
    # displacement threshold that changes behavior at a short final tick.
    var request_sq := requested.length_squared()
    return request_sq >= 0.000001 and travelled.dot(requested) <= request_sq * 0.0001


static func update_authored_combo(actor: Node, progress: float) -> bool:
    var beat = BOSS_STYLE.combo_stage(actor.active_attack,progress)
    if String(beat.key)!=actor.combo_visual_stage:
        actor.combo_visual_stage=String(beat.key)
        BOSS_SKILL_ART.clear(actor)
        MINOR_SKILL_ART.clear(actor)
        if String(beat.phase)!="recover":
            var clip = actor.active_attack.duplicate(true)
            clip[String(beat.phase)]=maxf(.04,(float(beat.end)-float(beat.start))*float(actor.active_attack.active))
            var alternate:=bool(actor.active_attack.get("combo_alternate_sides",actor.is_boss))
            actor.attack_direction=actor.combo_origin_direction*(-1 if alternate and int(beat.index)%2==1 else 1)
            actor.direction=actor.attack_direction
            actor._set_sprite_flip(actor.direction<0)
            if bool(beat.contact):
                actor.attack_has_hit=false
                actor._play_attack_sfx("active")
                actor._spawn_attack_burst_vfx(actor.active_attack)
            elif actor.is_boss and int(beat.index) > 0 and String(beat.phase) == "windup":
                if not BOSS_SKILL_ART.spawn(actor, actor.active_attack, "warning"):
                    actor._spawn_windup_vfx(clip)
                actor._play_attack_sfx("combo_windup")
            actor._pose_sprite(String(beat.phase),clip)
    return bool(beat.contact)


static func update_recover(actor: Node, delta: float) -> void:
    if actor.attack_recovery and not actor.active_attack.is_empty():
        prepare_recovery_action(actor, delta)
        face_during_settle(actor)
        face_during_flight_settle(actor)
        if actor.trip_timer<=0.0 and absf(actor.recovery_velocity_x)>.1:
            var previous = actor.global_position
            actor.global_position=SWEEP.constrain(actor,previous,previous+Vector2(actor.recovery_velocity_x*minf(delta,maxf(0.0,actor.state_timer)),0),false,true)
            actor._clamp_movement_bounds()
            actor.recovery_velocity_x*=exp(-delta/.07)
    actor.state_timer -= delta
    actor._advance_pose_loop()
    if actor.state_timer > 0.0 and actor.attack_recovery and actor.trip_timer <= 0.0 \
            and actor.boss_brain != null and actor._boss_behavior_enabled() \
            and actor.boss_brain.has_method("can_chain_cancel_recover") \
            and actor.boss_brain.can_chain_cancel_recover():
        var chain_target: CharacterBody2D = actor._target_player()
        if chain_target != null and not actor.vault_needs_ground_landing and actor._has_line_of_sight(chain_target):
            actor.boss_brain.step(0.0, chain_target)
            if actor.state != "recover":
                return
    if actor.state_timer <= 0.0:
        var finished_attack = actor.attack_recovery
        actor.attack_recovery=false
        actor.recovery_velocity_x=0.0
        actor.active_attack = {}
        actor.pose_loop_role = ""
        actor.windup_elapsed = INF
        actor.state = "patrol"
        if finished_attack:
            actor.completed_attack_count+=1
            actor.attack_completed_serial=actor.attack_execution_serial
        if actor._boss_tactical_enabled() and not actor._boss_behavior_enabled():
            var take_step = actor.locomotion!="stationary" and actor.completed_attack_count>0 and actor.completed_attack_count%3==0
            actor.boss_tactic = "reposition" if take_step or actor.boss_press_timer >= float(actor.ai_profile.get("max_press_time", 1.25)) * 0.72 else "guard"
            actor.boss_tactic_timer = actor._boss_tactic_duration(actor.boss_tactic, 0.38 if take_step else 0.34)
            var target: CharacterBody2D = actor._target_player()
            if actor.boss_tactic == "reposition" and target != null:
                actor.boss_reposition_target_x = actor._boss_reposition_x(target)
        actor._pose_sprite("idle")
        # Decide the next stance in the same physics step, with no mandatory
        # rendered idle frame between a completed recovery and a walk/attack.
        var next_target: CharacterBody2D = actor._target_player()
        if next_target != null and not actor.vault_needs_ground_landing:
            actor._update_patrol_or_aggro(0.0,next_target)


static func face_during_settle(actor: Node) -> void:
    # Reface only an authored settle phase; committed attacks and their emitted effects are immutable.
    var command: Dictionary=actor.active_attack
    var plant_seconds:=float(command.get("face_after_plant",command.get("face_after_landing",-1.0)))
    var attack_type:=String(command.get("type",""))
    var allowed_settle:bool=command.has("face_after_plant") or attack_type=="vault" or (actor.is_boss and command.has("face_after_landing"))
    if not is_finite(plant_seconds) or plant_seconds<0.0 or not allowed_settle or actor.pose_loop_role=="recovery_reface":
        return
    if float(command.get("recover",0.0))-actor.state_timer<plant_seconds or actor.state_timer<.16:
        return
    var target: CharacterBody2D=actor._target_player()
    if target==null:
        return
    var dx: float=target.global_position.x-actor.global_position.x
    var behind: bool=absf(dx)>=float(command.get("face_after_landing_min_dx",52.0)) and signi(dx)!=actor.attack_direction
    if not behind or not actor._target_inside_leash(target) or not actor._has_line_of_sight(target):
        return
    actor._face_target(target)
    actor.pose_loop_role="recovery_reface"
    if actor._has_enemy_animation("ready_settle"):
        actor.pose_loop_animation=""
        actor.pose_loop_fit=0.0
        actor._set_enemy_animation("ready_settle",true)
        actor._fit_animation_duration(actor.state_timer)


static func face_during_flight_settle(actor: Node) -> void:
    # A released fan or finished dive may visually settle toward a clearly
    # crossed player. Emitted shots, committed aim and dive motion stay locked.
    var command: Dictionary = actor.active_attack
    var attack_type := String(command.get("type", ""))
    if actor.locomotion != "flight" or not attack_type in ["fan", "dive"] or actor.pose_loop_role == "recovery_reface":
        return
    var face_moves: Dictionary = actor.ai_profile.get("recovery_face_moves", {})
    var settle := float(face_moves.get(String(command.get("id", "")), -1.0))
    if settle < 0.0 or float(command.get("recover", 0.0)) - actor.state_timer < settle or actor.state_timer < .16:
        return
    if attack_type == "dive" and absf(actor.recovery_velocity_x) > 22.0:
        return
    var target: CharacterBody2D = actor._target_player()
    if target == null:
        return
    var dx: float = target.global_position.x - actor.global_position.x
    if absf(dx) < float(actor.ai_profile.get("recovery_face_min_dx", 52.0)) or signi(dx) == actor.attack_direction or not actor._target_inside_leash(target) or not actor._has_line_of_sight(target):
        return
    actor._face_target(target)
    actor.pose_loop_role = "recovery_reface"


static func prepare_recovery_action(actor: Node, delta: float) -> void:
    var duration:=maxf(.01,float(actor.active_attack.get("recover",.42)))
    if actor.state_timer>duration*.5:return
    var target: CharacterBody2D = actor._target_player()
    if target==null or not actor._target_inside_leash(target) or not actor._has_line_of_sight(target):return
    if not actor._target_in_engage_window(target,float(actor.ai_profile.get("aggro_range",220.0 if not actor.is_boss else 460.0))):return
    # Plan during the last half, but never start the next attack before the
    # authored recovery/cooldown. A small remaining desire margin keeps a tell.
    var cap = actor._attack_desire_threshold()*.8
    if actor.attack_desire<cap:
        actor._update_attack_desire(delta,target,true)
        actor.attack_desire=minf(actor.attack_desire,cap)


static func sync_walk_cadence(actor: Node, delta: float, previous: Vector2) -> void:
    if delta<=0.0 or actor.locomotion!="ground" or actor.animated_sprite==null or not String(actor.animated_sprite.animation).begins_with("walk"):return
    var actual_speed:=absf(actor.global_position.x-previous.x)/delta
    if actual_speed<.1:
        actor._set_enemy_animation("idle")
    else:
        actor.animated_sprite.speed_scale=clampf(actual_speed/maxf(1.0,actor.speed),.28,1.5)


static func contact_attack_rect(actor: Node, command: Dictionary) -> Rect2:
    # Shared by the contact strike and its attached material. Artwork never
    # changes reach or creates a separate travelling damage object.
    var attack_type := String(command.get("type", "melee"))
    var dir = actor.attack_direction if actor._is_attack_state() else actor.direction
    var center = actor.global_position + Vector2(dir * float(command.get("offset", 44.0)), float(command.get("offset_y",-26.0)))
    var size := Vector2(float(command.get("hit_width", 76.0)), float(command.get("hit_height", 58.0)))
    if attack_type == "aoe":
        center = actor.global_position + Vector2(0.0, -24.0)
        size = Vector2(float(command.get("hit_width", 150.0)), float(command.get("hit_height", 88.0)))
    elif attack_type == "shockwave":
        center = actor.global_position + Vector2(dir * float(command.get("offset", 102.0)), -14.0)
        size = Vector2(float(command.get("hit_width", 220.0)), float(command.get("hit_height", 42.0)))
    elif attack_type == "retreat":
        center = actor.global_position + Vector2(dir * float(command.get("offset", 64.0)), -30.0)
        size = Vector2(float(command.get("hit_width", 118.0)), float(command.get("hit_height", 64.0)))
    elif attack_type == "feint":
        center = actor.global_position + Vector2(dir * float(command.get("offset", 54.0)), -34.0)
        size = Vector2(float(command.get("hit_width", 104.0)), float(command.get("hit_height", 72.0)))
    return Rect2(center - size * 0.5, size)


static func strike_travel_direction(actor: Node, command: Dictionary, previous_position: Vector2 = Vector2.INF) -> int:
    if String(command.get("type", "melee")) == "aoe":
        return 0
    if previous_position.is_finite():
        var step_dx: float = actor.global_position.x - previous_position.x
        if absf(step_dx) > 0.01:
            return -1 if step_dx < 0.0 else 1
    var dir: int = int(actor.attack_direction) if actor._is_attack_state() else int(actor.direction)
    return -1 if dir < 0 else (1 if dir > 0 else 0)


static func strike_source_position(actor: Node, target: Node2D, command: Dictionary, previous_position: Vector2 = Vector2.INF) -> Vector2:
    var base: Vector2 = previous_position if previous_position.is_finite() else actor.global_position
    if target == null or String(command.get("type", "melee")) == "aoe":
        return base
    var travel_dir := strike_travel_direction(actor, command, previous_position)
    if travel_dir == 0:
        return base
    var incoming_side := float(-travel_dir)
    if previous_position.is_finite() and absf(actor.global_position.x - previous_position.x) > 0.01:
        if (previous_position.x - target.global_position.x) * incoming_side > 0.0:
            return previous_position
        if actor.attack_execution_serial > 0 and (actor.attack_start_position.x - target.global_position.x) * incoming_side > 0.0:
            return actor.attack_start_position
        return previous_position
    if actor.attack_execution_serial > 0 and absf(base.x - target.global_position.x) <= 28.0:
        if (actor.attack_start_position.x - target.global_position.x) * incoming_side > 0.0:
            return actor.attack_start_position
    return base


static func try_damage_player(actor: Node, command: Dictionary, previous_position: Vector2 = Vector2.INF) -> void:
    if actor.attack_has_hit or actor.dying or actor.is_queued_for_deletion() or not actor.world_residency_active():
        return
    if actor.is_boss and float(actor.trip_timer) > 0.0:
        return
    var shares_contact: bool = actor.shares_body_and_strike_contact()
    if shares_contact and actor.paid_body_or_strike_serial == actor.attack_execution_serial:
        return
    var target: CharacterBody2D = actor._target_player()
    if target == null or target.is_queued_for_deletion() or (target.get("ui_input_locked") == true) or not actor._has_line_of_sight(target):
        return
    var attack_rect: Rect2 = actor.contact_attack_rect(command)
    if BLADE_CLASH.try_clash_from_enemy(actor, target, command, attack_rect, previous_position):
        return
    var player_rect := Rect2(target.global_position - Vector2(24.0, 84.0), Vector2(48.0, 88.0))
    var crossed = previous_position.is_finite() and SWEEP.contact(previous_position, actor.global_position, attack_rect, player_rect)
    if crossed or attack_rect.intersects(player_rect):
        actor.attack_has_hit = true
        var guard_before := float(target.get("guard_timer")) if target.get("guard_timer") != null else 0.0
        var guard_source_pos := strike_source_position(actor, target, command, previous_position)
        var travel_dir := strike_travel_direction(actor, command, previous_position)
        if guard_source_pos.is_finite():
            target.set_meta(PLAYER_DAMAGE.GUARD_SOURCE_META, guard_source_pos)
        if travel_dir != 0:
            target.set_meta(PLAYER_DAMAGE.INCOMING_DIRECTION_META, travel_dir)
        target.set_meta(PLAYER_DAMAGE.INCOMING_ATTACKER_META, actor)
        var accepted = preload("res://scripts/damage_contact.gd").apply(target, int(command.get("damage", actor.damage)), actor.global_position, bool(command.get("blockable", true)))
        if is_instance_valid(target) and not target.is_queued_for_deletion():
            if target.has_meta(PLAYER_DAMAGE.GUARD_SOURCE_META):
                target.remove_meta(PLAYER_DAMAGE.GUARD_SOURCE_META)
            if target.has_meta(PLAYER_DAMAGE.INCOMING_DIRECTION_META):
                target.remove_meta(PLAYER_DAMAGE.INCOMING_DIRECTION_META)
            if target.has_meta(PLAYER_DAMAGE.INCOMING_ATTACKER_META):
                target.remove_meta(PLAYER_DAMAGE.INCOMING_ATTACKER_META)
        var guard_after := float(target.get("guard_timer")) if is_instance_valid(target) and not target.is_queued_for_deletion() and target.get("guard_timer") != null else 0.0
        var blocked := guard_before > 0.0 and guard_after <= 0.0
        # A full-cycle melee strike can be guarded, but its later body contact
        # remains unguardable. Only a wound spends that shared opportunity.
        var guard_spends_contact := blocked and not bool(command.get("share_body_and_strike_full_cycle", false))
        if shares_contact and (accepted or guard_spends_contact):
            actor.paid_body_or_strike_serial = actor.attack_execution_serial
        if accepted and not actor.dying and not actor.is_queued_for_deletion():actor._play_combat_material("impact",-12.0)
        if accepted and not actor.dying and not actor.is_queued_for_deletion() and bool(command.get("leech",false)):
            actor.hp=mini(actor.max_hp,actor.hp+1)
