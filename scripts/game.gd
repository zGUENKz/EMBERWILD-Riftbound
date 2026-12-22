extends Node2D

const PlayerScript = preload("res://scripts/player.gd")
const EnemyScript = preload("res://scripts/enemy.gd")
const PickupScript = preload("res://scripts/pickup.gd")
const SaveSystem = preload("res://scripts/save_system.gd")
const AudioManager = preload("res://scripts/audio_manager.gd")

enum Phase { CAMP, EXPEDITION }
var phase: Phase = Phase.CAMP
var game_started := false
var game_paused := false
var menu_start_button: Button
var gameplay_layer: CanvasLayer
var menu_layer: CanvasLayer
var menu_root: Control
var settings_panel: Panel
var settings_music_button: Button
var settings_sfx_button: Button
var player: Variant
var enemies: Array = []
var pickups: Array = []
var audio_manager: Variant
var spawn_timer := 0.0
var run_kills := 0
var run_essence := 0
var banked_essence := 0
var wood := 0
var camp_level := 1
var weapon_level := 1
var potions := 0
var biome_name := "Mosswood"
var boss_spawned := false
var music_setting := true
var sfx_setting := true
var notice := "Explore the wild. Return to camp with resources."
var notice_time := 5.0

var hud: Label
var inventory_label: Label
var notice_label: Label
var main_button: Button
var upgrade_button: Button
var craft_button: Button
var craft_potion_button: Button
var potion_button: Button
var attack_button: Button
var music_button: Button
var sfx_button: Button
var inventory_button: Button
var inventory_panel: Panel
var inventory_details: Label
var return_button: Button
var button_style: StyleBoxFlat

func _ready() -> void:
    randomize()
    _load_progress()
    _update_biome()
    audio_manager = AudioManager.new()
    add_child(audio_manager)
    audio_manager.set_music_enabled(music_setting)
    audio_manager.set_sfx_enabled(sfx_setting)
    _spawn_player()
    _build_ui()
    _build_title_menu()
    gameplay_layer.visible = false
    _refresh_ui()

func _load_progress() -> void:
    var data: Dictionary = SaveSystem.load_game()
    banked_essence = int(data.get("essence", 0))
    wood = int(data.get("wood", 0))
    camp_level = maxi(1, int(data.get("camp_level", 1)))
    weapon_level = maxi(1, int(data.get("weapon_level", 1)))
    potions = maxi(0, int(data.get("potions", 0)))
    music_setting = bool(data.get("music_enabled", true))
    sfx_setting = bool(data.get("sfx_enabled", true))

func _save_progress() -> void:
    var data := {
        "essence": banked_essence,
        "wood": wood,
        "camp_level": camp_level,
        "weapon_level": weapon_level,
        "potions": potions,
        "music_enabled": audio_manager.music_enabled if is_instance_valid(audio_manager) else music_setting,
        "sfx_enabled": audio_manager.sfx_enabled if is_instance_valid(audio_manager) else sfx_setting,
        "max_health": player.max_health if is_instance_valid(player) else 60
    }
    if not SaveSystem.save_game(data):
        notice = "Save failed. Check device storage."
        notice_time = 3.0

func _spawn_player() -> void:
    player = CharacterBody2D.new()
    player.set_script(PlayerScript)
    player.game = self
    player.max_health = 60 + (camp_level - 1) * 10
    player.health = player.max_health
    add_child(player)

func _build_ui() -> void:
    button_style = StyleBoxFlat.new()
    button_style.bg_color = Color("#3b5145")
    button_style.border_color = Color("#b99b65")
    button_style.set_border_width_all(1)
    button_style.set_corner_radius_all(4)

    gameplay_layer = CanvasLayer.new()
    add_child(gameplay_layer)
    var layer: CanvasLayer = gameplay_layer

    hud = Label.new()
    hud.position = Vector2(10, 8)
    hud.add_theme_font_size_override("font_size", 11)
    hud.add_theme_color_override("font_color", Color("#f5e9c9"))
    layer.add_child(hud)

    inventory_label = Label.new()
    inventory_label.position = Vector2(10, 24)
    inventory_label.size = Vector2(310, 16)
    inventory_label.add_theme_font_size_override("font_size", 9)
    inventory_label.add_theme_color_override("font_color", Color("#a8d7bd"))
    layer.add_child(inventory_label)

    notice_label = Label.new()
    notice_label.position = Vector2(10, 42)
    notice_label.size = Vector2(300, 30)
    notice_label.add_theme_font_size_override("font_size", 9)
    notice_label.add_theme_color_override("font_color", Color("#e4c77e"))
    layer.add_child(notice_label)

    main_button = _button(layer, "START EXPEDITION", Vector2(332, 10), Vector2(138, 28))
    main_button.pressed.connect(start_expedition)

    upgrade_button = _button(layer, "UPGRADE CAMP", Vector2(332, 42), Vector2(138, 25))
    upgrade_button.pressed.connect(upgrade_camp)

    craft_button = _button(layer, "CRAFT BLADE", Vector2(332, 66), Vector2(138, 24))
    craft_button.pressed.connect(craft_blade)

    craft_potion_button = _button(layer, "CRAFT POTION", Vector2(332, 94), Vector2(138, 22))
    craft_potion_button.pressed.connect(craft_potion)

    attack_button = _button(layer, "ATTACK", Vector2(386, 207), Vector2(82, 48))
    attack_button.pressed.connect(_attack_pressed)

    var up_button := _button(layer, "▲", Vector2(48, 166), Vector2(34, 28))
    var down_button := _button(layer, "▼", Vector2(48, 226), Vector2(34, 28))
    var left_button := _button(layer, "◀", Vector2(12, 196), Vector2(34, 28))
    var right_button := _button(layer, "▶", Vector2(84, 196), Vector2(34, 28))
    up_button.button_down.connect(func(): _set_touch_move(Vector2.UP))
    down_button.button_down.connect(func(): _set_touch_move(Vector2.DOWN))
    left_button.button_down.connect(func(): _set_touch_move(Vector2.LEFT))
    right_button.button_down.connect(func(): _set_touch_move(Vector2.RIGHT))
    up_button.button_up.connect(_clear_touch_move)
    down_button.button_up.connect(_clear_touch_move)
    left_button.button_up.connect(_clear_touch_move)
    right_button.button_up.connect(_clear_touch_move)

    return_button = _button(layer, "RETURN", Vector2(300, 220), Vector2(76, 30))
    return_button.pressed.connect(return_to_camp)
    return_button.visible = false

    potion_button = _button(layer, "USE POTION", Vector2(300, 178), Vector2(76, 24))
    potion_button.pressed.connect(use_potion)
    potion_button.visible = false

    music_button = _button(layer, "MUSIC: ON", Vector2(332, 120), Vector2(138, 22))
    music_button.pressed.connect(_toggle_music)
    music_button.text = "MUSIC: ON" if music_setting else "MUSIC: OFF"

    sfx_button = _button(layer, "SFX: ON", Vector2(332, 146), Vector2(138, 22))
    sfx_button.pressed.connect(_toggle_sfx)
    sfx_button.text = "SFX: ON" if sfx_setting else "SFX: OFF"

    inventory_button = _button(layer, "BAG", Vector2(202, 220), Vector2(68, 28))
    inventory_button.pressed.connect(_toggle_inventory)

    inventory_panel = Panel.new()
    inventory_panel.position = Vector2(145, 72)
    inventory_panel.size = Vector2(190, 122)
    var panel_style := StyleBoxFlat.new()
    panel_style.bg_color = Color("#172722")
    panel_style.border_color = Color("#c6a66a")
    panel_style.set_border_width_all(2)
    panel_style.set_corner_radius_all(5)
    inventory_panel.add_theme_stylebox_override("panel", panel_style)
    layer.add_child(inventory_panel)

    inventory_details = Label.new()
    inventory_details.position = Vector2(10, 8)
    inventory_details.size = Vector2(170, 82)
    inventory_details.add_theme_font_size_override("font_size", 9)
    inventory_details.add_theme_color_override("font_color", Color("#f0e5c9"))
    inventory_panel.add_child(inventory_details)

    var close_inventory := _button(inventory_panel, "X", Vector2(150, 94), Vector2(30, 20))
    close_inventory.pressed.connect(func(): inventory_panel.visible = false)
    inventory_panel.visible = false

    var menu_button := _button(layer, "MENU", Vector2(202, 184), Vector2(68, 24))
    menu_button.pressed.connect(_open_pause_menu)

func _build_title_menu() -> void:
    menu_layer = CanvasLayer.new()
    menu_layer.layer = 10
    add_child(menu_layer)
    menu_root = Control.new()
    menu_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    menu_layer.add_child(menu_root)
    var backdrop := ColorRect.new()
    backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    backdrop.color = Color("#101b1b")
    menu_root.add_child(backdrop)
    var panel := Panel.new()
    panel.position = Vector2(95, 18)
    panel.size = Vector2(290, 234)
    var panel_style := StyleBoxFlat.new()
    panel_style.bg_color = Color("#1b302b")
    panel_style.border_color = Color("#c6a66a")
    panel_style.set_border_width_all(2)
    panel_style.set_corner_radius_all(7)
    panel.add_theme_stylebox_override("panel", panel_style)
    menu_root.add_child(panel)
    var title := Label.new()
    title.text = "EMBERWILD"
    title.position = Vector2(0, 18)
    title.size = Vector2(290, 34)
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 25)
    title.add_theme_color_override("font_color", Color("#f0d69c"))
    panel.add_child(title)
    var subtitle := Label.new()
    subtitle.text = "R I F T B O U N D"
    subtitle.position = Vector2(0, 52)
    subtitle.size = Vector2(290, 20)
    subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    subtitle.add_theme_font_size_override("font_size", 10)
    subtitle.add_theme_color_override("font_color", Color("#a8d7bd"))
    panel.add_child(subtitle)
    menu_start_button = _button(panel, "START GAME", Vector2(65, 91), Vector2(160, 34))
    menu_start_button.pressed.connect(_enter_game)
    var settings := _button(panel, "SETTINGS", Vector2(65, 133), Vector2(160, 30))
    settings.pressed.connect(_open_settings)
    var footer := Label.new()
    footer.text = "OFFLINE  |  SINGLE PLAYER"
    footer.position = Vector2(0, 194)
    footer.size = Vector2(290, 18)
    footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    footer.add_theme_font_size_override("font_size", 9)
    footer.add_theme_color_override("font_color", Color("#9aab9c"))
    panel.add_child(footer)

    settings_panel = Panel.new()
    settings_panel.position = Vector2(95, 18)
    settings_panel.size = Vector2(290, 234)
    settings_panel.add_theme_stylebox_override("panel", panel_style)
    menu_root.add_child(settings_panel)
    var settings_title := Label.new()
    settings_title.text = "SETTINGS"
    settings_title.position = Vector2(0, 22)
    settings_title.size = Vector2(290, 30)
    settings_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    settings_title.add_theme_font_size_override("font_size", 20)
    settings_title.add_theme_color_override("font_color", Color("#f0d69c"))
    settings_panel.add_child(settings_title)
    settings_music_button = _button(settings_panel, "MUSIC: ON", Vector2(65, 78), Vector2(160, 30))
    settings_music_button.pressed.connect(_toggle_music)
    settings_sfx_button = _button(settings_panel, "SFX: ON", Vector2(65, 118), Vector2(160, 30))
    settings_sfx_button.pressed.connect(_toggle_sfx)
    var back := _button(settings_panel, "BACK", Vector2(65, 166), Vector2(160, 28))
    back.pressed.connect(_close_settings)
    settings_panel.visible = false

func _enter_game() -> void:
    game_started = true
    game_paused = false
    menu_start_button.text = "RESUME"
    menu_root.visible = false
    gameplay_layer.visible = true

func _open_pause_menu() -> void:
    game_paused = true
    menu_start_button.text = "RESUME"
    menu_root.visible = true
    settings_panel.visible = false
    gameplay_layer.visible = false

func _open_settings() -> void:
    settings_panel.visible = true
    for child in menu_root.get_children():
        if child is Panel and child != settings_panel:
            child.visible = false

func _close_settings() -> void:
    settings_panel.visible = false
    for child in menu_root.get_children():
        if child is Panel and child != settings_panel:
            child.visible = true

func _button(parent: Node, caption: String, pos: Vector2, size: Vector2) -> Button:
    var button := Button.new()
    button.text = caption
    button.position = pos
    button.size = size
    button.add_theme_font_size_override("font_size", 9)
    button.add_theme_color_override("font_color", Color("#fff0ce"))
    button.add_theme_stylebox_override("normal", button_style)
    parent.add_child(button)
    return button

func _process(delta: float) -> void:
    if game_paused:
        return
    notice_time = maxf(0.0, notice_time - delta)
    if game_started and phase == Phase.EXPEDITION:
        spawn_timer -= delta
        if spawn_timer <= 0.0 and enemies.size() < 7:
            if run_kills >= 5 and not boss_spawned:
                _spawn_boss()
            else:
                _spawn_enemy()
            spawn_timer = maxf(1.25, 3.5 - float(camp_level) * 0.15)
        if player.health <= 0:
            _end_expedition(false)
    _refresh_ui()
    queue_redraw()

func _spawn_enemy() -> void:
    var enemy: Variant = Node2D.new()
    enemy.set_script(EnemyScript)
    enemy.target = player
    enemy.game = self
    enemy.health = 36 + (camp_level - 1) * 12
    enemy.max_health = enemy.health
    enemy.move_speed = 29.0 + float(camp_level - 1) * 1.2
    var angle := randf() * TAU
    enemy.position = player.position + Vector2.RIGHT.rotated(angle) * randf_range(145.0, 210.0)
    add_child(enemy)
    enemies.append(enemy)

func _spawn_boss() -> void:
    var boss: Variant = Node2D.new()
    boss.set_script(EnemyScript)
    boss.target = player
    boss.game = self
    boss.is_boss = true
    boss.health = 190 + camp_level * 35
    boss.max_health = boss.health
    boss.move_speed = 20.0 + float(camp_level) * 0.8
    boss.position = player.position + Vector2(0, -190)
    add_child(boss)
    enemies.append(boss)
    boss_spawned = true
    notice = "RIFT WARDEN — an elite creature has entered the field!"
    notice_time = 4.0
    audio_manager.play_sfx("boss")

func spawn_pickup(at: Vector2, kind: String, amount: int) -> void:
    var pickup: Variant = Node2D.new()
    pickup.set_script(PickupScript)
    pickup.game = self
    pickup.kind = kind
    pickup.amount = amount
    pickup.position = at
    add_child(pickup)
    pickups.append(pickup)

func enemy_defeated(enemy: Variant) -> void:
    run_kills += 1
    audio_manager.play_sfx("enemy_down")
    if enemy.is_boss:
        spawn_pickup(enemy.position, "essence", 8 + camp_level * 2)
        spawn_pickup(enemy.position + Vector2(12, 0), "wood", 5)
        notice = "RIFT WARDEN DEFEATED — rare resources recovered!"
        notice_time = 4.0
    elif randf() < 0.9:
        spawn_pickup(enemy.position, "essence", randi_range(1, 2))
    if not enemy.is_boss and randf() < 0.5:
        spawn_pickup(enemy.position + Vector2(10, 0), "wood", 1)
    enemies.erase(enemy)

func collect_resource(kind: String, amount: int) -> void:
    if kind == "essence":
        run_essence += amount
    elif kind == "wood":
        wood += amount
    if kind == "wood":
        _save_progress()
    audio_manager.play_sfx("pickup")
    notice = "+%d %s" % [amount, kind]
    notice_time = 1.5

func start_expedition() -> void:
    if phase != Phase.CAMP:
        return
    phase = Phase.EXPEDITION
    run_kills = 0
    run_essence = 0
    boss_spawned = false
    _update_biome()
    player.health = player.max_health
    player.position = Vector2.ZERO
    notice = "The rift is active. Gather resources and survive."
    notice_time = 4.0
    main_button.visible = false
    upgrade_button.visible = false
    craft_button.visible = false
    craft_potion_button.visible = false
    potion_button.visible = true
    return_button.visible = true
    audio_manager.set_music_mode("expedition")
    audio_manager.play_sfx("camp")

func return_to_camp() -> void:
    if phase == Phase.EXPEDITION:
        _end_expedition(true)

func _end_expedition(survived: bool) -> void:
    if phase != Phase.EXPEDITION:
        return
    phase = Phase.CAMP
    banked_essence += run_essence
    player.position = Vector2.ZERO
    player.health = player.max_health
    for enemy: Node2D in enemies.duplicate():
        if is_instance_valid(enemy):
            enemy.queue_free()
    enemies.clear()
    for pickup: Node2D in pickups.duplicate():
        if is_instance_valid(pickup):
            pickup.queue_free()
    pickups.clear()
    notice = "%s — %d kills, %d essence banked." % ["Returned safely" if survived else "Rescued from the wild", run_kills, run_essence]
    notice_time = 5.0
    main_button.visible = true
    upgrade_button.visible = true
    craft_button.visible = true
    craft_potion_button.visible = true
    potion_button.visible = false
    return_button.visible = false
    audio_manager.play_sfx("death" if not survived else "camp")
    audio_manager.set_music_mode("camp")
    _save_progress()

func _update_biome() -> void:
    if camp_level >= 5:
        biome_name = "Frost Hollow"
    elif camp_level >= 3:
        biome_name = "Ashen Fen"
    else:
        biome_name = "Mosswood"

func upgrade_camp() -> void:
    var cost := 5 + camp_level * 4
    if banked_essence >= cost and wood >= 3:
        banked_essence -= cost
        wood -= 3
        camp_level += 1
        _update_biome()
        player.max_health += 10
        player.health = player.max_health
        notice = "Camp upgraded! Maximum HP increased by 10."
        audio_manager.play_sfx("craft")
        _save_progress()
    else:
        notice = "Upgrade needs %d essence and 3 wood." % cost
    notice_time = 3.0

func craft_blade() -> void:
    var essence_cost := 8 + (weapon_level - 1) * 6
    var wood_cost := 5 + (weapon_level - 1) * 3
    if banked_essence >= essence_cost and wood >= wood_cost:
        banked_essence -= essence_cost
        wood -= wood_cost
        weapon_level += 1
        notice = "Blade upgraded to Lv.%d! Damage increased." % weapon_level
        audio_manager.play_sfx("craft")
        _save_progress()
    else:
        notice = "Blade needs %d essence + %d wood." % [essence_cost, wood_cost]
    notice_time = 3.0

func craft_potion() -> void:
    if phase != Phase.CAMP:
        return
    if banked_essence >= 3 and wood >= 2:
        banked_essence -= 3
        wood -= 2
        potions += 1
        notice = "Crafted a healing potion. Carry it into your next expedition."
        audio_manager.play_sfx("craft")
        _save_progress()
    else:
        notice = "Potion recipe needs 3 essence + 2 wood."
    notice_time = 3.0

func use_potion() -> void:
    if phase != Phase.EXPEDITION:
        return
    if potions <= 0:
        notice = "No healing potions. Craft one at camp."
    elif player.health >= player.max_health:
        notice = "Health is already full."
    else:
        potions -= 1
        player.health = mini(player.max_health, player.health + 30)
        notice = "Potion used. Restored 30 HP."
        audio_manager.play_sfx("heal")
        _save_progress()
    notice_time = 2.0

func _attack_pressed() -> void:
    if is_instance_valid(player):
        player.do_attack()

func _set_touch_move(direction: Vector2) -> void:
    if is_instance_valid(player):
        player.touch_direction = direction

func _clear_touch_move() -> void:
    if is_instance_valid(player):
        player.touch_direction = Vector2.ZERO

func _toggle_music() -> void:
    var enabled: bool = not audio_manager.music_enabled
    audio_manager.set_music_enabled(enabled)
    music_button.text = "MUSIC: ON" if enabled else "MUSIC: OFF"
    if is_instance_valid(settings_music_button):
        settings_music_button.text = music_button.text
    music_setting = enabled
    _save_progress()

func _toggle_inventory() -> void:
    inventory_panel.visible = not inventory_panel.visible
    if inventory_panel.visible:
        inventory_details.text = "FIELD INVENTORY\nBiome: %s\nEssence: %d (+%d)\nWood: %d   Potions: %d\nCamp Lv.%d   Blade Lv.%d\n\nPotion: 3 essence + 2 wood" % [biome_name, banked_essence, run_essence, wood, potions, camp_level, weapon_level]

func _toggle_sfx() -> void:
    var enabled: bool = not audio_manager.sfx_enabled
    audio_manager.set_sfx_enabled(enabled)
    sfx_button.text = "SFX: ON" if enabled else "SFX: OFF"
    if is_instance_valid(settings_sfx_button):
        settings_sfx_button.text = sfx_button.text
    sfx_setting = enabled
    _save_progress()

func _notification(what: int) -> void:
    if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
        _save_progress()

func _refresh_ui() -> void:
    if not is_instance_valid(hud):
        return
    var phase_name := "CAMP" if phase == Phase.CAMP else "EXPEDITION"
    hud.text = "EMBERWILD | %s  HP %d/%d" % [phase_name, player.health, player.max_health]
    inventory_label.text = "%s | Essence %d (+%d) Wood %d Potions %d Camp %d Blade %d" % [biome_name, banked_essence, run_essence, wood, potions, camp_level, weapon_level]
    if inventory_panel.visible:
        inventory_details.text = "FIELD INVENTORY\nBiome: %s\nEssence: %d (+%d)\nWood: %d   Potions: %d\nCamp Lv.%d   Blade Lv.%d\n\nPotion: 3 essence + 2 wood" % [biome_name, banked_essence, run_essence, wood, potions, camp_level, weapon_level]
    notice_label.text = notice if notice_time > 0.0 else "Move: WASD / touch pad   Attack: Space / button"
    
func _draw() -> void:
    var center: Vector2 = player.position if is_instance_valid(player) else Vector2.ZERO
    var area := Rect2(center - Vector2(260, 160), Vector2(520, 320))
    draw_rect(area, Color("#182b27"))
    var tile_size := 24
    var start_x := int(floor(area.position.x / tile_size)) * tile_size
    var start_y := int(floor(area.position.y / tile_size)) * tile_size
    for x in range(start_x, int(area.end.x) + tile_size, tile_size):
        for y in range(start_y, int(area.end.y) + tile_size, tile_size):
            var variation: int = absi((x * 13 + y * 7) % 5)
            var ground_a := Color("#203832")
            var ground_b := Color("#263d35")
            if biome_name == "Ashen Fen":
                ground_a = Color("#302f2a")
                ground_b = Color("#403b32")
            elif biome_name == "Frost Hollow":
                ground_a = Color("#263943")
                ground_b = Color("#354c59")
            var ground := ground_a if variation < 3 else ground_b
            draw_rect(Rect2(Vector2(x, y), Vector2(23, 23)), ground)
            if variation == 0:
                draw_rect(Rect2(Vector2(x + 7, y + 8), Vector2(2, 2)), Color("#49634b"))
    for i in range(8):
        var point := Vector2.RIGHT.rotated(float(i) * TAU / 8.0) * 180 + Vector2(25, 18)
        draw_rect(Rect2(point, Vector2(12, 12)), Color("#39443c"))
        draw_rect(Rect2(point + Vector2(3, 3), Vector2(6, 6)), Color("#65705b"))
    if phase == Phase.CAMP:
        draw_rect(Rect2(Vector2(-42, -30), Vector2(84, 60)), Color("#34483b"))
        draw_rect(Rect2(Vector2(-27, -16), Vector2(54, 32)), Color("#5c5039"))
        draw_rect(Rect2(Vector2(-12, -8), Vector2(24, 16)), Color("#e2a64c"))
        draw_rect(Rect2(Vector2(-7, -5), Vector2(14, 10)), Color("#ffdc83"))
