extends SceneTree

const Arsenal = preload("res://scripts/infinite_arsenal.gd")
const RunPickup = preload("res://scripts/roguelite_item_pickup_3d.gd")
var failures: Array[String] = []

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var script_paths: Array[String] = [
        "res://scripts/game.gd",
        "res://scripts/roguelite_run.gd",
        "res://scripts/infinite_arsenal.gd",
        "res://scripts/roguelite_item_pickup_3d.gd",
        "res://scripts/infinite_arsenal.gd",
        "res://scripts/roguelite_item_pickup_3d.gd",
        "res://scripts/roguelite_stage_3d.gd",
        "res://scripts/roguelite_pickup_3d.gd",
        "res://scripts/cloudreach_archive_zone.gd",
        "res://scripts/player.gd",
        "res://scripts/enemy.gd",
        "res://scripts/pickup.gd",
        "res://scripts/audio_manager.gd",
        "res://scripts/save_system.gd",
        "res://scripts/projectile.gd",
        "res://scripts/visual_world.gd",
        "res://scripts/visual_slice_3d.gd",
        "res://scripts/analog_joystick.gd",
        "res://scripts/touch_action_pad.gd",
        "res://scripts/ldtk_layout_loader.gd",
        "res://scripts/title_backdrop.gd",
        "res://scripts/enemy_3d.gd",
        "res://scripts/projectile_3d.gd",
        "res://scripts/addon_lab.gd"
    ]
    for script_path: String in script_paths:
        var script_resource: GDScript = load(script_path)
        if script_resource == null:
            _expect(false, "Script loads: " + script_path)
            continue
        var parse_result: Error = script_resource.reload()
        _expect(parse_result == OK, "Script parses: " + script_path)

    _expect(RunPickup.can_magnetize("currency") and RunPickup.can_magnetize("health") and RunPickup.can_magnetize("ammo") and RunPickup.can_magnetize("salts") and RunPickup.can_magnetize("boss_sigil"), "Combat resources and rewards use pickup magnet attraction")
    _expect(not RunPickup.can_magnetize("firearm") and not RunPickup.can_magnetize("vigor"), "Firearm and Vigor drops stay in place for deliberate swap interaction")
    _expect(is_equal_approx(RunPickup.magnet_speed_for_distance(3.4), 5.0) and RunPickup.magnet_speed_for_distance(0.2) > RunPickup.magnet_speed_for_distance(2.0), "Pickup magnet accelerates smoothly as loot approaches the player")

    var run_model_script: GDScript = load("res://scripts/roguelite_run.gd")
    if run_model_script != null:
        var legacy_profile_model: RefCounted = run_model_script.new()
        legacy_profile_model.call("load_checkpoint_data", {"profile_version": 1, "stage_index": 2, "checkpoint_room_id": "checkpoint", "banked_currency": 900})
        _expect(str(legacy_profile_model.get("current_room_id")) == "entrance" and int(legacy_profile_model.get("stage_index")) == 0, "Legacy pre-v2 profile cannot send a fresh run to an unearned checkpoint")
        _expect(int(legacy_profile_model.get("banked_currency")) == 0 and not bool(legacy_profile_model.get("checkpoint_activated")), "Legacy profile reset clears stale checkpoint and pre-1.0 progression")
        legacy_profile_model.set("banked_currency", 500)
        legacy_profile_model.get("permanent_upgrades")["vitality"] = 3
        legacy_profile_model.call("load_checkpoint_data", {"profile_version": 7, "save_point_id": "checkpoint", "current_room_id": "checkpoint", "checkpoint_room_id": "checkpoint", "checkpoint_activated": false, "banked_currency": 50})
        _expect(str(legacy_profile_model.get("current_room_id")) == "entrance" and int(legacy_profile_model.get("banked_currency")) == 0, "An unactivated SAFE snapshot is rejected and the campaign resets")
        legacy_profile_model.call("collect_run_currency", 7)
        legacy_profile_model.call("die_and_reset_run")
        _expect(str(legacy_profile_model.get("current_room_id")) == "entrance", "Death before first checkpoint restarts at the stage entrance")
        var weapon_upgrade_model: RefCounted = run_model_script.new()
        weapon_upgrade_model.call("begin_run", 424241, 0)
        _expect(weapon_upgrade_model.call("add_run_item", "broadsider_pistol"), "First firearm slot can be acquired")
        _expect(weapon_upgrade_model.call("add_run_item", "machine_gun"), "Second firearm slot can be acquired")
        _expect(weapon_upgrade_model.call("add_run_item", "rpg"), "A third firearm can be collected into the campaign collection")
        weapon_upgrade_model.call("equip_firearm", "broadsider_pistol")
        weapon_upgrade_model.call("equip_firearm", "machine_gun")
        _expect(weapon_upgrade_model.call("equip_firearm", "rpg", 0), "A newly collected firearm can replace either equipped slot")
        _expect(weapon_upgrade_model.get("equipped_firearms").size() == 2 and weapon_upgrade_model.get("equipped_firearms")[0] == "rpg" and weapon_upgrade_model.get("run_items").size() == 3, "Collection retains all three guns while combat loadout stays capped at two")
        weapon_upgrade_model.call("collect_run_currency", 430)
        weapon_upgrade_model.call("travel_to", "combat_01")
        weapon_upgrade_model.call("travel_to", "junction")
        weapon_upgrade_model.call("travel_to", str(weapon_upgrade_model.get("merchant_room_id")))
        _expect(not weapon_upgrade_model.call("purchase_weapon_upgrade", "broadsider_pistol"), "Travelling merchants cannot upgrade firearms")
        weapon_upgrade_model.call("travel_to", "elite")
        weapon_upgrade_model.call("travel_to", "checkpoint")
        weapon_upgrade_model.call("activate_checkpoint")
        weapon_upgrade_model.call("travel_to", "guardian")
        weapon_upgrade_model.call("secure_boss_rewards")
        weapon_upgrade_model.call("travel_to", "rift_sanctum")
        _expect(weapon_upgrade_model.call("purchase_weapon_upgrade", "broadsider_pistol"), "Sanctum armory upgrades an owned firearm using banked currency")
        _expect(int(weapon_upgrade_model.get("weapon_upgrades").get("broadsider_pistol")) == 1 and int(weapon_upgrade_model.get("banked_currency")) == 310, "Firearm upgrade rank and 120 banked-currency cost are applied")
        var weapon_upgrade_save: Dictionary = weapon_upgrade_model.call("checkpoint_save_data")
        var weapon_upgrade_continue: RefCounted = run_model_script.new()
        weapon_upgrade_continue.call("load_checkpoint_data", weapon_upgrade_save)
        _expect(int(weapon_upgrade_continue.get("weapon_upgrades").get("broadsider_pistol")) == 1, "Sanctum armory rank persists through Continue")

        var run_model: RefCounted = run_model_script.new()
        run_model.call("begin_run", 424242, 0)
        _expect(run_model.get("rooms").size() == 9, "Roguelite stage graph creates eight traversal regions plus the post-boss sanctum")
        var first_shop: String = str(run_model.get("merchant_room_id"))
        _expect(first_shop in ["west_gallery", "east_foundry"], "Merchant is assigned to a valid branch socket")
        var first_graph: Array = run_model.get("rooms").duplicate(true)
        var first_miniboss_room := str(run_model.get("miniboss_room_id"))
        run_model.call("begin_run", 424242, 0)
        _expect(str(run_model.get("merchant_room_id")) == first_shop, "Same run seed reproduces merchant placement")
        var miniboss_reward_model: RefCounted = run_model_script.new()
        miniboss_reward_model.call("begin_run", 424243, 0)
        miniboss_reward_model.set("current_room_id", "elite")
        _expect(miniboss_reward_model.call("claim_miniboss_vigor_reward"), "First miniboss defeat claims the district's one-time Vigor reward")
        _expect(not miniboss_reward_model.call("claim_miniboss_vigor_reward"), "A respawned miniboss cannot claim a second Vigor reward")
        miniboss_reward_model.call("reroll_stage_content")
        _expect(bool(miniboss_reward_model.get("miniboss_vigor_claimed")), "SAFE rest preserves the one-time miniboss Vigor reward flag")
        _expect(not run_model.call("travel_to", "guardian"), "Stage graph blocks travel across disconnected room edges")
        _expect(run_model.call("collect_run_currency", 30) == 30, "Enemy reward adds temporary run currency")
        _expect(run_model.call("spend_run_currency", 12), "Merchant transaction spends available run currency")
        _expect(int(run_model.get("run_currency")) == 18, "Run currency balance updates after purchase")
        run_model.call("add_run_item", "volt_coil")
        _expect(run_model.call("travel_to", "combat_01"), "Entrance connects to the first combat room")
        _expect(run_model.call("travel_to", "junction"), "Junction is reachable from the first combat room")
        var branch: String = first_shop
        _expect(run_model.call("travel_to", branch), "Randomized merchant branch remains reachable")
        _expect(run_model.call("buy_shop_item", 5, "brass_rounds"), "Merchant sells run items for temporary currency")
        _expect(int(run_model.get("run_currency")) == 13, "Shop purchase deducts its price from run currency")
        _expect(run_model.call("travel_to", "elite"), "Merchant branch reconnects to the elite route")
        _expect(run_model.call("travel_to", "checkpoint"), "Elite route reconnects to the checkpoint")
        _expect(run_model.call("activate_checkpoint"), "Checkpoint banks run currency")
        run_model.call("collect_run_currency", 100)
        _expect(run_model.call("activate_checkpoint"), "SAFE can bank additional currency after clearing containers")
        _expect(int(run_model.get("banked_currency")) == 113 and int(run_model.get("run_currency")) == 0, "Checkpoint converts temporary currency into banked currency")
        var previous_miniboss_room := str(run_model.get("miniboss_room_id"))
        run_model.call("reroll_stage_content")
        _expect(str(run_model.get("miniboss_room_id")) != previous_miniboss_room, "SAFE rest relocates the roaming miniboss to a different valid room")
        _expect(int(run_model.call("permanent_upgrade_cost", "vitality")) == 100 and int(run_model.call("permanent_upgrade_cost", "salt_capacity")) == 100, "HP and Salt capacity begin at 100 banked currency")
        _expect(int(run_model.call("permanent_upgrade_cost", "shield")) == 200, "Shield starts at exactly double the HP or Salt upgrade cost")
        _expect(run_model.call("purchase_permanent_upgrade", "vitality"), "SAFE permits the first HP upgrade at its calculated price")
        _expect(int(run_model.get("permanent_upgrades").get("vitality")) == 1 and int(run_model.get("banked_currency")) == 13, "HP upgrade adds one rank and deducts 100 banked currency")
        _expect(int(run_model.call("permanent_upgrade_cost", "vitality")) == 160 and int(run_model.call("permanent_upgrade_cost", "salt_capacity")) == 100, "HP and Salt upgrade costs rise independently by rank")
        _expect(not run_model.call("purchase_permanent_upgrade", "salt_capacity"), "Insufficient banked currency prevents a second stat upgrade")
        _expect(not run_model.call("purchase_permanent_upgrade", "shield"), "Shield cannot be upgraded without 200 banked currency")
        _expect(not run_model.call("purchase_permanent_upgrade", "edge") and not run_model.call("purchase_permanent_upgrade", "ward"), "SAFE exposes only HP, Salt capacity and Shield stats")
        _expect(not run_model.call("purchase_permanent_upgrade", "voltage", 10), "Checkpoint cannot purchase special skill mastery")
        run_model.call("add_run_item", "broadsider_pistol")
        run_model.call("add_run_item", "shock_jockey")
        run_model.call("equip_firearm", "broadsider_pistol")
        run_model.call("equip_vigor", "shock_jockey")
        run_model.call("add_run_item", "possession")
        run_model.call("add_run_item", "devils_kiss")
        run_model.set("current_room_id", "guardian")
        _expect(not run_model.call("equip_vigor", "possession", 0), "Vigor loadout cannot be changed during an encounter")
        run_model.set("current_room_id", "checkpoint")
        _expect(run_model.call("equip_vigor", "possession"), "SAFEZONE can equip a second collected Vigor")
        _expect(run_model.call("equip_vigor", "devils_kiss", 0), "SAFEZONE can replace either equipped Vigor slot")
        _expect(run_model.get("equipped_vigors").size() == 2 and run_model.get("run_items").filter(func(id: String) -> bool: return id in ["shock_jockey", "possession", "devils_kiss"]).size() == 3, "Vigor collection retains every unlock while combat loadout remains capped at two")
        _expect(run_model.call("equip_vigor_from_pickup", "shock_jockey", 1), "A newly collected Vigor can replace a selected slot during a run like a firearm pickup")
        _expect(run_model.get("equipped_vigors").size() == 2 and run_model.get("equipped_vigors")[1] == "shock_jockey", "Vigor pickup swapping preserves the two-slot limit and collection")
        var checkpoint_data: Dictionary = run_model.call("checkpoint_save_data")
        _expect(checkpoint_data.get("run_items", []).has("broadsider_pistol") and checkpoint_data.get("run_items", []).has("shock_jockey"), "SAFE snapshot includes the acquired weapon and power loadout")
        _expect(int(checkpoint_data.get("profile_version", 0)) == 8 and str(checkpoint_data.get("save_point_id")) == "checkpoint" and bool(checkpoint_data.get("checkpoint_activated")), "Checkpoint profile v8 records the explicit save point and separate two-slot loadouts")
        _expect(int(checkpoint_data.get("banked_currency", -1)) == 13, "Checkpoint save data contains secured currency")
        run_model.call("collect_run_currency", 99)
        run_model.call("add_run_item", "temporary_blade")
        run_model.call("die_and_reset_run")
        _expect(int(run_model.get("run_currency")) == 0 and run_model.get("run_items").is_empty(), "Death discards unbanked currency and temporary run items")
        _expect(int(run_model.get("banked_currency")) == 0, "Death wipes even banked currency")
        _expect(int(run_model.get("permanent_upgrades").get("vitality")) == 0, "Death wipes permanent upgrades")
        _expect(int(run_model.get("stage_index")) == 0 and str(run_model.get("current_room_id")) == "entrance", "Death restarts the campaign at Cloudreach entrance")
        run_model.call("load_checkpoint_data", checkpoint_data)
        _expect(int(run_model.get("banked_currency")) == 13 and int(run_model.get("permanent_upgrades").get("vitality")) == 1, "Quitting and continuing restores secured currency and permanent upgrades")
        _expect(int(run_model.get("seed_value")) == int(checkpoint_data.get("seed_value")), "Safe-point continue restores the same seed and room randomization")
        _expect(run_model.get("run_items").has("broadsider_pistol") and run_model.get("run_items").has("shock_jockey"), "Continue restores the saved weapon and power inventory")
        run_model.call("travel_to", "elite")
        run_model.call("travel_to", "checkpoint")
        run_model.call("travel_to", "guardian")
        _expect(not run_model.call("travel_to", "rift_sanctum"), "Post-boss skill sanctum remains locked while the guardian lives")
        run_model.call("secure_boss_rewards")
        _expect(int(run_model.get("boss_skill_points")) == 0, "Boss defeat drops a Sigil instead of auto-crediting the point")
        _expect(run_model.call("collect_boss_skill_point"), "Collecting the boss Sigil grants one Sanctum skill point")
        run_model.call("secure_boss_rewards")
        _expect(not run_model.call("collect_boss_skill_point") and int(run_model.get("boss_skill_points")) == 1, "A boss Sigil can only be claimed once")
        _expect(bool(run_model.get("boss_defeated")), "Boss defeat becomes a persistent world-state flag")
        _expect(not run_model.call("can_save_here"), "Boss defeat alone is not a save point before entering the Sanctum")
        _expect(run_model.call("travel_to", "rift_sanctum"), "Boss victory opens the dedicated Sanctum save zone")
        var boss_profile: Dictionary = run_model.call("checkpoint_save_data")
        _expect(str(boss_profile.get("save_point_id")) == "rift_sanctum", "Post-boss Sanctum records a distinct save point")
        run_model.call("load_checkpoint_data", boss_profile)
        _expect(bool(run_model.get("boss_defeated")) and str(run_model.get("current_room_id")) == "rift_sanctum", "App-style continue resumes inside the post-boss Sanctum")
        run_model.call("travel_to", "elite")
        run_model.call("travel_to", "checkpoint")
        run_model.call("travel_to", "guardian")
        _expect(run_model.call("travel_to", "rift_sanctum"), "Defeating the guardian opens the dedicated skill sanctum")
        _expect(run_model.call("purchase_special_upgrade", "voltage", 1), "Special ability mastery spends one boss-earned sigil in the post-boss sanctum")
        _expect(int(run_model.get("boss_skill_points")) == 0, "Sanctum mastery consumes the boss sigil instead of banked currency")
        _expect(not run_model.call("purchase_permanent_upgrade", "vitality"), "Baseline stats cannot be purchased in the special skill sanctum")
        _expect(run_model.call("complete_stage"), "Completing the post-boss sanctum unlocks the next district")
        _expect(int(run_model.get("stage_index")) == 1 and str(run_model.get("current_room_id")) == "entrance", "Stage transition enters Gilded Ward at its entrance")
        run_model.call("collect_run_currency", 40)
        run_model.call("die_and_reset_run")
        _expect(int(run_model.get("stage_index")) == 0 and int(run_model.get("banked_currency")) == 0 and int(run_model.get("permanent_upgrades").get("voltage")) == 0, "Death on a later stage wipes the entire campaign, including Sanctum mastery")

    var layout_loader_script: GDScript = load("res://scripts/ldtk_layout_loader.gd")
    if layout_loader_script != null:
        var layout_loader: Node3D = Node3D.new()
        layout_loader.set_script(layout_loader_script)
        root.add_child(layout_loader)
        var layout_loaded: bool = layout_loader.call("load_layout", "res://tests/fixtures/cloudreach_layout.json")
        _expect(layout_loaded, "LDtk layout manifest loads in Godot")
        _expect(layout_loader.get_child_count() == 3, "LDtk importer creates Ground, Collision and Landmarks layers")
        _expect(layout_loader.get("entity_markers").size() == 1, "LDtk importer preserves named gameplay markers")
        var collision_layer: Node3D = layout_loader.get_node_or_null("Collision")
        _expect(collision_layer != null and collision_layer.get_child_count() == 1 and collision_layer.get_child(0) is StaticBody3D, "LDtk Collision tiles become physical 3D blockers")
        layout_loader.free()
        await process_frame


    var addon_lab_scene: PackedScene = load("res://scenes/addon_lab.tscn")
    _expect(addon_lab_scene != null, "Add-on Lab scene can be loaded")
    if addon_lab_scene != null:
        var lab: Node3D = addon_lab_scene.instantiate()
        root.add_child(lab)
        await process_frame
        _expect(lab.get_node_or_null("LabCamera") is Camera3D, "Add-on Lab has an orthographic 3D camera")
        _expect(lab.get_node_or_null("DaiconActorCompatibilityProxy") is CharacterBody3D, "Daicon compatibility bay has a real 3D physics actor")
        _expect(lab.get_node_or_null("Node25D_Concept/BillboardActorSprite") is Sprite3D, "Official 2.5D concept bay creates a billboard Sprite3D actor")
        _expect(lab.get("addon_status") is Label, "Add-on Lab reports optional plugin detection")
        _expect(lab.get_child_count() > 10, "TileMapLayer3D baked-tile proxy creates physical tile test geometry")
        lab.free()
        await process_frame

    if not failures.is_empty():
        for failure: String in failures:
            push_error(failure)
        quit(1)
        return

    var breakable_script: GDScript = load("res://scripts/breakable_prop_3d.gd")
    _expect(breakable_script != null, "Breakable prop script parses")
    var roguelite_scene: PackedScene = load("res://scenes/roguelite_stage_3d.tscn")
    _expect(roguelite_scene != null, "Cloudreach roguelite stage scene loads")
    if roguelite_scene != null:
        var roguelite: Node3D = roguelite_scene.instantiate()
        root.add_child(roguelite)
        await process_frame
        await process_frame
        _expect(roguelite.get("run_model") != null, "Playable stage creates a persistent run model")
        _expect(roguelite.get("player") is CharacterBody3D, "Playable stage creates the 3D Pathfinder")
        _expect(roguelite.get("room_gate_areas").size() == 7, "Cloudreach builds only seven overworld region sensors; Sanctum is portal-loaded")
        _expect(roguelite.get_node_or_null("CloudreachStageWorld") is Node3D, "Cloudreach builds a stationary 3D stage world")
        _expect(roguelite.get("active_room_id") == "entrance", "New run starts in the safe entrance room")
        _expect(roguelite.get("run_hud") is Label, "Roguelite HUD displays stage and two-currency state")
        _expect(roguelite.get("shop_brass_button") is Button, "Roguelite shop controls are available for merchant rooms")
        _expect(roguelite.get("audio_manager").get("sfx_players").is_empty(), "Playable roguelite stage keeps all audio playback disabled")
        var stage_camera: Camera3D = roguelite.get("camera")
        roguelite.set("current_firearm_id", "birdseye_sniper")
        roguelite.call("_process", 1.0)
        _expect(stage_camera != null and is_equal_approx(stage_camera.size, float(Arsenal.firearm("birdseye_sniper").get("camera_view_size", 17.0))), "Bird's Eye Sniper expands orthographic battlefield visibility")
        _expect(is_equal_approx(float(Arsenal.firearm("birdseye_sniper").get("projectile_lifetime", 0.0)), 3.2), "Bird's Eye Sniper projectile has extended long-range travel time")
        roguelite.set("current_firearm_id", "broadsider_pistol")
        roguelite.call("_process", 1.0)
        _expect(stage_camera != null and is_equal_approx(stage_camera.size, 17.0), "Camera smoothly returns to standard framing after leaving the sniper")
        var archive_scene: PackedScene = load("res://scenes/cloudreach_archive_zone.tscn")
        _expect(archive_scene != null, "Post-boss central refuge is a dedicated loadable PackedScene")
        var stage_player: CharacterBody3D = roguelite.get("player")
        var feedback_enemy: CharacterBody3D = CharacterBody3D.new()
        feedback_enemy.set_script(load("res://scripts/enemy_3d.gd"))
        feedback_enemy.set("game", roguelite)
        feedback_enemy.set("target", stage_player)
        roguelite.add_child(feedback_enemy)
        await process_frame
        feedback_enemy.call("take_damage", 13)
        var damage_feedback: Label3D = feedback_enemy.get("last_damage_feedback")
        _expect(damage_feedback is Label3D and damage_feedback.text == "-13", "Enemy hits create readable floating damage feedback")
        _expect(damage_feedback != null and damage_feedback.billboard == BaseMaterial3D.BILLBOARD_ENABLED and damage_feedback.no_depth_test, "Damage feedback faces the camera and stays legible over combat geometry")
        _expect(damage_feedback != null and damage_feedback.font_size <= 34 and damage_feedback.outline_size <= 4, "Floating damage numbers remain compact on mobile screens")
        feedback_enemy.queue_free()
        await process_frame
        _expect(roguelite.get("run_model").get("run_items").is_empty() and not bool(roguelite.get("fire_unlocked")) and not bool(roguelite.get("volt_unlocked")), "A fresh campaign starts with no weapons or special powers")
        _expect(float(roguelite.call("_max_shield")) == 0.0 and float(roguelite.get("shield_value")) == 0.0, "A fresh campaign starts with no Shield capacity or Shield pool")
        roguelite.get("run_model").set("current_room_id", "checkpoint")
        roguelite.get("run_model").set("banked_currency", 200)
        roguelite.call("_upgrade_shield")
        _expect(float(roguelite.call("_max_shield")) == 20.0 and float(roguelite.get("shield_value")) == 20.0, "The first SAFEZONE Shield upgrade grants the first 20 Shield capacity")
        _expect(roguelite.get("world_root").find_child("PostBossSanctumPortal", true, false) == null, "The starting area has no portal to the central refuge")
        roguelite.get("run_model").set("boss_defeated", true)
        roguelite.get("run_model").set("current_room_id", "guardian")
        roguelite.set("active_room_id", "guardian")
        roguelite.call("_build_archive_portal")
        var post_boss_portal: Node3D = roguelite.get("world_root").find_child("PostBossSanctumPortal", true, false)
        _expect(post_boss_portal != null, "Defeating the first boss creates the Sanctum portal at the boss arena")
        var portal_pier: Node3D = roguelite.get("world_root").find_child("Archive portal left pier", true, false)
        var portal_mesh_visible := false
        if portal_pier != null:
            for portal_child in portal_pier.get_children():
                if portal_child is MeshInstance3D and portal_child.visible:
                    portal_mesh_visible = true
        _expect(portal_mesh_visible, "Post-boss portal remains visible when Blender blockout meshes are hidden")
        stage_player.global_position = Vector3(0, 0.1, -152.0)
        roguelite.call("_update_interaction_target")
        _expect(str(roguelite.get("interaction_target")) == "archive_portal" and roguelite.get("interact_button").visible, "Post-boss Sanctum portal requires explicit interaction")
        roguelite.call("_interact")
        await process_frame
        _expect(bool(roguelite.get("in_archive_zone")) and roguelite.get("archive_zone") is Node3D, "Boss portal loads the central refuge as a separate scene")
        _expect(str(roguelite.get("run_model").get("current_room_id")) == "rift_sanctum" and bool(roguelite.get("run_model").call("can_save_here")), "Sanctum is the single post-boss Hub and an explicit save point")
        _expect(FileAccess.file_exists("user://emberwild_roguelite.json"), "Entering the central Hub writes a valid local checkpoint snapshot")
        _expect(roguelite.get("world_root").get_parent() == roguelite and not roguelite.get("world_root").visible, "Entering the central refuge suspends overworld rendering and physics without orphaning the scene")
        _expect(roguelite.get("archive_zone").get_node_or_null("SanctumKeeper") is Node3D and roguelite.get("archive_zone").get_node_or_null("ZoneFloor") is MeshInstance3D, "Central refuge scene contains its own architecture and NPC")
        _expect(stage_player.get_parent() == roguelite, "Player and camera persist across dedicated zone transitions")
        stage_player.global_position = Vector3(0, 0.1, 8.0)
        roguelite.call("_update_interaction_target")
        _expect(str(roguelite.get("interaction_target")) == "archive_exit", "Central refuge exit portal exposes a deliberate return interaction")
        roguelite.call("_interact")
        await process_frame
        _expect(not bool(roguelite.get("in_archive_zone")) and roguelite.get("archive_zone") == null, "Exit portal unloads the central refuge PackedScene")
        _expect(roguelite.get("world_root").get_parent() == roguelite, "Leaving the central refuge restores the overworld scene")
        _expect(stage_player.get_parent() == roguelite, "Player remains persistent after returning from the refuge")
        _expect(str(roguelite.get("run_model").get("current_room_id")) == "guardian", "Leaving the Hub returns the campaign to the boss-side overworld")
        roguelite.get("run_model").set("boss_defeated", false)
        roguelite.get("run_model").set("current_room_id", "junction")
        roguelite.set("active_room_id", "junction")
        roguelite.call("_on_region_body_entered", stage_player, "combat_01")
        await process_frame
        _expect(roguelite.get("active_room_id") == "combat_01", "Physical gate transition enters the first combat room")
        _expect(roguelite.get("enemies").size() == 3, "First promenade patrol spawns three test enemies")
        var environmental_enemy: Node3D = roguelite.get("enemies")[0]
        _expect(bool(environmental_enemy.get("spawn_locked")), "Room enemies enter through a short environmental reveal before combat AI")
        _expect(environmental_enemy.has_method("begin_environmental_spawn"), "Enemy supports an authored cover-to-combat spawn animation")
        _expect(environmental_enemy.global_position.distance_to(stage_player.global_position) > 5.0, "Environmental spawn positions keep enemies out of the player's immediate space")
        _expect(roguelite.get("breakable_props").size() >= 10, "Cloudreach places destructible urns and supply crates along the route")
        _expect(not roguelite.get("run_drops").any(func(drop: Node3D) -> bool: return is_instance_valid(drop) and str(drop.get("item_kind")) == "firearm" and drop.global_position.distance_to(Vector3.ZERO) < 10.0), "New runs do not place a fixed weapon cache at the entrance")
        var loot_rng: RandomNumberGenerator = roguelite.get("stage_rng")
        var loot_seed := int(roguelite.get("run_model").get("seed_value"))
        var container_records: Array = roguelite.get("stage_container_records")
        _expect(container_records.size() == 14 and roguelite.get("breakable_props").size() == 14, "Every run generates fourteen randomized destructible containers")
        var seen_drops: Array[String] = []
        for record in container_records:
            seen_drops.append(str(record.get("drop_kind")))
        _expect(not seen_drops.has("firearm") and seen_drops.has("salts") and seen_drops.any(func(kind: String) -> bool: return kind.begins_with("ammo_")) and not seen_drops.has("vigor") and not seen_drops.has("volt"), "Containers drop typed ammo, Salts and supplies but never firearms or Vigors")
        var first_record: Dictionary = container_records[0]
        loot_rng.seed = loot_seed
        roguelite.call("_populate_stage_loot")
        var repeat_record: Dictionary = roguelite.get("stage_container_records")[0]
        _expect(first_record.get("position").is_equal_approx(repeat_record.get("position")) and str(first_record.get("drop_kind")) == str(repeat_record.get("drop_kind")), "Identical run seeds reproduce randomized container positions and contents")
        loot_rng.seed = loot_seed + 1
        roguelite.call("_populate_stage_loot")
        var alternate_record: Dictionary = roguelite.get("stage_container_records")[0]
        _expect(not first_record.get("position").is_equal_approx(alternate_record.get("position")) or str(first_record.get("drop_kind")) != str(alternate_record.get("drop_kind")), "Different run seeds randomize container positions and contents")
        var boss_test: CharacterBody3D = CharacterBody3D.new()
        boss_test.set_script(load("res://scripts/enemy_3d.gd"))
        boss_test.is_boss = true
        boss_test.game = roguelite
        boss_test.target = stage_player
        boss_test.position = Vector3(0, 0, -150)
        roguelite.add_child(boss_test)
        await process_frame
        _expect(boss_test.get_node_or_null("Warden helm") is MeshInstance3D and boss_test.get_node_or_null("Left pauldron") is MeshInstance3D and boss_test.get_node_or_null("Rift heart") is MeshInstance3D and boss_test.get_node_or_null("Warden cleaver blade") is MeshInstance3D, "Rift Warden uses a distinct armored boss silhouette")
        boss_test.queue_free()
        _expect(roguelite.get("fire_unlocked") == false and roguelite.get("volt_unlocked") == false, "A new run starts with melee only")
        _expect(roguelite.get_node_or_null("CloudreachStageWorld").find_child("TRAVELLING_MERCHANT_STALL", true, false) != null, "Randomized merchant room builds a recognizable supply stall")
        var test_prop: Node3D = roguelite.get("breakable_props")[0]
        var stage_player_for_props: CharacterBody3D = roguelite.get("player")
        stage_player_for_props.global_position = test_prop.global_position + Vector3(0, 0, 1.4)
        roguelite.set("player_facing", Vector3(0, 0, -1))
        roguelite.set("melee_cooldown", 0.0)
        roguelite.call("perform_melee")
        await process_frame
        _expect(not is_instance_valid(test_prop), "One melee strike destroys an urn or crate")
        _expect(roguelite.get("breakable_props").size() < 14, "Destroyed containers are removed from the active prop registry")

        var projectile_prop: Node3D = roguelite.get("breakable_props")[0]
        var prop_bolt: Node3D = Node3D.new()
        prop_bolt.set_script(load("res://scripts/projectile_3d.gd"))
        prop_bolt.game = roguelite
        prop_bolt.direction = Vector3.ZERO
        prop_bolt.speed = 0.0
        roguelite.add_child(prop_bolt)
        prop_bolt.global_position = projectile_prop.global_position + Vector3(0, 0.45, 0)
        prop_bolt.call("_physics_process", 0.016)
        await process_frame
        _expect(not is_instance_valid(projectile_prop), "Rift Pistol projectile destroys urns and crates in one hit")
        _expect(roguelite.get("interact_button") is Button, "Mobile UI provides a dedicated contextual interact button")
        _expect(not roguelite.get("interaction_panel").visible, "Merchant and safe-zone menus remain closed until interaction")
        var model: RefCounted = roguelite.get("run_model")
        var merchant_id := str(model.get("merchant_room_id"))
        model.set("current_room_id", merchant_id)
        roguelite.call("_enter_room", merchant_id, true)
        var merchant_position := Vector3(-24, 0, -77.8) if merchant_id == "west_gallery" else Vector3(24, 0, -77.8)
        stage_player_for_props.global_position = merchant_position
        roguelite.call("_update_interaction_target")
        _expect(roguelite.get("interact_button").visible and not roguelite.get("shop_brass_button").visible, "Merchant prompts interaction without opening the shop automatically")
        roguelite.call("_interact")
        _expect(roguelite.get("shop_brass_button").visible and roguelite.get("shop_tonic_button").visible and roguelite.get("shop_weapon_upgrade_button").visible and roguelite.get("shop_ammo_button").visible, "Merchant shop opens only after explicit interaction and exposes supplies")
        model.call("collect_run_currency", 30)
        model.call("add_run_item", "broadsider_pistol")
        roguelite.get("unlocked_firearms").append("broadsider_pistol")
        roguelite.set("fire_unlocked", true)
        roguelite.set("current_firearm_id", "broadsider_pistol")
        roguelite.set("current_weapon", "Broadsider Pistol")
        roguelite.call("_ensure_ammo_for_unlocked_weapons")
        roguelite.get("ammo_reserves")["pistol"] = 0
        roguelite.call("_buy_brass_rounds")
        _expect(int(roguelite.get("ammo_reserves").get("pistol")) == 8 and int(model.get("run_currency")) == 24, "Merchant sells the equipped firearm's typed ammo pack for 6 run currency")
        roguelite.set("salts", 60)
        roguelite.call("_buy_salts")
        _expect(int(roguelite.get("salts")) == 90 and int(model.get("run_currency")) == 16, "Merchant sells a +30 Salt vial for 8 run currency")
        roguelite.get("unlocked_firearms").clear()
        roguelite.get("equipped_firearms").clear()
        model.get("run_items").erase("broadsider_pistol")
        model.get("equipped_firearms").clear()
        roguelite.set("fire_unlocked", false)
        roguelite.set("current_weapon", "Sky-Hook")
        roguelite.get("ammo_reserves").clear()
        roguelite.get("magazine_ammo").clear()
        roguelite.call("_close_interaction")
        model.set("current_room_id", "checkpoint")
        roguelite.call("_enter_room", "checkpoint", true)
        stage_player_for_props.global_position = Vector3(0, 0, -120)
        roguelite.call("_update_interaction_target")
        _expect(roguelite.get("interact_button").visible and not roguelite.get("vitality_button").visible, "Safe-zone upgrade menu stays closed until interaction")
        var previous_shop_room := str(model.get("merchant_room_id"))
        var previous_miniboss_room := str(model.get("miniboss_room_id"))
        var previous_stage_seed := int(model.get("seed_value"))
        var previous_container_position: Vector3 = roguelite.get("stage_container_records")[0].get("position")
        roguelite.call("_interact")
        _expect(str(model.get("merchant_room_id")) != previous_shop_room, "SAFE rest relocates the travelling merchant to a different valid socket")
        _expect(str(model.get("miniboss_room_id")) != previous_miniboss_room, "SAFE rest relocates the miniboss to a different room in the same district")
        _expect(int(model.get("seed_value")) != previous_stage_seed, "SAFE rest creates a new deterministic loot seed")
        var rerolled_container_position: Vector3 = roguelite.get("stage_container_records")[0].get("position")
        _expect(not rerolled_container_position.is_equal_approx(previous_container_position), "SAFE rest rerolls destructible positions and assigned drops")
        _expect(roguelite.get("vitality_button").visible and roguelite.get("salt_capacity_button").visible and roguelite.get("shield_button").visible, "SAFEZONE exposes only HP, Salt capacity and Shield upgrades")
        _expect(not roguelite.get("voltage_button").visible and not roguelite.get("mastery_button").visible, "Special skill upgrades are hidden at an in-stage checkpoint")
        roguelite.set("shield_value", 20.0)
        roguelite.set("player_health", 100)
        roguelite.call("take_player_damage", 12)
        _expect(is_equal_approx(float(roguelite.get("shield_value")), 8.0) and int(roguelite.get("player_health")) == 100, "Shield absorbs damage from a regenerating capacity pool")
        roguelite.call("_process", 2.9)
        _expect(is_equal_approx(float(roguelite.get("shield_value")), 8.0), "Shield waits the full three seconds after the latest hit before regenerating")
        roguelite.call("_process", 0.2)
        roguelite.call("_process", 0.1)
        _expect(float(roguelite.get("shield_value")) > 8.0, "Shield begins automatic regeneration after the three-second delay")
        _expect(roguelite.get("enemies").is_empty(), "Resting at a checkpoint resets all ordinary enemies")
        _expect(roguelite.get("breakable_props").size() == 14, "Resting at a checkpoint restores every destroyed urn and crate")
        _expect(roguelite.get("room_cleared").is_empty(), "Resting at a checkpoint resets ordinary encounter clear states")
        roguelite.call("_enter_room", "combat_01", true)
        _expect(roguelite.get("enemies").size() == 3, "Ordinary enemies respawn when revisiting a region after resting")
        model.set("boss_defeated", true)
        roguelite.call("_rest_at_checkpoint")
        _expect(roguelite.get("run_drops").any(func(drop: Node3D) -> bool: return is_instance_valid(drop) and str(drop.get("item_kind")) == "boss_sigil"), "Boss Sigil remains available as a physical pickup after a world rest")
        _expect(bool(roguelite.get("room_cleared").get("guardian", false)), "Checkpoint rest preserves the defeated guardian")
        model.set("current_room_id", "guardian")
        roguelite.call("_enter_room", "guardian", true)
        _expect(roguelite.get("enemies").is_empty(), "Resting never respawns a defeated boss")
        model.set("current_room_id", "rift_sanctum")
        roguelite.call("_enter_archive_zone")
        stage_player_for_props.global_position = Vector3(0, 0, -5)
        roguelite.call("_update_interaction_target")
        _expect(roguelite.get("archive_zone").get_node_or_null("HubArmoryBench") is MeshInstance3D and roguelite.get("archive_zone").get_node_or_null("HubArmorySign") is Label3D, "Central Hub includes a distinct physical armory station")
        stage_player_for_props.global_position = Vector3(5.0, 0.1, -2.8)
        roguelite.call("_update_interaction_target")
        _expect(str(roguelite.get("interaction_target")) == "armory" and roguelite.get("interact_button").text == "ARMORY", "Weapon armory has its own explicit interaction point")
        model.call("add_run_item", "broadsider_pistol")
        roguelite.get("unlocked_firearms").append("broadsider_pistol")
        roguelite.set("fire_unlocked", true)
        model.call("add_run_item", "shock_jockey")
        roguelite.get("unlocked_vigors").append("shock_jockey")
        roguelite.call("_refresh_run_ui")
        roguelite.call("_interact")
        _expect(roguelite.get("hub_weapon_one_button").visible and roguelite.get("hub_vigor_select_button").visible and roguelite.get("hub_vigor_upgrade_button").visible and not roguelite.get("voltage_button").visible, "Armory exposes upgrades for every collected firearm and Vigor")
        roguelite.call("_toggle_hub_mode")
        _expect(roguelite.get("loadout_firearm_one_button").visible and roguelite.get("loadout_firearm_two_button").visible and roguelite.get("loadout_vigor_one_button").visible and roguelite.get("loadout_vigor_two_button").visible, "Hub loadout view exposes two firearm slots and two Vigor slots")
        roguelite.call("_cycle_loadout_firearm", 0)
        _expect(roguelite.get("equipped_firearms").size() == 1, "Hub can equip a previously collected firearm")
        roguelite.call("_cycle_loadout_vigor", 0)
        _expect(roguelite.get("equipped_vigors").size() == 1 and roguelite.get("volt_unlocked"), "Hub equips a collected Vigor into the first active slot")
        roguelite.call("_toggle_hub_mode")
        _expect(roguelite.get("hub_vigor_upgrade_button").visible, "Hub can switch back to the all-collected Vigor upgrade list")
        roguelite.call("_close_interaction")
        roguelite.get("unlocked_firearms").clear()
        roguelite.get("equipped_firearms").clear()
        model.get("run_items").erase("broadsider_pistol")
        model.get("equipped_firearms").clear()
        roguelite.set("fire_unlocked", false)
        stage_player_for_props.global_position = Vector3(0, 0.1, -5.0)
        roguelite.call("_update_interaction_target")
        _expect(roguelite.get("interact_button").visible and roguelite.get("interact_button").text == "SKILLS", "Post-boss sanctum offers a separate Sigil mastery interaction")
        roguelite.call("_interact")
        _expect(roguelite.get("voltage_button").visible and roguelite.get("mastery_button").visible and roguelite.get("reapers_due_button").visible and roguelite.get("ammo_scavenger_button").visible and roguelite.get("salt_harvest_button").visible and roguelite.get("vigor_efficiency_button").visible, "Post-boss sanctum exposes all boss-sigil special masteries")
        _expect(int(model.get("boss_skill_points")) == 0, "Sanctum does not silently award an uncollected physical Sigil")
        roguelite.call("collect_item_pickup", "boss_sigil")
        _expect(int(model.get("boss_skill_points")) == 1, "Collecting the boss Sigil in the Hub grants one mastery point")
        _expect(not roguelite.get("vitality_button").visible and not roguelite.get("salt_capacity_button").visible and not roguelite.get("shield_button").visible, "Post-boss sanctum hides baseline stat upgrades")
        roguelite.call("_close_interaction")
        stage_player_for_props.global_position = Vector3(5.0, 0.1, -2.8)
        roguelite.call("_update_interaction_target")
        roguelite.call("_interact")
        roguelite.call("_upgrade_selected_hub_vigor")
        _expect(int(model.get("vigor_upgrades").get("shock_jockey", 0)) == 1 and int(model.get("boss_skill_points")) == 0, "Hub Vigor upgrade consumes the collected Boss Sigil")
        roguelite.call("_close_interaction")
        var test_pickup_script: GDScript = load("res://scripts/roguelite_item_pickup_3d.gd")
        _expect(test_pickup_script != null, "Ground weapon and power pickup script parses")
        var saved_active_room := str(roguelite.get("active_room_id"))
        roguelite.set("active_room_id", "elite")
        model.set("current_room_id", "elite")
        roguelite.call("_spawn_stage_enemy", Vector3(0, 0.1, -96), false, true)
        await process_frame
        var spawned_miniboss: Node3D = roguelite.get("enemies").back()
        var miniboss_arsenal: GDScript = load("res://scripts/infinite_arsenal.gd")
        _expect(bool(spawned_miniboss.get("is_miniboss")) and str(spawned_miniboss.get("vigor_id")) in miniboss_arsenal.VIGORS, "Miniboss spawns with one defined Vigor")
        var held_miniboss_vigor := str(spawned_miniboss.get("vigor_id"))
        var hp_before_miniboss_cast := int(roguelite.get("player_health"))
        stage_player_for_props.global_position = spawned_miniboss.global_position + Vector3(0, 0, 2.0)
        roguelite.call("miniboss_vigor_attack", held_miniboss_vigor, spawned_miniboss.global_position)
        _expect(int(roguelite.get("player_health")) < hp_before_miniboss_cast or float(roguelite.get("shield_value")) < float(roguelite.call("_max_shield")), "Miniboss attacks the player using its equipped Vigor")
        spawned_miniboss.take_damage(999)
        await process_frame
        var miniboss_vigor_drop := false
        for stage_drop in roguelite.get("run_drops"):
            if is_instance_valid(stage_drop) and str(stage_drop.get("item_kind")) == "vigor":
                miniboss_vigor_drop = true
        _expect(miniboss_vigor_drop, "Defeating a miniboss creates a Vigor pickup")
        var exact_vigor_drop: bool = roguelite.get("run_drops").any(func(drop: Node3D) -> bool: return is_instance_valid(drop) and str(drop.get("item_kind")) == "vigor" and str(drop.get("item_id")) == held_miniboss_vigor)
        _expect(exact_vigor_drop, "Miniboss drops the exact Vigor it used in combat")
        model.set("current_room_id", "elite")
        roguelite.set("active_room_id", "elite")
        roguelite.call("collect_item_pickup", "vigor", held_miniboss_vigor)
        _expect(roguelite.get("unlocked_vigors").has(held_miniboss_vigor) and roguelite.get("equipped_vigors").has(held_miniboss_vigor) and str(roguelite.get("current_vigor_id")) == held_miniboss_vigor, "A miniboss Vigor is immediately collected, equipped and usable during the run")
        _expect(roguelite.get("equipped_vigors").size() <= 2, "Immediate Vigor pickup preserves the two-slot combat limit")
        model.set("current_room_id", "checkpoint")
        roguelite.set("active_room_id", "checkpoint")
        roguelite.call("_cycle_loadout_vigor", 1)
        _expect(roguelite.get("equipped_vigors").size() == 2 and roguelite.get("equipped_vigors").has(held_miniboss_vigor), "SAFEZONE still supports manual Vigor loadout changes")
        model.set("current_room_id", "elite")
        roguelite.set("active_room_id", "elite")
        roguelite.call("_spawn_stage_enemy", Vector3(2, 0.1, -96), false, false)
        await process_frame
        var ranged_test_enemy: Node3D = roguelite.get("enemies").back()
        ranged_test_enemy.set("is_ranged", true)
        ranged_test_enemy.set("firearm_id", "china_broom_shotgun")
        ranged_test_enemy.call("_fire_ranged_attack", Vector3(1, 0, 0))
        _expect(roguelite.get_children().any(func(child: Node) -> bool: return child is Node3D and child.get_script() == load("res://scripts/projectile_3d.gd") and bool(child.get("is_enemy_projectile"))), "Ranged enemies fire hostile projectiles")
        ranged_test_enemy.take_damage(999)
        await process_frame
        var matching_weapon_drop := false
        for stage_drop in roguelite.get("run_drops"):
            if is_instance_valid(stage_drop) and str(stage_drop.get("item_kind")) == "firearm" and str(stage_drop.get("item_id")) == "china_broom_shotgun":
                matching_weapon_drop = true
        _expect(matching_weapon_drop, "Ranged enemy drops its own firearm for collection")
        roguelite.call("collect_item_pickup", "firearm", "china_broom_shotgun")
        _expect(roguelite.get("unlocked_firearms").size() == 1, "First ranged firearm pickup fills the first weapon slot")
        roguelite.call("_spawn_stage_enemy", Vector3(3, 0.1, -96), false, false)
        await process_frame
        var second_ranged_enemy: Node3D = roguelite.get("enemies").back()
        second_ranged_enemy.set("is_ranged", true)
        second_ranged_enemy.set("firearm_id", "machine_gun")
        second_ranged_enemy.take_damage(999)
        await process_frame
        var second_weapon_drop := false
        for stage_drop in roguelite.get("run_drops"):
            if is_instance_valid(stage_drop) and str(stage_drop.get("item_kind")) == "firearm" and str(stage_drop.get("item_id")) == "machine_gun":
                second_weapon_drop = true
        _expect(second_weapon_drop, "A second ranged enemy can drop a different firearm for the collection")
        roguelite.call("collect_item_pickup", "firearm", "machine_gun")
        _expect(roguelite.get("unlocked_firearms").size() == 2, "Player equips exactly two firearms while retaining a separate collection")
        roguelite.call("_spawn_stage_enemy", Vector3(4, 0.1, -96), false, false)
        await process_frame
        var third_ranged_enemy: Node3D = roguelite.get("enemies").back()
        third_ranged_enemy.set("is_ranged", true)
        third_ranged_enemy.set("firearm_id", "rpg")
        third_ranged_enemy.take_damage(999)
        await process_frame
        var third_weapon_drop: bool = roguelite.get("run_drops").any(func(drop: Node3D) -> bool: return is_instance_valid(drop) and str(drop.get("item_kind")) == "firearm" and str(drop.get("item_id")) == "rpg")
        _expect(third_weapon_drop, "A ranged enemy still drops a new firearm when both equipped slots are full")
        roguelite.call("collect_item_pickup", "firearm", "rpg")
        _expect(roguelite.get("unlocked_firearms").size() == 3 and model.get("run_items").has("rpg") and roguelite.get("equipped_firearms").size() == 2, "A third firearm is collected and replaces an equipped gun without exceeding two active slots")
        roguelite.call("_spawn_stage_enemy", Vector3(5, 0.1, -96), false, false)
        await process_frame
        var fourth_ranged_enemy: Node3D = roguelite.get("enemies").back()
        fourth_ranged_enemy.set("is_ranged", true)
        fourth_ranged_enemy.set("firearm_id", "china_broom_shotgun")
        fourth_ranged_enemy.take_damage(999)
        await process_frame
        var matching_shell_drop := false
        for stage_drop in roguelite.get("run_drops"):
            if is_instance_valid(stage_drop) and str(stage_drop.get("item_kind")) == "ammo" and str(stage_drop.get("item_id")) == "shells":
                matching_shell_drop = true
        _expect(matching_shell_drop, "A duplicate ranged-enemy firearm drops matching ammunition")
        var vigor_target: CharacterBody3D = CharacterBody3D.new()
        vigor_target.set_script(load("res://scripts/enemy_3d.gd"))
        vigor_target.game = roguelite
        vigor_target.target = stage_player_for_props
        roguelite.add_child(vigor_target)
        await process_frame
        _expect(vigor_target.call("apply_possession", 4.0) and float(vigor_target.get("possessed_time")) >= 4.0, "Possession temporarily turns a regular hostile against its allies")
        vigor_target.call("apply_stun", 1.5)
        _expect(float(vigor_target.get("stun_time")) >= 1.5, "Murder of Crows and Shock Jockey can stun targets")
        vigor_target.call("apply_burning", 3.0)
        _expect(float(vigor_target.get("burn_time")) >= 3.0, "Devil's Kiss applies a damage-over-time burn")
        vigor_target.call("apply_launch", 6.5)
        _expect(float(vigor_target.get("velocity").y) > 0.0, "Bucking Bronco launches targets into the air")
        vigor_target.queue_free()
        roguelite.set("active_room_id", saved_active_room)
        var unlocked_for_ammo: Array = roguelite.get("unlocked_firearms")
        unlocked_for_ammo.clear()
        unlocked_for_ammo.append("broadsider_pistol")
        model.get("run_items").clear()
        model.call("add_run_item", "broadsider_pistol")
        roguelite.set("fire_unlocked", true)
        roguelite.set("current_firearm_id", "broadsider_pistol")
        roguelite.set("current_weapon", "Broadsider Pistol")
        roguelite.set("magazine_ammo", {"broadsider_pistol": 2})
        roguelite.set("ammo_reserves", {"pistol": 3})
        roguelite.set("fire_cooldown", 0.0)
        roguelite.call("fire_weapon")
        _expect(int(roguelite.get("magazine_ammo").get("broadsider_pistol")) == 1, "Firing consumes one round from the equipped magazine")
        roguelite.set("fire_cooldown", 0.0)
        roguelite.call("fire_weapon")
        _expect(int(roguelite.get("magazine_ammo").get("broadsider_pistol")) == 0, "Magazine becomes empty after its final round")
        roguelite.set("fire_cooldown", 0.0)
        roguelite.call("fire_weapon")
        _expect(int(roguelite.get("magazine_ammo").get("broadsider_pistol")) == 0 and bool(roguelite.get("reload_in_progress")), "Empty trigger starts a timed reload instead of instantly refilling")
        roguelite.call("_finish_reload")
        _expect(int(roguelite.get("magazine_ammo").get("broadsider_pistol")) == 3 and int(roguelite.get("ammo_reserves").get("pistol")) == 0, "Timed reload transfers only the available reserve ammunition")
        roguelite.set("magazine_ammo", {"broadsider_pistol": 0})
        roguelite.set("fire_cooldown", 0.0)
        roguelite.call("fire_weapon")
        _expect(int(roguelite.get("magazine_ammo").get("broadsider_pistol")) == 0, "Firearm cannot shoot when both magazine and reserve are empty")
        var vigor_upgrade_model: RefCounted = run_model_script.new()
        vigor_upgrade_model.call("begin_run", 112233, 0)
        vigor_upgrade_model.call("add_run_item", "shock_jockey")
        vigor_upgrade_model.set("current_room_id", "rift_sanctum")
        vigor_upgrade_model.set("boss_defeated", true)
        vigor_upgrade_model.set("boss_skill_points", 1)
        _expect(vigor_upgrade_model.call("purchase_vigor_upgrade", "shock_jockey", 1), "Hub upgrades a collected Vigor using one Boss Sigil")
        _expect(int(vigor_upgrade_model.get("vigor_upgrades").get("shock_jockey")) == 1 and int(vigor_upgrade_model.get("boss_skill_points")) == 0, "Vigor mastery rank persists separately and consumes only a Boss Sigil")
        _expect(not vigor_upgrade_model.call("purchase_vigor_upgrade", "possession", 1), "Hub cannot upgrade a Vigor that has never been collected")
        var arsenal_script: GDScript = load("res://scripts/infinite_arsenal.gd")
        _expect(arsenal_script != null, "BioShock Infinite-inspired arsenal catalog parses")
        _expect(arsenal_script.FIREARMS.size() >= 10 and arsenal_script.VIGORS.size() == 6, "Arsenal catalog includes ten firearms and six Vigors")
        var machine_base: Dictionary = arsenal_script.firearm("machine_gun")
        var machine_rank_one: Dictionary = arsenal_script.firearm_upgraded("machine_gun", 1)
        _expect(int(machine_rank_one.get("magazine")) > int(machine_base.get("magazine")) and int(machine_rank_one.get("damage")) > int(machine_base.get("damage")) and float(machine_rank_one.get("cooldown")) < float(machine_base.get("cooldown")) and float(machine_rank_one.get("reload_time")) < float(machine_base.get("reload_time")), "Machine Gun upgrade improves magazine, damage, fire rate and reload speed")
        var pistol_base: Dictionary = arsenal_script.firearm("broadsider_pistol")
        var pistol_rank_one: Dictionary = arsenal_script.firearm_upgraded("broadsider_pistol", 1)
        _expect(int(pistol_rank_one.get("magazine")) == int(pistol_base.get("magazine")) + 1, "Broadsider balanced upgrade adds one round to its magazine")
        _expect(str(arsenal_script.MELEE["sky_hook"]["name"]) == "Sky-Hook", "Sky-Hook is the starting melee identity")
        _expect(int(arsenal_script.VIGORS["shock_jockey"]["cost"]) > 0, "Vigors define a Salts cost")
        _expect(bool(arsenal_script.vigor_upgraded("shock_jockey", 3).get("trap_variant", false)), "Vigor rank III unlocks its enhanced trap/control variant")
        _expect(arsenal_script.VIGORS.has("possession") and arsenal_script.VIGORS.has("devils_kiss") and arsenal_script.VIGORS.has("murder_of_crows") and arsenal_script.VIGORS.has("bucking_bronco") and arsenal_script.VIGORS.has("undertow"), "All six Infinite Vigors are represented in the gameplay catalog")
        roguelite.free()
        await process_frame

        # Simulate a real app restart from an explicit SAFE snapshot.
        var resume_script: GDScript = load("res://scripts/roguelite_run.gd")
        var resume_model: RefCounted = resume_script.new()
        resume_model.call("begin_run", 7654321, 0)
        resume_model.call("travel_to", "combat_01")
        resume_model.call("travel_to", "junction")
        resume_model.call("travel_to", str(resume_model.get("merchant_room_id")))
        resume_model.call("travel_to", "elite")
        resume_model.call("travel_to", "checkpoint")
        resume_model.call("collect_run_currency", 17)
        resume_model.call("add_run_item", "broadsider_pistol")
        resume_model.call("add_run_item", "shock_jockey")
        resume_model.call("equip_firearm", "broadsider_pistol")
        resume_model.call("equip_vigor", "shock_jockey")
        resume_model.call("activate_checkpoint")
        var resume_snapshot: Dictionary = resume_model.call("checkpoint_save_data")
        var resume_file := FileAccess.open("user://emberwild_roguelite.json", FileAccess.WRITE)
        resume_file.store_string(JSON.stringify(resume_snapshot))
        resume_file.close()
        var resumed_stage: Node3D = roguelite_scene.instantiate()
        root.add_child(resumed_stage)
        await process_frame
        var resumed_player: CharacterBody3D = resumed_stage.get("player")
        _expect(str(resumed_stage.get("active_room_id")) == "checkpoint", "Continue loads the saved SAFE zone instead of the entrance")
        _expect(resumed_player != null and resumed_player.global_position.distance_to(Vector3(0, 0.1, -117)) < 0.2, "Continue places the player at the saved SAFE spawn point")
        _expect(bool(resumed_stage.get("fire_unlocked")) and bool(resumed_stage.get("volt_unlocked")), "Continue restores firearm and Volt power unlocks")
        _expect(str(resumed_stage.get("current_weapon")) == "Broadsider Pistol", "Continue restores the equipped BioShock Infinite firearm")
        _expect(int(resumed_stage.get("salts")) == 60, "Continue starts from the balanced Salts baseline when no explicit Salts field is in the model-only fixture")
        var resumed_touch: Node2D = resumed_stage.get("combat_touch_layer")
        _expect(resumed_touch.get_node("Touch_fire").visible and resumed_touch.get_node("Touch_volt").visible, "Continue restores mobile fire and power buttons")
        resumed_stage.free()
        await process_frame

        # Simulate app restart from the post-boss central Hub snapshot.
        var sanctum_resume_model: RefCounted = resume_script.new()
        sanctum_resume_model.call("begin_run", 7654322, 0)
        sanctum_resume_model.call("travel_to", "combat_01")
        sanctum_resume_model.call("travel_to", "junction")
        sanctum_resume_model.call("travel_to", str(sanctum_resume_model.get("merchant_room_id")))
        sanctum_resume_model.call("travel_to", "elite")
        sanctum_resume_model.call("travel_to", "checkpoint")
        sanctum_resume_model.call("add_run_item", "broadsider_pistol")
        sanctum_resume_model.call("add_run_item", "shock_jockey")
        sanctum_resume_model.call("equip_firearm", "broadsider_pistol")
        sanctum_resume_model.call("equip_vigor", "shock_jockey")
        sanctum_resume_model.call("travel_to", "guardian")
        sanctum_resume_model.call("secure_boss_rewards")
        sanctum_resume_model.call("travel_to", "rift_sanctum")
        var sanctum_snapshot: Dictionary = sanctum_resume_model.call("checkpoint_save_data")
        var sanctum_file := FileAccess.open("user://emberwild_roguelite.json", FileAccess.WRITE)
        sanctum_file.store_string(JSON.stringify(sanctum_snapshot))
        sanctum_file.close()
        var sanctum_resumed_stage: Node3D = roguelite_scene.instantiate()
        root.add_child(sanctum_resumed_stage)
        await process_frame
        await process_frame
        _expect(str(sanctum_resumed_stage.get("active_room_id")) == "rift_sanctum" and bool(sanctum_resumed_stage.get("in_archive_zone")), "Continue from a Sanctum save loads directly into the central Hub")
        _expect(sanctum_resumed_stage.get("world_root").find_child("PostBossSanctumPortal", true, false) != null, "Sanctum Continue rebuilds the return portal in the overworld")
        _expect(sanctum_resumed_stage.get("world_root").get_parent() == sanctum_resumed_stage and not sanctum_resumed_stage.get("world_root").visible and sanctum_resumed_stage.get("archive_zone").get_node_or_null("SanctumKeeper") is Node3D, "Sanctum Continue restores the dedicated interior and suspends the owned overworld")
        _expect(bool(sanctum_resumed_stage.get("fire_unlocked")) and bool(sanctum_resumed_stage.get("volt_unlocked")), "Sanctum Continue restores the saved weapon and power loadout")
        sanctum_resumed_stage.call("_exit_archive_zone")
        _expect(not bool(sanctum_resumed_stage.get("in_archive_zone")) and sanctum_resumed_stage.get("world_root").get_parent() == sanctum_resumed_stage, "Sanctum Continue can leave the Hub through its restored portal")
        sanctum_resumed_stage.free()
        await process_frame
        DirAccess.remove_absolute(ProjectSettings.globalize_path("user://emberwild_roguelite.json"))

    var visual_slice_scene: PackedScene = load("res://scenes/visual_slice_3d.tscn")
    _expect(visual_slice_scene != null, "3D visual slice scene can be loaded")
    if visual_slice_scene != null:
        var visual_slice: Node3D = visual_slice_scene.instantiate()
        root.add_child(visual_slice)
        await process_frame
        var slice_player: CharacterBody3D = visual_slice.get_node_or_null("Pathfinder")
        var slice_camera: Camera3D = visual_slice.get_node_or_null("OrthographicIsometricCamera")
        var slice_joystick: Control = visual_slice.get("joystick")
        _expect(slice_player != null, "3D slice creates a CharacterBody3D player")
        _expect(slice_camera != null and slice_camera.projection == Camera3D.PROJECTION_ORTHOGONAL, "3D slice uses an orthographic camera")
        _expect(slice_joystick != null, "3D slice creates a mobile analog joystick")
        _expect(slice_joystick != null and slice_joystick.size == Vector2(124, 124) and is_equal_approx(float(slice_joystick.get_script().get_script_constant_map().get("RADIUS", 0.0)), 43.0), "Mobile joystick uses a compact touch footprint")
        var slice_touch_pad: Node2D = visual_slice.get("combat_touch_layer")
        _expect(slice_touch_pad != null and slice_touch_pad.get_node_or_null("Touch_attack") is TouchScreenButton and slice_touch_pad.get_node_or_null("Touch_fire") is TouchScreenButton and slice_touch_pad.get_node_or_null("Touch_volt") is TouchScreenButton, "3D slice uses independent multi-touch combat buttons")
        _expect(slice_touch_pad != null and is_equal_approx((slice_touch_pad.get_node("Touch_attack") as TouchScreenButton).scale.x, 22.0 / 48.0), "Mobile combat buttons use reduced visual size while retaining independent touch input")
        var world_root: Node3D = visual_slice.get_node_or_null("CloudreachArtDecoDistrict")
        _expect(world_root != null, "3D architecture is parented to a stationary world root")
        _expect(bool(visual_slice.get("blender_model_loaded")), "3D slice imports the Blender-authored Cloudreach GLB")
        _expect(world_root != null and world_root.get_node_or_null("BlenderCloudreachArtDecoKit") != null, "Blender GLB is parented under the stationary district root")
        var preview_audio: Node = visual_slice.get("audio_manager")
        var preview_music: AudioStreamPlayer = preview_audio.get("music_player")
        _expect(not preview_audio.get("music_enabled") and not preview_audio.get("sfx_enabled") and not preview_music.playing and preview_music.stream == null, "3D field test keeps audio stopped and does not load streams")
        _expect(preview_audio.get("sfx_players").is_empty() and preview_audio.get("sfx_streams").is_empty(), "3D field test allocates no SFX players or audio streams")
        if world_root != null:
            _expect(world_root.position.is_zero_approx(), "World root starts at a fixed world-space origin")
        if slice_joystick != null:
            slice_joystick.call("_update_from_position", Vector2(155, 90))
            var first_stick: Vector2 = slice_joystick.get("stick_vector")
            slice_joystick.call("_update_from_position", Vector2(90, 155))
            var second_stick: Vector2 = slice_joystick.get("stick_vector")
            _expect(not first_stick.is_equal_approx(second_stick), "Analog joystick direction changes continuously without a touch release")
        if visual_slice.has_method("_physics_process") and visual_slice.get("player") != null:
            var start_position: Vector3 = visual_slice.get("player").global_position
            visual_slice.set("move_vector", Vector2(0.0, -1.0))
            for frame in range(8):
                await physics_frame
            var end_position: Vector3 = visual_slice.get("player").global_position
            _expect(start_position.distance_to(end_position) > 0.1, "3D player responds to analog movement")
            _expect(world_root == null or world_root.position.is_zero_approx(), "Architecture remains fixed while the player moves")

        var slice_enemies: Array = visual_slice.get("enemies")
        _expect(slice_enemies.size() == 3, "3D slice spawns three hostile combatants")
        if not slice_enemies.is_empty():
            var combat_enemy: Variant = slice_enemies[0]
            var combat_player: CharacterBody3D = visual_slice.get("player")
            visual_slice.set("player_facing", Vector3(0.0, 0.0, -1.0))
            combat_enemy.global_position = combat_player.global_position + Vector3(0.0, 0.0, -1.35)
            combat_enemy.health = 100
            visual_slice.set("melee_cooldown", 0.0)
            visual_slice.call("perform_melee")
            var after_melee: int = int(combat_enemy.health)
            _expect(after_melee == 74, "3D melee attack damages a target in front of the player")

            combat_enemy.global_position = combat_player.global_position + Vector3(0.0, 0.0, -2.4)
            var bolt: Variant = Node3D.new()
            bolt.set_script(load("res://scripts/projectile_3d.gd"))
            bolt.game = visual_slice
            bolt.direction = Vector3(0.0, 0.0, -1.0)
            visual_slice.add_child(bolt)
            bolt.global_position = combat_enemy.global_position + Vector3(0.0, 1.0, 1.0)
            bolt.call("_physics_process", 0.1)
            _expect(int(combat_enemy.health) == after_melee - 22, "3D firearm projectile damages and tracks enemies")

            combat_enemy.global_position = combat_player.global_position + Vector3(0.0, 0.0, -2.0)
            visual_slice.set("volt_cooldown", 0.0)
            visual_slice.call("cast_volt")
            _expect(int(combat_enemy.health) == after_melee - 40, "Volt burst damages nearby enemies")

            visual_slice.set("player_invulnerability", 0.0)
            var health_before_hit: int = int(visual_slice.get("player_health"))
            visual_slice.call("take_player_damage", 8)
            _expect(int(visual_slice.get("player_health")) == health_before_hit - 8, "3D enemy attack reduces player health")
        visual_slice.free()
        await process_frame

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
    var audio_manager: Node = game.get("audio_manager")
    var music_player: AudioStreamPlayer = audio_manager.get("music_player")
    _expect(music_player != null and not music_player.playing and music_player.stream == null, "Music playback remains stopped and stream-free during the audio pause")
    _expect(audio_manager.get("sfx_players").is_empty() and audio_manager.get("sfx_streams").is_empty(), "No SFX players or streams are loaded while audio is paused")
    _expect(not audio_manager.get("music_enabled") and not audio_manager.get("sfx_enabled"), "Music and SFX are hard-disabled until the user reviews an audio direction")
    _expect(game.get("inventory_button") is Button and game.get("inventory_panel") is Panel, "Gameplay inventory controls are constructed after audio controls are removed")
    _expect(game.get("settings_music_button") == null and game.get("settings_sfx_button") == null, "Settings no longer expose inactive music or SFX toggles")
    var title_button: Button = game.get("menu_start_button")
    var preview_button: Button = game.get("preview_button")
    _expect(preview_button != null and preview_button.text == "CLOUDREACH RUN", "Title menu launches the playable Cloudreach roguelite stage")
    _expect(ResourceLoader.exists("res://scenes/roguelite_stage_3d.tscn"), "Cloudreach run route resolves to the new playable stage scene")
    _expect(title_button != null and (title_button.text == "BEGIN JOURNEY" or title_button.text == "CONTINUE"), "Title menu presents a valid new-journey or continue action")
    var menu_root: Control = game.get("menu_root")
    _expect(menu_root != null and menu_root.get_child_count() > 0, "Title menu builds its illustrated backdrop")
    _expect(int(game.get("phase")) == 0, "Game starts in camp phase")
    var camera: Camera2D = player.get_node_or_null("Camera2D")
    _expect(camera != null, "Player camera is created on startup")
    if camera != null:
        _expect(is_equal_approx(camera.rotation, deg_to_rad(45.0)), "Camera uses elevated 45-degree isometric presentation")
        _expect(camera.zoom.is_equal_approx(Vector2(1.0, 0.72)), "Camera compresses vertical plane for 2.5D depth")
    var visual_world: Node = game.get("visual_world")
    _expect(is_instance_valid(visual_world), "District-aware 2.5D environment renderer is created")
    _expect(visual_world.get_script() == load("res://scripts/visual_world.gd"), "2.5D environment renderer script is attached")

    game.set("banked_essence", 100)
    game.set("wood", 100)

    var initial_health: int = int(player.get("max_health"))
    game.call("upgrade_camp")
    _expect(int(player.get("max_health")) == initial_health + 10, "Camp upgrade increases maximum health")

    game.set("camp_level", 3)
    game.call("_update_biome")
    _expect(str(game.get("biome_name")) == "Gilded Ward", "Camp level 3 unlocks Gilded Ward")
    game.set("camp_level", 5)
    game.call("_update_biome")
    _expect(str(game.get("biome_name")) == "The Undertow", "Camp level 5 unlocks The Undertow")
    game.set("camp_level", 2)
    game.call("_update_biome")

    var initial_weapon_level: int = int(game.get("weapon_level"))
    game.call("craft_blade")
    _expect(int(game.get("weapon_level")) == initial_weapon_level + 1, "Blade crafting advances weapon level")

    var initial_potions: int = int(game.get("potions"))
    game.call("craft_potion")
    _expect(int(game.get("potions")) == initial_potions + 1, "Potion crafting creates one potion")

    game.call("_enter_game")
    game.call("start_expedition")
    _expect(int(game.get("phase")) == 1, "Expedition can be started")
    var campaign_touch_layer: Node2D = game.get("combat_touch_layer")
    _expect(campaign_touch_layer != null and campaign_touch_layer.get_node_or_null("Touch_attack") is TouchScreenButton and campaign_touch_layer.get_node_or_null("Touch_fire") is TouchScreenButton and campaign_touch_layer.get_node_or_null("Touch_volt") is TouchScreenButton, "Campaign combat uses independent multi-touch action controls")
    _expect(game.get("movement_joystick") is Control, "Campaign exposes a continuous analog movement joystick")
    game.call("_set_touch_move", "up", true)
    game.call("_set_touch_move", "right", true)
    var diagonal: Vector2 = player.get("touch_direction")
    _expect(diagonal.x > 0.6 and diagonal.y < -0.6, "Two simultaneous touch directions produce diagonal movement")
    game.call("_set_touch_move", "up", false)
    _expect((player.get("touch_direction") as Vector2).is_equal_approx(Vector2.RIGHT), "Releasing one touch direction preserves the other")
    game.call("_set_touch_move", "right", false)

    # A mutation should be granted after every four ordinary enemy defeats.
    game.set("run_kills", 0)
    for mutation_kill in range(4):
        var mutation_enemy: Node2D = Node2D.new()
        mutation_enemy.set_script(load("res://scripts/enemy.gd"))
        mutation_enemy.is_boss = false
        mutation_enemy.position = Vector2(30 + mutation_kill * 8, 30)
        game.call("enemy_defeated", mutation_enemy)
        mutation_enemy.free()
    var mutation_bonus_total: int = int(game.get("run_damage_bonus")) + int(game.get("run_fire_bonus")) + int(game.get("run_volt_bonus"))
    _expect(mutation_bonus_total > 0, "Four ordinary enemy defeats grant a mutation bonus")
    _expect(str(game.get("notice")).contains("GENE TONIC") or str(game.get("notice")).contains("QUICKENED REFLEX") or str(game.get("notice")).contains("CAPACITOR BLOOD"), "Mutation grant displays its notification")

    game.set("run_kills", 5)
    game.set("spawn_timer", 0.0)
    await process_frame
    _expect(bool(game.get("boss_spawned")), "Rift Warden spawns after five kills")
    var route_boss: Node2D = Node2D.new()
    route_boss.set_script(load("res://scripts/enemy.gd"))
    route_boss.is_boss = true
    route_boss.position = Vector2(20, 20)
    game.call("enemy_defeated", route_boss)
    route_boss.free()
    _expect(int(game.get("route_stage")) == 1, "Defeating a guardian advances the expedition route")
    _expect(str(game.get("biome_name")) == "Gilded Ward", "First Rift Gate opens the Gilded Ward")
    player.set("health", 10)
    game.call("use_potion")
    _expect(int(player.get("health")) == 40, "Potion restores 30 health")
    _expect(int(game.get("potions")) == initial_potions, "Potion use consumes one potion")
    var projectile: Node2D = Node2D.new()
    projectile.set_script(load("res://scripts/projectile.gd"))
    projectile.game = game
    game.add_child(projectile)
    game.call("_end_expedition", true)
    await process_frame
    _expect(not is_instance_valid(projectile), "Projectiles are cleaned up when an expedition ends")
    game.call("_enter_game")
    game.call("start_expedition")
    game.set("run_essence", 17)
    var essence_before_death: int = int(game.get("banked_essence"))
    game.call("_end_expedition", false)
    _expect(int(game.get("banked_essence")) == essence_before_death, "Unbanked essence is lost on expedition defeat")
    game.call("_enter_game")
    game.call("start_expedition")
    game.set("route_stage", 3)
    var final_boss: Node2D = Node2D.new()
    final_boss.set_script(load("res://scripts/enemy.gd"))
    final_boss.is_boss = true
    final_boss.position = Vector2(20, 20)
    game.call("enemy_defeated", final_boss)
    final_boss.free()
    _expect(int(game.get("phase")) == 0, "Defeating the final guardian ends the expedition")
    _expect(bool(game.get("expedition_completed")), "Final guardian marks the expedition complete")
    if int(game.get("phase")) == 1:
        game.call("return_to_camp")
    _expect(int(game.get("phase")) == 0, "Expedition can return to camp")
    await process_frame
    _expect(FileAccess.file_exists("user://emberwild_save.json"), "Returning to camp writes a local save")
    var save_file: FileAccess = FileAccess.open("user://emberwild_save.json", FileAccess.READ)
    if save_file != null:
        var saved_data: Variant = JSON.parse_string(save_file.get_as_text())
        save_file.close()
        _expect(saved_data is Dictionary, "Save file contains valid JSON data")
        if saved_data is Dictionary:
            _expect(int(saved_data.get("camp_level", 0)) == 2, "Save persists camp level")
            _expect(int(saved_data.get("weapon_level", 0)) == initial_weapon_level + 1, "Save persists weapon level")
            _expect(int(saved_data.get("potions", -1)) == initial_potions, "Save persists potion count")

    game.free()
    await create_timer(1.0).timeout
    await process_frame

    if failures.is_empty():
        print("EMBERWILD smoke tests passed.")
    else:
        for failure: String in failures:
            push_error(failure)
    call_deferred("_finish", failures.is_empty())

func _finish(success: bool) -> void:
    quit(0 if success else 1)

func _expect(condition: bool, description: String) -> void:
    if condition:
        print("PASS: ", description)
    else:
        failures.append("FAIL: " + description)
