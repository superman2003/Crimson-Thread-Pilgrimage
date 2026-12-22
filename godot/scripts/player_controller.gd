extends CharacterBody2D

const GROUND_MOTION := preload("res://scripts/character_ground_motion.gd")
const PLAYER_SEALS := preload("res://scripts/player_seals.gd")
const PLAYER_AUDIO := preload("res://scripts/player_audio.gd")
const PLAYER_EFFECTS := preload("res://scripts/player_effects.gd")
const PLAYER_TRAVERSAL := preload("res://scripts/player_traversal.gd")
const PLAYER_ATTACK := preload("res://scripts/player_attack.gd")
const PLAYER_ANIMATION := preload("res://scripts/player_animation.gd")
const PLAYER_ABILITIES := preload("res://scripts/player_abilities.gd")
const PLAYER_SPRITES := preload("res://scripts/player_sprites.gd")
const PLAYER_DAMAGE := preload("res://scripts/player_damage.gd")
const PLAYER_INPUT_BUFFER := preload("res://scripts/player_input_buffer.gd")
const STREAM_SOURCE := preload("res://scripts/audio_stream_source.gd")

signal hp_changed(value: int)
signal player_respawned
signal energy_changed(value: int, maximum: int)
var arrival_guard_timer := 0.0
var combat_effect_generation := 0

signal ability_action(ability_id: String, origin: Vector2, direction: Vector2)
signal heal_state_changed(state: String)
## A strike met breakable terrain it did not break (no thorn downstrike).
signal gate_struck(gate: Node, point: Vector2)
signal skill_cast(skill_id: String)
## Net thread credited by an accepted, non-practice basic strike.
signal melee_thread_returned(amount: int)
## Post-acceptance observations; consumers cannot change combat outcomes.
signal combat_observed(event: Dictionary)

@export var debug_invulnerable := false
## Journey difficulty (difficulty_setting.gd): whole masks added to each hit,
## and seconds of extra safety after one. Both are 0 on the standard tier.
var difficulty_damage_bonus := 0
var difficulty_mercy := 0.0
var mercy_timer := 0.0
@export var bell_guard_unlocked := false
@export var thorn_downstrike_unlocked := false
@export var lantern_phase_unlocked := false
@export var crown_resonance_unlocked := false
@export var heal_duration := 0.85
@export var heal_amount := 1
var build_system: RefCounted = null
var selected_skill: Dictionary = {}
var build_profile: Dictionary = {}
var heal_timer := 0.0
var heal_reserved_cost := 0
var heal_voice: Node
var heal_reserved_loss_ratio := 1.0
var heal_reservation_generation := 0
var guard_timer := 0.0
var guard_cooldown := 0.0
var guard_refunded := false
var guard_initial_duration := 0.42
var resonance_cooldown := 0.0
var phase_active := false
var phase_energy_fraction := 0.0
var phase_safe_position := Vector2.ZERO
var phase_exceptions: Array[PhysicsBody2D] = []
var phase_reported_gates: Dictionary = {}
var attack_vfx_started := false
var gate_strike_paid := false
var attack_windup := 0.06
var attack_active_time := 0.22
var active_skill: Dictionary = {}
var skill_effect_started := false
var traversal_downstrike_active := false
var build_baseline: Dictionary = {}
var wall_jump_lock := 0.0
var line_stacks := 0
var line_expiry := 0.0
var bell_pressure := 0
var attack_bell_pressure_spent := 0
var bell_pressure_hit_confirmed := false
var heal_speed_timer := 0.0
var heal_stability_timer := 0.0
var status_resist_timer := 0.0
## Thread drawn from practice racks stays at the rack: leaving takes back
## whatever of it is still unspent, so racks cannot fill the meter for a fight.
var practice_energy := 0
## C04: the last cast skill lets a practice rack tell which skill hit it.
var last_skill_cast := ""
var last_skill_cast_msec := -100000
var last_skill_cast_serial := 0
var heal_reserved_practice := 0
const PRACTICE_ENERGY_RADIUS := 520.0
var crosscut_refund_paid := false
var seal_presentation: Node2D = null
var seal_recovery_shown := false
var skill_displacement_done := 0.0

func _seal_present(id: String, stage: String) -> void:
    PLAYER_SEALS.seal_present(self, id, stage)


func _seal_hit(id: String, world_position: Vector2) -> void:
    if id.is_empty():
        return
    if seal_presentation == null and ResourceLoader.exists("res://scripts/seal_presentation.gd"):
        seal_presentation = Node2D.new()
        seal_presentation.set_script(load("res://scripts/seal_presentation.gd"))
        add_child(seal_presentation)
    if seal_presentation != null:
        seal_presentation.set("muted", float(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("SFX"))) <= -70.0 if AudioServer.get_bus_index("SFX") >= 0 else false)
        seal_presentation.set("reduced_flash", not bool(_accessibility().get("flash_enabled", true)))
        seal_presentation.play_hit(id, world_position)


func _seal_mechanism_ready() -> bool:
    return PLAYER_SEALS.seal_mechanism_ready(self)

func get_seal_mechanism_snapshot() -> Dictionary:
    return PLAYER_SEALS.get_seal_mechanism_snapshot(self)

func get_seal_combat_state() -> Dictionary:
    return PLAYER_SEALS.get_seal_combat_state(self)

func _seal_tick(delta: float) -> void:
    PLAYER_SEALS.seal_tick(self, delta)

func _settle_practice_energy() -> void:
    PLAYER_SEALS.settle_practice_energy(self)

func _heal_airborne() -> bool:
    return PLAYER_SEALS.heal_airborne(self)

func _crest() -> String:
    return PLAYER_SEALS.crest(self)

func _basic_seal_hit() -> void:
    PLAYER_SEALS.basic_seal_hit(self)

func _seal_heal_completed() -> void:
    PLAYER_SEALS.seal_heal_completed(self)


const SFX := {
    "attack": "res://assets/audio/sfx/player_attack.ogg",
    "hook": "res://assets/audio/sfx/player_hook.ogg",
    "skill": "res://assets/audio/sfx/heavy_hit.ogg",
    "dash": "res://assets/audio/sfx/player_dash.ogg",
    "jump": "res://assets/audio/sfx/player_jump_air.tres",
    "wall_jump": "res://assets/audio/sfx/player_jump.ogg",
    "heal": "res://assets/audio/sfx/player_heal.ogg",
    "hurt": "res://assets/audio/sfx/player_hurt.ogg",
    # 自产 SFX 包（tools/generate_sfx_pack.py，project-generated CC0，音频规格 §4）。
    "pogo": "res://assets/audio/sfx/generated/player_pogo_bounce.ogg",
    # 可破地面被普通一击敲到：只开裂、不碎（棘线下劈才能击碎）。
    "downstrike_crack": "res://assets/audio/sfx/generated/player_downstrike_crack.ogg",
    "wall_grip_attach": "res://assets/audio/sfx/generated/player_wall_grip_attach.ogg",
    "wall_slide_loop": "res://assets/audio/sfx/generated/player_wall_slide_loop.ogg",
    "death_cocoon": "res://assets/audio/sfx/generated/player_death_cocoon.ogg",
    "respawn_weave": "res://assets/audio/sfx/generated/player_respawn_weave.ogg",
    # 普攻三采样轮换（音频规格 §4.1）；旧 attack.ogg 保留为兜底。
    "attack_v1": "res://assets/audio/sfx/generated/player_attack_01.ogg",
    "attack_v2": "res://assets/audio/sfx/generated/player_attack_02.ogg",
    "attack_v3": "res://assets/audio/sfx/generated/player_attack_03.ogg",
    # 钩索挂住/收线（asset_ready 接线）：挂住=钩击命中确认，收线=命中窗关闭回收。
    "hook_latch": "res://assets/audio/sfx/generated/player_hook_latch.ogg",
    "hook_reel": "res://assets/audio/sfx/generated/player_hook_reel.ogg",
    # 落地分档（音频规格 §4.1）：按触地前下落速度选软/硬采样。
    "land_soft": "res://assets/audio/sfx/generated/player_land_soft.ogg",
    "land_hard": "res://assets/audio/sfx/generated/player_land_hard.ogg",
    # 动作同步（S02）：二段跳、钟壳格挡、疗伤完成/打断各用自己的声音。
    "double_jump": "res://assets/audio/sfx/generated/player_double_jump_wings.ogg",
    "guard_block": "res://assets/audio/sfx/generated/player_guard_block.ogg",
    "guard_perfect": "res://assets/audio/sfx/generated/player_guard_perfect.ogg",
    "bind_tighten": "res://assets/audio/sfx/generated/player_bind_tighten.ogg",
    "bind_interrupt": "res://assets/audio/sfx/generated/player_bind_interrupt.ogg",
    # 疗伤引导循环：整段引导都在响，音高随进度上扬，完成或打断即停。
    "bind_channel": "res://assets/audio/sfx/generated/player_bind_channel.ogg",
    # 章节 beat 叠层（audio_visual_manifest chapter beats，ch2 雨铸运河 / ch4 断弦温室）：
    # 材质条件由 main_level 写入的 footstep_material 判定（copper=ch2、fiber=ch4）。
    "ch02_beat_wall_grip_drip": "res://assets/audio/sfx/generated/ch02_rain_foundry_canal_beat_01_audio.ogg",
    "ch02_beat_echo_hook": "res://assets/audio/sfx/generated/ch02_rain_foundry_canal_beat_02_audio.ogg",
    "ch04_beat_thorn_downstrike": "res://assets/audio/sfx/generated/ch04_broken_string_greenhouse_beat_01_audio.ogg",
    # 灯影相位进入（manifest ch05_beat_01 灯芯吸入声）：各区通用，此前进入相位无声。
    "phase_enter": "res://assets/audio/sfx/generated/ch05_obsidian_pilgrim_road_beat_01_audio.ogg",
    # ch3 beat `bell_guard`（manifest ch03_beat_02）：盐白书库（salt 主题）完美格挡叠钟壳回流声。
    "ch03_beat_guard_ring": "res://assets/audio/sfx/generated/ch03_saltwhite_archive_beat_02_audio.ogg"
}

## AudioDirector 声部契约（并行实现于 scripts/audio_director.gd）：脚本缺席时放行，
## 存在时每次播放前先过静态 request_voice（同 key 最小间隔/并发上限/全局声部抢占）。
const AUDIO_DIRECTOR_PATH := "res://scripts/audio_director.gd"
static var audio_director_script: GDScript = null

## 材质化脚步（音频规格 §4.2；Kenney Impact Sounds，CC0）：
## 苔=grass、铜=concrete、盐=snow、藤=wood、曜=concrete 变体（运行时降 pitch 0.82
## 得到致密石面质感）；材质由 main_level 按章节 art theme 写入 footstep_material。
const FOOTSTEP_VARIANTS := {
    "moss": [
        "res://assets/audio/sfx/kenney/impact/footstep_grass_000.ogg",
        "res://assets/audio/sfx/kenney/impact/footstep_grass_001.ogg",
        "res://assets/audio/sfx/kenney/impact/footstep_grass_002.ogg",
        "res://assets/audio/sfx/kenney/impact/footstep_grass_003.ogg",
        "res://assets/audio/sfx/kenney/impact/footstep_grass_004.ogg"
    ],
    "copper": [
        "res://assets/audio/sfx/kenney/impact/footstep_concrete_000.ogg",
        "res://assets/audio/sfx/kenney/impact/footstep_concrete_001.ogg",
        "res://assets/audio/sfx/kenney/impact/footstep_concrete_002.ogg",
        "res://assets/audio/sfx/kenney/impact/footstep_concrete_003.ogg",
        "res://assets/audio/sfx/kenney/impact/footstep_concrete_004.ogg"
    ],
    "salt": [
        "res://assets/audio/sfx/kenney/impact/footstep_snow_000.ogg",
        "res://assets/audio/sfx/kenney/impact/footstep_snow_001.ogg",
        "res://assets/audio/sfx/kenney/impact/footstep_snow_002.ogg",
        "res://assets/audio/sfx/kenney/impact/footstep_snow_003.ogg",
        "res://assets/audio/sfx/kenney/impact/footstep_snow_004.ogg"
    ],
    "fiber": [
        "res://assets/audio/sfx/kenney/impact/footstep_wood_000.ogg",
        "res://assets/audio/sfx/kenney/impact/footstep_wood_001.ogg",
        "res://assets/audio/sfx/kenney/impact/footstep_wood_002.ogg",
        "res://assets/audio/sfx/kenney/impact/footstep_wood_003.ogg",
        "res://assets/audio/sfx/kenney/impact/footstep_wood_004.ogg"
    ],
    "obsidian": [
        "res://assets/audio/sfx/kenney/impact/footstep_concrete_000.ogg",
        "res://assets/audio/sfx/kenney/impact/footstep_concrete_001.ogg",
        "res://assets/audio/sfx/kenney/impact/footstep_concrete_002.ogg",
        "res://assets/audio/sfx/kenney/impact/footstep_concrete_003.ogg",
        "res://assets/audio/sfx/kenney/impact/footstep_concrete_004.ogg"
    ],
    # 自产脚步扩充（tools 合成管线，CC0）：玻璃=温室碎晶面、wet=雨铸运河积水面。
    "glass": [
        "res://assets/audio/sfx/generated_footsteps/footstep_glass_000.ogg",
        "res://assets/audio/sfx/generated_footsteps/footstep_glass_001.ogg",
        "res://assets/audio/sfx/generated_footsteps/footstep_glass_002.ogg",
        "res://assets/audio/sfx/generated_footsteps/footstep_glass_003.ogg",
        "res://assets/audio/sfx/generated_footsteps/footstep_glass_004.ogg"
    ],
    "wet": [
        "res://assets/audio/sfx/generated_footsteps/footstep_wet_000.ogg",
        "res://assets/audio/sfx/generated_footsteps/footstep_wet_001.ogg",
        "res://assets/audio/sfx/generated_footsteps/footstep_wet_002.ogg",
        "res://assets/audio/sfx/generated_footsteps/footstep_wet_003.ogg",
        "res://assets/audio/sfx/generated_footsteps/footstep_wet_004.ogg"
    ]
}
const FOOTSTEP_BASE_PITCH := {"obsidian": 0.82}
## 静态材质重映射：工程无逐 tile surface_tag，脚步材质由 main_level 按章节主题一刀切
## 写入 footstep_material；播放端把 ch04 温室（fiber 主题）重定向到 glass、
## ch02 雨铸运河（copper 主题）重定向到 wet，主题映射表本身不动。
const FOOTSTEP_MATERIAL_REMAP := {"fiber": "glass", "copper": "wet"}
## 脚步压低音量（规格要求约 -14dB），避免盖过攻击/能力等动作音。
const FOOTSTEP_VOLUME_DB := -14.0
## 步距（像素）：跑速 285 时约 3.2 步/秒，与 10fps 四帧 run 循环观感一致。
const PLAYER_MANIFEST := "res://assets/sprites/player/thread_doll_v1/manifest.json"
# Runtime registration of the existing four idle poses, in source-texture pixels.
# Midpoint of the two opaque boot soles (y=276..281), not cape/weapon bounds.
# The source poses change their stance slightly; this removes the whole-body
# side-to-side drift without replacing the authored breathing/cape frames.
const IDLE_FOOT_CENTER_X := [186.223262, 187.667973, 186.765838, 185.263814]
var idle_foot_centers: Array = IDLE_FOOT_CENTER_X.duplicate()
var grounded_pose_foot_centers: Dictionary = {}
var pose_thread_anchors: Dictionary = {}
var use_layered_idle := false
# The gait owns the world stride; collision-resolved travel advances both the
# continuous planted-foot rig and its fallback/export pose sequence.
const RUN_GAIT := preload("res://scripts/thread_doll_run_cycle.gd")
const RUN_CYCLE_DISTANCE := RUN_GAIT.CYCLE_DISTANCE
const GROUNDED_RUN := preload("res://scripts/thread_doll_run_presentation.gd")
const RUN_RIG_MAX_SLOPE := 0.3
var grounded_run: Node2D
var use_grounded_run := false
const GROUND_TURN_DURATION := .12
var ground_turn_time := 0.0
var ground_turn_from := 1
var last_ground_direction := 0
const GROUND_MOTION_EPSILON := 1.0
const CAMERA_FOCUS := preload("res://scripts/camera_focus.gd")
var camera_focus := CAMERA_FOCUS.new()
const ROOM_CAMERA := preload("res://scripts/room_camera.gd")
var room_camera := ROOM_CAMERA.new()

const HIT_FLASH_SHADER := preload("res://shaders/hit_flash.gdshader")
const CONTACT_ART := preload("res://scripts/player_contact_art.gd")
const ABILITY_ART := preload("res://scripts/player_ability_art.gd")
const HOOK_ART := preload("res://scripts/player_hook_art.gd")
const DASH_ART := preload("res://scripts/player_dash_art.gd")
const HURT_ART := preload("res://scripts/player_hurt_art.gd")
const MOVEMENT_ART := preload("res://scripts/player_movement_art.gd")
const HEAL_ART := preload("res://scripts/player_heal_art.gd")
const GUARD_ART := preload("res://scripts/player_guard_art.gd")
const VISUAL_POLICY := preload("res://scripts/combat_visual_policy.gd")
const MELEE_FEEDBACK := preload("res://scripts/player_melee_feedback.gd")
const HAZARD_POGO := preload("res://scripts/hazard_pogo.gd")
var layered_idle: Node2D

## 绯线视觉语言色值（docs/spec/20260726160500000 §1.2）
const THREAD_T1_CORE := Color(1.0, 0.957, 0.902, 0.92)
const THREAD_T1_GLOW := Color(0.902, 0.224, 0.314, 0.55)
const THREAD_T2_CORE := Color(0.902, 0.224, 0.314, 0.88)
const THREAD_T2_GLOW := Color(1.0, 0.549, 0.478, 0.30)
const THREAD_T3_CORE := Color(0.949, 0.757, 0.306, 0.92)
const THREAD_T3_GLOW := Color(0.902, 0.224, 0.314, 0.35)

@export var speed: float = 285.0
@export var jump_velocity: float = -710.0
@export var gravity: float = GROUND_MOTION.GRAVITY
@export var apex_velocity_threshold: float = 120.0
@export var apex_gravity_mult: float = 0.55
@export var fall_gravity_mult: float = 1.25
@export var apex_air_accel_mult: float = 1.12
@export var dash_speed: float = 780.0
@export var coyote_time: float = 0.12
@export var wall_coyote_time: float = 0.09
@export var jump_buffer_time: float = 0.12
## One pending combat command; seconds of simulation time, independent of FPS.
@export_range(0.0, 0.25, 0.01) var action_buffer_time: float = 0.10
@export var jump_cut_multiplier: float = 0.48
@export var dash_time: float = 0.16
@export var dash_cooldown_time: float = 0.48
## When false the dash input is ignored; unlocked by the thread_dash pickup
## in ability-gated chapters (main_level syncs this from inventory state).
@export var dash_unlocked: bool = true
## When false wall-grip is inert (behaviour identical to pre-ch2 builds);
## unlocked by the silk_wall_grip pickup (main_level syncs from inventory).
@export var wall_grip_unlocked: bool = false
## Inventory IDs: double_thread_jump and echo_hook. main_level owns unlock state.
@export var double_jump_unlocked: bool = false
@export var double_jump_velocity: float = -650.0
@export var thread_grapple_unlocked: bool = false
@export var grapple_range: float = 430.0
@export var grapple_speed: float = 1000.0
@export var grapple_timeout: float = 0.60
@export var wall_slide_max_speed: float = 90.0
@export var wall_jump_horizontal: float = 420.0
@export var wall_jump_vertical: float = -640.0
@export var attack_lunge: float = 92.0
@export var downslash_bounce_velocity: float = -620.0
@export var enemy_contact_guard_time: float = 0.22
@export var max_hp: int = 5
@export var max_energy: int = 100
@export var skill_energy_cost: int = 30
@export var heal_energy_cost: int = 60
@export var energy_per_hit: int = 15
@export var energy_on_damage: int = 10

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var attack_hitbox: Area2D = $AttackHitbox
@onready var attack_shape: CollisionShape2D = $AttackHitbox/CollisionShape2D

var hp: int = max_hp
var energy: int = 0
var facing: int = 1
var spawn_position: Vector2
var coyote_timer: float = 0.0
var jump_buffer_timer: float = 0.0
var buffered_action: StringName = &""
var action_buffer_timer := 0.0
var buffered_direction := Vector2.ZERO
var dash_timer: float = 0.0
var dash_cooldown: float = 0.0
var land_timer: float = 0.0
var attack_timer: float = 0.0
## C01: jump/dash may cut a nail swing's or hook throw's recovery, but the rest
## of that recovery is still owed before the next strike (attack, hook throw, art).
var attack_cancel_lock := 0.0
## Diagnostic: swings whose recovery was cut by a jump or dash.
var recovery_cancel_count := 0
var hurt_timer: float = 0.0
var guard_contact_grace := false
var guard_grace_cancelable := false
var _damage_drift_direction := 0.0
var _damage_drift_time := 0.0
var _damage_drift_frame := -10
const DAMAGE_DRIFT_TAIL := 0.12
var death_timer: float = 0.0
# Presentation only: do not add a gameplay lock or change the 0.9-second death.
const DEATH_FADE_SECONDS := 0.16
const RESPAWN_REVEAL_SECONDS := 0.18
var respawn_reveal_timer := 0.0
var skill_cooldown: float = 0.0
var heal_cooldown: float = 0.0
var attack_duration: float = 0.34
var current_attack: StringName = &"attack_1"
var attack_damage: int = 1
var attack_range: float = 82.0
var attack_height: float = 72.0
var attack_forward_offset: float = 48.0
var current_attack_direction: Vector2 = Vector2.RIGHT
# Chosen once when a horizontal ground slash starts at running speed, so the
# legs keep striding instead of switching drawings mid-swing.
var run_attack_pose := false
const RUN_ATTACK_MIN_SPEED_RATIO := 0.5
# Up/down slashes keep the drawing family (ground or air) they started with;
# the upward slash's small hop must not swap poses mid-swing.
var attack_started_grounded := true
var enemy_contact_guard_timer: float = 0.0
## Seconds a spike bounce keeps hazard contact from dealing damage.
var hazard_pogo_guard_timer: float = 0.0
var hit_targets: Dictionary = {}
var attack_started_as_basic := false
var confirmed_basic_wound := false
var attack_hit_confirmed := false
var attack_pogo_paid := false
const SWIFT_STEP_SPEED_MULT := 1.22
const HOLD_SPRINT_SPEED_MULT := 1.28
const SPRINT_SKID_WINDOW := 0.14
const SKID_BACKFLIP_SPEED_MULT := 1.18
const SWIFT_STEP_LEAN_DEG := 7.5
const LEDGE_MANTLE_DURATION := 0.095
const COMBO_WINDOW_TIME := 0.45
const EARLY_HURT_RECOVERY_TIME := 0.15
var swift_stepping: bool = false
var swift_step_air_grace: float = 0.0
var swift_step_release_grace: float = 0.0
var swift_jump_active: bool = false
var swift_jump_dir: int = 1
var hold_sprinting: bool = false
var hold_sprint_dir: int = 1
var hold_sprint_air_grace: float = 0.0
var hold_sprint_release_grace: float = 0.0
var sprint_skid_timer: float = 0.0
var sprint_skid_dir: int = 0
var skid_backflip_active: bool = false
var dash_started_grounded: bool = false
var jumped_this_frame: bool = false
var ledge_mantle_timer: float = 0.0
var ledge_mantle_cooldown: float = 0.0
var ledge_mantle_start: Vector2 = Vector2.ZERO
var ledge_mantle_target: Vector2 = Vector2.ZERO
var ledge_mantle_dir: int = 1
var ledge_mantle_entry_vx: float = 0.0
var mantle_air_armed: bool = false
var min_air_feet_y: float = INF
var mantle_count: int = 0
var vault_hop_count: int = 0
var combo_step: int = 0
var combo_window_timer: float = 0.0
var last_attack_pitch_mult: float = 1.0
var attack_primary_feedback_paid := false
var attack_kill_feedback_paid := false
var feel: Node = null
var flash_material: ShaderMaterial = null
var self_flash_timer: float = 0.0
var sprite_base_scale: Vector2 = Vector2.ONE
var sprite_base_position: Vector2 = Vector2.ZERO
var sprite_base_initialized: bool = false
var pogo_squash_tween: Tween = null
var land_squash_timer: float = 0.0
var land_squash_duration: float = 0.0
var land_squash_peak: Vector2 = Vector2.ONE
var land_squash_rebound: bool = false
var land_squash_tier: int = 0
var land_duration: float = 0.14
var run_body_lean: float = 0.0
var skid_dust_cooldown: float = 0.0
var jump_apex_eligible: bool = false
var wall_coyote_timer: float = 0.0
var wall_coyote_dir: int = 0
var pogo_chain: int = 0
var dash_ghost_tick: int = 0
var dash_start_position: Vector2 = Vector2.ZERO
var was_dashing: bool = false
var wall_sliding: bool = false
var was_wall_sliding: bool = false
var air_jump_available: bool = true
var grapple_anchor: Node2D = null
var grapple_is_combat_harpoon: bool = false
var grapple_timer: float = 0.0
var grapple_pull_dir: Vector2 = Vector2.ZERO
var grapple_recovery_timer := 0.0
const GRAPPLE_RECOVERY_TIME := 0.10
var grapple_line: Line2D = null
var wall_slide_audio: AudioStreamPlayer2D = null
## Heal channel loop (bind_channel): the whole channel is voiced, whatever the
## seal's heal time, and the pitch rises with its progress.
var bind_channel_audio: AudioStreamPlayer2D
const BIND_CHANNEL_PITCH := Vector2(0.92, 1.12)
## 由 main_level 按章节 art theme 写入（moss/copper/salt/fiber/obsidian）。
var footstep_material: String = "moss"
## Foot contacts crossed by the run cycle since the last footstep update.
var footstep_contacts := 0
var ground_motion_x := 0.0
var ground_motion_speed := 0.0
var run_cycle_phase := 0.0
## 普攻三采样顺序轮换游标。
var attack_sample_index: int = 0
## 钩索挂住/收线一次性标记（每次挥钩在 _start_attack 重置）。
var hook_latch_played: bool = false
var hook_reel_played: bool = false
## UI 输入闸（共享契约）：main_level 在任一 overlay（背包/地图/对话/设置）开合时
## 用 player.set("ui_input_locked", opened) 同步；为 true 时忽略 move_left/right
## 与 aim_up/down，不影响 Esc/UI 键与既有暂停逻辑。
var ui_input_locked: bool = false:
    set(value):
        var was_locked := ui_input_locked
        ui_input_locked = value
        if value:
            _clear_action_buffer()
            jump_buffer_timer = 0.0
            camera_focus.clear_look()
            PLAYER_ABILITIES.set_heal_audio_paused(self, true)
        elif was_locked:
            PLAYER_ABILITIES.set_heal_audio_paused(self, false)
            if phase_active:
                ABILITY_ART.phase_enter(self)
var snare_timer := 0.0

func apply_snare(seconds: float) -> void:
    snare_timer=maxf(snare_timer, seconds * (float(build_profile.get("status_buildup_mult", 1.0)) if status_resist_timer > 0.0 else 1.0))


func _ready() -> void:
    add_to_group("player")
    spawn_position = global_position
    _ensure_input_actions()
    PLAYER_SPRITES.load_sprite_frames(self)
    sprite_base_scale = sprite.scale
    sprite_base_position = sprite.position
    sprite_base_initialized = true
    sprite.frame_changed.connect(_sync_sprite_pose_anchor)
    sprite.animation_changed.connect(_sync_sprite_pose_anchor)
    _sync_sprite_pose_anchor()
    attack_shape.disabled = true
    _sync_attack_hitbox()
    feel = get_node_or_null("/root/FeelKit")
    flash_material = ShaderMaterial.new()
    flash_material.shader = HIT_FLASH_SHADER
    sprite.material = flash_material
    if use_grounded_run:
        grounded_run = GROUNDED_RUN.new()
        if not grounded_run.attach(sprite):
            grounded_run.free()
            grounded_run = null
    build_baseline = {"max_hp": max_hp, "max_energy": max_energy, "speed": speed,
        "energy_per_hit": energy_per_hit, "heal_energy_cost": heal_energy_cost,
        "heal_amount": heal_amount, "heal_duration": heal_duration}
    phase_safe_position = global_position
    GROUND_MOTION.configure_floor(self)
    hp_changed.emit(hp)
    energy_changed.emit(energy, max_energy)
    call_deferred("_ensure_silk_ribbon_attached")


func _ensure_silk_ribbon_attached() -> void:
    if not is_inside_tree() or is_queued_for_deletion():
        return
    if ResourceLoader.exists("res://scripts/player_silk_ribbon.gd"):
        var ribbon_script: Variant = load("res://scripts/player_silk_ribbon.gd")
        if ribbon_script != null and ribbon_script.has_method("ensure_attached"):
            ribbon_script.ensure_attached(self)


func _physics_process(delta: float) -> void:
    # A newly acquired critical rock body needs one server synchronization.
    # Hold movement/actions for that step; preserve velocity/resources/cooldowns.
    if get_parent().has_method("_world_collision_ready") and not get_parent()._world_collision_ready():
        return
    if ui_input_locked:
        _tick_ui_locked_state()
        return
    _tick_status_and_cooldown_timers(delta)
    if death_timer > 0.0:
        _step_death_state(delta)
        return
    jumped_this_frame = false
    var was_on_floor := is_on_floor()
    _tick_movement_timers_and_gravity(delta)
    var input_axis := _move_axis()
    _sample_action_input(delta)
    var new_jump := Input.is_action_just_pressed("jump") or jump_buffer_timer > 0.0
    _update_wall_slide_and_jumps(input_axis, delta)
    _step_combat_and_horizontal_motion(delta, input_axis)
    _finish_physics_frame(delta, input_axis, was_on_floor)
    _record_damage_drift(delta, input_axis, new_jump)


func start_damage_knockback_drift(direction: float) -> void:
    _damage_drift_direction = signf(direction)
    _damage_drift_time = DAMAGE_DRIFT_TAIL
    _damage_drift_frame = -10


func clear_damage_knockback_drift() -> void:
    _damage_drift_direction = 0.0
    _damage_drift_time = 0.0
    _damage_drift_frame = -10


func has_damage_knockback_drift() -> bool:
    # The room visit can run before this body's next physics tick.
    return Engine.get_physics_frames() - _damage_drift_frame <= 1


func _record_damage_drift(delta: float, input_axis: float, new_jump: bool) -> void:
    if _damage_drift_time <= 0.0 or hurt_timer > 0.0:
        return
    if not is_zero_approx(input_axis) or new_jump or dash_timer > 0.0 or grapple_timer > 0.0 or attack_timer > 0.0 or guard_timer > 0.0 or heal_timer > 0.0:
        clear_damage_knockback_drift()
        return
    _damage_drift_time = maxf(0.0, _damage_drift_time - delta)
    if _damage_drift_direction * velocity.x <= 0.0 or _damage_drift_direction * get_position_delta().x <= 0.01:
        _damage_drift_time = 0.0
        return
    _damage_drift_frame = Engine.get_physics_frames()


func _tick_ui_locked_state() -> void:
    ground_turn_time = 0.0
    last_ground_direction = 0
    wall_sliding = false
    ledge_mantle_timer = 0.0
    swift_stepping = false
    swift_jump_active = false
    hold_sprinting = false
    hold_sprint_air_grace = 0.0
    hold_sprint_release_grace = 0.0
    sprint_skid_timer = 0.0
    sprint_skid_dir = 0
    skid_backflip_active = false
    _update_wall_slide_audio()
    PLAYER_ABILITIES.set_heal_audio_paused(self, true)
    if flash_material != null and not bool(_accessibility().get("flash_enabled", true)):
        flash_material.set_shader_parameter("flash_amount", 0.0)


func _tick_status_and_cooldown_timers(delta: float) -> void:
    PLAYER_DAMAGE.update_respawn_reveal(self, delta)
    arrival_guard_timer = maxf(0.0, arrival_guard_timer - delta)
    if build_system != null and build_system.has_method("tick"):
        build_system.tick(delta)
    guard_timer = maxf(0.0, guard_timer - delta)
    guard_cooldown = maxf(0.0, guard_cooldown - delta)
    resonance_cooldown = maxf(0.0, resonance_cooldown - delta)
    wall_jump_lock = maxf(0.0, wall_jump_lock - delta)
    _update_phase(delta)
    _seal_tick(delta)
    _update_heal(delta)
    snare_timer = maxf(0, snare_timer - delta)
    if dash_timer > 0:
        snare_timer = 0


func _step_death_state(delta: float) -> void:
    _clear_action_buffer()
    wall_sliding = false
    ledge_mantle_timer = 0.0
    swift_stepping = false
    swift_jump_active = false
    hold_sprinting = false
    hold_sprint_air_grace = 0.0
    hold_sprint_release_grace = 0.0
    sprint_skid_timer = 0.0
    sprint_skid_dir = 0
    skid_backflip_active = false
    _update_wall_slide_audio()
    death_timer -= delta
    if death_timer <= 0.0:
        _hard_respawn()
        return
    _set_death_visibility(death_timer / DEATH_FADE_SECONDS)
    # A finished non-loop death must hold its terminal pose, not restart
    # whenever _play sees is_playing() == false during the remaining hold.
    if sprite.animation != &"death":
        _play(&"death")


func _just_resumed_from_pause() -> bool:
    var node: Node = get_parent()
    while node != null:
        if node.has_meta("pause_resume_physics_frame"):
            return int(node.get_meta("pause_resume_physics_frame", -1)) == Engine.get_physics_frames()
        node = node.get_parent()
    return false


func _is_in_jump_apex() -> bool:
    if not jump_apex_eligible:
        return false
    if is_on_floor() or grapple_timer > 0.0 or dash_timer > 0.0 or heal_timer > 0.0 or hurt_timer > 0.0 or wall_sliding or traversal_downstrike_active:
        return false
    return velocity.y > -25.0 and velocity.y < apex_velocity_threshold


func _tick_movement_timers_and_gravity(delta: float) -> void:
    if hurt_timer > 0.0:
        hurt_timer = maxf(0.0, hurt_timer - delta)
    if hurt_timer <= 0.0:
        guard_contact_grace = false
        guard_grace_cancelable = false
    if mercy_timer > 0.0:
        mercy_timer -= delta
    if self_flash_timer > 0.0:
        self_flash_timer -= delta
        if flash_material != null:
            flash_material.set_shader_parameter("flash_amount", 1.0 if self_flash_timer > 0.017 and bool(_accessibility().get("flash_enabled", true)) else 0.0)
    if not _just_resumed_from_pause() and Input.is_action_just_pressed("jump"):
        jump_buffer_timer = jump_buffer_time
    else:
        jump_buffer_timer = maxf(0.0, jump_buffer_timer - delta)
    if is_on_floor():
        air_jump_available = true
        coyote_timer = coyote_time
        if dash_timer <= 0.0:
            mantle_air_armed = false
            min_air_feet_y = global_position.y
        jump_apex_eligible = false
        wall_coyote_timer = 0.0
        wall_coyote_dir = 0
    else:
        min_air_feet_y = minf(min_air_feet_y, global_position.y)
        coyote_timer = maxf(0.0, coyote_timer - delta)
        if velocity.y >= apex_velocity_threshold or wall_sliding or traversal_downstrike_active or dash_timer > 0.0 or grapple_timer > 0.0 or ledge_mantle_timer > 0.0 or heal_timer > 0.0 or hurt_timer > 0.0:
            jump_apex_eligible = false
        if wall_grip_unlocked and dash_timer <= 0.0 and grapple_timer <= 0.0 and ledge_mantle_timer <= 0.0 and hurt_timer <= 0.0:
            if is_on_wall():
                if PLAYER_TRAVERSAL.can_grip_current_wall(self):
                    wall_coyote_timer = wall_coyote_time
                    wall_coyote_dir = signi(-get_wall_normal().x)
                else:
                    wall_coyote_timer = 0.0
                    wall_coyote_dir = 0
            else:
                wall_coyote_timer = maxf(0.0, wall_coyote_timer - delta)
                if wall_coyote_timer <= 0.0:
                    wall_coyote_dir = 0
        else:
            wall_coyote_timer = 0.0
            wall_coyote_dir = 0
        if grapple_timer <= 0.0 and ledge_mantle_timer <= 0.0:
            if heal_timer > 0.0 and _heal_airborne():
                velocity.y = clampf(maxf(0.0, velocity.y) + gravity * 0.05 * delta, 0.0, 36.0)
            elif _is_in_jump_apex():
                velocity.y += gravity * apex_gravity_mult * delta
            elif velocity.y > 260.0 and not wall_sliding and not traversal_downstrike_active:
                var fall_blend := smoothstep(260.0, 420.0, velocity.y)
                velocity.y += gravity * lerpf(1.0, fall_gravity_mult, fall_blend) * delta
            else:
                velocity.y += gravity * delta
    dash_cooldown = maxf(0.0, dash_cooldown - delta)
    ledge_mantle_cooldown = maxf(0.0, ledge_mantle_cooldown - delta)
    swift_step_air_grace = maxf(0.0, swift_step_air_grace - delta)
    hold_sprint_air_grace = maxf(0.0, hold_sprint_air_grace - delta)
    sprint_skid_timer = maxf(0.0, sprint_skid_timer - delta)
    if sprint_skid_timer <= 0.0:
        sprint_skid_dir = 0
    combo_window_timer = maxf(0.0, combo_window_timer - delta)
    if combo_window_timer <= 0.0 and attack_timer <= 0.0:
        combo_step = 0
    if hurt_timer > EARLY_HURT_RECOVERY_TIME or death_timer > 0.0 or snare_timer > 0.0 or phase_active or grapple_timer > 0.0 or heal_timer > 0.0 or guard_timer > 0.0 or not active_skill.is_empty() or not dash_unlocked:
        swift_stepping = false
        hold_sprinting = false
        hold_sprint_air_grace = 0.0
        hold_sprint_release_grace = 0.0
        sprint_skid_timer = 0.0
        sprint_skid_dir = 0
        if hurt_timer > EARLY_HURT_RECOVERY_TIME or death_timer > 0.0 or snare_timer > 0.0 or grapple_timer > 0.0:
            swift_jump_active = false
            skid_backflip_active = false
    land_timer = maxf(0.0, land_timer - delta)
    if land_squash_timer > 0.0:
        land_squash_timer = maxf(0.0, land_squash_timer - delta)
        if not is_on_floor() or hurt_timer > 0.0 or death_timer > 0.0:
            land_squash_timer = 0.0
    skid_dust_cooldown = maxf(0.0, skid_dust_cooldown - delta)
    grapple_recovery_timer = maxf(0.0, grapple_recovery_timer - delta)
    skill_cooldown = maxf(0.0, skill_cooldown - delta)
    attack_cancel_lock = maxf(0.0, attack_cancel_lock - delta)
    heal_cooldown = maxf(0.0, heal_cooldown - delta)
    enemy_contact_guard_timer = maxf(0.0, enemy_contact_guard_timer - delta)
    hazard_pogo_guard_timer = maxf(0.0, hazard_pogo_guard_timer - delta)


func _update_wall_slide_and_jumps(input_axis: float, delta: float = 1.0 / 60.0) -> void:
    # The global signi takes an integer and truncates partial stick input.
    var axis_dir := int(signf(input_axis))
    if ledge_mantle_timer > 0.0:
        return
    if hold_sprinting and is_on_floor() and dash_unlocked and absf(input_axis) > 0.1 and axis_dir == -hold_sprint_dir:
        sprint_skid_dir = -hold_sprint_dir
        sprint_skid_timer = SPRINT_SKID_WINDOW
        hold_sprinting = false
        hold_sprint_release_grace = 0.0
        swift_stepping = false
        swift_step_release_grace = 0.0
        if skid_dust_cooldown <= 0.0:
            skid_dust_cooldown = 0.18
            MOVEMENT_ART.skid_dust(self, hold_sprint_dir)
    elif sprint_skid_timer > 0.0:
        if not is_on_floor() or (absf(input_axis) > 0.1 and axis_dir != sprint_skid_dir):
            sprint_skid_timer = 0.0
            sprint_skid_dir = 0
    if input_axis != 0.0 and dash_timer <= 0.0 and heal_timer <= 0.0 and guard_timer <= 0.0:
        if attack_timer > 0.0 and _attack_recovery_cancelable() and buffered_action == &"" and axis_dir != facing:
            PLAYER_INPUT_BUFFER.cancel_attack_recovery(self)
        if attack_timer <= 0.0:
            facing = axis_dir
            sprite.flip_h = facing < 0
            _sync_attack_hitbox()

    # silk_wall_grip (ch2 能力)：解锁后贴墙减速下滑；未解锁时行为与旧版完全一致。
    wall_sliding = false
    if wall_grip_unlocked and not is_on_floor() and is_on_wall() and PLAYER_TRAVERSAL.can_grip_current_wall(self) and dash_timer <= 0.0 and grapple_timer <= 0.0 and heal_timer <= 0.0 and velocity.y > 0.0:
        var slide_wall_dir := signi(-get_wall_normal().x)
        if input_axis != 0.0 and axis_dir == slide_wall_dir:
            wall_sliding = true
            swift_stepping = false
            swift_jump_active = false
            hold_sprinting = false
            skid_backflip_active = false
            sprint_skid_timer = 0.0
            sprint_skid_dir = 0
            if not was_wall_sliding:
                ability_action.emit("silk_wall_grip", global_position, Vector2(slide_wall_dir, 0))
            velocity.y = minf(velocity.y, wall_slide_max_speed)

    # A fresh jump cancels the pull; holding the original jump never spends the air jump.
    if grapple_timer > 0.0 and Input.is_action_just_pressed("jump"):
        _stop_grapple()
    if Input.is_action_just_pressed("jump"):
        grapple_recovery_timer = 0.0
    var recovery_open := attack_timer <= 0.0 or _attack_recovery_cancelable() or (attack_pogo_paid and active_skill.is_empty())
    var jump_hurt_open := hurt_timer <= 0.0 or (hurt_timer <= EARLY_HURT_RECOVERY_TIME and not guard_contact_grace) or (guard_contact_grace and guard_grace_cancelable)
    var air_jump_requested := jump_buffer_timer > 0.0 or (not _just_resumed_from_pause() and Input.is_action_just_pressed("jump"))
    var on_grippable_wall := is_on_wall() and PLAYER_TRAVERSAL.can_grip_current_wall(self)
    var can_wall_coyote := not is_on_wall() and wall_coyote_timer > 0.0 and wall_coyote_dir != 0
    var step_dt := clampf(delta, 1.0 / 240.0, 1.0 / 20.0) if is_finite(delta) and delta > 0.0 else 1.0 / 60.0
    var dash_jump_open := dash_timer <= 0.0 or (dash_started_grounded and is_on_floor() and dash_timer <= 0.05)
    if jump_buffer_timer > 0.0 and coyote_timer > 0.0 and dash_jump_open and heal_timer <= 0.0 and guard_timer <= 0.0 and recovery_open and jump_hurt_open:
        _release_guard_contact_grace()
        PLAYER_INPUT_BUFFER.cancel_attack_recovery(self)
        var from_dash_jump := dash_timer > 0.0
        if from_dash_jump:
            dash_timer = 0.0
            was_dashing = false
            dash_started_grounded = false
            _spawn_dash_trail()
        var is_skid_backflip := sprint_skid_timer > 0.0 and sprint_skid_dir != 0 and not from_dash_jump
        if is_skid_backflip:
            var backflip_dir := sprint_skid_dir
            sprint_skid_timer = 0.0
            sprint_skid_dir = 0
            hold_sprinting = false
            hold_sprint_release_grace = 0.0
            swift_stepping = false
            swift_jump_active = true
            skid_backflip_active = true
            swift_jump_dir = backflip_dir
            facing = backflip_dir
            sprite.flip_h = facing < 0
            _sync_attack_hitbox()
            var move_mult := 0.58 if snare_timer > 0.0 else 1.0
            velocity.x = float(backflip_dir) * speed * SKID_BACKFLIP_SPEED_MULT * move_mult
            velocity.y = maxf(jump_velocity, jump_velocity + 0.5 * gravity * (step_dt - 1.0 / 60.0))
        elif hold_sprinting or swift_stepping or from_dash_jump:
            var keep_sprint_jump := hold_sprinting and not _just_resumed_from_pause() and Input.is_action_pressed("dash")
            hold_sprinting = false
            hold_sprint_release_grace = 0.0
            swift_stepping = false
            swift_jump_active = true
            skid_backflip_active = false
            swift_jump_dir = facing
            var move_mult := 0.58 if snare_timer > 0.0 else 1.0
            var jump_speed_mult := HOLD_SPRINT_SPEED_MULT if keep_sprint_jump else SWIFT_STEP_SPEED_MULT
            velocity.x = float(swift_jump_dir) * maxf(absf(velocity.x), speed * jump_speed_mult * move_mult)
            velocity.y = jump_velocity + 0.5 * gravity * (step_dt - 1.0 / 60.0)
        else:
            skid_backflip_active = false
            velocity.y = jump_velocity + 0.5 * gravity * (step_dt - 1.0 / 60.0)
        jumped_this_frame = true
        mantle_air_armed = true
        min_air_feet_y = global_position.y
        coyote_timer = 0.0
        jump_buffer_timer = 0.0
        jump_apex_eligible = true
        land_squash_timer = 0.0
        _play(&"jump_start", is_skid_backflip)
        _play_sfx("jump", -6.0, 1.06 if is_skid_backflip else 1.0)
    elif jump_buffer_timer > 0.0 and dash_timer <= 0.0 and wall_grip_unlocked and not is_on_floor() and (on_grippable_wall or can_wall_coyote) and heal_timer <= 0.0 and recovery_open and jump_hurt_open:
        # 蹬墙跳：离墙水平 420 / 垂直 -640，播 wall_slide 帧。
        _release_guard_contact_grace()
        PLAYER_INPUT_BUFFER.cancel_attack_recovery(self)
        var jump_wall_dir := signi(-get_wall_normal().x) if on_grippable_wall else wall_coyote_dir
        wall_jump_lock = 0.16
        wall_coyote_timer = 0.0
        wall_coyote_dir = 0
        jump_apex_eligible = true
        land_squash_timer = 0.0
        ability_action.emit("silk_wall_grip", global_position, Vector2(-jump_wall_dir, -1))
        velocity.x = -float(jump_wall_dir) * wall_jump_horizontal
        velocity.y = wall_jump_vertical
        facing = -jump_wall_dir
        sprite.flip_h = facing < 0
        _sync_attack_hitbox()
        jump_buffer_timer = 0.0
        coyote_timer = 0.0
        wall_sliding = false
        swift_stepping = false
        swift_jump_active = false
        hold_sprinting = false
        skid_backflip_active = false
        sprint_skid_timer = 0.0
        sprint_skid_dir = 0
        jumped_this_frame = true
        mantle_air_armed = true
        min_air_feet_y = global_position.y
        _play(&"wall_slide")
        _play_sfx("wall_jump", -6.0, 1.0, "player_jump")
        MOVEMENT_ART.wall_jump(self, jump_wall_dir)
    elif air_jump_requested and double_jump_unlocked and air_jump_available and not is_on_floor() and dash_timer <= 0.0 and heal_timer <= 0.0 and guard_timer <= 0.0 and recovery_open and jump_hurt_open:
        _release_guard_contact_grace()
        PLAYER_INPUT_BUFFER.cancel_attack_recovery(self)
        ability_action.emit("double_thread_jump", global_position, Vector2.UP)
        air_jump_available = false
        velocity.y = double_jump_velocity
        jump_buffer_timer = 0.0
        coyote_timer = 0.0
        wall_sliding = false
        jumped_this_frame = true
        mantle_air_armed = true
        min_air_feet_y = global_position.y
        jump_apex_eligible = true
        land_squash_timer = 0.0
        _play(&"jump_start")
        _play_sfx("double_jump", -6.0)
        MOVEMENT_ART.double_jump(self)

    if Input.is_action_just_released("jump") and velocity.y < 0.0:
        if velocity.y <= -25.0:
            jump_apex_eligible = false
        velocity.y *= jump_cut_multiplier


func _step_combat_and_horizontal_motion(delta: float, input_axis: float) -> void:
    var axis_dir := int(signf(input_axis))
    if ledge_mantle_timer > 0.0:
        PLAYER_TRAVERSAL.update_ledge_mantle(self, delta, input_axis)
        return
    PLAYER_INPUT_BUFFER.consume_action_input(self, &"dash")
    PLAYER_INPUT_BUFFER.consume_action_input(self, &"bell_guard")

    if Input.is_action_just_pressed("crown_resonance"):
        _try_resonance()
    if PLAYER_INPUT_BUFFER.just_pressed_for_gameplay(self, &"heal"):
        _try_heal()

    if PLAYER_INPUT_BUFFER.consume_action_input(self, &"attack") or PLAYER_INPUT_BUFFER.consume_action_input(self, &"hook") \
        or PLAYER_INPUT_BUFFER.consume_action_input(self, &"skill_1"):
        pass
    elif Input.is_action_just_pressed("skill_1") and _can_start_action(false, false, true) and attack_cancel_lock <= 0.0:
        _try_skill_burst()

    if not is_on_floor() and grapple_timer <= 0.0 and heal_timer <= 0.0 and guard_timer <= 0.0:
        if PLAYER_TRAVERSAL.try_ledge_mantle(self, input_axis):
            return

    var dash_held := not _just_resumed_from_pause() and Input.is_action_pressed("dash")
    if is_on_floor() and hold_sprint_air_grace > 0.0 and dash_unlocked and dash_held and absf(input_axis) > 0.1 and axis_dir == facing:
        hold_sprinting = true
        hold_sprint_dir = facing
        hold_sprint_air_grace = 0.0
        hold_sprint_release_grace = 0.06
    if is_on_floor() and swift_step_air_grace > 0.0 and dash_unlocked and absf(input_axis) > 0.1 and axis_dir == facing:
        swift_stepping = true
        swift_step_air_grace = 0.0
        swift_step_release_grace = 0.06
    if hold_sprinting:
        if not is_on_floor() or not dash_unlocked or not dash_held or (is_on_wall() and absf(velocity.x) < 10.0):
            hold_sprinting = false
            hold_sprint_release_grace = 0.0
        elif absf(input_axis) <= 0.1:
            hold_sprint_release_grace -= delta
            if hold_sprint_release_grace <= 0.0 or attack_timer > 0.0:
                hold_sprinting = false
        elif axis_dir != hold_sprint_dir:
            sprint_skid_dir = -hold_sprint_dir
            sprint_skid_timer = SPRINT_SKID_WINDOW
            hold_sprinting = false
            hold_sprint_release_grace = 0.0
            swift_stepping = false
            swift_step_release_grace = 0.0
        else:
            hold_sprint_release_grace = 0.06
            swift_stepping = true
            swift_step_release_grace = 0.06
    if swift_stepping:
        if not is_on_floor() or input_axis * float(facing) < -0.1 or (is_on_wall() and absf(velocity.x) < 10.0):
            swift_stepping = false
        elif absf(input_axis) <= 0.1:
            swift_step_release_grace -= delta
            if swift_step_release_grace <= 0.0 or attack_timer > 0.0:
                swift_stepping = false
        else:
            swift_step_release_grace = 0.06
    if swift_jump_active and input_axis * float(swift_jump_dir) < -0.1:
        swift_jump_active = false
        skid_backflip_active = false

    var motion_hurt_clear := hurt_timer <= 0.0 or (hurt_timer <= EARLY_HURT_RECOVERY_TIME and not guard_contact_grace and absf(input_axis) > 0.1) or (guard_contact_grace and guard_grace_cancelable)
    was_dashing = false
    if heal_timer > 0.0 or (guard_timer > 0.0 and wall_jump_lock <= 0.0):
        velocity.x = move_toward(velocity.x, 0.0, speed * 12.0 * delta)
    elif grapple_timer > 0.0:
        _update_grapple(delta)
    elif dash_timer > 0.0:
        was_dashing = true
        dash_timer -= delta
        velocity.x = dash_speed * facing
        velocity.y = 0.0
        if dash_ghost_tick % 2 == 0:
            _spawn_dash_ghost()
        dash_ghost_tick += 1
        if dash_timer <= 0.0:
            _spawn_dash_trail()
    elif attack_timer <= 0.0 and motion_hurt_clear:
        var move_mult := (1.12 if heal_speed_timer > 0.0 and is_on_floor() else 1.0) * (0.58 if snare_timer > 0.0 else 1.0)
        if not (skid_backflip_active and jumped_this_frame):
            if is_on_floor() and hold_sprinting:
                move_mult = minf(move_mult * HOLD_SPRINT_SPEED_MULT, 1.35)
            elif is_on_floor() and swift_stepping:
                move_mult = minf(move_mult * SWIFT_STEP_SPEED_MULT, 1.30)
            elif not is_on_floor() and swift_jump_active and absf(input_axis) > 0.1 and axis_dir == swift_jump_dir:
                move_mult *= SKID_BACKFLIP_SPEED_MULT if skid_backflip_active else SWIFT_STEP_SPEED_MULT
            if wall_jump_lock <= 0.0:
                velocity.x = GROUND_MOTION.approach_player_speed(velocity.x, input_axis * speed * move_mult, speed, delta, is_on_floor(), _is_in_jump_apex(), apex_air_accel_mult)
            elif wall_jump_lock <= 0.10 and absf(input_axis) > 0.1:
                var steer_weight := clampf((0.10 - wall_jump_lock) / 0.10, 0.0, 1.0)
                velocity.x = GROUND_MOTION.approach_player_speed(velocity.x, input_axis * speed * move_mult, speed, delta * steer_weight, is_on_floor(), _is_in_jump_apex(), apex_air_accel_mult)
    elif motion_hurt_clear:
        var movement_speed := speed * (1.12 if heal_speed_timer > 0.0 and is_on_floor() else 1.0) * (0.58 if snare_timer > 0.0 else 1.0)
        var steer_weight := 1.0
        var can_steer := wall_jump_lock <= 0.0
        if not can_steer and wall_jump_lock <= 0.10 and absf(input_axis) > 0.1:
            can_steer = true
            steer_weight = clampf((0.10 - wall_jump_lock) / 0.10, 0.0, 1.0)
        if can_steer:
            var eff_delta := delta * steer_weight
            if not active_skill.is_empty() or current_attack == &"hook_throw":
                velocity.x = move_toward(velocity.x, input_axis * movement_speed * 0.45, speed * 5.0 * eff_delta)
            elif not is_on_floor():
                if current_attack == &"attack_2":
                    velocity.x = GROUND_MOTION.approach_player_speed(velocity.x, input_axis * movement_speed * 0.82, speed, eff_delta, false, _is_in_jump_apex(), apex_air_accel_mult)
                elif current_attack_direction.y > 0.5 and absf(current_attack_direction.x) > 0.1 and input_axis * current_attack_direction.x >= -0.1:
                    var dive_speed := maxf(absf(velocity.x), movement_speed * 1.18) if attack_vfx_started else maxf(absf(velocity.x), movement_speed)
                    velocity.x = GROUND_MOTION.approach_player_speed(velocity.x, signf(current_attack_direction.x) * dive_speed, speed, eff_delta, false, false, apex_air_accel_mult)
                else:
                    var air_mult := (SKID_BACKFLIP_SPEED_MULT if skid_backflip_active else SWIFT_STEP_SPEED_MULT) if (swift_jump_active and absf(input_axis) > 0.1 and axis_dir == swift_jump_dir) else 1.0
                    velocity.x = GROUND_MOTION.approach_player_speed(velocity.x, input_axis * movement_speed * air_mult, speed, eff_delta, false, _is_in_jump_apex(), apex_air_accel_mult)
            else:
                if current_attack == &"attack_2":
                    if absf(input_axis) <= 0.1 and velocity.x != 0.0 and not PLAYER_ATTACK.has_floor_ahead(self, signi(velocity.x), 14.0):
                        velocity.x = 0.0
                    else:
                        velocity.x = move_toward(velocity.x, input_axis * movement_speed * 0.55, speed * 6.0 * eff_delta)
                else:
                    if absf(input_axis) > 0.1:
                        var slash_mult := (HOLD_SPRINT_SPEED_MULT * 0.88) if hold_sprinting else ((SWIFT_STEP_SPEED_MULT * 0.88) if swift_stepping else 0.88)
                        velocity.x = GROUND_MOTION.approach_player_speed(velocity.x, input_axis * movement_speed * slash_mult, speed, eff_delta, true)
                    elif velocity.x != 0.0 and not PLAYER_ATTACK.has_floor_ahead(self, signi(velocity.x), 14.0):
                        velocity.x = 0.0
                    else:
                        velocity.x = move_toward(velocity.x, 0.0, speed * 9.5 * eff_delta)


func _start_landing_weight(fall_speed: float, was_downstrike: bool) -> void:
    if fall_speed >= 1050.0 or was_downstrike:
        land_squash_tier = 3
        land_squash_peak = Vector2(1.20, 0.80)
        land_squash_duration = 0.16
        land_squash_rebound = true
        land_squash_timer = land_squash_duration
        if feel != null:
            _add_trauma(0.16)
            if feel.has_method("melee_rumble"):
                feel.melee_rumble(&"down_attack", false, Vector2.DOWN)
    elif fall_speed >= 620.0:
        land_squash_tier = 2
        land_squash_peak = Vector2(1.12, 0.88)
        land_squash_duration = 0.12
        land_squash_rebound = false
        land_squash_timer = land_squash_duration
    else:
        land_squash_tier = 1
        land_squash_peak = Vector2(1.06, 0.94)
        land_squash_duration = 0.09
        land_squash_rebound = false
        land_squash_timer = land_squash_duration


func _finish_physics_frame(delta: float, input_axis: float, was_on_floor: bool) -> void:
    var axis_dir := int(signf(input_axis))
    _update_attack(delta)
    var fall_speed := velocity.y
    var was_downstrike := traversal_downstrike_active and attack_timer > 0.0
    var platform_motion := get_platform_velocity() * delta if was_on_floor else Vector2.ZERO
    PLAYER_TRAVERSAL.apply_corner_correction(self, delta)
    move_and_slide()
    if was_dashing and dash_timer <= 0.0:
        was_dashing = false
        if hurt_timer <= 0.0 and death_timer <= 0.0:
            var holding_same := absf(input_axis) > 0.1 and axis_dir == facing
            var holding_dash := not _just_resumed_from_pause() and Input.is_action_pressed("dash")
            if dash_unlocked and holding_same:
                var dash_exit_mult := (1.12 if heal_speed_timer > 0.0 and is_on_floor() else 1.0) * (0.58 if snare_timer > 0.0 else 1.0)
                if holding_dash:
                    var exit_speed := speed * minf(1.35, HOLD_SPRINT_SPEED_MULT * dash_exit_mult)
                    if absf(velocity.x) > exit_speed and signf(velocity.x) == float(facing):
                        velocity.x = float(facing) * exit_speed
                    if is_on_floor():
                        hold_sprinting = true
                        hold_sprint_dir = facing
                        hold_sprint_air_grace = 0.0
                        hold_sprint_release_grace = 0.06
                        swift_stepping = true
                        swift_step_air_grace = 0.0
                        swift_step_release_grace = 0.06
                    else:
                        hold_sprint_air_grace = 0.10
                        swift_step_air_grace = 0.10
                else:
                    hold_sprinting = false
                    hold_sprint_air_grace = 0.0
                    hold_sprint_release_grace = 0.0
                    var exit_speed := speed * minf(1.25, SWIFT_STEP_SPEED_MULT * dash_exit_mult)
                    if absf(velocity.x) > exit_speed and signf(velocity.x) == float(facing):
                        velocity.x = float(facing) * exit_speed
                    if is_on_floor():
                        swift_stepping = true
                        swift_step_air_grace = 0.0
                        swift_step_release_grace = 0.06
                    else:
                        swift_step_air_grace = 0.10
            else:
                hold_sprinting = false
                hold_sprint_air_grace = 0.0
                hold_sprint_release_grace = 0.0
                swift_stepping = false
                swift_step_air_grace = 0.0
                var exit_speed := speed * 0.55
                if absf(velocity.x) > exit_speed and signf(velocity.x) == float(facing):
                    velocity.x = float(facing) * exit_speed
            if dash_started_grounded and not is_on_floor():
                coyote_timer = maxf(coyote_timer, 0.06)
        dash_started_grounded = false
    PLAYER_ANIMATION.update_ground_motion(self, delta, platform_motion, input_axis)
    if not was_on_floor and is_on_floor():
        var tier3 := fall_speed >= 1050.0 or was_downstrike
        land_duration = 0.16 if tier3 else 0.14
        land_timer = land_duration
        pogo_chain = 0
        air_jump_available = true
        if (hold_sprint_air_grace > 0.0 or swift_jump_active) and dash_unlocked and not _just_resumed_from_pause() and Input.is_action_pressed("dash") and absf(input_axis) > 0.1 and axis_dir == facing:
            hold_sprinting = true
            hold_sprint_dir = facing
            hold_sprint_air_grace = 0.0
            hold_sprint_release_grace = 0.06
        if (swift_step_air_grace > 0.0 or swift_jump_active) and dash_unlocked and absf(input_axis) > 0.1 and axis_dir == facing:
            swift_stepping = true
            swift_step_air_grace = 0.0
            swift_step_release_grace = 0.06
        swift_jump_active = false
        skid_backflip_active = false
        jump_apex_eligible = false
        wall_coyote_timer = 0.0
        wall_coyote_dir = 0
        _start_landing_weight(fall_speed, was_downstrike)
        _play_land_sfx(fall_speed)
        MOVEMENT_ART.land(self, fall_speed, was_downstrike)
        ABILITY_ART.downstrike(self)
    _update_wall_slide_audio()
    MOVEMENT_ART.wall_state(self)
    _update_footsteps(delta)
    PLAYER_TRAVERSAL.update_camera(self, delta)
    _update_animation(input_axis)


## Anchors are explicit world fixtures, never arbitrary scenery or enemies.
## K/X still performs the original combat hook when no reachable anchor is in aim.

func _try_start_grapple() -> bool:
    return PLAYER_TRAVERSAL.try_start_grapple(self)


func _update_grapple(delta: float) -> void:
    PLAYER_TRAVERSAL.update_grapple(self, delta)

## Cosmetic origin follows the painted knot; reach/obstruction rays keep their
## existing gameplay origin and cannot gain range from a drawing's hand motion.
func thread_origin_offset() -> Vector2:
    return PLAYER_TRAVERSAL.thread_origin_offset(self)


func _stop_grapple(recover: bool = false) -> void:
    PLAYER_TRAVERSAL.stop_grapple(self, recover)


func _reset_traversal_state() -> void:
    clear_damage_knockback_drift()
    PLAYER_TRAVERSAL.reset_traversal_state(self)


func _spawn_double_jump_vfx() -> void:
    PLAYER_EFFECTS.spawn_double_jump_vfx(self)


func _start_attack(animation: StringName, allow_traversal_action: bool = true, queued_direction: Vector2 = Vector2.ZERO) -> void:
    PLAYER_ATTACK.start_attack(self, animation, allow_traversal_action, queued_direction)


## 普攻三采样顺序轮换 + 每次 ±4% 随机变调（音频规格 §4.1）；
## 合成包缺失时回落旧 player_attack.ogg。
func _play_attack_swing_sfx() -> void:
    PLAYER_INPUT_BUFFER.play_attack_swing_sfx(self)


func _clear_action_buffer() -> void:
    PLAYER_INPUT_BUFFER.clear_action_buffer(self)


func _sample_action_input(delta: float) -> void:
    PLAYER_INPUT_BUFFER.sample_action_input(self, delta)


## A nail swing or hook throw (not a thread art) commits through its wind-up
## and active frames; only its recovery may be cut.
func _attack_recovery_cancelable() -> bool:
    return PLAYER_INPUT_BUFFER.attack_recovery_cancelable(self)


func _start_dash() -> void:
    dash_started_grounded = is_on_floor()
    hold_sprinting = false
    hold_sprint_air_grace = 0.0
    hold_sprint_release_grace = 0.0
    sprint_skid_timer = 0.0
    sprint_skid_dir = 0
    skid_backflip_active = false
    wall_coyote_timer = 0.0
    wall_coyote_dir = 0
    jump_apex_eligible = false
    land_squash_timer = 0.0
    PLAYER_INPUT_BUFFER.start_dash(self)


func _can_start_action(allow_grapple: bool = false, allow_recovery_cancel: bool = false, allow_guard_grace_cancel: bool = false) -> bool:
    return PLAYER_INPUT_BUFFER.can_start_action(self, allow_grapple, allow_recovery_cancel, allow_guard_grace_cancel)


func _release_guard_contact_grace() -> void:
    if guard_contact_grace and guard_grace_cancelable:
        hurt_timer = 0.0
        guard_contact_grace = false
        guard_grace_cancelable = false

## Read-only HUD query; shares the real action gate, including traversal handoff.
func get_cast_readiness(skill_id: String = "") -> Dictionary:
    return PLAYER_ABILITIES.get_cast_readiness(self, skill_id)


func configure_selected_skill(skill: Dictionary) -> void:
    PLAYER_ABILITIES.configure_selected_skill(self, skill)


func _try_skill_burst() -> void:
    PLAYER_ABILITIES.try_skill_burst(self)


func cast_selected_skill(slot: int = -1) -> bool:
    return PLAYER_ABILITIES.cast_selected_skill(self, slot)


func get_heal_readiness() -> Dictionary:
    return PLAYER_ABILITIES.get_heal_readiness(self)

func _try_heal() -> bool:
    return PLAYER_ABILITIES.try_heal(self)


func _update_heal(delta: float) -> void:
    PLAYER_ABILITIES.update_heal(self, delta)


func _interrupt_heal() -> void:
    PLAYER_ABILITIES.interrupt_heal(self)


func apply_build_stats(stats: Dictionary) -> void:
    PLAYER_ABILITIES.apply_build_stats(self, stats)


func _apply_capacity_limits(stats: Dictionary) -> void:
    PLAYER_ABILITIES.apply_capacity_limits(self, stats)


func _try_guard() -> bool:
    return PLAYER_ABILITIES.try_guard(self)


func _try_resonance() -> bool:
    return PLAYER_ABILITIES.try_resonance(self)


func is_phasing() -> bool:
    return phase_active


func _update_phase(delta: float) -> void:
    PLAYER_TRAVERSAL.update_phase(self, delta)


func _stop_phase() -> void:
    PLAYER_TRAVERSAL.stop_phase(self)


func configure_camera_focus(bounds: Rect2) -> void:
    PLAYER_TRAVERSAL.configure_camera_focus(self, bounds)


func configure_room_camera(rooms: Array) -> void:
    PLAYER_TRAVERSAL.configure_room_camera(self, rooms)


func push_camera_lock(id: String, bounds: Rect2, priority: int = 0, prevent_up: bool = false, prevent_down: bool = false) -> bool:
    return PLAYER_TRAVERSAL.push_camera_lock(self, id, bounds, priority, prevent_up, prevent_down)


func remove_camera_lock(id: String) -> void:
    PLAYER_TRAVERSAL.remove_camera_lock(self, id)


func _apply_special_skill() -> void:
    PLAYER_ABILITIES.apply_special_skill(self)


func cast_tool(payload: Dictionary) -> bool:
    return PLAYER_ABILITIES.cast_tool(self, payload)


func _attack_line_clear(target: Vector2) -> bool:
    return PLAYER_ATTACK.attack_line_clear(self, target)


func _update_attack(delta: float) -> void:
    PLAYER_ATTACK.update_attack(self, delta)


func _apply_attack_hits() -> void:
    PLAYER_ATTACK.apply_attack_hits(self)


## Breakable floors answer an ordinary strike with a crack, once per swing, so
## the player learns the floor gives way to a stronger blow. No text: abilities
## not yet found are not named. The thorn downstrike itself breaks the floor.
func _try_gate_strike(attack_rect: Rect2) -> void:
    PLAYER_ATTACK.try_gate_strike(self, attack_rect)


## A downslash that meets static spikes bounces like an enemy hit, but awards no
## thread and no hit feedback. Terrain between the player and spikes blocks it.


## 命中反馈分档（规格 §2.1/§2.2）：hitstop + trauma + 击杀闪帧。


func _sync_attack_hitbox() -> void:
    PLAYER_ATTACK.sync_attack_hitbox(self)


func _read_attack_direction() -> Vector2:
    return PLAYER_ATTACK.read_attack_direction(self)


## UI 输入闸（共享契约）：overlay 打开时移动/瞄准输入归零。
func _move_axis() -> float:
    return PLAYER_ATTACK.move_axis(self)


func _attack_size() -> Vector2:
    return PLAYER_ATTACK.attack_size(self)

func _attack_center_offset() -> Vector2:
    return PLAYER_ATTACK.attack_center_offset(self)


func _apply_downslash_bounce(_target_position: Vector2) -> void:
    PLAYER_ATTACK.apply_downslash_bounce(self, _target_position)
    if current_attack != &"hook_throw" and current_attack_direction.y > 0.5 and velocity.y < 0.0:
        jump_apex_eligible = true


## pogo 压缩–弹射形变（规格 §2.2）：压缩 → 拉伸 → 弹性回正。


func gain_energy(amount: int, practice_gain: bool = false) -> void:
    var change:=preload("res://scripts/heal_refund_account.gd").change(amount,energy,max_energy,practice_energy,practice_gain)
    _apply_thread_balance(int(change.energy),int(change.practice))

func _apply_thread_balance(next_energy: int, next_practice: int) -> void:
    PLAYER_INPUT_BUFFER.apply_thread_balance(self, next_energy, next_practice)


func _sync_sprite_pose_anchor() -> void:
    PLAYER_ANIMATION.sync_sprite_pose_anchor(self)


func _update_animation(_input_axis: float) -> void:
    PLAYER_ANIMATION.update_animation(self, _input_axis)


func _play(name: StringName, restart: bool = false) -> void:
    PLAYER_ANIMATION.play(self, name, restart)


func _has_pose(name: StringName) -> bool:
    return PLAYER_ANIMATION.has_pose(self, name)


func _pose_progress(name: StringName, progress: float) -> void:
    PLAYER_ANIMATION.pose_progress(self, name, progress)


func _update_attack_pose() -> void:
    PLAYER_ANIMATION.update_attack_pose(self)


func _play_sfx(audio_key: String, volume_db: float = -5.0, pitch_scale: float = 1.0, voice_key: String = "", voice_priority: int = 1) -> void:
    PLAYER_AUDIO.play_sfx(self, audio_key, volume_db, pitch_scale, voice_key, voice_priority)


## Same as _play_sfx, returning the playing node so a cut-short action can stop it.
func _play_sfx_voice(audio_key: String, volume_db: float = -5.0, pitch_scale: float = 1.0, voice_key: String = "", voice_priority: int = 1) -> Node:
    return PLAYER_AUDIO.play_sfx_voice(self, audio_key, volume_db, pitch_scale, voice_key, voice_priority)


## 落地分档（音频规格 §4.1）：按触地前一帧的下落速度选软/硬落地采样。
func _play_land_sfx(fall_speed: float) -> void:
    PLAYER_AUDIO.play_land_sfx(self, fall_speed)


## 玩家音源总线：SFXPlayer（AudioDirector 子总线，send→SFX）→ SFX → Master 逐级回落。
func _sfx_bus_name() -> String:
    return PLAYER_AUDIO.sfx_bus_name(self)


## AudioDirector 脚本懒加载（headless 局部验证时脚本可缺席）。
static func _ensure_audio_director() -> bool:
    if audio_director_script == null and ResourceLoader.exists(AUDIO_DIRECTOR_PATH):
        audio_director_script = load(AUDIO_DIRECTOR_PATH)
    return audio_director_script != null


## AudioDirector.request_voice 静态转调：脚本尚未落盘（headless 局部验证）时放行，
## 返回 0 拒绝，正数为唯一票据；-1 为脚本缺席的局部验证回退。
static func _request_voice(key: String, priority: int = 1, min_interval_ms: int = 40, max_voices: int = 3) -> int:
    if not _ensure_audio_director():
        return -1
    return int(audio_director_script.reserve_voice(key, priority, min_interval_ms, max_voices))


## 绑定唯一票据并开始播放。
static func _start_voice(ticket: int, voice: Node, persistent: bool = false) -> void:
    if ticket == -1:
        voice.play()
    elif _ensure_audio_director():
        audio_director_script.start_reserved_voice(ticket,voice,persistent)

## 拿不到流时只回滚这张票据，不影响同 key 的其他声音。
static func _release_voice(ticket: int) -> void:
    if _ensure_audio_director() and audio_director_script.has_method("release_ticket"):
        audio_director_script.release_ticket(ticket)


## 冲刺残影（规格 §2.3）：每 2 物理帧留 1 影，绯红加法混合，前重后轻褪色。
func _spawn_dash_ghost() -> void:
    PLAYER_EFFECTS.spawn_dash_ghost(self)


## 冲刺线迹（规格 §2.3）：起点→终点一条 T2 主线，结束后从尾端收回（收线律）。
func _spawn_dash_trail() -> void:
    DASH_ART.finished(self)


func _should_play_sfx() -> bool:
    return PLAYER_AUDIO.should_play_sfx(self)


func _load_sfx_stream(audio_key: String, looped: bool = false) -> AudioStream:
    return PLAYER_AUDIO.load_sfx_stream(self, audio_key, looped)


## 流缓存（AudioDirector 契约）：全部音频加载改走静态缓存 load_cached（键 path|looped，
## 含负缓存）；脚本缺席或方法未落地时回退旧直读，保证 headless 局部验证可跑。
static func _load_stream_for_path(path: String, looped: bool = false) -> AudioStream:
    if path.is_empty():
        return null
    if _ensure_audio_director() and audio_director_script.has_method("load_cached"):
        return audio_director_script.load_cached(path, looped)
    return _load_stream_direct(path, looped)


static func _load_stream_direct(path: String, looped: bool = false) -> AudioStream:
    var stream: AudioStream = STREAM_SOURCE.load_stream(path)
    if stream == null and not path.is_empty() and not (path.ends_with(".ogg") or path.ends_with(".wav") or path.ends_with(".tres")) \
            and ResourceLoader.exists(path, "AudioStream"):
        var fallback := ResourceLoader.load(path, "AudioStream") as AudioStream
        stream = fallback.duplicate() as AudioStream if fallback != null else null
    if stream == null:
        return null
    var ogg := stream as AudioStreamOggVorbis
    if ogg != null:
        ogg.loop = looped
    var wav := stream as AudioStreamWAV
    if wav != null:
        wav.loop_mode = AudioStreamWAV.LOOP_FORWARD if looped else AudioStreamWAV.LOOP_DISABLED
        if looped:
            wav.loop_begin = 0
            var bytes_per_sample := 2 if wav.format == AudioStreamWAV.FORMAT_16_BITS else 1
            var channels := 2 if wav.stereo else 1
            wav.loop_end = wav.data.size() / (bytes_per_sample * channels)
    return stream


## 蹬墙攀滑音频（音频规格 §4.2 wall_grip/wall_slide_loop）：
## attach 一次性吸附音 + 可循环摩擦 loop，下滑速度映射音高；离墙/死亡即停，
## 循环播放器挂在玩家节点下随场景销毁，不泄漏。
func _update_wall_slide_audio() -> void:
    PLAYER_AUDIO.update_wall_slide_audio(self)


func _start_wall_slide_loop() -> void:
    PLAYER_AUDIO.start_wall_slide_loop(self)


func _start_bind_channel() -> void:
    PLAYER_AUDIO.start_bind_channel(self)


func _stop_bind_channel() -> void:
    PLAYER_AUDIO.stop_bind_channel(self)


func _stop_wall_slide_loop() -> void:
    PLAYER_AUDIO.stop_wall_slide_loop(self)


## 材质化脚步触发（音频规格 §4.2）：跑步姿态由位移相位驱动，脚步声在相位
## 跨过左右两个落脚姿态时触发，与画面上的落脚同拍（不再另按固定步距计步）。
func _update_footsteps(_delta: float) -> void:
    PLAYER_AUDIO.update_footsteps(self, _delta)


func _play_footstep() -> void:
    PLAYER_AUDIO.play_footstep(self)


func _spawn_heal_effect() -> void:
    PLAYER_EFFECTS.spawn_heal_effect(self)


func _spawn_attack_vfx(animation: StringName) -> void:
    PLAYER_EFFECTS.spawn_attack_vfx(self, animation)


func _spawn_hook_trail_vfx() -> void:
    HOOK_ART.combat(self)


func _spawn_skill_slash_vfx() -> void:
    PLAYER_EFFECTS.spawn_skill_slash_vfx(self)


func _spawn_hit_confirm_vfx(world_position: Vector2, animation: StringName, receiver: Node2D = null, contact_call: int = -1) -> void:
    var contact := world_position + Vector2(0.0, -28.0)
    var skill_kind := String(active_skill.get("kind", "melee"))
    var is_crosscut := not active_skill.is_empty() and (skill_kind == "crosscut" or String(active_skill.get("id", "")) == "crosscut")
    var is_melee_skill := active_skill.is_empty() or is_crosscut or skill_kind in ["melee", "thrust"]
    var strike_dir := current_attack_direction
    if strike_dir.is_zero_approx():
        strike_dir = Vector2(float(facing), 0.0)
    if is_melee_skill and animation in [&"attack_1", &"attack_2", &"hook_throw"] \
            and is_instance_valid(receiver) and receiver.has_method("get_hurtbox_rect"):
        var size := _attack_size()
        var attack_rect := Rect2(global_position + _attack_center_offset() - size * 0.5, size)
        var hurtbox: Rect2 = receiver.get_hurtbox_rect()
        if is_crosscut and absf(strike_dir.y) <= 0.5:
            var dx: float = hurtbox.get_center().x - global_position.x
            if absf(dx) > 0.001:
                strike_dir = Vector2(signf(dx), 0.0)
        contact = MELEE_FEEDBACK.melee_contact_point(attack_rect, hurtbox, strike_dir, contact)
    elif is_crosscut and absf(strike_dir.y) <= 0.5:
        var dx: float = world_position.x - global_position.x
        if absf(dx) > 0.001:
            strike_dir = Vector2(signf(dx), 0.0)
    MELEE_FEEDBACK.spawn_hit(get_parent() as Node2D, contact, strike_dir, animation, _accessibility(), receiver, contact_call, self)


func _spawn_deflect_vfx(world_position: Vector2, strike_direction: Vector2) -> void:
    MELEE_FEEDBACK.spawn_hit(get_parent() as Node2D, world_position, strike_direction, &"attack_2", _accessibility(), null, -1, self)


func _spawn_land_vfx() -> void:
    PLAYER_EFFECTS.spawn_land_vfx(self)


func practice_guard_contact(source_position: Vector2) -> bool:
    return PLAYER_DAMAGE.practice_guard_contact(self, source_position)


func has_guard_contact_grace() -> bool:
    return guard_contact_grace and hurt_timer > 0.0


func take_damage(amount: int, source_position: Vector2 = global_position, blockable: bool = true) -> bool:
    return PLAYER_DAMAGE.take_damage(self, amount, source_position, blockable)


## 受伤丝线崩断（规格 §2.10）：从受击点向外 5 条绯线绷断飞散。
func _spawn_thread_snap_vfx(source_position: Vector2) -> void:
    PLAYER_EFFECTS.spawn_thread_snap_vfx(self, source_position)


func can_deflect_projectile() -> bool:
    return PLAYER_DAMAGE.can_deflect_projectile(self)


func can_ignore_enemy_contact(_source_position: Vector2) -> bool:
    return PLAYER_DAMAGE.can_ignore_enemy_contact(self, _source_position)


func set_spawn(position_value: Vector2) -> void:
    PLAYER_DAMAGE.set_spawn(self, position_value)


func prepare_region_handoff() -> void:
    PLAYER_DAMAGE.prepare_region_handoff(self)


func respawn_at(position_value: Vector2) -> void:
    PLAYER_DAMAGE.respawn_at(self, position_value)


func reset_camera_after_arrival() -> void:
    PLAYER_DAMAGE.reset_camera_after_arrival(self)


func _set_death_visibility(amount: float) -> void:
    PLAYER_DAMAGE.set_death_visibility(self, amount)


func _hard_respawn() -> void:
    PLAYER_DAMAGE.hard_respawn(self)


func restore_at_save_point() -> void:
    PLAYER_DAMAGE.restore_at_save_point(self)


func get_player_debug_state() -> Dictionary:
    return PLAYER_DAMAGE.get_player_debug_state(self)


func _load_texture_resource(path: String) -> Texture2D:
    return PLAYER_SPRITES.load_texture_resource(self, path)


func _ensure_input_actions() -> void:
    _bind_key("move_left", [KEY_A, KEY_LEFT])
    _bind_key("move_right", [KEY_D, KEY_RIGHT])
    _bind_key("aim_up", [KEY_W, KEY_UP])
    _bind_key("aim_down", [KEY_S, KEY_DOWN])
    _bind_key("jump", [KEY_SPACE])
    _bind_key("dash", [KEY_SHIFT])
    _bind_mouse("attack", [MOUSE_BUTTON_LEFT])
    _bind_key("attack", [KEY_J])
    _bind_key("hook", [KEY_K, KEY_X])
    # E is traversal phase; combat skills use L. Do not leave a legacy E event.
    if InputMap.has_action("skill_1"):
        for existing in InputMap.action_get_events("skill_1"):
            if existing is InputEventKey and existing.physical_keycode == KEY_E:
                InputMap.action_erase_event("skill_1", existing)
    _bind_key("skill_1", [KEY_L])
    _bind_key("bell_guard", [KEY_Q])
    _bind_key("lantern_phase", [KEY_E])
    _bind_key("crown_resonance", [KEY_R])
    _bind_key("heal", [KEY_H])
    _bind_joy_axis("move_left", JOY_AXIS_LEFT_X, -1.0)
    _bind_joy_axis("move_right", JOY_AXIS_LEFT_X, 1.0)
    _bind_joy_axis("aim_up", JOY_AXIS_LEFT_Y, -1.0)
    _bind_joy_axis("aim_down", JOY_AXIS_LEFT_Y, 1.0)
    _bind_joy("attack", JOY_BUTTON_X)
    _bind_joy("jump", JOY_BUTTON_A)
    _bind_joy("dash", JOY_BUTTON_B)
    _bind_joy("skill_1", JOY_BUTTON_Y)
    _bind_joy("hook", JOY_BUTTON_RIGHT_SHOULDER)
    _bind_joy("heal", JOY_BUTTON_LEFT_SHOULDER)
    _bind_joy("bell_guard", JOY_BUTTON_DPAD_LEFT)
    _bind_joy("lantern_phase", JOY_BUTTON_DPAD_RIGHT)
    _bind_joy("crown_resonance", JOY_BUTTON_DPAD_UP)
    _bind_mouse("heal", [MOUSE_BUTTON_RIGHT])
    _bind_key("interact", [KEY_F])
    _bind_key("inventory", [KEY_TAB, KEY_I])
    _bind_key("map", [KEY_M])
    _bind_key("close_overlay", [KEY_ESCAPE])


func _bind_key(action_name: StringName, keys: Array[int]) -> void:
    if not InputMap.has_action(action_name):
        InputMap.add_action(action_name)
    for keycode in keys:
        var exists := false
        for existing in InputMap.action_get_events(action_name):
            if existing is InputEventKey and existing.physical_keycode == keycode:
                exists = true
                break
        if exists:
            continue
        var event := InputEventKey.new()
        event.physical_keycode = keycode
        InputMap.action_add_event(action_name, event)


func _bind_mouse(action_name: StringName, buttons: Array[int]) -> void:
    if not InputMap.has_action(action_name):
        InputMap.add_action(action_name)
    for button in buttons:
        var exists := false
        for existing in InputMap.action_get_events(action_name):
            if existing is InputEventMouseButton and existing.button_index == button:
                exists = true
                break
        if exists:
            continue
        var event := InputEventMouseButton.new()
        event.button_index = button
        InputMap.action_add_event(action_name, event)


func signi(value: float) -> int:
    return -1 if value < 0.0 else 1


func _bind_joy(action_name: StringName, button: JoyButton) -> void:
    if not InputMap.has_action(action_name):
        InputMap.add_action(action_name)
    for event in InputMap.action_get_events(action_name):
        if event is InputEventJoypadButton and event.button_index == button:
            return
    var joy := InputEventJoypadButton.new()
    # Device IDs can change on reconnect. Match saved bindings' policy
    # without modifying any explicit events that were already installed.
    joy.device = -1
    joy.button_index = button
    InputMap.action_add_event(action_name, joy)


func _accessibility() -> Dictionary:
    return get_meta("accessibility", {})


func _add_trauma(amount: float) -> void:
    if feel != null:
        feel.add_trauma(amount * clampf(float(_accessibility().get("camera_shake", 1.0)), 0.0, 1.0))


func _flash_screen(color: Color, duration: float, frames: int) -> void:
    if feel != null and bool(_accessibility().get("flash_enabled", true)):
        feel.flash_screen(color, duration, frames)


func _black_frame(point: Vector2, frames: int) -> void:
    if feel != null and bool(_accessibility().get("flash_enabled", true)):
        feel.black_frame(point, frames)


func get_combat_ui_state() -> Dictionary:
    return PLAYER_DAMAGE.get_combat_ui_state(self)


func _bind_joy_axis(action_name: StringName, axis: JoyAxis, axis_value: float) -> void:
    if not InputMap.has_action(action_name):
        InputMap.add_action(action_name, 0.3)
    for event in InputMap.action_get_events(action_name):
        if event is InputEventJoypadMotion and event.axis == axis and event.axis_value == axis_value:
            return
    var joy := InputEventJoypadMotion.new()
    joy.device = -1
    joy.axis = axis
    joy.axis_value = axis_value
    InputMap.action_add_event(action_name, joy)


func _exit_tree() -> void:
    CONTACT_ART.clear_player(self)
    ABILITY_ART.clear(self)
    HOOK_ART.clear(self)
    DASH_ART.clear(self)
    HURT_ART.clear(self)
    MOVEMENT_ART.clear(self)
    HEAL_ART.clear(self)
    GUARD_ART.clear(self)
    VISUAL_POLICY.clear_secondary(self)
