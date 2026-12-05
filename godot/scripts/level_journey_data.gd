extends RefCounted
const LEVEL_HOST := preload("res://scripts/level_host.gd")
## Starting a new journey (dialog, backup of the previous one) and loading JSON and shared world metadata.
## Moved out of main_level.gd unchanged in behaviour; it keeps one-line
## methods of the same names, so callers and validations are unaffected.
const AUDIO_DIRECTOR_SCRIPT := preload("res://scripts/audio_director.gd")
const WORLD_STATE_SCRIPT := preload("res://scripts/world_state.gd")

static func build_new_journey_dialog(level: Node) -> void:
    level.new_journey_dialog = ConfirmationDialog.new()
    level.new_journey_dialog.title = "重新开始巡礼"
    level.new_journey_dialog.dialog_text = "是否从苔钟庭开始新的旅途？当前归途记录会保留为上一段旅途的备份。"
    level.new_journey_dialog.ok_button_text = "开始新旅途"
    level.new_journey_dialog.cancel_button_text = "继续当前旅途"
    level.new_journey_dialog.theme = level.ui_shell.theme if level.ui_shell != null else null
    LEVEL_HOST.region_parent(level).add_child(level.new_journey_dialog)
    level.new_journey_dialog.confirmed.connect(level._start_new_journey)
    level.new_journey_dialog.canceled.connect(func():
        level.active_overlay = ""
        level._sync_ui_input_lock())
    level.new_journey_dialog.about_to_popup.connect(func():
        if is_instance_valid(level.new_journey_dialog):
            level.new_journey_dialog.get_cancel_button().call_deferred("grab_focus"))


static func _slot_auxiliary_paths(save_path: String) -> Array[String]:
    var found: Array[String] = []
    if save_path.is_empty():
        return found
    var save_hash := save_path.sha256_text()
    var desk_dir_path := ProjectSettings.globalize_path("user://journey_desks")
    if DirAccess.dir_exists_absolute(desk_dir_path):
        var json_suffix := "_%s.json" % save_hash
        var backup_suffix := "%s.preference-backup" % json_suffix
        var names := DirAccess.get_files_at(desk_dir_path)
        names.sort()
        for file_name in names:
            var entry := String(file_name)
            if entry.ends_with(json_suffix) or entry.ends_with(backup_suffix):
                found.append("user://journey_desks/" + entry)
    for marks_path in [
        "user://journal_marks_%s.cfg" % save_hash,
        "user://journal_marks_%s.cfg.preference-backup" % save_hash,
    ]:
        if FileAccess.file_exists(marks_path):
            found.append(marks_path)
    return found


static func preserve_previous_journey(level: Node) -> bool:
    # Wait for any background save-backup thread before locking the write mutex
    # so it cannot write back a stale `.bak` after the new journey clears this slot.
    var loader: Variant = level.get("world_loader")
    if loader != null and loader is Object:
        var backup_job: Variant = loader.get("save_backup_job")
        if backup_job != null and backup_job is Object:
            if backup_job.has_method("drain"):
                backup_job.call("drain")
            elif backup_job.has_method("shutdown"):
                backup_job.call("shutdown")
    WORLD_STATE_SCRIPT._file_write_mutex.lock()
    var ok := _preserve_previous_journey_locked(level)
    WORLD_STATE_SCRIPT._file_write_mutex.unlock()
    return ok


static func _preserve_previous_journey_locked(level: Node) -> bool:
    var save_path := String(level.world_save_path)
    var absolute := ProjectSettings.globalize_path(save_path)
    var source := absolute
    if not FileAccess.file_exists(source):
        source = absolute + ".bak"
        if not FileAccess.file_exists(source):
            source = ""
    var slot_records := _slot_auxiliary_paths(save_path)
    if source.is_empty() and slot_records.is_empty():
        return true
    var backup := absolute + ".bak"
    if not source.is_empty():
        if DirAccess.dir_exists_absolute(absolute + ".previous"):
            return false
        # T02: `.previous` holds the latest abandoned journey; an earlier one moves
        # to its own name first instead of being overwritten.
        if FileAccess.file_exists(save_path + ".previous") and WORLD_STATE_SCRIPT.preserve_copy(save_path + ".previous", "earlier").is_empty():
            return false
        if FileAccess.file_exists(backup):
            var archived_backup := WORLD_STATE_SCRIPT.preserve_copy(backup, "previous_backup")
            if archived_backup.is_empty() or not WORLD_STATE_SCRIPT._files_identical(backup, archived_backup):
                return false
        if DirAccess.copy_absolute(source, absolute + ".previous") != OK or not WORLD_STATE_SCRIPT._files_identical(source, absolute + ".previous"):
            return false
    for record_path in slot_records:
        var archived_record := WORLD_STATE_SCRIPT.preserve_copy(record_path, "previous_journey")
        if archived_record.is_empty() or not WORLD_STATE_SCRIPT._files_identical(record_path, archived_record):
            return false
    if source == absolute and DirAccess.remove_absolute(absolute) != OK:
        return false
    if not source.is_empty() and FileAccess.file_exists(backup) and DirAccess.remove_absolute(backup) != OK:
        return false
    for record_path in slot_records:
        if FileAccess.file_exists(record_path) and DirAccess.remove_absolute(ProjectSettings.globalize_path(record_path)) != OK:
            return false
    return true


static func start_new_journey(level: Node) -> void:
    if not level._preserve_previous_journey():
        level._toast("旧旅途无法安全备份，当前记录已保留。")
        level.active_overlay = ""
        level._sync_ui_input_lock()
        return
    # Keep the old scene's shared snapshot valid until it has left the tree.
    AUDIO_DIRECTOR_SCRIPT.clear_exploration_resume()
    level.world_loading = true
    level._replace_with_save_slot(level.world_slot, level.world_save_path, false)


static func load_json(level: Node, path: String) -> Dictionary:
    var file := FileAccess.open(path, FileAccess.READ)
    if file == null:
        return {}
    var parsed = JSON.parse_string(file.get_as_text())
    return parsed if typeof(parsed) == TYPE_DICTIONARY else {}


static func load_world_shared_json(level: Node, path: String) -> Dictionary:
    if not level.world_mode:
        return level._load_json(path)
    var canonical_path: String = level._world_shared_metadata_key(path)
    level.world_shared_metadata_probes[canonical_path] = int(level.world_shared_metadata_probes.get(canonical_path, 0)) + 1
    var stat_file = FileAccess.open(canonical_path, FileAccess.READ)
    if stat_file == null:
        level.world_shared_metadata_cache.erase(canonical_path)
        level.world_shared_metadata_failures[canonical_path] = int(level.world_shared_metadata_failures.get(canonical_path, 0)) + 1
        return {}
    var source_size = stat_file.get_length()
    stat_file.close()
    var source_mtime = FileAccess.get_modified_time(canonical_path)
    var cached: Variant = level.world_shared_metadata_cache.get(canonical_path)
    if cached is Dictionary and int(cached.get("size", -1)) == source_size and int(cached.get("mtime", -1)) == source_mtime:
        return (cached.get("data", {}) as Dictionary).duplicate(true)

    # A changed or unreadable source must never fall back to a stale snapshot.
    level.world_shared_metadata_cache.erase(canonical_path)
    var file = FileAccess.open(canonical_path, FileAccess.READ)
    if file == null:
        level.world_shared_metadata_failures[canonical_path] = int(level.world_shared_metadata_failures.get(canonical_path, 0)) + 1
        return {}
    var read_size = file.get_length()
    var text = file.get_as_text()
    file.close()
    var bytes_read = read_size
    level.world_shared_metadata_reads[canonical_path] = int(level.world_shared_metadata_reads.get(canonical_path, 0)) + 1
    level.world_shared_metadata_bytes[canonical_path] = int(level.world_shared_metadata_bytes.get(canonical_path, 0)) + bytes_read
    level.world_shared_metadata_parses[canonical_path] = int(level.world_shared_metadata_parses.get(canonical_path, 0)) + 1
    var parser := JSON.new()
    var parse_error = parser.parse(text)
    var parsed: Variant = parser.data
    if parse_error != OK or not parsed is Dictionary:
        level.world_shared_metadata_failures[canonical_path] = int(level.world_shared_metadata_failures.get(canonical_path, 0)) + 1
        return {}
    level.world_shared_metadata_cache[canonical_path] = {"mtime": FileAccess.get_modified_time(canonical_path),
        "size": read_size, "data": parsed.duplicate(true)}
    return parsed.duplicate(true)


static func world_shared_metadata_snapshot(level: Node) -> Dictionary:
    return {"cache_paths": level.world_shared_metadata_cache.keys().duplicate(),
        "probes": level.world_shared_metadata_probes.duplicate(true),
        "reads": level.world_shared_metadata_reads.duplicate(true),
        "bytes": level.world_shared_metadata_bytes.duplicate(true),
        "parses": level.world_shared_metadata_parses.duplicate(true),
        "failures": level.world_shared_metadata_failures.duplicate(true)}
