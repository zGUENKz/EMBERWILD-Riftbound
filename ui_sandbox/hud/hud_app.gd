extends Node
## Wires the HUD, the rules model and the test environment together.

const State := preload("res://ui_sandbox/hud/hud_state.gd")
const Hud := preload("res://ui_sandbox/hud/hud_layer.gd")
const Pause := preload("res://ui_sandbox/hud/hud_pause.gd")
const World := preload("res://ui_sandbox/hud/hud_world.gd")

var boot_ok := false
var state: State
var hud: Hud
var world: World
var pause_menu: Pause
var paused := false
var scenario := 1
var moving := false
var dash := Vector2.ZERO
var facing := Vector2(0, -1)

func _ready() -> void:
	world = World.new()
	add_child(world)
	var layer := CanvasLayer.new()
	layer.name = "HudCanvas"
	add_child(layer)
	state = State.new()
	hud = Hud.new()
	layer.add_child(hud)
	hud.setup(state)
	hud.action.connect(_on_action)
	hud.move_changed.connect(_on_move)
	hud.pause_requested.connect(set_paused.bind(true))
	pause_menu = Pause.new()
	pause_menu.visible = false
	pause_menu.set_process_input(false)
	layer.add_child(pause_menu)
	pause_menu.set_process_input(false)
	pause_menu.resume_requested.connect(set_paused.bind(false))
	pause_menu.scenario_requested.connect(load_scenario)
	get_tree().quit_on_go_back = false
	load_scenario(1)
	boot_ok = true
	_report_rects.call_deferred()

## Screen-pixel rectangles in the log, so device tests can tap the real controls.
func _report_rects() -> void:
	await get_tree().process_frame
	var to_screen := get_viewport().get_screen_transform()
	for key in hud.rects:
		var rect: Rect2 = to_screen * (hud.rects[key] as Rect2)
		print("HUDRECT %s %d %d" % [key, rect.get_center().x, rect.get_center().y])
	for key in pause_menu.buttons:
		var rect: Rect2 = to_screen * (pause_menu.buttons[key] as Control).get_global_rect()
		print("HUDRECT pause_%s %d %d" % [key, rect.get_center().x, rect.get_center().y])
	print("HUDTEST READY nodes=%d canvas=%s" % [hud.get_child_count(), hud.size])

## Positions are written in screen terms (right, down) and turned to match the camera.
func _w(x: float, y: float) -> Vector2:
	return Vector2(x, y).rotated(-PI / 4)

func load_scenario(number: int) -> void:
	set_paused(false)
	hud.release_all()
	scenario = number
	state = State.new()
	state.event.connect(_on_state_event)
	hud.state = state
	dash = Vector2.ZERO
	state.terminal = _w(0, -6)
	var hint := ""
	match number:
		1:
			_spawn_enemy(_w(3.5, -1.5))
			hint = "Combat: FIRE has priority"
		2:
			state.player = state.terminal + _w(0, 1.8)
			hint = "INTERACT replaces FIRE"
		3:
			state.player = state.terminal + _w(0, 1.8)
			_spawn_enemy(state.terminal + _w(3.0, 1.0))
			hint = "Enemy near: FIRE stays. Defeat it for INTERACT"
		4:
			state.slots.gun[1] = ""
			state.add_drop("shotgun", _w(0, -2.6))
			hint = "Walk up to the gun to collect it"
		5:
			state.slots.vigor[1] = ""
			state.add_drop("crows", _w(0, -2.6))
			hint = "Walk up to the Vigor to collect it"
		6:
			state.add_drop("shotgun", _w(1.1, -0.3))
			hint = "Hold GUN to replace the selected firearm"
		7:
			state.add_drop("crows", _w(1.1, -0.3))
			hint = "Hold VIGOR to replace the selected Vigor"
		8:
			hint = "Tap GUN or VIGOR to cycle"
		9:
			state.add_drop("carbine", _w(-1.2, 0))
			state.add_drop("shock", _w(1.2, 0))
			hint = "Hold GUN or VIGOR until the bar fills"
		10:
			_spawn_enemy(_w(3.5, -1.5))
			set_paused(true)
			hint = "Resumed"
		11:
			state.salt = 100
			_spawn_enemy(_w(3.0, -1.0))
			hint = "Press CAST and watch SALT"
		12:
			state.hp = 18
			state.shield = 0
			state.salt = 12
			_spawn_enemy(_w(3.5, -1.5))
			hint = "Low HP, no shield, not enough salt"
	world.sync(state, 0.0, true)
	hud.show_toast(hint)
	print("HUDEV scenario %d" % number)

func _spawn_enemy(at: Vector2) -> void:
	state.enemy_alive = true
	state.enemy = at

func set_paused(value: bool) -> void:
	if value:
		hud.release_all()
		for cat in ["gun", "vigor"]:
			state.abort_group(cat)
	paused = value
	hud.input_enabled = not value
	pause_menu.visible = value
	pause_menu.set_process_input(value)
	hud.set_process(not value)
	print("HUDEV paused %s" % value)

func _on_move(vector: Vector2) -> void:
	if vector != Vector2.ZERO and not moving:
		print("HUDEV move %.2f %.2f" % [vector.x, vector.y])
	moving = vector != Vector2.ZERO

func _on_state_event(kind: String, message: String) -> void:
	hud.show_toast(message)
	print("HUDEV %s %s" % [kind, message])

func _on_action(action_name: String) -> void:
	print("HUDEV action %s" % action_name)
	match action_name:
		"interact":
			hud.show_toast("ARCHIVE TERMINAL ACCESSED")
		"fire":
			if state.selected_item("gun") == "":
				hud.show_toast("NO FIREARM EQUIPPED")
			elif state.enemy_actionable():
				hud.show_toast("FIRE - " + State.ITEMS[state.selected_item("gun")].name)
				state.hit_enemy()
			else:
				hud.show_toast("FIRE - NO TARGET")
		"melee":
			hud.show_toast("MELEE SWING")
			if state.enemy_alive and state.player.distance_to(state.enemy) < 2.2:
				state.hit_enemy()
		"cast":
			if state.cast() and state.enemy_actionable():
				state.hit_enemy()
		"dodge":
			if dash.length() < 1.0:
				dash = (_w(hud.move.x, hud.move.y).normalized() if hud.move != Vector2.ZERO else facing) * 12.0
				hud.show_toast("DODGE")

func _process(delta: float) -> void:
	if paused or state == null:
		return
	var keys := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var steer := (hud.move + keys).limit_length(1.0)
	var velocity := _w(steer.x, steer.y) * 4.2
	if velocity.length() > 0.1:
		facing = velocity.normalized()
		world.player.rotation.y = atan2(facing.x, facing.y)
	state.player = (state.player + (velocity + dash) * delta).clamp(Vector2(-8, -8), Vector2(11, 11))
	dash = dash.move_toward(Vector2.ZERO, delta * 48.0)
	state.update(delta)
	world.sync(state, delta)

func _notification(what: int) -> void:
	if not boot_ok:
		return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		set_paused(not paused)
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		hud.release_all()
