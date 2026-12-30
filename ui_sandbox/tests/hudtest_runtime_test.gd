extends SceneTree
## Launches the real HUDTEST scene and drives it with InputEventScreenTouch.
## Run: godot --path . -s res://ui_sandbox/tests/hudtest_runtime_test.gd -- [--shots=DIR]

const Layout := preload("res://ui_sandbox/hud/hud_layout.gd")

var failures := 0
var checks := 0
var shots := ""
var boot: Control
var app: Node

func _init() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots = arg.trim_prefix("--shots=")
	_run()

func check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("PASS: " + label)
	else:
		failures += 1
		printerr("FAIL: " + label)

func frames(count := 3) -> void:
	for i in count:
		await process_frame

func seconds(value: float) -> void:
	var end := Time.get_ticks_msec() + int(value * 1000)
	while Time.get_ticks_msec() < end:
		await process_frame

func hud() -> Control:
	return app.hud

func at(key: String) -> Vector2:
	return (hud().rects[key] as Rect2).get_center()

func touch(index: int, canvas: Vector2, pressed: bool, canceled := false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = root.get_screen_transform() * canvas
	event.pressed = pressed
	event.canceled = canceled
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func drag(index: int, canvas: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = root.get_screen_transform() * canvas
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func tap(canvas: Vector2, index := 0) -> void:
	touch(index, canvas, true)
	await frames(2)
	touch(index, canvas, false)
	await frames(2)

func shot(label: String) -> void:
	if shots == "":
		return
	await seconds(0.25)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [shots, label])

func scenario(number: int) -> void:
	app.load_scenario(number)
	await seconds(0.2)

func _run() -> void:
	await process_frame
	boot = load("res://scenes/ui_sandbox/hud_test.tscn").instantiate()
	root.add_child(boot)
	await frames(8)
	app = boot.app
	check(app != null and app.boot_ok, "HUD boots")
	if app == null:
		quit(1)
		return
	for node_name in ["Minimap", "AreaObjective", "GunButton", "VigorButton", "Joystick", "Resources", "FireAction", "CastAction",
			"DodgeAction", "MeleeAction"]:
		var node: Control = hud().get_node_or_null(node_name)
		check(node != null and node.is_visible_in_tree() and node.size.x > 0, "node instantiated: " + node_name)
	_layout_checks()

	# 1 normal combat
	await scenario(1)
	check(app.state.context_action() == "fire", "1 combat shows FIRE")
	await shot("01_combat")
	await tap(at("fire"))
	check(app.state.enemy_hp == 2, "1 FIRE hits the enemy")

	# 2 interactable, 3 enemy priority
	await scenario(2)
	check(app.state.context_action() == "interact", "2 INTERACT replaces FIRE")
	await shot("02_interact")
	await scenario(3)
	check(app.state.context_action() == "fire", "3 enemy takes priority")
	await shot("03_enemy_priority")
	for i in 3:
		await tap(at("fire"))
	check(app.state.context_action() == "interact", "3 INTERACT returns after the enemy falls")

	# 4 / 5 empty-slot auto pickup, walking there with the joystick
	for case in [[4, "gun", "shotgun", "vigor"], [5, "vigor", "crows", "gun"]]:
		await scenario(case[0])
		var other: Array = app.state.slots[case[3]].duplicate()
		check(app.state.slots[case[1]][1] == "" and app.state.category_full(case[3]), "%d one slot empty, other category full" % case[0])
		await shot("%02d_empty_before" % case[0])
		touch(0, at("joystick"), true)
		drag(0, at("joystick") + Vector2(0, -80))
		await seconds(0.55)
		touch(0, at("joystick"), false)
		check(app.state.slots[case[1]][1] == case[2], "%d auto-collected into the empty slot" % case[0])
		check(app.state.slots[case[3]] == other, "%d other category untouched" % case[0])
		check(app.state.drops.is_empty(), "%d drop removed" % case[0])
		var stopped: Vector2 = app.state.player
		await seconds(0.15)
		check(app.state.player.is_equal_approx(stopped) and hud().move == Vector2.ZERO, "%d joystick release stops movement" % case[0])
		await shot("%02d_empty_after" % case[0])

	# 6 / 7 replacement with both slots full
	for case in [[6, "gun", "shotgun", "vigor"], [7, "vigor", "crows", "gun"]]:
		await scenario(case[0])
		var cat: String = case[1]
		var before: Array = app.state.slots[cat].duplicate()
		var other: Array = app.state.slots[case[3]].duplicate()
		await seconds(0.3)
		check(app.state.slots[cat] == before, "%d full slots never auto-replace" % case[0])
		await shot("%02d_full_prompt" % case[0])
		await tap(at(case[3] + "_button"))
		touch(0, at(case[3] + "_button"), true)
		await seconds(1.0)
		touch(0, at(case[3] + "_button"), false)
		check(app.state.slots[cat] == before and app.state.slots[case[3]] == other, "%d wrong group cannot take the drop" % case[0])
		await tap(at(cat + "_button"))
		check(app.state.selected[cat] == 1, "%d tap picks the slot to replace" % case[0])
		touch(0, at(cat + "_button"), true)
		await seconds(1.0)
		touch(0, at(cat + "_button"), false)
		check(app.state.slots[cat] == [before[0], case[2]], "%d long press replaces the selected slot" % case[0])
		check(app.state.drops.size() == 1 and app.state.drops[0].item == before[1], "%d old item is left on the ground" % case[0])
		check(app.state.slots[case[3]] == other, "%d other category untouched" % case[0])

	# 8 short press cycling
	await scenario(8)
	await tap(at("gun_button"))
	check(app.state.selected.gun == 1 and app.state.selected.vigor == 0, "8 GUN tap cycles guns only")
	await tap(at("vigor_button"))
	check(app.state.selected.vigor == 1 and app.state.selected.gun == 1, "8 VIGOR tap cycles vigors only")
	await shot("08_cycled")

	# 9 long press: progress, early release, leaving range, sliding off, cancel, completion
	# The screenshot gets its own hold: saving it can outlast the hold threshold.
	await scenario(9)
	touch(0, at("gun_button"), true)
	await seconds(0.15)
	await shot("09_progress")
	touch(0, at("gun_button"), false, true)
	await scenario(9)
	var guns: Array = app.state.slots.gun.duplicate()
	touch(0, at("gun_button"), true)
	await seconds(0.45)
	var progress: float = app.state.hold_progress("gun")
	check(progress > 0.4 and progress < 0.9, "9 progress visible mid-hold (%.2f)" % progress)
	touch(0, at("gun_button"), false)
	check(app.state.slots.gun == guns and app.state.selected.gun == 0, "9 early release cancels without cycling")
	touch(0, at("gun_button"), true)
	await seconds(0.3)
	var home: Vector2 = app.state.player
	app.state.player = Vector2(7, 7)
	await seconds(0.8)
	touch(0, at("gun_button"), false)
	check(app.state.slots.gun == guns, "9 leaving pickup range cancels")
	app.state.player = home
	touch(0, at("gun_button"), true)
	await seconds(0.3)
	drag(0, at("gun_button") + Vector2(-200, 100))
	await seconds(0.7)
	touch(0, at("gun_button"), false)
	check(app.state.slots.gun == guns, "9 sliding off the control cancels")
	touch(0, at("gun_button"), true)
	await seconds(0.3)
	touch(0, at("gun_button"), false, true)
	await seconds(0.7)
	check(app.state.slots.gun == guns, "9 system touch cancel cancels")
	touch(0, at("gun_button"), true)
	await seconds(1.0)
	touch(0, at("gun_button"), false)
	check(app.state.slots.gun[0] == "carbine", "9 completed hold picks up")
	await shot("09_complete")

	# multitouch: joystick finger + action finger + group finger
	await scenario(9)
	var start: Vector2 = app.state.player
	var salt: int = app.state.salt
	touch(0, at("joystick"), true)
	drag(0, at("joystick") + Vector2(14, 0))
	touch(1, at("cast"), true)
	touch(2, at("vigor_button"), true)
	await seconds(0.2)
	check(app.state.salt < salt, "multitouch: CAST while moving")
	check(hud().move.x > 0.15 and app.state.player != start, "multitouch: joystick keeps steering")
	touch(1, at("cast"), false)
	touch(2, at("vigor_button"), false)
	check(hud().move.x > 0.15, "multitouch: lifting other fingers keeps the joystick")
	touch(3, at("joystick"), true)
	touch(3, at("joystick"), false)
	check(hud().move.x > 0.15, "multitouch: a second finger cannot steal the joystick")
	touch(0, at("joystick"), false)
	check(hud().move == Vector2.ZERO, "multitouch: joystick released")

	# dodge and melee respond
	await scenario(8)
	var from: Vector2 = app.state.player
	await tap(at("dodge"))
	await seconds(0.3)
	check(app.state.player.distance_to(from) > 0.8, "DODGE moves the player")
	await scenario(1)
	app.state.enemy = app.state.player + Vector2(1, 0)
	await tap(at("melee"))
	check(app.state.enemy_hp == 2, "MELEE hits an adjacent enemy")

	# 10 pause and resume, using the real pause button and overlay
	await scenario(1)
	touch(0, at("joystick"), true)
	drag(0, at("joystick") + Vector2(60, 0))
	await tap(at("pause"), 1)
	check(app.paused and app.pause_menu.visible, "10 pause overlay opens")
	check(hud().move == Vector2.ZERO, "10 pause releases held controls")
	var frozen: Vector2 = app.state.player
	await seconds(0.3)
	check(app.state.player == frozen, "10 world is frozen while paused")
	await shot("10_paused")
	touch(0, at("joystick"), false)
	await tap(app.pause_menu.buttons["resume"].get_global_rect().get_center())
	check(not app.paused and not app.pause_menu.visible, "10 resume works")
	await tap(at("pause"))
	await tap(app.pause_menu.buttons[11].get_global_rect().get_center())
	check(app.scenario == 11 and not app.paused, "pause menu loads a scenario by touch")

	# 11 resources after using a Vigor
	await seconds(0.2)
	await tap(at("cast"))
	check(app.state.salt == 72, "11 Devil's Kiss spends 28 salt")
	await tap(at("cast"))
	check(app.state.salt == 72, "11 cooldown blocks a second cast")
	await shot("11_resources")
	app.state.cast_cooldown = 0.0
	app.state.salt = 5
	await tap(at("cast"))
	check(app.state.salt == 5, "11 cast refused without enough salt")

	# 12 critical state, and the new-pickup cue
	await scenario(12)
	await frames(3)
	check(app.hud.critical != "", "12 low health raises the critical banner")
	check(app.state.shield == 0 and app.state.salt == 12, "12 shield depleted and salt short")
	await shot("13_critical")
	await seconds(3.3)
	check(app.hud.critical == "", "12 the banner gives the toast area back")
	await scenario(4)
	await frames(3)
	check(app.hud.new_pickup == "", "4 no pickup cue before collecting")
	app.state.player = app.state.drops[0].pos
	await seconds(0.2)
	check(app.hud.new_pickup == "gun", "4 collecting a gun marks it NEW")
	await seconds(2.8)
	check(app.hud.new_pickup == "", "4 the NEW mark expires")

	# Walk the player over positions where clipped minimap walls become slivers.
	await scenario(8)
	for spot in [Vector2(-8, 10.4), Vector2(11, 11), Vector2(-8, -8), Vector2(11, -8)]:
		app.state.player = spot
		await frames(2)
	for i in 600:
		app.state.player = Vector2(-8.0 + (i % 40) * 0.05, 9.4 + (i / 40) * 0.1)
		await frames(1)
	check(boot.tap.snapshot().is_empty(), "minimap draws cleanly wherever the player stands: %s" % str(boot.tap.snapshot().slice(0, 1)))

	check(boot.tap.snapshot().is_empty(), "no runtime errors were logged: %s" % str(boot.tap.snapshot()))

	# diagnostic screen instead of gray
	boot.queue_free()
	await frames(3)
	var broken: Control = load("res://scenes/ui_sandbox/hud_test.tscn").instantiate()
	broken.app_path = "res://ui_sandbox/does_not_exist.gd"
	root.add_child(broken)
	await frames(4)
	check(is_instance_valid(broken.diagnostic), "startup failure shows the diagnostic screen")
	await shot("12_diagnostic_expected_errors_above")

	print("HUDTEST RESULT: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)

func _layout_checks() -> void:
	var sizes := {"redmi_pad_se87_1340x800": Vector2(1340, 800), "16x9": Vector2(1920, 1080),
			"16x10": Vector2(1920, 1200), "19.5x9": Vector2(2340, 1080), "20x9": Vector2(2400, 1080), "4x3": Vector2(1600, 1200)}
	for label in sizes:
		var px: Vector2 = sizes[label]
		var scale := minf(px.x / 960.0, px.y / 540.0)
		var canvas := px / scale
		for insets in [Vector4.ZERO, Vector4(96, 32, 96, 24)]:
			var r: Dictionary = Layout.compute(canvas, insets)
			var keys: Array = r.keys().filter(func(k: String) -> bool: return k != "safe")
			var bad: Array[String] = []
			for i in keys.size():
				if not (r.safe as Rect2).encloses(r[keys[i]]):
					bad.append("outside " + keys[i])
				for j in range(i + 1, keys.size()):
					if (r[keys[i]] as Rect2).intersects(r[keys[j]]):
						bad.append("%s+%s" % [keys[i], keys[j]])
				if keys[i] not in ["area", "toast", "resources", "prompt", "minimap"] and minf(r[keys[i]].size.x, r[keys[i]].size.y) < 48:
					bad.append("small " + keys[i])
			var corner: Vector2 = (r.safe as Rect2).end
			for key in ["gun_button", "vigor_button", "fire", "cast", "dodge", "melee"]:
				if (r[key] as Rect2).get_center().distance_to(corner) > 320.0:
					bad.append("beyond thumb reach " + key)
			check(bad.is_empty(), "layout %s insets=%s %s" % [label, insets, bad])
