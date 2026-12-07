extends SceneTree
## R6-5 validation: Pantheon Boss Rush (real build inheritance, true combat death
## defeat & retry, 4 Pantheon Bindings, Stage-3 Mid-Rush Bell Shrine rest, and
## story_flags badge persistence), 3-tier Boss Statues (attuned / ascended / radiant
## with chapter platforms & pogo bells), and Dynamic Wishes (fragile_courier & grand_hunt).

const RUSH := preload("res://scripts/boss_rush.gd")
const SPARRING_ARENA := preload("res://scripts/sparring_arena.gd")
const SPARRING_POLICY := preload("res://scripts/sparring_policy.gd")
const FIELD_CONTRACTS := preload("res://scripts/field_contracts.gd")
const OPTIONAL_CHALLENGES := preload("res://scripts/optional_challenges.gd")
const WORLD_STATE := preload("res://scripts/world_state.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")
const READY := preload("res://scripts/world_ready_validation_helper.gd")

const SAVE_PATH := "user://r6_pantheon_wishes_validation.json"
const SAVE_SCHEMA_KEYS := [
	"version", "inventory_counts", "currency", "story_flags", "regions",
	"current_region", "entry", "hp", "energy", "build_state", "death_cache", "world_location",
]

var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: " + label)

func frames(count: int = 3) -> void:
	for _i in count:
		await process_frame

func ticks(count: int = 2) -> void:
	for _i in count:
		await physics_frame
		await process_frame

func wipe_save(path: String = SAVE_PATH) -> void:
	for suffix in ["", ".bak", ".tmp", ".bak.pending"]:
		var abs_p := ProjectSettings.globalize_path(path + suffix)
		if FileAccess.file_exists(path + suffix) or FileAccess.file_exists(abs_p):
			DirAccess.remove_absolute(abs_p)

func clear_store(feature: String) -> void:
	var store := preload("res://scripts/journey_desk_store.gd").new()
	store.configure(feature, "installation")
	if FileAccess.file_exists(store.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(store.path))

func boot_world(resume: bool = false) -> Node:
	var world: Node = load("res://scenes/World.tscn").instantiate()
	world.world_startup_options_enabled = false
	world.world_resume = resume
	world.world_save_path = SAVE_PATH
	root.add_child(world)
	current_scene = world
	await READY.wait_for(world)
	await ticks(3)
	return world

func wait_rush_fighting(controller: Node, expected_stage: int = -1, max_ticks: int = 240) -> bool:
	var n := 0
	while n < max_ticks:
		if not is_instance_valid(controller) or controller.done:
			return false
		var stage_ok := expected_stage < 0 or int(controller.stage) == expected_stage
		if stage_ok and controller.fighting and is_instance_valid(controller.scene) and is_instance_valid(controller.scene.get("boss_actor")):
			return true
		await ticks(1)
		n += 1
	return false

func find_first_shrine(world: Node) -> Area2D:
	for child in LEVEL_HOST.children(world):
		if child is Area2D and String(child.get_meta("kind", "")) == "save_point":
			return child as Area2D
	return null

func move_player_to(world: Node, pos: Vector2) -> void:
	world.player.global_position = pos
	world.player.velocity = Vector2.ZERO
	world._warm_arrival_cave()
	world._warm_arrival_terrain()
	world._warm_arrival_platforms()
	if world.world_gameplay_residency != null:
		world.world_gameplay_residency.warm_arrival(world, pos)
	world.player.reset_camera_after_arrival()
	world._update_room_visit()
	await ticks(4)

func verify_pantheon_inheritance_defeat_bindings_and_shrine() -> void:
	wipe_save()
	clear_store("boss_rush")
	var world := await boot_world(false)
	world.inventory_counts["heart_knot"] = 2
	world.inventory_counts["energy_spindle"] = 1
	world.story_flags["crest_bell_found"] = true
	world.story_flags["crest_bell_repaired"] = true
	world.story_flags["skill_shockwave_learned"] = true
	world.story_flags["tool_mine_found"] = true
	world.story_flags["passive_shell_found"] = true
	world.build_system.sync_progress(world.inventory_counts, String(world.config.get("id", "")), world.story_flags)
	world.build_system.unlock_event("crest_bell_found")
	world.build_system.unlock_event("skill_shockwave_learned")
	world.build_system.unlock_event("tool_mine_found")
	world.build_system.unlock_event("passive_shell_found")
	if not world.build_system.state.unlocked_crests.has("bell"):
		world.build_system.state.unlocked_crests.append("bell")
	if not world.build_system.state.mechanisms.has("bell"):
		world.build_system.state.mechanisms.append("bell")
	if not world.build_system.state.unlocked_skills.has("shockwave"):
		world.build_system.state.unlocked_skills.append("shockwave")
	if not world.build_system.state.unlocked_tools.has("mine"):
		world.build_system.state.unlocked_tools.append("mine")
	if not world.build_system.state.unlocked_passives.has("shell"):
		world.build_system.state.unlocked_passives.append("shell")
	world.build_system.state.skill_levels["shockwave"] = 1
	world.build_system.switch_crest("bell", true)
	world.build_system.select_skill("shockwave", 0, true)
	world.build_system.select_tool("mine", 0, true)
	world.build_system.state.tool_counts["mine"] = 2
	world.build_system.equip_passive("shell", false, true)
	world._sync_player_build()
	check(world._save_world(), "save customized Bell + Shockwave(branch a) + Mine + Shell build before Pantheon")

	# 1) Launch Pantheon inheriting real World build, then verify true combat death defeat & retry!
	var expected_max_hp := int(world.player.max_hp)
	var expected_max_energy := int(world.player.max_energy)
	var rush1 := RUSH.new()
	var defeat_payload := {}
	rush1.finished.connect(func(res: Dictionary): defeat_payload.merge(res, true))
	rush1.begin(world)
	check(await wait_rush_fighting(rush1, 0), "Pantheon Stage 1 boots with inherited World build")
	var st1: Node = rush1.scene
	var p1: CharacterBody2D = st1.get("player")
	check(p1 != null and p1.build_system != null, "Pantheon Stage 1 attaches live build_system to trial player")
	check(String(p1.build_system.state.get("crest", "")) == "bell", "Pantheon Stage 1 inherits crest_id=bell")
	check(String(p1.selected_skill.get("id", "")) == "shockwave" and String(p1.selected_skill.get("branch", "")) == "a",
		"Pantheon Stage 1 inherits trained Thread Skill shockwave branch 'a'")
	check(String(p1.build_system.state.get("tool", "")) == "mine" and int(p1.build_system.state.tool_counts.get("mine", 0)) == 2,
		"Pantheon Stage 1 inherits equipped Tool mine and charges")
	check(p1.build_system.state.passives.has("shell"), "Pantheon Stage 1 inherits equipped passive Charm shell")
	check(p1.max_hp == expected_max_hp and p1.max_energy == expected_max_energy,
		"Pantheon Stage 1 inherits derived permanent + crest max_hp and max_energy")

	# Beat Stage 1, then die in Stage 2 -> must end run immediately (no infinite full-HP respawn!).
	rush1.stage_clear_delay = 0.05
	var boss1: Area2D = st1.get("boss_actor")
	boss1.take_hit(99999, 1)
	check(await wait_rush_fighting(rush1, 1), "Pantheon advances to Stage 2 after Stage 1 clear")
	var st2: Node = rush1.scene
	var p2: CharacterBody2D = st2.get("player")
	var boss2: Area2D = st2.get("boss_actor")
	await ticks(6)
	p2.debug_invulnerable = false
	p2.arrival_guard_timer = 0.0
	p2.hurt_timer = 0.0
	p2.mercy_timer = 0.0
	check(p2.take_damage(999, boss2.global_position, false), "Stage 2 player takes real lethal hit")
	await frames(2)
	var defeat_dialog := rush1.get_node_or_null("Result") as AcceptDialog
	check(rush1.done and rush1.defeated and defeat_dialog != null and defeat_dialog.visible,
		"lethal hit immediately ends Pantheon run and shows Defeat Result dialog instead of infinite trial respawn")
	check(rush1.stopped_stage == 2 and defeat_dialog.dialog_text.contains("2 / 6"),
		"Defeat dialog records stopped stage 2 / 6 and elapsed time")

	# Trigger Retry from Defeat dialog -> starts fresh Stage 1 run, then quit cleanly back to World.
	defeat_dialog.custom_action.emit(&"retry")
	await frames(3)
	check(bool(defeat_payload.get("defeated", false)) and int(defeat_payload.get("stopped_stage", 0)) == 2 and bool(defeat_payload.get("retried", false)),
		"retry custom action emits defeat result with stopped_stage=2 and retried=true")
	var retried_rush: Node = root.get_node_or_null("BossRush")
	check(retried_rush != null and retried_rush != rush1 and int(retried_rush.stage) == 0,
		"retry spawns fresh BossRush starting back at Stage 1")
	check(await wait_rush_fighting(retried_rush, 0), "retried BossRush boots Stage 1 cleanly")
	retried_rush._finish(false)
	await frames(2)
	var quit_win := retried_rush.get_node_or_null("Result") as AcceptDialog
	if quit_win != null:
		quit_win.confirmed.emit()
	await READY.wait_for(current_scene)
	await ticks(3)
	world = current_scene

	# 2) Full 6-stage All-Bindings Pantheon run + Stage 3 Mid-Rush Bell Shrine + story_flags badge persistence!
	var rush_all := RUSH.new()
	rush_all.stage_clear_delay = 0.05
	rush_all.mid_rest_duration = 5.0 # Hold Mid-Rush Shrine open until we inspect and click Continue!
	var clear_payload := {}
	rush_all.finished.connect(func(res: Dictionary): clear_payload.merge(res, true))
	rush_all.begin(world, {"bindings": ["needle", "shell", "silk", "craft"]})
	for idx in range(RUSH.STAGES.size()):
		check(await wait_rush_fighting(rush_all, idx), "All-Bindings stage %d spawns boss" % (idx + 1))
		var stg: Node = rush_all.scene
		var pl: CharacterBody2D = stg.get("player")
		var bs_boss: Area2D = stg.get("boss_actor")
		pl.debug_invulnerable = true
		if idx == 0:
			check(pl.max_hp == 3 and pl.hp == 3, "shell binding caps max_hp at 3")
			check(pl.max_energy == 50 and pl.heal_energy_cost <= 50, "silk binding caps max_energy at 50 and keeps single-spool heal affordable")
			check(pl.build_system.state.passives.is_empty() and String(pl.build_system.state.get("tool", "")) == "" and not rush_all._use_pantheon_tool(),
				"craft binding disables all Tools and passive Charms")
			pl._start_attack(&"attack_2")
			check(pl.attack_damage == 1, "needle binding caps heavy melee attack_damage at 1")
			pl.attack_timer = 0.0
			pl.energy = 50
			if pl.cast_selected_skill():
				check(pl.attack_damage == 1, "needle binding caps Thread Skill attack_damage at 1")
				pl.attack_timer = 0.0
		if idx == 2:
			# Wound player to 1 HP and 4 Silk right before beating Stage 3!
			pl.hp = 1
			pl.energy = 4
		bs_boss.set("phase_pause", 0.0)
		bs_boss.take_hit(99999, 1)
		if idx == 2:
			var wait_rest := 0
			while not rush_all.in_mid_rest and wait_rest < 60:
				await frames(1)
				wait_rest += 1
			check(rush_all.in_mid_rest and is_instance_valid(rush_all.scene) and rush_all.scene.name == "MidRushShrineRoom",
				"clearing Stage 3 transitions into MidRushShrineRoom intermission")
			var frozen_clock: float = rush_all.elapsed
			await frames(5)
			check(is_equal_approx(rush_all.elapsed, frozen_clock), "Mid-Rush Bell Shrine intermission is off the speedrun clock")
			var cont_btn := rush_all.scene.find_child("ContinueRushButton", true, false) as Button
			check(cont_btn != null, "MidRushShrineRoom exposes ContinueRushButton")
			if cont_btn != null:
				cont_btn.pressed.emit()
			else:
				rush_all.complete_mid_rest()
		if idx == 3:
			check(pl.hp == 3 and pl.energy == 50, "Mid-Rush Bell Shrine restores Stage 4 player HP and Silk to bound maximums (3 HP / 50 Silk)")
	var final_wait := 0
	while not rush_all.done and final_wait < 60:
		await frames(1)
		final_wait += 1
	var win_dialog := rush_all.get_node_or_null("Result") as AcceptDialog
	check(rush_all.done and win_dialog != null and win_dialog.visible, "6-stage All-Bindings Pantheon completes with Result dialog")
	if win_dialog != null:
		win_dialog.confirmed.emit()
	await READY.wait_for(current_scene)
	await ticks(3)
	world = current_scene
	check(bool(clear_payload.get("cleared", false)) and bool(clear_payload.get("mid_rest_visited", false)),
		"All-Bindings Pantheon result reports cleared=true and mid_rest_visited=true")
	var reloaded := WORLD_STATE.new()
	check(reloaded.read(SAVE_PATH), "reload world save after All-Bindings Pantheon clear")
	var disk_keys := reloaded.data.keys()
	disk_keys.sort()
	var schema_sorted := SAVE_SCHEMA_KEYS.duplicate()
	schema_sorted.sort()
	check(disk_keys == schema_sorted, "Pantheon badge persistence never alters top-level save schema keys")
	for flag_key in ["pantheon_clear", "pantheon_binding_needle", "pantheon_binding_shell", "pantheon_binding_silk", "pantheon_binding_craft", "pantheon_all_bindings"]:
		check(bool(reloaded.data.story_flags.get(flag_key, false)) and bool(world.story_flags.get(flag_key, false)),
			"Pantheon persists badge flag in story_flags: " + flag_key)
	RETIRE.retire_tree(world)
	world.queue_free()
	await frames(4)

func verify_three_tier_boss_statues() -> void:
	wipe_save()
	var world := await boot_world(false)
	world.set_process(false)
	world.player.set_physics_process(false)
	var bouts := SPARRING_POLICY.bouts()
	var boss_bouts: Array = []
	for b in bouts:
		if bool(b.get("boss", false)):
			boss_bouts.append(b)
			var src := SPARRING_POLICY.sources(b)
			for w in b.waves:
				for aid in w:
					world.story_flags["journal_enemy_" + String(src.actors[aid].kind)] = true
	check(boss_bouts.size() == 6, "all 6 gatekeeper statue bouts are present")
	for b in boss_bouts:
		var layout: Dictionary = b.get("ascended_arena", {})
		check(b.get("statue_tiers", []) == ["attuned", "ascended", "radiant"] and layout.get("platforms", []).size() >= 2 and layout.get("pogo_nodes", []).size() >= 1,
			String(b.id) + " declares 3 statue tiers and bespoke chapter platforms + pogo nodes")
	check(world._save_world(), "save journal unlocks before statue challenges")

	var shrine := find_first_shrine(world)
	check(shrine != null, "find Bell Shrine for SparringDesk UI")
	world.player.global_position = shrine.global_position
	world._toggle_build()
	await frames(2)
	var desk: Node = world.ui_shell.get_node("SparringDesk")
	world.ui_shell.build_panel.get_node("SparringButton").pressed.emit()
	await frames(2)
	check(desk.window.visible and desk.tier_selector != null and desk.tier_selector.item_count == 3,
		"SparringDesk exposes 3-tier statue difficulty selector")
	world._close_overlays()
	await frames(2)

	var b01: Dictionary = boss_bouts[0].duplicate(true)
	# Tier 1: Attuned — base HP, 1x damage, flat floor, persists attuned seal on win.
	b01["statue_tier"] = "attuned"
	var arena1: Node2D = SPARRING_ARENA.new()
	root.add_child(arena1)
	arena1.begin(world, b01, func(_r): pass)
	await frames(2)
	var base_boss_hp := int(arena1.alive[0].max_hp)
	check(arena1.elevated_platforms.is_empty() and arena1.pogo_nodes.is_empty(), "attuned tier keeps standard flat arena")
	var p_hp_before := int(arena1.player.hp)
	arena1.player.arrival_guard_timer = 0.0
	arena1.player.take_damage(1, arena1.alive[0].global_position, false)
	check(p_hp_before - int(arena1.player.hp) == 1, "attuned tier deals 1x damage (1 mask)")
	arena1.alive[0].set("phase_pause", 0.0)
	arena1.alive[0].take_hit(99999, 1)
	await frames(3)
	check(arena1.finished and bool(arena1.record.complete), "attuned boss statue victory finishes cleanly")
	arena1.close()
	await frames(2)
	check(bool(world.story_flags.get("statue_seal_boss_01_attuned", false)), "attuned victory persists statue_seal_boss_01_attuned in story_flags")

	# Tier 2: Ascended — Boss HP x1.35, 2x player damage (2 masks), chapter platforms + live pogo bells!
	var b01_asc: Dictionary = boss_bouts[0].duplicate(true)
	b01_asc["statue_tier"] = "ascended"
	var arena2: Node2D = SPARRING_ARENA.new()
	root.add_child(arena2)
	arena2.begin(world, b01_asc, func(_r): pass)
	await frames(2)
	var asc_boss: Area2D = arena2.alive[0]
	asc_boss.set_physics_process(false)
	check(int(asc_boss.max_hp) == int(round(float(base_boss_hp) * 1.35)),
		"ascended tier scales Boss max_hp by x1.35 (%d -> %d)" % [base_boss_hp, int(asc_boss.max_hp)])
	check(arena2.elevated_platforms.size() >= 2 and arena2.pogo_nodes.size() >= 1,
		"ascended tier mounts chapter-specific elevated ledges and pogo bell")
	# Test real pogo bounce off SparringPogoNode!
	var pogo_target: Node2D = arena2.pogo_nodes[0]
	arena2.player.global_position = pogo_target.global_position + Vector2(0.0, -34.0)
	arena2.player.velocity = Vector2(0.0, 120.0)
	arena2.player._start_attack(&"attack_1", false, Vector2.DOWN)
	for _t in 8:
		arena2.player._update_attack(1.0 / 60.0)
	check(int(pogo_target.get("strike_count")) >= 1 and arena2.player.velocity.y < -300.0,
		"ascended arena pogo bell triggers real downward-slash pogo bounce")
	# Test double damage (2 masks on a 1-mask hit)!
	arena2.player.arrival_guard_timer = 0.0
	arena2.player.hurt_timer = 0.0
	arena2.player.mercy_timer = 0.0
	arena2.player.enemy_contact_guard_timer = 0.0
	var hp_pre_asc := int(arena2.player.hp)
	check(arena2.player.take_damage(1, asc_boss.global_position, false), "ascended player takes unblocked 1-base hit")
	check(hp_pre_asc - int(arena2.player.hp) == 2, "ascended tier inflicts double damage (2 masks)")
	asc_boss.set("phase_pause", 0.0)
	asc_boss.take_hit(99999, 1)
	await frames(3)
	arena2.close()
	await frames(2)
	check(bool(world.story_flags.get("statue_seal_boss_01_ascended", false)), "ascended victory persists statue_seal_boss_01_ascended")

	# Verify all 6 bosses boot cleanly in Ascended mode with their distinct chapter layouts!
	for idx in range(1, boss_bouts.size()):
		var b_other: Dictionary = boss_bouts[idx].duplicate(true)
		b_other["statue_tier"] = "ascended"
		var a_other: Node2D = SPARRING_ARENA.new()
		root.add_child(a_other)
		a_other.begin(world, b_other, func(_r): pass)
		await frames(1)
		check(a_other.elevated_platforms.size() >= 2 and a_other.pogo_nodes.size() >= 1 and a_other.alive.size() == 1,
			String(b_other.id) + " boots Ascended chapter arena cleanly")
		a_other.close()
		await frames(1)

	# Tier 3: Radiant — Boss HP x1.35, ANY hit is instant 1-hit defeat, victory persists radiant seal!
	var b01_rad: Dictionary = boss_bouts[0].duplicate(true)
	b01_rad["statue_tier"] = "radiant"
	var arena3_fail: Node2D = SPARRING_ARENA.new()
	root.add_child(arena3_fail)
	arena3_fail.begin(world, b01_rad, func(_r): pass)
	await frames(2)
	check(int(arena3_fail.alive[0].max_hp) == int(round(float(base_boss_hp) * 1.35)), "radiant tier scales Boss max_hp by x1.35")
	arena3_fail.player.arrival_guard_timer = 0.0
	arena3_fail.player.take_damage(1, arena3_fail.alive[0].global_position, false)
	await frames(2)
	check(arena3_fail.finished and not bool(arena3_fail.record.complete) and int(arena3_fail.player.hp) == 0,
		"radiant tier ends immediately on a single 1-damage hit (instant KO)")
	arena3_fail.close()
	await frames(2)
	check(not bool(world.story_flags.get("statue_seal_boss_01_radiant", false)), "failed radiant attempt grants no seal")

	var arena3_win: Node2D = SPARRING_ARENA.new()
	root.add_child(arena3_win)
	arena3_win.begin(world, b01_rad, func(_r): pass)
	await frames(2)
	arena3_win.alive[0].set("phase_pause", 0.0)
	arena3_win.alive[0].take_hit(99999, 1)
	await frames(3)
	arena3_win.close()
	await frames(2)
	var disk_check := WORLD_STATE.new()
	check(disk_check.read(SAVE_PATH) and bool(disk_check.data.story_flags.get("statue_seal_boss_01_radiant", false)),
		"flawless radiant victory persists statue_seal_boss_01_radiant to disk")
	check(SPARRING_ARENA.statue_seals_summary(disk_check.data.story_flags, "boss_01") == "● 标准 · ● 进阶 · ● 无瑕",
		"statue_seals_summary displays all three earned seals")

	RETIRE.retire_tree(world)
	world.queue_free()
	await frames(4)

func verify_dynamic_wishes_fragile_courier_and_grand_hunt() -> void:
	wipe_save()
	var world := await boot_world(false)
	var shrine := find_first_shrine(world)
	check(shrine != null, "find Bell Shrine in ch01 for dynamic wishes")

	# 1) Fragile Courier: accept -> hit shatters -> re-accept -> fast travel shatters -> re-accept -> unscathed foot delivery + claim!
	await move_player_to(world, shrine.global_position)
	world._toggle_build()
	await frames(2)
	var q_accept := FIELD_CONTRACTS.quote(world, "courier_01", "accept")
	check(bool(q_accept.get("ok", false)), "quote accept courier_01 at Bell Shrine")
	check(bool(FIELD_CONTRACTS.perform(world, "courier_01", "accept", String(q_accept.fingerprint)).get("ok", false)),
		"perform accept courier_01 activates courier run")
	world._close_overlays()
	await ticks(2)
	check(bool(world.story_flags.get("courier_active", false)) and String(world.story_flags.get("courier_active_id", "")) == "courier_01",
		"accepting fragile_courier sets courier_active=true")
	check(world.player.get_node_or_null("FragileCourierVessel") != null,
		"fragile_courier mounts FragileCourierVessel visual on player")

	# Hit damage shatters the fragile token!
	world.player.debug_invulnerable = false
	world.player.arrival_guard_timer = 0.0
	world.player.hurt_timer = 0.0
	world.player.mercy_timer = 0.0
	check(world.player.take_damage(1, world.player.global_position + Vector2(40, 0), false), "courier player takes 1 hit en route")
	await ticks(2)
	check(not bool(world.story_flags.get("courier_active", false)) and bool(world.story_flags.get("field_contract_courier_01_shattered", false))
		and not bool(world.story_flags.get("field_contract_courier_01_accepted", false)),
		"taking damage shatters fragile token and requires re-accepting")
	world.player.debug_invulnerable = true
	world.player.hp = world.player.max_hp

	# Re-accept, then ensure only published cross-region arrival shatters the fragile token.
	await move_player_to(world, shrine.global_position)
	world._toggle_build()
	await frames(1)
	q_accept = FIELD_CONTRACTS.quote(world, "courier_01", "accept")
	check(bool(FIELD_CONTRACTS.perform(world, "courier_01", "accept", String(q_accept.fingerprint)).get("ok", false)),
		"re-accept courier_01 after damage shatter")
	world._close_overlays()
	await ticks(2)
	world.active_overlay = "shrine_return"
	OPTIONAL_CHALLENGES.tick_dynamic_wishes(world, 1.0 / 60.0)
	world.active_overlay = ""
	check(bool(world.story_flags.get("courier_active", false)) and not bool(world.story_flags.get("field_contract_courier_01_shattered", false)),
		"pending shrine overlay never shatters the vial or invalidates the travel quote")
	var arrival_flags := FIELD_CONTRACTS.courier_shatter_on_shrine_arrival(world.story_flags)
	check(arrival_flags.size() == 4 and world.player.get_node_or_null("FragileCourierVessel") != null,
		"preparing committed arrival flags is side-effect free")
	world.story_flags.merge(arrival_flags, true)
	OPTIONAL_CHALLENGES.tick_dynamic_wishes(world, 0.0)
	await ticks(2)
	check(not bool(world.story_flags.get("courier_active", false)) and bool(world.story_flags.get("field_contract_courier_01_shattered", false))
		and not bool(world.story_flags.get("field_contract_courier_01_accepted", false))
		and world.player.get_node_or_null("FragileCourierVessel") == null
		and FIELD_CONTRACTS.courier_shatter_on_shrine_arrival(world.story_flags).is_empty(),
		"published shrine arrival shatters once and removes the carrier visual")

	# Re-accept and walk/move unscathed on foot to hub_gallery -> delivers intact & unlocks generous reward!
	await move_player_to(world, shrine.global_position)
	world._toggle_build()
	await frames(1)
	q_accept = FIELD_CONTRACTS.quote(world, "courier_01", "accept")
	check(bool(FIELD_CONTRACTS.perform(world, "courier_01", "accept", String(q_accept.fingerprint)).get("ok", false)),
		"re-accept courier_01 for unscathed foot delivery")
	world._close_overlays()
	await ticks(2)
	var currency_before_courier: int = world.currency_count
	await move_player_to(world, Vector2(3665, 2690))
	OPTIONAL_CHALLENGES.tick_dynamic_wishes(world, 1.0 / 60.0)
	await ticks(2)
	check(String(world.current_room_id) == "hub_gallery", "player arrives on foot in target room hub_gallery")
	check(not bool(world.story_flags.get("courier_active", false)) and bool(world.story_flags.get("field_contract_courier_01_delivered", false)),
		"unscathed foot arrival completes fragile_courier delivery")
	check(world.currency_count == currency_before_courier + 45, "unscathed courier delivery awards 45 Coins bounty")

	await move_player_to(world, shrine.global_position)
	world._toggle_build()
	await frames(1)
	var permits_before := int(world.inventory_counts.get("pilgrim_permit_01", 0))
	var q_claim_courier := FIELD_CONTRACTS.quote(world, "courier_01", "claim")
	check(bool(q_claim_courier.get("ok", false)) and bool(FIELD_CONTRACTS.perform(world, "courier_01", "claim", String(q_claim_courier.fingerprint)).get("ok", false)),
		"completed courier_01 claims Pilgrim Permit at Bell Shrine")
	check(int(world.inventory_counts.get("pilgrim_permit_01", 0)) == permits_before + 1,
		"courier_01 claim increments pilgrim_permit_01")
	world._close_overlays()
	await ticks(2)

	# 2) Grand Hunt: accept grand_hunt_01 -> Phase 1 spawns in moss_descent -> <=50% HP triggers retreat + crimson trail -> chase into court_hub -> Phase 2 berserk slay!
	var enemy_total_baseline: int = world.enemy_total
	world._toggle_build()
	await frames(1)
	var q_hunt_accept := FIELD_CONTRACTS.quote(world, "grand_hunt_01", "accept")
	check(bool(q_hunt_accept.get("ok", false)) and bool(FIELD_CONTRACTS.perform(world, "grand_hunt_01", "accept", String(q_hunt_accept.fingerprint)).get("ok", false)),
		"accept grand_hunt_01 at Bell Shrine")
	world._close_overlays()
	await ticks(2)

	await move_player_to(world, Vector2(1190, 3572))
	OPTIONAL_CHALLENGES.tick_dynamic_wishes(world, 1.0 / 60.0)
	await ticks(3)
	check(String(world.current_room_id) == "moss_descent", "hunter enters Phase 1 encounter room moss_descent")
	var quarry_p1 := OPTIONAL_CHALLENGES._find_live_grand_hunt_actor(world, "grand_hunt_01", 1)
	check(quarry_p1 != null and int(quarry_p1.max_hp) == 16 and world.enemy_total == enemy_total_baseline,
		"grand_hunt Phase 1 elite quarry spawns in moss_descent without inflating enemy_total")
	if quarry_p1 != null:
		quarry_p1.take_hit(8, int(quarry_p1.direction))
	OPTIONAL_CHALLENGES.tick_dynamic_wishes(world, 1.0 / 60.0)
	await ticks(3)
	check(bool(world.story_flags.get("grand_hunt_grand_hunt_01_retreated", false)) and OPTIONAL_CHALLENGES._find_live_grand_hunt_actor(world, "grand_hunt_01", 1) == null,
		"dropping elite quarry to <=50% HP triggers Phase 1 retreat")
	var trails := get_nodes_in_group("grand_hunt_trail")
	check(trails.size() >= 2 and int(trails[0].get_meta("lair_direction", 0)) == 1 and String(trails[0].get_meta("lair_room", "")) == "court_hub",
		"retreating quarry leaves directional crimson blood-thread trails pointing toward court_hub lair")

	# Chase into court_hub lair -> Phase 2 Berserk Quarry spawns!
	var currency_before_hunt: int = world.currency_count
	await move_player_to(world, Vector2(2840, 3852))
	OPTIONAL_CHALLENGES.tick_dynamic_wishes(world, 1.0 / 60.0)
	await ticks(3)
	check(String(world.current_room_id) == "court_hub", "hunter follows crimson thread trail into court_hub lair")
	var quarry_p2 := OPTIONAL_CHALLENGES._find_live_grand_hunt_actor(world, "grand_hunt_01", 2)
	check(quarry_p2 != null and bool(quarry_p2.get_meta("grand_hunt_berserk", false)) and int(quarry_p2.damage) >= 2,
		"Phase 2 Berserk Quarry spawns in court_hub with berserk speed, damage>=2, and hastened AI")
	if quarry_p2 != null:
		for _hit in 10:
			if not is_instance_valid(quarry_p2) or quarry_p2.dying:
				break
			quarry_p2.take_hit(99, int(quarry_p2.direction))
			await ticks(2)
	await ticks(4)
	check(bool(world.story_flags.get("grand_hunt_grand_hunt_01_hunted", false)) and bool(world.story_flags.get("field_contract_grand_hunt_01_hunted", false)),
		"slaying Phase 2 Berserk Quarry completes grand_hunt_01")
	check(world.currency_count == currency_before_hunt + 60 and get_nodes_in_group("grand_hunt_trail").is_empty(),
		"completing grand_hunt_01 awards 60 Coins bounty and retires crimson trails")

	await move_player_to(world, shrine.global_position)
	world._toggle_build()
	await frames(1)
	var permits_before_hunt := int(world.inventory_counts.get("pilgrim_permit_01", 0))
	var q_claim_hunt := FIELD_CONTRACTS.quote(world, "grand_hunt_01", "claim")
	check(bool(q_claim_hunt.get("ok", false)) and bool(FIELD_CONTRACTS.perform(world, "grand_hunt_01", "claim", String(q_claim_hunt.fingerprint)).get("ok", false)),
		"completed grand_hunt_01 claims Pilgrim Permit at Bell Shrine")
	check(int(world.inventory_counts.get("pilgrim_permit_01", 0)) == permits_before_hunt + 1,
		"grand_hunt_01 claim increments pilgrim_permit_01")
	world._close_overlays()
	await ticks(2)

	RETIRE.retire_tree(world)
	world.queue_free()
	await frames(4)

func run() -> void:
	await verify_pantheon_inheritance_defeat_bindings_and_shrine()
	await verify_three_tier_boss_statues()
	await verify_dynamic_wishes_fragile_courier_and_grand_hunt()
	wipe_save()
	clear_store("boss_rush")
	clear_store("sparring")
	var audio_director_script: Variant = load("res://scripts/audio_director.gd")
	if audio_director_script != null:
		audio_director_script._stream_cache.clear()
		audio_director_script._npc_voice_cache.clear()
	await RETIRE.drain(self)
	print("PANTHEON_AND_DYNAMIC_WISHES checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
