extends RefCounted
## One shared instance is retained by Main's parent between region scenes.
## Positions are JSON arrays; scene objects and Vector2 never enter disk data.

const COORDINATES := preload("res://scripts/world_coordinates.gd")
const VERSION := 3
const DEFAULT_PATH := "user://pilgrimage_world.json"
const MAX_BYTES := 4 * 1024 * 1024
## Serializes this process's primary writes and background backup installation.
## External writers retain the original hash/reader-lease checks below.
static var _file_write_mutex := Mutex.new()
var last_error := ""
var _source_hashes: Dictionary={}
## Validation proof is separate from the reader lease. Writer-only callers may
## prepare a backup of bytes they installed without acquiring write authority.
var _verified_hashes: Dictionary={}
var _validated_source_hash:=""
var data: Dictionary = fresh_data()

static func fresh_data() -> Dictionary:
    return {"version": VERSION, "inventory_counts": {}, "currency": 0,
        "story_flags": {}, "regions": {}, "current_region": "", "entry": [0, 0],
        "hp": 5, "energy": 100, "build_state": {}, "death_cache": {}, "world_location": {}}

static func fresh_region() -> Dictionary:
    return {"collected_ids": {}, "opened_shortcuts": {}, "visited_rooms": {},
        "boss_defeated": false, "boss_unlocked": false, "shortcut_open": false,
        "bell_count": 0, "checkpoint": [0, 0], "checkpoint_id": ""}

func reset() -> void:
    data = fresh_data()
    _source_hashes.clear()
    _verified_hashes.clear()
    last_error = ""

func get_region(region_id: String) -> Dictionary:
    return data.get("regions", {}).get(region_id, fresh_region()).duplicate(true)

func capture_region(region_id: String, snapshot: Dictionary) -> bool:
    if region_id.is_empty():
        return _fail("empty region id")
    var region := get_region(region_id)
    for key in snapshot:
        if not region.has(key):
            return _fail("unknown region field: %s" % key)
        region[key] = _position(snapshot[key]) if key == "checkpoint" else snapshot[key]
    if not _valid_region(region):
        return _fail("invalid region snapshot")
    data.regions[region_id] = region.duplicate(true)
    last_error = ""
    return true

func capture_global(snapshot: Dictionary) -> bool:
    var candidate := data.duplicate(false)
    for key in snapshot:
        if key == "version" or key == "regions" or not candidate.has(key):
            return _fail("unknown or reserved global field: %s" % key)
        candidate[key] = _position(snapshot[key]) if key == "entry" else snapshot[key]
    # A local checkpoint is the existing save contract. Derive its campaign
    # position atomically; never allow one frame to update only half the pair.
    if not snapshot.has("world_location") and candidate.current_region is String and _point(candidate.entry):
        candidate.world_location = COORDINATES.location(String(candidate.current_region), Vector2(candidate.entry[0], candidate.entry[1]))
    if not _valid_data(candidate):
        return _fail("invalid global snapshot")
    data = candidate.duplicate(true)
    last_error = ""
    return true

## Build one complete checkpoint without mutating published data or borrowed
## caller containers. Shallow patch tables remain private and read-only until
## the single final defensive copy; the successful caller owns that candidate.
func prepare_checkpoint(region_id: String, region_snapshot: Dictionary, global_snapshot: Dictionary) -> Dictionary:
    last_error = ""
    if region_id.is_empty():
        return _checkpoint_failure("empty region id")
    if not data.get("regions") is Dictionary:
        return _checkpoint_failure("invalid in-memory regions")
    var existing: Variant = data.regions.get(region_id, fresh_region())
    if not existing is Dictionary:
        return _checkpoint_failure("invalid region snapshot")
    var region: Dictionary = existing.duplicate(false)
    for key in region_snapshot:
        if not region.has(key):
            return _checkpoint_failure("unknown region field: %s" % key)
        region[key] = _position(region_snapshot[key]) if key == "checkpoint" else region_snapshot[key]
    if not _valid_region(region):
        return _checkpoint_failure("invalid region snapshot")
    var candidate: Dictionary = data.duplicate(false)
    var regions: Dictionary = data.regions.duplicate(false)
    regions[region_id] = region
    candidate["regions"] = regions
    for key in global_snapshot:
        if key == "version" or key == "regions" or not candidate.has(key):
            return _checkpoint_failure("unknown or reserved global field: %s" % key)
        candidate[key] = _position(global_snapshot[key]) if key == "entry" else global_snapshot[key]
    if not global_snapshot.has("world_location") and candidate.get("current_region") is String and _point(candidate.get("entry")):
        candidate["world_location"] = COORDINATES.location(String(candidate.get("current_region", "")), Vector2(candidate.entry[0], candidate.entry[1]))
    if not _valid_data(candidate):
        return _checkpoint_failure("invalid global snapshot")
    last_error = ""
    return {"ok": true, "candidate": candidate.duplicate(true)}

func _checkpoint_failure(message: String) -> Dictionary:
    _fail(message)
    return {"ok": false, "error": message}

func resume_local_position() -> Vector2:
    if not data.world_location.is_empty():
        var point: Array = data.world_location.position
        return COORDINATES.to_local(String(data.current_region), Vector2(point[0], point[1]))
    return Vector2(data.entry[0], data.entry[1])

func checkpoint_world_position(region_id: String) -> Vector2:
    var checkpoint: Array = get_region(region_id).checkpoint
    return COORDINATES.to_world(region_id, Vector2(checkpoint[0], checkpoint[1]))

func read(path: String = DEFAULT_PATH) -> bool:
    last_error = ""
    if not FileAccess.file_exists(path):
        return _fail("missing")
    var candidate: Variant = _read_valid_file(path)
    if candidate == null:
        return false
    data = candidate.duplicate(true)
    _remember_source(path,_validated_source_hash)
    _normalize_loaded_data(data)
    return true

static func _normalize_loaded_data(target: Dictionary) -> void:
    # Godot's JSON parser represents every number as float. Keep counters
    # integral so dictionary comparisons and inventory consumers remain stable.
    target.version = int(target.version)
    target.currency = int(target.currency)
    for item_id in target.inventory_counts:
        target.inventory_counts[item_id] = int(target.inventory_counts[item_id])
    for region_id in target.regions:
        target.regions[region_id].bell_count = int(target.regions[region_id].bell_count)
    if target.get("death_cache") is Dictionary and target.death_cache.has("currency"):
        target.death_cache["currency"] = int(target.death_cache["currency"])

func write(path: String = DEFAULT_PATH) -> bool:
    return write_candidate(data, path)

## A backup worker may mirror only an already validated, unchanged source.
## This observes the existing lease; it never acquires new write authority.
func backup_source_hash(path: String = DEFAULT_PATH) -> String:
    var key := ProjectSettings.globalize_path(path).simplify_path()
    var verified := String(_verified_hashes.get(key,""))
    if verified.length() != 64 or (_source_hashes.has(key) and _source_hashes[key] != verified):
        return ""
    return verified if _file_hash(path) == verified else ""

## A link to the primary is not an independent backup: replacing the primary
## could make that link expose the destination rather than the old checkpoint.
static func _backup_matches(path: String, expected: String) -> bool:
    var absolute := ProjectSettings.globalize_path(path).simplify_path()+".bak"
    var directory := DirAccess.open(absolute.get_base_dir())
    return directory != null and FileAccess.file_exists(absolute) and not directory.is_link(absolute) and not directory.is_equivalent(ProjectSettings.globalize_path(path),absolute) and _file_hash(absolute) == expected and _files_identical(path,absolute)

## Text decoding can normalize a BOM. Reusing a file requires actual byte
## identity as well as the existing textual validation/authority digest.
static func _files_identical(left: String, right: String) -> bool:
    var digest := FileAccess.get_sha256(left)
    return digest.length() == 64 and digest == FileAccess.get_sha256(right)

## Persist a borrowed, complete candidate using the existing atomic file
## protocol. This never publishes it: the owner transfers data only on success.
func write_candidate(candidate: Dictionary, path: String = DEFAULT_PATH) -> bool:
    _file_write_mutex.lock()
    var result: Variant = _write_candidate_locked(candidate,path)
    _file_write_mutex.unlock()
    return result == true

func _write_candidate_locked(candidate: Dictionary, path: String) -> bool:
    last_error = ""
    if not _valid_data(candidate):
        return _fail("invalid in-memory world state")
    var source_key:=ProjectSettings.globalize_path(path).simplify_path()
    var before_hash:=_file_hash(path)
    if _source_hashes.has(source_key) and _source_hashes[source_key]!=before_hash:
        return _fail("save changed since this instance read it; reload before saving")
    # Never replace a damaged save or discard its evidence after a failed load.
    if FileAccess.file_exists(path) and _read_valid_file(path) == null:
        return _fail("existing save is damaged; left untouched")
    var temporary := path + ".tmp"
    var handle := FileAccess.open(temporary, FileAccess.WRITE)
    if handle == null:
        return _fail("cannot open temporary save: %s" % FileAccess.get_open_error())
    handle.store_string(JSON.stringify(candidate))
    handle.flush()
    var status := handle.get_error()
    handle.close()
    if status != OK or _read_valid_file(temporary) == null:
        DirAccess.remove_absolute(ProjectSettings.globalize_path(temporary))
        return _fail("temporary save failed validation")
    if _file_hash(path)!=before_hash:
        DirAccess.remove_absolute(ProjectSettings.globalize_path(temporary))
        return _fail("save changed while preparing candidate; left untouched")
    var installed_hash:=_validated_source_hash
    var absolute := ProjectSettings.globalize_path(path)
    var directory := DirAccess.open(absolute.get_base_dir())
    var unchanged := installed_hash == before_hash and directory != null and not directory.is_link(absolute) and _files_identical(temporary,path)
    var backup_path := path + ".bak"
    var backup_needed := FileAccess.file_exists(path) and not _backup_matches(path,before_hash)
    # A duplicate checkpoint is already durable; never overwrite an existing
    # valid predecessor backup with an identical copy of primary.
    if unchanged and backup_needed and FileAccess.file_exists(backup_path) and _read_valid_file(backup_path) != null:
        backup_needed = false
    if backup_needed:
        var pending:=absolute+".bak.pending"
        var backup_status:=DirAccess.copy_absolute(absolute,pending)
        if backup_status==OK and _file_hash(pending)!=before_hash:backup_status=ERR_FILE_CORRUPT
        if backup_status==OK:backup_status=_install_backup_file(pending,absolute+".bak")
        if backup_status!=OK:
            if FileAccess.file_exists(pending):DirAccess.remove_absolute(pending)
            DirAccess.remove_absolute(ProjectSettings.globalize_path(temporary))
            return _fail("cannot preserve verified previous save: %s" % backup_status)
    if _file_hash(path) != before_hash:
        DirAccess.remove_absolute(ProjectSettings.globalize_path(temporary))
        return _fail("save changed while preserving backup; primary left untouched")
    var rename_status := DirAccess.remove_absolute(ProjectSettings.globalize_path(temporary)) if unchanged else _install_candidate(temporary,absolute)
    if rename_status != OK:
        DirAccess.remove_absolute(ProjectSettings.globalize_path(temporary))
        if not unchanged and not before_hash.is_empty() and _file_hash(path) != before_hash:
            _rollback_primary_from_backup(path, absolute, before_hash)
        return _fail("cannot install save: %s" % rename_status)
    # Only actual readers/recovery acquire a lease; writer-only legacy callers retain authority.
    if _source_hashes.has(source_key):_remember_source(path,installed_hash)
    _remember_verified(path,installed_hash)
    last_error = ""
    return true

func _rollback_primary_from_backup(path: String, absolute: String, expected_hash: String) -> bool:
    var backup := path + ".bak"
    if not FileAccess.file_exists(backup) or _file_hash(backup) != expected_hash:
        return false
    var staging := path + ".rollback.tmp"
    var staging_abs := ProjectSettings.globalize_path(staging)
    var copy_status := DirAccess.copy_absolute(absolute + ".bak", staging_abs)
    if copy_status != OK or _file_hash(staging) != expected_hash:
        DirAccess.remove_absolute(staging_abs)
        return false
    var restore_status := _install_candidate(staging, absolute)
    if restore_status != OK:
        DirAccess.remove_absolute(staging_abs)
        return false
    return _file_hash(path) == expected_hash

func _install_candidate(temporary: String, absolute: String) -> Error:
    return DirAccess.rename_absolute(ProjectSettings.globalize_path(temporary),absolute)

## Safely replace `.bak` without invoking Windows overwrite-rename directly:
## park the previous backup first, install the new candidate, and roll back the
## previous backup if installation fails so old and new backups cannot both vanish.
func _install_backup_file(pending: String, backup_absolute: String) -> Error:
    var dir := DirAccess.open(backup_absolute.get_base_dir())
    var had_previous := FileAccess.file_exists(backup_absolute) or (dir != null and dir.is_link(backup_absolute))
    var displaced := ""
    if had_previous:
        displaced = _unique_copy_path(backup_absolute, "prev")
        var park_status := DirAccess.rename_absolute(backup_absolute, displaced)
        if park_status != OK:
            return park_status
    var status := _move_backup_candidate(pending, backup_absolute)
    if status != OK:
        if had_previous and not displaced.is_empty():
            var backup_missing := not FileAccess.file_exists(backup_absolute) and (dir == null or not dir.is_link(backup_absolute))
            var displaced_exists := FileAccess.file_exists(displaced) or (dir != null and dir.is_link(displaced))
            if backup_missing and displaced_exists:
                DirAccess.rename_absolute(displaced, backup_absolute)
        return status
    if had_previous and not displaced.is_empty():
        if FileAccess.file_exists(displaced) or (dir != null and dir.is_link(displaced)):
            DirAccess.remove_absolute(displaced)
    return OK

func _move_backup_candidate(pending: String, backup_absolute: String) -> Error:
    return DirAccess.rename_absolute(pending, backup_absolute)

func _read_valid_file(path: String) -> Variant:
    var handle := FileAccess.open(path, FileAccess.READ)
    if handle == null:
        _fail("cannot read save")
        return null
    if handle.get_length() > MAX_BYTES:
        handle.close()
        _fail("save exceeds size limit")
        return null
    var contents := handle.get_as_text()
    handle.close()
    var parser := JSON.new()
    if parser.parse(contents) != OK:
        _fail("invalid JSON")
        return null
    parser.data = _migrate(parser.data)
    if not _valid_data(parser.data):
        _fail("unsupported version or invalid save fields")
        return null
    _validated_source_hash=contents.sha256_text()
    return parser.data

func _remember_source(path: String,digest: String) -> void:
    var key:=ProjectSettings.globalize_path(path).simplify_path()
    _source_hashes.erase(key);_source_hashes[key]=digest
    while _source_hashes.size()>16:_source_hashes.erase(_source_hashes.keys()[0])
    _remember_verified(path,digest)

func _remember_verified(path: String,digest: String) -> void:
    var key:=ProjectSettings.globalize_path(path).simplify_path()
    _verified_hashes.erase(key);_verified_hashes[key]=digest
    while _verified_hashes.size()>16:_verified_hashes.erase(_verified_hashes.keys()[0])

static func _file_hash(path: String) -> String:
    if not FileAccess.file_exists(path):return ""
    var file:=FileAccess.open(path,FileAccess.READ)
    if file==null:return "!unreadable"
    if file.get_length()>MAX_BYTES:return "!oversize"
    return file.get_as_text().sha256_text()

static func _position(value: Variant) -> Variant:
    return [value.x, value.y] if value is Vector2 else value

static func _number(value: Variant, nonnegative: bool = false) -> bool:
    if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
        return false
    return is_finite(float(value)) and (not nonnegative or float(value) >= 0)

static func _whole(value: Variant) -> bool:
    return _number(value, true) and float(value) == floor(float(value)) and float(value) <= 2147483647

static func _point(value: Variant) -> bool:
    return value is Array and value.size() == 2 and _number(value[0]) and _number(value[1])

static func _boolean_map(value: Variant) -> bool:
    if not value is Dictionary:
        return false
    for key in value:
        if not key is String or key.is_empty() or not value[key] is bool:
            return false
    return true

static func _json_value(value: Variant, depth: int = 0) -> bool:
    if depth > 16:
        return false
    match typeof(value):
        TYPE_NIL, TYPE_BOOL, TYPE_STRING:
            return true
        TYPE_INT, TYPE_FLOAT:
            return _number(value)
        TYPE_ARRAY:
            for child in value:
                if not _json_value(child, depth + 1):
                    return false
            return true
        TYPE_DICTIONARY:
            for key in value:
                if not key is String or not _json_value(value[key], depth + 1):
                    return false
            return true
    return false

static func _valid_region(value: Variant) -> bool:
    if not value is Dictionary:
        return false
    for field in ["collected_ids", "opened_shortcuts", "visited_rooms"]:
        if not _boolean_map(value.get(field)):
            return false
    for field in ["boss_defeated", "boss_unlocked", "shortcut_open"]:
        if not value.get(field) is bool:
            return false
    return _whole(value.get("bell_count")) and int(value.bell_count) <= 1000000 and _point(value.get("checkpoint")) and value.get("checkpoint_id") is String

const MAX_HP := 100
const MAX_ENERGY := 1000
const MAX_CURRENCY := 9999999
const ALLOWED_TOP_KEYS := {
    "version": true,
    "inventory_counts": true,
    "currency": true,
    "story_flags": true,
    "regions": true,
    "current_region": true,
    "entry": true,
    "hp": true,
    "energy": true,
    "build_state": true,
    "death_cache": true,
    "world_location": true,
}

static func _valid_region_id(value: Variant, allow_empty: bool = false) -> bool:
    if not value is String:
        return false
    var text := String(value)
    if text.is_empty():
        return allow_empty
    if text.length() > 64:
        return false
    for idx in text.length():
        var code := text.unicode_at(idx)
        var ok := (code >= 97 and code <= 122) or (code >= 48 and code <= 57) or code == 95
        if not ok:
            return false
    return true

static func _valid_data(value: Variant) -> bool:
    if not value is Dictionary or not _whole(value.get("version")) or int(value.version) != VERSION:
        return false
    for top_key in value:
        if not top_key is String or not ALLOWED_TOP_KEYS.has(top_key):
            return false
    if not _valid_region_id(value.get("current_region"), true) or not _point(value.get("entry")):
        return false
    var current_region := String(value.current_region)
    if not current_region.is_empty() and not COORDINATES.is_known_region(current_region):
        return false
    if not COORDINATES.valid_location(value.get("world_location"), current_region, Vector2(value.entry[0], value.entry[1])):
        return false
    if not value.get("build_state") is Dictionary or not _valid_death_cache(value.get("death_cache")):
        return false
    if not value.get("inventory_counts") is Dictionary or not value.get("story_flags") is Dictionary or not value.get("regions") is Dictionary:
        return false
    for key in value.inventory_counts:
        if not key is String or key.is_empty() or not _whole(value.inventory_counts[key]):
            return false
    for key in value.regions:
        if not _valid_region_id(key) or not _valid_region(value.regions[key]):
            return false
    var hp_val: Variant = value.get("hp")
    var en_val: Variant = value.get("energy")
    var cur_val: Variant = value.get("currency")
    if not _whole(cur_val) or int(cur_val) > MAX_CURRENCY:
        return false
    if not _number(hp_val, true) or float(hp_val) > float(MAX_HP):
        return false
    if not _number(en_val, true) or float(en_val) > float(MAX_ENERGY):
        return false
    return _json_value(value)

func _fail(message: String) -> bool:
    last_error = message
    return false


static func _migrate(value: Variant) -> Variant:
    if not value is Dictionary or not _whole(value.get("version")):
        return value
    var migrated: Dictionary = value.duplicate(true)
    if int(migrated.version) == 1:
        migrated.version = 2
        migrated["build_state"] = {}
        migrated["death_cache"] = {}
    if int(migrated.version) == 2:
        migrated.version = VERSION
        if migrated.get("current_region") is String and _point(migrated.get("entry")):
            migrated["world_location"] = COORDINATES.location(migrated.current_region, Vector2(migrated.entry[0], migrated.entry[1]))
    return migrated

static func _valid_death_cache(value: Variant) -> bool:
    if not value is Dictionary:
        return false
    if value.is_empty():
        return true
    return value.get("region_id") is String and COORDINATES.is_known_region(String(value.region_id)) and _point(value.get("position")) and _whole(value.get("currency"))

static func slot_path(index: int) -> String:
    return DEFAULT_PATH if index == 1 else "user://pilgrimage_world_slot_%d.json" % clampi(index, 1, 3)

static func slot_summaries() -> Array:
    var summaries: Array = []
    for index in range(1, 4):
        var world = load("res://scripts/world_state.gd").new()
        var path := slot_path(index)
        var exists := FileAccess.file_exists(path)
        var valid: bool = world.read(path) if exists else false
        summaries.append({"slot": index, "exists": exists, "valid": valid,
            "region_id": String(world.data.current_region) if valid else "",
            "regions": world.data.regions.size() if valid else 0,
            "currency": int(world.data.currency) if valid else 0,
            "error": world.last_error if exists and not valid else ""})
    return summaries

## A damaged primary is retained verbatim before installing a validated backup.
func restore_backup(path: String = DEFAULT_PATH) -> bool:
    _file_write_mutex.lock()
    var result: Variant = _restore_backup_locked(path)
    _file_write_mutex.unlock()
    return result == true

func _restore_backup_locked(path: String) -> bool:
    var backup := path + ".bak"
    var candidate: Variant = _read_valid_file(backup)
    if candidate == null:
        return _fail("backup missing or damaged")
    var temporary := path + ".restore"
    var absolute := ProjectSettings.globalize_path(path)
    var temporary_absolute := ProjectSettings.globalize_path(temporary)
    # Validate the exact bytes that will be installed, not just the source.
    if DirAccess.copy_absolute(ProjectSettings.globalize_path(backup), temporary_absolute) != OK:
        return _fail("cannot prepare backup recovery")
    candidate = _read_valid_file(temporary)
    if candidate == null:
        DirAccess.remove_absolute(temporary_absolute)
        return _fail("copied backup failed validation")
    var preserved := ""
    if FileAccess.file_exists(path):
        preserved = _unique_copy_path(absolute, "before_restore")
        if DirAccess.copy_absolute(absolute, preserved) != OK or not _files_identical(absolute, preserved):
            DirAccess.remove_absolute(temporary_absolute)
            return _fail("cannot preserve original save")
    # POSIX replaces in place. Godot 4.6.1 on Windows may have removed the
    # primary even when rename reports failure.
    if _install_candidate(temporary_absolute, absolute) != OK:
        DirAccess.remove_absolute(temporary_absolute)
        if not preserved.is_empty() and not FileAccess.file_exists(absolute):
            if DirAccess.copy_absolute(preserved, absolute) != OK:
                return _fail("cannot install recovered save or roll back original")
        return _fail("cannot install recovered save")
    data = candidate.duplicate(true)
    _remember_source(path,_validated_source_hash)
    _normalize_loaded_data(data)
    last_error = ""
    return true

## Copy a save aside under a name nothing else uses; "" when the copy failed.
## Earlier copies are never overwritten.
static func preserve_copy(path: String, label: String) -> String:
    var absolute := ProjectSettings.globalize_path(path)
    var target := _unique_copy_path(absolute, label)
    return target if DirAccess.copy_absolute(absolute, target) == OK else ""

static func _unique_copy_path(absolute: String, label: String) -> String:
    var stem := absolute + "." + label + "_" + str(Time.get_unix_time_from_system()) + "_" + str(Time.get_ticks_usec())
    var candidate := stem
    var suffix := 0
    while FileAccess.file_exists(candidate):
        suffix += 1
        candidate = stem + "_" + str(suffix)
    return candidate
