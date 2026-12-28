extends SceneTree

var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed: PackedScene = load("res://scenes/ui_sandbox/hud_test.tscn")
	_expect(packed != null, "HUDTEST scene resource loads")
	if packed == null:
		_finish()
		return

	root.size = Vector2i(960, 540)
	var hud := packed.instantiate() as Control
	_expect(hud != null, "HUDTEST root is a Control")
	if hud == null:
		_finish()
		return
	root.add_child(hud)
	for frame in range(5):
		await process_frame
	await RenderingServer.frame_post_draw

	var world_preview := hud.get_node_or_null("WorldPreview") as SubViewportContainer
	_expect(world_preview != null and world_preview.visible, "3D world preview container exists and is visible")
	_expect(world_preview != null and world_preview.size.x > 0.0 and world_preview.size.y > 0.0, "3D world preview fills a non-zero viewport")
	var sub_viewport: SubViewport
	var world_root: Node3D
	if world_preview != null and world_preview.get_child_count() > 0:
		sub_viewport = world_preview.get_child(0) as SubViewport
	if sub_viewport != null and sub_viewport.get_child_count() > 0:
		world_root = sub_viewport.get_child(0) as Node3D
	_expect(sub_viewport != null and sub_viewport.render_target_update_mode == SubViewport.UPDATE_ALWAYS, "3D SubViewport continuously renders")
	_expect(world_root != null, "3D preview owns a dedicated world root")

	var player := hud.get("player") as CharacterBody3D
	var camera := hud.get("camera") as Camera3D
	_expect(is_instance_valid(player), "Preview player is instantiated")
	_expect(is_instance_valid(camera) and camera.current, "Preview camera is current")
	_expect(is_instance_valid(hud.get("terminal")), "Archive terminal is instantiated")
	_expect(is_instance_valid(hud.get("enemy_target")), "Combat-priority enemy is instantiated")
	_expect(is_instance_valid(hud.get("firearm_drop")), "Firearm pickup is instantiated")
	_expect(is_instance_valid(hud.get("vigor_drop")), "Vigor pickup is instantiated")

	for node_name in ["MinimapPanel", "AreaObjective", "EquipmentTray", "MovementJoystick", "ResourceBar", "FireButton", "CastButton", "DodgeButton", "MeleeButton"]:
		_expect(hud.get_node_or_null(node_name) != null, "HUD element exists: " + node_name)
	var equipment_slots: Array = hud.get("equipment_slots")
	_expect(equipment_slots.size() == 4, "HUD exposes exactly two firearm and two Vigor slots")
	for action_name in ["FireButton", "CastButton", "DodgeButton", "MeleeButton"]:
		var action_button := hud.get_node_or_null(action_name) as Button
		_expect(action_button != null and action_button.visible, "Combat action is visible: " + action_name)

	var fire_button := hud.get("fire_button") as Button
	var fire_label := fire_button.get_node_or_null("ActionLabel") as Label if fire_button != null else null
	_expect(fire_label != null and fire_label.text == "FIRE", "FIRE is the default contextual action")

	# Capture the actual rendered root viewport, not just a scene-load success.
	await RenderingServer.frame_post_draw
	var rendered := root.get_texture().get_image()
	_expect(rendered != null and not rendered.is_empty(), "Root viewport returns a rendered image")
	if rendered != null and not rendered.is_empty():
		var sampled_colors: Dictionary = {}
		var step_x := maxi(1, int(rendered.get_width() / 32))
		var step_y := maxi(1, int(rendered.get_height() / 18))
		for y in range(0, rendered.get_height(), step_y):
			for x in range(0, rendered.get_width(), step_x):
				sampled_colors[rendered.get_pixel(x, y).to_rgba32()] = true
		_expect(sampled_colors.size() > 12, "Rendered viewport contains visible scene/HUD color variation")
		var output_dir := ProjectSettings.globalize_path("res://build")
		DirAccess.make_dir_recursive_absolute(output_dir)
		var screenshot_path := output_dir.path_join("HUDTEST-preview.png")
		_expect(rendered.save_png(screenshot_path) == OK, "Runtime screenshot is saved for visual inspection")
		print("HUDTEST_SCREENSHOT: " + screenshot_path)

	# Verify live resource labels, touch movement and pause overlay behavior.
	hud.set("health", 180.0)
	hud.set("shield", 45.0)
	hud.set("salts", 105)
	hud.call("_refresh_resources")
	_expect((hud.get("hp_value_label") as Label).text == "180 / 300", "HP value text updates with the health resource")
	_expect((hud.get("shield_value_label") as Label).text == "45 / 100", "Shield value text updates with the shield resource")
	_expect((hud.get("salt_value_label") as Label).text == "105", "Salt counter updates with the run resource")
	hud.call("_on_cast")
	_expect(int(hud.get("salts")) == 85 and (hud.get("salt_value_label") as Label).text == "85", "Casting a Vigor spends Salt and refreshes its HUD counter")
	var joystick := hud.get_node_or_null("MovementJoystick") as Control
	if joystick != null:
		hud.call("_update_stick", joystick.size * 0.5 + Vector2(28.0, 0.0), joystick)
		_expect((hud.get("move_vector") as Vector2).is_equal_approx(Vector2.RIGHT), "Joystick produces normalized directional movement")
		hud.call("_update_stick", joystick.size * 0.5, joystick)
		_expect((hud.get("move_vector") as Vector2) == Vector2.ZERO, "Joystick returns to neutral when released")
	hud.call("_toggle_pause")
	_expect(is_instance_valid(hud.get("paused_overlay")), "Pause control opens a visible pause overlay")
	hud.call("_toggle_pause")
	_expect(hud.get("paused_overlay") == null, "Resume control closes the pause overlay")

	# Verify contextual action priority: interact only when no enemy is actionable.
	var terminal := hud.get("terminal") as Node3D
	var enemy := hud.get("enemy_target") as Node3D
	if is_instance_valid(player) and is_instance_valid(terminal) and is_instance_valid(enemy) and fire_label != null:
		enemy.global_position = Vector3(20.0, 0.0, 20.0)
		player.global_position = terminal.global_position
		hud.call("_process", 0.016)
		_expect(fire_label.text == "INTERACT", "Nearby usable terminal changes FIRE to INTERACT")
		enemy.global_position = player.global_position
		hud.call("_process", 0.016)
		_expect(fire_label.text == "FIRE", "Actionable enemy takes priority over INTERACT")

	# Empty slots auto-collect; full slots require the matching hold control.
	if is_instance_valid(player) and world_root != null:
		var firearm_names: Array = hud.get("firearm_names")
		var vigor_names: Array = hud.get("vigor_names")
		var equipment_labels: Array = hud.get("equipment_labels")
		var firearm_drop := hud.get("firearm_drop") as Node3D
		if is_instance_valid(firearm_drop):
			player.global_position = firearm_drop.global_position
			firearm_names[1] = ""
			(equipment_labels[1] as Label).text = ""
			hud.call("_update_nearby_pickup")
			_expect(str(firearm_names[1]) == "SHOTGUN", "Empty firearm slot automatically collects a dropped gun")

		firearm_names[0] = "PISTOL"
		firearm_names[1] = "RIFLE"
		var next_gun := Node3D.new()
		next_gun.name = "RuntimeTestDroppedGun"
		next_gun.position = player.position
		world_root.add_child(next_gun)
		hud.set("firearm_drop", next_gun)
		hud.call("_update_nearby_pickup")
		_expect(str(firearm_names[1]) == "RIFLE", "Full firearm slots do not auto-replace on approach")
		hud.call("_on_cycle_hold_complete", "firearm")
		_expect(str(firearm_names[1]) == "SHOTGUN", "Long-hold GUN replaces the selected firearm slot")
		hud.set("selected_firearm", 0)
		hud.call("_cycle_equipment", "firearm")
		_expect(int(hud.get("selected_firearm")) == 1, "Short-press GUN cycles the selected firearm")

		var vigor_drop := hud.get("vigor_drop") as Node3D
		if is_instance_valid(vigor_drop):
			player.global_position = vigor_drop.global_position
			vigor_names[1] = ""
			(equipment_labels[3] as Label).text = ""
			hud.call("_update_nearby_pickup")
			_expect(str(vigor_names[1]) == "DEVIL'S KISS", "Empty Vigor slot automatically collects a dropped Vigor")
		vigor_names[0] = "KISS"
		vigor_names[1] = "POSSESS"
		var next_vigor := Node3D.new()
		next_vigor.name = "RuntimeTestDroppedVigor"
		next_vigor.position = player.position
		world_root.add_child(next_vigor)
		hud.set("vigor_drop", next_vigor)
		hud.call("_update_nearby_pickup")
		_expect(str(vigor_names[1]) == "POSSESS", "Full Vigor slots do not auto-replace on approach")
		hud.call("_on_cycle_hold_complete", "vigor")
		_expect(str(vigor_names[1]) == "DEVIL'S KISS", "Long-hold VIGOR replaces the selected Vigor slot")
		hud.set("selected_vigor", 0)
		hud.call("_cycle_equipment", "vigor")
		_expect(int(hud.get("selected_vigor")) == 1, "Short-press VIGOR cycles the selected Vigor")

	if failures.is_empty():
		print("HUDTEST runtime checks passed.")
	else:
		for failure in failures:
			push_error(failure)
	_finish()

func _expect(condition: bool, description: String) -> void:
	if condition:
		print("PASS: " + description)
	else:
		failures.append("FAIL: " + description)

func _finish() -> void:
	if failures.is_empty():
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)
