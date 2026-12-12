extends SceneTree
const WATER := preload("res://scripts/planar_water_reflections.gd")

class FacingPlayer extends Node2D:
	var facing := -1

func _initialize() -> void:
	call_deferred("_verify")

func _texture(color: Color) -> ImageTexture:
	var image := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	image.fill(color)
	return ImageTexture.create_from_image(image)

func _pose(sprite_name: String, texture: Texture2D, flipped: bool) -> AnimatedSprite2D:
	var sprite := AnimatedSprite2D.new()
	sprite.name = sprite_name
	sprite.sprite_frames = SpriteFrames.new()
	sprite.sprite_frames.add_frame(&"default", texture)
	sprite.flip_h = flipped
	return sprite

func _verify() -> void:
	var player := FacingPlayer.new()
	root.add_child(player)
	var legacy := _pose("AnimatedSprite2D", _texture(Color.CYAN), true)
	player.add_child(legacy)
	var active := _pose("PlayerAcrobaticsRig", _texture(Color.CRIMSON), false)
	player.add_child(active)
	legacy.self_modulate.a = 0.0
	var water := WATER.new()
	var state := water._extract_player_sprite_state(player)
	var ok: bool = state.texture == active.sprite_frames.get_frame_texture(&"default", 0) and not state.flip_h
	active.hide()
	legacy.self_modulate.a = 1.0
	state = water._extract_player_sprite_state(player)
	ok = ok and state.texture == legacy.sprite_frames.get_frame_texture(&"default", 0) and state.flip_h
	active.show()
	active.sprite_frames.clear(&"default")
	legacy.flip_h = false
	state = water._extract_player_sprite_state(player)
	ok = ok and state.texture == legacy.sprite_frames.get_frame_texture(&"default", 0) and not state.flip_h
	legacy.sprite_frames.clear(&"default")
	state = water._extract_player_sprite_state(player)
	ok = ok and state.texture == WATER.fallback_hero_silhouette_texture() and state.flip_h
	water.free()
	player.free()
	if not ok: push_error("Reflection did not follow the active frame, inactive fallback, or genuine facing.")
	print("WATER_REFLECTION_POSE ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
