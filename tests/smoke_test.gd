extends SceneTree

var failures: Array[String] = []

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var script_paths: Array[String] = [
        "res://scripts/game.gd",
        "res://scripts/player.gd",
        "res://scripts/enemy.gd",
        "res://scripts/pickup.gd",
        "res://scripts/audio_manager.gd",
        "res://scripts/save_system.gd"
    ]
    for script_path: String in script_paths:
        var script_resource: GDScript = load(script_path)
        if script_resource == null:
            _expect(false, "Script loads: " + script_path)
            continue
        var parse_result: Error = script_resource.reload()
        _expect(parse_result == OK, "Script parses: " + script_path)
    if not failures.is_empty():
        for failure: String in failures:
            push_error(failure)
        quit(1)
        return

    var packed_scene: PackedScene = load("res://scenes/main.tscn")
    _expect(packed_scene != null, "Main scene can be loaded")
    if packed_scene == null:
        quit(1)
        return

    var game: Node = packed_scene.instantiate()
    root.add_child(game)
    await process_frame
    await process_frame

    var player: Node = game.get("player")
    _expect(player != null, "Player is created on startup")
    _expect(game.get("audio_manager") != null, "Audio manager is created on startup")
    _expect(int(game.get("phase")) == 0, "Game starts in camp phase")

    game.set("banked_essence", 100)
    game.set("wood", 100)

    var initial_health: int = int(player.get("max_health"))
    game.call("upgrade_camp")
    _expect(int(player.get("max_health")) == initial_health + 10, "Camp upgrade increases maximum health")

    var initial_weapon_level: int = int(game.get("weapon_level"))
    game.call("craft_blade")
    _expect(int(game.get("weapon_level")) == initial_weapon_level + 1, "Blade crafting advances weapon level")

    var initial_potions: int = int(game.get("potions"))
    game.call("craft_potion")
    _expect(int(game.get("potions")) == initial_potions + 1, "Potion crafting creates one potion")

    game.call("start_expedition")
    _expect(int(game.get("phase")) == 1, "Expedition can be started")
    player.set("health", 10)
    game.call("use_potion")
    _expect(int(player.get("health")) == 40, "Potion restores 30 health")
    _expect(int(game.get("potions")) == initial_potions, "Potion use consumes one potion")

    game.call("return_to_camp")
    _expect(int(game.get("phase")) == 0, "Expedition can return to camp")
    await process_frame
    _expect(FileAccess.file_exists("user://emberwild_save.json"), "Returning to camp writes a local save")

    game.queue_free()
    await process_frame

    if failures.is_empty():
        print("EMBERWILD smoke tests passed.")
        quit(0)
    else:
        for failure in failures:
            push_error(failure)
        quit(1)

func _expect(condition: bool, description: String) -> void:
    if condition:
        print("PASS: ", description)
    else:
        failures.append("FAIL: " + description)
