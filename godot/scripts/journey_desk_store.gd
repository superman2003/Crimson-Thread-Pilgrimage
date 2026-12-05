extends RefCounted
## Bounded auxiliary records. Never opens or writes a gameplay save.
const MAX_BYTES := 262144
const TRANSACTION := preload("res://scripts/preference_file_transaction.gd")
var path := ""
var error := ""
var writable := true
var writer: Callable
var transaction := TRANSACTION.new()

func configure(feature: String, journey: String) -> void:
    path = "user://journey_desks/%s_%s.json" % [feature.validate_filename().left(40), journey.sha256_text()]
    error = ""
    writable = true

func recover() -> int:
    if path.is_empty():
        return ERR_INVALID_PARAMETER
    if not FileAccess.file_exists(path + TRANSACTION.BACKUP_SUFFIX):
        return OK
    return transaction.recover(path)

func read() -> Dictionary:
    if path.is_empty():
        return {}
    if FileAccess.file_exists(path + TRANSACTION.BACKUP_SUFFIX):
        if transaction.recover(path) != OK:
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
    return transaction.install(temporary, target)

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
        result = DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
        if result == OK:
            result = transaction.recover(path)
        if result == OK:
            var temporary: String = transaction.temporary(path)
            result = _stage(temporary, serialized)
            if result == OK and not _verified(temporary, serialized):
                result = ERR_FILE_CORRUPT
            if result == OK:
                result = _install(temporary, path)
            if result != OK and FileAccess.file_exists(temporary):
                DirAccess.remove_absolute(ProjectSettings.globalize_path(temporary))
    error = "" if result == OK else "记录保存失败（%d），原记录未更改。" % result
    return result == OK
