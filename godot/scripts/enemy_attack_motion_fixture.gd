extends RefCounted
## Shared test fixtures for enemy_attack_motion validation sub-modules.

class PaidTarget extends CharacterBody2D:
	var hp := 20
	var ui_input_locked := false
	var reject_next := false
	var last_blockable := false
	func take_damage(amount: int, _point: Vector2, blockable: bool) -> bool:
		last_blockable = blockable
		if reject_next:
			reject_next = false
			return false
		hp -= amount
		return true

class Target extends CharacterBody2D:
	var hits := 0
	var ui_input_locked := false
	func take_damage(_amount: int, _point: Vector2, _blockable: bool) -> void:
		hits += 1

class MotionStage extends Node2D:
	var chapter_terrain: Node = null

class SweepLevel extends "res://scripts/main_level.gd":
	func _ready() -> void:
		set_process(false)
		set_physics_process(false)

class Enemy extends "res://scripts/enemy_actor.gd":
	func _ready() -> void:
		set_physics_process(false)
	func _pose_sprite(_pose: String, _command: Dictionary = {}) -> void:
		pass
	func _advance_pose_loop() -> void:
		pass
	func _clear_telegraph() -> void:
		pass

class BossSfxProbe extends "res://scripts/enemy_actor.gd":
	var played: Array[String] = []
	func _ready() -> void:
		super._ready()
		set_physics_process(false)
	func _play_sfx(audio_key: String, _volume_db: float = -6.0, _pitch_scale: float = 1.0, _voice_priority: int = 1) -> void:
		played.append(audio_key)
	func _play_detached_sfx(audio_key: String, _volume_db: float = -6.0) -> void:
		played.append(audio_key)

static func make_enemy(stage: Node, kind: String) -> Enemy:
	var node := Enemy.new()
	stage.add_child(node)
	node.state = "active"
	node.state_timer = 1.0
	node.hurtbox_size = Vector2(20, 40)
	node.hurtbox_offset = Vector2(0, -20)
	node.active_attack = {"type": kind, "active": 1.0, "damage": 1, "lunge_speed": 1000, "hit_width": 40, "hit_height": 60, "offset": 0}
	node.attack_target = Vector2(300, 0)
	return node
