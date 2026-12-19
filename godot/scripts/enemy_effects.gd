extends RefCounted
const LEVEL_HOST := preload("res://scripts/level_host.gd")
## Attack telegraphs, wind-up and burst effects, and the command effects an enemy's attacks spawn.
## Moved out of enemy_actor.gd unchanged in behaviour; it keeps one-line
## methods of the same names, so callers and validations are unaffected.
const ATTACK_EFFECT := preload("res://scripts/enemy_attack_effect.gd")
const BLINK_LANDING := preload("res://scripts/enemy_blink_landing.gd")
const BOSS_STYLE := preload("res://scripts/boss_combat_style.gd")
const CONTACT_ART := preload("res://scripts/player_contact_art.gd")
const MINOR_SKILL_ART := preload("res://scripts/minor_enemy_skill_art.gd")
const VISUAL_POLICY := preload("res://scripts/combat_visual_policy.gd")

const BOSS_SKILL_ART := preload("res://scripts/boss_skill_art.gd")

static func effect(actor: Node, effect_kind: String, point: Vector2, vel: Vector2, command: Dictionary, warning: float, lifetime: float) -> Node2D:
    if actor.dying or actor.is_queued_for_deletion() or not actor.is_inside_tree() or not actor.world_residency_active():
        return null
    var effect = ATTACK_EFFECT.new()
    effect.effect_kind=effect_kind
    effect.position=point
    effect.velocity=vel
    effect.heading=vel.normalized() if vel.length()>0 else Vector2(actor.attack_direction,0)
    if effect_kind in ["projectile","beam"] and not bool(command.get("remote_origin",false)):
        effect.launch_anchor=actor.body_center()
    effect.arm_delay=warning
    effect.duration=warning+lifetime
    effect.radius=float(command.get("radius",11))
    effect.length=float(command.get("beam_length",360))
    effect.beam_max_length=effect.length
    if effect_kind == "beam" and actor.is_inside_tree():
        if LEVEL_HOST.of(actor).has_method("_ensure_collision_segment"):
            LEVEL_HOST.of(actor)._ensure_collision_segment(point, point + effect.heading * effect.length)
        var query = PhysicsRayQueryParameters2D.create(point, point + effect.heading * effect.length, 1)
        query.collide_with_areas = false
        query.exclude = ATTACK_EFFECT.player_bodies(actor.get_tree())
        var obstruction = actor.get_world_2d().direct_space_state.intersect_ray(query)
        if LEVEL_HOST.of(actor).has_method("_rock_ray_hit"):
            var rock: Dictionary = LEVEL_HOST.of(actor)._rock_ray_hit(point, point + effect.heading * effect.length)
            if not rock.is_empty() and (obstruction.is_empty() or point.distance_squared_to(rock.position) < point.distance_squared_to(obstruction.position)):
                obstruction = rock
        if not obstruction.is_empty():
            effect.length = minf(effect.length, point.distance_to(obstruction.position))
    effect.set_meta("blockable", bool(command.get("blockable", true)))
    effect.damage=int(command.get("damage",actor.damage))
    effect.gravity=float(command.get("gravity",0))
    effect.snare=float(command.get("snare",0))
    effect.skin=String(command.get("skin","thorn"))
    effect.returning=bool(command.get("returning",false))
    if effect.returning and String(command.get("boss_pattern","")) == "crown_returning_keys":
        effect.return_cruise_speed = vel.length()
    effect.steering=float(command.get("steering",0))
    effect.impact_pool=bool(command.get("impact_pool",false))
    effect.owner_actor=actor
    effect.boss_command_id=String(command.get("id","")) if BOSS_SKILL_ART.matches(actor,command) else ""
    effect.minor_command_id=String(command.get("id","")) if MINOR_SKILL_ART.matches(actor,command) else ""
    # Freed Object references cannot be converted to a typed lambda argument.
    # Prune in place, retaining the typed array and never dereferencing stale nodes.
    for index in range(actor.owned_attack_effects.size() - 1, -1, -1):
        var previous = actor.owned_attack_effects[index]
        if not is_instance_valid(previous) or previous.is_queued_for_deletion():
            actor.owned_attack_effects.remove_at(index)
    actor.owned_attack_effects.append(effect)
    effect.tint=Color.html("#"+String(command.get("telegraph","c99558")))
    actor.get_parent().add_child(effect)
    return effect


static func ranged_muzzle_offset(dir: int) -> Vector2:
    return MINOR_SKILL_ART.ranged_muzzle_offset(dir)


static func spawn_command_effects(actor: Node, command: Dictionary, warning: bool) -> void:
    if BOSS_STYLE.spawn(actor,command,warning):return
    var type := String(command.get("type","melee"))
    var origin: Vector2 = actor.global_position + ranged_muzzle_offset(actor.attack_direction)
    var aim = (actor.attack_target-origin).normalized()
    var count := int(command.get("shot_count",1))
    var projectile_speed := float(command.get("projectile_speed",220))
    if type in ["projectile","fan","nova","mortar","wave"]:
        var wound_receipt: Array[bool] = []
        var returning_leg_receipt: Array[bool] = []
        var crown_two_pass := type == "fan" and bool(command.get("returning", false)) and String(command.get("boss_pattern", "")) == "crown_returning_keys"
        # Siblings share an accepted wound. The Crown's physically returning
        # flight gets a fresh receipt, not four additional wound opportunities.
        if crown_two_pass or (type in ["fan", "nova"] and bool(command.get("single_wound_per_release", false))):
            wound_receipt.append(false)
        if crown_two_pass:
            returning_leg_receipt.append(false)
        for i in range(count):
            var velocity_value = aim*projectile_speed
            # Returning shots can author a spread without changing to the fan attack family.
            if type=="fan" or (type=="projectile" and count>1 and command.has("spread")):
                var spread := float(command.get("spread",.5))
                velocity_value=aim.rotated((float(i)/maxi(1,count-1)-.5)*spread)*projectile_speed
            elif type=="nova":
                velocity_value=Vector2.from_angle(float(i)/count*TAU)*projectile_speed
            elif type=="mortar":
                velocity_value=Vector2(actor.attack_direction*(projectile_speed+i*52),-260-i*30)
            elif type=="wave":
                velocity_value=Vector2((-1 if i%2==0 else 1)*(projectile_speed+floori(i/2)*float(command.get("speed_step",0))),0)
            var point = actor.global_position+Vector2(0,24) if type=="wave" else origin
            var shot: Node2D = actor._effect("wave" if type=="wave" else "projectile",point,velocity_value,command,0,3.0)
            if shot != null and not wound_receipt.is_empty():
                shot.shared_wound_receipt = wound_receipt
                shot.return_leg_wound_receipt = returning_leg_receipt
    elif type=="beam":
        var warn := float(command.get("windup",.6)) if warning else .05
        actor._effect("beam",origin,aim,command,warn,float(command.get("hazard_life",.4)))
    elif type in ["pool","rootline"]:
        var ground_wound_receipt: Array[bool] = []
        var one_wound_attacks: Array = actor.ai_profile.get("single_wound_ground_attacks", [])
        if bool(command.get("single_wound_per_release", false)) or String(command.get("id", "")) in one_wound_attacks:
            ground_wound_receipt.append(false)
        for i in range(count):
            var x = actor.attack_target.x+(i-(count-1)*.5)*float(command.get("spacing",90))
            var floor_y = actor.attack_target.y+42
            if type=="rootline" and not bool(command.get("targeted",false)):
                x=actor.global_position.x+actor.attack_direction*(i+1)*float(command.get("spacing",90))
                floor_y=actor.global_position.y+40
            var terrain: Node=LEVEL_HOST.of(actor).get("chapter_terrain")
            if terrain!=null:
                var sampled: float=terrain.floor_height(x,floor_y,210)
                if is_finite(sampled):floor_y=sampled
            var delay: float = (float(command.get("windup",.6)) if warning else 0.0)+float(command.get("warning",.65))+i*(.12 if type=="rootline" else 0.0)
            var hazard: Node2D = actor._effect("eruption" if type=="rootline" else "pool",Vector2(x,floor_y-5),Vector2.ZERO,command,delay,float(command.get("hazard_life",.7)))
            if hazard != null and not ground_wound_receipt.is_empty():
                hazard.shared_wound_receipt = ground_wound_receipt
    elif type=="blink":
        BOSS_SKILL_ART.spawn_departure(actor,command)
        MINOR_SKILL_ART.spawn_departure(actor,command)
        var desired_x: float = actor.attack_target.x - actor.attack_direction * float(command.get("blink_offset", 115.0))
        BLINK_LANDING.arrive_and_fire(actor, command, Vector2(desired_x, actor.global_position.y), projectile_speed, 2.5)


static func show_telegraph(actor: Node, command: Dictionary) -> void:
    actor._clear_telegraph()
    if BOSS_SKILL_ART.matches(actor, command): return
    if MINOR_SKILL_ART.ready_for(actor,command): return
    if actor.original_visual:
        return
    var attack_type := String(command.get("type", "melee"))
    actor.telegraph = Polygon2D.new()
    var color := Color.html("#" + String(command.get("telegraph", "d66b3d")))
    color.a = 0.34
    var width := float(command.get("hit_width", 84.0))
    var height := float(command.get("hit_height", 58.0))
    var dir = actor.attack_direction if actor._is_attack_state() else actor.direction
    var offset = dir * float(command.get("offset", 44.0))
    if attack_type == "aoe":
        offset = 0.0
        width = float(command.get("hit_width", 150.0))
        height = float(command.get("hit_height", 88.0))
    elif attack_type == "shockwave":
        offset = dir * float(command.get("offset", 102.0))
        width = float(command.get("hit_width", 220.0))
        height = float(command.get("hit_height", 42.0))
    elif attack_type == "retreat":
        offset = dir * float(command.get("offset", 64.0))
        width = float(command.get("hit_width", 118.0))
        height = float(command.get("hit_height", 64.0))
    elif attack_type == "feint":
        offset = dir * float(command.get("offset", 54.0))
        width = float(command.get("hit_width", 104.0))
        height = float(command.get("hit_height", 72.0))
    actor.telegraph.polygon = PackedVector2Array([
        Vector2(offset - width * 0.5, -26.0 - height * 0.5),
        Vector2(offset + width * 0.5, -26.0 - height * 0.5),
        Vector2(offset + width * 0.5, -26.0 + height * 0.5),
        Vector2(offset - width * 0.5, -26.0 + height * 0.5)
    ])
    actor.telegraph.color = color
    VISUAL_POLICY.place_danger(actor.telegraph, true)
    actor.add_child(actor.telegraph)
    actor._add_attack_type_signature(actor.telegraph, command, Vector2(offset, -26.0), width, height, dir)
    actor.telegraph_tween = actor._combat_tween()
    actor.telegraph_tween.set_loops(3)
    actor.telegraph_tween.tween_property(actor.telegraph, "scale", Vector2(1.08, 1.08), 0.08)
    actor.telegraph_tween.tween_property(actor.telegraph, "scale", Vector2(1.0, 1.0), 0.08)


static func add_attack_type_signature(actor: Node, parent: Node2D, command: Dictionary, center: Vector2, width: float, height: float, dir: int) -> Line2D:
    var signature := Line2D.new()
    signature.name = "AttackTypeSignature"
    signature.width = 2.2
    signature.default_color = Color(1.0, 0.93, 0.72, 0.94)
    signature.antialiased = false
    signature.joint_mode = Line2D.LINE_JOINT_SHARP
    signature.begin_cap_mode = Line2D.LINE_CAP_ROUND
    signature.end_cap_mode = Line2D.LINE_CAP_ROUND
    signature.z_index = 1
    var mark_width := minf(width * 0.18, 24.0)
    var mark_height := minf(height * 0.18, 14.0)
    match String(command.get("type", "melee")):
        "aoe":
            signature.points = PackedVector2Array([
                center + Vector2(0.0, -mark_height),
                center + Vector2(mark_width, 0.0),
                center + Vector2(0.0, mark_height),
                center + Vector2(-mark_width, 0.0),
                center + Vector2(0.0, -mark_height)
            ])
        "wave":
            signature.points = PackedVector2Array([
                center + Vector2(-mark_width, 0.0),
                center + Vector2(-mark_width * 0.5, -mark_height),
                center,
                center + Vector2(mark_width * 0.5, mark_height),
                center + Vector2(mark_width, 0.0)
            ])
        "shockwave":
            signature.points = PackedVector2Array([
                center + Vector2(-mark_width, mark_height * 0.35),
                center + Vector2(-mark_width * 0.5, -mark_height * 0.35),
                center + Vector2(0.0, mark_height * 0.35),
                center + Vector2(mark_width * 0.5, -mark_height * 0.35),
                center + Vector2(mark_width, mark_height * 0.35)
            ])
        "lunge":
            signature.points = PackedVector2Array([
                center + Vector2(-dir * mark_width, -mark_height),
                center + Vector2(dir * mark_width, 0.0),
                center + Vector2(-dir * mark_width, mark_height)
            ])
        "retreat":
            signature.points = PackedVector2Array([
                center + Vector2(-mark_width, -mark_height),
                center + Vector2(-mark_width * 0.5, mark_height),
                center + Vector2(0.0, -mark_height),
                center + Vector2(mark_width * 0.5, mark_height),
                center + Vector2(mark_width, -mark_height)
            ])
        "feint":
            signature.points = PackedVector2Array([
                center + Vector2(-mark_width, mark_height),
                center + Vector2(0.0, -mark_height),
                center + Vector2(mark_width, mark_height)
            ])
        "projectile":
            signature.points = PackedVector2Array([Vector2(-1, 0), Vector2(1, 0), Vector2(0.4, -0.6), Vector2(1, 0), Vector2(0.4, 0.6)])
        "fan":
            signature.points = PackedVector2Array([Vector2(1, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(-1, 0), Vector2(1, 1)])
        "combo":
            signature.points = PackedVector2Array([Vector2(-1, 1), Vector2(-0.3, -1), Vector2(0.3, 1), Vector2(1, -1)])
        "guard":
            signature.points = PackedVector2Array([Vector2(-1, -1), Vector2(1, -1), Vector2(0.7, 0.5), Vector2(0, 1), Vector2(-0.7, 0.5), Vector2(-1, -1)])
        "dive":
            signature.points = PackedVector2Array([Vector2(-1, -1), Vector2(1, 1), Vector2(0.2, 0.8), Vector2(1, 1), Vector2(0.8, 0.2)])
        "vault":
            signature.points = PackedVector2Array([Vector2(-1, 1), Vector2(-0.5, -0.5), Vector2(0, -1), Vector2(0.5, -0.5), Vector2(1, 1)])
        "rootline":
            signature.points = PackedVector2Array([Vector2(-1, 1), Vector2(-1, 0), Vector2(0, 0), Vector2(0, -1), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1)])
        "pool":
            signature.points = PackedVector2Array([Vector2(-1, 0), Vector2(-0.5, -0.7), Vector2(0.5, -0.7), Vector2(1, 0), Vector2(0.5, 0.7), Vector2(-0.5, 0.7), Vector2(-1, 0)])
        "mortar":
            signature.points = PackedVector2Array([Vector2(-1, 1), Vector2(-0.5, -0.6), Vector2(0, -1), Vector2(0.5, -0.6), Vector2(1, 1), Vector2(0.5, 1)])
        "beam":
            signature.points = PackedVector2Array([Vector2(-1, -0.4), Vector2(1, -0.4), Vector2(1, 0.4), Vector2(-1, 0.4)])
        "nova":
            signature.points = PackedVector2Array([Vector2(0, -1), Vector2(0.3, -0.3), Vector2(1, 0), Vector2(0.3, 0.3), Vector2(0, 1), Vector2(-0.3, 0.3), Vector2(-1, 0), Vector2(-0.3, -0.3), Vector2(0, -1)])
        "blink":
            signature.points = PackedVector2Array([Vector2(-1, -1), Vector2(-0.3, -1), Vector2(-0.3, 1), Vector2(0.3, -1), Vector2(0.3, 1), Vector2(1, 1)])
        "melee":
            signature.points = PackedVector2Array([
                center + Vector2(-mark_width, mark_height),
                center + Vector2(mark_width, -mark_height)
            ])
        _:
            # Neutral dot for future/unknown types; never imply a melee attack.
            signature.points = PackedVector2Array([Vector2(-0.12, 0), Vector2(0.12, 0)])
    if String(command.get("type", "melee")) not in ["melee", "lunge", "aoe", "wave", "shockwave", "retreat", "feint"]:
        for index in range(signature.points.size()):
            signature.set_point_position(index, center + signature.points[index] * Vector2(mark_width * dir, mark_height))
    var ink_backing := Line2D.new()
    ink_backing.name = "SignatureInkBacking"
    ink_backing.width = 4.4
    ink_backing.default_color = Color(0.08, 0.05, 0.07, 0.84)
    ink_backing.antialiased = false
    ink_backing.joint_mode = Line2D.LINE_JOINT_SHARP
    ink_backing.begin_cap_mode = Line2D.LINE_CAP_ROUND
    ink_backing.end_cap_mode = Line2D.LINE_CAP_ROUND
    ink_backing.z_index = -1
    ink_backing.points = signature.points
    signature.add_child(ink_backing)
    parent.add_child(signature)
    return signature


static func clear_telegraph(actor: Node) -> void:
    BOSS_SKILL_ART.clear(actor)
    MINOR_SKILL_ART.clear(actor)
    actor.support_target = null
    if actor.telegraph_tween != null and is_instance_valid(actor.telegraph_tween) and actor.telegraph_tween.is_valid():
        actor.telegraph_tween.kill()
    actor.telegraph_tween = null
    if actor.telegraph != null and is_instance_valid(actor.telegraph):
        actor.telegraph.queue_free()
    actor.telegraph = null
    if actor.windup_vfx_tween != null and is_instance_valid(actor.windup_vfx_tween) and actor.windup_vfx_tween.is_valid():
        actor.windup_vfx_tween.kill()
    actor.windup_vfx_tween = null
    if actor.windup_vfx != null and is_instance_valid(actor.windup_vfx):
        actor.windup_vfx.queue_free()
    actor.windup_vfx = null
    for child in actor.get_children():
        if is_instance_valid(child) and not child.is_queued_for_deletion() and (String(child.name).begins_with("UnblockablePresentation") or child.has_meta("unblockable_presentation")):
            var cleanup_tween: Variant = child.get_meta("cleanup_tween", null)
            if cleanup_tween is Tween and is_instance_valid(cleanup_tween) and cleanup_tween.is_valid():
                cleanup_tween.kill()
            child.visible = false
            child.queue_free()


static func original_attack_arc(actor: Node, command: Dictionary, warning: bool) -> void:
    var type := String(command.get("type", "melee"))
    if type in ["beam", "pool", "rootline"] and not warning: return
    var line := Line2D.new()
    line.name = "OriginalAttackWarning" if warning else "OriginalAttackArc"
    line.width = 1.8 if warning else 3.6
    line.default_color = Color(.95,.77,.45,.76) if warning else Color(.86,.33,.25,.88)
    line.antialiased = false
    line.joint_mode = Line2D.LINE_JOINT_SHARP
    line.begin_cap_mode = Line2D.LINE_CAP_ROUND
    line.end_cap_mode = Line2D.LINE_CAP_ROUND
    VISUAL_POLICY.place_danger(line, warning)
    var points := PackedVector2Array()
    var reach := float(command.get("hit_width",80))*.62
    if type in ["beam", "pool", "rootline"]:
        # These attacks keep their specialized range cues; add only the type mark.
        points = PackedVector2Array()
    elif type in ["projectile", "fan", "mortar", "nova"]:
        var aim = (actor.attack_target-actor.global_position-Vector2(0,-22)).normalized()
        points=PackedVector2Array([Vector2(0,-22),Vector2(0,-22)+aim*48,Vector2(0,-22)+aim*40+aim.orthogonal()*8])
    else:
        for i in range(18):
            var angle := lerpf(-1.25,1.25,float(i)/17)
            points.append(Vector2(actor.attack_direction*(20+cos(angle)*reach),-26+sin(angle)*float(command.get("hit_height",70))*.55))
    line.points=points
    if points.size() >= 2:
        var arc_ink := Line2D.new()
        arc_ink.name = "AttackArcInkRibbon"
        arc_ink.width = 3.8 if warning else 6.2
        arc_ink.default_color = Color(0.08, 0.05, 0.07, 0.72 if warning else 0.78)
        arc_ink.antialiased = false
        arc_ink.joint_mode = Line2D.LINE_JOINT_SHARP
        arc_ink.begin_cap_mode = Line2D.LINE_CAP_ROUND
        arc_ink.end_cap_mode = Line2D.LINE_CAP_ROUND
        arc_ink.z_index = -1
        arc_ink.points = points
        line.add_child(arc_ink)
    if warning:
        var attack_type := String(command.get("type", "melee"))
        var width := float(command.get("hit_width", 80.0))
        var height := float(command.get("hit_height", 70.0))
        var center := Vector2(actor.attack_direction * float(command.get("offset", 44.0)), -26.0)
        if attack_type == "aoe":
            center.x = 0.0
            width = float(command.get("hit_width", 150.0))
            height = float(command.get("hit_height", 88.0))
        elif attack_type == "shockwave":
            center.x = actor.attack_direction * float(command.get("offset", 102.0))
            width = float(command.get("hit_width", 220.0))
            height = float(command.get("hit_height", 42.0))
        elif attack_type == "retreat":
            center.x = actor.attack_direction * float(command.get("offset", 64.0))
            width = float(command.get("hit_width", 118.0))
            height = float(command.get("hit_height", 64.0))
        elif attack_type == "feint":
            center.x = actor.attack_direction * float(command.get("offset", 54.0))
            width = float(command.get("hit_width", 104.0))
            height = float(command.get("hit_height", 72.0))
        actor._add_attack_type_signature(line, command, center, width, height, actor.attack_direction)
    actor.add_child(line)
    var tween: Tween = actor._combat_tween()
    tween.tween_property(line,"modulate:a",0.0,float(command.get("windup",.5)) if warning else .22)
    tween.finished.connect(line.queue_free)
    if warning:
        actor.windup_vfx = line
        actor.windup_vfx_tween = tween


static func spawn_windup_vfx(actor: Node, command: Dictionary) -> void:
    if BOSS_SKILL_ART.spawn(actor, command, "warning"): return
    if MINOR_SKILL_ART.spawn(actor,command,"warning"): return
    if actor.original_visual:
        original_attack_arc(actor, command, true)
        return
    var warning := Line2D.new()
    warning.name = "EnemyWindupVfx"
    actor.windup_vfx = warning
    var width := float(command.get("hit_width", 84.0))
    var height := float(command.get("hit_height", 58.0))
    var dir = actor.attack_direction if actor._is_attack_state() else actor.direction
    var offset = dir * float(command.get("offset", 44.0))
    var attack_type := String(command.get("type", "melee"))
    if attack_type == "aoe":
        offset = 0.0
    elif attack_type == "shockwave":
        offset = dir * float(command.get("offset", 102.0))
        width = float(command.get("hit_width", 220.0))
        height = float(command.get("hit_height", 42.0))
    elif attack_type == "retreat":
        offset = dir * float(command.get("offset", 64.0))
        width = float(command.get("hit_width", 118.0))
        height = float(command.get("hit_height", 64.0))
    elif attack_type == "feint":
        offset = dir * float(command.get("offset", 54.0))
        width = float(command.get("hit_width", 104.0))
        height = float(command.get("hit_height", 72.0))
    warning.points = PackedVector2Array([
        Vector2(offset - width * 0.5, -26.0 - height * 0.5),
        Vector2(offset + width * 0.5, -26.0 - height * 0.5),
        Vector2(offset + width * 0.5, -26.0 + height * 0.5),
        Vector2(offset - width * 0.5, -26.0 + height * 0.5),
        Vector2(offset - width * 0.5, -26.0 - height * 0.5)
    ])
    warning.width = 3.0 if actor.is_boss else 2.0
    warning.default_color = Color(1.0, 0.72, 0.28, 0.92)
    warning.antialiased = false
    warning.joint_mode = Line2D.LINE_JOINT_SHARP
    VISUAL_POLICY.place_danger(warning, true)
    actor.add_child(warning)
    actor.windup_vfx_tween = actor._combat_tween()
    actor.windup_vfx_tween.tween_property(warning, "scale", Vector2(1.16, 1.16), float(command.get("windup", 0.25)))
    actor.windup_vfx_tween.parallel().tween_property(warning, "modulate:a", 0.0, float(command.get("windup", 0.25)))
    actor.windup_vfx_tween.finished.connect(Callable(warning, "queue_free"))


static func spawn_attack_burst_vfx(actor: Node, command: Dictionary) -> void:
    if not actor.is_boss:
        REACTIVE_TACTICS.try_spawn_echo_afterimage(actor, command)
    if BOSS_SKILL_ART.spawn(actor, command, "execution"): return
    if MINOR_SKILL_ART.spawn(actor,command,"execution"): return
    if actor.original_visual:
        original_attack_arc(actor, command, false)
        return
    var burst := Line2D.new()
    burst.name = "BossAttackBurstVfx" if actor.is_boss else "EnemyAttackBurstVfx"
    var attack_type := String(command.get("type", "melee"))
    var width := float(command.get("hit_width", 88.0))
    var height := float(command.get("hit_height", 58.0))
    var dir = actor.attack_direction if actor._is_attack_state() else actor.direction
    var offset = dir * float(command.get("offset", 48.0))
    if attack_type == "aoe":
        offset = 0.0
    elif attack_type == "shockwave":
        offset = dir * float(command.get("offset", 102.0))
        width = float(command.get("hit_width", 220.0))
        height = float(command.get("hit_height", 42.0))
    elif attack_type == "retreat":
        offset = dir * float(command.get("offset", 64.0))
        width = float(command.get("hit_width", 118.0))
        height = float(command.get("hit_height", 64.0))
    elif attack_type == "feint":
        offset = dir * float(command.get("offset", 54.0))
        width = float(command.get("hit_width", 104.0))
        height = float(command.get("hit_height", 72.0))
    burst.width = 5.0 if actor.is_boss else 3.0
    burst.default_color = Color(1.0, 0.34, 0.22, 0.88) if actor.is_boss else Color(1.0, 0.78, 0.34, 0.86)
    burst.antialiased = false
    burst.joint_mode = Line2D.LINE_JOINT_SHARP
    burst.begin_cap_mode = Line2D.LINE_CAP_ROUND
    burst.end_cap_mode = Line2D.LINE_CAP_ROUND
    VISUAL_POLICY.place_danger(burst)
    if attack_type == "aoe":
        var points := PackedVector2Array()
        for step in range(26):
            var angle := TAU * float(step) / 26.0
            points.append(Vector2(cos(angle) * width * 0.46, sin(angle) * height * 0.46 - 26.0))
        burst.points = points
        burst.closed = true
    elif attack_type == "shockwave":
        burst.width = 6.0 if actor.is_boss else 4.0
        burst.points = PackedVector2Array([
            Vector2(offset - width * 0.5, -14.0),
            Vector2(offset - width * 0.22, -30.0),
            Vector2(offset + width * 0.08, -8.0),
            Vector2(offset + width * 0.34, -28.0),
            Vector2(offset + width * 0.5, -12.0)
        ])
    elif attack_type == "retreat":
        burst.points = PackedVector2Array([
            Vector2(offset + width * 0.45, -62.0),
            Vector2(offset - width * 0.1, -36.0),
            Vector2(offset + width * 0.4, -10.0),
            Vector2(offset - width * 0.3, 2.0)
        ])
    elif attack_type == "feint":
        burst.points = PackedVector2Array([
            Vector2(offset - width * 0.35, -55.0),
            Vector2(offset + width * 0.28, -40.0),
            Vector2(offset - width * 0.08, -18.0),
            Vector2(offset + width * 0.42, 0.0)
        ])
    else:
        burst.points = PackedVector2Array([
            Vector2(offset - width * 0.48, -38.0),
            Vector2(offset, -18.0),
            Vector2(offset + width * 0.52, -42.0),
            Vector2(offset + width * 0.22, 4.0)
        ])
    actor.add_child(burst)
    var tween: Tween = actor._combat_tween()
    tween.tween_property(burst, "scale", Vector2(1.35, 1.35), 0.18)
    tween.parallel().tween_property(burst, "modulate:a", 0.0, 0.18)
    tween.finished.connect(Callable(burst, "queue_free"))


static func spawn_hit_spark(actor: Node, hit_direction: int, contact_call: int = -1) -> void:
    if contact_call < 0:
        contact_call = CONTACT_ART.begin_receiver_call(actor)
    CONTACT_ART.receiver_hit(actor, hit_direction, contact_call)


const REACTIVE_TACTICS := preload("res://scripts/enemy_reactive_tactics.gd")
const DEATH_BURST_PALETTES := {
    "death_moss": [Color("6f8a58"), Color("c4b898"), Color("4a5c3d")],
    "death_copper": [Color("b87e4a"), Color("5f9a8d"), Color("e2c07a")],
    "death_salt": [Color("e6dfd0"), Color("3a3638"), Color("cfd8dc")],
    "death_fiber": [Color("c94a44"), Color("e0b963"), Color("5e8253")],
    "death_obsidian": [Color("2d2a34"), Color("d96b43"), Color("b7b3bd")],
    "death_silent": [Color("e4dcc8"), Color("d49a5a"), Color("5d636e")],
}


static func spawn_death_burst(actor: Node, hit_direction: int = 1) -> Node2D:
    if not is_instance_valid(actor) or not actor.is_inside_tree() or actor.is_queued_for_deletion():
        return null
    var dir := -1 if hit_direction < 0 else 1
    var is_boss_actor: bool = actor.get("is_boss") == true
    var burst := EnemyDeathBurst.new()
    burst.name = "BossDeathBurst" if is_boss_actor else "EnemyDeathBurst"
    burst.z_index = 58
    burst.top_level = true
    burst.is_boss = is_boss_actor
    burst.reduced_flash = CONTACT_ART.reduced_for(actor.get_tree())
    var raw_material: Variant = actor.get("death_sfx_key")
    var material_key := String(raw_material) if raw_material is String else ""
    var resolved_material := material_key if DEATH_BURST_PALETTES.has(material_key) else "death_moss"
    burst.material_key = resolved_material
    burst.is_chip_burst = false
    burst.palette = DEATH_BURST_PALETTES[resolved_material]
    burst.lifetime = 0.96 if burst.is_boss else 0.46
    var raw_spawn: Variant = actor.get("spawn_id")
    var raw_kind: Variant = actor.get("kind")
    var seed_val := hash((String(raw_spawn) if raw_spawn is String else "") + ":" + (String(raw_kind) if raw_kind is String else "") + ":" + str(Engine.get_physics_frames()))
    var count := 10 if burst.is_boss else 8
    var spread_r := 22.0 if burst.is_boss else 10.0
    burst.init_shards(seed_val, dir, count, spread_r, 150.0 if burst.is_boss else 120.0, 270.0 if burst.is_boss else 220.0, false)
    if not VISUAL_POLICY.attach_secondary(actor, burst, &"motion", actor):
        return null
    var center: Vector2 = actor.body_center() if actor.has_method("body_center") else (actor as Node2D).global_position + Vector2(0.0, -24.0)
    burst.global_position = center
    return burst


static func spawn_stationary_hit_chips(actor: Node, hit_direction: int = 1) -> Node2D:
    if not is_instance_valid(actor) or not actor.is_inside_tree() or actor.is_queued_for_deletion():
        return null
    var dir := -1 if hit_direction < 0 else 1
    var chips := EnemyDeathBurst.new()
    chips.name = "EnemyHitChips"
    chips.z_index = 56
    chips.top_level = true
    chips.is_boss = false
    chips.is_chip_burst = true
    chips.reduced_flash = CONTACT_ART.reduced_for(actor.get_tree())
    var raw_material: Variant = actor.get("death_sfx_key")
    var material_key := String(raw_material) if raw_material is String else ""
    var resolved_material := material_key if DEATH_BURST_PALETTES.has(material_key) else "death_moss"
    chips.material_key = resolved_material
    chips.palette = DEATH_BURST_PALETTES[resolved_material]
    chips.lifetime = 0.28
    var raw_spawn: Variant = actor.get("spawn_id")
    var seed_val := hash((String(raw_spawn) if raw_spawn is String else "") + ":chip:" + str(Engine.get_physics_frames()))
    chips.init_shards(seed_val, dir, 4, 4.0, 125.0, 215.0, true)
    if not VISUAL_POLICY.attach_secondary(actor, chips, &"motion", actor):
        return null
    var hurtbox: Rect2 = actor.get_hurtbox_rect() if actor.has_method("get_hurtbox_rect") else Rect2((actor as Node2D).global_position - Vector2(28.0, 44.0), Vector2(56.0, 56.0))
    var exit_x := hurtbox.get_center().x + float(dir) * (maxf(28.0, hurtbox.size.x * 0.82) + 8.0)
    chips.global_position = Vector2(exit_x, hurtbox.get_center().y)
    return chips


class EnemyDeathBurst extends Node2D:
    const RING_BEATS := [0.0, 0.30, 0.62]
    const RING_LIFE := 0.34
    const INK := Color(0.08, 0.06, 0.08, 0.84)
    const BOSS_CRIMSON := Color(0.88, 0.28, 0.24, 0.90)
    const BOSS_GOLD := Color(0.95, 0.78, 0.44, 0.92)
    const SILK_EMBER := Color(0.98, 0.88, 0.64, 0.94)

    var is_boss := false
    var is_chip_burst := false
    var material_key := "death_moss"
    var reduced_flash := false
    var palette: Array = []
    var lifetime := 0.52
    var age := 0.0
    var sampled := false
    var _last_primitive_count := 0
    var _positions: PackedVector2Array = PackedVector2Array()
    var _velocities: PackedVector2Array = PackedVector2Array()
    var _sizes: PackedFloat32Array = PackedFloat32Array()
    var _angles: PackedFloat32Array = PackedFloat32Array()
    var _spins: PackedFloat32Array = PackedFloat32Array()
    var _color_indices: PackedInt32Array = PackedInt32Array()
    var _threads: PackedInt32Array = PackedInt32Array()

    func init_shards(seed_val: int, dir: int, count: int, spread_r: float, min_speed: float, max_speed: float, outward_only: bool) -> void:
        var rng := RandomNumberGenerator.new()
        rng.seed = seed_val
        _positions.resize(count)
        _velocities.resize(count)
        _sizes.resize(count)
        _angles.resize(count)
        _spins.resize(count)
        _color_indices.resize(count)
        _threads.resize(count)
        for i in range(count):
            var ox := rng.randf_range(0.0, spread_r) * float(dir) if outward_only else rng.randf_range(-spread_r, spread_r)
            var oy := rng.randf_range(-spread_r, spread_r)
            _positions[i] = Vector2(ox, oy)
            var cone := rng.randf_range(-0.55, 0.35) if outward_only else rng.randf_range(-1.15, 0.45)
            var base_angle := 0.0 if dir > 0 else PI
            var launch_angle := base_angle + (cone if dir > 0 else -cone)
            var spd := rng.randf_range(min_speed, max_speed)
            _velocities[i] = Vector2.from_angle(launch_angle) * spd + Vector2(0.0, -rng.randf_range(35.0, 95.0))
            _sizes[i] = rng.randf_range(2.6, 4.4) if outward_only else rng.randf_range(3.6, 6.8 if is_boss else 5.6)
            _angles[i] = rng.randf_range(0.0, TAU)
            _spins[i] = rng.randf_range(-9.0, 9.0)
            _color_indices[i] = i % maxi(1, palette.size())
            _threads[i] = 1 if (not outward_only and i % 3 == 0) else 0

    func _process(delta: float) -> void:
        if is_queued_for_deletion():
            return
        if is_inside_tree():
            var player := get_tree().get_first_node_in_group("player")
            if player != null and (player.get("ui_input_locked") == true):
                return
            reduced_flash = CONTACT_ART.reduced_for(get_tree())
        var step := maxf(0.0, delta)
        if not sampled:
            sampled = true
        else:
            age += step
            var drag := exp(-step * 3.2)
            for i in range(_positions.size()):
                var vel := _velocities[i]
                vel.x *= drag
                vel.y = vel.y * drag + 420.0 * step
                _velocities[i] = vel
                _positions[i] += vel * step
                _angles[i] += _spins[i] * step
        if age >= lifetime:
            visible = false
            queue_free()
            return
        queue_redraw()

    static func _transform_pts(pos: Vector2, ang: float, sz: float, local_pts: Array) -> PackedVector2Array:
        var out := PackedVector2Array()
        out.resize(local_pts.size())
        for idx in range(local_pts.size()):
            out[idx] = pos + (local_pts[idx] as Vector2).rotated(ang) * sz
        return out

    func _material_shard_facets(pos: Vector2, ang: float, sz: float) -> Dictionary:
        match material_key:
            "death_copper":
                return {
                    "outer": _transform_pts(pos, ang, sz, [Vector2(1.18, -0.34), Vector2(0.84, 0.62), Vector2(-0.96, 0.50), Vector2(-0.78, -0.58)]),
                    "facet": _transform_pts(pos, ang, sz, [Vector2(1.18, -0.34), Vector2(0.32, 0.08), Vector2(-0.78, -0.58)]),
                }
            "death_salt":
                return {
                    "outer": _transform_pts(pos, ang, sz, [Vector2(1.36, 0.0), Vector2(0.36, 0.56), Vector2(-1.12, 0.24), Vector2(-0.88, -0.36), Vector2(0.32, -0.54)]),
                    "facet": _transform_pts(pos, ang, sz, [Vector2(1.36, 0.0), Vector2(0.32, -0.54), Vector2(-0.34, -0.06)]),
                }
            "death_fiber":
                return {
                    "outer": _transform_pts(pos, ang, sz, [Vector2(1.26, -0.18), Vector2(0.46, 0.66), Vector2(-0.38, 0.34), Vector2(-1.18, 0.52), Vector2(-0.62, -0.44), Vector2(0.28, -0.60)]),
                    "facet": _transform_pts(pos, ang, sz, [Vector2(1.26, -0.18), Vector2(0.28, -0.60), Vector2(-0.24, -0.04)]),
                }
            "death_obsidian":
                return {
                    "outer": _transform_pts(pos, ang, sz, [Vector2(1.48, -0.06), Vector2(0.18, 0.52), Vector2(-1.12, 0.72), Vector2(-0.56, -0.08), Vector2(-0.98, -0.56)]),
                    "facet": _transform_pts(pos, ang, sz, [Vector2(1.48, -0.06), Vector2(-0.56, -0.08), Vector2(-0.98, -0.56)]),
                }
            "death_silent":
                return {
                    "outer": _transform_pts(pos, ang, sz, [Vector2(1.20, 0.0), Vector2(0.54, 0.68), Vector2(-0.52, 0.64), Vector2(-1.04, 0.0), Vector2(-0.52, -0.64), Vector2(0.54, -0.68)]),
                    "facet": _transform_pts(pos, ang, sz, [Vector2(1.20, 0.0), Vector2(0.54, -0.68), Vector2(-0.30, -0.28), Vector2(0.18, 0.04)]),
                }
            _:
                # death_moss: notched lichen-limestone flake
                return {
                    "outer": _transform_pts(pos, ang, sz, [Vector2(1.12, -0.12), Vector2(0.42, 0.74), Vector2(-0.74, 0.58), Vector2(-1.02, -0.26), Vector2(-0.18, -0.78)]),
                    "facet": _transform_pts(pos, ang, sz, [Vector2(1.12, -0.12), Vector2(-0.18, -0.78), Vector2(-0.46, -0.04)]),
                }

    func _draw() -> void:
        _last_primitive_count = 0
        var t := clampf(age / maxf(0.001, lifetime), 0.0, 1.0)
        var alpha_fade := clampf((1.0 - t) / 0.35, 0.0, 1.0) * (0.58 if reduced_flash else 0.94)
        if is_boss:
            for beat_idx in range(RING_BEATS.size()):
                var local_age: float = age - float(RING_BEATS[beat_idx])
                if local_age < 0.0 or local_age > RING_LIFE:
                    continue
                var rt := clampf(local_age / RING_LIFE, 0.0, 1.0)
                var ring_alpha := (1.0 - rt) * (0.45 if reduced_flash else 0.90)
                var ease_out := 1.0 - pow(1.0 - rt, 2.0)
                var r_outer := lerpf(24.0, 132.0 + float(beat_idx) * 14.0, ease_out)
                var r_inner := r_outer * 0.76
                draw_arc(Vector2.ZERO, r_outer, 0.0, TAU, 36, Color(INK, ring_alpha * 0.72), 5.2 * (1.0 - rt * 0.35), false)
                draw_arc(Vector2.ZERO, r_outer, 0.0, TAU, 36, Color(BOSS_CRIMSON, ring_alpha), 3.0 * (1.0 - rt * 0.4), false)
                draw_arc(Vector2.ZERO, r_inner, 0.0, TAU, 28, Color(BOSS_GOLD, ring_alpha * 0.88), 1.7, false)
                _last_primitive_count += 3
                var spin_base := float(beat_idx) * 0.72 + rt * 0.95
                for seg in range(4):
                    var a0 := spin_base + float(seg) * (PI * 0.5)
                    draw_arc(Vector2.ZERO, r_outer * 0.89, a0, a0 + 0.56, 10, Color(SILK_EMBER, ring_alpha * 0.76), 1.4, false)
                    _last_primitive_count += 1
                var knot_count := 4 if reduced_flash else 6
                for k in range(knot_count):
                    var ka := spin_base * 0.7 + TAU * float(k) / float(knot_count)
                    var radial := Vector2.from_angle(ka)
                    var tang := radial.orthogonal()
                    var knot_pos := radial * (r_outer * (0.96 + 0.06 * sin(rt * PI)))
                    var tail_mid := knot_pos - tang * (8.0 + rt * 10.0) - radial * 3.5
                    var tail_end := tail_mid - tang * (6.0 + rt * 8.0) + radial * 4.0
                    draw_polyline(PackedVector2Array([knot_pos, tail_mid, tail_end]), Color(BOSS_CRIMSON if k % 2 == 0 else BOSS_GOLD, ring_alpha * 0.88), 1.5, false)
                    var ks := lerpf(3.4, 1.5, rt)
                    draw_colored_polygon(PackedVector2Array([
                        knot_pos + radial * ks, knot_pos + tang * (ks * 0.75),
                        knot_pos - radial * ks, knot_pos - tang * (ks * 0.75),
                    ]), Color(SILK_EMBER, ring_alpha))
                    _last_primitive_count += 2
        if alpha_fade <= 0.01:
            return
        for i in range(_positions.size()):
            var pos := _positions[i]
            var sz := _sizes[i]
            var col: Color = palette[_color_indices[i]] if not palette.is_empty() else Color.WHITE
            col.a = alpha_fade
            if _threads[i] == 1:
                var ang := _angles[i]
                var dir := Vector2.from_angle(ang)
                var perp := dir.orthogonal()
                var wave := sin(age * 16.0 + float(i) * 1.3) * sz * 0.42
                var pts := PackedVector2Array([
                    pos - dir * sz * 1.65 - perp * (wave * 0.4),
                    pos - dir * sz * 0.55 + perp * wave,
                    pos + dir * sz * 0.55 - perp * (wave * 0.8),
                    pos + dir * sz * 1.65 + perp * (wave * 0.3),
                ])
                draw_polyline(pts, Color(INK, INK.a * alpha_fade * 0.85), 3.0, false)
                draw_polyline(pts, col, 1.7, false)
                draw_colored_polygon(PackedVector2Array([
                    pos + dir * 2.0, pos + perp * 1.6, pos - dir * 2.0, pos - perp * 1.6,
                ]), Color(SILK_EMBER, alpha_fade * 0.92))
                _last_primitive_count += 3
            else:
                var ang := _angles[i]
                var facets := _material_shard_facets(pos, ang, sz)
                var outer: PackedVector2Array = facets["outer"]
                var facet: PackedVector2Array = facets["facet"]
                draw_colored_polygon(outer, col)
                var spec_col := col.lightened(0.42 if material_key in ["death_salt", "death_copper", "death_silent"] else 0.30)
                if material_key == "death_obsidian":
                    spec_col = Color(0.98, 0.54, 0.30, alpha_fade * 0.88) if i % 2 == 0 else col.lightened(0.44)
                spec_col.a = alpha_fade * (0.90 if is_chip_burst else 0.82)
                draw_colored_polygon(facet, spec_col)
                var closed := PackedVector2Array()
                closed.resize(outer.size() + 1)
                for vi in range(outer.size()):
                    closed[vi] = outer[vi]
                closed[outer.size()] = outer[0]
                draw_polyline(closed, Color(INK, INK.a * alpha_fade), 1.15, false)
                _last_primitive_count += 3
                if is_chip_burst:
                    var glint_dir := Vector2.from_angle(ang)
                    draw_line(pos - glint_dir * (sz * 0.95), pos + glint_dir * (sz * 1.35), Color(SILK_EMBER, alpha_fade * 0.72), 1.2, false)
                    _last_primitive_count += 1


static func cancel_attack_effects(actor: Node) -> void:
    REACTIVE_TACTICS.cancel_echo_pulses(actor, false)
    for effect in actor.owned_attack_effects:
        if is_instance_valid(effect) and not effect.is_queued_for_deletion():
            effect.cancel()
    actor.owned_attack_effects.clear()
    if actor.get("dying") == true:
        VISUAL_POLICY.clear_secondary(actor)
        if actor.is_inside_tree() and actor.has_method("_set_combat_visuals_paused"):
            var player_node := actor.get_tree().get_first_node_in_group("player")
            if player_node != null and (player_node.get("ui_input_locked") == true):
                actor._set_combat_visuals_paused(true)


static func cancel_unarmed_attack_effects(actor: Node) -> void:
    REACTIVE_TACTICS.cancel_echo_pulses(actor, true)
    # Interruptions cancel owned effect objects only while age < arm_delay.
    # This includes visible warning shapes and delayed floor hazards; a
    # projectile/wave with arm_delay == 0 is already emerged and remains live.
    # Death, respawn and owner retirement still use _cancel_attack_effects().
    for index in range(actor.owned_attack_effects.size() - 1, -1, -1):
        var effect = actor.owned_attack_effects[index]
        if not is_instance_valid(effect) or effect.is_queued_for_deletion():
            actor.owned_attack_effects.remove_at(index)
        else:
            var raw_age: Variant = effect.get("age")
            var raw_delay: Variant = effect.get("arm_delay")
            if (raw_age is float or raw_age is int) and (raw_delay is float or raw_delay is int) and float(raw_age) < float(raw_delay):
                effect.cancel()
                actor.owned_attack_effects.remove_at(index)
