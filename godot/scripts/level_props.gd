extends RefCounted
const SHRINE_PRESENTATION := preload("res://scripts/shrine_presentation.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const POGO_BELL := preload("res://scripts/pogo_bell.gd")
## Builders for placed world props: collectibles, levers, boss doors, chapter exits, save points and NPCs.
## Moved out of main_level.gd unchanged in behaviour; the level keeps one-line
## methods of the same names, so callers and validations are unaffected.
const ORIGINAL_ART := preload("res://scripts/hand_drawn_assets.gd")
const WORLD_STATE_SCRIPT := preload("res://scripts/world_state.gd")
const DECORATIVE_MOTION := preload("res://scripts/decorative_motion.gd")
const PHYSICAL_SHORTCUT_GATE := preload("res://scripts/physical_shortcut_gate.gd")
const INK_ART := preload("res://scripts/world_structural_ink_art.gd")
const RELIQUARY_ART := preload("res://scripts/world_silk_cocoon_and_relics.gd")


static func _theme_id_for_level(level: Node) -> String:
    if level != null and is_instance_valid(level):
        if level.has_method("_art_theme_id"):
            var themed := String(level.call("_art_theme_id"))
            if not themed.is_empty():
                return themed
        var cfg: Variant = level.get("config")
        if cfg is Dictionary:
            var cfg_id := String(cfg.get("id", ""))
            if not cfg_id.is_empty():
                return cfg_id
    return "moss_bell_court"


class ChapterBossGateVisual extends Node2D:
    var theme_id := "moss_bell_court"
    var is_exit := false
    var is_ending := false
    var motion := DECORATIVE_MOTION.new()

    func configure(theme_value: String, exit_mode: bool = false, ending_mode: bool = false) -> void:
        theme_id = theme_value if not theme_value.is_empty() else "moss_bell_court"
        is_exit = exit_mode
        is_ending = ending_mode
        queue_redraw()

    func _canonical_theme() -> String:
        var low := theme_id.to_lower()
        if low.contains("rain") or low.contains("ch02"):
            return "rain"
        if low.contains("salt") or low.contains("ch03"):
            return "salt"
        if low.contains("greenhouse") or low.contains("string") or low.contains("ch04"):
            return "greenhouse"
        if low.contains("obsidian") or low.contains("pilgrim") or low.contains("ch05"):
            return "obsidian"
        if low.contains("crown") or low.contains("ch06"):
            return "crown"
        return "moss"

    func _palette() -> Dictionary:
        match _canonical_theme():
            "rain":
                return {
                    "stone": Color("#212730"),
                    "stone_hi": Color("#3b4754"),
                    "iron": Color("#171c22"),
                    "bar_hi": Color("#546575"),
                    "crest": Color("#d6874a"),
                    "accent": Color("#6ea4ba"),
                    "void": Color("#0e1318"),
                }
            "salt":
                return {
                    "stone": Color("#2f3138"),
                    "stone_hi": Color("#6e727c"),
                    "iron": Color("#1d2026"),
                    "bar_hi": Color("#9ca1ab"),
                    "crest": Color("#e6dec7"),
                    "accent": Color("#d4b46f"),
                    "void": Color("#14161c"),
                }
            "greenhouse":
                return {
                    "stone": Color("#252b22"),
                    "stone_hi": Color("#4c563e"),
                    "iron": Color("#191f17"),
                    "bar_hi": Color("#75845d"),
                    "crest": Color("#d9c26b"),
                    "accent": Color("#8db172"),
                    "void": Color("#10140f"),
                }
            "obsidian":
                return {
                    "stone": Color("#1f1a24"),
                    "stone_hi": Color("#3e3345"),
                    "iron": Color("#141018"),
                    "bar_hi": Color("#67536e"),
                    "crest": Color("#cc584d"),
                    "accent": Color("#dca86e"),
                    "void": Color("#0c0910"),
                }
            "crown":
                return {
                    "stone": Color("#241d28"),
                    "stone_hi": Color("#524457"),
                    "iron": Color("#16111a"),
                    "bar_hi": Color("#8b768f"),
                    "crest": Color("#ebd090"),
                    "accent": Color("#cc485a"),
                    "void": Color("#0e0a12"),
                }
            _:
                return {
                    "stone": Color("#232c25"),
                    "stone_hi": Color("#3d4d40"),
                    "iron": Color("#161d18"),
                    "bar_hi": Color("#627865"),
                    "crest": Color("#caa965"),
                    "accent": Color("#77a885"),
                    "void": Color("#0d130f"),
                }

    var _static_settled := false

    func _process(delta: float) -> void:
        if not DECORATIVE_MOTION.enabled:
            if not _static_settled:
                _static_settled = true
                queue_redraw()
            return
        _static_settled = false
        if motion.step(self, delta):
            queue_redraw()

    func _draw() -> void:
        var pal := _palette()
        var stone: Color = pal.stone
        var stone_hi: Color = pal.stone_hi
        var iron: Color = pal.iron
        var bar_hi: Color = pal.bar_hi
        var crest: Color = pal.crest
        var accent: Color = pal.accent
        var void_col: Color = pal.void
        var shimmer := 0.55 if not DECORATIVE_MOTION.enabled else 0.55 + 0.25 * sin(motion.elapsed * 2.1)

        var w := 46.0 if not is_exit else 42.0
        var top_y := -86.0 if not is_exit else -78.0
        var bot_y := 64.0 if not is_exit else 58.0

        # Outer gothic arch masonry frame
        var outer_arch := PackedVector2Array([
            Vector2(-w - 8.0, bot_y),
            Vector2(-w - 6.0, top_y + 34.0),
            Vector2(-w * 0.62, top_y + 6.0),
            Vector2(0.0, top_y - 10.0),
            Vector2(w * 0.62, top_y + 6.0),
            Vector2(w + 6.0, top_y + 34.0),
            Vector2(w + 8.0, bot_y),
        ])
        draw_colored_polygon(outer_arch, stone)
        draw_polyline(outer_arch, stone_hi, 2.5, true)

        # Recessed portal opening
        var inner_arch := PackedVector2Array([
            Vector2(-w + 8.0, bot_y),
            Vector2(-w + 8.0, top_y + 40.0),
            Vector2(-w * 0.45, top_y + 18.0),
            Vector2(0.0, top_y + 6.0),
            Vector2(w * 0.45, top_y + 18.0),
            Vector2(w - 8.0, top_y + 40.0),
            Vector2(w - 8.0, bot_y),
        ])
        var interior := void_col
        if is_exit:
            var portal_tint := Color(0.24, 0.64, 0.60, 0.52) if not is_ending else Color(0.68, 0.34, 0.58, 0.56)
            interior = void_col.lerp(portal_tint, 0.45 + 0.15 * shimmer)
        draw_colored_polygon(inner_arch, interior)

        # Side pilasters & carved stone base plinths
        for side: float in [-1.0, 1.0]:
            var px: float = side * (w - 2.0)
            draw_rect(Rect2(px - 7.0, top_y + 32.0, 14.0, bot_y - (top_y + 32.0)), stone.lerp(stone_hi, 0.25))
            draw_rect(Rect2(px - 10.0, bot_y - 14.0, 20.0, 14.0), stone_hi)
            draw_line(Vector2(px - side * 4.0, top_y + 38.0), Vector2(px - side * 4.0, bot_y - 14.0), stone_hi, 1.5)

        if not is_exit:
            # Multi-bar wrought iron portcullis grate (sealed boss gate)
            var bar_xs: Array[float] = [-28.0, -14.0, 0.0, 14.0, 28.0]
            for bx: float in bar_xs:
                var top_clip: float = top_y + 10.0 + absf(bx) * 0.72
                draw_line(Vector2(bx, top_clip), Vector2(bx, bot_y - 2.0), iron, 5.5)
                draw_line(Vector2(bx - 1.2, top_clip + 2.0), Vector2(bx - 1.2, bot_y - 4.0), bar_hi, 1.4)
            # Horizontal forged cross-straps with rivets
            for hy: float in [top_y + 52.0, -4.0, 32.0]:
                draw_rect(Rect2(-w + 8.0, hy - 4.0, (w - 8.0) * 2.0, 8.0), iron)
                draw_line(Vector2(-w + 9.0, hy - 3.0), Vector2(w - 9.0, hy - 3.0), bar_hi, 1.4)
                for rx: float in bar_xs:
                    draw_circle(Vector2(rx, hy), 2.2, crest.lerp(bar_hi, 0.35))
            # Subtle inner rune glow along the center seal seam
            var seam_col := Color(accent.r, accent.g, accent.b, 0.32 * shimmer)
            draw_line(Vector2(0.0, top_y + 24.0), Vector2(0.0, bot_y - 10.0), seam_col, 3.0)
        else:
            # Open parted iron shutters flanking a clear threshold
            for side: float in [-1.0, 1.0]:
                var sx: float = side * (w - 13.0)
                draw_rect(Rect2(sx - 5.0, top_y + 42.0, 10.0, bot_y - (top_y + 42.0)), iron)
                draw_line(Vector2(sx, top_y + 44.0), Vector2(sx, bot_y - 4.0), bar_hi, 1.5)
            # Threshold light ribbon
            var beam := Color(0.45, 0.96, 0.88, 0.30 * shimmer) if not is_ending else Color(0.96, 0.62, 0.88, 0.34 * shimmer)
            draw_colored_polygon(PackedVector2Array([
                Vector2(-18.0, bot_y), Vector2(-10.0, top_y + 26.0),
                Vector2(10.0, top_y + 26.0), Vector2(18.0, bot_y)
            ]), beam)

        # Carved chapter crest medallion on upper lintel
        var cy := top_y + 28.0
        var med_bg := iron.lerp(stone, 0.45)
        draw_circle(Vector2(0.0, cy), 17.0, med_bg)
        draw_arc(Vector2(0.0, cy), 17.0, 0.0, TAU, 24, crest, 2.2, true)
        var crest_glow := Color(crest.r, crest.g, crest.b, 0.88)
        match _canonical_theme():
            "rain":
                # Sunken hammer / anvil silhouette
                draw_rect(Rect2(-9.0, cy - 8.0, 18.0, 6.0), crest_glow)
                draw_line(Vector2(0.0, cy - 2.0), Vector2(0.0, cy + 10.0), crest_glow, 3.0)
                draw_line(Vector2(-8.0, cy + 8.0), Vector2(8.0, cy + 8.0), accent, 2.0)
            "salt":
                # Saltwhite crystalline ledger diamond
                draw_polyline(PackedVector2Array([
                    Vector2(0.0, cy - 11.0), Vector2(10.0, cy), Vector2(0.0, cy + 11.0), Vector2(-10.0, cy), Vector2(0.0, cy - 11.0)
                ]), crest_glow, 2.2, true)
                draw_line(Vector2(0.0, cy - 7.0), Vector2(0.0, cy + 7.0), accent, 1.8)
            "greenhouse":
                # Broken harp strings & conservatory vine arc
                for sx: float in [-6.0, 0.0, 6.0]:
                    if is_zero_approx(sx):
                        draw_line(Vector2(sx, cy - 9.0), Vector2(sx, cy - 2.0), crest_glow, 1.8)
                        draw_line(Vector2(sx, cy + 3.0), Vector2(sx, cy + 9.0), crest_glow, 1.8)
                    else:
                        draw_line(Vector2(sx, cy - 9.0), Vector2(sx, cy + 9.0), crest_glow, 1.6)
                draw_arc(Vector2(0.0, cy), 11.0, PI * 0.15, PI * 0.85, 12, accent, 2.0, true)
            "obsidian":
                # Pilgrim banner & ember diamond
                draw_colored_polygon(PackedVector2Array([
                    Vector2(-7.0, cy - 9.0), Vector2(7.0, cy - 9.0), Vector2(7.0, cy + 6.0),
                    Vector2(0.0, cy + 1.0), Vector2(-7.0, cy + 6.0)
                ]), crest_glow)
                draw_circle(Vector2(0.0, cy - 3.0), 2.5, accent)
            "crown":
                # Three-pronged silent crown & crimson loop
                draw_polyline(PackedVector2Array([
                    Vector2(-9.0, cy + 6.0), Vector2(-10.0, cy - 4.0), Vector2(-4.0, cy + 1.0),
                    Vector2(0.0, cy - 9.0), Vector2(4.0, cy + 1.0), Vector2(10.0, cy - 4.0),
                    Vector2(9.0, cy + 6.0), Vector2(-9.0, cy + 6.0)
                ]), crest_glow, 2.2, true)
                draw_arc(Vector2(0.0, cy + 6.0), 4.0, 0.0, TAU, 12, accent, 1.8, true)
            _:
                # Moss Bell split-bell emblem
                draw_colored_polygon(PackedVector2Array([
                    Vector2(-4.0, cy - 9.0), Vector2(4.0, cy - 9.0),
                    Vector2(9.0, cy + 6.0), Vector2(-9.0, cy + 6.0)
                ]), crest_glow)
                draw_line(Vector2(0.0, cy + 6.0), Vector2(0.0, cy + 10.5), accent, 2.2)

        # Threshold step stone
        draw_rect(Rect2(-w - 10.0, bot_y - 4.0, (w + 10.0) * 2.0, 8.0), stone_hi)
        INK_ART.draw_boss_gate_ink_details(self, _canonical_theme(), is_exit, is_ending, w, top_y, bot_y, shimmer, pal)


class ChapterExitGlow extends Line2D:
    var motion := DECORATIVE_MOTION.new()

    func _ready() -> void:
        scale = Vector2.ONE
        modulate.a = 0.78

    func _process(delta: float) -> void:
        if not DECORATIVE_MOTION.enabled:
            if scale != Vector2.ONE or not is_equal_approx(modulate.a, 0.78):
                scale = Vector2.ONE
                modulate.a = 0.78
            return
        if not motion.step(self, delta):
            return
        var wave := sin(motion.elapsed * 2.2)
        var s := 1.04 + 0.08 * wave
        scale = Vector2(s, s)
        modulate.a = 0.71 + 0.29 * cos(motion.elapsed * 2.2)

static func collectible(level: Node, data: Dictionary) -> void:
    if level.world_mode and bool(level.world_collected_ids.get(String(data.get("id", "")), false)):
        return
    var area := Area2D.new()
    area.name = String(data.get("id", "collectible"))
    area.position = level._vec2(data.get("position", [0, 0]))
    var collectible_kind := String(data.get("kind", "bell_key"))
    var item_id := String(data.get("item_id", collectible_kind))
    area.set_meta("message", String(data.get("label", "取得钟钥。")))
    area.set_meta("kind", collectible_kind)
    area.set_meta("item_id", item_id)
    var amount_value: Variant=data.get("amount",1)
    area.set_meta("amount",int(amount_value) if WORLD_STATE_SCRIPT._whole(amount_value) else 0)
    area.set_meta("ability_name", String(data.get("ability_name", data.get("label", ""))))
    area.set_meta("object_id", "collectible/" + area.name)
    var prerequisite := String(data.get("requires_pickup", ""))
    if level.world_mode and not prerequisite.is_empty() and not level.world_collected_ids.get(prerequisite, false):
        area.visible = false
        area.monitoring = false

    var shape := CollisionShape2D.new()
    var circle := CircleShape2D.new()
    circle.radius = 18
    shape.shape = circle
    area.add_child(shape)

    var sprite := Sprite2D.new()
    sprite.texture = ORIGINAL_ART.item(item_id)
    if sprite.texture != null:
        sprite.scale=Vector2.ONE*(32.0/maxf(sprite.texture.get_width(),sprite.texture.get_height()))
    area.add_child(sprite)
    RELIQUARY_ART.attach_reliquary_visual(area, sprite, collectible_kind, item_id, _theme_id_for_level(level))
    area.set_meta("manual_pickup",collectible_kind=="item" and level._is_story_key_item(item_id))
    if bool(area.get_meta("manual_pickup")):
        area.add_to_group("interactable")
        area.set_meta("interaction_label","收取 · "+level._item_display_name(item_id))
    else:
        area.body_entered.connect(level._on_collectible_body_entered.bind(area))
    LEVEL_HOST.region_parent(level).add_child(area)
    if level.world_mode:
        var instance_id:=area.get_instance_id()
        level.world_pickup_leases[instance_id]={"node":weakref(area),"id":String(area.name),"region":String(level.config.get("id","")),
            "kind":collectible_kind,"item":item_id,"amount":data.get("amount",1),"point":area.position,"requires_pickup":prerequisite,
            "ability_name":String(data.get("ability_name",data.get("label",""))),"message":String(data.get("label","已拾取。"))}
        area.tree_exiting.connect(level._forget_world_pickup.bind(instance_id))
    if level.metsys_bridge != null:
        var room: Dictionary = level._room_for_position(area.global_position)
        level.metsys_bridge.register_object(area, String(area.get_meta("object_id")), String(room.get("id", "")))


## The wheel controller remains the authored lever; its clutch makes the
## real persisted shortcut readable without a toast, key legend or sound.
class WaterwheelControl extends Node2D:
    const MOTION := preload("res://scripts/decorative_motion.gd")
    const DURATION := 0.24
    const IRON := Color("#172326")
    const BRONZE := Color("#927b55")
    const EDGE := Color("#d1b47b")
    const SHADOW := Color("#403f34")
    const OPEN_INK := Color("#bce0c4")
    var engaged := false
    var travel := 0.0
    var clock := MOTION.new()

    func _ready() -> void:
        set_process(false)

    func set_engaged(value: bool, animate: bool = false) -> void:
        if value == engaged and (animate or travel == (1.0 if value else 0.0)):
            return
        engaged = value
        if engaged and animate and clock.active(self):
            set_process(true)
        else:
            travel = 1.0 if engaged else 0.0
            set_process(false)
        queue_redraw()

    func _process(delta: float) -> void:
        if not clock.active(self):
            travel = 1.0
            set_process(false)
        else:
            travel = move_toward(travel, 1.0, delta / DURATION)
            if travel == 1.0:
                set_process(false)
        queue_redraw()

    func _draw() -> void:
        var hub := Vector2(49, -48)
        # Short copper return and feet make the dial part of the lever,
        # rather than another proximity prompt.
        var return_pipe := PackedVector2Array([Vector2(14, 25), Vector2(49, 25), hub])
        draw_polyline(return_pipe, IRON, 13.0, true)
        draw_polyline(return_pipe, BRONZE, 6.0, true)
        draw_line(Vector2(30, 35), Vector2(67, 35), IRON, 7.0, true)
        draw_line(Vector2(33, 34), Vector2(64, 34), BRONZE, 2.0, true)
        draw_circle(hub, 32.0, IRON, true, -1.0, true)
        draw_arc(hub, 29.0, 0.0, TAU, 48, BRONZE, 2.2, true)
        draw_arc(hub, 24.0, 0.0, TAU, 40, SHADOW, 2.0, true)
        draw_arc(hub + Vector2(0, 1), 27.0, -2.72, -0.78, 16, EDGE, 1.2, true)
        draw_arc(hub + Vector2(1, 0), 27.0, 0.15, 2.16, 16, SHADOW, 2.0, true)
        for index in 8:
            var spoke := Vector2.RIGHT.rotated(TAU * index / 8.0)
            draw_line(hub + spoke * 30.0, hub + spoke * 35.0, BRONZE, 4.0, true)
            draw_line(hub + spoke * 31.0, hub + spoke * 34.0, SHADOW, 1.0, true)
        for bolt in [Vector2(-18, -18), Vector2(18, -18), Vector2(-18, 18), Vector2(18, 18)]:
            draw_circle(hub + bolt, 2.0, EDGE, true, -1.0, true)
        # Upright stop vs. horizontal passage: different silhouettes even
        # in greyscale. The momentary quarter-turn never gates the route.
        var shaft := Vector2.DOWN.rotated(smoothstep(0.0, 1.0, travel) * PI * 0.5)
        var ink := OPEN_INK if engaged else EDGE
        draw_line(hub - shaft * 19.0, hub + shaft * 19.0, SHADOW, 10.0, true)
        draw_line(hub - shaft * 18.0, hub + shaft * 18.0, ink, 5.0, true)
        if engaged:
            draw_polyline(PackedVector2Array([hub + Vector2(10, -8), hub + Vector2(19, 0), hub + Vector2(10, 8)]), OPEN_INK, 3.0, true)
        else:
            draw_line(hub + Vector2(-10, -12), hub + Vector2(10, -12), EDGE, 4.0, true)
            draw_line(hub + Vector2(-10, 12), hub + Vector2(10, 12), EDGE, 4.0, true)


static func make_lever(level: Node, data: Dictionary) -> Area2D:
    var area := Area2D.new()
    area.name = String(data.get("id", "shortcut_lever"))
    area.position = level._vec2(data.get("position", [0, 0]))
    area.set_meta("kind", "lever")
    area.set_meta("label", String(data.get("label", "守门者通路机关" if level._combat_progression_enabled() else "捷径拉杆")))
    area.set_meta("object_id", "interactable/" + area.name)
    area.set_meta("requires_keys", int(data.get("requires_keys", level.max_bells)))
    area.set_meta("shortcut_id", String(data.get("shortcut_id", "")))
    area.set_meta("opens_connection", data.get("opens_connection", {}))
    area.set_meta("lever_data", data.duplicate(true))

    var shape := CollisionShape2D.new()
    var rectangle := RectangleShape2D.new()
    rectangle.size = Vector2(50, 72)
    shape.shape = rectangle
    area.add_child(shape)

    var sprite := Sprite2D.new()
    sprite.texture = load(level.SPRITES["lever"])
    sprite.scale = Vector2(0.52, 0.52)
    sprite.name="LeverSprite"
    level._apply_original_prop(sprite,"lever_closed",83)
    area.add_child(sprite)
    if level.world_mode and String(level.config.get("id", "")) == "demo_ch02_rain_foundry_canal" and area.name == &"waterwheel_shortcut_lever":
        var clutch := WaterwheelControl.new()
        clutch.name = "WaterwheelControl"
        clutch.z_index = 2
        area.add_child(clutch)
    PHYSICAL_SHORTCUT_GATE.attach_to_lever_prefab(level, area, data)
    return area


static func lever(level: Node, data: Dictionary) -> void:
    var opened: bool = level._is_shortcut_open(String(data.get("shortcut_id", "")))
    if data.has("gate_rect"):
        PHYSICAL_SHORTCUT_GATE.bind_lever_in_region(level, null, data, opened)
    if level.world_mode and level.world_gameplay_residency != null and level.world_gameplay_residency.should_defer("lever", data, level):
        return
    var area: Area2D = level._take_gameplay_prefab("lever", data)
    if area == null: area = level._make_lever(data)
    area.set_meta("requires_keys", int(data.get("requires_keys", level.max_bells)))
    area.set_meta("label", String(data.get("label", "守门者通路机关" if level._combat_progression_enabled() else "捷径拉杆")))
    area.set_meta("lever_data", data.duplicate(true))
    var lever_sprite = area.get_node_or_null("LeverSprite") as Sprite2D
    if lever_sprite != null and opened:
        level._apply_original_prop(lever_sprite, "lever_open", 52)
    var clutch := area.get_node_or_null("WaterwheelControl") as WaterwheelControl
    if clutch != null:
        clutch.set_engaged(opened)
    level._add_wayfinding(area)
    area.body_entered.connect(level._on_interactable_entered.bind(area))
    area.body_exited.connect(level._on_interactable_exited.bind(area))
    LEVEL_HOST.region_parent(level).add_child(area)
    PHYSICAL_SHORTCUT_GATE.bind_lever_in_region(level, area, data, opened)
    if level.world_mode and level.world_gameplay_residency != null:
        level.world_gameplay_residency.adopt("lever", String(data.get("id", "")), area)
    if level.metsys_bridge != null:
        var room: Dictionary = level._room_for_position(area.global_position)
        level.metsys_bridge.register_object(area, String(area.get_meta("object_id")), String(room.get("id", "")))


static func make_boss_door(level: Node, data: Dictionary) -> Area2D:
    var area := Area2D.new()
    area.name = String(data.get("id", "boss_gate"))
    area.position = level._vec2(data.get("position", [0, 0]))
    area.set_meta("kind", "boss_gate")
    area.set_meta("label", "踏入钟门")
    area.set_meta("object_id", "interactable/" + area.name)

    var shape := CollisionShape2D.new()
    var rectangle := RectangleShape2D.new()
    rectangle.size = Vector2(96, 126)
    shape.shape = rectangle
    area.add_child(shape)

    var visual := ChapterBossGateVisual.new()
    visual.name = "BossGateVisual"
    visual.configure(_theme_id_for_level(level), false, false)
    # Door art sits behind both the idle body (0) and far running foot (-10).
    visual.z_index = -12
    area.add_child(visual)
    area.set_meta("boss_gate_visual_theme", visual.theme_id)
    return area


static func boss_door(level: Node, data: Dictionary) -> void:
    var area: Area2D = level._take_gameplay_prefab("boss_gate", data)
    if area == null: area = level._make_boss_door(data)
    var visual := area.get_node_or_null("BossGateVisual") as ChapterBossGateVisual
    if visual != null:
        visual.configure(_theme_id_for_level(level), false, false)
        area.set_meta("boss_gate_visual_theme", visual.theme_id)
    level._add_wayfinding(area)
    area.body_entered.connect(level._on_interactable_entered.bind(area))
    area.body_exited.connect(level._on_interactable_exited.bind(area))
    LEVEL_HOST.region_parent(level).add_child(area)
    if level.metsys_bridge != null:
        var room: Dictionary = level._room_for_position(area.global_position)
        level.metsys_bridge.register_object(area, String(area.get_meta("object_id")), String(room.get("id", "")))


static func chapter_exit(level: Node, data: Dictionary) -> void:
    var area := Area2D.new()
    area.name = String(data.get("id", "chapter_exit"))
    area.position = level._vec2(data.get("position", [0, 0]))
    var kind := String(data.get("kind", "chapter_exit"))
    area.set_meta("kind", kind)
    area.set_meta("label", String(data.get("label", "区域出口")))
    area.set_meta("object_id", "interactable/" + area.name)
    area.set_meta("next_runtime_config_id", String(data.get("next_runtime_config_id", "")))
    area.set_meta("next_config_path", String(data.get("next_config_path", "")))
    area.set_meta("requires_demo_complete", bool(data.get("requires_demo_complete", true)))

    var shape := CollisionShape2D.new()
    var rectangle := RectangleShape2D.new()
    rectangle.size = level._vec2(data.get("interaction_size", [210, 156]))
    shape.shape = rectangle
    area.add_child(shape)

    var visual := ChapterBossGateVisual.new()
    visual.name = "ChapterExitVisual"
    visual.configure(_theme_id_for_level(level), true, kind != "chapter_exit")
    visual.z_index = -12
    area.add_child(visual)

    var glow := ChapterExitGlow.new()
    glow.name = "ChapterExitGlow"
    glow.width = 3.0
    glow.closed = true
    glow.default_color = Color(0.42, 1.0, 0.92, 0.62) if kind == "chapter_exit" else Color(1.0, 0.54, 0.88, 0.70)
    glow.points = PackedVector2Array([
        Vector2(-36, -52), Vector2(36, -52), Vector2(46, 0), Vector2(30, 54), Vector2(-30, 54), Vector2(-46, 0)
    ])
    glow.z_index = -11
    area.add_child(glow)

    level._add_wayfinding(area)
    area.body_entered.connect(level._on_interactable_entered.bind(area))
    area.body_exited.connect(level._on_interactable_exited.bind(area))
    LEVEL_HOST.region_parent(level).add_child(area)
    if level.metsys_bridge != null:
        var room: Dictionary = level._room_for_position(area.global_position)
        level.metsys_bridge.register_object(area, String(area.get_meta("object_id")), String(room.get("id", "")))


static func make_save_point(level: Node, data: Dictionary) -> Area2D:
    var area := Area2D.new()
    area.name = String(data.get("id", "save_point"))
    area.position = level._vec2(data.get("position", level.active_spawn))
    # Keep the warmth, plinth, halo and bell in order between rock (-5)
    # and the player (0). Wayfinding text uses its own absolute layer.
    area.z_index = -3
    area.set_meta("kind", "save_point")
    if data.has("sign_caption_lift"):
        area.set_meta("sign_caption_lift", data.sign_caption_lift)
    area.set_meta("label", String(data.get("label", "钟龛")))
    area.set_meta("hidden", bool(data.get("hidden", false)))
    area.set_meta("object_id", "save_point/" + area.name)
    area.set_meta("activated", false)

    var shape := CollisionShape2D.new()
    var circle := CircleShape2D.new()
    circle.radius = 42 if bool(data.get("hidden", false)) else 52
    shape.shape = circle
    area.add_child(shape)

    var pedestal := Polygon2D.new()
    pedestal.name = "SavePointPedestal"
    pedestal.polygon = PackedVector2Array([
        Vector2(-32, 28),
        Vector2(-18, 8),
        Vector2(0, 0),
        Vector2(18, 8),
        Vector2(32, 28)
    ])
    pedestal.color = Color(0.13, 0.22, 0.20, 0.94)
    pedestal.z_index = 0
    area.add_child(pedestal)

    var marker := Sprite2D.new()
    marker.name = "SavePointSprite"
    marker.texture = load(level.SPRITES["save_point"])
    marker.position = Vector2(0, -18)
    marker.scale = Vector2(2.9, 2.9)
    marker.modulate = Color(0.70, 1.0, 0.82, 0.84) if bool(data.get("hidden", false)) else Color(0.92, 1.0, 0.62, 1.0)
    level._apply_original_prop(marker,"rest_root" if bool(data.get("hidden",false)) else "rest_bell",118)
    marker.z_index = 2
    area.add_child(marker)

    var hidden := bool(data.get("hidden", false))
    var ring := Line2D.new()
    ring.name = "SavePointHalo"
    ring.width = 3.0
    ring.closed = true
    ring.z_index = 1
    ring.points = PackedVector2Array([
        Vector2(-24, 8), Vector2(-10, -13), Vector2(12, -15), Vector2(27, 7), Vector2(10, 24), Vector2(-14, 22)
    ])
    area.add_child(ring)
    var theme_id := String(level._art_theme_id()) if level.has_method("_art_theme_id") else "moss_cavern"
    var region_id := String(level.config.get("id", "")) if "config" in level and level.config is Dictionary else ""
    SHRINE_PRESENTATION.configure_shrine(area, theme_id, region_id, hidden)

    return area


static func save_point(level: Node, data: Dictionary) -> void:
    POGO_BELL.ensure_region_pogo_bells(level)
    if level.world_mode and level.world_gameplay_residency != null and level.world_gameplay_residency.should_defer("save_point", data, level):
        return
    var area: Area2D = level._take_gameplay_prefab("save_point", data)
    var from_prefab := area != null
    if area == null: area = level._make_save_point(data)
    level._add_wayfinding(area)
    area.body_entered.connect(level._on_interactable_entered.bind(area))
    area.body_exited.connect(level._on_interactable_exited.bind(area))
    LEVEL_HOST.region_parent(level).add_child(area)
    var checkpoint_key := String(level.config.get("id", "")) + ":" + String(area.name)
    var was_activated := bool(level.save_point_residency_memory.get(checkpoint_key, false))
    var activated: bool = bool(level.world_mode) and (was_activated or String(area.name) == String(level.active_save_point_id))
    if activated:
        level.save_point_residency_memory[checkpoint_key] = true
        area.set_meta("activated", true)
        var marker = area.get_node_or_null("SavePointSprite") as Sprite2D
        if marker != null: marker.modulate = Color(1.0, 0.94, 0.78, 1.0)
    if from_prefab:
        # Prefabs warmed in a neighbor region carry the source region's theme
        # until adopted here; resync theme, node name and lit state once.
        var theme_id := String(level._art_theme_id()) if level.has_method("_art_theme_id") else "moss_cavern"
        var region_id := String(level.config.get("id", "")) if "config" in level and level.config is Dictionary else ""
        SHRINE_PRESENTATION.configure_shrine(area, theme_id, region_id, bool(data.get("hidden", false)))
    elif activated:
        SHRINE_PRESENTATION.set_shrine_lit(area, true)
    if level.world_mode and level.world_gameplay_residency != null:
        level.world_gameplay_residency.adopt("save_point", String(data.get("id", "")), area)
    area.set_meta("residency_tweens", animate_save_point(level, area, area.get_node("SavePointSprite"), area.get_node("SavePointHalo")))
    if level.metsys_bridge != null:
        var room: Dictionary = level._room_for_position(area.global_position)
        level.metsys_bridge.register_object(area, String(area.get_meta("object_id")), String(room.get("id", "")))


static func animate_save_point(_level: Node, area: Area2D, _marker: Sprite2D, _ring: Line2D) -> Array:
    # C5: All shrines across all six regions use steady regional warmth beacons
    # instead of whole-node alpha blinking or looping halo pulses.
    area.modulate.a = 1.0
    return []


static func play_save_point_activation(_level: Node, area: Area2D) -> void:
    area.set_meta("activated", true)
    area.modulate.a = 1.0
    var sprite := area.get_node_or_null("SavePointSprite") as Sprite2D
    var ring := area.get_node_or_null("SavePointHalo") as Line2D
    if sprite != null:
        sprite.modulate = Color(1.0, 0.94, 0.78, 1.0)
    if SHRINE_PRESENTATION.has_shrine_warmth(area):
        # A readable steady state, without expanding rings or whole-node
        # strobing. The original save, recovery and shrine chime stay authoritative.
        SHRINE_PRESENTATION.set_shrine_lit(area, true)
        return
    if ring != null:
        ring.default_color = Color(0.96, 0.73, 0.38, 0.70)


static func make_npc(level: Node, data: Dictionary) -> Area2D:
    var area := Area2D.new()
    area.name = String(data.get("id", "npc"))
    area.position = level._vec2(data.get("position", [0, 0]))
    var role := String(data.get("role", ""))
    area.set_meta("kind", "npc")
    area.add_to_group("npc_sound_landmark")
    area.set_meta("label", level._npc_display_name(data))
    area.set_meta("dialogue", level._npc_dialogue(data))
    area.set_meta("dialogue_index", 0)
    area.set_meta("npc_id", String(data.get("id", "")))
    area.set_meta("story_dialogue", data.get("story_dialogue", {}))
    area.set_meta("dialogue_meta", data.get("dialogue_meta", {}))
    area.set_meta("dialogue_state", "")
    area.set_meta("dialogue_state_indices", {})
    area.set_meta("identity", String(data.get("identity", "")))
    area.set_meta("help", String(data.get("help", "")))

    var shape := CollisionShape2D.new()
    var circle := CircleShape2D.new()
    circle.radius = 34
    shape.shape = circle
    area.add_child(shape)

    var art_id = ORIGINAL_ART.npc_art_id(String(data.get("id","")))
    var manifest_path = ORIGINAL_ART.character_manifest("original_npcs", art_id)
    var art_data = ORIGINAL_ART.manifest(manifest_path)
    var npc_frames = ORIGINAL_ART.frames(manifest_path)
    if npc_frames != null:
        var sprite := AnimatedSprite2D.new()
        sprite.set_script(preload("res://scripts/npc_dialogue_motion.gd"))
        sprite.name="FriendlyFamilySprite"
        sprite.sprite_frames=npc_frames
        sprite.play("idle")
        sprite.scale=Vector2.ONE*float(art_data.get("visual_scale",.3))
        sprite.position=level._vec2(art_data.get("visual_offset",[0,-24]))
        sprite.z_index = -1
        area.add_child(sprite)
    area.add_to_group("interactable")
    area.set_meta("portrait_id",art_id)
    area.set_meta("dialogue_topics",data.get("dialogue_topics",{}))
    return area


static func npc(level: Node, data: Dictionary) -> void:
    if level.world_mode and level.world_gameplay_residency != null and level.world_gameplay_residency.should_defer("npc", data, level):
        return
    var area: Area2D = level._take_gameplay_prefab("npc", data)
    if area == null: area = level._make_npc(data)
    var memory_key := String(level.config.get("id", "")) + ":" + String(data.get("id", ""))
    var memory: Dictionary = level.npc_residency_memory.get(memory_key, {})
    if memory.has("dialogue_index"):
        area.set_meta("dialogue_index", int(memory.dialogue_index))
        area.set_meta("dialogue_state_indices", memory.get("dialogue_state_indices", {}).duplicate(true))
    level._add_wayfinding(area)
    area.body_entered.connect(level._on_interactable_entered.bind(area))
    area.body_exited.connect(level._on_interactable_exited.bind(area))
    LEVEL_HOST.region_parent(level).add_child(area)
    level._apply_world_npc_state(area)
    if level.world_mode and level.world_gameplay_residency != null:
        level.world_gameplay_residency.adopt("npc", String(data.get("id", "")), area)
    if level.world_platforms != null:
        level._hold_actor_support(level._platform_under_position(area.position, 100))
