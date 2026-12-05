extends RefCounted
## Bounded auxiliary records. Never opens or writes a gameplay save.
const MAX_BYTES := 262144
const TRANSACTION_PATH := "res://scripts/preference_file_transaction.gd"
const BACKUP_SUFFIX := ".preference-backup"
var path := ""
var error := ""
var writable := true
var writer: Callable
var transaction: RefCounted = null
var _fallback_counter := 0

func _init() -> void:
    _transaction()

func _transaction() -> RefCounted:
    if transaction != null:
        return transaction
    if ResourceLoader.exists(TRANSACTION_PATH):
        var script: Variant = load(TRANSACTION_PATH)
        if script != null:
            transaction = script.new()
    return transaction

func _backup_suffix() -> String:
    var tx := _transaction()
    if tx != null and tx.get_script() != null:
        var suffix: Variant = tx.get_script().get("BACKUP_SUFFIX")
        if suffix is String and not String(suffix).is_empty():
            return String(suffix)
    return BACKUP_SUFFIX

func _fallback_temporary(target: String) -> String:
    _fallback_counter += 1
    return "%s.tmp.%d.%d.%d" % [target, OS.get_process_id(), Time.get_ticks_usec(), _fallback_counter]

func _fallback_recover(target: String) -> int:
    var backup := target + BACKUP_SUFFIX
    if not FileAccess.file_exists(backup):
        return OK
    var target_abs := ProjectSettings.globalize_path(target)
    var backup_abs := ProjectSettings.globalize_path(backup)
    if FileAccess.file_exists(target):
        return DirAccess.remove_absolute(backup_abs)
    return DirAccess.rename_absolute(backup_abs, target_abs)

func _fallback_install(temporary: String, target: String) -> int:
    var target_abs := ProjectSettings.globalize_path(target)
    var temp_abs := ProjectSettings.globalize_path(temporary)
    var backup := target + BACKUP_SUFFIX
    var backup_abs := ProjectSettings.globalize_path(backup)
    var moved_existing := false
    if FileAccess.file_exists(backup):
        var clean_err := DirAccess.remove_absolute(backup_abs)
        if clean_err != OK:
            return clean_err
    if FileAccess.file_exists(target):
        var stage_err := DirAccess.rename_absolute(target_abs, backup_abs)
        if stage_err != OK:
            return stage_err
        moved_existing = true
    var move_err := DirAccess.rename_absolute(temp_abs, target_abs)
    if move_err != OK:
        if moved_existing and FileAccess.file_exists(backup):
            DirAccess.rename_absolute(backup_abs, target_abs)
        return move_err
    if moved_existing and FileAccess.file_exists(backup):
        DirAccess.remove_absolute(backup_abs)
    return OK

func configure(feature: String, journey: String) -> void:
    path = "user://journey_desks/%s_%s.json" % [feature.validate_filename().left(40), journey.sha256_text()]
    error = ""
    writable = true

func recover() -> int:
    if path.is_empty():
        return ERR_INVALID_PARAMETER
    var suffix := _backup_suffix()
    if not FileAccess.file_exists(path + suffix):
        return OK
    var tx := _transaction()
    return int(tx.recover(path)) if tx != null else _fallback_recover(path)

func read() -> Dictionary:
    if path.is_empty():
        return {}
    var suffix := _backup_suffix()
    if FileAccess.file_exists(path + suffix):
        var tx := _transaction()
        var rec_err: int = int(tx.recover(path)) if tx != null else _fallback_recover(path)
        if rec_err != OK:
            return _invalid("记录无法读取，保留原文件。")
    if not FileAccess.file_exists(path):return {}
    var file := FileAccess.open(path, FileAccess.READ)
    if file == null:return _invalid("记录无法读取，保留原文件。")
    if file.get_length() > MAX_BYTES:return _invalid("记录过大，保留原文件。")
    var parser := JSON.new()
    if parser.parse(file.get_as_text()) != OK:return _invalid("记录损坏，保留原文件。")
    var data: Variant = parser.data
    if not data is Dictionary or typeof(data.get("version")) not in [TYPE_INT, TYPE_FLOAT] or data.version != 1 or not data.get("payload") is Dictionary:
        return _invalid("记录版本不兼容，保留原文件。")
    return data.payload.duplicate(true)

func _invalid(reason: String) -> Dictionary:
    writable = false
    error = reason
    return {}

func _stage(temporary: String, serialized: String) -> int:
    var file := FileAccess.open(temporary, FileAccess.WRITE)
    if file == null:
        return FileAccess.get_open_error()
    file.store_string(serialized)
    file.flush()
    var result := file.get_error()
    file.close()
    return result

func _verified(temporary: String, expected_text: String) -> bool:
    var file := FileAccess.open(temporary, FileAccess.READ)
    if file == null:
        return false
    if file.get_length() > MAX_BYTES:
        file.close()
        return false
    var contents := file.get_as_text()
    file.close()
    if contents != expected_text:
        return false
    var parser := JSON.new()
    if parser.parse(contents) != OK:
        return false
    var parsed: Variant = parser.data
    return parsed is Dictionary and typeof(parsed.get("version")) in [TYPE_INT, TYPE_FLOAT] and int(parsed.version) == 1 and parsed.get("payload") is Dictionary

func _install(temporary: String, target: String) -> int:
    var tx := _transaction()
    return int(tx.install(temporary, target)) if tx != null else _fallback_install(temporary, target)

func write(payload: Dictionary) -> bool:
    if not writable:return false
    if path.is_empty():
        error = "记录保存失败（%d），原记录未更改。" % ERR_INVALID_PARAMETER
        return false
    var data := {"version":1, "payload":payload.duplicate(true)}
    var serialized := JSON.stringify(data,"",true,true)
    if serialized.to_utf8_buffer().size() > MAX_BYTES:
        error = "记录容量已满。"
        return false
    var result := OK
    if writer.is_valid():result = int(writer.call(data))
    else:
        var tx := _transaction()
        result = DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
        if result == OK:
            result = int(tx.recover(path)) if tx != null else _fallback_recover(path)
        if result == OK:
            var temporary: String = String(tx.temporary(path)) if tx != null else _fallback_temporary(path)
            result = _stage(temporary, serialized)
            if result == OK and not _verified(temporary, serialized):
                result = ERR_FILE_CORRUPT
            if result == OK:
                result = _install(temporary, path)
            if result != OK and FileAccess.file_exists(temporary):
                DirAccess.remove_absolute(ProjectSettings.globalize_path(temporary))
    error = "" if result == OK else "记录保存失败（%d），原记录未更改。" % result
    return result == OK
