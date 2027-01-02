extends SceneTree

const Arsenal = preload("res://scripts/infinite_arsenal.gd")
const StageData = preload("res://scripts/roguelite_stage_data.gd")
const ProfileStore = preload("res://scripts/roguelite_save_store.gd")
const RunPickup = preload("res://scripts/roguelite_item_pickup_3d.gd")
const Enemy3D = preload("res://scripts/enemy_3d.gd")
var failures: Array[String] = []

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var smoke_watchdog := create_timer(90.0)
    smoke_watchdog.timeout.connect(func() -> void:
        push_error("Gameplay smoke test watchdog expired after 90 seconds")
        quit(1)
    )
    var script_paths: Array[String] = [
        "res://scripts/game.gd",
        "res://scripts/roguelite_run.gd",
        "res://scripts/roguelite_edgar_layout.gd",
        "res://scripts/roguelite_stage_data.gd",
        "res://scripts/roguelite_save_store.gd",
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
        "res://scripts/pause_input.gd",
        "res://scripts/ldtk_layout_loader.gd",
        "res://scripts/loading_screen.gd",
        "res://scripts/enemy_3d.gd",
        "res://scripts/projectile_3d.gd",
        "res://scripts/loadout_art.gd",
        "res://scripts/swap_card.gd",
    ]
    var art := load("res://scripts/loadout_art.gd")
    for loadout_id: String in Arsenal.FIREARMS.keys() + Arsenal.VIGORS.keys():
        _expect(art.icon(loadout_id) != null, "Loadout icon exists: " + loadout_id)
    for script_path: String in script_paths:
        var script_resource: GDScript = load(script_path)
        if script_resource == null:
            _expect(false, "Script loads: " + script_path)
            continue
        var parse_result: Error = script_resource.reload()
        _expect(parse_result == OK, "Script parses: " + script_path)

    var save_test_path := "user://emberwild_save_store_test.json"
    var save_test_absolute := ProjectSettings.globalize_path(save_test_path)
    var save_test_backup_absolute := save_test_absolute + ".bak"
    var save_test_temp_absolute := save_test_absolute + ".tmp"
    for test_path in [save_test_absolute, save_test_backup_absolute, save_test_temp_absolute]:
        if FileAccess.file_exists(test_path):
            DirAccess.remove_absolute(test_path)
    _expect(ProfileStore.save_profile(save_test_path, {"profile_version": 8, "marker": "first"}, 8), "Active roguelite save store writes a versioned profile")
    _expect(ProfileStore.save_profile(save_test_path, {"profile_version": 8, "marker": "second"}, 8), "Active roguelite save store rotates a valid backup before replacing the primary")
    var corrupt_file := FileAccess.open(save_test_path, FileAccess.WRITE)
    if corrupt_file != null:
        corrupt_file.store_string("{ invalid json")
        corrupt_file.flush()
        corrupt_file.close()
    var recovered_profile: Dictionary = ProfileStore.load_profile(save_test_path, 8)
    _expect(str(recovered_profile.get("marker", "")) == "first", "Corrupt primary profile falls back to the last valid backup")
    _expect(ProfileStore.save_profile(save_test_path, {"profile_version": 8, "marker": "third"}, 8), "A new save replaces a corrupt primary without destroying the valid backup")
    _expect(str(ProfileStore.load_profile(save_test_path, 8).get("marker", "")) == "third", "New primary profile loads after backup recovery")
    var interrupted_temp := FileAccess.open(save_test_temp_absolute, FileAccess.WRITE)
    if interrupted_temp != null:
        interrupted_temp.store_string(JSON.stringify({"profile_version": 8, "marker": "uncommitted_fourth"}))
        interrupted_temp.flush()
        interrupted_temp.close()
    _expect(str(ProfileStore.load_profile(save_test_path, 8).get("marker", "")) == "third", "A leftover interrupted temp write never overrides the committed primary")
    _expect(not FileAccess.file_exists(save_test_temp_absolute), "Loading a committed primary removes its orphaned interrupted temp file")
    _expect(ProfileStore.load_profile(save_test_path, 7).is_empty(), "Save store rejects profiles from an unsupported schema version")
    for test_path in [save_test_absolute, save_test_backup_absolute, save_test_temp_absolute]:
        if FileAccess.file_exists(test_path):
            DirAccess.remove_absolute(test_path)

    _expect(RunPickup.can_magnetize("currency") and RunPickup.can_magnetize("health") and RunPickup.can_magnetize("ammo") and RunPickup.can_magnetize("salts") and RunPickup.can_magnetize("boss_sigil"), "Combat resources and rewards use pickup magnet attraction")
    _expect(not RunPickup.can_magnetize("firearm") and not RunPickup.can_magnetize("vigor"), "Firearm and Vigor drops stay in place for deliberate swap interaction")
    _expect(is_equal_approx(RunPickup.magnet_speed_for_distance(3.4), 5.0) and RunPickup.magnet_speed_for_distance(0.2) > RunPickup.magnet_speed_for_distance(2.0), "Pickup magnet accelerates smoothly as loot approaches the player")

    var run_model_script: GDScript = load("res://scripts/roguelite_run.gd")
    if run_model_script != null:
        var edgar_run_a: RefCounted = run_model_script.new()
        edgar_run_a.call("begin_run", 31001, 0)
        var edgar_centers_a: Dictionary = edgar_run_a.get("room_centers").duplicate(true)
        _expect(str(edgar_run_a.get("layout_backend")) == "edgar", "Seeded campaign layout is generated by Edgar.Godot")
        _expect(edgar_centers_a.size() == StageData.ROOM_IDS.size(), "Edgar layout includes every required campaign room")
        _expect(edgar_run_a.get("corridor_placements").size() == StageData.ROOM_IDS.size() - 1, "Edgar layout creates a complete passage spanning tree for every campaign room")

        var edgar_run_repeat: RefCounted = run_model_script.new()
        edgar_run_repeat.call("begin_run", 31001, 0)
        _expect(edgar_run_repeat.get("room_centers") == edgar_centers_a, "The same run seed reconstructs identical Edgar room positions")

        var edgar_seed_variation := false
        for alternate_seed in [41003, 51007, 61013]:
            var alternate_run: RefCounted = run_model_script.new()
            alternate_run.call("begin_run", alternate_seed, 0)
            if str(alternate_run.get("layout_backend")) == "edgar" and alternate_run.get("room_centers") != edgar_centers_a:
                edgar_seed_variation = true
                break
        _expect(edgar_seed_variation, "Different run seeds can produce different Edgar spatial layouts")

        # SAFE is optional routing, not a mandatory gate before the Guardian.
        EmberRogueliteEdgarLayout.generation_enabled = false
        var checkpoint_approaches: Array[String] = []
        var safe_bypass_verified := true
        for routing_seed in range(72001, 72013):
            var routing_model: RefCounted = run_model_script.new()
            routing_model.call("begin_run", routing_seed, 0)
            var elite_room: Dictionary = routing_model.call("get_room", "elite")
            var guardian_room: Dictionary = routing_model.call("get_room", "guardian")
            var checkpoint_room: Dictionary = routing_model.call("get_room", "checkpoint")
            if not elite_room.get("links", []).has("guardian"):
                safe_bypass_verified = false
            if not checkpoint_room.get("links", []).has("elite"):
                safe_bypass_verified = false
            var approach := ""
            for candidate in ["junction", "west_gallery", "east_foundry"]:
                if checkpoint_room.get("links", []).has(candidate):
                    approach = candidate
                    break
            if approach.is_empty():
                safe_bypass_verified = false
            elif not checkpoint_approaches.has(approach):
                checkpoint_approaches.append(approach)
            routing_model.set("current_room_id", "elite")
            if not routing_model.call("travel_to", "guardian"):
                safe_bypass_verified = false
        _expect(safe_bypass_verified, "Every seeded stage provides a direct Elite-to-Guardian route that bypasses SAFE")
        _expect(checkpoint_approaches.size() >= 2, "SAFE has multiple seeded approach locations instead of one fixed approach")
        var safe_bypass_model: RefCounted = run_model_script.new()
        safe_bypass_model.call("begin_run", 72099, 0)
        safe_bypass_model.set("current_room_id", "elite")
        _expect(safe_bypass_model.call("travel_to", "guardian") and not safe_bypass_model.get("checkpoint_activated"), "Reaching the Guardian without visiting SAFE does not implicitly activate or save at SAFE")
        # The rest of this legacy smoke suite focuses on combat, save and
        # progression fixtures; avoid paying the full procedural search cost
        # for every synthetic run it creates.
        EmberRogueliteEdgarLayout.generation_enabled = false

        # A schema-valid but semantically invalid primary must not hide a
        # valid last-known-good checkpoint. Exercise the same recovery path
        # used by the active 3D campaign startup.
        var lifecycle_source: RefCounted = run_model_script.new()
        lifecycle_source.call("begin_run", 90101, 0)
        lifecycle_source.call("add_run_item", "broadsider_pistol")
        lifecycle_source.set("current_room_id", "checkpoint")
        lifecycle_source.call("activate_checkpoint")
        var valid_lifecycle_snapshot: Dictionary = lifecycle_source.call("checkpoint_save_data")
        _expect(ProfileStore.save_profile(save_test_path, valid_lifecycle_snapshot, 9), "Lifecycle recovery fixture writes a valid SAFE checkpoint")
        var invalid_primary_snapshot: Dictionary = valid_lifecycle_snapshot.duplicate(true)
        invalid_primary_snapshot["current_room_id"] = "rift_sanctum"
        _expect(ProfileStore.save_profile(save_test_path, invalid_primary_snapshot, 9), "Lifecycle recovery fixture writes a schema-valid but semantically invalid primary")
        var invalid_primary_model: RefCounted = run_model_script.new()
        var invalid_primary_data: Dictionary = ProfileStore.load_profile(save_test_path, 9)
        _expect(not bool(invalid_primary_model.call("load_checkpoint_data", invalid_primary_data)), "Run model rejects a schema-valid primary with mismatched save-point state")
        var backup_lifecycle_data: Dictionary = ProfileStore.load_backup_profile(save_test_path, 9)
        var recovered_lifecycle_model: RefCounted = run_model_script.new()
        _expect(not backup_lifecycle_data.is_empty() and bool(recovered_lifecycle_model.call("load_checkpoint_data", backup_lifecycle_data)), "Continue can recover the last-known-good SAFE checkpoint after semantic primary rejection")
        _expect(int(recovered_lifecycle_model.get("seed_value")) == 90101 and str(recovered_lifecycle_model.get("current_room_id")) == "checkpoint", "Recovered checkpoint preserves its original seed and safe room")
        for test_path in [save_test_absolute, save_test_backup_absolute, save_test_temp_absolute]:
            if FileAccess.file_exists(test_path):
                DirAccess.remove_absolute(test_path)
        var legacy_profile_model: RefCounted = run_model_script.new()
        _expect(legacy_profile_model.call("get_stage_count") == 4, "Boss progression reward pool has a bounded next-stage range")
        _expect(legacy_profile_model.call("get_zone_firearm_pool", 1).has("machine_gun") and legacy_profile_model.call("get_zone_firearm_pool", 1).has("china_broom_shotgun"), "Boss firearm rewards can draw only from the next stage firearm pool")
        _expect(legacy_profile_model.call("get_zone_vigor_pool", 1).has("murder_of_crows"), "Boss Vigor rewards can draw only from the next stage Vigor pool")
        _expect(Enemy3D.MINIBOSS_ATTACK_PATTERNS.size() >= 3 and Enemy3D.BOSS_ATTACK_PATTERNS.size() >= 4, "Minibosses and bosses have distinct multi-pattern combat rotations")
        _expect(Enemy3D.BOSS_ATTACK_PATTERNS.has("elite_volley") and Enemy3D.MINIBOSS_ATTACK_PATTERNS.has("elite_charge"), "Elite combat rotations include ranged volleys and movement-based attacks")
        legacy_profile_model.set("boss_equipment_reward_kind", "firearm")
        legacy_profile_model.set("boss_equipment_reward_id", "machine_gun")
        legacy_profile_model.call("begin_run", 9001, 0)
        _expect(str(legacy_profile_model.get("boss_equipment_reward_id")).is_empty() and str(legacy_profile_model.get("boss_equipment_reward_kind")).is_empty(), "A fresh run cannot inherit an unclaimed Boss progression reward")
        legacy_profile_model.call("load_checkpoint_data", {"profile_version": 1, "stage_index": 2, "checkpoint_room_id": "checkpoint", "banked_currency": 900})
        _expect(str(legacy_profile_model.get("current_room_id")) == "entrance" and int(legacy_profile_model.get("stage_index")) == 0, "Legacy pre-v2 profile cannot send a fresh run to an unearned checkpoint")
        _expect(int(legacy_profile_model.get("banked_currency")) == 0 and not bool(legacy_profile_model.get("checkpoint_activated")), "Legacy profile reset clears stale checkpoint and pre-1.0 progression")
        legacy_profile_model.set("banked_currency", 500)
        legacy_profile_model.get("permanent_upgrades")["vitality"] = 3
        legacy_profile_model.call("load_checkpoint_data", {"profile_version": 7, "save_point_id": "checkpoint", "current_room_id": "checkpoint", "checkpoint_room_id": "checkpoint", "checkpoint_activated": false, "banked_currency": 50})
        _expect(str(legacy_profile_model.get("current_room_id")) == "entrance" and int(legacy_profile_model.get("banked_currency")) == 0, "An unactivated SAFE snapshot is rejected and the campaign resets")
        var reward_restore_model: RefCounted = run_model_script.new()
        var reward_snapshot := {
            "profile_version": 9, "save_point_id": "rift_sanctum", "current_room_id": "rift_sanctum",
            "checkpoint_room_id": "entrance", "checkpoint_activated": false, "checkpoint_activations": 0,
            "stage_index": 0, "seed_value": 7123, "map_seed_value": 7123, "boss_defeated": true,
            "boss_equipment_reward_kind": "firearm", "boss_equipment_reward_id": "machine_gun",
            "run_items": ["broadsider_pistol"]
        }
        _expect(reward_restore_model.call("load_checkpoint_data", reward_snapshot), "Post-boss save accepts a valid progression reward snapshot")
        _expect(str(reward_restore_model.get("boss_equipment_reward_id")) == "machine_gun" and str(reward_restore_model.get("boss_equipment_reward_kind")) == "firearm", "Boss progression reward survives Continue")
        var invalid_reward_snapshot := reward_snapshot.duplicate(true)
        invalid_reward_snapshot["boss_equipment_reward_id"] = "not_a_real_weapon"
        var invalid_reward_model: RefCounted = run_model_script.new()
        _expect(invalid_reward_model.call("load_checkpoint_data", invalid_reward_snapshot) and str(invalid_reward_model.get("boss_equipment_reward_id")).is_empty(), "Invalid saved boss reward IDs are discarded safely")
        var invalid_stage_model: RefCounted = run_model_script.new()
        var invalid_stage_snapshot := {
            "profile_version": 9, "save_point_id": "checkpoint", "current_room_id": "checkpoint",
            "checkpoint_room_id": "checkpoint", "checkpoint_activated": true, "checkpoint_activations": 1,
            "stage_index": 999, "seed_value": 12345, "boss_defeated": false
        }
        _expect(not invalid_stage_model.call("load_checkpoint_data", invalid_stage_snapshot) and int(invalid_stage_model.get("stage_index")) == 0, "Out-of-range stage indices invalidate a checkpoint instead of being silently clamped")
        var mismatched_save_model: RefCounted = run_model_script.new()
        var mismatched_snapshot := invalid_stage_snapshot.duplicate(true)
        mismatched_snapshot["stage_index"] = 0
        mismatched_snapshot["current_room_id"] = "rift_sanctum"
        _expect(not mismatched_save_model.call("load_checkpoint_data", mismatched_snapshot), "A save-point ID cannot be paired with a different current room")

        var sanitized_model: RefCounted = run_model_script.new()
        sanitized_model.call("begin_run", 424240, 0)
        sanitized_model.call("add_run_item", "broadsider_pistol")
        sanitized_model.call("add_run_item", "shock_jockey")
        sanitized_model.set("current_room_id", "checkpoint")
        sanitized_model.call("activate_checkpoint")
        var sanitized_snapshot: Dictionary = sanitized_model.call("checkpoint_save_data")
        sanitized_snapshot["run_items"] = ["broadsider_pistol", "shock_jockey", "not_a_weapon", "broadsider_pistol"]
        sanitized_snapshot["equipped_firearms"] = ["rpg", "broadsider_pistol", "machine_gun"]
        sanitized_snapshot["equipped_vigors"] = ["devils_kiss", "shock_jockey", "possession"]
        sanitized_snapshot["weapon_upgrades"] = {"rpg": 3, "broadsider_pistol": 9}
        sanitized_snapshot["special_skills"] = {"burning_halo": true, "weapon_specialist:rpg": true, "unknown_skill": true}
        sanitized_snapshot["vigor_abilities"] = {"shock_jockey": true, "possession": true}
        var sanitized_continue: RefCounted = run_model_script.new()
        _expect(sanitized_continue.call("load_checkpoint_data", sanitized_snapshot), "A structurally valid checkpoint can be restored after sanitizing item references")
        _expect(sanitized_continue.get("run_items").size() == 2 and sanitized_continue.get("equipped_firearms") == ["broadsider_pistol"] and sanitized_continue.get("equipped_vigors") == ["shock_jockey"], "Continue filters unknown items and enforces collection-backed two-slot loadouts")
        _expect(int(sanitized_continue.get("weapon_upgrades").get("broadsider_pistol")) == 3 and not sanitized_continue.get("weapon_upgrades").has("rpg") and bool(sanitized_continue.get("special_skills").get("burning_halo")) and not sanitized_continue.get("special_skills").has("weapon_specialist:rpg") and bool(sanitized_continue.get("vigor_abilities").get("shock_jockey")) and not sanitized_continue.get("vigor_abilities").has("possession"), "Continue restores one-time abilities only for collected equipment and ignores invalid references")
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
        var first_graph: Array = run_model.get("rooms").duplicate(true)
        var first_centers: Dictionary = run_model.get("room_centers").duplicate(true)
        var first_sizes: Dictionary = run_model.get("room_sizes").duplicate(true)
        var first_corridors: Array = run_model.call("get_corridor_links")
        _expect(StageData.ROOM_IDS.size() == 9 and first_centers.size() == StageData.ROOM_IDS.size() and first_sizes.size() == StageData.ROOM_IDS.size() and StageData.ROOM_TINTS.size() == StageData.ROOM_IDS.size(), "Generated stage defines a coordinate and visual tint for every room")
        _expect(run_model.get("rooms").size() == StageData.ROOM_IDS.size() and first_corridors.size() >= 7, "Procedural graph contains every room and a connected corridor network")
        var graph_lookup: Dictionary = {}
        for room in first_graph:
            graph_lookup[str(room.get("id"))] = room.get("links", []).duplicate()
        for room_id in StageData.ROOM_IDS:
            _expect(graph_lookup.has(room_id) and first_centers.has(room_id) and StageData.ROOM_TINTS.has(room_id), "Generated room %s has graph, position and visual data" % room_id)
            var generated_size: Vector2 = first_sizes[room_id]
            _expect(generated_size.x >= 21.0 and generated_size.x <= 29.0 and generated_size.y >= 21.0 and generated_size.y <= 29.0, "Generated room %s stays within safe geometry bounds" % room_id)
            _expect(run_model.call("_has_route", graph_lookup, "entrance", room_id), "Generated room %s is reachable from the entrance" % room_id)
            for neighbor in graph_lookup.get(room_id, []):
                _expect(graph_lookup.get(str(neighbor), []).has(room_id), "Generated graph edge %s to %s is bidirectional" % [room_id, neighbor])
        _expect(run_model.call("_has_route", graph_lookup, "entrance", "rift_sanctum"), "Every generated stage has a guaranteed entrance-to-boss route")
        var first_shop: String = str(run_model.get("merchant_room_id"))
        _expect(first_shop in ["west_gallery", "east_foundry"], "Merchant is assigned to a reachable branch socket")
        run_model.call("begin_run", 424242, 0)
        _expect(run_model.get("rooms") == first_graph and run_model.get("room_centers") == first_centers and run_model.get("room_sizes") == first_sizes and run_model.call("get_corridor_links") == first_corridors, "Same seed exactly reproduces graph, layout and corridors")
        run_model.call("begin_run", 424243, 0)
        _expect(run_model.get("room_centers") != first_centers or run_model.get("rooms") != first_graph, "Different seeds produce a different stage layout or topology")
        var observed_layout_variants: Dictionary = {}
        for seed_sample in range(1, 40):
            run_model.call("begin_run", seed_sample, 0)
            observed_layout_variants[int(run_model.get("layout_variant"))] = true
        _expect(observed_layout_variants.size() == 3, "Seed sweep exercises all three procedural route topologies")
        _expect(run_model.call("get_zone_firearm_pool") == ["broadsider_pistol"], "Zone 1 Early Game restricts firearm drops to the Broadsider Pistol")
        _expect(run_model.call("get_zone_vigor_pool").size() == 2 and "devils_kiss" in run_model.call("get_zone_vigor_pool") and "possession" in run_model.call("get_zone_vigor_pool"), "Zone 1 Early Game restricts Vigor drops to Devil's Kiss and Possession")
        var loot_table_script: GDScript = load("res://scripts/roguelite_loot_table.gd")
        var loot_rng := RandomNumberGenerator.new()
        loot_rng.seed = 881122
        var normal_min := 999
        var normal_max := 0
        var miniboss_min := 999
        var miniboss_max := 0
        for roll_index in range(1000):
            var normal_amount := int(loot_table_script.roll_currency_amount(0, loot_rng, "enemy"))
            var container_amount := int(loot_table_script.roll_currency_amount(0, loot_rng, "container"))
            var miniboss_amount := int(loot_table_script.roll_currency_amount(0, loot_rng, "miniboss"))
            normal_min = mini(normal_min, mini(normal_amount, container_amount))
            normal_max = maxi(normal_max, maxi(normal_amount, container_amount))
            miniboss_min = mini(miniboss_min, miniboss_amount)
            miniboss_max = maxi(miniboss_max, miniboss_amount)
        _expect(normal_min >= 1 and normal_max <= 100, "Zone 1 ordinary enemy and container currency rolls stay within 1-100")
        _expect(miniboss_min >= 50 and miniboss_max <= 100, "Zone 1 miniboss currency rolls stay within 50-100")
        _expect(int(loot_table_script.roll_currency_amount(0, loot_rng, "boss")) == 100, "Boss always drops exactly 100 currency")
        var later_currency_caps := [100, 150, 200, 250]
        for currency_stage in range(4):
            _expect(int(loot_table_script.currency_ceiling(currency_stage)) == later_currency_caps[currency_stage], "Stage %d currency ceiling is progression-bounded" % (currency_stage + 1))
        run_model.call("begin_run", 424242, 0)
        _expect(int(run_model.call("get_room_encounter_count", "combat_01")) == 3 and int(run_model.call("get_room_encounter_count", "elite")) == 4, "First stage uses the baseline encounter density")
        var composition_model: RefCounted = run_model_script.new()
        composition_model.call("begin_run", 424242, 0)
        composition_model.set("miniboss_room_id", "elite")
        var stage_one_composition: Array = composition_model.call("get_room_encounter_composition", "combat_01")
        _expect(stage_one_composition.size() == 3, "Combat room composition matches its stage encounter count")
        _expect(stage_one_composition.all(func(role: Dictionary) -> bool: return str(role.get("role_id")) in ["frontline", "marksman"] and bool(role.get("is_ranged")) == (str(role.get("role_id")) == "marksman")), "Encounter composition uses only supported frontline and marksman roles")
        _expect(stage_one_composition.filter(func(role: Dictionary) -> bool: return bool(role.get("is_ranged"))).size() == 1, "Early-stage combat rooms use a controlled single-marksman mix")
        var repeated_stage_one_composition: Array = composition_model.call("get_room_encounter_composition", "combat_01")
        _expect(stage_one_composition == repeated_stage_one_composition, "Identical map seeds reproduce identical room compositions")
        var junction_composition_before_rest: Array = composition_model.call("get_room_encounter_composition", "junction")
        composition_model.call("reroll_stage_content")
        _expect(junction_composition_before_rest == composition_model.call("get_room_encounter_composition", "junction"), "SAFE content rerolls preserve compositions in rooms unaffected by the roaming miniboss")
        var relocated_miniboss_room := str(composition_model.get("miniboss_room_id"))
        var relocated_miniboss_composition: Array = composition_model.call("get_room_encounter_composition", relocated_miniboss_room)
        _expect(not relocated_miniboss_composition.is_empty() and bool(relocated_miniboss_composition[0].get("is_miniboss")), "SAFE rest moves the miniboss and reserves its encounter slot in the newly assigned room")
        composition_model.call("begin_run", 424242, 3)
        composition_model.set("miniboss_room_id", "elite")
        var final_stage_composition: Array = composition_model.call("get_room_encounter_composition", "combat_01")
        _expect(final_stage_composition.size() == 4 and final_stage_composition.filter(func(role: Dictionary) -> bool: return bool(role.get("is_ranged"))).size() == 2, "Late-stage combat rooms add a second ranged-support role within the encounter cap")
        for safe_room in ["entrance", "checkpoint", "guardian", "rift_sanctum"]:
            _expect(composition_model.call("get_room_encounter_composition", safe_room).is_empty(), "%s never receives an ordinary encounter composition" % safe_room)
        composition_model.call("begin_run", 424242, 0)
        composition_model.set("miniboss_room_id", "elite")
        var elite_composition: Array = composition_model.call("get_room_encounter_composition", "elite")
        _expect(elite_composition.size() == 4 and str(elite_composition[0].get("role_id")) == "miniboss" and bool(elite_composition[0].get("is_miniboss")), "Miniboss rooms reserve their first encounter slot for the actual miniboss")
        _expect(int(run_model.call("get_room_encounter_count", "checkpoint")) == 0 and int(run_model.call("get_room_encounter_count", "guardian")) == 0, "SAFE and Guardian rooms are excluded from ordinary encounter scaling")
        run_model.call("begin_run", 424242, 1)
        _expect(int(run_model.call("get_room_encounter_count", "combat_01")) == 3, "Second stage preserves baseline enemy counts before the later difficulty milestone")
        run_model.call("begin_run", 424242, 2)
        _expect(int(run_model.call("get_room_encounter_count", "combat_01")) == 4 and int(run_model.call("get_room_encounter_count", "west_gallery")) == 3 and int(run_model.call("get_room_encounter_count", "elite")) == 5, "Third stage increases regular and elite encounter density")
        run_model.call("begin_run", 424242, 3)
        _expect(int(run_model.call("get_room_encounter_count", "combat_01")) == 4 and int(run_model.call("get_room_encounter_count", "elite")) == 5, "Final stage keeps encounter density within its mobile-safe cap")
        run_model.call("begin_run", 424242, 1)
        var zone_two_firearms: Array = run_model.call("get_zone_firearm_pool")
        var zone_two_vigors: Array = run_model.call("get_zone_vigor_pool")
        var zone_two_difficulty := float(run_model.call("get_zone_difficulty_scale"))
        _expect("machine_gun" in zone_two_firearms and "china_broom_shotgun" in zone_two_firearms and "rpg" not in zone_two_firearms, "Zone 2 unlocks its mid-tier firearm families without exposing endgame weapons")
        _expect("murder_of_crows" in zone_two_vigors and "undertow" not in zone_two_vigors, "Zone 2 unlocks its next Vigor while keeping later powers gated")
        run_model.call("begin_run", 424242, 2)
        _expect("huntsman_carbine" in run_model.call("get_zone_firearm_pool") and "volley_gun" in run_model.call("get_zone_firearm_pool") and "heater" in run_model.call("get_zone_firearm_pool") and "rpg" not in run_model.call("get_zone_firearm_pool") and "shock_jockey" in run_model.call("get_zone_vigor_pool"), "Zone 3 advances firearm and Vigor progression without exposing endgame ordnance")
        run_model.call("begin_run", 424242, 3)
        _expect("rpg" in run_model.call("get_zone_firearm_pool") and "undertow" in run_model.call("get_zone_vigor_pool") and float(run_model.call("get_zone_difficulty_scale")) > zone_two_difficulty, "Final zone unlocks the full arsenal and increases encounter difficulty")
        run_model.call("begin_run", 424242, 0)
        _expect(str(run_model.get("merchant_room_id")) == first_shop, "Same run seed reproduces merchant placement")
        var first_miniboss_room := str(run_model.get("miniboss_room_id"))
        _expect(first_shop != first_miniboss_room, "Generated miniboss encounter never overlaps the merchant room")
        var miniboss_reward_model: RefCounted = run_model_script.new()
        miniboss_reward_model.call("begin_run", 424243, 0)
        miniboss_reward_model.set("current_room_id", "elite")
        _expect(miniboss_reward_model.call("claim_miniboss_vigor_reward"), "First miniboss defeat claims the district's one-time Vigor reward")
        _expect(not miniboss_reward_model.call("claim_miniboss_vigor_reward"), "A respawned miniboss cannot claim a second Vigor reward")
        miniboss_reward_model.call("reroll_stage_content")
        _expect(str(miniboss_reward_model.get("merchant_room_id")) != str(miniboss_reward_model.get("miniboss_room_id")), "SAFE rest keeps merchant and miniboss in separate rooms")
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
        _expect(int(checkpoint_data.get("profile_version", 0)) == 9 and str(checkpoint_data.get("save_point_id")) == "checkpoint" and bool(checkpoint_data.get("checkpoint_activated")), "Checkpoint profile v9 records the explicit save point and separate two-slot loadouts")
        _expect(int(checkpoint_data.get("banked_currency", -1)) == 13, "Checkpoint save data contains secured currency")
        run_model.call("collect_run_currency", 99)
        run_model.call("add_run_item", "temporary_blade")
        var previous_death_map_seed := int(run_model.get("map_seed_value"))
        run_model.call("die_and_reset_run")
        _expect(int(run_model.get("map_seed_value")) != previous_death_map_seed, "A full death reset creates a fresh procedural map seed")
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
        run_model.set("current_room_id", "checkpoint")
        var post_boss_checkpoint_profile: Dictionary = run_model.call("checkpoint_save_data")
        _expect(str(post_boss_checkpoint_profile.get("save_point_id")) == "checkpoint" and bool(post_boss_checkpoint_profile.get("boss_defeated")), "SAFE snapshot after boss victory keeps the checkpoint save point and defeated-boss state")
        var post_boss_checkpoint_resume: RefCounted = load("res://scripts/roguelite_run.gd").new()
        _expect(bool(post_boss_checkpoint_resume.call("load_checkpoint_data", post_boss_checkpoint_profile)), "Continue accepts a SAFE save created after the boss is defeated")
        _expect(bool(post_boss_checkpoint_resume.get("boss_defeated")) and str(post_boss_checkpoint_resume.get("current_room_id")) == "checkpoint", "Post-boss SAFE Continue preserves the defeated guardian and resumes at SAFE")
        run_model.call("load_checkpoint_data", boss_profile)
        run_model.call("travel_to", "elite")
        run_model.call("travel_to", "checkpoint")
        run_model.call("travel_to", "guardian")
        _expect(run_model.call("travel_to", "rift_sanctum"), "Defeating the guardian opens the dedicated skill sanctum")
        _expect(run_model.call("purchase_special_upgrade", "burning_halo", 1), "Special ability mastery spends one boss-earned sigil in the post-boss sanctum")
        _expect(int(run_model.get("boss_skill_points")) == 0, "Sanctum mastery consumes the boss sigil instead of banked currency")
        _expect(not run_model.call("purchase_permanent_upgrade", "vitality"), "Baseline stats cannot be purchased in the special skill sanctum")
        _expect(run_model.call("complete_stage"), "Completing the post-boss sanctum unlocks the next district")
        _expect(int(run_model.get("stage_index")) == 1 and str(run_model.get("current_room_id")) == "entrance", "Stage transition enters Gilded Ward at its entrance")
        run_model.call("collect_run_currency", 40)
        run_model.call("die_and_reset_run")
        _expect(int(run_model.get("stage_index")) == 0 and int(run_model.get("banked_currency")) == 0 and not bool(run_model.get("special_skills").get("burning_halo", false)), "Death on a later stage wipes the entire campaign, including one-time Sanctum skills")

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


    if not failures.is_empty():
        for failure: String in failures:
            push_error(failure)
        quit(1)
        return

    await _story_tests()

    var launcher_scene: PackedScene = load("res://scenes/main.tscn")
    _expect(launcher_scene != null, "Cloudreach title launcher scene loads")
    if launcher_scene != null:
        var launcher: Node2D = launcher_scene.instantiate()
        root.add_child(launcher)
        await process_frame
        _expect(launcher.get("menu_start_button") is Button and launcher.get("menu_start_button").text == "NEW GAME", "Title menu exposes an explicit New Game action")
        _expect(launcher.get("continue_button") is Button, "Title menu provides Continue for validated safe-point saves")
        var title_panel: Node = launcher.get("menu_start_button").get_parent()
        var title_button_labels: Array[String] = []
        for child in title_panel.get_children():
            if child is Button:
                title_button_labels.append(child.text)
        _expect(title_button_labels.has("SETTINGS") and title_button_labels.has("CONTROLS") and title_button_labels.has("EXIT GAME"), "Title menu includes Settings, Controls and Exit Game")
        _expect(launcher.get("title_controls_panel") is Panel and not launcher.get("title_controls_panel").visible, "Title Controls has its own sub-panel")
        launcher.call("_open_title_controls")
        _expect(launcher.get("title_controls_panel").visible, "Title Controls panel opens")
        launcher.call("_close_title_subpanel")
        launcher.call("_request_title_exit")
        _expect(launcher.get("title_exit_panel").visible, "Title Exit Game requires explicit confirmation")
        launcher.call("_cancel_title_exit")
        _expect(launcher.get("title_menu_panel").visible, "Cancelling title exit restores the main title menu")
        for brand_path in [ProjectSettings.get_setting("application/config/icon"), ProjectSettings.get_setting("application/boot_splash/image"), "res://assets/brand/title_art.png", "res://assets/brand/loading_cloudreach.png", "res://assets/brand/loading_gilded.png", "res://assets/brand/loading_undertow.png", "res://assets/brand/loading_riftscar.png"]:
            _expect(ResourceLoader.exists(str(brand_path)), "Brand art exists: " + str(brand_path))
        launcher.free()
        await process_frame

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
        var stage_graph_links: Array = roguelite.get("run_model").call("get_corridor_links")
        var room_link_bridges: Array = roguelite.get("world_root").get_children().filter(func(child: Node) -> bool: return child is StaticBody3D and str(child.name).begins_with("Room Link Bridge "))
        var bridge_names: Array[String] = []
        for bridge in room_link_bridges:
            bridge_names.append(str(bridge.name))
        _expect(room_link_bridges.size() == stage_graph_links.size(), "Every campaign graph edge has a physical room-link bridge")
        _expect(bridge_names.any(func(name: String) -> bool: return name.contains("checkpoint") and name.contains("elite")), "The SAFE approach has a physical room-link bridge")
        _expect(bridge_names.any(func(name: String) -> bool: return name.contains("checkpoint") and name.contains("guardian")), "The Guardian approach has a physical room-link bridge")
        _expect(room_link_bridges.all(func(bridge: Node) -> bool: return bridge.get_children().any(func(child: Node) -> bool: return child is CollisionShape3D)), "Every room-link bridge has a matching collision shape")
        _expect(roguelite.get("player") is CharacterBody3D, "Playable stage creates the 3D Pathfinder")
        _expect(roguelite.get("pause_input") is Node and roguelite.get("pause_input").process_mode == Node.PROCESS_MODE_ALWAYS, "Pause input bridge remains active while SceneTree is paused")
        _expect(roguelite.get("pause_layer") is CanvasLayer and roguelite.get("pause_layer").process_mode == Node.PROCESS_MODE_ALWAYS and roguelite.get("pause_button") is Button, "Pause overlay remains interactive and exposes a touch Pause button")
        _expect(roguelite.get("pause_button_layer") is CanvasLayer and roguelite.get("pause_button_layer").layer > roguelite.get("combat_touch_layer").get_parent().layer, "Pause touch button renders above the gameplay HUD")
        roguelite.set("move_vector", Vector2(1.0, 0.0))
        roguelite.call("_open_pause_menu")
        _expect(paused and roguelite.get("pause_layer").visible and roguelite.get("pause_menu_panel").visible, "Opening Pause freezes the SceneTree and displays the Pause Menu")
        _expect(roguelite.get("move_vector") == Vector2.ZERO, "Opening Pause clears held analog movement input")
        roguelite.call("_show_pause_settings")
        _expect(roguelite.get("pause_settings_panel").visible and not roguelite.get("pause_menu_panel").visible, "Pause Settings opens without resuming gameplay")
        roguelite.call("_show_pause_main")
        roguelite.call("_request_pause_confirmation", "title")
        _expect(roguelite.get("pause_confirm_panel").visible and str(roguelite.get("pause_confirm_message").text).contains("last SAFE / Sanctum save"), "Return to Title warns about unsaved run progress")
        roguelite.call("_cancel_pause_confirmation")
        roguelite.call("_resume_from_pause")
        _expect(not paused and not roguelite.get("pause_layer").visible, "Resume unpauses gameplay and hides the Pause Menu")
        _expect(roguelite.get("room_gate_areas").size() == 7, "Cloudreach builds only seven overworld region sensors; Sanctum is portal-loaded")
        _expect(roguelite.get_node_or_null("CloudreachStageWorld") is Node3D, "Cloudreach builds a stationary 3D stage world")
        _expect(roguelite.get("active_room_id") == "entrance", "New run starts in the safe entrance room")
        _expect(roguelite.get("run_hud") is Label, "Roguelite HUD displays stage and two-currency state")
        _expect(roguelite.get("run_hud").get_theme_color("font_color") == Color("#F7FBFF") and roguelite.get("run_hud").has_theme_color_override("font_outline_color") and roguelite.get("run_hud").get_theme_constant("outline_size") >= 1, "Primary HUD text uses bright cool-white lettering with a dark contrast outline")
        _expect(roguelite.get("ammo_hud").get_theme_color("font_color") == Color("#A9F0E7") and roguelite.get("room_notice").has_theme_color_override("font_outline_color"), "Ammo and room notices use distinct high-contrast accent colors with dark outlines")
        _expect(roguelite.get("reload_button").has_theme_color_override("font_outline_color") and roguelite.get("combat_touch_layer").get_node("Label_attack").has_theme_color_override("font_outline_color"), "Combat controls and touch labels retain readable outlined text")
        _expect(roguelite.get("shop_brass_button") is Button, "Roguelite shop controls are available for merchant rooms")
        _expect(roguelite.get("interact_button") is Button and not roguelite.get("interact_button").visible, "Interact control is hidden when no usable target is nearby")
        _expect(roguelite.get("reload_button") is Button and not roguelite.get("reload_button").visible, "Reload control is hidden before a firearm is available")
        _expect(roguelite.get("firearm_cycle_button") is Button and not roguelite.get("firearm_cycle_button").visible, "Firearm cycle control is hidden while slot 2 is empty")
        _expect(roguelite.get("vigor_cycle_button") is Button and not roguelite.get("vigor_cycle_button").visible, "Vigor cycle control is hidden while slot 2 is empty")
        _expect(roguelite.get("reload_button").size.x <= 64.0 and roguelite.get("reload_button").size.y <= 24.0, "Reload control uses a compact touch footprint")
        _expect(roguelite.get("firearm_cycle_button").size.x <= 64.0 and roguelite.get("vigor_cycle_button").size.x <= 44.0, "Weapon and Vigor cycle controls use compact touch footprints")
        _expect(roguelite.get("interact_button").z_index >= 50 and roguelite.get("interact_button").mouse_filter == Control.MOUSE_FILTER_STOP, "Contextual Interact control is raised above touch overlays and accepts taps")
        _expect(not roguelite.get("interact_button").get_global_rect().intersects(roguelite.get("combat_touch_layer").get_node("Label_volt").get_global_rect()), "Interact button does not cover the Vigor touch action")
        _expect(roguelite.get("combat_touch_layer").visible and roguelite.get("combat_touch_layer").get_parent() is CanvasLayer and roguelite.get("combat_touch_layer").get_parent().layer == 19, "Mobile combat pad renders on its dedicated overlay layer")
        for action_name in ["attack", "dodge", "fire", "volt"]:
            var touch_control: TouchScreenButton = roguelite.get("combat_touch_layer").get_node_or_null("Touch_" + action_name)
            var touch_caption: Label = roguelite.get("combat_touch_layer").get_node_or_null("Label_" + action_name)
            _expect(touch_control is TouchScreenButton and touch_control.visible and touch_caption is Label and touch_caption.visible, "Mobile %s button and caption remain visible" % action_name)
        var pickup_model: RefCounted = roguelite.get("run_model")
        pickup_model.call("add_run_item", "broadsider_pistol")
        pickup_model.call("equip_firearm", "broadsider_pistol")
        roguelite.get("unlocked_firearms").append("broadsider_pistol")
        roguelite.get("equipped_firearms").append("broadsider_pistol")
        roguelite.set("current_firearm_id", "broadsider_pistol")
        roguelite.call("collect_item_pickup", "firearm", "machine_gun")
        _expect(roguelite.get("equipped_firearms").size() == 2 and roguelite.get("equipped_firearms")[1] == "machine_gun", "New firearm automatically fills empty slot 2 while slot 1 stays equipped")
        _expect(roguelite.get("current_firearm_id") == "machine_gun" and roguelite.get("unlocked_firearms").has("broadsider_pistol"), "New firearm becomes active while the previous gun remains collected")
        roguelite.call("_refresh_run_ui")
        _expect(roguelite.get("firearm_cycle_button").visible, "Firearm cycle control appears once both weapon slots are occupied")
        roguelite.get("magazine_ammo")["machine_gun"] = 0
        roguelite.get("ammo_reserves")["light"] = 10
        roguelite.call("_refresh_run_ui")
        _expect(roguelite.get("reload_button").visible, "Reload control appears only when the magazine is not full and reserve ammo exists")
        pickup_model.call("add_run_item", "shock_jockey")
        pickup_model.call("equip_vigor_from_pickup", "shock_jockey")
        roguelite.get("unlocked_vigors").append("shock_jockey")
        roguelite.get("equipped_vigors").append("shock_jockey")
        roguelite.set("current_vigor_id", "shock_jockey")
        roguelite.call("collect_item_pickup", "vigor", "possession")
        _expect(roguelite.get("equipped_vigors").size() == 2 and roguelite.get("equipped_vigors")[1] == "possession", "New Vigor automatically fills empty slot 2 while slot 1 stays equipped")
        _expect(roguelite.get("current_vigor_id") == "possession" and roguelite.get("unlocked_vigors").has("shock_jockey"), "New Vigor becomes active while the previous Vigor remains collected")
        roguelite.call("_refresh_run_ui")
        _expect(roguelite.get("vigor_cycle_button").visible, "Vigor cycle control appears once both Vigor slots are occupied")
        var firearm_before_tap := str(roguelite.get("current_firearm_id"))
        var gun_card: Control = roguelite.get("firearm_cycle_button").get_node("SwapCard")
        _expect(str(gun_card.call("offer")["id"]) != firearm_before_tap and not str(gun_card.call("offer")["id"]).is_empty(), "The gun swap card shows the stowed weapon")
        roguelite.get("game_hud").call("watch_loadout")
        roguelite.call("_on_firearm_cycle_button_pressed")
        roguelite.get("game_hud").call("watch_loadout")
        _expect(str(roguelite.get("game_hud").get("shown")["firearm"]) == str(roguelite.get("current_firearm_id")) and str(gun_card.call("offer")["id"]) == firearm_before_tap, "Swapping updates the weapon worn by FIRE and the card flips to the other one")
        _expect(str(roguelite.get("current_firearm_id")) != firearm_before_tap, "A short press on the firearm button cycles the equipped weapon")
        var vigor_before_tap := str(roguelite.get("current_vigor_id"))
        roguelite.call("_on_vigor_cycle_button_pressed")
        _expect(str(roguelite.get("current_vigor_id")) != vigor_before_tap, "A short press on the Vigor button cycles the equipped power")

        var player_for_pickups: CharacterBody3D = roguelite.get("player")
        var firearm_before_hold := str(roguelite.get("current_firearm_id"))
        roguelite.call("_spawn_ground_pickup", player_for_pickups.global_position, "firearm", "china_broom_shotgun")
        var pending_firearm: Area3D = roguelite.get("run_drops").back()
        roguelite.call("_on_equipment_pickup_entered", pending_firearm)
        roguelite.call("_update_interaction_target")
        _expect(not roguelite.get("interact_button").visible and roguelite.get("firearm_cycle_button").text == "HOLD GUN", "A full firearm loadout uses the existing GUN button instead of a separate Interact/Pickup prompt")
        roguelite.call("_on_firearm_cycle_button_down")
        roguelite.call("_on_firearm_hold_timeout")
        _expect(roguelite.get("equipped_firearms").has("china_broom_shotgun") and str(roguelite.get("current_firearm_id")) == "china_broom_shotgun", "Holding the GUN button replaces the currently selected firearm")
        _expect(roguelite.get("unlocked_firearms").has(firearm_before_hold), "Replacing a firearm preserves it in the campaign collection")
        roguelite.call("_on_firearm_cycle_button_pressed")
        _expect(str(roguelite.get("current_firearm_id")) == "china_broom_shotgun", "Releasing after a hold does not also trigger a weapon cycle")

        var vigor_before_hold := str(roguelite.get("current_vigor_id"))
        roguelite.call("_spawn_ground_pickup", player_for_pickups.global_position, "vigor", "devils_kiss")
        var pending_vigor: Area3D = roguelite.get("run_drops").back()
        roguelite.call("_on_equipment_pickup_entered", pending_vigor)
        roguelite.call("_update_interaction_target")
        _expect(not roguelite.get("interact_button").visible and roguelite.get("vigor_cycle_button").text == "HOLD VIGOR", "A full Vigor loadout uses the existing VIGOR button instead of a separate Interact/Pickup prompt")
        roguelite.call("_on_vigor_cycle_button_down")
        roguelite.call("_on_vigor_hold_timeout")
        _expect(roguelite.get("equipped_vigors").has("devils_kiss") and str(roguelite.get("current_vigor_id")) == "devils_kiss", "Holding the VIGOR button replaces the currently selected Vigor")
        _expect(roguelite.get("unlocked_vigors").has(vigor_before_hold), "Replacing a Vigor preserves it in the campaign collection")
        roguelite.call("_on_vigor_cycle_button_pressed")
        _expect(str(roguelite.get("current_vigor_id")) == "devils_kiss", "Releasing after a Vigor hold does not also trigger a cycle")
        # Restore the pristine campaign before the remaining fresh-run regressions.
        pickup_model.call("die_and_reset_run")
        roguelite.call("_restore_run_loadout")
        roguelite.get("ammo_reserves").clear()
        roguelite.get("magazine_ammo").clear()
        roguelite.set("current_firearm_id", "broadsider_pistol")
        roguelite.set("current_vigor_id", "shock_jockey")
        _expect(roguelite.call("_pickup_equip_slot", ["broadsider_pistol"], "broadsider_pistol") == 1, "A pickup targets empty slot 2 when slot 1 is occupied")
        _expect(roguelite.call("_pickup_equip_slot", ["shock_jockey"], "shock_jockey") == 1, "A new Vigor targets empty slot 2 when slot 1 is occupied")
        _expect(roguelite.call("_pickup_equip_slot", ["broadsider_pistol", "machine_gun"], "machine_gun") == 1, "A full two-gun loadout replaces the currently selected slot only")
        _expect(roguelite.call("_pickup_equip_slot", ["shock_jockey", "possession"], "shock_jockey") == 0, "A full two-Vigor loadout replaces the currently selected slot only")
        var locked_fire_touch: TouchScreenButton = roguelite.get("combat_touch_layer").get_node_or_null("Touch_fire")
        var locked_vigor_touch: TouchScreenButton = roguelite.get("combat_touch_layer").get_node_or_null("Touch_volt")
        var fire_lock_label: Label = roguelite.get("combat_touch_layer").get_node_or_null("Label_fire")
        var vigor_lock_label: Label = roguelite.get("combat_touch_layer").get_node_or_null("Label_volt")
        _expect(locked_fire_touch is TouchScreenButton and not locked_fire_touch.visible and locked_vigor_touch is TouchScreenButton and not locked_vigor_touch.visible and not fire_lock_label.visible and not vigor_lock_label.visible, "Locked firearm and Vigor touch actions stay hidden until collected")
        _expect(InputMap.has_action("dodge"), "Dedicated dodge action is registered for desktop and touch controls")
        var dodge_touch: TouchScreenButton = roguelite.get("combat_touch_layer").get_node_or_null("Touch_dodge")
        _expect(dodge_touch is TouchScreenButton and dodge_touch.visible, "Mobile combat HUD exposes a dedicated dodge touch button")
        roguelite.set("player_facing", Vector3(1, 0, 0))
        var dodge_hp_before := int(roguelite.get("player_health"))
        _expect(bool(roguelite.call("begin_dodge", Vector2.ZERO)), "Pathfinder can begin a directional dodge without movement input")
        _expect(float(roguelite.get("dodge_remaining")) > 0.0 and float(roguelite.get("dodge_cooldown_remaining")) > 0.0, "Dodge has a bounded dash window and cooldown")
        _expect(float(roguelite.get("player_invulnerability")) >= 0.24, "Dodge grants a short, explicit invulnerability window")
        _expect(not bool(roguelite.call("begin_dodge", Vector2.ZERO)), "Dodge cannot be repeatedly triggered during cooldown")
        roguelite.set("shield_value", 12.0)
        roguelite.set("shield_regen_delay_remaining", 1.25)
        var dodge_shield_before := float(roguelite.get("shield_value"))
        roguelite.call("take_player_damage", 12)
        _expect(int(roguelite.get("player_health")) == dodge_hp_before, "Dodge invulnerability prevents incoming damage during its active window")
        _expect(is_equal_approx(float(roguelite.get("shield_value")), dodge_shield_before), "Invulnerable hits do not drain Shield before the damage gate")
        _expect(is_equal_approx(float(roguelite.get("shield_regen_delay_remaining")), 1.25), "Ignored invulnerable hits do not restart the Shield regeneration delay")
        roguelite.set("shield_value", 0.0)
        roguelite.set("shield_regen_delay_remaining", 0.0)
        roguelite.set("dodge_remaining", 0.0)
        roguelite.set("dodge_cooldown_remaining", 0.0)
        roguelite.set("player_invulnerability", 0.0)
        _expect(bool(roguelite.call("begin_dodge", Vector2(1, 0))) and (roguelite.get("dodge_direction") as Vector3).dot(Vector3(0.707, 0, -0.707)) > 0.99, "Dodge direction follows camera-relative movement input")
        roguelite.set("dodge_remaining", 0.0)
        roguelite.set("dodge_cooldown_remaining", 0.0)
        roguelite.set("player_invulnerability", 0.0)
        _expect(roguelite.get("audio_manager").get("sfx_players").size() == 6 and roguelite.get("audio_manager").get("sfx_enabled"), "Playable roguelite stage has sound effects enabled")
        _expect((roguelite.get("player_sprite").get("data")["anims"] as Dictionary).has_all(["run", "aim", "cast", "stagger", "respawn", "interact", "pickup"]), "Detective atlas carries every extra animation")
        var stage_camera: Camera3D = roguelite.get("camera")
        roguelite.set("current_firearm_id", "birdseye_sniper")
        roguelite.call("_process", 1.0)
        _expect(stage_camera != null and is_equal_approx(stage_camera.size, float(Arsenal.firearm("birdseye_sniper").get("camera_view_size", 17.0)) * roguelite.VIEW_SCALE), "Bird's Eye Sniper expands orthographic battlefield visibility")
        _expect(is_equal_approx(float(Arsenal.firearm("birdseye_sniper").get("projectile_lifetime", 0.0)), 3.2), "Bird's Eye Sniper projectile has extended long-range travel time")
        roguelite.set("current_firearm_id", "broadsider_pistol")
        roguelite.call("_process", 1.0)
        _expect(stage_camera != null and is_equal_approx(stage_camera.size, 17.0 * roguelite.VIEW_SCALE), "Camera smoothly returns to standard framing after leaving the sniper")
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
        _expect(float(feedback_enemy.get("hit_reaction_time")) > 0.0 and is_equal_approx(float(feedback_enemy.get("flash_time")), 0.14), "Positive damage triggers a brief visual hit reaction and hit flash")
        var feedback_body: Sprite3D = feedback_enemy.get("body_visual")
        feedback_enemy.call("_physics_process", 0.03)
        _expect(feedback_body != null and feedback_body.modulate.r > 1.0 and str(feedback_body.get("anim")) == "hurt", "Enemy sprite flashes and plays its hurt animation on hit")
        var first_damage_position := damage_feedback.global_position
        feedback_enemy.call("take_damage", 7)
        var second_damage_feedback: Label3D = feedback_enemy.get("last_damage_feedback")
        _expect(second_damage_feedback != null and second_damage_feedback.global_position.distance_to(first_damage_position) > 0.2, "Rapid damage numbers stagger spatially instead of overlapping")
        var health_before_invalid_damage := int(feedback_enemy.get("health"))
        feedback_enemy.call("take_damage", 0)
        feedback_enemy.call("take_damage", -9)
        _expect(int(feedback_enemy.get("health")) == health_before_invalid_damage, "Zero or negative damage cannot heal or alter enemy health")
        feedback_enemy.queue_free()
        await process_frame
        _expect(roguelite.get("run_model").get("run_items").is_empty() and not bool(roguelite.get("fire_unlocked")) and not bool(roguelite.get("volt_unlocked")), "A fresh campaign starts with no weapons or special powers")
        _expect(not roguelite.get("combat_touch_layer").get_node("Touch_fire").visible and not roguelite.get("combat_touch_layer").get_node("Touch_volt").visible, "Locked firearm and Vigor touch actions stay hidden until collected")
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
        stage_player.global_position = roguelite.get("room_centers")["guardian"] + Vector3(0, 0.1, -8.0)
        roguelite.call("_update_interaction_target")
        _expect(str(roguelite.get("interaction_target")) == "archive_portal" and roguelite.get("interact_button").visible, "Post-boss Sanctum portal requires explicit interaction")
        roguelite.call("_interact")
        await process_frame
        _expect(bool(roguelite.get("in_archive_zone")) and roguelite.get("archive_zone") is Node3D, "Boss portal loads the central refuge as a separate scene")
        _expect(str(roguelite.get("run_model").get("current_room_id")) == "rift_sanctum" and bool(roguelite.get("run_model").call("can_save_here")), "Sanctum is the single post-boss Hub and an explicit save point")
        _expect(FileAccess.file_exists("user://emberwild_roguelite.json"), "Entering the central Hub writes a valid local checkpoint snapshot")
        _expect(roguelite.get("world_root").get_parent() == roguelite and not roguelite.get("world_root").visible, "Entering the central refuge suspends overworld rendering and physics without orphaning the scene")
        _expect(roguelite.get("archive_zone").get_node_or_null("SanctumKeeper") is Node3D and roguelite.get("archive_zone").get_node_or_null("ZoneFloor") is MeshInstance3D, "Central refuge scene contains its own architecture and NPC")
        _expect(str(roguelite.get("archive_zone").get_node("SanctumKeeper").get_child(0).get("sheet")) == "keeper", "The Sanctum Keeper has her own look, not the merchant's")
        _expect(roguelite.get("archive_zone").get_node_or_null("ChronicleDesk") is MeshInstance3D and roguelite.get("archive_zone").get_node_or_null("ChronicleLedger") is MeshInstance3D, "Sanctum contains a dedicated physical Chronicle manual-save desk")
        _expect(stage_player.get_parent() == roguelite, "Player and camera persist across dedicated zone transitions")
        stage_player.global_position = Vector3(-5.0, 0.1, -2.8)
        roguelite.call("_update_interaction_target")
        _expect(str(roguelite.get("interaction_target")) == "chronicle" and roguelite.get("interact_button").text == "SAVE", "Chronicle desk has a separate manual-save interaction from Skill Sanctum")
        roguelite.call("_interact")
        _expect(roguelite.get("chronicle_save_button").visible, "Chronicle interaction exposes the manual SAVE action")
        roguelite.call("_save_at_chronicle_desk")
        _expect(bool(roguelite.get("profile_saved")) and FileAccess.file_exists("user://emberwild_roguelite.json"), "Manual Chronicle save commits the current Sanctum campaign profile")
        var title_launcher := Node2D.new()
        title_launcher.set_script(load("res://scripts/game.gd"))
        root.add_child(title_launcher)
        await process_frame
        _expect(title_launcher.get("continue_button").visible, "Title screen exposes CONTINUE after a valid Sanctum manual save")
        title_launcher.queue_free()
        await process_frame
        roguelite.call("_close_interaction")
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
        stage_player.global_position = roguelite.get("room_centers")["combat_01"] + Vector3(0, 0.1, 0)
        roguelite.call("_on_region_body_entered", stage_player, "combat_01")
        await process_frame
        _expect(roguelite.get("active_room_id") == "combat_01", "Physical gate transition enters the first combat room")
        var expected_patrol_count := int(roguelite.get("run_model").call("get_room_encounter_count", "combat_01"))
        _expect(roguelite.get("enemies").size() == expected_patrol_count, "First promenade patrol matches its seeded encounter count")
        var live_room_composition: Array = roguelite.get("run_model").call("get_room_encounter_composition", "combat_01")
        var spawned_role_match := true
        for role_index in range(mini(live_room_composition.size(), roguelite.get("enemies").size())):
            var expected_role: Dictionary = live_room_composition[role_index]
            var spawned_enemy: Node3D = roguelite.get("enemies")[role_index]
            if str(spawned_enemy.get("encounter_role_id")) != str(expected_role.get("role_id")) or bool(spawned_enemy.get("is_ranged")) != bool(expected_role.get("is_ranged")):
                spawned_role_match = false
        _expect(spawned_role_match, "Live room spawns use the exact seeded role composition from the run model")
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
        _expect(not seen_drops.has("ammo_light") and not seen_drops.has("ammo_shells") and not seen_drops.has("ammo_rifle") and not seen_drops.has("ammo_heavy") and not seen_drops.has("ammo_explosive"), "Zone 1 containers cannot drop ammunition for firearms that have not entered progression")
        # Compare two fresh generations from the same explicit RNG seed. The
        # initial scene setup may already have consumed RNG values before this test.
        loot_rng.seed = loot_seed
        roguelite.call("_populate_stage_loot")
        var first_seeded_record: Dictionary = roguelite.get("stage_container_records")[0].duplicate(true)
        loot_rng.seed = loot_seed
        roguelite.call("_populate_stage_loot")
        var repeat_record: Dictionary = roguelite.get("stage_container_records")[0]
        _expect(first_seeded_record.get("position").is_equal_approx(repeat_record.get("position")) and str(first_seeded_record.get("drop_kind")) == str(repeat_record.get("drop_kind")), "Identical run seeds reproduce randomized container positions and contents")
        loot_rng.seed = loot_seed + 1
        roguelite.call("_populate_stage_loot")
        var alternate_record: Dictionary = roguelite.get("stage_container_records")[0]
        _expect(not first_seeded_record.get("position").is_equal_approx(alternate_record.get("position")) or str(first_seeded_record.get("drop_kind")) != str(alternate_record.get("drop_kind")), "Different run seeds randomize container positions and contents")
        var boss_test: CharacterBody3D = CharacterBody3D.new()
        boss_test.set_script(load("res://scripts/enemy_3d.gd"))
        boss_test.is_boss = true
        boss_test.game = roguelite
        boss_test.target = stage_player
        boss_test.position = Vector3(0, 0, -150)
        roguelite.add_child(boss_test)
        await process_frame
        _expect(boss_test.get_node_or_null("Sprite") is Sprite3D and str(boss_test.get("sprite_name")) == "warden", "Rift Warden uses its own armored boss sprite set")
        var roster: Script = load("res://scripts/enemy_3d.gd")
        var sheets: Array = roster.BOSS_LOOKS + roster.MINIBOSS_LOOKS
        for pool in roster.FRONTLINE_LOOKS + roster.RANGED_LOOKS:
            sheets += pool
        var missing := []
        for sheet_name in sheets:
            for suffix in ["", "_fx"]:
                if not FileAccess.file_exists("res://assets/sprites/%s%s.json" % [sheet_name, suffix]) or not ResourceLoader.exists("res://assets/sprites/%s%s.png" % [sheet_name, suffix]):
                    missing.append(sheet_name + suffix)
        _expect(missing.is_empty(), "Every district enemy has sprite and death sheets: %s" % str(missing))
        var actor_script: Script = load("res://scripts/sprite_actor.gd")
        actor_script.clear_cache()
        actor_script.warm(roster.district_sheets(2))
        _expect(actor_script._cache.has("tidebell_fx") and actor_script._cache.has("diver"), "District art is loaded before combat starts")
        var backdrop_script: Script = load("res://scripts/rift_backdrop.gd")
        var missing_views := []
        for view_name in backdrop_script.NAMES:
            for suffix in ["", "_drift"]:
                if not ResourceLoader.exists("res://assets/backdrops/%s%s.png" % [view_name, suffix]):
                    missing_views.append(view_name + suffix)
        _expect(missing_views.is_empty(), "Every district has a painted backdrop: %s" % str(missing_views))
        var city: Node3D = roguelite.get("world_root").get_node_or_null("CityScape")
        _expect(city != null and city.get("walls").size() > 20, "Rooms are enclosed by city walls")
        if city != null:
            var blocked := 0
            for wall in city.get("walls"):
                var box: AABB = wall["box"]
                for link in roguelite.get("world_root").get_children():
                    if str(link.name).begins_with("Room Link Bridge"):
                        # The walking line down the middle of each bridge must stay open.
                        var length: float = (link.get_child(1) as CollisionShape3D).shape.size.z
                        var tip: Vector3 = link.transform * Vector3(0, 0.9, length * 0.5)
                        var tail: Vector3 = link.transform * Vector3(0, 0.9, -length * 0.5)
                        if box.intersects_segment(tail, tip) != null:
                            blocked += 1
            _expect(blocked == 0, "No wall closes a walkway between rooms")
            var near_wall: Dictionary = city.get("walls").filter(func(w: Dictionary) -> bool: return w["near"])[0]
            var room: Rect2 = near_wall["room"]
            city.call("refresh", Vector3(room.get_center().x, 0.1, room.get_center().y))
            var faded: StandardMaterial3D = near_wall["mesh"].material_override
            _expect(is_equal_approx(faded.albedo_color.a, 0.1), "Camera-side walls turn 90% see-through while inside a room")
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
        var merchant_position: Vector3 = roguelite.get("room_centers")[merchant_id] + Vector3(0, 0, -5.8)
        stage_player_for_props.global_position = merchant_position
        _expect(int(model.call("get_room_encounter_count", merchant_id)) == 0, "No hostiles ever spawn in the Wayfarer's room")
        var intruder_at: Vector3 = roguelite.call("outside_sanctuary", merchant_position)
        _expect(Vector2(intruder_at.x, intruder_at.z).distance_to(Vector2(roguelite.get("room_centers")[merchant_id].x, roguelite.get("room_centers")[merchant_id].z)) >= 9.5, "Chasing hostiles are held outside the shop sanctuary")
        var ward_shot := Node3D.new()
        ward_shot.set_script(load("res://scripts/projectile_3d.gd"))
        ward_shot.set("game", roguelite)
        ward_shot.set("is_enemy_projectile", true)
        ward_shot.set("speed", 0.0)
        roguelite.add_child(ward_shot)
        ward_shot.global_position = roguelite.get("room_centers")[merchant_id] + Vector3(2.0, 1.0, 0.0)
        ward_shot.call("_physics_process", 0.016)
        _expect(ward_shot.is_queued_for_deletion(), "Enemy shots are stopped by the shop ward")
        for gate_zone in roguelite.get("room_gate_areas"):
            var deferred := true
            for link in gate_zone.get_signal_connection_list("body_entered"):
                deferred = deferred and bool(int(link["flags"]) & CONNECT_DEFERRED)
            _expect(deferred, "Room entry runs outside the physics query flush")
        roguelite.call("_update_interaction_target")
        _expect(roguelite.get("interact_button").visible and not roguelite.get("shop_brass_button").visible, "Merchant prompts interaction without opening the shop automatically")
        roguelite.call("_interact")
        _expect(roguelite.get("shop_brass_button").visible and roguelite.get("shop_tonic_button").visible and roguelite.get("shop_weapon_upgrade_button").visible and roguelite.get("shop_ammo_button").visible, "Merchant shop opens only after explicit interaction and exposes supplies")
        # Coins picked up during earlier combat depend on timing: start from zero.
        model.set("run_currency", 0)
        model.call("collect_run_currency", 30)
        model.call("add_run_item", "broadsider_pistol")
        roguelite.get("unlocked_firearms").append("broadsider_pistol")
        roguelite.set("fire_unlocked", true)
        roguelite.set("current_firearm_id", "broadsider_pistol")
        roguelite.call("_set_action_unlocked", "fire", true)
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
        model.set("current_room_id", "elite")
        roguelite.set("active_room_id", "elite")
        model.set("checkpoint_activated", false)
        model.set("checkpoint_activations", 0)
        var checkpoint_center: Vector3 = roguelite.get("room_centers").get("checkpoint", Vector3.ZERO)
        stage_player_for_props.global_position = checkpoint_center + Vector3(0, 0.1, 0)
        roguelite.call("_sync_room_region_from_position")
        _expect(str(model.get("current_room_id")) == "checkpoint" and bool(model.get("checkpoint_activated")) and int(model.get("checkpoint_activations")) == 1 and FileAccess.file_exists("user://emberwild_roguelite.json"), "Entering SAFE through the room-position fallback activates and autosaves the campaign")
        roguelite.call("_update_interaction_target")
        _expect(roguelite.get("interact_button").visible and not roguelite.get("vitality_button").visible, "Safe-zone upgrade menu stays closed until interaction")
        var previous_shop_room := str(model.get("merchant_room_id"))
        var previous_miniboss_room := str(model.get("miniboss_room_id"))
        var previous_stage_seed := int(model.get("seed_value"))
        var previous_map_seed := int(model.get("map_seed_value"))
        var previous_map_centers: Dictionary = model.get("room_centers").duplicate(true)
        var previous_container_position: Vector3 = roguelite.get("stage_container_records")[0].get("position")
        roguelite.call("_interact")
        _expect(str(model.get("merchant_room_id")) != previous_shop_room, "SAFE rest relocates the travelling merchant to a different valid socket")
        _expect(str(model.get("miniboss_room_id")) != previous_miniboss_room, "SAFE rest relocates the miniboss to a different room in the same district")
        _expect(int(model.get("seed_value")) != previous_stage_seed and int(model.get("map_seed_value")) == previous_map_seed, "SAFE rest rerolls content seed while preserving the immutable map seed")
        _expect(model.get("room_centers") == previous_map_centers, "SAFE rest preserves the generated stage layout and route topology")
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
        var expected_respawn_count := int(roguelite.get("run_model").call("get_room_encounter_count", "combat_01"))
        _expect(roguelite.get("enemies").size() == expected_respawn_count, "Ordinary enemies respawn with the same seeded encounter count after resting")
        model.set("current_room_id", "checkpoint")
        roguelite.set("active_room_id", "checkpoint")
        var guardian_center: Vector3 = roguelite.get("room_centers").get("guardian", Vector3.ZERO)
        stage_player_for_props.global_position = guardian_center + Vector3(0, 0.1, 0)
        roguelite.call("_sync_room_region_from_position")
        _expect(roguelite.call("guardian_sealed") and not roguelite.get("enemies").any(func(enemy: Node3D) -> bool: return is_instance_valid(enemy) and bool(enemy.get("is_boss"))), "Guardian stays sealed while combat areas are uncleared")
        model.set("purged_rooms", ["seal_broken"])
        model.set("checkpoint_activated", false)
        model.set("current_room_id", "checkpoint")
        roguelite.call("_enter_room", "checkpoint", true)
        _expect(model.get("checkpoint_activated"), "Arriving in SAFE autosaves without clearing any area first")
        roguelite.set("active_room_id", "checkpoint")
        roguelite.call("_sync_room_region_from_position")
        _expect(str(model.get("current_room_id")) == "guardian" and roguelite.get("enemies").any(func(enemy: Node3D) -> bool: return is_instance_valid(enemy) and bool(enemy.get("is_boss"))), "Entering the Guardian room through room-position detection spawns the boss")
        # Isolate this physical-Sigil regression fixture from any earlier mastery tests.
        # A defeated boss must still have an unclaimed Sigil until the pickup is collected.
        model.set("boss_skill_point_awarded", false)
        model.set("boss_skill_points", 0)
        model.set("boss_defeated", true)
        model.set("current_room_id", "checkpoint")
        roguelite.set("active_room_id", "checkpoint")
        # Rest where a player really would, out of the Sigil's magnet radius.
        stage_player_for_props.global_position = roguelite.get("room_centers")["checkpoint"] + Vector3(0, 0.1, 0)
        # Let the physics server see the move before the Sigil area is recreated.
        await physics_frame
        await physics_frame
        # Late region signals from the fixture's earlier teleports must not
        # decide which room this rest happens in.
        model.set("current_room_id", "checkpoint")
        roguelite.set("active_room_id", "checkpoint")
        roguelite.call("_activate_checkpoint")
        _expect(bool(roguelite.get("profile_saved")) and FileAccess.file_exists("user://emberwild_roguelite.json"), "Rest at SAFE successfully writes a post-boss checkpoint profile")
        var post_boss_title := Node2D.new()
        post_boss_title.set_script(load("res://scripts/game.gd"))
        root.add_child(post_boss_title)
        await process_frame
        _expect(post_boss_title.get("continue_button").visible, "Title screen keeps CONTINUE available after resting at SAFE following boss victory")
        post_boss_title.queue_free()
        await process_frame
        _expect(roguelite.get("run_drops").any(func(drop: Node3D) -> bool: return is_instance_valid(drop) and str(drop.get("item_kind")) == "boss_sigil"), "Boss Sigil remains available as a physical pickup after a world rest")
        _expect(bool(roguelite.get("room_cleared").get("guardian", false)), "Checkpoint rest preserves the defeated guardian")
        model.set("current_room_id", "guardian")
        roguelite.call("_enter_room", "guardian", true)
        _expect(not roguelite.get("enemies").any(func(enemy: Node3D) -> bool: return is_instance_valid(enemy) and bool(enemy.get("is_boss"))), "Resting never respawns a defeated boss")
        roguelite.call("_build_archive_portal")
        stage_player_for_props.global_position = guardian_center + Vector3(0, 0.1, -8.0)
        roguelite.call("_update_interaction_target")
        _expect(str(roguelite.get("interaction_target")) == "archive_portal", "Defeating the Guardian exposes the physical Sanctum entrance")
        roguelite.call("_interact")
        _expect(bool(roguelite.get("in_archive_zone")) and str(model.get("current_room_id")) == "rift_sanctum", "The Sanctum portal transitions into the post-boss Hub")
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
        roguelite.call("_set_action_unlocked", "volt", true)
        roguelite.call("_refresh_run_ui")
        _expect(roguelite.get("combat_touch_layer").get_node("Touch_fire").visible and roguelite.get("combat_touch_layer").get_node("Touch_volt").visible and roguelite.get("combat_touch_layer").get_node("Label_fire").text == "FIRE" and roguelite.get("combat_touch_layer").get_node("Label_volt").text == "VOLT", "Unlocked firearm and Vigor touch actions show their active labels on the mobile HUD")
        roguelite.call("_interact")
        _expect(not roguelite.get("hub_weapon_one_button").visible and not roguelite.get("hub_vigor_select_button").visible and not roguelite.get("hub_vigor_ability_button").visible and roguelite.get("loadout_firearm_one_button").visible and roguelite.get("loadout_firearm_two_button").visible and roguelite.get("loadout_vigor_one_button").visible and roguelite.get("loadout_vigor_two_button").visible and roguelite.get("armory_firearms_label").visible and roguelite.get("armory_vigors_label").visible, "Armory presents two grouped firearm and Vigor loadout sections without upgrade controls")
        _expect(roguelite.get("loadout_firearm_one_button").position.y < 130.0 and roguelite.get("loadout_vigor_two_button").position.y < 210.0 and roguelite.get("close_interaction_button").position.y < 240.0, "Armory loadout cards and close action use the main panel area instead of clustering at the bottom")
        roguelite.call("_cycle_loadout_firearm", 0)
        _expect(roguelite.get("equipped_firearms").size() == 1, "Hub can equip a previously collected firearm")
        roguelite.call("_cycle_loadout_vigor", 0)
        _expect(roguelite.get("equipped_vigors").size() == 1 and roguelite.get("volt_unlocked"), "Hub equips a collected Vigor into the first active slot")
        _expect(not roguelite.get("hub_vigor_ability_button").visible, "Armory never exposes Vigor upgrades")
        roguelite.call("_close_interaction")
        roguelite.get("unlocked_firearms").clear()
        roguelite.get("equipped_firearms").clear()
        model.get("run_items").erase("broadsider_pistol")
        model.get("equipped_firearms").clear()
        roguelite.set("fire_unlocked", false)
        # Re-add a collected firearm to verify its upgrade controls live at the Skill Sanctum.
        model.call("add_run_item", "broadsider_pistol")
        roguelite.get("unlocked_firearms").append("broadsider_pistol")
        stage_player_for_props.global_position = Vector3(0, 0.1, -5.0)
        roguelite.call("_update_interaction_target")
        _expect(roguelite.get("interact_button").visible and roguelite.get("interact_button").text == "SKILLS", "Post-boss sanctum offers a separate Sigil mastery interaction")
        roguelite.call("_interact")
        _expect(roguelite.get("sanctum_passive_tab").visible and roguelite.get("sanctum_firearms_tab").visible and roguelite.get("sanctum_vigors_tab").visible and roguelite.get("voltage_button").visible and roguelite.get("mastery_button").visible and roguelite.get("reapers_due_button").visible and roguelite.get("ammo_scavenger_button").visible and roguelite.get("salt_harvest_button").visible and roguelite.get("electric_touch_button").visible and not roguelite.get("hub_weapon_one_button").visible and not roguelite.get("hub_vigor_select_button").visible, "Skill Sanctum opens on a dedicated Passive Skills category with three visible category tabs")
        roguelite.call("_set_sanctum_category", "firearms")
        _expect(roguelite.get("hub_weapon_one_button").visible and roguelite.get("hub_weapon_two_button").visible and not roguelite.get("hub_vigor_select_button").visible and not roguelite.get("voltage_button").visible and str(roguelite.get("hub_weapon_one_button").text).begins_with("TARGET:"), "Firearms category shows only firearm upgrade target and rank controls")
        roguelite.call("_set_sanctum_category", "vigors")
        _expect(roguelite.get("hub_vigor_select_button").visible and roguelite.get("hub_vigor_ability_button").visible and not roguelite.get("hub_weapon_one_button").visible and not roguelite.get("voltage_button").visible, "Vigors category shows only Vigor selection and augment controls")
        roguelite.call("_set_sanctum_category", "passive")
        _expect(int(model.get("boss_skill_points")) == 0, "Sanctum does not silently award an uncollected physical Sigil")
        roguelite.call("collect_item_pickup", "boss_sigil")
        _expect(int(model.get("boss_skill_points")) == 1, "Collecting the boss Sigil in the Hub grants one mastery point")
        _expect(not roguelite.get("vitality_button").visible and not roguelite.get("salt_capacity_button").visible and not roguelite.get("shield_button").visible, "Post-boss sanctum hides baseline stat upgrades")
        roguelite.call("_set_sanctum_category", "vigors")
        roguelite.call("_upgrade_selected_hub_vigor")
        _expect(bool(model.get("vigor_abilities").get("shock_jockey", false)) and int(model.get("boss_skill_points")) == 0, "Skill Sanctum unlocks the selected Vigor augment once using the collected Boss Skill Point")
        roguelite.call("_close_interaction")
        # Remove the temporary upgrade-target fixture before later pickup regression tests.
        roguelite.get("unlocked_firearms").erase("broadsider_pistol")
        model.get("run_items").erase("broadsider_pistol")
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
        roguelite.set("player_invulnerability", 0.0)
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
        roguelite.set("interaction_open", true)
        roguelite.set("interaction_target", "checkpoint")
        roguelite.call("_refresh_run_ui")
        _expect(not roguelite.get("hub_mode_button").visible and not roguelite.get("loadout_vigor_one_button").visible and not roguelite.get("loadout_vigor_two_button").visible, "SAFE checkpoint does not expose the manual loadout page")
        var checkpoint_vigor_loadout: Array = roguelite.get("equipped_vigors").duplicate()
        roguelite.call("_cycle_loadout_vigor", 1)
        _expect(roguelite.get("equipped_vigors") == checkpoint_vigor_loadout, "Manual Vigor loadout changes are blocked outside the Armory")
        roguelite.set("interaction_open", false)
        roguelite.set("interaction_target", "")
        model.set("current_room_id", "elite")
        roguelite.set("active_room_id", "elite")
        roguelite.call("_spawn_stage_enemy", Vector3(2, 0.1, -96), false, false)
        await process_frame
        var loot_test_rng: RandomNumberGenerator = roguelite.get("encounter_rng")
        var saved_encounter_rng_state := loot_test_rng.state
        _expect(is_equal_approx(float(roguelite.get("ranged_firearm_drop_chance")), 0.35), "New ranged-enemy firearms use a 35 percent drop chance after the first gun")
        roguelite.set("ranged_firearm_drop_chance", 1.0)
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
        # Isolate this deterministic pickup test from later SAFE-rest seed tests.
        loot_test_rng.state = saved_encounter_rng_state
        roguelite.set("ranged_firearm_drop_chance", 0.35)
        var vigor_target: CharacterBody3D = CharacterBody3D.new()
        vigor_target.set_script(load("res://scripts/enemy_3d.gd"))
        vigor_target.game = roguelite
        vigor_target.target = stage_player_for_props
        roguelite.add_child(vigor_target)
        roguelite.get("enemies").append(vigor_target)
        await process_frame
        vigor_target.call("apply_stun", 2.0)
        _expect(float(vigor_target.get("stun_time")) >= 2.0, "Base Possession stuns a regular hostile without mind control")
        roguelite.set("current_vigor_id", "possession")
        roguelite.set("volt_unlocked", true)
        roguelite.set("salts", 100)
        roguelite.set("volt_cooldown", 0.0)
        vigor_target.global_position = stage_player_for_props.global_position + Vector3(0, 0, -2.0)
        vigor_target.set("stun_time", 0.0)
        vigor_target.set("possessed_time", 0.0)
        model.set("vigor_abilities", {})
        roguelite.call("cast_volt")
        _expect(float(vigor_target.get("stun_time")) >= 2.0 and float(vigor_target.get("possessed_time")) <= 0.0, "Casting base Possession stuns the target but never mind-controls it")
        model.set("vigor_abilities", {"possession": true})
        roguelite.set("volt_cooldown", 0.0)
        vigor_target.set("stun_time", 0.0)
        roguelite.call("cast_volt")
        _expect(float(vigor_target.get("possessed_time")) >= 4.0, "Casting upgraded Human Possession turns the hostile against its allies")
        vigor_target.call("apply_stun", 1.5)
        _expect(float(vigor_target.get("stun_time")) >= 1.5, "Murder of Crows and Shock Jockey can stun targets")
        vigor_target.call("apply_burning", 3.0)
        _expect(float(vigor_target.get("burn_time")) >= 3.0, "Devil's Kiss applies a damage-over-time burn")
        model.set("special_skills", {"burning_halo": true, "electric_touch": true})
        stage_player_for_props.global_position = Vector3.ZERO
        vigor_target.global_position = stage_player_for_props.global_position + Vector3(0, 0, -1.0)
        vigor_target.set("burn_time", 0.0)
        vigor_target.set("stun_time", 0.0)
        roguelite.set("player_health", 100)
        roguelite.set("player_facing", Vector3(0, 0, -1))
        roguelite.set("melee_cooldown", 0.0)
        _expect(bool(model.get("special_skills").get("burning_halo")) and bool(model.get("special_skills").get("electric_touch")), "Both melee perks are active in the run model before combat")
        roguelite.call("perform_melee")
        _expect(float(vigor_target.get("burn_time")) >= 3.4, "Burning Halo ignites enemies struck by the Sky-Hook")
        _expect(float(vigor_target.get("stun_time")) >= 0.9, "Electric Touch stuns enemies struck by the Sky-Hook")
        model.set("special_skills", {})
        roguelite.get("enemies").erase(vigor_target)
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
        var vigor_ability_model: RefCounted = run_model_script.new()
        vigor_ability_model.call("begin_run", 112233, 0)
        vigor_ability_model.call("add_run_item", "shock_jockey")
        vigor_ability_model.set("current_room_id", "rift_sanctum")
        vigor_ability_model.set("boss_defeated", true)
        vigor_ability_model.set("boss_skill_points", 1)
        _expect(vigor_ability_model.call("purchase_vigor_ability", "shock_jockey", 1), "Sanctum unlocks a unique augment for a collected Vigor")
        _expect(bool(vigor_ability_model.get("vigor_abilities").get("shock_jockey")) and int(vigor_ability_model.get("boss_skill_points")) == 0, "Vigor augment is a one-time capability purchase that consumes one Boss Skill Point")
        _expect(not vigor_ability_model.call("purchase_vigor_ability", "shock_jockey", 1), "A Vigor augment cannot be purchased a second time")
        _expect(not vigor_ability_model.call("purchase_vigor_ability", "possession", 1), "Sanctum cannot augment a Vigor that has never been collected")
        vigor_ability_model.call("add_run_item", "broadsider_pistol")
        vigor_ability_model.set("boss_skill_points", 2)
        _expect(vigor_ability_model.call("purchase_special_upgrade", "weapon_specialist:broadsider_pistol", 1), "Weapon Specialist can target one collected named firearm")
        _expect(bool(vigor_ability_model.get("special_skills").get("weapon_specialist:broadsider_pistol")) and not vigor_ability_model.call("purchase_special_upgrade", "weapon_specialist:broadsider_pistol", 1), "Weapon Specialist is stored per firearm and cannot be purchased twice")
        vigor_ability_model.set("boss_skill_points", 1)
        _expect(vigor_ability_model.call("purchase_special_upgrade", "burning_halo", 1), "Special Skills can be purchased once with a Boss Skill Point")
        _expect(not vigor_ability_model.call("purchase_special_upgrade", "burning_halo", 1) and int(vigor_ability_model.get("boss_skill_points")) == 0, "One-time Special Skills reject duplicate purchases")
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
        _expect(not bool(arsenal_script.vigor_with_ability("shock_jockey", false).get("trap_variant", false)) and int(arsenal_script.vigor_with_ability("shock_jockey", true).get("chain_targets", 0)) == 4, "Shock Jockey has a distinct one-time Chain Lightning augment instead of generic ranks")
        _expect(not bool(arsenal_script.vigor_with_ability("possession", false).get("control_unlocked", false)) and float(arsenal_script.vigor_with_ability("possession", false).get("stun_duration", 0.0)) >= 1.5, "Base Possession only stuns its target and does not grant mind control")
        _expect(bool(arsenal_script.vigor_with_ability("possession", true).get("human_control_unlocked", false)) and bool(arsenal_script.vigor_with_ability("possession", true).get("control_unlocked", false)) and float(arsenal_script.vigor_with_ability("possession", true).get("control_duration", 0.0)) >= 4.0, "Possession's Sanctum augment unlocks temporary hostile mind control")
        var devils_kiss_base: Dictionary = arsenal_script.vigor_with_ability("devils_kiss", false)
        var devils_kiss_augmented: Dictionary = arsenal_script.vigor_with_ability("devils_kiss", true)
        _expect(int(devils_kiss_base.get("damage", 0)) == 34 and float(devils_kiss_augmented.get("burn_duration", 0.0)) > float(devils_kiss_base.get("burn_duration", 0.0)) and float(devils_kiss_augmented.get("radius", 0.0)) > float(devils_kiss_base.get("radius", 0.0)), "Devil's Kiss remains a fire/damage Vigor and its one-time Afterburn augment expands the burn effect")
        _expect(arsenal_script.VIGORS.has("possession") and arsenal_script.VIGORS.has("devils_kiss") and arsenal_script.VIGORS.has("murder_of_crows") and arsenal_script.VIGORS.has("bucking_bronco") and arsenal_script.VIGORS.has("undertow"), "All six Infinite Vigors are represented in the gameplay catalog")
        # --- Main-game regressions: district travel, falls, stun chaining, death wipe ---
        var run_state: RefCounted = roguelite.get("run_model")
        var hero: CharacterBody3D = roguelite.get("player")
        var stun_dummy: CharacterBody3D = Enemy3D.new()
        stun_dummy.set("game", roguelite)
        stun_dummy.set("target", hero)
        roguelite.add_child(stun_dummy)
        stun_dummy.call("apply_melee_stun", 0.9)
        stun_dummy.set("stun_time", 0.0)
        stun_dummy.call("apply_melee_stun", 0.9)
        _expect(is_zero_approx(float(stun_dummy.get("stun_time"))), "Sky-Hook shock cannot be chained back to back")
        stun_dummy.free()

        run_state.set("current_room_id", "rift_sanctum")
        run_state.set("boss_defeated", true)
        roguelite.set("player_health", 100)
        roguelite.set("in_archive_zone", true)
        roguelite.set("interaction_open", true)
        roguelite.set("interaction_target", "chronicle")
        var stage_before := int(run_state.get("stage_index"))
        roguelite.call("_advance_stage")
        await physics_frame
        await physics_frame
        _expect(int(run_state.get("stage_index")) == stage_before + 1 and str(roguelite.get("active_room_id")) == "entrance" and not bool(roguelite.get("in_archive_zone")), "The Chronicle desk leads to the next district")

        roguelite.set("player_invulnerability", 0.0)
        hero.global_position = Vector3(0, -12, 3)
        roguelite.call("_rescue_fallen_player")
        _expect(hero.global_position.y > -1.0, "Falling out of the district pulls the player back")

        var profile_path: String = roguelite.PROFILE_PATH
        for suffix in ["", ".bak"]:
            var stale := FileAccess.open(profile_path + suffix, FileAccess.WRITE)
            stale.store_string("{}")
            stale.close()
        roguelite.call("_reset_after_death")
        _expect(not FileAccess.file_exists(profile_path) and not FileAccess.file_exists(profile_path + ".bak"), "Death removes the save and its backup")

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
        resume_model.call("reroll_stage_content")
        var saved_resume_centers: Dictionary = resume_model.get("room_centers").duplicate(true)
        var saved_resume_map_seed := int(resume_model.get("map_seed_value"))
        var saved_resume_content_seed := int(resume_model.get("seed_value"))
        var saved_resume_merchant := str(resume_model.get("merchant_room_id"))
        var saved_resume_miniboss := str(resume_model.get("miniboss_room_id"))
        var resume_snapshot: Dictionary = resume_model.call("checkpoint_save_data")
        var resume_file := FileAccess.open("user://emberwild_roguelite.json", FileAccess.WRITE)
        resume_file.store_string(JSON.stringify(resume_snapshot))
        resume_file.close()
        var resumed_stage: Node3D = roguelite_scene.instantiate()
        root.add_child(resumed_stage)
        await process_frame
        var resumed_player: CharacterBody3D = resumed_stage.get("player")
        _expect(str(resumed_stage.get("active_room_id")) == "checkpoint", "Continue loads the saved SAFE zone instead of the entrance")
        _expect(resumed_stage.get("room_centers") == saved_resume_centers and int(resumed_stage.get("run_model").get("map_seed_value")) == saved_resume_map_seed, "Continue reconstructs the exact same seeded room layout after a SAFE content reroll")
        _expect(int(resumed_stage.get("run_model").get("seed_value")) == saved_resume_content_seed, "Continue restores the separate rerolled content seed")
        _expect(str(resumed_stage.get("run_model").get("merchant_room_id")) == saved_resume_merchant and str(resumed_stage.get("run_model").get("miniboss_room_id")) == saved_resume_miniboss, "Continue preserves the rerolled merchant and miniboss placements")
        var expected_checkpoint_position: Vector3 = resumed_stage.get("room_centers")["checkpoint"] + Vector3(0, 0.1, 3)
        _expect(resumed_player != null and resumed_player.global_position.distance_to(expected_checkpoint_position) < 0.2, "Continue places the player at the generated SAFE spawn point")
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
        _expect(is_equal_approx(float(visual_slice.call("movement_target_speed", 0.5, true, 0.0)), 2.1), "Analog joystick pressure scales walking speed")
        _expect(float(visual_slice.call("movement_target_speed", 0.90, true, 0.0)) > 4.2 and float(visual_slice.call("movement_target_speed", 1.0, true, 0.0)) == 6.4, "Full analog deflection smoothly reaches sprint speed")
        _expect(is_equal_approx(float(visual_slice.call("movement_target_speed", 1.0, false, 0.0)), 4.2), "PC begins movement at walking speed")
        _expect(is_equal_approx(float(visual_slice.call("movement_target_speed", 1.0, false, 1.19)), 4.2) and is_equal_approx(float(visual_slice.call("movement_target_speed", 1.0, false, 1.2)), 6.4), "PC auto-sprints after sustained directional input")
        _expect(is_equal_approx(float(visual_slice.call("movement_target_speed", 0.0, false, 0.0)), 0.0), "Releasing movement resets the sprint target")
        _expect(slice_camera != null and slice_camera.projection == Camera3D.PROJECTION_ORTHOGONAL, "3D slice uses an orthographic camera")
        _expect(slice_joystick != null, "3D slice creates a mobile analog joystick")
        _expect(slice_joystick != null and slice_joystick.size == Vector2(124, 124) and slice_joystick.custom_minimum_size == Vector2(124, 124), "Mobile joystick uses a compact touch footprint")
        var slice_touch_pad: Node2D = visual_slice.get("combat_touch_layer")
        _expect(slice_touch_pad != null and slice_touch_pad.get_node_or_null("Touch_attack") is TouchScreenButton and slice_touch_pad.get_node_or_null("Touch_fire") is TouchScreenButton and slice_touch_pad.get_node_or_null("Touch_volt") is TouchScreenButton, "3D slice uses independent multi-touch combat buttons")
        _expect(slice_touch_pad != null and is_equal_approx((slice_touch_pad.get_node("Touch_attack") as TouchScreenButton).scale.x, 24.0 / 48.0), "Mobile combat buttons use larger tablet-friendly targets while retaining independent touch input")
        var world_root: Node3D = visual_slice.get_node_or_null("CloudreachArtDecoDistrict")
        _expect(world_root != null, "3D architecture is parented to a stationary world root")
        _expect(bool(visual_slice.get("blender_model_loaded")), "3D slice imports the Blender-authored Cloudreach GLB")
        _expect(world_root != null and world_root.get_node_or_null("BlenderCloudreachArtDecoKit") != null, "Blender GLB is parented under the stationary district root")
        var preview_audio: Node = visual_slice.get("audio_manager")
        var preview_music: AudioStreamPlayer = preview_audio.get("music_player")
        _expect(preview_audio.get("music_enabled") and preview_music.stream != null, "3D field test loads the imported music stream")
        _expect(preview_audio.get("sfx_players").size() == 6 and preview_audio.get("sfx_streams").size() == 11, "3D field test loads every sound effect")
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

            var fast_bolt: Variant = Node3D.new()
            fast_bolt.set_script(load("res://scripts/projectile_3d.gd"))
            fast_bolt.game = visual_slice
            fast_bolt.direction = Vector3(0.0, 0.0, -1.0)
            fast_bolt.speed = 40.0
            visual_slice.add_child(fast_bolt)
            fast_bolt.global_position = combat_enemy.global_position + Vector3(0.0, 1.0, 2.0)
            fast_bolt.call("_physics_process", 0.1)
            _expect(int(combat_enemy.health) == after_melee - 44, "Fast player projectiles detect enemies crossed between physics frames")

            combat_enemy.global_position = combat_player.global_position + Vector3(0.0, 0.0, -2.0)
            var health_before_volt: int = int(combat_enemy.health)
            visual_slice.set("volt_cooldown", 0.0)
            visual_slice.call("cast_volt")
            _expect(int(combat_enemy.health) == health_before_volt - 18, "Volt burst damages nearby enemies")

            visual_slice.set("player_invulnerability", 0.0)
            combat_enemy.global_position = combat_player.global_position + Vector3(0.0, 0.0, -1.2)
            var health_before_telegraph: int = int(visual_slice.get("player_health"))
            combat_enemy.call("_begin_attack_windup", "melee", 0.42, Vector3(0.0, 0.0, 1.0))
            var player_threat_root := combat_player.get_node_or_null("MeleeThreatIndicators") as Node3D
            var melee_threat_indicator := combat_enemy.get("melee_threat_indicator") as MeshInstance3D
            _expect(float(combat_enemy.get("attack_windup")) > 0.0 and is_instance_valid(melee_threat_indicator) and melee_threat_indicator.visible, "Melee windup shows a Spider-Sense direction indicator on the player")
            var expected_threat_direction: Vector3 = combat_enemy.global_position - combat_player.global_position
            expected_threat_direction.y = 0.0
            var actual_threat_direction: Vector3 = player_threat_root.to_global(melee_threat_indicator.position) - combat_player.global_position if player_threat_root != null else Vector3.ZERO
            actual_threat_direction.y = 0.0
            _expect(player_threat_root != null and actual_threat_direction.length_squared() > 0.001 and actual_threat_direction.normalized().dot(expected_threat_direction.normalized()) > 0.98, "Melee threat indicator points toward the attacking enemy")
            _expect(combat_enemy.get("attack_telegraph") == null or not (combat_enemy.get("attack_telegraph") as MeshInstance3D).visible, "Melee windup no longer displays a ground marker beneath the enemy")
            _expect(int(visual_slice.get("player_health")) == health_before_telegraph, "Melee windup does not damage the player before its telegraph completes")
            combat_enemy.call("_resolve_pending_attack")
            _expect(not melee_threat_indicator.visible, "Spider-Sense direction indicator clears immediately after the melee strike")
            _expect(int(visual_slice.get("player_health")) == health_before_telegraph - 8, "Melee strike resolves after its telegraph and deals the expected damage")

            combat_enemy.call("_begin_attack_windup", "melee", 0.42, Vector3(0.0, 0.0, 1.0))
            combat_enemy.call("apply_stun", 0.65)
            _expect(float(combat_enemy.get("attack_windup")) == 0.0 and str(combat_enemy.get("pending_attack_kind")).is_empty(), "Stun immediately cancels a pending melee attack")
            _expect(not melee_threat_indicator.visible, "Stun clears the melee threat indicator immediately")
            var health_after_stun_cancel := int(visual_slice.get("player_health"))
            combat_enemy.call("_resolve_pending_attack")
            _expect(int(visual_slice.get("player_health")) == health_after_stun_cancel, "Cancelled melee windup cannot deal delayed damage")

            combat_enemy.call("_begin_attack_windup", "melee", 0.42, Vector3(0.0, 0.0, 1.0))
            _expect(bool(combat_enemy.call("apply_possession", 4.0)), "Human Possession can take control of a regular hostile")
            _expect(float(combat_enemy.get("attack_windup")) == 0.0 and str(combat_enemy.get("pending_attack_kind")).is_empty(), "Possession immediately cancels a pending melee attack")
            _expect(not melee_threat_indicator.visible, "Possession clears the melee threat indicator immediately")
            var health_after_possession_cancel := int(visual_slice.get("player_health"))
            combat_enemy.call("_resolve_pending_attack")
            _expect(int(visual_slice.get("player_health")) == health_after_possession_cancel, "A possessed hostile cannot resume its old melee attack after control")

            var ranged_test_enemy: CharacterBody3D = CharacterBody3D.new()
            ranged_test_enemy.set_script(load("res://scripts/enemy_3d.gd"))
            ranged_test_enemy.set("game", visual_slice)
            ranged_test_enemy.set("target", combat_player)
            ranged_test_enemy.set("is_ranged", true)
            ranged_test_enemy.position = combat_player.global_position + Vector3(4.0, 0.0, 0.0)
            visual_slice.add_child(ranged_test_enemy)
            await process_frame
            ranged_test_enemy.call("_begin_attack_windup", "ranged", 0.48, Vector3(1.0, 0.0, 0.0))
            var ranged_telegraph := ranged_test_enemy.get("attack_telegraph") as MeshInstance3D
            _expect(is_instance_valid(ranged_telegraph) and ranged_telegraph.visible, "Ranged enemies show a visible attack telegraph during their windup")
            ranged_test_enemy.call("apply_stun", 0.65)
            _expect(float(ranged_test_enemy.get("attack_windup")) == 0.0 and str(ranged_test_enemy.get("pending_attack_kind")).is_empty(), "Stun immediately cancels a pending ranged attack")
            _expect(not ranged_telegraph.visible, "Stun clears the ranged firing-lane telegraph immediately")
            ranged_test_enemy.call("_resolve_pending_attack")
            _expect(not visual_slice.get_children().any(func(child: Node) -> bool: return child is Node3D and child.get_script() == load("res://scripts/projectile_3d.gd") and bool(child.get("is_enemy_projectile"))), "Cancelled ranged windup cannot release a delayed projectile")
            ranged_test_enemy.call("_begin_attack_windup", "ranged", 0.48, Vector3(1.0, 0.0, 0.0))
            ranged_test_enemy.call("_resolve_pending_attack")
            _expect(visual_slice.get_children().any(func(child: Node) -> bool: return child is Node3D and child.get_script() == load("res://scripts/projectile_3d.gd") and bool(child.get("is_enemy_projectile"))), "Ranged attack releases its projectile only after the telegraph")
            ranged_test_enemy.call("_begin_attack_windup", "ranged", 0.48, Vector3(1.0, 0.0, 0.0))
            _expect(bool(ranged_test_enemy.call("apply_possession", 4.0)), "Human Possession can control a regular ranged hostile")
            _expect(float(ranged_test_enemy.get("attack_windup")) == 0.0 and str(ranged_test_enemy.get("pending_attack_kind")).is_empty(), "Possession immediately cancels a pending ranged attack")
            _expect(not ranged_telegraph.visible, "Possession clears the ranged firing-lane telegraph immediately")
            var projectile_count_before_possession_resolve := visual_slice.get_children().filter(func(child: Node) -> bool: return child is Node3D and child.get_script() == load("res://scripts/projectile_3d.gd") and bool(child.get("is_enemy_projectile"))).size()
            ranged_test_enemy.call("_resolve_pending_attack")
            var projectile_count_after_possession_resolve := visual_slice.get_children().filter(func(child: Node) -> bool: return child is Node3D and child.get_script() == load("res://scripts/projectile_3d.gd") and bool(child.get("is_enemy_projectile"))).size()
            _expect(projectile_count_after_possession_resolve == projectile_count_before_possession_resolve, "A possessed ranged hostile cannot release its old projectile after control")

            var rival_test_enemy: CharacterBody3D = CharacterBody3D.new()
            rival_test_enemy.set_script(load("res://scripts/enemy_3d.gd"))
            rival_test_enemy.set("game", visual_slice)
            rival_test_enemy.set("target", combat_player)
            rival_test_enemy.position = ranged_test_enemy.global_position + Vector3(0.0, 0.0, -7.0)
            rival_test_enemy.health = 100
            visual_slice.add_child(rival_test_enemy)
            await process_frame
            var live_enemies: Array = visual_slice.get("enemies")
            live_enemies.clear()
            live_enemies.append(ranged_test_enemy)
            live_enemies.append(rival_test_enemy)
            ranged_test_enemy.set("stun_time", 0.0)
            ranged_test_enemy.set("attack_cooldown", 0.0)
            ranged_test_enemy.call("_physics_process", 0.016)
            _expect(str(ranged_test_enemy.get("pending_attack_kind")) == "possessed_ranged", "Possessed ranged enemies keep distance and prepare a ranged attack against another hostile")
            _expect(float(ranged_test_enemy.get("attack_windup")) > 0.0, "Possessed ranged attacks use a readable firing windup")
            var player_health_before_possessed_shot := int(visual_slice.get("player_health"))
            ranged_test_enemy.call("_resolve_pending_attack")
            var possessed_bolts: Array = visual_slice.get_children().filter(func(child: Node) -> bool: return child is Node3D and child.get_script() == load("res://scripts/projectile_3d.gd") and bool(child.get("is_possessed_projectile")))
            _expect(not possessed_bolts.is_empty(), "Possessed ranged attack creates an ally projectile")
            if not possessed_bolts.is_empty():
                var possessed_bolt: Node3D = possessed_bolts.back()
                var possessed_direction: Vector3 = possessed_bolt.get("direction")
                possessed_bolt.global_position = rival_test_enemy.global_position - possessed_direction * 0.5 + Vector3(0.0, 1.0, 0.0)
                possessed_bolt.call("_physics_process", 0.1)
                _expect(int(rival_test_enemy.health) < 100, "Possessed ranged projectile damages another hostile")
                _expect(int(visual_slice.get("player_health")) == player_health_before_possessed_shot, "Possessed ranged projectile does not damage the player")
            live_enemies.clear()
            var blast_targets: Array = []
            for offset in [Vector3.ZERO, Vector3(1.5, 0, 0), Vector3(6.0, 0, 0)]:
                var blast_enemy: CharacterBody3D = CharacterBody3D.new()
                blast_enemy.set_script(load("res://scripts/enemy_3d.gd"))
                blast_enemy.set("game", visual_slice)
                blast_enemy.set("target", combat_player)
                blast_enemy.position = combat_player.global_position + Vector3(0.0, 0.0, -9.0) + offset
                blast_enemy.health = 200
                visual_slice.add_child(blast_enemy)
                blast_targets.append(blast_enemy)
                live_enemies.append(blast_enemy)
            var rocket: Variant = Node3D.new()
            rocket.set_script(load("res://scripts/projectile_3d.gd"))
            rocket.game = visual_slice
            rocket.damage = 85
            rocket.speed = 16.0
            rocket.splash_radius = float(Arsenal.firearm_upgraded("rpg", 0).get("splash_radius", 0.0))
            rocket.visual_id = "rpg"
            rocket.direction = Vector3(0.0, 0.0, -1.0)
            visual_slice.add_child(rocket)
            rocket.global_position = blast_targets[0].global_position + Vector3(0.0, 1.0, 0.8)
            rocket.call("_physics_process", 0.05)
            _expect(int(blast_targets[0].health) == 115, "Rocket deals full damage to the enemy it strikes")
            _expect(int(blast_targets[1].health) < 200 and int(blast_targets[1].health) > 115, "Rocket splash deals reduced damage to a neighbour")
            _expect(int(blast_targets[2].health) == 200, "Rocket splash leaves enemies beyond its radius untouched")
            _expect(int(blast_targets[0].peak_health) == 200, "Enemies remember full health for the guardian bar")
            for blast_enemy in blast_targets:
                live_enemies.erase(blast_enemy)
                blast_enemy.queue_free()
            live_enemies.erase(ranged_test_enemy)
            live_enemies.erase(rival_test_enemy)
            rival_test_enemy.queue_free()
            ranged_test_enemy.queue_free()
            await process_frame
            visual_slice.set("player_invulnerability", 0.0)
            var health_before_hit: int = int(visual_slice.get("player_health"))
            visual_slice.call("take_player_damage", 8)
            _expect(int(visual_slice.get("player_health")) == health_before_hit - 8, "3D enemy attack reduces player health")

            visual_slice.set("player_invulnerability", 0.0)
            var health_before_fast_projectile: int = int(visual_slice.get("player_health"))
            var fast_enemy_bolt: Variant = Node3D.new()
            fast_enemy_bolt.set_script(load("res://scripts/projectile_3d.gd"))
            fast_enemy_bolt.game = visual_slice
            fast_enemy_bolt.is_enemy_projectile = true
            fast_enemy_bolt.damage = 11
            fast_enemy_bolt.speed = 40.0
            fast_enemy_bolt.direction = Vector3(0.0, 0.0, -1.0)
            visual_slice.add_child(fast_enemy_bolt)
            fast_enemy_bolt.global_position = combat_player.global_position + Vector3(0.0, 1.0, 2.0)
            fast_enemy_bolt.call("_physics_process", 0.1)
            _expect(int(visual_slice.get("player_health")) == health_before_fast_projectile - 11, "Fast enemy projectiles detect the player crossed between physics frames")
        visual_slice.free()
        await process_frame

    # The retired 2D campaign is intentionally not instantiated by the title launcher.
    # Launcher routing and Cloudreach 3D gameplay are covered above.

    if failures.is_empty():
        print("EMBERWILD smoke tests passed.")
    else:
        for failure: String in failures:
            push_error(failure)
    call_deferred("_finish", failures.is_empty())

func _story_tests() -> void:
    var story := preload("res://scripts/story_state.gd")
    story.reset()
    _expect(story.wear_level(0) == 0 and story.wear_level(2) == 1 and story.wear_level(4) == 2 and story.wear_level(5) == 3, "Office wear follows the death count")
    var state: Dictionary = story.load_state()
    _expect(story.ending_for(state) == "too_late", "Leaving the missing man behind ends too late")
    state["survivor_found"] = true
    _expect(story.ending_for(state) == "home", "Few deaths and a rescue give the good ending")
    state["memories"] = [0, 1, 2, 3]
    _expect(story.ending_for(state) == "secret", "All memories unlock the secret ending")
    state["deaths"] = 4
    _expect(story.ending_for(state) == "price", "Many deaths make the rescue cost something")
    state["deaths"] = 10
    _expect(story.ending_for(state) == "collapse", "The tenth death breaks the world")
    for index in 10:
        story.record_death()
    _expect(str(story.load_state()["ending"]) == "collapse", "Recorded deaths persist and end the story")
    for path in ["res://assets/story/vanta.png", "res://assets/story/office_3.png", "res://assets/story/cat_3.png", "res://assets/story/client.png"]:
        _expect(ResourceLoader.exists(path), "Story art exists: " + path)
    story.reset()
    var office: Control = load("res://scenes/office.tscn").instantiate()
    root.add_child(office)
    await process_frame
    _expect(office.panel.visible and office.panel_action.visible, "The first visit opens with the client asking for help")
    office._accept_case()
    office._on_spot("door")
    _expect(office.view == "city", "Accepting the case opens the way to the city")
    office.show_office()
    _expect(office.spots_root.has_node("Cat") and office.spots_root.has_node("Spot_door"), "The office offers the cat and the door")
    office.free()
    story.reset()
    await process_frame

func _finish(success: bool) -> void:
    quit(0 if success else 1)

func _expect(condition: bool, description: String) -> void:
    if condition:
        print("PASS: ", description)
    else:
        failures.append("FAIL: " + description)
