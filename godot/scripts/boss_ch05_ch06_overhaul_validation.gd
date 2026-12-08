extends SceneTree
## Wave B — R7-5 validation suite:
## Ch5 Mirror Bride (88 HP, anti-air blink, 0.28 chain cancels, 0.32s delayed mirror clone
## cross-pincer with shared wound_receipt) and Ch6 Silent Crown Core (125 HP, true 3-phase
## <33% HP outer-arena 24% collapse, safe inward push, shattered-gold barriers, high-altitude
## keyhole anti-air cross-beams, 2-HP lethal heavy strikes, and 3-movement alignment).

const ENEMY_ACTOR := preload("res://scripts/enemy_actor.gd")
const BOSS_STYLE := preload("res://scripts/boss_combat_style.gd")
const BRAIN := preload("res://scripts/boss_behavior_brain.gd")
const BRIDE_OVERHAUL := preload("res://scripts/boss_overhaul_silent_pilgrim_commander.gd")
const CROWN_OVERHAUL := preload("res://scripts/boss_overhaul_silent_crown_core.gd")
const AUDIO_DIRECTOR := preload("res://scripts/audio_director.gd")
const HUD := preload("res://scripts/pilgrimage_interface.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")
const ART := preload("res://scripts/hand_drawn_assets.gd")
const VISUAL_POLICY := preload("res://scripts/combat_visual_policy.gd")

var checks := 0
var failures := 0


class OverhaulStage extends Node2D:
	var config: Dictionary = {}
	var chapter_terrain: Node = null
	var toasts: Array[String] = []
	var gate_pos := Vector2(3350.0, 3080.0)

	func _toast(text: String) -> void:
		toasts.append(text)

	func _boss_gate_position() -> Vector2:
		return gate_pos


class FlatTerrain extends Node:
	var surface_y := 3120.0

	func _init(y_val: float = 3120.0) -> void:
		surface_y = y_val

	func floor_height(_x: float, _y: float, _depth: float) -> float:
		return surface_y


class DummyPlayer extends CharacterBody2D:
	var hp := 10
	var max_hp := 10
	var ui_input_locked := false
	var guard_timer := 0.0
	var spawn_position := Vector2.ZERO
	var hits: Array = []

	func take_damage(amount: int, from_pos: Vector2, blockable: bool = true) -> bool:
		if guard_timer > 0.0 and blockable:
			guard_timer = 0.0
			return false
		hp -= amount
		hits.append({"amount": amount, "from": from_pos, "blockable": blockable})
		return true

	func has_guard_contact_grace() -> bool:
		return false


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("BOSS_CH05_CH06_OVERHAUL_FAIL: " + label)


func _find_command(actor: Node, move_id: String) -> Dictionary:
	for cmd: Dictionary in actor.ai_commands:
		if String(cmd.get("id", "")) == move_id:
			return cmd
	return {}


func _run() -> void:
	_check_json_and_tree_contracts()
	await _check_ch05_mirror_bride_overhaul()
	await _check_ch06_silent_crown_three_phase_overhaul()
	await _check_crown_audio_three_movements()

	ART.frame_cache.clear()
	ART.textures.clear()
	AUDIO_DIRECTOR._stream_cache.clear()
	AUDIO_DIRECTOR._npc_voice_cache.clear()
	await process_frame
	await process_frame
	_check(await RETIRE.drain(self, 3000), "all validation audio streams retired cleanly")
	if failures > 0:
		print("BOSS_CH05_CH06_OVERHAUL_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures])
		quit(1)
		return
	print("BOSS_CH05_CH06_OVERHAUL_VALIDATION_PASS checks=%d failures=0" % checks)
	quit(0)


func _check_json_and_tree_contracts() -> void:
	var ch05: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/demo_ch05_obsidian_pilgrim_road.json"))
	var ch06: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/demo_ch06_silent_crown_core.json"))
	_check(int(ch05.get("boss", {}).get("hp", 0)) == 88, "Ch5 Mirror Bride spawn HP upgraded to 88")
	_check(int(ch06.get("boss", {}).get("hp", 0)) == 125, "Ch6 Silent Crown Core spawn HP upgraded to 125")

	var styles: Dictionary = BOSS_STYLE.catalog.bosses
	var bride_style: Dictionary = styles.get("silent_pilgrim_commander", {})
	var crown_style: Dictionary = styles.get("silent_crown_core", {})
	_check(bride_style.get("moves", {}).keys() == ["boss_bride_crescent", "boss_bride_mirror", "boss_bride_pools", "boss_bride_dash"],
		"Ch5 Mirror Bride preserves all 4 core move IDs")
	_check(crown_style.get("moves", {}).keys() == ["boss_key_cleave", "boss_key_return", "boss_key_gate", "boss_key_rings"],
		"Ch6 Silent Crown Core preserves all 4 core move IDs")

	for pair: Array in [["silent_pilgrim_commander", bride_style], ["silent_crown_core", crown_style]]:
		var moves_dict: Dictionary = pair[1].get("moves", {})
		for move_id: String in moves_dict:
			var m: Dictionary = moves_dict[move_id]
			_check(float(m.get("windup", 0.0)) >= 0.55 and float(m.get("recover", 0.0)) >= 0.60,
				"%s/%s keeps readable windup>=0.55 and punishable recover>=0.60" % [pair[0], move_id])

	var dash_move: Dictionary = bride_style.moves.boss_bride_dash
	_check(int(dash_move.get("damage", 1)) == 2 and String(dash_move.get("telegraph_tier", "")) == "lethal",
		"boss_bride_dash is configured as 2-HP lethal heavy strike")
	var cleave_move: Dictionary = crown_style.moves.boss_key_cleave
	var gate_move: Dictionary = crown_style.moves.boss_key_gate
	_check(int(cleave_move.get("damage", 1)) == 2 and String(cleave_move.get("telegraph_tier", "")) == "lethal",
		"boss_key_cleave is configured as 2-HP lethal heavy strike")
	_check(int(gate_move.get("damage", 1)) == 2 and String(gate_move.get("telegraph_tier", "")) == "lethal",
		"boss_key_gate is configured as 2-HP lethal heavy strike")

	var crown_profile: Dictionary = crown_style.get("profile", {})
	_check(is_equal_approx(float(crown_profile.get("phase_threshold", 0.0)), 0.66)
		and is_equal_approx(float(crown_profile.get("phase_three_threshold", 0.0)), 0.33)
		and String(crown_profile.get("phase_three_name", "")).contains("第三乐章"),
		"silent_crown_core profile configures 0.66 / 0.33 thresholds and Third Movement title")

	var bride_kit: Dictionary = BRAIN.catalog.bosses.silent_pilgrim_commander
	var bride_branches: Array = bride_kit.get("branches", [])
	var has_bride_air := false
	var has_bride_chain_mirror := false
	var has_bride_chain_skim := false
	_check(String(bride_branches[0].get("id", "")) == "bride_dash_opening" and bride_branches[0].get("opening", []) == ["boss_bride_dash"],
		"Ch5 keeps bride_dash_opening -> boss_bride_dash as index-0 Phase 2 opener")
	for br: Dictionary in bride_branches:
		if String(br.get("when", "")) == "airborne":
			has_bride_air = true
		var steps: Array = br.get("steps", [])
		for idx in steps.size():
			var st: Dictionary = steps[idx]
			if is_equal_approx(float(st.get("chain_cancel_ratio", 0.0)), 0.28):
				var mv: Array = st.get("moves", [])
				if "boss_bride_mirror" in mv and idx + 1 < steps.size() and "boss_bride_crescent" in Array(steps[idx + 1].get("moves", [])):
					has_bride_chain_mirror = true
				if "boss_bride_dash" in mv and idx + 1 < steps.size() and "boss_bride_pools" in Array(steps[idx + 1].get("moves", [])):
					has_bride_chain_skim = true
	_check(has_bride_air and has_bride_chain_mirror and has_bride_chain_skim,
		"Ch5 behavior tree includes airborne intercept and 0.28 chain-cancel combos")

	var crown_kit: Dictionary = BRAIN.catalog.bosses.silent_crown_core
	var crown_branches: Array = crown_kit.get("branches", [])
	var has_crown_air := false
	var has_crown_p3 := false
	var p3_settle_ok := false
	_check(String(crown_branches[0].get("id", "")) == "crown_gate_opening" and crown_branches[0].get("opening", []) == ["boss_key_gate"],
		"Ch6 keeps crown_gate_opening -> boss_key_gate as index-0 Phase 2 opener")
	for br: Dictionary in crown_branches:
		if String(br.get("when", "")) == "airborne":
			has_crown_air = true
		if int(br.get("phase", 1)) == 3:
			has_crown_p3 = true
			var steps: Array = br.get("steps", [])
			var last_step: Dictionary = steps.back() if not steps.is_empty() else {}
			p3_settle_ok = String(last_step.get("task", "")) == "settle" and float(last_step.get("duration", 0.0)) * 0.78 >= 1.19
	_check(has_crown_air and has_crown_p3 and p3_settle_ok,
		"Ch6 behavior tree includes airborne branch and Phase 3 trilogy ending in >=1.20s effective royal settle")


func _check_ch05_mirror_bride_overhaul() -> void:
	var stage := OverhaulStage.new()
	stage.chapter_terrain = FlatTerrain.new(700.0)
	stage.add_child(stage.chapter_terrain)
	root.add_child(stage)

	var player := DummyPlayer.new()
	player.position = Vector2(5040.0, 700.0)
	player.add_to_group("player")
	stage.add_child(player)

	var ch05: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/demo_ch05_obsidian_pilgrim_road.json"))
	var bride := ENEMY_ACTOR.new()
	bride.configure(ch05.boss, "", true, ch05.ai_profiles.silent_pilgrim_commander)
	bride.position = Vector2(5150.0, 660.0)
	stage.add_child(bride)
	bride.set_physics_process(false)
	bride.set_meta("boss_overhaul_live", true)
	_check(bride.hp == 88 and bride.max_hp == 88, "Live Mirror Bride actor spawns at 88/88 HP")

	# Idempotent controller attachment
	var ctrl1 := BRIDE_OVERHAUL.ensure_attached(bride)
	var ctrl2 := BRIDE_OVERHAUL.ensure_attached(bride)
	_check(ctrl1 != null and ctrl1 == ctrl2 and bride.get_node_or_null("BossOverhaulController") == ctrl1,
		"Mirror Bride overhaul controller mounts idempotently once")

	# 1. Whiffed crescent slash leaves a 0.32s delayed afterimage that deals real delayed damage.
	var crescent := _find_command(bride, "boss_bride_crescent")
	player.position = Vector2(4860.0, 700.0) # Out of initial swing reach
	player.hp = 10
	player.hits.clear()
	bride.direction = -1
	bride._begin_attack(crescent)
	bride._update_windup(float(crescent.windup) + 0.01)
	_check(ctrl1.active_clone_count() == 1 and player.hp == 10,
		"Releasing boss_bride_crescent spawns one silver-white mirror clone afterimage")
	var clone: Node2D = ctrl1._active_clones[0]
	_check(clone.is_in_group("hostile_attack") and clone.z_index == VISUAL_POLICY.WARNING_Z,
		"Mirror clone starts on WARNING_Z layer inside hostile_attack group")
	# Player steps into origin zone before 0.32s: warning phase must not deal premature damage.
	player.position = Vector2(5090.0, 700.0)
	clone._physics_process(0.24)
	_check(player.hp == 10 and not clone.placed_active_layer, "Mirror clone does not deal damage during its 0.32s warning")
	clone._physics_process(0.10)
	_check(player.hp == 9 and player.hits.size() == 1 and clone.placed_active_layer and clone.z_index == VISUAL_POLICY.DANGER_Z,
		"Mirror clone slashes at 0.32s on DANGER_Z and deals 1 damage when main swing whiffed")
	clone._physics_process(0.35)
	_check(ctrl1.active_clone_count() == 0, "Mirror clone retires cleanly after its active + fade window")

	# 2. Shared wound_receipt: if main swing already hit the player, delayed clone never double-wounds.
	bride._cancel_attack_effects()
	bride.state = "patrol"
	bride.active_attack = {}
	bride.cooldowns.clear()
	player.position = Vector2(5090.0, 700.0)
	player.hp = 10
	player.hits.clear()
	bride.direction = -1
	bride._begin_attack(crescent)
	bride._update_windup(float(crescent.windup) + 0.01)
	for _tick in 12:
		bride._update_active(1.0 / 60.0)
	_check(player.hp == 9 and bride.attack_has_hit, "Main crescent strike wounds player once")
	var shared_clone: Node2D = ctrl1._active_clones[0]
	shared_clone._physics_process(0.36)
	_check(player.hp == 9 and player.hits.size() == 1 and shared_clone.shared_wound_receipt[0],
		"Shared wound_receipt prevents 0.32s mirror clone from dealing a stacked second hit")

	# 3. Phase 2 dash spawns cross-pincer clone at launch origin & cleans up immediately on reset.
	bride.reset_for_respawn()
	_check(ctrl1.active_clone_count() == 0, "reset_for_respawn immediately destroys active mirror clones")
	bride.position = Vector2(5150.0, 660.0)
	bride.battle_phase = 2
	var dash := _find_command(bride, "boss_bride_dash")
	player.position = Vector2(5020.0, 700.0)
	player.hp = 10
	player.hits.clear()
	bride.direction = -1
	bride._begin_attack(dash)
	bride._update_windup(float(dash.windup) + 0.01)
	_check(ctrl1.active_clone_count() == 1, "Phase 2 boss_bride_dash spawns origin pincer mirror clone")
	var pincer_clone: Node2D = ctrl1._active_clones[0]
	_check(pincer_clone.cross_pincer and is_equal_approx(pincer_clone.global_position.x, 5150.0) and pincer_clone.slash_direction == -1,
		"Phase 2 dash clone anchors at launch origin facing inward for cross-pincer")
	for _tick in 40:
		bride._update_active(1.0 / 60.0)
	_check(player.hp == 8 and player.hits.size() == 1 and int(player.hits[0].amount) == 2,
		"Phase 2 boss_bride_dash deals 2 lethal damage")
	bride.reset_for_respawn()
	_check(ctrl1.active_clone_count() == 0, "Respawn clears Phase 2 pincer clone cleanly")

	# 4. Both stages retain the blink shot and its first wound, but the cast pays once.
	var blink := _find_command(bride, "boss_bride_mirror")
	for phase in [1, 2]:
		for body_first in [true, false]:
			bride.reset_for_respawn()
			bride.position = Vector2(5150.0, 660.0)
			bride.battle_phase = phase
			bride.direction = -1
			bride.contact_timer = 0.0
			player.position = Vector2(4950.0, 700.0)
			player.hp = 10
			player.hits.clear()
			bride._begin_attack(blink)
			bride._update_windup(float(blink.windup) + 0.01)
			var shot: Node2D = null
			for effect in get_nodes_in_group("hostile_attack"):
				if effect.get("effect_kind") == "projectile" and effect.get("owner_actor") == bride and not effect.get("cancelled"):
					shot = effect
			_check(shot != null, "Mirror blink still creates its arrival projectile")
			if shot == null:
				continue
			if body_first:
				bride._on_body_entered(player)
				shot._apply_player_contact(player, shot.global_position)
			else:
				shot._apply_player_contact(player, shot.global_position)
				bride._on_body_entered(player)
			_check(player.hp == 9 and player.hits.size() == 1,
				"Mirror blink body and shot accept only the first wound (phase %d, body first %s)" % [phase, str(body_first)])
			if phase == 2:
				_check(ctrl1.active_clone_count() == 1, "Phase II blink still creates its origin afterimage")
				if ctrl1.active_clone_count() == 1:
					var blink_clone: Node2D = ctrl1._active_clones[0]
					player.position = Vector2(5150.0 + 48.0 * blink_clone.slash_direction, 700.0)
					blink_clone._physics_process(0.36)
					_check(player.hp == 9 and blink_clone.shared_wound_receipt[0],
						"Phase II origin afterimage respects the already paid blink wound")
	bride.reset_for_respawn()
	RETIRE.retire_tree(stage)
	stage.queue_free()
	await process_frame
	await process_frame


func _check_ch06_silent_crown_three_phase_overhaul() -> void:
	var ch06: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/demo_ch06_silent_crown_core.json"))
	var stage := OverhaulStage.new()
	stage.config = ch06
	stage.gate_pos = Vector2(3350.0, 3080.0)
	stage.chapter_terrain = FlatTerrain.new(3120.0)
	stage.add_child(stage.chapter_terrain)
	root.add_child(stage)

	var player := DummyPlayer.new()
	player.position = Vector2(3460.0, 3120.0)
	player.spawn_position = Vector2(3350.0, 3080.0)
	player.add_to_group("player")
	stage.add_child(player)

	var crown := ENEMY_ACTOR.new()
	crown.configure(ch06.boss, "", true, ch06.ai_profiles.silent_crown_core)
	crown.position = Vector2(3720.0, 3080.0)
	stage.add_child(crown)
	crown.set_physics_process(false)
	crown.set_meta("boss_overhaul_live", true)

	var ctrl := CROWN_OVERHAUL.ensure_attached(crown)
	_check(ctrl != null and crown.hp == 125 and crown.max_hp == 125,
		"Live Silent Crown Core spawns at 125/125 HP with BossOverhaulController attached")
	_check(is_equal_approx(crown.arena_min_x, 3310.0) and is_equal_approx(crown.arena_max_x, 3910.0),
		"Silent Crown Core starts with authored [3310, 3910] arena bounds")

	# Phase 1 -> Phase 2 at <=66% HP (82 / 125)
	crown.hp = 82
	crown._physics_process(1.0 / 60.0)
	ctrl._physics_process(1.0 / 60.0)
	_check(crown.battle_phase == 2 and crown.phase_pause > 0.8 and not ctrl.is_collapse_active(),
		"Silent Crown Core enters Phase 2 at 82/125 HP (<=66%) without collapsing the arena")
	crown.phase_pause = 0.0

	# Phase 2 -> Phase 3 at <=33% HP (41 / 125)
	crown.hp = 41
	crown._physics_process(1.0 / 60.0)
	ctrl._physics_process(1.0 / 60.0)
	_check(crown.battle_phase == 3 and crown.phase_pause > 0.8 and ctrl.is_collapse_active(),
		"Silent Crown Core enters true Phase 3 at 41/125 HP (<=33%) and activates outer collapse")
	_check(stage.toasts.any(func(t: String) -> bool: return t.contains("第三乐章")),
		"Phase 3 transition announces Third Movement collapse toast")

	# Verify 22%..25% outer shrinkage & safe core preservation
	var orig_span := 3910.0 - 3310.0
	var new_span: float = crown.arena_max_x - crown.arena_min_x
	var shrink_ratio := 1.0 - (new_span / orig_span)
	_check(shrink_ratio >= 0.22 and shrink_ratio <= 0.25,
		"Phase 3 shrinks total arena width by %.1f%% (target 22%%..25%%)" % [shrink_ratio * 100.0])
	_check(crown.arena_min_x > 3310.0 and crown.arena_max_x < 3910.0,
		"Both west and east outer ends collapse inward")
	_check(crown.arena_min_x <= 3350.0 and crown.arena_min_x <= 3460.0 - 32.0 and crown.arena_max_x >= 3720.0 + 60.0,
		"Collapsed stage still safely contains boss_gate (3350), STAND=260 (3460), and Boss home (3720)")
	var barrier := stage.get_node_or_null("CrownCollapseBarrierSet") as Node2D
	_check(barrier != null and not barrier.is_queued_for_deletion(),
		"Phase 3 mounts shattered-gold fissure boundary barriers")

	# Player standing in collapsed outer west/east edge is gently pushed back without taking wall/void damage
	crown.phase_pause = 0.0
	player.hp = 10
	player.position = Vector2(3320.0, 3120.0)
	for _i in 20:
		ctrl._physics_process(1.0 / 60.0)
	_check(player.position.x >= crown.arena_min_x + 16.0 and player.hp == 10,
		"Player in west collapsed margin is gently nudged onto safe stage with zero cheap damage")

	player.position = Vector2(3898.0, 3120.0)
	for _i in 30:
		ctrl._physics_process(1.0 / 60.0)
	_check(player.position.x <= crown.arena_max_x - 16.0 and player.hp == 10,
		"Player in east collapsed margin is gently nudged onto safe stage with zero cheap damage")

	# Phase 3 boss_key_gate keeps 2 corridor beams in owned_attack_effects AND spawns overhead keyhole anti-air beam
	var gate_cmd := _find_command(crown, "boss_key_gate")
	player.position = Vector2(3460.0, 3120.0)
	crown._begin_attack(gate_cmd)
	var gate_beams := crown.owned_attack_effects.filter(func(e): return is_instance_valid(e) and e.effect_kind == "beam")
	_check(gate_beams.size() == 2 and ctrl.active_keyhole_count() == 1,
		"Phase 3 boss_key_gate preserves 2 corridor beams while adding 1 overhead keyhole cross-beam")

	var keyhole: Node2D = ctrl._active_hazards[0]
	# Grounded player at STAND=260 (y=3120) is completely safe from the anti-air keyhole beam
	player.hp = 10
	player.hits.clear()
	keyhole._physics_process(0.72)
	_check(player.hp == 10, "Grounded player at STAND=260 is safe from high-altitude keyhole beam")
	# High-airborne player stalling near keyhole altitude takes 1 anti-air hit (and no second hit due to shared receipt)
	keyhole.age = 0.69
	keyhole.shared_wound_receipt[0] = false
	player.position = Vector2(keyhole.global_position.x, 3120.0 - 150.0)
	keyhole._physics_process(0.05)
	keyhole._physics_process(0.05)
	_check(player.hp == 9 and player.hits.size() == 1,
		"High-altitude airborne player is punished once by Phase 3 keyhole cross-beam")

	# 2-HP heavy cleave check
	crown._cancel_attack_effects()
	ctrl.clear_hazards()
	crown.state = "patrol"
	crown.active_attack = {}
	crown.cooldowns.clear()
	var cleave_cmd := _find_command(crown, "boss_key_cleave")
	player.position = Vector2(3590.0, 3120.0)
	player.hp = 10
	player.hits.clear()
	crown.position = Vector2(3720.0, 3080.0)
	crown.direction = -1
	crown._begin_attack(cleave_cmd)
	var start_boss_x := crown.global_position.x
	crown._update_windup(float(cleave_cmd.windup) + 0.01)
	for _tick in 18:
		crown._update_active(1.0 / 60.0)
		ctrl._physics_process(1.0 / 60.0)
	_check(crown.global_position.x < start_boss_x - 8.0 and player.hp == 8 and int(player.hits[0].amount) == 2,
		"Phase 3 boss_key_cleave surges forward and deals 2 lethal HP damage")

	# Respawn / reset restores full [3310, 3910] bounds and destroys barriers + hazards
	crown.reset_for_respawn()
	ctrl._physics_process(1.0 / 60.0)
	_check(crown.battle_phase == 1 and not ctrl.is_collapse_active()
		and is_equal_approx(crown.arena_min_x, 3310.0) and is_equal_approx(crown.arena_max_x, 3910.0)
		and ctrl.active_keyhole_count() == 0
		and (barrier == null or barrier.is_queued_for_deletion()),
		"reset_for_respawn restores full [3310, 3910] arena bounds and clears barriers/hazards")

	# Re-enter Phase 3 and verify Boss defeat also restores [3310, 3910] bounds
	crown.battle_phase = 2
	crown.hp = 30
	ctrl.sync_phase_state()
	_check(crown.battle_phase == 3 and ctrl.is_collapse_active() and crown.arena_max_x < 3910.0,
		"Second attempt re-enters Phase 3 collapse cleanly")
	crown.phase_pause = 0.0
	crown.take_hit(999, 1)
	ctrl._physics_process(1.0 / 60.0)
	_check(not ctrl.is_collapse_active() and is_equal_approx(crown.arena_min_x, 3310.0) and is_equal_approx(crown.arena_max_x, 3910.0),
		"Boss defeat immediately restores full [3310, 3910] arena bounds for post-boss ending exit")

	RETIRE.retire_tree(stage)
	stage.queue_free()
	await process_frame
	await process_frame


func _check_crown_audio_three_movements() -> void:
	var director := AUDIO_DIRECTOR.new()
	director.settings_path = "user://r7_5_crown_audio_test.cfg"
	director.autoplay_enabled = false
	root.add_child(director)
	director.set_process(false)

	var holder := OverhaulStage.new()
	root.add_child(holder)
	var ch06: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/demo_ch06_silent_crown_core.json"))
	var crown := ENEMY_ACTOR.new()
	crown.configure(ch06.boss, "", true, ch06.ai_profiles.silent_crown_core)
	crown.position = Vector2(3720.0, 3080.0)
	holder.add_child(crown)
	crown.set_physics_process(false)
	var hud := HUD.new()

	director.start_boss_music("silent_crown_core")
	var marks := hud._boss_phase_marks(crown)
	_check(marks.size() == 2 and is_equal_approx(marks[0], 0.33) and is_equal_approx(marks[1], 0.66),
		"Crown health-bar marks use the authored combat thresholds")
	for sample: Array in [[125, 1, "第一乐章"], [83, 1, "第一乐章"], [82, 2, "第二乐章"], [42, 2, "第二乐章"], [41, 3, "第三乐章"]]:
		crown.hp = int(sample[0])
		crown._check_boss_phase_transition()
		AUDIO_DIRECTOR.AUDIO_GAME_STATE.tick_boss_phase(director, [crown])
		_check(crown.battle_phase == int(sample[1]) and director.boss_phase == crown.battle_phase
			and hud._boss_movement_label(crown) == String(sample[2]),
			"Crown combat, HUD, and music agree at %s/125 HP" % sample[0])

	director.stop_boss_music()
	hud.free()
	RETIRE.retire_tree(holder)
	holder.queue_free()
	RETIRE.retire_tree(director)
	director.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://r7_5_crown_audio_test.cfg"))
	await process_frame
