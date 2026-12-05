extends SceneTree
## T02: what the real World does with saves it cannot load as they are. A damaged
## save says whether its backup can bring the journey back, and the restore
## button does; a build naming equipment this version lacks is rebuilt from
## story progress instead of pausing autosave; a save in a region this version
## no longer routes resumes at the route start; old v1 / v2 files load and keep
## saving; starting new journeys never overwrites an earlier preserved one.
const WORLD := preload("res://scripts/world_state.gd")
const BUILD := preload("res://scripts/build_system.gd")
const MAIN := preload("res://scripts/main_level.gd")
const AUDIO := preload("res://scripts/audio_retirement.gd")
const READY := preload("res://scripts/world_ready_validation_helper.gd")
const SAVE := "user://save_recovery_validation.json"
const START := "demo_ch01_moss_bell_court"
const RAIN := "demo_ch02_rain_foundry_canal"
var failures := 0
var checks := 0

func _initialize() -> void:
	call_deferred("run")

func tick(count: int = 1) -> void:
	for unused in count:
		await physics_frame
		await process_frame

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)
	else:
		print("PASS " + label)

func clean() -> void:
	var dir := DirAccess.open("user://")
	for name in dir.get_files():
		if name.begins_with(SAVE.get_file()):
			dir.remove(name)

func write_raw(text: String, path: String = SAVE) -> void:
	var handle := FileAccess.open(path, FileAccess.WRITE)
	handle.store_string(text)
	handle.close()

func preserved(label: String) -> Array:
	var found: Array = []
	for name in DirAccess.get_files_at("user://"):
		if name.begins_with(SAVE.get_file() + "." + label + "_"):
			found.append("user://" + name)
	return found

## A mid-journey save: 司铸 repaired, a combat charm worn, a trained skill, a loadout.
func journey(currency: int = 140) -> Dictionary:
	var build := BUILD.new()
	# The smith's badge repair grants 司铸 together with the trip nails.
	for event in ["repair_bell", "tool_mine_found", "charm_shell_found", "skill_ward_learned"]:
		build.unlock_event(event)
	build.switch_crest("bell")
	build.select_tool("mine", 0)
	build.equip_family_slot("shell", "combat_accessory", 0)
	build.state.skill_levels["ward"] = 1
	build.save_loadout("守钟")
	var world := WORLD.new()
	world.capture_global({"currency": currency, "story_flags": {"seal_bell_repaired": true, "tool_mine_found": true, "charm_shell_found": true, "skill_ward_learned": true},
		"inventory_counts": {"moss_chitin": 2}, "build_state": build.serialize(), "current_region": START, "entry": [600, 3000]})
	world.capture_region(RAIN, {"visited_rooms": {"upper_sluice": true}, "boss_defeated": true, "checkpoint": [1830, 3340]})
	return world.data

func boot() -> Node:
	var scene: Node = load("res://scenes/World.tscn").instantiate()
	scene.world_resume = true
	scene.world_save_path = SAVE
	root.add_child(scene)
	current_scene = scene
	await READY.wait_for(scene)
	await tick(4)
	return scene

func retire(scene: Node) -> void:
	scene._close_overlays()
	AUDIO.retire_tree(scene)
	scene.queue_free()
	await tick(6)

func run() -> void:
	clean()
	await damaged_with_backup()
	clean()
	await damaged_without_backup()
	clean()
	await missing_primary_with_backup()
	clean()
	await unknown_build_entries()
	clean()
	await removed_region()
	clean()
	await old_versions()
	clean()
	new_journeys()
	clean()
	install_failure_rollback()
	clean()
	tampered_bounds()
	clean()
	check(await AUDIO.drain(self), "the fixture releases playback")
	print("SAVE_RECOVERY checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)

func damaged_with_backup() -> void:
	write_raw(JSON.stringify(journey()), SAVE + ".bak")
	write_raw("{\"version\": 3, \"currency\": ")
	var scene := await boot()
	check(String(scene.world_initial_error).contains("找到可用备份") and String(scene.world_initial_error).contains("140 碎钱") and String(scene.world_initial_error).contains("恢复当前槽备份"), "a damaged save names its usable backup and where to restore it")
	check(not scene._save_world() and FileAccess.get_file_as_string(SAVE) == "{\"version\": 3, \"currency\": ", "the damaged file is never overwritten")
	check(scene.restore_save_backup(), "the settings restore button accepts the backup")
	await tick(2)
	var restored: Node = current_scene
	await READY.wait_for(restored)
	await tick(4)
	check(restored != scene and restored.currency_count == 140 and restored.build_system.state.crest == "bell" and restored.build_system.state.passives.has("shell"), "the restored journey has its shards, crest and charm back")
	check(restored.world_state.get_region(RAIN).boss_defeated and restored.world_initial_error.is_empty(), "other regions' progress comes back and no warning remains")
	check(preserved("before_restore").size() == 1 and FileAccess.get_file_as_string(preserved("before_restore")[0]) == "{\"version\": 3, \"currency\": ", "the damaged original is kept byte for byte")
	check(restored._save_world(), "autosave works again after the restore")
	await retire(restored)

func damaged_without_backup() -> void:
	write_raw("not json")
	write_raw("also not json", SAVE + ".bak")
	var scene := await boot()
	check(String(scene.world_initial_error).contains("备份也无法读取") and FileAccess.get_file_as_string(SAVE) == "not json", "with no usable backup the message says so and the file stays")
	scene.currency_count = 73
	check(scene.world_save_blocked and not scene._save_world() and scene.world_state.data.currency == 73,
		"a damaged primary keeps the live checkpoint available for travel")
	check(FileAccess.get_file_as_string(SAVE) == "not json" and FileAccess.get_file_as_string(SAVE + ".bak") == "also not json",
		"memory-only checkpoints preserve both damaged files")
	await retire(scene)

func missing_primary_with_backup() -> void:
	var backup := JSON.stringify(journey(173))
	write_raw(backup, SAVE + ".bak")
	var scene := await boot()
	check(scene.world_save_blocked and String(scene.world_initial_error).contains("主档缺失") and String(scene.world_initial_error).contains("173 碎钱"), "an interrupted replacement does not open as an empty slot")
	check(not scene._save_world() and not FileAccess.file_exists(SAVE) and FileAccess.get_file_as_string(SAVE + ".bak") == backup, "startup preserves the only surviving checkpoint")
	check(scene.restore_save_backup(), "the surviving backup can be explicitly restored")
	await tick(2)
	var restored: Node = current_scene
	await READY.wait_for(restored)
	check(not restored.world_save_blocked and restored.currency_count == 173 and restored.world_state.get_region(RAIN).boss_defeated, "the restored slot resumes with its saved progress")
	restored._start_new_journey()
	await tick(2)
	var fresh: Node = current_scene
	await READY.wait_for(fresh)
	check(not fresh.world_save_blocked and fresh._save_world() and fresh.currency_count == 0, "a deliberately restarted journey can save with the old backup present")
	await retire(fresh)

func unknown_build_entries() -> void:
	var data := journey()
	# Names a later or renamed version would write: an unknown charm (also worn and
	# in a loadout) and an unknown crest mechanism.
	data.build_state.unlocked_passives.append("wayfinder")
	data.build_state.equipped_families.travel_accessory[0] = "wayfinder"
	data.build_state.loadouts["旧方案"] = data.build_state.loadouts["守钟"].duplicate(true)
	data.build_state.loadouts["旧方案"].equipped_families.travel_accessory[0] = "wayfinder"
	data.build_state.mechanisms.append("lantern")
	# A crafted clasp holding the compass in the third travel slot (E04).
	data.build_state.crafted = ["clasp_travel"]
	data.build_state.unlocked_passives.append("compass")
	data.build_state.equipped_families.travel_accessory[2] = "compass"
	var original := JSON.stringify(data)
	write_raw(original)
	check(not BUILD.new().restore(data.build_state).ok, "fixture: this build is rejected as it stands")
	var scene := await boot()
	var build: RefCounted = scene.build_system
	check(not scene.world_save_blocked, "autosave keeps running")
	check(String(scene.world_initial_error).contains("按剧情进度重建构筑") and String(scene.world_initial_error).contains("wayfinder"), "the player is told the build was rebuilt and what could not be kept")
	check(build.state.unlocked_crests.has("bell") and build.state.crest == "bell" and build.state.mechanisms.has("bell"), "the repaired crest and its mechanism come back")
	check(build.state.passives.has("shell") and int(build.state.skill_levels.ward) == 1, "the worn charm and the trained direction are kept")
	check(build.state.loadouts.has("守钟") and not build.state.loadouts.has("旧方案"), "a valid loadout is kept, one naming the unknown charm is dropped")
	check(not build.state.unlocked_passives.has("wayfinder") and not build.state.mechanisms.has("lantern"), "unknown entries are dropped")
	check(build.has_part("travel_clasp") and build.state.equipped_families.travel_accessory[2] == "compass" and build.state.passives.has("compass"), "the artisan clasp comes back before the third travel slot is refilled")
	var copies := preserved("before_build_repair")
	check(copies.size() == 1 and FileAccess.get_file_as_string(copies[0]) == original, "the original save is kept byte for byte before any write")
	check(scene._save_world(), "the rebuilt journey saves")
	await retire(scene)
	var again := await boot()
	check(again.world_initial_error.is_empty() and again.build_system.state.passives.has("shell") and preserved("before_build_repair").size() == 1, "the next launch loads cleanly with no second repair")
	await retire(again)
	# A build from a newer game is not rebuilt: autosave stays paused and the file untouched.
	data.build_state = {"version": 4, "future_progress": "keep"}
	var future := JSON.stringify(data)
	write_raw(future)
	var newer := await boot()
	check(newer.world_save_blocked and not newer._save_world() and FileAccess.get_file_as_string(SAVE) == future and preserved("before_build_repair").size() == 1, "a newer game's build is left untouched and autosave stays paused")
	await retire(newer)

func removed_region() -> void:
	var data := journey()
	data.current_region = "demo_ch09_removed_region"
	data.entry = [5000, 4000]
	data.world_location = {}
	data.death_cache = {"region_id": "demo_ch09_removed_region", "position": [5000, 4000], "currency": 30}
	write_raw(JSON.stringify(data))
	var scene := await boot()
	check(String(scene.config.get("id", "")) == START and String(scene.world_initial_error).contains("从巡礼起点继续"), "a save in a removed region resumes at the route start and says why")
	check(scene.build_system.state.crest == "bell" and scene.world_state.get_region(RAIN).boss_defeated, "build and other regions' progress are kept")
	check(scene.currency_count == 140 + 30 and scene.world_state.data.death_cache.is_empty(), "an unreachable 归途结 returns its shards")
	check(scene._save_world(), "the journey saves again")
	var disk := WORLD.new()
	check(disk.read(SAVE) and String(disk.data.current_region) == START and int(disk.data.currency) == 170, "the save now points at a routed region")
	await retire(scene)

func old_versions() -> void:
	# A v1 world file: no build, death cache or campaign coordinates.
	write_raw(JSON.stringify({"version": 1, "inventory_counts": {"moss_chitin": 1}, "currency": 55, "story_flags": {"seal_bell_repaired": true},
		"regions": {}, "current_region": START, "entry": [600, 3000], "hp": 4, "energy": 60}))
	var scene := await boot()
	check(not scene.world_save_blocked and scene.world_initial_error.is_empty() and scene.currency_count == 55, "a v1 save loads with its shards")
	check(scene.build_system.state.unlocked_crests.has("bell"), "a v1 save's story flags grant their crest")
	check(scene._save_world(), "a v1 save keeps saving")
	await retire(scene)
	# A v2 build (two fixed slots, no families) inside a v2 world file.
	var data := journey(88)
	var old_build: Dictionary = data.build_state.duplicate(true)
	old_build.version = 2
	old_build.erase("equipped_families")
	for name in old_build.loadouts:
		old_build.loadouts[name].erase("equipped_families")
	data.version = 2
	data.erase("world_location")
	data.build_state = old_build
	write_raw(JSON.stringify(data))
	scene = await boot()
	check(not scene.world_save_blocked and scene.world_initial_error.is_empty(), "a v2 save with a v2 build loads without repair")
	check(scene.build_system.state.version == 3 and scene.build_system.state.passives.has("shell") and scene.currency_count == 88, "the v2 build migrates with its charm")
	check(scene._save_world(), "a v2 save keeps saving")
	await retire(scene)

func new_journeys() -> void:
	clean()
	var subject := MAIN.new()
	subject.world_save_path = SAVE
	write_raw("journey A")
	check(subject._preserve_previous_journey() and FileAccess.get_file_as_string(SAVE + ".previous") == "journey A", "the first new journey keeps the old one as .previous")
	write_raw("journey B")
	check(subject._preserve_previous_journey() and FileAccess.get_file_as_string(SAVE + ".previous") == "journey B", "the second keeps the latest as .previous")
	var earlier := preserved("previous.earlier")
	check(earlier.size() == 1 and FileAccess.get_file_as_string(earlier[0]) == "journey A", "and the first abandoned journey is kept, not overwritten")
	write_raw("journey C")
	write_raw("stale backup", SAVE + ".bak")
	check(subject._preserve_previous_journey() and FileAccess.get_file_as_string(SAVE + ".previous") == "journey C",
		"the primary journey is archived before beginning again")
	var stale_backups := preserved("bak.previous_backup")
	check(not FileAccess.file_exists(SAVE + ".bak") and stale_backups.size() == 1
		and FileAccess.get_file_as_string(stale_backups[0]) == "stale backup",
		"the old recovery backup is archived and cannot seed the new journey")
	write_raw("surviving backup", SAVE + ".bak")
	check(subject._preserve_previous_journey() and FileAccess.get_file_as_string(SAVE + ".previous") == "surviving backup",
		"starting over when only the backup survives archives that journey")
	var archived_backups := preserved("bak.previous_backup")
	var archived_backup_contents: Array[String] = []
	for path in archived_backups:
		archived_backup_contents.append(FileAccess.get_file_as_string(path))
	archived_backup_contents.sort()
	check(not FileAccess.file_exists(SAVE + ".bak") and archived_backup_contents == ["stale backup", "surviving backup"]
		and preserved("previous.earlier").size() == 3,
		"new journey removes the stale recovery path after archiving old backup and journey history")
	var fresh := WORLD.new()
	check(not fresh.read(SAVE) and fresh.last_error == "missing", "the next journey cannot recover an old slot backup")
	# Per-slot journey_desks & journal_marks are archived and cleared without touching other slots or global records.
	var diff_model := preload("res://scripts/difficulty_setting.gd").new()
	diff_model.attach(SAVE)
	check(diff_model.choose("harsh").ok, "seed per-slot difficulty record before starting over")
	var clock_model := preload("res://scripts/journey_progress.gd").new()
	clock_model.attach(SAVE, false)
	clock_model.seconds = 480.0
	clock_model.flush()
	var marks_store := preload("res://scripts/journal_mark_store.gd").new()
	marks_store.configure(SAVE)
	var sample_doc := {"key": "test_entry", "fingerprint": "a".repeat(64)}
	check(marks_store.capture(sample_doc, 10.0, 100.0, 400.0, 20.0).ok, "seed per-slot journal marks before starting over")
	var other_slot_path := "user://save_recovery_other_slot.json"
	var other_diff := preload("res://scripts/difficulty_setting.gd").new()
	other_diff.attach(other_slot_path)
	check(other_diff.choose("gentle").ok, "seed unrelated slot difficulty record")
	var global_store := preload("res://scripts/journey_desk_store.gd").new()
	global_store.configure("save_recovery_global_probe", "installation")
	check(global_store.write({"keep": true}), "seed installation-wide desk record")
	write_raw(JSON.stringify(journey(91)))
	var diff_bytes := FileAccess.get_file_as_bytes(diff_model.store.path)
	var marks_bytes := FileAccess.get_file_as_bytes(marks_store.path)
	check(subject._preserve_previous_journey(), "preserve_previous_journey archives primary and per-slot auxiliary desks together")
	check(not FileAccess.file_exists(diff_model.store.path) and not FileAccess.file_exists(clock_model.store.path) and not FileAccess.file_exists(marks_store.path),
		"live per-slot difficulty, playtime and journal marks are cleared for the new journey")
	var fresh_diff := preload("res://scripts/difficulty_setting.gd").new()
	fresh_diff.attach(SAVE)
	check(fresh_diff.tier == "standard", "new journey in the same slot starts at standard difficulty without leakage")
	var other_diff_check := preload("res://scripts/difficulty_setting.gd").new()
	other_diff_check.attach(other_slot_path)
	check(other_diff_check.tier == "gentle" and global_store.read().get("keep", false) == true,
		"unrelated slot and installation-wide desk records remain untouched")
	var archived_diff_ok := false
	var desk_dir := ProjectSettings.globalize_path("user://journey_desks")
	var save_hash := SAVE.sha256_text()
	for file_name in DirAccess.get_files_at(desk_dir):
		var fname := String(file_name)
		if fname.contains(save_hash) and fname.contains(".previous_journey_"):
			if fname.begins_with("difficulty_") and FileAccess.get_file_as_bytes(desk_dir.path_join(fname)) == diff_bytes:
				archived_diff_ok = true
			DirAccess.remove_absolute(desk_dir.path_join(fname))
	var archived_marks_ok := false
	for file_name in DirAccess.get_files_at("user://"):
		var fname := String(file_name)
		if fname.begins_with("journal_marks_" + save_hash + ".cfg.previous_journey_"):
			if FileAccess.get_file_as_bytes("user://" + fname) == marks_bytes:
				archived_marks_ok = true
			DirAccess.remove_absolute(ProjectSettings.globalize_path("user://" + fname))
	check(archived_diff_ok and archived_marks_ok, "archived per-slot desk and journal mark copies match original bytes")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(other_diff.store.path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(global_store.path))
	subject.free()

class PartialInstallFailureWorld extends WORLD:
	func _install_candidate(temporary: String, absolute: String) -> Error:
		if temporary.ends_with(".tmp") and not temporary.ends_with(".rollback.tmp"):
			DirAccess.remove_absolute(absolute)
			return ERR_FILE_CANT_WRITE
		return super._install_candidate(temporary, absolute)

class FailedBackupReplaceWorld extends WORLD:
	func _move_backup_candidate(_pending: String, _backup_absolute: String) -> Error:
		return ERR_FILE_CANT_WRITE

func install_failure_rollback() -> void:
	var original_data := journey(215)
	var original_text := JSON.stringify(original_data)
	write_raw(original_text)
	var writer := PartialInstallFailureWorld.new()
	check(writer.read(SAVE), "rollback fixture reads original primary save")
	var updated_data := journey(340)
	check(not writer.write_candidate(updated_data, SAVE), "simulated partial rename failure reports write failure")
	check(writer.last_error.contains("cannot install save"), "simulated failure explains install error")
	check(FileAccess.file_exists(SAVE) and FileAccess.get_file_as_string(SAVE) == original_text,
		"failed primary install restores original save byte for byte from verified backup")
	check(FileAccess.file_exists(SAVE + ".bak") and FileAccess.get_file_as_string(SAVE + ".bak") == original_text,
		"verified backup stays intact after primary rollback")
	check(not FileAccess.file_exists(SAVE + ".tmp") and not FileAccess.file_exists(SAVE + ".rollback.tmp"),
		"temporary and rollback staging files are cleaned up after failure")
	# Failed `.bak` replacement must roll back the previous `.bak` instead of losing both old and new backups.
	var prev_backup_text := JSON.stringify(journey(111))
	write_raw(prev_backup_text, SAVE + ".bak")
	var bak_fail_writer := FailedBackupReplaceWorld.new()
	check(bak_fail_writer.read(SAVE), "backup-rollback fixture reads current primary")
	check(not bak_fail_writer.write_candidate(journey(400), SAVE), "failed .bak replacement aborts primary write")
	check(FileAccess.get_file_as_string(SAVE) == original_text and FileAccess.get_file_as_string(SAVE + ".bak") == prev_backup_text,
		"failed .bak replacement rolls back previous .bak intact and preserves primary")
	check(not FileAccess.file_exists(SAVE + ".bak.pending"), "failed .bak replacement cleans up pending copy")
	# restore_backup normalizes JSON float counters back to TYPE_INT matching read().
	var restore_data := journey(188)
	restore_data.death_cache = {"region_id": START, "position": [600, 3000], "currency": 44}
	restore_data.regions[RAIN].bell_count = 3
	write_raw(JSON.stringify(restore_data), SAVE + ".bak")
	var restorer := WORLD.new()
	check(restorer.restore_backup(SAVE), "restore_backup installs validated backup")
	check(typeof(restorer.data.version) == TYPE_INT and typeof(restorer.data.currency) == TYPE_INT
		and typeof(restorer.data.inventory_counts["moss_chitin"]) == TYPE_INT
		and typeof(restorer.data.regions[RAIN].bell_count) == TYPE_INT
		and typeof(restorer.data.death_cache["currency"]) == TYPE_INT,
		"restore_backup normalizes integer counters identically to read()")

func tampered_bounds() -> void:
	const COORD := preload("res://scripts/world_coordinates.gd")
	var layout_ver := COORD.layout_version()
	check(not COORD.valid_location({"layout_version": layout_ver, "region_id": "demo_ch09_removed_region", "position": [0, 0]}, "demo_ch09_removed_region", Vector2.ZERO), "world_coordinates rejects forged non-empty world_location for unrouted region")
	check(COORD.valid_location({}, "demo_ch09_removed_region", Vector2.ZERO), "world_coordinates allows empty world_location for retired region so T02 fallback recovers")
	check(COORD.valid_location({}, "", Vector2.ZERO), "world_coordinates still allows empty current_region on fresh saves")
	var live := WORLD.new()
	check(not live.capture_global({"current_region": "../escape"}), "capture_global rejects path-traversal current_region")
	for case_data in [
		["extreme_hp", func(d: Dictionary): d.hp = 1e308],
		["huge_hp", func(d: Dictionary): d.hp = 9999],
		["negative_energy", func(d: Dictionary): d.energy = -50],
		["huge_energy", func(d: Dictionary): d.energy = 50000],
		["huge_currency", func(d: Dictionary): d.currency = 100000000],
		["traversal_region", func(d: Dictionary): d.current_region = "../escape"; d.world_location = {}],
		["invalid_charset_region", func(d: Dictionary): d.current_region = "Bad/Region!"; d.world_location = {}],
		["overlong_region", func(d: Dictionary): d.current_region = "a".repeat(65); d.world_location = {}],
		["forged_unrouted_world_location", func(d: Dictionary): d.current_region = "demo_ch09_removed_region"; d.world_location = {"layout_version": layout_ver, "region_id": "demo_ch09_removed_region", "position": [0, 0]}],
		["traversal_death_cache_region", func(d: Dictionary): d.death_cache = {"region_id": "../escape", "position": [100, 200], "currency": 10}],
		["extra_death_cache_key", func(d: Dictionary): d.death_cache = {"region_id": START, "position": [100, 200], "currency": 10, "extra": 1}],
		["injected_top_level_key", func(d: Dictionary): d["injected_admin"] = true],
		["extra_world_location_key", func(d: Dictionary): d.world_location["extra"] = 1],
	]:
		var mutated: Dictionary = journey().duplicate(true)
		(case_data[1] as Callable).call(mutated)
		write_raw(JSON.stringify(mutated))
		var reader := WORLD.new()
		check(not reader.read(SAVE), "tampered save rejected: " + String(case_data[0]))
