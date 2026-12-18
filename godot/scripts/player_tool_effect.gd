extends Node2D
## Finite swept effects; tools never generate attack energy.
const SKILL_ART := preload("res://scripts/player_skill_art.gd")
const TOOL_ART := preload("res://scripts/player_tool_art.gd")
const LIFECYCLE := preload("res://scripts/player_effect_lifecycle.gd")
const BLADE_CLASH := preload("res://scripts/combat_blade_clash.gd")
const BOSS_KILL_FLASH_COLOR := Color(1.0, 0.94, 0.76, 1.0)
const ELITE_KILL_FLASH_COLOR := Color(1.0, 0.96, 0.86, 1.0)
var owner_generation := 0
var cancelled := false
var art_family := ""
var tool_art_family := ""
var payload: Dictionary = {}
var direction := 1
var owner_player: Node2D = null
var elapsed := 0.0
var travelled := 0.0
var targets: Dictionary = {}
var fog_hit_targets: Dictionary = {}
var _feedback_paid_this_tick := false
var _kill_feedback_paid_this_tick := false
var _boss_kill_feedback_paid_this_tick := false
var _elite_kill_feedback_paid_this_tick := false
var trap := false
var ballistic_velocity := Vector2.ZERO
var landed := false
var warning_timer := -1.0
var landing_ray_origin := Vector2.INF
var _custom_tool_art := ""
var _fan_spawned := false
var _pierce_hits := 0
var _deploy_settled := false
var _hover_elapsed := 0.0
var _detonating := false
var _detonate_elapsed := 0.0
var _burst_index := 0
var _boss_stagger_receipt: Array = []
var _tri_pin_secret_walls: Dictionary = {}

func _ready() -> void:
    add_to_group("player_combat_effect")
    if is_instance_valid(owner_player): owner_generation = LIFECYCLE.generation(owner_player)
    var id := String(payload.get("id", ""))
    trap = String(payload.get("kind", "")) == "trap" or id == "mine"
    if String(payload.get("kind", "")) == "snare_field":
        trap = true
    if trap:
        add_to_group("player_snare_field" if String(payload.get("kind", "")) == "snare_field" else "player_trap")
    if id == "spike_sphere":
        add_to_group("player_spike_sphere")
        _prune_excess_spike_spheres()
        _custom_tool_art = "spike_sphere"
    elif id == "tri_pin":
        _custom_tool_art = "tri_pin"
        if payload.get("_boss_stagger_receipt") is Array:
            _boss_stagger_receipt = payload["_boss_stagger_receipt"]
        else:
            _boss_stagger_receipt = [false]
            payload["_boss_stagger_receipt"] = _boss_stagger_receipt
        if not bool(payload.get("fan_subprojectile", false)):
            call_deferred("_spawn_tri_pin_fan")
    if id == "shard":
        ballistic_velocity = Vector2(direction * 290.0, -270.0)
    art_family = SKILL_ART.family_for(payload)
    tool_art_family = TOOL_ART.family_for(payload)
    if not art_family.is_empty() or not tool_art_family.is_empty() or not _custom_tool_art.is_empty():
        z_as_relative = false
        z_index = SKILL_ART.POLICY.BLADE_Z
        queue_redraw()
        return
    var visual := Polygon2D.new()
    visual.polygon = PackedVector2Array([Vector2(-8, -5), Vector2(8, -5), Vector2(8, 5), Vector2(-8, 5)])
    visual.color = Color(0.86, 0.65, 0.28) if id in ["shard", "lure"] else Color(0.88, 0.86, 0.72)
    add_child(visual)

func _physics_process(delta: float) -> void:
    if cancelled or is_queued_for_deletion(): return
    var state := LIFECYCLE.state(owner_player, get_parent(), owner_generation)
    if state == LIFECYCLE.RETIRED:
        cancel()
        return
    if state == LIFECYCLE.PAUSED: return
    if not is_finite(delta) or delta <= 0.0: return
    _feedback_paid_this_tick = false
    _kill_feedback_paid_this_tick = false
    _boss_kill_feedback_paid_this_tick = false
    _elite_kill_feedback_paid_this_tick = false
    var id := String(payload.get("id", ""))
    if id == "tri_pin":
        if not bool(payload.get("fan_subprojectile", false)) and not _fan_spawned:
            _spawn_tri_pin_fan()
        _advance_tri_pin(delta)
        return
    if id == "spike_sphere":
        _advance_spike_sphere(delta)
        return
    if not trap and id not in ["shard", "fog", "lure"]:
        _advance_projectile(delta)
        return
    elapsed += delta
    if not art_family.is_empty() or not tool_art_family.is_empty():
        queue_redraw()
    if not is_instance_valid(owner_player):
        queue_free()
        return
    # Flight limits still retire missed throws. Once a pot lands, its bounded
    # warning must finish even when the flight used almost all of its lifetime.
    var waiting_for_fuse := id == "shard" and landed
    if not waiting_for_fuse and (elapsed >= float(payload.get("duration", 5.0)) or travelled >= float(payload.get("range", 420.0))):
        _finish_skill("expiry", global_position)
        return
    var previous := global_position
    var next := previous
    if id == "shard" and not landed:
        ballistic_velocity.y += 700.0 * delta
        next += ballistic_velocity * delta
    elif not trap and id not in ["fog", "lure"] and not landed:
        next += Vector2(direction * 620.0 * delta, 0)
    if next != previous:
        if get_parent().has_method("_ensure_collision_segment"):
            get_parent()._ensure_collision_segment(previous, next)
        var ray := PhysicsRayQueryParameters2D.create(previous, next, 1, [owner_player.get_rid()])
        var hit := get_world_2d().direct_space_state.intersect_ray(ray)
        if get_parent().has_method("_rock_ray_hit"):
            var rock: Dictionary = get_parent()._rock_ray_hit(previous, next)
            if not rock.is_empty() and (hit.is_empty() or previous.distance_squared_to(rock.position) < previous.distance_squared_to(hit.position)):
                hit = rock
        if not hit.is_empty():
            global_position = hit.position
            if id == "shard":
                landed = true
                # Retain a known free point outside the contacted surface.
                # Rays starting exactly on that surface can miss a wall or
                # intersect the floor at distance zero in authored geometry.
                landing_ray_origin = previous
                warning_timer = 0.35
                modulate = Color(1.0, 0.45, 0.15)
                if is_instance_valid(owner_player) and owner_player.has_method("_play_sfx"):
                    owner_player._play_sfx("pogo", -10.0, 1.28, "tool_shard_land", 2)
            else:
                _finish_skill("wall", hit.position)
                return
        else:
            global_position = next
    travelled += previous.distance_to(global_position)
    if id == "shard":
        if not landed:
            return
        warning_timer -= delta
        if warning_timer > 0.0:
            return
    if id == "lure":
        var lured_any := false
        for enemy in get_tree().get_nodes_in_group("enemy"):
            if not is_instance_valid(enemy) or not enemy is Node2D or not enemy.is_visible_in_tree(): continue
            if enemy.has_method("world_residency_active") and not enemy.world_residency_active(): continue
            if enemy.global_position.distance_to(global_position) <= float(payload.get("range", 320.0)) and enemy.has_method("investigate_lure"):
                enemy.investigate_lure(global_position, 1.5)
                lured_any = true
        if lured_any and is_instance_valid(owner_player) and owner_player.has_method("_seal_hit"):
            owner_player._seal_hit("lure", global_position)
        _finish_skill("ring", global_position)
        return
    for enemy in get_tree().get_nodes_in_group("enemy"):
        if not is_instance_valid(enemy) or not enemy is Node2D or not enemy.is_visible_in_tree():
            continue
        if enemy.has_method("world_residency_active") and not enemy.world_residency_active():
            continue
        if not enemy.has_method("take_hit") or targets.has(enemy.get_instance_id()):
            continue
        var hurtbox: Rect2 = enemy.get_hurtbox_rect() if enemy.has_method("get_hurtbox_rect") else Rect2(enemy.global_position - Vector2(34,38), Vector2(68,76))
        var radius := 130.0 if id == "fog" else (75.0 if id == "shard" else (36.0 if trap else 8.0))
        var point := Geometry2D.get_closest_point_to_segment(hurtbox.get_center(), previous, global_position)
        if not hurtbox.grow(radius).has_point(point):
            continue
        var ray_origin := landing_ray_origin if id == "shard" and landing_ray_origin.is_finite() else global_position
        if get_parent().has_method("_ensure_collision_segment"):
            get_parent()._ensure_collision_segment(ray_origin, hurtbox.get_center())
        var ray := PhysicsRayQueryParameters2D.create(ray_origin, hurtbox.get_center(), 1, [owner_player.get_rid()])
        if get_parent().has_method("_rock_ray_hit") and not get_parent()._rock_ray_hit(ray_origin, hurtbox.get_center()).is_empty():
            continue
        if not get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
            continue
        if id == "fog":
            if enemy.has_method("apply_target_interference"):
                enemy.apply_target_interference(2.0)
                var eid := enemy.get_instance_id()
                if not fog_hit_targets.has(eid):
                    fog_hit_targets[eid] = true
                    if is_instance_valid(owner_player) and owner_player.has_method("_seal_hit"):
                        owner_player._seal_hit("fog", enemy.global_position)
            continue
        _apply_contact(enemy)
        if not trap and id != "shard" and String(payload.get("kind", "")) != "wave":
            _finish_skill("hit", point)
            return
    if id == "shard" and targets.is_empty() and is_instance_valid(owner_player):
        if owner_player.has_method("_seal_hit"):
            owner_player._seal_hit("shard", global_position)
        if owner_player.has_method("_add_trauma"):
            owner_player._add_trauma(0.10)
    if id == "shard" or id == "mine" and not targets.is_empty():
        _finish_skill("trigger", global_position)

func _draw() -> void:
    if _custom_tool_art == "tri_pin":
        _draw_tri_pin()
        if TOOL_ART.should_draw_craft_overlay(self):
            TOOL_ART.draw_craft_overlay(self, "tri_pin", direction)
        return
    if _custom_tool_art == "spike_sphere":
        _draw_spike_sphere()
        if TOOL_ART.should_draw_craft_overlay(self):
            TOOL_ART.draw_craft_overlay(self, "spike_sphere", direction)
        return
    if not tool_art_family.is_empty():
        TOOL_ART.draw_frame(self, tool_art_family, TOOL_ART.active_frame(tool_art_family, elapsed, landed, warning_timer), direction)
        return
    if art_family.is_empty():
        return
    SKILL_ART.draw_frame(self, art_family, SKILL_ART.active_frame(art_family, elapsed), direction)

func _finish_skill(reason: String, point: Vector2) -> void:
    if is_queued_for_deletion():
        return
    if not art_family.is_empty():
        SKILL_ART.spawn_terminal(get_parent(),point,art_family,direction,reason)
    if not tool_art_family.is_empty():
        TOOL_ART.spawn_terminal(get_parent(),point,tool_art_family,direction,reason)
    hide()
    set_physics_process(false)
    queue_free()


## Targets and terrain compete on one segment. Terrain wins exact ties.
func _advance_projectile(delta: float) -> void:
    if not is_instance_valid(owner_player) or not owner_player is CollisionObject2D:
        queue_free()
        return
    var lifetime := maxf(0.0, float(payload.get("duration", 5.0)))
    var reach := maxf(0.0, float(payload.get("range", 420.0)))
    if not is_finite(lifetime) or not is_finite(reach):
        queue_free()
        return
    var seconds := minf(delta, maxf(0.0, lifetime - elapsed))
    var distance := minf(620.0 * seconds, maxf(0.0, reach - travelled))
    if distance <= 0.0:
        _finish_skill("expiry", global_position)
        return
    var start := global_position
    var finish := start + Vector2(direction * distance, 0)
    var wall := _terrain_contact(start, finish)
    var wall_time := preload("res://scripts/attack_sweep.gd").fraction(start, finish, wall.position) if not wall.is_empty() else INF
    var contacts: Array[Dictionary] = []
    for enemy in get_tree().get_nodes_in_group("enemy"):
        if not _eligible_target(enemy): continue
        var box: Rect2 = enemy.get_hurtbox_rect() if enemy.has_method("get_hurtbox_rect") else Rect2(enemy.global_position - Vector2(34, 38), Vector2(68, 76))
        var time := preload("res://scripts/attack_sweep.gd").rect_time(start, finish, box.grow(8.0))
        if time >= wall_time or time > 1.0: continue
        contacts.append({"actor": enemy, "time": time, "path": String(enemy.get_path())})
    contacts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
        return a.time < b.time if not is_equal_approx(a.time, b.time) else a.path < b.path)
    for contact in contacts:
        var enemy: Node2D = contact.actor
        if not _eligible_target(enemy): continue
        global_position = start.lerp(finish, contact.time)
        _apply_contact(enemy)
        if is_queued_for_deletion(): return
        if String(payload.get("kind", "")) != "wave":
            travelled += start.distance_to(global_position)
            elapsed += seconds * contact.time
            _finish_skill("hit", global_position)
            return
    global_position = wall.position if not wall.is_empty() else finish
    travelled += start.distance_to(global_position)
    elapsed += seconds
    if not wall.is_empty():
        _finish_skill("wall", global_position)
    elif elapsed >= lifetime or travelled >= reach:
        _finish_skill("expiry", global_position)
    queue_redraw()

func _eligible_target(enemy: Node) -> bool:
    return is_instance_valid(enemy) and enemy is Node2D and enemy.is_visible_in_tree() and not enemy.is_queued_for_deletion() and enemy.get("dying") != true and enemy.has_method("take_hit") and not targets.has(enemy.get_instance_id()) and (not enemy.has_method("world_residency_active") or enemy.world_residency_active())

func _terrain_contact(start: Vector2, finish: Vector2) -> Dictionary:
    var level := get_parent()
    if level.has_method("_ensure_collision_segment"): level._ensure_collision_segment(start, finish)
    var query := PhysicsRayQueryParameters2D.create(start, finish, 1, [owner_player.get_rid()])
    query.collide_with_areas = false
    var hit := get_world_2d().direct_space_state.intersect_ray(query)
    if level.has_method("_rock_ray_hit"):
        var rock: Dictionary = level._rock_ray_hit(start, finish)
        if not rock.is_empty() and (hit.is_empty() or start.distance_squared_to(rock.position) < start.distance_squared_to(hit.position)): hit = rock
    return hit

func _contact_cue_id() -> String:
    if bool(payload.get("skill_effect", false)):
        var skill_id := String(payload.get("practice_skill_id", ""))
        if not skill_id.is_empty():
            return skill_id
        var kind := String(payload.get("kind", ""))
        if kind == "projectile": return "needle"
        if kind == "wave": return "shockwave"
        if kind == "snare_field": return "snare"
    return String(payload.get("id", ""))


func _apply_owner_kick(feel: Node, dir: Vector2, pixels: float, decay_s: float = 0.09) -> void:
    if feel == null or not feel.has_method("add_kick") or not is_instance_valid(owner_player):
        return
    var shake_scale := clampf(float(owner_player._accessibility().get("camera_shake", 1.0)), 0.0, 1.0) if owner_player.has_method("_accessibility") else 1.0
    if shake_scale <= 0.0:
        return
    var kick_dir := dir if not dir.is_zero_approx() else Vector2(float(direction), 0.0)
    feel.add_kick(kick_dir, pixels * shake_scale, decay_s)


func _emit_contact_feedback(enemy: Node2D, enemy_alive: bool, hit_pos: Vector2, hp_before: Variant, hp_after: Variant, had_hp: bool, killed: bool, contact_call: int, target_is_boss: bool = false, target_is_elite: bool = false, practice_hit: bool = false) -> void:
    if not is_instance_valid(owner_player):
        return
    var dealt := maxi(0, int(hp_before) - maxi(0, int(hp_after))) if had_hp and (hp_after is int or hp_after is float) else maxi(1, int(payload.get("damage", 1)))
    if owner_player.has_signal("combat_observed"):
        owner_player.combat_observed.emit({"kind": "strike", "damage": dealt, "killed": killed,
            "boss": target_is_boss, "practice": practice_hit})
    var cue_id := _contact_cue_id()
    if not cue_id.is_empty() and owner_player.has_method("_seal_hit"):
        owner_player._seal_hit(cue_id, hit_pos)
    if owner_player.has_method("_spawn_hit_confirm_vfx"):
        var anim := &"attack_2" if String(payload.get("kind", "")) == "wave" or String(payload.get("id", "")) in ["shard", "mine", "spike_sphere"] else &"attack_1"
        owner_player._spawn_hit_confirm_vfx(hit_pos, anim, enemy if enemy_alive else null, contact_call)
    var feel: Node = owner_player.get("feel") if owner_player.get("feel") is Node else null
    if feel == null:
        return
    var heavy := String(payload.get("kind", "")) == "wave" or String(payload.get("id", "")) in ["shard", "mine", "spike_sphere"]
    var base_stop := 35.0 if heavy else 25.0
    var kill_stop := 55.0 if heavy else 45.0
    var trauma := 0.14 if heavy else 0.10
    var boss_killed := killed and target_is_boss and not practice_hit
    var elite_killed := killed and target_is_elite and not target_is_boss and not practice_hit
    var is_empowered := bool(payload.get("empowered", false))
    var kick_dir := (hit_pos - global_position).normalized() if String(payload.get("id", "")) in ["shard", "mine"] and not (hit_pos - global_position).is_zero_approx() else Vector2(float(direction), 0.0)
    if not _feedback_paid_this_tick:
        _feedback_paid_this_tick = true
        _kill_feedback_paid_this_tick = killed
        if boss_killed:
            _boss_kill_feedback_paid_this_tick = true
            if feel.has_method("extend_hitstop"):
                feel.extend_hitstop(200.0, 0.06)
            elif feel.has_method("hitstop"):
                feel.hitstop(200.0, 0.06)
            if owner_player.has_method("_add_trauma"):
                owner_player._add_trauma(0.42)
            _apply_owner_kick(feel, kick_dir, 7.0, 0.26)
            if feel.has_method("melee_rumble"):
                feel.melee_rumble(&"boss_kill", true, kick_dir)
            if owner_player.has_method("_flash_screen"):
                owner_player._flash_screen(BOSS_KILL_FLASH_COLOR, 0.12, 2)
            return
        var stop_ms := kill_stop if killed else base_stop
        var trauma_amount := trauma
        if elite_killed:
            _elite_kill_feedback_paid_this_tick = true
            stop_ms += 35.0
            trauma_amount += 0.08
        if is_empowered:
            stop_ms += 15.0
            trauma_amount += 0.06
        if feel.has_method("hitstop"):
            feel.hitstop(stop_ms)
        if owner_player.has_method("_add_trauma"):
            owner_player._add_trauma(trauma_amount)
        if feel.has_method("melee_rumble"):
            feel.melee_rumble(&"attack_2" if heavy else &"attack_1", killed, Vector2(float(direction), 0.0))
        if elite_killed:
            _apply_owner_kick(feel, kick_dir, 5.5, 0.09)
        elif is_empowered:
            _apply_owner_kick(feel, kick_dir, 5.0, 0.09)
        if killed and owner_player.has_method("_flash_screen"):
            owner_player._flash_screen(ELITE_KILL_FLASH_COLOR if elite_killed else Color.WHITE, 0.10 if elite_killed else 0.08, 1)
    elif boss_killed and not _boss_kill_feedback_paid_this_tick:
        _boss_kill_feedback_paid_this_tick = true
        _kill_feedback_paid_this_tick = true
        if feel.has_method("extend_hitstop"):
            feel.extend_hitstop(200.0, 0.06)
        elif feel.has_method("hitstop"):
            feel.hitstop(200.0, 0.06)
        if owner_player.has_method("_add_trauma"):
            owner_player._add_trauma(0.42)
        _apply_owner_kick(feel, kick_dir, 7.0, 0.26)
        if feel.has_method("melee_rumble"):
            feel.melee_rumble(&"boss_kill", true, kick_dir)
        if owner_player.has_method("_flash_screen"):
            owner_player._flash_screen(BOSS_KILL_FLASH_COLOR, 0.12, 2)
    elif elite_killed and not _elite_kill_feedback_paid_this_tick:
        _elite_kill_feedback_paid_this_tick = true
        var already_kill := _kill_feedback_paid_this_tick
        _kill_feedback_paid_this_tick = true
        var elite_delta := (0.0 if already_kill else maxf(0.0, kill_stop - base_stop)) + 35.0
        if elite_delta > 0.0:
            if feel.has_method("extend_hitstop"):
                feel.extend_hitstop(elite_delta)
            elif feel.has_method("hitstop"):
                feel.hitstop(kill_stop + 35.0)
        if owner_player.has_method("_add_trauma"):
            owner_player._add_trauma(0.08)
        _apply_owner_kick(feel, kick_dir, 5.5, 0.09)
        if owner_player.has_method("_flash_screen"):
            owner_player._flash_screen(ELITE_KILL_FLASH_COLOR, 0.10, 1)
    elif killed and not _kill_feedback_paid_this_tick:
        _kill_feedback_paid_this_tick = true
        var stop_delta := maxf(0.0, kill_stop - base_stop)
        if stop_delta > 0.0:
            if feel.has_method("extend_hitstop"):
                feel.extend_hitstop(stop_delta)
            elif feel.has_method("hitstop"):
                feel.hitstop(kill_stop)
        if owner_player.has_method("_flash_screen"):
            owner_player._flash_screen(Color.WHITE, 0.08, 1)


func _apply_contact(enemy: Node2D) -> void:
    targets[enemy.get_instance_id()] = true
    var hit_pos := enemy.global_position
    var hp_before: Variant = enemy.get("hp")
    var had_hp := hp_before is int or hp_before is float
    var raw_boss: Variant = enemy.get("is_boss")
    var target_is_boss: bool = raw_boss is bool and raw_boss
    var raw_elite: Variant = enemy.get("is_elite")
    var target_is_elite: bool = raw_elite is bool and raw_elite
    var practice_hit: bool = enemy.has_meta("seal_training_target") or enemy.has_meta("tool_training_target")
    var contact_call: int = int(enemy.contact_visual_call_serial()) + 1 if enemy.has_method("contact_visual_call_serial") else -1
    if target_is_boss and not practice_hit:
        enemy.set_meta(BLADE_CLASH.CALLER_OWNS_BOSS_STAGGER_META, true)
    enemy.take_hit(maxi(1, int(payload.get("damage", 1))), direction)
    if is_instance_valid(enemy) and enemy.has_meta(BLADE_CLASH.CALLER_OWNS_BOSS_STAGGER_META):
        enemy.remove_meta(BLADE_CLASH.CALLER_OWNS_BOSS_STAGGER_META)
    if cancelled or is_queued_for_deletion():
        return
    var enemy_alive := is_instance_valid(enemy) and not enemy.is_queued_for_deletion()
    var hp_after: Variant = enemy.get("hp") if enemy_alive else 0
    if enemy_alive and had_hp and (hp_after is int or hp_after is float) and float(hp_after) >= float(hp_before):
        return
    var dying_or_dead: bool = not enemy_alive or enemy.get("dying") == true or (had_hp and (hp_after is int or hp_after is float) and float(hp_after) <= 0.0)
    if bool(payload.get("skill_effect", false)) and is_instance_valid(enemy) and enemy.has_method("report_skill_contact"):
        enemy.report_skill_contact(owner_player, String(payload.get("practice_skill_id", "")), int(payload.get("practice_cast_serial", 0)))
    _emit_contact_feedback(enemy, enemy_alive, hit_pos, hp_before, hp_after, had_hp, dying_or_dead, contact_call, target_is_boss, target_is_elite, practice_hit)
    if dying_or_dead:
        return
    if bool(payload.get("salt_mark", false)) and enemy.has_method("apply_salt_mark"):
        enemy.apply_salt_mark(5.0)
    if target_is_boss and not practice_hit:
        var allow_boss_stagger := true
        if String(payload.get("id", "")) == "spike_sphere" and _burst_index > 1:
            allow_boss_stagger = false
        elif not _boss_stagger_receipt.is_empty():
            if bool(_boss_stagger_receipt[0]):
                allow_boss_stagger = false
            else:
                _boss_stagger_receipt[0] = true
        if allow_boss_stagger and enemy.has_method("apply_stagger"):
            var boss_stagger_val := maxf(float(payload.get("stagger", 0.0)), float(payload.get("boss_stagger", BLADE_CLASH.BOSS_STAGGER_SKILL_OR_TOOL)))
            if boss_stagger_val > 0.0:
                enemy.apply_stagger(boss_stagger_val)
    elif float(payload.get("stagger", 0.0)) > 0.0 and enemy.has_method("apply_stagger"):
        enemy.apply_stagger(float(payload.stagger))
    if String(payload.get("kind", "")) == "snare_field" and enemy.has_method("apply_snare"):
        var control_duration := float(payload.get("duration", 1.5))
        if bool(payload.get("salt_consume", false)) and enemy.has_method("consume_salt_mark") and enemy.consume_salt_mark():
            control_duration += 1.5
        enemy.apply_snare(control_duration)
    elif trap and enemy.has_method("apply_trip"):
        enemy.apply_trip(0.7)
    elif trap and enemy.has_method("apply_snare"):
        enemy.apply_snare(1.5)


func cancel() -> void:
    if cancelled: return
    cancelled = true
    hide()
    set_physics_process(false)
    queue_free()


func _tri_pin_flight_dir() -> Vector2:
    var angle_deg := float(payload.get("fan_angle_deg", 0.0))
    return Vector2(float(direction), 0.0).rotated(deg_to_rad(angle_deg * float(direction))).normalized()


func _spawn_tri_pin_fan() -> void:
    if _fan_spawned or cancelled or is_queued_for_deletion():
        return
    _fan_spawned = true
    var host := get_parent()
    if not is_instance_valid(host) or not is_instance_valid(owner_player):
        return
    if owner_player.has_method("_play_sfx"):
        owner_player._play_sfx("attack_swing", -7.0, 1.42, "tool_tri_pin", 2)
    for angle_deg in [-14.0, 14.0]:
        var sub := Node2D.new()
        sub.set_script(get_script())
        var sub_payload := payload.duplicate(true)
        sub_payload["fan_subprojectile"] = true
        sub_payload["fan_angle_deg"] = angle_deg
        sub_payload["_boss_stagger_receipt"] = _boss_stagger_receipt
        sub.set("payload", sub_payload)
        sub.set("direction", direction)
        sub.set("owner_player", owner_player)
        host.add_child(sub)
        sub.global_position = global_position


func _advance_tri_pin(delta: float) -> void:
    if not is_instance_valid(owner_player) or not owner_player is CollisionObject2D:
        queue_free()
        return
    var lifetime := maxf(0.0, float(payload.get("duration", 0.9)))
    var reach := maxf(0.0, float(payload.get("range", 520.0)))
    if not is_finite(lifetime) or not is_finite(reach):
        queue_free()
        return
    var seconds := minf(delta, maxf(0.0, lifetime - elapsed))
    var speed := 780.0
    var distance := minf(speed * seconds, maxf(0.0, reach - travelled))
    if distance <= 0.0:
        _finish_skill("expiry", global_position)
        return
    var start := global_position
    var dir_vec := _tri_pin_flight_dir()
    var finish := start + dir_vec * distance
    var wall := _terrain_contact(start, finish)
    var wall_time := preload("res://scripts/attack_sweep.gd").fraction(start, finish, wall.position) if not wall.is_empty() else INF
    var contacts: Array[Dictionary] = []
    for enemy in get_tree().get_nodes_in_group("enemy"):
        if not _eligible_target(enemy):
            continue
        var box: Rect2 = enemy.get_hurtbox_rect() if enemy.has_method("get_hurtbox_rect") else Rect2(enemy.global_position - Vector2(34, 38), Vector2(68, 76))
        var time := preload("res://scripts/attack_sweep.gd").rect_time(start, finish, box.grow(10.0))
        if time >= wall_time or time > 1.0:
            continue
        contacts.append({"actor": enemy, "time": time, "path": String(enemy.get_path())})
    contacts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
        return a.time < b.time if not is_equal_approx(a.time, b.time) else a.path < b.path)
    var max_pierce := maxi(1, int(payload.get("pierce", 2)))
    for contact in contacts:
        var enemy: Node2D = contact.actor
        if not _eligible_target(enemy):
            continue
        global_position = start.lerp(finish, contact.time)
        _apply_contact(enemy)
        _pierce_hits += 1
        if is_queued_for_deletion() or cancelled:
            _notify_secret_wall_travel(start, global_position, true)
            return
        if _pierce_hits >= max_pierce:
            _notify_secret_wall_travel(start, global_position, true)
            travelled += start.distance_to(global_position)
            elapsed += seconds * contact.time
            _finish_skill("hit", global_position)
            return
    global_position = wall.position if not wall.is_empty() else finish
    _notify_secret_wall_travel(start, global_position, not wall.is_empty())
    travelled += start.distance_to(global_position)
    elapsed += seconds
    if not wall.is_empty():
        _finish_skill("wall", global_position)
    elif elapsed >= lifetime or travelled >= reach:
        _finish_skill("expiry", global_position)
    queue_redraw()


func _notify_secret_wall_travel(start: Vector2, finish: Vector2, blocked_end: bool) -> void:
    if start.distance_squared_to(finish) < 0.000001 or not is_instance_valid(owner_player):
        return
    for wall in get_tree().get_nodes_in_group("breakable_secret_wall"):
        if wall.is_queued_for_deletion():
            continue
        var key := wall.get_instance_id()
        if not _tri_pin_secret_walls.has(key) and wall.accept_tri_pin_travel(start, finish, blocked_end, owner_player):
            _tri_pin_secret_walls[key] = true


func _prune_excess_spike_spheres() -> void:
    if not is_inside_tree() or not is_instance_valid(owner_player):
        return
    var max_spheres := maxi(1, int(payload.get("max_instances", 2)))
    var owned: Array[Node2D] = []
    for node in get_tree().get_nodes_in_group("player_spike_sphere"):
        if node is Node2D and is_instance_valid(node) and not node.is_queued_for_deletion() and node.get("owner_player") == owner_player:
            owned.append(node)
    while owned.size() > max_spheres:
        var oldest: Node2D = owned.pop_front()
        if oldest != self and is_instance_valid(oldest):
            if oldest.has_method("cancel"):
                oldest.cancel()
            else:
                oldest.queue_free()


func _eligible_sphere_target(enemy: Node) -> bool:
    return is_instance_valid(enemy) and enemy is Node2D and enemy.is_visible_in_tree() and not enemy.is_queued_for_deletion() and enemy.get("dying") != true and enemy.has_method("take_hit") and (not enemy.has_method("world_residency_active") or enemy.world_residency_active())


func _advance_spike_sphere(delta: float) -> void:
    if not is_instance_valid(owner_player) or not owner_player is CollisionObject2D:
        queue_free()
        return
    elapsed += delta
    if _detonating:
        _detonate_elapsed += delta
        if _burst_index == 1 and _detonate_elapsed >= 0.09:
            _fire_spike_sphere_burst()
        if _burst_index == 2 and _detonate_elapsed >= 0.18:
            _fire_spike_sphere_burst()
        queue_redraw()
        if _detonate_elapsed >= 0.24:
            _finish_skill("trigger", global_position)
        return
    var deploy_reach := maxf(24.0, float(payload.get("range", 96.0)))
    if not _deploy_settled:
        var step := minf(600.0 * delta, maxf(0.0, deploy_reach - travelled))
        if step > 0.0:
            var start := global_position
            var finish := start + Vector2(float(direction) * step, 0.0)
            var wall := _terrain_contact(start, finish)
            if not wall.is_empty():
                global_position = wall.position - Vector2(float(direction) * 8.0, 0.0)
                _deploy_settled = true
            else:
                global_position = finish
                travelled += step
                if travelled >= deploy_reach:
                    _deploy_settled = true
        else:
            _deploy_settled = true
    else:
        _hover_elapsed += delta
    for enemy in get_tree().get_nodes_in_group("enemy"):
        if not _eligible_sphere_target(enemy):
            continue
        var box: Rect2 = enemy.get_hurtbox_rect() if enemy.has_method("get_hurtbox_rect") else Rect2(enemy.global_position - Vector2(34, 38), Vector2(68, 76))
        if not box.grow(46.0).has_point(global_position):
            continue
        if not _terrain_contact(global_position, box.get_center()).is_empty():
            continue
        _detonating = true
        _detonate_elapsed = 0.0
        _burst_index = 0
        if owner_player.has_method("_play_sfx"):
            owner_player._play_sfx("pogo", -7.0, 1.36, "tool_spike_sphere", 2)
        _fire_spike_sphere_burst()
        queue_redraw()
        return
    var hover_duration := maxf(0.5, float(payload.get("duration", 3.5)))
    if _deploy_settled and _hover_elapsed >= hover_duration:
        _finish_skill("expiry", global_position)
        return
    queue_redraw()


func _fire_spike_sphere_burst() -> void:
    _burst_index += 1
    targets.clear()
    for enemy in get_tree().get_nodes_in_group("enemy"):
        if not _eligible_target(enemy):
            continue
        var box: Rect2 = enemy.get_hurtbox_rect() if enemy.has_method("get_hurtbox_rect") else Rect2(enemy.global_position - Vector2(34, 38), Vector2(68, 76))
        if not box.grow(86.0).has_point(global_position):
            continue
        if not _terrain_contact(global_position, box.get_center()).is_empty():
            continue
        _apply_contact(enemy)
        if cancelled or is_queued_for_deletion():
            return


func _draw_tri_pin() -> void:
    var dir_vec := _tri_pin_flight_dir()
    var normal := Vector2(-dir_vec.y, dir_vec.x)
    var tip := dir_vec * 16.0
    var shoulder_a := -dir_vec * 4.0 + normal * 3.2
    var shoulder_b := -dir_vec * 4.0 - normal * 3.2
    var tail := -dir_vec * 15.0
    draw_line(tail - dir_vec * 10.0, shoulder_a.lerp(shoulder_b, 0.5), Color(0.84, 0.22, 0.28, 0.78), 2.0)
    draw_colored_polygon(PackedVector2Array([tip, shoulder_a, tail, shoulder_b]), Color(0.92, 0.95, 0.99, 0.98))
    draw_line(tail, tip, Color(1.0, 0.98, 0.88, 1.0), 1.6)


func _draw_spike_sphere() -> void:
    var pulse := 1.0 + 0.08 * sin(elapsed * 11.0)
    var core_radius := (13.0 if _detonating else 10.5) * pulse
    var ring_radius := (28.0 + float(_burst_index) * 16.0) if _detonating else 22.0 * pulse
    draw_arc(Vector2.ZERO, ring_radius, 0.0, TAU, 24, Color(0.90, 0.26, 0.32, 0.72 if _detonating else 0.42), 2.0 if _detonating else 1.4)
    var spike_len := (26.0 + float(_burst_index) * 14.0) if _detonating else 18.0
    var rot_base := elapsed * (9.0 if _detonating else 2.2) * float(direction)
    for i in range(8):
        var ang := rot_base + float(i) * TAU / 8.0
        var dir_i := Vector2(cos(ang), sin(ang))
        var perp := Vector2(-dir_i.y, dir_i.x) * 2.8
        var base_center := dir_i * (core_radius * 0.72)
        draw_colored_polygon(PackedVector2Array([dir_i * spike_len, base_center + perp, base_center - perp]), Color(0.93, 0.95, 0.98, 0.96))
    draw_circle(Vector2.ZERO, core_radius, Color(0.24, 0.19, 0.22, 0.96))
    draw_arc(Vector2.ZERO, core_radius, 0.0, TAU, 20, Color(0.96, 0.84, 0.58, 0.95), 1.8)
