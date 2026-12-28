extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("_run_checks")

func _run_checks() -> void:
	var packed := load("res://scenes/ui_sandbox/hud_test.tscn") as PackedScene
	_check(packed != null, "isolated HUDTEST scene resource loads")
	if packed == null:
		quit(1)
		return
	var ui := packed.instantiate()
	root.add_child(ui)
	await process_frame
	await physics_frame

	var player := ui.get_node_or_null("WorldPreviewLayer/WorldPreview/WorldRoot/PreviewPlayer") as CharacterBody3D
	_check(player != null, "sandbox creates a controllable 3D preview character")
	_check(ui.get_node_or_null("WorldPreviewLayer/WorldPreview/WorldRoot/ContextTerminal") is Node3D, "sandbox includes a contextual 3D model target")
	_check(ui.get_node_or_null("VitalsPanel") is PanelContainer, "HUD builds player vitals panel")
	_check(ui.get_node_or_null("WeaponLoadout") is PanelContainer, "HUD builds separate firearm slots")
	_check(ui.get_node_or_null("VigorLoadout") is PanelContainer, "HUD builds separate Vigor slots")
	_check(ui.get_node_or_null("ThumbstickPreview") is Control, "HUD builds a dedicated movement joystick")
	_check(ui.get_node_or_null("InteractButton") is Button, "HUD builds contextual interaction control")

	if player != null:
		var start_position := player.global_position
		var stick := ui.get_node("ThumbstickPreview")
		stick.emit_signal("move_changed", Vector2(1.0, 0.0))
		await physics_frame
		await physics_frame
		_check(player.global_position.distance_to(start_position) > 0.01, "joystick input moves the preview character")
		stick.emit_signal("move_changed", Vector2.ZERO)

	var start_ammo := int(ui.get("ammo"))
	ui.call("_fire_weapon")
	_check(int(ui.get("ammo")) == start_ammo - 1, "FIRE changes mock ammunition without gameplay dependencies")
	ui.call("_reload_preview")
	_check(int(ui.get("ammo")) > start_ammo - 1, "RELOAD transfers mock reserve ammunition")

	ui.call("_scenario_empty_slot")
	_check((ui.get("weapons") as Array).size() == 1 and (ui.get("vigors") as Array).size() == 1, "empty-slot scenario changes only mock loadout data")
	ui.call("_scenario_weapon_drop")
	_check((ui.get("weapons") as Array).size() == 2, "mock firearm drop fills an empty equipment slot")
	ui.call("_scenario_vigor_drop")
	_check((ui.get("vigors") as Array).size() == 2, "mock Vigor drop fills an empty equipment slot")

	ui.call("_scenario_interact")
	_check(bool(ui.get("interact_available")) and bool(ui.get("interact_button").visible), "test drawer can reveal contextual interaction")
	ui.call("_toggle_pause_panel")
	_check(bool(ui.get("pause_panel").visible), "pause preview opens independently")
	ui.call("_pause_preview_action", "INVENTORY")
	_check(bool(ui.get("pause_panel").visible), "inventory preview opens inside pause overlay")
	ui.call("_pause_preview_action", "MAP / QUEST")
	_check(bool(ui.get("pause_panel").visible), "map and quest preview opens inside pause overlay")
	ui.call("_pause_preview_action", "BACK")
	ui.call("_pause_preview_action", "RESUME")
	_check(not bool(ui.get("pause_panel").visible), "pause preview returns to HUD")

	ui.call("_scenario_reset")
	_check(int(ui.get("ammo")) == 7 and int(ui.get("salts")) == 68, "reset restores the deterministic mock HUD state")
	_check(not bool(ui.get("interact_button").visible), "reset clears contextual interaction")
	if failures == 0:
		print("HUDTEST CHECKS PASSED")
		quit(0)
	else:
		printerr("HUDTEST CHECKS FAILED: %d" % failures)
		quit(1)

func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASS: " + description)
	else:
		failures += 1
		printerr("FAIL: " + description)
