extends SceneTree
const ENEMY:=preload("res://scripts/enemy_actor.gd")
const AUDIO:=preload("res://scripts/enemy_combat_audio.gd")
const ART:=preload("res://scripts/hand_drawn_assets.gd")
const ENGAGEMENT:=preload("res://scripts/enemy_engagement.gd")
const RECOVERIES:=preload("res://scripts/enemy_recovery_sequences.gd")
var checks:=0
var failures:=0

class Target extends CharacterBody2D:
    var hp:=10
    var ui_input_locked:=false
    var accept:=true
    func take_damage(amount: int,_point: Vector2,_blockable: bool=true) -> bool:
        if not accept:return false
        hp-=amount;return true

class GroundStage extends Node2D:
    var chapter_terrain: Node

class SoundEnemy extends "res://scripts/enemy_actor.gd":
    var heard: Array=[]
    func _play_sfx(key: String,volume: float=-6,pitch: float=1,priority: int=1) -> void:
        heard.append({"key":key,"volume":volume,"pitch":pitch,"priority":priority})

class NativeSoundEnemy extends "res://scripts/enemy_actor.gd":
    func _should_play_sfx() -> bool:return true

func _initialize() -> void:call_deferred("run")
func check(ok: bool,label: String) -> void:
    checks+=1
    if not ok:failures+=1;push_error(label)

func run() -> void:
    _check_beeswax_trial_hover()
    _check_vine_root_volley_wounds()
    _check_bloom_seed_wounds()
    var stage:=Node2D.new();root.add_child(stage)
    var target:=Target.new();target.position=Vector2(360,300);target.add_to_group("player");stage.add_child(target)
    var enemy:=SoundEnemy.new()
    enemy.configure({"id":"continuity","kind":"rust_crown_guardian","hp":30},"",true)
    enemy.position=Vector2(300,300);stage.add_child(enemy);enemy.set_physics_process(false)
    await physics_frame
    var command:={"id":"continuity_strike","type":"melee","animation":"heavy","range":180,"windup":.3,"active":.2,"recover":.8,"cooldown":999,"damage":1,"hit_width":120,"hit_height":100,"offset":40}
    enemy.ai_commands=[command];enemy.cooldowns={"continuity_strike":999.0}
    enemy.active_attack=command;enemy.state="recover";enemy.state_timer=.8;enemy.attack_recovery=true;enemy.attack_desire=0
    enemy._pose_sprite("recover",command)
    enemy._update_recover(.2)
    check(enemy.state=="recover" and enemy.attack_desire==0,"early recovery stays committed without precharging")
    enemy._update_recover(.25);enemy._update_recover(.1)
    check(enemy.state=="recover" and enemy.attack_desire>0,"late recovery plans the next action while remaining vulnerable")
    check(enemy.attack_desire<enemy._attack_desire_threshold(),"planning retains a small decision margin")
    enemy._update_recover(.249)
    check(enemy.state=="recover","original full recovery deadline is preserved")
    enemy._update_recover(.002)
    check(enemy.state=="patrol" and not enemy.attack_recovery,"completion returns to the decision layer")
    check(float(enemy.cooldowns.continuity_strike)==999,"animation handoff cannot bypass cooldowns")

    enemy.active_attack=command;enemy.state="recover";enemy.state_timer=.8;enemy.attack_recovery=true
    enemy.global_position=Vector2(309,300);enemy.arena_min_x=290;enemy.arena_max_x=310;enemy.recovery_velocity_x=100
    var hp_before:=target.hp
    enemy._update_recover(.1)
    check(enemy.global_position.x<=310.001,"short recovery momentum respects Boss arena bounds")
    check(target.hp==hp_before,"recovery momentum creates no attack damage")
    enemy.apply_trip(.6)
    check(enemy.attack_recovery and enemy.trip_timer==0,"Boss trip immunity preserves committed recovery")
    enemy.combat_resistance.trip_immune=false
    enemy.apply_trip(.6)
    check(not enemy.attack_recovery and enemy.recovery_velocity_x==0,"trip cancels planned attack momentum")
    enemy.arena_min_x=0;enemy.arena_max_x=1000
    enemy.trip_timer=0;enemy.state="patrol";enemy.global_position=Vector2(300,300)

    var minor:=SoundEnemy.new()
    minor.configure({"id":"bounded_recovery","kind":"moss_larva","hp":10},"",false)
    minor.position=Vector2(309,300);stage.add_child(minor);minor.set_physics_process(false)
    minor.platform_min_x=290;minor.platform_max_x=310
    minor.active_attack=command;minor.state="recover";minor.state_timer=.8
    minor.attack_recovery=true;minor.recovery_velocity_x=80
    minor._update_recover(.1)
    check(minor.global_position.x<=310.001,"ordinary recovery respects authored platform bounds")
    minor.apply_trip(.6)
    check(not minor.attack_recovery and minor.recovery_velocity_x==0,"ordinary trip cancels the recovery plan")

    var sentinel := SoundEnemy.new()
    sentinel.configure({"id":"roots_recover","kind":"echo_thorn_sentinel","hp":6},"",false)
    stage.add_child(sentinel);sentinel.set_physics_process(false)
    var sentinel_frames: SpriteFrames = sentinel.animated_sprite.sprite_frames
    var reviewed_frames: SpriteFrames = ART.frames(sentinel.asset_path)
    var rootline := &"echo_thorn_roots_recover"
    check(not reviewed_frames.has_animation(rootline),"root-line choreography does not mutate the shared reviewed asset")
    check(sentinel_frames.has_animation(rootline),"root-line recovery is available on the production drawing layer")
    check(String(rootline) in sentinel.authored_combat_sequences and String(rootline) not in ART.manifest(sentinel.asset_path).get("authored_combat_sequences", []),"only the actor registers the supplemental recovery clock")
    if sentinel_frames.has_animation(rootline):
        var count := sentinel_frames.get_frame_count(rootline)
        check(count==24 and sentinel_frames.get_frame_count(&"recover")==count,"root-line recovery keeps the original clock and the other move's recovery")
        check(sentinel_frames.get_frame_texture(rootline,0)==sentinel_frames.get_frame_texture(&"attack",23),"root-line starts recovery on the last strike cel")
        check(sentinel_frames.get_frame_texture(rootline,count-1)==sentinel_frames.get_frame_texture(&"idle",0),"root-line ends recovery on the first idle cel")
        for pair in [[2,3],[6,7],[9,10],[13,14]]:
            check(sentinel_frames.get_frame_texture(rootline,pair[0])==reviewed_frames.get_frame_texture(&"recover",pair[1]),"root-line skips the thrust-like recovery cel")
        for i in count:
            check(sentinel_frames.get_frame_texture(&"recover",i)==reviewed_frames.get_frame_texture(&"recover",i),"shared recovery cels remain untouched")
        sentinel.state="recover"
        sentinel._pose_sprite("recover",{"id":"echo_thorn_roots","recover":.52})
        check(sentinel.animated_sprite.animation==rootline and sentinel.pose_loop_animation.is_empty(),"only the root-line command selects its full recovery clip")
        check(absf(sentinel._animation_seconds(String(rootline))/sentinel.animated_sprite.speed_scale-.52)<.001,"root-line keeps the gameplay recovery deadline")
        sentinel._pose_sprite("recover",{"id":"echo_thorn_double","recover":.52})
        check(sentinel.animated_sprite.animation==&"echo_thorn_double_recover","the double strike retains its exact reviewed recovery")
        sentinel._pose_sprite("recover",{"id":"other_test_move","recover":.52})
        check(sentinel.animated_sprite.animation==&"recover","an unrelated command still uses shared recovery")

    var profile: Dictionary = ART.manifest(RECOVERIES.PROFILE_PATH).manifests[sentinel.asset_path]
    var pin: String = profile.manifest_sha256
    check(RECOVERIES.build(reviewed_frames,profile,"mismatch","stale recovery fixture")==reviewed_frames,
        "a stale drawing-manifest hash preserves the reviewed asset instead of remapping stale indices")
    var bad := profile.duplicate(true)
    bad.moves.echo_thorn_roots.replacements["2"]=["recover",999]
    check(RECOVERIES.build(reviewed_frames,bad,pin,"bad source cel fixture")==reviewed_frames,
        "an unavailable drawing cannot create a partly composed recovery")
    if sentinel_frames.has_animation(rootline):
        var source_fit: Array = sentinel.frame_fit.get("attack", [])
        check(source_fit.size()>23,"root-line strike end has a measured body fit")
        if source_fit.size()>23:
            sentinel._pose_sprite("recover",{"id":"echo_thorn_roots","recover":.52})
            sentinel.animated_sprite.set_frame_and_progress(0,0.0)
            sentinel._apply_frame_fit()
            check(is_equal_approx(sentinel.frame_fit_scale,float(source_fit[23][0])),
                "the borrowed first drawing also borrows its measured body scale")

    var look_target:=Node2D.new()
    stage.add_child(look_target)
    var fixed_kinds:=0
    var profiles:=ART.manifest("res://data/original_creature_combat.json")
    for kind: String in profiles:
        if profiles[kind].get("locomotion")!="stationary":
            continue
        fixed_kinds+=1
        var fixed:=SoundEnemy.new()
        fixed.configure({"id":"fixed_"+kind,"kind":kind,"hp":3},"",false)
        fixed.position=Vector2(500,300);stage.add_child(fixed);fixed.set_physics_process(false)
        fixed.direction=-1;fixed._set_sprite_flip(true)
        for dx in [10.0,-10.0,8.0]:
            look_target.position=fixed.global_position+Vector2(dx,0)
            fixed._face_target(look_target)
        check(fixed.direction==-1 and fixed.requested_sprite_flip,kind+" holds aim across the close facing dead zone")
        look_target.position=fixed.global_position+Vector2(36,0)
        fixed._face_target(look_target)
        check(fixed.direction==1 and not fixed.requested_sprite_flip,kind+" still faces a clearly offset target")
        fixed.ai_clock=.9
        fixed.last_seen_position=fixed.global_position+Vector2(-36,0)
        ENGAGEMENT.investigate(fixed,.02)
        check(fixed.direction==1 and not fixed.requested_sprite_flip and fixed.last_ai_decision=="investigate",
            kind+" holds its last aim during a stationary search")
        # A stationary sentry at home can switch from recovery to return for
        # a single frame when a target on the same side crosses the leash.
        fixed.spawn_position=fixed.global_position
        for side in [-1,1]:
            look_target.position=fixed.global_position+Vector2(240*side,0)
            fixed._face_target(look_target)
            for dt in [0.0,1.0/60.0]:
                fixed._return_to_spawn(dt)
                check(fixed.direction==side and fixed.requested_sprite_flip==(side<0),
                    kind+" keeps its aim at home across the leash boundary on side "+str(side))
        fixed.free()
    check(fixed_kinds==8,"all eight shipped stationary enemies use the shared facing rule")
    minor.direction=-1
    look_target.position=minor.global_position+Vector2(8,0)
    minor._face_target(look_target)
    check(minor.direction==1,"a mobile enemy still faces a nearby offset target")
    look_target.free()

    enemy._pose_sprite("idle");enemy.animated_sprite.pause();enemy._set_enemy_animation("idle")
    check(enemy.animated_sprite.is_playing(),"stopped idle loop resumes without a state change")
    enemy._set_combat_visuals_paused(true);enemy._set_enemy_animation("idle")
    check(not enemy.animated_sprite.is_playing(),"UI pause keeps the resumed-loop guard quiet")
    enemy._set_combat_visuals_paused(false)
    check(enemy.animated_sprite.is_playing(),"closing UI resumes the previous loop")
    enemy._set_enemy_animation("walk")
    enemy._sync_walk_cadence(.1,enemy.global_position-Vector2(enemy.speed*.05,0))
    check(enemy.animated_sprite.speed_scale<.8,"slow footwork uses slower walk playback")
    enemy._sync_walk_cadence(.1,enemy.global_position-Vector2(enemy.speed*.1,0))
    check(absf(enemy.animated_sprite.speed_scale-1)<.01,"full-speed movement restores authored walk cadence")

    enemy.state="patrol"
    enemy._set_enemy_animation("walk",true)
    var slow_origin:=enemy.global_position-Vector2(enemy.speed*.015,0)
    enemy._sync_walk_cadence(.1,slow_origin)
    enemy._update_animation_motion(.1,slow_origin,"patrol")
    check(enemy.animated_sprite.speed_scale<.4,"pose feedback preserves slow grounded footwork cadence")

    check(not enemy.authored_combat_sequences.is_empty(),"merged actor retains authored combat sequences")
    if not enemy.authored_combat_sequences.is_empty():
        enemy._set_enemy_animation(String(enemy.authored_combat_sequences[0]),true)
        var authored_animation:=enemy.animated_sprite.animation
        var authored_frames:=enemy.animated_sprite.sprite_frames
        var authored_weights: Array[float]=[]
        for index in authored_frames.get_frame_count(authored_animation):
            authored_weights.append(authored_frames.get_frame_duration(authored_animation,index))
        enemy._fit_animation_duration(3.0,"windup")
        var preserved:=true
        for index in authored_weights.size():
            preserved=preserved and is_equal_approx(enemy.animated_sprite.sprite_frames.get_frame_duration(authored_animation,index),authored_weights[index])
        check(preserved,"legacy phase holds preserve authored combat frame weights")

    check(AUDIO.release_family("sunken_hammer_smith","ground",command)=="heavy","visual heavy strike gets weight even at damage one")
    check(AUDIO.release_family("bronze_moth","flight",{"type":"dive"})=="wing","dive uses wing and air material")
    check(AUDIO.release_family("moss_larva","ground",{"type":"melee"})=="claw","larva bite uses chitin articulation")
    check(AUDIO.release_family("root_hound","ground",{"type":"melee"})=="claw","root hound bite keeps its animal articulation")
    enemy.active_attack=command
    check(not enemy._active_attack_is_heavy(),"sound weight does not change lethal warning classification")
    var gameplay_rng: int=enemy.ai_rng.state
    var previous:=""
    for attempt in 24:
        enemy.heard.clear();check(enemy._play_combat_material("heavy",-8),"new material cue is installed")
        var key:=String(enemy.heard.back().key)
        check(key!=previous,"material variants avoid immediate repetition")
        previous=key
    check(enemy.ai_rng.state==gameplay_rng,"sound randomness never changes gameplay attack choices")

    enemy.heard.clear();enemy.attack_has_hit=false;enemy.state="active";target.accept=false
    enemy._try_damage_player(command)
    check(enemy.heard.is_empty(),"rejected damage produces no false impact cue")
    enemy.attack_has_hit=false;target.accept=true
    enemy._try_damage_player(command)
    check(enemy.heard.size()==1 and String(enemy.heard[0].key).begins_with("combat_impact_"),"accepted physical contact owns the impact layer")

    var manifest: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/audio/sfx/ai_combat/manifest.json"))
    check(manifest.entries.size()==30,"30 original source variants are installed")
    var hashes:={}
    for entry in manifest.entries:
        var stream:=AudioStreamOggVorbis.load_from_file(entry.path)
        check(stream!=null and stream.get_length()>.06,"native SFX decoding: "+String(entry.id))
        check(FileAccess.get_sha256(entry.path)==String(entry.sha256),"SFX hash: "+String(entry.id))
        hashes[entry.sha256]=true;stream=null
    check(hashes.size()==30,"variants are distinct source files")

    # Exercise the production voice gate, cache, stream and ownership route
    # with the runner's Dummy audio driver; no desktop/audio device is opened.
    var native:=NativeSoundEnemy.new()
    native.configure({"id":"native_combat_audio","kind":"rust_crown_guardian","hp":30},"",true)
    native.position=Vector2(300,300);stage.add_child(native);native.set_physics_process(false)
    native.active_attack=command
    native._play_attack_sfx("windup")
    native._play_attack_sfx("release")
    var native_materials:=0
    var native_warnings:=0
    for child in native.get_children():
        if not child is AudioStreamPlayer2D:continue
        if String(child.name).begins_with("Sfx_combat_"):
            native_materials+=1
            check(child.stream is AudioStreamOggVorbis and child.playing,"material cue reaches a real native Ogg voice")
            check(child.pitch_scale>=.88 and child.pitch_scale<=1.04,"native combat pitch stays within its restrained variation")
        if String(child.name).begins_with("Sfx_boss_windup_light"):native_warnings+=1
    check(native_materials==2,"preparation and release own separate native voices")
    check(native_warnings==1,"material audio retains the important warning route")
    _check_obsidian_impale_recovery(stage, target)
    enemy._cancel_attack_effects()
    preload("res://scripts/audio_retirement.gd").retire_tree(root)
    stage.queue_free();enemy=null;target=null;minor=null;native=null
    ART.frame_cache.clear();ART.textures.clear()
    preload("res://scripts/audio_director.gd")._stream_cache.clear()
    await process_frame;await process_frame
    check(await preload("res://scripts/audio_retirement.gd").drain(self),"continuity fixture retires native playback")
    print("ENEMY_COMBAT_CONTINUITY checks=%d failures=%d" % [checks,failures])
    quit(0 if failures==0 else 1)

func _check_obsidian_impale_recovery(stage: Node2D, target: Target) -> void:
    var catalogue: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/original_creature_combat.json"))
    var profile: Dictionary = catalogue.obsidian_spearman
    var spear := SoundEnemy.new()
    spear.configure({"id":"impale_recovery", "kind":"obsidian_spearman", "hp":4, "elite":true}, "", false, profile)
    spear.position = Vector2(600,300)
    stage.add_child(spear)
    spear.set_physics_process(false)
    var move: Dictionary = {}
    for command: Dictionary in spear.ai_commands:
        if command.get("id") == "obsidian_elite_impale": move = command
    check(not move.is_empty(), "real Obsidian elite profile supplies the airborne impale")
    if move.is_empty(): return
    check(is_equal_approx(float(move.windup),.70) and is_equal_approx(float(move.active),.75)
        and is_equal_approx(float(move.recover),1.0) and int(move.damage)==2 and not bool(move.blockable),
        "windup, active, full recovery and original unblockable damage stay authored")
    var player_hp := target.hp
    for dx: float in [-76.0, -20.0, 76.0]:
        spear.global_position = Vector2(600,300)
        spear.spawn_position = spear.global_position
        target.global_position = spear.global_position + Vector2(dx,40)
        spear.direction = 1
        spear.attack_direction = 1
        spear.state = "recover"
        spear.attack_recovery = true
        spear.state_timer = float(move.recover)
        spear.recovery_velocity_x = 0.0
        spear.active_attack = move
        spear._pose_sprite("recover",move)
        var first_turn := -1
        var once := true
        for frame in range(1,61):
            spear._update_recover(1.0/60.0)
            if spear.direction == -1 and spear.state == "recover" and first_turn < 0:
                first_turn = frame
            elif first_turn >= 0 and spear.state == "recover" and spear.direction != -1:
                once = false
            if frame < 60:
                once = once and spear.state == "recover" and spear.attack_direction == 1
        check(first_turn == 21 if dx < -52.0 else first_turn == -1,
            "only the distinctly crossed player gets an earlier turn after impale")
        check(once and spear.state == "patrol" and target.hp == player_hp,
            "refacing does not change attack lock, add contact, or start a new attack before frame 60")
    spear.queue_free()


func _check_beeswax_trial_hover() -> void:
    var authored: Dictionary = JSON.parse_string(
        FileAccess.get_file_as_string("res://data/demo_ch04_broken_string_greenhouse.json"))
    var foe: Dictionary = {}
    for trial: Dictionary in authored.get("optional_challenges", []):
        if trial.get("id") != "ch04_beeswax_nook_trial":
            continue
        for entry: Dictionary in trial.get("enemies", []):
            if entry.get("id") == "CH04_N2":
                foe = entry
                break
    check(foe.get("kind") == "wax_bee", "beeswax trial keeps its authored flying elite")
    if foe.is_empty():
        return
    var arena := Node2D.new()
    root.add_child(arena)
    var bee := SoundEnemy.new()
    bee.configure(foe, "", false, authored["ai_profiles"]["wax_bee"])
    bee.position = Vector2(5160.0, 2135.0)
    arena.add_child(bee)
    bee.set_physics_process(false)
    var waiting := Target.new()
    arena.add_child(waiting)
    waiting.position = bee.spawn_position + Vector2(-323.632, 186.68)
    var returned := 0
    var reversals := 0
    var x_min := bee.position.x
    var x_max := x_min
    for tick in 120:
        var prior := bee.direction
        bee._update_patrol_or_aggro(1.0/60.0, waiting)
        if prior != bee.direction:
            reversals += 1
        if bee.last_ai_decision == "return":
            returned += 1
        x_min = minf(x_min, bee.position.x)
        x_max = maxf(x_max, bee.position.x)
    check(returned == 0 and reversals <= 2, "native Beeswax waiting point does not bounce between return and patrol")
    check(x_max - x_min >= 12.0, "the unengaged elite can still patrol instead of being pinned home")
    waiting.position = bee.position + Vector2(-110, 100)
    check(bee._target_in_engage_window(waiting, 300.0) and bee._has_line_of_sight(waiting),
        "a nearby eligible target still has line of sight and attack range")
    arena.free()


func _check_vine_root_volley_wounds() -> void:
    var stage := GroundStage.new()
    root.add_child(stage)
    var enemy := SoundEnemy.new()
    enemy.configure({"id": "vine_volley", "kind": "vine_crawler", "hp": 7}, "", false)
    enemy.position = Vector2(300, 300)
    stage.add_child(enemy)
    enemy.set_physics_process(false)
    var target := Target.new()
    stage.add_child(target)
    var command: Dictionary = {}
    for attack: Dictionary in enemy.ai_commands:
        if attack.get("id") == "vine_roots":
            command = attack
        elif attack.get("id") == "vine_bite":
            check(not bool(attack.get("single_wound_per_release", false)), "vine bite does not share the eruption rule")
    if command.is_empty():
        check(false, "the production vine rootline is configured")
        stage.free()
        return
    for direction: int in [-1, 1]:
        enemy.attack_direction = direction
        var prior_count := enemy.owned_attack_effects.size()
        enemy._spawn_command_effects(command, true)
        var blasts := enemy.owned_attack_effects.slice(prior_count)
        check(blasts.size() == 3, "vine rootline keeps all three eruptions")
        if blasts.size() != 3:
            continue
        for i: int in range(3):
            check(blasts[i].effect_kind == "eruption" and is_equal_approx(blasts[i].position.x, 300.0 + direction * (i + 1) * 85.0)
                and is_equal_approx(blasts[i].arm_delay, 1.25 + i * 0.12),
                "vine rootline keeps each warning position and stagger")
        var before := target.hp
        target.accept = false
        check(not blasts[0]._apply_player_contact(target, blasts[0].position) and target.hp == before,
            "a rejected contact does not spend this cast's wound")
        target.accept = true
        check(blasts[0]._apply_player_contact(target, blasts[0].position) and target.hp == before - 1,
            "the first reachable eruption in each cast still wounds")
        check(not blasts[1]._apply_player_contact(target, blasts[1].position)
            and not blasts[2]._apply_player_contact(target, blasts[2].position) and target.hp == before - 1,
            "the two sibling eruptions cannot chain extra wounds after knockback")
    stage.free()


func _check_bloom_seed_wounds() -> void:
    var stage := GroundStage.new()
    root.add_child(stage)
    var enemy := SoundEnemy.new()
    enemy.configure({"id": "E05", "kind": "thorn_bloom_mote", "hp": 8}, "", false)
    enemy.position = Vector2(300, 200)
    enemy.attack_target = Vector2(460, 320)
    stage.add_child(enemy)
    enemy.set_physics_process(false)
    var target := Target.new()
    stage.add_child(target)
    var seeds: Dictionary = {}
    var needle: Dictionary = {}
    for attack: Dictionary in enemy.ai_commands:
        if attack.id == "bloom_seeds":
            seeds = attack
        elif attack.id == "bloom_needle":
            needle = attack
    if seeds.is_empty() or needle.is_empty():
        check(false, "the production bloom has both attacks")
        stage.free()
        return
    check(not bool(seeds.get("blockable", true)), "seed eruptions remain unblockable")
    for first: int in [0, 1]:
        var prior_count := enemy.owned_attack_effects.size()
        enemy._spawn_command_effects(seeds, true)
        var pair := enemy.owned_attack_effects.slice(prior_count)
        check(pair.size() == 2, "both seed clusters remain")
        if pair.size() != 2:
            continue
        for i: int in range(2):
            check(pair[i].effect_kind == "eruption" and is_equal_approx(pair[i].position.x, 420.0 + 80.0 * i)
                and is_equal_approx(pair[i].arm_delay, 1.4 + 0.12 * i) and is_equal_approx(pair[i].radius, 25.0),
                "each seed keeps its targeted position, radius and stagger")
        var before := target.hp
        target.accept = false
        check(not pair[first]._apply_player_contact(target, pair[first].position) and target.hp == before,
            "rejected seed contact does not spend this cast's wound")
        target.accept = true
        check(pair[first]._apply_player_contact(target, pair[first].position) and target.hp == before - 1,
            "either seed can be the first wound of a fresh cast")
        check(not pair[1 - first]._apply_player_contact(target, pair[1 - first].position) and target.hp == before - 1,
            "knockback into the sibling cluster cannot wound again")
    var count := enemy.owned_attack_effects.size()
    enemy._spawn_command_effects(needle, false)
    var shots := enemy.owned_attack_effects.slice(count)
    var hp := target.hp
    check(shots.size() == 1 and shots[0].shared_wound_receipt.is_empty()
        and shots[0]._apply_player_contact(target, shots[0].position) and target.hp == hp - 1,
        "the next needle wounds independently of the seed pair")
    stage.free()
