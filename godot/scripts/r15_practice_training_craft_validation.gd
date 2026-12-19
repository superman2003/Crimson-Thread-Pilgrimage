extends SceneTree
## WP-R15-3 craft validation:
## 1) PracticeDesk lazy-loading & PracticeMasteryBanner 12-medallion rack,
##    sanctuary lantern proximity glyph, stopwatch pulse & reduced-motion gating;
## 2) SealTrainingTarget plinth, concentric strike ring, status collars,
##    bronze ward pendulum charge gauge & ward-strike lance eruption + culling;
## 3) ToolTrainingTarget brass spring-socket baseplate, status micro-cues,
##    knockdown winding escapement gear & taut overhead crimson marionette rig + culling.

const READY := preload("res://scripts/world_ready_validation_helper.gd")
const AUDIO_RETIREMENT := preload("res://scripts/audio_retirement.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const SEAL_TARGET_SCRIPT := preload("res://scripts/seal_training_target.gd")
const TOOL_TARGET_SCRIPT := preload("res://scripts/tool_training_target.gd")
const SAVE_PATH := "user://r15_practice_training_craft_validation.json"

var checks := 0
var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		push_error("R15_PRACTICE_CRAFT_FAIL: " + label)


func frames(count: int) -> void:
	for _i in count:
		await process_frame


func draw_frame() -> void:
	await process_frame
	RenderingServer.force_draw(false)
	await process_frame


func _source_text(res_path: String) -> String:
	return FileAccess.get_file_as_string(res_path)


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.gui_embed_subwindows = true

	# --- Suite A: Static source invariants ---
	var desk_src := _source_text("res://scripts/practice_desk.gd")
	check(not desk_src.contains('preload("res://scripts/practice_rack_chrome.gd")'),
		"practice_desk.gd never hard-preloads practice_rack_chrome.gd (sandbox-safe)")
	check(desk_src.contains('ResourceLoader.exists("res://scripts/practice_rack_chrome.gd")'),
		"practice_desk.gd checks ResourceLoader.exists before loading practice_rack_chrome.gd")

	for script_path in [
		"res://scripts/practice_rack_chrome.gd",
		"res://scripts/practice_desk.gd",
		"res://scripts/seal_training_target.gd",
		"res://scripts/tool_training_target.gd",
	]:
		var src := _source_text(script_path)
		check(not src.is_empty(), "%s readable" % script_path)
		check(not src.contains("antialiased = true") and not src.contains("antialiased=true"),
			"%s contains zero antialiased=true calls" % script_path)
		var forbidden_font_ref := "ThemeDB." + "fallback_font"
		check(not src.contains(forbidden_font_ref),
			"%s contains zero uncentralized fallback font references" % script_path)

	# --- Boot real World.tscn ---
	var world: Node = load("res://scenes/World.tscn").instantiate()
	world.world_resume = false
	world.world_save_path = SAVE_PATH
	root.add_child(world)
	await READY.wait_for(world)
	await frames(4)
	world.set_process(false)
	if is_instance_valid(world.player):
		world.player.set_physics_process(false)

	var desk: Node = world.ui_shell.get_node_or_null("PracticeDesk")
	check(desk != null, "World UI mounts PracticeDesk")

	# --- Suite B: PracticeMasteryBanner (12-Course Rack, Lantern, Stopwatch Pulse) ---
	if desk != null:
		world._toggle_build()
		await frames(2)
		desk.open()
		await draw_frame()

		var banner: Control = desk.get("mastery_banner") as Control
		check(banner != null and is_instance_valid(banner), "PracticeDeskWindow mounts PracticeMasteryBanner")
		if banner != null:
			check(banner.name == "PracticeMasteryBanner", "banner node name is PracticeMasteryBanner")
			check(banner.mouse_filter == Control.MOUSE_FILTER_IGNORE, "banner uses MOUSE_FILTER_IGNORE")
			check(banner.focus_mode == Control.FOCUS_NONE, "banner uses FOCUS_NONE")
			check(is_equal_approx(banner.custom_minimum_size.y, 44.0), "banner uses compact 44px height")
			check(int(banner.get("last_primitive_count")) > 0, "banner draws non-zero primitives on open")

			var states: Array = banner.get("medallion_states")
			check(states.size() == 12, "banner tracks all 12 curriculum medallions")
			check(int(banner.get("unlocked_count")) == 2, "fresh journey unlocks 2 baseline courses")
			check(int(banner.get("completed_count")) == 0, "fresh journey starts with 0 completed medallions")

			var locked_count := 0
			var selected_count := 0
			var first_selected_id := ""
			for item in states:
				if String(item.state) == "locked":
					locked_count += 1
				if bool(item.selected):
					selected_count += 1
					first_selected_id = String(item.id)
			check(locked_count == 10, "10 unearned courses render as recessed dark-iron locked medallions")
			check(selected_count == 1 and first_selected_id == String(desk.selected),
				"selected medallion highlights current curriculum selection")

			# Verify switching selection updates medallion highlight.
			if desk.available.size() >= 2:
				desk.list.select(1)
				desk.list.item_selected.emit(1)
				await draw_frame()
				var next_selected_id := ""
				for item in banner.get("medallion_states"):
					if bool(item.selected):
						next_selected_id = String(item.id)
				check(next_selected_id == String(desk.selected) and next_selected_id != first_selected_id,
					"changing list selection shifts medallion highlight reticle")

			# Verify window fits inside 1280x720 with OK button enclosed.
			var win: AcceptDialog = desk.window
			var screen := root.get_visible_rect()
			var win_rect := Rect2(Vector2(win.position), Vector2(win.size))
			check(screen.encloses(win_rect), "PracticeDeskWindow with mastery banner fits 1280x720 viewport")
			var win_inside := Rect2(Vector2.ZERO, Vector2(win.size))
			check(win_inside.encloses(win.get_ok_button().get_global_rect()),
				"PracticeDeskWindow OK button stays enclosed inside window")

			# Verify sanctuary lantern glyph reacts to real rack proximity.
			var saved_player_pos: Vector2 = world.player.global_position
			world.player.global_position = Vector2(-99999.0, -99999.0)
			desk.refresh()
			await draw_frame()
			check(not bool(banner.get("rack_nearby")), "sanctuary lantern dims to cold iron when away from racks")
			var cold_primitives := int(banner.get("last_primitive_count"))

			world.player.global_position = saved_player_pos
			var prox_rack := SEAL_TARGET_SCRIPT.new()
			prox_rack.name = "r15_proximity_rack"
			prox_rack.configure(
				{"id": "r15_prox", "kind": "seal_training", "hp": 30, "speed": 0, "damage": 0},
				"res://assets/ui/seals/ward.svg", false, {"attacks": [], "locomotion": "stationary"}
			)
			prox_rack.position = world.player.global_position + Vector2(90.0, 0.0)
			world.add_child(prox_rack)
			prox_rack.set_physics_process(false)
			desk.refresh()
			await draw_frame()
			check(bool(banner.get("rack_nearby")), "sanctuary lantern ignites warm amber near real rack")
			check(int(banner.get("last_primitive_count")) > cold_primitives,
				"lit sanctuary lantern adds warm aura geometry over dimmed cold iron")

			# Verify unlocking & completing courses updates medallions to auric stamp.
			world.inventory_counts["thread_dash"] = 1
			desk.curriculum.history.push_front({
				"course": "thread_dash",
				"complete": true,
				"seconds": 3.4,
				"reason": "课程完成",
			})
			desk.refresh()
			await draw_frame()
			check(int(banner.get("unlocked_count")) == 3, "earning thread_dash unlocks 3rd medallion")
			check(int(banner.get("completed_count")) == 1, "completed thread_dash increments auric stamp tally")
			var dash_state := ""
			for item in banner.get("medallion_states"):
				if String(item.id) == "thread_dash":
					dash_state = String(item.state)
			check(dash_state == "completed", "completed course transitions to completed auric medallion")

			# Verify active session stopwatch pulse + reduced-motion gating.
			var start_res: Dictionary = desk.curriculum.start("casting", world.inventory_counts)
			check(bool(start_res.get("ok", false)), "can start casting practice session for stopwatch pulse test")
			# practice_curriculum.tick clamps each step to 1.0s; accumulate 2.6s across 3 ticks.
			desk.curriculum.tick(1.0)
			desk.curriculum.tick(1.0)
			desk.curriculum.tick(0.6)
			desk._sync_mastery_banner()
			await draw_frame()
			check(bool(banner.get("session_active")), "active session enables stopwatch pulse state")
			check(is_equal_approx(float(banner.get("active_seconds")), 2.6),
				"stopwatch banner mirrors active curriculum seconds")
			var active_marked := false
			for item in banner.get("medallion_states"):
				if String(item.id) == "casting" and bool(item.active):
					active_marked = true
			check(active_marked, "active session highlights running course medallion")

			# Verify pending-save indicator transitions cleanly.
			desk.curriculum.active = {}
			desk.curriculum.pending = {"course": "casting", "complete": false, "seconds": 2.6, "reason": "主动结束"}
			desk._sync_mastery_banner()
			await draw_frame()
			check(not bool(banner.get("session_active")) and bool(banner.get("pending_save")),
				"banner reflects pending_save state when unsaved attempt awaits retry")
			desk.curriculum.pending = {}
			desk.curriculum.start("casting", world.inventory_counts)
			desk.curriculum.tick(0.5)
			desk._sync_mastery_banner()
			await draw_frame()

			var saved_motion := MOTION.enabled
			MOTION.enabled = true
			var phase_before := float(banner.get("pulse_phase"))
			var redraws_before := int(banner.get("motion_redraws"))
			for _step in 6:
				banner._process(0.05)
			check(float(banner.get("pulse_phase")) != phase_before and int(banner.get("motion_redraws")) > redraws_before,
				"stopwatch pulse advances at 30Hz when decorative_motion is enabled")

			MOTION.enabled = false
			var frozen_phase := float(banner.get("pulse_phase"))
			var frozen_redraws := int(banner.get("motion_redraws"))
			for _step in 6:
				banner._process(0.05)
			check(is_equal_approx(float(banner.get("pulse_phase")), frozen_phase) and int(banner.get("motion_redraws")) == frozen_redraws,
				"stopwatch pulse freezes completely when decorative_motion is disabled")
			MOTION.enabled = saved_motion

			# Clean up practice desk test state.
			desk.curriculum.active = {}
			desk.curriculum.pending = {}
			desk.curriculum.history = []
			world.inventory_counts.erase("thread_dash")
			prox_rack.queue_free()
			await frames(2)
			world._close_overlays()
			await draw_frame()

	# --- Suite C: SealTrainingTarget Plinth, Status Collars, Ward Pendulum & Culling ---
	var dummy := SEAL_TARGET_SCRIPT.new()
	dummy.name = "r15_seal_dummy_probe"
	dummy.configure(
		{"id": "r15_seal_dummy", "kind": "seal_training", "hp": 30, "visual_scale": 0.7,
		 "body_size": [50, 46], "hurtbox_size": [58, 56], "hurtbox_offset": [0, 0], "speed": 0, "damage": 0},
		"res://assets/ui/seals/ward.svg", false, {"attacks": [], "locomotion": "stationary"}
	)
	dummy.position = world.player.global_position + Vector2(64.0, 0.0)
	world.add_child(dummy)
	dummy.set_physics_process(false)
	await draw_frame()

	check(dummy.collision_mask == 0, "seal_training_target preserves collision_mask == 0")
	check(dummy.has_meta("seal_training_target"), "seal_training_target preserves metadata")
	check(not bool(dummy.get("last_draw_culled")), "onscreen seal dummy is not culled")
	var seal_idle_prims := int(dummy.get("last_draw_primitives"))
	check(seal_idle_prims > 0 and seal_idle_prims < 35,
		"seal dummy draws forged plinth & concentric base ring (%d < 35)" % seal_idle_prims)

	dummy.snare_timer = 1.2
	dummy.queue_redraw()
	await draw_frame()
	var seal_snare_prims := int(dummy.get("last_draw_primitives"))
	check(seal_snare_prims > seal_idle_prims and seal_snare_prims < 35,
		"snare_timer adds crimson-amber silk bind collar (%d > %d, < 35)" % [seal_snare_prims, seal_idle_prims])

	dummy.salt_mark_timer = 1.5
	dummy.queue_redraw()
	await draw_frame()
	var seal_salt_prims := int(dummy.get("last_draw_primitives"))
	check(seal_salt_prims > seal_snare_prims and seal_salt_prims < 35,
		"salt_mark_timer adds pale salt-crystal diamond facets (%d > %d, < 35)" % [seal_salt_prims, seal_snare_prims])

	dummy.take_hit(999, 1)
	check(dummy.hp == 0 and is_equal_approx(dummy.training_reset, 1.5) and dummy.contact_ready,
		"seal dummy take_hit preserves knockdown timing & contact_ready")
	dummy.queue_redraw()
	await draw_frame()
	var seal_all_status_prims := int(dummy.get("last_draw_primitives"))
	check(seal_all_status_prims > seal_salt_prims and seal_all_status_prims < 35,
		"training_reset adds re-knitting crimson silk arc (%d > %d, < 35)" % [seal_all_status_prims, seal_salt_prims])

	# Offscreen culling check on seal dummy.
	var onscreen_pos := dummy.position
	dummy.position = onscreen_pos + Vector2(6000.0, 0.0)
	dummy.queue_redraw()
	await draw_frame()
	check(bool(dummy.get("last_draw_culled")) and int(dummy.get("last_draw_primitives")) == 0,
		"offscreen seal dummy culls cleanly to 0 primitives")

	# Ward pendulum charge gauge (0.0 -> 1.5s) and directional lance herald (> 1.5s).
	var ward := SEAL_TARGET_SCRIPT.new()
	ward.name = "seal_training_ward"
	ward.configure(
		{"id": "seal_training_ward", "kind": "seal_training", "hp": 30, "visual_scale": 0.7,
		 "body_size": [50, 46], "hurtbox_size": [58, 56], "hurtbox_offset": [0, 0], "speed": 0, "damage": 0},
		"res://assets/ui/seals/ward.svg", false, {"attacks": [], "locomotion": "stationary"}
	)
	ward.position = onscreen_pos
	world.add_child(ward)
	ward.set_physics_process(false)
	ward.guard_practice_clock = 0.75
	ward.queue_redraw()
	await draw_frame()
	var ward_charge_prims := int(ward.get("last_draw_primitives"))
	check(not bool(ward.get("last_draw_culled")) and ward_charge_prims > seal_idle_prims and ward_charge_prims < 35,
		"seal_training_ward draws bronze pendulum charge gauge at 0.75s (%d < 35)" % ward_charge_prims)

	ward.guard_practice_clock = 1.75
	ward.queue_redraw()
	await draw_frame()
	var ward_lance_prims := int(ward.get("last_draw_primitives"))
	check(ward_lance_prims > ward_charge_prims and ward_lance_prims < 35,
		"seal_training_ward erupts directional ward-strike lance & chevron herald at 1.75s (%d > %d, < 35)" % [ward_lance_prims, ward_charge_prims])

	# Worst-case stress test: ward lance + snare + salt + knockdown simultaneously.
	ward.snare_timer = 1.0
	ward.salt_mark_timer = 1.0
	ward.training_reset = 0.8
	ward.queue_redraw()
	await draw_frame()
	var ward_worst_prims := int(ward.get("last_draw_primitives"))
	check(ward_worst_prims < 35,
		"seal_training_ward worst-case primitive budget stays strictly < 35 (%d)" % ward_worst_prims)

	ward.position = onscreen_pos + Vector2(6000.0, 0.0)
	ward.queue_redraw()
	await draw_frame()
	check(bool(ward.get("last_draw_culled")) and int(ward.get("last_draw_primitives")) == 0,
		"offscreen seal_training_ward culls cleanly to 0 primitives")

	dummy.queue_free()
	ward.queue_free()
	await frames(2)

	# --- Suite D: ToolTrainingTarget Brass Spring-Socket & Marionette Winch Rig ---
	var puppet := TOOL_TARGET_SCRIPT.new()
	puppet.name = "r15_tool_puppet_probe"
	puppet.configure(
		{"id": "r15_tool_puppet", "kind": "tool_training", "hp": 30, "visual_scale": 0.7,
		 "body_size": [50, 46], "hurtbox_size": [58, 56], "hurtbox_offset": [0, 0],
		 "damage": 0, "patrol": 40, "combat_resistance": {"trip_immune": false, "lure_immune": false, "snare_mult": 1.0}},
		"res://assets/ui/seals/ward.svg", false, {"attacks": [], "locomotion": "stationary"}
	)
	puppet.position = world.player.global_position + Vector2(-72.0, 0.0)
	world.add_child(puppet)
	puppet.set_physics_process(false)
	await draw_frame()

	check(puppet.collision_mask == 0, "tool_training_target preserves collision_mask == 0")
	check(puppet.has_meta("tool_training_target"), "tool_training_target preserves metadata")
	check(not bool(puppet.get("last_draw_culled")), "onscreen tool puppet is not culled")
	var puppet_idle_prims := int(puppet.get("last_draw_primitives"))
	check(puppet_idle_prims > 0 and puppet_idle_prims < 30,
		"tool puppet draws brass spring-socket baseplate (%d < 30)" % puppet_idle_prims)

	# Standing tool status micro-cues.
	puppet.trip_timer = 1.0
	puppet.lure_timer = 1.0
	puppet.interference_timer = 1.0
	puppet.queue_redraw()
	await draw_frame()
	var puppet_status_prims := int(puppet.get("last_draw_primitives"))
	check(puppet_status_prims > puppet_idle_prims and puppet_status_prims < 30,
		"tool puppet renders active tool status accents (%d > %d, < 30)" % [puppet_status_prims, puppet_idle_prims])

	# Knockdown winding escapement gear arc & taut overhead crimson marionette pull-threads.
	puppet.take_hit(999, 1)
	check(puppet.hp == 0 and is_equal_approx(puppet.training_reset, 1.5) and String(puppet.state) == "patrol",
		"tool puppet knockdown preserves 1.5s training_reset & patrol recovery state")
	puppet.queue_redraw()
	await draw_frame()
	var puppet_down_start := int(puppet.get("last_draw_primitives"))
	check(puppet_down_start > puppet_idle_prims and puppet_down_start < 30,
		"knocked-down tool puppet draws escapement gear & marionette winch threads (%d < 30)" % puppet_down_start)

	puppet.training_reset = 0.75
	puppet.queue_redraw()
	await draw_frame()
	var puppet_mid_winch := int(puppet.get("last_draw_primitives"))
	check(puppet_mid_winch == puppet_down_start and puppet_mid_winch < 30,
		"mid-winch tool puppet maintains stable < 30 primitive budget (%d)" % puppet_mid_winch)

	# Recovery back to full HP restores standing brass baseplate only.
	puppet.trip_timer = 0.0
	puppet.lure_timer = 0.0
	puppet.interference_timer = 0.0
	puppet.training_reset = 0.01
	puppet._physics_process(0.05)
	await draw_frame()
	check(puppet.hp == puppet.max_hp, "tool puppet stands back up to max_hp when training_reset finishes")
	check(int(puppet.get("last_draw_primitives")) == puppet_idle_prims,
		"recovered tool puppet returns cleanly to standing baseplate primitive count")

	# Offscreen culling check on tool puppet.
	puppet.position = world.player.global_position + Vector2(6000.0, 0.0)
	puppet.queue_redraw()
	await draw_frame()
	check(bool(puppet.get("last_draw_culled")) and int(puppet.get("last_draw_primitives")) == 0,
		"offscreen tool puppet culls cleanly to 0 primitives")

	puppet.queue_free()
	await frames(2)

	# --- Suite E: Clean Audio Retirement & Teardown ---
	world._close_overlays()
	AUDIO_RETIREMENT.retire_tree(world)
	world.queue_free()
	await frames(4)
	check(await AUDIO_RETIREMENT.drain(self), "world audio ownership drains cleanly before quit")

	for fname in DirAccess.get_files_at("user://"):
		if fname.begins_with("r15_practice_training_craft_validation"):
			DirAccess.remove_absolute("user://" + fname)

	if failures.is_empty():
		print("R15_PRACTICE_TRAINING_CRAFT_VALIDATION_PASS checks=%d failures=0" % checks)
		quit(0)
	else:
		print("R15_PRACTICE_TRAINING_CRAFT_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures.size()])
		quit(1)
