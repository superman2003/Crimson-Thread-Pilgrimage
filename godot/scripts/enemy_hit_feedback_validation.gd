extends SceneTree
const ENEMY := preload("res://scripts/enemy_actor.gd")
const ART := preload("res://scripts/hand_drawn_assets.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")
var checks := 0
var failures := 0

class Stage extends Node2D:
    var chapter_terrain: Node = null

func _initialize() -> void:call_deferred("run")
func check(ok: bool, label: String) -> void:
    checks+=1
    if not ok:failures+=1;push_error("ENEMY_HIT_FEEDBACK "+label)

func draw_frame() -> void:
    await process_frame
    await RenderingServer.frame_post_draw

func run() -> void:
    check(DisplayServer.get_name()!="headless","real rendered pixels required")
    if failures:quit(1);return
    root.size=Vector2i(800,600)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
    RenderingServer.set_default_clear_color(Color(.04,.05,.06))
    var stage:=Stage.new();root.add_child(stage)
    var roster:=ART.manifest("res://data/original_creature_designs.json")
    var kinds:=0
    for design: Dictionary in roster.designs:
        var actor:=ENEMY.new()
        actor.configure({"id":"feedback_"+String(design.kind),"kind":design.kind,"hp":100},"",bool(design.boss))
        stage.add_child(actor)
        actor.position=Vector2(400,360)
        actor.reset_physics_interpolation()
        actor.set_physics_process(false)
        actor.take_hit(1,1)
        actor.animated_sprite.pause()
        var hurt_base_scale: Vector2=actor.sprite_base_scale
        var hurt_base_position: Vector2=actor.sprite_base_position
        check(String(actor.animated_sprite.animation).begins_with("hurt"),String(design.kind)+" non-armored hit presents authored hurt pose")
        if actor.locomotion=="stationary":
            check(actor.sprite.scale==hurt_base_scale and actor.sprite.position==hurt_base_position,String(design.kind)+" stationary hit keeps rigid body transform")
        else:
            check(actor.sprite.scale.is_equal_approx(hurt_base_scale*actor.HIT_SQUASH_PEAK),String(design.kind)+" non-stationary hit starts 0.91x1.09 transient squash")
            if actor.locomotion!="flight":
                var foot:=Vector2(0.0,actor.ground_clearance)
                var local_foot:=(foot-hurt_base_position)/hurt_base_scale
                check((actor.sprite.position+local_foot*actor.sprite.scale).distance_to(foot)<.01,String(design.kind)+" hit squash keeps feet anchored on ground")
        actor._update_animation_motion(.03,actor.global_position,"active")
        var expects_recoil: bool = not bool(design.boss) and actor.locomotion != "stationary"
        check(actor.hp==99 and actor.flash_timer>0 and (actor.knockback_velocity>0 if expects_recoil else is_zero_approx(actor.knockback_velocity)),String(design.kind)+" actual damage starts flash and weight-tiered recoil")
        # A stalled physics update before presentation must not swallow the hit.
        actor.knockback_velocity=0
        actor._tick_timers(.25)
        check(actor.flash_timer==actor.FLASH_TOTAL_TIME,String(design.kind)+" flash survives physics catch-up before first draw")
        # The sampling below expects every pixel where it was drawn; a beating wing
        # is elsewhere by design (its own flash is covered by enemy_wing_flap).
        if actor.wing_flap_active:actor.flash_materials[0].set_shader_parameter("wing_swing",0.0)
        await draw_frame()
        await draw_frame()
        var sprite: AnimatedSprite2D=actor.animated_sprite
        var texture: AtlasTexture=sprite.sprite_frames.get_frame_texture(sprite.animation,sprite.frame)
        var ink:=texture.atlas.get_image().get_region(Rect2i(texture.region))
        var image:=root.get_texture().get_image()
        var sampled:=0
        var white:=0
        for y in range(3,ink.get_height()-3,5):
            for x in range(3,ink.get_width()-3,5):
                if ink.get_pixel(x,y).a<.99 or ink.get_pixel(x-2,y).a<.99 or ink.get_pixel(x+2,y).a<.99 or ink.get_pixel(x,y-2).a<.99 or ink.get_pixel(x,y+2).a<.99:continue
                var local:=texture.margin.position+Vector2(x+.5,y+.5)-texture.get_size()*.5+sprite.offset
                if sprite.flip_h:local.x=-local.x
                local=actor.frame_fit_pivot+(local-actor.frame_fit_pivot)*actor.frame_fit_scale
                var point:=Vector2i(sprite.to_global(local).round())
                if point.x<0 or point.y<0 or point.x>=image.get_width() or point.y>=image.get_height():continue
                var pixel:=image.get_pixelv(point)
                sampled+=1
                if minf(pixel.r,minf(pixel.g,pixel.b))>.93:white+=1
        check(sampled>=10 and float(white)/maxi(1,sampled)>.9,String(design.kind)+" complete opaque body is visibly white (%d/%d)" % [white,sampled])
        actor._tick_timers(.06)
        var amount:=float(actor.flash_materials[0].get_shader_parameter("flash_amount"))
        check(amount>0 and amount<1,String(design.kind)+" white flash fades rather than staying on")
        actor._tick_timers(.08)
        check(actor.flash_timer==0 and float(actor.flash_materials[0].get_shader_parameter("flash_amount"))==0,String(design.kind)+" original body color restores")
        actor.hit_clock_override_usec = actor.hit_squash_start_usec + maxi(actor.hit_shake_duration_usec, actor.HIT_SQUASH_DURATION_USEC) + 20000
        actor._process(0.016)
        actor.hit_clock_override_usec = -1
        check(actor.sprite.scale.is_equal_approx(actor.sprite_base_scale) and actor.sprite.position.is_equal_approx(actor.sprite_base_position) and not actor.is_processing(),String(design.kind)+" wall-clock squash/shake restores exact base transform and sleeps _process")
        if bool(design.boss):
            actor.take_hit(1,1)
            actor.phase_pause=.3
            await draw_frame();await draw_frame()
            actor._step_enemy(.2)
            check(actor.phase_pause>0 and actor.flash_timer==0,String(design.kind)+" phase pause does not freeze a white silhouette")
            actor.phase_pause=0.0
        actor.take_hit(99999,1)
        var death_base_scale: Vector2=actor.sprite_base_scale
        for tick in 4:
            await draw_frame()
            check(is_instance_valid(actor) and actor.sprite.scale==death_base_scale,String(design.kind)+" fatal hit never shrinks the body")
        RETIRE.retire_tree(stage);actor.queue_free()
        await process_frame;await process_frame
        ART.frame_cache.clear();ART.textures.clear()
        kinds+=1
    for direction in [-1,1]:
        var actor:=ENEMY.new()
        actor.configure({"id":"recoil","kind":"moss_larva","hp":100},"",false)
        actor.leash_radius=0
        stage.add_child(actor);actor.set_physics_process(false);actor.position=Vector2(400,360)
        actor.take_hit(1,direction)
        var origin:=actor.position.x
        actor._tick_timers(.1)
        var distance: float=(actor.position.x-origin)*direction
        check(distance>18 and distance<35,"clear directional recoil without frame-sized teleport")
        var wall:=StaticBody2D.new();wall.collision_layer=1
        var collision:=CollisionShape2D.new();var box:=RectangleShape2D.new();box.size=Vector2(20,240);collision.shape=box;wall.add_child(collision)
        wall.position=Vector2(400+direction*45,360);stage.add_child(wall)
        actor.position=Vector2(400,360)
        await physics_frame;await physics_frame
        actor.take_hit(1,direction);actor._tick_timers(.5)
        var motion: Rect2=actor.get_motion_rect()
        check(motion.end.x<=wall.position.x-10+.6 if direction>0 else motion.position.x>=wall.position.x+10-.6,"recoil sweep stops at terrain in both directions")
        RETIRE.retire_tree(actor);actor.queue_free();wall.queue_free()
        await process_frame;await process_frame
    await check_reduced_flash(stage)
    check(kinds==46,"all production characters rendered")
    RETIRE.retire_tree(root)
    preload("res://scripts/audio_director.gd")._stream_cache.clear()
    RETIRE.retire_tree(stage);stage.queue_free()
    await process_frame;await process_frame
    check(await RETIRE.drain(self),"feedback retires audio")
    print("ENEMY_HIT_FEEDBACK checks=%d failures=%d characters=%d" % [checks,failures,kinds])
    quit(0 if failures==0 else 1)

func check_reduced_flash(stage: Node2D) -> void:
    var preferences_owner := Node2D.new()
    preferences_owner.add_to_group("player")
    stage.add_child(preferences_owner)
    const POLICY = preload("res://scripts/combat_visual_policy.gd")
    for specimen: Dictionary in [{"kind":"moss_larva","boss":false},{"kind":"silent_crown_core","boss":true}]:
        preferences_owner.set_meta("accessibility",{"flash_enabled":false})
        var kind := String(specimen.kind)
        var actor := ENEMY.new()
        actor.configure({"id":"reduced_"+kind,"kind":kind,"hp":100},"",bool(specimen.boss))
        stage.add_child(actor)
        actor.position=Vector2(400,360)
        actor.set_physics_process(false)
        actor.take_hit(1,1)
        check(actor.hp==99 and actor.flash_timer>0 and (is_zero_approx(actor.knockback_velocity) if bool(specimen.boss) else actor.knockback_velocity>0),kind+" reduced flash preserves accepted damage, timer and weight-tiered recoil")
        var receiver_contacts: Array = []
        for token in get_nodes_in_group(POLICY.CONTACT_GROUP):
            if int(token.get_meta("receiver_id",0))==actor.get_instance_id():
                receiver_contacts.append(token)
        check(receiver_contacts.size()==1 and bool(receiver_contacts[0].reduced_flash),kind+" reduced flash retains one local contact mark")
        await draw_frame()
        await draw_frame()
        for value in actor.flash_materials:
            check(is_zero_approx(float(value.get_shader_parameter("flash_amount"))),kind+" reduced flash suppresses white body in every material")
        actor._tick_timers(.04)
        for value in actor.flash_materials:
            check(is_zero_approx(float(value.get_shader_parameter("flash_amount"))),kind+" next recoil tick cannot restore white while disabled")
        preferences_owner.set_meta("accessibility",{"flash_enabled":true})
        actor.take_hit(100,1)
        check(actor.hp<=0 and actor.dying,kind+" lethal hit still enters dissolution")
        for value in actor.flash_materials:
            check(is_equal_approx(float(value.get_shader_parameter("flash_amount")),1.0),kind+" player can restore original flash")
        RETIRE.retire_tree(actor)
        actor.queue_free()
        await process_frame
        await process_frame
    preferences_owner.queue_free()
