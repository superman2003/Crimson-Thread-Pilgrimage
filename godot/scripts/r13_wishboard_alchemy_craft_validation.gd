extends SceneTree
## WP-R13-2 validation: Bellhart-style Wish Board parchment notices & Pilgrim
## Apothecary brass balance / wax-cord resin strand craft.
##
## Validates in both Headless and OpenGL3 (--disable-render-loop --verbose):
## 1) WishNoticeBackdrop & WishParchmentHeader states: available, accepted,
##    ready, claimed, empty, all 6 regional heraldic crests, step wax beads,
##    GLES3 safety (no antialiased=true, < 65 primitives/control), and
##    decorative_motion.gd freeze behavior.
## 2) AlchemyBalanceTray states: empty, affordable vs deficit tilt, monotonic
##    batch amounts 1..10, resin strand 120->1->100 seal/unseal states (0..7+
##    strands), decorative_motion snap vs glide, and < 65 primitives.
## 3) Live World.tscn integration with FieldContractDesk & MaterialExchangeDesk:
##    preserved node names, detail.text parity, 1280x720 viewport fit, and zero
##    ObjectDB / resource leaks on teardown.

const CHROME := preload("res://scripts/wishboard_alchemy_chrome.gd")
const CONTRACTS := preload("res://scripts/field_contracts.gd")
const MARKET := preload("res://scripts/material_exchange.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const READY := preload("res://scripts/world_ready_validation_helper.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")

const SAVE := "user://r13_wishboard_alchemy_craft_world.json"

var checks := 0
var failures := 0


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("R13_2_FAIL: " + label)
	else:
		print("PASS " + label)


func flush_draw(frames: int = 2) -> void:
	for _i in frames:
		await process_frame
	RenderingServer.force_draw(false)
	await process_frame


func run() -> void:
	AudioServer.set_bus_mute(0, true)
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE + suffix))

	_verify_source_invariants()
	await _verify_standalone_wishboard_states()
	await _verify_standalone_alchemy_balance_tray()
	var world_ok: bool = await _verify_live_world_desks_and_viewport_fit()
	check(world_ok, "live World.tscn desk & viewport fit suite completed cleanly")

	MOTION.enabled = true
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE + suffix))

	if failures > 0:
		push_error("R13_WISHBOARD_ALCHEMY_CRAFT_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures])
		quit(1)
		return
	print("R13_WISHBOARD_ALCHEMY_CRAFT_VALIDATION_PASS checks=%d failures=%d" % [checks, failures])
	quit(0)


func _verify_source_invariants() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/wishboard_alchemy_chrome.gd")
	check(not src.is_empty(), "wishboard_alchemy_chrome.gd source is readable")
	check(not src.contains("GPUParticles2D") and not src.contains("CPUParticles2D"),
		"wishboard_alchemy_chrome.gd contains zero particle systems")
	var has_aa_true := false
	for line in src.split("\n"):
		var code := line.split("#", true, 1)[0]
		if (code.contains("draw_line(") or code.contains("draw_arc(") or code.contains("draw_polyline(") or code.contains("draw_rect(")) and code.contains(", true)"):
			has_aa_true = true
			break
	check(not has_aa_true, "wishboard_alchemy_chrome.gd uses zero antialiased=true draw calls for GLES3 safety")


func _verify_standalone_wishboard_states() -> void:
	var host := HBoxContainer.new()
	host.position = Vector2(20, 20)
	host.size = Vector2(575, 275)
	root.add_child(host)

	var detail := RichTextLabel.new()
	var wrapped: Dictionary = CHROME.wrap_contract_detail(host, detail)
	var frame := wrapped.get("frame") as Control
	var backdrop := wrapped.get("backdrop") as Control
	var header := wrapped.get("header") as Control
	check(frame != null and frame.custom_minimum_size == Vector2(575, 275),
		"WishNoticeFrame preserves exact 575x275 contract detail footprint")
	check(backdrop != null and header != null and detail.get_parent() != null,
		"wrap_contract_detail attaches WishNoticeBackdrop, WishParchmentHeader, and detail RichTextLabel")

	# Test empty selection state
	backdrop.sync_contract({})
	await flush_draw(2)
	check(backdrop.seal_state == "empty" and backdrop.region_index == 0 and backdrop.total_steps == 0,
		"empty contract selection resolves muted scroll state")
	check(header.seal_state == "empty" and header.total_steps == 0,
		"WishParchmentHeader mirrors empty state cleanly")
	check(backdrop.last_draw_primitives > 0 and backdrop.last_draw_primitives < CHROME.MAX_PRIMITIVES,
		"WishNoticeBackdrop empty draw primitives within budget (%d < %d)" % [backdrop.last_draw_primitives, CHROME.MAX_PRIMITIVES])
	check(header.last_draw_primitives > 0 and header.last_draw_primitives < CHROME.MAX_PRIMITIVES,
		"WishParchmentHeader empty draw primitives within budget (%d < %d)" % [header.last_draw_primitives, CHROME.MAX_PRIMITIVES])

	# Test all 4 active contract states: available, accepted, ready, claimed
	var state_cases := [
		{"name": "available", "accepted": false, "ready": false, "claimed": false, "steps": [{"complete": false}, {"complete": false}]},
		{"name": "accepted", "accepted": true, "ready": false, "claimed": false, "steps": [{"complete": true}, {"complete": false}, {"complete": false}]},
		{"name": "ready", "accepted": true, "ready": true, "claimed": false, "steps": [{"complete": true}, {"complete": true}, {"complete": true}]},
		{"name": "claimed", "accepted": true, "ready": true, "claimed": true, "steps": [{"complete": true}, {"complete": true}]},
	]
	for item in state_cases:
		var row := {
			"region": "demo_ch01_moss_bell_court",
			"accepted": item.accepted,
			"ready": item.ready,
			"claimed": item.claimed,
			"steps": item.steps,
		}
		backdrop.sync_contract(row)
		await flush_draw(2)
		var expected_done := 0
		for st in item.steps:
			if st.complete:
				expected_done += 1
		check(backdrop.seal_state == item.name and header.seal_state == item.name,
			"contract state '%s' syncs across backdrop and header" % item.name)
		check(header.completed_steps == expected_done and header.total_steps == item.steps.size(),
			"contract state '%s' wax beads track %d/%d steps" % [item.name, expected_done, item.steps.size()])
		check(backdrop.last_draw_primitives > 0 and backdrop.last_draw_primitives < CHROME.MAX_PRIMITIVES,
			"backdrop state '%s' draw primitive budget ok (%d < %d)" % [item.name, backdrop.last_draw_primitives, CHROME.MAX_PRIMITIVES])
		check(header.last_draw_primitives > 0 and header.last_draw_primitives < CHROME.MAX_PRIMITIVES,
			"header state '%s' draw primitive budget ok (%d < %d)" % [item.name, header.last_draw_primitives, CHROME.MAX_PRIMITIVES])

	# Test all 6 regional heraldic emblem watermarks
	var region_ids := [
		"demo_ch01_moss_bell_court",
		"demo_ch02_rain_foundry_canal",
		"demo_ch03_saltwhite_archive",
		"demo_ch04_broken_string_greenhouse",
		"demo_ch05_obsidian_pilgrim_road",
		"demo_ch06_silent_crown_core",
	]
	for idx in range(region_ids.size()):
		var rid: String = region_ids[idx]
		backdrop.sync_contract({
			"region": rid,
			"accepted": true,
			"ready": false,
			"claimed": false,
			"steps": [{"complete": true}, {"complete": false}],
		})
		await flush_draw(1)
		check(backdrop.region_index == idx + 1 and header.region_index == idx + 1,
			"region crest %d resolves for '%s'" % [idx + 1, rid])
		check(backdrop.last_draw_primitives > 0 and backdrop.last_draw_primitives < CHROME.MAX_PRIMITIVES,
			"region crest %d backdrop primitives ok (%d < %d)" % [idx + 1, backdrop.last_draw_primitives, CHROME.MAX_PRIMITIVES])

	# Test decorative_motion.gd pulse vs freeze on ready gold wax seal
	MOTION.enabled = true
	backdrop.sync_contract({
		"region": "demo_ch06_silent_crown_core",
		"accepted": true,
		"ready": true,
		"claimed": false,
		"steps": [{"complete": true}, {"complete": true}],
	})
	var phase_before: float = backdrop.pulse_phase
	var ticks_before: int = backdrop.motion_ticks
	var stepped: bool = backdrop.step_motion(0.05)
	check(stepped and backdrop.pulse_phase > phase_before and backdrop.motion_ticks == ticks_before + 1,
		"ready gold wax seal pulses cleanly when decorative_motion is enabled")
	MOTION.enabled = false
	var frozen_phase: float = backdrop.pulse_phase
	var frozen_ticks: int = backdrop.motion_ticks
	var frozen_step: bool = backdrop.step_motion(0.05)
	check(not frozen_step and is_equal_approx(backdrop.pulse_phase, frozen_phase) and backdrop.motion_ticks == frozen_ticks,
		"decorative_motion disabled freezes ready gold wax seal pulse with zero redraw ticks")
	await flush_draw(1)
	check(backdrop.last_draw_primitives > 0 and backdrop.last_draw_primitives < CHROME.MAX_PRIMITIVES,
		"frozen ready seal still draws cleanly within primitive budget (%d < %d)" % [backdrop.last_draw_primitives, CHROME.MAX_PRIMITIVES])
	MOTION.enabled = true

	host.free()
	await process_frame


func _verify_standalone_alchemy_balance_tray() -> void:
	var host := VBoxContainer.new()
	host.position = Vector2(20, 20)
	host.size = Vector2(880, 120)
	root.add_child(host)

	var tray := CHROME.create_alchemy_balance_tray(host)
	check(tray != null and tray.name == "AlchemyBalanceTray" and tray.custom_minimum_size == Vector2(880, 96),
		"AlchemyBalanceTray constructs with compact 880x96 footprint")

	# Empty state
	MOTION.enabled = false
	tray.sync_exchange(false, false, 1, 3, 8, 1, 0, 50, false, false, 1)
	await flush_draw(2)
	check(tray.balance_state == "empty" and is_zero_approx(tray.target_tilt) and is_zero_approx(tray.current_tilt),
		"AlchemyBalanceTray empty state rests level at 0.0 rad")
	check(tray.lit_bead_count == 0 and not tray.can_seal_strand and not tray.can_unseal_strand,
		"AlchemyBalanceTray reflects 0 strands and sub-120 resin balance")
	check(tray.last_draw_primitives > 0 and tray.last_draw_primitives < CHROME.MAX_PRIMITIVES,
		"AlchemyBalanceTray empty draw primitives within budget (%d < %d)" % [tray.last_draw_primitives, CHROME.MAX_PRIMITIVES])

	# Batch amounts 1..10: affordable vs deficit tilt monotonicity & exact tribute math
	var prev_aff := 1.0
	var prev_def := -1.0
	var batch_math_ok := true
	var aff_mono_ok := true
	var def_mono_ok := true
	var budget_ok := true
	for b in range(1, 11):
		tray.sync_exchange(true, true, b, 3, 8, 1, mini(b, 7), 120 * b, true, true, 1)
		if tray.input_total != 3 * b or tray.resin_total != 8 * b or tray.output_total != b:
			batch_math_ok = false
		if not (tray.balance_state == "affordable" and tray.target_tilt < 0.0 and tray.target_tilt < prev_aff):
			aff_mono_ok = false
		prev_aff = tray.target_tilt
		if b in [1, 5, 10]:
			await flush_draw(1)
			if tray.last_draw_primitives <= 0 or tray.last_draw_primitives >= CHROME.MAX_PRIMITIVES:
				budget_ok = false

		tray.sync_exchange(true, false, b, 3, 8, 1, 0, 40, false, false, 1)
		if not (tray.balance_state == "deficit" and tray.target_tilt > 0.10 and tray.target_tilt > prev_def):
			def_mono_ok = false
		prev_def = tray.target_tilt
		if b in [1, 5, 10]:
			await flush_draw(1)
			if tray.last_draw_primitives <= 0 or tray.last_draw_primitives >= CHROME.MAX_PRIMITIVES:
				budget_ok = false

	check(batch_math_ok, "AlchemyBalanceTray tribute weights match exact 3*b input + 8*b resin -> 1*b output for batches 1..10")
	check(aff_mono_ok, "AlchemyBalanceTray affordable tilt sits in balanced negative poise monotonically across batches 1..10")
	check(def_mono_ok, "AlchemyBalanceTray deficit tilt rises monotonically across batches 1..10")
	check(budget_ok, "AlchemyBalanceTray draw primitives stay under %d across batch samples 1, 5, 10" % CHROME.MAX_PRIMITIVES)

	# Resin strand wax-cord states: 0, 1, 3, 5, 7 (overflow halo)
	for strands in [0, 1, 3, 5, 7]:
		tray.sync_exchange(true, true, 1, 3, 8, 1, strands, 160 if strands == 0 else 80, strands == 0, strands > 0, 1)
		await flush_draw(1)
		check(tray.lit_bead_count == mini(strands, 5) and tray.held_strands == strands,
			"AlchemyBalanceTray resin wax-cord lights %d/5 beads for held=%d strands" % [tray.lit_bead_count, strands])
		check(tray.last_draw_primitives > 0 and tray.last_draw_primitives < CHROME.MAX_PRIMITIVES,
			"AlchemyBalanceTray strand count %d primitives ok (%d < %d)" % [strands, tray.last_draw_primitives, CHROME.MAX_PRIMITIVES])

	# Smooth glide when decorative_motion enabled vs instant snap when disabled
	MOTION.enabled = true
	tray.sync_exchange(true, true, 1, 3, 8, 1, 1, 120, true, true, 1)
	var start_tilt: float = tray.current_tilt
	tray.sync_exchange(true, false, 6, 3, 8, 1, 1, 120, true, true, 1)
	check(is_equal_approx(tray.current_tilt, start_tilt) and tray.target_tilt > start_tilt,
		"with decorative_motion enabled, changing state initiates smooth tilt transition rather than hard snap")
	var ticks_before: int = tray.motion_ticks
	var moved: bool = tray.step_motion(0.05)
	check(moved and tray.current_tilt > start_tilt and tray.current_tilt < tray.target_tilt and tray.motion_ticks == ticks_before + 1,
		"AlchemyBalanceTray glides smoothly and deterministically toward target_tilt")
	MOTION.enabled = false
	var mid_ticks: int = tray.motion_ticks
	var frozen: bool = tray.step_motion(0.05)
	check(not frozen and is_equal_approx(tray.current_tilt, tray.target_tilt) and tray.motion_ticks == mid_ticks,
		"disabling decorative_motion snaps AlchemyBalanceTray cleanly to target_tilt with zero motion ticks")
	MOTION.enabled = true

	host.free()
	await process_frame


func _verify_live_world_desks_and_viewport_fit() -> bool:
	root.size = Vector2i(1280, 720)
	root.gui_embed_subwindows = true
	var main: Node = load("res://scenes/World.tscn").instantiate()
	main.world_resume = false
	main.world_save_path = SAVE
	root.add_child(main)
	await READY.wait_for(main)
	if not is_instance_valid(main.player):
		check(false, "World.tscn failed to initialize player")
		RETIRE.retire_tree(main)
		main.free()
		await process_frame
		return false
	main.set_process(false)
	main.player.set_physics_process(false)

	var shrine: Area2D
	for child in LEVEL_HOST.children(main):
		if child is Area2D and child.get_meta("kind", "") == "save_point":
			shrine = child
			break
	check(shrine != null, "World.tscn provides an actual shrine save_point")
	main.player.global_position = shrine.global_position
	await physics_frame
	await process_frame
	main._toggle_build()
	await process_frame

	var screen := root.get_visible_rect()
	check(screen.size == Vector2(1280, 720), "live viewport fit checks run at 1280x720")

	# 1) FieldContractDesk live integration
	var c_desk: Node = main.ui_shell.get_node_or_null("FieldContractDesk")
	var c_btn: Button = main.ui_shell.build_panel.get_node_or_null("FieldContractButton") as Button
	check(c_desk != null and c_btn != null, "preserved FieldContractDesk and FieldContractButton nodes exist")
	c_btn.pressed.emit()
	await flush_draw(3)

	var c_win: AcceptDialog = c_desk.window
	check(c_win != null and c_win.name == "FieldContractWindow" and c_win.visible,
		"FieldContractWindow opens cleanly with preserved node name")
	var c_rect := Rect2(Vector2(c_win.position), Vector2(c_win.size))
	check(screen.encloses(c_rect), "FieldContractWindow fits inside 1280x720 screen (%s in %s)" % [c_rect, screen])
	check(is_instance_valid(c_desk.notice_backdrop) and is_instance_valid(c_desk.notice_header),
		"FieldContractDesk builds live WishNoticeBackdrop and WishParchmentHeader")
	check(c_desk.detail is RichTextLabel and not String(c_desk.detail.text).is_empty(),
		"FieldContractDesk preserves detail RichTextLabel text compatibility")
	check(c_desk.notice_backdrop.seal_state == "available" and c_desk.notice_backdrop.region_index == 1,
		"initial ch01 contract renders as available with Moss Bell Court crest (1)")

	# Transition contract through accepted -> ready -> claimed -> empty filter
	var first_contract: Dictionary = CONTRACTS.contracts()[0]
	var cid := String(first_contract.id)
	var acc_q := CONTRACTS.quote(main, cid, "accept")
	check(CONTRACTS.perform(main, cid, "accept", acc_q.fingerprint).ok, "live contract accepts cleanly")
	c_desk.refresh()
	await flush_draw(2)
	check(c_desk.notice_backdrop.seal_state == "accepted", "accepted contract switches stamp to crimson pin-thread")

	for obj in first_contract.objectives:
		main.visited_rooms[String(obj.target)] = true
	c_desk.refresh()
	await flush_draw(2)
	check(c_desk.notice_backdrop.seal_state == "ready" and c_desk.notice_header.completed_steps == first_contract.objectives.size(),
		"completed accepted contract switches stamp to radiant gold ready seal with all wax beads lit")

	var claim_q := CONTRACTS.quote(main, cid, "claim")
	check(CONTRACTS.perform(main, cid, "claim", claim_q.fingerprint).ok, "live contract claims cleanly")
	c_desk.refresh()
	await flush_draw(2)
	check(c_desk.notice_backdrop.seal_state == "claimed", "claimed contract switches stamp to impressed crimson-gold pilgrimage seal")
	check(c_desk.notice_backdrop.last_draw_primitives > 0 and c_desk.notice_backdrop.last_draw_primitives < CHROME.MAX_PRIMITIVES,
		"live FieldContractDesk backdrop draw primitives ok (%d < %d)" % [c_desk.notice_backdrop.last_draw_primitives, CHROME.MAX_PRIMITIVES])

	c_desk.query.text = "__no_matching_wish_r13__"
	c_desk.refresh()
	await flush_draw(1)
	check(c_desk.notice_backdrop.seal_state == "empty" and c_desk.detail.text == "尚无匹配的已知契约。",
		"empty search filter switches parchment notice to muted scroll while preserving exact detail text")
	c_desk.query.text = ""
	c_win.hide()
	await process_frame

	# 2) MaterialExchangeDesk live integration
	var m_desk: Node = main.ui_shell.get_node_or_null("MaterialExchangeDesk")
	var m_btn: Button = main.ui_shell.build_panel.get_node_or_null("MaterialExchangeButton") as Button
	check(m_desk != null and m_btn != null, "preserved MaterialExchangeDesk and MaterialExchangeButton nodes exist")

	var recipe: Dictionary = MARKET.recipes()[1]
	check(main.world_state.capture_region(String(recipe.target_region), {}), "fixture records adjacent region for live exchange")
	main.inventory_counts[recipe.requires_item] = 1
	main.inventory_counts[recipe.input] = 2
	main.inventory_counts[recipe.output] = 0
	main.inventory_counts[MARKET.SEALED_STRAND_ITEM] = 0
	main.currency_count = 40

	m_btn.pressed.emit()
	await flush_draw(3)
	var m_win: AcceptDialog = m_desk.window
	check(m_win != null and m_win.visible, "MaterialExchangeDesk window opens cleanly")
	var m_rect := Rect2(Vector2(m_win.position), Vector2(m_win.size))
	check(screen.encloses(m_rect), "MaterialExchangeDesk window fits inside 1280x720 screen (%s in %s)" % [m_rect, screen])
	for preserved_name in ["MaterialConversionPlanButton", "SealResinStrandButton", "UnsealResinStrandButton", "FieldReceiptsButton"]:
		check(m_win.find_child(preserved_name, true, false) != null, "preserved MaterialExchangeDesk node '%s' exists" % preserved_name)
	check(is_instance_valid(m_desk.balance_tray), "MaterialExchangeDesk builds live AlchemyBalanceTray")
	check(m_desk.balance_tray.balance_state == "deficit" and m_desk.balance_tray.target_tilt > 0.10,
		"insufficient materials tilt live AlchemyBalanceTray into deficit state")

	# Make exchange affordable and test batch=4
	main.inventory_counts[recipe.input] = 30
	main.currency_count = 260
	m_desk.amount.value = 4
	m_desk.refresh()
	await flush_draw(2)
	check(m_desk.balance_tray.balance_state == "affordable" and m_desk.balance_tray.target_tilt < 0.0 and m_desk.balance_tray.input_total == 12 and m_desk.balance_tray.resin_total == 32 and m_desk.balance_tray.output_total == 4,
		"affordable batch=4 balances live AlchemyBalanceTray with 12 input + 32 resin -> 4 output")
	check(m_desk.balance_tray.can_seal_strand and not m_desk.balance_tray.can_unseal_strand and m_desk.balance_tray.resin_balance == 260,
		"live AlchemyBalanceTray shows sealable amber resin balance (260)")

	# Seal 1 resin strand (120 -> 1 strand) and unseal (1 strand -> 100)
	var seal_q := MARKET.quote_seal_strand(main, 1)
	check(MARKET.perform_seal_strand(main, 1, seal_q.fingerprint).ok, "live seal resin strand succeeds (120 -> 1)")
	m_desk.refresh()
	await flush_draw(2)
	check(m_desk.balance_tray.held_strands == 1 and m_desk.balance_tray.lit_bead_count == 1 and m_desk.balance_tray.can_unseal_strand and m_desk.balance_tray.resin_balance == 140,
		"live AlchemyBalanceTray lights 1 amber wax-cord bead and updates resin to 140 after sealing")

	var unseal_q := MARKET.quote_unseal_strand(main, 1)
	check(MARKET.perform_unseal_strand(main, 1, unseal_q.fingerprint).ok, "live unseal resin strand succeeds (1 -> 100)")
	m_desk.refresh()
	await flush_draw(2)
	check(m_desk.balance_tray.held_strands == 0 and m_desk.balance_tray.lit_bead_count == 0 and not m_desk.balance_tray.can_unseal_strand and m_desk.balance_tray.resin_balance == 240,
		"live AlchemyBalanceTray extinguishes bead and reflects 240 resin after unsealing")
	check(m_desk.balance_tray.last_draw_primitives > 0 and m_desk.balance_tray.last_draw_primitives < CHROME.MAX_PRIMITIVES,
		"live AlchemyBalanceTray draw primitives ok (%d < %d)" % [m_desk.balance_tray.last_draw_primitives, CHROME.MAX_PRIMITIVES])

	main._close_overlays()
	await process_frame
	RETIRE.retire_tree(main)
	main.free()
	await process_frame
	check(await RETIRE.drain(self), "World fixture retires audio cleanly with zero leaks")
	return true
