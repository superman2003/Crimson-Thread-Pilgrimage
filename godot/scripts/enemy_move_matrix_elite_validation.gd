extends "res://scripts/enemy_move_matrix_validation.gd"
## Positioned combat only: live campaign elites are moved to the same flat
## arena as the regular matrix. This is not proof of their authored room experience.
const EXPECTED := {
    "demo_ch01_moss_bell_court.json": {"E13": "heavy_elite_quake", "E14": "gear_elite_spin"},
    "demo_ch02_rain_foundry_canal.json": {"E11": "wheel_elite_ride"},
    "demo_ch03_saltwhite_archive.json": {"E13": "bailiff_elite_sweep", "E14": "page_elite_flurry"},
    "demo_ch04_broken_string_greenhouse.json": {"E02": "cage_elite_snare"},
    "demo_ch05_obsidian_pilgrim_road.json": {"E02": "chariot_elite_drift", "E12": "obsidian_elite_impale"},
    "demo_ch06_silent_crown_core.json": {"E01": "echo_wheel_elite", "E08": "minor_elite_rally"},
}


func _chapters() -> Array:
    return CHAPTERS


func _marker() -> String:
    return "ENEMY_MOVE_MATRIX_ELITE"


func _field_key(enemy: Node) -> String:
    return String(enemy.spawn_id) if bool(enemy.get("is_elite")) else ""


func _includes_move(_enemy: Node, command: Dictionary) -> bool:
    return bool(command.get("elite_only", false))


func _assert_coverage(chapter_paths: Array) -> void:
    _check(not chapter_paths.is_empty(), "elite matrix selected at least one campaign chapter")
    var expected := {}
    for path: String in chapter_paths:
        var chapter := path.get_file()
        for spawn_id: String in EXPECTED.get(chapter, {}):
            expected["%s/%s" % [chapter, spawn_id]] = EXPECTED[chapter][spawn_id]
    var observed := {}
    for entry: Dictionary in report:
        var key := "%s/%s" % [entry.chapter, entry.spawn_id]
        _check(not observed.has(key), "%s is sampled once" % key)
        var moves: Array = entry.moves
        _check(moves.size() == 1, "%s has exactly one elite-only move" % key)
        observed[key] = String(moves[0].id) if not moves.is_empty() else ""
    _check(observed.size() == expected.size(), "elite placement count matches the campaign inventory")
    for key: String in expected:
        _check(observed.get(key, "") == expected[key], "%s samples %s" % [key, expected[key]])
