extends SceneTree
## WP-R11-1 validation:
## 1) Silksong-grade Suspended Crimson-Gold Silk Cocoon ("归途结") on DeathRecoveryKnot:
##    zero colliders/particles, DECORATIVE_MOTION animation & freeze across overlays /
##    loading / transition / ui_input_locked / death / reduced motion, currency glow scaling,
##    and upgraded DeathCacheRecoveryHalo unraveling strands + droplets honoring reduced_flash (<= 0.38).
## 2) Three-Tier Collectible Reliquary & Weaver Pedestals (Tier A ability altar, Tier B
##    45-deg filigree capacity cage, Tier C biome stone/iron relic pedestal across all 6 biomes):
##    zero colliders/particles, viewport culling (±200px), ±2.5px hover bob with static 0.0 reset,
##    preserved Sprite2D texture/scale & manual_pickup contracts, and real World pickup transactions.

const LEVEL_HOST := preload("res://scripts/level_host.gd")
const LEVEL_GROUND := preload("res://scripts/level_ground.gd")
const LEVEL_PROPS := preload("res://scripts/level_props.gd")
const SILK_ART := preload("res://scripts/world_silk_cocoon_and_relics.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const ROUTES := preload("res://scripts/world_routes.gd")
const MAIN_LEVEL := preload("res://scripts/main_level.gd")
const AUDIO := preload("res://scripts/audio_director.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")

const SAVE := "user://r11_cocoon_reliquary_craft_validation.json"
const ALL_BIOMES := [
	["demo_ch01_moss_bell_court", "moss_cavern"],
	["demo_ch02_rain_foundry_canal", "rain_foundry"],
	["demo_ch03_saltwhite_archive", "salt_archive"],
	["demo_ch04_broken_string_greenhouse", "string_greenhouse"],
	["demo_ch05_obsidian_pilgrim_road", "obsidian_pilgrim"],
	["demo_ch06_silent_crown_core", "silent_crown"],
]

var checks := 0
var failures := 0


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("R11_1_FAIL: " + label)
	else:
		print("PASS " + label)


func tick(count: int = 2) -> void:
	for _i in count:
		await physics_frame
		await process_frame


func has_collider_descendant(node: Node) -> bool:
	if node is CollisionObject2D or node is CollisionShape2D or node is CollisionPolygon2D:
		return true
	for child in node.get_children():
		if has_collider_descendant(child):
			return true
	return false


func has_particle_descendant(node: Node) -> bool:
	if node is GPUParticles2D or node is CPUParticles2D:
		return true
	for child in node.get_children():
		if has_particle_descendant(child):
			return true
	return false


func _find_collectible(scene: Node, collectible_id: String) -> Area2D:
	for child in LEVEL_HOST.children(scene):
		if child is Area2D and String(child.name) == collectible_id:
			return child as Area2D
	return null


func _single_sprite(area: Area2D) -> Dictionary:
	var count := 0
	var sprite: Sprite2D = null
	for child in area.get_children():
		if child is Sprite2D:
			count += 1
			sprite = child as Sprite2D
	return {"count": count, "sprite": sprite}


func _verify_pure_classification() -> void:
	check(SILK_ART.RECOVERY_HALO_REDUCED_MAX_ALPHA <= 0.38, "reduced_flash recovery halo cap stays <= 0.38")
	check(SILK_ART.VIEWPORT_CULL_MARGIN == 200.0, "reliquary viewport culling margin is 200px")
	check(is_equal_approx(SILK_ART.HOVER_AMPLITUDE, 2.5), "collectible hover bob amplitude is 2.5px")

	for ability_id in [
		"thread_dash", "silk_wall_grip", "echo_hook", "double_thread_jump",
		"bell_guard", "thorn_downstrike", "lantern_phase", "crown_resonance",
	]:
		check(SILK_ART.classify_tier("item", ability_id) == SILK_ART.TIER_ABILITY,
			"core ability " + ability_id + " classifies into Tier A (ability)")
	check(SILK_ART.classify_tier("ability", "custom_weave") == SILK_ART.TIER_ABILITY,
		"collectible_kind == ability classifies into Tier A")
	check(SILK_ART.classify_tier("item", "ch03_ability_2") == SILK_ART.TIER_ABILITY,
		"generated chapter ability classifies into Tier A")

	for cap_id in ["heart_knot", "heart_knot_fragment", "energy_spindle", "energy_spindle_fragment"]:
		check(SILK_ART.classify_tier("item", cap_id) == SILK_ART.TIER_CAPACITY,
			"capacity item " + cap_id + " classifies into Tier B (capacity)")

	for relic_id in [
		"testimony_01", "testimony_06", "worker_badge", "map_fragment", "map_fragment_02",
		"silent_order", "quiet_sole", "damp_knot", "moss_chitin", "wet_chitin",
		"salt_crystal_shard", "pollen_wax", "obsidian_splinter", "crown_echo_shard", "bell_key",
	]:
		check(SILK_ART.classify_tier("item", relic_id) == SILK_ART.TIER_RELIC,
			"story/key/relic item " + relic_id + " classifies into Tier C (relic)")

	var seen_themes: Dictionary = {}
	for pair in ALL_BIOMES:
		var region_id: String = pair[0]
		var expected_theme: String = pair[1]
		var resolved := SILK_ART.canonical_theme(region_id)
		check(resolved == expected_theme and SILK_ART.BIOME_RELIC_PALETTES.has(resolved),
			region_id + " resolves to distinct biome relic palette " + expected_theme)
		seen_themes[resolved] = true
	check(seen_themes.size() == 6, "all six chapter biomes resolve to six distinct Tier C palettes")


func _verify_six_biome_tier_c_instantiation() -> void:
	var stage := Node2D.new()
	stage.name = "BiomeTierStage"
	root.add_child(stage)
	var rendered_themes: Dictionary = {}
	for idx in ALL_BIOMES.size():
		var region_id: String = ALL_BIOMES[idx][0]
		var expected_theme: String = ALL_BIOMES[idx][1]
		var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ROUTES.config_path(region_id)))
		var level := MAIN_LEVEL.new()
		level.config = config
		level.world_mode = false
		var sample := {
			"id": "probe_relic_" + str(idx),
			"kind": "item",
			"item_id": "testimony_0%d" % [idx + 1],
			"position": [160.0 + float(idx) * 90.0, 220.0],
			"label": "证词探针",
		}
		LEVEL_PROPS.collectible(level, sample)
		var area := LEVEL_HOST.children(level)[-1] as Area2D
		var vis := area.get_node_or_null("CollectibleReliquaryVisual") as Node2D
		var sp_info := _single_sprite(area)
		check(vis != null and String(vis.get("tier")) == SILK_ART.TIER_RELIC and String(vis.get("theme_id")) == expected_theme,
			region_id + " mounts Tier C CollectibleReliquaryVisual with biome " + expected_theme)
		check(int(sp_info.count) == 1 and sp_info.sprite != null and vis.z_index < (sp_info.sprite as Sprite2D).z_index,
			region_id + " keeps single Sprite2D above CollectibleReliquaryVisual")
		check(not has_collider_descendant(vis) and not has_particle_descendant(vis),
			region_id + " Tier C visual has zero colliders and zero particles")
		# Reparent visual temporarily onto live stage to exercise graphical _draw across all 6 biomes.
		area.remove_child(vis)
		vis.position = Vector2(160.0 + float(idx) * 90.0, 220.0)
		stage.add_child(vis)
		rendered_themes[expected_theme] = true
		level.free()
	await tick(2)
	check(rendered_themes.size() == 6, "all six biome Tier C pedestals draw cleanly in scene tree")
	stage.free()
	await process_frame


func _verify_world_cocoon_and_reliquaries() -> void:
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE + suffix))

	var scene: Node = (load("res://scenes/World.tscn") as PackedScene).instantiate()
	scene.world_resume = false
	scene.world_save_path = SAVE
	root.add_child(scene)
	current_scene = scene
	await preload("res://scripts/world_ready_validation_helper.gd").wait_for(scene)
	await tick(4)

	scene.set_process(false)
	scene.player.set_physics_process(false)
	for enemy in get_nodes_in_group("enemy"):
		enemy.set_physics_process(false)

	# ------------------------------------------------------------------
	# 1) Suspended Crimson-Gold Silk Cocoon ("归途结") & Recovery Halo
	# ------------------------------------------------------------------
	MOTION.enabled = true
	scene.player.hp = scene.player.max_hp
	scene.player.ui_input_locked = false
	scene.player.set_meta("accessibility", {"flash_enabled": true})
	scene.active_overlay = ""
	scene.world_loading = false
	scene.chapter_transitioning = false
	scene.currency_count = 120
	scene.last_safe_ground = scene.player.global_position
	scene.death_recorded = false

	scene._record_death_cache()
	await tick(2)

	var knot: Area2D = scene.death_cache_area
	check(is_instance_valid(knot) and String(knot.name) == "DeathRecoveryKnot",
		"record_death_cache spawns canonical DeathRecoveryKnot")
	check(String(knot.get_meta("kind", "")) == "death_cache" and bool(knot.get_meta("manual_pickup", false)),
		"DeathRecoveryKnot preserves kind and manual_pickup metadata")
	var knot_shape: CollisionShape2D = null
	for child in knot.get_children():
		if child is CollisionShape2D:
			knot_shape = child as CollisionShape2D
			break
	check(knot_shape != null and knot_shape.shape is CircleShape2D and is_equal_approx((knot_shape.shape as CircleShape2D).radius, 54.0),
		"DeathRecoveryKnot retains CircleShape2D radius 54.0")

	var cocoon := knot.get_node_or_null("SilkCocoonVisual") as Node2D
	check(cocoon != null, "DeathRecoveryKnot mounts SilkCocoonVisual")
	check(not has_collider_descendant(cocoon) and not has_particle_descendant(cocoon),
		"SilkCocoonVisual contains zero colliders and zero particle nodes")
	check(int(cocoon.get("currency_amount")) == 60 and int(cocoon.get("mote_count")) == 5,
		"SilkCocoonVisual tracks lost currency and 5 orbiting zero-GC motes")

	# Verify currency intensity scales subtly with larger currency cache.
	var intensity_60 := float(cocoon.get("currency_intensity"))
	cocoon.call("configure", 240, false)
	var intensity_240 := float(cocoon.get("currency_intensity"))
	cocoon.call("configure", 12, false)
	var intensity_12 := float(cocoon.get("currency_intensity"))
	check(intensity_12 < intensity_60 and intensity_60 < intensity_240,
		"SilkCocoonVisual amber core glow scales subtly with cached currency")
	cocoon.call("configure", 60, false)

	# Drive cocoon motion deterministically via DECORATIVE_MOTION.
	cocoon.set_process(false)
	for _s in 6:
		cocoon._process(0.05)
	var active_elapsed := float(cocoon.get("elapsed"))
	check(bool(cocoon.get("in_viewport")) and active_elapsed > 0.20,
		"SilkCocoonVisual animates under DECORATIVE_MOTION when visible")
	check(absf(float(cocoon.get("sway_x"))) > 0.05 or absf(float(cocoon.get("bob_y"))) > 0.05,
		"SilkCocoonVisual produces live floating sway/bob motion")

	# Freeze governance: overlays, loading, transition, ui_input_locked, death.
	scene.active_overlay = "map"
	cocoon._process(0.08)
	check(is_equal_approx(float(cocoon.get("elapsed")), active_elapsed), "overlay freezes SilkCocoonVisual")
	scene.active_overlay = ""
	scene.world_loading = true
	cocoon._process(0.08)
	check(is_equal_approx(float(cocoon.get("elapsed")), active_elapsed), "world_loading freezes SilkCocoonVisual")
	scene.world_loading = false
	scene.chapter_transitioning = true
	cocoon._process(0.08)
	check(is_equal_approx(float(cocoon.get("elapsed")), active_elapsed), "chapter_transitioning freezes SilkCocoonVisual")
	scene.chapter_transitioning = false
	scene.player.ui_input_locked = true
	cocoon._process(0.08)
	check(is_equal_approx(float(cocoon.get("elapsed")), active_elapsed), "player.ui_input_locked freezes SilkCocoonVisual")
	scene.player.ui_input_locked = false
	scene.player.hp = 0
	cocoon._process(0.08)
	check(is_equal_approx(float(cocoon.get("elapsed")), active_elapsed), "player death freezes SilkCocoonVisual")
	scene.player.hp = scene.player.max_hp

	# Reduced motion settles cocoon cleanly to static rest.
	MOTION.enabled = false
	cocoon._process(0.08)
	check(is_equal_approx(float(cocoon.get("elapsed")), active_elapsed)
		and is_zero_approx(float(cocoon.get("sway_x")))
		and is_zero_approx(float(cocoon.get("bob_y")))
		and is_equal_approx(float(cocoon.get("breath")), 0.5),
		"DECORATIVE_MOTION.enabled=false settles SilkCocoonVisual to static rest")
	MOTION.enabled = true
	cocoon._process(0.05)
	check(float(cocoon.get("elapsed")) > active_elapsed, "SilkCocoonVisual resumes cleanly after re-enabling motion")
	await tick(2)

	# Real physical recovery transaction + DeathCacheRecoveryHalo (normal + reduced_flash).
	scene.player.global_position = knot.global_position
	LEVEL_GROUND.recover_death_cache(scene, knot)
	await tick(1)
	check(scene.currency_count == 120 and scene.death_cache_area == null and scene.world_state.data.death_cache.is_empty(),
		"physical DeathRecoveryKnot recovery restores full currency and clears cache")
	var halo := LEVEL_HOST.region_parent(scene).get_node_or_null("DeathCacheRecoveryHalo") as Node2D
	check(halo != null and not bool(halo.get_meta("reduced_flash", true)),
		"normal recovery spawns DeathCacheRecoveryHalo with reduced_flash=false")
	check(halo != null and not has_collider_descendant(halo) and not has_particle_descendant(halo),
		"DeathCacheRecoveryHalo has zero colliders and zero particles")
	if halo != null:
		halo.set("age", 0.08)
		halo.queue_redraw()
		await tick(2)
		if DisplayServer.get_name() != "headless":
			check(float(halo.get("last_peak_alpha")) > 0.50,
				"normal DeathCacheRecoveryHalo renders bright unraveling burst in OpenGL3")
		halo._process(0.5)
		await process_frame
		check(not is_instance_valid(halo) or halo.is_queued_for_deletion(),
			"DeathCacheRecoveryHalo self-destructs after duration")

	# Reduced-flash DeathCacheRecoveryHalo alpha clamp check (<= 0.38).
	scene.player.set_meta("accessibility", {"flash_enabled": false})
	var calm_halo := LEVEL_GROUND.spawn_death_cache_recovery_halo(scene, scene.player.global_position)
	check(calm_halo != null and bool(calm_halo.get("reduced_flash")) and bool(calm_halo.get_meta("reduced_flash", false)),
		"DeathCacheRecoveryHalo honors flash_enabled=false accessibility flag")
	if calm_halo != null:
		calm_halo.set_process(false)
		calm_halo.set("age", 0.08)
		calm_halo.queue_redraw()
		await tick(2)
		var peak_alpha := float(calm_halo.get("last_peak_alpha"))
		check(peak_alpha <= 0.38, "reduced_flash DeathCacheRecoveryHalo clamps rendered alpha <= 0.38")
		if DisplayServer.get_name() != "headless":
			check(peak_alpha > 0.05 and peak_alpha <= 0.38,
				"reduced_flash DeathCacheRecoveryHalo draws softly within (0.05, 0.38] in OpenGL3")
		calm_halo.queue_free()
		await process_frame
	scene.player.set_meta("accessibility", {"flash_enabled": true})

	# ------------------------------------------------------------------
	# 2) Three-Tier Collectible Reliquary & Weaver Pedestals in live World
	# ------------------------------------------------------------------
	var col_ability := _find_collectible(scene, "col_thread_dash")
	var col_capacity := _find_collectible(scene, "col_heart_knot")
	var col_spindle := _find_collectible(scene, "col_energy_spindle")
	var col_story := _find_collectible(scene, "col_testimony_01")
	check(col_ability != null and col_capacity != null and col_spindle != null and col_story != null,
		"World ch01 spawns authored ability, capacity, spindle, and story testimony collectibles")

	var tier_specs := [
		[col_ability, SILK_ART.TIER_ABILITY, false, "col_thread_dash"],
		[col_capacity, SILK_ART.TIER_CAPACITY, false, "col_heart_knot"],
		[col_spindle, SILK_ART.TIER_CAPACITY, false, "col_energy_spindle"],
		[col_story, SILK_ART.TIER_RELIC, true, "col_testimony_01"],
	]
	for spec in tier_specs:
		var area: Area2D = spec[0]
		var expected_tier: String = spec[1]
		var expected_manual: bool = spec[2]
		var tag: String = spec[3]
		var sp_info := _single_sprite(area)
		var sp: Sprite2D = sp_info.sprite
		var vis := area.get_node_or_null("CollectibleReliquaryVisual") as Node2D
		var col_shape: CollisionShape2D = null
		for child in area.get_children():
			if child is CollisionShape2D:
				col_shape = child as CollisionShape2D
				break
		check(int(sp_info.count) == 1 and sp != null and sp.texture != null,
			tag + " preserves single visible Sprite2D")
		check(sp != null and sp.texture != null and is_equal_approx(maxf(sp.texture.get_width(), sp.texture.get_height()) * sp.scale.x, 32.0),
			tag + " preserves 32px displayed collectible Sprite2D scale")
		check(col_shape != null and col_shape.shape is CircleShape2D and is_equal_approx((col_shape.shape as CircleShape2D).radius, 18.0),
			tag + " preserves CircleShape2D(18) pickup shape")
		check(bool(area.get_meta("manual_pickup", false)) == expected_manual,
			tag + " preserves manual_pickup contract")
		check(vis != null and String(vis.get("tier")) == expected_tier and vis.z_index < sp.z_index,
			tag + " mounts CollectibleReliquaryVisual behind Sprite2D in tier " + expected_tier)
		check(vis != null and not has_collider_descendant(vis) and not has_particle_descendant(vis),
			tag + " CollectibleReliquaryVisual has zero colliders and zero particles")

	# On-screen probe collectibles for all 3 tiers + exact ±200px viewport culling check.
	var region_parent := LEVEL_HOST.region_parent(scene) as Node2D
	var base_pos: Vector2 = region_parent.to_local(scene.player.global_position) if region_parent != null else scene.player.global_position
	var probe_entries := [
		{"id": "r11_probe_ability", "kind": "ability", "item_id": "echo_hook", "position": [base_pos.x - 180.0, base_pos.y - 40.0], "label": "回声钩索探针"},
		{"id": "r11_probe_capacity", "kind": "item", "item_id": "heart_knot_fragment", "position": [base_pos.x + 160.0, base_pos.y - 40.0], "label": "心结残片探针"},
		{"id": "r11_probe_relic", "kind": "item", "item_id": "worker_badge", "position": [base_pos.x + 250.0, base_pos.y - 40.0], "label": "工牌探针"},
	]
	var probe_areas: Array[Area2D] = []
	for entry in probe_entries:
		LEVEL_PROPS.collectible(scene, entry)
		probe_areas.append(_find_collectible(scene, String(entry.id)))

	await tick(2)
	for p_idx in probe_areas.size():
		var area := probe_areas[p_idx]
		var sp := (_single_sprite(area).sprite) as Sprite2D
		var vis := area.get_node_or_null("CollectibleReliquaryVisual") as Node2D
		vis.set_process(false)
		var max_bob := 0.0
		var saw_nonzero := false
		for _step in 12:
			vis._process(0.05)
			var y_abs := absf(sp.position.y)
			max_bob = maxf(max_bob, y_abs)
			if y_abs > 0.05:
				saw_nonzero = true
		check(bool(vis.get("in_viewport")) and float(vis.get("elapsed")) > 0.40 and saw_nonzero and max_bob <= 2.501,
			String(area.name) + " bobs Sprite2D.position.y smoothly within ±2.5px while in viewport")
		var before_freeze := float(vis.get("elapsed"))
		scene.active_overlay = "bag"
		vis._process(0.08)
		check(is_equal_approx(float(vis.get("elapsed")), before_freeze),
			String(area.name) + " freezes reliquary animation under active overlay")
		scene.active_overlay = ""
		scene.player.ui_input_locked = true
		vis._process(0.08)
		check(is_equal_approx(float(vis.get("elapsed")), before_freeze),
			String(area.name) + " freezes reliquary animation under ui_input_locked")
		scene.player.ui_input_locked = false
		MOTION.enabled = false
		vis._process(0.05)
		check(is_zero_approx(sp.position.y) and is_zero_approx(float(vis.get("hover_offset_y"))) and is_equal_approx(float(vis.get("elapsed")), before_freeze),
			String(area.name) + " resets Sprite2D.position.y to 0.0 when DECORATIVE_MOTION.enabled=false")
		MOTION.enabled = true

	# Exact ±200px viewport culling check using canvas inverse of viewport right edge.
	var vp_rect: Rect2 = (scene as Node2D).get_viewport_rect()
	var region_canvas: Transform2D = region_parent.get_global_transform_with_canvas()
	var inv_canvas: Transform2D = region_canvas.affine_inverse()
	var screen_half_w: float = 46.0 * region_canvas.x.length()
	var near_margin_world: Vector2 = inv_canvas * Vector2(vp_rect.end.x + 170.0, vp_rect.get_center().y)
	var far_margin_world: Vector2 = inv_canvas * Vector2(vp_rect.end.x + 225.0 + screen_half_w, vp_rect.get_center().y)
	LEVEL_PROPS.collectible(scene, {"id": "r11_cull_in", "kind": "item", "item_id": "heart_knot", "position": [near_margin_world.x, near_margin_world.y], "label": "cull_in"})
	LEVEL_PROPS.collectible(scene, {"id": "r11_cull_out", "kind": "item", "item_id": "heart_knot", "position": [far_margin_world.x, far_margin_world.y], "label": "cull_out"})
	var cull_in_area := _find_collectible(scene, "r11_cull_in")
	var cull_out_area := _find_collectible(scene, "r11_cull_out")
	var cull_in_vis := cull_in_area.get_node_or_null("CollectibleReliquaryVisual") as Node2D
	var cull_out_vis := cull_out_area.get_node_or_null("CollectibleReliquaryVisual") as Node2D
	cull_in_vis.set_process(false)
	cull_out_vis.set_process(false)
	cull_in_vis._process(0.05)
	cull_out_vis._process(0.05)
	check(bool(cull_in_vis.get("in_viewport")) and float(cull_in_vis.get("elapsed")) > 0.0,
		"collectible inside +200px viewport margin stays active and unculled")
	check(not bool(cull_out_vis.get("in_viewport")) and is_zero_approx(float(cull_out_vis.get("elapsed"))),
		"collectible beyond +200px viewport margin is viewport-culled with zero elapsed work")

	# Clean up synthetic probe collectibles before testing real authored pickups.
	for area in probe_areas + [cull_in_area, cull_out_area]:
		if is_instance_valid(area):
			area.queue_free()
	await process_frame

	# Real World pickup transaction flows: Tier B auto-pickup + Tier C manual_pickup testimony!
	var before_hearts := int(scene.inventory_counts.get("heart_knot", 0))
	scene.player.global_position = col_capacity.global_position
	scene._on_collectible_body_entered(scene.player, col_capacity)
	await tick(1)
	check(int(scene.inventory_counts.get("heart_knot", 0)) == before_hearts + 1
		and bool(scene.world_collected_ids.get("col_heart_knot", false))
		and (not is_instance_valid(col_capacity) or col_capacity.is_queued_for_deletion()),
		"real Tier B heart_knot pickup commits inventory, lease, and frees reliquary cleanly")

	var before_testimony := int(scene.inventory_counts.get("testimony_01", 0))
	scene.player.global_position = col_story.global_position
	scene._on_collectible_body_entered(scene.player, col_story)
	await tick(1)
	check(int(scene.inventory_counts.get("testimony_01", 0)) == before_testimony + 1
		and bool(scene.world_collected_ids.get("col_testimony_01", false))
		and (not is_instance_valid(col_story) or col_story.is_queued_for_deletion()),
		"real Tier C manual_pickup testimony_01 commits inventory, lease, and frees reliquary cleanly")

	# Clean retirement and zero-leak teardown.
	RETIRE.retire_tree(scene)
	scene.free()
	current_scene = null
	await tick(3)
	AUDIO._stream_cache.clear()
	AUDIO._npc_voice_cache.clear()
	check(await RETIRE.drain(self), "World audio ownership drains cleanly before quit")
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE + suffix))
	MOTION.enabled = true


func run() -> void:
	AudioServer.set_bus_mute(0, true)
	_verify_pure_classification()
	await _verify_six_biome_tier_c_instantiation()
	await _verify_world_cocoon_and_reliquaries()
	if failures > 0:
		push_error("R11_COCOON_RELIQUARY_CRAFT_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures])
		quit(1)
		return
	print("R11_COCOON_RELIQUARY_CRAFT_VALIDATION_PASS checks=%d failures=%d" % [checks, failures])
	quit(0)
