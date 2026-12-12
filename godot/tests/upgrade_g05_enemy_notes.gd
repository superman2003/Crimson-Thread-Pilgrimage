extends SceneTree
var checks := 0
var failures := 0
func _initialize() -> void:call_deferred("run")
func check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        push_error(label)
func run() -> void:
    var journal:=preload("res://scripts/enemy_journal.gd")
    var raw: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/enemy_field_notes.json"))
    var entries: Dictionary=journal._entries()
    check(raw.entries.size()==entries.size() and entries.size()==46,"all 46 existing enemies covered")
    check(journal.records({}).is_empty(),"no unseen enemy revealed")
    var seen: Dictionary={}
    var catalog:=preload("res://scripts/journal_catalog.gd").new()
    var ui_journal:=preload("res://scripts/interface_journal.gd")
    catalog.writer=func(_data: Dictionary) -> int:return OK
    catalog.configure("enemy-layout-read-identity")
    for note in raw.entries:
        check(entries.has(note.enemy_id) and not seen.has(note.enemy_id),"authored key valid and unique")
        seen[note.enemy_id]=true
        var flag:=journal.flag_for(note.enemy_id)
        var flags:={flag:true};var before:=flags.duplicate(true)
        var rows:=journal.records(flags)
        check(rows.size()==1 and rows[0].description.contains(note.review),"only defeated enemy receives its authored review")
        var entry: Dictionary = entries[note.enemy_id]
        var row: Dictionary=rows[0]
        var description := String(row.display_description)
        check(description.begins_with("应对思路\n"+String(entry.response)+"\n\n"),"actionable response precedes optional observation text")
        check(description.contains(String(entry.habit)) and description.contains("观察信号\n"+String(entry.warning)),"existing tactical sections preserved")
        # Re-create the currently shipped plain record without the new display
        # field, then mark it read before opening the reordered version.
        var key := "enemy:"+String(row.id)
        var legacy: Dictionary=row.duplicate()
        legacy.erase("display_description")
        legacy.description=String(entry.habit)+"\n\n观察信号\n"+String(entry.warning)+"\n\n应对思路\n"+String(entry.response)+"\n\n"+journal.review_for(note.enemy_id)
        check(row.description==legacy.description,"source body matches the currently shipped read identity")
        var old: Dictionary=ui_journal.journal_presentation(null,legacy)
        var doc: Dictionary=catalog.document(key,String(row.title),String(old.category),String(old.text))
        check(catalog.mark_read(doc,true).ok,"previous layout can be marked read")
        var current: Dictionary=ui_journal.journal_presentation(null,row)
        var rendered: Dictionary=catalog.document(key,String(row.title),String(current.category),String(current.text),current.identity_text)
        check(rendered.text!=doc.text and catalog.is_read(rendered),"reordering keeps a persisted read marker")
        check(catalog.filter_documents([rendered],"",true,false).is_empty(),"read entry remains hidden by unread filter")
        var badge_fingerprint := catalog.fingerprint(String(row.title),String(current.category),String(current.text),current.identity_text)
        check(badge_fingerprint==doc.fingerprint,"badge and journal resolve the same preserved identity")
        check(catalog.mark_read(rendered,false).ok and not catalog.is_read(rendered),"reordered entry can still be marked unread")
        check(catalog.mark_read(rendered,true).ok and catalog.is_read(rendered),"marking it read again restores the same identity")
        var changed: Dictionary=catalog.document(key,String(row.title),String(current.category),String(current.text),String(current.identity_text)+"!")
        check(not catalog.is_read(changed),"an authored change invalidates the old read marker")
        check(flags==before,"review does not alter defeat flags")
        check(journal.records({flag:1}).is_empty(),"numeric truth cannot reveal a creature")
    var rows:=journal.records({journal.flag_for("moss_larva"):true})
    rows[0].description="changed"
    check(journal.records({journal.flag_for("moss_larva"):true})[0].description!="changed","public record mutation cannot poison notes")
    print("UPGRADE_G05 checks=%d failures=%d" % [checks,failures])
    quit(1 if failures else 0)
