extends Control
## Silksong-grade Crest Loom Board ("契印织机盘"), four-family color-coded forged
## socket bezels, taut silk conductors, forged cold-iron padlock chains, and
## bone-needle + crimson-knot active tab indicator.
## Pure procedural vector drawing with MOUSE_FILTER_IGNORE and zero steady-state
## redraws when idle or when DECORATIVE_MOTION.enabled == false.

const DECORATIVE_MOTION := preload("res://scripts/decorative_motion.gd")
const LOOM_BAG_ART_PATH := "res://scripts/ui_loom_bag_art.gd"
static var _loom_bag_art_present := -1


static func _loom_bag_art() -> Variant:
    if _loom_bag_art_present == -1:
        _loom_bag_art_present = 1 if ResourceLoader.exists(LOOM_BAG_ART_PATH) else 0
    if _loom_bag_art_present == 0:
        return null
    return load(LOOM_BAG_ART_PATH)

const STAGE_NAME := "CrestLoomStage"
const OVERLAY_NAME := "CrestSocketOverlay"

const PULSE_DURATION := 0.30
const PULSE_STEP := 1.0 / 30.0

## Named palette constants (U01 palette discipline).
const PAL_INK := Color("091416")
const PAL_SLATE := Color("162226")
const PAL_IRON_DARK := Color("1e2c32")
const PAL_IRON_MID := Color("586872")
const PAL_COLD_IRON := Color("82939d")
const PAL_SILVER_EDGE := Color("cfdbe0")
const PAL_BONE := Color("ead8b7")
const PAL_BONE_SHADE := Color("a59272")
const PAL_GROOVE := Color("2e3c42")

const PAL_CRIMSON_GLOW := Color("8f262a")
const PAL_CRIMSON_SILK := Color("d4504c")
const PAL_CRIMSON_SHADOW := Color("4f1b20")
const PAL_SILK_GLINT := Color("f7c4b0")

const PAL_BRONZE_DARK := Color("49351e")
const PAL_BRONZE_MID := Color("9c7641")
const PAL_BRASS := Color("cfa45e")
const PAL_BRASS_GLINT := Color("f1d59c")

const PAL_SALT_DARK := Color("2c3b40")
const PAL_SALT_SILVER := Color("b6c4c6")
const PAL_SALT_IVORY := Color("ece7d8")
const PAL_SALT_FACET := Color("9bb6be")

const PAL_RUBY_DARK := Color("421822")
const PAL_RUBY_CORE := Color("b8374a")
const PAL_RUBY_STEEL := Color("906670")
const PAL_RUBY_GLINT := Color("f09aa4")

const PAL_AMBER_DARK := Color("473114")
const PAL_AMBER_GOLD := Color("d69d46")
const PAL_AMBER_GLINT := Color("f6dc9e")

const MANDALA_STYLES := {
    "crimson": "crimson_loom",
    "bell": "bell_rosewheel",
    "salt": "salt_astrolabe",
}

const FAMILY_BEZEL_STYLES := {
    "thread_skill": "gothic_pointed_arch",
    "skill": "gothic_pointed_arch",
    "tool": "brass_rhombus_collar",
    "combat_accessory": "ruby_steel_octagon",
    "travel_accessory": "amber_compass_ring",
}

const ORBITAL_FAMILIES := ["thread_skill", "tool", "combat_accessory", "travel_accessory"]

## "stage" sits behind ui.build_art and ui.build_slot_buttons;
## "overlay" sits above ui.build_slot_buttons and ui.build_tabs.
var layer := "stage"
var seal_id := "crimson"
var show_mandala := false
var mandala_center := Vector2(441.0, 331.0)
var mandala_radius := 144.0
var hub_center := Vector2(1048.0, 267.0)
var active_category := ""
var active_family := ""
var active_tab_rect := Rect2()
var build_emblem_rect := Rect2()
var slot_entries: Array[Dictionary] = []
var orbital_slots: Array[Dictionary] = []

var draw_count := 0
var motion_redraw_count := 0

var _initialized := false
var _last_signature := ""
var _pulse_timer := 0.0
var _pulse_clock := 0.0
var _last_drew_pulse := false


func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    focus_mode = Control.FOCUS_NONE
    set_process(false)
    resized.connect(queue_redraw)


func _notification(what: int) -> void:
    if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
        _pulse_timer = 0.0
        _pulse_clock = 0.0
        _last_drew_pulse = false
        set_process(false)


func _process(delta: float) -> void:
    if not DECORATIVE_MOTION.enabled or not is_visible_in_tree() or _pulse_timer <= 0.0:
        _pulse_timer = 0.0
        _pulse_clock = 0.0
        set_process(false)
        if _last_drew_pulse:
            _last_drew_pulse = false
            queue_redraw()
        return
    if not is_finite(delta) or delta <= 0.0:
        return
    var step := minf(delta, 0.1)
    _pulse_timer = maxf(0.0, _pulse_timer - step)
    _pulse_clock += step
    if _pulse_timer <= 0.0 or _pulse_clock >= PULSE_STEP:
        if _pulse_clock >= PULSE_STEP:
            _pulse_clock = fmod(_pulse_clock, PULSE_STEP)
        motion_redraw_count += 1
        queue_redraw()
        if _pulse_timer <= 0.0:
            set_process(false)


static func normalize_seal_id(raw_id: String) -> String:
    var id := raw_id.strip_edges().to_lower()
    if MANDALA_STYLES.has(id):
        return id
    return "crimson"


static func normalize_family_id(raw_family: String) -> String:
    var key := raw_family.strip_edges().to_lower()
    if key == "skill":
        return "thread_skill"
    if FAMILY_BEZEL_STYLES.has(key):
        return key
    return "thread_skill"


static func mount(ui: Node) -> void:
    if ui == null or ui.build_panel == null or not is_instance_valid(ui.build_panel):
        return
    var panel: Control = ui.build_panel
    var stage := panel.get_node_or_null(STAGE_NAME) as Control
    if stage == null:
        stage = load("res://scripts/crest_loom_chrome.gd").new()
        stage.name = STAGE_NAME
        stage.layer = "stage"
        stage.position = Vector2.ZERO
        stage.size = panel.size
        stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
        stage.focus_mode = Control.FOCUS_NONE
        stage.z_index = 0
        stage.visible = false
        panel.add_child(stage)
    if ui.build_art != null and is_instance_valid(ui.build_art) and ui.build_art.get_parent() == panel:
        var art_index: int = int(ui.build_art.get_index())
        if stage.get_index() > art_index:
            panel.move_child(stage, art_index)
    var overlay := panel.get_node_or_null(OVERLAY_NAME) as Control
    if overlay == null:
        overlay = load("res://scripts/crest_loom_chrome.gd").new()
        overlay.name = OVERLAY_NAME
        overlay.layer = "overlay"
        overlay.position = Vector2.ZERO
        overlay.size = panel.size
        overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
        overlay.focus_mode = Control.FOCUS_NONE
        overlay.z_index = 1
        overlay.visible = false
        panel.add_child(overlay)


static func hide_panel(ui: Node) -> void:
    if ui == null or ui.build_panel == null or not is_instance_valid(ui.build_panel):
        return
    var panel: Control = ui.build_panel
    var stage: Node = panel.get_node_or_null(STAGE_NAME)
    var overlay: Node = panel.get_node_or_null(OVERLAY_NAME)
    var empty_state := {
        "visible": false,
        "seal_id": "crimson",
        "show_mandala": false,
        "mandala_center": Vector2(441.0, 331.0),
        "mandala_radius": 144.0,
        "hub_center": Vector2(1048.0, 267.0),
        "active_category": "",
        "active_family": "",
        "active_tab_rect": Rect2(),
        "build_emblem_rect": Rect2(),
        "slot_entries": [],
        "orbital_slots": [],
    }
    if stage != null and stage.has_method("apply_state"):
        stage.call("apply_state", empty_state)
    if overlay != null and overlay.has_method("apply_state"):
        overlay.call("apply_state", empty_state)


static func sync_seal_preview(ui: Node, next_seal_id: String) -> void:
    if ui == null or ui.build_panel == null or not is_instance_valid(ui.build_panel):
        return
    var panel: Control = ui.build_panel
    var normalized := normalize_seal_id(next_seal_id)
    for node_name in [STAGE_NAME, OVERLAY_NAME]:
        var node: Node = panel.get_node_or_null(node_name)
        if node != null and node.has_method("set_preview_seal"):
            node.call("set_preview_seal", normalized)


static func sync_panel(ui: Node, snapshot: Dictionary, at_workstation: bool, at_artisan: bool, seal_page: bool, family_id: String, slots: Array, preview_seal_id: String = "") -> void:
    if ui == null or ui.build_panel == null or not is_instance_valid(ui.build_panel):
        return
    mount(ui)
    var stage := ui.build_panel.get_node_or_null(STAGE_NAME) as Control
    var overlay := ui.build_panel.get_node_or_null(OVERLAY_NAME) as Control
    if stage == null or overlay == null:
        return
    stage.size = ui.build_panel.size
    overlay.size = ui.build_panel.size
    if snapshot.is_empty() or not at_workstation or at_artisan:
        hide_panel(ui)
        return
    var category := String(ui.build_category)
    var active_tab := Rect2()
    for tab in ui.build_tabs:
        if is_instance_valid(tab) and tab.visible and String(tab.get_meta("build_category", "")) == category:
            active_tab = Rect2(tab.position, tab.size)
            break
    var resolved_seal := preview_seal_id
    if resolved_seal.is_empty():
        if seal_page and ui.build_art != null and is_instance_valid(ui.build_art) and not String(ui.build_art.seal_id).is_empty():
            resolved_seal = String(ui.build_art.seal_id)
        else:
            resolved_seal = String(snapshot.get("crest", "crimson"))
    resolved_seal = normalize_seal_id(resolved_seal)
    var m_center := Vector2(441.0, 331.0)
    var m_radius := 144.0
    if ui.build_art != null and is_instance_valid(ui.build_art):
        m_center = ui.build_art.position + ui.build_art.size * 0.5
        m_radius = minf(ui.build_art.size.x, ui.build_art.size.y) * 0.49
    var next_slots: Array[Dictionary] = []
    if not family_id.is_empty():
        var norm_family := normalize_family_id(family_id)
        var bezel_style := String(FAMILY_BEZEL_STYLES.get(norm_family, "gothic_pointed_arch"))
        for index in ui.build_slot_buttons.size():
            var button: Button = ui.build_slot_buttons[index]
            if not is_instance_valid(button) or not button.visible:
                continue
            var slot_data: Dictionary = slots[index] if index < slots.size() and slots[index] is Dictionary else {}
            var unlocked := bool(slot_data.get("unlocked", true))
            var equipped_id := String(slot_data.get("equipped_id", ""))
            var dormant := false
            if not equipped_id.is_empty() and ui.has_method("_slot_dormancy_reason") and not slot_data.is_empty():
                dormant = not String(ui.call("_slot_dormancy_reason", slot_data, equipped_id)).is_empty()
            var locked := not unlocked
            var active_equipped := (not equipped_id.is_empty()) and unlocked and (not dormant)
            var conductor_kind := "locked" if locked else ("silk" if active_equipped else ("dormant" if dormant else "groove"))
            next_slots.append({
                "index": index,
                "family": norm_family,
                "bezel_style": bezel_style,
                "rect": Rect2(button.position, button.size),
                "unlocked": unlocked,
                "locked": locked,
                "equipped_id": equipped_id,
                "equipped": not equipped_id.is_empty(),
                "dormant": dormant,
                "active_equipped": active_equipped,
                "selected": index == int(ui.build_assign_slot),
                "conductor_kind": conductor_kind,
                "has_padlock": locked,
            })
    var next_orbitals: Array[Dictionary] = []
    var should_show_mandala: bool = seal_page and ui.build_art != null and is_instance_valid(ui.build_art) and bool(ui.build_art.visible)
    if should_show_mandala:
        next_orbitals = _build_orbital_slots(ui, snapshot, m_center, m_radius)
    var stage_visible: bool = (should_show_mandala or not next_slots.is_empty()) and category != "强化"
    var overlay_visible: bool = stage_visible or (active_tab.size.x > 4.0)
    var hub := Vector2(1048.0, 267.0)
    if ui.build_art != null and is_instance_valid(ui.build_art) and stage.get_index() > ui.build_art.get_index():
        ui.build_panel.move_child(stage, ui.build_art.get_index())
    var emblem_rect := Rect2()
    if not should_show_mandala and "build_emblem" in ui and ui.build_emblem != null and is_instance_valid(ui.build_emblem):
        emblem_rect = Rect2(ui.build_emblem.position, ui.build_emblem.size)
    var base_state := {
        "seal_id": resolved_seal,
        "show_mandala": should_show_mandala,
        "mandala_center": m_center,
        "mandala_radius": m_radius,
        "hub_center": hub,
        "active_category": category,
        "active_family": normalize_family_id(family_id) if not family_id.is_empty() else "",
        "active_tab_rect": active_tab,
        "build_emblem_rect": emblem_rect,
        "slot_entries": next_slots,
        "orbital_slots": next_orbitals,
    }
    var stage_state := base_state.duplicate(false)
    stage_state["visible"] = stage_visible
    var overlay_state := base_state.duplicate(false)
    overlay_state["visible"] = overlay_visible
    stage.call("apply_state", stage_state)
    overlay.call("apply_state", overlay_state)


static func _build_orbital_slots(ui: Node, snapshot: Dictionary, center: Vector2, radius: float) -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    # Four heraldic quadrant arcs positioned outside the central crest medallion
    # while staying strictly inside the left well without colliding with buttons.
    var arcs := {
        "thread_skill": [deg_to_rad(-150.0), deg_to_rad(-118.0)],
        "tool": [deg_to_rad(-62.0), deg_to_rad(-30.0)],
        "combat_accessory": [deg_to_rad(118.0), deg_to_rad(150.0)],
        "travel_accessory": [deg_to_rad(30.0), deg_to_rad(62.0)],
    }
    var orbit_r := radius * 0.90
    for fam in ORBITAL_FAMILIES:
        var fam_slots: Array = ui.call("_family_slots", snapshot, fam) if ui.has_method("_family_slots") else []
        if fam_slots.is_empty():
            continue
        var arc: Array = arcs[fam]
        var a0 := float(arc[0])
        var a1 := float(arc[1])
        var count := fam_slots.size()
        for idx in count:
            var slot_data: Dictionary = fam_slots[idx] if fam_slots[idx] is Dictionary else {}
            var t := 0.5 if count <= 1 else float(idx) / float(count - 1)
            var angle := lerpf(a0, a1, t)
            var pos := center + Vector2(cos(angle), sin(angle)) * orbit_r
            var unlocked := bool(slot_data.get("unlocked", true))
            var equipped_id := String(slot_data.get("equipped_id", ""))
            var dormant := false
            if not equipped_id.is_empty() and ui.has_method("_slot_dormancy_reason"):
                dormant = not String(ui.call("_slot_dormancy_reason", slot_data, equipped_id)).is_empty()
            var locked := not unlocked
            var active_equipped := (not equipped_id.is_empty()) and unlocked and (not dormant)
            var conductor_kind := "locked" if locked else ("silk" if active_equipped else ("dormant" if dormant else "groove"))
            result.append({
                "index": idx,
                "family": fam,
                "bezel_style": String(FAMILY_BEZEL_STYLES.get(fam, "gothic_pointed_arch")),
                "position": pos,
                "angle": angle,
                "unlocked": unlocked,
                "locked": locked,
                "equipped_id": equipped_id,
                "equipped": not equipped_id.is_empty(),
                "dormant": dormant,
                "active_equipped": active_equipped,
                "conductor_kind": conductor_kind,
                "has_padlock": locked,
            })
    return result


func apply_state(state: Dictionary) -> void:
    var next_visible := bool(state.get("visible", false))
    var next_seal := normalize_seal_id(String(state.get("seal_id", seal_id)))
    var next_mandala := bool(state.get("show_mandala", false))
    var next_center: Vector2 = state.get("mandala_center", mandala_center)
    var next_radius := float(state.get("mandala_radius", mandala_radius))
    var next_hub: Vector2 = state.get("hub_center", hub_center)
    var next_category := String(state.get("active_category", ""))
    var next_family := String(state.get("active_family", ""))
    var next_tab: Rect2 = state.get("active_tab_rect", Rect2())
    var next_emblem: Rect2 = state.get("build_emblem_rect", Rect2())
    var raw_slots: Array = state.get("slot_entries", [])
    var next_slots: Array[Dictionary] = []
    for item in raw_slots:
        if item is Dictionary:
            next_slots.append(item)
    var raw_orbitals: Array = state.get("orbital_slots", [])
    var next_orbitals: Array[Dictionary] = []
    for item in raw_orbitals:
        if item is Dictionary:
            next_orbitals.append(item)
    var sig := _state_signature(next_visible, next_seal, next_mandala, next_center, next_radius, next_hub, next_category, next_family, next_tab, next_emblem, next_slots, next_orbitals)
    if _initialized and sig == _last_signature:
        if not DECORATIVE_MOTION.enabled and _pulse_timer > 0.0:
            _pulse_timer = 0.0
            _pulse_clock = 0.0
            set_process(false)
            queue_redraw()
        return
    var seal_changed := _initialized and next_seal != seal_id
    var equip_changed := _initialized and _equipped_signature(next_slots, next_orbitals) != _equipped_signature(slot_entries, orbital_slots)
    visible = next_visible
    seal_id = next_seal
    show_mandala = next_mandala
    mandala_center = next_center
    mandala_radius = next_radius
    hub_center = next_hub
    active_category = next_category
    active_family = next_family
    active_tab_rect = next_tab
    build_emblem_rect = next_emblem
    slot_entries = next_slots
    orbital_slots = next_orbitals
    _last_signature = sig
    _initialized = true
    if next_visible and DECORATIVE_MOTION.enabled and (seal_changed or equip_changed):
        _pulse_timer = PULSE_DURATION
        _pulse_clock = 0.0
        set_process(true)
    else:
        _pulse_timer = 0.0
        _pulse_clock = 0.0
        set_process(false)
    if next_visible:
        queue_redraw()


func set_preview_seal(next_seal_id: String) -> void:
    var normalized := normalize_seal_id(next_seal_id)
    if normalized == seal_id:
        return
    var was_init := _initialized
    seal_id = normalized
    _last_signature = _state_signature(visible, seal_id, show_mandala, mandala_center, mandala_radius, hub_center, active_category, active_family, active_tab_rect, build_emblem_rect, slot_entries, orbital_slots)
    if visible and was_init and DECORATIVE_MOTION.enabled:
        _pulse_timer = PULSE_DURATION
        _pulse_clock = 0.0
        set_process(true)
    else:
        _pulse_timer = 0.0
        _pulse_clock = 0.0
        set_process(false)
    if visible:
        queue_redraw()


func get_loom_state() -> Dictionary:
    var families: Array[String] = []
    var occupied_conductors := 0
    var empty_grooves := 0
    var locked_padlocks := 0
    for entry in slot_entries:
        var fam := String(entry.get("family", ""))
        if not fam.is_empty() and not families.has(fam):
            families.append(fam)
        var kind := String(entry.get("conductor_kind", "groove"))
        if kind == "silk":
            occupied_conductors += 1
        elif kind == "groove":
            empty_grooves += 1
        if bool(entry.get("has_padlock", false)):
            locked_padlocks += 1
    var orbital_families: Array[String] = []
    var orbital_silk := 0
    var orbital_grooves := 0
    var orbital_locked := 0
    for orb in orbital_slots:
        var fam := String(orb.get("family", ""))
        if not fam.is_empty() and not orbital_families.has(fam):
            orbital_families.append(fam)
        var kind := String(orb.get("conductor_kind", "groove"))
        if kind == "silk":
            orbital_silk += 1
        elif kind == "groove":
            orbital_grooves += 1
        if bool(orb.get("has_padlock", false)):
            orbital_locked += 1
    return {
        "layer": layer,
        "visible": visible,
        "seal_id": seal_id,
        "show_mandala": show_mandala,
        "mandala_style": String(MANDALA_STYLES.get(seal_id, "crimson_loom")),
        "mandala_center": mandala_center,
        "mandala_radius": mandala_radius,
        "hub_center": hub_center,
        "active_category": active_category,
        "active_family": active_family,
        "active_tab_rect": active_tab_rect,
        "slots": slot_entries.duplicate(true),
        "orbital_slots": orbital_slots.duplicate(true),
        "families_present": families,
        "orbital_families_present": orbital_families,
        "occupied_conductor_count": occupied_conductors,
        "empty_groove_count": empty_grooves,
        "locked_padlock_count": locked_padlocks,
        "orbital_conductor_count": orbital_silk,
        "orbital_groove_count": orbital_grooves,
        "orbital_padlock_count": orbital_locked,
        "draw_count": draw_count,
        "motion_redraw_count": motion_redraw_count,
        "pulse_active": _pulse_timer > 0.0 and DECORATIVE_MOTION.enabled,
        "using_mandala_art": _mandala_sheet() != null,
        "using_socket_art": _socket_sheet() != null,
        "mandala_slice_key": _mandala_key(seal_id),
    }


func _equipped_signature(slots_list: Array[Dictionary], orb_list: Array[Dictionary]) -> String:
    var parts: Array[String] = []
    for item in slots_list:
        parts.append("%s:%s:%s" % [String(item.get("family", "")), String(item.get("equipped_id", "")), String(item.get("conductor_kind", ""))])
    for orb in orb_list:
        parts.append("o:%s:%s:%s" % [String(orb.get("family", "")), String(orb.get("equipped_id", "")), String(orb.get("conductor_kind", ""))])
    return "|".join(parts)


func _state_signature(vis: bool, seal: String, mandala: bool, m_center: Vector2, m_rad: float, hub: Vector2, cat: String, fam: String, tab: Rect2, emblem: Rect2, slots_list: Array[Dictionary], orb_list: Array[Dictionary]) -> String:
    var parts: Array[String] = [
        str(vis), seal, str(mandala),
        "%.1f,%.1f,%.1f" % [m_center.x, m_center.y, m_rad],
        "%.1f,%.1f" % [hub.x, hub.y],
        cat, fam,
        "%.1f,%.1f,%.1f,%.1f" % [tab.position.x, tab.position.y, tab.size.x, tab.size.y],
        "%.1f,%.1f,%.1f,%.1f" % [emblem.position.x, emblem.position.y, emblem.size.x, emblem.size.y],
    ]
    for item in slots_list:
        var r: Rect2 = item.get("rect", Rect2())
        parts.append("s:%d:%s:%s:%s:%s:%.1f,%.1f,%.1f,%.1f" % [
            int(item.get("index", 0)),
            String(item.get("family", "")),
            String(item.get("equipped_id", "")),
            String(item.get("conductor_kind", "")),
            str(bool(item.get("selected", false))),
            r.position.x, r.position.y, r.size.x, r.size.y,
        ])
    for orb in orb_list:
        var p: Vector2 = orb.get("position", Vector2.ZERO)
        parts.append("o:%d:%s:%s:%s:%.1f,%.1f" % [
            int(orb.get("index", 0)),
            String(orb.get("family", "")),
            String(orb.get("equipped_id", "")),
            String(orb.get("conductor_kind", "")),
            p.x, p.y,
        ])
    return ";".join(parts)


func _mandala_sheet() -> Texture2D:
    var art: Variant = _loom_bag_art()
    return art.crest_mandalas_sheet() as Texture2D if art != null else null


func _socket_sheet() -> Texture2D:
    var art: Variant = _loom_bag_art()
    return art.crest_sockets_sheet() as Texture2D if art != null else null


func _mandala_key(active_seal: String) -> String:
    var art: Variant = _loom_bag_art()
    if art != null:
        return String(art.seal_to_mandala_key(active_seal))
    match active_seal.strip_edges().to_lower():
        "bell", "bronze":
            return "bronze"
        "salt":
            return "salt"
        _:
            return "crimson"


func _is_reduced_flash() -> bool:
    var art: Variant = _loom_bag_art()
    return bool(art.is_reduced_flash(self)) if art != null else false


func _pulse_strength() -> float:
    if not DECORATIVE_MOTION.enabled or _pulse_timer <= 0.0:
        return 0.0
    var t := clampf(_pulse_timer / PULSE_DURATION, 0.0, 1.0)
    return sin(t * PI)


func _draw() -> void:
    if size.x < 4.0 or size.y < 4.0 or not visible:
        return
    draw_count += 1
    var pulse := _pulse_strength()
    _last_drew_pulse = pulse > 0.0
    var visual_pulse := 0.0 if _is_reduced_flash() else pulse
    if layer == "stage":
        _draw_stage(visual_pulse)
    else:
        _draw_overlay(visual_pulse)


func _draw_stage(pulse: float) -> void:
    if show_mandala:
        _draw_crest_mandala(mandala_center, mandala_radius, seal_id, pulse)
        _draw_orbital_constellation(mandala_center, mandala_radius, pulse)
    if not slot_entries.is_empty():
        _draw_slot_conduit_network(pulse)
        for entry in slot_entries:
            _draw_slot_bezel(entry, pulse)
        _draw_mini_crest_hub(hub_center, 15.0, seal_id, pulse)
        if not show_mandala and build_emblem_rect.has_area():
            _draw_emblem_socket_frame(pulse)


func _draw_overlay(pulse: float) -> void:
    if active_tab_rect.size.x > 4.0 and active_tab_rect.size.y > 4.0:
        _draw_active_tab_indicator(active_tab_rect, pulse)
    for entry in slot_entries:
        if bool(entry.get("locked", false)):
            _draw_padlock_and_chains(entry.get("rect", Rect2()), bool(entry.get("selected", false)))
        elif bool(entry.get("active_equipped", false)):
            _draw_equipped_bezel_glints(entry, pulse)
    if show_mandala:
        for orb in orbital_slots:
            if bool(orb.get("locked", false)):
                _draw_micro_padlock(orb.get("position", Vector2.ZERO))


## ---------------------------------------------------------------------------
## 1. Heraldic Crest Loom Mandalas (crimson / bell / salt)
## ---------------------------------------------------------------------------

func _draw_crest_mandala(c: Vector2, r: float, active_seal: String, pulse: float) -> void:
    # Subtle sculpted ink recess backing the entire loom mandala.
    draw_circle(c + Vector2(1.5, 2.5), r * 1.01, Color(PAL_INK, 0.30))
    draw_circle(c, r * 0.96, Color(PAL_SLATE, 0.24))
    var art: Variant = _loom_bag_art()
    var mandala_sheet: Texture2D = art.crest_mandalas_sheet() as Texture2D if art != null else null
    if mandala_sheet != null:
        var key: String = String(art.seal_to_mandala_key(active_seal))
        var src: Rect2 = art.MANDALA_RECTS[key] as Rect2
        var halo_tint := PAL_BRONZE_MID if key == "bronze" else (PAL_SALT_FACET if key == "salt" else PAL_CRIMSON_GLOW)
        draw_circle(c, r * 0.72, Color(halo_tint, 0.09 + 0.05 * pulse))
        var diameter := r * 2.04
        var ratio := src.size.y / maxf(1.0, src.size.x)
        var draw_size := Vector2(diameter, diameter * ratio)
        var rot := deg_to_rad(3.0) * pulse if (DECORATIVE_MOTION.enabled and pulse > 0.001) else 0.0
        var lift := 1.0 + 0.06 * pulse
        art.draw_slice_centered(self, mandala_sheet, src, c, draw_size, Color(lift, lift, lift, 0.90), rot)
        # Keep the hollow central heart calm and dark behind ui.build_art for high emblem contrast.
        draw_circle(c, r * 0.36, Color(PAL_INK, 0.34))
        draw_arc(c, r * 0.36, 0.0, TAU, 28, Color(halo_tint, 0.38 + 0.14 * pulse), 1.0, false)
        return
    match active_seal:
        "bell":
            _draw_mandala_bell(c, r, pulse)
        "salt":
            _draw_mandala_salt(c, r, pulse)
        _:
            _draw_mandala_crimson(c, r, pulse)


func _draw_mandala_crimson(c: Vector2, r: float, pulse: float) -> void:
    # Subtle warm crimson core glow (layered concentric translucent discs).
    var glow_boost := 1.0 + 0.35 * pulse
    draw_circle(c, r * 0.72, Color(PAL_CRIMSON_GLOW, 0.08 * glow_boost))
    draw_circle(c, r * 0.50, Color(PAL_CRIMSON_GLOW, 0.13 * glow_boost))
    draw_circle(c, r * 0.30, Color(PAL_CRIMSON_SILK, 0.14 * glow_boost))
    # Concentric forged cold-iron loom rings.
    draw_arc(c, r * 0.98, 0.0, TAU, 36, Color(PAL_INK, 0.70), 3.4, false)
    draw_arc(c, r * 0.98, 0.0, TAU, 36, Color(PAL_COLD_IRON, 0.78), 1.6, false)
    draw_arc(c, r * 0.98, PI * 1.12, PI * 1.88, 16, Color(PAL_SILVER_EDGE, 0.62), 1.0, false)
    draw_arc(c, r * 0.80, 0.0, TAU, 32, Color(PAL_IRON_MID, 0.66), 1.2, false)
    draw_arc(c, r * 0.54, 0.0, TAU, 28, Color(PAL_COLD_IRON, 0.56), 1.05, false)
    draw_arc(c, r * 0.36, 0.0, TAU, 24, Color(PAL_CRIMSON_SILK, 0.50 + 0.20 * pulse), 1.1, false)
    # 8 radial scarlet silk tension threads anchored to forged iron grommets.
    for i in 8:
        var angle := float(i) * (TAU / 8.0) + PI * 0.125
        var dir := Vector2(cos(angle), sin(angle))
        var outer_pt := c + dir * (r * 0.96)
        var mid_pt := c + dir * (r * 0.78)
        var inner_pt := c + dir * (r * 0.36)
        var perp := Vector2(-dir.y, dir.x)
        # Double-ply taut scarlet silk strand with slight spindle tension bow.
        var strand := PackedVector2Array([
            outer_pt,
            mid_pt + perp * 2.2,
            inner_pt,
        ])
        draw_polyline(strand, Color(PAL_CRIMSON_SHADOW, 0.85), 2.1, false)
        draw_polyline(strand, Color(PAL_CRIMSON_SILK, 0.78 + 0.18 * pulse), 1.1, false)
        # Outer forged iron grommet rivet & mid-ring silk knot.
        _draw_rivet(outer_pt, 2.2, i % 2 == 0)
        _draw_diamond_filled(mid_pt, 2.6, PAL_CRIMSON_SILK)
        _draw_diamond_outline(mid_pt, 3.2, Color(PAL_SILK_GLINT, 0.62))
    # Twin crossed bone-needles framing the loom diagonally.
    for sign_x in [-1.0, 1.0]:
        var axis := Vector2(sign_x * 0.60, 0.80).normalized()
        var perp := Vector2(-axis.y, axis.x)
        var head := c - axis * (r * 0.92)
        var tip := c + axis * (r * 0.96)
        var shoulder := c - axis * (r * 0.76)
        var needle_poly := PackedVector2Array([
            head - perp * 1.8,
            head + perp * 1.8,
            shoulder + perp * 3.4,
            tip,
            shoulder - perp * 3.4,
        ])
        var shadow_poly := PackedVector2Array()
        for pt in needle_poly:
            shadow_poly.append(pt + Vector2(1.4, 2.0))
        draw_colored_polygon(shadow_poly, Color(PAL_INK, 0.56))
        draw_colored_polygon(needle_poly, Color(PAL_BONE_SHADE, 0.52))
        var lit_half := PackedVector2Array([head, shoulder - perp * 3.0, tip])
        draw_colored_polygon(lit_half, Color(PAL_BONE, 0.62))
        var outline := needle_poly.duplicate()
        outline.append(needle_poly[0])
        draw_polyline(outline, Color(PAL_SILVER_EDGE, 0.54), 0.85, false)
        # Pierced needle eye + threaded crimson silk loop.
        var eye_c := c - axis * (r * 0.79)
        draw_circle(eye_c, 3.4, PAL_IRON_DARK)
        draw_arc(eye_c, 3.4, 0.0, TAU, 16, PAL_SILVER_EDGE, 0.9, false)
        draw_circle(eye_c, 1.4, PAL_INK)
        var loop_pts := PackedVector2Array([
            eye_c,
            eye_c + perp * (sign_x * 11.0) - axis * 6.0,
            c - axis * (r * 0.64) + perp * (sign_x * 15.0),
        ])
        draw_polyline(loop_pts, Color(PAL_CRIMSON_SILK, 0.72), 1.1, false)
    # Cardinal cold-iron diamond clasps at N/S/E/W.
    for cardinal in [Vector2(0, -1), Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0)]:
        _draw_diamond_filled(c + cardinal * (r * 0.98), 4.2, PAL_IRON_DARK)
        _draw_diamond_outline(c + cardinal * (r * 0.98), 4.5, PAL_SILVER_EDGE)


func _draw_mandala_bell(c: Vector2, r: float, pulse: float) -> void:
    # Burnished bronze cathedral rose-wheel core glow.
    var glow_boost := 1.0 + 0.32 * pulse
    draw_circle(c, r * 0.70, Color(PAL_BRONZE_DARK, 0.22 * glow_boost))
    draw_circle(c, r * 0.44, Color(PAL_BRONZE_MID, 0.14 * glow_boost))
    # Outer cast-bronze rose-wheel rings.
    draw_arc(c, r * 0.98, 0.0, TAU, 36, Color(PAL_INK, 0.72), 3.6, false)
    draw_arc(c, r * 0.98, 0.0, TAU, 36, Color(PAL_BRASS, 0.80), 1.8, false)
    draw_arc(c, r * 0.93, 0.0, TAU, 36, Color(PAL_BRONZE_MID, 0.54), 1.0, false)
    draw_arc(c, r * 0.74, 0.0, TAU, 32, Color(PAL_BRASS, 0.66), 1.3, false)
    draw_arc(c, r * 0.48, 0.0, TAU, 24, Color(PAL_BRONZE_MID, 0.62), 1.05, false)
    # 12 cathedral rose-wheel spokes & trefoil lancet arches.
    var spokes := 12
    for i in spokes:
        var a0 := float(i) * (TAU / float(spokes)) - PI * 0.5
        var a1 := float(i + 1) * (TAU / float(spokes)) - PI * 0.5
        var am := (a0 + a1) * 0.5
        var d0 := Vector2(cos(a0), sin(a0))
        var d1 := Vector2(cos(a1), sin(a1))
        var dm := Vector2(cos(am), sin(am))
        draw_line(c + d0 * (r * 0.48), c + d0 * (r * 0.94), Color(PAL_BRONZE_MID, 0.76), 1.3, false)
        # Gothic pointed lancet petal inside each wheel bay.
        var petal := PackedVector2Array([
            c + d0 * (r * 0.74),
            c + dm * (r * 0.93),
            c + d1 * (r * 0.74),
        ])
        draw_polyline(petal, Color(PAL_BRASS, 0.56 + 0.16 * pulse), 1.0, false)
        _draw_rivet(c + d0 * (r * 0.96), 1.85, i % 3 == 0)
    # Riveted load-bearing cathedral buttress arches on left and right flanks.
    for side in [-1.0, 1.0]:
        var arch_outer := PackedVector2Array()
        var arch_inner := PackedVector2Array()
        for step in 9:
            var t := float(step) / 8.0
            var ang := lerpf(-PI * 0.36, PI * 0.36, t)
            var pt_out := c + Vector2(side * cos(ang) * r * 0.88, sin(ang) * r * 0.84)
            var pt_in := c + Vector2(side * cos(ang) * r * 0.79, sin(ang) * r * 0.76)
            arch_outer.append(pt_out)
            arch_inner.append(pt_in)
        draw_polyline(arch_outer, Color(PAL_BRASS_GLINT, 0.58), 1.4, false)
        draw_polyline(arch_inner, Color(PAL_COLD_IRON, 0.62), 1.0, false)
        for rivet_idx in [1, 4, 7]:
            _draw_rivet((arch_outer[rivet_idx] + arch_inner[rivet_idx]) * 0.5, 1.7, rivet_idx == 4)
    # Harmonic bell-clapper filigree & acoustic ripple arcs at bottom nave.
    for wave in 3:
        var wr := r * (0.56 + float(wave) * 0.11)
        var alpha := (0.48 - float(wave) * 0.11) + 0.15 * pulse
        draw_arc(c, wr, PI * 0.24, PI * 0.76, 16, Color(PAL_BRASS_GLINT, alpha), 1.0, false)
    # Top cast-bronze bell yoke & bottom hanging clapper pendulum finial.
    var yoke := PackedVector2Array([
        c + Vector2(-24.0, -r * 0.86),
        c + Vector2(-14.0, -r * 0.99),
        c + Vector2(14.0, -r * 0.99),
        c + Vector2(24.0, -r * 0.86),
    ])
    draw_polyline(yoke, PAL_BRASS_GLINT, 1.5, false)
    _draw_rivet(c + Vector2(-14.0, -r * 0.96), 2.0, true)
    _draw_rivet(c + Vector2(14.0, -r * 0.96), 2.0, true)
    var clapper_top := c + Vector2(0.0, r * 0.54)
    var clapper_bob := c + Vector2(0.0, r * 0.85)
    draw_line(clapper_top, clapper_bob, Color(PAL_BRONZE_MID, 0.82), 1.8, false)
    draw_circle(clapper_bob + Vector2(0.8, 1.2), 7.2, Color(PAL_INK, 0.64))
    draw_circle(clapper_bob, 6.4, PAL_BRONZE_DARK)
    draw_arc(clapper_bob, 6.4, 0.0, TAU, 20, PAL_BRASS_GLINT, 1.25, false)
    _draw_diamond_filled(clapper_bob, 3.0, PAL_BRASS_GLINT)


func _draw_mandala_salt(c: Vector2, r: float, pulse: float) -> void:
    # Cool silver-ivory astrolabe luminance core.
    var glow_boost := 1.0 + 0.30 * pulse
    draw_circle(c, r * 0.68, Color(PAL_SALT_DARK, 0.26 * glow_boost))
    draw_circle(c, r * 0.42, Color(PAL_SALT_FACET, 0.12 * glow_boost))
    # Concentric & eccentric silver-ivory astrolabe calibration rings.
    draw_arc(c, r * 0.98, 0.0, TAU, 36, Color(PAL_INK, 0.68), 3.2, false)
    draw_arc(c, r * 0.98, 0.0, TAU, 36, Color(PAL_SALT_SILVER, 0.78), 1.45, false)
    draw_arc(c, r * 0.86, 0.0, TAU, 32, Color(PAL_SALT_IVORY, 0.62), 1.05, false)
    draw_arc(c, r * 0.58, 0.0, TAU, 24, Color(PAL_SALT_SILVER, 0.48), 1.0, false)
    var ecliptic_c := c + Vector2(-r * 0.07, -r * 0.06)
    draw_arc(ecliptic_c, r * 0.68, 0.0, TAU, 28, Color(PAL_SALT_IVORY, 0.44 + 0.18 * pulse), 1.0, false)
    draw_arc(c + Vector2(r * 0.06, r * 0.05), r * 0.52, 0.0, TAU, 24, Color(PAL_SALT_FACET, 0.36), 1.0, false)
    # Engraved ledger graduations (24 fine ticks + 12 major cardinal ledger marks).
    for i in 24:
        var ang := float(i) * (TAU / 24.0)
        var dir := Vector2(cos(ang), sin(ang))
        var major := (i % 2 == 0)
        var inner_k := 0.86 if major else 0.915
        var tick_tint := Color(PAL_SALT_IVORY, 0.78) if major else Color(PAL_SALT_SILVER, 0.46)
        draw_line(c + dir * (r * inner_k), c + dir * (r * 0.975), tick_tint, 1.25 if major else 1.0, false)
    # Fine horizon & meridian ledger rules.
    draw_line(c - Vector2(r * 0.99, 0.0), c + Vector2(r * 0.99, 0.0), Color(PAL_SALT_SILVER, 0.34), 0.8, false)
    draw_line(c - Vector2(0.0, r * 0.99), c + Vector2(0.0, r * 0.99), Color(PAL_SALT_SILVER, 0.34), 0.8, false)
    # Double-nested hexagonal salt-crystal facets.
    var outer_hex := _regular_polygon(c, r * 0.80, 6, -PI * 0.5)
    var inner_hex := _regular_polygon(c, r * 0.48, 6, -PI / 3.0)
    for i in 6:
        var next_i := (i + 1) % 6
        var facet := PackedVector2Array([outer_hex[i], outer_hex[next_i], inner_hex[next_i], inner_hex[i]])
        var facet_alpha := (0.11 if i % 2 == 0 else 0.055) + 0.05 * pulse
        draw_colored_polygon(facet, Color(PAL_SALT_FACET if i % 2 == 0 else PAL_SALT_IVORY, facet_alpha))
        draw_line(outer_hex[i], inner_hex[i], Color(PAL_SALT_IVORY, 0.48), 0.9, false)
    var outer_closed := outer_hex.duplicate()
    outer_closed.append(outer_hex[0])
    var inner_closed := inner_hex.duplicate()
    inner_closed.append(inner_hex[0])
    draw_polyline(outer_closed, Color(PAL_SALT_IVORY, 0.76), 1.3, false)
    draw_polyline(inner_closed, Color(PAL_SALT_SILVER, 0.62), 1.0, false)
    for pt in outer_hex:
        _draw_diamond_filled(pt, 3.0, PAL_SALT_DARK)
        _draw_diamond_outline(pt, 3.3, PAL_SALT_IVORY)


## ---------------------------------------------------------------------------
## 2. Orbital All-Family Constellation on the Crest Loom Page
## ---------------------------------------------------------------------------

func _draw_orbital_constellation(center: Vector2, radius: float, pulse: float) -> void:
    if orbital_slots.is_empty():
        return
    var core_r := radius * 0.38
    for orb in orbital_slots:
        var pos: Vector2 = orb.get("position", center)
        var fam := String(orb.get("family", "thread_skill"))
        var kind := String(orb.get("conductor_kind", "groove"))
        var dir := (pos - center).normalized()
        var target := center + dir * core_r
        var mid := pos.lerp(target, 0.5) + Vector2(-dir.y, dir.x) * 6.0
        var path := PackedVector2Array([pos, mid, target])
        _draw_conductor_filament(path, fam, kind, pulse)
        _draw_orbital_socket_node(pos, fam, kind, pulse)


func _draw_orbital_socket_node(pos: Vector2, family_id: String, conductor_kind: String, pulse: float) -> void:
    var active := conductor_kind == "silk"
    var locked := conductor_kind == "locked"
    var accent := _family_accent(family_id, active)
    var dark := _family_dark(family_id)
    var art: Variant = _loom_bag_art()
    var socket_sheet: Texture2D = art.crest_sockets_sheet() as Texture2D if art != null else null
    if socket_sheet != null:
        draw_circle(pos + Vector2(0.8, 1.2), 10.5, Color(PAL_INK, 0.60))
        draw_circle(pos, 7.6, Color(dark if active else PAL_IRON_DARK, 0.80))
        var key: String = String(art.family_to_socket_key(family_id, active and not locked))
        var src: Rect2 = art.SOCKET_RECTS[key] as Rect2
        var target_h := 24.0
        var target_w := target_h * (src.size.x / maxf(1.0, src.size.y))
        var tint := Color(0.70, 0.74, 0.78, 0.84) if locked else (Color(1.0 + 0.08 * pulse, 1.0 + 0.06 * pulse, 1.0 + 0.04 * pulse, 1.0) if active else Color(0.92, 0.93, 0.94, 0.94))
        art.draw_slice_centered(self, socket_sheet, src, pos, Vector2(target_w, target_h), tint)
        if active:
            draw_circle(pos, 2.8 + 0.6 * pulse, accent)
            draw_circle(pos, 1.2, PAL_BONE)
        elif not locked:
            draw_circle(pos, 2.0, PAL_GROOVE)
        return
    var r := 8.5
    draw_circle(pos + Vector2(0.8, 1.2), r + 1.0, Color(PAL_INK, 0.62))
    match family_id:
        "tool":
            var poly := PackedVector2Array([
                pos + Vector2(0.0, -r),
                pos + Vector2(r, 0.0),
                pos + Vector2(0.0, r),
                pos + Vector2(-r, 0.0),
            ])
            draw_colored_polygon(poly, dark if active else PAL_IRON_DARK)
            var closed := poly.duplicate()
            closed.append(poly[0])
            draw_polyline(closed, accent if not locked else Color(PAL_COLD_IRON, 0.58), 1.35 if active else 1.0, false)
        "combat_accessory":
            var oct := _regular_polygon(pos, r, 8, PI * 0.125)
            draw_colored_polygon(oct, dark if active else PAL_IRON_DARK)
            var closed := oct.duplicate()
            closed.append(oct[0])
            draw_polyline(closed, accent if not locked else Color(PAL_COLD_IRON, 0.58), 1.35 if active else 1.0, false)
        "travel_accessory":
            draw_circle(pos, r * 0.92, dark if active else PAL_IRON_DARK)
            draw_arc(pos, r * 0.92, 0.0, TAU, 20, accent if not locked else Color(PAL_COLD_IRON, 0.58), 1.35 if active else 1.0, false)
            for card in [Vector2(0, -1), Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0)]:
                draw_line(pos + card * (r * 0.65), pos + card * (r * 1.15), accent if not locked else Color(PAL_COLD_IRON, 0.52), 1.0, false)
        _:
            var arch := PackedVector2Array([
                pos + Vector2(0.0, -r * 1.12),
                pos + Vector2(r * 0.78, -r * 0.35),
                pos + Vector2(r * 0.72, r * 0.68),
                pos + Vector2(0.0, r * 1.0),
                pos + Vector2(-r * 0.72, r * 0.68),
                pos + Vector2(-r * 0.78, -r * 0.35),
            ])
            draw_colored_polygon(arch, dark if active else PAL_IRON_DARK)
            var closed := arch.duplicate()
            closed.append(arch[0])
            draw_polyline(closed, accent if not locked else Color(PAL_COLD_IRON, 0.58), 1.35 if active else 1.0, false)
    if active:
        draw_circle(pos, 3.0 + 0.8 * pulse, accent)
        draw_circle(pos, 1.3, PAL_BONE)
    elif not locked:
        draw_circle(pos, 2.2, PAL_GROOVE)


## ---------------------------------------------------------------------------
## 3. Four-Family Color-Coded Forged Socket Bezels & Taut Silk Conductors
## ---------------------------------------------------------------------------

func _draw_slot_conduit_network(pulse: float) -> void:
    if slot_entries.is_empty():
        return
    # Subtle engraved loom bus bridge on the right well connecting slots to the mini crest hub.
    var first_rect: Rect2 = slot_entries[0].get("rect", Rect2())
    var compact_bus := first_rect.end.y > 220.0
    var bus_y := 248.5 if compact_bus else 228.0
    for entry in slot_entries:
        var r: Rect2 = entry.get("rect", Rect2())
        var fam := String(entry.get("family", "thread_skill"))
        var kind := String(entry.get("conductor_kind", "groove"))
        var start_pt := Vector2(r.get_center().x, r.end.y + 2.5)
        var path := PackedVector2Array()
        if compact_bus:
            if start_pt.x < 856.0:
                path = PackedVector2Array([
                    start_pt,
                    Vector2(start_pt.x, bus_y),
                    Vector2(858.0, bus_y),
                    Vector2(874.0, hub_center.y),
                    Vector2(hub_center.x - 14.0, hub_center.y),
                ])
            else:
                path = PackedVector2Array([
                    start_pt,
                    Vector2(start_pt.x, 260.0),
                    Vector2(minf(start_pt.x + 12.0, hub_center.x - 16.0), hub_center.y),
                    Vector2(hub_center.x - 14.0, hub_center.y),
                ])
        else:
            path = PackedVector2Array([
                start_pt,
                Vector2(start_pt.x, bus_y),
                Vector2(hub_center.x, bus_y),
                Vector2(hub_center.x, hub_center.y - 14.0),
            ])
        _draw_conductor_filament(path, fam, kind, pulse)
        # Socket exit grommet.
        draw_circle(start_pt, 2.5, PAL_IRON_DARK)
        draw_arc(start_pt, 2.5, 0.0, TAU, 12, _family_accent(fam, kind == "silk") if kind != "locked" else PAL_IRON_MID, 0.9, false)


func _draw_conductor_filament(points: PackedVector2Array, family_id: String, conductor_kind: String, pulse: float) -> void:
    if points.size() < 2:
        return
    if conductor_kind == "silk":
        var accent := _family_accent(family_id, true)
        var shadow := PackedVector2Array()
        for pt in points:
            shadow.append(pt + Vector2(0.0, 1.2))
        draw_polyline(shadow, Color(PAL_INK, 0.65), 3.4, false)
        draw_polyline(points, Color(PAL_CRIMSON_SHADOW, 0.90), 2.4, false)
        draw_polyline(points, Color(PAL_CRIMSON_SILK, 0.88), 1.45 + 0.35 * pulse, false)
        draw_polyline(points, Color(accent.lerp(PAL_SILK_GLINT, 0.55), 0.72 + 0.22 * pulse), 0.75, false)
        _draw_diamond_filled(points[points.size() - 1], 2.5 + 0.5 * pulse, PAL_SILK_GLINT)
    elif conductor_kind == "dormant":
        draw_polyline(points, Color(PAL_INK, 0.55), 2.4, false)
        draw_polyline(points, Color(PAL_IRON_MID, 0.55), 1.15, false)
        var mid := points[points.size() / 2]
        _draw_diamond_outline(mid, 2.6, Color(PAL_CRIMSON_GLOW, 0.60))
    elif conductor_kind == "locked":
        draw_polyline(points, Color(PAL_INK, 0.52), 2.2, false)
        draw_polyline(points, Color(PAL_GROOVE, 0.76), 1.0, false)
        var clamp_pt := points[0].lerp(points[1], 0.55)
        draw_line(clamp_pt - Vector2(4.0, 0.0), clamp_pt + Vector2(4.0, 0.0), PAL_COLD_IRON, 1.5, false)
    else:
        # Dimmed muted-iron recessed trace groove when empty.
        draw_polyline(points, Color(PAL_INK, 0.45), 2.2, false)
        draw_polyline(points, Color(PAL_GROOVE, 0.82), 1.1, false)
        draw_polyline(points, Color(PAL_IRON_MID, 0.32), 0.6, false)


func _draw_slot_bezel(entry: Dictionary, pulse: float) -> void:
    var rect: Rect2 = entry.get("rect", Rect2())
    if rect.size.x < 8.0 or rect.size.y < 8.0:
        return
    var fam := String(entry.get("family", "thread_skill"))
    var locked := bool(entry.get("locked", false))
    var active := bool(entry.get("active_equipped", false))
    var selected := bool(entry.get("selected", false))
    var outer := rect.grow_individual(3.0, 2.2, 3.0, 2.2)
    var accent := _family_accent(fam, active or selected)
    var dark := _family_dark(fam)
    var border_tint := Color(PAL_IRON_MID, 0.68) if locked else (accent if (active or selected) else Color(accent, 0.52))
    var fill_tint := Color(PAL_INK, 0.74) if locked else Color(dark if (active or selected) else PAL_SLATE, 0.62 if active else 0.44)
    var stroke_w := 1.45 if (active or selected) else 1.0
    match fam:
        "tool":
            _draw_bezel_tool_rhombus(outer, fill_tint, border_tint, accent, stroke_w, active, selected, locked, pulse)
        "combat_accessory":
            _draw_bezel_combat_octagon(outer, fill_tint, border_tint, accent, stroke_w, active, selected, locked, pulse)
        "travel_accessory":
            _draw_bezel_travel_compass(outer, fill_tint, border_tint, accent, stroke_w, active, selected, locked, pulse)
        _:
            _draw_bezel_skill_arch(outer, fill_tint, border_tint, accent, stroke_w, active, selected, locked, pulse)
    var art: Variant = _loom_bag_art()
    var socket_sheet: Texture2D = art.crest_sockets_sheet() as Texture2D if art != null else null
    if socket_sheet != null:
        var key: String = String(art.family_to_socket_key(fam, (active or selected) and not locked))
        var src: Rect2 = art.SOCKET_RECTS[key] as Rect2
        var badge_h := minf(24.0, outer.size.y - 6.0)
        var badge_w := badge_h * (src.size.x / maxf(1.0, src.size.y))
        var badge_c := Vector2(outer.position.x + badge_w * 0.5 + 3.0, outer.get_center().y)
        var badge_alpha := 0.36 if locked else (0.64 if (active or selected) else 0.48)
        art.draw_slice_centered(self, socket_sheet, src, badge_c, Vector2(badge_w, badge_h), Color(1.0, 1.0, 1.0, badge_alpha))


func _draw_emblem_socket_frame(pulse: float) -> void:
    var art: Variant = _loom_bag_art()
    var socket_sheet: Texture2D = art.crest_sockets_sheet() as Texture2D if art != null else null
    if socket_sheet == null or active_family.is_empty():
        return
    var selected_locked := false
    var selected_active := false
    for entry in slot_entries:
        if bool(entry.get("selected", false)):
            selected_locked = bool(entry.get("locked", false))
            selected_active = bool(entry.get("active_equipped", false))
            break
    var ec := build_emblem_rect.get_center()
    var dark := _family_dark(active_family)
    draw_circle(ec + Vector2(1.0, 1.6), 31.0, Color(PAL_INK, 0.44))
    draw_circle(ec, 25.0, Color(PAL_INK if selected_locked else dark, 0.52 if selected_active else 0.36))
    var key: String = String(art.family_to_socket_key(active_family, selected_active and not selected_locked))
    var src: Rect2 = art.SOCKET_RECTS[key] as Rect2
    var frame_h := 66.0
    var frame_w := frame_h * (src.size.x / maxf(1.0, src.size.y))
    var tint := Color(0.72, 0.76, 0.80, 0.82) if selected_locked else Color(1.0 + 0.05 * pulse, 1.0 + 0.04 * pulse, 1.0 + 0.03 * pulse, 0.96)
    art.draw_slice_centered(self, socket_sheet, src, ec, Vector2(frame_w, frame_h), tint)


func _draw_bezel_skill_arch(outer: Rect2, fill_tint: Color, border_tint: Color, accent: Color, stroke_w: float, active: bool, selected: bool, locked: bool, pulse: float) -> void:
    # Crimson-iron gothic pointed arch bezel.
    var cx := outer.get_center().x
    var l := outer.position.x
    var r := outer.end.x
    var t := outer.position.y
    var b := outer.end.y
    var poly := PackedVector2Array([
        Vector2(cx, t - 2.6),
        Vector2(cx + 18.0, t),
        Vector2(r - 7.0, t),
        Vector2(r, t + 6.5),
        Vector2(r, b - 6.5),
        Vector2(r - 7.0, b),
        Vector2(cx + 12.0, b),
        Vector2(cx, b + 2.2),
        Vector2(cx - 12.0, b),
        Vector2(l + 7.0, b),
        Vector2(l, b - 6.5),
        Vector2(l, t + 6.5),
        Vector2(l + 7.0, t),
        Vector2(cx - 18.0, t),
    ])
    _draw_bezel_shell(poly, fill_tint, border_tint, stroke_w)
    # Inner scarlet-iron lancet trim lines on top & bottom rails.
    var fillet_tint := Color(PAL_COLD_IRON, 0.36) if locked else Color(PAL_CRIMSON_SILK if (active or selected) else PAL_COLD_IRON, 0.72 + 0.20 * pulse)
    draw_line(Vector2(l + 10.0, t + 1.8), Vector2(r - 10.0, t + 1.8), fillet_tint, 0.85, false)
    draw_line(Vector2(l + 10.0, b - 1.8), Vector2(r - 10.0, b - 1.8), Color(fillet_tint, 0.65), 0.75, false)
    if not locked:
        _draw_diamond_filled(Vector2(cx, t - 2.4), 2.5 if (active or selected) else 1.8, accent if active else PAL_SILVER_EDGE)
    _draw_rivet(Vector2(l + 4.5, t + 4.5), 1.3, active)
    _draw_rivet(Vector2(r - 4.5, t + 4.5), 1.3, active)


func _draw_bezel_tool_rhombus(outer: Rect2, fill_tint: Color, border_tint: Color, accent: Color, stroke_w: float, active: bool, selected: bool, locked: bool, pulse: float) -> void:
    # 45-degree burnished-brass mechanical rhombus collar.
    var l := outer.position.x
    var r := outer.end.x
    var t := outer.position.y
    var b := outer.end.y
    var cy := outer.get_center().y
    var chamfer := 9.0
    var poly := PackedVector2Array([
        Vector2(l + chamfer, t),
        Vector2(r - chamfer, t),
        Vector2(r + 1.8, cy),
        Vector2(r - chamfer, b),
        Vector2(l + chamfer, b),
        Vector2(l - 1.8, cy),
    ])
    _draw_bezel_shell(poly, fill_tint, border_tint, stroke_w)
    # Burnished-brass mechanical collar ribs & side rhombus lugs.
    var collar_tint := Color(PAL_IRON_MID, 0.45) if locked else Color(PAL_BRASS_GLINT if (active or selected) else PAL_BRASS, 0.70 + 0.18 * pulse)
    for notch_i in 5:
        var nx := lerpf(l + 24.0, r - 24.0, float(notch_i) / 4.0)
        draw_line(Vector2(nx, t - 1.6), Vector2(nx, t + 1.6), collar_tint, 1.0, false)
        draw_line(Vector2(nx, b - 1.6), Vector2(nx, b + 1.6), Color(collar_tint, 0.65), 0.9, false)
    _draw_diamond_filled(Vector2(l - 1.2, cy), 3.4, PAL_BRONZE_DARK if not locked else PAL_IRON_DARK)
    _draw_diamond_outline(Vector2(l - 1.2, cy), 3.6, accent if not locked else PAL_COLD_IRON)
    _draw_diamond_filled(Vector2(r + 1.2, cy), 3.4, PAL_BRONZE_DARK if not locked else PAL_IRON_DARK)
    _draw_diamond_outline(Vector2(r + 1.2, cy), 3.6, accent if not locked else PAL_COLD_IRON)


func _draw_bezel_combat_octagon(outer: Rect2, fill_tint: Color, border_tint: Color, accent: Color, stroke_w: float, active: bool, selected: bool, locked: bool, pulse: float) -> void:
    # Ruby-steel octagonal combat bezel.
    var l := outer.position.x
    var r := outer.end.x
    var t := outer.position.y
    var b := outer.end.y
    var cut := 8.5
    var poly := PackedVector2Array([
        Vector2(l + cut, t),
        Vector2(r - cut, t),
        Vector2(r, t + cut),
        Vector2(r, b - cut),
        Vector2(r - cut, b),
        Vector2(l + cut, b),
        Vector2(l, b - cut),
        Vector2(l, t + cut),
    ])
    _draw_bezel_shell(poly, fill_tint, border_tint, stroke_w)
    # Ruby-steel inner chamfer rail + ruby-crimson inlay stripes & forged steel corner studs.
    var inner_cut := cut + 1.4
    var inner_oct := PackedVector2Array([
        Vector2(l + inner_cut, t + 1.6),
        Vector2(r - inner_cut, t + 1.6),
        Vector2(r - 1.6, t + inner_cut),
        Vector2(r - 1.6, b - inner_cut),
        Vector2(r - inner_cut, b - 1.6),
        Vector2(l + inner_cut, b - 1.6),
        Vector2(l + 1.6, b - inner_cut),
        Vector2(l + 1.6, t + inner_cut),
        Vector2(l + inner_cut, t + 1.6),
    ])
    draw_polyline(inner_oct, Color(PAL_IRON_MID if locked else PAL_RUBY_STEEL, 0.55 if not locked else 0.32), 0.85, false)
    var ruby_tint := Color(PAL_IRON_MID, 0.40) if locked else Color(PAL_RUBY_GLINT if (active or selected) else PAL_RUBY_CORE, 0.80 + 0.16 * pulse)
    draw_line(Vector2(l + 1.5, t + cut + 0.5), Vector2(l + cut + 0.5, t + 1.5), ruby_tint, 1.5, false)
    draw_line(Vector2(r - cut - 0.5, t + 1.5), Vector2(r - 1.5, t + cut + 0.5), ruby_tint, 1.5, false)
    draw_line(Vector2(r - 1.5, b - cut - 0.5), Vector2(r - cut - 0.5, b - 1.5), ruby_tint, 1.5, false)
    draw_line(Vector2(l + cut + 0.5, b - 1.5), Vector2(l + 1.5, b - cut - 0.5), ruby_tint, 1.5, false)
    if not locked:
        _draw_rivet(Vector2(l + cut, t + 1.5), 1.35, active or selected)
        _draw_rivet(Vector2(r - cut, t + 1.5), 1.35, active or selected)
        _draw_rivet(Vector2(l + cut, b - 1.5), 1.35, active)
        _draw_rivet(Vector2(r - cut, b - 1.5), 1.35, active)
    if active and not locked:
        draw_line(Vector2(l + cut + 6.0, b - 1.2), Vector2(r - cut - 6.0, b - 1.2), accent, 1.1, false)


func _draw_bezel_travel_compass(outer: Rect2, fill_tint: Color, border_tint: Color, accent: Color, stroke_w: float, active: bool, selected: bool, locked: bool, pulse: float) -> void:
    # Amber-gold compass-star ring bezel.
    var l := outer.position.x
    var r := outer.end.x
    var t := outer.position.y
    var b := outer.end.y
    var cx := outer.get_center().x
    var cy := outer.get_center().y
    var cut := 6.0
    var poly := PackedVector2Array([
        Vector2(l + cut, t),
        Vector2(r - cut, t),
        Vector2(r, t + cut),
        Vector2(r, b - cut),
        Vector2(r - cut, b),
        Vector2(l + cut, b),
        Vector2(l, b - cut),
        Vector2(l, t + cut),
    ])
    _draw_bezel_shell(poly, fill_tint, border_tint, stroke_w)
    # Twin compass-ring arcs cradling left & right flanks + 4-point compass-star cardinal notches.
    var star_tint := Color(PAL_IRON_MID, 0.45) if locked else Color(PAL_AMBER_GLINT if (active or selected) else PAL_AMBER_GOLD, 0.78 + 0.18 * pulse)
    var arc_r := outer.size.y * 0.46
    draw_arc(Vector2(l + 4.0, cy), arc_r, PI * 0.62, PI * 1.38, 14, star_tint, 1.15, false)
    draw_arc(Vector2(r - 4.0, cy), arc_r, -PI * 0.38, PI * 0.38, 14, star_tint, 1.15, false)
    # Cardinal compass star ticks at N / S / W / E.
    draw_line(Vector2(cx, t - 2.6), Vector2(cx, t + 2.2), star_tint, 1.25, false)
    draw_line(Vector2(cx, b - 2.2), Vector2(cx, b + 2.6), star_tint, 1.25, false)
    draw_line(Vector2(l - 2.6, cy), Vector2(l + 2.4, cy), star_tint, 1.25, false)
    draw_line(Vector2(r - 2.4, cy), Vector2(r + 2.6, cy), star_tint, 1.25, false)
    if not locked:
        _draw_diamond_filled(Vector2(cx, t), 2.3 if (active or selected) else 1.7, accent)


func _draw_bezel_shell(poly: PackedVector2Array, fill_tint: Color, border_tint: Color, stroke_w: float) -> void:
    var shadow := PackedVector2Array()
    for pt in poly:
        shadow.append(pt + Vector2(1.0, 1.8))
    draw_colored_polygon(shadow, Color(PAL_INK, 0.56))
    draw_colored_polygon(poly, fill_tint)
    var closed := poly.duplicate()
    closed.append(poly[0])
    draw_polyline(closed, border_tint, stroke_w, false)


func _draw_mini_crest_hub(c: Vector2, r: float, active_seal: String, pulse: float) -> void:
    draw_circle(c + Vector2(1.0, 1.6), r + 1.5, Color(PAL_INK, 0.62))
    draw_circle(c, r, PAL_SLATE)
    var art: Variant = _loom_bag_art()
    var mandala_sheet: Texture2D = art.crest_mandalas_sheet() as Texture2D if art != null else null
    if mandala_sheet != null:
        var key: String = String(art.seal_to_mandala_key(active_seal))
        var src: Rect2 = art.MANDALA_RECTS[key] as Rect2
        var sz := r * 2.28
        var ratio := src.size.y / maxf(1.0, src.size.x)
        var lift := 1.0 + 0.08 * pulse
        art.draw_slice_centered(self, mandala_sheet, src, c, Vector2(sz, sz * ratio), Color(lift, lift, lift, 0.96))
        return
    if active_seal == "bell":
        draw_arc(c, r, 0.0, TAU, 28, PAL_BRASS, 1.4, false)
        draw_arc(c, r * 0.64, 0.0, TAU, 20, Color(PAL_BRASS_GLINT, 0.72), 0.9, false)
        for i in 6:
            var a := float(i) * (TAU / 6.0)
            draw_line(c + Vector2(cos(a), sin(a)) * (r * 0.64), c + Vector2(cos(a), sin(a)) * (r * 0.96), PAL_BRONZE_MID, 0.9, false)
        draw_circle(c + Vector2(0.0, 3.0), 2.4, PAL_BRASS_GLINT)
    elif active_seal == "salt":
        draw_arc(c, r, 0.0, TAU, 28, PAL_SALT_SILVER, 1.3, false)
        var hex := _regular_polygon(c, r * 0.74, 6, -PI * 0.5)
        var hex_c := hex.duplicate()
        hex_c.append(hex[0])
        draw_polyline(hex_c, PAL_SALT_IVORY, 1.05, false)
        draw_circle(c, 2.2, PAL_SALT_IVORY)
    else:
        draw_arc(c, r, 0.0, TAU, 28, PAL_COLD_IRON, 1.4, false)
        draw_arc(c, r * 0.62, 0.0, TAU, 20, Color(PAL_CRIMSON_SILK, 0.80 + 0.16 * pulse), 1.05, false)
        draw_line(c + Vector2(-r * 0.65, -r * 0.65), c + Vector2(r * 0.65, r * 0.65), PAL_BONE, 1.05, false)
        draw_line(c + Vector2(r * 0.65, -r * 0.65), c + Vector2(-r * 0.65, r * 0.65), PAL_BONE, 1.05, false)
        _draw_diamond_filled(c, 3.0, PAL_CRIMSON_SILK)


## ---------------------------------------------------------------------------
## 4. Overlay Layer: Forged Cold-Iron Padlock & Crossed Chains + Active Tab
## ---------------------------------------------------------------------------

func _draw_padlock_and_chains(rect: Rect2, selected: bool) -> void:
    if rect.size.x < 12.0 or rect.size.y < 12.0:
        return
    var pad := 2.0
    var tl := Vector2(rect.position.x + pad, rect.position.y + pad)
    var tr := Vector2(rect.end.x - pad, rect.position.y + pad)
    var bl := Vector2(rect.position.x + pad, rect.end.y - pad)
    var br := Vector2(rect.end.x - pad, rect.end.y - pad)
    # Crossed forged iron chains spanning the locked slot frame.
    _draw_iron_chain(tl, br, selected)
    _draw_iron_chain(bl, tr, selected)
    # Corner forged bolt shackles anchoring the chains.
    for anchor in [tl, tr, bl, br]:
        draw_circle(anchor, 2.5, PAL_IRON_DARK)
        draw_arc(anchor, 2.5, 0.0, TAU, 12, PAL_SILVER_EDGE if selected else PAL_COLD_IRON, 0.95, false)
    # Crisp forged cold-iron padlock badge anchored at the right shoulder clasp.
    var lock_c := Vector2(rect.end.x - 16.0, rect.get_center().y + 1.5)
    _draw_padlock_body(lock_c, 1.0, selected)


func _draw_iron_chain(a: Vector2, b: Vector2, selected: bool) -> void:
    var span := a.distance_to(b)
    if span < 8.0:
        return
    var art: Variant = _loom_bag_art()
    var socket_sheet: Texture2D = art.crest_sockets_sheet() as Texture2D if art != null else null
    if socket_sheet != null:
        draw_line(a + Vector2(0.7, 1.2), b + Vector2(0.7, 1.2), Color(PAL_INK, 0.45), 2.4, false)
        var chain_tint := Color(1.06, 1.04, 0.98, 0.88) if selected else Color(0.92, 0.94, 0.96, 0.72)
        art.draw_tiled_chain(self, socket_sheet, art.CHAIN_TILE_RECT as Rect2, a, b, 8.0, chain_tint)
        return
    var dir := (b - a) / span
    var perp := Vector2(-dir.y, dir.x)
    # Continuous dark backing cord + wrought-iron interlocking links (lean GLES3 batching).
    draw_line(a + Vector2(0.7, 1.2), b + Vector2(0.7, 1.2), Color(PAL_INK, 0.50), 2.4, false)
    var links := maxi(4, int(span / 16.0))
    for i in links:
        var t := (float(i) + 0.5) / float(links)
        var pt := a.lerp(b, t)
        # Keep links slightly subtler over the middle text band so wording stays legible.
        var edge_weight := clampf(absf(t - 0.5) * 2.0, 0.0, 1.0)
        var alpha := lerpf(0.56, 0.92, edge_weight)
        var hw := 5.0
        var hh := 2.2 if i % 2 == 0 else 1.2
        if i % 2 == 0:
            var link_pts := PackedVector2Array([
                pt - dir * hw,
                pt - perp * hh,
                pt + dir * hw,
                pt + perp * hh,
                pt - dir * hw,
            ])
            draw_polyline(link_pts, Color(PAL_COLD_IRON, alpha), 1.35, false)
            draw_line(pt - dir * 2.4 - perp * 1.4, pt + dir * 2.4 - perp * 1.4, Color(PAL_SILVER_EDGE if selected else PAL_COLD_IRON, alpha * 0.85), 1.0, false)
        else:
            draw_line(pt - dir * (hw * 0.85), pt + dir * (hw * 0.85), Color(PAL_COLD_IRON, alpha), 1.7, false)


func _draw_padlock_body(c: Vector2, scale_k: float, selected: bool) -> void:
    var art: Variant = _loom_bag_art()
    var socket_sheet: Texture2D = art.crest_sockets_sheet() as Texture2D if art != null else null
    if socket_sheet != null:
        var src: Rect2 = art.SOCKET_RECTS["padlock"] as Rect2
        var pw := 28.0 * scale_k
        var ph := pw * (src.size.y / maxf(1.0, src.size.x))
        draw_circle(c + Vector2(0.8, 1.2), pw * 0.36, Color(PAL_INK, 0.54))
        var tint := Color(1.08, 1.04, 0.96, 1.0) if selected else Color(0.98, 0.98, 1.0, 0.96)
        art.draw_slice_centered(self, socket_sheet, src, c, Vector2(pw, ph), tint)
        return
    var bw := 6.8 * scale_k
    var bh := 6.0 * scale_k
    var shackle_r := 4.2 * scale_k
    var shackle_c := c + Vector2(0.0, -bh - 1.2 * scale_k)
    # Drop shadow.
    draw_rect(Rect2(c - Vector2(bw - 1.0, bh - 1.2), Vector2(bw * 2.0, bh * 2.0)), Color(PAL_INK, 0.72))
    # Forged U-shaped iron shackle arch.
    draw_arc(shackle_c, shackle_r, PI, TAU, 16, PAL_INK, 3.2 * scale_k, false)
    draw_arc(shackle_c, shackle_r, PI, TAU, 16, PAL_SILVER_EDGE if selected else PAL_COLD_IRON, 1.8 * scale_k, false)
    draw_line(shackle_c + Vector2(-shackle_r, 0.0), c + Vector2(-shackle_r, -bh + 0.5), PAL_COLD_IRON, 1.8 * scale_k, false)
    draw_line(shackle_c + Vector2(shackle_r, 0.0), c + Vector2(shackle_r, -bh + 0.5), PAL_COLD_IRON, 1.8 * scale_k, false)
    # Beveled cold-iron shield padlock housing.
    var body := PackedVector2Array([
        c + Vector2(-bw, -bh),
        c + Vector2(bw, -bh),
        c + Vector2(bw, bh * 0.65),
        c + Vector2(bw * 0.62, bh),
        c + Vector2(-bw * 0.62, bh),
        c + Vector2(-bw, bh * 0.65),
    ])
    draw_colored_polygon(body, PAL_IRON_DARK)
    var inner := PackedVector2Array([
        c + Vector2(-bw * 0.78, -bh * 0.76),
        c + Vector2(bw * 0.78, -bh * 0.76),
        c + Vector2(bw * 0.78, bh * 0.52),
        c + Vector2(bw * 0.48, bh * 0.78),
        c + Vector2(-bw * 0.48, bh * 0.78),
        c + Vector2(-bw * 0.78, bh * 0.52),
    ])
    draw_colored_polygon(inner, PAL_SLATE)
    var closed := body.duplicate()
    closed.append(body[0])
    draw_polyline(closed, PAL_BONE if selected else PAL_SILVER_EDGE, 1.25 * scale_k, false)
    # Dark engraved keyhole bore + ward slot.
    draw_circle(c + Vector2(0.0, -1.2 * scale_k), 1.9 * scale_k, PAL_INK)
    var ward := PackedVector2Array([
        c + Vector2(-1.0 * scale_k, -0.4 * scale_k),
        c + Vector2(1.0 * scale_k, -0.4 * scale_k),
        c + Vector2(1.5 * scale_k, 3.3 * scale_k),
        c + Vector2(-1.5 * scale_k, 3.3 * scale_k),
    ])
    draw_colored_polygon(ward, PAL_INK)
    draw_arc(c + Vector2(0.0, -1.2 * scale_k), 2.1 * scale_k, 0.0, TAU, 12, Color(PAL_COLD_IRON, 0.65), 0.7 * scale_k, false)


func _draw_micro_padlock(pos: Vector2) -> void:
    if _socket_sheet() != null:
        _draw_padlock_body(pos + Vector2(0.0, 1.0), 0.72, false)
        return
    # Crossed micro iron bars + miniature forged padlock over locked orbital node.
    draw_line(pos + Vector2(-6.5, -6.5), pos + Vector2(6.5, 6.5), Color(PAL_COLD_IRON, 0.85), 1.2, false)
    draw_line(pos + Vector2(6.5, -6.5), pos + Vector2(-6.5, 6.5), Color(PAL_COLD_IRON, 0.85), 1.2, false)
    _draw_padlock_body(pos + Vector2(0.0, 2.0), 0.62, false)


func _draw_equipped_bezel_glints(entry: Dictionary, pulse: float) -> void:
    var rect: Rect2 = entry.get("rect", Rect2())
    var fam := String(entry.get("family", "thread_skill"))
    var accent := _family_accent(fam, true)
    var cx := rect.get_center().x
    var gl_r := 2.4 + 0.6 * pulse
    _draw_diamond_filled(Vector2(cx, rect.position.y - 1.5), gl_r, accent)
    _draw_diamond_filled(Vector2(cx, rect.position.y - 1.5), gl_r * 0.45, PAL_BONE)


func _draw_active_tab_indicator(tab_rect: Rect2, pulse: float) -> void:
    # Forged bone-needle & crimson-knot active tab indicator along the tab's base rail.
    var y := tab_rect.end.y - 1.5
    var left_x := tab_rect.position.x + 12.0
    var right_x := tab_rect.end.x - 12.0
    var mid_x := tab_rect.get_center().x
    if right_x - left_x < 24.0:
        return
    # Tapered horizontal bone-needle shaft (eye on left, sharp silver-edged needle tip on right).
    var shaft := PackedVector2Array([
        Vector2(left_x + 4.0, y - 1.4),
        Vector2(right_x - 10.0, y - 1.0),
        Vector2(right_x + 3.0, y),
        Vector2(right_x - 10.0, y + 1.0),
        Vector2(left_x + 4.0, y + 1.4),
    ])
    var shadow := PackedVector2Array()
    for pt in shaft:
        shadow.append(pt + Vector2(0.5, 1.4))
    draw_colored_polygon(shadow, Color(PAL_INK, 0.68))
    draw_colored_polygon(shaft, PAL_BONE)
    draw_line(Vector2(left_x + 5.0, y - 0.8), Vector2(right_x + 1.5, y), PAL_SILVER_EDGE, 0.75, false)
    draw_line(Vector2(left_x + 5.0, y + 1.0), Vector2(right_x - 10.0, y + 0.8), PAL_BONE_SHADE, 0.7, false)
    # Forged needle eye at left end of the bone-needle.
    var eye_c := Vector2(left_x + 2.0, y)
    draw_circle(eye_c, 3.0, PAL_IRON_DARK)
    draw_arc(eye_c, 3.0, 0.0, TAU, 14, PAL_BONE, 1.05, false)
    draw_circle(eye_c, 1.2, PAL_INK)
    # Crimson silk tail threads issuing from the needle eye and central knot.
    var left_tail := PackedVector2Array([
        eye_c,
        Vector2(left_x - 5.5, y - 1.8),
        Vector2(left_x - 10.0, y + 1.4),
    ])
    draw_polyline(left_tail, PAL_CRIMSON_SHADOW, 2.0, false)
    draw_polyline(left_tail, PAL_CRIMSON_SILK, 1.0, false)
    var knot_c := Vector2(mid_x, y)
    var knot_left := PackedVector2Array([
        knot_c + Vector2(-4.0, 0.5),
        knot_c + Vector2(-13.0, 3.6),
        knot_c + Vector2(-21.0, 2.2),
    ])
    var knot_right := PackedVector2Array([
        knot_c + Vector2(4.0, 0.5),
        knot_c + Vector2(13.0, 3.6),
        knot_c + Vector2(21.0, 2.2),
    ])
    draw_polyline(knot_left, PAL_CRIMSON_SHADOW, 2.1, false)
    draw_polyline(knot_left, PAL_CRIMSON_SILK, 1.1, false)
    draw_polyline(knot_right, PAL_CRIMSON_SHADOW, 2.1, false)
    draw_polyline(knot_right, PAL_CRIMSON_SILK, 1.1, false)
    # Central layered crimson silk knot medallion.
    var kr := 5.2 + 0.9 * pulse
    _draw_diamond_filled(knot_c + Vector2(0.5, 1.2), kr + 0.6, Color(PAL_INK, 0.65))
    _draw_diamond_filled(knot_c, kr, PAL_CRIMSON_SHADOW)
    _draw_diamond_filled(knot_c, kr * 0.78, PAL_CRIMSON_SILK)
    _draw_diamond_outline(knot_c, kr, PAL_SILK_GLINT)
    _draw_diamond_filled(knot_c, 1.8, PAL_BONE)


## ---------------------------------------------------------------------------
## Shared Vector Geometry & Palette Helpers
## ---------------------------------------------------------------------------

func _family_accent(family_id: String, lit: bool) -> Color:
    match family_id:
        "tool":
            return PAL_BRASS_GLINT if lit else PAL_BRASS
        "combat_accessory":
            return PAL_RUBY_GLINT if lit else PAL_RUBY_CORE
        "travel_accessory":
            return PAL_AMBER_GLINT if lit else PAL_AMBER_GOLD
        _:
            return PAL_CRIMSON_SILK if lit else PAL_COLD_IRON


func _family_dark(family_id: String) -> Color:
    match family_id:
        "tool":
            return PAL_BRONZE_DARK
        "combat_accessory":
            return PAL_RUBY_DARK
        "travel_accessory":
            return PAL_AMBER_DARK
        _:
            return PAL_CRIMSON_SHADOW


func _regular_polygon(c: Vector2, r: float, sides: int, angle_offset: float) -> PackedVector2Array:
    var pts := PackedVector2Array()
    for i in sides:
        var a := angle_offset + float(i) * (TAU / float(sides))
        pts.append(c + Vector2(cos(a), sin(a)) * r)
    return pts


func _draw_diamond_outline(c: Vector2, r: float, tint: Color) -> void:
    draw_polyline(PackedVector2Array([
        c + Vector2(0.0, -r),
        c + Vector2(r * 0.70, 0.0),
        c + Vector2(0.0, r),
        c + Vector2(-r * 0.70, 0.0),
        c + Vector2(0.0, -r),
    ]), tint, 1.0, false)


func _draw_diamond_filled(c: Vector2, r: float, tint: Color) -> void:
    draw_colored_polygon(PackedVector2Array([
        c + Vector2(0.0, -r),
        c + Vector2(r * 0.70, 0.0),
        c + Vector2(0.0, r),
        c + Vector2(-r * 0.70, 0.0),
    ]), tint)


func _draw_rivet(c: Vector2, r: float, lit: bool) -> void:
    draw_circle(c + Vector2(0.4, 0.6), r + 0.35, Color(PAL_INK, 0.65))
    draw_circle(c, r, PAL_BRASS if lit else PAL_COLD_IRON)
    draw_circle(c - Vector2(r * 0.30, r * 0.30), maxf(0.55, r * 0.42), PAL_BONE if lit else PAL_SILVER_EDGE)
