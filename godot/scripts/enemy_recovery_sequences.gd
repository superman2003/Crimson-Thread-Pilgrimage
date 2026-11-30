extends RefCounted
## Optional move recoveries composed from reviewed cels without editing the
## shared art. The pinned manifest prevents a changed cel order from borrowing
## the wrong pose. The timing clip still owns all frame weights and FPS.
const ART := preload("res://scripts/hand_drawn_assets.gd")
const PROFILE_PATH := "res://data/enemy_recovery_sequences.json"
const SOURCE_CELS := &"supplemental_recovery_cels"
const EMPTY_MAP := {}

static var _digests: Dictionary = {}
static var _reported: Dictionary = {}


static func _warn(subject: String, reason: String) -> void:
    if _reported.has(subject):
        return
    _reported[subject] = true
    push_warning("Supplemental recovery %s ignored: %s; using original frames" % [subject, reason])


static func with_profiles(path: String, source: SpriteFrames) -> SpriteFrames:
    var profiles := ART.manifest(PROFILE_PATH)
    if profiles.get("version") != 1 or not profiles.get("manifests") is Dictionary:
        _warn(PROFILE_PATH, "invalid profile schema")
        return source
    var manifests: Dictionary = profiles.manifests
    if not manifests.has(path):
        return source
    if not _digests.has(path):
        _digests[path] = FileAccess.get_sha256(path)
    return build(source, manifests[path], String(_digests[path]), path)


static func build(source: SpriteFrames, profile: Variant, actual_sha: String, path: String) -> SpriteFrames:
    if not profile is Dictionary or not profile.get("moves") is Dictionary or actual_sha.is_empty() \
            or profile.get("manifest_sha256") != actual_sha:
        _warn(path, "invalid manifest profile or authored manifest changed")
        return source
    var result := source
    var maps := {}
    for move: String in profile.moves:
        var clip := move + "_recover"
        var spec: Variant = profile.moves[move]
        var cels := _source_map(source, clip, spec)
        if cels.is_empty():
            _warn("%s:%s" % [path, move], "unavailable recovery clock or source cel")
            continue
        if result == source:
            result = source.duplicate(false) as SpriteFrames
        var timing := String(spec.timing_clip)
        result.add_animation(clip)
        result.set_animation_loop(clip, false)
        result.set_animation_speed(clip, source.get_animation_speed(timing))
        for index in cels.size():
            var cel: Array = cels[index]
            result.add_frame(clip, source.get_frame_texture(cel[0], cel[1]), source.get_frame_duration(timing, index))
        maps[clip] = cels
    if not maps.is_empty():
        result.set_meta(SOURCE_CELS, maps)
    return result


static func _source_map(source: SpriteFrames, clip: String, spec: Variant) -> Array:
    if source == null or source.has_animation(clip) or not spec is Dictionary \
            or not spec.get("timing_clip") is String or not spec.get("replacements") is Dictionary:
        return []
    var timing: String = spec.timing_clip
    if not source.has_animation(timing) or source.get_animation_loop(timing):
        return []
    var count := source.get_frame_count(timing)
    if count <= 0 or count != spec.get("frame_count"):
        return []
    var cels := []
    for index in count:
        cels.append([timing, index])
    for index: String in spec.replacements:
        var ref: Variant = spec.replacements[index]
        var destination := index.to_int()
        if not index.is_valid_int() or destination < 0 or destination >= count \
                or not ref is Array or ref.size() != 2 or not ref[0] is String \
                or not (ref[1] is int or ref[1] is float) \
                or not source.has_animation(ref[0]):
            return []
        var source_index := int(ref[1])
        if ref[1] != source_index or source_index < 0 or source_index >= source.get_frame_count(ref[0]):
            return []
        cels[destination] = [ref[0], source_index]
    return cels


static func maps_for(frames: SpriteFrames) -> Dictionary:
    return frames.get_meta(SOURCE_CELS, EMPTY_MAP) if frames != null else EMPTY_MAP
