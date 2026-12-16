extends SceneTree
## WP-R11-2 validation: Gothic Forged Cold-Iron Pause Reliquary,
## Gilded Wax-Seal Achievement Plaque, and Candlelit NPC Dialogue Portrait Stage.
const READY := preload("res://scripts/world_ready_validation_helper.gd")
const PAUSE_MENU := preload("res://scripts/pause_menu.gd")
const ACHIEVEMENT_NOTICE := preload("res://scripts/achievement_notice.gd")
const DIALOGUE := preload("res://scripts/interface_dialogue.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const AUDIO_RETIREMENT := preload("res://scripts/audio_retirement.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")

var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("R11_PAUSE_DIALOGUE_PLAQUE: " + label)

func frames(count: int) -> void:
	for _i in count:
		await process_frame

func run() -> void:
	var saved_motion := MOTION.enabled
	var saved_size := root.size
	var saved_locale := TranslationServer.get_locale()
	MOTION.enabled = true
	root.size = Vector2i(1280, 720)
	var world: Node = load("res://scenes/World.tscn").instantiate()
	world.world_resume = false
	world.world_save_path = "user://r11_pause_dialogue_plaque.json"
	root.add_child(world)
	await READY.wait_for(world)
	await frames(4)
	await _verify_pause_reliquary(world)
	await _verify_achievement_plaque()
	await _verify_dialogue_portrait_stage(world)
	MOTION.enabled = saved_motion
	TranslationServer.set_locale(saved_locale)
	root.size = saved_size
	if is_instance_valid(world):
		if PAUSE_MENU.is_open(world):
			PAUSE_MENU.toggle(world)
		world._close_overlays()
		AUDIO_RETIREMENT.retire_tree(world)
		world.free()
	await frames(3)
	check(await AUDIO_RETIREMENT.drain(self), "audio drains cleanly before exit")
	for suffix: String in ["", ".tmp", ".bak"]:
		var save_abs := ProjectSettings.globalize_path("user://r11_pause_dialogue_plaque.json" + suffix)
		if FileAccess.file_exists(save_abs):
			DirAccess.remove_absolute(save_abs)
	if failures == 0:
		print("R11_PAUSE_DIALOGUE_PLAQUE_VALIDATION_PASS checks=%d failures=0" % checks)
	else:
		print("R11_PAUSE_DIALOGUE_PLAQUE_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures])
	quit(0 if failures == 0 else 1)

func _verify_pause_reliquary(world: Node) -> void:
	MOTION.enabled = true
	world._close_overlays()
	await frames(2)
	var player: Node = world.player
	var saved_hp: int = int(player.hp)
	var saved_energy: int = int(player.energy)
	var saved_timer: float = float(player.heal_timer)
	var saved_reserved: int = int(player.heal_reserved_cost)
	# Seed an active heal channel timer so we verify PauseMenu.toggle freezes it without locking ui_input_locked.
	player.hp = maxi(1, int(player.max_hp) - 1)
	player.energy = maxi(0, int(player.max_energy) - int(player.heal_energy_cost))
	player.heal_timer = 0.42
	player.heal_reserved_cost = int(player.heal_energy_cost)
	var locked_before: bool = bool(player.ui_input_locked)
	var opened: Node = PAUSE_MENU.toggle(world)
	await frames(3)
	check(is_instance_valid(opened) and PAUSE_MENU.is_open(world), "PauseMenu.toggle opens PauseMenu")
	check(paused, "PauseMenu holds SceneTree pause")
	check(bool(player.ui_input_locked) == locked_before, "PauseMenu leaves player.ui_input_locked untouched")
	await frames(4)
	check(is_equal_approx(float(player.heal_timer), 0.42), "active heal_timer stays frozen while PauseMenu is open")
	var shade := opened.get_node_or_null("Shade") as ColorRect
	var backdrop := opened.get_node_or_null("PauseVelvetBackdrop") as Control
	var panel := opened.find_child("PausePanel", true, false) as PanelContainer
	var chrome := panel.get_node_or_null("PausePanelChrome") as Control if panel != null else null
	var cursor := panel.get_node_or_null("PauseFocusCursor") as Control if panel != null else null
	var heading := opened.find_child("Heading", true, false) as Label
	check(shade != null and shade.mouse_filter == Control.MOUSE_FILTER_STOP, "Shade remains mounted and blocks clicks")
	check(backdrop != null and backdrop.mouse_filter == Control.MOUSE_FILTER_IGNORE and backdrop.get_index() > shade.get_index(),
		"PauseVelvetBackdrop mounts above Shade with MOUSE_FILTER_IGNORE")
	check(panel != null and heading != null and heading.text == "暂停", "PausePanel and Heading remain intact")
	check(chrome != null and chrome.mouse_filter == Control.MOUSE_FILTER_IGNORE and chrome.get_index() == 0,
		"PausePanelChrome mounts at index 0 on PausePanel with MOUSE_FILTER_IGNORE")
	check(cursor != null and cursor.mouse_filter == Control.MOUSE_FILTER_IGNORE and cursor.get_index() == panel.get_child_count() - 1,
		"PauseFocusCursor mounts above controls on PausePanel with MOUSE_FILTER_IGNORE")
	check(backdrop.size.x >= 900.0 and chrome.size.x >= 500.0 and chrome.size.y >= 200.0,
		"Pause reliquary backdrop and chrome fill non-zero bounds (%s, %s)" % [backdrop.size, chrome.size])
	# Verify focus cursor tracks primary button, quick-jump button, and audio slider focus transitions.
	var resume_btn: Button = opened.buttons.get("resume")
	var settings_btn: Button = opened.buttons.get("settings")
	var backpack_btn: Button = opened.buttons.get("backpack")
	var master_slider: HSlider = opened.audio_sliders.get("master")
	check(resume_btn != null and resume_btn.has_focus(), "PauseMenu initially focuses resume button")
	check(bool(cursor.get("has_tracked_focus")) and cursor.call("get_tracked_control") == resume_btn,
		"PauseFocusCursor initially locks onto resume button")
	var resume_target: Rect2 = cursor.get("target_rect")
	settings_btn.grab_focus()
	await frames(2)
	check(cursor.call("get_tracked_control") == settings_btn, "PauseFocusCursor tracks settings button focus")
	var settings_target: Rect2 = cursor.get("target_rect")
	check(settings_target.position.y > resume_target.position.y, "PauseFocusCursor target moves down to settings button")
	if backpack_btn != null:
		backpack_btn.grab_focus()
		await frames(2)
		check(cursor.call("get_tracked_control") == backpack_btn, "PauseFocusCursor tracks QuickJumpRow button focus")
	if master_slider != null:
		master_slider.grab_focus()
		await frames(2)
		check(cursor.call("get_tracked_control") == master_slider, "PauseFocusCursor tracks PauseAudioBox HSlider focus")
	# Reduced decorative motion snaps cursor immediately without glide lag.
	MOTION.enabled = false
	resume_btn.grab_focus()
	await frames(2)
	var snapped_cursor: Rect2 = cursor.get("cursor_rect")
	var snapped_target: Rect2 = cursor.get("target_rect")
	check(snapped_cursor.is_equal_approx(snapped_target), "PauseFocusCursor snaps immediately when DECORATIVE_MOTION.enabled == false")
	MOTION.enabled = true
	# 960x600 compact viewport check with SaveStatus + DiscardLeaveButton expanded.
	root.size = Vector2i(960, 600)
	await frames(3)
	opened.call("_show_save_failure", "title")
	await frames(3)
	check(panel.size.y <= 556.0, "960x600 PausePanel stays <= 556px with save failure expanded (actual=%.1f)" % panel.size.y)
	var compact_bounds := Rect2(Vector2.ZERO, Vector2(960, 600))
	for btn_key in opened.buttons:
		var btn: Control = opened.buttons[btn_key]
		if is_instance_valid(btn) and btn.is_visible_in_tree():
			check(compact_bounds.encloses(btn.get_global_rect()), "960x600 pause button '%s' stays inside viewport" % btn_key)
	root.size = Vector2i(1280, 720)
	await frames(2)
	# Close via PauseMenu.toggle and confirm heal freeze & pause release invariants.
	var closed_result: Node = PAUSE_MENU.toggle(world)
	check(is_equal_approx(float(player.heal_timer), 0.42), "heal_timer remains intact at the instant pause closes")
	await frames(3)
	check(closed_result == null and not paused and not PAUSE_MENU.is_open(world),
		"PauseMenu.toggle closes cleanly and releases SceneTree pause")
	check(float(player.heal_timer) > 0.0 and float(player.heal_timer) <= 0.42, "heal channel resumes without cancelling after pause closes")
	check(not is_instance_valid(opened) or opened.is_queued_for_deletion(), "closed PauseMenu frees without leaking")
	player.heal_timer = saved_timer
	player.heal_reserved_cost = saved_reserved
	player.hp = saved_hp
	player.energy = saved_energy

func _verify_achievement_plaque() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(960, 600)
	root.add_child(view)
	var host := Node.new()
	view.add_child(host)
	var locale_before := TranslationServer.get_locale()
	var english := Translation.new()
	english.locale = "en"
	var translated_batch := "Achievement · The First Thread · Knock on the Bell Gate · Halfway Along"
	english.add_message("成就 · 第一缕线 · 叩开钟门 · 走过半程", translated_batch)
	TranslationServer.add_translation(english)
	# 1. Decorative motion enabled: slide-in, glint sweep, wrapped multi-line English, and fade-out tail.
	MOTION.enabled = true
	TranslationServer.set_locale("en")
	ACHIEVEMENT_NOTICE.show_on(host, ["第一缕线", "叩开钟门", "走过半程"])
	var notice := LEVEL_HOST.find(host, "AchievementNotice")
	check(notice != null and notice.layer == 55, "AchievementNotice mounts at CanvasLayer 55")
	var plaque := notice.get_node_or_null("AchievementPlaque") as Control
	var text_label := notice.get_node_or_null("Text") as Label
	check(plaque != null and text_label != null, "AchievementNotice mounts AchievementPlaque and Text")
	check(plaque.mouse_filter == Control.MOUSE_FILTER_IGNORE and text_label.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"AchievementPlaque and Text ignore pointer input")
	check(plaque.get_index() < text_label.get_index(), "AchievementPlaque renders behind Text")
	check(float(notice.get("slide_offset")) > 0.0 and is_equal_approx(float(notice.get("glint_progress")), 0.0),
		"DECORATIVE_MOTION.enabled=true starts intro slide and glint sweep")
	await frames(2)
	var vp_rect := view.get_visible_rect()
	var intro_label_rect := text_label.get_global_rect()
	var intro_plaque_rect := plaque.get_global_rect()
	check(vp_rect.encloses(intro_label_rect) and vp_rect.encloses(intro_plaque_rect),
		"wrapped long English plaque and text stay inside 960x600 viewport during slide-in (%s, %s)" % [intro_plaque_rect, intro_label_rect])
	check(text_label.get_line_count() > 1, "long translated batch wraps across multiple lines (%d)" % text_label.get_line_count())
	check(intro_plaque_rect.encloses(intro_label_rect), "AchievementPlaque envelops wrapped multi-line Text bounds")
	check(intro_plaque_rect.size.x >= intro_label_rect.size.x + 50.0,
		"AchievementPlaque reserves wax-seal medallion flank width (plaque=%.1f label=%.1f)" % [intro_plaque_rect.size.x, intro_label_rect.size.x])
	# Deterministic intro progression check independent of wall-clock frame duration.
	notice.present(["第一缕线", "叩开钟门", "走过半程"])
	notice._process(0.08)
	var mid_slide := float(notice.get("slide_offset"))
	var mid_glint := float(notice.get("glint_progress"))
	check(mid_slide > 0.0 and mid_slide < 12.0 and mid_glint > 0.0 and mid_glint < 1.0,
		"intro slide and specular glint progress smoothly mid-sweep (slide=%.2f glint=%.2f)" % [mid_slide, mid_glint])
	for _step in 4:
		notice._process(0.08)
	check(is_equal_approx(float(notice.get("slide_offset")), 0.0) and is_equal_approx(float(notice.get("glint_progress")), 1.0),
		"intro slide and glint settle cleanly after 0.28s")
	# Short Chinese single-line re-presentation reuses notice, bumps presentation_serial, and resizes snugly.
	var prev_serial: int = int(notice.presentation_serial)
	TranslationServer.set_locale("zh_CN")
	ACHIEVEMENT_NOTICE.show_on(host, ["第一缕线"])
	await frames(2)
	check(int(notice.presentation_serial) == prev_serial + 1, "re-presenting increments presentation_serial")
	var short_plaque_rect := plaque.get_global_rect()
	var short_label_rect := text_label.get_global_rect()
	check(short_plaque_rect.encloses(short_label_rect) and vp_rect.encloses(short_plaque_rect),
		"short Chinese plaque tightly envelops Text inside viewport")
	check(short_plaque_rect.size.x < intro_plaque_rect.size.x,
		"AchievementPlaque shrinks dynamically for shorter text (short=%.1f long=%.1f)" % [short_plaque_rect.size.x, intro_plaque_rect.size.x])
	# Fade-out tail during final 0.45s.
	notice.left = 0.225
	notice._process(0.0)
	check(text_label.modulate.a > 0.35 and text_label.modulate.a < 0.65 and is_equal_approx(plaque.modulate.a, text_label.modulate.a),
		"final 0.45s fades plaque and Text smoothly in lockstep (alpha=%.2f)" % text_label.modulate.a)
	# 2. Decorative motion disabled: settles immediately with zero slide or glint.
	MOTION.enabled = false
	ACHIEVEMENT_NOTICE.show_on(host, ["八线俱全"])
	await frames(1)
	check(is_equal_approx(float(notice.get("slide_offset")), 0.0) and is_equal_approx(float(notice.get("glint_progress")), 1.0)
		and is_equal_approx(text_label.modulate.a, 1.0) and is_equal_approx(plaque.modulate.a, 1.0),
		"DECORATIVE_MOTION.enabled=false settles AchievementNotice immediately without slide or glint")
	# Self-cleanup on expiry.
	notice.left = 0.01
	notice._process(0.05)
	await frames(2)
	check(not is_instance_valid(notice) or notice.is_queued_for_deletion(), "AchievementNotice frees itself cleanly after countdown")
	TranslationServer.remove_translation(english)
	TranslationServer.set_locale(locale_before)
	view.queue_free()
	await frames(2)
	MOTION.enabled = true

func _verify_dialogue_portrait_stage(world: Node) -> void:
	var ui: Control = world.ui_shell
	var saved_reading: int = int(ui.accessibility.get("subtitle_size", 21))
	var portrait_frame := ui.dialogue.get_node_or_null("DialoguePortraitFrame") as Control
	var reading_focus := ui.dialogue.get_node_or_null("DialogueReadingFocus") as ColorRect
	check(portrait_frame != null and portrait_frame.mouse_filter == Control.MOUSE_FILTER_IGNORE and portrait_frame.focus_mode == Control.FOCUS_NONE,
		"DialogueOverlay mounts non-interactive DialoguePortraitFrame")
	check(reading_focus != null and reading_focus.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"DialogueReadingFocus remains intact and ignores pointer input")
	# Find or fabricate a real NPC to open dialogue through production path.
	var npc: Area2D = null
	for child in LEVEL_HOST.children(world):
		if child is Area2D and String(child.get_meta("kind", "")) == "npc":
			npc = child
			break
	var owned_npc := false
	if npc == null:
		npc = world._make_npc({"id": "npc_gear_cartographer", "name": "测绘者", "dialogue": ["长夜未尽，钟声仍在廊间回荡。"]})
		world.add_child(npc)
		owned_npc = true
	var long_line := "雾灯沿长廊垂落，铜纹与绯线在寒石间低声回应巡礼者的脚步。".repeat(8)
	MOTION.enabled = true
	world._show_dialogue(npc, long_line)
	await frames(3)
	check(ui.dialogue.visible and ui.dialogue_portrait.texture != null, "opening NPC dialogue displays portrait texture")
	check(bool(portrait_frame.get("candle_glow_active")) and float(portrait_frame.get("candle_glow_strength")) > 0.0,
		"DialoguePortraitFrame activates warm candle-rim underglow when portrait texture is present")
	check(ui.dialogue_continue_button.has_focus(), "opening dialogue preserves keyboard start focus on continue button (#937)")
	# Verify DialogueReadingFocus behavior (#980).
	ui.dialogue_scroll.grab_focus()
	await frames(1)
	check(reading_focus.is_visible_in_tree() and not reading_focus.get_rect().intersects(ui.dialogue_scroll.get_rect()),
		"DialogueReadingFocus highlights dialogue_scroll cleanly outside scroll bounds")
	ui.dialogue_continue_button.grab_focus()
	await frames(1)
	check(not reading_focus.visible and ui.dialogue_continue_button.has_focus(),
		"returning focus to continue button hides DialogueReadingFocus")
	# Verify divider strip clearance between dialogue_identity (y=57..85) and dialogue_scroll (y=93).
	var id_end_y: float = ui.dialogue_identity.position.y + ui.dialogue_identity.size.y
	var scroll_top_y: float = ui.dialogue_scroll.position.y
	check(id_end_y <= DIALOGUE.DIVIDER_RULE_Y and DIALOGUE.DIVIDER_RULE_Y <= scroll_top_y,
		"calligraphic divider rule sits cleanly between dialogue_identity (%.1f) and dialogue_scroll (%.1f)" % [id_end_y, scroll_top_y])
	# Verify decorative motion off settles candle glow without error, even from within 0.005 of 0.92.
	portrait_frame.set("candle_glow_strength", 0.9197)
	MOTION.enabled = false
	portrait_frame._process(0.05)
	check(bool(portrait_frame.get("candle_glow_active")) and is_equal_approx(float(portrait_frame.get("candle_glow_strength")), 0.92),
		"DECORATIVE_MOTION.enabled=false settles portrait candle underglow steadily")
	portrait_frame.set("candle_glow_strength", 0.9197)
	portrait_frame.call("sync_portrait_state")
	check(bool(portrait_frame.get("candle_glow_active")) and is_equal_approx(float(portrait_frame.get("candle_glow_strength")), 0.92),
		"sync_portrait_state snaps portrait candle underglow steadily when motion is disabled")
	MOTION.enabled = true
	# Verify 17px and 26px subtitle viewport fit across 1280x720 and 960x600.
	ui.dialogue_inquiry_button.show()
	var route_details := ui.dialogue.get_node("DialogueRouteDetails") as Button
	DIALOGUE.set_route_details_visible(ui, true)
	for dims: Vector2i in [Vector2i(1280, 720), Vector2i(960, 600)]:
		root.size = dims
		for sub_size: int in [17, 26]:
			ui.accessibility["subtitle_size"] = sub_size
			ui._apply_accessibility()
			ui._fit_viewport()
			await frames(2)
			var screen := Rect2(Vector2.ZERO, ui.get_viewport_rect().size)
			check(screen.encloses(ui.dialogue.get_global_rect()),
				"DialogueOverlay stays inside %s at %dpx" % [dims, sub_size])
			check(screen.encloses(portrait_frame.get_global_rect()),
				"DialoguePortraitFrame stays inside %s at %dpx" % [dims, sub_size])
			for ctrl in [ui.dialogue_portrait, ui.dialogue_name, ui.dialogue_identity, ui.dialogue_scroll,
					ui.dialogue_continue_button, ui.dialogue_route_button, ui.dialogue_quest_button,
					ui.dialogue_inquiry_button, route_details, ui.dialogue.get_node("DialogueReader")]:
				if is_instance_valid(ctrl) and ctrl.is_visible_in_tree():
					check(screen.encloses(ctrl.get_global_rect()),
						"dialogue control %s fits inside %s at %dpx" % [ctrl.name, dims, sub_size])
			check(not ui.dialogue_name.get_global_rect().intersects(route_details.get_global_rect()),
				"speaker title clears route details button at %s/%dpx" % [dims, sub_size])
			check(not route_details.get_global_rect().intersects(ui.dialogue_inquiry_button.get_global_rect()),
				"route details clears inquiry button at %s/%dpx" % [dims, sub_size])
	# Close dialogue and verify portrait texture and candle glow turn off cleanly.
	world._close_overlays()
	await frames(2)
	check(ui.dialogue_portrait.texture == null and not bool(portrait_frame.get("candle_glow_active"))
		and is_equal_approx(float(portrait_frame.get("candle_glow_strength")), 0.0),
		"closing dialogue extinguishes portrait candle underglow and clears texture")
	if owned_npc and is_instance_valid(npc):
		npc.free()
	ui.accessibility["subtitle_size"] = saved_reading
	root.size = Vector2i(1280, 720)
	ui._apply_accessibility()
	ui._fit_viewport()
	await frames(2)
