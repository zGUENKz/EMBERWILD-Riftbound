extends Node2D

const PlayerScript = preload("res://scripts/player.gd")
const EnemyScript = preload("res://scripts/enemy.gd")
const PickupScript = preload("res://scripts/pickup.gd")
const SaveSystem = preload("res://scripts/save_system.gd")
const AudioManager = preload("res://scripts/audio_manager.gd")
const VisualWorld = preload("res://scripts/visual_world.gd")
const Story = preload("res://scripts/story_state.gd")
const LoadingScreen = preload("res://scripts/loading_screen.gd")
const HudArt = preload("res://scripts/hud_art.gd")
const TouchPad = preload("res://scripts/touch_action_pad.gd")
const RogueliteRun = preload("res://scripts/roguelite_run.gd")
const RogueliteProfileStore = preload("res://scripts/roguelite_save_store.gd")
const ROGUELITE_PROFILE_PATH := "user://emberwild_roguelite.json"

enum Phase { CAMP, EXPEDITION }
var phase: Phase = Phase.CAMP
var game_started := false
var has_save_data := false
var game_paused := false
var menu_start_button: Button
var continue_button: Button
var title_menu_panel: Panel
var title_controls_panel: Panel
var title_exit_panel: Panel
var title_confirm_message: Label
var title_confirm_button: Button
var title_confirm_action := ""
var preview_button: Button
var gameplay_layer: CanvasLayer
var menu_layer: CanvasLayer
var menu_root: Control
var settings_panel: Panel
var settings_music_button: Button
var settings_sfx_button: Button
var player: Variant
var visual_world: Node2D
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
var attack_button: TouchScreenButton
var fire_button: TouchScreenButton
var volt_button: TouchScreenButton
var combat_touch_layer: Node2D
var movement_joystick: Control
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
    # The legacy 2D expedition is retired. Cloudreach is the only gameplay entry.
    # Keep this lightweight root solely as the title/settings launcher.
    button_style = StyleBoxFlat.new()
    button_style.bg_color = Color("#142c36")
    button_style.border_color = Color("#d2aa69")
    button_style.set_border_width_all(2)
    button_style.set_corner_radius_all(0)
    audio_manager = AudioManager.new()
    add_child(audio_manager)
    var settings: Dictionary = SaveSystem.load_game()
    music_setting = bool(settings.get("music_on", true))
    sfx_setting = bool(settings.get("sfx_on", true))
    audio_manager.set_music_enabled(music_setting)
    audio_manager.set_sfx_enabled(sfx_setting)
    _build_title_menu()

func _load_progress() -> void:
    var data: Dictionary = SaveSystem.load_game()
    has_save_data = not data.is_empty()
    banked_essence = int(data.get("essence", 0))
    wood = int(data.get("wood", 0))
    camp_level = maxi(1, int(data.get("camp_level", 1)))
    weapon_level = maxi(1, int(data.get("weapon_level", 1)))
    potions = maxi(0, int(data.get("potions", 0)))
    music_setting = bool(data.get("music_on", true))
    sfx_setting = bool(data.get("sfx_on", true))

func _save_progress() -> void:
    var data := {
        "essence": banked_essence,
        "wood": wood,
        "camp_level": camp_level,
        "weapon_level": weapon_level,
        "potions": potions,
        "music_on": audio_manager.music_enabled if is_instance_valid(audio_manager) else music_setting,
        "sfx_on": audio_manager.sfx_enabled if is_instance_valid(audio_manager) else sfx_setting,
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
    # Defensive fallback for dynamically attached player scripts in headless/mobile startup.
    if player.get_node_or_null("Camera2D") == null:
        var camera := Camera2D.new()
        camera.name = "Camera2D"
        camera.rotation = deg_to_rad(45.0)
        camera.zoom = Vector2(1.0, 0.72)
        camera.position_smoothing_enabled = true
        camera.position_smoothing_speed = 8.0
        player.add_child(camera)
        camera.make_current()

func _build_ui() -> void:
    button_style = StyleBoxFlat.new()
    button_style.bg_color = Color("#142c36")
    button_style.border_color = Color("#d2aa69")
    button_style.set_border_width_all(2)
    button_style.set_corner_radius_all(0)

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

    # Analog steering and TouchScreenButtons use independent touch indices.
    movement_joystick = Control.new()
    movement_joystick.set_script(load("res://scripts/analog_joystick.gd"))
    movement_joystick.name = "MovementJoystick"
    movement_joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
    movement_joystick.size = Vector2(160, 160)
    movement_joystick.position = Vector2(18, -178)
    movement_joystick.move_changed.connect(_on_campaign_joystick_changed)
    layer.add_child(movement_joystick)
    movement_joystick.visible = false

    combat_touch_layer = Node2D.new()
    combat_touch_layer.name = "MultiTouchCombatPad"
    layer.add_child(combat_touch_layer)
    attack_button = TouchPad.add_button(combat_touch_layer, "attack", "MELEE", Vector2(304, 226), 27.0)
    fire_button = TouchPad.add_button(combat_touch_layer, "fire", "FIRE", Vector2(374, 226), 27.0)
    volt_button = TouchPad.add_button(combat_touch_layer, "volt", "VOLT", Vector2(444, 226), 27.0)
    combat_touch_layer.visible = false

    return_button = _button(layer, "RETURN", Vector2(300, 178), Vector2(76, 26))
    return_button.pressed.connect(return_to_camp)
    return_button.visible = false

    potion_button = _button(layer, "POTION", Vector2(300, 148), Vector2(76, 24))
    potion_button.pressed.connect(use_potion)
    potion_button.visible = false

    # Audio controls are intentionally omitted while the user reviews a new sound direction.

    inventory_button = _button(layer, "BAG", Vector2(202, 220), Vector2(68, 28))
    inventory_button.pressed.connect(_toggle_inventory)

    inventory_panel = Panel.new()
    inventory_panel.position = Vector2(145, 72)
    inventory_panel.size = Vector2(190, 122)
    var panel_style := StyleBoxFlat.new()
    panel_style.bg_color = Color("#172722")
    panel_style.border_color = Color("#c6a66a")
    panel_style.set_border_width_all(3)
    panel_style.set_corner_radius_all(0)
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

    var backdrop := TextureRect.new()
    backdrop.name = "TitleArt"
    backdrop.texture = load("res://assets/brand/title_art.png")
    backdrop.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    menu_root.add_child(backdrop)

    _title_label("EMBERWILD", "title", 38, Color("#d9b36a"), Vector2(20, 10))
    _title_label("R I F T B O U N D", "bold", 11, Color("#ede3c8"), Vector2(24, 56))

    # Menu column on the right, clear of both figures in the key art.
    var panel := Panel.new()
    panel.anchor_left = 1.0
    panel.anchor_right = 1.0
    panel.offset_left = -112.0
    panel.offset_right = -8.0
    panel.offset_top = 88.0
    panel.offset_bottom = 262.0
    panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
    title_menu_panel = panel
    menu_root.add_child(panel)
    var panel_style := StyleBoxFlat.new()
    panel_style.bg_color = Color("#0c2029")
    panel_style.bg_color.a = 0.96
    panel_style.border_color = Color("#c49a5b")
    panel_style.set_border_width_all(2)
    panel_style.set_corner_radius_all(2)
    panel_style.shadow_color = Color(0, 0, 0, 0.45)
    panel_style.shadow_size = 12

    continue_button = _button(panel, "CONTINUE", Vector2(4, 0), Vector2(96, 28))
    continue_button.pressed.connect(_continue_game)
    continue_button.visible = _has_valid_continue_save() or _has_open_story()
    var top := 34.0 if continue_button.visible else 0.0
    menu_start_button = _button(panel, "NEW GAME", Vector2(4, top), Vector2(96, 28))
    menu_start_button.pressed.connect(_request_new_game)
    var settings := _button(panel, "SETTINGS", Vector2(4, top + 34.0), Vector2(96, 28))
    settings.pressed.connect(_open_settings)
    var controls := _button(panel, "CONTROLS", Vector2(4, top + 68.0), Vector2(96, 28))
    controls.pressed.connect(_open_title_controls)
    var exit_game := _button(panel, "EXIT GAME", Vector2(4, top + 102.0), Vector2(96, 28))
    exit_game.pressed.connect(_request_title_exit)
    for entry: Button in [continue_button, menu_start_button, settings, controls, exit_game]:
        _style_title_button(entry, entry == (continue_button if continue_button.visible else menu_start_button))

    var version_label := _title_label("OFFLINE  ·  SINGLE PLAYER", "body", 7, Color("#8d99a3"), Vector2(20, 254))
    version_label.name = "OfflineNote"

    settings_panel = Panel.new()
    settings_panel.position = Vector2(275, 50)
    settings_panel.size = Vector2(175, 166)
    settings_panel.add_theme_stylebox_override("panel", panel_style)
    menu_root.add_child(settings_panel)
    var settings_title := Label.new()
    settings_title.text = "SETTINGS"
    settings_title.position = Vector2(0, 18)
    settings_title.size = Vector2(175, 22)
    settings_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    settings_title.add_theme_font_size_override("font_size", 15)
    settings_title.add_theme_color_override("font_color", Color("#f0d69c"))
    settings_panel.add_child(settings_title)
    settings_music_button = _button(settings_panel, "MUSIC: ON" if audio_manager.music_enabled else "MUSIC: OFF", Vector2(17, 54), Vector2(141, 26))
    settings_music_button.pressed.connect(_toggle_music)
    settings_sfx_button = _button(settings_panel, "SFX: ON" if audio_manager.sfx_enabled else "SFX: OFF", Vector2(17, 86), Vector2(141, 26))
    settings_sfx_button.pressed.connect(_toggle_sfx)
    var back := _button(settings_panel, "BACK", Vector2(17, 128), Vector2(141, 24))
    back.pressed.connect(_close_title_subpanel)
    settings_panel.visible = false

    title_controls_panel = Panel.new()
    title_controls_panel.position = Vector2(275, 42)
    title_controls_panel.size = Vector2(175, 184)
    title_controls_panel.add_theme_stylebox_override("panel", panel_style)
    menu_root.add_child(title_controls_panel)
    var title_controls_heading := Label.new()
    title_controls_heading.text = "CONTROLS"
    title_controls_heading.position = Vector2(0, 12)
    title_controls_heading.size = Vector2(175, 22)
    title_controls_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title_controls_heading.add_theme_font_size_override("font_size", 14)
    title_controls_heading.add_theme_color_override("font_color", Color("#f0d69c"))
    title_controls_panel.add_child(title_controls_heading)
    var title_controls_text := Label.new()
    title_controls_text.text = "MOVE   WASD / ARROW KEYS / LEFT STICK\nMELEE   SPACE / MELEE BUTTON\nDODGE   SHIFT / DODGE BUTTON\nFIRE   F / FIRE BUTTON\nVIGOR   Q / VIGOR BUTTON\nINTERACT   E / TOUCH PROMPT\nPAUSE   ESC / ANDROID BACK"
    title_controls_text.position = Vector2(10, 40)
    title_controls_text.size = Vector2(155, 112)
    title_controls_text.add_theme_font_size_override("font_size", 7)
    title_controls_text.add_theme_color_override("font_color", Color("#e6dcc6"))
    title_controls_panel.add_child(title_controls_text)
    var controls_back := _button(title_controls_panel, "BACK", Vector2(17, 150), Vector2(141, 24))
    controls_back.pressed.connect(_close_title_subpanel)
    title_controls_panel.visible = false

    title_exit_panel = Panel.new()
    title_exit_panel.position = Vector2(275, 70)
    title_exit_panel.size = Vector2(175, 126)
    title_exit_panel.add_theme_stylebox_override("panel", panel_style)
    menu_root.add_child(title_exit_panel)
    var exit_heading := Label.new()
    exit_heading.text = "CONFIRM"
    exit_heading.position = Vector2(0, 12)
    exit_heading.size = Vector2(175, 20)
    exit_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    exit_heading.add_theme_font_size_override("font_size", 13)
    exit_heading.add_theme_color_override("font_color", Color("#f0d69c"))
    title_exit_panel.add_child(exit_heading)
    title_confirm_message = Label.new()
    title_confirm_message.position = Vector2(10, 42)
    title_confirm_message.size = Vector2(155, 28)
    title_confirm_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title_confirm_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    title_confirm_message.add_theme_font_size_override("font_size", 8)
    title_confirm_message.add_theme_color_override("font_color", Color("#e6dcc6"))
    title_exit_panel.add_child(title_confirm_message)
    title_confirm_button = _button(title_exit_panel, "CONFIRM", Vector2(10, 84), Vector2(72, 24))
    title_confirm_button.pressed.connect(_confirm_title_action)
    var exit_cancel := _button(title_exit_panel, "CANCEL", Vector2(93, 84), Vector2(72, 24))
    exit_cancel.pressed.connect(_cancel_title_exit)
    title_exit_panel.visible = false

func _title_label(value: String, kind: String, size: int, color: Color, at: Vector2) -> Label:
    var label := Label.new()
    label.text = value
    label.position = at
    label.add_theme_font_override("font", HudArt.font(kind))
    label.add_theme_font_size_override("font_size", size)
    label.add_theme_color_override("font_color", color)
    label.add_theme_color_override("font_outline_color", HudArt.INK)
    label.add_theme_constant_override("outline_size", 3)
    menu_root.add_child(label)
    return label

func _style_title_button(button: Button, primary: bool) -> void:
    for state in ["normal", "hover", "pressed", "focus"]:
        var box := StyleBoxFlat.new()
        var gold: bool = primary != (state == "pressed")
        box.bg_color = Color("#b8893e") if gold else Color("#1b2a42", 0.94)
        box.border_color = Color("#d9b36a") if gold else Color("#b8893e")
        box.set_border_width_all(1)
        box.set_corner_radius_all(5)
        box.corner_detail = 1
        if state == "focus":
            box.draw_center = false
        button.add_theme_stylebox_override(state, box)
    var ink := HudArt.INK if primary else Color("#ede3c8")
    for slot in ["font_color", "font_hover_color", "font_focus_color"]:
        button.add_theme_color_override(slot, ink)
    button.add_theme_color_override("font_pressed_color", Color("#ede3c8") if primary else HudArt.INK)
    button.add_theme_font_override("font", HudArt.font("bold"))

func _open_3d_preview(district: int = 0) -> void:
    if get_tree().root.has_node("LoadingScreen"):
        return
    var loading := LoadingScreen.new()
    loading.setup(district, "res://scenes/roguelite_stage_3d.tscn")
    get_tree().root.add_child(loading)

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

func _has_valid_continue_save() -> bool:
    var profile: Dictionary = RogueliteProfileStore.load_profile(ROGUELITE_PROFILE_PATH, RogueliteRun.SAVE_VERSION)
    if profile.is_empty():
        return false
    var model: RefCounted = RogueliteRun.new()
    return bool(model.call("load_checkpoint_data", profile))

func _remove_roguelite_profile() -> void:
    for path in [ROGUELITE_PROFILE_PATH, ROGUELITE_PROFILE_PATH + ".bak", ROGUELITE_PROFILE_PATH + ".tmp"]:
        if FileAccess.file_exists(path):
            DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func _request_new_game() -> void:
    if _has_valid_continue_save():
        title_confirm_action = "new_game"
        title_confirm_message.text = "Start a new campaign? The current Continue save will be deleted."
        title_confirm_button.text = "NEW GAME"
        _show_title_subpanel(title_exit_panel)
    else:
        _start_new_game()

func _start_new_game() -> void:
    _remove_roguelite_profile()
    Story.reset()
    _open_office()

func _open_office() -> void:
    get_tree().change_scene_to_file("res://scenes/office.tscn")

## A story that can still be resumed from the office, with no run save to load.
func _has_open_story() -> bool:
    var state: Dictionary = Story.load_state()
    return bool(state["started"]) and str(state["ending"]) != "collapse"

func _continue_game() -> void:
    if _has_valid_continue_save():
        var profile: Dictionary = RogueliteProfileStore.load_profile(ROGUELITE_PROFILE_PATH, RogueliteRun.SAVE_VERSION)
        var saved_run: RefCounted = RogueliteRun.new()
        saved_run.call("load_checkpoint_data", profile)
        _open_3d_preview(int(saved_run.get("stage_index")))
    elif _has_open_story():
        _open_office()
    else:
        continue_button.visible = false

func _open_title_controls() -> void:
    _show_title_subpanel(title_controls_panel)

func _request_title_exit() -> void:
    title_confirm_action = "exit"
    title_confirm_message.text = "Close EMBERWILD: Riftbound?"
    title_confirm_button.text = "EXIT"
    _show_title_subpanel(title_exit_panel)

func _confirm_title_action() -> void:
    var action := title_confirm_action
    title_confirm_action = ""
    if action == "new_game":
        _start_new_game()
    elif action == "exit":
        get_tree().quit()

func _cancel_title_exit() -> void:
    title_confirm_action = ""
    _show_title_subpanel(title_menu_panel)

func _show_title_subpanel(target: Panel) -> void:
    title_menu_panel.visible = target == title_menu_panel
    settings_panel.visible = target == settings_panel
    title_controls_panel.visible = target == title_controls_panel
    title_exit_panel.visible = target == title_exit_panel

func _open_settings() -> void:
    _show_title_subpanel(settings_panel)

func _close_title_subpanel() -> void:
    _show_title_subpanel(title_menu_panel)

func _close_settings() -> void:
    _close_title_subpanel()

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
        if Input.is_action_just_pressed("fire"):
            fire_weapon()
        if Input.is_action_just_pressed("volt"):
            cast_volt()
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
    if is_instance_valid(visual_world):
        visual_world.queue_redraw()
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
    movement_joystick.visible = true
    combat_touch_layer.visible = true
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
    movement_joystick.visible = false
    combat_touch_layer.visible = false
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
    audio_manager.play_sfx("fire")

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
    audio_manager.play_sfx("volt")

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

func _on_campaign_joystick_changed(value: Vector2) -> void:
    if is_instance_valid(player):
        player.touch_direction = value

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
    var music_caption := "MUSIC: ON" if enabled else "MUSIC: OFF"
    if is_instance_valid(music_button):
        music_button.text = music_caption
    if is_instance_valid(settings_music_button):
        settings_music_button.text = music_caption
    music_setting = enabled
    _save_progress()

func _toggle_inventory() -> void:
    inventory_panel.visible = not inventory_panel.visible
    if inventory_panel.visible:
        inventory_details.text = "FIELD INVENTORY\nBiome: %s\nEssence: %d (+%d)\nWood: %d   Potions: %d\nCamp Lv.%d   Blade Lv.%d\n\nPotion: 3 essence + 2 wood" % [biome_name, banked_essence, run_essence, wood, potions, camp_level, weapon_level]

func _toggle_sfx() -> void:
    var enabled: bool = not audio_manager.sfx_enabled
    audio_manager.set_sfx_enabled(enabled)
    var sfx_caption := "SFX: ON" if enabled else "SFX: OFF"
    if is_instance_valid(sfx_button):
        sfx_button.text = sfx_caption
    if is_instance_valid(settings_sfx_button):
        settings_sfx_button.text = sfx_caption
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
    # Environment rendering is handled by VisualWorld; this node owns gameplay state.
    pass
