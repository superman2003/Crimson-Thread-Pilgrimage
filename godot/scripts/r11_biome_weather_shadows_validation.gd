extends SceneTree
## WP-R11-4 validation:
## 1) Six-biome differentiated hand-drawn weather motifs, kinematics, player high-speed wake
##    deflection, Boss-room density reduction, and DecorativeMotion freeze rules in
##    WorldAtmosphereMotes (0 particle nodes, zero-GC SoA arrays).
## 2) Platform-ledge-clipped dual-umbra grounding contact shadows in WorldContactShadows
##    (no mid-air overhang past cliff brinks, crisp inner contact umbra when drop_distance < 18px,
##    smooth airborne penumbra widening/softening, land_timer squash, slope alignment, and
##    0 child nodes added to Player.sprite or EnemyActor).

const MOTES_SCRIPT := preload("res://scripts/world_atmosphere_motes.gd")
const SHADOWS_SCRIPT := preload("res://scripts/world_contact_shadows.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")
const AUDIO := preload("res://scripts/audio_director.gd")

const BIOMES := [
	"moss_cavern",
	"rain_foundry",
	"salt_archive",
	"string_greenhouse",
	"obsidian_pilgrim",
	"silent_crown",
]

var checks := 0
var failures := 0


class MockPlayer extends Node2D:
	var hp := 4
	var ui_input_locked := false
	var velocity := Vector2.ZERO
	var dash_timer := 0.0
	var land_timer := 0.0
	var grounded := true
	var floor_normal := Vector2.UP

	func is_on_floor() -> bool:
		return grounded

	func get_floor_normal() -> Vector2:
		return floor_normal


class MockEnemy extends Node2D:
	var dying := false
	var is_boss := false
	var ground_clearance := 36.0
	var body_size := Vector2(48.0, 60.0)
	var locomotion := "ground"


class MockHost extends Node2D:
	var world_loading := false
	var chapter_transitioning := false
	var active_overlay := ""
	var current_room_id := "room_a"
	var region_root: Node2D = null
	var player: MockPlayer

	func _init() -> void:
		player = MockPlayer.new()
		add_child(player)


func _initialize() -> void:
	call_deferred("run")


func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error("R11_BIOME_WEATHER_SHADOWS FAIL: " + label)


func _has_particle_node(node: Node) -> bool:
	if node is GPUParticles2D or node is CPUParticles2D:
		return true
	for child in node.get_children():
		if _has_particle_node(child):
			return true
	return false


func run() -> void:
	root.size = Vector2i(1280, 720)
	await _verify_six_biome_weather_and_wake()
	await _verify_ledge_clipped_dual_umbra_shadows()
	await _verify_live_world_integration()
	MOTION.enabled = true
	AUDIO._stream_cache.clear()
	AUDIO._npc_voice_cache.clear()
	check(await RETIRE.drain(self), "all audio streams and playback retire cleanly before exit")
	if failures > 0:
		push_error("R11_BIOME_WEATHER_SHADOWS_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures])
		quit(1)
		return
	print("R11_BIOME_WEATHER_SHADOWS_VALIDATION_PASS checks=%d failures=%d" % [checks, failures])
	quit(0)


func _verify_six_biome_weather_and_wake() -> void:
	var host := MockHost.new()
	root.add_child(host)
	var region_root := Node2D.new()
	region_root.name = "Region"
	region_root.set_meta(LEVEL_HOST.META, host)
	host.add_child(region_root)
	host.region_root = region_root
	var flat_stub := Node2D.new()
	flat_stub.name = "FlatMapArt"
	region_root.add_child(flat_stub)

	var sample_chapter := {
		"id": "r11_biome_weather_fixture",
		"boss": {"room_id": "boss_chamber"},
		"map_rooms": [{"id": "room_a"}, {"id": "boss_chamber"}],
	}

	var motes: Node2D = MOTES_SCRIPT.new()
	flat_stub.add_child(motes)
	motes.set_process(false)
	host.player.global_position = Vector2(640.0, 360.0)

	var seen_styles: Dictionary = {}
	var seen_motifs: Dictionary = {}
	var seen_secondary: Dictionary = {}
	var mean_speeds: Dictionary = {}
	var mean_spins: Dictionary = {}
	var primary_vy_sum: Dictionary = {}

	for biome in BIOMES:
		motes.configure(biome, sample_chapter)
		motes._process(0.05)
		await process_frame
		var profile: Dictionary = motes.biome_weather_profile()
		seen_styles[int(profile.style)] = true
		seen_motifs[String(profile.motif)] = true
		seen_secondary[String(profile.secondary_motif)] = true
		mean_speeds[biome] = float(profile.mean_speed)
		mean_spins[biome] = float(profile.mean_abs_spin)
		var vy_acc := 0.0
		var vy_cnt := 0
		for i in MOTES_SCRIPT.MOTE_COUNT:
			if motes._variant[i] == 0:
				vy_acc += motes._vy[i]
				vy_cnt += 1
		primary_vy_sum[biome] = vy_acc / float(maxi(vy_cnt, 1))
		check(String(motes.theme) == biome, biome + " configures active theme")
		check(motes.active_mote_count == 48 and motes.elapsed > 0.0, biome + " steps all 48 SoA motes")
		check(motes._angle.size() == 48 and motes._spin.size() == 48 and motes._stretch.size() == 48, biome + " allocates zero-GC angle/spin/stretch SoA arrays")
		check(not _has_particle_node(motes) and motes.get_child_count() == 1, biome + " uses zero particle nodes with only NearAtmosphereMotes child")
		var near_layer := motes.get_node_or_null("NearAtmosphereMotes") as Node2D
		check(near_layer != null and near_layer.z_index == 11 and not near_layer.z_as_relative, biome + " keeps NearAtmosphereMotes at absolute z=11")

	check(seen_styles.size() == 6, "all 6 biomes assign unique weather styles")
	check(seen_motifs.size() == 6 and seen_secondary.size() == 6, "all 6 biomes declare unique primary and secondary weather motifs")
	check(float(mean_speeds["rain_foundry"]) > float(mean_speeds["moss_cavern"]) * 4.0, "rain_foundry rain needles fall much faster than moss_cavern spores")
	check(float(mean_speeds["obsidian_pilgrim"]) > float(mean_speeds["salt_archive"]) * 3.0, "obsidian_pilgrim embers sweep much faster than salt_archive vellum")
	check(float(mean_spins["salt_archive"]) > float(mean_spins["moss_cavern"]) * 1.5, "salt_archive tumbling vellum spins faster than gentle moss_cavern spores")
	check(float(primary_vy_sum["silent_crown"]) < -10.0, "silent_crown harmonic silk-filaments ascend upward toward the Spire")
	check(float(primary_vy_sum["moss_cavern"]) < -4.0, "moss_cavern spores drift upward on thermal eddies")
	check(float(primary_vy_sum["rain_foundry"]) > 280.0, "rain_foundry primary rain needles drive briskly downward")

	# Verify player high-speed dash wake deflection on nearby foreground motes.
	motes.configure("string_greenhouse", sample_chapter)
	motes._process(0.05)
	var focus_pt: Vector2 = host.player.global_position + MOTES_SCRIPT.PLAYER_FOCUS_OFFSET
	var half := MOTES_SCRIPT.WRAP_SIZE * 0.5
	# Place 4 foreground motes right beside Jian's dash path (92px away from focus).
	for k in 4:
		var idx := MOTES_SCRIPT.MID_COUNT + k
		var target_world := focus_pt + Vector2(36.0 + float(k) * 14.0, -76.0 if (k % 2 == 0) else 76.0)
		var shifted_x := fposmod(target_world.x - (motes._camera_center.x - half.x), MOTES_SCRIPT.WRAP_SIZE.x)
		var shifted_y := fposmod(target_world.y - (motes._camera_center.y - half.y), MOTES_SCRIPT.WRAP_SIZE.y)
		motes._mx[idx] = fposmod(shifted_x + motes._camera_center.x * motes._parallax[idx], MOTES_SCRIPT.WRAP_SIZE.x)
		motes._my[idx] = fposmod(shifted_y + motes._camera_center.y * motes._parallax[idx], MOTES_SCRIPT.WRAP_SIZE.y)
		motes._swirl_x[idx] = 0.0
		motes._swirl_y[idx] = 0.0
	motes.wake_deflection_count = 0
	host.player.velocity = Vector2(780.0, 0.0)
	host.player.dash_timer = 0.14
	motes._process(0.05)
	check(motes.wake_deflection_count >= 4 and motes.swirl_energy() > 20.0, "player dash wake deflects nearby foreground motes with zero allocation")

	# Verify Boss-room 50% density reduction.
	host.current_room_id = "boss_chamber"
	motes._process(0.05)
	check(motes.active_mote_count == 24 and is_equal_approx(motes.active_density_scale, 0.5), "boss room reduces WorldAtmosphereMotes density to 24 (50%)")

	# Verify Obsidian Pilgrim Boss-room 50% density keeps 50/50 ember-to-ash ratio and bidirectional spin.
	motes.configure("obsidian_pilgrim", sample_chapter)
	host.current_room_id = "boss_chamber"
	motes._process(0.05)
	await process_frame
	var obs_profile: Dictionary = motes.biome_weather_profile()
	var ember_total := 0
	var ash_total := 0
	var ember_pos_spin := 0
	var ember_neg_spin := 0
	var ash_pos_spin := 0
	var ash_neg_spin := 0
	var mid_ember := 0
	var mid_ash := 0
	var near_ember := 0
	var near_ash := 0
	for i in MOTES_SCRIPT.MOTE_COUNT:
		if motes.active_density_scale < 0.75 and (i % 2 == 1):
			continue
		var is_ash: bool = motes._variant[i] == 1
		var spin_val: float = motes._spin[i]
		if is_ash:
			ash_total += 1
			if i < MOTES_SCRIPT.MID_COUNT:
				mid_ash += 1
			else:
				near_ash += 1
			if spin_val > 0.0:
				ash_pos_spin += 1
			elif spin_val < 0.0:
				ash_neg_spin += 1
		else:
			ember_total += 1
			if i < MOTES_SCRIPT.MID_COUNT:
				mid_ember += 1
			else:
				near_ember += 1
			if spin_val > 0.0:
				ember_pos_spin += 1
			elif spin_val < 0.0:
				ember_neg_spin += 1
	check(motes.active_mote_count == 24 and is_equal_approx(motes.active_density_scale, 0.5), "obsidian_pilgrim boss room reduces active motes to 24 (50%)")
	check(int(obs_profile.active_primary_count) == 12 and int(obs_profile.active_secondary_count) == 12, "obsidian_pilgrim boss room profile reports balanced 12 embers and 12 ash flakes")
	check(ember_total == 12 and ash_total == 12, "obsidian_pilgrim boss room retains 50/50 split of 12 embers and 12 cooling ash flakes (got %d/%d)" % [ember_total, ash_total])
	check(mid_ember == 8 and mid_ash == 8 and near_ember == 4 and near_ash == 4, "obsidian_pilgrim boss room preserves 50/50 ember-to-ash balance across mid and near layers")
	check(ember_pos_spin == 6 and ember_neg_spin == 6 and ash_pos_spin == 6 and ash_neg_spin == 6, "obsidian_pilgrim boss room preserves balanced bidirectional spin for both embers and ash")

	# Verify Salt Archive Boss-room primary vellum flakes also keep bidirectional spin.
	motes.configure("salt_archive", sample_chapter)
	host.current_room_id = "boss_chamber"
	motes._process(0.05)
	var salt_pos_spin := 0
	var salt_neg_spin := 0
	for i in MOTES_SCRIPT.MOTE_COUNT:
		if motes.active_density_scale < 0.75 and (i % 2 == 1):
			continue
		if motes._variant[i] == 0:
			if motes._spin[i] > 0.0:
				salt_pos_spin += 1
			elif motes._spin[i] < 0.0:
				salt_neg_spin += 1
	check(salt_pos_spin == 8 and salt_neg_spin == 8, "salt_archive boss room preserves bidirectional tumbling spin on surviving vellum flakes")

	host.current_room_id = "room_a"
	motes._process(0.05)
	check(motes.active_mote_count == 48 and is_equal_approx(motes.active_density_scale, 1.0), "returning to normal room restores 48 motes")

	# Verify every DecorativeMotion freeze contract (overlays, world_loading, chapter_transitioning, ui_input_locked, death, reduced motion).
	var frozen_elapsed: float = motes.elapsed
	var frozen_wake: int = motes.wake_deflection_count
	for overlay in ["bag", "map", "dialogue", "settings"]:
		host.active_overlay = overlay
		motes._process(0.08)
		check(is_equal_approx(motes.elapsed, frozen_elapsed) and motes.wake_deflection_count == frozen_wake, "overlay '%s' freezes elapsed and player wake" % overlay)
	host.active_overlay = ""
	host.world_loading = true
	motes._process(0.08)
	check(is_equal_approx(motes.elapsed, frozen_elapsed), "world_loading freezes elapsed")
	host.world_loading = false
	host.chapter_transitioning = true
	motes._process(0.08)
	check(is_equal_approx(motes.elapsed, frozen_elapsed), "chapter_transitioning freezes elapsed")
	host.chapter_transitioning = false
	host.player.ui_input_locked = true
	motes._process(0.08)
	check(is_equal_approx(motes.elapsed, frozen_elapsed), "player.ui_input_locked freezes elapsed")
	host.player.ui_input_locked = false
	host.player.hp = 0
	motes._process(0.08)
	check(is_equal_approx(motes.elapsed, frozen_elapsed), "player death freezes elapsed")
	host.player.hp = 4
	MOTION.enabled = false
	motes._process(0.08)
	check(is_equal_approx(motes.elapsed, frozen_elapsed) and is_zero_approx(motes.swirl_energy()) and motes.wake_deflection_count == frozen_wake, "DECORATIVE_MOTION=false freezes elapsed, clears swirl, and blocks wake deflection")
	check(not motes.visible and not (motes.get_node("NearAtmosphereMotes") as Node2D).visible, "DECORATIVE_MOTION=false hides both background and foreground mote layers")
	MOTION.enabled = true
	motes._process(0.05)
	check(motes.visible and (motes.get_node("NearAtmosphereMotes") as Node2D).visible and motes.elapsed > frozen_elapsed, "re-enabling DECORATIVE_MOTION restores mote layers and resumes elapsed")

	host.free()
	await process_frame


func _verify_ledge_clipped_dual_umbra_shadows() -> void:
	var host := MockHost.new()
	root.add_child(host)
	var region_root := Node2D.new()
	region_root.name = "Region"
	region_root.set_meta(LEVEL_HOST.META, host)
	host.add_child(region_root)
	host.region_root = region_root

	# Create a real physics platform spanning x in [100, 300], top surface y = 200.
	var plat := StaticBody2D.new()
	plat.collision_layer = 1
	plat.collision_mask = 0
	plat.position = Vector2(200.0, 212.0)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(200.0, 24.0)
	shape.shape = rect
	plat.add_child(shape)
	region_root.add_child(plat)

	var shadows: Node2D = SHADOWS_SCRIPT.new()
	shadows.configure("moss_cavern", {"id": "r11_shadow_fixture"})
	region_root.add_child(shadows)
	shadows.set_process(false)

	# Allow 2D physics server to register the StaticBody2D collider.
	await physics_frame
	await physics_frame

	check(SHADOWS_SCRIPT.shadow_texture() != null and SHADOWS_SCRIPT.umbra_texture() != null, "WorldContactShadows builds both outer penumbra and inner contact umbra textures")
	check(not shadows.z_as_relative and shadows.z_index == -1, "WorldContactShadows sits at absolute z=-1")

	# 1. Center of platform (grounded, unclipped, strong dual-umbra).
	host.player.global_position = Vector2(200.0, 200.0)
	host.player.grounded = true
	host.player.land_timer = 0.0
	host.player.floor_normal = Vector2.UP
	shadows.sync_shadows()
	await process_frame
	var rest_umbra_alpha: float = shadows.last_player_umbra_alpha
	check(not shadows.last_player_ledge_clipped, "center of platform keeps shadow unclipped")
	check(is_equal_approx(shadows.last_player_shadow_size.x, 44.0) and is_equal_approx(shadows.last_player_shadow_alpha, 0.60), "grounded player on open floor preserves full 44px penumbra and 0.60 peak alpha")
	check(rest_umbra_alpha > 0.55 and shadows.last_player_umbra_size.x > 16.0 and shadows.last_player_umbra_size.x < shadows.last_player_shadow_size.x * 0.70, "grounded player renders tighter, darker inner contact umbra beneath feet")

	# 2. Landing squash (land_timer > 0 widens shadow and deepens contact umbra).
	host.player.land_timer = 0.12
	shadows.sync_shadows()
	check(shadows.last_player_shadow_size.x > 46.0 and shadows.last_player_shadow_size.y < 11.0, "land_timer squashes contact shadow wider and flatter")
	check(shadows.last_player_umbra_alpha > rest_umbra_alpha + 0.04, "land_timer deepens inner contact umbra on foot plant")
	host.player.land_timer = 0.0

	# 3. Right ledge brink (player center at x=296, 4px inside cliff edge x=300).
	host.player.global_position = Vector2(296.0, 200.0)
	shadows.sync_shadows()
	var right_edge_x: float = shadows.last_player_shadow_pos.x + shadows.last_player_shadow_size.x * 0.5
	var right_umbra_x: float = shadows.last_player_shadow_pos.x + shadows.last_player_umbra_size.x * 0.5
	check(shadows.last_player_ledge_clipped, "standing on right brink triggers ledge clipping")
	check(shadows.last_player_shadow_size.x < 34.0 and shadows.last_player_shadow_pos.x < 296.0, "right brink trims shadow width and recenters onto solid ledge")
	check(right_edge_x <= 300.5 and right_umbra_x <= 300.5, "right brink shadow and umbra never overhang past cliff edge x=300 (got %.2f)" % right_edge_x)

	# 4. Center slightly past right brink (x=308 while back heel of 34px collider still rests on ledge).
	host.player.global_position = Vector2(308.0, 200.0)
	shadows.sync_shadows()
	var overhang_right_x: float = shadows.last_player_shadow_pos.x + shadows.last_player_shadow_size.x * 0.5
	check(shadows.last_player_ledge_clipped and shadows.last_player_shadow_size.x > 0.0 and shadows.last_player_shadow_size.x < 20.0, "heels-on-ledge posture trims shadow cleanly under planted heel")
	check(overhang_right_x <= 300.5, "heels-on-ledge shadow stays strictly inside solid edge x=300 (got %.2f)" % overhang_right_x)

	# 5. Left ledge brink (player center at x=104, 4px inside left edge x=100).
	host.player.global_position = Vector2(104.0, 200.0)
	shadows.sync_shadows()
	var left_edge_x: float = shadows.last_player_shadow_pos.x - shadows.last_player_shadow_size.x * 0.5
	check(shadows.last_player_ledge_clipped and shadows.last_player_shadow_pos.x > 104.0 and left_edge_x >= 99.5, "left brink trims and recenters shadow with zero left overhang (got %.2f)" % left_edge_x)

	# 6. Airborne dual-umbra transition (drop < 18px softens umbra; drop >= 18px clears umbra and widens/softens penumbra).
	host.player.global_position = Vector2(200.0, 192.0)
	host.player.grounded = false
	shadows.sync_shadows()
	check(shadows.last_player_drop_distance >= 7.0 and shadows.last_player_drop_distance < 18.0, "low hop drop distance measured inside <18px umbra zone")
	check(shadows.last_player_umbra_alpha > 0.05 and shadows.last_player_umbra_alpha < rest_umbra_alpha, "low hop (<18px) smoothly softens inner contact umbra")

	host.player.global_position = Vector2(200.0, 152.0)
	shadows.sync_shadows()
	check(is_zero_approx(shadows.last_player_umbra_alpha), "airborne jump (>=18px) clears inner contact umbra to 0.0")
	check(shadows.last_player_shadow_size.x > 46.0 and shadows.last_player_shadow_alpha > 0.10 and shadows.last_player_shadow_alpha < 0.55, "mid-jump outer penumbra widens and softens smoothly")

	host.player.global_position = Vector2(200.0, -100.0)
	shadows.sync_shadows()
	check(is_zero_approx(shadows.last_player_shadow_alpha) and is_zero_approx(shadows.last_player_umbra_alpha), "high airborne (>220px) fades contact shadow completely to 0.0")

	# 7. Slope angle alignment.
	host.player.global_position = Vector2(200.0, 200.0)
	host.player.grounded = true
	host.player.floor_normal = Vector2(0.38, -0.925).normalized()
	shadows.sync_shadows()
	check(shadows.active_shadow_count() >= 1 and absf(shadows._angles[0]) > 0.30, "contact shadow aligns cleanly with floor slope angle")
	host.player.floor_normal = Vector2.UP

	# 8. Enemy shadow on right brink is also ledge-clipped with zero overhang.
	var enemy := MockEnemy.new()
	enemy.add_to_group("enemy")
	enemy.global_position = Vector2(295.0, 164.0)
	region_root.add_child(enemy)
	shadows.sync_shadows()
	await process_frame
	check(shadows.active_shadow_count() >= 2, "collects grounded enemy shadow alongside player shadow")
	var enemy_center_x: float = shadows._centers[1].x
	var enemy_half_w: float = shadows._sizes[1].x * 0.5
	check(enemy_center_x + enemy_half_w <= 300.5, "enemy shadow at ledge brink clips cleanly to solid platform edge (got %.2f)" % (enemy_center_x + enemy_half_w))

	# 9. Airborne enemy near ledge during penumbra expansion (base_w=76 at x=261, drop=56px -> expanded desired_w=86.64px must not overhang x=300).
	enemy.body_size = Vector2(80.0, 60.0)
	enemy.ground_clearance = 36.0
	enemy.global_position = Vector2(261.0, 200.0 - 36.0 - 56.0)
	shadows.sync_shadows()
	await process_frame
	check(shadows.active_shadow_count() >= 2, "collects airborne near-ledge enemy shadow during penumbra expansion")
	var expand_center_x: float = shadows._centers[1].x
	var expand_w: float = shadows._sizes[1].x
	var expand_right_x := expand_center_x + expand_w * 0.5
	check(expand_w > 76.0 and expand_w < 86.0, "airborne near-ledge enemy expands left side while trimming right penumbra overhang (got width %.2f)" % expand_w)
	check(expand_right_x <= 300.0, "airborne near-ledge enemy expanded shadow never overhangs cliff edge x=300.0 (got %.2f)" % expand_right_x)
	check(expand_center_x < 261.0, "airborne near-ledge enemy expanded shadow recenters onto solid support")

	# 10. High-altitude enemy shadow contraction stays centered when contracted width fits inside ledge support.
	enemy.global_position = Vector2(266.0, 200.0 - 36.0 - 132.0)
	shadows.sync_shadows()
	await process_frame
	check(shadows.active_shadow_count() >= 2, "collects high-altitude contracted enemy shadow")
	var high_center_x: float = shadows._centers[1].x
	var high_w: float = shadows._sizes[1].x
	check(high_w > 50.0 and high_w < 68.0, "high-altitude enemy shadow contracts smoothly below base_w (got %.2f)" % high_w)
	check(absf(high_center_x - 266.0) <= 0.1, "high-altitude contracted enemy shadow stays centered under enemy without base_w clip drift (got %.2f)" % high_center_x)
	check(high_center_x + high_w * 0.5 <= 300.0, "high-altitude contracted enemy shadow stays inside cliff edge x=300.0")

	# 10b. High-altitude enemy closer to brink clips strictly to contracted span without base_w left drift.
	enemy.global_position = Vector2(285.0, 200.0 - 36.0 - 132.0)
	shadows.sync_shadows()
	await process_frame
	check(shadows.active_shadow_count() >= 2, "collects high-altitude brink enemy shadow")
	var high_edge_center_x: float = shadows._centers[1].x
	var high_edge_w: float = shadows._sizes[1].x
	var high_edge_left := high_edge_center_x - high_edge_w * 0.5
	var high_edge_right := high_edge_center_x + high_edge_w * 0.5
	check(high_edge_right <= 300.0, "high-altitude brink enemy shadow stays <= 300.0 (got %.2f)" % high_edge_right)
	check(absf(high_edge_left - (285.0 - high_w * 0.5)) <= 0.5, "high-altitude brink enemy shadow keeps exact contracted left edge (got %.2f vs %.2f)" % [high_edge_left, 285.0 - high_w * 0.5])

	host.free()
	await process_frame


func _verify_live_world_integration() -> void:
	var level: Node = load("res://scenes/Main.tscn").instantiate()
	level.config_path = "res://data/demo_ch01_moss_bell_court.json"
	root.add_child(level)
	await preload("res://scripts/world_ready_validation_helper.gd").wait_for(level)
	var region_parent: Node = LEVEL_HOST.region_parent(level)
	var motes := level.flat_map_art.get_node_or_null("WorldAtmosphereMotes") as Node2D
	var shadows := region_parent.get_node_or_null("WorldContactShadows") as Node2D
	check(motes != null and String(motes.biome_weather_profile().motif) == "moss_spores_bell_dust", "Ch1 Main.tscn mounts WorldAtmosphereMotes with moss_spores_bell_dust motif")
	check(shadows != null and not shadows.z_as_relative and shadows.z_index == -1, "Ch1 Main.tscn mounts WorldContactShadows on region_parent at z=-1")
	var sprite_before: int = level.player.sprite.get_child_count()
	var enemy_children_before: Dictionary = {}
	for node in get_nodes_in_group("enemy"):
		if is_instance_valid(node) and node is Node2D and LEVEL_HOST.owns(level, node):
			enemy_children_before[node.get_instance_id()] = node.get_child_count()
	shadows.sync_shadows()
	await process_frame
	await process_frame
	check(level.player.sprite.get_child_count() == 0 and sprite_before == 0, "WorldContactShadows and WorldAtmosphereMotes preserve 0 child nodes on Player.sprite")
	var enemy_unchanged := true
	for iid in enemy_children_before:
		var obj := instance_from_id(int(iid))
		if is_instance_valid(obj) and (obj as Node).get_child_count() != int(enemy_children_before[iid]):
			enemy_unchanged = false
			break
	check(enemy_unchanged, "WorldContactShadows adds 0 child nodes to live EnemyActor instances")
	check(shadows.active_shadow_count() >= 1, "Ch1 live world renders active contact shadows")
	RETIRE.retire_tree(level)
	level.queue_free()
	for _i in 3:
		await process_frame
