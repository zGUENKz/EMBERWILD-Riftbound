extends Control
## Art Deco HUD overlay: vitals, ammo, area, minimap and cooldown readouts.
## Draw-only; every touch control stays owned by the stage.

const Art = preload("res://scripts/hud_art.gd")
const Arsenal = preload("res://scripts/infinite_arsenal.gd")

var stage: Node

const Loadout = preload("res://scripts/loadout_art.gd")
const TOAST_SECONDS := 1.6
var shown := {"firearm": "", "vigor": ""}
var toast_kind := ""
var toast_left := 0.0

func setup(owner_stage: Node) -> void:
    stage = owner_stage
    name = "GameHud"
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _process(delta: float) -> void:
    toast_left = maxf(0.0, toast_left - delta)
    watch_loadout()
    queue_redraw()

## Raises the "now using" banner whenever the weapon or Vigor in hand changes.
func watch_loadout() -> void:
    if not is_instance_valid(stage):
        return
    for kind in ["firearm", "vigor"]:
        var unlocked := bool(stage.get("fire_unlocked" if kind == "firearm" else "volt_unlocked"))
        var id := str(stage.get("current_%s_id" % kind)) if unlocked else ""
        if id != shown[kind]:
            shown[kind] = id
            if not id.is_empty():
                toast_kind = kind
                toast_left = TOAST_SECONDS

func _draw() -> void:
    if not is_instance_valid(stage) or stage.get("run_model") == null:
        return
    _draw_minimap(Rect2(6, 6, 80, 60))
    _draw_area()
    _draw_foe_bar()
    _draw_vitals()
    _draw_in_hand()
    _draw_cooldowns()
    _draw_toast()

func _text(rect: Rect2, value: String, font_size: int, color: Color, kind: String = "bold",
        align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> void:
    var face: Font = Art.font(kind)
    var used := font_size
    while used > 5 and face.get_string_size(value, align, -1, used).x > rect.size.x:
        used -= 1
    var baseline := rect.position.y + (rect.size.y - face.get_height(used)) / 2.0 + face.get_ascent(used)
    var at := Vector2(rect.position.x, baseline)
    draw_string_outline(face, at, value, align, rect.size.x, used, 3, Color(Art.INK, 0.95))
    draw_string(face, at, value, align, rect.size.x, used, color)

func _draw_vitals() -> void:
    var width := 150.0
    var box := Rect2(floorf((size.x - width) / 2.0) - 8.0, size.y - 46.0, width, 42.0)
    var hp := int(stage.get("player_health"))
    var hp_max := int(stage.call("_max_player_health"))
    var low := hp <= hp_max * 0.25
    Art.frame(self, box, Color(Art.HP.darkened(0.75), 0.85) if low else Color(Art.INK, 0.74),
        Art.HP.lightened(0.2) if low else Art.BRASS, 1.5 if low else 1.0, 6.0)
    var rows := [
        ["heart", hp, hp_max, Art.HP],
        ["shield", int(round(float(stage.get("shield_value")))), int(stage.call("_max_shield")), Art.SHIELD],
        ["salt", int(stage.get("salts")), int(stage.call("_max_salts")), Art.SALT],
    ]
    for i in rows.size():
        var y := box.position.y + 4.0 + i * 12.0
        var row: Array = rows[i]
        Art.draw_icon(self, row[0], Vector2(box.position.x + 11.0, y + 5.0), 0.55, row[3])
        var bar := Rect2(box.position.x + 20.0, y + 2.0, width - 68.0, 6.0)
        draw_rect(bar, Color(Art.METAL, 0.95))
        draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(float(row[1]) / maxf(1.0, float(row[2])), 0.0, 1.0), bar.size.y)), row[3])
        draw_rect(bar, Color(Art.BRASS, 0.7), false, 0.5)
        _text(Rect2(box.end.x - 46.0, y, 41.0, 10.0), "%d/%d" % [row[1], row[2]], 7, Art.IVORY, "body", HORIZONTAL_ALIGNMENT_RIGHT)
    # Ammo and run currency sit directly above the vitals.
    var weapon := "SKY-HOOK · MELEE ONLY"
    if bool(stage.get("fire_unlocked")):
        weapon = str(stage.get("ammo_hud").text).replace("  RESERVE ", " | ")
    _text(Rect2(box.position.x - 20.0, box.position.y - 11.0, width + 40.0, 10.0), weapon, 7, Color("#A9F0E7"))

func _draw_area() -> void:
    var run_model: RefCounted = stage.get("run_model")
    var area: Dictionary = run_model.call("get_stage")
    var width := 130.0
    var box := Rect2(floorf((size.x - width) / 2.0), 5.0, width, 27.0)
    Art.frame(self, box, Color(Art.INK, 0.7), Color(Art.BRASS, 0.9), 1.0, 6.0)
    _text(Rect2(box.position.x + 4.0, 7.0, width - 8.0, 13.0), str(area.get("name", "Cloudreach")).to_upper(), 9, Art.IVORY, "title")
    var room := str(stage.get("active_room_id")).replace("_", " ").to_upper()
    var hostiles: int = stage.get("enemies").size()
    var status := "%s · HOSTILES %d" % [room, hostiles] if hostiles > 0 else "CURRENCY %d · BANK %d" % [int(run_model.get("run_currency")), int(run_model.get("banked_currency"))]
    _text(Rect2(box.position.x + 4.0, 20.0, width - 8.0, 10.0), status, 6, Art.GUN)

## The guardian (or a roaming miniboss) gets a named health bar under the area card.
func foe_bar_target() -> Node3D:
    var found: Node3D = null
    for enemy in stage.get("enemies"):
        if not is_instance_valid(enemy) or int(enemy.get("health")) <= 0:
            continue
        if bool(enemy.get("is_boss")):
            return enemy
        var player: Node3D = stage.get("player")
        if bool(enemy.get("is_miniboss")) and is_instance_valid(player) and player.global_position.distance_to(enemy.global_position) <= 14.0:
            found = enemy
    return found

func _draw_foe_bar() -> void:
    var foe := foe_bar_target()
    if foe == null:
        return
    var boss := bool(foe.get("is_boss"))
    var health := int(foe.get("health"))
    var full := maxi(health, int(foe.get("peak_health")))
    var width := 190.0
    var left := floorf((size.x - width) / 2.0)
    _text(Rect2(left, 62.0, width, 10.0), "RIFT WARDEN" if boss else "ROAMING FOREMAN", 8, Color("#d7a5f0"), "title")
    var bar := Rect2(left, 74.0, width, 6.0)
    draw_rect(bar, Color(Art.METAL, 0.95))
    draw_rect(Rect2(bar.position, Vector2(width * clampf(float(health) / maxf(1.0, float(full)), 0.0, 1.0), bar.size.y)), Art.HP)
    draw_rect(bar, Art.BRASS, false, 0.75)

## Rooms, enemies and the player, turned to match the isometric camera.
func _draw_minimap(box: Rect2) -> void:
    Art.frame(self, box, Color(Art.INK, 0.66), Art.BRASS, 1.0, 6.0)
    var player: Node3D = stage.get("player")
    if not is_instance_valid(player):
        return
    var field := box.grow(-4.0)
    var view := PackedVector2Array([field.position, Vector2(field.end.x, field.position.y), field.end, Vector2(field.position.x, field.end.y)])
    var origin := Vector2(player.global_position.x, player.global_position.z)
    var metres := field.size.y / 60.0
    var to_map := func(world: Vector2) -> Vector2:
        return field.get_center() + (world - origin).rotated(PI / 4.0) * metres
    if not bool(stage.get("in_archive_zone")):
        var centers: Dictionary = stage.get("room_centers")
        var sizes: Dictionary = stage.get("room_sizes")
        for room_id in centers:
            if room_id == "rift_sanctum" or not sizes.has(room_id):
                continue
            var center := Vector2(centers[room_id].x, centers[room_id].z)
            var half: Vector2 = sizes[room_id] * 0.5
            var shape := PackedVector2Array([
                to_map.call(center - half), to_map.call(center + Vector2(half.x, -half.y)),
                to_map.call(center + half), to_map.call(center + Vector2(-half.x, half.y))])
            for piece in Geometry2D.intersect_polygons(shape, view):
                # Zero-area slivers at the view edge cannot be triangulated.
                if not Geometry2D.triangulate_polygon(piece).is_empty():
                    draw_colored_polygon(piece, Color(Art.MUTED, 0.45))
    for enemy in stage.get("enemies"):
        if is_instance_valid(enemy):
            var at: Vector2 = to_map.call(Vector2(enemy.global_position.x, enemy.global_position.z))
            if field.has_point(at):
                draw_circle(at, 1.8 if not enemy.get("is_boss") else 3.0, Art.HP.lightened(0.15))
    draw_circle(field.get_center(), 2.4, Art.IVORY)

## FIRE and VOLT wear the icon and name of whatever they will actually use.
func _draw_in_hand() -> void:
    var pad: Node = stage.get("combat_touch_layer")
    if not is_instance_valid(pad):
        return
    for entry in [["fire", "firearm"], ["volt", "vigor"]]:
        var button := pad.get_node_or_null("Touch_" + entry[0]) as TouchScreenButton
        var caption := pad.get_node_or_null("Label_" + entry[0]) as Label
        var id: String = shown[entry[1]]
        var held := button != null and button.visible and not id.is_empty()
        if caption != null:
            caption.self_modulate.a = 0.0 if held else 1.0
        if not held:
            continue
        var radius := 48.0 * button.scale.x
        var center := button.position + Vector2.ONE * radius
        var tint := Loadout.color(id)
        draw_circle(center, radius * 0.82, Color("#2c4468") if button.is_pressed() else Color("#1b2a42"))
        draw_arc(center, radius * 0.88, 0.0, TAU, 40, tint, 2.0, true)
        Loadout.draw(self, id, Rect2(center + Vector2(-radius * 0.78, -radius * 0.64), Vector2(radius * 1.56, radius * 0.94)))
        _text(Rect2(center + Vector2(-radius, radius * 0.28), Vector2(radius * 2.0, 11.0)), Loadout.short_name(id), 7, tint.lightened(0.35))

func _draw_toast() -> void:
    if toast_left <= 0.0 or shown[toast_kind].is_empty():
        return
    var id: String = shown[toast_kind]
    var fade := clampf(toast_left / 0.3, 0.0, 1.0)
    var box := Rect2(floorf((size.x - 150.0) / 2.0), 84.0, 150.0, 34.0)
    Art.frame(self, box, Color(Art.INK, 0.9 * fade), Color(Loadout.color(id), fade), 1.5, 6.0)
    Loadout.draw(self, id, Rect2(box.position + Vector2(8, 5), Vector2(48, 24)))
    var full := Arsenal.firearm_name(id) if toast_kind == "firearm" else Arsenal.vigor_name(id)
    _text(Rect2(box.position.x + 60.0, box.position.y + 4.0, 84.0, 9.0), "NOW USING", 6, Color(Art.MUTED, fade))
    _text(Rect2(box.position.x + 60.0, box.position.y + 15.0, 84.0, 13.0), full.to_upper(), 9, Color(Art.IVORY, fade))

func _draw_cooldowns() -> void:
    var pad: Node = stage.get("combat_touch_layer")
    if not is_instance_valid(pad):
        return
    var volt := pad.get_node_or_null("Touch_volt") as TouchScreenButton
    var left := float(stage.get("volt_cooldown"))
    if volt != null and volt.visible and left > 0.0:
        var radius := 48.0 * volt.scale.x
        var center := volt.position + Vector2.ONE * radius
        draw_circle(center, radius * 0.72, Color(Art.INK, 0.7))
        draw_arc(center, radius * 0.72, -PI / 2.0, -PI / 2.0 + TAU * clampf(left / 7.0, 0.0, 1.0), 32, Art.IVORY, 2.0, true)
        _text(Rect2(center - Vector2(radius, 7.0), Vector2(radius * 2.0, 14.0)), "%.1f" % left, 11, Art.IVORY)
