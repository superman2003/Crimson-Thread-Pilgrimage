extends SceneTree
## WP-R17-1 craft validation:
## - LoadoutReliquaryBanner across unavailable / identical / swapped+clamped states
## - ConversionBlueprintBanner across empty / ready / searching / solved (0 & 4 steps) / failed states
## - ThreadBobbinGaugeBanner across invalid / supported (8 actions + reserve) / deficit+reservation_short states
## - BuildReceiptWaxBanner across empty / pending / working / passed (bucketed >8) / mismatch+dirty / cancelled / error states
## - Non-interactive invariants, default name in _init() preserved (never overwritten in _ready())
## - decorative_motion freeze contract (0 steady-state redraws when disabled, 1 redraw on state change)
## - Strictly < 42 non-antialiased GLES3 primitives per banner across every state
## - Production World integration for all 4 dialogs, focus invariants, 1280x720 & 960x540 viewport fit,
##   and leak-free audio retirement.

const CHROME := preload("res://scripts/workshop_loom_chrome.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const READY := preload("res://scripts/world_ready_validation_helper.gd")
const RETIREMENT := preload("res://scripts/audio_retirement.gd")
const AUDIO := preload("res://scripts/audio_director.gd")
const INSPECT := preload("res://scripts/build_receipt_inspector.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")

const SAVE_FIXTURE := "user://r17_workshop_loom_craft_fixture.json"
const RECEIPT_FOLDER := "user://r17_workshop_loom_receipt_fixture"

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


func draw_frame() -> void:
	await process_frame
	RenderingServer.force_draw(false)
	await process_frame


func run() -> void:
	root.size = Vector2i(1280, 720)
	root.gui_embed_subwindows = true

	await unit_banner_checks()
	await decorative_motion_freeze_checks()
	await production_dialog_checks()

	var tag := "R17_WORKSHOP_LOOM_CRAFT_VALIDATION_PASS" if failures == 0 else "R17_WORKSHOP_LOOM_CRAFT_VALIDATION_FAIL"
	print("%s checks=%d failures=%d" % [tag, checks, failures])
	quit(0 if failures == 0 else 1)


func unit_banner_checks() -> void:
	var stage := Control.new()
	stage.size = Vector2(960, 540)
	root.add_child(stage)

	# 1. LoadoutReliquaryBanner
	var loadout_banner := CHROME.LoadoutReliquaryBanner.new()
	check(String(loadout_banner.name) == "LoadoutReliquaryBanner", "LoadoutReliquaryBanner sets default name in _init()")
	loadout_banner.name = "CustomLoadoutReliquary"
	loadout_banner.position = Vector2(16, 16)
	loadout_banner.size = Vector2(700, 42)
	stage.add_child(loadout_banner)
	check(String(loadout_banner.name) == "CustomLoadoutReliquary", "LoadoutReliquaryBanner preserves caller-assigned name across _ready()")
	check(loadout_banner.mouse_filter == Control.MOUSE_FILTER_IGNORE and loadout_banner.focus_mode == Control.FOCUS_NONE,
		"LoadoutReliquaryBanner is non-interactive and focus-safe")
	check(loadout_banner.custom_minimum_size.y >= 40.0 and loadout_banner.custom_minimum_size.y <= 44.0,
		"LoadoutReliquaryBanner height fits 40-44px budget")

	loadout_banner.sync_quote({})
	await draw_frame()
	check(not loadout_banner.actionable and loadout_banner.last_primitive_count > 0 and loadout_banner.last_primitive_count < 42,
		"LoadoutReliquaryBanner unavailable state stays under 42 primitives (%d)" % loadout_banner.last_primitive_count)

	var identical_quote := {
		"ok": true, "can_restore": true, "fingerprint": "a".repeat(64),
		"changes": [], "currency_cost": 0,
		"equipped_families": {"thread_skill": ["cleave", ""], "tool": ["shard", ""], "combat_accessory": ["stride", "", ""], "travel_accessory": ["", "", ""]},
		"resources": {"hp_before": 5, "hp_after": 5, "energy_before": 80, "energy_after": 80},
	}
	loadout_banner.sync_quote(identical_quote)
	await draw_frame()
	check(loadout_banner.actionable and loadout_banner.swapped_count == 0 and not loadout_banner.clamped_resources,
		"LoadoutReliquaryBanner tracks identical actionable quote")
	check(loadout_banner.last_primitive_count > 0 and loadout_banner.last_primitive_count < 42,
		"LoadoutReliquaryBanner identical state stays under 42 primitives (%d)" % loadout_banner.last_primitive_count)

	var worst_quote := {
		"ok": true, "can_restore": true, "fingerprint": "b".repeat(64),
		"currency_cost": 0,
		"changes": [
			{"kind": "crest", "from": "bell", "to": "crimson"},
			{"kind": "slot", "family": "thread_skill", "slot": 0, "from": "needle", "to": "cleave"},
			{"kind": "slot", "family": "thread_skill", "slot": 1, "from": "", "to": "needle"},
			{"kind": "slot", "family": "tool", "slot": 0, "from": "", "to": "shard"},
			{"kind": "slot", "family": "tool", "slot": 1, "from": "", "to": "bell_pin"},
			{"kind": "slot", "family": "combat_accessory", "slot": 0, "from": "", "to": "stride"},
			{"kind": "slot", "family": "combat_accessory", "slot": 1, "from": "", "to": "ward"},
			{"kind": "slot", "family": "travel_accessory", "slot": 0, "from": "", "to": "compass"},
			{"kind": "slot", "family": "travel_accessory", "slot": 1, "from": "", "to": "knot"},
		],
		"equipped_families": {"thread_skill": ["cleave", "needle"], "tool": ["shard", "bell_pin"], "combat_accessory": ["stride", "ward", ""], "travel_accessory": ["compass", "knot", ""]},
		"resources": {"hp_before": 8, "hp_after": 5, "energy_before": 140, "energy_after": 100},
	}
	loadout_banner.sync_quote(worst_quote)
	await draw_frame()
	check(loadout_banner.actionable and loadout_banner.crest_swapped and loadout_banner.clamped_resources and loadout_banner.swapped_count == 9,
		"LoadoutReliquaryBanner reflects crest swap, 8 slot changes, and resource clamp")
	check(loadout_banner.last_primitive_count > 0 and loadout_banner.last_primitive_count < 42,
		"LoadoutReliquaryBanner worst-case all-swapped+clamped stays under 42 primitives (%d)" % loadout_banner.last_primitive_count)

	# 2. ConversionBlueprintBanner
	var conv_banner := CHROME.ConversionBlueprintBanner.new()
	check(String(conv_banner.name) == "ConversionBlueprintBanner", "ConversionBlueprintBanner sets default name in _init()")
	conv_banner.name = "CustomConversionBlueprint"
	conv_banner.position = Vector2(16, 72)
	conv_banner.size = Vector2(780, 42)
	stage.add_child(conv_banner)
	check(String(conv_banner.name) == "CustomConversionBlueprint", "ConversionBlueprintBanner preserves caller-assigned name across _ready()")
	check(conv_banner.mouse_filter == Control.MOUSE_FILTER_IGNORE and conv_banner.focus_mode == Control.FOCUS_NONE,
		"ConversionBlueprintBanner is non-interactive and focus-safe")
	check(conv_banner.custom_minimum_size.y >= 40.0 and conv_banner.custom_minimum_size.y <= 44.0,
		"ConversionBlueprintBanner height fits 40-44px budget")

	for case_row in [
		["empty", 0, 0, 0, 0, 0, 0, 0.0],
		["ready", 2, 5, 2, 0, 0, 3, 0.0],
		["searching", 2, 5, 2, 0, 0, 3, 0.6],
		["solved", 5, 5, 5, 0, 0, 3, 1.0],
		["solved", 1, 6, 6, 4, 64, 4, 1.0],
		["failed", 1, 9, 1, 0, 0, 3, 0.0],
	]:
		conv_banner.sync_plan(case_row[0], case_row[1], case_row[2], case_row[3], case_row[4], case_row[5], case_row[6], case_row[7])
		await draw_frame()
		check(conv_banner.mode == case_row[0] and conv_banner.last_primitive_count > 0 and conv_banner.last_primitive_count < 42,
			"ConversionBlueprintBanner mode=%s steps=%d stays under 42 primitives (%d)" % [case_row[0], case_row[4], conv_banner.last_primitive_count])

	# 3. ThreadBobbinGaugeBanner
	var bobbin_banner := CHROME.ThreadBobbinGaugeBanner.new()
	check(String(bobbin_banner.name) == "ThreadBobbinGaugeBanner", "ThreadBobbinGaugeBanner sets default name in _init()")
	bobbin_banner.name = "CustomThreadBobbin"
	bobbin_banner.position = Vector2(16, 128)
	bobbin_banner.size = Vector2(780, 42)
	stage.add_child(bobbin_banner)
	check(String(bobbin_banner.name) == "CustomThreadBobbin", "ThreadBobbinGaugeBanner preserves caller-assigned name across _ready()")
	check(bobbin_banner.mouse_filter == Control.MOUSE_FILTER_IGNORE and bobbin_banner.focus_mode == Control.FOCUS_NONE,
		"ThreadBobbinGaugeBanner is non-interactive and focus-safe")
	check(bobbin_banner.custom_minimum_size.y >= 40.0 and bobbin_banner.custom_minimum_size.y <= 44.0,
		"ThreadBobbinGaugeBanner height fits 40-44px budget")

	bobbin_banner.sync_preview({})
	await draw_frame()
	check(not bobbin_banner.valid and bobbin_banner.last_primitive_count > 0 and bobbin_banner.last_primitive_count < 42,
		"ThreadBobbinGaugeBanner invalid state stays under 42 primitives (%d)" % bobbin_banner.last_primitive_count)

	var eight_rows: Array = []
	for idx in range(8):
		eight_rows.append({"id": "skill_a", "name": "A", "cost": 10, "before": 100 - idx * 10, "after": 90 - idx * 10, "state": "ok"})
	bobbin_banner.sync_preview({
		"ok": true, "held": 120, "maximum": 140, "reserve": 30, "remaining": 10, "required": 110,
		"deficit": 0, "supported": true, "first_short": -1, "reservation_short": false, "rows": eight_rows,
	})
	await draw_frame()
	check(bobbin_banner.valid and bobbin_banner.supported and bobbin_banner.action_costs.size() == 8 and bobbin_banner.reserve_cost == 30,
		"ThreadBobbinGaugeBanner reflects 8 planned actions + heal reserve")
	check(bobbin_banner.last_primitive_count > 0 and bobbin_banner.last_primitive_count < 42,
		"ThreadBobbinGaugeBanner worst-case 8-action supported stays under 42 primitives (%d)" % bobbin_banner.last_primitive_count)

	bobbin_banner.sync_preview({
		"ok": true, "held": 20, "maximum": 100, "reserve": 35, "remaining": 0, "required": 115,
		"deficit": 95, "supported": false, "first_short": 0, "reservation_short": true, "rows": eight_rows,
	})
	await draw_frame()
	check(bobbin_banner.valid and not bobbin_banner.supported and bobbin_banner.reservation_short and bobbin_banner.deficit == 95,
		"ThreadBobbinGaugeBanner reflects reservation_short deficit")
	check(bobbin_banner.last_primitive_count > 0 and bobbin_banner.last_primitive_count < 42,
		"ThreadBobbinGaugeBanner worst-case deficit stays under 42 primitives (%d)" % bobbin_banner.last_primitive_count)

	# 4. BuildReceiptWaxBanner
	var wax_banner := CHROME.BuildReceiptWaxBanner.new()
	check(String(wax_banner.name) == "BuildReceiptWaxBanner", "BuildReceiptWaxBanner sets default name in _init()")
	wax_banner.name = "CustomBuildReceiptWax"
	wax_banner.position = Vector2(16, 184)
	wax_banner.size = Vector2(780, 42)
	stage.add_child(wax_banner)
	check(String(wax_banner.name) == "CustomBuildReceiptWax", "BuildReceiptWaxBanner preserves caller-assigned name across _ready()")
	check(wax_banner.mouse_filter == Control.MOUSE_FILTER_IGNORE and wax_banner.focus_mode == Control.FOCUS_NONE,
		"BuildReceiptWaxBanner is non-interactive and focus-safe")
	check(wax_banner.custom_minimum_size.y >= 40.0 and wax_banner.custom_minimum_size.y <= 44.0,
		"BuildReceiptWaxBanner height fits 40-44px budget")

	var twelve_files: Array = []
	for idx in range(12):
		twelve_files.append({"path": "f%d.bin" % idx, "bytes": 1024, "status": "一致"})
	var mixed_files: Array = [
		{"path": "a.bin", "bytes": 1024, "status": "一致"},
		{"path": "b.bin", "bytes": 1024, "status": "核对中"},
		{"path": "c.bin", "bytes": 1024, "status": "大小不符"},
		{"path": "d.bin", "bytes": 1024, "status": "待核对"},
	]
	var receipt_cases: Array = [
		["empty", {}],
		["error", {"metadata": {}, "files": [], "error": "missing"}],
		["pending", {"metadata": {"source_commit": "abcdef1234567890".repeat(3).left(40), "source_dirty": false}, "files": [{"path": "a", "bytes": 512, "status": "待核对"}], "matches": 0, "total": 1, "bytes_read": 0, "working": false, "cancelled": false, "passed": false, "error": ""}],
		["working", {"metadata": {"source_commit": "1234567".repeat(6).left(40), "source_dirty": false}, "files": mixed_files, "matches": 1, "total": 4, "bytes_read": 1500, "working": true, "cancelled": false, "passed": false, "error": ""}],
		["passed", {"metadata": {"source_commit": "a".repeat(40), "source_dirty": false}, "files": twelve_files, "matches": 12, "total": 12, "bytes_read": 12288, "working": false, "cancelled": false, "passed": true, "error": ""}],
		["mismatch", {"metadata": {"source_commit": "b".repeat(40), "source_dirty": true}, "files": mixed_files, "matches": 1, "total": 4, "bytes_read": 4096, "working": false, "cancelled": false, "passed": false, "error": ""}],
		["cancelled", {"metadata": {"source_commit": "c".repeat(40), "source_dirty": false}, "files": [{"path": "a", "bytes": 512, "status": "未完成"}], "matches": 0, "total": 1, "bytes_read": 128, "working": false, "cancelled": true, "passed": false, "error": ""}],
	]
	for pair in receipt_cases:
		wax_banner.sync_report(pair[1])
		await draw_frame()
		check(wax_banner.seal_state == pair[0] and wax_banner.pip_states.size() <= 8 and wax_banner.last_primitive_count > 0 and wax_banner.last_primitive_count < 42,
			"BuildReceiptWaxBanner state=%s stays under 42 primitives (%d)" % [pair[0], wax_banner.last_primitive_count])

	stage.queue_free()
	await frames(2)


func decorative_motion_freeze_checks() -> void:
	var saved_motion := MOTION.enabled
	var stage := Control.new()
	stage.size = Vector2(820, 260)
	root.add_child(stage)

	var b1 := CHROME.LoadoutReliquaryBanner.new()
	b1.size = Vector2(700, 42)
	stage.add_child(b1)
	b1.sync_quote({"ok": true, "can_restore": true, "fingerprint": "x".repeat(64), "changes": [{"kind": "crest", "from": "a", "to": "b"}], "equipped_families": {}, "resources": {}})

	var b2 := CHROME.ConversionBlueprintBanner.new()
	b2.position = Vector2(0, 52)
	b2.size = Vector2(700, 42)
	stage.add_child(b2)
	b2.sync_plan("searching", 1, 5, 1, 0, 0, 3, 0.4)

	var b3 := CHROME.ThreadBobbinGaugeBanner.new()
	b3.position = Vector2(0, 104)
	b3.size = Vector2(700, 42)
	stage.add_child(b3)
	b3.sync_preview({"ok": true, "held": 80, "maximum": 100, "reserve": 20, "remaining": 40, "required": 40, "deficit": 0, "supported": true, "first_short": -1, "reservation_short": false, "rows": [{"cost": 20}]})

	var b4 := CHROME.BuildReceiptWaxBanner.new()
	b4.position = Vector2(0, 156)
	b4.size = Vector2(700, 42)
	stage.add_child(b4)
	b4.sync_report({"metadata": {"source_commit": "a".repeat(40), "source_dirty": false}, "files": [{"path": "x", "bytes": 10, "status": "核对中"}], "working": true, "matches": 0, "total": 1, "bytes_read": 5, "passed": false, "cancelled": false, "error": ""})

	MOTION.enabled = true
	await draw_frame()
	for _step in range(4):
		b1._process(0.05)
		b2._process(0.05)
		b3._process(0.05)
		b4._process(0.05)
	check(b1.motion_redraws > 0 and b2.motion_redraws > 0 and b3.motion_redraws > 0 and b4.motion_redraws > 0,
		"All 4 workshop banners animate when decorative_motion.enabled is true")

	MOTION.enabled = false
	var phases := [b1.pulse_phase, b2.pulse_phase, b3.pulse_phase, b4.pulse_phase]
	var draws := [b1.motion_redraws, b2.motion_redraws, b3.motion_redraws, b4.motion_redraws]
	for _step in range(8):
		b1._process(0.05)
		b2._process(0.05)
		b3._process(0.05)
		b4._process(0.05)
	await draw_frame()
	check(b1.pulse_phase == phases[0] and b1.motion_redraws == draws[0], "LoadoutReliquaryBanner produces 0 steady-state redraws when frozen")
	check(b2.pulse_phase == phases[1] and b2.motion_redraws == draws[1], "ConversionBlueprintBanner produces 0 steady-state redraws when frozen")
	check(b3.pulse_phase == phases[2] and b3.motion_redraws == draws[2], "ThreadBobbinGaugeBanner produces 0 steady-state redraws when frozen")
	check(b4.pulse_phase == phases[3] and b4.motion_redraws == draws[3], "BuildReceiptWaxBanner produces 0 steady-state redraws when frozen")

	# Single state redraw on mutation while frozen, 0 on duplicate sync.
	var s1 := b1.state_redraws
	b1.sync_quote({"ok": true, "can_restore": true, "fingerprint": "x".repeat(64), "changes": [{"kind": "crest", "from": "a", "to": "b"}], "equipped_families": {}, "resources": {}})
	check(b1.state_redraws == s1, "LoadoutReliquaryBanner suppresses redundant redraw when state unchanged")
	b1.sync_quote({})
	check(b1.state_redraws == s1 + 1, "LoadoutReliquaryBanner triggers exactly 1 redraw on state change while frozen")

	var s2 := b2.state_redraws
	b2.sync_plan("solved", 1, 5, 5, 2, 16, 3, 1.0)
	check(b2.state_redraws == s2 + 1, "ConversionBlueprintBanner triggers exactly 1 redraw on state change while frozen")

	var s3 := b3.state_redraws
	b3.sync_preview({})
	check(b3.state_redraws == s3 + 1, "ThreadBobbinGaugeBanner triggers exactly 1 redraw on state change while frozen")

	var s4 := b4.state_redraws
	b4.sync_report({})
	check(b4.state_redraws == s4 + 1, "BuildReceiptWaxBanner triggers exactly 1 redraw on state change while frozen")

	MOTION.enabled = saved_motion
	stage.queue_free()
	await frames(2)


func check_window_fit(window: AcceptDialog, label: String, expected_view: Vector2i) -> void:
	var screen: Rect2 = root.get_visible_rect()
	check(Vector2i(screen.size) == expected_view, "%s viewport matches expected %dx%d (got %s)" % [label, expected_view.x, expected_view.y, screen.size])
	var rect := Rect2(Vector2(window.position), Vector2(window.size))
	check(screen.encloses(rect), "%s fits inside %dx%d (%s in %s)" % [label, int(screen.size.x), int(screen.size.y), rect, screen])
	var inside := Rect2(Vector2.ZERO, Vector2(window.size))
	for button in window.get_ok_button().get_parent().get_children(true):
		if button is BaseButton and button.is_visible_in_tree():
			check(inside.encloses(button.get_global_rect()), "%s keeps '%s' button inside window at %dx%d" % [label, String(button.text), int(screen.size.x), int(screen.size.y)])


func set_viewport_size(ui: Control, dims: Vector2i) -> void:
	root.content_scale_size = dims
	root.size = dims
	ui._fit_viewport()
	await frames(4)


func create_receipt_fixture() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(RECEIPT_FOLDER))
	var path := RECEIPT_FOLDER.path_join("payload.bin")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer("workshop-loom-fixture ".repeat(4096).to_utf8_buffer())
	file.close()
	var manifest := {
		"schema_version": 1,
		"source_commit": "e".repeat(40),
		"source_dirty": false,
		"target": "linux",
		"engine": "4.6.1.fixture",
		"qualification": "r17 workshop validation candidate",
		"validation": ["r17-workshop-loom-craft"],
		"files": {"payload.bin": {"bytes": FileAccess.get_file_as_bytes(path).size(), "sha256": FileAccess.get_sha256(path)}},
	}
	file = FileAccess.open(RECEIPT_FOLDER.path_join(INSPECT.MANIFEST), FileAccess.WRITE)
	file.store_string(JSON.stringify(manifest))
	file.close()


func production_dialog_checks() -> void:
	var world: Node = load("res://scenes/World.tscn").instantiate()
	world.world_resume = false
	world.world_save_path = SAVE_FIXTURE
	world.world_slot = 1
	root.add_child(world)
	current_scene = world
	await READY.wait_for(world)
	if not is_instance_valid(world) or not world.initial_region_ready or world.player == null:
		check(false, "Production World published initial region")
		return

	world.set_process(false)
	world.set_physics_process(false)
	world.player.set_physics_process(false)
	world.player.debug_invulnerable = true
	for enemy in get_nodes_in_group("enemy"):
		enemy.set_physics_process(false)
	for child in LEVEL_HOST.children(world):
		if child is Area2D and child.get_meta("kind", "") == "save_point":
			world.player.global_position = child.global_position
			break
	await physics_frame
	await physics_frame

	var ui: Control = world.ui_shell

	# A. LoadoutRestoreDialog inside build overlay (1280x720 + 960x540).
	world.build_system.save_loadout("轻装")
	world.build_system.state.equipped_families.tool[0] = ""
	world.build_system._sync_aliases()
	world._toggle_build()
	await frames(3)
	ui.build_category = "构筑"
	ui._open_loadout_restore("轻装")
	await draw_frame()
	var restore_dialog: ConfirmationDialog = ui.loadout_restore_dialog
	check(is_instance_valid(restore_dialog) and restore_dialog.visible and restore_dialog.get_cancel_button().has_focus(),
		"LoadoutRestoreDialog opens with cancel button focused")
	check(is_instance_valid(restore_dialog.reliquary_banner) and restore_dialog.reliquary_banner.visible,
		"LoadoutRestoreDialog mounts visible LoadoutReliquaryBanner")
	check(restore_dialog.reliquary_banner.actionable and restore_dialog.reliquary_banner.swapped_count >= 1,
		"LoadoutRestoreDialog banner reflects live swapped slot diff")
	check(restore_dialog.reliquary_banner.last_primitive_count > 0 and restore_dialog.reliquary_banner.last_primitive_count < 42,
		"LoadoutRestoreDialog banner draws under 42 primitives (%d)" % restore_dialog.reliquary_banner.last_primitive_count)
	check_window_fit(restore_dialog, "LoadoutRestoreDialog", Vector2i(1280, 720))
	restore_dialog.hide()
	await set_viewport_size(ui, Vector2i(960, 540))
	ui._open_loadout_restore("轻装")
	await frames(5)
	await draw_frame()
	check_window_fit(restore_dialog, "LoadoutRestoreDialog", Vector2i(960, 540))
	restore_dialog.hide()
	await set_viewport_size(ui, Vector2i(1280, 720))

	# B. MaterialConversionPlanDialog inside build -> MaterialExchangeDesk (1280x720 + 960x540).
	world.world_state.capture_region("demo_ch02_rain_foundry_canal", {})
	world.world_state.capture_region("demo_ch03_saltwhite_archive", {})
	world.inventory_counts["pilgrim_permit_01"] = 1
	world.inventory_counts["pilgrim_permit_02"] = 1
	world.inventory_counts["moss_chitin"] = 9
	world.inventory_counts["wet_chitin"] = 0
	world.inventory_counts["salt_crystal_shard"] = 0
	world.currency_count = 100
	var ex_desk: Node = ui.get_node("MaterialExchangeDesk")
	ui.build_panel.get_node("MaterialExchangeButton").pressed.emit()
	await frames(3)
	ex_desk.open_conversion()
	await draw_frame()
	var conv_dialog: AcceptDialog = ex_desk.window.get_node("MaterialConversionPlan")
	check(conv_dialog.visible and conv_dialog.target.has_focus(),
		"MaterialConversionPlanDialog opens with target selector focused")
	check(is_instance_valid(conv_dialog.blueprint_banner) and conv_dialog.blueprint_banner.visible,
		"MaterialConversionPlanDialog mounts visible ConversionBlueprintBanner")
	check(conv_dialog.blueprint_banner.mode == "ready", "ConversionBlueprintBanner starts in ready state")
	for idx in range(conv_dialog.target.item_count):
		if String(conv_dialog.target.get_item_metadata(idx)) == "salt_crystal_shard":
			conv_dialog.target.select(idx)
			conv_dialog.target.item_selected.emit(idx)
			break
	conv_dialog.required.value = 1
	conv_dialog.budget.value = 32
	conv_dialog.reserve.value = 68
	conv_dialog.start()
	for _tick in range(200):
		if conv_dialog.job == null:
			break
		await process_frame
	await draw_frame()
	check(conv_dialog.blueprint_banner.mode == "solved" and conv_dialog.blueprint_banner.step_count == 2,
		"ConversionBlueprintBanner updates live to solved 2-hop conversion chain")
	check(conv_dialog.blueprint_banner.last_primitive_count > 0 and conv_dialog.blueprint_banner.last_primitive_count < 42,
		"ConversionBlueprintBanner draws under 42 primitives (%d)" % conv_dialog.blueprint_banner.last_primitive_count)
	check_window_fit(conv_dialog, "MaterialConversionPlanDialog", Vector2i(1280, 720))
	conv_dialog.hide()
	await set_viewport_size(ui, Vector2i(960, 540))
	ex_desk.open_conversion()
	await frames(5)
	await draw_frame()
	check_window_fit(conv_dialog, "MaterialConversionPlanDialog", Vector2i(960, 540))
	conv_dialog.hide()
	ex_desk.window.hide()
	await set_viewport_size(ui, Vector2i(1280, 720))

	# C. ThreadBudgetDialog inside backpack -> ResourcePurposeWindow (1280x720 + 960x540).
	world._close_overlays()
	await frames(2)
	world._toggle_backpack()
	await frames(3)
	ui.bag.get_node("ResourcePurposeButton").pressed.emit()
	await frames(3)
	var purpose_win: Node = ui.get_node("ResourcePurposeWindow")
	purpose_win.open_thread_budget()
	await draw_frame()
	var thread_dialog: AcceptDialog = purpose_win.thread_budget
	check(thread_dialog.visible and thread_dialog.available.has_focus(),
		"ThreadBudgetDialog opens with available list focused")
	check(is_instance_valid(thread_dialog.bobbin_banner) and thread_dialog.bobbin_banner.visible and thread_dialog.bobbin_banner.valid,
		"ThreadBudgetDialog mounts visible valid ThreadBobbinGaugeBanner")
	thread_dialog.append_action()
	thread_dialog.append_action()
	thread_dialog.reserve.button_pressed = true
	thread_dialog.reserve.toggled.emit(true)
	await draw_frame()
	check(thread_dialog.bobbin_banner.action_costs.size() == 2 and thread_dialog.bobbin_banner.reserve_cost > 0,
		"ThreadBobbinGaugeBanner tracks live action sequence and heal reservation")
	check(thread_dialog.bobbin_banner.last_primitive_count > 0 and thread_dialog.bobbin_banner.last_primitive_count < 42,
		"ThreadBobbinGaugeBanner draws under 42 primitives (%d)" % thread_dialog.bobbin_banner.last_primitive_count)
	check_window_fit(thread_dialog, "ThreadBudgetDialog", Vector2i(1280, 720))
	thread_dialog.hide()
	await set_viewport_size(ui, Vector2i(960, 540))
	purpose_win.open_thread_budget()
	await frames(5)
	await draw_frame()
	check_window_fit(thread_dialog, "ThreadBudgetDialog", Vector2i(960, 540))
	thread_dialog.hide()
	purpose_win.hide()
	await set_viewport_size(ui, Vector2i(1280, 720))

	# D. BuildReceiptDialog inside settings -> CreditsReader (1280x720 + 960x540).
	world._close_overlays()
	await frames(2)
	world._toggle_audio_settings()
	await frames(3)
	var credits: Node = ui.get_node("CreditsReader")
	ui.settings.get_node("CreditsReaderButton").pressed.emit()
	await frames(3)
	create_receipt_fixture()
	credits.open_build_receipt()
	await frames(2)
	var receipt_dialog: AcceptDialog = credits.build_receipt
	receipt_dialog.root_override = ProjectSettings.globalize_path(RECEIPT_FOLDER)
	receipt_dialog.reload_manifest()
	await draw_frame()
	check(receipt_dialog.visible and is_instance_valid(receipt_dialog.wax_banner) and receipt_dialog.wax_banner.visible,
		"BuildReceiptDialog mounts visible BuildReceiptWaxBanner")
	check(receipt_dialog.wax_banner.seal_state == "pending" and receipt_dialog.wax_banner.commit_tag == "#eeeeeee",
		"BuildReceiptWaxBanner displays pending state and short commit stamp")
	receipt_dialog.start_scan()
	for _tick in range(100):
		if not receipt_dialog.model.working:
			break
		await process_frame
	await draw_frame()
	check(receipt_dialog.wax_banner.seal_state == "passed" and receipt_dialog.wax_banner.matches == 1 and receipt_dialog.wax_banner.total == 1,
		"BuildReceiptWaxBanner transitions live to passed sealing-wax state")
	check(receipt_dialog.wax_banner.last_primitive_count > 0 and receipt_dialog.wax_banner.last_primitive_count < 42,
		"BuildReceiptWaxBanner draws under 42 primitives (%d)" % receipt_dialog.wax_banner.last_primitive_count)
	check_window_fit(receipt_dialog, "BuildReceiptDialog", Vector2i(1280, 720))
	receipt_dialog.hide()
	await set_viewport_size(ui, Vector2i(960, 540))
	credits.open_build_receipt()
	await frames(5)
	await draw_frame()
	check_window_fit(receipt_dialog, "BuildReceiptDialog", Vector2i(960, 540))
	receipt_dialog.hide()
	credits.window.hide()
	await set_viewport_size(ui, Vector2i(1280, 720))

	# Clean teardown & audio retirement (0 leaks).
	world._close_overlays()
	await frames(2)
	RETIREMENT.retire_tree(world)
	world.queue_free()
	await frames(5)
	AUDIO._stream_cache.clear()
	AUDIO._npc_voice_cache.clear()
	check(await RETIREMENT.drain(self), "Production World audio owners retire leak-free")

	# Clean temporary user:// files.
	for name in [INSPECT.MANIFEST, "payload.bin"]:
		var full := ProjectSettings.globalize_path(RECEIPT_FOLDER.path_join(name))
		if FileAccess.file_exists(full):
			DirAccess.remove_absolute(full)
	var folder_abs := ProjectSettings.globalize_path(RECEIPT_FOLDER)
	if DirAccess.dir_exists_absolute(folder_abs):
		DirAccess.remove_absolute(folder_abs)
	for name in DirAccess.get_files_at("user://"):
		if name.begins_with(SAVE_FIXTURE.get_file()):
			DirAccess.remove_absolute(ProjectSettings.globalize_path("user://" + name))
