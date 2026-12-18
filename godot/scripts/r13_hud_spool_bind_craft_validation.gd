extends SceneTree
## R13-3 validation: HUD Crest Medallion & Silk Spool Filigree, Tactical Slot corner
## filigree, Silksong Bind Double-Helix Heal VFX, Forged Bell-Guard Directional
## Half-Shield, and Mask-Crack & Crimson Thread Unweave/Reweave Hurt VFX.
const INTERFACE_HUD := preload("res://scripts/interface_hud.gd")
const SPOOL_CHROME := preload("res://scripts/hud_spool_chrome.gd")
const CHROME := preload("res://scripts/pilgrimage_chrome.gd")
const HUD_OCCLUSION := preload("res://scripts/hud_occlusion.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const HEAL_ART := preload("res://scripts/player_heal_art.gd")
const GUARD_ART := preload("res://scripts/player_guard_art.gd")
const HURT_ART := preload("res://scripts/player_hurt_art.gd")
const POLICY := preload("res://scripts/combat_visual_policy.gd")
const BUILD := preload("res://scripts/build_system.gd")
const RETIREMENT := preload("res://scripts/audio_retirement.gd")
const AUDIO := preload("res://scripts/audio_director.gd")

var checks := 0
var failures := 0
var output := ""
var stage: Node2D
var player: CharacterBody2D
var build: RefCounted


class LevelStub extends Node:
	var active_overlay := ""
	var player: Node = null
	var build_system: RefCounted = null
	var boss_actor: Node = null
	var demo_complete := false
	var config: Dictionary = {}
	var current_room_id := ""
	var tool_overrides: Dictionary = {}

	func get_build_system() -> Variant:
		return build_system

	func get_tool_readiness(tool_id: String) -> Dictionary:
		if tool_overrides.has(tool_id):
			return tool_overrides[tool_id]
		var count := int(build_system.state.tool_counts.get(tool_id, 0)) if build_system != null else 0
		return {"available": count > 0, "text": "" if count > 0 else "已用尽", "detail": ""}

	func _toggle_backpack() -> void: pass
	func _toggle_map() -> void: pass
	func _toggle_audio_settings() -> void: pass


class HudStub extends Control:
	const GOLD := Color("bca07a")
	const IVORY := Color("e8d7b8")
	const RED := Color("c85450")
	const MUTED := Color("94a0a2")

	var level: Node = null
	var accessibility: Dictionary = {"compact_hud": true}
	var quick_action_recent_timers: Array[float] = [0.0, 0.0, 0.0, 0.0]
	var hud_group_alpha: Dictionary = {"top": 1.0, "tactical": 1.0}
	var tactical_signatures: Array[String] = ["", "", "", ""]
	var dormancy_overrides: Dictionary = {}

	var healing_payment: Label
	var healing_payment_track: Control
	var hud_card: Control
	var hud_backing: Control
	var hud_crest: TextureRect
	var health_glyphs: Control
	var hearts: Label
	var energy_status: Label
	var thread_bar: ProgressBar
	var thread_thresholds: Control
	var currency_emblem: TextureRect
	var currency: Label
	var location_rule: Control
	var location: Label
	var toast: Label
	var prompt: Label
	var combat_status: Label
	var mechanism_status: Label
	var healing_status: Label
	var healing_bar: ProgressBar
	var pinned: Label
	var tactical_cards: Array[Panel] = []
	var tactical_icons: Array[TextureRect] = []
	var tactical_values: Array[Label] = []
	var tactical_names: Array[Label] = []
	var tutorial_hint: Label
	var quick_actions: Array[Button] = []
	var area_banner: Control
	var area_banner_chrome: Control
	var area_banner_title: Label
	var area_banner_subtitle: Label
	var boss_intro_banner: Control
	var boss_intro_chrome: Control
	var boss_intro_title: Label
	var boss_intro_subtitle: Label
	var boss_name: Label
	var boss_bar_trail: Control
	var boss_bar: ProgressBar
	var boss_bar_chrome: Control

	func display_font() -> Font:
		return get_theme_default_font()

	func _icon(parent: Control, texture: Texture2D, pos: Vector2, sz: Vector2) -> TextureRect:
		var rect := TextureRect.new()
		rect.texture = texture
		rect.position = pos
		rect.size = sz
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(rect)
		return rect

	func _label(parent: Control, text: String, pos: Vector2, sz: Vector2, font_size: int, color: Color) -> Label:
		var lbl := Label.new()
		lbl.text = text
		lbl.position = pos
		lbl.size = sz
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.add_theme_font_size_override("font_size", font_size)
		lbl.add_theme_color_override("font_color", color)
		parent.add_child(lbl)
		return lbl

	func _button(parent: Control, text: String, pos: Vector2, sz: Vector2, callback: Callable) -> Button:
		var btn := Button.new()
		btn.text = text
		btn.position = pos
		btn.size = sz
		btn.pressed.connect(callback)
		parent.add_child(btn)
		return btn

	func _meter_style(fill: Color) -> StyleBoxFlat:
		var s := StyleBoxFlat.new()
		s.bg_color = fill
		return s

	func _style(bg: Color, border: Color) -> StyleBoxFlat:
		var s := StyleBoxFlat.new()
		s.bg_color = bg
		s.border_color = border
		s.set_border_width_all(1)
		return s

	func _request_build_toggle() -> void: pass

	func _short_binding(action: String) -> String:
		return "F" if action == "skill_1" else "H"

	func _family_slot_dormancy_reason(_snapshot: Dictionary, family_id: String, slot: int, id: String) -> String:
		var key := "%s:%d:%s" % [family_id, slot, id]
		return String(dormancy_overrides.get(key, ""))

	func _skill_readiness(item: Dictionary, remaining: float, active: bool) -> Dictionary:
		return INTERFACE_HUD.skill_readiness(self, item, remaining, active)

	func _hud_groups() -> Dictionary:
		return INTERFACE_HUD.hud_groups(self)


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("R13_HUD_BIND: " + label)


func frames(count: int = 2) -> void:
	for i in count:
		await physics_frame
		await process_frame


func heal_artwork() -> Array:
	return player.get_children().filter(func(n): return n.has_meta("player_heal_art") and not n.is_queued_for_deletion())


func guard_artwork() -> Array:
	return player.get_children().filter(func(n): return n.has_meta("player_guard_art") and not n.is_queued_for_deletion())


func hurt_artwork(family_name: String = "") -> Array:
	return get_nodes_in_group(POLICY.SECONDARY_GROUP).filter(func(n):
		return n.has_meta("player_hurt_art") and not n.is_queued_for_deletion() and n.owner_ref.get_ref() == player and (family_name.is_empty() or n.family == family_name))


func capture(label: String) -> void:
	if output.is_empty():
		return
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img != null:
		DirAccess.make_dir_recursive_absolute(output)
		check(img.save_png(output.path_join(label + ".png")) == OK, "capture " + label)


func reset_player(crest: String = "crimson", injured: bool = true) -> void:
	player.ui_input_locked = false
	player.set_physics_process(false)
	player._reset_traversal_state()
	build.state.crest = crest
	player.apply_build_stats(build.profile())
	player.restore_at_save_point()
	player.position = Vector2(480, 360)
	player.spawn_position = Vector2(480, 360)
	player.velocity = Vector2.ZERO
	player.debug_invulnerable = false
	player.arrival_guard_timer = 0.0
	player.hurt_timer = 0.0
	player.death_timer = 0.0
	player.heal_cooldown = 0.0
	player.bell_guard_unlocked = true
	player.set_meta("accessibility", {"flash_enabled": true})
	if injured:
		player.hp = maxi(1, player.max_hp - 2)
	player.set_physics_process(true)
	await frames(3)


func _build_snapshot() -> Dictionary:
	return {
		"skills": [
			{"id": "cleave", "name": "绯刃斩", "energy_cost": 25},
			{"id": "ward", "name": "钟御", "energy_cost": 15},
		],
		"tools": [
			{"id": "shard", "name": "碎针", "count": int(build.state.tool_counts.get("shard", 3)), "capacity": 5},
			{"id": "mine", "name": "丝雷", "count": int(build.state.tool_counts.get("mine", 0)), "capacity": 3},
		],
	}


func _validate_hud_and_spool() -> void:
	var saved_motion := MOTION.enabled
	MOTION.enabled = true
	var level_stub := LevelStub.new()
	level_stub.player = player
	level_stub.build_system = build
	root.add_child(level_stub)

	var ui := HudStub.new()
	ui.size = Vector2(1280, 720)
	ui.level = level_stub
	root.add_child(ui)
	INTERFACE_HUD.build_hud(ui)
	await frames(2)

	# 1. HudSpoolFiligree mount, bounds & occlusion invariants.
	var filigree: Control = SPOOL_CHROME.get_hud_filigree(ui)
	check(filigree != null and filigree.get_parent() == ui.hud_card, "HudSpoolFiligree mounted inside ui.hud_card")
	check(filigree.position == Vector2.ZERO and filigree.size == Vector2(330, 106) and ui.hud_card.size == Vector2(330, 106),
		"HudSpoolFiligree preserves exact 330x106 hud_card geometry")
	check(filigree.mouse_filter == Control.MOUSE_FILTER_IGNORE, "HudSpoolFiligree uses MOUSE_FILTER_IGNORE")
	check(ui.hud_backing != null and ui.hud_backing.kind == "hud", "existing pilgrimage_chrome hud_backing preserved")
	var top_rect := HUD_OCCLUSION.group_rect(ui._hud_groups().top)
	check(top_rect.has_area() and top_rect.position == ui.hud_card.position, "HUD top occlusion rect stays anchored to ui.hud_card")

	# 2. All 3 crests (crimson / bell / salt) + Bind Ready vs Low Silk + Winding + Decorative Motion freeze.
	build.state.skills = ["cleave", "ward"]
	build.state.tools = ["shard", "mine"]
	build.state.active_skill_slot = 0
	build.state.active_tool_slot = 0
	build.state.tool_counts["shard"] = 3
	build.state.tool_counts["mine"] = 0

	for crest in ["crimson", "bell", "salt"]:
		build.state.crest = crest
		player.apply_build_stats(build.profile())
		var cost: int = player.heal_energy_cost
		player.energy = maxi(0, cost - 10)
		INTERFACE_HUD.refresh_tactical_cards(ui, _build_snapshot(), build.state, build)
		INTERFACE_HUD.refresh_thread_thresholds(ui, player)
		for _settle in 6:
			INTERFACE_HUD.apply_compact_hud(ui, true, 0.05)
		await frames(2)
		check(filigree.crest_id == crest and String(ui.hud_crest.get_meta("crest_id", "")) == crest,
			crest + " crest dynamically updates HudSpoolFiligree bezel")
		check(not filigree.bind_ready, crest + " below heal cost keeps bind_ready false")

		var angle_before: float = filigree.bobbin_angle
		player.energy = cost
		INTERFACE_HUD.refresh_thread_thresholds(ui, player)
		check(filigree.bind_ready and filigree.winding_timer > 0.0,
			crest + " reaching heal cost activates bind_ready and starts brass bobbin wind")
		for _step in 6:
			INTERFACE_HUD.apply_compact_hud(ui, true, 0.05)
		await frames(2)
		check(filigree.bobbin_angle > angle_before and filigree.pulse_phase > 0.0,
			crest + " bobbin winds smoothly and pulses gently when bind_ready")
		await capture("hud_" + crest + "_bind_ready")

	# Decorative motion disabled freezes bobbin & pulse cleanly.
	MOTION.enabled = false
	INTERFACE_HUD.apply_compact_hud(ui, true, 0.05)
	var frozen_phase: float = filigree.pulse_phase
	var frozen_angle: float = filigree.bobbin_angle
	player.energy = 10
	INTERFACE_HUD.refresh_thread_thresholds(ui, player)
	var snapped_angle: float = filigree.bobbin_angle
	for _step in 4:
		INTERFACE_HUD.apply_compact_hud(ui, true, 0.05)
	check(is_equal_approx(filigree.pulse_phase, frozen_phase) and is_equal_approx(filigree.bobbin_angle, snapped_angle) and filigree.winding_timer == 0.0 and not filigree.has_active_motion(),
		"decorative_motion disabled freezes HudSpoolFiligree pulse and bobbin wind cleanly")
	check(snapped_angle != frozen_angle, "energy change while motion disabled snaps bobbin cleanly without transient spin")
	MOTION.enabled = true

	# 3. TacticalSlotFiligree bounds parity & state differentiation (ready / cooldown / exhausted / insufficient / dormant).
	for i in 4:
		var card: Panel = ui.tactical_cards[i]
		var slot_fil := SPOOL_CHROME.get_tactical_filigree(card)
		check(slot_fil != null and slot_fil.get_parent() == card, "TacticalSlotFiligree mounted inside card %d" % i)
		check(slot_fil.position == Vector2.ZERO and slot_fil.size == card.size and slot_fil.mouse_filter == Control.MOUSE_FILTER_IGNORE,
			"TacticalSlotFiligree %d preserves card bounds and MOUSE_FILTER_IGNORE" % i)
		check(card.get_child(0) is CHROME and card.get_theme_stylebox("panel") is StyleBoxEmpty,
			"card %d preserves CHROME child(0) and StyleBoxEmpty panel" % i)

	player.energy = 100
	build.cooldowns["cleave"] = 0.0
	build.cooldowns["ward"] = 1.4
	build.state.tool_counts["shard"] = 2
	build.state.tool_counts["mine"] = 0
	INTERFACE_HUD.refresh_tactical_cards(ui, _build_snapshot(), build.state, build)
	INTERFACE_HUD.layout_populated_tactical_cards(ui)
	await frames(2)
	check(SPOOL_CHROME.get_tactical_filigree(ui.tactical_cards[0]).state_kind == "ready", "ready active skill slot reports ready filigree")
	check(SPOOL_CHROME.get_tactical_filigree(ui.tactical_cards[1]).state_kind == "cooldown", "cooling skill slot reports cooldown filigree")
	check(SPOOL_CHROME.get_tactical_filigree(ui.tactical_cards[2]).state_kind == "ready", "stocked tool slot reports ready filigree")
	check(SPOOL_CHROME.get_tactical_filigree(ui.tactical_cards[3]).state_kind == "exhausted", "zero-stock tool slot reports exhausted filigree")

	# Sole equipped tool in slot 3 packs left to x == 28 with exact 96x78 size (hud_occlusion_checks.gd invariant).
	build.state.skills = ["", ""]
	build.state.tools = ["", "shard"]
	INTERFACE_HUD.refresh_tactical_cards(ui, _build_snapshot(), build.state, build)
	INTERFACE_HUD.layout_populated_tactical_cards(ui)
	var populated: Control = ui.tactical_cards[3]
	check(populated.visible and populated.position.x == 28.0 and populated.size == Vector2(96, 78),
		"sole populated tactical slot retains position.x == 28 and 96x78 size")

	# Fading ui.hud_card modulates HudSpoolFiligree transparently via parent alpha.
	ui.hud_card.modulate.a = HUD_OCCLUSION.FADED_ALPHA
	check(is_equal_approx(ui.hud_card.modulate.a, HUD_OCCLUSION.FADED_ALPHA) and filigree.modulate.a == 1.0,
		"ui.hud_card occlusion alpha stays unchanged with HudSpoolFiligree child")

	ui.queue_free()
	level_stub.queue_free()
	await frames(2)
	MOTION.enabled = saved_motion


func _validate_heal_bind_vfx() -> void:
	for crest in ["crimson", "bell", "salt"]:
		await reset_player(crest, true)
		check(player._try_heal(), crest + " heal starts")
		await frames(5)
		check(heal_artwork().size() == 1 and heal_artwork()[0].family == "channel", crest + " single HealVisual channel node")
		if heal_artwork().size() == 1:
			var vis = heal_artwork()[0]
			check(vis.z_index == 45 and not vis.z_as_relative and vis.crest_id == crest and vis.progress > 0.0,
				crest + " Bind channel preserves z_index=45, non-relative Z, crest tint and progress")
		await capture("bind_channel_" + crest)
		await frames(int(ceil(player.heal_duration * 60.0)) + 2)
		check(heal_artwork().size() == 1 and heal_artwork()[0].family == "complete", crest + " Bind complete spawns single visual")
		await frames(2)
		await capture("bind_complete_" + crest)
		await frames(22)
		check(heal_artwork().is_empty(), crest + " Bind complete expires cleanly after 0.30s")

		# Interrupt path.
		await reset_player(crest, true)
		check(player._try_heal(), crest + " heal starts for interrupt check")
		await frames(3)
		player._interrupt_heal()
		check(heal_artwork().size() == 1 and heal_artwork()[0].family == "interrupt", crest + " Bind interrupt spawns single visual")
		await frames(2)
		await capture("bind_interrupt_" + crest)
		# Verify delta clamp protects against large stall frame.
		if heal_artwork().size() == 1:
			var ivis = heal_artwork()[0]
			var age_before: float = ivis.age
			ivis._process(1.5)
			check(ivis.age - age_before <= 0.033, crest + " HealVisual clamps large delta to <= 0.032s")
		await frames(18)
		check(heal_artwork().is_empty(), crest + " Bind interrupt expires cleanly after 0.24s")

	# Reduced flash accessibility bounds (before first process/draw).
	await reset_player("crimson", true)
	player.set_meta("accessibility", {"flash_enabled": false})
	player._try_heal()
	check(heal_artwork().size() == 1 and heal_artwork()[0].reduced and heal_artwork()[0].frame == 2 and heal_artwork()[0].opacity <= 0.34,
		"Bind reduced channel bounded before first process/draw")
	await frames(2)
	player._interrupt_heal()
	check(heal_artwork().size() == 1 and heal_artwork()[0].reduced and heal_artwork()[0].frame == 3 and heal_artwork()[0].opacity <= 0.4,
		"Bind reduced interrupt bounded before first process/draw")
	await frames(2)
	await reset_player("bell", true)
	player.set_meta("accessibility", {"flash_enabled": false})
	player.set_physics_process(false)
	player._try_heal()
	player._update_heal(player.heal_duration)
	check(heal_artwork().size() == 1 and heal_artwork()[0].reduced and heal_artwork()[0].frame == 3 and heal_artwork()[0].opacity <= 0.4,
		"Bind reduced complete bounded before first process/draw")
	player.set_physics_process(true)
	await frames(2)


func _validate_guard_ward_vfx() -> void:
	for direction in [-1, 1]:
		await reset_player("bell", false)
		player.set_physics_process(false)
		player.facing = direction
		check(player._try_guard(), "guard starts facing %d" % direction)
		await frames(2)
		check(guard_artwork().size() == 1 and guard_artwork()[0].family == "raise", "single raise GuardVisual")
		if guard_artwork().size() == 1:
			var gvis = guard_artwork()[0]
			check(gvis.z_index == 60 and not gvis.z_as_relative and gvis.direction == direction and gvis.hemisphere_span_rad() < PI,
				"Bell-Guard raise preserves z_index=60, non-relative Z, facing and directional half-arc < PI")
		await capture("guard_raise_" + ("right" if direction > 0 else "left"))
		# Perfect guard contact.
		player.take_damage(1, player.global_position + Vector2(direction * 60, 0))
		check(guard_artwork().size() == 1 and guard_artwork()[0].family == "perfect", "perfect bell-guard spawns single visual")
		await frames(2)
		await capture("guard_perfect_" + ("right" if direction > 0 else "left"))
		await frames(18)
		check(guard_artwork().is_empty(), "perfect bell-guard expires cleanly")
		# Ordinary block contact.
		await reset_player("bell", false)
		player.set_physics_process(false)
		player.facing = direction
		player._try_guard()
		player.guard_timer = 0.25
		player.take_damage(1, player.global_position + Vector2(direction * 60, 0))
		check(guard_artwork().size() == 1 and guard_artwork()[0].family == "block", "ordinary block spawns single visual")
		await frames(2)
		await capture("guard_block_" + ("right" if direction > 0 else "left"))
		await frames(16)
		check(guard_artwork().is_empty(), "ordinary block expires cleanly")

	# Reduced flash first-frame invariants (before process).
	await reset_player("crimson", false)
	player.set_physics_process(false)
	player.set_meta("accessibility", {"flash_enabled": false})
	player._try_guard()
	check(guard_artwork().size() == 1 and guard_artwork()[0].reduced and guard_artwork()[0].frame == 2 and guard_artwork()[0].opacity <= 0.65,
		"Bell-Guard reduced raise bounded on first frame")
	player.take_damage(1, player.global_position + Vector2(player.facing * 60, 0))
	check(guard_artwork().size() == 1 and guard_artwork()[0].reduced and guard_artwork()[0].frame == 3 and guard_artwork()[0].opacity <= 0.55,
		"Bell-Guard reduced perfect bounded on first frame")
	await frames(2)
	player.set_physics_process(true)


func _validate_hurt_unweave_vfx() -> void:
	await reset_player("crimson", false)
	player.take_damage(1, player.global_position + Vector2(80, 0), false)
	check(hurt_artwork().size() == 1 and hurt_artwork("hurt_snap").size() == 1, "hurt_snap spawns single visual")
	if hurt_artwork().size() == 1:
		var hvis = hurt_artwork()[0]
		check(hvis.z_index == 75 and not hvis.z_as_relative and hvis.get_parent() == player.get_parent(),
			"hurt_snap preserves z_index=75, non-relative Z, and world parent anchor")
	await frames(3)
	await capture("hurt_snap")
	await frames(18)
	check(hurt_artwork().is_empty(), "hurt_snap expires after 0.25s")

	# Lethal death_unweave -> respawn_weave.
	await reset_player("crimson", false)
	player.take_damage(player.max_hp + 5, player.global_position, false)
	check(hurt_artwork().size() == 1 and hurt_artwork("death_unweave").size() == 1, "death_unweave spawns single visual")
	await frames(12)
	await capture("death_unweave")
	for _i in 80:
		if player.respawn_reveal_timer > 0.0:
			break
		await frames(1)
	check(hurt_artwork().size() == 1 and hurt_artwork("respawn_weave").size() == 1, "respawn_weave spawns single visual")
	await frames(2)
	await capture("respawn_weave")
	await frames(16)
	check(hurt_artwork().is_empty(), "respawn_weave expires cleanly")

	# Reduced flash first-frame invariants (before process).
	await reset_player("crimson", false)
	player.set_meta("accessibility", {"flash_enabled": false})
	player.take_damage(1, player.global_position + Vector2(80, 0), false)
	check(hurt_artwork().size() == 1 and hurt_artwork()[0].reduced and hurt_artwork()[0].frame == 3 and hurt_artwork()[0].opacity <= 0.4,
		"hurt_snap reduced bounded before first draw")
	await reset_player("crimson", false)
	player.set_meta("accessibility", {"flash_enabled": false})
	player.take_damage(player.max_hp + 5, player.global_position, false)
	check(hurt_artwork().size() == 1 and hurt_artwork()[0].reduced and hurt_artwork()[0].frame == 3 and hurt_artwork()[0].opacity <= 0.35,
		"death_unweave reduced bounded before first draw")
	for _i in 80:
		if player.respawn_reveal_timer > 0.0:
			break
		await frames(1)
	check(hurt_artwork().size() == 1 and hurt_artwork()[0].reduced and hurt_artwork()[0].frame == 3 and hurt_artwork()[0].opacity <= 0.35,
		"respawn_weave reduced bounded on creation")


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--output="):
			output = arg.trim_prefix("--output=")
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	stage = Node2D.new()
	root.add_child(stage)
	var backdrop := Polygon2D.new()
	backdrop.polygon = PackedVector2Array([Vector2.ZERO, Vector2(1280, 0), Vector2(1280, 720), Vector2(0, 720)])
	backdrop.color = Color("142026")
	stage.add_child(backdrop)
	var floor_body := StaticBody2D.new()
	floor_body.position = Vector2(480, 380)
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(2000, 40)
	shape.shape = box
	floor_body.add_child(shape)
	stage.add_child(floor_body)
	var floor_paint := Polygon2D.new()
	floor_paint.polygon = PackedVector2Array([Vector2(0, 360), Vector2(1280, 360), Vector2(1280, 720), Vector2(0, 720)])
	floor_paint.color = Color("2b3840")
	stage.add_child(floor_paint)

	player = load("res://scenes/Player.tscn").instantiate()
	stage.add_child(player)
	for child in player.get_children():
		if child is Camera2D:
			child.enabled = false
	player.feel = null
	build = BUILD.new()
	build.state.unlocked_crests = build.catalog.crests.keys()
	build.state.mechanisms = ["crimson", "bell", "salt"]
	player.build_system = build
	await frames(3)

	await _validate_hud_and_spool()
	await _validate_heal_bind_vfx()
	await _validate_guard_ward_vfx()
	await _validate_hurt_unweave_vfx()

	RETIREMENT.retire_tree(stage)
	stage.queue_free()
	await frames(5)
	INTERFACE_HUD._seal_icon_cache.clear()
	AUDIO._stream_cache.clear()
	AUDIO._npc_voice_cache.clear()
	check(get_nodes_in_group(POLICY.SECONDARY_GROUP).is_empty() and get_nodes_in_group(POLICY.CONTACT_GROUP).is_empty(),
		"teardown releases all combat visual budget nodes")
	check(await RETIREMENT.drain(self), "observable fixture audio retirement completes")

	print("R13_HUD_SPOOL_BIND_CRAFT checks=%d failures=%d" % [checks, failures])
	if failures == 0:
		print("R13_HUD_SPOOL_BIND_CRAFT_VALIDATION_PASS")
	quit(0 if failures == 0 else 1)
