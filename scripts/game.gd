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
var biome_name := "Cloudreach"
var route_stage := 0
var boss_spawned := false
var expedition_completed := false
var touch_move_state := {"up": false, "down": false, "left": false, "right": false}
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
var fire_button: Button
var volt_button: Button
var fire_cooldown := 0.0
var volt_cooldown := 0.0
var run_damage_bonus := 0
var run_fire_bonus := 0
var run_volt_bonus := 0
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
    button_style.bg_color = Color("#173b43")
    button_style.border_color = Color("#c99b55")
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

    attack_button = _button(layer, "MELEE", Vector2(294, 210), Vector2(54, 46))
    attack_button.pressed.connect(_attack_pressed)
    fire_button = _button(layer, "FIRE", Vector2(354, 210), Vector2(54, 46))
    fire_button.pressed.connect(fire_weapon)
    volt_button = _button(layer, "VOLT", Vector2(414, 210), Vector2(54, 46))
    volt_button.pressed.connect(cast_volt)
    attack_button.visible = false
    fire_button.visible = false
    volt_button.visible = false

    var up_button := _button(layer, "▲", Vector2(48, 166), Vector2(34, 28))
    var down_button := _button(layer, "▼", Vector2(48, 226), Vector2(34, 28))
    var left_button := _button(layer, "◀", Vector2(12, 196), Vector2(34, 28))
    var right_button := _button(layer, "▶", Vector2(84, 196), Vector2(34, 28))
    up_button.button_down.connect(func(): _set_touch_move("up", true))
    down_button.button_down.connect(func(): _set_touch_move("down", true))
    left_button.button_down.connect(func(): _set_touch_move("left", true))
    right_button.button_down.connect(func(): _set_touch_move("right", true))
    up_button.button_up.connect(func(): _set_touch_move("up", false))
    down_button.button_up.connect(func(): _set_touch_move("down", false))
    left_button.button_up.connect(func(): _set_touch_move("left", false))
    right_button.button_up.connect(func(): _set_touch_move("right", false))

    return_button = _button(layer, "RETURN", Vector2(300, 178), Vector2(76, 26))
    return_button.pressed.connect(return_to_camp)
    return_button.visible = false

    potion_button = _button(layer, "POTION", Vector2(300, 148), Vector2(76, 24))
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
    backdrop.color = Color("#071a27")
    menu_root.add_child(backdrop)
    var panel := Panel.new()
    panel.position = Vector2(95, 18)
    panel.size = Vector2(290, 234)
    var panel_style := StyleBoxFlat.new()
    panel_style.bg_color = Color("#102d3a")
    panel_style.border_color = Color("#d2a45e")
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
    subtitle.text = "R I F T B O U N D   //   A WORLD BETWEEN WORLDS"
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
    fire_cooldown = maxf(0.0, fire_cooldown - delta)
    volt_cooldown = maxf(0.0, volt_cooldown - delta)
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
    enemy.health = 36 + (camp_level - 1) * 12 + route_stage * 10
    enemy.max_health = enemy.health
    enemy.archetype = randi_range(0, 2)
    enemy.move_speed = 29.0 + float(camp_level - 1) * 1.2 + float(route_stage) * 2.0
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
    boss.health = 190 + camp_level * 35 + route_stage * 45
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
    if run_kills > 0 and run_kills % 4 == 0:
        _grant_mutation()
    audio_manager.play_sfx("enemy_down")
    if enemy.is_boss:
        if route_stage >= 3:
            run_essence += 8 + camp_level * 2
            wood += 5
            expedition_completed = true
            enemies.erase(enemy)
            notice = "THE RIFT IS STABILIZED — expedition complete!"
            notice_time = 6.0
            _end_expedition(true)
            return
        spawn_pickup(enemy.position, "essence", 8 + camp_level * 2)
        spawn_pickup(enemy.position + Vector2(12, 0), "wood", 5)
        route_stage += 1
        biome_name = _route_biome_name(route_stage)
        run_kills = 0
        boss_spawned = false
        notice = "RIFT GATE OPEN — entered %s. The route continues." % biome_name
        notice_time = 5.0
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
    route_stage = 0
    expedition_completed = false
    run_essence = 0
    run_damage_bonus = 0
    run_fire_bonus = 0
    run_volt_bonus = 0
    fire_cooldown = 0.0
    volt_cooldown = 0.0
    boss_spawned = false
    biome_name = _route_biome_name(route_stage)
    player.health = player.max_health
    player.position = Vector2.ZERO
    notice = "The rift is active. Gather resources and survive."
    notice_time = 4.0
    main_button.visible = false
    attack_button.visible = true
    fire_button.visible = true
    volt_button.visible = true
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
    for key: String in touch_move_state.keys():
        touch_move_state[key] = false
    if is_instance_valid(player):
        player.touch_direction = Vector2.ZERO
    if survived:
        banked_essence += run_essence
    else:
        notice = "Expedition lost — %d unbanked essence dropped." % run_essence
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
    if survived and not expedition_completed:
        notice = "Returned safely — %d kills, %d essence banked." % [run_kills, run_essence]
    elif not expedition_completed:
        notice = "Rescued from the wild — %d kills, unbanked essence lost." % run_kills
    notice_time = 5.0
    main_button.visible = true
    attack_button.visible = false
    fire_button.visible = false
    volt_button.visible = false
    upgrade_button.visible = true
    craft_button.visible = true
    craft_potion_button.visible = true
    potion_button.visible = false
    return_button.visible = false
    audio_manager.play_sfx("death" if not survived else "camp")
    audio_manager.set_music_mode("camp")
    _save_progress()

func _route_biome_name(stage: int) -> String:
    var route := ["Cloudreach", "Gilded Ward", "The Undertow", "The Rift Scar"]
    return route[clampi(stage, 0, route.size() - 1)]

func _update_biome() -> void:
    if camp_level >= 7:
        biome_name = "The Rift Scar"
    elif camp_level >= 5:
        biome_name = "The Undertow"
    elif camp_level >= 3:
        biome_name = "Gilded Ward"
    else:
        biome_name = "Cloudreach"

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

func fire_weapon() -> void:
    if phase != Phase.EXPEDITION or not is_instance_valid(player) or fire_cooldown > 0.0:
        return
    fire_cooldown = maxf(0.18, 0.48 - float(run_fire_bonus) * 0.035)
    var projectile: Variant = Node2D.new()
    projectile.set_script(load("res://scripts/projectile.gd"))
    projectile.game = self
    projectile.direction = player.facing.normalized()
    projectile.damage = 18 + weapon_level * 4 + run_damage_bonus
    projectile.position = player.position + player.facing * 12.0
    add_child(projectile)
    audio_manager.play_sfx("attack")

func cast_volt() -> void:
    if phase != Phase.EXPEDITION or not is_instance_valid(player) or volt_cooldown > 0.0:
        return
    volt_cooldown = 5.5
    var hits := 0
    for enemy: Node2D in enemies.duplicate():
        if is_instance_valid(enemy) and player.global_position.distance_to(enemy.global_position) <= 82.0:
            enemy.take_damage(30 + weapon_level * 3 + run_volt_bonus)
            hits += 1
    notice = "VOLT BURST — %d target(s) shocked." % hits
    notice_time = 1.6
    audio_manager.play_sfx("boss")

func _grant_mutation() -> void:
    var mutation := randi_range(0, 2)
    if mutation == 0:
        run_damage_bonus += 6
        notice = "GENE TONIC: melee and firearm damage increased."
    elif mutation == 1:
        run_fire_bonus += 1
        notice = "QUICKENED REFLEX: firearm cycles faster."
    else:
        run_volt_bonus += 12
        notice = "CAPACITOR BLOOD: Volt burst is stronger."
    notice_time = 3.2

func _set_touch_move(direction_name: String, pressed: bool) -> void:
    if not touch_move_state.has(direction_name):
        return
    touch_move_state[direction_name] = pressed
    if is_instance_valid(player):
        var direction := Vector2(
            float(touch_move_state["right"]) - float(touch_move_state["left"]),
            float(touch_move_state["down"]) - float(touch_move_state["up"])
        )
        player.touch_direction = direction.normalized()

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
    if what == NOTIFICATION_WM_CLOSE_REQUEST:
        _save_progress()
    elif what == NOTIFICATION_APPLICATION_PAUSED:
        _save_progress()
        if game_started:
            game_paused = true
            if is_instance_valid(menu_root):
                menu_start_button.text = "RESUME"
                menu_root.visible = true
                settings_panel.visible = false
            if is_instance_valid(gameplay_layer):
                gameplay_layer.visible = false
    elif what == NOTIFICATION_APPLICATION_RESUMED:
        # Deliberately remain paused until the player presses RESUME.
        if game_started:
            game_paused = true

func _refresh_ui() -> void:
    if not is_instance_valid(hud):
        return
    var phase_name := "CAMP" if phase == Phase.CAMP else "EXPEDITION"
    hud.text = "RIFTBOUND  |  %s  |  HP %d/%d  |  ROUTE %d/4" % [phase_name, player.health, player.max_health, route_stage + 1]
    inventory_label.text = "%s | Essence %d (+%d) Wood %d Potions %d Camp %d Blade %d" % [biome_name, banked_essence, run_essence, wood, potions, camp_level, weapon_level]
    if inventory_panel.visible:
        inventory_details.text = "FIELD INVENTORY\nBiome: %s\nEssence: %d (+%d)\nWood: %d   Potions: %d\nCamp Lv.%d   Blade Lv.%d\n\nPotion: 3 essence + 2 wood" % [biome_name, banked_essence, run_essence, wood, potions, camp_level, weapon_level]
    notice_label.text = notice if notice_time > 0.0 else "Move: WASD / touch pad   Attack: Space / button"
    
func _draw() -> void:
    var center: Vector2 = player.position if is_instance_valid(player) else Vector2.ZERO
    var area := Rect2(center - Vector2(270, 170), Vector2(540, 340))
    var is_underbelly := biome_name == "The Undertow" or biome_name == "The Rift Scar"
    var sky_base := Color("#172638") if is_underbelly else Color("#83b8c5")
    draw_rect(area, sky_base)

    # Floating-city paving: pale limestone with brass Art Nouveau inlays.
    var tile_size := 24
    var start_x := int(floor(area.position.x / tile_size)) * tile_size
    var start_y := int(floor(area.position.y / tile_size)) * tile_size
    for x in range(start_x, int(area.end.x) + tile_size, tile_size):
        for y in range(start_y, int(area.end.y) + tile_size, tile_size):
            var pattern := absi((x * 11 + y * 17) % 7)
            var tile := Color("#b8b7a5") if pattern < 4 else Color("#a6afa6")
            if is_underbelly:
                tile = Color("#273b43") if pattern < 4 else Color("#34484b")
            draw_rect(Rect2(Vector2(x, y), Vector2(23, 23)), tile)
            draw_rect(Rect2(Vector2(x + 2, y + 2), Vector2(19, 1)), Color("#d5c49a") if not is_underbelly else Color("#53686a"))
            if pattern == 0:
                draw_rect(Rect2(Vector2(x + 5, y + 7), Vector2(2, 2)), Color("#9b7548"))
                draw_rect(Rect2(Vector2(x + 15, y + 15), Vector2(3, 2)), Color("#6b9c9a"))

    # Concentric civic seal and elevated transit rails.
    for i in range(5):
        var radius := 54.0 + float(i) * 22.0
        draw_arc(Vector2(0, 0), radius, 0.0, TAU, 64, Color("#92794f") if not is_underbelly else Color("#526b6c"), 1.0)
    draw_rect(Rect2(Vector2(-220, -145), Vector2(440, 3)), Color("#8d7048"))
    draw_rect(Rect2(Vector2(-220, 142), Vector2(440, 3)), Color("#8d7048"))

    # Ornate sky-city pylons, windows and shadowed machinery.
    for i in range(8):
        var point := Vector2.RIGHT.rotated(float(i) * TAU / 8.0) * 174.0 + Vector2(18, 8)
        draw_rect(Rect2(point, Vector2(20, 20)), Color("#3b4140") if not is_underbelly else Color("#101c25"))
        draw_rect(Rect2(point + Vector2(2, 2), Vector2(16, 16)), Color("#e2d5b4") if not is_underbelly else Color("#42565b"))
        draw_rect(Rect2(point + Vector2(5, 5), Vector2(10, 2)), Color("#b88a4d"))
        draw_rect(Rect2(point + Vector2(5, 13), Vector2(10, 2)), Color("#b88a4d"))
        draw_rect(Rect2(point + Vector2(8, 8), Vector2(4, 4)), Color("#75b7b0") if not is_underbelly else Color("#b46b54"))

    # Distant floating-island silhouettes and cloud bands.
    draw_rect(Rect2(Vector2(-245, -158), Vector2(105, 12)), Color("#d8d1b6") if not is_underbelly else Color("#192a35"))
    draw_rect(Rect2(Vector2(-222, -146), Vector2(62, 8)), Color("#7e9a9b") if not is_underbelly else Color("#243943"))
    draw_rect(Rect2(Vector2(130, -154), Vector2(118, 15)), Color("#d8d1b6") if not is_underbelly else Color("#192a35"))
    draw_rect(Rect2(Vector2(154, -139), Vector2(72, 8)), Color("#7e9a9b") if not is_underbelly else Color("#243943"))

    # Propaganda signage: the smiling city above, the warning below.
    draw_rect(Rect2(Vector2(-205, -118), Vector2(46, 18)), Color("#3e4e4a"))
    draw_rect(Rect2(Vector2(-201, -114), Vector2(38, 2)), Color("#e7d39f"))
    draw_rect(Rect2(Vector2(-201, -108), Vector2(22, 2)), Color("#b9854d"))
    draw_rect(Rect2(Vector2(155, 92), Vector2(48, 22)), Color("#293c43"))
    draw_rect(Rect2(Vector2(159, 96), Vector2(40, 2)), Color("#7cc5bd"))
    draw_rect(Rect2(Vector2(159, 104), Vector2(28, 2)), Color("#d09b52"))

    # Expedition safe-room becomes a brass-and-glass Rift anchor.
    if phase == Phase.CAMP:
        draw_rect(Rect2(Vector2(-46, -34), Vector2(92, 68)), Color("#343a39"))
        draw_rect(Rect2(Vector2(-42, -30), Vector2(84, 60)), Color("#b6a987"))
        draw_rect(Rect2(Vector2(-34, -22), Vector2(68, 44)), Color("#526e70"))
        draw_rect(Rect2(Vector2(-25, -14), Vector2(50, 4)), Color("#c69b58"))
        draw_rect(Rect2(Vector2(-16, -4), Vector2(32, 12)), Color("#3d7779"))
        draw_rect(Rect2(Vector2(-10, -1), Vector2(20, 3)), Color("#a8e0d1"))
        draw_rect(Rect2(Vector2(-4, 12), Vector2(8, 5)), Color("#d8a75c"))
