extends SceneTree
## WP-R13-5: Three-Destiny Shrine Aftermath Memorials & Illuminated Manuscript
## Epilogue / Rolling Credits Theater craft validation (Headless + OpenGL3).
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const AFTERMATH := preload("res://scripts/ending_aftermath_scene.gd")
const DESK := preload("res://scripts/ending_story_desk.gd")
const CHROME := preload("res://scripts/ending_theater_chrome.gd")
const READY := preload("res://scripts/world_ready_validation_helper.gd")
const AUDIO := preload("res://scripts/audio_retirement.gd")
const AUDIO_DIRECTOR := preload("res://scripts/audio_director.gd")

const CROWN := "res://data/demo_ch06_silent_crown_core.json"
const SAVE := "user://r13_ending_theater_craft_val.json"

var checks := 0
var failures: Array[String] = []


class StubPlayer extends Node2D:
	var hp := 4


class StubHost extends Node2D:
	var world_loading := false
	var chapter_transitioning := false
	var active_overlay := ""
	var player := StubPlayer.new()

	func _ready() -> void:
		add_child(player)


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		push_error("FAIL " + label)
	else:
		print("PASS " + label)


func _clean_save() -> void:
	for suffix in ["", ".bak", ".tmp", ".previous"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE + suffix))


func _gates_by_ending(level: Node) -> Dictionary:
	var out: Dictionary = {}
	for child in LEVEL_HOST.children(level):
		if child is Area2D and String(child.get_meta("kind", "")) == "ending_gate":
			out[String(child.get_meta("ending", ""))] = child
	return out


func _visible_dialog_buttons_fit(desk: ConfirmationDialog) -> bool:
	var inside := Rect2(Vector2.ZERO, Vector2(desk.size))
	var ok_parent := desk.get_ok_button().get_parent()
	if ok_parent == null:
		return false
	for btn in ok_parent.get_children(true):
		if btn is BaseButton and btn.is_visible_in_tree():
			if not inside.encloses(btn.get_global_rect()):
				return false
	return true


func _validate_static_craft_invariants() -> void:
	for rel in [
		"res://scripts/ending_aftermath_scene.gd",
		"res://scripts/ending_theater_chrome.gd",
		"res://scripts/ending_story_desk.gd"
	]:
		var src := FileAccess.get_file_as_string(rel)
		_check(not src.is_empty(), "%s readable for craft invariant check" % rel)
		_check(
			not src.contains("GPUParticles2D") and not src.contains("CPUParticles2D"),
			"%s contains zero Particle2D node references" % rel
		)
	var aftermath_src := FileAccess.get_file_as_string("res://scripts/ending_aftermath_scene.gd")
	var chrome_src := FileAccess.get_file_as_string("res://scripts/ending_theater_chrome.gd")
	_check(
		not aftermath_src.contains(", true)") and not chrome_src.contains(", true)"),
		"aftermath and theater chrome avoid GLES3 antialiased=true draw calls"
	)


func _validate_aftermath_memorials() -> void:
	_check(
		AFTERMATH.LOOKS.has("bells") and AFTERMATH.LOOKS.has("barrier") and AFTERMATH.LOOKS.has("names"),
		"ending_aftermath_scene preserves LOOKS dictionary for bells, barrier, and names"
	)
	_check(
		AFTERMATH.LOOKS["bells"].is_equal_approx(Color("f6d27a"))
		and AFTERMATH.LOOKS["barrier"].is_equal_approx(Color("e8746f"))
		and AFTERMATH.LOOKS["names"].is_equal_approx(Color("84e8f2")),
		"ending_aftermath_scene preserves exact three-destiny palette tints"
	)

	var host := StubHost.new()
	root.add_child(host)
	var prev_motion := MOTION.enabled
	MOTION.enabled = true

	for look_name in ["bells", "barrier", "names"]:
		var memorial: Node2D = AFTERMATH.new()
		memorial.look = look_name
		memorial.position = Vector2(220.0, 260.0)
		host.add_child(memorial)
		memorial.set_process(false)
		await process_frame

		_check(memorial.z_index == -2, "%s shrine memorial keeps z_index == -2 behind wayfinding" % look_name)
		_check(memorial.get_child_count() == 0, "%s shrine memorial renders pure draw primitives with zero child nodes" % look_name)

		# Advance cosmetic time and sweep 24 animation phases under OpenGL3 / Headless
		# so every wave/swing/watch polygon triangulation branch renders error-free.
		memorial._process(0.05)
		await process_frame
		var after_live := float(memorial.elapsed)
		_check(after_live > 0.0, "%s shrine memorial advances elapsed when visible and clear" % look_name)

		for phase_step in 24:
			memorial.elapsed = float(phase_step) * 0.5 + 0.1
			memorial.queue_redraw()
			await process_frame
		memorial.motion.elapsed = after_live
		memorial.elapsed = after_live

		# DecorativeMotion freeze: reduced motion, modal overlay, and player death.
		MOTION.enabled = false
		memorial._process(0.5)
		_check(is_equal_approx(float(memorial.elapsed), after_live), "%s memorial freezes under reduced motion" % look_name)

		MOTION.enabled = true
		host.active_overlay = "ending_story"
		memorial._process(0.5)
		_check(is_equal_approx(float(memorial.elapsed), after_live), "%s memorial freezes while ending_story overlay is open" % look_name)

		host.active_overlay = ""
		host.player.hp = 0
		memorial._process(0.5)
		_check(is_equal_approx(float(memorial.elapsed), after_live), "%s memorial freezes when player hp == 0" % look_name)

		host.player.hp = 4
		memorial._process(0.05)
		await process_frame
		_check(float(memorial.elapsed) > after_live, "%s memorial resumes cleanly once clear" % look_name)

		memorial.queue_free()
		await process_frame

	MOTION.enabled = prev_motion
	host.queue_free()
	await process_frame


func _count_credits_dividers(container: Node) -> int:
	var total := 0
	for child in container.get_children():
		if child is CHROME.CreditsChapterDivider:
			total += 1
			if child.mouse_filter != Control.MOUSE_FILTER_IGNORE or child.focus_mode != Control.FOCUS_NONE:
				return -1
	return total


func _validate_ending_theater() -> void:
	_clean_save()
	var world := (load("res://scenes/World.tscn") as PackedScene).instantiate()
	world.world_resume = false
	world.world_save_path = SAVE
	root.add_child(world)
	await READY.wait_for(world)
	await process_frame
	world.set_process(false)
	world.player.set_physics_process(false)
	for enemy in get_nodes_in_group("enemy"):
		enemy.set_physics_process(false)

	var crown_data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CROWN))
	world._travel_world(CROWN, Vector2(crown_data.player_start[0], crown_data.player_start[1]))
	world.set_process(false)
	world.player.set_physics_process(false)
	await process_frame

	for idx in range(1, 7):
		world.story_flags["boss_down_ch%02d" % idx] = true
		world.inventory_counts["testimony_%02d" % idx] = 1
	world._spawn_ending_gates()
	await process_frame

	var gates := _gates_by_ending(world)
	var gate_a: Area2D = gates.get("ending_a") as Area2D
	var gate_b: Area2D = gates.get("ending_b") as Area2D
	var gate_c: Area2D = gates.get("ending_c") as Area2D
	_check(gate_a != null and gate_b != null and gate_c != null, "all three crown gates spawn for theater validation")
	if gate_a == null or gate_b == null or gate_c == null:
		await _teardown_world(world)
		return

	var saved_win_size := root.size
	root.size = Vector2i(1280, 720)
	world.ui_shell._fit_viewport()
	await process_frame
	await process_frame

	# --- Canonical ending_a (Resonant Belfry Rosette + bells memorial) ---
	world.player.global_position = gate_a.global_position
	DESK.open(world, gate_a)
	await process_frame
	await process_frame
	var desk = LEVEL_HOST.find(world, DESK.NAME)
	_check(is_instance_valid(desk) and desk.visible and desk.phase == "preview" and desk.ending == "ending_a",
		"EndingStoryDesk opens ending_a in preview phase")

	# Verify single direct Control child invariant for dialog_reading_adapter.gd.
	var direct_controls := 0
	for child in desk.get_children():
		if child is Control:
			direct_controls += 1
	_check(direct_controls == 1, "EndingStoryDesk keeps exactly one direct Control child for dialog_reading_adapter")

	# Verify chrome mounts & MOUSE_FILTER_IGNORE invariants.
	var curtain = desk.backdrop_curtain
	var motes: Control = curtain.get_node_or_null("EpilogueCurtainMotes") as Control if is_instance_valid(curtain) else null
	_check(
		is_instance_valid(motes)
		and motes.mouse_filter == Control.MOUSE_FILTER_IGNORE
		and motes.size == curtain.size,
		"EpilogueCurtainMotes mounts full-rect on backdrop_curtain with MOUSE_FILTER_IGNORE"
	)
	_check(
		is_instance_valid(desk.folio_filigree)
		and desk.folio_filigree.mouse_filter == Control.MOUSE_FILTER_IGNORE
		and is_instance_valid(desk.page_pips)
		and desk.page_pips.mouse_filter == Control.MOUSE_FILTER_IGNORE
		and is_instance_valid(desk.summary_chrome)
		and desk.summary_chrome.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"ManuscriptFolioFiligree overlays keep MOUSE_FILTER_IGNORE across frame, page pips, and summary medallions"
	)
	_check(
		is_instance_valid(desk.emblem) and desk.emblem.ending_id == "ending_a",
		"EndingCrownEmblem configures Resonant Belfry Rosette for ending_a"
	)

	# Verify EpilogueCurtainMotes honors DecorativeMotion pulse and freeze.
	var prev_motion := MOTION.enabled
	MOTION.enabled = true
	desk._process(0.016)
	var motes_before: int = int(motes.get("_mote_redraws"))
	curtain._process(0.05)
	await process_frame
	_check(int(motes.get("_mote_redraws")) > motes_before,
		"EpilogueCurtainMotes advances with curtain 30Hz pulse when DecorativeMotion is enabled")
	var motes_frozen: int = int(motes.get("_mote_redraws"))
	MOTION.enabled = false
	curtain._process(0.2)
	await process_frame
	_check(int(motes.get("_mote_redraws")) == motes_frozen,
		"EpilogueCurtainMotes performs zero redraws when DecorativeMotion is disabled")
	MOTION.enabled = prev_motion

	var vp_1280 := root.get_visible_rect()
	_check(
		vp_1280.encloses(Rect2(Vector2(desk.position), Vector2(desk.size))) and _visible_dialog_buttons_fit(desk),
		"1280x720 preview phase encloses theater frame and visible action buttons"
	)

	# Commit ending_a -> enters epilogue & spawns bells aftermath memorial.
	desk._confirm()
	await process_frame
	await process_frame
	var spawned_aftermath := LEVEL_HOST.find(world, "EndingAftermath") as Node2D
	_check(
		String(world.story_flags.get("ending_chosen", "")) == "ending_a"
		and spawned_aftermath != null
		and String(spawned_aftermath.get("look")) == "bells"
		and spawned_aftermath.z_index == -2,
		"committing ending_a spawns bells shrine memorial at z_index == -2"
	)
	_check(
		desk.phase == "epilogue"
		and desk.pages.size() >= 2
		and int(desk.page_pips.get("current_page")) == 0
		and int(desk.page_pips.get("total_pages")) == desk.pages.size(),
		"epilogue page 1 synchronizes ManuscriptFolioFiligree wax page pips"
	)

	# Walk all epilogue pages to final completion summary.
	while desk.page + 1 < desk.pages.size():
		desk._confirm()
		await process_frame
	await process_frame
	_check(
		int(desk.page_pips.get("current_page")) == desk.pages.size() - 1
		and desk.summary_panel.visible
		and desk.summary_chrome.is_visible_in_tree()
		and desk.credits_button.visible,
		"final epilogue page illuminates final wax pip and shows engraved summary medallions"
	)
	_check(
		vp_1280.encloses(Rect2(Vector2(desk.position), Vector2(desk.size))) and _visible_dialog_buttons_fit(desk),
		"1280x720 final epilogue summary encloses theater frame and visible action buttons"
	)

	# Enter rolling credits phase and verify gilded chapter dividers + return to epilogue.
	desk._custom_action(&"credits")
	await process_frame
	await process_frame
	var div_count := _count_credits_dividers(desk.credits_content)
	_check(
		desk.phase == "credits_roll"
		and desk.credits_scroll.visible
		and desk.credits_scroll.focus_mode == Control.FOCUS_NONE
		and div_count >= 4,
		"credits_roll embeds non-focusable gilded filigree chapter dividers (%d)" % div_count
	)
	_check(
		vp_1280.encloses(Rect2(Vector2(desk.position), Vector2(desk.size))) and _visible_dialog_buttons_fit(desk),
		"1280x720 credits_roll encloses theater frame and visible action buttons"
	)
	desk._custom_action(&"back_epilogue")
	await process_frame
	_check(desk.phase == "epilogue" and desk.summary_panel.visible, "back_epilogue restores final epilogue summary cleanly")

	# Hide desk -> curtain + motes stop cleanly with zero redraws.
	desk.hide()
	await process_frame
	var motes_hidden: int = int(motes.get("_mote_redraws"))
	curtain._process(0.25)
	await process_frame
	_check(
		not curtain.visible and not curtain.is_processing() and int(motes.get("_mote_redraws")) == motes_hidden,
		"hiding EndingStoryDesk stops curtain and EpilogueCurtainMotes with zero redraws"
	)

	# --- Non-destructive revisit_mode on ending_b (Crimson Suture Tide Seal) & ending_c (Starlit Watch Rota Astrolabe) ---
	var canon_flags: Dictionary = world.story_flags.duplicate(true)
	for pair in [["ending_b", gate_b], ["ending_c", gate_c]]:
		var alt_id: String = pair[0]
		var alt_gate: Area2D = pair[1]
		world.player.global_position = alt_gate.global_position
		DESK.open(world, alt_gate)
		await process_frame
		await process_frame
		_check(
			desk.visible
			and desk.revisit_mode
			and desk.phase == "preview"
			and desk.ending == alt_id
			and desk.emblem.ending_id == alt_id
			and String(motes.get("ending_id")) == alt_id,
			"revisit_mode opens %s preview with bespoke medallion and curtain motes" % alt_id
		)
		desk._confirm()
		await process_frame
		while desk.page + 1 < desk.pages.size():
			desk._confirm()
			await process_frame
		await process_frame
		_check(
			desk.phase == "epilogue"
			and desk.revisit_mode
			and desk.summary_panel.visible
			and desk.revisit_hint_label.visible
			and bool(desk.summary_chrome.get("has_revisit_hint"))
			and bool(desk.page_pips.get("revisit_mode")),
			"%s revisit final epilogue propagates revisit flags to wax pips and summary medallions" % alt_id
		)
		desk._custom_action(&"credits")
		await process_frame
		await process_frame
		_check(
			desk.phase == "credits_roll" and _count_credits_dividers(desk.credits_content) >= 4,
			"%s revisit credits_roll renders gilded filigree dividers cleanly" % alt_id
		)
		desk.hide()
		await process_frame
		_check(
			world.story_flags == canon_flags and String(world.story_flags.get("ending_chosen", "")) == "ending_a",
			"%s revisit_mode preserves canonical ending_a and story_flags immutably" % alt_id
		)

	# --- Compact 960x540 viewport fit across preview, final epilogue summary, and credits_roll ---
	var saved_scale_mode := root.content_scale_mode
	var saved_scale_size := root.content_scale_size
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(960, 540)
	world.ui_shell._fit_viewport()
	await process_frame
	await process_frame
	var vp_540 := root.get_visible_rect()
	world.player.global_position = gate_c.global_position
	DESK.open(world, gate_c)
	await process_frame
	await process_frame
	_check(
		vp_540.encloses(Rect2(Vector2(desk.position), Vector2(desk.size))) and _visible_dialog_buttons_fit(desk),
		"960x540 preview phase fits cleanly inside viewport (%s in %s)" % [Rect2(Vector2(desk.position), Vector2(desk.size)), vp_540]
	)
	desk._confirm()
	while desk.page + 1 < desk.pages.size():
		desk._confirm()
	await process_frame
	await process_frame
	_check(
		desk.summary_panel.visible
		and vp_540.encloses(Rect2(Vector2(desk.position), Vector2(desk.size)))
		and _visible_dialog_buttons_fit(desk),
		"960x540 final epilogue summary fits cleanly inside viewport (%s in %s)" % [Rect2(Vector2(desk.position), Vector2(desk.size)), vp_540]
	)
	desk._custom_action(&"credits")
	await process_frame
	await process_frame
	_check(
		desk.credits_scroll.visible
		and vp_540.encloses(Rect2(Vector2(desk.position), Vector2(desk.size)))
		and _visible_dialog_buttons_fit(desk),
		"960x540 credits_roll fits cleanly inside viewport (%s in %s)" % [Rect2(Vector2(desk.position), Vector2(desk.size)), vp_540]
	)
	desk.hide()
	await process_frame

	root.content_scale_mode = saved_scale_mode
	root.content_scale_size = saved_scale_size
	root.size = saved_win_size
	world.ui_shell._fit_viewport()
	await process_frame

	# Clean teardown with zero leaks (including PersistentSfx_* players on root
	# spawned by ending_gates._play_sfx_persistent and static AudioDirector caches).
	await _teardown_world(world)


func _teardown_world(world: Node) -> void:
	if is_instance_valid(world):
		world._close_overlays()
		if world.has_method("_release_region_audio"):
			world._release_region_audio()
	for node in root.get_children():
		if node is AudioStreamPlayer and String(node.name).begins_with("PersistentSfx_"):
			AUDIO.retire_tree(node)
			node.queue_free()
	AUDIO.retire_tree(root)
	if is_instance_valid(world):
		world.queue_free()
	await process_frame
	await process_frame
	await process_frame
	await process_frame
	AUDIO_DIRECTOR._stream_cache.clear()
	AUDIO_DIRECTOR._npc_voice_cache.clear()
	AUDIO_DIRECTOR._voice_entries.clear()
	AUDIO_DIRECTOR._explore_owners.clear()
	AUDIO_DIRECTOR._explore_resume.clear()
	_clean_save()
	_check(await AUDIO.drain(self, 3000), "audio playback drains cleanly before exit")
	await process_frame


func _run() -> void:
	_validate_static_craft_invariants()
	await _validate_aftermath_memorials()
	await _validate_ending_theater()
	if failures.is_empty():
		print("R13_ENDING_THEATER_CRAFT_VALIDATION_PASS checks=%d failures=0" % checks)
	else:
		print("R13_ENDING_THEATER_CRAFT_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures.size()])
	call_deferred("quit", 0 if failures.is_empty() else 1)
