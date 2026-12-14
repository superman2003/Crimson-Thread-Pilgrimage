extends SceneTree
## R7-2 validation suite:
## 1) 40 minor species tiered base_hp across all 85 chapter spawns + lightweight test probe hp compatibility
## 2) Ranged/spear min_range + <78px parabolic evade_hop -> riposte + wall/ledge/cooldown safety
## 3) Ground melee upward anti-air reach & selection priority when player is airborne (dy < -58px)
## 4) Dual-slot squad coordination (ground melee 1..2 + independent aerial/ranged 1 + 0.28s stagger)
## 5) Ch6 echo_* 0.45s delayed pale afterimage burst, visual policy layers, pause & lifecycle cleanup

const ENEMY := preload("res://scripts/enemy_actor.gd")
const REACTIVE := preload("res://scripts/enemy_reactive_tactics.gd")
const POLICY := preload("res://scripts/combat_visual_policy.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")
const AUDIO_DIRECTOR := preload("res://scripts/audio_director.gd")
const ART := preload("res://scripts/hand_drawn_assets.gd")
const COMBAT_JSON := "res://data/original_creature_combat.json"
const CHAPTER_CONFIGS := [
	"res://data/demo_ch01_moss_bell_court.json",
	"res://data/demo_ch02_rain_foundry_canal.json",
	"res://data/demo_ch03_saltwhite_archive.json",
	"res://data/demo_ch04_broken_string_greenhouse.json",
	"res://data/demo_ch05_obsidian_pilgrim_road.json",
	"res://data/demo_ch06_silent_crown_core.json",
]
const BOSS_KINDS := [
	"rust_crown_guardian",
	"sunken_hammer_smith",
	"saltwhite_contract_judge",
	"broken_string_gardener",
	"silent_pilgrim_commander",
	"silent_crown_core",
]

var checks := 0
var failures := 0


class ProbeTarget extends CharacterBody2D:
	var hp := 20
	var max_hp := 20
	var ui_input_locked := false
	var guard_timer := 0.0
	var hits := 0
	var last_damage := 0

	func take_damage(amount: int, _source: Vector2, blockable: bool = true) -> bool:
		if blockable and guard_timer > 0.0:
			guard_timer = 0.0
			return false
		hp -= amount
		hits += 1
		last_damage = amount
		return true


class CliffTerrain extends Node:
	var base_y := 340.0
	var cliff_left_x := 220.0

	func floor_height(x: float, _ref_y: float = 0.0, _tol: float = 180.0) -> float:
		if x < cliff_left_x:
			return base_y + 120.0
		return base_y


class CliffStage extends Node2D:
	var chapter_terrain: Node = null


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("R7_REACTIVE_FAIL: " + label)


func _frames(count: int = 1) -> void:
	for _i in count:
		await physics_frame
		await process_frame


func _make_enemy(stage: Node, data: Dictionary, profile: Dictionary = {}) -> Area2D:
	var actor: Area2D = ENEMY.new()
	actor.configure(data, "", false, profile)
	stage.add_child(actor)
	actor.set_physics_process(false)
	return actor


func _command(actor: Area2D, attack_id: String) -> Dictionary:
	for cmd in actor.ai_commands:
		if cmd is Dictionary and String(cmd.get("id", "")) == attack_id:
			return cmd
	return {}


func _run() -> void:
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(COMBAT_JSON))
	check(catalog.size() == 46, "combat catalog retains all 46 creatures (40 minor + 6 bosses)")

	_verify_tiered_base_hp_and_probes(catalog)
	await _verify_min_range_and_evade_riposte(catalog)
	await _verify_anti_air_ground_slashes(catalog)
	await _verify_dual_slot_squad_coordination(catalog)
	await _verify_echo_afterimage_pulses(catalog)

	RETIRE.retire_tree(root)
	ART.frame_cache.clear()
	ART.textures.clear()
	AUDIO_DIRECTOR._stream_cache.clear()
	AUDIO_DIRECTOR._npc_voice_cache.clear()
	await _frames(2)
	check(await RETIRE.drain(self), "R7-2 validation retires all audio streams cleanly")
	if failures == 0:
		print("R7_REACTIVE_ENEMIES_VALIDATION_PASS checks=%d failures=0" % checks)
		quit(0)
	else:
		print("R7_REACTIVE_ENEMIES_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures])
		quit(1)


func _verify_tiered_base_hp_and_probes(catalog: Dictionary) -> void:
	var minor_count := 0
	var min_range_moves := 0
	for kind: String in catalog:
		var entry: Dictionary = catalog[kind]
		if kind in BOSS_KINDS:
			check(not entry.has("base_hp") and String(entry.get("tactical_role", "")) == "boss",
				kind + " Boss profile untouched by minor base_hp")
			continue
		minor_count += 1
		var base_hp := int(entry.get("base_hp", 0))
		check(base_hp >= 3 and base_hp <= 15, "%s has tiered base_hp in 3..15 (got %d)" % [kind, base_hp])
		var attacks: Array = entry.get("attacks", [])
		check(attacks.size() == 2, "%s preserves exactly 2 base species attacks" % kind)
		var close_ready := 0
		for atk: Dictionary in attacks:
			var mr := float(atk.get("min_range", 0.0))
			if mr > 0.0:
				min_range_moves += 1
				check(mr >= 95.0 and mr <= 140.0 and mr < float(atk.get("range", 0.0)),
					"%s/%s min_range %.0f stays in 95..140 below max range" % [kind, atk.get("id", ""), mr])
			else:
				close_ready += 1
		check(close_ready >= 1, "%s retains at least 1 close-range attack without min_range" % kind)
	check(minor_count == 40, "all 40 non-boss species carry tiered base_hp")
	check(min_range_moves >= 25, "ranged/spear/lunge roster carries authored min_range deadzones (%d moves)" % min_range_moves)

	# Verify ecological tier progression across chapters: Ch1(3..5) < Ch2(5..6) < Ch3/4(7..10) < Ch5/6(10..15).
	check(int(catalog.moss_larva.base_hp) in [3, 4] and int(catalog.gear_sentinel.base_hp) == 5,
		"Ch1 light/guard species match 3..4 and 5 HP tier")
	check(int(catalog.drain_leech.base_hp) >= 5 and int(catalog.waterwheel_knight.base_hp) <= 6,
		"Ch2 species match 5..6 HP tier")
	check(int(catalog.page_duelist.base_hp) >= 7 and int(catalog.erasure_bailiff.base_hp) <= 10
		and int(catalog.root_cage_hunter.base_hp) >= 7 and int(catalog.thorn_sentinel.base_hp) <= 10,
		"Ch3/Ch4 species match 7..10 HP tier")
	check(int(catalog.obsidian_spearman.base_hp) >= 10 and int(catalog.echo_waterwheel_knight.base_hp) <= 15
		and int(catalog.echo_pilgrim_commander_minor.base_hp) >= 12,
		"Ch5/Ch6 and echo_* species match 10..15 HP tier")

	# Verify all 85 chapter spawns across Ch1..Ch6 upgrade from legacy hp=2 to species base_hp (and elite mult).
	var total_spawns := 0
	var stage := Node2D.new()
	root.add_child(stage)
	var chapter_mins: Array[int] = []
	for path in CHAPTER_CONFIGS:
		var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		var ch_min := 999
		for spawn: Dictionary in cfg.get("enemy_spawns", []):
			total_spawns += 1
			var kind := String(spawn.get("kind", ""))
			var expected_base := int(catalog[kind].get("base_hp", 2))
			var expected_hp := expected_base
			if bool(spawn.get("elite", false)):
				var mult := float(catalog[kind].get("elite", {}).get("hp_mult", 1.75))
				expected_hp = maxi(expected_base + 1, ceili(float(expected_base) * mult))
			var actor: Area2D = ENEMY.new()
			actor.configure(spawn, "", false, cfg.get("ai_profiles", {}).get(kind, {}))
			check(actor.hp == expected_hp and actor.max_hp == expected_hp and actor.max_hp >= 3,
				"%s:%s (%s) upgrades to %d HP" % [cfg.get("id", ""), spawn.get("id", ""), kind, expected_hp])
			ch_min = mini(ch_min, actor.max_hp)
			actor.free()
		chapter_mins.append(ch_min)
	check(total_spawns == 85, "all 85 chapter spawns across six regions verified")
	check(chapter_mins[0] >= 3 and chapter_mins[1] >= 5 and chapter_mins[2] >= 7 and chapter_mins[4] >= 10 and chapter_mins[5] >= 11,
		"chapter minimum enemy HP scales monotonically across acts: " + str(chapter_mins))

	# Verify lightweight unit-test probe compatibility (custom hp=1, hp=2 without position, elite hp=3).
	var p1 := _make_enemy(stage, {"kind": "wax_lancer", "hp": 1})
	var p2 := _make_enemy(stage, {"kind": "echo_waterwheel_knight", "hp": 2})
	var p3 := _make_enemy(stage, {"id": "unit_elite_probe", "kind": "gear_sentinel", "hp": 3, "elite": true})
	var p_auto := _make_enemy(stage, {"kind": "wax_lancer"})
	check(p1.hp == 1 and p1.max_hp == 1, "lightweight probe with explicit hp=1 keeps hp=1")
	check(p2.hp == 2 and p2.max_hp == 2, "lightweight probe with explicit hp=2 (no position) keeps hp=2")
	check(p3.hp == 6 and p3.max_hp == 6, "lightweight elite probe with explicit hp=3 keeps 6 max_hp")
	check(p_auto.hp == int(catalog.wax_lancer.base_hp) and p_auto.max_hp == int(catalog.wax_lancer.base_hp),
		"omitted hp defaults to species base_hp")
	stage.free()


func _verify_min_range_and_evade_riposte(_catalog: Dictionary) -> void:
	var stage := Node2D.new()
	root.add_child(stage)
	var floor_body := StaticBody2D.new()
	floor_body.collision_layer = 1
	floor_body.position = Vector2(500, 352)
	var floor_shape := CollisionShape2D.new()
	var floor_rect := RectangleShape2D.new()
	floor_rect.size = Vector2(1800, 20)
	floor_shape.shape = floor_rect
	floor_body.add_child(floor_shape)
	stage.add_child(floor_body)

	var target := ProbeTarget.new()
	target.position = Vector2(452, 300)
	target.add_to_group("player")
	stage.add_child(target)
	await _frames(2)

	var lancer := _make_enemy(stage, {"id": "r7_lancer", "kind": "wax_lancer", "hp": 9, "patrol": 120.0, "leash_radius": 360.0})
	lancer.global_position = Vector2(400, 300)
	lancer.spawn_position = lancer.global_position
	lancer.set_platform_movement_bounds(160.0, 760.0)
	var wax_charge := _command(lancer, "wax_charge")
	var wax_high := _command(lancer, "wax_high")
	check(float(wax_charge.get("min_range", 0.0)) >= 95.0 and float(wax_high.get("min_range", 0.0)) == 0.0,
		"wax_lancer pairs min_range lunge with close-range high slash")
	check(not lancer._attack_can_reach_target(wax_charge, target, true) and lancer._attack_can_reach_target(wax_high, target, true),
		"at dx=52px wax_charge is gated by min_range while wax_high stays reachable")

	# Step live AI: <78px triggers 0.22s parabolic evade_hop -> riposte into wax_charge!
	var start_x := lancer.global_position.x
	var start_y := lancer.global_position.y
	var min_y_seen := start_y
	var saw_hop := false
	var riposte_attack := ""
	const DT := 1.0 / 60.0
	for _tick in range(24):
		lancer._step_enemy(DT)
		min_y_seen = minf(min_y_seen, lancer.global_position.y)
		if lancer.last_ai_decision == "evade_hop":
			saw_hop = true
			check(lancer.direction == 1, "lancer keeps facing the player while hopping backward")
		if lancer.state == "windup":
			riposte_attack = lancer.last_attack_id
			break
	var landed_dx := absf(target.global_position.x - lancer.global_position.x)
	check(saw_hop, "player at <78px triggers evade_hop on nimble spearman")
	check(min_y_seen < start_y - 10.0 and is_equal_approx(lancer.global_position.y, start_y),
		"evade_hop traces a parabolic arc and lands cleanly back on floor plane")
	check(lancer.global_position.x < start_x - 55.0 and landed_dx >= float(wax_charge.get("min_range", 115.0)),
		"evade_hop opens spacing into riposte min_range window (dx=%.1f)" % landed_dx)
	check(lancer.state == "windup" and riposte_attack == "wax_charge",
		"landing refreshes attack_desire and immediately ripostes with wax_charge (got %s/%s)" % [lancer.state, riposte_attack])
	check(lancer.backstep_cooldown > 2.8 and lancer.backstep_cooldown <= 3.2,
		"evade_hop sets 3.2s backstep_cooldown to prevent infinite kiting (%.2fs)" % lancer.backstep_cooldown)

	# Cooldown anti-kite check: while backstep_cooldown > 0, rushing <78px fights in place with wax_high instead of hopping again.
	lancer._cancel_attack_effects()
	lancer._clear_telegraph()
	lancer.active_attack = {}
	lancer.state = "patrol"
	lancer.cooldowns["wax_charge"] = 0.0
	lancer.cooldowns["wax_high"] = 0.0
	lancer.attack_desire = 1.2
	target.global_position = lancer.global_position + Vector2(48.0, 0.0)
	lancer._step_enemy(DT)
	check(not REACTIVE.is_hopping(lancer) and lancer.state == "windup" and lancer.last_attack_id == "wax_high",
		"during 3.2s cooldown, close-in player does not trigger another hop and receives close fallback attack")
	lancer.free()

	# Platform movement_limits() & wall clamp: hunter backed near platform edge / solid wall never crosses bounds or deadlocks.
	var hunter := _make_enemy(stage, {"id": "r7_edge_hunter", "kind": "root_cage_hunter", "hp": 9, "patrol": 80.0, "leash_radius": 300.0})
	hunter.global_position = Vector2(210.0, 300.0)
	hunter.spawn_position = hunter.global_position
	hunter.set_platform_movement_bounds(200.0, 520.0)
	hunter.attack_desire = 1.2
	target.global_position = Vector2(260.0, 300.0)
	for _tick in range(18):
		hunter._step_enemy(DT)
		check(hunter.global_position.x >= 200.0 - 0.01, "hunter never crosses platform_min_x")
	check(hunter.state in ["windup", "active"] and hunter.last_attack_id == "cage_pounce",
		"cornered hunter with <24px backstep runway skips hop and immediately uses close pounce without deadlock")
	hunter.free()

	# Solid StaticBody2D wall behind hunter stops mid-hop sweep without clipping through wall.
	var wall := StaticBody2D.new()
	wall.collision_layer = 1
	wall.position = Vector2(330.0, 260.0)
	var wall_shape := CollisionShape2D.new()
	var wall_rect := RectangleShape2D.new()
	wall_rect.size = Vector2(20.0, 200.0)
	wall_shape.shape = wall_rect
	wall.add_child(wall_shape)
	stage.add_child(wall)
	await _frames(2)

	var walled_hunter := _make_enemy(stage, {"id": "r7_walled_hunter", "kind": "obsidian_spearman", "hp": 12, "patrol": 140.0, "leash_radius": 320.0})
	walled_hunter.global_position = Vector2(405.0, 300.0)
	walled_hunter.spawn_position = walled_hunter.global_position
	walled_hunter.set_platform_movement_bounds(200.0, 700.0)
	target.global_position = Vector2(455.0, 300.0)
	for _tick in range(20):
		walled_hunter._step_enemy(DT)
		check(walled_hunter.global_position.x > 340.0, "SWEEP.constrain stops evade_hop cleanly in front of solid wall")
	walled_hunter.free()

	# Hit interruption mid-hop restores floor Y cleanly.
	var hop_victim := _make_enemy(stage, {"id": "r7_hop_interrupt", "kind": "page_duelist", "hp": 8, "patrol": 120.0, "leash_radius": 300.0})
	hop_victim.global_position = Vector2(560.0, 300.0)
	hop_victim.spawn_position = hop_victim.global_position
	hop_victim.set_platform_movement_bounds(420.0, 740.0)
	target.global_position = Vector2(610.0, 300.0)
	for _tick in range(5):
		hop_victim._step_enemy(DT)
	check(REACTIVE.is_hopping(hop_victim) and hop_victim.global_position.y < 296.0, "page_duelist is airborne mid-evade_hop")
	hop_victim.take_hit(1, -1)
	check(not REACTIVE.is_hopping(hop_victim) and is_equal_approx(hop_victim.global_position.y, 300.0) and hop_victim.state == "recover",
		"taking a hit mid-hop aborts hop and restores exact floor plane")

	stage.queue_free()
	await _frames(2)

	# Cliff drop protection with chapter_terrain floor_height.
	var cliff_stage := CliffStage.new()
	var cliff_terrain := CliffTerrain.new()
	cliff_stage.chapter_terrain = cliff_terrain
	cliff_stage.add_child(cliff_terrain)
	root.add_child(cliff_stage)
	var cliff_target := ProbeTarget.new()
	cliff_target.position = Vector2(280.0, 300.0)
	cliff_target.add_to_group("player")
	cliff_stage.add_child(cliff_target)
	await _frames(1)
	var cliff_spear := _make_enemy(cliff_stage, {"id": "r7_cliff_spear", "kind": "obsidian_spearman", "hp": 12, "patrol": 140.0, "leash_radius": 320.0})
	cliff_spear.global_position = Vector2(236.0, 300.0)
	cliff_spear.spawn_position = cliff_spear.global_position
	cliff_spear.set_platform_movement_bounds(100.0, 500.0)
	for _tick in range(18):
		cliff_spear._step_enemy(1.0 / 60.0)
		check(cliff_spear.global_position.x >= cliff_terrain.cliff_left_x - 1.0,
			"evade_hop never backs off a chapter_terrain cliff drop")
	cliff_stage.queue_free()
	await _frames(2)


func _verify_anti_air_ground_slashes(_catalog: Dictionary) -> void:
	var stage := Node2D.new()
	root.add_child(stage)
	var target := ProbeTarget.new()
	target.add_to_group("player")
	stage.add_child(target)
	await _frames(1)

	# 1) Anti-air move selection & extended upward vertical_tolerance when dy < -58px.
	var pairs := [
		["bellroot_acolyte", "root_staff", "root_bell_wave"],
		["wax_lancer", "wax_high", "wax_charge"],
		["obsidian_spearman", "obsidian_raise", "obsidian_thrust"],
		["drain_leech", "leech_leap", "leech_drain"],
		["rust_diver", "diver_vault", "diver_splash"],
		["erasure_bailiff", "bailiff_cleave", "bailiff_erase"],
	]
	for item in pairs:
		var actor := _make_enemy(stage, {"id": "aa_" + item[0], "kind": item[0], "hp": 10})
		actor.global_position = Vector2(400.0, 300.0)
		actor.spawn_position = actor.global_position
		actor.set_platform_movement_bounds(220.0, 620.0)
		var aa_cmd := _command(actor, item[1])
		var other_cmd := _command(actor, item[2])
		target.global_position = Vector2(456.0, 200.0) # dy = -100px (< -58px), within horizontal range
		actor.last_player_command = "falling_attack"
		check(actor._command_vertical_tolerance(aa_cmd) >= 245.0 and actor._attack_can_reach_target(aa_cmd, target, true),
			"%s/%s extends vertical_tolerance and reaches airborne pogo player at dy=-100px" % [item[0], item[1]])
		check(actor._attack_candidate_score(aa_cmd, target) > actor._attack_candidate_score(other_cmd, target) + 3.0,
			"%s strongly prioritizes %s over %s against airborne player" % [item[0], item[1], item[2]])
		actor.free()

	# 2) Upward melee slash contact_attack_rect hits BOTH airborne pogoing player (dy = -85px) AND grounded player (dy = +40px).
	for probe in [
		["moss_larva", "larva_snap"],
		["bellroot_acolyte", "root_staff"],
		["erasure_bailiff", "bailiff_cleave"],
		["ash_banner_imp", "imp_flurry"],
		["echo_pilgrim_commander_minor", "minor_lances"],
		["wax_lancer", "wax_high"],
		["obsidian_spearman", "obsidian_raise"],
	]:
		var actor := _make_enemy(stage, {"id": "aa_hit_" + probe[0], "kind": probe[0], "hp": 10})
		actor.global_position = Vector2(400.0, 300.0)
		actor.spawn_position = actor.global_position
		actor.direction = 1
		actor.attack_direction = 1
		actor.state = "active"
		var cmd := _command(actor, probe[1])
		actor.active_attack = cmd
		# Airborne pogo position above enemy front
		target.hits = 0
		target.global_position = Vector2(448.0, 215.0) # dy = -85px
		actor.attack_has_hit = false
		actor._try_damage_player(cmd)
		check(target.hits == 1, "%s/%s anti-air hitbox wounds airborne pogo player at dy=-85px" % [probe[0], probe[1]])
		# A second position within this release must not bypass its shared wound receipt.
		if bool(cmd.get("share_body_and_strike_full_cycle", false)):
			target.global_position = Vector2(448.0, 340.0)
			actor.attack_has_hit = false
			actor._try_damage_player(cmd)
			check(target.hits == 1, "%s/%s airborne and ground samples in one release share one wound" % [probe[0], probe[1]])
		# Grounded hitbox geometry is a separate release, not a second hit in the same move.
		target.hits = 0
		target.global_position = Vector2(448.0, 340.0) # dy = +40px
		actor._begin_attack(cmd)
		actor.state = "active"
		actor.attack_direction = 1
		actor._try_damage_player(cmd)
		check(target.hits == 1, "%s/%s still wounds grounded player on floor plane" % [probe[0], probe[1]])
		actor.free()

	stage.queue_free()
	await _frames(2)


func _verify_dual_slot_squad_coordination(_catalog: Dictionary) -> void:
	var stage := Node2D.new()
	root.add_child(stage)
	var target := ProbeTarget.new()
	target.global_position = Vector2(400.0, 300.0)
	target.add_to_group("player")
	stage.add_child(target)
	await _frames(1)

	var melee_a := _make_enemy(stage, {"id": "sq_melee_a", "kind": "gear_sentinel", "hp": 5})
	var melee_b := _make_enemy(stage, {"id": "sq_melee_b", "kind": "gear_sentinel", "hp": 5})
	var melee_c := _make_enemy(stage, {"id": "sq_melee_c", "kind": "moss_larva", "hp": 4})
	var flyer_a := _make_enemy(stage, {"id": "sq_flyer_a", "kind": "bronze_moth", "hp": 4})
	var ranged_b := _make_enemy(stage, {"id": "sq_ranged_b", "kind": "kneeling_crossbowman", "hp": 11})

	melee_a.global_position = Vector2(345.0, 300.0)
	melee_b.global_position = Vector2(455.0, 300.0)
	melee_c.global_position = Vector2(355.0, 300.0)
	flyer_a.global_position = Vector2(240.0, 220.0)
	ranged_b.global_position = Vector2(610.0, 300.0)

	# Put 2 ground melee attackers into active/windup (stagger window initially < 0.28s).
	melee_a.state = "active"
	melee_b.state = "windup"
	melee_b.windup_elapsed = 0.10

	melee_c.attack_desire = 3.0
	flyer_a.attack_desire = 3.0
	ranged_b.attack_desire = 3.0

	check(not melee_c._try_start_attack(target) and melee_c.waiting_for_turn and melee_c.last_ai_decision == "wait_turn",
		"3rd ground melee enemy waits its turn when 2 ground melee slots are full")
	check(not flyer_a._try_start_attack(target) and not flyer_a.waiting_for_turn and flyer_a.last_ai_decision == "stagger_hold",
		"aerial/ranged companion has an open independent slot (waiting_for_turn=false) but respects 0.28s stagger window")

	# Advance ground ally windup past ATTACK_STAGGER_WINDOW (0.28s): flyer_a immediately launches ranged cover!
	melee_b.windup_elapsed = 0.30
	check(flyer_a._try_start_attack(target) and flyer_a.state == "windup" and not flyer_a.waiting_for_turn,
		"aerial/ranged companion attacks concurrently in its independent slot after 0.28s stagger")

	# With flyer_a occupying the 1 aerial/ranged slot, a 2nd ranged enemy waits its turn!
	flyer_a.windup_elapsed = 0.35
	check(not ranged_b._try_start_attack(target) and ranged_b.waiting_for_turn and ranged_b.last_ai_decision == "wait_turn",
		"2nd aerial/ranged enemy waits its turn when the 1 ranged slot is occupied")

	# Freeing flyer_a opens the ranged slot for ranged_b even while both ground melee enemies remain busy!
	flyer_a._cancel_attack_effects()
	flyer_a._clear_telegraph()
	flyer_a.state = "patrol"
	check(ranged_b._try_start_attack(target) and ranged_b.state == "windup" and not ranged_b.waiting_for_turn,
		"freeing aerial/ranged slot lets stationary crossbowman fire while 2 ground melee allies stay engaged")

	stage.queue_free()
	await _frames(2)


func _verify_echo_afterimage_pulses(_catalog: Dictionary) -> void:
	var stage := Node2D.new()
	root.add_child(stage)
	var target := ProbeTarget.new()
	target.global_position = Vector2(400.0, 300.0)
	target.add_to_group("player")
	stage.add_child(target)
	await _frames(1)

	# 1) Non-echo species never spawns EchoAfterimagePulse.
	var normal := _make_enemy(stage, {"id": "non_echo", "kind": "moss_larva", "hp": 4})
	normal.global_position = Vector2(400.0, 300.0)
	normal.spawn_position = normal.global_position
	var snap := _command(normal, "larva_snap")
	normal._begin_attack(snap)
	normal._update_windup(float(snap.windup) + 0.01)
	check(REACTIVE.live_echo_pulses(normal).is_empty(), "non-echo creature emits no echo afterimage pulse")
	normal.free()

	# 2) Ground echo_* species (echo_moss_larva) leaves an in-place 0.45s delayed pulse at release origin while lunging away.
	var echo_larva := _make_enemy(stage, {"id": "echo_ground", "kind": "echo_moss_larva", "hp": 11})
	echo_larva.global_position = Vector2(400.0, 300.0)
	echo_larva.spawn_position = echo_larva.global_position
	echo_larva.set_platform_movement_bounds(200.0, 800.0)
	var burrow := _command(echo_larva, "echo_larva_burrow")
	var secondary_before := get_nodes_in_group(POLICY.SECONDARY_GROUP).size()
	var contact_before := get_nodes_in_group(POLICY.CONTACT_GROUP).size()

	target.global_position = Vector2(560.0, 300.0)
	echo_larva._begin_attack(burrow)
	check(REACTIVE.live_echo_pulses(echo_larva).is_empty(), "echo pulse is not spawned before attack release")
	echo_larva._update_windup(float(burrow.windup) + 0.01)
	var pulses := REACTIVE.live_echo_pulses(echo_larva)
	check(pulses.size() == 1 and echo_larva.owned_attack_effects.is_empty(),
		"ground echo release spawns 1 world-space EchoAfterimagePulse without polluting owned_attack_effects")
	var pulse: Node2D = pulses[0]
	pulse.set_physics_process(false)
	check(not bool(pulse.get("airborne_ring")) and pulse.z_index == POLICY.WARNING_Z and not pulse.z_as_relative,
		"ground echo warning ring uses WARNING_Z danger layer and ground ellipse mode")
	check(get_nodes_in_group(POLICY.SECONDARY_GROUP).size() == secondary_before
		and get_nodes_in_group(POLICY.CONTACT_GROUP).size() == contact_before,
		"echo danger warning consumes zero secondary/contact cosmetic budget")

	# Lunge moves echo_larva forward while pulse stays anchored at origin x=400.
	echo_larva._update_active(0.18)
	check(echo_larva.global_position.x > 430.0 and is_equal_approx(pulse.global_position.x, 400.0),
		"echo afterimage stays anchored at original release spot after creature lunges forward")

	# Place player onto the echo origin: safe during 0.45s warning, frozen under UI pause, wounds at >=0.45s!
	target.hits = 0
	target.global_position = Vector2(400.0, 326.0)
	target.ui_input_locked = true
	pulse._physics_process(0.60)
	check(is_zero_approx(float(pulse.get("age"))) and target.hits == 0, "UI lock freezes echo afterimage countdown and damage")
	target.ui_input_locked = false
	pulse._physics_process(0.30)
	check(target.hits == 0 and float(pulse.get("age")) < 0.45, "echo warning remains non-damaging before 0.45s delay")
	pulse._physics_process(0.16)
	check(target.hits == 1 and pulse.z_index == POLICY.DANGER_Z,
		"at 0.45s echo afterimage switches to DANGER_Z and wounds greedy player in origin ring once")
	pulse._physics_process(0.05)
	check(target.hits == 1, "echo burst does not double-hit on subsequent active frames")
	pulse._physics_process(0.30)
	check(bool(pulse.get("cancelled")) or pulse.is_queued_for_deletion(), "echo afterimage retires cleanly after burst window")
	echo_larva.free()

	# 3) Aerial echo_* species (echo_contract_scribe) uses airborne warning circle & cleans up on interruption / residency loss / respawn.
	var echo_scribe := _make_enemy(stage, {"id": "echo_air", "kind": "echo_contract_scribe", "hp": 12})
	echo_scribe.global_position = Vector2(420.0, 210.0)
	echo_scribe.spawn_position = echo_scribe.global_position
	var pages := _command(echo_scribe, "echo_scribe_pages")
	target.global_position = Vector2(620.0, 300.0)
	echo_scribe._begin_attack(pages)
	echo_scribe._update_windup(float(pages.windup) + 0.01)
	var air_pulses := REACTIVE.live_echo_pulses(echo_scribe)
	check(air_pulses.size() == 1 and bool(air_pulses[0].get("airborne_ring")),
		"aerial echo_contract_scribe spawns airborne concentric echo warning circle")
	echo_scribe.take_hit(1, -1)
	check(REACTIVE.live_echo_pulses(echo_scribe).is_empty(),
		"interrupting echo enemy before 0.45s cancels unarmed echo warning immediately")

	echo_scribe.state = "patrol"
	echo_scribe.cooldowns.clear()
	echo_scribe._begin_attack(pages)
	echo_scribe._update_windup(float(pages.windup) + 0.01)
	check(REACTIVE.live_echo_pulses(echo_scribe).size() == 1, "fresh attack spawns new echo pulse")
	var residency_pulse: Node2D = REACTIVE.live_echo_pulses(echo_scribe)[0]
	echo_scribe.set_meta("world_residency_active", false)
	residency_pulse._physics_process(0.016)
	check(bool(residency_pulse.get("cancelled")), "leaving world residency auto-cleans echo pulse")
	echo_scribe.set_meta("world_residency_active", true)
	echo_scribe.reset_for_respawn()
	check(REACTIVE.live_echo_pulses(echo_scribe).is_empty(), "reset_for_respawn clears all echo state and pulses")

	stage.queue_free()
	await _frames(2)
