extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("_run_checks")

func _run_checks() -> void:
	var packed := load("res://scenes/ui_sandbox/hud_test.tscn") as PackedScene
	_check(packed != null, "isolated HUDTEST scene loads")
	if packed == null:
		quit(1)
		return
	var ui := packed.instantiate()
	root.add_child(ui)
	await process_frame
	await physics_frame

	_check(ui is Control, "HUDTEST root is a Control-only UI scene")
	var world := ui.get_node_or_null("WorldPreviewLayer/WorldPreview/WorldRoot")
	_check(world is Node3D, "isolated 3D Art Deco preview world exists")
	var player := ui.get_node_or_null("WorldPreviewLayer/WorldPreview/WorldRoot/PreviewPlayer") as CharacterBody3D
	_check(player != null, "controllable 3D preview character exists")
	_check(ui.get_node_or_null("WorldPreviewLayer/WorldPreview/WorldRoot/ContextTerminal") is Node3D, "Archive Terminal 3D preview model exists")
	_check(ui.get_node_or_null("WorldPreviewLayer/WorldPreview/WorldRoot/FIREARMModelStand") is Node3D, "Firearm display pedestal exists")
	_check(ui.get_node_or_null("WorldPreviewLayer/WorldPreview/WorldRoot/VIGORModelStand") is Node3D, "Vigor display pedestal exists")
	_check(ui.get_node_or_null("VitalsPanel") is PanelContainer, "player vitals panel exists")
	_check(ui.get_node_or_null("WeaponLoadout") is Control, "two-slot firearm quick group exists without a large tray")
	_check(ui.get_node_or_null("VigorLoadout") is Control, "two-slot Vigor quick group exists without a large tray")
	_check(ui.get("ammo_weapon_label") is Label and ui.get("ammo_label") is Label, "ammunition readout is integrated with the firearm quick slots")
	_check(ui.find_child("AmmoPanel", true, false) == null and ui.find_child("ReloadButton", true, false) == null, "no extra ammo panel or unrequested reload control competes with the four combat actions")
	_check(ui.find_child("WeaponSwitchButton", true, false) == null, "redundant firearm switch button is removed")
	_check(ui.find_child("VigorSwitchButton", true, false) == null, "redundant Vigor switch button is removed")
	_check((ui.get("weapons") as Array).has("RIFT-CARBINE") and (ui.get("weapons") as Array).has("BROADSIDE") and not (ui.get("weapons") as Array).has("SKY-HOOK"), "firearm slots contain firearms only and exclude Sky-Hook")
	_check(ui.find_child("MeleeButton", true, false) is Button, "melee attack action button remains available")
	_check(not ui.get("weapons").has("MELEE") and not ui.get("weapons").has("Melee"), "melee is not listed as an equipped firearm")
	_check(ui.get_node_or_null("ThumbstickPreview") is Control, "isolated touch joystick exists")
	_check(ui.get_node_or_null("MinimapPanel") is PanelContainer, "top-right minimap panel exists")
	_check(ui.get_node_or_null("MinimapPanel").find_child("MinimapArt", true, false) is Control, "minimap uses a drawn route preview rather than text placeholders")
	_check(not bool((ui.get_node("TestButton") as Control).visible), "developer scenario drawer is hidden from the gameplay HUD")
	_check((ui.get_node("FireButton").get_node("ActionIcon") as Control) is Control and (ui.get_node("CastButton").get_node("ActionIcon") as Control) is Control, "combat actions use distinct visual iconography")
	_check(ui.get_node_or_null("InteractButton") is Button, "contextual interaction control exists")
	_check(ui.get_node_or_null("FireButton") is Button, "primary FIRE control exists")
	_check(ui.get_node_or_null("TestButton") is Button, "mock scenario drawer control exists")
	var vitals_panel := ui.get_node("VitalsPanel") as Control
	var weapon_panel := ui.get_node("WeaponLoadout") as Control
	var vigor_panel := ui.get_node("VigorLoadout") as Control
	var fire_button := ui.get_node("FireButton") as Control
	var cast_button := ui.get_node("CastButton") as Control
	var dodge_button := ui.get_node("DodgeButton") as Control
	var melee_button := ui.get_node("MeleeButton") as Control
	_check(is_equal_approx(vitals_panel.anchor_right - vitals_panel.anchor_left, 0.205), "player status plate remains compact")
	_check(is_equal_approx(weapon_panel.anchor_top, 0.75) and is_equal_approx(vigor_panel.anchor_top, 0.75), "firearm and Vigor quick groups sit within the bottom safe margin")
	_check(weapon_panel.anchor_right < vigor_panel.anchor_left, "firearm and Vigor quick groups remain visually separate")
	_check(weapon_panel.anchor_bottom <= 0.97 and vigor_panel.anchor_bottom <= 0.97, "quick groups leave a visible bottom safe margin")
	_check((ui.get("weapon_slot_buttons") as Array).size() == 2 and (ui.get("vigor_slot_buttons") as Array).size() == 2, "exactly two firearm and two Vigor quick slots are rendered")
	_check((ui.get("weapon_slot_buttons") as Array)[0].get_node("SlotIcon").kind == "gun" and (ui.get("vigor_slot_buttons") as Array)[0].get_node("SlotIcon").kind == "flame", "firearm and Vigor slots use distinct category icons")
	_check((ui.get("weapon_slot_buttons") as Array)[0].custom_minimum_size.y == 48, "quick slots fit the compact HUD strip without forcing the parent taller")
	_check(fire_button.anchor_left > 0.88 and cast_button.anchor_left < fire_button.anchor_left, "FIRE is primary in the right-thumb action cluster")
	_check(dodge_button.anchor_top > cast_button.anchor_top and melee_button.anchor_left > dodge_button.anchor_left, "DODGE and MELEE occupy separate supporting positions")
	_check(is_equal_approx((ui.get_node("ThumbstickPreview") as Control).anchor_top, 0.54), "joystick stays fully inside the lower screen edge")
	_check(melee_button.anchor_top < 0.90 and melee_button.custom_minimum_size.y == 56, "MELEE control stays above the bottom screen edge")
	_check(fire_button.custom_minimum_size.x >= 70 and cast_button.custom_minimum_size.x >= 56 and dodge_button.custom_minimum_size.x >= 56, "combat touch targets meet the minimum mobile size")
	_check((ui.get_node("ThumbstickPreview") as Control).custom_minimum_size.x >= 112, "movement joystick has a thumb-sized touch area")
	_check(not ui.find_child("SwitchButton", true, false) is Button, "no additional switch action is introduced")
	_check(not bool((ui.get_node("InteractButton") as Control).visible), "context INTERACT is hidden until a target is available")
	var combat_buttons: Array[Control] = [fire_button, cast_button, dodge_button, melee_button]
	_check(combat_buttons.size() == 4, "HUD renders exactly four combat action targets")
	for i in range(combat_buttons.size()):
		for j in range(i + 1, combat_buttons.size()):
			var a := combat_buttons[i]
			var b := combat_buttons[j]
			var rect_a := Rect2(Vector2(a.anchor_left * 480.0 + a.offset_left, a.anchor_top * 270.0 + a.offset_top), Vector2(a.offset_right - a.offset_left, a.offset_bottom - a.offset_top))
			var rect_b := Rect2(Vector2(b.anchor_left * 480.0 + b.offset_left, b.anchor_top * 270.0 + b.offset_top), Vector2(b.offset_right - b.offset_left, b.offset_bottom - b.offset_top))
			_check(not rect_a.intersects(rect_b), "combat action touch targets do not overlap")
	var stick_control := ui.get_node("ThumbstickPreview") as Control
	var stick_rect := Rect2(Vector2(stick_control.anchor_left * 480.0 + stick_control.offset_left, stick_control.anchor_top * 270.0 + stick_control.offset_top), Vector2(112, 112))
	var weapon_rect := Rect2(Vector2(weapon_panel.anchor_left * 480.0, weapon_panel.anchor_top * 270.0), Vector2((weapon_panel.anchor_right - weapon_panel.anchor_left) * 480.0, (weapon_panel.anchor_bottom - weapon_panel.anchor_top) * 270.0))
	_check(not stick_rect.intersects(weapon_rect), "left-thumb joystick does not collide with firearm slots")
	var vigor_rect := Rect2(Vector2(vigor_panel.anchor_left * 480.0, vigor_panel.anchor_top * 270.0), Vector2((vigor_panel.anchor_right - vigor_panel.anchor_left) * 480.0, (vigor_panel.anchor_bottom - vigor_panel.anchor_top) * 270.0))
	var cast_rect := Rect2(Vector2(cast_button.anchor_left * 480.0 + cast_button.offset_left, cast_button.anchor_top * 270.0 + cast_button.offset_top), Vector2(cast_button.offset_right - cast_button.offset_left, cast_button.offset_bottom - cast_button.offset_top))
	var dodge_rect := Rect2(Vector2(dodge_button.anchor_left * 480.0 + dodge_button.offset_left, dodge_button.anchor_top * 270.0 + dodge_button.offset_top), Vector2(dodge_button.offset_right - dodge_button.offset_left, dodge_button.offset_bottom - dodge_button.offset_top))
	_check(not vigor_rect.intersects(cast_rect) and not vigor_rect.intersects(dodge_rect), "Vigor slots do not collide with CAST or DODGE touch targets")
	var safe_rect := Rect2(10.0, 10.0, 460.0, 250.0)
	_check(safe_rect.encloses(stick_rect), "joystick stays inside the ten-pixel landscape safe inset")
	for action_rect_button in combat_buttons:
		var action_rect := Rect2(Vector2(action_rect_button.anchor_left * 480.0 + action_rect_button.offset_left, action_rect_button.anchor_top * 270.0 + action_rect_button.offset_top), Vector2(action_rect_button.offset_right - action_rect_button.offset_left, action_rect_button.offset_bottom - action_rect_button.offset_top))
		_check(safe_rect.encloses(action_rect), "combat action stays inside the ten-pixel landscape safe inset")

	if player != null:
		var start_position := player.global_position
		var stick := ui.get_node("ThumbstickPreview")
		stick.emit_signal("move_changed", Vector2(1.0, 0.0))
		await physics_frame
		await physics_frame
		_check(player.global_position.distance_to(start_position) > 0.01, "joystick input moves the 3D preview character")
		stick.emit_signal("move_changed", Vector2.ZERO)

	ui.call("_select_weapon", 1)
	_check(int(ui.get("selected_weapon")) == 1, "tap firearm slot directly equips the selected firearm")
	_check((ui.get("ammo_weapon_label") as Label).text.contains("BROADSIDE"), "ammo identity follows the selected firearm")
	ui.call("_select_weapon", 0)
	var original_vigor := int(ui.get("selected_vigor"))
	ui.call("_select_vigor", 1)
	_check(int(ui.get("selected_vigor")) == 1 and int(ui.get("selected_vigor")) != original_vigor, "tap Vigor slot directly selects the Vigor")
	ui.call("_select_vigor", 0)

	var start_ammo := int(ui.get("ammo"))
	ui.call("_fire_weapon")
	_check(int(ui.get("ammo")) == start_ammo - 1, "FIRE consumes one mock magazine round")
	ui.call("_reload_preview")
	_check(int(ui.get("ammo")) > start_ammo - 1, "RELOAD transfers mock reserve ammunition")
	var start_salts := int(ui.get("salts"))
	ui.call("_cast_vigor")
	_check(int(ui.get("salts")) == start_salts - 20, "CAST consumes mock Salts")
	_check(float(ui.get("vigor_cooldown")) > 0.0, "CAST starts mock cooldown")

	ui.call("_scenario_empty_slot")
	_check((ui.get("weapons") as Array).size() == 1 and (ui.get("vigors") as Array).size() == 1, "empty-slot scenario leaves one equipped slot in each loadout")
	ui.call("_scenario_weapon_drop")
	_check((ui.get("weapons") as Array).size() == 2 and (ui.get("weapon_collection") as Array).has("RIFT-CARBINE"), "firearm drop auto-collects into an empty slot and Collection")
	ui.call("_scenario_vigor_drop")
	_check((ui.get("vigors") as Array).size() == 2 and (ui.get("vigor_collection") as Array).has("SHOCK JOCKEY"), "Vigor drop auto-collects into an empty slot and Collection")

	ui.call("_scenario_reset")
	ui.set("pending_weapon", "EMBER-REPEATER")
	ui.call("_select_weapon", 0)
	_check((ui.get("weapons") as Array)[0] == "EMBER-REPEATER", "tap firearm slot replaces it with the nearby pickup")
	_check((ui.get("weapon_collection") as Array).has("RIFT-CARBINE") and (ui.get("weapon_collection") as Array).has("EMBER-REPEATER"), "replaced firearm remains in Collection")
	ui.set("pending_vigor", "SHOCK JOCKEY")
	ui.call("_select_vigor", 0)
	_check((ui.get("vigors") as Array)[0] == "SHOCK JOCKEY", "tap Vigor slot replaces it with the nearby pickup")
	_check((ui.get("vigor_collection") as Array).has("DEVIL'S KISS") and (ui.get("vigor_collection") as Array).has("SHOCK JOCKEY"), "replaced Vigor remains in Collection")

	ui.call("_scenario_interact")
	_check(bool(ui.get("interact_available")) and bool(ui.get("interact_button").visible), "INTERACT appears only after a contextual target is enabled")
	ui.call("_toggle_pause_panel")
	_check(bool(ui.get("pause_panel").visible), "pause preview opens")
	ui.call("_pause_preview_action", "INVENTORY")
	_check(bool(ui.get("pause_panel").visible), "inventory page opens inside pause preview")
	ui.call("_pause_preview_action", "BACK")
	ui.call("_pause_preview_action", "RESUME")
	_check(not bool(ui.get("pause_panel").visible), "pause preview returns to HUD")

	ui.call("_scenario_reset")
	_check(int(ui.get("ammo")) == 7 and int(ui.get("salts")) == 68, "reset restores deterministic mock values")
	_check(not bool(ui.get("interact_button").visible), "reset hides contextual INTERACT")
	_check((ui.get("weapon_collection") as Array).size() == 2 and (ui.get("vigor_collection") as Array).size() == 2, "reset restores collection fixtures")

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
