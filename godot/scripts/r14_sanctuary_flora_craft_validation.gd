extends SceneTree
## R14-5 validation: Sanctuary rest-shrine tallow candle & incense diorama craft,
## two-stage shrine warmth radial curve, and 6-biome blade-wind reactive flora.

const DIORAMA := preload("res://scripts/world_sanctuary_diorama.gd")
const SHRINE_PRES := preload("res://scripts/shrine_presentation.gd")
const FLORA := preload("res://scripts/world_reactive_flora.gd")
const DECORATIVE_MOTION := preload("res://scripts/decorative_motion.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const HAND_DRAWN_ART := preload("res://scripts/hand_drawn_assets.gd")
const AUDIO_RETIREMENT := preload("res://scripts/audio_retirement.gd")
const AUDIO_DIRECTOR := preload("res://scripts/audio_director.gd")

const ALL_THEMES := [
	"moss_cavern",
	"rain_foundry",
	"salt_archive",
	"string_greenhouse",
	"obsidian_pilgrim",
	"silent_crown",
]

const REQUIRED_PALETTE_KEYS := [
	"shadow",
	"warmth",
	"rug_body",
	"rug_deep",
	"rug_gold",
	"chain",
	"chain_hi",
	"wax",
	"glow",
]

var checks := 0
var failures := 0


class StubPlayer extends Node2D:
	var hp := 4
	var velocity := Vector2.ZERO
	var dash_timer := 0.0
	var attack_timer := 0.0
	var attack_vfx_started := false
	var current_attack := &"attack_1"
	var current_attack_direction := Vector2.RIGHT
	var active_skill: Dictionary = {}
	var facing := 1.0
	var ground_turn_time := 0.0
	var ui_input_locked := false
	var grounded := true

	func is_on_floor() -> bool:
		return grounded


class StubHost extends Node2D:
	var world_loading := false
	var chapter_transitioning := false
	var active_overlay := ""
	var player := StubPlayer.new()

	func _ready() -> void:
		add_child(player)


class StubFlatMapArt extends Node2D:
	var tex_stub: Texture2D
	var requested_paths: Array[String] = []

	func _texture(path: String) -> Texture2D:
		requested_paths.append(path)
		return tex_stub


func _initialize() -> void:
	call_deferred("run")


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("R14_SANCTUARY_FLORA_CRAFT " + label)


func _flush_draw() -> void:
	await process_frame
	if DisplayServer.get_name() != "headless":
		RenderingServer.force_draw(false)
		await process_frame


func _make_stub_texture(size_px: int = 128) -> ImageTexture:
	var img := Image.create(size_px, size_px, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.85, 0.80, 0.72, 1.0))
	return ImageTexture.create_from_image(img)


func _sample_manifest() -> Dictionary:
	var decors: Array = []
	for i in 6:
		decors.append({"region": [i * 16, 0, 16, 32]})
	var variants: Array = []
	for i in 12:
		variants.append({"region": [0, 0, 64, 32]})
	return {
		"decorations": decors,
		"variants": variants,
	}


func _sample_chapter(theme_id: String, wide: bool = false) -> Dictionary:
	var span_end := 2600.0 if wide else 720.0
	return {
		"id": "r14_fixture_" + theme_id,
		"save_points": [
			{"id": "save_test_shrine", "position": [260.0, 260.0], "hidden": false},
		],
		"npcs": [
			{"id": "npc_craft_artisan", "position": [540.0, 260.0], "role": "smith", "identity": "artisan"},
		],
		"terrain": [
			{"id": "t0", "surface": [[0.0, 300.0], [span_end, 300.0]]},
		],
		"platforms": [
			{"id": "p_shrine", "rect": [40.0, 300.0, 640.0, 32.0], "material": "moss_stone", "collision_role": "floor"},
			{"id": "p_over", "rect": [120.0, 180.0, 420.0, 30.0], "material": "bronze_bridge", "collision_role": "floor"},
			{"id": "p_far", "rect": [1200.0, 240.0, 560.0, 32.0], "material": "moss_stone", "collision_role": "floor"},
		],
		"cave_world": {
			"solid_rects": [[0.0, 0.0, 800.0, 32.0]],
		},
		"map_rooms": [
			{"id": "room_a", "layout_rect": [0.0, 0.0, 900.0, 420.0]},
		],
	}


func run() -> void:
	DECORATIVE_MOTION.enabled = true
	await _verify_shrine_presentation()
	await _verify_sanctuary_diorama()
	await _verify_reactive_flora()
	await _verify_live_first_court_integration()
	DECORATIVE_MOTION.enabled = true
	if failures == 0:
		print("R14_SANCTUARY_FLORA_CRAFT_VALIDATION_PASS checks=%d failures=0" % checks)
	else:
		print("R14_SANCTUARY_FLORA_CRAFT_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _verify_shrine_presentation() -> void:
	_check(SHRINE_PRES.FIRST_BELL_WARMTH_NODE == "FirstBellWarmth", "FIRST_BELL_WARMTH_NODE contract preserved")
	_check(SHRINE_PRES.SHRINE_WARMTH_NODE == "ShrineWarmth", "SHRINE_WARMTH_NODE contract preserved")
	_check(SHRINE_PRES.SHRINE_WARMTH_Z == -1, "SHRINE_WARMTH_Z remains -1")
	_check(SHRINE_PRES.SHRINE_PALETTES.size() == 6, "SHRINE_PALETTES covers all 6 regions")

	# Two-stage smooth radial gradient verification via actual texture pixels.
	var tex := SHRINE_PRES.warm_light_texture() as GradientTexture2D
	_check(tex != null and tex.width == 256 and tex.height == 256, "warm_light_texture upgrades to 256x256 GradientTexture2D")
	_check(tex != null and tex.fill == GradientTexture2D.FILL_RADIAL, "warm_light_texture uses radial fill")
	_check(tex != null and tex.gradient != null and tex.gradient.offsets.size() >= 6, "warm_light_texture uses multi-stop two-stage gradient")
	_check(tex != null and tex.gradient != null and tex.gradient.interpolation_mode == Gradient.GRADIENT_INTERPOLATE_CUBIC,
		"warm_light_texture uses smooth cubic interpolation")
	if tex != null:
		var img := tex.get_image()
		_check(img != null and img.get_width() == 256 and img.get_height() == 256, "warm_light_texture generates readable 256x256 image")
		if img != null:
			var core := img.get_pixel(128, 128)
			var inner := img.get_pixel(146, 128) # ~r=0.14
			var mid := img.get_pixel(177, 128)   # ~r=0.38
			var outer := img.get_pixel(226, 128) # ~r=0.77
			var rim := img.get_pixel(255, 128)   # r=1.0
			_check(core.a >= 0.60 and core.r > core.g and core.g > core.b and core.g >= 0.85,
				"stage-1 core has luminous warm golden-ivory color (%.2f,%.2f,%.2f,a=%.2f)" % [core.r, core.g, core.b, core.a])
			_check(mid.a >= 0.14 and mid.a <= 0.30 and mid.r > mid.g and mid.g > mid.b,
				"stage-2 mid-wash transitions cleanly to amber warmth (a=%.3f)" % mid.a)
			_check(rim.a <= 0.01, "outer radial rim feathers cleanly to zero hard edge (a=%.4f)" % rim.a)
			var monotonic := core.a >= inner.a - 0.004 and inner.a >= mid.a - 0.004 and mid.a >= outer.a - 0.004 and outer.a >= rim.a - 0.004
			_check(monotonic, "radial gradient alpha decays monotonically without banding spikes")
			# Check smoothness across every 4px sample along radius.
			var prev_a := core.a
			var smooth_ok := true
			for dx in range(4, 128, 4):
				var sa := img.get_pixel(128 + dx, 128).a
				if sa > prev_a + 0.012:
					smooth_ok = false
					break
				prev_a = sa
			_check(smooth_ok, "radial gradient curve is monotonically smooth at 4px intervals")

	# Single-child Area2D contract across FirstBell + all 6 themes (normal & hidden).
	var stage := Node2D.new()
	root.add_child(stage)
	var first_bell := Area2D.new()
	first_bell.name = SHRINE_PRES.FIRST_BELL_SHRINE
	var halo := Line2D.new()
	halo.name = "SavePointHalo"
	first_bell.add_child(halo)
	stage.add_child(first_bell)
	SHRINE_PRES.configure_shrine(first_bell, "moss_cavern", SHRINE_PRES.FIRST_COURT_REGION, false)
	_check(first_bell.get_child_count() == 2, "configure_shrine adds strictly one Sprite2D child to FirstBell Area2D")
	var fb_node := SHRINE_PRES.shrine_warmth_node(first_bell)
	_check(fb_node != null and String(fb_node.name) == "FirstBellWarmth" and fb_node.z_index == -1,
		"FirstBell warmth node keeps FirstBellWarmth name and z_index=-1")
	_check(SHRINE_PRES.has_shrine_warmth(first_bell), "has_shrine_warmth detects FirstBellWarmth")
	# Repeated configure_shrine must never add extra children.
	SHRINE_PRES.configure_shrine(first_bell, "moss_cavern", SHRINE_PRES.FIRST_COURT_REGION, false)
	_check(first_bell.get_child_count() == 2, "repeated configure_shrine adds zero extra Area2D children")
	var unlit_a := fb_node.modulate.a
	var unlit_scale := fb_node.scale
	var unlit_halo_a := halo.default_color.a
	var unlit_span := fb_node.texture.get_size() * fb_node.scale
	_check(unlit_scale == SHRINE_PRES.UNLIT_SCALE and is_equal_approx(unlit_span.x, 245.76) and is_equal_approx(unlit_span.y, 186.88),
		"unlit FirstBell warmth maintains intended 245.8x186.9px world-space span with 256x256 texture (got %.1fx%.1f)" % [unlit_span.x, unlit_span.y])
	_check(unlit_span.x >= 210.0 and unlit_span.x <= 300.0,
		"unlit FirstBell warmth world-space width stays within 210..300px envelope")
	SHRINE_PRES.set_shrine_lit(first_bell, true)
	var lit_span := fb_node.texture.get_size() * fb_node.scale
	_check(fb_node.scale == SHRINE_PRES.LIT_SCALE and is_equal_approx(lit_span.x, 289.28) and is_equal_approx(lit_span.y, 220.16),
		"lit FirstBell warmth maintains intended 289.3x220.2px world-space span with 256x256 texture (got %.1fx%.1f)" % [lit_span.x, lit_span.y])
	_check(lit_span.x >= 210.0 and lit_span.x <= 300.0,
		"lit FirstBell warmth world-space width stays within 210..300px envelope")
	_check(fb_node.modulate.a > unlit_a + 0.25 and fb_node.scale.x > unlit_scale.x and fb_node.scale.y > unlit_scale.y,
		"lit FirstBell expands and brightens two-stage warmth spill")
	_check(halo.default_color.a > unlit_halo_a + 0.15 and halo.default_color.r > halo.default_color.g and halo.scale == Vector2.ONE,
		"lit FirstBell halo warms steadily without scaling distortion")
	_check(is_equal_approx(first_bell.modulate.a, 1.0), "shrine Area2D alpha stays steady at 1.0")

	for theme_id in ALL_THEMES:
		var shrine := Area2D.new()
		shrine.name = "save_" + theme_id
		var ring := Line2D.new()
		ring.name = "SavePointHalo"
		shrine.add_child(ring)
		stage.add_child(shrine)
		SHRINE_PRES.configure_shrine(shrine, theme_id, "demo_other", false)
		var light := SHRINE_PRES.shrine_warmth_node(shrine)
		_check(shrine.get_child_count() == 2 and light != null and String(light.name) == "ShrineWarmth" and light.z_index == -1,
			theme_id + " shrine mounts single ShrineWarmth child at z=-1")
		var ua := light.modulate.a
		var uha := ring.default_color.a
		SHRINE_PRES.set_shrine_lit(shrine, true)
		var pal: Dictionary = SHRINE_PRES.shrine_palette(theme_id)
		var tint: Color = pal.tint
		_check(is_equal_approx(light.modulate.r, tint.r) and is_equal_approx(light.modulate.g, tint.g) and is_equal_approx(light.modulate.b, tint.b),
			theme_id + " warmth tint matches SHRINE_PALETTES")
		_check(light.modulate.a > ua + 0.25 and ring.default_color.a > uha + 0.15,
			theme_id + " lit warmth and halo brighten cleanly above unlit hush")
		# Hidden shrine contract check (unlit & lit world-space pixel span).
		SHRINE_PRES.configure_shrine(shrine, theme_id, "demo_other", true)
		var hidden_unlit_span := light.texture.get_size() * light.scale
		_check(shrine.get_child_count() == 2 and light.scale == SHRINE_PRES.HIDDEN_UNLIT_SCALE and is_equal_approx(hidden_unlit_span.x, 217.6) and is_equal_approx(hidden_unlit_span.y, 166.4) and hidden_unlit_span.x >= 210.0 and hidden_unlit_span.x <= 300.0,
			theme_id + " hidden unlit shrine keeps single warmth child and 217.6x166.4px compact spill")
		SHRINE_PRES.set_shrine_lit(shrine, true)
		var hidden_lit_span := light.texture.get_size() * light.scale
		_check(light.scale == SHRINE_PRES.HIDDEN_LIT_SCALE and is_equal_approx(hidden_lit_span.x, 250.88) and is_equal_approx(hidden_lit_span.y, 192.0) and hidden_lit_span.x >= 210.0 and hidden_lit_span.x <= 300.0,
			theme_id + " hidden lit shrine keeps 250.9x192.0px compact spill within 210..300px envelope")

	stage.queue_free()
	await process_frame


func _verify_sanctuary_diorama() -> void:
	for theme_id in ALL_THEMES:
		_check(DIORAMA.THEME_PALETTES.has(theme_id), "DIORAMA.THEME_PALETTES has " + theme_id)
		var pal: Dictionary = DIORAMA.THEME_PALETTES[theme_id]
		for req_key in REQUIRED_PALETTE_KEYS:
			_check(pal.has(req_key), "THEME_PALETTES[%s] preserves key %s" % [theme_id, req_key])
		_check(pal.has("amber_halo") and pal.has("incense"), "THEME_PALETTES[%s] provides amber_halo and incense" % theme_id)

	var stub_tex := _make_stub_texture(128)
	var manifest := _sample_manifest()
	var art_textures_before := HAND_DRAWN_ART.textures.size()

	var host := StubHost.new()
	root.add_child(host)
	var region_root := Node2D.new()
	region_root.name = "RegionRoot"
	region_root.set_meta(LEVEL_HOST.META, host)
	host.add_child(region_root)

	var flat := StubFlatMapArt.new()
	flat.name = "FlatMapArt"
	flat.tex_stub = stub_tex
	region_root.add_child(flat)

	var sibling_shrine := Area2D.new()
	sibling_shrine.name = "save_test_shrine"
	sibling_shrine.position = Vector2(260.0, 260.0)
	var shrine_ring := Line2D.new()
	shrine_ring.name = "SavePointHalo"
	sibling_shrine.add_child(shrine_ring)
	region_root.add_child(sibling_shrine)
	SHRINE_PRES.configure_shrine(sibling_shrine, "moss_cavern", "r14_fixture_moss_cavern", false)
	var shrine_children_before := sibling_shrine.get_child_count()

	# Test all 6 themes on WorldSanctuaryDiorama.
	for theme_id in ALL_THEMES:
		var chapter := _sample_chapter(theme_id)
		var diorama := DIORAMA.attach(flat, theme_id, chapter, manifest)
		_check(diorama != null and diorama.diorama_count() == 2, theme_id + " diorama builds for shrine + NPC")
		_check(diorama.carpet_count() >= 2, theme_id + " diorama builds woven carpets for shrine and NPC")
		_check(diorama.candle_cluster_count() >= 4, theme_id + " diorama builds clustered dripping tallow candles")
		_check(diorama.votive_bracket_count() >= 4, theme_id + " diorama builds forged sanctuary votive-bell brackets")
		_check(diorama.incense_censer_count() == 2, theme_id + " diorama places paired incense censers at rest shrine")
		_check(diorama.lit_shrine_count() == 0 and diorama.active_incense_count() == 0,
			theme_id + " unlit shrine keeps incense smoke curls quiescent")

		# Render unlit frame.
		await _flush_draw()
		var carpets_layer := diorama.get_node_or_null("SanctuaryCarpets")
		_check(carpets_layer != null and carpets_layer.last_incense_filaments_drawn == 0,
			theme_id + " unlit shrine draws 0 rising incense filaments")

		# Activate shrine via SHRINE_PRESENTATION -> notifies diorama automatically without mutating Area2D children.
		SHRINE_PRES.set_shrine_lit(sibling_shrine, true)
		_check(diorama.is_shrine_lit("save_test_shrine") and diorama.active_incense_count() == 2,
			theme_id + " lit shrine activates paired incense censers")
		_check(sibling_shrine.get_child_count() == shrine_children_before,
			theme_id + " diorama and lit transition cause zero Area2D child mutation")

		# Step 30Hz motion clock and render lit frame.
		diorama.set_process(false)
		diorama._process(0.05)
		await _flush_draw()
		_check(diorama.elapsed > 0.0, theme_id + " lit diorama advances 30Hz incense/candle clock when enabled")
		_check(carpets_layer != null and carpets_layer.last_incense_filaments_drawn == 4,
			theme_id + " lit shrine draws 4 rising incense-smoke curl filaments (got %d)" % (carpets_layer.last_incense_filaments_drawn if carpets_layer != null else -1))

		# Freeze check under DECORATIVE_MOTION.enabled = false and host pause overlays.
		var frozen_t: float = diorama.elapsed
		DECORATIVE_MOTION.enabled = false
		for _i in 3:
			diorama._process(0.05)
		_check(is_equal_approx(diorama.elapsed, frozen_t), theme_id + " DECORATIVE_MOTION off freezes incense & candle clock")
		DECORATIVE_MOTION.enabled = true
		host.active_overlay = "map"
		diorama._process(0.05)
		_check(is_equal_approx(diorama.elapsed, frozen_t), theme_id + " active_overlay freezes diorama clock")
		host.active_overlay = ""
		host.world_loading = true
		diorama._process(0.05)
		_check(is_equal_approx(diorama.elapsed, frozen_t), theme_id + " world_loading freezes diorama clock")
		host.world_loading = false
		host.player.hp = 0
		diorama._process(0.05)
		_check(is_equal_approx(diorama.elapsed, frozen_t), theme_id + " player death freezes diorama clock")
		host.player.hp = 4

		# Viewport culling & automatic camera-driven redraw check (zero manual queue_redraw()).
		if theme_id == "moss_cavern":
			var saved_xform := root.canvas_transform
			var backstage_layer := diorama.get_node_or_null("SanctuaryBackstage")
			var furnish_layer := diorama.get_node_or_null("SanctuaryFurnishings")
			var glow_layer := diorama.get_node_or_null("SanctuaryWarmGlow")

			# Mode A: DECORATIVE_MOTION.enabled == true.
			DECORATIVE_MOTION.enabled = true
			root.canvas_transform = Transform2D(0.0, Vector2(-14000.0, 0.0))
			var offscreen_t: float = diorama.elapsed
			diorama._process(0.05)
			await _flush_draw()
			_check(is_equal_approx(diorama.elapsed, offscreen_t), "offscreen sanctuary diorama skips clock updates")
			_check(backstage_layer.last_drawn_count == 0 and furnish_layer.last_drawn_count == 0 and carpets_layer.last_drawn_count == 0 and glow_layer.last_drawn_count == 0,
				"viewport culling automatically skips all 4 offscreen diorama layers via _process()")
			root.canvas_transform = saved_xform
			diorama._process(0.05)
			await _flush_draw()
			_check(backstage_layer.last_drawn_count > 0 and furnish_layer.last_drawn_count > 0 and carpets_layer.last_drawn_count > 0 and glow_layer.last_drawn_count > 0,
				"returning to viewport automatically resumes drawing all 4 diorama layers (DECORATIVE_MOTION=true)")

			# Mode B: DECORATIVE_MOTION.enabled == false (reduced-motion static mode).
			DECORATIVE_MOTION.enabled = false
			var static_t: float = diorama.elapsed
			root.canvas_transform = Transform2D(0.0, Vector2(-14000.0, 0.0))
			diorama._process(0.05)
			await _flush_draw()
			_check(is_equal_approx(diorama.elapsed, static_t), "reduced-motion offscreen pan keeps diorama clock frozen")
			_check(backstage_layer.last_drawn_count == 0 and furnish_layer.last_drawn_count == 0 and carpets_layer.last_drawn_count == 0 and glow_layer.last_drawn_count == 0,
				"reduced-motion viewport culling skips all 4 offscreen diorama layers via _process()")
			root.canvas_transform = saved_xform
			diorama._process(0.05)
			await _flush_draw()
			_check(is_equal_approx(diorama.elapsed, static_t), "reduced-motion return-to-viewport keeps diorama clock frozen")
			_check(backstage_layer.last_drawn_count > 0 and furnish_layer.last_drawn_count > 0 and carpets_layer.last_drawn_count > 0 and glow_layer.last_drawn_count > 0,
				"returning to viewport automatically resumes drawing all 4 diorama layers (DECORATIVE_MOTION=false)")

			# Mode C: Diorama spawned outside initial spawn camera, then camera travels to shrine.
			root.canvas_transform = Transform2D(0.0, Vector2(-14000.0, 0.0))
			var far_diorama := DIORAMA.attach(flat, theme_id, chapter, manifest)
			far_diorama.set_process(false)
			await _flush_draw()
			var far_back := far_diorama.get_node_or_null("SanctuaryBackstage")
			var far_furn := far_diorama.get_node_or_null("SanctuaryFurnishings")
			var far_carp := far_diorama.get_node_or_null("SanctuaryCarpets")
			var far_glow := far_diorama.get_node_or_null("SanctuaryWarmGlow")
			_check(far_back.last_drawn_count == 0 and far_furn.last_drawn_count == 0 and far_carp.last_drawn_count == 0 and far_glow.last_drawn_count == 0,
				"shrine diorama spawned outside initial viewport starts culled across all 4 layers")
			far_diorama._process(0.05)
			await _flush_draw()
			root.canvas_transform = saved_xform
			far_diorama._process(0.05)
			await _flush_draw()
			_check(far_back.last_drawn_count > 0 and far_furn.last_drawn_count > 0 and far_carp.last_drawn_count > 0 and far_glow.last_drawn_count > 0,
				"camera arrival reveals shrine diorama spawned offscreen across all 4 layers even in reduced-motion mode")
			flat.remove_child(far_diorama)
			far_diorama.free()
			DECORATIVE_MOTION.enabled = true

		# Reset shrine unlit before next theme.
		SHRINE_PRES.set_shrine_lit(sibling_shrine, false)
		_check(not diorama.is_shrine_lit("save_test_shrine") and diorama.active_incense_count() == 0,
			theme_id + " unlighting shrine extinguishes rising incense censers")
		flat.remove_child(diorama)
		diorama.free()

	_check(HAND_DRAWN_ART.textures.size() == art_textures_before, "WorldSanctuaryDiorama causes zero ART.textures growth")
	host.queue_free()
	await process_frame


func _verify_reactive_flora() -> void:
	_check(is_equal_approx(FLORA.VIEWPORT_MARGIN, 180.0), "FLORA.VIEWPORT_MARGIN remains 180.0")
	_check(FLORA.MAX_CLUSTERS == 220, "FLORA.MAX_CLUSTERS remains 220")
	_check(is_equal_approx(FLORA.MAX_LANDMARK_SKEW, 0.035), "FLORA.MAX_LANDMARK_SKEW remains 0.035")
	_check(FLORA.DETACHED_RING_SIZE == 24, "FLORA pre-allocated detached ring buffer has 24 slots")

	var host := StubHost.new()
	root.add_child(host)
	var region_root := Node2D.new()
	region_root.name = "FloraRegion"
	region_root.set_meta(LEVEL_HOST.META, host)
	host.add_child(region_root)

	var flat := Node2D.new()
	flat.name = "FlatMapArt"
	region_root.add_child(flat)
	var lm := Sprite2D.new()
	lm.name = "Landmark_bell_0"
	lm.texture = _make_stub_texture(64)
	lm.region_enabled = true
	lm.region_rect = Rect2(0, 0, 64, 64)
	lm.position = Vector2(200.0, 220.0)
	lm.set_meta("landmark_motif", "bell")
	flat.add_child(lm)

	for mode_idx in ALL_THEMES.size():
		var theme_id: String = ALL_THEMES[mode_idx]
		var style: Dictionary = FLORA.BIOME_STYLE[theme_id]
		_check(int(style.mode) == mode_idx, theme_id + " biome mode matches %d" % mode_idx)
		var flora := FLORA.new()
		flora.configure(theme_id, _sample_chapter(theme_id, true))
		region_root.add_child(flora)
		flora.set_process(false)
		flora.bind_peers(null, null, flat)

		_check(flora.cluster_count > 0 and flora.cluster_count <= FLORA.MAX_CLUSTERS,
			theme_id + " flora deterministically populates bounded clusters")
		_check(flora.detached_ring_capacity() == 24 and flora.active_detached_particle_count() == 0,
			theme_id + " detached ring buffer starts allocated at 24 and quiescent")

		# Gentle pass-by breeze bends flora softly without launching detached bursts.
		var target_pt := flora.cluster_position(0)
		var gentle_hits := flora.apply_wind_impulse(target_pt, Vector2(220.0, 0.0), 90.0, false)
		_check(gentle_hits > 0 and flora.active_detached_particle_count() == 0,
			theme_id + " gentle pass-by wind does not spam detached burst slots")

		# High-speed dash impulse launches detached burst into ring buffer.
		var dash_hits := flora.apply_wind_impulse(target_pt, Vector2(760.0, -35.0), 120.0, false)
		_check(dash_hits > 0 and flora.active_detached_particle_count() > 0,
			theme_id + " high-speed dash impulse launches detached flora burst")

		# Blade-wind slash deflects stalks, trims cut ratio, launches detached burst & skews soft landmark within MAX_LANDMARK_SKEW.
		var prev_launches := flora.detached_launch_count
		var slash_hits := flora.apply_wind_impulse(target_pt, Vector2(820.0, -40.0), 140.0, true)
		flora._process(0.05)
		await process_frame
		_check(slash_hits > 0 and flora.max_abs_angle() > 0.04 and flora.cluster_cut_ratio(0) < 1.0,
			theme_id + " blade-wind deflects stalks and trims struck cluster")
		_check(flora.detached_launch_count > prev_launches and flora.active_detached_particle_count() > 0 and flora.active_detached_particle_count() <= 24,
			theme_id + " blade-wind populates pre-allocated 24-slot detached micro-particle ring buffer")

		# Verify detached particle flies over subsequent frames & ring never resizes.
		var active_slot := -1
		for k in 24:
			if flora.detached_particle_life(k) > 0.0:
				active_slot = k
				break
		_check(active_slot >= 0, theme_id + " exposes live detached particle slot")
		if active_slot >= 0:
			var p0 := flora.detached_particle_position(active_slot)
			var l0 := flora.detached_particle_life(active_slot)
			flora._process(0.05)
			await process_frame
			var p1 := flora.detached_particle_position(active_slot)
			var l1 := flora.detached_particle_life(active_slot)
			_check(p1.distance_to(p0) > 0.25 and l1 < l0,
				theme_id + " detached micro-particle integrates velocity and decays lifetime")

		# Verify soft landmark skew stays bounded by MAX_LANDMARK_SKEW and preserves position/scale/alpha.
		for _s in 6:
			flora.apply_wind_impulse(lm.position + Vector2(32.0, 32.0), Vector2(960.0, 0.0), 180.0, true)
			flora._process(0.05)
		_check(absf(lm.skew) > 0.0 and absf(lm.skew) <= FLORA.MAX_LANDMARK_SKEW + 0.0001,
			theme_id + " soft landmark skew stays strictly within MAX_LANDMARK_SKEW (%.4f)" % lm.skew)
		_check(lm.position == Vector2(200.0, 220.0) and lm.scale == Vector2.ONE and is_equal_approx(lm.modulate.a, 1.0),
			theme_id + " soft landmark never mutates position, scale, or modulate.a")

		# Stress ring wraparound (> 24 total launches) without heap growth or overflow.
		if mode_idx == 0:
			for _burst in 10:
				flora.apply_wind_impulse(target_pt, Vector2(880.0, -30.0), 160.0, true)
			_check(flora.detached_launch_count > 24 and flora.active_detached_particle_count() <= 24,
				"ring buffer wraps cleanly past 24 launches without overflowing capacity")
			_check(flora._det_x.size() == 24 and flora._det_life.size() == 24,
				"ring buffer PackedFloat32Arrays stay strictly fixed at 24 slots")
			# Expire all active detached particles naturally.
			for _tick in 45:
				flora._process(0.05)
			_check(flora.active_detached_particle_count() == 0,
				"detached micro-particles expire cleanly to 0 active slots")

		# DECORATIVE_MOTION freeze clears detached bursts and zeroes angles & landmark skew.
		flora.apply_wind_impulse(target_pt, Vector2(820.0, -40.0), 140.0, true)
		_check(flora.active_detached_particle_count() > 0, theme_id + " setup active detached burst before motion freeze")
		DECORATIVE_MOTION.enabled = false
		var f_el := flora.elapsed
		flora._process(0.05)
		await process_frame
		_check(is_equal_approx(flora.elapsed, f_el) and is_equal_approx(flora.max_abs_angle(), 0.0) and flora.active_detached_particle_count() == 0 and is_equal_approx(lm.skew, 0.0),
			theme_id + " DECORATIVE_MOTION off zeroes flora angles, landmark skew, and clears detached bursts")
		DECORATIVE_MOTION.enabled = true

		region_root.remove_child(flora)
		flora.free()

	host.queue_free()
	await process_frame


func _verify_live_first_court_integration() -> void:
	var scene: Node = load("res://scenes/Main.tscn").instantiate()
	scene.config_path = "res://data/demo_ch01_moss_bell_court.json"
	root.add_child(scene)
	await preload("res://scripts/world_ready_validation_helper.gd").wait_for(scene)
	if is_instance_valid(scene.player):
		scene.player.set_physics_process(false)
	for enemy in get_nodes_in_group("enemy"):
		if is_instance_valid(enemy):
			enemy.set_physics_process(false)
	await process_frame

	var art: Node2D = scene.flat_map_art
	var diorama: Node2D = art.get_node_or_null("WorldSanctuaryDiorama") as Node2D if is_instance_valid(art) else null
	var expected_sites: int = scene.config.get("save_points", []).size() + scene.config.get("npcs", []).size()
	_check(diorama != null and diorama.diorama_count() == expected_sites,
		"live ch01 mounts WorldSanctuaryDiorama for all shrines and NPCs")
	_check(diorama != null and diorama.votive_bracket_count() > 0 and diorama.incense_censer_count() == scene.config.get("save_points", []).size() * 2,
		"live ch01 diorama builds forged votive brackets and shrine incense censers")

	var shrine: Area2D = LEVEL_HOST.find(scene, "save_first_bell") as Area2D
	if shrine == null and not scene.config.get("save_points", []).is_empty():
		shrine = scene._make_save_point(scene.config.get("save_points", [])[0])
		LEVEL_HOST.region_parent(scene).add_child(shrine)
	_check(is_instance_valid(shrine), "live ch01 resolves save_first_bell")
	if is_instance_valid(shrine) and diorama != null:
		var child_n := shrine.get_child_count()
		var warmth := SHRINE_PRES.shrine_warmth_node(shrine)
		_check(warmth != null and String(warmth.name) == "FirstBellWarmth" and warmth.z_index == -1,
			"live save_first_bell keeps FirstBellWarmth at z=-1")
		SHRINE_PRES.set_shrine_lit(shrine, false)
		var unlit_a := warmth.modulate.a
		scene._play_save_point_activation(shrine)
		await process_frame
		_check(shrine.get_child_count() == child_n and warmth.modulate.a > unlit_a + 0.20,
			"live save_first_bell activation preserves child count and brightens two-stage warmth")
		_check(diorama.is_shrine_lit("save_first_bell") and diorama.active_incense_count() >= 2,
			"live save_first_bell activation lights WorldSanctuaryDiorama incense curls")

	var region_host := LEVEL_HOST.region_parent(scene)
	var flora := region_host.get_node_or_null("WorldReactiveFoliage") as Node2D if is_instance_valid(region_host) else null
	_check(flora != null and flora.cluster_count > 0 and flora.detached_ring_capacity() == 24,
		"live ch01 mounts WorldReactiveFoliage with 24-slot detached burst ring")
	if flora != null:
		DECORATIVE_MOTION.enabled = true
		var hit_n: int = flora.apply_wind_impulse(flora.cluster_position(0), Vector2(760.0, -30.0), 140.0, true)
		flora._process(0.05)
		await _flush_draw()
		_check(hit_n > 0 and flora.active_detached_particle_count() > 0,
			"live ch01 flora launches detached petals/spores under blade-wind (hit=%d active=%d launched=%d motion=%s)" % [
				hit_n, flora.active_detached_particle_count(), flora.detached_launch_count, str(DECORATIVE_MOTION.enabled)
			])

	# Leak-free audio & scene teardown required under OpenGL3 --verbose.
	if scene.has_method("_release_region_audio"):
		scene._release_region_audio()
	AUDIO_RETIREMENT.retire_tree(scene)
	if "_stream_cache" in AUDIO_DIRECTOR:
		AUDIO_DIRECTOR._stream_cache.clear()
	if "_npc_voice_cache" in AUDIO_DIRECTOR:
		AUDIO_DIRECTOR._npc_voice_cache.clear()
	scene.queue_free()
	for _f in 4:
		await process_frame
	var drained: bool = await AUDIO_RETIREMENT.drain(self, 1500)
	_check(drained, "live Main scene audio retires cleanly with zero leaks")
