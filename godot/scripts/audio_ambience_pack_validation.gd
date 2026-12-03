extends SceneTree
## Run with the Godot editor binary and the real exported pack:
## godot --headless --main-pack <export.pck> --script <absolute path to this file>

class Chapter extends Node:
    var chapter_short_id := ""

func _initialize() -> void:
    var ambience := load("res://scripts/audio_ambience.gd") as GDScript
    if ambience == null:
        push_error("Pack does not contain audio_ambience.gd")
        quit(1)
        return
    var chapter := Chapter.new()
    var failures := 0
    for number in range(1, 7):
        chapter.chapter_short_id = "ch%02d" % number
        var count: int = ambience.probe_oneshot_variant_count(chapter)
        print("AMBIENT_PACK ", chapter.chapter_short_id, " variants=", count)
        if count != 8:
            failures += 1
    chapter.free()
    print("AMBIENT_PACK checks=6 failures=", failures)
    quit(0 if failures == 0 else 1)
