extends SceneTree
## WP-R17-2 craft validation:
## - ControllerComfortBanner (deadzone ring, vibration waves, hitstop pendulum: baseline vs candidate)
## - CameraViewfinderBanner (brass rangefinder reticle, lookahead offset vector, shake springs, framing brackets)
## - AudioHornRouteBanner (antique bronze acoustic horn, active vs candidate route bridge, 5 route statuses)
## - DangerHeraldicBanner (obsidian-and-gilt crest, 1-3 caption slot pips, high-contrast backing plate preview)
## - Default Control name in _init() (never overwritten in _ready()), non-interactive isolation,
##   lazy ResourceLoader.exists + load (zero hard preloads), non-antialiased draws, zero fallback font override
## - decorative_motion.gd freeze contract (1 dirty redraw on state change, 0 steady-state redraws while frozen)
## - Real World.tscn lazy-mounting zero-extra-controls invariant, 1280x720 & 960x540 viewport fit,
##   live interactive dialog sync without mutating settings/audio routes, and leak-free retirement.

const CHROME := preload("res://scripts/sanctum_sensory_chrome.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const READY := preload("res://scripts/world_ready_validation_helper.gd")
const RETIREMENT := preload("res://scripts/audio_retirement.gd")
const AUDIO := preload("res://scripts/audio_director.gd")

const SAVE_FIXTURE := "user://r17_sanctum_sensory_craft_fixture.json"
const FALLBACK_FONT_TOKEN := "ThemeDB." + "fallback_font"
const AA_TOKEN_SPACED := "antialiased" + " = true"
const AA_TOKEN_TIGHT := "antialiased" + "=true"
const DIALOG_SCRIPTS := [
	"res://scripts/controller_comfort_dialog.gd",
	"res://scripts/camera_observation_dialog.gd",
	"res://scripts/audio_output_dialog.gd",
	"res://scripts/danger_caption_desk.gd",
]

var checks := 0
var failures := 0


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, label: String) -> void:
	checks += 1
	print("CHECK %s %s" % ["PASS" if ok else "FAIL", label])
	if not ok:
		failures += 1


func frames(count: int) -> void:
	for _i in range(count):
		await process_frame


func run() -> void:
	root.size = Vector2i(1280, 720)
	root.gui_embed_subwindows = true

	static_source_checks()
	await unit_banner_checks()
	await decorative_motion_freeze_checks()
	await production_world_dialog_checks()

	var tag := "R17_SANCTUM_SENSORY_CRAFT_VALIDATION_PASS" if failures == 0 else "R17_SANCTUM_SENSORY_CRAFT_VALIDATION_FAIL"
	print("%s checks=%d failures=%d" % [tag, checks, failures])
	quit(0 if failures == 0 else 1)


func static_source_checks() -> void:
	var chrome_src := FileAccess.get_file_as_string("res://scripts/sanctum_sensory_chrome.gd")
	check(not chrome_src.is_empty(), "sanctum_sensory_chrome.gd source readable")
	check(not chrome_src.contains(AA_TOKEN_SPACED) and not chrome_src.contains(AA_TOKEN_TIGHT),
		"sanctum_sensory_chrome.gd uses strictly non-antialiased draws")
	check(not chrome_src.contains(FALLBACK_FONT_TOKEN), "sanctum_sensory_chrome.gd avoids uncentralized fallback font")

	for path in DIALOG_SCRIPTS:
		var src := FileAccess.get_file_as_string(path)
		check(not src.contains('preload("res://scripts/sanctum_sensory_chrome.gd")')
			and not src.contains("preload('res://scripts/sanctum_sensory_chrome.gd')"),
			"%s uses zero hard preload for sanctum_sensory_chrome.gd" % path)
		check(src.contains("ResourceLoader.exists(SENSORY_CHROME_PATH)") and src.contains("load(SENSORY_CHROME_PATH)"),
			"%s lazy-loads sanctum_sensory_chrome.gd via ResourceLoader.exists + load" % path)
		check(not src.contains(AA_TOKEN_SPACED) and not src.contains(AA_TOKEN_TIGHT),
			"%s uses strictly non-antialiased draws" % path)
		check(not src.contains(FALLBACK_FONT_TOKEN), "%s avoids uncentralized fallback font" % path)


func unit_banner_checks() -> void:
	var stage := Control.new()
	stage.size = Vector2(960, 540)
	root.add_child(stage)

	# 1. Default names in _init() & custom name preservation across _ready().
	var custom_comfort := CHROME.ControllerComfortBanner.new()
	check(custom_comfort.name == "ControllerComfortBanner", "ControllerComfortBanner sets default name in _init()")
	custom_comfort.name = "CustomComfortOverride"
	stage.add_child(custom_comfort)
	await frames(1)
	check(custom_comfort.name == "CustomComfortOverride", "ControllerComfortBanner preserves custom name across _ready()")
	custom_comfort.queue_free()

	var custom_cam := CHROME.CameraViewfinderBanner.new()
	check(custom_cam.name == "CameraViewfinderBanner", "CameraViewfinderBanner sets default name in _init()")
	custom_cam.name = "CustomCamOverride"
	stage.add_child(custom_cam)
	await frames(1)
	check(custom_cam.name == "CustomCamOverride", "CameraViewfinderBanner preserves custom name across _ready()")
	custom_cam.queue_free()

	var custom_audio := CHROME.AudioHornRouteBanner.new()
	check(custom_audio.name == "AudioHornRouteBanner", "AudioHornRouteBanner sets default name in _init()")
	custom_audio.name = "CustomAudioOverride"
	stage.add_child(custom_audio)
	await frames(1)
	check(custom_audio.name == "CustomAudioOverride", "AudioHornRouteBanner preserves custom name across _ready()")
	custom_audio.queue_free()

	var custom_danger := CHROME.DangerHeraldicBanner.new()
	check(custom_danger.name == "DangerHeraldicBanner", "DangerHeraldicBanner sets default name in _init()")
	custom_danger.name = "CustomDangerOverride"
	stage.add_child(custom_danger)
	await frames(1)
	check(custom_danger.name == "CustomDangerOverride", "DangerHeraldicBanner preserves custom name across _ready()")
	custom_danger.queue_free()
	await frames(1)

	# 2. ControllerComfortBanner matrix.
	var comfort := CHROME.ControllerComfortBanner.new()
	comfort.position = Vector2(20, 20)
	comfort.size = Vector2(660, 42)
	stage.add_child(comfort)
	check(comfort.mouse_filter == Control.MOUSE_FILTER_IGNORE and comfort.focus_mode == Control.FOCUS_NONE,
		"ControllerComfortBanner is non-interactive")
	check(is_equal_approx(comfort.custom_minimum_size.y, 42.0), "ControllerComfortBanner height is 42px")
	var base_prefs := {"controller_deadzone": 0.2, "vibration_enabled": true, "vibration_strength": 1.0, "hitstop_duration": 0.5}
	comfort.sync_state(base_prefs, base_prefs.duplicate(), 0, false)
	await frames(2)
	check(not comfort.has_staged_delta and comfort.last_primitive_count > 0 and comfort.last_primitive_count < 60,
		"ControllerComfortBanner idle state draws within primitive budget (%d < 60)" % comfort.last_primitive_count)
	var cand_prefs := {"controller_deadzone": 0.45, "vibration_enabled": true, "vibration_strength": 0.25, "hitstop_duration": 0.0}
	comfort.sync_state(base_prefs, cand_prefs, 2, true)
	await frames(2)
	check(comfort.has_staged_delta and is_equal_approx(comfort.candidate_deadzone, 0.45) and comfort.connected_devices == 2 and comfort.measuring,
		"ControllerComfortBanner reflects staged delta, devices, and active measurement")
	check(comfort.last_primitive_count > 0 and comfort.last_primitive_count < 60,
		"ControllerComfortBanner delta state draws within primitive budget (%d < 60)" % comfort.last_primitive_count)
	comfort.sync_state(base_prefs, {"controller_deadzone": NAN, "vibration_enabled": false, "vibration_strength": 1.0, "hitstop_duration": 1.0}, 1, false)
	await frames(2)
	check(is_equal_approx(comfort.candidate_deadzone, 0.2) and is_equal_approx(comfort.candidate_vibration, 0.0),
		"ControllerComfortBanner clamps non-finite values and disabled vibration safely")
	check(comfort.last_primitive_count > 0 and comfort.last_primitive_count < 60,
		"ControllerComfortBanner muted vibration state draws within primitive budget (%d < 60)" % comfort.last_primitive_count)

	# 3. CameraViewfinderBanner matrix.
	var cam := CHROME.CameraViewfinderBanner.new()
	cam.position = Vector2(20, 74)
	cam.size = Vector2(630, 42)
	stage.add_child(cam)
	check(cam.mouse_filter == Control.MOUSE_FILTER_IGNORE and cam.focus_mode == Control.FOCUS_NONE,
		"CameraViewfinderBanner is non-interactive")
	check(is_equal_approx(cam.custom_minimum_size.y, 42.0), "CameraViewfinderBanner height is 42px")
	cam.sync_state(0, 0.35, 1.0, 0.5, 1.0, false)
	await frames(2)
	check(is_equal_approx(cam.effective_strength(), 0.5) and cam.last_primitive_count > 0 and cam.last_primitive_count < 60,
		"CameraViewfinderBanner follow mode draws within primitive budget (%d < 60)" % cam.last_primitive_count)
	cam.sync_state(1, 0.65, 0.75, 0.0, 0.25, true)
	await frames(2)
	check(is_equal_approx(cam.effective_strength(), 0.75) and cam.has_staged_delta,
		"CameraViewfinderBanner independent mode preserves observation reach at 0 lookahead")
	check(cam.last_primitive_count > 0 and cam.last_primitive_count < 60,
		"CameraViewfinderBanner independent mode draws within primitive budget (%d < 60)" % cam.last_primitive_count)
	cam.sync_state(2, 0.15, 0.25, 1.0, 0.0, true)
	await frames(2)
	check(is_equal_approx(cam.effective_strength(), 0.0) and cam.last_primitive_count > 0 and cam.last_primitive_count < 60,
		"CameraViewfinderBanner disabled mode draws within primitive budget (%d < 60)" % cam.last_primitive_count)

	# 4. AudioHornRouteBanner matrix (all 5 route statuses).
	var horn := CHROME.AudioHornRouteBanner.new()
	horn.position = Vector2(20, 128)
	horn.size = Vector2(610, 42)
	stage.add_child(horn)
	check(horn.mouse_filter == Control.MOUSE_FILTER_IGNORE and horn.focus_mode == Control.FOCUS_NONE,
		"AudioHornRouteBanner is non-interactive")
	check(is_equal_approx(horn.custom_minimum_size.y, 42.0), "AudioHornRouteBanner height is 42px")
	var route_cases := [
		["Default", "Default", 3, 0, false, false, false, "synced"],
		["Default", "Headphones", 3, 1, false, false, false, "staged"],
		["Default", "Headphones", 3, 1, true, false, false, "confirming"],
		["Headphones", "Headphones", 3, 1, false, true, false, "unsaved"],
		["Default", "Speakers", 3, 2, false, false, true, "error"],
	]
	for item in route_cases:
		horn.sync_state(item[0], item[1], item[2], item[3], item[4], item[5], item[6])
		await frames(2)
		check(horn.route_status() == item[7], "AudioHornRouteBanner classifies route status: " + String(item[7]))
		check(horn.last_primitive_count > 0 and horn.last_primitive_count < 60,
			"AudioHornRouteBanner '%s' draws within primitive budget (%d < 60)" % [item[7], horn.last_primitive_count])

	# 5. DangerHeraldicBanner matrix (enabled/disabled, 1-3 slots + clamp from 4, high/low contrast).
	var danger := CHROME.DangerHeraldicBanner.new()
	danger.position = Vector2(20, 182)
	danger.size = Vector2(670, 42)
	stage.add_child(danger)
	check(danger.mouse_filter == Control.MOUSE_FILTER_IGNORE and danger.focus_mode == Control.FOCUS_NONE,
		"DangerHeraldicBanner is non-interactive")
	check(is_equal_approx(danger.custom_minimum_size.y, 42.0), "DangerHeraldicBanner height is 42px")
	check(CHROME.DangerHeraldicBanner.MAX_SLOTS == 3 and CHROME.ROMAN_SLOTS == ["I", "II", "III"],
		"DangerHeraldicBanner aligns MAX_SLOTS=3 and ROMAN_SLOTS I..III with danger_caption_limit range")
	for slot_count in [1, 2, 3]:
		danger.sync_state(true, slot_count, slot_count % 2 == 1, true)
		await frames(2)
		check(danger.caption_limit == slot_count and danger.captions_enabled,
			"DangerHeraldicBanner renders %d/3 stacked caption slot pips" % slot_count)
		check(danger.last_primitive_count > 0 and danger.last_primitive_count < 60,
			"DangerHeraldicBanner %d-slot state draws within primitive budget (%d < 60)" % [slot_count, danger.last_primitive_count])
	danger.sync_state(true, 4, true, true)
	await frames(2)
	check(danger.caption_limit == 3 and danger.captions_enabled,
		"DangerHeraldicBanner clamps out-of-range limit 4 back to 3")
	danger.sync_state(false, 99, false, false)
	await frames(2)
	check(danger.caption_limit == 3 and not danger.captions_enabled and not danger.high_contrast,
		"DangerHeraldicBanner clamps limit upper bound to 3 and renders disabled low-contrast preview")
	danger.sync_state(false, -5, true, false)
	await frames(2)
	check(danger.caption_limit == 1, "DangerHeraldicBanner clamps limit lower bound to 1")

	stage.queue_free()
	await frames(2)


func decorative_motion_freeze_checks() -> void:
	var stage := Control.new()
	stage.size = Vector2(960, 540)
	root.add_child(stage)

	var comfort := CHROME.ControllerComfortBanner.new()
	var cam := CHROME.CameraViewfinderBanner.new()
	var horn := CHROME.AudioHornRouteBanner.new()
	var danger := CHROME.DangerHeraldicBanner.new()
	var banners := [comfort, cam, horn, danger]
	for idx in banners.size():
		banners[idx].position = Vector2(20, 20 + idx * 54)
		banners[idx].size = Vector2(640, 42)
		stage.add_child(banners[idx])

	var prev_enabled := MOTION.enabled
	MOTION.enabled = false
	comfort.sync_state({"controller_deadzone": 0.2, "hitstop_duration": 0.5}, {"controller_deadzone": 0.4, "hitstop_duration": 1.0}, 1, true)
	cam.sync_state(1, 0.35, 1.0, 0.75, 0.75, true)
	horn.sync_state("Default", "Headphones", 2, 1, true, false, false)
	danger.sync_state(true, 3, true, true)
	await frames(2)

	var frozen_motion_before: Array[int] = []
	var frozen_phase_before: Array[float] = []
	var state_before: Array[int] = []
	for banner in banners:
		frozen_motion_before.append(banner.motion_redraws)
		frozen_phase_before.append(banner.pulse_phase)
		state_before.append(banner.state_redraws)

	for _step in 30:
		for banner in banners:
			banner._process(0.05)
	await frames(2)

	for idx in banners.size():
		var banner: Control = banners[idx]
		check(banner.motion_redraws == frozen_motion_before[idx] and is_equal_approx(banner.pulse_phase, frozen_phase_before[idx]),
			"%s performs 0 steady-state redraws while decorative_motion is frozen" % banner.name)

	# Single dirty redraw on value change while frozen, 0 extra redraws on no-op sync.
	comfort.sync_state({"controller_deadzone": 0.2, "hitstop_duration": 0.5}, {"controller_deadzone": 0.5, "hitstop_duration": 1.0}, 1, true)
	comfort.sync_state({"controller_deadzone": 0.2, "hitstop_duration": 0.5}, {"controller_deadzone": 0.5, "hitstop_duration": 1.0}, 1, true)
	cam.sync_state(0, 0.5, 0.5, 0.5, 0.5, true)
	cam.sync_state(0, 0.5, 0.5, 0.5, 0.5, true)
	horn.sync_state("Default", "Speakers", 3, 2, false, false, false)
	horn.sync_state("Default", "Speakers", 3, 2, false, false, false)
	danger.sync_state(true, 2, false, true)
	danger.sync_state(true, 2, false, true)
	for idx in banners.size():
		var banner: Control = banners[idx]
		check(banner.state_redraws == state_before[idx] + 1,
			"%s emits exactly 1 dirty redraw on value change when frozen (and 0 on identical resync)" % banner.name)

	# Unfreeze and verify motion resumes cleanly.
	MOTION.enabled = true
	for _step in 8:
		for banner in banners:
			banner._process(0.05)
	await frames(2)
	for idx in banners.size():
		var banner: Control = banners[idx]
		check(banner.motion_redraws > frozen_motion_before[idx] and banner.pulse_phase > frozen_phase_before[idx],
			"%s resumes gentle decorative pulse when decorative_motion is re-enabled" % banner.name)

	MOTION.enabled = prev_enabled
	stage.queue_free()
	await frames(2)


func _check_dialog_fits(dialog: AcceptDialog, viewport_size: Vector2, label: String) -> void:
	var screen := Rect2(Vector2.ZERO, viewport_size)
	var rect := Rect2(Vector2(dialog.position), Vector2(dialog.size))
	check(screen.encloses(rect), "%s fits viewport %s (rect=%s)" % [label, viewport_size, rect])
	var inside := Rect2(Vector2.ZERO, Vector2(dialog.size))
	for btn in dialog.get_ok_button().get_parent().get_children(true):
		if btn is BaseButton and btn.is_visible_in_tree():
			check(inside.encloses(btn.get_global_rect()), "%s keeps '%s' button inside window" % [label, String(btn.text)])


func production_world_dialog_checks() -> void:
	var world: Node = load("res://scenes/World.tscn").instantiate()
	world.world_resume = false
	world.world_save_path = SAVE_FIXTURE
	root.add_child(world)
	await READY.wait_for(world)
	world.set_process(false)
	world.set_physics_process(false)
	if is_instance_valid(world.player):
		world.player.set_physics_process(false)
	for enemy in get_nodes_in_group("enemy"):
		enemy.set_physics_process(false)

	var ui: Control = world.ui_shell
	check(is_instance_valid(ui), "World UI shell initialized")
	if not is_instance_valid(ui):
		return
	var cam_desk: Node = ui.get_node("CameraObservationDesk")
	var audio_desk: Node = ui.get_node("AudioOutputDesk")
	var danger_desk: Node = ui.get_node("DangerCaptionDesk")

	# Verify ZERO banners/windows eagerly mounted onto ui.settings before opening.
	check(ui.controller_comfort_dialog == null, "ControllerComfortDialog is not constructed during settings init")
	check(cam_desk.viewfinder_banner == null, "CameraViewfinderBanner is lazily deferred until first open")
	check(audio_desk.window == null and audio_desk.route_banner == null, "AudioOutputDesk window and banner are lazily deferred")
	check(danger_desk.window == null and danger_desk.heraldic_banner == null, "DangerCaptionDesk window and banner are lazily deferred")

	world._toggle_audio_settings()
	await frames(3)

	for vp in [Vector2i(1280, 720), Vector2i(960, 540)]:
		root.size = vp
		root.content_scale_size = vp
		await frames(4)
		var vp_tag := "%dx%d" % [vp.x, vp.y]

		# 1. ControllerComfortDialog.
		ui._open_controller_comfort()
		await frames(5)
		var comfort_dlg: ConfirmationDialog = ui.controller_comfort_dialog
		var comfort_banner: Control = comfort_dlg.comfort_banner
		check(is_instance_valid(comfort_banner) and comfort_banner.is_visible_in_tree(),
			"ControllerComfortBanner mounted inside ControllerComfortDialog (%s)" % vp_tag)
		var comfort_layout: Node = comfort_dlg.get_node("SettingsDialogLayout")
		check(comfort_layout.content().get_child(0) is Label,
			"ControllerComfortDialog keeps intro Label at child index 0 (%s)" % vp_tag)
		var before_acc: Dictionary = ui.accessibility.duplicate(true)
		comfort_dlg.deadzone.value = 0.44
		comfort_dlg.hitstop.value = 0.25
		await frames(2)
		check(comfort_banner.has_staged_delta and is_equal_approx(comfort_banner.candidate_deadzone, 0.44)
			and is_equal_approx(comfort_banner.candidate_hitstop, 0.25),
			"ControllerComfortBanner tracks live deadzone and hitstop sliders (%s)" % vp_tag)
		check(ui.accessibility == before_acc, "ControllerComfortBanner staging never mutates live accessibility (%s)" % vp_tag)
		_check_dialog_fits(comfort_dlg, Vector2(vp), "ControllerComfortDialog " + vp_tag)
		comfort_dlg.hide()
		await frames(2)

		# 2. CameraObservationDialog.
		cam_desk.launcher.pressed.emit()
		await frames(5)
		var cam_banner: Control = cam_desk.viewfinder_banner
		check(is_instance_valid(cam_banner) and cam_banner.is_visible_in_tree(),
			"CameraViewfinderBanner mounted lazily inside CameraObservationWindow (%s)" % vp_tag)
		cam_desk.mode_picker.select(1)
		cam_desk.mode_picker.item_selected.emit(1)
		cam_desk.delay_slider.value = 0.6
		cam_desk.distance_slider.value = 0.5
		await frames(2)
		check(cam_banner.observation_mode == 1 and is_equal_approx(cam_banner.observation_delay, 0.6)
			and is_equal_approx(cam_banner.observation_distance, 0.5) and cam_banner.has_staged_delta,
			"CameraViewfinderBanner tracks live mode/delay/distance controls (%s)" % vp_tag)
		_check_dialog_fits(cam_desk.window, Vector2(vp), "CameraObservationWindow " + vp_tag)
		cam_desk.window.hide()
		await frames(2)

		# 3. AudioOutputDialog.
		var route_before := AudioServer.output_device
		audio_desk.open()
		await frames(5)
		var audio_banner: Control = audio_desk.route_banner
		check(is_instance_valid(audio_banner) and audio_banner.is_visible_in_tree(),
			"AudioHornRouteBanner mounted lazily inside AudioOutputDesk window (%s)" % vp_tag)
		var audio_layout: Node = audio_desk.window.get_node("SettingsDialogLayout")
		check(audio_layout.content().get_child(0) is Label,
			"AudioOutputDesk keeps explanation Label at child index 0 (%s)" % vp_tag)
		check(AudioServer.output_device == route_before,
			"AudioHornRouteBanner never mutates AudioServer.output_device (%s)" % vp_tag)
		# Verify stale failed quotes clear on option selection & refresh without disturbing active ok=true quotes.
		audio_desk.pending = {"ok": false, "reason": "device unavailable"}
		audio_desk._sync_route_banner()
		check(audio_banner.route_status() == "error",
			"AudioHornRouteBanner shows error state when quote fails (%s)" % vp_tag)
		audio_desk.options.item_selected.emit(audio_desk.options.selected)
		check(audio_desk.pending.is_empty() and audio_banner.route_status() != "error",
			"Selecting an output option clears stale failed quote error latch (%s)" % vp_tag)
		audio_desk.pending = {"ok": false, "reason": "device unavailable"}
		audio_desk._sync_route_banner()
		audio_desk.refresh()
		check(audio_desk.pending.is_empty() and audio_banner.route_status() != "error",
			"Refreshing output devices clears stale failed quote error latch (%s)" % vp_tag)
		audio_desk.pending = {"ok": true, "device": "Default", "before": "Default", "fingerprint": "active"}
		audio_desk.refresh()
		check(bool(audio_desk.pending.get("ok", false)),
			"Refreshing devices preserves an active ok=true confirmation quote (%s)" % vp_tag)
		audio_desk.pending = {}
		audio_desk._sync_route_banner()
		_check_dialog_fits(audio_desk.window, Vector2(vp), "AudioOutputWindow " + vp_tag)
		audio_desk.window.hide()
		await frames(2)

		# 4. DangerCaptionDesk.
		var danger_before: bool = bool(ui.accessibility.get("danger_captions", false))
		danger_desk.open()
		await frames(5)
		var danger_banner: Control = danger_desk.heraldic_banner
		check(is_instance_valid(danger_banner) and danger_banner.is_visible_in_tree(),
			"DangerHeraldicBanner mounted lazily inside DangerCaptionDesk window (%s)" % vp_tag)
		danger_desk.enabled.button_pressed = true
		danger_desk.contrast.button_pressed = false
		danger_desk.limit.value = 3
		await frames(2)
		check(danger_banner.captions_enabled and not danger_banner.high_contrast and danger_banner.caption_limit == 3,
			"DangerHeraldicBanner tracks live enablement, contrast, and slot limit controls (%s)" % vp_tag)
		check(bool(ui.accessibility.get("danger_captions", false)) == danger_before,
			"DangerHeraldicBanner preview never mutates live danger_captions setting (%s)" % vp_tag)
		_check_dialog_fits(danger_desk.window, Vector2(vp), "DangerCaptionWindow " + vp_tag)
		danger_desk.window.hide()
		await frames(2)

	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	world._close_overlays()
	await frames(2)

	RETIREMENT.retire_tree(world)
	world.free()
	await frames(2)
	AUDIO._stream_cache.clear()
	AUDIO._npc_voice_cache.clear()
	check(await RETIREMENT.drain(self), "World audio owners retired cleanly without leaks")
	for suffix in ["", ".tmp", ".bak", ".previous"]:
		var full := ProjectSettings.globalize_path(SAVE_FIXTURE + suffix)
		if FileAccess.file_exists(full):
			DirAccess.remove_absolute(full)
