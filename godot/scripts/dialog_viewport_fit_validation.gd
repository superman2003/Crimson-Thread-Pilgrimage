extends SceneTree
## U01/U06: every dialog a page launcher opens fits the 1280x720 logical screen
## (stretch "expand" never shows less height) with its button row inside the
## window, at both the smallest and the largest reading size.
const READY := preload("res://scripts/world_ready_validation_helper.gd")
const LANGUAGE := preload("res://scripts/ui_language.gd")
const LAYOUT := preload("res://scripts/map_control_layout.gd")
const PAGES := ["backpack", "build", "map", "settings"]
const SKIP_LAUNCHERS := ["返回", "关闭", "返回游戏"]
var checks := 0
var failures := 0
var world: Node
var dialogs := 0
var text_sizes := {}

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func frames(count: int) -> void:
	for index in count:
		await process_frame

func launchers(node: Node, out: Array) -> Array:
	for child in node.get_children():
		if child is Window:
			continue
		if child is Button and not (child is OptionButton or child is CheckBox or child is CheckButton) and child.is_visible_in_tree() and not child.disabled and String(child.text) not in SKIP_LAUNCHERS:
			out.append(child)
		launchers(child, out)
	return out

## Single-line labels and buttons whose text is wider than the control.
func clipped_text(node: Node, out: Array) -> Array:
	for child in node.get_children():
		if child is Window or (child is CanvasItem and not child.is_visible_in_tree()):
			continue
		if (child is Label or child is Button) and not String(child.text).strip_edges().is_empty() \
				and not String(child.text).contains("\n") and not (child is Label and child.autowrap_mode != TextServer.AUTOWRAP_OFF):
			var displayed := String(child.atr(child.text))
			var size: int = child.get_theme_font_size("font_size")
			var width: float = child.get_theme_font("font").get_string_size(displayed, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
			if child is Button:
				var style: StyleBox = child.get_theme_stylebox("normal")
				if style != null:
					width += style.get_margin(SIDE_LEFT) + style.get_margin(SIDE_RIGHT)
				if child.icon != null:
					width += child.icon.get_width()
			if width > child.size.x + 1.0:
				out.append("%s '%s'" % [child.get_class(), displayed.left(20)])
		clipped_text(child, out)
	return out

## Largest font among the dialog's visible text, as the body a player reads.
func text_size(node: Node) -> int:
	var largest := 0
	for child in node.get_children():
		if child is Window or (child is CanvasItem and not child.is_visible_in_tree()):
			continue
		if child is RichTextLabel and not String(child.get_parsed_text()).strip_edges().is_empty():
			largest = maxi(largest, child.get_theme_font_size("normal_font_size"))
		elif child is Label and not String(child.text).strip_edges().is_empty():
			largest = maxi(largest, child.get_theme_font_size("font_size"))
		largest = maxi(largest, text_size(child))
	return largest

func windows(node: Node) -> Array:
	var out: Array = []
	for child in node.get_children():
		if child is Window:
			out.append(child)
		out.append_array(windows(child))
	return out

func open_page(page: String) -> void:
	world._close_overlays()
	await frames(2)
	match page:
		"backpack": world._toggle_backpack()
		"build": world._toggle_build()
		"map": world._toggle_map()
		"settings": world._toggle_audio_settings()
	await frames(4)

func sweep(reading: int) -> void:
	var ui: Control = world.ui_shell
	ui.accessibility["subtitle_size"] = reading
	ui._apply_accessibility()
	await frames(2)
	var screen: Rect2 = root.get_visible_rect()
	var seen := {}
	for page in PAGES:
		await open_page(page)
		for launcher in launchers(ui, []):
			if not is_instance_valid(launcher) or launcher.disabled:
				continue
			if not launcher.is_visible_in_tree():
				await open_page(page)
				if not launcher.is_visible_in_tree():
					continue
			var before := {}
			for window in windows(ui):
				before[window] = window.visible
			launcher.pressed.emit()
			await frames(5)
			for window in windows(ui):
				if window is AcceptDialog and window.visible and not before.get(window, false) and not seen.has(window):
					seen[window] = true
					dialogs += 1
					var rect := Rect2(Vector2(window.position), Vector2(window.size))
					var label := "reading %d %s dialog '%s'" % [reading, page, String(launcher.text)]
					text_sizes["%s:%s|%d" % [page, String(launcher.text), reading]] = text_size(window)
					var cut := clipped_text(window, [])
					check(cut.is_empty(), label + " shows its single-line texts whole (cut: %s)" % [cut])
					check(screen.encloses(rect), label + " fits the screen (%s in %s)" % [rect, screen])
					var inside := Rect2(Vector2.ZERO, Vector2(window.size))
					for button in window.get_ok_button().get_parent().get_children(true):
						if button is BaseButton and button.is_visible_in_tree():
							check(inside.encloses(button.get_global_rect()), label + " keeps its '%s' button inside the window" % String(button.text))
			for window in windows(ui):
				if window.visible:
					window.hide()
			await frames(2)

func run() -> void:
	root.size = Vector2i(1280, 720)
	root.gui_embed_subwindows = true
	world = load("res://scenes/World.tscn").instantiate()
	world.world_resume = false
	world.world_save_path = "user://dialog_viewport_fit.json"
	root.add_child(world)
	await READY.wait_for(world)
	await frames(6)
	check(root.get_visible_rect().size == Vector2(1280, 720), "fixture uses the 1280x720 logical screen")
	for reading in [17, 26]:
		await sweep(reading)
	check(dialogs >= 30, "both sweeps opened the page dialogs (%d)" % dialogs)
	# U01/U05: the reading size reaches every page dialog, not only the forms
	# that already had a layout adapter.
	var compared := 0
	for key in text_sizes:
		if not String(key).ends_with("|17"):
			continue
		var name := String(key).trim_suffix("|17")
		if not text_sizes.has(name + "|26") or int(text_sizes[key]) <= 0:
			continue
		compared += 1
		check(int(text_sizes[name + "|26"]) > int(text_sizes[key]), "dialog '%s' text follows the reading size (%d at 17, %d at 26)" % [name, text_sizes[key], text_sizes[name + "|26"]])
	check(compared >= 15, "reading size compared on the page dialogs (%d)" % compared)
	print("DIALOG_READING_COMPARED %d" % compared)
	await compact_english_viewport_checks()
	world._close_overlays()
	await frames(2)
	world.queue_free()
	await frames(3)
	for name in DirAccess.get_files_at("user://"):
		if name.begins_with("dialog_viewport_fit.json"):
			DirAccess.remove_absolute("user://" + name)
	print("DIALOG_VIEWPORT_FIT checks=%d dialogs=%d failures=%d" % [checks, dialogs, failures])
	quit(0 if failures == 0 else 1)


func compact_english_viewport_checks() -> void:
	var ui: Control = world.ui_shell
	var saved_size := root.size
	var saved_locale := TranslationServer.get_locale()
	var saved_catalogue: Translation = LANGUAGE.installed
	var saved_reading: Variant = ui.accessibility.get("subtitle_size", 21)
	root.size = Vector2i(960, 600)
	check(LANGUAGE.apply("en"), "960x600 fit audit applies English locale")
	ui.accessibility["subtitle_size"] = 26
	ui._apply_accessibility()
	ui._fit_viewport()
	await frames(4)
	var screen: Rect2 = root.get_visible_rect()
	check(root.size == Vector2i(960, 600) and screen.size.x >= 960.0 and screen.size.y >= 600.0, "960x600 window is active for compact English checks (win=%s logical=%s)" % [root.size, screen.size])
	# Verify PilgrimageButton overflow hint measures atr(text) in English.
	var probe_btn: Button = preload("res://scripts/pilgrimage_button.gd").new()
	probe_btn.size = Vector2(96, 30)
	probe_btn.add_theme_font_size_override("font_size", 14)
	ui.add_child(probe_btn)
	probe_btn.text = "六区巡礼契约"
	probe_btn._refresh_overflow_hint()
	check(probe_btn.tooltip_text == "六区巡礼契约", "PilgrimageButton sets overflow tooltip when English atr(text) exceeds button width")
	probe_btn.queue_free()
	# Settings non-overlap check (UI-03: npc_landmarks vs ControllerComfortButton).
	await open_page("settings")
	var npc_toggle: Control = ui.accessibility_toggles.get("npc_landmarks")
	var comfort_btn: Control = ui.settings.get_node_or_null("ControllerComfortButton")
	var danger_btn: Control = ui.find_child("DangerCaptionButton", true, false)
	check(npc_toggle != null and comfort_btn != null and not npc_toggle.get_global_rect().intersects(comfort_btn.get_global_rect()),
		"960x600 en settings: npc_landmarks does not overlap ControllerComfortButton")
	check(comfort_btn != null and danger_btn != null and not comfort_btn.get_global_rect().intersects(danger_btn.get_global_rect()),
		"960x600 en settings: ControllerComfortButton does not overlap DangerCaptionButton")
	# Build panel non-overlap check (caption & footer hint vs contract/planner).
	await open_page("build")
	var contract_btn: Control = ui.build_panel.get_node_or_null("FieldContractButton")
	if contract_btn != null and ui.build_footer_hint != null:
		check(not contract_btn.get_global_rect().intersects(ui.build_footer_hint.get_global_rect()),
			"960x600 en build: FieldContractButton clears build_footer_hint")
	if ui.build_art_caption != null and ui.build_detail != null:
		check(not ui.build_art_caption.get_global_rect().intersects(ui.build_detail.get_global_rect()),
			"960x600 en build: build_art_caption clears build_detail")
	# Map toolbar non-overlap check in 960x600 en.
	await open_page("map")
	var map_btns: Array[Control] = []
	for btn_name in ["ZoomOut", "ZoomIn", "Reset", "Return", LAYOUT.FILTER_BUTTON, "MapDirectoryButton", "ExpeditionDeskButton", LAYOUT.HELP_BUTTON]:
		var node := world.map_panel.get_node_or_null(btn_name) as Control
		if node != null and node.is_visible_in_tree():
			map_btns.append(node)
	for i in map_btns.size():
		for j in range(i + 1, map_btns.size()):
			check(not map_btns[i].get_global_rect().intersects(map_btns[j].get_global_rect()),
				"960x600 en map controls do not overlap: %s/%s" % [map_btns[i].name, map_btns[j].name])
	var map_filter := world.map_panel.get_node_or_null(LAYOUT.FILTER_BUTTON) as OptionButton
	var map_help := world.map_panel.get_node_or_null(LAYOUT.HELP_BUTTON) as Control
	if map_filter != null and map_help != null:
		var original_filter := map_filter.selected
		for index in map_filter.item_count:
			map_filter.select(index)
			await frames(2)
			check(not map_filter.get_global_rect().intersects(map_help.get_global_rect()),
				"960x600 en map filter option %d clears Map Legend" % index)
		map_filter.select(original_filter)
	# Dialogue top-right button non-overlap check.
	ui.dialogue.show()
	ui.dialogue_inquiry_button.show()
	var route_btn := ui.dialogue.get_node("DialogueRouteDetails") as Button
	route_btn.show()
	preload("res://scripts/interface_dialogue.gd").set_route_details_visible(ui, true)
	await frames(2)
	var dlg_return: Control = null
	for child in ui.dialogue.get_children():
		if child is Button and String(child.text) == "返回":
			dlg_return = child
			break
	check(dlg_return != null and not ui.dialogue_inquiry_button.get_global_rect().intersects(dlg_return.get_global_rect()),
		"960x600 en dialogue: inquiry button clears Return button")
	check(not route_btn.get_global_rect().intersects(ui.dialogue_inquiry_button.get_global_rect()),
		"960x600 en dialogue: route details button clears inquiry button")
	check(not ui.dialogue_name.get_global_rect().intersects(route_btn.get_global_rect()),
		"960x600 en dialogue: speaker title clears route details button")
	ui.dialogue.hide()
	# Page dialogs + level-owned dialogs fit inside 960x600 at reading size 26 in English.
	var compact_seen := {}
	var compact_dialogs := 0
	for page in PAGES:
		await open_page(page)
		for launcher in launchers(ui, []):
			if not is_instance_valid(launcher) or launcher.disabled:
				continue
			if not launcher.is_visible_in_tree():
				await open_page(page)
				if not launcher.is_visible_in_tree():
					continue
			var before := {}
			for window in windows(world):
				before[window] = window.visible
			launcher.pressed.emit()
			await frames(5)
			for window in windows(world):
				if window is AcceptDialog and window.visible and not before.get(window, false) and not compact_seen.has(window):
					compact_seen[window] = true
					compact_dialogs += 1
					var rect := Rect2(Vector2(window.position), Vector2(window.size))
					var label := "960x600 en reading 26 %s dialog '%s'" % [page, String(launcher.atr(launcher.text))]
					check(screen.encloses(rect), label + " fits 960x600 screen (%s in %s)" % [rect, screen])
					var inside := Rect2(Vector2.ZERO, Vector2(window.size))
					for button in window.get_ok_button().get_parent().get_children(true):
						if button is BaseButton and button.is_visible_in_tree():
							check(inside.encloses(button.get_global_rect()), label + " keeps '%s' inside window" % String(button.atr(button.text)))
			for window in windows(world):
				if window.visible:
					window.hide()
			await frames(2)
	check(compact_dialogs >= 15, "960x600 en sweep checked at least 15 dialogs (%d)" % compact_dialogs)
	# Level-owned dialog check: oversized MapPurchaseDialog clamps min_size & size inside screen.
	var purchase := world.find_child("MapPurchaseDialog", true, false) as AcceptDialog
	if purchase != null:
		purchase.min_size = Vector2i(1400, 900)
		purchase.dialog_text = "购买此区域地图需要 40 碎钱；地图只显示已探索的房间与钟龛。"
		purchase.popup_centered(Vector2i(1400, 900))
		await frames(4)
		var prect := Rect2(Vector2(purchase.position), Vector2(purchase.size))
		check(screen.encloses(prect), "level-owned MapPurchaseDialog clamps oversized min_size/size inside screen (%s in %s)" % [prect, screen])
		purchase.hide()
	# Restore locale, reading size, and window size.
	LANGUAGE.uninstall()
	LANGUAGE.installed = saved_catalogue
	if saved_catalogue != null:
		TranslationServer.add_translation(saved_catalogue)
	if TranslationServer.get_locale() == saved_locale:
		notification(MainLoop.NOTIFICATION_TRANSLATION_CHANGED)
	else:
		TranslationServer.set_locale(saved_locale)
	ui.accessibility["subtitle_size"] = saved_reading
	root.size = saved_size
	ui._apply_accessibility()
	ui._fit_viewport()
	await frames(3)
